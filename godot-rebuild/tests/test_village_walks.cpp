// Standalone CTest. No window, save file or engine bindings required.
// MOC_FULL_WALK=1 replays all 343 outdoor shifts and 1,728 shop openings.
// Check actual swept segments, including wet approaches on changing tides.
#include "../bridge/village_walks.hpp"
#include <cstdio>
#include <cstdlib>
#include <chrono>
using namespace tide;
namespace {
constexpr int ids[]={0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17};
bool visible(int id) {
  for (int v:ids) if (id==v) return true;
  return false;
}
}
// Compare two independent games, one with the same time spent inside.
// The work at the dock should continue whether or not it is being drawn.
static int check_rounds() {
  World outside, inside;
  VillageWalks control, subject;
  outside.Init(20261106);
  inside.Init(20261106);
  const float dt=1.f/60.f;
  constexpr int samples=800;
  float early=0.f, pace=0.f, finish=100.f, after=0.f, curve=0.f;
  int first=-1, blocked=0, carrying=0, glances=0;
  Vec2 prev{144.f,210.f};
  for (int i=0;i<samples;++i) {
    outside.Tick(dt,true,1.f);
    inside.Tick(dt,true,1.f);
    control.step(outside,dt,visible);
    subject.step(inside,dt,[&](int index) {return inside.scene==Scene::Overworld && visible(index);});
    const Vec2 p=outside.npcs[size_t(NpcId::Qiang)].pos;
    const auto hint=control.intent(NpcId::Qiang);
    if (hint.activity==VillageWalks::Preparing && first<0) ++glances;
    const float speed=Dist(p,prev)/dt;
    if (first<0 && speed>.001f) {first=i;early=speed;}
    if (i<190) {
      pace=std::max(pace,speed);
      if (hint.activity==VillageWalks::Handling && speed>0.f) finish=std::min(finish,speed);
      if (p.y>222.f && p.y<227.f) curve=std::max(curve,p.x-135.f);
    }
    if (hint.activity==VillageWalks::Carrying) ++carrying;
    prev=p;
    if (i==42) inside.EnterScene(Scene::Home);
    if (i>42 && i<=322) {
      auto indoor=subject.intent(NpcId::Qiang,inside.scene);
      if (indoor.activity!=VillageWalks::Idle) ++blocked;
    }
    if (i==322) {
      inside.ExitInterior();
      subject.resume(inside);
      after=Dist(p,inside.npcs[size_t(NpcId::Qiang)].pos);
    }
  }
  std::printf("WALK_ROUNDS prepare=%d start=%.3f peak=%.2f stop=%.3f bend=%.2f basket=%d indoor=%d exit_delta=%.4f\n",
              glances,early,pace,finish,curve,carrying,blocked,after);
  return first<1 || glances<6 || early>1.f || pace<11.f || finish>3.f ||
         curve<7.f || carrying<20 || blocked || after>.01f;
}

