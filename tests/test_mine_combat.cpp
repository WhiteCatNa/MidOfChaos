// Behavioral contracts for live cave encounters. Fixtures configure isolated
// encounters; actions and damage still run through the production World API.
#include "Auto.hpp"
#include "Content.hpp"
#include "World.hpp"
#include "test_paths.hpp"

#include <cmath>
#include <cstdio>
#include <limits>
#include <string>

using namespace tide;

namespace {
int failures = 0;
int checks = 0;
#define CHECK(value) do { ++checks; if (!(value)) { \
  std::printf("MINE_COMBAT_FAIL %s:%d %s\n", __FILE__, __LINE__, #value); \
  ++failures; } } while (false)

bool Near(float a, float b) { return std::fabs(a - b) < 0.0001f; }
bool SamePosition(Vec2 a, Vec2 b) { return Near(a.x, b.x) && Near(a.y, b.y); }
struct TemporarySave {
  std::string path = tide_test::SavePath("combat_flight_decision");
  ~TemporarySave() { std::remove(path.c_str()); }
};

World Arena(uint64_t seed = 14001, MobKind kind = MobKind::SlimeGreen,
            Scene scene = Scene::Mine) {
  World w;
  w.Init(seed);
  w.scene = scene;
  w.mineKind = scene == Scene::Skull ? MineKind::Skull :
               scene == Scene::Volcano ? MineKind::Volcano : MineKind::Town;
  w.mineFloor = scene == Scene::Volcano ? 3 : 24;
  w.clock.minute = 600.f;
  w.player = {80.f, 64.f};
  w.money = 200;
  w.hp = w.hpMax = 100.f;
  w.inv = {};
  w.weaponEq = w.shoes = ItemId::None;
  w.rings = {};
  w.skillXp = {};
  w.skillProf = w.skillProf5 = w.skillProf10 = {};
  w.foodBuff = BuffId::None;
  w.mineRocks.clear();
  w.mineMobs.clear();
  MineMob m;
  m.kind = kind;
  m.pos = m.home = {75.f, 64.f};
  m.hp = m.maxHp = 100.f;
  m.cooldown = 0.f;
  w.mineMobs.push_back(m);
  w.toasts.clear();
  return w;
}

void Advance(World& w, float seconds) {
  for (int i = 0; i < int(std::ceil(seconds / 0.025f)); ++i)
    w.Tick(0.025f, true, 1.f);
}

Interactable Target(const World& w, int index = 0) {
  if (index < 0 || index >= int(w.mineMobs.size())) {
    CHECK(index >= 0 && index < int(w.mineMobs.size()));
    return {};
  }
  return {InteractKind::MineMob, w.mineMobs[index].pos, 12.f, "打", "怪物", index};
}

bool WaitForWindup(World& w) {
  for (int i = 0; i < 240 && w.scene != Scene::Home; ++i) {
    w.Tick(0.025f, true, 1.f);
    if (w.mineMobs[0].windup > 0.f) return true;
  }
  return false;
}

bool SameInventory(const World& a, const World& b) {
  for (size_t i = 0; i < a.inv.size(); ++i) {
    const auto& x = a.inv[i]; const auto& y = b.inv[i];
    if (x.id != y.id || x.count != y.count || x.day != y.day || x.quality != y.quality)
      return false;
  }
  return true;
}

