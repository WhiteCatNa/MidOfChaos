// Round 2 adversarial C++ tests: rollover, knockout/rescue, sleep, and shot-pose invariants.

#include "Sim.hpp"
#include "Types.hpp"
#include "World.hpp"

#include <cmath>
#include <cstdio>
#include <limits>
#include <string>

using namespace tide;

namespace {

int gChecks = 0;
int gFails = 0;

#define CHECK(cond)                                                            \
  do {                                                                         \
    ++gChecks;                                                                 \
    if (!(cond)) {                                                             \
      std::printf("ROUND2_ADV_FAIL %s:%d  %s\n", __FILE__, __LINE__, #cond);   \
      ++gFails;                                                                \
    }                                                                          \
  } while (0)

void TestAdvanceDayRolloverAndDayGuard() {
  World w;
  w.Init(20261212);

  // Non-positive day guard on AdvanceDay (invoked via AdvanceTo).
  w.clock.day = -10;
  w.AdvanceTo(6.f * 60.f, 1);
  CHECK(w.clock.day >= 1);

  // Winter -> Spring rollover clears both winterVisitorMask and winterUniqueVisitors.
  w.clock.day = 4 * kDaysPerSeason;  // Last day of Winter (day 112).
  w.winterVisitorMask = 0x3F;
  w.winterUniqueVisitors = 6;
  w.AdvanceTo(6.f * 60.f, 1);
  CHECK(GetSeason(w.clock.day) == Season::Spring);
  CHECK(w.winterVisitorMask == 0);
  CHECK(w.winterUniqueVisitors == 0);
}

void TestKnockoutRescueSleepInvariants() {
  const float qnan = std::numeric_limits<float>::quiet_NaN();
  const float pinf = std::numeric_limits<float>::infinity();

  World w;
  w.Init(20261212);

  // KnockOut: INT_MAX saturation, finite HP/stamina clamp, +40m tide/lastPhase resync.
  w.scene = Scene::Mine;
  w.clock.minute = 10.f * 60.f;
  w.knockoutCount = std::numeric_limits<int>::max();
  w.hp = qnan;
  w.stamina = pinf;
  w.hpMax = qnan;
  w.KnockOut();
  CHECK(w.knockoutCount == std::numeric_limits<int>::max());
  CHECK(std::isfinite(w.hp) && w.hp >= 1.f);
  CHECK(std::isfinite(w.stamina) && w.stamina >= 0.f && w.stamina <= kStaminaMax);
  CHECK(w.lastPhase == w.tide.phase);

  // MineIncomingDamage must never be negative.
  w.hpMax = kHpMax;
  w.hp = kHpMax;
  CHECK(w.MineIncomingDamage() >= 0.f);

  // TrySleep (same-day nap and overnight) clamps NaN/Inf HP/stamina and clears mineAttackCooldown.
  w.scene = Scene::Home;
  w.player = InteriorBed().pos;
  w.clock.minute = 12.f * 60.f;
  w.hp = qnan;
  w.stamina = -pinf;
  w.mineAttackCooldown = 3.5f;
  std::string msg;
  CHECK(w.TrySleep(1, &msg));
  CHECK(std::isfinite(w.hp) && w.hp >= 1.f && w.hp <= w.hpMax);
  CHECK(std::isfinite(w.stamina) && w.stamina >= 0.f && w.stamina <= kStaminaMax);
  CHECK(w.mineAttackCooldown == 0.f);

  // Midnight rescue while paused in fishing session must NOT corrupt paused session or overflow rescueCount.
  w.scene = Scene::Overworld;
  w.clock.minute = 23.f * 60.f + 59.f;
  w.rescueCount = std::numeric_limits<int>::max();
  w.hp = qnan;
  w.stamina = qnan;
  w.mineAttackCooldown = 2.0f;
  w.fishingSession.phase = FishingPhase::Paused;
  w.Tick(1.0f, true, 60.f);
  CHECK(w.scene == Scene::Overworld);  // Paused fishing protected from midnight rescue.

  // Without active/paused fishing, unsafe midnight rescue clamps HP/stamina and clears cooldown.
  w.fishingSession.phase = FishingPhase::Idle;
  w.scene = Scene::Mine;
  w.clock.minute = 23.f * 60.f + 59.f;
  w.hp = qnan;
  w.stamina = qnan;
  w.mineAttackCooldown = 2.0f;
  w.Tick(1.0f, true, 60.f);
  CHECK(std::isfinite(w.hp) && w.hp >= 1.f);
  CHECK(std::isfinite(w.stamina) && w.stamina >= 0.f && w.stamina <= kStaminaMax);
  CHECK(w.mineAttackCooldown == 0.f);
  CHECK(w.rescueCount == std::numeric_limits<int>::max());

  // PoseForShot with NaN/Inf minute guards clock and syncs lastPhase.
  w.PoseForShot(qnan, Weather::Rain, {160.f, 160.f});
  CHECK(std::isfinite(w.clock.minute));
  CHECK(w.lastPhase == w.tide.phase);
  w.PoseForShot(pinf, Weather::Typhoon, {160.f, 160.f});
  CHECK(std::isfinite(w.clock.minute));
  CHECK(w.lastPhase == w.tide.phase);
}

}  // namespace

int main() {
  TestAdvanceDayRolloverAndDayGuard();
  TestKnockoutRescueSleepInvariants();
  if (gFails != 0) {
    std::printf("test_round2_adversarial: %d/%d FAILED\n", gFails, gChecks);
    return 1;
  }
  std::printf("test_round2_adversarial: all %d checks passed\n", gChecks);
  return 0;
}
