#include "World.hpp"
#include <cmath>
#include <iostream>
using namespace tide;
int checks=0,failures=0;
void check(bool ok,const char* what){++checks;if(!ok){++failures;std::cerr<<"JOINT_NATIVE_FAIL "<<what<<"\n";}}
World ocean(int seed){World w;w.Init(seed);w.scene=Scene::Overworld;w.player=FishSpotPlace().pos;w.clock.minute=600;w.forecast.weather=Weather::Clear;return w;}
int catch_with_hook(int seed,ItemId hook){World w=ocean(seed);if(hook!=ItemId::None)w.AddItem(hook,1,w.AbsDay());auto started=w.TryBeginFishing(0);if(!started.ok)return -1;const auto id=w.fishingSession.id;for(int i=0;i<4000&&w.fishGameProg<.55f;++i){float gap=w.fishPos-w.fishGameBar;auto step=w.StepFishing(id,std::fabs(gap)<.02f?0:gap>0?1:-1,1.f/60.f);if(!step.ok)return -1;}const auto result=w.ConfirmFishing(id);if(!result.ok||result.code!=FishingCode::Caught)return -1;return int(w.lastFishQuality);}
int main(){
 for(auto phase:{FishingPhase::Active,FishingPhase::Paused}){World w;w.Init(1);w.AdvanceTo(600,4);w.player=TravelCartPlace().pos;w.fishGameId=-1;w.fishingSession.phase=phase;auto before=w.inv;auto money=w.money;check(w.BuyFishingSupply(0,1)==FishingSupplyCode::Busy,"phase-only active and paused block purchase");check(w.money==money&&w.inv[0].count==before[0].count,"phase refusal preserves state");}
 for(auto hook:{ItemId::HookBarbed,ItemId::HookQuality}){bool found=false;for(int seed=1;seed<=512&&!found;++seed){World base=ocean(seed);World hooked=base;hooked.AddItem(hook,1,hooked.AbsDay());if(base.RollQuality(false,false,0)==hooked.RollQuality(false,hook==ItemId::HookQuality,hook==ItemId::HookBarbed?2:0))continue;const int without=catch_with_hook(seed,ItemId::None),with=catch_with_hook(seed,hook);if(without<0||with<0)continue;check(with>without,"real earned catch quality reflects passive hook");std::cout<<"HOOK_EFFECT id="<<int(hook)<<" seed="<<seed<<" without="<<without<<" with="<<with<<"\n";found=true;}check(found,"deterministic counterfactual found");}
 std::cout<<"JOINT_NATIVE checks="<<checks<<" failures="<<failures<<"\n";return failures?1:0;
}
