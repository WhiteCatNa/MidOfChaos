#include "LayoutMigration.hpp"
#include "World.hpp"

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <limits>
#include <unordered_map>
#include <utility>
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
    const int x = int(std::floor(p.x * 0.125f)), y = int(std::floor(p.y * 0.125f));
    for (int dy = -1; dy <= 1; ++dy)
      for (int dx = -1; dx <= 1; ++dx) {
        auto it = cells.find(Key(x + dx, y + dy));
        if (it == cells.end()) continue;
        for (Vec2 q : it->second)
          if (DistSq(p, q) < 64.f) return false;
      }
    return true;
  }
  void Add(Vec2 p) {
    cells[Key(int(std::floor(p.x * 0.125f)), int(std::floor(p.y * 0.125f)))].push_back(p);
  }
};

// Prefer the most specific named resource region, with normalized local
// position preserved. Otherwise delegate to the owning geometry's map.
Vec2 MapPoint(LayoutId from, LayoutId to, Vec2 p, GeometryRect* restriction = nullptr) {
  const auto& old = Geometry(from);
  const auto& next = Geometry(to);
  const GeometryRegion* chosen = nullptr;
  const GeometryRegion* replacement = nullptr;
  float area = std::numeric_limits<float>::max();
  for (const auto& region : old.resourceRegions) {
    if (!ValidRegion(region.bounds) || !Inside(region.bounds, p)) continue;
    const float a =
        (region.bounds.right - region.bounds.left + 1.f) * (region.bounds.bottom - region.bounds.top + 1.f);
    if (a >= area) continue;
    for (const auto& dest : next.resourceRegions)
      if (dest.id == region.id && ValidRegion(dest.bounds)) {
        chosen = &region;
        replacement = &dest;
        area = a;
        break;
      }
  }
  if (chosen) {
    const auto a = chosen->bounds, b = replacement->bounds;
    if (restriction) *restriction = b;
    const float u = a.right > a.left ? (p.x - a.left) / (a.right - a.left) : .5f;
    const float v = a.bottom > a.top ? (p.y - a.top) / (a.bottom - a.top) : .5f;
    return {b.left + u * (b.right - b.left), b.top + v * (b.bottom - b.top)};
  }
  if (restriction) *restriction = next.bounds;
  return GeometryMapLegacyPoint(to, p);
}

Vec2 MapActor(LayoutId from, LayoutId to, Vec2 p, bool afloat) {
  const auto& a = Geometry(from);
  const auto& b = Geometry(to);
  const Vec2 oldDock = afloat ? a.dockWater : a.dockLand;
  const Vec2 newDock = afloat ? b.dockWater : b.dockLand;
  if (DistSq(p, oldDock) <= 64.f) return {newDock.x + p.x - oldDock.x, newDock.y + p.y - oldDock.y};
  // Casting actors must follow the same semantic fish site, not whichever
  // piecewise land region happens to contain its old bank.
  const GeometryFishSite* fish = nullptr;
  float distanceSq = std::numeric_limits<float>::max();
  for (const auto& site : a.fishingSites)
    if (site.scene == Scene::Overworld) {
      const float d2 = DistSq(p, site.standing);
      if (d2 <= site.radius * site.radius && d2 < distanceSq) {
        fish = &site;
        distanceSq = d2;
      }
    }
  if (fish)
    for (const auto& site : b.fishingSites)
      if (site.id == fish->id && site.scene == fish->scene)
        return {site.standing.x + p.x - fish->standing.x, site.standing.y + p.y - fish->standing.y};
  const GeometryLandmark* anchor = nullptr;
  distanceSq = std::numeric_limits<float>::max();
  for (const auto& site : a.landmarks)
    if (site.scene == Scene::Overworld) {
      const float d2 = DistSq(p, site.pos);
      if (d2 <= site.radius * site.radius && d2 < distanceSq) {
        anchor = &site;
        distanceSq = d2;
      }
    }
  if (anchor)
    if (const auto* site = FindLandmark(to, anchor->id))
      if (site->scene == anchor->scene)
        return {site->pos.x + p.x - anchor->pos.x, site->pos.y + p.y - anchor->pos.y};
  return MapPoint(from, to, p);
}

