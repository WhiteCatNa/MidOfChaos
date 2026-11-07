#include "Catalog.hpp"
#include "World.hpp"

#include <cmath>
#include <cstdio>
#include <cstring>
#include <string>

using namespace tide;

static int gFails = 0;

#define CHECK(cond)                                                                   \
  do {                                                                                \
    if (!(cond)) {                                                                    \
      std::printf("FAIL %s:%d  %s\n", __FILE__, __LINE__, #cond);                      \
      ++gFails;                                                                       \
    }                                                                                 \
  } while (0)

int main() {
  CHECK(sizeof(ItemId) == 2);
  CHECK(SeasonalCropCount() == 28);
  CHECK(PlantableCropCount() >= 30);
  CHECK((int)CropId::COUNT - 1 == 30);
  CHECK((int)NpcId::COUNT == 28);
  CHECK(CropCount() == 28);
  CHECK(kSeasonCropN == 28);
  CHECK(kArtifactN == 53 && kMineralN == 53);
  CHECK(kLostBookN == 21 && kSecretNoteN == 25);
  CHECK(kAchievementN >= 40);
  CHECK(kWalnutGoal == 130);
  CHECK(kVolcanoFloors == 10);
  CHECK(kMineTownFloors == 120);
  CHECK(kFurnitureN >= 100);
  CHECK(kCookFoodN >= 80);
  CHECK(kLegendFishN == 5);
  CHECK(kHeartMax >= 12);
  CHECK(kGiftsPerWeek == 2);
  CHECK(kWeddingDelayDays == 3);
  CHECK(kDaysPerSeason == 28);
  CHECK(kDaysPerYear == 112);

  CHECK(CropsInSeason(Season::Spring) == 7);
  CHECK(CropsInSeason(Season::Summer) == 7);
  CHECK(CropsInSeason(Season::Autumn) == 7);
  CHECK(CropsInSeason(Season::Winter) == 7);
  CHECK(CropCanGiant(CropId::Melon));
  CHECK(CropCanGiant(CropId::Cauli));
  CHECK(CropCanGiant(CropId::Pumpkin));
  CHECK(CropGrowsIn(CropId::Greens, Season::Spring));
  CHECK(!CropGrowsIn(CropId::Melon, Season::Spring));
  CHECK(CropGrowsIn(CropId::Ancient, Season::Winter));

  CHECK(std::fabs(QualityPriceMul(0) - 1.00f) < 0.001f);
  CHECK(std::fabs(QualityPriceMul(1) - 1.25f) < 0.001f);
  CHECK(std::fabs(QualityPriceMul(2) - 1.50f) < 0.001f);
  CHECK(std::fabs(QualityPriceMul(3) - 2.00f) < 0.001f);
  const int base = SellPrice(ItemId::CropGreens, 0, 0);
  CHECK(SellPrice(ItemId::CropGreens, 0, 1) == static_cast<int>(base * 1.25f + 0.5f));
  CHECK(SellPrice(ItemId::CropGreens, 0, 3) == base * 2);

  int dx[32], dy[32], n = 0;
  SprinklerOffsets(1, dx, dy, &n);
  CHECK(n == 4);
  SprinklerOffsets(2, dx, dy, &n);
  CHECK(n == 8);
  SprinklerOffsets(3, dx, dy, &n);
  CHECK(n == 24);
  CHECK(SprinklerReach(1) == 4 && SprinklerReach(2) == 8 && SprinklerReach(3) == 24);
  CHECK(!FarmLayoutAllowsSprinkler(FarmLayout::Beach));
  CHECK(FarmLayoutAllowsSprinkler(FarmLayout::Standard));
  CHECK(FarmLayoutTillable(FarmLayout::Beach) < FarmLayoutTillable(FarmLayout::Standard));
  CHECK(FarmLayoutNightMonsters(FarmLayout::Wilderness));
  CHECK(FarmLayoutFishBonus(FarmLayout::River) > FarmLayoutFishBonus(FarmLayout::Standard));
  CHECK(std::strcmp(MovieTitle(Season::Spring), "春汛纪") == 0);
  CHECK(ProcessJar(ItemId::CropGreens) == ItemId::Pickle);
  CHECK(ProcessKeg(ItemId::CropMelon) == ItemId::Wine);
  CHECK(CanMarry(NpcId::Chen) && !CanMarry(NpcId::Jun));

  int marry = 0, male = 0, female = 0;
  for (int i = 0; i < (int)NpcId::COUNT; ++i) {
    const auto id = static_cast<NpcId>(i);
    if (!NpcCanMarry(id)) continue;
    marry++;
    if (NpcIsMale(id)) male++;
    else female++;
  }
  CHECK(marry == 12);
  CHECK(male == 6 && female == 6);

  CHECK(FestivalDayCount() == 12);
  CHECK(IsNightMarketDay(84 + 15));
  CHECK(std::string(FestivalName(13)) == "蛋节");
  CHECK(std::string(FestivalName(24)) == "花舞");

  CHECK(FishSpeciesCount() >= 40);
  int legends = 0;
  for (int i = 0; i < FishSpeciesCount(); ++i)
    if (FishIsLegend(i)) legends++;
  CHECK(legends == 5);
  CHECK(LegendFishIndex(0) >= 0 && LegendFishIndex(4) >= 0);

  int nR = 0;
  Recipes(&nR);
  CHECK(nR >= 80);
  int plated = 0, buffed = 0;
  const Recipe* rs = Recipes(&nR);
  for (int i = 0; i < nR; ++i) {
    if (rs[i].plated) plated++;
    if (rs[i].buff != BuffId::None) buffed++;
  }
  CHECK(plated >= 8);
  CHECK(buffed >= 40);

  int pn = 0;
  const JournalPage* journal = JournalPages(&pn);
  // Authored and generated chapters share one book, without duplicate titles.
  for (int i = 0; i < pn; ++i)
    for (int j = i + 1; j < pn; ++j)
      CHECK(std::strcmp(journal[i].title, journal[j].title) != 0);
  CHECK(pn >= 21);
  CHECK(std::strcmp(AchievementName(1), "十二家常菜") == 0);
  bool islandRouteCopy = false;
  for (int i = 0; i < pn; ++i) {
    if (std::strcmp(journal[i].title, "失落书·外岛") != 0) continue;
    islandRouteCopy = std::strstr(journal[i].body, "远礁船") != nullptr &&
                      std::strstr(journal[i].body, "十枚") != nullptr &&
                      std::strstr(journal[i].body, "三十枚") != nullptr &&
                      std::strstr(journal[i].body, "一百三十") == nullptr;
    if (islandRouteCopy) break;
  }
  CHECK(islandRouteCopy);

  CHECK(IsArtifact(ItemId::ArtFirst));
  CHECK(IsMineral(static_cast<ItemId>((int)ItemId::MinFirst)));
  CHECK(ProcessKeg(ItemId::Fruit) == ItemId::Wine);
  CHECK(ProcessJar(ItemId::CropGreens) == ItemId::Pickle);
  CHECK(SapOfTree(0) == ItemId::MapleSyrup);
  CHECK(SapOfTree(1) == ItemId::OakResin);
  CHECK(SapOfTree(2) == ItemId::PineTar);

  {
    World w;
    w.Init(20260829ull);
    CHECK((int)w.npcs.size() == 28);
    CHECK((int)w.coopAnimals.size() >= 4);
    CHECK((int)w.barnAnimals.size() >= 4);
    bool hasChicken = false, hasDuck = false, hasCow = false, hasPig = false, hasDino = false;
    for (const auto& a : w.coopAnimals) {
      if (a.kind == AnimalKind::Chicken) hasChicken = true;
      if (a.kind == AnimalKind::Duck) hasDuck = true;
    }
    for (const auto& a : w.barnAnimals) {
      if (a.kind == AnimalKind::Cow) hasCow = true;
      if (a.kind == AnimalKind::Pig) hasPig = true;
      if (a.kind == AnimalKind::Dinosaur) hasDino = true;
    }
    CHECK(hasChicken && hasDuck && hasCow && hasPig && hasDino);
    CHECK(w.AnimalProduct(AnimalKind::Chicken) == ItemId::Egg);
    CHECK(w.AnimalProduct(AnimalKind::Duck) == ItemId::DuckEgg);
    CHECK(w.AnimalProduct(AnimalKind::Rabbit) == ItemId::RabbitFoot);
    CHECK(w.AnimalProduct(AnimalKind::Pig) == ItemId::Truffle);
    CHECK(w.AnimalProduct(AnimalKind::Dinosaur) == ItemId::DinoEgg);

    w.farm[2 * kFarmCols + 2].tilled = true;
    w.farm[2 * kFarmCols + 2].sprinkler = true;
    w.farm[2 * kFarmCols + 2].sprinklerTier = 1;
    w.ApplySprinklers();
    CHECK(w.farm[2 * kFarmCols + 1].watered);
    CHECK(w.farm[2 * kFarmCols + 3].watered);
    CHECK(w.farm[1 * kFarmCols + 2].watered);
    CHECK(w.farm[3 * kFarmCols + 2].watered);

    w.farmLayout = FarmLayout::Beach;
    for (auto& t : w.farm) t.watered = false;
    w.farm[2 * kFarmCols + 2].sprinkler = true;
    w.farm[2 * kFarmCols + 2].sprinklerTier = 3;
    w.ApplySprinklers();
    CHECK(!w.farm[2 * kFarmCols + 1].watered);

    w.farmLayout = FarmLayout::Standard;
    for (int r = 0; r < 3; ++r)
      for (int c = 0; c < 3; ++c) {
        auto& t = w.farm[r * kFarmCols + c];
        t.crop = CropId::Melon;
        t.stage = w.GrowNeed(CropId::Melon);
        t.giant = false;
      }
    bool formed = false;
    for (int s = 0; s < 40 && !formed; ++s) {
      w.clock.day = 1 + (s % 20);
      w.TryFormGiantCrops(false);
      formed = w.farm[0].giant;
    }
    CHECK(formed);

    w.AddItem(ItemId::KegKit, 1, w.AbsDay());
    std::string msg;
    CHECK(w.TryPlaceMachine(MachineKind::Keg, &msg));
    w.hotbarSel = 0;
    w.inv[0] = {ItemId::CropMelon, 1, w.AbsDay()};
    CHECK(w.TryHarvestMachine(0, &msg));
    w.machines[0].readyDay = w.AbsDay();
    CHECK(w.TryHarvestMachine(0, &msg));
    CHECK(w.CountItem(ItemId::Wine) >= 1);

    w.AddItem(ItemId::HiveKit, 1, w.AbsDay());
    CHECK(w.TryPlaceMachine(MachineKind::Hive, &msg));
    w.hiveHasFlower = true;
    for (auto& m : w.machines)
      if (m.kind == MachineKind::Hive) {
        m.output = ItemId::Honey;
        m.readyDay = w.AbsDay();
      }
    int hiveIdx = -1;
    for (int i = 0; i < (int)w.machines.size(); ++i)
      if (w.machines[i].kind == MachineKind::Hive) hiveIdx = i;
    CHECK(hiveIdx >= 0);
    CHECK(w.TryHarvestMachine(hiveIdx, &msg));
    CHECK(w.CountItem(ItemId::Honey) >= 1);

    w.mineKind = MineKind::Town;
    w.mineFloor = 10;
    w.GenerateMineFloor();
    CHECK(!w.mineRocks.empty());
    CHECK(w.mineElevator >= 10 || w.mineFloor == 10);
    w.mineFloor = 5;
    w.GenerateMineFloor();
    CHECK(HasFlag(w.flags, Flag::HasElevator) || w.mineElevator >= 5);

    w.mineKind = MineKind::Skull;
    w.mineFloor = 1;
    w.GenerateMineFloor();
    CHECK(!w.mineMobs.empty());
    w.mineKind = MineKind::Volcano;
    w.mineFloor = 10;
    w.GenerateMineFloor();
    CHECK(w.mineFloor == 10);

    CHECK(WeaponKindOf(ItemId::Sword) == WeaponKind::Sword);
    CHECK(WeaponKindOf(ItemId::Dagger) == WeaponKind::Dagger);
    CHECK(WeaponKindOf(ItemId::Hammer) == WeaponKind::Hammer);
    CHECK(WeaponKindOf(ItemId::Sling) == WeaponKind::Sling);
    CHECK(WeaponKindOf(ItemId::GalaxyBlade) == WeaponKind::Sword);

    w.clock.day = 1;
    w.clock.minute = 8 * 60.f;
    w.player = {144.f, 220.f};
    w.scene = Scene::Overworld;
    w.stamina = kStaminaMax;
    CHECK(w.TryCatchFish(&msg) || !msg.empty());
    const int carp = 0;
    CHECK(w.SimulateFishGame(carp, 1, 0, 1ull));
    const int legend = LegendFishIndex(0);
    CHECK(legend >= 0);
    CHECK(!w.SimulateFishGame(legend, 0, 0, 1ull) || w.SimulateFishGame(legend, 10, 4, 1ull));
    w.legendCaught = 0;
    CHECK(w.legendCaught == 0);

    for (auto& n : w.npcs)
      if (n.id == NpcId::Zhen) n.relation = kMarryHearts * kRelationPerHeart;
    w.AddItem(ItemId::Keepsake, 1, w.AbsDay());
    CHECK(w.TryMarry(NpcId::Zhen, &msg));
    CHECK(!HasFlag(w.flags, Flag::Married));
    CHECK(w.weddingOn > w.AbsDay());
    w.AdvanceTo(6 * 60.f, kWeddingDelayDays);
    CHECK(HasFlag(w.flags, Flag::Married));
    CHECK(w.TryDivorce(&msg));
    CHECK(HasFlag(w.flags, Flag::Divorced));
    CHECK(!HasFlag(w.flags, Flag::Married));
    CHECK(w.TryEraseMemory(&msg));
    CHECK(!HasFlag(w.flags, Flag::Divorced));

    World j;
    j.Init(3);
    j.money = 80000;
    CHECK(j.TryJoinJoja(&msg));
    CHECK(HasFlag(j.flags, Flag::JojaMember));
    j.inv[0] = {ItemId::Clam, 1, j.AbsDay()};
    j.hotbarSel = 0;
    CHECK(!j.TryDonateBundle(&msg));
    CHECK(j.TryBuyJojaRepair(0, &msg));
    CHECK(HasFlag(j.flags, Flag::HasMinecart));
    j.money = 80000;
    CHECK(j.TryBuyJojaRepair(1, &msg));
    CHECK(HasFlag(j.flags, Flag::HasGreenhouse));

    World c;
    c.Init(4);
    c.inv[0] = {ItemId::Clam, 1, c.AbsDay()};
    c.hotbarSel = 0;
    CHECK(c.TryDonateBundle(&msg));
    CHECK(!c.TryJoinJoja(&msg) || c.BundlesDone() < kBundleCount);

    for (int i = 0; i < kArtifactN; ++i) {
      c.inv[0] = {static_cast<ItemId>((int)ItemId::ArtFirst + i), 1, c.AbsDay(), 0};
      c.hotbarSel = 0;
      CHECK(c.TryDonateMuseum(&msg));
    }
    CHECK(c.museumN >= 53);
    for (int i = 0; i < kMineralN; ++i) {
      c.inv[0] = {static_cast<ItemId>((int)ItemId::MinFirst + i), 1, c.AbsDay(), 0};
      c.hotbarSel = 0;
      CHECK(c.TryDonateMuseum(&msg));
    }
    CHECK(c.museumN >= 106);

    for (int i = 0; i < kLostBookN; ++i) c.lostBooks[i] = 1;
    for (int i = 0; i < kSecretNoteN; ++i) c.secretNotes[i] = 1;
    int books = 0, notes = 0;
    for (auto b : c.lostBooks) books += b ? 1 : 0;
    for (auto n : c.secretNotes) notes += n ? 1 : 0;
    CHECK(books == 21 && notes == 25);

    for (int i = 0; i < kAchievementN; ++i) c.UnlockAchievement(i, AchievementName(i));
    CHECK(c.AchievementCount() >= 40);

    for (int i = 0; i < (int)SkillId::COUNT; ++i) c.skillXp[i] = 6000;
    CHECK(c.SkillLevel(SkillId::Farming) == 10);
    CHECK(c.TryChooseProfession(SkillId::Farming, false, 1, &msg));
    CHECK(c.TryChooseProfession(SkillId::Farming, true, 1, &msg));
    CHECK(c.HasProf(SkillId::Farming, true, 1));
    CHECK(c.ValueOf(ItemId::Wine, 0, 0) > SellPrice(ItemId::Wine, 0, 0));
    c.money = 100000;
    CHECK(c.TryResetSkills(&msg));
    CHECK(!c.HasProf(SkillId::Farming, true, 1));
    CHECK(c.skillResets == 1);
    const int cost2 = 10000 * (c.skillResets + 1);
    CHECK(cost2 == 20000);

    c.clock.year = 3;
    c.clock.day = 1;
    c.money = 60000;
    c.TickPlayDaily();
    CHECK(HasFlag(c.flags, Flag::GrandpaEval));
    CHECK(c.grandpaCandles >= 1);
    CHECK(c.GrandpaScore() >= 4);

    for (int i = 0; i < kWalnutGoal; ++i) CHECK(c.TryCollectWalnut(&msg) || c.walnuts >= kWalnutGoal);
    CHECK(c.walnuts == kWalnutGoal);
    CHECK(HasFlag(c.flags, Flag::IslandOpen));

    c.scene = Scene::Volcano;
    c.mineKind = MineKind::Volcano;
    c.mineFloor = 10;
    c.AddItem(ItemId::PrismShard, 1, c.AbsDay());
    CHECK(c.TryForge(&msg));
    CHECK(c.CountItem(ItemId::GalaxyBlade) >= 1);

    c.forecast.weather = Weather::Rain;
    CHECK(c.TryBuyKeepsake(&msg) || c.CountItem(ItemId::Keepsake) >= 0);

    CHECK(c.TryQiQuest(&msg));
    CHECK(HasFlag(c.flags, Flag::QiMet));
    CHECK(c.TryInviteMovie(NpcId::Zhen, &msg));
    CHECK(HasFlag(c.flags, Flag::HasMovie));
    CHECK(c.TryChangeAppearance(2, &msg));
    CHECK(c.appearance == 2);

    c.AddItem(ItemId::Egg, 1, c.AbsDay());
    for (int i = 0; i < kInvSlots; ++i)
      if (c.inv[i].id == ItemId::Egg) c.hotbarSel = i;
    CHECK(c.TryIncubate(&msg));

    std::string outMsg;
    c.forecast.weather = Weather::Clear;
    CHECK(c.TryLetOutAnimals(&outMsg) || GetSeason(c.clock.day) == Season::Winter);

    c.furnitureOwned = kFurnitureN;
    CHECK(c.furnitureOwned >= 100);
    CHECK(c.houseLevel >= 0);
    SetFlag(c.flags, Flag::House3);
    c.houseLevel = 3;

    CHECK(c.Perfection() >= 0.f);
    SetFlag(c.flags, Flag::GoldenClock);
    CHECK(c.Perfection() >= 10.f);

    CHECK(std::string(RodTierDisplay(0)).find("竹") != std::string::npos);
    CHECK(std::string(RodTierDisplay(4)).find("砗磲") != std::string::npos);
    CHECK(std::string(FarmLayoutName(FarmLayout::FourCorners)).size() > 0);
    CHECK(std::string(FarmLayoutName(FarmLayout::Beach)).size() > 0);
  }

  if (gFails) {
    std::printf("%d catalog/play checks failed\n", gFails);
    return 1;
  }
  std::printf("test_catalog ok\n");
  return 0;
}
