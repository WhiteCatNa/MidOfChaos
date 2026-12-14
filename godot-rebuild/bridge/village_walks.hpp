#pragma once

#include "World.hpp"
#include "Path.hpp"
#include <algorithm>
#include <array>
#include <cmath>
#include <initializer_list>
#include <limits>
#include <queue>
#include <utility>
#include <vector>

namespace tide {

// The schedule still owns destinations. The live client walks to them and
// writes the real feet back to Npc::pos, so drawing, map, clicks, dialogue and
// saves always agree. A route is transient; no save fields or RNG draws.
class VillageWalks {
 public:
  // A transient hint for the animator. The public position remains the
  // true contact point, including the sideways step when making room.
  enum Activity { Idle, Preparing, Walking, Handling, Reading, Watching, Greeting, Carrying, Fishing, Chatting };
  struct Intent {
    Vec2 look{};
    Activity activity = Idle;
    bool operator!=(const Intent& b) const {
      return activity!=b.activity || look.x!=b.look.x || look.y!=b.look.y;
    }
  };

 private:
  struct Actor {
    Vec2 feet{}, post{}, guide{}, last_stop{}, slide{};
    Intent pose{}, arrival{};
    std::vector<Vec2> route;
    size_t next = 0;
    float wait = 0.f, greet = 0.f, retry = 0.f;
    float speed = 0.f, distance = 0.f, remaining = 0.f, ready = 0.f;
    Vec2 checkpoint{};
    float local_time=0.f;
    int visit = 0, stops = 0, rounds = 0;
    bool seen = false, near = false, errand = false;
  };
  std::array<Actor, static_cast<size_t>(NpcId::COUNT)> actors_{};
  int day_ = -1;
  float minute_ = -1.f;

  // Split the authored roads and dike into short links. The graph is fixed
  // for this layout. Only the two approaches at either end depend on the
  // current position. All feet use pedestrian geometry, even from a boat.
  struct Street {
    Vec2 p;
    std::vector<std::pair<int,float>> edges;
  };
  std::vector<Street> streets_;
  static bool open(const World& w, Vec2 p) {
    return GeometryWalkable(w.layoutId, Scene::Overworld, p, w.forecast.weather,
                            false, w.WaterlineY(), w.seed);
  }
  static bool clear(const World& w, Vec2 from, Vec2 to) {
    return GeometryCanTraverse(w.layoutId, Scene::Overworld, from, to, w.forecast.weather,
                               false, w.WaterlineY(), w.seed);
  }
  // A walkable point at the back of a house can still be hidden under
  // the roof. The building anchors come from Geometry. These extents use
  // the coastal artwork and include shoulder room for a standing person.
  struct Projection { float left, right, top, front; };
  std::vector<Projection> fronts_;
  void frontage(const World& w) {
    fronts_.clear();
    for (const auto& b:Geometry(w.layoutId).buildingBases) {
      float left=25.f,right=25.f,height=40.f;
      if (b.id=="shop") { left=39.f; right=10.f; height=44.f; }
      else if (b.id=="saloon") height=55.f;
      else if (b.id=="boatyard") {left=right=33.f; height=46.f;}
      else if (b.id=="coop") {left=right=18.f; height=29.f;}
      else if (b.id=="barn" || b.id=="carpenter") {left=right=22.f; height=33.f;}
      else if (b.id=="hall" || b.id=="museum") {left=right=29.f; height=43.f;}
      else if (b.id=="movie" || b.id=="joja") {left=right=27.f; height=41.f;}
      else if (b.id=="smith") {left=right=31.f; height=39.f;}
      else if (b.id=="hutch") continue;
      else if (b.id=="herb_court") {left=right=19.f; height=28.f;}
      else if (b.id=="book_court") {left=right=17.f; height=27.f;}
      else if (b.id=="miner_court") {left=right=18.f; height=32.f;}
      else if (b.id=="sail_court") {left=right=18.f; height=30.f;}
      fronts_.push_back({b.pos.x-left-4.f,b.pos.x+right+4.f,b.pos.y-height+3.f,b.pos.y-2.5f});
    }
  }
  bool behind_roof(Vec2 p) const {
    for (const auto& box:fronts_)
      if (p.x>box.left && p.x<box.right && p.y>box.top && p.y<box.front) return true;
    return false;
  }
  float visibility_cost(Vec2 a, Vec2 b, float length) const {
    // A back alley may be necessary. Prefer the sunny side if it only
    // costs a few more steps, particularly when crossing the town square.
    if (length<4.f) return 0.f;
    const int samples=std::min(12,1+int(length/6.f));
    int hidden=0;
    for (int i=0;i<samples;++i) hidden+=int(behind_roof(a+(b-a)*((i+.5f)/samples)));
    return length*(1.6f*hidden/samples);
  }
  bool resting_place(const World& w, Vec2 p) const {
    // A crossing may be part of a route. A service counter, front step,
    // bridge entrance or sign is never a place to loiter or block a click.
    for (const auto& spot : Geometry(w.layoutId).landmarks) {
      if (spot.scene!=Scene::Overworld) continue;
      const float radius=(spot.id=="shipping" || spot.id=="board") ? 12.f : 8.f;
      if (Dist(p,spot.pos)<radius) return false;
    }
    return !behind_roof(p) && !GeometryBuildingContains(w.layoutId,p,2.5f);
  }
  void build(const World& w) {
    frontage(w);
    const auto& g = Geometry(w.layoutId);
    auto add = [&](Vec2 p) {
      if (p.y < g.dikeTop || !open(w,p)) return;
      for (const auto& s : streets_) if (Dist(s.p,p)<1.f) return;
      streets_.push_back({p,{}});
    };
    for (const auto& road : g.roads) {
      for (size_t i=1;i<road.points.size();++i) {
        Vec2 a=road.points[i-1], b=road.points[i];
        int n=std::max(1,int(std::ceil(Dist(a,b)/11.f)));
        for (int j=0;j<=n;++j) add(a+(b-a)*(float(j)/float(n)));
      }
    }
    for (float x=16.f;x<=624.f;x+=12.f) add({x,g.dikeTop+6.f});
    // The paved dock is a working surface, not just four rim paths.
    // Keep a clear approach to both ends of the fish baskets.
    for (Vec2 p : {Vec2{113,229},Vec2{135,229},Vec2{115,244},Vec2{135,244}}) add(p);
    for (int i=0;i<int(streets_.size());++i) {
      for (int j=0;j<i;++j) {
        auto& a=streets_[size_t(i)];
        auto& b=streets_[size_t(j)];
        const float d=Dist(a.p,b.p);
        if (d>16.5f || !clear(w,a.p,b.p)) continue;
        const float cost=d+visibility_cost(a.p,b.p,d);
        a.edges.emplace_back(j,cost);
        b.edges.emplace_back(i,cost);
      }
    }
  }

