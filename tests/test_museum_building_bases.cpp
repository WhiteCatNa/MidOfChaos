#include "World.hpp"
#include <cstdio>
#include <cstring>
using namespace tide;
namespace {
int checks=0,failures=0;
#define CHECK(c) do { ++checks; if (!(c)) { ++failures; std::printf("MUSEUM_BASE_FAIL line=%d %s\n",__LINE__,#c); } } while(false)
bool same(Vec2 a,Vec2 b){return a.x==b.x && a.y==b.y;}
void shared_contract(LayoutId layout) {
  const auto bases=SharedBuildingBases(layout);
  CHECK(bases.size()==7);
  const BuildingBase old[]={{HomeRect(layout).pos,-15,15,-12,-3},{ShopRect(layout).pos,-15,15,-12,-3},
    {SaloonRect(layout).pos,-15,15,-12,-3},{CoopRect(layout).pos,-11.5f,12.5f,-12,-3},{BarnRect(layout).pos,-12,12,-11,-3}};
  for(int i=0;i<5;++i) {
    CHECK(same(bases[i].pos,old[i].pos));
    CHECK(bases[i].left==old[i].left && bases[i].right==old[i].right && bases[i].top==old[i].top && bases[i].bottom==old[i].bottom);
  }
  for(const auto& place:{MuseumRect(layout),SmithRect(layout)}) {
    int matches=0;
    for(const auto& base:bases) if(same(base.pos,place.pos)) ++matches;
    CHECK(matches==1);
    CHECK(!SharedBuildingContains(place.pos,0.f,layout));
    World w;w.InitForLayout(1111,layout);w.scene=Scene::Overworld;w.forecast.weather=Weather::Clear;
    CHECK(w.CanWalk(place.pos));
  }
}
// Approved by integration owner from the frozen sprites and WorldView anchor/snap.
// The vertical depth deliberately follows the existing shared building convention.
void new_geometry(LayoutId layout) {
  const BuildingBase expected[]={{MuseumRect(layout).pos,-19,19,-12,-3},{SmithRect(layout).pos,-24.5f,18.5f,-12,-3}};
  const auto bases=SharedBuildingBases(layout);
  for(const auto& want:expected) {
    const BuildingBase* found=nullptr;
    for(const auto& b:bases) if(same(b.pos,want.pos)) found=&b;
    CHECK(found);if(!found)continue;
    CHECK(found->left==want.left && found->right==want.right && found->top==want.top && found->bottom==want.bottom);
    const float l=want.pos.x+want.left,r=want.pos.x+want.right,t=want.pos.y+want.top,b=want.pos.y+want.bottom;
    const float x=(l+r)*.5f,y=(t+b)*.5f;
    CHECK(SharedBuildingContains({x,y},0.f,layout));
    CHECK(!SharedBuildingContains({l,y},0.f,layout) && SharedBuildingContains({l+.125f,y},0.f,layout));
    CHECK(!SharedBuildingContains({r,y},0.f,layout) && SharedBuildingContains({r-.125f,y},0.f,layout));
    CHECK(!SharedBuildingContains({x,t},0.f,layout) && SharedBuildingContains({x,t+.125f},0.f,layout));
    CHECK(!SharedBuildingContains({x,b},0.f,layout) && SharedBuildingContains({x,b-.125f},0.f,layout));
    CHECK(!SharedBuildingContains({l-4,y},4,layout) && SharedBuildingContains({l-3.5f,y},4,layout));
    CHECK(!SharedBuildingContains({r+4,y},4,layout) && SharedBuildingContains({r+3.5f,y},4,layout));
    CHECK(!SharedBuildingContains({x,t-4},4,layout) && SharedBuildingContains({x,t-3.5f},4,layout));
    CHECK(!SharedBuildingContains({x,b+4},4,layout) && SharedBuildingContains({x,b+3.5f},4,layout));
    World w;w.InitForLayout(1111,layout);w.scene=Scene::Overworld;w.forecast.weather=Weather::Clear;
    // Legacy keeps its old terrain contract; Coastal shares solid bases with Bridge.
    CHECK(w.CanWalk({x,y})==(layout==LayoutId::Legacy));
    for(float approach:{0.f,4.f,8.f}) {
      const Vec2 at{want.pos.x,want.pos.y+approach};
      CHECK(w.CanWalk(at) && !SharedBuildingContains(at,0.f,layout));
    }
    w.player=want.pos;
    const auto target=w.Query(w.player);
    const bool museum=same(want.pos,MuseumRect(layout).pos);
    CHECK(target.kind==(museum?InteractKind::DoorMuseum:InteractKind::DoorSmith));
    w.Act(target,nullptr);CHECK(w.scene==(museum?Scene::Museum:Scene::Smith));
    w.ExitInterior();CHECK(w.scene==Scene::Overworld && w.CanWalk(w.player) && !SharedBuildingContains(w.player,0.f,layout));
  }
}
World pasture() {
  World w;w.Init(9234);w.scene=Scene::Overworld;w.clock.day=1;w.clock.minute=360;w.forecast.weather=Weather::Clear;
  Animal chicken;chicken.pos={48,48};chicken.outside=true;
  Animal cow=chicken;cow.kind=AnimalKind::Cow;w.coopAnimals.assign(128,chicken);w.barnAnimals.assign(128,cow);
  return w;
}
void shared_pasture(bool dump=false) {
  World w=pasture();const auto presences=w.AnimalPresences();
  if(dump) {
    for(const auto& p:presences)std::printf("%d %d %d %.1f %.1f\n",p.ref.area,p.ref.index,int(p.scene),p.pos.x,p.pos.y);
    return;
  }
  CHECK(presences.size()==256);int outside=0;
  for(const auto& p:presences)if(p.scene==Scene::Overworld) {
    ++outside;CHECK(w.CanWalk(p.pos) && !SharedBuildingContains(p.pos,4));
  }
  CHECK(outside>0 && outside<=105);
  // Display allocation must leave serialized animals untouched.
  CHECK(w.coopAnimals.size()==128 && w.barnAnimals.size()==128);
  CHECK(w.coopAnimals[0].outside && w.barnAnimals[0].outside && same(w.coopAnimals[0].pos,{48,48}));
}
}
int main(int argc,char** argv){if(argc==2 && std::strcmp(argv[1],"--presences")==0){shared_pasture(true);return 0;}for(auto layout:{LayoutId::Legacy,LayoutId::Coastal}){shared_contract(layout);new_geometry(layout);}shared_pasture();std::printf("MUSEUM_BASE_RESULT checks=%d failures=%d\n",checks,failures);return failures?1:0;}