void MovementAndAttacks() {
  // Every authored species and each existing cave scene uses the same live AI.
  for (Scene scene : {Scene::Mine, Scene::Skull, Scene::Volcano}) {
    for (int k = 0; k <= int(MobKind::Dragon); ++k) {
      const auto kind = static_cast<MobKind>(k);
      World patrol = Arena(14001, kind, scene);
      patrol.player = {20.f, 86.f};
      patrol.mineMobs[0].pos = patrol.mineMobs[0].home = {120.f, 32.f};
      const Vec2 home = patrol.mineMobs[0].pos;
      Advance(patrol, 2.f);
      CHECK(!SamePosition(patrol.mineMobs[0].pos, home));
      CHECK(Dist(patrol.mineMobs[0].pos, home) < 10.f);
      CHECK(Near(patrol.hp, 100.f));
      CHECK(patrol.CanWalk(patrol.mineMobs[0].pos));

      World chase = Arena(14002, kind, scene);
      chase.mineMobs[0].pos = chase.mineMobs[0].home = {55.f, 64.f};
      const float distance = Dist(chase.player, chase.mineMobs[0].pos);
      Advance(chase, 0.5f);
      CHECK(Dist(chase.player, chase.mineMobs[0].pos) < distance - 2.f);
      CHECK(Near(chase.hp, 100.f));

      World strike = Arena(14003, kind, scene);
      CHECK(WaitForWindup(strike));
      CHECK(Near(strike.hp, 100.f)); // no damage before telegraphed attack
      CHECK(SamePosition(strike.mineMobs[0].attackTarget, strike.player));
      const float windup = strike.mineMobs[0].windup;
      CHECK(windup >= 0.4f && windup <= 1.f);
      Advance(strike, windup + 0.1f);
      CHECK(strike.hp < 100.f && strike.hp > 0.f);
      const float afterHit = strike.hp;
      Advance(strike, 0.4f);
      CHECK(Near(strike.hp, afterHit)); // contact does not damage every tick

      World dodge = Arena(14004, kind, scene);
      CHECK(WaitForWindup(dodge));
      dodge.player = {96.f, 64.f};
      Advance(dodge, 0.9f);
      CHECK(Near(dodge.hp, 100.f));
      CHECK(dodge.scene == scene);

      World dead = Arena(14005, kind, scene);
      dead.mineMobs[0].dead = true;
      dead.mineMobs[0].windup = 0.01f;
      const Vec2 before = dead.mineMobs[0].pos;
      Advance(dead, 3.f);
      CHECK(Near(dead.hp, 100.f) && SamePosition(dead.mineMobs[0].pos, before));
    }
  }
}

void PauseProtectionAndRescue() {
  World paused = Arena();
  CHECK(WaitForWindup(paused));
  paused.mineAttackCooldown = 0.4f;
  const World before = paused;
  paused.Tick(10.f, false, 1.f);
  CHECK(Near(paused.clock.minute, before.clock.minute));
  CHECK(Near(paused.hp, before.hp));
  CHECK(SamePosition(paused.mineMobs[0].pos, before.mineMobs[0].pos));
  CHECK(Near(paused.mineMobs[0].windup, before.mineMobs[0].windup));
  CHECK(Near(paused.mineAttackCooldown, before.mineAttackCooldown));
  for (float dt : {-1.f, 0.f, std::numeric_limits<float>::infinity(),
                   std::numeric_limits<float>::quiet_NaN()}) paused.Tick(dt, true, 1.f);
  CHECK(Near(paused.hp, before.hp) && Near(paused.clock.minute, before.clock.minute));

  for (Scene scene : {Scene::Overworld, Scene::Home, Scene::Shop, Scene::Saloon}) {
    World outside = Arena();
    outside.scene = scene;
    outside.mineMobs[0].windup = 0.01f;
    outside.mineMobs[0].attackTarget = outside.player;
    const Vec2 position = outside.mineMobs[0].pos;
    Advance(outside, 2.f);
    CHECK(Near(outside.hp, 100.f));
    CHECK(SamePosition(outside.mineMobs[0].pos, position));
  }

  World plain = Arena();
  World protectedPlayer = plain;
  protectedPlayer.shoes = ItemId::ShoeMine;
  protectedPlayer.rings[0] = ItemId::RingDef;
  protectedPlayer.foodBuff = BuffId::Defense;
  CHECK(WaitForWindup(plain) && WaitForWindup(protectedPlayer));
  Advance(plain, 0.9f); Advance(protectedPlayer, 0.9f);
  const float unarmored = 100.f - plain.hp;
  const float armored = 100.f - protectedPlayer.hp;
  CHECK(unarmored > 0.f && armored > 0.f && armored < unarmored * 0.6f);

  World rescue = Arena();
  rescue.hp = 1.f;
  CHECK(WaitForWindup(rescue));
  Advance(rescue, 1.f);
  CHECK(rescue.scene == Scene::Home);
  CHECK(Near(rescue.hp, rescue.hpMax * 0.5f));
  CHECK(rescue.money == 180);
  CHECK(SamePosition(rescue.player, InteriorSpawn(Scene::Home)));
  Advance(rescue, 3.f);
  CHECK(rescue.money == 180 && Near(rescue.hp, rescue.hpMax * 0.5f));
}

