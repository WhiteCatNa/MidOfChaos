#include "World.hpp"
#include <filesystem>
#include <fstream>
#include <iostream>
#include <string>
using namespace tide;
int main(int argc,char** argv) {
 if(argc!=2)return 2;
 std::filesystem::create_directories(argv[1]);
 int count=0;
 for(int id : {12,13,14,16}) for(int which=0;which<10;++which) {
  if(id==16 && (which==1 || which==2 || which==3 || which==4)) continue;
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
 for(int id:{12,13,14,16}) {
  World w; w.Init(20261106); w.AdvanceTo(365,0);
  for(auto& n:w.npcs) if(int(n.id)==id) n.relation=(id==16?100:120);
  if(id!=16) {w.spouseId=static_cast<NpcId>(id); SetFlag(w.flags,Flag::Married);}
  w.Tick(0.05f,true,1.f);
  for(const auto& n:w.npcs) if(int(n.id)==id) w.player={n.pos.x,n.pos.y+5};
  const auto base=std::filesystem::path(argv[1])/("heart-"+std::to_string(id));
  if(!w.Save(base.string()+".txt"))return 2;
  World check;check.Init(1);if(!check.Load(base.string()+".txt"))return 3;
  std::ofstream expected(base.string()+".expected");
  for(int h=2;h<=(id==16?10:12);h+=2)expected<<HeartEventText(static_cast<NpcId>(id),h)<<'\n';
 }
 for(int day:{0,28,56,84}) for(int minute:{479,480,1019,1020}) {
  World w;w.Init(20261106);w.AdvanceTo(float(minute),day);
  const auto path=(std::filesystem::path(argv[1])/("boundary-"+std::to_string(day)+"-"+std::to_string(minute)+".txt")).string();
  if(!w.Save(path))return 4;
  World check;check.Init(1);if(!check.Load(path))return 5;
 }
 std::cout<<"core-generated fixtures="<<count<<" plus four heart fixtures, save/load valid\n";
}