  // Prefer shared lanes to shortcuts across grass. Never cut a corner
  // through a foundation, a creek bank or a piece of flooded beach.
  std::vector<Vec2> path(const World& w, Vec2 a, Vec2 b) const {
    const float direct=Dist(a,b);
    const bool line=clear(w,a,b);
    if (line && direct<=26.f && visibility_cost(a,b,direct)<4.f) return {b};
    const int count=int(streets_.size());
    std::vector<float> costs(count,std::numeric_limits<float>::max());
    std::vector<int> previous(count,-1);
    using Entry=std::pair<float,int>;
    std::priority_queue<Entry,std::vector<Entry>,std::greater<Entry>> heap;
    const float limit=std::min(88.f, .5f*direct+30.f);
    for (int i=0; i<count; ++i) {
      const auto& p=streets_[size_t(i)].p;
      float start=Dist(a,p);
      if (start>limit || !clear(w,a,p)) continue;
      costs[i]=start*2.45f+visibility_cost(a,p,start);
      heap.emplace(costs[i],i);
    }
    float best=line ? direct*1.95f+visibility_cost(a,b,direct) : std::numeric_limits<float>::max();
    int end=-1;
    while (!heap.empty()) {
      auto [cost,i]=heap.top();
      heap.pop();
      if (cost>costs[i] || cost>=best) continue;
      const auto& st=streets_[size_t(i)];
      const float last=Dist(st.p,b);
      const float score=cost+last*2.45f+(last<=limit ? visibility_cost(st.p,b,last) : 0.f);
      if (last<=limit && score<best && clear(w,st.p,b)) {
        best=score;
        end=i;
      }
      for (auto [j,length] : st.edges) {
        const float candidate=cost+length;
        if (candidate>=costs[j]) continue;
        costs[j]=candidate;
        previous[j]=i;
        heap.emplace(candidate,j);
      }
    }
    if (end<0) {
      if (line) return {b};
      return (w.inBoat || w.scene!=Scene::Overworld) ? std::vector<Vec2>{} : FindPath(w,a,b,1.f);
    }
    std::vector<Vec2> route;
    for (;end>=0;end=previous[end]) route.push_back(streets_[size_t(end)].p);
    std::reverse(route.begin(),route.end());
    if (route.empty() || Dist(route.back(),b)>.01f) route.push_back(b);
    // Coalesce collinear links, keeping genuine turns and endpoints.
    std::vector<Vec2> compact;
    for (const Vec2 p:route) {
      if (Dist(compact.empty()?a:compact.back(),p)<.05f) continue;
      if (!compact.empty()) {
        Vec2 last=compact.back(), prev=compact.size()>1 ? compact[compact.size()-2] : a;
        if (Dist(prev,last)+Dist(last,p) < Dist(prev,p)+.12f && clear(w,prev,p)) {
          compact.back()=p;
          continue;
        }
      }
      compact.push_back(p);
    }
    return compact;
  }

  // The tide can open a schedule before the particular rock is dry.
  // Walk to the strand, wait for safe sand and leave before it floods.
  static Vec2 destination(const World& w, Vec2 post) {
    const float dike=Geometry(w.layoutId).dikeTop;
    if (post.y>=dike) return post;
    const float water=GeometryWaterline(w.layoutId,w.WaterlineY(),post.x,w.seed);
    if (w.forecast.weather==Weather::Typhoon || post.y<water+8.f)
      return {post.x,dike+6.f};
    return post;
  }

  static bool lanterns(const World& w) {
    return IsLanternFestival(w.clock.day) && w.clock.minute>=960.f && w.clock.minute<1320.f;
  }
  static bool is_working(const World& w, const Npc& n, const Actor& a) {
    const int m=SafeMinuteInt(w.clock.minute);
    if (n.visitingShop || w.forecast.weather==Weather::Storm || w.forecast.weather==Weather::Typhoon ||
        m<345 || m>=1230 || lanterns(w) || a.post.y<Geometry(w.layoutId).dikeTop) return true;
    if (n.id==NpcId::Chen && w.forecast.chenFishes && m<510) return true;
    return false;
  }

  bool blocked_stop(Vec2 p,const Actor& self) const {
    for (const Actor& f:actors_) {
      if (!f.seen || &self==&f) continue;
      if (Dist(f.feet,p)<7.f || Dist(f.post,p)<6.f) return true;
      if (f.next<f.route.size() && Dist(f.route.back(),p)<7.f) return true;
    }
    return false;
  }

  static float dot(Vec2 a, Vec2 b) { return a.x*b.x+a.y*b.y; }

  // Round a bend with the inscribed quadratic. Test the entire arc before
  // using it. Retain a sharp turn at a narrow gangway or a building corner.
  static void bend(const World& w, std::vector<Vec2>& out, Vec2 middle, Vec2 end, float reach) {
    const Vec2 a=out.back(), in=middle-a, away=end-middle;
    const float radius=std::min({reach,in.Len()*.42f,away.Len()*.42f});
    if (radius<1.f) { out.push_back(middle); return; }
    const Vec2 start=middle-in.Norm()*radius, finish=middle+away.Norm()*radius;
    Vec2 previous=a;
    std::array<Vec2,6> arc;
    for (int i=0; i<=5; ++i) {
      const float t=i*.2f, u=1.f-t;
      const Vec2 sample=start*(u*u)+middle*(2.f*t*u)+finish*(t*t);
      if (!clear(w,previous,sample)) { out.push_back(middle); return; }
      arc[size_t(i)]=sample;
      previous=sample;
    }
    if (!clear(w,previous,end)) { out.push_back(middle); return; }
    for (Vec2 p:arc) if (Dist(out.back(),p)>.03f) out.push_back(p);
  }

  // The net heap is decorative, so the core pathfinder does not know its
  // footprint. Pass on the dry side of it when crossing the village square.
  static void skirt_nets(const World& w, std::vector<Vec2>& waypoints, Vec2 start) {
    if (waypoints.empty()) return;
    constexpr Vec2 net{124,237};
    Vec2 from=start;
    std::vector<Vec2> around;
    for (Vec2 end:waypoints) {
      const Vec2 step=(end-from).Norm();
      const float d=dot(net-from,step);
      if (d>1.f && d<Dist(end,from)-1.f && Dist(net,from+step*d)<9.f) {
        const Vec2 side{-step.y,step.x};
        float best=std::numeric_limits<float>::max();
        Vec2 edge{};
        for (float sign:{-1.f,1.f}) {
          const Vec2 p=net+side*(sign*13.f);
          const float cost=Dist(p,from)+Dist(p,end);
          if (cost<best && clear(w,from,p) && clear(w,p,end)) { best=cost; edge=p; }
        }
        if (edge.x>0.f) around.push_back(edge);
      }
      around.push_back(end);
      from=end;
    }
    waypoints.swap(around);
  }

