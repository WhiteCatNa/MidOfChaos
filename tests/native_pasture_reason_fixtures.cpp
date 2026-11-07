#include "Content.hpp"
#include "World.hpp"
#include <filesystem>
#include <string>
using namespace tide;
// Synthetic Core-authored legal saves. These exercise actual Bridge projections,
// not player-created histories or operating-system input.
int main(int argc, char** argv) {
  if (argc != 2) return 2;
  const std::filesystem::path dir(argv[1]);
  std::filesystem::create_directories(dir);
  for (int mode = 0; mode < 5; ++mode) {
    uint64_t seed = 9234;
    if (mode == 2) {
      for (uint64_t candidate = 1; candidate < 10000; ++candidate) {
        const auto weather = ForecastForDay(candidate, 1, 1).weather;
        if (weather == Weather::Rain || weather == Weather::Storm || weather == Weather::Typhoon) { seed = candidate; break; }
      }
    }
    World w; w.Init(seed);
    w.scene = Scene::Coop;
    w.player = InteriorDoor().pos;
    w.clock.day = 1;
    w.clock.minute = 600;
    w.forecast.weather = Weather::Clear;
    w.coopAnimals.clear(); w.barnAnimals.clear();
    Animal chicken; chicken.pos = {48, 48};
    if (mode != 1) w.coopAnimals.push_back(chicken);
    if (mode == 0) w.player = {24, 24};
    if (mode == 2) w.forecast = ForecastForDay(seed, w.clock.year, w.clock.day);
    if (mode == 3) w.clock.minute = 1200;
    if (!w.Save((dir / ("reason-" + std::to_string(mode) + ".txt")).string())) return 1;
  }
}
