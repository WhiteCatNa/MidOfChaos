#define main legacy_tests
#include "test_festival.cpp"
#undef main
int main() {
 const int base=legacy_tests();
 auto w=setup(71,3); std::string message;
 CHECK(w.TryClaimFestival(w.player,&message)==FestivalClaimCode::Claimed); CHECK(!message.empty());
 auto saved=state(w); CHECK(w.TryClaimFestival(w.player,&message)==FestivalClaimCode::AlreadyClaimed); CHECK(state(w)==saved);
 auto full=setup(71,0); saved=state(full); CHECK(full.TryClaimFestival(full.player,&message)==FestivalClaimCode::InventoryFull); CHECK(state(full)==saved);
 auto money=setup(71,3); money.money=INT_MAX-1; saved=state(money); CHECK(money.TryClaimFestival(money.player,&message)==FestivalClaimCode::BalanceFull); CHECK(state(money)==saved);
 for(int c=0;c<4;++c) {auto q=setup(71,3); Vec2 actor=q.player; if(c==0)q.scene=Scene::Home; if(c==1)q.clock.day=70; if(c==2)q.clock.minute=959; if(c==3){q.player={20,220}; actor=q.player;} auto before=state(q); auto thought=q.thought; auto toast=q.toasts.size(); CHECK(q.TryClaimFestival(actor,&message)==FestivalClaimCode::InvalidContext); CHECK(state(q)==before); CHECK(q.thought==thought); CHECK(q.toasts.size()==toast);}
 { auto q=setup(71,3); auto before=state(q); CHECK(q.TryClaimFestival({216,195},&message)==FestivalClaimCode::InvalidContext); CHECK(state(q)==before); }
 { auto q=setup(71,3); q.coopOn=true; q.player={20,220}; q.coopPos=FestivalStallPlace().pos; auto before=state(q); CHECK(q.TryClaimFestival(q.player,&message)==FestivalClaimCode::InvalidContext); CHECK(state(q)==before); CHECK(q.TryClaimFestival(q.coopPos,&message)==FestivalClaimCode::Claimed); CHECK(q.CountItem(ItemId::Keepsake)==1); }
 { auto q=setup(71,3); q.coopOn=true; q.player={20,220}; q.coopPos=FestivalStallPlace().pos; auto it=q.Query(q.coopPos); CHECK(it.kind==InteractKind::FestivalStall); q.Act(it,nullptr); CHECK(q.CountItem(ItemId::Keepsake)==1); }
 { auto q=setup(71,3); q.coopOn=false; q.player={20,220}; q.coopPos=FestivalStallPlace().pos; auto before=state(q); CHECK(q.TryClaimFestival(q.coopPos,&message)==FestivalClaimCode::InvalidContext); CHECK(state(q)==before); }
 std::printf("festival typed total: %d checks, %d failures\n",checks,failures); return base||failures?1:0;
}
