#include "save11_test_support.hpp"
using namespace save11_test;
int main(){
 World w;w.Init(81);w.inv={};auto& t=w.fruitTrees[0];t.harvested=true;
 CHECK(t.tapped&&t.sapReadyAbsDay==0);Tree(w);CHECK(w.CountItem(ItemId::MapleSyrup)==1);CHECK(!t.tapped&&t.sapReadyAbsDay==-1);
 const int xp=w.skillXp[int(SkillId::Foraging)];Tree(w);CHECK(t.tapped&&t.sapReadyAbsDay==1);
 for(int i=0;i<100;++i)Tree(w);CHECK(w.CountItem(ItemId::MapleSyrup)==1);CHECK(w.skillXp[int(SkillId::Foraging)]==xp);
 w=Roundtrip(w);CHECK(w.fruitTrees[0].sapReadyAbsDay==1);CHECK(w.CountItem(ItemId::MapleSyrup)==1);
 w.EnterScene(Scene::Home);w.player=InteriorBed().pos;w.clock.minute=120;auto before=Bytes(w);w.PreviewSleep(0);w.PreviewSleep(1);CHECK(Bytes(w)==before);CHECK(w.TrySleep(0));CHECK(w.AbsDay()==0);CHECK(w.fruitTrees[0].sapReadyAbsDay==1);
 w.clock.minute=360;auto low=w.PreviewSleep(1);CHECK(low.daysAhead==0);CHECK(w.TrySleep(1));CHECK(w.AbsDay()==0&&w.fruitTrees[0].sapReadyAbsDay==1);
 w.AdvanceTo(360,1);w.fruitTrees[0].harvested=true;Tree(w);CHECK(w.CountItem(ItemId::MapleSyrup)==2);CHECK(w.fruitTrees[0].sapReadyAbsDay==-1);
 // Automatic bowl profession retains one cycle, never a backlog.
 World automatic;automatic.Init(82);automatic.inv={};automatic.fruitTrees[0].harvested=true;automatic.skillProf10[int(SkillId::Foraging)]=2;
 Tree(automatic);CHECK(automatic.CountItem(ItemId::MapleSyrup)==1);CHECK(automatic.fruitTrees[0].tapped&&automatic.fruitTrees[0].sapReadyAbsDay==1);
 for(int i=0;i<12;++i)Tree(automatic);CHECK(automatic.CountItem(ItemId::MapleSyrup)==1);
 automatic.AdvanceTo(360,7);automatic.fruitTrees[0].harvested=true;Tree(automatic);CHECK(automatic.CountItem(ItemId::MapleSyrup)==2);CHECK(automatic.fruitTrees[0].sapReadyAbsDay==8);Tree(automatic);CHECK(automatic.CountItem(ItemId::MapleSyrup)==2);
 // Branch1 needs capacity for BOTH products; rollback includes an existing sap stack.
 World full;full.Init(83);full.inv={};full.fruitTrees[0].harvested=true;full.skillProf10[int(SkillId::Foraging)]=1;
 for(auto& slot:full.inv)slot={ItemId::Stone,999,0,0};full.inv[0]={ItemId::MapleSyrup,1,0,0};
 auto original=Bytes(full);Tree(full);CHECK(Bytes(full)==original);CHECK(full.fruitTrees[0].sapReadyAbsDay==0);
 full.inv[1]={};Tree(full);CHECK(full.CountItem(ItemId::MapleSyrup)==2&&full.CountItem(ItemId::HardWood)==1);CHECK(full.fruitTrees[0].sapReadyAbsDay==-1);
 // Daily fruit and sap are distinct. A young installed tree starts a NEW deadline when mature.
 World young;young.Init(84);young.fruitTrees.resize(1);young.fruitTrees[0].stage=2;young.fruitTrees[0].sapReadyAbsDay=-1;young.fruitTrees[0].blocked=false;
 young.AdvanceTo(360,1);CHECK(young.fruitTrees[0].stage==3);CHECK(young.fruitTrees[0].sapReadyAbsDay==2);young.fruitTrees[0].harvested=true;young.inv={};Tree(young);CHECK(young.CountItem(ItemId::MapleSyrup)==0);
 World year;year.Init(85);year.clock={1,kDaysPerYear,360};year.fruitTrees[0].harvested=true;year.fruitTrees[0].sapReadyAbsDay=year.AbsDay()+1;year.inv={};Tree(year);CHECK(year.CountItem(ItemId::MapleSyrup)==0);year.AdvanceTo(360,1);year.fruitTrees[0].harvested=true;Tree(year);CHECK(year.clock.year==2&&year.CountItem(ItemId::MapleSyrup)==1);
 for(int version=1;version<=10;++version){World old;CHECK(LoadText(old,Fixture("legacy-v"+std::to_string(version)+".txt")));old.inv={};old.fruitTrees[0].harvested=true;Tree(old);CHECK(old.CountItem(ItemId::MapleSyrup)==1);old=Roundtrip(old);Tree(old);Tree(old);CHECK(old.CountItem(ItemId::MapleSyrup)==1);}
 // Receipts name the committed items, including profession bonuses.
 World receipts;
 receipts.Init(86);
 receipts.inv={};
 receipts.skillProf5[int(SkillId::Foraging)]=2;
 Interactable pick;
 pick.kind=InteractKind::FruitTree;
 pick.index=0;
 CHECK(receipts.Act(pick,nullptr)=="摘下时鲜果 × 2。");
 CHECK(receipts.CountItem(ItemId::Fruit)==2);
 receipts.skillProf10[int(SkillId::Foraging)]=1;
 CHECK(receipts.Act(pick,nullptr)=="收下枫糖浆 × 1、硬木 × 1。");
 CHECK(receipts.CountItem(ItemId::MapleSyrup)==1 && receipts.CountItem(ItemId::HardWood)==1);
 receipts.skillProf10[int(SkillId::Foraging)]=0;
 pick.index=1;
 CHECK(receipts.Act(pick,nullptr)=="收下橡树树脂 × 1。");
 CHECK(receipts.CountItem(ItemId::OakResin)==1);
 pick.index=2;
 receipts.skillProf10[int(SkillId::Foraging)]=2;
 CHECK(receipts.Act(pick,nullptr)=="收下松焦油 × 1。碗留在树上了。");
 CHECK(receipts.CountItem(ItemId::PineTar)==1 && receipts.fruitTrees[2].tapped);
 return Finish("sap_timing");
}
