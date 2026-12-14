#include "tide_game_bridge.hpp"
#include "Catalog.hpp"
#include "Geometry.hpp"
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/rect2.hpp>
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <limits>
#include <queue>

using namespace godot;
using tide::ItemId;
using tide::Scene;
using tide::InteractKind;
namespace {
String str(const std::string& s) { return String::utf8(s.c_str()); }
String str(const char* s) { return String::utf8(s ? s : ""); }
Vector2 vec(tide::Vec2 p) { return {p.x,p.y}; }
const char* ecology_grade_label(float ecology) {
  if (ecology >= 0.85f) return "丰茂";
  if (ecology >= 0.65f) return "清润";
  if (ecology >= 0.45f) return "平稳";
  return "偏弱";
}
String format_hhmm(int minute_of_day) {
  const int wrapped = ((minute_of_day % tide::kMinutesPerDay) + tide::kMinutesPerDay) % tide::kMinutesPerDay;
  char buf[16];
  std::snprintf(buf, sizeof(buf), "%02d:%02d", wrapped / 60, wrapped % 60);
  return str(buf);
}
const char* display_verb(const tide::World& world,const tide::Interactable& target) {
  switch(target.kind){
    case InteractKind::MovieDoor:return "进门";
    case InteractKind::MovieSeat:return world.movieDay==world.AbsDay()?"重看":"邀约";
    case InteractKind::Minecart:return tide::HasFlag(world.flags,tide::Flag::HasMinecart)?"乘坐":"未修好";
    case InteractKind::QuarryRock:return tide::HasFlag(world.flags,tide::Flag::HasQuarry)?"采石":"未修好";
    case InteractKind::FishPond:return world.pondFish==ItemId::None?"投鱼":world.pondRoe?"收取":"查看";
    default:return target.verb;
  }
}
const char* supply_code(tide::FishingSupplyCode code) {
  using C=tide::FishingSupplyCode;
  switch(code){case C::Purchased:return "purchased";case C::InvalidOffer:return "invalid_offer";
    case C::StaleRevision:return "stale_revision";case C::InvalidContext:return "invalid_context";
    case C::Busy:return "busy";case C::InsufficientFunds:return "insufficient_funds";case C::InventoryFull:return "inventory_full";}
  return "invalid_context";
}
const char* supply_message(tide::FishingSupplyCode code) {
  using C=tide::FishingSupplyCode;
  switch(code){case C::Purchased:return "买好了。";case C::InvalidOffer:return "没有这种渔具。";
    case C::StaleRevision:return "货单已更新，请重新查看。";case C::InvalidContext:return "请在货郎到访时走近货郎担。";
    case C::Busy:return "先结束钓鱼，再来买渔具。";case C::InsufficientFunds:return "零钱不够。";case C::InventoryFull:return "竹筐满了。";}
  return "现在不能购买。";
}
const char* museum_message(tide::MuseumDonationCode code) {
  using C=tide::MuseumDonationCode;
  switch(code){
    case C::Ready:return "可以捐赠。";case C::Donated:return "已收录。";
    case C::InvalidCabinet:return "没有这个标本柜。";case C::InvalidItem:return "这件不是可捐赠的标本。";
    case C::WrongCabinet:return "这件标本不属于这个柜。";case C::NotOwned:return "背包里没有这件标本。";
    case C::AlreadyDonated:return "这件已经在柜子里了。";case C::CabinetFull:return "柜子满了。";
    case C::RewardInventoryFull:return "先腾出位置领取标本屋奖励。";
  }
  return "暂时无法捐赠。";
}
std::string inspect_save_path(const std::string& path, bool* exists) {
  *exists=false;
  if(path.empty())return "记录位置尚未准备好，请使用有效的绝对路径。";
  std::error_code error;
  const auto status=std::filesystem::status(path,error);
  if(error&&error!=std::errc::no_such_file_or_directory)
    return "暂时无法检查上次记录的位置，请检查目录后重试。";
  *exists=std::filesystem::exists(status);
  if(*exists&&!std::filesystem::is_regular_file(status))
    return "记录位置不是普通文件，请检查目录后重试。";
  if(!*exists){
    error.clear();
    if(!std::filesystem::is_directory(std::filesystem::path(path).parent_path(),error)||error)
      return "记录所在目录无法使用，尚未写入任何内容。";
  }
  return {};
}
bool read_save_contents(const std::string& path, std::string* contents) {
  std::error_code error;
  if (!std::filesystem::is_regular_file(path, error) || error) return false;
  std::ifstream input(path, std::ios::binary);
  if (!input) return false;
  contents->assign(std::istreambuf_iterator<char>(input), std::istreambuf_iterator<char>());
  return !input.bad();
}
// Preserve source bytes before an in-memory migration is committed to the live World.
// Existing backups are reused only when they are independent regular files
// with exactly the same bytes; no existing path is overwritten.
bool preserve_migrated_save(const std::string& path,const std::string& original,std::string* backup_path) {
  const std::string base=path+".pre-layout-s12.bak";
  for(int i=0;i<1000;++i){
    const std::string target=base+(i?"."+std::to_string(i):std::string());
    std::error_code error;
    const bool copied=std::filesystem::copy_file(path,target,std::filesystem::copy_options::none,error);
    if(!copied&&error!=std::errc::file_exists)return false;
    error.clear();const auto status=std::filesystem::symlink_status(target,error);
    if(error||!std::filesystem::is_regular_file(status))continue;
    error.clear();const bool same=std::filesystem::equivalent(path,target,error);
    if(error||same)continue;
    std::string saved,current;
    if(!read_save_contents(target,&saved)||saved!=original){if(copied)return false;continue;}
    if(!read_save_contents(path,&current)||current!=original)return false;
    *backup_path=target;return true;
  }
  return false;
}
bool equipable(ItemId id) {
  return tide::WeaponKindOf(id)!=tide::WeaponKind::None || id==ItemId::ShoeLeather || id==ItemId::ShoeTide || id==ItemId::ShoeMine ||
    id==ItemId::RingAtk || id==ItemId::RingDef || id==ItemId::RingMagnet || id==ItemId::RingGlow;
}
bool act_refused(const std::string& message) {
  if (message.empty()) return true;
  static constexpr const char* kRefusalPrefixes[] = {
    "没力气", "背包满了", "出货箱满了", "箱子满了", "箱子是空的", "箱子不在",
    "地方不够", "快捷栏是空的", "没有要出货的数量", "水还没退", "需要退潮",
    "熔岩河挡路", "周围八格要空着", "现在不能下船", "现在不能出海", "还没有船", "没有小船",
    "暖棚还没盖", "潮沫棚还没立", "酱窖还没挖", "已经到顶", "留一点给明天",
    "需要种子", "这个季节不长", "需要蛤苗", "需要牡蛎苗", "先去捡一点海藻",
    "需要生长激素", "需要肥泥", "需要潮灌",
    "这格已经施过肥了", "这格已有潮灌", "海滩畦不能用潮灌", "草人已经扎好了", "草人只能扎在露天菜畦",
    "底下已经找过了", "已经挖过了", "已经拾过了", "碎了", "它已经离开了",
    "它已经腻了", "树还小", "树脂还在慢慢积", "还在长", "畦不在了",
    "石头不在了", "缺少机具", "没有这台", "没有这种机具", "这里已经放着",
    "酿酒桶要", "制罐机要", "回收机要", "孵化器等蛋", "还在做",
    "台风天", "蔬菜请放进制罐机", "天寒浪大", "林子里还没有", "孵化器里已经有",
    "自动喂食器已经在", "需要自动喂食器", "今天的石脉", "这丛金潮果", "巨型作物占着",
    "这格已经撒过生长激素", "庄稼已经熟了", "庄稼已经长出苗", "粗茶随身", "粗茶不值钱", "这件不值钱",
    "正穿着或握", "这件要紧", "这件正穿着", "铁还是冷", "公所已经亮", "手账旁有棱镜碎片"
  };
  for (const char* prefix : kRefusalPrefixes) {
    if (message.rfind(prefix, 0) == 0) return true;
  }
  return false;
}
const char* buff_name(tide::BuffId b) {
  switch (b) {
    case tide::BuffId::Attack: return "攻势";
    case tide::BuffId::Defense: return "铁壁";
    case tide::BuffId::Speed: return "步履轻快";
    case tide::BuffId::Fishing: return "垂钓手感";
    case tide::BuffId::Mining: return "采矿利手";
    case tide::BuffId::Luck: return "海运亨通";
    default: return "";
  }
}
int mine_prop_for(ItemId id) {
  switch(id){
    case ItemId::CopperOre:return 4;case ItemId::IronOre:return 5;case ItemId::GoldOre:return 6;
    case ItemId::CrystalOre:return 7;case ItemId::HolyBlade:return 9;
    case ItemId::PrismShard:return 11;default:return 3;
  }
}
constexpr ItemId kWeapons[] = {ItemId::Sword,ItemId::WeaponCopper,ItemId::WeaponIron,ItemId::WeaponGold,
  ItemId::WeaponIrid,ItemId::GalaxyBlade,ItemId::HolyBlade,ItemId::ObsidianBlade,ItemId::Dagger,ItemId::Hammer,ItemId::Sling,ItemId::WeaponPole};

constexpr InteractKind kMachineKinds[] = {InteractKind::Keg,InteractKind::Jar,InteractKind::Hive,
  InteractKind::Tapper,InteractKind::MushroomBox,InteractKind::RecycleBin,InteractKind::Incubator};
constexpr ItemId kMachineKits[] = {ItemId::KegKit,ItemId::JarKit,ItemId::HiveKit,
  ItemId::TapperKit,ItemId::MushroomBoxKit,ItemId::RecycleKit,ItemId::IncubatorKit};
constexpr const char* kHallRewards[tide::kBundleCount] = {
  "40金；完成矿车修复捐献","40金；补齐公所食谱记录","40金；暖棚开放",
  "40金；完成采石场修复捐献","40金；完成鱼塘修复捐献","40金；完成电梯修复捐献"
};
// Keep the trade office's scale models and the free repair write-off
// in lockstep. A facility may already be in use thanks to the town hall.
int town_facilities(const tide::World& w) {
  static constexpr tide::Flag fixed[]={
    tide::Flag::HasMinecart, tide::Flag::HasGreenhouse, tide::Flag::HasQuarry,
    tide::Flag::HasBus, tide::Flag::HasElevator
  };
  int active=0;
  for (int i=0;i<5;++i) if(tide::HasFlag(w.flags,fixed[i])) active|=1<<i;
  if(w.flags2&static_cast<uint64_t>(tide::Flag2::PondUpgraded)) active|=1<<5;
  return active;
}
int compute_item_icon(ItemId id) {
  if(id==ItemId::None)return -1;
  if(id==ItemId::Starfish)return 16;
  if(id==ItemId::Crab)return 17;
  if(id==ItemId::Oyster)return 18;
  if(id==ItemId::Snail)return 19;
  if(id==ItemId::Urchin)return 20;
  if(id==ItemId::Octopus)return 21;
  if(id==ItemId::RazorClam)return 22;
  if(id==ItemId::FlowerClam)return 23;
  if(id==ItemId::Clam)return 0;
  for(int i=0;i<12;++i)if(id==kWeapons[i])return 6000+i;
  if(id==ItemId::CopperOre||id==ItemId::IronOre||id==ItemId::GoldOre||id==ItemId::CrystalOre||id==ItemId::Geode||id==ItemId::PrismShard)return 5000+mine_prop_for(id);
  if(id==ItemId::Slime)return 5100;
  // Different uses need different silhouettes on the hotbar. These keys
  // live in the same extra-goods range as the straw hat and oyster spat.
  if(id==ItemId::Driftwood || id==ItemId::HardWood || id==ItemId::BirdGift ||
     id==ItemId::InjuredBird || id==ItemId::Sap || id==ItemId::AgedWine ||
     id==ItemId::FertilizerBest || id==ItemId::SlimeEgg) return 7000+int(id);
  // Older saves have a second ID for these two fruits. Give them their
  // matching crop art without changing inventory or save semantics.
  if(id==ItemId::AncientFruit)return 2000+int(tide::CropId::Ancient);
  if(id==ItemId::StarFruit)return 2000+int(tide::CropId::Starfruit);
  if(id==ItemId::Bait)return 1;
  if(id==ItemId::BaitDeluxe)return 9049;
  if(id==ItemId::SeedClam)return 2;
  // Distinct art for the hanging spat; 160 immediately precedes the museum
  // range and remains reserved, so the straw hat uses its own code as well.
  if(id==ItemId::OysterSpat||id==ItemId::HatStraw)return 7000+int(id);
  const auto seed=tide::CropFromSeed(id);
  if(seed!=tide::CropId::None)return 1000+int(seed);
  for(int c=1;c<int(tide::CropId::COUNT);++c)
    if(tide::CropHarvestOf(static_cast<tide::CropId>(c))==id)return 2000+c;
  if(id==ItemId::SeedVial)return 3;
  if(id==ItemId::ScarecrowKit)return 3001;
  if(id==ItemId::SprinklerKit)return 3003;
  if(id==ItemId::SprinklerFine)return 3004;
  if(id==ItemId::SprinklerBest)return 3005;
  if(id==ItemId::Fertilizer)return 3006;
  if(id==ItemId::FertilizerFine)return 3007;
  if(id==ItemId::SpeedGro)return 3008;
  if(id==ItemId::ChestKit)return 3010;
  for(int i=0;i<7;++i)if(id==kMachineKits[i])return 4000+i;
  if(id==ItemId::Wine)return 4007;
  if(id==ItemId::Pickle)return 4008;
  if(id==ItemId::Honey)return 4009;
  if(id==ItemId::Mushroom)return 4010;
  if(id==ItemId::MapleSyrup)return 4011;
  if(id==ItemId::Jam)return 4012;
  if(id==ItemId::PineTar)return 4013;
  if(id==ItemId::OakResin)return 4014;
  if(id==ItemId::Wood)return 4;
  // Keep 161..213 and 5 as the archived, generic museum icons.
  // Item IDs, including donations in existing saves, are unchanged.
  if(tide::IsArtifact(id))return 10000+int(id)-int(ItemId::ArtFirst);
  if(tide::IsMineral(id))return 10100+int(id)-int(ItemId::MinFirst);
  if(id==ItemId::Stone)return 5;
  if(id==ItemId::Plank)return 6;
  if(id==ItemId::Seaweed||tide::IsCropHarvest(id))return 7;
  // Use the catch catalogue's order. Icon numbers are not item IDs and
  // never enter the save. Keep icon 8 available to older UI snapshots.
  static_assert(int(ItemId::SeedExtraFirst)-int(ItemId::FishFirst)==45);
  if(id>=ItemId::FishFirst && id<ItemId::SeedExtraFirst)
    return 9000+int(id)-int(ItemId::FishFirst);
  if(id==ItemId::Grouper)return 9045;
  if(id==ItemId::Sandworm)return 9046;
  if(id==ItemId::Fish)return 9047;
  if(id==ItemId::RareSpecimen)return 9048;
  if(tide::IsSeafood(id))return 8;
  if(id==ItemId::RiceWine)return 9;
  if(tide::IsCookFood(id) || id==ItemId::Tea) {
    // Keep the established wine and pickle icons above. All other dishes
    // share their recipe's illustration across the stove, bag and receipts.
    int count=0;
    const auto* recipes=tide::Recipes(&count);
    for(int i=0;i<count;++i) if(recipes[i].result==id) return 8000+i;
    return 10;
  }
  // Remaining items use the established prop atlas rather than masquerading as bags.
  return 20+static_cast<int>(id);
}
const std::array<int, size_t(ItemId::COUNT)>& item_icon_table() {
  static const std::array<int, size_t(ItemId::COUNT)> table = [] {
    std::array<int, size_t(ItemId::COUNT)> out{};
    for (size_t i = 0; i < out.size(); ++i) {
      out[i] = compute_item_icon(static_cast<ItemId>(i));
    }
    return out;
  }();
  return table;
}
// Report the same catch age used for stacking and pricing, on either
// side of a shipment. Keeping it one more night is different from
// shipping today (the box settles at today's price).
void catch_age_label(Dictionary& row, const tide::World& world,
                     const tide::InvSlot& item, int age) {
  if (item.count <= 0 || !tide::IsSeafood(item.id)) return;
  row["catch_age"] = age;
  const int tomorrow = age < std::numeric_limits<int>::max() ? age + 1 : age;
  row["kept_value"] = world.ValueOf(item.id, tomorrow, item.quality);
}
template<size_t N>
bool inv_equal(const std::array<tide::InvSlot, N>& a,
               const std::array<tide::InvSlot, N>& b) {
  for (size_t i = 0; i < a.size(); ++i) {
    if (a[i].id != b[i].id || a[i].count != b[i].count ||
        a[i].day != b[i].day || a[i].quality != b[i].quality) return false;
  }
  return true;
}
template<size_t N>
bool farm_tiles_equal(const std::array<tide::FarmTile, N>& a,
                      const std::array<tide::FarmTile, N>& b) {
  for (size_t i = 0; i < N; ++i) {
    const auto& x = a[i];
    const auto& y = b[i];
    if (x.tilled != y.tilled || x.watered != y.watered || x.fertilized != y.fertilized ||
        x.sprinkler != y.sprinkler || x.crop != y.crop || x.stage != y.stage ||
        x.fertTier != y.fertTier || x.sprinklerTier != y.sprinklerTier ||
        x.quality != y.quality || x.giant != y.giant || x.speedGro != y.speedGro) return false;
  }
  return true;
}
bool is_town_mine_fishing_spot(const tide::World& w) {
  const auto& session = w.fishingSession;
  const auto& spots = tide::FishSpots(w.layoutId);
  return session.scene == Scene::Mine && session.mineKind == tide::MineKind::Town &&
         session.spot >= 0 && session.spot < int(spots.size()) &&
         spots[size_t(session.spot)].scene == Scene::Mine;
}
bool near_husbandry_door(const tide::World& w) {
  if (w.scene == Scene::Coop || w.scene == Scene::Barn) {
    const auto door = tide::InteriorDoor();
    return tide::Dist(w.player, door.pos) <= door.radius;
  }
  if (w.scene != Scene::Overworld) return false;
  for (const auto& door : {tide::CoopRect(w.layoutId), tide::BarnRect(w.layoutId)}) {
    if (tide::Dist(w.player, door.pos) <= door.radius + 6.f) return true;
  }
  return false;
}
bool parse_nonneg_int_suffix(const std::string& key, const char* prefix, size_t prefix_len, int* out) {
  if (key.size() <= prefix_len || key.compare(0, prefix_len, prefix) != 0) return false;
  if (key.size() > prefix_len + 1 && key[prefix_len] == '0') return false;
  int value = 0;
  for (size_t i = prefix_len; i < key.size(); ++i) {
    const char c = key[i];
    if (c < '0' || c > '9') return false;
    if (value > (std::numeric_limits<int>::max() - (c - '0')) / 10) return false;
    value = value * 10 + (c - '0');
  }
  *out = value;
  return true;
}
bool building_contains(const tide::World& world,Vector2 at,float margin=0) {
  return tide::GeometryBuildingContains(world.layoutId,{float(at.x),float(at.y)},margin);
}
bool walkable_in(const tide::World& world,Vector2 at) {
  if(!std::isfinite(at.x)||!std::isfinite(at.y)||!world.CanWalk({float(at.x),float(at.y)}))return false;
  if(world.scene!=Scene::Overworld||world.layoutId==tide::LayoutId::Coastal)return true;
  return !building_contains(world,at);
}
const char* scene_key(Scene s) {
  switch(s) { case Scene::Home:return "home"; case Scene::Shop:return "shop";
    case Scene::Carpenter:return "carpenter";
    case Scene::Movie:return "movie";
    case Scene::Saloon:return "saloon"; case Scene::Mine:return "mine";
    case Scene::Coop:return "coop"; case Scene::Barn:return "barn";
    case Scene::Museum:return "museum"; case Scene::Smith:return "smith";case Scene::Hall:return "hall";case Scene::Greenhouse:return "greenhouse";case Scene::Joja:return "joja";case Scene::Desert:return "desert";case Scene::Skull:return "skull"; default:return "overworld"; }
}
const char* scene_name(Scene s) {
  switch(s) { case Scene::Home:return "外婆的小屋"; case Scene::Shop:return "渔具铺";
    case Scene::Carpenter:return "木工棚";
    case Scene::Movie:return "影院";
    case Scene::Saloon:return "阿珍的餐厅"; case Scene::Mine:return "潮窟";
    case Scene::Coop:return "鸡舍"; case Scene::Barn:return "牲口棚";
    case Scene::Museum:return "标本屋"; case Scene::Smith:return "铁匠铺";case Scene::Hall:return "公所";case Scene::Greenhouse:return "暖棚";case Scene::Joja:return "潮贸";case Scene::Desert:return "荒滩";case Scene::Skull:return "深穴"; default:return "潮间村"; }
}
}
void TideGameBridge::_bind_methods() {
  ClassDB::bind_static_method("TideGameBridge",
      D_METHOD("generate_ground_rgb8", "world_seed", "season", "noise_l8", "coast_edges", "palette_rgb"),
      &TideGameBridge::generate_ground_rgb8);
  ClassDB::bind_static_method("TideGameBridge",
      D_METHOD("generate_coastal_ground_rgb8", "world_seed", "season", "land_y", "noise_l8", "edge_ys", "palette_rgb"),
      &TideGameBridge::generate_coastal_ground_rgb8);
  ClassDB::bind_static_method("TideGameBridge",
      D_METHOD("paint_coastal_roads_rgb8", "base_rgb", "segments", "world_seed", "season", "road_palette_rgb"),
      &TideGameBridge::paint_coastal_roads_rgb8);
  ClassDB::bind_method(D_METHOD("new_game","seed"),&TideGameBridge::new_game);
  ClassDB::bind_method(D_METHOD("new_game_with_layout","seed","farm_layout"),&TideGameBridge::new_game_with_layout);
  ClassDB::bind_method(D_METHOD("farm_layouts"),&TideGameBridge::farm_layouts);
  ClassDB::bind_method(D_METHOD("skills_data"),&TideGameBridge::skills_data);
  ClassDB::bind_method(D_METHOD("choose_profession","skill_id","ten","branch"),&TideGameBridge::choose_profession);
  ClassDB::bind_method(D_METHOD("reset_skills"),&TideGameBridge::reset_skills);
  ClassDB::bind_method(D_METHOD("set_save_path","path"),&TideGameBridge::set_save_path);
  ClassDB::bind_method(D_METHOD("tick","delta"),&TideGameBridge::tick);
  ClassDB::bind_method(D_METHOD("can_walk","at"),&TideGameBridge::can_walk);
  ClassDB::bind_method(D_METHOD("move","direction","delta"),&TideGameBridge::move);
  ClassDB::bind_method(D_METHOD("move_towards","target","delta"),&TideGameBridge::move_towards);
  ClassDB::bind_method(D_METHOD("snapshot"),&TideGameBridge::snapshot);
  ClassDB::bind_method(D_METHOD("frame_snapshot"),&TideGameBridge::frame_snapshot);
  ClassDB::bind_method(D_METHOD("current_scene_key"),&TideGameBridge::current_scene_key);
  ClassDB::bind_method(D_METHOD("interact"),&TideGameBridge::interact);
  ClassDB::bind_method(D_METHOD("interact_player"),&TideGameBridge::interact_player);
  ClassDB::bind_method(D_METHOD("shipping_book"),&TideGameBridge::shipping_book);
  ClassDB::bind_method(D_METHOD("transfer_shipping","token","from_bin","slot","quantity"),&TideGameBridge::transfer_shipping);
  ClassDB::bind_method(D_METHOD("confirm_cast","token"),&TideGameBridge::confirm_cast);
  ClassDB::bind_method(D_METHOD("confirm_shipping","token","quantity"),&TideGameBridge::confirm_shipping);
  ClassDB::bind_method(D_METHOD("confirm_movie","token","guest_id"),&TideGameBridge::confirm_movie);
  ClassDB::bind_method(D_METHOD("confirm_workshop","token","quantity"),&TideGameBridge::confirm_workshop);
  ClassDB::bind_method(D_METHOD("museum_data","selected_item_id"),&TideGameBridge::museum_data);
  ClassDB::bind_method(D_METHOD("museum_donate","item_id","revision"),&TideGameBridge::museum_donate);
  ClassDB::bind_method(D_METHOD("museum_inspect_explicit","item_id","revision","event_seq"),&TideGameBridge::museum_inspect_explicit);
  ClassDB::bind_method(D_METHOD("museum_close"),&TideGameBridge::museum_close);
  ClassDB::bind_method(D_METHOD("joja_data"),&TideGameBridge::joja_data);
  ClassDB::bind_method(D_METHOD("joja_join","revision","event_seq"),&TideGameBridge::joja_join);
  ClassDB::bind_method(D_METHOD("joja_repair","id","revision","event_seq"),&TideGameBridge::joja_repair);
  ClassDB::bind_method(D_METHOD("hall_data"),&TideGameBridge::hall_data);
  ClassDB::bind_method(D_METHOD("hall_select","item_id","revision","event_seq"),&TideGameBridge::hall_select);
  ClassDB::bind_method(D_METHOD("hall_donate","revision","event_seq"),&TideGameBridge::hall_donate);
  ClassDB::bind_method(D_METHOD("geode_data"),&TideGameBridge::geode_data);
  ClassDB::bind_method(D_METHOD("open_geode"),&TideGameBridge::open_geode);
  ClassDB::bind_method(D_METHOD("smelt_ore"),&TideGameBridge::smelt_ore);
  ClassDB::bind_method(D_METHOD("upgrade_tool","tool"),&TideGameBridge::upgrade_tool);
  ClassDB::bind_method(D_METHOD("upgrade_weapon"),&TideGameBridge::upgrade_weapon);
  ClassDB::bind_method(D_METHOD("fishing_data"),&TideGameBridge::fishing_data);
  ClassDB::bind_method(D_METHOD("fishing_begin","spot_index"),&TideGameBridge::fishing_begin);
  ClassDB::bind_method(D_METHOD("fishing_step","session_id","axis","delta"),&TideGameBridge::fishing_step);
  ClassDB::bind_method(D_METHOD("fishing_confirm","session_id"),&TideGameBridge::fishing_confirm);
  ClassDB::bind_method(D_METHOD("fishing_cancel","session_id"),&TideGameBridge::fishing_cancel);
  ClassDB::bind_method(D_METHOD("fishing_pause","session_id"),&TideGameBridge::fishing_pause);
  ClassDB::bind_method(D_METHOD("fishing_resume","session_id"),&TideGameBridge::fishing_resume);
  ClassDB::bind_method(D_METHOD("husbandry_data"),&TideGameBridge::husbandry_data);
  ClassDB::bind_method(D_METHOD("pet_animal","index"),&TideGameBridge::pet_animal);
  ClassDB::bind_method(D_METHOD("let_out_animals"),&TideGameBridge::let_out_animals);
  ClassDB::bind_method(D_METHOD("bring_in_animals"),&TideGameBridge::bring_in_animals);
  ClassDB::bind_method(D_METHOD("nearby_animal_targets","offset","limit"),&TideGameBridge::nearby_animal_targets);
  ClassDB::bind_method(D_METHOD("animal_select","area","index","epoch"),&TideGameBridge::animal_select);
  ClassDB::bind_method(D_METHOD("animal_action","area","index","epoch","action"),&TideGameBridge::animal_action);
  ClassDB::bind_method(D_METHOD("path_to","at"),&TideGameBridge::path_to);
  ClassDB::bind_method(D_METHOD("query_at","at"),&TideGameBridge::query_at);
  ClassDB::bind_method(D_METHOD("recipe_list"),&TideGameBridge::recipe_list);
  ClassDB::bind_method(D_METHOD("cook","index"),&TideGameBridge::cook);
  ClassDB::bind_method(D_METHOD("craft_list"),&TideGameBridge::craft_list);
  ClassDB::bind_method(D_METHOD("craft","index"),&TideGameBridge::craft);
  ClassDB::bind_method(D_METHOD("seed_cart"),&TideGameBridge::seed_cart);
  ClassDB::bind_method(D_METHOD("buy_seed"),&TideGameBridge::buy_seed);
  ClassDB::bind_method(D_METHOD("fishing_supply_offers"),&TideGameBridge::fishing_supply_offers);
  ClassDB::bind_method(D_METHOD("buy_fishing_supply","offer_id","revision"),&TideGameBridge::buy_fishing_supply);
  ClassDB::bind_method(D_METHOD("elevator_data"),&TideGameBridge::elevator_data);
  ClassDB::bind_method(D_METHOD("take_elevator","floor"),&TideGameBridge::take_elevator);
  ClassDB::bind_method(D_METHOD("equip_slot","slot"),&TideGameBridge::equip_slot);
  ClassDB::bind_method(D_METHOD("eat_slot","slot"),&TideGameBridge::eat_slot);
  ClassDB::bind_method(D_METHOD("quest_list"),&TideGameBridge::quest_list);
  ClassDB::bind_method(D_METHOD("journal_data"),&TideGameBridge::journal_data);
  ClassDB::bind_method(D_METHOD("night_watch"),&TideGameBridge::night_watch);
  ClassDB::bind_method(D_METHOD("begin_night_watch","page"),&TideGameBridge::begin_night_watch);
  ClassDB::bind_method(D_METHOD("watch_bearing","token","step","bearing"),&TideGameBridge::watch_bearing);
  ClassDB::bind_method(D_METHOD("journal_begin"),&TideGameBridge::journal_begin);
  ClassDB::bind_method(D_METHOD("journal_end","epoch"),&TideGameBridge::journal_end);
  ClassDB::bind_method(D_METHOD("journal_read_explicit","content_key","epoch","event_seq"),&TideGameBridge::journal_read_explicit);
  ClassDB::bind_method(D_METHOD("quest_action","index"),&TideGameBridge::quest_action);
  ClassDB::bind_method(D_METHOD("select_hotbar","slot"),&TideGameBridge::select_hotbar);
  ClassDB::bind_method(D_METHOD("swap_slot","slot"),&TideGameBridge::swap_slot);
  ClassDB::bind_method(D_METHOD("sell","kind"),&TideGameBridge::sell);
  ClassDB::bind_method(D_METHOD("gift","npc"),&TideGameBridge::gift);
  ClassDB::bind_method(D_METHOD("date","npc"),&TideGameBridge::date);
  ClassDB::bind_method(D_METHOD("propose","npc"),&TideGameBridge::propose);
  ClassDB::bind_method(D_METHOD("claim_festival"),&TideGameBridge::claim_festival);
  ClassDB::bind_method(D_METHOD("sleep_preview","kind"),&TideGameBridge::sleep_preview);
  ClassDB::bind_method(D_METHOD("sleep","kind"),&TideGameBridge::sleep);
  ClassDB::bind_method(D_METHOD("save_game"),&TideGameBridge::save_game);
  ClassDB::bind_method(D_METHOD("confirm_save","token"),&TideGameBridge::confirm_save);
  ClassDB::bind_method(D_METHOD("cancel_pending_save"),&TideGameBridge::cancel_pending_save);
  ClassDB::bind_method(D_METHOD("load_game"),&TideGameBridge::load_game);
  ClassDB::bind_method(D_METHOD("pop_toasts"),&TideGameBridge::pop_toasts);
  ClassDB::bind_method(D_METHOD("close_interaction"),&TideGameBridge::close_interaction);
}
PackedByteArray TideGameBridge::generate_ground_rgb8(
    int64_t world_seed, int64_t /*season*/,
    const PackedByteArray& noise_l8,
    const PackedFloat32Array& coast_edges,
    const PackedByteArray& palette_rgb) {
  constexpr int W = 1280, H = 720;
  constexpr float PIXEL = 0.5f;
  if (noise_l8.size() != W * H || coast_edges.size() != W || palette_rgb.size() < 48) {
    return PackedByteArray();
  }
  PackedByteArray data;
  data.resize(W * H * 3);
  uint8_t* out = data.ptrw();
  const uint8_t* noise = noise_l8.ptr();
  const float* edges = coast_edges.ptr();
  const uint8_t* pal = palette_rgb.ptr();

  auto snap = [](float v) { return std::round(v * 2.0f) * 0.5f; };
  auto hash_xy = [](int64_t x, int64_t y, int64_t seed_val) -> int64_t {
    const uint64_t h = (uint64_t(x) * 73856093ULL) ^ (uint64_t(y) * 19349663ULL) ^
                       (uint64_t(seed_val) * 83492791ULL);
    return int64_t(h & 0x7fffffffULL);
  };
  auto put = [&](int x, int y, int pal_idx) {
    const int o = (y * W + x) * 3;
    const int p = pal_idx * 3;
    out[o] = pal[p]; out[o + 1] = pal[p + 1]; out[o + 2] = pal[p + 2];
  };

  // Palette indices:
  // 0:g0, 1:g1, 2:g2, 3:d0, 4:d1, 5:d2, 6:sand, 7:sand_dark,
  // 8:sand_speck, 9:edge, 10:road_border, 11:road_edge,
  // 12:dark_tuft, 13:light_tuft, 14:fleck_light, 15:fleck_dark
  float road_ys[W], road_ws[W];
  uint64_t x_hashes[W];
  const uint64_t seed_hash = uint64_t(world_seed) * 83492791ULL;
  for (int x = 0; x < W; ++x) {
    const float wx = float(x) * PIXEL;
    road_ys[x] = snap(248.0f + std::sin(wx * 0.014f + 0.4f) * 3.0f + std::sin(wx * 0.031f) * 1.5f);
    road_ws[x] = 5.5f + snap(std::sin(wx * 0.063f) * 0.6f);
    x_hashes[x] = (uint64_t(x) * 73856093ULL) ^ seed_hash;
  }

  int off = 0;
  for (int y = 0; y < H; ++y) {
    const float wy = float(y) * PIXEL;
    const uint64_t y_hash = uint64_t(y) * 19349663ULL;
    const bool check_road = wy > 208.0f;
    const bool check_spurs = wy >= 224.0f;
    const bool check_mine = wy <= 295.0f;
    const int row_off = y * W;
    for (int x = 0; x < W; ++x) {
      const float wx = float(x) * PIXEL;
      const float coast_edge = edges[x];
      const float n = float(noise[row_off + x]) * (2.0f / 255.0f) - 1.0f;
      const int64_t h = int64_t((x_hashes[x] ^ y_hash) & 0x7fffffffULL);
      int idx;
      if (wy < coast_edge) {
        if (h % 151 == 0) idx = 8;
        else if (n > -0.35f) idx = 6;
        else idx = 7;
      } else if (wy < coast_edge + PIXEL) {
        idx = 9;
      } else if (n > 0.18f) {
        idx = 1;
      } else if (n < -0.18f) {
        idx = 2;
      } else {
        idx = 0;
      }

      if (check_road) {
        const float road_y = road_ys[x];
        const float road_w = road_ws[x];
        float dist = std::fabs(wy - road_y);
        if (check_mine && wy >= road_y) {
          const float mine_x = 568.0f + std::sin((wy - road_y) * 0.05f) * 2.0f;
          dist = std::min(dist, std::fabs(wx - mine_x) + 2.5f);
        }
        if (check_spurs && wy <= road_y + 1.0f) {
          if (wy >= 240.0f) dist = std::min(dist, std::fabs(wx - 72.0f) + 2.7f);
          if (wy >= 232.0f) dist = std::min(dist, std::fabs(wx - 160.0f) + 2.7f);
          if (wy >= 228.0f) dist = std::min(dist, std::fabs(wx - 232.0f) + 2.7f);
          dist = std::min(dist, std::fabs(wx - 112.0f) + 2.7f);
        }
        if (dist <= road_w + PIXEL) {
          if (dist > road_w) idx = 10;
          else if (dist > road_w - 1.0f) idx = (h % 5 != 0) ? 11 : 0;
          else if (h % 49 == 0) idx = 4;
          else if (h % 103 == 0) idx = 5;
          else idx = 3;
        }
      }
      const int p = idx * 3;
      out[off] = pal[p]; out[off + 1] = pal[p + 1]; out[off + 2] = pal[p + 2];
      off += 3;
    }
  }

  for (int i = 0; i < 1150; ++i) {
    const int x = 16 + int(hash_xy(i, 83, world_seed) % 1248);
    const int y = 410 + int(hash_xy(i, 137, world_seed) % 294);
    const int po = (y * W + x) * 3;
    const uint8_t pr = out[po], pg = out[po + 1], pb = out[po + 2];
    const bool is_grass =
        (pr == pal[0] && pg == pal[1] && pb == pal[2]) ||
        (pr == pal[3] && pg == pal[4] && pb == pal[5]) ||
        (pr == pal[6] && pg == pal[7] && pb == pal[8]);
    if (!is_grass) continue;
    put(x - 1, y, 12); put(x, y - 1, 12); put(x, y, 12); put(x + 1, y, 12); put(x + 1, y - 2, 12);
    put(x, y - 2, 13); put(x + 2, y - 1, 13);
  }
  for (int i = 0; i < 210; ++i) {
    const int x = 14 + int(hash_xy(i, 29, world_seed) % 1250);
    const int y = 198 + int(hash_xy(i, 47, world_seed) % 182);
    put(x, y, 14);
    if (i % 3 == 0) put(x + 1, y, 15);
  }
  return data;
}

PackedByteArray TideGameBridge::generate_coastal_ground_rgb8(
    int64_t world_seed, int64_t season, float land_y,
    const PackedByteArray& noise_l8,
    const PackedFloat32Array& edge_ys,
    const PackedByteArray& palette_rgb) {
  constexpr int W = 1280, H = 720;
  constexpr float PIXEL = 0.5f;
  // Palette indices (14 RGB triplets = 42 bytes):
  // 0:grass_mid, 1:grass_light, 2:grass_dark, 3:grass_deep, 4:tuft_hi,
  // 5:shore_lip, 6:sand_dry, 7:sand_mid, 8:sand_damp, 9:sand_hi, 10:sand_speck,
  // 11:flower_a, 12:flower_b, 13:flower_c
  if (!std::isfinite(land_y) || noise_l8.size() != W * H || edge_ys.size() != W || palette_rgb.size() < 42) {
    return PackedByteArray();
  }
  PackedByteArray data;
  data.resize(W * H * 3);
  uint8_t* out = data.ptrw();
  const uint8_t* noise = noise_l8.ptr();
  const float* edges = edge_ys.ptr();
  const uint8_t* pal = palette_rgb.ptr();

  auto hash_xy = [](int64_t x, int64_t y, uint64_t seed_val) -> int64_t {
    const uint64_t h = (uint64_t(x) * 73856093ULL) ^ (uint64_t(y) * 19349663ULL) ^
                       (seed_val * 83492791ULL);
    return int64_t(h & 0x7fffffffULL);
  };
  auto put = [&](int x, int y, int pal_idx) {
    if (x < 0 || x >= W || y < 0 || y >= H) return;
    const int o = (y * W + x) * 3;
    const int p = pal_idx * 3;
    out[o] = pal[p]; out[o + 1] = pal[p + 1]; out[o + 2] = pal[p + 2];
  };
  static constexpr float kBayer[4][4] = {
    {-0.4375f,  0.0625f, -0.3125f,  0.1875f},
    { 0.3125f, -0.1875f,  0.4375f, -0.0625f},
    {-0.2500f,  0.2500f, -0.3750f,  0.1250f},
    { 0.5000f,  0.0000f,  0.3750f, -0.1250f}
  };

  uint64_t x_hashes[W];
  const uint64_t useed = uint64_t(world_seed);
  const uint64_t seed_hash = useed * 83492791ULL;
  for (int x = 0; x < W; ++x) x_hashes[x] = (uint64_t(x) * 73856093ULL) ^ seed_hash;

  int off = 0;
  for (int y = 0; y < H; ++y) {
    const float wy = float(y) * PIXEL;
    const uint64_t y_hash = uint64_t(y) * 19349663ULL;
    const int row_off = y * W;
    const float* bayer_row = kBayer[y & 3];
    for (int x = 0; x < W; ++x) {
      const float edge = edges[x];
      const float n = float(noise[row_off + x]) * (2.0f / 255.0f) - 1.0f;
      const int64_t h = int64_t((x_hashes[x] ^ y_hash) & 0x7fffffffULL);
      const float org_dither = (float(h & 255) * (1.0f / 255.0f) - 0.5f) * 0.20f;
      const float dither = bayer_row[x & 3] * 0.06f + org_dither * 0.55f;
      int idx;
      if (wy < edge - 0.5f) {
        // Beach & tidal flats: organic layered sand zones without regular checkerboard bands.
        const float dist_below_dike = land_y - wy;
        const float damp_mix = (dist_below_dike - 22.0f) / 30.0f + n * 0.30f + org_dither;
        const float dry_mix = (14.0f - dist_below_dike) / 16.0f + n * 0.28f + org_dither;
        if (h % 211 == 0) idx = 10;
        else if (h % 317 == 0) idx = 9;
        else if (damp_mix > 0.58f) idx = 8;
        else if (dry_mix > 0.28f) idx = 6;
        else idx = 7;
      } else if (wy < edge) {
        // Crisp 1-pixel shadow lip directly beneath the shoreline turf rim.
        idx = (h % 3 == 0) ? 7 : 10;
      } else if (wy < edge + 1.0f) {
        // Crisp pixel-art shoreline turf berm edge (no blurry smoothstep smear).
        idx = (n + dither > 0.12f) ? 2 : 5;
      } else {
        // Layered 16-bit coastal meadow turf with subtle sunlit/dappled variation.
        const float v = n + dither;
        if (v > 0.34f) idx = 1;
        else if (v < -0.34f) idx = 2;
        else idx = 0;
      }
      const int p = idx * 3;
      out[off] = pal[p]; out[off + 1] = pal[p + 1]; out[off + 2] = pal[p + 2];
      off += 3;
    }
  }

  // Handcrafted pixel grass tufts across the coastal meadow.
  const double land_px = std::clamp(double(land_y) * 2.0, -1000.0, double(H) + 1000.0);
  const int grass_min_y = std::clamp(int(std::ceil(land_px)) + 6, 12, H - 10);
  const int grass_span = std::max(1, H - 10 - grass_min_y);
  for (int i = 0; i < 2050; ++i) {
    const int x = 10 + int(hash_xy(i, 83, world_seed) % (W - 20));
    const int y = grass_min_y + int(hash_xy(i, 137, world_seed) % grass_span);
    const float wy = float(y) * PIXEL;
    if (wy < edges[x] + 2.5f) continue;
    const int style = int(hash_xy(i, 19, world_seed) % 5);
    if (style == 0 || style == 1) {
      // Classic 3-blade coastal grass tuft with shaded root & sunlit tip.
      put(x - 1, y, 3); put(x, y, 3); put(x + 1, y, 3);
      put(x - 1, y - 1, 2); put(x, y - 1, 3); put(x + 1, y - 1, 2);
      put(x, y - 2, 4); put(x + 2, y - 1, 4);
    } else if (style == 2 || style == 3) {
      // Compact 2-blade windswept tuft.
      put(x, y, 3); put(x + 1, y, 3);
      put(x - 1, y - 1, 4); put(x + 1, y - 1, 4);
    } else {
      // Soft clover / dappled turf patch.
      put(x, y, 2); put(x + 1, y, 4); put(x - 1, y + 1, 3); put(x + 2, y + 1, 2);
    }
  }

  // Subtle seasonal meadow accents (daisies/blossoms in spring/summer, fallen leaves in autumn, frost in winter).
  const int accent_count = (season == 3) ? 140 : 240;
  for (int i = 0; i < accent_count; ++i) {
    const int x = 14 + int(hash_xy(i, 211, useed + 7ULL) % (W - 28));
    const int y = grass_min_y + 4 + int(hash_xy(i, 269, useed + 11ULL) % std::max(1, grass_span - 8));
    const float wy = float(y) * PIXEL;
    if (wy < edges[x] + 4.0f) continue;
    const int col_idx = 11 + int(hash_xy(i, 41, useed) % 3);
    if (season == 2) {
      // Autumn fallen leaf speck (2-3 px)
      put(x, y, 3); put(x, y - 1, col_idx); put(x + 1, y - 1, col_idx);
    } else if (season == 3) {
      // Winter crisp snowdrift crescent
      put(x - 1, y, 12); put(x, y, 12); put(x + 1, y, 12);
      put(x, y - 1, 11); put(x + 1, y - 1, 11);
    } else {
      // Tiny meadow wildflower cluster (2x2 crown on 2px leaf base)
      put(x - 1, y + 1, 3); put(x, y + 1, 2); put(x + 1, y + 1, 3);
      put(x, y, col_idx);
      if (i % 3 == 0) put(x + 2, y - 1, (col_idx == 11) ? 12 : 11);
    }
  }

  // Beach sand ripples, tiny shells, and smooth beach pebbles above the shore edge.
  const int sand_max_y = std::clamp(int(std::floor(land_px)) - 4, 24, H - 12);
  const int sand_min_y = 24;
  const int sand_span = std::max(1, sand_max_y - sand_min_y);
  for (int i = 0; i < 360; ++i) {
    const int x = 12 + int(hash_xy(i, 31, useed + 3ULL) % (W - 24));
    const int y = sand_min_y + int(hash_xy(i, 59, useed + 5ULL) % sand_span);
    if (float(y) * PIXEL >= edges[x] - 2.0f) continue;
    const int kind = int(hash_xy(i, 73, useed) % 4);
    if (kind < 2) {
      // Gentle horizontal wind/tide sand ripple
      const int len = 3 + (i % 4);
      for (int dx = 0; dx < len; ++dx) {
        put(x + dx, y, 9);
        put(x + dx + 1, y + 1, 10);
      }
    } else if (kind == 2) {
      // Tiny bleached coastal shell speck
      put(x, y, 9); put(x + 1, y, 9); put(x + 1, y + 1, 10);
    } else {
      // Smooth wave-worn pebble
      put(x, y, 10); put(x + 1, y, 10); put(x, y - 1, 9);
    }
  }
  return data;
}

PackedByteArray TideGameBridge::paint_coastal_roads_rgb8(
    const PackedByteArray& base_rgb,
    const PackedFloat32Array& segments,
    int64_t world_seed, int64_t season,
    const PackedByteArray& road_palette_rgb) {
  constexpr int W = 1280, H = 720;
  constexpr float PIXEL = 0.5f;
  // Palette layout (15 RGB triplets = 45 bytes):
  // Village (0..4): 0:stone_mid, 1:stone_hi, 2:stone_dark, 3:mortar, 4:curb
  // Farm    (5..8): 5:dirt_mid, 6:dirt_hi, 7:dirt_dark, 8:pebble
  // Mine   (9..12): 9:gravel_mid, 10:gravel_hi, 11:gravel_dark, 12:edge
  // Verge (13..14): 13:verge_dark, 14:verge_hi
  if (base_rgb.size() != W * H * 3 || segments.is_empty() || (segments.size() % 6) != 0 ||
      road_palette_rgb.size() < 45) {
    return base_rgb;
  }

  PackedByteArray out_buf(base_rgb);
  uint8_t* out = out_buf.ptrw();
  const float* segs = segments.ptr();
  const int seg_count = segments.size() / 6;
  const uint8_t* pal = road_palette_rgb.ptr();

  std::vector<float> best_in(size_t(W) * size_t(H), -100.0f);
  std::vector<uint8_t> best_style(size_t(W) * size_t(H), 255);
  int g_x0 = W, g_y0 = H, g_x1 = -1, g_y1 = -1;

  for (int i = 0; i < seg_count; ++i) {
    const float ax = segs[i * 6 + 0];
    const float ay = segs[i * 6 + 1];
    const float bx = segs[i * 6 + 2];
    const float by = segs[i * 6 + 3];
    const float half_w = segs[i * 6 + 4];
    const float style_raw = segs[i * 6 + 5];
    if (!std::isfinite(ax) || !std::isfinite(ay) || !std::isfinite(bx) ||
        !std::isfinite(by) || !std::isfinite(half_w) || !std::isfinite(style_raw) || half_w <= 0.0f) {
      continue;
    }
    const uint8_t style = static_cast<uint8_t>(std::clamp(int(std::floor(std::clamp(style_raw, 0.0f, 3.0f) + 0.5f)), 0, 3));
    const float abx = bx - ax;
    const float aby = by - ay;
    const float len2 = abx * abx + aby * aby;
    const float inv_len2 = (std::isfinite(len2) && len2 > 1e-6f) ? (1.0f / len2) : 0.0f;
    const float pad = half_w + 3.0f;
    const float reject_r = half_w + 2.501f;
    const float reject_r2 = reject_r * reject_r;
    if (!std::isfinite(pad) || !std::isfinite(reject_r2) || !std::isfinite(len2)) {
      continue;
    }
    const double min_px_x = (std::min(double(ax), double(bx)) - double(pad)) / double(PIXEL);
    const double max_px_x = (std::max(double(ax), double(bx)) + double(pad)) / double(PIXEL);
    const double min_px_y = (std::min(double(ay), double(by)) - double(pad)) / double(PIXEL);
    const double max_px_y = (std::max(double(ay), double(by)) + double(pad)) / double(PIXEL);
    if (max_px_x < 0.0 || min_px_x > double(W - 1) || max_px_y < 0.0 || min_px_y > double(H - 1)) {
      continue;
    }
    const int x0 = std::clamp(int(std::floor(std::clamp(min_px_x, 0.0, double(W - 1)))), 0, W - 1);
    const int x1 = std::clamp(int(std::ceil(std::clamp(max_px_x, 0.0, double(W - 1)))), 0, W - 1);
    const int y0 = std::clamp(int(std::floor(std::clamp(min_px_y, 0.0, double(H - 1)))), 0, H - 1);
    const int y1 = std::clamp(int(std::ceil(std::clamp(max_px_y, 0.0, double(H - 1)))), 0, H - 1);
    if (x0 > x1 || y0 > y1) continue;
    g_x0 = std::min(g_x0, x0);
    g_x1 = std::max(g_x1, x1);
    g_y0 = std::min(g_y0, y0);
    g_y1 = std::max(g_y1, y1);

    for (int y = y0; y <= y1; ++y) {
      const float wy = float(y) * PIXEL;
      const float wy_term = (wy - ay) * aby;
      const size_t row_off = size_t(y) * size_t(W);
      for (int x = x0; x <= x1; ++x) {
        const float wx = float(x) * PIXEL;
        float t = 0.0f;
        if (inv_len2 > 0.0f) {
          t = std::clamp(((wx - ax) * abx + wy_term) * inv_len2, 0.0f, 1.0f);
        }
        const float cx = ax + abx * t;
        const float cy = ay + aby * t;
        const float dx = wx - cx;
        const float dy = wy - cy;
        const float d2 = dx * dx + dy * dy;
        if (d2 >= reject_r2) continue;
        const float dist = std::sqrt(d2);
        const float signed_in = half_w - dist;
        if (signed_in <= -2.5f) continue;

        const size_t idx = row_off + size_t(x);
        const uint8_t cur_st = best_style[idx];
        const float cur_in = best_in[idx];
        // Village flagstones smoothly claim junctions over minor farm/mine branches.
        if (style == 0) {
          if (signed_in > -0.25f) {
            if (cur_st != 0) {
              best_style[idx] = 0;
              best_in[idx] = std::max(cur_in, signed_in);
            } else if (signed_in > cur_in) {
              best_in[idx] = signed_in;
            }
          } else if (signed_in > cur_in && cur_st == 255) {
            best_style[idx] = 0;
            best_in[idx] = signed_in;
          }
        } else {
          if (cur_st == 0 && cur_in > -0.2f) {
            if (signed_in > cur_in) best_in[idx] = signed_in;
          } else if (signed_in > cur_in) {
            best_in[idx] = signed_in;
            best_style[idx] = style;
          }
        }
      }
    }
  }

  if (g_x0 > g_x1 || g_y0 > g_y1) return out_buf;

  const uint64_t useed = uint64_t(world_seed);
  const uint64_t useason = uint64_t(season);
  auto hash_xy = [](int64_t x, int64_t y, uint64_t seed_val) -> int64_t {
    const uint64_t h = (uint64_t(x) * 73856093ULL) ^ (uint64_t(y) * 19349663ULL) ^
                       (seed_val * 83492791ULL);
    return int64_t(h & 0x7fffffffULL);
  };
  auto grid_val = [&](int ix, int iy) -> float {
    const int64_t h = hash_xy(ix, iy, useed + 409ULL);
    return float(h & 255) * (2.0f / 255.0f) - 1.0f;
  };
  auto smooth_noise = [&](float wx, float wy) -> float {
    const int ix = int(std::floor(wx));
    const int iy = int(std::floor(wy));
    const float fx = wx - float(ix);
    const float fy = wy - float(iy);
    const float ux = fx * fx * (3.0f - 2.0f * fx);
    const float uy = fy * fy * (3.0f - 2.0f * fy);
    const float a = grid_val(ix, iy);
    const float b = grid_val(ix + 1, iy);
    const float c = grid_val(ix, iy + 1);
    const float d = grid_val(ix + 1, iy + 1);
    return (a + (b - a) * ux) * (1.0f - uy) + (c + (d - c) * ux) * uy;
  };
  auto blend_pal = [&](size_t rgb_off, int pal_idx, float t) {
    const int p = pal_idx * 3;
    const float inv = 1.0f - t;
    out[rgb_off + 0] = static_cast<uint8_t>(std::clamp(int(std::round(out[rgb_off + 0] * inv + pal[p + 0] * t)), 0, 255));
    out[rgb_off + 1] = static_cast<uint8_t>(std::clamp(int(std::round(out[rgb_off + 1] * inv + pal[p + 1] * t)), 0, 255));
    out[rgb_off + 2] = static_cast<uint8_t>(std::clamp(int(std::round(out[rgb_off + 2] * inv + pal[p + 2] * t)), 0, 255));
  };
  auto set_pal = [&](size_t rgb_off, int pal_idx) {
    const int p = pal_idx * 3;
    out[rgb_off + 0] = pal[p + 0];
    out[rgb_off + 1] = pal[p + 1];
    out[rgb_off + 2] = pal[p + 2];
  };
  auto mix_pal = [&](size_t rgb_off, int pal_a, int pal_b, float t) {
    const int pa = pal_a * 3;
    const int pb = pal_b * 3;
    const float inv = 1.0f - t;
    out[rgb_off + 0] = static_cast<uint8_t>(std::clamp(int(std::round(pal[pa + 0] * inv + pal[pb + 0] * t)), 0, 255));
    out[rgb_off + 1] = static_cast<uint8_t>(std::clamp(int(std::round(pal[pa + 1] * inv + pal[pb + 1] * t)), 0, 255));
    out[rgb_off + 2] = static_cast<uint8_t>(std::clamp(int(std::round(pal[pa + 2] * inv + pal[pb + 2] * t)), 0, 255));
  };
  auto scale_set_pal = [&](size_t rgb_off, int pal_idx, float mul) {
    const int p = pal_idx * 3;
    out[rgb_off + 0] = static_cast<uint8_t>(std::clamp(int(std::round(pal[p + 0] * mul)), 0, 255));
    out[rgb_off + 1] = static_cast<uint8_t>(std::clamp(int(std::round(pal[p + 1] * mul)), 0, 255));
    out[rgb_off + 2] = static_cast<uint8_t>(std::clamp(int(std::round(pal[p + 2] * mul)), 0, 255));
  };

  for (int y = g_y0; y <= g_y1; ++y) {
    const float wy = float(y) * PIXEL;
    const size_t row_off = size_t(y) * size_t(W);
    for (int x = g_x0; x <= g_x1; ++x) {
      const size_t idx = row_off + size_t(x);
      const uint8_t st = best_style[idx];
      if (st == 255) continue;
      const float dist_in = best_in[idx];
      if (dist_in < -2.1f) continue;

      const float wx = float(x) * PIXEL;
      const int64_t h = hash_xy(x, y, useed + useason * 97ULL);
      const float n = smooth_noise(wx * 0.42f, wy * 0.42f);
      const float n_fine = smooth_noise(wx * 1.15f + 13.0f, wy * 1.15f - 7.0f);
      const float wobble = (st == 0) ? (n * 0.14f) : (st == 1) ? (n * 0.52f + n_fine * 0.14f) : (st == 3) ? (n * 0.34f + n_fine * 0.10f) : (n * 0.65f + n_fine * 0.18f);
      const float eff = dist_in + wobble;
      const size_t rgb_off = idx * 3;
      const float gx = (x > 0 && x + 1 < W) ? (best_in[idx + 1] - best_in[idx - 1]) : 0.0f;
      const float gy = (y > 0 && y + 1 < H) ? (best_in[idx + W] - best_in[idx - W]) : 0.0f;
      const bool horiz_edge = std::abs(gy) >= std::abs(gx);
      const int along_px = horiz_edge ? x : y;

      if (st == 0) {
        // Coastal stone boulevard with raised segmented 3D curbstones & outer grass contact shadow.
        if (eff < -1.32f) {
          continue;
        } else if (eff < -0.78f) {
          out[rgb_off + 0] = static_cast<uint8_t>(out[rgb_off + 0] * 0.78f);
          out[rgb_off + 1] = static_cast<uint8_t>(out[rgb_off + 1] * 0.78f);
          out[rgb_off + 2] = static_cast<uint8_t>(out[rgb_off + 2] * 0.78f);
          if ((h % 8) == 0) blend_pal(rgb_off, 13, 0.55f);
        } else if (eff < -0.32f) {
          const bool is_joint = (along_px % 7) == 0;
          if (is_joint) scale_set_pal(rgb_off, 3, 0.78f);
          else mix_pal(rgb_off, 3, 4, 0.45f);
        } else if (eff < 0.62f) {
          const int block_idx = along_px / 7;
          const bool is_joint = (along_px % 7) == 0;
          const int64_t ch = hash_xy(block_idx, horiz_edge ? 11 : 29, useed + useason * 31ULL);
          if (is_joint) {
            scale_set_pal(rgb_off, 3, 0.88f);
          } else if (eff < 0.05f) {
            mix_pal(rgb_off, 1, 0, (ch % 3 == 0) ? 0.20f : 0.45f);
          } else {
            mix_pal(rgb_off, 0, 1, (ch % 3 == 0) ? 0.55f : 0.18f);
          }
        } else if (eff < 0.92f) {
          if ((h % 19) == 0) set_pal(rgb_off, 13);
          else set_pal(rgb_off, 3);
        } else {
          // Staggered 16-bit sunlit coastal ashlar pavers with rare mossy joints.
          const int brick_row = y / 5;
          const int bx = x + ((brick_row & 1) * 4);
          const int brick_col = bx / 8;
          const int lx = bx % 8;
          const int ly = y % 5;
          const int64_t bh = hash_xy(brick_col, brick_row, useed + 17ULL);
          if (ly == 4 || lx == 7) {
            if ((h % 17) == 0) set_pal(rgb_off, 13);
            else set_pal(rgb_off, ((bh % 6) == 0) ? 2 : 3);
          } else if (ly == 0) {
            set_pal(rgb_off, ((bh % 7) == 0) ? 0 : 1);
          } else {
            int stone_idx = 0;
            if ((bh % 4) == 0) stone_idx = 1;
            else if ((bh % 5) == 1) stone_idx = 2;
            if ((h % 41) == 0) stone_idx = 2;
            set_pal(rgb_off, stone_idx);
          }
        }
      } else if (st == 3) {
        // Village footpaths: rhythmic cobblestone curbstones framing inlaid flagstones & gravel.
        if (eff < -0.95f) {
          continue;
        } else if (eff < -0.45f) {
          out[rgb_off + 0] = static_cast<uint8_t>(out[rgb_off + 0] * 0.84f);
          out[rgb_off + 1] = static_cast<uint8_t>(out[rgb_off + 1] * 0.84f);
          out[rgb_off + 2] = static_cast<uint8_t>(out[rgb_off + 2] * 0.84f);
          if ((h % 9) == 0) blend_pal(rgb_off, 13, 0.55f);
        } else if (eff < 0.55f) {
          const int cobble_pos = along_px % 5;
          const int c_id = along_px / 5;
          const int64_t ch = hash_xy(c_id, horiz_edge ? 17 : 41, useed + useason * 19ULL);
          if (cobble_pos == 0) {
            blend_pal(rgb_off, 3, 0.68f);
          } else if (eff < 0.0f) {
            set_pal(rgb_off, 2);
          } else if (eff < 0.30f) {
            set_pal(rgb_off, (ch % 3 == 0) ? 1 : 0);
          } else {
            blend_pal(rgb_off, 3, 0.65f);
          }
        } else {
          const int cw = 6, ch = 5;
          const int fy = y / ch;
          const int sx = x + ((fy & 1) * 3);
          const int fx = sx / cw;
          const int64_t fh = hash_xy(fx, fy, useed + 71ULL);
          const float jx = (float(fh & 7) - 3.5f) * 0.14f;
          const float jy = (float((fh >> 3) & 7) - 3.5f) * 0.14f;
          const float u = (float(sx % cw) + 0.5f) / float(cw) - 0.5f + jx;
          const float v = (float(y % ch) + 0.5f) / float(ch) - 0.5f + jy;
          const float r2 = u * u * 1.15f + v * v * 1.45f;
          if ((fh % 9) != 0 && r2 < 0.17f) {
            if (v < -0.15f && (fh % 3) == 0) set_pal(rgb_off, 1);
            else if ((fh % 4) == 1) set_pal(rgb_off, 2);
            else set_pal(rgb_off, 0);
          } else if ((fh % 9) != 0 && r2 < 0.24f) {
            set_pal(rgb_off, 3);
          } else {
            int grv = ((h % 7) == 0) ? 8 : ((n > 0.0f) ? 6 : 5);
            if ((h % 29) == 0) grv = 11;
            set_pal(rgb_off, grv);
          }
        }
      } else if (st == 1) {
        // Farm lanes: warm sandy loam track with rustic tucked fieldstones along the grass curb.
        if (eff < -0.85f) {
          continue;
        } else if (eff < -0.35f) {
          out[rgb_off + 0] = static_cast<uint8_t>(out[rgb_off + 0] * 0.86f);
          out[rgb_off + 1] = static_cast<uint8_t>(out[rgb_off + 1] * 0.86f);
          out[rgb_off + 2] = static_cast<uint8_t>(out[rgb_off + 2] * 0.86f);
          if ((h % 11) == 0) set_pal(rgb_off, 13);
          else if ((h % 17) == 0) set_pal(rgb_off, 14);
        } else if (eff < 0.52f) {
          const int fpos = along_px % 6;
          const int fid = along_px / 6;
          const int64_t fh = hash_xy(fid, horiz_edge ? 53 : 79, useed);
          if ((fh % 4) != 0 && fpos >= 1 && fpos <= 4 && eff > -0.15f) {
            set_pal(rgb_off, eff < 0.12f ? 8 : ((fh % 3 == 0) ? 0 : 2));
          } else {
            blend_pal(rgb_off, 7, 0.68f);
          }
        } else {
          int farm_idx = 5;
          const float rut_band = std::abs(dist_in - 1.15f);
          if (rut_band < 0.42f && n_fine < 0.35f) farm_idx = 7;
          else if (eff > 1.75f && (n + n_fine * 0.4f) > -0.10f) farm_idx = 6;
          else if ((n < -0.28f) || ((h % 23) == 0 && eff < 1.1f)) farm_idx = 7;
          set_pal(rgb_off, farm_idx);
          if ((h % 97) == 0 && eff > 0.8f) {
            set_pal(rgb_off, 8);
            if (x + 1 < W) set_pal(rgb_off + 3, 8);
          }
        }
      } else {
        // Mine tracks: limestone rock curb stones framing weathered gravel track.
        if (eff < -0.90f) {
          continue;
        } else if (eff < -0.40f) {
          out[rgb_off + 0] = static_cast<uint8_t>(out[rgb_off + 0] * 0.85f);
          out[rgb_off + 1] = static_cast<uint8_t>(out[rgb_off + 1] * 0.85f);
          out[rgb_off + 2] = static_cast<uint8_t>(out[rgb_off + 2] * 0.85f);
          if ((h % 8) == 0) blend_pal(rgb_off, 13, 0.55f);
        } else if (eff < 0.55f) {
          const int mpos = along_px % 6;
          const int mid = along_px / 6;
          const int64_t mh = hash_xy(mid, horiz_edge ? 61 : 89, useed);
          if (mpos != 0 && (mh % 5) != 0 && eff > -0.15f) {
            set_pal(rgb_off, eff < 0.12f ? 12 : ((mh % 2 == 0) ? 10 : 9));
          } else {
            blend_pal(rgb_off, 12, 0.58f);
          }
        } else {
          int mine_idx = 9;
          if (eff > 1.35f && n > 0.05f) mine_idx = 10;
          else if ((h % 11) == 0) mine_idx = 11;
          else if ((h % 19) == 0) mine_idx = 10;
          if (eff < 1.05f) {
            blend_pal(rgb_off, mine_idx, 0.72f);
          } else {
            set_pal(rgb_off, mine_idx);
          }
        }
      }
    }
  }
  return out_buf;
}

TideGameBridge::SnapshotKeys::SnapshotKeys()
    : seed("seed"), clock("clock"), season("season"), season_name("season_name"),
      season_day("season_day"), year("year"), day("day"), minute("minute"), weather("weather"),
      tide_phase("tide_phase"), tide_name("tide_name"), tide_height("tide_height"),
      waterline("waterline"), flats_walkable("flats_walkable"),
      tide_deep_exposed("tide_deep_exposed"), tide_typhoon_surge("tide_typhoon_surge"),
      tide_early_rise("tide_early_rise"),
      tide_hint("tide_hint"), tide_forecast_unlocked("tide_forecast_unlocked"),
      minutes_to_next_low("minutes_to_next_low"), minutes_to_next_high("minutes_to_next_high"),
      next_low_tide_minute("next_low_tide_minute"),
      is_spring_tide("is_spring_tide"), spring_tide_soon("spring_tide_soon"),
      tide_forecast("tide_forecast"),
      ecology("ecology"), ecology_percent("ecology_percent"), ecology_grade("ecology_grade"),
      last_bin_settlement("last_bin_settlement"), waterline_samples("waterline_samples"),
      has_boat("has_boat"), in_boat("in_boat"), has_bus("has_bus"),
      has_greenhouse("has_greenhouse"), money("money"), stamina("stamina"), hp("hp"), hp_max("hp_max"),
      knockout_count("knockout_count"), rescue_count("rescue_count"),
      food_buff("food_buff"), food_buff_name("food_buff_name"), food_buff_days("food_buff_days"),
      farm_layout("farm_layout"), farm_layout_name("farm_layout_name"),
      farm_allows_sprinkler("farm_allows_sprinkler"),
      pending_profession_skill("pending_profession_skill"),
      pending_profession_tier("pending_profession_tier"),
      scene_key("scene_key"), scene_name("scene_name"),
      museum("museum"), husbandry("husbandry"), fishing("fishing"),
      community_rewards("community_rewards"),
      player("player"), facing("facing"), moving("moving"), sitting("sitting"),
      trade_kind("trade_kind"), hotbar("hotbar"),
      has_save("has_save"), save_status("save_status"), save_access_error("save_access_error"),
      inventory("inventory"), prompt("prompt"),
      npcs("npcs"), rocks("rocks"), bubbles("bubbles"), drift("drift"),
      farm("farm"), greenhouse_farm("greenhouse_farm"), farm_focus("farm_focus"),
      scarecrow("scarecrow"),
      machines("machines"), machine_sites("machine_sites"), machine_focus("machine_focus"),
      mine("mine"), mine_story_seen("mine_story_seen"),
      cart_today("cart_today"), shipping_count("shipping_count"),
      shipping_used("shipping_used"), shipping_capacity("shipping_capacity"),
      plots("plots"), fruit_trees("fruit_trees"), places("places"),
      layout_geometry("layout_geometry"),
      title("title"), verb("verb"), pos("pos"), kind("kind"), index("index"),
      is_fishing_precast_target("is_fishing_precast_target"),
      artifact_count("artifact_count"), artifact_total("artifact_total"),
      mineral_count("mineral_count"), mineral_total("mineral_total"), total_count("total_count"),
      minecart_unlocked("minecart_unlocked"), quarry_unlocked("quarry_unlocked"),
      pond_fish_id("pond_fish_id"), pond_fish_name("pond_fish_name"),
      pond_ready("pond_ready"), pond_upgraded("pond_upgraded"),
      settle_day("settle_day"), total_earned("total_earned"),
      total_items("total_items"), entries("entries"),
      id("id"), name("name"), quality("quality"), quality_name("quality_name"),
      count("count"), unit_price("unit_price"), subtotal("subtotal"),
      tilled("tilled"), watered("watered"), crop("crop"), stage("stage"),
      need("need"), ready("ready"), fertilized("fertilized"), fert_tier("fert_tier"),
      speed_gro("speed_gro"), sprinkler_tier("sprinkler_tier"), giant("giant"),
      plant_name("plant_name"), plant_allowed("plant_allowed"), domain("domain"),
      floor("floor"), max_floor("max_floor"), elevator("elevator"), lift("lift"),
      elevator_available("elevator_available"),
      light_radius("light_radius"), attack_cooldown("attack_cooldown"),
      weapon_name("weapon_name"), weapon_icon("weapon_icon"),
      door("door"), ladder("ladder"), mobs("mobs"),
      max_hp("max_hp"), dead("dead"), fled("fled"), fleeing("fleeing"),
      windup("windup"), attack_target("attack_target"), phase("phase"),
      v_present("present"), v_missing("missing"), v_unavailable("unavailable"),
      v_outdoor("outdoor"), v_greenhouse("greenhouse"),
      icon("icon"), value("value"), fresh("fresh"),
      zhen_sale_status("zhen_sale_status"), zhen_sale_text("zhen_sale_text"),
      equipable("equipable"), edible("edible"), equipped("equipped"),
      category("category"), growing_info("growing_info"),
      role("role"), relation("relation"), flipped("flipped"), replaced("replaced"),
      looted("looted"), dug("dug"), taken("taken"),
      occupied("occupied"), growth("growth"), broken("broken"), drop("drop"), sprite("sprite"),
      tapped("tapped"), harvested("harvested"), blocked("blocked"),
      sap_kind("sap_kind"), sap_ready_abs_day("sap_ready_abs_day"),
      sap_ready("sap_ready"), fruit_ready("fruit_ready"),
      output("output"), output_name("output_name"), output_icon("output_icon"),
      days_left("days_left"), have_kit("have_kit"), placing("placing"), plan("plan"),
      active("active"), paused("paused"), session_id("session_id"), epoch("epoch"),
      scene("scene"), spot_index("spot_index"), spot_name("spot_name"),
      water("water"), water_name("water_name"), rod_tier("rod_tier"), rod_name("rod_name"),
      bait_id("bait_id"), bait_name("bait_name"), bait_count("bait_count"),
      bait_policy("bait_policy"), bait_policy_label("bait_policy_label"),
      bait_kind("bait_kind"), bait_slot("bait_slot"), bait_loss_per_second("bait_loss_per_second"),
      bait_effect_text("bait_effect_text"), prepared_bait_kind("prepared_bait_kind"),
      prepared_bait_id("prepared_bait_id"), prepared_bait_name("prepared_bait_name"),
      prepared_bait_effect_text("prepared_bait_effect_text"),
      prepared_bait_count("prepared_bait_count"), hooks("hooks"),
      item_id("item_id"), passive("passive"),
      bar_center("bar_center"), bar_min("bar_min"), bar_max("bar_max"),
      fish_center("fish_center"), progress("progress"), inside("inside"),
      confirm_threshold("confirm_threshold"), auto_threshold("auto_threshold"),
      can_confirm("can_confirm"), code("code"), message("message"),
      v_no_bait(str("无饵")), v_bait_policy("selected_hotbar_optional"),
      v_bait_policy_label(str("从快捷栏选饵；无饵也可")),
      v_paused("paused"), v_active("active"), v_terminal("terminal"),
      v_idle("idle"), v_unsupported("unsupported"),
      accepted("accepted"), action("action"), actual_pos("actual_pos"), actual_scene("actual_scene"), added("added"),
      allows_sprinkler("allows_sprinkler"), animal_area("animal_area"), animals("animals"), area("area"), area_id("area_id"),
      artifact_count_after("artifact_count_after"), at("at"), auto_collect("auto_collect"), auto_feed("auto_feed"), available("available"), awards("awards"),
      bait_cost("bait_cost"), balance("balance"), beach_top("beach_top"), birthday("birthday"), body("body"),
      book_id("book_id"), bottom("bottom"), bounds("bounds"), branch("branch"), branch10_names("branch10_names"),
      branch5_names("branch5_names"), branches("branches"), buff_applied("buff_applied"), buff_name("buff_name"), building_bases("building_bases"),
      bundle_id("bundle_id"), bundles("bundles"), cabinet("cabinet"), cabinet_name("cabinet_name"), can_bring_in_animals("can_bring_in_animals"),
      can_buy("can_buy"), can_care("can_care"), can_collect("can_collect"), can_donate("can_donate"), can_marry("can_marry"),
      can_open("can_open"), can_release_animals("can_release_animals"), can_reset("can_reset"), can_smelt("can_smelt"), can_trade("can_trade"),
      can_upgrade("can_upgrade"), cast("cast"), cell_size("cell_size"), center_is_target("center_is_target"), chapter("chapter"),
      closes_in_typhoon("closes_in_typhoon"), collection_total("collection_total"), collection_unlocked("collection_unlocked"), completed("completed"), completed_count("completed_count"),
      consume_count_before("consume_count_before"), consume_day("consume_day"), consume_quality("consume_quality"), consume_quality_name("consume_quality_name"), consume_slot("consume_slot"),
      consumed_count("consumed_count"), content_key("content_key"), cost("cost"), cost_count("cost_count"), data("data"),
      day_offset("day_offset"), days("days"), days_ahead("days_ahead"), decor_exclusions("decor_exclusions"), deep_top("deep_top"),
      desc("desc"), description("description"), detail("detail"), dike_top("dike_top"), dock_land("dock_land"),
      dock_water("dock_water"), donated("donated"), donation("donation"), done("done"), effect("effect"),
      exit_normal("exit_normal"), facilities("facilities"), facility_available("facility_available"), farm_origin("farm_origin"), fed("fed"),
      fish_sites("fish_sites"), fish_standing_points("fish_standing_points"), fishing_result("fishing_result"), fishing_supplies("fishing_supplies"), flats_top("flats_top"),
      floors("floors"), focused_area("focused_area"), focused_index("focused_index"), gained("gained"), geode_count("geode_count"),
      gifts_left("gifts_left"), group_count("group_count"), hall_donations_disabled_after_join("hall_donations_disabled_after_join"), has_chosen_any("has_chosen_any"), has_pending("has_pending"),
      heart_content_key("heart_content_key"), heart_content_revision("heart_content_revision"), hearts("hearts"), incubate_days("incubate_days"), incubating("incubating"),
      incubation_icon("incubation_icon"), initial_trees("initial_trees"), inventory_count("inventory_count"), item_name("item_name"), items("items"),
      keepsake_count("keepsake_count"), key("key"), label("label"), landmarks("landmarks"), layout_code("layout_code"),
      layout_id("layout_id"), layout_moved_entities("layout_moved_entities"), left("left"), legacy_backup_path("legacy_backup_path"), legacy_heart_archive("legacy_heart_archive"),
      legend_changed("legend_changed"), level("level"), lines("lines"), low_height("low_height"), member("member"),
      membership("membership"), memories("memories"), milestones("milestones"), mineral_count_after("mineral_count_after"), mood("mood"),
      nearby("nearby"), new_books("new_books"), new_notes("new_notes"), next_offset("next_offset"), next_repair("next_repair"),
      not_bought_count("not_bought_count"), not_fresh_count("not_fresh_count"), note_id("note_id"), note_observations("note_observations"), notes_total("notes_total"),
      notes_unlocked("notes_unlocked"), npc("npc"), npc_anchors("npc_anchors"), npc_id("npc_id"), offer_id("offer_id"),
      offers("offers"), offset("offset"), ok("ok"), opportunity_id("opportunity_id"), opportunity_text("opportunity_text"),
      original_npc("original_npc"), outside("outside"), owned("owned"), owned_count("owned_count"), pages("pages"),
      pasture_reason("pasture_reason"), pending("pending"), pending_10("pending_10"), pending_5("pending_5"), people("people"),
      petted("petted"), player_spawn("player_spawn"), points("points"), polygon("polygon"), preparation_text("preparation_text"),
      present("present"), price("price"), produce_ready("produce_ready"), product_icon("product_icon"), product_id("product_id"),
      product_name("product_name"), prof10("prof10"), prof10_name("prof10_name"), prof5("prof5"), prof5_name("prof5_name"),
      quests("quests"), radius("radius"), reached("reached"), reason("reason"), reason_message("reason_message"),
      relationship_state("relationship_state"), replayed("replayed"), required("required"), reset_cost("reset_cost"), reset_count("reset_count"),
      resource_regions("resource_regions"), revision("revision"), reward("reward"), reward_count("reward_count"), reward_item_id("reward_item_id"),
      reward_name("reward_name"), reward_text("reward_text"), right("right"), roads("roads"), sale_status("sale_status"),
      selected("selected"), skill_id("skill_id"), skill_name("skill_name"), skills("skills"), sleep_kind("sleep_kind"),
      slot_id("slot_id"), smelt_label("smelt_label"), smelt_reason("smelt_reason"), smith("smith"), sold_count("sold_count"), spent("spent"),
      stamina_gain("stamina_gain"), standing("standing"), state("state"), story("story"), story_id("story_id"),
      story_stage("story_stage"), ten("ten"), text("text"), threshold("threshold"), tide_flower_count("tide_flower_count"),
      tide_times_known("tide_times_known"), tier("tier"), time_text("time_text"), token("token"), tool("tool"),
      tool_upgrades("tool_upgrades"), top("top"), total("total"), total_after("total_after"), total_animals("total_animals"),
      unlocked("unlocked"), valid("valid"), varieties("varieties"), village_top("village_top"), visible("visible"),
      wake_day("wake_day"), wake_display("wake_display"), wake_minute("wake_minute"), wake_year("wake_year"), walk_surfaces("walk_surfaces"),
      water_bodies("water_bodies"), water_body_id("water_body_id"), weapon_upgrade("weapon_upgrade"), wedding_days_left("wedding_days_left"), width("width"),
      world_size("world_size"), xp("xp"), xp_delta("xp_delta") {}

TideGameBridge::EnumStrings::EnumStrings() {
  for (size_t i = 0; i < seasons.size(); ++i)
    seasons[i] = str(tide::SeasonName(static_cast<tide::Season>(i)));
  for (size_t i = 0; i < weathers.size(); ++i)
    weathers[i] = str(tide::WeatherName(static_cast<tide::Weather>(i)));
  for (size_t i = 0; i < tide_phases.size(); ++i)
    tide_phases[i] = str(tide::TidePhaseName(static_cast<tide::TidePhase>(i)));
  for (size_t i = 0; i < buffs.size(); ++i)
    buffs[i] = str(buff_name(static_cast<tide::BuffId>(i)));
  for (size_t i = 0; i < farm_layouts.size(); ++i)
    farm_layouts[i] = str(tide::FarmLayoutName(static_cast<tide::FarmLayout>(i)));
  for (size_t i = 0; i < kSceneCacheCount; ++i) {
    const auto sc = static_cast<Scene>(i);
    scene_keys[i] = String(scene_key(sc));
    scene_names[i] = str(scene_name(sc));
  }
  for (size_t i = 0; i < kItemCacheCount; ++i)
    item_names[i] = str(tide::ItemName(static_cast<ItemId>(i)));
  for (size_t i = 0; i < quality_names.size(); ++i)
    quality_names[i] = str(tide::QualityName(static_cast<int>(i)));
  for (size_t i = 0; i < zhen_sale_keys.size(); ++i) {
    const auto st = static_cast<tide::ZhenSaleStatus>(i);
    zhen_sale_keys[i] = str(tide::ZhenSaleStatusKey(st));
    zhen_sale_texts[i] = str(tide::ZhenSaleStatusText(st));
  }
  for (size_t i = 0; i < kNpcCacheCount; ++i) {
    const auto nid = static_cast<tide::NpcId>(i);
    npc_names[i] = str(tide::NpcName(nid));
    npc_roles[i] = str(tide::NpcRole(nid));
  }
  for (size_t i = 0; i < kCropCacheCount; ++i)
    crop_names[i] = str(tide::CropName(static_cast<tide::CropId>(i)));
  for (size_t i = 0; i < kMobCacheCount; ++i)
    mob_names[i] = str(tide::MobName(static_cast<tide::MobKind>(i)));
  for (size_t i = 0; i < kAnimalCacheCount; ++i)
    animal_names[i] = str(tide::AnimalName(static_cast<tide::AnimalKind>(i)));
  for (size_t i = 0; i < kSkillCacheCount; ++i)
    skill_names[i] = str(tide::SkillName(static_cast<tide::SkillId>(i)));
  for (size_t i = 0; i < kToolCacheCount; ++i)
    tool_names[i] = str(tide::ToolName(static_cast<tide::ToolId>(i)));
  inv_categories[0] = str("赶海与渔获");
  inv_categories[1] = str("田间种苗");
  inv_categories[2] = str("料理与饮品");
  inv_categories[3] = str("材料与用品");
  rod_tier_names[0] = str(tide::RodTierDisplay(0));
  rod_tier_names[1] = str(tide::RodTierDisplay(1));
  rod_tier_names[2] = str(tide::RodTierDisplay(3));
  static const char* kWaterLabels[6] = {"海", "河", "湖", "矿洞", "水道", "荒滩"};
  for (size_t i = 0; i < water_names.size(); ++i)
    water_names[i] = str(kWaterLabels[i]);
  grow_any_season = str("四季可种");
  grow_season_suffix = str("季可种");
  grow_days_mid = str(" · 需生长 ");
  grow_days_suffix = str(" 天");
}

String TideGameBridge::item_name_str(ItemId id) const {
  const size_t idx = static_cast<size_t>(id);
  return idx < kItemCacheCount ? str_cache_.item_names[idx] : str(tide::ItemName(id));
}
String TideGameBridge::quality_name_str(int quality) const {
  const int clamped = std::clamp(quality, 0, 3);
  return str_cache_.quality_names[static_cast<size_t>(clamped)];
}
String TideGameBridge::zhen_sale_key_str(tide::ZhenSaleStatus status) const {
  const size_t idx = static_cast<size_t>(status);
  return idx < str_cache_.zhen_sale_keys.size()
             ? str_cache_.zhen_sale_keys[idx]
             : str(tide::ZhenSaleStatusKey(status));
}
String TideGameBridge::zhen_sale_text_str(tide::ZhenSaleStatus status) const {
  const size_t idx = static_cast<size_t>(status);
  return idx < str_cache_.zhen_sale_texts.size()
             ? str_cache_.zhen_sale_texts[idx]
             : str(tide::ZhenSaleStatusText(status));
}
String TideGameBridge::npc_name_str(tide::NpcId id) const {
  const size_t idx = static_cast<size_t>(id);
  return idx < kNpcCacheCount ? str_cache_.npc_names[idx] : str(tide::NpcName(id));
}
String TideGameBridge::npc_role_str(tide::NpcId id) const {
  const size_t idx = static_cast<size_t>(id);
  return idx < kNpcCacheCount ? str_cache_.npc_roles[idx] : str(tide::NpcRole(id));
}
String TideGameBridge::crop_name_str(tide::CropId id) const {
  const size_t idx = static_cast<size_t>(id);
  return idx < kCropCacheCount ? str_cache_.crop_names[idx] : str(tide::CropName(id));
}
String TideGameBridge::mob_name_str(tide::MobKind kind) const {
  const size_t idx = static_cast<size_t>(kind);
  return idx < kMobCacheCount ? str_cache_.mob_names[idx] : str(tide::MobName(kind));
}
String TideGameBridge::animal_name_str(tide::AnimalKind kind) const {
  const size_t idx = static_cast<size_t>(kind);
  return idx < kAnimalCacheCount ? str_cache_.animal_names[idx] : str(tide::AnimalName(kind));
}
String TideGameBridge::skill_name_str(tide::SkillId id) const {
  const size_t idx = static_cast<size_t>(id);
  return idx < kSkillCacheCount ? str_cache_.skill_names[idx] : str(tide::SkillName(id));
}
String TideGameBridge::tool_name_str(tide::ToolId id) const {
  const size_t idx = static_cast<size_t>(id);
  return idx < kToolCacheCount ? str_cache_.tool_names[idx] : str(tide::ToolName(id));
}
String TideGameBridge::season_name_str(tide::Season season) const {
  const size_t idx = static_cast<size_t>(season);
  return idx < str_cache_.seasons.size() ? str_cache_.seasons[idx] : str(tide::SeasonName(season));
}
String TideGameBridge::farm_layout_name_str(tide::FarmLayout layout) const {
  const size_t idx = static_cast<size_t>(layout);
  return idx < str_cache_.farm_layouts.size()
             ? str_cache_.farm_layouts[idx]
             : str(tide::FarmLayoutName(layout));
}
String TideGameBridge::inv_category_str(ItemId id) const {
  if (tide::IsSeafood(id)) return str_cache_.inv_categories[0];
  if (tide::CropFromSeed(id) != tide::CropId::None) return str_cache_.inv_categories[1];
  if (tide::IsCookFood(id) || id == ItemId::RiceWine || id == ItemId::Tea)
    return str_cache_.inv_categories[2];
  if (id == ItemId::Fruit || tide::IsCropHarvest(id)) return str("时令蔬果");
  if (world_.FoodFor(id).stamina > 0) return str("食材与点心");
  return str_cache_.inv_categories[3];
}
String TideGameBridge::rod_tier_str(int tool_tier) const {
  if (tool_tier <= 0) return str_cache_.rod_tier_names[0];
  if (tool_tier <= 2) return str_cache_.rod_tier_names[1];
  return str_cache_.rod_tier_names[2];
}
String TideGameBridge::water_name_str(int water) const {
  return (water >= 0 && water < static_cast<int>(str_cache_.water_names.size()))
             ? str_cache_.water_names[static_cast<size_t>(water)]
             : String();
}

TideGameBridge::TideGameBridge() { new_game(20261106); }
void TideGameBridge::new_game(int64_t seed) {
  new_game_with_layout(seed, int64_t(tide::FarmLayout::Standard));
}
Dictionary TideGameBridge::new_game_with_layout(int64_t seed, int64_t farm_layout) {
  if(farm_layout<0||farm_layout>int64_t(tide::FarmLayout::Beach))
    return result(false,"没有这种农场地形。");
  fishing_token_=0; fishing_epoch_=fishing_epoch_==std::numeric_limits<int64_t>::max()?1:fishing_epoch_+1;
  world_.Init(static_cast<uint64_t>(seed));
  world_.farmLayout=static_cast<tide::FarmLayout>(farm_layout);
  close_interaction();world_.mineAttackCooldown=0;
  owns_save_=false;owned_save_contents_.clear();cancel_pending_save();
  animal_epoch_ = animal_epoch_ == std::numeric_limits<int64_t>::max() ? 1 : animal_epoch_ + 1;
  selected_animal_area_ = selected_animal_index_ = -1;
  seen_toasts_.clear();
  village_walks_.reset();
  invalidate_snapshot_caches();
  Dictionary d=result(true,"");
  d[k_.farm_layout]=farm_layout;
  d[k_.farm_layout_name]=farm_layout_name_str(world_.farmLayout);
  d[k_.allows_sprinkler]=tide::FarmLayoutAllowsSprinkler(world_.farmLayout);
  return d;
}
Array TideGameBridge::farm_layouts() const {
  static const char* kDescs[7]={
    "地势平展，耕作均衡，适合稳妥经营菜畦与潮灌。",
    "紧临溪流，水汽润泽，适合垂钓与滨水日常。",
    "林木丰茂，周边草木繁盛，适合采拾与林间漫步。",
    "近山多石，矿脉清朗，适合采矿与锻造路线。",
    "风物野趣，适合喜欢探索与挑战的村居生活。",
    "四隅分明，布局规整，便于分区规划农作与机具。",
    "细沙海滩，亲近潮汐；注意海滩畦不能使用潮灌器。"
  };
  Array out;
  for(int i=0;i<=int(tide::FarmLayout::Beach);++i){
    const auto layout=static_cast<tide::FarmLayout>(i);
    Dictionary row;
    row[k_.id]=i;
    row[k_.name]=farm_layout_name_str(layout);
    row[k_.allows_sprinkler]=tide::FarmLayoutAllowsSprinkler(layout);
    row[k_.desc]=str(kDescs[i]);
    out.append(row);
  }
  return out;
}
Dictionary TideGameBridge::skills_data() const {
  Dictionary data;
  Array skills;
  bool has_chosen_any=false;
  for(int i=0;i<int(tide::SkillId::COUNT);++i){
    const auto sid=static_cast<tide::SkillId>(i);
    const int lvl=world_.SkillLevel(sid);
    const int p5=int(world_.skillProf5[size_t(i)]);
    const int p10=int(world_.skillProf10[size_t(i)]);
    if(p5>0||p10>0)has_chosen_any=true;
    Dictionary row;
    row[k_.id]=i;
    row[k_.name]=skill_name_str(sid);
    row[k_.level]=lvl;
    row[k_.xp]=world_.skillXp[size_t(i)];
    row[k_.prof5]=p5;
    row[k_.prof5_name]=p5>0?str(tide::ProfessionName(sid,false,p5)):String("");
    row[k_.prof10]=p10;
    row[k_.prof10_name]=p10>0?str(tide::ProfessionName(sid,true,p10)):String("");
    Array b5,b10;
    b5.append(str(tide::ProfessionName(sid,false,1)));
    b5.append(str(tide::ProfessionName(sid,false,2)));
    b10.append(str(tide::ProfessionName(sid,true,1)));
    b10.append(str(tide::ProfessionName(sid,true,2)));
    row[k_.branch5_names]=b5;
    row[k_.branch10_names]=b10;
    row[k_.pending_5]=lvl>=5&&p5==0;
    row[k_.pending_10]=lvl>=10&&p10==0;
    skills.append(row);
  }
  bool pending_ten=false;
  const int pending_idx=world_.PendingProfession(&pending_ten);
  Dictionary pending;
  if(pending_idx>=0&&pending_idx<int(tide::SkillId::COUNT)){
    const auto sid=static_cast<tide::SkillId>(pending_idx);
    pending[k_.skill_id]=pending_idx;
    pending[k_.skill_name]=skill_name_str(sid);
    pending[k_.ten]=pending_ten;
    pending[k_.tier]=pending_ten?10:5;
    Array branches;
    for(int b=1;b<=2;++b){
      Dictionary br;br[k_.branch]=b;br[k_.name]=str(tide::ProfessionName(sid,pending_ten,b));
      branches.append(br);
    }
    pending[k_.branches]=branches;
  }
  constexpr int kMaxResets=std::numeric_limits<int>::max()/10000-1;
  const bool resets_in_range=world_.skillResets>=0&&world_.skillResets<kMaxResets;
  const int64_t reset_cost=10000LL*(int64_t(std::max(0,world_.skillResets))+1LL);
  data[k_.skills]=skills;
  data[k_.pending]=pending;
  data[k_.has_pending]=!pending.is_empty();
  data[k_.has_chosen_any]=has_chosen_any;
  data[k_.reset_count]=world_.skillResets;
  data[k_.reset_cost]=reset_cost;
  data[k_.money]=world_.money;
  data[k_.can_reset]=has_chosen_any&&resets_in_range&&int64_t(world_.money)>=reset_cost;
  return data;
}
Dictionary TideGameBridge::choose_profession(int64_t skill_id,bool ten,int64_t branch){
  if(fishing_busy())return fishing_error(tide::FishingCode::Busy,"先完成或取消这一杆。");
  if(skill_id<0||skill_id>=int64_t(tide::SkillId::COUNT)||(branch!=1&&branch!=2))
    return result(false,"没有这个专精分支。");
  std::string msg;
  const bool ok=world_.TryChooseProfession(static_cast<tide::SkillId>(skill_id),ten,int(branch),&msg);
  if(ok){cached_inv_valid_=false;cached_farm_valid_=false;cached_gh_farm_valid_=false;}
  Dictionary d=result(ok,msg);
  d[k_.kind]="skills";
  d[k_.data]=skills_data();
  return d;
}
Dictionary TideGameBridge::reset_skills(){
  if(fishing_busy())return fishing_error(tide::FishingCode::Busy,"先完成或取消这一杆。");
  std::string msg;
  const bool ok=world_.TryResetSkills(&msg);
  if(ok){cached_inv_valid_=false;cached_farm_valid_=false;cached_gh_farm_valid_=false;}
  Dictionary d=result(ok,msg);
  d[k_.kind]="skills";
  d[k_.data]=skills_data();
  return d;
}
void TideGameBridge::set_save_path(const String& path) {
  const CharString utf8=path.utf8();
  const auto utf8_len=utf8.length();
  const std::string p=utf8_len>0?std::string(utf8.get_data(),static_cast<size_t>(utf8_len)):std::string{};
  const std::string next=p.find('\0')==std::string::npos&&std::filesystem::path(p).is_absolute() ? std::filesystem::path(p).lexically_normal().string() : std::string{};
  if(next!=save_path_){owns_save_=false;owned_save_contents_.clear();cancel_pending_save();cached_save_valid_=false;}
  save_path_=next;
}
bool TideGameBridge::supported_scene(Scene s) const {
  return s==Scene::Overworld || s==Scene::Home || s==Scene::Shop || s==Scene::Carpenter || s==Scene::Movie || s==Scene::Saloon || s==Scene::Mine || s==Scene::Coop || s==Scene::Barn || s==Scene::Museum || s==Scene::Smith || s==Scene::Hall || s==Scene::Greenhouse || s==Scene::Joja || s==Scene::Desert || s==Scene::Skull;
}
void TideGameBridge::close_interaction() {
  scope_.close();
  shipping_token_ = book_token_ = workshop_token_ = cast_token_ = movie_token_ = 0;
  work_order_ = WorkOrder::None;
  active_npc_=-1;trade_open_=false;trade_kind_=-1;selected_animal_area_=-1;selected_animal_index_=-1;museum_close();joja_close();hall_close();geode_open_=false;journal_epoch_=0;journal_event_seq_=0; }
void TideGameBridge::tick(double delta) {
  if(fishing_busy())return;
  if(!std::isfinite(delta) || delta<=0) return;
  const float dt = float(std::min(delta,.05));
  world_.Tick(dt,true,world_.sitting?tide::kSitTimeScale:1.f);
  village_walks_.step(world_,dt,[this](int index) { return npc_visible(index); });
}
bool TideGameBridge::can_walk(Vector2 at) const {
  // The first rebuilt district has solid building bases. All movement (keyboard
  // and click routes) asks this same C++ predicate, never a second Godot rule.
  return walkable_in(world_,at);
}
float TideGameBridge::movement_speed() const {
  float speed=(world_.inBoat?62.f:48.f)*world_.MoveSpeedMultiplier();
  if(world_.fatigue>78.f)speed*=.7f;
  return speed;
}
bool TideGameBridge::can_traverse(Vector2 from,Vector2 to) const {
  if(!std::isfinite(from.x)||!std::isfinite(from.y)||!std::isfinite(to.x)||!std::isfinite(to.y))return false;
  return world_.CanTraverse({float(from.x),float(from.y)},{float(to.x),float(to.y)});
}
void TideGameBridge::move_step(Vector2 step,Vector2 facing) {
  close_interaction();
  const Vector2 old=vec(world_.player),next=old+step;
  if(can_traverse(old,next))world_.player={float(next.x),float(next.y)};
  else {
    if(can_traverse(old,{next.x,old.y}))world_.player.x=float(next.x);
    if(can_traverse(vec(world_.player),{world_.player.x,next.y}))world_.player.y=float(next.y);
  }
  world_.moving=tide::Dist(world_.player,{float(old.x),float(old.y)})>.001f;
  world_.sitting=false;world_.facing=std::atan2(facing.y,facing.x);
}
void TideGameBridge::move(Vector2 direction,double delta) {
  if(fishing_busy())return;
  if(!std::isfinite(delta)||delta<=0||!std::isfinite(direction.x)||!std::isfinite(direction.y))return;
  const double len2=double(direction.x)*double(direction.x)+double(direction.y)*double(direction.y);
  if(!std::isfinite(len2)||len2<.001){world_.moving=false;return;}
  const double inv_len=1.0/std::sqrt(len2);
  const Vector2 d(float(double(direction.x)*inv_len),float(double(direction.y)*inv_len));
  move_step(d*movement_speed()*float(std::min(delta,.05)),d);
}
double TideGameBridge::move_towards(Vector2 target,double delta) {
  if(fishing_busy())return 0;
  if(!std::isfinite(delta)||delta<=0)return 0;
  const double budget=std::min(delta,.05);
  if(!std::isfinite(target.x)||!std::isfinite(target.y))return budget;
  const double ox=double(target.x)-double(world_.player.x);
  const double oy=double(target.y)-double(world_.player.y);
  const double distance=std::hypot(ox,oy);
  if(!std::isfinite(distance)){world_.moving=false;return budget;}
  if(distance<.0001){world_.moving=false;return 0;}
  const float speed=movement_speed();
  if(!std::isfinite(speed)||speed<=1e-5f){world_.moving=false;return budget;}
  const double duration=std::min(budget,distance/double(speed));
  const double step_len=std::min(distance,double(speed)*duration);
  const Vector2 dir(float(ox/distance),float(oy/distance));
  move_step(dir*float(step_len),dir);
  // A blocked step consumes its frame budget. A reached waypoint returns only
  // its travel time so the controller can spend the rest on the next segment.
  return std::hypot(double(target.x)-double(world_.player.x),double(target.y)-double(world_.player.y))<.001?duration:budget;
}
Dictionary TideGameBridge::result(bool ok,const std::string& message) const {
  Dictionary d;d[k_.ok]=ok;d[k_.message]=str(message);return d;
}
Dictionary TideGameBridge::museum_error(const char* code,const char* message) const {
  Dictionary d;d[k_.ok]=false;d[k_.code]=str(code);d[k_.message]=str(message);return d;
}
int TideGameBridge::item_icon(ItemId id) const {
  const int raw=static_cast<int>(id);
  if(raw>=0 && raw<static_cast<int>(ItemId::COUNT))return item_icon_table()[size_t(raw)];
  return compute_item_icon(id);
}
bool TideGameBridge::npc_visible(int index) const {
  if(index<0||index>=int(world_.npcs.size()))return false;
  const auto& n=world_.npcs[size_t(index)];
  const bool social=n.id==tide::NpcId::Zhou||n.id==tide::NpcId::Ji||n.id==tide::NpcId::Hai||
    n.id==tide::NpcId::Mei||n.id==tide::NpcId::Yun||n.id==tide::NpcId::Shan||n.id==tide::NpcId::Tao;
  const bool streets=world_.layoutId==tide::LayoutId::Coastal &&
    (n.id==tide::NpcId::Fu || n.id==tide::NpcId::Teacher || n.id==tide::NpcId::He ||
     n.id==tide::NpcId::Jun || (n.id==tide::NpcId::Painter && tide::GetSeason(world_.clock.day)==tide::Season::Summer));
  const bool cast=social||streets||n.id==tide::NpcId::Chen||n.id==tide::NpcId::Zhen||n.id==tide::NpcId::Lin||n.id==tide::NpcId::Qiang||n.id==tide::NpcId::Po||n.id==tide::NpcId::Mayor||(tide::HasFlag(world_.flags,tide::Flag::Married)&&n.id==world_.spouseId);
  if(!cast)return false;
  if(world_.scene==Scene::Overworld)return n.pos.x>=0&&n.pos.x<=640&&n.pos.y>=0&&n.pos.y<=360;
  if(world_.scene==Scene::Shop) {
    if(!n.visitingShop || village_walks_.finished_visit(n.id))return false;
  } else if(world_.scene==Scene::Home) {
    const int minute=tide::SafeMinuteInt(world_.clock.minute);
    const bool has_spouse=tide::HasFlag(world_.flags,tide::Flag::Married)&&world_.spouseId!=tide::NpcId::COUNT;
    if(n.visitingShop||!has_spouse||world_.spouseId!=n.id||!(minute>=18*60||minute<9*60))return false;
  } else {
    return false;
  }
  return n.pos.x>=16&&n.pos.x<=144&&n.pos.y>=24&&n.pos.y<=88;
}
tide::Interactable TideGameBridge::query(tide::Vec2 position) const {
  auto q=world_.Query(position);
  if(world_.sitting && q.kind==InteractKind::SitDike && tide::Dist(world_.player,position)<.001f) return q;
  if(q.kind==InteractKind::Npc&&!npc_visible(q.index)) {
    // Re-evaluate non-NPC targets so an invisible Core NPC cannot mask them.
    q=world_.Query(position,true);
  }
  if(world_.scene!=Scene::Overworld&&world_.scene!=Scene::Shop&&world_.scene!=Scene::Home)return q;
  const float qdx=position.x-q.pos.x,qdy=position.y-q.pos.y;
  float best=q.kind==InteractKind::None?1e12f:(qdx*qdx+qdy*qdy);
  for(int i=0;i<int(world_.npcs.size());++i){
    if(!npc_visible(i))continue;
    const auto& n=world_.npcs[size_t(i)];
    const float dx=position.x-n.pos.x,dy=position.y-n.pos.y;
    const float dist2=dx*dx+dy*dy;
    if(dist2<=14.f*14.f&&dist2<best){best=dist2;q={InteractKind::Npc,n.pos,14,"交谈",tide::NpcName(n.id),i};}
  }
  return q;
}
void TideGameBridge::museum_close() {
  museum_cabinet_=-1;museum_selected_item_=-1;museum_revision_=0;museum_fingerprint_valid_=false;museum_event_seq_=0;
}
void TideGameBridge::joja_close() { joja_open_=false;joja_fingerprint_valid_=false;joja_revision_=0;joja_event_seq_=0; }
void TideGameBridge::hall_close() { hall_open_=false;hall_fingerprint_valid_=false;hall_revision_=0;hall_event_seq_=0; }
bool TideGameBridge::hall_context_valid() const {
  if(!hall_open_||fishing_busy()||world_.scene!=Scene::Hall)return false;
  const auto target=query(world_.player);const auto board=tide::InteriorBundle();
  return target.kind==InteractKind::BundleBoard&&can_walk(vec(world_.player))&&tide::Dist(world_.player,board.pos)<=board.radius;
}
bool TideGameBridge::hall_fingerprint_matches() const {
  if(!hall_fingerprint_valid_||hall_hotbar_!=world_.hotbarSel||hall_money_!=world_.money||hall_day_!=world_.AbsDay()||
     hall_flags_!=world_.flags||hall_flags2_!=world_.flags2||hall_cook_learned_!=world_.cookLearned)return false;
  if(!inv_equal(hall_inventory_,world_.inv))return false;
  for(size_t i=0;i<world_.bundles.size();++i){const auto& a=hall_bundles_[i];const auto& b=world_.bundles[i];
    if(a.need!=b.need||a.have!=b.have||a.done!=b.done)return false;}
  return true;
}
bool TideGameBridge::hall_refresh_revision() {
  if(hall_fingerprint_matches())return true;
  if(hall_revision_sequence_==std::numeric_limits<int64_t>::max())return false;
  hall_hotbar_=world_.hotbarSel;hall_money_=world_.money;hall_day_=world_.AbsDay();hall_flags_=world_.flags;hall_flags2_=world_.flags2;
  hall_cook_learned_=world_.cookLearned;hall_inventory_=world_.inv;hall_bundles_=world_.bundles;
  hall_revision_=++hall_revision_sequence_;hall_fingerprint_valid_=true;return true;
}
bool TideGameBridge::joja_context_valid() const {
  if(!joja_open_||fishing_busy()||world_.scene!=Scene::Joja)return false;
  const auto q=query(world_.player);
  return q.kind==InteractKind::JojaCounter&&can_walk(vec(world_.player))&&tide::Dist(world_.player,q.pos)<=q.radius;
}
bool TideGameBridge::joja_fingerprint_matches() const {
  if(!joja_fingerprint_valid_||joja_money_!=world_.money||joja_bought_!=world_.jojaBought||joja_bundles_!=world_.BundlesDone()||joja_day_!=world_.AbsDay()||joja_flags_!=world_.flags||joja_flags2_!=world_.flags2)return false;
  return inv_equal(joja_inventory_,world_.inv);
}
bool TideGameBridge::joja_refresh_revision() {
  if(joja_fingerprint_matches())return true;
  if(joja_revision_sequence_==std::numeric_limits<int64_t>::max())return false;
  joja_money_=world_.money;joja_bought_=world_.jojaBought;joja_bundles_=world_.BundlesDone();joja_day_=world_.AbsDay();joja_flags_=world_.flags;joja_flags2_=world_.flags2;joja_inventory_=world_.inv;
  joja_revision_=++joja_revision_sequence_;joja_fingerprint_valid_=true;return true;
}
bool TideGameBridge::museum_context_valid() const {
  if(fishing_busy() || world_.scene!=Scene::Museum || museum_cabinet_<0 || museum_cabinet_>1)return false;
  const auto q=query(world_.player);
  return q.kind==InteractKind::MuseumCase && q.index==museum_cabinet_ &&
      can_walk(vec(world_.player)) && tide::Dist(world_.player,q.pos)<=q.radius;
}
bool TideGameBridge::museum_fingerprint_matches() const {
  if(!museum_fingerprint_valid_ || museum_count_!=world_.museumN)return false;
  if(!inv_equal(museum_inventory_,world_.inv))return false;
  return museum_items_==world_.museum;
}
bool TideGameBridge::museum_refresh_revision() {
  if(museum_fingerprint_matches())return true;
  if(museum_revision_sequence_==std::numeric_limits<int64_t>::max())return false;
  museum_inventory_=world_.inv;museum_items_=world_.museum;museum_count_=world_.museumN;
  museum_revision_=++museum_revision_sequence_;museum_fingerprint_valid_=true;return true;
}
bool TideGameBridge::npc_near(int index) const {
  return npc_visible(index) &&
    tide::Dist(world_.player,world_.npcs[index].pos)<=18.f;
}
Dictionary TideGameBridge::social_data(int index) const {
  Dictionary d;
  if(index<0||index>=int(world_.npcs.size()))return d;
  const auto& n=world_.npcs[size_t(index)];
  d[k_.npc]=index;d[k_.npc_id]=int(n.id);d[k_.can_marry]=tide::CanMarry(n.id);
  d[k_.hearts]=tide::HeartsOf(n.relation);
  const char* state="single";
  if(tide::HasFlag(world_.flags,tide::Flag::Married))state=world_.spouseId==n.id?"married_this":"married_other";
  else if(world_.weddingOn>=0)state=world_.spouseId==n.id?"engaged_this":"engaged_other";
  else if(tide::HasFlag(world_.flags,tide::Flag::Dating))state=world_.datingId==n.id?"dating_this":"dating_other";
  d[k_.relationship_state]=state;
  d[k_.tide_flower_count]=world_.CountItem(ItemId::TideFlower);
  d[k_.keepsake_count]=world_.CountItem(ItemId::Keepsake);
  if(world_.weddingOn>=0&&!tide::HasFlag(world_.flags,tide::Flag::Married))d[k_.wedding_days_left]=std::max(0,world_.weddingOn-world_.AbsDay());
  else d[k_.wedding_days_left]=Variant();
  return d;
}
Dictionary TideGameBridge::dialog_for(int index,const std::vector<tide::Line>& lines) {
  if(index<0||index>=int(world_.npcs.size()))return result(false,"镇上没有这个人。");
  Dictionary d=social_data(index);d[k_.ok]=true;d[k_.message]="";d[k_.kind]="dialog";
  const auto& n=world_.npcs[size_t(index)];d[k_.name]=npc_name_str(n.id);
  d[k_.role]=npc_role_str(n.id);d[k_.relation]=n.relation;
  d[k_.can_trade]=n.id==tide::NpcId::Zhen;Array text;
  for(const auto& line:lines)text.append(str(line.text));
  d[k_.lines]=text;
  active_npc_=index;return d;
}
bool TideGameBridge::fishing_busy() const {
  return world_.fishingSession.phase==tide::FishingPhase::Active || world_.fishingSession.phase==tide::FishingPhase::Paused;
}
bool TideGameBridge::fishing_token_valid(int64_t token) const {return token>0 && token==fishing_token_;}
Dictionary TideGameBridge::fishing_data() const {
  int64_t hook_q=0,hook_b=0;
  for(const auto& slot:world_.inv){
    if(slot.count<=0)continue;
    if(slot.id==ItemId::HookQuality)hook_q+=slot.count;
    else if(slot.id==ItemId::HookBarbed)hook_b+=slot.count;
  }
  const int max_i=std::numeric_limits<int>::max();
  return fishing_data_for(query(world_.player),int(std::min<int64_t>(hook_q,max_i)),int(std::min<int64_t>(hook_b,max_i)));
}
Dictionary TideGameBridge::fishing_data_for(const tide::Interactable& target,int hook_q,int hook_b) const {
  const auto& session=world_.fishingSession;
  const bool active=fishing_busy(),paused=session.phase==tide::FishingPhase::Paused;
  int spot=session.spot;
  if(spot<0 && target.kind==InteractKind::FishSpot)spot=target.index;
  const int rod=world_.toolTier[int(tide::ToolId::Rod)];
  const auto bait=world_.FishingBaitItem();
  const int bait_count=world_.FishingBaitRemaining();
  const auto bait_kind=world_.SelectedFishingBait();
  const int bait_slot=world_.FishingBaitSlot();
  const auto prepared=world_.PreparedFishingBait();
  const auto preparedItem=prepared==tide::FishingBaitKind::Standard?ItemId::Bait:
      prepared==tide::FishingBaitKind::Deluxe?ItemId::BaitDeluxe:ItemId::None;
  const int preparedSlot=world_.hotbarSel;
  const int prepared_count=(preparedItem!=ItemId::None && preparedSlot>=0 && preparedSlot<int(world_.inv.size()) &&
      world_.inv[size_t(preparedSlot)].id==preparedItem)?std::max(0,world_.inv[size_t(preparedSlot)].count):0;
  const auto code=active?(paused?tide::FishingCode::Paused:tide::FishingCode::Active):session.phase==tide::FishingPhase::Terminal?session.last.code:tide::FishingCode::Idle;
  const float bar_hw=world_.FishingBarHalfWidth();
  if(!active && cached_fishing_valid_ && cached_fishing_layout_==world_.layoutId &&
     cached_fishing_scene_==world_.scene && cached_fishing_spot_==spot &&
     cached_fishing_rod_==rod && cached_fishing_bait_==bait && cached_fishing_bait_count_==bait_count &&
     cached_fishing_bait_kind_==bait_kind && cached_fishing_bait_slot_==bait_slot &&
     cached_fishing_prepared_kind_==prepared && cached_fishing_prepared_count_==prepared_count &&
     cached_fishing_hook_q_==hook_q && cached_fishing_hook_b_==hook_b &&
     cached_fishing_bar_hw_==bar_hw && cached_fishing_bar_==world_.fishGameBar &&
     cached_fishing_fish_==world_.fishPos && cached_fishing_prog_==world_.fishGameProg &&
     cached_fishing_phase_==session.phase && cached_fishing_code_==code &&
     cached_fishing_message_==session.last.message && cached_fishing_token_==fishing_token_ &&
     cached_fishing_epoch_==fishing_epoch_) {
    return cached_fishing_dict_;
  }
  Dictionary data;
  data[k_.active]=active;data[k_.paused]=paused;data[k_.session_id]=fishing_token_;data[k_.epoch]=fishing_epoch_;
  data[k_.phase]=active?(paused?k_.v_paused:k_.v_active):session.phase==tide::FishingPhase::Terminal?k_.v_terminal:k_.v_idle;
  const size_t sc_idx=static_cast<size_t>(world_.scene);
  data[k_.scene]=supported_scene(world_.scene)?(sc_idx<kSceneCacheCount?str_cache_.scene_keys[sc_idx]:str(scene_key(world_.scene))):k_.v_unsupported;
  data[k_.spot_index]=spot;String name;int water=-1;
  const auto& fish_spots=tide::FishSpots(world_.layoutId);
  if(spot>=0&&spot<int(fish_spots.size())){const auto& place=fish_spots[size_t(spot)];name=str(place.place.name);water=int(place.water);}
  data[k_.name]=name;data[k_.spot_name]=name;data[k_.water]=water;
  data[k_.water_name]=water_name_str(water);
  data[k_.rod_tier]=rod;data[k_.rod_name]=rod_tier_str(rod);
  data[k_.bait_id]=int(bait);data[k_.bait_name]=bait==ItemId::None?k_.v_no_bait:item_name_str(bait);
  data[k_.bait_count]=bait_count;data[k_.bait_policy]=k_.v_bait_policy;
  data[k_.bait_policy_label]=k_.v_bait_policy_label;
  data[k_.bait_kind]=int(bait_kind);data[k_.bait_slot]=bait_slot;
  data[k_.bait_loss_per_second]=world_.FishingProgressLossRate();data[k_.bait_effect_text]=str(world_.FishingBaitEffectText());
  data[k_.prepared_bait_kind]=int(prepared);data[k_.prepared_bait_id]=int(preparedItem);
  data[k_.prepared_bait_name]=preparedItem==ItemId::None?k_.v_no_bait:item_name_str(preparedItem);
  data[k_.prepared_bait_effect_text]=str(world_.PreparedFishingBaitEffectText());
  data[k_.prepared_bait_count]=prepared_count;
  Array hooks;
  const std::pair<ItemId,int> hook_counts[]={{ItemId::HookQuality,hook_q},{ItemId::HookBarbed,hook_b}};
  for(const auto& [hook,count]:hook_counts){if(count<=0)continue;
    Dictionary row;row[k_.item_id]=int(hook);row[k_.name]=item_name_str(hook);row[k_.icon]=item_icon(hook);row[k_.count]=count;row[k_.passive]=true;hooks.append(row);}
  if (active) {
    const float left = world_.FishingWindowSeconds();
    if (left >= 0.f && left <= 10.f) data["window_seconds"] = double(left);
  }
  data[k_.hooks]=hooks;data[k_.bar_center]=world_.fishGameBar;
  data[k_.bar_min]=std::max(0.f,world_.fishGameBar-bar_hw);data[k_.bar_max]=std::min(1.f,world_.fishGameBar+bar_hw);
  data[k_.fish_center]=world_.fishPos;data[k_.progress]=std::clamp(world_.fishGameProg,0.f,1.f);data[k_.inside]=std::fabs(world_.fishPos-world_.fishGameBar)<=bar_hw;
  data[k_.confirm_threshold]=.55;data[k_.auto_threshold]=1.;data[k_.can_confirm]=active&&!paused&&world_.fishGameProg>=.55f;
  data[k_.code]=str(tide::FishingCodeName(code));data[k_.message]=str(session.last.message);
  if(!active){
    cached_fishing_layout_=world_.layoutId;cached_fishing_scene_=world_.scene;cached_fishing_spot_=spot;cached_fishing_rod_=rod;
    cached_fishing_bait_=bait;cached_fishing_bait_count_=bait_count;cached_fishing_bait_kind_=bait_kind;
    cached_fishing_bait_slot_=bait_slot;cached_fishing_prepared_kind_=prepared;
    cached_fishing_prepared_count_=prepared_count;cached_fishing_hook_q_=hook_q;cached_fishing_hook_b_=hook_b;
    cached_fishing_bar_hw_=bar_hw;cached_fishing_bar_=world_.fishGameBar;cached_fishing_fish_=world_.fishPos;cached_fishing_prog_=world_.fishGameProg;
    cached_fishing_phase_=session.phase;cached_fishing_code_=code;cached_fishing_message_=session.last.message;
    cached_fishing_token_=fishing_token_;cached_fishing_epoch_=fishing_epoch_;
    cached_fishing_dict_=data;cached_fishing_valid_=true;
  }
  return data;
}
Dictionary TideGameBridge::fishing_response(const tide::FishingResult& value) const {
  Dictionary d=result(value.ok,value.message);d[k_.kind]="fishing";d[k_.code]=str(tide::FishingCodeName(value.code));
  d[k_.note_observations]=Array();d[k_.new_notes]=Array();
  d[k_.session_id]=fishing_token_;d[k_.epoch]=fishing_epoch_;d[k_.replayed]=value.replayed;d[k_.state]=fishing_data();
  if (value.windowClosed) d["window_closed"] = true;
  if (value.ok && value.code==tide::FishingCode::Caught && value.hookUsed!=ItemId::None) {
    d["hook_used"] = item_name_str(value.hookUsed);
    d["hook_broke"] = value.hookBroke;
    d["hook_remaining"] = value.hookRemaining;
  }
  d[k_.bait_cost]=value.baitCost;d[k_.xp_delta]=value.xpDelta;d[k_.legend_changed]=value.legendChanged;
  Array awards;for(const auto& award:value.awards){Dictionary row;row[k_.item_id]=int(award.item);row[k_.name]=item_name_str(award.item);row[k_.count]=award.count;row[k_.quality]=int(award.quality);row[k_.quality_name]=quality_name_str(award.quality);row[k_.day]=award.day;row[k_.icon]=item_icon(award.item);awards.append(row);}d[k_.awards]=awards;return d;
}
Dictionary TideGameBridge::fishing_error(tide::FishingCode code,const char* message) const {
  tide::FishingResult failure;failure.code=code;failure.message=message;return fishing_response(failure);
}
Dictionary TideGameBridge::offer_cast(int spot_index) {
  // One fish plus up to two extras settle atomically. Use a conservative
  // bound: no peeking at the species or treasure roll. The last selected
  // bait is consumed before rewards are packed, so it can free one slot.
  const int free_slots = int(std::count_if(world_.inv.begin(),world_.inv.end(),
      [](const auto& item) { return item.count<=0 || item.id==ItemId::None; }));
  const int selected = world_.hotbarSel;
  const bool releases_slot = selected>=0 && selected<tide::kHotbarSlots &&
      world_.PreparedFishingBait()!=tide::FishingBaitKind::None &&
      world_.inv[size_t(selected)].count==1;
  const bool supported = world_.scene==Scene::Overworld ||
      (world_.scene==Scene::Mine && world_.mineKind==tide::MineKind::Town);
  if (free_slots+int(releases_slot)>=3 || !supported || !can_walk(vec(world_.player)) ||
      world_.stamina<=0.f || world_.PickFishIndex()<0) return fishing_begin(spot_index);
  if (cast_sequence_ == std::numeric_limits<int64_t>::max()) cast_sequence_=0;
  cast_token_=++cast_sequence_;
  cast_spot_=spot_index;
  cast_day_=world_.AbsDay();
  cast_minute_=world_.clock.minute;
  cast_hotbar_=selected;
  cast_basket_=world_.inv;
  Dictionary offer=result(true,"");
  offer[k_.kind]="cast_space";
  offer[k_.token]=cast_token_;
  offer["space"]=free_slots;
  offer["frees_bait_slot"]=releases_slot;
  offer["cost"]=std::min(world_.stamina,world_.FishingStaminaCost());
  offer["can_visit_bin"]=world_.scene==Scene::Overworld && !world_.inBoat;
  return offer;
}
Dictionary TideGameBridge::confirm_cast(int64_t token) {
  if (!cast_token_ || cast_token_!=token) return result(false,"这一杆已收起。");
  cast_token_=0;
  if (world_.AbsDay()!=cast_day_ || world_.clock.minute!=cast_minute_ ||
      world_.hotbarSel!=cast_hotbar_ || !inv_equal(world_.inv,cast_basket_))
    return result(false,"鱼饵、竹筐或潮时变了，请重新抛竿。");
  return fishing_begin(cast_spot_);
}
Dictionary TideGameBridge::fishing_begin(int64_t spot_index){
  if(spot_index<0||spot_index>=int64_t(tide::FishSpots(world_.layoutId).size()))return fishing_error(tide::FishingCode::InvalidArgument,"钓点编号无效。");
  if(world_.scene!=Scene::Overworld && !(world_.scene==Scene::Mine&&world_.mineKind==tide::MineKind::Town))
    return fishing_error(tide::FishingCode::UnsupportedScene,"这一水域尚未接入。");
  if(fishing_token_sequence_==std::numeric_limits<int64_t>::max())return fishing_error(tide::FishingCode::InvalidArgument,"会话编号已用尽。");
  const auto target=query(world_.player);
  if(target.kind!=InteractKind::FishSpot||target.index!=spot_index||!can_walk(vec(world_.player)))
    return fishing_error(tide::FishingCode::NotAtSpot,"先走到安全的钓点旁。");
  const auto value=world_.TryBeginFishing(int(spot_index));
  if(value.ok){fishing_token_=++fishing_token_sequence_;close_interaction();world_.moving=false;}
  return fishing_response(value);
}
Dictionary TideGameBridge::fishing_step(int64_t session_id,int64_t axis,double delta){
  if(!fishing_token_valid(session_id))return fishing_error(tide::FishingCode::StaleSession,"这次鱼影已经失效。");
  if(!std::isfinite(delta)||delta<=0||delta>.05||axis < -1||axis>1)return fishing_error(tide::FishingCode::InvalidArgument,"钓鱼输入无效。");
  const auto before=world_.secretNotes;const auto& session=world_.fishingSession;
  const bool mine=is_town_mine_fishing_spot(world_);
  const auto value=world_.StepFishing(session.id,int(axis),float(delta));
  return append_note_results(fishing_response(value),before,mine&&value.code==tide::FishingCode::Caught&&!value.replayed?24:-1);
}
Dictionary TideGameBridge::fishing_confirm(int64_t session_id){
  if(!fishing_token_valid(session_id))return fishing_error(tide::FishingCode::StaleSession,"这次鱼影已经失效。");
  const auto before=world_.secretNotes;const auto& session=world_.fishingSession;
  const bool mine=is_town_mine_fishing_spot(world_);
  const auto value=world_.ConfirmFishing(session.id);
  return append_note_results(fishing_response(value),before,mine&&value.code==tide::FishingCode::Caught&&!value.replayed?24:-1);
}
Dictionary TideGameBridge::fishing_cancel(int64_t session_id){
  if(!fishing_token_valid(session_id))return fishing_error(tide::FishingCode::StaleSession,"这次鱼影已经失效。");
  return fishing_response(world_.CancelFishing(world_.fishingSession.id));
}
Dictionary TideGameBridge::fishing_pause(int64_t session_id){
  if(!fishing_token_valid(session_id))return fishing_error(tide::FishingCode::StaleSession,"这次鱼影已经失效。");
  return fishing_response(world_.PauseFishing(world_.fishingSession.id));
}
Dictionary TideGameBridge::fishing_resume(int64_t session_id){
  if(!fishing_token_valid(session_id))return fishing_error(tide::FishingCode::StaleSession,"这次鱼影已经失效。");
  return fishing_response(world_.ResumeFishing(world_.fishingSession.id));
}

Dictionary TideGameBridge::husbandry_data() const {
  return husbandry_data_for(query(world_.player));
}
Dictionary TideGameBridge::husbandry_data_for(const tide::Interactable& focus) const {
  const bool coop=world_.scene==Scene::Coop;
  const bool barn=world_.scene==Scene::Barn;
  const bool auto_feed=tide::HasFlag(world_.flags,tide::Flag::HasAutoFeed);
  const bool auto_collect=world_.autoCollect;
  const bool near_door=near_husbandry_door(world_);
  bool adult=false, out=false, inside=false;
  for(const auto* herd:{&world_.coopAnimals,&world_.barnAnimals})for(const auto& a:*herd)
    if(a.CanCare()){adult=true;out=out||a.outside;inside=inside||!a.outside;}
  const bool weather=world_.forecast.weather!=tide::Weather::Rain && world_.forecast.weather!=tide::Weather::Storm &&
      world_.forecast.weather!=tide::Weather::Typhoon && tide::GetSeason(world_.clock.day)!=tide::Season::Winter;
  const bool daytime=world_.clock.minute>=360.f&&world_.clock.minute<1080.f;
  const bool any_outdoor=weather&&daytime&&out;
  const int coop_mask=coop?((focus.kind==InteractKind::Incubator?1:0)|(focus.kind==InteractKind::AutoFeeder?2:0)):0;

  int base_focus_area=-1,base_focus_index=-1;
  if(focus.kind==InteractKind::Animal){base_focus_area=focus.animalArea;base_focus_index=focus.index;}
  const bool has_selected=selected_animal_area_>=0 && selected_animal_area_<=1 && selected_animal_index_>=0;
  const bool need_obstacles=any_outdoor && world_.scene==Scene::Overworld;
  auto animals_equal=[](const std::vector<tide::Animal>& a,const std::vector<tide::Animal>& b){
    if(a.size()!=b.size())return false;
    for(size_t i=0;i<a.size();++i){
      if(a[i].kind!=b[i].kind||a[i].pos.x!=b[i].pos.x||a[i].pos.y!=b[i].pos.y||
         a[i].fed!=b[i].fed||a[i].produceReady!=b[i].produceReady||a[i].mood!=b[i].mood||
         a[i].petted!=b[i].petted||a[i].outside!=b[i].outside||
         a[i].incubating!=b[i].incubating||a[i].incubateDays!=b[i].incubateDays)return false;
    }
    return true;
  };
  auto obstacles_match=[&]() -> bool {
    if(!need_obstacles)return cached_husbandry_obstacles_.empty();
    size_t idx=0;
    const size_t n=cached_husbandry_obstacles_.size();
    for(const auto& t:world_.fruitTrees){
      if(idx>=n||cached_husbandry_obstacles_[idx].x!=t.pos.x||cached_husbandry_obstacles_[idx].y!=t.pos.y)return false;
      ++idx;
    }
    for(const auto& m:world_.machines){
      if(idx>=n||cached_husbandry_obstacles_[idx].x!=m.pos.x||cached_husbandry_obstacles_[idx].y!=m.pos.y)return false;
      ++idx;
    }
    for(const auto& c:world_.chests){
      if(c.scene!=Scene::Overworld)continue;
      if(idx>=n||cached_husbandry_obstacles_[idx].x!=c.pos.x||cached_husbandry_obstacles_[idx].y!=c.pos.y)return false;
      ++idx;
    }
    return idx==n;
  };
  const bool sel_match = cached_husbandry_has_sel_==has_selected &&
      (!has_selected || (cached_husbandry_sel_area_==selected_animal_area_ &&
                         cached_husbandry_sel_index_==selected_animal_index_ &&
                         cached_husbandry_player_.x==world_.player.x &&
                         cached_husbandry_player_.y==world_.player.y));
  if(cached_husbandry_valid_ && sel_match && cached_husbandry_layout_==world_.layoutId &&
     cached_husbandry_scene_==world_.scene && cached_husbandry_epoch_==animal_epoch_ &&
     cached_husbandry_focus_area_==base_focus_area && cached_husbandry_focus_index_==base_focus_index &&
     cached_husbandry_coop_mask_==coop_mask && cached_husbandry_near_door_==near_door &&
     cached_husbandry_auto_feed_==auto_feed && cached_husbandry_auto_collect_==auto_collect &&
     cached_husbandry_weather_ok_==weather &&
     cached_husbandry_daytime_==daytime && cached_husbandry_any_outdoor_==any_outdoor &&
     animals_equal(cached_husbandry_coop_,world_.coopAnimals) &&
     animals_equal(cached_husbandry_barn_,world_.barnAnimals) &&
     obstacles_match()) {
    return cached_husbandry_dict_;
  }

  int focus_area=base_focus_area,focus_index=base_focus_index;
  Dictionary data;
  const auto all=world_.AnimalPresences();
  data[k_.available]=coop||barn;
  data[k_.area]=coop?"coop":barn?"barn":"";
  data[k_.epoch]=animal_epoch_;
  const auto* egg_in_machine=world_.IncubatingEgg();
  data["incubation_days"]=egg_in_machine?egg_in_machine->incubateDays:0;
  if(coop && egg_in_machine) {
    data["incubation_name"]=item_name_str(world_.AnimalProduct(egg_in_machine->kind));
    data[k_.incubation_icon]=item_icon(world_.AnimalProduct(egg_in_machine->kind));
    data["hatch_in_barn"]=egg_in_machine->kind==tide::AnimalKind::Dinosaur;
  }
  Array animals,facilities;
  if(coop||barn) {
    // Decorative floor dressing only. Never grant a second selectable
    // target for an animal out on the grass or a crowded imported herd.
    const auto& herd=coop?world_.coopAnimals:world_.barnAnimals;
    Array beds;
    if(herd.size()<=8) for(const auto& p:all) {
      if(p.ref.area!=(coop?0:1)) continue;
      const auto& a=herd[size_t(p.ref.index)];
      if(!a.CanCare()) continue;
      Dictionary bed;
      bed[k_.pos]=vec(p.indoors);
      bed[k_.index]=p.ref.index;
      bed[k_.kind]=int(a.kind);
      beds.append(bed);
    }
    data["beds"]=beds;
  }
  struct Group { tide::AnimalPresence p; int count=0; };
  std::vector<Group> groups;
  groups.reserve(all.size());
  int visible_total=0;
  if(has_selected) {
    const size_t offset=selected_animal_area_==0?0:world_.coopAnimals.size();
    const auto& herd=selected_animal_area_==0?world_.coopAnimals:world_.barnAnimals;
    if(size_t(selected_animal_index_)<herd.size() && offset+size_t(selected_animal_index_)<all.size()){
      const auto& selected=all[offset+size_t(selected_animal_index_)];
      if(selected.scene==world_.scene && tide::Dist(world_.player,selected.pos)<=selected.radius){
        focus_area=selected_animal_area_;focus_index=selected_animal_index_;
      }
    }
  }
  for(const auto& p:all){
    if(p.scene!=world_.scene)continue;
    ++visible_total;
    bool grouped=false;
    for(auto& group:groups){
      if(group.p.pos.x==p.pos.x && group.p.pos.y==p.pos.y){
        ++group.count;
        if(p.ref.area==focus_area&&p.ref.index==focus_index)group.p=p;
        grouped=true;
        break;
      }
    }
    if(!grouped)groups.push_back({p,1});
  }
  for(const auto& group:groups){
      const auto& p=group.p;
      const bool group_barn=p.ref.area==1;
      const auto& herd=group_barn?world_.barnAnimals:world_.coopAnimals;
      const auto& animal=herd[size_t(p.ref.index)];
      const auto product=world_.AnimalProduct(animal.kind);
      Dictionary row;row[k_.area]=group_barn?"barn":"coop";row[k_.area_id]=p.ref.area;row[k_.index]=p.ref.index;row[k_.kind]=int(animal.kind);
      row[k_.name]=animal_name_str(animal.kind);row[k_.pos]=vec(p.pos);
      row[k_.actual_pos]=vec(p.pos);row[k_.actual_scene]=str(scene_key(p.scene));row[k_.visible]=true;
      row[k_.group_count]=group.count;row[k_.epoch]=animal_epoch_;
      row[k_.fed]=animal.fed;row[k_.petted]=animal.petted;row[k_.mood]=animal.mood;
      row[k_.produce_ready]=animal.produceReady;row[k_.outside]=animal.outside;
      row[k_.incubating]=animal.incubating;row[k_.incubate_days]=animal.incubateDays;
      row[k_.can_care]=animal.CanCare();row[k_.can_collect]=animal.CanCollect();
      if(animal.CanCollect()) {
        const auto grade=tide::Animal::QualityAt(animal.mood);
        row[k_.quality]=grade;row[k_.quality_name]=quality_name_str(grade);
        const auto next=tide::Animal::QualityAt(animal.MoodAfterPet());
        if(next>grade) row["pet_quality_name"]=quality_name_str(next);
      }
      const auto egg=(product==ItemId::Egg||product==ItemId::BrownEgg||product==ItemId::DuckEgg||
                      product==ItemId::VoidEgg||product==ItemId::DinoEgg)?product:ItemId::Egg;
      row[k_.incubation_icon]=item_icon(egg);
      row[k_.product_id]=int(product);row[k_.product_name]=item_name_str(product);row[k_.product_icon]=item_icon(product);animals.append(row);
  }
  if(coop){
      for(const auto kind:{InteractKind::Incubator,InteractKind::AutoFeeder}){
        const auto place=world_.PlayPlace(kind);
        if(place.radius<=0)continue;
        const auto at_center=query(place.pos);
        Dictionary row;row[k_.kind]=int(kind);row[k_.key]=kind==InteractKind::Incubator?"incubator":"auto_feeder";
        row[k_.name]=str(place.name);row[k_.pos]=vec(place.pos);row[k_.radius]=place.radius;
        row[k_.center_is_target]=at_center.kind==kind;row[k_.nearby]=focus.kind==kind;
        facilities.append(row);
      }
  }
  data[k_.focused_area]=focus_area;data[k_.focused_index]=focus_index;
  data[k_.available]=coop||barn||(world_.scene==Scene::Overworld&&visible_total>0);
  data[k_.total_animals]=visible_total;data[k_.group_count]=int(groups.size());
  data[k_.animals]=animals;data[k_.facilities]=facilities;
  data[k_.auto_feed]=auto_feed;
  data[k_.auto_collect]=auto_collect;
  data["near_gate"]=near_door;
  data[k_.can_release_animals]=near_door&&inside&&weather&&daytime;
  data[k_.can_bring_in_animals]=near_door&&out;
  data[k_.pasture_reason]=str(!near_door?"走近棚舍门。":!adult?"还没有可以放牧的动物。":!weather?"天气不适合放牧。":!daytime?"夜间动物留在棚里。":"");
  cached_husbandry_layout_=world_.layoutId;cached_husbandry_scene_=world_.scene;
  cached_husbandry_epoch_=animal_epoch_;cached_husbandry_focus_area_=base_focus_area;
  cached_husbandry_focus_index_=base_focus_index;
  cached_husbandry_has_sel_=has_selected;
  cached_husbandry_sel_area_=has_selected?selected_animal_area_:-1;
  cached_husbandry_sel_index_=has_selected?selected_animal_index_:-1;
  cached_husbandry_player_=world_.player;
  cached_husbandry_coop_mask_=coop_mask;cached_husbandry_near_door_=near_door;
  cached_husbandry_auto_feed_=auto_feed;cached_husbandry_auto_collect_=auto_collect;
  cached_husbandry_weather_ok_=weather;
  cached_husbandry_daytime_=daytime;cached_husbandry_any_outdoor_=any_outdoor;
  cached_husbandry_coop_=world_.coopAnimals;cached_husbandry_barn_=world_.barnAnimals;
  cached_husbandry_obstacles_.clear();
  if(need_obstacles){
    cached_husbandry_obstacles_.reserve(world_.fruitTrees.size()+world_.machines.size()+world_.chests.size());
    for(const auto& t:world_.fruitTrees)cached_husbandry_obstacles_.push_back(t.pos);
    for(const auto& m:world_.machines)cached_husbandry_obstacles_.push_back(m.pos);
    for(const auto& c:world_.chests)if(c.scene==Scene::Overworld)cached_husbandry_obstacles_.push_back(c.pos);
  }
  cached_husbandry_dict_=data;cached_husbandry_valid_=true;
  return data;
}
Dictionary TideGameBridge::pet_animal(int64_t index){
  if(fishing_busy())return fishing_error(tide::FishingCode::Busy,"先完成或取消这一杆。");
  const bool barn=world_.scene==Scene::Barn;
  if(!barn&&world_.scene!=Scene::Coop)return result(false,"先进入鸡舍或牲口棚。");
  const auto& herd=barn?world_.barnAnimals:world_.coopAnimals;
  if(index<0||index>=int64_t(herd.size()))return result(false,"没有这只动物。");
  const auto target=query(world_.player);
  if(target.kind!=InteractKind::Animal||target.index!=index||target.animalArea!=(barn?1:0))
    return result(false,"先走近这只动物。");
  return animal_action(barn?1:0,index,animal_epoch_,"pet");
}
Dictionary TideGameBridge::nearby_animal_targets(int64_t offset,int64_t limit) const {
  if(offset<0||limit<=0||limit>64)return result(false,"选择范围无效。");
  const auto all=world_.AnimalPresences();
  // Individual rows are paged; the overview counts everyone, including
  // those inside either building and multiple animals at the same point.
  Array rows;
  int64_t total=0;
  struct Totals {
    int adults=0, ready=0, fed=0, petted=0, outside=0, eggs=0, left=0, hungry=0;
    Dictionary data() const {
      Dictionary d;
      d["adults"]=adults; d["ready"]=ready; d["fed"]=fed; d["petted"]=petted;
      d["outside"]=outside; d["eggs"]=eggs; d["left"]=left; d["hungry"]=hungry;
      return d;
    }
  };
  Totals farm, houses[2];
  Array pasture_kinds;
  const tide::AnimalPresence* next=nullptr;
  bool next_petted=true;
  int blocked=0;
  float nearest=std::numeric_limits<float>::max();
  Dictionary hatch;
  for(const auto& p:all) {
    const auto& herd=p.ref.area==0?world_.coopAnimals:world_.barnAnimals;
    const auto& a=herd[size_t(p.ref.index)];
    for(Totals* t:{&farm,&houses[p.ref.area]}) {
      if(a.incubating){ ++t->eggs; continue; }
      ++t->adults;
      t->outside+=p.scene==Scene::Overworld;
      t->ready+=a.CanCollect(); t->fed+=a.fed; t->petted+=a.petted;
      t->left+=a.NeedsCare(p.scene==Scene::Overworld);
      t->hungry+=!a.fed && p.scene!=Scene::Overworld;
    }
    // Art only, at most the two standard houses; no remote action handles.
    if(p.scene==Scene::Overworld && pasture_kinds.size()<16) pasture_kinds.append(int(a.kind));
    if(a.incubating && hatch.is_empty()) {
      hatch[k_.name]=animal_name_str(a.kind);
      hatch[k_.area_id]=p.ref.area; hatch[k_.incubate_days]=a.incubateDays;
      hatch[k_.product_icon]=item_icon(world_.AnimalProduct(a.kind));
    }
    if(p.scene!=world_.scene) continue;
    const float distance=tide::Dist(world_.player,p.pos);
    if(distance>p.radius) {
      if(!a.NeedsCare(p.scene==Scene::Overworld)) continue;
      // Visit the untouched neighbours before returning to collect.
      // With a full bag a pat still works. After that, never guide the
      // player back and forth between two products that won't fit.
      if(a.petted && a.CanCollect() && !world_.CanAddItem(world_.AnimalProduct(a.kind),1,
            world_.AbsDay(),tide::Animal::QualityAt(a.mood))) {
        ++blocked;
        continue;
      }
      if(!next || (next_petted && !a.petted) || (next_petted==a.petted && distance<nearest)) {
        next=&p;
        next_petted=a.petted;
        nearest=distance;
      }
      continue;
    }
    if(total>=offset&&total-offset<limit){
      const auto product=world_.AnimalProduct(a.kind);
      Dictionary row;row[k_.area_id]=p.ref.area;row[k_.area]=p.ref.area==0?"coop":"barn";
      row[k_.index]=p.ref.index;row[k_.epoch]=animal_epoch_;row[k_.actual_scene]=str(scene_key(p.scene));
      row[k_.actual_pos]=vec(p.pos);row[k_.name]=animal_name_str(a.kind);row[k_.kind]=int(a.kind);
      row[k_.incubating]=a.incubating;row[k_.incubate_days]=a.incubateDays;
      row[k_.can_care]=a.CanCare();row[k_.can_collect]=a.CanCollect();
      row[k_.fed]=a.fed;row[k_.petted]=a.petted;row[k_.mood]=a.mood;
      row[k_.produce_ready]=a.produceReady;row["needs_care"]=a.NeedsCare(p.scene==Scene::Overworld);
      row[k_.product_id]=int(product);row[k_.product_name]=item_name_str(product);
      row[k_.product_icon]=item_icon(product);
      if(a.incubating) row[k_.incubation_icon]=item_icon(product);
      if(a.CanCare()) row["pet_mood"]=a.MoodAfterPet();
      if(a.CanCollect()) {
        const auto quality=tide::Animal::QualityAt(a.mood);
        const auto after_pet=tide::Animal::QualityAt(a.MoodAfterPet());
        row[k_.quality]=quality;row[k_.quality_name]=quality_name_str(quality);
        row["pet_quality"]=after_pet;row["pet_quality_name"]=quality_name_str(after_pet);
        row["has_room"]=world_.CanAddItem(product,1,world_.AbsDay(),quality);
        row["room_after_pet"]=world_.CanAddItem(product,1,world_.AbsDay(),after_pet);
      }
      rows.append(row);
    }
    ++total;
  }
  Dictionary d=result(true,"");d[k_.epoch]=animal_epoch_;d[k_.total]=total;d[k_.offset]=offset;
  d[k_.next_offset]=(offset<total && limit<total-offset)?offset+limit:-1;d[k_.animals]=rows;
  Dictionary counts=farm.data();
  counts["blocked_pickups"]=blocked;
  counts["pasture_kinds"]=pasture_kinds;
  counts["coop"]=houses[0].data();counts["barn"]=houses[1].data();
  counts["hatch"]=hatch; counts["near_gate"]=near_husbandry_door(world_);
  counts["winter"]=tide::GetSeason(world_.clock.day)==tide::Season::Winter;
  counts["rain"]=world_.forecast.weather==tide::Weather::Rain ||
      world_.forecast.weather==tide::Weather::Storm || world_.forecast.weather==tide::Weather::Typhoon;
  if(next) {
    const auto& herd=next->ref.area==0?world_.coopAnimals:world_.barnAnimals;
    const auto& a=herd[size_t(next->ref.index)];
    Dictionary hint;
    hint[k_.area_id]=next->ref.area; hint[k_.index]=next->ref.index; hint[k_.epoch]=animal_epoch_;
    hint[k_.actual_pos]=vec(next->pos); hint[k_.actual_scene]=str(scene_key(next->scene));
    hint[k_.name]=animal_name_str(a.kind); hint[k_.kind]=int(a.kind);
    hint[k_.petted]=a.petted;
    if(a.CanCollect()) hint[k_.product_name]=item_name_str(world_.AnimalProduct(a.kind));
    counts["next"]=hint;
  }
  d["farm"]=counts;
  return d;
}
Dictionary TideGameBridge::animal_select(int64_t area,int64_t index,int64_t epoch){
  if(epoch!=animal_epoch_||area<0||area>1||index<0||index>std::numeric_limits<int>::max())
    return result(false,"动物选择已经失效。");
  tide::AnimalPresence p;
  if(!world_.AnimalPresenceAt({int(area),int(index)},&p)||p.scene!=world_.scene||
     tide::Dist(world_.player,p.pos)>p.radius)return result(false,"先走近这只动物。");
  selected_animal_area_=int(area);selected_animal_index_=int(index);
  Dictionary d=result(true,"");d[k_.area_id]=area;d[k_.index]=index;d[k_.epoch]=epoch;return d;
}
Dictionary TideGameBridge::animal_action(int64_t area,int64_t index,int64_t epoch,const String& action){
  if(fishing_busy())return fishing_error(tide::FishingCode::Busy,"先完成或取消这一杆。");
  if(epoch!=animal_epoch_||area<0||area>1||index<0||index>std::numeric_limits<int>::max())
    return result(false,"动物选择已经失效。");
  if(action!="care"&&action!="pet")return result(false,"没有这种动物操作。");
  tide::AnimalPresence p;
  if(!world_.AnimalPresenceAt({int(area),int(index)},&p)||p.scene!=world_.scene||
     tide::Dist(world_.player,p.pos)>p.radius)return result(false,"先走近这只动物。");
  auto& herd=area==0?world_.coopAnimals:world_.barnAnimals;
  const auto before=herd[size_t(index)];std::string message;bool ok=false;
  if(action=="pet")ok=world_.TryPetAnimal(int(area),int(index),&message);
  else{
    message=world_.ActAnimalAt({int(area),int(index)},world_.player,nullptr);
    const auto& after=herd[size_t(index)];
    ok=!before.CanCare()||before.produceReady!=after.produceReady||before.fed!=after.fed||
       before.petted!=after.petted||before.mood!=after.mood;
  }
  Dictionary d=result(ok,message);d[k_.kind]="husbandry_action";d[k_.area_id]=area;d[k_.index]=index;
  if (ok && before.CanCare()) {
    d["animal_kind"]=int(before.kind);
    d["first_care"]=!before.petted && herd[size_t(index)].petted;
  }
  if(action=="pet") d[k_.action]="pet";
  else if(!before.CanCare()) d[k_.action]="inspect_incubation";
  else if(before.CanCollect()) d[k_.action]="collect";
  else d[k_.action]=(before.fed || p.scene==Scene::Overworld)?"pet":"care";
  if(ok && action=="care" && before.CanCollect()) {
    const auto product=world_.AnimalProduct(before.kind);
    d[k_.product_name]=item_name_str(product); d[k_.product_icon]=item_icon(product);
    d[k_.quality_name]=quality_name_str(tide::Animal::QualityAt(before.mood));
  }
  return d;
}
Dictionary TideGameBridge::let_out_animals(){
  if(fishing_busy())return fishing_error(tide::FishingCode::Busy,"先完成或取消这一杆。");
  if(!near_husbandry_door(world_))return result(false,"先走到棚舍门边。");
  std::string message;const bool ok=world_.TryLetOutAnimals(&message);
  Dictionary d=result(ok,message);d[k_.kind]="husbandry_action";d[k_.action]="pasture";return d;
}
Dictionary TideGameBridge::bring_in_animals(){
  if(fishing_busy())return fishing_error(tide::FishingCode::Busy,"先完成或取消这一杆。");
  if(!near_husbandry_door(world_))return result(false,"先走到棚舍门边。");
  std::string message;const bool ok=world_.TryBringInAnimals(&message);
  Dictionary d=result(ok,message);d[k_.kind]="husbandry_action";d[k_.action]="bring_in";return d;
}
void TideGameBridge::invalidate_snapshot_caches() const {
  cached_clock_valid_=false; cached_clock_day_=-1; cached_clock_min_=-1; cached_clock_str_=String();
  cached_tide_hint_ptr_=nullptr; cached_tide_hint_str_=String();
  cached_eco_grade_ptr_=nullptr; cached_eco_grade_str_=String();
  cached_bin_valid_=false; cached_bin_day_=-1; cached_bin_earned_=0; cached_bin_items_=0; cached_bin_entries_.clear(); cached_bin_dict_=Dictionary();
  cached_museum_valid_=false; cached_museum_n_=-1; cached_museum_last_=ItemId::None; cached_museum_dict_=Dictionary();
  cached_community_valid_=false; cached_community_bits_=0; cached_community_pond_fish_=ItemId::None; cached_community_dict_=Dictionary();
  cached_places_valid_=false; cached_places_=Array();
  cached_layout_valid_=false; cached_layout_dict_=Dictionary();
  cached_shore_jog_valid_=false; cached_shore_jog_seed_=0; cached_shore_jog_min_=0.f;
  cached_waterline_valid_=false; cached_waterline_clamped_flat_=false; cached_waterline_samples_=Array();
  cached_forecast_valid_=false; cached_forecast_year_=-1; cached_forecast_day_=-1; cached_today_spring_tide_=false; cached_spring_tide_soon_=false; cached_forecast_array_=Array();
  cached_inv_valid_=false; cached_inv_kit_mask_=0; cached_inv_hook_q_=0; cached_inv_hook_b_=0; cached_inv_array_=Array();
  cached_planting_valid_=false; cached_planting_hotbar_=-1;
  cached_farm_valid_=false; cached_farm_array_=Array();
  cached_gh_farm_valid_=false; cached_gh_farm_array_=Array();
  cached_farm_focus_valid_=false; cached_farm_focus_index_=-1; cached_farm_focus_dict_=Dictionary();
  cached_trees_valid_=false; cached_trees_.clear(); cached_trees_array_=Array();
  cached_rocks_valid_=false; cached_rocks_.clear(); cached_rocks_array_=Array();
  cached_bubbles_valid_=false; cached_bubbles_.clear(); cached_bubbles_array_=Array();
  cached_drift_valid_=false; cached_drift_.clear(); cached_drift_array_=Array();
  cached_plots_valid_=false; cached_plots_.clear(); cached_plots_array_=Array();
  cached_npcs_valid_=false; cached_npcs_.clear(); cached_npcs_array_=Array();
  cached_machines_valid_=false; cached_machines_.clear(); cached_machines_array_=Array(); cached_machine_sites_array_=Array();
  cached_mine_rocks_valid_=false; cached_mine_rocks_.clear(); cached_mine_rocks_array_=Array();
  cached_mine_mobs_valid_=false; cached_mine_mobs_.clear(); cached_mine_mobs_array_=Array();
  cached_fishing_valid_=false; cached_fishing_layout_=tide::LayoutId::Legacy;
  cached_fishing_bar_hw_=-1.f; cached_fishing_bar_=-1.f; cached_fishing_fish_=-1.f; cached_fishing_prog_=-1.f;
  cached_fishing_dict_=Dictionary();
  cached_husbandry_valid_=false; cached_husbandry_has_sel_=false; cached_husbandry_sel_area_=-1; cached_husbandry_sel_index_=-1;
  cached_husbandry_auto_collect_=false;
  cached_husbandry_coop_.clear(); cached_husbandry_barn_.clear(); cached_husbandry_obstacles_.clear(); cached_husbandry_dict_=Dictionary();
  cached_save_valid_=false; cached_has_save_=false; cached_save_error_.clear(); cached_save_error_str_=String();
  cached_empty_dict_=Dictionary();
  cached_prompt_valid_=false; cached_prompt_kind_=InteractKind::None; cached_prompt_index_=-1;
  cached_prompt_pos_={}; cached_prompt_title_.clear(); cached_prompt_verb_.clear();
  cached_prompt_precast_=false; cached_prompt_dict_=Dictionary();
}
String TideGameBridge::current_scene_key() const {
  const size_t idx=static_cast<size_t>(world_.scene);
  return idx<kSceneCacheCount?str_cache_.scene_keys[idx]:String(scene_key(world_.scene));
}
Dictionary TideGameBridge::build_farm_row(int index, tide::Vec2 pos, const tide::FarmTile& t,
                                          const String& plant_name, bool plant_allowed) const {
  Dictionary d;
  d[k_.index]=index;d[k_.pos]=vec(pos);d[k_.tilled]=t.tilled;d[k_.watered]=t.watered;
  d[k_.crop]=int(t.crop);d[k_.name]=crop_name_str(t.crop);d[k_.stage]=t.stage;d[k_.need]=world_.GrowNeed(t.crop);
  d[k_.ready]=world_.FarmReady(t);d[k_.fertilized]=t.fertilized;d[k_.fert_tier]=int(t.fertTier);d[k_.speed_gro]=t.speedGro;
  d[k_.sprinkler_tier]=std::max(int(t.sprinklerTier),t.sprinkler?1:0);d[k_.giant]=t.giant;d[k_.quality]=int(t.quality);d[k_.verb]=str(world_.FarmVerb(t));
  d[k_.plant_name]=plant_name;
  d[k_.plant_allowed]=plant_allowed;
  return d;
}
Dictionary TideGameBridge::snapshot() const {
  return build_snapshot(true);
}
Dictionary TideGameBridge::frame_snapshot() const {
  return build_snapshot(false);
}
Dictionary TideGameBridge::build_snapshot(bool check_save_disk) const {
  Dictionary s;
  s[k_.seed]=int64_t(world_.seed);
  int clock_min=0;
  if(std::isfinite(world_.clock.minute)){
    const double wrapped=std::fmod(double(world_.clock.minute),double(tide::kMinutesPerDay));
    clock_min=int(std::floor(wrapped));
    if(clock_min<0)clock_min+=tide::kMinutesPerDay;
    clock_min=std::clamp(clock_min,0,tide::kMinutesPerDay-1);
  }
  if(!cached_clock_valid_||cached_clock_day_!=world_.clock.day||cached_clock_min_!=clock_min){
    cached_clock_str_=str(tide::FormatClockShort(world_.clock));
    cached_clock_day_=world_.clock.day;cached_clock_min_=clock_min;cached_clock_valid_=true;
  }
  s[k_.clock]=cached_clock_str_;
  const auto season=tide::GetSeason(world_.clock.day);
  s[k_.season]=int(season);
  s[k_.season_name]=season_name_str(season);
  s[k_.season_day]=tide::SeasonDayOf(world_.clock.day);s[k_.year]=world_.clock.year;
  const int abs_day=world_.AbsDay();
  s[k_.day]=abs_day;s[k_.minute]=world_.clock.minute;
  s[k_.weather]=size_t(world_.forecast.weather)<str_cache_.weathers.size()?str_cache_.weathers[size_t(world_.forecast.weather)]:str(tide::WeatherName(world_.forecast.weather));
  const String tide_label=size_t(world_.tide.phase)<str_cache_.tide_phases.size()?str_cache_.tide_phases[size_t(world_.tide.phase)]:str(tide::TidePhaseName(world_.tide.phase));
  s[k_.tide_phase]=tide_label;s[k_.tide_name]=tide_label;s[k_.tide_height]=world_.tide.height;
  const float waterline_y=world_.WaterlineY();
  s[k_.waterline]=waterline_y;s[k_.flats_walkable]=world_.tide.flatsWalkable;
  s[k_.tide_deep_exposed]=world_.tide.deepExposed;
  s[k_.tide_typhoon_surge]=world_.tide.typhoonSurge;
  // After a low-tide nap the tide may have just turned. Allow time to
  // walk from the hut, examine and replace a stone, then walk back.
  // Only the first 45 in-game minutes after a measured trough may start a
  // new trip. A long low plateau can already have spent that window before
  // the water turns. Allow at least as much time ahead, with room to spare.
  constexpr int trip = 45;
  const double now = tide::AbsoluteMinutes(world_.clock);
  s[k_.tide_early_rise] = world_.tide.flatsWalkable &&
      world_.tide.phase == tide::TidePhase::Rising &&
      world_.clock.minute + trip < tide::kMinutesPerDay &&
      tide::RawTideHeight(now + trip) < .42f &&
      tide::NextExtremum(now - trip, false, trip + 3).first <= trip;
  const char* tide_hint_ptr=tide::TideHint(world_.tide);
  if(tide_hint_ptr!=cached_tide_hint_ptr_){cached_tide_hint_ptr_=tide_hint_ptr;cached_tide_hint_str_=str(tide_hint_ptr);}
  s[k_.tide_hint]=cached_tide_hint_str_;
  s[k_.tide_forecast_unlocked]=world_.TideForecastUnlocked();
  s[k_.minutes_to_next_low]=world_.tide.minutesToNextLow;
  s[k_.minutes_to_next_high]=world_.tide.minutesToNextHigh;
  const double next_low_sum=double(world_.clock.minute)+double(world_.tide.minutesToNextLow);
  const double next_low_mod=std::isfinite(next_low_sum)?std::fmod(next_low_sum,double(tide::kMinutesPerDay)):0.0;
  const int next_low_raw=std::isfinite(next_low_mod)?int(std::lround(next_low_mod)):0;
  s[k_.next_low_tide_minute]=((next_low_raw%tide::kMinutesPerDay)+tide::kMinutesPerDay)%tide::kMinutesPerDay;
  if(!cached_forecast_valid_ || cached_forecast_year_!=world_.clock.year || cached_forecast_day_!=world_.clock.day){
    const auto lows=tide::ForecastLows(world_.clock,3);
    Array fc;fc.resize(int(lows.size()));
    bool today_spring=false;bool soon_spring=false;
    for(size_t i=0;i<lows.size();++i){
      const auto& m=lows[i];
      const float low_h=tide::TideLowHeight(m);
      const bool spring=tide::IsSpringTideLow(m);
      if(i==0)today_spring=spring;
      if(spring)soon_spring=true;
      Dictionary entry;
      entry[k_.day_offset]=int(i);
      entry[k_.year]=m.year;
      entry[k_.day]=m.day;
      entry[k_.season_name]=season_name_str(tide::GetSeason(m.day));
      entry[k_.season_day]=tide::SeasonDayOf(m.day);
      entry[k_.minute]=m.minuteOfDay;
      entry[k_.time_text]=format_hhmm(m.minuteOfDay);
      entry[k_.label]=str(tide::FormatTideLow(m));
      entry[k_.low_height]=low_h;
      entry[k_.is_spring_tide]=spring;
      fc[int(i)]=entry;
    }
    cached_forecast_array_=fc;cached_today_spring_tide_=today_spring;cached_spring_tide_soon_=soon_spring;
    cached_forecast_year_=world_.clock.year;cached_forecast_day_=world_.clock.day;cached_forecast_valid_=true;
  }
  s[k_.is_spring_tide]=cached_today_spring_tide_;
  s[k_.spring_tide_soon]=cached_spring_tide_soon_;
  s[k_.tide_forecast]=cached_forecast_array_;
  const float eco_clamped=std::isfinite(world_.ecology)?std::clamp(world_.ecology,0.0f,1.0f):0.72f;
  s[k_.ecology]=eco_clamped;
  s[k_.ecology_percent]=int(std::lround(eco_clamped*100.0f));
  const char* eco_ptr=ecology_grade_label(eco_clamped);
  if(eco_ptr!=cached_eco_grade_ptr_){cached_eco_grade_ptr_=eco_ptr;cached_eco_grade_str_=str(eco_ptr);}
  s[k_.ecology_grade]=cached_eco_grade_str_;
  {
    const auto& src=world_.lastBinSettlement;
    bool bin_match=cached_bin_valid_ && cached_bin_day_==src.settleDay &&
        cached_bin_earned_==src.totalEarned && cached_bin_items_==src.totalItems &&
        cached_bin_entries_.size()==src.entries.size();
    if(bin_match){
      for(size_t i=0;i<src.entries.size();++i){
        const auto& a=cached_bin_entries_[i];const auto& b=src.entries[i];
        if(a.id!=b.id||a.quality!=b.quality||a.count!=b.count||a.unitPrice!=b.unitPrice||a.subtotal!=b.subtotal){bin_match=false;break;}
      }
    }
    if(!bin_match){
      Dictionary bin_report;
      bin_report[k_.settle_day]=src.settleDay;
      bin_report[k_.total_earned]=src.totalEarned;
      bin_report[k_.total_items]=src.totalItems;
      Array bin_entries;
      bin_entries.resize(int(src.entries.size()));
      for(size_t i=0;i<src.entries.size();++i){
        const auto& e=src.entries[i];
        Dictionary d;
        d[k_.id]=int(e.id);
        d[k_.name]=item_name_str(e.id);
        d[k_.quality]=int(e.quality);
        d[k_.quality_name]=quality_name_str(e.quality);
        d[k_.count]=e.count;
        d[k_.unit_price]=e.unitPrice;
        d[k_.subtotal]=e.subtotal;
        bin_entries[int(i)]=d;
      }
      bin_report[k_.entries]=bin_entries;
      cached_bin_day_=src.settleDay;cached_bin_earned_=src.totalEarned;cached_bin_items_=src.totalItems;
      cached_bin_entries_=src.entries;cached_bin_dict_=bin_report;cached_bin_valid_=true;
    }
    s[k_.last_bin_settlement]=cached_bin_dict_;
  }
  if(!cached_shore_jog_valid_ || cached_shore_jog_seed_!=world_.seed){
    float min_jog=std::numeric_limits<float>::infinity();
    for(int x=0;x<=640;++x){
      const float j=tide::ShoreJog(float(x),world_.seed);
      cached_shore_jog_[size_t(x)]=j;
      if(j<min_jog)min_jog=j;
    }
    cached_shore_jog_min_=min_jog;cached_shore_jog_seed_=world_.seed;cached_shore_jog_valid_=true;
  }
  const float dike_top=(cached_waterline_valid_ && cached_waterline_layout_==world_.layoutId)
      ? cached_waterline_dike_top_ : tide::Geometry(world_.layoutId).dikeTop;
  const bool flat_now=(waterline_y+cached_shore_jog_min_>=dike_top);
  const bool waterline_hit=cached_waterline_valid_ && cached_waterline_layout_==world_.layoutId &&
      cached_waterline_seed_==world_.seed &&
      ((!check_save_disk && world_.scene!=Scene::Overworld) ||
       (flat_now && cached_waterline_clamped_flat_) ||
       cached_waterline_y_==waterline_y ||
       (!check_save_disk && !flat_now && !cached_waterline_clamped_flat_ &&
        std::fabs(waterline_y-cached_waterline_y_)<0.05f));
  if(!waterline_hit){
    Array water;water.resize(641);
    for(int x=0;x<=640;++x)water[x]=std::min(dike_top,waterline_y+cached_shore_jog_[size_t(x)]);
    cached_waterline_samples_=water;cached_waterline_layout_=world_.layoutId;cached_waterline_seed_=world_.seed;
    cached_waterline_dike_top_=dike_top;cached_waterline_y_=waterline_y;
    cached_waterline_clamped_flat_=flat_now;cached_waterline_valid_=true;
  }
  s[k_.waterline_samples]=cached_waterline_samples_;
  s[k_.has_boat]=world_.hasBoat;s[k_.in_boat]=world_.inBoat;s[k_.has_bus]=tide::HasFlag(world_.flags,tide::Flag::HasBus);s[k_.has_greenhouse]=tide::HasFlag(world_.flags,tide::Flag::HasGreenhouse);s[k_.money]=world_.money;s[k_.stamina]=world_.stamina;s[k_.hp]=world_.hp;s[k_.hp_max]=world_.hpMax;
  s[k_.knockout_count]=world_.knockoutCount;s[k_.rescue_count]=world_.rescueCount;
  s[k_.food_buff]=int(world_.foodBuff);
  s[k_.food_buff_name]=size_t(world_.foodBuff)<str_cache_.buffs.size()?str_cache_.buffs[size_t(world_.foodBuff)]:str(buff_name(world_.foodBuff));
  s[k_.food_buff_days]=world_.foodBuffDays;
  s[k_.farm_layout]=int(world_.farmLayout);
  s[k_.farm_layout_name]=farm_layout_name_str(world_.farmLayout);
  s[k_.farm_allows_sprinkler]=tide::FarmLayoutAllowsSprinkler(world_.farmLayout);
  bool pending_ten=false;const int pending_skill=world_.PendingProfession(&pending_ten);
  s[k_.pending_profession_skill]=pending_skill;s[k_.pending_profession_tier]=pending_skill>=0?(pending_ten?10:5):0;
  const size_t scene_idx=static_cast<size_t>(world_.scene);
  s[k_.scene_key]=scene_idx<kSceneCacheCount?str_cache_.scene_keys[scene_idx]:String(scene_key(world_.scene));
  s[k_.scene_name]=scene_idx<kSceneCacheCount?str_cache_.scene_names[scene_idx]:str(scene_name(world_.scene));
  if(world_.scene==Scene::Movie) {
    const bool replay=world_.movieDay==world_.AbsDay();
    s["movie_today"]=replay;
    s["movie_guest"]=replay?int(world_.movieGuest):-1;
    s["movie_title"]=str(tide::MovieTitle(season));
  }
  const int museum_limit=std::clamp(world_.museumN,0,int(world_.museum.size()));
  const ItemId museum_last=museum_limit>0?world_.museum[size_t(museum_limit-1)]:ItemId::None;
  if(!cached_museum_valid_ || cached_museum_n_!=world_.museumN || cached_museum_last_!=museum_last){
    Dictionary museum;
    museum[k_.artifact_count]=world_.MuseumArtifactCount();museum[k_.artifact_total]=tide::kArtifactN;
    museum[k_.mineral_count]=world_.MuseumMineralCount();museum[k_.mineral_total]=tide::kMineralN;
    museum[k_.total_count]=world_.museumN;
    // Real accession numbers, in order. Keep the latest six per case.
    // A geode (or an unrelated donation) is never a mineral on the shelf.
    Array artifacts, minerals;
    for(int i=museum_limit-1;i>=0 && (artifacts.size()<6 || minerals.size()<6);--i) {
      const ItemId item=world_.museum[size_t(i)];
      if(artifacts.size()<6 && tide::IsArtifact(item))
        artifacts.push_front(int(item)-int(ItemId::ArtFirst)+1);
      else if(minerals.size()<6 && tide::IsMineral(item))
        minerals.push_front(int(item)-int(ItemId::MinFirst)+1);
    }
    museum["artifact_shelf"]=artifacts;
    museum["mineral_shelf"]=minerals;
    cached_museum_dict_=museum;cached_museum_n_=world_.museumN;cached_museum_last_=museum_last;cached_museum_valid_=true;
  }
  s[k_.museum]=cached_museum_dict_;
  const bool inv_slots_same=cached_inv_valid_ && inv_equal(cached_inv_slots_,world_.inv);
  const bool inv_match=inv_slots_same && cached_inv_day_==abs_day &&
      cached_inv_weapon_==world_.weaponEq && cached_inv_shoes_==world_.shoes &&
      cached_inv_ring0_==world_.rings[0] && cached_inv_ring1_==world_.rings[1] &&
      cached_inv_prof5_==world_.skillProf5 && cached_inv_prof10_==world_.skillProf10;
  if(!inv_match){
    Array inventory;inventory.resize(int(world_.inv.size()));
    uint8_t inv_kit_mask=0;
    int64_t inv_hook_q=0,inv_hook_b=0;
    for(size_t i=0;i<world_.inv.size();++i){
      const auto& item=world_.inv[i];
      if(item.count>0){
        if(item.id==ItemId::HookQuality)inv_hook_q+=item.count;
        else if(item.id==ItemId::HookBarbed)inv_hook_b+=item.count;
        else{
          for(int kind=0;kind<6;++kind){
            if(item.id==kMachineKits[kind]){inv_kit_mask|=uint8_t(1u<<kind);break;}
          }
        }
      }
      Dictionary d;d[k_.id]=int(item.id);d[k_.name]=item_name_str(item.id);
      d[k_.count]=item.count;d[k_.day]=item.day;d[k_.quality]=int(item.quality);
      d[k_.quality_name]=quality_name_str(item.quality);d[k_.icon]=item_icon(item.id);
      const int fresh=tide::ItemFreshnessDays(item.id,item.day,abs_day);
      d[k_.value]=world_.ValueOf(item.id,fresh,item.quality);d[k_.fresh]=tide::IsSeafood(item.id)&&fresh<=1;
      catch_age_label(d, world_, item, fresh);
      const auto sale_status=tide::ZhenSaleStatusFor(item.id,item.day,abs_day,item.count);
      d[k_.zhen_sale_status]=zhen_sale_key_str(sale_status);
      d[k_.zhen_sale_text]=zhen_sale_text_str(sale_status);
      const auto food = item.count > 0 ? world_.FoodFor(item.id) : tide::FoodEffect{};
      d[k_.equipable]=item.count>0&&equipable(item.id);d[k_.edible]=food.stamina>0;
      if (food.stamina > 0) {
        d[k_.stamina] = food.stamina;
        d[k_.hp] = food.hp;
        d["max_hp_gain"] = food.maxHpGain;
        if (food.days > 0) {
          d[k_.food_buff] = int(food.buff);
          d[k_.food_buff_days] = food.days;
          d[k_.food_buff_name] = str_cache_.buffs[size_t(food.buff)];
        }
      }
      d[k_.equipped]=item.id!=ItemId::None&&(item.id==world_.weaponEq||item.id==world_.shoes||item.id==world_.rings[0]||item.id==world_.rings[1]);
      d[k_.category]=inv_category_str(item.id);
      const auto seed=tide::CropFromSeed(item.id);
      if(seed!=tide::CropId::None){
        const String cs_name=season_name_str(tide::CropSeasonOf(seed));
        d[k_.growing_info]=(tide::CropAnySeason(seed)?str_cache_.grow_any_season:cs_name+str_cache_.grow_season_suffix)+str_cache_.grow_days_mid+String::num_int64(world_.GrowNeed(seed))+str_cache_.grow_days_suffix;
      }
      inventory[int(i)]=d;
    }
    cached_inv_slots_=world_.inv;cached_inv_day_=abs_day;
    cached_inv_weapon_=world_.weaponEq;cached_inv_shoes_=world_.shoes;
    cached_inv_ring0_=world_.rings[0];cached_inv_ring1_=world_.rings[1];
    cached_inv_prof5_=world_.skillProf5;cached_inv_prof10_=world_.skillProf10;
    const int max_i=std::numeric_limits<int>::max();
    cached_inv_kit_mask_=inv_kit_mask;cached_inv_hook_q_=int(std::min<int64_t>(inv_hook_q,max_i));cached_inv_hook_b_=int(std::min<int64_t>(inv_hook_b,max_i));
    cached_inv_array_=inventory;cached_inv_valid_=true;
  }
  const auto q=query(world_.player);
  s[k_.husbandry]=husbandry_data_for(q);s[k_.fishing]=fishing_data_for(q,cached_inv_hook_q_,cached_inv_hook_b_);
  {
    const bool mc=tide::HasFlag(world_.flags,tide::Flag::HasMinecart);
    const bool qr=tide::HasFlag(world_.flags,tide::Flag::HasQuarry);
    const bool pu=(world_.flags2&static_cast<uint64_t>(tide::Flag2::PondUpgraded))!=0;
    const uint8_t cbits=uint8_t((mc?1u:0u)|(qr?2u:0u)|(pu?4u:0u)|(world_.pondRoe?8u:0u));
    if(!cached_community_valid_ || cached_community_bits_!=cbits || cached_community_pond_fish_!=world_.pondFish){
      Dictionary community;
      community[k_.minecart_unlocked]=mc;
      community[k_.quarry_unlocked]=qr;
      community[k_.pond_fish_id]=int(world_.pondFish);
      community[k_.pond_fish_name]=world_.pondFish==ItemId::None?String():item_name_str(world_.pondFish);
      community[k_.pond_ready]=world_.pondRoe;
      community[k_.pond_upgraded]=pu;
      cached_community_dict_=community;cached_community_bits_=cbits;
      cached_community_pond_fish_=world_.pondFish;cached_community_valid_=true;
    }
    s[k_.community_rewards]=cached_community_dict_;
  }
  if(world_.scene==Scene::Home){
    s["journal_desk"]=vec(tide::InteriorJournal().pos);
    if(world_.HasPendingMeteorShard())s["pending_meteor_icon"]=compute_item_icon(ItemId::PrismShard);
  }
  s[k_.player]=vec(world_.player);s[k_.facing]=world_.facing;s[k_.moving]=world_.moving;s[k_.sitting]=world_.sitting;
  s[k_.trade_kind]=-1;
  if(npc_near(active_npc_)&&world_.npcs[size_t(active_npc_)].id==tide::NpcId::Zhen)s[k_.trade_kind]=0;
  else if(trade_open_)s[k_.trade_kind]=trade_kind_;
  if(check_save_disk || !cached_save_valid_){
    bool has_save=false;
    std::string next_err=inspect_save_path(save_path_,&has_save);
    if(!cached_save_valid_ || next_err!=cached_save_error_){
      cached_save_error_=std::move(next_err);
      cached_save_error_str_=cached_save_error_.empty()?String():str(cached_save_error_);
    }
    cached_has_save_=has_save;cached_save_valid_=true;
  }
  s[k_.hotbar]=world_.hotbarSel;s[k_.has_save]=cached_has_save_;
  s[k_.save_status]=cached_save_error_.empty()?(cached_has_save_?k_.v_present:k_.v_missing):k_.v_unavailable;
  s[k_.save_access_error]=cached_save_error_str_;
  s[k_.inventory]=cached_inv_array_;
  const char* prompt_verb_ptr=display_verb(world_,q);
  const char* prompt_title_cstr=q.title?q.title:"";
  const char* prompt_verb_cstr=prompt_verb_ptr?prompt_verb_ptr:"";
  const bool fishingScene=world_.scene==Scene::Overworld ||
      (world_.scene==Scene::Mine && world_.mineKind==tide::MineKind::Town);
  const auto& fish_spots_snap=tide::FishSpots(world_.layoutId);
  bool fishingSpot=q.kind==InteractKind::FishSpot && q.index>=0 && q.index<int(fish_spots_snap.size()) &&
      fish_spots_snap[size_t(q.index)].scene==world_.scene &&
      tide::Dist(world_.player,fish_spots_snap[size_t(q.index)].place.pos)<=fish_spots_snap[size_t(q.index)].place.radius;
  if(fishingSpot && world_.layoutId==tide::LayoutId::Coastal && world_.scene==Scene::Overworld){
    const auto& g=tide::Geometry(world_.layoutId);
    if(size_t(q.index)>=g.fishingSites.size()){
      fishingSpot=false;
    }else{
      const auto& spot=fish_spots_snap[size_t(q.index)];
      const auto& site=g.fishingSites[size_t(q.index)];
      bool matched=false;
      for(const auto& body:g.waterBodies){
        if(body.id==site.waterBodyId && body.kind==spot.water && tide::GeometryContains(body.polygon,site.cast)){
          matched=true;break;
        }
      }
      if(!matched)fishingSpot=false;
      else if(spot.water==tide::FishSpotKind::Ocean &&
              site.cast.y>=tide::GeometryWaterline(world_.layoutId,waterline_y,site.cast.x,world_.seed)){
        fishingSpot=false;
      }
    }
  }
  const bool precast_target=fishingScene && fishingSpot && !fishing_busy() && can_walk(vec(world_.player));
  if(!cached_prompt_valid_ || cached_prompt_kind_!=q.kind || cached_prompt_index_!=q.index ||
     cached_prompt_animal_area_!=q.animalArea ||
     cached_prompt_pos_.x!=q.pos.x || cached_prompt_pos_.y!=q.pos.y ||
     cached_prompt_title_!=prompt_title_cstr || cached_prompt_verb_!=prompt_verb_cstr ||
     cached_prompt_precast_!=precast_target){
    Dictionary prompt;
    prompt[k_.title]=str(prompt_title_cstr);prompt[k_.verb]=str(prompt_verb_cstr);prompt[k_.pos]=vec(q.pos);
    prompt[k_.kind]=int(q.kind);prompt[k_.index]=q.index;
    if(q.kind==InteractKind::Animal) prompt[k_.animal_area]=q.animalArea;
    cached_prompt_animal_area_=q.animalArea;
    prompt[k_.is_fishing_precast_target]=precast_target;
    cached_prompt_kind_=q.kind;cached_prompt_index_=q.index;cached_prompt_pos_=q.pos;
    cached_prompt_title_.assign(prompt_title_cstr);cached_prompt_verb_.assign(prompt_verb_cstr);
    cached_prompt_precast_=precast_target;cached_prompt_dict_=prompt;cached_prompt_valid_=true;
  }
  s[k_.prompt]=cached_prompt_dict_;
  if(world_.scene==Scene::Smith||world_.scene==Scene::Joja||world_.scene==Scene::Saloon)
    s["counter_staff"]=tide::VillageWalks::counter_staff(world_);
  if(world_.scene==Scene::Joja) s["town_works"]=town_facilities(world_);
  if(world_.scene==Scene::Hall) {
    // Three pins per donation group. No inferred progress from other
    // routes: a greenhouse bought elsewhere does not fill this board.
    static_assert(tide::kBundleSlots==3 && tide::kBundleCount==6);
    int pins=0;
    for (int i=0;i<tide::kBundleCount;++i) {
      const auto& bundle=world_.bundles[size_t(i)];
      for(int j=0;j<tide::kBundleSlots;++j)
        if(bundle.have[size_t(j)]>0) pins|=1<<(i*tide::kBundleSlots+j);
    }
    s["hall_pins"]=pins;
  }
  if(world_.scene==Scene::Shop||world_.scene==Scene::Overworld) {
    const int minute=tide::SafeMinuteInt(world_.clock.minute);
    s["tackle_open"]=world_.shopOpenToday;
    s["tackle_receiving"]=world_.shopOpenToday && world_.forecast.weather!=tide::Weather::Typhoon &&
        minute>=tide::kShopOpenStartMin && minute<=tide::kShopOpenEndMin;
  }
  if(world_.scene==Scene::Home) {
    s["pet_position"]=vec(tide::InteriorPet().pos);
    s["pet_today"]=world_.lastPetDay==abs_day;
  }
  {
    const bool npcs_possible=world_.scene==Scene::Overworld||world_.scene==Scene::Shop||world_.scene==Scene::Home;
    bool npcs_match=cached_npcs_valid_ && cached_npcs_scene_==world_.scene;
    if(npcs_match){
      if(!npcs_possible){
        npcs_match=cached_npcs_.empty();
      }else{
        size_t matched=0;
        const size_t n_cached=cached_npcs_.size();
        for(int i=0;i<int(world_.npcs.size());++i){
          if(!npc_visible(i))continue;
          const auto& n=world_.npcs[size_t(i)];
          if(matched>=n_cached){npcs_match=false;break;}
          const auto& a=cached_npcs_[matched];
          if(a.index!=i||a.id!=n.id||a.pos.x!=n.pos.x||a.pos.y!=n.pos.y||a.relation!=n.relation||
             a.intent!=village_walks_.intent(n.id,world_.scene)){npcs_match=false;break;}
          ++matched;
        }
        if(npcs_match&&matched!=n_cached)npcs_match=false;
      }
    }
    if(!npcs_match){
      cached_npcs_.clear();
      if(npcs_possible){
        for(int i=0;i<int(world_.npcs.size());++i){
          if(!npc_visible(i))continue;
          const auto& n=world_.npcs[size_t(i)];
          cached_npcs_.push_back({i,n.id,n.pos,n.relation,village_walks_.intent(n.id,world_.scene)});
        }
      }
      Array npcs;npcs.resize(int(cached_npcs_.size()));
      for(size_t i=0;i<cached_npcs_.size();++i){
        const auto& e=cached_npcs_[i];
        Dictionary d;d[k_.index]=e.index;d[k_.id]=int(e.id);d[k_.name]=npc_name_str(e.id);d[k_.role]=npc_role_str(e.id);d[k_.pos]=vec(e.pos);d[k_.relation]=e.relation;
        d["look_at"]=vec(e.intent.look);
        d["activity"]=int(e.intent.activity);
        npcs[int(i)]=d;
      }
      cached_npcs_scene_=world_.scene;cached_npcs_array_=npcs;cached_npcs_valid_=true;
    }
    s[k_.npcs]=cached_npcs_array_;
  }
  bool rocks_match=cached_rocks_valid_ && cached_rocks_.size()==world_.rocks.size();
  if(rocks_match){
    for(size_t i=0;i<world_.rocks.size();++i){
      const auto& a=cached_rocks_[i];const auto& b=world_.rocks[i];
      if(a.pos.x!=b.pos.x||a.pos.y!=b.pos.y||a.flipped!=b.flipped||a.replaced!=b.replaced||a.looted!=b.looted||a.hide!=b.hide){rocks_match=false;break;}
    }
  }
  if(!rocks_match){
    Array rocks;rocks.resize(int(world_.rocks.size()));
    for(size_t i=0;i<world_.rocks.size();++i){const auto& r=world_.rocks[i];Dictionary d;d[k_.pos]=vec(r.pos);d[k_.flipped]=r.flipped;d[k_.replaced]=r.replaced;d[k_.looted]=r.looted;d[k_.icon]=item_icon(r.hide);rocks[int(i)]=d;}
    cached_rocks_=world_.rocks;cached_rocks_array_=rocks;cached_rocks_valid_=true;
  }
  s[k_.rocks]=cached_rocks_array_;
  bool bubbles_match=cached_bubbles_valid_ && cached_bubbles_.size()==world_.bubbles.size();
  if(bubbles_match){
    for(size_t i=0;i<world_.bubbles.size();++i){
      const auto& a=cached_bubbles_[i];const auto& b=world_.bubbles[i];
      if(a.pos.x!=b.pos.x||a.pos.y!=b.pos.y||a.dug!=b.dug){bubbles_match=false;break;}
    }
  }
  if(!bubbles_match){
    Array bubbles;bubbles.resize(int(world_.bubbles.size()));
    for(size_t i=0;i<world_.bubbles.size();++i){const auto& b=world_.bubbles[i];Dictionary d;d[k_.pos]=vec(b.pos);d[k_.dug]=b.dug;bubbles[int(i)]=d;}
    cached_bubbles_=world_.bubbles;cached_bubbles_array_=bubbles;cached_bubbles_valid_=true;
  }
  s[k_.bubbles]=cached_bubbles_array_;
  bool drift_match=cached_drift_valid_ && cached_drift_.size()==world_.drift.size();
  if(drift_match){
    for(size_t i=0;i<world_.drift.size();++i){
      const auto& a=cached_drift_[i];const auto& b=world_.drift[i];
      if(a.pos.x!=b.pos.x||a.pos.y!=b.pos.y||a.taken!=b.taken||a.item!=b.item){drift_match=false;break;}
    }
  }
  if(!drift_match){
    Array drift;drift.resize(int(world_.drift.size()));
    for(size_t i=0;i<world_.drift.size();++i){const auto& b=world_.drift[i];Dictionary d;d[k_.pos]=vec(b.pos);d[k_.taken]=b.taken;d[k_.icon]=item_icon(b.item);drift[int(i)]=d;}
    cached_drift_=world_.drift;cached_drift_array_=drift;cached_drift_valid_=true;
  }
  s[k_.drift]=cached_drift_array_;
  if(!inv_slots_same || !cached_planting_valid_ || cached_planting_hotbar_!=world_.hotbarSel || cached_planting_season_!=season){
    cached_planting_outdoor_=world_.FarmPlantingCrop(false);
    cached_planting_gh_=world_.FarmPlantingCrop(true);
    cached_planting_hotbar_=world_.hotbarSel;
    cached_planting_season_=season;
    cached_planting_valid_=true;
  }
  const auto planting=cached_planting_outdoor_;
  const auto hand=world_.HotbarItem();
  const bool fast_grow=world_.HasProf(tide::SkillId::Farming,true,2);
  const bool farm_match=cached_farm_valid_ && cached_farm_layout_==world_.layoutId &&
      cached_farm_planting_==planting && cached_farm_season_==season &&
      cached_farm_hand_==hand && cached_farm_fast_grow_==fast_grow &&
      farm_tiles_equal(cached_farm_tiles_,world_.farm);
  if(!farm_match){
    Array farm;farm.resize(int(world_.farm.size()));
    const String plant_name=crop_name_str(planting);
    const bool plant_allowed=planting!=tide::CropId::None&&tide::CropGrowsIn(planting,season);
    for(int i=0;i<int(world_.farm.size());++i){
      farm[i]=build_farm_row(i,tide::FarmCellPos(i%tide::kFarmCols,i/tide::kFarmCols,world_.layoutId),world_.farm[size_t(i)],plant_name,plant_allowed);
    }
    cached_farm_layout_=world_.layoutId;
    cached_farm_tiles_=world_.farm;cached_farm_planting_=planting;
    cached_farm_season_=season;cached_farm_hand_=hand;cached_farm_fast_grow_=fast_grow;
    cached_farm_array_=farm;cached_farm_valid_=true;
    if(cached_farm_focus_scene_==Scene::Overworld)cached_farm_focus_valid_=false;
  }
  const auto greenhouse_planting=cached_planting_gh_;
  const bool gh_match=cached_gh_farm_valid_ && cached_gh_farm_planting_==greenhouse_planting &&
      cached_gh_farm_hand_==hand && cached_gh_farm_fast_grow_==fast_grow &&
      farm_tiles_equal(cached_gh_farm_tiles_,world_.ghFarm);
  if(!gh_match){
    Array greenhouse_farm;greenhouse_farm.resize(int(world_.ghFarm.size()));
    const String gh_plant_name=crop_name_str(greenhouse_planting);
    const bool gh_plant_allowed=greenhouse_planting!=tide::CropId::None;
    for(int i=0;i<int(world_.ghFarm.size());++i){
      greenhouse_farm[i]=build_farm_row(i,tide::GhCellPos(i%tide::kGhCols,i/tide::kGhCols),world_.ghFarm[size_t(i)],gh_plant_name,gh_plant_allowed);
    }
    cached_gh_farm_tiles_=world_.ghFarm;cached_gh_farm_planting_=greenhouse_planting;
    cached_gh_farm_hand_=hand;cached_gh_farm_fast_grow_=fast_grow;
    cached_gh_farm_array_=greenhouse_farm;cached_gh_farm_valid_=true;
    if(cached_farm_focus_scene_==Scene::Greenhouse)cached_farm_focus_valid_=false;
  }
  bool has_farm_focus=false;
  if(world_.scene==Scene::Overworld&&q.kind==InteractKind::Farm&&q.index>=0&&q.index<cached_farm_array_.size()){
    if(!cached_farm_focus_valid_||cached_farm_focus_scene_!=Scene::Overworld||cached_farm_focus_index_!=q.index){
      cached_farm_focus_dict_=Dictionary(cached_farm_array_[q.index]).duplicate();
      cached_farm_focus_dict_[k_.domain]=k_.v_outdoor;
      cached_farm_focus_scene_=Scene::Overworld;cached_farm_focus_index_=q.index;cached_farm_focus_valid_=true;
    }
    has_farm_focus=true;
  }else if(world_.scene==Scene::Greenhouse&&q.kind==InteractKind::Farm&&q.index>=0&&q.index<cached_gh_farm_array_.size()){
    if(!cached_farm_focus_valid_||cached_farm_focus_scene_!=Scene::Greenhouse||cached_farm_focus_index_!=q.index){
      cached_farm_focus_dict_=Dictionary(cached_gh_farm_array_[q.index]).duplicate();
      cached_farm_focus_dict_[k_.domain]=k_.v_greenhouse;
      cached_farm_focus_scene_=Scene::Greenhouse;cached_farm_focus_index_=q.index;cached_farm_focus_valid_=true;
    }
    has_farm_focus=true;
  }
  s[k_.farm]=cached_farm_array_;s[k_.greenhouse_farm]=cached_gh_farm_array_;s[k_.farm_focus]=has_farm_focus?cached_farm_focus_dict_:cached_empty_dict_;s[k_.scarecrow]=world_.scarecrowOnFarm||tide::HasFlag(world_.flags,tide::Flag::HasScarecrow);
  const uint8_t kit_mask=cached_inv_kit_mask_;
  const bool machines_overworld=world_.scene==Scene::Overworld;
  bool machines_match=cached_machines_valid_ && cached_machines_layout_==world_.layoutId &&
      cached_machines_overworld_==machines_overworld &&
      cached_machines_day_==abs_day && cached_machines_kit_mask_==kit_mask &&
      cached_machines_.size()==world_.machines.size();
  if(machines_match){
    for(size_t i=0;i<world_.machines.size();++i){
      const auto& a=cached_machines_[i];const auto& b=world_.machines[i];
      if(a.kind!=b.kind||a.pos.x!=b.pos.x||a.pos.y!=b.pos.y||a.output!=b.output||a.readyDay!=b.readyDay){machines_match=false;break;}
    }
  }
  if(!machines_match){
    Array machines,sites;
    for(int i=0;i<int(world_.machines.size());++i){
      const auto& machine=world_.machines[i];const int kind=int(machine.kind);if(kind<0||kind>=7)continue;
      Dictionary row;row[k_.index]=i;row[k_.kind]=kind;row[k_.name]=item_name_str(kMachineKits[kind]);row[k_.pos]=vec(machine.pos);
      row[k_.output]=int(machine.output);row[k_.output_name]=item_name_str(machine.output);row[k_.output_icon]=item_icon(machine.output);
      row[k_.ready]=machine.output!=ItemId::None&&machine.readyDay>=0&&machine.readyDay<=abs_day;
      row[k_.days_left]=std::max(0,machine.readyDay-abs_day);machines.append(row);
    }
    for(int kind=0;kind<6;++kind){
      const auto site=world_.PlayPlace(kMachineKinds[kind]);Dictionary row;
      row[k_.kind]=kind;row[k_.pos]=vec(site.pos);row[k_.name]=item_name_str(kMachineKits[kind]);
      const bool have=(kit_mask&(1u<<kind))!=0;
      row[k_.have_kit]=have;row[k_.placing]=have;row[k_.plan]=!have;
      bool occupied=false;for(const auto& machine:world_.machines)
        if(int(machine.kind)==kind&&tide::Dist(machine.pos,site.pos)<tide::kTile)occupied=true;
      row[k_.occupied]=occupied;sites.append(row);
    }
    cached_machines_layout_=world_.layoutId;cached_machines_overworld_=machines_overworld;cached_machines_day_=abs_day;cached_machines_kit_mask_=kit_mask;
    cached_machines_=world_.machines;cached_machines_array_=machines;cached_machine_sites_array_=sites;
    cached_machines_valid_=true;
  }
  Dictionary machine_focus=cached_empty_dict_;
  if(world_.scene==Scene::Overworld){
    int focused_mk=-1;
    for(int kind=0;kind<7;++kind){
      if(q.kind==kMachineKinds[kind]){focused_mk=kind;break;}
    }
    if(focused_mk>=0){
      if(q.index>=0){
        for(int64_t i=0;i<cached_machines_array_.size();++i){
          const Dictionary row=cached_machines_array_[i];
          if(int(row.get(k_.kind,-1))==focused_mk&&int(row.get(k_.index,-1))==q.index){machine_focus=row;break;}
        }
      }else if(q.index==-1 && focused_mk<6 && focused_mk<cached_machine_sites_array_.size()){
        machine_focus=cached_machine_sites_array_[focused_mk];
      }
    }
  }
  s[k_.machines]=cached_machines_array_;s[k_.machine_sites]=cached_machine_sites_array_;s[k_.machine_focus]=machine_focus;
  if(world_.scene==Scene::Mine||world_.scene==Scene::Skull){
    Dictionary mine;
    mine[k_.floor]=world_.mineFloor;mine[k_.max_floor]=world_.scene==Scene::Skull?tide::kMineDeepMax:tide::kMineTownFloors;
    if(world_.scene==Scene::Mine){mine[k_.elevator]=world_.mineElevator;mine[k_.lift]=vec(world_.PlayPlace(InteractKind::Elevator).pos);}
    else mine[k_.elevator_available]=false;
    mine[k_.light_radius]=world_.MineLightRadius();mine[k_.attack_cooldown]=world_.mineAttackCooldown;
    mine[k_.weapon_name]=item_name_str(world_.weaponEq);mine[k_.weapon_icon]=item_icon(world_.weaponEq);
    mine[k_.door]=vec(tide::InteriorDoor().pos);mine[k_.ladder]=vec(tide::InteriorLadder().pos);
    bool mine_rocks_match=cached_mine_rocks_valid_ && cached_mine_rocks_scene_==world_.scene &&
        cached_mine_rocks_floor_==world_.mineFloor && cached_mine_rocks_.size()==world_.mineRocks.size();
    if(mine_rocks_match){
      for(size_t i=0;i<world_.mineRocks.size();++i){
        const auto& a=cached_mine_rocks_[i];const auto& b=world_.mineRocks[i];
        if(a.pos.x!=b.pos.x||a.pos.y!=b.pos.y||a.broken!=b.broken||a.drop!=b.drop){mine_rocks_match=false;break;}
      }
    }
    if(!mine_rocks_match){
      Array rocks;rocks.resize(int(world_.mineRocks.size()));
      for(int i=0;i<int(world_.mineRocks.size());++i){const auto& rock=world_.mineRocks[i];Dictionary row;
        row[k_.index]=i;row[k_.pos]=vec(rock.pos);row[k_.broken]=rock.broken;row[k_.drop]=int(rock.drop);
        row[k_.name]=item_name_str(rock.drop);row[k_.icon]=item_icon(rock.drop);row[k_.sprite]=mine_prop_for(rock.drop);rocks[i]=row;}
      cached_mine_rocks_scene_=world_.scene;cached_mine_rocks_floor_=world_.mineFloor;cached_mine_rocks_=world_.mineRocks;
      cached_mine_rocks_array_=rocks;cached_mine_rocks_valid_=true;
    }
    const bool same_mob_floor=cached_mine_mobs_valid_ && cached_mine_mobs_scene_==world_.scene &&
        cached_mine_mobs_floor_==world_.mineFloor && cached_mine_mobs_.size()==world_.mineMobs.size() &&
        cached_mine_mobs_array_.size()==int64_t(world_.mineMobs.size());
    auto mob_same=[](const tide::MineMob& a,const tide::MineMob& b){
      return a.pos.x==b.pos.x&&a.pos.y==b.pos.y&&a.hp==b.hp&&a.dead==b.dead&&a.kind==b.kind&&
             a.maxHp==b.maxHp&&a.fled==b.fled&&a.fleeing==b.fleeing&&a.windup==b.windup&&
             a.attackTarget.x==b.attackTarget.x&&a.attackTarget.y==b.attackTarget.y&&a.phase==b.phase;
    };
    bool mine_mobs_match=same_mob_floor;
    if(mine_mobs_match){
      for(size_t i=0;i<world_.mineMobs.size();++i){
        if(!mob_same(cached_mine_mobs_[i],world_.mineMobs[i])){mine_mobs_match=false;break;}
      }
    }
    if(!mine_mobs_match){
      Array mobs;mobs.resize(int(world_.mineMobs.size()));
      for(size_t i=0;i<world_.mineMobs.size();++i){
        if(same_mob_floor && mob_same(cached_mine_mobs_[i],world_.mineMobs[i])){
          mobs[int(i)]=cached_mine_mobs_array_[int(i)];
          continue;
        }
        const auto& mob=world_.mineMobs[i];Dictionary row;
        row[k_.index]=int(i);row[k_.pos]=vec(mob.pos);row[k_.hp]=mob.hp;row[k_.dead]=mob.dead;row[k_.kind]=int(mob.kind);
        row[k_.name]=mob_name_str(mob.kind);row[k_.max_hp]=mob.maxHp>0?mob.maxHp:mob.hp;
        row[k_.fled]=mob.fled;row[k_.fleeing]=mob.fleeing;row[k_.windup]=mob.windup;
        row[k_.attack_target]=vec(mob.attackTarget);row[k_.phase]=mob.phase;mobs[int(i)]=row;
      }
      cached_mine_mobs_scene_=world_.scene;cached_mine_mobs_floor_=world_.mineFloor;cached_mine_mobs_=world_.mineMobs;
      cached_mine_mobs_array_=mobs;cached_mine_mobs_valid_=true;
    }
    mine[k_.rocks]=cached_mine_rocks_array_;mine[k_.mobs]=cached_mine_mobs_array_;
    s[k_.mine]=mine;
  } else {
    s[k_.mine]=cached_empty_dict_;
  }
  s[k_.mine_story_seen]=int64_t(world_.mineStorySeen);
  s[k_.cart_today]=tide::IsTravelCartDay(world_.clock.day);
  int64_t shipped = 0;
  int slots_used = 0;
  for (const auto& slot : world_.bin) {
    if (slot.count <= 0) continue;
    shipped += slot.count;
    ++slots_used;
  }
  s[k_.shipping_count] = int(std::min<int64_t>(shipped, std::numeric_limits<int>::max()));
  s[k_.shipping_used] = slots_used;
  s[k_.shipping_capacity] = tide::kBinSlots;
  bool plots_match=cached_plots_valid_ && cached_plots_.size()==world_.plots.size();
  if(plots_match){
    for(size_t i=0;i<world_.plots.size();++i){
      const auto& a=cached_plots_[i];const auto& b=world_.plots[i];
      if(a.pos.x!=b.pos.x||a.pos.y!=b.pos.y||a.occupied!=b.occupied||a.growth!=b.growth||a.crop!=b.crop||a.kind!=b.kind){plots_match=false;break;}
    }
  }
  if(!plots_match){
    Array plots;plots.resize(int(world_.plots.size()));
    for(size_t i=0;i<world_.plots.size();++i){const auto& p=world_.plots[i];Dictionary d;d[k_.pos]=vec(p.pos);d[k_.occupied]=p.occupied;d[k_.growth]=p.growth;d[k_.icon]=item_icon(p.crop);d[k_.kind]=int(p.kind);plots[int(i)]=d;}
    cached_plots_=world_.plots;cached_plots_array_=plots;cached_plots_valid_=true;
  }
  s[k_.plots]=cached_plots_array_;
  bool trees_match=cached_trees_valid_ && cached_trees_day_==abs_day && cached_trees_season_==season && cached_trees_.size()==world_.fruitTrees.size();
  if(trees_match){
    for(size_t i=0;i<world_.fruitTrees.size();++i){
      const auto& a=cached_trees_[i];const auto& b=world_.fruitTrees[i];
      if(a.pos.x!=b.pos.x||a.pos.y!=b.pos.y||a.stage!=b.stage||a.tapped!=b.tapped||a.harvested!=b.harvested||a.blocked!=b.blocked||a.sapKind!=b.sapKind||a.sapReadyAbsDay!=b.sapReadyAbsDay){trees_match=false;break;}
    }
  }
  if(!trees_match){
    Array fruit_trees;fruit_trees.resize(int(world_.fruitTrees.size()));
    for(size_t i=0;i<world_.fruitTrees.size();++i){const auto& tree=world_.fruitTrees[i];Dictionary d;
      d[k_.index]=int(i);d[k_.pos]=vec(tree.pos);d[k_.stage]=tree.stage;d[k_.tapped]=tree.tapped;d[k_.harvested]=tree.harvested;d[k_.blocked]=tree.blocked;
      d[k_.sap_kind]=int(tree.sapKind);d[k_.sap_ready_abs_day]=tree.sapReadyAbsDay;
      const ItemId sap=tree.sapKind==ItemId::None||tree.sapKind==ItemId::Sap ? tide::SapOfTree(int(i%3)) : tree.sapKind;
      d["sap_name"]=item_name_str(sap);
      d[k_.sap_ready]=tree.stage>=3&&tree.tapped&&tree.sapReadyAbsDay>=0&&abs_day>=tree.sapReadyAbsDay;
      d[k_.fruit_ready]=tree.stage>=3&&!tree.harvested&&tide::FruitTreeSeason(int(i))==season;
      fruit_trees[int(i)]=d;
    }
    cached_trees_=world_.fruitTrees;cached_trees_day_=abs_day;cached_trees_season_=season;cached_trees_array_=fruit_trees;cached_trees_valid_=true;
  }
  s[k_.fruit_trees]=cached_trees_array_;
  if (world_.IsFestivalToday()) {
    s["festival_name"] = str(tide::FestivalName(world_.clock.day));
    s["festival_open"] = world_.clock.minute >= 16 * 60;
    s["festival_claimed"] = world_.festLootDay == abs_day;
    s["festival_missing_slots"] = world_.MissingFestivalSlots();
  }
  if(!cached_places_valid_ || cached_places_layout_!=world_.layoutId || cached_places_scene_!=world_.scene){
    Array places;auto place=[&](const char* key,tide::Place p){
      const std::string geometry_key=std::string(key)=="boat_dock"?"dock":key;
      if(const auto* landmark=tide::FindLandmark(world_.layoutId,geometry_key)){
        p.pos=landmark->pos;p.radius=landmark->radius;
      }
      Dictionary d;d[k_.key]=key;d[k_.name]=str(p.name);d[k_.pos]=vec(p.pos);d[k_.radius]=p.radius;places.append(d);
    };
    place("museum",tide::MuseumRect());place("museum_artifact",tide::InteriorMuseum());place("museum_mineral",tide::InteriorMuseumMineral());place("smith",tide::SmithRect());place("anvil",tide::InteriorAnvil());place("mine",tide::MineEntrance());place("home",tide::HomeRect());place("shop",tide::ShopRect());place("saloon",tide::SaloonRect());place("coop",tide::CoopRect());place("barn",tide::BarnRect());place("dock",tide::BoatDock());place("shipping",tide::ShippingBinPlace());place("board",tide::QuestBoardPlace());place("bed",tide::InteriorBed());place("stove",tide::InteriorStove());place("chest",tide::InteriorChest());place("craft",tide::InteriorCraft());place("cart",tide::TravelCartPlace());place("scarecrow",tide::ScarecrowPlace());
    place("boat_dock",tide::BoatDock());place("boatyard",tide::BoatyardRect());place("carpenter",tide::CarpenterRect());place("dike_sit",tide::DikeSit());place("shell_bed",tide::ShellBed());
    place("hall",tide::HallRect(world_.layoutId));place("greenhouse",tide::GreenhouseRect(world_.layoutId));
    place("hall_board",tide::InteriorBundle());place("interior_door",tide::InteriorDoor());
    if(world_.scene==Scene::Overworld){place("joja",world_.PlayPlace(InteractKind::JojaDoor));place("bus",world_.PlayPlace(InteractKind::SkullDoor));
      place("minecart",world_.PlayPlace(InteractKind::Minecart));place("quarry",world_.PlayPlace(InteractKind::QuarryRock));place("pond",tide::FishPondPlace(world_.layoutId));}
    if (world_.scene == Scene::Overworld) {
      place("festival", tide::FestivalStallPlace(world_.layoutId));
      place("movie", world_.PlayPlace(InteractKind::MovieDoor));
    }
    if (world_.scene == Scene::Movie) place("movie_seat", world_.PlayPlace(InteractKind::MovieSeat));
    if(world_.scene==Scene::Carpenter){
      place("carpenter_desk",tide::InteriorDesk());
      place("wood_pile",tide::InteriorWoodPile());
    }
    if(world_.scene==Scene::Desert)place("desert_qi_board",world_.PlayPlace(InteractKind::QiBoard));
    cached_places_=places;cached_places_layout_=world_.layoutId;cached_places_scene_=world_.scene;cached_places_valid_=true;
  }
  s[k_.places]=cached_places_;
  if(!cached_layout_valid_ || cached_layout_id_!=world_.layoutId){
    const auto& geometry=tide::Geometry(world_.layoutId);
    auto rect=[](const tide::GeometryRect& r){return Rect2(r.left,r.top,r.right-r.left,r.bottom-r.top);};
    auto polygon=[](const std::vector<tide::Vec2>& points){Array out;out.resize(int(points.size()));for(size_t i=0;i<points.size();++i)out[int(i)]=vec(points[i]);return out;};
    Dictionary layout;layout[k_.layout_id]=int(geometry.layoutId);layout[k_.bounds]=rect(geometry.bounds);
    layout[k_.world_size]=Vector2(geometry.bounds.right-geometry.bounds.left,geometry.bounds.bottom-geometry.bounds.top);
    layout[k_.cell_size]=geometry.cellSize;layout[k_.deep_top]=geometry.deepTop;layout[k_.flats_top]=geometry.flatsTop;
    layout[k_.beach_top]=geometry.beachTop;layout[k_.dike_top]=geometry.dikeTop;layout[k_.village_top]=geometry.villageTop;
    layout[k_.farm_origin]=vec(geometry.farmOrigin);layout[k_.player_spawn]=vec(geometry.playerSpawn);
    layout[k_.dock_land]=vec(geometry.dockLand);layout[k_.dock_water]=vec(geometry.dockWater);
    Array initial_trees;for(const auto& position:geometry.initialTrees)initial_trees.append(vec(position));layout[k_.initial_trees]=initial_trees;
    Array landmarks,exclusions;
    for(const auto& v:geometry.landmarks){Dictionary d;d[k_.id]=str(v.id);d[k_.scene]=int(v.scene);d[k_.pos]=vec(v.pos);d[k_.radius]=v.radius;d[k_.exit_normal]=vec(v.exitNormal);landmarks.append(d);
      if(v.scene==Scene::Overworld&&v.radius>0)exclusions.append(Rect2(v.pos.x-v.radius,v.pos.y-v.radius,2*v.radius,2*v.radius));}
    layout[k_.landmarks]=landmarks;
    Array roads;for(const auto& v:geometry.roads){Dictionary d;d[k_.id]=str(v.id);d[k_.points]=polygon(v.points);d[k_.width]=v.width;roads.append(d);}layout[k_.roads]=roads;
    Array waters;for(const auto& v:geometry.waterBodies){Dictionary d;d[k_.id]=str(v.id);d[k_.kind]=int(v.kind);d[k_.polygon]=polygon(v.polygon);waters.append(d);}layout[k_.water_bodies]=waters;
    Array surfaces;for(const auto& v:geometry.walkSurfaces){Dictionary d;d[k_.id]=str(v.id);d[k_.polygon]=polygon(v.polygon);d[k_.closes_in_typhoon]=v.closesInTyphoon;surfaces.append(d);}layout[k_.walk_surfaces]=surfaces;
    Array bases;for(const auto& v:geometry.buildingBases){Dictionary d;d[k_.id]=str(v.id);d[k_.pos]=vec(v.pos);d[k_.left]=v.left;d[k_.right]=v.right;d[k_.top]=v.top;d[k_.bottom]=v.bottom;bases.append(d);exclusions.append(Rect2(v.pos.x+v.left,v.pos.y+v.top,v.right-v.left,v.bottom-v.top));}layout[k_.building_bases]=bases;layout[k_.decor_exclusions]=exclusions;
    Array anchors;for(const auto& v:geometry.npcAnchors){Dictionary d;d[k_.id]=str(v.id);d[k_.npc]=int(v.npc);d[k_.pos]=vec(v.pos);d[k_.radius]=v.radius;anchors.append(d);}layout[k_.npc_anchors]=anchors;
    Array fishing,standing;for(size_t i=0;i<geometry.fishingSites.size();++i){const auto& v=geometry.fishingSites[i];Dictionary d;d[k_.id]=str(v.id);d[k_.scene]=int(v.scene);d[k_.kind]=int(v.kind);d[k_.standing]=vec(v.standing);d[k_.cast]=vec(v.cast);d[k_.radius]=v.radius;d[k_.water_body_id]=str(v.waterBodyId);fishing.append(d);if(v.scene==Scene::Overworld){Dictionary p;p[k_.id]=int(i);p[k_.name]=str(v.id);p[k_.pos]=vec(v.standing);p[k_.radius]=v.radius;p[k_.water]=int(v.kind);standing.append(p);}}layout[k_.fish_sites]=fishing;layout[k_.fish_standing_points]=standing;
    Array regions;for(const auto& v:geometry.resourceRegions){Dictionary d;d[k_.id]=str(v.id);d[k_.bounds]=rect(v.bounds);regions.append(d);}layout[k_.resource_regions]=regions;
    cached_layout_dict_=layout;cached_layout_id_=world_.layoutId;cached_layout_valid_=true;
  }
  s[k_.layout_geometry]=cached_layout_dict_;
  return s;
}
Dictionary TideGameBridge::museum_data(int64_t selected_item_id) {
  using C=tide::MuseumDonationCode;
  if(fishing_busy())return museum_error("busy","先完成或取消这一杆。");
  if(museum_cabinet_<0)return museum_error("not_open","请先打开标本柜。");
  if(!museum_context_valid()){museum_close();return museum_error("wrong_context","请走近当前标本柜。");}
  if(selected_item_id!=museum_selected_item_){museum_selected_item_=selected_item_id;museum_fingerprint_valid_=false;}
  if(!museum_refresh_revision())return museum_error("revision_exhausted","标本柜暂时不可用，请稍后重新进入。");
  Dictionary data;data[k_.ok]=true;data[k_.code]="ok";data[k_.message]="";
  data[k_.cabinet]=museum_cabinet_;data[k_.cabinet_name]=str(museum_cabinet_==0?"文物柜":"矿物柜");
  data[k_.revision]=museum_revision_;data[k_.artifact_count]=world_.MuseumArtifactCount();data[k_.artifact_total]=tide::kArtifactN;
  data[k_.mineral_count]=world_.MuseumMineralCount();data[k_.mineral_total]=tide::kMineralN;data[k_.total_count]=world_.museumN;
  Array entries;
  std::array<int64_t, size_t(ItemId::COUNT)> owned{};
  for(const auto& slot:world_.inv){
    const int raw=int(slot.id);
    if(slot.count>0 && raw>=0 && raw<int(ItemId::COUNT))owned[size_t(raw)]+=slot.count;
  }
  std::array<uint8_t, size_t(ItemId::COUNT)> donated{};
  const int museum_limit=std::clamp(world_.museumN,0,int(world_.museum.size()));
  for(int i=0;i<museum_limit;++i){
    const int raw=int(world_.museum[size_t(i)]);
    if(raw>=0 && raw<int(ItemId::COUNT))donated[size_t(raw)]=1;
  }
  const int first=int(museum_cabinet_==0?ItemId::ArtFirst:ItemId::MinFirst);
  const int count=museum_cabinet_==0?tide::kArtifactN:tide::kMineralN;
  auto add_entry=[&](ItemId item,const char* category){
    const auto& info=tide::GetItem(item);Dictionary row;row[k_.item_id]=int(item);row[k_.category]=str(category);
    row[k_.name]=item_name_str(item);row[k_.description]=str(info.desc);row[k_.icon]=item_icon(item);
    const int raw=int(item);
    row[k_.owned_count]=(raw>=0&&raw<int(ItemId::COUNT))?int(std::min<int64_t>(owned[size_t(raw)],std::numeric_limits<int>::max())):0;
    row[k_.donated]=(raw>=0&&raw<int(ItemId::COUNT))?(donated[size_t(raw)]!=0):false;
    entries.append(row);
  };
  for(int i=0;i<count;++i)add_entry(static_cast<ItemId>(first+i),museum_cabinet_==0?"artifact":"mineral");
  if(museum_cabinet_==0){add_entry(ItemId::Starfish,"legacy_specimen");add_entry(ItemId::RareSpecimen,"legacy_specimen");}
  data[k_.entries]=entries;
  const int thresholds[]={5,10,20,40,80};const ItemId rewards[]={ItemId::SeedGreens,ItemId::Fertilizer,ItemId::SeedAncient,ItemId::SprinklerFine,ItemId::GoldenClockKit};const int rewardCounts[]={8,2,1,1,1};
  Array milestones;for(int i=0;i<5;++i){Dictionary m;m[k_.threshold]=thresholds[i];m[k_.reached]=world_.museumN>=thresholds[i];m[k_.reward_item_id]=int(rewards[i]);m[k_.reward_name]=item_name_str(rewards[i]);m[k_.reward_count]=rewardCounts[i];milestones.append(m);}data[k_.milestones]=milestones;
  Dictionary selected;
  if(selected_item_id!=-1){
    selected[k_.item_id]=selected_item_id;
    if(selected_item_id<=int(ItemId::None) || selected_item_id>=int(ItemId::COUNT)){
      selected[k_.code]="invalid_item";selected[k_.can_donate]=false;selected[k_.reason_message]=str("这件不是可捐赠的标本。");
      selected[k_.consume_slot]=-1;selected[k_.consume_count_before]=0;selected[k_.consume_quality]=0;selected[k_.consume_quality_name]="";selected[k_.consume_day]=0;
      selected[k_.reward_item_id]=int(ItemId::None);selected[k_.reward_name]="";selected[k_.reward_count]=0;
    }else{
      const auto p=world_.PreviewMuseumDonation(museum_cabinet_,static_cast<ItemId>(selected_item_id));
      selected[k_.code]=str(tide::MuseumDonationCodeName(p.code));selected[k_.can_donate]=p.code==C::Ready;
      selected[k_.reason_message]=p.code==C::Ready?String(""):str(museum_message(p.code));
      selected[k_.consume_slot]=p.consumeSlot;selected[k_.consume_count_before]=p.consumeCountBefore;
      selected[k_.consume_quality]=int(p.consumeQuality);selected[k_.consume_quality_name]=p.consumeSlot<0?String(""):quality_name_str(p.consumeQuality);selected[k_.consume_day]=p.consumeDay;
      selected[k_.reward_item_id]=int(p.rewardItem);selected[k_.reward_name]=p.rewardItem==ItemId::None?String(""):item_name_str(p.rewardItem);selected[k_.reward_count]=p.rewardCount;
    }
  }
  data[k_.selected]=selected;return data;
}
Dictionary TideGameBridge::museum_donate(int64_t item_id,int64_t revision) {
  using C=tide::MuseumDonationCode;
  auto reject=[&](const char* code,const char* message,bool refresh){
    Dictionary d=museum_error(code,message);d[k_.kind]="museum_result";
    d[k_.data]=refresh?museum_data(museum_selected_item_):museum_error(code,message);d[k_.new_books]=Array();d[k_.note_observations]=Array();d[k_.new_notes]=Array();return d;
  };
  if(fishing_busy())return reject("busy","先完成或取消这一杆。",false);
  if(museum_cabinet_<0)return reject("not_open","请先打开标本柜。",false);
  if(!museum_context_valid()){museum_close();return reject("wrong_context","请走近当前标本柜。",false);}
  if(revision<=0 || revision!=museum_revision_ || item_id!=museum_selected_item_ || !museum_fingerprint_matches())
    return reject("stale","标本柜内容或选择已变化，请重新查看。",true);
  if(item_id<=int(ItemId::None) || item_id>=int(ItemId::COUNT))
    return reject("invalid_item","这件不是可捐赠的标本。",true);
  const auto books_before=world_.lostBooks;
  const auto outcome=world_.DonateMuseum(museum_cabinet_,static_cast<ItemId>(item_id));
  Dictionary d;d[k_.kind]="museum_result";d[k_.ok]=outcome.code==C::Donated;d[k_.code]=str(tide::MuseumDonationCodeName(outcome.code));d[k_.message]=str(outcome.message);
  d[k_.item_id]=item_id;d[k_.consumed_count]=outcome.consumedCount;d[k_.xp_delta]=outcome.xpDelta;
  d[k_.consume_slot]=outcome.preview.consumeSlot;d[k_.consume_count_before]=outcome.preview.consumeCountBefore;
  d[k_.consume_quality]=int(outcome.preview.consumeQuality);d[k_.consume_quality_name]=outcome.preview.consumeSlot<0?String(""):quality_name_str(outcome.preview.consumeQuality);
  d[k_.consume_day]=outcome.preview.consumeDay;
  d[k_.total_after]=outcome.totalAfter;d[k_.artifact_count_after]=outcome.artifactsAfter;d[k_.mineral_count_after]=outcome.mineralsAfter;
  d[k_.reward_item_id]=int(outcome.preview.rewardItem);d[k_.reward_count]=outcome.preview.rewardCount;
  Array new_books;
  if(outcome.code==C::Donated)for(size_t i=0;i<world_.lostBooks.size();++i){
    if(!books_before[i]&&world_.lostBooks[i]){Dictionary page;page[k_.book_id]=int(i);page[k_.content_key]=String("lost_book:")+String::num_int64(i);page[k_.title]=str(tide::LostBookReadingTitle(int(i)));new_books.append(page);}
  }
  d[k_.new_books]=new_books;d[k_.note_observations]=Array();d[k_.new_notes]=Array();d[k_.data]=museum_data(item_id);return d;
}
Dictionary TideGameBridge::museum_inspect_explicit(int64_t item_id,int64_t revision,int64_t event_seq) {
  Dictionary d;d[k_.ok]=false;d[k_.code]="wrong_context";d[k_.note_observations]=Array();d[k_.new_notes]=Array();
  if(!museum_context_valid()||revision<=0||revision!=museum_revision_||item_id!=museum_selected_item_||!museum_fingerprint_matches())return d;
  if(event_seq<=0||event_seq<=museum_event_seq_){d[k_.code]="replayed";return d;}
  museum_event_seq_=event_seq;
  if(item_id<=int(ItemId::None)||item_id>=int(ItemId::COUNT))return d;
  const auto item=static_cast<ItemId>(item_id);
  const bool category=museum_cabinet_==0?(tide::IsArtifact(item)||item==ItemId::Starfish||item==ItemId::RareSpecimen):tide::IsMineral(item);
  if(!category)return d;
  d[k_.ok]=true;d[k_.code]="no_observation";
  const int museum_limit=std::clamp(world_.museumN,0,int(world_.museum.size()));
  const bool donated=std::find(world_.museum.begin(),world_.museum.begin()+museum_limit,item)!=world_.museum.begin()+museum_limit;
  if(donated&&world_.secretNotes[22]){Dictionary observation;observation[k_.note_id]=22;observation[k_.content_key]="secret_note:22";observation[k_.title]=str(tide::SecretNoteReadingTitle(22));observation[k_.text]=str(tide::SecretNoteReadingObservation(22));Array observations;observations.append(observation);d[k_.note_observations]=observations;d[k_.code]="observed";}
  return d;
}
Dictionary TideGameBridge::joja_data() {
  if(!joja_context_valid()){joja_close();return museum_error("wrong_context","请走近潮贸柜台。");}
  if(!joja_refresh_revision())return museum_error("revision_exhausted","潮贸货单暂不可用。");
  static const char* names[]={"矿车","暖棚","采石场","荒滩车","电梯","鱼塘升级"};
  const bool member=tide::HasFlag(world_.flags,tide::Flag::JojaMember);
  const bool hall_complete=world_.BundlesDone()>=tide::kBundleCount;
  Dictionary d;d[k_.ok]=true;d[k_.code]="ok";d[k_.message]="";d[k_.kind]="joja_data";d[k_.revision]=joja_revision_;d[k_.member]=member;d[k_.balance]=world_.money;d[k_.hall_donations_disabled_after_join]=true;
  const int membership_price=tide::World::JojaMembershipPrice();
  Dictionary membership;membership[k_.price]=membership_price;
  const bool room=world_.CanAddItem(ItemId::JojaCard,1,world_.AbsDay());
  membership[k_.available]=!member&&!hall_complete&&world_.money>=membership_price&&room;
  membership[k_.reason]=member?str("已经入会。"):hall_complete?str("公所已经完成，不能入会。"):world_.money<membership_price?str("钱不够办理会员。"):!room?str("背包满了，装不下会员卡。"):String("");d[k_.membership]=membership;
  int next=-1;for(int i=0;i<6;++i)if((world_.jojaBought&(1<<i))==0){next=i;break;}
  if(next<0)d[k_.next_repair]=Variant();
  else{const int price=tide::World::JojaRepairPrice(next);const bool already_done=(town_facilities(world_)&(1<<next))!=0;const int effective_price=already_done?0:price;Dictionary repair;repair[k_.id]=next;repair[k_.name]=str(names[next]);repair[k_.price]=effective_price;repair[k_.facility_available]=already_done;repair[k_.available]=member&&(already_done||world_.money>=price);String reason=!member?str("请先办理会员。"):(!already_done&&world_.money<price?str("钱不够。"):String(""));if(already_done){if(!reason.is_empty())reason+=str(" ");reason+=str("设施已通过公所修复，潮贸将免费核销。");}repair[k_.reason]=reason;d[k_.next_repair]=repair;}
  return d;
}
Dictionary TideGameBridge::joja_join(int64_t revision,int64_t event_seq) {
  Dictionary d;d[k_.kind]="joja_result";d[k_.ok]=false;d[k_.code]="wrong_context";d[k_.message]=str("请先走近潮贸柜台。");d[k_.note_observations]=Array();d[k_.new_notes]=Array();
  if(!joja_context_valid()){joja_close();return d;}
  if(event_seq<=0||event_seq<=joja_event_seq_){d[k_.code]="replayed";return d;}
  joja_event_seq_=event_seq;
  if(revision<=0||revision!=joja_revision_||!joja_fingerprint_matches()){d[k_.code]="stale";d[k_.message]=str("货单已变化，请重新查看。");d[k_.data]=joja_data();return d;}
  std::string message;const bool ok=world_.TryJoinJoja(&message);
  d[k_.ok]=ok;d[k_.code]=ok?"joined":"rejected";d[k_.message]=str(message);d[k_.data]=joja_data();return d;
}
Dictionary TideGameBridge::joja_repair(int64_t id,int64_t revision,int64_t event_seq) {
  Dictionary d;d[k_.kind]="joja_result";d[k_.ok]=false;d[k_.code]="wrong_context";d[k_.message]=str("请先走近潮贸柜台。");d[k_.note_observations]=Array();d[k_.new_notes]=Array();
  if(!joja_context_valid()){joja_close();return d;}
  if(event_seq<=0||event_seq<=joja_event_seq_){d[k_.code]="replayed";return d;}
  joja_event_seq_=event_seq;
  if(revision<=0||revision!=joja_revision_||!joja_fingerprint_matches()){d[k_.code]="stale";d[k_.message]=str("货单已变化，请重新查看。");d[k_.data]=joja_data();return d;}
  int next=-1;for(int i=0;i<6;++i)if((world_.jojaBought&(1<<i))==0){next=i;break;}
  if(id<0||id>=6||id!=next){d[k_.code]="out_of_order";d[k_.message]=str("请按货单顺序选择下一项。");return d;}
  std::string message;const bool ok=world_.TryBuyJojaRepair(int(id),&message);
  d[k_.ok]=ok;d[k_.code]=ok?"repaired":"rejected";d[k_.message]=str(message);d[k_.data]=joja_data();return d;
}
bool TideGameBridge::geode_context_error(Dictionary* err) const {
  if(fishing_busy()){if(err)*err=museum_error("busy","先完成或取消这一杆。");return true;}
  if(!geode_open_){if(err)*err=museum_error("not_open","请先查看铁砧。");return true;}
  const auto q=query(world_.player);
  if(world_.scene!=Scene::Smith || q.kind!=InteractKind::SmithAnvil || !can_walk(vec(world_.player)) || tide::Dist(world_.player,q.pos)>q.radius){
    if(err)*err=museum_error("wrong_context","请走近铁匠铺的铁砧。");
    return true;
  }
  return false;
}
Dictionary TideGameBridge::geode_data() const {
  Dictionary err;
  if(geode_context_error(&err))return err;
  const int count=world_.CountItem(ItemId::Geode);Dictionary d;d[k_.ok]=true;d[k_.code]="ok";d[k_.message]="";
  d[k_.money]=world_.money;
  d[k_.geode_count]=count;d[k_.cost_count]=1;d[k_.can_open]=count>0;
  d[k_.reason_message]=count>0?String(""):str("背包里没有潮石。");
  d[k_.description]=str("消耗1块潮石，可能获得矿物；收齐后可能得到普通矿石或石块。");
  Dictionary smith;
  const int crystal_ore=world_.CountItem(ItemId::CrystalOre);
  const int gold_ore=world_.CountItem(ItemId::GoldOre);
  const int iron_ore=world_.CountItem(ItemId::IronOre);
  const int copper_ore=world_.CountItem(ItemId::CopperOre);
  const bool can_smelt = crystal_ore>=5 || gold_ore>=5 || iron_ore>=4 || copper_ore>=3;
  String smelt_label=str("熔炼矿锭 (需3铜/4铁/5金/5晶)");
  if(crystal_ore>=5)smelt_label=str("熔炼：砗磲锭 (5砗磲晶)");
  else if(gold_ore>=5)smelt_label=str("熔炼：金锭 (5金砂)");
  else if(iron_ore>=4)smelt_label=str("熔炼：铁锭 (4铁矿)");
  else if(copper_ore>=3)smelt_label=str("熔炼：铜锭 (3铜矿)");
  smith[k_.can_smelt]=can_smelt;smith[k_.smelt_label]=smelt_label;
  smith[k_.smelt_reason]=can_smelt?String(""):(str("矿石不足（当前：铜 ")+String::num_int64(copper_ore)+str("/3 · 铁 ")+String::num_int64(iron_ore)+str("/4 · 金 ")+String::num_int64(gold_ore)+str("/5 · 晶 ")+String::num_int64(crystal_ore)+str("/5）"));
  Array tool_upgrades;
  for(int i=0;i<int(tide::ToolId::COUNT);++i){
    const auto tid=static_cast<tide::ToolId>(i);
    const int tier=world_.toolTier[size_t(i)];
    ItemId bar=ItemId::CopperBar;int bar_count=5;int pay=0;
    Dictionary entry;entry[k_.tool]=i;
    if(!tide::World::ToolUpgradeSpec(tier,&bar,&bar_count,&pay)){
      entry[k_.name]=tool_name_str(tid)+str("（已满级·砗磲）");
      entry[k_.cost]=0;entry[k_.can_upgrade]=false;entry[k_.reason]=str("已经是砗磲了。");
    }else{
      const bool has_bars=world_.CountItem(bar)>=bar_count;
      const bool has_money=world_.money>=pay;
      entry[k_.name]=tool_name_str(tid)+str(" → ")+str(tide::ToolTierName(tier+1))+str(" (")+String::num_int64(bar_count)+item_name_str(bar)+str(")");
      entry[k_.cost]=pay;entry[k_.can_upgrade]=has_bars&&has_money;
      entry[k_.reason]=!has_bars?(str("还缺：")+item_name_str(bar)):!has_money?str("钱不够。"):String("");
    }
    tool_upgrades.append(entry);
  }
  smith[k_.tool_upgrades]=tool_upgrades;
  Dictionary weapon_upgrade;
  ItemId next_weapon=ItemId::None;ItemId w_bar=ItemId::CopperBar;int w_bar_count=5;int w_pay=80;
  if(!tide::World::WeaponUpgradeSpec(world_.weaponEq,&next_weapon,&w_bar,&w_bar_count,&w_pay)){
    weapon_upgrade[k_.available]=false;
    weapon_upgrade[k_.name]=world_.weaponEq==ItemId::None?str("未装备兵器"):item_name_str(world_.weaponEq)+str("（已达锻造上限）");
    weapon_upgrade[k_.cost]=0;weapon_upgrade[k_.can_upgrade]=false;
    weapon_upgrade[k_.reason]=world_.weaponEq==ItemId::None?str("请先装备兵器。"):str("当前兵器无法在铁砧继续升级。");
  }else{
    const bool has_bars=world_.CountItem(w_bar)>=w_bar_count;
    const bool has_money=world_.money>=w_pay;
    weapon_upgrade[k_.available]=true;
    weapon_upgrade[k_.name]=item_name_str(world_.weaponEq)+str(" → ")+item_name_str(next_weapon)+str(" (")+String::num_int64(w_bar_count)+item_name_str(w_bar)+str(")");
    weapon_upgrade[k_.cost]=w_pay;weapon_upgrade[k_.can_upgrade]=has_bars&&has_money;
    weapon_upgrade[k_.reason]=!has_bars?(str("还缺：")+item_name_str(w_bar)):!has_money?str("钱不够。"):String("");
  }
  smith[k_.weapon_upgrade]=weapon_upgrade;
  d[k_.smith]=smith;
  return d;
}
Dictionary TideGameBridge::open_geode() {
  const auto notes_before=world_.secretNotes;
  Dictionary err;
  if(geode_context_error(&err)){Dictionary d=err.duplicate();d[k_.kind]="geode_result";d[k_.data]=err;return append_note_results(d,notes_before);}
  const auto outcome=world_.OpenGeode();
  Dictionary d;d[k_.kind]="geode_result";d[k_.ok]=outcome.code==tide::GeodeOpenCode::Opened;
  d[k_.code]=str(tide::GeodeOpenCodeName(outcome.code));d[k_.message]=str(outcome.message);
  d[k_.item_id]=int(outcome.item);d[k_.item_name]=outcome.item==ItemId::None?String(""):item_name_str(outcome.item);
  d[k_.icon]=outcome.item==ItemId::None?-1:item_icon(outcome.item);d[k_.data]=geode_data();return append_note_results(d,notes_before,outcome.code==tide::GeodeOpenCode::Opened?23:-1);
}
Dictionary TideGameBridge::smelt_ore() {
  Dictionary err;
  if(geode_context_error(&err)){Dictionary d;d[k_.ok]=false;d[k_.message]=err.get(k_.message,String());d[k_.data]=err;return d;}
  const bool has_ore=
      world_.CountItem(ItemId::CrystalOre)>=5 || world_.CountItem(ItemId::GoldOre)>=5 ||
      world_.CountItem(ItemId::IronOre)>=4 || world_.CountItem(ItemId::CopperOre)>=3;
  if(!has_ore){Dictionary d;d[k_.ok]=false;d[k_.message]=str("矿石不足（需3铜矿/4铁矿/5金砂/5砗磲晶）。");d[k_.data]=geode_data();return d;}
  std::string message;const bool ok=world_.TrySmelt(&message);
  Dictionary d;d[k_.ok]=ok;d[k_.message]=str(message);d[k_.data]=geode_data();return d;
}
Dictionary TideGameBridge::upgrade_tool(int64_t tool) {
  Dictionary err;
  if(geode_context_error(&err)){Dictionary d;d[k_.ok]=false;d[k_.message]=err.get(k_.message,String());d[k_.data]=err;return d;}
  if(tool<0||tool>=int64_t(tide::ToolId::COUNT)){Dictionary d;d[k_.ok]=false;d[k_.message]=str("没有这种工具。");d[k_.data]=geode_data();return d;}
  std::string message;const bool ok=world_.TryUpgradeTool(static_cast<tide::ToolId>(tool),&message);
  Dictionary d;d[k_.ok]=ok;d[k_.message]=str(message);d[k_.data]=geode_data();return d;
}
Dictionary TideGameBridge::upgrade_weapon() {
  Dictionary err;
  if(geode_context_error(&err)){Dictionary d;d[k_.ok]=false;d[k_.message]=err.get(k_.message,String());d[k_.data]=err;return d;}
  std::string message;const bool ok=world_.TryUpgradeWeapon(&message);
  Dictionary d;d[k_.ok]=ok;d[k_.message]=str(message);d[k_.data]=geode_data();return d;
}
Dictionary TideGameBridge::append_note_results(Dictionary d,const std::array<uint8_t,tide::kSecretNoteN>& before,int observation_id) const {
  Array discovered,observations;
  for(size_t i=0;i<before.size();++i)if(!before[i]&&world_.secretNotes[i]){Dictionary note;note[k_.note_id]=int(i);note[k_.content_key]=String("secret_note:")+String::num_int64(i);note[k_.title]=str(tide::SecretNoteReadingTitle(int(i)));discovered.append(note);}
  if(observation_id>=0&&observation_id<int(before.size())&&before[size_t(observation_id)]){Dictionary note;note[k_.note_id]=observation_id;note[k_.content_key]=String("secret_note:")+String::num_int64(observation_id);note[k_.title]=str(tide::SecretNoteReadingTitle(observation_id));note[k_.text]=str(tide::SecretNoteReadingObservation(observation_id));observations.append(note);}
  d[k_.note_observations]=observations;d[k_.new_notes]=discovered;return d;
}
// Only the local cast is on the ticket. A seasonal visitor leaves in
// autumn. A spouse remains available, as in World::TryInviteMovie.
bool TideGameBridge::movie_guest_allowed(tide::NpcId id) const {
  using N=tide::NpcId;
  if(id>=N::COUNT)return false;
  if(world_.movieDay==world_.AbsDay())return id==world_.movieGuest;
  if(tide::HasFlag(world_.flags,tide::Flag::Married)&&world_.spouseId==id)return true;
  if(!tide::NpcInTown(id,tide::GetSeason(world_.clock.day))||id>N::Jun)return false;
  if(world_.layoutId==tide::LayoutId::Coastal)return true;
  return id!=N::Fu&&id!=N::Teacher&&id!=N::He&&id!=N::Jun&&id!=N::Painter;
}

Dictionary TideGameBridge::movie_offer() {
  if(world_.scene!=Scene::Movie||!can_walk(vec(world_.player)))
    return result(false,"请先走近影院的座位。");
  Array guests;
  for(const auto& n:world_.npcs) {
    if(!movie_guest_allowed(n.id))continue;
    Dictionary guest;
    guest[k_.id]=int(n.id);
    guest[k_.name]=npc_name_str(n.id);
    guest[k_.role]=npc_role_str(n.id);
    guest[k_.hearts]=tide::HeartsOf(n.relation);
    guest[k_.relation]=n.relation;
    guest["known"]=n.met;
    guests.append(guest);
  }
  if(guests.is_empty())return result(false,"这场放映还没有合适的同行人。");
  movie_offer_day_=world_.AbsDay();
  if(movie_sequence_==std::numeric_limits<int64_t>::max())movie_sequence_=0;
  movie_token_=++movie_sequence_;
  const auto season=tide::GetSeason(world_.clock.day);
  Dictionary row=result(true,"");
  row[k_.kind]="movie_offer";
  row[k_.token]=movie_token_;
  row[k_.title]=str(tide::MovieTitle(season));
  row[k_.season]=int(season);
  row["replay"]=world_.movieDay==movie_offer_day_;
  row["guests"]=guests;
  return row;
}

Dictionary TideGameBridge::confirm_movie(int64_t token,int64_t guest_id) {
  if(!movie_token_||token!=movie_token_)return result(false,"这张电影票已经收起来了。");
  movie_token_=0;
  if(fishing_busy()||world_.scene!=Scene::Movie||!can_walk(vec(world_.player))||
      movie_offer_day_!=world_.AbsDay()||query(world_.player).kind!=InteractKind::MovieSeat)
    return result(false,"请回到座位旁重新选场。");
  if(guest_id<0||guest_id>=int(tide::NpcId::COUNT))
    return result(false,"票上没有这位观众。");
  const auto id=static_cast<tide::NpcId>(guest_id);
  const auto person=std::find_if(world_.npcs.begin(),world_.npcs.end(),
      [id](const auto& n){return n.id==id;});
  if(person==world_.npcs.end()||!movie_guest_allowed(id))
    return result(false,"请从这场的名单中选一位同行人。");
  const bool replay=world_.movieDay==movie_offer_day_;
  const int initial=person->relation;
  std::string message;
  if(!replay&&!world_.TryInviteMovie(id,&message))return result(false,message);
  // A repeat only shows the film. Never replay a relationship or achievement.
  const auto season=tide::GetSeason(world_.clock.day);
  Dictionary row=result(true,"");
  row[k_.kind]="movie_show";
  row[k_.title]=str(tide::MovieTitle(season));
  row[k_.season]=int(season);
  row["guest_id"]=int(id);
  row["guest_name"]=npc_name_str(id);
  row["gain"]=person->relation-initial;
  row["replay"]=replay;
  return row;
}

Dictionary TideGameBridge::workshop_offer(int index) {
  if (world_.scene != Scene::Carpenter || !can_walk(vec(world_.player)))
    return result(false, "请走到木工桌或木材架旁。");
  const bool built = tide::HasFlag(world_.flags, tide::Flag::HasGreenhouse);
  const bool clock = !tide::HasFlag(world_.flags, tide::Flag::GoldenClock) &&
                     world_.CountItem(ItemId::GoldenClockKit) > 0;
  work_order_ = index == 1 ? WorkOrder::Wood : clock ? WorkOrder::GoldenClock :
                built ? WorkOrder::None : WorkOrder::Greenhouse;
  workshop_day_ = world_.AbsDay();
  workshop_gold_ = world_.money;
  workshop_wood_ = world_.CountItem(ItemId::Wood);
  if (workshop_sequence_ == std::numeric_limits<int64_t>::max()) workshop_sequence_ = 0;
  workshop_token_ = ++workshop_sequence_;
  Dictionary d = result(true, "");
  d[k_.kind] = "workshop";
  d[k_.action] = index == 1 ? "wood" : clock ? "clock" : built ? "built" : "greenhouse";
  d[k_.token] = workshop_token_;
  d[k_.money] = workshop_gold_;
  d["wood"] = workshop_wood_;
  d[k_.has_greenhouse] = built;
  d[k_.unit_price] = tide::World::kWoodPrice;
  d["build_price"] = tide::World::kGreenhousePrice;
  d["build_wood"] = tide::World::kGreenhouseWood;
  return d;
}

Dictionary TideGameBridge::confirm_workshop(int64_t token, int64_t quantity) {
  if (!workshop_token_ || workshop_token_ != token) return result(false, "这张工单已经收起了。");
  workshop_token_ = 0;
  const auto order = work_order_;
  work_order_ = WorkOrder::None;
  const auto at = query(world_.player);
  if (order == WorkOrder::None || fishing_busy() || world_.scene != Scene::Carpenter ||
      !can_walk(vec(world_.player)) || at.kind != InteractKind::CarpenterDesk ||
      at.index != (order == WorkOrder::Wood ? 1 : 0) || workshop_day_ != world_.AbsDay() ||
      workshop_gold_ != world_.money || workshop_wood_ != world_.CountItem(ItemId::Wood))
    return result(false, "先在桌边重新看看工单吧。");
  if (quantity != 1 && !(order == WorkOrder::Wood && quantity == 10))
    return result(false, "数量和工单不符。");
  std::string message;
  const bool ok = order == WorkOrder::Wood ? world_.TryBuyWood(int(quantity), &message) :
                  order == WorkOrder::GoldenClock ? world_.TryInstallGoldenClock(&message) :
                  world_.TryBuildGreenhouse(&message);
  Dictionary d = result(ok, message);
  if (ok) {
    d[k_.kind] = "workshop_result";
    d[k_.action] = order == WorkOrder::Wood ? "wood" : order == WorkOrder::GoldenClock ? "clock" : "greenhouse";
  }
  return d;
}

Dictionary TideGameBridge::pack_item(int quantity) {
  const int slot = world_.hotbarSel;
  const auto item = slot >= 0 && slot < tide::kHotbarSlots ? world_.inv[size_t(slot)] : tide::InvSlot{};
  std::string message;
  if (!world_.TryShipSelected(&message, quantity)) return result(false, message);
  const int packed = quantity < 0 ? item.count : quantity;
  Dictionary d = result(true, message);
  d[k_.kind] = "shipped";
  d[k_.count] = packed;
  d[k_.name] = item_name_str(item.id);
  return d;
}

int64_t TideGameBridge::next_shipping_token() {
  if (shipping_sequence_ == std::numeric_limits<int64_t>::max()) shipping_sequence_ = 0;
  return ++shipping_sequence_;
}

bool TideGameBridge::at_shipping_bin() const {
  return !fishing_busy() && world_.scene == Scene::Overworld &&
         query(world_.player).kind == InteractKind::ShippingBin;
}

namespace {
// The active stack may include an equipped item. Limits also account for
// integer headroom in a nearly full matching stack. No simulation or world copy.
int shipping_limit(const tide::World& world, bool from_bin, int slot, std::string& reason) {
  const auto& src = from_bin ? world.bin[size_t(slot)] : world.inv[size_t(slot)];
  if (src.count <= 0 || src.id == ItemId::None) return 0;
  auto allowed = [&](int count) {
    return from_bin ? world.CanAddItem(src.id, count, src.day, src.quality) :
                      world.ShippingDestination(slot, count) >= 0;
  };
  if (allowed(src.count)) return src.count;
  if (!allowed(1)) {
    if (from_bin) reason = "竹筐已满，先腾出一格。";
    else world.ShippingDestination(slot, 1, &reason);
    return 0;
  }
  int lo = 1, hi = src.count;
  while (hi - lo > 1) {
    const int mid = lo + (hi - lo) / 2;
    if (allowed(mid)) lo = mid;
    else hi = mid;
  }
  return lo;
}
} // namespace

Dictionary TideGameBridge::shipping_book() {
  if (!at_shipping_bin()) return result(false, "请到出货箱旁理货。");
  close_interaction();
  book_day_ = world_.AbsDay();
  book_money_ = world_.money;
  book_basket_ = world_.inv;
  book_bin_ = world_.bin;
  book_token_ = next_shipping_token();
  Dictionary book = result(true, "");
  book[k_.kind] = "shipping_book";
  book[k_.token] = book_token_;
  book[k_.hotbar] = world_.hotbarSel;
  book["estimate"] = world_.PendingBinIncome();
  for (bool from_bin : {false, true}) {
    const int size = from_bin ? tide::kBinSlots : tide::kInvSlots;
    Array rows;
    rows.resize(size);
    for (int i = 0; i < size; ++i) {
      const auto& item = from_bin ? book_bin_[size_t(i)] : book_basket_[size_t(i)];
      Dictionary row;
      row[k_.count] = item.count;
      if (item.count > 0 && item.id != ItemId::None) {
        row[k_.id] = int(item.id);
        row[k_.day] = item.day;
        row[k_.name] = item_name_str(item.id);
        row[k_.quality] = int(item.quality);
        row[k_.quality_name] = quality_name_str(item.quality);
        row[k_.icon] = item_icon(item.id);
        const int age = tide::ItemFreshnessDays(item.id, item.day, book_day_);
        row[k_.value] = world_.ValueOf(item.id, age, item.quality);
        catch_age_label(row, world_, item, age);
        std::string reason;
        row["limit"] = shipping_limit(world_, from_bin, i, reason);
        if (!reason.empty()) row[k_.reason] = str(reason);
      }
      rows[i] = row;
    }
    book[from_bin ? "bin" : "basket"] = rows;
  }
  return book;
}

Dictionary TideGameBridge::transfer_shipping(int64_t token, bool from_bin, int64_t slot, int64_t quantity) {
  if (!book_token_ || book_token_ != token) return result(false, "这页出货簿已经收起了。");
  book_token_ = 0;
  if (!at_shipping_bin() || world_.AbsDay() != book_day_ || world_.money != book_money_ ||
      !inv_equal(book_basket_, world_.inv) || !inv_equal(book_bin_, world_.bin))
    return result(false, "箱里或竹筐的东西变了，请重新看一眼。");
  if (slot < 0 || slot >= (from_bin ? tide::kBinSlots : tide::kInvSlots) ||
      quantity <= 0 || quantity > std::numeric_limits<int>::max())
    return result(false, "理货数量或位置不对。");
  auto item = from_bin ? book_bin_[size_t(slot)] : book_basket_[size_t(slot)];
  std::string message;
  const bool ok = from_bin ? world_.TryReclaimBin(int(slot), int(quantity), &message) :
                             world_.TryShipSlot(int(slot), int(quantity), &message);
  if (!ok) return result(false, message);
  // Return a fresh book after each transfer. Old clicks cannot move goods twice.
  Dictionary d = shipping_book();
  d["from_bin"] = from_bin;
  d[k_.slot_id] = slot;
  d[k_.count] = quantity;
  d[k_.name] = item_name_str(item.id);
  return d;
}

Dictionary TideGameBridge::shipping_offer() {
  const int slot = world_.hotbarSel;
  if (slot < 0 || slot >= tide::kHotbarSlots) return result(false, "请选择一格随身物品。");
  const auto& item = world_.inv[size_t(slot)];
  if (item.count <= 0) return shipping_book();
  std::string message;
  const int limit = shipping_limit(world_, false, slot, message);
  if (limit <= 0) return shipping_book();
  if (item.count == 1) return pack_item(1);
  shipping_item_ = item;
  shipping_slot_ = slot;
  shipping_day_ = world_.AbsDay();
  const int age = tide::ItemFreshnessDays(item.id, item.day, shipping_day_);
  shipping_price_ = world_.ValueOf(item.id, age, item.quality);
  shipping_token_ = next_shipping_token();
  Dictionary d = result(true, "");
  d[k_.kind] = "shipping";
  d[k_.token] = shipping_token_;
  d[k_.id] = int(item.id);
  d[k_.name] = item_name_str(item.id);
  d[k_.quality_name] = quality_name_str(item.quality);
  d[k_.icon] = item_icon(item.id);
  d[k_.count] = item.count;
  d[k_.unit_price] = shipping_price_;
  d["limit"] = limit;
  const auto used = std::count_if(world_.bin.begin(), world_.bin.end(), [](const auto& b) { return b.count > 0; });
  d[k_.shipping_used] = int(used);
  d[k_.shipping_capacity] = tide::kBinSlots;
  return d;
}

Dictionary TideGameBridge::confirm_shipping(int64_t token, int64_t quantity) {
  if (!shipping_token_ || shipping_token_ != token) return result(false, "这张出货单已经失效。");
  shipping_token_ = 0;
  if (quantity < 1 || quantity > shipping_item_.count) return result(false, "出货数量与手持物品不符。");
  if (!at_shipping_bin() || world_.AbsDay() != shipping_day_ || world_.hotbarSel != shipping_slot_)
    return result(false, "出货单已收起，请在箱边重新选。");
  const auto& item = world_.inv[size_t(shipping_slot_)];
  const int age = tide::ItemFreshnessDays(item.id, item.day, shipping_day_);
  if (item.id != shipping_item_.id || item.day != shipping_item_.day || item.quality != shipping_item_.quality ||
      item.count != shipping_item_.count || world_.ValueOf(item.id, age, item.quality) != shipping_price_)
    return result(false, "手持物品有变，请重新选。");
  return pack_item(int(quantity));
}

// Existing simulation callers keep their one-step whole-stack interaction.
Dictionary TideGameBridge::interact() { return interact_impl(false); }
Dictionary TideGameBridge::interact_player() { return interact_impl(true); }
Dictionary TideGameBridge::interact_impl(bool choose_quantity) {
  const auto before=world_.secretNotes;const bool chen_weather=world_.forecast.chenFishes;const bool low_tide=world_.tide.flatsWalkable;
  tide::ActionCommitFact fact;Dictionary d=interact_committed(fact,choose_quantity);int note=-1;
  using K=tide::ActionCommitKind;
  switch(fact.kind){
    case K::SatDown:note=0;break;case K::RockReplaced:note=1;break;case K::ShellBedGathered:note=2;break;
    case K::BubbleDug:note=3;break;case K::SandDug:note=4;break;
    case K::DriftPicked:if(fact.item==ItemId::Driftwood)note=5;else if(fact.item==ItemId::Bottle)note=6;break;
    case K::NpcTalked:
      if(fact.originScene!=Scene::Overworld)break;
      for(const auto& anchor:tide::Geometry(world_.layoutId).npcAnchors){
        if(anchor.npc!=fact.npc||tide::Dist(fact.target,anchor.pos)>anchor.radius)continue;
        if(fact.npc==tide::NpcId::Chen&&anchor.id=="chen_dike"&&chen_weather)note=8;
        else if(fact.npc==tide::NpcId::Lin&&anchor.id=="lin_flats"&&low_tide)note=9;
        else if(fact.npc==tide::NpcId::Qiang&&anchor.id=="qiang_boatyard")note=10;
        else if(fact.npc==tide::NpcId::Zhen&&(anchor.id=="zhen_day"||anchor.id=="zhen_evening"))note=11;
        if(note>=0)break;
      }
      break;
    case K::TelevisionViewed:note=12;break;case K::CropPlanted:note=15;break;case K::CropWatered:note=16;break;
    case K::CropHarvested:note=17;break;case K::CatPetted:note=18;break;
    case K::MineRockBroken:if(fact.originScene==Scene::Mine&&fact.originMineKind==tide::MineKind::Town)note=19;break;
    case K::MineDescended:if(fact.originScene==Scene::Mine&&fact.originMineKind==tide::MineKind::Town&&fact.floorAfter>fact.floorBefore)note=20;break;
    default:break;
  }
  return append_note_results(d,before,note);
}
Dictionary TideGameBridge::interact_committed(tide::ActionCommitFact& fact,bool choose_quantity) {
  if(fishing_busy())return fishing_error(tide::FishingCode::Busy,"先完成或取消这一杆。");
  close_interaction();const auto it=query(world_.player);
  if(it.kind==InteractKind::None)return result(false,"附近没有可交互的对象。");
  if(world_.scene==Scene::Overworld&&it.index==-1){
    for(int kind=0;kind<6;++kind){
      if(it.kind!=kMachineKinds[kind]||world_.CountItem(kMachineKits[kind])>0)continue;
      Dictionary plan=result(true,"");plan[k_.kind]="machine_plan";plan[k_.name]=item_name_str(kMachineKits[kind]);plan[k_.icon]=4000+kind;
      int count=0;const auto* recipes=tide::CraftRecipes(&count);
      for(int i=0;i<count;++i)if(recipes[i].result==kMachineKits[kind]){
        plan[k_.desc]=str(recipes[i].desc);String need;
        for(int j=0;j<3;++j){
          if(recipes[i].need[j]==ItemId::None||recipes[i].qty[j]<=0)continue;
          bool first=true;int required=0;
          for(int m=0;m<3;++m){
            if(m<j&&recipes[i].need[m]==recipes[i].need[j]&&recipes[i].qty[m]>0)first=false;
            if(recipes[i].need[m]==recipes[i].need[j]&&recipes[i].qty[m]>0)required+=recipes[i].qty[m];
          }
          if(!first)continue;
          need+=item_name_str(recipes[i].need[j])+" "+String::num_int64(world_.CountItem(recipes[i].need[j]))+"/"+String::num_int64(required)+"  ";
        }
        plan[k_.need]=need;break;
      }
      return plan;
    }
  }
  switch(it.kind){
    case InteractKind::FishSpot:return choose_quantity ? offer_cast(it.index) : fishing_begin(it.index);
    case InteractKind::Minecart:case InteractKind::QuarryRock:case InteractKind::FishPond:{
      if(world_.scene!=Scene::Overworld || tide::Dist(world_.player,it.pos)>it.radius)
        return result(false,"请先在主世界走近目标。");
      const auto before_player=world_.player;
      const int before_stone=world_.CountItem(ItemId::Stone);
      const auto before_fish=world_.pondFish;const bool before_roe=world_.pondRoe;
      const auto message=world_.Act(it,nullptr,&fact);
      const bool changed=it.kind==InteractKind::Minecart?tide::Dist(before_player,world_.player)>.001f:
        it.kind==InteractKind::QuarryRock?world_.CountItem(ItemId::Stone)-before_stone==3:
        before_fish!=world_.pondFish || before_roe!=world_.pondRoe;
      if(changed&&it.kind==InteractKind::Minecart)world_.moving=false;
      Dictionary d=result(changed,message);
      d[k_.kind]=it.kind==InteractKind::Minecart?"minecart":it.kind==InteractKind::QuarryRock?"quarry":"fish_pond";
      return d;
    }
    case InteractKind::MovieDoor:{
      if(world_.scene!=Scene::Overworld)return result(false,"请从街口进入影院。");
      const auto message=world_.Act(it,nullptr,&fact);
      Dictionary d=result(world_.scene==Scene::Movie,message);
      d[k_.kind]="movie_enter";
      return d;
    }
    case InteractKind::MovieSeat:return movie_offer();
    case InteractKind::JojaDoor:{
      if(world_.scene!=Scene::Overworld)return result(false,"请从主街进入潮贸。");
      const auto message=world_.Act(it,nullptr,&fact);Dictionary d=result(world_.scene==Scene::Joja,message);d[k_.kind]="joja_enter";return d;
    }
    case InteractKind::JojaCounter:{
      if(world_.scene!=Scene::Joja)return result(false,"请先走近潮贸柜台。");
      joja_open_=true;joja_fingerprint_valid_=false;Dictionary data=joja_data();
      Dictionary d=result(bool(data.get(k_.ok,false)),"");d[k_.kind]="joja";d[k_.data]=data;return d;
    }
    case InteractKind::SkullDoor:{
      const Scene before=world_.scene;
      if(before!=Scene::Overworld&&before!=Scene::Desert)return result(false,"请从荒滩入口前往深穴。");
      const auto message=world_.Act(it,nullptr,&fact);const Scene expected=before==Scene::Overworld?Scene::Desert:Scene::Skull;
      Dictionary d=result(world_.scene==expected,message);d[k_.kind]=before==Scene::Overworld?"desert_enter":"skull_enter";return d;
    }
    case InteractKind::DoorMuseum:case InteractKind::DoorSmith:{
      if(world_.scene!=Scene::Overworld)return result(false,"这里没有入口。");
      const Scene expected=it.kind==InteractKind::DoorMuseum?Scene::Museum:Scene::Smith;
      const auto message=world_.Act(it,nullptr,&fact);
      Dictionary d=result(world_.scene==expected,message);d[k_.kind]=it.kind==InteractKind::DoorMuseum?"museum_enter":"smith_enter";return d;
    }
    case InteractKind::DoorHall:case InteractKind::DoorGreenhouse:{
      if(world_.scene!=Scene::Overworld)return result(false,"这里没有入口。");
      const Scene expected=it.kind==InteractKind::DoorHall?Scene::Hall:Scene::Greenhouse;
      const auto message=world_.Act(it,nullptr,&fact);
      Dictionary d=result(world_.scene==expected,message);d[k_.kind]=it.kind==InteractKind::DoorHall?"hall_enter":"greenhouse_enter";return d;
    }
    case InteractKind::BundleBoard:{
      if(world_.scene!=Scene::Hall)return result(false,"请先走近公所木牌。");
      hall_open_=true;hall_fingerprint_valid_=false;Dictionary data=hall_data();
      Dictionary d;d[k_.ok]=data.get(k_.ok,false);d[k_.message]=data.get(k_.message,String());
      d[k_.kind]="hall";d[k_.data]=data;return d;
    }
    case InteractKind::MuseumCase:{
      if(world_.scene!=Scene::Museum || it.index<0 || it.index>1)return result(false,"请走近标本柜。");
      museum_cabinet_=it.index;museum_fingerprint_valid_=false;
      Dictionary data=museum_data(-1);Dictionary d=result(bool(data.get(k_.ok,false)),"");
      d[k_.kind]="museum";d[k_.cabinet]=it.index;d[k_.data]=data;return d;
    }
    case InteractKind::SmithAnvil:{
      geode_open_=true;Dictionary data=geode_data();Dictionary d=result(bool(data.get(k_.ok,false)),"");
      d[k_.kind]="geode";d[k_.data]=data;return d;
    }
    case InteractKind::DoorCoop:case InteractKind::DoorBarn:{
      if(world_.scene!=Scene::Overworld)return result(false,"这里没有棚舍入口。");
      const Scene expected=it.kind==InteractKind::DoorCoop?Scene::Coop:Scene::Barn;
      const auto message=world_.Act(it,nullptr,&fact);
      Dictionary d=result(world_.scene==expected,message);d[k_.kind]="husbandry_enter";return d;
    }
    case InteractKind::Animal:{
      return animal_action(it.animalArea,it.index,animal_epoch_,"care");
    }
    case InteractKind::Incubator:{
      if(world_.scene!=Scene::Coop)return result(false,"请到鸡舍的孵化器旁。");
      // The player-facing prompt switches to inspection while occupied.
      // Direct insertion still returns false and never consumes another egg.
      const bool inspect=choose_quantity && world_.IncubatingEgg()!=nullptr;
      std::string message;const bool ok=world_.TryIncubate(&message);
      Dictionary d=result(ok||inspect,message);d[k_.kind]="husbandry_action";
      d[k_.action]=inspect?"inspect_incubation":"incubate";return d;
    }
    case InteractKind::AutoFeeder:{
      if(world_.scene!=Scene::Coop)return result(false,"请到鸡舍的自动喂食器旁。");
      const bool before_feed=tide::HasFlag(world_.flags,tide::Flag::HasAutoFeed);
      const bool before_collect=world_.autoCollect;
      const auto message=world_.Act(it,nullptr,&fact);
      const bool feed_added=!before_feed&&tide::HasFlag(world_.flags,tide::Flag::HasAutoFeed);
      const bool collect_added=!before_collect&&world_.autoCollect;
      Dictionary d=result(feed_added||collect_added,message);d[k_.kind]="husbandry_action";d[k_.action]=collect_added?"auto_collect":"auto_feed";return d;
    }
    case InteractKind::Npc:{
      if(it.index<0||it.index>=int(world_.npcs.size()))return result(false,"镇上没有这个人。");
      world_.Act(it,nullptr,&fact);
      const auto id=world_.npcs[size_t(it.index)].id;
      const bool dedicated=world_.pendingHeartKind==tide::HeartPendingKind::Dedicated && world_.pendingHeartNpc==id;
      const int threshold=world_.pendingHeartThreshold, revision=world_.pendingHeartRevision;
      const auto lines=world_.Talk(id,false);
      Dictionary response=dialog_for(it.index,lines);
      const int index=tide::DedicatedHeartIndex(id);
      if(dedicated && index>=0 && threshold>=2 && threshold<=12 && revision==1 &&
         (world_.dedicatedHeartDelivered[index]&(1u<<(threshold/2-1)))!=0 &&
         !lines.empty() && std::string(lines.front().text)==tide::HeartEventText(id,threshold)){
        response[k_.heart_content_key]=String("heart:")+String::num_int64(int(id))+":"+String::num_int64(threshold)+":1";
        response[k_.heart_content_revision]=1;
      }
      return response;
    }
    case InteractKind::FestivalStall:return claim_festival();
    case InteractKind::Bed:{Dictionary d=result(true,"");d[k_.kind]="sleep";return d;}
    case InteractKind::ShopCounter:{
      world_.Act(it,nullptr,&fact);trade_open_=true;trade_kind_=1;
      Dictionary d=result(true,"铺子开门了，可以整理货物。");d[k_.kind]="trade";return d;}
    case InteractKind::SaloonBar:{trade_open_=true;trade_kind_=0;Dictionary d=result(true,"");d[k_.kind]="trade";return d;}
    case InteractKind::DoorHome:case InteractKind::DoorShop:case InteractKind::DoorSaloon:case InteractKind::DoorOut:
    case InteractKind::DoorCarpenter:case InteractKind::DoorMine:{
      const Scene before_scene=world_.scene;
      const auto message=world_.Act(it,nullptr,&fact);
      if (before_scene!=world_.scene && (before_scene==Scene::Shop || world_.scene==Scene::Shop))
        village_walks_.cross_door(world_,[this](int i){return npc_visible(i);});
      if (before_scene!=Scene::Overworld && world_.scene==Scene::Overworld) village_walks_.resume(world_);
      return result(world_.scene!=before_scene && !act_refused(message),message);
    }
    case InteractKind::CarpenterDesk: return workshop_offer(it.index);
    case InteractKind::ShippingBin: return choose_quantity ? shipping_offer() : pack_item(-1);
    case InteractKind::Rock:case InteractKind::Bubble:case InteractKind::Drift:case InteractKind::ShellBed:
    case InteractKind::Sand:case InteractKind::Plot:
    case InteractKind::Chest:case InteractKind::Pet:case InteractKind::SitDike:case InteractKind::Boat:case InteractKind::Scarecrow:
    case InteractKind::FruitTree:{
      const auto message=world_.Act(it,nullptr,&fact);
      return result(!act_refused(message),message);
    }
    case InteractKind::Keg:case InteractKind::Jar:case InteractKind::Hive:case InteractKind::Tapper:case InteractKind::MushroomBox:case InteractKind::RecycleBin:{
      const ItemId output_before=(it.index>=0&&it.index<int(world_.machines.size()))?world_.machines[size_t(it.index)].output:ItemId::None;
      const auto message=world_.Act(it,nullptr,&fact);
      const bool started_idle=it.index>=0&&it.index<int(world_.machines.size())&&output_before==ItemId::None&&world_.machines[size_t(it.index)].output!=ItemId::None;
      return result(started_idle||!act_refused(message),message);
    }
    case InteractKind::Farm:{
      const auto message=world_.Act(it,nullptr,&fact);
      Dictionary d=result(!act_refused(message),message);d[k_.kind]="farm_action";return d;
    }
    case InteractKind::MineRock:case InteractKind::MineMob:case InteractKind::MineLadder:{
      const bool attack=it.kind==InteractKind::MineMob;
      if(attack&&world_.mineAttackCooldown>0)return result(false,"先稳住，再出手。");
      const auto message=world_.Act(it,nullptr,&fact);
      const bool ok=!act_refused(message);
      Dictionary action=result(ok,message);
      if(ok){
        action[k_.kind]="mine_action";action[k_.at]=vec(it.pos);
        action[k_.effect]=attack?"attack":it.kind==InteractKind::MineRock?"pick":"descend";
        if(attack)world_.mineAttackCooldown=world_.AttackCooldownSeconds();
      }
      return action;
    }
    case InteractKind::Elevator:{Dictionary d=result(true,"");d[k_.kind]="elevator";return d;}
    case InteractKind::Stove:{Dictionary d=result(true,"");d[k_.kind]="cook";return d;}
    case InteractKind::Craft:{Dictionary d=result(true,"");d[k_.kind]="craft";return d;}
    case InteractKind::TravelCart:{Dictionary d=result(true,"");d[k_.kind]="seeds";d[k_.fishing_supplies]=fishing_supply_offers();return d;}
    case InteractKind::QuestBoard:{Dictionary d=result(true,"");d[k_.kind]="quests";return d;}
    case InteractKind::SewerStatue:{Dictionary d=result(true,"");d[k_.kind]="skills";d[k_.data]=skills_data();return d;}
    case InteractKind::QiBoard:{
      if(world_.scene!=Scene::Desert)return result(false,"请到荒滩的雾灯人木牌前查看。");
      const int before_qi=world_.qiQuests;
      const auto message=world_.Act(it,nullptr,&fact);
      Dictionary d=result(world_.qiQuests>before_qi,message);d[k_.kind]="qi_board";return d;
    }
    case InteractKind::Journal:{
      const auto message=world_.Act(it,nullptr,&fact);
      const bool open_journal=message=="journal";
      Dictionary d=result(open_journal||!act_refused(message),open_journal?"":message);
      if(open_journal)d[k_.kind]="journal";
      return d;}
    default:return result(false,"这一处将在后续重建中开放。先沿主街去小屋、铺子和潮滩走走。");
  }
}
Dictionary TideGameBridge::select_hotbar(int64_t slot){
  if(fishing_busy())return fishing_error(tide::FishingCode::Busy,"先完成或取消这一杆。");
  if(slot<0||slot>=tide::kHotbarSlots)return result(false,"快捷栏位置不对。");
  if(world_.hotbarSel!=slot)shipping_token_=book_token_=cast_token_=0;
  world_.hotbarSel=int(slot);return result(true,"");
}
Dictionary TideGameBridge::swap_slot(int64_t slot){
  if(fishing_busy())return fishing_error(tide::FishingCode::Busy,"先完成或取消这一杆。");
  if(slot<0||slot>=tide::kInvSlots||world_.inv[size_t(slot)].count<=0)return result(false,"这一格是空的。");
  shipping_token_=book_token_=cast_token_=0;
  if(slot<tide::kHotbarSlots)world_.hotbarSel=int(slot);
  else {
    const int dst=std::clamp(world_.hotbarSel,0,tide::kHotbarSlots-1);
    world_.hotbarSel=dst;
    std::swap(world_.inv[size_t(slot)],world_.inv[size_t(dst)]);
  }
  return result(true,"已经放到手边了。");
}
Dictionary TideGameBridge::sell(int64_t kind){
  if(fishing_busy())return fishing_error(tide::FishingCode::Busy,"先完成或取消这一杆。");
  const bool zhen=npc_near(active_npc_)&&world_.npcs[size_t(active_npc_)].id==tide::NpcId::Zhen;
  const bool counter=trade_open_&&trade_kind_==kind&&
    ((kind==1&&world_.scene==Scene::Shop&&tide::Dist(world_.player,tide::InteriorCounter().pos)<=18)||
     (kind==0&&world_.scene==Scene::Saloon&&tide::Dist(world_.player,tide::InteriorBar().pos)<=18));
  if(kind<0||kind>1||(!counter&&!(kind==0&&zhen)))return result(false,"请到铺子柜台，或和阿珍当面交易。");
  tide::ZhenSaleReport sale;
  std::string message;const int gained=kind==0?world_.SellToZhen(&message,&sale):world_.SellAtShop(&message);
  Dictionary response=result(kind==0?sale.soldCount>0:gained>0,message);
  response[k_.gained]=gained;
  if(kind==0){
    response[k_.kind]="trade_result";
    response[k_.sold_count]=sale.soldCount;response[k_.not_bought_count]=sale.notBoughtCount;response[k_.not_fresh_count]=sale.notFreshCount;
    response[k_.sale_status]=sale.outcome==tide::ZhenSaleOutcome::BalanceLimit?"balance_limit":sale.outcome==tide::ZhenSaleOutcome::Sold?"sold":"no_goods";
  }
  return response;
}
Dictionary TideGameBridge::gift(int64_t npc){
  if(fishing_busy())return fishing_error(tide::FishingCode::Busy,"先完成或取消这一杆。");
  if(npc<0||npc>=int64_t(world_.npcs.size())||npc!=active_npc_||!npc_near(int(npc)))return result(false,"先走近这位乡邻，再把礼物递过去。");
  std::vector<tide::Line> lines;
  if(!world_.TryGift(world_.npcs[size_t(npc)].id,&lines))return result(false,lines.empty()?"包里没有合适的礼物，或这周已经送够了。":lines[0].text);
  return dialog_for(int(npc),lines);
}
Dictionary TideGameBridge::date(int64_t npc){
  if(fishing_busy())return fishing_error(tide::FishingCode::Busy,"先完成或取消这一杆。");
  if(npc<0||npc>=int64_t(world_.npcs.size())||npc!=active_npc_||!npc_near(int(npc))){Dictionary d=result(false,"先走近这位乡邻，再当面说。");d[k_.code]="invalid_context";return d;}
  std::string message;const bool ok=world_.TryDate(world_.npcs[size_t(npc)].id,&message);
  Dictionary d=social_data(int(npc));d[k_.ok]=ok;d[k_.code]=ok?"dated":"rule_rejected";d[k_.message]=str(message);return d;
}
Dictionary TideGameBridge::propose(int64_t npc){
  if(fishing_busy())return fishing_error(tide::FishingCode::Busy,"先完成或取消这一杆。");
  if(npc<0||npc>=int64_t(world_.npcs.size())||npc!=active_npc_||!npc_near(int(npc))){Dictionary d=result(false,"先走近这位乡邻，再当面说。");d[k_.code]="invalid_context";return d;}
  std::string message;const bool ok=world_.TryMarry(world_.npcs[size_t(npc)].id,&message);
  Dictionary d=social_data(int(npc));d[k_.ok]=ok;d[k_.code]=ok?"engaged":"rule_rejected";d[k_.message]=str(message);
  if(ok&&!npc_near(int(npc)))close_interaction();
  return d;
}
Dictionary TideGameBridge::hall_data(){
  Dictionary d;d[k_.ok]=false;d[k_.code]="invalid_context";d[k_.message]=str("请先在公所走近木牌并打开。");
  if(!hall_context_valid()){hall_close();return d;}
  if(!hall_refresh_revision()){d[k_.code]="revision_exhausted";d[k_.message]=str("暂时无法更新木牌，请关闭后重试。");return d;}
  const bool member=tide::HasFlag(world_.flags,tide::Flag::JojaMember);const auto hand=world_.HotbarItem();
  int match_bundle=-1,match_slot=-1;Array bundles;
  for(int bi=0;bi<tide::kBundleCount;++bi){const auto& source=world_.bundles[size_t(bi)];Dictionary b;
    b[k_.id]=bi;b[k_.name]=str("第")+String::num_int64(bi+1)+str("组");b[k_.done]=source.done;b[k_.reward_text]=str(kHallRewards[bi]);Array items;
    for(int slot=0;slot<tide::kBundleSlots;++slot){const auto id=source.need[size_t(slot)];Dictionary item;
      item[k_.item_id]=int(id);item[k_.name]=item_name_str(id);item[k_.required]=1;item[k_.donated]=source.have[size_t(slot)]>0;item[k_.inventory_count]=world_.CountItem(id);items.append(item);
      if(match_bundle<0&&!source.done&&source.have[size_t(slot)]==0&&hand!=ItemId::None&&id==hand){match_bundle=bi;match_slot=slot;}
    }b[k_.items]=items;bundles.append(b);
  }
  bool available=!member&&match_bundle>=0&&world_.CountItem(hand)>0;String reason;
  if(member)reason=str("已入潮贸会员，公所木牌不再接收捐赠。");
  else if(hand==ItemId::None)reason=str("请先在快捷栏选中要交的物品。");
  else if(match_bundle<0||world_.CountItem(hand)<=0)reason=str("当前手持物品没有待交的格子。");
  if(available){const auto& b=world_.bundles[size_t(match_bundle)];bool complete=true;
    for(int j=0;j<tide::kBundleSlots;++j)if(j!=match_slot&&b.have[size_t(j)]==0)complete=false;
    const int64_t reward=complete?(world_.BundlesDone()==tide::kBundleCount-1?240:40):0;
    if(int64_t(world_.money)+reward>std::numeric_limits<int>::max()){available=false;reason=str("零钱已满，暂时无法领取完成奖励。");}
  }
  Dictionary donation;donation[k_.item_id]=int(hand);donation[k_.name]=item_name_str(hand);donation[k_.bundle_id]=match_bundle;donation[k_.slot_id]=match_slot;donation[k_.available]=available;donation[k_.reason]=reason;
  d[k_.ok]=true;d[k_.code]="ok";d[k_.message]="";d[k_.revision]=hall_revision_;d[k_.member]=member;d[k_.completed_count]=world_.BundlesDone();d[k_.bundles]=bundles;d[k_.donation]=donation;return d;
}
Dictionary TideGameBridge::hall_select(int64_t item_id,int64_t revision,int64_t event_seq){
  auto response=[&](bool ok,const char* code,const String& message){Dictionary d;d[k_.ok]=ok;d[k_.code]=code;d[k_.message]=message;d[k_.kind]="hall_selection";d[k_.data]=hall_data();return d;};
  if(!hall_context_valid())return response(false,"invalid_context",str("公所木牌已关闭或不在附近。"));
  if(event_seq<=0||event_seq<=hall_event_seq_)return response(false,"replayed",str("这次操作已经处理，请重新选择。"));
  hall_event_seq_=event_seq;
  if(revision<=0||revision!=hall_revision_||!hall_fingerprint_matches())return response(false,"stale",str("木牌或物品已变化，请重新查看。"));
  if(tide::HasFlag(world_.flags,tide::Flag::JojaMember))return response(false,"unavailable",str("已入潮贸会员，公所木牌不再接收捐赠。"));
  int index=-1;bool needed=false;
  for(const auto& b:world_.bundles)if(!b.done)for(int i=0;i<tide::kBundleSlots;++i)
    if(b.have[size_t(i)]==0&&int64_t(b.need[size_t(i)])==item_id)needed=true;
  if(needed)for(int i=0;i<tide::kInvSlots;++i)if(int64_t(world_.inv[size_t(i)].id)==item_id&&world_.inv[size_t(i)].count>0){index=i;break;}
  if(index<0)return response(false,"unavailable",str("背包里没有需要交的这件物品。"));
  if(world_.hotbarSel<0||world_.hotbarSel>=tide::kHotbarSlots||hall_revision_sequence_==std::numeric_limits<int64_t>::max())return response(false,"unavailable",str("暂时无法选取物品，请关闭木牌后重试。"));
  if(index<tide::kHotbarSlots)world_.hotbarSel=index;else std::swap(world_.inv[size_t(index)],world_.inv[size_t(world_.hotbarSel)]);
  hall_fingerprint_valid_=false;
  return response(true,"selected",str("已拿到手边，请确认后再交出一件。"));
}
Dictionary TideGameBridge::hall_donate(int64_t revision,int64_t event_seq){
  auto response=[&](bool ok,const char* code,const String& message){Dictionary d;d[k_.ok]=ok;d[k_.code]=code;d[k_.message]=message;d[k_.kind]="hall_result";d[k_.data]=hall_data();return d;};
  if(!hall_context_valid())return response(false,"invalid_context",str("公所木牌已关闭或不在附近。"));
  if(event_seq<=0||event_seq<=hall_event_seq_)return response(false,"replayed",str("这次操作已经处理，请重新选择。"));
  hall_event_seq_=event_seq;
  if(revision<=0||revision!=hall_revision_||!hall_fingerprint_matches())return response(false,"stale",str("木牌或手持物品已变化，请重新查看。"));
  const bool member=tide::HasFlag(world_.flags,tide::Flag::JojaMember);const auto hand=world_.HotbarItem();
  int match_bundle=-1,match_slot=-1;
  for(int bi=0;bi<tide::kBundleCount&&match_bundle<0;++bi){
    const auto& source=world_.bundles[size_t(bi)];
    if(source.done)continue;
    for(int slot=0;slot<tide::kBundleSlots;++slot){
      if(source.have[size_t(slot)]==0&&hand!=ItemId::None&&source.need[size_t(slot)]==hand){match_bundle=bi;match_slot=slot;break;}
    }
  }
  bool available=!member&&match_bundle>=0&&world_.CountItem(hand)>0;String reason;
  if(member)reason=str("已入潮贸会员，公所木牌不再接收捐赠。");
  else if(hand==ItemId::None)reason=str("请先在快捷栏选中要交的物品。");
  else if(match_bundle<0||world_.CountItem(hand)<=0)reason=str("当前手持物品没有待交的格子。");
  if(available){
    const auto& b=world_.bundles[size_t(match_bundle)];bool complete=true;
    for(int j=0;j<tide::kBundleSlots;++j)if(j!=match_slot&&b.have[size_t(j)]==0)complete=false;
    const int64_t reward=complete?(world_.BundlesDone()==tide::kBundleCount-1?240:40):0;
    if(int64_t(world_.money)+reward>std::numeric_limits<int>::max()){available=false;reason=str("零钱已满，暂时无法领取完成奖励。");}
  }
  if(!available){if(reason.is_empty())reason=str("暂时不能捐赠。");return response(false,"unavailable",reason);}
  const int completed_before=world_.BundlesDone();
  const String group_reward=(match_bundle>=0&&match_bundle<tide::kBundleCount)?str(kHallRewards[match_bundle]):String();
  std::string message;
  const bool ok=world_.TryDonateBundle(&message);String result_text=str(message);
  if(ok&&world_.BundlesDone()>completed_before){result_text+=str(" 完成奖励：")+group_reward+str("。");
    if(world_.BundlesDone()==tide::kBundleCount)result_text+=str("六组已全部完成，另得200金。");}
  if(result_text.is_empty())result_text=ok?str("已交出一件物品。"):str("暂时不能捐赠。");
  return response(ok,ok?"donated":"rejected",result_text);
}
Dictionary TideGameBridge::claim_festival(){
  if(fishing_busy())return fishing_error(tide::FishingCode::Busy,"先完成或取消这一杆。");
  const auto stall=tide::FestivalStallPlace(world_.layoutId);
  if(world_.scene!=Scene::Overworld||tide::Dist(world_.player,stall.pos)>stall.radius){Dictionary d=result(false,"请先走到节庆摊位旁。");d[k_.code]="invalid_context";d[k_.kind]="festival";return d;}
  std::string message;const auto status=world_.TryClaimFestival(world_.player,&message);
  const char* code="unavailable";
  switch(status){case tide::FestivalClaimCode::Claimed:code="claimed";break;case tide::FestivalClaimCode::AlreadyClaimed:code="already_claimed";break;case tide::FestivalClaimCode::InventoryFull:code="inventory_full";break;case tide::FestivalClaimCode::BalanceFull:code="balance_full";break;case tide::FestivalClaimCode::InvalidContext:break;}
  Dictionary d=result(status==tide::FestivalClaimCode::Claimed,message);d[k_.code]=code;d[k_.kind]="festival";return d;
}
Dictionary TideGameBridge::sleep_preview(int64_t kind) const {
  // Validate before narrowing int64_t to the Core int API.
  if(kind<0||kind>1) return result(false,"没有这种休息方式。");
  const auto preview=world_.PreviewSleep(int(kind));
  Dictionary d=result(preview.valid,preview.valid?"":"回到家里的床边再休息吧。");
  d[k_.valid]=preview.valid;
  if(!preview.valid) return d;
  d[k_.sleep_kind]=kind;
  d[k_.tide_times_known]=preview.tideTimesKnown;
  d[k_.opportunity_id]=str(preview.opportunityId);
  d[k_.opportunity_text]=str(preview.opportunityText);
  d[k_.preparation_text]=str(preview.preparationText);
  // The internal low-tide target is authoritative but is not yet player knowledge.
  // Omit all target fields instead of replacing them with misleading zero values.
  if(kind==0||preview.tideTimesKnown) {
    d[k_.wake_display]=str(tide::FormatClock(preview.wake));
    d[k_.wake_year]=preview.wake.year;
    d[k_.wake_day]=preview.wake.day;
    d[k_.wake_minute]=preview.wake.minute;
    d[k_.days_ahead]=preview.daysAhead;
  }
  return d;
}
Dictionary TideGameBridge::sleep(int64_t kind){
  if(fishing_busy())return fishing_error(tide::FishingCode::Busy,"先完成或取消这一杆。");
  if(kind<0||kind>1) return result(false,"没有这种休息方式。");
  std::string message;
  const bool ok=world_.TrySleep(int(kind),&message);
  if(ok) close_interaction();
  return result(ok,message);
}
Dictionary TideGameBridge::save_game(){
  if(save_path_.empty())return result(false,"存档目录还没有准备好。");
  bool exists=false;
  const std::string error=inspect_save_path(save_path_,&exists);
  if(!error.empty())return result(false,error);
  if(exists){
    std::string contents;
    if(!read_save_contents(save_path_,&contents))return result(false,"上次记录的位置无法读取，尚未写入任何内容。");
    if(!owns_save_||contents!=owned_save_contents_){
      pending_save_contents_=std::move(contents);
      save_request_sequence_=save_request_sequence_==std::numeric_limits<int64_t>::max()?1:save_request_sequence_+1;
      pending_save_token_=save_request_sequence_;
      Dictionary response=result(false,"保存这次生活将替换上次记录。确认后才会写入。");
      response[k_.kind]="overwrite";response[k_.token]=pending_save_token_;return response;
    }
  }
  return commit_save();
}
Dictionary TideGameBridge::commit_save(){
  if(!world_.Save(save_path_))return result(false,"没能写入记录，当前生活还在。请检查目录后重试。");
  std::string contents;
  if(!read_save_contents(save_path_,&contents))return result(false,"记录已经写入，但未能完成读取核验；请保留当前游戏并重试。");
  owns_save_=true;owned_save_contents_=std::move(contents);cancel_pending_save();cached_save_valid_=false;
  return result(true,"今天的日子已经记下了。");
}
Dictionary TideGameBridge::confirm_save(int64_t token){
  if(token<=0||token!=pending_save_token_||save_path_.empty()){
    Dictionary response=result(false,"这次确认已经失效，请取消后重新选择保存。");
    response[k_.code]="save_confirmation_expired";return response;
  }
  std::string contents;
  if(!read_save_contents(save_path_,&contents)||contents!=pending_save_contents_){
    cancel_pending_save();Dictionary response=result(false,"上次记录在确认期间发生了变化。请取消后重新选择保存。");
    response[k_.code]="save_confirmation_expired";return response;
  }
  return commit_save();
}
void TideGameBridge::cancel_pending_save(){
  pending_save_token_=0;pending_save_contents_.clear();
}
Dictionary TideGameBridge::load_game(){
  museum_close();joja_close();hall_close();geode_open_=false;journal_epoch_=0;journal_event_seq_=0;
  if(save_path_.empty())return result(false,"存档目录还没有准备好。");
  std::string before;
  if(!read_save_contents(save_path_,&before))return result(false,"记录不存在或无法读取，当前生活和原文件都已保留。");
  std::string legacy_backup;
  tide::World candidate;tide::LayoutLoadReport layout_report;
  if(!candidate.Load(save_path_,&layout_report)){
    Dictionary failed=result(false,"存档无法安全读取或迁移，当前进度和原文件已保留。");
    failed[k_.layout_code]=str(tide::LayoutLoadCodeName(layout_report.code));return failed;
  }
  if((layout_report.code==tide::LayoutLoadCode::Migrated||layout_report.sourceLayout!=layout_report.destinationLayout||
      layout_report.actorRepositioned||layout_report.movedEntities>0)
      &&!preserve_migrated_save(save_path_,before,&legacy_backup))
    return result(false,"无法安全备份旧布局记录；当前生活和原文件已保留。");
  if(!supported_scene(candidate.scene)||(candidate.scene==Scene::Mine&&candidate.mineKind!=tide::MineKind::Town)||(candidate.scene==Scene::Skull&&candidate.mineKind!=tide::MineKind::Skull))return result(false,"这个存档位于尚未重建的场景或矿洞类型不匹配。请在旧版回到主街后另存副本。");
  bool recovered_position=layout_report.actorRepositioned;
  const Vector2 saved_position=vec(candidate.player);
  if(candidate.CanWalk(candidate.player)&&!walkable_in(candidate,saved_position)) {
    // New solid bases did not exist in old saves. Recover only those positions,
    // never tides/boats/unsupported terrain. Search the candidate World before
    // committing it so an unrecoverable save cannot partially replace a game.
    constexpr double radius=24;double best_distance=radius*radius+1;Vector2 safe_position;
    const int left=int(std::ceil((saved_position.x-radius)*2)),right=int(std::floor((saved_position.x+radius)*2));
    const int top=int(std::ceil((saved_position.y-radius)*2)),bottom=int(std::floor((saved_position.y+radius)*2));
    for(int y=top;y<=bottom;++y)for(int x=left;x<=right;++x) {
      const Vector2 at(x*.5,y*.5);const double distance=saved_position.distance_squared_to(at);
      if(distance>radius*radius||distance>=best_distance-1e-9)continue;
      // Leave half a unit of clearance rather than placing feet on the solid
      // edge itself. Equal distances choose top, then left, deterministically.
      if(!walkable_in(candidate,at)||building_contains(candidate,at,.5f))continue;
      safe_position=at;best_distance=distance;
    }
    if(best_distance>radius*radius)return result(false,"旧存档的位置被新建筑挡住，附近没有安全空地；当前进度已保留。");
    candidate.player={float(safe_position.x),float(safe_position.y)};recovered_position=true;
  }
  // Legacy saves allowed any of 24 inventory slots as the held slot.
  // Preserve the selected stack and all metadata while fitting the new 9-slot HUD.
  if(candidate.hotbarSel<0||candidate.hotbarSel>=tide::kInvSlots)candidate.hotbarSel=0;
  else if(candidate.hotbarSel>=tide::kHotbarSlots){std::swap(candidate.inv[0],candidate.inv[size_t(candidate.hotbarSel)]);candidate.hotbarSel=0;}
  std::string after;
  if(!read_save_contents(save_path_,&after)||before!=after)return result(false,"读取期间记录发生了变化，当前生活已保留，请重试。");
  if(candidate.fishGameId>=0 && fishing_token_sequence_==std::numeric_limits<int64_t>::max())
    return fishing_error(tide::FishingCode::InvalidArgument,"会话编号已用尽，当前生活已保留。");
  const auto fishing_recovery=candidate.RecoverFishing();
  world_=std::move(candidate);close_interaction();world_.moving=false;
  seen_toasts_.clear();
  village_walks_.reset();
  if(world_.scene==Scene::Shop || world_.scene==Scene::Overworld)
    village_walks_.cross_door(world_,[this](int i){return npc_visible(i);},true);
  invalidate_snapshot_caches();
  fishing_epoch_=fishing_epoch_==std::numeric_limits<int64_t>::max()?1:fishing_epoch_+1;
  fishing_token_=fishing_busy()?++fishing_token_sequence_:0;
  owns_save_=true;owned_save_contents_=std::move(after);cancel_pending_save();
  animal_epoch_ = animal_epoch_ == std::numeric_limits<int64_t>::max() ? 1 : animal_epoch_ + 1;
  selected_animal_area_ = selected_animal_index_ = -1;
  Dictionary loaded=result(true,recovered_position?"回来了。为避开新建筑，角色已移到最近的安全空地，物品和进度已保留。":"回来了，日子还是刚才的样子。");
  loaded[k_.layout_code]=str(tide::LayoutLoadCodeName(layout_report.code));
  loaded[k_.layout_moved_entities]=layout_report.movedEntities;
  if(!legacy_backup.empty())loaded[k_.legacy_backup_path]=str(legacy_backup);
  loaded[k_.fishing]=fishing_data();loaded[k_.fishing_result]=fishing_response(fishing_recovery);
  if(fishing_recovery.code==tide::FishingCode::Restored || fishing_recovery.code==tide::FishingCode::RecoveryCancelled){
    loaded[k_.code]=str(tide::FishingCodeName(fishing_recovery.code));
    loaded[k_.message]=String(loaded[k_.message])+" "+str(fishing_recovery.message);
  }
  return loaded;
}

Array TideGameBridge::pop_toasts() {
  Array out;
  const auto& cur = world_.toasts;
  size_t overlap = 0;
  const size_t max_overlap = std::min(seen_toasts_.size(), cur.size());
  for (size_t k = max_overlap; k > 0; --k) {
    bool match = true;
    const size_t start = seen_toasts_.size() - k;
    for (size_t j = 0; j < k; ++j) {
      if (seen_toasts_[start + j].text != cur[j].text ||
          cur[j].age + 1e-4f < seen_toasts_[start + j].age) {
        match = false;
        break;
      }
    }
    if (match) {
      overlap = k;
      break;
    }
  }
  if (overlap == cur.size() && cur.size() == seen_toasts_.size()) {
    for (size_t i = 0; i < cur.size(); ++i) seen_toasts_[i].age = cur[i].age;
    return out;
  }
  for (size_t i = overlap; i < cur.size(); ++i) {
    out.append(str(cur[i].text));
  }
  seen_toasts_.clear();
  seen_toasts_.reserve(cur.size());
  for (const auto& t : cur) seen_toasts_.push_back({t.text, t.age});
  return out;
}

Dictionary TideGameBridge::query_at(Vector2 at) const {
  Dictionary d;if(!std::isfinite(at.x)||!std::isfinite(at.y))return d;
  const auto q=query({float(at.x),float(at.y)});
  d[k_.kind]=int(q.kind);d[k_.index]=q.index;d[k_.animal_area]=q.animalArea;d[k_.title]=str(q.title);d[k_.verb]=str(display_verb(world_,q));d[k_.pos]=vec(q.pos);d[k_.radius]=q.radius;return d;
}
Array TideGameBridge::path_to(Vector2 goal) const {
  Array path;if(!std::isfinite(goal.x)||!std::isfinite(goal.y)||!std::isfinite(world_.player.x)||!std::isfinite(world_.player.y))return path;
  const Vector2 player_pos=vec(world_.player);
  // Never take a shortcut across a temporary sandbar between two
  // all-tide destinations. Geometry clamps the water to the sea wall.
  // Put its base beyond the map so even a local inlet is covered, while
  // retaining raised walkways, bridges and real storm closures. Apply
  // the same rule during the search, final approach and path smoothing.
  const auto& coast=tide::Geometry(world_.layoutId);
  const float covered=coast.bounds.bottom;
  auto fixed_ground=[&](Vector2 p) {
    return p.y>=coast.dikeTop || tide::GeometryWalkable(world_.layoutId,world_.scene,
        {float(p.x),float(p.y)},world_.forecast.weather,false,covered,world_.seed);
  };
  const bool stay_dry=world_.layoutId==tide::LayoutId::Coastal &&
      world_.scene==Scene::Overworld && !world_.inBoat &&
      fixed_ground(player_pos) && fixed_ground(goal);
  auto route_cell=[&](Vector2 p) {
    return (!stay_dry || fixed_ground(p)) && can_walk(p);
  };
  auto route_segment=[&](Vector2 a,Vector2 b) {
    if(!stay_dry || std::min(a.y,b.y)>=coast.dikeTop) return can_traverse(a,b);
    return tide::GeometryCanTraverse(world_.layoutId,world_.scene,
        {float(a.x),float(a.y)},{float(b.x),float(b.y)},world_.forecast.weather,
        false,covered,world_.seed);
  };
  if(std::hypot(double(goal.x)-double(player_pos.x),double(goal.y)-double(player_pos.y))<4.0&&route_segment(player_pos,goal)){path.append(goal);return path;}
  const int width=world_.scene==Scene::Overworld?80:20, height=world_.scene==Scene::Overworld?45:13;
  const int n=width*height;
  auto point=[&](int i){return Vector2((i%width)*8+4,(i/width)*8+4);};
  if(world_.player.x<0.f||world_.player.y<0.f)return path;
  const double sx_f=std::floor(double(world_.player.x)/8.0),sy_f=std::floor(double(world_.player.y)/8.0);
  if(sx_f<0.0||sy_f<0.0||sx_f>=double(width)||sy_f>=double(height))return path;
  const int sx=int(sx_f),sy=int(sy_f);
  if(double(goal.x)<-14.0||double(goal.x)>double(width*8)+14.0||double(goal.y)<-14.0||double(goal.y)>double(height*8)+14.0)return path;
  const int gx=std::clamp(int(std::floor(std::clamp(double(goal.x)/8.0,0.0,double(width-1)))),0,width-1);
  const int gy=std::clamp(int(std::floor(std::clamp(double(goal.y)/8.0,0.0,double(height-1)))),0,height-1);
  auto heuristic=[&](int x,int y)->int{
    const int dx=std::abs(x-gx),dy=std::abs(y-gy);
    return 100*(dx+dy)+(141-200)*std::min(dx,dy);
  };
  constexpr int kMaxCells=80*45;
  std::array<int,kMaxCells> previous;
  std::array<int,kMaxCells> g_score;
  std::array<uint8_t,kMaxCells> closed;
  std::array<uint8_t,kMaxCells> walk_cache;
  std::fill_n(previous.begin(),n,-1);
  std::fill_n(g_score.begin(),n,std::numeric_limits<int>::max());
  std::fill_n(closed.begin(),n,uint8_t(0));
  std::fill_n(walk_cache.begin(),n,uint8_t(0));
  auto cell_walkable=[&](int idx)->bool{
    uint8_t& c=walk_cache[size_t(idx)];
    if(c==0)c=route_cell(point(idx))?2:1;
    return c==2;
  };
  struct OpenNode { int f; int g; int cell; };
  struct OpenCmp {
    bool operator()(const OpenNode& a,const OpenNode& b) const {
      if(a.f!=b.f)return a.f>b.f;
      return a.g<b.g;
    }
  };
  std::vector<OpenNode> open_storage;
  open_storage.reserve(size_t(n));
  std::priority_queue<OpenNode,std::vector<OpenNode>,OpenCmp> open(OpenCmp{},std::move(open_storage));
  const int start=sy*width+sx;
  previous[size_t(start)]=start;
  g_score[size_t(start)]=0;
  open.push({heuristic(sx,sy),0,start});
  int best=start;float distance=point(start).distance_squared_to(goal);
  const int directions[8][2]={{1,0},{-1,0},{0,1},{0,-1},{1,1},{1,-1},{-1,1},{-1,-1}};
  while(!open.empty()){
    const int current=open.top().cell;open.pop();
    if(closed[size_t(current)])continue;
    closed[size_t(current)]=1;
    const Vector2 current_pt=point(current);
    const Vector2 current_from=current==start?player_pos:current_pt;
    const float d=current_pt.distance_squared_to(goal);
    if(d<distance){best=current;distance=d;}
    if(d<64&&route_segment(current_from,goal)){best=current;distance=d;break;}
    const int cx=current%width,cy=current/width;
    const int cur_g=g_score[size_t(current)];
    for(const auto& direction:directions){
      const int x=cx+direction[0],y=cy+direction[1];
      if(x<0||y<0||x>=width||y>=height)continue;
      const int next=y*width+x;
      if(closed[size_t(next)])continue;
      const bool diag=direction[0]!=0&&direction[1]!=0;
      const int tentative_g=cur_g+(diag?141:100);
      if(tentative_g>=g_score[size_t(next)])continue;
      if(!cell_walkable(next))continue;
      if(diag&&(!cell_walkable(cy*width+x)||!cell_walkable(y*width+cx)))continue;
      if(!route_segment(current_from,point(next)))continue;
      previous[size_t(next)]=current;
      g_score[size_t(next)]=tentative_g;
      open.push({tentative_g+heuristic(x,y),tentative_g,next});
    }
  }
  if(distance>18*18)return path;
  std::vector<int> reverse;for(int i=best;i!=start;i=previous[size_t(i)])reverse.push_back(i);
  std::vector<Vector2> points;points.reserve(reverse.size()+1);
  for(auto i=reverse.rbegin();i!=reverse.rend();++i)points.push_back(point(*i));
  const Vector2 last=points.empty()?player_pos:points.back();
  if(distance<64&&route_segment(last,goal))points.push_back(goal);
  // Keep only visible turns. Clear ground should produce a straight walk,
  // while every retained segment obeys the same swept collision as keyboard input.
  Vector2 from=player_pos;size_t first=0;
  while(first<points.size()) {
    size_t furthest=first;
    // Bound segment length for callers that make a bounded number of movement
    // attempts per waypoint, including the existing native bridge clients.
    for(size_t i=points.size();i>first;--i)if(from.distance_to(points[i-1])<=64&&route_segment(from,points[i-1])){furthest=i-1;break;}
    path.append(points[furthest]);from=points[furthest];first=furthest+1;
  }
  return path;
}
Array TideGameBridge::recipe_list() const {
  Array list;
  int count=0;
  const auto* recipes=tide::Recipes(&count);
  list.resize(count);
  for(int i=0;i<count;++i) {
    const auto& r=recipes[i];
    const auto plan=world_.PlanCooking(i);
    const auto food=world_.FoodFor(r.result);
    Dictionary d;
    d[k_.index]=i;
    d[k_.name]=str(r.name);
    d[k_.desc]=str(r.desc);
    d[k_.item_id]=int(r.result);
    d[k_.item_name]=item_name_str(r.result);
    d[k_.icon]=item_icon(r.result);
    d[k_.available]=plan.available;
    d[k_.reason]=str(plan.reason);
    d[k_.owned_count]=world_.CountItem(r.result);
    d[k_.stamina]=food.stamina;
    d[k_.hp]=food.hp;
    d[k_.food_buff]=int(food.buff);
    d[k_.food_buff_name]=str_cache_.buffs[size_t(food.buff)];
    d[k_.food_buff_days]=food.days;
    d["grandma"]=r.grandma;
    d["made"]=world_.HasCookedRecipe(i);
    if(r.result==ItemId::RiceWine) d["charges"]=world_.wineJarsLeft;
    if(r.result==ItemId::Tea) d["limit"]=tide::kMaxTea;
    Array ingredients;
    String need;
    for(int j=0;j<plan.ingredientCount;++j) {
      const auto& item=plan.ingredients[j];
      Dictionary row;
      row[k_.item_id]=int(item.item);
      row[k_.name]=item_name_str(item.item);
      row[k_.icon]=item_icon(item.item);
      row[k_.owned_count]=item.owned;
      row[k_.count]=item.required;
      row["starred"]=item.starred;
      row[k_.quality_name]=quality_name_str(item.highestQuality);
      ingredients.append(row);
      need+=item_name_str(item.item)+" "+String::num_int64(item.owned)+"/"+String::num_int64(item.required)+"  ";
    }
    d["ingredients"]=ingredients;
    d[k_.need]=need;
    list[i]=d;
  }
  return list;
}
Dictionary TideGameBridge::cook(int64_t index){
  const auto before=world_.secretNotes;
  if(fishing_busy())return append_note_results(fishing_error(tide::FishingCode::Busy,"先完成或取消这一杆。"),before);
  int count=0;tide::Recipes(&count);
  if(index<0||index>=count)return append_note_results(result(false,"没有这份配方。"),before);
  if(world_.scene!=Scene::Home||tide::Dist(world_.player,tide::InteriorStove().pos)>18)return append_note_results(result(false,"请先走到家里的灶台旁。"),before);
  std::string message;const bool ok=world_.TryCook(int(index),&message);return append_note_results(result(ok,message),before,ok?13:-1);
}
Array TideGameBridge::craft_list() const {
  Array list;int count=0;const auto* recipes=tide::CraftRecipes(&count);
  for(int i=0;i<count;++i){
    const auto& r=recipes[i];Dictionary d;String need;bool available=true;
    d[k_.index]=i;d[k_.name]=str(r.name);d[k_.desc]=str(r.desc);d[k_.icon]=item_icon(r.result);
    for(int j=0;j<3;++j){
      if(r.need[j]==ItemId::None||r.qty[j]<=0)continue;
      bool first=true;int required=0;
      for(int m=0;m<3;++m){
        if(m<j&&r.need[m]==r.need[j]&&r.qty[m]>0)first=false;
        if(r.need[m]==r.need[j]&&r.qty[m]>0)required+=r.qty[m];
      }
      if(!first)continue;
      const int have=world_.CountItem(r.need[j]);if(have<required)available=false;
      need+=item_name_str(r.need[j])+" "+String::num_int64(have)+"/"+String::num_int64(required)+"  ";
    }
    d[k_.need]=need;d[k_.available]=available;list.append(d);
  }return list;
}
Dictionary TideGameBridge::craft(int64_t index){
  const auto before=world_.secretNotes;
  if(fishing_busy())return append_note_results(fishing_error(tide::FishingCode::Busy,"先完成或取消这一杆。"),before);
  int count=0;tide::CraftRecipes(&count);
  if(index<0||index>=count)return append_note_results(result(false,"没有这道工序。"),before);
  if(world_.scene!=Scene::Home||tide::Dist(world_.player,tide::InteriorCraft().pos)>18)return append_note_results(result(false,"请先走到家里的工作台旁。"),before);
  std::string message;const bool ok=world_.TryCraftIndex(int(index),&message);return append_note_results(result(ok,message),before,ok?14:-1);
}
Dictionary TideGameBridge::seed_cart() const {
  Dictionary data;const auto offer=world_.CartSeedOffer();
  data[k_.name]=item_name_str(offer);data[k_.icon]=item_icon(offer);data[k_.price]=tide::World::kCartSeedPrice;
  data[k_.can_buy]=tide::IsTravelCartDay(world_.clock.day)&&world_.money>=tide::World::kCartSeedPrice&&world_.CanAddItem(offer,1,world_.AbsDay(),0);
  Array varieties;
  for(int c=1;c<int(tide::CropId::COUNT);++c){
    const auto crop=static_cast<tide::CropId>(c);
    if(crop==tide::CropId::Ancient||crop==tide::CropId::Starfruit)continue;
    if(tide::CropAnySeason(crop)||tide::CropSeasonOf(crop)!=tide::GetSeason(world_.clock.day))continue;
    Dictionary row;row[k_.crop]=c;row[k_.name]=crop_name_str(crop);row[k_.icon]=2000+c;
    row[k_.owned]=world_.CountItem(tide::CropSeedOf(crop));row[k_.days]=world_.GrowNeed(crop);varieties.append(row);
  }
  data[k_.varieties]=varieties;return data;
}
Dictionary TideGameBridge::fishing_supply_offers() const {
  using C=tide::FishingSupplyCode;
  Dictionary data;Array offers;
  const bool target=query(world_.player).kind==InteractKind::TravelCart;
  C context=world_.FishingSupplyStatus(0,tide::kFishingSupplyRevision);
  if(context!=C::Busy && !target)context=C::InvalidContext;
  const bool available=context!=C::Busy && context!=C::InvalidContext;
  data[k_.ok]=true;data[k_.available]=available;data[k_.revision]=tide::kFishingSupplyRevision;
  data[k_.message]=available?String(""):str(supply_message(context));
  for(int id=0;id<3;++id){
    tide::FishingSupplyOffer offer{};tide::World::FishingSupplyOfferFor(id,&offer);
    C status=available?world_.FishingSupplyStatus(id,tide::kFishingSupplyRevision):context;
    Dictionary row;row[k_.offer_id]=id;row[k_.item_id]=int(offer.item);row[k_.name]=item_name_str(offer.item);
    row[k_.description]=str(tide::GetItem(offer.item).desc);
    row[k_.price]=offer.price;row[k_.owned]=world_.CountItem(offer.item);row[k_.can_buy]=status==C::Purchased;
    row[k_.reason]=status==C::Purchased?String(""):str(supply_code(status));
    row[k_.reason_message]=status==C::Purchased?String(""):str(supply_message(status));
    row[k_.icon]=item_icon(offer.item);offers.append(row);
  }
  data[k_.offers]=offers;return data;
}
Dictionary TideGameBridge::buy_fishing_supply(int64_t offer_id,int64_t revision){
  using C=tide::FishingSupplyCode;
  C status=fishing_busy()?C::Busy:world_.FishingSupplyStatus(offer_id,revision);
  if(status!=C::InvalidOffer && status!=C::StaleRevision && status!=C::Busy &&
     query(world_.player).kind!=InteractKind::TravelCart)status=C::InvalidContext;
  if(status==C::Purchased)status=world_.BuyFishingSupply(offer_id,revision);
  tide::FishingSupplyOffer offer{};const bool known=tide::World::FishingSupplyOfferFor(offer_id,&offer);
  Dictionary result;result[k_.ok]=status==C::Purchased;result[k_.code]=str(supply_code(status));
  result[k_.message]=str(supply_message(status));result[k_.offer_id]=offer_id;
  result[k_.spent]=(status==C::Purchased&&known)?offer.price:0;result[k_.added]=status==C::Purchased?1:0;
  return result;
}
Dictionary TideGameBridge::buy_seed(){
  if(fishing_busy())return fishing_error(tide::FishingCode::Busy,"先完成或取消这一杆。");
  const auto p=tide::TravelCartPlace(world_.layoutId);
  if(world_.scene!=Scene::Overworld||!tide::IsTravelCartDay(world_.clock.day)||tide::Dist(world_.player,p.pos)>p.radius)
    return result(false,"等货郎到访时，到堤坝东侧的种苗担前看看。");
  const auto offer=world_.CartSeedOffer();
  if(world_.money<tide::World::kCartSeedPrice)return result(false,"零钱不够，先收些东西卖吧。");
  if(!world_.CanAddItem(offer,1,world_.AbsDay(),0))return result(false,"竹筐满了，先留一格给种苗。");
  return result(true,world_.Act({InteractKind::TravelCart,p.pos,p.radius,"","",0},nullptr));
}
Dictionary TideGameBridge::elevator_data() const {
  const int reached=tide::HasFlag(world_.flags,tide::Flag::HasElevator)
                        ?std::max(world_.mineElevator,10)
                        :world_.mineElevator;
  Dictionary data;data[k_.reached]=reached;data[k_.available]=reached>=5;Array floors;
  for(int floor=0;floor<=std::min(tide::kMineTownFloors,reached);++floor){
    if(floor>1&&floor%5!=0)continue;
    Dictionary row;row[k_.floor]=floor;row[k_.name]=floor==0?str("地面出口"):str("第 ")+String::num_int64(floor)+str(" 层");floors.append(row);
  }data[k_.floors]=floors;return data;
}
Dictionary TideGameBridge::take_elevator(int64_t floor) {
  const auto before=world_.secretNotes;const Scene origin=world_.scene;
  if(fishing_busy())return append_note_results(fishing_error(tide::FishingCode::Busy,"先完成或取消这一杆。"),before);
  if(floor<0||floor>tide::kMineTownFloors)return append_note_results(result(false,"没有这一层。"),before);
  std::string message;const bool ok=world_.TryTakeMineElevator(int(floor),&message);
  if(ok){close_interaction();world_.mineAttackCooldown=0;}
  return append_note_results(result(ok,message),before,ok&&floor==0&&origin==Scene::Mine&&world_.scene!=Scene::Mine?21:-1);
}
Dictionary TideGameBridge::equip_slot(int64_t slot) {
  if(fishing_busy())return fishing_error(tide::FishingCode::Busy,"先完成或取消这一杆。");
  if(slot<0||slot>=tide::kInvSlots||world_.inv[size_t(slot)].count<=0||!equipable(world_.inv[size_t(slot)].id))return result(false,"这一件不能装备。");
  const int prev_hotbar=world_.hotbarSel;
  const bool swapped=slot>=tide::kHotbarSlots;
  const int dst=swapped?std::clamp(world_.hotbarSel,0,tide::kHotbarSlots-1):int(slot);
  world_.hotbarSel=dst;
  if(swapped)std::swap(world_.inv[size_t(slot)],world_.inv[size_t(dst)]);
  std::string message;const bool ok=world_.TryEquipSelected(&message);
  if(!ok){
    if(swapped)std::swap(world_.inv[size_t(slot)],world_.inv[size_t(dst)]);
    world_.hotbarSel=prev_hotbar;
  }
  return result(ok,message);
}
Dictionary TideGameBridge::eat_slot(int64_t slot) {
  if(fishing_busy())return fishing_error(tide::FishingCode::Busy,"先完成或取消这一杆。");
  if (slot < 0 || slot >= tide::kInvSlots) return result(false, "这一格不能食用。");
  const float before_stamina = world_.stamina, before_hp = world_.hp;
  const auto previous_buff = world_.foodBuff;
  const int previous_days = world_.foodBuffDays;
  std::string message;
  const bool ok = world_.TryEatSlot(int(slot), &message);
  Dictionary d = result(ok, message);
  d[k_.kind] = "eat";
  d[k_.stamina_gain] = int(std::round(std::max(0.0f, world_.stamina - before_stamina)));
  d["hp_gain"] = int(std::round(std::max(0.0f, world_.hp - before_hp)));
  const size_t buff_idx = static_cast<size_t>(world_.foodBuff);
  d[k_.buff_name] = buff_idx < str_cache_.buffs.size() ? str_cache_.buffs[buff_idx] : str(buff_name(world_.foodBuff));
  d[k_.buff_applied] = ok && (world_.foodBuff != previous_buff || world_.foodBuffDays > previous_days);
  return d;
}
Array TideGameBridge::quest_list() const {
  Array list;for(int i=0;i<int(world_.quests.size());++i){const auto& q=world_.quests[i];if(q.kind==tide::QuestKind::None)continue;Dictionary d;d[k_.index]=i;d[k_.name]=str(tide::QuestKindName(q.kind))+str(" · ")+npc_name_str(q.from);d[k_.accepted]=q.accepted;d[k_.completed]=q.completed;d[k_.reward]=q.reward;
    d[k_.detail]=q.item==ItemId::None?str("去和")+npc_name_str(q.talkTo)+str("说一声，交谈后自动记下。"):item_name_str(q.item)+" "+String::num_int64(world_.CountItem(q.item))+"/"+String::num_int64(q.qty)+str("，备齐后到告示板交付。");
    d[k_.story]=q.kind==tide::QuestKind::Story;list.append(d);
  }return list;
}
Dictionary TideGameBridge::journal_data() const {
  Dictionary book;Array pages,people;
  Dictionary letter;letter[k_.content_key]="letter:intro";letter[k_.title]=str("外婆的信");letter[k_.body]=str(tide::IntroLetter());letter[k_.unlocked]=true;pages.append(letter);
  int count=0;const auto* source=tide::JournalPages(&count);int unlocked=0;
  for(int i=0;i<count;++i){
    const bool open=source[i].startUnlocked||tide::HasFlag(world_.flags,source[i].unlock);
    Dictionary page;page[k_.content_key]=String("journal:")+String::num_int64(i);page[k_.title]=open?str(source[i].title):str("尚未翻到的一页");
    page[k_.body]=open?str(source[i].body):str("有些话，要在潮水和乡邻之间慢慢听懂。去赶一次海、认识一位乡邻，手账就会展开新的一页。");
    page[k_.unlocked]=open;pages.append(page);if(open)++unlocked;
  }
  for(int i=0;i<tide::kMineStoryCount;++i){
    const bool open=(world_.mineStorySeen&(1u<<i))!=0;
    Dictionary page;page[k_.kind]="mine_story";page[k_.story_id]=i;page[k_.content_key]=String("mine_story:")+String::num_int64(i);
    page[k_.title]=str(open?tide::MineStoryTitle(i):"尚未翻到的一页");
    page[k_.body]=str(open?tide::MineStoryText(i):"沿着潮窟的灯火走，新的见闻会留在这里。");
    page[k_.unlocked]=open;pages.append(page);if(open)++unlocked;
  }
  for(const auto& n:world_.npcs){
    const int dedicated=tide::DedicatedHeartIndex(n.id);
    const bool knownDedicated=dedicated>=0&&world_.dedicatedHeartDelivered[dedicated]!=0;
    if(!n.met&&!knownDedicated)continue;
    Dictionary person;person[k_.id]=int(n.id);person[k_.name]=npc_name_str(n.id);person[k_.role]=npc_role_str(n.id);
    person[k_.relation]=n.relation;person[k_.hearts]=tide::HeartsOf(n.relation);
    person[k_.can_marry]=tide::CanMarry(n.id);
    person[k_.gifts_left]=std::max(0,tide::kGiftsPerWeek-(n.giftWeek==world_.AbsDay()/7?n.giftsThisWeek:0));
    const int birthday=tide::NpcBirthdayDay(n.id);person[k_.birthday]=season_name_str(tide::GetSeason(birthday))+String::num_int64(tide::SeasonDayOf(birthday))+str("日");
    Array memories;const int marks[]={2,4,6,8,10,12};
    const uint8_t delivered=dedicated>=0?world_.dedicatedHeartDelivered[dedicated]:n.heartSeen;
    for(int i=0;i<6;++i)if((delivered&(1u<<i))!=0){
      Dictionary memory;memory[k_.hearts]=marks[i];memory[k_.text]=str(tide::HeartEventText(n.id,marks[i]));
      if(dedicated>=0){memory[k_.revision]=1;memory[k_.content_key]=String("heart:")+String::num_int64(int(n.id))+":"+String::num_int64(marks[i])+":1";}
      memories.append(memory);
    }
    person[k_.memories]=memories;people.append(person);
  }
  Dictionary archive;archive[k_.present]=world_.hasLegacyHeartArchive;
  archive[k_.original_npc]=int(world_.legacyHeartArchiveNpc);archive[k_.text]=str(world_.legacyHeartArchiveText);
  book[k_.legacy_heart_archive]=archive;
  const bool archivePage=world_.hasLegacyHeartArchive&&!world_.legacyHeartArchiveText.empty();
  if(archivePage){Dictionary page;page[k_.kind]="legacy_heart_archive";page[k_.content_key]="legacy_heart_archive";page[k_.title]=str("旧记录");page[k_.body]=str(world_.legacyHeartArchiveText);page[k_.unlocked]=true;pages.append(page);++unlocked;}
  int collection_unlocked=0;
  for(size_t i=0;i<world_.lostBooks.size();++i){
    const bool open=world_.lostBooks[i]!=0;Dictionary page;
    page[k_.kind]="lost_book";page[k_.book_id]=int(i);page[k_.content_key]=String("lost_book:")+String::num_int64(i);page[k_.unlocked]=open;
    page[k_.title]=open?str(tide::LostBookReadingTitle(int(i))):str("尚未发现的书页 ")+String::num_int64(i+1);
    page[k_.body]=open?str(tide::LostBookReadingText(int(i))):str("每捐赠五件标本可发现一页。");
    if(open)++collection_unlocked;
    pages.append(page);
  }
  book[k_.collection_unlocked]=collection_unlocked;book[k_.collection_total]=int(world_.lostBooks.size());
  int notes_unlocked=0;
  for(size_t i=0;i<world_.secretNotes.size();++i){
    const bool open=world_.secretNotes[i]!=0;Dictionary page;
    page[k_.kind]="secret_note";page[k_.note_id]=int(i);page[k_.content_key]=String("secret_note:")+String::num_int64(i);page[k_.unlocked]=open;
    page[k_.title]=open?str(tide::SecretNoteReadingTitle(int(i))):str("尚未发现的纸条 ")+String::num_int64(i+1);
    page[k_.body]=open?str(tide::SecretNoteReadingText(int(i))):str("探索潮窟和深穴时，可能发现纸条。");
    if(open)++notes_unlocked;
    pages.append(page);
  }
  book[k_.notes_unlocked]=notes_unlocked;book[k_.notes_total]=int(world_.secretNotes.size());
  book[k_.pages]=pages;book[k_.unlocked]=unlocked;book[k_.total]=count+tide::kMineStoryCount+(archivePage?1:0);book[k_.people]=people;
  book[k_.quests]=quest_list();book[k_.story_stage]=world_.storyStage;
  const char* chapters[]={"回村的问候","留一颗海星","矿石与潮声","把日子交给潮水"};
  book[k_.chapter]=str(chapters[std::clamp(world_.storyStage,0,3)]);
  return book;
}
Dictionary TideGameBridge::night_watch() const {
  Dictionary d=result(!fishing_busy(),"");
  d["at_seat"]=tide::night::AtTelescope(world_);
  d["outdoors"]=world_.scene==Scene::Overworld && !world_.inBoat;
  d["evening"]=tide::night::Tonight(world_);
  d["seat"]=vec(tide::DikeSit(world_.layoutId).pos);
  d["season"]=int(tide::GetSeason(world_.clock.day));
  d["day"]=world_.AbsDay();
  d["minute"]=int(world_.clock.minute);
  d["start_minute"]=tide::night::afterDusk;
  d["pending_shard"]=world_.HasPendingMeteorShard();
  Array pages;
  for(int i=0;i<int(tide::night::pages.size());++i){
    Dictionary row;
    row["recorded"]=tide::night::Recorded(world_,tide::night::pages[i]);
    row["season_open"]=tide::night::InSeason(world_,i);
    pages.append(row);
  }
  d["pages"]=pages;
  return d;
}

Dictionary TideGameBridge::night_clue() const {
  Dictionary d;
  const auto& cue=tide::night::pages[scope_.page].clues[scope_.next];
  d["step"]=scope_.next;
  d["clue"]=str(cue.line);
  d["hint"]=int(cue.where); // optional, explicit guide in the finder
  d["page"]=scope_.page;
  d["token"]=scope_.token;
  return d;
}

Dictionary TideGameBridge::begin_night_watch(int64_t page) {
  if(fishing_busy() || scope_sequence_==std::numeric_limits<int64_t>::max() ||
     !scope_.open(world_,scope_sequence_+1,page))
    return result(false,"入夜后坐到堤上，选一页还没看过的夜景。");
  ++scope_sequence_;
  Dictionary d=night_clue();
  d["ok"]=true;
  return d;
}

Dictionary TideGameBridge::watch_bearing(int64_t token,int64_t step,int64_t bearing) {
  using tide::night::Result;
  const Result outcome=fishing_busy()?Result::Stale:scope_.look(world_,token,step,bearing);
  if(outcome==Result::Stale) {
    Dictionary d=result(false,"镜子已经收起来了。重新架好再看吧。");
    d["code"]="stale";
    return d;
  }
  if(outcome==Result::Finished){
    Dictionary d=result(true,"");
    d["code"]="seen";
    d["book"]=night_watch();
    return d;
  }
  Dictionary d=night_clue();
  d["code"]=outcome==Result::Found?"found":"miss";
  d["ok"]=outcome==Result::Found;
  return d;
}

Dictionary TideGameBridge::journal_begin() {
  Dictionary d;d[k_.ok]=false;d[k_.code]="wrong_context";d[k_.epoch]=0;d[k_.note_observations]=Array();d[k_.new_notes]=Array();
  if(fishing_busy()||!supported_scene(world_.scene)||journal_epoch_sequence_==std::numeric_limits<int64_t>::max())return d;
  journal_epoch_=++journal_epoch_sequence_;journal_event_seq_=0;journal_scene_=world_.scene;
  d[k_.ok]=true;d[k_.code]="ok";d[k_.epoch]=journal_epoch_;return d;
}
Dictionary TideGameBridge::journal_end(int64_t epoch) {
  Dictionary d;d[k_.ok]=false;d[k_.code]="wrong_context";d[k_.note_observations]=Array();d[k_.new_notes]=Array();
  if(epoch<=0||epoch!=journal_epoch_)return d;
  journal_epoch_=0;journal_event_seq_=0;d[k_.ok]=true;d[k_.code]="ok";return d;
}
bool TideGameBridge::journal_page_unlocked(const String& content_key) const {
  const CharString utf8=content_key.utf8();
  const auto utf8_len=utf8.length();
  const std::string key=utf8_len>0?std::string(utf8.get_data(),static_cast<size_t>(utf8_len)):std::string{};
  if(key=="letter:intro")return true;
  if(key=="legacy_heart_archive")return world_.hasLegacyHeartArchive&&!world_.legacyHeartArchiveText.empty();
  int idx=-1;
  if(parse_nonneg_int_suffix(key,"journal:",8,&idx)){
    int count=0;const auto* source=tide::JournalPages(&count);
    return idx>=0&&idx<count&&(source[idx].startUnlocked||tide::HasFlag(world_.flags,source[idx].unlock));
  }
  if(parse_nonneg_int_suffix(key,"mine_story:",11,&idx)){
    return idx>=0&&idx<tide::kMineStoryCount&&(world_.mineStorySeen&(1u<<idx))!=0;
  }
  if(parse_nonneg_int_suffix(key,"lost_book:",10,&idx)){
    return idx>=0&&idx<int(world_.lostBooks.size())&&world_.lostBooks[size_t(idx)]!=0;
  }
  if(parse_nonneg_int_suffix(key,"secret_note:",12,&idx)){
    return idx>=0&&idx<int(world_.secretNotes.size())&&world_.secretNotes[size_t(idx)]!=0;
  }
  return false;
}
Dictionary TideGameBridge::journal_read_explicit(const String& content_key,int64_t epoch,int64_t event_seq) {
  Dictionary d;d[k_.ok]=false;d[k_.code]="wrong_context";d[k_.note_observations]=Array();d[k_.new_notes]=Array();
  if(fishing_busy()||epoch<=0||epoch!=journal_epoch_||world_.scene!=journal_scene_)return d;
  if(event_seq<=0||event_seq<=journal_event_seq_){d[k_.code]="replayed";return d;}
  journal_event_seq_=event_seq;
  if(!journal_page_unlocked(content_key)){d[k_.code]="invalid_page";return d;}
  d[k_.ok]=true;d[k_.code]="no_observation";
  if(content_key=="journal:14"&&world_.secretNotes[7]){Dictionary observation;observation[k_.note_id]=7;observation[k_.content_key]="secret_note:7";observation[k_.title]=str(tide::SecretNoteReadingTitle(7));observation[k_.text]=str(tide::SecretNoteReadingObservation(7));Array observations;observations.append(observation);d[k_.note_observations]=observations;d[k_.code]="observed";}
  return d;
}
Dictionary TideGameBridge::quest_action(int64_t index){
  if(fishing_busy())return fishing_error(tide::FishingCode::Busy,"先完成或取消这一杆。");
  if(index<0||index>=int64_t(world_.quests.size()))return result(false,"没有这张委托。");
  if(world_.scene!=Scene::Overworld||tide::Dist(world_.player,tide::QuestBoardPlace(world_.layoutId).pos)>20)return result(false,"请到主街的告示板前查看委托。");
  std::string message;const bool ok=world_.quests[size_t(index)].accepted?world_.TryTurnInQuest(int(index),&message):world_.TryAcceptQuest(int(index),&message);return result(ok,message);
}
