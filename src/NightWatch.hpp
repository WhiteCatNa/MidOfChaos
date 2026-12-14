#pragma once

#include "World.hpp"

#include <array>
#include <cmath>
#include <cstdint>

// Dike telescope. Persistent discoveries use the same four flags and rewards
// as an overnight sighting. No new save data or change to the calendar RNG.
namespace tide::night {

enum class Bearing : int { Pine, Beacon, Sail, Twins, Moon, Bell, Roof, Vane, Count };
struct Hint { Bearing where; const char* line; };
struct Page {
  int secret;
  Flag2 flag;
  int achievement;
  Hint clues[3];
};

// First appearances follow the seasons. Earlier entries remain available.
inline constexpr std::array<Page,4> pages{{
  {1,Flag2::EventUfo,43,{
    {Bearing::Beacon,"白塔顶上，有一只眼睛整夜都在眨。"},
    {Bearing::Bell,"顺着光找，水上有个戴红帽的小铃铛。"},
    {Bearing::Twins,"天上两颗挨得很近的星，中间好像多了一点光。"}}},
  {3,Flag2::EventMeteor,41,{
    {Bearing::Sail,"船上那块白布，风一吹，肚皮就鼓了起来。"},
    {Bearing::Moon,"海上铺了一条银白的路，往上找找铺路的人。"},
    {Bearing::Roof,"红瓦上排着两扇天窗，刚才有一扇亮了一下。"}}},
  {2,Flag2::EventWitch,42,{
    {Bearing::Vane,"最高处有一条鱼，天天迎着风，却没下过水。"},
    {Bearing::Pine,"堤头的老树，枝条都被风吹向了同一边。"},
    {Bearing::Moon,"是谁把天上那盏圆灯遮住了一角？"}}},
  {4,Flag2::EventOwl,44,{
    {Bearing::Bell,"潮水一来，海面那个红帽子就轻轻响一声。"},
    {Bearing::Beacon,"海岸上有一座白塔，把光送到远处的船上。"},
    {Bearing::Pine,"老松树下那块石头，刚才是不是转了转脑袋？"}}}
}};

inline constexpr int afterDusk = 19 * 60;

inline bool Recorded(const World& w, const Page& p) {
  // Some earlier saves have just a flag or the associated achievement.
  return HasFlag2(w.flags2,p.flag) || (w.achBits & (1ull << p.achievement)) ||
         (p.flag==Flag2::EventOwl && HasFlag(w.flags,Flag::SecretOwl));
}

inline bool AtTelescope(const World& w) {
  return w.scene==Scene::Overworld && w.sitting && !w.inBoat &&
         w.Query(w.player).kind==InteractKind::SitDike;
}

inline bool Tonight(const World& w) {
  return std::isfinite(w.clock.minute) && w.clock.minute>=afterDusk && w.clock.minute<kMinutesPerDay;
}

inline bool InSeason(const World& w, int page) {
  return page>=0 && page<int(pages.size()) && w.AbsDay()>=page*kDaysPerSeason;
}

inline bool Ready(const World& w,int page) {
  return InSeason(w,page) && Tonight(w) && AtTelescope(w) && !Recorded(w,pages[page]);
}

enum class Result { Stale, Wrong, Found, Finished };

struct Session {
  // Per-visit progress is discarded when the player leaves, sleeps, loads,
  // loses focus or starts another activity. The client never chooses an event id.
  int64_t token = 0;
  int day = -1;
  int page = -1;
  int next = 0;

  void close() { *this=Session{}; }
  bool open(const World& w,int64_t fresh,int64_t index) {
    if(fresh<=0 || index<0 || index>=int64_t(pages.size()) || !Ready(w,int(index)))return false;
    next=0;
    token=fresh;
    day=w.AbsDay();
    page=int(index);
    return true;
  }

  Result look(World& w,int64_t request,int64_t step,int64_t target) {
    if(token<=0 || token!=request || step!=next || step<0 || step>=3 ||
       target<0 || target>=int(Bearing::Count))return Result::Stale;
    if(day!=w.AbsDay() || !Ready(w,page)){
      close();
      return Result::Stale;
    }
    const auto& route=pages[page];
    if(int(route.clues[next].where)!=target)return Result::Wrong;
    if(++next<3)return Result::Found;
    const int event=route.secret;
    close();
    w.TriggerSecret(event);
    return Result::Finished;
  }
};

} // namespace tide::night