// Two people used to pass through each other on the strand just after
// 17:00 on lantern day. Check actual feet, including the last step into a
// stop. Remaining still to work, talk, read or fish is intentional.
static int check_crowds(bool full) {
  int observations=0, overlaps=0, painter=0;
  float closest=1000.f, longest=0.f;
  // The bookshop turn, the dock and the notice board all see two
  // neighbours close a gap. Replay them even in a short local run.
  struct Shift { int day; int seed; Weather weather; bool shop; float dt; bool natural=false; };
  std::vector<Shift> shifts;
  for (int day:{1,29,57,85,71,8,112})
    shifts.push_back({day,20261106,day==8 ? Weather::Rain : day==112 ? Weather::Typhoon : Weather::Clear,false,.05f});
  for (int pass=0;pass<3;++pass) for(int day=1;day<=112;++day) {
    if (!full && day!=2 && day!=17 && day!=19 && day!=47 && day!=65 && day!=110) continue;
    const float dt=pass==0 ? .05f : pass==1 ? .025f : 1.f/60.f;
    shifts.push_back({day,20261106+day,pass==0 ? Weather::Cloudy :
      pass==1 ? (day%13==0 ? Weather::Storm : Weather::Rain) : Weather::Clear,pass!=2,dt,pass==0});
  }
  int blocked=0, jumps=0;
  for (const auto& shift:shifts) {
    const int day=shift.day;
    const float dt=shift.dt;
    World w;
    w.InitForLayout(shift.seed,LayoutId::Coastal);
    w.clock.day=day;
    if (!shift.natural) w.forecast.weather=shift.weather;
    w.AdvanceTo(360.f,0);
    w.shopOpenToday=shift.shop;
    VillageWalks walks;
    std::array<Vec2,static_cast<size_t>(NpcId::COUNT)> origin{}, previous{};
    std::array<float,static_cast<size_t>(NpcId::COUNT)> elapsed{};
    const auto on_street=[&](int i) {
      const auto& n=w.npcs.at(size_t(i));
      return visible(int(n.id)) && n.pos.x>=0 && n.pos.y>=0 &&
             (n.id!=NpcId::Painter || GetSeason(day)==Season::Summer);
    };
    for (int k=0;k<18100 && w.clock.minute<1410.f;++k) {
      w.Tick(dt,true,1.f);
      walks.step(w,dt,on_street);
      for (size_t i=0;i<w.npcs.size();++i) {
        if (!on_street(int(i))) continue;
        const auto& n=w.npcs[i];
        ++observations;
        if (previous[i].x>0.f) {
          if (!w.CanWalk(n.pos) || !w.CanTraverse(previous[i],n.pos)) ++blocked;
          if (Dist(n.pos,previous[i])>17.01f*dt+.0001f) ++jumps;
        }
        previous[i]=n.pos;
        const auto activity=walks.intent(n.id).activity;
        const bool moving=activity==VillageWalks::Walking || activity==VillageWalks::Carrying;
        if (n.id==NpcId::Painter && moving) ++painter;
        if (moving && DistSq(origin[i],n.pos)<25.f) elapsed[i]+=dt;
        else { origin[i]=n.pos; elapsed[i]=0.f; }
        longest=std::max(longest,elapsed[i]);
        for (size_t j=i+1;j<w.npcs.size();++j) {
          if (!on_street(int(j))) continue;
          const float gap=Dist(n.pos,w.npcs[j].pos);
          closest=std::min(closest,gap);
          if (gap<4.2f) ++overlaps;
        }
      }
    }
  }
  std::printf("WALK_CROWDS days=%zu blocked=%d jumps=%d observed=%d painter=%d closest=%.2f overlap=%d longest_local_s=%.2f\n",
              shifts.size(),blocked,jumps,observations,painter,closest,overlaps,longest);
  return observations<550000 || painter<100 || overlaps || longest>4.f || blocked || jumps;
}

// Actual visitingShop rolls, in two seasons at 20 and 60 ticks per second.
// No fixed customer list and no direct changes to a resident's position.
static int check_shop(bool full) {
  int guests=0, departed=0, browsed=0, peak=0, invalid=0;
  float closest=1000.f;
  std::vector<int> seeds{1,4,12,38,44,57,90,93,124,441,1328,1728};
  if (full) {
    seeds.clear();
    for (int seed=1; seed<=1728; ++seed) seeds.push_back(seed);
  }
  for (const int seed : seeds) {
    const int previous_invalid=invalid;
    World w;
    w.InitForLayout(seed,LayoutId::Coastal);
    w.clock.day=seed%4==0 ? 29 : 1;
    w.forecast.weather=Weather::Clear;
    w.AdvanceTo(419.5f,0);
    w.shopOpenToday=true;
    w.EnterScene(Scene::Shop);
    w.player={80,72};
    VillageWalks walks;
    auto present=[&](int i) {
      const auto& n=w.npcs[size_t(i)];
      return visible(int(n.id)) && n.visitingShop && !walks.finished_visit(n.id);
    };
    walks.cross_door(w,present);
    const float dt=seed%2 ? 1.f/60.f : .05f;
    std::vector<Vec2> before(w.npcs.size());
    std::vector<bool> stopped(w.npcs.size());
    for (int k=0;k<4400 && w.clock.minute<663.f;++k) {
      w.Tick(dt,true,1.f);
      walks.step(w,dt,present);
      int count=0;
      for (size_t i=0;i<w.npcs.size();++i) {
        const auto& n=w.npcs[i];
        Vec2& old=before[i];
        if (!present(int(i))) {
          if (old.x>0.f) {
            ++departed;
            if (old.y<81.f) ++invalid;
            old={};
          }
          continue;
        }
        ++count;
        if (old.x==0.f) {
          ++guests;
          if (n.pos.y<81.f) ++invalid;
        } else if (Dist(old,n.pos)>13.f*dt+.001f) ++invalid;
        if (!w.CanWalk(n.pos) || Dist(n.pos,InteriorCounter().pos)<7.f ||
            Dist(n.pos,InteriorDoor().pos)<8.f) ++invalid;
        for (size_t j=0;j<i;++j) if (present(int(j)))
          closest=std::min(closest,Dist(n.pos,w.npcs[j].pos));
        if (!stopped[i] && walks.intent(n.id,w.scene).activity!=VillageWalks::Walking) {
          stopped[i]=true;
          ++browsed;
        }
        old=n.pos;
      }
      peak=std::max(peak,count);
    }
    if (invalid!=previous_invalid || guests!=browsed || guests!=departed) {
      std::printf("SHOP_FAILURE seed=%d guests=%d browsed=%d left=%d invalid=%d\n",
                  seed,guests,browsed,departed,invalid);
      return 1;
    }
  }
  std::printf("SHOP_VISITS seeds=%zu guests=%d peak=%d browsed=%d left=%d closest=%.2f invalid=%d\n",
              seeds.size(),guests,peak,browsed,departed,closest,invalid);
  return guests<25 || peak<5 || guests!=browsed || guests!=departed || closest<7.49f || invalid;
}

