#include "World.hpp"
#include "test_paths.hpp"
#include <cmath>
#include <cstdio>
#include <fstream>
#include <sstream>
#include <string>

using namespace tide;
namespace {
int checks=0, failures=0;
#define CHECK(c) do { ++checks; if(!(c)) { ++failures; std::printf("FISHING_PREPARED_FAIL line=%d %s\n",__LINE__,#c); } } while(false)
const char* expected(FishingBaitKind kind) {
  switch(kind) {
    case FishingBaitKind::Standard:return "鱼饵：脱离绿条时进度流失更慢，每秒回退12个百分点；成功起网消耗1份。";
    case FishingBaitKind::Deluxe:return "精饵：脱离绿条时进度流失更慢，每秒回退6个百分点；成功起网消耗1份。";
    default:return "无饵也能钓鱼；脱离绿条时每秒回退18个百分点。";
  }
}
World ocean(int slot=0, int seed=123) {
  World w;w.Init(seed);w.player=FishSpotPlace().pos;w.clock.minute=600;
  w.forecast.weather=Weather::Clear;w.inv={};
  w.inv[0]={ItemId::Bait,4,w.AbsDay(),0};
  w.inv[1]={ItemId::BaitDeluxe,3,w.AbsDay(),0};
  w.inv[2]={ItemId::Wood,2,w.AbsDay(),0};w.hotbarSel=slot;return w;
}
std::string serialized(const World& w) {
  const auto path=tide_test::SavePath("prepared_readonly");CHECK(w.Save(path));
  std::ifstream in(path,std::ios::binary);CHECK(in.good());
  std::ostringstream out;out<<in.rdbuf();in.close();std::remove(path.c_str());return out.str();
}
// Save11 intentionally excludes runtime session bookkeeping. Cover it as well
// so a query cannot silently start/recover a cast while leaving save bytes equal.
std::string runtime(const World& w) {
  const auto& s=w.fishingSession;const auto& r=s.last;
  std::ostringstream out;out.precision(9);
  out<<w.fishingSequence<<' '<<int(s.phase)<<' '<<s.id<<' '<<s.spot<<' '
     <<int(s.scene)<<' '<<s.actor.x<<' '<<s.actor.y<<' '<<s.floor<<' '<<int(s.mineKind)<<' '
     <<int(s.baitKind)<<' '<<s.baitSlot<<' '<<int(s.baitSlotItem)<<' '<<s.baitSlotCount<<' '
     <<int(r.code)<<' '<<r.ok<<' '<<r.replayed<<' '<<r.message<<' '<<r.baitCost<<' '
     <<r.xpDelta<<' '<<r.legendChanged<<' '<<w.fishGameId<<' '<<w.fishGameBar<<' '
     <<w.fishGameProg<<' '<<w.fishPos;
  for(const auto& award:r.awards)out<<' '<<int(award.item)<<' '<<award.count<<' '<<int(award.quality)<<' '<<award.day;
  // Empty inventory slots are omitted by Save11; their exact contents still
  // must not change merely because a preparation hint was read.
  out<<' '<<w.hotbarSel;
  for(const auto& slot:w.inv)out<<' '<<int(slot.id)<<' '<<slot.count<<' '<<slot.day<<' '<<int(slot.quality);
  return out.str();
}
void repeated_read(World& w) {
  const World before=w;const auto bytes=serialized(w), transient=runtime(w);
  const World& view=w;
  for(int i=0;i<128;++i) {
    CHECK(std::string(view.PreparedFishingBaitEffectText())==expected(before.PreparedFishingBait()));
    CHECK(std::string(view.FishingBaitEffectText())==expected(before.SelectedFishingBait()));
  }
  CHECK(serialized(w)==bytes);CHECK(runtime(w)==transient);
  CHECK(w.PickFishIndex()==before.PickFishIndex());
}
FishingResult track(World& w) {
  int steps=0;
  while(w.fishGameId>=0 && w.fishGameProg<.55f && steps++<4000) {
    const float gap=w.fishPos-w.fishGameBar;
    w.StepFishing(w.fishingSession.id,std::fabs(gap)<.02f?0:gap>0?1:-1,1.f/60.f);
  }
  CHECK(steps>1 && steps<4000 && w.fishGameProg>=.55f && w.fishGameProg<1.f);
  return w.ConfirmFishing(w.fishingSession.id);
}
void kinds_and_empty_slots() {
  for(int slot:{0,1,2,3}) {
    World w=ocean(slot);const auto kind=slot==0?FishingBaitKind::Standard:
        slot==1?FishingBaitKind::Deluxe:FishingBaitKind::None;
    CHECK(w.PreparedFishingBait()==kind);
    CHECK(std::string(w.PreparedFishingBaitEffectText())==expected(kind));
    CHECK(std::string(w.FishingBaitEffectText())==expected(kind));repeated_read(w);
  }
  World empty=ocean();empty.inv[0].count=0;
  CHECK(empty.PreparedFishingBait()==FishingBaitKind::None);repeated_read(empty);
  for(int invalid:{-1,int(empty.inv.size())}) {
    empty.hotbarSel=invalid;
    CHECK(empty.PreparedFishingBait()==FishingBaitKind::None);
    CHECK(std::string(empty.PreparedFishingBaitEffectText())==expected(FishingBaitKind::None));
  }
}
void last_cast_and_next_cast() {
  for(int slot:{0,1,2}) {
    World w=ocean(slot);const auto locked=w.PreparedFishingBait();
    CHECK(w.TryBeginFishing(0).ok);repeated_read(w);
    CHECK(w.PauseFishing(w.fishingSession.id).ok);repeated_read(w);
    CHECK(w.CancelFishing(w.fishingSession.id).code==FishingCode::Cancelled);
    for(int next:{0,1,2,3}) {
      w.hotbarSel=next;
      CHECK(w.SelectedFishingBait()==locked);
      CHECK(std::string(w.FishingBaitEffectText())==expected(locked));
      CHECK(std::string(w.PreparedFishingBaitEffectText())==expected(w.PreparedFishingBait()));
      repeated_read(w);
    }
  }
}
void selected_stack_after_catch() {
  for(bool deluxe:{false,true})for(bool full:{false,true}) {
    World w=ocean(5,1);w.inv={};
    if(full)for(auto& slot:w.inv)slot={ItemId::Wood,999,w.AbsDay(),0};
    const auto item=deluxe?ItemId::BaitDeluxe:ItemId::Bait;
    const auto kind=deluxe?FishingBaitKind::Deluxe:FishingBaitKind::Standard;
    w.inv[0]={item,4,w.AbsDay(),0};w.inv[5]={item,1,w.AbsDay(),0};
    CHECK(w.PreparedFishingBait()==kind);repeated_read(w);
    CHECK(w.TryBeginFishing(0).ok);const auto result=track(w);
    CHECK(result.code==FishingCode::Caught && result.ok && result.baitCost==1 && result.awards.size()==1);
    if(result.awards.empty())continue;
    CHECK(w.inv[0].id==item && w.inv[0].count==4);
    CHECK(w.inv[5].id==(full?result.awards.front().item:ItemId::None));
    CHECK(w.PreparedFishingBait()==FishingBaitKind::None && w.FishingBaitRemaining()==0);
    CHECK(std::string(w.FishingBaitEffectText())==expected(kind));repeated_read(w);
    w.hotbarSel=0;
    CHECK(w.PreparedFishingBait()==kind && w.FishingBaitRemaining()==0);repeated_read(w);
  }
  World split=ocean(5);split.inv[5]={ItemId::Bait,2,split.AbsDay(),0};
  CHECK(split.TryBeginFishing(0).ok);CHECK(track(split).code==FishingCode::Caught);
  CHECK(split.inv[0].count==4 && split.inv[5].count==1);
  CHECK(split.PreparedFishingBait()==FishingBaitKind::Standard);repeated_read(split);
}
void future_rng_unchanged() {
  for(int slot:{0,1,2}) {
    World queried=ocean(slot), control=queried;
    repeated_read(queried);CHECK(serialized(queried)==serialized(control));
    CHECK(queried.TryBeginFishing(0).ok && control.TryBeginFishing(0).ok);
    repeated_read(queried);
    const auto actual=track(queried), reference=track(control);
    CHECK(actual.code==FishingCode::Caught && reference.code==actual.code);
    CHECK(serialized(queried)==serialized(control));CHECK(runtime(queried)==runtime(control));
    CHECK(queried.PickFishIndex()==control.PickFishIndex());
  }
}
}
int main() {
  kinds_and_empty_slots();last_cast_and_next_cast();selected_stack_after_catch();future_rng_unchanged();
  std::printf("FISHING_PREPARED_RESULT checks=%d failures=%d\n",checks,failures);
  return failures?1:0;
}
