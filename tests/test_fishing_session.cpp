#include "World.hpp"
#include "Catalog.hpp"
#include "test_paths.hpp"
#include <cmath>
#include <limits>
#include <cstdio>
using namespace tide;
namespace tide { bool FishAvailable(const FishDef&, Season, float, Weather, FishSpotKind); }
int checks=0, failures=0;
#define CHECK(c) do { ++checks; if(!(c)) { ++failures; std::printf("FISHING_FAIL line=%d %s\n",__LINE__,#c); } } while(false)
void calendar_matrix(){
  for(int i=0;i<FishSpeciesCount();++i){
    const FishDef f=FishOf(i);
    for(int season=0;season<4;++season)for(int weather=0;weather<5;++weather){
      for(int minute:{0,119,120,121,359,360,659,660,1079,1080,1439}){
        Clock c;c.day=1+season*kDaysPerSeason;c.minute=float(minute);
        bool hour=false;for(int offset:{0,1440})if(minute+offset>=f.t0 && minute+offset<=f.t1)hour=true;
        const bool expected=hour && (f.anySeason || int(f.season)==season) &&
          (!f.weatherMask || (f.weatherMask&(1<<weather))!=0);
        CHECK(FishAvailable(i,c,static_cast<Weather>(weather),f.spot)==expected);
        CHECK(FishAvailable(f,static_cast<Season>(season),float(minute),static_cast<Weather>(weather),f.spot)==expected);
      }
    }
  }
}
void reward_batch_capacity(){
  bool exercised=false;
  for(int seed=1;seed<=2000 && !exercised;++seed){
    World before;before.Init(seed);before.scene=Scene::Overworld;before.player=FishSpotPlace().pos;
    before.clock.minute=600;before.forecast.weather=Weather::Clear;before.inv={};
    before.inv[0]={ItemId::Bait,2,before.AbsDay(),0};before.fishGameId=before.PickFishIndex();
    if(before.fishGameId<0 || FishIsLegend(before.fishGameId))continue;
    World roomy=before;std::string message;if(!roomy.TryCatchFish(&message))continue;
    if(!roomy.lastFishTreasure || !roomy.lastFishTrash)continue;
    exercised=true;
    for(auto& slot:before.inv)slot={ItemId::Wood,999,before.AbsDay(),0};
    before.inv[0]={ItemId::Bait,2,before.AbsDay(),0};before.inv[22]={};before.inv[23]={};
    before.lastFish=ItemId::Clam;before.lastFishQuality=3;before.lastFishTreasure=false;before.lastFishTrash=false;
    const World original=before;
    CHECK(!before.TryCatchFish(&message));
    CHECK(before.lastFish==original.lastFish && before.lastFishQuality==original.lastFishQuality &&
      before.lastFishTreasure==original.lastFishTreasure && before.lastFishTrash==original.lastFishTrash);
    CHECK(before.legendCaught==original.legendCaught && before.skillXp==original.skillXp && before.achBits==original.achBits);
    for(size_t i=0;i<before.inv.size();++i)CHECK(before.inv[i].id==original.inv[i].id && before.inv[i].count==original.inv[i].count && before.inv[i].quality==original.inv[i].quality && before.inv[i].day==original.inv[i].day);
  }
  CHECK(exercised);
}
World ocean(uint64_t seed=123){World w;w.Init(seed);w.scene=Scene::Overworld;w.player=FishSpotPlace().pos;w.clock.minute=600;w.forecast.weather=Weather::Clear;return w;}
void session_transitions(){
  World home=ocean();home.scene=Scene::Home;const float homeStamina=home.stamina;
  CHECK(home.TryBeginFishing(0).code==FishingCode::NotAtSpot);CHECK(home.stamina==homeStamina && home.fishGameId==-1);
  World w=ocean();w.stamina=0;CHECK(w.TryBeginFishing(0).code==FishingCode::Exhausted);CHECK(w.fishGameId==-1);
  w.stamina=1;CHECK(w.TryBeginFishing(0).ok);CHECK(w.stamina==0);const auto id=w.fishingSession.id;
  CHECK(w.TryBeginFishing(0).code==FishingCode::Busy);const auto xp=w.skillXp;const int bait=w.CountItem(ItemId::Bait);
  const float minute=w.clock.minute;
  CHECK(w.StepFishing(id+1,0,.05f).code==FishingCode::StaleSession);CHECK(w.clock.minute==minute);
  CHECK(w.StepFishing(id,2,.05f).code==FishingCode::InvalidArgument);CHECK(w.clock.minute==minute);
  CHECK(w.StepFishing(id,0,std::numeric_limits<float>::quiet_NaN()).code==FishingCode::InvalidArgument);CHECK(w.clock.minute==minute);
  for(float dt:{0.f,-.01f,.051f,std::numeric_limits<float>::infinity()}) {
    CHECK(w.StepFishing(id,0,dt).code==FishingCode::InvalidArgument);CHECK(w.clock.minute==minute);
  }
  CHECK(w.StepFishing(id,0,.05f).ok);CHECK(std::fabs((w.clock.minute-minute)-.05f*kGameMinutesPerRealSecond)<.001f);
  const float progress=w.fishGameProg,pausedMinute=w.clock.minute;
  CHECK(w.PauseFishing(id).code==FishingCode::Paused);CHECK(w.StepFishing(id,1,.05f).code==FishingCode::Paused);
  CHECK(w.clock.minute==pausedMinute && w.fishGameProg==progress);
  CHECK(w.ResumeFishing(id).ok);CHECK(w.ConfirmFishing(id).code==FishingCode::Escaped);
  CHECK(w.skillXp==xp && w.CountItem(ItemId::Bait)==bait && w.stamina==0);
  CHECK(w.ConfirmFishing(id).replayed && w.fishGameId==-1);
  w=ocean();CHECK(w.TryBeginFishing(0).ok);const auto active=w.fishingSession.id;w.player.x+=20;
  CHECK(w.StepFishing(active,0,.05f).code==FishingCode::ConditionsChanged);
}
void manual_earned(){
  World w=ocean();const int legend=LegendFishIndex(0);bool found=false;
  for(int seed=1;seed<=512 && !found;++seed){w=ocean(seed);w.clock.day=85;w.clock.minute=1260;w.forecast.weather=Weather::Rain;found=w.PickFishIndex()==legend;}
  CHECK(found);CHECK(!w.SimulateFishGame(legend,0,0,1));w.StartFishGame();CHECK(w.fishGameId==legend);
  const auto id=w.fishingSession.id;FishingResult result;
  int steps=0;while(w.fishGameId>=0 && steps++<4000){float gap=w.fishPos-w.fishGameBar;result=w.StepFishing(id,std::fabs(gap)<.02f?0:gap>0?1:-1,1.f/60.f);}
  CHECK(steps>1 && steps<4000);CHECK(result.ok && result.code==FishingCode::Caught && !result.awards.empty());
  CHECK(w.CountItem(FishItem(legend))==1 && (w.legendCaught&1u));CHECK(w.skillXp[int(SkillId::Fishing)]==40);
  const int count=w.CountItem(FishItem(legend));CHECK(w.StepFishing(id,0,.05f).replayed);CHECK(w.CountItem(FishItem(legend))==count);
}
void capacity_details(){
  World seedWorld=ocean();bool found=false;
  for(int seed=1;seed<=512 && !found;++seed){seedWorld=ocean(seed);seedWorld.fishGameId=seedWorld.PickFishIndex();if(seedWorld.fishGameId<0||FishIsLegend(seedWorld.fishGameId))continue;World ref=seedWorld;found=ref.TryCatchFish(nullptr)&&!ref.lastFishTreasure&&!ref.lastFishTrash;}
  CHECK(found);World roomy=seedWorld;CHECK(roomy.TryCatchFish(nullptr));
  World one=seedWorld;for(auto& slot:one.inv)slot={ItemId::Wood,999,one.AbsDay(),0};one.inv[0]={ItemId::Bait,1,one.AbsDay(),0};
  CHECK(one.TryCatchFish(nullptr));CHECK(one.CountItem(ItemId::Bait)==0 && one.CountItem(roomy.lastFish)==1);
  World two=seedWorld;for(auto& slot:two.inv)slot={ItemId::Wood,999,two.AbsDay(),0};two.inv[0]={ItemId::Bait,2,two.AbsDay(),0};
  CHECK(!two.TryCatchFish(nullptr));CHECK(two.CountItem(ItemId::Bait)==2 && two.CountItem(roomy.lastFish)==0);
  World stack=seedWorld;for(auto& slot:stack.inv)slot={ItemId::Wood,999,stack.AbsDay(),0};stack.inv[0]={ItemId::Bait,2,stack.AbsDay(),0};stack.inv[23]={roomy.lastFish,998,stack.AbsDay(),roomy.lastFishQuality};
  CHECK(stack.TryCatchFish(nullptr));CHECK(stack.CountItem(roomy.lastFish)==999 && stack.CountItem(ItemId::Bait)==1);
}
void conditions_and_no_fish(){
  World no=ocean();no.scene=Scene::Desert;no.player={80,50};no.clock.day=85;no.clock.minute=0;no.forecast.weather=Weather::Cloudy;
  const float stamina=no.stamina;CHECK(no.TryBeginFishing(6).code==FishingCode::NoFish);CHECK(no.stamina==stamina && no.fishGameId==-1);
  World w;bool found=false;
  for(int seed=1;seed<=512 && !found;++seed){w=ocean(seed);w.clock.minute=660.99f;found=w.PickFishIndex()==3;}
  CHECK(found);CHECK(w.TryBeginFishing(0).ok);const int bait=w.CountItem(ItemId::Bait);const auto xp=w.skillXp;const float paid=w.stamina;
  CHECK(w.StepFishing(w.fishingSession.id,0,.05f).code==FishingCode::ConditionsChanged);
  CHECK(w.CountItem(ItemId::Bait)==bait && w.skillXp==xp && w.stamina==paid && w.fishGameId==-1);
}
void manual_confirmation(){
  World w=ocean();CHECK(w.TryBeginFishing(0).ok);const auto first=w.fishingSession.id;
  int steps=0;while(w.fishGameProg<.55f && steps++<4000){const float gap=w.fishPos-w.fishGameBar;w.StepFishing(first,std::fabs(gap)<.02f?0:gap>0?1:-1,1.f/60.f);}
  CHECK(steps>1 && steps<4000 && w.fishGameProg<1);
  const auto result=w.ConfirmFishing(first);CHECK(result.ok && result.code==FishingCode::Caught);
  CHECK(w.TryBeginFishing(0).ok);CHECK(w.fishingSession.id!=first);
  const float progress=w.fishGameProg,minute=w.clock.minute;
  CHECK(w.ConfirmFishing(first).code==FishingCode::StaleSession);CHECK(w.fishGameProg==progress && w.clock.minute==minute);
}
void saved_progress(){
  World w=ocean();CHECK(w.TryBeginFishing(0).ok);const auto id=w.fishingSession.id;
  for(int i=0;i<8;++i)w.StepFishing(id,0,.05f);
  const auto path=tide_test::SavePath("fishing");CHECK(w.Save(path));World loaded;CHECK(loaded.Load(path));std::remove(path.c_str());
  CHECK(loaded.fishGameId==w.fishGameId && loaded.fishGameBar==w.fishGameBar && std::fabs(loaded.fishGameProg-w.fishGameProg)<.00001f && std::fabs(loaded.fishPos-w.fishPos)<.00001f);
  const float stamina=loaded.stamina;const auto xp=loaded.skillXp;CHECK(loaded.RecoverFishing().code==FishingCode::Restored);
  CHECK(loaded.fishingSession.phase==FishingPhase::Paused && loaded.stamina==stamina && loaded.skillXp==xp);
  loaded.fishGameProg=1;CHECK(loaded.RecoverFishing().code==FishingCode::RecoveryCancelled);CHECK(loaded.fishGameId==-1 && loaded.skillXp==xp);
}
int main(){
  session_transitions(); manual_earned(); manual_confirmation(); saved_progress(); capacity_details(); conditions_and_no_fish();
  reward_batch_capacity();
  calendar_matrix();
  const int legend=LegendFishIndex(0); const FishDef definition=FishOf(legend);
  Clock clock;clock.day=85;clock.minute=60;
  CHECK(FishAvailable(legend,clock,Weather::Rain,FishSpotKind::Ocean));
  CHECK(FishAvailable(definition,Season::Winter,60,Weather::Rain,FishSpotKind::Ocean));
  clock.minute=120; CHECK(FishAvailable(legend,clock,Weather::Rain,FishSpotKind::Ocean));
  clock.minute=121; CHECK(!FishAvailable(legend,clock,Weather::Rain,FishSpotKind::Ocean));
  World w;w.Init(123);w.clock.minute=600;w.forecast.weather=Weather::Clear;
  w.scene=Scene::Overworld;w.player=FishSpotPlace().pos;
  const int pick=w.PickFishIndex(); CHECK(pick>=0 && !FishIsLegend(pick));
  for(auto& slot:w.inv)slot={ItemId::Wood,999,w.AbsDay(),0};
  w.inv.back()={ItemId::Bait,2,w.AbsDay(),0}; w.fishGameId=pick;
  const auto previous=w.inv; const ItemId last=w.lastFish; const auto xp=w.skillXp;
  std::string message; CHECK(!w.TryCatchFish(&message));
  CHECK(w.lastFish==last); CHECK(w.skillXp==xp);
  for(size_t i=0;i<w.inv.size();++i)CHECK(w.inv[i].id==previous[i].id && w.inv[i].count==previous[i].count && w.inv[i].quality==previous[i].quality && w.inv[i].day==previous[i].day);
  std::printf("FISHING_SESSION_RESULT checks=%d failures=%d\n",checks,failures);return failures?1:0;
}
