#include "Geometry.hpp"
#include <algorithm>
#include <cmath>
#include <limits>
#include <stdexcept>
#include <string_view>
#include <utility>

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
struct FlatBox {
  float l = 0, r = 0, t = 0, b = 0;
};

struct CompiledPolygon {
  const std::vector<Vec2>* poly = nullptr;
  float minX = 0, maxX = 0, minY = 0, maxY = 0;
  bool isRect = false;
  bool closesInTyphoon = false;
  FishSpotKind kind = FishSpotKind::Ocean;
};

CompiledPolygon BuildCompiledPolygon(const std::vector<Vec2>& poly, FishSpotKind kind,
                                     bool closesInTyphoon = false) {
  CompiledPolygon cp;
  cp.poly = &poly;
  cp.kind = kind;
  cp.closesInTyphoon = closesInTyphoon;
  if (poly.empty()) return cp;
  cp.minX = cp.maxX = poly[0].x;
  cp.minY = cp.maxY = poly[0].y;
  for (size_t i = 1; i < poly.size(); ++i) {
    if (poly[i].x < cp.minX) cp.minX = poly[i].x;
    if (poly[i].x > cp.maxX) cp.maxX = poly[i].x;
    if (poly[i].y < cp.minY) cp.minY = poly[i].y;
    if (poly[i].y > cp.maxY) cp.maxY = poly[i].y;
  }
  if (poly.size() == 4 && cp.minX < cp.maxX && cp.minY < cp.maxY) {
    bool ok = true;
    int cornerMask = 0;
    for (size_t i = 0; i < 4; ++i) {
      const Vec2 a = poly[i];
      const Vec2 b = poly[(i + 1) & 3];
      const bool xIsMin = (a.x == cp.minX);
      const bool xIsMax = (a.x == cp.maxX);
      const bool yIsMin = (a.y == cp.minY);
      const bool yIsMax = (a.y == cp.maxY);
      if ((!xIsMin && !xIsMax) || (!yIsMin && !yIsMax)) {
        ok = false;
        break;
      }
      if ((a.x != b.x && a.y != b.y) || (a.x == b.x && a.y == b.y)) {
        ok = false;
        break;
      }
      cornerMask |= 1 << ((xIsMax ? 1 : 0) | (yIsMax ? 2 : 0));
    }
    cp.isRect = ok && (cornerMask == 0xF);
  }
  return cp;
}

struct CompiledGeometry {
  WorldGeometry world;
  std::vector<FlatBox> buildings;
  float bldgMinX = 0, bldgMaxX = 0, bldgMinY = 0, bldgMaxY = 0;
  bool hasBuildings = false;
  std::vector<CompiledPolygon> walkSurfaces;
  std::vector<CompiledPolygon> nonOceanWater;
  std::vector<std::pair<std::string_view, const GeometryLandmark*>> landmarkIndex;
  std::vector<std::pair<std::string_view, const GeometryNpcAnchor*>> npcAnchorIndex;

  explicit CompiledGeometry(WorldGeometry&& w) : world(std::move(w)) {
    Compile();
  }
  CompiledGeometry(const CompiledGeometry&) = delete;
  CompiledGeometry& operator=(const CompiledGeometry&) = delete;
  CompiledGeometry(CompiledGeometry&&) = delete;
  CompiledGeometry& operator=(CompiledGeometry&&) = delete;

