#include "Content.hpp"
#include "World.hpp"
#include "test_paths.hpp"
#include <cstdio>
#include <string>
using namespace tide;
namespace {
int checks=0, failures=0;
#define CHECK(x) do { ++checks; if (!(x)) { ++failures; std::printf("FAIL line %d: %s\n", __LINE__, #x); } } while (false)
Npc& npc(World& w, NpcId id) { for (auto& n:w.npcs) if(n.id==id) return n; std::abort(); }
void talk(World& w, NpcId id) { Interactable i; i.kind=InteractKind::Npc; i.index=int(&npc(w,id)-w.npcs.data()); w.Act(i,nullptr); }
void ready(World& w, NpcId id) { auto& n=npc(w,id); n.relation=120; n.heartSeen=31; w.dedicatedHeartDelivered[DedicatedHeartIndex(id)]=31; }
void rejected(World& w, NpcId id) {
  w.pendingHeartKind=HeartPendingKind::Legacy; w.pendingHeart="existing pending"; w.pendingHeartNpc=NpcId::Chen; w.thought="existing thought";
  World control=w; npc(control,id).heartSeen |= 32; talk(control,id); talk(w,id);
  CHECK(npc(w,id).heartSeen==31); CHECK(w.pendingHeart=="existing pending");
  CHECK(w.pendingHeartNpc==NpcId::Chen); CHECK(w.thought==control.thought); CHECK(w.toasts.size()==control.toasts.size());
}
}
int main() {
  World single; single.Init(21); ready(single,NpcId::Zhou); rejected(single,NpcId::Zhou);
  World engaged; engaged.Init(22); ready(engaged,NpcId::Ji); engaged.AddItem(ItemId::Keepsake,1,engaged.AbsDay());
  std::string message; CHECK(engaged.TryMarry(NpcId::Ji,&message)); CHECK(!HasFlag(engaged.flags,Flag::Married)); rejected(engaged,NpcId::Ji);
  World other; other.Init(23); ready(other,NpcId::Hai); SetFlag(other.flags,Flag::Married); other.spouseId=NpcId::Zhou; rejected(other,NpcId::Hai);
  World w; w.Init(24); ready(w,NpcId::Zhou); w.AddItem(ItemId::Keepsake,1,w.AbsDay());
  CHECK(w.TryMarry(NpcId::Zhou,&message)); CHECK(w.weddingOn>w.AbsDay()); CHECK(!HasFlag(w.flags,Flag::Married));
  talk(w,NpcId::Zhou); CHECK(npc(w,NpcId::Zhou).heartSeen==31);
  w.AdvanceTo(6*60.f,kWeddingDelayDays); CHECK(HasFlag(w.flags,Flag::Married)); CHECK(w.spouseId==NpcId::Zhou);
  w.pendingHeart.clear(); w.pendingHeartNpc=NpcId::COUNT; talk(w,NpcId::Zhou);
  CHECK(npc(w,NpcId::Zhou).heartSeen==63); CHECK(w.pendingHeart==HeartEventText(NpcId::Zhou,12));
  const auto text=w.pendingHeart; auto lines=w.Talk(NpcId::Zhou,false); CHECK(!lines.empty()); CHECK(std::string(lines.front().text)==text);
  CHECK(w.pendingHeart.empty()); w.thought="no repeat"; talk(w,NpcId::Zhou); CHECK(w.pendingHeart.empty()); CHECK(w.thought=="no repeat");
  auto path=tide_test::SavePath("social_heart_gate"); CHECK(w.Save(path)); World loaded; loaded.Init(99); CHECK(loaded.Load(path));
  CHECK(npc(loaded,NpcId::Zhou).heartSeen==63); CHECK(HasFlag(loaded.flags,Flag::Married)); CHECK(loaded.spouseId==NpcId::Zhou);
  loaded.pendingHeart.clear(); talk(loaded,NpcId::Zhou); CHECK(loaded.pendingHeart.empty()); std::remove(path.c_str());
  World order; order.Init(25); auto& n=npc(order,NpcId::Hai); n.relation=120;
  for(int i=0;i<5;++i) { talk(order,NpcId::Hai); CHECK(n.heartSeen==((1u<<(i+1))-1)); CHECK(order.pendingHeart==HeartEventText(NpcId::Hai,2*(i+1))); order.Talk(NpcId::Hai,false); }
  rejected(order,NpcId::Hai);
  std::printf("social heart gate: %d checks, %d failures\n",checks,failures); return failures?1:0;
}
