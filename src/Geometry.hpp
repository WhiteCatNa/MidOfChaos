#pragma once

#include "Sim.hpp"
#include <array>
#include <string>
#include <vector>

namespace tide {

enum class LayoutId : int { Legacy = 1, Coastal = 2 };
constexpr LayoutId kCurrentLayoutId = LayoutId::Coastal;
bool KnownLayoutId(int id);

enum class LayoutLoadCode { Loaded, Migrated, InvalidSave, UnsupportedVersion,
  UnknownLayout, PlacementConflict, NoSafeActorPosition };
struct LayoutLoadReport {
  LayoutLoadCode code=LayoutLoadCode::InvalidSave;
  int sourceVersion=0;
  LayoutId sourceLayout=LayoutId::Legacy, destinationLayout=kCurrentLayoutId;
  int movedEntities=0;
  bool actorRepositioned=false;
};
const char* LayoutLoadCodeName(LayoutLoadCode code);

// All rectangles use min/max coordinates, never Godot's x/y/width/height form.
struct GeometryRect { float left=0, top=0, right=0, bottom=0; };
struct GeometryLandmark {
  std::string id;
  Scene scene=Scene::Overworld;
  Vec2 pos{};
  float radius=0;
  Vec2 exitNormal{0,1};
};
struct GeometryPath {
  std::string id;
  std::vector<Vec2> points;
  float width=0;
};
struct WaterBody {
  std::string id;
  FishSpotKind kind=FishSpotKind::Ocean;
  std::vector<Vec2> polygon;
};
struct RaisedWalkSurface {
  std::string id;
  std::vector<Vec2> polygon;
  bool closesInTyphoon=true;
};
struct GeometryBuildingBase {
  std::string id;
  Vec2 pos{};
  float left=0, right=0, top=0, bottom=0;
};
struct GeometryNpcAnchor {
  std::string id;
  NpcId npc=NpcId::COUNT;
  Vec2 pos{};
  float radius=0;
  // Work destinations match a semantic position in the original schedule.
  // A home is the fallback address even on a day without a shift.
  Vec2 legacySite{-1,-1};
  bool home=false;
};
struct GeometryFishSite {
  std::string id;
  Scene scene=Scene::Overworld;
  FishSpotKind kind=FishSpotKind::Ocean;
  Vec2 standing{}, cast{};
  float radius=0;
  std::string waterBodyId;
};
struct GeometryRegion { std::string id; GeometryRect bounds; };
struct WorldGeometry {
  LayoutId layoutId=LayoutId::Legacy;
  GeometryRect bounds{0,0,640,360};
  float cellSize=8, deepTop=56, flatsTop=96, beachTop=168, dikeTop=184, villageTop=200;
  Vec2 farmOrigin{24,256}, playerSpawn{160,236}, dockLand{112,224}, dockWater{112,160};
  std::array<Vec2,4> initialTrees{{{52,216},{380,212},{448,212},{512,212}}};
  std::vector<GeometryLandmark> landmarks;
  std::vector<GeometryPath> roads;
  std::vector<WaterBody> waterBodies;
  std::vector<RaisedWalkSurface> walkSurfaces;
  std::vector<GeometryBuildingBase> buildingBases;
  std::vector<GeometryNpcAnchor> npcAnchors;
  std::vector<GeometryFishSite> fishingSites;
  std::vector<GeometryRegion> resourceRegions;
};

// Immutable per-layout catalogues; no global mutable current-layout selector.
const WorldGeometry& Geometry(LayoutId id);
const GeometryLandmark* FindLandmark(LayoutId id, const std::string& key);
const GeometryLandmark* FindLandmark(LayoutId id, const char* key);
const GeometryNpcAnchor* FindNpcAnchor(LayoutId id, const std::string& key);
const GeometryNpcAnchor* FindNpcAnchor(LayoutId id, const char* key);
bool GeometryContains(const std::vector<Vec2>& polygon, Vec2 at);
bool GeometryBuildingContains(LayoutId id, Vec2 at, float margin=0);
float GeometryWaterline(LayoutId id, float base, float x, uint64_t seed);
bool GeometryWalkable(LayoutId id, Scene scene, Vec2 at, Weather weather,
                      bool inBoat, float baseWaterline, uint64_t seed);
bool GeometryCanTraverse(LayoutId id, Scene scene, Vec2 from, Vec2 to, Weather weather,
                         bool inBoat, float baseWaterline, uint64_t seed);
Vec2 GeometryFarmCell(LayoutId id, int col, int row);
Vec2 GeometryMapLegacyPoint(LayoutId destination, Vec2 at);

}  // namespace tide
