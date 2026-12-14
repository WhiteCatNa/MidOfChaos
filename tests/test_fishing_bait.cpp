#include "World.hpp"
#include "Catalog.hpp"
#include "test_paths.hpp"
#include <cmath>
#include <cstdio>
#include <fstream>
#include <sstream>
using namespace tide;
namespace {
int checks=0, failures=0;
#define CHECK(c) do { ++checks; if(!(c)) { ++failures; std::printf("FISHING_BAIT_FAIL line=%d %s\n",__LINE__,#c); } } while(false)
bool near(float a,float b){return std::fabs(a-b)<.000002f;}
World ocean(int slot,int seed=123){
  World w;w.Init(seed);w.player=FishSpotPlace().pos;w.clock.minute=600;
  w.forecast.weather=Weather::Clear;w.inv={};
  w.inv[0]={ItemId::Bait,3,w.AbsDay(),0};
  w.inv[1]={ItemId::BaitDeluxe,3,w.AbsDay(),0};
  w.inv[2]={ItemId::Wood,2,w.AbsDay(),0};w.hotbarSel=slot;return w;
}
void same_rewards(const World& a,const World& b){
  CHECK(a.money==b.money && a.skillXp==b.skillXp && a.legendCaught==b.legendCaught && a.achBits==b.achBits);
  CHECK(a.lastFish==b.lastFish && a.lastFishQuality==b.lastFishQuality &&
      a.lastFishTreasure==b.lastFishTreasure && a.lastFishTrash==b.lastFishTrash);
  for(size_t i=0;i<a.inv.size();++i)CHECK(a.inv[i].id==b.inv[i].id && a.inv[i].count==b.inv[i].count &&
      a.inv[i].day==b.inv[i].day && a.inv[i].quality==b.inv[i].quality);
}
// Controlled native state tests isolate a single definite miss/hit. They do
// not claim the same RNG trajectory across modes or a human success rate.
void exact_rates(){
  for(int slot:{2,0,1}){
    World w=ocean(slot);CHECK(w.TryBeginFishing(0).ok);
    const float loss=slot==0?.12f:slot==1?.06f:.18f;
    w.fishGameProg=.5f;w.fishGameBar=.05f;w.fishPos=.95f;
    const World before=w;
    CHECK(w.StepFishing(w.fishingSession.id,0,.05f).code==FishingCode::Active);
    CHECK(near(w.fishGameProg,.5f-loss*.05f));same_rewards(before,w);
    w.fishGameProg=.001f;w.fishGameBar=.05f;w.fishPos=.95f;
    CHECK(w.StepFishing(w.fishingSession.id,0,.05f).ok);CHECK(w.fishGameProg==0);
    w.fishGameProg=.25f;w.fishGameBar=w.fishPos=.5f;
    CHECK(w.StepFishing(w.fishingSession.id,0,.05f).ok);CHECK(near(w.fishGameProg,.25f+.45f*.05f));
  }
}
FishingResult follow_and_confirm(World& w){
  const auto id=w.fishingSession.id;int steps=0;
  while(w.fishGameId>=0 && w.fishGameProg<.55f && steps++<4000){
    const float gap=w.fishPos-w.fishGameBar;
    w.StepFishing(id,std::fabs(gap)<.02f?0:gap>0?1:-1,1.f/60.f);
  }
  CHECK(steps>1 && steps<4000 && w.fishGameProg>=.55f && w.fishGameProg<1);
  return w.ConfirmFishing(id);
}
// Hooks are passive. The receipt, the numerical loss and the text must
// agree even when the only hook breaks and the next cast changes.
void passive_hooks() {
  for (int slot : {0,1,2}) {
    World w=ocean(slot);
    CHECK(w.AddItem(ItemId::HookBarbed,1,w.AbsDay())==1);
    const int points=slot==0?16:slot==1?10:22;
    const std::string text="每秒回退"+std::to_string(points)+"个百分点";
    CHECK(std::string(w.PreparedFishingBaitEffectText()).find(text)!=std::string::npos);
    CHECK(w.TryBeginFishing(0).ok);
    CHECK(std::string(w.FishingBaitEffectText()).find(text)!=std::string::npos);
    CHECK(near(w.FishingProgressLossRate(),points/100.f));
    w.fishGameProg=.5f;w.fishGameBar=.05f;w.fishPos=.95f;
    CHECK(w.StepFishing(w.fishingSession.id,0,.05f).ok);
    CHECK(near(w.fishGameProg,.5f-.05f*points/100.f));
    CHECK(w.CancelFishing(w.fishingSession.id).ok);
    CHECK(w.CountItem(ItemId::HookBarbed)==1);
  }
  for (bool both : {false,true}) {
    bool broke=false,retained=false;
    for (int seed=1;seed<=128 && !(broke && retained);++seed) {
      World w=ocean(0,seed);
      CHECK(w.AddItem(ItemId::HookBarbed,1,w.AbsDay())==1);
      if (both) CHECK(w.AddItem(ItemId::HookQuality,1,w.AbsDay())==1);
      const auto expected=both?ItemId::HookQuality:ItemId::HookBarbed;
      CHECK(w.TryBeginFishing(0).ok);
      const auto id=w.fishingSession.id;
      const std::string effect=w.FishingBaitEffectText();
      CHECK(near(w.FishingProgressLossRate(),both?.12f:.16f));
      const auto landed=follow_and_confirm(w);
      CHECK(landed.ok && landed.hookUsed==expected);
      CHECK(landed.hookRemaining==w.CountItem(expected));
      CHECK(landed.hookBroke==(landed.hookRemaining==0));
      if (both) CHECK(w.CountItem(ItemId::HookBarbed)==1);
      CHECK(w.FishingBaitEffectText()==effect);
      CHECK(near(w.FishingProgressLossRate(),both?.12f:.16f));
      CHECK((effect!=w.PreparedFishingBaitEffectText())==landed.hookBroke);
      broke|=landed.hookBroke;
      retained|=!landed.hookBroke;
      // A replay must describe the original settlement, even after restocking.
      CHECK(w.AddItem(expected,1,w.AbsDay())==1);
      const auto replay=w.ConfirmFishing(id);
      CHECK(replay.replayed && replay.hookUsed==expected && replay.hookBroke==landed.hookBroke);
      CHECK(replay.hookRemaining==landed.hookRemaining);
      CHECK(w.CountItem(expected)==landed.hookRemaining+1);
    }
    CHECK(broke && retained);
  }
}
void real_tracking_selection(){
  for(int slot:{2,0,1}){
    World w=ocean(slot);CHECK(w.TryBeginFishing(0).ok);const auto id=w.fishingSession.id;
    CHECK(w.stamina==kStaminaMax-8);const auto result=follow_and_confirm(w);
    CHECK(result.ok && result.code==FishingCode::Caught && !result.awards.empty());
    CHECK(result.baitCost==(slot==2?0:1));
    CHECK(w.CountItem(ItemId::Bait)==(slot==0?2:3));
    CHECK(w.CountItem(ItemId::BaitDeluxe)==(slot==1?2:3));
    const World once=w;CHECK(w.ConfirmFishing(id).replayed);same_rewards(once,w);
  }
}
void no_catch_no_charge(){
  for(int slot:{2,0,1})for(int mode=0;mode<3;++mode){
    World w=ocean(slot);CHECK(w.TryBeginFishing(0).ok);const World paid=w;
    FishingResult result;
    if(mode==0)result=w.CancelFishing(w.fishingSession.id);
    else if(mode==1)result=w.ConfirmFishing(w.fishingSession.id);
    else{w.scene=Scene::Home;const World changed=w;result=w.StepFishing(w.fishingSession.id,0,.05f);
      CHECK(result.code==FishingCode::ConditionsChanged);
      same_rewards(changed,w);continue;}
    CHECK(result.code==(mode==0?FishingCode::Cancelled:FishingCode::Escaped));
    CHECK(result.baitCost==0 && result.xpDelta==0 && result.awards.empty());
    CHECK(w.stamina==paid.stamina);same_rewards(paid,w);
  }
}
void changed_configuration(){
  for(int slot:{2,0,1})for(int command=0;command<3;++command){
    World w=ocean(slot);CHECK(w.TryBeginFishing(0).ok);
    if(command==0)w.hotbarSel=(slot+1)%3;
    else if(command==1)w.inv[size_t(slot)].count=0;
    else w.inv[size_t(slot)].id=ItemId::Stone;
    const World changed=w;const float minute=w.clock.minute;
    auto result=w.StepFishing(w.fishingSession.id,0,.05f);
    CHECK(result.code==FishingCode::ConditionsChanged && w.fishGameId==-1);
    CHECK(w.clock.minute==minute);same_rewards(changed,w);
  }
}
void capacity(){
  int seed=1;bool found=false;
  for(;seed<=1024 && !found;++seed){World reference=ocean(0,seed);reference.TryBeginFishing(0);
    auto result=follow_and_confirm(reference);found=result.ok && result.awards.size()==1;}
  CHECK(found);--seed;
  for(int count:{1,2}){
    World w=ocean(0,seed);for(auto& s:w.inv)s={ItemId::Wood,999,w.AbsDay(),0};
    w.inv[0]={ItemId::Bait,count,w.AbsDay(),0};w.inv[1]={ItemId::BaitDeluxe,3,w.AbsDay(),0};
    CHECK(w.TryBeginFishing(0).ok);const World before=w;auto result=follow_and_confirm(w);
    if(count==1){CHECK(result.ok && result.baitCost==1);CHECK(w.CountItem(ItemId::Bait)==0 && w.CountItem(ItemId::BaitDeluxe)==3);}
    else{CHECK(result.code==FishingCode::InventoryFull && result.baitCost==0);same_rewards(before,w);}
  }
  bool extra=false;
  for(int candidate=1;candidate<=1024 && !extra;++candidate){
    World reference=ocean(0,candidate);reference.TryBeginFishing(0);const auto result=follow_and_confirm(reference);
    if(!result.ok || result.awards.size()!=3)continue;
    extra=true;World w=ocean(0,candidate);for(auto& s:w.inv)s={ItemId::Wood,999,w.AbsDay(),0};
    w.inv[0]={ItemId::Bait,2,w.AbsDay(),0};w.inv[1]={ItemId::BaitDeluxe,3,w.AbsDay(),0};w.inv[22]={};w.inv[23]={};
    CHECK(w.TryBeginFishing(0).ok);const World before=w;const auto failed=follow_and_confirm(w);
    CHECK(failed.code==FishingCode::InventoryFull && failed.baitCost==0 && failed.awards.empty());same_rewards(before,w);
  }
  CHECK(extra);
}
World split_bait(bool deluxe,int seed,int selectedCount,bool full){
  World w=ocean(5,seed);w.inv={};
  if(full)for(auto& slot:w.inv)slot={ItemId::Wood,999,w.AbsDay(),0};
  w.inv[0]={ItemId::Bait,4,w.AbsDay(),0};
  w.inv[1]={ItemId::BaitDeluxe,4,w.AbsDay(),0};
  w.inv[5]={deluxe?ItemId::BaitDeluxe:ItemId::Bait,selectedCount,w.AbsDay(),0};
  return w;
}
void selected_stack_capacity(){
  for(bool deluxe:{false,true}){
    int singleSeed=0,extraSeed=0;
    for(int seed=1;seed<=1024 && (!singleSeed || !extraSeed);++seed){
      World reference=split_bait(deluxe,seed,1,false);CHECK(reference.TryBeginFishing(0).ok);
      const auto result=follow_and_confirm(reference);
      if(result.ok && result.awards.size()==1 && !singleSeed)singleSeed=seed;
      if(result.ok && result.awards.size()>1 && !extraSeed)extraSeed=seed;
    }
    CHECK(singleSeed>0 && extraSeed>0);
    for(int selectedCount:{1,2}){
      World w=split_bait(deluxe,singleSeed,selectedCount,true);CHECK(w.TryBeginFishing(0).ok);
      CHECK(w.FishingBaitSlot()==5 && w.FishingBaitRemaining()==selectedCount);
      const World before=w;const auto result=follow_and_confirm(w);
      if(selectedCount==1){
        CHECK(result.ok && result.code==FishingCode::Caught && result.baitCost==1 && result.awards.size()==1);
        CHECK(w.inv[0].id==before.inv[0].id && w.inv[0].count==4 && w.inv[1].id==before.inv[1].id && w.inv[1].count==4);
        CHECK(!result.awards.empty() && w.inv[5].id==result.awards.front().item && w.inv[5].count==1);
        CHECK(w.FishingBaitRemaining()==0 && w.fishingSession.baitSlotCount==1);
      }else{
        CHECK(result.code==FishingCode::InventoryFull && result.baitCost==0 && result.awards.empty());same_rewards(before,w);
        CHECK(w.FishingBaitRemaining()==2);
      }
    }
    // Even with space available, use the selected second stack, not the
    // earlier same-kind stack. Clear the last selected item with InvSlot{}.
    World roomy=split_bait(deluxe,singleSeed,1,false);CHECK(roomy.TryBeginFishing(0).ok);
    const auto caught=follow_and_confirm(roomy);CHECK(caught.ok && caught.baitCost==1);
    CHECK(roomy.inv[0].count==4 && roomy.inv[1].count==4);
    CHECK(roomy.inv[5].id==ItemId::None && roomy.inv[5].count==0 && roomy.inv[5].day==0 && roomy.inv[5].quality==0);
    CHECK(roomy.FishingBaitRemaining()==0 && roomy.FishingBaitSlot()==5);
    roomy.inv[5]={ItemId::Stone,9,roomy.AbsDay(),0};CHECK(roomy.FishingBaitRemaining()==0);
    // One selected bait frees only one slot. If fish plus extra awards need
    // more, the whole catch (including both bait stacks and XP) rolls back.
    World extras=split_bait(deluxe,extraSeed,1,true);CHECK(extras.TryBeginFishing(0).ok);
    const World before=extras;const auto failed=follow_and_confirm(extras);
    CHECK(failed.code==FishingCode::InventoryFull && failed.baitCost==0 && failed.awards.empty());same_rewards(before,extras);
    CHECK(extras.FishingBaitRemaining()==1);
  }
}
void save_and_restore(){
  for(int slot:{2,0,1}){
    World w=ocean(slot);CHECK(w.TryBeginFishing(0).ok);
    for(int n=0;n<4;++n)CHECK(w.StepFishing(w.fishingSession.id,0,.05f).ok);
    const auto path=tide_test::SavePath(("fishing_bait_"+std::to_string(slot)).c_str());CHECK(w.Save(path));
    World loaded;CHECK(loaded.Load(path));std::remove(path.c_str());const World before=loaded;
    CHECK(loaded.RecoverFishing().code==FishingCode::Restored);same_rewards(before,loaded);
    CHECK(loaded.stamina==w.stamina && loaded.hotbarSel==slot && near(loaded.fishGameProg,w.fishGameProg));
    CHECK(loaded.ResumeFishing(loaded.fishingSession.id).ok);
    loaded.fishGameProg=.5f;loaded.fishGameBar=.05f;loaded.fishPos=.95f;
    CHECK(loaded.StepFishing(loaded.fishingSession.id,0,.05f).ok);
    CHECK(near(loaded.fishGameProg,.5f-(slot==0?.12f:slot==1?.06f:.18f)*.05f));
    const auto result=follow_and_confirm(loaded);CHECK(result.ok && result.baitCost==(slot==2?0:1));
    CHECK(loaded.CountItem(ItemId::Bait)==(slot==0?2:3) && loaded.CountItem(ItemId::BaitDeluxe)==(slot==1?2:3));
  }
}
void legacy_auto_priority(){
  for(int slot:{2,0,1}){
    World w=ocean(slot);std::string message;CHECK(w.TryCatchFish(&message));
    CHECK(w.CountItem(ItemId::Bait)==3 && w.CountItem(ItemId::BaitDeluxe)==2);
  }
  World w=ocean(0);w.clock.day=85;w.clock.minute=1260;w.forecast.weather=Weather::Rain;
  w.fishGameId=LegendFishIndex(0);CHECK(!w.TryCatchFish(nullptr));
  CHECK(w.CountItem(ItemId::Bait)==3 && w.CountItem(ItemId::BaitDeluxe)==2 && w.skillXp[int(SkillId::Fishing)]==2);
}
std::string saved_bytes(const World& w){
  const auto path=tide_test::SavePath("bait_readonly");CHECK(w.Save(path));
  std::ifstream in(path);std::ostringstream out;out<<in.rdbuf();std::remove(path.c_str());return out.str();
}
void readonly_selection_and_guards(){
  for(int slot:{2,0,1}){
    World w=ocean(slot);const auto kind=slot==0?FishingBaitKind::Standard:slot==1?FishingBaitKind::Deluxe:FishingBaitKind::None;
    CHECK(w.PreparedFishingBait()==kind);CHECK(w.SelectedFishingBait()==kind);
    CHECK(w.TryBeginFishing(0).ok);const auto before=saved_bytes(w);const auto id=w.fishingSession.id;
    CHECK(w.SelectedFishingBait()==kind && w.fishingSession.baitSlot==slot);
    CHECK(w.FishingBaitSlot()==slot && w.FishingBaitRemaining()==(slot==2?0:3));
    CHECK(w.FishingBaitItem()==(slot==0?ItemId::Bait:slot==1?ItemId::BaitDeluxe:ItemId::None));
    CHECK(near(w.FishingProgressLossRate(),slot==0?.12f:slot==1?.06f:.18f));
    const std::string exact=slot==0?"鱼饵：脱离绿条时进度流失更慢，每秒回退12个百分点；成功起网消耗1份。":
      slot==1?"精饵：脱离绿条时进度流失更慢，每秒回退6个百分点；成功起网消耗1份。":
      "无饵也能钓鱼；脱离绿条时每秒回退18个百分点。";
    CHECK(std::string(w.FishingBaitEffectText())==exact);
    CHECK(saved_bytes(w)==before && w.fishingSession.id==id);
    const float half=w.FishingBarHalfWidth();CHECK(near(half,.14f));
    CHECK(w.PauseFishing(id).ok);const auto paused=saved_bytes(w);
    CHECK(w.StepFishing(id,1,.05f).code==FishingCode::Paused);CHECK(saved_bytes(w)==paused);
    CHECK(w.SelectedFishingBait()==kind && std::string(w.FishingBaitEffectText())==exact);
    CHECK(w.ResumeFishing(id).ok);CHECK(w.CancelFishing(id).ok);
    CHECK(w.SelectedFishingBait()==kind); // Terminal DTO reports the actual last cast.
    w.hotbarSel=(slot+1)%3;CHECK(w.PreparedFishingBait()!=kind);CHECK(w.SelectedFishingBait()==kind);
    CHECK(w.TryBeginFishing(0).ok);CHECK(w.SelectedFishingBait()==w.PreparedFishingBait());
  }
  World empty=ocean(0);empty.inv[0].count=0;CHECK(empty.TryBeginFishing(0).ok);
  CHECK(empty.SelectedFishingBait()==FishingBaitKind::None && empty.FishingBaitItem()==ItemId::None);
  CHECK(empty.FishingBaitRemaining()==0);
  World invalid=ocean(0);invalid.hotbarSel=24;const float stamina=invalid.stamina;
  CHECK(invalid.TryBeginFishing(0).code==FishingCode::InvalidArgument && invalid.stamina==stamina);
  CHECK(invalid.FishingBaitSlot()==-1 && invalid.FishingBaitRemaining()==0);
  for(int op=0;op<3;++op){
    World changed=ocean(0);CHECK(changed.TryBeginFishing(0).ok);const auto id=changed.fishingSession.id;
    if(op==2)CHECK(changed.PauseFishing(id).ok);
    changed.hotbarSel=1;const auto before=changed;const float minute=changed.clock.minute;
    const auto result=op==0?changed.StepFishing(id,0,.05f):op==1?changed.ConfirmFishing(id):changed.ResumeFishing(id);
    CHECK(result.code==FishingCode::ConditionsChanged);same_rewards(before,changed);CHECK(changed.clock.minute==minute);
  }
  World tampered=ocean(2);CHECK(tampered.TryBeginFishing(0).ok);
  tampered.fishingSession.baitKind=FishingBaitKind::Deluxe;const World before=tampered;
  CHECK(tampered.StepFishing(tampered.fishingSession.id,0,.05f).code==FishingCode::ConditionsChanged);same_rewards(before,tampered);
}
void save_failure_and_bad_load(){
  for(int slot:{2,0,1}){
    World w=ocean(slot);CHECK(w.TryBeginFishing(0).ok);CHECK(w.PauseFishing(w.fishingSession.id).ok);
    const auto before=saved_bytes(w);const auto id=w.fishingSession.id;const auto kind=w.SelectedFishingBait();
    const auto missing=tide_test::SavePath("bait_missing_directory")+"/slot.txt";
    CHECK(!w.Save(missing));CHECK(saved_bytes(w)==before && w.fishingSession.id==id && w.SelectedFishingBait()==kind);
    const auto bad=tide_test::SavePath("bait_bad_load");{std::ofstream out(bad);out<<"CHAOjian 11\nend\n";}
    CHECK(!w.Load(bad));std::remove(bad.c_str());
    CHECK(saved_bytes(w)==before && w.fishingSession.id==id && w.SelectedFishingBait()==kind && w.fishingSession.phase==FishingPhase::Paused);
    CHECK(w.ResumeFishing(id).ok);const auto result=follow_and_confirm(w);
    CHECK(result.ok && result.baitCost==(slot==2?0:1));
  }
}
}
int main(){passive_hooks();exact_rates();real_tracking_selection();no_catch_no_charge();changed_configuration();capacity();save_and_restore();legacy_auto_priority();
  selected_stack_capacity();
  readonly_selection_and_guards();save_failure_and_bad_load();
  std::printf("FISHING_BAIT_RESULT checks=%d failures=%d\n",checks,failures);return failures?1:0;}
