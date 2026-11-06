// Baseline for the real Godot extension test. No Godot or raylib dependency.
#include "World.hpp"
#include <iomanip>
#include <iostream>
#include <string>
int main(int argc, char** argv) {
  tide::World w;
  const uint64_t seed = argc > 1 ? std::stoull(argv[1]) : 20261106;
  w.Init(seed);
  std::cout << std::setprecision(10);
  std::cout << "{\"seed\":" << seed << ",\"day\":" << w.AbsDay()
            << ",\"minute\":" << w.clock.minute << ",\"money\":" << w.money
            << ",\"stamina\":" << w.stamina << ",\"hp\":" << w.hp
            << ",\"tide_height\":" << w.tide.height << ",\"player\":["
            << w.player.x << ',' << w.player.y << "],\"inventory\":[";
  bool first = true;
  for (const auto& s : w.inv) {
    if (!first) std::cout << ',';
    first = false;
    std::cout << "{\"id\":" << int(s.id) << ",\"count\":" << s.count
              << ",\"day\":" << s.day << ",\"quality\":" << int(s.quality) << '}';
  }
  std::cout << "]}\n";
}