  static void plan(const World& w,const Npc& n,Actor& a,std::vector<Vec2> points,Intent arrival) {
    skirt_nets(w,points,a.feet);
    // A slight bow between nearby stops, fixed for a given walk. No
    // per-frame random steering or movement of the destination itself.
    if (points.size()==1 && a.errand) {
      const Vec2 diff=points.front()-a.feet;
      const Vec2 ahead=diff.Norm();
      const float bow=((int(n.id)+a.visit)%2 ? -1.f:1.f)*std::min(3.25f,diff.Len()*.125f);
      const Vec2 via=a.feet+diff*.46f+Vec2{-ahead.y,ahead.x}*bow;
      if (clear(w,a.feet,via) && clear(w,via,points.back())) points.insert(points.begin(),via);
    }
    a.route.clear();
    a.route.push_back(a.feet);
    for (size_t k=0; k+1<points.size(); ++k) bend(w,a.route,points[k],points[k+1],6.5f);
    if (!points.empty()) a.route.push_back(points.back());
    a.next=1;
    a.guide=a.feet;
    a.slide={};
    a.remaining=0;
    for (size_t k=1; k<a.route.size(); ++k) a.remaining+=Dist(a.route[k-1],a.route[k]);
    a.arrival=arrival;
    a.ready=a.speed>1.f || a.feet.y<Geometry(w.layoutId).dikeTop ? 0.f : .18f+.055f*float(int(n.id)%4);
    a.distance=0;
    a.checkpoint=a.feet;
    a.local_time=0.f;
  }

  static Vec2 ahead(const Actor& a,float reach) {
    Vec2 p=a.guide;
    for (size_t i=a.next;i<a.route.size();++i) {
      const Vec2 target=a.route[i];
      const float d=Dist(target,p);
      if (d>reach) return p+(target-p)*(reach/d);
      reach-=d;
      p=target;
    }
    return p;
  }

  // Each stop has a subject (a basket, a boat, a dispatch board, a gate).
  // These are short rounds between scheduled shifts, never changes to
  // quest locations. Skip occupied or unreachable stops, including in rain.
  struct Stop { Vec2 feet, subject; Activity job; };
  bool call_at(const World& w,const Npc& n,Actor& a,std::initializer_list<Stop> stops) const {
    const int count=int(stops.size());
    // After the morning round, vary the next errand by person, day
    // and shift. No per-frame RNG and no change to the saved economy.
    const int turn=(a.rounds+int(n.id)*7+w.AbsDay()*3+SafeMinuteInt(w.clock.minute)/180);
    const int first=a.rounds>0 && a.stops==0 ? (a.visit+turn%count)%count : (a.visit%count);
    for (int i=0; i<count; ++i) {
      const int index=(first+i)%count;
      const Stop& stop=stops.begin()[index];
      const Vec2 p=stop.feet;
      if (Dist(p,a.feet)<8.f || Dist(p,a.post)>60.f || (w.scene==Scene::Overworld && Dist(p,w.player)<9.f) ||
          Dist(p,a.last_stop)<5.f || p.y<Geometry(w.layoutId).dikeTop+2.f ||
          !resting_place(w,p) || blocked_stop(p,a) || !open(w,p)) continue;
      auto way=path(w,a.feet,p);
      if (way.empty()) continue;
      a.last_stop=a.feet;
      a.visit+=1+(index+count-a.visit%count)%count;
      ++a.stops;
      a.errand=true;
      plan(w,n,a,std::move(way),{stop.subject,stop.job});
      return true;
    }
    return false;
  }

  bool stroll(const World& w, const Npc& n, Actor& a) const {
    if (is_working(w,n,a)) return false;
    // A short round at work always finishes back at the counter.
    // Haul a crate to the auction and bring a bowl to the outside tables.
    const int minute=SafeMinuteInt(w.clock.minute);
    // The market still needs to open in a shower. Shorten delivery
    // rounds and cover the goods instead of serving at wet outdoor tables.
    if (w.forecast.weather==Weather::Rain) {
      if (a.stops>0) return false;
      if (n.id==NpcId::Zhen) return call_at(w,n,a,{
        {{256,303},{248,295},Handling},{{275,281},{282,273},Watching},{{237,301},{228,297},Watching}});
      if (n.id==NpcId::Painter && minute>=480 && minute<1080)
        return call_at(w,n,a,{{{390,241},{402,234},Watching},{{418,244},{402,234},Watching}});
    }
    if (n.id==NpcId::Qiang && minute>=480 && minute<1020) {
      return a.stops<2 && call_at(w,n,a,{{{135,238},{124,237},Handling},{{155,242},{158,237},Handling},
                                          {{133,209},{144,190},Watching},{{116,216},{116,205},Handling}});
    }
    if (n.id==NpcId::Zhen && ((minute>=600 && minute<840) || (minute>=960 && minute<1200))) {
      return a.stops<1 && call_at(w,n,a,{{{273,298},{279,294},Handling},{{256,303},{248,295},Watching},
                                          {{282,281},{279,275},Handling},{{233,302},{228,297},Handling}});
    }
    if (a.stops>=2+int((int(n.id)+w.AbsDay()+a.visit/3)%2)) return false;
    switch (n.id) {
      case NpcId::Fu:
        // Unload beside the awning, then check the tables and the postbox.
        return call_at(w,n,a,{{{275,279},{282,273},Handling},{{271,299},{280,296},Reading},
                              {{295,264},{304,252},Watching},{{237,303},{228,297},Handling},
                              {{126,314},{140,310},Handling},{{179,285},{168,268},Watching}});
      case NpcId::He:
        return call_at(w,n,a,{{{92,294},{78,292},Handling},{{106,293},{112,286},Watching},
                              {{96,264},{83,265},Handling},{{150,280},{141,276},Handling},
                              {{191,277},{183,272},Handling},{{220,298},{228,297},Watching}});
      case NpcId::Teacher:
        return call_at(w,n,a,{{{305,265},{304,252},Reading},{{346,248},{323,222},Reading},
                              {{364,269},{360,266},Watching},{{401,347},{397,339},Reading},
                              {{454,345},{447,336},Handling},{{430,315},{415,304},Reading}});
      case NpcId::Jun:
        // Between the clock, the public notice and the road to the bus.
        return call_at(w,n,a,{{{320,230},{323,222},Watching},{{317,262},{304,252},Reading},
                              {{371,241},{402,234},Watching},{{363,268},{360,266},Watching},
                              {{524,284},{558,286},Watching},{{465,296},{479,282},Reading}});
      case NpcId::Painter:
        return call_at(w,n,a,{{{388,248},{402,234},Reading},{{367,267},{349,232},Watching},
                              {{386,281},{360,266},Handling},{{413,255},{424,234},Reading},
                              {{254,304},{248,295},Reading},{{211,282},{168,268},Watching}});
      case NpcId::Qiang:
        return call_at(w,n,a,{{{135,238},{124,237},Handling},{{116,217},{116,205},Watching},
                              {{131,204},{150,191},Handling},{{145,231},{154,242},Reading}});
      case NpcId::Ji:
        return call_at(w,n,a,{{{120,211},{116,205},Handling},{{110,235},{124,237},Handling},
                              {{143,247},{154,243},Watching},{{164,219},{154,190},Handling}});
      case NpcId::Zhou:
        return call_at(w,n,a,{{{207,249},{210,240},Reading},{{218,259},{212,263},Handling},
                              {{181,260},{190,250},Reading},{{293,263},{304,252},Reading},
                              {{317,254},{304,252},Handling},{{313,304},{305,287},Reading}});
      case NpcId::Chen:
        return call_at(w,n,a,{{{114,239},{124,237},Handling},{{105,203},{104,181},Watching},
                              {{134,224},{124,237},Handling},{{95,227},{91,239},Watching}});
      case NpcId::Zhen:
        return call_at(w,n,a,{{{234,301},{228,297},Handling},{{267,302},{279,294},Watching},
                              {{279,285},{279,275},Handling},{{255,306},{248,295},Handling}});
      case NpcId::Po:
        return call_at(w,n,a,{{{94,229},{102,220},Watching},{{80,241},{73,235},Handling},
                              {{114,236},{124,237},Watching},{{172,246},{167,240},Handling},
                              {{201,255},{210,240},Watching},{{157,244},{158,237},Handling}});
      case NpcId::Lin:
        return call_at(w,n,a,{{{390,241},{402,234},Reading},{{364,231},{363,217},Watching},
                              {{418,244},{402,234},Reading},{{385,256},{388,249},Handling}});
      case NpcId::Mayor:
        return call_at(w,n,a,{{{316,265},{304,252},Reading},{{332,235},{323,222},Watching},
                              {{349,250},{342,236},Reading},{{362,226},{363,217},Watching}});
      case NpcId::Mei:
        return call_at(w,n,a,{{{454,344},{453,337},Handling},{{423,343},{401,343},Watching},
                              {{478,313},{479,282},Reading},{{276,295},{279,294},Handling},
                              {{308,266},{304,252},Reading},{{255,305},{248,295},Watching}});
      case NpcId::Yun:
        return call_at(w,n,a,{{{359,317},{340,310},Reading},{{382,313},{395,315},Watching},
                              {{397,344},{397,339},Reading},{{422,341},{447,334},Handling}});
      case NpcId::Tao:
        return call_at(w,n,a,{{{401,309},{410,300},Handling},{{444,292},{459,282},Reading},
                              {{431,282},{434,291},Watching},{{154,224},{154,190},Handling},
                              {{145,237},{124,237},Reading},{{132,205},{154,190},Handling}});
      case NpcId::Shan:
        return call_at(w,n,a,{{{568,247},{586,242},Watching},{{515,246},{506,239},Handling},
                              {{529,248},{532,260},Watching},{{550,295},{558,286},Handling},
                              {{520,290},{524,294},Reading}});
      case NpcId::Hai:
        return call_at(w,n,a,{{{363,190},{372,153},Watching},{{358,206},{365,216},Handling},
                              {{367,234},{363,217},Watching},{{349,239},{342,236},Handling}});
      default: return false;
    }
  }