int main() {
  const char* option=std::getenv("MOC_FULL_WALK");
  const bool full=option && *option=='1';
  const int rounds=check_rounds(), crowded=check_crowds(full), shop=check_shop(full);
  int samples=0, steps=0, blocked=0, jumps=0, flooded=0, range=0, leaks=0;
  float peak=0.f;
  double slowest=0., elapsed=0.;
  int calls=0;
  for (int k=0;k<14;++k) {
    World town;
    town.Init(20261106+k);
    town.AdvanceTo(345.f, k*7);
    if (k==1) town.forecast.weather=Weather::Rain;
    if (k==2) town.forecast.weather=Weather::Storm;
    if (k==3) town.forecast.weather=Weather::Typhoon;
    town.AdvanceTo(345.f,0);
    town.shopOpenToday=k%3==1;
    const float dt=k%2 ? 1.f/30.f : .05f;
    VillageWalks walks;
    std::array<Vec2,static_cast<size_t>(NpcId::COUNT)> old{};
    for(const auto& n:town.npcs) old[size_t(n.id)]=n.pos;
    for(int i=0; i<12000 && town.clock.minute<1330.f; ++i) {
      town.Tick(dt,true,1.f);
      auto start=std::chrono::steady_clock::now();
      walks.step(town,dt,[&](int index) {
        const auto& n=town.npcs[size_t(index)];
        return visible(int(n.id)) && n.pos.x>=0 && n.pos.y>=0;
      });
      double us=std::chrono::duration<double,std::micro>(std::chrono::steady_clock::now()-start).count();
      slowest=std::max(slowest,us);
      elapsed+=us;
      ++calls;
      for(const auto& n:town.npcs) {
        if (!visible(int(n.id))) continue;
        auto& previous=old[size_t(n.id)];
        const auto from=previous;
        previous=n.pos;
        if(n.pos.x<0 || from.x<0) continue;
        ++samples;
        const float d=Dist(from,n.pos);
        peak=std::max(peak,d);
        if(d>dt*17.f+.001f) {
          if (jumps++<4) std::printf("JUMP %d %.1f %d %.2f\n",k,town.clock.minute,int(n.id),d);
        }
        if(!town.CanWalk(n.pos)) {
          if(flooded++<5) std::printf("BLOCKED %d %.1f %d %.2f %.2f water=%.2f\n",k,town.clock.minute,int(n.id),n.pos.x,n.pos.y,town.WaterlineY());
        }
        if(d<.0001f) continue;
        ++steps;
        if(!town.CanTraverse(from,n.pos)) {
          if(blocked++<4) std::printf("SEGMENT %d %.1f %d %.1f %.1f -> %.1f %.1f\n",k,town.clock.minute,int(n.id),from.x,from.y,n.pos.x,n.pos.y);
        }
        Vec2 player=town.player;
        town.player=n.pos;
        auto q=town.Query(n.pos);
        if(q.kind==InteractKind::Npc && town.npcs.at(size_t(q.index)).id==n.id) ++range;
        else if (steps-range<=4) std::printf("QUERY scene=%d minute=%.1f npc=%d kind=%d\n",
                                            k,town.clock.minute,int(n.id),int(q.kind));
        town.player=player;
      }
    }
    town.EnterScene(Scene::Home);
    auto before=town.npcs;
    walks.step(town,dt,visible);
    for(size_t i=0;i<before.size();++i) if(Dist(before[i].pos,town.npcs[i].pos)>.0001f) ++leaks;
  }
  std::printf("WALK_GRID scenarios=14 sampled=%d moving=%d valid_queries=%d jump=%d blocked=%d flooded=%d indoor=%d max=%.4f avg_us=%.3f worst_us=%.1f\n",samples,steps,range,jumps,blocked,flooded,leaks,peak,elapsed/calls,slowest);
  return (rounds || crowded || shop || jumps || blocked || flooded || leaks || range!=steps || steps<100000)?1:0;
}
