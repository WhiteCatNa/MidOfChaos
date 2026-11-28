// Independent incubation-stage contracts. Native explicit fixtures are separate
// from the actual-command Godot loop in test_incubation_bridge.gd.
#include "Catalog.hpp"
#include "World.hpp"
#include "test_paths.hpp"

#include <array>
#include <cstdio>
#include <fstream>
#include <sstream>
#include <string>

using namespace tide;
namespace {
int checks = 0, failures = 0;
std::string currentCase;
#define CHECK(x) do { ++checks; if (!(x)) { ++failures; \
  std::printf("INCUBATION_FAIL case=%s line=%d %s\n",currentCase.c_str(),__LINE__,#x); } } while(false)
struct Species { AnimalKind kind; bool barn; };
const std::array<Species,10> species{{
  {AnimalKind::Chicken,false},{AnimalKind::Duck,false},{AnimalKind::Cow,true},
  {AnimalKind::Goat,true},{AnimalKind::BrownChicken,false},{AnimalKind::VoidChicken,false},
  {AnimalKind::Rabbit,false},{AnimalKind::Sheep,true},{AnimalKind::Pig,true},
  {AnimalKind::Dinosaur,true}
}};
std::vector<Animal>& Herd(World& w,bool barn){return barn?w.barnAnimals:w.coopAnimals;}
const std::vector<Animal>& Herd(const World& w,bool barn){return barn?w.barnAnimals:w.coopAnimals;}
int Index(const World& w,const Species& s){
  const auto& list=Herd(w,s.barn);
  for(size_t i=0;i<list.size();++i)if(list[i].kind==s.kind)return int(i);
  CHECK(false);return 0;
}
bool SameAnimal(const Animal& a,const Animal& b){
  return a.kind==b.kind&&a.pos.x==b.pos.x&&a.pos.y==b.pos.y&&a.fed==b.fed&&
    a.produceReady==b.produceReady&&a.mood==b.mood&&a.petted==b.petted&&
    a.outside==b.outside&&a.incubating==b.incubating&&a.incubateDays==b.incubateDays;
}
bool SameInventory(const World& a,const World& b){
  for(size_t i=0;i<a.inv.size();++i){const auto& x=a.inv[i];const auto& y=b.inv[i];
    if(x.id!=y.id||x.count!=y.count||x.day!=y.day||x.quality!=y.quality)return false;
  }return true;
}
std::string Read(const std::string& path){
  std::ifstream input(path);CHECK(bool(input));std::ostringstream text;text<<input.rdbuf();return text.str();
}
std::string Serialized(const World& w){
  const auto path=tide_test::SavePath("incubation_snapshot");CHECK(w.Save(path));
  const auto text=Read(path);std::remove(path.c_str());return text;
}
void Unchanged(const World& a,const World& b){
  CHECK(Serialized(a)==Serialized(b));CHECK(a.thought==b.thought);
  CHECK(a.toasts.size()==b.toasts.size());
  if(a.toasts.size()==b.toasts.size())for(size_t i=0;i<a.toasts.size();++i){
    CHECK(a.toasts[i].text==b.toasts[i].text);CHECK(a.toasts[i].age==b.toasts[i].age);
  }
}
World Fixture(const Species& s,bool dirty=false,int days=2,LayoutId layout=kCurrentLayoutId){
  World w;w.InitForLayout(20261106,layout);w.EnterScene(s.barn?Scene::Barn:Scene::Coop);w.inv={};w.bin={};
  w.autoCollect=false;w.flags&=~static_cast<uint64_t>(Flag::HasAutoFeed);
  auto& a=Herd(w,s.barn)[size_t(Index(w,s))];
  a.incubating=true;a.incubateDays=days;a.fed=dirty;a.petted=dirty;
  a.outside=dirty;a.produceReady=dirty;a.mood=dirty?100:Animal{}.mood;
  w.player=a.pos;return w;
}
// Complete historical S9/S10 fixtures are authored by a Legacy instance.
// Strip S12 layout and S11 content rows; combat rows exist only from S10.
std::string LegacyVersion(const std::string& text,int version){
  CHECK(version==9||version==10);
  CHECK(text.rfind("CHAOjian 12\nlayout_id 1\n",0)==0);
  std::istringstream input(text);std::string out;
  for(std::string line;std::getline(input,line);){
    if(line.rfind("layout_id ",0)==0)continue;
    if(version==9&&(line.rfind("mineai10 ",0)==0||line.rfind("minestory10 ",0)==0))continue;
    if (line.rfind("tree_sap11 ", 0) == 0 || line.rfind("heart_content11 ", 0) == 0 || line.rfind("pending_heart11 ", 0) == 0 || line.rfind("legacy_heart_archive11 ", 0) == 0) continue;
    out+=(line=="CHAOjian 12"?"CHAOjian "+std::to_string(version):line)+"\n";
  }
  CHECK(out.rfind("CHAOjian "+std::to_string(version)+"\n",0)==0&&out.find("\nlayout_id ")==std::string::npos);
  return out;
}
bool Reload(World& w,int version){
  const auto path=tide_test::SavePath("incubation_legal_legacy");
  CHECK(version==9||version==10||version==12);
  const auto text=version<12?LegacyVersion(Serialized(w),version):Serialized(w);
  {std::ofstream output(path);output<<text;CHECK(output.good());}
  World loaded;LayoutLoadReport report;const bool ok=loaded.Load(path,&report);
  CHECK(ok);std::remove(path.c_str());
  // A failed CHECK must not replace the valid source with an empty World and
  // crash at the caller's next Herd[i], obscuring the original load failure.
  if(!ok)return false;
  CHECK(report.sourceVersion==version);
  CHECK(report.code==(version<12?LayoutLoadCode::Migrated:LayoutLoadCode::Loaded));
  w=std::move(loaded);return true;
}
void Newborn(const Animal& a,const Animal& identity){
  const Animal normal; // sole production newborn default, not a guessed mood.
  CHECK(a.kind==identity.kind&&a.pos.x==identity.pos.x&&a.pos.y==identity.pos.y);
  CHECK(a.incubating==normal.incubating&&a.incubateDays==normal.incubateDays);
  CHECK(a.fed==normal.fed&&a.petted==normal.petted&&a.outside==normal.outside);
  CHECK(a.produceReady==normal.produceReady&&a.mood==normal.mood);
}
void InspectAndRefuse(){
  for(const auto& s:species)for(bool dirty:{false,true}){
    currentCase="inspect-refuse-"+std::to_string(int(s.kind))+(dirty?"-legacy":"-new");
    World w=Fixture(s,dirty);const int i=Index(w,s);const World before=w;
    const auto query=w.Query(w.player);
    CHECK(query.kind==InteractKind::Animal&&query.index==i);
    CHECK(std::string(query.verb)=="查看");Unchanged(w,before);
    const auto message=w.Act(query,nullptr);CHECK(!message.empty());Unchanged(w,before);
    // A caller cannot bypass stage validation by forging a collectable target.
    Interactable forged=query;forged.kind=InteractKind::Animal;forged.verb="收";
    (void)w.Act(forged,nullptr);Unchanged(w,before);
    std::string petMessage;CHECK(!w.TryPetAnimal(s.barn?1:0,i,&petMessage));
    CHECK(!petMessage.empty());Unchanged(w,before);
    CHECK(SameAnimal(Herd(w,s.barn)[size_t(i)],Herd(before,s.barn)[size_t(i)]));
  }
}
void Pasture(){
  for(const auto& s:species)for(bool dirty:{false,true}){
    currentCase="mixed-pasture-"+std::to_string(int(s.kind))+(dirty?"-legacy":"-new");
    World w=Fixture(s,dirty);CHECK(w.forecast.weather==Weather::Clear);
    const int i=Index(w,s);const World before=w;std::string message;
    CHECK(w.TryLetOutAnimals(&message));
    CHECK(SameAnimal(Herd(w,s.barn)[size_t(i)],Herd(before,s.barn)[size_t(i)]));
    CHECK(SameInventory(w,before)&&w.money==before.money&&w.skillXp==before.skillXp);
    int adultOutside=0;
    for(const auto* list:{&w.coopAnimals,&w.barnAnimals})for(const auto& a:*list)
      if(!a.incubating&&a.outside)++adultOutside;
    CHECK(adultOutside>0);
    currentCase="egg-only-pasture-"+std::to_string(int(s.kind));
    const Animal egg=Herd(before,s.barn)[size_t(i)];
    w.coopAnimals.clear();w.barnAnimals.clear();Herd(w,s.barn).push_back(egg);
    const World onlyEgg=w;CHECK(!w.TryLetOutAnimals(&message));Unchanged(w,onlyEgg);
  }
}
void HatchAndCare(){
  for(const auto& s:species)for(int version:{9,10,12}){
    currentCase="legal-hatch-"+std::to_string(int(s.kind))+"-v"+std::to_string(version);
    const auto layout=version<12?LayoutId::Legacy:LayoutId::Coastal;
    World dirty=Fixture(s,true,2,layout),fresh=Fixture(s,false,2,layout);
    // Keep a real Legacy writer for the second historical checkpoint. The
    // first read migrates dirty to Coastal, which must never be relabelled S9.
    World legacyWriter=dirty;const int i=Index(dirty,s);
    const Animal original=Herd(dirty,s.barn)[size_t(i)];
    if(!Reload(dirty,version))continue;
    CHECK(SameAnimal(Herd(dirty,s.barn)[size_t(i)],original));
    const auto count=Herd(dirty,s.barn).size();
    dirty.AdvanceTo(330.f,1);fresh.AdvanceTo(330.f,1);
    CHECK(Herd(dirty,s.barn)[size_t(i)].incubating&&Herd(dirty,s.barn)[size_t(i)].incubateDays==1);
    if(version<12){
      legacyWriter.AdvanceTo(330.f,1);
      CHECK(SameAnimal(Herd(dirty,s.barn)[size_t(i)],Herd(legacyWriter,s.barn)[size_t(i)]));
      dirty=legacyWriter;
    }
    if(!Reload(dirty,version))continue;
    CHECK(Herd(dirty,s.barn)[size_t(i)].incubating&&Herd(dirty,s.barn)[size_t(i)].incubateDays==1);
    dirty.AdvanceTo(330.f,1);fresh.AdvanceTo(330.f,1);
    CHECK(Herd(dirty,s.barn).size()==count);Newborn(Herd(dirty,s.barn)[size_t(i)],original);
    CHECK(SameAnimal(Herd(dirty,s.barn)[size_t(i)],Herd(fresh,s.barn)[size_t(i)]));
    // No post-hatch care means old incubation flags cannot create a product.
    World unfed=dirty;unfed.AdvanceTo(330.f,1);
    CHECK(!Herd(unfed,s.barn)[size_t(i)].produceReady);
    // Real care on the hatch day remains effective, with no legacy quality gain.
    for(World* w:{&dirty,&fresh}){
      w->player=Herd(*w,s.barn)[size_t(i)].pos;
      const auto query=w->Query(w->player);CHECK(query.kind==InteractKind::Animal&&query.index==i);
      CHECK(std::string(query.verb)=="喂");(void)w->Act(query,nullptr);
      CHECK(Herd(*w,s.barn)[size_t(i)].fed&&Herd(*w,s.barn)[size_t(i)].petted);
      const World cared=*w;(void)w->Act(w->Query(w->player),nullptr);Unchanged(*w,cared);
      w->AdvanceTo(330.f,1);CHECK(Herd(*w,s.barn)[size_t(i)].produceReady);
      (void)w->Act(w->Query(w->player),nullptr);
    }
    CHECK(SameInventory(dirty,fresh)&&dirty.skillXp==fresh.skillXp);
    CHECK(SameAnimal(Herd(dirty,s.barn)[size_t(i)],Herd(fresh,s.barn)[size_t(i)]));
    CHECK(dirty.CountItem(dirty.AnimalProduct(s.kind))==1);
  }
}
void LegacyAndAdultControls(){
  for(const auto& s:species){
    currentCase="timer-zero-"+std::to_string(int(s.kind));
    World zero=Fixture(s,true,0,LayoutId::Legacy);if(!Reload(zero,10))continue;const int i=Index(zero,s);
    const Animal identity=Herd(zero,s.barn)[size_t(i)];
    CHECK(identity.incubating&&identity.incubateDays==0);
    zero.AdvanceTo(330.f,1);Newborn(Herd(zero,s.barn)[size_t(i)],identity);
    currentCase="adult-not-reset-"+std::to_string(int(s.kind));
    World adult=Fixture(s,true,2,LayoutId::Legacy);auto& a=Herd(adult,s.barn)[size_t(i)];a.incubating=false;a.incubateDays=0;
    const Animal adultBefore=a;if(!Reload(adult,10))continue;
    CHECK(SameAnimal(Herd(adult,s.barn)[size_t(i)],adultBefore));
  }
  currentCase="minimal-v8-still-accepted";
  const auto path=tide_test::SavePath("incubation_v8");
  {std::ofstream f(path);f<<"CHAOjian 8\nseed 18008\nyear 2 day 30 minute 600\nmoney 777 eco 4 ecology 0.5 flags 0\n";CHECK(f.good());}
  World old;CHECK(old.Load(path));std::remove(path.c_str());
  CHECK(old.seed==18008&&old.money==777&&old.clock.year==2&&old.clock.day==30);
}
void ActualIncubatorAndAutoFeed(){
  const std::array<ItemId,5> eggs{{ItemId::Egg,ItemId::DuckEgg,ItemId::BrownEgg,ItemId::VoidEgg,ItemId::DinoEgg}};
  const std::array<AnimalKind,5> kinds{{AnimalKind::Chicken,AnimalKind::Duck,AnimalKind::BrownChicken,AnimalKind::VoidChicken,AnimalKind::Dinosaur}};
  for(size_t k=0;k<eggs.size();++k){
    currentCase="actual-incubator-"+std::to_string(int(eggs[k]));
    World w;w.Init(20261106);w.EnterScene(Scene::Coop);w.inv={};w.hotbarSel=0;
    CHECK(w.AddItem(eggs[k],1,w.AbsDay())==1);w.player=w.PlayPlace(InteractKind::Incubator).pos;
    const bool barn=eggs[k]==ItemId::DinoEgg;const auto size=Herd(w,barn).size();
    CHECK(w.Query(w.player).kind==InteractKind::Incubator);CHECK(w.TryIncubate(nullptr));
    CHECK(w.CountItem(eggs[k])==0&&Herd(w,barn).size()==size+1);
    const Animal identity=Herd(w,barn).back();CHECK(identity.kind==kinds[k]&&identity.incubating&&identity.incubateDays==2);
    SetFlag(w.flags,Flag::HasAutoFeed);w.AdvanceTo(330.f,1);
    CHECK(Herd(w,barn).back().incubating&&!Herd(w,barn).back().fed&&!Herd(w,barn).back().petted);
    w.AdvanceTo(330.f,1);const auto& born=Herd(w,barn).back();
    CHECK(!born.incubating&&born.kind==identity.kind&&born.pos.x==identity.pos.x&&born.pos.y==identity.pos.y);
    CHECK(born.fed); // legitimate automatic adult care starts on hatch day.
    CHECK(born.mood==Animal{}.mood&&!born.petted&&!born.produceReady&&!born.outside);
  }
}
} // namespace
int main(){
  InspectAndRefuse();Pasture();HatchAndCare();LegacyAndAdultControls();ActualIncubatorAndAutoFeed();
  std::printf("INCUBATION_PHASE_RESULT checks=%d failures=%d\n",checks,failures);
  return failures?1:0;
}