  // Neighbours on a break can exchange a word. Pair only stationary
  // people with an unobstructed line of sight. The pair keeps its feet,
  // schedule and interaction radius, and the first walker ends the chat.
  void neighbours(const World& w) {
    const bool fair=lanterns(w);
    const auto free=[&](const Actor& a) {
      return a.seen && a.next>=a.route.size() && a.speed==0.f &&
             a.greet<=0.f && a.feet.y>=Geometry(w.layoutId).dikeTop &&
             (a.pose.activity==Idle || a.pose.activity==Watching);
    };
    for (size_t i=0;i<actors_.size();++i) {
      Actor& a=actors_[i];
      if (!free(a)) continue;
      for (size_t j=i+1;j<actors_.size();++j) {
        Actor& b=actors_[j];
        if (!free(b)) continue;
        const float distance=Dist(a.feet,b.feet);
        if (distance<6.f || distance>(fair ? 21.f : 16.f)) continue;
        const int beat=(SafeMinuteInt(w.clock.minute)+int(i*17+j*5))%(fair ? 29:35);
        if (beat>=13 || !clear(w,a.feet,b.feet)) continue;
        a.pose={b.feet,Chatting};
        b.pose={a.feet,Chatting};
        break;
      }
    }
  }

  // A new shift can start while somebody is visiting the doorstep.
  // A visitor makes room before the returning resident walks into them.
  bool needed_at_post(const Actor& visitor) const {
    if (visitor.route.empty()) return false;
    const Vec2 target=visitor.route.back();
    for (const auto& owner:actors_) {
      if (!owner.seen || &owner==&visitor || owner.errand) continue;
      if (DistSq(owner.post,target)<36.f && DistSq(owner.feet,target)<196.f) return true;
    }
    return false;
  }

  static void depart(Actor& a) {
    a.route.clear();
    a.next=0;
    a.wait=0;
    a.retry=0;
    a.stops=0;
    a.errand=false;
    a.ready=0;
    a.pose={};
    a.arrival={};
  }

  static float pace(NpcId id) {
    switch (id) {
      case NpcId::Po: return 10.9f;
      case NpcId::Teacher: return 11.85f;
      case NpcId::Jun: return 14.8f;
      case NpcId::He: return 13.8f;
      case NpcId::Mayor: return 11.6f;
      case NpcId::Chen: return 12.15f;
      case NpcId::Zhou: return 15.8f;
      case NpcId::Tao: return 15.15f;
      default: return 12.7f+.56f*float((int(id)*7)%5);
    }
  }

  // Predict a passing conflict a fraction of a second ahead. Both walkers
  // keep right when head-on. Keep the lane centre independent of the feet
  // so the sideways step is recovered gradually after they pass.
  Vec2 give_way(const World& w,const Actor& a,Vec2 forward,float& pace_factor) const {
    if (a.remaining<.2f || a.guide.y<Geometry(w.layoutId).dikeTop) return {};
    Vec2 offset{};
    auto pass=[&](Vec2 p,Vec2 velocity,float clearance,bool defer) {
      const Vec2 delta=p-a.guide;
      const float distance=delta.Len();
      if (distance>19.f || dot(delta,forward)< -5.f) return;
      // Use the planned path through a bend, not the angle of the first
      // segment. A straight tangent would notice a person too late.
      Vec2 direction=(ahead(a,std::clamp(distance+2.5f,4.f,12.f))-a.guide).Norm();
      const Vec2 right{-direction.y,direction.x};
      const float longitudinal=dot(delta,direction);
      const Vec2 relative=direction*std::max(a.speed,9.f)-velocity;
      const float t=std::clamp(dot(relative,delta)/std::max(dot(relative,relative),.01f),0.f,.77f);
      const Vec2 near=delta-relative*t;
      const float gap=near.Len();
      if (gap>clearance+2.4f) return;
      const float side=dot(near,right);
      const bool head_on=dot(direction,velocity.Norm())<-.70f;
      float sign=(!head_on && side>1.1f) ? -1.f : 1.f;
      const Vec2 meet=a.guide+direction*std::clamp(longitudinal,0.f,8.f);
      const Vec2 step=right*(sign*clearance);
      // Beside a wall only the outer walker steps out into the lane.
      if (!clear(w,meet,meet+step)) {
        if (head_on) return;
        if (clear(w,meet,meet-step)) sign=-sign;
      }
      const float target=sign*std::clamp(clearance+sign*side,0.f,clearance);
      const float pressure=std::clamp((clearance+2.4f-gap)/3.5f,0.f,1.f)*
                           std::clamp((longitudinal+5.f)/5.f,0.f,1.f);
      if (std::abs(target*pressure)>offset.Len()) offset=right*(target*pressure);
      if (longitudinal>0.f && gap<4.5f) {
        const bool crossing=!head_on && velocity.Len()>3.f && defer;
        pace_factor=std::min(pace_factor,crossing ? .43f : .78f);
      }
    };
    for (const Actor& f:actors_) {
      if (!f.seen || &a==&f || DistSq(a.guide,f.guide)>361.f) continue;
      const Vec2 velocity=(ahead(f,6.f)-f.guide).Norm()*f.speed;
      pass(f.guide,velocity,6.f,&a>&f);
    }
    if (w.scene==Scene::Overworld && !w.inBoat) pass(w.player,{},6.25f,false);
    return offset*std::min(1.f,a.remaining/7.5f);
  }

