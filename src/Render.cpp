#include "Render.hpp"

#include <algorithm>
#include <cmath>
#include <cstring>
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
  if (we == Weather::Rain || we == Weather::Storm || we == Weather::Typhoon) s = rain;
  else if (m < 5 * 60 || m >= 20 * 60) s = night;
  else if (m < 8 * 60) s = dawn;
  else if (m < 16 * 60) s = noon;
  else if (m < 19 * 60) s = dusk;
  else s = night;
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
  Blit(tex, {col * 32.f, row * 32.f, 32, 32}, feetX - 8, feetY - 16, 16, 16, tint, flip);
}

void DrawProp(const Texture2D& tex, int id, float x, float y, float w, float h, Color tint) {
  const int col = id % 8, row = id / 8;
  Blit(tex, {col * 16.f, row * 16.f, 16, 16}, x, y, w, h, tint);
}

void DrawWorldObject(const Texture2D& tex, int id, float feetX, float feetY, float w, float h,
                     Color tint) {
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

struct TerrainCache {
  uint64_t seed = 0;
  bool valid = false;
  int ids[kCacheRows][kCacheCols];
  int dikeDy[kCacheCols];
  float shoreJog[kCacheCols];
};

static TerrainCache s_terrainCache;

inline void BuildTerrainCache(TerrainCache& c, uint64_t seed) {
  if (c.valid && c.seed == seed) return;
  c.seed = seed;
  c.valid = true;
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
    for (int cp : tmp) set.insert(cp);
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

  if (!IsAudioDeviceReady()) InitAudioDevice();
  audioReady = IsAudioDeviceReady();
  musicOk = false;
  if (audioReady) {
    Sound synthHum = MakeHum();
    Sound synthGull = MakeGull();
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
      tideHum = synthHum;
      gull = synthGull;
      PlaySound(tideHum);
    } else {
      UnloadSound(synthHum);
      UnloadSound(synthGull);
    }
  }

  cam.offset = {float(kPixelW * kRenderScale) * 0.5f, float(kPixelH * kRenderScale) * 0.5f};
  cam.target = {160, 236};
  cam.rotation = 0;
  cam.zoom = 2.f * kRenderScale;
  return true;
}

void Render::Shutdown() {
  if (audioReady) {
    if (musicOk) {
      StopMusicStream(village);
      UnloadMusicStream(village);
    }
    if (tideHum.frameCount) UnloadSound(tideHum);
    if (gull.frameCount) UnloadSound(gull);
    if (sfxPickup.frameCount) UnloadSound(sfxPickup);
    if (sfxDoor.frameCount) UnloadSound(sfxDoor);
    if (sfxTill.frameCount) UnloadSound(sfxTill);
    if (sfxFest.frameCount) UnloadSound(sfxFest);
  }
  if (tiles.id) UnloadTexture(tiles);
  if (buildings.id) UnloadTexture(buildings);
  if (actors.id) UnloadTexture(actors);
  if (props.id) UnloadTexture(props);
  if (s_worldObjects.id) UnloadTexture(s_worldObjects);
  s_worldObjects = {};
  s_worldObjectsOk = false;
  UnloadRenderTexture(scene);
  if (font.texture.id != GetFontDefault().texture.id) UnloadFont(font);
  if (fontSmall.texture.id != GetFontDefault().texture.id &&
      fontSmall.texture.id != font.texture.id)
    UnloadFont(fontSmall);
  if (fontTiny.texture.id != GetFontDefault().texture.id &&
      fontTiny.texture.id != font.texture.id)
    UnloadFont(fontTiny);
}

void Render::Text(float x, float y, const char* s, float size, Color c) const {
  const Font& f = size <= 10.f ? fontTiny : size <= 12.f ? fontSmall : font;
  DrawTextEx(f, s, {std::floor(x), std::floor(y)}, size, 0.f, c);
}

float Render::Measure(const char* s, float size) const {
  const Font& f = size <= 10.f ? fontTiny : size <= 12.f ? fontSmall : font;
  return MeasureTextEx(f, s, size, 0.f).x;
}