 private:
  void Compile() {
    buildings.reserve(world.buildingBases.size());
    for (const auto& b : world.buildingBases) {
      FlatBox box{b.pos.x + b.left, b.pos.x + b.right, b.pos.y + b.top, b.pos.y + b.bottom};
      if (!hasBuildings) {
        bldgMinX = box.l;
        bldgMaxX = box.r;
        bldgMinY = box.t;
        bldgMaxY = box.b;
        hasBuildings = true;
      } else {
        if (box.l < bldgMinX) bldgMinX = box.l;
        if (box.r > bldgMaxX) bldgMaxX = box.r;
        if (box.t < bldgMinY) bldgMinY = box.t;
        if (box.b > bldgMaxY) bldgMaxY = box.b;
      }
      buildings.push_back(box);
    }
    walkSurfaces.reserve(world.walkSurfaces.size());
    for (const auto& s : world.walkSurfaces) {
      walkSurfaces.push_back(BuildCompiledPolygon(s.polygon, FishSpotKind::Ocean, s.closesInTyphoon));
    }
    nonOceanWater.reserve(world.waterBodies.size());
    for (const auto& wb : world.waterBodies) {
      if (wb.kind != FishSpotKind::Ocean) {
        nonOceanWater.push_back(BuildCompiledPolygon(wb.polygon, wb.kind));
      }
    }
    landmarkIndex.reserve(world.landmarks.size());
    for (const auto& p : world.landmarks) {
      landmarkIndex.emplace_back(std::string_view(p.id), &p);
    }
    std::sort(landmarkIndex.begin(), landmarkIndex.end(),
              [](const auto& a, const auto& b) { return a.first < b.first; });
    npcAnchorIndex.reserve(world.npcAnchors.size());
    for (const auto& p : world.npcAnchors) {
      npcAnchorIndex.emplace_back(std::string_view(p.id), &p);
    }
    std::sort(npcAnchorIndex.begin(), npcAnchorIndex.end(),
              [](const auto& a, const auto& b) { return a.first < b.first; });
  }
};

const CompiledGeometry& Compiled(LayoutId id) {
  static const CompiledGeometry legacy(LegacyGeometry());
  static const CompiledGeometry coastal(CoastalGeometry());
  if (id == LayoutId::Legacy) return legacy;
  if (id == LayoutId::Coastal) return coastal;
  throw std::invalid_argument("Unknown layout id");
}

const GeometryLandmark* FindLandmarkView(LayoutId id, std::string_view key) {
  const auto& idx = Compiled(id).landmarkIndex;
  auto it = std::lower_bound(
      idx.begin(), idx.end(), key,
      [](const auto& entry, std::string_view k) { return entry.first < k; });
  if (it != idx.end() && it->first == key) return it->second;
  return nullptr;
}

const GeometryNpcAnchor* FindNpcAnchorView(LayoutId id, std::string_view key) {
  const auto& idx = Compiled(id).npcAnchorIndex;
  auto it = std::lower_bound(
      idx.begin(), idx.end(), key,
      [](const auto& entry, std::string_view k) { return entry.first < k; });
  if (it != idx.end() && it->first == key) return it->second;
  return nullptr;
}

inline double SegmentDistanceSq(Vec2 p, Vec2 a, Vec2 b) {
  const double ax = a.x, ay = a.y;
  const double bx = b.x, by = b.y;
  const double px = p.x, py = p.y;
  const double x = bx - ax, y = by - ay;
  const double n = x * x + y * y;
  double t = 0.0;
  if (n > 0.0) {
    t = ((px - ax) * x + (py - ay) * y) / n;
    if (t < 0.0) t = 0.0;
    else if (t > 1.0) t = 1.0;
  }
  const double dx = px - (ax + t * x);
  const double dy = py - (ay + t * y);
  return dx * dx + dy * dy;
}

inline bool CompiledContains(const CompiledPolygon& cp, Vec2 at) {
  if (cp.isRect) {
    return at.x >= cp.minX && at.x <= cp.maxX && at.y >= cp.minY && at.y <= cp.maxY;
  }
  if (at.x < cp.minX - 1e-4f || at.x > cp.maxX + 1e-4f ||
      at.y < cp.minY - 1e-4f || at.y > cp.maxY + 1e-4f) {
    return false;
  }
  return GeometryContains(*cp.poly, at);
}

inline bool BuildingContainsCompiled(const CompiledGeometry& cg, Vec2 at, float margin) {
  if (!cg.hasBuildings) return false;
  if (!(at.x > cg.bldgMinX - margin && at.x < cg.bldgMaxX + margin &&
        at.y > cg.bldgMinY - margin && at.y < cg.bldgMaxY + margin)) {
    return false;
  }
  for (const auto& b : cg.buildings) {
    if (at.x > b.l - margin && at.x < b.r + margin &&
        at.y > b.t - margin && at.y < b.b + margin) {
      return true;
    }
  }
  return false;
}

