#include "World.hpp"
#include "test_paths.hpp"
#include <cstdio>
#include <fstream>
#include <sstream>
using namespace tide;
static int checks=0, failures=0;
#define CHECK(x) do{++checks;if(!(x)){++failures;std::printf("FARM_FAIL %d: %s\n",__LINE__,#x);}}while(0)
static std::string bytes(const World& w){auto p=tide_test::SavePath("farm_sleep");CHECK(w.Save(p));std::ifstream f(p);std::ostringstream s;s<<f.rdbuf();std::remove(p.c_str());return s.str();}
static World planted(){World w;w.Init(1107);w.inv={};w.hotbarSel=0;CHECK(w.AddItem(ItemId::SeedGreens,1,w.AbsDay())==1);Interactable i;i.kind=InteractKind::Farm;i.index=0;w.Act(i,nullptr);CHECK(w.farm[0].tilled);w.Act(i,nullptr);CHECK(w.farm[0].crop==CropId::Greens);w.Act(i,nullptr);CHECK(w.farm[0].watered);w.EnterScene(Scene::Home);w.player=InteriorBed().pos;return w;}
int main(){
 World w=planted();auto before=bytes(w);auto p=w.PreviewSleep(0);CHECK(p.valid);CHECK(p.opportunityId=="farm:0:1");CHECK(p.opportunityText.find(CropName(CropId::Greens))!=std::string::npos);CHECK(p.opportunityText.find("收获")==std::string::npos);CHECK(bytes(w)==before);
 auto low=w.PreviewSleep(1);CHECK(low.opportunityId==p.opportunityId);CHECK(low.opportunityText==p.opportunityText);CHECK(bytes(w)==before);
 World empty;empty.Init(1107);empty.EnterScene(Scene::Home);empty.player=InteriorBed().pos;CHECK(empty.PreviewSleep(0).opportunityId=="rest");
 w.clock.minute=120;p=w.PreviewSleep(0);CHECK(p.daysAhead==0&&p.opportunityId=="farm:0:1");
 w.clock={1,kDaysPerSeason,1380};p=w.PreviewSleep(0);CHECK(p.opportunityId=="farm:0:1");CHECK(p.opportunityText.find("长好了")==std::string::npos);
 w=planted();w.farm[0].stage=3;p=w.PreviewSleep(0);CHECK(p.opportunityId=="farm:0:1");CHECK(p.opportunityText.find("收获")==std::string::npos);
 w=planted();w.inv={};w.hotbarSel=0;CHECK(w.AddItem(ItemId::Clam,1,w.AbsDay())==1);CHECK(w.TryShipSelected(nullptr));CHECK(w.PreviewSleep(0).opportunityId.find("shipping:")==0);
 w=planted();w.plots[0].occupied=true;w.plots[0].crop=ItemId::SeedClam;w.plots[0].growth=0.1f;CHECK(w.PreviewSleep(0).opportunityId.find("plot:")==0);
 for(int day=1;day<=kDaysPerSeason;++day){w=planted();w.clock.day=day;auto s=bytes(w);auto a=w.PreviewSleep(0);auto b=w.PreviewSleep(1);CHECK(a.valid&&b.valid);CHECK(bytes(w)==s);}
 // Same-day rain/dry conditions and watered state cannot change the claim.
 for(auto weather:{Weather::Clear,Weather::Rain,Weather::Storm})for(bool watered:{false,true}){w=planted();w.clock.minute=120;w.forecast.weather=weather;w.farm[0].watered=watered;auto original=bytes(w);auto x=w.PreviewSleep(0);CHECK(x.opportunityId=="farm:0:1");CHECK(x.opportunityText.find("青菜")!=std::string::npos);CHECK(x.opportunityText.find("浇") == std::string::npos);CHECK(bytes(w)==original);}
 // Cross-season: the real simulation removes greens; preview never promises survival.
 w=planted();w.clock={1,kDaysPerSeason,1380};auto season=w.PreviewSleep(0);auto actual=w;CHECK(actual.TrySleep(0));CHECK(actual.farm[0].crop==CropId::None);CHECK(season.opportunityId=="farm:0:1");CHECK(season.opportunityText.find("还在")==std::string::npos);
 // Repeated projections cannot perturb the real future's serialized state/RNG.
 w=planted();auto control=w;for(int i=0;i<8;++i){w.PreviewSleep(0);w.PreviewSleep(1);}CHECK(w.TrySleep(0));CHECK(control.TrySleep(0));CHECK(bytes(w)==bytes(control));
 // Unknown low tide: source identity/text remain identical whether hidden wake crosses midnight.
 w=planted();w.clock.minute=360;auto near=w.PreviewSleep(1);w.clock.minute=1380;auto far=w.PreviewSleep(1);CHECK(!near.tideTimesKnown&&!far.tideTimesKnown);CHECK(near.daysAhead==0&&far.daysAhead==1);CHECK(near.opportunityId=="farm:0:1"&&far.opportunityId==near.opportunityId);CHECK(far.opportunityText==near.opportunityText);
 // Invalid IDs and empty plots cannot become fabricated crop opportunities.
 w=planted();w.farm[0].crop=static_cast<CropId>(255);CHECK(w.PreviewSleep(0).opportunityId=="rest");
 std::printf("sleep_farm checks=%d failures=%d\n",checks,failures);return failures?1:0;
}