  // Prediction uses the street guide. At a corner the real feet may
  // still be a few units to one side of it. Spend the approaching part of
  // the final step on a tangent, never pushing the neighbour or teleporting.
  template<class Crowd,class Walker>
  Vec2 pass_on_foot(const World& w,const Crowd& people,const Walker& a,Vec2 next,bool shop=false,Vec2 course={}) const {
    const float shoulder=shop ? 7.5f : 4.9f;
    const Vec2 start=a.feet;
    for (const auto& other:people) {
      if (!other.seen || &other==&a || DistSq(next,other.feet)>=shoulder*shoulder) continue;
      const Vec2 to=other.feet-start;
      const float gap=to.Len();
      if (gap<.0001f) continue;
      const Vec2 unit=to*(1.f/gap);
      const Vec2 step=next-start;
      const float inward=std::max(0.f,gap-shoulder);
      if (dot(step,unit)<=inward) continue;
      const Vec2 right{-unit.y,unit.x};
      const float span=std::sqrt(std::max(0.f,dot(step,step)-inward*inward));
      // A short correction towards a corner can point across the street,
      // then point back on the following frame. Pick the tangent with the
      // direction of travel several steps ahead, measured from real feet.
      const float lateral=dot(shop ? step : course,right);
      const float sign=lateral<-(shop ? .17f*span : .025f) ? -1.f : 1.f;
      const Vec2 arc=start+unit*inward;
      const auto room=[&](Vec2 p) {
        for (const auto& neighbour:people) {
          if (!neighbour.seen || &neighbour==&a) continue;
          const float before=std::min(shoulder*shoulder,DistSq(start,neighbour.feet));
          if (DistSq(p,neighbour.feet)+.001f<before) return false;
        }
        return shop ? aisle(p) : clear(w,start,p);
      };
      const Vec2 side=right*(span*sign);
      if (room(arc+side)) return arc+side;
      if (room(arc-side)) return arc-side;
      return start;
    }
    return next;
  }

  // Two people can leave a gap narrower than a third person's shoulders.
  // If the guide has passed the gap but the feet have not, take a short
  // walk around the group. Only replace the approach to the next corner.
  void go_around(const World& w,const Npc& n,Actor& a) const {
    if (a.next>=a.route.size()) return;
    const Vec2 start=a.feet;
    size_t join=a.next;
    while (join+1<a.route.size() && Dist(start,a.route[join])<10.f) ++join;
    const Vec2 end=a.route[join];
    const Vec2 course=(end-start).Norm();
    const Vec2 side{-course.y,course.x};
    const auto allowed=[&](Vec2 p,Vec2 q) {
      if (!clear(w,p,q)) return false;
      const Vec2 d=q-p;
      const float dd=std::max(.001f,dot(d,d));
      for(const auto& other:actors_) {
        if (!other.seen || &a==&other) continue;
        const float f=std::clamp(dot(other.feet-p,d)/dd,0.f,1.f);
        if (DistSq(p+d*f,other.feet)<std::min(25.f,DistSq(p,other.feet))-.0001f) return false;
      }
      return true;
    };
    for (float width:{6.f,9.f,12.f,16.f}) for (float direction:{1.f,-1.f}) {
      const Vec2 step=side*(direction*width);
      const Vec2 bend=start+course*std::min(9.f,Dist(start,end)*.68f)+step;
      if (!allowed(bend,end)) continue;
      for (float retreat:{0.f,3.f,6.f,9.f}) {
        const Vec2 out=start+step-course*retreat;
        if (!allowed(start,out) || !allowed(out,bend)) continue;
        std::vector<Vec2> path{out,bend};
        path.insert(path.end(),a.route.begin()+join,a.route.end());
        plan(w,n,a,std::move(path),a.arrival);
        return;
      }
    }
  }

  // The Core determines who visits and when. Slots are assigned once, as
  // people arrive, so a new visitor cannot move everyone along a row. Keep
  // one clear aisle to the counter and one to the door.
  struct Stall {
    Vec2 counter, display, first, second, street;
    Activity task;
  };
  static constexpr Stall stalls_[] = {
    {{31,60},{38,64},{18,54},{38,73},{-45,10},Handling}, // produce, cord
    {{113,59},{123,64},{115,42},{134,55},{-16,5},Watching}, // rods, casks
    {{54,54},{45,47},{66,44},{47,34},{-33,15},Reading}, // price tag, shelves
    {{94,57},{103,58},{88,43},{113,42},{10,9},Handling}, // scale, net floats
    {{53,76},{43,74},{39,73},{27,76},{-4,16},Watching}, // rope walk
    {{118,74},{105,73},{135,72},{107,58},{-22,20},Reading},
    {{31,39},{27,47},{18,35},{19,54},{-52,14},Watching},
    {{66,62},{65,67},{65,48},{75,48},{14,17},Watching}
  };
  struct Visitor {
    int stall=-1, browse=0;
    bool seen=false, left=false;
    float wait=0.f, speed=0.f;
    Vec2 feet{}, goal{};
    Intent pose{};
  };
  std::array<Visitor,static_cast<size_t>(NpcId::COUNT)> visitors_{};

