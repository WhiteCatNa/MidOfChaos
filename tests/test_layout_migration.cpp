#include "LayoutMigration.hpp"
#include "World.hpp"
#include <cmath>
#include <cstdio>
#include <filesystem>
#include <fstream>
#include <limits>
#include <sstream>

using namespace tide;
namespace {
int checks=0,failures=0;
#define CHECK(c) do { ++checks; if(!(c)) {++failures;std::printf("LAYOUT_MIGRATION_FAIL line=%d %s\n",__LINE__,#c);} } while(false)
bool same(Vec2 a,Vec2 b) {return a.x==b.x&&a.y==b.y;}
std::string serialized(const World& w) {
  static int sequence=0;
  const auto path=std::filesystem::temp_directory_path()/
      ("coastal-helper-"+std::to_string(reinterpret_cast<std::uintptr_t>(&w))+"-"+std::to_string(++sequence)+".txt");
  CHECK(w.Save(path.string()));
  std::ifstream in(path);std::ostringstream out;out<<in.rdbuf();
  std::filesystem::remove(path);return out.str();
}
bool only_recovery_xy(const World& before,World after) {
  after.player=before.player;after.coopPos=before.coopPos;after.overworldPos=before.overworldPos;
  if(after.fruitTrees.size()!=before.fruitTrees.size() || after.machines.size()!=before.machines.size() ||
      after.chests.size()!=before.chests.size() || after.plots.size()!=before.plots.size() ||
      after.rocks.size()!=before.rocks.size() || after.bubbles.size()!=before.bubbles.size() ||
      after.drift.size()!=before.drift.size()) return false;
  for(size_t i=0;i<after.fruitTrees.size();++i) after.fruitTrees[i].pos=before.fruitTrees[i].pos;
  for(size_t i=0;i<after.machines.size();++i) after.machines[i].pos=before.machines[i].pos;
  for(size_t i=0;i<after.chests.size();++i) after.chests[i].pos=before.chests[i].pos;
  for(size_t i=0;i<after.plots.size();++i) after.plots[i].pos=before.plots[i].pos;
  for(size_t i=0;i<after.rocks.size();++i) after.rocks[i].pos=before.rocks[i].pos;
  for(size_t i=0;i<after.bubbles.size();++i) after.bubbles[i].pos=before.bubbles[i].pos;
  for(size_t i=0;i<after.drift.size();++i) after.drift[i].pos=before.drift[i].pos;
  return serialized(before)==serialized(after);
}
World decoded() {
  World w;w.layoutId=LayoutId::Legacy;w.scene=Scene::Home;w.player={80,72};
  w.overworldPos=Geometry(LayoutId::Legacy).playerSpawn;
  w.money=1379;w.seed=20261106;w.clock.day=5;w.clock.minute=400;
  w.forecast.weather=Weather::Clear;w.tide.height=.4f;
  w.inv[3]={ItemId::GoldBar,7,3,2};w.bin[2]={ItemId::Milk,3,3,1};
  w.farm[0].crop=CropId::Greens;w.farm[0].stage=2;w.farm[0].watered=true;
  w.farm[47].crop=CropId::Melon;w.farm[47].quality=2;w.farm[47].sprinklerTier=3;
  w.machines.push_back({MachineKind::Hive,{40,316},ItemId::None,ItemId::Honey,2,6});
  w.machines.push_back({MachineKind::Jar,{112,316},ItemId::Fruit,ItemId::Pickle,3,8});
  FruitTree tree;tree.pos={172,308};tree.stage=2;tree.tapped=true;tree.sapReadyAbsDay=12;
  w.fruitTrees.push_back(tree);
  Chest exterior;exterior.scene=Scene::Overworld;exterior.pos={188,332};
  exterior.slots[7]={ItemId::CrystalOre,9,2,3};w.chests.push_back(exterior);
  Chest room;room.scene=Scene::Home;room.pos={128,64};room.slots[0]={ItemId::Wood,13,1,0};w.chests.push_back(room);
  Plot bed;bed.kind=PlotKind::ClamBed;bed.pos={196,120};bed.occupied=true;bed.growth=.72f;
  bed.lastTendDay=3;bed.crop=ItemId::Clam;w.plots.push_back(bed);
  Plot row;row.kind=PlotKind::OysterRack;row.pos={284,112};row.occupied=true;
  row.crop=ItemId::Oyster;w.plots.push_back(row); // Zero-height resource region.
  Rock rock;rock.pos={52,132};rock.flipped=true;rock.looted=true;rock.replaced=false;rock.hide=ItemId::Grouper;w.rocks.push_back(rock);
  w.bubbles.push_back({{476,146},true});w.drift.push_back({{304,178},ItemId::SeedAncient,true});
  Animal animal;animal.kind=AnimalKind::Dinosaur;animal.pos={96,80};animal.mood=73;
  animal.outside=true;animal.fed=true;w.barnAnimals.push_back(animal);
  MineRock ore;ore.pos={40,40};ore.drop=ItemId::GoldOre;ore.broken=true;w.mineRocks.push_back(ore);
  MineMob mob;mob.pos={88,44};mob.home={90,48};mob.attackTarget={72,64};mob.hp=12;w.mineMobs.push_back(mob);
  Npc npc;npc.id=NpcId::Chen;npc.pos={128,204};npc.relation=253;npc.giftsThisWeek=2;
  npc.lastTalkDay=3;npc.visitingShop=true;w.npcs.push_back(npc);
  return w;
}
void rich_and_idempotent() {
  auto w=decoded();const World old=w;LayoutLoadReport report;report.sourceVersion=11;
  CHECK(MigrateWorldLayout(w,LayoutId::Legacy,LayoutId::Coastal,&report));
  CHECK(w.layoutId==LayoutId::Coastal && report.code==LayoutLoadCode::Migrated);
  CHECK(report.sourceVersion==11 && report.sourceLayout==LayoutId::Legacy && report.destinationLayout==LayoutId::Coastal);
  CHECK(w.money==old.money && w.seed==old.seed && w.clock.day==old.clock.day && w.clock.minute==old.clock.minute);
  CHECK(w.inv[3].id==ItemId::GoldBar && w.inv[3].count==7 && w.inv[3].quality==2 && w.inv[3].day==3);
  CHECK(w.bin[2].count==3 && w.bin[2].quality==1);
  CHECK(w.farm[0].crop==CropId::Greens && w.farm[0].stage==2 && w.farm[0].watered);
  CHECK(w.farm[47].crop==CropId::Melon && w.farm[47].quality==2 && w.farm[47].sprinklerTier==3);
  CHECK(w.machines.size()==2 && w.machines[1].input==ItemId::Fruit && w.machines[1].output==ItemId::Pickle && w.machines[1].readyDay==8);
  CHECK(Dist(w.machines[0].pos,w.machines[1].pos)>=8);
  CHECK(w.fruitTrees.size()==1 && w.fruitTrees[0].stage==2 && w.fruitTrees[0].sapReadyAbsDay==12);
  CHECK(w.chests.size()==2 && w.chests[0].slots[7].count==9 && w.chests[0].slots[7].quality==3);
  CHECK(same(w.chests[1].pos,old.chests[1].pos) && w.chests[1].slots[0].count==13);
  CHECK(same(w.player,old.player) && same(w.coopPos,old.coopPos));
  CHECK(w.plots.size()==2 && w.plots[0].occupied && w.plots[0].growth==.72f && w.plots[0].lastTendDay==3);
  CHECK(w.plots[1].crop==ItemId::Oyster && w.plots[1].occupied);
  CHECK(w.rocks.size()==1 && w.rocks[0].flipped && w.rocks[0].looted && !w.rocks[0].replaced && w.rocks[0].hide==ItemId::Grouper);
  CHECK(w.bubbles[0].dug && w.drift[0].taken && w.drift[0].item==ItemId::SeedAncient);
  CHECK(same(w.barnAnimals[0].pos,old.barnAnimals[0].pos) && w.barnAnimals[0].outside && w.barnAnimals[0].mood==73);
  CHECK(same(w.mineRocks[0].pos,old.mineRocks[0].pos) && w.mineRocks[0].broken);
  CHECK(same(w.mineMobs[0].pos,old.mineMobs[0].pos) && same(w.mineMobs[0].home,old.mineMobs[0].home) && same(w.mineMobs[0].attackTarget,old.mineMobs[0].attackTarget));
  CHECK(w.npcs[0].id==old.npcs[0].id && w.npcs[0].relation==253 && w.npcs[0].lastTalkDay==3 && w.npcs[0].giftsThisWeek==2 && w.npcs[0].visitingShop);
  const World once=w;report.sourceVersion=12;
  CHECK(MigrateWorldLayout(w,LayoutId::Coastal,LayoutId::Coastal,&report));
  CHECK(report.code==LayoutLoadCode::Loaded && report.movedEntities==0 && !report.actorRepositioned && report.sourceVersion==12);
  CHECK(same(w.player,once.player) && same(w.overworldPos,once.overworldPos) && same(w.machines[0].pos,once.machines[0].pos) && same(w.npcs[0].pos,once.npcs[0].pos));
}
void rejects_and_collisions() {
  auto w=decoded();LayoutLoadReport r;r.sourceVersion=10;
  CHECK(!MigrateWorldLayout(w,LayoutId(99),LayoutId::Coastal,&r) && r.code==LayoutLoadCode::UnknownLayout && r.sourceVersion==10);
  CHECK(w.layoutId==LayoutId::Legacy && w.money==1379);
  CHECK(!MigrateWorldLayout(w,LayoutId::Coastal,LayoutId::Coastal,&r) && r.code==LayoutLoadCode::InvalidSave);
  auto reverse=decoded();reverse.layoutId=LayoutId::Coastal;
  CHECK(!MigrateWorldLayout(reverse,LayoutId::Coastal,LayoutId::Legacy,&r));
  auto one=decoded(),two=one;
  one.machines[1].pos=one.machines[0].pos;two=one;
  CHECK(MigrateWorldLayout(one,LayoutId::Legacy,LayoutId::Coastal,&r));
  CHECK(MigrateWorldLayout(two,LayoutId::Legacy,LayoutId::Coastal));
  CHECK(Dist(one.machines[0].pos,one.machines[1].pos)>=8 && same(one.machines[1].pos,two.machines[1].pos));
  auto invalid=decoded();invalid.player.x=std::numeric_limits<float>::quiet_NaN();
  CHECK(!MigrateWorldLayout(invalid,LayoutId::Legacy,LayoutId::Coastal,&r) && r.code==LayoutLoadCode::NoSafeActorPosition);
  // A caller discards this deliberately unplaceable candidate; collections
  // remain present, rather than being trimmed to make the migration succeed.
  auto full=decoded();full.machines.assign(1200,Machine{});
  for(auto& m:full.machines) {m.pos={100,300};m.output=ItemId::Honey;m.readyDay=9;}
  CHECK(!MigrateWorldLayout(full,LayoutId::Legacy,LayoutId::Coastal,&r) && r.code==LayoutLoadCode::PlacementConflict);
  CHECK(full.machines.size()==1200 && full.machines.back().output==ItemId::Honey && full.machines.back().readyDay==9);
}
void boat_domain() {
  auto w=decoded();w.scene=Scene::Overworld;w.hasBoat=true;w.inBoat=true;
  w.player=Geometry(LayoutId::Legacy).dockWater;w.tide.height=.85f;
  auto storm=w;LayoutLoadReport r;
  CHECK(MigrateWorldLayout(w,LayoutId::Legacy,LayoutId::Coastal,&r));
  CHECK(w.hasBoat && w.inBoat && same(w.player,Geometry(LayoutId::Coastal).dockWater));
  storm.forecast.weather=Weather::Typhoon;
  CHECK(MigrateWorldLayout(storm,LayoutId::Legacy,LayoutId::Coastal,&r));
  CHECK(storm.hasBoat && storm.inBoat);
  const auto& g=Geometry(LayoutId::Coastal);
  CHECK(GeometryWalkable(LayoutId::Coastal,Scene::Overworld,storm.player,Weather::Typhoon,true,
      g.deepTop+storm.tide.height*(g.dikeTop-g.deepTop+4),storm.seed));
  // Legacy boat mode permits stepping onto land and saving there. Preserve
  // that mode without forcing a legitimate shop-front actor back into ocean.
  auto land=decoded();land.scene=Scene::Overworld;land.hasBoat=true;land.inBoat=true;
  const auto* shop=FindLandmark(LayoutId::Legacy,"shop");
  const auto* newShop=FindLandmark(LayoutId::Coastal,"shop");
  CHECK(shop && newShop);
  if(shop && newShop) {
    land.player={shop->pos.x,shop->pos.y+6};
    CHECK(MigrateWorldLayout(land,LayoutId::Legacy,LayoutId::Coastal,&r));
    CHECK(same(land.player,{newShop->pos.x,newShop->pos.y+6}) && land.hasBoat && land.inBoat);
  }
  // At low water the old water-dock marker itself is exposed land. Its name
  // alone cannot be used to classify this saved actor as currently afloat.
  auto exposed=decoded();exposed.scene=Scene::Overworld;exposed.hasBoat=true;exposed.inBoat=true;
  exposed.player=Geometry(LayoutId::Legacy).dockWater;exposed.tide.height=0;
  const Vec2 oldPoint=exposed.player;
  CHECK(MigrateWorldLayout(exposed,LayoutId::Legacy,LayoutId::Coastal,&r));
  CHECK(same(exposed.player,oldPoint) && exposed.hasBoat && exposed.inBoat);
  auto bank=decoded();bank.scene=Scene::Overworld;bank.hasBoat=true;bank.inBoat=true;
  const auto& oldGeometry=Geometry(LayoutId::Legacy);
  bank.player={oldGeometry.fishingSites[2].standing.x-10,oldGeometry.fishingSites[2].standing.y};
  CHECK(GeometryWalkable(LayoutId::Legacy,Scene::Overworld,bank.player,Weather::Clear,false,
      oldGeometry.deepTop+bank.tide.height*(oldGeometry.dikeTop-oldGeometry.deepTop+4),bank.seed));
  CHECK(MigrateWorldLayout(bank,LayoutId::Legacy,LayoutId::Coastal,&r));
  CHECK(GeometryWalkable(LayoutId::Coastal,Scene::Overworld,bank.player,Weather::Clear,false,
      g.deepTop+bank.tide.height*(g.dikeTop-g.deepTop+4),bank.seed) && bank.hasBoat && bank.inBoat);
}
bool on_surface(Vec2 p) {
  for(const auto& s:Geometry(LayoutId::Coastal).walkSurfaces) if(GeometryContains(s.polygon,p)) return true;
  return false;
}
bool in_habitat(const char* id,Vec2 p) {
  for(const auto& r:Geometry(LayoutId::Coastal).resourceRegions) if(r.id==id)
    return p.x>=r.bounds.left && p.x<=r.bounds.right && p.y>=r.bounds.top && p.y<=r.bounds.bottom;
  return false;
}
void tidal_habitats() {
  // Controlled decoded legacy coordinates, including S9's freely persisted
  // resource XY. These are migration fixtures, not normal collection traces.
  for(int kind=0;kind<4;++kind) {
    auto w=decoded();w.plots.clear();w.rocks.clear();w.bubbles.clear();w.drift.clear();
    if(kind==0) {Rock x;x.pos={104,132};x.flipped=true;x.replaced=false;x.hide=ItemId::Grouper;w.rocks.push_back(x);}
    if(kind==1) w.bubbles.push_back({{104,132},true});
    if(kind==2) w.drift.push_back({{104,190},ItemId::SeedAncient,true});
    if(kind==3) {Plot x;x.kind=PlotKind::ClamBed;x.pos={104,132};x.occupied=true;x.growth=.72f;x.crop=ItemId::Clam;w.plots.push_back(x);}
    CHECK(MigrateWorldLayout(w,LayoutId::Legacy,LayoutId::Coastal));
    const Vec2 p=kind==0?w.rocks[0].pos:kind==1?w.bubbles[0].pos:kind==2?w.drift[0].pos:w.plots[0].pos;
    CHECK(!on_surface(p));
    CHECK(in_habitat(kind==0?"rocks":kind==1?"bubbles":kind==2?"drift_high":"clam_beds",p));
    if(kind==0) CHECK(w.rocks[0].flipped && !w.rocks[0].replaced && w.rocks[0].hide==ItemId::Grouper);
    if(kind==1) CHECK(w.bubbles[0].dug);
    if(kind==2) CHECK(w.drift[0].taken && w.drift[0].item==ItemId::SeedAncient);
    if(kind==3) CHECK(w.plots[0].occupied && w.plots[0].growth==.72f && w.plots[0].crop==ItemId::Clam);
  }
  auto full=decoded();full.rocks.assign(300,Rock{});
  for(auto& x:full.rocks) {x.pos={104,132};x.hide=ItemId::Grouper;x.looted=true;}
  LayoutLoadReport report;
  CHECK(!MigrateWorldLayout(full,LayoutId::Legacy,LayoutId::Coastal,&report) && report.code==LayoutLoadCode::PlacementConflict);
  CHECK(full.rocks.size()==300 && full.rocks.back().looted && full.rocks.back().hide==ItemId::Grouper);
}
void second_actor_domain() {
  auto room=decoded();room.coopOn=true;room.coopPos={112,64};room.coopFacing=.7f;room.coopMoving=true;
  LayoutLoadReport r;
  CHECK(MigrateWorldLayout(room,LayoutId::Legacy,LayoutId::Coastal,&r));
  CHECK(same(room.coopPos,{112,64}) && room.coopOn && room.coopMoving && room.coopFacing==.7f);
  auto unsafe=decoded();unsafe.coopOn=true;unsafe.coopPos={500,300};
  CHECK(MigrateWorldLayout(unsafe,LayoutId::Legacy,LayoutId::Coastal,&r));
  CHECK(GeometryWalkable(LayoutId::Coastal,Scene::Home,unsafe.coopPos,Weather::Clear,false,0,unsafe.seed));
  CHECK(r.actorRepositioned && unsafe.coopOn);
  auto mine=decoded();mine.scene=Scene::Mine;mine.coopOn=true;mine.coopPos={112,64};
  const Vec2 minePlayer=mine.player,minePartner=mine.coopPos;
  r.sourceVersion=9;
  CHECK(MigrateWorldLayout(mine,LayoutId::Legacy,LayoutId::Coastal,&r));
  CHECK(same(mine.player,minePlayer) && same(mine.coopPos,minePartner) && r.sourceVersion==9);
  auto outside=decoded();outside.scene=Scene::Overworld;outside.coopOn=true;
  const auto* oldShop=FindLandmark(LayoutId::Legacy,"shop");
  const auto* newShop=FindLandmark(LayoutId::Coastal,"shop");
  CHECK(oldShop && newShop);
  if(oldShop && newShop) {
    outside.player={oldShop->pos.x,oldShop->pos.y+6};
    outside.coopPos={oldShop->pos.x+8,oldShop->pos.y+6};
    CHECK(MigrateWorldLayout(outside,LayoutId::Legacy,LayoutId::Coastal,&r));
    CHECK(same(outside.player,{newShop->pos.x,newShop->pos.y+6}));
    CHECK(same(outside.coopPos,{newShop->pos.x+8,newShop->pos.y+6}) && outside.coopOn);
  }
}
void same_coastal_recovery() {
  World fresh;fresh.InitForLayout(20261106,LayoutId::Coastal);LayoutLoadReport r;r.sourceVersion=12;
  const std::string freshBytes=serialized(fresh);
  CHECK(MigrateWorldLayout(fresh,LayoutId::Coastal,LayoutId::Coastal,&r));
  CHECK(serialized(fresh)==freshBytes && r.code==LayoutLoadCode::Loaded && r.movedEntities==0 && !r.actorRepositioned);

  // Controlled low tide/kit inventory, followed by the actual placement API.
  // Being within 8 pixels of an interactable is legal, including boat on land.
  auto near=fresh;near.scene=Scene::Overworld;near.forecast.weather=Weather::Clear;near.tide.height=0;
  near.player={300,288};near.inv[0]={ItemId::HiveKit,1,0,0};
  CHECK(near.CanWalk(near.player));CHECK(near.TryPlaceMachine(MachineKind::Hive,nullptr));
  const std::string nearBytes=serialized(near);
  CHECK(MigrateWorldLayout(near,LayoutId::Coastal,LayoutId::Coastal,&r));
  CHECK(serialized(near)==nearBytes && r.movedEntities==0 && !r.actorRepositioned);
  near.player={52,132};near.rocks[0].pos={53,132};near.hasBoat=true;near.inBoat=true;
  const std::string rockBytes=serialized(near);
  CHECK(near.CanWalk(near.player));
  CHECK(MigrateWorldLayout(near,LayoutId::Coastal,LayoutId::Coastal,&r));
  CHECK(serialized(near)==rockBytes && r.movedEntities==0 && near.inBoat);
  // Weather/tide changes alone do not cause same-layout relocation.
  near.inBoat=false;near.tide.height=1;near.forecast.weather=Weather::Typhoon;
  const std::string tidalBytes=serialized(near);
  CHECK(MigrateWorldLayout(near,LayoutId::Coastal,LayoutId::Coastal,&r));
  CHECK(serialized(near)==tidalBytes && r.movedEntities==0);

  // Controlled decoded conflicts cover every exterior owner, not just player.
  auto conflict=fresh;conflict.scene=Scene::Overworld;conflict.coopOn=true;
  conflict.coopFacing=.7f;conflict.coopMoving=true;conflict.hasBoat=true;conflict.inBoat=true;
  const auto& base=Geometry(LayoutId::Coastal).buildingBases.front();
  const Vec2 blocked{base.pos.x,base.pos.y+(base.top+base.bottom)*.5f};
  conflict.player=conflict.coopPos=conflict.overworldPos=blocked;
  conflict.fruitTrees[0].pos=blocked;
  Machine machine;machine.pos=blocked;machine.output=ItemId::Honey;machine.readyDay=9;
  conflict.machines.push_back(machine);
  Chest chest;chest.scene=Scene::Overworld;chest.pos=blocked;chest.slots[0]={ItemId::GoldBar,3,4,2};
  conflict.chests.push_back(chest);
  conflict.rocks[0].pos={104,132};conflict.drift.push_back({{104,178},ItemId::SeedAncient,true});
  conflict.bubbles.push_back({{104,132},true});conflict.plots[0].pos={104,132};
  const World original=conflict;auto repeat=conflict;
  CHECK(MigrateWorldLayout(conflict,LayoutId::Coastal,LayoutId::Coastal,&r));
  CHECK(r.code==LayoutLoadCode::Loaded && r.sourceVersion==12 && r.movedEntities==10 && r.actorRepositioned);
  CHECK(conflict.CanWalk(conflict.player) && conflict.CanWalk(conflict.coopPos));
  CHECK(!GeometryBuildingContains(LayoutId::Coastal,conflict.overworldPos));
  CHECK(conflict.inBoat && conflict.hasBoat && conflict.coopOn && conflict.coopMoving && conflict.coopFacing==.7f);
  CHECK(!on_surface(conflict.rocks[0].pos) && in_habitat("rocks",conflict.rocks[0].pos));
  CHECK(!on_surface(conflict.drift[0].pos) && in_habitat("drift_low",conflict.drift[0].pos));
  CHECK(!on_surface(conflict.bubbles[0].pos) && in_habitat("bubbles",conflict.bubbles[0].pos));
  CHECK(!on_surface(conflict.plots[0].pos) && in_habitat("clam_beds",conflict.plots[0].pos));
  CHECK(only_recovery_xy(original,conflict));
  CHECK(MigrateWorldLayout(repeat,LayoutId::Coastal,LayoutId::Coastal));
  CHECK(serialized(repeat)==serialized(conflict));
  const std::string once=serialized(conflict);
  CHECK(MigrateWorldLayout(conflict,LayoutId::Coastal,LayoutId::Coastal,&r));
  CHECK(serialized(conflict)==once && r.movedEntities==0 && !r.actorRepositioned);

  auto room=original;room.scene=Scene::Mine;room.player={80,72};room.coopPos={112,64};
  CHECK(MigrateWorldLayout(room,LayoutId::Coastal,LayoutId::Coastal,&r));
  CHECK(same(room.player,{80,72}) && same(room.coopPos,{112,64}) && !same(room.overworldPos,blocked));
  room.scene=Scene::Home;room.coopPos={500,300};
  CHECK(MigrateWorldLayout(room,LayoutId::Coastal,LayoutId::Coastal,&r));
  CHECK(same(room.player,{80,72}) && !same(room.coopPos,{500,300}) && r.actorRepositioned && r.movedEntities==1);
  room.coopOn=false;room.coopPos={500,300};const std::string dormant=serialized(room);
  CHECK(MigrateWorldLayout(room,LayoutId::Coastal,LayoutId::Coastal,&r));
  CHECK(serialized(room)==dormant && r.movedEntities==0);
  auto invalid=fresh;invalid.player.x=std::numeric_limits<float>::quiet_NaN();
  CHECK(!MigrateWorldLayout(invalid,LayoutId::Coastal,LayoutId::Coastal,&r) && r.code==LayoutLoadCode::NoSafeActorPosition);
  auto full=fresh;full.rocks.assign(300,Rock{});
  for(auto& x:full.rocks) {x.pos={104,132};x.looted=true;}
  const World unplaceable=full;
  CHECK(!MigrateWorldLayout(full,LayoutId::Coastal,LayoutId::Coastal,&r) && r.code==LayoutLoadCode::PlacementConflict);
  CHECK(full.rocks.size()==300 && full.rocks.back().looted);
  const std::string fileBytes=serialized(unplaceable);
  const auto badPath=std::filesystem::temp_directory_path()/
      ("coastal-helper-reject-"+std::to_string(reinterpret_cast<std::uintptr_t>(&full))+".txt");
  {std::ofstream out(badPath);out<<fileBytes;}
  World live;live.InitForLayout(20261112,LayoutId::Coastal);const std::string liveBytes=serialized(live);
  CHECK(!live.Load(badPath.string(),&r) && r.code==LayoutLoadCode::PlacementConflict);
  CHECK(serialized(live)==liveBytes);
  std::ifstream input(badPath);std::ostringstream unchanged;unchanged<<input.rdbuf();
  CHECK(unchanged.str()==fileBytes);std::filesystem::remove(badPath);
}
// Previously legal feet from the original Coastal streets. Confirm the
// player, a second character, household goods and real social state survive
// a v12 -> v12 load into the new public buildings and four residential courts.
void street_recovery() {
  const Vec2 sites[]={{248,289},{342,215},{402,228},{481,226},{340,302},{498,275},
                      {397,332},{449,330},{549,224},{586,236}};
  World game;game.InitForLayout(20261106,LayoutId::Coastal);
  const auto scratch=std::filesystem::temp_directory_path()/
      ("coastal-courtyard-"+std::to_string(reinterpret_cast<std::uintptr_t>(&game))+".txt");
  for(const Vec2 at:sites) {
    World old=game;
    CHECK(!old.CanWalk(at)&&GeometryBuildingContains(old.layoutId,at));
    old.coopOn=true;
    old.player=old.overworldPos=old.coopPos=at;
    auto& worker=old.npcs[size_t(NpcId::Qiang)];
    worker.pos=at;worker.relation=52;worker.giftsThisWeek=1;
    Machine hive;hive.kind=MachineKind::Hive;hive.pos=at;hive.output=ItemId::Honey;hive.readyDay=9;
    old.machines.push_back(hive);
    Chest chest;chest.scene=Scene::Overworld;chest.pos=at;chest.slots[0]={ItemId::GoldBar,3,4,2};
    old.chests.push_back(chest);
    const auto input=serialized(old);
    CHECK(old.Save(scratch.string()));
    LayoutLoadReport r;
    World live;
    CHECK(live.Load(scratch.string(),&r));
    if(live.npcs.size()!=old.npcs.size()) {CHECK(false);continue;}
    const auto& found=live.npcs[size_t(NpcId::Qiang)];
    CHECK(r.code==LayoutLoadCode::Loaded && r.sourceVersion==12 &&
          r.actorRepositioned && r.movedEntities==6);
    CHECK(live.CanWalk(live.player)&&live.CanWalk(live.coopPos)&&live.CanWalk(live.overworldPos));
    CHECK(Dist(live.player,live.coopPos)>=8.f && Dist(found.pos,live.coopPos)>=8.f);
    CHECK(live.CanWalk(live.machines.back().pos)&&live.CanWalk(live.chests.back().pos));
    CHECK(live.CanWalk(found.pos)&&Dist(found.pos,at)<32.f&&Dist(found.pos,live.player)>=8.f);
    CHECK(found.id==NpcId::Qiang && found.relation==52 && found.giftsThisWeek==1);
    // Restoring the one expected pedestrian coordinate should account for
    // every remaining byte (including hidden IDs, crop cells and slot metadata).
    auto normalized=live;normalized.npcs[size_t(NpcId::Qiang)].pos=at;
    CHECK(only_recovery_xy(old,normalized));
    {std::ifstream f(scratch);std::ostringstream contents;contents<<f.rdbuf();CHECK(contents.str()==input);}
    const auto once=serialized(live);
    CHECK(live.Save(scratch.string()));
    World second;
    CHECK(second.Load(scratch.string(),&r));
    CHECK(once==serialized(second)&&r.movedEntities==0&&!r.actorRepositioned);
  }
  std::filesystem::remove(scratch);
  // One legal co-op partner at the shop must keep the front step.
  World queue=game;
  queue.scene=Scene::Overworld;
  queue.coopOn=true;queue.coopPos={210,237.5f};queue.player={210,232.5f};
  LayoutLoadReport result;
  CHECK(MigrateWorldLayout(queue,LayoutId::Coastal,LayoutId::Coastal,&result));
  CHECK(same(queue.coopPos,{210,237.5f})&&same(queue.player,{202,237.5f}));
  CHECK(result.actorRepositioned && result.movedEntities==1);
  // Every nearby step taken: check the exact nearest free grid point.
  queue.npcs[0].pos={202,237.5f};queue.npcs[1].pos={218,237.5f};
  queue.player={210,232.5f};
  CHECK(MigrateWorldLayout(queue,LayoutId::Coastal,LayoutId::Coastal,&result));
  CHECK(same(queue.player,{212,228}) && same(queue.coopPos,{210,237.5f}));
  CHECK(result.actorRepositioned && result.movedEntities==1);
  CHECK(same(queue.npcs[0].pos,{202,237.5f})&&same(queue.npcs[1].pos,{218,237.5f}));
  // A blocked NPC alone is a moved entity, not a player relocation.
  game.npcs[size_t(NpcId::Qiang)].pos=sites[0];
  LayoutLoadReport r;
  CHECK(MigrateWorldLayout(game,LayoutId::Coastal,LayoutId::Coastal,&r));
  CHECK(!r.actorRepositioned && r.movedEntities==1 && game.CanWalk(game.npcs[size_t(NpcId::Qiang)].pos));
}

void actual_shed_save(const char* fixture,const char* output) {
  World w;LayoutLoadReport r;CHECK(w.Load(fixture,&r));
  CHECK(r.code==LayoutLoadCode::Loaded && r.sourceVersion==12 && r.sourceLayout==LayoutId::Coastal && r.destinationLayout==LayoutId::Coastal);
  CHECK(w.CanWalk(w.player) && !same(w.player,{154,184}));
  CHECK(r.movedEntities==1 && r.actorRepositioned);
  std::printf("SHED_RECOVERY player=%.9g,%.9g moved=%d actor=%d\n",w.player.x,w.player.y,r.movedEntities,int(r.actorRepositioned));
  CHECK(w.Save(output));const std::string once=serialized(w);
  World second;CHECK(second.Load(output,&r));
  CHECK(serialized(second)==once && r.movedEntities==0 && !r.actorRepositioned);
}
void actual_legal_save(const char* fixture) {
  std::ifstream input(fixture);std::ostringstream bytes;bytes<<input.rdbuf();
  World w;LayoutLoadReport r;CHECK(w.Load(fixture,&r));
  CHECK(r.code==LayoutLoadCode::Loaded && r.movedEntities==0 && !r.actorRepositioned);
  CHECK(serialized(w)==bytes.str());
}
}
int main(int argc,char** argv) {
  rich_and_idempotent();rejects_and_collisions();boat_domain();second_actor_domain();tidal_habitats();
  same_coastal_recovery();street_recovery();
  if(argc>=3) actual_shed_save(argv[1],argv[2]);
  for(int i=3;i<argc;++i) actual_legal_save(argv[i]);
  std::printf("LAYOUT_MIGRATION_RESULT checks=%d failures=%d\n",checks,failures);
  return failures?1:0;
}
