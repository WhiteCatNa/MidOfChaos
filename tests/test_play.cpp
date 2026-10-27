// Play through every existing loop by walking (not teleporting) and acting.
// Prints BUG / WARN / OK. Exit 1 if any BUG.

#include "World.hpp"
#include "test_paths.hpp"

#include <algorithm>
#include <climits>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <queue>
#include <string>
#include <vector>

using namespace tide;

namespace {

int gBugs = 0;
int gWarns = 0;
int gOk = 0;
uint64_t gSeed = 1;
bool gQuiet = false;

void Bug(const char* id, const char* detail) {
  std::printf("BUG  %s\n     %s\n", id, detail);
  ++gBugs;
}
void Warn(const char* id, const char* detail) {
  std::printf("WARN %s\n     %s\n", id, detail);
  ++gWarns;
}
void Ok(const char* id, const char* detail) {
  if (!gQuiet) std::printf("OK   %s  %s\n", id, detail);
  ++gOk;
}

constexpr float kCell = 8.f;

int CellX(float x) { return int(std::floor(x / kCell)); }
int CellY(float y) { return int(std::floor(y / kCell)); }
Vec2 CellPos(int cx, int cy) { return {(float(cx) + 0.5f) * kCell, (float(cy) + 0.5f) * kCell}; }

bool WalkTo(World& w, Vec2 goal, float arrive) {
  if (Dist(w.player, goal) <= arrive) {
    if (w.CanWalk(goal)) w.player = goal;
    return Dist(w.player, goal) <= arrive + 2.f;
  }
  const int W = int(kWorldW / kCell) + 2;
  const int H = int(kWorldH / kCell) + 2;
  const int N = W * H;
  const int sx = CellX(w.player.x), sy = CellY(w.player.y);
  int gx = CellX(goal.x), gy = CellY(goal.y);
  if (!w.CanWalk(CellPos(gx, gy))) {
    float best = 1e9f;
    int bx = gx, by = gy;
    for (int dy = -3; dy <= 3; ++dy)
      for (int dx = -3; dx <= 3; ++dx) {
        const Vec2 p = CellPos(gx + dx, gy + dy);
        if (!w.CanWalk(p)) continue;
        const float d = Dist(p, goal);
        if (d < best) {
          best = d;
          bx = gx + dx;
          by = gy + dy;
        }
      }
    gx = bx;
    gy = by;
  }
  if (sx < 0 || sy < 0 || sx >= W || sy >= H) return false;
  if (gx < 0 || gy < 0 || gx >= W || gy >= H) return false;
  if (sx == gx && sy == gy) {
    w.player = CellPos(gx, gy);
    if (w.CanWalk(goal) && Dist(w.player, goal) <= arrive + kCell) w.player = goal;
    return Dist(w.player, goal) <= arrive + kCell;
  }
  auto idx = [&](int x, int y) { return y * W + x; };
  static thread_local std::vector<int> prev;
  static thread_local std::vector<int> seen;
  static thread_local std::vector<int> qbuf;
  static thread_local std::vector<int> path;
  static thread_local int curGen = 1;
  if ((int)prev.size() != N) {
    prev.assign(N, -2);
    seen.assign(N, 0);
    qbuf.resize(N);
    path.reserve(N);
  }
  if (curGen == INT_MAX) {
    std::fill(seen.begin(), seen.end(), 0);
    curGen = 1;
  }
  const int gen = ++curGen;
  const int sIdx = idx(sx, sy);
  const int gIdx = idx(gx, gy);
  int qhead = 0, qtail = 0;
  qbuf[qtail++] = sIdx;
  seen[size_t(sIdx)] = gen;
  prev[size_t(sIdx)] = -1;
  const int dirs[8][2] = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}, {1, 1}, {1, -1}, {-1, 1}, {-1, -1}};
  int found = -1;
  while (qhead < qtail) {
    const int cur = qbuf[qhead++];
    if (cur == gIdx) {
      found = cur;
      break;
    }
    const int cx = cur % W, cy = cur / W;
    for (auto& d : dirs) {
      const int nx = cx + d[0], ny = cy + d[1];
      if (nx < 0 || ny < 0 || nx >= W || ny >= H) continue;
      const int nIdx = idx(nx, ny);
      if (seen[size_t(nIdx)] == gen) continue;
      if (!w.CanWalk(CellPos(nx, ny))) continue;
      seen[size_t(nIdx)] = gen;
      prev[size_t(nIdx)] = cur;
      if (nIdx == gIdx) {
        found = nIdx;
        qhead = qtail;
        break;
      }
      qbuf[qtail++] = nIdx;
    }
  }
  if (found < 0) return false;
  path.clear();
  for (int c = found; c >= 0; c = prev[size_t(c)]) {
    path.push_back(c);
    if (c == sIdx) break;
  }
  std::reverse(path.begin(), path.end());
  for (int c : path) w.player = CellPos(c % W, c / W);
  if (w.CanWalk(goal) && Dist(w.player, goal) <= arrive + kCell) w.player = goal;
  return Dist(w.player, goal) <= arrive + kCell;
}