  static bool aisle(Vec2 p) {
    return p.x>=23.f && p.x<=140.f && p.y>=35.f && p.y<=84.f &&
           (p.x<55.f || p.x>104.f || p.y>=54.f) &&
           DistSq(p,InteriorCounter().pos)>49.f && DistSq(p,InteriorDoor().pos)>64.f;
  }
  static void browse(Visitor& guest, const Stall& s, int id) {
    const bool second=guest.browse%2!=0;
    guest.goal=second ? s.display : s.counter;
    guest.wait=3.5f+.43f*float((id*7+guest.browse*11)%13);
    guest.pose={second ? s.second : s.first,second ? Watching : s.task};
    guest.speed=0.f;
  }
  void shop_step(const World& w, Visitor& guest, int id, float seconds) const {
    const Stall& s=stalls_[guest.stall];
    const bool left=s.counter.x<80.f;
    const Vec2 door{left ? 69.f : 91.f,83.f};
    // Wind down in pairs on either side of the threshold. Time is in
    // game minutes; movement and acceleration stay in world units/sec.
    // Give the far rack the extra walk back before taking the curtain down.
    static constexpr float offset[]={11.f,6.f,16.f,11.f,21.f,16.f,6.f,1.f};
    const float exit_at=kShopOpenEndMin+1.f-offset[guest.stall];
    const float available=(exit_at-w.clock.minute)/kGameMinutesPerRealSecond;
    const bool leaving=guest.browse<0 || available<.65f+Dist(guest.feet,door)/11.f;
    const bool close=DistSq(guest.feet,w.player)<14.f*14.f;
    if (leaving) {
      guest.browse=-1;
      guest.goal=door;
    } else if (DistSq(guest.goal,guest.feet)<.001f) {
      guest.wait-=seconds;
      if (guest.wait>0.f) {
        const bool second=guest.browse%2!=0;
        guest.pose=close ? Intent{w.player,Greeting} :
            Intent{second?s.second:s.first,second ? Watching : s.task};
        return;
      }
      ++guest.browse;
      browse(guest,s,id);
    }
    const Vec2 delta=guest.goal-guest.feet;
    const float gap=delta.Len();
    const float pace_cap=leaving ? 12.8f : std::clamp(pace(NpcId(id))*.79f,9.1f,12.f);
    const float desired=std::min(std::sqrt(68.f*gap),pace_cap);
    const float old=guest.speed;
    guest.speed+=std::clamp(desired-old,-40.f*seconds,35.f*seconds);
    const float budget=.5f*(old+guest.speed)*seconds;
    const Vec2 step=gap<=budget ? guest.goal : guest.feet+delta.Norm()*budget;
    const Vec2 next=pass_on_foot(w,visitors_,guest,step,true);
    if (aisle(next)) guest.feet=next;
    guest.pose={guest.goal,Walking};
    if (DistSq(guest.feet,guest.goal)<.001f) {
      if (leaving) {guest.feet=door;guest.left=true;guest.seen=false;}
      else browse(guest,s,id);
    }
  }
  // Track the same visit on either side of the shop door. Re-entering
  // or loading a crowded shop does not produce a frame of stacked heads.
  template<class Visible>
  void customers(World& w,float seconds,Visible visible,bool entering,bool loading) {
    for (auto& n:w.npcs) {
      const auto id=static_cast<size_t>(n.id);
      if (id>=visitors_.size()) continue;
      auto& guest=visitors_[id];
      if (!n.visitingShop) guest={};
      if (w.scene!=Scene::Shop) guest.seen=false;
      else if (n.visitingShop) {
        actors_[id].seen=false;
        // Preserve the doorstep in npcx9 even on minutes when the Core
        // refreshes its fallback row. A reload must not bring a guest back.
        if (guest.left) n.pos=guest.feet;
      }
    }
    if (w.scene!=Scene::Shop && w.scene!=Scene::Overworld) return;
    for (size_t i=0;i<w.npcs.size();++i) {
      auto& n=w.npcs[i];
      const auto id=static_cast<size_t>(n.id);
      if (id>=visitors_.size() || !n.visitingShop || !visible(int(i))) continue;
      auto& guest=visitors_[id];
      if (guest.stall<0) {
        constexpr int count=int(sizeof(stalls_)/sizeof(stalls_[0]));
        // Someone arriving just before closing looks at the catch by
        // the till; leave the distant wall racks to the early customers.
        const bool last=w.clock.minute>kShopOpenEndMin-42;
        const int racks=w.clock.minute>kShopOpenEndMin-88 ? count-2 : count-1;
        const int preferred=int((id*5+size_t(w.AbsDay()))%racks);
        float nearest=std::numeric_limits<float>::infinity();
        for (int k=0;k<count;++k) {
          const int rank=k-int(last);
          const int slot=rank<0 ? count-1 : rank<racks ? (preferred+rank)%racks : rank;
          if (std::none_of(visitors_.begin(),visitors_.end(),
              [slot](const Visitor& other){return other.stall==slot;})) {
            if (!loading) { guest.stall=slot; break; }
            const float distance=std::min(DistSq(n.pos,stalls_[slot].counter),DistSq(n.pos,stalls_[slot].display));
            if (distance<nearest) {nearest=distance;guest.stall=slot;}
          }
        }
        if (guest.stall<0) continue;
      }
      const Stall& s=stalls_[guest.stall];
      if (w.scene==Scene::Overworld) {
        if (actors_[id].seen || (entering && !loading)) n.pos=ShopRect(w.layoutId).pos+s.street;
        continue;
      }
      if (guest.left) continue;
      if (!guest.seen) {
        const Vec2 oldRow{36.f+14.f*float(id%6),56.f};
        const bool resume=loading && aisle(n.pos) && DistSq(n.pos,oldRow)>.0001f;
        if (resume && w.clock.minute>kShopOpenEndMin-30 &&
            (n.pos.x==69.f || n.pos.x==91.f) && n.pos.y==83.f) {
          guest.feet=n.pos;
          guest.left=true;
          continue;
        }
        guest.seen=true;
        guest.browse=resume && DistSq(n.pos,s.display)<DistSq(n.pos,s.counter) ? 1 : 0;
        browse(guest,s,int(id));
        guest.feet=resume ? n.pos : entering ? s.counter : Vec2{s.counter.x<80.f ? 69.f : 91.f,83.f};
      }
      if (seconds>0.f) shop_step(w,guest,int(id),seconds);
      n.pos=guest.feet;
    }
  }

