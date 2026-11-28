#include "World.hpp"
#include "Path.hpp"
#include "test_paths.hpp"

#include <array>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <string>

using namespace tide;

static int gFails = 0;

#define CHECK(cond)                                                                   \
  do {                                                                                \
    if (!(cond)) {                                                                    \
      std::printf("FAIL %s:%d  %s\n", __FILE__, __LINE__, #cond);                     \
      ++gFails;                                                                       \
    }                                                                                 \
  } while (0)

int main() {
  // Height stays in (0, 1).
  for (int m = 0; m < 3 * kMinutesPerDay; m += 13) {
    const float h = RawTideHeight(m);
    CHECK(h > 0.01f && h < 0.99f);
  }

  // Day-1 06:00 is a high-ish tide (shop morning).
  Clock dawn{1, 1, 6 * 60.f};
  TideInfo t0 = ComputeTide(dawn, Weather::Clear);
  CHECK(t0.height > 0.55f);
  CHECK(!t0.flatsWalkable);

  // Tide times drift: next-low at 06:00 is not the same two days in a row.
  Clock d2{1, 2, 6 * 60.f};
  TideInfo t1 = ComputeTide(d2, Weather::Clear);
  CHECK(std::fabs(t0.minutesToNextLow - t1.minutesToNextLow) > 8.f);

  {
    const auto lows = ForecastLows({1, 1, 6 * 60.f}, 3);
    CHECK(lows.size() == 3);
    CHECK(lows[0].day == 1);
    CHECK(lows[1].day == 2);
    CHECK(lows[2].day == 3);
    float sum = 0.f;
    int n = 0;
    const auto week = ForecastLows({1, 1, 6 * 60.f}, 6);
    for (int i = 0; i + 1 < (int)week.size(); ++i) {
      int dlt = std::abs(week[i + 1].minuteOfDay - week[i].minuteOfDay);
      dlt = std::min(dlt, kMinutesPerDay - dlt);
      sum += float(dlt);
      ++n;
    }
    const float mean = n ? sum / float(n) : 0.f;
    CHECK(mean > 30.f && mean < 90.f);
  }

  {
    World nav;
    nav.Init(2026);
    const auto toShop = FindPath(nav, nav.player, ShopRect().pos, 8.f);
    CHECK(!toShop.empty());
    CHECK(Dist(toShop.back(), ShopRect().pos) < 24.f);
    nav.player = toShop.back();
    CHECK(Dist(nav.player, ShopRect().pos) < 24.f);
    // Stay on land until a low tide, then the flats path must exist.
    for (int n = 0; n < 8 && !nav.tide.flatsWalkable; ++n) {
      float wait = nav.tide.minutesToNextLow + 12.f;
      int add = 0;
      float m = nav.clock.minute + wait;
      while (m >= kMinutesPerDay) {
        m -= kMinutesPerDay;
        add++;
      }
      nav.AdvanceTo(m, add);
    }
    if (nav.tide.flatsWalkable) {
      const auto toFlats = FindPath(nav, ShopRect().pos, Vec2{200.f, 130.f}, 10.f);
      CHECK(!toFlats.empty());
    }
  }

  // A typical day has a walkable window (not always flooded, not always dry).
  int walk = 0;
  Clock c{1, 1, 0};
  for (int m = 0; m < kMinutesPerDay; m += 10) {
    c.minute = float(m);
    if (ComputeTide(c, Weather::Clear).flatsWalkable) walk++;
  }
  CHECK(walk > 20 && walk < 120);

  // Typhoon blocks the flats even at astronomical low water.
  c.minute = 0;
  float minH = 1;
  float minM = 0;
  for (int m = 0; m < kMinutesPerDay; m += 5) {
    const float h = RawTideHeight(AbsoluteMinutes(Clock{1, 1, float(m)}));
    if (h < minH) {
      minH = h;
      minM = float(m);
    }
  }
  TideInfo surge = ComputeTide(Clock{1, 1, minM}, Weather::Typhoon);
  CHECK(surge.typhoonSurge);
  CHECK(!surge.flatsWalkable);

  // Seasons: 28 days each, 112-day year.
  CHECK(GetSeason(1) == Season::Spring);
  CHECK(GetSeason(28) == Season::Spring);
  CHECK(GetSeason(29) == Season::Summer);
  CHECK(GetSeason(57) == Season::Autumn);
  CHECK(GetSeason(85) == Season::Winter);
  CHECK(GetSeason(112) == Season::Winter);

  // Weather omen is deterministic per seed/day.
  auto f1 = ForecastForDay(42, 1, 8);
  auto f2 = ForecastForDay(42, 1, 8);
  CHECK(f1.weather == f2.weather);
  CHECK(f1.chenFishes == f2.chenFishes);
  CHECK(f1.swallowsLow == (f1.weather == Weather::Rain || f1.weather == Weather::Storm ||
                           f1.weather == Weather::Typhoon));

  // Freshness: 阿珍 refuses seafood older than one day.
  CHECK(ZhenAccepts(ItemId::Clam, 0, 0));
  CHECK(ZhenAccepts(ItemId::FlowerClam, 0, 1));
  CHECK(!ZhenAccepts(ItemId::Clam, 0, 2));
  CHECK(!ZhenAccepts(ItemId::Sandworm, 0, 0));

  // Clam bed is ready after three daily ticks.
  World w;
  w.Init(2026);
  {
    const uint64_t savedFlags = w.flags;
    CHECK(!w.TideForecastUnlocked());
    SetFlag(w.flags, Flag::ChenToldTide);
    CHECK(w.TideForecastUnlocked());
    w.flags = savedFlags;
    int* chenRel = nullptr;
    for (auto& n : w.npcs)
      if (n.id == NpcId::Chen) chenRel = &n.relation;
    CHECK(chenRel != nullptr);
    const int savedRel = *chenRel;
    *chenRel = 3 * kRelationPerHeart;
    CHECK(w.TideForecastUnlocked());
    *chenRel = savedRel;
    CHECK(!w.TideForecastUnlocked());
  }
  CHECK(w.AddItem(ItemId::SeedClam, 2, w.AbsDay()) >= 1);
  int clamIndex = -1;
  for (int i = 0; i < (int)w.plots.size(); ++i)
    if (w.plots[i].kind == PlotKind::ClamBed) {
      clamIndex = i;
      break;
    }
  CHECK(clamIndex >= 0);
  w.tide.flatsWalkable = true;
  Interactable plant;
  plant.kind = InteractKind::Plot;
  plant.index = clamIndex;
  const std::string planted = w.Act(plant, nullptr);
  CHECK(w.plots[clamIndex].occupied);
  const float e0 = w.ecology;
  w.AdvanceTo(6 * 60.f, 1);
  w.AdvanceTo(6 * 60.f, 1);
  w.AdvanceTo(6 * 60.f, 1);
  CHECK(w.plots[clamIndex].growth >= 0.98f);

  // Leaving a rock flipped overnight harms ecology.
  w.rocks[0].flipped = true;
  w.rocks[0].replaced = false;
  w.AdvanceTo(6 * 60.f, 1);
  CHECK(w.ecology < e0 - 0.02f);

  // Save / load preserves money and flags.
  w.money = 321;
  SetFlag(w.flags, Flag::MetChen);
  const std::string path = tide_test::SavePath("sim_slot");
  CHECK(w.Save(path));
  World w2;
  CHECK(w2.Load(path));
  CHECK(w2.money == 321);
  CHECK(HasFlag(w2.flags, Flag::MetChen));

  // High tide waterline sits near the dike; low tide near the sea.
  {
    World vis;
    vis.Init(2026);
    vis.clock = Clock{1, 1, 6 * 60.f};
    vis.tide = ComputeTide(vis.clock, Weather::Clear);
    CHECK(vis.tide.height > 0.7f);
    CHECK(vis.WaterlineY() > kBeachTop - 30);
    vis.clock.minute = minM;
    vis.tide = ComputeTide(vis.clock, Weather::Clear);
    CHECK(vis.WaterlineY() < kFlatsTop + 80);
  }

  // Journal start page is marked unlocked.
  int pn = 0;
  const JournalPage* pages = JournalPages(&pn);
  CHECK(pn >= 8);
  CHECK(pages[0].startUnlocked);

  CHECK(kSitTimeScale > 0.f && kSitTimeScale < 1.f);
  {
    World a;
    World b;
    a.Init(1);
    b.Init(1);
    a.Tick(8.f, true, 1.f);
    b.Tick(8.f, true, kSitTimeScale);
    CHECK(b.clock.minute < a.clock.minute);
  }

  {
    World w;
    w.Init(2026);
    CHECK(w.drift.empty());
    const float wait = ComputeTide(w.clock, w.forecast.weather).minutesToNextLow + 8.f;
    int add = 0;
    float m = w.clock.minute + wait;
    while (m >= kMinutesPerDay) {
      m -= kMinutesPerDay;
      add++;
    }
    w.AdvanceTo(m, add);
    CHECK(!w.drift.empty());
  }

  {
    World w;
    w.Init(2026);
    float wait = ComputeTide(w.clock, w.forecast.weather).minutesToNextLow + 8.f;
    int add = 0;
    float m = w.clock.minute + wait;
    while (m >= kMinutesPerDay) {
      m -= kMinutesPerDay;
      add++;
    }
    w.AdvanceTo(m, add);
    wait = ComputeTide(w.clock, w.forecast.weather).minutesToNextHigh + 8.f;
    add = 0;
    m = w.clock.minute + wait;
    while (m >= kMinutesPerDay) {
      m -= kMinutesPerDay;
      add++;
    }
    w.AdvanceTo(m, add);
    if (w.tide.phase != TidePhase::High) {
      for (int i = 0; i < 500 && w.tide.phase != TidePhase::High; ++i) w.Tick(1.f, true, 1.f);
    }
    CHECK(w.tide.phase == TidePhase::High);
    int land = 0;
    int wet = 0;
    for (const auto& d : w.drift) {
      if (d.taken) continue;
      if (d.pos.y >= w.WaterlineY()) land++;
      else wet++;
    }
    CHECK(wet == 0);
    if (w.forecast.weather != Weather::Typhoon) CHECK(land >= 1);
  }

  {
    World w;
    w.Init(1);
    w.tide.flatsWalkable = true;
    w.hasBoat = true;
    w.inBoat = true;
    w.player = {450, 140};
    CHECK(w.Query(w.player).kind == InteractKind::Boat);
    w.inBoat = false;
    CHECK(w.Query(w.player).kind == InteractKind::Sand);
  }

  {
    World w;
    w.Init(1);
    w.shopOpenToday = true;
    w.clock.minute = 8 * 60.f;
    w.tide = ComputeTide(w.clock, w.forecast.weather);
    w.Tick(1.f, true, 1.f);
    bool visiting = false;
    for (const auto& n : w.npcs)
      if (n.visitingShop) visiting = true;
    CHECK(visiting);
    w.clock.minute = 12 * 60.f;
    w.Tick(0.3f, true, 1.f);
    for (const auto& n : w.npcs) CHECK(!n.visitingShop);
  }

  {
    World w;
    w.Init(1);
    int n = 0;
    const Recipe* rs = Recipes(&n);
    int wineIdx = -1, teaIdx = -1, boilIdx = -1;
    for (int i = 0; i < n; ++i) {
      if (rs[i].result == ItemId::RiceWine) wineIdx = i;
      if (rs[i].result == ItemId::Tea) teaIdx = i;
      if (rs[i].result == ItemId::BoiledClam && rs[i].need[0] == ItemId::Clam) boilIdx = i;
    }
    CHECK(wineIdx >= 0 && teaIdx >= 0 && boilIdx >= 0);
    std::string msg;
    for (int i = 0; i < kWineJarCharges; ++i) CHECK(w.TryCook(wineIdx, &msg));
    CHECK(!w.TryCook(wineIdx, &msg));
    CHECK(std::strcmp(msg.c_str(), "坛子见底了。") == 0);
    for (int i = 0; i < kMaxTea; ++i) CHECK(w.TryCook(teaIdx, &msg));
    CHECK(!w.TryCook(teaIdx, &msg));
    CHECK(!HasFlag(w.flags, Flag::JournalSoup));
    w.AddItem(ItemId::Clam, 8, w.AbsDay());
    CHECK(w.TryCook(boilIdx, &msg));
    CHECK(HasFlag(w.flags, Flag::JournalSoup));
  }

  {
    World w;
    w.Init(1);
    w.tide.flatsWalkable = true;
    w.player = {450, 140};
    const auto it = w.Query(w.player);
    CHECK(it.kind == InteractKind::Sand);
    for (int i = 0; i < kMaxSandDigs; ++i) w.Act(it, nullptr);
    CHECK(w.sandDigsToday == kMaxSandDigs);
    const std::string refuse = w.Act(it, nullptr);
    CHECK(refuse.find("明天") != std::string::npos);
  }

  {
    World w;
    w.Init(2026);
    const Vec2 a0 = w.rocks[0].pos;
    w.rocks[0].flipped = true;
    w.rocks[0].replaced = false;
    w.shopOpenToday = true;
    w.wineJarsLeft = 2;
    w.drift.push_back(DriftBit{{210, 176}, ItemId::InjuredBird, false});
    const std::string path = tide_test::SavePath("sim_slot2");
    CHECK(w.Save(path));
    World w2;
    CHECK(w2.Load(path));
    CHECK(w2.seed == 2026);
    CHECK(std::fabs(w2.rocks[0].pos.x - a0.x) < 0.05f);
    CHECK(w2.rocks[0].flipped);
    CHECK(w2.shopOpenToday);
    CHECK(w2.wineJarsLeft == 2);
    bool bird = false;
    for (const auto& d : w2.drift)
      if (d.item == ItemId::InjuredBird) bird = true;
    CHECK(bird);
    World other;
    other.Init(1);
    CHECK(other.rocks[0].pos.x != a0.x || other.rocks[0].pos.y != a0.y);
  }

  {
    World w;
    w.Init(1);
    w.AddItem(ItemId::Starfish, 2, w.AbsDay());
    w.AddItem(ItemId::SeedClam, 3, w.AbsDay());
    w.AddItem(ItemId::Clam, 2, w.AbsDay());
    const int seeds = w.CountItem(ItemId::SeedClam);
    std::string m;
    w.SellAtShop(&m);
    CHECK(w.CountItem(ItemId::Starfish) == 2);
    CHECK(w.CountItem(ItemId::SeedClam) == seeds);
    CHECK(w.CountItem(ItemId::Clam) == 0);
  }

  {
    World w;
    w.Init(2026);
    w.clock = Clock{1, 1, 6 * 60.f};
    w.forecast = ForecastForDay(2026, 1, 1);
    w.tide = ComputeTide(w.clock, Weather::Clear);
    const Vec2 ji = NpcPlaceAt(NpcId::Ji, w.clock, w.forecast, false, 0);
    CHECK(ji.y > w.WaterlineY());
  }

  {
    World w;
    w.Init(1);
    w.rocks[0].flipped = true;
    w.rocks[0].replaced = false;
    w.AdvanceTo(6 * 60.f, 1);
    CHECK(!w.rocks[0].flipped);
    CHECK(w.rocks[0].replaced);
  }

  {
    World w;
    w.Init(1);
    w.drift.push_back(DriftBit{{200, 196}, ItemId::InjuredBird, false});
    const auto it = w.Query({200, 196});
    CHECK(it.kind == InteractKind::Drift);
    CHECK(std::strstr(it.title, "海鸟") != nullptr);
    w.Act(it, nullptr);
    CHECK(w.birdDaysLeft == 3);
    CHECK(w.CountItem(ItemId::InjuredBird) == 0);
  }

  {
    int pn = 0;
    const JournalPage* jp = JournalPages(&pn);
    Flag forageUnlock = Flag::ShopOpened;
    Flag soupUnlock = Flag::ShopOpened;
    for (int i = 0; i < pn; ++i) {
      if (std::strcmp(jp[i].title, "赶海") == 0) forageUnlock = jp[i].unlock;
      if (std::strcmp(jp[i].title, "蛤蜊汤") == 0) soupUnlock = jp[i].unlock;
    }
    CHECK(forageUnlock == Flag::FirstForage);
    CHECK(soupUnlock == Flag::JournalSoup);
    CHECK(forageUnlock != soupUnlock);
  }

  {
    World w;
    w.Init(1);
    CHECK(w.stamina == kStaminaMax);
    CHECK((int)w.farm.size() == kFarmCols * kFarmRows);
    CHECK(kFarmCols >= 8 && kFarmRows >= 6);
    std::string blocked;
    w.stamina = 0;
    CHECK(!w.TrySpendStamina(8, &blocked));
    CHECK(blocked.find("力气") != std::string::npos);
    w.player = FarmCellPos(0, 0);
    const auto hoe = w.Query(w.player);
    CHECK(hoe.kind == InteractKind::Farm);
    const std::string no = w.Act(hoe, nullptr);
    CHECK(no.find("力气") != std::string::npos);
    CHECK(!w.farm[0].tilled);
    w.stamina = kStaminaMax;
    CHECK(w.Act(hoe, nullptr).find("锄") != std::string::npos);
    CHECK(w.farm[0].tilled);
    CHECK(w.Act(hoe, nullptr).find("种") != std::string::npos);
    CHECK(w.farm[0].crop == CropId::Greens);
    CHECK(w.Act(hoe, nullptr).find("浇") != std::string::npos);
    CHECK(w.farm[0].watered);
    for (int d = 0; d < 3; ++d) {
      w.AdvanceTo(8 * 60.f, 1);
      w.player = FarmCellPos(0, 0);
      auto grow = w.Query(w.player);
      if (w.farm[0].stage < 3 && !w.farm[0].watered) w.Act(grow, nullptr);
    }
    CHECK(w.farm[0].stage >= 3);
    w.player = FarmCellPos(0, 0);
    CHECK(w.Act(w.Query(w.player), nullptr).find("收") != std::string::npos);
    CHECK(w.CountItem(ItemId::CropGreens) >= 1);
    w.farm[3].tilled = true;
    w.farm[3].crop = CropId::Melon;
    w.farm[3].stage = 1;
    w.clock.day = 1;
    w.AdvanceTo(8 * 60.f, 1);
    CHECK(w.farm[3].crop == CropId::None);
    w.stamina = 12;
    w.AdvanceTo(6 * 60.f, 1);
    CHECK(w.stamina == kStaminaMax);
  }

  {
    World w;
    w.Init(1);
    CHECK(w.CountItem(ItemId::Keepsake) == 0);
    CHECK(CanMarry(NpcId::Chen));
    CHECK(CanMarry(NpcId::Zhen));
    for (auto& n : w.npcs)
      if (n.id == NpcId::Zhen) n.relation = kMarryHearts * kRelationPerHeart;
    CHECK(w.HeartsOfNpc(NpcId::Zhen) == kMarryHearts);
    std::string msg;
    CHECK(!w.TryMarry(NpcId::Zhen, &msg));
    CHECK(msg.find("红线") != std::string::npos);
    CHECK(w.AddItem(ItemId::Keepsake, 1, w.AbsDay()) >= 1);
    CHECK(w.TryMarry(NpcId::Zhen, &msg));
    CHECK(msg.find("三日") != std::string::npos);
    CHECK(!HasFlag(w.flags, Flag::Married));
    CHECK(w.spouseId == NpcId::Zhen);
    CHECK(w.weddingOn >= 0);
    for (int i = 0; i < kWeddingDelayDays; ++i) w.AdvanceTo(6 * 60.f, 1);
    CHECK(HasFlag(w.flags, Flag::Married));
    CHECK(HasFlag(w.flags, Flag::WeddingDone));
    CHECK(!w.TryMarry(NpcId::Lin, &msg));
  }

  {
    World w;
    w.Init(1);
    std::string msg;
    CHECK(!w.TryDate(NpcId::Zhen, &msg));
    for (auto& n : w.npcs)
      if (n.id == NpcId::Zhen) n.relation = kDateHearts * kRelationPerHeart;
    CHECK(w.HeartsOfNpc(NpcId::Zhen) == kDateHearts);
    CHECK(!w.TryDate(NpcId::Zhen, &msg));
    CHECK(msg.find("潮花") != std::string::npos);
    CHECK(w.AddItem(ItemId::TideFlower, 1, w.AbsDay()) >= 1);
    CHECK(w.TryDate(NpcId::Zhen, &msg));
    CHECK(HasFlag(w.flags, Flag::Dating));
    CHECK(w.datingId == NpcId::Zhen);
  }

  {
    World w;
    w.Init(1);
    int chenI = 0;
    for (int i = 0; i < (int)w.npcs.size(); ++i)
      if (w.npcs[i].id == NpcId::Chen) chenI = i;
    w.npcs[chenI].relation = 20;
    Interactable talk;
    talk.kind = InteractKind::Npc;
    talk.index = chenI;
    CHECK(w.Act(talk, nullptr) == "talk");
    CHECK(w.npcs[chenI].heartSeen != 0);
    const auto lines = w.Talk(NpcId::Chen, false);
    CHECK(!lines.empty());
  }

  {
    World w;
    w.Init(1);
    std::string msg;
    CHECK(w.quests[0].kind == QuestKind::Deliver);
    CHECK(w.quests[1].kind == QuestKind::Gather);
    CHECK(w.quests[2].kind == QuestKind::Talk);
    CHECK(w.TryAcceptQuest(0, &msg));
    w.AddItem(ItemId::Clam, 3, w.AbsDay());
    const int money0 = w.money;
    CHECK(w.TryTurnInQuest(0, &msg));
    CHECK(w.quests[0].completed);
    CHECK(w.money == money0 + w.quests[0].reward);
    CHECK(w.TryAcceptQuest(1, &msg));
    w.AddItem(ItemId::FlowerClam, 2, w.AbsDay());
    CHECK(w.TryTurnInQuest(1, &msg));
    CHECK(w.quests[1].completed);
    CHECK(w.TryAcceptQuest(2, &msg));
    int chenI = 0;
    for (int i = 0; i < (int)w.npcs.size(); ++i)
      if (w.npcs[i].id == NpcId::Chen) chenI = i;
    Interactable talk;
    talk.kind = InteractKind::Npc;
    talk.index = chenI;
    CHECK(w.Act(talk, nullptr) == "talk");
    CHECK(w.quests[2].completed);
    CHECK(w.quests[3].kind == QuestKind::Story);
    CHECK(w.TryAcceptQuest(3, &msg));
    int mayorI = 0;
    for (int i = 0; i < (int)w.npcs.size(); ++i)
      if (w.npcs[i].id == NpcId::Mayor) mayorI = i;
    Interactable mayorTalk;
    mayorTalk.kind = InteractKind::Npc;
    mayorTalk.index = mayorI;
    CHECK(w.Act(mayorTalk, nullptr) == "talk");
    CHECK(w.storyStage == 1);
    CHECK(w.quests[3].from == NpcId::Lin);
    CHECK(w.quests[3].item == ItemId::Starfish);
    CHECK(w.TryAcceptQuest(3, &msg));
    w.AddItem(ItemId::Starfish, 1, w.AbsDay());
    CHECK(w.TryTurnInQuest(3, &msg));
    CHECK(w.storyStage == 2);
    CHECK(w.quests[3].from == NpcId::Chen);
  }

  {
    const float a = ShoreJog(90.f, 1);
    const float b = ShoreJog(248.f, 1);
    const float c = ShoreJog(300.f, 1);
    CHECK(std::fabs(a - b) > 8.f);
    CHECK(std::fabs(b - c) > 8.f);
    CHECK(std::fabs(a - c) > 8.f);
  }

  {
    World w;
    w.Init(1);
    w.player = HomeRect().pos;
    CHECK(w.Query(w.player).kind == InteractKind::DoorHome);
    CHECK(w.Act(w.Query(w.player), nullptr).size() > 0);
    CHECK(w.scene == Scene::Home);
    w.player = InteriorBed().pos;
    CHECK(w.Query(w.player).kind == InteractKind::Bed);
    w.player = InteriorDoor().pos;
    w.Act(w.Query(w.player), nullptr);
    CHECK(w.scene == Scene::Overworld);
    w.player = ShopRect().pos;
    CHECK(w.Query(w.player).kind == InteractKind::DoorShop);
    w.Act(w.Query(w.player), nullptr);
    CHECK(w.scene == Scene::Shop);
    w.player = InteriorDoor().pos;
    CHECK(w.Query(w.player).kind == InteractKind::DoorOut);
    w.Act(w.Query(w.player), nullptr);
    CHECK(w.scene == Scene::Overworld);
  }

  {
    World w;
    w.Init(1);
    w.inv[0] = {ItemId::Clam, 5, w.AbsDay()};
    w.hotbarSel = 0;
    w.player = ShippingBinPlace().pos;
    CHECK(w.Query(w.player).kind == InteractKind::ShippingBin);
    const int money0 = w.money;
    std::string msg;
    CHECK(w.TryShipSelected(&msg));
    CHECK(w.bin[0].count == 5);
    CHECK(w.CountItem(ItemId::Clam) == 0);
    w.AdvanceTo(6 * 60.f, 1);
    CHECK(w.money > money0);
    CHECK(w.bin[0].count == 0);
  }

  {
    World w;
    w.Init(1);
    CHECK(IsLanternFestival(71));
    w.clock.day = 71;
    w.clock.minute = 18 * 60.f;
    w.Tick(0.2f, true, 1.f);
    CHECK(w.IsFestivalToday());
    w.player = FestivalStallPlace().pos;
    CHECK(w.Query(w.player).kind == InteractKind::FestivalStall);
    CHECK(w.CountItem(ItemId::Keepsake) == 0);
    w.Act(w.Query(w.player), nullptr);
    CHECK(HasFlag(w.flags, Flag::FestivalSeen));
    CHECK(w.CountItem(ItemId::Keepsake) == 1);
    w.Act(w.Query(w.player), nullptr);
    CHECK(w.CountItem(ItemId::Keepsake) == 1);
  }

  {
    World w;
    w.Init(1);
    w.farm[0].tilled = true;
    w.farm[0].watered = true;
    w.farm[0].crop = CropId::Greens;
    w.farm[0].stage = 2;
    std::string acceptMsg;
    CHECK(w.TryAcceptQuest(0, &acceptMsg));
    w.bin[0] = {ItemId::Clam, 3, w.AbsDay()};
    w.EnterScene(Scene::Home);
    w.spouseId = NpcId::Zhen;
    SetFlag(w.flags, Flag::Married);
    SetFlag(w.flags, Flag::Dating);
    w.datingId = NpcId::Zhen;
    w.houseLevel = 2;
    w.skillProf5[0] = 1;
    w.hutchCritter = ItemId::Crab;
    w.stamina = 37.f;
    const std::string path = tide_test::SavePath("sim_slot3");
    CHECK(w.Save(path));
    World w2;
    CHECK(w2.Load(path));
    CHECK(w2.farm[0].tilled);
    CHECK(w2.farm[0].watered);
    CHECK(w2.farm[0].crop == CropId::Greens);
    CHECK(w2.farm[0].stage == 2);
    CHECK(w2.quests[0].accepted);
    CHECK(w2.bin[0].id == ItemId::Clam);
    CHECK(w2.bin[0].count == 3);
    CHECK(w2.scene == Scene::Home);
    CHECK(w2.spouseId == NpcId::Zhen);
    CHECK(w2.datingId == NpcId::Zhen);
    CHECK(w2.houseLevel == 2);
    CHECK(w2.skillProf5[0] == 1);
    CHECK(w2.hutchCritter == ItemId::Crab);
    CHECK(std::fabs(w2.stamina - 37.f) < 0.05f);
  }

  {
    World sit;
    sit.Init(1);
    sit.sitting = true;
    const std::string path = tide_test::SavePath("sim_slot_sit");
    CHECK(sit.Save(path));
    World loaded;
    CHECK(loaded.Load(path));
    CHECK(loaded.sitting);
    World run;
    run.Init(1);
    loaded.Tick(8.f, true, loaded.sitting ? kSitTimeScale : 1.f);
    run.Tick(8.f, true, 1.f);
    CHECK(loaded.clock.minute < run.clock.minute);
  }

  {
    World w;
    w.Init(1);
    w.tide.flatsWalkable = true;
    w.tide.height = 0.18f;
    w.stamina = kStaminaMax;

    CHECK(w.CanWalk({160, 236}));
    CHECK(w.CanWalk({200, 130}));
    w.EnterScene(Scene::Home);
    CHECK(w.CanWalk(InteriorSpawn(Scene::Home)));
    CHECK(w.CanWalk(InteriorDoor().pos));
    CHECK(w.CanWalk(InteriorBed().pos));
    CHECK(w.CanWalk(InteriorStove().pos));
    w.EnterScene(Scene::Shop);
    CHECK(w.CanWalk(InteriorCounter().pos));
    CHECK(w.CanWalk(InteriorDoor().pos));
    w.ExitInterior();
    w.hasBoat = true;
    w.inBoat = true;
    CHECK(w.CanWalk({88, 76}));
    w.inBoat = false;
    w.hasBoat = false;

    // Last InteractKind in World.hpp. Adding a kind must extend the coverage below.
    CHECK((int)InteractKind::FestivalStall == 22);
    CHECK((int)InteractKind::Cask == 54);
    CHECK((int)InteractKind::COUNT > 54);
    std::array<unsigned char, 256> seen{};
    auto mark = [&](InteractKind k) {
      if (k != InteractKind::None) seen[static_cast<int>(k)] = 1;
    };
    auto at = [&](Vec2 p) {
      w.player = p;
      const Interactable it = w.Query(w.player);
      mark(it.kind);
      return it;
    };

    CHECK(at(w.npcs[0].pos).kind == InteractKind::Npc);
    CHECK(w.Act(at(w.npcs[0].pos), nullptr) == "talk");

    CHECK(at(w.plots[0].pos).kind == InteractKind::Plot);
    CHECK(!w.Act(at(w.plots[0].pos), nullptr).empty());

    CHECK(at(w.rocks[0].pos).kind == InteractKind::Rock);
    CHECK(!w.Act(at(w.rocks[0].pos), nullptr).empty());

    w.bubbles.push_back(Bubble{{410.f, 130.f}, false});
    CHECK(at({410.f, 130.f}).kind == InteractKind::Bubble);
    CHECK(!w.Act(at({410.f, 130.f}), nullptr).empty());

    w.drift.clear();
    w.drift.push_back(DriftBit{{210.f, 176.f}, ItemId::Plank, false});
    CHECK(at({210.f, 176.f}).kind == InteractKind::Drift);
    CHECK(!w.Act(at({210.f, 176.f}), nullptr).empty());
    CHECK(w.CountItem(ItemId::Plank) >= 1);

    CHECK(at(DikeSit().pos).kind == InteractKind::SitDike);
    CHECK(w.Act(at(DikeSit().pos), nullptr).find("海") != std::string::npos);
    CHECK(w.sitting);
    w.Act(at(DikeSit().pos), nullptr);
    CHECK(!w.sitting);

    SetFlag(w.flags, Flag::PoToldShellBed);
    CHECK(at(ShellBed().pos).kind == InteractKind::ShellBed);
    CHECK(w.Act(at(ShellBed().pos), nullptr).find("贝壳") != std::string::npos);

    CHECK(at({450.f, 140.f}).kind == InteractKind::Sand);
    CHECK(!w.Act(at({450.f, 140.f}), nullptr).empty());

    w.AddItem(ItemId::SeedVial, 1, w.AbsDay());
    CHECK(at(StrangePlantSpot().pos).kind == InteractKind::StrangePlant);
    CHECK(w.Act(at(StrangePlantSpot().pos), nullptr).find("种") != std::string::npos);
    CHECK(w.strangePlantGrown);

    w.birdDaysLeft = 2;
    CHECK(at(FindLandmark(w.layoutId,"bird")->pos).kind == InteractKind::Bird);
    CHECK(!w.Act(at(FindLandmark(w.layoutId,"bird")->pos), nullptr).empty());

    CHECK(at(QuestBoardPlace().pos).kind == InteractKind::QuestBoard);
    CHECK(w.Act(at(QuestBoardPlace().pos), nullptr) == "quests");

    CHECK(at(HomeRect().pos).kind == InteractKind::DoorHome);
    w.Act(at(HomeRect().pos), nullptr);
    CHECK(w.scene == Scene::Home);
    CHECK(w.Query(w.player).kind == InteractKind::DoorOut);
    CHECK(at(InteriorBed().pos).kind == InteractKind::Bed);
    CHECK(w.Act(at(InteriorBed().pos), nullptr) == "sleep");
    CHECK(at(InteriorStove().pos).kind == InteractKind::Stove);
    CHECK(w.Act(at(InteriorStove().pos), nullptr) == "cook");
    CHECK(at(InteriorJournal().pos).kind == InteractKind::Journal);
    CHECK(w.Act(at(InteriorJournal().pos), nullptr) == "journal");
    CHECK(at(InteriorDoor().pos).kind == InteractKind::DoorOut);
    w.Act(at(InteriorDoor().pos), nullptr);
    CHECK(w.scene == Scene::Overworld);

    CHECK(at(ShopRect().pos).kind == InteractKind::DoorShop);
    w.Act(at(ShopRect().pos), nullptr);
    CHECK(w.scene == Scene::Shop);
    CHECK(w.Query(w.player).kind == InteractKind::DoorOut);
    CHECK(at(InteriorCounter().pos).kind == InteractKind::ShopCounter);
    CHECK(!w.Act(at(InteriorCounter().pos), nullptr).empty());
    CHECK(w.shopOpenToday);
    CHECK(at(InteriorDoor().pos).kind == InteractKind::DoorOut);
    w.Act(at(InteriorDoor().pos), nullptr);
    CHECK(w.scene == Scene::Overworld);

    CHECK(at(ShippingBinPlace().pos).kind == InteractKind::ShippingBin);
    CHECK(!w.Act(at(ShippingBinPlace().pos), nullptr).empty());

    w.clock.day = 71;
    w.clock.minute = 18 * 60.f;
    CHECK(at(FestivalStallPlace().pos).kind == InteractKind::FestivalStall);
    CHECK(!w.Act(at(FestivalStallPlace().pos), nullptr).empty());
    w.clock.day = 1;
    w.clock.minute = 12 * 60.f;

    CHECK(at(FarmCellPos(1, 1)).kind == InteractKind::Farm);

    w.hasBoat = true;
    CHECK(at(BoatDock().pos).kind == InteractKind::Boat);
    CHECK(w.Act(at(BoatDock().pos), nullptr).find("船") != std::string::npos);
    CHECK(w.inBoat);
    w.Act(at(w.player), nullptr);
    CHECK(!w.inBoat);

    CHECK(at(MineEntrance().pos).kind == InteractKind::DoorMine);
    w.Act(at(MineEntrance().pos), nullptr);
    CHECK(w.scene == Scene::Mine);
    CHECK(at(InteriorDoor().pos).kind == InteractKind::DoorOut);
    CHECK(!w.mineRocks.empty());
    CHECK(at(w.mineRocks[0].pos).kind == InteractKind::MineRock);
    CHECK(!w.Act(at(w.mineRocks[0].pos), nullptr).empty());
    CHECK(!w.mineMobs.empty());
    CHECK(at(w.mineMobs[0].pos).kind == InteractKind::MineMob);
    CHECK(!w.Act(at(w.mineMobs[0].pos), nullptr).empty());
    CHECK(at(InteriorLadder().pos).kind == InteractKind::MineLadder);
    CHECK(!w.Act(at(InteriorLadder().pos), nullptr).empty());
    w.Act(at(InteriorDoor().pos), nullptr);
    CHECK(w.scene == Scene::Overworld);

    CHECK(at(CoopRect().pos).kind == InteractKind::DoorCoop);
    w.Act(at(CoopRect().pos), nullptr);
    CHECK(w.scene == Scene::Coop);
    CHECK(at(w.coopAnimals[0].pos).kind == InteractKind::Animal);
    CHECK(!w.Act(at(w.coopAnimals[0].pos), nullptr).empty());
    CHECK(w.CountItem(ItemId::Egg) >= 1);
    w.Act(at(InteriorDoor().pos), nullptr);

    CHECK(at(BarnRect().pos).kind == InteractKind::DoorBarn);
    w.Act(at(BarnRect().pos), nullptr);
    CHECK(w.scene == Scene::Barn);
    CHECK(at(w.barnAnimals[0].pos).kind == InteractKind::Animal);
    CHECK(!w.Act(at(w.barnAnimals[0].pos), nullptr).empty());
    w.Act(at(InteriorDoor().pos), nullptr);

    CHECK(at(SmithRect().pos).kind == InteractKind::DoorSmith);
    w.Act(at(SmithRect().pos), nullptr);
    CHECK(at(InteriorAnvil().pos).kind == InteractKind::SmithAnvil);
    CHECK(!w.Act(at(InteriorAnvil().pos), nullptr).empty());
    w.Act(at(InteriorDoor().pos), nullptr);

    CHECK(at(CarpenterRect().pos).kind == InteractKind::DoorCarpenter);
    w.Act(at(CarpenterRect().pos), nullptr);
    CHECK(at(InteriorDesk().pos).kind == InteractKind::CarpenterDesk);
    CHECK(!w.Act(at(InteriorDesk().pos), nullptr).empty());
    w.Act(at(InteriorDoor().pos), nullptr);

    CHECK(at(SaloonRect().pos).kind == InteractKind::DoorSaloon);
    w.Act(at(SaloonRect().pos), nullptr);
    CHECK(at(InteriorBar().pos).kind == InteractKind::SaloonBar);
    w.money = 20;
    CHECK(!w.Act(at(InteriorBar().pos), nullptr).empty());
    w.Act(at(InteriorDoor().pos), nullptr);

    CHECK(at(HallRect().pos).kind == InteractKind::DoorHall);
    w.Act(at(HallRect().pos), nullptr);
    CHECK(at(InteriorBundle().pos).kind == InteractKind::BundleBoard);
    w.hotbarSel = 0;
    w.inv[0] = {ItemId::Clam, 1, w.AbsDay()};
    CHECK(!w.Act(at(InteriorBundle().pos), nullptr).empty());
    w.Act(at(InteriorDoor().pos), nullptr);

    CHECK(at(MuseumRect().pos).kind == InteractKind::DoorMuseum);
    w.Act(at(MuseumRect().pos), nullptr);
    CHECK(at(InteriorMuseum().pos).kind == InteractKind::MuseumCase);
    w.inv[0] = {ItemId::Starfish, 1, w.AbsDay()};
    CHECK(!w.Act(at(InteriorMuseum().pos), nullptr).empty());
    w.Act(at(InteriorDoor().pos), nullptr);

    SetFlag(w.flags, Flag::HasGreenhouse);
    CHECK(at(GreenhouseRect().pos).kind == InteractKind::DoorGreenhouse);
    w.Act(at(GreenhouseRect().pos), nullptr);
    CHECK(w.scene == Scene::Greenhouse);
    CHECK(at(GhCellPos(0, 0)).kind == InteractKind::Farm);
    w.Act(at(InteriorDoor().pos), nullptr);

    SetFlag(w.flags, Flag::HasHutch);
    CHECK(at(HutchRect().pos).kind == InteractKind::DoorHutch);
    w.Act(at(HutchRect().pos), nullptr);
    CHECK(w.scene == Scene::Hutch);
    CHECK(at(InteriorHutchPen().pos).kind == InteractKind::HutchPen);
    w.inv[0] = {ItemId::Crab, 1, w.AbsDay()};
    w.hotbarSel = 0;
    CHECK(!w.Act(at(InteriorHutchPen().pos), nullptr).empty());
    CHECK(w.hutchCritter == ItemId::Crab);
    w.Act(at(InteriorDoor().pos), nullptr);
    CHECK(w.scene == Scene::Overworld);

    CHECK(at(FishSpotPlace().pos).kind == InteractKind::FishSpot);
    CHECK(!w.Act(at(FishSpotPlace().pos), nullptr).empty());
    CHECK(at(FishPondPlace().pos).kind == InteractKind::FishPond);
    w.inv[0] = {ItemId::Fish, 1, w.AbsDay()};
    w.hotbarSel = 0;
    CHECK(!w.Act(at(FishPondPlace().pos), nullptr).empty());
    CHECK(at(FruitTreePos(0)).kind == InteractKind::FruitTree);
    CHECK(!w.Act(at(FruitTreePos(0)), nullptr).empty());

    w.clock.day = 5;
    CHECK(IsTravelCartDay(5));
    CHECK(at(TravelCartPlace().pos).kind == InteractKind::TravelCart);
    w.money = 40;
    CHECK(!w.Act(at(TravelCartPlace().pos), nullptr).empty());
    w.clock.day = 1;

    SetFlag(w.flags, Flag::HasHorse);
    CHECK(at(HorsePlace().pos).kind == InteractKind::Horse);
    CHECK(!w.Act(at(HorsePlace().pos), nullptr).empty());
    SetFlag(w.flags, Flag::HasScarecrow);
    w.scarecrowOnFarm = true;
    CHECK(at(ScarecrowPlace().pos).kind == InteractKind::Scarecrow);
    CHECK(!w.Act(at(ScarecrowPlace().pos), nullptr).empty());

    w.EnterScene(Scene::Home);
    CHECK(at(InteriorCraft().pos).kind == InteractKind::Craft);
    CHECK(!w.Act(at(InteriorCraft().pos), nullptr).empty());
    CHECK(at(InteriorChest().pos).kind == InteractKind::Chest);
    CHECK(!w.Act(at(InteriorChest().pos), nullptr).empty());
    CHECK(at(InteriorPet().pos).kind == InteractKind::Pet);
    CHECK(!w.Act(at(InteriorPet().pos), nullptr).empty());
    SetFlag(w.flags, Flag::HasChild);
    CHECK(at(InteriorChild().pos).kind == InteractKind::Child);
    CHECK(!w.Act(at(InteriorChild().pos), nullptr).empty());
    w.houseLevel = 3;
    SetFlag(w.flags, Flag::House3);
    CHECK(at(InteriorCellarDoor().pos).kind == InteractKind::DoorCellar);
    w.Act(at(InteriorCellarDoor().pos), nullptr);
    CHECK(w.scene == Scene::Cellar);
    CHECK(at(InteriorCask(0).pos).kind == InteractKind::Cask);
    w.inv[0] = {ItemId::RiceWine, 1, w.AbsDay()};
    w.hotbarSel = 0;
    CHECK(!w.Act(at(InteriorCask(0).pos), nullptr).empty());
    CHECK(w.casks[0].item == ItemId::RiceWine);
    w.Act(at(InteriorDoor().pos), nullptr);
    CHECK(w.scene == Scene::Home);
    w.ExitInterior();

    w.money = 20000;
    SetFlag(w.flags, Flag::HasBus);
    SetFlag(w.flags, Flag::HasMinecart);
    SetFlag(w.flags, Flag::HasQuarry);
    SetFlag(w.flags, Flag::IslandOpen);
    w.mineElevator = 10;
    w.AddItem(ItemId::KegKit, 2, w.AbsDay());
    w.AddItem(ItemId::HiveKit, 1, w.AbsDay());
    const Scene stay = w.scene;
    for (int k = (int)InteractKind::Hive; k < (int)InteractKind::COUNT; ++k) {
      const auto kind = static_cast<InteractKind>(k);
      Place p = w.PlayPlace(kind);
      Interactable it{kind, p.pos, 16.f, "互动", p.name, 0};
      mark(kind);
      w.scene = stay;
      w.Act(it, nullptr);
      w.scene = stay;
    }
    for (int k = 1; k < (int)InteractKind::COUNT; ++k)
      CHECK(seen[k] != 0);

    std::vector<Line> gifted;
    CHECK(w.CountItem(ItemId::RiceWine) >= 1);
    CHECK(w.TryGift(NpcId::Chen, &gifted));
    CHECK(!gifted.empty());
  }

  {
    World w;
    w.Init(1);
    w.tide.flatsWalkable = true;
    Vec2 chen{};
    for (const auto& n : w.npcs)
      if (n.id == NpcId::Chen) chen = n.pos;
    w.player = DikeSit().pos;
    CHECK(w.Query(w.player).kind == InteractKind::SitDike);
    w.player = chen;
    CHECK(w.Query(w.player).kind == InteractKind::Npc);
    SetFlag(w.flags, Flag::PoToldShellBed);
    for (auto& n : w.npcs)
      if (n.id == NpcId::Po) n.pos = {536.f, 152.f};
    w.player = ShellBed().pos;
    CHECK(w.Query(w.player).kind == InteractKind::ShellBed);
    w.player = {536.f, 152.f};
    CHECK(w.Query(w.player).kind == InteractKind::Npc);
  }

  {
    World w;
    w.Init(1);
    for (auto& n : w.npcs)
      if (n.id == NpcId::Qiang) n.relation = 20;
    CHECK(w.AddItem(ItemId::Driftwood, 1, w.AbsDay()) >= 1);
    std::vector<Line> g;
    CHECK(w.TryGift(NpcId::Qiang, &g));
    CHECK(HasFlag(w.flags, Flag::QiangWillBuild));
    CHECK(!w.hasBoat);
    w.AdvanceTo(6 * 60.f, 1);
    CHECK(HasFlag(w.flags, Flag::BoatReady));
    CHECK(w.hasBoat);
    w.player = BoatDock().pos;
    CHECK(w.Query(w.player).kind == InteractKind::Boat);
  }

  {
    World w;
    w.Init(1);
    CHECK(w.hp == kHpMax);
    CHECK(w.SkillLevel(SkillId::Farming) == 0);
    w.AddSkillXp(SkillId::Farming, 100);
    CHECK(w.SkillLevel(SkillId::Farming) == 1);
    w.AddSkillXp(SkillId::Farming, 6000);
    CHECK(w.SkillLevel(SkillId::Farming) == 10);
    CHECK(w.skillProf5[(int)SkillId::Farming] == 0);
    CHECK(w.PendingProfession(nullptr) == (int)SkillId::Farming);
    std::string prof;
    CHECK(!w.TryChooseProfession(SkillId::Farming, true, 1, &prof));
    CHECK(w.TryChooseProfession(SkillId::Farming, false, 1, &prof));
    CHECK(w.HasProf(SkillId::Farming, false, 1));
    CHECK(w.TryChooseProfession(SkillId::Farming, true, 1, &prof));
    CHECK(w.HasProf(SkillId::Farming, true, 1));
    CHECK((w.skillProf[(int)SkillId::Farming] & 3u) == 3u);

    w.player = FarmCellPos(0, 0);
    CHECK(w.Query(w.player).kind == InteractKind::Farm);
    CHECK(w.Act(w.Query(w.player), nullptr).find("锄") != std::string::npos);

    w.mineFloor = 1;
    w.GenerateMineFloor();
    w.EnterScene(Scene::Mine);
    CHECK((int)w.mineRocks.size() >= 6);
    CHECK(!w.mineMobs.empty());
    const int ore0 = w.CountItem(ItemId::CopperOre) + w.CountItem(ItemId::IronOre) +
                     w.CountItem(ItemId::Stone) + w.CountItem(ItemId::Geode);
    w.Act(w.Query(w.mineRocks[0].pos), nullptr);
    const int ore1 = w.CountItem(ItemId::CopperOre) + w.CountItem(ItemId::IronOre) +
                     w.CountItem(ItemId::Stone) + w.CountItem(ItemId::Geode);
    CHECK(ore1 > ore0);
    w.hp = 1.f;
    w.mineMobs[0].dead = false;
    w.mineMobs[0].hp = 80.f;
    w.Act(w.Query(w.mineMobs[0].pos), nullptr);
    CHECK(w.scene == Scene::Home);
    CHECK(w.hp > 0.f);

    w.ExitInterior();
    w.EnterScene(Scene::Coop);
    // Care requires the acting player to be near an animal that is indoors.
    w.coopAnimals[0].outside = false;
    w.player = w.coopAnimals[0].pos;
    w.coopAnimals[0].produceReady = true;
    CHECK(w.Query(w.player).kind == InteractKind::Animal);
    w.Act(w.Query(w.player), nullptr);
    CHECK(w.CountItem(ItemId::Egg) >= 1);
    w.AdvanceTo(6 * 60.f, 1);
    CHECK(w.coopAnimals[0].produceReady);

    w.scene = Scene::Overworld;
    w.player = FishSpotPlace().pos;
    w.stamina = kStaminaMax;
    for (int i = 0; i < 8; ++i) w.Act(w.Query(FishSpotPlace().pos), nullptr);
    CHECK(w.skillXp[(int)SkillId::Fishing] > 0);

    w.EnterScene(Scene::Hall);
    w.inv[0] = {ItemId::Clam, 2, w.AbsDay()};
    w.hotbarSel = 0;
    std::string bun;
    CHECK(w.TryDonateBundle(&bun));
    CHECK(w.bundles[0].have[0] == 1);

    std::string sm;
    w.AddItem(ItemId::CopperOre, 9, w.AbsDay());
    CHECK(w.TrySmelt(&sm));
    CHECK(w.CountItem(ItemId::CopperBar) >= 1);
    w.AddItem(ItemId::CopperBar, 10, w.AbsDay());
    w.money = 200;
    CHECK(w.TryUpgradeTool(ToolId::Hoe, &sm));
    CHECK(w.toolTier[(int)ToolId::Hoe] == 1);

    w.money = 400;
    w.AddItem(ItemId::Wood, 40, w.AbsDay());
    w.EnterScene(Scene::Carpenter);
    CHECK(!w.Act(w.Query(InteriorDesk().pos), nullptr).empty());
    CHECK(HasFlag(w.flags, Flag::HasGreenhouse));
    w.money = 2500;
    w.AddItem(ItemId::Wood, 80, w.AbsDay());
    w.AddItem(ItemId::Stone, 30, w.AbsDay());
    w.EnterScene(Scene::Carpenter);
    CHECK(!w.Act(w.Query(InteriorDesk().pos), nullptr).empty());
    CHECK(HasFlag(w.flags, Flag::HasHorse));
    CHECK(!w.Act(w.Query(InteriorDesk().pos), nullptr).empty());
    CHECK(HasFlag(w.flags, Flag::HasHutch));
    CHECK(!w.Act(w.Query(InteriorDesk().pos), nullptr).empty());
    CHECK(w.houseLevel == 1);
    CHECK(!w.Act(w.Query(InteriorDesk().pos), nullptr).empty());
    CHECK(w.houseLevel == 2);
    CHECK(!w.Act(w.Query(InteriorDesk().pos), nullptr).empty());
    CHECK(w.houseLevel == 3);
    CHECK(HasFlag(w.flags, Flag::House3));

    w.EnterScene(Scene::Hutch);
    w.inv[0] = {ItemId::Urchin, 1, w.AbsDay()};
    w.hotbarSel = 0;
    CHECK(!w.Act(w.Query(InteriorHutchPen().pos), nullptr).empty());
    w.AdvanceTo(6 * 60.f, 1);
    CHECK(w.hutchReady);
    CHECK(!w.Act(w.Query(InteriorHutchPen().pos), nullptr).empty());
    CHECK(w.CountItem(ItemId::TideFoam) >= 1);

    w.EnterScene(Scene::Cellar);
    w.inv[0] = {ItemId::RiceWine, 1, w.AbsDay()};
    w.hotbarSel = 0;
    CHECK(!w.Act(w.Query(InteriorCask(1).pos), nullptr).empty());
    for (int i = 0; i < 3; ++i) w.AdvanceTo(6 * 60.f, 1);
    CHECK(!w.Act(w.Query(InteriorCask(1).pos), nullptr).empty());
    CHECK(w.CountItem(ItemId::AgedWine) >= 1);

    w.EnterScene(Scene::Greenhouse);
    CHECK(w.Query(GhCellPos(1, 1)).kind == InteractKind::Farm);

    CHECK(IsFestivalDay(13) && IsFestivalDay(24));
    CHECK(IsFestivalDay(39) && IsFestivalDay(56));
    CHECK(IsFestivalDay(71) && IsFestivalDay(72));
    CHECK(IsFestivalDay(92) && IsFestivalDay(109));
    int festN = 0;
    for (int d = 1; d <= kDaysPerYear; ++d)
      if (IsFestivalDay(d)) festN++;
    CHECK(festN == 12);

    SetFlag(w.flags, Flag::Married);
    w.marriedDays = 0;
    for (int i = 0; i < kMarryDaysToChild; ++i) w.AdvanceTo(6 * 60.f, 1);
    CHECK(HasFlag(w.flags, Flag::HasChild));

    w.ExitInterior();
    w.scene = Scene::Overworld;
    w.coopOn = true;
    w.coopPos = FarmCellPos(2, 2);
    CHECK(w.Query(w.coopPos).kind == InteractKind::Farm);
    CHECK(!w.Act(w.Query(w.coopPos), nullptr).empty());
  }

  {
    World w;
    w.Init(1);
    w.player = FarmCellPos(0, 0);
    w.stamina = kStaminaMax;
    CHECK(w.Act(w.Query(w.player), nullptr).find("锄") != std::string::npos);
    w.AddItem(ItemId::Fertilizer, 1, w.AbsDay());
    w.hotbarSel = 0;
    for (int i = 0; i < kInvSlots; ++i)
      if (w.inv[i].id == ItemId::Fertilizer && w.inv[i].count > 0) w.hotbarSel = i;
    CHECK(w.Act(w.Query(FarmCellPos(0, 0)), nullptr).find("肥泥") != std::string::npos);
    CHECK(w.farm[0].fertilized);
    w.AddItem(ItemId::SprinklerKit, 1, w.AbsDay());
    for (int i = 0; i < kInvSlots; ++i)
      if (w.inv[i].id == ItemId::SprinklerKit && w.inv[i].count > 0) w.hotbarSel = i;
    CHECK(w.Act(w.Query(FarmCellPos(0, 0)), nullptr).find("潮灌") != std::string::npos);
    CHECK(w.farm[0].sprinkler);
    w.AddItem(ItemId::ScarecrowKit, 1, w.AbsDay());
    for (int i = 0; i < kInvSlots; ++i)
      if (w.inv[i].id == ItemId::ScarecrowKit && w.inv[i].count > 0) w.hotbarSel = i;
    CHECK(w.Act(w.Query(FarmCellPos(1, 1)), nullptr).find("草人") != std::string::npos);
    CHECK(HasFlag(w.flags, Flag::HasScarecrow));

    const int chests0 = (int)w.chests.size();
    w.AddItem(ItemId::ChestKit, 1, w.AbsDay());
    for (int i = 0; i < kInvSlots; ++i)
      if (w.inv[i].id == ItemId::ChestKit && w.inv[i].count > 0) w.hotbarSel = i;
    w.scene = Scene::Overworld;
    CHECK(w.Query(w.player).kind == InteractKind::Chest);
    CHECK(w.Act(w.Query(w.player), nullptr).find("箱子") != std::string::npos);
    CHECK((int)w.chests.size() == chests0 + 1);

    w.money = 8000;
    w.AddItem(ItemId::CopperBar, 5, w.AbsDay());
    w.AddItem(ItemId::IronBar, 5, w.AbsDay());
    w.AddItem(ItemId::GoldBar, 5, w.AbsDay());
    w.AddItem(ItemId::CrystalBar, 5, w.AbsDay());
    std::string up;
    CHECK(w.TryUpgradeTool(ToolId::Hoe, &up));
    CHECK(w.TryUpgradeTool(ToolId::Hoe, &up));
    CHECK(w.TryUpgradeTool(ToolId::Hoe, &up));
    CHECK(w.TryUpgradeTool(ToolId::Hoe, &up));
    CHECK(w.toolTier[(int)ToolId::Hoe] == 4);

    w.AddItem(ItemId::Geode, 1, w.AbsDay());
    std::string sm;
    CHECK(w.TrySmelt(&sm));
    CHECK(sm.find("潮石") != std::string::npos);

    int pickleIdx = -1, nR = 0;
    const Recipe* rs = Recipes(&nR);
    for (int i = 0; i < nR; ++i)
      if (rs[i].result == ItemId::Pickle) pickleIdx = i;
    CHECK(pickleIdx >= 0);
    w.AddItem(ItemId::Fruit, 2, w.AbsDay());
    CHECK(w.TryCook(pickleIdx, &up));
    CHECK(w.CountItem(ItemId::Pickle) >= 1);

    w.AddItem(ItemId::Starfish, 1, w.AbsDay());
    CHECK(w.TryDonateMuseum(&up));
    CHECK(w.museumN >= 1);
  }

  {
    // High-tide shore jog must not flood the dike, sit spot, or Chen's house.
    for (uint64_t s : {1ull, 3ull, 5ull, 14ull, 20ull, 42ull, 80ull, 2026ull}) {
      World w;
      w.Init(s);
      w.clock = Clock{1, 1, 6 * 60.f};
      w.forecast.weather = Weather::Clear;
      w.tide = ComputeTide(w.clock, Weather::Clear);
      CHECK(w.CanWalk({160.f, 236.f}));
      CHECK(w.CanWalk(DikeSit().pos));
      CHECK(w.CanWalk(HomeRect().pos));
      CHECK(w.CanWalk(ShopRect().pos));
      CHECK(w.CanWalk({88.f, 200.f}));
      CHECK(w.CanWalk(BoatDock().pos));
    }
  }

  if (gFails) {
    std::printf("%d checks failed\n", gFails);
    return 1;
  }
  std::printf("test_sim: all checks passed\n");
  std::printf("day1 06:00 height=%.2f phase=%s nextLow=%.0fmin walkable-slots=%d/%d\n", t0.height,
              TidePhaseName(t0.phase), t0.minutesToNextLow, walk, kMinutesPerDay / 10);
  return 0;
}
