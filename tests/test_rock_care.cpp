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
int main() {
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
