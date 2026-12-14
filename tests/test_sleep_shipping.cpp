#include "World.hpp"
#include "test_paths.hpp"
#include <cstdio>
#include <fstream>
#include <sstream>
#include <limits>
using namespace tide;
static int checks=0, failures=0;
#define CHECK(c) do { ++checks; if (!(c)) { ++failures; std::printf("SHIPPING_FAIL %d: %s\n",__LINE__,#c); } } while(0)
static World Bed(){ World w;w.Init(1107);w.EnterScene(Scene::Home);w.player=InteriorBed().pos;w.machines.clear();w.inv={};return w; }
static int Cargo(const World& w){ int n=0;for(const auto& s:w.bin)if(s.id!=ItemId::None&&s.count>0)n+=s.count;return n; }
static bool Shipping(const SleepPreview& p){return p.opportunityId.find("shipping:")==0;}
static void Ship(World& w){w.hotbarSel=0;CHECK(w.AddItem(ItemId::Clam,3,w.AbsDay(),2)==3);CHECK(w.TryShipSelected(nullptr));CHECK(Cargo(w)==3&&w.CountItem(ItemId::Clam)==0);}
static std::string Read(const std::string& p){std::ifstream f(p);std::ostringstream out;out<<f.rdbuf();return out.str();}
static std::string Bytes(const World& w){const auto p=tide_test::SavePath("shipping_state");CHECK(w.Save(p));auto s=Read(p);std::remove(p.c_str());return s;}
int main(){
 // Chen can pause on the shipping node during a walk. The centre still
 // accepts goods and the player can step back to speak to Chen.
 {
  World w; w.Init(1107);
  const auto bin = ShippingBinPlace(w.layoutId).pos;
  for (auto& n : w.npcs) n.pos = {-10.f, -10.f};
  w.npcs[0].pos = bin;
  CHECK(w.Query({bin.x + .27f, bin.y + .01f}).kind == InteractKind::ShippingBin);
  CHECK(w.Query({bin.x - 5.f, bin.y}).kind == InteractKind::Npc);
  w.npcs[0].pos.x += 2.f;
  CHECK(w.Query(w.npcs[0].pos).kind == InteractKind::Npc);
 }
 // The book works on an explicit basket slot. A recovery keeps its original
 // quality and freshness, even after saving with the goods still in the bin.
 {
  auto w=Bed(); w.hotbarSel=7;
  const int day=w.AbsDay();
  w.inv[20]={ItemId::Clam,4,day,2};
  CHECK(!w.TryShipSlot(-1,1,nullptr) && !w.TryShipSlot(kInvSlots,1,nullptr));
  CHECK(!w.TryShipSlot(20,0,nullptr) && !w.TryShipSlot(20,5,nullptr));
  CHECK(w.TryShipSlot(20,3,nullptr) && w.inv[20].count==1 && w.hotbarSel==7);
  CHECK(w.PendingBinIncome()==w.ValueOf(ItemId::Clam,0,2)*3);
  const auto path=tide_test::SavePath("shipping_reclaim");
  CHECK(w.Save(path)); World loaded; CHECK(loaded.Load(path)); std::remove(path.c_str());
  CHECK(loaded.TryReclaimBin(0,2,nullptr) && loaded.inv[20].count==3);
  CHECK(loaded.inv[20].day==day && loaded.inv[20].quality==2 && loaded.bin[0].count==1);
  CHECK(!loaded.TryReclaimBin(0,2,nullptr) && !loaded.TryReclaimBin(0,0,nullptr));
  CHECK(!loaded.TryReclaimBin(-1,1,nullptr) && !loaded.TryReclaimBin(kBinSlots,1,nullptr));
  const int expected=loaded.PendingBinIncome(), before=loaded.money;
  CHECK(loaded.TrySleep(0) && loaded.money==before+expected);
  CHECK(loaded.lastBinSettlement.totalItems==1 && loaded.lastBinSettlement.totalEarned==expected);
  CHECK(!loaded.TryReclaimBin(0,1,nullptr) && loaded.PendingBinIncome()==0);
  CHECK(loaded.CountItem(ItemId::Clam)==3 && loaded.hotbarSel==7);
 }
 // A full box still accepts compatible stacks. A full basket either merges
 // the exact catch or leaves both sides untouched, including overflow cases.
 {
  auto w=Bed(); const int day=w.AbsDay();
  w.bin.fill({ItemId::Clam,2,day,2});
  w.inv.fill({ItemId::Clam,2,day+1,2});
  CHECK(!w.TryReclaimBin(0,1,nullptr) && w.bin[0].count==2 && w.inv[0].count==2);
  CHECK(!w.TryShipSlot(0,1,nullptr) && w.inv[0].count==2 && w.bin[0].count==2);
  w.inv[3]={ItemId::Clam,5,day,1};
  CHECK(!w.TryReclaimBin(0,1,nullptr) && !w.TryShipSlot(3,1,nullptr));
  w.inv[3].quality=2;
  CHECK(w.TryReclaimBin(0,2,nullptr) && w.inv[3].count==7 && w.bin[0].count==0);
  CHECK(w.TryShipSlot(3,4,nullptr) && w.inv[3].count==3 && w.bin[1].count==6);
  w.inv[3].count=std::numeric_limits<int>::max();
  CHECK(!w.TryReclaimBin(1,2,nullptr) && w.bin[1].count==6);
  w.inv[4]={ItemId::GoldenClockKit,1,day,0};
  CHECK(!w.TryShipSlot(4,1,nullptr) && w.inv[4].count==1);
  w.bin[0]={ItemId::Milk,2,day,0}; w.inv[1]={ItemId::Milk,4,day+1,0};
  CHECK(w.TryShipSlot(1,4,nullptr) && w.bin[0].count==6);
  w.money=std::numeric_limits<int>::max()-2;
  CHECK(w.PendingBinIncome()==2);
  w.SettleBin();
  CHECK(w.money==std::numeric_limits<int>::max() && w.lastBinSettlement.totalEarned==2);
 }
 // 1. A real deposit operation is required. Inventory alone is not shipping.
 {
  auto w=Bed();CHECK(!Shipping(w.PreviewSleep(0)));CHECK(w.PreviewSleep(0).opportunityId=="rest");
  CHECK(w.AddItem(ItemId::Clam,1,w.AbsDay())==1);CHECK(!Shipping(w.PreviewSleep(0)));
  w.inv={};Ship(w);auto p=w.PreviewSleep(0);CHECK(p.valid&&Shipping(p));
  CHECK(p.opportunityText.find(ItemName(ItemId::Clam))!=std::string::npos);
  CHECK(p.opportunityText.find("这次过夜结账")!=std::string::npos);
  CHECK(p.opportunityText.find('+')==std::string::npos);CHECK(w.TrySleep(0));CHECK(Cargo(w)==0);
  CHECK(!Shipping(w.PreviewSleep(0)));
 }
 // 2. Same-day rests cannot settle. Unknown low tides reveal no hidden target,
 // including through an ID that varies with the unknown wake date.
 {
  auto w=Bed();Ship(w);w.clock.minute=120;auto p=w.PreviewSleep(0);
  CHECK(p.daysAhead==0&&Shipping(p));CHECK(p.opportunityText.find("还没跨日")!=std::string::npos);
  CHECK(w.TrySleep(0));CHECK(Cargo(w)==3);
  w.clock.minute=360;p=w.PreviewSleep(1);CHECK(p.daysAhead==0&&Shipping(p));
  const auto unknown=p.opportunityText, id=p.opportunityId;
  CHECK(unknown.find("跨日后")!=std::string::npos);
  CHECK(unknown.find("这次过夜")==std::string::npos&&unknown.find("还没跨日")==std::string::npos);
  w.clock.minute=1380;p=w.PreviewSleep(1);CHECK(p.daysAhead==1);
  CHECK(p.opportunityText==unknown&&p.opportunityId==id);
  SetFlag(w.flags,Flag::ChenToldTide);p=w.PreviewSleep(1);CHECK(p.daysAhead==1&&Shipping(p));
  CHECK(p.opportunityText.find("这次过夜结账")!=std::string::npos);
  CHECK(w.TrySleep(1));CHECK(Cargo(w)==0);
 }
 // 3. Absolute-day/year boundary and saturated money: clearing is guaranteed,
 // but the preview must not invent an amount or promise a positive net credit.
 {
  auto w=Bed();w.clock={1,kDaysPerYear,600};w.forecast=ForecastForDay(w.seed,1,w.clock.day);Ship(w);
  w.money=std::numeric_limits<int>::max();auto p=w.PreviewSleep(0);
  CHECK(p.wake.year==2&&p.wake.day==1&&p.daysAhead==1&&Shipping(p));
  CHECK(p.opportunityText.find("看看零钱")!=std::string::npos);
  CHECK(p.opportunityText.find('+')==std::string::npos);
  CHECK(w.TrySleep(0));CHECK(Cargo(w)==0&&w.money==std::numeric_limits<int>::max());
  CHECK(!Shipping(w.PreviewSleep(0)));
 }
 // 4. Repeated preview and modern save/load preserve cargo and later RNG.
 {
  auto w=Bed();Ship(w);const auto path=tide_test::SavePath("shipping_roundtrip");CHECK(w.Save(path));
  const auto disk=Read(path), before=Bytes(w);const auto thought=w.thought;const auto toasts=w.toasts.size();
  const auto id=w.PreviewSleep(0).opportunityId;for(int i=0;i<10;++i){CHECK(Shipping(w.PreviewSleep(i%2)));}
  CHECK(Bytes(w)==before&&Read(path)==disk&&w.thought==thought&&w.toasts.size()==toasts);
  World loaded;CHECK(loaded.Load(path));CHECK(Cargo(loaded)==3&&loaded.bin[0].quality==2);
  CHECK(loaded.PreviewSleep(0).opportunityId==id);auto control=loaded;
  for(int i=0;i<6;++i)loaded.PreviewSleep(i%2);
  CHECK(loaded.TrySleep(0)&&control.TrySleep(0));CHECK(Bytes(loaded)==Bytes(control));
  loaded.AdvanceTo(700,1);control.AdvanceTo(700,1);CHECK(Bytes(loaded)==Bytes(control));
  CHECK(loaded.Save(path));World settled;CHECK(settled.Load(path));CHECK(Cargo(settled)==0&&!Shipping(settled.PreviewSleep(0)));
  std::remove(path.c_str());
 }
 // 5. Safety and established concrete investments keep their priority, while
 // actual overnight settlement is still executed by the existing action.
 {
  auto w=Bed();for(int day=2;day<=kDaysPerYear;++day){if(ForecastForDay(w.seed,1,day).weather==Weather::Typhoon){w.clock={1,day-1,600};w.forecast=ForecastForDay(w.seed,1,day-1);break;}}
  Ship(w);auto p=w.PreviewSleep(0);CHECK(p.opportunityId.find("weather:")==0);CHECK(w.TrySleep(0));
  CHECK(w.tide.typhoonSurge&&!w.tide.flatsWalkable&&Cargo(w)==0);
  w=Bed();Ship(w);Machine m;m.kind=MachineKind::Jar;m.output=ItemId::Pickle;m.startDay=w.AbsDay();m.readyDay=w.AbsDay()+1;w.machines.push_back(m);
  CHECK(w.PreviewSleep(0).opportunityId.find("machine:")==0);
 }
 std::printf("sleep_shipping checks=%d failures=%d\n",checks,failures);return failures?1:0;
}
