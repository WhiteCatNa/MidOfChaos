#include "World.hpp"
#include <iostream>
using namespace tide;
static int checks=0, failures=0;
static void check(bool ok,const char* label){++checks;if(!ok){++failures;std::cerr<<"BAIT_CRAFT_FAIL "<<label<<"\n";}}
static bool same_inv(const World& a,const World& b){for(int i=0;i<kInvSlots;++i){const auto& x=a.inv[i];const auto& y=b.inv[i];if(x.id!=y.id||x.count!=y.count||x.day!=y.day||x.quality!=y.quality)return false;}return true;}
int main(){
 int n=0,recipe=-1;auto rs=CraftRecipes(&n);for(int i=0;i<n;++i)if(rs[i].result==ItemId::Bait)recipe=i;
 check(recipe>=0,"bait recipe exists");if(recipe<0)return 1;
 World base;base.Init(42);for(auto& s:base.inv)s={ItemId::Wood,1,base.AbsDay(),0};
 {World w=base;w.inv[0]={ItemId::Sandworm,1,w.AbsDay(),0};std::string m;check(w.TryCraftIndex(recipe,&m)&&w.CountItem(ItemId::Sandworm)==0&&w.CountItem(ItemId::Bait)==1,"last worm releases slot for bait");}
 {World w=base;w.inv[0]={ItemId::Sandworm,2,w.AbsDay(),0};auto old=w;std::string m;check(!w.TryCraftIndex(recipe,&m)&&same_inv(w,old),"full bag rolls back ingredient");}
 {World w=base;w.inv[0]={ItemId::Sandworm,2,w.AbsDay(),0};w.inv[1]={ItemId::Bait,3,w.AbsDay(),0};std::string m;check(w.TryCraftIndex(recipe,&m)&&w.CountItem(ItemId::Sandworm)==1&&w.CountItem(ItemId::Bait)==4,"full bag matching stack succeeds");}
 for(auto phase:{FishingPhase::Active,FishingPhase::Paused}){World w=base;w.inv[0]={ItemId::Sandworm,1,w.AbsDay(),0};w.fishGameId=-1;w.fishingSession.phase=phase;auto old=w;std::string m;check(!w.TryCraftIndex(recipe,&m)&&same_inv(w,old)&&w.clock.minute==old.clock.minute&&w.fishingSession.phase==phase,"active or paused crafting leaves state intact");}
 std::cout<<"BAIT_CRAFT checks="<<checks<<" failures="<<failures<<"\n";return failures?1:0;
}