// Try the exact mapped point first, then choose the nearest valid grid point
// via expanding concentric rings around preferred's cell; exact row-major (y, x)
// order breaks ties deterministically. Work is bounded by catalogue bounds.
template <typename Pred>
bool FindPosition(Vec2 preferred, GeometryRect bounds, float step,
                  const Pred& valid, Vec2& found) {
  if (!ValidRegion(bounds) || !Finite(preferred)) return false;
  if (Inside(bounds, preferred) && valid(preferred)) {
    found = preferred;
    return true;
  }
  step = std::clamp(step, 4.f, 16.f);
  const float width = bounds.right - bounds.left;
  const float height = bounds.bottom - bounds.top;
  if (width / step > 512.f || height / step > 512.f) return false;
  const int cols = std::max(1, int(std::ceil(width / step)));
  const int rows = std::max(1, int(std::ceil(height / step)));
  if (cols > 512 || rows > 512) return false;
  const double cellW = static_cast<double>(width) / static_cast<double>(cols);
  const double cellH = static_cast<double>(height) / static_cast<double>(rows);
  const auto clampIndex = [](double pos, double origin, double cellSize, int count) -> int {
    if (!(cellSize > 0.0) || count <= 1) return 0;
    const double raw = std::floor((pos - origin) / cellSize);
    if (raw <= 0.0) return 0;
    const double maxIdx = static_cast<double>(count - 1);
    if (raw >= maxIdx) return count - 1;
    return static_cast<int>(raw);
  };
  const int cx = clampIndex(preferred.x, bounds.left, cellW, cols);
  const int cy = clampIndex(preferred.y, bounds.top, cellH, rows);
  const int maxRad = std::max(std::max(cx, cols - 1 - cx), std::max(cy, rows - 1 - cy));

  double bestD2 = std::numeric_limits<double>::max();
  int bestX = cols;
  int bestY = rows;
  bool have = false;

  auto cellPos = [&](int x, int y) -> Vec2 {
    return {bounds.left + (float(x) + 0.5f) * width / float(cols),
            bounds.top + (float(y) + 0.5f) * height / float(rows)};
  };
  auto tryCell = [&](int x, int y) {
    const Vec2 p = cellPos(x, y);
    if (!Inside(bounds, p)) return;
    const double dx = static_cast<double>(preferred.x) - static_cast<double>(p.x);
    const double dy = static_cast<double>(preferred.y) - static_cast<double>(p.y);
    const double d2 = dx * dx + dy * dy;
    if (have) {
      if (d2 > bestD2) return;
      if (d2 == bestD2 && (y > bestY || (y == bestY && x >= bestX))) return;
    }
    if (!valid(p)) return;
    bestD2 = d2;
    bestX = x;
    bestY = y;
    found = p;
    have = true;
  };

  tryCell(cx, cy);
  for (int rad = 1; rad <= maxRad; ++rad) {
    if (have) {
      double minEdge = std::numeric_limits<double>::max();
      if (cx - rad >= 0) {
        const double pxL =
            static_cast<double>(bounds.left) + (double(cx - rad) + 0.5) * cellW;
        minEdge = std::min(minEdge, std::max(0.0, static_cast<double>(preferred.x) - pxL));
      }
      if (cx + rad < cols) {
        const double pxR =
            static_cast<double>(bounds.left) + (double(cx + rad) + 0.5) * cellW;
        minEdge = std::min(minEdge, std::max(0.0, pxR - static_cast<double>(preferred.x)));
      }
      if (cy - rad >= 0) {
        const double pyT =
            static_cast<double>(bounds.top) + (double(cy - rad) + 0.5) * cellH;
        minEdge = std::min(minEdge, std::max(0.0, static_cast<double>(preferred.y) - pyT));
      }
      if (cy + rad < rows) {
        const double pyB =
            static_cast<double>(bounds.top) + (double(cy + rad) + 0.5) * cellH;
        minEdge = std::min(minEdge, std::max(0.0, pyB - static_cast<double>(preferred.y)));
      }
      const double safeEdge = std::max(0.0, minEdge - 1e-3);
      if (safeEdge * safeEdge > bestD2) break;
    }

    const int x0 = std::max(0, cx - rad);
    const int x1 = std::min(cols - 1, cx + rad);
    const int yTop = cy - rad;
    const int yBot = cy + rad;
    if (yTop >= 0) {
      for (int x = x0; x <= x1; ++x) tryCell(x, yTop);
    }
    const int yMid0 = std::max(0, yTop + 1);
    const int yMid1 = std::min(rows - 1, yBot - 1);
    const bool hasLeft = cx - rad >= 0;
    const bool hasRight = cx + rad < cols;
    if (hasLeft || hasRight) {
      for (int y = yMid0; y <= yMid1; ++y) {
        if (hasLeft) tryCell(cx - rad, y);
        if (hasRight) tryCell(cx + rad, y);
      }
    }
    if (yBot < rows) {
      for (int x = x0; x <= x1; ++x) tryCell(x, yBot);
    }
  }
  return have;
}

