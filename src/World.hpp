#pragma once

#include "Content.hpp"
#include "Geometry.hpp"

#include <array>
#include <string>
#include <vector>

namespace tide {

// flags2 bits 16..57 hold crop/recipe milestones; bit 58 persists an unclaimed
// meteor reward without adding a record to the append-compatible save format.
constexpr uint64_t kPendingMeteorShard = 1ull << 58;

enum class FestivalClaimCode { Claimed, AlreadyClaimed, InventoryFull, BalanceFull, InvalidContext };
enum class FishingSupplyCode { Purchased, InvalidOffer, StaleRevision, InvalidContext, Busy, InsufficientFunds, InventoryFull };
struct FishingSupplyOffer { int id; ItemId item; int price; };
constexpr int64_t kFishingSupplyRevision = 2;

constexpr int kInvSlots = 24;

struct InvSlot {
  ItemId id = ItemId::None;
  int count = 0;
  int day = 0;
  uint8_t quality = 0;
};

// Effects per serving. The inventory preview and consumption use the same
// rules. Only the fifth and earlier star fruits can extend maximum health.
struct FoodEffect {
  int stamina = 0;
  int hp = 0;
  BuffId buff = BuffId::None;
  int days = 0;
  int maxHpGain = 0;
};

struct CookingIngredient {
  ItemId item = ItemId::None;
  int required = 0;
  int owned = 0;
  int starred = 0;
  int highestQuality = 0;
};

struct CookingPlan {
  std::array<CookingIngredient, 3> ingredients{};
  int ingredientCount = 0;
  bool available = false;
  std::string reason;
  std::array<InvSlot, kInvSlots> inventory{};
};

struct Plot {
  PlotKind kind = PlotKind::ClamBed;
  Vec2 pos{};
  bool occupied = false;
  int plantDay = 0;
  int lastTendDay = 0;
  float growth = 0;
  int dirtyDays = 0;
  bool ruined = false;
  ItemId crop = ItemId::None;
};

struct Rock {
  Vec2 pos{};
  bool flipped = false;
  bool replaced = true;
  bool looted = false;
  ItemId hide = ItemId::None;
};

struct Bubble {
  Vec2 pos{};
  bool dug = false;
};

struct DriftBit {
  Vec2 pos{};
  ItemId item = ItemId::None;
  bool taken = false;
};

struct Npc {
  NpcId id = NpcId::Chen;
  Vec2 pos{};
  int relation = 0;
  int lastTalkDay = -1;
  bool met = false;
  bool visitingShop = false;
  uint8_t heartSeen = 0;
  int giftsThisWeek = 0;
  int giftWeek = -1;
};

enum class InteractKind : uint8_t {
  None,
  Npc,
  Plot,
  Rock,
  Bubble,
  Drift,
  Bed,
  Stove,
  Journal,
  SitDike,
  ShellBed,
  Sand,
  Boat,
  ShopCounter,
  StrangePlant,
  Bird,
  Farm,
  QuestBoard,
  DoorHome,
  DoorShop,
  DoorOut,
  ShippingBin,
  FestivalStall,
  DoorMine,
  DoorCoop,
  DoorBarn,
  DoorSmith,
  DoorCarpenter,
  DoorSaloon,
  DoorHall,
  DoorMuseum,
  DoorGreenhouse,
  MineRock,
  MineLadder,
  MineMob,
  Animal,
  FishSpot,
  BundleBoard,
  MuseumCase,
  Craft,
  Chest,
  FruitTree,
  TravelCart,
  Pet,
  Horse,
  Child,
  SmithAnvil,
  CarpenterDesk,
  SaloonBar,
  Scarecrow,
  FishPond,
  DoorHutch,
  HutchPen,
  DoorCellar,
  Cask,
  Hive,
  Tapper,
  Keg,
  Jar,
  MushroomBox,
  Elevator,
  Minecart,
  Incubator,
  AutoFeeder,
  SewerStatue,
  WizardDoor,
  MovieDoor,
  JojaDoor,
  IslandWarp,
  VolcanoDoor,
  QiBoard,
  RecycleBin,
  DesertBus,
  QuarryRock,
  GrandpaShrine,
  WalnutBush,
  Forge,
  LavaKettleUse,
  DarkShrine,
  MovieSeat,
  JojaCounter,
  ElderShop,
  SkullDoor,
  COUNT
};

struct Interactable {
  InteractKind kind = InteractKind::None;
  Vec2 pos{};
  float radius = 28;
  const char* verb = "";
  const char* title = "";
  int index = 0;
  int animalArea = -1;  // 0: coop, 1: barn; non-animal/legacy sentinel
};

// Per-command successful commits only. Not stored in World or serialized.
enum class ActionCommitKind { None, SatDown, RockReplaced, ShellBedGathered, BubbleDug,
  SandDug, DriftPicked, NpcTalked, TelevisionViewed, CropPlanted, CropWatered,
  CropHarvested, CatPetted, MineRockBroken, MineDescended };
struct ActionCommitFact {
  ActionCommitKind kind = ActionCommitKind::None;
  InteractKind targetKind = InteractKind::None;
  int targetIndex = -1;
  Scene originScene = Scene::Overworld;
  MineKind originMineKind = MineKind::Town;
  Vec2 actor{}, target{};
  NpcId npc = NpcId::COUNT;
  ItemId item = ItemId::None;
  CropId cropBefore = CropId::None, cropAfter = CropId::None;
  int floorBefore = 0, floorAfter = 0;
};

struct AnimalRef {
  int area = -1;
  int index = -1;
};

struct AnimalPresence {
  AnimalRef ref{};
  Scene scene = Scene::Coop;
  Vec2 pos{};
  float radius = 12.f;
  Vec2 indoors{};  // Projected stall, including while grazing. Never serialized.
};

struct BuildingBase {
  Vec2 pos{};
  float left = 0, right = 0, top = 0, bottom = 0;
};

std::array<BuildingBase, 7> SharedBuildingBases(LayoutId layout = kCurrentLayoutId);
bool SharedBuildingContains(Vec2 at, float margin = 0.f, LayoutId layout = kCurrentLayoutId);

struct FarmTile {
  bool tilled = false;
  bool watered = false;
  bool fertilized = false;
  bool sprinkler = false;
  CropId crop = CropId::None;
  int stage = 0;
  uint8_t fertTier = 0;
  uint8_t sprinklerTier = 0;
  uint8_t quality = 0;
  bool giant = false;
  bool speedGro = false;

