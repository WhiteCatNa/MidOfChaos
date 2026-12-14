#include "Auto.hpp"
#include "test_paths.hpp"
#include <cmath>
#include <cstdio>
#include <cstring>
#include <fstream>
using namespace tide;
static int failures=0, checks=0;
#define CHECK(c) do { ++checks; if (!(c)) { ++failures; std::printf("FAIL %d: %s\n", __LINE__, #c); } } while (0)
static void Reload(World& w) {
  const auto path=tide_test::SavePath("rock_care"); CHECK(w.Save(path)); World other;
  CHECK(other.Load(path)); std::remove(path.c_str()); w=other;
}
// The first accessible part of the ebb precedes the Low phase. A player can
// reach, turn and save a stone then. The phase change must not reroll it.
static void CheckEarlyEbb() {
  World early;
  early.Init(20261106);
  for (int i = 0; i < 2000 && !early.tide.flatsWalkable; ++i)
    early.Tick(0.05f, true, 1.f);
  CHECK(early.tide.flatsWalkable && early.tide.phase == TidePhase::Falling);
  CHECK(early.lastLowSpawnDay == early.AbsDay());
  CHECK(early.rocks.size() >= 2);
  if (early.rocks.size() < 2) return;
  Interactable action;
  action.kind = InteractKind::Rock;
  action.index = 0;
  early.Act(action, nullptr);
  CHECK(early.rocks[0].flipped);
  CHECK(early.Act(action, nullptr) == "石头回家了。");
  action.index = 1;
  early.Act(action, nullptr);
  CHECK(early.rocks[1].flipped);
  const float ecology = early.ecology;
  const int gathered = early.forageCount;
  const auto stones = early.rocks;
  Reload(early);
  for (int i = 0; i < 1200 && early.tide.phase != TidePhase::Low; ++i)
    early.Tick(0.05f, true, 1.f);
  CHECK(early.tide.phase == TidePhase::Low);
  CHECK(early.rocks[0].looted && early.rocks[0].replaced && !early.rocks[0].flipped);
  CHECK(early.rocks[1].looted && !early.rocks[1].replaced && early.rocks[1].flipped);
  CHECK(early.rocks[0].hide == stones[0].hide && early.rocks[1].hide == stones[1].hide);
  action.index = 0;
  CHECK(early.Act(action, nullptr) == "底下已经找过了。");
  CHECK(early.ecology == ecology && early.forageCount == gathered);
  action.index = 1;
  CHECK(early.Act(action, nullptr) == "石头回家了。");
  CHECK(std::fabs(early.ecology - ecology - .01f) < .0001f && early.forageCount == gathered);
  // A later bed/rest jump on the same day must observe the same daily stock.
  early.AdvanceTo(700.f, 0);
  CHECK(early.rocks[0].looted && early.rocks[1].looted);
  const auto day = early.AbsDay();
  for (int i = 0; i < 96 * 3 && early.lastLowSpawnDay == day; ++i)
    early.Tick(3.75f, true, 1.f);
  CHECK(early.lastLowSpawnDay > day);
  CHECK(!early.rocks[0].looted && !early.rocks[1].looted);
}
static void CheckLowWaterRest() {
  // Try both natural morning and low-tide sleep over an entire year.
  // Keep sleep preview, tide phase and the once-per-day catch independent.
  World w; w.Init(1107);
  w.EnterScene(Scene::Home);
  w.player = InteriorBed().pos;
  int returning = 0, accessible = 0;
  for (int i = 0; i < kDaysPerYear; ++i) {
    const auto preview = w.PreviewSleep(1);
    CHECK(preview.valid && w.TrySleep(1));
    CHECK(preview.wake.minute == w.clock.minute && preview.wake.day == w.clock.day);
    if (w.tide.flatsWalkable) {
      ++accessible;
      if (w.tide.phase == TidePhase::Rising) ++returning;
      CHECK(w.lastLowSpawnDay == w.AbsDay());
      CHECK(!w.rocks.empty() && !w.rocks[0].looted);
      if (w.rocks.empty()) return;
      // Mark a previously searched stone to guard against same-day rerolls.
      w.rocks[0].looted = true;
      const auto item = w.rocks[0].hide;
      w.AdvanceTo(w.clock.minute + 0.1f, 0);
      CHECK(w.rocks[0].looted && w.rocks[0].hide == item);
    }
    CHECK(w.TrySleep(0));
  }
  CHECK(returning > 0 && accessible > 80);
  std::printf("BED_EBB accessible=%d already_rising=%d\n", accessible, returning);
}

