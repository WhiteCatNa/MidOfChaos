// Headless full-auto: the same brain as key O, without a window.
// Expects loops: talk, forage/collect, farm, fish, mine/combat, trade/earn.

#include "Auto.hpp"
#include "Catalog.hpp"

#include <cstdio>
#include <cmath>
#include <cstring>
#include <string>

using namespace tide;

static int gFails = 0;

#define CHECK(cond)                                                               \
  do {                                                                            \
    if (!(cond)) {                                                                \
      std::printf("FAIL  %s:%d  %s\n", __FILE__, __LINE__, #cond);                \
      ++gFails;                                                                   \
    }                                                                             \
  } while (0)

int main() {
  {
    World w;
    w.Init(1);
    AutoMem mem;
    AutoGoal g = AutoDecide(w, mem);
    CHECK(g.op != AutoOp::Idle);
    CHECK(g.why != nullptr && g.why[0] != 0);
    std::printf("first why: %s  scene=%d  minute=%.0f  low=%d\n", g.why,
                (int)w.scene, double(w.clock.minute), (int)w.tide.flatsWalkable);
  }

  {
    World w;
    w.Init(20260829ull);
    AutoMem mem;
    AutoRunStats st{};
    std::string log;
    AutoRun(w, mem, 1600, 5, &st, &log);
    std::printf(
        "auto 5d steps=%d acts=%d sleeps=%d talks=%d farms=%d fishes=%d mines=%d sells=%d "
        "days=%d forage %d->%d money %d->%d last=%s\n",
        st.steps, st.acts, st.sleeps, st.talks, st.farms, st.fishes, st.mines, st.sells, st.days,
        st.forage0, w.forageCount, st.money0, w.money, st.lastWhy ? st.lastWhy : "");
    CHECK(st.days >= 4);
    CHECK(st.sleeps >= 1);
    CHECK(st.acts >= 8);
    CHECK(st.talks >= 1);
    CHECK(st.farms >= 1);
    CHECK(st.fishes >= 1);
    CHECK(st.mines >= 1);
    const bool progressed = w.forageCount > st.forage0 || w.money > st.money0 || st.sells >= 1 ||
                            st.talks >= 1;
    CHECK(progressed);
    CHECK(w.stamina > 0.f);
  }

  {
    World w;
    w.Init(3);
    w.stamina = 8.f;
    AutoMem mem;
    AutoGoal g = AutoDecide(w, mem);
    CHECK(g.op == AutoOp::GoAct);
    CHECK(g.why && (std::strcmp(g.why, "回家") == 0 || std::strcmp(g.why, "睡觉") == 0));
  }

  {
    World w;
    w.Init(77);
    w.tide.height = 0.2f;
    w.tide.flatsWalkable = true;
    w.clock.minute = 14 * 60.f;
    AutoMem mem;
    mem.talkN = 8;
    const int i0 = 0;
    w.rocks[i0].flipped = false;
    w.rocks[i0].replaced = true;
    w.rocks[i0].looted = false;
    w.stamina = 80.f;
    AutoGoal g1 = AutoRockGoal(w, mem);
    CHECK(g1.why && std::strcmp(g1.why, "翻石") == 0);
    w.player = w.rocks[i0].pos;
    Interactable it = w.Query(w.player);
    (void)w.Act(it, nullptr);
    CHECK(w.rocks[i0].flipped);
    CHECK(w.rocks[i0].looted);
    AutoGoal g2 = AutoRockGoal(w, mem);
    CHECK(g2.why && std::strcmp(g2.why, "放石") == 0);
    w.player = w.rocks[i0].pos;
    it = w.Query(w.player);
    (void)w.Act(it, nullptr);
    CHECK(!w.rocks[i0].flipped);
    CHECK(w.rocks[i0].replaced);
    CHECK(w.rocks[i0].looted);
    AutoGoal g3 = AutoRockGoal(w, mem);
    if (g3.op != AutoOp::Idle && g3.why && std::strcmp(g3.why, "翻石") == 0)
      CHECK(std::fabs(g3.pos.x - w.rocks[i0].pos.x) > 0.5f);
  }

  // Both controllers use the same action completion path: daily caps, naps,
  // proposals, and partial shipping may not live only in the headless runner.
  {
    World w;
    w.Init(20261028);
    AutoMem mem;
    AutoResetDay(w, mem);
    AutoAfterAct(w, mem, {}, "", "传奇鱼");
    AutoAfterAct(w, mem, {}, "", "开潮石");
    CHECK(mem.legendN == 1 && mem.smithN == 1);
    w.clock.day = 24;
    w.clock.minute = 12 * 60;
    w.scene = Scene::Home;
    mem.sleepFest = true;
    const int day = w.AbsDay();
    AutoAfterAct(w, mem, {}, "sleep", "睡觉");
    CHECK(w.AbsDay() == day);
    CHECK(w.clock.minute >= 16 * 60 && w.clock.minute < 17 * 60);
    CHECK(!mem.sleepFest);
  }
  {
    World w;
    w.Init(8);
    w.inv = {};
    w.inv[0] = {ItemId::GoldenClockKit, 1, w.AbsDay()};
    w.inv[1] = {ItemId::Stone, 10, w.AbsDay()};
    w.hotbarSel = 0;
    AutoMem mem;
    AutoAct(w, mem, {InteractKind::ShippingBin}, "出货");
    CHECK(w.CountItem(ItemId::GoldenClockKit) == 1);
    for (const auto& slot : w.bin) CHECK(slot.id != ItemId::GoldenClockKit);
    // Keep outstanding recipe/bundle materials even when shipping a stack.
    w.inv = {};
    w.inv[0] = {ItemId::Clam, 20, w.AbsDay()};
    const int keep = AutoQuestNeed(w, ItemId::Clam);
    CHECK(keep >= 6 && keep < 20);
    AutoAct(w, mem, {InteractKind::ShippingBin}, "出货");
    CHECK(w.CountItem(ItemId::Clam) == keep);
  }
  {
    World w;
    w.Init(11);
    w.hasBoat = true;
    w.inBoat = true;
    w.player = BoatDock().pos;
    w.tide.flatsWalkable = true;
    for (auto& p : w.plots) {
      if (p.kind == PlotKind::CrabCage || p.kind == PlotKind::Longline) {
        p.occupied = true;
        p.growth = 1.f;
      }
    }
    AutoMem mem;
    const auto goal = AutoDecide(w, mem);
    CHECK(goal.why && std::strcmp(goal.why, "赶海") == 0);
    CHECK(goal.pos.y < 100.f);
  }
  // A fresh save must reach completion through actions, without injected items,
  // achievements, event flags or skill XP. This seed's last rare event is day1720.
  {
    World w;
    w.Init(20261027);
    AutoMem mem;
    for (int season = 0; season < 80; ++season) {
      AutoRunStats stats;
      AutoRun(w, mem, 400 * 28, 28, &stats, nullptr);
      CHECK(stats.days >= 28);
    }
    std::printf("auto20 day=%d perfection=%.2f achievements=%d legend=%u\n",
                w.AbsDay(), w.Perfection(), w.AchievementCount(), w.legendCaught);
    CHECK(w.Perfection() >= 100.f);
    CHECK(w.AchievementCount() == kAchievementN - 1);
    CHECK(w.BundlesDone() == kBundleCount);
    CHECK(w.legendCaught == (1u << kLegendFishN) - 1u);
    CHECK(w.MuseumArtifactCount() == kArtifactN);
    CHECK(w.MuseumMineralCount() == kMineralN);
  }

  if (gFails) {
    std::printf("%d checks failed\n", gFails);
    return 1;
  }
  std::printf("test_auto ok\n");
  return 0;
}
