// Write legal boundary saves for the Godot husbandry tests in a fresh directory.
// These fixtures are separate from the ordinary public-command paths.
#include "World.hpp"
#include "Content.hpp"

#include <filesystem>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <string>

using namespace tide;
namespace fs = std::filesystem;
namespace {
void Require(bool ok, const std::string& reason) {
  if (!ok) throw std::runtime_error(reason);
}

World Room(bool barn = false, bool wet = false, LayoutId layout = kCurrentLayoutId) {
  uint64_t seed = 20261106;
  if (wet) {
    seed = 1;
    while (seed < 10000 && ForecastForDay(seed, 1, 1).weather != Weather::Rain) ++seed;
    Require(seed < 10000, "no rainy seed");
  }
  World w;
  w.InitForLayout(seed, layout);
  w.EnterScene(barn ? Scene::Barn : Scene::Coop);
  w.clock.minute = 600;
  w.player = InteriorDoor().pos;
  w.inv = {};
  w.hotbarSel = 0;
  return w;
}

void Give(World& w, ItemId id) {
  Require(w.AddItem(id, 1, w.AbsDay()) == 1, "item will not fit");
}

void Save(const World& w, fs::path path) {
  Require(w.Save(path.string()), path.string());
  World loaded;
  Require(loaded.Load(path.string()) && loaded.scene == w.scene, "unreadable " + path.string());
}

void Collection(const fs::path& dir) {
  for (int spare : {0, 1}) {
    World w = Room();
    w.player = w.coopAnimals.front().pos;
    for (int i = 0; i < kInvSlots - spare; ++i) Give(w, ItemId(int(ItemId::ArtFirst) + i));
    Save(w, dir / (spare ? "one-space.txt" : "full-bag.txt"));
  }
  // No empty slot. Only one of the two possible void egg grades
  // can stack here, and a pat can move the egg across that boundary.
  for (int silver : {0, 1}) {
    World w = Room();
    const auto& hen = w.coopAnimals.at(4);
    Require(hen.kind == AnimalKind::VoidChicken && hen.CanCollect() && hen.mood == 40, "grade threshold");
    w.player = hen.pos;
    for (int i = 0; i < kInvSlots - 1; ++i) Give(w, ItemId(int(ItemId::ArtFirst) + i));
    Require(w.AddItem(ItemId::VoidEgg, 1, w.AbsDay(), silver) == 1, "void egg stack");
    Save(w, dir / (silver ? "silver-stack.txt" : "plain-stack.txt"));
  }
  for (std::string mode : {"incubate", "capacity", "wrong-input", "feeder"}) {
    World w = Room();
    w.player = w.PlayPlace(mode == "feeder" ? InteractKind::AutoFeeder : InteractKind::Incubator).pos;
    Give(w, mode == "feeder" ? ItemId::AutoFeedKit : mode == "wrong-input" ? ItemId::Milk : ItemId::Egg);
    if (mode == "capacity") {
      for (float x : {100.f, 112.f, 124.f}) w.coopAnimals.push_back({AnimalKind::Chicken, {x, 64}});
    }
    Save(w, dir / (mode + ".txt"));
  }
  Save(Room(), dir / "pasture.txt");
  Save(Room(false, true), dir / "rain.txt");
}

// The S9/S10 reader must see a full Legacy writer, never a relabelled coastal
// layout. Match the native test_incubation_phase compatibility controls.
void Historical(const World& w, int version, const fs::path& path) {
  const auto source = path.string() + ".s12";
  Require(w.layoutId == LayoutId::Legacy && w.Save(source), "need Legacy writer");
  std::ifstream input(source);
  std::ofstream out(path);
  std::string line;
  Require(bool(std::getline(input, line)) && line == "CHAOjian 12", "unexpected source format");
  out << "CHAOjian " << version << '\n';
  while (std::getline(input, line)) {
    if (line.rfind("layout_id ", 0) == 0 || line.rfind("tree_sap11 ", 0) == 0 ||
        line.rfind("heart_content11 ", 0) == 0 || line.rfind("pending_heart11 ", 0) == 0 ||
        line.rfind("legacy_heart_archive11 ", 0) == 0) continue;
    if (version == 9 && (line.rfind("mineai10 ", 0) == 0 || line.rfind("minestory10 ", 0) == 0)) continue;
    out << line << '\n';
  }
  out.close();
  Require(input.eof() && out.good(), "legacy conversion failed");
  input.close();
  fs::remove(source);
  World loaded;
  LayoutLoadReport report;
  Require(loaded.Load(path.string(), &report) && report.sourceVersion == version &&
              report.code == LayoutLoadCode::Migrated && loaded.scene == w.scene,
          path.string());
}

void Incubation(const fs::path& dir) {
  for (int version : {9, 10}) {
    for (int i = 0; i < 12; ++i) {
      const bool barn = i == 2 || i == 3 || (i >= 7 && i <= 9);
      World w = Room(barn, false, LayoutId::Legacy);
      auto& herd = barn ? w.barnAnimals : w.coopAnimals;
      const int kind = i < 10 ? i : (i == 10 ? 1 : 0);
      if (i == 10) {
        w.coopAnimals.clear();
        w.barnAnimals.clear();
        herd.push_back({AnimalKind::Duck, {48, 48}});
      }
      bool found = false;
      for (auto& a : herd) {
        if (int(a.kind) != kind) continue;
        found = true;
        a.incubating = i != 11;
        a.incubateDays = i == 11 ? 0 : i == 10 ? 2 : version == 9 ? 1 : 0;
        a.fed = a.petted = a.produceReady = true;
        a.outside = a.incubating;
        a.mood = 100;
        break;
      }
      Require(found, "missing animal");
      Historical(w, version, dir / ("v" + std::to_string(version) + "-" + std::to_string(i) + ".txt"));
    }
  }
}
}  // namespace

int main(int argc, char** argv) try {
  if (argc != 2) return 2;
  const fs::path dir(argv[1]);
  Require(dir.is_absolute() && fs::create_directories(dir), "supply a fresh absolute directory");
  for (auto name : {"fixtures", "incubation"}) fs::create_directory(dir / name);
  Collection(dir / "fixtures");
  Incubation(dir / "incubation");
  return 0;
} catch (const std::exception& e) {
  std::cerr << e.what() << '\n';
  return 1;
}