bool SegmentIntersectsBox(Vec2 from, Vec2 to, const FlatBox& b) {
  if (from.x > b.l && from.x < b.r && from.y > b.t && from.y < b.b)
    return false;  // Existing embedded actor can step out.
  const float segMinX = from.x < to.x ? from.x : to.x;
  const float segMaxX = from.x > to.x ? from.x : to.x;
  const float segMinY = from.y < to.y ? from.y : to.y;
  const float segMaxY = from.y > to.y ? from.y : to.y;
  if (segMaxX <= b.l || segMinX >= b.r || segMaxY <= b.t || segMinY >= b.b) return false;
  double low = 0.0, high = 1.0;
  for (int axis = 0; axis < 2; ++axis) {
    const double origin = axis ? from.y : from.x;
    const double direction = (axis ? to.y : to.x) - origin;
    const double minimum = axis ? b.t : b.l;
    const double maximum = axis ? b.b : b.r;
    if (std::abs(direction) < 1e-9) {
      if (origin <= minimum || origin >= maximum) return false;
    } else {
      double a = (minimum - origin) / direction;
      double c = (maximum - origin) / direction;
      if (a > c) std::swap(a, c);
      low = std::max(low, a);
      high = std::min(high, c);
      if (high <= low) return false;
    }
  }
  return high > low;
}

bool WalkableCompiled(const CompiledGeometry& cg, LayoutId id, Scene scene, Vec2 at,
                      Weather weather, bool inBoat, float base, uint64_t seed,
                      bool checkBuildings = true, const float* fixedWater = nullptr) {
  if (!std::isfinite(at.x) || !std::isfinite(at.y) || !std::isfinite(base)) return false;
  if (scene != Scene::Overworld) {
    return at.x >= 16.f && at.x <= kRoomW - 16.f && at.y >= 24.f && at.y <= kRoomH - 16.f;
  }
  const auto& g = cg.world;
  if (at.x < g.bounds.left + 12.f || at.x > g.bounds.right - 12.f ||
      at.y < g.bounds.top + 24.f || at.y > g.bounds.bottom - 12.f) {
    return false;
  }
  if (weather == Weather::Typhoon && at.y < g.dikeTop) return false;
  if (at.y <= g.deepTop - 8.f) return false;
  if (checkBuildings && id == LayoutId::Coastal && BuildingContainsCompiled(cg, at, 0.f)) {
    return false;
  }
  if (id == LayoutId::Coastal && !inBoat) {
    for (const auto& s : cg.walkSurfaces) {
      if (weather == Weather::Typhoon && s.closesInTyphoon) continue;
      if (CompiledContains(s, at)) return true;
    }
  }
  if (at.y < g.dikeTop) {
    bool underWater = false;
    if (fixedWater) {
      underWater = (at.y < *fixedWater);
    } else if (at.y < base - 45.5f) {
      underWater = true;
    } else if (at.y < base + 51.5f) {
      const float water = std::min(g.dikeTop, base + ShoreJog(at.x, seed));
      underWater = (at.y < water);
    }
    if (underWater) return inBoat;
    if (at.y < g.flatsTop && !inBoat) return false;
  }
  if (id == LayoutId::Coastal) {
    for (const auto& body : cg.nonOceanWater) {
      if (CompiledContains(body, at)) return inBoat;
    }
  }
  return true;
}
}

