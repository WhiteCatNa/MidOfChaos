#include "World.hpp"
#include "Content.hpp"
#include "test_paths.hpp"
#include <cstdio>
#include <algorithm>
#include <climits>
#include <fstream>
#include <iterator>
#include <string>
#include <utility>
using namespace tide;
int checks=0, failures=0;
#define CHECK(x) do { ++checks; if(!(x)) {++failures;std::printf("FAIL line %d: %s\n",__LINE__,#x);} } while(false)
std::string state(const World& w) { const std::string p=tide_test::SavePath("festival_tx"); if(!w.Save(p)) std::abort(); std::ifstream in(p); std::string s((std::istreambuf_iterator<char>(in)),{}); in.close(); std::remove(p.c_str()); return s; }
World setup(int day,int free) { World w; w.Init(123); w.clock.day=day; w.clock.minute=1020; w.scene=Scene::Overworld; w.player=FestivalStallPlace().pos; w.festLootDay=-1; for(auto& slot:w.inv)slot={ItemId::Wood,1,w.AbsDay(),0}; for(int i=0;i<free;++i) w.inv[i]=InvSlot{}; return w; }
std::string claim(World& w) { Interactable it; it.kind=InteractKind::FestivalStall; return w.Act(it,nullptr); }
int main() {
 for (int day : {13,24,39,56,71,72,83,92,99,100,101,109}) {
   for (int space = 0; space < 5; ++space) {
     auto w = setup(day, space);
     auto saved = state(w);
     const int needed = std::max(0, (day == 72 || day == 24 ? 2 : 3) - space);
     CHECK(w.MissingFestivalSlots() == needed);
     CHECK(state(w) == saved);
     std::string message;
     const auto code = w.TryClaimFestival(w.player, &message);
     if (needed) {
       CHECK(code == FestivalClaimCode::InventoryFull);
       CHECK(state(w) == saved);
       CHECK(message.find(std::to_string(needed) + " 格") != std::string::npos);
     } else {
       CHECK(code == FestivalClaimCode::Claimed);
       CHECK(w.MissingFestivalSlots() == 0);
       if (day == 24) CHECK(message.find("潮花 ×2") != std::string::npos);
     }
   }
 }
 {
   auto w = setup(92, 0);
   w.inv[0] = {ItemId::Tea, 3, w.AbsDay()-1, 0};
   w.inv[1] = {ItemId::TideFlower, 1, w.AbsDay(), 2};
   w.inv[2] = {ItemId::Fish, 1, w.AbsDay()-1, 0};
   CHECK(w.MissingFestivalSlots() == 2);
   w.inv[1].quality = 0;
   CHECK(w.MissingFestivalSlots() == 1);
   w.inv[2].day = w.AbsDay();
   CHECK(w.MissingFestivalSlots() == 0);
   CHECK(w.TryClaimFestival(w.player, nullptr) == FestivalClaimCode::Claimed);
 }
 {
   auto w = setup(24, 0);
   w.inv[0] = {ItemId::Tea, 1, w.AbsDay(), 0};
   w.inv[1] = {ItemId::TideFlower, INT_MAX-1, w.AbsDay(), 0};
   auto saved = state(w);
   CHECK(w.TryClaimFestival(w.player, nullptr) == FestivalClaimCode::InventoryFull);
   CHECK(state(w) == saved);
 }

 { auto w=setup(71,0); auto before=state(w); int cash=w.money; claim(w); CHECK(state(w)==before); CHECK(w.money==cash); CHECK(w.festLootDay==-1); CHECK(w.CountItem(ItemId::Keepsake)==0); for(int i=0;i<3;++i) w.inv[i]=InvSlot{}; claim(w); CHECK(w.CountItem(ItemId::Keepsake)==1); CHECK(w.CountItem(ItemId::Tea)==1); CHECK(w.CountItem(ItemId::TideFlower)==1); CHECK(w.money==cash+2); CHECK(w.festLootDay==w.AbsDay()); auto once=state(w); claim(w); CHECK(state(w)==once); }
 { auto w=setup(71,2); auto before=state(w); claim(w); CHECK(state(w)==before); }
 { auto w=setup(71,3); w.money=INT_MAX-1; auto before=state(w); claim(w); CHECK(state(w)==before); }
 { auto w=setup(71,3); w.money=INT_MAX-2; claim(w); CHECK(w.money==INT_MAX); CHECK(w.CountItem(ItemId::Keepsake)==1); }
 { auto w=setup(72,3); w.money=INT_MAX-51; auto before=state(w); claim(w); CHECK(state(w)==before); w.money=INT_MAX-52; claim(w); CHECK(w.money==INT_MAX); CHECK(w.CountItem(ItemId::Tea)==1); }
 { auto w=setup(24,2); claim(w); CHECK(w.CountItem(ItemId::TideFlower)==2); CHECK(w.CountItem(ItemId::Tea)==1); CHECK(w.festLootDay==w.AbsDay()); }
 for(int day:{13,24,39,56,71,72,83,92,99,100,101,109}) { auto w=setup(day,4); int money=w.money; claim(w); CHECK(w.festLootDay==w.AbsDay()); CHECK(HasFlag(w.flags,Flag::FestivalSeen)); CHECK(w.CountItem(ItemId::Tea)==1); CHECK(w.CountItem(ItemId::TideFlower)==(day==24?2:1)); CHECK(w.money==money+(day==72?52:2)); auto once=state(w); claim(w); CHECK(state(w)==once); }
 for (auto x : {std::pair<int,ItemId>{13,ItemId::HatStraw}, {39,ItemId::BoiledClam}, {56,ItemId::TideFoam}, {83,CropHarvestOf(CropId::Pumpkin)}, {92,ItemId::Fish}, {99,ItemId::BaitDeluxe}, {100,ItemId::LavaKettle}, {101,ItemId::SeedAncient}, {109,ItemId::FriedEgg}}) { auto w=setup(x.first,4); claim(w); CHECK(w.CountItem(x.second)==1); }
 { auto w=setup(71,0); w.inv[0]={ItemId::Tea,INT_MAX,w.AbsDay(),0}; auto before=state(w); claim(w); CHECK(state(w)==before); }
 { auto w=setup(71,3); claim(w); const std::string path=tide_test::SavePath("festival_rt"); CHECK(w.Save(path)); World loaded; loaded.Init(99); CHECK(loaded.Load(path)); std::remove(path.c_str()); CHECK(loaded.CountItem(ItemId::Keepsake)==1); CHECK(loaded.festLootDay==loaded.AbsDay()); auto once=state(loaded); claim(loaded); CHECK(state(loaded)==once); }
 std::printf("festival: %d checks, %d failures\n",checks,failures); return failures?1:0;
}