static void CheckTurningTide() {
  World w; w.Init(1107);
  w.EnterScene(Scene::Home);
  w.player = InteriorBed().pos;
  CHECK(w.TrySleep(1));
  CHECK(w.tide.phase == TidePhase::Low && w.tide.flatsWalkable);
  const auto eco = w.ecology;
  w.rocks[0].flipped = w.rocks[0].looted = true;
  w.rocks[0].replaced = false;
  for (int i = 0; i < 2000 && w.tide.phase != TidePhase::Rising; ++i) w.Tick(.05f, true, 1.f);
  CHECK(w.tide.phase == TidePhase::Rising && w.tide.flatsWalkable);
  CHECK(w.rocks[0].flipped && !w.rocks[0].replaced && w.ecology == eco);
  for (int i = 0; i < 3000 && w.tide.flatsWalkable; ++i) w.Tick(.05f, true, 1.f);
  CHECK(!w.tide.flatsWalkable && !w.rocks[0].flipped && w.rocks[0].replaced);
  CHECK(std::fabs(w.ecology - (eco - .08f)) < .0001f);
  w.AdvanceTo(330, 1);
  CHECK(std::fabs(w.ecology - (eco - .08f)) < .0001f);
}

int main() {
  CheckEarlyEbb();
  CheckLowWaterRest();
  CheckTurningTide();
  Interactable it; it.kind=InteractKind::Rock; it.index=0;
  World w; w.Init(1107); w.ecology=.5f; w.tide.flatsWalkable=true;
  w.rocks[0].pos={180,170}; w.rocks[0].hide=ItemId::None; w.stamina=8;
  CHECK(w.Act(it,nullptr).find("放回")!=std::string::npos); CHECK(w.stamina==0 && w.rocks[0].flipped);
  Reload(w); w.tide.flatsWalkable=true; w.tide.height=.1f;
  AutoMem mem; mem.rockN=4;
  const auto goal=AutoRockGoal(w,mem);
  CHECK(goal.op==AutoOp::GoAct && goal.why && std::strcmp(goal.why,"放石")==0);
  CHECK(w.Act(it,nullptr)=="石头回家了。");
  CHECK(w.stamina==0 && !w.rocks[0].flipped && w.rocks[0].replaced);
  CHECK(std::fabs(w.ecology-.51f)<.0001f);
  Reload(w); w.tide.flatsWalkable=true; const auto eco=w.ecology;
  for (int i=0;i<10;++i) w.Act(it,nullptr);
  CHECK(w.stamina==0 && w.ecology==eco && !w.rocks[0].flipped);
  CHECK(AutoRockGoal(w,mem).op==AutoOp::Idle);
  w.rocks[1].flipped=true; w.rocks[1].replaced=false; w.rocks[1].looted=false;
  it.index=1; CHECK(w.Act(it,nullptr)=="石头回家了。"); CHECK(w.rocks[1].looted);
  w.stamina=80; const auto restored=w.ecology; w.Act(it,nullptr); w.Act(it,nullptr);
  CHECK(w.ecology==restored);
  // Flooded habitat is still inaccessible; no automatic or manual magic return.
  w.rocks[2].flipped=true; w.rocks[2].replaced=false; w.tide.flatsWalkable=false;
  it.index=2; w.Act(it,nullptr); CHECK(w.rocks[2].flipped); CHECK(AutoRockGoal(w,mem).op==AutoOp::Idle);
  // Tide-driven fallback restores abandoned rocks once and keeps its penalty.
  const auto before=w.ecology; w.AdvanceTo(360,1);
  CHECK(!w.rocks[2].flipped && w.rocks[2].replaced); CHECK(std::fabs(w.ecology-(before-.08f))<.0001f);
  const auto penalized=w.ecology; w.AdvanceTo(360,1); CHECK(w.ecology==penalized);
  // A later actual daily low-tide refresh reopens a previously inspected rock.
  for(int day=0;day<3 && w.rocks[0].looted;++day){
    w.AdvanceTo(360,1);
    for(int m=360;m<kMinutesPerDay && w.rocks[0].looted;m+=15)w.AdvanceTo(float(m),0);
  }
  CHECK(!w.rocks[0].looted); w.tide.flatsWalkable=true; w.stamina=80; it.index=0;
  const auto fresh=w.ecology; w.Act(it,nullptr); w.Act(it,nullptr);
  CHECK(std::fabs(w.ecology-(fresh+.01f))<.0001f);
  // Legacy v8 saves can contain an open rock without the later looted bit.
  const auto legacyPath=tide_test::SavePath("rock_legacy8");
  { std::ofstream f(legacyPath); f << "CHAOjian 8\nseed 1107\nyear 1 day 1 minute 720\nrock 1 0 0 0 180 170\n"; }
  World legacy; CHECK(legacy.Load(legacyPath)); std::remove(legacyPath.c_str());
  legacy.tide.flatsWalkable=true; legacy.stamina=0; it.index=0;
  CHECK(legacy.Act(it,nullptr)=="石头回家了。"); CHECK(legacy.rocks[0].looted);
  const auto legacyEco=legacy.ecology; legacy.stamina=80;
  legacy.Act(it,nullptr); legacy.Act(it,nullptr); CHECK(legacy.ecology==legacyEco);
  std::printf("rock_care: checks=%d failures=%d\n",checks,failures); return failures?1:0;
}
