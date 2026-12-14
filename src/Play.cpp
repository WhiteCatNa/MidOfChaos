#include "Catalog.hpp"
#include "Dishbook.hpp"
#include "World.hpp"

#include <array>
#include <cstdio>
#include <cstring>
#include <vector>

namespace tide {
namespace {

constexpr ItemInfo kNamedExtra[] = {
    {ItemId::DuckEgg, "鸭蛋", "鸭窝里捡的。", 12},
    {ItemId::BrownEgg, "褐蛋", "褐鸡下的。", 10},
    {ItemId::VoidEgg, "虚空蛋", "颜色不对。", 40},
    {ItemId::DinoEgg, "恐龙蛋", "还能孵。", 80},
    {ItemId::RabbitFoot, "兔脚", "毛还是温的。", 36},
    {ItemId::Truffle, "松露", "猪拱出来的。", 50},
    {ItemId::Mayo, "蛋黄酱", "搅拌出来的。", 40},
    {ItemId::Cheese, "奶酪", "奶结成块。", 28},
    {ItemId::Cloth, "布", "羊毛织的。", 36},
    {ItemId::Honey, "蜂蜜", "蜂箱里刮的。", 20},
    {ItemId::MapleSyrup, "枫糖浆", "树液熬的。", 18},
    {ItemId::OakResin, "橡树树脂", "碗里结的。", 16},
    {ItemId::PineTar, "松焦油", "有一点苦。", 16},
    {ItemId::Caviar, "鱼子酱", "塘里刮了再腌。", 40},
    {ItemId::Mushroom, "蘑菇", "箱里或洞里。", 14},
    {ItemId::Wine, "果酒", "酿酒桶里出来的。", 120},
    {ItemId::Jam, "果酱", "制罐机里煮的。", 95},
    {ItemId::FertilizerFine, "优质肥", "品质会高一档。", 20},
    {ItemId::FertilizerBest, "高级肥", "砗磲星也有机会。", 40},
    {ItemId::SpeedGro, "生长激素", "少长一天。", 24},
    {ItemId::SprinklerFine, "优质潮灌", "浇周围一圈。", 160},
    {ItemId::SprinklerBest, "砗磲质潮灌", "浇一大片。", 320},
    {ItemId::HiveKit, "蜂箱", "旁边有花才甜。", 60},
    {ItemId::TapperKit, "树液采集器", "挂到树上。", 40},
    {ItemId::KegKit, "酿酒桶", "水果进，酒出。", 80},
    {ItemId::JarKit, "制罐机", "菜成泡菜，果成果酱。", 70},
    {ItemId::MushroomBoxKit, "蘑菇箱", "隔夜会长。", 50},
    {ItemId::IncubatorKit, "孵化器", "蛋变幼崽。", 90},
    {ItemId::AutoFeedKit, "自动喂食器", "牲口自己吃。", 120},
    {ItemId::AutoCollectKit, "自动收集器", "蛋和奶会进箱。", 140},
    {ItemId::Sword, "竹剑", "出手快。", 40},
    {ItemId::Dagger, "短匕", "短快，出手极快。", 42},
    {ItemId::Hammer, "石锤", "范围大。", 44},
    {ItemId::Sling, "弹弓", "远一点。", 28},
    {ItemId::GalaxyBlade, "潮光刃", "棱镜碎片开过光。", 0},
    {ItemId::HolyBlade, "圣剑", "潮窟深处拔出来的。", 0},
    {ItemId::ObsidianBlade, "黑曜石刃", "火山顶上打的。", 0},
    {ItemId::ShoeLeather, "皮鞋", "防御+1。", 30},
    {ItemId::ShoeTide, "潮靴", "防御+2，滩上快一点。", 60},
    {ItemId::ShoeMine, "矿靴", "防御+3，洞里稳。", 90},
    {ItemId::RingAtk, "攻戒", "出手重一点。", 80},
    {ItemId::RingDef, "守戒", "挨打轻一点。", 80},
    {ItemId::RingMagnet, "磁戒", "掉落会吸过来。", 90},
    {ItemId::RingGlow, "光戒", "潮窟里亮一圈。", 70},
    {ItemId::AncientFruit, "古代水果", "暖棚里最值钱。", 80},
    {ItemId::StarFruit, "星之果实", "吃了永久强身，也能卖好价。", 80},
    {ItemId::PrismShard, "棱镜碎片", "开光潮光刃。", 0},
    {ItemId::JojaCard, "潮贸会员卡", "用钱修镇上的东西。", 0},
    {ItemId::Walnut, "金核桃", "外岛鹦鹉认这个。", 0},
    {ItemId::Slime, "史莱姆", "黏的。", 8},
    {ItemId::SlimeEgg, "史莱姆卵", "潮沫棚里能养。", 20},
    {ItemId::SlimeBall, "史莱姆球", "打架赢来的。", 30},
    {ItemId::Trash, "垃圾", "回收机还能用。", 0},
    {ItemId::HardWood, "硬木", "林子里偶尔有。", 8},
    {ItemId::SeedAncient, "古代种子", "暖棚里种。", 30},
    {ItemId::CropAncient, "古代水果", "一季一茬。", 80},
    {ItemId::SeedStar, "星籽", "夏天的畦或暖棚里种。", 40},
    {ItemId::CropStar, "星之果实", "吃了永久强身，也能卖好价。", 80},
    {ItemId::LavaKettle, "熔岩壶", "火山河里浇灭。", 0},
    {ItemId::GoldenClockKit, "金钟", "完美度的最后一格。", 0},
    {ItemId::ParrotToken, "鹦鹉信物", "外岛传送。", 0},
    {ItemId::RecycleKit, "回收机", "垃圾变成材料。", 40},
    {ItemId::HookBarbed, "倒钩", "更容易钓到星级鱼。鱼游得更快，脱框每秒多退 4 个百分点。", 20},
    {ItemId::HookQuality, "精钩", "更容易钓到高星鱼。鱼速和脱框时的进度损失保持不变。", 40},
    {ItemId::BaitDeluxe, "精饵", "鱼更肯咬。", 8},
    {ItemId::CrabPot, "蟹笼饵", "隔天收蟹。", 6},
    {ItemId::WeaponCopper, "铜兵", "铜这一档。", 80},
    {ItemId::WeaponIron, "铁兵", "铁这一档。", 120},
    {ItemId::WeaponGold, "金兵", "金这一档。", 180},
    {ItemId::WeaponIrid, "砗磲兵", "砗磲这一档。", 280},
    {ItemId::HatStraw, "草帽", "蛋节赢来的。", 0},
};
static_assert(sizeof(kNamedExtra) / sizeof(kNamedExtra[0]) ==
                  static_cast<size_t>(ItemId::NAMED_COUNT) - static_cast<size_t>(ItemId::Pickle) - 1,
              "named extras must match ItemId");
constexpr bool NamedExtrasOrdered() {
  constexpr int kBase = static_cast<int>(ItemId::Pickle) + 1;
  for (size_t i = 0; i < sizeof(kNamedExtra) / sizeof(kNamedExtra[0]); ++i)
    if (static_cast<int>(kNamedExtra[i].id) != kBase + static_cast<int>(i)) return false;
  return true;
}
static_assert(NamedExtrasOrdered(),
              "kNamedExtra must be indexed by int(ItemId) - int(ItemId::Pickle) - 1");

struct CropRow {
  CropId id;
  Season season;
  bool any;
  bool giant;
  ItemId seed;
  ItemId harvest;
};

constexpr ItemId ExtraSeed(CropId c) {
  return static_cast<ItemId>(static_cast<int>(ItemId::SeedExtraFirst) + static_cast<int>(c) - 5);
}
constexpr ItemId ExtraHarvest(CropId c) {
  return static_cast<ItemId>(static_cast<int>(ItemId::CropExtraFirst) + static_cast<int>(c) - 5);
}

constexpr CropRow kCrops[] = {
    {CropId::Greens, Season::Spring, false, false, ItemId::SeedGreens, ItemId::CropGreens},
    {CropId::Melon, Season::Summer, false, true, ItemId::SeedMelon, ItemId::CropMelon},
    {CropId::Taro, Season::Autumn, false, false, ItemId::SeedTaro, ItemId::CropTaro},
    {CropId::Radish, Season::Winter, false, false, ItemId::SeedRadish, ItemId::CropRadish},
    {CropId::Potato, Season::Spring, false, false, ExtraSeed(CropId::Potato), ExtraHarvest(CropId::Potato)},
    {CropId::Cauli, Season::Spring, false, true, ExtraSeed(CropId::Cauli), ExtraHarvest(CropId::Cauli)},
    {CropId::Straw, Season::Spring, false, false, ExtraSeed(CropId::Straw), ExtraHarvest(CropId::Straw)},
    {CropId::Garlic, Season::Spring, false, false, ExtraSeed(CropId::Garlic), ExtraHarvest(CropId::Garlic)},
    {CropId::Bean, Season::Spring, false, false, ExtraSeed(CropId::Bean), ExtraHarvest(CropId::Bean)},
    {CropId::Kale, Season::Spring, false, false, ExtraSeed(CropId::Kale), ExtraHarvest(CropId::Kale)},
    {CropId::Blue, Season::Summer, false, false, ExtraSeed(CropId::Blue), ExtraHarvest(CropId::Blue)},
    {CropId::Tomato, Season::Summer, false, false, ExtraSeed(CropId::Tomato), ExtraHarvest(CropId::Tomato)},
    {CropId::Pepper, Season::Summer, false, false, ExtraSeed(CropId::Pepper), ExtraHarvest(CropId::Pepper)},
    {CropId::Corn, Season::Summer, false, false, ExtraSeed(CropId::Corn), ExtraHarvest(CropId::Corn)},
    {CropId::Hops, Season::Summer, false, false, ExtraSeed(CropId::Hops), ExtraHarvest(CropId::Hops)},
    {CropId::Pumpkin, Season::Autumn, false, true, ExtraSeed(CropId::Pumpkin), ExtraHarvest(CropId::Pumpkin)},
    {CropId::Yam, Season::Autumn, false, false, ExtraSeed(CropId::Yam), ExtraHarvest(CropId::Yam)},
    {CropId::Eggplant, Season::Autumn, false, false, ExtraSeed(CropId::Eggplant), ExtraHarvest(CropId::Eggplant)},
    {CropId::Cran, Season::Autumn, false, false, ExtraSeed(CropId::Cran), ExtraHarvest(CropId::Cran)},
    {CropId::Grape, Season::Autumn, false, false, ExtraSeed(CropId::Grape), ExtraHarvest(CropId::Grape)},
    {CropId::Wheat, Season::Autumn, false, false, ExtraSeed(CropId::Wheat), ExtraHarvest(CropId::Wheat)},
    {CropId::Cabbage, Season::Winter, false, false, ExtraSeed(CropId::Cabbage), ExtraHarvest(CropId::Cabbage)},
    {CropId::Leek, Season::Winter, false, false, ExtraSeed(CropId::Leek), ExtraHarvest(CropId::Leek)},
    {CropId::WinterRoot, Season::Winter, false, false, ExtraSeed(CropId::WinterRoot), ExtraHarvest(CropId::WinterRoot)},
    {CropId::CrystalFruit, Season::Winter, false, false, ExtraSeed(CropId::CrystalFruit), ExtraHarvest(CropId::CrystalFruit)},
    {CropId::SnowYam, Season::Winter, false, false, ExtraSeed(CropId::SnowYam), ExtraHarvest(CropId::SnowYam)},
    {CropId::Rice, Season::Summer, false, false, ExtraSeed(CropId::Rice), ExtraHarvest(CropId::Rice)},
    {CropId::Beet, Season::Winter, false, false, ExtraSeed(CropId::Beet), ExtraHarvest(CropId::Beet)},
    {CropId::Ancient, Season::Spring, true, false, ItemId::SeedAncient, ItemId::CropAncient},
    {CropId::Starfruit, Season::Summer, false, false, ItemId::SeedStar, ItemId::CropStar},
};
static_assert(sizeof(kCrops) / sizeof(kCrops[0]) == static_cast<size_t>(CropId::COUNT) - 1,
              "every CropId except None needs a row");
static_assert(static_cast<int>(CropId::Potato) == 5 &&
                  static_cast<int>(CropId::Beet) - static_cast<int>(CropId::Potato) + 1 == kExtraCropN &&
                  static_cast<int>(ItemId::CropExtraFirst) - static_cast<int>(ItemId::SeedExtraFirst) == kExtraCropN &&
                  static_cast<int>(ItemId::CropExtraEnd) - static_cast<int>(ItemId::CropExtraFirst) == kExtraCropN,
              "extra crop enum/item layout must stay aligned");
static_assert(static_cast<int>(ItemId::SeedRadish) - static_cast<int>(ItemId::SeedGreens) == 3 &&
                  static_cast<int>(ItemId::CropRadish) - static_cast<int>(ItemId::CropGreens) == 3,
              "base crop seeds/harvests must stay contiguous");

constexpr bool CropsOrdered() {
  for (int i = 1; i < static_cast<int>(CropId::COUNT); ++i)
    if (static_cast<int>(kCrops[i - 1].id) != i) return false;
  return true;
}
static_assert(CropsOrdered(), "kCrops must be indexed by int(CropId) - 1");

const CropRow* FindCrop(CropId c) {
  const int idx = static_cast<int>(c);
  if (idx <= 0 || idx >= static_cast<int>(CropId::COUNT)) return nullptr;
  return &kCrops[idx - 1];
}

const char* kExtraCropNames[] = {
    "土豆", "花菜", "草莓", "蒜", "豆", "芥蓝", "蓝莓", "番茄", "辣椒", "玉米",
    "酒花", "南瓜", "山药", "茄子", "蔓越莓", "葡萄", "麦", "白菜", "葱", "冬根",
    "冰晶果", "雪芋", "水稻", "甜菜",
};
static_assert(sizeof(kExtraCropNames) / sizeof(kExtraCropNames[0]) == static_cast<size_t>(kExtraCropN),
              "extra crop names");

struct FishRow {
  const char* name;
  Season season;
  int h0, h1;
  bool rain, sun;
  FishSpotKind loc;
  int diff;
  bool legend;
};

constexpr FishRow kFish[kFishSpeciesN + kLegendFishN] = {
    {"鲤", Season::Spring, 6, 20, false, false, FishSpotKind::River, 20, false},
    {"鲫", Season::Spring, 6, 18, false, false, FishSpotKind::Lake, 18, false},
    {"鲈", Season::Spring, 12, 22, false, false, FishSpotKind::Ocean, 28, false},
    {"鳀", Season::Spring, 6, 11, false, false, FishSpotKind::Ocean, 15, false},
    {"蛤鱼", Season::Spring, 18, 26, true, false, FishSpotKind::River, 35, false},
    {"沙丁", Season::Summer, 6, 19, false, true, FishSpotKind::Ocean, 16, false},
    {"鲷", Season::Summer, 10, 18, false, false, FishSpotKind::Ocean, 40, false},
    {"鳗", Season::Summer, 18, 26, true, false, FishSpotKind::Lake, 45, false},
    {"河豚", Season::Summer, 12, 16, false, true, FishSpotKind::Ocean, 70, false},
    {"鲟", Season::Summer, 6, 19, false, false, FishSpotKind::Lake, 55, false},
    {"鲑", Season::Autumn, 6, 19, false, false, FishSpotKind::River, 42, false},
    {"秋刀", Season::Autumn, 14, 20, false, false, FishSpotKind::Ocean, 30, false},
    {"鲶", Season::Autumn, 18, 26, true, false, FishSpotKind::Lake, 50, false},
    {"蟹鱼", Season::Autumn, 6, 11, false, false, FishSpotKind::Ocean, 22, false},
    {"乌鱼", Season::Autumn, 6, 22, false, false, FishSpotKind::River, 38, false},
    {"鳕", Season::Winter, 6, 19, false, false, FishSpotKind::Ocean, 33, false},
    {"冰鱼", Season::Winter, 6, 16, false, false, FishSpotKind::Lake, 48, false},
    {"雪鳕", Season::Winter, 18, 26, false, false, FishSpotKind::Ocean, 36, false},
    {"灯笼鱼", Season::Winter, 20, 26, false, false, FishSpotKind::Ocean, 60, false},
    {"霜鲈", Season::Winter, 6, 22, false, false, FishSpotKind::River, 44, false},
    {"窟鲦", Season::Spring, 0, 26, false, false, FishSpotKind::Mine, 40, false},
    {"幽灵鱼", Season::Summer, 0, 26, false, false, FishSpotKind::Mine, 65, false},
    {"熔岩鳗", Season::Summer, 6, 26, false, false, FishSpotKind::Mine, 72, false},
    {"阴沟鱼", Season::Spring, 0, 26, false, false, FishSpotKind::Sewer, 50, false},
    {"沙鳐", Season::Summer, 6, 20, false, false, FishSpotKind::Desert, 58, false},
    {"沙鲶", Season::Autumn, 6, 20, false, false, FishSpotKind::Desert, 52, false},
    {"海鲤", Season::Spring, 6, 20, false, false, FishSpotKind::Ocean, 24, false},
    {"河鲤", Season::Summer, 6, 20, false, false, FishSpotKind::River, 24, false},
    {"湖鲤", Season::Autumn, 6, 20, false, false, FishSpotKind::Lake, 24, false},
    {"夜鲈", Season::Winter, 0, 26, false, false, FishSpotKind::Mine, 46, false},
    {"雨鲫", Season::Spring, 8, 16, true, false, FishSpotKind::Lake, 32, false},
    {"晴鲷", Season::Summer, 10, 16, false, true, FishSpotKind::Ocean, 38, false},
    {"晨鳗", Season::Autumn, 5, 8, false, false, FishSpotKind::River, 41, false},
    {"午鲈", Season::Winter, 6, 20, false, false, FishSpotKind::Desert, 34, false},
    {"潮鱼", Season::Spring, 6, 22, false, false, FishSpotKind::Ocean, 26, false},
    {"滩鱼", Season::Summer, 0, 26, false, false, FishSpotKind::Sewer, 34, false},
    {"沟鱼", Season::Autumn, 0, 26, false, false, FishSpotKind::Sewer, 30, false},
    {"泉鱼", Season::Autumn, 0, 26, false, false, FishSpotKind::Mine, 36, false},
    {"礁鱼", Season::Spring, 0, 26, false, false, FishSpotKind::Desert, 44, false},
    {"湾鱼", Season::Winter, 0, 26, false, false, FishSpotKind::Sewer, 36, false},
    {"潮王", Season::Winter, 20, 26, true, false, FishSpotKind::Ocean, 95, true},
    {"堤坝鲈", Season::Summer, 6, 11, false, false, FishSpotKind::River, 92, true},
    {"暴雨鳗", Season::Spring, 0, 26, false, false, FishSpotKind::River, 93, true},
    {"矿脉鱼", Season::Winter, 6, 16, false, false, FishSpotKind::Mine, 90, true},
    {"沙漠骨鱼", Season::Autumn, 12, 16, false, true, FishSpotKind::Desert, 94, true},
};
constexpr bool LegendsContiguous() {
  for (int i = 0; i < kFishSpeciesN; ++i)
    if (kFish[i].legend) return false;
  for (int i = kFishSpeciesN; i < kFishSpeciesN + kLegendFishN; ++i)
    if (!kFish[i].legend) return false;
  return true;
}
static_assert(LegendsContiguous(),
              "legend fish must occupy [kFishSpeciesN, kFishSpeciesN + kLegendFishN)");

const char* kAchNames[kAchievementN] = {
    "全作物",   "十二家常菜", "全钓鱼",   "全收集",   "满级农事", "满级开石", "满级拾荒", "满级讨海",
    "满级防身", "全村民满心", "金钟",     "暖棚",     "公所",     "博物馆文物", "博物馆矿物", "结婚",
    "两个孩子", "外岛",     "核桃",     "外婆四烛", "蛋节帽",   "花舞",     "海宴",     "水母夜",
    "农展",     "夜游",     "冰钓",     "夜市",     "冬宴",     "灯会",     "传奇五鱼", "砗磲工具",
    "史莱姆球", "潮光刃",   "恐龙",     "古代水果", "完美度",   "潮贸",     "巫师",     "影院",
    "QQ",       "陨石",     "女巫",     "UFO",      "石猫头鹰", "回收",     "酿酒",     "养蜂",
};

struct ExtraRecipeTable {
  std::array<Recipe, kCookFoodN> recipes{};
  ExtraRecipeTable() {
    constexpr ItemId needA[] = {ItemId::Clam, ItemId::Egg, ItemId::Fish, ItemId::CropGreens,
                                ItemId::Crab, ItemId::Milk, ItemId::Fruit, ItemId::Seaweed,
                                ItemId::Roe, ItemId::CropTaro};
    for (int i = 0; i < kCookFoodN; ++i) {
      auto& r = recipes[static_cast<size_t>(i)];
      r.result = static_cast<ItemId>(static_cast<int>(ItemId::FoodFirst) + i);
      r.name = kCoastDishes[i].name;
      r.desc = kCoastDishes[i].note;
      r.need[0] = needA[i % 10];
      r.qty[0] = (r.need[0] == ItemId::Seaweed)
                     ? 3
                     : (r.need[0] == ItemId::Clam || r.need[0] == ItemId::Egg ? 2 : 1);
      if (r.need[0] == ItemId::Seaweed) {
        r.need[1] = (i % 3 == 0) ? ItemId::Seaweed : ItemId::Clam;
        r.qty[1] = (i % 3 == 0) ? 3 : 1;
      } else {
        r.need[1] = (i % 3 == 0) ? ItemId::Seaweed : ItemId::None;
        r.qty[1] = (i % 3 == 0) ? 1 : 0;
      }
      r.anySeason = true;
      r.buff = static_cast<BuffId>(1 + (i % 6));
      r.buffMin = 4 + (i % 8);
      r.plated = (i % 7 == 0);
    }
  }
  ExtraRecipeTable(const ExtraRecipeTable&) = delete;
  ExtraRecipeTable& operator=(const ExtraRecipeTable&) = delete;
};

const Recipe* BuiltExtra() {
  static const ExtraRecipeTable table;
  return table.recipes.data();
}

}  // namespace

int ExtraRecipeCount() { return kCookFoodN; }
const Recipe* ExtraRecipes() { return BuiltExtra(); }

int SeasonalCropCount() { return kSeasonCropN; }

Season CropSeasonOf(CropId c) {
  const CropRow* r = FindCrop(c);
  return r ? r->season : Season::Spring;
}
bool CropAnySeason(CropId c) {
  const CropRow* r = FindCrop(c);
  return r && r->any;
}
bool CropCanGiant(CropId c) {
  const CropRow* r = FindCrop(c);
  return r && r->giant;
}
ItemId CropSeedOf(CropId c) {
  const CropRow* r = FindCrop(c);
  return r ? r->seed : ItemId::None;
}
ItemId CropHarvestOf(CropId c) {
  const CropRow* r = FindCrop(c);
  return r ? r->harvest : ItemId::None;
}
CropId CropFromSeed(ItemId id) {
  const int i = static_cast<int>(id);
  if (i >= static_cast<int>(ItemId::SeedGreens) && i <= static_cast<int>(ItemId::SeedRadish))
    return static_cast<CropId>(1 + (i - static_cast<int>(ItemId::SeedGreens)));
  if (id == ItemId::SeedAncient) return CropId::Ancient;
  if (id == ItemId::SeedStar) return CropId::Starfruit;
  if (i >= static_cast<int>(ItemId::SeedExtraFirst) && i < static_cast<int>(ItemId::CropExtraFirst))
    return static_cast<CropId>(5 + (i - static_cast<int>(ItemId::SeedExtraFirst)));
  return CropId::None;
}
const char* CropName(CropId c) {
  if (c == CropId::None) return "";
  if (c == CropId::Ancient) return "古代水果";
  if (c == CropId::Starfruit) return "星之果实";
  if (static_cast<int>(c) >= 5 && static_cast<int>(c) <= static_cast<int>(CropId::Beet))
    return kExtraCropNames[static_cast<int>(c) - 5];
  return ItemName(CropHarvestOf(c));
}

bool CanMarry(NpcId id) {
  switch (id) {
    case NpcId::Chen:
    case NpcId::Lin:
    case NpcId::Qiang:
    case NpcId::Ji:
    case NpcId::Hai:
    case NpcId::Shan:
    case NpcId::Zhen:
    case NpcId::Zhou:
    case NpcId::Painter:
    case NpcId::Mei:
    case NpcId::Yun:
    case NpcId::He:
      return true;
    default:
      return false;
  }
}
bool NpcIsMale(NpcId id) {
  switch (id) {
    case NpcId::Chen:
    case NpcId::Lin:
    case NpcId::Qiang:
    case NpcId::Fu:
    case NpcId::Mayor:
    case NpcId::Ji:
    case NpcId::Hai:
    case NpcId::Shan:
    case NpcId::Jun:
    case NpcId::JojaClerk:
    case NpcId::Cart:
    case NpcId::Kid:
    case NpcId::SmithNpc:
    case NpcId::Diver:
    case NpcId::Parrot:
    case NpcId::QQ:
      return true;
    default:
      return false;
  }
}
int NpcBirthdayDay(NpcId id) {
  const int raw = static_cast<int>(id);
  if (raw < 0 || raw >= static_cast<int>(NpcId::COUNT)) return -1;
  return 1 + (raw * 4) % kDaysPerYear;
}

GiftTaste GiftTasteOf(NpcId id, ItemId gift) {
  if (gift == ItemId::None) return GiftTaste::Neutral;
  // Keep the recipient preferences from before the three recipe variants
  // received distinct basket ids.
  if (gift == ItemId::BoiledFlowerClam) gift = ItemId::BoiledClam;
  if (gift == ItemId::GreensEgg) gift = ItemId::FriedEgg;
  if (gift == ItemId::RoeCongee) gift = ItemId::FishSoup;
  if (gift == PreferredGift(id)) return GiftTaste::Love;
  if (gift == ItemId::GrandmaClam || gift == ItemId::GrandmaCrab) return GiftTaste::Love;
  if (gift == ItemId::Trash || gift == ItemId::Bottle) return GiftTaste::Hate;
  if (gift == ItemId::Stone || gift == ItemId::Sap) return GiftTaste::Dislike;
  if (gift == ItemId::BoiledClam || gift == ItemId::SteamedCrab || gift == ItemId::FriedEgg ||
      gift == ItemId::Wine || gift == ItemId::AgedWine)
    return GiftTaste::Like;
  return GiftTaste::Neutral;
}

const char* AnimalName(AnimalKind k) {
  switch (k) {
    case AnimalKind::Chicken: return "白鸡";
    case AnimalKind::BrownChicken: return "棕鸡";
    case AnimalKind::VoidChicken: return "虚空鸡";
    case AnimalKind::Duck: return "鸭";
    case AnimalKind::Rabbit: return "兔";
    case AnimalKind::Cow: return "牛";
    case AnimalKind::Goat: return "山羊";
    case AnimalKind::Sheep: return "绵羊";
    case AnimalKind::Pig: return "猪";
    case AnimalKind::Dinosaur: return "恐龙";
    default: return "牲口";
  }
}

const char* AchievementName(int id) {
  if (id < 0 || id >= kAchievementN) return "";
  return kAchNames[id];
}
const char* LostBookTitle(int i) {
  static const auto table = [] {
    std::array<std::array<char, 32>, kLostBookN> b{};
    for (int idx = 0; idx < kLostBookN; ++idx)
      std::snprintf(b[static_cast<size_t>(idx)].data(), 32, "失落书页·%d", idx + 1);
    return b;
  }();
  return table[static_cast<size_t>(ClampInt(i, 0, kLostBookN - 1))].data();
}
const char* SecretNoteHint(int i) {
  static const auto table = [] {
    std::array<std::array<char, 40>, kSecretNoteN> b{};
    for (int idx = 0; idx < kSecretNoteN; ++idx)
      std::snprintf(b[static_cast<size_t>(idx)].data(), 40, "秘密纸条·%d：去滩东数步。", idx + 1);
    return b;
  }();
  return table[static_cast<size_t>(ClampInt(i, 0, kSecretNoteN - 1))].data();
}
const char* FurnitureName(int i) {
  static const auto table = [] {
    std::array<std::array<char, 24>, kFurnitureN> b{};
    static constexpr const char* k[] = {"椅", "桌", "柜", "灯", "毯", "瓶", "画", "钟", "屏", "凳"};
    for (int idx = 0; idx < kFurnitureN; ++idx)
      std::snprintf(b[static_cast<size_t>(idx)].data(), 24, "%s·%d", k[idx % 10], idx / 10 + 1);
    return b;
  }();
  return table[static_cast<size_t>(ClampInt(i, 0, kFurnitureN - 1))].data();
}
const char* FarmLayoutName(FarmLayout l) {
  switch (l) {
    case FarmLayout::Standard: return "标准农场";
    case FarmLayout::River: return "河边农场";
    case FarmLayout::Forest: return "森林农场";
    case FarmLayout::Hilltop: return "山顶农场";
    case FarmLayout::Wilderness: return "荒野农场";
    case FarmLayout::FourCorners: return "四角农场";
    case FarmLayout::Beach: return "海滩农场";
    default: return "";
  }
}

int FishSpeciesCount() { return kFishSpeciesN + kLegendFishN; }
ItemId FishItem(int species) {
  species = ClampInt(species, 0, FishSpeciesCount() - 1);
  return static_cast<ItemId>(static_cast<int>(ItemId::FishFirst) + species);
}
const char* FishName(int species) {
  species = ClampInt(species, 0, FishSpeciesCount() - 1);
  return kFish[species].name;
}
bool FishIsLegend(int species) {
  species = ClampInt(species, 0, FishSpeciesCount() - 1);
  return kFish[species].legend;
}
Season FishSeason(int species) { return kFish[ClampInt(species, 0, FishSpeciesCount() - 1)].season; }
int FishHourMin(int species) { return kFish[ClampInt(species, 0, FishSpeciesCount() - 1)].h0; }
int FishHourMax(int species) { return kFish[ClampInt(species, 0, FishSpeciesCount() - 1)].h1; }
bool FishNeedsRain(int species) { return kFish[ClampInt(species, 0, FishSpeciesCount() - 1)].rain; }
bool FishNeedsSun(int species) { return kFish[ClampInt(species, 0, FishSpeciesCount() - 1)].sun; }
FishSpotKind FishLocation(int species) { return kFish[ClampInt(species, 0, FishSpeciesCount() - 1)].loc; }
int FishDifficulty(int species) { return kFish[ClampInt(species, 0, FishSpeciesCount() - 1)].diff; }
int LegendIndex(int species) {
  if (species < kFishSpeciesN || species >= kFishSpeciesN + kLegendFishN) return -1;
  return species - kFishSpeciesN;
}
FishSpotKind FishSpotOfPlace(int place) {
  if (place == 1) return FishSpotKind::River;
  if (place == 2) return FishSpotKind::Lake;
  if (place == 3) return FishSpotKind::Mine;
  if (place == 4) return FishSpotKind::Sewer;
  if (place == 5) return FishSpotKind::Desert;
  return FishSpotKind::Ocean;
}

bool IsArtifact(ItemId id) {
  const int i = static_cast<int>(id);
  return i >= static_cast<int>(ItemId::ArtFirst) && i < static_cast<int>(ItemId::MinFirst);
}
bool IsMineral(ItemId id) {
  const int i = static_cast<int>(id);
  return i >= static_cast<int>(ItemId::MinFirst) && i < static_cast<int>(ItemId::BookFirst);
}
bool IsFishItem(ItemId id) {
  const int i = static_cast<int>(id);
  return id == ItemId::Fish || id == ItemId::Grouper ||
         (i >= static_cast<int>(ItemId::FishFirst) && i < static_cast<int>(ItemId::SeedExtraFirst));
}
bool IsArtisan(ItemId id) {
  switch (id) {
    case ItemId::Wine:
    case ItemId::Jam:
    case ItemId::Honey:
    case ItemId::AgedWine:
    case ItemId::Pickle:
    case ItemId::Mayo:
    case ItemId::Cheese:
    case ItemId::Cloth:
    case ItemId::MapleSyrup:
    case ItemId::OakResin:
    case ItemId::PineTar:
    case ItemId::Caviar:
      return true;
    default:
      return false;
  }
}
bool IsAnimalProduct(ItemId id) {
  switch (id) {
    case ItemId::Egg:
    case ItemId::BrownEgg:
    case ItemId::DuckEgg:
    case ItemId::VoidEgg:
    case ItemId::DinoEgg:
    case ItemId::Milk:
    case ItemId::Wool:
    case ItemId::RabbitFoot:
    case ItemId::Truffle:
      return true;
    default:
      return false;
  }
}
bool IsCropHarvest(ItemId id) {
  const int i = static_cast<int>(id);
  return (i >= static_cast<int>(ItemId::CropGreens) && i <= static_cast<int>(ItemId::CropRadish)) ||
         id == ItemId::CropAncient || id == ItemId::CropStar ||
         id == ItemId::AncientFruit || id == ItemId::StarFruit ||
         (i >= static_cast<int>(ItemId::CropExtraFirst) && i < static_cast<int>(ItemId::CropExtraEnd));
}
bool IsCookFood(ItemId id) {
  const int i = static_cast<int>(id);
  return id == ItemId::BoiledClam || id == ItemId::FriedEgg || id == ItemId::FishSoup ||
         id == ItemId::BoiledFlowerClam || id == ItemId::GreensEgg || id == ItemId::RoeCongee ||
         id == ItemId::GrandmaClam || id == ItemId::GrandmaCrab || id == ItemId::SteamedCrab ||
         (i >= static_cast<int>(ItemId::FoodFirst) && i < static_cast<int>(ItemId::FishFirst));
}
WeaponKind WeaponKindOf(ItemId id) {
  if (id == ItemId::Dagger) return WeaponKind::Dagger;
  if (id == ItemId::Hammer) return WeaponKind::Hammer;
  if (id == ItemId::Sling) return WeaponKind::Sling;
  if (id == ItemId::WeaponPole) return WeaponKind::Pole;
  if (id == ItemId::Sword || id == ItemId::GalaxyBlade || id == ItemId::HolyBlade ||
      id == ItemId::ObsidianBlade || id == ItemId::WeaponCopper || id == ItemId::WeaponIron ||
      id == ItemId::WeaponGold || id == ItemId::WeaponIrid)
    return WeaponKind::Sword;
  return WeaponKind::None;
}

void FillGeneratedItem(ItemId id, ItemInfo& out) {
  constexpr int kBase = static_cast<int>(ItemId::NAMED_COUNT);
  constexpr int kGenN = static_cast<int>(ItemId::COUNT) - kBase;
  struct GenTable {
    std::array<std::array<char, 48>, kGenN> names{};
    std::array<ItemInfo, kGenN> items{};
    GenTable() {
      for (int slot = 0; slot < kGenN; ++slot) {
        const int i = kBase + slot;
        const ItemId itemId = static_cast<ItemId>(i);
        auto& info = items[static_cast<size_t>(slot)];
        auto& nameBuf = names[static_cast<size_t>(slot)];
        info.id = itemId;
        info.desc = "";
        info.sellPrice = 10;
        if (IsArtifact(itemId)) {
          std::snprintf(nameBuf.data(), nameBuf.size(), "文物%d",
                        i - static_cast<int>(ItemId::ArtFirst) + 1);
          info.name = nameBuf.data();
          info.desc = "挖掘或钓鱼宝箱里的旧物。";
          info.sellPrice = 24;
        } else if (IsMineral(itemId)) {
          std::snprintf(nameBuf.data(), nameBuf.size(), "矿物%d",
                        i - static_cast<int>(ItemId::MinFirst) + 1);
          info.name = nameBuf.data();
          info.desc = "采矿或潮石里的晶。";
          info.sellPrice = 18;
        } else if (i >= static_cast<int>(ItemId::BookFirst) &&
                   i < static_cast<int>(ItemId::NoteFirst)) {
          std::snprintf(nameBuf.data(), nameBuf.size(), "失落书页%d",
                        i - static_cast<int>(ItemId::BookFirst) + 1);
          info.name = nameBuf.data();
          info.desc = "拼起来是镇子的旧事。";
          info.sellPrice = 0;
        } else if (i >= static_cast<int>(ItemId::NoteFirst) &&
                   i < static_cast<int>(ItemId::FurnFirst)) {
          std::snprintf(nameBuf.data(), nameBuf.size(), "秘密纸条%d",
                        i - static_cast<int>(ItemId::NoteFirst) + 1);
          info.name = nameBuf.data();
          info.desc = "有人把藏宝写在纸上。";
          info.sellPrice = 0;
        } else if (i >= static_cast<int>(ItemId::FurnFirst) &&
                   i < static_cast<int>(ItemId::FoodFirst)) {
          info.name = FurnitureName(i - static_cast<int>(ItemId::FurnFirst));
          info.desc = "屋里能摆。";
          info.sellPrice = 15;
        } else if (i >= static_cast<int>(ItemId::FoodFirst) &&
                   i < static_cast<int>(ItemId::FishFirst)) {
          const auto& dish = kCoastDishes[i - static_cast<int>(ItemId::FoodFirst)];
          info.name = dish.name;
          info.desc = dish.note;
          info.sellPrice = 24;
        } else if (i >= static_cast<int>(ItemId::FishFirst) &&
                   i < static_cast<int>(ItemId::SeedExtraFirst)) {
          const int species = i - static_cast<int>(ItemId::FishFirst);
          info.name = FishName(species);
          info.desc = "钓上来的。";
          info.sellPrice = 12 + FishDifficulty(species);
        } else if (i >= static_cast<int>(ItemId::SeedExtraFirst) &&
                   i < static_cast<int>(ItemId::CropExtraFirst)) {
          const int c = i - static_cast<int>(ItemId::SeedExtraFirst);
          std::snprintf(nameBuf.data(), nameBuf.size(), "%s籽",
                        kExtraCropNames[ClampInt(c, 0, kExtraCropN - 1)]);
          info.name = nameBuf.data();
          info.desc = "按季节下种。";
          info.sellPrice = 6;
        } else if (i >= static_cast<int>(ItemId::CropExtraFirst) &&
                   i < static_cast<int>(ItemId::CropExtraEnd)) {
          const int c = i - static_cast<int>(ItemId::CropExtraFirst);
          info.name = kExtraCropNames[ClampInt(c, 0, kExtraCropN - 1)];
          info.desc = "畦里收的。";
          info.sellPrice = 12 + c;
        } else if (itemId == ItemId::BoiledFlowerClam) {
          info = {itemId, "盐水花蛤", "壳上留着细细的花纹。", 36};
        } else if (itemId == ItemId::GreensEgg) {
          info = {itemId, "蛋炒青菜", "新摘的菜心裹着金黄的蛋花。", 18};
        } else if (itemId == ItemId::RoeCongee) {
          info = {itemId, "鱼子粥", "鱼子和海藻熬成的一碗稠粥。", 32};
        } else {
          info.name = "未知";
        }
      }
    }
    GenTable(const GenTable&) = delete;
    GenTable& operator=(const GenTable&) = delete;
  };
  static const GenTable table;
  const int i = static_cast<int>(id);
  if (i >= kBase && i < static_cast<int>(ItemId::COUNT)) {
    out = table.items[static_cast<size_t>(i - kBase)];
    return;
  }
  out = {id, "未知", "", 10};
}

const ItemInfo* NamedExtraItem(int index) {
  if (index < 0 || index >= (int)(sizeof(kNamedExtra) / sizeof(kNamedExtra[0]))) return nullptr;
  return &kNamedExtra[index];
}

const ItemInfo& LookupNamedExtra(ItemId id) {
  const int i = static_cast<int>(id) - static_cast<int>(ItemId::Pickle) - 1;
  const ItemInfo* p = NamedExtraItem(i);
  return p ? *p : GetItem(ItemId::None);
}


}  // namespace tide
