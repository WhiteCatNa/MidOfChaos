// Multi-day / save-load stress for one world seed. Usage: test_stress [seed]
#include "Path.hpp"
#include "World.hpp"
#include "test_paths.hpp"

#include <array>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <limits>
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

  // Deterministic FindPath + World::Query + ComputeTide high-frequency invariant stress
  // (no wall-clock threshold so slow/shared CI hosts never flake).
  {
    const std::array<Vec2, 6> landmarks = {
        HomeRect(w2.layoutId).pos,
        ShopRect(w2.layoutId).pos,
        DikeSit(w2.layoutId).pos,
        QuestBoardPlace(w2.layoutId).pos,
        ShippingBinPlace(w2.layoutId).pos,
        RestaurantRect(w2.layoutId).pos,
    };
    for (int round = 0; round < 4; ++round) {
      for (size_t i = 0; i < landmarks.size(); ++i) {
        for (size_t j = 0; j < landmarks.size(); ++j) {
          if (i == j) continue;
          const auto route = FindPath(w2, landmarks[i], landmarks[j]);
          CHECK(!route.empty());
          if (!route.empty()) {
            CHECK(Dist(route.back(), landmarks[j]) <= 16.f);
            for (const Vec2& wp : route) {
              CHECK(std::isfinite(wp.x) && std::isfinite(wp.y));
              CHECK(w2.CanWalk(wp));
            }
          }
          if (round == 0) {
            const auto again = FindPath(w2, landmarks[i], landmarks[j]);
            CHECK(again.size() == route.size());
          }
        }
      }
    }
    const float nanVal = std::numeric_limits<float>::quiet_NaN();
    CHECK(FindPath(w2, {nanVal, 240.f}, landmarks[0]).empty());
    CHECK(FindPath(w2, landmarks[0], {200.f, nanVal}).empty());

    // Dense 16x16 World::Query sweep across overworld coordinates (256 probes x 4 passes).
    for (int pass = 0; pass < 4; ++pass) {
      for (int gy = 0; gy < 16; ++gy) {
        for (int gx = 0; gx < 16; ++gx) {
          const Vec2 probe{24.f + float(gx) * 39.f, 60.f + float(gy) * 18.5f};
          const Interactable q = w2.Query(probe);
          if (q.kind != InteractKind::None) {
            CHECK(std::isfinite(q.pos.x) && std::isfinite(q.pos.y));
            CHECK(q.radius >= 0.f);
            CHECK(q.verb != nullptr && q.title != nullptr);
          }
          if (pass == 0) {
            const Interactable q2 = w2.Query(probe);
            CHECK(q2.kind == q.kind);
          }
        }
      }
    }

    // Full-year ComputeTide sweep across all 5 weather states + year-boundary ForecastLows.
    const std::array<Weather, 5> weathers = {
        Weather::Clear, Weather::Cloudy, Weather::Rain, Weather::Storm, Weather::Typhoon,
    };
    const std::array<float, 6> minutes = {0.f, 240.f, 360.f, 720.f, 1080.f, 1380.f};
    for (int d = 1; d <= kDaysPerYear; ++d) {
      for (float m : minutes) {
        for (Weather weather : weathers) {
          const TideInfo t = ComputeTide(Clock{1, d, m}, weather);
          CHECK(std::isfinite(t.height) && t.height > 0.f && t.height < 1.f);
          CHECK(std::isfinite(t.minutesToNextLow) && t.minutesToNextLow >= 0.f &&
                t.minutesToNextLow <= 18.f * 60.f);
          CHECK(std::isfinite(t.minutesToNextHigh) && t.minutesToNextHigh >= 0.f &&
                t.minutesToNextHigh <= 18.f * 60.f);
          CHECK(t.typhoonSurge == (weather == Weather::Typhoon));
          if (t.typhoonSurge) CHECK(!t.flatsWalkable && !t.deepExposed);
          if (t.deepExposed) CHECK(t.flatsWalkable);
        }
      }
    }
    for (int d : {111, 112}) {
      const auto lows = ForecastLows(Clock{1, d, 6.f * 60.f}, 3);
      CHECK(lows.size() == 3);
      for (size_t idx = 0; idx < lows.size(); ++idx) {
        const auto& mark = lows[idx];
        CHECK(mark.year >= 1 && mark.year <= 2);
        CHECK(mark.day >= 1 && mark.day <= kDaysPerYear);
        CHECK(mark.minuteOfDay >= 0 && mark.minuteOfDay < kMinutesPerDay);
        const float h = TideLowHeight(mark);
        CHECK(std::isfinite(h) && h > 0.f && h < 1.f);
      }
      CHECK(lows.back().year == 2);
    }
  }

  if (gFails) {
    std::printf("test_stress seed=%llu  %d checks failed\n", (unsigned long long)seed, gFails);
    return 1;
  }
  std::printf("test_stress seed=%llu  ok (300 ticks + 30 days + save/load + hot-path invariants)\n", (unsigned long long)seed);
  return 0;
}
