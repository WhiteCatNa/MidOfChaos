#include "World.hpp"
#include <cmath>
#include <iostream>
using namespace tide;

int checks = 0, failures = 0;
void check(bool ok, const char* what) {
  ++checks;
  if (!ok) { ++failures; std::cerr << "JOINT_NATIVE_FAIL " << what << "\n"; }
}
bool same_inventory(const World& a, const World& b) {
  for (size_t i = 0; i < a.inv.size(); ++i) {
    const auto& x = a.inv[i]; const auto& y = b.inv[i];
    if (x.id != y.id || x.count != y.count || x.day != y.day || x.quality != y.quality) return false;
  }
  return true;
}
World ocean(int seed) {
  World w; w.Init(seed); w.scene = Scene::Overworld; w.player = FishSpotPlace().pos;
  w.clock.minute = 600; w.forecast.weather = Weather::Clear; return w;
}
int catch_with_hook(int seed, ItemId hook) {
  World w = ocean(seed);
  if (hook != ItemId::None) w.AddItem(hook, 1, w.AbsDay());
  if (!w.TryBeginFishing(0).ok) return -1;
  const auto id = w.fishingSession.id;
  for (int i = 0; i < 4000 && w.fishGameProg < .55f; ++i) {
    const float gap = w.fishPos - w.fishGameBar;
    if (!w.StepFishing(id, std::fabs(gap) < .02f ? 0 : gap > 0 ? 1 : -1, 1.f / 60.f).ok) return -1;
  }
  const auto result = w.ConfirmFishing(id);
  if (!result.ok || result.code != FishingCode::Caught) return -1;
  return int(w.lastFishQuality);
}
int main() {
  // Explicit phase-only fixtures prove that legacy fishGameId cannot be the sole gate.
  for (auto phase : {FishingPhase::Active, FishingPhase::Paused}) {
    World w; w.Init(1); w.AdvanceTo(600, 4); w.player = TravelCartPlace().pos;
    w.fishGameId = -1; w.fishingSession.phase = phase;
    const World before = w;
    check(w.BuyFishingSupply(0, kFishingSupplyRevision) == FishingSupplyCode::Busy, "phase-only hook purchase blocked");
    check(w.money == before.money && same_inventory(w, before) && w.clock.minute == before.clock.minute &&
          w.fishingSession.phase == phase, "hook rejection preserves state");
    std::string craft_message;
    check(!w.TryCraftIndex(0, &craft_message) && craft_message == "先完成或取消这一杆。" &&
          same_inventory(w, before) && w.clock.minute == before.clock.minute && w.fishingSession.phase == phase,
          "Core crafting blocked before mutation");
    const auto cart = TravelCartPlace();
    const auto message = w.Act({InteractKind::TravelCart, cart.pos, cart.radius, "", "", 0}, nullptr);
    check(message == "先完成或取消这一杆。" && w.money == before.money && same_inventory(w, before) &&
          w.clock.minute == before.clock.minute && w.fishingSession.phase == phase,
          "Core seed transaction blocked before mutation");
  }
  // Controlled same-seed worlds provide a counterfactual for each existing passive effect.
  for (auto hook : {ItemId::HookBarbed, ItemId::HookQuality}) {
    bool found = false;
    for (int seed = 1; seed <= 512 && !found; ++seed) {
      World base = ocean(seed); World hooked = base;
      hooked.AddItem(hook, 1, hooked.AbsDay());
      if (base.RollQuality(false, false, 0) == hooked.RollQuality(false, hook == ItemId::HookQuality,
                                                               hook == ItemId::HookBarbed ? 2 : 0)) continue;
      const int without = catch_with_hook(seed, ItemId::None), with = catch_with_hook(seed, hook);
      if (without < 0 || with < 0) continue;
      check(with > without, "earned catch quality reflects passive hook");
      std::cout << "HOOK_EFFECT id=" << int(hook) << " seed=" << seed << " without=" << without << " with=" << with << "\n";
      found = true;
    }
    check(found, "deterministic counterfactual found");
  }
  std::cout << "JOINT_NATIVE checks=" << checks << " failures=" << failures << "\n";
  return failures ? 1 : 0;
}