  static Intent at_post(const World& w,const Npc& n,Vec2 goal) {
    const int m=SafeMinuteInt(w.clock.minute);
    if (n.visitingShop) return {ShopRect(w.layoutId).pos+Vec2{-22.f,-4.f},Handling};
    if (lanterns(w)) {
      if (const auto* stall=FindLandmark(w.layoutId,"festival")) return {stall->pos,Idle};
    }
    if (n.id==NpcId::Chen && w.forecast.chenFishes && m<510) return {{goal.x-8.f,goal.y-16.f},Fishing};
    if (goal.y<Geometry(w.layoutId).dikeTop) return {{goal.x+6.f,goal.y+4.f},Handling};
    if (n.id==NpcId::Qiang && m>=480 && m<1020) return {{124,237},Handling};
    if (n.id==NpcId::Zhen && m>=600 && m<840) return {{279,275},Handling};
    if (n.id==NpcId::Zhen && m>=960 && m<1200) return {{248,295},Handling};
    if (n.id==NpcId::Tao && m>=480 && m<1020) return {{154,190},Handling};
    if (n.id==NpcId::Zhou && m>=540 && m<960) return {{305,287},Reading};
    if (n.id==NpcId::Mei && m>=540 && m<1020) return {{449,336},Handling};
    if (n.id==NpcId::Yun && m>=600 && m<1080) return {{397,339},Reading};
    if (n.id==NpcId::Fu && m>=390 && m<660) return {{282,273},Handling};
    if (n.id==NpcId::He && m>=360 && m<720) return {{78,274},Handling};
    if (n.id==NpcId::He && m>=840 && m<1020) return {{182,278},Handling};
    if (n.id==NpcId::Teacher && m>=420 && m<960) return {{323,222},Reading};
    if (n.id==NpcId::Jun) return {{306,274},Watching};
    if (n.id==NpcId::Painter && m>=480 && m<1080) return {{382,257},Reading};
    if (n.id==NpcId::Shan && m>=420 && m<960) return {{532,260},Handling};
    return {};
  }

  static void rest(const World& w,const Npc& n,Actor& a) {
    a.speed=0.f;
    a.pose=a.arrival;
    const int id=int(n.id);
    a.wait=(a.errand ? 2.75f : 6.0f)+float((id*13+a.visit*7+w.AbsDay())%17)*.25f;
    if (!a.errand) ++a.rounds;
    if (w.forecast.weather==Weather::Rain)
      a.wait+=a.errand ? -.8f : 6.f+float((id*5+w.AbsDay())%7);
    else if (a.rounds>0) {
      // Hold a page longer than a glance at the sea. At the end of the
      // work day people linger on their own steps between visits.
      if (a.arrival.activity==Reading) a.wait+=1.6f;
      if (a.errand && a.arrival.activity==Watching) a.wait-=.5f;
      if (!a.errand && w.clock.minute>=1070.f) a.wait+=3.f;
    }
    if (n.id==NpcId::Po || n.id==NpcId::Mayor) a.wait+=1.5f;
    if (!a.errand && (n.id==NpcId::Qiang || n.id==NpcId::Zhen)) a.wait+=3.5f;
  }

  void advance(const World& w, const Npc& n, Actor& a, float seconds) const {
    const Vec2 goal=destination(w,a.post);
    const bool shore=a.feet.y<Geometry(w.layoutId).dikeTop;
    const float proximity=w.scene==Scene::Overworld ? Dist(a.feet,w.player) : 1000.f;
    if (proximity>23.f) a.near=false;
    if (proximity<15.f && !a.near && !w.inBoat && !shore && resting_place(w,a.feet)) {
      a.near=true;
      a.greet=2.3f;
    }
    a.greet=std::max(0.f,a.greet-seconds);
    const bool greeting=a.greet>0.f && !shore && !w.inBoat && a.near;
    if (greeting) {
      a.pose={w.player,Greeting};
      if (a.speed<.01f) return;
    }
    if (a.errand && (is_working(w,n,a) || needed_at_post(a))) depart(a);
    if (!a.errand && a.next<a.route.size() && Dist(goal,a.route.back())>1.5f) depart(a);
    if (a.next>=a.route.size()) {
      a.wait-=seconds;
      a.retry-=seconds;
      if (!a.errand && Dist(a.feet,goal)>.1f) {
        if (a.retry>0.f) return;
        auto way=path(w,a.feet,goal);
        if (way.empty()) { a.speed=0.f; a.retry=.75f; return; }
        plan(w,n,a,std::move(way),at_post(w,n,goal));
      } else {
        a.pose=a.errand ? a.arrival : at_post(w,n,goal);
        if (a.wait>0.f) return;
        if (!stroll(w,n,a)) {
          if (!a.errand) { a.wait=3.25f; return; }
          depart(a);
          return;
        }
      }
    }
    if (!greeting) {
      const bool carrying=a.errand &&
        ((a.stops==2 && (n.id==NpcId::Ji || n.id==NpcId::Qiang || n.id==NpcId::Tao || n.id==NpcId::He)) ||
         (a.stops==1 && (n.id==NpcId::Fu || (n.id==NpcId::Zhen && a.arrival.activity==Handling))));
      a.pose={ahead(a,5.1f),a.ready>0.f ? Preparing : (carrying ? Carrying:Walking)};
      if (a.ready>0.f) { a.ready-=seconds; return; }
    }
    if (!greeting && !shore && DistSq(a.feet,a.checkpoint)<16.f) {
      a.local_time+=seconds;
      if (a.local_time>.85f) {
        go_around(w,n,a);
        a.local_time=0.f;
        a.checkpoint=a.feet;
      }
    } else {
      a.local_time=0.f;
      a.checkpoint=a.feet;
    }
    float pace_factor=1.f;
    const Vec2 forward=(ahead(a,3.5f)-a.guide).Norm();
    const Vec2 offset=give_way(w,a,forward,pace_factor);
    const float bend_angle=dot(forward,(ahead(a,7.5f)-a.guide).Norm());
    if (bend_angle<.98f) pace_factor*=std::clamp(bend_angle,.7f,1.f);
    // Distance drives both cadence and the two load transfers per stride.
    // The stance foot is drawn in half-unit steps by the client.
    const float roll=1.f-.045f*std::cos(1.57079633f*a.distance);
    // A full basket, a slick quay and snow shorten the stride. A person
    // hurries a little on their return, but is still limited at corners.
    if (a.pose.activity==Carrying) pace_factor*=.88f;
    if (w.forecast.weather==Weather::Rain) pace_factor*=a.errand ? .95f : 1.055f;
    if (GetSeason(w.clock.day)==Season::Winter) pace_factor*=.93f;
    const float cruise=(shore ? 17.f : std::min(16.8f,pace(n.id)*roll*pace_factor));
    const float target=greeting ? 0.f : std::min(cruise,std::sqrt(66.f*std::max(0.f,a.remaining)));
    const float accel=(n.id==NpcId::Po || n.id==NpcId::Chen) ? 27.f : 39.f;
    const float old=a.speed;
    a.speed+=std::clamp(target-a.speed,-49.f*seconds,accel*seconds);
    const float travel=seconds*(old+a.speed)*.5f;
    float budget=travel;
    if (budget<=.00001f) return;
    const Vec2 prior_offset=a.feet-a.guide;
    while (budget>.00001f && a.next<a.route.size()) {
      const Vec2 dest=a.route[a.next];
      const float d=Dist(a.guide,dest);
      const float spent=std::min(d,budget);
      a.guide=d<=budget ? dest : a.guide+(dest-a.guide)*(spent/d);
      a.remaining=std::max(0.f,a.remaining-spent);
      if (d>budget) break;
      ++a.next;
      budget-=spent;
    }
    // Limit correction as well as travel. The line test is authoritative
    // when another walker or shore edge leaves no room for a passing step.
    const auto approach=[](Vec2 p,Vec2 t,float amount) {
      const float d=Dist(p,t);
      return d<=amount ? t : p+(t-p)*(amount/d);
    };
    const float cap=seconds*17.f;
    // Lateral acceleration is limited too: a change of right of way
    // should look like shifting weight, not a sudden sideways shove.
    const Vec2 desired=approach({},(offset-prior_offset)*7.5f,std::min(10.f,a.speed*.85f));
    a.slide=approach(a.slide,desired,seconds*62.f);
    const Vec2 correction=approach({},a.slide,1.2f*a.speed)*seconds;
    Vec2 next=approach(a.feet,a.guide+prior_offset+correction,cap);
    if (a.next==a.route.size()) next=approach(a.feet,a.guide,travel);
    if (!clear(w,a.feet,next)) {
      a.slide={};
      const Vec2 parallel=approach(a.feet,a.guide+prior_offset,cap);
      next=clear(w,a.feet,parallel) ? parallel : approach(a.feet,a.guide,cap);
    }
    if (!clear(w,a.feet,next)) { depart(a); a.speed=0.f; a.retry=.15f; return; }
    // The upper strand is a busy shortcut at the lantern festival too.
    // Only waves close enough to force a retreat take precedence.
    if (!shore || a.feet.y>GeometryWaterline(w.layoutId,w.WaterlineY(),a.feet.x,w.seed)+5.f)
      next=pass_on_foot(w,actors_,a,next,false,ahead(a,6.f)-a.feet);
    const float d=Dist(next,a.feet);
    a.feet=next;
    a.distance+=d;
    if (a.next==a.route.size()) {
      if (Dist(a.feet,a.guide)>.0001f) {
        a.remaining=Dist(a.feet,a.guide);
        a.slide={};
        a.guide=a.feet;
        --a.next;
      } else rest(w,n,a);
    }
  }

