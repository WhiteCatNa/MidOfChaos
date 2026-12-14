#include "World.hpp"
#include "Catalog.hpp"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstring>
#include <limits>

namespace tide {
namespace {

FishSpotKind CurrentFishSpot(const World& w) {
  return FishWaterAt(w.scene, w.player, w.layoutId);
}

bool FishMatchesSpot(const World& w, int index, FishSpotKind spot, bool includeCaughtLegend = false) {
  if (index < 0 || index >= FishSpeciesCount()) return false;
  if (!FishAvailable(index, w.clock, w.forecast.weather, spot)) return false;
  if (!includeCaughtLegend && FishIsLegend(index)) {
    const int li = LegendIndex(index);
    if (li >= 0 && (w.legendCaught & (1u << li))) return false;
  }
  return true;
}

bool FishMatchesNow(const World& w, int index, bool includeCaughtLegend = false) {
  return FishMatchesSpot(w, index, CurrentFishSpot(w), includeCaughtLegend);
}

using InvArray = std::array<InvSlot, kInvSlots>;

bool InvStacksWith(const InvSlot& s, ItemId id, int day, uint8_t quality) {
  return s.id == id && s.quality == quality && (s.day == day || !IsSeafood(id));
}

int CountItemIn(const InvArray& inv, ItemId id) {
  int n = 0;
  for (const auto& s : inv)
    if (s.id == id && s.count > 0)
      n = (s.count > std::numeric_limits<int>::max() - n) ? std::numeric_limits<int>::max() : n + s.count;
  return n;
}

bool CanAddItemTo(const InvArray& inv, ItemId id, int n, int day, uint8_t quality = 0) {
  const int raw = static_cast<int>(id);
  if (raw <= static_cast<int>(ItemId::None) || raw >= static_cast<int>(ItemId::COUNT) || n <= 0)
    return false;
  for (const auto& s : inv) {
    if (InvStacksWith(s, id, day, quality))
      return s.count >= 0 && n <= std::numeric_limits<int>::max() - s.count;
  }
  for (const auto& s : inv)
    if (s.id == ItemId::None || s.count <= 0) return true;
  return false;
}

int AddItemTo(InvArray& inv, ItemId id, int n, int day, uint8_t quality = 0) {
  if (!CanAddItemTo(inv, id, n, day, quality)) return 0;
  for (auto& s : inv) {
    if (InvStacksWith(s, id, day, quality)) {
      s.count += n;
      return n;
    }
  }
  for (auto& s : inv) {
    if (s.id == ItemId::None || s.count <= 0) {
      s.id = id;
      s.count = n;
      s.day = day;
      s.quality = quality;
      return n;
    }
  }
  return 0;
}

bool TakeItemFrom(InvArray& inv, ItemId id, int n) {
  if (id == ItemId::None || n <= 0) return false;
  if (CountItemIn(inv, id) < n) return false;
  int left = n;
  for (auto& s : inv) {
    if (s.id != id) continue;
    const int k = std::min(left, s.count);
    s.count -= k;
    left -= k;
    if (s.count <= 0) s = InvSlot{};
    if (left <= 0) return true;
  }
  return left <= 0;
}

constexpr int kPlayKindBase = static_cast<int>(InteractKind::Hive);
constexpr int kPlayKindCount = static_cast<int>(InteractKind::COUNT) - kPlayKindBase;

const std::array<Place, kPlayKindCount>& OverworldPlayPlaces(LayoutId layout) {
  auto build = [](LayoutId id) {
    std::array<Place, kPlayKindCount> table{};
    const Place none{"", {0, 0}, 0};
    table.fill(none);
    auto set = [&](InteractKind kind, const char* landmarkId, const char* name) {
      const int idx = static_cast<int>(kind) - kPlayKindBase;
      if (idx < 0 || idx >= kPlayKindCount) return;
      const auto* p = FindLandmark(id, landmarkId);
      table[static_cast<size_t>(idx)] = p ? Place{name, p->pos, p->radius} : none;
    };
    set(InteractKind::Hive, "hive", "蜂箱");
    set(InteractKind::Tapper, "tapper", "树液");
    set(InteractKind::Keg, "keg", "酿酒桶");
    set(InteractKind::Jar, "jar", "制罐机");
    set(InteractKind::MushroomBox, "mushroom_box", "蘑菇箱");
    set(InteractKind::Minecart, "minecart", "矿车");
    set(InteractKind::SewerStatue, "sewer", "水道入口");
    set(InteractKind::WizardDoor, "wizard", "巫师塔");
    set(InteractKind::MovieDoor, "movie", "影院");
    set(InteractKind::JojaDoor, "joja", "潮贸");
    set(InteractKind::IslandWarp, "island", "远礁船");
    set(InteractKind::RecycleBin, "recycle", "回收机");
    set(InteractKind::QuarryRock, "quarry", "采石");
    set(InteractKind::GrandpaShrine, "shrine", "外婆龛");
    set(InteractKind::ElderShop, "elder", "海边老人");
    set(InteractKind::SkullDoor, "bus", "荒滩车");
    return table;
  };
  if (layout == LayoutId::Legacy) {
    static const std::array<Place, kPlayKindCount> kLegacy = build(LayoutId::Legacy);
    return kLegacy;
  }
  static const std::array<Place, kPlayKindCount> kCoastal = build(LayoutId::Coastal);
  return kCoastal;
}

ItemId FirstTapperSap(const std::vector<FruitTree>& fruitTrees) {
  for (const auto& t : fruitTrees) {
    if (t.stage >= 3 && !t.blocked && t.sapKind != ItemId::None && t.sapKind != ItemId::Sap) {
      return t.sapKind;
    }
  }
  return ItemId::None;
}

MachineKind MachineKindOf(InteractKind kind) {
  switch (kind) {
    case InteractKind::Keg: return MachineKind::Keg;
    case InteractKind::Jar: return MachineKind::Jar;
    case InteractKind::MushroomBox: return MachineKind::MushroomBox;
    case InteractKind::Tapper: return MachineKind::Tapper;
    case InteractKind::RecycleBin: return MachineKind::Recycle;
    default: return MachineKind::Hive;
  }
}

bool JojaRepairDoneByBundle(const World& w, int which) {
  return (which == 0 && HasFlag(w.flags, Flag::HasMinecart)) ||
         (which == 1 && HasFlag(w.flags, Flag::HasGreenhouse)) ||
         (which == 2 && HasFlag(w.flags, Flag::HasQuarry)) ||
         (which == 3 && HasFlag(w.flags, Flag::HasBus)) ||
         (which == 4 && HasFlag(w.flags, Flag::HasElevator)) ||
         (which == 5 && (w.flags2 & static_cast<uint64_t>(Flag2::PondUpgraded)) != 0);
}

}  // namespace

CookingPlan World::PlanCooking(int recipeIndex) const {
  CookingPlan plan;
  int count = 0;
  const auto* recipes = Recipes(&count);
  if (recipeIndex < 0 || recipeIndex >= count) {
    plan.reason = "没有这份配方。";
    return plan;
  }
  const auto& r = recipes[recipeIndex];
  // Combine repeated ingredients before showing amounts or reserving stock.
  for (size_t i = 0; i < r.need.size(); ++i) {
    if (r.need[i] == ItemId::None || r.qty[i] <= 0) continue;
    int slot = 0;
    while (slot < plan.ingredientCount && plan.ingredients[slot].item != r.need[i]) ++slot;
    auto& ingredient = plan.ingredients[slot];
    if (slot == plan.ingredientCount) {
      ++plan.ingredientCount;
      ingredient.item = r.need[i];
      ingredient.owned = CountItem(r.need[i]);
    }
    ingredient.required += r.qty[i];
  }
  if (!r.anySeason && r.season != GetSeason(clock.day)) {
    plan.reason = "外婆说，秋天的蟹黄才够肥。";
    return plan;
  }
  if (r.result == ItemId::RiceWine && wineJarsLeft <= 0) {
    plan.reason = "坛子见底了。";
    return plan;
  }
  if (r.result == ItemId::Tea && CountItem(ItemId::Tea) >= kMaxTea) {
    plan.reason = "壶还温着，先喝掉一杯吧。";
    return plan;
  }
  plan.inventory = inv;
  for (int i = 0; i < plan.ingredientCount; ++i) {
    auto& item = plan.ingredients[i];
    if (item.owned < item.required) {
      plan.reason = std::string("还缺") + ItemName(item.item) + " ×" +
                    std::to_string(item.required - item.owned) + "。";
      return plan;
    }
    // Keep valuable ingredients. Within a grade, use the oldest catch
    // first, with basket order as a deterministic tie breaker.
    int remaining = item.required;
    while (remaining > 0) {
      InvSlot* first = nullptr;
      for (auto& s : plan.inventory) {
        if (s.id != item.item || s.count <= 0) continue;
        if (!first || s.quality < first->quality ||
            (s.quality == first->quality && s.day < first->day)) first = &s;
      }
      if (!first) {
        plan.reason = "竹筐里的食材不够了。";
        return plan;
      }
      const int used = std::min(remaining, first->count);
      if (first->quality > 0) item.starred += used;
      item.highestQuality = std::max(item.highestQuality, int(first->quality));
      remaining -= used;
      first->count -= used;
      if (first->count == 0) *first = InvSlot{};
    }
  }
  // Spending the last ingredient in a slot can free the only destination.
  if (AddItemTo(plan.inventory, r.result, 1, AbsDay()) != 1) {
    plan.reason = "背包满了，先腾个位置。";
    return plan;
  }
  plan.available = true;
  return plan;
}

bool World::FishingSupplyOfferFor(int64_t offerId, FishingSupplyOffer* offer) {
  FishingSupplyOffer found{};
  if (offerId == 0) found = {0, ItemId::HookBarbed, 40};
  else if (offerId == 1) found = {1, ItemId::HookQuality, 80};
  else if (offerId == 2) found = {2, ItemId::Bait, 6};
  else return false;
  if (offer) *offer = found;
  return true;
}

FishingSupplyCode World::FishingSupplyStatus(int64_t offerId, int64_t revision) const {
  FishingSupplyOffer offer{};
  if (!FishingSupplyOfferFor(offerId, &offer)) return FishingSupplyCode::InvalidOffer;
  if (revision != kFishingSupplyRevision) return FishingSupplyCode::StaleRevision;
  if (fishGameId >= 0 || fishingSession.phase == FishingPhase::Active ||
      fishingSession.phase == FishingPhase::Paused) return FishingSupplyCode::Busy;
  const Place cart = TravelCartPlace(layoutId);
  if (scene != Scene::Overworld || !IsTravelCartDay(clock.day) ||
      Dist(player, cart.pos) > cart.radius || Query(player, true).kind != InteractKind::TravelCart)
    return FishingSupplyCode::InvalidContext;
  if (money < offer.price) return FishingSupplyCode::InsufficientFunds;
  if (!CanAddItem(offer.item, 1, AbsDay(), 0)) return FishingSupplyCode::InventoryFull;
  return FishingSupplyCode::Purchased;
}

FishingSupplyCode World::BuyFishingSupply(int64_t offerId, int64_t revision) {
  const auto status = FishingSupplyStatus(offerId, revision);
  if (status != FishingSupplyCode::Purchased) return status;
  FishingSupplyOffer offer{};
  FishingSupplyOfferFor(offerId, &offer);
  if (AddItem(offer.item, 1, AbsDay(), 0) != 1) return FishingSupplyCode::InventoryFull;
  money -= offer.price;
  return FishingSupplyCode::Purchased;
}

int World::ValueOf(ItemId id, int fresh, uint8_t quality) const {
  int p = SellPrice(id, fresh, quality);
  if (id == ItemId::Wood) {
    if (HasProf(SkillId::Foraging, false, 1)) p += std::max(1, p / 4);
  } else if (id == ItemId::CopperBar || id == ItemId::IronBar || id == ItemId::GoldBar ||
             id == ItemId::CrystalBar) {
    if (HasProf(SkillId::Mining, true, 1)) p += std::max(1, p / 2);
  } else if (IsFishItem(id)) {
    if (HasProf(SkillId::Fishing, false, 1)) p += std::max(1, p / 4);
    if (HasProf(SkillId::Fishing, true, 1)) p += std::max(1, p / 2);
  } else if (IsArtisan(id)) {
    if (HasProf(SkillId::Farming, true, 1)) p += std::max(1, (p * 2) / 5);
  } else if (IsAnimalProduct(id)) {
    if (HasProf(SkillId::Farming, false, 2)) p += std::max(1, p / 5);
  } else if (HasProf(SkillId::Farming, false, 1) && IsCropHarvest(id)) {
    p += std::max(1, p / 10);
  }
  return p;
}

float World::Perfection() const {
  float p = 0.f;
  // 公所全包与潮贸仓库互斥；每个存档最多能完成其中一个路线成就。
  const int achievableAchievements = kAchievementN - 1;
  p += 20.f * (float(std::min(AchievementCount(), achievableAchievements)) /
               float(achievableAchievements));
  int skills = 0;
  for (int i = 0; i < (int)SkillId::COUNT; ++i)
    skills += SkillLevel(static_cast<SkillId>(i));
  p += 20.f * (float(skills) / 50.f);
  int hearts = 0;
  for (const auto& n : npcs) hearts += std::min(kFriendHeartMax, HeartsOf(n.relation));
  p += 15.f * (float(hearts) / float((int)NpcId::COUNT * kFriendHeartMax));
  p += 15.f * (float(std::min(museumN, kArtifactN + kMineralN)) / float(kArtifactN + kMineralN));
  p += 10.f * (float(std::min(walnuts, kWalnutGoal)) / float(kWalnutGoal));
  if (HasFlag(flags, Flag::GoldenClock)) p += 10.f;
  int books = 0, notes = 0;
  for (auto b : lostBooks) books += b ? 1 : 0;
  for (auto n : secretNotes) notes += n ? 1 : 0;
  p += 5.f * (float(books) / float(kLostBookN));
  p += 5.f * (float(notes) / float(kSecretNoteN));
  return std::min(100.f, p);
}

int World::GrandpaScore() const {
  int s = 0;
  if (money >= 50000) s += 7;
  else if (money >= 10000) s += 4;
  else if (money >= 1000) s += 1;
  int sl = 0;
  for (int i = 0; i < (int)SkillId::COUNT; ++i) sl += SkillLevel(static_cast<SkillId>(i));
  if (sl >= 50) s += 5;
  else if (sl >= 30) s += 3;
  else if (sl >= 10) s += 1;
  int h = 0;
  for (const auto& n : npcs) h += HeartsOf(n.relation);
  if (h >= 80) s += 5;
  else if (h >= 40) s += 3;
  else if (h >= 10) s += 1;
  if (museumN >= 80) s += 4;
  else if (museumN >= 40) s += 2;
  else if (museumN >= 10) s += 1;
  if (HasFlag(flags, Flag::Married)) s += 3;
  if (HasFlag(flags, Flag::HasGreenhouse)) s += 2;
  return s;
}

namespace {
// The probability curve is shared. The skill and stable roll come from
// the activity, not from another part of the player's daily routine.
uint8_t QualityAt(float r, int level, int luckToday, BuffId foodBuff, bool fertilized, int fertTier) {
  float irid = 0.02f + 0.008f * float(level) + 0.02f * float(luckToday);
  float gold = 0.08f + 0.04f * float(fertTier);
  float silver = 0.18f + 0.06f * float(fertTier);
  if (foodBuff == BuffId::Luck) {
    irid += 0.12f;
    gold += 0.08f;
  }
  if (fertilized || fertTier > 0) {
    irid += 0.04f * float(std::max(1, fertTier));
    gold += 0.08f;
  }
  if (fertTier >= 3) irid += 0.12f;
  if (r < irid) return 3;
  if (r < irid + gold) return 2;
  if (r < irid + gold + silver) return 1;
  return 0;
}

uint8_t AnglingGrade(const World& w, int species, int level, int hookTier) {
  // Fishing XP advances with every landed fish, including after level 10.
  // It survives a mid-cast save. Waiting, cancelling, or loading a catch
  // cannot reroll the same fish. Hook effects use the same sample.
  const uint64_t earned = uint64_t(std::max(0,w.skillXp[int(SkillId::Fishing)]));
  const uint64_t catchKey = (uint64_t(species + 1) << 32) | earned;
  Rng rng(Mix(w.seed ^ Mix(uint64_t(w.AbsDay())) ^ Mix(catchKey) ^ 0xd1b54a32d192ed03ull));
  return QualityAt(rng.F01(),level,w.luckToday,w.foodBuff,false,hookTier);
}
}  // namespace

uint8_t World::RollQuality(bool forage, bool fertilized, int fertTier) const {
  return RollQuality(forage, fertilized, fertTier, 0);
}

uint8_t World::RollQuality(bool forage, bool fertilized, int fertTier, uint64_t salt) const {
  if (forage && HasProf(SkillId::Foraging, true, 2)) return 3;
  Rng rng(Mix(seed ^ uint64_t(AbsDay()) ^ uint64_t(forageCount) ^ uint64_t(luckToday + 3) ^
              (salt ? Mix(salt) : 0)));
  return QualityAt(rng.F01(),SkillLevel(SkillId::Farming),luckToday,foodBuff,fertilized,fertTier);
}

ItemId World::AnimalProduct(AnimalKind k) const {
  switch (k) {
    case AnimalKind::Duck: return ItemId::DuckEgg;
    case AnimalKind::BrownChicken: return ItemId::BrownEgg;
    case AnimalKind::VoidChicken: return ItemId::VoidEgg;
    case AnimalKind::Dinosaur: return ItemId::DinoEgg;
    case AnimalKind::Cow: return ItemId::Milk;
    case AnimalKind::Goat: return ItemId::Milk;
    case AnimalKind::Sheep: return ItemId::Wool;
    case AnimalKind::Rabbit: return ItemId::RabbitFoot;
    case AnimalKind::Pig: return ItemId::Truffle;
    default: return ItemId::Egg;
  }
}

void World::RefreshCombatHp() {
  hpMax = kHpMax + 5.f * float(SkillLevel(SkillId::Combat));
  if (HasProf(SkillId::Combat, false, 1)) hpMax += 15.f;
  if (HasProf(SkillId::Combat, true, 2)) hpMax += 25.f;
  const int starfruits = std::min(5, static_cast<int>((flags2 >> 10) & 7ull));
  hpMax += float(starfruits) * 5.f;
  hp = std::min(hp, hpMax);
}

bool World::FruitTreeSpaceClear(int index) const {
  if (index < 0 || index >= (int)fruitTrees.size()) return false;
  const Vec2 p = fruitTrees[index].pos;
  if (fruitTrees[index].blocked) return false;
  constexpr float kTreeMinD = float(kTile) * 1.6f;
  constexpr float kTreeMinD2 = kTreeMinD * kTreeMinD;
  for (int i = 0; i < (int)fruitTrees.size(); ++i) {
    if (i == index) continue;
    const float dx = fruitTrees[i].pos.x - p.x;
    const float dy = fruitTrees[i].pos.y - p.y;
    if (dx * dx + dy * dy < kTreeMinD2) return false;
  }
  constexpr float kCropMinD = float(kTile) * 1.45f;
  constexpr float kCropMinD2 = kCropMinD * kCropMinD;
  for (int i = 0; i < (int)farm.size(); ++i) {
    if (farm[i].crop == CropId::None) continue;
    const int col = i % kFarmCols;
    const int row = i / kFarmCols;
    const Vec2 c = FarmCellPos(col, row, layoutId);
    const float dx = c.x - p.x;
    const float dy = c.y - p.y;
    if (dx * dx + dy * dy < kCropMinD2) return false;
  }
  return true;
}

Place World::PlayPlace(InteractKind k) const {
  const Place none{"", {0, 0}, 0};
  const int raw = static_cast<int>(k);
  if (raw < kPlayKindBase || raw >= static_cast<int>(InteractKind::COUNT)) return none;
  if (scene == Scene::Overworld) {
    return OverworldPlayPlaces(layoutId)[static_cast<size_t>(raw - kPlayKindBase)];
  }
  switch (k) {
    case InteractKind::Elevator:
      return scene == Scene::Mine ? Place{"电梯", {80, 56}, 10} : none;
    case InteractKind::Incubator:
      return scene == Scene::Coop ? Place{"孵化器", {40, 72}, 10} : none;
    case InteractKind::AutoFeeder:
      return scene == Scene::Coop ? Place{"自动喂食器", {64, 72}, 10} : none;
    case InteractKind::SewerStatue:
      return scene == Scene::Sewer ? Place{"重置像", {80, 48}, 12} : none;
    case InteractKind::VolcanoDoor:
      return scene == Scene::Island ? Place{"火礁", {80, 64}, 12} : none;
    case InteractKind::QiBoard:
      if (scene == Scene::Island) return Place{"雾灯人", {120, 48}, 10};
      if (scene == Scene::Desert) return Place{"雾灯人的牌", {80, 72}, 10};
      return none;
    case InteractKind::WalnutBush:
      return scene == Scene::Island ? Place{"金潮果", {96, 80}, 10} : none;
    case InteractKind::Forge:
      return scene == Scene::Volcano ? Place{"熔炉", {80, 48}, 10} : none;
    case InteractKind::LavaKettleUse:
      return scene == Scene::Volcano ? Place{"熔岩河", {100, 64}, 10} : none;
    case InteractKind::DarkShrine:
      return scene == Scene::Wizard ? Place{"暗殿", {48, 48}, 10} : none;
    case InteractKind::MovieSeat:
      return scene == Scene::Movie ? Place{"座位", {80, 56}, 10} : none;
    case InteractKind::JojaCounter:
      return scene == Scene::Joja ? Place{"潮贸柜", {80, 48}, 10} : none;
    case InteractKind::SkullDoor:
      return (scene == Scene::Desert || scene == Scene::Skull)
                 ? Place{"深穴", {120, 48}, 12}
                 : none;
    default:
      return none;
  }
}

void World::ApplySprinklers() {
  auto water = [&](auto& tiles, int cols, int rows, bool allow) {
    if (!allow) return;
    const int total = std::min(cols * rows, static_cast<int>(tiles.size()));
    int dx[32], dy[32], n = 0;
    for (int i = 0; i < total; ++i) {
      int tier = tiles[i].sprinklerTier;
      if (tier <= 0 && tiles[i].sprinkler) tier = 1;
      if (tier <= 0) continue;
      SprinklerOffsets(tier, dx, dy, &n);
      const int c0 = i % cols, r0 = i / cols;
      for (int k = 0; k < n; ++k) {
        const int c = c0 + dx[k], r = r0 + dy[k];
        if (c < 0 || r < 0 || c >= cols || r >= rows) continue;
        const int target = r * cols + c;
        if (target >= 0 && target < total) tiles[target].watered = true;
      }
      tiles[i].watered = true;
    }
  };
  static_assert(kIslandFarmN == 4 * 3, "islandFarm sprinkler grid must match kIslandFarmN");
  water(farm, kFarmCols, kFarmRows, FarmLayoutAllowsSprinkler(farmLayout));
  water(ghFarm, kGhCols, kGhRows, true);
  water(islandFarm, 4, 3, true);
}

void World::TryFormGiantCrops(bool greenhouse) {
  auto* tiles = greenhouse ? ghFarm.data() : farm.data();
  const int cols = greenhouse ? kGhCols : kFarmCols;
  const int rows = greenhouse ? kGhRows : kFarmRows;
  Rng rng(Mix(seed ^ uint64_t(AbsDay()) * 31 ^ (greenhouse ? 7u : 1u)));
  for (int r = 0; r + 2 < rows; ++r) {
    for (int c = 0; c + 2 < cols; ++c) {
      const int i0 = r * cols + c;
      const CropId id = tiles[i0].crop;
      if (!CropCanGiant(id)) continue;
      bool ok = true;
      const int matureStage = GrowNeed(id);
      for (int dy = 0; dy < 3 && ok; ++dy)
        for (int dx = 0; dx < 3 && ok; ++dx) {
          const auto& t = tiles[(r + dy) * cols + (c + dx)];
          if (t.crop != id || t.stage < matureStage || t.giant) ok = false;
        }
      if (!ok) continue;
      if (!rng.Chance(0.35f)) continue;
      tiles[i0].giant = true;
      for (int dy = 0; dy < 3; ++dy)
        for (int dx = 0; dx < 3; ++dx) {
          if (dx == 0 && dy == 0) continue;
          auto& t = tiles[(r + dy) * cols + (c + dx)];
          t.ClearCrop();
        }
    }
  }
}

int World::AchievementCount() const {
  int n = 0;
  for (uint64_t b = achBits; b; b &= b - 1) ++n;
  return n;
}

bool World::UnlockAchievement(int id, const char* name) {
  if (id < 0 || id >= kAchievementN) return false;
  const uint64_t bit = 1ull << id;
  if (achBits & bit) return false;
  achBits |= bit;
  Discover(std::string("成就：") + (name ? name : AchievementName(id)));
  return true;
}

bool World::SimulateFishGame(int fishIndex, int skill, int rodTier, uint64_t /*rngSeed*/) const {
  const int n = FishSpeciesCount();
  if (fishIndex < 0 || fishIndex >= n) return false;
  if (!FishIsLegend(fishIndex)) return true;
  const int diff = FishDifficulty(fishIndex);
  const float bar = 0.22f + 0.018f * float(skill) + 0.03f * float(rodTier);
  return skill >= 10 || (skill + rodTier * 2) * 12 >= diff || int(bar * 400.f) >= diff;
}

int World::PickFishIndex() const {
  const int n = FishSpeciesCount();
  const int skill = SkillLevel(SkillId::Fishing);
  const FishSpotKind spot = CurrentFishSpot(*this);
  Rng rng(Mix(seed ^ uint64_t(AbsDay()) ^ uint64_t(SafeMinuteInt(clock.minute)) ^ uint64_t(forageCount)));
  int pick = -1;
  if (skill >= 6) {
    const bool hasDeluxe = CountItem(ItemId::BaitDeluxe) > 0;
    for (int i = 0; i < n; ++i)
      if (FishIsLegend(i) && FishMatchesSpot(*this, i, spot) &&
          (skill >= 8 || hasDeluxe || rng.Chance(0.35f))) {
        pick = i;
        break;
      }
  }
  const bool preferTideActive =
      (tide.phase == TidePhase::Low || tide.phase == TidePhase::Rising);
  for (int tries = 0; pick < 0 && tries < n * 3; ++tries) {
    const int i = rng.Int(0, n - 1);
    if (!FishMatchesSpot(*this, i, spot)) continue;
    if (preferTideActive && FishLocation(i) == FishSpotKind::Ocean && FishDifficulty(i) < 25 &&
        tries < n && rng.Chance(0.4f))
      continue;
    pick = i;
    break;
  }
  if (pick < 0) {
    for (int i = 0; i < n; ++i)
      if (FishMatchesSpot(*this, i, spot)) {
        pick = i;
        break;
      }
  }
  return pick;
}

namespace {
enum class FishingResolution { PlayerEarned, AutoSimulated };
ItemId EquippedHook(const InvArray& inv) {
  if (CountItemIn(inv, ItemId::HookQuality) > 0) return ItemId::HookQuality;
  if (CountItemIn(inv, ItemId::HookBarbed) > 0) return ItemId::HookBarbed;
  return ItemId::None;
}
bool CommitFishCatch(World& w, int pick, FishingResolution resolution, std::string* msg, FishingResult* outcome = nullptr) {
  InvArray stagedInv = w.inv;
  FishingResult planned;
  const int today = w.AbsDay();
  const int skill = w.SkillLevel(SkillId::Fishing);
  const int rod = w.toolTier[int(ToolId::Rod)];
  Rng rng(Mix(w.seed ^ uint64_t(today) ^ uint64_t(SafeMinuteInt(w.clock.minute)) ^ uint64_t(w.forageCount)));
  planned.hookUsed = EquippedHook(stagedInv);
  const bool qualityHook = planned.hookUsed == ItemId::HookQuality;
  const bool barbedHook = planned.hookUsed == ItemId::HookBarbed;
  const int hookTier = qualityHook ? 3 : (barbedHook ? 2 : 0);
  // Direct simulation retains its original progression and replay data.
  const uint8_t fishQuality = resolution == FishingResolution::PlayerEarned
      ? AnglingGrade(w, pick, skill, hookTier)
      : w.RollQuality(false, qualityHook, hookTier);
  const ItemId fishItem = FishItem(pick);
  if (resolution == FishingResolution::PlayerEarned) {
    const ItemId bait = w.FishingBaitItem();
    if (bait != ItemId::None) {
      const auto& session = w.fishingSession;
      const bool validSlot = session.baitSlot >= 0 && session.baitSlot < int(stagedInv.size()) &&
          w.hotbarSel == session.baitSlot;
      if (!validSlot || stagedInv[size_t(session.baitSlot)].id != bait ||
          session.baitSlotItem != bait || stagedInv[size_t(session.baitSlot)].count != session.baitSlotCount ||
          session.baitSlotCount <= 0) {
        w.fishGameId = -1;
        if (outcome) { outcome->code = FishingCode::ConditionsChanged; outcome->message = "选定的鱼饵已改变，已收竿。"; }
        if (msg) *msg = "选定的鱼饵已改变，已收竿。";
        return false;
      }
      // Consume the exact selected stack. A final unit must free that slot
      // before preflighting the whole reward batch, not an earlier same-kind stack.
      auto& selected = stagedInv[size_t(session.baitSlot)];
      if (--selected.count == 0) selected = InvSlot{};
      planned.baitCost = 1;
    }
  } else {
    // Preserve the direct/Auto simulation's original inventory priority and
    // failure consumption. Only manual sessions choose from the hotbar.
    const bool hasDeluxe = CountItemIn(stagedInv, ItemId::BaitDeluxe) > 0;
    const bool bait = hasDeluxe || CountItemIn(stagedInv, ItemId::Bait) > 0;
    planned.baitCost = bait ? 1 : 0;
    if (bait) {
      TakeItemFrom(stagedInv, hasDeluxe ? ItemId::BaitDeluxe : ItemId::Bait, 1);
    }
  }
  if (resolution == FishingResolution::AutoSimulated &&
      !w.SimulateFishGame(pick, skill, rod, Mix(w.seed ^ uint64_t(pick) ^ uint64_t(today)))) {
    w.inv = stagedInv;
    w.AddSkillXp(SkillId::Fishing, 2);
    w.fishGameId = -1;
    if (msg) *msg = "跑了。";
    if (outcome) {
      outcome->code = FishingCode::Escaped;
      outcome->message = "跑了。";
      outcome->baitCost = planned.baitCost;
      outcome->xpDelta = 2;
    }
    return false;
  }
  const bool hasTreasure = rng.Chance(w.HasProf(SkillId::Fishing, true, 2) ? 0.3f : 0.12f);
  const bool hasTrash = FishIsLegend(pick) ? false : rng.Chance(0.08f);
  if (AddItemTo(stagedInv, fishItem, 1, today, fishQuality) < 1) {
    w.fishGameId = -1;
    if (outcome) { outcome->code = FishingCode::InventoryFull; outcome->message = "背包满了，鱼没有起网。"; }
    if (msg) *msg = "背包满了，鱼没有起网。";
    return false;
  }
  planned.awards.push_back({fishItem, 1, fishQuality, today});
  uint32_t nextLegendCaught = w.legendCaught;
  if (FishIsLegend(pick)) {
    const int li = LegendIndex(pick);
    if (li >= 0) { nextLegendCaught |= (1u << li); planned.legendChanged = true; }
  }
  if (hasTreasure) {
    static_assert(kArtifactN > 0 && kArtifactN <= 64, "artifact mask requires kArtifactN <= 64");
    const int artBase = static_cast<int>(ItemId::ArtFirst);
    uint64_t ownedOrDonated = 0;
    const int museumLimit = ClampInt(w.museumN, 0, kMuseumSlots);
    for (int i = 0; i < museumLimit; ++i) {
      const int idx = static_cast<int>(w.museum[i]) - artBase;
      if (idx >= 0 && idx < kArtifactN) ownedOrDonated |= (1ull << idx);
    }
    for (const auto& s : stagedInv) {
      if (s.count <= 0) continue;
      const int idx = static_cast<int>(s.id) - artBase;
      if (idx >= 0 && idx < kArtifactN) ownedOrDonated |= (1ull << idx);
    }
    ItemId treasure = ItemId::None;
    const int start = rng.Int(0, kArtifactN - 1);
    for (int offset = 0; offset < kArtifactN; ++offset) {
      const int idx = (start + offset) % kArtifactN;
      if ((ownedOrDonated & (1ull << idx)) == 0) {
        treasure = static_cast<ItemId>(artBase + idx);
        break;
      }
    }
    if (treasure == ItemId::None) treasure = ItemId::CopperOre;
    if (AddItemTo(stagedInv, treasure, 1, today) < 1) {
      w.fishGameId = -1;
      if (outcome) { outcome->code = FishingCode::InventoryFull; outcome->message = "背包满了，鱼和奖励没有起网。"; }
      if (msg) *msg = "背包满了，鱼和奖励没有起网。";
      return false;
    }
    planned.awards.push_back({treasure, 1, 0, today});
  }
  if (hasTrash) {
    if (AddItemTo(stagedInv, ItemId::Trash, 1, today) < 1) {
      w.fishGameId = -1;
      if (outcome) { outcome->code = FishingCode::InventoryFull; outcome->message = "背包满了，鱼和奖励没有起网。"; }
      if (msg) *msg = "背包满了，鱼和奖励没有起网。";
      return false;
    }
    planned.awards.push_back({ItemId::Trash, 1, 0, today});
  }
  if ((qualityHook || barbedHook) && rng.Chance(0.2f)) {
    planned.hookBroke = TakeItemFrom(stagedInv, planned.hookUsed, 1);
  }
  if (planned.hookUsed != ItemId::None)
    planned.hookRemaining = CountItemIn(stagedInv, planned.hookUsed);
  w.inv = stagedInv;
  w.lastFish = fishItem;
  w.lastFishQuality = fishQuality;
  w.lastFishTreasure = hasTreasure;
  w.lastFishTrash = hasTrash;
  w.legendCaught = nextLegendCaught;
  const int xpBefore = w.skillXp[int(SkillId::Fishing)];
  w.AddSkillXp(SkillId::Fishing, FishIsLegend(pick) ? 40 : 10);
  planned.xpDelta = w.skillXp[int(SkillId::Fishing)] - xpBefore;
  w.CheckSeasonAchievements();
  w.fishGameId = -1;
  planned.ok = true;
  planned.code = FishingCode::Caught;
  planned.message = std::string("钓上了") + FishName(pick) + "。";
  if (msg) *msg = planned.message;
  if (outcome) *outcome = std::move(planned);
  return true;
}
}  // namespace

bool World::TryCatchFish(std::string* msg) {
  const int n = FishSpeciesCount();
  int pick = fishGameId;
  if (pick < -1 || pick >= n) {
    fishGameId = -1;
    if (msg) *msg = "鱼影已经散了。";
    return false;
  }
  if (pick >= 0 && !FishMatchesNow(*this, pick)) {
    const int li = FishIsLegend(pick) ? LegendIndex(pick) : -1;
    const bool caught = li >= 0 && (legendCaught & (1u << li));
    fishGameId = -1;
    if (msg) *msg = caught ? "这条已经进过一次网。" : "鱼影已经散了。";
    return false;
  }
  if (pick < 0) pick = PickFishIndex();
  if (pick < 0) {
    fishGameId = -1;
    const FishSpotKind spot = CurrentFishSpot(*this);
    for (int i = 0; i < n; ++i) {
      if (!FishIsLegend(i)) continue;
      if (!FishMatchesSpot(*this, i, spot, true)) continue;
      const int li = LegendIndex(i);
      if (li >= 0 && (legendCaught & (1u << li))) {
        if (msg) *msg = "这条已经进过一次网。";
        return false;
      }
    }
    if (msg) *msg = "这会儿这片水没有鱼。";
    return false;
  }
  return CommitFishCatch(*this, pick, FishingResolution::AutoSimulated, msg);
}

bool World::TryResetSkills(std::string* msg) {
  constexpr int kMaxResets = std::numeric_limits<int>::max() / 10000 - 1;
  if (skillResets < 0 || skillResets >= kMaxResets) {
    if (msg) *msg = "雕像已经不再回应了。";
    return false;
  }
  const int64_t cost64 = 10000LL * (static_cast<int64_t>(skillResets) + 1LL);
  if (money < cost64) {
    if (msg) *msg = "雕像要的钱不够。";
    return false;
  }
  money -= static_cast<int>(cost64);
  skillResets++;
  for (int i = 0; i < (int)SkillId::COUNT; ++i) {
    skillProf5[i] = 0;
    skillProf10[i] = 0;
    skillProf[i] = 0;
  }
  RefreshCombatHp();
  if (msg) *msg = "专精洗掉了。";
  return true;
}

bool World::TryDivorce(std::string* msg) {
  if (!HasFlag(flags, Flag::Married)) {
    if (msg) *msg = "没有要离的人。";
    return false;
  }
  // Divorce clears the relationship state as well as the household flags.  Keeping
  // the old heart/event bits made a later re-marriage inherit invisible progress.
  const NpcId oldSpouse = spouseId;
  for (auto& n : npcs) {
    if (n.id != oldSpouse) continue;
    n.relation = 0;
    n.heartSeen = 0;
    n.giftsThisWeek = 0;
    n.giftWeek = -1;
    n.met = false;
    break;
  }
  SetFlag(flags, Flag::Divorced);
  flags &= ~static_cast<uint64_t>(Flag::Married);
  flags &= ~static_cast<uint64_t>(Flag::WeddingDone);
  flags &= ~static_cast<uint64_t>(Flag::Dating);
  spouseId = NpcId::COUNT;
  datingId = NpcId::COUNT;
  weddingOn = -1;
  marriedDays = 0;
  UpdateNpcs();
  if (msg) *msg = "村长把字写进册子。";
  return true;
}

bool World::TryEraseMemory(std::string* msg) {
  if (!HasFlag(flags, Flag::Divorced)) {
    if (msg) *msg = "没有要忘的人。";
    return false;
  }
  flags &= ~static_cast<uint64_t>(Flag::Divorced);
  // The old spouse is already reset by TryDivorce; also clear any stale dating
  // marker so the next relationship starts from a clean state.
  flags &= ~static_cast<uint64_t>(Flag::Dating);
  datingId = NpcId::COUNT;
  SetFlag(flags, Flag::WizardMet);
  if (msg) *msg = "巫师说，潮会把名字冲淡。";
  return true;
}

int World::JojaMembershipPrice() { return 5000; }
int World::JojaRepairPrice(int which) {
  constexpr int prices[] = {8000, 12000, 10000, 15000, 8000, 6000};
  return which >= 0 && which < 6 ? prices[which] : 0;
}

bool World::TryJoinJoja(std::string* msg) {
  if (HasFlag(flags, Flag::JojaMember)) {
    if (msg) *msg = "卡已经在身上。";
    return false;
  }
  if (BundlesDone() >= kBundleCount) {
    if (msg) *msg = "公所已经亮了。潮贸不再收你。";
    return false;
  }
  const int membershipPrice = JojaMembershipPrice();
  if (money < membershipPrice) {
    if (msg) *msg = "会员卡要 5000。";
    return false;
  }
  if (AddItem(ItemId::JojaCard, 1, AbsDay()) < 1) {
    if (msg) *msg = "背包满了，装不下会员卡。";
    return false;
  }
  money -= membershipPrice;
  SetFlag(flags, Flag::JojaMember);
  if (msg) *msg = "潮贸把卡递过来。公所的灯会灭。";
  return true;
}

bool World::TryBuyJojaRepair(int which, std::string* msg) {
  if (!HasFlag(flags, Flag::JojaMember)) {
    if (msg) *msg = "先办会员。";
    return false;
  }
  if (which < 0 || which > 5) {
    if (msg) *msg = "没有这项。";
    return false;
  }
  const int price = JojaRepairPrice(which);
  if ((jojaBought & (1 << which)) != 0) {
    if (msg) *msg = "这项已经修好了。";
    return false;
  }
  const bool alreadyByBundle = JojaRepairDoneByBundle(*this, which);
  if (alreadyByBundle) {
    jojaBought |= (1 << which);
    if ((jojaBought & 63) == 63) SetFlag(flags, Flag::JojaWarehouse);
    CheckSeasonAchievements();
    if (msg) *msg = "这项公所早修好了，潮贸直接帮你核销。";
    return true;
  }
  if (money < price) {
    if (msg) *msg = "钱不够。";
    return false;
  }
  money -= price;
  jojaBought |= (1 << which);
  if (which == 0) SetFlag(flags, Flag::HasMinecart);
  if (which == 1) SetFlag(flags, Flag::HasGreenhouse);
  if (which == 2) SetFlag(flags, Flag::HasQuarry);
  if (which == 3) SetFlag(flags, Flag::HasBus);
  if (which == 4) {
    SetFlag(flags, Flag::HasElevator);
    mineElevator = std::max(mineElevator, 10);
  }
  if (which == 5) flags2 |= static_cast<uint64_t>(Flag2::PondUpgraded);
  if ((jojaBought & 63) == 63) SetFlag(flags, Flag::JojaWarehouse);
  CheckSeasonAchievements();
  if (msg) *msg = "潮贸的人去修了。";
  return true;
}

bool World::TryBuyKeepsake(std::string* msg) {
  if (CountItem(ItemId::Keepsake) > 0) {
    if (msg) *msg = "坠已经有了。";
    return false;
  }
  const bool rain = forecast.weather == Weather::Rain || forecast.weather == Weather::Storm ||
                    forecast.weather == Weather::Typhoon;
  if (!rain) {
    if (msg) *msg = "老人只在雨天摆摊。";
    return false;
  }
  if (money < 5000) {
    if (msg) *msg = "潮誓坠要 5000。";
    return false;
  }
  if (AddItem(ItemId::Keepsake, 1, AbsDay()) < 1) {
    if (msg) *msg = "背包满了，装不下潮誓坠。";
    return false;
  }
  money -= 5000;
  if (msg) *msg = "老人把潮誓坠放进你掌心。";
  return true;
}

bool World::TryInviteMovie(NpcId id, std::string* msg) {
  const int ni = static_cast<int>(id);
  if (ni < 0 || ni >= static_cast<int>(NpcId::COUNT)) {
    if (msg) *msg = "没有这个观众。";
    return false;
  }
  if (!NpcInTown(id, GetSeason(clock.day)) &&
      !(HasFlag(flags, Flag::Married) && id == spouseId)) {
    if (msg) *msg = "这个季节，他不在镇上。";
    return false;
  }
  bool found = false;
  for (const auto& n : npcs)
    if (n.id == id) {
      found = true;
      break;
    }
  if (!found) {
    if (msg) *msg = "没有这个观众。";
    return false;
  }
  if (movieDay == AbsDay()) {
    if (msg) *msg = "今天的电影已经看过了。";
    return false;
  }
  SetFlag(flags, Flag::HasMovie);
  movieGuest = id;
  movieDay = AbsDay();
  const int cap = CanMarry(id) ? kRelationCap : (kFriendHeartMax * kRelationPerHeart);
  for (auto& n : npcs)
    if (n.id == id) {
      // A screening counts as meeting this neighbour. Leave the day's
      // conversation, introductions and their separate quests untouched.
      n.met = true;
      n.relation = ClampInt(n.relation + 8, 0, cap);
      MaybeHeartEvent(n);
      break;
    }
  CheckSeasonAchievements();
  if (msg) *msg = std::string("和") + NpcName(id) + "看完《" + MovieTitle(GetSeason(clock.day)) + "》。";
  return true;
}

bool World::TryChangeAppearance(int look, std::string* msg) {
  appearance = std::max(0, look);
  SetFlag(flags, Flag::WizardMet);
  CheckSeasonAchievements();
  if (msg) *msg = "镜子里换了一个人。";
  return true;
}

bool World::TryDarkShrine(std::string* msg) {
  if (weaponEq == ItemId::ObsidianBlade || CountItem(ItemId::ObsidianBlade) > 0) {
    if (msg) *msg = "暗殿已经给过你黑刃了。";
    return false;
  }
  if (CountItem(ItemId::PrismShard) < 1) {
    if (msg) *msg = "暗殿要一枚棱镜碎片。";
    return false;
  }
  const auto before = inv;
  TakeItem(ItemId::PrismShard, 1);
  if (AddItem(ItemId::ObsidianBlade, 1, AbsDay()) < 1) {
    inv = before;
    if (msg) *msg = "背包满了，黑刃落不进去。";
    return false;
  }
  SetFlag(flags, Flag::WizardMet);
  CheckSeasonAchievements();
  if (msg) *msg = "暗殿收下祭品，还一把黑刃。";
  return true;
}

bool World::TryQiQuest(std::string* msg) {
  // There are four pages in the late-game quest chain.  Replaying a completed
  // page used to mint walnuts indefinitely on every interaction.
  constexpr int kQiQuestPages = 4;
  if (qiQuests >= kQiQuestPages) {
    if (msg) *msg = "雾灯人的任务册暂时没有新页。";
    return false;
  }
  const auto before = inv;
  if (AddItem(ItemId::Walnut, 5, AbsDay()) < 5) {
    if (msg) *msg = "背包满了，装不下金核桃。";
    return false;
  }
  if (qiQuests == 0 && AddItem(ItemId::SeedStar, 1, AbsDay()) < 1) {
    inv = before;
    if (msg) *msg = "先腾出位置收雾灯人的星籽。";
    return false;
  }
  SetFlag(flags, Flag::QiMet);
  SetFlag(flags, Flag::CasinoOpen);
  qiQuests++;
  walnuts = std::min(kWalnutGoal, walnuts + 5);
  if (walnuts >= 10) SetFlag(flags, Flag::IslandOpen);
  CheckSeasonAchievements();
  if (msg) *msg = qiQuests == 1 ? "雾灯人给了五枚金潮果和一粒星籽。"
                                : "雾灯人给了五枚金潮果。";
  return true;
}

bool World::TryCollectWalnut(std::string* msg) {
  if (walnuts >= kWalnutGoal) {
    if (msg) *msg = "鹦鹉已经认全了。";
    return false;
  }
  if (AddItem(ItemId::Walnut, 1, AbsDay()) < 1) {
    if (msg) *msg = "背包满了，装不下金潮果。";
    return false;
  }
  walnuts++;
  if (walnuts >= 10) SetFlag(flags, Flag::IslandOpen);
  CheckSeasonAchievements();
  if (msg) *msg = "又一枚金潮果。";
  return true;
}

bool World::TryForge(std::string* msg) {
  if (scene != Scene::Volcano) {
    if (msg) *msg = "要在火礁顶层。";
    return false;
  }
  if (mineFloor < kVolcanoFloors) {
    if (msg) *msg = "还没到顶。";
    return false;
  }
  if (CountItem(ItemId::PrismShard) < 1) {
    if (msg) *msg = "需要棱镜碎片。";
    return false;
  }
  if (forgeUses > 0 || weaponEq == ItemId::GalaxyBlade || CountItem(ItemId::GalaxyBlade) > 0) {
    if (msg) *msg = "潮光刃已经开过光了。";
    return false;
  }
  const auto before = inv;
  TakeItem(ItemId::PrismShard, 1);
  if (AddItem(ItemId::GalaxyBlade, 1, AbsDay()) < 1) {
    inv = before;
    if (msg) *msg = "背包满了，装不下潮光刃。";
    return false;
  }
  weaponEq = ItemId::GalaxyBlade;
  forgeUses++;
  CheckSeasonAchievements();
  if (msg) *msg = "潮光刃开了光。";
  return true;
}

bool World::TryDouseLava(std::string* msg) {
  if (scene != Scene::Volcano) {
    if (msg) *msg = "要在火礁的熔岩河边。";
    return false;
  }
  if (lavaWet) {
    if (msg) *msg = "这条路已经浇开了。";
    return false;
  }
  const bool hasCan = toolTier[(int)ToolId::Can] >= 0;
  const bool hasKettle = CountItem(ItemId::LavaKettle) > 0;
  if (!hasCan && !hasKettle) {
    if (msg) *msg = "要水壶。";
    return false;
  }
  // A normal watering can is the reusable tool.  The one-shot lava kettle is
  // consumed only when no can is available (useful for an untooled save).
  if (!hasCan && !TakeItem(ItemId::LavaKettle, 1)) {
    if (msg) *msg = "要水壶。";
    return false;
  }
  lavaWet = true;
  if (msg) *msg = "熔岩河嘶了一声，让出一条路。";
  return true;
}

bool World::TryTakeMineElevator(int floor, std::string* msg) {
  const auto landing = PlayPlace(InteractKind::Elevator);
  const int unlockedElev = HasFlag(flags, Flag::HasElevator) ? std::max(mineElevator, 10) : mineElevator;
  if (scene != Scene::Mine || mineKind != MineKind::Town || unlockedElev < 5 ||
      Dist(player, landing.pos) > landing.radius) {
    if (msg) *msg = "先走到已经修通的潮窟电梯旁。";
    return false;
  }
  if (floor < 0 || floor > kMineTownFloors || floor > unlockedElev ||
      (floor != 0 && floor != 1 && floor % 5 != 0)) {
    if (msg) *msg = "电梯还没到过这一层。";
    return false;
  }
  if (floor == 0) {
    ExitInterior();
    if (msg) *msg = "电梯回到地面，海风又来了。";
    return true;
  }
  mineFloor = floor;
  GenerateMineFloor();
  player = InteriorSpawn(Scene::Mine);
  moving = false;
  if (msg) *msg = "电梯到了。";
  return true;
}

bool World::TryPlaceMachine(MachineKind kind, std::string* msg) {
  ItemId kit = ItemId::None;
  bool valid = true;
  switch (kind) {
    case MachineKind::Keg: kit = ItemId::KegKit; break;
    case MachineKind::Jar: kit = ItemId::JarKit; break;
    case MachineKind::Hive: kit = ItemId::HiveKit; break;
    case MachineKind::Tapper: kit = ItemId::TapperKit; break;
    case MachineKind::MushroomBox: kit = ItemId::MushroomBoxKit; break;
    case MachineKind::Recycle: kit = ItemId::RecycleKit; break;
    case MachineKind::Incubator: kit = ItemId::IncubatorKit; break;
    default: valid = false; break;
  }
  if (!valid) {
    if (msg) *msg = "没有这种机具。";
    return false;
  }
  if (!std::isfinite(player.x) || !std::isfinite(player.y) ||
      player.x < -1024.f || player.x > kWorldW + 1024.f ||
      player.y < -1024.f || player.y > kWorldH + 1024.f ||
      (kind != MachineKind::Incubator && scene != Scene::Overworld)) {
    if (msg) *msg = "地方不够再放机具了。";
    return false;
  }
  if (machines.size() >= static_cast<size_t>(kInvSlots)) {
    if (msg) *msg = "地方不够再放机具了。";
    return false;
  }
  for (const auto& old : machines) {
    if (old.kind == kind && Dist(old.pos, player) < float(kTile)) {
      if (msg) *msg = "这里已经放着同样的机具。";
      return false;
    }
  }
  if (kit != ItemId::None && CountItem(kit) < 1) {
    if (msg) *msg = "缺少机具。";
    return false;
  }
  if (kit != ItemId::None) TakeSelectedItem(kit, 1);
  Machine m;
  m.kind = kind;
  m.pos = player;
  machines.push_back(m);
  if (kind == MachineKind::Hive) hiveN++;
  if (kind == MachineKind::Incubator) flags2 |= static_cast<uint64_t>(Flag2::HasIncubator);
  CheckSeasonAchievements();
  if (msg) *msg = "放好了。";
  return true;
}

bool World::TryHarvestMachine(int index, std::string* msg) {
  if (index < 0 || index >= (int)machines.size()) {
    if (msg) *msg = "没有这台。";
    return false;
  }
  Machine& m = machines[index];
  const int today = AbsDay();

  // A non-empty output is in-flight until readyDay.  Never overwrite it with
  // another input; doing so used to destroy the first product for free.
  if (m.output != ItemId::None) {
    if (m.readyDay < 0 || today < m.readyDay) {
      if (msg) *msg = "还在做。";
      return false;
    }
    const uint8_t hq = (m.kind == MachineKind::Hive && hiveHasFlower) ? 2 : 0;
    if (AddItem(m.output, 1, today, hq) < 1) {
      if (msg) *msg = "背包满了，先腾个位置。";
      return false;
    }
    m.output = ItemId::None;
    m.input = ItemId::None;
    m.startDay = -1;
    m.readyDay = -1;
    CheckSeasonAchievements();
    if (msg) *msg = "收上来了。";
    return true;
  }

  const ItemId hand = HotbarItem();
  if (m.kind == MachineKind::Keg) {
    const bool validInput = hand == ItemId::RiceWine || hand == ItemId::Wine ||
                            IsFruitOrBerry(hand) || IsCropHarvest(hand);
    if (!validInput) {
      if (msg) *msg = "酿酒桶要水果、作物或酒。";
      return false;
    }
    if (!TakeSelectedItem(hand, 1)) {
      if (msg) *msg = "酿酒桶要水果、作物或酒。";
      return false;
    }
    m.input = hand;
    m.output = ProcessKeg(hand);
    if (m.output == ItemId::None) m.output = ItemId::Wine;
    m.startDay = today;
    m.readyDay = today + 2;
    if (msg) *msg = "进桶了。";
    return true;
  }
  if (m.kind == MachineKind::Jar) {
    const ItemId out = ProcessJar(hand);
    if (hand == ItemId::None || out == ItemId::None) {
      if (msg) *msg = "制罐机要水果或作物。";
      return false;
    }
    if (!TakeSelectedItem(hand, 1)) {
      if (msg) *msg = "制罐机要水果或作物。";
      return false;
    }
    m.input = hand;
    m.output = out;
    m.startDay = today;
    m.readyDay = today + 1;
    if (msg) *msg = "进罐了。";
    return true;
  }
  if (m.kind == MachineKind::Recycle) {
    if (hand != ItemId::Trash || !TakeSelectedItem(hand, 1)) {
      if (msg) *msg = "回收机要垃圾。";
      return false;
    }
    m.input = hand;
    m.output = ItemId::Stone;
    m.startDay = today;
    m.readyDay = today;
    if (msg) *msg = "垃圾塞进去了。";
    return true;
  }
  if (m.kind == MachineKind::Hive) {
    if (GetSeason(clock.day) == Season::Winter || forecast.weather == Weather::Typhoon) {
      if (msg) *msg = "天寒浪大，蜂箱这阵子不出蜜。";
      return false;
    }
    m.output = ItemId::Honey;
    m.startDay = today;
    m.readyDay = today + 1;
  } else if (m.kind == MachineKind::Tapper) {
    const ItemId sap = FirstTapperSap(fruitTrees);
    if (sap == ItemId::None) {
      if (msg) *msg = "林子里还没有长成的树可以挂碗。";
      return false;
    }
    m.output = sap;
    m.startDay = today;
    m.readyDay = today + 1;
  } else if (m.kind == MachineKind::MushroomBox) {
    m.output = ItemId::Mushroom;
    m.startDay = today;
    m.readyDay = today + 1;
  } else if (m.kind == MachineKind::Incubator) {
    if (msg) *msg = "孵化器等蛋。";
    return false;
  } else {
    if (msg) *msg = "没有这种机具。";
    return false;
  }
  if (msg) *msg = "还在做。";
  return true;
}

const Animal* World::IncubatingEgg() const {
  // One incubator serves both houses, regardless of where the egg is kept.
  for (const auto* herd : {&coopAnimals, &barnAnimals})
    for (const auto& a : *herd)
      if (a.incubating) return &a;
  return nullptr;
}

bool World::TryIncubate(std::string* msg) {
  if (const auto* egg = IncubatingEgg()) {
    if (msg) *msg = std::string(AnimalName(egg->kind)) + "还要孵" +
                    std::to_string(egg->incubateDays) + "天，" +
                    (egg->kind == AnimalKind::Dinosaur ? "到牲口棚看它吧。" : "到鸡舍看它吧。");
    return false;
  }
  const ItemId hand = HotbarItem();
  if (hand != ItemId::Egg && hand != ItemId::DuckEgg && hand != ItemId::DinoEgg &&
      hand != ItemId::VoidEgg && hand != ItemId::BrownEgg) {
    if (msg) *msg = "孵化器要蛋。";
    return false;
  }
  auto& dest = (hand == ItemId::DinoEgg) ? barnAnimals : coopAnimals;
  constexpr size_t kAnimalCapacity = 8;
  if (dest.size() >= kAnimalCapacity) {
    if (msg) *msg = "棚里已经没有空位了。";
    return false;
  }
  if (!TakeSelectedItem(hand, 1)) {
    if (msg) *msg = "孵化器要蛋。";
    return false;
  }
  Animal a;
  if (hand == ItemId::DuckEgg) a.kind = AnimalKind::Duck;
  else if (hand == ItemId::DinoEgg) a.kind = AnimalKind::Dinosaur;
  else if (hand == ItemId::VoidEgg) a.kind = AnimalKind::VoidChicken;
  else if (hand == ItemId::BrownEgg) a.kind = AnimalKind::BrownChicken;
  else a.kind = AnimalKind::Chicken;
  a.incubating = true;
  a.incubateDays = 2;
  a.pos = {40.f + float(dest.size()) * 12.f, 64.f};
  dest.push_back(a);
  CheckSeasonAchievements();
  if (msg) *msg = a.kind == AnimalKind::Dinosaur ? "恐龙蛋入孵了。两天后去牲口棚看它吧。" : "蛋入孵了。两天后去鸡舍看它吧。";
  return true;
}

namespace {
// The animal's disposition is read before petting. A greeting never
// advances the simulation RNG and can't be rerolled by loading a save.
struct PetVoice {
  const char* shy[2];
  const char* calm[3];
  const char* close[3];
  const char* drowsy[2];
};

const char* Greeting(const Animal& animal, int day, int slot, bool drowsy) {
  // Same order as AnimalKind in saves.
  static constexpr PetVoice voices[] = {
      {  // Chicken
          {"白鸡歪着头，拿一只眼睛看你的手。",
           "白鸡向前挪了半步，鸡冠碰到你的指尖。"},
          {"白鸡咯咯两声，把脖子缩成一团。",
           "你刚摸到鸡冠，它就眯起了眼。",
           "白羽毛在你手心里蓬松起来。"},
          {"手一拿开，白鸡就把小脑袋塞了回来。",
           "白鸡在你掌心里找了个最舒服的角度。",
           "它踩上你的鞋尖，咯咯两声，不肯下去。"},
          {"白鸡把头藏进翅膀，露出一点红鸡冠。",
           "你摸到一小团热气。白鸡还闭着眼。"},
      },
      {  // Duck
          {"小鸭把扁嘴搭上来，试了试你手心的温度。",
           "它伸长脖子，又慢慢缩了回来。"},
          {"小鸭眯起眼睛，扁嘴在你袖口压了一下。",
           "你摸摸它的后脑勺，它轻快地应了两声。",
           "它的脖子弯了个弧，正好够你挠挠。"},
          {"小鸭把扁嘴藏进你手心，尾巴还在忙。",
           "你换了一只手，它也换了一边脸。",
           "它紧挨着你的脚。两只脚蹼也并到了一起。"},
          {"扁嘴埋在肩头，轻轻地开合了一下。",
           "小鸭还在打盹，脖子软软地靠着你。"},
      },
      {  // Cow
          {"奶牛凑近闻了闻，鼻尖有点凉。",
           "它停下咀嚼，耳朵转向了你。"},
          {"奶牛一低头，颈下的铃铛也跟着响了。",
           "挠到耳朵后面，奶牛长长地哞了一声。",
           "你顺着额前的毛摸下去，牛鼻子暖烘烘的。"},
          {"奶牛把额头交给你。好沉啊。",
           "它把大脑袋往你怀里送，铃铛响个不停。",
           "它侧过脸来，等你挠另一只耳朵。"},
          {"铃铛轻轻一颤，又静了。奶牛还在打盹。",
           "掌下的牛鼻子，一呼一吸都是热气。"},
      },
      {  // Goat
          {"山羊抬头打量你，短胡子扫过手背。",
           "它把角偏到一边，留了块地方给你摸。"},
          {"你挠了挠下巴，山羊的胡子跟着颤。",
           "两只角中间的毛，摸起来比想象中软。",
           "山羊的耳朵一翘，挨着你的手叫了两声。"},
          {"山羊把额头抵在你手上，轻轻使了点劲。",
           "你往后退了半步，山羊也往前跟了半步。",
           "山羊下巴一抬。嗯，还想再挠一会儿。"},
          {"山羊闭着眼，胡子在你的指缝间轻轻晃。",
           "它只动了一下耳朵，角尖也垂了下来。"},
      },
      {  // BrownChicken
          {"棕鸡踮了踮脚，先看你手里有没有谷粒。",
           "它小心地碰了碰你的手指，才肯把头低下。"},
          {"棕鸡一连叫了三声，最后一声特别轻。",
           "你把棕鸡头顶的一撮乱毛抚平了。",
           "它的羽毛有股晒暖的谷壳味。"},
          {"它把头埋进你手里，只剩一截翘起的尾巴。",
           "掌心空空的。棕鸡还是陪你站了好一会儿。",
           "你刚抚平那撮小卷毛，它又得意地竖起来。"},
          {"棕鸡团成了一个褐色的小面包。",
           "一片棕羽在你指下轻轻起伏。它睡熟了。"},
      },
      {  // VoidChicken
          {"虚空鸡缩了缩脖子。翅膀底下传来一声清响。",
           "紫黑的羽毛贴上来，竟然也是暖的。"},
          {"你摸过它的头顶，耳边多了一声小小的回音。",
           "它叫了两声。第二声像从很远的地方传来。",
           "虚空鸡眯起眼。尾音亮得像一粒小铃铛。"},
          {"它把额头贴上来。你听见了藏在叫声里的和声。",
           "你松开手，它把那声清亮的尾音又送了回来。",
           "一团紫黑色的暖意，稳稳落在你的掌心。"},
          {"暗处响起极轻的一声，像星星掉进了水里。",
           "虚空鸡闭着眼，只留一根翎毛在发颤。"},
      },
      {  // Rabbit
          {"兔子先闻了闻你的指尖，胡须痒痒的。",
           "一只耳朵朝你偏了偏，另一只还竖得笔直。"},
          {"你顺着额头摸过去，两只长耳朵一起垂下来。",
           "小鼻头动了动，兔子在你手底下松软下来。",
           "长耳朵拂过你手背，像一把小刷子。"},
          {"你刚收手，兔子就用鼻尖把你的手顶了回去。",
           "它把下巴搁在你手腕上，连胡须也不动了。",
           "兔子贴着你的鞋坐下，把两只前爪收了起来。"},
          {"兔子做着梦，只有小鼻头还在动。",
           "一只长耳朵轻轻盖住了你的手指。"},
      },
      {  // Sheep
          {"指尖刚陷进羊毛里，一只耳朵就竖了起来。",
           "绵羊转过头来，隔着一圈卷毛看你。"},
          {"摸着摸着，你的手指全埋进了羊毛里。",
           "它拖长声音叫了一声，卷毛也跟着抖。",
           "你拨开蓬松的毛，找到一只暖乎乎的小耳朵。"},
          {"绵羊整个儿靠了上来，像一床会呼吸的被子。",
           "你停在哪一边，它就把哪一边的脸送过来。",
           "它把脸贴在你手心。你的袖口也沾上了羊毛。"},
          {"羊毛随着呼吸慢慢起伏，连耳尖也睡着了。",
           "你轻轻碰了碰鼻尖。绵羊把脸埋得更深了。"},
      },
      {  // Pig
          {"小猪嗅了两下，大概在猜你带了什么。",
           "凉凉的鼻盘碰了碰你，又缩了回去。"},
          {"小猪眯着眼睛，鼻子在你掌心里哼了两声。",
           "耳后有一小块地方，一挠它就哼哼。",
           "小猪先嗅嗅你的手，再把脑袋凑了过来。"},
          {"一只湿鼻子在你手心盖了个圆圆的印。",
           "小猪拱了拱你的袖口，非要你再摸一下。",
           "你朝它伸出手，它把整张脸都挤了进来。"},
          {"小猪睡得很香，鼻子里冒出一声短短的哼。",
           "你摸摸它的耳朵，呼吸声慢了半拍。"},
      },
      {  // Dinosaur
          {"小恐龙歪着头，脖子一点一点伸过来。",
           "指尖碰到一片小鳞，凉凉的。它没躲开。"},
          {"小恐龙闭上眼，喉咙里滚出两个圆圆的音。",
           "你顺着小恐龙的背摸过去，鳞片光滑得像卵石。",
           "它抬头呜了一声，又拐了个弯才停。"},
          {"它把下巴搁在你掌心，尾巴尖也放松了。",
           "小恐龙用额头推着你的手，催你从头再摸一遍。",
           "它认得你的手。没等碰到，眼睛已经闭上了。"},
          {"小恐龙把尾巴圈好，梦里也在轻轻哼着。",
           "你摸到一排安静的小鳞片。小恐龙睡着了。"},
      },
  };
  constexpr int count = sizeof(voices) / sizeof(voices[0]);
  static_assert(count == int(AnimalKind::Dinosaur) + 1);
  const int kind = int(animal.kind);
  if (kind < 0 || kind >= count) return "它靠过来。";
  const PetVoice& voice = voices[kind];
  const auto n = static_cast<unsigned>(day) + static_cast<unsigned>(slot);
  if (drowsy) return voice.drowsy[n % 2];
  if (animal.mood < 50) return voice.shy[n % 2];
  if (animal.mood < 80) return voice.calm[n % 3];
  return voice.close[n % 3];
}
}  // namespace

bool World::TryPetAnimal(int barn, int index, std::string* msg) {
  auto& list = barn ? barnAnimals : coopAnimals;
  if (index < 0 || index >= (int)list.size()) return false;
  Animal& a = list[index];
  if (!a.CanCare()) {
    if (msg) *msg = "还在孵化中。";
    return false;
  }
  if (a.petted) {
    if (msg) *msg = "今天已经摸过了。";
    return false;
  }
  // Petting a grazing animal completes its meal. A queued outing, a
  // blocked site or a neighbouring animal in the same shed never counts.
  if (a.outside && scene == Scene::Overworld) {
    AnimalPresence p;
    if (AnimalPresenceAt({barn, index}, &p) && p.scene == Scene::Overworld) a.fed = true;
  }
  if (msg) {
    const bool drowsy = (scene == Scene::Barn || scene == Scene::Coop) && clock.minute >= 21.f * 60.f;
    *msg = Greeting(a, AbsDay(), index, drowsy);
  }
  a.mood = a.MoodAfterPet();
  a.petted = true;
  if (a.kind == AnimalKind::Dinosaur) CheckSeasonAchievements();
  return true;
}

bool World::TryLetOutAnimals(std::string* msg) {
  const Season s = GetSeason(clock.day);
  const bool rain = forecast.weather == Weather::Rain || forecast.weather == Weather::Storm ||
                    forecast.weather == Weather::Typhoon;
  if (clock.minute < 6.f * 60.f || clock.minute >= 18.f * 60.f) {
    if (msg) *msg = "天晚了，动物留在棚里。";
    return false;
  }
  const bool ok = s != Season::Winter;
  bool hasAdult = false;
  auto update = [&](Animal& a) {
    if (!a.CanCare()) return;
    hasAdult = true;
    a.outside = ok && !rain;
  };
  for (auto& a : coopAnimals) update(a);
  for (auto& a : barnAnimals) update(a);
  if (!hasAdult) {
    if (msg) *msg = "还没有可以放牧的动物。";
    return false;
  }
  if (msg) *msg = ok ? (rain ? "雨天关棚。" : "两处棚舍的动物去吃草了。") : "冬天没有青草。";
  return ok && !rain;
}

void World::TickPlayDaily() {
  TryCollectMeteorShard(nullptr);
  luckToday = int(Mix(seed ^ uint64_t(AbsDay()) * 17) % 5) - 2;
  forecast.luck = luckToday;
  hiveHasFlower = CountItem(ItemId::TideFlower) > 0 || HasFlag(flags, Flag::PlantedStrangeSeed);
  auto scanFlower = [&](const auto& tiles) {
    for (const auto& t : tiles) {
      if (CropIsFlower(t.crop)) {
        hiveHasFlower = true;
        return;
      }
    }
  };
  if (!hiveHasFlower) scanFlower(farm);
  if (!hiveHasFlower) scanFlower(ghFarm);
  if (!hiveHasFlower) scanFlower(islandFarm);
  if (foodBuffDays > 0) {
    foodBuffDays--;
    if (foodBuffDays <= 0) foodBuff = BuffId::None;
  }
  if (clock.year >= 3 && clock.day == 1 && !HasFlag(flags, Flag::GrandpaEval)) {
    SetFlag(flags, Flag::GrandpaEval);
    grandpaCandles = std::clamp(GrandpaScore() / 4, 0, 4);
    if (grandpaCandles >= 4) Discover("外婆龛上四盏灯都亮了。");
  }
  if (HasFlag(flags, Flag::GrandpaEval) && grandpaCandles >= 4 && CanAddItem(ItemId::CrystalOre, 1, AbsDay()))
    AddItem(ItemId::CrystalOre, 1, AbsDay());
  if (weddingOn >= 0 && AbsDay() >= weddingOn) {
    SetFlag(flags, Flag::Married);
    SetFlag(flags, Flag::WeddingDone);
    weddingOn = -1;
    Discover("酒办完了。以后晚上会在小屋。");
  }
  if (HasFlag(flags, Flag::Married)) {
    scarecrowOnFarm = true;
    fenceOk = true;
    for (auto& a : coopAnimals) if (a.CanCare()) a.fed = true;
    for (auto& a : barnAnimals) if (a.CanCare()) a.fed = true;
    if (CountItem(ItemId::FriedEgg) == 0 && CanAddItem(ItemId::FriedEgg, 1, AbsDay()))
      AddItem(ItemId::FriedEgg, 1, AbsDay());
  }
  if (HasFlag(flags, Flag::Married) && marriedDays >= kMarryDaysToChild) {
    if (childCount < 1) {
      childCount = 1;
      if (!HasFlag(flags, Flag::HasChild)) {
        SetFlag(flags, Flag::HasChild);
        Discover("家里多了一个人。很小，睡相像海边长大的。");
      }
    } else if (childCount < 2 && marriedDays >= kMarryDaysToChild * 2) {
      childCount = 2;
      SetFlag(flags, Flag::ChildDove);
    }
  }
  auto hatch = [](Animal& a) {
    if (a.incubating) {
      a.incubateDays--;
      if (a.incubateDays <= 0) {
        Animal newborn;
        newborn.kind = a.kind;
        newborn.pos = a.pos;
        a = newborn;
      }
    }
  };
  for (auto& a : coopAnimals) hatch(a);
  for (auto& a : barnAnimals) hatch(a);
  if (HasFlag(flags, Flag::HasAutoFeed)) {
    for (auto& a : coopAnimals) if (a.CanCare()) a.fed = true;
    for (auto& a : barnAnimals) if (a.CanCare()) a.fed = true;
  }
  const int today = AbsDay();
  const bool hiveAllowed = GetSeason(clock.day) != Season::Winter && forecast.weather != Weather::Typhoon;
  const ItemId tapperSap = FirstTapperSap(fruitTrees);
  for (auto& m : machines) {
    if (m.output != ItemId::None) continue;
    if (m.kind == MachineKind::Hive && hiveAllowed) {
      m.output = ItemId::Honey;
      m.startDay = today;
      m.readyDay = today;
    } else if (m.kind == MachineKind::MushroomBox) {
      m.output = ItemId::Mushroom;
      m.startDay = today;
      m.readyDay = today;
    } else if (m.kind == MachineKind::Tapper && tapperSap != ItemId::None) {
      m.output = tapperSap;
      m.startDay = today;
      m.readyDay = today;
    }
  }
  mushroomCaveDay++;
  if (mushroomCaveDay % 3 == 0 && CanAddItem(ItemId::Mushroom, 1, today))
    AddItem(ItemId::Mushroom, 1, today);
  for (int i = 0; i < (int)fruitTrees.size(); ++i) {
    auto& tree = fruitTrees[i];
    if (tree.stage < 3 && FruitTreeSpaceClear(i)) {
      tree.stage++;
      if (tree.stage == 3 && tree.tapped) tree.sapReadyAbsDay = today + 1;
    }
  }
  Rng ev(Mix(seed ^ uint64_t(today) * 99));
  if (ev.Chance(0.004f)) {
    TriggerSecret(1 + ev.Int(0, 3));
  }
  if (Perfection() >= 99.5f) SetFlag(flags, Flag::Perfection);
}

std::string World::ActPlayKind(const Interactable& it) {
  std::string m;
  switch (it.kind) {
    case InteractKind::Hive:
    case InteractKind::Keg:
    case InteractKind::Jar:
    case InteractKind::MushroomBox:
    case InteractKind::Tapper:
    case InteractKind::RecycleBin: {
      const MachineKind mk = MachineKindOf(it.kind);
      if (it.index < 0 || it.index >= (int)machines.size() ||
          machines[it.index].kind != mk) {
        TryPlaceMachine(mk, &m);
        return m;
      }
      TryHarvestMachine(it.index, &m);
      return m;
    }
    case InteractKind::Elevator:
      if (scene == Scene::Mine && (mineElevator >= 5 || HasFlag(flags, Flag::HasElevator))) {
        return "elevator";  // 触发面板
      }
      return "电梯还没修到这一层。";
    case InteractKind::Minecart:
      if (!HasFlag(flags, Flag::HasMinecart)) return "矿车还没修好。";
      player = MineEntrance(layoutId).pos;
      return "矿车叮一声。";
    case InteractKind::Incubator:
      TryIncubate(&m);
      return m;
    case InteractKind::AutoFeeder:
      if (!autoCollect && HotbarItem() == ItemId::AutoCollectKit && TakeSelectedItem(ItemId::AutoCollectKit, 1)) {
        autoCollect = true;
        return "装上了自动收集器。蛋和奶会自己进箱。";
      }
      if (!HasFlag(flags, Flag::HasAutoFeed)) {
        if (TakeItem(ItemId::AutoFeedKit, 1)) {
          SetFlag(flags, Flag::HasAutoFeed);
          return "装上了自动喂食器。槽里会自己有料。";
        }
        return "需要自动喂食器（可在工作台制作）。";
      }
      if (!autoCollect && TakeItem(ItemId::AutoCollectKit, 1)) {
        autoCollect = true;
        return "装上了自动收集器。蛋和奶会自己进箱。";
      }
      return autoCollect ? "自动喂食器和收集器都在运转。" : "自动喂食器已经在运转。带上自动收集器也可在此安装。";
    case InteractKind::SewerStatue:
      if (scene == Scene::Overworld) {
        EnterScene(Scene::Sewer);
        return "沿着石阶走进水道。";
      }
      TryResetSkills(&m);
      return m;
    case InteractKind::WizardDoor:
      EnterScene(Scene::Wizard);
      return "巫师塔的门是潮声。";
    case InteractKind::MovieDoor:
      EnterScene(Scene::Movie);
      return "影院暗下来。";
    case InteractKind::JojaDoor:
      EnterScene(Scene::Joja);
      if (!HasFlag(flags, Flag::JojaMember) && BundlesDone() < kBundleCount) {
        return "潮贸的灯很白。会员卡 5000 金，买下后公所木牌会失效，改由潮贸修复镇上设施。";
      }
      return "潮贸灯很白。";
    case InteractKind::IslandWarp:
      if (!hasBoat) return "远礁要有修好的船才能去。";
      if (forecast.weather == Weather::Typhoon) return "台风天浪太凶，小船不能往外海开。";
      EnterScene(Scene::Island);
      SetFlag(flags, Flag::IslandOpen);
      CheckSeasonAchievements();
      return "船往南。";
    case InteractKind::VolcanoDoor:
      if (walnuts < 10) return "鹦鹉要先认十枚金潮果，才肯让开火礁的路。";
      mineKind = MineKind::Volcano;
      mineFloor = 1;
      EnterScene(Scene::Volcano);
      GenerateMineFloor();
      SetFlag(flags, Flag::VolcanoOpen);
      return "火礁的风是烫的。";
    case InteractKind::SkullDoor:
      if (scene == Scene::Overworld) {
        if (!HasFlag(flags, Flag::HasBus)) return "荒滩的车还没通。";
        EnterScene(Scene::Desert);
        player = {80.f, 72.f};
        desertVisits++;
        return "沙很白。";
      }
      if (scene != Scene::Desert) return "深穴入口不在这里。";
      mineKind = MineKind::Skull;
      mineFloor = 1;
      EnterScene(Scene::Skull);
      player = {80.f, 72.f};
      GenerateMineFloor();
      return "深穴没有电梯。";
    case InteractKind::QiBoard:
      if (walnuts < 30) return "雾灯人的木牌要三十枚金潮果才会亮。";
      TryQiQuest(&m);
      return m;
    case InteractKind::DesertBus:
      // Kept as a compatibility alias for scripted saves; normal Query uses
      // SkullDoor at the shared bus/cavern landmark.
      if (scene != Scene::Overworld || !HasFlag(flags, Flag::HasBus)) return "车还没来。";
      EnterScene(Scene::Desert);
      player = {80.f, 72.f};
      desertVisits++;
      return "沙很白。";
    case InteractKind::QuarryRock: {
      if (!HasFlag(flags, Flag::HasQuarry)) return "采石场还封着。";
      if (quarryDigsToday >= 6) return "今天的石脉敲得差不多了，明天再来。";
      if (!CanAddItem(ItemId::Stone, 3, AbsDay())) return "背包满了，先腾个位置。";
      std::string blocked;
      if (!TrySpendStamina(6.f * ToolStaminaScale(ToolId::Pick), &blocked)) return blocked;
      AddItem(ItemId::Stone, 3, AbsDay());
      quarryDigsToday++;
      AddSkillXp(SkillId::Mining, 4);
      return "敲下三块石。";
    }
    case InteractKind::GrandpaShrine:
      if (clock.year >= 3) {
        SetFlag(flags, Flag::GrandpaEval);
        const int beforeCandles = grandpaCandles;
        grandpaCandles = std::max(grandpaCandles, std::clamp(GrandpaScore() / 4, 0, 4));
        if (grandpaCandles > beforeCandles) {
          if (beforeCandles < 4 && grandpaCandles >= 4) {
            Discover("外婆龛上四盏灯都亮了。");
          }
          CheckSeasonAchievements();
        }
      }
      return grandpaCandles >= 4 ? "四盏都亮。" : "龛上的灯还不全。";
    case InteractKind::WalnutBush: {
      if (walnutBushToday >= 10) return "这丛金潮果今天已经摘得差不多了，明天再来。";
      if (walnuts >= kWalnutGoal) return "鹦鹉已经认全了。";
      if (!CanAddItem(ItemId::Walnut, 1, AbsDay())) return "背包满了，装不下金潮果。";
      std::string blocked;
      if (!TrySpendStamina(2.f, &blocked)) return blocked;
      if (TryCollectWalnut(&m)) walnutBushToday++;
      return m;
    }
    case InteractKind::Forge:
      TryForge(&m);
      return m;
    case InteractKind::LavaKettleUse:
      TryDouseLava(&m);
      return m;
    case InteractKind::DarkShrine:
      TryDarkShrine(&m);
      return m;
    case InteractKind::MovieSeat: {
      const NpcId guest = (HasFlag(flags, Flag::Married) && spouseId != NpcId::COUNT)
                              ? spouseId
                              : (datingId != NpcId::COUNT ? datingId : NpcId::Zhen);
      TryInviteMovie(guest, &m);
      return m;
    }
    case InteractKind::JojaCounter:
      if (!HasFlag(flags, Flag::JojaMember)) TryJoinJoja(&m);
      else if ((jojaBought & 63) == 63) {
        m = "六项都修好了。";
      } else {
        int pick = -1;
        for (int i = 0; i < 6; ++i) {
          if ((jojaBought & (1 << i)) == 0 && JojaRepairDoneByBundle(*this, i)) {
            pick = i;
            break;
          }
        }
        if (pick < 0) {
          for (int i = 0; i < 6; ++i) {
            if ((jojaBought & (1 << i)) == 0 && money >= JojaRepairPrice(i)) {
              pick = i;
              break;
            }
          }
        }
        if (pick < 0) {
          int bestPrice = std::numeric_limits<int>::max();
          for (int i = 0; i < 6; ++i) {
            if ((jojaBought & (1 << i)) == 0 && JojaRepairPrice(i) < bestPrice) {
              bestPrice = JojaRepairPrice(i);
              pick = i;
            }
          }
        }
        if (pick >= 0) TryBuyJojaRepair(pick, &m);
      }
      return m;
    case InteractKind::ElderShop:
      TryBuyKeepsake(&m);
      return m;
    default:
      return "";
  }
}

int World::GrowNeed(CropId c) const {
  int d = CropDays(c);
  if (d < 3) d = 3;
  if (HasProf(SkillId::Farming, true, 2)) d = std::max(2, (d * 9) / 10);
  return d;
}

int World::MuseumArtifactCount() const {
  int n = 0;
  const int limit = ClampInt(museumN, 0, kMuseumSlots);
  for (int i = 0; i < limit; ++i)
    if (IsArtifact(museum[i])) n++;
  return n;
}

int World::MuseumMineralCount() const {
  int n = 0;
  const int limit = ClampInt(museumN, 0, kMuseumSlots);
  for (int i = 0; i < limit; ++i)
    if (IsMineral(museum[i])) n++;
  return n;
}

bool World::TryDiscoverBook(int i) {
  if (i < 0 || i >= kLostBookN) return false;
  if (lostBooks[i]) return false;
  lostBooks[i] = 1;
  Discover(LostBookTitle(i));
  return true;
}

bool World::TryDiscoverNote(int i) {
  if (i < 0 || i >= kSecretNoteN) return false;
  if (secretNotes[i]) return false;
  secretNotes[i] = 1;
  Discover(std::string("发现纸条：") + SecretNoteReadingTitle(i) + "。可在手账重读。");
  return true;
}

void World::TriggerSecret(int id) {
  secretEvent = id;
  if (id == 1) {
    flags2 |= static_cast<uint64_t>(Flag2::EventUfo);
    Discover("天上有个没见过的灯。");
  } else if (id == 2) {
    flags2 |= static_cast<uint64_t>(Flag2::EventWitch);
    Discover("有人从屋顶飞过去。");
  } else if (id == 3) {
    flags2 |= static_cast<uint64_t>(Flag2::EventMeteor);
    flags2 |= kPendingMeteorShard;
    TryCollectMeteorShard(nullptr);
    Discover("一块亮的东西砸进畦里。");
  } else if (id == 5) {
    flags2 |= static_cast<uint64_t>(Flag2::DevHouse);
    Discover("堤后有一间没上锁的小屋。里面摆着没见过的工具。");
  } else {
    flags2 |= static_cast<uint64_t>(Flag2::EventOwl);
    SetFlag(flags, Flag::SecretOwl);
    Discover("石猫头鹰立在堤上。");
  }
  CheckSeasonAchievements();
}

bool World::HasPendingMeteorShard() const { return (flags2 & kPendingMeteorShard) != 0; }

bool World::TryCollectMeteorShard(std::string* msg) {
  if (!HasPendingMeteorShard()) return false;
  if (AddItem(ItemId::PrismShard, 1, AbsDay()) < 1) {
    if (msg) *msg = "手账旁有棱镜碎片，先腾出位置。";
    return false;
  }
  flags2 &= ~kPendingMeteorShard;
  if (msg) *msg = "收起了手账旁的棱镜碎片。";
  return true;
}

namespace {
constexpr float kNetThreshold = .55f;
constexpr float kNetGainPerSecond = .45f;

// The catalog compares integer minutes, including the final minute.
// An overnight entry such as 18:00–02:00 has no cutoff in the evening.
// Weather, tide and position still go through ValidFishContext every step.
float WindowSeconds(int species, float minute) {
  if (species < 0 || species >= FishSpeciesCount() || !std::isfinite(minute)) return -1.f;
  const auto& fish = FishOf(species);
  if (fish.t1 - fish.t0 >= kMinutesPerDay) return -1.f;
  int last = fish.t1;
  if (last >= kMinutesPerDay) {
    if (minute >= fish.t0) return -1.f;
    last -= kMinutesPerDay;
  }
  return std::max(0.f, float(last + 1) - minute) / kGameMinutesPerRealSecond;
}

struct FishingBaitEffect {
  float lossPerSecond;
  const char* text;
};
FishingBaitEffect FishingBaitEffectFor(FishingBaitKind kind, bool barbed) {
  if (barbed) {
    switch (kind) {
      case FishingBaitKind::Standard:return {.16f,"鱼饵配倒钩：鱼游得更快，脱框每秒回退16个百分点。起网用饵1份。"};
      case FishingBaitKind::Deluxe:return {.10f,"精饵配倒钩：鱼游得更快，脱框每秒回退10个百分点。起网用饵1份。"};
      default:return {.22f,"无饵配倒钩：鱼游得更快，脱框每秒回退22个百分点。"};
    }
  }
  switch(kind) {
    case FishingBaitKind::Standard:return {.12f,"鱼饵：脱离绿条时进度流失更慢，每秒回退12个百分点；成功起网消耗1份。"};
    case FishingBaitKind::Deluxe:return {.06f,"精饵：脱离绿条时进度流失更慢，每秒回退6个百分点；成功起网消耗1份。"};
    default:return {.18f,"无饵也能钓鱼；脱离绿条时每秒回退18个百分点。"};
  }
}
// Use the water clock so that pausing and restoring the game resume the
// same run. A fish heads for cover, then slows as it nears its chosen side.
float SwimTowardCover(const World& w, float dt, bool barbed) {
  const int species = w.fishGameId;
  const float difficulty = float(FishDifficulty(species));
  const uint64_t key = Mix(w.seed ^ (uint64_t(w.AbsDay()) * 0x9e3779b97f4a7c15ull) ^
                           (uint64_t(species + 1) * 0xbf58476d1ce4e5b9ull));
  const float period = 2.8f - .009f * difficulty;
  const float cycle = std::max(w.clock.minute, 0.f) / (kGameMinutesPerRealSecond * period) +
                      float(key & 1023u) / 1024.f;
  const uint64_t beat = static_cast<uint64_t>(cycle);
  const float t = cycle - float(beat);
  Rng run(key ^ (beat * 0x94d049bb133111ebull));
  const float side = run.Chance(.5f) ? 1.f : -1.f;
  const float reach = .099f + .00175f * difficulty + .125f * run.F01();
  // Lake fish linger, river fish nose back against the current, and
  // shoals on the coast travel with one long swell.
  const float phase = 6.2831853f * t * t * (3.f - 2.f*t);
  float drift = .036f * std::sin(phase);
  switch (FishLocation(species)) {
    case FishSpotKind::Lake: drift = .018f * std::sin(phase); break;
    case FishSpotKind::River: drift = .026f * std::sin(phase * 2.f); break;
    default: break;
  }
  const float target = .5f + side * (reach + drift);
  const float speed = (.235f + .0047f * difficulty) * (barbed ? 1.25f : 1.f);
  const float velocity = std::clamp((target - w.fishPos) * 6.f, -speed, speed);
  return std::clamp(w.fishPos + velocity * dt, .05f, .95f);
}
FishingResult FishResult(FishingCode code, const char* message, bool ok = false) {
  FishingResult r; r.code = code; r.message = message; r.ok = ok; return r;
}
int ActualFishSpot(const World& w) {
  if (!std::isfinite(w.player.x) || !std::isfinite(w.player.y) || !w.CanWalk(w.player)) return -1;
  const auto q = w.Query(w.player);
  if (q.kind != InteractKind::FishSpot || q.index < 0 || q.index >= int(FishSpots(w.layoutId).size())) return -1;
  const auto& spot = FishSpots(w.layoutId)[size_t(q.index)];
  if(w.layoutId==LayoutId::Coastal&&w.scene==Scene::Overworld){
    const auto& sites=Geometry(w.layoutId).fishingSites;
    if(size_t(q.index)>=sites.size())return -1;
    const auto& site=sites[size_t(q.index)];
    bool matched=false;
    for(const auto& body:Geometry(w.layoutId).waterBodies)
      if(body.id==site.waterBodyId&&body.kind==spot.water&&GeometryContains(body.polygon,site.cast))matched=true;
    if(!matched)return -1;
    if(spot.water==FishSpotKind::Ocean&&site.cast.y>=GeometryWaterline(w.layoutId,w.WaterlineY(),site.cast.x,w.seed))return -1;
  }

  return spot.scene == w.scene && Dist(w.player, spot.place.pos) <= spot.place.radius ? q.index : -1;
}
void LockFishingBait(World& w) {
  auto& s=w.fishingSession;
  s.baitKind=w.PreparedFishingBait();s.baitSlot=w.hotbarSel;
  const auto& slot=w.inv[size_t(w.hotbarSel)];
  s.baitSlotItem=slot.id;s.baitSlotCount=slot.count;
}
bool ValidFishingBaitContext(const World& w) {
  const auto& s=w.fishingSession;
  if (s.baitSlot<0 || s.baitSlot>=int(w.inv.size()) || w.hotbarSel!=s.baitSlot) return false;
  const auto& slot=w.inv[size_t(s.baitSlot)];
  return slot.id==s.baitSlotItem && slot.count==s.baitSlotCount && s.baitKind==w.PreparedFishingBait();
}
bool ValidFishContext(const World& w) {
  const auto& s = w.fishingSession;
  return s.spot == ActualFishSpot(w) && s.scene == w.scene && s.floor == w.mineFloor &&
      s.mineKind == w.mineKind && Dist(s.actor,w.player) <= .01f &&
      ValidFishingBaitContext(w) && FishMatchesNow(w,w.fishGameId);
}
FishingResult ChangedFishContext(const World& w) {
  if (w.fishGameId >= 0 && w.fishGameId < FishSpeciesCount() && FishIsLegend(w.fishGameId)) {
    const int legend = LegendIndex(w.fishGameId);
    if (legend >= 0 && (w.legendCaught & (1u << legend)))
      return FishResult(FishingCode::LegendAlreadyCaught,"这条已经进过一次网。");
  }
  if (w.FishingWindowSeconds() == 0.f) {
    auto result = FishResult(FishingCode::ConditionsChanged,"错过了这群鱼的活动时段。这次没消耗鱼饵和鱼钩。");
    result.windowClosed = true;
    return result;
  }
  return FishResult(FishingCode::ConditionsChanged,"钓点或鱼的条件已改变，已收竿。");
}
FishingResult FinishFish(World& w, FishingResult result) {
  w.fishGameId = -1; w.fishingSession.phase = FishingPhase::Terminal;
  w.fishingSession.last = result; return result;
}
FishingResult SessionCheck(const World& w, uint64_t id) {
  if (!id || id != w.fishingSession.id) return FishResult(FishingCode::StaleSession,"这次鱼影已经失效。");
  if (w.fishingSession.phase == FishingPhase::Terminal) {
    auto r = w.fishingSession.last; r.replayed = true; return r;
  }
  return FishResult(FishingCode::Active,"",true);
}
}
const char* FishingCodeName(FishingCode code) {
  static const char* names[] = {"idle","active","paused","restored","caught","escaped","cancelled",
    "not_at_spot","unsupported_scene","busy","exhausted","no_fish","invalid_argument",
    "stale_session","inventory_full","conditions_changed","legend_already_caught","recovery_cancelled"};
  const int n = int(code); return n >= 0 && n < int(sizeof(names)/sizeof(*names)) ? names[n] : "invalid_argument";
}
float World::FishingBarHalfWidth() const {
  return .14f + .012f*float(SkillLevel(SkillId::Fishing)) + .02f*float(toolTier[int(ToolId::Rod)]) +
      (foodBuff == BuffId::Fishing ? .08f : 0.f);
}
bool World::FishingInside() const { return std::fabs(fishPos-fishGameBar) <= FishingBarHalfWidth(); }
FishingBaitKind World::PreparedFishingBait() const {
  const ItemId item=HotbarItem();
  return item==ItemId::Bait ? FishingBaitKind::Standard :
      item==ItemId::BaitDeluxe ? FishingBaitKind::Deluxe : FishingBaitKind::None;
}
FishingBaitKind World::SelectedFishingBait() const {
  return fishingSession.phase==FishingPhase::Idle ? PreparedFishingBait() : fishingSession.baitKind;
}
ItemId World::FishingBaitItem() const {
  const auto bait=SelectedFishingBait();
  return bait==FishingBaitKind::Standard ? ItemId::Bait :
      bait==FishingBaitKind::Deluxe ? ItemId::BaitDeluxe : ItemId::None;
}
int World::FishingBaitSlot() const {
  const int slot=fishingSession.phase==FishingPhase::Idle ? hotbarSel : fishingSession.baitSlot;
  return slot>=0 && slot<int(inv.size()) ? slot : -1;
}
int World::FishingBaitRemaining() const {
  const int slot=FishingBaitSlot();const ItemId bait=FishingBaitItem();
  if(slot<0 || bait==ItemId::None || inv[size_t(slot)].id!=bait) return 0;
  return std::max(0,inv[size_t(slot)].count);
}
namespace {
FishingBaitEffect ThisCastEffect(const World& w) {
  const bool landed = w.fishingSession.phase == FishingPhase::Terminal &&
                      w.fishingSession.last.code == FishingCode::Caught;
  const auto hook = landed ? w.fishingSession.last.hookUsed : EquippedHook(w.inv);
  return FishingBaitEffectFor(w.SelectedFishingBait(), hook == ItemId::HookBarbed);
}
}  // namespace
float World::FishingProgressLossRate() const { return ThisCastEffect(*this).lossPerSecond; }
float World::FishingWindowSeconds() const { return WindowSeconds(fishGameId, clock.minute); }
const char* World::FishingBaitEffectText() const { return ThisCastEffect(*this).text; }
const char* World::PreparedFishingBaitEffectText() const {
  return FishingBaitEffectFor(PreparedFishingBait(), EquippedHook(inv) == ItemId::HookBarbed).text;
}
float World::FishingStaminaCost() const { return 8.f*ToolStaminaScale(ToolId::Rod); }

FishingResult World::TryBeginFishing(int spotIndex) {
  if (fishingSession.phase == FishingPhase::Active || fishingSession.phase == FishingPhase::Paused || fishGameId >= 0)
    return FishResult(FishingCode::Busy,"先收起这一杆。");
  if (spotIndex < 0 || spotIndex >= int(FishSpots(layoutId).size()) || ActualFishSpot(*this) != spotIndex)
    return FishResult(FishingCode::NotAtSpot,"先走到安全的钓点旁。");
  if (!std::isfinite(stamina) || stamina <= 0) return FishResult(FishingCode::Exhausted,"没力气了。");
  const int candidate = PickFishIndex();
  if (candidate < 0) return FishResult(FishingCode::NoFish,"这会儿这片水没有鱼。");
  // Do not charge for a cast that cannot even reach the manual haul
  // threshold before the school leaves. Allow one maximum input step.
  const float seconds = WindowSeconds(candidate, clock.minute);
  if (seconds >= 0.f && seconds <= kNetThreshold/kNetGainPerSecond + .05f)
    return FishResult(FishingCode::NoFish,"来不及起网了，这次没扣体力。稍等再抛竿。");
  if (fishingSequence == UINT64_MAX) return FishResult(FishingCode::InvalidArgument,"会话编号已用尽。");
  if (hotbarSel<0 || hotbarSel>=int(inv.size())) return FishResult(FishingCode::InvalidArgument,"快捷栏位置无效。");
  std::string blocked;
  if (!TrySpendStamina(FishingStaminaCost(),&blocked)) return FishResult(FishingCode::Exhausted,blocked.c_str());
  fishGameId=candidate; fishGameBar=.5f; fishGameProg=0; fishPos=.5f;
  fishingSession={}; fishingSession.phase=FishingPhase::Active; fishingSession.id=++fishingSequence;
  fishingSession.spot=spotIndex; fishingSession.scene=scene; fishingSession.actor=player;
  fishingSession.floor=mineFloor; fishingSession.mineKind=mineKind;
  LockFishingBait(*this);
  fishingSession.last=FishResult(FishingCode::Active,"鱼咬了。稳住绿条，达到55%可起网，满条自动起网。",true);
  return fishingSession.last;
}
FishingResult World::StepFishing(uint64_t session, int axis, float dt) {
  if (!std::isfinite(dt) || dt <= 0 || dt > .05f || axis < -1 || axis > 1)
    return FishResult(FishingCode::InvalidArgument,"钓鱼输入无效。");
  auto checked=SessionCheck(*this,session);
  if (!checked.ok || checked.replayed) return checked;
  if (fishingSession.phase == FishingPhase::Paused) return FishResult(FishingCode::Paused,"已暂停。",true);
  if (!ValidFishContext(*this)) return FinishFish(*this,ChangedFishContext(*this));
  const int prevDay = AbsDay();
  const int prevMinute = SafeMinuteInt(clock.minute);
  const Weather prevWeather = forecast.weather;
  const TidePhase prevPhase = tide.phase;
  const bool prevFlats = tide.flatsWalkable;
  const bool prevHasBoat = hasBoat;
  const bool prevInBoat = inBoat;
  const Scene prevScene = scene;
  const int prevFloor = mineFloor;
  const MineKind prevMineKind = mineKind;
  const Vec2 prevPlayer = player;
  const int prevLastVisitorMin = lastVisitorMinute;
  const float prevWaterline = WaterlineY();
  Tick(dt,true,1.f);
  const bool inMineScene =
      scene == Scene::Mine || scene == Scene::Skull || scene == Scene::Volcano;
  const bool stateStable =
      !inMineScene && scene == prevScene && mineFloor == prevFloor &&
      mineKind == prevMineKind && player.x == prevPlayer.x && player.y == prevPlayer.y &&
      AbsDay() == prevDay && SafeMinuteInt(clock.minute) == prevMinute &&
      forecast.weather == prevWeather && tide.phase == prevPhase &&
      tide.flatsWalkable == prevFlats && hasBoat == prevHasBoat && inBoat == prevInBoat &&
      lastVisitorMinute == prevLastVisitorMin;
  bool postValid = false;
  if (stateStable && ValidFishingBaitContext(*this)) {
    if (WaterlineY() == prevWaterline) {
      postValid = true;
    } else {
      bool driftNear = false;
      if (scene == Scene::Overworld) {
        const float r = PickupRadius();
        const float r2 = r * r;
        for (const auto& d : drift) {
          if (d.taken) continue;
          const float dx = player.x - d.pos.x;
          const float dy = player.y - d.pos.y;
          if (dx * dx + dy * dy <= r2) {
            driftNear = true;
            break;
          }
        }
      }
      if (!driftNear) {
        postValid = CanWalk(player);
        if (postValid && layoutId == LayoutId::Coastal && scene == Scene::Overworld) {
          const auto& spots = FishSpots(layoutId);
          const int si = fishingSession.spot;
          if (si < 0 || si >= static_cast<int>(spots.size())) {
            postValid = false;
          } else if (spots[size_t(si)].water == FishSpotKind::Ocean) {
            const auto& site = Geometry(layoutId).fishingSites[size_t(si)];
            if (site.cast.y >= GeometryWaterline(layoutId, WaterlineY(), site.cast.x, seed)) {
              postValid = false;
            }
          }
        }
      } else {
        postValid = ValidFishContext(*this);
      }
    }
  } else {
    postValid = ValidFishContext(*this);
  }
  if (!postValid) return FinishFish(*this,ChangedFishContext(*this));
  const bool hasBarbed = EquippedHook(inv) == ItemId::HookBarbed;
  fishPos = SwimTowardCover(*this, dt, hasBarbed);
  fishGameBar=std::clamp(fishGameBar+float(axis)*dt*(1.05f+.08f*float(toolTier[int(ToolId::Rod)])),.05f,.95f);
  const float lossRate = FishingBaitEffectFor(SelectedFishingBait(), hasBarbed).lossPerSecond;
  fishGameProg=std::max(0.f,fishGameProg+dt*(FishingInside()?kNetGainPerSecond:-lossRate));
  if (fishGameProg >= 1.f) {
    FishingResult result; CommitFishCatch(*this,fishGameId,FishingResolution::PlayerEarned,nullptr,&result);
    return FinishFish(*this,std::move(result));
  }
  return FishResult(FishingCode::Active,"",true);
}
FishingResult World::ConfirmFishing(uint64_t session) {
  auto checked=SessionCheck(*this,session); if (!checked.ok || checked.replayed) return checked;
  if (fishingSession.phase==FishingPhase::Paused) return FishResult(FishingCode::Paused,"先恢复钓鱼。");
  if (!ValidFishContext(*this)) return FinishFish(*this,ChangedFishContext(*this));
  if (fishGameProg < kNetThreshold) return FinishFish(*this,FishResult(FishingCode::Escaped,"还未稳住，鱼跑了。"));
  FishingResult result; CommitFishCatch(*this,fishGameId,FishingResolution::PlayerEarned,nullptr,&result);
  return FinishFish(*this,std::move(result));
}
FishingResult World::CancelFishing(uint64_t session) {
  auto checked=SessionCheck(*this,session); if (!checked.ok || checked.replayed) return checked;
  return FinishFish(*this,FishResult(FishingCode::Cancelled,"已收竿。",true));
}
FishingResult World::PauseFishing(uint64_t session) {
  auto checked=SessionCheck(*this,session); if (!checked.ok || checked.replayed) return checked;
  fishingSession.phase=FishingPhase::Paused; return FishResult(FishingCode::Paused,"已暂停。",true);
}
FishingResult World::ResumeFishing(uint64_t session) {
  auto checked=SessionCheck(*this,session); if (!checked.ok || checked.replayed) return checked;
  if (!ValidFishContext(*this)) return FinishFish(*this,ChangedFishContext(*this));
  fishingSession.phase=FishingPhase::Active; return FishResult(FishingCode::Active,"继续钓鱼。",true);
}
FishingResult World::RecoverFishing() {
  if (fishGameId < 0) { fishingSession={}; return FishResult(FishingCode::Idle,"",true); }
  const int spot=ActualFishSpot(*this);
  if (spot < 0 || !std::isfinite(fishGameProg) || fishGameProg < 0 || fishGameProg >= 1 ||
      !std::isfinite(fishGameBar) || fishGameBar < 0 || fishGameBar > 1 || !std::isfinite(fishPos) || fishPos < 0 || fishPos > 1 ||
      !FishMatchesNow(*this,fishGameId) || fishingSequence==UINT64_MAX ||
      hotbarSel<0 || hotbarSel>=int(inv.size())) {
    fishingSession={}; fishGameId=-1; return FishResult(FishingCode::RecoveryCancelled,"原来的鱼影已失效，已收竿。",true);
  }
  fishingSession={}; fishingSession.phase=FishingPhase::Paused; fishingSession.id=++fishingSequence;
  fishingSession.spot=spot; fishingSession.scene=scene; fishingSession.actor=player;
  fishingSession.floor=mineFloor; fishingSession.mineKind=mineKind;
  LockFishingBait(*this);
  fishingSession.last=FishResult(FishingCode::Restored,"已恢复鱼影，准备好后继续。",true);
  return fishingSession.last;
}

void World::StartFishGame() {
  const auto target = Query(player);
  TryBeginFishing(target.kind == InteractKind::FishSpot ? target.index : -1);
}
void World::TickFishGame(float dt, float holdDir) {
  if (!std::isfinite(holdDir)) return;
  StepFishing(fishingSession.id, holdDir > 0 ? 1 : holdDir < 0 ? -1 : 0, dt);
}

}  // namespace tide