  bool HasSprinkler() const { return sprinkler || sprinklerTier > 0; }
  void ClearCrop() {
    crop = CropId::None;
    stage = 0;
    fertilized = false;
    fertTier = 0;
    speedGro = false;
    giant = false;
  }
};

struct MineRock {
  Vec2 pos{};
  bool broken = false;
  ItemId drop = ItemId::None;
};

struct MineMob {
  Vec2 pos{};
  float hp = 20.f;
  bool dead = false;
  MobKind kind = MobKind::SlimeGreen;
  Vec2 home{};
  Vec2 attackTarget{};
  float maxHp = 0.f; // initialized lazily for legacy saves and test fixtures
  float phase = 0.f;
  float cooldown = 1.2f;
  float windup = 0.f;
  float fleeTime = 0.f;
  bool fleeChecked = false;
  bool fleeing = false;
  bool fled = false;
};

struct Animal {
  AnimalKind kind = AnimalKind::Chicken;
  Vec2 pos{};
  bool fed = false;
  bool produceReady = false;
  int mood = 50;
  bool petted = false;
  bool outside = false;
  bool incubating = false;
  int incubateDays = 0;

  bool CanCare() const { return !incubating; }
  bool CanCollect() const { return CanCare() && produceReady; }
  bool NeedsCare(bool grazing) const {
    return CanCare() && (produceReady || (!fed && !grazing) || !petted);
  }
  int MoodAfterPet() const { return !CanCare() || petted ? mood : ClampInt(mood + 12, 0, 100); }
  static uint8_t QualityAt(int value) { return value >= 80 ? 2 : (value >= 50 ? 1 : 0); }
  const char* CareVerb(bool grazing) const {
    if (!NeedsCare(grazing)) return "查看";
    if (CanCollect()) return "收";
    return fed || grazing ? "摸" : "喂";
  }
};

struct Machine {
  MachineKind kind = MachineKind::Keg;
  Vec2 pos{};
  ItemId input = ItemId::None;
  ItemId output = ItemId::None;
  int startDay = -1;
  int readyDay = -1;
};

struct Chest {
  Vec2 pos{};
  Scene scene = Scene::Home;
  std::array<InvSlot, kChestSlots> slots{};
};

enum class HeartPendingKind : uint8_t { None = 0, Legacy = 1, Dedicated = 2 };
constexpr std::array<NpcId, 3> kDedicatedHeartNpcs{{NpcId::Zhou, NpcId::Ji, NpcId::Hai}};
inline int DedicatedHeartIndex(NpcId id) {
  for (int i = 0; i < 3; ++i) if (kDedicatedHeartNpcs[i] == id) return i;
  return -1;
}

struct FruitTree {
  Vec2 pos{};
  int stage = 3;
  bool tapped = true;
  bool harvested = false;
  bool blocked = false;
  ItemId sapKind = ItemId::Sap;
  int sapReadyAbsDay = -1;
};

struct Cask {
  ItemId item = ItemId::None;
  int startDay = -1;
};

struct Bundle {
  std::array<ItemId, kBundleSlots> need{};
  std::array<int, kBundleSlots> have{};
  bool done = false;
};

struct Quest {
  QuestKind kind = QuestKind::None;
  NpcId from = NpcId::Chen;
  NpcId talkTo = NpcId::Zhen;
  ItemId item = ItemId::Clam;
  int qty = 1;
  int reward = 12;
  bool accepted = false;
  bool completed = false;
};

struct Toast {
  std::string text;
  float age = 0;
};

// Per-command outcome only; not part of World or the save format.
enum class ZhenSaleOutcome { NoGoods, Sold, BalanceLimit };
struct ZhenSaleReport {
  int64_t soldCount = 0;
  int64_t notBoughtCount = 0;
  int64_t notFreshCount = 0;
  int gained = 0;
  ZhenSaleOutcome outcome = ZhenSaleOutcome::NoGoods;
};

// On-demand bed preview. No field here is persisted or added to frame snapshots.
// Before tideTimesKnown, clients must not display the low-tide wake timestamp.
struct SleepPreview {
  bool valid = false;
  Clock wake{};
  int daysAhead = 0;
  bool tideTimesKnown = false;
  std::string opportunityId;
  std::string opportunityText;
  std::string preparationText;
};

enum class FishingPhase { Idle, Active, Paused, Terminal };
enum class FishingBaitKind { None, Standard, Deluxe };
enum class FishingCode { Idle, Active, Paused, Restored, Caught, Escaped, Cancelled,
  NotAtSpot, UnsupportedScene, Busy, Exhausted, NoFish, InvalidArgument,
  StaleSession, InventoryFull, ConditionsChanged, LegendAlreadyCaught, RecoveryCancelled };
const char* FishingCodeName(FishingCode code);
struct FishingAward { ItemId item = ItemId::None; int count = 0; uint8_t quality = 0; int day = 0; };
struct FishingResult {
  bool ok = false, replayed = false;
  FishingCode code = FishingCode::Idle;
  std::string message;
  std::vector<FishingAward> awards;
  int baitCost = 0, xpDelta = 0;
  bool legendChanged = false;
  // Runtime transaction facts. A hook may be gone by the time the
  // receipt is rendered, or a different one may now have priority.
  ItemId hookUsed = ItemId::None;
  bool hookBroke = false, windowClosed = false;
  int hookRemaining = 0;
};
struct FishingSession {
  FishingPhase phase = FishingPhase::Idle;
  uint64_t id = 0;
  int spot = -1, floor = 0;
  Scene scene = Scene::Overworld;
  MineKind mineKind = MineKind::Town;
  Vec2 actor{};
  // Runtime only. The selected hotbar slot and inventory already persist;
  // RecoverFishing reconstructs these fields without a new save record.
  FishingBaitKind baitKind = FishingBaitKind::None;
  int baitSlot = -1;
  ItemId baitSlotItem = ItemId::None;
  int baitSlotCount = 0;
  FishingResult last;
};

// Per-command facts only; these types add no persistent World fields.
enum class MuseumDonationCode { Ready, Donated, InvalidCabinet, InvalidItem, WrongCabinet,
  NotOwned, AlreadyDonated, CabinetFull, RewardInventoryFull };
const char* MuseumDonationCodeName(MuseumDonationCode code);
struct MuseumDonationPreview {
  MuseumDonationCode code = MuseumDonationCode::InvalidItem;
  int cabinet = -1;
  ItemId item = ItemId::None;
  int consumeSlot = -1, consumeCountBefore = 0;
  uint8_t consumeQuality = 0;
  int consumeDay = 0;
  ItemId rewardItem = ItemId::None;
  int rewardCount = 0;
  int totalBefore = 0, artifactsBefore = 0, mineralsBefore = 0;
};
struct MuseumDonationResult {
  MuseumDonationCode code = MuseumDonationCode::InvalidItem;
  MuseumDonationPreview preview;
  int consumedCount = 0, totalAfter = 0, artifactsAfter = 0, mineralsAfter = 0, xpDelta = 0;
  std::string message;
};
enum class GeodeOpenCode { Opened, NotOwned, InventoryFull };
const char* GeodeOpenCodeName(GeodeOpenCode code);
struct GeodeOpenResult {
  GeodeOpenCode code = GeodeOpenCode::NotOwned;
  ItemId item = ItemId::None;
  std::string message;
};
struct BinLedgerEntry {
  ItemId id = ItemId::None;
  uint8_t quality = 0;
  int count = 0;
  int unitPrice = 0;
  int subtotal = 0;
};
struct BinSettlementReport {
  int settleDay = -1;
  int totalEarned = 0;
  int totalItems = 0;
  std::vector<BinLedgerEntry> entries;
};

struct World {
  friend bool MigrateWorldLayout(World&, LayoutId, LayoutId, LayoutLoadReport*);
  LayoutId layoutId = kCurrentLayoutId;
  // Time and tide.
  uint64_t seed = 1;
  Clock clock;
  DayForecast forecast;
  TideInfo tide;
  TidePhase lastPhase = TidePhase::High;

