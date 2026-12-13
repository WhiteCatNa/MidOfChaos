#include "Render.hpp"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <functional>
#include <string>
#include <unordered_set>

namespace tide {
namespace {

#include "Glyphs.inc"

Color C(int r, int g, int b, int a = 255) {
  return Color{static_cast<unsigned char>(r), static_cast<unsigned char>(g),
               static_cast<unsigned char>(b), static_cast<unsigned char>(a)};
}

Color MixC(Color a, Color b, float t) {
  t = std::clamp(t, 0.f, 1.f);
  auto ch = [&](unsigned char x, unsigned char y) {
    return static_cast<unsigned char>(x + (y - x) * t);
  };
  return Color{ch(a.r, b.r), ch(a.g, b.g), ch(a.b, b.b), ch(a.a, b.a)};
}

void Fill(int x, int y, int w, int h, Color c) { DrawRectangle(x, y, w, h, c); }

struct Pal {
  Color skyTop, skyMid, skyBot;
  Color seaDeep, seaShal, foam;
  Color tint;
  Color sun;
  bool night = false;
  bool rain = false;
};

Pal PalFor(const World& w) {
  Pal dawn{C(236, 156, 104), C(250, 206, 120), C(242, 186, 140), C(42, 86, 110), C(90, 150, 150),
           C(230, 236, 240), C(255, 214, 180, 255), C(240, 208, 84), false, false};
  Pal noon{C(126, 186, 230), C(168, 214, 236), C(214, 230, 214), C(24, 82, 120), C(64, 150, 160),
           C(220, 236, 236), WHITE, C(240, 210, 90), false, false};
  Pal dusk{C(88, 64, 118), C(230, 132, 86), C(196, 92, 90), C(36, 52, 86), C(196, 92, 78),
           C(240, 200, 180), C(255, 170, 150, 255), C(255, 200, 120), false, false};
  Pal night{C(16, 20, 44), C(28, 36, 70), C(40, 48, 78), C(10, 24, 44), C(28, 48, 72),
            C(180, 190, 210), C(96, 110, 170, 255), C(210, 214, 230), true, false};
  Pal rain{C(110, 128, 120), C(148, 164, 148), C(164, 176, 150), C(48, 78, 82), C(86, 120, 110),
           C(200, 210, 200), C(180, 190, 180, 255), C(200, 200, 200), false, true};

  Pal s = noon;
  const float m = w.clock.minute;
  const auto we = w.forecast.weather;
  if (m < 5 * 60 || m >= 20 * 60) s = night;
  else if (m < 8 * 60) s = dawn;
  else if (m < 16 * 60) s = noon;
  else if (m < 19 * 60) s = dusk;
  else s = night;
  if (we == Weather::Rain || we == Weather::Storm || we == Weather::Typhoon) {
    s.rain = true;
    s.tint = MixC(s.tint, rain.tint, s.night ? .18f : .62f);
    s.foam = MixC(s.foam, rain.foam, .35f);
  }
  if (we == Weather::Cloudy && !s.rain) s.tint = MixC(s.tint, C(180, 190, 185, 255), 0.35f);
  return s;
}

enum {
  TGrass0 = 0,
  TGrass1,
  TGrass2,
  TPath,
  TMud,
  TMudWet,
  TSand,
  TReef,
  TWaterD0,
  TWaterD1,
  TWaterS0,
  TWaterS1,
  TFoam,
  TDikeTop,
  TDikeFace,
  TDeck,
  TBush,
  TReed,
  TFlower,
  TWetSand,
  TPebble,
  THill,
  TGrass3,
  TGrass4,
  TPathEdge,
  TFarmDry,
  TFarmWet,
  TFloor,
  TFloor2,
  TWall,
  TWall2,
  TRug,
  TCrop0,
  TCrop1,
  TCrop2,
  TCrop3,
  TSand2,
  TWaterEdge,
  TCobble,
  TWeed,
  TTree
};

enum WorldObjectId {
  WOCoop = 0,
  WOBarn,
  WOHutch,
  WOGreenhouse,
  WOSmithy,
  WOFruitTree,
  WOHorse,
  WOScarecrow,
  WOFishPond,
  WOTravelCart,
  WOPet,
  WOLadder,
  WOAnvil,
  WOWorkbench,
  WOHutchPen,
  WOCask,
  WOAnimalFirst,
  WOMobFirst = 26,
  WOHutchCritter = 38,
  WOMachineFirst
};

Texture2D s_worldObjects{};
bool s_worldObjectsOk = false;

struct CoastalSprite {
  Texture2D texture{};
};
CoastalSprite s_coastalBuildings[7];
CoastalSprite s_coastalNpcs[28];
CoastalSprite s_coastalWalk[3][8];
CoastalSprite s_coastalStructures[8];
CoastalSprite s_coastalSmall[8];
CoastalSprite s_coastalPlants[5];
CoastalSprite s_coastalProps[16];
CoastalSprite s_furniture[15];
CoastalSprite s_landmarks[8];

Color TintMaterial(Color material, Color light) {
  return {static_cast<unsigned char>(int(material.r) * light.r / 255),
          static_cast<unsigned char>(int(material.g) * light.g / 255),
          static_cast<unsigned char>(int(material.b) * light.b / 255), material.a};
}

void DrawCoastal(const CoastalSprite& sprite, Rectangle box, Color tint) {
  if (!sprite.texture.id || sprite.texture.width <= 0 || sprite.texture.height <= 0) return;
  const auto& t = sprite.texture;
  const float scale = std::min(box.width / t.width, box.height / t.height);
  const float width = std::floor(t.width * scale * kRenderScale) / kRenderScale;
  const float height = std::floor(t.height * scale * kRenderScale) / kRenderScale;
  DrawTexturePro(t, {0, 0, float(t.width), float(t.height)},
                 {box.x + (box.width - width) * .5f, box.y + box.height - height, width, height},
                 {0, 0}, 0, tint);
}

// Keep the reviewed door on the simulation's interaction point. The cropped
// silhouette has its own proportions; stretching it to the old atlas loses them.
Rectangle CoastalBuildingBox(int id, Vec2 door) {
  const auto& t = s_coastalBuildings[id].texture;
  const float heights[] = {42.f, 42.f, 57.f, 40.f, 46.f, 36.f, 68.f};
  const float anchors[] = {.78f, .50f, .50f, .50f, .50f, .50f, .50f};
  const float height = heights[id];
  const float width = t.height > 0 ? height * t.width / t.height : 32.f;
  return {door.x - width * anchors[id], door.y - height, width, height};
}

// Atlas texel density relative to the original 1x layout (2 for *@2x.png).
struct ArtScale {
  unsigned id;
  float k;
};
ArtScale s_artK[8];
int s_artN = 0;

float ArtK(const Texture2D& t) {
  for (int i = 0; i < s_artN; ++i)
    if (s_artK[i].id == t.id) return s_artK[i].k;
  return 1.f;
}

Camera2D UiCam() {
  Camera2D c{};
  c.zoom = float(kRenderScale);
  return c;
}

float SnapToTexel(float v) { return std::floor(v * kRenderScale) / kRenderScale; }

int Dir4(float facing) {
  if (std::fabs(std::cos(facing)) > std::fabs(std::sin(facing))) return std::cos(facing) >= 0 ? 0 : 2;
  return std::sin(facing) >= 0 ? 1 : 3;
}

void Blit(const Texture2D& tex, Rectangle src, float x, float y, float w, float h, Color tint,
          bool flip = false) {
  const float k = ArtK(tex);
  src = {src.x * k, src.y * k, src.width * k, src.height * k};
  if (flip) src.width = -src.width;
  DrawTexturePro(tex, src, Rectangle{x, y, w, h}, {0, 0}, 0, tint);
}

void DrawTile(const Texture2D& tex, int id, float x, float y, Color tint) {
  const int col = id % kAtlasCols, row = id / kAtlasCols;
  Blit(tex, {col * 16.f, row * 16.f, 16, 16}, x, y, float(kTile), float(kTile), tint);
}

void DrawBuilding(const Texture2D& tex, int id, float cx, float feetY, Color tint) {
  Rectangle src;
  float dw, dh;
  if (id == 6) {
    src = {128, 48, 24, 72};
    dw = 12;
    dh = 36;
  } else if (id == 4) {
    src = {0, 48, 64, 48};
    dw = 32;
    dh = 24;
  } else if (id == 5) {
    src = {64, 48, 64, 48};
    dw = 32;
    dh = 24;
  } else {
    src = {float(id * 64), 0, 64, 48};
    dw = 32;
    dh = 24;
  }
  Blit(tex, src, cx - dw * 0.5f, feetY - dh, dw, dh, tint);
}

void DrawActor(const Texture2D& tex, int col, int row, float feetX, float feetY, Color tint,
               bool flip = false) {
  const CoastalSprite* sprite = nullptr;
  bool mirror = flip;
  if (row >= 4) {
    const int npc = (row - 4) * 8 + col;
    if (npc >= 0 && npc < 28) sprite = &s_coastalNpcs[npc];
  } else if (row >= 0 && row <= 3) {
    // The side-view source changes direction in its second row. Use its four
    // reviewed west-facing poses and mirror those for east, never mix rows.
    const int sideCycle[] = {0, 1, 2, 3, 2, 1, 0, 2};
    const int sheet = row == 0 ? 0 : row == 3 ? 2 : 1;
    const int frame = sheet == 1 ? sideCycle[col % 8] : col % 8;
    sprite = &s_coastalWalk[sheet][frame];
    mirror = (row == 2) != flip;
  }
  if (sprite && sprite->texture.id) {
    const auto& image = sprite->texture;
    // Constant source-pixel scale preserves body size, tools and child heights.
    const float scale = 16.f / 400.f;
    const float width = image.width * scale;
    const float height = image.height * scale;
    DrawTexturePro(image, {0, 0, mirror ? -float(image.width) : float(image.width), float(image.height)},
                   {feetX - width * .5f, feetY - height, width, height}, {0, 0}, 0, tint);
    return;
  }
  Blit(tex, {col * 32.f, row * 32.f, 32, 32}, feetX - 8, feetY - 16, 16, 16, tint, flip);
}

void DrawProp(const Texture2D& tex, int id, float x, float y, float w, float h, Color tint) {
  if (id >= 0 && id < 16 && s_coastalProps[id].texture.id) {
    DrawCoastal(s_coastalProps[id], {x, y, w, h}, tint);
    return;
  }
  const int col = id % 8, row = id / 8;
  Blit(tex, {col * 16.f, row * 16.f, 16, 16}, x, y, w, h, tint);
}

void DrawWorldObject(const Texture2D& tex, int id, float feetX, float feetY, float w, float h,
                     Color tint) {
  const int small[] = {-1, -1, -1, -1, -1, -1, 0, 1, -1, -1, 2, 3, 4, 5, 6, 7};
  if (id >= 0 && id < 16 && small[id] >= 0 && s_coastalSmall[small[id]].texture.id) {
    DrawCoastal(s_coastalSmall[small[id]], {feetX - w * .5f, feetY - h, w, h}, tint);
    return;
  }
  const int revised[] = {0, 1, 2, 3, 4, 5, -1, -1, 7, 6};
  if (id >= 0 && id < 10 && revised[id] >= 0 && s_coastalStructures[revised[id]].texture.id) {
    DrawCoastal(s_coastalStructures[revised[id]], {feetX - w * .5f, feetY - h, w, h}, tint);
    return;
  }
  const int col = id % 8, row = id / 8;
  Blit(tex, {col * 32.f, row * 32.f, 32, 32}, feetX - w * 0.5f, feetY - h, w, h, tint);
}

void DrawDungeonShade(float cx, float cy, float lightRadius) {
  const int radius = int(lightRadius);
  const Color shade = lightRadius >= 30.f ? C(8, 10, 18, 108) : C(6, 8, 16, 188);
  const int pcx = int(std::floor(cx));
  const int pcy = int(std::floor(cy));
  for (int y = 0; y < int(kRoomH); ++y) {
    const int dy = y - pcy;
    int half = 0;
    if (std::abs(dy) < radius)
      half = int(std::sqrt(float(radius * radius - dy * dy)));
    const int left = std::clamp(pcx - half, 0, int(kRoomW));
    const int right = std::clamp(pcx + half, 0, int(kRoomW));
    if (left > 0) Fill(0, y, left, 1, shade);
    if (right < int(kRoomW)) Fill(right, y, int(kRoomW) - right, 1, shade);
  }
}

void DrawGlowRing(float cx, float cy, float time) {
  const float pulse = std::sin(time * 3.5f) > 0.f ? 1.f : 0.f;
  const float radius = 30.f + pulse;
  DrawCircleLines(int(std::floor(cx)), int(std::floor(cy)), radius + 1.f, C(240, 208, 84, 58));
  DrawCircleLines(int(std::floor(cx)), int(std::floor(cy)), radius, C(255, 226, 118, 150));
}

const char* FindFont() {
  static std::string held;
  auto ok = [&](const std::string& p) {
    if (FileExists(p.c_str())) {
      held = p;
      return true;
    }
    return false;
  };
  const char* rel = "assets/fonts/NotoSansSC-Regular.otf";
  if (ok(rel)) return held.c_str();
  if (ok(std::string(GetApplicationDirectory()) + "/" + rel)) return held.c_str();
  if (ok("../assets/fonts/NotoSansSC-Regular.otf")) return held.c_str();
  if (ok("/System/Library/Fonts/Hiragino Sans GB.ttc")) return held.c_str();
  if (ok("/System/Library/Fonts/Supplemental/Songti.ttc")) return held.c_str();
  const char* linuxFonts[] = {
      "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc",
      "/usr/share/fonts/noto-cjk/NotoSansCJK-Regular.ttc",
      "/usr/share/fonts/truetype/noto/NotoSansCJK-Regular.ttc",
      "/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc",
      "/usr/share/fonts/truetype/wqy/wqy-microhei.ttc",
      "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
  };
  for (const char* f : linuxFonts)
    if (ok(f)) return held.c_str();
  return nullptr;
}

const char* FindAsset(const char* folder, const char* name) {
  static std::string slot[8];
  static int n = 0;
  auto tryPath = [&](const std::string& p) -> const char* {
    if (!FileExists(p.c_str())) return nullptr;
    slot[n % 8] = p;
    return slot[(n++) % 8].c_str();
  };
  const std::string rel = std::string("assets/") + folder + "/" + name;
  if (const char* p = tryPath(rel)) return p;
  if (const char* p = tryPath(std::string(GetApplicationDirectory()) + "/" + rel)) return p;
  if (const char* p = tryPath(std::string("../") + rel)) return p;
  return nullptr;
}

const char* FindArt(const char* name) { return FindAsset("art", name); }
const char* FindAudio(const char* name) { return FindAsset("audio", name); }

struct CoastalSheetCache {
  std::vector<std::pair<std::string, Image>> sheets;

