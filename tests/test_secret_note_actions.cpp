#include "World.hpp"
#include "test_paths.hpp"
#include <cstdio>
#include <fstream>
#include <limits>
#include <sstream>
#include <string>
using namespace tide;
namespace {
int checks=0,failures=0;
#define CHECK(c) do { ++checks; if (!(c)) { ++failures; std::printf("NOTE_ACTION_FAIL line=%d %s\n",__LINE__,#c); } } while(false)
bool same(Vec2 a,Vec2 b){return a.x==b.x && a.y==b.y;}
World fixture(uint64_t seed=123) {
  World w;w.Init(seed);w.inv={};w.scene=Scene::Overworld;w.forecast.weather=Weather::Clear;
  w.forecast.chenFishes=true;w.tide.flatsWalkable=true;w.stamina=100;w.player={160,236};
  return w;
}
std::string state(const World& w) {
  const auto file=tide_test::SavePath("note-action");CHECK(w.Save(file));std::ifstream in(file,std::ios::binary);
  std::ostringstream out;out<<in.rdbuf();in.close();std::remove(file.c_str());out<<'|'<<w.thought;
  for(const auto& t:w.toasts)out<<'|'<<t.text<<':'<<t.age;
  for(const auto& s:w.inv)out<<'|'<<int(s.id)<<':'<<s.count<<':'<<s.day<<':'<<int(s.quality);
  return out.str();
}
Interactable target(InteractKind kind,int index=0,Vec2 at={128,188}) {
  Interactable it;it.kind=kind;it.index=index;it.pos=at;return it;
}
void empty(const ActionCommitFact& f) {
  CHECK(f.kind==ActionCommitKind::None && f.targetKind==InteractKind::None && f.targetIndex==-1);
  CHECK(f.npc==NpcId::COUNT && f.item==ItemId::None && f.cropBefore==CropId::None && f.cropAfter==CropId::None);
  CHECK(f.floorBefore==0 && f.floorAfter==0 && same(f.actor,{}) && same(f.target,{}));
}
ActionCommitFact act(World& w,const Interactable& it,ActionCommitKind expected) {
  World legacy=w;ActionCommitFact f;f.kind=ActionCommitKind::SatDown;f.targetIndex=99;
  f.item=ItemId::GoldOre;f.npc=NpcId::Chen;f.floorBefore=99;f.actor={99,99};f.cropBefore=CropId::Greens;
  const auto originalScene=w.scene;const auto originalKind=w.mineKind;const auto originalActor=w.player;
  std::string speaker,oldSpeaker;const auto message=w.Act(it,&speaker,&f);const auto oldMessage=legacy.Act(it,&oldSpeaker);
  CHECK(message==oldMessage && speaker==oldSpeaker && state(w)==state(legacy));CHECK(f.kind==expected);
  if(expected==ActionCommitKind::None)empty(f);
  else {
    CHECK(f.targetKind==it.kind && f.targetIndex==it.index);
    CHECK(f.originScene==originalScene && f.originMineKind==originalKind && same(f.actor,originalActor));
  }
  return f;
}
void terrain() {
  World w=fixture();act(w,target(InteractKind::SitDike),ActionCommitKind::SatDown);
  act(w,target(InteractKind::SitDike),ActionCommitKind::None);act(w,target(InteractKind::SitDike),ActionCommitKind::SatDown);
  w.rocks={{{150,130},false,true,false,ItemId::Clam}};
  act(w,target(InteractKind::Rock),ActionCommitKind::None);
  auto f=act(w,target(InteractKind::Rock),ActionCommitKind::RockReplaced);CHECK(same(f.target,{150,130}));
  act(w,target(InteractKind::Rock),ActionCommitKind::None);
  w.rocks[0].flipped=true;w.tide.flatsWalkable=false;
  act(w,target(InteractKind::Rock),ActionCommitKind::None);CHECK(w.rocks[0].flipped);
  w=fixture();auto shell=target(InteractKind::ShellBed,0,ShellBed().pos);
  f=act(w,shell,ActionCommitKind::ShellBedGathered);CHECK(w.shellDigsToday==1 && f.item!=ItemId::None);
  w.shellDigsToday=4;act(w,shell,ActionCommitKind::None);
  w=fixture();w.bubbles={{{180,140},false}};f=act(w,target(InteractKind::Bubble),ActionCommitKind::BubbleDug);
  CHECK(w.bubbles[0].dug && same(f.target,{180,140}));act(w,target(InteractKind::Bubble),ActionCommitKind::None);
  w=fixture();w.bubbles={{{180,140},false}};w.stamina=0;
  act(w,target(InteractKind::Bubble),ActionCommitKind::None);CHECK(!w.bubbles[0].dug);
  w.stamina=1;act(w,target(InteractKind::Bubble),ActionCommitKind::BubbleDug);CHECK(w.stamina==0);
  w=fixture();w.bubbles={{{180,140},false}};for(auto& s:w.inv)s={ItemId::Wood,999,0,0};
  act(w,target(InteractKind::Bubble),ActionCommitKind::None);CHECK(!w.bubbles[0].dug && w.stamina==100);
  bool foundEmpty=false;
  for(uint64_t seed=1;seed<=32 && !foundEmpty;++seed) {
    w=fixture(seed);f=act(w,target(InteractKind::Sand,0,{200,140}),ActionCommitKind::SandDug);
    CHECK(w.sandDigsToday==1);
    if(f.item==ItemId::None){foundEmpty=true;CHECK(w.forageCount==0 && w.stamina==93);}
  }
  CHECK(foundEmpty);w.sandDigsToday=kMaxSandDigs;act(w,target(InteractKind::Sand),ActionCommitKind::None);
  w=fixture();w.tide.flatsWalkable=false;act(w,target(InteractKind::Sand),ActionCommitKind::None);
}
void drift_and_talk() {
  World w=fixture();w.drift={{{170,180},ItemId::Bottle,false},{{180,180},ItemId::Driftwood,false}};
  const int eco=w.eco;auto f=act(w,target(InteractKind::Drift),ActionCommitKind::DriftPicked);
  CHECK(f.item==ItemId::Bottle && same(f.target,{170,180}) && w.eco==eco+1 && w.CountItem(ItemId::Bottle)==0);
  act(w,target(InteractKind::Drift),ActionCommitKind::None);
  f=act(w,target(InteractKind::Drift,1),ActionCommitKind::DriftPicked);CHECK(f.item==ItemId::Driftwood && w.CountItem(ItemId::Driftwood)==1);
  w=fixture();w.drift={{{180,180},ItemId::Driftwood,false}};for(auto& s:w.inv)s={ItemId::Wood,999,0,0};
  act(w,target(InteractKind::Drift),ActionCommitKind::None);CHECK(!w.drift[0].taken);
  // Bottle is a story pickup: it must still work with a full inventory.
  w.drift[0].item=ItemId::Bottle;f=act(w,target(InteractKind::Drift),ActionCommitKind::DriftPicked);CHECK(f.item==ItemId::Bottle);
  w=fixture();const int index=int(NpcId::Chen);auto& npc=w.npcs[index];npc.pos={128,204};npc.met=true;npc.lastTalkDay=w.AbsDay();npc.relation=0;
  const int relation=npc.relation,day=npc.lastTalkDay;w.player={128,204};
  f=act(w,target(InteractKind::Npc,index,{1,1}),ActionCommitKind::NpcTalked);
  CHECK(f.npc==NpcId::Chen && same(f.target,{128,204}) && npc.relation==relation && npc.lastTalkDay==day);
  act(w,target(InteractKind::Npc,index),ActionCommitKind::NpcTalked);CHECK(npc.relation==relation);
  w=fixture();w.scene=Scene::Home;
  act(w,target(InteractKind::Journal,1),ActionCommitKind::TelevisionViewed);
  act(w,target(InteractKind::Journal,1),ActionCommitKind::TelevisionViewed);
  act(w,target(InteractKind::Journal),ActionCommitKind::None);act(w,target(InteractKind::Stove),ActionCommitKind::None);
  act(w,target(InteractKind::Craft),ActionCommitKind::None);
  w.petHearts=kHeartMax;w.lastPetDay=-1;act(w,target(InteractKind::Pet),ActionCommitKind::CatPetted);
  CHECK(w.petHearts==kHeartMax);act(w,target(InteractKind::Pet),ActionCommitKind::None);
}
void farming() {
  World w=fixture();w.clock.day=1;auto it=target(InteractKind::Farm,3,{184,248});w.farm[3]={};
  act(w,it,ActionCommitKind::None);CHECK(w.farm[3].tilled);
  act(w,it,ActionCommitKind::None);w.inv[0]={CropSeedOf(CropId::Greens),2,0,0};
  auto f=act(w,it,ActionCommitKind::CropPlanted);
  CHECK(f.cropBefore==CropId::None && f.cropAfter==CropId::Greens && f.item==CropSeedOf(CropId::Greens) && same(f.target,it.pos));
  f=act(w,it,ActionCommitKind::CropWatered);CHECK(f.cropBefore==CropId::Greens && f.cropAfter==CropId::Greens);
  act(w,it,ActionCommitKind::None);
  w.farm[3].stage=12;CHECK(w.FarmReady(w.farm[3]));f=act(w,it,ActionCommitKind::CropHarvested);
  CHECK(f.cropBefore==CropId::Greens && f.cropAfter==CropId::None && f.item==CropHarvestOf(CropId::Greens));
  w=fixture();w.farm[3]={};w.farm[3].tilled=true;w.inv[0]={ItemId::Fertilizer,1,0,0};act(w,it,ActionCommitKind::None);
  w.inv[0]={ItemId::SprinklerKit,1,0,0};act(w,it,ActionCommitKind::None);
  w.inv[0]={ItemId::ScarecrowKit,1,0,0};act(w,it,ActionCommitKind::None);
  w=fixture();w.farm[3]={};w.farm[3].tilled=true;w.farm[3].crop=CropId::Greens;w.stamina=0;act(w,it,ActionCommitKind::None);
  w.stamina=100;w.farm[3].stage=12;CHECK(w.FarmReady(w.farm[3]));for(auto& s:w.inv)s={ItemId::Wood,999,0,0};
  act(w,it,ActionCommitKind::None);CHECK(w.farm[3].crop==CropId::Greens);
  // Standalone tile callers also receive a freshly cleared result on refusal.
  ActionCommitFact direct;direct.kind=ActionCommitKind::CropPlanted;w.stamina=0;
  w.ActFarmTile(w.farm[3],false,&direct);empty(direct);
}
void mining() {
  World w=fixture();w.scene=Scene::Mine;w.mineKind=MineKind::Town;w.mineFloor=1;
  w.mineRocks={{{40,40},false,ItemId::Geode}};
  auto f=act(w,target(InteractKind::MineRock),ActionCommitKind::MineRockBroken);CHECK(f.item==ItemId::Geode && same(f.target,{40,40}));
  act(w,target(InteractKind::MineRock),ActionCommitKind::None);
  w.mineRocks[0].broken=false;w.stamina=0;act(w,target(InteractKind::MineRock),ActionCommitKind::None);
  w.stamina=100;for(auto& s:w.inv)s={ItemId::Wood,999,0,0};act(w,target(InteractKind::MineRock),ActionCommitKind::None);
  w=fixture();w.scene=Scene::Mine;w.mineKind=MineKind::Town;w.mineFloor=1;w.player={88,72};
  f=act(w,target(InteractKind::MineLadder,0,{120,48}),ActionCommitKind::MineDescended);
  CHECK(f.floorBefore==1 && f.floorAfter==2 && same(f.actor,{88,72}) && w.mineFloor==2);
  w.mineFloor=120;act(w,target(InteractKind::MineLadder),ActionCommitKind::None);CHECK(w.mineFloor==120);
  act(w,target(InteractKind::Elevator),ActionCommitKind::None);
}
void discovery_and_quotes() {
  World w=fixture();w.secretNotes.fill(0);w.toasts.clear();
  for(int i=0;i<kSecretNoteN;++i) {
    const size_t before=w.toasts.size();CHECK(w.TryDiscoverNote(i));
    CHECK(w.thought==std::string("发现纸条：")+SecretNoteReadingTitle(i)+"。可在手账重读。");
    CHECK(w.toasts.size()==(before<6?before+1:6));const auto once=state(w);
    CHECK(!w.TryDiscoverNote(i) && state(w)==once);
  }
  for(int i:{-1,25}){const auto before=state(w);CHECK(!w.TryDiscoverNote(i) && state(w)==before);}
  const auto file=tide_test::SavePath("notes9-action");CHECK(w.Save(file));World loaded;CHECK(loaded.Load(file));std::remove(file.c_str());
  CHECK(loaded.secretNotes==w.secretNotes);CHECK(!loaded.TryDiscoverNote(24));
  CHECK(World::JojaMembershipPrice()==5000);
  const int prices[]={8000,12000,10000,15000,8000,6000};
  for(int i=0;i<6;++i) {
    CHECK(World::JojaRepairPrice(i)==prices[i]);World repair=fixture();repair.money=100000;
    CHECK(repair.TryJoinJoja(nullptr) && repair.money==95000);const int money=repair.money;
    CHECK(repair.TryBuyJojaRepair(i,nullptr) && repair.money==money-prices[i]);
    CHECK(!repair.TryBuyJojaRepair(i,nullptr) && repair.money==money-prices[i]);
  }
  for(int i:{std::numeric_limits<int>::min(),-1,6,std::numeric_limits<int>::max()})CHECK(World::JojaRepairPrice(i)==0);
}
}
int main(){terrain();drift_and_talk();farming();mining();discovery_and_quotes();std::printf("SECRET_NOTE_ACTION_RESULT checks=%d failures=%d\n",checks,failures);return failures?1:0;}