  // Player.
  Vec2 player{160, 236};
  float facing = 0;
  float fatigue = 0;
  float stamina = kStaminaMax;
  float hp = kHpMax;
  float hpMax = kHpMax;
  bool inBoat = false;
  bool hasBoat = false;
  bool sitting = false;
  bool moving = false;
  bool coopOn = false;
  Vec2 coopPos{168, 236};
  float coopFacing = 0;
  bool coopMoving = false;
  std::array<int, (int)SkillId::COUNT> skillXp{};
  std::array<uint8_t, (int)SkillId::COUNT> skillProf{};
  std::array<uint8_t, (int)SkillId::COUNT> skillProf5{};
  std::array<uint8_t, (int)SkillId::COUNT> skillProf10{};
  std::array<int, (int)ToolId::COUNT> toolTier{};

  // Economy and ecology.
  int money = 86;
  int eco = 0;
  float ecology = 0.72f;
  std::array<InvSlot, kInvSlots> inv{};
  uint64_t flags = 0;
  uint64_t flags2 = 0;
  int forageCount = 0;
  int wineJarsLeft = kWineJarCharges;

  // Places and creatures.
  std::vector<Plot> plots;
  std::vector<Rock> rocks;
  std::vector<Bubble> bubbles;
  std::vector<DriftBit> drift;
  std::vector<Npc> npcs;

