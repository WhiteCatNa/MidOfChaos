#include "World.hpp"
#include <filesystem>
#include <fstream>
#include <string>
using namespace tide;
static Npc& person(World& w,NpcId id){for(auto& n:w.npcs)if(n.id==id)return n;std::abort();}
static void schedule(World& w,NpcId id){Interactable it;it.kind=InteractKind::Npc;it.index=int(&person(w,id)-w.npcs.data());w.Act(it,nullptr);}
int main(int argc,char**argv){
 if(argc!=3)return 2;std::filesystem::path out(argv[1]),legacy(argv[2]);std::filesystem::create_directories(out);
 for(auto id:kDedicatedHeartNpcs){World w;w.Init(11);auto& n=person(w,id);n.met=true;n.relation=120;SetFlag(w.flags,Flag::Married);w.spouseId=id;
  for(int h=2;h<=12;h+=2){schedule(w,id);if(h==2&&!w.Save((out/("queued-"+std::to_string(int(id))+".txt")).string()))return 1;auto lines=w.Talk(id,false);if(lines.empty()||w.pendingHeart.size())return 1;}
  if(!w.TryDivorce(nullptr))return 1; // Resets met/relation, but delivered history must stay readable.
  if(!w.Save((out/("delivered-"+std::to_string(int(id))+".txt")).string()))return 1;
 }
 for(auto id:kDedicatedHeartNpcs){
  World w;w.Init(20261106);w.AdvanceTo(600,0);auto& n=person(w,id);n.relation=20;n.met=true;w.player={n.pos.x,n.pos.y+5};
  if(!w.Save((out/("interact-"+std::to_string(int(id))+".txt")).string()))return 1;
  w.pendingHeartKind=HeartPendingKind::Legacy;w.pendingHeartNpc=id;w.pendingHeart="original unread legacy";
  if(!w.Save((out/("legacy-interact-"+std::to_string(int(id))+".txt")).string()))return 1;
 }
 for(int pair:{2,3}){World w;if(!w.Load((legacy/("pending-pair-"+std::to_string(pair)+".txt")).string())||!w.Save((out/("archive-"+std::to_string(pair)+".txt")).string()))return 1;}
 return 0;
}
