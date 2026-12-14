#include "World.hpp"
#include "test_paths.hpp"
#include <cstdio>
#include <fstream>
#include <limits>
#include <sstream>
#include <set>
using namespace tide;
namespace {
int checks=0,failures=0;
#define CHECK(c) do{++checks;if(!(c)){++failures;std::printf("MUSEUM_DONATION_FAIL line=%d %s\n",__LINE__,#c);}}while(false)
std::string state(const World& w) {
  const auto p=tide_test::SavePath("museum-donation");CHECK(w.Save(p));
  std::ifstream in(p,std::ios::binary);std::ostringstream out;out<<in.rdbuf();in.close();std::remove(p.c_str());
  out<<' '<<w.thought<<' '<<w.fishingSequence<<' '<<int(w.fishingSession.phase)<<' '<<w.fishingSession.id;
  for(const auto& t:w.toasts)out<<' '<<t.text<<' '<<t.age;
  for(const auto& s:w.inv)out<<' '<<int(s.id)<<' '<<s.count<<' '<<s.day<<' '<<int(s.quality);
  return out.str();
}
World empty(){World w;w.Init(1111);w.inv={};return w;}
void collection(World& w,int n) {
  w.museum={};w.museumN=n;
  for(int i=0;i<n;++i)w.museum[i]=ItemId(int(ItemId::ArtFirst)+i);
}
void reject(World& w,int cabinet,ItemId item,MuseumDonationCode code) {
  const auto before=state(w);CHECK(w.PreviewMuseumDonation(cabinet,item).code==code);
  const auto r=w.DonateMuseum(cabinet,item);CHECK(r.code==code && r.consumedCount==0 && r.xpDelta==0);
  CHECK(r.totalAfter==w.museumN);CHECK(state(w)==before);
}
void selection_and_legacy() {
  World w=empty();w.inv[0]={ItemId::ArtFirst,2,w.AbsDay(),0};w.inv[5]={ItemId::ArtFirst,1,w.AbsDay()+1,3};w.hotbarSel=5;
  const auto before=state(w);const World& view=w;
  for(int i=0;i<64;++i) {
    const auto p=view.PreviewMuseumDonation(0,ItemId::ArtFirst);
    CHECK(p.code==MuseumDonationCode::Ready && p.item==ItemId::ArtFirst && p.consumeSlot==0);
    CHECK(p.consumeCountBefore==2 && p.consumeQuality==0 && p.consumeDay==w.AbsDay());
  }
  CHECK(state(w)==before);World legacy=w;
  const auto r=w.DonateMuseum(0,ItemId::ArtFirst);std::string message;
  CHECK(legacy.TryDonateMuseum(&message,0));CHECK(message==r.message && state(legacy)==state(w));
  CHECK(r.code==MuseumDonationCode::Donated && r.consumedCount==1 && r.xpDelta==8);
  CHECK(w.inv[0].count==1 && w.inv[5].count==1 && w.inv[5].quality==3 && w.hotbarSel==5);
  reject(w,0,ItemId::ArtFirst,MuseumDonationCode::AlreadyDonated);
  CHECK(w.PreviewMuseumDonation(0,ItemId::ArtFirst).consumeSlot==-1);
  World fallback=empty();fallback.inv[0]={ItemId::Wood,1,0,0};fallback.inv[9]={ItemId::MinFirst,1,0,2};fallback.hotbarSel=0;
  World explicitItem=fallback;CHECK(fallback.TryDonateMuseum(&message,1));CHECK(explicitItem.DonateMuseum(1,ItemId::MinFirst).code==MuseumDonationCode::Donated);
  CHECK(state(fallback)==state(explicitItem));
  // Looking again at the last copy must refer to the exhibit, not a missing stack.
  reject(fallback,1,ItemId::MinFirst,MuseumDonationCode::AlreadyDonated);
  CHECK(fallback.PreviewMuseumDonation(1,ItemId::MinFirst).consumeSlot==-1);
  // Existing automatic fallback does not skip a donated first specimen.
  fallback.inv[2]={ItemId::MinFirst,1,0,0};fallback.inv[3]={ItemId(int(ItemId::MinFirst)+1),1,0,0};
  const auto unchanged=state(fallback);CHECK(!fallback.TryDonateMuseum(&message,1));CHECK(state(fallback)==unchanged);
  World oldAll=empty();oldAll.inv[0]={ItemId::MinFirst,1,0,0};CHECK(oldAll.TryDonateMuseum(&message,7));
}
void rejected_inputs() {
  World w=empty();w.inv[0]={ItemId::ArtFirst,1,0,0};w.inv[1]={ItemId::MinFirst,1,0,0};
  reject(w,-1,ItemId::ArtFirst,MuseumDonationCode::InvalidCabinet);
  reject(w,2,ItemId::ArtFirst,MuseumDonationCode::InvalidCabinet);
  reject(w,0,ItemId::Clam,MuseumDonationCode::InvalidItem);
  reject(w,0,ItemId::None,MuseumDonationCode::InvalidItem);
  reject(w,0,ItemId::MinFirst,MuseumDonationCode::WrongCabinet);
  reject(w,1,ItemId::ArtFirst,MuseumDonationCode::WrongCabinet);
  reject(w,0,ItemId(int(ItemId::ArtFirst)+1),MuseumDonationCode::NotOwned);
  CHECK(std::string(MuseumDonationCodeName(MuseumDonationCode::RewardInventoryFull))=="reward_inventory_full");
}
void reward_atomicity() {
  for(int count:{1,2}) {
    World w=empty();collection(w,4);for(auto& s:w.inv)s={ItemId::Wood,999,0,0};
    const auto item=ItemId(int(ItemId::ArtFirst)+4);w.inv[5]={item,count,0,3};w.hotbarSel=7;
    const auto before=state(w);const auto p=w.PreviewMuseumDonation(0,item);
    CHECK(p.consumeSlot==5 && p.consumeQuality==3 && p.rewardItem==ItemId::SeedGreens && p.rewardCount==8);
    CHECK(state(w)==before);
    if(count==2)reject(w,0,item,MuseumDonationCode::RewardInventoryFull);
    else {
      const auto r=w.DonateMuseum(0,item);CHECK(r.code==MuseumDonationCode::Donated && r.totalAfter==5);
      CHECK(w.inv[5].id==ItemId::SeedGreens && w.inv[5].count==8 && w.lostBooks[0]==1);
      w.inv[4]={item,1,0,0};const auto once=state(w);CHECK(w.DonateMuseum(0,item).code==MuseumDonationCode::AlreadyDonated);CHECK(state(w)==once);
      const auto file=tide_test::SavePath("museum-reward-reload");CHECK(w.Save(file));World loaded;CHECK(loaded.Load(file));std::remove(file.c_str());
      CHECK(loaded.museumN==w.museumN && loaded.museum==w.museum && loaded.lostBooks==w.lostBooks && loaded.skillXp==w.skillXp);
      for(size_t n=0;n<w.inv.size();++n)CHECK(loaded.inv[n].id==w.inv[n].id && loaded.inv[n].count==w.inv[n].count && loaded.inv[n].quality==w.inv[n].quality);
      const int reward=loaded.CountItem(ItemId::SeedGreens),xp=loaded.skillXp[int(SkillId::Foraging)];
      CHECK(loaded.DonateMuseum(0,item).code==MuseumDonationCode::AlreadyDonated);
      loaded.CheckSeasonAchievements();CHECK(loaded.CountItem(ItemId::SeedGreens)==reward && loaded.skillXp[int(SkillId::Foraging)]==xp);
    }
  }
  World overflow=empty();collection(overflow,4);overflow.inv[0]={ItemId(int(ItemId::ArtFirst)+4),1,0,0};
  overflow.inv[1]={ItemId::SeedGreens,std::numeric_limits<int>::max()-4,0,0};
  reject(overflow,0,overflow.inv[0].id,MuseumDonationCode::RewardInventoryFull);
  // Legacy shore specimens contribute to total milestones but not either 53 count.
  World shore=empty();shore.inv[0]={ItemId::Starfish,1,0,0};shore.inv[1]={ItemId::RareSpecimen,1,0,0};
  CHECK(shore.DonateMuseum(0,ItemId::Starfish).code==MuseumDonationCode::Donated);
  CHECK(shore.DonateMuseum(0,ItemId::RareSpecimen).code==MuseumDonationCode::Donated);
  CHECK(shore.museumN==2 && shore.MuseumArtifactCount()==0 && shore.MuseumMineralCount()==0);
}
void catalogue_identity() {
  static_assert(int(ItemId::ArtFirst) == 141 && int(ItemId::MinFirst) == 194 &&
                int(ItemId::BookFirst) == 247, "preserve the original save ranges");
  std::set<std::string> names, notes;
  for (int n = 0; n < kArtifactN + kMineralN; ++n) {
    const auto id = ItemId(int(ItemId::ArtFirst) + n);
    const auto& entry = GetItem(id);
    CHECK(entry.id == id && entry.sellPrice == (n < kArtifactN ? 24 : 18));
    CHECK(entry.name && entry.desc);
    if (!entry.name || !entry.desc) continue;
    const std::string label(entry.name);
    CHECK(!label.empty() && label.rfind("文物", 0) != 0 && label.rfind("矿物", 0) != 0);
    CHECK(names.insert(label).second && label == ItemName(id));
    CHECK(*entry.desc && notes.insert(entry.desc).second);
  }
  CHECK(names.size() == 106 && notes.size() == 106);
}
void all_milestones() {
  World typed=empty(),legacy=typed;
  for(int i=0;i<kArtifactN+kMineralN;++i) {
    const auto item=ItemId(int(ItemId::ArtFirst)+i);const int cabinet=i<kArtifactN?0:1;
    typed.inv={};legacy.inv={};typed.inv[5]=legacy.inv[5]={item,1,typed.AbsDay(),0};typed.hotbarSel=legacy.hotbarSel=5;
    const auto p=typed.PreviewMuseumDonation(cabinet,item);const auto r=typed.DonateMuseum(cabinet,item);std::string message;
    CHECK(r.code==MuseumDonationCode::Donated && legacy.TryDonateMuseum(&message,cabinet));
    CHECK(r.message==message && state(typed)==state(legacy));CHECK(r.totalAfter==i+1);
    const bool milestone=i+1==5||i+1==10||i+1==20||i+1==40||i+1==80;
    CHECK((p.rewardItem!=ItemId::None)==milestone);
    if(milestone)CHECK(typed.CountItem(p.rewardItem)==p.rewardCount);
  }
  CHECK(typed.MuseumArtifactCount()==53 && typed.MuseumMineralCount()==53 && (typed.achBits&(1ull<<13)) && (typed.achBits&(1ull<<14)));
  CHECK(!(typed.achBits&(1ull<<3)));typed.secretNotes.fill(1);typed.CheckSeasonAchievements();CHECK((typed.achBits&(1ull<<3)));
}
}
int main(){catalogue_identity();selection_and_legacy();rejected_inputs();reward_atomicity();all_milestones();std::printf("MUSEUM_DONATION_RESULT checks=%d failures=%d\n",checks,failures);return failures?1:0;}
