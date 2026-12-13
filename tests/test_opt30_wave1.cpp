// Wave 1 targeted C++ regression tests covering Geometry, Sim, Catalog/Play,
// and World gameplay/state-machine fixes.

#include "Catalog.hpp"
#include "Content.hpp"
#include "Geometry.hpp"
#include "Sim.hpp"
#include "Types.hpp"
#include "World.hpp"

#include <cmath>
#include <cstdio>
#include <string>

using namespace tide;

namespace {

int gChecks = 0;
int gFails = 0;

#define CHECK(cond)                                                             \
  do {                                                                          \
    ++gChecks;                                                                  \
    if (!(cond)) {                                                              \
      std::printf("OPT30_W1_FAIL %s:%d  %s\n", __FILE__, __LINE__, #cond);      \
      ++gFails;                                                                 \
    }                                                                           \
  } while (0)

void TestGeometryLegacyDiverAndTyphoon() {
  // 1. Legacy point near old dock on land must not map into deep ocean.
  const Vec2 mapped = GeometryMapLegacyPoint(LayoutId::Coastal, Vec2{100.f, 200.f});
  const auto& g = Geometry(LayoutId::Coastal);
  CHECK(mapped.y >= g.dikeTop);
  CHECK(GeometryWalkable(LayoutId::Coastal, Scene::Overworld, mapped, Weather::Clear, false,
                         150.f, 2026));

  // Diver during Winter Night Market (Winter Day 15 = year-day 99, 19:00) must stand on walkable land.
  Clock c;
  c.year = 1;
  c.day = 3 * 28 + 15;
  c.minute = 19.f * 60.f;
  DayForecast f;
  f.weather = Weather::Clear;
  const Vec2 diverPos = NpcPlaceAt(NpcId::Diver, c, f, false, 0, LayoutId::Coastal);
  CHECK(diverPos.y >= g.dikeTop);
  CHECK(GeometryWalkable(LayoutId::Coastal, Scene::Overworld, diverPos, Weather::Clear, false,
                         150.f, 2026));

  // 2. RaisedWalkSurface::closesInTyphoon on river_approach over river.
  const Vec2 approach{230.f, 200.f};
  CHECK(GeometryWalkable(LayoutId::Coastal, Scene::Overworld, approach, Weather::Clear, false,
                         150.f, 2026));
  CHECK(!GeometryWalkable(LayoutId::Coastal, Scene::Overworld, approach, Weather::Typhoon, false,
                          150.f, 2026));
  // Dry land south of dikeTop remains walkable in Typhoon.
  CHECK(GeometryWalkable(LayoutId::Coastal, Scene::Overworld, Vec2{104.f, 194.f},
                         Weather::Typhoon, false, 150.f, 2026));
}

void TestShopKeepsItems() {
  const ItemId protectedItems[] = {
      ItemId::SprinklerKit,  ItemId::SprinklerFine,  ItemId::SprinklerBest,
      ItemId::ScarecrowKit,  ItemId::ChestKit,       ItemId::HiveKit,
      ItemId::TapperKit,     ItemId::KegKit,         ItemId::JarKit,
      ItemId::MushroomBoxKit, ItemId::IncubatorKit,  ItemId::AutoFeedKit,
      ItemId::AutoCollectKit, ItemId::RecycleKit,    ItemId::Fertilizer,
      ItemId::FertilizerFine, ItemId::FertilizerBest, ItemId::SpeedGro,
      ItemId::Sandworm,      ItemId::Sword,          ItemId::Dagger,
      ItemId::Hammer,        ItemId::Sling,          ItemId::ShoeLeather,
      ItemId::ShoeMine,      ItemId::RingAtk,        ItemId::RingMagnet,
  };
  for (ItemId id : protectedItems) {
    CHECK(ShopKeepsItem(id));
  }

  World w;
  w.Init(20261213);
  w.inv.fill(InvSlot{});
  w.inv[0] = InvSlot{ItemId::SprinklerBest, 1, w.AbsDay(), 0};
  w.inv[1] = InvSlot{ItemId::KegKit, 1, w.AbsDay(), 0};
  w.inv[2] = InvSlot{ItemId::SpeedGro, 3, w.AbsDay(), 0};
  w.inv[3] = InvSlot{ItemId::Sandworm, 4, w.AbsDay(), 0};
  w.inv[4] = InvSlot{ItemId::ShoeMine, 1, w.AbsDay(), 0};
  w.inv[5] = InvSlot{ItemId::Clam, 2, w.AbsDay(), 0};
  const int moneyBefore = w.money;
  std::string msg;
  const int earned = w.SellAtShop(&msg);
  CHECK(earned > 0);
  CHECK(w.money == moneyBefore + earned);
  CHECK(w.CountItem(ItemId::Clam) == 0);
  CHECK(w.CountItem(ItemId::SprinklerBest) == 1);
  CHECK(w.CountItem(ItemId::KegKit) == 1);
  CHECK(w.CountItem(ItemId::SpeedGro) == 3);
  CHECK(w.CountItem(ItemId::Sandworm) == 4);
  CHECK(w.CountItem(ItemId::ShoeMine) == 1);
}

void TestArtisanAndFishAvailability() {
  CHECK(ProcessJar(ItemId::Roe) == ItemId::Caviar);
  CHECK(ProcessKeg(ItemId::AncientFruit) == ItemId::AgedWine);
  CHECK(ProcessKeg(ItemId::CropAncient) == ItemId::AgedWine);
  CHECK(ProcessKeg(ItemId::StarFruit) == ItemId::AgedWine);
  CHECK(ProcessKeg(ItemId::CropStar) == ItemId::AgedWine);
  CHECK(GetItem(ItemId::Mayo).sellPrice == 40);

  // Every (spot, season) pair must have non-legend daytime fish in Clear, Cloudy, and Rain.
  const FishSpotKind spots[] = {
      FishSpotKind::Ocean, FishSpotKind::River, FishSpotKind::Lake,
      FishSpotKind::Mine,  FishSpotKind::Sewer, FishSpotKind::Desert,
  };
  const Season seasons[] = {Season::Spring, Season::Summer, Season::Autumn, Season::Winter};
  const Weather weathers[] = {Weather::Clear, Weather::Cloudy, Weather::Rain};

  // Winter Desert, Winter River, and Summer Desert must have noon Clear/Cloudy/Rain fish.
  const std::pair<FishSpotKind, Season> fixedDeadZones[] = {
      {FishSpotKind::Desert, Season::Winter},
      {FishSpotKind::River, Season::Winter},
      {FishSpotKind::Desert, Season::Summer},
  };
  for (const auto& [spot, season] : fixedDeadZones) {
    for (Weather weather : weathers) {
      bool found = false;
      for (int i = 0; i < FishCount(); ++i) {
        const FishDef& f = FishOf(i);
        if (f.legendary) continue;
        if (FishAvailable(f, season, 12.f * 60.f, weather, spot)) {
          found = true;
          break;
        }
      }
      CHECK(found);
    }
  }

  // Every (spot, season) pair must have non-legend daytime fish (06:00..19:00) in Clear, Cloudy, Rain.
  for (FishSpotKind spot : spots) {
    for (Season season : seasons) {
      for (Weather weather : weathers) {
        bool found = false;
        for (int hour = 6; hour <= 19 && !found; ++hour) {
          for (int i = 0; i < FishCount(); ++i) {
            const FishDef& f = FishOf(i);
            if (f.legendary) continue;
            if (FishAvailable(f, season, float(hour) * 60.f, weather, spot)) {
              found = true;
              break;
            }
          }
        }
        CHECK(found);
      }
    }
  }
}

void TestBoatDeepPlotQueryNotShadowed() {
  World w;
  w.Init(20261213);
  w.scene = Scene::Overworld;
  w.hasBoat = true;
  w.inBoat = true;
  w.flags |= static_cast<uint64_t>(Flag::BoatReady);

  const Plot* deepPlot = nullptr;
  for (const auto& p : w.plots) {
    if (p.kind == PlotKind::CrabCage || p.kind == PlotKind::Longline) {
      deepPlot = &p;
      break;
    }
  }
  CHECK(deepPlot != nullptr);
  if (deepPlot) {
    // Slightly offset from exact center so d2 > 0; must still hit the deep plot, not Boat.
    w.player = Vec2{deepPlot->pos.x + 3.f, deepPlot->pos.y + 2.f};
    const Interactable nearPlot = w.Query(w.player);
    CHECK(nearPlot.kind == InteractKind::Plot);
  }

  // Far from any plot/drift, inBoat Query still returns Boat for disembark.
  w.player = Vec2{300.f, 40.f};
  const Interactable openSea = w.Query(w.player);
  CHECK(openSea.kind == InteractKind::Boat);
}

void TestForaging10B2Quality() {
  auto forageRockQuality = [](bool hasBotanist) -> int {
    World w;
    w.Init(20261213);
    w.scene = Scene::Overworld;
    w.inv.fill(InvSlot{});
    w.stamina = 100.f;
    w.tide.height = 0.0f;
    w.tide.flatsWalkable = true;
    if (hasBotanist) {
      w.skillXp[static_cast<int>(SkillId::Foraging)] = 15000;
      w.skillProf5[static_cast<int>(SkillId::Foraging)] = 2;
      w.skillProf10[static_cast<int>(SkillId::Foraging)] = 2;
    }
    w.rocks.clear();
    Rock r;
    r.pos = Vec2{160.f, 150.f};
    r.flipped = false;
    r.replaced = true;
    r.looted = false;
    r.hide = ItemId::Crab;
    w.rocks.push_back(r);
    w.player = r.pos;

    Interactable it;
    it.kind = InteractKind::Rock;
    it.index = 0;
    it.pos = r.pos;
    std::string spk;
    w.Act(it, &spk);
    for (const auto& s : w.inv) {
      if (s.id == ItemId::Crab && s.count > 0) return static_cast<int>(s.quality);
    }
    return -1;
  };

  CHECK(forageRockQuality(false) == 0);
  CHECK(forageRockQuality(true) == 3);
}

void TestTakeSelectedItemPreservesSlotZero() {
  World w;
  w.Init(20261213);
  w.inv.fill(InvSlot{});
  w.inv[0] = InvSlot{ItemId::Fruit, 2, w.AbsDay(), 3};  // Iridium in slot 0
  w.inv[3] = InvSlot{ItemId::Fruit, 2, w.AbsDay(), 0};  // Normal in slot 3
  w.hotbarSel = 3;
  w.stamina = 40.f;

  std::string msg;
  CHECK(w.TryEatSelected(&msg));
  CHECK(w.inv[0].id == ItemId::Fruit);
  CHECK(w.inv[0].count == 2);
  CHECK(w.inv[0].quality == 3);
  CHECK(w.inv[3].id == ItemId::Fruit);
  CHECK(w.inv[3].count == 1);
  CHECK(w.inv[3].quality == 0);
}

void TestChestKitInHomeDoesNotSpawnPhantomChest() {
  World w;
  w.Init(20261213);
  w.scene = Scene::Home;
  const Vec2 homeChestPos = InteriorChest().pos;
  w.player = homeChestPos;
  w.inv.fill(InvSlot{});
  w.inv[0] = InvSlot{ItemId::ChestKit, 1, w.AbsDay(), 0};
  w.hotbarSel = 0;
  const size_t chestsBefore = w.chests.size();
  CHECK(chestsBefore >= 1);

  const Interactable it = w.Query(w.player);
  CHECK(it.kind == InteractKind::Chest);
  CHECK(it.index == 0);

  std::string spk;
  w.Act(it, &spk);
  CHECK(w.chests.size() == chestsBefore);
  CHECK(w.inv[0].id == ItemId::None);
  bool storedKit = false;
  if (!w.chests.empty()) {
    for (const auto& s : w.chests[0].slots) {
      if (s.id == ItemId::ChestKit && s.count == 1) {
        storedKit = true;
        break;
      }
    }
  }
  CHECK(storedKit);
}

void TestHookQualityOverridesHookBarbedPenalty() {
  World base;
  base.Init(20261213);
  base.inv.fill(InvSlot{});
  const float baseLoss = base.FishingProgressLossRate();

  World barbedOnly;
  barbedOnly.Init(20261213);
  barbedOnly.inv.fill(InvSlot{});
  barbedOnly.inv[0] = InvSlot{ItemId::HookBarbed, 1, barbedOnly.AbsDay(), 0};
  const float barbedLoss = barbedOnly.FishingProgressLossRate();
  CHECK(barbedLoss > baseLoss + 0.01f);

  World qualityOnly;
  qualityOnly.Init(20261213);
  qualityOnly.inv.fill(InvSlot{});
  qualityOnly.inv[0] = InvSlot{ItemId::HookQuality, 1, qualityOnly.AbsDay(), 0};
  const float qualityLoss = qualityOnly.FishingProgressLossRate();

  World bothHooks;
  bothHooks.Init(20261213);
  bothHooks.inv.fill(InvSlot{});
  bothHooks.inv[0] = InvSlot{ItemId::HookQuality, 1, bothHooks.AbsDay(), 0};
  bothHooks.inv[1] = InvSlot{ItemId::HookBarbed, 1, bothHooks.AbsDay(), 0};
  const float bothLoss = bothHooks.FishingProgressLossRate();
  CHECK(std::fabs(bothLoss - qualityLoss) < 1e-5f);
  CHECK(std::fabs(bothLoss - baseLoss) < 1e-5f);
}

void TestSeaweedRopePerPlotStormRng() {
  bool sawPartial = false;
  for (uint32_t seed = 100; seed < 260 && !sawPartial; ++seed) {
    int stormDay = -1;
    for (int d = 1; d < kDaysPerYear; ++d) {
      const DayForecast nf = ForecastForDay(seed, 1, d + 1);
      if (nf.weather == Weather::Storm || nf.weather == Weather::Typhoon) {
        stormDay = d;
        break;
      }
    }
    if (stormDay < 0) continue;
    World w;
    w.Init(seed);
    w.clock.day = stormDay;
    int ropeCount = 0;
    for (auto& p : w.plots) {
      if (p.kind == PlotKind::SeaweedRope) {
        p.occupied = true;
        p.ruined = false;
        p.growth = 0.5f;
        p.crop = ItemId::Seaweed;
        p.plantDay = w.AbsDay();
        ++ropeCount;
      }
    }
    CHECK(ropeCount >= 2);
    w.AdvanceTo(6.f * 60.f, 1);
    int ruined = 0;
    for (const auto& p : w.plots) {
      if (p.kind == PlotKind::SeaweedRope && p.ruined) ++ruined;
    }
    if (ruined > 0 && ruined < ropeCount) sawPartial = true;
  }
  CHECK(sawPartial);
}

void TestStrangePlantGrownPromptAndAct() {
  World w;
  w.Init(20261213);
  w.scene = Scene::Overworld;
  w.strangePlantGrown = true;
  w.flags |= static_cast<uint64_t>(Flag::PlantedStrangeSeed);
  const Vec2 spPos = StrangePlantSpot(w.layoutId).pos;
  w.player = spPos;

  const Interactable it = w.Query(w.player);
  CHECK(it.kind == InteractKind::StrangePlant);
  CHECK(it.verb != nullptr && std::string(it.verb) == "看看");

  std::string spk;
  const std::string reply = w.Act(it, &spk);
  CHECK(reply.find("畦是空的") == std::string::npos);
  CHECK(reply.find("长得很稳") != std::string::npos);
}

}  // namespace

int main() {
  TestGeometryLegacyDiverAndTyphoon();
  TestShopKeepsItems();
  TestArtisanAndFishAvailability();
  TestBoatDeepPlotQueryNotShadowed();
  TestForaging10B2Quality();
  TestTakeSelectedItemPreservesSlotZero();
  TestChestKitInHomeDoesNotSpawnPhantomChest();
  TestHookQualityOverridesHookBarbedPenalty();
  TestSeaweedRopePerPlotStormRng();
  TestStrangePlantGrownPromptAndAct();

  std::printf("test_opt30_wave1: %d checks, %d failed\n", gChecks, gFails);
  return gFails == 0 ? 0 : 1;
}
