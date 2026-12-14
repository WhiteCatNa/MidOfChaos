#include "Content.hpp"
#include "Auto.hpp"
#include "Path.hpp"
#include "World.hpp"
#include "test_paths.hpp"
#include <cmath>
#include <cstdio>
#include <string>
#include <vector>
using namespace tide;
namespace {
int checks = 0, failures = 0;
#define CHECK(x) do { ++checks; if (!(x)) { ++failures; std::printf("PASTURE_FAIL line=%d %s\n", __LINE__, #x); } } while (false)
World fixture() {
  World w; w.Init(9234); w.coopAnimals.clear(); w.barnAnimals.clear();
  w.scene = Scene::Overworld; w.forecast.weather = Weather::Clear;
  w.clock.day = 1; w.clock.minute = 360;
  Animal chicken; chicken.pos = {48, 48};
  Animal cow; cow.kind = AnimalKind::Cow; cow.pos = {80, 48};
  Animal egg; egg.pos = {64, 48}; egg.incubating = true; egg.incubateDays = 2;
  w.coopAnimals = {chicken, egg}; w.barnAnimals = {cow};
  return w;
}
void conditions() {
  World w = fixture(); std::string msg;
  CHECK(w.TryLetOutAnimals(&msg));
  CHECK(w.coopAnimals[0].outside && w.barnAnimals[0].outside && !w.coopAnimals[1].outside);
  auto a = w.AnimalPresences();
  CHECK(a.size() == 3 && a[0].scene == Scene::Overworld && a[1].scene == Scene::Coop && a[2].scene == Scene::Overworld);
  CHECK(a[0].ref.area == 0 && a[0].ref.index == 0 && a[2].ref.area == 1 && a[2].ref.index == 0);
  auto query = w.Query(a[0].pos, true);
  CHECK(query.kind == InteractKind::Animal && query.animalArea == 0 && query.index == 0);
  CHECK(!SharedBuildingContains(a[0].pos, 4) && !SharedBuildingContains(a[2].pos, 4));
  w.player = a[0].pos;
  w.inv = {}; w.inv[0] = {ItemId::ChestKit, 1, 0, 0}; w.hotbarSel = 0;
  CHECK(w.Query(w.player, true).kind == InteractKind::Chest);
  w.inv = {};
  CHECK(w.coopAnimals[0].pos.x == 48 && w.coopAnimals[0].pos.y == 48);
  auto again = w.AnimalPresences();
  CHECK(again[0].pos.x == a[0].pos.x && again[0].pos.y == a[0].pos.y);
  for (float minute : {359.f, 1080.f}) { w.clock.minute = minute; CHECK(w.AnimalPresences()[0].scene == Scene::Coop); }
  for (float minute : {360.f, 1079.f}) { w.clock.minute = minute; CHECK(w.AnimalPresences()[0].scene == Scene::Overworld); }
  w.clock.minute = 360;
  for (Weather weather : {Weather::Rain, Weather::Storm, Weather::Typhoon}) {
    w.forecast.weather = weather; CHECK(w.AnimalPresences()[0].scene == Scene::Coop);
  }
  w.forecast.weather = Weather::Clear; w.clock.day = 3 * kDaysPerSeason + 1;
  CHECK(w.AnimalPresences()[0].scene == Scene::Coop);
  w.clock.day = 1;
  CHECK(w.TryBringInAnimals(&msg));
  CHECK(!w.coopAnimals[0].outside && !w.barnAnimals[0].outside);
  CHECK(!w.TryBringInAnimals(&msg));
  w.clock.minute = 359; CHECK(!w.TryLetOutAnimals(&msg));
  CHECK(!w.coopAnimals[0].outside && !w.barnAnimals[0].outside);
  w.AdvanceTo(330.f, 1);
  const bool nextDayGrazes = GetSeason(w.clock.day) != Season::Winter &&
      w.forecast.weather != Weather::Rain && w.forecast.weather != Weather::Storm && w.forecast.weather != Weather::Typhoon;
  CHECK(w.coopAnimals[0].outside == nextDayGrazes && w.barnAnimals[0].outside == nextDayGrazes);
  CHECK(w.AnimalPresences()[0].scene == Scene::Coop);
}
void actions() {
  World w = fixture(); w.TryLetOutAnimals(nullptr);
  auto all = w.AnimalPresences(); auto p = all[2];
  CHECK(w.ActAnimalAt({1, 0}, {p.pos.x + 100, p.pos.y}, nullptr).empty());
  CHECK(!w.barnAnimals[0].fed);
  w.scene = Scene::Barn;
  CHECK(w.ActAnimalAt({1, 0}, p.pos, nullptr).empty());
  w.scene = Scene::Overworld;
  CHECK(!w.ActAnimalAt({1, 0}, p.pos, nullptr).empty());
  CHECK(w.barnAnimals[0].fed && w.barnAnimals[0].petted && !w.coopAnimals[0].fed);
  CHECK(w.ActAnimalAt({1, 999}, p.pos, nullptr).empty());
  w.clock.minute = 1080;
  CHECK(w.ActAnimalAt({1, 0}, p.pos, nullptr).empty());
  w.scene = Scene::Coop; p = w.AnimalPresences()[1];
  const Animal before = w.coopAnimals[1];
  CHECK(!w.ActAnimalAt({0, 1}, p.pos, nullptr).empty());
  CHECK(w.coopAnimals[1].incubating && w.coopAnimals[1].incubateDays == before.incubateDays && !w.coopAnimals[1].fed);
}
void automatic_overlap() {
  World w = fixture(); w.scene = Scene::Coop; w.clock.minute = 330; w.inv = {};
  Animal cared = w.coopAnimals[0]; cared.fed = true; cared.petted = true;
  w.coopAnimals = {cared, cared}; w.barnAnimals.clear();
  w.coopAnimals[1].fed = false; w.coopAnimals[1].petted = false;
  AutoMem mem; const auto goal = AutoDecide(w, mem); w.player = goal.pos;
  const auto representative = w.Query(w.player);
  CHECK(representative.kind == InteractKind::Animal && representative.index == 0);
  const int firstMood = w.coopAnimals[0].mood;
  CHECK(!AutoAct(w, mem, representative, goal.why).empty());
  CHECK(w.coopAnimals[1].fed && w.coopAnimals[1].petted);
  CHECK(w.coopAnimals[0].mood == firstMood);
  w.coopAnimals[1].fed = false; w.coopAnimals[1].petted = false;
  AutoAct(w, mem, representative, "unrelated");
  CHECK(!w.coopAnimals[1].fed && !w.coopAnimals[1].petted);
  w.player = {128, 80};
  AutoAct(w, mem, representative, "鸡舍");
  CHECK(!w.coopAnimals[1].fed && !w.coopAnimals[1].petted);
}
void grazing_credit() {
  // A child can walk the entire herd home before supper. They should not
  // wake up hungrier than if the player had never opened the gate.
  for (float when : {360.f, 1079.f, 1080.f, 1199.f}) {
    World w = fixture(); CHECK(w.TryLetOutAnimals(nullptr));
    w.clock.minute = when;
    const int before = w.coopAnimals[0].mood;
    CHECK(w.TryBringInAnimals(nullptr));
    CHECK(w.coopAnimals[0].fed && w.barnAnimals[0].fed);
    CHECK(!w.coopAnimals[1].fed && !w.coopAnimals[0].petted);
    CHECK(w.coopAnimals[0].mood == before);
    if (when < 1080.f) {
      CHECK(w.TryLetOutAnimals(nullptr));
      CHECK(w.TryBringInAnimals(nullptr));
      CHECK(w.coopAnimals[0].mood == before);
    }
    const std::string file = tide_test::SavePath("after_grazing");
    CHECK(w.Save(file)); World next; CHECK(next.Load(file)); std::remove(file.c_str());
    next.TickAnimalsDaily(true);
    std::printf("RECALLED minute=%.0f fed=%d mood=%d -> %d product=%d\n", when,
                int(w.coopAnimals[0].fed),before,next.coopAnimals[0].mood,int(next.coopAnimals[0].produceReady));
    CHECK(next.coopAnimals[0].mood == before + 12);
    CHECK(next.coopAnimals[0].CanCollect() && next.barnAnimals[0].CanCollect());
    CHECK(!next.coopAnimals[1].produceReady);
  }
  World w = fixture(); CHECK(w.TryLetOutAnimals(nullptr));
  w.clock.minute = 355; // cancelling tomorrow's outing before sunrise
  CHECK(w.TryBringInAnimals(nullptr));
  CHECK(!w.coopAnimals[0].fed && !w.barnAnimals[0].fed);
  w.clock.minute = 360;
  CHECK(w.TryLetOutAnimals(nullptr));
  w.forecast.weather = Weather::Rain;
  CHECK(w.TryBringInAnimals(nullptr));
  CHECK(!w.coopAnimals[0].fed && !w.barnAnimals[0].fed);
  w.forecast.weather = Weather::Clear;
  CHECK(w.TryLetOutAnimals(nullptr));
  w.clock.minute = 1200;
  const int before = w.coopAnimals[0].mood;
  w.forecast.weather = Weather::Rain;
  w.TickAnimalsDaily(true); // yesterday's clear sky, today's rain
  CHECK(w.coopAnimals[0].mood == before + 20 && w.coopAnimals[0].CanCollect());
  CHECK(!w.coopAnimals[0].outside);
}
void coastal_flock() {
  World w;
  w.Init(20261106);
  w.scene = Scene::Overworld;
  w.forecast.weather = Weather::Clear;
  w.clock.minute = 600;
  CHECK(w.TryLetOutAnimals(nullptr));
  const auto original = w.AnimalPresences();
  CHECK(original.size() == 10);
  if (original.empty() || w.npcs.empty()) return;
  // A passer-by may be within conversation range of the entire pen. The
  // nearer focus wins while the resident can still be spoken to directly.
  const auto people = w.npcs;
  for (auto& npc : w.npcs) npc.pos = {-10.f, -10.f};
  Vec2 at = original.front().pos;
  w.npcs[0].pos = at + Vec2{0.f, 10.f};
  CHECK(w.Query(at).kind == InteractKind::Animal);
  CHECK(w.Query(at + Vec2{0.f, 4.f}).kind == InteractKind::Animal);
  CHECK(w.Query(at + Vec2{0.f, 6.f}).kind == InteractKind::Npc);
  CHECK(w.Query(w.npcs[0].pos).kind == InteractKind::Npc);
  w.npcs = people;
  // An extra hatchling must not send the cattle to different fields.
  for (auto* herd : {&w.coopAnimals, &w.barnAnimals}) {
    while (herd->size() < 8) {
      Animal next = herd->front();
      next.pos = {40 + 12.f * float(herd->size()), 64};
      herd->push_back(next);
    }
  }
  // Check the full coastal houses with the old saved hatch positions.
  // Default slots move only in the projection, not in the save or on a
  // different layout. All sixteen can still be addressed individually.
  World inside = w;
  CHECK(inside.TryBringInAnimals(nullptr));
  const auto indoor = inside.AnimalPresences();
  CHECK(indoor.size() == 16);
  for (const auto& p : indoor) {
    const auto& animal = (p.ref.area == 0 ? inside.coopAnimals : inside.barnAnimals)[size_t(p.ref.index)];
    if (p.ref.index >= 5) {
      CHECK(animal.pos.x == 40.f + 12.f * p.ref.index && animal.pos.y == 64.f);
      CHECK(Dist(animal.pos,p.pos) > 8.f);
    } else {
      CHECK(Dist(animal.pos,p.pos) < .01f);
    }
    inside.scene = p.ref.area == 0 ? Scene::Coop : Scene::Barn;
    const auto target = inside.Query(p.pos, true);
    CHECK(inside.CanWalk(p.pos) && target.kind == InteractKind::Animal);
    CHECK(target.index == p.ref.index && target.animalArea == p.ref.area);
    for (const auto& prior : indoor) {
      if (prior.scene != p.scene || prior.ref.index >= p.ref.index) continue;
      CHECK(Dist(prior.pos,p.pos) >= 20.f);
    }
  }
  inside.layoutId = LayoutId::Legacy;
  for (const auto& p : inside.AnimalPresences()) {
    const auto& animal = (p.ref.area == 0 ? inside.coopAnimals : inside.barnAnimals)[size_t(p.ref.index)];
    CHECK(Dist(animal.pos,p.pos) < .01f);
  }
  inside.layoutId = LayoutId::Coastal;
  inside.barnAnimals[5].pos = {35.f, 63.f};
  inside.barnAnimals[6].pos = {125.f, 41.f};
  AnimalPresence custom;
  CHECK(inside.AnimalPresenceAt({1, 5}, &custom) && Dist(custom.pos, inside.barnAnimals[5].pos) < .01f);
  CHECK(inside.AnimalPresenceAt({1, 6}, &custom) && Dist(custom.pos, inside.barnAnimals[6].pos) < .01f);
  const auto full = w.AnimalPresences();
  CHECK(full.size() == 16);
  for (size_t i = 0; i < full.size() && i < indoor.size(); ++i) {
    CHECK(Dist(full[i].indoors, indoor[i].pos) < .01f);
    CHECK(Dist(indoor[i].indoors, indoor[i].pos) < .01f);
    CHECK(Dist(full[i].pos, full[i].indoors) > 100.f);
  }
  for (const auto& p : original) {
    AnimalPresence same;
    CHECK(w.AnimalPresenceAt(p.ref, &same) && same.scene == p.scene && Dist(p.pos, same.pos) < .01f);
  }
  for (size_t i = 0; i < full.size(); ++i) {
    const auto& p = full[i];
    CHECK(p.scene == Scene::Overworld);
    if (p.scene != Scene::Overworld) continue;
    CHECK(w.CanWalk(p.pos) && !SharedBuildingContains(p.pos, 4, w.layoutId));
    CHECK(!FindPath(w, CoopRect(w.layoutId).pos, p.pos, .1f).empty());
    const auto q = w.Query(p.pos, true);
    CHECK(q.kind == InteractKind::Animal && q.animalArea == p.ref.area && q.index == p.ref.index);
    for (size_t j = 0; j < i; ++j) CHECK(Dist(p.pos, full[j].pos) >= 14.f);
  }
  for (int cell = 0; cell < kFarmCols * kFarmRows; ++cell) {
    const Vec2 at = FarmCellPos(cell % kFarmCols, cell / kFarmCols, w.layoutId);
    const auto q = w.Query(at, true);
    CHECK(q.kind == InteractKind::Farm && q.index == cell);
  }
  CHECK(w.Query(CoopRect(w.layoutId).pos, true).kind == InteractKind::DoorCoop);
  CHECK(w.Query(BarnRect(w.layoutId).pos, true).kind == InteractKind::DoorBarn);
  CHECK(w.Query(ShippingBinPlace(w.layoutId).pos, true).kind == InteractKind::ShippingBin);
  // A new obstacle displaces its neighbours, not the rest of the herd.
  if (full.empty()) return;
  Machine machine;
  machine.pos = full.front().pos;
  w.machines.push_back(machine);
  const auto moved = w.AnimalPresences();
  for (size_t i = 0; i < moved.size(); ++i) {
    if (moved[i].scene == Scene::Overworld) CHECK(Dist(moved[i].pos, machine.pos) > 22.f);
    if (Dist(full[i].pos, machine.pos) > 22.f)
      CHECK(moved[i].scene == full[i].scene && Dist(moved[i].pos, full[i].pos) < .01f);
  }
}
void capacity_and_roundtrip() {
  World w = fixture();
  const Animal chicken = w.coopAnimals[0], cow = w.barnAnimals[0];
  w.coopAnimals.assign(4096, chicken);
  w.barnAnimals.assign(4096, cow);
  for (auto* herd : {&w.coopAnimals, &w.barnAnimals}) for (auto& a : *herd) a.outside = true;
  auto all = w.AnimalPresences(); CHECK(all.size() == 8192);
  int outside = 0;
  for (const auto& p : all) {
    if (p.scene == Scene::Overworld) { ++outside; CHECK(w.CanWalk(p.pos) && !SharedBuildingContains(p.pos, 4)); }
    else CHECK(p.pos.x >= 16 && p.pos.x <= 144 && p.pos.y >= 24 && p.pos.y <= 88);
  }
  CHECK(outside > 0 && outside <= 105);
  AnimalPresence last; CHECK(w.AnimalPresenceAt({1, 4095}, &last));
  CHECK(last.ref.area == 1 && last.ref.index == 4095 && last.scene == Scene::Barn);
  const std::string path = tide_test::SavePath("pasture");
  CHECK(w.Save(path)); World loaded; CHECK(loaded.Load(path)); std::remove(path.c_str());
  CHECK(loaded.coopAnimals.size() == 4096 && loaded.barnAnimals.size() == 4096);
  if (!loaded.coopAnimals.empty() && !loaded.barnAnimals.empty()) CHECK(loaded.coopAnimals[0].pos.x == 48 && loaded.barnAnimals[0].pos.x == 80);
  CHECK(loaded.AnimalPresences().size() == 8192);
  w.machines.clear();
  for (int y : {320,344,296,272,248}) for (int x = 8; x <= 608; x += 24) {
    Machine m; m.pos = {float(x), float(y)}; w.machines.push_back(m);
  }
  all = w.AnimalPresences();
  int blockedOutside = 0; for (const auto& p : all) if (p.scene == Scene::Overworld) ++blockedOutside;
  CHECK(blockedOutside == 0 && all.size() == 8192);
  World manual = w;
  CHECK(manual.TryBringInAnimals(nullptr));
  CHECK(!manual.coopAnimals[0].fed && !manual.barnAnimals.back().fed);
  w.TickAnimalsDaily(true);
  CHECK(!w.coopAnimals[0].CanCollect() && !w.barnAnimals.back().CanCollect());
}
}
int main(int argc, char** argv) {
  if (argc == 3 && std::string(argv[1]) == "--products") {
    World w = fixture(); w.scene = Scene::Barn; w.player = {80, 48};
    Animal goat = w.barnAnimals[0]; goat.kind = AnimalKind::Goat; goat.pos = {96, 48};
    w.barnAnimals.push_back(goat); w.AddItem(ItemId::Milk, 1, w.AbsDay());
    return w.Save(argv[2]) ? 0 : 1;
  }
  if (argc == 3 && std::string(argv[1]) == "--fixture") {
    World w = fixture(); const Animal chicken = w.coopAnimals[0], cow = w.barnAnimals[0];
    w.coopAnimals.assign(4096, chicken); w.barnAnimals.assign(4096, cow);
    w.scene = Scene::Coop; w.player = {32.f, 48.f};
    return w.Save(argv[2]) ? 0 : 1;
  }
  World products; products.Init(1);
  CHECK(products.AnimalProduct(AnimalKind::Cow) == ItemId::Milk);
  CHECK(products.AnimalProduct(AnimalKind::Goat) == ItemId::Milk);
  CHECK(std::string(ItemName(ItemId::Milk)) == "鲜奶");
  std::setbuf(stdout, nullptr); conditions(); actions(); automatic_overlap(); grazing_credit(); coastal_flock(); capacity_and_roundtrip(); std::printf("PASTURE_RESULT checks=%d failures=%d\n", checks, failures); return failures ? 1 : 0; }
