// Headless full-auto: the same brain as key O, without a window.
// Expects loops: talk, forage/collect, farm, fish, mine/combat, trade/earn.

#include "Auto.hpp"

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

  if (gFails) {
    std::printf("%d checks failed\n", gFails);
    return 1;
  }
  std::printf("test_auto ok\n");
  return 0;
}
