#include "World.hpp"
#include <filesystem>
#include <iostream>
using namespace tide;
int main(int argc,char** argv){
 if(argc!=2)return 2;std::filesystem::create_directories(argv[1]);
 const Vec2 points[]={{436,238},{472,210},{436,241},{472,213},{416.5f,240},{447.f,212}};
 for(int i=0;i<6;++i){World w;w.Init(20261106);w.AdvanceTo(600,0);w.player=points[i];
  w.inv[9]={static_cast<ItemId>(int(ItemId::ArtFirst)+29),3,w.AbsDay(),3};w.museum[0]=ItemId::ArtFirst;w.museumN=1;
  auto p=(std::filesystem::path(argv[1])/("geometry-"+std::to_string(i)+".txt")).string();
  if(!w.Save(p))return 3;World verify;verify.Init(1);if(!verify.Load(p))return 4;
 }
 std::cout<<"MUSEUM_GEOMETRY_FIXTURES count=6 save_load_valid=1\n";return 0;
}
