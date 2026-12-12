#include "Catalog.hpp"

#include <array>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <vector>

namespace tide {
namespace {
bool FishAvailability(const FishDef& fish, Season season, float minute, Weather weather,
                      FishSpotKind water) {
  if (!std::isfinite(minute) || minute < 0.f || minute >= 1440.f ||
      int(weather) > int(Weather::Typhoon) || fish.spot != water ||
      (!fish.anySeason && fish.season != season)) return false;
  const int at = int(minute);
  const int end = fish.t1 > 0 ? fish.t1 : 1440;
  const bool inWindow = end - fish.t0 >= 1440 ||
      (end >= 1440 ? (at >= fish.t0 || at <= end - 1440) :
                     (at >= fish.t0 && at <= end));
  const int bit = 1 << int(weather);
  return inWindow && (!fish.weatherMask || (fish.weatherMask & bit) != 0);
}
}  // namespace

const ItemInfo& CatalogItem(ItemId id) { return GetItem(id); }

int CropCount() { return SeasonalCropCount(); }
int PlantableCropCount() { return static_cast<int>(CropId::COUNT) - 1; }

int CropsInSeason(Season s) {
  int n = 0;
  for (int i = 1; i < static_cast<int>(CropId::COUNT); ++i) {
    const auto c = static_cast<CropId>(i);
    if (c == CropId::Ancient || c == CropId::Starfruit) continue;
    if (CropAnySeason(c)) continue;
    if (CropSeasonOf(c) == s) n++;
  }
  return n;
}

bool CropGrowsIn(CropId c, Season s) { return CropAnySeason(c) || CropSeasonOf(c) == s; }

int CropDays(CropId c) {
  switch (c) {
    case CropId::Greens:
    case CropId::Radish:
    case CropId::Potato:
    case CropId::Garlic:
    case CropId::Cabbage:
    case CropId::Leek:
    case CropId::WinterRoot:
    case CropId::CrystalFruit:
      return 3;
    case CropId::Cauli:
    case CropId::Corn:
    case CropId::Pumpkin:
    case CropId::Hops:
      return 5;
    case CropId::Ancient:
      return 6;
    case CropId::Starfruit:
      return 5;
    default:
      return 4;
  }
}

const CropDef& GetCropDef(CropId c) {
  static std::array<CropDef, static_cast<size_t>(CropId::COUNT)> cache{};
  static std::array<bool, static_cast<size_t>(CropId::COUNT)> ready{};
  const int raw = static_cast<int>(c);
  const size_t idx = (raw >= 0 && raw < static_cast<int>(CropId::COUNT)) ? static_cast<size_t>(raw) : 0u;
  if (!ready[idx]) {
    const CropId id = static_cast<CropId>(idx);
    CropDef d{};
    d.id = id;
    d.season = CropSeasonOf(id);
    d.anySeason = CropAnySeason(id);
    d.giant = CropCanGiant(id);
    d.days = CropDays(id);
    d.seed = CropSeedOf(id);
    d.harvest = CropHarvestOf(id);
    d.name = CropName(id);
    d.sell = SellPrice(d.harvest, 0, 0);
    cache[idx] = d;
    ready[idx] = true;
  }
  return cache[idx];
}

bool NpcCanMarry(NpcId id) { return CanMarry(id); }
GiftTaste TasteOf(NpcId id, ItemId gift) { return GiftTasteOf(id, gift); }
int FurnitureCount() { return kFurnitureN; }
int RecipeTargetCount() { return kCookFoodN; }

bool IsCropHarvestItem(ItemId id) { return IsCropHarvest(id); }
bool IsAnimalProductItem(ItemId id) { return IsAnimalProduct(id); }
bool IsArtisanItem(ItemId id) { return IsArtisan(id); }
bool IsArtifactItem(ItemId id) { return IsArtifact(id); }
bool IsMineralItem(ItemId id) { return IsMineral(id); }

bool IsMetalBarItem(ItemId id) {
  return id == ItemId::CopperBar || id == ItemId::IronBar || id == ItemId::GoldBar ||
         id == ItemId::CrystalBar;
}

const FishDef& FishOf(int index) {
  static std::array<FishDef, kFishSpeciesN + kLegendFishN> cache{};
  static std::array<bool, kFishSpeciesN + kLegendFishN> ready{};
  index = ClampInt(index, 0, FishSpeciesCount() - 1);
  const size_t idx = static_cast<size_t>(index);
  if (!ready[idx]) {
    FishDef d{};
    d.index = index;
    d.name = FishName(index);
    d.season = FishSeason(index);
    // Every row in kFish declares a season, including the five legendary fish.
    // Keeping legends seasonal here matches World::PickFishIndex.
    d.anySeason = false;
    d.hour0 = FishHourMin(index);
    d.hour1 = FishHourMax(index);
    d.t0 = FishHourMin(index) * 60;
    d.t1 = FishHourMax(index) * 60;
    d.weatherMask = 0x1f;
    if (FishNeedsRain(index)) d.weatherMask = (1 << int(Weather::Rain)) | (1 << int(Weather::Storm)) |
                                              (1 << int(Weather::Typhoon));
    if (FishNeedsSun(index)) d.weatherMask = 1 << int(Weather::Clear);
    d.spot = FishLocation(index);
    d.difficulty = FishDifficulty(index);
    d.behavior = d.difficulty > 70 ? 2 : (d.difficulty > 40 ? 1 : 0);
    d.legendary = FishIsLegend(index);
    d.rainOnly = FishNeedsRain(index);
    d.sunOnly = FishNeedsSun(index);
    cache[idx] = d;
    ready[idx] = true;
  }
  return cache[idx];
}

bool FishAvailable(int index, const Clock& c, Weather w, FishSpotKind spot) {
  if (index < 0 || index >= FishSpeciesCount()) return false;
  return FishAvailability(FishOf(index), GetSeason(c.day), c.minute, w, spot);
}

int LegendFishIndex(int n) {
  int seen = 0;
  for (int i = 0; i < FishSpeciesCount(); ++i) {
    if (!FishIsLegend(i)) continue;
    if (seen == n) return i;
    seen++;
  }
  return -1;
}

void AppendGeneratedRecipes(std::vector<Recipe>& out) {
  const int n = ExtraRecipeCount();
  const Recipe* extra = ExtraRecipes();
  out.insert(out.end(), extra, extra + n);
}

void AppendGeneratedJournal(std::vector<JournalPage>& out) {
  static const JournalPage extra[] = {
      {"失落书·农事", "畦要浇，肥要分三档。生长激素能少等一天。", Flag::FirstForage, false},
      {"失落书·潮窟", "每五层有电梯，每十层有箱子。深穴没有电梯。", Flag::EnteredMine, false},
      {"失落书·讨海", "竿、饵、钩会改绿条。传奇鱼一生一条。", Flag::FirstForage, false},
      {"失落书·外岛", "阿强修好的远礁船先带人登岛。金潮果不是船票：十枚通火礁，三十枚亮雾灯人的牌。", Flag::IslandOpen, false},
      {"失落书·完美", "金钟是最后一格。外婆龛要四盏灯。", Flag::GrandpaEval, false},
  };
  for (const auto& page : extra) {
    bool duplicate = false;
    for (const auto& existing : out)
      if (std::strcmp(existing.title, page.title) == 0) { duplicate = true; break; }
    if (!duplicate) out.push_back(page);
  }
}

const char* RodTierDisplay(int toolTier) {
  if (toolTier <= 0) return "竹竿";
  if (toolTier <= 2) return "玻纤竿";
  return "砗磲竿";
}

int NamedItemCount() { return static_cast<int>(ItemId::NAMED_COUNT); }
const ItemInfo& NamedOrCatalog(ItemId id) { return GetItem(id); }
int GiftBoostForTaste(GiftTaste t, bool birthday) {
  int b = 3;
  if (t == GiftTaste::Love) b = 14;
  else if (t == GiftTaste::Like) b = 8;
  else if (t == GiftTaste::Dislike) b = -2;
  else if (t == GiftTaste::Hate) b = -8;
  return birthday ? b * 2 : b;
}
const FishDef& GetFishDef(int index) { return FishOf(index); }
bool FishAvailable(const FishDef& f, Season s, float minute, Weather w, FishSpotKind spot) {
  return FishAvailability(f, s, minute, w, spot);
}
int FishCount() { return FishSpeciesCount(); }
int LegendFishCount() { return kLegendFishN; }
const Recipe* CatalogRecipes(int* count) { return Recipes(count); }
int CatalogRecipeCount() {
  int n = 0;
  Recipes(&n);
  return n;
}
BuffId RecipeBuff(int recipeIndex) {
  int n = 0;
  const Recipe* r = Recipes(&n);
  if (recipeIndex < 0 || recipeIndex >= n) return BuffId::None;
  return r[recipeIndex].buff;
}
bool RecipeCanPlate(int recipeIndex) {
  int n = 0;
  const Recipe* r = Recipes(&n);
  if (recipeIndex < 0 || recipeIndex >= n) return false;
  return r[recipeIndex].plated;
}
int AchievementCount() { return kAchievementN; }
int RollQuality(int farmLevel, int fertTier, Rng& rng, bool botanist) {
  if (botanist) return 3;
  float p3 = 0.02f + farmLevel * 0.01f + (fertTier >= 3 ? 0.12f : 0.f);
  float p2 = 0.08f + farmLevel * 0.02f + (fertTier >= 2 ? 0.15f : 0.f);
  float p1 = 0.20f + farmLevel * 0.03f + (fertTier >= 1 ? 0.12f : 0.f);
  const float r = rng.F01();
  if (r < p3) return 3;
  if (r < p3 + p2) return 2;
  if (r < p3 + p2 + p1) return 1;
  return 0;
}
ItemId AnimalProductOf(AnimalKind k, int mood) {
  (void)mood;
  switch (k) {
    case AnimalKind::Duck: return ItemId::DuckEgg;
    case AnimalKind::BrownChicken: return ItemId::BrownEgg;
    case AnimalKind::VoidChicken: return ItemId::VoidEgg;
    case AnimalKind::Dinosaur: return ItemId::DinoEgg;
    case AnimalKind::Cow:
    case AnimalKind::Goat: return ItemId::Milk;
    case AnimalKind::Sheep: return ItemId::Wool;
    case AnimalKind::Rabbit: return ItemId::RabbitFoot;
    case AnimalKind::Pig: return ItemId::Truffle;
    default: return ItemId::Egg;
  }
}
int AnimalMoodDelta(bool fed, bool petted, bool grazed) {
  return (fed ? 12 : -18) + (petted ? 10 : 0) + (grazed ? 8 : 0);
}
ItemId HoneyForFlower(bool hasFlower) { return hasFlower ? ItemId::Honey : ItemId::Honey; }
int GrandpaCandles(int money, int skillSum, int heartSum, int museumN) {
  int c = 0;
  if (money >= 50000) c++;
  if (skillSum >= 30) c++;
  if (heartSum >= 50) c++;
  if (museumN >= 40) c++;
  return ClampInt(c, 0, 4);
}

int SprinklerReach(int tier) {
  if (tier <= 0) return 0;
  if (tier == 1) return 4;
  if (tier == 2) return 8;
  return 24;
}

void SprinklerOffsets(int tier, int* dx, int* dy, int* n) {
  *n = 0;
  if (tier <= 0 || !dx || !dy) return;
  const int r = tier >= 3 ? 2 : 1;
  const bool ortho = tier == 1;
  for (int y = -r; y <= r; ++y)
    for (int x = -r; x <= r; ++x) {
      if (x == 0 && y == 0) continue;
      if (ortho && x != 0 && y != 0) continue;
      dx[*n] = x;
      dy[*n] = y;
      (*n)++;
    }
}

int FestivalDayCount() {
  int n = 0;
  for (int d = 1; d <= kDaysPerYear; ++d)
    if (IsFestivalDay(d)) n++;
  return n;
}

bool IsFruitOrBerry(ItemId in) {
  if (in == ItemId::Fruit || in == ItemId::AncientFruit || in == ItemId::CropAncient ||
      in == ItemId::StarFruit || in == ItemId::CropStar || in == ItemId::CropMelon)
    return true;
  if (in < ItemId::CropExtraFirst || in >= ItemId::COUNT) return false;
  const CropId c = static_cast<CropId>(
      5 + (static_cast<int>(in) - static_cast<int>(ItemId::CropExtraFirst)));
  return c == CropId::Straw || c == CropId::Blue || c == CropId::Cran ||
         c == CropId::Grape || c == CropId::CrystalFruit;
}

Season FruitTreeSeason(int index) {
  static constexpr Season kSeasons[kFruitTreeN] = {
      Season::Spring, Season::Summer, Season::Autumn, Season::Autumn};
  const int i = ((index % kFruitTreeN) + kFruitTreeN) % kFruitTreeN;
  return kSeasons[i];
}

ItemId ProcessKeg(ItemId in) {
  if (in == ItemId::RiceWine || in == ItemId::Wine) return ItemId::AgedWine;
  if (in == ItemId::None) return ItemId::None;
  if (IsFruitOrBerry(in)) return ItemId::Wine;
  if (IsCropHarvest(in)) {
    const CropId c = static_cast<CropId>(
        in >= ItemId::CropExtraFirst && in < ItemId::COUNT
            ? 5 + (static_cast<int>(in) - static_cast<int>(ItemId::CropExtraFirst))
            : 0);
    if (c == CropId::Wheat || c == CropId::Rice || c == CropId::Hops || c == CropId::Corn)
      return ItemId::RiceWine;
    return ItemId::Pickle;
  }
  return ItemId::None;
}

ItemId ProcessJar(ItemId in) {
  if (IsFruitOrBerry(in)) return ItemId::Jam;
  if (IsCropHarvest(in)) return ItemId::Pickle;
  return ItemId::None;
}

ItemId SapOfTree(int sapKind) {
  if (sapKind == 1) return ItemId::OakResin;
  if (sapKind == 2) return ItemId::PineTar;
  return ItemId::MapleSyrup;
}

int FarmLayoutTillable(FarmLayout layout) {
  int n = kFarmCols * kFarmRows;
  switch (layout) {
    case FarmLayout::River: return n - 20;
    case FarmLayout::Forest: return n - 18;
    case FarmLayout::Hilltop: return n - 16;
    case FarmLayout::Wilderness: return n - 12;
    case FarmLayout::FourCorners: return n - 16;
    case FarmLayout::Beach: return n - 24;
    default: return n;
  }
}

bool FarmLayoutAllowsSprinkler(FarmLayout layout) { return layout != FarmLayout::Beach; }

bool FarmLayoutNightMonsters(FarmLayout layout) { return layout == FarmLayout::Wilderness; }
int FarmLayoutFishBonus(FarmLayout layout) {
  if (layout == FarmLayout::River) return 3;
  if (layout == FarmLayout::Beach) return 2;
  return 1;
}
int FarmLayoutForageBonus(FarmLayout layout) { return layout == FarmLayout::Forest ? 3 : 1; }
int FarmLayoutOreBonus(FarmLayout layout) { return layout == FarmLayout::Hilltop ? 3 : 1; }

bool CropIsFlower(CropId c) {
  return c == CropId::Straw || c == CropId::Blue || c == CropId::Grape || c == CropId::Cran;
}

const char* MovieTitle(Season s) {
  switch (s) {
    case Season::Spring: return "春汛纪";
    case Season::Summer: return "伏旱灯";
    case Season::Autumn: return "秋潮声";
    default: return "冬网影";
  }
}

float WeaponSpeedMul(ItemId id) {
  switch (WeaponKindOf(id)) {
    case WeaponKind::Dagger: return 1.45f;
    case WeaponKind::Sword: return 1.0f;
    case WeaponKind::Sling: return 0.95f;
    case WeaponKind::Hammer: return 0.7f;
    default: return 1.0f;
  }
}

float WeaponRangeMul(ItemId id) {
  switch (WeaponKindOf(id)) {
    case WeaponKind::Hammer: return 1.45f;
    case WeaponKind::Sling: return 2.2f;
    default: return 1.0f;
  }
}

}  // namespace tide