 public:
  // Keep the same neighbours on their rounds while the player is indoors.
  // World::ExitInterior rebuilds schedule positions; restore the live feet
  // before the very first outside snapshot, not one tick later.
  void resume(World& w) const {
    if (w.scene!=Scene::Overworld || w.layoutId!=LayoutId::Coastal || w.AbsDay()!=day_ ||
        w.clock.minute<minute_ || w.clock.minute>minute_+2.f) return;
    for (auto& n:w.npcs) {
      const size_t id=static_cast<size_t>(n.id);
      if (id>=actors_.size() || !actors_[id].seen || n.pos.x<0.f || n.pos.y<0.f) continue;
      if (open(w,actors_[id].feet)) n.pos=actors_[id].feet;
    }
  }

  // Clerks are drawn at their place of work only when their actual schedule
  // places them there. A festival, a storm, or a visit to the player's shop
  // takes priority. The indoor interaction remains the existing service.
  static int counter_staff(const World& w) {
    if (w.layoutId!=LayoutId::Coastal) return -1;
    NpcId who;
    switch (w.scene) {
      case Scene::Smith: who=NpcId::SmithNpc; break;
      case Scene::Saloon: who=NpcId::Inn; break;
      case Scene::Joja: who=NpcId::JojaClerk; break;
      default: return -1;
    }
    for (const auto& n:w.npcs) {
      if (n.id!=who || n.visitingShop) continue;
      for (const auto& a:Geometry(w.layoutId).npcAnchors) {
        if (a.npc==who && !a.home && Dist(n.pos,a.pos)<.01f) return int(who);
      }
    }
    return -1;
  }

  Intent intent(NpcId id, Scene scene=Scene::Overworld) const {
    const auto index=static_cast<size_t>(id);
    if (scene==Scene::Shop && index<visitors_.size() && visitors_[index].seen) return visitors_[index].pose;
    if (scene!=Scene::Overworld) return {};
    if (index<actors_.size() && actors_[index].seen) return actors_[index].pose;
    return {};
  }

  bool finished_visit(NpcId id) const {
    const auto i=static_cast<size_t>(id);
    return i<visitors_.size() && visitors_[i].left;
  }

  template<class Visible>
  void cross_door(World& w,Visible visible,bool loading=false) {
    if (w.layoutId!=LayoutId::Coastal) return;
    customers(w,0.f,visible,true,loading);
    if (w.scene==Scene::Shop || loading) {
      day_=w.AbsDay();
      minute_=w.clock.minute;
    }
    // A save can land immediately before a schedule change. Keep the
    // actual feet ready for the first tick even if Core updates that minute.
    if (loading && w.scene==Scene::Overworld) {
      for (size_t i=0;i<w.npcs.size();++i) {
        const auto& n=w.npcs[i];
        const auto id=static_cast<size_t>(n.id);
        if (id>=actors_.size() || !visible(int(i)) || !open(w,n.pos)) continue;
        Actor& a=actors_[id];
        a.feet=a.guide=a.post=n.pos;
        a.wait=.4f+float((id*19+8)%23)*.31f;
        a.seen=true;
      }
    }
  }

  void reset() {
    visitors_={};
    actors_={};
    day_=-1;
    minute_=-1;
  }

  template<class Visible>
  void step(World& w,float seconds,Visible visible) {
    const bool outside=w.scene==Scene::Overworld;
    if (w.layoutId!=LayoutId::Coastal) {
      if (day_!=-1) reset();
      return;
    }
    if (day_!=w.AbsDay() || w.clock.minute<minute_ || w.clock.minute>minute_+2.f) reset();
    if (!outside && day_<0 && w.scene!=Scene::Shop) return;
    if (w.shopOpenToday || w.scene==Scene::Shop) customers(w,seconds,visible,day_<0,false);
    day_=w.AbsDay();
    minute_=w.clock.minute;
    if (streets_.empty()) build(w);
    for (size_t i=0;i<w.npcs.size();++i) {
      auto& n=w.npcs[i];
      const auto id=static_cast<size_t>(n.id);
      if (id>=actors_.size()) continue;
      Actor& a=actors_[id];
      if (outside) {
        if (!visible(int(i))) { a.seen=false; continue; }
      } else {
        // Indoor visitors use their own feet. Keep the other neighbours
        // on their walks in case we return to the street a moment later.
        if (visible(int(i)) || n.pos.x<0.f || n.pos.y<0.f) a.seen=false;
        if (!a.seen) continue;
      }
      if (!a.seen) {
        a=Actor{};
        a.seen=true;
        a.post=n.pos;
        a.feet=a.guide=n.pos;
        a.wait=.4f+float((id*19+8)%23)*.31f;
        if (n.id==NpcId::Qiang) a.wait=.05f;
        if (n.id==NpcId::Ji) a.wait=.9f;
        if (n.id==NpcId::Zhou) a.wait=1.85f;
      } else if (Dist(n.pos,a.feet)>.001f && Dist(n.pos,a.post)>.001f) {
        a.post=n.pos;
        depart(a);
      }
      advance(w,n,a,seconds);
      if (outside) n.pos=a.feet;
    }
    if (outside) neighbours(w);
  }
};
} // namespace tide