void WaitLow(World& w) {
  for (int n = 0; n < 6 && !w.tide.flatsWalkable; ++n) {
    float wait = w.tide.minutesToNextLow + 12.f;
    int add = 0;
    float m = w.clock.minute + wait;
    while (m >= kMinutesPerDay) {
      m -= kMinutesPerDay;
      add++;
    }
    w.AdvanceTo(m, add);
  }
}

void WaitHigh(World& w) {
  float wait = w.tide.minutesToNextHigh + 8.f;
  int add = 0;
  float m = w.clock.minute + wait;
  while (m >= kMinutesPerDay) {
    m -= kMinutesPerDay;
    add++;
  }
  w.AdvanceTo(m, add);
}

std::string KindName(InteractKind k) {
  switch (k) {
    case InteractKind::None: return "None";
    case InteractKind::Npc: return "Npc";
    case InteractKind::Plot: return "Plot";
    case InteractKind::Rock: return "Rock";
    case InteractKind::Bubble: return "Bubble";
    case InteractKind::Drift: return "Drift";
    case InteractKind::Bed: return "Bed";
    case InteractKind::Stove: return "Stove";
    case InteractKind::Journal: return "Journal";
    case InteractKind::SitDike: return "SitDike";
    case InteractKind::ShellBed: return "ShellBed";
    case InteractKind::Sand: return "Sand";
    case InteractKind::Boat: return "Boat";
    case InteractKind::ShopCounter: return "ShopCounter";
    case InteractKind::StrangePlant: return "StrangePlant";
    case InteractKind::Bird: return "Bird";
    case InteractKind::Farm: return "Farm";
    case InteractKind::QuestBoard: return "QuestBoard";
    case InteractKind::DoorHome: return "DoorHome";
    case InteractKind::DoorShop: return "DoorShop";
    case InteractKind::DoorOut: return "DoorOut";
    case InteractKind::ShippingBin: return "ShippingBin";
    case InteractKind::FestivalStall: return "FestivalStall";
    case InteractKind::DoorHutch: return "DoorHutch";
    case InteractKind::HutchPen: return "HutchPen";
    case InteractKind::DoorCellar: return "DoorCellar";
    case InteractKind::Cask: return "Cask";
    case InteractKind::Hive: return "Hive";
    case InteractKind::GrandpaShrine: return "GrandpaShrine";
    default: return "?";
  }
}