  int shopVisitsWinter = 0;
  int winterUniqueVisitors = 0;
  uint64_t winterVisitorMask = 0;
  int birdDaysLeft = -1;
  int diaryCount = 0;
  int qiangBuildDay = -1;
  bool shopOpenToday = false;
  int lastVisitorMinute = -999;
  bool strangePlantGrown = false;
  int lastLowSpawnDay = -1;
  int lastHighSpawnDay = -1;
  int shellDigsToday = 0;
  int sandDigsToday = 0;
  NpcId spouseId = NpcId::COUNT;
  NpcId datingId = NpcId::COUNT;
  int marriedDays = 0;
  int mineFloor = 0;
  int lastPetDay = -1;
  int petHearts = 0;
  int houseLevel = 0;
  int storyStage = 0;
  ItemId pondFish = ItemId::None;
  bool pondRoe = false;
  bool scarecrowOnFarm = false;
  ItemId hutchCritter = ItemId::None;
  bool hutchReady = false;
  std::array<Cask, 3> casks{};
  std::string pendingHeart;
  // Persisted recipient and typed identity; generic/old pending text stays exact.
  NpcId pendingHeartNpc = NpcId::COUNT;
  HeartPendingKind pendingHeartKind = HeartPendingKind::None;
  int pendingHeartThreshold = 0;
  int pendingHeartRevision = 0;
  std::array<uint8_t, 3> dedicatedHeartDelivered{};
  bool hasLegacyHeartArchive = false;
  NpcId legacyHeartArchiveNpc = NpcId::COUNT;
  std::string legacyHeartArchiveText;
  std::array<FarmTile, kFarmCols * kFarmRows> farm{};
  std::array<FarmTile, kGhCols * kGhRows> ghFarm{};
  std::array<Quest, 4> quests{};
  std::vector<MineRock> mineRocks;
  std::vector<MineMob> mineMobs;
  uint32_t mineStorySeen = 0;
  float mineAttackCooldown = 0.f;
  std::vector<Animal> coopAnimals;
  std::vector<Animal> barnAnimals;
  std::vector<Chest> chests;
  std::vector<FruitTree> fruitTrees;
  std::array<Bundle, kBundleCount> bundles{};
  std::array<ItemId, kMuseumSlots> museum{};
  int museumN = 0;
  Scene scene = Scene::Overworld;
  Vec2 overworldPos{160, 236};
  int hotbarSel = 0;
  std::array<InvSlot, kBinSlots> bin{};