float WaterlineFor(const WorldGeometry& g, float tideHeight) {
  return g.deepTop + tideHeight * (g.dikeTop - g.deepTop + 4.f);
}

const GeometryRegion* Habitat(const WorldGeometry& g, const char* name) {
  for (const auto& region : g.resourceRegions)
    if (region.id == name) return &region;
  return nullptr;
}

struct HabitatPair {
  const GeometryRegion* from = nullptr;
  const GeometryRegion* to = nullptr;
};

struct MigrationHabitats {
  HabitatPair clamBeds, oysterRacks, seaweedRopes, deepPlots;
  HabitatPair rocks, shellBubbles, bubbles, driftLow, driftHigh;
};

MigrationHabitats ResolveHabitats(const WorldGeometry& src, const WorldGeometry& dst) {
  auto pair = [&](const char* name) -> HabitatPair { return {Habitat(src, name), Habitat(dst, name)}; };
  return {pair("clam_beds"),    pair("oyster_racks"), pair("seaweed_ropes"),
          pair("deep_plots"),   pair("rocks"),        pair("shell_bubbles"),
          pair("bubbles"),      pair("drift_low"),    pair("drift_high")};
}

HabitatPair PlotHabitat(const MigrationHabitats& h, PlotKind kind) {
  switch (kind) {
    case PlotKind::ClamBed: return h.clamBeds;
    case PlotKind::OysterRack: return h.oysterRacks;
    case PlotKind::SeaweedRope: return h.seaweedRopes;
    case PlotKind::CrabCage:
    case PlotKind::Longline: return h.deepPlots;
  }
  return {};
}

HabitatPair DriftHabitat(const MigrationHabitats& h, Vec2 p) {
  HabitatPair chosen = h.driftLow;
  float nearestSq = std::numeric_limits<float>::max();
  for (const HabitatPair candidate : {h.driftLow, h.driftHigh}) {
    if (!candidate.from || !ValidRegion(candidate.from->bounds)) continue;
    const auto b = candidate.from->bounds;
    const Vec2 closest{std::clamp(p.x, b.left, b.right), std::clamp(p.y, b.top, b.bottom)};
    const float d2 = DistSq(p, closest);
    if (d2 < nearestSq) {
      nearestSq = d2;
      chosen = candidate;
    }
  }
  return chosen;
}
}  // namespace

