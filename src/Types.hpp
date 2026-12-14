#pragma once

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <limits>
#include <string>
#include <vector>

namespace tide {

constexpr int kMinutesPerDay = 1440;
constexpr int kDaysPerSeason = 28;
constexpr int kDaysPerYear = 112;
constexpr float kGameMinutesPerRealSecond = 4.0f;
// Sitting on the dike: world minutes pass at a quarter speed.
constexpr float kSitTimeScale = 0.25f;
constexpr int kShopOpenStartMin = 7 * 60;
constexpr int kShopOpenEndMin = 11 * 60;
constexpr int kWineJarCharges = 4;
constexpr int kMaxTea = 3;
constexpr int kMaxSandDigs = 6;
constexpr float kStaminaMax = 100.f;
constexpr float kHpMax = 100.f;
constexpr int kFarmCols = 8;
constexpr int kFarmRows = 6;
constexpr float kFarmOriginX = 24.f;
constexpr float kFarmOriginY = 256.f;
constexpr int kGhCols = 4;
constexpr int kGhRows = 3;
constexpr float kGhOriginX = 40.f;
constexpr float kGhOriginY = 36.f;
constexpr int kSkillMaxLevel = 10;
constexpr int kMineTownFloors = 120;
constexpr int kMineDeepMax = 160;
constexpr int kChestSlots = 12;
constexpr int kBundleCount = 6;
constexpr int kBundleSlots = 3;
constexpr int kMuseumSlots = 120;
constexpr int kCoopAnimals = 8;
constexpr int kBarnAnimals = 8;
constexpr int kFruitTreeN = 4;
constexpr int kMarryDaysToChild = 14;
constexpr int kHeartMax = 12;
constexpr int kFriendHeartMax = 10;
constexpr int kDateHearts = 4;
constexpr int kMarryHearts = 12;
constexpr int kRelationPerHeart = 10;
constexpr int kRelationCap = kHeartMax * kRelationPerHeart;
constexpr int kGiftsPerWeek = 2;
constexpr int kWeddingDelayDays = 3;
constexpr int kArtifactN = 53;
constexpr int kMineralN = 53;
constexpr int kLostBookN = 21;
constexpr int kSecretNoteN = 25;
constexpr int kFurnitureN = 100;
constexpr int kCookFoodN = 80;
constexpr int kFishSpeciesN = 40;
constexpr int kLegendFishN = 5;
constexpr int kExtraCropN = 24;
constexpr int kAchievementN = 48;
constexpr int kWalnutGoal = 130;
constexpr int kVolcanoFloors = 10;
constexpr int kFestivalDaysPerYear = 12;
constexpr int kMarryCandidateN = 12;
constexpr int kSeasonCropN = 28;
constexpr int kQualityTiers = 4;
constexpr int kIslandFarmN = 12;
constexpr int kHotbarSlots = 9;
constexpr int kBinSlots = 12;
constexpr int kAtlasCols = 16;
constexpr float kRoomW = 160.f;
constexpr float kRoomH = 104.f;

constexpr int kScreenW = 1280;
constexpr int kScreenH = 720;
constexpr int kPixelW = 640;
constexpr int kPixelH = 360;
constexpr int kPixelScale = 2;
// The scene texture is kRenderScale times the 640x360 layout space, so 2x art
// and fonts draw 1:1 while HUD/world coordinates stay unchanged.
constexpr int kRenderScale = 2;
constexpr int kViewW = 320;
constexpr int kViewH = 180;
constexpr int kTile = 8;

constexpr float kWorldW = 640.f;
constexpr float kWorldH = 360.f;

constexpr float kDeepTop = 56.f;
constexpr float kFlatsTop = 96.f;
constexpr float kBeachTop = 168.f;
constexpr float kDikeTop = 184.f;
constexpr float kVillageTop = 200.f;
constexpr float kHillsTop = 300.f;

// Principal lunar tide ~12h 25m, plus a solar constituent so each day's
// highs and lows drift instead of repeating on a clock.
constexpr double kM2Minutes = 745.236;
constexpr double kS2Minutes = 720.0;
constexpr double kN2Minutes = 763.0;
// Offset so year-1 day-1 06:00 sits near a high tide (shop morning).
constexpr double kTidePhaseOffset = -174.0;

enum class Season : uint8_t { Spring, Summer, Autumn, Winter };
enum class Weather : uint8_t { Clear, Cloudy, Rain, Storm, Typhoon };
enum class TidePhase : uint8_t { Rising, High, Falling, Low };

enum class ItemId : uint16_t {
  None = 0,
  Clam,
  FlowerClam,
  RazorClam,
  Snail,
  Urchin,
  Starfish,
  Octopus,
  Grouper,
  Crab,
  Oyster,
  Seaweed,
  Sandworm,
  Fish,
  RareSpecimen,
  SeedClam,
  OysterSpat,
  BoiledClam,
  SteamedCrab,
  GrandmaClam,
  GrandmaCrab,
  RiceWine,
  Tea,
  Driftwood,
  Bottle,
  ForeignShell,
  Buoy,
  Plank,
  SeedVial,
  DiaryPage,
  Bait,
  BirdGift,
  InjuredBird,
  SeedGreens,
  SeedMelon,
  SeedTaro,
  SeedRadish,
  CropGreens,
  CropMelon,
  CropTaro,
  CropRadish,
  Keepsake,
  CopperOre,
  IronOre,
  GoldOre,
  CrystalOre,
  Geode,
  CopperBar,
  IronBar,
  GoldBar,
  CrystalBar,
  Egg,
  Milk,
  Wool,
  Roe,
  Wood,
  Stone,
  Fertilizer,
  SprinklerKit,
  ScarecrowKit,
  ChestKit,
  WeaponPole,
  Sap,
  Fruit,
  FriedEgg,
  FishSoup,
  TideFlower,
  TideFoam,
  AgedWine,
  Pickle,
  DuckEgg,
  BrownEgg,
  VoidEgg,
  DinoEgg,
  RabbitFoot,
  Truffle,
  Mayo,
  Cheese,
  Cloth,
  Honey,
  MapleSyrup,
  OakResin,
  PineTar,
  Caviar,
  Mushroom,
  Wine,
  Jam,
  FertilizerFine,
  FertilizerBest,
  SpeedGro,
  SprinklerFine,
  SprinklerBest,
  HiveKit,
  TapperKit,
  KegKit,
  JarKit,
  MushroomBoxKit,
  IncubatorKit,
  AutoFeedKit,
  AutoCollectKit,
  Sword,
  Dagger,
  Hammer,
  Sling,
  GalaxyBlade,
  HolyBlade,
  ObsidianBlade,
  ShoeLeather,
  ShoeTide,
  ShoeMine,
  RingAtk,
  RingDef,
  RingMagnet,
  RingGlow,
  AncientFruit,
  StarFruit,
  PrismShard,
  JojaCard,
  Walnut,
  Slime,
  SlimeEgg,
  SlimeBall,
  Trash,
  HardWood,
  SeedAncient,
  CropAncient,
  SeedStar,
  CropStar,
  LavaKettle,
  GoldenClockKit,
  ParrotToken,
  RecycleKit,
  HookBarbed,
  HookQuality,
  BaitDeluxe,
  CrabPot,
  WeaponCopper,
  WeaponIron,
  WeaponGold,
  WeaponIrid,
  HatStraw,
  NAMED_COUNT,
  ArtFirst = NAMED_COUNT,
  MinFirst = NAMED_COUNT + 53,
  BookFirst = NAMED_COUNT + 106,
  NoteFirst = NAMED_COUNT + 127,
  FurnFirst = NAMED_COUNT + 152,
  FoodFirst = NAMED_COUNT + 252,
  FishFirst = NAMED_COUNT + 332,
  SeedExtraFirst = NAMED_COUNT + 377,
  CropExtraFirst = NAMED_COUNT + 401,
  // Append only. Old save slots end with the beet harvest. These three
  // dishes formerly lost their own identities when put into the basket.
  CropExtraEnd = NAMED_COUNT + 425,
  BoiledFlowerClam = CropExtraEnd,
  GreensEgg,
  RoeCongee,
  COUNT
};

enum class SkillId : uint8_t { Farming = 0, Mining, Foraging, Fishing, Combat, COUNT };
enum class ToolId : uint8_t { Hoe = 0, Can, Pick, Axe, Rod, COUNT };
enum class AnimalKind : uint8_t {
  Chicken = 0,
  Duck,
  Cow,
  Goat,
  BrownChicken,
  VoidChicken,
  Rabbit,
  Sheep,
  Pig,
  Dinosaur
};
enum class FarmLayout : uint8_t {
  Standard = 0,
  River,
  Forest,
  Hilltop,
  Wilderness,
  FourCorners,
  Beach
};
enum class MineKind : uint8_t { Town = 0, Skull, Volcano };
enum class WeaponKind : uint8_t { None = 0, Sword, Dagger, Hammer, Sling, Pole };
enum class MobKind : uint8_t {
  SlimeGreen = 0,
  SlimeBlue,
  SlimeRed,
  SlimePurple,
  SlimeYellow,
  Bat,
  Ghost,
  Skeleton,
  Mummy,
  DustSprite,
  Serpent,
  Dragon
};
enum class GiftTaste : uint8_t { Love = 0, Like, Neutral, Dislike, Hate };
enum class BuffId : uint8_t { None = 0, Attack, Defense, Speed, Fishing, Mining, Luck, COUNT };
enum class Quality : uint8_t { Normal = 0, Silver, Gold, Iridium };
enum class FishSpotKind : uint8_t { Ocean = 0, River, Lake, Mine, Sewer, Desert, COUNT };
enum class MachineKind : uint8_t { Keg = 0, Jar, Hive, Tapper, MushroomBox, Recycle, Incubator };

enum class NpcId : uint8_t {
  Chen = 0,   // 老陈
  Zhen,       // 阿珍
  Lin,        // 小林
  Qiang,      // 阿强
  Po,         // 阿婆
  Fu,         // 阿福
  Zhou,       // 小周
  Teacher,    // 林姨
  Mayor,      // 村长
  Painter,    // 夏日画家
  Ji,         // 灯塔阿吉
  Hai,        // 码头阿海
  Mei,        // 阿梅
  Yun,        // 小云
  Shan,       // 阿山
  He,         // 阿禾
  Tao,        // 阿桃
  Jun,        // 阿军
  Xian,       // 仙婆
  JojaClerk,  // 潮贸店员
  Cart,       // 行商
  Kid,        // 乐乐
  SmithNpc,   // 铁匠
  Inn,        // 客栈老板
  Diver,      // 潜水员
  Parrot,     // 鹦鹉人
  GrannyShop, // 海边老人
  QQ,         // 神秘人
  COUNT
};

enum class CropId : uint8_t {
  None = 0,
  Greens = 1,
  Melon,
  Taro,
  Radish,
  Potato,
  Cauli,
  Straw,
  Garlic,
  Bean,
  Kale,
  Blue,
  Tomato,
  Pepper,
  Corn,
  Hops,
  Pumpkin,
  Yam,
  Eggplant,
  Cran,
  Grape,
  Wheat,
  Cabbage,
    Leek,
    WinterRoot,
    CrystalFruit,
    SnowYam,
    Rice,
    Beet,
    Ancient,
    Starfruit,
    COUNT
};
static_assert(static_cast<int>(CropId::COUNT) == 31, "28 seasonal plus ancient and starfruit");
enum class QuestKind : uint8_t { None = 0, Deliver, Gather, Talk, Story, COUNT };

enum class PlotKind : uint8_t { ClamBed, OysterRack, SeaweedRope, CrabCage, Longline };

enum class Flag : uint64_t {
  MetChen = 1ull << 0,
  MetZhen = 1ull << 1,
  MetLin = 1ull << 2,
  MetQiang = 1ull << 3,
  MetPo = 1ull << 4,
  GiftedChenWine = 1ull << 5,
  ChenToldTide = 1ull << 6,
  PoToldShellBed = 1ull << 7,
  LinTaughtRare = 1ull << 8,
  QiangWillBuild = 1ull << 9,
  BoatReady = 1ull << 10,
  CookedGrandma = 1ull << 11,
  SavedBird = 1ull << 12,
  BirdReturned = 1ull << 13,
  PlantedStrangeSeed = 1ull << 14,
  Diary1 = 1ull << 15,
  Diary2 = 1ull << 16,
  Diary3 = 1ull << 17,
  FirstForage = 1ull << 18,
  FirstRock = 1ull << 19,
  FirstRain = 1ull << 20,
  FirstHighTide = 1ull << 21,
  AchSpring = 1ull << 22,
  AchSummer = 1ull << 23,
  AchAutumn = 1ull << 24,
  AchWinter = 1ull << 25,
  TiredHint = 1ull << 26,
  ShopOpened = 1ull << 27,
  RockLeftOnce = 1ull << 28,
  Qingming = 1ull << 29,
  JournalSoup = 1ull << 30,
  Married = 1ull << 31,
  FestivalSeen = 1ull << 32,
  EnteredMine = 1ull << 33,
  HasGreenhouse = 1ull << 34,
  HasHorse = 1ull << 35,
  HasPet = 1ull << 36,
  HasChild = 1ull << 37,
  HasScarecrow = 1ull << 38,
  Dating = 1ull << 39,
  HasHutch = 1ull << 40,
  House1 = 1ull << 41,
  House2 = 1ull << 42,
  House3 = 1ull << 43,
  JojaMember = 1ull << 44,
  JojaWarehouse = 1ull << 45,
  HasMinecart = 1ull << 46,
  HasQuarry = 1ull << 47,
  HasBus = 1ull << 48,
  GoldenClock = 1ull << 49,
  IslandOpen = 1ull << 50,
  HasMovie = 1ull << 51,
  WizardMet = 1ull << 52,
  QiMet = 1ull << 53,
  Perfection = 1ull << 54,
  GrandpaEval = 1ull << 55,
  HasElevator = 1ull << 56,
  VolcanoOpen = 1ull << 57,
  WeddingDone = 1ull << 58,
  Divorced = 1ull << 59,
  ChildDove = 1ull << 60,
  CasinoOpen = 1ull << 61,
  SecretOwl = 1ull << 62,
  HasAutoFeed = 1ull << 63,
};

enum class Flag2 : uint64_t {
  None = 0,
  AutoCollect = 1ull << 0,
  HasIncubator = 1ull << 1,
  EventUfo = 1ull << 2,
  EventWitch = 1ull << 3,
  EventMeteor = 1ull << 4,
  HasChild2 = 1ull << 5,
  EventOwl = 1ull << 6,
  PondUpgraded = 1ull << 7,
  DevHouse = 1ull << 8,
};

enum class Scene : uint8_t {
  Overworld,
  Home,
  Shop,
  Mine,
  Coop,
  Barn,
  Smith,
  Carpenter,
  Saloon,
  Hall,
  Museum,
  Greenhouse,
  Hutch,
  Cellar,
  Skull,
  Volcano,
  Island,
  Wizard,
  Movie,
  Joja,
  Sewer,
  Desert,
  Quarry
};

struct Vec2 {
  float x = 0;
  float y = 0;

