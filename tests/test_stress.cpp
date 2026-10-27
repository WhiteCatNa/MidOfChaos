// Multi-day / save-load stress for one world seed. Usage: test_stress [seed]
#include "World.hpp"
#include "test_paths.hpp"

#include <cmath>
#include <cstdio>
#include <cstdlib>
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

int main(int argc, char** argv) {
  uint64_t seed = 2;
  if (argc > 1) seed = std::strtoull(argv[1], nullptr, 10);
  if (seed == 0) seed = 2;
  std::printf("=== stress seed=%llu ===\n", (unsigned long long)seed);

  World w;
  w.Init(seed);
  CHECK(w.seed == seed || seed == 0);
  CHECK(w.CanWalk(DikeSit().pos));
  CHECK(w.CanWalk({160.f, 236.f}));

  // Hot-path burst: Tick many frames at 60 Hz with time flowing.
  // Bounded (300 frames ~5s real ~20 game minutes) – exercises Tick,
  // tide recomputation, NPC update, toast culling, day rollover without
  // making the test slow.
  {
    const float dt = 1.f / 60.f;
    constexpr int kFrames = 300;
    for (int f = 0; f < kFrames; ++f) {
      w.Tick(dt, true, 1.f);
      CHECK(w.tide.height > 0.f && w.tide.height < 1.f);
      CHECK(w.clock.minute >= 0.f && w.clock.minute < float(kMinutesPerDay));
      CHECK(w.stamina >= 0.f && w.stamina <= kStaminaMax + 0.01f);
      CHECK(w.ecology >= 0.f && w.ecology <= 1.01f);
      CHECK(w.money >= 0);
      CHECK(w.WaterlineY() > kDeepTop - 20.f && w.WaterlineY() < kDikeTop + 40.f);
    }
  }

  // Fixed-point Query / CanWalk probes (catch hot-path regressions).
  {
    auto qDike = w.Query(DikeSit().pos);
    CHECK(qDike.kind != InteractKind::None);
    CHECK(w.CanWalk(DikeSit().pos));
    CHECK(w.CanWalk(HomeRect().pos));
    CHECK(w.CanWalk(ShopRect().pos));
    auto qFarm = w.Query(FarmCellPos(0, 0));
    CHECK(qFarm.kind == InteractKind::Farm);
    // Generic overworld probe – should not crash, kind may vary by tide.
    auto qCenter = w.Query({160.f, 236.f});
    (void)qCenter;
    CHECK(w.WaterlineY() > kDeepTop && w.WaterlineY() < kDikeTop + 30.f);
  }

  const std::string path = tide_test::SavePath((std::string("stress_") + std::to_string(seed)).c_str());
  for (int d = 0; d < 30; ++d) {
    w.AdvanceTo(8 * 60.f, 1);
    CHECK(w.clock.day >= 1);
    CHECK(w.stamina > kStaminaMax - 1.f);
    CHECK(w.ecology >= 0.f && w.ecology <= 1.01f);
    CHECK(w.money >= 0);
    CHECK(w.CanWalk(DikeSit().pos));
    CHECK(w.CanWalk(HomeRect().pos));
    CHECK(w.CanWalk(ShopRect().pos));
  }

  w.tide.flatsWalkable = true;
  w.tide.height = 0.2f;
  CHECK(w.CanWalk({200.f, 130.f}) || w.forecast.weather == Weather::Typhoon);

  const int money = w.money;
  const int day = w.clock.day;
  CHECK(w.Save(path));
  World w2;
  CHECK(w2.Load(path));
  CHECK(w2.seed == w.seed);
  CHECK(w2.money == money);
  CHECK(w2.clock.day == day);
  CHECK(w2.CanWalk(DikeSit().pos));

  if (gFails) {
    std::printf("test_stress seed=%llu  %d checks failed\n", (unsigned long long)seed, gFails);
    return 1;
  }
  std::printf("test_stress seed=%llu  ok (300 ticks + 30 days + save/load)\n", (unsigned long long)seed);
  return 0;
}
