#include "Content.hpp"
#include "Auto.hpp"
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
  for (int y : {320,344,296,272,248}) for (int x = 128; x <= 608; x += 24) {
    Machine m; m.pos = {float(x), float(y)}; w.machines.push_back(m);
  }
  all = w.AnimalPresences();
  int blockedOutside = 0; for (const auto& p : all) if (p.scene == Scene::Overworld) ++blockedOutside;
  CHECK(blockedOutside == 0 && all.size() == 8192);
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
  std::setbuf(stdout, nullptr); conditions(); actions(); automatic_overlap(); capacity_and_roundtrip(); std::printf("PASTURE_RESULT checks=%d failures=%d\n", checks, failures); return failures ? 1 : 0; }
