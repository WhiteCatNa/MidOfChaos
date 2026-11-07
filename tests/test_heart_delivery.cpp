#include "save11_test_support.hpp"
#include <iomanip>
using namespace save11_test;
static void Ready(World& w,NpcId id,int hearts=12){Person(w,id).relation=hearts*kRelationPerHeart;}
static void Deliver(World& w,NpcId id,int threshold){auto n=DedicatedHeartIndex(id);Schedule(w,id);CHECK(w.pendingHeartKind==HeartPendingKind::Dedicated);CHECK(w.pendingHeartThreshold==threshold);CHECK(w.pendingHeart==HeartEventText(id,threshold));CHECK((w.dedicatedHeartDelivered[n]&(1u<<(threshold/2-1)))==0);auto exact=w.pendingHeart;
 std::ifstream expected((std::filesystem::path(__FILE__).parent_path()/"fixtures/save11/dedicated-v1.txt").string());int person=0,mark=0;std::string body;bool found=false;
 while(expected>>person>>mark>>std::quoted(body)){if(person==int(id)&&mark==threshold){CHECK(exact==body);found=true;break;}}CHECK(found);
 auto lines=w.Talk(id,false);CHECK(!lines.empty()&&std::string(lines.front().text)==exact);CHECK(w.pendingHeart.empty());CHECK((w.dedicatedHeartDelivered[n]&(1u<<(threshold/2-1)))!=0);}
int main(){
 // Each of the frozen eighteen dedicated bodies reaches the actual returned first line.
 for(auto id:kDedicatedHeartNpcs){World w;w.Init(22);Ready(w,id);SetFlag(w.flags,Flag::Married);w.spouseId=id;
  for(int h=2;h<=12;h+=2){Deliver(w,id,h);w=Roundtrip(w);}
  CHECK(w.dedicatedHeartDelivered[DedicatedHeartIndex(id)]==63);auto old=Bytes(w);Schedule(w,id);CHECK(w.pendingHeart.empty());CHECK(Bytes(w)==old);
 }
 World legacy;CHECK(LoadText(legacy,Fixture("pending-pair-1.txt")));Ready(legacy,NpcId::Zhou);Person(legacy,NpcId::Zhou).heartSeen=63;
 auto text=legacy.pendingHeart;Schedule(legacy,NpcId::Hai);CHECK(legacy.pendingHeart==text&&legacy.pendingHeartNpc==NpcId::Zhou);auto other=legacy.Talk(NpcId::Hai,false);CHECK(legacy.pendingHeart==text);CHECK(other.empty()||std::string(other.front().text)!=text);
 auto line=legacy.Talk(NpcId::Zhou,false);CHECK(!line.empty()&&std::string(line.front().text)==text);CHECK(legacy.dedicatedHeartDelivered[0]==0);
 int money=legacy.money;auto inv=legacy.inv;auto oldHearts=Person(legacy,NpcId::Zhou).heartSeen;Deliver(legacy,NpcId::Zhou,2);CHECK(legacy.money==money);CHECK(Person(legacy,NpcId::Zhou).heartSeen==oldHearts);for(int i=0;i<kInvSlots;++i)CHECK(legacy.inv[i].id==inv[i].id&&legacy.inv[i].count==inv[i].count);
 // Merely queueing or reloading never marks content delivered, and another NPC cannot replace it.
 World queued;queued.Init(23);Ready(queued,NpcId::Zhou,2);Schedule(queued,NpcId::Zhou);auto queuedText=queued.pendingHeart;queued=Roundtrip(queued);CHECK(queued.dedicatedHeartDelivered[0]==0);Ready(queued,NpcId::Ji,8);Schedule(queued,NpcId::Ji);CHECK(queued.pendingHeart==queuedText&&queued.pendingHeartNpc==NpcId::Zhou);queued.Talk(NpcId::Ji,false);CHECK(queued.dedicatedHeartDelivered[0]==0);
 auto bytes=Bytes(queued);queued.EnterScene(Scene::Home);queued.player=InteriorBed().pos;auto atBed=Bytes(queued);queued.PreviewSleep(0);queued.PreviewSleep(1);CHECK(Bytes(queued)==atBed);CHECK(!bytes.empty());
 // Twelve hearts requires actual marriage, and requeue is independent of consumed legacy bits.
 for(int state=0;state<3;++state){World w;w.Init(24);Ready(w,NpcId::Zhou);Person(w,NpcId::Zhou).heartSeen=63;w.dedicatedHeartDelivered[0]=31;if(state==1){w.spouseId=NpcId::Zhou;w.weddingOn=w.AbsDay()+3;}if(state==2){SetFlag(w.flags,Flag::Married);w.spouseId=NpcId::Ji;}Schedule(w,NpcId::Zhou);CHECK(w.pendingHeart.empty());CHECK(w.dedicatedHeartDelivered[0]==31);}
 World defer;defer.Init(25);Ready(defer,NpcId::Zhou);defer.dedicatedHeartDelivered[0]=31;Person(defer,NpcId::Zhou).heartSeen=63;SetFlag(defer.flags,Flag::Married);defer.spouseId=NpcId::Zhou;Schedule(defer,NpcId::Zhou);CHECK(defer.pendingHeartThreshold==12);
 CHECK(defer.TryDivorce(nullptr));defer=Roundtrip(defer);CHECK(defer.pendingHeartThreshold==12);CHECK(defer.dedicatedHeartDelivered[0]==31);Ready(defer,NpcId::Ji,2);Schedule(defer,NpcId::Ji);CHECK(defer.pendingHeartNpc==NpcId::Ji&&defer.pendingHeartThreshold==2);CHECK(defer.dedicatedHeartDelivered[0]==31);defer.Talk(NpcId::Ji,false);
 Ready(defer,NpcId::Zhou);SetFlag(defer.flags,Flag::Married);defer.spouseId=NpcId::Zhou;Deliver(defer,NpcId::Zhou,12);CHECK(defer.TryDivorce(nullptr));CHECK(defer.TryEraseMemory(nullptr));CHECK(defer.dedicatedHeartDelivered[0]==63);Ready(defer,NpcId::Zhou);SetFlag(defer.flags,Flag::Married);defer.spouseId=NpcId::Zhou;Schedule(defer,NpcId::Zhou);CHECK(defer.pendingHeart.empty());
 // The identical-looking LEGACY twelve-heart prose cannot be guessed and discarded.
 World old;old.Init(26);old.pendingHeartKind=HeartPendingKind::Legacy;old.pendingHeartNpc=NpcId::Zhou;old.pendingHeart=HeartEventText(NpcId::Zhou,12);auto exact=old.pendingHeart;Ready(old,NpcId::Ji,2);Schedule(old,NpcId::Ji);CHECK(old.pendingHeart==exact);old.Talk(NpcId::Ji,false);CHECK(old.pendingHeart==exact);auto lines=old.Talk(NpcId::Zhou,false);CHECK(std::string(lines.front().text)==exact&&old.dedicatedHeartDelivered[0]==0);
 // Proposal and growth are independent of the twelve-heart text.
 World proposal;proposal.Init(27);Ready(proposal,NpcId::Zhou);proposal.AddItem(ItemId::Keepsake,1,proposal.AbsDay());CHECK(proposal.TryMarry(NpcId::Zhou,nullptr));CHECK(proposal.dedicatedHeartDelivered[0]==0);CHECK(!HasFlag(proposal.flags,Flag::Married));
 defer.Init(28);CHECK((defer.dedicatedHeartDelivered==std::array<uint8_t,3>{}));CHECK(!defer.hasLegacyHeartArchive);
 return Finish("heart_delivery");
}