  FarmLayout farmLayout = FarmLayout::Standard;
  MineKind mineKind = MineKind::Town;
  int mineElevator = 0;
  int luckToday = 0;
  int walnuts = 0;
  int grandpaCandles = 0;
  int skillResets = 0;
  int weddingOn = -1;
  int childCount = 0;
  uint32_t legendCaught = 0;
  uint64_t achBits = 0;
  std::array<uint8_t, kLostBookN> lostBooks{};
  std::array<uint8_t, kSecretNoteN> secretNotes{};
  std::array<ItemId, 2> rings{};
  ItemId shoes = ItemId::None;
  ItemId weaponEq = ItemId::WeaponPole;
  std::vector<Machine> machines;
  std::array<FarmTile, kIslandFarmN> islandFarm{};
  bool autoCollect = false;
  int jojaBought = 0;
  NpcId movieGuest = NpcId::COUNT;
  int movieDay = -1;
  int secretEvent = 0;
  uint64_t cookLearned = ~0ull;
  uint64_t cookLearnedHi = ~0ull;
  FishingSession fishingSession{};
  uint64_t fishingSequence = 0;
  int fishGameId = -1;
  float fishGameBar = 0.35f;
  float fishGameProg = 0;
  float fishPos = 0.5f;
  int appearance = 0;
  int hiveN = 0;
  bool hiveHasFlower = false;
  int mushroomCaveDay = 0;
  ItemId lastFish = ItemId::None;
  uint8_t lastFishQuality = 0;
  bool lastFishTreasure = false;
  bool lastFishTrash = false;
  int desertVisits = 0;
  int qiQuests = 0;
  int furnitureOwned = 0;
  int wallpaper = 0;
  int floorStyle = 0;
  bool lavaWet = false;
  int forgeUses = 0;
  int festLootDay = -1;
  bool fenceOk = false;
  BuffId foodBuff = BuffId::None;
  int foodBuffDays = 0;

