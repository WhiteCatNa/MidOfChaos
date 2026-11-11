#include "World.hpp"
#include <filesystem>
#include <iostream>
using namespace tide;
// Controlled integration fixture, not a normal-play achievement.
int main(int argc, char** argv) {
  if (argc != 2) return 2;
  const std::filesystem::path directory(argv[1]);
  std::filesystem::create_directories(directory);
  World w; w.Init(20261106); w.AdvanceTo(600, 0);
  w.scene = Scene::Museum; w.player = InteriorMuseum().pos;
  for (auto& slot : w.inv) slot = {};
  for (int i = 0; i < 4; ++i) w.museum[i] = static_cast<ItemId>(int(ItemId::ArtFirst) + i);
  w.museumN = 4;
  w.inv[0] = {static_cast<ItemId>(int(ItemId::ArtFirst) + 29), 1, w.AbsDay(), 0};
  const auto path = (directory / "lost-books-four-donations.txt").string();
  if (!w.Save(path)) return 3;
  World reread; reread.Init(1);
  if (!reread.Load(path) || reread.museumN != 4 || reread.lostBooks[0]) return 4;
  std::cout << "LOST_BOOKS_CLIENT_FIXTURE count=1 save_load_valid=1\n";
  return 0;
}
