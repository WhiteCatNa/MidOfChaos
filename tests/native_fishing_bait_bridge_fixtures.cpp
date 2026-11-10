#include "World.hpp"
#include <filesystem>
#include <iostream>
using namespace tide;
int main(int argc, char** argv) {
  if (argc != 2) return 2;
  std::filesystem::create_directories(argv[1]);
  for (int mode = 0; mode < 2; ++mode) {
    World w; w.Init(123); w.AdvanceTo(600, 0); w.player = FishSpotPlace().pos;
    if (mode == 0) {
      if (w.AddItem(ItemId::BaitDeluxe, 2, w.AbsDay()) != 2) return 3;
      w.hotbarSel = 0;
    } else {
      for (auto& slot : w.inv) slot = {ItemId::Wood, 1, w.AbsDay(), 0};
      w.inv[0] = {ItemId::Bait, 4, w.AbsDay(), 0};
      w.inv[1] = {ItemId::Bait, 1, w.AbsDay(), 1};
      w.hotbarSel = 1;
    }
    auto path = (std::filesystem::path(argv[1]) / ("bait-" + std::to_string(mode) + ".txt")).string();
    if (!w.Save(path)) return 4;
    World read; read.Init(1); if (!read.Load(path)) return 5;
  }
  std::cout << "BAIT_BRIDGE_FIXTURES count=2 save_load_valid=1\n";
  return 0;
}
