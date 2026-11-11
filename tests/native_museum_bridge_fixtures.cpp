#include "World.hpp"
#include <filesystem>
#include <iostream>
using namespace tide;
int main(int argc,char** argv){
 if(argc!=2)return 2;std::filesystem::create_directories(argv[1]);
 for(int mode=0;mode<6;++mode){
  World w;w.Init(20261111);w.AdvanceTo(600,0);
  if(mode<2 || mode==5){
   w.scene=Scene::Museum;w.player=mode==5?InteriorMuseumMineral().pos:InteriorMuseum().pos;
   for(auto& x:w.inv)x={};
   if(mode==5){w.inv[0]={ItemId::MinFirst,1,w.AbsDay(),0};}
   else if(mode==0){w.inv[0]={static_cast<ItemId>(int(ItemId::ArtFirst)+29),2,w.AbsDay(),3};w.inv[1]={static_cast<ItemId>(int(ItemId::ArtFirst)+29),1,w.AbsDay(),0};w.inv[2]={static_cast<ItemId>(int(ItemId::ArtFirst)+30),1,w.AbsDay(),0};w.inv[9]={ItemId::Wood,1,w.AbsDay(),0};}
   else {for(auto& x:w.inv)x={ItemId::Wood,1,w.AbsDay(),0};w.inv[0]={static_cast<ItemId>(int(ItemId::ArtFirst)+29),2,w.AbsDay(),3};for(int i=0;i<4;++i)w.museum[i]=static_cast<ItemId>(int(ItemId::ArtFirst)+i);w.museumN=4;}
  }else{
   w.scene=Scene::Smith;w.player=InteriorAnvil().pos;for(auto& x:w.inv)x={};
   if(mode==2){w.inv[0]={ItemId::Geode,2,w.AbsDay(),0};w.inv[1]={ItemId::CopperOre,5,w.AbsDay(),0};}
   else if(mode==4){for(auto& x:w.inv)x={ItemId::Wood,1,w.AbsDay(),0};w.inv[0]={ItemId::Geode,2,w.AbsDay(),0};}
  }
  const auto path=(std::filesystem::path(argv[1])/("museum-"+std::to_string(mode)+".txt")).string();
  if(!w.Save(path))return 3;World check;check.Init(1);if(!check.Load(path))return 4;
 }
 std::cout<<"MUSEUM_FIXTURES count=6 save_load_valid=1\n";return 0;
}
