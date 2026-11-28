#include "Geometry.hpp"
#include <cmath>
#include <cstdio>
#include <limits>
#include <queue>
#include <set>
#include <stdexcept>
using namespace tide;
static int checks=0,failures=0;
#define CHECK(x) do{++checks;if(!(x)){++failures;std::printf("FAIL %d: %s\n",__LINE__,#x);}}while(0)
static bool Walk(Vec2 p,float water=188,Weather weather=Weather::Clear,bool boat=false){
  return GeometryWalkable(LayoutId::Coastal,Scene::Overworld,p,weather,boat,water,20261106);
}
static std::vector<bool> Reachable(float water,Weather weather){
  constexpr int cols=321,rows=181;
  std::vector<bool> seen(cols*rows,false);std::queue<std::pair<int,int>> q;
  const auto spawn=Geometry(LayoutId::Coastal).playerSpawn;
  int sx=int(spawn.x/2),sy=int(spawn.y/2);seen[sy*cols+sx]=true;q.push({sx,sy});
  while(!q.empty()){
    auto [x,y]=q.front();q.pop();
    for(auto [dx,dy]:{std::pair<int,int>{1,0},{-1,0},{0,1},{0,-1}}){
      int nx=x+dx,ny=y+dy;if(nx<0||ny<0||nx>=cols||ny>=rows||seen[ny*cols+nx])continue;
      if(!GeometryCanTraverse(LayoutId::Coastal,Scene::Overworld,{float(x*2),float(y*2)},
          {float(nx*2),float(ny*2)},weather,false,water,20261106))continue;
      seen[ny*cols+nx]=true;q.push({nx,ny});
    }
  }
  return seen;
}
// Roads are visual strokes, so verify their full width and junction graph rather
// than treating a clear centreline as proof that their banks avoid water/houses.
static float RoadDistance(Vec2 p,Vec2 a,Vec2 b){
  auto d=b-a;float n=d.x*d.x+d.y*d.y;
  float t=n>0?std::max(0.f,std::min(1.f,((p.x-a.x)*d.x+(p.y-a.y)*d.y)/n)):0;
  return Dist(p,a+d*t);
}
static void NaturalRoads(){
  const auto& g=Geometry(LayoutId::Coastal);std::set<std::string> ids;
  auto clear=[](Vec2 p){return Walk(p)&&!(p.x>=24&&p.x<=88&&p.y>=262&&p.y<=310);};
  for(const auto& road:g.roads){
    CHECK(ids.insert(road.id).second);CHECK(road.width>=3&&road.width<=8);CHECK(road.points.size()>=2);
    bool stroke=true,gradual=true;
    for(size_t i=1;i<road.points.size();++i){
      auto a=road.points[i-1],b=road.points[i],d=b-a;float len=Dist(a,b);
      if(!(len>0)){stroke=false;continue;}Vec2 normal{-d.y/len,d.x/len};
      for(int j=0;j<=int(std::ceil(len));++j)for(float side:{-1.f,-.5f,0.f,.5f,1.f})
        stroke=clear(a+d*(float(j)/std::ceil(len))+normal*(side*road.width*.5f))&&stroke;
      if(i+1<road.points.size()){
        auto next=road.points[i+1]-b;float nextLen=Dist(b,road.points[i+1]);
        // No sudden right-angle corners on authored earthen lanes.
        gradual=nextLen>0&&(d.x*next.x+d.y*next.y)/(len*nextLen)>.5f&&gradual;
      }
    }
    for(auto at:road.points)for(int j=0;j<16;++j){float angle=float(j)*6.2831853f/16;
      stroke=clear(at+Vec2{std::cos(angle),std::sin(angle)}*(road.width*.5f))&&stroke;}
    if(!stroke)std::printf("ROAD_STROKE_FAIL %s\n",road.id.c_str());
    CHECK(stroke);CHECK(gradual);
  }
  std::set<size_t> connected{0};bool grew=true;
  while(grew){grew=false;for(size_t i=0;i<g.roads.size();++i)if(!connected.count(i)){
    bool meets=false;for(auto j:connected)for(auto a:g.roads[i].points)for(auto b:g.roads[j].points)
      if(Dist(a,b)<.001f)meets=true;
    if(meets){connected.insert(i);grew=true;}
  }}
  CHECK(connected.size()==g.roads.size());
  auto served=[&](Vec2 at){
    for(const auto& road:g.roads)for(size_t i=1;i<road.points.size();++i)
      if(RoadDistance(at,road.points[i-1],road.points[i])<=road.width*.5f)return true;
    return false;
  };
  for(const char* id:{"home","shipping","coop","barn","greenhouse","boatyard","dock","shop",
      "hall","board","saloon","museum","smith","carpenter","joja","mine","bus","quarry","movie"})
    CHECK(served(FindLandmark(LayoutId::Coastal,id)->pos));
  for(size_t i=0;i<3;++i)CHECK(served(g.fishingSites[i].standing));
}
int main(){
  NaturalRoads();
  CHECK(KnownLayoutId(1)&&KnownLayoutId(2)&&!KnownLayoutId(0)&&!KnownLayoutId(3));
  bool rejected=false;try{Geometry(static_cast<LayoutId>(99));}catch(const std::invalid_argument&){rejected=true;}CHECK(rejected);
  const auto& g=Geometry(LayoutId::Coastal);const auto& old=Geometry(LayoutId::Legacy);
  CHECK(g.layoutId==LayoutId::Coastal&&old.layoutId==LayoutId::Legacy);
  CHECK(old.playerSpawn.x==160&&old.playerSpawn.y==236);
  CHECK(FindLandmark(LayoutId::Legacy,"dock")->pos.y==224);
  CHECK(g.landmarks.size()==old.landmarks.size()+3);CHECK(g.buildingBases.size()>old.buildingBases.size());
  std::set<std::string> ids;
  for(const auto& p:g.landmarks){CHECK(ids.insert(p.id).second);CHECK(p.id=="boatyard_shed"||p.id=="chen_home"||p.id=="shan_mine_work"||FindLandmark(LayoutId::Legacy,p.id)!=nullptr);
    CHECK(std::isfinite(p.pos.x)&&std::isfinite(p.pos.y));CHECK(p.pos.x>=12&&p.pos.x<=628&&p.pos.y>=24&&p.pos.y<=348);}
  CHECK(FindLandmark(LayoutId::Coastal,"missing")==nullptr);
  CHECK(FindLandmark(LayoutId::Coastal,"boatyard")->pos.x!=FindLandmark(LayoutId::Coastal,"carpenter")->pos.x);
  CHECK(FindLandmark(LayoutId::Coastal,"shell_bed")->pos.x>320);
  CHECK(g.roads.size()>=6&&g.waterBodies.size()==3&&g.walkSurfaces.size()==2);
  for(int r=0;r<6;++r)for(int c=0;c<8;++c){auto a=GeometryFarmCell(LayoutId::Coastal,c,r),b=GeometryFarmCell(LayoutId::Legacy,c,r);
    CHECK(a.x==b.x&&a.y==b.y+6);CHECK(Walk(a));}
  for(const auto& base:g.buildingBases){Vec2 inside{base.pos.x+(base.left+base.right)*.5f,base.pos.y+(base.top+base.bottom)*.5f};
    CHECK(!Walk(inside));CHECK(Walk({base.pos.x,base.pos.y+2}));
    CHECK(!GeometryCanTraverse(LayoutId::Coastal,Scene::Overworld,{inside.x-40,inside.y},{inside.x+40,inside.y},Weather::Clear,false,56,20261106));}
  const auto* shed=FindLandmark(LayoutId::Coastal,"boatyard_shed");
  const auto* work=FindNpcAnchor(LayoutId::Coastal,"qiang_boatyard");
  CHECK(shed&&work);CHECK(work->pos.x==144&&work->pos.y==214);
  CHECK(shed->pos.x-35.5f>110.f+7.f); // pier edge + half actor sprite
  CHECK(shed->pos.y<196.f); // measured shop visual top
  CHECK(work->pos.y-14.f>shed->pos.y); // entire work-station actor in front
  bool shedBase=false;for(const auto& b:g.buildingBases)if(b.id=="boatyard"){
    shedBase=true;CHECK(b.pos.x==shed->pos.x&&b.pos.y==shed->pos.y);
    CHECK(b.pos.x+b.right<210.f-15.f); // shop base starts at195
  }
  CHECK(shedBase);
  for(const auto& road:g.roads)for(size_t i=1;i<road.points.size();++i){
    CHECK(GeometryCanTraverse(LayoutId::Coastal,Scene::Overworld,road.points[i-1],road.points[i],Weather::Clear,false,188.f,20261106));
  }
  for(float water:{56.f,188.f}){
    auto reachable=Reachable(water,Weather::Clear);
    auto reached=[&](Vec2 p){return reachable[int(std::round(p.y/2))*321+int(std::round(p.x/2))];};
    CHECK(reached(g.dockLand));CHECK(Walk(g.dockLand,water));
    CHECK(Walk(g.dockWater,water,Weather::Clear,true));
    CHECK(g.dockWater.y<GeometryWaterline(LayoutId::Coastal,water,g.dockWater.x,20261106));
    for(const auto& p:g.landmarks)if(p.pos.y>=200){CHECK(reached({p.pos.x,p.pos.y+2}));}
    for(size_t i=0;i<3;++i){const auto& fish=g.fishingSites[i];CHECK(Walk(fish.standing,water));CHECK(reached(fish.standing));
      bool inWater=false;for(const auto& body:g.waterBodies)if(body.id==fish.waterBodyId){
        CHECK(body.kind==fish.kind);inWater=GeometryContains(body.polygon,fish.cast);}
      CHECK(inWater);if(fish.kind==FishSpotKind::Ocean)CHECK(fish.cast.y<GeometryWaterline(LayoutId::Coastal,water,fish.cast.x,20261106));
    }
  }
  const auto* lin=FindNpcAnchor(LayoutId::Coastal,"lin_flats");
  const GeometryRegion* rocks=nullptr;for(const auto& r:g.resourceRegions)if(r.id=="rocks")rocks=&r;
  CHECK(lin&&rocks);CHECK(lin->pos.x>rocks->bounds.right+11.f);
  CHECK(lin->pos.x-rocks->bounds.right<lin->radius);
  CHECK(lin->pos.y>=rocks->bounds.top&&lin->pos.y<=rocks->bounds.bottom);
  CHECK(lin->pos.y<shed->pos.y-44.f);
  for(const auto& surface:g.walkSurfaces)CHECK(!GeometryContains(surface.polygon,lin->pos));
  const float lowLimit=g.deepTop+.47f*(g.dikeTop-g.deepTop+4.f);
  for(uint64_t seed=1;seed<=64;++seed)
    CHECK(GeometryWalkable(LayoutId::Coastal,Scene::Overworld,lin->pos,Weather::Clear,false,lowLimit,seed));
  auto lowReach=Reachable(lowLimit,Weather::Clear);
  CHECK(lowReach[int(lin->pos.y/2)*321+int(lin->pos.x/2)]);
  const WaterBody* river=nullptr;for(const auto& body:g.waterBodies)if(body.id=="river")river=&body;
  CHECK(river);CHECK(GeometryContains(river->polygon,{244,0}));CHECK(GeometryContains(river->polygon,{244,96}));
  CHECK(GeometryContains(river->polygon,{242,180}));
  for(uint64_t seed=1;seed<=64;++seed){
    const float shore=GeometryWaterline(LayoutId::Coastal,g.deepTop,244,seed);
    CHECK(shore>0);CHECK(GeometryContains(river->polygon,{244,std::min(shore,96.f)*.5f}));
  }
  const auto home=FindLandmark(LayoutId::Coastal,"chen_home")->pos;
  CHECK(home.x==102&&home.y==220);CHECK(Walk(home));
  CHECK(!Walk({116,140},188));CHECK(Walk({104,140},188));
  CHECK(!GeometryCanTraverse(LayoutId::Coastal,Scene::Overworld,{104,200},{116,140},Weather::Clear,false,188,20261106));
  CHECK(!Walk(g.dockLand,188,Weather::Typhoon));CHECK(!Walk(g.dockWater,188,Weather::Typhoon,true));
  CHECK(Walk({104,194},188,Weather::Typhoon));CHECK(!Walk(g.fishingSites[1].standing,188,Weather::Typhoon));
  CHECK(!Walk(g.fishingSites[2].cast,56));CHECK(Walk(g.fishingSites[2].standing,56));
  CHECK(!Walk({NAN,250}));CHECK(!Walk({60,INFINITY}));CHECK(!Walk({11,250}));
  CHECK(!GeometryCanTraverse(LayoutId::Coastal,Scene::Overworld,{INFINITY,250},{60,248},Weather::Clear,false,56,1));
  std::vector<Vec2> concave{{0,0},{10,0},{10,4},{4,4},{4,10},{0,10}};
  CHECK(GeometryContains(concave,{2,8}));CHECK(!GeometryContains(concave,{8,8}));CHECK(GeometryContains(concave,{4,8}));
  CHECK(GeometryMapLegacyPoint(LayoutId::Coastal,{-999,-999}).x==-999);
  CHECK(GeometryMapLegacyPoint(LayoutId::Coastal,{100,130}).y==130);
  std::printf("GEOMETRY_TESTS checks=%d failures=%d\n",checks,failures);return failures?1:0;
}
