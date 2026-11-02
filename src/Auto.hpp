#pragma once

#include "World.hpp"

namespace tide {

struct AutoMem {
  int day = -1;
  int fishN = 0;
  int mineN = 0;
  int rockN = 0;
  int forageN = 0;
  int talkN = 0;
  int farmN = 0;
  int smithN = 0;
  int floorActs = 0;
  int carpN = 0;
  int woodN = 0;
  int legendN = 0;
  int carpDay = -100;  // last 木匠铺 visit; not reset daily
  int islandN = 0;
  int islandDay = -100;  // last 外岛 trip; not reset daily
  int movieDay = -1;     // day of the (single) cinema try
  int giftDay = -1;
  int sandI = 0;
  int npcCursor = 0;
  int rockCursor = 0;
  int lastRockI = -1;
  bool sleepLow = false;
  bool sleepFest = false;
  bool soldZhen = false;
  bool openedShop = false;
  const char* why = "";
};

enum class AutoOp : uint8_t { Idle, GoAct, GoWalk };

struct AutoGoal {
  AutoOp op = AutoOp::Idle;
  Vec2 pos{};
  bool act = false;
  const char* why = "";
};

struct AutoRunStats {
  int steps = 0;
  int acts = 0;
  int sleeps = 0;
  int talks = 0;
  int farms = 0;
  int fishes = 0;
  int mines = 0;
  int sells = 0;
  int days = 0;
  int forage0 = 0;
  int money0 = 0;
  const char* lastWhy = "";
};

int AutoQuestNeed(const World& w, ItemId id);
int AutoFreeCount(const World& w, ItemId id);
int AutoCountSlots(const World& w);
int AutoCountSellable(const World& w);
bool AutoSelectHotbar(World& w, ItemId id);
int AutoSellSurplus(World& w, bool zhen, std::string* msg);

void AutoResetDay(World& w, AutoMem& mem);
bool AutoInstant(World& w, AutoMem& mem, std::string* log);
AutoGoal AutoRockGoal(World& w, AutoMem& mem);
AutoGoal AutoDecide(World& w, AutoMem& mem);

std::string AutoAct(World& w, AutoMem& mem, const Interactable& it, const char* why,
                    AutoRunStats* stats = nullptr, std::string* log = nullptr);
// Used by both the windowed O-key controller and the headless runner.
void AutoAfterAct(World& w, AutoMem& mem, const Interactable& it, const std::string& result,
                  const char* why, AutoRunStats* stats = nullptr, std::string* log = nullptr);
void AutoSleepDawn(World& w);
void AutoSleepLow(World& w);
Vec2 AutoSnapWalkable(const World& w, Vec2 goal);

// Headless loop: teleport to the brain's goal, Act, sleep, tick time.
int AutoRun(World& w, AutoMem& mem, int maxSteps, int wantDays, AutoRunStats* stats,
            std::string* log);

}  // namespace tide