  std::vector<Toast> toasts;
  std::string thought;
  int knockoutCount = 0;
  int rescueCount = 0;
  int quarryDigsToday = 0;
  int walnutBushToday = 0;
  BinSettlementReport lastBinSettlement{};

  void Init(uint64_t worldSeed);
  void InitForLayout(uint64_t worldSeed, LayoutId layout);
  void Tick(float dtReal, bool timeFlowing, float timeScale);
  void AdvanceTo(float minuteOfDay, int addDays);
  SleepPreview PreviewSleep(int kind) const;
  bool TrySleep(int kind, std::string* message = nullptr);

  int CountItem(ItemId id) const;
  bool CanAddItem(ItemId id, int n, int day, uint8_t quality = 0) const;
  int AddItem(ItemId id, int n, int day, uint8_t quality = 0);
  bool TakeItem(ItemId id, int n);
  int TakeAnyGift(ItemId preferred);

  Interactable Query(Vec2 pos, bool skipOverworldNpcs = false) const;
  std::string Act(const Interactable& it, std::string* dialogSpeaker, ActionCommitFact* commit = nullptr);
  int MissingFestivalSlots() const;
  FestivalClaimCode TryClaimFestival(Vec2 actor, std::string* message);
  static bool FishingSupplyOfferFor(int64_t offerId, FishingSupplyOffer* offer);
  FishingSupplyCode FishingSupplyStatus(int64_t offerId, int64_t revision) const;
  FishingSupplyCode BuyFishingSupply(int64_t offerId, int64_t revision);
  std::vector<AnimalPresence> AnimalPresences() const;
  bool AnimalPresenceAt(AnimalRef ref, AnimalPresence* out) const;
  std::string ActAnimalAt(AnimalRef ref, Vec2 actor, std::string* dialogSpeaker);

  bool CanWalk(Vec2 p) const;
  bool CanTraverse(Vec2 from, Vec2 to) const;
  float WaterlineY() const;

  std::vector<Line> Talk(NpcId id, bool gift);
  bool TryGift(NpcId id, std::vector<Line>* lines);

