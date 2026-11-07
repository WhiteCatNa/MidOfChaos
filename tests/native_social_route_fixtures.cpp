#include "World.hpp"
#include <filesystem>
#include <iostream>
#include <string>
using namespace tide;
int main(int argc,char** argv) {
 if(argc!=2)return 2;
 std::filesystem::create_directories(argv[1]);
 int count=0;
 for(int id : {6,10,11}) for(int which=0;which<10;++which) {
  int scene=0,minute=360,spouse=28; bool married=false,visitor=false,festival=false;
  switch(which) {
   case 0: scene=1;break;
   case 1: scene=1;spouse=id;break;
   case 2: scene=1;spouse=id;married=true;break;
   case 3: scene=1;minute=600;spouse=id;married=true;break;
   case 4: scene=1;minute=480;spouse=id;married=true;visitor=true;break;
   case 5: scene=2;minute=600;visitor=true;break;
   case 6: scene=2;minute=600;break;
   case 7: scene=8;minute=600;visitor=true;break;
   case 8: scene=0;minute=1020;festival=true;break;
   case 9: scene=1;minute=1020;festival=true;break;
  }
  World w; w.Init(20261106); w.AdvanceTo(float(minute),festival?70:0);
  w.scene=static_cast<Scene>(scene); w.player=scene==0?Vec2{160,236}:Vec2{80,72};
  w.spouseId=static_cast<NpcId>(spouse); w.weddingOn=spouse==id&&!married?w.AbsDay()+3:-1;
  if(married) SetFlag(w.flags,Flag::Married);
  w.shopOpenToday=visitor;
  for(auto& n:w.npcs) if(int(n.id)==id)n.visitingShop=visitor;
  w.clock.minute=float(minute)+0.99f; w.Tick(0.05f,true,1.f);
  auto name="fixture-"+std::to_string(id)+"-"+std::to_string(scene)+"-"+std::to_string(minute)+"-"+std::to_string(spouse)+"-"+std::to_string(int(married))+"-"+std::to_string(int(visitor))+"-"+std::to_string(int(festival))+".txt";
  auto path=(std::filesystem::path(argv[1])/name).string();
  if(!w.Save(path)){std::cerr<<"save failed "<<path<<"\n";return 1;}
  World check; check.Init(1); if(!check.Load(path)){std::cerr<<"load failed "<<path<<"\n";return 1;}
  ++count;
 }
 std::cout<<"core-generated fixtures="<<count<<" save/load valid\n";
}