uint64_t FlightAndRewards() {
  constexpr int trials = 20000;
  int fleeing = 0;
  uint64_t escapedSeed = 0;
  const World base = Arena();
  for (int i = 1; i <= trials; ++i) {
    World w = base;
    w.seed = uint64_t(i);
    w.mineMobs[0].hp = 40.f; // a surviving blow enters the wounded threshold
    w.Act(Target(w), nullptr);
    CHECK(w.mineMobs[0].fleeChecked);
    CHECK(w.mineMobs[0].hp > 0.f && w.mineMobs[0].hp <= 30.f);
    if (w.mineMobs[0].fleeing) { ++fleeing; if (!escapedSeed) escapedSeed = w.seed; }
  }
  // Broad deterministic statistical guard: rare but reachable, never common.
  CHECK(fleeing >= 50 && fleeing <= 160);
  CHECK(escapedSeed != 0);
  std::printf("MINE_ESCAPE_TRIALS eligible=%d fleeing=%d rate=%.4f%% seed=%llu\n",
              trials, fleeing, 100.0 * fleeing / trials,
              static_cast<unsigned long long>(escapedSeed));
  if (!escapedSeed) return 0;

  World escaped = Arena(escapedSeed);
  escaped.mineMobs[0].hp = 40.f;
  escaped.Act(Target(escaped), nullptr);
  CHECK(escaped.mineMobs[0].fleeing && !escaped.mineMobs[0].dead);
  const World beforeRun = escaped;
  const Vec2 start = escaped.mineMobs[0].pos;
  Advance(escaped, 0.5f);
  CHECK(Dist(escaped.mineMobs[0].pos, start) > 1.f);
  CHECK(Near(escaped.hp, beforeRun.hp));
  Advance(escaped, 2.2f);
  CHECK(escaped.mineMobs[0].fled && !escaped.mineMobs[0].dead);
  CHECK(SameInventory(escaped, beforeRun));
  CHECK(escaped.skillXp == beforeRun.skillXp);
  CHECK(escaped.Query(escaped.mineMobs[0].pos).kind != InteractKind::MineMob);
  AutoMem memory;
  const AutoGoal next = AutoDecide(escaped, memory);
  CHECK(next.op != AutoOp::Idle && next.why && std::string(next.why) != "打怪");
  const World afterRun = escaped;
  for (int i = 0; i < 3; ++i) escaped.Act(Target(escaped), nullptr);
  CHECK(SameInventory(escaped, afterRun) && escaped.skillXp == afterRun.skillXp);
  CHECK(Near(escaped.hp, afterRun.hp));

  World pursuit = beforeRun;
  pursuit.mineMobs[0].hp = 25.f;
  const float playerHp = pursuit.hp;
  pursuit.Act(Target(pursuit), nullptr);
  CHECK(pursuit.mineMobs[0].hp > 0.f && pursuit.mineMobs[0].fleeing);
  CHECK(Near(pursuit.hp, playerHp)); // retreating monsters cannot counterattack
  pursuit.mineMobs[0].hp = 1.f;
  const int slimeBefore = pursuit.CountItem(ItemId::Slime);
  const int xpBefore = pursuit.skillXp[int(SkillId::Combat)];
  pursuit.Act(Target(pursuit), nullptr);
  CHECK(pursuit.mineMobs[0].dead && !pursuit.mineMobs[0].fled);
  CHECK(!pursuit.mineMobs[0].fleeing);
  CHECK(pursuit.CountItem(ItemId::Slime) == slimeBefore + 1);
  CHECK(pursuit.skillXp[int(SkillId::Combat)] > xpBefore);
  const World paid = pursuit;
  pursuit.Act(Target(pursuit), nullptr);
  Advance(pursuit, 3.f);
  CHECK(SameInventory(pursuit, paid) && pursuit.skillXp == paid.skillXp);

  // A decision already made must not reroll on a later surviving blow.
  World checked = Arena(escapedSeed);
  checked.mineMobs[0].fleeChecked = true;
  checked.mineMobs[0].hp = 40.f;
  checked.Act(Target(checked), nullptr);
  CHECK(checked.mineMobs[0].fleeChecked && !checked.mineMobs[0].fleeing);
  for (float hp : {42.f, 42.125f, 12.f}) {
    World boundary = Arena(escapedSeed);
    boundary.mineMobs[0].hp = hp;
    boundary.Act(Target(boundary), nullptr);
    CHECK(boundary.mineMobs[0].fleeChecked == (hp == 42.f));
    CHECK(boundary.mineMobs[0].dead == (hp == 12.f));
    if (hp == 12.f) CHECK(!boundary.mineMobs[0].fleeing);
  }
  return escapedSeed;
}

