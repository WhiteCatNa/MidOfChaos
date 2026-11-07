#include "World.hpp"
#include "Content.hpp"
#include "test_paths.hpp"
#include <cstdio>
#include <filesystem>
#include <fstream>
#include <sstream>
#include <limits>
#include <string>
using namespace tide;
namespace {
int checks=0, failures=0;
#define CHECK(x) do { ++checks; if(!(x)){++failures;std::printf("SALE_FAIL line=%d %s\n",__LINE__,#x);} } while(false)
bool Has(const std::string& text,const char* part){return text.find(part)!=std::string::npos;}
World Empty(){World w;w.Init(20261106);w.AdvanceTo(600,2);w.inv={};w.money=100;return w;}
std::string State(const World& w){
  const auto path=tide_test::SavePath("sale_feedback");CHECK(w.Save(path));
  std::ifstream input(path);std::ostringstream out;out<<input.rdbuf();
  std::remove(path.c_str());return out.str();
}
void RoundTrip(const World& w){
  const auto path=tide_test::SavePath("sale_roundtrip");CHECK(w.Save(path));
  World loaded;CHECK(loaded.Load(path));std::remove(path.c_str());CHECK(State(loaded)==State(w));
}
}
int main(int argc,char** argv){
  std::string message;
  // Pin the old eligibility formula across the complete item catalogue and age boundaries.
  for(int id=0;id<int(ItemId::COUNT);++id)for(int age:{-1,0,1,2,28}){
    const auto item=static_cast<ItemId>(id);
    const bool expected=IsSeafood(item)&&item!=ItemId::Starfish&&item!=ItemId::Sandworm&&
        item!=ItemId::RareSpecimen&&ItemFreshnessDays(item,10,10+age)<=1;
    CHECK(ZhenAccepts(item,10,10+age)==expected);
    CHECK((ZhenSaleStatusFor(item,10,10+age)==ZhenSaleStatus::Accepted)==expected);
  }
  CHECK(ZhenSaleStatusFor(ItemId::Clam,0,0,0)==ZhenSaleStatus::Empty);
  CHECK(ZhenSaleStatusFor(ItemId::None,0,0)==ZhenSaleStatus::Empty);
  for(auto id:{ItemId::Starfish,ItemId::Sandworm,ItemId::RareSpecimen}){
    auto w=Empty();w.inv[0]={id,2,w.AbsDay(),0};
    CHECK(w.SellToZhen(&message)==0);CHECK(w.CountItem(id)==2);CHECK(w.money==100);
    CHECK(Has(message,"不收"));CHECK(!Has(message,"不新鲜"));
  }
  {
    auto w=Empty();w.inv[0]={ItemId::Clam,2,w.AbsDay(),3};
    const int price=2*w.ValueOf(ItemId::Clam,0,3);
    ZhenSaleReport report;
    CHECK(w.SellToZhen(&message,&report)==price);CHECK(w.money==100+price);
    CHECK(report.soldCount==2&&report.gained==price&&report.notBoughtCount==0&&report.notFreshCount==0);
    CHECK(w.CountItem(ItemId::Clam)==0);CHECK(Has(message,"2 件"));
  }
  {
    auto w=Empty();w.inv[0]={ItemId::Clam,3,w.AbsDay()-2,0};
    CHECK(w.SellToZhen(&message)==0);CHECK(w.CountItem(ItemId::Clam)==3);
    CHECK(w.money==100);CHECK(Has(message,"不新鲜"));CHECK(Has(message,"留在"));
  }
  {
    auto w=Empty();w.inv[0]={ItemId::Clam,2,w.AbsDay(),0};
    w.inv[1]={ItemId::Starfish,3,w.AbsDay(),0};w.inv[2]={ItemId::Clam,4,w.AbsDay()-2,0};
    const int price=2*w.ValueOf(ItemId::Clam,0,0);
    ZhenSaleReport report;
    CHECK(w.SellToZhen(&message,&report)==price);CHECK(w.money==100+price);
    CHECK(report.soldCount==2&&report.notBoughtCount==3&&report.notFreshCount==4&&report.gained==price);
    CHECK(w.inv[0].count==0&&w.inv[1].count==3&&w.inv[2].count==4);
    CHECK(Has(message,"2 件"));CHECK(Has(message,"不收"));CHECK(Has(message,"不新鲜"));CHECK(Has(message,"留在"));
  }
  {
    auto w=Empty();CHECK(w.SellToZhen(&message)==0);CHECK(Has(message,"没有"));CHECK(w.money==100);
    w.inv[0]={ItemId::Wood,2,w.AbsDay(),0};CHECK(w.SellToZhen(&message)==0);
    CHECK(w.CountItem(ItemId::Wood)==2);CHECK(Has(message,"不收"));
  }
  for(int room:{0,1}){
    auto w=Empty();w.money=std::numeric_limits<int>::max()-room;
    w.inv[0]={ItemId::Clam,2,w.AbsDay(),0};
    const auto before=State(w);ZhenSaleReport report;
    CHECK(w.SellToZhen(&message,&report)==0);CHECK(w.money==std::numeric_limits<int>::max()-room);
    CHECK(w.CountItem(ItemId::Clam)==2);CHECK(Has(message,"零钱"));CHECK(Has(message,"仍在"));
    CHECK(report.soldCount==0&&report.gained==0);CHECK(State(w)==before);
    CHECK(report.outcome==ZhenSaleOutcome::BalanceLimit);RoundTrip(w);
    CHECK(w.SellToZhen(nullptr)==0);CHECK(State(w)==before);
  }
  for(bool exact:{true,false}){
    auto w=Empty();w.inv[0]={ItemId::Clam,2,w.AbsDay(),3};
    w.inv[1]={ItemId::Seaweed,3,w.AbsDay(),0};w.inv[2]={ItemId::Starfish,4,w.AbsDay(),0};
    w.inv[3]={ItemId::Clam,5,w.AbsDay()-2,0};
    const int price=2*w.ValueOf(ItemId::Clam,0,3)+3*w.ValueOf(ItemId::Seaweed,0,0);
    w.money=std::numeric_limits<int>::max()-price+(exact?0:1);const auto before=State(w);
    ZhenSaleReport report;CHECK(w.SellToZhen(&message,&report)==(exact?price:0));
    CHECK(report.soldCount==(exact?5:0)&&report.notBoughtCount==4&&report.notFreshCount==5);
    if(exact){CHECK(w.money==std::numeric_limits<int>::max());CHECK(w.inv[0].count==0&&w.inv[1].count==0);}
    else{CHECK(State(w)==before);CHECK(Has(message,"仍在"));RoundTrip(w);}
    CHECK(w.inv[2].count==4&&w.inv[3].count==5);
  }
  {
    auto w=Empty();w.money=0;w.inv[0]={ItemId::Clam,std::numeric_limits<int>::max(),w.AbsDay(),3};
    const auto before=State(w);CHECK(w.SellToZhen(&message)==0);CHECK(State(w)==before);
  }
  if(argc==2){
    const std::filesystem::path out(argv[1]);std::filesystem::create_directories(out);
    for(const std::string name:{"accepted","not_fresh","starfish","sandworm","specimen","empty","mixed","capped"}){
      auto w=Empty();
      w.EnterScene(Scene::Saloon);w.player=InteriorBar().pos;
      if(name!="empty")w.inv[0]={name=="starfish"?ItemId::Starfish:name=="sandworm"?ItemId::Sandworm:name=="specimen"?ItemId::RareSpecimen:ItemId::Clam,2,w.AbsDay()-(name=="not_fresh"?2:0),0};
      if(name=="mixed"){w.inv[1]={ItemId::Starfish,3,w.AbsDay(),0};w.inv[2]={ItemId::Clam,4,w.AbsDay()-2,0};}
      if(name=="capped")w.money=std::numeric_limits<int>::max();
      CHECK(w.Save((out/(name+".txt")).string()));
    }
  }
  std::printf("SALE_FEEDBACK checks=%d failures=%d\n",checks,failures);
  return failures?1:0;
}
