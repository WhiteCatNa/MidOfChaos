#include "Geometry.hpp"
#include <algorithm>
#include <cmath>
#include <stdexcept>
#include <limits>

namespace tide {
namespace {
const GeometryLandmark& Required(const WorldGeometry& g,const std::string& id){
  for(const auto& p:g.landmarks)if(p.id==id)return p;
  throw std::logic_error("Missing geometry landmark: "+id);
}
void Move(WorldGeometry& g,const std::string& id,Vec2 at){
  for(auto& p:g.landmarks)if(p.id==id){p.pos=at;return;}
  throw std::logic_error("Unknown geometry landmark override: "+id);
}
WorldGeometry LegacyGeometry(){
  WorldGeometry g;
  auto add=[&](const char* id,Vec2 p,float radius){g.landmarks.push_back({id,Scene::Overworld,p,radius,{0,1}});};
#include "LegacyGeometry.inc"
  auto base=[&](const char* id,float l,float r,float t,float b){g.buildingBases.push_back({id,Required(g,id).pos,l,r,t,b});};
  base("home",-15,15,-12,-3);base("shop",-15,15,-12,-3);base("saloon",-15,15,-12,-3);
  base("coop",-11.5f,12.5f,-12,-3);base("barn",-12,12,-11,-3);
  base("museum",-19,19,-12,-3);base("smith",-24.5f,18.5f,-12,-3);
  g.npcAnchors={{"chen_dike",NpcId::Chen,{128,204},24},{"lin_flats",NpcId::Lin,{300,130},32},
    {"qiang_boatyard",NpcId::Qiang,{340,228},24},{"zhen_day",NpcId::Zhen,{248,220},24},
    {"zhen_evening",NpcId::Zhen,{248,236},24}};
  g.fishingSites={{"fish_ocean",Scene::Overworld,FishSpotKind::Ocean,{144,220},{144,120},12,"ocean"},
    {"fish_river",Scene::Overworld,FishSpotKind::River,{100,180},{100,170},12,"river"},
    {"fish_lake",Scene::Overworld,FishSpotKind::Lake,{240,304},{240,294},12,"lake"},
    {"fish_mine",Scene::Mine,FishSpotKind::Mine,{40,80},{32,80},10,"mine"},
    {"fish_skull",Scene::Skull,FishSpotKind::Mine,{40,80},{32,80},10,"skull"},
    {"fish_sewer",Scene::Sewer,FishSpotKind::Sewer,{112,72},{120,72},10,"sewer"},
    {"fish_desert",Scene::Desert,FishSpotKind::Desert,{80,50},{80,40},10,"desert"}};
  g.resourceRegions={{"clam_beds",{196,120,228,136}},{"oyster_racks",{268,112,316,112}},
    {"seaweed_ropes",{268,144,316,144}},{"deep_plots",{88,64,112,76}},
    {"rocks",{24,108,144,160}},{"bubbles",{400,112,620,160}},
    {"shell_bubbles",{500,128,540,152}},{"drift_low",{24,172,604,184}},
    {"drift_high",{40,190,580,198}},{"production",{16,248,200,348}}};
  return g;
}
WorldGeometry CoastalGeometry(){
  WorldGeometry g=LegacyGeometry();g.layoutId=LayoutId::Coastal;
  // Authored coastal placements are kept in this one catalogue. No View-side authority.
#include "CoastalGeometry.inc"
  for(auto& b:g.buildingBases)
    b.pos=Required(g,b.id=="boatyard"?"boatyard_shed":b.id).pos;
  return g;
}
float SegmentDistance(Vec2 p,Vec2 a,Vec2 b){
  const float x=b.x-a.x,y=b.y-a.y,n=x*x+y*y;
  const float t=n>0?std::clamp(((p.x-a.x)*x+(p.y-a.y)*y)/n,0.f,1.f):0;
  return Dist(p,{a.x+t*x,a.y+t*y});
}
bool SegmentIntersects(Vec2 from,Vec2 to,const GeometryBuildingBase& b){
  const float l=b.pos.x+b.left,r=b.pos.x+b.right,t=b.pos.y+b.top,bot=b.pos.y+b.bottom;
  if(from.x>l&&from.x<r&&from.y>t&&from.y<bot)return false; // Existing embedded actor can step out.
  double low=0,high=1;
  for(int axis=0;axis<2;++axis){
    const double origin=axis?from.y:from.x,direction=(axis?to.y:to.x)-origin;
    const double minimum=axis?t:l,maximum=axis?bot:r;
    if(std::abs(direction)<1e-9){if(origin<=minimum||origin>=maximum)return false;}
    else {double a=(minimum-origin)/direction,c=(maximum-origin)/direction;if(a>c)std::swap(a,c);
      low=std::max(low,a);high=std::min(high,c);if(high<=low)return false;}
  }
  return high>low;
}
}

bool KnownLayoutId(int id){return id==int(LayoutId::Legacy)||id==int(LayoutId::Coastal);}
const WorldGeometry& Geometry(LayoutId id){
  static const WorldGeometry legacy=LegacyGeometry(),coastal=CoastalGeometry();
  if(id==LayoutId::Legacy)return legacy;
  if(id==LayoutId::Coastal)return coastal;
  throw std::invalid_argument("Unknown layout id");
}
const GeometryLandmark* FindLandmark(LayoutId id,const std::string& key){
  for(const auto& p:Geometry(id).landmarks)if(p.id==key)return &p;
  return nullptr;
}
const GeometryNpcAnchor* FindNpcAnchor(LayoutId id,const std::string& key){
  for(const auto& p:Geometry(id).npcAnchors)if(p.id==key)return &p;
  return nullptr;
}
bool GeometryContains(const std::vector<Vec2>& polygon,Vec2 at){
  if(polygon.size()<3)return false;
  bool inside=false;
  for(size_t i=0,j=polygon.size()-1;i<polygon.size();j=i++){
    const auto a=polygon[i],b=polygon[j];if(SegmentDistance(at,a,b)<1e-5f)return true;
    if((a.y>at.y)!=(b.y>at.y) && at.x<(b.x-a.x)*(at.y-a.y)/(b.y-a.y)+a.x)inside=!inside;
  }
  return inside;
}
bool GeometryBuildingContains(LayoutId id,Vec2 at,float margin){
  for(const auto& b:Geometry(id).buildingBases)
    if(at.x>b.pos.x+b.left-margin&&at.x<b.pos.x+b.right+margin&&
       at.y>b.pos.y+b.top-margin&&at.y<b.pos.y+b.bottom+margin)return true;
  return false;
}
float GeometryWaterline(LayoutId id,float base,float x,uint64_t seed){
  return std::min(Geometry(id).dikeTop,base+ShoreJog(x,seed));
}
bool GeometryWalkable(LayoutId id,Scene scene,Vec2 at,Weather weather,bool inBoat,float base,uint64_t seed){
  if(!std::isfinite(at.x)||!std::isfinite(at.y)||!std::isfinite(base))return false;
  if(scene!=Scene::Overworld)return at.x>=16&&at.x<=kRoomW-16&&at.y>=24&&at.y<=kRoomH-16;
  const auto& g=Geometry(id);
  if(at.x<g.bounds.left+12||at.x>g.bounds.right-12||at.y<g.bounds.top+24||at.y>g.bounds.bottom-12)return false;
  if(weather==Weather::Typhoon&&at.y<g.dikeTop)return false;
  if(id==LayoutId::Coastal&&GeometryBuildingContains(id,at))return false;
  if(id==LayoutId::Coastal&&!inBoat)
    for(const auto& p:g.walkSurfaces)if(GeometryContains(p.polygon,at))return true;
  const float water=GeometryWaterline(id,base,at.x,seed);
  if(at.y<water)return inBoat&&at.y>g.deepTop-8;
  if(at.y<g.flatsTop&&!inBoat)return false;
  if(id==LayoutId::Coastal)
    for(const auto& body:g.waterBodies)if(body.kind!=FishSpotKind::Ocean&&GeometryContains(body.polygon,at))return inBoat;
  return true;
}
bool GeometryCanTraverse(LayoutId id,Scene scene,Vec2 from,Vec2 to,Weather weather,bool inBoat,float base,uint64_t seed){
  if(!std::isfinite(from.x)||!std::isfinite(from.y)||!GeometryWalkable(id,scene,to,weather,inBoat,base,seed))return false;
  if(scene==Scene::Overworld)for(const auto& b:Geometry(id).buildingBases)if(SegmentIntersects(from,to,b))return false;
  const float distance=Dist(from,to);if(distance>2048)return false;
  const int n=std::max(1,int(std::ceil(distance/.5f)));bool reached=GeometryWalkable(id,scene,from,weather,inBoat,base,seed);
  for(int i=1;i<n;++i){Vec2 p{from.x+(to.x-from.x)*float(i)/n,from.y+(to.y-from.y)*float(i)/n};
    if(GeometryWalkable(id,scene,p,weather,inBoat,base,seed))reached=true;else if(reached)return false;}
  return true;
}
Vec2 GeometryFarmCell(LayoutId id,int col,int row){const auto& g=Geometry(id);return {g.farmOrigin.x+col*g.cellSize+g.cellSize*.5f,g.farmOrigin.y+row*g.cellSize+g.cellSize*.5f};}
Vec2 GeometryMapLegacyPoint(LayoutId destination,Vec2 at){
  if(destination==LayoutId::Legacy||at.x<0||at.y<0)return at;
  const auto& old=Geometry(LayoutId::Legacy);
  // Exact semantic stations (including the dike) move before district hints.
  for(const auto& p:old.landmarks)if(p.pos.x==at.x&&p.pos.y==at.y){
    const auto* target=FindLandmark(destination,p.id);if(target)return target->pos;
  }
  // Keep tidal habitat coordinates; land entities use their nearest semantic district anchor.
  if(at.y<old.villageTop)return at;
  const GeometryLandmark* nearest=nullptr;float distance=std::numeric_limits<float>::max();
  for(const auto& p:old.landmarks){if(p.scene!=Scene::Overworld||p.pos.y<old.villageTop)continue;
    const auto* target=FindLandmark(destination,p.id);if(!target)continue;
    const float d=Dist(at,p.pos);if(d<distance){distance=d;nearest=&p;}}
  if(!nearest)return at;
  const auto* target=FindLandmark(destination,nearest->id);
  return {at.x+target->pos.x-nearest->pos.x,at.y+target->pos.y-nearest->pos.y};
}
const char* LayoutLoadCodeName(LayoutLoadCode code){
  switch(code){case LayoutLoadCode::Loaded:return "loaded";case LayoutLoadCode::Migrated:return "migrated";
    case LayoutLoadCode::InvalidSave:return "invalid_save";case LayoutLoadCode::UnsupportedVersion:return "unsupported_version";
    case LayoutLoadCode::UnknownLayout:return "unknown_layout";case LayoutLoadCode::PlacementConflict:return "placement_conflict";
    case LayoutLoadCode::NoSafeActorPosition:return "no_safe_actor_position";}
  return "invalid_save";
}
} // namespace tide
