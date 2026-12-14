// Supply a new empty directory. Every pin and lamp goes through a gameplay
// action, including completed facilities carried over from the town hall.
#include "World.hpp"
#include <filesystem>
#include <cstdio>
using namespace tide;
int main(int argc,char** argv) {
  if (argc!=2) return 1;
  namespace fs=std::filesystem;
  fs::path path(argv[1]);
  if (!fs::is_directory(path) || !fs::is_empty(path)) return 2;
  World w;
  w.InitForLayout(4,LayoutId::Coastal);
  w.AdvanceTo(654,0);
  w.money=90000;
  w.EnterScene(Scene::Hall);
  w.player={80,68};
  w.hotbarSel=0;
  w.inv={};
  std::string msg;
  int i=0;
  for(const auto& group:w.bundles) for(auto item:group.need)
    w.inv[size_t(i++)]={item,1,w.AbsDay(),0};
  if(!w.Save((path/"gifts.txt").string())) return 3;
  const int slots[]={0,1,2,4,6,7,8,11,12,13,14,15,16};
  w.inv={};
  for(int n:slots) {
    w.inv[0]={w.bundles[size_t(n/3)].need[size_t(n%3)],1,w.AbsDay(),0};
    if (!w.TryDonateBundle(&msg)) return 4;
  }
  if (w.BundlesDone()!=3 || !w.Save((path/"pins.txt").string())) return 5;
  w.EnterScene(Scene::Overworld);
  w.EnterScene(Scene::Joja);
  w.player={80,68};
  if (!w.Save((path/"inherited.txt").string())) return 6;
  if (!w.TryJoinJoja(&msg)) return 7;
  for(int n=0;n<6;++n) if(!w.TryBuyJojaRepair(n,&msg)) return 8;
  if (!w.Save((path/"lamps.txt").string())) return 9;
  std::printf("TOWN_WORKS_FIXTURES ok\n");
}
