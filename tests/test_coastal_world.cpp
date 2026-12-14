#include "World.hpp"
#include "Path.hpp"
#include "test_paths.hpp"
#include <cstdio>
#include <fstream>
#include <iterator>
#include <string>
using namespace tide;
static int checks=0,failures=0;
#define CHECK(x) do{++checks;if(!(x)){++failures;std::printf("COASTAL_WORLD_FAIL line=%d %s\n",__LINE__,#x);}}while(0)
static std::string Read(const std::string& p){std::ifstream f(p);return {std::istreambuf_iterator<char>(f),{}};}
static void Write(const std::string& p,const std::string& s){std::ofstream f(p);f<<s;}
static std::string Bytes(const World& w){auto p=tide_test::SavePath("coastal_bytes");CHECK(w.Save(p));auto s=Read(p);std::remove(p.c_str());return s;}
static void LegacyRoundTrip(Scene scene,bool coop){
  World old;old.InitForLayout(20261106,LayoutId::Legacy);old.scene=scene;
  old.player=scene==Scene::Overworld?Vec2{160,236}:Vec2{80,72};
  old.coopOn=coop;old.coopPos=scene==Scene::Overworld?Vec2{168,236}:Vec2{112,64};
  old.money=1379;old.farm[47].tilled=true;old.farm[47].crop=CropId::Greens;old.farm[47].watered=true;
  auto s=Bytes(old);const auto header=s.find("layout_id 1\n");CHECK(header!=std::string::npos);
  s.erase(header,std::string("layout_id 1\n").size());s.replace(0,11,"CHAOjian 11");
  auto p=tide_test::SavePath("old_s11");Write(p,s);World now;now.Init(9);LayoutLoadReport r;
  CHECK(now.Load(p,&r));CHECK(r.code==LayoutLoadCode::Migrated&&r.sourceVersion==11&&now.layoutId==LayoutId::Coastal);
  CHECK(Read(p)==s);CHECK(now.money==1379&&now.farm[47].crop==CropId::Greens&&now.farm[47].watered);
  CHECK(now.rocks.size()==old.rocks.size()&&now.plots.size()==old.plots.size()&&now.fruitTrees.size()==old.fruitTrees.size());
  CHECK(now.scene==scene);if(scene!=Scene::Overworld){CHECK(Dist(now.player,old.player)==0);if(coop)CHECK(Dist(now.coopPos,old.coopPos)==0);}
  auto migrated=Bytes(now);auto dest=tide_test::SavePath("new_s12");Write(dest,migrated);World again;
  CHECK(again.Load(dest,&r));CHECK(r.code==LayoutLoadCode::Loaded&&r.sourceVersion==12&&r.movedEntities==0);
  CHECK(Bytes(again)==migrated);CHECK(Read(dest)==migrated);
  std::remove(p.c_str());std::remove(dest.c_str());
}
int main(){
  World w;w.Init(20261106);CHECK(w.layoutId==LayoutId::Coastal);CHECK(w.CanWalk(w.player));
  CHECK(Dist(w.player,Geometry(LayoutId::Coastal).playerSpawn)==0);
  for(int i=0;i<48;++i){auto p=FarmCellPos(i%8,i/8,w.layoutId);CHECK(w.Query(p,true).kind==InteractKind::Farm);CHECK(w.Query(p,true).index==i);}
  for(const auto& animal:w.AnimalPresences())if(animal.scene==Scene::Overworld){
    CHECK(animal.pos.x<=240&&animal.pos.x>=16);CHECK(w.CanWalk(animal.pos));
  }
  const std::pair<Place,InteractKind> places[]={
    {HomeRect(w.layoutId),InteractKind::DoorHome},{ShopRect(w.layoutId),InteractKind::DoorShop},
    {CoopRect(w.layoutId),InteractKind::DoorCoop},{BarnRect(w.layoutId),InteractKind::DoorBarn},
    {SmithRect(w.layoutId),InteractKind::DoorSmith},{CarpenterRect(w.layoutId),InteractKind::DoorCarpenter},
    {SaloonRect(w.layoutId),InteractKind::DoorSaloon},{HallRect(w.layoutId),InteractKind::DoorHall},
    {MuseumRect(w.layoutId),InteractKind::DoorMuseum},{ShippingBinPlace(w.layoutId),InteractKind::ShippingBin}};
  for(auto [p,k]:places){auto q=w.Query(p.pos,true);CHECK(q.kind==k);CHECK(w.CanWalk(p.pos));}
  // Path segments must use the same swept geometry as real movement.
  w.npcs.clear();w.clock.minute=600;w.forecast.weather=Weather::Clear;
  for(float h:{0.f,1.f}){w.tide.height=h;for(auto [p,k]:places){(void)k;
    auto route=FindPath(w,w.player,p.pos,2);CHECK(!route.empty());auto from=w.player;
    for(auto next:route){CHECK(w.CanTraverse(from,next));from=next;}}
    for(const auto& fish:Geometry(w.layoutId).fishingSites)if(fish.scene==Scene::Overworld){
      auto route=FindPath(w,w.player,fish.standing,2);CHECK(!route.empty());auto from=w.player;
      for(auto next:route){CHECK(w.CanTraverse(from,next));from=next;}
      CHECK(w.Query(fish.standing,true).kind==InteractKind::FishSpot);
    }
  }
  w.hasBoat=true;w.player=Geometry(w.layoutId).dockLand;w.tide.height=0;
  Interactable boat;boat.kind=InteractKind::Boat;
  w.Act(boat,nullptr);CHECK(w.inBoat&&Dist(w.player,Geometry(w.layoutId).dockWater)==0&&w.CanWalk(w.player));
  w.Act(boat,nullptr);CHECK(!w.inBoat&&w.CanWalk(w.player));
  w.forecast.weather=Weather::Typhoon;auto beforeBoat=w.player;w.Act(boat,nullptr);CHECK(!w.inBoat&&Dist(w.player,beforeBoat)==0);
  for(auto scene:{Scene::Overworld,Scene::Home,Scene::Mine,Scene::Skull}){LegacyRoundTrip(scene,false);LegacyRoundTrip(scene,true);}
  // New resources never sit on a boardwalk, without changing their RNG content.
  for(uint64_t seed=1;seed<=24;++seed){
    World coast,legacy;coast.Init(seed);legacy.InitForLayout(seed,LayoutId::Legacy);
    for(size_t i=0;i<coast.rocks.size();++i){
      CHECK(coast.rocks[i].hide==legacy.rocks[i].hide);
      for(const auto& surface:Geometry(coast.layoutId).walkSurfaces)CHECK(!GeometryContains(surface.polygon,coast.rocks[i].pos));
    }
  }
  for(int season=0;season<4;++season)for(int minute:{360,600,780,1080,1320})for(int id=0;id<int(NpcId::COUNT);++id){
    auto p=NpcPlaceAt(NpcId(id),{1,season*28+1,float(minute)},DayForecast{},true,0,LayoutId::Coastal);
    if(p.x>=0&&p.y>=200)CHECK(!GeometryBuildingContains(LayoutId::Coastal,p));
  }
  for(int version=1;version<=10;++version){
    const std::string file=(std::filesystem::path(__FILE__).parent_path()/"fixtures"/"save11"/("legacy-v"+std::to_string(version)+".txt")).string();
    const auto original=Read(file);World imported;LayoutLoadReport report;
    CHECK(!original.empty());CHECK(imported.Load(file,&report));
    CHECK(report.sourceVersion==version&&report.code==LayoutLoadCode::Migrated);
    CHECK(Read(file)==original);
  }
  { World quoted;quoted.Init(123);quoted.hasLegacyHeartArchive=true;
    quoted.legacyHeartArchiveNpc=NpcId::COUNT;quoted.legacyHeartArchiveText="story\nlayout_id 99\nseed 999";
    auto path=tide_test::SavePath("quoted_metadata");CHECK(quoted.Save(path));World loaded;LayoutLoadReport r;
    CHECK(loaded.Load(path,&r));CHECK(loaded.seed==quoted.seed&&loaded.legacyHeartArchiveText==quoted.legacyHeartArchiveText);
    std::remove(path.c_str());
  }
  World live;live.Init(42);live.thought="keep transient";auto before=Bytes(live);const auto original=Bytes(live);
  auto reject=[&](std::string data,LayoutLoadCode code){auto p=tide_test::SavePath("bad_s12");Write(p,data);LayoutLoadReport r;
    CHECK(!live.Load(p,&r));CHECK(r.code==code);CHECK(Bytes(live)==before);CHECK(live.thought=="keep transient");CHECK(Read(p)==data);std::remove(p.c_str());};
  auto unknown=original;unknown.replace(unknown.find("layout_id 2"),11,"layout_id 99");reject(unknown,LayoutLoadCode::UnknownLayout);
  auto future=original;future.replace(0,11,"CHAOjian 99");reject(future,LayoutLoadCode::UnsupportedVersion);
  auto missing=original;missing.erase(missing.find("layout_id 2\n"),12);reject(missing,LayoutLoadCode::InvalidSave);
  auto duplicate=original;duplicate.insert(duplicate.find("seed "),"layout_id 2\n");reject(duplicate,LayoutLoadCode::InvalidSave);
  auto malformed=original;malformed.replace(malformed.find("layout_id 2"),11,"layout_id 2 junk");reject(malformed,LayoutLoadCode::InvalidSave);
  CHECK(NpcPlaceAt(NpcId::Chen,{1,1,400},DayForecast{},false,0,LayoutId::Coastal).x==FindNpcAnchor(LayoutId::Coastal,"chen_dike")->pos.x);
  CHECK(NpcPlaceAt(NpcId::Qiang,{1,1,600},DayForecast{},false,0,LayoutId::Coastal).x==144);
  CHECK(NpcPlaceAt(NpcId::Lin,{1,1,600},DayForecast{},true,0,LayoutId::Coastal).x==156);
  {
    const auto expected=FindNpcAnchor(LayoutId::Coastal,"lin_flats")->pos;
    CHECK(Dist(NpcPlaceAt(NpcId::Lin,{1,1,540},DayForecast{},true,0,LayoutId::Coastal),expected)==0);
    CHECK(Dist(NpcPlaceAt(NpcId::Lin,{1,1,1019},DayForecast{},true,0,LayoutId::Coastal),expected)==0);
    CHECK(Dist(NpcPlaceAt(NpcId::Lin,{1,1,539},DayForecast{},true,0,LayoutId::Coastal),expected)>32);
    CHECK(Dist(NpcPlaceAt(NpcId::Lin,{1,1,1020},DayForecast{},true,0,LayoutId::Coastal),expected)>32);
    CHECK(Dist(NpcPlaceAt(NpcId::Lin,{1,1,600},DayForecast{},false,0,LayoutId::Coastal),expected)>32);
    CHECK(NpcPlaceAt(NpcId::Lin,{1,1,600},DayForecast{},true,0,LayoutId::Legacy).x==300);
  }
  CHECK(NpcPlaceAt(NpcId::Zhen,{1,1,700},DayForecast{},false,0,LayoutId::Coastal).y==286);
  { // Actual schedule and Query, with all NPCs/resources present.
    World town;town.Init(20261106);town.AdvanceTo(360,0);
    CHECK(town.forecast.chenFishes);
    auto npcIndex=[&](NpcId id){for(size_t n=0;n<town.npcs.size();++n)if(town.npcs[n].id==id)return int(n);return -1;};
    const int chen=npcIndex(NpcId::Chen),lin=npcIndex(NpcId::Lin);CHECK(chen>=0&&lin>=0);
    town.player=DikeSit(town.layoutId).pos;CHECK(town.CanWalk(town.player));
    CHECK(town.Query(town.player).kind==InteractKind::SitDike);
    {
      World seated = town;
      seated.Act(seated.Query(seated.player),nullptr);
      CHECK(seated.sitting && !seated.moving && seated.facing < -1.5f);
      seated.npcs[0].pos = seated.player;
      const auto stand = seated.Query(seated.player);
      CHECK(stand.kind==InteractKind::SitDike && std::string(stand.verb)=="起身");
      seated.Act(stand,nullptr);
      CHECK(!seated.sitting && seated.Query(seated.player).kind==InteractKind::Npc);
    }
    town.player=town.npcs[size_t(chen)].pos;auto q=town.Query(town.player);
    CHECK(town.CanWalk(town.player));CHECK(q.kind==InteractKind::Npc&&q.index==chen);
    CHECK(Dist(town.player,DikeSit(town.layoutId).pos)==16);
    int lowMinute=-1,highMinute=-1;
    for(int minute=540;minute<1010;++minute){
      auto t=ComputeTide({1,1,float(minute)},town.forecast.weather);
      if(t.flatsWalkable&&lowMinute<0)lowMinute=minute;
      if(!t.flatsWalkable&&highMinute<0)highMinute=minute;
    }
    CHECK(lowMinute>=0&&highMinute>=0);
    town.AdvanceTo(float(highMinute),0);town.player=MuseumRect(town.layoutId).pos;
    CHECK(town.CanWalk(town.player));CHECK(town.Query(town.player).kind==InteractKind::DoorMuseum);
    CHECK(Dist(town.npcs[size_t(lin)].pos,town.player)>0); // Existing safe offset already separates them.
    town.AdvanceTo(float(lowMinute),0);const auto target=town.npcs[size_t(lin)].pos;
    CHECK(Dist(target,FindNpcAnchor(town.layoutId,"lin_flats")->pos)==0);
    auto path=FindPath(town,Geometry(town.layoutId).playerSpawn,target,2);CHECK(!path.empty());
    auto at=Geometry(town.layoutId).playerSpawn;
    for(auto next:path){CHECK(town.CanTraverse(at,next));at=next;}
    town.player=target;q=town.Query(town.player);CHECK(q.kind==InteractKind::Npc&&q.index==lin);
    // Controlled persisted old-Coastal NPC pose. Load alone preserves all
    // serialized fields; a normal whole-minute Tick applies the current schedule.
    town.npcs[size_t(lin)].pos={430,146};town.lastVisitorMinute=int(town.clock.minute);
    const auto pathSave=tide_test::SavePath("npc_load_then_tick");CHECK(town.Save(pathSave));const auto oldBytes=Read(pathSave);
    World loaded;LayoutLoadReport r;CHECK(loaded.Load(pathSave,&r));CHECK(Bytes(loaded)==oldBytes);
    CHECK(loaded.npcs[size_t(lin)].pos.x==430);
    const auto npcBefore=loaded.npcs[size_t(lin)];loaded.Tick(.3f,true,1);
    CHECK(loaded.npcs[size_t(lin)].pos.x==156&&loaded.npcs[size_t(lin)].pos.y==136);
    CHECK(loaded.npcs[size_t(lin)].relation==npcBefore.relation&&loaded.npcs[size_t(lin)].lastTalkDay==npcBefore.lastTalkDay);
    CHECK(loaded.npcs[size_t(lin)].giftsThisWeek==npcBefore.giftsThisWeek&&loaded.npcs[size_t(lin)].visitingShop==npcBefore.visitingShop);
    std::remove(pathSave.c_str());
  }
  { // Chen's actual home schedule is separate from the morning dike station.
    World town;town.Init(20261106);const auto home=FindLandmark(town.layoutId,"chen_home")->pos;
    CHECK(Dist(NpcHome(NpcId::Chen,town.layoutId),home)==0);
    CHECK(NpcHome(NpcId::Chen,LayoutId::Legacy).x==88&&NpcHome(NpcId::Chen,LayoutId::Legacy).y==200);
    for(float minute:{299.f,509.f,510.f,745.f,1100.f}){
      town.AdvanceTo(minute,0);const auto pose=town.npcs[0].pos;
      if(minute>=300&&minute<510)CHECK(Dist(pose,FindNpcAnchor(town.layoutId,"chen_dike")->pos)==0);
      else CHECK(Dist(pose,home)==0);
      town.player=pose;CHECK(town.CanWalk(pose));const auto q=town.Query(pose);
      CHECK(q.kind==InteractKind::Npc&&q.index==0);
    }
    auto storm=town.forecast;storm.weather=Weather::Storm;storm.chenFishes=false;
    CHECK(Dist(NpcPlaceAt(NpcId::Chen,{1,1,360},storm,false,0,town.layoutId),home)==0);
    CHECK(town.Query(HomeRect(town.layoutId).pos).kind==InteractKind::DoorHome);
    CHECK(town.Query(ShopRect(town.layoutId).pos).kind==InteractKind::DoorShop);
    CHECK(town.Query(MuseumRect(town.layoutId).pos).kind==InteractKind::DoorMuseum);
  }
  { // New south-side ports exit outside their own and adjacent trigger circles.
    for(auto scene:{Scene::Sewer,Scene::Movie}){
      World town;town.Init(1);town.EnterScene(scene);town.player=InteriorDoor().pos;
      CHECK(town.Query(town.player).kind==InteractKind::DoorOut);town.Act(town.Query(town.player),nullptr);
      CHECK(town.scene==Scene::Overworld&&town.CanWalk(town.player));
      const auto own=town.PlayPlace(scene==Scene::Sewer?InteractKind::SewerStatue:InteractKind::MovieDoor);
      CHECK(Dist(town.player,own.pos)>own.radius);
      CHECK(town.Query(town.player).kind!=InteractKind::SewerStatue);
      CHECK(town.Query(town.player).kind!=InteractKind::MovieDoor);
      CHECK(town.Query(town.player,true).kind!=InteractKind::SewerStatue);
      CHECK(town.Query(town.player,true).kind!=InteractKind::MovieDoor);
    }
    World fest;fest.Init(20261027);fest.clock.day=71;fest.AdvanceTo(1080,0);
    fest.player=FestivalStallPlace(fest.layoutId).pos;CHECK(fest.Query(fest.player).kind==InteractKind::FestivalStall);
    for(size_t n=0;n<fest.npcs.size();++n){
      const auto& npc=fest.npcs[n];if(npc.pos.x<0||!NpcInTown(npc.id,GetSeason(fest.clock.day)))continue;
      CHECK(fest.CanWalk(npc.pos));CHECK(!GeometryBuildingContains(fest.layoutId,npc.pos));
      CHECK(Dist(npc.pos,FestivalStallPlace(fest.layoutId).pos)>15.f);
      CHECK(npc.pos.x<233 || npc.pos.x>277 || npc.pos.y>212);
      for(size_t j=0;j<n;++j) if(fest.npcs[j].pos.x>=0)
        CHECK(Dist(npc.pos,fest.npcs[j].pos)>9.f);
      const auto person=fest.Query(npc.pos);CHECK(person.kind==InteractKind::Npc&&person.index==int(n));
      const auto route=FindPath(fest,Geometry(fest.layoutId).playerSpawn,npc.pos,0);CHECK(!route.empty());
      fest.player=Geometry(fest.layoutId).playerSpawn;
      for(auto next:route){CHECK(fest.CanTraverse(fest.player,next));fest.player=next;}
      CHECK(Dist(fest.player,npc.pos)<.001f);
      fest.Act(fest.Query(fest.player),nullptr);CHECK(fest.npcs[n].lastTalkDay==fest.AbsDay());
    }
    fest.player=FestivalStallPlace(fest.layoutId).pos;
    const int before=fest.CountItem(ItemId::Keepsake);fest.Act(fest.Query(fest.player),nullptr);
    CHECK(fest.festLootDay==fest.AbsDay());CHECK(fest.CountItem(ItemId::Keepsake)>before);
  }
  std::printf("COASTAL_WORLD_RESULT checks=%d failures=%d\n",checks,failures);return failures?1:0;
}
