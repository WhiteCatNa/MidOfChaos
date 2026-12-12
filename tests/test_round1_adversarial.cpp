// Round 1 adversarial tests: NaN/Inf/overflow/bounds hardening & core invariants.

#include "Catalog.hpp"
#include "Content.hpp"
#include "Geometry.hpp"
#include "Path.hpp"
#include "Sim.hpp"
#include "Types.hpp"
#include "World.hpp"

#include <cmath>
#include <cstdio>
#include <limits>
#include <string>
#include <vector>

using namespace tide;

namespace {

int gChecks = 0;
int gFails = 0;

#define CHECK(cond)                                                            \
  do {                                                                         \
    ++gChecks;                                                                 \
    if (!(cond)) {                                                             \
      std::printf("ROUND1_ADV_FAIL %s:%d  %s\n", __FILE__, __LINE__, #cond);   \
      ++gFails;                                                                \
    }                                                                          \
  } while (0)

void TestMathAndTideHardening() {
  const float qnan = std::numeric_limits<float>::quiet_NaN();
  const float pinf = std::numeric_limits<float>::infinity();
  const float ninf = -std::numeric_limits<float>::infinity();
  const double dqnan = std::numeric_limits<double>::quiet_NaN();
  const double dpinf = std::numeric_limits<double>::infinity();
  const double dninf = -std::numeric_limits<double>::infinity();

  for (float v : {qnan, pinf, ninf, -100.f, 0.f, 0.5f, 1.f, 100.f}) {
    const float s = Smooth01(v);
    CHECK(std::isfinite(s) && s >= 0.f && s <= 1.f);
  }

  for (Vec2 v : {Vec2{qnan, 1.f}, Vec2{1.f, qnan}, Vec2{pinf, pinf},
                 Vec2{ninf, 0.f}, Vec2{0.f, 0.f}}) {
    const Vec2 n = v.Norm();
    CHECK(std::isfinite(n.x) && std::isfinite(n.y));
    CHECK(n.x == 0.f && n.y == 0.f);
  }

  CHECK(SafeMinuteInt(qnan) == 0);
  CHECK(SafeMinuteInt(pinf) == 0);
  CHECK(SafeMinuteInt(ninf) == 0);
  CHECK(SafeMinuteInt(725.9f) == 725);

  for (int d : {-1000, -112, -1, 0, 1, 28, 29, 112, 113}) {
    const int sd = SeasonDayOf(d);
    CHECK(sd >= 1 && sd <= kDaysPerSeason);
    (void)IsFestivalDay(d);
    (void)IsNightMarketDay(d);
    (void)IsTravelCartDay(d);
  }

  CHECK(std::isfinite(ValueNoise(qnan, 1.f, 42)));
  CHECK(std::isfinite(ValueNoise(1.f, pinf, 42)));
  CHECK(std::isfinite(ValueNoise(ninf, qnan, 42)));
  CHECK(std::isfinite(ShoreJog(qnan, 42)));
  CHECK(std::isfinite(ShoreJog(pinf, 42)));
  CHECK(std::isfinite(ShoreJog(ninf, 42)));

  for (double t : {dqnan, dpinf, dninf}) {
    const float raw = RawTideHeight(t);
    CHECK(std::isfinite(raw) && raw >= 0.f && raw <= 1.f);
    const auto hi = NextExtremum(t, true, 120);
    const auto lo = NextExtremum(t, false, -50);
    CHECK(std::isfinite(hi.first));
    CHECK(std::isfinite(lo.first));
  }

  Clock badClock{};
  badClock.day = 1;
  badClock.minute = qnan;
  const TideInfo tiNan = ComputeTide(badClock, Weather::Clear);
  CHECK(std::isfinite(tiNan.height) && std::isfinite(tiNan.minutesToNextLow));
  badClock.minute = pinf;
  const TideInfo tiInf = ComputeTide(badClock, Weather::Typhoon);
  CHECK(std::isfinite(tiInf.height) && std::isfinite(tiInf.minutesToNextHigh));

  const std::vector<Vec2> poly = {{0.f, 0.f}, {10.f, 0.f}, {10.f, 10.f}, {0.f, 10.f}};
  CHECK(!GeometryContains(poly, {qnan, 5.f}));
  CHECK(!GeometryContains(poly, {5.f, pinf}));
  CHECK(!GeometryContains(poly, {ninf, ninf}));
  CHECK(std::isfinite(GeometryWaterline(LayoutId::Coastal, qnan, 100.f, 7)));
  CHECK(std::isfinite(GeometryWaterline(LayoutId::Coastal, 200.f, pinf, 7)));

  int dx[25]{}, dy[25]{};
  SprinklerOffsets(3, dx, dy, nullptr);  // Must not crash when n == nullptr.
  int n = -1;
  SprinklerOffsets(3, nullptr, nullptr, &n);
  CHECK(n == 0);
}

void TestWorldOverflowBoundsAndParity() {
  const float qnan = std::numeric_limits<float>::quiet_NaN();
  const float pinf = std::numeric_limits<float>::infinity();
  const float ninf = -std::numeric_limits<float>::infinity();

  World w;
  w.Init(20261212);

  // Stamina NaN/Inf/negative spend must keep stamina finite & non-negative.
  const float stam0 = w.stamina;
  std::string blocked;
  CHECK(w.TrySpendStamina(qnan, &blocked));
  CHECK(w.TrySpendStamina(pinf, &blocked));
  CHECK(w.TrySpendStamina(ninf, &blocked));
  CHECK(std::isfinite(w.stamina) && w.stamina == stam0);

  // AdvanceTo with NaN/Inf must leave clock finite.
  w.AdvanceTo(qnan, 0);
  CHECK(std::isfinite(w.clock.minute));
  w.AdvanceTo(pinf, 0);
  CHECK(std::isfinite(w.clock.minute));

  // TickMineCombat with NaN/Inf/negative dt must not corrupt hp.
  w.scene = Scene::Mine;
  w.TickMineCombat(qnan);
  w.TickMineCombat(pinf);
  w.TickMineCombat(-5.f);
  CHECK(std::isfinite(w.hp) && w.hp > 0.f);
  w.scene = Scene::Overworld;

  // Query with non-finite pos must safely return InteractKind::None.
  CHECK(w.Query({qnan, 100.f}).kind == InteractKind::None);
  CHECK(w.Query({100.f, pinf}).kind == InteractKind::None);

  // SellPrice extreme freshnessDays must not overflow or go negative.
  CHECK(SellPrice(ItemId::Clam, std::numeric_limits<int>::max(), 3) >= 0);
  CHECK(SellPrice(ItemId::Clam, std::numeric_limits<int>::min(), 0) >= 0);
  CHECK(SellPrice(ItemId::Cheese, 0, 0) > 0);

  // CountItem saturates at INT_MAX instead of signed integer overflow.
  w.inv.fill(InvSlot{});
  w.inv[0] = InvSlot{ItemId::Clam, std::numeric_limits<int>::max() - 5, 1, 0};
  w.inv[1] = InvSlot{ItemId::Clam, 100, 1, 0};
  CHECK(w.CountItem(ItemId::Clam) == std::numeric_limits<int>::max());

  // Out-of-bounds museumN clamping must never read/write OOB.
  w.museumN = -5;
  CHECK(w.MuseumArtifactCount() == 0);
  w.museumN = kMuseumSlots + 50;
  CHECK(w.MuseumArtifactCount() >= 0 && w.MuseumArtifactCount() <= kMuseumSlots);
  w.inv.fill(InvSlot{});
  w.inv[0] = InvSlot{ItemId::Geode, 1, 1, 0};
  w.money = 1000;
  const GeodeOpenResult gr = w.OpenGeode();
  CHECK(gr.code == GeodeOpenCode::Opened);
  w.museumN = 0;

  // TryResetSkills overflow guard when reset count is extreme.
  w.skillResets = 1000000;
  w.money = 100;
  std::string resetMsg;
  CHECK(!w.TryResetSkills(&resetMsg));

  // ExitInterior fallback leaves player at finite overworld position.
  w.scene = Scene::Home;
  w.player = {qnan, ninf};
  w.ExitInterior();
  CHECK(w.scene == Scene::Overworld);
  CHECK(std::isfinite(w.player.x) && std::isfinite(w.player.y));

  // Edible stamina parity check for Cheese/Jam/Mayo/Honey/Mushroom.
  const std::array<std::pair<ItemId, float>, 5> edibles = {{
      {ItemId::Cheese, 22.f},
      {ItemId::Jam, 22.f},
      {ItemId::Mayo, 18.f},
      {ItemId::Honey, 18.f},
      {ItemId::Mushroom, 12.f},
  }};
  for (const auto& [item, expectedGain] : edibles) {
    w.inv.fill(InvSlot{});
    w.inv[0] = InvSlot{item, 1, w.AbsDay(), 0};
    w.hotbarSel = 0;
    w.stamina = 10.f;
    std::string eatMsg;
    CHECK(w.TryEatSelected(&eatMsg));
    CHECK(std::fabs((w.stamina - 10.f) - expectedGain) < 0.5f);
  }
}

}  // namespace

int main() {
  TestMathAndTideHardening();
  TestWorldOverflowBoundsAndParity();
  if (gFails != 0) {
    std::printf("test_round1_adversarial: %d/%d FAILED\n", gFails, gChecks);
    return 1;
  }
  std::printf("test_round1_adversarial: all %d checks passed\n", gChecks);
  return 0;
}