bool KnownLayoutId(int id){return id==int(LayoutId::Legacy)||id==int(LayoutId::Coastal);}
const WorldGeometry& Geometry(LayoutId id){
  return Compiled(id).world;
}
const GeometryLandmark* FindLandmark(LayoutId id,const std::string& key){
  return FindLandmarkView(id, key);
}
const GeometryLandmark* FindLandmark(LayoutId id,const char* key){
  return key ? FindLandmarkView(id, key) : nullptr;
}
const GeometryNpcAnchor* FindNpcAnchor(LayoutId id,const std::string& key){
  return FindNpcAnchorView(id, key);
}
const GeometryNpcAnchor* FindNpcAnchor(LayoutId id,const char* key){
  return key ? FindNpcAnchorView(id, key) : nullptr;
}
bool GeometryContains(const std::vector<Vec2>& polygon,Vec2 at){
  if(polygon.size()<3||!std::isfinite(at.x)||!std::isfinite(at.y))return false;
  bool inside=false;
  for(size_t i=0,j=polygon.size()-1;i<polygon.size();j=i++){
    const auto a=polygon[i],b=polygon[j];
    const float minX=a.x<b.x?a.x:b.x,maxX=a.x>b.x?a.x:b.x;
    const float minY=a.y<b.y?a.y:b.y,maxY=a.y>b.y?a.y:b.y;
    if(at.x>=minX-1e-4f&&at.x<=maxX+1e-4f&&at.y>=minY-1e-4f&&at.y<=maxY+1e-4f){
      if(SegmentDistanceSq(at,a,b)<=1e-8)return true;
    }
    if((a.y>at.y)!=(b.y>at.y)){
      const double crossX=(double(b.x)-double(a.x))*(double(at.y)-double(a.y))/
                          (double(b.y)-double(a.y))+double(a.x);
      if(double(at.x)<crossX)inside=!inside;
    }
  }
  return inside;
}
bool GeometryBuildingContains(LayoutId id,Vec2 at,float margin){
  return BuildingContainsCompiled(Compiled(id), at, margin);
}
float GeometryWaterline(LayoutId id,float base,float x,uint64_t seed){
  const float dike=Compiled(id).world.dikeTop;
  if(!std::isfinite(base)||!std::isfinite(x))return dike;
  return std::min(dike,base+ShoreJog(x,seed));
}
bool GeometryWalkable(LayoutId id,Scene scene,Vec2 at,Weather weather,bool inBoat,float base,uint64_t seed){
  if(scene!=Scene::Overworld){
    if(!std::isfinite(at.x)||!std::isfinite(at.y)||!std::isfinite(base))return false;
    return at.x>=16.f&&at.x<=kRoomW-16.f&&at.y>=24.f&&at.y<=kRoomH-16.f;
  }
  return WalkableCompiled(Compiled(id),id,scene,at,weather,inBoat,base,seed);
}
bool GeometryCanTraverse(LayoutId id,Scene scene,Vec2 from,Vec2 to,Weather weather,bool inBoat,float base,uint64_t seed){
  if(!std::isfinite(from.x)||!std::isfinite(from.y)||!std::isfinite(base))return false;
  if(scene!=Scene::Overworld){
    if(!std::isfinite(to.x)||!std::isfinite(to.y))return false;
    if(!(to.x>=16.f&&to.x<=kRoomW-16.f&&to.y>=24.f&&to.y<=kRoomH-16.f))return false;
    const float dx=to.x-from.x,dy=to.y-from.y;
    return (dx*dx+dy*dy)<=2048.f*2048.f;
  }
  const auto& cg=Compiled(id);
  if(!WalkableCompiled(cg,id,scene,to,weather,inBoat,base,seed))return false;
  const float dx=to.x-from.x,dy=to.y-from.y;
  const float distSq=dx*dx+dy*dy;
  if(!(distSq<=2048.f*2048.f))return false;
  const float segMinX=from.x<to.x?from.x:to.x;
  const float segMaxX=from.x>to.x?from.x:to.x;
  const float segMinY=from.y<to.y?from.y:to.y;
  const float segMaxY=from.y>to.y?from.y:to.y;
  const bool segHitsBldgBbox=cg.hasBuildings&&
      segMaxX>cg.bldgMinX&&segMinX<cg.bldgMaxX&&
      segMaxY>cg.bldgMinY&&segMinY<cg.bldgMaxY;
  if(id==LayoutId::Coastal&&segHitsBldgBbox){
    for(const auto& b:cg.buildings)if(SegmentIntersectsBox(from,to,b))return false;
  }
  const auto& g=cg.world;
  const bool fromInBounds=
      from.x>=g.bounds.left+12.f&&from.x<=g.bounds.right-12.f&&
      from.y>=g.bounds.top+24.f&&from.y<=g.bounds.bottom-12.f;
  const bool fromInBldg=
      (id==LayoutId::Coastal)&&segHitsBldgBbox&&BuildingContainsCompiled(cg,from,0.f);
  // Convex rectangular walk-surface fast path (e.g. sea_pier, river_approach):
  // when both endpoints lie inside the same rectangular deck and the segment is
  // clear of buildings and typhoon/deep restrictions, every point is walkable.
  if(id==LayoutId::Coastal&&!inBoat&&fromInBounds&&!fromInBldg&&
     segMinY>g.deepTop-8.f&&(weather!=Weather::Typhoon||segMinY>=g.dikeTop)){
    for(const auto& s:cg.walkSurfaces){
      if(weather==Weather::Typhoon&&s.closesInTyphoon)continue;
      if(s.isRect&&CompiledContains(s,from)&&CompiledContains(s,to))return true;
    }
  }
  // Dry-village and exposed-flats convex fast path: when the whole segment is
  // guaranteed clear of ocean water, typhoon closure, and buildings, and misses
  // all non-ocean water body bboxes, every interior sample is walkable.
  const bool dryOfOcean=(segMinY>=g.dikeTop)||
      (weather!=Weather::Typhoon&&segMinY>=g.flatsTop&&segMinY>=base+51.5f);
  if(dryOfOcean&&fromInBounds&&!fromInBldg){
    if(id!=LayoutId::Coastal){
      return true;
    }
    bool hitsWaterBbox=false;
    for(const auto& body:cg.nonOceanWater){
      if(segMaxX>=body.minX-1e-4f&&segMinX<=body.maxX+1e-4f&&
         segMaxY>=body.minY-1e-4f&&segMinY<=body.maxY+1e-4f){
        hitsWaterBbox=true;
        break;
      }
    }
    if(!hitsWaterBbox)return true;
  }
  const float distance=std::sqrt(distSq);
  const int n=std::max(1,int(std::ceil(distance/.5f)));
  const bool checkBuildings=(id==LayoutId::Coastal)&&segHitsBldgBbox;
  float cachedWater=0.f;
  const float* fixedWater=nullptr;
  if(from.x==to.x&&segMinY<g.dikeTop&&segMaxY>=base-45.5f&&segMinY<base+51.5f){
    cachedWater=std::min(g.dikeTop,base+ShoreJog(from.x,seed));
    fixedWater=&cachedWater;
  }
  bool reached=WalkableCompiled(cg,id,scene,from,weather,inBoat,base,seed,checkBuildings,fixedWater);
  for(int i=1;i<n;++i){
    Vec2 p{from.x+dx*float(i)/n,from.y+dy*float(i)/n};
    if(WalkableCompiled(cg,id,scene,p,weather,inBoat,base,seed,checkBuildings,fixedWater))reached=true;
    else if(reached)return false;
  }
  return true;
}
Vec2 GeometryFarmCell(LayoutId id,int col,int row){const auto& g=Compiled(id).world;return {g.farmOrigin.x+col*g.cellSize+g.cellSize*.5f,g.farmOrigin.y+row*g.cellSize+g.cellSize*.5f};}
Vec2 GeometryMapLegacyPoint(LayoutId destination,Vec2 at){
  if(destination==LayoutId::Legacy||!std::isfinite(at.x)||!std::isfinite(at.y)||at.x<0||at.y<0)return at;
  const auto& old=Compiled(LayoutId::Legacy).world;
  // Exact semantic stations (including the dike) move before district hints.
  for(const auto& p:old.landmarks)if(p.pos.x==at.x&&p.pos.y==at.y){
    const auto* target=FindLandmarkView(destination,p.id);if(target)return target->pos;
  }
  // Keep tidal habitat coordinates; land entities use their nearest semantic district anchor.
  if(at.y<old.villageTop)return at;
  const auto& dst=Compiled(destination).world;
  const GeometryLandmark* nearest=nullptr;
  const GeometryLandmark* bestTarget=nullptr;
  float bestDistSq=std::numeric_limits<float>::max();
  for(const auto& p:old.landmarks){
    if(p.scene!=Scene::Overworld||p.pos.y<old.villageTop)continue;
    const float dx=at.x-p.pos.x,dy=at.y-p.pos.y;
    const float d2=dx*dx+dy*dy;
    if(d2>=bestDistSq)continue;
    const auto* target=FindLandmarkView(destination,p.id);
    if(!target||target->pos.y<dst.dikeTop)continue;
    bestDistSq=d2;
    nearest=&p;
    bestTarget=target;
  }
  if(!nearest)return at;
  return {at.x+bestTarget->pos.x-nearest->pos.x,at.y+bestTarget->pos.y-nearest->pos.y};
}
const char* LayoutLoadCodeName(LayoutLoadCode code){
  switch(code){case LayoutLoadCode::Loaded:return "loaded";case LayoutLoadCode::Migrated:return "migrated";
    case LayoutLoadCode::InvalidSave:return "invalid_save";case LayoutLoadCode::UnsupportedVersion:return "unsupported_version";
    case LayoutLoadCode::UnknownLayout:return "unknown_layout";case LayoutLoadCode::PlacementConflict:return "placement_conflict";
    case LayoutLoadCode::NoSafeActorPosition:return "no_safe_actor_position";}
  return "invalid_save";
}
} // namespace tide
