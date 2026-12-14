#include "World.hpp"
#include "LayoutMigration.hpp"
#include "Catalog.hpp"

#include <algorithm>
#include <atomic>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <iomanip>
#include <iterator>
#include <limits>
#include <sstream>
#include <stdexcept>
#include <streambuf>
#include <string_view>
#include <unordered_map>
#include <utility>

namespace tide {
namespace {

constexpr int kMaxSavedCollectionItems = 4096;

bool FarmFertilizer(ItemId item) {
  return item == ItemId::Fertilizer || item == ItemId::FertilizerFine ||
         item == ItemId::FertilizerBest || item == ItemId::SpeedGro;
}
bool FarmSprinkler(ItemId item) {
  return item == ItemId::SprinklerKit || item == ItemId::SprinklerFine || item == ItemId::SprinklerBest;
}
bool IsRainWeather(Weather w) {
  return w == Weather::Rain || w == Weather::Storm || w == Weather::Typhoon;
}
bool IsMineScene(Scene s) {
  return s == Scene::Mine || s == Scene::Skull || s == Scene::Volcano;
}
void EnsureMobState(MineMob& m) {
  if (m.maxHp <= 0.f) {
    m.maxHp = std::max(1.f, m.hp);
    m.home = m.pos;
  }
}
float WeaponDamageBonus(const World& w) {
  switch (w.weaponEq) {
    case ItemId::GalaxyBlade: return 26.f;
    case ItemId::HolyBlade:
    case ItemId::ObsidianBlade: return 20.f;
    case ItemId::WeaponIrid: return 18.f;
    case ItemId::WeaponGold: return 14.f;
    case ItemId::WeaponIron: return 11.f;
    case ItemId::WeaponCopper: return 8.f;
    case ItemId::Hammer: return 8.f;
    case ItemId::Dagger: return 7.f;
    case ItemId::Sword:
    case ItemId::WeaponPole: return 5.f;
    case ItemId::Sling: return 4.f;
    default:
      return (WeaponKindOf(w.weaponEq) == WeaponKind::None &&
              w.CountItem(ItemId::WeaponPole) > 0)
                 ? 5.f
                 : 0.f;
  }
}
Npc* FindNpc(World& w, NpcId id) {
  const size_t idx = static_cast<size_t>(id);
  if (idx < w.npcs.size() && w.npcs[idx].id == id) return &w.npcs[idx];
  for (auto& n : w.npcs)
    if (n.id == id) return &n;
  return nullptr;
}
const Npc* FindNpc(const World& w, NpcId id) {
  const size_t idx = static_cast<size_t>(id);
  if (idx < w.npcs.size() && w.npcs[idx].id == id) return &w.npcs[idx];
  for (const auto& n : w.npcs)
    if (n.id == id) return &n;
  return nullptr;
}
Vec2 CachedNpcPlaceAt(NpcId id, const Clock& c, const DayForecast& f, bool lowTide,
                      uint64_t flags, LayoutId layout) {
  const Vec2 legacy = NpcPlaceAt(id, c, f, lowTide, flags, LayoutId::Legacy);
  if (layout == LayoutId::Legacy || legacy.x < 0.f || legacy.y < 0.f) return legacy;
  struct CacheKey {
    int layout;
    int id;
    uint32_t xBits;
    uint32_t yBits;
    bool operator==(const CacheKey& o) const {
      return layout == o.layout && id == o.id && xBits == o.xBits && yBits == o.yBits;
    }
  };
  struct CacheHash {
    size_t operator()(const CacheKey& k) const {
      const uint64_t h = (uint64_t(uint32_t(k.layout)) << 32) ^
                         (uint64_t(uint32_t(k.id)) << 16) ^
                         (uint64_t(k.xBits) * 0x9E3779B97F4A7C15ULL) ^ uint64_t(k.yBits);
      return static_cast<size_t>(Mix(h));
    }
  };
  uint32_t xb = 0, yb = 0;
  std::memcpy(&xb, &legacy.x, sizeof(xb));
  std::memcpy(&yb, &legacy.y, sizeof(yb));
  const CacheKey key{static_cast<int>(layout), static_cast<int>(id), xb, yb};
  static thread_local std::unordered_map<CacheKey, Vec2, CacheHash> sCache;
  if (const auto it = sCache.find(key); it != sCache.end()) return it->second;
  const Vec2 mapped = NpcPlaceAt(id, c, f, lowTide, flags, layout);
  if (sCache.size() < 2048) sCache.emplace(key, mapped);
  return mapped;
}
struct SpanBuf final : std::streambuf {
  SpanBuf(const char* ptr, size_t len) {
    char* p = const_cast<char*>(ptr);
    setg(p, p, p + len);
  }
};

// flags2 reserves its low bits for Flag2.  These high ranges persist compact
// collection milestones without changing the save schema.
constexpr int kSeasonCropSeenShift = 16;
constexpr int kCoreRecipeSeenShift = 44;
constexpr int kCoreRecipeCount = 12;
constexpr int kSpecialCropSeenShift = 56;
constexpr uint64_t kHolyBladeClaimedBit = 1ull << 9;
constexpr int kStarfruitEatenShift = 10;
constexpr uint64_t kStarfruitEatenMask = 7ull << kStarfruitEatenShift;
static_assert(kSeasonCropSeenShift + kSeasonCropN <= kCoreRecipeSeenShift,
              "crop and recipe milestone bits must not overlap");
static_assert(kCoreRecipeSeenShift + kCoreRecipeCount <= 64,
              "recipe milestone bits must fit flags2");
static_assert(kSpecialCropSeenShift + 2 <= 64,
              "special crop milestone bits must fit flags2");
static_assert(((kHolyBladeClaimedBit | kStarfruitEatenMask) & (((1ull << 9) - 1ull))) == 0,
              "custom flags2 bits must not overlap Flag2 enum");

int StarfruitEatenCount(uint64_t f2) {
  return static_cast<int>((f2 & kStarfruitEatenMask) >> kStarfruitEatenShift);
}

void RecordStarfruitEaten(uint64_t& f2) {
  const int cur = StarfruitEatenCount(f2);
  if (cur < 5) f2 = (f2 & ~kStarfruitEatenMask) | (uint64_t(cur + 1) << kStarfruitEatenShift);
}

bool IsEquippedProtected(const World& w, ItemId id, int removeQty) {
  if (id == ItemId::None || removeQty <= 0) return false;
  const bool eq = (id == w.weaponEq || id == w.shoes || id == w.rings[0] || id == w.rings[1]);
  return eq && (w.CountItem(id) - removeQty <= 0);
}

bool IsProtectedUniqueItem(ItemId id) {
  return id == ItemId::Keepsake || id == ItemId::GoldenClockKit || id == ItemId::GalaxyBlade ||
         id == ItemId::HolyBlade || id == ItemId::ObsidianBlade || id == ItemId::JojaCard ||
         id == ItemId::LavaKettle || id == ItemId::ParrotToken;
}

bool CanBonusDuplicateMineDrop(ItemId drop) {
  return drop != ItemId::Geode && drop != ItemId::PrismShard &&
         drop != ItemId::SeedAncient && !IsProtectedUniqueItem(drop);
}

bool IsUnderGiantCrop(const FarmTile* tiles, int cols, int rows, int index) {
  if (!tiles || index < 0 || index >= cols * rows || tiles[index].giant) return false;
  const int c = index % cols;
  const int r = index / cols;
  for (int dy = 0; dy <= 2; ++dy) {
    for (int dx = 0; dx <= 2; ++dx) {
      if (dx == 0 && dy == 0) continue;
      const int ac = c - dx;
      const int ar = r - dy;
      if (ac >= 0 && ar >= 0 && tiles[ar * cols + ac].giant) return true;
    }
  }
  return false;
}

uint64_t SeasonCropSeenBit(CropId crop) {
  const int i = static_cast<int>(crop) - 1;
  if (i >= 0 && i < kSeasonCropN) return 1ull << (kSeasonCropSeenShift + i);
  if (crop == CropId::Ancient) return 1ull << kSpecialCropSeenShift;
  if (crop == CropId::Starfruit) return 1ull << (kSpecialCropSeenShift + 1);
  return 0;
}

constexpr uint64_t SeasonCropSeenMask() {
  return ((1ull << kSeasonCropN) - 1ull) << kSeasonCropSeenShift;
}

constexpr uint64_t CoreRecipeSeenMask() {
  return ((1ull << kCoreRecipeCount) - 1ull) << kCoreRecipeSeenShift;
}

constexpr uint64_t CropSeenMask() {
  return SeasonCropSeenMask() | (3ull << kSpecialCropSeenShift);
}
static_assert((kPendingMeteorShard & (CropSeenMask() | CoreRecipeSeenMask())) == 0,
              "pending meteor reward must not overlap collection milestones");

GeometryRect Habitat(LayoutId layout,const char* id){
  for(const auto& r:Geometry(layout).resourceRegions)if(r.id==id)return r.bounds;
  throw std::logic_error("Missing resource habitat");
}
// The coast is sampled at one-unit intervals and objects rest on half-unit
// feet. Test the object itself, not the player's reach on a neighbouring tile.
bool TidalFootExposed(const World& w, Vec2 foot) {
  if (w.layoutId == LayoutId::Legacy) return foot.y >= w.WaterlineY();
  const float x = std::clamp(std::round(foot.x * 2.f) * .5f, 0.f, kWorldW);
  const float left = std::floor(x);
  const float base = w.WaterlineY();
  const float a = GeometryWaterline(w.layoutId, base, left, w.seed);
  const float b = GeometryWaterline(w.layoutId, base, std::min(left + 1.f, kWorldW), w.seed);
  return std::round(foot.y * 2.f) * .5f >= a + (b - a) * (x - left);
}

bool OnRaisedWalk(LayoutId layout, Vec2 point) {
  for (const auto& walk : Geometry(layout).walkSurfaces)
    if (GeometryContains(walk.polygon, point)) return true;
  return false;
}

Vec2 ResourceFoot(LayoutId layout,const char* id,Vec2 point){
  if(layout==LayoutId::Legacy)return point;
  const auto& g=Geometry(layout);
  auto clear=[&](Vec2 p){
    if (OnRaisedWalk(layout, p)) return false;
    for(const auto& water:g.waterBodies)if(water.kind!=FishSpotKind::Ocean&&GeometryContains(water.polygon,p))return false;
    return !GeometryBuildingContains(layout,p);
  };
  if(clear(point))return point;
  const auto r=Habitat(layout,id);
  // No RNG draws, phase tests or state reset: keep the habitat and move only
  // the foot sideways off an authored structure. Actual catalogues have room.
  for(int n=1;n<=160;++n)for(int sign:{-1,1}){
    Vec2 p{point.x+float(sign*n)*4.f,point.y};
    if(p.x>=r.left&&p.x<=r.right&&clear(p))return p;
  }
  throw std::logic_error("Resource habitat has no structure-free position");
}

Vec2 SpecialNpcPosition(Scene scene, NpcId id) {
  if (scene == Scene::Island) {
    if (id == NpcId::Parrot) return {48.f, 48.f};
    if (id == NpcId::Diver) return {80.f, 72.f};
    if (id == NpcId::QQ) return {128.f, 72.f};
  }
  if (scene == Scene::Desert && id == NpcId::QQ) return {48.f, 48.f};
  return {-999.f, -999.f};
}

int FestivalAchievementFor(int day) {
  const int season = ((day - 1) / kDaysPerSeason) % 4;
  const int sd = SeasonDayOf(day);
  if (season == 0) return sd == 13 ? 20 : 21;
  if (season == 1) return sd == 11 ? 22 : 23;
  if (season == 2) {
    if (sd == 15) return 29;
    if (sd == 16) return 24;
    return 25;
  }
  if (sd == 8) return 26;
  if (sd == 15 || sd == 16 || sd == 17) return 27;
  return 28;
}

void AddSaleValue(int64_t& total, int price, int count) {
  if (price <= 0 || count <= 0 || total >= std::numeric_limits<int>::max()) return;
  const int64_t line = static_cast<int64_t>(price) * static_cast<int64_t>(count);
  total = std::min<int64_t>(std::numeric_limits<int>::max(), total + line);
}

int CreditMoney(int& money, int64_t value) {
  money = std::max(0, money);
  if (value <= 0 || money >= std::numeric_limits<int>::max()) return 0;
  const int64_t room = static_cast<int64_t>(std::numeric_limits<int>::max()) - money;
  const int credited = static_cast<int>(std::min(value, room));
  money += credited;
  return credited;
}

bool SavedCollectionIndex(int i) { return i >= 0 && i < kMaxSavedCollectionItems; }

bool SavedRange(int value, int low, int high) { return value >= low && value <= high; }
bool SavedItem(int id) { return SavedRange(id, 0, static_cast<int>(ItemId::COUNT) - 1); }
bool SavedNpc(int id) { return SavedRange(id, 0, static_cast<int>(NpcId::COUNT)); }
bool SavedClock(const Clock& clock) {
  if (clock.year < 1 || !SavedRange(clock.day, 1, kDaysPerYear) ||
      !std::isfinite(clock.minute) || clock.minute < 0 || clock.minute >= kMinutesPerDay)
    return false;
  // Tick() uses an int absolute-minute counter. Leave room for a day rollover.
  const int64_t days = (int64_t(clock.year) - 1) * kDaysPerYear + clock.day - 1;
  return days <= (std::numeric_limits<int>::max() - 2 * kMinutesPerDay) / kMinutesPerDay;
}
bool SavedPosition(Vec2 p) {
  // Off-map NPCs use -999; the margin also accommodates scene transition poses.
  return std::isfinite(p.x) && std::isfinite(p.y) && p.x >= -1024.f && p.y >= -1024.f &&
         p.x <= kWorldW + 1024.f && p.y <= kWorldH + 1024.f;
}
bool SavedSlot(int id, int count, int day, int quality) {
  return SavedItem(id) && count >= 0 && (count == 0 || id != int(ItemId::None)) &&
         day >= 0 && day <= std::numeric_limits<int>::max() / kMinutesPerDay &&
         SavedRange(quality, 0, kQualityTiers - 1);
}

ActionCommitFact ActionContext(const World& w, InteractKind kind, int index, Vec2 target) {
  ActionCommitFact fact;
  fact.targetKind = kind; fact.targetIndex = index;
  fact.originScene = w.scene; fact.originMineKind = w.mineKind;
  fact.actor = w.player; fact.target = target;
  fact.floorBefore = fact.floorAfter = w.mineFloor;
  return fact;
}
void RecordAction(ActionCommitFact* out, const ActionCommitFact& origin, ActionCommitKind kind,
                  int floorAfter, ItemId item = ItemId::None, NpcId npc = NpcId::COUNT) {
  if (!out) return;
  *out = origin; out->kind = kind; out->floorAfter = floorAfter; out->item = item; out->npc = npc;
}

bool IsMuseumSpecimen(ItemId item) {
  return IsArtifact(item) || IsMineral(item) || item==ItemId::Starfish || item==ItemId::RareSpecimen;
}
bool ValidMuseumCollection(const World& w) {
  if (!SavedRange(w.museumN, 0, kMuseumSlots)) return false;
  std::array<bool, static_cast<size_t>(ItemId::COUNT)> seen{};
  for (int i = 0; i < w.museumN; ++i) {
    const ItemId id = w.museum[i];
    if (!IsMuseumSpecimen(id)) return false;
    const size_t idx = static_cast<size_t>(id);
    if (seen[idx]) return false;
    seen[idx] = true;
  }
  return true;
}

bool ValidSavedWorld(const World& w) {
  const auto finiteRange = [](float v, float low, float high) {
    return std::isfinite(v) && v >= low && v <= high;
  };
  const auto date = [](int day) {
    return day >= -1 && day <= std::numeric_limits<int>::max() / kMinutesPerDay;
  };
  const auto slot = [](const InvSlot& s) {
    return SavedSlot(int(s.id), s.count, s.day, int(s.quality));
  };
  const auto tiles = [](const auto& farm) {
    for (const auto& t : farm)
      if (!SavedRange(int(t.crop), 0, int(CropId::COUNT) - 1) ||
          !SavedRange(t.stage, 0, 12) || t.fertTier > 4 || t.sprinklerTier > 3 || t.quality > 3)
        return false;
    return true;
  };
  if (!SavedClock(w.clock) || !SavedPosition(w.player) || !SavedPosition(w.coopPos) ||
      !SavedPosition(w.overworldPos) || !std::isfinite(w.facing) || !std::isfinite(w.coopFacing) ||
      !finiteRange(w.fatigue, 0, 1000000.f) || !finiteRange(w.stamina, 0, kStaminaMax) ||
      !finiteRange(w.hpMax, 1, 1000000.f) || !finiteRange(w.hp, 0, w.hpMax) ||
      !finiteRange(w.ecology, 0, 1) || w.money < 0 ||
      !SavedRange(w.hotbarSel, 0, kInvSlots - 1) || !SavedRange(int(w.scene), 0, int(Scene::Quarry)) ||
      !SavedNpc(int(w.spouseId)) || !SavedNpc(int(w.datingId)) ||
      !SavedNpc(int(w.movieGuest)) || !SavedNpc(int(w.pendingHeartNpc)) ||
      !SavedRange(int(w.farmLayout), 0, int(FarmLayout::Beach)) ||
      !SavedRange(int(w.mineKind), 0, int(MineKind::Volcano)) ||
      !SavedRange(int(w.foodBuff), 0, int(BuffId::COUNT) - 1) ||
      !SavedRange(w.museumN, 0, kMuseumSlots) || !SavedRange(w.childCount, 0, 2) ||
      !SavedRange(w.walnuts, 0, kWalnutGoal) || !SavedRange(w.grandpaCandles, 0, 4) ||
      !SavedRange(w.mineFloor, 0, kMineDeepMax) || !SavedRange(w.mineElevator, 0, kMineTownFloors) ||
      !SavedRange(w.houseLevel, 0, 3) || !SavedRange(w.jojaBought, 0, 63) ||
      !SavedRange(w.skillResets, 0, std::numeric_limits<int>::max() / 10000 - 1) ||
      !SavedRange(w.fishGameId, -1, FishSpeciesCount() - 1) ||
      !finiteRange(w.fishGameBar, 0, 1) || !finiteRange(w.fishGameProg, 0, 2) ||
      !finiteRange(w.fishPos, 0, 1) || !SavedItem(int(w.pondFish)) ||
      !SavedItem(int(w.hutchCritter)) || !SavedItem(int(w.lastFish))) return false;
  for (int n : {w.forageCount, w.shopVisitsWinter, w.winterUniqueVisitors, w.marriedDays,
                w.sandDigsToday, w.shellDigsToday, w.foodBuffDays, w.desertVisits,
                w.qiQuests, w.furnitureOwned, w.forgeUses, w.mushroomCaveDay,
                w.wineJarsLeft, w.diaryCount, w.storyStage,
                w.quarryDigsToday, w.walnutBushToday})
    if (n < 0 || n == std::numeric_limits<int>::max()) return false;
  if (w.knockoutCount < 0 || w.rescueCount < 0) return false;
  if (!SavedRange(w.petHearts, 0, kHeartMax) ||
      w.birdDaysLeft < -1 || w.birdDaysLeft == std::numeric_limits<int>::max()) return false;
  for (int n : {w.qiangBuildDay, w.lastLowSpawnDay, w.lastHighSpawnDay, w.lastPetDay,
                w.weddingOn, w.movieDay, w.festLootDay})
    if (!date(n)) return false;
  for (int xp : w.skillXp)
    if (xp < 0 || xp > std::numeric_limits<int>::max() - 10000) return false;
  for (uint8_t p : w.skillProf5) if (p > 2) return false;
  for (uint8_t p : w.skillProf10) if (p > 2) return false;
  for (int tier : w.toolTier) if (!SavedRange(tier, 0, 4)) return false;
  for (const auto& s : w.inv) if (!slot(s)) return false;
  for (const auto& s : w.bin) if (!slot(s)) return false;
  for (const auto& b : w.bundles) {
    for (ItemId id : b.need) if (!SavedItem(int(id))) return false;
    for (int h : b.have) if (h < 0) return false;
  }
  for (ItemId id : w.rings) if (!SavedItem(int(id))) return false;
  if (!SavedItem(int(w.shoes)) || !SavedItem(int(w.weaponEq)) ||
      !tiles(w.farm) || !tiles(w.ghFarm) || !tiles(w.islandFarm)) return false;
  if (!ValidMuseumCollection(w)) return false;
  for (const auto& p : w.plots)
    if (!SavedPosition(p.pos) || !finiteRange(p.growth, 0, 1) || !date(p.plantDay) ||
        !date(p.lastTendDay) || p.dirtyDays < 0 || p.dirtyDays == std::numeric_limits<int>::max() ||
        !SavedRange(int(p.kind), 0, int(PlotKind::Longline)) || !SavedItem(int(p.crop)))
      return false;
  for (const auto& n : w.npcs)
    if (!SavedPosition(n.pos) || !SavedRange(int(n.id), 0, int(NpcId::COUNT) - 1) ||
        !SavedRange(n.relation, 0, kRelationCap) ||
        !date(n.lastTalkDay) || n.giftsThisWeek < 0 || n.giftsThisWeek == std::numeric_limits<int>::max() ||
        n.giftWeek < -1)
      return false;
  for (const auto& r : w.rocks) if (!SavedPosition(r.pos) || !SavedItem(int(r.hide))) return false;
  for (const auto& b : w.bubbles) if (!SavedPosition(b.pos)) return false;
  for (const auto& d : w.drift) if (!SavedPosition(d.pos) || !SavedItem(int(d.item))) return false;
  for (const auto& c : w.casks) if (!date(c.startDay) || !SavedItem(int(c.item))) return false;
  for (const auto& m : w.machines)
    if (!SavedPosition(m.pos) || !date(m.startDay) || !date(m.readyDay) ||
        !SavedRange(int(m.kind), 0, int(MachineKind::Incubator)) ||
        !SavedItem(int(m.input)) || !SavedItem(int(m.output))) return false;
  for (const auto* animals : {&w.coopAnimals, &w.barnAnimals})
    for (const auto& a : *animals)
      if (!SavedPosition(a.pos) || !SavedRange(int(a.kind), 0, int(AnimalKind::Dinosaur)) ||
          !SavedRange(a.mood, 0, 100) || !SavedRange(a.incubateDays, 0, 1000))
        return false;
  for (const auto& r : w.mineRocks) if (!SavedPosition(r.pos) || !SavedItem(int(r.drop))) return false;
  for (const auto& m : w.mineMobs)
    if (!SavedPosition(m.pos) || !SavedRange(int(m.kind), 0, int(MobKind::Dragon)) ||
        !finiteRange(m.hp, -1000000.f, 1000000.f) ||
        !SavedPosition(m.home) || !SavedPosition(m.attackTarget) ||
        !finiteRange(m.maxHp, 0.f, 1000000.f) || !finiteRange(m.phase, 0.f, 1000.f) ||
        !finiteRange(m.cooldown, 0.f, 10.f) || !finiteRange(m.windup, 0.f, 1.f) ||
        !finiteRange(m.fleeTime, 0.f, 3.f) || (m.fleeing && (m.dead || m.fled)) ||
        ((m.fleeing || m.fled) && (!m.fleeChecked || m.windup != 0.f)) ||
        (m.dead && (m.fled || m.windup != 0.f))) return false;
  if (!finiteRange(w.mineAttackCooldown, 0.f, 10.f) || w.mineStorySeen >= (1u << kMineStoryCount)) return false;
  for (const auto& t : w.fruitTrees)
    if (!SavedPosition(t.pos) || !SavedRange(t.stage, 0, 3) || !SavedItem(int(t.sapKind))) return false;
  if (w.plots.size() > static_cast<size_t>(kMaxSavedCollectionItems) ||
      w.npcs.size() > static_cast<size_t>(kMaxSavedCollectionItems) ||
      w.rocks.size() > static_cast<size_t>(kMaxSavedCollectionItems) ||
      w.bubbles.size() > static_cast<size_t>(kMaxSavedCollectionItems) ||
      w.drift.size() > static_cast<size_t>(kMaxSavedCollectionItems) ||
      w.machines.size() > static_cast<size_t>(kMaxSavedCollectionItems) ||
      w.coopAnimals.size() > static_cast<size_t>(kMaxSavedCollectionItems) ||
      w.barnAnimals.size() > static_cast<size_t>(kMaxSavedCollectionItems) ||
      w.mineRocks.size() > static_cast<size_t>(kMaxSavedCollectionItems) ||
      w.mineMobs.size() > static_cast<size_t>(kMaxSavedCollectionItems) ||
      w.fruitTrees.size() > static_cast<size_t>(kMaxSavedCollectionItems) ||
      w.chests.size() > static_cast<size_t>(kMaxSavedCollectionItems))
    return false;
  for (const auto& c : w.chests) {
    if (!SavedPosition(c.pos) || !SavedRange(int(c.scene), 0, int(Scene::Quarry))) return false;
    for (const auto& s : c.slots) if (!slot(s)) return false;
  }
  return true;
}

bool EligibleDedicated12(const World& w, NpcId id) {
  return w.HeartsOfNpc(id) >= 12 && HasFlag(w.flags, Flag::Married) && w.spouseId == id;
}

bool ValidSave11State(const World& w) {
  const int64_t day = w.AbsDay();
  const int64_t maxDay = (std::numeric_limits<int>::max() - 2 * kMinutesPerDay) / kMinutesPerDay;
  for (const auto& tree : w.fruitTrees) {
    if (tree.tapped && tree.stage >= 3) {
      if (tree.sapReadyAbsDay < 0 || tree.sapReadyAbsDay > day + 1 ||
          tree.sapReadyAbsDay > maxDay + 1) return false;
    } else if (tree.sapReadyAbsDay != -1) return false;
  }
  for (auto mask : w.dedicatedHeartDelivered) if (mask > 63) return false;
  switch (w.pendingHeartKind) {
    case HeartPendingKind::None:
      if (!w.pendingHeart.empty() || w.pendingHeartNpc != NpcId::COUNT ||
          w.pendingHeartThreshold != 0 || w.pendingHeartRevision != 0) return false;
      break;
    case HeartPendingKind::Legacy:
      if (w.pendingHeart.empty() || !SavedRange(int(w.pendingHeartNpc), 0, int(NpcId::COUNT)-1) ||
          w.pendingHeartThreshold != 0 || w.pendingHeartRevision != 0) return false;
      break;
    case HeartPendingKind::Dedicated: {
      const int index = DedicatedHeartIndex(w.pendingHeartNpc);
      if (index < 0 || w.pendingHeart.empty() || w.pendingHeartRevision != 1 ||
          w.pendingHeartThreshold < 2 || w.pendingHeartThreshold > 12 ||
          w.pendingHeartThreshold % 2 != 0 ||
          (w.dedicatedHeartDelivered[index] & (1u << (w.pendingHeartThreshold / 2 - 1)))) return false;
      break;
    }
    default: return false;
  }
  if (!SavedNpc(int(w.legacyHeartArchiveNpc))) return false;
  if (!w.hasLegacyHeartArchive) {
    if (w.legacyHeartArchiveNpc != NpcId::COUNT || !w.legacyHeartArchiveText.empty()) return false;
  } else {
    const bool noNpc = w.legacyHeartArchiveNpc == NpcId::COUNT;
    if (noNpc == w.legacyHeartArchiveText.empty()) return false;
  }
  return true;
}

// Read quoted strings directly from the stream (legacy text may contain newlines).
// Only the suffix after the closing token is restricted to horizontal whitespace.
bool FinishSave11Record(std::istream& in) {
  for (;;) {
    const int c = in.peek();
    if (c == '\n') { in.get(); return true; }
    if (c == ' ' || c == '\t' || c == '\r') { in.get(); continue; }
    return false;
  }
}

bool WriteSaveAtomically(const std::string& path, const std::string& data) {
  namespace fs = std::filesystem;
  const fs::path target(path);
  if (target.filename().empty()) return false;
  const fs::path parent = target.has_parent_path() ? target.parent_path() : fs::path(".");
  static std::atomic<uint64_t> sequence{0};
  fs::path scratch;
  std::error_code ec;
  // Reserving a directory atomically avoids temporary-name collisions between
  // concurrent processes. It is next to the save, on the same filesystem.
  for (int tries = 0; tries < 64; ++tries) {
    const auto stamp = std::chrono::steady_clock::now().time_since_epoch().count();
    const fs::path candidate = parent / ("." + target.filename().string() + ".tmp-" +
        std::to_string(stamp) + "-" + std::to_string(sequence.fetch_add(1)));
    if (fs::create_directory(candidate, ec)) { scratch = candidate; break; }
    if (ec) return false;
  }
  if (scratch.empty()) return false;
  const fs::path temporary = scratch / "save";
  struct Cleanup {
    fs::path file, directory;
    ~Cleanup() {
      std::error_code ignored;
      fs::remove(file, ignored);
      fs::remove(directory, ignored);
    }
  } cleanup{temporary, scratch};
  std::ofstream file(temporary, std::ios::binary | std::ios::trunc);
  if (!file) return false;
  file.write(data.data(), static_cast<std::streamsize>(data.size()));
  file.flush();
  const bool written = file.good();
  file.close();
  if (!written || file.fail()) return false;
  fs::rename(temporary, target, ec);
  return !ec;
}

ItemId RandomHide(Rng& rng, float ecology, bool rareOk) {
  const float r = rng.F01();
  if (rareOk && r > 0.97f && ecology > 0.6f) return ItemId::RareSpecimen;
  if (r > 0.92f && ecology > 0.5f) return ItemId::Octopus;
  if (r > 0.80f) return ItemId::Grouper;
  if (r > 0.62f) return ItemId::Urchin;
  if (r > 0.40f) return ItemId::Starfish;
  if (r > 0.22f) return ItemId::Snail;
  return ItemId::None;
}

ItemId RandomSand(Rng& rng, bool bubble, bool shellBed, Season season) {
  if (bubble) {
    if (shellBed) return rng.Chance(0.45f) ? ItemId::FlowerClam : ItemId::Clam;
    if (rng.Chance(0.75f)) return ItemId::FlowerClam;
    return ItemId::Clam;
  }
  if (shellBed && rng.Chance(0.35f)) return ItemId::FlowerClam;
  if (season == Season::Spring && rng.Chance(0.22f)) return ItemId::RazorClam;
  if (rng.Chance(0.28f)) return ItemId::Sandworm;
  if (rng.Chance(0.18f)) return ItemId::Clam;
  if (rng.Chance(0.12f)) return ItemId::Snail;
  return ItemId::None;
}

}  // namespace

void World::Init(uint64_t worldSeed) { InitForLayout(worldSeed,kCurrentLayoutId); }

void World::InitForLayout(uint64_t worldSeed, LayoutId layout) {
  Geometry(layout);
  fishingSession = {}; fishingSequence = 0;
  *this = World{};
  layoutId=layout;
  if(layoutId==LayoutId::Coastal)coopPos=Geometry(layoutId).playerSpawn+Vec2{8,0};
  if(layoutId==LayoutId::Coastal)overworldPos=Geometry(layoutId).playerSpawn;
  seed = worldSeed ? worldSeed : 20260828ull;
  clock = Clock{1, 1, 6 * 60.f};
  forecast = ForecastForDay(seed, clock.year, clock.day);
  forecast.luck = luckToday;
  tide = ComputeTide(clock, forecast.weather);
  lastPhase = tide.phase;
  if (tide.phase == TidePhase::High || tide.height > 0.55f) SetFlag(flags, Flag::FirstHighTide);
  player = Geometry(layoutId).playerSpawn;
  money = 86;
  ecology = 0.72f;
  SetFlag(flags, Flag::ShopOpened);

  wineJarsLeft = kWineJarCharges;
  sandDigsToday = 0;
  lastHighSpawnDay = -1;
  knockoutCount = 0;
  rescueCount = 0;
  quarryDigsToday = 0;
  walnutBushToday = 0;

  AddItem(ItemId::Bait, 6, AbsDay());
  AddItem(ItemId::SeedClam, 3, AbsDay());
  AddItem(ItemId::OysterSpat, 2, AbsDay());
  AddItem(ItemId::RiceWine, 2, AbsDay());
  AddItem(ItemId::Seaweed, 2, AbsDay());
  AddItem(ItemId::SeedGreens, 8, AbsDay());
  AddItem(ItemId::SeedMelon, 4, AbsDay());
  AddItem(ItemId::SeedTaro, 4, AbsDay());
  AddItem(ItemId::SeedRadish, 4, AbsDay());
  AddItem(ItemId::Wood, 40, AbsDay());
  AddItem(ItemId::Stone, 20, AbsDay());
  AddItem(ItemId::WeaponPole, 1, AbsDay());
  stamina = kStaminaMax;
  hp = kHpMax;
  hpMax = kHpMax;
  SetFlag(flags, Flag::HasPet);
  scarecrowOnFarm = true;
  SetFlag(flags, Flag::HasScarecrow);
  InitBundles();
  InitAnimals();
  fruitTrees.clear();
  for (int i = 0; i < kFruitTreeN; ++i) {
    FruitTree t{FruitTreePos(i, layoutId), 3, true, false, false,
                (i % 3 == 0) ? ItemId::MapleSyrup : (i % 3 == 1) ? ItemId::OakResin : ItemId::PineTar};
    t.sapReadyAbsDay = AbsDay();  // One prefilled starting bowl, not a reusable fallback.
    fruitTrees.push_back(t);
  }
  chests.clear();
  chests.push_back(Chest{InteriorChest().pos, Scene::Home, {}});
  RefreshQuests();

  const auto clamRegion=Habitat(layoutId,"clam_beds");
  const Vec2 clam0{clamRegion.left,clamRegion.top};
  for (int i = 0; i < 6; ++i)
    plots.push_back(Plot{PlotKind::ClamBed, {clam0.x + (i % 3) * 16, clam0.y + (i / 3) * 16}, false});
  const auto oysterRegion=Habitat(layoutId,"oyster_racks");
  const Vec2 oy{oysterRegion.left,oysterRegion.top};
  for (int i = 0; i < 4; ++i)
    plots.push_back(Plot{PlotKind::OysterRack, {oy.x + i * 16, oy.y}, false});
  const auto seaweedRegion=Habitat(layoutId,"seaweed_ropes");
  const Vec2 sw{seaweedRegion.left,seaweedRegion.top};
  for (int i = 0; i < 4; ++i)
    plots.push_back(Plot{PlotKind::SeaweedRope, {sw.x + i * 16, sw.y}, false});
  plots.push_back(Plot{PlotKind::CrabCage, {88, 76}, false});
  plots.push_back(Plot{PlotKind::Longline, {112, 64}, false});

  Rng rng(seed ^ 0xC0FFEE);
  for (int i = 0; i < 8; ++i) {
    Rock r;
    r.pos = {24.f + rng.F01() * 120.f, 108.f + rng.F01() * 52.f};
    r.hide = RandomHide(rng, ecology, false);
    r.pos=ResourceFoot(layoutId,"rocks",r.pos);
    rocks.push_back(r);
  }

  for (int i = 0; i < (int)NpcId::COUNT; ++i) {
    Npc n;
    n.id = static_cast<NpcId>(i);
    n.pos = NpcHome(n.id, layoutId);
    npcs.push_back(n);
  }
  UpdateNpcs();
  Discover("钥匙还是热的。铺子的门，侧着肩就能推开。");
}

void World::InitBaseForLoad(uint64_t worldSeed, LayoutId layout) {
  Geometry(layout);
  fishingSession = {};
  fishingSequence = 0;
  *this = World{};
  layoutId = layout;
  const auto& g = Geometry(layoutId);
  if (layoutId == LayoutId::Coastal) {
    coopPos = g.playerSpawn + Vec2{8, 0};
    overworldPos = g.playerSpawn;
  }
  seed = worldSeed ? worldSeed : 20260828ull;
  clock = Clock{1, 1, 6 * 60.f};
  player = g.playerSpawn;
  money = 0;
  flags = 0;
  forageCount = 0;
  ecology = 0.72f;
  wineJarsLeft = kWineJarCharges;
  sandDigsToday = 0;
  lastHighSpawnDay = -1;
  stamina = kStaminaMax;
  hp = kHpMax;
  hpMax = kHpMax;
  InitBundles();
  RefreshQuests();

  plots.reserve(16);
  const auto clamRegion = Habitat(layoutId, "clam_beds");
  const Vec2 clam0{clamRegion.left, clamRegion.top};
  for (int i = 0; i < 6; ++i)
    plots.push_back(Plot{PlotKind::ClamBed, {clam0.x + (i % 3) * 16, clam0.y + (i / 3) * 16}, false});
  const auto oysterRegion = Habitat(layoutId, "oyster_racks");
  const Vec2 oy{oysterRegion.left, oysterRegion.top};
  for (int i = 0; i < 4; ++i)
    plots.push_back(Plot{PlotKind::OysterRack, {oy.x + i * 16, oy.y}, false});
  const auto seaweedRegion = Habitat(layoutId, "seaweed_ropes");
  const Vec2 sw{seaweedRegion.left, seaweedRegion.top};
  for (int i = 0; i < 4; ++i)
    plots.push_back(Plot{PlotKind::SeaweedRope, {sw.x + i * 16, sw.y}, false});
  plots.push_back(Plot{PlotKind::CrabCage, {88, 76}, false});
  plots.push_back(Plot{PlotKind::Longline, {112, 64}, false});

  rocks.reserve(8);
  Rng rng(seed ^ 0xC0FFEE);
  for (int i = 0; i < 8; ++i) {
    Rock r;
    r.pos = {24.f + rng.F01() * 120.f, 108.f + rng.F01() * 52.f};
    r.hide = RandomHide(rng, ecology, false);
    r.pos = ResourceFoot(layoutId, "rocks", r.pos);
    rocks.push_back(r);
  }

  npcs.reserve(static_cast<size_t>(NpcId::COUNT));
  for (int i = 0; i < (int)NpcId::COUNT; ++i) {
    Npc n;
    n.id = static_cast<NpcId>(i);
    npcs.push_back(n);
  }
}

void World::Discover(const std::string& msg) {
  toasts.push_back(Toast{msg, 0});
  if (toasts.size() > 6) toasts.erase(toasts.begin());
  thought = msg;
}

void World::Tick(float dtReal, bool timeFlowing, float timeScale) {
  if (!std::isfinite(dtReal) || dtReal <= 0.f) return;
  for (auto& t : toasts) t.age += dtReal;
  toasts.erase(std::remove_if(toasts.begin(), toasts.end(),
                              [](const Toast& t) { return t.age > 6.5f; }),
               toasts.end());
  if (!timeFlowing) return;
  if (!std::isfinite(timeScale) || timeScale < 0.f) return;
  const float deltaMin = dtReal * kGameMinutesPerRealSecond * timeScale;
  if (!std::isfinite(deltaMin)) return;
  mineAttackCooldown = std::max(0.f, mineAttackCooldown - dtReal);
  TickMineCombat(dtReal);

  const TidePhase before = tide.phase;
  const int oldDay = AbsDay();
  const int64_t oldAbsMin =
      static_cast<int64_t>(oldDay) * kMinutesPerDay + static_cast<int64_t>(SafeMinuteInt(clock.minute));
  const bool oldFlats = tide.flatsWalkable;
  clock.minute += deltaMin;
  while (clock.minute >= kMinutesPerDay) {
    clock.minute -= kMinutesPerDay;
    AdvanceDay();
    const bool unsafeMidnight =
        IsMineScene(scene) || inBoat ||
        (scene == Scene::Overworld && player.y < Geometry(layoutId).dikeTop) ||
        stamina <= 20.f || fatigue >= 40.f;
    if (scene != Scene::Home && unsafeMidnight &&
        fishingSession.phase != FishingPhase::Active &&
        fishingSession.phase != FishingPhase::Paused) {
      inBoat = false;
      sitting = false;
      moving = false;
      mineAttackCooldown = 0.f;
      EnterScene(Scene::Home);
      player = InteriorBed().pos;
      clock.minute = std::max(clock.minute, 5.f * 60.f + 30.f);
      fatigue = 0.f;
      const float safeStamina = std::isfinite(stamina) ? stamina : 0.f;
      const float safeHpMax = (std::isfinite(hpMax) && hpMax >= 1.f) ? hpMax : kHpMax;
      const float safeHp = std::isfinite(hp) ? hp : 0.f;
      stamina = std::clamp(std::max(safeStamina, kStaminaMax * 0.5f), 0.f, kStaminaMax);
      hp = std::clamp(std::max(safeHp, safeHpMax * 0.7f), 1.f, safeHpMax);
      Discover("夜深未归，有人顺路把你送回屋里。");
    }
  }
  tide = ComputeTide(clock, forecast.weather);
  // The flats open partway through Falling, before the Low phase. Populate
  // this day's shore before the first reachable interaction, even without
  // a phase change, so Low cannot wipe a turned rock or award it twice.
  if (tide.phase != before || oldFlats != tide.flatsWalkable ||
      (tide.flatsWalkable && oldDay != AbsDay()))
    OnTideEdge(before, tide.phase);
  lastPhase = tide.phase;

  if (scene == Scene::Overworld) {
    const auto& g = Geometry(layoutId);
    const bool typhoonAtSea = (forecast.weather == Weather::Typhoon && player.y < g.dikeTop);
    const bool drownedOnFlats = (!inBoat && player.y < g.dikeTop && !CanWalk(player));
    if (typhoonAtSea || drownedOnFlats) {
      inBoat = false;
      sitting = false;
      moving = false;
      Vec2 safe = DikeSit(layoutId).pos;
      if (!CanWalk(safe)) safe = g.playerSpawn;
      player = safe;
      const float safeStamina = std::isfinite(stamina) ? stamina : 0.f;
      stamina = std::clamp(safeStamina - 10.f, 0.f, kStaminaMax);
      if (rescueCount < std::numeric_limits<int>::max()) rescueCount++;
      Discover(typhoonAtSea ? "风浪太大，人被拉回了堤坝。" : "涨潮了，赶紧退回堤坝上。");
    }
  }

  fatigue = std::max(0.f, fatigue - dtReal * 0.8f);
  if (sitting) fatigue = std::max(0.f, fatigue - dtReal * 4.f);

  const int64_t newAbsMin =
      static_cast<int64_t>(AbsDay()) * kMinutesPerDay + static_cast<int64_t>(SafeMinuteInt(clock.minute));
  if (newAbsMin != oldAbsMin || tide.flatsWalkable != oldFlats) UpdateNpcs();
  MaybeShopVisitor();
  MaybeFinishBoat();
}

void World::MineStory(int chapter) {
  if (chapter < 0 || chapter >= kMineStoryCount || (mineStorySeen & (1u << chapter))) return;
  mineStorySeen |= 1u << chapter;
  Discover(MineStoryText(chapter));
}

float World::MineIncomingDamage() const {
  float hit = (6.f + float(mineFloor) * 0.08f) *
      (HasProf(SkillId::Combat, true, 1) ? 0.7f : 1.f) *
      (shoes == ItemId::ShoeMine ? 0.75f : (shoes != ItemId::None ? 0.9f : 1.f));
  if (WearingRing(ItemId::RingDef)) hit *= 0.85f;
  if (foodBuff == BuffId::Defense) hit *= 0.8f;
  return std::max(0.f, hit);
}

void World::TickMineCombat(float dt) {
  // Use real seconds and bounded substeps, including the native auto-player's
  // larger ticks. Pauses never call this method through Tick(timeFlowing=false).
  if (!std::isfinite(dt) || dt <= 0.f || !IsMineScene(scene)) return;
  bool anyActive = false;
  for (const auto& m : mineMobs) {
    if (!m.dead && !m.fled) {
      anyActive = true;
      break;
    }
  }
  if (!anyActive) return;
  const Scene combatScene = scene;
  while (dt > 0.000001f && scene == combatScene) {
    const float step = std::min(dt, 0.05f);
    dt -= step;
    for (size_t i = 0; i < mineMobs.size(); ++i) {
      auto& m = mineMobs[i];
      if (m.dead || m.fled) continue;
      EnsureMobState(m);
      m.phase = std::fmod(m.phase + step, 1000.f);
      m.cooldown = std::max(0.f, m.cooldown - step);
      const float pdx = m.pos.x - player.x;
      const float pdy = m.pos.y - player.y;
      const float dist2 = pdx * pdx + pdy * pdy;
      const bool flying = m.kind == MobKind::Bat || m.kind == MobKind::Ghost ||
                          m.kind == MobKind::Serpent || m.kind == MobKind::Dragon;
      const float speed = flying ? 17.f : (m.kind <= MobKind::SlimeYellow ? 10.f : 12.f);
      Vec2 target = m.home;
      float moveSpeed = speed;
      if (m.fleeing) {
        m.windup = 0.f;
        m.fleeTime += step;
        if (m.fleeTime >= 2.5f) { m.fled = true; m.fleeing = false; continue; }
        float fx = pdx;
        float fy = pdy;
        if (dist2 > 1e-4f) {
          const float scale = 40.f / std::sqrt(dist2);
          fx *= scale;
          fy *= scale;
        } else {
          fx = 40.f;
          fy = 0.f;
        }
        target = {m.pos.x + fx, m.pos.y + fy};
        moveSpeed *= 1.6f;
      } else if (m.windup > 0.f) {
        m.windup = std::max(0.f, m.windup - step);
        if (m.windup == 0.f) {
          m.cooldown = flying ? 1.8f : 2.2f;
          // The strike is committed to its marked spot: moving out is a dodge.
          const float adx = player.x - m.attackTarget.x;
          const float ady = player.y - m.attackTarget.y;
          if (adx * adx + ady * ady <= 49.f && dist2 <= 196.f) {
            if (!std::isfinite(hp)) hp = 0.f;
            hp -= MineIncomingDamage();
            const float safeHpMax = (std::isfinite(hpMax) && hpMax >= 1.f) ? hpMax : kHpMax;
            if (hp < safeHpMax * 0.3f) MineStory(5);
            if (hp <= 0.f) { KnockOut(); return; }
          }
        }
        continue;
      } else if (const float aggroR = flying ? 42.f : 34.f; dist2 <= aggroR * aggroR) {
        MineStory(0);
        if (mineKind == MineKind::Town) {
          if (mineFloor >= 20) MineStory(2);
          if (mineFloor >= 40) MineStory(3);
          if (mineFloor >= 80) MineStory(4);
        }
        if (dist2 <= 100.f && m.cooldown <= 0.f) {
          m.attackTarget = player;
          m.windup = flying ? 0.55f : 0.7f;
          continue;
        }
        target = player;
        if (dist2 <= 56.25f) continue;
      } else {
        // Small, asymmetric patrols remain near the original nest.
        target = {m.home.x + std::sin(m.phase * 0.65f + float(i) * 2.f) * 5.f,
                  m.home.y + std::cos(m.phase * 0.43f + float(i)) * 3.f};
        moveSpeed *= 0.35f;
      }
      const float tdx = target.x - m.pos.x;
      const float tdy = target.y - m.pos.y;
      const float td2 = tdx * tdx + tdy * tdy;
      if (td2 > 0.0001f) {
        const float d = std::sqrt(td2);
        const float amount = std::min(1.f, moveSpeed * step / d);
        m.pos.x = std::clamp(m.pos.x + tdx * amount, 18.f, 142.f);
        m.pos.y = std::clamp(m.pos.y + tdy * amount, 26.f, 86.f);
      }
    }
  }
}

void World::AdvanceTo(float minuteOfDay, int addDays) {
  if (!std::isfinite(minuteOfDay)) minuteOfDay = 6.f * 60.f;
  const TidePhase before = tide.phase;
  // A same-day rest may skip the entire high tide. It must not leave a
  // forgotten rock open until tomorrow, or grant another day's catch.
  if (addDays == 0 && tide.flatsWalkable && minuteOfDay >= clock.minute + tide.minutesToNextHigh)
    PutBackForgottenRocks();
  for (int i = 0; i < addDays; ++i) AdvanceDay();
  clock.minute = minuteOfDay;
  tide = ComputeTide(clock, forecast.weather);
  OnTideEdge(before, tide.phase);
  lastPhase = tide.phase;
  RestoreStamina();
  UpdateNpcs();
}

namespace {
// The preview and the action share this target calculation. Dawn means the
// next 05:30, which can be later on the same calendar day before dawn.
bool ResolveSleepTarget(const World& w, int kind, float& minute, int& days) {
  if (kind < 0 || kind > 1 || w.scene != Scene::Home ||
      Dist(w.player, InteriorBed().pos) > 18.f) return false;
  days = 0;
  if (kind == 0) {
    minute = 5.f * 60.f + 30.f;
    days = w.clock.minute >= minute ? 1 : 0;
  } else {
    // ComputeTide's minute-bucket cache is appropriate for the HUD, but its
    // adjusted wait depends on the last sampled fraction of that minute.
    // Sleep targets must depend only on this clock, even after previewing a copy.
    minute = w.clock.minute + NextExtremum(AbsoluteMinutes(w.clock), false, 18 * 60).first + 8.f;
    while (minute >= kMinutesPerDay) { minute -= kMinutesPerDay; ++days; }
  }
  return true;
}

bool DescribeSleepShipping(const World& source, const World& future, int kind,
                           SleepPreview& preview) {
  const InvSlot* first = nullptr;
  // Only already-deposited cargo identifies this opportunity. In particular,
  // neither the ID nor the unknown-tide wording reveals the hidden wake date.
  uint64_t batch = Mix(0x5348495050494e47ull ^ uint64_t(source.AbsDay()));
  for (const auto& slot : source.bin) {
    const int id = int(slot.id);
    if (id <= int(ItemId::None) || id >= int(ItemId::COUNT) || slot.count <= 0) continue;
    if (!first) first = &slot;
    batch = Mix(batch ^ uint64_t(id));
    batch = Mix(batch ^ uint64_t(slot.count));
    batch = Mix(batch ^ uint64_t(slot.day));
    batch = Mix(batch ^ uint64_t(slot.quality));
  }
  if (!first) return false;
  preview.opportunityId = "shipping:" + std::to_string(batch);
  const std::string goods = ItemName(first->id);
  const bool cleared = std::none_of(future.bin.begin(), future.bin.end(),
                                   [](const InvSlot& slot) { return slot.count > 0; });
  if (kind == 1 && !preview.tideTimesKnown) {
    preview.opportunityText = "你存进出货箱的" + goods + "还在，跨日后会结账。";
  } else if (future.AbsDay() > source.AbsDay() && cleared) {
    preview.opportunityText = "出货箱里的" + goods + "会在这次过夜结账，醒来可以看看零钱。";
  } else if (future.AbsDay() == source.AbsDay()) {
    preview.opportunityText = "你已经把" + goods + "存进出货箱。这次休息还没跨日，结账要等下一天。";
  } else {
    preview.opportunityText = "出货箱里的" + goods + "已经存好，结账后可以看看零钱。";
  }
  return true;
}
}  // namespace

bool World::TrySleep(int kind, std::string* message) {
  float minute = 0.f;
  int days = 0;
  if (!ResolveSleepTarget(*this, kind, minute, days)) {
    if (message) *message = "回到家里的床边再休息吧。";
    return false;
  }
  const float beforeMinute = clock.minute;
  const float beforeStamina = stamina;
  const float beforeHp = hp;
  AdvanceTo(minute, days);
  if (days == 0) {
    const float elapsedHours = std::max(0.f, (minute - beforeMinute) / 60.f);
    const float frac = std::clamp(elapsedHours / 8.f, 0.15f, 1.f);
    const float safeStamina = std::isfinite(beforeStamina) ? std::max(0.f, beforeStamina) : 0.f;
    const float safeHpMax = (std::isfinite(hpMax) && hpMax >= 1.f) ? hpMax : kHpMax;
    const float safeHp = std::isfinite(beforeHp) ? std::max(0.f, beforeHp) : 0.f;
    stamina = std::clamp(std::max(safeStamina, safeStamina + kStaminaMax * frac), 0.f, kStaminaMax);
    hp = std::clamp(std::max(safeHp, safeHp + safeHpMax * frac), 1.f, safeHpMax);
  }
  fatigue = 0.f;
  mineAttackCooldown = 0.f;
  sitting = false;
  moving = false;
  if (message) {
    if (tide.typhoonSurge) *message = "醒来了。台风还在，先留在岸上。";
    else *message = std::string("醒来了。") + TideHint(tide) + "。";
  }
  return true;
}

SleepPreview World::PreviewSleep(int kind) const {
  SleepPreview preview;
  float minute = 0.f;
  int days = 0;
  if (!ResolveSleepTarget(*this, kind, minute, days)) return preview;
  // All daily progression and seeded rolls happen on a private value copy.
  // Candidates only refer to investments or promises known before sleeping.
  World future = *this;
  if (!future.TrySleep(kind)) return preview;
  preview.valid = true;
  preview.wake = future.clock;
  preview.daysAhead = days;
  preview.tideTimesKnown = TideForecastUnlocked();
  if (future.tide.typhoonSurge) {
    preview.opportunityId = "weather:" + std::to_string(future.AbsDay());
    preview.opportunityText = "醒来先看看风浪，天气不好就留在岸上整理铺子。";
    return preview;
  }
  for (size_t i = 0; i < machines.size() && i < future.machines.size(); ++i) {
    const auto& known = machines[i];
    const auto& machine = future.machines[i];
    if (known.output == ItemId::None || machine.output == ItemId::None ||
        machine.readyDay < 0 || machine.readyDay > future.AbsDay()) continue;
    preview.opportunityId = "machine:" + std::to_string(i) + ":" +
        std::to_string(machine.startDay) + ":" + std::to_string(machine.readyDay) +
        ":" + std::to_string(int(machine.output));
    preview.opportunityText = std::string("之前放进去的东西做好了，醒来可以收取") +
        ItemName(machine.output) + "。";
    const uint8_t quality = machine.kind == MachineKind::Hive && future.hiveHasFlower ? 2 : 0;
    if (!future.CanAddItem(machine.output, 1, future.AbsDay(), quality))
      preview.preparationText = "竹筐装满了，收取前先腾个位置。";
    return preview;
  }
  if (HasFlag(flags, Flag::QiangWillBuild) && !hasBoat && future.hasBoat) {
    preview.opportunityId = "boat:" + std::to_string(qiangBuildDay);
    preview.opportunityText = "阿强答应做的小船，醒来去船坞看看。";
    return preview;
  }
  int growing = -1;
  int tending = -1;
  int needsBoat = -1;
  for (size_t i = 0; i < plots.size() && i < future.plots.size(); ++i) {
    const auto& known = plots[i];
    const auto& plot = future.plots[i];
    if (!known.occupied || known.ruined || !plot.occupied || plot.ruined) continue;
    const bool deep = plot.kind == PlotKind::CrabCage || plot.kind == PlotKind::Longline;
    // Match Query's boat gate rather than recommending an invisible target.
    if (deep && !future.hasBoat && !future.inBoat) {
      if (needsBoat < 0) needsBoat = int(i);
      continue;
    }
    // Act handles tending before its 0.98 harvest threshold. Near-ripe oysters
    // can need cleaning first, even though the next action after that may harvest.
    if (plot.kind == PlotKind::OysterRack && plot.dirtyDays >= 6 && plot.growth < 1.f) {
      if (tending < 0) tending = int(i);
      continue;
    }
    if (plot.growth < 0.98f || !future.tide.flatsWalkable) {
      if (growing < 0) growing = int(i);
      continue;
    }
    preview.opportunityId = "plot:" + std::to_string(i) + ":" +
        std::to_string(known.plantDay) + ":ready";
    if (plot.kind == PlotKind::CrabCage || plot.kind == PlotKind::Longline) {
      preview.opportunityText = "醒来潮水合适，可以去查查放下的笼和钩，看看有没有收获。";
      // Catch type and quantity can vary; capacity is a preparation hint only.
      preview.preparationText = "先去码头上船，给可能带回的渔获留些竹筐位置。";
    } else {
      preview.opportunityText = "之前养下的东西长好了，醒来潮水合适，可以去收一收。";
      const int maxHarvest = plot.kind == PlotKind::SeaweedRope ? 5 :
          plot.kind == PlotKind::ClamBed ? 5 : 3;
      if (!future.CanAddItem(plot.crop, maxHarvest, future.AbsDay()))
        preview.preparationText = "收获可能不止一份，出门前先给竹筐腾些位置。";
    }
    return preview;
  }
  if (tending >= 0) {
    preview.opportunityId = "plot:" + std::to_string(tending) + ":" +
        std::to_string(plots[size_t(tending)].plantDay) + ":tend";
    preview.opportunityText = "牡蛎架要刷一刷附着物了，潮水合适时去照料一下。";
  } else if (growing >= 0) {
    const auto& plot = plots[size_t(growing)];
    preview.opportunityId = "plot:" + std::to_string(growing) + ":" +
        std::to_string(plot.plantDay) + ":inspect";
    preview.opportunityText = "你养下的东西还在滩上，潮水合适时再去看看长势。";
  } else if (needsBoat >= 0) {
    preview.opportunityId = "plot:" + std::to_string(needsBoat) + ":" +
        std::to_string(plots[size_t(needsBoat)].plantDay) + ":boat_required";
    preview.opportunityText = "深水的笼和钩还在，先把出海的准备做好。";
    preview.preparationText = "要有船才能过去，先去问问阿强。";
  } else {
    if (!DescribeSleepShipping(*this, future, kind, preview)) {
      // Only identify a crop already known before sleep. Its later growth,
      // survival and wake date are not promised or encoded in this fallback.
      for (size_t i = 0; i < farm.size(); ++i) {
        const int crop = int(farm[i].crop);
        if (crop <= int(CropId::None) || crop >= int(CropId::COUNT)) continue;
        preview.opportunityId = "farm:" + std::to_string(i) + ":" + std::to_string(crop);
        preview.opportunityText = std::string("之前种下的") + CropName(farm[i].crop) + "，醒来可以回菜畦看看。";
        return preview;
      }
      preview.opportunityId = "rest";
      preview.opportunityText = "好好睡一觉。醒来看看海，也可以先整理铺子。";
    }
  }
  return preview;
}

void World::AdvanceDay() {
  PutBackForgottenRocks();
  const int prevAbsDay = AbsDay();
  const Season prevSeason = GetSeason(clock.day);
  const bool prevRain = IsRainWeather(forecast.weather);
  const bool yesterdayGrazeOk = prevSeason != Season::Winter && !prevRain;
  if (clock.day < 1) clock.day = 1;
  clock.day += 1;
  if (clock.day > kDaysPerYear) {
    clock.day = 1;
    clock.year += 1;
    ecology = std::min(1.f, ecology + 0.05f);
    if (clock.year == 2)
      Discover("第二年来了。滩涂比去年热闹一些。");
    else
      Discover("第" + std::to_string(clock.year) + "年来了。滩涂又翻开新的一年。");
  }
  if (((clock.day - 1) % kDaysPerSeason) == 0) wineJarsLeft = kWineJarCharges;
  forecast = ForecastForDay(seed, clock.year, clock.day);
  luckToday = int(Mix(seed ^ uint64_t(AbsDay()) * 17) % 5) - 2;
  forecast.luck = luckToday;
  shopOpenToday = false;
  lastVisitorMinute = -999;
  shellDigsToday = 0;
  sandDigsToday = 0;
  quarryDigsToday = 0;
  walnutBushToday = 0;
  flags &= ~static_cast<uint64_t>(Flag::FestivalSeen);
  for (auto& n : npcs) n.visitingShop = false;
  if (GetSeason(clock.day) != Season::Winter) {
    winterVisitorMask = 0;
    winterUniqueVisitors = 0;
  }
  TickPlotsDaily();
  TickFarmDaily(prevRain);
  TryFormGiantCrops(false);
  TryFormGiantCrops(true);
  TickAnimalsDaily(yesterdayGrazeOk);
  if (HasFlag(flags, Flag::Married)) marriedDays++;
  TickPlayDaily();
  RefreshQuests();
  CheckSeasonAchievements();
  SettleBinAt(prevAbsDay);
  MaybeFinishBoat();

  if (birdDaysLeft > 0) {
    birdDaysLeft -= 1;
    if (birdDaysLeft == 0) {
      SetFlag(flags, Flag::SavedBird);
      Discover("后仓的海鸟振了振翅膀，朝海上去了。");
    }
  } else if (HasFlag(flags, Flag::SavedBird) && !HasFlag(flags, Flag::BirdReturned)) {
    Rng rng(Mix(seed ^ uint64_t(AbsDay()) * 13));
    if (rng.Chance(0.18f) && AddItem(ItemId::BirdGift, 1, AbsDay()) == 1) {
      SetFlag(flags, Flag::BirdReturned);
      Discover("一只海鸟把东西放在门槛上，又飞走了。");
    }
  }

  for (auto& t : fruitTrees) t.harvested = false;
  if (pondFish != ItemId::None) pondRoe = true;
  if (!forecast.chenFishes) Discover("堤坝上没有老陈。");
  const int seasonDay = ((clock.day - 1) % kDaysPerSeason) + 1;
  if (GetSeason(clock.day) == Season::Autumn && seasonDay == 15)
    Discover("秋汛。码头有人提着灯，说今晚可以摆个小摊，不为赚钱，图个热闹。");
  if (GetSeason(clock.day) == Season::Winter && seasonDay == 1)
    Discover("天冷了。铺子里生上火，人会自己来。");
  Discover(std::string(DawnOmenText(forecast)));
  UnlockJournalFromFlags();
}

void World::OnTideEdge(TidePhase before, TidePhase after) {
  if (after == TidePhase::High) SetFlag(flags, Flag::FirstHighTide);
  // Rising starts while the flats can still be dry. A stone turned one
  // frame before the tide changes can still be put back by the player.
  if (!tide.flatsWalkable && (after != before || after == TidePhase::Rising))
    PutBackForgottenRocks();
  if (after == TidePhase::High && lastHighSpawnDay != AbsDay()) {
    lastHighSpawnDay = AbsDay();
    for (auto& d : drift) {
      if (!d.taken && d.pos.y < WaterlineY()) d.taken = true;
    }
    SpawnHighDrift();
  }
  // A bed jump lands eight minutes after the exact low and can already
  // report Rising. Daily stock follows actual access, not a phase name.
  if (tide.flatsWalkable && lastLowSpawnDay != AbsDay()) {
    lastLowSpawnDay = AbsDay();
    SpawnDrift();
    RefreshRocks();
    if (forecast.weather == Weather::Rain || forecast.weather == Weather::Storm) SpawnBubbles();
    else bubbles.clear();
  }
  UnlockJournalFromFlags();
}

void World::PutBackForgottenRocks() {
  bool left = false;
  for (auto& r : rocks) {
    if (r.flipped && !r.replaced) {
      left = true;
      r.flipped = false;
      r.replaced = true;
    }
  }
  if (left) {
    ecology = std::max(0.15f, ecology - 0.08f);
    SetFlag(flags, Flag::RockLeftOnce);
    Discover("有几块石头没放回去。潮水漫上来的时候，底下的家就散了。");
  }
}

void World::RefreshRocks() {
  Rng rng(Mix(seed ^ uint64_t(AbsDay()) * 97 ^ 0x524F434Bull));
  for (auto& r : rocks) {
    r.flipped = false;
    r.replaced = true;
    r.looted = false;
    r.hide = RandomHide(rng, ecology, HasFlag(flags, Flag::LinTaughtRare));
  }
}

void World::SpawnDrift() {
  drift.clear();
  Rng rng(Mix(seed ^ uint64_t(AbsDay()) * 131 ^ 0xD71F));
  const int n = rng.Int(2, 5);
  for (int i = 0; i < n; ++i) {
    DriftBit d;
    const auto region=Habitat(layoutId,"drift_low");
    d.pos=ResourceFoot(layoutId,"drift_low",{region.left+rng.F01()*(region.right-region.left),region.top+rng.F01()*(region.bottom-region.top)});
    const float r = rng.F01();
    if (r < 0.45f) d.item = ItemId::Driftwood;
    else if (r < 0.62f) d.item = ItemId::Bottle;
    else if (r < 0.74f) d.item = ItemId::Buoy;
    else if (r < 0.86f) d.item = ItemId::Plank;
    else if (r < 0.94f) d.item = ItemId::ForeignShell;
    else if (r < 0.97f && !HasFlag(flags, Flag::PlantedStrangeSeed) && CountItem(ItemId::SeedVial) == 0)
      d.item = ItemId::SeedVial;
    else if (diaryCount < 3 && r < 0.99f)
      d.item = ItemId::DiaryPage;
    else if (birdDaysLeft < 0 && !HasFlag(flags, Flag::SavedBird) && rng.Chance(0.4f))
      d.item = ItemId::InjuredBird;
    else
      d.item = ItemId::Driftwood;
    if (d.item != ItemId::None) drift.push_back(d);
  }
  if (birdDaysLeft < 0 && !HasFlag(flags, Flag::SavedBird) && rng.Chance(0.06f)) {
    DriftBit d;
    d.pos = ResourceFoot(layoutId,"drift_low",{280.f + rng.F01() * 80.f, 176.f});
    d.item = ItemId::InjuredBird;
    d.taken = false;
    drift.push_back(d);
  }
  // A separate washed-up strand replenishes rope seed after starter seaweed
  // is cooked or donated, without reducing the existing driftwood supply.
  if (rng.Chance(0.4f))
    drift.push_back(DriftBit{ResourceFoot(layoutId,"drift_low",{40.f + rng.F01() * 540.f, 176.f}), ItemId::Seaweed, false});
  Discover("潮水退下去，沙滩上多了些东西。");
}

void World::SpawnHighDrift() {
  if (forecast.weather == Weather::Typhoon) return;
  Rng rng(Mix(seed ^ uint64_t(AbsDay()) * 211 ^ 0xA11Dull));
  const int n = rng.Int(1, 2);
  const float y0 = std::max(WaterlineY() + 4.f, kDikeTop + 6.f);
  for (int i = 0; i < n; ++i) {
    DriftBit d;
    d.pos = ResourceFoot(layoutId,"drift_high",{40.f + rng.F01() * 540.f, std::min(Geometry(layoutId).villageTop - 4.f, y0 + rng.F01() * 8.f)});
    const float r = rng.F01();
    if (r < 0.55f) d.item = ItemId::Driftwood;
    else if (r < 0.82f) d.item = ItemId::Bottle;
    else if (diaryCount < 3 && r < 0.93f) d.item = ItemId::DiaryPage;
    else if (!HasFlag(flags, Flag::PlantedStrangeSeed) && CountItem(ItemId::SeedVial) == 0)
      d.item = ItemId::SeedVial;
    else
      d.item = ItemId::Driftwood;
    drift.push_back(d);
  }
  Discover("潮水把别处的东西送到堤边。");
}

void World::SpawnBubbles() {
  bubbles.clear();
  Rng rng(Mix(seed ^ uint64_t(AbsDay()) * 17 ^ 0x42554242ull));
  const float wlBase = WaterlineY();
  const auto& g = Geometry(layoutId);
  auto clampDry = [&](Vec2 p) {
    const float wl = layoutId == LayoutId::Legacy ? wlBase : GeometryWaterline(layoutId, wlBase, p.x, seed);
    const float lo = std::min(g.beachTop - 2.f, wl + 2.f);
    p.y = std::clamp(p.y, lo, g.beachTop - 2.f);
    return p;
  };
  const int n = rng.Int(5, 9);
  for (int i = 0; i < n; ++i) {
    Bubble b;
    b.pos = clampDry({400.f + rng.F01() * 220.f, 112.f + rng.F01() * 48.f});
    bubbles.push_back(b);
  }
  if (HasFlag(flags, Flag::PoToldShellBed)) {
    for (int i = 0; i < 4; ++i) {
      Bubble b;
      b.pos = clampDry({500.f + rng.F01() * 40.f, 128.f + rng.F01() * 24.f});
      bubbles.push_back(b);
    }
  }
  SetFlag(flags, Flag::FirstRain);
  Discover("雨后的沙地在冒泡。");
}

void World::TickPlotsDaily() {
  const Season s = GetSeason(clock.day);
  bool seaweedBroken = false;
  for (size_t pi = 0; pi < plots.size(); ++pi) {
    auto& p = plots[pi];
    if (!p.occupied || p.ruined) continue;
    float g = 0.f;
    if (p.kind == PlotKind::ClamBed) {
      g = 0.34f;
      if (forecast.weather == Weather::Rain) g += 0.06f;
    } else if (p.kind == PlotKind::OysterRack) {
      g = 0.12f;
      p.dirtyDays += 1;
      if (s == Season::Summer && p.dirtyDays > 7) {
        p.ruined = true;
        Discover("有一架牡蛎受不住暑热，空了。");
        continue;
      }
      if (p.dirtyDays > 10) g *= 0.3f;
    } else if (p.kind == PlotKind::SeaweedRope) {
      g = 0.48f;
      if (forecast.weather == Weather::Rain) g += 0.18f;
      if (forecast.weather == Weather::Storm || forecast.weather == Weather::Typhoon) {
        if (Rng(Mix(seed ^ uint64_t(AbsDay()) ^ (uint64_t(pi + 1) * 0x9E3779B97F4A7C15ULL) ^ 3ull))
                .Chance(0.55f)) {
          p.ruined = true;
          seaweedBroken = true;
          continue;
        }
        g -= 0.3f;
      }
      if (s == Season::Summer && forecast.weather == Weather::Clear) g -= 0.12f;
      if (s == Season::Winter) g = 0.16f;
    } else if (p.kind == PlotKind::CrabCage || p.kind == PlotKind::Longline) {
      p.growth = 1.f;
      if (p.kind == PlotKind::CrabCage) {
        Rng rng(Mix(seed ^ uint64_t(AbsDay()) * 41 ^ uint64_t(p.pos.x)));
        const ItemId pot[4] = {ItemId::Crab, ItemId::Snail, ItemId::Clam, ItemId::Oyster};
        p.crop = pot[rng.Int(0, 3)];
      }
      continue;
    } else {
      g = 0.4f;
    }
    p.growth = std::min(1.f, p.growth + std::max(0.f, g) * (0.7f + ecology * 0.4f));
  }
  if (seaweedBroken) Discover("海藻绳被浪打断了。");
}

void World::TickFarmDaily() {
  TickFarmDaily(IsRainWeather(forecast.weather));
}

void World::TickFarmDaily(bool prevRain) {
  const bool newRain = IsRainWeather(forecast.weather);
  const bool allowMainSprinkler = FarmLayoutAllowsSprinkler(farmLayout);
  const Season season = GetSeason(clock.day);
  const int absDay = AbsDay();
  const bool hasAgri = HasProf(SkillId::Farming, true, 2);
  auto tickTile = [&](FarmTile& t, bool allSeason, bool rainAllowed, bool sprinklerAllowed) {
    if (t.crop != CropId::None) {
      if (!allSeason && !CropAnySeason(t.crop) && CropSeasonOf(t.crop) != season) {
        t.ClearCrop();
      } else {
        const bool wet = t.watered || (rainAllowed && prevRain) ||
                         (sprinklerAllowed && t.HasSprinkler());
        if (wet) {
          int add = 1;
          if (t.speedGro && t.stage == 0) add++;
          if (hasAgri && (absDay + int(t.crop)) % 10 == 0) add++;
          t.stage = std::min(12, t.stage + add);
        }
      }
    }
    t.watered = (rainAllowed && newRain && t.tilled) || (sprinklerAllowed && t.HasSprinkler());
  };
  for (auto& t : farm) tickTile(t, false, true, allowMainSprinkler);
  for (auto& t : ghFarm) tickTile(t, true, false, true);
  for (auto& t : islandFarm) tickTile(t, true, true, true);
  if (!scarecrowOnFarm && !HasFlag(flags, Flag::HasScarecrow) && !HasFlag(flags, Flag::GoldenClock)) {
    Rng rng(Mix(seed ^ uint64_t(absDay) * 17));
    if (rng.Chance(0.08f)) {
      for (auto& t : farm) {
        if (t.crop != CropId::None && t.stage > 0 && !t.giant) {
          t.ClearCrop();
          Discover("乌鸦把畦里的苗叼走了一棵。该扎个草人。");
          break;
        }
      }
    }
  }
  ApplySprinklers();
}

void World::InitAnimals() {
  coopAnimals.clear();
  coopAnimals.push_back(Animal{AnimalKind::Chicken, {48, 48}, false, true, 60});
  coopAnimals.push_back(Animal{AnimalKind::BrownChicken, {88, 48}, false, true, 60});
  coopAnimals.push_back(Animal{AnimalKind::Duck, {48, 72}, false, true, 60});
  coopAnimals.push_back(Animal{AnimalKind::Rabbit, {88, 72}, false, true, 60});
  coopAnimals.push_back(Animal{AnimalKind::VoidChicken, {68, 56}, false, true, 40});
  barnAnimals.clear();
  barnAnimals.push_back(Animal{AnimalKind::Goat, {48, 48}, false, true, 60});
  barnAnimals.push_back(Animal{AnimalKind::Cow, {96, 48}, false, true, 60});
  barnAnimals.push_back(Animal{AnimalKind::Sheep, {48, 80}, false, true, 60});
  barnAnimals.push_back(Animal{AnimalKind::Pig, {96, 80}, false, true, 60});
  barnAnimals.push_back(Animal{AnimalKind::Dinosaur, {72, 64}, false, false, 50});
}

void World::InitBundles() {
  bundles[0] = Bundle{{ItemId::Clam, ItemId::FlowerClam, ItemId::RazorClam}, {}, false};
  bundles[1] = Bundle{{ItemId::CropGreens, ItemId::CropMelon, ItemId::CropTaro}, {}, false};
  bundles[2] = Bundle{{ItemId::Fish, ItemId::Crab, ItemId::Oyster}, {}, false};
  bundles[3] = Bundle{{ItemId::CopperOre, ItemId::IronOre, ItemId::Geode}, {}, false};
  bundles[4] = Bundle{{ItemId::BoiledClam, ItemId::Tea, ItemId::FriedEgg}, {}, false};
  bundles[5] = Bundle{{ItemId::Seaweed, ItemId::Wood, ItemId::Stone}, {}, false};
}

void World::RefreshQuests() {
  auto fill = [&](int i, Quest q) {
    if (i < 0 || i >= (int)quests.size()) return;
    if (quests[i].accepted && !quests[i].completed) return;
    quests[i] = q;
  };
  const int dayIdx = AbsDay();
  if (dayIdx <= 0) {
    fill(0, Quest{QuestKind::Deliver, NpcId::Zhen, NpcId::Zhen, ItemId::Clam, 3, 24, false, false});
    fill(1, Quest{QuestKind::Gather, NpcId::Po, NpcId::Po, ItemId::FlowerClam, 2, 18, false, false});
    fill(2, Quest{QuestKind::Talk, NpcId::Mayor, NpcId::Chen, ItemId::None, 0, 12, false, false});
    RefreshStoryQuest();
    return;
  }
  const Season s = GetSeason(clock.day);
  const ItemId seasonCrop = s == Season::Spring ? ItemId::CropGreens
                          : s == Season::Summer ? ItemId::CropMelon
                          : s == Season::Autumn ? ItemId::CropTaro
                                                : ItemId::CropRadish;
  const Quest q0Pool[] = {
      {QuestKind::Deliver, NpcId::Zhen, NpcId::Zhen, ItemId::Clam, 3, 24, false, false},
      {QuestKind::Deliver, NpcId::Zhen, NpcId::Zhen, ItemId::Fish, 2, 36, false, false},
      {QuestKind::Deliver, NpcId::Zhen, NpcId::Zhen, ItemId::Oyster, 3, 34, false, false},
      {QuestKind::Deliver, NpcId::Fu, NpcId::Fu, seasonCrop, 2, 30, false, false},
      {QuestKind::Deliver, NpcId::Shan, NpcId::Shan, ItemId::CopperOre, 4, 38, false, false},
  };
  const Quest q1Pool[] = {
      {QuestKind::Gather, NpcId::Po, NpcId::Po, ItemId::FlowerClam, 2, 20, false, false},
      {QuestKind::Gather, NpcId::Lin, NpcId::Lin, ItemId::Seaweed, 3, 18, false, false},
      {QuestKind::Gather, NpcId::Qiang, NpcId::Qiang, ItemId::Driftwood, 2, 16, false, false},
      {QuestKind::Gather, NpcId::SmithNpc, NpcId::SmithNpc, ItemId::Stone, 6, 20, false, false},
      {QuestKind::Gather, NpcId::Mei, NpcId::Mei, ItemId::Egg, 2, 22, false, false},
  };
  const Quest q2Pool[] = {
      {QuestKind::Talk, NpcId::Mayor, NpcId::Chen, ItemId::None, 0, 14, false, false},
      {QuestKind::Talk, NpcId::Mayor, NpcId::Lin, ItemId::None, 0, 14, false, false},
      {QuestKind::Talk, NpcId::Mayor, NpcId::Zhen, ItemId::None, 0, 14, false, false},
      {QuestKind::Talk, NpcId::Zhou, NpcId::Qiang, ItemId::None, 0, 16, false, false},
      {QuestKind::Talk, NpcId::Yun, NpcId::Po, ItemId::None, 0, 16, false, false},
  };
  fill(0, q0Pool[dayIdx % 5]);
  fill(1, q1Pool[(dayIdx + 2) % 5]);
  fill(2, q2Pool[(dayIdx + 3) % 5]);
  RefreshStoryQuest();
}

void World::RefreshStoryQuest() {
  if (quests[3].kind == QuestKind::Story && quests[3].accepted && quests[3].completed) {
    storyStage = std::min(3, storyStage + 1);
    quests[3] = {};
  }
  if (quests[3].accepted && !quests[3].completed) return;
  if (storyStage == 0)
    quests[3] = Quest{QuestKind::Story, NpcId::Mayor, NpcId::Mayor, ItemId::None, 0, 30, false, false};
  else if (storyStage == 1)
    quests[3] = Quest{QuestKind::Story, NpcId::Lin, NpcId::Lin, ItemId::Starfish, 1, 40, false, false};
  else if (storyStage == 2)
    quests[3] = Quest{QuestKind::Story, NpcId::Chen, NpcId::Chen, ItemId::CopperOre, 1, 50, false, false};
  else
    quests[3] = {};
}

void World::RestoreStamina() {
  stamina = kStaminaMax;
  if (!std::isfinite(hpMax) || hpMax < 1.f) hpMax = kHpMax;
  hp = hpMax;
}

int World::SkillLevel(SkillId id) const {
  const int i = (int)id;
  if (i < 0 || i >= (int)SkillId::COUNT) return 0;
  return SkillLevelFromXp(skillXp[i]);
}

void World::AddSkillXp(SkillId id, int xp) {
  const int i = (int)id;
  if (i < 0 || i >= (int)SkillId::COUNT || xp <= 0) return;
  const int before = SkillLevelFromXp(skillXp[i]);
  constexpr int kMaxSkillXp = std::numeric_limits<int>::max() - 10000;
  skillXp[i] = std::min(kMaxSkillXp, skillXp[i] + std::min(xp, std::max(0, kMaxSkillXp - skillXp[i])));
  const int after = SkillLevelFromXp(skillXp[i]);
  if (after > before) {
    if (id == SkillId::Combat) RefreshCombatHp();
    Discover(std::string(SkillName(id)) + "升到 " + std::to_string(after) + " 级。");
    if (after >= 5 && skillProf5[i] == 0)
      Discover(std::string(SkillName(id)) + "到五级了。P 选专精。");
    if (after >= 10 && skillProf10[i] == 0)
      Discover(std::string(SkillName(id)) + "满级了。P 再选一次。");
    if (after >= kSkillMaxLevel) CheckSeasonAchievements();
  }
}

bool World::HasProf(SkillId id, bool ten, int branch) const {
  const int i = (int)id;
  if (i < 0 || i >= (int)SkillId::COUNT) return false;
  return (ten ? skillProf10[i] : skillProf5[i]) == static_cast<uint8_t>(branch);
}

int World::PendingProfession(bool* ten) const {
  for (int i = 0; i < (int)SkillId::COUNT; ++i) {
    if (SkillLevel(static_cast<SkillId>(i)) >= 5 && skillProf5[i] == 0) {
      if (ten) *ten = false;
      return i;
    }
  }
  for (int i = 0; i < (int)SkillId::COUNT; ++i) {
    if (SkillLevel(static_cast<SkillId>(i)) >= 10 && skillProf10[i] == 0) {
      if (ten) *ten = true;
      return i;
    }
  }
  return -1;
}

bool World::TryChooseProfession(SkillId id, bool ten, int branch, std::string* msg) {
  const int i = (int)id;
  if (i < 0 || i >= (int)SkillId::COUNT || (branch != 1 && branch != 2)) {
    if (msg) *msg = "选不了这个。";
    return false;
  }
  if (SkillLevel(id) < (ten ? 10 : 5)) {
    if (msg) *msg = "级还不够。";
    return false;
  }
  if (ten && skillProf5[i] == 0) {
    if (msg) *msg = "先选五级专精。";
    return false;
  }
  auto& slot = ten ? skillProf10[i] : skillProf5[i];
  if (slot != 0) {
    if (slot == static_cast<uint8_t>(branch)) {
      if (msg) *msg = std::string("专精：") + ProfessionName(id, ten, branch) + "。";
      return true;
    }
    if (msg) *msg = "已经选过了。";
    return false;
  }
  slot = static_cast<uint8_t>(branch);
  skillProf[i] = static_cast<uint8_t>((skillProf5[i] != 0 ? 1u : 0u) | (skillProf10[i] != 0 ? 2u : 0u));
  if (id == SkillId::Combat) RefreshCombatHp();
  if (msg) *msg = std::string("专精：") + ProfessionName(id, ten, branch) + "。";
  Discover(msg ? *msg : std::string("专精。"));
  return true;
}

float World::ToolStaminaScale(ToolId id) const {
  const int t = ClampInt(toolTier[(int)id], 0, 4);
  float s = 1.f - t * 0.12f;
  if ((id == ToolId::Hoe || id == ToolId::Can) && HasProf(SkillId::Farming, false, 1)) s *= 0.65f;
  else if (id == ToolId::Pick && HasProf(SkillId::Mining, false, 1)) s *= 0.75f;
  else if (id == ToolId::Rod && HasProf(SkillId::Fishing, false, 1)) s *= 0.8f;
  return std::max(0.35f, s);
}

FarmTile* World::FarmAt(int index, bool greenhouse) {
  if (greenhouse) {
    if (index < 0 || index >= (int)ghFarm.size()) return nullptr;
    return &ghFarm[index];
  }
  if (index < 0 || index >= (int)farm.size()) return nullptr;
  return &farm[index];
}

const FarmTile* World::FarmAt(int index, bool greenhouse) const {
  if (greenhouse) {
    if (index < 0 || index >= (int)ghFarm.size()) return nullptr;
    return &ghFarm[index];
  }
  if (index < 0 || index >= (int)farm.size()) return nullptr;
  return &farm[index];
}

ItemId World::MineDropForFloor(int floor, Rng& rng) const {
  if (rng.Chance(floor >= 80 ? (HasProf(SkillId::Mining, false, 2) ? 0.28f : 0.16f)
                             : (HasProf(SkillId::Mining, false, 2) ? 0.16f : 0.08f)))
    return ItemId::Geode;
  if (floor >= 121) {
    if (rng.Chance(0.35f)) return ItemId::CrystalOre;
    if (rng.Chance(0.4f)) return ItemId::GoldOre;
    return ItemId::IronOre;
  }
  if (floor >= 81) {
    if (rng.Chance(0.12f)) return ItemId::CrystalOre;
    if (rng.Chance(0.45f)) return ItemId::GoldOre;
    return ItemId::IronOre;
  }
  if (floor >= 41) {
    if (rng.Chance(0.55f)) return ItemId::IronOre;
    return ItemId::CopperOre;
  }
  if (rng.Chance(0.15f)) return ItemId::IronOre;
  if (rng.Chance(0.2f)) return ItemId::Stone;
  return ItemId::CopperOre;
}

void World::GenerateMineFloor() {
  if (mineKind == MineKind::Volcano) {
    if (mineFloor < 1) mineFloor = 1;
    if (mineFloor > kVolcanoFloors) mineFloor = kVolcanoFloors;
  } else if (mineKind == MineKind::Skull) {
    if (mineFloor < 1) mineFloor = 1;
    if (mineFloor > kMineDeepMax) mineFloor = kMineDeepMax;
  } else {
    if (mineFloor < 1) mineFloor = 1;
    if (mineFloor > kMineTownFloors) mineFloor = kMineTownFloors;
    mineElevator = std::max(mineElevator, (mineFloor / 5) * 5);
    if (mineElevator >= 5) SetFlag(flags, Flag::HasElevator);
  }
  mineRocks.clear();
  mineMobs.clear();
  mineAttackCooldown = 0.f;
  Rng rng(Mix(seed ^ (uint64_t(mineFloor) * 0x9E3779B97F4A7C15ULL) ^ uint64_t(mineKind) ^ 0xC4FEULL));
  const int nRocks = 6 + rng.Int(0, 3);
  mineRocks.reserve(static_cast<size_t>(nRocks));
  for (int i = 0; i < nRocks; ++i) {
    MineRock r;
    r.pos = {28.f + rng.F01() * 104.f, 28.f + rng.F01() * 44.f};
    const int depthForDrop = (mineKind == MineKind::Volcano) ? (70 + mineFloor * 5)
                           : (mineKind == MineKind::Skull)   ? (80 + mineFloor)
                                                             : mineFloor;
    r.drop = MineDropForFloor(depthForDrop, rng);
    // Rare seams refresh each day, even at the bottom floor. The layout and
    // ordinary ore stay deterministic; repeatedly loading today cannot reroll.
    if (mineFloor >= 100) {
      Rng rare(Mix(seed) ^ Mix(uint64_t(AbsDay())) ^
               Mix(uint64_t(mineFloor * 31 + i)) ^ uint64_t(mineKind));
      if (rare.Chance(0.01f)) r.drop = ItemId::PrismShard;
    }
    if (mineKind == MineKind::Skull) {
      if (rng.Chance(0.12f)) r.drop = ItemId::CrystalOre;
      if (rng.Chance(0.04f)) r.drop = ItemId::SeedAncient;
    }
    if (mineKind == MineKind::Volcano) {
      if (rng.Chance(0.18f)) r.drop = ItemId::CrystalOre;
      else if (rng.Chance(0.10f)) r.drop = ItemId::Geode;
    }
    if (mineKind == MineKind::Town && mineFloor > 0 && mineFloor % 10 == 0 && i == 0)
      r.drop = ItemId::Geode;
    if (mineKind == MineKind::Town && mineFloor == 100 && i == 0 &&
        !(flags2 & kHolyBladeClaimedBit) && weaponEq != ItemId::HolyBlade &&
        CountItem(ItemId::HolyBlade) == 0)
      r.drop = ItemId::HolyBlade;
    mineRocks.push_back(r);
  }
  const int nMobs = 1 + (mineFloor > 8 || mineKind == MineKind::Volcano ? rng.Int(0, 2) : 0);
  mineMobs.reserve(static_cast<size_t>(nMobs));
  for (int i = 0; i < nMobs; ++i) {
    MineMob m;
    m.pos = {36.f + rng.F01() * 88.f, 32.f + rng.F01() * 36.f};
    m.hp = 16.f + float(mineFloor) * 0.35f;
    if (mineKind == MineKind::Skull) {
      m.kind = (mineFloor > 50) ? MobKind::Serpent : (i == 0 ? MobKind::Mummy : MobKind::Skeleton);
      m.hp += 12.f;
    } else if (mineKind == MineKind::Volcano) {
      static constexpr MobKind kVolcanoMobs[] = {
          MobKind::Bat, MobKind::Skeleton, MobKind::Mummy, MobKind::Serpent, MobKind::SlimeRed};
      if (i == 0 && mineFloor <= 5) {
        m.kind = static_cast<MobKind>(ClampInt(mineFloor % 5, 0, (int)MobKind::SlimeYellow));
      } else {
        m.kind = (mineFloor >= kVolcanoFloors && i == 0) ? MobKind::Dragon
                                                         : kVolcanoMobs[(mineFloor + i) % 5];
      }
      m.hp = 26.f + float(mineFloor) * 3.5f;
    } else {
      m.kind = static_cast<MobKind>(ClampInt((mineFloor / 8) % 5, 0, (int)MobKind::SlimeYellow));
      if (mineFloor >= 20 && rng.Chance(0.35f)) m.kind = MobKind::Bat;
      if (mineFloor >= 40 && rng.Chance(0.25f)) m.kind = MobKind::Ghost;
      if (mineFloor >= 80 && rng.Chance(0.2f)) m.kind = MobKind::Skeleton;
      if (mineFloor == 40 || mineFloor == 50 || mineFloor == 120) {
        m.kind = MobKind::DustSprite;
        m.hp += 40.f;
      }
    }
    if (mineKind == MineKind::Skull && mineFloor >= 100) {
      m.kind = (i == 0) ? MobKind::Serpent : MobKind::Dragon;
      m.hp += 80.f;
    }
    m.maxHp = m.hp;
    m.home = m.pos;
    mineMobs.push_back(m);
  }

  // Town elevator landings unlock secret notes smoothly across earlier floors too;
  // the final note is found on entering the elevator-less deep cave.
  bool noteAdded = false;
  if (mineKind == MineKind::Town && mineFloor >= 1) {
    const int found = std::min(kSecretNoteN - 1, mineFloor * 2);
    for (int i = 0; i < found; ++i)
      if (TryDiscoverNote(i)) noteAdded = true;
  } else if (mineKind == MineKind::Skull) {
    noteAdded = TryDiscoverNote(kSecretNoteN - 1);
  }
  if (noteAdded) CheckSeasonAchievements();
}

void World::KnockOut() {
  if (knockoutCount < std::numeric_limits<int>::max()) knockoutCount++;
  const int kept = std::max(0, int(double(money) * (HasProf(SkillId::Combat, true, 1) ? 0.95 : 0.9)));
  const int rawLoss = std::max(0, money - kept);
  money = std::max(0, money - std::min(rawLoss, 1000));
  const float safeHpMax = (std::isfinite(hpMax) && hpMax >= 1.f) ? hpMax : kHpMax;
  const float safeStamina = std::isfinite(stamina) ? stamina : 0.f;
  hp = std::clamp(safeHpMax * 0.5f, 1.f, safeHpMax);
  stamina = std::clamp(safeStamina * 0.5f, 0.f, kStaminaMax * 0.5f);
  if (std::isfinite(clock.minute) && clock.minute < kMinutesPerDay - 45.f) {
    clock.minute += 40.f;
    tide = ComputeTide(clock, forecast.weather);
    lastPhase = tide.phase;
  }
  Discover("在洞里晕了。有人把你抬回家。");
  scene = Scene::Home;
  sitting = false;
  inBoat = false;
  moving = false;
  mineAttackCooldown = 0.f;
  player = InteriorSpawn(Scene::Home);
  UpdateNpcs();
}

Vec2 World::ExitPosFor(Scene was) const {
  Place p = HomeRect(layoutId);
  switch (was) {
    case Scene::Shop: p = ShopRect(layoutId); break;
    case Scene::Mine: p = MineEntrance(layoutId); break;
    case Scene::Coop: p = CoopRect(layoutId); break;
    case Scene::Barn: p = BarnRect(layoutId); break;
    case Scene::Smith: p = SmithRect(layoutId); break;
    case Scene::Carpenter: p = CarpenterRect(layoutId); break;
    case Scene::Saloon: p = SaloonRect(layoutId); break;
    case Scene::Hall: p = HallRect(layoutId); break;
    case Scene::Museum: p = MuseumRect(layoutId); break;
    case Scene::Greenhouse: p = GreenhouseRect(layoutId); break;
    case Scene::Hutch: p = HutchRect(layoutId); break;
    case Scene::Skull:
    case Scene::Desert: p = PlayPlace(InteractKind::SkullDoor); break;
    case Scene::Volcano: p = PlayPlace(InteractKind::VolcanoDoor); break;
    case Scene::Island: p = PlayPlace(InteractKind::IslandWarp); break;
    case Scene::Wizard: p = PlayPlace(InteractKind::WizardDoor); break;
    case Scene::Movie: p = PlayPlace(InteractKind::MovieDoor); break;
    case Scene::Joja: p = PlayPlace(InteractKind::JojaDoor); break;
    case Scene::Sewer: p = PlayPlace(InteractKind::SewerStatue); break;
    case Scene::Quarry: p = PlayPlace(InteractKind::QuarryRock); break;
    case Scene::Overworld:
    case Scene::Home:
    case Scene::Cellar:
      break;
  }
  Vec2 normal{0, 1};
  for (const auto& station : Geometry(layoutId).landmarks)
    if (station.pos.x == p.pos.x && station.pos.y == p.pos.y && station.radius == p.radius) {
      normal = station.exitNormal;
      break;
    }
  return p.pos + normal * (p.radius + 6.f);
}

int World::BundlesDone() const {
  int n = 0;
  for (const auto& b : bundles)
    if (b.done) n++;
  return n;
}

bool World::TryCraftIndex(int recipeIndex, std::string* msg) {
  if (fishGameId >= 0 || fishingSession.phase == FishingPhase::Active ||
      fishingSession.phase == FishingPhase::Paused) {
    if (msg) *msg = "先完成或取消这一杆。";
    return false;
  }
  int n = 0;
  const CraftRecipe* rs = CraftRecipes(&n);
  if (recipeIndex < 0 || recipeIndex >= n) {
    if (msg) *msg = "没有这道工序。";
    return false;
  }
  const CraftRecipe& r = rs[recipeIndex];
  for (int i = 0; i < 3; ++i) {
    if (r.need[i] == ItemId::None || r.qty[i] <= 0) continue;
    bool first = true;
    int required = 0;
    for (int j = 0; j < 3; ++j) {
      if (j < i && r.need[j] == r.need[i]) first = false;
      if (r.need[j] == r.need[i] && r.qty[j] > 0) required += r.qty[j];
    }
    if (!first) continue;
    if (CountItem(r.need[i]) < required) {
      if (msg) *msg = std::string("还缺：") + ItemName(r.need[i]);
      return false;
    }
  }
  const auto before = inv;
  for (int i = 0; i < 3; ++i) {
    if (r.need[i] != ItemId::None && r.qty[i] > 0 && !TakeItem(r.need[i], r.qty[i])) {
      inv = before;
      if (msg) *msg = std::string("还缺：") + ItemName(r.need[i]);
      return false;
    }
  }
  if (AddItem(r.result, 1, AbsDay()) < 1) {
    inv = before;
    if (msg) *msg = "背包满了，先腾个位置。";
    return false;
  }
  if (msg) *msg = std::string("做好了：") + r.name + "。";
  return true;
}

bool World::TrySmelt(std::string* msg) {
  auto smelt = [&](ItemId ore, int n, ItemId bar) {
    const auto before = inv;
    if (!TakeItem(ore, n)) return false;
    if (AddItem(bar, 1, AbsDay()) < 1) {
      inv = before;
      if (msg) *msg = "背包满了，先腾个位置。";
      return false;
    }
    AddSkillXp(SkillId::Mining, 8);
    if (msg) *msg = std::string("炼出了") + ItemName(bar) + "。";
    return true;
  };
  if (CountItem(ItemId::CrystalOre) >= 5) return smelt(ItemId::CrystalOre, 5, ItemId::CrystalBar);
  if (CountItem(ItemId::GoldOre) >= 5) return smelt(ItemId::GoldOre, 5, ItemId::GoldBar);
  if (CountItem(ItemId::IronOre) >= 4) return smelt(ItemId::IronOre, 4, ItemId::IronBar);
  if (CountItem(ItemId::CopperOre) >= 3) return smelt(ItemId::CopperOre, 3, ItemId::CopperBar);
  if (CountItem(ItemId::Geode) >= 1) {
    const auto opened=OpenGeode();
    if (msg) *msg=opened.message;
    return opened.code==GeodeOpenCode::Opened;
  }
  if (msg) *msg = "炉子是冷的。矿和潮石都能炼。";
  return false;
}

const char* GeodeOpenCodeName(GeodeOpenCode code) {
  switch(code) {
    case GeodeOpenCode::Opened:return "opened";
    case GeodeOpenCode::NotOwned:return "not_owned";
    case GeodeOpenCode::InventoryFull:return "inventory_full";
  }
  return "invalid_argument";
}
GeodeOpenResult World::OpenGeode() {
  if (CountItem(ItemId::Geode)<1) return {GeodeOpenCode::NotOwned,ItemId::None,"背包里没有潮石。"};
    Rng rng(Mix(seed ^ uint64_t(AbsDay()) ^ uint64_t(forageCount + skillXp[int(SkillId::Mining)])));
    ItemId got = ItemId::None;
    const int start = rng.Int(0, kMineralN - 1);
    bool ownedOrDonated[kMineralN]{};
    const int minFirst = static_cast<int>(ItemId::MinFirst);
    const int museumLimit = ClampInt(museumN, 0, kMuseumSlots);
    for (int i = 0; i < museumLimit; ++i) {
      const int idx = static_cast<int>(museum[i]) - minFirst;
      if (idx >= 0 && idx < kMineralN) ownedOrDonated[idx] = true;
    }
    for (const auto& s : inv) {
      if (s.count <= 0) continue;
      const int idx = static_cast<int>(s.id) - minFirst;
      if (idx >= 0 && idx < kMineralN) ownedOrDonated[idx] = true;
    }
    for (int offset = 0; offset < kMineralN; ++offset) {
      const int idx = (start + offset) % kMineralN;
      if (!ownedOrDonated[idx]) {
        got = static_cast<ItemId>(minFirst + idx);
        break;
      }
    }
    // Once the mineral cabinet is complete,潮石 remain useful as ordinary ore.
    if (got == ItemId::None) {
      got = ItemId::CopperOre;
      const float r = rng.F01();
      if (r > 0.85f) got = ItemId::CrystalOre;
      else if (r > 0.6f) got = ItemId::GoldOre;
      else if (r > 0.35f) got = ItemId::IronOre;
      else if (r > 0.15f) got = ItemId::Stone;
    }
    const auto before = inv;
    TakeItem(ItemId::Geode, 1);
    if (AddItem(got, 1, AbsDay()) < 1) {
      inv = before;
      return {GeodeOpenCode::InventoryFull,ItemId::None,"背包满了，先腾个位置。"};
    }
    AddSkillXp(SkillId::Mining, 6);
    return {GeodeOpenCode::Opened,got,std::string("潮石里是") + ItemName(got) + "。"};
}

bool World::ToolUpgradeSpec(int tier, ItemId* bar, int* barCount, int* pay) {
  if (tier < 0 || tier >= 4) return false;
  static constexpr ItemId kBars[4] = {ItemId::CopperBar, ItemId::IronBar, ItemId::GoldBar,
                                      ItemId::CrystalBar};
  if (bar) *bar = kBars[tier];
  if (barCount) *barCount = 5;
  if (pay) *pay = 80 * (tier + 1);
  return true;
}

bool World::WeaponUpgradeSpec(ItemId equipped, ItemId* next, ItemId* bar, int* barCount, int* pay) {
  ItemId target = ItemId::None;
  ItemId mat = ItemId::CopperBar;
  int gold = 80;
  if (equipped == ItemId::Sword || equipped == ItemId::WeaponPole) {
    target = ItemId::WeaponCopper;
    mat = ItemId::CopperBar;
    gold = 80;
  } else if (equipped == ItemId::WeaponCopper) {
    target = ItemId::WeaponIron;
    mat = ItemId::IronBar;
    gold = 160;
  } else if (equipped == ItemId::WeaponIron) {
    target = ItemId::WeaponGold;
    mat = ItemId::GoldBar;
    gold = 280;
  } else if (equipped == ItemId::WeaponGold) {
    target = ItemId::WeaponIrid;
    mat = ItemId::CrystalBar;
    gold = 480;
  }
  if (target == ItemId::None) return false;
  if (next) *next = target;
  if (bar) *bar = mat;
  if (barCount) *barCount = 5;
  if (pay) *pay = gold;
  return true;
}

bool World::TryUpgradeTool(ToolId id, std::string* msg) {
  const int i = (int)id;
  if (i < 0 || i >= (int)ToolId::COUNT) return false;
  const int t = toolTier[i];
  ItemId bar = ItemId::CopperBar;
  int cost = 5;
  int pay = 0;
  if (!ToolUpgradeSpec(t, &bar, &cost, &pay)) {
    if (msg) *msg = "已经是砗磲了。";
    return false;
  }
  if (CountItem(bar) < cost) {
    if (msg) *msg = std::string("还缺：") + ItemName(bar);
    return false;
  }
  if (money < pay) {
    if (msg) *msg = "钱不够。";
    return false;
  }
  if (!TakeItem(bar, cost)) {
    if (msg) *msg = std::string("还缺：") + ItemName(bar);
    return false;
  }
  money -= pay;
  toolTier[i] = t + 1;
  CheckSeasonAchievements();
  if (msg) *msg = std::string(ToolName(id)) + "升到" + ToolTierName(toolTier[i]) + "。";
  return true;
}

bool World::TryUpgradeWeapon(std::string* msg) {
  ItemId next = ItemId::None;
  ItemId bar = ItemId::CopperBar;
  int barCount = 5;
  int pay = 80;
  if (!WeaponUpgradeSpec(weaponEq, &next, &bar, &barCount, &pay)) {
    if (msg) *msg = "铁还是冷的。";
    return false;
  }
  if (CountItem(bar) < barCount) {
    if (msg) *msg = std::string("还缺：") + ItemName(bar);
    return false;
  }
  if (money < pay) {
    if (msg) *msg = "钱不够。";
    return false;
  }
  const ItemId oldWeapon = weaponEq;
  const auto before = inv;
  if (!TakeItem(bar, barCount)) {
    if (msg) *msg = std::string("还缺：") + ItemName(bar);
    return false;
  }
  bool foundOld = false;
  bool synced = false;
  if (oldWeapon != ItemId::None) {
    for (auto& s : inv) {
      if (s.id == oldWeapon && s.count > 0) {
        foundOld = true;
        if (s.count == 1) {
          s = InvSlot{next, 1, AbsDay(), 0};
          synced = true;
        } else {
          s.count -= 1;
          synced = AddItem(next, 1, AbsDay()) >= 1;
        }
        break;
      }
    }
  }
  if (!foundOld) synced = AddItem(next, 1, AbsDay()) >= 1;
  if (!synced) {
    inv = before;
    if (msg) *msg = "背包满了，先腾个位置。";
    return false;
  }
  money -= pay;
  weaponEq = next;
  if (msg) *msg = std::string("兵升到了") + ItemName(next) + "。";
  return true;
}

bool World::TryDonateBundle(std::string* msg) {
  if (HasFlag(flags, Flag::JojaMember)) {
    if (msg) *msg = "已入潮贸会员。公所木牌不再接收捐赠。若要修复镇上设施，去潮贸柜台购买服务。";
    return false;
  }
  const ItemId id = HotbarItem();
  if (id == ItemId::None) {
    if (msg) *msg = "快捷栏空着。把要交的东西握在手里。";
    return false;
  }
  for (int bi = 0; bi < kBundleCount; ++bi) {
    auto& b = bundles[bi];
    if (b.done) continue;
    for (int i = 0; i < kBundleSlots; ++i) {
      if (b.need[i] == id && b.have[i] == 0) {
        if (!TakeSelectedItem(id, 1)) return false;
        b.have[i] = 1;
        bool all = true;
        for (int j = 0; j < kBundleSlots; ++j)
          if (b.have[j] == 0) all = false;
        if (all) {
          b.done = true;
          CreditMoney(money, 40);
          Discover("公所木牌上又亮了一格。");
          if (bi == 0) SetFlag(flags, Flag::HasMinecart);
          if (bi == 1) {
            cookLearned |= 0xFFull;
            Discover("茶水间亮了。灶上多了几道菜。");
          }
          if (bi == 2) SetFlag(flags, Flag::HasGreenhouse);
          if (bi == 3) SetFlag(flags, Flag::HasQuarry);
          if (bi == 4) {
            flags2 |= static_cast<uint64_t>(Flag2::PondUpgraded);
            Discover("鱼缸亮了。塘里会多结一层子。");
          }
          if (bi == 5) {
            SetFlag(flags, Flag::HasElevator);
            mineElevator = std::max(mineElevator, 10);
          }
          if (BundlesDone() >= kBundleCount) {
            CreditMoney(money, 200);
            Discover("木牌全亮了。镇上把暖棚的料也备上了。");
            SetFlag(flags, Flag::HasGreenhouse);
            SetFlag(flags, Flag::HasBus);
          }
        }
        CheckSeasonAchievements();
        if (msg) *msg = b.done ? "这一格齐了。" : "放上去了。";
        return true;
      }
    }
  }
  if (msg) *msg = "这块牌暂时不收这个。";
  return false;
}

namespace {
static bool StacksWith(const InvSlot& s, ItemId id, int day, uint8_t quality) {
  return s.id == id && s.quality == quality && (s.day == day || !IsSeafood(id));
}

bool MatchesMuseumCabinet(ItemId item,int cabinet) {
  if (cabinet==0) return IsArtifact(item) || item==ItemId::Starfish || item==ItemId::RareSpecimen;
  if (cabinet==1) return IsMineral(item);
  return IsMuseumSpecimen(item);
}
struct MuseumDonationPlan {
  MuseumDonationPreview preview;
  std::array<InvSlot,kInvSlots> inventory{};
};
MuseumDonationPlan PlanMuseumDonation(const World& w,int cabinet,ItemId item,bool legacy=false) {
  MuseumDonationPlan plan;auto& p=plan.preview;p.cabinet=cabinet;p.item=item;
  p.totalBefore=w.museumN;p.artifactsBefore=w.MuseumArtifactCount();p.mineralsBefore=w.MuseumMineralCount();
  if (!legacy && cabinet!=0 && cabinet!=1) {p.code=MuseumDonationCode::InvalidCabinet;return plan;}
  if (!IsMuseumSpecimen(item)) {p.code=MuseumDonationCode::InvalidItem;return plan;}
  if (!MatchesMuseumCabinet(item,cabinet)) {p.code=MuseumDonationCode::WrongCabinet;return plan;}
  // Once the cabinet has a specimen there is no next debit to preview,
  // including when the donation was the player's last copy.
  const int museumLimit=ClampInt(w.museumN,0,kMuseumSlots);
  if (std::find(w.museum.begin(),w.museum.begin()+museumLimit,item)!=w.museum.begin()+museumLimit) {
    p.code=MuseumDonationCode::AlreadyDonated;return plan;
  }
  for (int i=0;i<kInvSlots;++i)if(w.inv[i].id==item && w.inv[i].count>0) {
    p.consumeSlot=i;p.consumeCountBefore=w.inv[i].count;p.consumeQuality=w.inv[i].quality;p.consumeDay=w.inv[i].day;break;
  }
  if (p.consumeSlot<0) {p.code=MuseumDonationCode::NotOwned;return plan;}
  if (w.museumN<0 || w.museumN>=kMuseumSlots) {p.code=MuseumDonationCode::CabinetFull;return plan;}
  switch(w.museumN+1) {
    case 5:p.rewardItem=ItemId::SeedGreens;p.rewardCount=8;break;
    case 10:p.rewardItem=ItemId::Fertilizer;p.rewardCount=2;break;
    case 20:p.rewardItem=ItemId::SeedAncient;p.rewardCount=1;break;
    case 40:p.rewardItem=ItemId::SprinklerFine;p.rewardCount=1;break;
    case 80:p.rewardItem=ItemId::GoldenClockKit;p.rewardCount=1;break;
  }
  // Copy only inventory. Preserve TakeItem's first-ID debit and zero-slot clearing.
  plan.inventory=w.inv;
  for (int i=0;i<=p.consumeSlot;++i)if(plan.inventory[i].id==item) {
    auto& slot=plan.inventory[i];if(i==p.consumeSlot)--slot.count;
    if(slot.count<=0)slot=InvSlot{};
  }
  if (p.rewardItem!=ItemId::None) {
    bool placed=false;
    for(auto& slot:plan.inventory)if(StacksWith(slot,p.rewardItem,w.AbsDay(),0)) {
      if(slot.count<0 || p.rewardCount>std::numeric_limits<int>::max()-slot.count) {
        p.code=MuseumDonationCode::RewardInventoryFull;return plan;
      }
      slot.count+=p.rewardCount;placed=true;break;
    }
    if(!placed)for(auto& slot:plan.inventory)if(slot.id==ItemId::None || slot.count<=0) {
      slot={p.rewardItem,p.rewardCount,w.AbsDay(),0};placed=true;break;
    }
    if(!placed) {p.code=MuseumDonationCode::RewardInventoryFull;return plan;}
  }
  p.code=MuseumDonationCode::Ready;return plan;
}
const char* MuseumDonationFailure(MuseumDonationCode code,int cabinet) {
  switch(code) {
    case MuseumDonationCode::InvalidCabinet:return "柜子编号无效。";
    case MuseumDonationCode::WrongCabinet:return cabinet==0?"文物柜要文物标本。":"矿物柜要矿物标本。";
    case MuseumDonationCode::NotOwned:return "标本不在背包里。";
    case MuseumDonationCode::AlreadyDonated:return "这件已经在柜子里了。";
    case MuseumDonationCode::CabinetFull:return "柜子满了。";
    case MuseumDonationCode::RewardInventoryFull:return "先腾出位置领取博物馆奖励。";
    default:return "这件不是博物馆收的标本。";
  }
}
MuseumDonationResult CommitMuseumDonation(World& w,const MuseumDonationPlan& plan) {
  MuseumDonationResult r;r.preview=plan.preview;r.code=plan.preview.code;
  if(r.code==MuseumDonationCode::Ready) {
    w.inv=plan.inventory;w.museum[w.museumN++]=plan.preview.item;
    w.AddSkillXp(SkillId::Foraging,8);w.CheckSeasonAchievements();
    r.code=MuseumDonationCode::Donated;r.consumedCount=1;r.xpDelta=8;
    char buf[96];
    std::snprintf(buf,sizeof(buf),"小林收下了%s。文物柜 %d/%d  矿物柜 %d/%d",ItemName(plan.preview.item),
        w.MuseumArtifactCount(),kArtifactN,w.MuseumMineralCount(),kMineralN);
    r.message=buf;
  } else r.message=MuseumDonationFailure(r.code,plan.preview.cabinet);
  r.totalAfter=w.museumN;r.artifactsAfter=w.MuseumArtifactCount();r.mineralsAfter=w.MuseumMineralCount();return r;
}
}
const char* MuseumDonationCodeName(MuseumDonationCode code) {
  static const char* names[]={"ready","donated","invalid_cabinet","invalid_item","wrong_cabinet","not_owned",
    "already_donated","cabinet_full","reward_inventory_full"};
  const int n=int(code);return n>=0 && n<int(sizeof(names)/sizeof(*names))?names[n]:"invalid_argument";
}
MuseumDonationPreview World::PreviewMuseumDonation(int cabinet,ItemId item) const {
  return PlanMuseumDonation(*this,cabinet,item).preview;
}
MuseumDonationResult World::DonateMuseum(int cabinet,ItemId item) {
  return CommitMuseumDonation(*this,PlanMuseumDonation(*this,cabinet,item));
}
bool World::TryDonateMuseum(std::string* msg,int cabinet) {
  ItemId id=HotbarItem();
  if(!MatchesMuseumCabinet(id,cabinet)) {
    id=ItemId::None;
    for(const auto& slot:inv)if(slot.count>0 && MatchesMuseumCabinet(slot.id,cabinet)) {id=slot.id;break;}
  }
  if(id==ItemId::None) {
    if(msg)*msg=cabinet==0?"文物柜要文物标本。":cabinet==1?"矿物柜要矿物标本。":"手里要有标本。";
    return false;
  }
  const auto r=CommitMuseumDonation(*this,PlanMuseumDonation(*this,cabinet,id,true));
  if(msg)*msg=r.message;
  return r.code==MuseumDonationCode::Donated;
}

bool World::FarmReady(const FarmTile& tile) const {
  return tile.crop != CropId::None &&
         (tile.stage >= GrowNeed(tile.crop) || (tile.giant && tile.stage >= 3));
}

const char* World::FarmVerb(const FarmTile& tile) const {
  const ItemId hand = HotbarItem();
  if (hand == ItemId::ScarecrowKit) return "扎草人";
  if (!tile.tilled) return "锄";
  if (FarmFertilizer(hand)) return "施肥";
  if (FarmSprinkler(hand)) return "安潮灌";
  if (tile.crop == CropId::None) return "种";
  if (FarmReady(tile)) return "收";
  return tile.watered ? "看看" : "浇";
}

CropId World::FarmPlantingCrop(bool greenhouse) const {
  const CropId hotbarCrop = CropFromSeed(HotbarItem());
  if (hotbarCrop != CropId::None) return hotbarCrop;
  const Season season = GetSeason(clock.day);
  CropId bestSeasonal = CropId::None;
  CropId bestFallback = CropId::None;
  for (const auto& s : inv) {
    if (s.count <= 0) continue;
    const CropId crop = CropFromSeed(s.id);
    if (crop == CropId::None) continue;
    if (greenhouse || CropAnySeason(crop) || CropSeasonOf(crop) == season) {
      if (bestSeasonal == CropId::None || static_cast<int>(crop) < static_cast<int>(bestSeasonal))
        bestSeasonal = crop;
    } else if (bestFallback == CropId::None || static_cast<int>(crop) < static_cast<int>(bestFallback)) {
      bestFallback = crop;
    }
  }
  return bestSeasonal != CropId::None ? bestSeasonal : bestFallback;
}

ItemId World::CartSeedOffer() const {
  const Season season = GetSeason(clock.day);
  uint64_t ownedMask = 0;
  for (const auto& s : inv) {
    if (s.count <= 0) continue;
    const CropId crop = CropFromSeed(s.id);
    if (crop != CropId::None && static_cast<int>(crop) < 64)
      ownedMask |= 1ull << static_cast<int>(crop);
  }
  // The preview and purchase share the original missing-variety-first rule.
  for (int pass = 0; pass < 3; ++pass) {
    for (int c = 1; c < int(CropId::COUNT); ++c) {
      const auto crop = static_cast<CropId>(c);
      if (CropAnySeason(crop) || CropSeasonOf(crop) != season) continue;
      const bool owned = (c < 64) && ((ownedMask & (1ull << c)) != 0);
      if (pass == 0 && (owned || HasGrownCrop(crop))) continue;
      if (pass == 1 && owned) continue;
      return CropSeedOf(crop);
    }
  }
  return season == Season::Summer ? ItemId::SeedMelon : ItemId::Bait;
}

std::string World::ActFarmTile(FarmTile& t, bool greenhouse, ActionCommitFact* commit) {
  if (commit) *commit = {};
  auto origin = ActionContext(*this, InteractKind::Farm, -1, {});
  origin.cropBefore = t.crop;
  auto record = [&](ActionCommitKind kind, ItemId item = ItemId::None) {
    RecordAction(commit, origin, kind, mineFloor, item);
    if (commit) commit->cropAfter = t.crop;
  };
  auto tool = [&](float cost, ToolId id) -> std::string {
    std::string blocked;
    if (!TrySpendStamina(cost * ToolStaminaScale(id), &blocked)) return blocked;
    return {};
  };
  int domain = 3;
  int tileIdx = 0;
  bool rainAllowed = !greenhouse;
  bool allowSprinkler = greenhouse || FarmLayoutAllowsSprinkler(farmLayout);
  if (&t >= farm.data() && &t < farm.data() + farm.size()) {
    domain = 0;
    tileIdx = static_cast<int>(&t - farm.data());
    rainAllowed = true;
    allowSprinkler = FarmLayoutAllowsSprinkler(farmLayout);
    if (IsUnderGiantCrop(farm.data(), kFarmCols, kFarmRows, tileIdx))
      return "巨型作物占着这块地，先收了它。";
  } else if (&t >= ghFarm.data() && &t < ghFarm.data() + ghFarm.size()) {
    domain = 1;
    tileIdx = static_cast<int>(&t - ghFarm.data());
    rainAllowed = false;
    allowSprinkler = true;
    if (IsUnderGiantCrop(ghFarm.data(), kGhCols, kGhRows, tileIdx))
      return "巨型作物占着这块地，先收了它。";
  } else if (&t >= islandFarm.data() && &t < islandFarm.data() + islandFarm.size()) {
    domain = 2;
    tileIdx = static_cast<int>(&t - islandFarm.data());
    rainAllowed = true;
    allowSprinkler = true;
    if (IsUnderGiantCrop(islandFarm.data(), 4, 3, tileIdx))
      return "巨型作物占着这块地，先收了它。";
  }
  const ItemId hand = HotbarItem();
  if (FarmFertilizer(hand) && t.tilled) {
    if (t.crop != CropId::None && (t.stage > 0 || t.giant))
      return "庄稼已经长出苗了，现在没法施肥。";
    if (hand == ItemId::SpeedGro) {
      if (t.speedGro) return "这格已经撒过生长激素了。";
      if (!TakeSelectedItem(hand, 1)) return "需要生长激素。";
      t.speedGro = true;
      AddSkillXp(SkillId::Farming, 2);
      return "生长激素洒上了。";
    }
    if (t.fertilized || t.fertTier > 0)
      return "这格已经施过肥了，先把手里的肥料收好。";
    if (!TakeSelectedItem(hand, 1)) return "需要肥泥。";
    t.fertilized = true;
    t.fertTier = hand == ItemId::FertilizerBest ? 3 : (hand == ItemId::FertilizerFine ? 2 : 1);
    AddSkillXp(SkillId::Farming, 2);
    return "肥泥撒上了。";
  }
  if (FarmSprinkler(hand) && t.tilled) {
    if (t.HasSprinkler()) return "这格已有潮灌，先把手里的潮灌收好。";
    if (!allowSprinkler) return "海滩畦不能用潮灌。";
    if (!TakeSelectedItem(hand, 1)) return "需要潮灌。";
    t.sprinkler = true;
    t.sprinklerTier = hand == ItemId::SprinklerBest ? 3 : (hand == ItemId::SprinklerFine ? 2 : 1);
    t.watered = true;
    ApplySprinklers();
    return "潮灌安上了。";
  }
  if (!t.tilled) {
    const std::string e = tool(8, ToolId::Hoe);
    if (!e.empty()) return e;
    t.tilled = true;
    if (rainAllowed && IsRainWeather(forecast.weather)) t.watered = true;
    AddSkillXp(SkillId::Farming, 2);
    return "锄好了。";
  }
  if (t.crop == CropId::None) {
    const CropId pick = FarmPlantingCrop(greenhouse);
    const Season s = GetSeason(clock.day);
    if (pick == CropId::None) return "需要种子。";
    if (!greenhouse && !CropAnySeason(pick) && CropSeasonOf(pick) != s) return "这个季节不长。暖棚里可以。";
    const std::string e = tool(2, ToolId::Hoe);
    if (!e.empty()) return e;
    if (!TakeSelectedItem(CropSeedOf(pick), 1)) return "需要种子。";
    t.crop = pick;
    t.stage = 0;
    t.watered = t.watered || (rainAllowed && IsRainWeather(forecast.weather)) ||
                (allowSprinkler && t.HasSprinkler());
    flags2 |= SeasonCropSeenBit(pick);
    AddSkillXp(SkillId::Farming, 2);
    CheckSeasonAchievements();
    record(ActionCommitKind::CropPlanted, CropSeedOf(pick));
    return std::string("种下了") + CropName(pick) + "。";
  }
  if (FarmReady(t)) {
    int n = t.giant ? 9 : 1;
    if ((t.fertilized || t.fertTier > 0) && t.fertTier < 4) n++;
    const int ft = t.fertTier > 0 ? (t.fertTier <= 3 ? t.fertTier : 0) : (t.fertilized ? 1 : 0);
    const uint64_t salt = (uint64_t(domain) << 16) ^ (uint64_t(t.crop) << 8) ^ uint64_t(tileIdx + 1);
    const uint8_t q = RollQuality(false, t.fertilized, ft, salt);
    const ItemId harvest = CropHarvestOf(t.crop);
    if (!CanAddItem(harvest, n, AbsDay(), q)) return "背包满了，庄稼先留在地里。";
    const std::string e = tool(4, ToolId::Hoe);
    if (!e.empty()) return e;
    AddItem(harvest, n, AbsDay(), q);
    AddSkillXp(SkillId::Farming, t.giant ? 40 : 12);
    const CropId harvestedCrop = t.crop;
    const std::string name = CropName(t.crop);
    t.ClearCrop();
    t.watered = t.watered || (rainAllowed && IsRainWeather(forecast.weather)) ||
                (allowSprinkler && t.HasSprinkler());
    t.quality = q;
    flags2 |= SeasonCropSeenBit(harvestedCrop);
    CheckSeasonAchievements();
    record(ActionCommitKind::CropHarvested, harvest);
    return std::string("收上来了：") + name + "。";
  }
  if (!t.watered) {
    const std::string e = tool(4, ToolId::Can);
    if (!e.empty()) return e;
    t.watered = true;
    AddSkillXp(SkillId::Farming, 1);
    record(ActionCommitKind::CropWatered);
    return "浇过了。";
  }
  return "还在长。明天再看。";
}

bool World::TrySpendStamina(float cost, std::string* blocked) {
  if (!std::isfinite(cost) || cost < 0.f) return true;
  if (!std::isfinite(stamina) || stamina <= 0.f) {
    if (!std::isfinite(stamina)) stamina = 0.f;
    if (blocked) *blocked = "没力气了。";
    return false;
  }
  if (!std::isfinite(fatigue) || fatigue < 0.f) fatigue = 0.f;
  const float before = stamina;
  stamina = std::max(0.f, stamina - cost);
  if (before < cost || stamina <= 0.f) {
    fatigue = std::min(100.f, fatigue + std::max(0.f, cost - before) * 2.5f + 10.f);
  } else if (before <= 30.f) {
    fatigue = std::min(100.f, fatigue + cost * 1.2f);
  }
  if (stamina <= 0.f && !HasFlag(flags, Flag::TiredHint)) {
    SetFlag(flags, Flag::TiredHint);
    Discover("力气用尽了。回去睡一觉。");
  }
  return true;
}

int World::HeartsOfNpc(NpcId id) const {
  const Npc* n = FindNpc(*this, id);
  return n ? HeartsOf(n->relation) : 0;
}

bool World::TideForecastUnlocked() const {
  return HasFlag(flags, Flag::ChenToldTide) || HeartsOfNpc(NpcId::Chen) >= 3;
}

bool World::TryMarry(NpcId id, std::string* msg) {
  if (HasFlag(flags, Flag::Married) || weddingOn >= 0) {
    if (msg) *msg = "家里已经有人了。";
    return false;
  }
  if (!CanMarry(id)) {
    if (msg) *msg = "对方不谈成亲。";
    return false;
  }
  Npc* target = FindNpc(*this, id);
  if (!target) {
    if (msg) *msg = "镇上没有这个人。";
    return false;
  }
  if (HasFlag(flags, Flag::Dating) && datingId != NpcId::COUNT && datingId != id) {
    if (msg) *msg = "先把现在的约会说清楚。";
    return false;
  }
  if (HeartsOf(target->relation) < kMarryHearts) {
    if (msg) *msg = "心还不够。";
    return false;
  }
  if (CountItem(ItemId::Keepsake) <= 0) {
    if (msg) *msg = "还缺一根红线。";
    return false;
  }
  if (!NpcInTown(id, GetSeason(clock.day))) {
    if (msg) *msg = "人不在镇上。";
    return false;
  }
  TakeItem(ItemId::Keepsake, 1);
  spouseId = id;
  marriedDays = 0;
  weddingOn = AbsDay() + kWeddingDelayDays;
  target->met = true;
  target->relation = std::max(target->relation, kMarryHearts * kRelationPerHeart);
  flags &= ~static_cast<uint64_t>(Flag::Dating);
  datingId = NpcId::COUNT;
  UpdateNpcs();
  const std::string text = std::string(NpcName(id)) + "点了头。三日后办酒。";
  if (msg) *msg = text;
  Discover(text);
  return true;
}

bool World::TryDate(NpcId id, std::string* msg) {
  if (HasFlag(flags, Flag::Married) || weddingOn >= 0) {
    if (msg) *msg = "家里已经有人了。";
    return false;
  }
  if (!CanMarry(id)) {
    if (msg) *msg = "对方不谈约会。";
    return false;
  }
  Npc* target = FindNpc(*this, id);
  if (!target) {
    if (msg) *msg = "镇上没有这个人。";
    return false;
  }
  if (HasFlag(flags, Flag::Dating)) {
    if (datingId == id) {
      if (msg) *msg = "你们已经在约会了。";
    } else if (msg) {
      *msg = "先把现在的约会说清楚。";
    }
    return false;
  }
  if (HeartsOf(target->relation) < kDateHearts) {
    if (msg) *msg = "心还不够。先走到四颗。";
    return false;
  }
  if (!NpcInTown(id, GetSeason(clock.day))) {
    if (msg) *msg = "人不在镇上。";
    return false;
  }
  if (CountItem(ItemId::TideFlower) <= 0) {
    if (msg) *msg = "还缺一把潮花。";
    return false;
  }
  TakeItem(ItemId::TideFlower, 1);
  datingId = id;
  SetFlag(flags, Flag::Dating);
  target->met = true;
  target->relation = std::max(target->relation, kDateHearts * kRelationPerHeart);
  const std::string text = std::string(NpcName(id)) + "接过潮花。从今天起，算是约会。";
  if (msg) *msg = text;
  Discover(text);
  return true;
}

void World::ClearPendingHeart() {
  pendingHeart.clear();
  pendingHeartNpc = NpcId::COUNT;
  pendingHeartKind = HeartPendingKind::None;
  pendingHeartThreshold = 0;
  pendingHeartRevision = 0;
}

void World::DeferInvalidDedicated12() {
  if (pendingHeartKind == HeartPendingKind::Dedicated && pendingHeartThreshold == 12 &&
      !EligibleDedicated12(*this, pendingHeartNpc)) ClearPendingHeart();
}

void World::MaybeHeartEvent(Npc& n) {
  DeferInvalidDedicated12();  // Must precede the generic unread-slot early return.
  if (!pendingHeart.empty()) return;
  const int h = HeartsOf(n.relation);
  const int dedicated = DedicatedHeartIndex(n.id);
  const int marks[] = {2, 4, 6, 8, 10, 12};
  for (int i = 0; i < 6; ++i) {
    if (h < marks[i]) continue;
    if (marks[i] == 12 && (!HasFlag(flags, Flag::Married) || spouseId != n.id)) continue;
    const uint8_t bit = static_cast<uint8_t>(1u << i);
    if (dedicated >= 0 ? (dedicatedHeartDelivered[dedicated] & bit) : (n.heartSeen & bit)) continue;
    n.heartSeen |= bit;  // A catch-up bit was already set; no rewards are replayed.
    pendingHeart = HeartEventText(n.id, marks[i]);
    pendingHeartNpc = n.id;
    pendingHeartKind = dedicated >= 0 ? HeartPendingKind::Dedicated : HeartPendingKind::Legacy;
    pendingHeartThreshold = dedicated >= 0 ? marks[i] : 0;
    pendingHeartRevision = dedicated >= 0 ? 1 : 0;
    Discover(pendingHeart);
    return;
  }
}

bool World::TryAcceptQuest(int index, std::string* msg) {
  if (index < 0 || index >= (int)quests.size()) return false;
  Quest& q = quests[index];
  if (q.kind == QuestKind::None) return false;
  if (q.completed) {
    if (msg) *msg = "这张已经做完了。";
    return false;
  }
  if (q.accepted) {
    if (msg) *msg = "这张已经接下了。";
    return false;
  }
  q.accepted = true;
  if (msg) *msg = std::string("接下了：") + QuestKindName(q.kind) + " · " + NpcName(q.from);
  return true;
}

bool World::TryTurnInQuest(int index, std::string* msg) {
  if (index < 0 || index >= (int)quests.size()) return false;
  Quest& q = quests[index];
  if (q.kind == QuestKind::None || !q.accepted || q.completed) {
    if (msg) *msg = "还没接，或已经做完。";
    return false;
  }
  if (q.kind == QuestKind::Talk || (q.kind == QuestKind::Story && q.item == ItemId::None)) {
    if (msg) *msg = "去跟人说一声。";
    return false;
  }
  if (q.item == ItemId::None || q.qty <= 0) {
    if (msg) *msg = "还没接，或已经做完。";
    return false;
  }
  if (CountItem(q.item) < q.qty) {
    if (msg) *msg = std::string("还缺：") + ItemName(q.item);
    return false;
  }
  TakeItem(q.item, q.qty);
  const int gained = CreditMoney(money, q.reward);
  q.completed = true;
  const std::string text = std::string("交差了。零钱 +") + std::to_string(gained);
  if (msg) *msg = text;
  Discover(text);
  if (q.kind == QuestKind::Story) RefreshStoryQuest();
  return true;
}

bool World::NoteTalkQuest(NpcId id) {
  bool any = false;
  for (auto& q : quests) {
    if (q.kind != QuestKind::Talk && !(q.kind == QuestKind::Story && q.item == ItemId::None)) continue;
    if (!q.accepted || q.completed) continue;
    if (q.talkTo != id) continue;
    q.completed = true;
    const int gained = CreditMoney(money, q.reward);
    Discover(std::string("话带到了。零钱 +") + std::to_string(gained));
    any = true;
  }
  if (any) RefreshStoryQuest();
  return any;
}

namespace {
// Autumn 15. Leave the stall frontage, river crossing, working doorways
// and the full approach to the counter clear. People meet at the yard,
// on the seawall and outside the hall as well as at the stall itself.
Vec2 LanternGathering(NpcId id) {
  static constexpr Vec2 stops[] = {
      {130,215}, {267,219}, {194,192}, {143,211},  // Chen, Zhen, Lin, Qiang
      {182,248}, {116,221}, {198,251}, {177,194},  // Po, Fu, Zhou, Teacher
      {311,230}, {350,231}, {212,190}, {223,195},  // Mayor, Painter, Ji, Hai
      {281,222}, {332,232}, {113,239}, {161,246},  // Mei, Yun, Shan, He
      {216,247}, {355,213}, {117,202}, {377,231},  // Tao, Jun, Xian, Clerk
      {369,216}, {150,226}, {342,224}, {300,235},  // Cart, Kid, Smith, Inn
      {163,211}, {186,265}, {205,264}, {396,235},  // Diver, Parrot, Granny, QQ
  };
  static_assert(std::size(stops) == static_cast<size_t>(NpcId::COUNT));
  return stops[static_cast<size_t>(id)];
}
} // namespace

void World::UpdateNpcs() {
  const bool low = tide.flatsWalkable;
  const bool hours = ShopHours();
  const bool fest = IsLanternFestival(clock.day);
  const int m = SafeMinuteInt(clock.minute);
  const Season season = GetSeason(clock.day);
  const bool legacy = layoutId == LayoutId::Legacy;
  const bool married = HasFlag(flags, Flag::Married);
  const bool festHours = fest && m >= 16 * 60 && m < 22 * 60;
  const bool spouseHomeHours = m >= 18 * 60 || m < 9 * 60;
  const Vec2 shopPos = legacy ? Vec2{} : ShopRect(layoutId).pos;
  const Vec2 homePos = (!legacy && married && spouseHomeHours) ? HomeRect(layoutId).pos : Vec2{};
  for (auto& n : npcs) {
    if (n.visitingShop && (!shopOpenToday || !hours)) n.visitingShop = false;
    if (n.visitingShop) {
      if (scene == Scene::Shop)
        n.pos = {36.f + float((int)n.id % 6) * 14.f, 56.f};
      else
        n.pos = legacy ? Vec2{148.f + float((int)n.id % 4) * 8.f, 220.f}
                       : Vec2{shopPos.x - 12.f + float((int)n.id % 4) * 8.f, shopPos.y + 4.f};
      continue;
    }
    n.pos = CachedNpcPlaceAt(n.id, clock, forecast, low, flags, layoutId);
    const Vec2 special = SpecialNpcPosition(scene, n.id);
    if (special.x >= 0.f) n.pos = special;
    const bool isSpouse = married && n.id == spouseId;
    if (festHours && (NpcInTown(n.id, season) || isSpouse)) {
      n.pos = legacy
                  ? Vec2{150.f + float((int)n.id % 8) * 12.f, 188.f + float((int)n.id / 8) * 10.f}
                  : LanternGathering(n.id);
    }
    if (isSpouse) {
      if (n.pos.x < 0.f) n.pos = NpcHome(n.id, layoutId);
      if (scene == Scene::Home && spouseHomeHours)
        n.pos = {100.f, 56.f};
      else if (spouseHomeHours)
        n.pos = legacy ? Vec2{80.f, 248.f} : Vec2{homePos.x + 8.f, homePos.y + 8.f};
    }
  }
}

bool World::ShopHours() const {
  const int m = SafeMinuteInt(clock.minute);
  return m >= kShopOpenStartMin && m <= kShopOpenEndMin;
}

void World::MaybeShopVisitor() {
  if (!shopOpenToday) return;
  const int m = SafeMinuteInt(clock.minute);
  if (!ShopHours()) return;
  if (forecast.weather == Weather::Typhoon) return;
  if (static_cast<int64_t>(m) - static_cast<int64_t>(lastVisitorMinute) < 35) return;
  lastVisitorMinute = m;
  Rng rng(Mix(seed ^ uint64_t(AbsDay()) * 9 ^ uint64_t(m)));
  const Season season = GetSeason(clock.day);
  const bool married = HasFlag(flags, Flag::Married);
  int cand[static_cast<int>(NpcId::COUNT)];
  int candN = 0;
  for (int i = 0; i < (int)npcs.size() && candN < static_cast<int>(NpcId::COUNT); ++i) {
    if (npcs[i].visitingShop) continue;
    if (!NpcInTown(npcs[i].id, season) && !(married && npcs[i].id == spouseId)) continue;
    if (npcs[i].id == NpcId::Chen && forecast.chenFishes && m < 8 * 60 + 30) continue;
    cand[candN++] = i;
  }
  if (candN == 0) return;
  Npc& n = npcs[cand[rng.Int(0, candN - 1)]];
  n.visitingShop = true;
  if (season == Season::Winter) {
    winterVisitorMask |= (1ull << (int)n.id);
    int bits = 0;
    for (int i = 0; i < (int)NpcId::COUNT; ++i)
      if (winterVisitorMask & (1ull << i)) bits++;
    winterUniqueVisitors = bits;
    shopVisitsWinter++;
  }
  UpdateNpcs();
  Discover(std::string("铺子里来了人：") + NpcName(n.id) + "。");
}

void World::MaybeFinishBoat() {
  if (HasFlag(flags, Flag::QiangWillBuild) && !HasFlag(flags, Flag::BoatReady) &&
      qiangBuildDay >= 0 && AbsDay() > qiangBuildDay) {
    SetFlag(flags, Flag::BoatReady);
    hasBoat = true;
    Discover("船坞那边立着一条小船。阿强说：拿去。");
  }
}

int World::CountItem(ItemId id) const {
  int n = 0;
  for (const auto& s : inv)
    if (s.id == id && s.count > 0)
      n = (s.count > std::numeric_limits<int>::max() - n) ? std::numeric_limits<int>::max() : n + s.count;
  return n;
}

// Only seafood ages (ItemFreshnessDays); everything else stacks across days so
// eggs and dishes made on different days do not each eat a bag slot.
bool World::CanAddItem(ItemId id, int n, int day, uint8_t quality) const {
  const int raw = static_cast<int>(id);
  if (raw <= static_cast<int>(ItemId::None) || raw >= static_cast<int>(ItemId::COUNT) || n <= 0)
    return false;
  for (const auto& s : inv) {
    if (StacksWith(s, id, day, quality))
      return s.count >= 0 && n <= std::numeric_limits<int>::max() - s.count;
  }
  for (const auto& s : inv)
    if (s.id == ItemId::None || s.count <= 0) return true;
  return false;
}

int World::AddItem(ItemId id, int n, int day, uint8_t quality) {
  if (!CanAddItem(id, n, day, quality)) return 0;
  for (auto& s : inv) {
    if (StacksWith(s, id, day, quality)) {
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

bool World::TakeItem(ItemId id, int n) {
  if (id == ItemId::None || n <= 0) return false;
  if (CountItem(id) < n) return false;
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

bool World::TakeSelectedItem(ItemId expected, int n) {
  if (expected == ItemId::None || n <= 0) return false;
  if (hotbarSel >= 0 && hotbarSel < kInvSlots) {
    InvSlot& s = inv[hotbarSel];
    if (s.id == expected && s.count >= n) {
      s.count -= n;
      if (s.count <= 0) s = InvSlot{};
      return true;
    }
  }
  return TakeItem(expected, n);
}

int World::TakeAnyGift(ItemId preferred) {
  if (preferred != ItemId::None && !IsProtectedUniqueItem(preferred) &&
      preferred != ItemId::TideFlower && preferred != ItemId::WeaponPole &&
      CountItem(preferred) > 0) {
    TakeItem(preferred, 1);
    return (int)preferred;
  }
  for (auto& s : inv) {
    if (IsGift(s.id) && s.count > 0 && !IsProtectedUniqueItem(s.id) &&
        s.id != ItemId::TideFlower && s.id != ItemId::WeaponPole) {
      ItemId id = s.id;
      TakeItem(id, 1);
      return (int)id;
    }
  }
  return 0;
}

std::array<BuildingBase, 7> SharedBuildingBases(LayoutId layoutId) {
  return {{{HomeRect(layoutId).pos, -15, 15, -12, -3},
           {ShopRect(layoutId).pos, -15, 15, -12, -3},
           {SaloonRect(layoutId).pos, -15, 15, -12, -3},
           {CoopRect(layoutId).pos, -11.5f, 12.5f, -12, -3},
           {BarnRect(layoutId).pos, -12, 12, -11, -3},
           {MuseumRect(layoutId).pos, -19, 19, -12, -3},
           {SmithRect(layoutId).pos, -24.5f, 18.5f, -12, -3}}};
}

bool SharedBuildingContains(Vec2 at, float margin, LayoutId layoutId) {
  return GeometryBuildingContains(layoutId,at,margin);
}

namespace {
// Foot positions on the grass, not saved homes. The first eight are by
// the fields, the next eight by the barn, then alternates for blocked sites.
constexpr int kYardPerHouse = 8;
constexpr std::array<Vec2, 21> kCoastalYard{{
  {84,324}, {68,322}, {46,344}, {61,347}, {51,324},
  {100,327}, {77,345}, {96,348},
  {99,309}, {140,346}, {157,326}, {161,346}, {115,308},
  {93,292}, {18,280}, {17,307},
  {22,348}, {162,302}, {226,268}, {137,268}, {117,257}
}};
static_assert(kCoastalYard.size() >= 2 * kYardPerHouse);

// The final three incubator slots were serialized in a tight row, 12 units
// apart even for full-size dinosaurs. Give their default slots room to turn.
// Keep custom positions, legacy houses and the save layout untouched.
Vec2 HousePresence(const std::vector<Animal>& herd, int area, int index) {
  const Vec2 stored = herd[size_t(index)].pos;
  if (index < 5 || index >= kYardPerHouse || herd.size() > kYardPerHouse ||
      stored.x != 40.f + 12.f * index || stored.y != 64.f) return stored;
  constexpr Vec2 corners[2][3] = {
      {{116, 66}, {120, 42}, {27, 46}},
      {{123, 65}, {26, 78}, {72, 38}},
  };
  const Vec2 candidate = corners[area][index - 5];
  for (size_t i = 0; i < herd.size(); ++i) {
    if (i == size_t(index)) continue;
    const Vec2 p = herd[i].pos;
    if (i >= 5u && p.x == 40.f + 12.f * float(i) && p.y == 64.f) continue;
    if (Dist(candidate, p) < 20.f) return stored;
  }
  return candidate;
}

template <class Fn>
void VisitAnimalPresences(const World& w, Fn&& visitor, bool settleDaylight = false) {
  if (w.coopAnimals.empty() && w.barnAnimals.empty()) return;
  const bool weatherOK = !IsRainWeather(w.forecast.weather) && GetSeason(w.clock.day) != Season::Winter;
  const bool daytime = w.clock.minute >= 6.f * 60.f && w.clock.minute < 18.f * 60.f;

  // Check whether any animal actually needs an outdoor pasture slot before
  // building the occupancy grid; indoor-only herds skip obstacle projection.
  bool anyOutdoor = false;
  if (settleDaylight || (weatherOK && daytime)) {
    for (const auto* herd : {&w.coopAnimals, &w.barnAnimals}) {
      for (const auto& animal : *herd) {
        if (animal.CanCare() && animal.outside) {
          anyOutdoor = true;
          break;
        }
      }
      if (anyOutdoor) break;
    }
  }

  constexpr int cols = 21, rows = 5;
  constexpr float x0 = 128.f, spacing = 24.f;
  constexpr std::array<float, rows> ys{{320.f, 344.f, 296.f, 272.f, 248.f}};
  const bool coastal = w.layoutId == LayoutId::Coastal;
  const int capacity = coastal ? int(kCoastalYard.size()) : cols * rows;
  const auto site = [&](int n) -> Vec2 {
    if (coastal) return kCoastalYard[size_t(n)];
    return {x0 + spacing * float(n % cols), ys[size_t(n / cols)]};
  };
  std::array<int, 2 * kYardPerHouse> favorite{};
  favorite.fill(-1);
  std::array<bool, cols * rows> blocked{};
  if (anyOutdoor) {
    auto reserveOn = [&](std::array<bool, cols * rows>& grid, Vec2 obstacle, float radius, bool dynamic = false) {
      if (!std::isfinite(obstacle.x) || !std::isfinite(obstacle.y)) return;
      // Hand-spaced sites leave four units beyond fixed prompt circles.
      // Player-built objects and trees need a full interaction radius.
      const float limit = radius + ((coastal && !dynamic) ? 4.f : 12.f);
      if (coastal) {
        for (int n = 0; n < capacity; ++n) {
          if (!grid[size_t(n)] && Dist(site(n), obstacle) <= limit) grid[size_t(n)] = true;
        }
        return;
      }
      if (obstacle.x + limit < x0 || obstacle.x - limit > x0 + spacing * float(cols - 1)) return;
      const float limit2 = limit * limit;
      const int left = std::max(0, int(std::ceil((obstacle.x - limit - x0) / spacing)));
      const int right = std::min(cols - 1, int(std::floor((obstacle.x + limit - x0) / spacing)));
      for (int y = 0; y < rows; ++y) {
        const float dy = ys[size_t(y)] - obstacle.y;
        if (std::abs(dy) > limit) continue;
        const float dy2 = dy * dy;
        for (int x = left; x <= right; ++x) {
          const float dx = (x0 + spacing * float(x)) - obstacle.x;
          if (dx * dx + dy2 <= limit2) grid[size_t(y * cols + x)] = true;
        }
      }
    };
    // Static buildings and landmarks depend only on (layoutId, seed); cache the
    // base blocked grid instead of constructing a temporary World on every query.
    struct StaticBlockedCache {
      bool valid = false;
      LayoutId layout = LayoutId::Legacy;
      uint64_t seed = 0;
      std::array<bool, cols * rows> grid{};
    };
    static thread_local StaticBlockedCache sBlockedCache;
    if (!sBlockedCache.valid || sBlockedCache.layout != w.layoutId ||
        (w.layoutId == LayoutId::Coastal && sBlockedCache.seed != w.seed)) {
      std::array<bool, cols * rows> base{};
      const auto yard = w.layoutId == LayoutId::Coastal ? Habitat(w.layoutId, "production") : GeometryRect{};
      const float coastalDike = w.layoutId == LayoutId::Coastal ? Geometry(w.layoutId).dikeTop + 4.f : 0.f;
      for (int n = 0; n < capacity; ++n) {
        const Vec2 at = site(n);
        base[size_t(n)] = SharedBuildingContains(at, 4.f, w.layoutId) ||
            (coastal && (at.x < yard.left || at.x > yard.right || at.y < yard.top || at.y > yard.bottom ||
                         !GeometryWalkable(w.layoutId, Scene::Overworld, at, Weather::Clear, false, coastalDike, w.seed)));
      }
      for (const Place& p : {HomeRect(w.layoutId), ShopRect(w.layoutId), SaloonRect(w.layoutId), CoopRect(w.layoutId), BarnRect(w.layoutId),
                             SmithRect(w.layoutId), CarpenterRect(w.layoutId), HallRect(w.layoutId), MuseumRect(w.layoutId), GreenhouseRect(w.layoutId),
                             MineEntrance(w.layoutId), QuestBoardPlace(w.layoutId), ShippingBinPlace(w.layoutId), BoatDock(w.layoutId)})
        reserveOn(base, p.pos, p.radius + (coastal ? 0.f : 6.f));
      if (w.layoutId == LayoutId::Coastal)
        reserveOn(base, FishPondPlace(w.layoutId).pos, FishPondPlace(w.layoutId).radius + 6.f);
      for (const auto& p : FishSpots(w.layoutId))
        if (p.scene == Scene::Overworld) reserveOn(base, p.place.pos, p.place.radius);
      // PlayPlace is scene-dependent, so use an otherwise empty overworld for its
      // fixed landmark definitions. Dynamic NPCs do not make animals jump slots.
      World landmarks;
      landmarks.layoutId = w.layoutId;
      landmarks.scene = Scene::Overworld;
      for (int k = int(InteractKind::Hive); k < int(InteractKind::COUNT); ++k) {
        const Place p = landmarks.PlayPlace(static_cast<InteractKind>(k));
        if (p.radius > 0.f) reserveOn(base, p.pos, p.radius);
      }
      sBlockedCache.valid = true;
      sBlockedCache.layout = w.layoutId;
      sBlockedCache.seed = w.seed;
      sBlockedCache.grid = base;
    }
    blocked = sBlockedCache.grid;
    for (const auto& tree : w.fruitTrees) reserveOn(blocked, tree.pos, 10.f, true);
    for (const auto& machine : w.machines) reserveOn(blocked, machine.pos, 10.f, true);
    for (const auto& chest : w.chests)
      if (chest.scene == Scene::Overworld) reserveOn(blocked, chest.pos, 10.f, true);
    if (coastal) {
      // Reserve returning animals' usual spots before looking for spares.
      // A hatch in the coop must not move an entire row of cattle.
      for (int area = 0; area < 2; ++area) {
        const auto& herd = area == 0 ? w.coopAnimals : w.barnAnimals;
        for (int i = 0; i < std::min(int(herd.size()), kYardPerHouse); ++i) {
          const int n = area * kYardPerHouse + i;
          if (herd[size_t(i)].outside && herd[size_t(i)].CanCare() && !blocked[size_t(n)]) {
            favorite[size_t(n)] = n;
            blocked[size_t(n)] = true;
          }
        }
      }
    }
  }

  int next = 0;
  for (int area = 0; area < 2; ++area) {
    const auto& herd = area == 0 ? w.coopAnimals : w.barnAnimals;
    for (int i = 0; i < int(herd.size()); ++i) {
      const auto& animal = herd[size_t(i)];
      AnimalPresence p{{area, i}, area == 0 ? Scene::Coop : Scene::Barn, animal.pos, 12.f};
      if (coastal) p.pos = HousePresence(herd, area, i);
      const bool validRoom = std::isfinite(p.pos.x) && std::isfinite(p.pos.y) &&
          p.pos.x >= 16.f && p.pos.x <= kRoomW - 16.f && p.pos.y >= 24.f && p.pos.y <= kRoomH - 16.f;
      // Large old herds are clustered into reachable groups. The original
      // serialized positions stay untouched; paged nearby selection reaches
      // each member even when several share one visible group.
      if (!validRoom || herd.size() > 128) {
        p.pos = {32.f + 16.f * float(i % 7), 32.f + 16.f * float((i / 7) % 2)};
      }
      p.indoors = p.pos;
      if (anyOutdoor && animal.CanCare() && animal.outside) {
        int n = coastal && i < kYardPerHouse ? favorite[size_t(area * kYardPerHouse + i)] : -1;
        if (n < 0) {
          while (next < capacity && blocked[size_t(next)]) ++next;
          if (next < capacity) n = next++;
        }
        if (n >= 0) {
          p.scene = Scene::Overworld;
          p.pos = site(n);
        }
      }
      if (!visitor(p)) return;
    }
  }
}

// The saved outside bit is a request. Full or obstructed fields leave
// some animals inside. Replay the same bounded placement at settlement,
// even after sunset or a change in weather at the start of the next day.
std::vector<bool> PastureMeals(const World& w, bool eligible) {
  std::vector<bool> meals(w.coopAnimals.size() + w.barnAnimals.size(), false);
  if (eligible) {
    VisitAnimalPresences(w, [&](const AnimalPresence& p) {
      const size_t start = p.ref.area == 0 ? 0 : w.coopAnimals.size();
      meals[start + size_t(p.ref.index)] = p.scene == Scene::Overworld;
      return true;
    }, true);
  }
  return meals;
}
}  // namespace

bool World::TryBringInAnimals(std::string* msg) {
  const auto meals = PastureMeals(*this, clock.minute >= 360.f &&
      GetSeason(clock.day) != Season::Winter && !IsRainWeather(forecast.weather));
  size_t index = 0;
  bool changed = false;
  auto bringIn = [&](Animal& a) {
    // Keep today's meal across recall, including save/load. The extra
    // unhurried grazing bonus only applies when left out until dusk.
    if (meals[index++]) a.fed = true;
    if (a.CanCare() && a.outside) { a.outside = false; changed = true; }
  };
  for (auto& a : coopAnimals) bringIn(a);
  for (auto& a : barnAnimals) bringIn(a);
  if (msg) *msg = changed ? "两处棚舍的动物今天回棚了。" : "没有需要收回的动物。";
  return changed;
}

void World::TickAnimalsDaily() {
  const Season s = GetSeason(clock.day);
  TickAnimalsDaily(s != Season::Winter && !IsRainWeather(forecast.weather));
}

void World::TickAnimalsDaily(bool yesterdayGrazeOk) {
  const Season s = GetSeason(clock.day);
  const bool todayGrazeOk = s != Season::Winter && !IsRainWeather(forecast.weather);
  const auto meals = PastureMeals(*this, yesterdayGrazeOk);
  size_t index = 0;
  auto tick = [&](Animal& a) {
    const bool grazed = meals[index++];
    if (a.incubating) {
      a.produceReady = false;
      a.outside = false;
      return;
    }
    if (grazed) a.fed = true;
    if (HasFlag(flags, Flag::HasAutoFeed) || autoCollect) a.fed = true;
    a.outside = todayGrazeOk;
    a.mood = ClampInt(a.mood + AnimalMoodDelta(a.fed, a.petted, grazed), 0, 100);
    const bool pigOk = (a.kind != AnimalKind::Pig) || yesterdayGrazeOk;
    if (a.fed && a.mood >= 20 && pigOk) a.produceReady = true;
    else if (!a.fed && a.mood < 50) a.produceReady = false;
    if (autoCollect && a.produceReady) {
      const uint8_t q = Animal::QualityAt(a.mood);
      if (AddItem(AnimalProduct(a.kind), 1, AbsDay(), q) >= 1) a.produceReady = false;
    }
    a.fed = false;
    a.petted = false;
  };
  for (auto& a : coopAnimals) tick(a);
  for (auto& a : barnAnimals) tick(a);
  if (hutchCritter != ItemId::None) hutchReady = true;
}

std::vector<AnimalPresence> World::AnimalPresences() const {
  std::vector<AnimalPresence> result;
  result.reserve(coopAnimals.size() + barnAnimals.size());
  VisitAnimalPresences(*this, [&](const AnimalPresence& p) {
    result.push_back(p);
    return true;
  });
  return result;
}

bool World::AnimalPresenceAt(AnimalRef ref, AnimalPresence* out) const {
  if (ref.area < 0 || ref.area > 1 || ref.index < 0) return false;
  const auto& herd = ref.area == 0 ? coopAnimals : barnAnimals;
  if (ref.index >= int(herd.size())) return false;
  bool found = false;
  VisitAnimalPresences(*this, [&](const AnimalPresence& p) {
    if (p.ref.area == ref.area && p.ref.index == ref.index) {
      if (out) *out = p;
      found = true;
      return false;
    }
    return true;
  });
  return found;
}

float World::WaterlineY() const {
  const auto& g=Geometry(layoutId);
  return g.deepTop + tide.height * (g.dikeTop - g.deepTop + 4.f);
}

bool World::CanWalk(Vec2 p) const {
  return GeometryWalkable(layoutId,scene,p,forecast.weather,inBoat,WaterlineY(),seed);
}
bool World::CanTraverse(Vec2 from, Vec2 to) const {
  if (!GeometryCanTraverse(layoutId, scene, from, to, forecast.weather, inBoat, WaterlineY(), seed))
    return false;
  if (scene == Scene::Overworld && inBoat) {
    const auto& g = Geometry(layoutId);
    const float base = WaterlineY();
    struct WaterBbox {
      const std::vector<Vec2>* poly = nullptr;
      float minX = 0, maxX = 0, minY = 0, maxY = 0;
    };
    auto nonOceanWater = [](LayoutId id) -> const std::vector<WaterBbox>& {
      auto build = [](LayoutId layout) {
        std::vector<WaterBbox> out;
        for (const auto& body : Geometry(layout).waterBodies) {
          if (body.kind == FishSpotKind::Ocean || body.polygon.empty()) continue;
          WaterBbox b{&body.polygon, body.polygon[0].x, body.polygon[0].x,
                      body.polygon[0].y, body.polygon[0].y};
          for (size_t i = 1; i < body.polygon.size(); ++i) {
            b.minX = std::min(b.minX, body.polygon[i].x);
            b.maxX = std::max(b.maxX, body.polygon[i].x);
            b.minY = std::min(b.minY, body.polygon[i].y);
            b.maxY = std::max(b.maxY, body.polygon[i].y);
          }
          out.push_back(b);
        }
        return out;
      };
      if (id == LayoutId::Legacy) {
        static const std::vector<WaterBbox> kLegacy = build(LayoutId::Legacy);
        return kLegacy;
      }
      static const std::vector<WaterBbox> kCoastal = build(LayoutId::Coastal);
      return kCoastal;
    };
    const bool constantX = (from.x == to.x);
    const float fixedWl =
        (layoutId == LayoutId::Legacy || !constantX)
            ? base
            : GeometryWaterline(layoutId, base, from.x, seed);
    const auto& nonOcean = nonOceanWater(layoutId);
    auto inBoatWater = [&](Vec2 p) {
      const float wl = (layoutId == LayoutId::Legacy || constantX)
                           ? fixedWl
                           : GeometryWaterline(layoutId, base, p.x, seed);
      if (p.y > g.deepTop - 8.f && p.y < std::max(wl, g.flatsTop)) return true;
      if (layoutId == LayoutId::Coastal) {
        for (const auto& wb : nonOcean) {
          if (p.x < wb.minX - 1e-4f || p.x > wb.maxX + 1e-4f ||
              p.y < wb.minY - 1e-4f || p.y > wb.maxY + 1e-4f)
            continue;
          if (GeometryContains(*wb.poly, p)) return true;
        }
      }
      return false;
    };
    if (inBoatWater(from)) {
      if (!inBoatWater(to)) return false;
      const float distance = Dist(from, to);
      const int n = std::max(1, int(std::ceil(distance / 0.5f)));
      for (int i = 1; i < n; ++i) {
        const Vec2 p{from.x + (to.x - from.x) * float(i) / n,
                     from.y + (to.y - from.y) * float(i) / n};
        if (!inBoatWater(p)) return false;
      }
    } else if (from.y < g.dikeTop && !inBoatWater(to) && to.y >= from.y) {
      return false;
    }
  }
  return true;
}

Interactable World::Query(Vec2 pos, bool skipOverworldNpcs) const {
  Interactable best;
  if (!std::isfinite(pos.x) || !std::isfinite(pos.y)) return best;
  if (sitting && scene == Scene::Overworld && Dist(pos, player) < .001f) {
    const Place seat = DikeSit(layoutId);
    if (Dist(pos, seat.pos) <= seat.radius)
      return {InteractKind::SitDike, seat.pos, seat.radius, "起身", "堤坝", 0};
  }
  float bestD2 = 1e12f;
  auto tryHit = [&](InteractKind kind, Vec2 pp, float r, const char* verb, const char* title,
                    int index, int animalArea = -1) -> bool {
    const float dx = pos.x - pp.x;
    const float dy = pos.y - pp.y;
    const float d2 = dx * dx + dy * dy;
    // A villager can cross a public counter. Only break an exact tie at
    // its centre, preserving conversations with anyone standing nearby.
    const bool counter = kind == InteractKind::ShippingBin || kind == InteractKind::FestivalStall;
    const bool atCounter = counter && best.kind == InteractKind::Npc &&
                           d2 <= 3.f * 3.f && d2 == bestD2;
    if (d2 > r * r || (d2 >= bestD2 && !atCounter)) return false;
    if ((kind == InteractKind::Rock || kind == InteractKind::Bubble) &&
        !TidalFootExposed(*this, pp)) return false;
    bestD2 = d2;
    best = {kind, pp, r, verb, title, index, animalArea};
    return true;
  };
  const auto& fishSpots = FishSpots(layoutId);
  for (size_t spotIndex = 0; spotIndex < fishSpots.size(); ++spotIndex) {
    const auto& spot = fishSpots[spotIndex];
    if (spot.scene != scene) continue;
    tryHit(InteractKind::FishSpot, spot.place.pos, spot.place.radius, "钓", spot.place.name,
           int(spotIndex));
  }
  auto rectDist2 = [&](float l, float r, float t, float b) -> float {
    float dx = 0.f;
    if (pos.x < l) dx = l - pos.x;
    else if (pos.x > r) dx = pos.x - r;
    float dy = 0.f;
    if (pos.y < t) dy = t - pos.y;
    else if (pos.y > b) dy = pos.y - b;
    return dx * dx + dy * dy;
  };
  auto queryFarmGrid = [&](const FarmTile* tiles, int cols, int rows, Vec2 origin, float cellSize,
                           auto&& titleFor) {
    const float r = 6.f;
    const float half = cellSize * 0.5f;
    const float l = origin.x + half;
    const float rr = origin.x + float(cols - 1) * cellSize + half;
    const float t = origin.y + half;
    const float b = origin.y + float(rows - 1) * cellSize + half;
    const float rd2 = rectDist2(l, rr, t, b);
    if (rd2 > r * r || rd2 >= bestD2) return;
    const float invCell = 1.f / cellSize;
    const int col0 = std::max(0, int(std::floor((pos.x - r - origin.x) * invCell - 0.5f)));
    const int col1 = std::min(cols - 1, int(std::ceil((pos.x + r - origin.x) * invCell - 0.5f)));
    const int row0 = std::max(0, int(std::floor((pos.y - r - origin.y) * invCell - 0.5f)));
    const int row1 = std::min(rows - 1, int(std::ceil((pos.y + r - origin.y) * invCell - 0.5f)));
    for (int row = row0; row <= row1; ++row) {
      for (int col = col0; col <= col1; ++col) {
        const int i = row * cols + col;
        const Vec2 pp{origin.x + float(col) * cellSize + half,
                      origin.y + float(row) * cellSize + half};
        const float dx = pos.x - pp.x;
        const float dy = pos.y - pp.y;
        const float d2 = dx * dx + dy * dy;
        if (d2 > r * r || d2 >= bestD2) continue;
        const auto& tt = tiles[i];
        bestD2 = d2;
        best = {InteractKind::Farm, pp, r, FarmVerb(tt), titleFor(tt), i};
      }
    }
  };

  if (scene == Scene::Home) {
    if (!skipOverworldNpcs) {
      const int m = SafeMinuteInt(clock.minute);
      if (HasFlag(flags, Flag::Married) && spouseId != NpcId::COUNT && (m >= 18 * 60 || m < 9 * 60)) {
        if (const Npc* sp = FindNpc(*this, spouseId)) {
          const Vec2 p = sp->pos;
          if (p.x >= 0.f && p.x <= kRoomW && p.y >= 0.f && p.y <= kRoomH)
            tryHit(InteractKind::Npc, p, 14.f, "交谈", NpcName(sp->id),
                   static_cast<int>(sp - npcs.data()));
        }
      }
    }
    tryHit(InteractKind::Bed, InteriorBed().pos, 12.f, "睡觉", "床", 0);
    tryHit(InteractKind::Stove, InteriorStove().pos, 12.f, "烹饪", "灶台", 0);
    tryHit(InteractKind::Journal, InteriorJournal().pos, 12.f,
           HasPendingMeteorShard() ? "领取" : "翻开",
           HasPendingMeteorShard() ? "棱镜碎片" : "外婆的手账", 0);
    tryHit(InteractKind::Journal, {108.f, 40.f}, 10.f, "看", "电视机", 1);
    tryHit(InteractKind::Craft, InteriorCraft().pos, 12.f, "做", "工作台", 0);
    tryHit(InteractKind::Chest, InteriorChest().pos, 12.f, "开", "木箱", 0);
    tryHit(InteractKind::Pet, InteriorPet().pos, 10.f, "摸摸", "猫", 0);
    if (HasFlag(flags, Flag::HasChild) || houseLevel >= 2)
      tryHit(InteractKind::Child, InteriorChild().pos, 10.f, "看看",
             HasFlag(flags, Flag::HasChild) ? "孩子" : "侧房", 0);
    if (houseLevel >= 3 || HasFlag(flags, Flag::House3))
      tryHit(InteractKind::DoorCellar, InteriorCellarDoor().pos, 12.f, "下去", "酱窖", 0);
    {
      const Place d = InteriorDoor();
      tryHit(InteractKind::DoorOut, d.pos, d.radius, "出门", "门", 0);
    }
    return best;
  }
  if (scene == Scene::Shop) {
    if (!skipOverworldNpcs) {
      for (int i = 0; i < (int)npcs.size(); ++i) {
        if (!npcs[i].visitingShop) continue;
        const Vec2 p = npcs[i].pos;
        if (p.x < 0.f || p.x > kRoomW || p.y < 0.f || p.y > kRoomH) continue;
        tryHit(InteractKind::Npc, p, 14.f, "交谈", NpcName(npcs[i].id), i);
      }
    }
    {
      const Place c = InteriorCounter();
      tryHit(InteractKind::ShopCounter, c.pos, c.radius, shopOpenToday ? "摆摊" : "开门", "柜台", 0);
    }
    {
      const Place d = InteriorDoor();
      tryHit(InteractKind::DoorOut, d.pos, d.radius, "出门", "门", 0);
    }
    return best;
  }
  if (IsMineScene(scene)) {
    for (int i = 0; i < (int)mineRocks.size(); ++i) {
      if (mineRocks[i].broken) continue;
      tryHit(InteractKind::MineRock, mineRocks[i].pos, 10.f, "敲", "矿石", i);
    }
    const float mobR = 12.f * WeaponRangeMul(weaponEq);
    const float mobR2 = mobR * mobR;
    for (int i = 0; i < (int)mineMobs.size(); ++i) {
      if (mineMobs[i].dead || mineMobs[i].fled) continue;
      const Vec2 p = mineMobs[i].pos;
      const float dx = pos.x - p.x;
      const float dy = pos.y - p.y;
      const float d2 = dx * dx + dy * dy;
      if (d2 > mobR2 || d2 >= bestD2) continue;
      bestD2 = d2;
      best = {InteractKind::MineMob, p, mobR, "打", MobName(mineMobs[i].kind), i};
    }
    tryHit(InteractKind::MineLadder, InteriorLadder().pos, MineLightRadius(), "下去",
           mineFloor >= kMineTownFloors ? "深穴" : "往下", 0);
    if (scene == Scene::Mine && mineKind != MineKind::Skull) {
      const Place p = PlayPlace(InteractKind::Elevator);
      tryHit(InteractKind::Elevator, p.pos, p.radius, "乘", "电梯", 0);
    }
    if (scene == Scene::Volcano) {
      const Place forge = PlayPlace(InteractKind::Forge);
      tryHit(InteractKind::Forge, forge.pos, forge.radius, "打", "熔炉", 0);
      const Place lava = PlayPlace(InteractKind::LavaKettleUse);
      tryHit(InteractKind::LavaKettleUse, lava.pos, lava.radius, "浇", "熔岩河", 0);
    }
    {
      const Place d = InteriorDoor();
      tryHit(InteractKind::DoorOut, d.pos, d.radius, "出去", "洞口", 0);
    }
    return best;
  }
  if (scene == Scene::Coop || scene == Scene::Barn) {
    VisitAnimalPresences(*this, [&](const AnimalPresence& presence) {
      if (presence.scene != scene) return true;
      const float dx = pos.x - presence.pos.x, dy = pos.y - presence.pos.y;
      const float d2 = dx * dx + dy * dy;
      if (d2 > presence.radius * presence.radius || d2 >= bestD2) return true;
      const auto& list = presence.ref.area == 0 ? coopAnimals : barnAnimals;
      const auto& animal = list[size_t(presence.ref.index)];
      bestD2 = d2;
      best = {InteractKind::Animal, presence.pos, presence.radius,
              animal.CareVerb(presence.scene == Scene::Overworld),
              AnimalName(animal.kind), presence.ref.index, presence.ref.area};
      return true;
    });
    if (scene == Scene::Coop) {
      for (const auto kind : {InteractKind::Incubator, InteractKind::AutoFeeder}) {
        const Place p = PlayPlace(kind);
        const char* action = kind == InteractKind::Incubator ? (IncubatingEgg() ? "查看" : "放蛋") : "互动";
        tryHit(kind, p.pos, p.radius, action, p.name, 0);
      }
    }
    {
      const Place d = InteriorDoor();
      tryHit(InteractKind::DoorOut, d.pos, d.radius, "出门", "门", 0);
    }
    return best;
  }
  if (scene == Scene::Smith) {
    tryHit(InteractKind::SmithAnvil, InteriorAnvil().pos, 14.f, "打", "铁砧", 0);
    const Place d = InteriorDoor();
    tryHit(InteractKind::DoorOut, d.pos, d.radius, "出门", "门", 0);
    return best;
  }
  if (scene == Scene::Carpenter) {
    tryHit(InteractKind::CarpenterDesk, InteriorDesk().pos, 14.f, "谈", "木工桌", 0);
    {
      const Place p = InteriorWoodPile();
      tryHit(InteractKind::CarpenterDesk, p.pos, p.radius, "买", p.name, 1);
    }
    const Place d = InteriorDoor();
    tryHit(InteractKind::DoorOut, d.pos, d.radius, "出门", "门", 0);
    return best;
  }
  if (scene == Scene::Saloon) {
    tryHit(InteractKind::SaloonBar, InteriorBar().pos, 14.f, "坐", "酒柜", 0);
    const Place d = InteriorDoor();
    tryHit(InteractKind::DoorOut, d.pos, d.radius, "出门", "门", 0);
    return best;
  }
  if (scene == Scene::Hall) {
    tryHit(InteractKind::BundleBoard, InteriorBundle().pos, 16.f, "交", "公所木牌", 0);
    const Place d = InteriorDoor();
    tryHit(InteractKind::DoorOut, d.pos, d.radius, "出门", "门", 0);
    return best;
  }
  if (scene == Scene::Museum) {
    static thread_local char artCase[40];
    static thread_local char minCase[40];
    const Vec2 artPos = InteriorMuseum().pos;
    const float adx = pos.x - artPos.x, ady = pos.y - artPos.y;
    const float ad2 = adx * adx + ady * ady;
    if (ad2 <= 16.f * 16.f && ad2 < bestD2) {
      std::snprintf(artCase, sizeof(artCase), "文物柜 %d/%d", MuseumArtifactCount(), kArtifactN);
      bestD2 = ad2;
      best = {InteractKind::MuseumCase, artPos, 16.f, "捐", artCase, 0};
    }
    const Vec2 minPos = InteriorMuseumMineral().pos;
    const float mdx = pos.x - minPos.x, mdy = pos.y - minPos.y;
    const float md2 = mdx * mdx + mdy * mdy;
    if (md2 <= 16.f * 16.f && md2 < bestD2) {
      std::snprintf(minCase, sizeof(minCase), "矿物柜 %d/%d", MuseumMineralCount(), kMineralN);
      bestD2 = md2;
      best = {InteractKind::MuseumCase, minPos, 16.f, "捐", minCase, 1};
    }
    const Place d = InteriorDoor();
    tryHit(InteractKind::DoorOut, d.pos, d.radius, "出门", "门", 0);
    return best;
  }
  if (scene == Scene::Greenhouse) {
    queryFarmGrid(ghFarm.data(), kGhCols, kGhRows, {float(kGhOriginX), float(kGhOriginY)},
                  float(kTile), [](const FarmTile&) { return "暖棚畦"; });
    const Place d = InteriorDoor();
    tryHit(InteractKind::DoorOut, d.pos, d.radius, "出门", "门", 0);
    return best;
  }
  if (scene == Scene::Hutch) {
    tryHit(InteractKind::HutchPen, InteriorHutchPen().pos, 14.f, "看", "潮池", 0);
    const Place d = InteriorDoor();
    tryHit(InteractKind::DoorOut, d.pos, d.radius, "出门", "门", 0);
    return best;
  }
  if (scene == Scene::Cellar) {
    for (int i = 0; i < (int)casks.size(); ++i)
      tryHit(InteractKind::Cask, InteriorCask(i).pos, 12.f, "封", "酒坛", i);
    const Place d = InteriorDoor();
    tryHit(InteractKind::DoorOut, d.pos, d.radius, "上去", "梯子", 0);
    return best;
  }

  if (scene == Scene::Wizard || scene == Scene::Movie || scene == Scene::Joja ||
      scene == Scene::Island || scene == Scene::Sewer || scene == Scene::Desert ||
      scene == Scene::Quarry) {
    InteractKind extra = InteractKind::None;
    if (scene == Scene::Wizard) extra = InteractKind::DarkShrine;
    else if (scene == Scene::Movie) extra = InteractKind::MovieSeat;
    else if (scene == Scene::Joja) extra = InteractKind::JojaCounter;
    else if (scene == Scene::Island) extra = InteractKind::WalnutBush;
    else if (scene == Scene::Sewer) extra = InteractKind::SewerStatue;
    else if (scene == Scene::Desert) extra = InteractKind::QiBoard;
    else extra = InteractKind::QuarryRock;
    auto consider = [&](InteractKind kind) {
      const Place p = PlayPlace(kind);
      if (p.radius <= 0.f) return;
      tryHit(kind, p.pos, std::max(10.f, p.radius), "互动", p.name, 0);
    };
    consider(extra);
    if (scene == Scene::Island) {
      consider(InteractKind::VolcanoDoor);
      consider(InteractKind::QiBoard);
      static_assert(kIslandFarmN == 12, "island farm must be 4x3");
      queryFarmGrid(islandFarm.data(), 4, 3, {16.f, 62.f}, float(kTile),
                    [](const FarmTile&) { return "岛上的畦"; });
    }
    if (scene == Scene::Desert) consider(InteractKind::SkullDoor);
    // Off-map town schedules intentionally hide the late-game cast.  Their
    // scene-specific positions are real interactables once the player arrives.
    if (!skipOverworldNpcs) {
      for (int i = 0; i < (int)npcs.size(); ++i) {
        const Vec2 pp = SpecialNpcPosition(scene, npcs[i].id);
        if (pp.x < 0.f) continue;
        tryHit(InteractKind::Npc, pp, 14.f, "交谈", NpcName(npcs[i].id), i);
      }
    }
    {
      const Place d = InteriorDoor();
      tryHit(InteractKind::DoorOut, d.pos, d.radius, "出门", "门", 0);
    }
    return best;
  }

  if (!skipOverworldNpcs) {
    const Season season = GetSeason(clock.day);
    const bool married = HasFlag(flags, Flag::Married);
    for (int i = 0; i < (int)npcs.size(); ++i) {
      const Vec2 p = npcs[i].pos;
      if (p.x < 0.f) continue;
      if (!NpcInTown(npcs[i].id, season) && !(married && npcs[i].id == spouseId)) continue;
      tryHit(InteractKind::Npc, p, 14.f, "交谈", NpcName(npcs[i].id), i);
    }
  }
  {
    const Place p = PlayPlace(InteractKind::SewerStatue);
    if (p.radius > 0.f) tryHit(InteractKind::SewerStatue, p.pos, p.radius, "进去", p.name, 0);
  }
  for (int i = 0; i < (int)plots.size(); ++i) {
    const auto& p = plots[i];
    const bool deep = (p.kind == PlotKind::CrabCage || p.kind == PlotKind::Longline);
    if (deep) {
      if ((!hasBoat && !inBoat) || forecast.weather == Weather::Typhoon) continue;
      if (!tide.flatsWalkable && !inBoat) continue;
    } else if (!tide.flatsWalkable) {
      continue;
    }
    const Vec2 pp = p.pos;
    const float r = 12.f;
    const float dx = pos.x - pp.x;
    const float dy = pos.y - pp.y;
    const float d2 = dx * dx + dy * dy;
    if (d2 > r * r || d2 >= bestD2) continue;
    const char* verb;
    const char* title;
    if (!p.occupied) {
      verb = "放下";
      title = (p.kind == PlotKind::ClamBed)      ? "空蛤蜊床"
              : (p.kind == PlotKind::OysterRack)  ? "空牡蛎架"
              : (p.kind == PlotKind::SeaweedRope) ? "空海藻绳"
              : (p.kind == PlotKind::CrabCage)    ? "空蟹笼"
                                                  : "延绳";
    } else if (p.ruined) {
      verb = "清理";
      title = "坏掉的架子";
    } else if (p.kind == PlotKind::OysterRack && p.dirtyDays >= 6 && p.growth < 1.f) {
      verb = "刷附着物";
      title = "牡蛎架";
    } else if (p.growth >= 0.98f) {
      verb = "收获";
      title = "成熟了";
    } else {
      verb = "看看";
      title = "还在长";
    }
    bestD2 = d2;
    best = {InteractKind::Plot, pp, r, verb, title, i};
  }
  if (tide.flatsWalkable) {
    for (int i = 0; i < (int)rocks.size(); ++i) {
      const Rock& r = rocks[i];
      tryHit(InteractKind::Rock, r.pos, 10.f,
             r.flipped ? "放回去" : r.looted ? "已找过" : "翻开", "礁石", i);
    }
    for (int i = 0; i < (int)bubbles.size(); ++i) {
      if (bubbles[i].dug) continue;
      tryHit(InteractKind::Bubble, bubbles[i].pos, 8.f, "挖", "气泡", i);
    }
    if (HasFlag(flags, Flag::PoToldShellBed)) {
      const Place s = ShellBed(layoutId);
      tryHit(InteractKind::ShellBed, s.pos, s.radius, "挖", "贝壳床", 0);
    }
  }
  if (!drift.empty()) {
    const float wlY = WaterlineY();
    const float r = PickupRadius();
    const float r2 = r * r;
    for (int i = 0; i < (int)drift.size(); ++i) {
      if (drift[i].taken) continue;
      const Vec2 pp = drift[i].pos;
      const float dx = pos.x - pp.x;
      const float dy = pos.y - pp.y;
      const float d2 = dx * dx + dy * dy;
      if (d2 > r2 || d2 >= bestD2) continue;
      if (pp.y < (layoutId == LayoutId::Legacy ? wlY : GeometryWaterline(layoutId, wlY, pp.x, seed))) continue;
      bestD2 = d2;
      best = {InteractKind::Drift, pp, r, "拾起", ItemName(drift[i].item), i};
    }
  }
  {
    auto tryPlace = [&](InteractKind kind, const Place& p, const char* verb, const char* title) {
      tryHit(kind, p.pos, p.radius, verb, title, 0);
    };
    tryPlace(InteractKind::SitDike, DikeSit(layoutId), "坐下看海", "堤坝");
    tryPlace(InteractKind::DoorHome, HomeRect(layoutId), "进屋", "外婆的小屋");
    tryPlace(InteractKind::DoorShop, ShopRect(layoutId), "进屋", "渔具铺");
    tryPlace(InteractKind::DoorMine, MineEntrance(layoutId), "进去", "潮窟");
    tryPlace(InteractKind::DoorCoop, CoopRect(layoutId), "进去", "鸡舍");
    tryPlace(InteractKind::DoorBarn, BarnRect(layoutId), "进去", "牲口棚");
    tryPlace(InteractKind::DoorSmith, SmithRect(layoutId), "进屋", "铁匠铺");
    tryPlace(InteractKind::DoorCarpenter, CarpenterRect(layoutId), "进屋", "木工棚");
    tryPlace(InteractKind::DoorSaloon, SaloonRect(layoutId), "进屋", "阿珍的餐厅");
    tryPlace(InteractKind::DoorHall, HallRect(layoutId), "进屋", "公所");
    tryPlace(InteractKind::DoorMuseum, MuseumRect(layoutId), "进屋", "标本屋");
    if (HasFlag(flags, Flag::HasGreenhouse))
      tryPlace(InteractKind::DoorGreenhouse, GreenhouseRect(layoutId), "进去", "暖棚");
    if (HasFlag(flags, Flag::HasHutch))
      tryPlace(InteractKind::DoorHutch, HutchRect(layoutId), "进去", "潮沫棚");
    tryHit(InteractKind::StrangePlant, StrangePlantSpot(layoutId).pos, 10.f,
           (strangePlantGrown || HasFlag(flags, Flag::PlantedStrangeSeed)) ? "看看" : "种下",
           "花畦", 0);
    tryHit(InteractKind::QuestBoard, QuestBoardPlace(layoutId).pos, 14.f, "看看", "告示板", 0);
    tryHit(InteractKind::ShippingBin, ShippingBinPlace(layoutId).pos, 12.f, "存入", "出货箱", 0);
    tryPlace(InteractKind::FishPond, FishPondPlace(layoutId), "看", "鱼塘");
    if (IsFestivalDay(clock.day)) {
      const Place stall = FestivalStallPlace(layoutId);
      const char* verb = SafeMinuteInt(clock.minute) < 16 * 60 ? "筹备中" :
                         festLootDay == AbsDay() ? "已领过" : "领节礼";
      tryHit(InteractKind::FestivalStall, stall.pos, stall.radius, verb, FestivalName(clock.day), 0);
    }
    if (IsTravelCartDay(clock.day))
      tryPlace(InteractKind::TravelCart, TravelCartPlace(layoutId), "看看", "货郎担");
    if (HasFlag(flags, Flag::HasHorse))
      tryPlace(InteractKind::Horse, HorsePlace(layoutId), "摸摸", "骡");
    if (HasFlag(flags, Flag::HasScarecrow) || scarecrowOnFarm)
      tryHit(InteractKind::Scarecrow, ScarecrowPlace(layoutId).pos, 10.f, "看看", "草人", 0);
    for (int i = 0; i < (int)fruitTrees.size(); ++i)
      tryHit(InteractKind::FruitTree, fruitTrees[i].pos, 10.f, "收", "果树", i);
    for (int i = 0; i < (int)chests.size(); ++i) {
      if (chests[i].scene != Scene::Overworld) continue;
      tryHit(InteractKind::Chest, chests[i].pos, 10.f, "开", "木箱", i);
    }
    if (HotbarItem() == ItemId::ChestKit)
      tryHit(InteractKind::Chest, player, 12.f, "放下", "木箱", -1);
  }
  {
    const auto& g = Geometry(layoutId);
    queryFarmGrid(farm.data(), kFarmCols, kFarmRows, g.farmOrigin, g.cellSize,
                  [](const FarmTile& tt) {
                    if (!tt.tilled) return "荒地";
                    if (tt.crop == CropId::None) return "畦";
                    return CropName(tt.crop);
                  });
  }
  if (hasBoat) {
    if (inBoat) {
      tryHit(InteractKind::Boat, Geometry(layoutId).dockWater, 14.f, "下船", "小船", 0);
      if (best.kind == InteractKind::None)
        tryHit(InteractKind::Boat, player, 14.f, "下船", "小船", 0);
    } else {
      const Place dock = BoatDock(layoutId);
      tryHit(InteractKind::Boat, dock.pos, dock.radius, "上船", "小船", 0);
    }
  }
  if (tide.flatsWalkable && !inBoat && best.kind == InteractKind::None &&
      pos.y >= kFlatsTop && pos.y < kBeachTop && !OnRaisedWalk(layoutId, pos)) {
    if (0.f < bestD2) {
      bestD2 = 0.f;
      best = {InteractKind::Sand, pos, 8.f, "挖", "沙地", 0};
    }
  }
  if (birdDaysLeft > 0) {
    if (const auto* bird = FindLandmark(layoutId, "bird"))
      tryHit(InteractKind::Bird, bird->pos, 12.f, "看看", "养着的海鸟", 0);
  }
  auto interactionOfMachine = [](MachineKind kind) {
    switch (kind) {
      case MachineKind::Keg: return InteractKind::Keg;
      case MachineKind::Jar: return InteractKind::Jar;
      case MachineKind::Hive: return InteractKind::Hive;
      case MachineKind::Tapper: return InteractKind::Tapper;
      case MachineKind::MushroomBox: return InteractKind::MushroomBox;
      case MachineKind::Recycle: return InteractKind::RecycleBin;
      case MachineKind::Incubator: return InteractKind::Incubator;
    }
    return InteractKind::None;
  };
  for (int i = 0; i < (int)machines.size(); ++i) {
    const InteractKind kind = interactionOfMachine(machines[i].kind);
    if (kind == InteractKind::None || kind == InteractKind::Incubator) continue;
    const Vec2 pp = machines[i].pos;
    const float r = 10.f;
    const float dx = pos.x - pp.x, dy = pos.y - pp.y, d2 = dx * dx + dy * dy;
    if (d2 > r * r || d2 >= bestD2) continue;
    const char* title = machines[i].output == ItemId::None ? PlayPlace(kind).name
                                                           : ItemName(machines[i].output);
    bestD2 = d2;
    best = {kind, pp, r, "互动", title, i};
  }
  {
    struct OverworldPlayEntry {
      InteractKind kind;
      Vec2 pos;
      float radius;
      float radius2;
      const char* name;
      ItemId kit;
    };
    auto overworldPlayEntries = [](LayoutId id) -> const std::vector<OverworldPlayEntry>& {
      auto build = [](LayoutId layout) {
        World tmp;
        tmp.layoutId = layout;
        tmp.scene = Scene::Overworld;
        std::vector<OverworldPlayEntry> out;
        out.reserve(16);
        for (int k = (int)InteractKind::Hive; k < (int)InteractKind::COUNT; ++k) {
          const auto kind = static_cast<InteractKind>(k);
          if (kind == InteractKind::SewerStatue) continue;
          const Place p = tmp.PlayPlace(kind);
          if (p.radius <= 0.f) continue;
          ItemId kit = ItemId::None;
          switch (kind) {
            case InteractKind::Hive: kit = ItemId::HiveKit; break;
            case InteractKind::Tapper: kit = ItemId::TapperKit; break;
            case InteractKind::Keg: kit = ItemId::KegKit; break;
            case InteractKind::Jar: kit = ItemId::JarKit; break;
            case InteractKind::MushroomBox: kit = ItemId::MushroomBoxKit; break;
            case InteractKind::RecycleBin: kit = ItemId::RecycleKit; break;
            default: break;
          }
          out.push_back({kind, p.pos, p.radius, p.radius * p.radius, p.name, kit});
        }
        return out;
      };
      if (id == LayoutId::Legacy) {
        static const std::vector<OverworldPlayEntry> kLegacy = build(LayoutId::Legacy);
        return kLegacy;
      }
      static const std::vector<OverworldPlayEntry> kCoastal = build(LayoutId::Coastal);
      return kCoastal;
    };
    for (const auto& entry : overworldPlayEntries(layoutId)) {
      const float dx = pos.x - entry.pos.x, dy = pos.y - entry.pos.y, d2 = dx * dx + dy * dy;
      if (d2 <= entry.radius2 && d2 < bestD2) {
        const bool machineMarker = entry.kit != ItemId::None;
        const bool haveKit = machineMarker && CountItem(entry.kit) > 0;
        bestD2 = d2;
        best = {entry.kind, entry.pos, entry.radius,
                machineMarker ? (haveKit ? "放置" : "看图") : "互动",
                entry.name, machineMarker ? -1 : 0};
      }
    }
  }
  // Keep terrain, machines and the held chest kit authoritative. A
  // passing villager competes on distance, keeping a tie for conversation.
  if (scene == Scene::Overworld &&
      (best.kind == InteractKind::None || best.kind == InteractKind::Npc) &&
      pos.y >= 236.f && pos.y <= kWorldH &&
      (layoutId == LayoutId::Coastal ? (pos.x >= 4.f && pos.x <= 252.f) : (pos.x >= 116.f && pos.x <= 620.f))) {
    VisitAnimalPresences(*this, [&](const AnimalPresence& presence) {
      if (presence.scene != scene) return true;
      const float dx = pos.x - presence.pos.x, dy = pos.y - presence.pos.y, d2 = dx * dx + dy * dy;
      if (d2 > presence.radius * presence.radius || d2 >= bestD2) return true;
      const auto& herd = presence.ref.area == 0 ? coopAnimals : barnAnimals;
      const auto& animal = herd[size_t(presence.ref.index)];
      bestD2 = d2;
      best = {InteractKind::Animal, presence.pos, presence.radius,
              animal.CareVerb(presence.scene == Scene::Overworld), AnimalName(animal.kind),
              presence.ref.index, presence.ref.area};
      return true;
    });
  }
  return best;
}

std::vector<Line> World::Talk(NpcId id, bool gift) {
  DeferInvalidDedicated12();
  const Npc* found = FindNpc(*this, id);
  const int rel = found ? found->relation : 0;
  auto L = TalkLines(id, clock, forecast, rel, flags, gift, ItemId::None);
  if (!pendingHeart.empty() && pendingHeartNpc == id) {
    // Line is a non-owning view. Keep a thread-local copy alive for the
    // returned dialog while consuming the one-shot pending event.
    static thread_local std::string displayedHeart;
    displayedHeart = pendingHeart;
    L.insert(L.begin(), Line{NpcName(id), displayedHeart.c_str()});
    // Constructing the first returned line is the delivery boundary. Nothing
    // before this successful insertion, including Load/queueing, marks it read.
    if (pendingHeartKind == HeartPendingKind::Dedicated) {
      const int index = DedicatedHeartIndex(id);
      if (index >= 0 && pendingHeartThreshold >= 2 && pendingHeartThreshold <= 12)
        dedicatedHeartDelivered[index] |= uint8_t(1u << (pendingHeartThreshold / 2 - 1));
    }
    ClearPendingHeart();
  }
  return L;
}

bool World::TryGift(NpcId id, std::vector<Line>* lines) {
  Npc* np = FindNpc(*this, id);
  if (!np) return false;
  const int week = AbsDay() / 7;
  if (np->giftWeek != week) {
    np->giftWeek = week;
    np->giftsThisWeek = 0;
  }
  if (np->giftsThisWeek >= kGiftsPerWeek) {
    if (lines) *lines = {{NpcName(id), "这周的礼物够了。"}};
    return false;
  }
  const ItemId pref = PreferredGift(id);
  const ItemId hand = HotbarItem();
  int got = 0;
  if (hand != ItemId::None && (IsGift(hand) || hand == pref) &&
      !IsProtectedUniqueItem(hand) && hand != ItemId::TideFlower && hand != ItemId::WeaponPole &&
      TakeSelectedItem(hand, 1)) {
    got = static_cast<int>(hand);
  } else {
    got = TakeAnyGift(pref);
  }
  if (!got) return false;
  const ItemId gift = static_cast<ItemId>(got);
  np->giftsThisWeek++;
  int boost = GiftRelationBoost(id, gift);
  if (clock.day == NpcBirthdayDay(id)) boost *= 2;
  const int cap = CanMarry(id) ? kRelationCap : (kFriendHeartMax * kRelationPerHeart);
  np->relation = ClampInt(np->relation + boost, 0, cap);
  if (lines) *lines = TalkLines(id, clock, forecast, np->relation, flags, true, gift);

  if (id == NpcId::Chen && gift == ItemId::RiceWine) {
    SetFlag(flags, Flag::GiftedChenWine);
    SetFlag(flags, Flag::ChenToldTide);
  }
  if (id == NpcId::Lin && gift == ItemId::RareSpecimen) SetFlag(flags, Flag::LinTaughtRare);
  if (id == NpcId::Po && (gift == ItemId::BoiledClam || gift == ItemId::BoiledFlowerClam || gift == ItemId::GrandmaClam))
    SetFlag(flags, Flag::PoToldShellBed);
  if (id == NpcId::Qiang && gift == ItemId::Driftwood && np->relation >= 28 &&
      !HasFlag(flags, Flag::QiangWillBuild) && !HasFlag(flags, Flag::BoatReady) && !hasBoat) {
    SetFlag(flags, Flag::QiangWillBuild);
    qiangBuildDay = AbsDay();
  }
  MaybeHeartEvent(*np);
  UnlockJournalFromFlags();
  CheckSeasonAchievements();
  return true;
}

namespace {
// Tea and flowers plus at most one festival specialty. The preview must
// account for quality, dated seafood and two flowers sharing one stack.
struct FestivalParcel {
  struct Gift { ItemId id; int count; };
  std::array<Gift, 3> goods{};
  int size = 0;
  int gold = 2;
};

FestivalParcel ParcelForDay(int day) {
  FestivalParcel parcel;
  const int date = WrapYearDay0(day) + 1;
  parcel.gold = date == 72 ? 52 : 2;
  parcel.goods[0] = {ItemId::Tea, 1};
  parcel.goods[1] = {ItemId::TideFlower, date == 24 ? 2 : 1};
  parcel.size = 2;
  ItemId special = ItemId::None;
  switch (date) {
    case 13: special = ItemId::HatStraw; break;
    case 39: special = ItemId::BoiledClam; break;
    case 56: special = ItemId::TideFoam; break;
    case 71: special = ItemId::Keepsake; break;
    case 83: special = CropHarvestOf(CropId::Pumpkin); break;
    case 92: special = ItemId::Fish; break;
    case 99: special = ItemId::BaitDeluxe; break;
    case 100: special = ItemId::LavaKettle; break;
    case 101: special = ItemId::SeedAncient; break;
    case 109: special = ItemId::FriedEgg; break;
  }
  if (special != ItemId::None) parcel.goods[parcel.size++] = {special, 1};
  return parcel;
}
} // namespace

int World::MissingFestivalSlots() const {
  if (!IsFestivalToday() || festLootDay == AbsDay()) return 0;
  const auto parcel = ParcelForDay(clock.day);
  int needed = parcel.size;
  for (const auto& slot : inv)
    if (slot.id == ItemId::None || slot.count <= 0) --needed;
  for (int i = 0; i < parcel.size; ++i) {
    for (const auto& slot : inv) {
      if (slot.count > 0 && StacksWith(slot, parcel.goods[i].id, AbsDay(), 0)) {
        --needed;
        break;
      }
    }
  }
  return std::max(0, needed);
}

FestivalClaimCode World::TryClaimFestival(Vec2 actor, std::string* message) {
  const Place stall = FestivalStallPlace(layoutId);
  const bool realActor = Dist(actor, player) < 0.001f || (coopOn && Dist(actor, coopPos) < 0.001f);
  if (!realActor || scene != Scene::Overworld || !IsFestivalDay(clock.day) ||
      Dist(actor, stall.pos) > stall.radius) {
    if (message) *message = "现在不能在这里领取节庆礼物。";
    return FestivalClaimCode::InvalidContext;
  }
  const char* n = FestivalName(clock.day);
  if (SafeMinuteInt(clock.minute) < 16 * 60) {
    if (message) *message = std::string(n) + "还在摆摊。16:00 再来，给你留了一份。";
    return FestivalClaimCode::InvalidContext;
  }
  const int sd = SeasonDayOf(clock.day);
  const int season = ((clock.day - 1) / kDaysPerSeason) % 4;
  if (festLootDay == AbsDay()) {
    if (message) {
      if (layoutId == LayoutId::Coastal && season == 1 && sd == 28)
        *message = "天黑后往堤上坐坐。水母会跟着潮水过来。";
      else if (layoutId == LayoutId::Coastal && IsLanternFestival(clock.day))
        *message = "沿河边往堤上走，去看看哪盏灯先漂到海里。";
      else *message = std::string(n) + "的节礼已经收下。";
    }
    return FestivalClaimCode::AlreadyClaimed;
  }
  const auto parcel = ParcelForDay(clock.day);
  const int payout = parcel.gold;
  if (money > std::numeric_limits<int>::max() - payout) {
    if (message) *message = "零钱放不下了，先用掉一些再来。";
    return FestivalClaimCode::BalanceFull;
  }
  const auto inventoryBefore = inv;
  std::string gifts;
  for (int i = 0; i < parcel.size; ++i) {
    const auto& gift = parcel.goods[i];
    if (AddItem(gift.id, gift.count, AbsDay()) != gift.count) {
      inv = inventoryBefore;
      if (message) {
        const int missing = MissingFestivalSlots();
        *message = missing > 0 ? "竹筐还要腾 " + std::to_string(missing) + " 格。按 M 找出货箱，今晚再来。"
                               : std::string(ItemName(gift.id)) + "已经堆满了，先用掉一些再来。";
      }
      return FestivalClaimCode::InventoryFull;
    }
    if (message) {
      if (!gifts.empty()) gifts += "、";
      gifts += ItemName(gift.id);
      if (gift.count > 1) gifts += " ×" + std::to_string(gift.count);
    }
  }
  festLootDay = AbsDay();
  SetFlag(flags, Flag::FestivalSeen);
  CreditMoney(money, payout);
  UnlockAchievement(FestivalAchievementFor(clock.day), n);
  CheckSeasonAchievements();
  if (message) {
    if (season == 3 && sd == 15) *message = "夜市人鱼摊。她把精饵放进你手里。";
    else if (season == 3 && sd == 16) *message = "夜市潜水摊。壶还带着深水的凉。";
    else if (season == 3 && sd == 17) *message = "夜市稀有商。一粒没见过的籽。";
    else *message = std::string(n) + " · 收到";
    *message += gifts + "和 " + std::to_string(payout) + " 金。";
  }
  return FestivalClaimCode::Claimed;
}

std::string World::ActAnimalAt(AnimalRef ref, Vec2 actor, std::string* dialogSpeaker) {
  (void)dialogSpeaker;
  AnimalPresence presence;
  if (!std::isfinite(actor.x) || !std::isfinite(actor.y) ||
      !AnimalPresenceAt(ref, &presence) || presence.scene != scene ||
      Dist(actor, presence.pos) > presence.radius) return "";
  auto& list = ref.area == 0 ? coopAnimals : barnAnimals;
  Animal& a = list[size_t(ref.index)];
  if (!a.CanCare()) return "孵化中，还需" + std::to_string(a.incubateDays) + "天。";
  if (a.CanCollect()) {
    const ItemId got = AnimalProduct(a.kind);
    const uint8_t q = Animal::QualityAt(a.mood);
    if (AddItem(got, 1, AbsDay(), q) < 1) return "背包满了，产物还留着。";
    a.produceReady = false;
    a.fed = true;
    if (!a.petted) a.mood = ClampInt(a.mood + 8, 0, 100);
    a.petted = true;
    if (a.kind == AnimalKind::Dinosaur) CheckSeasonAchievements();
    AddSkillXp(SkillId::Farming, 6);
    return std::string("收了：") + ItemName(got) + "。";
  }
  const bool grazing = presence.scene == Scene::Overworld;
  if (!a.NeedsCare(grazing)) return "今天已经照料过了。";
  if (a.fed || grazing) {
    std::string reply;
    TryPetAnimal(ref.area, ref.index, &reply);
    return reply;
  }
  a.fed = true;
  if (!a.petted) a.mood = ClampInt(a.mood + 10, 0, 100);
  a.petted = true;
  if (a.kind == AnimalKind::Dinosaur) CheckSeasonAchievements();
  return "喂过了。明天再来。";
}

std::string World::Act(const Interactable& it, std::string* dialogSpeaker, ActionCommitFact* commit) {
  if (commit) *commit = {};
  const auto origin = ActionContext(*this, it.kind, it.index, it.pos);
  auto record = [&](ActionCommitKind kind, ItemId item = ItemId::None, NpcId npc = NpcId::COUNT) {
    RecordAction(commit, origin, kind, mineFloor, item, npc);
  };
  auto tool = [&](float cost) -> std::string {
    std::string blocked;
    if (!TrySpendStamina(cost, &blocked)) return blocked;
    return {};
  };

  switch (it.kind) {
    case InteractKind::Npc: {
      if (it.index < 0 || it.index >= (int)npcs.size()) return "";
      Npc& n = npcs[it.index];
      const Vec2 npcPosition = n.pos;
      n.met = true;
      if (n.id == NpcId::Chen) SetFlag(flags, Flag::MetChen);
      if (n.id == NpcId::Zhen) SetFlag(flags, Flag::MetZhen);
      if (n.id == NpcId::Lin) SetFlag(flags, Flag::MetLin);
      if (n.id == NpcId::Qiang) SetFlag(flags, Flag::MetQiang);
      if (n.id == NpcId::Po) SetFlag(flags, Flag::MetPo);
      if (n.lastTalkDay != AbsDay()) {
        const int cap = CanMarry(n.id) ? kRelationCap : (kFriendHeartMax * kRelationPerHeart);
        n.relation = ClampInt(n.relation + 5, 0, cap);
        n.lastTalkDay = AbsDay();
      }
      NoteTalkQuest(n.id);
      MaybeHeartEvent(n);
      if (dialogSpeaker) *dialogSpeaker = NpcName(n.id);
      UnlockJournalFromFlags();
      CheckSeasonAchievements();
      record(ActionCommitKind::NpcTalked, ItemId::None, n.id);
      if (commit) commit->target = npcPosition;
      return "talk";
    }
    case InteractKind::Plot: {
      if (it.index < 0 || it.index >= (int)plots.size()) return "";
      Plot& p = plots[it.index];
      const bool deep = (p.kind == PlotKind::CrabCage || p.kind == PlotKind::Longline);
      if (deep) {
        if (!hasBoat && !inBoat) return "没有小船，深水去不了。";
        if (forecast.weather == Weather::Typhoon) return "台风天浪太急，深水桩过不去。";
        if (!tide.flatsWalkable && !inBoat) return "需要退潮或乘船靠近。";
      } else if (!tide.flatsWalkable) {
        return "需要退潮才能下滩。";
      }
      if (p.ruined) {
        const std::string e = tool(4);
        if (!e.empty()) return e;
        p = Plot{p.kind, p.pos, false};
        return "清干净了。还可以再用。";
      }
      if (!p.occupied) {
        if (p.kind == PlotKind::ClamBed) {
          if (CountItem(ItemId::SeedClam) < 1) return "需要蛤苗。赶海时能捡到。";
          const std::string e = tool(6);
          if (!e.empty()) return e;
          TakeItem(ItemId::SeedClam, 1);
          p.occupied = true;
          p.plantDay = AbsDay();
          p.growth = 0;
          p.dirtyDays = 0;
          p.crop = ItemId::Clam;
          return "埋下去。等三天，退潮来翻。";
        }
        if (p.kind == PlotKind::OysterRack) {
          if (CountItem(ItemId::OysterSpat) < 1) return "需要牡蛎苗。";
          const std::string e = tool(6);
          if (!e.empty()) return e;
          TakeItem(ItemId::OysterSpat, 1);
          p.occupied = true;
          p.plantDay = AbsDay();
          p.lastTendDay = AbsDay();
          p.growth = 0;
          p.dirtyDays = 0;
          p.crop = ItemId::Oyster;
          return "挂上了。每周记得刷一次。";
        }
        if (p.kind == PlotKind::SeaweedRope) {
          if (CountItem(ItemId::Seaweed) < 1) return "先去捡一点海藻作种。";
          const std::string e = tool(6);
          if (!e.empty()) return e;
          TakeItem(ItemId::Seaweed, 1);
          p.occupied = true;
          p.plantDay = AbsDay();
          p.growth = 0;
          p.dirtyDays = 0;
          p.crop = ItemId::Seaweed;
          return "绳子沉下去了。看天吃饭。";
        }
        if (p.kind == PlotKind::CrabCage || p.kind == PlotKind::Longline) {
          const std::string e = tool(6);
          if (!e.empty()) return e;
          p.occupied = true;
          p.plantDay = AbsDay();
          p.lastTendDay = 0;
          p.dirtyDays = 0;
          if (p.kind == PlotKind::CrabCage && TakeItem(ItemId::CrabPot, 1)) p.lastTendDay = 1;
          p.growth = 0.5f;
          p.crop = p.kind == PlotKind::CrabCage ? ItemId::Crab : ItemId::Fish;
          return "放下了。下次退潮再看。";
        }
      }
      if (p.kind == PlotKind::OysterRack && p.dirtyDays >= 6 && p.growth < 1.f) {
        const std::string e = tool(6);
        if (!e.empty()) return e;
        p.dirtyDays = 0;
        p.lastTendDay = AbsDay();
        return "附着物刷掉了。牡蛎松了一口气。";
      }
      if (p.growth >= 0.98f) {
        Rng rng(Mix(seed ^ AbsDay() ^ it.index * 19));
        int n = 1 + rng.Int(0, 2);
        if (p.kind == PlotKind::ClamBed) n = 3 + rng.Int(0, 2);
        if (p.kind == PlotKind::SeaweedRope) n = 2 + rng.Int(0, 3);
        if ((p.kind == PlotKind::CrabCage || p.kind == PlotKind::Longline) &&
            p.lastTendDay == 0 && rng.Chance(0.35f) && !HasProf(SkillId::Fishing, false, 2)) {
          p.occupied = false;
          p.growth = 0;
          p.dirtyDays = 0;
          p.lastTendDay = 0;
          p.crop = ItemId::None;
          return "空的。深水桩就是这样。";
        }
        const bool bonusSeed = p.kind == PlotKind::ClamBed && rng.Chance(0.5f);
        const ItemId harvestedCrop = p.crop;
        if (!CanAddItem(harvestedCrop, n, AbsDay())) return "背包满了，收成还留在原处。";
        const std::string e = tool(8);
        if (!e.empty()) return e;
        AddItem(harvestedCrop, n, AbsDay());
        if (bonusSeed && AddItem(ItemId::SeedClam, 1, AbsDay()) < 1) {
          // Non-fatal: harvest still landed; avoid silent failure on main crop.
        }
        forageCount += n;
        if (p.kind == PlotKind::CrabCage || p.kind == PlotKind::Longline)
          AddSkillXp(SkillId::Fishing, 10);
        else
          AddSkillXp(SkillId::Farming, 8);
        SetFlag(flags, Flag::FirstForage);
        p.occupied = false;
        p.growth = 0;
        p.dirtyDays = 0;
        p.ruined = false;
        p.lastTendDay = 0;
        p.crop = ItemId::None;
        UnlockJournalFromFlags();
        CheckSeasonAchievements();
        return std::string("收上来了：") + ItemName(harvestedCrop) + "。";
      }
      char buf[96];
      std::snprintf(buf, sizeof(buf), "还在长。大约 %.0f%%。", double(p.growth * 100));
      return buf;
    }
    case InteractKind::Rock: {
      if (!tide.flatsWalkable) return "水还没退。";
      if (it.index < 0 || it.index >= (int)rocks.size()) return "石头不在了。";
      Rock& r = rocks[it.index];
      if (r.looted && !r.flipped) return "底下已经找过了。";
      const uint8_t q = HasProf(SkillId::Foraging, true, 2) ? RollQuality(true, false, 0) : 0;
      if (!r.flipped && !r.looted && r.hide != ItemId::None &&
          !CanAddItem(r.hide, 1, AbsDay(), q))
        return "背包满了，收成还留在原处。";
      if (!r.flipped) {
        const std::string e = tool(8);
        if (!e.empty()) return e;
        SetFlag(flags, Flag::FirstRock);
        r.flipped = true;
        r.replaced = false;
        if (!r.looted && r.hide != ItemId::None) {
          AddItem(r.hide, 1, AbsDay(), q);
          r.looted = true;
          forageCount++;
          SetFlag(flags, Flag::FirstForage);
          AddSkillXp(SkillId::Mining, 8);
          UnlockJournalFromFlags();
          return std::string("底下有：") + ItemName(r.hide) + "。记得把石头放回去。";
        }
        r.looted = true;
        return "底下空空的。把石头放回去吧。";
      }
      r.flipped = false;
      r.replaced = true;
      r.looted = true;
      ecology = std::min(1.f, ecology + 0.01f);
      record(ActionCommitKind::RockReplaced);
      if (commit) commit->target = r.pos;
      return "石头回家了。";
    }
    case InteractKind::Bubble: {
      if (it.index < 0 || it.index >= (int)bubbles.size()) return "已经挖过了。";
      Bubble& b = bubbles[it.index];
      if (b.dug) return "已经挖过了。";
      Rng rng(Mix(seed ^ AbsDay() ^ it.index * 3));
      const bool shell = Dist(b.pos, ShellBed(layoutId).pos) < 20;
      const ItemId got = RandomSand(rng, true, shell, GetSeason(clock.day));
      const bool seedBonus = got == ItemId::FlowerClam && rng.Chance(0.3f);
      const uint8_t q = HasProf(SkillId::Foraging, true, 2) ? RollQuality(true, false, 0) : 0;
      // Stage the complete reward before charging effort. A one-slot bag must
      // not accept the clam and silently lose its separate seed bonus.
      const auto before = inv;
      if (got != ItemId::None &&
          (AddItem(got, 1, AbsDay(), q) < 1 ||
           (seedBonus && AddItem(ItemId::SeedClam, 1, AbsDay()) < 1))) {
        inv = before;
        return "背包满了，收成还留在原处。";
      }
      const std::string e = tool(7);
      if (!e.empty()) {
        inv = before;
        return e;
      }
      b.dug = true;
      record(ActionCommitKind::BubbleDug, got);
      if (commit) commit->target = b.pos;
      if (got == ItemId::None) return "只有一口气。";
      forageCount++;
      SetFlag(flags, Flag::FirstForage);
      AddSkillXp(SkillId::Foraging, 5);
      UnlockJournalFromFlags();
      CheckSeasonAchievements();
      return std::string("挖到了") + ItemName(got) + "。";
    }
    case InteractKind::ShellBed: {
      if (shellDigsToday >= 4) return "留一点给明天。";
      Rng rng(Mix(seed ^ AbsDay() ^ 77));
      ItemId got = RandomSand(rng, true, true, GetSeason(clock.day));
      if (got == ItemId::None) got = ItemId::FlowerClam;
      const uint8_t q = HasProf(SkillId::Foraging, true, 2) ? RollQuality(true, false, 0) : 0;
      if (!CanAddItem(got, 1, AbsDay(), q)) return "背包满了，收成还留在原处。";
      const std::string e = tool(7);
      if (!e.empty()) return e;
      shellDigsToday++;
      AddItem(got, 1, AbsDay(), q);
      forageCount++;
      SetFlag(flags, Flag::FirstForage);
      AddSkillXp(SkillId::Foraging, 5);
      record(ActionCommitKind::ShellBedGathered, got);
      return std::string("贝壳床给了你") + ItemName(got) + "。少挖一点。";
    }
    case InteractKind::Sand: {
      if (!tide.flatsWalkable) return "水还没退。";
      const float wl = layoutId == LayoutId::Legacy
                           ? WaterlineY()
                           : GeometryWaterline(layoutId, WaterlineY(), it.pos.x, seed);
      if (tide.height < 0.47f && it.pos.y < wl) return "水还没退到这里。";
      if (sandDigsToday >= kMaxSandDigs) return "留一点给明天。";
      if (!std::isfinite(it.pos.x) || !std::isfinite(it.pos.y)) return "沙是松的，底下没有。";
      Rng rng(Mix(seed ^ uint64_t(AbsDay()) ^ uint64_t(int(it.pos.x) * 13 + int(it.pos.y))));
      const ItemId got = RandomSand(rng, false, it.pos.x > 420.f, GetSeason(clock.day));
      const uint8_t q = HasProf(SkillId::Foraging, true, 2) ? RollQuality(true, false, 0) : 0;
      if (got != ItemId::None && !CanAddItem(got, 1, AbsDay(), q))
        return "背包满了，收成还留在原处。";
      const std::string e = tool(7);
      if (!e.empty()) return e;
      sandDigsToday++;
      record(ActionCommitKind::SandDug, got);
      if (got == ItemId::None) return "沙是松的，底下没有。";
      AddItem(got, 1, AbsDay(), q);
      forageCount++;
      SetFlag(flags, Flag::FirstForage);
      AddSkillXp(SkillId::Foraging, 5);
      UnlockJournalFromFlags();
      CheckSeasonAchievements();
      return std::string("挖到了") + ItemName(got) + "。";
    }
    case InteractKind::Drift: {
      if (it.index < 0 || it.index >= (int)drift.size()) return "已经拾过了。";
      DriftBit& d = drift[it.index];
      if (d.taken) return "已经拾过了。";
      const bool story = d.item == ItemId::InjuredBird || d.item == ItemId::Bottle ||
                         d.item == ItemId::DiaryPage;
      const uint8_t q = (!story && d.item != ItemId::SeedVial && HasProf(SkillId::Foraging, true, 2))
                            ? RollQuality(true, false, 0)
                            : 0;
      if (!story && !CanAddItem(d.item, 1, AbsDay(), q))
        return "背包满了，收成还留在原处。";
      d.taken = true;
      record(ActionCommitKind::DriftPicked, d.item);
      if (commit) commit->target = d.pos;
      if (d.item == ItemId::InjuredBird) {
        birdDaysLeft = 3;
        Discover("一只翅膀湿透的海鸟。先安置在后仓。");
        return "带回铺子吧。";
      }
      if (d.item == ItemId::Bottle) {
        eco += 1;
        return "捡起来。海会干净一点。";
      }
      if (d.item == ItemId::DiaryPage) {
        diaryCount++;
        if (diaryCount == 1) SetFlag(flags, Flag::Diary1);
        if (diaryCount == 2) SetFlag(flags, Flag::Diary2);
        if (diaryCount >= 3) SetFlag(flags, Flag::Diary3);
        UnlockJournalFromFlags();
        return "航海日记的残页。字被水泡花了。";
      }
      AddItem(d.item, 1, AbsDay(), q);
      AddSkillXp(SkillId::Foraging, 3);
      return std::string("拾起了") + ItemName(d.item) + "。";
    }
    case InteractKind::ShopCounter:
      shopOpenToday = true;
      SetFlag(flags, Flag::ShopOpened);
      return "门开了。有人路过会进来。";
    case InteractKind::StrangePlant:
      if (strangePlantGrown || HasFlag(flags, Flag::PlantedStrangeSeed))
        return "这植物长得很稳，谁也没见过。";
      if (CountItem(ItemId::SeedVial) <= 0) return "畦是空的。涨潮也许会送来种子。";
      TakeSelectedItem(ItemId::SeedVial, 1);
      SetFlag(flags, Flag::PlantedStrangeSeed);
      strangePlantGrown = true;
      return "种下去了。谁也不认识这植物。";
    case InteractKind::Boat: {
      if (!hasBoat) return "还没有船。";
      if (layoutId==LayoutId::Legacy) {
        if (inBoat) {inBoat=false;if(!CanWalk(player))player=BoatDock(layoutId).pos;return "船拴回堤边。";}
        inBoat=true;return "船离岸了。";
      }
      const auto& g=Geometry(layoutId);
      if(inBoat){
        Vec2 landing=player;
        if(!GeometryWalkable(layoutId,scene,landing,forecast.weather,false,WaterlineY(),seed))landing=g.dockLand;
        if(!GeometryWalkable(layoutId,scene,landing,forecast.weather,false,WaterlineY(),seed))return "现在不能下船。";
        player=landing;inBoat=false;return "船拴回堤边。";
      }
      if(!GeometryWalkable(layoutId,scene,g.dockWater,forecast.weather,true,WaterlineY(),seed))return "现在不能出海。";
      player=g.dockWater;inBoat=true;return "船离岸了。";
    }
    case InteractKind::Bird:
      return "它在后仓养着伤。水碗是满的。";
    case InteractKind::SitDike:
      sitting = !sitting;
      if (!sitting) return "站起来。";
      facing = -1.57079633f;
      moving = false;
      record(ActionCommitKind::SatDown);
      if (layoutId == LayoutId::Coastal && SafeMinuteInt(clock.minute) >= 18 * 60) {
        if (WrapYearDay0(clock.day) == 55) return "潮水一呼一吸，水母也跟着一亮一暗。";
        if (IsLanternFestival(clock.day)) return "河口的灯拐了个弯。最小的那盏，跑到了最前头。";
      }
      return "海在眼前。时间走得慢一些。";
    case InteractKind::Bed:
      sitting = false;
      return "sleep";
    case InteractKind::Stove:
      return "cook";
    case InteractKind::Journal:
      if (scene == Scene::Home && it.index == 0 && HasPendingMeteorShard()) {
        std::string msg;
        TryCollectMeteorShard(&msg);
        return msg;
      }
      if (it.index == 1) {
        record(ActionCommitKind::TelevisionViewed);
        if (luckToday > 0) return "电视说明日运势偏顺。";
        if (luckToday < 0) return "电视说明日潮气不顺。";
        return "电视说明日平常。";
      }
      return "journal";
    case InteractKind::QuestBoard:
      return "quests";
    case InteractKind::DoorHome:
      EnterScene(Scene::Home);
      return "屋子还是那个味道。";
    case InteractKind::DoorShop:
      EnterScene(Scene::Shop);
      return "铺子的门，侧着肩就能推开。";
    case InteractKind::DoorMine:
      mineKind = MineKind::Town;
      mineFloor = 1;
      GenerateMineFloor();
      EnterScene(Scene::Mine);
      SetFlag(flags, Flag::EnteredMine);
      return "潮窟里潮气很重。";
    case InteractKind::DoorCoop:
      EnterScene(Scene::Coop);
      return "鸡舍里有铺过的草。";
    case InteractKind::DoorBarn:
      EnterScene(Scene::Barn);
      return "牲口棚还是干的。";
    case InteractKind::DoorSmith:
      EnterScene(Scene::Smith);
      return "炉子是热的。";
    case InteractKind::DoorCarpenter:
      EnterScene(Scene::Carpenter);
      return "刨花味。阿强有时也来这借锯子。";
    case InteractKind::DoorSaloon:
      EnterScene(Scene::Saloon);
      return "阿珍的餐厅。中午人最多。";
    case InteractKind::DoorHall:
      EnterScene(Scene::Hall);
      return "公所的木牌还在。缺的东西写在格子里。";
    case InteractKind::DoorMuseum:
      EnterScene(Scene::Museum);
      return "小林的标本柜。空着也干净。";
    case InteractKind::DoorGreenhouse:
      if (!HasFlag(flags, Flag::HasGreenhouse)) return "暖棚还没盖。";
      EnterScene(Scene::Greenhouse);
      return "暖棚里四季都能种。";
    case InteractKind::DoorHutch:
      if (!HasFlag(flags, Flag::HasHutch)) return "潮沫棚还没立。";
      EnterScene(Scene::Hutch);
      return "潮池还是湿的。";
    case InteractKind::DoorCellar:
      if (houseLevel < 3 && !HasFlag(flags, Flag::House3)) return "酱窖还没挖。";
      EnterScene(Scene::Cellar);
      return "坛子一排。酒和果都能沉。";
    case InteractKind::DoorOut:
      if (scene == Scene::Cellar) {
        EnterScene(Scene::Home);
        return "回到屋里。";
      }
      ExitInterior();
      return "又是堤坝上的风。";
    case InteractKind::ShippingBin: {
      std::string m;
      TryShipSelected(&m);
      return m;
    }
    case InteractKind::FestivalStall: {
      std::string message;
      const Place stall = FestivalStallPlace(layoutId);
      const Vec2 actor = Dist(player, stall.pos) <= stall.radius
                             ? player : (coopOn ? coopPos : player);
      TryClaimFestival(actor, &message);
      return message;
    }
    case InteractKind::Farm: {
      // Island plots grow all year like the greenhouse (same `true` flag).
      const bool island = scene == Scene::Island;
      FarmTile* t = island ? (it.index >= 0 && it.index < (int)islandFarm.size() ? &islandFarm[it.index] : nullptr)
                           : FarmAt(it.index, scene == Scene::Greenhouse);
      if (!t) return "畦不在了。";
      if (HotbarItem() == ItemId::ScarecrowKit) {
        if (scene != Scene::Overworld) return "草人只能扎在露天菜畦。";
        if (scarecrowOnFarm || HasFlag(flags, Flag::HasScarecrow)) return "草人已经扎好了，留一个下次用。";
        if (!TakeSelectedItem(ItemId::ScarecrowKit, 1)) return "草人已经扎好了，留一个下次用。";
        scarecrowOnFarm = true;
        SetFlag(flags, Flag::HasScarecrow);
        return "草人扎上了。乌鸦会绕开。";
      }
      const std::string message = ActFarmTile(*t, island || scene == Scene::Greenhouse, commit);
      if (commit && commit->kind != ActionCommitKind::None) {
        commit->targetIndex = it.index; commit->target = it.pos;
      }
      return message;
    }
    case InteractKind::MineRock: {
      if (it.index < 0 || it.index >= (int)mineRocks.size()) return "";
      MineRock& r = mineRocks[it.index];
      if (r.broken) return "碎了。";
      const bool allowBonus = CanBonusDuplicateMineDrop(r.drop);
      int drops = 1;
      if (allowBonus) {
        if (HasProf(SkillId::Mining, false, 1)) drops++;
        if (HasProf(SkillId::Mining, true, 2)) drops++;
        if (foodBuff == BuffId::Mining) drops++;
      }
      if (!CanAddItem(r.drop, drops, AbsDay())) return "背包满了，矿石先留在岩里。";
      const std::string e = tool(6 * ToolStaminaScale(ToolId::Pick));
      if (!e.empty()) return e;
      r.broken = true;
      AddItem(r.drop, drops, AbsDay());
      if (r.drop == ItemId::HolyBlade) flags2 |= kHolyBladeClaimedBit;
      if (r.drop == ItemId::CopperOre && storyStage == 2) MineStory(7);
      AddSkillXp(SkillId::Mining, 6);
      record(ActionCommitKind::MineRockBroken, r.drop);
      if (commit) commit->target = r.pos;
      return std::string("敲下来：") + ItemName(r.drop) + "。";
    }
    case InteractKind::MineLadder: {
      if (mineKind == MineKind::Volcano && mineFloor >= 3 && !lavaWet)
        return "熔岩河挡路。用水壶浇开。";
      if (mineKind == MineKind::Volcano && mineFloor >= kVolcanoFloors) return "已经到顶。炉子在上头。";
      const int step = HasProf(SkillId::Mining, true, 1) ? 2 : 1;
      const int cap = mineKind == MineKind::Volcano ? kVolcanoFloors
                      : (mineKind == MineKind::Skull ? kMineDeepMax : kMineTownFloors);
      int next = std::min(cap, mineFloor + step);
      if (mineKind == MineKind::Town && step > 1 && (mineFloor / 10) < (next / 10) && (next % 10) != 0)
        next = (next / 10) * 10;
      mineFloor = next;
      GenerateMineFloor();
      player = InteriorSpawn(scene);
      if (mineFloor > origin.floorBefore) record(ActionCommitKind::MineDescended);
      return mineFloor > kMineTownFloors ? "更深了。风从底下来。" : "又下一层。";
    }
    case InteractKind::MineMob: {
      if (it.index < 0 || it.index >= (int)mineMobs.size()) return "";
      MineMob& m = mineMobs[it.index];
      if (m.dead || m.fled) return "它已经离开了。";
      EnsureMobState(m);
      MineStory(0);
      mineAttackCooldown = AttackCooldownSeconds();
      float dmg = 12.f + float(SkillLevel(SkillId::Combat)) * 3.f + WeaponDamageBonus(*this);
      if (WearingRing(ItemId::RingAtk)) dmg += 6.f;
      if (HasProf(SkillId::Combat, false, 1)) dmg *= 1.10f;
      if (HasProf(SkillId::Combat, true, 1)) dmg += dmg * 0.15f;
      if (foodBuff == BuffId::Attack) dmg *= 1.2f;
      if (HasProf(SkillId::Combat, false, 2)) {
        const float safeHp = std::isfinite(m.hp) ? std::clamp(m.hp, 0.f, 1e6f) : 0.f;
        const uint64_t hpEntropy =
            static_cast<uint64_t>(std::max(0, static_cast<int>(safeHp * 16.f)));
        Rng critRng(Mix(seed ^ uint64_t(mineFloor) ^ (uint64_t(it.index) << 16) ^
                        uint64_t(AbsDay()) ^ (hpEntropy * 0x9E3779B97F4A7C15ULL)));
        if (critRng.Chance(0.5f)) dmg += dmg * 0.5f;
      }
      m.hp -= dmg;
      AddSkillXp(SkillId::Combat, 8);
      const auto defeat = [&](MineMob& target, int index) {
        if (target.dead || target.fled || target.hp > 0.f) return;
        target.dead = true;
        target.windup = 0.f;
        target.fleeing = false;
        MineStory(1);
        AddSkillXp(SkillId::Combat, 12);
        Rng loot(Mix(seed ^ uint64_t(mineFloor) ^ uint64_t(index) ^ uint64_t(AbsDay())));
        bool missed = false;
        if (target.kind <= MobKind::SlimeYellow) {
          if (AddItem(ItemId::Slime, 1, AbsDay()) < 1) missed = true;
          if (loot.Chance(0.2f) && AddItem(ItemId::SlimeEgg, 1, AbsDay()) < 1) missed = true;
        } else if (loot.Chance(0.4f)) {
          if (AddItem(ItemId::Stone, 1, AbsDay()) < 1) missed = true;
        }
        if ((target.kind == MobKind::DustSprite || target.kind == MobKind::Serpent ||
             target.kind == MobKind::Dragon) &&
            AddItem(ItemId::CrystalOre, 1, AbsDay()) < 1)
          missed = true;
        if (missed) Discover("背包满了，掉落物留在了洞里。");
      };
      // One 0.5% roll per badly wounded creature. Seed/floor/day/index make
      // revisiting and reloading unable to reroll the same encounter.
      const auto tryFlee = [&](MineMob& target, int index) -> bool {
        if (target.dead || target.fled || target.fleeing || target.fleeChecked ||
            target.hp > target.maxHp * 0.3f)
          return false;
        target.fleeChecked = true;
        Rng flee(Mix(seed) ^ Mix(uint64_t(AbsDay())) ^
                 Mix(uint64_t(mineFloor * 31 + index)) ^
                 Mix(uint64_t(mineKind) + 0xF1EEULL));
        if (flee.Chance(0.005f)) {
          target.fleeing = true;
          target.windup = 0.f;
          MineStory(6);
          return true;
        }
        return false;
      };
      if (weaponEq == ItemId::Hammer) {
        for (int index = 0; index < (int)mineMobs.size(); ++index) {
          auto& other = mineMobs[index];
          if (&other == &m || other.dead || other.fled) continue;
          const float dx = other.pos.x - m.pos.x;
          const float dy = other.pos.y - m.pos.y;
          if (dx * dx + dy * dy > 196.f) continue;
          EnsureMobState(other);
          other.hp -= dmg * 0.45f;
          if (other.hp <= 0.f) defeat(other, index);
          else tryFlee(other, index);
        }
      }
      if (m.hp <= 0.f) { defeat(m, it.index); return "散了。"; }
      if (m.fleeing) return std::string(MobName(m.kind)) + "仍在逃跑。";
      if (tryFlee(m, it.index)) return std::string(MobName(m.kind)) + "转身逃向暗处。";
      m.windup = 0.f;
      m.cooldown = 2.2f; // do not stack an AI strike with the legacy counterhit
      if (weaponEq == ItemId::Sling) return "弹子打出去。它还在。";
      if (!std::isfinite(hp)) hp = 0.f;
      hp -= MineIncomingDamage();
      const float safeHpMax = (std::isfinite(hpMax) && hpMax >= 1.f) ? hpMax : kHpMax;
      if (hp < safeHpMax * 0.3f) MineStory(5);
      if (hp <= 0.f) {
        KnockOut();
        return "眼前一黑。";
      }
      return "它还在。";
    }
    case InteractKind::Animal: {
      const int area = it.animalArea >= 0 ? it.animalArea :
          scene == Scene::Coop ? 0 : scene == Scene::Barn ? 1 : -1;
      return ActAnimalAt({area,it.index}, player, dialogSpeaker);
    }
    case InteractKind::FishSpot: {
      const std::string e = tool(8 * ToolStaminaScale(ToolId::Rod));
      if (!e.empty()) return e;
      std::string m;
      TryCatchFish(&m);
      return m.empty() ? "漂了。" : m;
    }
    case InteractKind::FishPond: {
      const ItemId hand = HotbarItem();
      if (pondFish == ItemId::None) {
        if (!IsFishItem(hand) && hand != ItemId::Crab && hand != ItemId::Grouper)
          return "塘是空的。丢一条活鱼下去。";
        if (!TakeSelectedItem(hand, 1)) return "塘是空的。丢一条活鱼下去。";
        pondFish = hand;
        pondRoe = false;
        return "鱼进塘了。隔夜会结一层子。";
      }
      if (pondRoe) {
        int n = (HasProf(SkillId::Fishing, true, 1) || (flags2 & (uint64_t)Flag2::PondUpgraded)) ? 2 : 1;
        const bool caviar = n > 1 || (AbsDay() % 2 == 0);
        const auto before = inv;
        if (AddItem(ItemId::Roe, n, AbsDay()) < n ||
            (caviar && AddItem(ItemId::Caviar, 1, AbsDay()) < 1)) {
          inv = before;
          return "背包满了，鱼子还留在塘里。";
        }
        pondRoe = false;
        AddSkillXp(SkillId::Fishing, 8);
        return caviar ? "刮了鱼子，还有一罐酱。" : "刮了一层鱼子。";
      }
      return "鱼还在。明天再看。";
    }
    case InteractKind::BundleBoard: {
      std::string m;
      TryDonateBundle(&m);
      return m;
    }
    case InteractKind::MuseumCase: {
      std::string m;
      TryDonateMuseum(&m, it.index);
      return m;
    }
    case InteractKind::Craft: {
      return "craft";
    }
    case InteractKind::Chest: {
      if (HotbarItem() == ItemId::ChestKit && scene == Scene::Overworld && it.index < 0) {
        constexpr size_t kMaxPlacedChests = 64;
        if (!SavedPosition(player) || chests.size() >= kMaxPlacedChests) return "箱子满了。";
        if (!TakeSelectedItem(ItemId::ChestKit, 1)) return "箱子不在。";
        chests.push_back(Chest{player, scene, {}});
        return "放下一个箱子。";
      }
      int idx = it.index;
      if (idx < 0 || idx >= (int)chests.size() || chests[idx].scene != scene) {
        idx = -1;
        for (int i = 0; i < (int)chests.size(); ++i)
          if (chests[i].scene == scene) {
            idx = i;
            break;
          }
      }
      if (idx < 0 || idx >= (int)chests.size()) return "箱子不在。";
      Chest& c = chests[idx];
      const ItemId hand = HotbarItem();
      if (hand != ItemId::None && CountItem(hand) > 0) {
        if (hand == ItemId::Tea) return "粗茶随身带着喝就好，不用放箱子。";
        if (IsEquippedProtected(*this, hand, inv[hotbarSel].count))
          return "这件正穿着或握在手里，先换下来再放箱子。";
        const InvSlot& src = inv[hotbarSel];
        for (auto& s : c.slots) {
          if (s.count > 0 && StacksWith(s, src.id, src.day, src.quality) &&
              src.count <= std::numeric_limits<int>::max() - s.count) {
            s.count += src.count;
            inv[hotbarSel] = {};
            return "放进箱子。";
          }
        }
        for (auto& s : c.slots) {
          if (s.count <= 0) {
            s = inv[hotbarSel];
            inv[hotbarSel] = {};
            return "放进箱子。";
          }
        }
        return "箱子满了。";
      }
      bool hasAny = false;
      for (auto& s : c.slots) {
        if (s.count <= 0) continue;
        hasAny = true;
        if (AddItem(s.id, s.count, s.day, s.quality) >= s.count) {
          s = {};
          return "从箱子里拿出东西。";
        }
      }
      return hasAny ? "背包满了。" : "箱子是空的。";
    }
    case InteractKind::FruitTree: {
      if (it.index < 0 || it.index >= (int)fruitTrees.size()) return "";
      FruitTree& t = fruitTrees[it.index];
      if (t.stage < 3) {
        if (!FruitTreeSpaceClear(it.index)) return "周围八格要空着，树才肯长。";
        return "树还小。";
      }
      if (!t.harvested && FruitTreeSeason(it.index) == GetSeason(clock.day)) {
        const int fruitN = HasProf(SkillId::Foraging, false, 2) ? 2 : 1;
        const uint8_t q = HasProf(SkillId::Foraging, true, 2) ? RollQuality(true, false, 0) : 0;
        if (AddItem(ItemId::Fruit, fruitN, AbsDay(), q) < fruitN) return "背包满了，果子还在枝上。";
        t.harvested = true;
        AddSkillXp(SkillId::Foraging, 8);
        return std::string("摘下") + ItemName(ItemId::Fruit) + " × " + std::to_string(fruitN) + "。";
      }
      if (t.tapped) {
        if (t.sapReadyAbsDay < 0 || AbsDay() < t.sapReadyAbsDay) return "树脂还在慢慢积，明天再来看看。";
        ItemId sap = t.sapKind;
        if (sap == ItemId::None || sap == ItemId::Sap) sap = SapOfTree(it.index % 3);
        const auto before = inv;
        const bool extra = HasProf(SkillId::Foraging, true, 1);
        if (AddItem(sap, 1, AbsDay()) < 1 ||
            (extra && AddItem(ItemId::HardWood, 1, AbsDay()) < 1)) {
          inv = before;
          return "背包满了，树脂还在碗里。";
        }
        AddSkillXp(SkillId::Foraging, 4);
        if (!HasProf(SkillId::Foraging, true, 2)) {
          t.tapped = false;
          t.sapReadyAbsDay = -1;
        } else t.sapReadyAbsDay = AbsDay() + 1;
        std::string picked = std::string("收下") + ItemName(sap) + " × 1";
        if (extra) picked += std::string("、") + ItemName(ItemId::HardWood) + " × 1";
        return picked + (t.tapped ? "。碗留在树上了。" : "。");
      }
      t.tapped = true;
      t.sapReadyAbsDay = AbsDay() + 1;
      return "碗又挂上了。";
    }
    case InteractKind::TravelCart: {
      if (fishGameId >= 0 || fishingSession.phase == FishingPhase::Active ||
          fishingSession.phase == FishingPhase::Paused) return "先完成或取消这一杆。";
      if (money < kCartSeedPrice) return "货郎摇头：今天这价。";
      const ItemId got = CartSeedOffer();
      if (AddItem(got, 1, AbsDay()) < 1) return "背包满了，货郎先把货收回去。";
      money -= kCartSeedPrice;
      Discover(std::string("货郎递来：") + ItemName(got) + "。这季的种子都有。");
      return std::string("货郎给了你") + ItemName(got) + "。";
    }
    case InteractKind::Pet:
      if (lastPetDay == AbsDay()) return "它已经腻了。";
      lastPetDay = AbsDay();
      petHearts = ClampInt(petHearts + 1, 0, kHeartMax);
      record(ActionCommitKind::CatPetted);
      return "喉咙里响。";
    case InteractKind::Horse:
      return "骡还在。骑上会快一点。";
    case InteractKind::Child:
      if (HasFlag(flags, Flag::ChildDove) || (flags2 & (uint64_t)Flag2::HasChild2))
        return "变成了鸽子。在屋顶叫。";
      return "很小。睡相像海边长大的。";
    case InteractKind::SmithAnvil: {
      std::string m;
      const ItemId hand = HotbarItem();
      if (WeaponUpgradeSpec(hand, nullptr, nullptr, nullptr, nullptr) && hand == weaponEq) {
        std::string weaponMsg;
        if (TryUpgradeWeapon(&weaponMsg)) return weaponMsg;
      }
      if (IsMetalBarItem(hand)) {
        for (int i = 0; i < (int)ToolId::COUNT; ++i) {
          if (TryUpgradeTool(static_cast<ToolId>(i), &m)) return m;
        }
        std::string weaponMsg;
        if (TryUpgradeWeapon(&weaponMsg)) return weaponMsg;
      }
      if (TrySmelt(&m)) return m;
      for (int i = 0; i < (int)ToolId::COUNT; ++i) {
        if (TryUpgradeTool(static_cast<ToolId>(i), &m)) return m;
      }
      std::string weaponMsg;
      if (TryUpgradeWeapon(&weaponMsg)) return weaponMsg;
      return m.empty() ? "铁还是冷的。" : m;
    }
    case InteractKind::CarpenterDesk:
      if (it.index == 1) {
        std::string msg;
        TryBuyWood(10, &msg);
        return msg;
      }
      return ActCarpenter();
    case InteractKind::HutchPen: {
      const ItemId hand = HotbarItem();
      if (hutchCritter == ItemId::None) {
        if (hand == ItemId::SlimeEgg || hand == ItemId::Slime) {
          if (!TakeSelectedItem(hand, 1)) return "池是空的。丢一只活蟹或海胆。";
          hutchCritter = hand;
          hutchReady = false;
          return "史莱姆进池了。打赢会结球。";
        }
        if (hand != ItemId::Crab && hand != ItemId::Urchin && hand != ItemId::Snail)
          return "池是空的。丢一只活蟹或海胆。";
        if (!TakeSelectedItem(hand, 1)) return "池是空的。丢一只活蟹或海胆。";
        hutchCritter = hand;
        hutchReady = false;
        return "潮池有东西了。隔夜会结沫。";
      }
      if (hutchReady) {
        if (hutchCritter == ItemId::SlimeEgg || hutchCritter == ItemId::Slime) {
          if (AddItem(ItemId::SlimeBall, 1, AbsDay()) < 1) return "背包满了，史莱姆球还在池里。";
          hutchReady = false;
          AddSkillXp(SkillId::Combat, 8);
          CheckSeasonAchievements();
          return "打出了一颗史莱姆球。";
        }
        if (AddItem(ItemId::TideFoam, 1, AbsDay()) < 1) return "背包满了，潮沫还在池里。";
        hutchReady = false;
        AddSkillXp(SkillId::Farming, 6);
        return "刮了一碗潮沫。";
      }
      return "还在养着。明天再看。";
    }
    case InteractKind::Cask: {
      const int i = it.index;
      if (i < 0 || i >= (int)casks.size()) return "";
      Cask& c = casks[i];
      if (c.item != ItemId::None && c.startDay >= 0 && AbsDay() - c.startDay >= 3) {
        ItemId got = (c.item == ItemId::RiceWine || c.item == ItemId::Wine) ? ItemId::AgedWine
                                                                            : ItemId::Pickle;
        if (AddItem(got, 1, AbsDay()) < 1) return "背包满了，坛子先不打开。";
        c = {};
        return std::string("坛子开了：") + ItemName(got) + "。";
      }
      if (c.item != ItemId::None) return "还在沉。再等几天。";
      const ItemId hand = HotbarItem();
      if (hand != ItemId::RiceWine && hand != ItemId::Wine && hand != ItemId::Fruit)
        return "米酒、果酒或时鲜果才能下坛。";
      if (!TakeSelectedItem(hand, 1)) return "米酒、果酒或时鲜果才能下坛。";
      c.item = hand;
      c.startDay = AbsDay();
      return "封上了。";
    }
    case InteractKind::SaloonBar: {
      if (money < 8) return "口袋空了。";
      money -= 8;
      const float safeStamina = std::isfinite(stamina) ? std::max(0.f, stamina) : 0.f;
      const float safeHpMax = (std::isfinite(hpMax) && hpMax >= 1.f) ? hpMax : kHpMax;
      const float safeHp = std::isfinite(hp) ? std::max(0.f, hp) : 0.f;
      stamina = std::min(kStaminaMax, safeStamina + 30.f);
      hp = std::min(safeHpMax, safeHp + 10.f);
      return "坐了一会儿。力气回来一点。";
    }
    case InteractKind::Scarecrow:
      return "草人在。乌鸦会绕开。";
    default:
      return ActPlayKind(it);
  }
}

bool World::TryCook(int recipeIndex, std::string* msg) {
  const auto plan = PlanCooking(recipeIndex);
  if (!plan.available) {
    if (msg) *msg = plan.reason;
    return false;
  }
  const auto& r = Recipes(nullptr)[recipeIndex];
  inv = plan.inventory;
  if (recipeIndex < kCoreRecipeCount) flags2 |= 1ull << (kCoreRecipeSeenShift + recipeIndex);
  if (r.result == ItemId::RiceWine) wineJarsLeft = std::max(0, wineJarsLeft - 1);
  if (r.result == ItemId::BoiledClam || r.result == ItemId::BoiledFlowerClam || r.result == ItemId::GrandmaClam)
    SetFlag(flags, Flag::JournalSoup);
  if (r.grandma) {
    SetFlag(flags, Flag::CookedGrandma);
  }
  CheckSeasonAchievements();
  if (msg) *msg = std::string("做好了，") + ItemName(r.result) + "已放进竹筐。";
  return true;
}

bool World::TryDiscardSelected(std::string* msg) {
  if (hotbarSel < 0 || hotbarSel >= kInvSlots) return false;
  InvSlot& s = inv[hotbarSel];
  if (s.count <= 0 || s.id == ItemId::None) {
    if (msg) *msg = "手里是空的。";
    return false;
  }
  if (IsProtectedUniqueItem(s.id)) {
    if (msg) *msg = "这件要紧的东西不能丢。";
    return false;
  }
  if (IsEquippedProtected(*this, s.id, s.count)) {
    if (msg) *msg = "正穿着或握在手里的唯一装备不能丢。";
    return false;
  }
  if (msg) *msg = std::string("丢掉了：") + ItemName(s.id);
  s = InvSlot{};
  return true;
}

FoodEffect World::FoodFor(ItemId id) const {
  // Every serving has its own basket identity. Cache the recipe database,
  // never the player's remaining HP.
  static const auto food = [] {
    std::array<FoodEffect, size_t(ItemId::COUNT)> items{};
    for (int n = 1; n < int(ItemId::COUNT); ++n) {
      const auto item = static_cast<ItemId>(n);
      if (IsCropHarvest(item) || item == ItemId::Mushroom) items[n] = {12, 6};
      if (n >= int(ItemId::FoodFirst) && n < int(ItemId::FishFirst)) items[n] = {8, 8};
    }
    for (ItemId item : {ItemId::Fruit, ItemId::Mayo, ItemId::Honey})
      items[size_t(item)] = {18, 9};
    for (ItemId item : {ItemId::AncientFruit, ItemId::CropAncient, ItemId::Cheese, ItemId::Jam})
      items[size_t(item)] = {22, 11};
    int count = 0;
    const auto* recipes = Recipes(&count);
    for (int index = 0; index < count; ++index) {
      const Recipe& r = recipes[index];
      if (r.result == ItemId::None || size_t(r.result) >= items.size()) continue;
      auto& effect = items[size_t(r.result)];
      if (effect.buff != BuffId::None) continue;
      const int value = std::max(8, r.buffMin * 2);
      effect = {value, r.plated ? std::max(20, value) : value, r.buff,
                r.buff == BuffId::None ? 0 : (r.plated ? 2 : 1)};
    }
    items[size_t(ItemId::Tea)] = {8, 0};
    return items;
  }();
  if (id == ItemId::StarFruit || id == ItemId::CropStar)
    return {40, 20, BuffId::None, 0, StarfruitEatenCount(flags2) < 5 ? 5 : 0};
  return size_t(id) < food.size() ? food[size_t(id)] : FoodEffect{};
}

bool World::TryEatSelected(std::string* msg) {
  return TryEatSlot(hotbarSel, msg);
}

bool World::TryEatSlot(int slot, std::string* msg) {
  if (slot < 0 || slot >= kInvSlots || inv[slot].count <= 0) {
    if (msg) *msg = "东西不在手边。";
    return false;
  }
  auto& stack = inv[slot];
  const ItemId id = stack.id;
  const FoodEffect effect = FoodFor(id);
  if (effect.stamina <= 0) {
    if (msg) *msg = "这一格不能食用。";
    return false;
  }
  const float safeStamina = std::isfinite(stamina) ? std::max(0.f, stamina) : 0.f;
  const float safeHp = std::isfinite(hp) ? std::max(0.f, hp) : 0.f;
  const auto maxHp = [&] { return std::isfinite(hpMax) && hpMax >= 1.f ? hpMax : kHpMax; };
  const bool newBuff = effect.buff != BuffId::None &&
                       (foodBuff != effect.buff || foodBuffDays < effect.days);
  if (safeStamina >= kStaminaMax && (effect.hp == 0 || safeHp >= maxHp()) &&
      effect.maxHpGain == 0 && !newBuff) {
    if (msg) *msg = "现在吃也没有额外好处，留着路上吃吧。";
    return false;
  }
  // Consume exactly the requested stack. Eating in the bag must never move
  // a tool, displaced item, or another quality of the same food to the hand.
  if (--stack.count == 0) stack = InvSlot{};
  if (effect.maxHpGain > 0) {
    RecordStarfruitEaten(flags2);
    RefreshCombatHp();
  }
  if (newBuff) {
    foodBuff = effect.buff;
    foodBuffDays = effect.days;
  }
  stamina = std::min(kStaminaMax, safeStamina + effect.stamina);
  if (effect.hp > 0) hp = std::min(maxHp(), safeHp + effect.hp);
  if (msg) {
    if (effect.maxHpGain > 0) *msg = "吃下了星之果实。气血上限也稳稳涨了一截。";
    else if (id == ItemId::Tea) *msg = "喝了口粗茶。微热，略缓神。";
    else *msg = std::string("吃下了") + ItemName(id) + (newBuff ? "。身上有了食效。" : "。");
  }
  return true;
}

bool World::TryEquipSelected(std::string* msg) {
  const ItemId id = HotbarItem();
  if (WeaponKindOf(id) != WeaponKind::None) {
    weaponEq = id;
    if (msg) *msg = std::string("握好了：") + ItemName(id) + "。";
    return true;
  }
  if (id == ItemId::ShoeLeather || id == ItemId::ShoeTide || id == ItemId::ShoeMine) {
    shoes = id;
    if (msg) *msg = std::string("换上了：") + ItemName(id) + "。";
    return true;
  }
  const bool ring = id == ItemId::RingAtk || id == ItemId::RingDef ||
                    id == ItemId::RingMagnet || id == ItemId::RingGlow;
  if (ring) {
    if (rings[0] == id || rings[1] == id) {
      if (msg) *msg = std::string(ItemName(id)) + "已经戴着。";
      return true;
    }
    if (rings[0] == ItemId::None) rings[0] = id;
    else if (rings[1] == ItemId::None) rings[1] = id;
    else {
      rings[0] = rings[1];
      rings[1] = id;
    }
    if (msg) *msg = std::string("戴上了：") + ItemName(id) + "。";
    return true;
  }
  if (msg) *msg = "手里这件不能装备。";
  return false;
}

float World::MoveSpeedMultiplier() const { return foodBuff == BuffId::Speed ? 1.2f : 1.f; }

float World::AttackCooldownSeconds() const {
  return 0.55f / std::max(0.25f, WeaponSpeedMul(weaponEq));
}

bool World::WearingRing(ItemId id) const { return rings[0] == id || rings[1] == id; }

float World::PickupRadius() const { return WearingRing(ItemId::RingMagnet) ? 22.f : 10.f; }

float World::MineLightRadius() const { return WearingRing(ItemId::RingGlow) ? 38.f : 18.f; }

int World::SellToZhen(std::string* msg, ZhenSaleReport* report) {
  static_assert(kInvSlots <= 32, "acceptedMask assumes <= 32 inventory slots");
  int64_t total = 0;
  int64_t sold = 0, notBought = 0, notFresh = 0;
  uint32_t acceptedMask = 0;
  const int today = AbsDay();
  for (int i = 0; i < kInvSlots; ++i) {
    const auto& s = inv[i];
    const auto status = ZhenSaleStatusFor(s.id, s.day, today, s.count);
    if (status != ZhenSaleStatus::Accepted) {
      if (status == ZhenSaleStatus::NotBought) notBought += s.count;
      if (status == ZhenSaleStatus::NotFresh) notFresh += s.count;
      continue;
    }
    acceptedMask |= 1u << i;
    sold += s.count;
    // Keep one value beyond the balance ceiling so a huge batch cannot look
    // affordable merely because the old sale accumulator saturated at INT_MAX.
    const int price = ValueOf(s.id, ItemFreshnessDays(s.id, s.day, today), s.quality);
    const int64_t line = int64_t(std::max(0, price)) * s.count;
    total = std::min(int64_t(std::numeric_limits<int>::max()) + 1, total + line);
  }
  const int64_t room = int64_t(std::numeric_limits<int>::max()) - std::max(0, money);
  if (sold > 0 && total > room) {
    if (report) *report = ZhenSaleReport{0, notBought, notFresh, 0, ZhenSaleOutcome::BalanceLimit};
    if (msg) *msg = "零钱快装不下了，先花些零钱再来吧。货物都仍在竹筐里。";
    return 0;
  }
  // Nothing changes before the entire payment fits. Rejected categories stay put.
  for (int i = 0; i < kInvSlots; ++i)
    if (acceptedMask & (1u << i)) inv[i] = InvSlot{};
  const int gained = CreditMoney(money, total);
  if (report) *report = ZhenSaleReport{sold, notBought, notFresh, gained,
      sold > 0 ? ZhenSaleOutcome::Sold : ZhenSaleOutcome::NoGoods};
  if (msg) {
    *msg = sold > 0 ? "阿珍收下了 " + std::to_string(sold) + " 件渔获。" : "";
    if (sold > 0) {
      if (gained > 0) *msg += "零钱多了 " + std::to_string(gained) + "。";
      else *msg += "本次没有增加零钱。";
    }
    if (notBought > 0) *msg += std::to_string(notBought) + " 件物品阿珍不收，仍留在竹筐。";
    if (notFresh > 0) *msg += std::to_string(notFresh) + " 件渔获已不新鲜，仍留在竹筐。";
    if (sold == 0 && notBought == 0 && notFresh == 0) *msg = "竹筐里没有可卖的物品。";
  }
  return gained;
}

int World::SellAtShop(std::string* msg) {
  if (money >= std::numeric_limits<int>::max()) {
    if (msg) *msg = "零钱装不下了，先花些再来。";
    return 0;
  }
  int64_t total = 0;
  const int today = AbsDay();
  for (auto& s : inv) {
    if (s.count <= 0) continue;
    if (ShopKeepsItem(s.id) || IsProtectedUniqueItem(s.id) ||
        IsEquippedProtected(*this, s.id, s.count))
      continue;
    const int p = ValueOf(s.id, ItemFreshnessDays(s.id, s.day, today), s.quality);
    if (p <= 0) continue;
    AddSaleValue(total, p, s.count);
    s = InvSlot{};
  }
  const int gained = CreditMoney(money, total);
  if (msg) *msg = gained ? ("换了一些物资。+" + std::to_string(gained)) : "没有可换的。";
  return gained;
}

bool World::TryBuyWood(int count, std::string* msg) {
  const auto fail = [&](const char* text) { if (msg) *msg = text; return false; };
  if (scene != Scene::Carpenter) return fail("要去木工铺买木材。");
  constexpr int price = kWoodPrice;
  if (count <= 0 || count > std::numeric_limits<int>::max() / price)
    return fail("木材数量不对。");
  const int cost = count * price;
  if (money < cost) return fail("木材每根十二金，钱还不够。");
  const auto before = inv;
  if (AddItem(ItemId::Wood, count, AbsDay()) < count) {
    inv = before;
    return fail("背包满了，先腾出放木材的位置。");
  }
  money -= cost;
  if (msg) *msg = std::string("买到了木材。花了") + std::to_string(cost) + "金。";
  return true;
}

bool World::TryBuildGreenhouse(std::string* msg) {
  auto fail = [&](const char* text) { if (msg) *msg = text; return false; };
  if (scene != Scene::Carpenter) return fail("到木工棚的桌边看图纸吧。");
  if (HasFlag(flags, Flag::HasGreenhouse)) return fail("暖棚已经盖好了，在菜畦西边。");
  if (money < kGreenhousePrice || CountItem(ItemId::Wood) < kGreenhouseWood)
    return fail("暖棚要 350 金和四十根木头。");
  if (!TakeItem(ItemId::Wood, kGreenhouseWood)) return fail("木材还不够。");
  money -= kGreenhousePrice;
  SetFlag(flags, Flag::HasGreenhouse);
  CheckSeasonAchievements();
  if (msg) *msg = "暖棚立起来了。在菜畦西边，出门按 M 可以找到。";
  return true;
}

bool World::TryInstallGoldenClock(std::string* msg) {
  if (scene != Scene::Carpenter || HasFlag(flags, Flag::GoldenClock) ||
      !TakeItem(ItemId::GoldenClockKit, 1)) {
    if (msg) *msg = "要在木工棚用金钟套件安装。";
    return false;
  }
  SetFlag(flags, Flag::GoldenClock);
  CheckSeasonAchievements();
  if (msg) *msg = "金钟立上了。乌鸦也不来了。";
  return true;
}

std::string World::ActCarpenter() {
  // A museum reward should not wait behind unrelated house purchases.
  std::string message;
  if (!HasFlag(flags, Flag::GoldenClock) && CountItem(ItemId::GoldenClockKit) > 0) {
    TryInstallGoldenClock(&message);
    return message;
  }
  if (!HasFlag(flags, Flag::HasGreenhouse)) {
    TryBuildGreenhouse(&message);
    return message;
  }
  if (!HasFlag(flags, Flag::HasHorse)) {
    if (money < 400) return "骡要 400。";
    money -= 400;
    SetFlag(flags, Flag::HasHorse);
    return "骡拴在堤边。骑上会快一点。";
  }
  if (!HasFlag(flags, Flag::HasHutch)) {
    if (money < 250 || CountItem(ItemId::Wood) < 20) return "潮沫棚要 250 和二十根木头。";
    money -= 250;
    TakeItem(ItemId::Wood, 20);
    SetFlag(flags, Flag::HasHutch);
    return "潮沫棚立在牲口棚东边。";
  }
  if (houseLevel < 1) {
    if (money < 200 || CountItem(ItemId::Wood) < 20) return "后廊要 200 和二十根木头。";
    money -= 200;
    TakeItem(ItemId::Wood, 20);
    houseLevel = 1;
    SetFlag(flags, Flag::House1);
    return "后廊接上了。屋里能再放东西。";
  }
  if (houseLevel < 2) {
    if (money < 400 || CountItem(ItemId::Wood) < 40) return "侧房要 400 和四十根木头。";
    money -= 400;
    TakeItem(ItemId::Wood, 40);
    houseLevel = 2;
    SetFlag(flags, Flag::House2);
    return "侧房有了。孩子以后有地方睡。";
  }
  if (houseLevel < 3) {
    if (money < 600 || CountItem(ItemId::Stone) < 30) return "酱窖要 600 和三十块石。";
    money -= 600;
    TakeItem(ItemId::Stone, 30);
    houseLevel = 3;
    SetFlag(flags, Flag::House3);
    return "酱窖挖好了。屋里往西能下去。";
  }
  wallpaper = (wallpaper + 1) % 12;
  floorStyle = (floorStyle + 1) % 12;
  furnitureOwned = std::max(furnitureOwned, 1);
  return "换了一层墙纸和地板。";
}

void World::UnlockJournalFromFlags() {
  if (GetSeason(clock.day) == Season::Spring && ((clock.day - 1) % kDaysPerSeason) >= 12)
    SetFlag(flags, Flag::Qingming);
}

bool World::HasGrownCrop(CropId crop) const {
  const auto bit = SeasonCropSeenBit(crop);
  return bit != 0 && (flags2 & bit) != 0;
}

bool World::HasCookedRecipe(int recipe) const {
  return recipe >= 0 && recipe < kCoreRecipeCount &&
         (flags2 & (1ull << (kCoreRecipeSeenShift + recipe))) != 0;
}

void World::CheckSeasonAchievements() {
  const Season season = GetSeason(clock.day);
  if (!HasFlag(flags, Flag::AchSpring) && season == Season::Spring && forageCount >= 5) {
    SetFlag(flags, Flag::AchSpring);
    Discover("这个春天，你学会了赶海的基本功。");
  }
  // Painter only in summer: require all currently-in-town plus painter if summer, else 11
  if (!HasFlag(flags, Flag::AchSummer) &&
      (season == Season::Summer || AbsoluteDay(clock) > kDaysPerSeason)) {
    const int need = (season == Season::Summer) ? 12 : 11;
    int met12 = 0;
    for (const auto& n : npcs) {
      if (static_cast<int>(n.id) >= 12) continue;
      if (n.met) met12++;
    }
    if (met12 >= need) {
      SetFlag(flags, Flag::AchSummer);
      Discover("镇上的人，都认得了。");
    }
  }
  if (!HasFlag(flags, Flag::AchAutumn) && HasFlag(flags, Flag::CookedGrandma) &&
      season == Season::Autumn) {
    SetFlag(flags, Flag::AchAutumn);
    Discover("手账里的味道，做出来了。");
  }
  if (!HasFlag(flags, Flag::AchWinter) && season == Season::Winter &&
      winterUniqueVisitors >= 6) {
    SetFlag(flags, Flag::AchWinter);
    Discover("冬日的铺子，又开始聚人。");
  }

  // Collection milestones are derived from durable world state.  This also
  // backfills old saves the next time a day advances or a relevant action runs.
  const int earnedBooks = std::min(kLostBookN, museumN / 5);
  for (int i = 0; i < earnedBooks; ++i) TryDiscoverBook(i);

  const auto needAch = [&](int id) { return (achBits & (1ull << id)) == 0; };
  auto unlock = [&](int id, bool ready) {
    if (ready) UnlockAchievement(id, AchievementName(id));
  };
  auto hasMachine = [&](MachineKind kind) {
    return std::any_of(machines.begin(), machines.end(),
                       [&](const Machine& m) { return m.kind == kind; });
  };
  auto hasCrop = [&](CropId crop) {
    const auto inTiles = [&](const auto& tiles) {
      return std::any_of(tiles.begin(), tiles.end(),
                         [&](const FarmTile& t) { return t.crop == crop; });
    };
    return inTiles(farm) || inTiles(ghFarm) || inTiles(islandFarm);
  };

  const uint32_t allLegends = (1u << kLegendFishN) - 1u;
  if (needAch(0)) unlock(0, (flags2 & CropSeenMask()) == CropSeenMask());
  if (needAch(1)) unlock(1, (flags2 & CoreRecipeSeenMask()) == CoreRecipeSeenMask());
  if (needAch(2))
    unlock(2, (legendCaught & allLegends) == allLegends && SkillLevel(SkillId::Fishing) >= 10);
  if (needAch(3) || needAch(13) || needAch(14)) {
    const int artCount = MuseumArtifactCount();
    const int minCount = MuseumMineralCount();
    if (needAch(3) && artCount >= kArtifactN && minCount >= kMineralN) {
      int books = 0;
      int notes = 0;
      for (uint8_t v : lostBooks) books += v ? 1 : 0;
      for (uint8_t v : secretNotes) notes += v ? 1 : 0;
      unlock(3, books >= kLostBookN && notes >= kSecretNoteN);
    }
    if (needAch(13)) unlock(13, artCount >= kArtifactN);
    if (needAch(14)) unlock(14, minCount >= kMineralN);
  }
  if (needAch(4)) unlock(4, SkillLevel(SkillId::Farming) >= 10);
  if (needAch(5)) unlock(5, SkillLevel(SkillId::Mining) >= 10);
  if (needAch(6)) unlock(6, SkillLevel(SkillId::Foraging) >= 10);
  if (needAch(7)) unlock(7, SkillLevel(SkillId::Fishing) >= 10);
  if (needAch(8)) unlock(8, SkillLevel(SkillId::Combat) >= 10);
  if (needAch(9)) {
    bool allHearts = !npcs.empty();
    for (const auto& n : npcs) {
      if (HeartsOf(n.relation) < kFriendHeartMax) {
        allHearts = false;
        break;
      }
    }
    unlock(9, allHearts);
  }
  if (needAch(10)) unlock(10, HasFlag(flags, Flag::GoldenClock));
  if (needAch(11)) unlock(11, HasFlag(flags, Flag::HasGreenhouse));
  if (needAch(12)) unlock(12, BundlesDone() >= kBundleCount);
  if (needAch(15)) unlock(15, HasFlag(flags, Flag::Married));
  if (needAch(16)) unlock(16, childCount >= 2);
  if (needAch(17)) unlock(17, HasFlag(flags, Flag::IslandOpen));
  if (needAch(18)) unlock(18, walnuts >= kWalnutGoal);
  if (needAch(19)) unlock(19, grandpaCandles >= 4);
  if (needAch(20)) unlock(20, CountItem(ItemId::HatStraw) > 0);
  if (needAch(30)) unlock(30, (legendCaught & allLegends) == allLegends);
  if (needAch(31)) {
    bool allTools = true;
    for (int tier : toolTier) {
      if (tier < 4) {
        allTools = false;
        break;
      }
    }
    unlock(31, allTools);
  }
  if (needAch(32)) unlock(32, CountItem(ItemId::SlimeBall) > 0);
  if (needAch(33)) unlock(33, weaponEq == ItemId::GalaxyBlade || CountItem(ItemId::GalaxyBlade) > 0);
  if (needAch(34)) {
    // The starter barn already has a dinosaur. Merely walking into town
    // must not reveal it. Keep the old bit and accept earned eggs, active
    // incubation or hands-on care (including that recorded in older saves).
    const auto discovered = [](const Animal& animal) {
      return animal.kind == AnimalKind::Dinosaur && (animal.petted || animal.incubating);
    };
    unlock(34, CountItem(ItemId::DinoEgg) > 0 ||
                   std::any_of(barnAnimals.begin(), barnAnimals.end(), discovered) ||
                   std::any_of(coopAnimals.begin(), coopAnimals.end(), discovered));
  }
  if (needAch(35))
    unlock(35, (flags2 & SeasonCropSeenBit(CropId::Ancient)) != 0 ||
                   CountItem(ItemId::CropAncient) > 0 || CountItem(ItemId::AncientFruit) > 0 ||
                   hasCrop(CropId::Ancient));
  if (needAch(37)) unlock(37, HasFlag(flags, Flag::JojaWarehouse));
  if (needAch(38)) unlock(38, HasFlag(flags, Flag::WizardMet));
  if (needAch(39)) unlock(39, HasFlag(flags, Flag::HasMovie));
  if (needAch(40)) unlock(40, HasFlag(flags, Flag::QiMet));
  if (needAch(41)) unlock(41, (flags2 & static_cast<uint64_t>(Flag2::EventMeteor)) != 0);
  if (needAch(42)) unlock(42, (flags2 & static_cast<uint64_t>(Flag2::EventWitch)) != 0);
  if (needAch(43)) unlock(43, (flags2 & static_cast<uint64_t>(Flag2::EventUfo)) != 0);
  if (needAch(44))
    unlock(44, HasFlag(flags, Flag::SecretOwl) ||
                   (flags2 & static_cast<uint64_t>(Flag2::EventOwl)) != 0);
  if (needAch(45)) unlock(45, hasMachine(MachineKind::Recycle));
  if (needAch(46))
    unlock(46, hasMachine(MachineKind::Keg) || CountItem(ItemId::Wine) > 0 ||
                   CountItem(ItemId::AgedWine) > 0);
  if (needAch(47)) unlock(47, hasMachine(MachineKind::Hive) || CountItem(ItemId::Honey) > 0);

  if (needAch(36) || !HasFlag(flags, Flag::Perfection)) {
    const float perf = Perfection();
    if (perf >= 99.5f) {
      unlock(36, true);
      SetFlag(flags, Flag::Perfection);
    }
  }
}

bool World::Save(const std::string& path) const {
  // Reject inconsistent S11 state before reserving a temporary or touching an
  // existing record. Dynamic relationship eligibility is deliberately excluded.
  if (!KnownLayoutId(int(layoutId)) || !ValidSavedWorld(*this) || !ValidSave11State(*this)) return false;
  std::ostringstream f;
  f << std::setprecision(9);
  // S11 is one combined schema: explicit sap deadlines and delivered content.
  // Old formats are migrated only after their original grammar validates.
  f << "CHAOjian 12\n";
  f << "layout_id " << int(layoutId) << "\n";
  f << "seed " << seed << "\n";
  f << "year " << clock.year << " day " << clock.day << " minute " << clock.minute << "\n";
  f << "player " << player.x << " " << player.y << " fatigue " << fatigue << " boat " << hasBoat
    << " in " << inBoat << "\n";
  f << "money " << money << " eco " << eco << " ecology " << ecology << " flags " << flags << "\n";
  f << "forage " << forageCount << " diary " << diaryCount << " bird " << birdDaysLeft
    << " qiang " << qiangBuildDay << " plant " << strangePlantGrown << "\n";
  f << "world " << int(shopOpenToday) << " " << lastVisitorMinute << " " << lastLowSpawnDay << " "
    << lastHighSpawnDay << " " << wineJarsLeft << " " << sandDigsToday << " " << shellDigsToday
    << " " << winterVisitorMask << " " << winterUniqueVisitors << " " << shopVisitsWinter << "\n";
  for (const auto& s : inv)
    if (s.count > 0) f << "inv " << int(s.id) << " " << s.count << " " << s.day << " " << int(s.quality)
                       << "\n";
  for (int i = 0; i < (int)plots.size(); ++i) {
    const auto& p = plots[i];
    f << "plot " << i << " " << int(p.occupied) << " " << p.plantDay << " " << p.growth << " "
      << p.dirtyDays << " " << int(p.ruined) << " " << int(p.crop) << "\n";
  }
  for (const auto& n : npcs)
    f << "npc " << int(n.id) << " " << n.relation << " " << int(n.met) << " " << n.lastTalkDay
      << " " << int(n.visitingShop) << " " << int(n.heartSeen) << "\n";
  for (const auto& r : rocks)
    f << "rock " << int(r.flipped) << " " << int(r.replaced) << " " << int(r.looted) << " "
      << int(r.hide) << " " << r.pos.x << " " << r.pos.y << "\n";
  for (const auto& b : bubbles)
    f << "bubble " << int(b.dug) << " " << b.pos.x << " " << b.pos.y << "\n";
  for (const auto& d : drift)
    f << "drift " << int(d.item) << " " << int(d.taken) << " " << d.pos.x << " " << d.pos.y << "\n";
  f << "life " << stamina << " " << int(spouseId) << " " << hp << " " << hpMax << " " << marriedDays
    << " " << mineFloor << " " << petHearts << " " << lastPetDay << " " << int(pondFish) << " "
    << int(pondRoe) << " " << int(scarecrowOnFarm) << " " << museumN << "\n";
  f << "skills";
  for (int i = 0; i < (int)SkillId::COUNT; ++i) f << " " << skillXp[i] << " " << int(skillProf[i]);
  f << "\n";
  f << "tools";
  for (int i = 0; i < (int)ToolId::COUNT; ++i) f << " " << toolTier[i];
  f << "\n";
  f << "meta " << houseLevel << " " << storyStage << " " << int(datingId) << " " << int(hutchCritter)
    << " " << int(hutchReady) << "\n";
  f << "prof5";
  for (int i = 0; i < (int)SkillId::COUNT; ++i) f << " " << int(skillProf5[i]);
  f << "\n";
  f << "prof10";
  for (int i = 0; i < (int)SkillId::COUNT; ++i) f << " " << int(skillProf10[i]);
  f << "\n";
  for (int i = 0; i < (int)casks.size(); ++i)
    f << "cask " << i << " " << int(casks[i].item) << " " << casks[i].startDay << "\n";
  for (int i = 0; i < (int)farm.size(); ++i) {
    const auto& t = farm[i];
    f << "farm " << i << " " << int(t.tilled) << " " << int(t.watered) << " " << int(t.crop) << " "
      << t.stage << " " << int(t.fertilized) << " " << int(t.sprinkler) << " " << int(t.fertTier)
      << " " << int(t.sprinklerTier) << " " << int(t.giant) << "\n";
    f << "farmx " << i << " " << int(t.quality) << " " << int(t.speedGro) << "\n";
  }
  for (int i = 0; i < (int)ghFarm.size(); ++i) {
    const auto& t = ghFarm[i];
    f << "gh " << i << " " << int(t.tilled) << " " << int(t.watered) << " " << int(t.crop) << " "
      << t.stage << " " << int(t.fertilized) << " " << int(t.sprinkler) << "\n";
  }
  for (int i = 0; i < (int)quests.size(); ++i) {
    const auto& q = quests[i];
    f << "quest " << i << " " << int(q.kind) << " " << int(q.from) << " " << int(q.talkTo) << " "
      << int(q.item) << " " << q.qty << " " << q.reward << " " << int(q.accepted) << " "
      << int(q.completed) << "\n";
  }
  f << "scene " << int(scene) << " " << overworldPos.x << " " << overworldPos.y << " " << hotbarSel
    << "\n";
  f << "sit " << int(sitting) << "\n";
  for (int i = 0; i < kBundleCount; ++i) {
    const auto& b = bundles[i];
    f << "bundle " << i << " " << int(b.done) << " " << b.have[0] << " " << b.have[1] << " "
      << b.have[2] << "\n";
  }
  for (int i = 0; i < museumN; ++i) f << "museum " << int(museum[i]) << "\n";
  for (int i = 0; i < (int)coopAnimals.size(); ++i)
    f << "coop " << i << " " << int(coopAnimals[i].kind) << " " << int(coopAnimals[i].fed) << " "
      << int(coopAnimals[i].produceReady) << "\n";
  for (int i = 0; i < (int)barnAnimals.size(); ++i)
    f << "barn " << i << " " << int(barnAnimals[i].kind) << " " << int(barnAnimals[i].fed) << " "
      << int(barnAnimals[i].produceReady) << "\n";
  for (int i = 0; i < (int)bin.size(); ++i) {
    const auto& s = bin[i];
    if (s.count > 0) f << "bin " << i << " " << int(s.id) << " " << s.count << " " << s.day << "\n";
  }
  f << "play8 " << walnuts << " " << int(farmLayout) << " " << luckToday << " " << grandpaCandles
    << " " << weddingOn << " " << childCount << " " << legendCaught << " " << achBits << " "
    << flags2 << " " << jojaBought << " " << int(mineKind) << " " << mineElevator << " "
    << appearance << " " << int(autoCollect) << "\n";

  // Scalar state which was added after the v8 save schema.
  f << "player9 " << player.x << " " << player.y << " " << facing << " " << fatigue << " "
    << stamina << " " << hp << " " << hpMax << " " << int(hasBoat) << " " << int(inBoat) << " "
    << int(sitting) << " " << int(moving) << " " << int(coopOn) << " " << coopPos.x << " "
    << coopPos.y << " " << coopFacing << " " << int(coopMoving) << "\n";
  f << "state9 " << shopVisitsWinter << " " << winterUniqueVisitors << " " << birdDaysLeft << " "
    << diaryCount << " " << qiangBuildDay << " " << int(strangePlantGrown) << " " << lastLowSpawnDay
    << " " << lastHighSpawnDay << " " << shellDigsToday << " " << sandDigsToday << " "
    << int(spouseId) << " " << int(datingId) << " " << marriedDays << " " << mineFloor << " "
    << lastPetDay << " " << petHearts << " " << houseLevel << " " << storyStage << " "
    << int(pondFish) << " " << int(pondRoe) << " " << int(scarecrowOnFarm) << " "
    << int(hutchCritter) << " " << int(hutchReady) << " " << skillResets << " " << walnuts << " "
    << grandpaCandles << " " << weddingOn << " " << childCount << " " << legendCaught << " "
    << achBits << " " << flags2 << " " << int(farmLayout) << " " << int(mineKind) << " "
    << mineElevator << " " << int(autoCollect) << " " << jojaBought << " " << int(movieGuest)
    << " " << movieDay << " " << secretEvent << " " << appearance << " " << hiveN << " "
    << int(hiveHasFlower) << " " << mushroomCaveDay << " " << int(lastFish) << " "
    << int(lastFishQuality) << " " << int(lastFishTreasure) << " " << int(lastFishTrash) << " "
    << desertVisits << " " << qiQuests << " " << furnitureOwned << " " << wallpaper << " "
    << floorStyle << " " << int(lavaWet) << " " << forgeUses << " " << festLootDay << " "
    << int(fenceOk) << " " << int(foodBuff) << " " << foodBuffDays << "\n";
  f << "state9b " << cookLearned << " " << cookLearnedHi << " " << fishGameId << " "
    << fishGameBar << " " << fishGameProg << " " << fishPos << " " << int(pendingHeartNpc) << "\n";
  f << "equip9 " << int(rings[0]) << " " << int(rings[1]) << " " << int(shoes) << " "
    << int(weaponEq) << "\n";
  f << "pending9 " << std::quoted(pendingHeart) << "\n";
  f << "pending_heart11 " << int(pendingHeartKind) << " " << pendingHeartThreshold << " " << pendingHeartRevision << "\n";
  f << "legacy_heart_archive11 " << int(hasLegacyHeartArchive) << " " << int(legacyHeartArchiveNpc) << " " << std::quoted(legacyHeartArchiveText) << "\n";
  for (int i = 0; i < 3; ++i)
    f << "heart_content11 " << int(kDedicatedHeartNpcs[i]) << " 1 " << int(dedicatedHeartDelivered[i]) << "\n";

  // Preserve exact inventory/bin slots (the legacy records intentionally use
  // AddItem for older saves, while these records restore slot identity).
  for (int i = 0; i < (int)inv.size(); ++i) {
    const auto& s = inv[i];
    f << "invx9 " << i << " " << int(s.id) << " " << s.count << " " << s.day << " "
      << int(s.quality) << "\n";
  }
  for (int i = 0; i < (int)bin.size(); ++i) {
    const auto& s = bin[i];
    f << "binx9 " << i << " " << int(s.id) << " " << s.count << " " << s.day << " "
      << int(s.quality) << "\n";
  }

  for (int i = 0; i < (int)plots.size(); ++i)
    f << "plotx9 " << i << " " << int(plots[i].kind) << " " << plots[i].pos.x << " "
      << plots[i].pos.y << " " << plots[i].lastTendDay << "\n";
  for (const auto& n : npcs)
    f << "npcx9 " << int(n.id) << " " << n.pos.x << " " << n.pos.y << " " << n.giftsThisWeek
      << " " << n.giftWeek << "\n";

  for (int i = 0; i < (int)ghFarm.size(); ++i) {
    const auto& t = ghFarm[i];
    f << "ghx9 " << i << " " << int(t.fertTier) << " " << int(t.sprinklerTier) << " "
      << int(t.quality) << " " << int(t.giant) << " " << int(t.speedGro) << "\n";
  }
  for (int i = 0; i < (int)islandFarm.size(); ++i) {
    const auto& t = islandFarm[i];
    f << "island9 " << i << " " << int(t.tilled) << " " << int(t.watered) << " "
      << int(t.fertilized) << " " << int(t.sprinkler) << " " << int(t.crop) << " " << t.stage
      << " " << int(t.fertTier) << " " << int(t.sprinklerTier) << " " << int(t.quality) << " "
      << int(t.giant) << " " << int(t.speedGro) << "\n";
  }

  // A count is required even for an empty collection: otherwise Load() would
  // keep the defaults created by Init() and silently resurrect removed state.
  f << "collections9 " << machines.size() << " " << coopAnimals.size() << " "
    << barnAnimals.size() << " " << mineRocks.size() << " " << mineMobs.size() << " "
    << fruitTrees.size() << " " << chests.size() << "\n";
  for (int i = 0; i < (int)machines.size(); ++i) {
    const auto& m = machines[i];
    f << "machine9 " << i << " " << int(m.kind) << " " << m.pos.x << " " << m.pos.y << " "
      << int(m.input) << " " << int(m.output) << " " << m.startDay << " " << m.readyDay << "\n";
  }
  for (int area = 0; area < 2; ++area) {
    const auto& animals = area == 0 ? coopAnimals : barnAnimals;
    for (int i = 0; i < (int)animals.size(); ++i) {
      const auto& a = animals[i];
      f << "animal9 " << area << " " << i << " " << int(a.kind) << " " << a.pos.x << " "
        << a.pos.y << " " << int(a.fed) << " " << int(a.produceReady) << " " << a.mood << " "
        << int(a.petted) << " " << int(a.outside) << " " << int(a.incubating) << " "
        << a.incubateDays << "\n";
    }
  }
  for (int i = 0; i < (int)mineRocks.size(); ++i) {
    const auto& r = mineRocks[i];
    f << "minerock9 " << i << " " << r.pos.x << " " << r.pos.y << " " << int(r.broken) << " "
      << int(r.drop) << "\n";
  }
  for (int i = 0; i < (int)mineMobs.size(); ++i) {
    const auto& m = mineMobs[i];
    f << "minemob9 " << i << " " << m.pos.x << " " << m.pos.y << " " << m.hp << " "
      << int(m.dead) << " " << int(m.kind) << "\n";
    f << "mineai10 " << i << " " << m.home.x << " " << m.home.y << " "
      << m.attackTarget.x << " " << m.attackTarget.y << " " << m.maxHp << " "
      << m.phase << " " << m.cooldown << " " << m.windup << " " << m.fleeTime << " "
      << int(m.fleeChecked) << " " << int(m.fleeing) << " " << int(m.fled) << "\n";
  }

  for (int i = 0; i < (int)fruitTrees.size(); ++i) {
    const auto& t = fruitTrees[i];
    f << "tree9 " << i << " " << t.pos.x << " " << t.pos.y << " " << t.stage << " "
      << int(t.tapped) << " " << int(t.harvested) << " " << int(t.blocked) << " "
      << int(t.sapKind) << "\n";
    f << "tree_sap11 " << i << " " << t.sapReadyAbsDay << "\n";
  }
  for (int i = 0; i < (int)chests.size(); ++i) {
    const auto& c = chests[i];
    f << "chest9 " << i << " " << int(c.scene) << " " << c.pos.x << " " << c.pos.y << "\n";
    for (int j = 0; j < (int)c.slots.size(); ++j) {
      const auto& s = c.slots[j];
      f << "chestslot9 " << i << " " << j << " " << int(s.id) << " " << s.count << " "
        << s.day << " " << int(s.quality) << "\n";
    }
  }
  for (int i = 0; i < kBundleCount; ++i) {
    const auto& b = bundles[i];
    f << "bundlex9 " << i << " " << int(b.need[0]) << " " << int(b.need[1]) << " "
      << int(b.need[2]) << "\n";
  }
  f << "books9";
  for (uint8_t v : lostBooks) f << " " << int(v);
  f << "\nnotes9";
  for (uint8_t v : secretNotes) f << " " << int(v);
  f << "\nminestory10 " << mineStorySeen << " " << mineAttackCooldown << "\nend9\n";
  return f.good() && WriteSaveAtomically(path, f.str());
}

bool World::Load(const std::string& path, LayoutLoadReport* report) {
  LayoutLoadReport local;
  if(!report)report=&local;
  *report=LayoutLoadReport{};
  World loaded;
  if (!loaded.LoadInPlace(path,report)) return false;
  *this = std::move(loaded);
  return true;
}

bool World::LoadInPlace(const std::string& path, LayoutLoadReport* report) {
  LayoutLoadReport local;
  if (!report) report = &local;
  *report = LayoutLoadReport{};
  std::ifstream f(path, std::ios::binary | std::ios::ate);
  if (!f) return false;
  std::string data;
  const std::streamoff fileSize = f.tellg();
  if (fileSize >= 0) {
    data.resize(static_cast<size_t>(fileSize));
    f.seekg(0, std::ios::beg);
    if (fileSize > 0 && !f.read(data.data(), fileSize)) return false;
  } else {
    f.clear();
    f.seekg(0, std::ios::beg);
    data.assign(std::istreambuf_iterator<char>(f), std::istreambuf_iterator<char>());
    if (f.bad()) return false;
  }

  SpanBuf inBuf(data.data(), data.size());
  std::istream in(&inBuf);
  std::string tag;
  int ver = 0;
  in >> tag >> ver;
  if (!in || tag != "CHAOjian" || ver < 1) return false;
  report->sourceVersion = ver;
  if (ver > 12) { report->code = LayoutLoadCode::UnsupportedVersion; return false; }
  LayoutId sourceLayout = LayoutId::Legacy;
  bool hasLayout = false;
  uint64_t loadedSeed = 1;
  bool quoted = false, escaped = false;
  { // Track quoted records across line breaks; story text is never metadata.
    const std::string_view all(data);
    size_t pos = 0;
    while (pos < all.size()) {
      const size_t nl = all.find('\n', pos);
      const std::string_view line =
          (nl == std::string_view::npos) ? all.substr(pos) : all.substr(pos, nl - pos);
      pos = (nl == std::string_view::npos) ? all.size() : nl + 1;
      if (!quoted) {
        size_t s = 0;
        while (s < line.size() && (line[s] == ' ' || line[s] == '\t' || line[s] == '\r' ||
                                   line[s] == '\v' || line[s] == '\f'))
          ++s;
        size_t e = s;
        while (e < line.size() && line[e] != ' ' && line[e] != '\t' && line[e] != '\r' &&
               line[e] != '\v' && line[e] != '\f')
          ++e;
        const std::string_view key = line.substr(s, e - s);
        if (key == "layout_id") {
          SpanBuf rowBuf(line.data() + e, line.size() - e);
          std::istream row(&rowBuf);
          int raw = 0;
          std::string extra;
          if (ver != 12 || hasLayout || !(row >> raw) || (row >> extra)) return false;
          if (!KnownLayoutId(raw)) { report->code = LayoutLoadCode::UnknownLayout; return false; }
          hasLayout = true;
          sourceLayout = static_cast<LayoutId>(raw);
        } else if (key == "seed") {
          SpanBuf rowBuf(line.data() + e, line.size() - e);
          std::istream row(&rowBuf);
          if (!(row >> loadedSeed)) return false;
        }
      }
      for (char ch : line) {
        if (escaped) { escaped = false; continue; }
        if (quoted && ch == '\\') { escaped = true; continue; }
        if (ch == '"') quoted = !quoted;
      }
      // std::quoted escapes only the following byte, including a newline.
      escaped = false;
    }
  }
  if (ver == 12 && !hasLayout) return false;
  report->sourceLayout = sourceLayout;

  if (ver >= 9) {
    InitBaseForLoad(loadedSeed, sourceLayout);
  } else {
    InitForLayout(loadedSeed, sourceLayout);
    for (auto& s : inv) s = InvSlot{};
    money = 0;
    flags = 0;
    forageCount = 0;
    toasts.clear();
    thought.clear();
  }

  bool sawRock = false;
  bool sawBubble = false;
  bool sawDrift = false;
  bool sawMachine9 = false;
  bool sawAnimal9[2] = {false, false};
  bool sawMineRock9 = false;
  bool sawMineMob9 = false;
  bool sawMineStory10 = false;
  std::vector<bool> seenMineAi10;
  bool sawTree9 = false;
  bool sawChest9 = false;
  bool sawCollections9 = false;
  bool sawEnd9 = false;
  bool sawSeed9 = false;
  bool sawYear9 = false;
  bool sawMoney9 = false;
  bool sawScene9 = false;
  bool sawPlayer9 = false;
  bool sawState9 = false;
  bool sawState9b = false;
  bool sawEquip9 = false;
  bool sawPending9 = false;
  bool sawBooks9 = false;
  bool sawNotes9 = false;
  bool sawPending11 = false, sawArchive11 = false;
  std::array<bool, 3> seenHeart11{};
  std::vector<bool> seenSap11;
  std::vector<bool> seenMachineRecords9;
  std::vector<bool> seenCoopRecords9;
  std::vector<bool> seenBarnRecords9;
  std::vector<bool> seenMineRockRecords9;
  std::vector<bool> seenMineMobRecords9;
  std::vector<bool> seenTreeRecords9;
  std::vector<bool> seenChestRecords9;
  std::array<bool, static_cast<size_t>(NpcId::COUNT)> sawNpcPos9{};
  std::array<bool, static_cast<size_t>(ItemId::COUNT)> seenMuseum{};
  std::string k;
  bool parsedLayout = false;
  while (in >> k) {
    if (ver >= 9 && sawEnd9) return false;
    bool handled = true;
    switch (k[0]) {
      case 'a':
        if (k == "animal9") {
          int area = 0, i = -1, kind = 0, fed = 0, prod = 0, mood = 50, petted = 0, outside = 0;
          int incubating = 0, days = 0;
          float x = 0, y = 0;
          in >> area >> i >> kind >> x >> y >> fed >> prod >> mood >> petted >> outside >> incubating >> days;
          if (!in || area < 0 || area >= 2 || !SavedCollectionIndex(i) ||
              !SavedRange(kind, 0, int(AnimalKind::Dinosaur)) || !SavedRange(fed, 0, 1) ||
              !SavedRange(prod, 0, 1) || !SavedRange(petted, 0, 1) ||
              !SavedRange(outside, 0, 1) || !SavedRange(incubating, 0, 1)) return false;
          if (ver >= 9) {
            if (!sawCollections9) return false;
            auto& seen = area == 0 ? seenCoopRecords9 : seenBarnRecords9;
            if (i >= (int)seen.size() || seen[i]) return false;
            seen[i] = true;
          }
          if (!sawAnimal9[area]) {
            (area == 0 ? coopAnimals : barnAnimals).clear();
            sawAnimal9[area] = true;
          }
          auto& animals = area == 0 ? coopAnimals : barnAnimals;
          if (sawCollections9 && i >= (int)animals.size()) return false;
          if (i >= (int)animals.size()) animals.resize(i + 1);
          auto& a = animals[i];
          a.kind = static_cast<AnimalKind>(kind);
          a.pos = {x, y};
          a.fed = fed != 0;
          a.produceReady = prod != 0;
          a.mood = mood;
          a.petted = petted != 0;
          a.outside = outside != 0;
          a.incubating = incubating != 0;
          a.incubateDays = days;
        } else {
          handled = false;
        }
        break;
      case 'b':
        if (k == "binx9") {
          int i = -1, id = 0, q = 0;
          InvSlot s;
          in >> i >> id >> s.count >> s.day >> q;
          if (!in || i < 0 || i >= (int)bin.size() || !SavedSlot(id, s.count, s.day, q)) return false;
          s.id = static_cast<ItemId>(id);
          s.quality = static_cast<uint8_t>(q);
          bin[i] = s;
        } else if (k == "bin") {
          int i = 0, id = 0, c = 0, d = 0;
          in >> i >> id >> c >> d;
          if (!in || i < 0 || i >= (int)bin.size() || !SavedSlot(id, c, d, 0)) return false;
          bin[i] = {static_cast<ItemId>(id), c, d};
        } else if (k == "bundle") {
          int i = 0, done = 0, a = 0, b = 0, c = 0;
          in >> i >> done >> a >> b >> c;
          if (!in || !SavedRange(i, 0, kBundleCount - 1) || a < 0 || b < 0 || c < 0) return false;
          bundles[i].done = done != 0;
          bundles[i].have[0] = a;
          bundles[i].have[1] = b;
          bundles[i].have[2] = c;
        } else if (k == "bundlex9") {
          int i = -1, a = 0, b = 0, c = 0;
          in >> i >> a >> b >> c;
          if (!in || !SavedRange(i, 0, kBundleCount - 1) || !SavedItem(a) || !SavedItem(b) || !SavedItem(c))
            return false;
          bundles[i].need[0] = static_cast<ItemId>(a);
          bundles[i].need[1] = static_cast<ItemId>(b);
          bundles[i].need[2] = static_cast<ItemId>(c);
        } else if (k == "barn") {
          int i = 0, kind = 0, fed = 0, prod = 0;
          in >> i >> kind >> fed >> prod;
          if (!in || !SavedCollectionIndex(i) || !SavedRange(kind, 0, int(AnimalKind::Dinosaur)))
            return false;
          if (i >= 0 && i < (int)barnAnimals.size()) {
            barnAnimals[i].kind = static_cast<AnimalKind>(kind);
            barnAnimals[i].fed = fed != 0;
            barnAnimals[i].produceReady = prod != 0;
          }
        } else if (k == "bubble") {
          if (!sawBubble) {
            bubbles.clear();
            sawBubble = true;
          }
          int dug = 0;
          float x = 0.f, y = 0.f;
          in >> dug >> x >> y;
          if (!in || bubbles.size() >= kMaxSavedCollectionItems) return false;
          bubbles.push_back(Bubble{{x, y}, dug != 0});
        } else if (k == "books9") {
          if (ver >= 9 && sawBooks9) return false;
          for (int i = 0; i < (int)lostBooks.size(); ++i) {
            int v = 0;
            in >> v;
            if (!in || !SavedRange(v, 0, 1)) return false;
            lostBooks[i] = static_cast<uint8_t>(v);
          }
          if (in) sawBooks9 = true;
        } else {
          handled = false;
        }
        break;
      case 'c':
        if (k == "chestslot9") {
          int ci = -1, si = -1, id = 0, q = 0;
          InvSlot s;
          in >> ci >> si >> id >> s.count >> s.day >> q;
          s.id = static_cast<ItemId>(id);
          s.quality = static_cast<uint8_t>(q);
          if (!in || !SavedSlot(id, s.count, s.day, q) || ci < 0 || ci >= (int)chests.size() || si < 0 ||
              si >= (int)chests[ci].slots.size())
            return false;
          chests[ci].slots[si] = s;
        } else if (k == "chest9") {
          int i = -1, sc = 0;
          float x = 0, y = 0;
          in >> i >> sc >> x >> y;
          if (!in || !SavedCollectionIndex(i) || !SavedRange(sc, 0, int(Scene::Quarry))) return false;
          if (ver >= 9) {
            if (!sawCollections9 || i >= (int)chests.size() || seenChestRecords9[i]) return false;
            seenChestRecords9[i] = true;
          }
          if (!sawChest9) {
            chests.clear();
            sawChest9 = true;
          }
          if (i >= (int)chests.size()) chests.resize(i + 1);
          chests[i].scene = static_cast<Scene>(sc);
          chests[i].pos = {x, y};
        } else if (k == "coop") {
          int i = 0, kind = 0, fed = 0, prod = 0;
          in >> i >> kind >> fed >> prod;
          if (!in || !SavedCollectionIndex(i) || !SavedRange(kind, 0, int(AnimalKind::Dinosaur)))
            return false;
          if (i >= 0 && i < (int)coopAnimals.size()) {
            coopAnimals[i].kind = static_cast<AnimalKind>(kind);
            coopAnimals[i].fed = fed != 0;
            coopAnimals[i].produceReady = prod != 0;
          }
        } else if (k == "cask") {
          int i = 0, itm = 0, sd = 0;
          in >> i >> itm >> sd;
          if (!in || i < 0 || i >= (int)casks.size() || !SavedItem(itm)) return false;
          casks[i].item = static_cast<ItemId>(itm);
          casks[i].startDay = sd;
        } else if (k == "collections9") {
          if (ver >= 9 && sawCollections9) return false;
          int machineN = 0, coopN = 0, barnN = 0, rockN = 0, mobN = 0, treeN = 0, chestN = 0;
          in >> machineN >> coopN >> barnN >> rockN >> mobN >> treeN >> chestN;
          const auto validCount = [](int n) { return n >= 0 && n <= kMaxSavedCollectionItems; };
          if (!in || !validCount(machineN) || !validCount(coopN) || !validCount(barnN) ||
              !validCount(rockN) || !validCount(mobN) || !validCount(treeN) ||
              !validCount(chestN))
            return false;
          sawCollections9 = true;
          machines.clear();
          machines.resize(static_cast<size_t>(machineN));
          coopAnimals.clear();
          coopAnimals.resize(static_cast<size_t>(coopN));
          barnAnimals.clear();
          barnAnimals.resize(static_cast<size_t>(barnN));
          mineRocks.clear();
          mineRocks.resize(static_cast<size_t>(rockN));
          mineMobs.clear();
          mineMobs.resize(static_cast<size_t>(mobN));
          fruitTrees.clear();
          fruitTrees.resize(static_cast<size_t>(treeN));
          chests.clear();
          chests.resize(static_cast<size_t>(chestN));
          seenMachineRecords9.assign(static_cast<size_t>(machineN), false);
          seenCoopRecords9.assign(static_cast<size_t>(coopN), false);
          seenBarnRecords9.assign(static_cast<size_t>(barnN), false);
          seenMineRockRecords9.assign(static_cast<size_t>(rockN), false);
          seenMineMobRecords9.assign(static_cast<size_t>(mobN), false);
          seenMineAi10.assign(static_cast<size_t>(mobN), false);
          seenSap11.assign(static_cast<size_t>(treeN), false);
          seenTreeRecords9.assign(static_cast<size_t>(treeN), false);
          seenChestRecords9.assign(static_cast<size_t>(chestN), false);
          // The element records below must not clear these pre-sized vectors on
          // their first row.  v8 files have no count record and retain old logic.
          sawMachine9 = true;
          sawAnimal9[0] = sawAnimal9[1] = true;
          sawMineRock9 = true;
          sawMineMob9 = true;
          sawTree9 = true;
          sawChest9 = true;
        } else {
          handled = false;
        }
        break;
      case 'd':
        if (k == "drift") {
          if (!sawDrift) {
            drift.clear();
            sawDrift = true;
          }
          int item = 0, taken = 0;
          float x = 0.f, y = 0.f;
          in >> item >> taken >> x >> y;
          if (!in || !SavedItem(item) || drift.size() >= kMaxSavedCollectionItems) return false;
          drift.push_back(DriftBit{{x, y}, static_cast<ItemId>(item), taken != 0});
        } else {
          handled = false;
        }
        break;
      case 'e':
        if (k == "end9") {
          sawEnd9 = true;
        } else if (k == "equip9") {
          if (ver >= 9 && sawEquip9) return false;
          int r0 = 0, r1 = 0, sh = 0, we = 0;
          in >> r0 >> r1 >> sh >> we;
          if (!in || !SavedItem(r0) || !SavedItem(r1) || !SavedItem(sh) || !SavedItem(we)) return false;
          rings[0] = static_cast<ItemId>(r0);
          rings[1] = static_cast<ItemId>(r1);
          shoes = static_cast<ItemId>(sh);
          weaponEq = static_cast<ItemId>(we);
          if (in) sawEquip9 = true;
        } else {
          handled = false;
        }
        break;
      case 'f':
        if (k == "farm") {
          int i = 0, tilled = 0, watered = 0, crop = 0, stage = 0;
          in >> i >> tilled >> watered >> crop >> stage;
          int fert = 0, spk = 0;
          in >> fert >> spk;
          int ft = 0, st = 0, gi = 0;
          if (ver >= 8) in >> ft >> st >> gi;
          if (!in || i < 0 || i >= (int)farm.size() || !SavedRange(crop, 0, int(CropId::COUNT) - 1) ||
              !SavedRange(ft, 0, 4) || !SavedRange(st, 0, 3)) return false;
          farm[i].tilled = tilled != 0;
          farm[i].watered = watered != 0;
          farm[i].crop = static_cast<CropId>(crop);
          farm[i].stage = stage;
          farm[i].fertilized = fert != 0;
          farm[i].sprinkler = spk != 0;
          farm[i].fertTier = static_cast<uint8_t>(ft);
          farm[i].sprinklerTier = static_cast<uint8_t>(st);
          farm[i].giant = gi != 0;
        } else if (k == "farmx") {
          int i = 0, q = 0, sg = 0;
          in >> i >> q >> sg;
          if (!in || i < 0 || i >= (int)farm.size() || !SavedRange(q, 0, 3)) return false;
          farm[i].quality = static_cast<uint8_t>(q);
          farm[i].speedGro = sg != 0;
        } else if (k == "forage") {
          in >> forageCount >> tag >> diaryCount >> tag >> birdDaysLeft >> tag >> qiangBuildDay >> tag >>
              strangePlantGrown;
        } else {
          handled = false;
        }
        break;
      case 'g':
        if (k == "gh") {
          int i = -1, tilled = 0, watered = 0, crop = 0, stage = 0, fert = 0, spk = 0;
          in >> i >> tilled >> watered >> crop >> stage >> fert >> spk;
          if (!in || i < 0 || i >= (int)ghFarm.size() || !SavedRange(crop, 0, int(CropId::COUNT) - 1))
            return false;
          ghFarm[i].tilled = tilled != 0;
          ghFarm[i].watered = watered != 0;
          ghFarm[i].crop = static_cast<CropId>(crop);
          ghFarm[i].stage = stage;
          ghFarm[i].fertilized = fert != 0;
          ghFarm[i].sprinkler = spk != 0;
        } else if (k == "ghx9") {
          int i = -1, ft = 0, st = 0, q = 0, giant = 0, speed = 0;
          in >> i >> ft >> st >> q >> giant >> speed;
          if (!in || i < 0 || i >= (int)ghFarm.size() || !SavedRange(ft, 0, 4) ||
              !SavedRange(st, 0, 3) || !SavedRange(q, 0, 3)) return false;
          ghFarm[i].fertTier = static_cast<uint8_t>(ft);
          ghFarm[i].sprinklerTier = static_cast<uint8_t>(st);
          ghFarm[i].quality = static_cast<uint8_t>(q);
          ghFarm[i].giant = giant != 0;
          ghFarm[i].speedGro = speed != 0;
        } else {
          handled = false;
        }
        break;
      case 'h':
        if (ver >= 11 && k == "heart_content11") {
          int npc = -1, revision = -1, mask = -1;
          in >> npc >> revision >> mask;
          const int index = SavedNpc(npc) ? DedicatedHeartIndex(static_cast<NpcId>(npc)) : -1;
          if (!in || index < 0 || seenHeart11[index] || revision != 1 ||
              !SavedRange(mask, 0, 63) || !FinishSave11Record(in)) return false;
          seenHeart11[index] = true;
          dedicatedHeartDelivered[index] = uint8_t(mask);
        } else {
          handled = false;
        }
        break;
      case 'i':
        if (k == "invx9") {
          int i = -1, id = 0, q = 0;
          InvSlot s;
          in >> i >> id >> s.count >> s.day >> q;
          if (!in || i < 0 || i >= (int)inv.size() || !SavedSlot(id, s.count, s.day, q)) return false;
          s.id = static_cast<ItemId>(id);
          s.quality = static_cast<uint8_t>(q);
          inv[i] = s;
        } else if (k == "island9") {
          int i = -1, tilled = 0, watered = 0, fertilized = 0, sprinkler = 0, crop = 0, stage = 0;
          int ft = 0, st = 0, q = 0, giant = 0, speed = 0;
          in >> i >> tilled >> watered >> fertilized >> sprinkler >> crop >> stage >> ft >> st >> q >> giant >> speed;
          if (!in || i < 0 || i >= (int)islandFarm.size() || !SavedRange(crop, 0, int(CropId::COUNT) - 1) ||
              !SavedRange(ft, 0, 4) || !SavedRange(st, 0, 3) || !SavedRange(q, 0, 3)) return false;
          auto& t = islandFarm[i];
          t.tilled = tilled != 0;
          t.watered = watered != 0;
          t.fertilized = fertilized != 0;
          t.sprinkler = sprinkler != 0;
          t.crop = static_cast<CropId>(crop);
          t.stage = stage;
          t.fertTier = static_cast<uint8_t>(ft);
          t.sprinklerTier = static_cast<uint8_t>(st);
          t.quality = static_cast<uint8_t>(q);
          t.giant = giant != 0;
          t.speedGro = speed != 0;
        } else if (k == "inv") {
          int id = 0, c = 0, d = 0;
          in >> id >> c >> d;
          int q = 0;
          if (ver >= 8) in >> q;
          if (!in || !SavedSlot(id, c, d, q)) return false;
          AddItem(static_cast<ItemId>(id), c, d, static_cast<uint8_t>(q));
        } else {
          handled = false;
        }
        break;
      case 'l':
        if (k == "layout_id") {
          int raw = 0;
          in >> raw;
          if (ver != 12 || parsedLayout || !in || raw != int(sourceLayout) || !FinishSave11Record(in)) return false;
          parsedLayout = true;
        } else if (ver >= 11 && k == "legacy_heart_archive11") {
          int present = -1, npc = -1;
          in >> present >> npc >> std::ws;
          if (in.peek() != '"') return false;
          in >> std::quoted(legacyHeartArchiveText);
          if (!in || sawArchive11 || !SavedRange(present, 0, 1) || !SavedNpc(npc) ||
              !FinishSave11Record(in)) return false;
          hasLegacyHeartArchive = present != 0;
          legacyHeartArchiveNpc = static_cast<NpcId>(npc);
          sawArchive11 = true;
        } else if (k == "life") {
          int sp = (int)NpcId::COUNT;
          in >> stamina >> sp;
          if (!in || !SavedNpc(sp)) return false;
          spouseId = static_cast<NpcId>(sp);
          float h = kHpMax, hm = kHpMax;
          int md = 0, mf = 0, ph = 0, lpd = -1, pf = 0, pr = 0, sc = 0, mn = 0;
          in >> h >> hm >> md >> mf >> ph >> lpd >> pf >> pr >> sc >> mn;
          if (in) {
            if (!SavedItem(pf)) return false;
            hp = h;
            hpMax = hm;
            marriedDays = md;
            mineFloor = mf;
            petHearts = ph;
            lastPetDay = lpd;
            pondFish = static_cast<ItemId>(pf);
            pondRoe = pr != 0;
            scarecrowOnFarm = sc != 0;
            (void)mn;
          }
        } else {
          handled = false;
        }
        break;
      case 'm':
        if (k == "museum") {
          int id = 0;
          in >> id;
          if (!in || !SavedItem(id) || !IsMuseumSpecimen(static_cast<ItemId>(id)) ||
              museumN >= kMuseumSlots || seenMuseum[static_cast<size_t>(id)])
            return false;
          seenMuseum[static_cast<size_t>(id)] = true;
          museum[museumN++] = static_cast<ItemId>(id);
        } else if (k == "machine9") {
          int i = -1, kind = 0, input = 0, output = 0, start = -1, ready = -1;
          float x = 0, y = 0;
          in >> i >> kind >> x >> y >> input >> output >> start >> ready;
          if (!in || !SavedCollectionIndex(i) || !SavedRange(kind, 0, int(MachineKind::Incubator)) ||
              !SavedItem(input) || !SavedItem(output)) return false;
          if (ver >= 9) {
            if (!sawCollections9 || i >= (int)machines.size() || seenMachineRecords9[i]) return false;
            seenMachineRecords9[i] = true;
          }
          if (!sawMachine9) {
            machines.clear();
            sawMachine9 = true;
          }
          if (i >= (int)machines.size()) machines.resize(i + 1);
          auto& m = machines[i];
          m.kind = static_cast<MachineKind>(kind);
          m.pos = {x, y};
          m.input = static_cast<ItemId>(input);
          m.output = static_cast<ItemId>(output);
          m.startDay = start;
          m.readyDay = ready;
        } else if (k == "minerock9") {
          int i = -1, broken = 0, drop = 0;
          float x = 0, y = 0;
          in >> i >> x >> y >> broken >> drop;
          if (!in || !SavedCollectionIndex(i) || !SavedItem(drop)) return false;
          if (ver >= 9) {
            if (!sawCollections9 || i >= (int)mineRocks.size() || seenMineRockRecords9[i]) return false;
            seenMineRockRecords9[i] = true;
          }
          if (!sawMineRock9) {
            mineRocks.clear();
            sawMineRock9 = true;
          }
          if (i >= (int)mineRocks.size()) mineRocks.resize(i + 1);
          mineRocks[i] = MineRock{{x, y}, broken != 0, static_cast<ItemId>(drop)};
        } else if (k == "minemob9") {
          int i = -1, dead = 0, kind = 0;
          float x = 0, y = 0, hpv = 0;
          in >> i >> x >> y >> hpv >> dead >> kind;
          if (!in || !SavedCollectionIndex(i) || !SavedRange(kind, 0, int(MobKind::Dragon)) ||
              !SavedRange(dead, 0, 1)) return false;
          if (ver >= 9) {
            if (!sawCollections9 || i >= (int)mineMobs.size() || seenMineMobRecords9[i]) return false;
            seenMineMobRecords9[i] = true;
          }
          if (!sawMineMob9) {
            mineMobs.clear();
            sawMineMob9 = true;
          }
          if (i >= (int)mineMobs.size()) mineMobs.resize(i + 1);
          mineMobs[i] = MineMob{{x, y}, hpv, dead != 0, static_cast<MobKind>(kind)};
        } else if (k == "mineai10") {
          int i = -1, checked = 0, fleeing = 0, fled = 0;
          MineMob state;
          in >> i >> state.home.x >> state.home.y >> state.attackTarget.x >> state.attackTarget.y
             >> state.maxHp >> state.phase >> state.cooldown >> state.windup >> state.fleeTime
             >> checked >> fleeing >> fled;
          if (ver < 10 || !in || !sawCollections9 || i < 0 || i >= (int)mineMobs.size() ||
              !seenMineMobRecords9[i] || seenMineAi10[i] || !SavedRange(checked, 0, 1) ||
              !SavedRange(fleeing, 0, 1) || !SavedRange(fled, 0, 1)) return false;
          auto& m = mineMobs[i];
          m.home = state.home; m.attackTarget = state.attackTarget; m.maxHp = state.maxHp;
          m.phase = state.phase; m.cooldown = state.cooldown; m.windup = state.windup;
          m.fleeTime = state.fleeTime; m.fleeChecked = checked != 0;
          m.fleeing = fleeing != 0; m.fled = fled != 0;
          seenMineAi10[i] = true;
        } else if (k == "minestory10") {
          if (ver < 10 || sawMineStory10) return false;
          in >> mineStorySeen >> mineAttackCooldown;
          sawMineStory10 = true;
        } else if (k == "money") {
          if (ver >= 9 && sawMoney9) return false;
          in >> money >> tag >> eco >> tag >> ecology >> tag >> flags;
          sawMoney9 = true;
        } else if (k == "meta") {
          int did = (int)NpcId::COUNT, hc = 0, hr = 0;
          in >> houseLevel >> storyStage >> did >> hc >> hr;
          if (!in || !SavedNpc(did) || !SavedItem(hc)) return false;
          datingId = static_cast<NpcId>(did);
          hutchCritter = static_cast<ItemId>(hc);
          hutchReady = hr != 0;
        } else {
          handled = false;
        }
        break;
      case 'n':
        if (k == "npcx9") {
          int id = -1, gifts = 0, week = -1;
          float x = 0, y = 0;
          in >> id >> x >> y >> gifts >> week;
          if (!in || !SavedRange(id, 0, int(NpcId::COUNT) - 1) || gifts < 0 || week < -1) return false;
          if (Npc* n = FindNpc(*this, static_cast<NpcId>(id))) {
            n->pos = {x, y};
            n->giftsThisWeek = gifts;
            n->giftWeek = week;
            sawNpcPos9[static_cast<size_t>(id)] = true;
          }
        } else if (k == "npc") {
          int id = 0, rel = 0, met = 0, last = 0;
          in >> id >> rel >> met >> last;
          int visiting = 0;
          if (ver >= 3) in >> visiting;
          int hs = 0;
          if (ver >= 7) in >> hs;
          if (!in || !SavedRange(id, 0, int(NpcId::COUNT) - 1) || !SavedRange(hs, 0, 63))
            return false;
          if (Npc* n = FindNpc(*this, static_cast<NpcId>(id))) {
            n->relation = rel;
            n->met = met;
            n->lastTalkDay = last;
            n->visitingShop = visiting != 0;
            n->heartSeen = static_cast<uint8_t>(hs);
          }
        } else if (k == "notes9") {
          if (ver >= 9 && sawNotes9) return false;
          for (int i = 0; i < (int)secretNotes.size(); ++i) {
            int v = 0;
            in >> v;
            if (!in || !SavedRange(v, 0, 1)) return false;
            secretNotes[i] = static_cast<uint8_t>(v);
          }
          if (in) sawNotes9 = true;
        } else {
          handled = false;
        }
        break;
      case 'p':
        if (k == "plot") {
          int i = 0, occ = 0, pd = 0, dirty = 0, ruined = 0, crop = 0;
          float g = 0.f;
          in >> i >> occ >> pd >> g >> dirty >> ruined >> crop;
          if (!in || i < 0 || i >= (int)plots.size() || !SavedItem(crop)) return false;
          plots[i].occupied = occ;
          plots[i].plantDay = pd;
          plots[i].growth = g;
          plots[i].dirtyDays = dirty;
          plots[i].ruined = ruined;
          plots[i].crop = static_cast<ItemId>(crop);
        } else if (k == "plotx9") {
          int i = -1, kind = 0;
          float x = 0, y = 0;
          int tend = 0;
          in >> i >> kind >> x >> y >> tend;
          if (!in || i < 0 || i >= (int)plots.size() || !SavedRange(kind, 0, int(PlotKind::Longline)))
            return false;
          plots[i].kind = static_cast<PlotKind>(kind);
          plots[i].pos = {x, y};
          plots[i].lastTendDay = tend;
        } else if (k == "player") {
          in >> player.x >> player.y >> tag >> fatigue >> tag >> hasBoat >> tag >> inBoat;
        } else if (k == "player9") {
          if (ver >= 9 && sawPlayer9) return false;
          int boat = 0, inboat = 0, sit = 0, move = 0, co = 0, cm = 0;
          in >> player.x >> player.y >> facing >> fatigue >> stamina >> hp >> hpMax >> boat >> inboat >> sit >>
              move >> co >> coopPos.x >> coopPos.y >> coopFacing >> cm;
          if (in) {
            hasBoat = boat != 0;
            inBoat = inboat != 0;
            sitting = sit != 0;
            moving = move != 0;
            coopOn = co != 0;
            coopMoving = cm != 0;
            sawPlayer9 = true;
          }
        } else if (k == "play8") {
          int layout = 0, mk = 0, ac = 0;
          in >> walnuts >> layout >> luckToday >> grandpaCandles >> weddingOn >> childCount >>
              legendCaught >> achBits >> flags2 >> jojaBought >> mk >> mineElevator >> appearance >> ac;
          if (!in || !SavedRange(layout, 0, int(FarmLayout::Beach)) ||
              !SavedRange(mk, 0, int(MineKind::Volcano))) return false;
          farmLayout = static_cast<FarmLayout>(layout);
          mineKind = static_cast<MineKind>(mk);
          autoCollect = ac != 0;
        } else if (k == "pending9") {
          if (ver >= 9 && sawPending9) return false;
          if (ver >= 11) {
            in >> std::ws;
            if (in.peek() != '"') return false;
          }
          in >> std::quoted(pendingHeart);
          if (in) sawPending9 = true;
        } else if (ver >= 11 && k == "pending_heart11") {
          int kind = -1;
          in >> kind >> pendingHeartThreshold >> pendingHeartRevision;
          if (!in || sawPending11 || !sawState9b || !sawPending9 || !SavedRange(kind, 0, 2) ||
              !FinishSave11Record(in)) return false;
          pendingHeartKind = static_cast<HeartPendingKind>(kind);
          sawPending11 = true;
        } else if (k == "prof5") {
          for (int i = 0; i < (int)SkillId::COUNT; ++i) {
            int v = 0;
            in >> v;
            if (!in || !SavedRange(v, 0, 2)) return false;
            skillProf5[i] = static_cast<uint8_t>(v);
          }
        } else if (k == "prof10") {
          for (int i = 0; i < (int)SkillId::COUNT; ++i) {
            int v = 0;
            in >> v;
            if (!in || !SavedRange(v, 0, 2)) return false;
            skillProf10[i] = static_cast<uint8_t>(v);
          }
        } else {
          handled = false;
        }
        break;
      case 'q':
        if (k == "quest") {
          int i = 0, kind = 0, from = 0, talkTo = 0, item = 0, qty = 0, reward = 0;
          int acc = 0, done = 0;
          in >> i >> kind >> from >> talkTo >> item >> qty >> reward >> acc >> done;
          if (!in || i < 0 || i >= (int)quests.size() || !SavedRange(kind, 0, int(QuestKind::COUNT) - 1) ||
              !SavedRange(from, 0, int(NpcId::COUNT) - 1) || !SavedRange(talkTo, 0, int(NpcId::COUNT) - 1) ||
              !SavedItem(item) || qty < 0 || reward < 0) return false;
          quests[i].kind = static_cast<QuestKind>(kind);
          quests[i].from = static_cast<NpcId>(from);
          quests[i].talkTo = static_cast<NpcId>(talkTo);
          quests[i].item = static_cast<ItemId>(item);
          quests[i].qty = qty;
          quests[i].reward = reward;
          quests[i].accepted = acc != 0;
          quests[i].completed = done != 0;
        } else {
          handled = false;
        }
        break;
      case 'r':
        if (k == "rock") {
          if (!sawRock) {
            rocks.clear();
            sawRock = true;
          }
          int flipped = 0, replaced = 0, looted = 0, hide = 0;
          float x = 0.f, y = 0.f;
          in >> flipped >> replaced >> looted >> hide >> x >> y;
          if (!in || !SavedItem(hide) || rocks.size() >= kMaxSavedCollectionItems) return false;
          Rock r;
          r.flipped = flipped != 0;
          r.replaced = replaced != 0;
          r.looted = looted != 0;
          r.hide = static_cast<ItemId>(hide);
          r.pos = {x, y};
          rocks.push_back(r);
        } else {
          handled = false;
        }
        break;
      case 's':
        if (k == "seed") {
          if (ver >= 9 && sawSeed9) return false;
          in >> seed;
          sawSeed9 = true;
        } else if (k == "scene") {
          if (ver >= 9 && sawScene9) return false;
          int sc = 0;
          in >> sc >> overworldPos.x >> overworldPos.y >> hotbarSel;
          if (!in || !SavedRange(sc, 0, int(Scene::Quarry))) return false;
          scene = static_cast<Scene>(sc);
          sawScene9 = true;
        } else if (k == "sit") {
          int s = 0;
          in >> s;
          sitting = s != 0;
        } else if (k == "skills") {
          for (int i = 0; i < (int)SkillId::COUNT; ++i) {
            int xp = 0, pr = 0;
            in >> xp >> pr;
            if (!in || xp < 0 || !SavedRange(pr, 0, 255)) return false;
            skillXp[i] = xp;
            skillProf[i] = static_cast<uint8_t>(pr);
          }
        } else if (k == "state9") {
          if (ver >= 9 && sawState9) return false;
          int strange = 0, spouse = (int)NpcId::COUNT, dating = (int)NpcId::COUNT, pond = 0;
          int roe = 0, scare = 0, hutch = 0, hready = 0, ac = 0, mg = (int)NpcId::COUNT;
          int hf = 0, lf = 0, lfq = 0, lft = 0, ltrash = 0, wet = 0, fence = 0, buff = 0;
          int layout = 0, mk = 0;
          uint32_t legends = 0;
          uint64_t achievements = 0, f2 = 0;
          in >> shopVisitsWinter >> winterUniqueVisitors >> birdDaysLeft >> diaryCount >> qiangBuildDay >> strange >>
              lastLowSpawnDay >> lastHighSpawnDay >> shellDigsToday >> sandDigsToday >> spouse >> dating >> marriedDays >>
              mineFloor >> lastPetDay >> petHearts >> houseLevel >> storyStage >> pond >> roe >> scare >> hutch >> hready >>
              skillResets >> walnuts >> grandpaCandles >> weddingOn >> childCount >> legends >> achievements >> f2 >> layout >> mk >>
              mineElevator >> ac >> jojaBought >> mg >> movieDay >> secretEvent >> appearance >> hiveN >> hf >> mushroomCaveDay >>
              lf >> lfq >> lft >> ltrash >> desertVisits >> qiQuests >> furnitureOwned >> wallpaper >> floorStyle >>
              wet >> forgeUses >> festLootDay >> fence >> buff >> foodBuffDays;
          if (in) {
            if (!SavedNpc(spouse) || !SavedNpc(dating) || !SavedNpc(mg) || !SavedItem(pond) ||
                !SavedItem(hutch) || !SavedItem(lf) || !SavedRange(lfq, 0, 3) ||
                !SavedRange(layout, 0, int(FarmLayout::Beach)) || !SavedRange(mk, 0, int(MineKind::Volcano)) ||
                !SavedRange(buff, 0, int(BuffId::COUNT) - 1)) return false;
            strangePlantGrown = strange != 0;
            spouseId = static_cast<NpcId>(spouse);
            datingId = static_cast<NpcId>(dating);
            pondFish = static_cast<ItemId>(pond);
            pondRoe = roe != 0;
            scarecrowOnFarm = scare != 0;
            hutchCritter = static_cast<ItemId>(hutch);
            hutchReady = hready != 0;
            legendCaught = legends;
            achBits = achievements;
            flags2 = f2;
            farmLayout = static_cast<FarmLayout>(layout);
            mineKind = static_cast<MineKind>(mk);
            autoCollect = ac != 0;
            movieGuest = static_cast<NpcId>(mg);
            hiveHasFlower = hf != 0;
            lastFish = static_cast<ItemId>(lf);
            lastFishQuality = static_cast<uint8_t>(ClampInt(lfq, 0, 3));
            lastFishTreasure = lft != 0;
            lastFishTrash = ltrash != 0;
            lavaWet = wet != 0;
            fenceOk = fence != 0;
            foodBuff = static_cast<BuffId>(buff);
            sawState9 = true;
          }
        } else if (k == "state9b") {
          if (ver >= 9 && sawState9b) return false;
          int ph = (int)NpcId::COUNT;
          in >> cookLearned >> cookLearnedHi >> fishGameId >> fishGameBar >> fishGameProg >> fishPos >> ph;
          if (in) {
            if (!SavedNpc(ph)) return false;
            pendingHeartNpc = static_cast<NpcId>(ph);
            sawState9b = true;
          }
        } else {
          handled = false;
        }
        break;
      case 't':
        if (k == "tree9") {
          int i = -1, stage = 0, tapped = 0, harvested = 0, blocked = 0, sap = 0;
          float x = 0, y = 0;
          in >> i >> x >> y >> stage >> tapped >> harvested >> blocked >> sap;
          if (!in || !SavedCollectionIndex(i) || !SavedItem(sap) ||
              !SavedRange(tapped, 0, 1) || !SavedRange(harvested, 0, 1) ||
              !SavedRange(blocked, 0, 1)) return false;
          if (ver >= 9) {
            if (!sawCollections9 || i >= (int)fruitTrees.size() || seenTreeRecords9[i]) return false;
            seenTreeRecords9[i] = true;
          }
          if (!sawTree9) {
            fruitTrees.clear();
            sawTree9 = true;
          }
          if (i >= (int)fruitTrees.size()) fruitTrees.resize(i + 1);
          fruitTrees[i] = FruitTree{{x, y}, stage, tapped != 0, harvested != 0, blocked != 0,
                                     static_cast<ItemId>(sap)};
        } else if (ver >= 11 && k == "tree_sap11") {
          int index = -1, ready = -2;
          in >> index >> ready;
          if (!in || !sawCollections9 || index < 0 || index >= int(fruitTrees.size()) ||
              !seenTreeRecords9[index] || seenSap11[index] || !FinishSave11Record(in)) return false;
          seenSap11[index] = true;
          fruitTrees[index].sapReadyAbsDay = ready;
        } else if (k == "tools") {
          for (int i = 0; i < (int)ToolId::COUNT; ++i) in >> toolTier[i];
        } else {
          handled = false;
        }
        break;
      case 'w':
        if (k == "world") {
          int open = 0;
          in >> open >> lastVisitorMinute >> lastLowSpawnDay >> lastHighSpawnDay >> wineJarsLeft >>
              sandDigsToday >> shellDigsToday >> winterVisitorMask >> winterUniqueVisitors >>
              shopVisitsWinter;
          shopOpenToday = open != 0;
        } else {
          handled = false;
        }
        break;
      case 'y':
        if (k == "year") {
          if (ver >= 9 && sawYear9) return false;
          in >> clock.year >> tag >> clock.day >> tag >> clock.minute;
          if (!in || !SavedClock(clock)) return false;
          sawYear9 = true;
        } else {
          handled = false;
        }
        break;
      default:
        handled = false;
        break;
    }
    if (!handled) {
      if (ver >= 9) return false;
      std::string rest;
      std::getline(in, rest);
    }
    if (!in) return false;
  }
  if (!ValidSavedWorld(*this)) return false;
  forecast = ForecastForDay(seed, clock.year, clock.day);
  forecast.luck = luckToday;
  tide = ComputeTide(clock, forecast.weather);
  lastPhase = tide.phase;
  if (HasFlag(flags, Flag::House3)) houseLevel = std::max(houseLevel, 3);
  else if (HasFlag(flags, Flag::House2)) houseLevel = std::max(houseLevel, 2);
  else if (HasFlag(flags, Flag::House1)) houseLevel = std::max(houseLevel, 1);
  if (ver >= 9) {
    const auto allSeen = [](const std::vector<bool>& records) {
      return std::all_of(records.begin(), records.end(), [](bool seen) { return seen; });
    };
    const bool completeHeader = sawSeed9 && sawYear9 && sawMoney9 && sawScene9 && sawPlayer9 &&
                                sawState9 && sawState9b && sawEquip9 && sawPending9 &&
                                sawCollections9 && sawBooks9 && sawNotes9 && sawEnd9;
    const bool completeCollections =
        allSeen(seenMachineRecords9) && allSeen(seenCoopRecords9) &&
        allSeen(seenBarnRecords9) && allSeen(seenMineRockRecords9) &&
        allSeen(seenMineMobRecords9) && allSeen(seenTreeRecords9) &&
        allSeen(seenChestRecords9);
    if (!completeHeader || !completeCollections) return false;
    if (ver >= 10 && (!sawMineStory10 || !allSeen(seenMineAi10))) return false;
  }
  if (ver >= 11) {
    if (!sawPending11 || !sawArchive11 ||
        !std::all_of(seenHeart11.begin(), seenHeart11.end(), [](bool v) { return v; }) ||
        !std::all_of(seenSap11.begin(), seenSap11.end(), [](bool v) { return v; }) ||
        !ValidSave11State(*this)) return false;
  } else {
    // Migration never consumes or queues dialogue and never touches the file.
    for (auto& tree : fruitTrees)
      tree.sapReadyAbsDay = tree.tapped && tree.stage >= 3 ? AbsDay() : -1;
    dedicatedHeartDelivered.fill(0);
    if (!pendingHeart.empty() && pendingHeartNpc != NpcId::COUNT) {
      pendingHeartKind = HeartPendingKind::Legacy;
    } else if (!pendingHeart.empty() || pendingHeartNpc != NpcId::COUNT) {
      hasLegacyHeartArchive = true;
      legacyHeartArchiveNpc = pendingHeartNpc;
      legacyHeartArchiveText = pendingHeart;
      ClearPendingHeart();
    }
    if (!ValidSave11State(*this)) return false;
  }
  const bool completeNpcPositions =
      std::all_of(sawNpcPos9.begin(), sawNpcPos9.end(), [](bool seen) { return seen; });
  if (!completeNpcPositions) UpdateNpcs();
  if(ver==12&&!parsedLayout)return false;
  if(!MigrateWorldLayout(*this,sourceLayout,kCurrentLayoutId,report))return false;
  if (HasFlag(flags, Flag::Married) && spouseId != NpcId::COUNT) {
    if (Npc* sp = FindNpc(*this, spouseId); sp && sp->pos.x < 0.f) {
      const int m = SafeMinuteInt(clock.minute);
      sp->pos = NpcPlaceAt(sp->id, clock, forecast, tide.flatsWalkable, flags, layoutId);
      if (sp->pos.x < 0.f) sp->pos = NpcHome(sp->id, layoutId);
      if (scene == Scene::Home && (m >= 18 * 60 || m < 9 * 60))
        sp->pos = {100.f, 56.f};
      else if (m >= 18 * 60 || m < 9 * 60)
        sp->pos = layoutId == LayoutId::Legacy ? Vec2{80.f, 248.f}
                                               : Vec2{HomeRect(layoutId).pos.x + 8.f, HomeRect(layoutId).pos.y + 8.f};
    }
  }
  return true;
}

void World::EnterScene(Scene s) {
  if (scene == Scene::Overworld && s != Scene::Overworld) overworldPos = player;
  scene = s;
  sitting = false;
  inBoat = false;
  moving = false;
  mineAttackCooldown = 0.f;
  if (SceneIsRoom(s)) player = InteriorSpawn(s);
  else if (s == Scene::Desert || s == Scene::Skull) player = {80.f, 72.f};
  UpdateNpcs();
}

void World::ExitInterior() {
  if (scene == Scene::Overworld) return;
  const Scene was = scene;
  if (was == Scene::Skull)
    scene = Scene::Desert;
  else if (was == Scene::Volcano)
    scene = Scene::Island;
  else
    scene = Scene::Overworld;
  sitting = false;
  inBoat = false;
  moving = false;
  mineAttackCooldown = 0.f;
  player = ExitPosFor(was);
  if (!CanWalk(player)) {
    player.y += 8.f;
    if (!CanWalk(player)) player.x += 8.f;
    if (!CanWalk(player) && scene == Scene::Overworld) player = Geometry(layoutId).playerSpawn;
  }
  UpdateNpcs();
}

ItemId World::HotbarItem() const {
  if (hotbarSel < 0 || hotbarSel >= kInvSlots) return ItemId::None;
  const auto& s = inv[hotbarSel];
  return s.count > 0 ? s.id : ItemId::None;
}

bool World::IsFestivalToday() const { return IsFestivalDay(clock.day); }

bool World::TryShipSelected(std::string* msg, int count) {
  if (hotbarSel < 0 || hotbarSel >= kInvSlots) {
    if (msg) *msg = "快捷栏是空的。";
    return false;
  }
  const int held = inv[hotbarSel].count;
  return TryShipSlot(hotbarSel, count < 0 ? held : std::min(held, count), msg);
}

int World::ShippingDestination(int slot, int quantity, std::string* msg) const {
  auto fail = [&](const char* t) {
    if (msg) *msg = t;
    return -1;
  };
  if (slot < 0 || slot >= kInvSlots) return fail("这一格是空的。");
  const InvSlot& src = inv[slot];
  if (src.count <= 0 || src.id == ItemId::None || !SavedItem(int(src.id)))
    return fail("这一格是空的。");
  if (quantity <= 0 || quantity > src.count) return fail("出货数量不对。");
  if (src.id == ItemId::Tea) return fail("粗茶不值钱，出货箱不收。");
  if (IsProtectedUniqueItem(src.id)) return fail("这件要紧的东西不能出货。");
  if (ValueOf(src.id, 0, src.quality) <= 0) return fail("这件不值钱，出货箱不收。");
  if (IsEquippedProtected(*this, src.id, quantity))
    return fail("正穿着或握在手里的唯一装备不能出货。");
  int empty = -1;
  for (int i = 0; i < kBinSlots; ++i) {
    const auto& b = bin[i];
    if (b.count <= 0) {
      if (empty < 0) empty = i;
    } else if (StacksWith(b, src.id, src.day, src.quality) &&
               quantity <= std::numeric_limits<int>::max() - b.count) {
      return i;
    }
  }
  return empty >= 0 ? empty : fail("箱子满了，取回一格再放吧。");
}

bool World::TryShipSlot(int slot, int quantity, std::string* msg) {
  const int index = ShippingDestination(slot, quantity, msg);
  if (index < 0) return false;
  auto& target = bin[index];
  auto& src = inv[slot];
  if (target.count <= 0) {
    target = src;
    target.count = quantity;
  } else {
    target.count += quantity;
  }
  src.count -= quantity;
  if (src.count == 0) src = {};
  if (msg) *msg = "放进出货箱。明早结账。";
  return true;
}

bool World::TryReclaimBin(int slot, int quantity, std::string* msg) {
  auto fail = [&](const char* text) { if (msg) *msg = text; return false; };
  if (slot < 0 || slot >= kBinSlots || quantity <= 0) return fail("取回数量不对。");
  auto& src = bin[slot];
  if (src.count < quantity || src.id == ItemId::None || !SavedItem(int(src.id)))
    return fail("箱里没有这么多。");
  // AddItem checks the entire amount first. Keep catch date and quality so
  // taking seafood back cannot freshen it, even if another stack is present.
  if (AddItem(src.id, quantity, src.day, src.quality) != quantity)
    return fail("竹筐满了，先腾出一格吧。");
  src.count -= quantity;
  if (src.count == 0) src = {};
  if (msg) *msg = "已经放回竹筐。";
  return true;
}

int World::PendingBinIncome() const {
  int64_t amount = 0;
  for (const auto& s : bin) {
    if (s.count <= 0 || s.id == ItemId::None || !SavedItem(int(s.id))) continue;
    const int age = ItemFreshnessDays(s.id, s.day, AbsDay());
    AddSaleValue(amount, ValueOf(s.id, age, s.quality), s.count);
  }
  int balance = money;
  return CreditMoney(balance, amount);
}

void World::SettleBin() { SettleBinAt(AbsDay()); }

void World::SettleBinAt(int settleDay) {
  lastBinSettlement.settleDay = AbsDay();
  lastBinSettlement.totalEarned = 0;
  lastBinSettlement.totalItems = 0;
  lastBinSettlement.entries.clear();
  int64_t total = 0;
  int64_t totalItems = 0;
  for (auto& s : bin) {
    if (s.count <= 0) { s = {}; continue; }
    if (!SavedItem(int(s.id)) || s.id == ItemId::None) { s = {}; continue; }
    const int p = ValueOf(s.id, ItemFreshnessDays(s.id, s.day, settleDay), s.quality);
    AddSaleValue(total, p, s.count);
    totalItems = std::min<int64_t>(std::numeric_limits<int>::max(), totalItems + s.count);
    const int64_t line =
        (p > 0) ? static_cast<int64_t>(p) * static_cast<int64_t>(s.count) : 0;
    bool merged = false;
    for (auto& e : lastBinSettlement.entries) {
      if (e.id == s.id && e.quality == s.quality && e.unitPrice == p) {
        e.count = static_cast<int>(std::min<int64_t>(
            std::numeric_limits<int>::max(), static_cast<int64_t>(e.count) + s.count));
        e.subtotal = static_cast<int>(std::min<int64_t>(
            std::numeric_limits<int>::max(), static_cast<int64_t>(e.subtotal) + line));
        merged = true;
        break;
      }
    }
    if (!merged) {
      BinLedgerEntry entry;
      entry.id = s.id;
      entry.quality = s.quality;
      entry.count = s.count;
      entry.unitPrice = p;
      entry.subtotal = static_cast<int>(
          std::min<int64_t>(std::numeric_limits<int>::max(), line));
      lastBinSettlement.entries.push_back(entry);
    }
    s = {};
  }
  const int gained = CreditMoney(money, total);
  lastBinSettlement.totalEarned = gained;
  lastBinSettlement.totalItems = static_cast<int>(totalItems);
  if (gained > 0) {
    Discover(std::string("出货箱结了账。+") + std::to_string(gained));
  }
}

void World::PoseForShot(float minute, Weather weather, Vec2 at) {
  clock.minute = std::isfinite(minute) ? minute : 6.f * 60.f;
  forecast.weather = weather;
  forecast.swallowsLow = IsRainWeather(weather);
  forecast.chenFishes = (weather != Weather::Typhoon && weather != Weather::Storm);
  if (weather == Weather::Clear) forecast.dawnTone = 0;
  else if (weather == Weather::Cloudy) forecast.dawnTone = 1;
  else if (weather == Weather::Rain) forecast.dawnTone = 2;
  else forecast.dawnTone = 3;
  tide = ComputeTide(clock, forecast.weather);
  lastPhase = tide.phase;
  player = at;
  sitting = false;
  inBoat = false;
  if (!SceneIsRoom(scene)) scene = Scene::Overworld;
  toasts.clear();
  thought.clear();
  UpdateNpcs();
}

}  // namespace tide