void StoryAndReload(uint64_t escapedSeed) {
  World first = Arena();
  CHECK(first.mineStorySeen == 0);
  CHECK(WaitForWindup(first));
  CHECK((first.mineStorySeen & 1u) != 0);
  first.mineMobs[0].hp = 1.f;
  first.Act(Target(first), nullptr);
  CHECK((first.mineStorySeen & 2u) != 0);
  for (int floor : {20, 40, 80}) {
    World depth = Arena(); depth.mineFloor = floor;
    CHECK(WaitForWindup(depth));
    CHECK((depth.mineStorySeen & (1u << (floor == 20 ? 2 : floor == 40 ? 3 : 4))) != 0);
    World preceding = Arena(); preceding.mineFloor = floor - 1;
    CHECK(WaitForWindup(preceding));
    CHECK((preceding.mineStorySeen & (1u << (floor == 20 ? 2 : floor == 40 ? 3 : 4))) == 0);
  }
  World wounded = Arena(); wounded.hp = 20.f;
  CHECK(WaitForWindup(wounded)); Advance(wounded, 0.9f);
  CHECK((wounded.mineStorySeen & (1u << 5)) != 0);
  World copper = Arena(); copper.storyStage = 2;
  copper.mineRocks = {MineRock{{40.f, 40.f}, false, ItemId::CopperOre}};
  copper.Act({InteractKind::MineRock, {40.f, 40.f}, 10.f, "敲", "矿石", 0}, nullptr);
  CHECK(copper.CountItem(ItemId::CopperOre) == 1);
  CHECK((copper.mineStorySeen & (1u << 7)) != 0);
  copper.toasts.clear();
  copper.MineStory(7); copper.MineStory(-1); copper.MineStory(kMineStoryCount);
  CHECK(copper.toasts.empty()); // completed story and invalid chapters are silent

  if (!escapedSeed) return;
  World candidate = Arena(escapedSeed);
  candidate.mineMobs[0].hp = 40.f;
  TemporarySave temporary;
  const std::string& path = temporary.path;
  const bool saved = candidate.Save(path);
  CHECK(saved);
  if (!saved) return;
  World reloaded;
  const bool loaded = reloaded.Load(path);
  CHECK(loaded);
  if (!loaded) return;
  CHECK(reloaded.mineMobs.size() == 1);
  if (reloaded.mineMobs.size() != 1) return;
  candidate.Act(Target(candidate), nullptr); reloaded.Act(Target(reloaded), nullptr);
  CHECK(candidate.mineMobs[0].fleeing && reloaded.mineMobs[0].fleeing);
  CHECK(candidate.mineStorySeen == reloaded.mineStorySeen);
  CHECK((candidate.mineStorySeen & (1u << 6)) != 0);
  const bool roundTrip = candidate.Save(path) && reloaded.Load(path);
  CHECK(roundTrip);
  if (!roundTrip) return;
  CHECK(reloaded.mineMobs.size() == 1);
  if (reloaded.mineMobs.size() != 1) return;
  CHECK(reloaded.mineMobs[0].fleeChecked && reloaded.mineMobs[0].fleeing);
  CHECK(Near(candidate.mineAttackCooldown, reloaded.mineAttackCooldown));
  candidate.toasts.clear(); reloaded.toasts.clear();
  Advance(candidate, 2.7f); Advance(reloaded, 2.7f);
  CHECK(reloaded.mineMobs[0].fled && candidate.mineMobs[0].fled);
  CHECK(SamePosition(candidate.mineMobs[0].pos, reloaded.mineMobs[0].pos));
  CHECK(SameInventory(candidate, reloaded) && candidate.skillXp == reloaded.skillXp);
  reloaded.MineStory(6);
  CHECK(reloaded.toasts.empty());
}