bool PlayKind(World& w, Vec2 at, InteractKind want, const char* id, float arrive = 10.f) {
  if (!WalkTo(w, at, arrive)) {
    char buf[192];
    std::snprintf(buf, sizeof(buf), "走不到 (%.0f,%.0f) 目标 %s", double(at.x), double(at.y), id);
    Bug(id, buf);
    return false;
  }
  const auto it = w.Query(w.player);
  if (it.kind != want) {
    char buf[192];
    std::snprintf(buf, sizeof(buf), "走到 (%.0f,%.0f) Query=%s 期望 %s", double(w.player.x),
                  double(w.player.y), KindName(it.kind).c_str(), KindName(want).c_str());
    Bug(id, buf);
    return false;
  }
  const std::string r = w.Act(it, nullptr);
  if (r.empty()) {
    Bug(id, "Act 返回空字符串");
    return false;
  }
  Ok(id, r.c_str());
  return true;
}

Vec2 NpcPos(const World& w, NpcId id) {
  for (const auto& n : w.npcs)
    if (n.id == id) return n.pos;
  return {-999, -999};
}

}  // namespace

int main(int argc, char** argv) {
  for (int i = 1; i < argc; ++i) {
    if (std::strcmp(argv[i], "-q") == 0 || std::strcmp(argv[i], "--quiet") == 0)
      gQuiet = true;
    else
      gSeed = std::strtoull(argv[i], nullptr, 10);
  }
  if (gSeed == 0) gSeed = 1;
  std::printf("=== playthrough seed=%llu ===\n", (unsigned long long)gSeed);

  {
    World w;
    w.Init(gSeed);
    if (!WalkTo(w, ShopRect().pos, 8.f)) Bug("walk-shop", "开局走不到渔具铺");
    else if (w.Query(w.player).kind != InteractKind::DoorShop)
      Bug("query-shop", "铺子门口 Query 不是 DoorShop");
    else {
      w.Act(w.Query(w.player), nullptr);
      if (w.scene != Scene::Shop) Bug("enter-shop", "E 没能进屋");
      else {
        Ok("enter-shop", "进了渔具铺");
        if (w.Query(w.player).kind != InteractKind::DoorOut)
          Bug("spawn-doorout", "进屋出生点 Query 不是出门");
        else
          Ok("spawn-doorout", "出生点就能出门");
        if (!PlayKind(w, InteriorCounter().pos, InteractKind::ShopCounter, "shop-counter", 8.f)) {
        } else if (!w.shopOpenToday)
          Bug("shop-open", "柜台 Act 后 shopOpenToday 仍为假");
        if (!PlayKind(w, InteriorDoor().pos, InteractKind::DoorOut, "shop-exit", 8.f) ||
            w.scene != Scene::Overworld)
          Bug("shop-exit-scene", "铺子出门后不在户外");
        else {
          const auto back = w.Query(w.player);
          if (back.kind == InteractKind::DoorShop)
            Bug("shop-reenter", "刚出门仍站在进门范围内，再按 E 会立刻又进去");
          else
            Ok("shop-reenter", "出门后不在进门圈内");
        }
      }
    }
  }

  {
    World w;
    w.Init(gSeed);
    if (!PlayKind(w, HomeRect().pos, InteractKind::DoorHome, "enter-home", 8.f) ||
        w.scene != Scene::Home) {
    } else {
      PlayKind(w, InteriorBed().pos, InteractKind::Bed, "home-bed", 8.f);
      PlayKind(w, InteriorStove().pos, InteractKind::Stove, "home-stove", 8.f);
      PlayKind(w, InteriorJournal().pos, InteractKind::Journal, "home-journal", 8.f);
      if (PlayKind(w, InteriorDoor().pos, InteractKind::DoorOut, "home-exit", 8.f) &&
          w.scene == Scene::Overworld) {
        if (w.Query(w.player).kind == InteractKind::DoorHome)
          Bug("home-reenter", "刚出小屋仍站在进门范围内，再按 E 会立刻又进去");
        else
          Ok("home-reenter", "出门后不在进门圈内");
      }
    }
  }

  {
    World w;
    w.Init(gSeed);
    PlayKind(w, DikeSit().pos, InteractKind::SitDike, "sit-dike", 8.f);
    PlayKind(w, QuestBoardPlace().pos, InteractKind::QuestBoard, "quest-board", 8.f);
    PlayKind(w, ShippingBinPlace().pos, InteractKind::ShippingBin, "shipping-bin", 8.f);
    PlayKind(w, FarmCellPos(1, 1), InteractKind::Farm, "farm-till", 6.f);
    PlayKind(w, FarmCellPos(1, 1), InteractKind::Farm, "farm-plant", 6.f);
    PlayKind(w, FarmCellPos(1, 1), InteractKind::Farm, "farm-water", 6.f);
    PlayKind(w, MineEntrance().pos, InteractKind::DoorMine, "enter-mine", 10.f);
    if (w.scene == Scene::Mine) {
      if (!w.mineRocks.empty())
        PlayKind(w, w.mineRocks[0].pos, InteractKind::MineRock, "mine-rock", 10.f);
      PlayKind(w, InteriorLadder().pos, InteractKind::MineLadder, "mine-ladder", 10.f);
      PlayKind(w, InteriorDoor().pos, InteractKind::DoorOut, "mine-exit", 10.f);
    }
  }

  {
    World w;
    w.Init(gSeed);
    PlayKind(w, CoopRect().pos, InteractKind::DoorCoop, "enter-coop", 10.f);
    if (w.scene == Scene::Coop && !w.coopAnimals.empty())
      PlayKind(w, w.coopAnimals[0].pos, InteractKind::Animal, "coop-egg", 10.f);
    if (w.scene == Scene::Coop)
      PlayKind(w, InteriorDoor().pos, InteractKind::DoorOut, "coop-exit", 10.f);
    PlayKind(w, BarnRect().pos, InteractKind::DoorBarn, "enter-barn", 10.f);
    if (w.scene == Scene::Barn && !w.barnAnimals.empty())
      PlayKind(w, w.barnAnimals[0].pos, InteractKind::Animal, "barn-milk", 10.f);
    if (w.scene == Scene::Barn)
      PlayKind(w, InteriorDoor().pos, InteractKind::DoorOut, "barn-exit", 10.f);
    SetFlag(w.flags, Flag::HasHutch);
    PlayKind(w, HutchRect().pos, InteractKind::DoorHutch, "enter-hutch", 10.f);
    if (w.scene == Scene::Hutch) {
      PlayKind(w, InteriorHutchPen().pos, InteractKind::HutchPen, "hutch-pen", 10.f);
      PlayKind(w, InteriorDoor().pos, InteractKind::DoorOut, "hutch-exit", 10.f);
    }
    PlayKind(w, FishSpotPlace().pos, InteractKind::FishSpot, "fish-spot", 10.f);
    PlayKind(w, HallRect().pos, InteractKind::DoorHall, "enter-hall", 10.f);
    if (w.scene == Scene::Hall) {
      w.inv[0] = {ItemId::Clam, 1, w.AbsDay()};
      w.hotbarSel = 0;
      PlayKind(w, InteriorBundle().pos, InteractKind::BundleBoard, "bundle-board", 10.f);
      PlayKind(w, InteriorDoor().pos, InteractKind::DoorOut, "hall-exit", 10.f);
    }
    PlayKind(w, HomeRect().pos, InteractKind::DoorHome, "home-craft-enter", 8.f);
    if (w.scene == Scene::Home) {
      PlayKind(w, InteriorCraft().pos, InteractKind::Craft, "craft-bench", 8.f);
      PlayKind(w, InteriorChest().pos, InteractKind::Chest, "home-chest", 8.f);
      PlayKind(w, InteriorPet().pos, InteractKind::Pet, "pet", 8.f);
      PlayKind(w, InteriorDoor().pos, InteractKind::DoorOut, "home-craft-exit", 8.f);
    }
  }

  {
    World w;
    w.Init(gSeed);
    WaitLow(w);
    if (!w.tide.flatsWalkable) Bug("wait-low", "等潮后 flatsWalkable 仍为假");
    else Ok("wait-low", TideHint(w.tide));
    if (!WalkTo(w, {200.f, 130.f}, 10.f)) Bug("walk-flats", "退潮后走不进滩涂");
    else Ok("walk-flats", "退潮后能下滩");
    if (!w.plots.empty()) PlayKind(w, w.plots[0].pos, InteractKind::Plot, "plot-clam", 8.f);
    if (!w.rocks.empty()) PlayKind(w, w.rocks[0].pos, InteractKind::Rock, "rock-flip", 8.f);
    {
      bool dug = false;
      for (int dy = 0; dy <= 48 && !dug; dy += 8) {
        for (int dx = -48; dx <= 48 && !dug; dx += 8) {
          const Vec2 p{450.f + float(dx), 140.f + float(dy)};
          if (!w.CanWalk(p)) continue;
          if (!WalkTo(w, p, 8.f)) continue;
          if (w.Query(w.player).kind == InteractKind::Sand) {
            dug = PlayKind(w, w.player, InteractKind::Sand, "sand-dig", 8.f);
          }
        }
      }
      if (!dug) Bug("sand-dig", "退潮后找不到可挖的沙地（不是泡泡或桩）");
    }
    w.drift.clear();
    w.drift.push_back(DriftBit{{210.f, 176.f}, ItemId::Plank, false});
    PlayKind(w, {210.f, 176.f}, InteractKind::Drift, "drift-pick", 8.f);
  }

  {
    World w;
    w.Init(gSeed);
    WaitLow(w);
    if (!WalkTo(w, {88.f, 76.f}, 10.f))
      Ok("deep-no-boat", "没船走不进深水（预期）");
    else
      Bug("deep-no-boat", "没船却走进了蟹笼坐标");
    const auto deep = w.Query({88.f, 76.f});
    if (deep.kind == InteractKind::Plot) Bug("deep-query-no-boat", "没船时深水桩仍可 Query");
  }

  {
    World w;
    w.Init(gSeed);
    const Vec2 chen = NpcPos(w, NpcId::Chen);
    if (chen.x < 0) Bug("npc-chen", "老陈不在图上");
    else PlayKind(w, chen, InteractKind::Npc, "talk-chen", 8.f);
    std::vector<Line> g;
    if (!w.TryGift(NpcId::Chen, &g)) Bug("gift-chen", "开局有米酒却赠送失败");
    else Ok("gift-chen", g.empty() ? "gift" : g[0].text);
  }

  {
    World w;
    w.Init(gSeed);
    for (auto& n : w.npcs)
      if (n.id == NpcId::Qiang) n.relation = 20;
    w.AddItem(ItemId::Driftwood, 1, w.AbsDay());
    std::vector<Line> g;
    if (!w.TryGift(NpcId::Qiang, &g)) Bug("gift-qiang", "浮木赠阿强失败");
    w.AdvanceTo(6 * 60.f, 1);
    if (!w.hasBoat) Bug("boat-unlock", "过夜后没有小船");
    else {
      Ok("boat-unlock", "过夜后有船");
      if (!w.CanWalk(BoatDock().pos))
        Bug("boat-dock-flooded", "满潮时泊船点在水下，有船也走过去上不了");
      WaitLow(w);
      if (!PlayKind(w, BoatDock().pos, InteractKind::Boat, "boat-board", 10.f)) {
      } else if (!w.inBoat)
        Bug("boat-in", "上船后 inBoat 为假");
      else {
        if (!WalkTo(w, {88.f, 76.f}, 10.f)) Bug("walk-deep", "坐船走不到蟹笼");
        else {
          Ok("walk-deep", "坐船能到深水");
          PlayKind(w, {88.f, 76.f}, InteractKind::Plot, "plot-crab", 10.f);
        }
        if (!WalkTo(w, {70.f, 80.f}, 10.f)) Bug("boat-dock", "下船前走不开蟹笼");
        else PlayKind(w, w.player, InteractKind::Boat, "boat-dock", 14.f);
      }
    }
  }

  {
    World w;
    w.Init(gSeed);
    SetFlag(w.flags, Flag::PoToldShellBed);
    WaitLow(w);
    PlayKind(w, ShellBed().pos, InteractKind::ShellBed, "shell-bed", 10.f);
    w.AddItem(ItemId::SeedVial, 1, w.AbsDay());
    PlayKind(w, StrangePlantSpot().pos, InteractKind::StrangePlant, "strange-plant", 8.f);
    w.birdDaysLeft = 2;
    PlayKind(w, {148.f, 228.f}, InteractKind::Bird, "bird", 8.f);
    w.bubbles.push_back(Bubble{{410.f, 130.f}, false});
    if (w.tide.flatsWalkable) PlayKind(w, {410.f, 130.f}, InteractKind::Bubble, "bubble", 8.f);
  }

  {
    World w;
    w.Init(gSeed);
    w.clock.day = 71;
    w.clock.minute = 18 * 60.f;
    w.tide = ComputeTide(w.clock, Weather::Clear);
    if (!PlayKind(w, FestivalStallPlace().pos, InteractKind::FestivalStall, "festival", 8.f)) {
    } else if (w.CountItem(ItemId::Keepsake) < 1)
      Bug("festival-keepsake", "灯会摊 Act 后没有红线");
  }

  {
    World w;
    w.Init(gSeed);
    std::string msg;
    if (!w.TryAcceptQuest(0, &msg)) Bug("quest-accept", msg.c_str());
    w.AddItem(ItemId::Clam, 3, w.AbsDay());
    if (!w.TryTurnInQuest(0, &msg)) Bug("quest-turnin", msg.c_str());
    else Ok("quest-turnin", msg.c_str());
    int n = 0;
    const Recipe* rs = Recipes(&n);
    int tea = -1, boil = -1;
    for (int i = 0; i < n; ++i) {
      if (rs[i].result == ItemId::Tea) tea = i;
      if (rs[i].result == ItemId::BoiledClam && rs[i].need[0] == ItemId::Clam) boil = i;
    }
    if (tea >= 0 && w.TryCook(tea, &msg)) Ok("cook-tea", msg.c_str());
    else Bug("cook-tea", msg.c_str());
    w.AddItem(ItemId::Clam, 8, w.AbsDay());
    if (boil >= 0 && w.TryCook(boil, &msg)) Ok("cook-boil", msg.c_str());
    else Bug("cook-boil", msg.empty() ? "煮蛤失败" : msg.c_str());
  }

  {
    World w;
    w.Init(gSeed);
    int wineIdx = -1, n = 0;
    const Recipe* rs = Recipes(&n);
    for (int i = 0; i < n; ++i)
      if (rs[i].result == ItemId::RiceWine) wineIdx = i;
    std::string msg;
    int okCook = 0;
    for (int i = 0; i < 8; ++i)
      if (w.TryCook(wineIdx, &msg)) okCook++;
    w.AdvanceTo(6 * 60.f, kDaysPerSeason);
    const bool again = w.TryCook(wineIdx, &msg);
    if (okCook <= kWineJarCharges && !again)
      Bug("wine-never-refill", "米酒坛子用尽后过季也不再补充，温酒永久锁死");
    else if (again)
      Ok("wine-refill", "换季后面坛子又满了");
  }

  {
    World w;
    w.Init(gSeed);
    const auto restQ = w.Query(SaloonRect().pos);
    if (restQ.kind == InteractKind::DoorSaloon)
      Ok("restaurant-door", "餐厅能进（酒柜）");
    else if (restQ.kind == InteractKind::Npc)
      Ok("restaurant-talk", "餐厅门口能跟人说话");
    else if (restQ.kind == InteractKind::None)
      Warn("no-door-restaurant", "阿珍不在时餐厅门口没有互动");
    (void)w.Query(BoatyardRect().pos);
    (void)w.Query(LabRect().pos);
  }

  {
    World w;
    w.Init(gSeed);
    if (HasFlag(w.flags, Flag::FirstHighTide))
      Ok("tide-journal-start", "开局满潮已解锁手账潮汐页");
    else
      Warn("tide-journal-start", "开局已是满潮，但 FirstHighTide 要等下一次涨潮边才置位，手账「潮汐」页暂时锁着");
    WaitHigh(w);
    if (!HasFlag(w.flags, Flag::FirstHighTide))
      Bug("tide-journal", "等到满潮边后 FirstHighTide 仍未置位");
    else
      Ok("tide-journal", "满潮边解锁手账潮汐页");
  }

  {
    int pn = 0;
    const JournalPage* pages = JournalPages(&pn);
    bool d2 = false, d3 = false;
    for (int i = 0; i < pn; ++i) {
      if (pages[i].unlock == Flag::Diary2) d2 = true;
      if (pages[i].unlock == Flag::Diary3) d3 = true;
    }
    if (!d2) Warn("diary2-no-page", "Diary2 旗会立，但手账没有对应页");
    if (!d3) Warn("diary3-no-page", "Diary3 旗会立，但手账没有对应页");
  }

  {
    World w;
    w.Init(gSeed);
    for (int id = 0; id < (int)NpcId::COUNT; ++id) {
      const auto nid = static_cast<NpcId>(id);
      if (!NpcInTown(nid, GetSeason(w.clock.day))) continue;
      const auto lines = w.Talk(nid, false);
      if (lines.empty()) {
        char buf[96];
        std::snprintf(buf, sizeof(buf), "%s 对话行数为 0，面板会闪一下就关", NpcName(nid));
        Bug("empty-talk", buf);
      }
    }
    Ok("talk-all-in-town", "在镇 NPC 都有台词");
  }

  {
    World w;
    w.Init(gSeed);
    w.clock.minute = 8 * 60.f;
    w.shopOpenToday = true;
    w.tide = ComputeTide(w.clock, w.forecast.weather);
    w.Tick(1.f, true, 1.f);
    bool vis = false;
    for (const auto& n : w.npcs)
      if (n.visitingShop) vis = true;
    if (!vis) Warn("shop-visitor", "开门营业一分钟后没有客人（随机，可能这次没抽中）");
    else Ok("shop-visitor", "有客人进铺");
  }

  {
    World w;
    w.Init(gSeed);
    for (auto& n : w.npcs)
      if (n.id == NpcId::Zhen) n.relation = kMarryHearts * kRelationPerHeart;
    std::string msg;
    w.AddItem(ItemId::Keepsake, 1, w.AbsDay());
    if (!w.TryMarry(NpcId::Zhen, &msg)) Bug("marry", msg.c_str());
    else Ok("marry", msg.c_str());
  }

  {
    World w;
    w.Init(gSeed);
    w.EnterScene(Scene::Home);
    const std::string path = tide_test::SavePath("play_slot");
    if (!w.Save(path)) Bug("save", "Save 失败");
    else {
      World w2;
      if (!w2.Load(path)) Bug("load", "Load 失败");
      else if (w2.scene != Scene::Home)
        Bug("save-scene", "屋里存档读回来不在屋里");
      else
        Ok("save-load-home", "屋里场景能存读");
    }
  }

  {
    World w;
    w.Init(gSeed);
    WaitLow(w);
    WalkTo(w, w.plots.empty() ? Vec2{200, 130} : w.plots[0].pos, 8.f);
    w.stamina = 0;
    const auto it = w.Query(w.player);
    if (it.kind == InteractKind::Plot) {
      const std::string r = w.Act(it, nullptr);
      if (r.find("力气") == std::string::npos && w.plots[it.index].occupied)
        Bug("stamina-gate", "没力气仍种上了蛤苗");
      else
        Ok("stamina-gate", r.c_str());
    }
    w.player = InteriorBed().pos;
    w.EnterScene(Scene::Home);
    w.player = InteriorBed().pos;
    if (w.Act(w.Query(w.player), nullptr) != "sleep") Bug("sleep-act", "床 Act 不是 sleep");
    else {
      w.AdvanceTo(5 * 60.f + 30.f, w.clock.minute > 5 * 60 + 30 ? 1 : 0);
      w.RestoreStamina();
      if (w.stamina < kStaminaMax - 1.f) Bug("sleep-stamina", "睡醒力气没回满");
      else Ok("sleep-stamina", "睡醒力气回满");
    }
  }

  {
    World w;
    w.Init(gSeed);
    WaitLow(w);
    const Place hive = w.PlayPlace(InteractKind::Hive);
    PlayKind(w, hive.pos, InteractKind::Hive, "hive", 14.f);
    const Place gp = w.PlayPlace(InteractKind::GrandpaShrine);
    PlayKind(w, gp.pos, InteractKind::GrandpaShrine, "grandpa-shrine", 14.f);
    w.EnterScene(Scene::Home);
    w.player = {108.f, 40.f};
    const auto tv = w.Query(w.player);
    if (tv.kind != InteractKind::Journal || tv.index != 1)
      Bug("home-tv", "屋里电视机 Query 不是 Journal/1");
    else {
      const std::string r = w.Act(tv, nullptr);
      if (r.find("电视") == std::string::npos) Bug("home-tv-act", r.c_str());
      else Ok("home-tv", r.c_str());
    }
  }

  {
    World w;
    w.Init(gSeed);
    w.EnterScene(Scene::Mine);
    w.mineRocks.clear();
    w.mineMobs.clear();
    const Vec2 lad = InteriorLadder().pos;
    const Vec2 far{lad.x + 28.f, lad.y};
    if (w.MineLightRadius() != 18.f) Bug("glow-dark", "无光戒矿灯半径不是 18");
    else if (w.Query(far).kind == InteractKind::MineLadder)
      Bug("glow-dark-ladder", "昏暗时不该从 28 格外看见梯子");
    else {
      w.rings[0] = ItemId::RingGlow;
      if (w.MineLightRadius() != 38.f) Bug("glow-lit", "光戒矿灯半径不是 38");
      else if (w.Query(far).kind != InteractKind::MineLadder)
        Bug("glow-lit-ladder", "光戒后 28 格外仍看不见梯子");
      else Ok("glow-light", "光戒把矿灯从 18 扩到 38，梯子进圈");
    }
  }

  {
    World w;
    w.Init(gSeed);
    w.EnterScene(Scene::Museum);
    const auto art = w.Query(InteriorMuseum().pos);
    const auto minc = w.Query(InteriorMuseumMineral().pos);
    if (art.kind != InteractKind::MuseumCase || minc.kind != InteractKind::MuseumCase)
      Bug("museum-cases", "标本屋缺少文物柜或矿物柜");
    else if (!art.title || std::strstr(art.title, "文物柜") == nullptr)
      Bug("museum-art-title", art.title ? art.title : "文物柜标题空");
    else if (!minc.title || std::strstr(minc.title, "矿物柜") == nullptr)
      Bug("museum-min-title", minc.title ? minc.title : "矿物柜标题空");
    else {
      w.inv[0] = {ItemId::ArtFirst, 1, w.AbsDay()};
      w.hotbarSel = 0;
      const std::string r = w.Act(art, nullptr);
      if (r.find("文物柜") == std::string::npos) Bug("museum-donate-progress", r.c_str());
      else Ok("museum-cabinets", r.c_str());
    }
  }

  std::printf("\n=== summary  BUG=%d  WARN=%d  OK=%d ===\n", gBugs, gWarns, gOk);
  return gBugs ? 1 : 0;
}
