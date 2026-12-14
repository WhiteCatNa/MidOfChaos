#include "World.hpp"
#include <filesystem>
#include <iostream>
using namespace tide;
int main(int argc,char** argv){
 if(argc!=2)return 2;std::filesystem::create_directories(argv[1]);
 const Vec2 museum=MuseumRect(LayoutId::Coastal).pos, smith=SmithRect(LayoutId::Coastal).pos;
 const Vec2 points[]={museum+Vec2{0,-6},smith+Vec2{0,-6},museum+Vec2{0,-3},smith+Vec2{0,-3},
                      museum+Vec2{-19.5f,-4},smith+Vec2{-25.f,-4}};
 for(int i=0;i<6;++i){World w;w.Init(20261106);w.AdvanceTo(600,0);w.player=points[i];
  w.inv[9]={static_cast<ItemId>(int(ItemId::ArtFirst)+29),3,w.AbsDay(),3};w.museum[0]=ItemId::ArtFirst;w.museumN=1;
  auto p=(std::filesystem::path(argv[1])/("geometry-"+std::to_string(i)+".txt")).string();
  if(!w.Save(p))return 3;World verify;verify.Init(1);if(!verify.Load(p))return 4;
 }
 std::cout<<"MUSEUM_GEOMETRY_FIXTURES count=6 save_load_valid=1\n";return 0;
}
