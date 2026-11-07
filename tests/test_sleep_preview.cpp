#include "World.hpp"
#include "Path.hpp"
#include "test_paths.hpp"
#include <cmath>
#include <cstdio>
#include <fstream>
#include <sstream>
using namespace tide;
static int failures = 0;
static int checks = 0;
#define CHECK(c) do { ++checks; if (!(c)) { ++failures; std::printf("FAIL %d: %s\n", __LINE__, #c); } } while (0)
static World AtBed(uint64_t seed = 1107) {
  World w; w.Init(seed); w.EnterScene(Scene::Home); w.player = InteriorBed().pos;
  w.machines.clear(); return w;
}
static std::string SaveBytes(const World& w) {
  const auto p = tide_test::SavePath("preview_state"); CHECK(w.Save(p));
  std::ifstream f(p); std::ostringstream s; s << f.rdbuf(); f.close(); std::remove(p.c_str()); return s.str();
}
static void SameWake(const World& w, int kind) {
  const auto p = w.PreviewSleep(kind); CHECK(p.valid);
  World actual = w; std::string text; CHECK(actual.TrySleep(kind, &text));
  CHECK(actual.clock.year == p.wake.year && actual.clock.day == p.wake.day);
  CHECK(std::fabs(actual.clock.minute - p.wake.minute) < 0.001f);
  CHECK(actual.AbsDay() - w.AbsDay() == p.daysAhead);
  CHECK(actual.fatigue == 0 && !actual.sitting && !actual.moving);
  CHECK(!text.empty());
}
int main() {
  {
    auto w = AtBed(); const auto initial = SaveBytes(w);
    CHECK(!w.PreviewSleep(-1).valid && !w.PreviewSleep(2).valid);
    CHECK(!w.TrySleep(-1)); CHECK(SaveBytes(w) == initial);
    w.player = InteriorDoor().pos; const auto far = SaveBytes(w);
    CHECK(!w.PreviewSleep(0).valid && !w.TrySleep(0)); CHECK(SaveBytes(w) == far);
    w.scene = Scene::Overworld; w.player = InteriorBed().pos;
    CHECK(!w.PreviewSleep(1).valid && !w.TrySleep(1));
  }
  {
    auto w = AtBed(); w.clock.minute = 120;
    auto p = w.PreviewSleep(0); CHECK(p.wake.day == w.clock.day && p.daysAhead == 0);
    CHECK(p.wake.minute == 330 && !p.tideTimesKnown && p.opportunityId == "rest"); SameWake(w, 0);
    w.clock.minute = 330; CHECK(w.PreviewSleep(0).daysAhead == 1); SameWake(w, 0);
    w.clock = {1, kDaysPerYear, 1380};
    p = w.PreviewSleep(0); CHECK(p.wake.year == 2 && p.wake.day == 1); SameWake(w, 0); SameWake(w, 1);
    SetFlag(w.flags, Flag::ChenToldTide); CHECK(w.PreviewSleep(1).tideTimesKnown);
  }
  {
    auto w = AtBed(); Machine m; m.kind = MachineKind::Jar; w.machines.push_back(m);
    w.inv = {}; w.hotbarSel = 0; CHECK(w.AddItem(ItemId::CropGreens, 1, w.AbsDay()) == 1);
    CHECK(w.TryHarvestMachine(0, nullptr)); auto p = w.PreviewSleep(0);
    CHECK(p.opportunityId.find("machine:") == 0 && p.opportunityText.find("腌") != std::string::npos);
    CHECK(w.TrySleep(0)); CHECK(w.TryHarvestMachine(0, nullptr)); CHECK(w.CountItem(ItemId::Pickle) == 1);
    CHECK(w.PreviewSleep(0).opportunityId.find("machine:") != 0);
    m.kind = MachineKind::Keg; w = AtBed(); w.machines.push_back(m); w.inv = {};
    CHECK(w.AddItem(ItemId::CropGreens, 1, w.AbsDay()) == 1); CHECK(w.TryHarvestMachine(0, nullptr));
    CHECK(w.PreviewSleep(0).opportunityId.find("machine:") != 0);
  }
  {
    auto w = AtBed(); Machine m; m.kind = MachineKind::Jar; m.input = ItemId::CropGreens;
    m.output = ItemId::Pickle; m.startDay = w.AbsDay(); m.readyDay = w.AbsDay()+1; w.machines.push_back(m);
    for (auto& s : w.inv) s = {ItemId::Stone, 1, w.AbsDay(), 0};
    auto p = w.PreviewSleep(0); CHECK(p.opportunityId.find("machine:") == 0 && !p.preparationText.empty());
    w.inv[0].id = ItemId::Pickle; CHECK(w.PreviewSleep(0).preparationText.empty());
    CHECK(w.PreviewSleep(0).opportunityId == p.opportunityId);
    const auto path = tide_test::SavePath("preview_reload"); CHECK(w.Save(path)); World loaded;
    CHECK(loaded.Load(path)); std::remove(path.c_str()); CHECK(loaded.PreviewSleep(0).opportunityId == p.opportunityId);
  }
  {
    auto w = AtBed(); w.inv = {};
    for (auto& n : w.npcs) if (n.id == NpcId::Qiang) n.relation = 28;
    CHECK(w.AddItem(ItemId::Driftwood, 1, w.AbsDay()) == 1); CHECK(w.TryGift(NpcId::Qiang, nullptr));
    CHECK(w.PreviewSleep(0).opportunityId.find("boat:") == 0); CHECK(w.TrySleep(0)); CHECK(w.hasBoat);
    CHECK(w.PreviewSleep(0).opportunityId.find("boat:") != 0);
  }
  {
    auto w = AtBed(); w.tide.flatsWalkable = true; w.inv = {};
    CHECK(w.AddItem(ItemId::SeedClam, 1, w.AbsDay()) == 1);
    Interactable it; it.kind = InteractKind::Plot; it.index = 0; w.Act(it, nullptr);
    CHECK(w.plots[0].occupied); CHECK(w.PreviewSleep(0).opportunityId.find(":inspect") != std::string::npos);
    w.plots[0].growth = 1; auto p = w.PreviewSleep(1);
    CHECK(p.opportunityId.find(":ready") != std::string::npos);
    CHECK(w.TrySleep(1)); const auto text = w.Act(it, nullptr); CHECK(text.find("收上来了") != std::string::npos);
    CHECK(w.PreviewSleep(1).opportunityId.find("plot:0:") != 0);
    w = AtBed(); w.hasBoat = true; w.plots.clear(); Plot cage; cage.kind = PlotKind::CrabCage; cage.occupied = true;
    cage.growth = 1; cage.crop = ItemId::Crab; w.plots.push_back(cage);
    p = w.PreviewSleep(1); CHECK(p.opportunityText.find("有没有") != std::string::npos);
    w.forecast.weather = Weather::Typhoon;
    CHECK(w.PreviewSleep(1).opportunityId.find("weather:") == 0);
    std::string message; CHECK(w.TrySleep(1, &message));
    CHECK(!w.tide.flatsWalkable && message.find("台风") != std::string::npos);
  }
  {
    // Use a save accepted by the production loader, with a real low-water dawn.
    // Staying before 05:30 means the preview cannot hide tending behind a daily tick.
    auto w = AtBed();
    for(int day=1;day<=kDaysPerYear;++day){
      const auto weather=ForecastForDay(w.seed,1,day);
      if(ComputeTide({1,day,330},weather.weather).flatsWalkable){
        w.clock={1,day,120};w.forecast=weather;break;
      }
    }
    w.plots.clear(); Plot oyster; oyster.kind=PlotKind::OysterRack; oyster.pos={80,150};
    oyster.occupied=true; oyster.crop=ItemId::Oyster; oyster.growth=.99f; oyster.dirtyDays=6;
    w.plots.push_back(oyster);
    const auto path=tide_test::SavePath("preview_oyster_boundary");CHECK(w.Save(path));World loaded;
    CHECK(loaded.Load(path));std::remove(path.c_str());
    auto p=loaded.PreviewSleep(0);CHECK(p.daysAhead==0);
    CHECK(p.opportunityId.find(":tend")!=std::string::npos);
    CHECK(p.opportunityText.find("刷")!=std::string::npos);
    CHECK(loaded.TrySleep(0));loaded.EnterScene(Scene::Overworld);
    CHECK(loaded.CanWalk(oyster.pos));
    CHECK(!FindPath(loaded,ShopRect().pos,oyster.pos,8).empty());
    const auto target=loaded.Query(oyster.pos);CHECK(target.kind==InteractKind::Plot&&target.index==0);
    CHECK(loaded.Act(target,nullptr).find("刷掉")!=std::string::npos);
    CHECK(loaded.plots[0].occupied&&loaded.plots[0].dirtyDays==0);
    // An occupied deep-water facility can legitimately survive losing/no boat.
    w.plots[0].kind=PlotKind::CrabCage;w.plots[0].pos={112,64};w.plots[0].growth=1;
    w.plots[0].crop=ItemId::Crab;w.hasBoat=false;w.inBoat=false;
    CHECK(w.Save(path));CHECK(loaded.Load(path));std::remove(path.c_str());
    p=loaded.PreviewSleep(0);CHECK(p.opportunityId.find(":boat_required")!=std::string::npos);
    CHECK(p.preparationText.find("船")!=std::string::npos);
    CHECK(p.opportunityText.find("查查")==std::string::npos);
    CHECK(loaded.TrySleep(0));loaded.EnterScene(Scene::Overworld);
    CHECK(loaded.Query(w.plots[0].pos).kind!=InteractKind::Plot);
  }
  // ComputeTide has a rendering-oriented minute-bucket cache. Priming it at
  // a different fraction of the same minute must not shift a sleep target.
  for (int day : {1, kDaysPerYear}) for (int hourMinute : {120, 600, 1439}) {
    for (Weather weather : {Weather::Clear, Weather::Rain, Weather::Typhoon}) {
      auto w=AtBed();w.clock={1,day,float(hourMinute)+.7f};w.forecast.weather=weather;
      Clock warm=w.clock;warm.minute=float(hourMinute)+.1f;
      ComputeTide(warm,weather);
      const auto first=w.PreviewSleep(1);
      float expected=w.clock.minute+NextExtremum(AbsoluteMinutes(w.clock),false,18*60).first+8.f;
      int nextDay=day,year=1;if(expected>=kMinutesPerDay){expected-=kMinutesPerDay;++nextDay;}
      if(nextDay>kDaysPerYear){nextDay=1;++year;}
      CHECK(first.wake.minute==expected&&first.wake.day==nextDay&&first.wake.year==year);
      // Both another preview and unrelated cache use must preserve exact time.
      CHECK(w.PreviewSleep(1).wake.minute==first.wake.minute);
      ComputeTide({2,17,390.3f},Weather::Storm);
      CHECK(w.PreviewSleep(1).wake.minute==first.wake.minute);
      CHECK(w.TrySleep(1));CHECK(w.clock.minute==first.wake.minute);
    }
  }
  // A preview must not advance the source or perturb later deterministic rolls.
  // Compare a no-preview control after identical real sleep and interactions.
  for (uint64_t seed : {1ull, 1107ull, 20261106ull, 99991ull}) {
    auto w = AtBed(seed); auto control = w; const auto before = SaveBytes(w);
    const auto thought = w.thought; const auto toastN = w.toasts.size();
    for (int i=0; i<8; ++i) { CHECK(w.PreviewSleep(i%2).valid); }
    CHECK(SaveBytes(w) == before && w.thought == thought && w.toasts.size() == toastN);
    CHECK(w.TrySleep(0) && control.TrySleep(0)); CHECK(SaveBytes(w) == SaveBytes(control));
    w.AdvanceTo(700, 1); control.AdvanceTo(700, 1);
    CHECK(SaveBytes(w) == SaveBytes(control));
    CHECK(w.rocks.size() == control.rocks.size());
    for (size_t i=0; i<w.rocks.size(); ++i) CHECK(w.rocks[i].hide == control.rocks[i].hide);
  }
  std::printf("sleep_preview: checks=%d failures=%d\n", checks, failures); return failures ? 1 : 0;
}