  CookingPlan PlanCooking(int recipeIndex) const;
  bool TryCook(int recipeIndex, std::string* msg);
  FoodEffect FoodFor(ItemId id) const;
  bool TryEatSlot(int slot, std::string* msg);
  bool TryEatSelected(std::string* msg);
  bool TryDiscardSelected(std::string* msg);
  bool TryEquipSelected(std::string* msg);
  float MoveSpeedMultiplier() const;
  float AttackCooldownSeconds() const;
  bool WearingRing(ItemId id) const;
  float PickupRadius() const;
  float MineLightRadius() const;
  int SellToZhen(std::string* msg, ZhenSaleReport* report = nullptr);
  int SellAtShop(std::string* msg);
  bool TrySpendStamina(float cost, std::string* blocked);
  void RestoreStamina();
  bool TryMarry(NpcId id, std::string* msg);
  bool TryDate(NpcId id, std::string* msg);
  bool TryAcceptQuest(int index, std::string* msg);
  bool TryTurnInQuest(int index, std::string* msg);
  bool TryChooseProfession(SkillId id, bool ten, int branch, std::string* msg);
  int PendingProfession(bool* ten) const;
  bool HasProf(SkillId id, bool ten, int branch) const;
  int HeartsOfNpc(NpcId id) const;
  bool TideForecastUnlocked() const;
  void EnterScene(Scene s);
  void ExitInterior();
  bool TryShipSelected(std::string* msg, int count = -1);
  // The book works on an explicit basket or bin slot without changing the hotbar.
  int ShippingDestination(int slot, int quantity, std::string* msg = nullptr) const;
  bool TryShipSlot(int slot, int quantity, std::string* msg);
  bool TryReclaimBin(int slot, int quantity, std::string* msg);
  int PendingBinIncome() const;
  void SettleBin();
  void SettleBinAt(int settleDay);
  ItemId HotbarItem() const;
  bool IsFestivalToday() const;
  int SkillLevel(SkillId id) const;
  void AddSkillXp(SkillId id, int xp);
  void GenerateMineFloor();
  bool TryTakeMineElevator(int floor, std::string* msg);
  void KnockOut();
  bool TryUpgradeTool(ToolId id, std::string* msg);
  bool TryUpgradeWeapon(std::string* msg);
  static bool ToolUpgradeSpec(int tier, ItemId* bar, int* barCount, int* pay);
  static bool WeaponUpgradeSpec(ItemId equipped, ItemId* next, ItemId* bar, int* barCount, int* pay);
  bool TrySmelt(std::string* msg);
  bool TryCraftIndex(int recipeIndex, std::string* msg);
  static constexpr int kCartSeedPrice = 24;
  ItemId CartSeedOffer() const;
  bool TryDonateBundle(std::string* msg);
  bool TryDonateMuseum(std::string* msg, int cabinet = -1);
  MuseumDonationPreview PreviewMuseumDonation(int cabinet, ItemId item) const;
  MuseumDonationResult DonateMuseum(int cabinet, ItemId item);
  GeodeOpenResult OpenGeode();
  int BundlesDone() const;
  FarmTile* FarmAt(int index, bool greenhouse);
  const FarmTile* FarmAt(int index, bool greenhouse) const;

