#include "LayoutMigration.hpp"
#include "World.hpp"

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <functional>
#include <limits>
#include <unordered_map>
#include <vector>

namespace tide {
namespace {
bool Finite(Vec2 p) { return std::isfinite(p.x) && std::isfinite(p.y); }
bool Inside(GeometryRect r, Vec2 p) {
  return Finite(p) && p.x >= r.left && p.x <= r.right && p.y >= r.top && p.y <= r.bottom;
}
bool ValidRect(GeometryRect r) {
  return std::isfinite(r.left) && std::isfinite(r.top) && std::isfinite(r.right) &&
      std::isfinite(r.bottom) && r.right > r.left && r.bottom > r.top;
}
bool ValidRegion(GeometryRect r) {
  return std::isfinite(r.left) && std::isfinite(r.top) && std::isfinite(r.right) &&
      std::isfinite(r.bottom) && r.right >= r.left && r.bottom >= r.top;
}
bool Changed(Vec2 a, Vec2 b) { return a.x != b.x || a.y != b.y; }

// Bounded spatial buckets prevent a rich save's collision checks from becoming
// a quadratic scan of every entity already placed. No entity is merged/deleted.
class Reservations {
  std::unordered_map<uint64_t, std::vector<Vec2>> cells;
  static uint64_t Key(int x, int y) {
    return (uint64_t(uint32_t(x)) << 32) | uint32_t(y);
  }
public:
  bool Clear(Vec2 p) const {
    const int x=int(std::floor(p.x/8.f)), y=int(std::floor(p.y/8.f));
    for(int dy=-1;dy<=1;++dy) for(int dx=-1;dx<=1;++dx) {
      auto it=cells.find(Key(x+dx,y+dy));
      if(it==cells.end()) continue;
      for(Vec2 q:it->second) if(Dist(p,q)<8.f) return false;
    }
    return true;
  }
  void Add(Vec2 p) {
    cells[Key(int(std::floor(p.x/8.f)),int(std::floor(p.y/8.f)))].push_back(p);
  }
};

// Prefer the most specific named resource region, with normalized local
// position preserved. Otherwise delegate to the owning geometry's map.
Vec2 MapPoint(LayoutId from, LayoutId to, Vec2 p, GeometryRect* restriction=nullptr) {
  const auto& old=Geometry(from); const auto& next=Geometry(to);
  const GeometryRegion* chosen=nullptr; const GeometryRegion* replacement=nullptr;
  float area=std::numeric_limits<float>::max();
  for(const auto& region:old.resourceRegions) {
    if(!ValidRegion(region.bounds) || !Inside(region.bounds,p)) continue;
    const float a=(region.bounds.right-region.bounds.left+1.f)*(region.bounds.bottom-region.bounds.top+1.f);
    if(a>=area) continue;
    for(const auto& dest:next.resourceRegions) if(dest.id==region.id && ValidRegion(dest.bounds)) {
      chosen=&region; replacement=&dest; area=a; break;
    }
  }
  if(chosen) {
    const auto a=chosen->bounds, b=replacement->bounds;
    if(restriction) *restriction=b;
    const float u=a.right>a.left?(p.x-a.left)/(a.right-a.left):.5f;
    const float v=a.bottom>a.top?(p.y-a.top)/(a.bottom-a.top):.5f;
    return {b.left+u*(b.right-b.left),b.top+v*(b.bottom-b.top)};
  }
  if(restriction) *restriction=next.bounds;
  return GeometryMapLegacyPoint(to,p);
}

Vec2 MapActor(LayoutId from, LayoutId to, Vec2 p, bool afloat) {
  const auto& a=Geometry(from);const auto& b=Geometry(to);
  const Vec2 oldDock=afloat?a.dockWater:a.dockLand, newDock=afloat?b.dockWater:b.dockLand;
  if(Dist(p,oldDock)<=8.f) return {newDock.x+p.x-oldDock.x,newDock.y+p.y-oldDock.y};
  // Casting actors must follow the same semantic fish site, not whichever
  // piecewise land region happens to contain its old bank.
  const GeometryFishSite* fish=nullptr;float distance=std::numeric_limits<float>::max();
  for(const auto& site:a.fishingSites) if(site.scene==Scene::Overworld) {
    const float d=Dist(p,site.standing);
    if(d<=site.radius && d<distance) {fish=&site;distance=d;}
  }
  if(fish) for(const auto& site:b.fishingSites) if(site.id==fish->id && site.scene==fish->scene)
    return {site.standing.x+p.x-fish->standing.x,site.standing.y+p.y-fish->standing.y};
  const GeometryLandmark* anchor=nullptr;distance=std::numeric_limits<float>::max();
  for(const auto& site:a.landmarks) if(site.scene==Scene::Overworld) {
    const float d=Dist(p,site.pos);
    if(d<=site.radius && d<distance) {anchor=&site;distance=d;}
  }
  if(anchor) if(const auto* site=FindLandmark(to,anchor->id))
    if(site->scene==anchor->scene)
      return {site->pos.x+p.x-anchor->pos.x,site->pos.y+p.y-anchor->pos.y};
  return MapPoint(from,to,p);
}

// Try the exact mapped point first, then choose the nearest valid grid point;
// row order breaks ties deterministically. Work is bounded by catalogue bounds.
bool FindPosition(Vec2 preferred, GeometryRect bounds, float step,
                  const std::function<bool(Vec2)>& valid, Vec2& found) {
  if(!ValidRegion(bounds) || !Finite(preferred)) return false;
  if(Inside(bounds,preferred) && valid(preferred)) { found=preferred; return true; }
  step=std::clamp(step,4.f,16.f);
  if((bounds.right-bounds.left)/step>512.f || (bounds.bottom-bounds.top)/step>512.f) return false;
  const int cols=std::max(1,int(std::ceil((bounds.right-bounds.left)/step)));
  const int rows=std::max(1,int(std::ceil((bounds.bottom-bounds.top)/step)));
  if(cols>512 || rows>512) return false;
  float best=std::numeric_limits<float>::max(); bool have=false;
  for(int y=0;y<rows;++y) for(int x=0;x<cols;++x) {
    Vec2 p{bounds.left+(float(x)+.5f)*(bounds.right-bounds.left)/float(cols),
           bounds.top+(float(y)+.5f)*(bounds.bottom-bounds.top)/float(rows)};
    if(!Inside(bounds,p)) continue;
    const float d=Dist(preferred,p);
    if(d>=best || !valid(p)) continue;
    best=d;found=p;have=true;
  }
  return have;
}
float Waterline(const World& w, LayoutId id) {
  const auto& g=Geometry(id);
  return g.deepTop+w.tide.height*(g.dikeTop-g.deepTop+4.f);
}
const GeometryRegion* Habitat(LayoutId id,const char* name) {
  for(const auto& region:Geometry(id).resourceRegions) if(region.id==name) return &region;
  return nullptr;
}
const char* PlotHabitat(PlotKind kind) {
  switch(kind) {
    case PlotKind::ClamBed:return "clam_beds";
    case PlotKind::OysterRack:return "oyster_racks";
    case PlotKind::SeaweedRope:return "seaweed_ropes";
    case PlotKind::CrabCage:case PlotKind::Longline:return "deep_plots";
  }
  return nullptr;
}
const char* DriftHabitat(LayoutId source,Vec2 p) {
  const char* chosen="drift_low";float nearest=std::numeric_limits<float>::max();
  for(const auto name:{"drift_low","drift_high"}) {
    const auto* region=Habitat(source,name);
    if(!region || !ValidRegion(region->bounds)) continue;
    const auto b=region->bounds;
    const Vec2 closest{std::clamp(p.x,b.left,b.right),std::clamp(p.y,b.top,b.bottom)};
    const float distance=Dist(p,closest);
    if(distance<nearest) {nearest=distance;chosen=name;}
  }
  return chosen;
}
}  // namespace

bool MigrateWorldLayout(World& w, LayoutId from, LayoutId to, LayoutLoadReport* report) {
  LayoutLoadReport local;
  auto& r=report?*report:local;
  // sourceVersion belongs to the parser and is deliberately not reset here.
  r.sourceLayout=from;r.destinationLayout=to;r.movedEntities=0;r.actorRepositioned=false;
  auto fail=[&](LayoutLoadCode code){r.code=code;return false;};
  if(!KnownLayoutId(int(from)) || !KnownLayoutId(int(to)) || !KnownLayoutId(int(w.layoutId)))
    return fail(LayoutLoadCode::UnknownLayout);
  if(w.layoutId!=from) return fail(LayoutLoadCode::InvalidSave);
  const bool recovery=from==LayoutId::Coastal && to==LayoutId::Coastal;
  if(from==to && !recovery) {r.code=LayoutLoadCode::Loaded;return true;}
  if(!recovery && (from!=LayoutId::Legacy || to!=LayoutId::Coastal)) return fail(LayoutLoadCode::InvalidSave);
  const auto& target=Geometry(to);
  if(!ValidRect(target.bounds) || !std::isfinite(target.cellSize) || target.cellSize<=0.f)
    return fail(LayoutLoadCode::PlacementConflict);
  Reservations occupied, protectedSites;
  // Keep usable crop-cell identities independent of coordinates. No farm
  // array is reordered or reconstructed; even empty cells remain accessible.
  for(int y=0;y<kFarmRows;++y) for(int x=0;x<kFarmCols;++x) {
    const Vec2 p=GeometryFarmCell(to,x,y);
    if(!Finite(p)) return fail(LayoutLoadCode::PlacementConflict);
    protectedSites.Add(p);
  }
  for(const auto& b:target.buildingBases) if(Finite(b.pos)) protectedSites.Add(b.pos);
  for(const auto& site:target.fishingSites)
    if(site.scene==Scene::Overworld && Finite(site.standing)) protectedSites.Add(site.standing);

  // Same-layout validation ignores transient tide/weather and existing entity
  // proximity. Only fixed geometry can invalidate an already saved position.
  const auto fixedLand=[&](Vec2 at) {
    return GeometryWalkable(to,Scene::Overworld,at,Weather::Clear,false,target.deepTop,w.seed);
  };
  const auto fixedObject=[&](Vec2 at,bool land,const char* habitat) {
    if(!Finite(at) || !Inside(target.bounds,at) || GeometryBuildingContains(to,at)) return false;
    if(land) return fixedLand(at);
    // Habitat bounds constrain recovery destinations; they do not retroactively
    // invalidate saved XY that has no fixed-surface/building conflict.
    if(!habitat || !Habitat(to,habitat)) return false;
    for(const auto& surface:target.walkSurfaces)
      if(GeometryContains(surface.polygon,at)) return false;
    return true;
  };
  auto move=[&](Vec2& p,bool land,const char* habitat) {
    if(!Finite(p)) return false;
    // Legal same-layout XY was reserved in a first pass. Do not apply legacy
    // spacing/door/farm exclusions to it or reclassify it at the current tide.
    if(recovery && fixedObject(p,land,habitat)) return true;
    GeometryRect region=target.bounds;
    Vec2 desired=recovery?p:MapPoint(from,to,p,&region);
    if(!land) {
      if(!habitat) return false;
      const auto* source=Habitat(from,habitat);const auto* destination=Habitat(to,habitat);
      if(!source || !destination || !ValidRegion(source->bounds) || !ValidRegion(destination->bounds)) return false;
      const auto a=source->bounds;region=destination->bounds;
      if(!recovery) {
        const float u=a.right>a.left?std::clamp((p.x-a.left)/(a.right-a.left),0.f,1.f):.5f;
        const float v=a.bottom>a.top?std::clamp((p.y-a.top)/(a.bottom-a.top),0.f,1.f):.5f;
        desired={region.left+u*(region.right-region.left),region.top+v*(region.bottom-region.top)};
      }
    }
    if(land && !recovery) {
      const GeometryLandmark* anchor=nullptr;float nearest=std::numeric_limits<float>::max();
      for(const auto& site:Geometry(from).landmarks) if(site.scene==Scene::Overworld) {
        const float d=Dist(p,site.pos);
        if(d<=site.radius && d<nearest && FindLandmark(to,site.id)) {anchor=&site;nearest=d;}
      }
      if(anchor) if(const auto* next=FindLandmark(to,anchor->id)) {
        desired={next->pos.x+p.x-anchor->pos.x,next->pos.y+p.y-anchor->pos.y};
        // A named production site can move outside the old broad production
        // district. Keep its semantic target rather than forcing it back.
        if(!Inside(region,desired)) region=target.bounds;
      }
    }
    Vec2 safe;
    const auto valid=[&](Vec2 at) {
      if(!Inside(target.bounds,at) || GeometryBuildingContains(to,at,1.f) ||
          !occupied.Clear(at) || !protectedSites.Clear(at)) return false;
      // Tidal resources are allowed to remain submerged. Only land-owned
      // furniture/trees/machines must be safe at high water. Physical decks
      // exclude resource placement regardless of current tide or closure.
      if(!land) {
        for(const auto& surface:target.walkSurfaces)
          if(GeometryContains(surface.polygon,at)) return false;
        return true;
      }
      return GeometryWalkable(to,Scene::Overworld,at,Weather::Clear,false,
                              recovery?target.deepTop:target.dikeTop+4.f,w.seed);
    };
    if(!FindPosition(desired,region,target.cellSize,valid,safe)) return false;
    if(Changed(p,safe)) ++r.movedEntities;
    p=safe;occupied.Add(safe);return true;
  };
  // Explicit domain owners: these have no scene field and are always exterior.
  struct Placement {Vec2* pos;bool land;const char* habitat;};
  std::vector<Placement> placements;
  for(auto& t:w.fruitTrees) placements.push_back({&t.pos,true,nullptr});
  for(auto& m:w.machines) placements.push_back({&m.pos,true,nullptr});
  for(auto& c:w.chests) if(c.scene==Scene::Overworld) placements.push_back({&c.pos,true,nullptr});
  for(auto& p:w.plots) placements.push_back({&p.pos,false,PlotHabitat(p.kind)});
  for(auto& rock:w.rocks) placements.push_back({&rock.pos,false,"rocks"});
  for(auto& b:w.bubbles) {
    const auto* shell=Habitat(from,"shell_bubbles");
    const char* name=shell && Inside(shell->bounds,b.pos)?"shell_bubbles":"bubbles";
    placements.push_back({&b.pos,false,name});
  }
  for(auto& d:w.drift) placements.push_back({&d.pos,false,DriftHabitat(from,d.pos)});
  if(recovery) for(const auto& p:placements)
    if(fixedObject(*p.pos,p.land,p.habitat)) occupied.Add(*p.pos);
  for(const auto& p:placements) if(!move(*p.pos,p.land,p.habitat)) return fail(LayoutLoadCode::PlacementConflict);

  auto actor=[&](Vec2& p,Scene scene,bool boat) {
    if(!Finite(p)) return false;
    // Current actors may legally stand beside/on an interactable, and weather
    // may have changed since they arrived. Neither is a topology conflict.
    if(recovery && GeometryWalkable(to,scene,p,Weather::Clear,boat,target.deepTop,w.seed)) return true;
    // inBoat is a mode flag, not proof the saved actor is afloat: legacy
    // movement also permits going ashore. Only a genuinely wet source dock
    // follows dockWater; valid land boat states keep their land semantics.
    const bool afloat=boat && p.y<GeometryWaterline(from,Waterline(w,from),p.x,w.seed);
    bool landBoat=scene==Scene::Overworld && boat &&
        GeometryWalkable(from,scene,p,w.forecast.weather,false,Waterline(w,from),w.seed);
    if(recovery && scene==Scene::Overworld && boat && GeometryBuildingContains(to,p)) {
      // A new building can hide the foot predicate for a previously dry boat
      // actor. Preserve that land domain without weakening destination safety.
      bool inland=false;
      for(const auto& body:target.waterBodies) if(body.kind!=FishSpotKind::Ocean && GeometryContains(body.polygon,p)) inland=true;
      landBoat=!inland && p.y>=target.flatsTop && p.y>=GeometryWaterline(to,Waterline(w,to),p.x,w.seed);
    }
    const Vec2 desired=!recovery && scene==Scene::Overworld?MapActor(from,to,p,afloat):p;
    const GeometryRect bounds=scene==Scene::Overworld?target.bounds:
        GeometryRect{16.f,24.f,kRoomW-16.f,kRoomH-16.f};
    const auto valid=[&](Vec2 at) {
      if(!GeometryWalkable(to,scene,at,w.forecast.weather,boat,Waterline(w,to),w.seed) ||
          (!recovery && scene==Scene::Overworld && !occupied.Clear(at))) return false;
      // A dry saved boat actor must not become a new river/lake-water actor
      // merely because a fishing-bank offset changed. Use the same existing
      // on-foot surface predicate to preserve this source land domain.
      if(landBoat && !GeometryWalkable(to,scene,at,w.forecast.weather,false,Waterline(w,to),w.seed)) return false;
      return true;
    };
    Vec2 safe;
    if(!FindPosition(desired,bounds,target.cellSize,valid,safe)) return false;
    r.actorRepositioned=r.actorRepositioned || Changed(desired,safe);
    if(Changed(p,safe)) ++r.movedEntities;
    p=safe;return true;
  };
  // Return position is always exterior. coopPos is the second co-op actor,
  // not a coop-building landmark: it shares the current actor scene.
  if(!actor(w.overworldPos,Scene::Overworld,false)) return fail(LayoutLoadCode::NoSafeActorPosition);
  if(!actor(w.player,w.scene,w.inBoat)) return fail(LayoutLoadCode::NoSafeActorPosition);
  if(w.scene==Scene::Overworld || w.coopOn)
    if(!actor(w.coopPos,w.scene,w.coopOn&&w.inBoat)) return fail(LayoutLoadCode::NoSafeActorPosition);

  // Animal.pos is its indoor home even when outside; pasture is derived by
  // AnimalPresences. Mine positions/home/attackTarget and interior chests are
  // their own scene domains and intentionally unchanged. Fishing's saved
  // normalized progress fields are also not world XY and are left intact.
  w.layoutId=to;
  // Same-layout loads preserve authoritative saved NPC XY, including hidden
  // sentinels. The normal Tick owns schedule updates after a catalogue change.
  if(recovery) {r.code=LayoutLoadCode::Loaded;return true;}
  const auto oldNpcs=w.npcs;
  w.UpdateNpcs();  // Owning planner adapts the authoritative schedule to layout.
  if(w.npcs.size()!=oldNpcs.size()) return fail(LayoutLoadCode::InvalidSave);
  for(std::size_t i=0;i<w.npcs.size();++i) {
    if(w.npcs[i].id!=oldNpcs[i].id || !Finite(w.npcs[i].pos)) return fail(LayoutLoadCode::InvalidSave);
    const Vec2 pos=w.npcs[i].pos;
    if(Changed(oldNpcs[i].pos,pos)) ++r.movedEntities;
    w.npcs[i]=oldNpcs[i]; // Keep relations, gifts, flags and every non-XY field.
    w.npcs[i].pos=pos;
  }
  r.code=LayoutLoadCode::Migrated;
  return true;
}
}  // namespace tide
