// Playbook: every numbered checklist item against live World + catalogs.

#include "Catalog.hpp"
#include "World.hpp"
#include "test_paths.hpp"

#include <cstdio>
#include <cstring>
#include <array>
#include <string>
#include <vector>

using namespace tide;

static int gFails = 0;

#define CHECK(cond)                                                               \
  do {                                                                            \
    if (!(cond)) {                                                                \
      std::printf("FAIL  %s:%d  %s\n", __FILE__, __LINE__, #cond);                \
      ++gFails;                                                                   \
    }                                                                             \
  } while (0)

static void ClearInv(World& w) {
  for (auto& s : w.inv) s = {};
}

static void Hold(World& w, ItemId id, int n = 1, uint8_t q = 0) {
  ClearInv(w);
  CHECK(w.AddItem(id, n, w.AbsDay(), q) >= n);
  w.hotbarSel = 0;
}

template <size_t N>
static bool SameInventory(const std::array<InvSlot, N>& a, const std::array<InvSlot, N>& b) {
  for (size_t i = 0; i < N; ++i)
    if (a[i].id != b[i].id || a[i].count != b[i].count || a[i].day != b[i].day ||
        a[i].quality != b[i].quality)
      return false;
  return true;
}

static Npc* FindNpc(World& w, NpcId id) {
  for (auto& n : w.npcs)
    if (n.id == id) return &n;
  return nullptr;
}

int main() {
  CHECK(sizeof(ItemId) == 2);
  CHECK((int)ItemId::COUNT > (int)ItemId::NAMED_COUNT);
  CHECK((int)CropId::COUNT - 1 == 30);
  CHECK(PlantableCropCount() >= 30);
  CHECK((int)NpcId::COUNT == 28);
  CHECK(CropCount() == 28);
  CHECK(SeasonalCropCount() == 28);
  CHECK(CropsInSeason(Season::Spring) == 7);
  CHECK(CropsInSeason(Season::Summer) == 7);
  CHECK(CropsInSeason(Season::Autumn) == 7);
  CHECK(CropsInSeason(Season::Winter) == 7);
  CHECK(CropCanGiant(CropId::Pumpkin) && CropCanGiant(CropId::Melon) && CropCanGiant(CropId::Cauli));
  CHECK(CropGrowsIn(CropId::Ancient, Season::Winter));
  CHECK(FurnitureCount() >= 100);
  CHECK(RecipeTargetCount() >= 80);
  CHECK(kMuseumSlots >= 106);
  CHECK(kArtifactN == 53 && kMineralN == 53);
  CHECK(kLostBookN == 21 && kSecretNoteN == 25);
  CHECK(kAchievementN >= 40);
  CHECK(kWalnutGoal == 130);
  CHECK(kVolcanoFloors == 10);
  CHECK(kMineTownFloors == 120);
  CHECK(kHeartMax >= 12);
  CHECK(kMarryHearts == 12);
  CHECK(kGiftsPerWeek == 2);
  CHECK(kWeddingDelayDays == 3);
  CHECK(kDaysPerSeason == 28);
  CHECK(kDaysPerYear == 112);
  CHECK(kQualityTiers == 4);

  int fest = 0;
  for (int d = 1; d <= kDaysPerYear; ++d)
    if (IsFestivalDay(d)) fest++;
  CHECK(fest == 12);
  CHECK(FestivalDayCount() == 12);
  CHECK(IsNightMarketDay(84 + 15) && IsNightMarketDay(84 + 16) && IsNightMarketDay(84 + 17));
  CHECK(IsLanternFestival(71));
  CHECK(std::strcmp(FestivalName(13), "蛋节") == 0);
  CHECK(std::strcmp(FestivalName(24), "花舞") == 0);

  int marryN = 0, maleN = 0, femaleN = 0;
  for (int i = 0; i < (int)NpcId::COUNT; ++i) {
    const auto id = static_cast<NpcId>(i);
    if (!NpcCanMarry(id)) continue;
    marryN++;
    if (NpcIsMale(id)) maleN++;
    else femaleN++;
  }
  CHECK(marryN == 12);
  CHECK(maleN == 6 && femaleN == 6);

  int nR = 0;
  Recipes(&nR);
  CHECK(nR >= 80);
  int nJ = 0;
  JournalPages(&nJ);
  CHECK(nJ >= 21);

  CHECK(FishSpeciesCount() == kFishSpeciesN + kLegendFishN);
  CHECK(LegendFishCount() == 5);
  int legends = 0;
  for (int i = 0; i < FishSpeciesCount(); ++i)
    if (FishIsLegend(i)) legends++;
  CHECK(legends == 5);

  CHECK(WeaponKindOf(ItemId::Sword) == WeaponKind::Sword);
  CHECK(WeaponKindOf(ItemId::Dagger) == WeaponKind::Dagger);
  CHECK(WeaponKindOf(ItemId::Hammer) == WeaponKind::Hammer);
  CHECK(WeaponKindOf(ItemId::Sling) == WeaponKind::Sling);

  for (int i = 0; i < (int)FarmLayout::Beach + 1; ++i) {
    const auto L = static_cast<FarmLayout>(i);
    CHECK(FarmLayoutName(L)[0] != 0);
    CHECK(FarmLayoutTillable(L) > 0);
  }
  CHECK(FarmLayoutAllowsSprinkler(FarmLayout::Standard));
  CHECK(!FarmLayoutAllowsSprinkler(FarmLayout::Beach));

  World w;
  w.Init(1);
  CHECK((int)w.npcs.size() == 28);
  CHECK(GetItem(ItemId::Clam).sellPrice > 0);
  CHECK(GetItem(static_cast<ItemId>((int)ItemId::ArtFirst)).name != nullptr);
  CHECK(w.coopAnimals.size() >= 4);
  CHECK(w.barnAnimals.size() >= 4);

  // 1) Crops, quality, giant, greenhouse, scarecrow, sprinkler, Speed-Gro, fruit trees.
  {
    int planted = 0;
    for (int c = 1; c < (int)CropId::COUNT; ++c) {
      const auto id = static_cast<CropId>(c);
      CHECK(CropSeedOf(id) != ItemId::None);
      CHECK(CropHarvestOf(id) != ItemId::None);
      CHECK(CropName(id)[0] != 0);
      planted++;
    }
    CHECK(planted == 30);

    w.farm[0] = {};
    w.farm[0].tilled = true;
    w.farm[0].watered = true;
    w.farm[0].crop = CropId::Greens;
    w.farm[0].stage = 3;
    w.stamina = kStaminaMax;
    w.player = FarmCellPos(0, 0);
    const int before = w.CountItem(CropHarvestOf(CropId::Greens));
    CHECK(w.Act(w.Query(w.player), nullptr).find("收") != std::string::npos);
    CHECK(w.CountItem(CropHarvestOf(CropId::Greens)) > before);

    const int p0 = w.ValueOf(ItemId::CropGreens, 0, 0);
    const int p1 = w.ValueOf(ItemId::CropGreens, 0, 1);
    const int p2 = w.ValueOf(ItemId::CropGreens, 0, 2);
    const int p3 = w.ValueOf(ItemId::CropGreens, 0, 3);
    CHECK(p0 < p1 && p1 < p2 && p2 < p3);

    w.clock.day = 57;
    for (int r = 0; r < 3; ++r)
      for (int c = 0; c < 3; ++c) {
        auto& t = w.farm[r * kFarmCols + c];
        t.crop = CropId::Pumpkin;
        t.stage = w.GrowNeed(CropId::Pumpkin);
        t.giant = false;
      }
    bool giant = false;
    for (int n = 0; n < 80 && !giant; ++n) {
      w.TryFormGiantCrops(false);
      giant = w.farm[0].giant;
      if (!giant) w.clock.day = 57 + (n % 20);
    }
    CHECK(w.farm[0].giant);

    w.clock.day = 85;
    w.ghFarm[0] = {};
    w.ghFarm[0].tilled = true;
    w.ghFarm[0].watered = true;
    w.ghFarm[0].crop = CropId::Greens;
    w.ghFarm[0].stage = 1;
    w.AdvanceTo(6 * 60.f, 1);
    CHECK(w.ghFarm[0].crop == CropId::Greens);

    w.farm[10] = {};
    w.farm[10].tilled = true;
    w.farm[10].crop = CropId::Radish;
    w.farm[10].stage = 1;
    w.scarecrowOnFarm = true;
    SetFlag(w.flags, Flag::HasScarecrow);
    const CropId kept = w.farm[10].crop;
    for (int i = 0; i < 5; ++i) w.AdvanceTo(6 * 60.f, 1);
    CHECK(w.farm[10].crop == kept);

    w.farmLayout = FarmLayout::Standard;
    w.farm[1] = {};
    w.farm[1].tilled = true;
    w.farm[1].sprinkler = true;
    w.farm[1].sprinklerTier = 2;
    w.farm[2] = {};
    w.farm[2].tilled = true;
    w.ApplySprinklers();
    CHECK(w.farm[1].watered);
    CHECK(w.farm[2].watered);
    CHECK(w.farm[0].watered);
    w.farm[9] = {};
    w.farm[9].tilled = true;
    w.farm[9].sprinkler = true;
    w.farm[9].sprinklerTier = 1;
    w.farm[8] = {};
    w.farm[8].tilled = true;
    w.farm[8].watered = false;
    w.ApplySprinklers();
    CHECK(w.farm[8].watered);
    w.farm[20] = {};
    w.farm[20].tilled = true;
    w.farm[20].sprinklerTier = 3;
    w.farm[20].sprinkler = true;
    w.farm[22] = {};
    w.farm[22].tilled = true;
    w.farm[22].watered = false;
    w.ApplySprinklers();
    CHECK(w.farm[22].watered);
    w.farmLayout = FarmLayout::Beach;
    w.farm[3] = {};
    w.farm[3].tilled = true;
    w.farm[3].sprinkler = false;
    Hold(w, ItemId::SprinklerKit, 1);
    w.stamina = kStaminaMax;
    w.player = FarmCellPos(3, 0);
    CHECK(w.Act(w.Query(FarmCellPos(3, 0)), nullptr).find("海滩") != std::string::npos);
    w.farmLayout = FarmLayout::Standard;

    w.clock.day = 1;
    w.farm[5] = {};
    w.farm[5].tilled = true;
    w.farm[5].watered = true;
    w.farm[5].crop = CropId::Greens;
    w.farm[5].stage = 0;
    w.farm[5].speedGro = true;
    w.AdvanceTo(6 * 60.f, 1);
    CHECK(w.farm[5].stage >= 2);

    CHECK(w.FruitTreeSpaceClear(0));
    const int st0 = w.fruitTrees[0].stage;
    w.fruitTrees[0].stage = 1;
    w.fruitTrees[1].pos = w.fruitTrees[0].pos;
    CHECK(!w.FruitTreeSpaceClear(0));
    w.TickPlayDaily();
    CHECK(w.fruitTrees[0].stage == 1);
    w.fruitTrees[1].pos = FruitTreePos(1);
    CHECK(w.FruitTreeSpaceClear(0));
    w.TickPlayDaily();
    CHECK(w.fruitTrees[0].stage >= 2);
    w.fruitTrees[0].stage = st0;
  }

  // Sidelines: hive / keg / jar / pond / mushroom / tapper / recycle.
  {
    Hold(w, ItemId::HiveKit, 1);
    std::string m;
    CHECK(w.TryPlaceMachine(MachineKind::Hive, &m));
    CHECK(ProcessJar(ItemId::CropGreens) == ItemId::Pickle);
    CHECK(ProcessJar(ItemId::CropMelon) == ItemId::Jam);
    CHECK(ProcessKeg(ItemId::CropMelon) == ItemId::Wine);
    w.farm[0].crop = CropId::Straw;
    w.TickPlayDaily();
    CHECK(w.hiveHasFlower);
    for (auto& mach : w.machines)
      if (mach.kind == MachineKind::Hive) {
        mach.output = ItemId::Honey;
        mach.readyDay = w.AbsDay();
      }
    const int honey0 = w.CountItem(ItemId::Honey);
    CHECK(w.TryHarvestMachine(0, &m));
    CHECK(w.CountItem(ItemId::Honey) > honey0);
    Hold(w, ItemId::JarKit, 1);
    CHECK(w.TryPlaceMachine(MachineKind::Jar, &m));
    Hold(w, ItemId::CropGreens, 1);
    CHECK(w.TryHarvestMachine((int)w.machines.size() - 1, &m));
    w.machines.back().readyDay = w.AbsDay();
    CHECK(w.TryHarvestMachine((int)w.machines.size() - 1, &m));
    CHECK(w.CountItem(ItemId::Pickle) >= 1);
    Hold(w, ItemId::KegKit, 1);
    CHECK(w.TryPlaceMachine(MachineKind::Keg, &m));
    Hold(w, ItemId::CropMelon, 1);
    w.hotbarSel = 0;
    CHECK(w.TryHarvestMachine((int)w.machines.size() - 1, &m));
    Hold(w, ItemId::Trash, 1);
    w.TryPlaceMachine(MachineKind::Recycle, &m);
    w.TryHarvestMachine((int)w.machines.size() - 1, &m);
    Hold(w, ItemId::Fish, 1);
    w.player = FishPondPlace().pos;
    CHECK(w.Act(w.Query(w.player), nullptr).find("塘") != std::string::npos || w.pondFish != ItemId::None);
    if (w.pondFish == ItemId::None) {
      Interactable pond;
      pond.kind = InteractKind::FishPond;
      (void)w.Act(pond, nullptr);
    }
    CHECK(w.pondFish != ItemId::None);
    w.AdvanceTo(6 * 60.f, 1);
    CHECK(w.pondRoe);
    const int mush0 = w.CountItem(ItemId::Mushroom);
    w.mushroomCaveDay = 2;
    w.AdvanceTo(6 * 60.f, 1);
    CHECK(w.CountItem(ItemId::Mushroom) > mush0);
    CHECK(SapOfTree(0) == ItemId::MapleSyrup && SapOfTree(1) == ItemId::OakResin &&
          SapOfTree(2) == ItemId::PineTar);
  }

  // 2) Animals: all kinds, mood, feed, pet, incubator, pasture.
  {
    CHECK(w.AnimalProduct(AnimalKind::Chicken) == ItemId::Egg);
    CHECK(w.AnimalProduct(AnimalKind::Duck) == ItemId::DuckEgg);
    CHECK(w.AnimalProduct(AnimalKind::BrownChicken) == ItemId::BrownEgg);
    CHECK(w.AnimalProduct(AnimalKind::VoidChicken) == ItemId::VoidEgg);
    CHECK(w.AnimalProduct(AnimalKind::Cow) == ItemId::Milk);
    CHECK(w.AnimalProduct(AnimalKind::Sheep) == ItemId::Wool);
    CHECK(w.AnimalProduct(AnimalKind::Rabbit) == ItemId::RabbitFoot);
    CHECK(w.AnimalProduct(AnimalKind::Pig) == ItemId::Truffle);
    CHECK(w.AnimalProduct(AnimalKind::Dinosaur) == ItemId::DinoEgg);
    std::string m;
    CHECK(w.TryPetAnimal(0, 0, &m));
    CHECK(w.coopAnimals[0].petted);
    // Successful pasture requires daytime and non-rainy weather.
    w.clock.minute = 6 * 60.f;
    w.forecast.weather = Weather::Clear;
    CHECK(w.TryLetOutAnimals(&m));
    Hold(w, ItemId::DinoEgg, 1);
    CHECK(w.TryIncubate(&m));
    bool dino = false;
    for (const auto& a : w.barnAnimals)
      if (a.kind == AnimalKind::Dinosaur && a.incubating) dino = true;
    CHECK(dino);
    SetFlag(w.flags, Flag::HasAutoFeed);
    w.coopAnimals[0].fed = false;
    w.AdvanceTo(6 * 60.f, 1);
    CHECK(w.coopAnimals[0].mood >= 0);
    for (int i = 0; i < 3; ++i) w.AdvanceTo(6 * 60.f, 1);
    bool hatched = false;
    for (const auto& a : w.barnAnimals)
      if (a.kind == AnimalKind::Dinosaur && !a.incubating) hatched = true;
    CHECK(hatched);
    World hungry;
    hungry.Init(22);
    hungry.flags &= ~static_cast<uint64_t>(Flag::HasAutoFeed);
    hungry.autoCollect = false;
    const int mood0 = hungry.coopAnimals[0].mood;
    hungry.coopAnimals[0].fed = false;
    hungry.coopAnimals[0].petted = false;
    hungry.coopAnimals[0].outside = false;
    hungry.TickAnimalsDaily();
    CHECK(hungry.coopAnimals[0].mood < mood0);
    CHECK(!hungry.coopAnimals[0].produceReady);
  }

  // 3) Mines 120 / elevator / chest / skull / volcano / weapons / rings / slime.
  {
    w.mineKind = MineKind::Town;
    w.mineFloor = 5;
    w.GenerateMineFloor();
    CHECK(w.mineElevator >= 5);
    CHECK((int)w.mineRocks.size() >= 6);
    w.mineFloor = 10;
    w.GenerateMineFloor();
    CHECK(w.mineRocks[0].drop == ItemId::Geode);
    w.mineFloor = 120;
    w.GenerateMineFloor();
    CHECK(w.mineFloor == 120);
    w.mineFloor = 200;
    w.GenerateMineFloor();
    CHECK(w.mineFloor == kMineTownFloors);

    w.mineKind = MineKind::Skull;
    w.mineFloor = 1;
    w.GenerateMineFloor();
    CHECK(w.mineMobs[0].kind == MobKind::Mummy || w.mineMobs[0].kind == MobKind::Skeleton ||
          w.mineMobs[0].kind == MobKind::Serpent);
    w.mineKind = MineKind::Volcano;
    w.mineFloor = 11;
    w.GenerateMineFloor();
    CHECK(w.mineFloor == kVolcanoFloors);
    w.scene = Scene::Volcano;
    w.mineFloor = 3;
    w.lavaWet = false;
    Interactable lad;
    lad.kind = InteractKind::MineLadder;
    CHECK(w.Act(lad, nullptr).find("熔岩") != std::string::npos);
    std::string m;
    Hold(w, ItemId::LavaKettle, 1);
    CHECK(w.TryDouseLava(&m));
    CHECK(w.lavaWet);
    w.mineFloor = 10;
    Hold(w, ItemId::PrismShard, 1);
    CHECK(w.TryForge(&m));
    CHECK(w.weaponEq == ItemId::GalaxyBlade);

    w.rings[0] = ItemId::RingAtk;
    w.rings[1] = ItemId::RingDef;
    w.shoes = ItemId::ShoeMine;
    CHECK(WeaponKindOf(w.weaponEq) == WeaponKind::Sword);
    w.weaponEq = ItemId::Sword;
    for (int i = 0; i < (int)ToolId::COUNT; ++i) w.toolTier[i] = 4;
    Hold(w, ItemId::CopperBar, 5);
    w.money = 200;
    w.scene = Scene::Smith;
    w.stamina = kStaminaMax;
    CHECK(w.Act(w.Query(InteriorAnvil().pos), nullptr).find("兵") != std::string::npos);
    CHECK(w.weaponEq == ItemId::WeaponCopper);

    w.EnterScene(Scene::Hutch);
    Hold(w, ItemId::SlimeEgg, 1);
    CHECK(w.Act(w.Query(InteriorHutchPen().pos), nullptr).find("史莱姆") != std::string::npos);
    w.hutchReady = true;
    CHECK(w.Act(w.Query(InteriorHutchPen().pos), nullptr).find("球") != std::string::npos);
    w.ExitInterior();
  }

  // 4) Fishing minigame, rod/bait/hook, seasons, 5 legends once, treasure, recycle, crab.
  {
    CHECK(w.SimulateFishGame(0, 0, 0, 1));
    CHECK(w.SimulateFishGame(LegendFishIndex(0), 10, 4, 1));
    CHECK(std::strcmp(FishName(LegendFishIndex(0)), "潮王") == 0);
    CHECK(std::strcmp(FishName(LegendFishIndex(1)), "堤坝鲈") == 0);
    CHECK(std::strcmp(FishName(LegendFishIndex(2)), "暴雨鳗") == 0);
    CHECK(std::strcmp(FishName(LegendFishIndex(3)), "矿脉鱼") == 0);
    CHECK(std::strcmp(FishName(LegendFishIndex(4)), "沙漠骨鱼") == 0);
    bool spots[6] = {};
    for (int i = 0; i < FishSpeciesCount(); ++i) spots[(int)FishLocation(i)] = true;
    CHECK(spots[(int)FishSpotKind::River] && spots[(int)FishSpotKind::Lake] &&
          spots[(int)FishSpotKind::Ocean] && spots[(int)FishSpotKind::Mine] &&
          spots[(int)FishSpotKind::Sewer] && spots[(int)FishSpotKind::Desert]);
    w.skillXp[(int)SkillId::Fishing] = 6000;
    w.toolTier[(int)ToolId::Rod] = 4;
    w.scene = Scene::Overworld;
    struct Leg {
      int idx;
      int day;
      float minute;
      Weather weather;
      Vec2 pos;
      Scene sc;
    };
    const Leg legs[] = {
        {LegendFishIndex(0), 85, 21 * 60.f, Weather::Rain, {400.f, 180.f}, Scene::Overworld},
        {LegendFishIndex(1), 29, 8 * 60.f, Weather::Clear, {100.f, 180.f}, Scene::Overworld},
        {LegendFishIndex(2), 10, 12 * 60.f, Weather::Clear, {80.f, 50.f}, Scene::Mine},
        {LegendFishIndex(3), 90, 10 * 60.f, Weather::Clear, {200.f, 310.f}, Scene::Overworld},
        {LegendFishIndex(4), 60, 13 * 60.f, Weather::Clear, {80.f, 50.f}, Scene::Desert},
    };
    for (const auto& L : legs) {
      CHECK(L.idx >= 0);
      w.clock.day = L.day;
      w.clock.minute = L.minute;
      w.forecast.weather = L.weather;
      w.scene = L.sc;
      bool placed=false;for(const auto& spot:FishSpots(w.layoutId))if(spot.water==FishLocation(L.idx)){w.scene=spot.scene;w.player=spot.place.pos;placed=true;break;}
      CHECK(placed);
      ClearInv(w);
      w.AddItem(ItemId::BaitDeluxe, 4, w.AbsDay());
      std::string msg;
      const uint32_t before = w.legendCaught;
      CHECK(w.TryCatchFish(&msg));
      CHECK(w.legendCaught != before);
    }
    int caughtN = 0;
    for (uint32_t b = w.legendCaught; b; b >>= 1) caughtN += int(b & 1u);
    CHECK(caughtN == 5);
    // Manual fishing now requires a legal spot/session and bounded frames.
    w.scene = Scene::Overworld; w.player = FishSpotPlace().pos;
    w.clock.day = 1; w.clock.minute = 600; w.forecast.weather = Weather::Clear;
    w.stamina = kStaminaMax;
    CHECK(w.TryBeginFishing(0).ok);
    CHECK(w.fishingSession.phase == FishingPhase::Active);
    for (int frame = 0; frame < 10; ++frame) w.TickFishGame(0.05f, 0.f);
    CHECK(w.fishGameBar > 0.f);
    w.CancelFishing(w.fishingSession.id);
    CHECK(w.TryBeginFishing(0).ok);
    CHECK(w.fishingSession.phase == FishingPhase::Active);
    w.fishGameProg = 0.7f;
    w.fishPos = 0.92f;
    w.fishGameBar = 0.08f;
    for (int frame = 0; frame < 7; ++frame) w.TickFishGame(0.05f, 0.f);
    CHECK(w.fishGameProg < 0.7f);
    CHECK(std::strcmp(RodTierDisplay(0), "竹竿") == 0);
    CHECK(std::strstr(RodTierDisplay(2), "玻") != nullptr);
  }

  // 5) Social: 28 NPCs, hearts, gifts, marriage delay, joja vs hall.
  {
    w.Init(2);
    CHECK((int)w.npcs.size() == 28);
    CHECK(CanMarry(NpcId::Chen) && !CanMarry(NpcId::Jun) && !CanMarry(NpcId::Po));
    Npc* z = FindNpc(w, NpcId::Zhen);
    CHECK(z);
    z->relation = 0;
    Hold(w, ItemId::FlowerClam, 5);
    std::vector<Line> lines;
    CHECK(w.TryGift(NpcId::Zhen, &lines));
    CHECK(w.TryGift(NpcId::Zhen, &lines));
    CHECK(!w.TryGift(NpcId::Zhen, &lines));
    CHECK(GiftTasteOf(NpcId::Zhen, ItemId::FlowerClam) == GiftTaste::Love);
    CHECK(GiftTasteOf(NpcId::Chen, ItemId::Trash) == GiftTaste::Hate);
    CHECK(GiftTasteOf(NpcId::Chen, ItemId::Stone) == GiftTaste::Dislike);
    CHECK(GiftTasteOf(NpcId::Chen, ItemId::FriedEgg) == GiftTaste::Like);
    CHECK(GiftTasteOf(NpcId::Chen, ItemId::Tea) == GiftTaste::Neutral);

    w.clock.day = NpcBirthdayDay(NpcId::Po);
    const int rel0 = FindNpc(w, NpcId::Po)->relation;
    Hold(w, ItemId::BoiledClam, 1);
    CHECK(w.TryGift(NpcId::Po, &lines));
    CHECK(FindNpc(w, NpcId::Po)->relation - rel0 >= GiftRelationBoost(NpcId::Po, ItemId::BoiledClam));

    Npc* friendNpc = FindNpc(w, NpcId::Po);
    const int talk0 = friendNpc->relation;
    Interactable talk;
    talk.kind = InteractKind::Npc;
    talk.index = int(friendNpc - w.npcs.data());
    w.Act(talk, nullptr);
    CHECK(friendNpc->relation >= talk0 + 5);
    const int talk1 = friendNpc->relation;
    w.Act(talk, nullptr);
    CHECK(friendNpc->relation == talk1);
    friendNpc->relation = kFriendHeartMax * kRelationPerHeart;
    w.Act(talk, nullptr);
    CHECK(w.HeartsOfNpc(NpcId::Po) <= kFriendHeartMax);

    FindNpc(w, NpcId::Zhen)->relation = kMarryHearts * kRelationPerHeart;
    Hold(w, ItemId::Keepsake, 1);
    std::string msg;
    CHECK(w.TryMarry(NpcId::Zhen, &msg));
    CHECK(!HasFlag(w.flags, Flag::Married));
    for (int i = 0; i < kWeddingDelayDays; ++i) w.AdvanceTo(6 * 60.f, 1);
    CHECK(HasFlag(w.flags, Flag::Married));
    CHECK(w.fenceOk);
    CHECK(w.coopAnimals[0].fed);
    w.marriedDays = kMarryDaysToChild;
    for (int i = 0; i < kMarryDaysToChild; ++i) w.AdvanceTo(6 * 60.f, 1);
    CHECK(HasFlag(w.flags, Flag::HasChild));
    w.marriedDays = kMarryDaysToChild * 2;
    w.AdvanceTo(6 * 60.f, 1);
    CHECK(w.childCount >= 2 || HasFlag(w.flags, Flag::ChildDove));
    Interactable kid;
    kid.kind = InteractKind::Child;
    CHECK(w.Act(kid, nullptr).find("鸽子") != std::string::npos);
    CHECK(w.TryDivorce(&msg));
    CHECK(HasFlag(w.flags, Flag::Divorced));
    CHECK(w.TryEraseMemory(&msg));

    World hall;
    hall.Init(3);
    for (auto& b : hall.bundles) {
      b.have = {1, 1, 1};
      b.done = true;
    }
    CHECK(hall.BundlesDone() == 6);
    SetFlag(hall.flags, Flag::HasGreenhouse);

    World bun;
    bun.Init(31);
    bun.inv[0] = {ItemId::Clam, 1, bun.AbsDay()};
    bun.hotbarSel = 0;
    CHECK(bun.TryDonateBundle(&msg));
    bun.inv[0] = {ItemId::FlowerClam, 1, bun.AbsDay()};
    CHECK(bun.TryDonateBundle(&msg));
    bun.inv[0] = {ItemId::RazorClam, 1, bun.AbsDay()};
    CHECK(bun.TryDonateBundle(&msg));
    CHECK(HasFlag(bun.flags, Flag::HasMinecart));

    World jo;
    jo.Init(4);
    jo.money = 50000;
    CHECK(jo.TryJoinJoja(&msg));
    Hold(jo, ItemId::Clam, 1);
    CHECK(!jo.TryDonateBundle(&msg));
    CHECK(jo.TryBuyJojaRepair(1, &msg));
    CHECK(HasFlag(jo.flags, Flag::HasGreenhouse));

    World ks;
    ks.Init(12);
    ks.money = 5000;
    ks.forecast.weather = Weather::Clear;
    CHECK(!ks.TryBuyKeepsake(&msg));
    ks.forecast.weather = Weather::Rain;
    CHECK(ks.TryBuyKeepsake(&msg));
    CHECK(ks.CountItem(ItemId::Keepsake) >= 1);
    CHECK(ks.money == 0);
  }

  // 6) Museum 53+53, books, notes, achievements, cooking.
  {
    World stair;
    stair.Init(5);
    for (int i = 0; i < 5; ++i) {
      Hold(stair, static_cast<ItemId>((int)ItemId::ArtFirst + i), 1);
      std::string sm;
      CHECK(stair.TryDonateMuseum(&sm));
    }
    CHECK(stair.CountItem(ItemId::SeedGreens) >= 8);

    World mu;
    mu.Init(5);
    for (int i = 0; i < kArtifactN; ++i) {
      Hold(mu, static_cast<ItemId>((int)ItemId::ArtFirst + i), 1);
      std::string m;
      CHECK(mu.TryDonateMuseum(&m));
    }
    CHECK(mu.MuseumArtifactCount() == 53);
    for (int i = 0; i < kMineralN; ++i) {
      Hold(mu, static_cast<ItemId>((int)ItemId::MinFirst + i), 1);
      std::string m;
      CHECK(mu.TryDonateMuseum(&m));
    }
    CHECK(mu.MuseumMineralCount() == 53);
    for (int i = 0; i < kLostBookN; ++i) {
      if (!mu.lostBooks[i]) CHECK(mu.TryDiscoverBook(i));
      CHECK(mu.lostBooks[i] != 0);
      CHECK(!mu.TryDiscoverBook(i));
    }
    for (int i = 0; i < kSecretNoteN; ++i) {
      if (!mu.secretNotes[i]) CHECK(mu.TryDiscoverNote(i));
      CHECK(mu.secretNotes[i] != 0);
      CHECK(!mu.TryDiscoverNote(i));
    }
    for (int i = 0; i < kAchievementN; ++i) mu.UnlockAchievement(i, AchievementName(i));
    CHECK(mu.AchievementCount() >= 40);
    int plated = 0, buffed = 0, rn = 0;
    const Recipe* rs = Recipes(&rn);
    for (int i = 0; i < rn; ++i) {
      if (rs[i].plated) plated++;
      if (rs[i].buff != BuffId::None) buffed++;
    }
    CHECK(buffed >= 20);
    CHECK(plated >= 1);
    int cookI = -1;
    for (int i = 0; i < rn; ++i)
      if (rs[i].buff != BuffId::None && rs[i].need[0] != ItemId::None) {
        cookI = i;
        break;
      }
    if (cookI >= 0) {
      Hold(mu, rs[cookI].need[0], 8);
      if (rs[cookI].need[1] != ItemId::None) mu.AddItem(rs[cookI].need[1], 4, mu.AbsDay());
      std::string cm;
      if (mu.TryCook(cookI, &cm)) {
        // Cooking creates a meal; the effect starts only when the meal is eaten.
        CHECK(mu.foodBuff == BuffId::None);
        int mealSlot = -1;
        for (int s = 0; s < kInvSlots; ++s)
          if (mu.inv[s].id == rs[cookI].result && mu.inv[s].count > 0) {
            mealSlot = s;
            break;
          }
        CHECK(mealSlot >= 0);
        if (mealSlot >= 0) {
          mu.hotbarSel = mealSlot;
          CHECK(mu.TryEatSelected(&cm));
          CHECK(mu.foodBuff == rs[cookI].buff);
          CHECK(mu.foodBuffDays == (rs[cookI].plated ? 2 : 1));
        }
      }
    }
  }

  // Eating is transactional and each buff changes its corresponding rule.
  {
    World eat;
    eat.Init(601);
    eat.inv = {};
    const Recipe* recipes = nullptr;
    int recipeN = 0;
    recipes = Recipes(&recipeN);
    int buffRecipe = -1;
    for (int i = 0; i < recipeN; ++i)
      if (recipes[i].buff == BuffId::Speed) { buffRecipe = i; break; }
    CHECK(buffRecipe >= 0);
    if (buffRecipe >= 0) {
      const Recipe& r = recipes[buffRecipe];
      for (int j = 0; j < 3; ++j)
        if (r.need[j] != ItemId::None && r.qty[j] > 0) eat.AddItem(r.need[j], r.qty[j], eat.AbsDay());
      std::string m;
      CHECK(eat.TryCook(buffRecipe, &m));
      CHECK(eat.foodBuff == BuffId::None);
      int slot = -1;
      for (int i = 0; i < kInvSlots; ++i)
        if (eat.inv[i].id == r.result && eat.inv[i].count > 0) slot = i;
      CHECK(slot >= 0);
      if (slot >= 0) {
        eat.hotbarSel = slot;
        CHECK(eat.TryEatSelected(&m));
        CHECK(eat.foodBuff == BuffId::Speed && eat.foodBuffDays == (r.plated ? 2 : 1));
        CHECK(eat.TryEatSelected(&m) == false);
      }
    }

    // A recipe that repeats an ingredient must require the summed quantity,
    // and a failed attempt must leave every slot untouched.
    World dup;
    dup.Init(602);
    dup.inv = {};
    int dupRecipe = -1;
    for (int i = 0; i < recipeN; ++i)
      if (recipes[i].need[0] != ItemId::None && recipes[i].need[0] == recipes[i].need[1] &&
          recipes[i].qty[0] + recipes[i].qty[1] > 1) { dupRecipe = i; break; }
    if (dupRecipe < 0) {
      // Keep this assertion explicit if the recipe table changes: duplicate
      // ingredient handling is a required contract, not an incidental case.
      CHECK(false);
    } else {
      const Recipe& r = recipes[dupRecipe];
      dup.AddItem(r.need[0], r.qty[0] + r.qty[1] - 1, dup.AbsDay());
      const auto before = dup.inv;
      std::string m;
      CHECK(!dup.TryCook(dupRecipe, &m));
      CHECK(SameInventory(before, dup.inv));
    }
  }

  // Each food effect reaches the rule it advertises, using paired worlds with
  // identical seeds and state so the comparisons stay deterministic.
  {
    World plain;
    plain.Init(610);
    plain.scene = Scene::Mine;
    plain.mineFloor = 12;
    plain.GenerateMineFloor();
    plain.weaponEq = ItemId::Sword;
    plain.mineMobs[0].hp = 1000.f;
    plain.mineMobs[0].dead = false;
    World attack = plain;
    attack.foodBuff = BuffId::Attack;
    Interactable mob{InteractKind::MineMob, attack.mineMobs[0].pos, 12.f, "打", "怪", 0};
    Interactable mobPlain = mob;
    const float hpBefore = plain.mineMobs[0].hp;
    plain.Act(mobPlain, nullptr);
    attack.Act(mob, nullptr);
    CHECK(hpBefore - attack.mineMobs[0].hp > hpBefore - plain.mineMobs[0].hp);

    World defense = plain;
    defense.hp = 1000.f;
    defense.hpMax = 1000.f;
    defense.foodBuff = BuffId::Defense;
    World noDefense = plain;
    noDefense.hp = 1000.f;
    noDefense.hpMax = 1000.f;
    noDefense.Act(mobPlain, nullptr);
    defense.Act(mob, nullptr);
    CHECK(1000.f - defense.hp < 1000.f - noDefense.hp);

    World mining;
    mining.Init(611);
    mining.scene = Scene::Mine;
    mining.mineRocks = {MineRock{{80.f, 50.f}, false, ItemId::CopperOre}};
    mining.inv = {};
    mining.stamina = kStaminaMax;
    World miningBuff = mining;
    miningBuff.foodBuff = BuffId::Mining;
    Interactable rock{InteractKind::MineRock, {80.f, 50.f}, 10.f, "敲", "矿石", 0};
    mining.Act(rock, nullptr);
    miningBuff.Act(rock, nullptr);
    CHECK(miningBuff.CountItem(ItemId::CopperOre) > mining.CountItem(ItemId::CopperOre));

    World fishing;
    fishing.Init(612);
    fishing.scene = Scene::Overworld; fishing.player = FishSpotPlace().pos;
    fishing.clock.minute = 600; fishing.forecast.weather = Weather::Clear;
    CHECK(fishing.TryBeginFishing(0).ok);
    CHECK(fishing.fishingSession.phase == FishingPhase::Active);
    fishing.fishGameBar = 0.5f;
    fishing.fishPos = 0.70f;
    fishing.fishGameProg = 0.5f;
    World fishingBuff = fishing;
    fishingBuff.foodBuff = BuffId::Fishing;
    for (int frame = 0; frame < 2; ++frame) {
      fishing.TickFishGame(0.05f, 0.f);
      fishingBuff.TickFishGame(0.05f, 0.f);
    }
    CHECK(fishingBuff.fishGameProg > fishing.fishGameProg);

    CHECK(plain.MoveSpeedMultiplier() == 1.f);
    plain.foodBuff = BuffId::Speed;
    CHECK(plain.MoveSpeedMultiplier() > 1.f);
    CHECK(plain.AttackCooldownSeconds() < 0.56f);

    int normalHigh = 0, luckyHigh = 0;
    for (uint64_t seed = 1; seed <= 256; ++seed) {
      World a, b;
      a.Init(seed);
      b.Init(seed);
      b.foodBuff = BuffId::Luck;
      if (a.RollQuality(false, false, 0) >= 2) normalHigh++;
      if (b.RollQuality(false, false, 0) >= 2) luckyHigh++;
    }
    CHECK(luckyHigh > normalHigh);
  }

  // Skills 0-10 + professions + increasing reset.
  {
    World sk;
    sk.Init(6);
    for (int i = 0; i < (int)SkillId::COUNT; ++i) sk.AddSkillXp(static_cast<SkillId>(i), 6000);
    CHECK(sk.SkillLevel(SkillId::Farming) == 10);
    std::string m;
    CHECK(sk.TryChooseProfession(SkillId::Farming, false, 1, &m));
    CHECK(sk.TryChooseProfession(SkillId::Farming, true, 1, &m));
    CHECK(sk.ValueOf(ItemId::CropGreens, 0, 0) > SellPrice(ItemId::CropGreens, 0, 0));
    CHECK(sk.ValueOf(ItemId::Wine, 0, 0) > SellPrice(ItemId::Wine, 0, 0));
    CHECK(sk.TryChooseProfession(SkillId::Mining, false, 1, &m));
    CHECK(sk.TryChooseProfession(SkillId::Mining, true, 1, &m));
    CHECK(sk.ValueOf(ItemId::CopperBar, 0, 0) > SellPrice(ItemId::CopperBar, 0, 0));
    CHECK(sk.TryChooseProfession(SkillId::Foraging, false, 1, &m));
    CHECK(sk.ValueOf(ItemId::Wood, 0, 0) > SellPrice(ItemId::Wood, 0, 0));
    CHECK(sk.TryChooseProfession(SkillId::Fishing, false, 1, &m));
    CHECK(sk.TryChooseProfession(SkillId::Fishing, true, 1, &m));
    CHECK(sk.ValueOf(ItemId::Fish, 0, 0) > SellPrice(ItemId::Fish, 0, 0));
    CHECK(sk.TryChooseProfession(SkillId::Combat, false, 1, &m));
    CHECK(sk.TryChooseProfession(SkillId::Combat, true, 2, &m));
    sk.RefreshCombatHp();
    CHECK(sk.hpMax >= kHpMax + 5.f * 10.f + 15.f + 25.f);
    sk.money = 10000;
    CHECK(sk.TryResetSkills(&m));
    CHECK(sk.skillResets == 1);
    sk.money = 10000;
    CHECK(!sk.TryResetSkills(&m));
    sk.money = 20000;
    CHECK(sk.TryResetSkills(&m));
    CHECK(sk.skillResets == 2);
    CHECK(sk.TryChooseProfession(SkillId::Farming, false, 1, &m));
    CHECK(sk.TryChooseProfession(SkillId::Farming, true, 2, &m));
    CHECK(sk.GrowNeed(CropId::Greens) < CropDays(CropId::Greens));
  }

  // House 3 + furniture + 7 farm types already catalog-checked.
  {
    World h;
    h.Init(7);
    h.money = 5000;
    h.AddItem(ItemId::Wood, 200, h.AbsDay());
    h.AddItem(ItemId::Stone, 80, h.AbsDay());
    h.EnterScene(Scene::Carpenter);
    for (int i = 0; i < 8; ++i) h.Act(h.Query(InteriorDesk().pos), nullptr);
    CHECK(h.houseLevel == 3);
    Hold(h, ItemId::GoldenClockKit, 1);
    CHECK(h.Act(h.Query(InteriorDesk().pos), nullptr).find("金钟") != std::string::npos);
    CHECK(HasFlag(h.flags, Flag::GoldenClock));
    h.Act(h.Query(InteriorDesk().pos), nullptr);
    CHECK(h.wallpaper >= 0 && h.floorStyle >= 0);
    h.EnterScene(Scene::Home);
    Interactable cellar;
    cellar.kind = InteractKind::DoorCellar;
    CHECK(h.Act(cellar, nullptr).find("坛") != std::string::npos || h.scene == Scene::Cellar);
    CHECK(FarmLayoutNightMonsters(FarmLayout::Wilderness));
    CHECK(!FarmLayoutNightMonsters(FarmLayout::Standard));
    CHECK(FarmLayoutFishBonus(FarmLayout::River) > FarmLayoutFishBonus(FarmLayout::Standard));
    CHECK(FarmLayoutForageBonus(FarmLayout::Forest) > FarmLayoutForageBonus(FarmLayout::Standard));
    CHECK(FarmLayoutOreBonus(FarmLayout::Hilltop) > FarmLayoutOreBonus(FarmLayout::Standard));
    CHECK(FarmLayoutTillable(FarmLayout::FourCorners) < FarmLayoutTillable(FarmLayout::Standard));
  }

  // Late game: grandpa 4 candles, walnuts 130, island, secrets, qi, movie, wizard.
  {
    World g;
    g.Init(8);
    g.money = 80000;
    for (int i = 0; i < (int)SkillId::COUNT; ++i) g.AddSkillXp(static_cast<SkillId>(i), 6000);
    for (auto& n : g.npcs) n.relation = kFriendHeartMax * kRelationPerHeart;
    g.museumN = 80;
    SetFlag(g.flags, Flag::Married);
    SetFlag(g.flags, Flag::HasGreenhouse);
    CHECK(g.GrandpaScore() >= 16);
    g.clock.year = 2;
    g.clock.day = kDaysPerYear;
    g.AdvanceTo(6 * 60.f, 1);
    CHECK(HasFlag(g.flags, Flag::GrandpaEval));
    CHECK(g.grandpaCandles == 4);

    std::string m;
    for (int i = 0; i < kWalnutGoal; ++i) CHECK(g.TryCollectWalnut(&m));
    CHECK(g.walnuts == kWalnutGoal);
    CHECK(!g.TryCollectWalnut(&m));
    CHECK(HasFlag(g.flags, Flag::IslandOpen));
    g.islandFarm[0].tilled = true;
    g.islandFarm[0].crop = CropId::Ancient;
    g.islandFarm[0].watered = true;
    g.islandFarm[0].stage = 1;
    g.clock.day = 85;
    g.AdvanceTo(6 * 60.f, 1);
    CHECK(g.islandFarm[0].crop == CropId::Ancient);

    g.TriggerSecret(1);
    CHECK(HasFlag2(g.flags2, Flag2::EventUfo));
    g.TriggerSecret(2);
    CHECK(HasFlag2(g.flags2, Flag2::EventWitch));
    g.TriggerSecret(3);
    CHECK(HasFlag2(g.flags2, Flag2::EventMeteor));
    g.TriggerSecret(4);
    CHECK(HasFlag(g.flags, Flag::SecretOwl));
    CHECK(g.TryQiQuest(&m));
    CHECK(HasFlag(g.flags, Flag::CasinoOpen));
    CHECK(g.TryInviteMovie(NpcId::Zhen, &m));
    CHECK(m.find(MovieTitle(GetSeason(g.clock.day))) != std::string::npos);
    g.clock.day = 40;
    CHECK(g.TryInviteMovie(NpcId::Lin, &m));
    CHECK(m.find(MovieTitle(Season::Summer)) != std::string::npos ||
          m.find(MovieTitle(GetSeason(g.clock.day))) != std::string::npos);
    CHECK(g.TryChangeAppearance(2, &m));
    CHECK(g.appearance == 2);
    CHECK(g.TryDarkShrine(&m));
    CHECK(g.luckToday >= -2 && g.luckToday <= 2);

    for (int i = 0; i < kAchievementN; ++i) g.UnlockAchievement(i, AchievementName(i));
    for (int i = 0; i < kLostBookN; ++i) g.TryDiscoverBook(i);
    for (int i = 0; i < kSecretNoteN; ++i) g.TryDiscoverNote(i);
    SetFlag(g.flags, Flag::GoldenClock);
    g.museumN = 106;
    CHECK(g.Perfection() >= 99.5f);
    g.TriggerSecret(5);
    CHECK(HasFlag2(g.flags2, Flag2::DevHouse));
  }

  // Season death for every non-anySeason crop; fertilizer quality; professions; festivals; save.
  {
    World z;
    z.Init(11);
    z.scarecrowOnFarm = true;
    SetFlag(z.flags, Flag::HasScarecrow);
    for (int c = 1; c < (int)CropId::COUNT; ++c) {
      const auto id = static_cast<CropId>(c);
      if (CropAnySeason(id)) {
        z.clock.day = 85;
        z.farm[0] = {};
        z.farm[0].tilled = true;
        z.farm[0].watered = true;
        z.farm[0].crop = id;
        z.farm[0].stage = 1;
        z.TickFarmDaily();
        CHECK(z.farm[0].crop == id);
        continue;
      }
      const Season want = CropSeasonOf(id);
      z.clock.day = 1 + int(want) * kDaysPerSeason;
      z.farm[0] = {};
      z.farm[0].tilled = true;
      z.farm[0].watered = true;
      z.farm[0].crop = id;
      z.farm[0].stage = 1;
      z.TickFarmDaily();
      CHECK(z.farm[0].crop == id);
      z.clock.day = 1 + ((int(want) + 1) % 4) * kDaysPerSeason;
      z.TickFarmDaily();
      CHECK(z.farm[0].crop == CropId::None);
    }

    z.clock.day = 1;
    z.farm[0] = {};
    z.farm[0].tilled = true;
    z.farm[0].watered = true;
    z.farm[0].crop = CropId::Greens;
    z.farm[0].stage = 3;
    z.farm[0].fertilized = true;
    z.farm[0].fertTier = 3;
    z.stamina = kStaminaMax;
    z.player = FarmCellPos(0, 0);
    ClearInv(z);
    CHECK(z.ActFarmTile(z.farm[0], false).find("收") != std::string::npos);
    uint8_t q = 0;
    for (const auto& s : z.inv)
      if (s.id == CropHarvestOf(CropId::Greens) && s.count > 0) q = s.quality;
    CHECK(q <= 3);
    uint8_t bestQ = 0;
    for (int d = 1; d <= 48; ++d) {
      z.clock.day = d;
      z.farm[0] = {};
      z.farm[0].tilled = true;
      z.farm[0].watered = true;
      z.farm[0].crop = CropId::Greens;
      z.farm[0].stage = 3;
      z.farm[0].fertilized = true;
      z.farm[0].fertTier = 3;
      z.stamina = kStaminaMax;
      z.player = FarmCellPos(0, 0);
      ClearInv(z);
      (void)z.ActFarmTile(z.farm[0], false);
      for (const auto& s : z.inv)
        if (s.id == CropHarvestOf(CropId::Greens) && s.quality > bestQ) bestQ = s.quality;
    }
    CHECK(bestQ >= 1);

    World pr;
    pr.Init(12);
    std::string pm;
    pr.money = 2000000;
    for (int i = 0; i < (int)SkillId::COUNT; ++i) pr.skillXp[i] = 6000;
    CHECK(pr.TryChooseProfession(SkillId::Farming, false, 1, &pm));
    CHECK(pr.ValueOf(ItemId::CropGreens, 0, 0) > SellPrice(ItemId::CropGreens, 0, 0));
    CHECK(pr.TryResetSkills(&pm));
    CHECK(pr.TryChooseProfession(SkillId::Farming, false, 2, &pm));
    CHECK(pr.ValueOf(ItemId::Egg, 0, 0) > SellPrice(ItemId::Egg, 0, 0));
    CHECK(pr.TryResetSkills(&pm));
    CHECK(pr.TryChooseProfession(SkillId::Farming, false, 1, &pm));
    CHECK(pr.TryChooseProfession(SkillId::Farming, true, 1, &pm));
    CHECK(pr.ValueOf(ItemId::Wine, 0, 0) > SellPrice(ItemId::Wine, 0, 0));
    CHECK(pr.TryResetSkills(&pm));
    CHECK(pr.TryChooseProfession(SkillId::Mining, false, 1, &pm));
    CHECK(pr.TryChooseProfession(SkillId::Mining, true, 1, &pm));
    CHECK(pr.ValueOf(ItemId::IronBar, 0, 0) > SellPrice(ItemId::IronBar, 0, 0));
    CHECK(pr.TryResetSkills(&pm));
    CHECK(pr.TryChooseProfession(SkillId::Fishing, false, 1, &pm));
    CHECK(pr.ValueOf(ItemId::Fish, 0, 0) > SellPrice(ItemId::Fish, 0, 0));
    CHECK(pr.TryResetSkills(&pm));
    pr.RefreshCombatHp();
    CHECK(pr.hpMax >= kHpMax + 50.f);
    CHECK(pr.TryChooseProfession(SkillId::Combat, false, 1, &pm));
    pr.RefreshCombatHp();
    CHECK(pr.hpMax >= kHpMax + 65.f);
    CHECK(pr.TryResetSkills(&pm));
    CHECK(pr.TryChooseProfession(SkillId::Foraging, false, 1, &pm));
    CHECK(pr.TryChooseProfession(SkillId::Foraging, true, 2, &pm));
    CHECK(pr.RollQuality(true, false, 0) == 3);
    CHECK(pr.TryResetSkills(&pm));
    CHECK(pr.TryChooseProfession(SkillId::Foraging, false, 2, &pm));
    pr.fruitTrees[0].stage = 3;
    pr.fruitTrees[0].harvested = false;
    const int fruit0 = pr.CountItem(ItemId::Fruit);
    Interactable ft;
    ft.kind = InteractKind::FruitTree;
    ft.index = 0;
    (void)pr.Act(ft, nullptr);
    CHECK(pr.CountItem(ItemId::Fruit) >= fruit0 + 2);

    int festSeen = 0;
    World fv;
    fv.Init(13);
    for (int d = 1; d <= kDaysPerYear; ++d) {
      if (!IsFestivalDay(d)) continue;
      fv.flags &= ~static_cast<uint64_t>(Flag::FestivalSeen);
      fv.clock.day = d;
      fv.clock.minute = 18 * 60.f;
      Interactable stall;
      stall.kind = InteractKind::FestivalStall;
      stall.pos = FestivalStallPlace().pos;
      const std::string r = fv.Act(stall, nullptr);
      CHECK(!r.empty());
      festSeen++;
    }
    CHECK(festSeen == 12);

    World crab;
    crab.Init(14);
    for (auto& p : crab.plots)
      if (p.kind == PlotKind::CrabCage) {
        p.occupied = true;
        p.growth = 0.f;
        p.crop = ItemId::Crab;
        crab.AdvanceTo(6 * 60.f, 1);
        CHECK(p.growth >= 0.98f);
      }

    World sl;
    sl.Init(15);
    bool colors[5] = {};
    sl.mineKind = MineKind::Volcano;
    sl.scene = Scene::Volcano;
    for (int f = 1; f <= 5; ++f) {
      sl.mineFloor = f;
      sl.GenerateMineFloor();
      for (const auto& m : sl.mineMobs)
        if ((int)m.kind <= (int)MobKind::SlimeYellow) colors[(int)m.kind] = true;
    }
    int colN = 0;
    for (bool b : colors)
      if (b) colN++;
    CHECK(colN == 5);
    sl.mineKind = MineKind::Town;
    sl.scene = Scene::Mine;
    sl.mineFloor = 40;
    sl.GenerateMineFloor();
    bool boss = false;
    for (const auto& m : sl.mineMobs)
      if (m.kind == MobKind::DustSprite) boss = true;
    CHECK(boss);
    sl.mineKind = MineKind::Skull;
    sl.scene = Scene::Skull;
    sl.mineFloor = 100;
    sl.GenerateMineFloor();
    bool ser = false;
    for (const auto& m : sl.mineMobs)
      if (m.kind == MobKind::Serpent || m.kind == MobKind::Dragon) ser = true;
    CHECK(ser);
    const int fl = sl.mineFloor;
    Interactable el;
    el.kind = InteractKind::Elevator;
    (void)sl.ActPlayKind(el);
    CHECK(fl == sl.mineFloor);

    sl.mineKind = MineKind::Skull;
    bool anc = false, irid = false;
    for (int f = 1; f <= 80 && !(anc && irid); ++f) {
      sl.mineFloor = f;
      sl.GenerateMineFloor();
      for (const auto& r : sl.mineRocks) {
        if (r.drop == ItemId::SeedAncient) anc = true;
        if (r.drop == ItemId::CrystalOre) irid = true;
      }
    }
    CHECK(anc);
    CHECK(irid);

    World sv;
    sv.Init(16);
    ClearInv(sv);
    sv.AddItem(ItemId::CropGreens, 1, sv.AbsDay(), 3);
    const std::string path = tide_test::SavePath("quality_slot");
    CHECK(sv.Save(path));
    World ld;
    CHECK(ld.Load(path));
    bool q3 = false;
    for (const auto& s : ld.inv)
      if (s.id == ItemId::CropGreens && s.quality == 3) q3 = true;
    CHECK(q3);
    sv.farm[0].tilled = true;
    sv.farm[0].speedGro = true;
    sv.farm[0].quality = 2;
    sv.farm[0].fertTier = 3;
    sv.farm[0].sprinklerTier = 2;
    sv.farm[0].giant = true;
    CHECK(sv.Save(path));
    World ld2;
    CHECK(ld2.Load(path));
    CHECK(ld2.farm[0].speedGro);
    CHECK(ld2.farm[0].quality == 2);
    CHECK(ld2.farm[0].fertTier == 3);
    CHECK(ld2.farm[0].sprinklerTier == 2);
    CHECK(ld2.farm[0].giant);

    World crow;
    crow.Init(77);
    crow.scarecrowOnFarm = false;
    crow.flags &= ~static_cast<uint64_t>(Flag::HasScarecrow);
    bool eaten = false;
    for (int i = 0; i < 160 && !eaten; ++i) {
      crow.clock.year = 1 + i / 28;
      crow.clock.day = 1 + (i % 28);
      crow.farm[0] = {};
      crow.farm[0].tilled = true;
      crow.farm[0].crop = CropId::Greens;
      crow.farm[0].stage = 1;
      crow.TickFarmDaily();
      if (crow.farm[0].crop == CropId::None) eaten = true;
    }
    CHECK(eaten);

    World tv;
    tv.Init(18);
    tv.EnterScene(Scene::Home);
    tv.player = {108.f, 40.f};
    CHECK(tv.Query(tv.player).kind == InteractKind::Journal);
    CHECK(tv.Query(tv.player).index == 1);
    CHECK(tv.Act(tv.Query(tv.player), nullptr).find("电视") != std::string::npos);

    World nm;
    nm.Init(19);
    nm.clock.day = 84 + 15;
    nm.clock.minute = 18 * 60.f;
    nm.player = FestivalStallPlace().pos;
    Interactable stall = nm.Query(nm.player);
    CHECK(stall.kind == InteractKind::FestivalStall);
    CHECK(nm.Act(stall, nullptr).find("夜市") != std::string::npos);
    CHECK(nm.CountItem(ItemId::BaitDeluxe) >= 1);
    nm.festLootDay = -1;
    nm.clock.day = 84 + 16;
    CHECK(nm.Act(stall, nullptr).find("潜水") != std::string::npos);
    nm.festLootDay = -1;
    nm.clock.day = 84 + 17;
    CHECK(nm.Act(stall, nullptr).find("稀有") != std::string::npos);

    World mn;
    mn.Init(20);
    for (int i = 0; i < (int)SkillId::COUNT; ++i) mn.skillXp[i] = 6000;
    std::string mm;
    CHECK(mn.TryChooseProfession(SkillId::Mining, false, 1, &mm));
    mn.mineKind = MineKind::Town;
    mn.mineFloor = 6;
    mn.GenerateMineFloor();
    mn.mineRocks[0].drop = ItemId::CopperOre;
    mn.mineRocks[0].broken = false;
    Interactable rock;
    rock.kind = InteractKind::MineRock;
    rock.index = 0;
    mn.stamina = kStaminaMax;
    const int ore0 = mn.CountItem(ItemId::CopperOre);
    (void)mn.Act(rock, nullptr);
    CHECK(mn.CountItem(ItemId::CopperOre) >= ore0 + 2);

    CHECK(WeaponSpeedMul(ItemId::Dagger) > WeaponSpeedMul(ItemId::Sword));
    CHECK(WeaponSpeedMul(ItemId::Sword) > WeaponSpeedMul(ItemId::Hammer));
    CHECK(WeaponRangeMul(ItemId::Sling) > WeaponRangeMul(ItemId::Sword));
    CHECK(WeaponRangeMul(ItemId::Hammer) > WeaponRangeMul(ItemId::Sword));

    World reach;
    reach.Init(2011);
    reach.scene = Scene::Mine;
    reach.mineRocks.clear();
    reach.mineMobs = {MineMob{{40.f, 40.f}, 100.f, false, MobKind::SlimeGreen}};
    reach.weaponEq = ItemId::Sword;
    CHECK(reach.Query({40.f, 53.f}).kind != InteractKind::MineMob);
    reach.weaponEq = ItemId::Sling;
    CHECK(reach.Query({40.f, 53.f}).kind == InteractKind::MineMob);
    CHECK(reach.AttackCooldownSeconds() > 0.f);

    int craftN = 0;
    const CraftRecipe* craft = CraftRecipes(&craftN);
    const ItemId gear[] = {ItemId::Sword, ItemId::Dagger, ItemId::Hammer, ItemId::Sling,
                           ItemId::ShoeLeather, ItemId::ShoeTide, ItemId::ShoeMine,
                           ItemId::RingAtk, ItemId::RingDef, ItemId::RingMagnet,
                           ItemId::RingGlow};
    for (ItemId id : gear) {
      bool source = false;
      for (int i = 0; i < craftN; ++i) source = source || craft[i].result == id;
      CHECK(source);
    }
    World equip;
    equip.Init(2012);
    Hold(equip, ItemId::Dagger);
    std::string equipMsg;
    CHECK(equip.TryEquipSelected(&equipMsg));
    CHECK(equip.weaponEq == ItemId::Dagger);
    const float daggerCooldown = equip.AttackCooldownSeconds();
    Hold(equip, ItemId::Hammer);
    CHECK(equip.TryEquipSelected(&equipMsg));
    CHECK(equip.weaponEq == ItemId::Hammer);
    CHECK(daggerCooldown < equip.AttackCooldownSeconds());
    Hold(equip, ItemId::ShoeMine);
    CHECK(equip.TryEquipSelected(&equipMsg) && equip.shoes == ItemId::ShoeMine);
    Hold(equip, ItemId::RingMagnet);
    CHECK(equip.TryEquipSelected(&equipMsg));
    Hold(equip, ItemId::RingGlow);
    CHECK(equip.TryEquipSelected(&equipMsg));
    CHECK(equip.rings[0] == ItemId::RingMagnet && equip.rings[1] == ItemId::RingGlow);

    World hz;
    hz.Init(21);
    Npc* zh = nullptr;
    for (auto& n : hz.npcs)
      if (n.id == NpcId::Zhen) zh = &n;
    CHECK(zh);
    if (zh) {
      const uint8_t earlierHearts = (1u << 0) | (1u << 1) | (1u << 2) |
                                    (1u << 3) | (1u << 4);
      const uint8_t marriedHeart = 1u << 5;
      zh->relation = kMarryHearts * kRelationPerHeart;
      zh->heartSeen = earlierHearts;
      Interactable tn;
      tn.kind = InteractKind::Npc;
      tn.index = int(zh - hz.npcs.data());
      CHECK(!HasFlag(hz.flags, Flag::Married) && hz.weddingOn < 0);
      hz.Act(tn, nullptr);
      CHECK(zh->heartSeen == earlierHearts);
      CHECK(hz.pendingHeart.empty() && hz.pendingHeartNpc == NpcId::COUNT);

      // Reach marriage through its real resource/eligibility and day transition.
      CHECK(hz.AddItem(ItemId::Keepsake, 1, hz.AbsDay()) == 1);
      const int keepsakes = hz.CountItem(ItemId::Keepsake);
      std::string marriageMessage;
      const bool proposed = hz.TryMarry(NpcId::Zhen, &marriageMessage);
      CHECK(proposed);
      if (proposed) {
        CHECK(hz.CountItem(ItemId::Keepsake) == keepsakes - 1);
        CHECK(hz.spouseId == NpcId::Zhen && !HasFlag(hz.flags, Flag::Married));
        CHECK(hz.weddingOn == hz.AbsDay() + kWeddingDelayDays);
        hz.Act(tn, nullptr);
        CHECK(zh->heartSeen == earlierHearts);
        CHECK(hz.pendingHeart.empty() && hz.pendingHeartNpc == NpcId::COUNT);
        hz.AdvanceTo(360.f, kWeddingDelayDays);
        CHECK(HasFlag(hz.flags, Flag::Married) && HasFlag(hz.flags, Flag::WeddingDone));
        CHECK(hz.spouseId == NpcId::Zhen && hz.weddingOn == -1);
        zh = nullptr;
        for (auto& n : hz.npcs)
          if (n.id == NpcId::Zhen) zh = &n;
        CHECK(zh);
        if (zh) {
          tn.index = int(zh - hz.npcs.data());
          CHECK(zh->heartSeen == earlierHearts);
          hz.Act(tn, nullptr);
          CHECK(zh->heartSeen == uint8_t(earlierHearts | marriedHeart));
          const std::string expectedHeart = HeartEventText(NpcId::Zhen, 12);
          CHECK(!expectedHeart.empty() && hz.pendingHeart == expectedHeart &&
                hz.pendingHeartNpc == NpcId::Zhen);
          const auto firstMarriageTalk = hz.Talk(NpcId::Zhen, false);
          CHECK(!firstMarriageTalk.empty());
          if (!firstMarriageTalk.empty()) CHECK(firstMarriageTalk.front().text == expectedHeart);
          CHECK(hz.pendingHeart.empty() && hz.pendingHeartNpc == NpcId::COUNT);
          hz.Act(tn, nullptr);
          CHECK(zh->heartSeen == uint8_t(earlierHearts | marriedHeart));
          CHECK(hz.pendingHeart.empty() && hz.pendingHeartNpc == NpcId::COUNT);
        }
      }
    }

    World pk;
    pk.Init(23);
    pk.money = 80000;
    SetFlag(pk.flags, Flag::HasMinecart);
    SetFlag(pk.flags, Flag::HasBus);
    SetFlag(pk.flags, Flag::HasQuarry);
    SetFlag(pk.flags, Flag::IslandOpen);
    pk.mineElevator = 10;
    pk.AddItem(ItemId::HiveKit, 1, pk.AbsDay());
    pk.AddItem(ItemId::KegKit, 1, pk.AbsDay());
    for (int k = (int)InteractKind::Hive; k < (int)InteractKind::COUNT; ++k) {
      const auto kind = static_cast<InteractKind>(k);
      Place p = pk.PlayPlace(kind);
      Interactable it;
      it.kind = kind;
      it.pos = p.pos;
      const std::string got = pk.Act(it, nullptr);
      CHECK(!got.empty());
    }
  }

  {
    World extra;
    extra.Init(19);
    extra.money = 2000000;
    for (int i = 0; i < (int)SkillId::COUNT; ++i) extra.skillXp[i] = 6000;
    std::string em;
    CHECK(extra.TryChooseProfession(SkillId::Farming, false, 1, &em));
    const int need0 = extra.GrowNeed(CropId::Greens);
    CHECK(extra.TryChooseProfession(SkillId::Farming, true, 2, &em));
    CHECK(extra.GrowNeed(CropId::Greens) < need0);
    extra.EnterScene(Scene::Home);
    Interactable tv;
    tv.kind = InteractKind::Journal;
    tv.index = 1;
    extra.luckToday = 1;
    CHECK(extra.Act(tv, nullptr).find("电视") != std::string::npos);
    CHECK(std::string(RodTierDisplay(0)).find("竹") != std::string::npos);
    CHECK(std::string(RodTierDisplay(2)).find("玻") != std::string::npos);
    CHECK(std::string(RodTierDisplay(4)).find("砗磲") != std::string::npos);
    for (int i = 0; i < 7; ++i) CHECK(FarmLayoutName(static_cast<FarmLayout>(i))[0] != 0);
    extra.farm[0].crop = CropId::Straw;
    extra.hiveHasFlower = false;
    extra.TickPlayDaily();
    CHECK(extra.hiveHasFlower);
    extra.scene = Scene::Overworld; extra.player = FishSpotPlace().pos;
    extra.clock.day = 1; extra.clock.minute = 600; extra.forecast.weather = Weather::Clear;
    extra.stamina = kStaminaMax;
    CHECK(extra.TryBeginFishing(0).ok);
    CHECK(extra.fishingSession.phase == FishingPhase::Active);
    CHECK(extra.fishGameId >= 0);
    for (int frame = 0; frame < 4; ++frame) extra.TickFishGame(0.05f, 1.f);
    CHECK(extra.fishGameBar > 0.f);

    World cage;
    cage.Init(20);
    bool variety = false;
    ItemId first = ItemId::None;
    for (auto& p : cage.plots) {
      if (p.kind != PlotKind::CrabCage) continue;
      p.occupied = true;
      for (int d = 0; d < 12; ++d) {
        cage.AdvanceTo(6 * 60.f, 1);
        CHECK(p.crop == ItemId::Crab || p.crop == ItemId::Snail || p.crop == ItemId::Clam ||
              p.crop == ItemId::Oyster);
        if (first == ItemId::None) first = p.crop;
        if (p.crop != first) variety = true;
      }
    }
    CHECK(variety || first != ItemId::None);
  }

  // Natural late-game progression remains reachable through both route choices.
  {
    World route;
    route.Init(9001);
    Interactable warp;
    warp.kind = InteractKind::IslandWarp;
    CHECK(route.Act(warp, nullptr).find("修好的船") != std::string::npos);
    CHECK(route.scene == Scene::Overworld);
    route.hasBoat = true;
    CHECK(route.walnuts == 0);
    CHECK(route.Act(warp, nullptr).find("往南") != std::string::npos);
    CHECK(route.scene == Scene::Island);
    CHECK(route.walnuts == 0);

    const std::array<NpcId, 3> islandIds = {NpcId::Parrot, NpcId::Diver, NpcId::QQ};
    const std::array<Vec2, 3> islandPos = {{{48.f, 48.f}, {80.f, 72.f}, {128.f, 72.f}}};
    for (size_t i = 0; i < islandIds.size(); ++i) {
      const Interactable npcIt = route.Query(islandPos[i]);
      CHECK(npcIt.kind == InteractKind::Npc);
      Npc* npc = FindNpc(route, islandIds[i]);
      CHECK(npc != nullptr);
      const int beforeTalk = npc ? npc->relation : 0;
      if (npcIt.kind == InteractKind::Npc) CHECK(route.Act(npcIt, nullptr) == "talk");
      if (npc) CHECK(npc->relation > beforeTalk);
      const ItemId gift = PreferredGift(islandIds[i]);
      CHECK(gift != ItemId::None);
      Hold(route, gift, 1);
      const int beforeGift = npc ? npc->relation : 0;
      std::vector<Line> lines;
      CHECK(route.TryGift(islandIds[i], &lines));
      if (npc) CHECK(npc->relation > beforeGift);
    }

    Interactable volcano = route.Query({80.f, 64.f});
    CHECK(volcano.kind == InteractKind::VolcanoDoor);
    CHECK(route.Act(volcano, nullptr).find("十枚") != std::string::npos);
    CHECK(route.scene == Scene::Island);
    route.walnuts = 10;
    CHECK(route.Act(volcano, nullptr).find("火礁") != std::string::npos);
    CHECK(route.scene == Scene::Volcano && route.mineKind == MineKind::Volcano);
    route.ExitInterior();
    CHECK(route.scene == Scene::Island);
    CHECK(Dist(route.player, route.PlayPlace(InteractKind::VolcanoDoor).pos) < 24.f);
    route.ExitInterior();
    CHECK(route.scene == Scene::Overworld);
    CHECK(Dist(route.player, route.PlayPlace(InteractKind::IslandWarp).pos) < 24.f);

    SetFlag(route.flags, Flag::HasBus);
    Interactable bus = route.Query(route.PlayPlace(InteractKind::SkullDoor).pos);
    CHECK(bus.kind == InteractKind::SkullDoor);
    CHECK(route.Act(bus, nullptr).find("沙很白") != std::string::npos);
    CHECK(route.scene == Scene::Desert);
    CHECK(route.Query({48.f, 48.f}).kind == InteractKind::Npc);
    Interactable deep = route.Query({120.f, 48.f});
    CHECK(deep.kind == InteractKind::SkullDoor);
    CHECK(route.Act(deep, nullptr).find("没有电梯") != std::string::npos);
    CHECK(route.scene == Scene::Skull && route.mineKind == MineKind::Skull);
    route.ExitInterior();
    CHECK(route.scene == Scene::Desert);
    CHECK(route.Query({120.f, 48.f}).kind == InteractKind::SkullDoor);
    route.ExitInterior();
    CHECK(route.scene == Scene::Overworld);
    CHECK(Dist(route.player, route.PlayPlace(InteractKind::SkullDoor).pos) < 24.f);

    route.mineKind = MineKind::Volcano;
    route.mineFloor = 10;
    Interactable townMine;
    townMine.kind = InteractKind::DoorMine;
    route.Act(townMine, nullptr);
    CHECK(route.scene == Scene::Mine && route.mineKind == MineKind::Town);

    for (int si = 0; si < 4; ++si) {
      World cart;
      cart.Init(9100 + si);
      ClearInv(cart);
      cart.money = 1000;
      cart.clock.day = 5 + si * kDaysPerSeason;
      CHECK(IsTravelCartDay(cart.clock.day));
      Interactable stall;
      stall.kind = InteractKind::TravelCart;
      for (int buy = 0; buy < 7; ++buy)
        CHECK(cart.Act(stall, nullptr).find("货郎给了") != std::string::npos);
      CHECK(cart.CountItem(CropSeedOf(static_cast<CropId>(si + 1))) > 0);
      int seasonalSeeds = 0;
      for (int c = static_cast<int>(CropId::Potato); c <= static_cast<int>(CropId::Beet); ++c) {
        const CropId crop = static_cast<CropId>(c);
        if (CropSeasonOf(crop) == static_cast<Season>(si) && cart.CountItem(CropSeedOf(crop)) > 0)
          seasonalSeeds++;
      }
      CHECK(seasonalSeeds == 6);
    }

    World collection;
    collection.Init(9201);
    ClearInv(collection);
    collection.player = FishSpotPlace().pos;
    collection.clock.minute = 12 * 60.f;
    collection.forecast.weather = Weather::Clear;
    collection.skillXp[(int)SkillId::Fishing] = 6000;
    std::string progressMsg;
    CHECK(collection.TryChooseProfession(SkillId::Fishing, false, 1, &progressMsg));
    CHECK(collection.TryChooseProfession(SkillId::Fishing, true, 2, &progressMsg));
    const int naturalFish = collection.PickFishIndex();
    CHECK(naturalFish >= 0);
    int attempts = 0;
    while (collection.MuseumArtifactCount() < kArtifactN && attempts < 5000 && naturalFish >= 0) {
      ClearInv(collection);
      collection.forageCount = attempts + 1;
      collection.fishGameId = naturalFish;
      if (collection.TryCatchFish(&progressMsg) && collection.lastFishTreasure)
        CHECK(collection.TryDonateMuseum(&progressMsg));
      attempts++;
    }
    CHECK(collection.MuseumArtifactCount() == kArtifactN);
    CHECK(attempts < 5000);

    for (int i = 0; i < kMineralN; ++i) {
      ClearInv(collection);
      CHECK(collection.AddItem(ItemId::Geode, 1, collection.AbsDay()) == 1);
      CHECK(collection.TrySmelt(&progressMsg));
      CHECK(collection.TryDonateMuseum(&progressMsg));
    }
    CHECK(collection.MuseumMineralCount() == kMineralN);
    CHECK(collection.museumN == kArtifactN + kMineralN);
    int books = 0;
    for (uint8_t found : collection.lostBooks) books += found ? 1 : 0;
    CHECK(books == kLostBookN);

    collection.mineKind = MineKind::Town;
    for (int floor = 5; floor <= kMineTownFloors; floor += 5) {
      collection.mineFloor = floor;
      collection.GenerateMineFloor();
    }
    int notes = 0;
    for (uint8_t found : collection.secretNotes) notes += found ? 1 : 0;
    CHECK(notes == kSecretNoteN - 1);
    collection.mineKind = MineKind::Skull;
    collection.mineFloor = 1;
    collection.GenerateMineFloor();
    notes = 0;
    for (uint8_t found : collection.secretNotes) notes += found ? 1 : 0;
    CHECK(notes == kSecretNoteN);
    CHECK((collection.achBits & (1ull << 3)) != 0);

    World crops;
    crops.Init(9301);
    for (int c = 1; c < static_cast<int>(CropId::COUNT); ++c) {
      const CropId crop = static_cast<CropId>(c);
      Hold(crops, CropSeedOf(crop), 1);
      crops.ghFarm[0] = {};
      crops.ghFarm[0].tilled = true;
      CHECK(crops.ActFarmTile(crops.ghFarm[0], true).find("种下了") != std::string::npos);
    }
    CHECK((crops.achBits & 1ull) != 0);

    World cookMilestone;
    cookMilestone.Init(9302);
    cookMilestone.clock.day = 2 * kDaysPerSeason + 1;
    int recipeN = 0;
    const Recipe* recipes = Recipes(&recipeN);
    CHECK(recipeN >= 12);
    for (int i = 0; i < 12 && i < recipeN; ++i) {
      ClearInv(cookMilestone);
      for (int j = 0; j < 3; ++j)
        if (recipes[i].need[j] != ItemId::None && recipes[i].qty[j] > 0)
          CHECK(cookMilestone.AddItem(recipes[i].need[j], recipes[i].qty[j],
                                     cookMilestone.AbsDay()) == recipes[i].qty[j]);
      CHECK(cookMilestone.TryCook(i, &progressMsg));
    }
    CHECK((cookMilestone.achBits & (1ull << 1)) != 0);
    CHECK(std::strcmp(AchievementName(1), "十二家常菜") == 0);

    World festivalMilestone;
    festivalMilestone.Init(9303);
    festivalMilestone.clock.day = 2 * kDaysPerSeason + 15;
    festivalMilestone.clock.minute = 17 * 60.f;
    festivalMilestone.player = FestivalStallPlace().pos;
    Interactable festivalStall = festivalMilestone.Query(festivalMilestone.player);
    CHECK(festivalStall.kind == InteractKind::FestivalStall);
    festivalMilestone.Act(festivalStall, nullptr);
    CHECK((festivalMilestone.achBits & (1ull << 29)) != 0);

    auto preparePerfection = [](World& w, int excludedRouteAchievement) {
      for (int i = 0; i < static_cast<int>(SkillId::COUNT); ++i) w.skillXp[i] = 6000;
      for (auto& npc : w.npcs) npc.relation = kFriendHeartMax * kRelationPerHeart;
      for (int i = 0; i < kArtifactN; ++i)
        w.museum[i] = static_cast<ItemId>(static_cast<int>(ItemId::ArtFirst) + i);
      for (int i = 0; i < kMineralN; ++i)
        w.museum[kArtifactN + i] = static_cast<ItemId>(static_cast<int>(ItemId::MinFirst) + i);
      w.museumN = kArtifactN + kMineralN;
      w.walnuts = kWalnutGoal;
      SetFlag(w.flags, Flag::GoldenClock);
      for (auto& found : w.lostBooks) found = 1;
      for (auto& found : w.secretNotes) found = 1;
      for (int i = 0; i < kAchievementN; ++i)
        if (i != 36 && i != excludedRouteAchievement) w.UnlockAchievement(i, AchievementName(i));
    };

    World communityPerfect;
    communityPerfect.Init(9401);
    for (auto& bundle : communityPerfect.bundles) bundle.done = true;
    preparePerfection(communityPerfect, 37);
    CHECK(communityPerfect.BundlesDone() == kBundleCount);
    CHECK(!HasFlag(communityPerfect.flags, Flag::JojaWarehouse));
    CHECK(communityPerfect.AchievementCount() == kAchievementN - 2);
    CHECK(communityPerfect.Perfection() >= 99.5f);
    communityPerfect.CheckSeasonAchievements();
    CHECK((communityPerfect.achBits & (1ull << 36)) != 0);
    CHECK((communityPerfect.achBits & (1ull << 37)) == 0);
    CHECK(communityPerfect.Perfection() >= 99.99f);

    World jojaPerfect;
    jojaPerfect.Init(9402);
    jojaPerfect.money = 100000;
    CHECK(jojaPerfect.TryJoinJoja(&progressMsg));
    for (int i = 0; i < 6; ++i) CHECK(jojaPerfect.TryBuyJojaRepair(i, &progressMsg));
    CHECK(HasFlag(jojaPerfect.flags, Flag::JojaWarehouse));
    CHECK(jojaPerfect.BundlesDone() == 0);
    preparePerfection(jojaPerfect, 12);
    CHECK(jojaPerfect.AchievementCount() == kAchievementN - 2);
    CHECK(jojaPerfect.Perfection() >= 99.5f);
    jojaPerfect.CheckSeasonAchievements();
    CHECK((jojaPerfect.achBits & (1ull << 12)) == 0);
    CHECK((jojaPerfect.achBits & (1ull << 36)) != 0);
    CHECK(jojaPerfect.Perfection() >= 99.99f);

    int pageN = 0;
    const JournalPage* pages = JournalPages(&pageN);
    int islandPages = 0;
    for (int i = 0; i < pageN; ++i) {
      if (std::strcmp(pages[i].title, "失落书·外岛") != 0) continue;
      islandPages++;
      CHECK(std::strstr(pages[i].body, "远礁船") != nullptr);
      CHECK(std::strstr(pages[i].body, "十枚") != nullptr);
      CHECK(std::strstr(pages[i].body, "三十枚") != nullptr);
      CHECK(std::strstr(pages[i].body, "一百三十") == nullptr);
    }
    CHECK(islandPages >= 1);
  }

  // Open sandbox loop still exists: tide, sleep, shop.
  {
    World loop;
    loop.Init(9);
    CHECK(loop.tide.height > 0.f);
    loop.EnterScene(Scene::Home);
    CHECK(loop.Act(loop.Query(InteriorBed().pos), nullptr) == "sleep");
  }

  // B-PLAY glow ring lights the mine: ladder Query radius = MineLightRadius (18 / 38).
  {
    CHECK(static_cast<int>(CropId::COUNT) == 31);
    CHECK(kDaysPerSeason == 28);
    CHECK(CropSeasonOf(CropId::Rice) == Season::Summer);
    CHECK(CropSeasonOf(CropId::Beet) == Season::Winter);

    World glow;
    glow.Init(2014);
    glow.EnterScene(Scene::Mine);
    glow.mineRocks.clear();
    glow.mineMobs.clear();
    CHECK(glow.MineLightRadius() == 18.f);
    CHECK(glow.PickupRadius() == 10.f);
    const Vec2 lad = InteriorLadder().pos;
    const Vec2 far{lad.x + 28.f, lad.y};
    CHECK(glow.Query(far).kind != InteractKind::MineLadder);
    glow.rings[0] = ItemId::RingGlow;
    CHECK(glow.WearingRing(ItemId::RingGlow));
    CHECK(glow.MineLightRadius() == 38.f);
    CHECK(glow.Query(far).kind == InteractKind::MineLadder);
    glow.rings[0] = ItemId::RingMagnet;
    CHECK(glow.WearingRing(ItemId::RingMagnet));
    CHECK(glow.PickupRadius() == 22.f);
    CHECK(glow.MineLightRadius() == 18.f);
  }

  // E-UI: two museum cabinets with live progress titles + donate message.
  {
    World cab;
    cab.Init(2015);
    cab.EnterScene(Scene::Museum);
    const auto art = cab.Query(InteriorMuseum().pos);
    CHECK(art.kind == InteractKind::MuseumCase);
    CHECK(art.index == 0);
    CHECK(std::strstr(art.title, "文物柜") != nullptr);
    const auto minc = cab.Query(InteriorMuseumMineral().pos);
    CHECK(minc.kind == InteractKind::MuseumCase);
    CHECK(minc.index == 1);
    CHECK(std::strstr(minc.title, "矿物柜") != nullptr);
    Hold(cab, ItemId::ArtFirst);
    std::string dm;
    CHECK(cab.TryDonateMuseum(&dm, 0));
    CHECK(dm.find("文物柜 1/") != std::string::npos);
    CHECK(dm.find("矿物柜 0/") != std::string::npos);
    const auto art2 = cab.Query(InteriorMuseum().pos);
    CHECK(std::strstr(art2.title, "文物柜 1/") != nullptr);
    Hold(cab, ItemId::MinFirst);
    CHECK(cab.TryDonateMuseum(&dm, 1));
    CHECK(dm.find("矿物柜 1/") != std::string::npos);
    CHECK(cab.MuseumArtifactCount() == 1);
    CHECK(cab.MuseumMineralCount() == 1);
    int named = 0;
    for (int i = 0; i < kAchievementN; ++i)
      if (AchievementName(i) && AchievementName(i)[0]) ++named;
    CHECK(named == kAchievementN);
    CHECK(kAchievementN >= 40);
  }

  // D-UI: weekly gift count + birthday day are live on the NPC the dialog panel reads.
  {
    World dui;
    dui.Init(2017);
    Npc* po = FindNpc(dui, NpcId::Po);
    CHECK(po);
    CHECK(dui.HeartsOfNpc(NpcId::Po) >= 0);
    const int bday = NpcBirthdayDay(NpcId::Po);
    CHECK(bday >= 1 && bday <= kDaysPerYear);
    dui.clock.day = bday;
    Hold(dui, PreferredGift(NpcId::Po));
    std::vector<Line> lines;
    CHECK(dui.TryGift(NpcId::Po, &lines));
    CHECK(po->giftsThisWeek == 1);
  }

  if (gFails) {
    std::printf("%d playbook checks failed\n", gFails);
    return 1;
  }
  std::printf("test_playbook ok  crops=%d npc=%d fest=%d marry=%d recipes=%d\n", CropCount(),
              (int)NpcId::COUNT, fest, marryN, nR);
  return 0;
}
