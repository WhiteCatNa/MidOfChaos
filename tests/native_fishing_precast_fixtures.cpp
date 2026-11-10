#include "World.hpp"
#include <filesystem>
#include <iostream>
using namespace tide;
int main(int argc,char** argv){
 if(argc!=2)return 2;std::filesystem::create_directories(argv[1]);
 for(int mode=0;mode<2;++mode){
  World w;w.Init(123);w.AdvanceTo(600,0);w.player=FishSpotPlace().pos;
  if(mode==0)w.stamina=0;else w.clock.minute=0;
  const auto path=(std::filesystem::path(argv[1])/(mode==0?"precast-exhausted.txt":"precast-night.txt")).string();
  if(!w.Save(path))return 3;World read;read.Init(1);if(!read.Load(path))return 4;
 }
 std::cout<<"PRECAST_FIXTURES count=2 save_load_valid=1\n";return 0;
}
