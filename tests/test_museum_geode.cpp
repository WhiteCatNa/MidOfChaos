#include "World.hpp"
#include "test_paths.hpp"
#include <cstdio>
#include <fstream>
#include <sstream>
using namespace tide;
namespace {
int checks=0,failures=0;
#define CHECK(c) do{++checks;if(!(c)){++failures;std::printf("MUSEUM_GEODE_FAIL line=%d %s\n",__LINE__,#c);}}while(false)
World geode(int seed=1){World w;w.Init(seed);w.inv={};w.inv[0]={ItemId::Geode,1,w.AbsDay(),0};return w;}
std::string state(const World& w) {
  const auto p=tide_test::SavePath("geode-state");CHECK(w.Save(p));std::ifstream in(p,std::ios::binary);
  std::ostringstream out;out<<in.rdbuf();in.close();std::remove(p.c_str());out<<' '<<w.thought;
  for(const auto& t:w.toasts)out<<' '<<t.text<<' '<<t.age;
  for(const auto& s:w.inv)out<<' '<<int(s.id)<<' '<<s.count<<' '<<s.day<<' '<<int(s.quality);
  return out.str();
}
void original_rolls() {
  // Golden IDs recorded from exact 03a858 headers/objects before the refactor.
  const int seeds[]={1,7,123};const int first[]={202,232,236};
  const int golden[4][3]={{202,232,236},{203,233,237},{203,233,237},{56,44,44}};
  for(int mode=0;mode<4;++mode)for(int n=0;n<3;++n) {
    World w=geode(seeds[n]);
    if(mode==1){w.museum[0]=ItemId(first[n]);w.museumN=1;}
    if(mode==2)w.inv[1]={ItemId(first[n]),1,w.AbsDay(),0};
    if(mode==3){for(int i=0;i<kMineralN;++i)w.museum[i]=ItemId(int(ItemId::MinFirst)+i);w.museumN=kMineralN;}
    World legacy=w;const auto result=w.OpenGeode();std::string message;CHECK(legacy.TrySmelt(&message));
    CHECK(result.code==GeodeOpenCode::Opened && int(result.item)==golden[mode][n]);
    CHECK(result.message==message && state(w)==state(legacy));CHECK(w.CountItem(ItemId::Geode)==0);
    CHECK(w.skillXp[int(SkillId::Mining)]==6 && w.forageCount==0 && w.museumN==legacy.museumN);
    if(mode<3)CHECK(IsMineral(result.item));
  }
}
void explicit_vs_smelt() {
  World w=geode();w.inv[1]={ItemId::CrystalOre,5,0,0};w.inv[2]={ItemId::GoldOre,5,0,0};
  w.inv[3]={ItemId::IronOre,4,0,0};w.inv[4]={ItemId::CopperOre,3,0,0};World old=w;
  const auto result=w.OpenGeode();CHECK(result.code==GeodeOpenCode::Opened && IsMineral(result.item));
  CHECK(w.CountItem(ItemId::CrystalOre)==5 && w.CountItem(ItemId::GoldOre)==5 && w.CountItem(ItemId::IronOre)==4 && w.CountItem(ItemId::CopperOre)==3);
  CHECK(w.CountItem(ItemId::Geode)==0 && w.skillXp[int(SkillId::Mining)]==6);
  std::string message;CHECK(old.TrySmelt(&message));CHECK(old.CountItem(ItemId::CrystalBar)==1 && old.CountItem(ItemId::Geode)==1);
  CHECK(old.skillXp[int(SkillId::Mining)]==8 && old.CountItem(ItemId::GoldOre)==5);
}
void full_and_no_material() {
  World none=geode();none.inv={};const auto before=state(none);
  CHECK(none.OpenGeode().code==GeodeOpenCode::NotOwned);std::string message;CHECK(!none.TrySmelt(&message));
  CHECK(message=="炉子是冷的。矿和潮石都能炼。" && state(none)==before);
  CHECK(std::string(GeodeOpenCodeName(GeodeOpenCode::InventoryFull))=="inventory_full");
  for(int count:{1,2}) {
    World w=geode();for(auto& s:w.inv)s={ItemId::Wood,999,0,0};w.inv[5]={ItemId::Geode,count,0,0};
    World control=w;const auto original=state(w);const auto result=w.OpenGeode();
    if(count==1){CHECK(result.code==GeodeOpenCode::Opened && IsMineral(w.inv[5].id));}
    else {
      CHECK(result.code==GeodeOpenCode::InventoryFull && result.item==ItemId::None && state(w)==original);
      CHECK(w.toolTier==control.toolTier && w.money==control.money && w.weaponEq==control.weaponEq);
      CHECK(!w.TrySmelt(&message) && state(w)==original);
      w.inv[7]={};control.inv[7]={};const auto retried=w.OpenGeode(),direct=control.OpenGeode();
      CHECK(retried.code==GeodeOpenCode::Opened && retried.item==direct.item && state(w)==state(control));
    }
  }
}
}
int main(){original_rolls();explicit_vs_smelt();full_and_no_material();std::printf("MUSEUM_GEODE_RESULT checks=%d failures=%d\n",checks,failures);return failures?1:0;}