  Vec2 operator+(Vec2 o) const { return {x + o.x, y + o.y}; }
  Vec2 operator-(Vec2 o) const { return {x - o.x, y - o.y}; }
  Vec2 operator*(float s) const { return {x * s, y * s}; }
  Vec2& operator+=(Vec2 o) {
    x += o.x;
    y += o.y;
    return *this;
  }
  float Len() const { return std::sqrt(x * x + y * y); }
  Vec2 Norm() const {
    float l = Len();
    return (l > 1e-5f && std::isfinite(l)) ? Vec2{x / l, y / l} : Vec2{};
  }
};

inline float DistSq(Vec2 a, Vec2 b) {
  const float dx = a.x - b.x;
  const float dy = a.y - b.y;
  return dx * dx + dy * dy;
}

inline float Dist(Vec2 a, Vec2 b) { return std::sqrt(DistSq(a, b)); }

inline uint64_t Mix(uint64_t x) {
  x += 0x9e3779b97f4a7c15ULL;
  x = (x ^ (x >> 30)) * 0xbf58476d1ce4e5b9ULL;
  x = (x ^ (x >> 27)) * 0x94d049bb133111ebULL;
  return x ^ (x >> 31);
}

struct Rng {
  uint64_t s;
  explicit Rng(uint64_t seed) : s(Mix(seed + 1)) {}
  uint64_t U64() {
    s = Mix(s + 0x9E3779B97F4A7C15ULL);
    return s;
  }
  float F01() { return static_cast<float>((U64() >> 40) * (1.0 / 16777216.0)); }
  int Int(int a, int b) {
    if (b <= a) return a;
    const uint64_t span =
        static_cast<uint64_t>(static_cast<int64_t>(b) - static_cast<int64_t>(a) + 1);
    return static_cast<int>(static_cast<int64_t>(a) + static_cast<int64_t>(U64() % span));
  }
  bool Chance(float p) { return F01() < p; }
};

inline float Smooth01(float t) {
  if (!(t > 0.f)) return 0.f;
  if (t >= 1.f) return 1.f;
  return t * t * (3.f - 2.f * t);
}

inline int SafeMinuteInt(float minute) {
  if (!std::isfinite(minute)) return 0;
  const double v = static_cast<double>(minute);
  if (v <= static_cast<double>(std::numeric_limits<int>::min())) {
    return std::numeric_limits<int>::min();
  }
  if (v >= static_cast<double>(std::numeric_limits<int>::max())) {
    return std::numeric_limits<int>::max();
  }
  return static_cast<int>(v);
}

inline int WrapYearDay0(int day) {
  int r = (day % kDaysPerYear) - 1;
  if (r < 0) r += kDaysPerYear;
  return r;
}

inline int SeasonDayOf(int day) { return (WrapYearDay0(day) % kDaysPerSeason) + 1; }

inline bool IsLanternFestival(int day) {
  const int d0 = WrapYearDay0(day);
  return (d0 / kDaysPerSeason) == 2 && (d0 % kDaysPerSeason) + 1 == 15;
}

// Twelve festival days a year on a 28-day season. Tide still runs that day.
inline bool IsNightMarketDay(int day) {
  const int d0 = WrapYearDay0(day);
  const int sd = (d0 % kDaysPerSeason) + 1;
  return (d0 / kDaysPerSeason) == 3 && (sd == 15 || sd == 16 || sd == 17);
}

inline const char* FestivalName(int day) {
  const int d0 = WrapYearDay0(day);
  const int sd = (d0 % kDaysPerSeason) + 1;
  const int season = d0 / kDaysPerSeason;
  if (season == 0) {
    if (sd == 13) return "蛋节";
    if (sd == 24) return "花舞";
    return "";
  }
  if (season == 1) {
    if (sd == 11) return "海宴";
    if (sd == 28) return "水母夜";
    return "";
  }
  if (season == 2) {
    if (sd == 15) return "灯会";
    if (sd == 16) return "农展";
    if (sd == 27) return "鬼潮";
    return "";
  }
  if (sd == 8) return "冰钓";
  if (sd == 15 || sd == 16 || sd == 17) return "夜市";
  if (sd == 25) return "冬宴";
  return "";
}

inline bool IsFestivalDay(int day) { return FestivalName(day)[0] != '\0'; }

inline const char* QualityName(int q) {
  if (q <= 0) return "普通";
  if (q == 1) return "银星";
  if (q == 2) return "金星";
  return "砗磲星";
}

inline float QualityPriceMul(int q) {
  if (q <= 0) return 1.f;
  if (q == 1) return 1.25f;
  if (q == 2) return 1.5f;
  return 2.f;
}

inline bool IsTravelCartDay(int day) {
  const int r = day % 7;
  return (r < 0 ? r + 7 : r) == 5;
}

inline int SkillLevelFromXp(int xp) {
  static constexpr int kNeed[11] = {0, 100, 280, 530, 870, 1330, 1920, 2660, 3560, 4660, 6000};
  for (int i = 1; i <= kSkillMaxLevel; ++i)
    if (xp < kNeed[i]) return i - 1;
  return kSkillMaxLevel;
}

inline const char* SkillName(SkillId s) {
  switch (s) {
    case SkillId::Farming: return "农事";
    case SkillId::Mining: return "开石";
    case SkillId::Foraging: return "拾荒";
    case SkillId::Fishing: return "讨海";
    case SkillId::Combat: return "防身";
    default: return "";
  }
}

inline const char* ToolName(ToolId t) {
  switch (t) {
    case ToolId::Hoe: return "锄";
    case ToolId::Can: return "浇桶";
    case ToolId::Pick: return "镐";
    case ToolId::Axe: return "斧";
    case ToolId::Rod: return "钓竿";
    default: return "";
  }
}

inline const char* ToolTierName(int tier) {
  const int t = std::max(0, std::min(4, tier));
  switch (t) {
    case 0: return "竹";
    case 1: return "铜";
    case 2: return "铁";
    case 3: return "金";
    default: return "砗磲";
  }
}

inline bool SceneIsRoom(Scene s) { return s != Scene::Overworld; }

inline float ValueNoise(float x, float y, uint64_t seed) {
  if (!(x > -2e9f && x < 2e9f) || !(y > -2e9f && y < 2e9f)) return 0.5f;
  const int x0 = static_cast<int>(std::floor(x));
  const int y0 = static_cast<int>(std::floor(y));
  auto h = [&](int ix, int iy) -> float {
    return static_cast<float>(Mix(seed ^ (uint64_t(ix) * 0x45d9f3bULL) ^
                                  (uint64_t(iy) * 0x119de1f3ULL)) &
                              0xFFFFFFu) *
           (1.f / 16777215.f);
  };
  const float fx = x - float(x0);
  const float fy = y - float(y0);
  // fx/fy already in [0,1) so avoid Smooth01 clamp overhead
  const float tx = fx * fx * (3.f - 2.f * fx);
  const float ty = fy * fy * (3.f - 2.f * fy);
  const float a = h(x0, y0);
  const float b = h(x0 + 1, y0);
  const float c = h(x0, y0 + 1);
  const float d = h(x0 + 1, y0 + 1);
  return a + (b - a) * tx + (c - a) * ty + (a - b - c + d) * tx * ty;
}

inline float ShoreJog(float x, uint64_t seed) {
  if (!(x > -1e9f && x < 1e9f)) return 0.f;
  float j = 14.f * std::sin(x * 0.021f + 0.3f);
  j += 9.f * std::sin(x * 0.047f + 1.9f);
  auto bump = [&](float cx, float amp, float invW) -> float {
    const float d = (x - cx) * invW;
    const float d2 = d * d;
    if (d2 > 16.f) return 0.f;  // exp(-16) is negligible; skip far bumps
    return amp * std::exp(-d2);
  };
  constexpr float kInv34 = 1.f / 34.f;
  constexpr float kInv38 = 1.f / 38.f;
  constexpr float kInv42 = 1.f / 42.f;
  j += bump(90.f, 20.f, kInv34);
  j += bump(248.f, -16.f, kInv38);
  j += bump(430.f, 22.f, kInv42);
  // Constant y = 4.2f specialization of ValueNoise(x * 0.035f, 4.2f, seed).
  constexpr float kFy = 4.2f - 4.f;
  constexpr float kTy = kFy * kFy * (3.f - 2.f * kFy);
  constexpr uint64_t kHy0 = uint64_t(4) * 0x119de1f3ULL;
  constexpr uint64_t kHy1 = uint64_t(5) * 0x119de1f3ULL;
  const float nx = x * 0.035f;
  const int x0 = static_cast<int>(std::floor(nx));
  const float fx = nx - float(x0);
  const float tx = fx * fx * (3.f - 2.f * fx);
  const uint64_t hx0 = seed ^ (uint64_t(x0) * 0x45d9f3bULL);
  const uint64_t hx1 = seed ^ (uint64_t(x0 + 1) * 0x45d9f3bULL);
  auto hash01 = [](uint64_t k) -> float {
    return static_cast<float>(Mix(k) & 0xFFFFFFu) * (1.f / 16777215.f);
  };
  const float a = hash01(hx0 ^ kHy0);
  const float b = hash01(hx1 ^ kHy0);
  const float c = hash01(hx0 ^ kHy1);
  const float d = hash01(hx1 ^ kHy1);
  const float noise = a + (b - a) * tx + (c - a) * kTy + (a - b - c + d) * tx * kTy;
  j += (noise - 0.5f) * 12.f;
  return j;
}

inline float WaterlineAtX(float baseWl, float x, uint64_t seed) {
  // Shore noise is for the flats. Never let it flood the dike or village.
  if (!std::isfinite(baseWl) || !std::isfinite(x)) return kDikeTop;
  return std::min(kDikeTop, baseWl + ShoreJog(x, seed));
}

inline bool HasFlag(uint64_t bits, Flag f) {
  return (bits & static_cast<uint64_t>(f)) != 0;
}
inline void SetFlag(uint64_t& bits, Flag f) { bits |= static_cast<uint64_t>(f); }
inline bool HasFlag2(uint64_t bits, Flag2 f) {
  return (bits & static_cast<uint64_t>(f)) != 0;
}
inline void SetFlag2(uint64_t& bits, Flag2 f) { bits |= static_cast<uint64_t>(f); }
inline void ClearFlag2(uint64_t& bits, Flag2 f) { bits &= ~static_cast<uint64_t>(f); }

inline int ClampInt(int v, int a, int b) { return std::max(a, std::min(b, v)); }

inline const char* Utf8Next(const char* s, int* cp) {
  if (!s || !*s) {
    if (cp) *cp = 0;
    return s;
  }
  const auto* p = reinterpret_cast<const unsigned char*>(s);
  if (*p < 0x80) {
    if (cp) *cp = *p;
    return s + 1;
  }
  if ((*p & 0xE0) == 0xC0 && (p[1] & 0xC0) == 0x80) {
    if (cp) *cp = ((*p & 0x1F) << 6) | (p[1] & 0x3F);
    return s + 2;
  }
  if ((*p & 0xF0) == 0xE0 && (p[1] & 0xC0) == 0x80 && (p[2] & 0xC0) == 0x80) {
    if (cp) *cp = ((*p & 0x0F) << 12) | ((p[1] & 0x3F) << 6) | (p[2] & 0x3F);
    return s + 3;
  }
  if ((*p & 0xF8) == 0xF0 && (p[1] & 0xC0) == 0x80 && (p[2] & 0xC0) == 0x80 &&
      (p[3] & 0xC0) == 0x80) {
    if (cp) *cp = ((*p & 0x07) << 18) | ((p[1] & 0x3F) << 12) | ((p[2] & 0x3F) << 6) | (p[3] & 0x3F);
    return s + 4;
  }
  if (cp) *cp = 0xFFFD;
  return s + 1;
}

inline void CollectCodepoints(const char* s, std::vector<int>& out) {
  if (!s) return;
  while (*s) {
    int cp = 0;
    s = Utf8Next(s, &cp);
    if (cp > 0) out.push_back(cp);
  }
}

}  // namespace tide