bool MigrateWorldLayout(World& w, LayoutId from, LayoutId to, LayoutLoadReport* report) {
  LayoutLoadReport local;
  auto& r = report ? *report : local;
  // sourceVersion belongs to the parser and is deliberately not reset here.
  r.sourceLayout = from;
  r.destinationLayout = to;
  r.movedEntities = 0;
  r.actorRepositioned = false;
  auto fail = [&](LayoutLoadCode code) {
    r.code = code;
    return false;
  };
  if (!KnownLayoutId(int(from)) || !KnownLayoutId(int(to)) || !KnownLayoutId(int(w.layoutId)))
    return fail(LayoutLoadCode::UnknownLayout);
  if (w.layoutId != from) return fail(LayoutLoadCode::InvalidSave);
  const bool recovery = from == LayoutId::Coastal && to == LayoutId::Coastal;
  if (from == to && !recovery) {
    r.code = LayoutLoadCode::Loaded;
    return true;
  }
  if (!recovery && (from != LayoutId::Legacy || to != LayoutId::Coastal))
    return fail(LayoutLoadCode::InvalidSave);
  const auto& source = Geometry(from);
  const auto& target = Geometry(to);
  if (!ValidRect(target.bounds) || !std::isfinite(target.cellSize) || target.cellSize <= 0.f)
    return fail(LayoutLoadCode::PlacementConflict);
  if (!std::isfinite(w.tide.height)) return fail(LayoutLoadCode::InvalidSave);

  // Stage all mutations on a local copy so any failure leaves `w` untouched.
  World staged = w;
  int movedEntities = 0;
  bool actorRepositioned = false;

  const MigrationHabitats habitats = ResolveHabitats(source, target);
  const float fromWl = WaterlineFor(source, staged.tide.height);
  const float toWl = WaterlineFor(target, staged.tide.height);

  Reservations occupied, protectedSites;
  // Keep usable crop-cell identities independent of coordinates. No farm
  // array is reordered or reconstructed; even empty cells remain accessible.
  for (int y = 0; y < kFarmRows; ++y)
    for (int x = 0; x < kFarmCols; ++x) {
      const Vec2 p = GeometryFarmCell(to, x, y);
      if (!Finite(p)) return fail(LayoutLoadCode::PlacementConflict);
      protectedSites.Add(p);
    }
  for (const auto& b : target.buildingBases)
    if (Finite(b.pos)) protectedSites.Add(b.pos);
  for (const auto& site : target.fishingSites)
    if (site.scene == Scene::Overworld && Finite(site.standing)) protectedSites.Add(site.standing);

  // Same-layout validation ignores transient tide/weather and existing entity
  // proximity. Only fixed geometry can invalidate an already saved position.
  const auto fixedLand = [&](Vec2 at) {
    return GeometryWalkable(to, Scene::Overworld, at, Weather::Clear, false, target.deepTop, staged.seed);
  };
  const auto fixedObject = [&](Vec2 at, bool land, const GeometryRegion* dstHabitat) {
    if (!Finite(at) || !Inside(target.bounds, at) || GeometryBuildingContains(to, at)) return false;
    if (land) return fixedLand(at);
    // Habitat bounds constrain recovery destinations; they do not retroactively
    // invalidate saved XY that has no fixed-surface/building conflict.
    if (!dstHabitat) return false;
    for (const auto& surface : target.walkSurfaces)
      if (GeometryContains(surface.polygon, at)) return false;
    return true;
  };
  auto move = [&](Vec2& p, bool land, HabitatPair habitat) {
    if (!Finite(p)) return false;
    GeometryRect region = target.bounds;
    Vec2 desired = recovery ? p : MapPoint(from, to, p, &region);
    if (!land) {
      const auto* srcReg = habitat.from;
      const auto* dstReg = habitat.to;
      if (!srcReg || !dstReg || !ValidRegion(srcReg->bounds) || !ValidRegion(dstReg->bounds)) return false;
      const auto a = srcReg->bounds;
      region = dstReg->bounds;
      if (!recovery) {
        const float u = a.right > a.left ? std::clamp((p.x - a.left) / (a.right - a.left), 0.f, 1.f) : .5f;
        const float v = a.bottom > a.top ? std::clamp((p.y - a.top) / (a.bottom - a.top), 0.f, 1.f) : .5f;
        desired = {region.left + u * (region.right - region.left),
                   region.top + v * (region.bottom - region.top)};
      }
    }
    if (land && !recovery) {
      const GeometryLandmark* anchor = nullptr;
      const GeometryLandmark* nextAnchor = nullptr;
      float nearestSq = std::numeric_limits<float>::max();
      for (const auto& site : source.landmarks)
        if (site.scene == Scene::Overworld) {
          const float d2 = DistSq(p, site.pos);
          if (d2 <= site.radius * site.radius && d2 < nearestSq) {
            if (const auto* dest = FindLandmark(to, site.id)) {
              anchor = &site;
              nextAnchor = dest;
              nearestSq = d2;
            }
          }
        }
      if (anchor && nextAnchor) {
        desired = {nextAnchor->pos.x + p.x - anchor->pos.x, nextAnchor->pos.y + p.y - anchor->pos.y};
        // A named production site can move outside the old broad production
        // district. Keep its semantic target rather than forcing it back.
        if (!Inside(region, desired)) region = target.bounds;
      }
    }
    Vec2 safe;
    const float landWater = recovery ? target.deepTop : target.dikeTop + 4.f;
    const auto valid = [&](Vec2 at) {
      if (!Inside(target.bounds, at) || GeometryBuildingContains(to, at, 1.f) ||
          !occupied.Clear(at) || !protectedSites.Clear(at))
        return false;
      // Tidal resources are allowed to remain submerged. Only land-owned
      // furniture/trees/machines must be safe at high water. Physical decks
      // exclude resource placement regardless of current tide or closure.
      if (!land) {
        for (const auto& surface : target.walkSurfaces)
          if (GeometryContains(surface.polygon, at)) return false;
        return true;
      }
      return GeometryWalkable(to, Scene::Overworld, at, Weather::Clear, false, landWater, staged.seed);
    };
    if (!FindPosition(desired, region, target.cellSize, valid, safe)) return false;
    if (Changed(p, safe)) ++movedEntities;
    p = safe;
    occupied.Add(safe);
    return true;
  };

  // Explicit domain owners: these have no scene field and are always exterior.
  struct Placement {
    Vec2* pos;
    bool land;
    HabitatPair habitat;
  };
  std::vector<Placement> placements;
  placements.reserve(staged.fruitTrees.size() + staged.machines.size() + staged.chests.size() +
                     staged.plots.size() + staged.rocks.size() + staged.bubbles.size() +
                     staged.drift.size());
  for (auto& t : staged.fruitTrees) placements.push_back({&t.pos, true, {}});
  for (auto& m : staged.machines) placements.push_back({&m.pos, true, {}});
  for (auto& c : staged.chests)
    if (c.scene == Scene::Overworld) placements.push_back({&c.pos, true, {}});
  for (auto& p : staged.plots) placements.push_back({&p.pos, false, PlotHabitat(habitats, p.kind)});
  for (auto& rock : staged.rocks) placements.push_back({&rock.pos, false, habitats.rocks});
  for (auto& b : staged.bubbles) {
    const HabitatPair hab =
        (habitats.shellBubbles.from && Inside(habitats.shellBubbles.from->bounds, b.pos))
            ? habitats.shellBubbles
            : habitats.bubbles;
    placements.push_back({&b.pos, false, hab});
  }
  for (auto& d : staged.drift) placements.push_back({&d.pos, false, DriftHabitat(habitats, d.pos)});

  // Legal same-layout XY is reserved in pass 1 and cached so pass 2 does not
  // recompute fixedObject or apply legacy spacing/door/farm exclusions to it.
  std::vector<uint8_t> keepFixed;
  if (recovery) {
    keepFixed.assign(placements.size(), 0);
    for (std::size_t i = 0; i < placements.size(); ++i) {
      const auto& p = placements[i];
      if (fixedObject(*p.pos, p.land, p.habitat.to)) {
        keepFixed[i] = 1;
        occupied.Add(*p.pos);
      }
    }
  }
  for (std::size_t i = 0; i < placements.size(); ++i) {
    if (recovery && keepFixed[i]) continue;
    const auto& p = placements[i];
    if (!move(*p.pos, p.land, p.habitat)) return fail(LayoutLoadCode::PlacementConflict);
  }

  const auto trapped = [&](Vec2 p) {
    return Inside(target.bounds, p) && GeometryBuildingContains(to, p) && !fixedLand(p);
  };
  // A street that moved can put a roof over both players. Let residents
  // and an already safe companion keep their saved positions. Only a
  // newcomer to the pavement needs a free spot.
  const bool exterior = recovery && staged.scene == Scene::Overworld;
  if (exterior) {
    for (const auto& n : staged.npcs)
      if (Inside(target.bounds, n.pos) && !trapped(n.pos)) occupied.Add(n.pos);
    if (staged.coopOn && Inside(target.bounds, staged.coopPos) && !trapped(staged.coopPos))
      occupied.Add(staged.coopPos);
  }
  auto actor = [&](Vec2& p, Scene scene, bool boat) {
    if (!Finite(p)) return false;
    // Current actors may legally stand beside/on an interactable, and weather
    // may have changed since they arrived. Neither is a topology conflict.
    if (recovery && GeometryWalkable(to, scene, p, Weather::Clear, boat, target.deepTop, staged.seed))
      return true;
    // inBoat is a mode flag, not proof the saved actor is afloat: legacy
    // movement also permits going ashore. Only a genuinely wet source dock
    // follows dockWater; valid land boat states keep their land semantics.
    const bool afloat = boat && p.y < GeometryWaterline(from, fromWl, p.x, staged.seed);
    bool landBoat = scene == Scene::Overworld && boat &&
                    GeometryWalkable(from, scene, p, staged.forecast.weather, false, fromWl, staged.seed);
    if (recovery && scene == Scene::Overworld && boat && GeometryBuildingContains(to, p)) {
      // A new building can hide the foot predicate for a previously dry boat
      // actor. Preserve that land domain without weakening destination safety.
      bool inland = false;
      for (const auto& body : target.waterBodies)
        if (body.kind != FishSpotKind::Ocean && GeometryContains(body.polygon, p)) inland = true;
      landBoat = !inland && p.y >= target.flatsTop &&
                 p.y >= GeometryWaterline(to, toWl, p.x, staged.seed);
    }
    const Vec2 desired = !recovery && scene == Scene::Overworld ? MapActor(from, to, p, afloat) : p;
    const GeometryRect bounds =
        scene == Scene::Overworld ? target.bounds : GeometryRect{16.f, 24.f, kRoomW - 16.f, kRoomH - 16.f};
    const auto valid = [&](Vec2 at) {
      if (!GeometryWalkable(to, scene, at, staged.forecast.weather, boat, toWl, staged.seed) ||
          (!recovery && scene == Scene::Overworld && !occupied.Clear(at)))
        return false;
      // A dry saved boat actor must not become a new river/lake-water actor
      // merely because a fishing-bank offset changed. Use the same existing
      // on-foot surface predicate to preserve this source land domain.
      if (landBoat &&
          !GeometryWalkable(to, scene, at, staged.forecast.weather, false, toWl, staged.seed))
        return false;
      return true;
    };
    Vec2 safe;
    bool foundSafe = false;
    if (recovery && scene == Scene::Overworld && (!boat || landBoat)) {
      // A previous street may now pass through a house. The centre of
      // the nearest free terrain cell can be *behind* its tall roof. Try
      // the visible side of that same frontage, half a world unit off the sill.
      for (const auto& base : target.buildingBases) {
        const Vec2 local = p - base.pos;
        if (local.x <= base.left || local.x >= base.right ||
            local.y <= base.top || local.y >= base.bottom) continue;
        const float x = std::round(p.x * 2.f) * .5f;
        for (float offset : {0.f, -8.f, 8.f, -16.f, 16.f}) {
          const Vec2 front{x + offset, base.pos.y + base.bottom + .5f};
          if (front.x < base.pos.x + base.left || front.x > base.pos.x + base.right ||
              !Inside(bounds, front) || !valid(front) || !occupied.Clear(front)) continue;
          safe = front;
          foundSafe = true;
          break;
        }
        if (foundSafe) break;
      }
    }
    if (!foundSafe && recovery && scene == Scene::Overworld && trapped(p)) {
      // The whole frontage can be occupied. Preserve the nearest-cell
      // fallback while keeping both feet clear of other actors if possible.
      const auto open = [&](Vec2 q) { return valid(q) && occupied.Clear(q); };
      foundSafe = FindPosition(desired, bounds, target.cellSize, open, safe);
    }
    if (!foundSafe && !FindPosition(desired, bounds, target.cellSize, valid, safe)) return false;
    actorRepositioned = actorRepositioned || Changed(desired, safe);
    if (Changed(p, safe)) ++movedEntities;
    p = safe;
    return true;
  };
  // Return position is always exterior. coopPos is the second co-op actor,
  // not a coop-building landmark: it shares the current actor scene.
  if (!actor(staged.overworldPos, Scene::Overworld, false)) return fail(LayoutLoadCode::NoSafeActorPosition);
  if (!actor(staged.player, staged.scene, staged.inBoat)) return fail(LayoutLoadCode::NoSafeActorPosition);
  if (exterior) occupied.Add(staged.player);
  if (staged.scene == Scene::Overworld || staged.coopOn)
    if (!actor(staged.coopPos, staged.scene, staged.coopOn && staged.inBoat))
      return fail(LayoutLoadCode::NoSafeActorPosition);

  // Animal.pos is its indoor home even when outside; pasture is derived by
  // AnimalPresences. Mine positions/home/attackTarget and interior chests are
  // their own scene domains and intentionally unchanged. Fishing's saved
  // normalized progress fields are also not world XY and are left intact.
  staged.layoutId = to;
  // A new storefront can enclose a saved pedestrian. Walking starts from
  // the saved footpoint, so waiting for the next schedule would leave the
  // pedestrian trying to route through a solid wall. Restore only fixed
  // building conflicts, never legal, hidden or indoor poses. No rescheduling.
  if (recovery) {
    if (staged.scene == Scene::Overworld) {
      if (staged.coopOn && trapped(w.coopPos)) occupied.Add(staged.coopPos);
      for (auto& n : staged.npcs) {
        if (!trapped(n.pos)) continue;
        const auto available = [&](Vec2 p) {
          return p.y >= target.dikeTop && fixedLand(p) && !GeometryBuildingContains(to, p, 2.5f) &&
                 occupied.Clear(p) && protectedSites.Clear(p);
        };
        // Give the shopfront priority over a slot behind the same roof.
        const auto street = [&](Vec2 p) { return p.y >= n.pos.y + 7.f && available(p); };
        Vec2 safe;
        if (!FindPosition(n.pos, target.bounds, target.cellSize, street, safe) &&
            !FindPosition(n.pos, target.bounds, target.cellSize, available, safe))
          return fail(LayoutLoadCode::NoSafeActorPosition);
        n.pos = safe;
        occupied.Add(safe);
        ++movedEntities;
      }
    }
    w = std::move(staged);
    r.movedEntities = movedEntities;
    r.actorRepositioned = actorRepositioned;
    r.code = LayoutLoadCode::Loaded;
    return true;
  }
  const auto oldNpcs = staged.npcs;
  staged.UpdateNpcs();  // Owning planner adapts the authoritative schedule to layout.
  if (staged.npcs.size() != oldNpcs.size()) return fail(LayoutLoadCode::InvalidSave);
  for (std::size_t i = 0; i < staged.npcs.size(); ++i) {
    if (staged.npcs[i].id != oldNpcs[i].id || !Finite(staged.npcs[i].pos))
      return fail(LayoutLoadCode::InvalidSave);
    const Vec2 pos = staged.npcs[i].pos;
    if (Changed(oldNpcs[i].pos, pos)) ++movedEntities;
    staged.npcs[i] = oldNpcs[i];  // Keep relations, gifts, flags and every non-XY field.
    staged.npcs[i].pos = pos;
  }
  w = std::move(staged);
  r.movedEntities = movedEntities;
  r.actorRepositioned = actorRepositioned;
  r.code = LayoutLoadCode::Migrated;
  return true;
}
}  // namespace tide