void HammerRewards() {
  World hammer = Arena(14200);
  hammer.weaponEq = ItemId::Hammer;
  hammer.mineMobs[0].hp = 1.f;
  MineMob secondary = hammer.mineMobs[0];
  secondary.pos = secondary.home = {77.f, 64.f};
  secondary.hp = 3.f;
  secondary.fleeChecked = secondary.fleeing = true;
  secondary.fleeTime = 0.5f;
  hammer.mineMobs.push_back(secondary);
  MineMob gone = secondary;
  gone.pos = {78.f, 64.f}; gone.fled = true; gone.fleeing = false;
  hammer.mineMobs.push_back(gone);
  hammer.Act(Target(hammer), nullptr);
  CHECK(hammer.mineMobs[0].dead && hammer.mineMobs[1].dead);
  CHECK(!hammer.mineMobs[1].fleeing && Near(hammer.mineMobs[1].windup, 0.f));
  CHECK(!hammer.mineMobs[2].dead && Near(hammer.mineMobs[2].hp, gone.hp));
  CHECK(hammer.CountItem(ItemId::Slime) == 2);
  CHECK(hammer.skillXp[int(SkillId::Combat)] == 32); // one hit, two defeats
  const World paid = hammer;
  hammer.Act(Target(hammer), nullptr);
  hammer.Act(Target(hammer, 1), nullptr);
  hammer.Act(Target(hammer, 2), nullptr);
  CHECK(SameInventory(hammer, paid) && hammer.skillXp == paid.skillXp);

  World splash = Arena(14201);
  splash.weaponEq = ItemId::Hammer;
  secondary.dead = secondary.fleeing = secondary.fled = false;
  secondary.hp = 1.f;
  splash.mineMobs.push_back(secondary);
  splash.Act(Target(splash), nullptr);
  CHECK(!splash.mineMobs[0].dead && splash.mineMobs[1].dead);
  CHECK(splash.CountItem(ItemId::Slime) == 1);
  CHECK(splash.skillXp[int(SkillId::Combat)] == 20);
  CHECK((splash.mineStorySeen & 2u) != 0); // victory also follows a splash defeat

  World radius = Arena(14202);
  radius.weaponEq = ItemId::Hammer;
  secondary = radius.mineMobs[0];
  secondary.pos = secondary.home = {89.f, 64.f}; // exactly 14 from primary
  radius.mineMobs.push_back(secondary);
  MineMob distant = secondary;
  distant.pos = distant.home = {89.125f, 64.f};
  radius.mineMobs.push_back(distant);
  radius.Act(Target(radius), nullptr);
  CHECK(radius.mineMobs[1].hp < secondary.hp);
  CHECK(Near(radius.mineMobs[2].hp, distant.hp));
}
} // namespace

int main() {
  MovementAndAttacks();
  PauseProtectionAndRescue();
  const uint64_t escapedSeed = FlightAndRewards();
  StoryAndReload(escapedSeed);
  HammerRewards();
  std::printf("MINE_COMBAT checks=%d failures=%d\n", checks, failures);
  return failures ? 1 : 0;
}
