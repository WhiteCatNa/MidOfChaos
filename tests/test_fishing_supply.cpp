#include "World.hpp"
#include <climits>
#include <cstdint>
#include <iostream>
using namespace tide;
static int checks=0, failures=0;
static void check(bool ok,const char* label){++checks;if(!ok){++failures;std::cerr<<"SUPPLY_FAIL "<<label<<"\n";}}
static bool same_inv(const World& a,const World& b){for(int i=0;i<kInvSlots;++i){const auto& x=a.inv[i];const auto& y=b.inv[i];if(x.id!=y.id||x.count!=y.count||x.day!=y.day||x.quality!=y.quality)return false;}return true;}
static void reject(World& w,int64_t id,int64_t rev,FishingSupplyCode expected,const char* label){auto old=w;auto got=w.BuyFishingSupply(id,rev);check(got==expected,label);check(w.money==old.money&&same_inv(w,old),"failure preserves money and inventory");}
int main(int argc,char** argv){
 World w;w.Init(20261106);w.AdvanceTo(600,4);w.player=TravelCartPlace().pos;
 check(IsTravelCartDay(w.clock.day),"natural cart day");check(w.Query(w.player,true).kind==InteractKind::TravelCart,"cart selected");
 FishingSupplyOffer o{};check(World::FishingSupplyOfferFor(0,&o)&&o.item==ItemId::HookBarbed&&o.price==40,"barbed offer");check(World::FishingSupplyOfferFor(1,&o)&&o.item==ItemId::HookQuality&&o.price==80,"quality offer");check(World::FishingSupplyOfferFor(2,&o)&&o.item==ItemId::Bait&&o.price==6,"bait offer");reject(w,0,1,FishingSupplyCode::StaleRevision,"old catalogue revision");
 reject(w,-1,kFishingSupplyRevision,FishingSupplyCode::InvalidOffer,"negative offer");reject(w,INT64_MAX,kFishingSupplyRevision,FishingSupplyCode::InvalidOffer,"wide offer");reject(w,0,INT64_MAX,FishingSupplyCode::StaleRevision,"stale revision");
 {World x=w;x.scene=Scene::Home;reject(x,0,kFishingSupplyRevision,FishingSupplyCode::InvalidContext,"wrong scene");}
 {World x=w;x.clock.day++;reject(x,0,kFishingSupplyRevision,FishingSupplyCode::InvalidContext,"wrong day");}
 {World x=w;x.player={0,0};reject(x,0,kFishingSupplyRevision,FishingSupplyCode::InvalidContext,"remote");}
 {World x=w;x.fishGameId=0;reject(x,0,kFishingSupplyRevision,FishingSupplyCode::Busy,"fishing busy");}
 {World x=w;x.money=39;reject(x,0,kFishingSupplyRevision,FishingSupplyCode::InsufficientFunds,"insufficient money");}
 {World x=w;for(auto& s:x.inv)s={ItemId::Wood,1,x.AbsDay(),0};reject(x,0,kFishingSupplyRevision,FishingSupplyCode::InventoryFull,"full bag");}
 {World x=w;for(auto& s:x.inv)s={ItemId::Wood,1,x.AbsDay(),0};x.inv[0]={ItemId::HookBarbed,INT_MAX,x.AbsDay(),0};reject(x,0,kFishingSupplyRevision,FishingSupplyCode::InventoryFull,"overflow stack");}
 {World x=w;for(auto& s:x.inv)s={ItemId::Wood,1,x.AbsDay(),0};x.inv[0]={ItemId::HookBarbed,4,x.AbsDay()-1,0};check(x.BuyFishingSupply(0,kFishingSupplyRevision)==FishingSupplyCode::Purchased&&x.inv[0].count==5&&x.money==46,"full bag existing stack succeeds");}
 check(w.BuyFishingSupply(0,kFishingSupplyRevision)==FishingSupplyCode::Purchased&&w.money==46&&w.CountItem(ItemId::HookBarbed)==1,"buy first hook");reject(w,1,kFishingSupplyRevision,FishingSupplyCode::InsufficientFunds,"second hook funds");
 w.money=80;check(w.BuyFishingSupply(1,kFishingSupplyRevision)==FishingSupplyCode::Purchased&&w.money==0&&w.CountItem(ItemId::HookQuality)==1,"buy exact balance");
 if(argc==2){check(w.Save(argv[1]),"save");World read;read.Init(1);check(read.Load(argv[1]),"load");check(read.money==w.money&&same_inv(read,w),"save roundtrip");}
 std::cout<<"FISHING_SUPPLY_NATIVE checks="<<checks<<" failures="<<failures<<"\n";return failures?1:0;
}