  int ValueOf(ItemId id, int fresh, uint8_t quality) const;
  float Perfection() const;
  int GrandpaScore() const;
  bool TryCatchFish(std::string* msg);
  int PickFishIndex() const;
  float FishingStaminaCost() const;
  FishingResult TryBeginFishing(int spotIndex);
  FishingResult StepFishing(uint64_t session, int axis, float dt);
  FishingResult ConfirmFishing(uint64_t session);
  FishingResult CancelFishing(uint64_t session);
  FishingResult PauseFishing(uint64_t session);
  FishingResult ResumeFishing(uint64_t session);
  FishingResult RecoverFishing();
  FishingBaitKind PreparedFishingBait() const;
  FishingBaitKind SelectedFishingBait() const;
  ItemId FishingBaitItem() const;
  int FishingBaitSlot() const;
  int FishingBaitRemaining() const;
  float FishingProgressLossRate() const;
  // Active fish only. Negative means no known time cutoff before midnight.
  float FishingWindowSeconds() const;
  const char* FishingBaitEffectText() const;
  // Next cast follows the current slot, including after a terminal result.
  const char* PreparedFishingBaitEffectText() const;
  float FishingBarHalfWidth() const;
  bool FishingInside() const;
  bool SimulateFishGame(int fishIndex, int skill, int rodTier, uint64_t rngSeed) const;
  bool TryResetSkills(std::string* msg);
  bool TryDivorce(std::string* msg);
  bool TryEraseMemory(std::string* msg);
  static int JojaMembershipPrice();
  static int JojaRepairPrice(int which);
  bool TryJoinJoja(std::string* msg);
  bool TryBuyJojaRepair(int which, std::string* msg);
  static constexpr int kWoodPrice = 12;
  static constexpr int kGreenhousePrice = 350;
  static constexpr int kGreenhouseWood = 40;
  bool TryBuyWood(int count, std::string* msg = nullptr);
  bool TryBuildGreenhouse(std::string* msg);
  bool TryInstallGoldenClock(std::string* msg);
  bool TryBuyKeepsake(std::string* msg);
  bool TryInviteMovie(NpcId id, std::string* msg);
  bool TryChangeAppearance(int look, std::string* msg);
  bool TryDarkShrine(std::string* msg);
  bool TryQiQuest(std::string* msg);
  bool TryCollectWalnut(std::string* msg);
  bool TryForge(std::string* msg);
  bool TryDouseLava(std::string* msg);
  bool TryPlaceMachine(MachineKind kind, std::string* msg);
  bool TryHarvestMachine(int index, std::string* msg);
  const Animal* IncubatingEgg() const;
  bool TryIncubate(std::string* msg);
  bool TryPetAnimal(int barn, int index, std::string* msg);
  bool TryLetOutAnimals(std::string* msg);
  bool TryBringInAnimals(std::string* msg);
  bool UnlockAchievement(int id, const char* name);
  int AchievementCount() const;
  bool HasGrownCrop(CropId crop) const;
  bool HasCookedRecipe(int recipe) const;
  void TickPlayDaily();
  std::string ActPlayKind(const Interactable& it);
  void ApplySprinklers();
  void TryFormGiantCrops(bool greenhouse);
  void TriggerSecret(int id);
  bool HasPendingMeteorShard() const;
  bool TryCollectMeteorShard(std::string* msg = nullptr);
  void StartFishGame();
  void TickFishGame(float dt, float holdDir);
  int MuseumArtifactCount() const;
  int MuseumMineralCount() const;
  bool TryDiscoverBook(int i);
  bool TryDiscoverNote(int i);
  int GrowNeed(CropId c) const;
  bool FarmReady(const FarmTile& tile) const;
  const char* FarmVerb(const FarmTile& tile) const;
  CropId FarmPlantingCrop(bool greenhouse) const;
  uint8_t RollQuality(bool forage, bool fertilized, int fertTier) const;
  uint8_t RollQuality(bool forage, bool fertilized, int fertTier, uint64_t salt) const;
  ItemId AnimalProduct(AnimalKind k) const;
  void RefreshCombatHp();
  bool FruitTreeSpaceClear(int index) const;
  Place PlayPlace(InteractKind k) const;
  void TickFarmDaily();
  void TickFarmDaily(bool prevRain);
  void TickAnimalsDaily();
  void TickAnimalsDaily(bool yesterdayGrazeOk);
  std::string ActFarmTile(FarmTile& t, bool greenhouse, ActionCommitFact* commit = nullptr);

  bool Save(const std::string& path) const;
  bool Load(const std::string& path, LayoutLoadReport* report = nullptr);

  void Discover(const std::string& msg);
  void TickMineCombat(float dt);
  void MineStory(int chapter);
  float MineIncomingDamage() const;
  void UnlockJournalFromFlags();
  void CheckSeasonAchievements();
  void PoseForShot(float minute, Weather weather, Vec2 at);

  int AbsDay() const { return AbsoluteDay(clock); }

 private:
  void AdvanceDay();
  void OnTideEdge(TidePhase before, TidePhase after);
  void RefreshRocks();
  void SpawnDrift();
  void SpawnHighDrift();
  void SpawnBubbles();
  void TickPlotsDaily();
  void UpdateNpcs();
  void MaybeShopVisitor();
  void PutBackForgottenRocks();
  bool ShopHours() const;
  void RefreshQuests();
  void RefreshStoryQuest();
  bool NoteTalkQuest(NpcId id);
  void MaybeFinishBoat();
  void MaybeHeartEvent(Npc& n);
  void ClearPendingHeart();
  void DeferInvalidDedicated12();
  void InitBundles();
  void InitAnimals();
  ItemId MineDropForFloor(int floor, Rng& rng) const;
  bool LoadInPlace(const std::string& path, LayoutLoadReport* report = nullptr);
  void InitBaseForLoad(uint64_t worldSeed, LayoutId layout);
  float ToolStaminaScale(ToolId id) const;
  bool TakeSelectedItem(ItemId expected, int n = 1);
  std::string ActCarpenter();
  Vec2 ExitPosFor(Scene was) const;
};

}  // namespace tide
