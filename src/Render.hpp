#pragma once

#include "World.hpp"

#include <raylib.h>

namespace tide {

struct Render {
  Font font{};
  Font fontSmall{};
  Font fontTiny{};  // baked at 10px so small HUD text is not rescaled
  RenderTexture2D scene{};
  Texture2D tiles{};
  Texture2D buildings{};
  Texture2D actors{};
  Texture2D props{};
  Sound tideHum{};
  Sound gull{};
  Sound sfxPickup{};
  Sound sfxDoor{};
  Sound sfxTill{};
  Sound sfxFest{};
  Music village{};
  bool audioReady = false;
  bool musicOk = false;
  bool artOk = false;
  float time = 0;
  Camera2D cam{};

  bool Init();
  void Shutdown();
  void DrawWorld(const World& w, float dt, const std::vector<Vec2>* route = nullptr);
  void OverlayBegin();
  void OverlayPresent();
  void Present();
  void Text(float x, float y, const char* s, float size, Color c) const;
  void TextEllipsized(float x, float y, float width, const char* s, float size, Color c) const;
  void TextWrap(float x, float y, float w, const char* s, float size, Color c) const;
  float Measure(const char* s, float size) const;
  void PaperCard(float x, float y, float w, float h, float alpha = 0.92f) const;
  void DrawIcon(int propId, float x, float y, float w, float h) const;
  void PlayPickup();
  void PlayDoor();
  void PlayTill();
  void PlayFest();
};

void CollectGameCodepoints(std::vector<int>& cps);

}  // namespace tide