  const Image* Get(const char* name) {
    for (const auto& entry : sheets)
      if (entry.first == name) return entry.second.data ? &entry.second : nullptr;
    Image image{};
    if (const char* path = FindArt(name)) {
      image = LoadImage(path);
      if (image.data) {
        ImageFormat(&image, PIXELFORMAT_UNCOMPRESSED_R8G8B8A8);
        auto* pixels = static_cast<Color*>(image.data);
        for (int i = 0; i < image.width * image.height; ++i) {
          auto& p = pixels[i];
          // Match the .1 alpha crop threshold; discard barely visible generator halos.
          if (p.a < 26) p = {0, 0, 0, 0};
          // Decode the source sheet's key at import, including near-magenta edge pixels.
          if (p.r > 175 && p.b > 150 && p.g < 110 && p.r > p.g + 70 && p.b > p.g + 70)
            p = {0, 0, 0, 0};
        }
      }
    }
    sheets.emplace_back(name, image);
    return sheets.back().second.data ? &sheets.back().second : nullptr;
  }

  ~CoastalSheetCache() {
    for (auto& entry : sheets)
      if (entry.second.data) UnloadImage(entry.second);
  }
};

void LoadCoastalPiece(CoastalSheetCache& cache, CoastalSprite& out, const char* name,
                      int columns = 1, int rows = 1, int column = 0, int row = 0) {
  const Image* sheet = cache.Get(name);
  if (!sheet) return;
  Rectangle src{0.f, 0.f, float(sheet->width), float(sheet->height)};
  if (columns > 1 || rows > 1) {
    int x = column * sheet->width / columns;
    int y = row * sheet->height / rows;
    int right = (column + 1) * sheet->width / columns;
    int bottom = (row + 1) * sheet->height / rows;
    // Generated sheets are not always uniform grids. Keep reviewed exceptions
    // in one manifest shared with tools/check_art.py, not in two crop tables.
#define COASTAL_REGION(file, c, r, l, t, rr, bb) \
    if (std::strcmp(name, file) == 0 && column == c && row == r) { \
      x = l * sheet->width / 1536; y = t * sheet->height / 1024; \
      right = rr * sheet->width / 1536; bottom = bb * sheet->height / 1024; \
    }
#include "../assets/art/coastal-v2/regions.inc"
#undef COASTAL_REGION
    src = {float(x), float(y), float(right - x), float(bottom - y)};
  }
  Image image = ImageFromImage(*sheet, src);
  if (!image.data) return;
  const auto bounds = GetImageAlphaBorder(image, .1f);
  if (bounds.width > 0 && bounds.height > 0) {
    ImageCrop(&image, bounds);
    out.texture = LoadTextureFromImage(image);
    SetTextureFilter(out.texture, TEXTURE_FILTER_POINT);
  }
  UnloadImage(image);
}

void LoadCoastalArt() {
  CoastalSheetCache cache;
  const char* buildings[] = {"bld_fishmonger", "bld_cottage", "bld_restaurant",
                             "bld_boatyard", "bld_scholar", "bld_thatch", "bld_lighthouse"};
  for (int i = 0; i < 7; ++i) {
    const std::string name = std::string("coastal-v2/") + buildings[i] + ".png";
    LoadCoastalPiece(cache, s_coastalBuildings[i], name.c_str());
  }
  // Reviewed furniture cells retain their source aspect ratio and transparent silhouette.
  for (int i = 0; i < 3; ++i)
    LoadCoastalPiece(cache, s_furniture[i], "coastal-v2/props_c.png", 4, 2, i + 1, 1);
  LoadCoastalPiece(cache, s_furniture[3], "coastal-v2/props_d.png", 4, 2, 0, 0);
  LoadCoastalPiece(cache, s_furniture[4], "coastal-v2/props_e.png", 4, 2, 2, 0);
  LoadCoastalPiece(cache, s_furniture[5], "coastal-v2/props_e.png", 4, 2, 3, 0);
  LoadCoastalPiece(cache, s_furniture[6], "coastal-v2/props_e.png", 4, 2, 1, 0);
  LoadCoastalPiece(cache, s_furniture[7], "coastal-v2/props_e.png", 4, 2, 0, 0);
  LoadCoastalPiece(cache, s_furniture[8], "coastal-v2/props_f.png", 4, 2, 0, 1);
  LoadCoastalPiece(cache, s_furniture[9], "coastal-v2/props_f.png", 4, 2, 3, 0);
  LoadCoastalPiece(cache, s_furniture[10], "coastal-v2/props_d.png", 4, 2, 3, 1);
  LoadCoastalPiece(cache, s_furniture[11], "coastal-v2/props_d.png", 4, 2, 1, 0);
  LoadCoastalPiece(cache, s_furniture[12], "coastal-v2/props_f.png", 4, 2, 2, 1);
  LoadCoastalPiece(cache, s_furniture[13], "coastal-v2/props_f.png", 4, 2, 3, 1);
  LoadCoastalPiece(cache, s_furniture[14], "coastal-v2/props_d.png", 4, 2, 2, 0);
  for (int i=0;i<8;++i) LoadCoastalPiece(cache, s_landmarks[i], "coastal-v2/landmarks-v3.png",4,2,i%4,i/4);
  const char* casts[] = {"npc_a", "npc_b", "npc_c", "npc_d"};
  for (int i = 0; i < 28; ++i) {
    const std::string name = std::string("coastal-v2/") + casts[i / 7] + ".png";
    LoadCoastalPiece(cache, s_coastalNpcs[i], name.c_str(), 4, 2, (i % 7) % 4, (i % 7) / 4);
  }
  const char* walks[] = {"walk_down", "walk_left", "walk_up"};
  for (int direction = 0; direction < 3; ++direction)
    for (int i = 0; i < (direction == 1 ? 4 : 8); ++i) {
      const std::string name = std::string("coastal-v2/") + walks[direction] + ".png";
      LoadCoastalPiece(cache, s_coastalWalk[direction][i], name.c_str(), 4, 2, i % 4, i / 4);
    }
  for (int i = 0; i < 8; ++i)
    LoadCoastalPiece(cache, s_coastalStructures[i], i < 4 ? "coastal-v2/wo_struct_a.png" :
                     "coastal-v2/wo_struct_b.png", 4, 1, i % 4, 0);

  for (int i = 0; i < 8; ++i)
    LoadCoastalPiece(cache, s_coastalSmall[i], "coastal-v2/wo_small.png", 4, 2, i % 4, i / 4);
  for (int i : {0, 1, 2, 4})
    LoadCoastalPiece(cache, s_coastalPlants[i], "coastal-v2/plants.png", 5, 2, i, 0);
  for (int i : {0, 1, 3, 4, 5, 6, 7})
    LoadCoastalPiece(cache, s_coastalProps[i], "coastal-v2/props_a.png", 4, 2, i % 4, i / 4);
  for (int i : {1, 3, 4, 5, 6, 7})
    LoadCoastalPiece(cache, s_coastalProps[i + 8], "coastal-v2/props_b.png", 4, 2, i % 4, i / 4);
}

Sound LoadSfxOr(const char* name, Sound fallback) {
  const char* p = FindAudio(name);
  if (!p) return fallback;
  Sound s = LoadSound(p);
  if (s.frameCount == 0) return fallback;
  return s;
}

Sound MakeHum() {
  Wave wave{};
  wave.sampleRate = 22050;
  wave.sampleSize = 16;
  wave.channels = 1;
  wave.frameCount = 22050 * 4;
  auto* data = static_cast<short*>(MemAlloc(wave.frameCount * sizeof(short)));
  wave.data = data;
  float brown = 0;
  for (unsigned i = 0; i < wave.frameCount; ++i) {
    const float t = float(i) / 22050.f;
    const float white = (float)GetRandomValue(-1000, 1000) / 1000.f;
    brown += (white - brown) * 0.02f;
    float s = brown * 0.22f + 0.12f * std::sin(2 * 3.14159f * 0.11f * t) +
              0.07f * std::sin(2 * 3.14159f * 0.07f * t + 0.6f);
    s = std::clamp(s, -1.f, 1.f);
    data[i] = static_cast<short>(s * 18000);
  }
  Sound snd = LoadSoundFromWave(wave);
  UnloadWave(wave);
  return snd;
}

Sound MakeGull() {
  Wave wave{};
  wave.sampleRate = 22050;
  wave.sampleSize = 16;
  wave.channels = 1;
  wave.frameCount = 22050 / 3;
  auto* data = static_cast<short*>(MemAlloc(wave.frameCount * sizeof(short)));
  wave.data = data;
  for (unsigned i = 0; i < wave.frameCount; ++i) {
    const float t = float(i) / 22050.f;
    const float env = std::sin(3.14159f * t / 0.33f);
    const float freq = 880 + 220 * std::sin(40 * t);
    float s = env * 0.35f * std::sin(2 * 3.14159f * freq * t);
    data[i] = static_cast<short>(std::clamp(s, -1.f, 1.f) * 12000);
  }
  Sound snd = LoadSoundFromWave(wave);
  UnloadWave(wave);
  return snd;
}

constexpr int kCacheCols = int(kWorldW / kTile);
constexpr int kCacheRows = int(kWorldH / kTile);

struct MeadowPlant {
  float x = 0.f;
  float y = 0.f;
  float size = 0.f;
  int id = 0;
};

struct TerrainCache {
  uint64_t seed = 0;
  LayoutId layout = LayoutId::Legacy;
  bool valid = false;
  int ids[kCacheRows][kCacheCols];
  int dikeDy[kCacheCols];
  float shoreJog[kCacheCols];
  std::vector<MeadowPlant> meadowPlants;
};

static TerrainCache s_terrainCache;
Texture2D s_villageGround{};

// Irregular, broad bends rather than a repeating sine-wave boulevard.
float StreetY(float x) {
  return 247.f + 3.5f*std::sin(x*.013f+.7f) + 2.5f*std::sin(x*.037f+1.3f);
}
float SegmentDistance(Vec2 p, Vec2 a, Vec2 b) {
  const float dx=b.x-a.x, dy=b.y-a.y;
  const float t=std::clamp(((p.x-a.x)*dx+(p.y-a.y)*dy)/std::max(.01f,dx*dx+dy*dy),0.f,1.f);
  return std::hypot(p.x-a.x-t*dx,p.y-a.y-t*dy);
}

void BuildVillageGround(uint64_t seed, LayoutId layout) {
  const auto& geometry=Geometry(layout);
  if (s_villageGround.id) UnloadTexture(s_villageGround);
  const int width = int(kWorldW) * 2;
  const int height = int(kWorldH - kFlatsTop) * 2;
  Image image = GenImageColor(width, height, BLANK);
  auto* pixels = static_cast<Color*>(image.data);
  struct Trail { Vec2 a,b,c; };
  std::vector<Trail> trails;
  if (layout != LayoutId::Coastal) {
    const Vec2 doors[] = {HomeRect(layout).pos, ShopRect(layout).pos, SaloonRect(layout).pos,
                         BoatyardRect(layout).pos, LabRect(layout).pos, {536,236}, BarnRect(layout).pos,
                         HallRect(layout).pos, {232,300}, {360,300}, MineEntrance(layout).pos};
    trails.reserve(sizeof(doors) / sizeof(doors[0]));
    for (int i=0;i<int(sizeof(doors)/sizeof(doors[0]));++i) {
      const auto door=doors[i];
      const Vec2 end{door.x+((i%3)-1)*8.f,StreetY(door.x)};
      trails.push_back({door,{(door.x+end.x)*.5f+((i%2)?3.f:-4.f),(door.y+end.y)*.5f},end});
    }
  }
  for (int y=0;y<height;++y) {
    const float wy=kFlatsTop+y*.5f;
    for (int x=0;x<width;++x) {
      const float wx=x*.5f;
      const float broad=ValueNoise(wx*.025f,wy*.025f,seed^717ull);
      const float patch=ValueNoise(wx*.073f,wy*.066f,seed^911ull);
      const float grain=ValueNoise(wx*.65f,wy*.65f,seed^39ull);
      const float edge=ValueNoise(wx*.18f,wy*.18f,seed^37ull);
      Color color;
      if (wy < kVillageTop) {
        const float beach=std::clamp((wy-(kBeachTop-13.f)+(broad-.5f)*24.f)/30.f,0.f,1.f);
        color=MixC(MixC(C(132,132,108),C(161,154,120),patch),
                   MixC(C(191,177,137),C(214,197,153),broad),beach);
        color=MixC(color,C(108,120,105),std::max(0.f,patch-.55f)*.25f*(1-beach));
      } else {
        color=MixC(C(105,133,88),C(145,156,103),broad*.72f+patch*.28f);
        const float bare=std::clamp((patch-.56f)*1.1f,0.f,.3f);
        color=MixC(color,C(164,153,112),bare);
        float road = 0.f;
        if (layout == LayoutId::Coastal) {
          for (const auto& path : geometry.roads) {
            for (size_t i = 1; i < path.points.size(); ++i) {
              const float d = SegmentDistance({wx, wy}, path.points[i - 1], path.points[i]);
              road = std::max(road, std::clamp((path.width * .5f + (edge - .5f) * 2.f - d) * .35f, 0.f, 1.f));
            }
          }
        } else {
          const float pathDist = std::fabs(wy - StreetY(wx));
          const float roadWidth = 3.8f + ValueNoise(wx * .055f, 2.f, seed) * 2.7f;
          road = std::clamp((roadWidth + (edge - .5f) * 3.f - pathDist) * .32f, 0.f, 1.f);
          for (const auto& trail : trails) {
            const float dist = std::min(SegmentDistance({wx, wy}, trail.a, trail.b),
                                        SegmentDistance({wx, wy}, trail.b, trail.c));
            road = std::max(road, std::clamp((3.5f + (edge - .5f) * 2.f - dist) * .35f, 0.f, 1.f) * .8f);
          }
        }
        // Soft, worn garden soil remains legible before cultivation, without a rectangular slab.
        const float fx=(wx-(geometry.farmOrigin.x+kFarmCols*kTile*.5f))/(kFarmCols*kTile*.58f);
        const float fy=(wy-(geometry.farmOrigin.y+kFarmRows*kTile*.5f))/(kFarmRows*kTile*.62f);
        const float garden=std::clamp((1.f-fx*fx-fy*fy+(patch-.5f)*.5f)*.6f,0.f,.55f);
        color=MixC(color,C(150,139,101),garden);
        color=MixC(color,MixC(C(163,145,106),C(190,173,129),patch),road*.86f);
        // A broken verge softens the engineered sea-wall's contact with the meadow.
        const float verge=std::clamp((5.f+(broad-.5f)*7.f-(wy-kVillageTop))*.09f,0.f,.45f);
        color=MixC(color,C(123,137,101),verge);
      }
      // Small pigment clusters keep the ground crisp; avoid smooth airbrush noise.
      const float pigment=std::floor(grain*5.f)/4.f;
      color=MixC(color,pigment>.5f?C(203,190,145):C(70,96,71),std::fabs(pigment-.5f)*.13f);
      const auto fleck=Mix(seed^uint64_t((x/3)*379+(y/2)*65537));
      if(wy>kVillageTop+4 && std::fabs(wy-StreetY(wx))>10 && patch>.58f && fleck%17==0)
        color=MixC(color,C(77,112,73),.22f);
      pixels[y*width+x]=color;
    }
  }
  s_villageGround=LoadTextureFromImage(image);
  SetTextureFilter(s_villageGround,TEXTURE_FILTER_POINT);
  UnloadImage(image);
}

inline void BuildTerrainCache(TerrainCache& c, uint64_t seed, LayoutId layout) {
  if (c.valid && c.seed == seed && c.layout==layout) return;
  c.layout=layout;
  c.seed = seed;
  c.valid = true;
  BuildVillageGround(seed,layout);
  float pathYcol[kCacheCols];
  float pathWcol[kCacheCols];
  for (int col = 0; col < kCacheCols; ++col) {
    const int tx = col * kTile;
    const float sj = ShoreJog(float(tx), seed);
    c.shoreJog[col] = sj;
    c.dikeDy[col] = int(sj * 0.15f) & ~1;
    pathYcol[col] = 248.f + 10.f * std::sin(float(tx) * 0.031f) +
                    8.f * (ValueNoise(float(tx) * 0.04f, 9.f, seed) - 0.5f);
    pathWcol[col] = 5.f + 5.f * ValueNoise(float(tx) * 0.09f, 1.4f, seed);
  }
  for (int row = 0; row < kCacheRows; ++row) {
    const int ty = row * kTile;
    for (int col = 0; col < kCacheCols; ++col) {
      const int tx = col * kTile;
      const float n = ValueNoise(float(tx) * 0.055f, float(ty) * 0.055f, seed);
      const float n2 = ValueNoise(float(tx) * 0.19f, float(ty) * 0.16f, seed ^ 91ull);
      int id = TGrass0;
      if (n < 0.28f) id = TGrass1;
      else if (n > 0.72f) id = TGrass2;
      else if (n2 > 0.62f) id = TGrass3;
      if (n2 > 0.84f) id = TFlower;
      if (n2 < 0.10f) id = TPebble;
      if (ty < int(kFlatsTop)) {
        id = TWaterD0;
      } else if (ty < int(kBeachTop)) {
        if (tx >= 380) id = (n2 > 0.55f) ? TSand2 : TSand;
        else if (tx < 180) id = (n < 0.45f) ? TReef : TMud;
        else id = (n > 0.5f) ? TMudWet : TMud;
      } else if (ty < int(kVillageTop)) {
        id = (n > 0.6f) ? TWetSand : TSand;
        if (ty >= int(kVillageTop) - kTile) id = TWetSand;
      } else if (ty >= int(kHillsTop)) {
        id = (n > 0.5f) ? THill : TGrass4;
      }
      if (ty > int(kVillageTop) && ty < int(kHillsTop) &&
          std::fabs(float(ty) + 4.f - pathYcol[col]) < pathWcol[col]) {
        id = (n2 > 0.5f) ? TPathEdge : TPath;
      }
      if (ty >= int(kVillageTop) && ty < int(kVillageTop) + kTile * 2 &&
          ty < int(kHillsTop) && id != TPath && id != TPathEdge) {
        id = TPebble;
      }
      c.ids[row][col] = id;
    }
  }
  c.meadowPlants.clear();
  auto nearHouse = [](int tx, int ty) {
    static constexpr float hx[] = {160, 72, 248, 336, 424, 536, 24, 568, 100, 100, 472, 348, 232, 312, 436, 8,
                                   132};
    static constexpr float hy[] = {232, 240, 232, 240, 240, 236, 120, 292, 256, 288, 216, 244, 228, 216, 244, 268,
                                   288};
    for (int i = 0; i < 17; ++i) {
      if (std::fabs(float(tx) - hx[i]) < 22.f && std::fabs(float(ty) - hy[i]) < 18.f) return true;
    }
    return false;
  };
  const auto& geo = Geometry(layout);
  const auto& fishSpots = FishSpots(layout);
  const Vec2 busyPoints[] = {MineEntrance(layout).pos, HallRect(layout).pos, Vec2{232, 300},
                             Vec2{360, 300}, Vec2{600, 280}};
  for (int i = 0; i < 86; ++i) {
    const uint64_t h = Mix(seed ^ uint64_t(i * 3917 + 913));
    const float x = 18.f + float(h % 6000) / 10.f;
    const float y = 216.f + float((h >> 16) % 1250) / 10.f;
    if (nearHouse(int(x), int(y)) || std::fabs(y - StreetY(x)) < 10.f) continue;
    if (x < geo.farmOrigin.x + kFarmCols * kTile + 9 && x > geo.farmOrigin.x - 9 &&
        y > geo.farmOrigin.y - 9 && y < geo.farmOrigin.y + kFarmRows * kTile + 9)
      continue;
    bool busy = false;
    for (const auto& spot : fishSpots)
      if (spot.scene == Scene::Overworld && Dist({x, y}, spot.place.pos) < 45) busy = true;
    for (const auto p : busyPoints)
      if (Dist({x, y}, p) < 24) busy = true;
    if (busy || ValueNoise(x * .035f, y * .035f, seed ^ 311ull) < .52f) continue;
    const int id = (h % 7 == 0) ? 2 : 0;
    const float size = 4.f + float((h >> 28) % 5);
    c.meadowPlants.push_back({x, y, size, id});
  }
}

}  // namespace

void CollectGameCodepoints(std::vector<int>& cps) {
  std::unordered_set<int> set;
  for (int i = 32; i < 127; ++i) set.insert(i);
  std::vector<const char*> strs;
  AllContentStrings(strs);
  const char* extra[] = {
      "潮间带 进入游戏 读档 暂停 存储成功 存储失败 没有存档 E 互动 J 手账 Tab 背包 C 烹饪 Esc",
      "看海 睡觉 开门 赠送 翻开 放回去 挖掘 收获 种植 上船 下船 出售给阿珍 换物资 力气 告示板 成亲 锄 浇 报酬",
      "进屋 出门 出货箱 存入 灯笼摊 秋汛 灯会 快捷栏 柜台 门 潮汐预告 正在涨潮 满潮 正在退潮 干潮 全自动 寻路 走过去 赶海 挖沙 看海 交差 接下 公所 鸡舍 钓鱼 阿珍",
      "工作台 材料 制作 食效 强攻 护身 轻步 稳竿 多矿 好运 余天 握好 换上 戴着 装备",
      "0123456789%：:·，。！？、（）—…《》",
      kSourceGlyphs,
      nullptr,
  };
  for (int i = 0; extra[i]; ++i) strs.push_back(extra[i]);
  for (auto* s : strs) {
    std::vector<int> tmp;
    CollectCodepoints(s, tmp);
    for (int cp : tmp)
      if (cp >= 32) set.insert(cp);
  }
  cps.assign(set.begin(), set.end());
}

bool Render::Init() {
  std::vector<int> cps;
  CollectGameCodepoints(cps);
  const char* path = FindFont();
  if (path) {
    // Baked at render scale: Text() draws at layout size under UiCam, i.e. 1:1.
    font = LoadFontEx(path, 16 * kRenderScale, cps.data(), (int)cps.size());
    fontSmall = LoadFontEx(path, 12 * kRenderScale, cps.data(), (int)cps.size());
    fontTiny = LoadFontEx(path, 10 * kRenderScale, cps.data(), (int)cps.size());
  } else {
    font = GetFontDefault();
    fontSmall = font;
    fontTiny = font;
  }
  SetTextureFilter(font.texture, TEXTURE_FILTER_POINT);
  SetTextureFilter(fontSmall.texture, TEXTURE_FILTER_POINT);
  SetTextureFilter(fontTiny.texture, TEXTURE_FILTER_POINT);

  scene = LoadRenderTexture(kPixelW * kRenderScale, kPixelH * kRenderScale);
  SetTextureFilter(scene.texture, TEXTURE_FILTER_POINT);

  // Prefer the high-density atlas (name@2x.png); fall back to the 1x one.
  s_artN = 0;
  auto load = [](const char* name, float baseW, Texture2D* out) {
    std::string hd = name;
    hd.insert(hd.size() - 4, "@2x");
    const char* p = FindArt(hd.c_str());
    if (!p) p = FindArt(name);
    if (!p) return false;
    *out = LoadTexture(p);
    if (out->id == 0) return false;
    SetTextureFilter(*out, TEXTURE_FILTER_POINT);
    if (s_artN < 8) s_artK[s_artN++] = {out->id, float(out->width) / baseW};
    return true;
  };
  artOk = load("tiles.png", 256, &tiles) && load("buildings.png", 256, &buildings) &&
          load("actors.png", 256, &actors) && load("props.png", 128, &props);
  s_worldObjectsOk = load("world_objects.png", 256, &s_worldObjects);
  LoadCoastalArt();

  audioReady = IsAudioDeviceReady();
  musicOk = false;
  if (audioReady) {
    sfxPickup = LoadSfxOr("pickup.ogg", Sound{});
    sfxDoor = LoadSfxOr("door.ogg", Sound{});
    sfxTill = LoadSfxOr("till.ogg", Sound{});
    sfxFest = LoadSfxOr("fest.ogg", Sound{});
    const char* mp = FindAudio("village.ogg");
    if (mp) {
      village = LoadMusicStream(mp);
      musicOk = village.frameCount > 0;
      if (musicOk) {
        village.looping = true;
        SetMusicVolume(village, 0.32f);
        PlayMusicStream(village);
      }
    }
    if (!musicOk) {
      tideHum = MakeHum();
      gull = MakeGull();
      PlaySound(tideHum);
    }
  }

  cam.offset = {float(kPixelW * kRenderScale) * 0.5f, float(kPixelH * kRenderScale) * 0.5f};
  cam.target = {160, 236};
  cam.rotation = 0;
  cam.zoom = 2.f * kRenderScale;
  return true;
}

void Render::Shutdown() {
  if (s_villageGround.id) UnloadTexture(s_villageGround);
  s_villageGround = {};
  s_terrainCache.valid = false;
  s_terrainCache.meadowPlants.clear();
  s_artN = 0;
  for (auto& sprite : s_coastalBuildings) {
    if (sprite.texture.id) UnloadTexture(sprite.texture);
    sprite = {};
  }
  for (auto& sprite : s_coastalPlants) {
    if (sprite.texture.id) UnloadTexture(sprite.texture);
    sprite = {};
  }
  for (auto& sprite : s_coastalProps) {
    if (sprite.texture.id) UnloadTexture(sprite.texture);
    sprite = {};
  }
  for (auto& sprite : s_landmarks) {
    if (sprite.texture.id) UnloadTexture(sprite.texture);
    sprite = {};
  }
  for (auto& sprite : s_furniture) {
    if (sprite.texture.id) UnloadTexture(sprite.texture);
    sprite = {};
  }
  for (auto& sprite : s_coastalNpcs) {
    if (sprite.texture.id) UnloadTexture(sprite.texture);
    sprite = {};
  }
  for (auto& row : s_coastalWalk) for (auto& sprite : row) {
    if (sprite.texture.id) UnloadTexture(sprite.texture);
    sprite = {};
  }
  for (auto& sprite : s_coastalStructures) {
    if (sprite.texture.id) UnloadTexture(sprite.texture);
    sprite = {};
  }
  for (auto& sprite : s_coastalSmall) {
    if (sprite.texture.id) UnloadTexture(sprite.texture);
    sprite = {};
  }
  if (audioReady) {
    if (musicOk) {
      StopMusicStream(village);
      UnloadMusicStream(village);
      village = {};
    }
    if (tideHum.frameCount) { UnloadSound(tideHum); tideHum = {}; }
    if (gull.frameCount) { UnloadSound(gull); gull = {}; }
    if (sfxPickup.frameCount) { UnloadSound(sfxPickup); sfxPickup = {}; }
    if (sfxDoor.frameCount) { UnloadSound(sfxDoor); sfxDoor = {}; }
    if (sfxTill.frameCount) { UnloadSound(sfxTill); sfxTill = {}; }
    if (sfxFest.frameCount) { UnloadSound(sfxFest); sfxFest = {}; }
  }
  audioReady = false;
  musicOk = false;
  artOk = false;
  if (tiles.id) { UnloadTexture(tiles); tiles = {}; }
  if (buildings.id) { UnloadTexture(buildings); buildings = {}; }
  if (actors.id) { UnloadTexture(actors); actors = {}; }
  if (props.id) { UnloadTexture(props); props = {}; }
  if (s_worldObjects.id) UnloadTexture(s_worldObjects);
  s_worldObjects = {};
  s_worldObjectsOk = false;
  if (scene.id) { UnloadRenderTexture(scene); scene = {}; }
  const unsigned defaultFontId = GetFontDefault().texture.id;
  if (font.texture.id && font.texture.id != defaultFontId) UnloadFont(font);
  if (fontSmall.texture.id && fontSmall.texture.id != defaultFontId &&
      fontSmall.texture.id != font.texture.id)
    UnloadFont(fontSmall);
  if (fontTiny.texture.id && fontTiny.texture.id != defaultFontId &&
      fontTiny.texture.id != font.texture.id && fontTiny.texture.id != fontSmall.texture.id)
    UnloadFont(fontTiny);
  font = {};
  fontSmall = {};
  fontTiny = {};
}

void Render::Text(float x, float y, const char* s, float size, Color c) const {
  const Font& f = size <= 10.f ? fontTiny : size <= 12.f ? fontSmall : font;
  DrawTextEx(f, s, {std::floor(x), std::floor(y)}, size, 0.f, c);
}

float Render::Measure(const char* s, float size) const {
  const Font& f = size <= 10.f ? fontTiny : size <= 12.f ? fontSmall : font;
  return MeasureTextEx(f, s, size, 0.f).x;
}

void Render::TextEllipsized(float x, float y, float width, const char* s, float size, Color c) const {
  if (!s || width <= 0) return;
  if (Measure(s, size) <= width) { Text(x, y, s, size, c); return; }
  const float suffixWidth = Measure("…", size);
  if (suffixWidth > width) return;
  std::string line;
  line.reserve(std::strlen(s) + 4);
  for (const char* p = s; *p;) {
    int cp = 0;
    const char* next = Utf8Next(p, &cp);
    const size_t prevLen = line.size();
    line.append(p, size_t(next - p));
    if (Measure(line.c_str(), size) + suffixWidth > width) {
      line.resize(prevLen);
      break;
    }
    p = next;
  }
  line += "…";
  Text(x, y, line.c_str(), size, c);
}

void Render::TextWrap(float x, float y, float w, const char* s, float size, Color c) const {
  if (!s) return;
  std::string line;
  line.reserve(64);
  float yy = y;
  const char* p = s;
  while (*p) {
    if (*p == '\n') {
      Text(x, yy, line.c_str(), size, c);
      line.clear();
      yy += size + 2;
      ++p;
      continue;
    }
    int cp = 0;
    const char* n = Utf8Next(p, &cp);
    const size_t prevLen = line.size();
    line.append(p, size_t(n - p));
    if (prevLen > 0 && Measure(line.c_str(), size) > w) {
      line.resize(prevLen);
      Text(x, yy, line.c_str(), size, c);
      line.assign(p, size_t(n - p));
      yy += size + 2;
    }
    p = n;
  }
  if (!line.empty()) Text(x, yy, line.c_str(), size, c);
}

void Render::PaperCard(float x, float y, float w, float h, float alpha) const {
  const int ix = int(std::floor(x));
  const int iy = int(std::floor(y));
  const int iw = int(std::floor(w));
  const int ih = int(std::floor(h));
  Fill(ix + 2, iy + 3, iw, ih, Fade(C(25, 43, 43), alpha * .20f));
  Fill(ix, iy, iw, ih, Fade(C(77, 103, 98), alpha));
  Fill(ix + 1, iy + 1, iw - 2, ih - 2, Fade(C(239, 231, 207), alpha));
  Fill(ix + 2, iy + 2, iw - 4, 1, Fade(C(255, 250, 229), alpha));
  Fill(ix + 2, iy + ih - 2, iw - 4, 1, Fade(C(207, 205, 178), alpha));
}

void Render::OverlayBegin() {
  BeginTextureMode(scene);
  BeginMode2D(UiCam());
}

void Render::OverlayPresent() {
  EndMode2D();
  EndTextureMode();
  Present();
}

void Render::DrawIcon(int propId, float x, float y, float w, float h) const {
  const int furniture=propId==32?7:propId==23?2:propId==46?12:propId==47?13:propId==13?3:-1;
  if(furniture>=0 && s_furniture[furniture].texture.id) {
    DrawCoastal(s_furniture[furniture],{x,y,w,h},WHITE);
    return;
  }
  DrawProp(props, propId, x, y, w, h, WHITE);
}

void Render::Present() {
  const float sw = float(std::max(1, GetScreenWidth()));
  const float sh = float(std::max(1, GetScreenHeight()));
  DrawTexturePro(scene.texture, {0, 0, float(scene.texture.width), -float(scene.texture.height)},
                 {0, 0, sw, sh}, {0, 0}, 0, WHITE);
}

void Render::DrawWorld(const World& w, float dt, const std::vector<Vec2>* route) {
  time += dt;
  const Pal pal = PalFor(w);
  const bool interior = w.scene != Scene::Overworld;
  cam.target.x = SnapToTexel(w.player.x);
  cam.target.y = SnapToTexel(w.player.y - 8.f);
  if (interior) {
    cam.target.x = std::floor(kRoomW * 0.5f);
    cam.target.y = std::floor(kRoomH * 0.45f);
  } else {
    cam.target.x = SnapToTexel(std::clamp(cam.target.x, float(kViewW) * 0.5f, kWorldW - kViewW * 0.5f));
    cam.target.y = SnapToTexel(std::clamp(cam.target.y, float(kViewH) * 0.5f, kWorldH - kViewH * 0.5f));
  }
  cam.zoom = 2.f * kRenderScale;
  cam.offset = {float(kPixelW * kRenderScale) * 0.5f, float(kPixelH * kRenderScale) * 0.5f};

  BeginTextureMode(scene);
  ClearBackground(interior ? C(28, 22, 20) : pal.skyMid);
  BeginMode2D(cam);

  const int wl = int(std::floor(w.WaterlineY()));
  const int wave = int(time * 2.f) & 1;
  const uint64_t seed = w.seed;
  const Color tint = pal.tint;
  const bool dungeon = w.scene == Scene::Mine || w.scene == Scene::Skull || w.scene == Scene::Volcano;
  const float mineLight = dungeon ? w.MineLightRadius() : 0.f;
  const bool glowRing = dungeon && w.WearingRing(ItemId::RingGlow);

  std::vector<std::pair<float, std::function<void()>>> foreground;
  foreground.reserve(48);
  auto actorAt = [&](int col, int row, Vec2 feet, Color light) {
    auto paint = [=]() {
      DrawEllipse(int(feet.x), int(feet.y) - 1, 4.5f, 1.8f, C(32, 44, 40, 65));
      DrawActor(actors, col, row, std::floor(feet.x), std::floor(feet.y), light);
    };
    foreground.emplace_back(feet.y, paint);
  };

  auto worldObjectAt = [&](const Texture2D& texture, int id, float x, float y,
                            float width, float height, Color light) {
    auto paint = [=, &w]() {
      Color color = light;
      const bool occluder = id <= WOSmithy || id == WOFruitTree;
      if (!interior && occluder && w.player.y < y &&
          CheckCollisionPointRec({w.player.x, w.player.y - 6}, {x - width*.5f, y - height, width, height}))
        color.a = 140;
      DrawWorldObject(texture, id, x, y, width, height, color);
    };
    foreground.emplace_back(y, paint);
  };

  auto furnitureAt = [&](int id, Vec2 feet, float width, float height) {
    DrawEllipse(int(feet.x), int(feet.y), width * .4f, 1.8f, C(42, 34, 28, 38));
    foreground.emplace_back(feet.y, [=, &w]() {
      const Rectangle box{feet.x-width*.5f, feet.y-height, width, height};
      Color light = WHITE;
      if (w.player.y < feet.y && CheckCollisionPointRec({w.player.x, w.player.y-5}, box)) light.a = 155;
      DrawCoastal(s_furniture[id], box, light);
    });
  };
  auto rugAt = [&](int x, int y, int width, int height) {
    Fill(x, y, width, height, C(67, 106, 111));
    DrawRectangleLines(x+1, y+1, width-2, height-2, C(177, 191, 168));
    DrawRectangleLines(x+3, y+3, width-6, height-6, C(101, 139, 135));
    for (int xx=x+2; xx<x+width; xx+=3) {
      Fill(xx,y-1,1,1,C(205,196,160)); Fill(xx,y+height,1,1,C(205,196,160));
    }
  };

  // Full silhouettes share foot anchors with Query/Act, including adjacent workshop annexes.
  auto landmarkAt = [&](Vec2 p, int style, const char* label) {
    const int spriteId = style <= 5 ? style : style==7 ? 6 : style==8 ? 7 : style==11 ? 4 : -1;
    const float heights[] = {33,34,32,48,31,20,22,28,18,20,23,30};
    const float height=heights[style];
    float width=style==6?36.f:22.f;
    if(spriteId>=0 && s_landmarks[spriteId].texture.id && s_landmarks[spriteId].texture.height > 0) {
      const auto& t=s_landmarks[spriteId].texture;
      width=height*float(t.width)/t.height;
    }
    DrawEllipse(int(p.x+1),int(p.y),width*.48f,2.5f,C(28,42,35,42));
    foreground.emplace_back(p.y, [=, &w]() {
      const Rectangle box{p.x-width*.5f,p.y-height,width,height};
      Color light=tint;
      if(w.player.y<p.y && CheckCollisionPointRec({w.player.x,w.player.y-5},box)) light.a=145;
      if(spriteId>=0) {
        if(s_landmarks[spriteId].texture.id) DrawCoastal(s_landmarks[spriteId],box,light);
        else DrawProp(props,20,box.x,box.y,box.width,box.height,light);
      } else if(style==6) {
        for(int y=-3;y<=3;y+=3) Fill(int(p.x)-19,int(p.y)+y,38,2,TintMaterial(C(152,116,72),light));
        DrawCoastal(s_coastalProps[9],box,light);
      } else {
        DrawCoastal(s_furniture[14],box,light);
        if(style==9) DrawCoastal(s_coastalSmall[5],{p.x-9,p.y-12,18,12},light);
        else DrawCoastal(s_furniture[4],{p.x-7,p.y-16,14,16},light);
      }
      const float textWidth=Measure(label,5);
      Fill(int(p.x-textWidth*.5f)-2,int(p.y)+4,int(textWidth)+4,7,TintMaterial(C(227,216,185),light));
      Text(p.x-textWidth*.5f,p.y+4,label,5,TintMaterial(C(61,79,69),light));
    });
  };

  // Soil plus growth sprite; shared by the home farm, greenhouse and island.
  auto drawPlot = [&](const FarmTile& t, Vec2 p) {
    if (!artOk) return;
    const Color soil = t.tilled ? (t.watered ? C(105, 87, 62) : C(150, 121, 80)) : C(158, 146, 106);
    // Unworked cells belong to the meadow; only cultivated ground gets visible furrows.
    if (t.tilled || t.crop != CropId::None) {
      for(int row=-4;row<4;++row) {
        const int inset=(row==-4||row==3)?1:0;
        Fill(int(p.x)-4+inset,int(p.y)+row,8-inset*2,1,TintMaterial(soil,tint));
      }
    }
    if (t.tilled) {
      for (int row = -2; row <= 2; row += 3)
        Fill(int(p.x) - 3, int(p.y) + row, 6, 1, TintMaterial(MixC(soil, C(65, 60, 45), .2f), tint));
    }
    if (t.crop == CropId::None) return;
    const int need = std::max(1, w.GrowNeed(t.crop));
    const int visualStage = t.giant ? 3 : std::min(3, (t.stage * 4) / need);
    const int cid = visualStage >= 3 ? TCrop3 :
                    (visualStage >= 2 ? TCrop2 : (visualStage >= 1 ? TCrop1 : TCrop0));
    DrawTile(tiles, cid, p.x - 4, p.y - 6, WHITE);
  };

  auto drawFishing = [&]() {
    for (const auto& spot : FishSpots(w.layoutId)) {
      if (spot.scene != w.scene) continue;
      const Vec2 p = spot.place.pos;
      if (spot.water != FishSpotKind::Ocean) {
        // Water lies beside the shared interaction point; the point is a bank.
        const int x = int(p.x) + 8;
        const int y = int(p.y) - (spot.water == FishSpotKind::River ? 32 : 16);
        const int h = spot.water == FishSpotKind::River ? 64 : 32;
        const int width = spot.water == FishSpotKind::River ? 16 : 32;
        const bool river = spot.water == FishSpotKind::River;
        for (int dy = 0; dy < h; ++dy) {
          const float t = (dy + .5f) / h;
          const float half = river ? width * .5f - 1 + std::sin(dy * .14f) * 1.3f :
                             width * .5f * std::sqrt(std::max(0.f, 1 - (2*t-1)*(2*t-1)));
          const float bend=std::sin(dy*.19f+.4f)*1.5f+std::sin(dy*.41f)*.7f;
          const float uneven=river?0.f:1.f+std::sin(dy*.23f+1.f)*1.1f;
          const int l=std::clamp(int(width*.5f-half+bend+uneven),0,width-1);
          const int r=std::clamp(int(width*.5f+half+bend-uneven*.4f),l+1,width);
          Fill(x + l - 2, y + dy, r - l + 4, 1, TintMaterial(C(146, 144, 104), tint));
          Fill(x + l, y + dy, r - l, 1, TintMaterial(C(68, 137, 139), tint));
          for (int dx = l; dx < r; dx += 8) {
            const int span = std::min(8, r - dx);
            Color waterTint = tint;
            waterTint.a = 90;
            Blit(tiles, {float((TWaterS0 + wave) % kAtlasCols * 16),
                         float((TWaterS0 + wave) / kAtlasCols * 16 + (dy % 8) * 2),
                         float(span * 2), 2}, float(x + dx), float(y + dy), float(span), 1, waterTint);
          }
          if (dy % 9 == 0 && r - l > 8)
            Fill(x + l + 3, y + dy, std::min(5, r - l - 6), 1,
                 TintMaterial(C(124, 176, 164), tint));
        }
        if (river && w.scene == Scene::Overworld) {
          for (int dx = -kTile; dx < width + kTile; dx += kTile)
            for (int dy = 0; dy < 2 * kTile; dy += kTile)
              DrawTile(tiles, TDeck, float(x + dx), kDikeTop + float(dy), tint);
          Fill(x - kTile, int(kDikeTop) - 1, width + 2 * kTile, 1, C(91, 69, 40));
          Fill(x - kTile, int(kDikeTop) + 2 * kTile, width + 2 * kTile, 1, C(91, 69, 40));
        }
      }
      // A low fishing platform replaces the upright placeholder boat/door.
      for (int plank = 0; plank < 4; ++plank) {
        Fill(int(p.x) - 5, int(p.y) - 5 + plank * 2, 13, 2,
             TintMaterial(plank % 2 ? C(143, 112, 72) : C(164, 132, 87), tint));
        Fill(int(p.x) - 4, int(p.y) - 5 + plank * 2, 1, 1, TintMaterial(C(82, 70, 49), tint));
      }
      DrawLine(int(p.x) + 5, int(p.y) - 3, int(p.x) + 10, int(p.y) - 10,
               TintMaterial(C(103, 87, 50), tint));
    }
  };

  auto drawActors = [&]() {
    if (!artOk) return;
    const int walkFrame = (w.moving && !w.sitting) ? (int(time * 10.f) % 8) : 0;
    for (const auto& n : w.npcs) {
      Vec2 npcPos = n.pos;
      if (w.scene == Scene::Island) {
        if (n.id == NpcId::Parrot)
          npcPos = {48.f, 48.f};
        else if (n.id == NpcId::Diver)
          npcPos = {80.f, 72.f};
        else if (n.id == NpcId::QQ)
          npcPos = {128.f, 72.f};
        else
          continue;
      } else if (w.scene == Scene::Desert) {
        if (n.id == NpcId::QQ)
          npcPos = {48.f, 48.f};
        else
          continue;
      }
      if (npcPos.x < 0) continue;
      if (interior) {
        if (npcPos.x > kRoomW || npcPos.y > kRoomH) continue;
      } else if (!NpcInTown(n.id, GetSeason(w.clock.day)) &&
                 !(HasFlag(w.flags, Flag::Married) && n.id == w.spouseId)) {
        continue;
      }
      const int i = int(n.id);
      actorAt(i % 8, 4 + i / 8, npcPos, tint);
    }
    const int d = Dir4(w.facing);
    int dirRow = 0;  // south
    if (d == 2) dirRow = 1;       // west
    else if (d == 0) dirRow = 2;  // east
    else if (d == 3) dirRow = 3;  // north
    if (w.hasBoat && !w.inBoat && !interior)
      DrawProp(props, 9, BoatDock(w.layoutId).pos.x - 10, BoatDock(w.layoutId).pos.y - 4, 16, 8, tint);
    if (w.inBoat && !interior)
      DrawProp(props, 9, std::floor(w.player.x) - 10, std::floor(w.player.y) - 4, 16, 8, tint);
    actorAt(walkFrame, dirRow, w.player, tint);
    if (w.coopOn) {
      const int d2 = Dir4(w.coopFacing);
      int row2 = 0;
      if (d2 == 2) row2 = 1;
      else if (d2 == 0) row2 = 2;
      else if (d2 == 3) row2 = 3;
      const int wf2 = w.coopMoving ? (int(time * 10.f) % 8) : 0;
      actorAt(wf2, row2, w.coopPos, TintMaterial(C(220, 196, 160), tint));
    }
  };

  if (interior && artOk) {
    // Oyster-plaster walls, wood planks and blue-green textiles share the village palette.
    const bool stoneRoom = dungeon || w.scene == Scene::Cellar || w.scene == Scene::Sewer;
    Fill(0, 0, int(kRoomW), int(kRoomH), C(65, 64, 53));
    Fill(8, 16, int(kRoomW)-16, int(kRoomH)-24, stoneRoom ? C(117, 123, 109) : C(170, 144, 103));
    for (int y=16; y<int(kRoomH)-8; y+=8) {
      for (int x=8; x<int(kRoomW)-8; ++x) {
        if ((x+y*3)%37==0) Fill(x,y+4,3,1,stoneRoom ? C(127,132,117) : C(182,155,112));
      }
      Fill(8,y,int(kRoomW)-16,1,stoneRoom ? C(99,108,99) : C(145,119,86));
      for (int x=8+((y/8)%2)*20; x<int(kRoomW)-8; x+=40)
        Fill(x,y,1,8,stoneRoom ? C(99,108,99) : C(145,119,86));
    }
    Fill(4, 2, int(kRoomW)-8, 14, stoneRoom ? C(102,111,102) : C(221,211,179));
    Fill(4, 15, int(kRoomW)-8, 2, C(97,77,56));
    Fill(4, 2, int(kRoomW)-8, 2, C(89,71,54));
    for (int x : {4, 76, 152}) Fill(x,2,3,15,C(110,86,58));
    Fill(4,16,4,int(kRoomH)-20,C(110,89,62));
    Fill(int(kRoomW)-8,16,4,int(kRoomH)-20,C(110,89,62));
    if (!stoneRoom) {
      for (int x : {24, 112}) {
        Fill(x,4,20,11,C(99,77,56)); Fill(x+2,5,16,8,C(128,174,170));
        Fill(x+9,5,2,8,C(226,217,185)); Fill(x+2,9,16,1,C(226,217,185));
        Fill(x-1,4,3,12,C(62,103,113)); Fill(x+18,4,3,12,C(62,103,113));
        DrawTriangle({float(x+2),18}, {float(x+25),36}, {float(x+17),18}, C(244,226,170,24));
      }
      rugAt(60,68,40,14);
    }
    // Storage stays along the back wall, leaving the central aisle and exit open.
    if (!dungeon && w.scene != Scene::Greenhouse && w.scene != Scene::Island &&
        w.scene != Scene::Desert && w.scene != Scene::Sewer && w.scene != Scene::Movie) {
      furnitureAt(4,{58,28},17,22);
      furnitureAt(10,{140,27},10,13);
    }
    if (w.scene == Scene::Home) {
      rugAt(22,30,29,20);
      furnitureAt(0,InteriorBed().pos,18,26);
      furnitureAt(1,InteriorStove().pos,17,20);
      furnitureAt(2,InteriorJournal().pos,21,15);
      furnitureAt(3,InteriorChest().pos,16,14);
      furnitureAt(6,{72,65},10,13);
      furnitureAt(7,{24,67},9,11);
      if (s_worldObjectsOk) {
        worldObjectAt(s_worldObjects, WOWorkbench, InteriorCraft().pos.x, InteriorCraft().pos.y,
                      18, 14, WHITE);
        worldObjectAt(s_worldObjects, WOPet, InteriorPet().pos.x, InteriorPet().pos.y + 4, 12, 12, WHITE);
      }
      if (HasFlag(w.flags, Flag::HasChild)) {
        const int kid = int(NpcId::Kid);
        actorAt(kid % 8, 4 + kid / 8, InteriorChild().pos, tint);
      }
      if (w.houseLevel >= 3 || HasFlag(w.flags, Flag::House3)) {
        const auto hatch=InteriorCellarDoor().pos;
        Fill(int(hatch.x)-7,int(hatch.y)-5,14,10,C(73,59,43));
        for(int y=-4;y<5;y+=2) Fill(int(hatch.x)-6,int(hatch.y)+y,12,1,C(143,110,70));
        Fill(int(hatch.x)+3,int(hatch.y),2,2,C(192,168,112));
      }
    } else if (dungeon) {
      for (int ty = 0; ty < int(kRoomH); ty += kTile) {
        for (int tx = 0; tx < int(kRoomW); tx += kTile) {
          int id = TCobble;
          if (ty < 16 || ty >= int(kRoomH) - 16 || tx < 8 || tx >= int(kRoomW) - 8) id = TWall2;
          DrawTile(tiles, id, float(tx), float(ty), WHITE);
        }
      }
      const float lightR2 = mineLight * mineLight;
      for (const auto& r : w.mineRocks) {
        if (r.broken) continue;
        const float dx = r.pos.x - w.player.x, dy = r.pos.y - w.player.y;
        if (dx * dx + dy * dy > lightR2) continue;
        DrawProp(props, 0, r.pos.x - 4, r.pos.y - 8, 8, 8, tint);
      }
      for (const auto& m : w.mineMobs) {
        if (m.dead || m.fled || !s_worldObjectsOk) continue;
        const float dx = m.pos.x - w.player.x, dy = m.pos.y - w.player.y;
        if (dx * dx + dy * dy > lightR2) continue;
        worldObjectAt(s_worldObjects, WOMobFirst + int(m.kind), m.pos.x, m.pos.y + 4, 12, 12,
                        WHITE);
      }
      if (w.scene == Scene::Mine && s_worldObjectsOk)
        worldObjectAt(s_worldObjects, WOLadder, InteriorLadder().pos.x, InteriorLadder().pos.y + 8,
                        16, 16, WHITE);
    } else if (w.scene == Scene::Coop || w.scene == Scene::Barn) {
      if (s_worldObjectsOk && (!w.coopAnimals.empty() || !w.barnAnimals.empty())) {
        constexpr int kMaxDrawnAnimals = 128;
        int drawn = 0;
        for (const auto& p : w.AnimalPresences()) {
          if (p.scene != w.scene) continue;
          const auto& herd = p.ref.area == 0 ? w.coopAnimals : w.barnAnimals;
          if (p.ref.index < 0 || p.ref.index >= (int)herd.size()) continue;
          const auto& a = herd[size_t(p.ref.index)];
          worldObjectAt(s_worldObjects, WOAnimalFirst + int(a.kind), p.pos.x, p.pos.y + 4, 12, 12,
                        WHITE);
          if (++drawn >= kMaxDrawnAnimals) break;
        }
      }
    } else if (w.scene == Scene::Hall) {
      rugAt(55,39,50,24);
      furnitureAt(11,InteriorBundle().pos,26,28);
      furnitureAt(2,{30,59},20,15);
      furnitureAt(6,{30,72},10,13);
      furnitureAt(8,{130,55},12,30);
    } else if (w.scene == Scene::Museum) {
      rugAt(60,38,34,22);
      furnitureAt(4,InteriorMuseum().pos,23,28);
      furnitureAt(4,InteriorMuseumMineral().pos,23,28);
      furnitureAt(2,{30,54},20,15);
    } else if (w.scene == Scene::Smith) {
      if (s_worldObjectsOk)
        worldObjectAt(s_worldObjects, WOAnvil, InteriorAnvil().pos.x, InteriorAnvil().pos.y + 6,
                        16, 16, WHITE);
    } else if (w.scene == Scene::Carpenter) {
      const auto pile = InteriorWoodPile().pos;
      for (int i = 0; i < 3; ++i)
        DrawProp(props, 13, pile.x - 10 + i * 6, pile.y - 8 + (i % 2) * 3, 10, 10, WHITE);
      if (s_worldObjectsOk)
        worldObjectAt(s_worldObjects, WOWorkbench, InteriorDesk().pos.x, InteriorDesk().pos.y + 6,
                        18, 14, WHITE);
    } else if (w.scene == Scene::Saloon) {
      furnitureAt(5,InteriorBar().pos,35,23);
      for (int x : {36,120}) {
        rugAt(x-13,51,27,25);
        furnitureAt(2,{float(x),60},20,14);
        furnitureAt(6,{float(x),76},10,13);
      }
    } else if (w.scene == Scene::Movie) {
      Fill(43,17,74,25,C(83,72,61)); Fill(47,19,66,20,C(217,212,182));
      Fill(41,17,6,28,C(63,101,112)); Fill(113,17,6,28,C(63,101,112));
      Fill(48,20,64,18,C(167,191,173)); Fill(48,30,64,8,C(91,145,145));
      DrawTriangle({48,30},{76,30},{62,24},C(116,139,118));
      DrawCoastal(s_coastalBuildings[6],{96,21,9,16},C(224,221,186));
      for(int x=52;x<110;x+=11) Fill(x,34,6,1,C(181,202,177));
      rugAt(65,46,30,33);
      for(int y : {56,73}) for(int x : {38,60,100,122}) furnitureAt(6,{float(x),float(y)},12,16);
    } else if (w.scene == Scene::Wizard) {
      rugAt(30,36,40,28);
      furnitureAt(4,{116,40},24,31);
      furnitureAt(2,{100,63},23,16);
      furnitureAt(9,{32,30},5,16);
      furnitureAt(9,{67,30},5,16);
    } else if (w.scene == Scene::Joja) {
      for(int x : {30,130}) { furnitureAt(4,{float(x),43},23,29); furnitureAt(3,{float(x),68},17,14); }
      furnitureAt(5,w.PlayPlace(InteractKind::JojaCounter).pos,34,23);
    } else if (w.scene == Scene::Greenhouse) {
      for (int i = 0; i < (int)w.ghFarm.size(); ++i)
        drawPlot(w.ghFarm[i], GhCellPos(i % kGhCols, i / kGhCols));
    } else if (w.scene == Scene::Hutch) {
      if (s_worldObjectsOk) {
        worldObjectAt(s_worldObjects, WOHutchPen, InteriorHutchPen().pos.x,
                        InteriorHutchPen().pos.y + 8, 24, 18, WHITE);
        if (w.hutchCritter != ItemId::None)
          worldObjectAt(s_worldObjects, WOHutchCritter, InteriorHutchPen().pos.x,
                          InteriorHutchPen().pos.y + 6, 10, 10, WHITE);
      }
    } else if (w.scene == Scene::Cellar) {
      for (int i = 0; i < (int)w.casks.size(); ++i) {
        const Vec2 p = InteriorCask(i).pos;
        if (s_worldObjectsOk) worldObjectAt(s_worldObjects, WOCask, p.x, p.y + 6, 14, 16, WHITE);
      }
    } else {
      furnitureAt(5,InteriorCounter().pos,36,24);
      furnitureAt(4,{30,40},19,25);
      furnitureAt(3,{130,58},16,14);
      furnitureAt(7,{28,68},10,12);
      furnitureAt(10,{42,68},10,13);
    }
    if (w.scene == Scene::Island)
      for (int i = 0; i < (int)w.islandFarm.size(); ++i) drawPlot(w.islandFarm[i], IslandFarmCellPos(i));
    const auto exit = InteriorDoor().pos;
    Fill(int(exit.x)-10,int(exit.y)-3,20,8,C(211,195,151));
    for (int x : {-12,10}) Fill(int(exit.x)+x,int(exit.y)-5,2,10,C(95,71,49));
    Fill(int(exit.x)-9,int(exit.y)+3,18,1,C(122,100,71));
    drawFishing();
    if (w.scene == Scene::Island) {
      const auto p = w.PlayPlace(InteractKind::VolcanoDoor).pos;
      landmarkAt(p, 11, "火礁");
    }
    if (w.scene == Scene::Desert) {
      const auto p = w.PlayPlace(InteractKind::SkullDoor).pos;
      landmarkAt(p, 4, "深穴");
    }
    if (w.scene == Scene::Wizard || w.scene == Scene::Volcano || w.scene == Scene::Sewer) {
      const auto kind = w.scene == Scene::Wizard ? InteractKind::DarkShrine :
                        (w.scene == Scene::Volcano ? InteractKind::Forge : InteractKind::SewerStatue);
      const auto p = w.PlayPlace(kind).pos;
      DrawProp(props, 34, p.x - 7, p.y - 12, 14, 14, tint);
    }
    drawActors();
    std::stable_sort(foreground.begin(), foreground.end(), [](const auto& a, const auto& b) { return a.first < b.first; });
    for (const auto& entry : foreground) entry.second();
    if (dungeon) DrawDungeonShade(w.player.x, w.player.y, mineLight);
    if (glowRing) DrawGlowRing(w.player.x, w.player.y - 4.f, time);
    if (route) {
      for (size_t i = 0; i < route->size(); ++i) {
        const Vec2 p = (*route)[i];
        Fill(int(p.x) - 1, int(p.y) - 1, 2, 2, C(232, 208, 120, 200));
      }
    }
    EndMode2D();
    EndTextureMode();
    return;
  }

  Fill(0, 0, int(kWorldW), int(kDeepTop), pal.skyTop);
  Fill(0, int(kDeepTop) - 16, int(kWorldW), 10, pal.skyMid);
  Fill(0, int(kDeepTop) - 6, int(kWorldW), 6, pal.skyBot);

  if (artOk) {
    BuildTerrainCache(s_terrainCache, seed, w.layoutId);
    const float left = cam.target.x - float(kViewW) * 0.5f;
    const float right = cam.target.x + float(kViewW) * 0.5f;
    const float top = cam.target.y - float(kViewH) * 0.5f;
    const float bottom = cam.target.y + float(kViewH) * 0.5f;
    constexpr int kMargin = 2;
    int col0 = int(std::floor(left / float(kTile))) - kMargin;
    int col1 = int(std::floor(right / float(kTile))) + kMargin;
    int row0 = int(std::floor(top / float(kTile))) - kMargin;
    int row1 = int(std::floor(bottom / float(kTile))) + kMargin;
    col0 = std::clamp(col0, 0, kCacheCols - 1);
    col1 = std::clamp(col1, 0, kCacheCols - 1);
    row0 = std::clamp(row0, 0, kCacheRows - 1);
    row1 = std::clamp(row1, 0, kCacheRows - 1);
    const int terrainRow1 =
        s_villageGround.id ? std::min(row1, int(kFlatsTop) / kTile - 1) : row1;
    for (int row = row0; row <= terrainRow1; ++row) {
      const int ty = row * kTile;
      for (int col = col0; col <= col1; ++col) {
        const int tx = col * kTile;
        int base = s_terrainCache.ids[row][col];
        int id = base;
        if (base == TWaterD0) id = TWaterD0 + wave;
        const bool grass = id == TGrass0 || id == TGrass1 || id == TGrass2 ||
                           id == TGrass3 || id == TGrass4 || id == TFlower ||
                           id == TPebble || id == THill;
        const bool sand = id == TSand || id == TSand2 || id == TWetSand;
        const bool mud = id == TMud || id == TMudWet || id == TReef;
        const bool path = id == TPath || id == TPathEdge;
        if (grass || sand || mud || path) {
          Color material = grass ? C(126, 148, 96) : sand ? C(210, 193, 147) :
                           mud ? C(139, 130, 103) : C(180, 163, 120);
          const float patch = ValueNoise(tx * .018f, ty * .018f, seed ^ 717ull);
          material = MixC(material, grass ? C(146, 159, 106) : C(197, 181, 140), patch * .24f);
          Fill(tx, ty, kTile, kTile, TintMaterial(material, tint));
          Color detail = tint;
          detail.a = grass ? 24 : 42;
          DrawTile(tiles, id, float(tx), float(ty), detail);
        } else {
          DrawTile(tiles, id, float(tx), float(ty), tint);
        }
      }
    }
    if (s_villageGround.id)
      DrawTexturePro(s_villageGround,
                     {0, 0, float(s_villageGround.width), float(s_villageGround.height)},
                     {0, kFlatsTop, kWorldW, kWorldH - kFlatsTop}, {0, 0}, 0, tint);
    for (int col = col0; col <= col1; ++col) {
      const int tx = col * kTile;
      const int dy = s_terrainCache.dikeDy[col];
      DrawTile(tiles, TDikeTop, float(tx), kDikeTop + float(dy), tint);
      DrawTile(tiles, TDikeFace, float(tx), kDikeTop + kTile + float(dy), tint);
    }
    float waterline[kCacheCols * kTile];
    for (int x = col0 * kTile; x < (col1 + 1) * kTile; ++x)
      waterline[x] = WaterlineAtX(w.WaterlineY(), float(x), seed);
    // Batch the solid water pass before its texture pass to avoid one texture
    // switch per shoreline strip; vertical gradients also remove depth bands.
    for(int x=col0*kTile;x<(col1+1)*kTile;++x) {
      const int topY=std::max(0,int(std::floor(top)));
      const int bottomY=std::min(int(std::ceil(bottom)),int(std::ceil(waterline[x])));
      if(bottomY<=topY) continue;
      const auto depthColor=[&](float y) {
        const float depth=std::clamp((waterline[x]-y)/65.f,0.f,1.f);
        return TintMaterial(MixC(C(91,153,146),C(37,101,111),depth),tint);
      };
      // Separate deep span so a tall camera view does not stretch the shallow band.
      const int knee=std::clamp(int(waterline[x])-65,topY,bottomY);
      if(knee>topY) DrawRectangle(x,topY,1,knee-topY,depthColor(float(topY)));
      if(bottomY>knee) DrawRectangleGradientV(x,knee,1,bottomY-knee,depthColor(float(knee)),depthColor(float(bottomY)));
    }
    // Clip water texels to the same per-column waterline used by CanWalk.
    // A whole foam tile used to paint stairs far inland of the actual shore.
    Color waterDetail = tint;
    waterDetail.a = 22;
    const int waterId = TWaterD0 + wave;
    const float waterSrcX = float((waterId % kAtlasCols) * 16);
    const float waterSrcY = float((waterId / kAtlasCols) * 16);
    for (int row = row0; row <= row1; ++row) {
      const int ty = row * kTile;
      for (int col = col0; col <= col1; ++col) {
        const int tx = col * kTile;
        float minWl = waterline[tx];
        float maxWl = minWl;
        for (int dx = 1; dx < kTile; ++dx) {
          const float wlx = waterline[tx + dx];
          if (wlx < minWl) minWl = wlx;
          if (wlx > maxWl) maxWl = wlx;
        }
        if (maxWl <= float(ty)) continue;
        if (minWl >= float(ty + kTile)) {
          Blit(tiles, {waterSrcX, waterSrcY, 16.f, 16.f},
               float(tx), float(ty), float(kTile), float(kTile), waterDetail);
          continue;
        }
        for (int dx = 0; dx < kTile; ++dx) {
          const float localWl = waterline[tx + dx];
          const float height = std::clamp(localWl - float(ty), 0.f, float(kTile));
          if (height <= 0.f) continue;
          Blit(tiles, {waterSrcX + float(dx * 2), waterSrcY, 2.f, height * 2.f},
               float(tx + dx), float(ty), 1.f, height, waterDetail);
        }
      }
    }
    {
      const int x0 = std::max(0, col0 * kTile);
      const int x1 = std::min(int(kWorldW) - 1, (col1 + 1) * kTile - 1);
      for (int x = x0; x <= x1; ++x) {
        const float localWl = waterline[x];
        const float wobble = std::sin(float(x) * 0.21f + time * 1.35f) * .4f +
                             std::sin(float(x) * 0.07f - time * 0.72f) * .5f;
        const int fy = int(localWl + wobble);
        if (fy < int(top) - 2 || fy > int(bottom) + 2) continue;
        const float foam=ValueNoise(x*.13f,time*.22f,seed^413ull);
        if(foam>.3f) {
          Color crest=pal.foam; crest.a=static_cast<unsigned char>(80+foam*135);
          DrawRectangle(x,fy,1,1,crest);
          if(foam>.66f) DrawRectangle(x,fy-1,1,1,Color{231,239,212,100});
        }
      }
    }
    for (const auto& plant : s_terrainCache.meadowPlants) {
      if (plant.x < left - 16.f || plant.x > right + 16.f ||
          plant.y < top - 16.f || plant.y > bottom + 16.f)
        continue;
      foreground.emplace_back(plant.y, [=]() {
        DrawCoastal(s_coastalPlants[plant.id],
                    {plant.x - plant.size * .5f, plant.y - plant.size * .7f, plant.size, plant.size * .7f},
                    TintMaterial(C(190, 207, 164), tint));
      });
    }
    // Reeds grow in irregular pockets rather than in evenly spaced rows.
    for(int i=0;i<21;++i) {
      const uint64_t h=Mix(seed^uint64_t(661+i*97));
      const float x=14.f+float(h%1500)/10.f;
      const float y=kBeachTop-9.f+float((h>>17)%130)/10.f;
      if(ValueNoise(x*.055f,y*.055f,seed^77ull)<.48f ||
         y < WaterlineAtX(w.WaterlineY(),x,seed)) continue;
      const float size=6.f+float((h>>32)%5);
      DrawCoastal(s_coastalPlants[1],{x,y-size,size*.7f,size},TintMaterial(C(190,208,165),tint));
    }

    const Place coastalPlaces[] = {ShopRect(w.layoutId), HomeRect(w.layoutId), SaloonRect(w.layoutId), BoatyardRect(w.layoutId),
                                    LabRect(w.layoutId), {"渔舍", {536, 236}, 16}, {"灯塔", {24, 120}, 12}};
    for (int i = 0; i < 7; ++i) {
      const Vec2 door = coastalPlaces[i].pos;
      if (!s_coastalBuildings[i].texture.id) {
        DrawBuilding(buildings, i, door.x, door.y, tint);
        continue;
      }
      const Rectangle box = CoastalBuildingBox(i, door);
      // A short apron joins the threshold to the street without moving Query.
      for(int step=0;step<3;++step) {
        const int sx=int(door.x)-3+(step%2)*2;
        Fill(sx,int(door.y)+step*3,5-step%2,2,TintMaterial(C(171,165,133),tint));
      }
      DrawEllipse(int(box.x + box.width * .5f + 2), int(door.y),
                  box.width * .49f, 4.f, C(32, 44, 40, 65));
      foreground.emplace_back(door.y, [=, &w]() {
        Color light = tint;
        // Buildings are visual occluders, not new collision. Reveal the player
        // under the roof so walking behind the larger art stays legible.
        if (w.player.y < door.y && CheckCollisionPointRec({w.player.x, w.player.y - 6}, box))
          light.a = 135;
        DrawCoastal(s_coastalBuildings[i], box, light);
        if (pal.night || w.clock.minute >= 18 * 60) {
          const float glowX = i == 0 ? box.x + box.width * .34f : door.x;
          BeginBlendMode(BLEND_ADDITIVE);
#if RAYLIB_VERSION_MAJOR >= 6
          DrawCircleGradient({glowX, door.y - 4}, 13.f,
                             C(255, 183, 78, 48), C(255, 183, 78, 0));
#else
          DrawCircleGradient(int(glowX), int(door.y - 4), 13.f,
                             C(255, 183, 78, 48), C(255, 183, 78, 0));
#endif
          EndBlendMode();
        }
      });
    }
    auto yardWall = [&](int x,int y,int length) {
      for(int offset=0;offset<length;) {
        const auto h=Mix(uint64_t(x*97+offset*719));
        const int stoneW=std::min(4+int(h%4),length-offset);
        const int sy=y+int((h>>8)%3)-1;
        Fill(x+offset,sy,stoneW,2,TintMaterial(C(129,132,103),tint));
        Fill(x+offset,sy,stoneW-1,1,TintMaterial(C(180,176,138),tint));
        offset+=stoneW+1;
      }
    };
    yardWall(37, 244, 24);
    yardWall(82, 244, 10);
    yardWall(126, 238, 22);
    yardWall(173, 239, 17);
    yardWall(254, 239, 25);
    // Plant groups frame the yards; keep the doors, board and boat approach open.
    struct Plant { int id; Vec2 feet; float width; float height; };
    const Plant plants[] = {
        {4, {38, 224}, 22, 30}, {0, {43, 236}, 13, 10},
        {2, {92, 239}, 10, 8}, {0, {126, 236}, 11, 9},
        {4, {180, 233}, 20, 28}, {2, {174, 242}, 9, 7},
        {0, {265, 235}, 14, 10}, {4, {282, 226}, 23, 31},
        {1, {90, 180}, 11, 13}, {1, {102, 178}, 10, 12},
        {0, {46, 242}, 12, 9}, {2, {55, 241}, 7, 6},
        {0, {139, 236}, 10, 8}, {2, {146, 237}, 7, 6},
        {0, {270, 237}, 12, 9}, {2, {262, 237}, 8, 6},
        {4, {288, 279}, 26, 34}, {0, {278, 286}, 13, 10},
        {4, {161, 298}, 24, 33}, {0, {172, 303}, 13, 10},
        {4, {365, 278}, 26, 34}, {2, {357, 287}, 9, 7},
    };
    for (const auto& plant : plants) {
      if (!s_coastalPlants[plant.id].texture.id) continue;
      if (plant.id==1 && plant.feet.y < WaterlineAtX(w.WaterlineY(),plant.feet.x,seed)) continue;
      DrawEllipse(int(plant.feet.x), int(plant.feet.y), plant.width * .36f, 2,
                  C(32, 44, 40, 45));
      foreground.emplace_back(plant.feet.y, [=, &w]() {
        const Rectangle box = {plant.feet.x - plant.width * .5f,
                               plant.feet.y - plant.height, plant.width, plant.height};
        Color light = TintMaterial(C(212, 222, 190), tint);
        if (w.player.y < plant.feet.y && CheckCollisionPointRec({w.player.x, w.player.y - 6}, box))
          light.a = 140;
        DrawCoastal(s_coastalPlants[plant.id], box, light);
      });
    }
    landmarkAt(MineEntrance(w.layoutId).pos, 4, "潮窟");
    if (s_worldObjectsOk) {
      worldObjectAt(s_worldObjects, WOCoop, CoopRect(w.layoutId).pos.x, CoopRect(w.layoutId).pos.y + 4, 24, 24, tint);
      worldObjectAt(s_worldObjects, WOBarn, BarnRect(w.layoutId).pos.x, BarnRect(w.layoutId).pos.y + 4, 24, 24, tint);
      worldObjectAt(s_worldObjects, WOSmithy, SmithRect(w.layoutId).pos.x, SmithRect(w.layoutId).pos.y + 4, 24, 24,
                      tint);
    }
    landmarkAt(HallRect(w.layoutId).pos, 0, "公所");
    landmarkAt(CarpenterRect(w.layoutId).pos, 9, "木工棚");
    landmarkAt(MuseumRect(w.layoutId).pos, 10, "标本屋");
    if (s_worldObjectsOk) {
      if (HasFlag(w.flags, Flag::HasGreenhouse))
        worldObjectAt(s_worldObjects, WOGreenhouse, GreenhouseRect(w.layoutId).pos.x,
                        GreenhouseRect(w.layoutId).pos.y + 4, 24, 24, tint);
      if (HasFlag(w.flags, Flag::HasHutch))
        worldObjectAt(s_worldObjects, WOHutch, HutchRect(w.layoutId).pos.x, HutchRect(w.layoutId).pos.y + 4, 24, 24,
                        tint);
      worldObjectAt(s_worldObjects, WOFishPond, FishPondPlace(w.layoutId).pos.x + 14, FishPondPlace(w.layoutId).pos.y + 3,
                      18, 14, tint);
    }
    drawFishing();
    struct Landmark { InteractKind kind; int style; };
    for (const auto entry : {Landmark{InteractKind::SewerStatue,5},
                             Landmark{InteractKind::WizardDoor,3},
                             Landmark{InteractKind::MovieDoor,1},
                             Landmark{InteractKind::JojaDoor,2},
                             Landmark{InteractKind::IslandWarp,6},
                             Landmark{InteractKind::SkullDoor,7},
                             Landmark{InteractKind::QuarryRock,8}}) {
      const auto place=w.PlayPlace(entry.kind);
      landmarkAt(place.pos,entry.style,place.name);
    }
    if (s_worldObjectsOk) {
      for (const auto& t : w.fruitTrees)
        worldObjectAt(s_worldObjects, WOFruitTree, t.pos.x, t.pos.y + 3, 18, 20, tint);
      if (HasFlag(w.flags, Flag::HasScarecrow) || w.scarecrowOnFarm)
        worldObjectAt(s_worldObjects, WOScarecrow, ScarecrowPlace(w.layoutId).pos.x,
                        ScarecrowPlace(w.layoutId).pos.y + 3, 16, 18, tint);
      if (HasFlag(w.flags, Flag::HasHorse))
        worldObjectAt(s_worldObjects, WOHorse, HorsePlace(w.layoutId).pos.x, HorsePlace(w.layoutId).pos.y + 4, 18,
                        16, tint);
      if (IsTravelCartDay(w.clock.day))
        worldObjectAt(s_worldObjects, WOTravelCart, TravelCartPlace(w.layoutId).pos.x,
                        TravelCartPlace(w.layoutId).pos.y + 4, 22, 18, tint);
      for (const auto& machine : w.machines) {
        worldObjectAt(s_worldObjects, WOMachineFirst + int(machine.kind), machine.pos.x,
                        machine.pos.y + 4, 14, 16, tint);
        if (machine.output != ItemId::None) {
          DrawRectangle(int(machine.pos.x) - 2, int(machine.pos.y) - 14, 4, 2,
                        C(240, 208, 84, 230));
          DrawRectangle(int(machine.pos.x) - 1, int(machine.pos.y) - 16, 2, 2,
                        C(248, 236, 200, 230));
        }
      }
      bool hasOutdoorAnimal = false;
      for (const auto& a : w.coopAnimals)
        if (a.CanCare() && a.outside) { hasOutdoorAnimal = true; break; }
      if (!hasOutdoorAnimal) {
        for (const auto& a : w.barnAnimals)
          if (a.CanCare() && a.outside) { hasOutdoorAnimal = true; break; }
      }
      if (hasOutdoorAnimal) {
        constexpr int kMaxDrawnAnimals = 128;
        int drawn = 0;
        for (const auto& p : w.AnimalPresences()) {
          if (p.scene != Scene::Overworld) continue;
          if (p.pos.x < left - 16.f || p.pos.x > right + 16.f ||
              p.pos.y < top - 16.f || p.pos.y > bottom + 16.f)
            continue;
          const auto& herd = p.ref.area == 0 ? w.coopAnimals : w.barnAnimals;
          if (p.ref.index < 0 || p.ref.index >= (int)herd.size()) continue;
          const auto& a = herd[size_t(p.ref.index)];
          worldObjectAt(s_worldObjects, WOAnimalFirst + int(a.kind), p.pos.x, p.pos.y + 4, 12, 12,
                        tint);
          if (++drawn >= kMaxDrawnAnimals) break;
        }
      }
    }
    DrawProp(props, 25, QuestBoardPlace(w.layoutId).pos.x - 6, QuestBoardPlace(w.layoutId).pos.y - 12, 12, 12, tint);
    DrawProp(props, 13, ShippingBinPlace(w.layoutId).pos.x - 6, ShippingBinPlace(w.layoutId).pos.y - 8, 12, 12, tint);
    if (IsFestivalDay(w.clock.day)) {
      for (int i = 0; i < 9; ++i)
        DrawProp(props, 11, 140.f + i * 18.f, 176.f + float(i % 3) * 4.f, 8, 12, WHITE);
      DrawProp(props, 27, FestivalStallPlace(w.layoutId).pos.x - 8, FestivalStallPlace(w.layoutId).pos.y - 16, 16, 16, WHITE);
    }
  } else {
    Fill(0, int(kFlatsTop), int(kWorldW), int(kWorldH), C(72, 124, 68));
  }

  for (int i = 0; i < (int)w.farm.size(); ++i) {
    const int col = i % kFarmCols;
    const int row = i / kFarmCols;
    const Vec2 p = FarmCellPos(col, row, w.layoutId);
    const auto& t = w.farm[i];
    if (artOk) {
      drawPlot(t, p);
    } else {
      Color dirt = C(88, 68, 44);
      if (t.tilled) dirt = t.watered ? C(64, 48, 32) : C(118, 86, 50);
      Fill(int(p.x) - 4, int(p.y) - 4, 8, 8, dirt);
    }
  }

  if (w.strangePlantGrown && artOk) {
    const auto sp = StrangePlantSpot(w.layoutId);
    DrawProp(props, 12, sp.pos.x - 4, sp.pos.y - 12, 8, 8, tint);
  }

  for (const auto& p : w.plots) {
    if (p.pos.y < wl - 2) continue;
    if (!artOk) continue;
    int id = 3;
    if (p.kind == PlotKind::ClamBed) id = p.occupied ? 4 : 3;
    else if (p.kind == PlotKind::OysterRack) id = 5;
    else if (p.kind == PlotKind::SeaweedRope) id = 6;
    else id = 13;
    DrawProp(props, id, p.pos.x - 4, p.pos.y - 8, 8, 8, tint);
  }
  for (const auto& r : w.rocks) {
    if (r.pos.y < wl - 2) continue;
    if (artOk) DrawProp(props, r.flipped ? 1 : 0, r.pos.x - 4, r.pos.y - 8, 8, 8, tint);
  }
  for (const auto& b : w.bubbles) {
    if (b.dug || b.pos.y < wl) continue;
    if (artOk) DrawProp(props, 2, b.pos.x - 2, b.pos.y - 4, 4, 4, WHITE);
  }
  for (const auto& d : w.drift) {
    if (d.taken || d.pos.y < wl) continue;
    if (!artOk) continue;
    int id = 7;
    if (d.item == ItemId::Bottle) id = 8;
    if (d.item == ItemId::InjuredBird) id = 10;
    DrawProp(props, id, d.pos.x - 4, d.pos.y - 4, 8, 8, tint);
  }

  drawActors();
  std::stable_sort(foreground.begin(), foreground.end(),
                   [](const auto& a, const auto& b) { return a.first < b.first; });
  for (const auto& sprite : foreground) sprite.second();

  if (w.moving && !w.sitting && !w.inBoat) {
    const float localWl = WaterlineAtX(w.WaterlineY(), w.player.x, w.seed);
    if (std::fabs(w.player.y - localWl) < 12.f) {
      for (int i = 0; i < 6; ++i) {
        const float px = w.player.x - 5.f + std::fmod(time * 46.f + float(i) * 11.f, 12.f);
        const float py = w.player.y + 1.f - std::fmod(time * 32.f + float(i) * 7.f, 7.f);
        DrawRectangle(int(px), int(py), 1, 1, pal.foam);
      }
    }
  }

  if (route && !interior) {
    for (size_t i = 0; i < route->size(); ++i) {
      const Vec2 p = (*route)[i];
      Fill(int(p.x) - 1, int(p.y) - 1, 2, 2, C(232, 208, 120, 200));
    }
    if (!route->empty()) {
      const Vec2 p = route->back();
      Fill(int(p.x) - 2, int(p.y) - 2, 4, 4, C(200, 80, 60, 220));
    }
  }

  if (w.forecast.swallowsLow && artOk) {
    for (int i = 0; i < 5; ++i) {
      const float x = std::fmod(time * 28 + i * 70, kWorldW);
      const float y = kBeachTop - 18 + float((i + int(time)) % 3);
      DrawProp(props, 10, x, y, 8, 6, WHITE);
    }
  }

  EndMode2D();
  BeginMode2D(UiCam());

  if (pal.rain) {
    const int n = w.forecast.weather == Weather::Typhoon ? 90 : 48;
    for (int i = 0; i < n; ++i) {
      const int x = int(std::fmod(i * 47 + time * 90, kPixelW));
      const int y = int(std::fmod(i * 31 + time * 140, kPixelH));
      Fill(x, y, 1, 3, C(200, 210, 210, 180));
    }
  }

  EndMode2D();
  EndTextureMode();

  if (audioReady) {
    if (musicOk) {
      UpdateMusicStream(village);
      SetMusicVolume(village, 0.22f + w.tide.height * 0.12f);
    } else {
      if (!IsSoundPlaying(tideHum)) PlaySound(tideHum);
      SetSoundVolume(tideHum, 0.18f + w.tide.height * 0.22f);
      static float gullAcc = 0;
      gullAcc += dt;
      if (w.tide.flatsWalkable && gullAcc > 8.f) {
        gullAcc = 0;
        PlaySound(gull);
      }
    }
  }
}

void Render::PlayPickup() {
  if (audioReady && sfxPickup.frameCount) PlaySound(sfxPickup);
}
void Render::PlayDoor() {
  if (audioReady && sfxDoor.frameCount) PlaySound(sfxDoor);
}
void Render::PlayTill() {
  if (audioReady && sfxTill.frameCount) PlaySound(sfxTill);
}
void Render::PlayFest() {
  if (audioReady && sfxFest.frameCount) PlaySound(sfxFest);
}

}  // namespace tide