void Render::TextWrap(float x, float y, float w, const char* s, float size, Color c) const {
  if (!s) return;
  std::string line;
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
    std::string ch(p, n);
    std::string trial = line + ch;
    if (Measure(trial.c_str(), size) > w && !line.empty()) {
      Text(x, yy, line.c_str(), size, c);
      line = ch;
      yy += size + 2;
    } else {
      line = trial;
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
  Fill(ix, iy, iw, ih, Fade(C(40, 28, 22), alpha));
  Fill(ix + 1, iy + 1, iw - 2, ih - 2, Fade(C(92, 64, 44), alpha));
  Fill(ix + 2, iy + 2, iw - 4, ih - 4, Fade(C(232, 214, 168), alpha));
  Fill(ix + 3, iy + 3, iw - 6, 1, Fade(C(248, 236, 200), alpha));
  Fill(ix + iw - 4, iy + 4, 1, ih - 7, Fade(C(168, 132, 88), alpha));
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

  // Soil plus growth sprite; shared by the home farm, greenhouse and island.
  auto drawPlot = [&](const FarmTile& t, Vec2 p) {
    if (!artOk) return;
    DrawTile(tiles, t.tilled ? (t.watered ? TFarmWet : TFarmDry) : TMud, p.x - 4, p.y - 4, WHITE);
    if (t.crop == CropId::None) return;
    const int need = std::max(1, w.GrowNeed(t.crop));
    const int visualStage = t.giant ? 3 : std::min(3, (t.stage * 4) / need);
    const int cid = visualStage >= 3 ? TCrop3 :
                    (visualStage >= 2 ? TCrop2 : (visualStage >= 1 ? TCrop1 : TCrop0));
    DrawTile(tiles, cid, p.x - 4, p.y - 6, WHITE);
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
      } else if (!NpcInTown(n.id, GetSeason(w.clock.day))) {
        continue;
      }
      const int i = int(n.id);
      DrawActor(actors, i % 8, 4 + i / 8, std::floor(npcPos.x), std::floor(npcPos.y), tint);
    }
    const int d = Dir4(w.facing);
    int dirRow = 0;  // south
    if (d == 2) dirRow = 1;       // west
    else if (d == 0) dirRow = 2;  // east
    else if (d == 3) dirRow = 3;  // north
    if (w.hasBoat && !w.inBoat && !interior)
      DrawProp(props, 9, BoatDock().pos.x - 10, BoatDock().pos.y - 4, 16, 8, tint);
    if (w.inBoat && !interior)
      DrawProp(props, 9, std::floor(w.player.x) - 10, std::floor(w.player.y) - 4, 16, 8, tint);
    DrawActor(actors, walkFrame, dirRow, std::floor(w.player.x), std::floor(w.player.y), tint, false);
    if (w.coopOn) {
      const int d2 = Dir4(w.coopFacing);
      int row2 = 0;
      if (d2 == 2) row2 = 1;
      else if (d2 == 0) row2 = 2;
      else if (d2 == 3) row2 = 3;
      const int wf2 = w.coopMoving ? (int(time * 10.f) % 8) : 0;
      DrawActor(actors, wf2, row2, std::floor(w.coopPos.x), std::floor(w.coopPos.y),
                Color{220, 196, 160, 255}, false);
    }
  };

  if (interior && artOk) {
    for (int ty = 0; ty < int(kRoomH); ty += kTile) {
      for (int tx = 0; tx < int(kRoomW); tx += kTile) {
        int id = TFloor;
        if (ty < 16 || ty >= int(kRoomH) - 16 || tx < 8 || tx >= int(kRoomW) - 8) id = TWall;
        DrawTile(tiles, id, float(tx), float(ty), WHITE);
      }
    }
    DrawTile(tiles, TRug, 72, 40, WHITE);
    if (w.scene == Scene::Home) {
      DrawProp(props, 21, InteriorBed().pos.x - 10, InteriorBed().pos.y - 14, 22, 16, WHITE);
      DrawProp(props, 22, InteriorStove().pos.x - 8, InteriorStove().pos.y - 14, 18, 16, WHITE);
      DrawProp(props, 23, InteriorJournal().pos.x - 8, InteriorJournal().pos.y - 8, 16, 16, WHITE);
      DrawProp(props, 31, 24, 64, 12, 12, WHITE);
      DrawProp(props, 33, 120, 64, 12, 12, WHITE);
      DrawProp(props, 32, 40, 64, 10, 10, WHITE);
      DrawProp(props, 13, InteriorChest().pos.x - 8, InteriorChest().pos.y - 8, 16, 16, WHITE);
      if (s_worldObjectsOk) {
        DrawWorldObject(s_worldObjects, WOWorkbench, InteriorCraft().pos.x, InteriorCraft().pos.y + 6,
                        18, 14, WHITE);
        DrawWorldObject(s_worldObjects, WOPet, InteriorPet().pos.x, InteriorPet().pos.y + 4, 12, 12,
                        WHITE);
      }
      if (HasFlag(w.flags, Flag::HasChild)) {
        const int kid = int(NpcId::Kid);
        DrawActor(actors, kid % 8, 4 + kid / 8, InteriorChild().pos.x, InteriorChild().pos.y, tint);
      }
      if (w.houseLevel >= 3 || HasFlag(w.flags, Flag::House3))
        DrawProp(props, 20, InteriorCellarDoor().pos.x - 8, InteriorCellarDoor().pos.y - 10, 16, 16,
                 WHITE);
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
        if (m.dead || !s_worldObjectsOk) continue;
        const float dx = m.pos.x - w.player.x, dy = m.pos.y - w.player.y;
        if (dx * dx + dy * dy > lightR2) continue;
        DrawWorldObject(s_worldObjects, WOMobFirst + int(m.kind), m.pos.x, m.pos.y + 4, 12, 12,
                        WHITE);
      }
      if (w.scene == Scene::Mine && s_worldObjectsOk)
        DrawWorldObject(s_worldObjects, WOLadder, InteriorLadder().pos.x, InteriorLadder().pos.y + 8,
                        16, 16, WHITE);
    } else if (w.scene == Scene::Coop || w.scene == Scene::Barn) {
      const auto& list = (w.scene == Scene::Coop) ? w.coopAnimals : w.barnAnimals;
      for (const auto& a : list)
        if (s_worldObjectsOk)
          DrawWorldObject(s_worldObjects, WOAnimalFirst + int(a.kind), a.pos.x, a.pos.y + 4, 12, 12,
                          WHITE);
    } else if (w.scene == Scene::Hall) {
      DrawProp(props, 25, InteriorBundle().pos.x - 8, InteriorBundle().pos.y - 10, 16, 16, WHITE);
    } else if (w.scene == Scene::Museum) {
      DrawProp(props, 34, InteriorMuseum().pos.x - 8, InteriorMuseum().pos.y - 10, 16, 16, WHITE);
      DrawProp(props, 34, InteriorMuseumMineral().pos.x - 8, InteriorMuseumMineral().pos.y - 10, 16, 16,
               WHITE);
    } else if (w.scene == Scene::Smith) {
      if (s_worldObjectsOk)
        DrawWorldObject(s_worldObjects, WOAnvil, InteriorAnvil().pos.x, InteriorAnvil().pos.y + 6,
                        16, 16, WHITE);
    } else if (w.scene == Scene::Carpenter) {
      if (s_worldObjectsOk)
        DrawWorldObject(s_worldObjects, WOWorkbench, InteriorDesk().pos.x, InteriorDesk().pos.y + 6,
                        18, 14, WHITE);
    } else if (w.scene == Scene::Saloon) {
      DrawProp(props, 35, InteriorBar().pos.x - 12, InteriorBar().pos.y - 10, 24, 14, WHITE);
    } else if (w.scene == Scene::Greenhouse) {
      for (int i = 0; i < (int)w.ghFarm.size(); ++i)
        drawPlot(w.ghFarm[i], GhCellPos(i % kGhCols, i / kGhCols));
    } else if (w.scene == Scene::Hutch) {
      if (s_worldObjectsOk) {
        DrawWorldObject(s_worldObjects, WOHutchPen, InteriorHutchPen().pos.x,
                        InteriorHutchPen().pos.y + 8, 24, 18, WHITE);
        if (w.hutchCritter != ItemId::None)
          DrawWorldObject(s_worldObjects, WOHutchCritter, InteriorHutchPen().pos.x,
                          InteriorHutchPen().pos.y + 6, 10, 10, WHITE);
      }
    } else if (w.scene == Scene::Cellar) {
      for (int i = 0; i < (int)w.casks.size(); ++i) {
        const Vec2 p = InteriorCask(i).pos;
        if (s_worldObjectsOk) DrawWorldObject(s_worldObjects, WOCask, p.x, p.y + 6, 14, 16, WHITE);
      }
    } else {
      DrawProp(props, 35, InteriorCounter().pos.x - 12, InteriorCounter().pos.y - 10, 24, 14, WHITE);
      DrawProp(props, 34, 24, 32, 16, 16, WHITE);
      DrawProp(props, 13, 120, 32, 12, 12, WHITE);
      DrawProp(props, 31, 28, 64, 12, 12, WHITE);
      DrawProp(props, 14, 48, 64, 10, 10, WHITE);
    }
    if (w.scene == Scene::Island)
      for (int i = 0; i < (int)w.islandFarm.size(); ++i) drawPlot(w.islandFarm[i], IslandFarmCellPos(i));
    DrawProp(props, 20, InteriorDoor().pos.x - 8, InteriorDoor().pos.y - 8, 16, 16, WHITE);
    if (dungeon) DrawDungeonShade(w.player.x, w.player.y, mineLight);
    drawActors();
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
    const float sunX = 40.f + (w.clock.minute / 1440.f) * 520.f;
    DrawProp(props, pal.night ? 17 : 16, sunX, 8, 12, 12, WHITE);
    DrawProp(props, 18, std::fmod(80.f + time * 4.f, kWorldW), 14, 14, 8, WHITE);
    DrawProp(props, 19, std::fmod(280.f + time * 2.5f, kWorldW), 22, 16, 8, WHITE);
  }

  auto nearHouse = [&](int tx, int ty) {
    const float hx[] = {160, 72, 248, 336, 424, 536, 24, 568, 100, 100, 472, 348, 232, 312, 436, 8,
                        132};
    const float hy[] = {232, 240, 232, 240, 240, 236, 120, 292, 256, 288, 216, 244, 228, 216, 244, 268,
                        288};
    for (int i = 0; i < 17; ++i) {
      if (std::fabs(float(tx) - hx[i]) < 22.f && std::fabs(float(ty) - hy[i]) < 18.f) return true;
    }
    return false;
  };

  if (artOk) {
    BuildTerrainCache(s_terrainCache, seed);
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
    for (int row = row0; row <= row1; ++row) {
      const int ty = row * kTile;
      for (int col = col0; col <= col1; ++col) {
        const int tx = col * kTile;
        int base = s_terrainCache.ids[row][col];
        int id = base;
        if (base == TWaterD0) id = TWaterD0 + wave;
        DrawTile(tiles, id, float(tx), float(ty), tint);
      }
    }
    for (int col = col0; col <= col1; ++col) {
      const int tx = col * kTile;
      const int dy = s_terrainCache.dikeDy[col];
      DrawTile(tiles, TDikeTop, float(tx), kDikeTop + float(dy), tint);
      DrawTile(tiles, TDikeFace, float(tx), kDikeTop + kTile + float(dy), WHITE);
    }
    for (int row = row0; row <= row1; ++row) {
      const int ty = row * kTile;
      for (int col = col0; col <= col1; ++col) {
        const int tx = col * kTile;
        const float localWl = std::min(kDikeTop, float(wl) + s_terrainCache.shoreJog[col]);
        if (ty + kTile < localWl) {
          int id = (ty > int(localWl * 0.66f)) ? TWaterS0 + wave : TWaterD0 + wave;
          DrawTile(tiles, id, float(tx), float(ty), WHITE);
        } else if (ty < localWl) {
          const int ground = s_terrainCache.ids[row][col];
          const bool grassish = ground == TGrass0 || ground == TGrass1 || ground == TGrass2 ||
                                ground == TGrass3 || ground == TGrass4 || ground == TFlower ||
                                ground == TPebble || ground == THill;
          DrawTile(tiles, grassish ? TWaterEdge : TFoam, float(tx), float(ty), WHITE);
        }
      }
    }
    {
      const int x0 = std::max(0, col0 * kTile);
      const int x1 = std::min(int(kWorldW) - 1, (col1 + 1) * kTile);
      for (int x = x0; x <= x1; ++x) {
        const float localWl = WaterlineAtX(float(wl), float(x), seed);
        const float wobble = std::sin(float(x) * 0.21f + time * 1.35f) * 1.7f +
                             std::sin(float(x) * 0.07f - time * 0.72f) * 2.1f;
        const int fy = int(localWl + wobble);
        if (fy < int(top) - 2 || fy > int(bottom) + 2) continue;
        DrawRectangle(x, fy, 1, 1, pal.foam);
        if (((x + int(time * 3.f)) & 3) == 0)
          DrawRectangle(x, fy - 1, 1, 1, Color{255, 255, 255, 180});
      }
    }
    {
      const int decorRowMin = int(kVillageTop) / kTile;
      const int decorRowMax = int(kHillsTop) / kTile - 1;
      int dr0 = std::max(decorRowMin, row0);
      int dr1 = std::min(decorRowMax, row1);
      for (int row = dr0; row <= dr1; ++row) {
        const int ty = row * kTile;
        for (int col = col0; col <= col1; ++col) {
          const int tx = col * kTile;
          if (tx < 8 || tx >= int(kWorldW) - 8) continue;
          if (nearHouse(tx, ty)) continue;
          const float c = ValueNoise(float(tx) * 0.13f, float(ty) * 0.13f, seed ^ 0xC1A11);
          // Sparse natural scatter only; man-made props (lanterns, barrels,
          // wells, torches) belong to houses and stalls, not random grass.
          if (c < 0.88f) continue;
          static const int kDecor[] = {29, 30, 38, 12, 29, 30, 0, 28};
          const int k = int(std::floor(c * 97.f)) % 8;
          const int id = kDecor[k];
          const bool tall = id == 28;
          DrawProp(props, id, float(tx) + 1, float(ty) - (tall ? 8.f : 2.f), tall ? 12.f : 9.f,
                   tall ? 16.f : 9.f, tint);
        }
      }
    }
    for (int x = 12; x < 170; x += 18) {
      if (float(x) + 12.f < left - float(kTile) * kMargin ||
          float(x) > right + float(kTile) * kMargin)
        continue;
      DrawTile(tiles, TReed, float(x), float(kBeachTop - 8) + ShoreJog(float(x), seed) * 0.2f, tint);
    }

    DrawBuilding(buildings, 0, 160, 232, tint);
    DrawBuilding(buildings, 1, 72, 240, tint);
    DrawBuilding(buildings, 2, 248, 232, tint);
    DrawBuilding(buildings, 3, 336, 240, tint);
    DrawBuilding(buildings, 4, 424, 240, tint);
    DrawBuilding(buildings, 5, 536, 236, tint);
    DrawBuilding(buildings, 6, 24, 120, tint);
    DrawProp(props, 20, MineEntrance().pos.x - 8, MineEntrance().pos.y - 16, 16, 16, tint);
    if (s_worldObjectsOk) {
      DrawWorldObject(s_worldObjects, WOCoop, CoopRect().pos.x, CoopRect().pos.y + 4, 24, 24, tint);
      DrawWorldObject(s_worldObjects, WOBarn, BarnRect().pos.x, BarnRect().pos.y + 4, 24, 24, tint);
      DrawWorldObject(s_worldObjects, WOSmithy, SmithRect().pos.x, SmithRect().pos.y + 4, 24, 24,
                      tint);
    }
    DrawProp(props, 25, HallRect().pos.x - 8, HallRect().pos.y - 12, 16, 16, tint);
    if (s_worldObjectsOk) {
      if (HasFlag(w.flags, Flag::HasGreenhouse))
        DrawWorldObject(s_worldObjects, WOGreenhouse, GreenhouseRect().pos.x,
                        GreenhouseRect().pos.y + 4, 24, 24, tint);
      if (HasFlag(w.flags, Flag::HasHutch))
        DrawWorldObject(s_worldObjects, WOHutch, HutchRect().pos.x, HutchRect().pos.y + 4, 24, 24,
                        tint);
      DrawWorldObject(s_worldObjects, WOFishPond, FishPondPlace().pos.x, FishPondPlace().pos.y + 6,
                      24, 18, tint);
    }
    DrawProp(props, 9, FishSpotPlace().pos.x - 8, FishSpotPlace().pos.y - 4, 16, 8, tint);
    if (s_worldObjectsOk) {
      for (const auto& t : w.fruitTrees)
        DrawWorldObject(s_worldObjects, WOFruitTree, t.pos.x, t.pos.y + 3, 18, 20, tint);
      if (HasFlag(w.flags, Flag::HasScarecrow) || w.scarecrowOnFarm)
        DrawWorldObject(s_worldObjects, WOScarecrow, ScarecrowPlace().pos.x,
                        ScarecrowPlace().pos.y + 3, 16, 18, tint);
      if (HasFlag(w.flags, Flag::HasHorse))
        DrawWorldObject(s_worldObjects, WOHorse, HorsePlace().pos.x, HorsePlace().pos.y + 4, 18,
                        16, tint);
      if (IsTravelCartDay(w.clock.day))
        DrawWorldObject(s_worldObjects, WOTravelCart, TravelCartPlace().pos.x,
                        TravelCartPlace().pos.y + 4, 22, 18, tint);
      for (const auto& machine : w.machines) {
        DrawWorldObject(s_worldObjects, WOMachineFirst + int(machine.kind), machine.pos.x,
                        machine.pos.y + 4, 14, 16, tint);
        if (machine.output != ItemId::None) {
          DrawRectangle(int(machine.pos.x) - 2, int(machine.pos.y) - 14, 4, 2,
                        C(240, 208, 84, 230));
          DrawRectangle(int(machine.pos.x) - 1, int(machine.pos.y) - 16, 2, 2,
                        C(248, 236, 200, 230));
        }
      }
    }
    DrawProp(props, 25, QuestBoardPlace().pos.x - 6, QuestBoardPlace().pos.y - 12, 12, 12, tint);
    DrawProp(props, 13, ShippingBinPlace().pos.x - 6, ShippingBinPlace().pos.y - 8, 12, 12, tint);
    if (IsFestivalDay(w.clock.day)) {
      for (int i = 0; i < 9; ++i)
        DrawProp(props, 11, 140.f + i * 18.f, 176.f + float(i % 3) * 4.f, 8, 12, WHITE);
      DrawProp(props, 27, FestivalStallPlace().pos.x - 8, FestivalStallPlace().pos.y - 16, 16, 16, WHITE);
    }
  } else {
    Fill(0, int(kFlatsTop), int(kWorldW), int(kWorldH), C(72, 124, 68));
  }

  for (int i = 0; i < (int)w.farm.size(); ++i) {
    const int col = i % kFarmCols;
    const int row = i / kFarmCols;
    const Vec2 p = FarmCellPos(col, row);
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
    const auto sp = StrangePlantSpot();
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

  // Horizon sky (pixel, does not cover the whole view).
  Fill(0, 0, kPixelW, 14, pal.skyTop);
  Fill(0, 14, kPixelW, 10, pal.skyMid);
  Fill(0, 24, kPixelW, 6, pal.skyBot);
  if (artOk) {
    const int sx = int(24 + (w.clock.minute / 1440.f) * 560);
    DrawProp(props, pal.night ? 17 : 16, float(sx), 4, 16, 16, WHITE);
    DrawProp(props, 18, 80, 10, 18, 10, WHITE);
    DrawProp(props, 19, 420, 8, 20, 10, WHITE);
  }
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
