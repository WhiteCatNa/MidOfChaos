#pragma once

#include "Render.hpp"
#include "Auto.hpp"

namespace tide {

class Game {
 public:
  bool Init();
  void Shutdown();
  void Run();
  int DumpShots();
  int BenchmarkRender();

 private:
  friend struct GameInputTestAccess;
  enum class Screen { Title, Intro, Play, Pause };
  enum class Panel { None, Dialog, Journal, Bag, Cook, Craft, Sleep, Quest, Profession, Elevator };

  World world_;
  Render rend_;
  Screen screen_ = Screen::Title;
  Panel panel_ = Panel::None;
  std::vector<Line> dialog_;
  int dialogI_ = 0;
  NpcId dialogNpc_ = NpcId::Chen;
  int dialogNpcIndex_ = -1;
  std::string notice_;
  float noticeAge_ = 0;
  double discardArmAt_ = -10.0;  // Z must be pressed twice within 2 s
  int discardSlot_ = -1;
  InvSlot discardItem_{};
  int journalPage_ = 0;
  int collectionScroll_ = 0;
  int bagSel_ = 0;
  int cookSel_ = 0;
  int craftSel_ = 0;
  int questSel_ = 0;
  int elevatorSel_ = 0;
  bool running_ = true;
  float hintAge_ = 0;
  float titleLock_ = 0.8f;

  // HUD Query / prompt cache: avoids Query + heap string every draw.
  int hudClockYear_{-1};
  int hudClockDay_{-1};
  int hudClockMin_{-1};
  std::string hudClock_;
  Interactable hudIt_{};
  Vec2 hudItPos_{1e9f, 1e9f};
  Scene hudItScene_ = Scene::Overworld;
  Panel hudItPanel_ = Panel::None;
  int hudItFrame_{-10000};
  int hudFrameCounter_{0};
  bool hudFlatsWalkable_{false};
  int hudTideDay_{-1};
  uint64_t hudFlags_{0};
  int hudDriftN_{-1};
  int hudBubbleN_{-1};
  bool hudHasBoat_{false};
  bool hudInBoat_{false};
  bool tideForecastOpen_ = false;
  int hudFcYear_{-1};
  int hudFcDay_{-1};
  std::string hudFcLine_[3];
  Interactable hudPromptIt_{};
  std::string hudPrompt_;
  float hudPromptW_{0};
  float hudMeasured_{0};
  bool hudHasPrompt_{false};

  std::vector<Vec2> route_;
  int routeI_ = 0;
  bool routeAct_ = false;
  Vec2 routeGoal_{};
  bool autoOn_ = false;
  float autoThink_ = 0;
  float autoPanelT_ = 0;
  float stuckT_ = 0;
  Vec2 stuckAt_{};
  AutoMem autoMem_{};
  const char* autoWhy_ = "";

  void Update(float dt);
  void Draw();
  void HandlePlay(float dt);
  void DrawHud();
  void DrawNotice();
  void DrawPanels();
  void DrawTitle();
  void DrawIntro();
  void DrawPause();
  void OpenDialog(NpcId id);
  void Note(const std::string& s);
  std::string SavePath() const;
  Interactable RefreshHudQuery();
  void DoInteract();
  void SleepToDawn();
  void SleepToLow();
  bool GoTo(Vec2 goal, bool act, const char* why = "");
  void FollowRoute(float dt);
  void AutoThink();
  void AutoPanels(float dt);
  Vec2 PixelToWorld(Vector2 px) const;
};

}  // namespace tide
