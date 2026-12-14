#include "NightWatch.hpp"

#include <cstdio>
#include <limits>

// Boundary fixtures here are intentional. See test_night_watch.gd for the
// same discoveries via ordinary paths, interaction, sleep and save requests.
using namespace tide;
using namespace tide::night;
namespace {
int checks=0, failures=0;
#define CHECK(expr) do{++checks;if(!(expr)){++failures;std::fprintf(stderr,"FAIL %d %s\n",__LINE__,#expr);}}while(false)

World seated(int season) {
  World w;
  w.Init(20261106);
  w.clock.day=1+season*kDaysPerSeason;
  w.clock.minute=19*60;
  w.sitting=true;
  w.player=DikeSit(w.layoutId).pos;
  return w;
}

void solve(World& w, int id) {
  Session s;
  const auto& route=pages[id];
  const auto prev=w.achBits;
  const auto flags=w.flags2;
  const auto money=w.money;
  const auto stamp=w.AbsDay();
  const auto start=w.clock.minute;
  const auto shards=w.CountItem(ItemId::PrismShard);
  CHECK(s.open(w,23,id));
  CHECK(s.look(w,23,0,INT64_MAX)==Result::Stale);
  CHECK(s.look(w,23,0,INT64_MIN)==Result::Stale);
  for(int i=0;i<3;++i){
    CHECK(!Recorded(w,route) && w.achBits==prev && flags==w.flags2);
    const int correct=int(route.clues[i].where);
    CHECK(route.clues[i].line[0]!=0 && correct>=0 && correct<8);
    CHECK(s.look(w,22,i,correct)==Result::Stale);
    CHECK(s.look(w,23,i+1,correct)==Result::Stale);
    for(int target=0;target<8;++target)
      if(target!=correct)CHECK(s.look(w,23,i,target)==Result::Wrong);
    CHECK(!s.open(w,24,4)); // misrouted requests must not reset this clue
    CHECK(s.next==i && s.page==id && s.token==23 && w.achBits==prev && w.flags2==flags);
    CHECK(s.look(w,23,i,correct)==(i==2?Result::Finished:Result::Found));
    CHECK(s.look(w,23,i,correct)==Result::Stale);
  }
  CHECK(s.token==0 && s.page==-1 && s.next==0);
  CHECK(Recorded(w,route) && w.secretEvent==route.secret);
  CHECK(w.sitting && stamp==w.AbsDay() && w.clock.minute==start && w.money==money);
  CHECK(w.achBits==(prev|(1ull<<route.achievement)));
  CHECK(!s.open(w,24,id));
  CHECK(w.CountItem(ItemId::PrismShard)==shards+int(route.secret==3 && !w.HasPendingMeteorShard()));
}

void check_page(int n) {
  for(int phase=0;phase<4;++phase) {
    auto w=seated(phase);
    CHECK(AtTelescope(w));
    CHECK(Ready(w,n)==(phase>=n));
    w.clock.year=2;
    CHECK(Ready(w,n));
    w.clock.minute=1439.99f;
    CHECK(Ready(w,n));
    w.clock.minute=1440.f;
    CHECK(!Ready(w,n));
    w.clock.minute=1139.99f;
    CHECK(!Ready(w,n));
    w.clock.minute=std::numeric_limits<float>::quiet_NaN();
    CHECK(!Ready(w,n));
  }
  auto w=seated(n);
  Session s;
  CHECK(!s.open(w,0,n) && !s.open(w,-1,n));
  CHECK(!s.open(w,1,INT64_MIN) && !s.open(w,1,INT64_MAX));
  CHECK(!s.open(w,1,-1) && !s.open(w,1,4));
  for(int i=0;i<8;++i) {
    auto interrupted=w;
    CHECK(s.open(interrupted,1,n));
    const auto& route=pages[n];
    CHECK(s.look(interrupted,1,0,int(route.clues[0].where))==Result::Found);
    switch(i) {
      case 0:interrupted.sitting=false;break;
      case 1:interrupted.inBoat=true;break;
      case 2:interrupted.scene=Scene::Home;break;
      case 3:interrupted.clock.day++;break;
      case 4:interrupted.player.x+=48;break;
      case 5:interrupted.flags2|=uint64_t(route.flag);break;
      case 6:interrupted.achBits|=1ull<<route.achievement;break;
      case 7:interrupted.clock.minute=6*60;break;
    }
    CHECK(s.look(interrupted,1,1,int(route.clues[1].where))==Result::Stale);
    CHECK(s.token==0 && interrupted.secretEvent==0);
    CHECK(s.look(w,1,1,int(route.clues[1].where))==Result::Stale);
  }
  auto legacy=w;
  legacy.TriggerSecret(pages[n].secret);
  CHECK(!s.open(legacy,37,n));
  solve(w,n);
}
}

int main() {
  for(int n=0;n<4;++n)check_page(n);
  auto all=seated(3);
  for(int page:{3,1,0,2})solve(all,page);
  CHECK(all.AchievementCount()==4);
  CHECK(all.CountItem(ItemId::PrismShard)==1 && !all.HasPendingMeteorShard());
  auto owl=seated(3);
  SetFlag(owl.flags,Flag::SecretOwl);
  CHECK(!Ready(owl,3));
  auto full=seated(1);
  full.inv={};
  for(int i=0;i<kInvSlots;++i)CHECK(full.AddItem(ItemId(int(ItemId::ArtFirst)+i),1,full.AbsDay())==1);
  solve(full,1);
  CHECK(full.HasPendingMeteorShard() && !full.TryCollectMeteorShard());
  full.EnterScene(Scene::Home);
  full.player=InteriorJournal().pos;
  CHECK(full.Query(full.player).kind==InteractKind::Journal);
  full.Act(full.Query(full.player),nullptr);
  CHECK(full.HasPendingMeteorShard() && full.CountItem(ItemId::PrismShard)==0);
  full.hotbarSel=0;
  CHECK(full.TryDiscardSelected(nullptr));
  full.Act(full.Query(full.player),nullptr);
  CHECK(!full.HasPendingMeteorShard() && full.CountItem(ItemId::PrismShard)==1);
  CHECK(!full.TryCollectMeteorShard());
  std::printf("NIGHT_WATCH checks=%d failures=%d\n",checks,failures);
  return failures?1:0;
}
