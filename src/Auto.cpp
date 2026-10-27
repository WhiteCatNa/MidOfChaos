#include "Auto.hpp"
#include "Catalog.hpp"

#include <array>

#include <algorithm>
#include <cstdint>
#include <cstring>
#include <cmath>
#include <limits>
#include <string>

namespace tide {

const Npc* FindNpc(const World& w, NpcId id) {
  for (const auto& n : w.npcs)
    if (n.id == id) return &n;
  return nullptr;
}

bool NpcOnMap(const Npc& n) {
  return n.pos.x > 8.f && n.pos.x < kWorldW - 8.f && n.pos.y > 16.f && n.pos.y < kWorldH - 8.f;
}

AutoGoal Go(Vec2 p, bool act, const char* why) {
  AutoGoal g;
  g.op = act ? AutoOp::GoAct : AutoOp::GoWalk;
  g.pos = p;
  g.act = act;
  g.why = why ? why : "";
  return g;
}

namespace {

void AddSaleValue(int64_t& total, int price, int count) {
  if (price <= 0 || count <= 0 || total >= std::numeric_limits<int>::max()) return;
  const int64_t line = static_cast<int64_t>(price) * static_cast<int64_t>(count);
  total = std::min<int64_t>(std::numeric_limits<int>::max(), total + line);
}

int CreditMoney(World& w, int64_t value) {
  w.money = std::max(0, w.money);
  if (value <= 0 || w.money >= std::numeric_limits<int>::max()) return 0;
  const int64_t room = static_cast<int64_t>(std::numeric_limits<int>::max()) - w.money;
  const int credited = static_cast<int>(std::min(value, room));
  w.money += credited;
  return credited;
}

void CookAll(World& w, std::string* log) {
  int n = 0;
  const Recipe* rs = Recipes(&n);
  for (int i = 0; i < n; ++i) {
    const Recipe& r = rs[i];
    if (r.result == ItemId::Tea && w.CountItem(ItemId::Tea) >= 2) continue;
    if (r.result == ItemId::RiceWine && w.CountItem(ItemId::RiceWine) >= 2) continue;
    bool ok = true;
    for (int k = 0; k < 3; ++k) {
      if (r.need[k] == ItemId::None || r.qty[k] <= 0) continue;
      if (AutoFreeCount(w, r.need[k]) < r.qty[k]) {
        ok = false;
        break;
      }
    }
    if (!ok) continue;
    std::string msg;
    if (w.TryCook(i, &msg) && log) {
      if (!log->empty()) *log += " ";
      *log += msg;
    }
  }
}

void DonateAll(World& w, std::string* log) {
  std::string msg;
  for (auto& b : w.bundles) {
    if (b.done) continue;
    for (int i = 0; i < kBundleSlots; ++i) {
      if (b.have[i] != 0) continue;
      if (AutoFreeCount(w, b.need[i]) <= 0) continue;
      if (!AutoSelectHotbar(w, b.need[i])) continue;
      if (w.TryDonateBundle(&msg) && log) {
        if (!log->empty()) *log += " ";
        *log += msg;
      }
    }
  }
  static const ItemId kSpec[] = {ItemId::RareSpecimen, ItemId::Starfish, ItemId::ForeignShell,
                                 ItemId::Urchin, ItemId::Snail, ItemId::Octopus};
  for (ItemId id : kSpec) {
    if (AutoFreeCount(w, id) <= 0) continue;
    if (!AutoSelectHotbar(w, id)) continue;
    if (w.TryDonateMuseum(&msg) && log) {
      if (!log->empty()) *log += " ";
      *log += msg;
    }
  }
  // Every artifact (fishing treasure) and mineral (opened 潮石) not yet in a
  // cabinet.  Select it first: TryDonateMuseum's bag fallback only takes the
  // first specimen, which may be a duplicate and would block the rest.
  for (int i = 0; i < kInvSlots; ++i) {
    const ItemId id = w.inv[i].id;
    if (w.inv[i].count <= 0 || !(IsArtifact(id) || IsMineral(id))) continue;
    if (std::find(w.museum.begin(), w.museum.begin() + w.museumN, id) !=
        w.museum.begin() + w.museumN)
      continue;
    if (!AutoSelectHotbar(w, id)) continue;
    if (w.TryDonateMuseum(&msg, IsArtifact(id) ? 0 : 1) && log) {
      if (!log->empty()) *log += " ";
      *log += msg;
    }
  }
}

// A cast with nothing biting still costs a try: only head out when some
// ordinary sea fish is in season, in its hours and in this weather.
bool AutoSeaFishNow(const World& w) {
  for (int i = 0; i < FishSpeciesCount(); ++i)
    if (!FishIsLegend(i) && FishAvailable(i, w.clock, w.forecast.weather, FishSpotKind::Ocean))
      return true;
  return false;
}

// 潮石 only open at the smith's furnace; ore there also smelts into bars.
bool AutoSmithWork(const World& w) {
  return w.CountItem(ItemId::Geode) > 0 && AutoCountSlots(w) < kInvSlots - 2;
}

}  // namespace

// Amount of `id` that must not be sold or eaten: open quest orders plus what
// completion still needs (潮石 until the mineral cabinet is full, one of every
// specimen not yet in the museum).
int AutoQuestNeed(const World& w, ItemId id) {
  if (id == ItemId::None) return 0;
  int n = 0;
  for (const auto& q : w.quests) {
    if (!q.accepted || q.completed) continue;
    if (q.item == id) n += std::max(1, q.qty);
  }
  if (id == ItemId::Geode && w.MuseumMineralCount() < kMineralN) n += w.CountItem(id);
  if (IsArtifact(id) || IsMineral(id)) {
    const auto end = w.museum.begin() + w.museumN;
    if (std::find(w.museum.begin(), end, id) == end) n += 1;
  }
  return n;
}

int AutoFreeCount(const World& w, ItemId id) {
  return std::max(0, w.CountItem(id) - AutoQuestNeed(w, id));
}

int AutoCountSlots(const World& w) {
  int n = 0;
  for (const auto& s : w.inv)
    if (s.count > 0) ++n;
  return n;
}

int AutoCountSellable(const World& w) {
  // Same rule as AutoSellSurplus: quest reservations are not for sale.  Counting
  // them made the brain walk to the bin forever without selling anything.
  int n = 0;
  std::array<int, size_t(ItemId::COUNT)> reserved{};
  for (const auto& s : w.inv) {
    if (s.count <= 0) continue;
    if (ShopKeepsItem(s.id)) continue;
    if (w.ValueOf(s.id, ItemFreshnessDays(s.id, s.day, w.AbsDay()), s.quality) <= 0) continue;
    int& r = reserved[size_t(s.id)];
    if (r == 0) r = AutoQuestNeed(w, s.id) + 1;  // +1 marks "initialised"
    const int keep = std::min(s.count, r - 1);
    r -= keep;
    n += s.count - keep;
  }
  return n;
}

bool AutoSelectHotbar(World& w, ItemId id) {
  for (int i = 0; i < kInvSlots; ++i) {
    if (w.inv[i].id != id || w.inv[i].count <= 0) continue;
    if (i < kHotbarSlots) {
      w.hotbarSel = i;
      return true;
    }
    std::swap(w.inv[0], w.inv[i]);
    w.hotbarSel = 0;
    return true;
  }
  return false;
}

int AutoSellSurplus(World& w, bool zhen, std::string* msg) {
  int64_t total = 0;
  for (auto& s : w.inv) {
    if (s.count <= 0) continue;
    if (zhen) {
      if (!ZhenAccepts(s.id, s.day, w.AbsDay())) continue;
    } else {
      if (ShopKeepsItem(s.id)) continue;
      if (w.ValueOf(s.id, ItemFreshnessDays(s.id, s.day, w.AbsDay()), s.quality) <= 0) continue;
    }
    const int others = w.CountItem(s.id) - s.count;
    const int must = std::max(0, AutoQuestNeed(w, s.id) - others);
    const int sell = s.count - must;
    if (sell <= 0) continue;
    AddSaleValue(total,
                 w.ValueOf(s.id, ItemFreshnessDays(s.id, s.day, w.AbsDay()), s.quality), sell);
    s.count -= sell;
    if (s.count <= 0) s = InvSlot{};
  }
  const int gained = CreditMoney(w, total);
  if (msg) {
    if (gained <= 0)
      *msg = zhen ? "阿珍今天不收。" : "没有可换的。";
    else
      *msg = zhen ? ("阿珍收下了。+" + std::to_string(gained))
                  : ("换了一些物资。+" + std::to_string(gained));
  }
  return gained;
}

void AutoResetDay(World& w, AutoMem& mem) {
  if (w.AbsDay() == mem.day) return;
  mem.day = w.AbsDay();
  mem.fishN = 0;
  mem.mineN = 0;
  mem.rockN = 0;
  mem.talkN = 0;
  mem.farmN = 0;
  mem.smithN = 0;
  mem.carpN = 0;
  mem.giftDay = -1;
  mem.soldZhen = false;
  mem.openedShop = false;
}

ItemId AutoSeasonSeed(const World& w) {
  const Season season = GetSeason(w.clock.day);
  for (int c = 1; c < (int)CropId::COUNT; ++c) {
    const auto id = static_cast<CropId>(c);
    if (CropAnySeason(id)) continue;
    if (CropSeasonOf(id) != season) continue;
    const ItemId seed = CropSeedOf(id);
    if (seed != ItemId::None && w.CountItem(seed) > 0) return seed;
  }
  for (int c = 1; c < (int)CropId::COUNT; ++c) {
    const ItemId seed = CropSeedOf(static_cast<CropId>(c));
    if (seed != ItemId::None && w.CountItem(seed) > 0) return seed;
  }
  return ItemId::None;
}

int AutoSeasonSeedCount(const World& w) {
  const Season season = GetSeason(w.clock.day);
  int n = 0;
  for (int c = 1; c < (int)CropId::COUNT; ++c) {
    const auto id = static_cast<CropId>(c);
    if (CropAnySeason(id)) continue;
    if (CropSeasonOf(id) == season) n += w.CountItem(CropSeedOf(id));
  }
  return n;
}

int AutoFreshSellCount(const World& w) {
  int n = 0;
  for (const auto& s : w.inv)
    if (s.count > 0 && ZhenAccepts(s.id, s.day, w.AbsDay()) && AutoFreeCount(w, s.id) > 0) n += s.count;
  return n;
}

AutoGoal AutoFarmGoal(World& w, AutoMem& mem) {
  (void)mem;
  const int seasonalSeeds = AutoSeasonSeedCount(w);
  int emptyTilled = 0;
  int harvestI = -1, waterI = -1, plantI = -1, tillI = -1;
  for (int i = 0; i < (int)w.farm.size(); ++i) {
    const auto& t = w.farm[i];
    if (t.crop != CropId::None && (t.giant || t.stage >= w.GrowNeed(t.crop))) {
      if (harvestI < 0) harvestI = i;
    } else if (t.tilled && t.crop != CropId::None && !t.watered) {
      if (waterI < 0) waterI = i;
    } else if (t.tilled && t.crop == CropId::None) {
      emptyTilled++;
      if (plantI < 0) plantI = i;
    } else if (!t.tilled) {
      if (tillI < 0) tillI = i;
    }
  }
  auto cell = [](int i) { return FarmCellPos(i % kFarmCols, i / kFarmCols); };
  if (harvestI >= 0 && AutoCountSlots(w) < 20) {
    return Go(cell(harvestI), true, "收获");
  }
  if (waterI >= 0 && w.stamina > 12.f) {
    return Go(cell(waterI), true, "浇水");
  }
  if (plantI >= 0 && seasonalSeeds > 0) {
    const ItemId seed = AutoSeasonSeed(w);
    if (seed != ItemId::None) AutoSelectHotbar(w, seed);
    return Go(cell(plantI), true, "下种");
  }
  if (tillI >= 0 && seasonalSeeds > emptyTilled && w.stamina > 10.f) {
    return Go(cell(tillI), true, "锄地");
  }
  return {};
}

AutoGoal AutoRockGoal(World& w, AutoMem& mem) {
  if (!w.tide.flatsWalkable || w.stamina < 20.f) return {};
  const int n = (int)w.rocks.size();
  if (n <= 0) return {};
  const float wl = w.WaterlineY();

  // Unfinished flip must be put back before anything else (even sleep).
  for (int i = 0; i < n; ++i) {
    const auto& r = w.rocks[i];
    if (r.pos.y < wl) continue;
    if (r.flipped && !r.replaced) return Go(r.pos, true, "放石");
  }

  if (mem.rockN >= 4 || AutoCountSlots(w) >= 20) return {};

  for (int k = 0; k < n; ++k) {
    const int i = (mem.rockCursor + k) % n;
    const auto& r = w.rocks[i];
    if (r.pos.y < wl) continue;
    if (i == mem.lastRockI && mem.rockN > 0) continue;
    if (!r.flipped && r.replaced && !r.looted) {
      mem.rockCursor = (i + 1) % n;
      mem.lastRockI = i;
      return Go(r.pos, true, "翻石");
    }
  }
  return {};
}

AutoGoal AutoForageGoal(World& w, AutoMem& mem) {
  if (!w.tide.flatsWalkable || AutoCountSlots(w) >= 20 || w.stamina < 12.f) return {};
  Vec2 best{};
  float bestD = 1e9f;
  bool found = false;
  auto consider = [&](Vec2 p) {
    const float d = Dist(w.player, p);
    if (d < bestD) {
      bestD = d;
      best = p;
      found = true;
    }
  };
  for (const auto& b : w.bubbles)
    if (!b.dug && b.pos.y >= w.WaterlineY()) consider(b.pos);
  for (const auto& d : w.drift)
    if (!d.taken && d.pos.y >= w.WaterlineY()) consider(d.pos);
  for (const auto& p : w.plots) {
    if (p.pos.y < w.WaterlineY() - 2.f) continue;
    if (p.ruined)
      consider(p.pos);
    else if (p.occupied &&
             (p.growth >= 0.98f || (p.kind == PlotKind::OysterRack && p.dirtyDays >= 6)))
      consider(p.pos);
    else if (!p.occupied) {
      if (p.kind == PlotKind::ClamBed && w.CountItem(ItemId::SeedClam) > 0) consider(p.pos);
      if (p.kind == PlotKind::OysterRack && w.CountItem(ItemId::OysterSpat) > 0) consider(p.pos);
      if (p.kind == PlotKind::SeaweedRope && AutoFreeCount(w, ItemId::Seaweed) > 0) consider(p.pos);
      if ((p.kind == PlotKind::CrabCage || p.kind == PlotKind::Longline) && w.hasBoat && w.inBoat)
        consider(p.pos);
    }
  }
  if (HasFlag(w.flags, Flag::PoToldShellBed) && w.shellDigsToday < 4) consider(ShellBed().pos);
  if (found) return Go(best, true, "赶海");
  if (w.sandDigsToday < kMaxSandDigs) {
    for (int i = 0; i < 48; ++i) {
      const int k = (mem.sandI + i) % 48;
      const Vec2 p{48.f + float(k % 12) * 28.f, kFlatsTop + 10.f + float(k / 12) * 14.f};
      if (!w.CanWalk(p)) continue;
      mem.sandI = k + 1;
      return Go(p, true, "挖沙");
    }
  }
  return {};
}

AutoGoal AutoTalkGoal(World& w, AutoMem& mem, int cap) {
  if (mem.talkN >= cap) return {};
  if (w.scene != Scene::Overworld && w.scene != Scene::Shop && w.scene != Scene::Home &&
      w.scene != Scene::Saloon)
    return {};
  auto tryTalk = [&](const Npc& n, const char* why) -> AutoGoal {
    if (!NpcOnMap(n) || n.lastTalkDay == w.AbsDay()) return {};
    return Go(n.pos, true, why);
  };
  for (const auto& q : w.quests) {
    if (!q.accepted || q.completed) continue;
    if (q.kind != QuestKind::Talk && !(q.kind == QuestKind::Story && q.item == ItemId::None))
      continue;
    const Npc* n = FindNpc(w, q.talkTo);
    if (n) {
      AutoGoal g = tryTalk(*n, NpcName(n->id));
      if (g.op != AutoOp::Idle) return g;
    }
  }
  // Friendship: the least-liked villager first (Perfection counts every heart
  // up to 10), nearest among equals.  A fixed favourite list starved the rest.
  const Npc* best = nullptr;
  float bestScore = 0.f;
  for (const auto& n : w.npcs) {
    if (!NpcOnMap(n) || n.lastTalkDay == w.AbsDay()) continue;
    if (HeartsOf(n.relation) >= kFriendHeartMax) continue;
    const float score = float(n.relation) * 4.f + Dist(w.player, n.pos);
    if (!best || score < bestScore) best = &n, bestScore = score;
  }
  if (best) return tryTalk(*best, NpcName(best->id));
  return {};
}

void AutoSleepDawn(World& w) {
  const int m = int(w.clock.minute);
  int add = 0;
  float target = 5 * 60 + 30.f;
  if (m >= int(target)) add = 1;
  w.AdvanceTo(target, add);
  w.fatigue = 0;
  w.sitting = false;
}

void AutoSleepLow(World& w) {
  const auto next = ComputeTide(w.clock, w.forecast.weather);
  float wait = next.minutesToNextLow + 8.f;
  int add = 0;
  float m = w.clock.minute + wait;
  while (m >= kMinutesPerDay) {
    m -= kMinutesPerDay;
    add++;
  }
  w.AdvanceTo(m, add);
  w.fatigue = std::max(0.f, w.fatigue * 0.3f);
  w.sitting = false;
}

Vec2 AutoSnapWalkable(const World& w, Vec2 goal) {
  if (w.CanWalk(goal)) return goal;
  for (int r = 1; r <= 10; ++r) {
    for (int dy = -r; dy <= r; ++dy)
      for (int dx = -r; dx <= r; ++dx) {
        if (std::abs(dx) != r && std::abs(dy) != r) continue;
        const Vec2 p{goal.x + float(dx) * 4.f, goal.y + float(dy) * 4.f};
        if (w.CanWalk(p)) return p;
      }
  }
  return w.player;
}

// Keep the bag from silting up with things nothing will ever consume: junk,
// and cooked dishes beyond a few kept for gifts (eaten instead, for stamina).
bool AutoTidyPack(World& w) {
  if (AutoCountSlots(w) < kInvSlots - 4) return false;
  bool did = false;
  const int sel = w.hotbarSel;
  for (int i = 0; i < kInvSlots; ++i) {
    if (w.inv[i].count > 0 && w.inv[i].id == ItemId::Trash) {
      w.inv[i] = InvSlot{};
      did = true;
    }
  }
  for (int i = 0; i < kInvSlots; ++i) {
    const ItemId id = w.inv[i].id;
    const int raw = static_cast<int>(id);
    const bool food = raw >= static_cast<int>(ItemId::FoodFirst) &&
                      raw < static_cast<int>(ItemId::FishFirst);
    if (w.inv[i].count <= 0 || !food) continue;
    while (w.CountItem(id) > 3 + AutoQuestNeed(w, id) && AutoSelectHotbar(w, id) &&
           w.TryEatSelected(nullptr))
      did = true;
  }
  w.hotbarSel = sel;
  return did;
}

bool AutoInstant(World& w, AutoMem& mem, std::string* log) {
  AutoResetDay(w, mem);
  bool did = AutoTidyPack(w);
  std::string msg;

  if (w.PendingProfession(nullptr) >= 0) {
    bool ten = false;
    const int i = w.PendingProfession(&ten);
    if (i >= 0 && w.TryChooseProfession(static_cast<SkillId>(i), ten, 1, &msg)) {
      did = true;
      if (log && !msg.empty()) {
        if (!log->empty()) *log += " ";
        *log += msg;
      }
    }
  }

  for (int i = 0; i < (int)w.quests.size(); ++i) {
    auto& q = w.quests[i];
    if (q.kind == QuestKind::None || q.completed) continue;
    if (!q.accepted) {
      if (w.TryAcceptQuest(i, &msg)) {
        did = true;
        if (log && !msg.empty()) {
          if (!log->empty()) *log += " ";
          *log += msg;
        }
      }
    } else if (q.item != ItemId::None && w.CountItem(q.item) >= std::max(1, q.qty)) {
      if (w.TryTurnInQuest(i, &msg)) {
        did = true;
        if (log && !msg.empty()) {
          if (!log->empty()) *log += " ";
          *log += msg;
        }
      }
    }
  }

  const int cookBefore = AutoCountSlots(w);
  CookAll(w, log);
  if (AutoCountSlots(w) != cookBefore) did = true;
  DonateAll(w, log);

  if (w.scene == Scene::Home && AutoFreeCount(w, ItemId::Seaweed) >= 4) {
    if (w.TryCraftIndex(1, &msg)) {
      did = true;
      if (log && !msg.empty()) {
        if (!log->empty()) *log += " ";
        *log += msg;
      }
    }
  }
  if (w.scene == Scene::Shop) {
    if (AutoSellSurplus(w, false, &msg) > 0) {
      did = true;
      if (log) {
        if (!log->empty()) *log += " ";
        *log += msg;
      }
    }
  }
  if (w.scene == Scene::Saloon) {
    if (AutoSellSurplus(w, true, &msg) > 0) {
      did = true;
      if (log) {
        if (!log->empty()) *log += " ";
        *log += msg;
      }
    }
  }
  return did;
}

AutoGoal AutoDecide(World& w, AutoMem& mem) {
  AutoResetDay(w, mem);
  mem.why = "";

  const int minute = int(w.clock.minute);
  const bool low = w.tide.flatsWalkable;
  const bool tired = w.stamina < 12.f || (w.stamina < 20.f && !low);
  const bool late = minute >= 21 * 60 || minute < 5 * 60;
  const bool invFull = AutoCountSlots(w) >= 18;
  const bool morning = minute >= 5 * 60 && minute < 12 * 60;
  auto leave = [&]() { return Go(InteriorDoor().pos, true, "出门"); };

  // —— interiors ——
  if (w.scene == Scene::Home) {
    if (tired || late || mem.sleepLow) return Go(InteriorBed().pos, true, "睡觉");
    for (const auto& m : w.machines)
      if (m.output != ItemId::None && m.readyDay <= w.AbsDay()) return Go(m.pos, true, "收机器");
    return leave();
  }
  if (w.scene == Scene::Shop) {
    const bool hours = minute >= kShopOpenStartMin && minute <= kShopOpenEndMin;
    if (!w.shopOpenToday && hours) {
      mem.openedShop = true;
      return Go(InteriorCounter().pos, true, "开门");
    }
    std::string msg;
    if (AutoSellSurplus(w, false, &msg) > 0) return leave();
    for (const auto& n : w.npcs)
      if (n.visitingShop) {
        AutoGoal g = AutoTalkGoal(w, mem, 6);
        if (g.op != AutoOp::Idle) return g;
        break;
      }
    return leave();
  }
  if (w.scene == Scene::Saloon) {
    std::string msg;
    if (AutoSellSurplus(w, true, &msg) > 0) mem.soldZhen = true;
    AutoGoal g = AutoTalkGoal(w, mem, 4);
    if (g.op != AutoOp::Idle) return g;
    return leave();
  }
  if (w.scene == Scene::Coop) {
    if (AutoCountSlots(w) >= 20) return leave();
    for (int i = 0; i < (int)w.coopAnimals.size(); ++i) {
      auto& a = w.coopAnimals[i];
      if (!a.fed || a.produceReady) return Go(a.pos, true, "鸡舍");
    }
    return leave();
  }
  if (w.scene == Scene::Barn) {
    if (AutoCountSlots(w) >= 20) return leave();
    for (int i = 0; i < (int)w.barnAnimals.size(); ++i) {
      auto& a = w.barnAnimals[i];
      if (!a.fed || a.produceReady) return Go(a.pos, true, "牲口");
    }
    return leave();
  }
  if (w.scene == Scene::Mine || w.scene == Scene::Skull || w.scene == Scene::Volcano) {
    if (w.hp < 28.f || mem.mineN >= 12 || tired) return leave();
    for (const auto& m : w.mineMobs)
      if (!m.dead) return Go(m.pos, true, "打怪");
    for (const auto& r : w.mineRocks)
      if (!r.broken) return Go(r.pos, true, "挖矿");
    // clear floor → go deeper for more combat/loot
    return Go(InteriorLadder().pos, true, "下矿");
  }
  if (w.scene == Scene::Smith) {
    if (mem.smithN < 24 && AutoSmithWork(w)) return Go(InteriorAnvil().pos, true, "开潮石");
    return leave();
  }
  if (w.scene == Scene::Carpenter) {
    // ActCarpenter does one build step per talk (暖棚 → 骡 → 潮沫棚 → 房子 → 金钟).
    if (mem.carpN < 3) return Go(InteriorDesk().pos, true, "木工");
    return leave();
  }
  if (w.scene == Scene::Hall || w.scene == Scene::Museum) return leave();
  if (w.scene == Scene::Greenhouse) {
    AutoGoal farm = AutoFarmGoal(w, mem);
    // reuse farm scan on ghFarm via local walk
    for (int i = 0; i < (int)w.ghFarm.size(); ++i) {
      const auto& t = w.ghFarm[i];
      const bool ready = t.crop != CropId::None && (t.giant || t.stage >= w.GrowNeed(t.crop));
      if (ready || (t.tilled && t.crop != CropId::None && !t.watered) || !t.tilled ||
          (t.tilled && t.crop == CropId::None && AutoSeasonSeedCount(w) > 0)) {
        if (t.tilled && t.crop == CropId::None) {
          const ItemId seed = AutoSeasonSeed(w);
          if (seed != ItemId::None) AutoSelectHotbar(w, seed);
        }
        const int col = i % kGhCols, row = i / kGhCols;
        return Go(GhCellPos(col, row), true, "暖棚");
      }
    }
    (void)farm;
    return leave();
  }
  if (w.scene != Scene::Overworld) return leave();

  // —— overworld: survival (finish open rocks before resting) ——
  {
    AutoGoal rock = AutoRockGoal(w, mem);
    if (rock.op != AutoOp::Idle && rock.why && std::strcmp(rock.why, "放石") == 0) return rock;
  }
  if (tired) {
    mem.sleepLow = !low && w.tide.minutesToNextLow > 70.f;
    return Go(HomeRect().pos, true, "回家");
  }

  // Instant sell when already next to 阿珍 (no talk spam).
  if (!mem.soldZhen && AutoFreshSellCount(w) > 0) {
    const Npc* z = FindNpc(w, NpcId::Zhen);
    if (z && NpcOnMap(*z) && Dist(w.player, z->pos) < 28.f) {
      std::string msg;
      if (AutoSellSurplus(w, true, &msg) > 0) mem.soldZhen = true;
    }
  }
  // Dump non-quest surplus when the pack is clogging animal pickup.
  if (AutoCountSlots(w) >= 16) {
    std::string msg;
    AutoSellSurplus(w, true, &msg);
    AutoSellSurplus(w, false, &msg);
  }

  // —— brief NPC hello (before chores eat the day) ——
  if (morning && mem.talkN < 4) {
    AutoGoal talk = AutoTalkGoal(w, mem, 4);
    if (talk.op != AutoOp::Idle) return talk;
  }

  // —— farm (morning first, or until some farm work done today) ——
  if (morning || mem.farmN < 10) {
    AutoGoal farm = AutoFarmGoal(w, mem);
    if (farm.op != AutoOp::Idle) return farm;
  }

  // —— fish early so it is not starved by animals/mine ——
  if (mem.fishN < 6 && w.stamina > 22.f && AutoCountSlots(w) < 20 && AutoSeaFishNow(w)) {
    if (w.CountItem(ItemId::BaitDeluxe) > 0)
      AutoSelectHotbar(w, ItemId::BaitDeluxe);
    else if (w.CountItem(ItemId::Bait) > 0)
      AutoSelectHotbar(w, ItemId::Bait);
    return Go(FishSpotPlace().pos, true, "钓鱼");
  }

  // —— combat / mine (before forage so sand-digging cannot starve it) ——
  if (mem.mineN < 10 && w.stamina > 28.f && w.hp > 35.f && minute >= 7 * 60 && minute < 19 * 60) {
    if (w.CountItem(ItemId::WeaponPole) > 0) AutoSelectHotbar(w, ItemId::WeaponPole);
    else if (w.weaponEq == ItemId::None && w.CountItem(ItemId::Sword) > 0)
      AutoSelectHotbar(w, ItemId::Sword);
    return Go(MineEntrance().pos, true, "潮窟");
  }

  // —— museum: 潮石 → minerals (one smith trip a day, daytime) ——
  if (mem.smithN == 0 && AutoSmithWork(w) && minute >= 9 * 60 && minute < 18 * 60)
    return Go(SmithRect().pos, true, "铁匠铺");

  // —— carpenter: build chain ending in the golden clock (weekly, cash-gated) ——
  if (!HasFlag(w.flags, Flag::GoldenClock) && w.money >= 1000 && w.AbsDay() - mem.carpDay >= 7 &&
      minute >= 9 * 60 && minute < 17 * 60)
    return Go(CarpenterRect().pos, true, "木匠铺");

  // —— animals (skip when pack cannot take produce) ——
  if (AutoCountSlots(w) < 18) {
    for (const auto& a : w.coopAnimals)
      if (!a.fed || a.produceReady) return Go(CoopRect().pos, true, "鸡舍");
    for (const auto& a : w.barnAnimals)
      if (!a.fed || a.produceReady) return Go(BarnRect().pos, true, "牲口");
  }

  // —— collect resources at low tide (rocks rotated separately) ——
  {
    AutoGoal rock = AutoRockGoal(w, mem);
    if (rock.op != AutoOp::Idle) return rock;
  }
  {
    AutoGoal forage = AutoForageGoal(w, mem);
    if (forage.op != AutoOp::Idle) return forage;
  }

  // —— trade / earn (after productive loops; urgent if pack nearly full) ——
  if (invFull) {
    const int fresh = AutoFreshSellCount(w);
    if (fresh > 0 && !mem.soldZhen) {
      const Npc* z = FindNpc(w, NpcId::Zhen);
      if (z && NpcOnMap(*z)) return Go(z->pos, false, "交易");
      return Go(SaloonRect().pos, true, "交易");
    }
    if (minute >= kShopOpenStartMin && minute <= kShopOpenEndMin)
      return Go(ShopRect().pos, true, "开铺");
    return Go(ShippingBinPlace().pos, true, "出货");
  }
  if (!mem.soldZhen && AutoFreshSellCount(w) >= 3 && minute >= 10 * 60 && minute < 19 * 60) {
    const Npc* z = FindNpc(w, NpcId::Zhen);
    if (z && NpcOnMap(*z)) return Go(z->pos, false, "交易");
    return Go(SaloonRect().pos, true, "交易");
  }
  if (AutoCountSellable(w) >= 8 && minute >= 11 * 60) {
    if (minute >= kShopOpenStartMin && minute <= kShopOpenEndMin)
      return Go(ShopRect().pos, true, "开铺");
    return Go(ShippingBinPlace().pos, true, "出货");
  }

  // —— farm again if still work left ——
  {
    AutoGoal farm = AutoFarmGoal(w, mem);
    if (farm.op != AutoOp::Idle) return farm;
  }

  // —— fruit / pond ——
  {
    const Season season = GetSeason(w.clock.day);
    for (int i = 0; i < (int)w.fruitTrees.size(); ++i) {
      const auto& t = w.fruitTrees[i];
      if (t.stage >= 3 &&
          ((!t.harvested && CropSeasonOf(static_cast<CropId>((i % 4) + 1)) == season) || t.tapped))
        return Go(t.pos, true, "果树");
    }
  }
  if (w.pondRoe) return Go(FishPondPlace().pos, true, "鱼塘");
  if (w.pondFish == ItemId::None && AutoFreeCount(w, ItemId::Fish) > 1) {
    AutoSelectHotbar(w, ItemId::Fish);
    return Go(FishPondPlace().pos, true, "鱼塘");
  }

  // —— shop open once ——
  if (!w.shopOpenToday && !mem.openedShop && minute >= kShopOpenStartMin &&
      minute <= kShopOpenEndMin)
    return Go(ShopRect().pos, true, "开铺");

  // —— NPC interaction (capped; do not flood the day) ——
  {
    AutoGoal talk = AutoTalkGoal(w, mem, 4);
    if (talk.op != AutoOp::Idle) return talk;
  }

  if (IsFestivalDay(w.clock.day) && minute >= 16 * 60 && !HasFlag(w.flags, Flag::FestivalSeen))
    return Go(FestivalStallPlace().pos, true, "灯会");
  if (IsTravelCartDay(w.clock.day) && w.money >= 30) return Go(TravelCartPlace().pos, true, "货郎");

  if (HasFlag(w.flags, Flag::HasGreenhouse)) {
    for (int i = 0; i < (int)w.ghFarm.size(); ++i) {
      const auto& t = w.ghFarm[i];
      const bool ready = t.crop != CropId::None && (t.giant || t.stage >= w.GrowNeed(t.crop));
      if (ready || (t.tilled && t.crop != CropId::None && !t.watered))
        return Go(GreenhouseRect().pos, true, "暖棚");
    }
  }

  // —— cash remaining sellables ——
  if (AutoCountSellable(w) >= 2) {
    std::string msg;
    AutoSellSurplus(w, true, &msg);
    AutoSellSurplus(w, false, &msg);
    if (AutoCountSellable(w) >= 2) return Go(ShippingBinPlace().pos, true, "出货");
  }

  if (late) {
    mem.sleepLow = !low && w.tide.minutesToNextLow > 60.f;
    return Go(HomeRect().pos, true, "回家");
  }
  if (!low && w.tide.minutesToNextLow > 90.f && minute >= 17 * 60) {
    mem.sleepLow = true;
    return Go(HomeRect().pos, true, "睡到退潮");
  }

  // one more talk if still early and quiet
  if (minute < 16 * 60) {
    AutoGoal talk = AutoTalkGoal(w, mem, 6);
    if (talk.op != AutoOp::Idle) return talk;
  }

  if (!w.sitting) return Go(DikeSit().pos, true, "看海");
  return {};
}

int AutoRun(World& w, AutoMem& mem, int maxSteps, int wantDays, AutoRunStats* stats,
            std::string* log) {
  AutoRunStats local{};
  if (!stats) stats = &local;
  stats->forage0 = w.forageCount;
  stats->money0 = w.money;
  const int startDay = w.AbsDay();
  Vec2 lastPos = w.player;
  const char* lastWhy = "";
  int stuck = 0;

  auto handleAct = [&](const Interactable& it, const std::string& r, const char* why) {
    stats->acts++;
    if (why) {
      if (std::strcmp(why, "收获") == 0 || std::strcmp(why, "浇水") == 0 ||
          std::strcmp(why, "下种") == 0 || std::strcmp(why, "锄地") == 0 ||
          std::strcmp(why, "暖棚") == 0 || std::strcmp(why, "果树") == 0) {
        stats->farms++;
        mem.farmN++;
      } else if (std::strcmp(why, "翻石") == 0 || std::strcmp(why, "放石") == 0 ||
                 std::strcmp(why, "赶海") == 0 || std::strcmp(why, "挖沙") == 0) {
        if (std::strcmp(why, "翻石") == 0 || std::strcmp(why, "放石") == 0) mem.rockN++;
      } else if (std::strcmp(why, "开潮石") == 0) {
        mem.smithN++;
      } else if (std::strcmp(why, "木工") == 0) {
        mem.carpDay = w.AbsDay();
        mem.carpN++;
        // A "要…" reply means the next step lacks money or material: stop for this week.
        if (r.find("要") != std::string::npos) mem.carpN = 3;
      } else if (std::strcmp(why, "钓鱼") == 0) {
        stats->fishes++;
        mem.fishN++;
      } else if (std::strcmp(why, "打怪") == 0 || std::strcmp(why, "挖矿") == 0 ||
                 std::strcmp(why, "下矿") == 0 || std::strcmp(why, "潮窟") == 0) {
        stats->mines++;
        mem.mineN++;
      } else if (std::strcmp(why, "交易") == 0 || std::strcmp(why, "出货") == 0 ||
                 std::strcmp(why, "开铺") == 0) {
        stats->sells++;
      }
    }
    if (why && (std::strcmp(why, "鸡舍") == 0 || std::strcmp(why, "牲口") == 0)) {
      if (r.find("满了") != std::string::npos || AutoCountSlots(w) >= 18) {
        std::string msg;
        AutoSellSurplus(w, true, &msg);
        AutoSellSurplus(w, false, &msg);
        stats->sells++;
      }
    }
    if (r == "sleep") {
      stats->sleeps++;
      if (mem.sleepLow)
        AutoSleepLow(w);
      else
        AutoSleepDawn(w);
      mem.sleepLow = false;
      return;
    }
    if (r == "talk") {
      stats->talks++;
      mem.talkN++;
      NpcId id = NpcId::Chen;
      if (it.index >= 0 && it.index < (int)w.npcs.size()) id = w.npcs[it.index].id;
      w.Talk(id, false);
      // TryGift itself enforces two gifts per villager per week.
      ItemId gift = PreferredGift(id);
      if (gift != ItemId::None && AutoFreeCount(w, gift) > 0) {
        AutoSelectHotbar(w, gift);
        std::vector<Line> lines;
        if (w.TryGift(id, &lines)) mem.giftDay = w.AbsDay();
      }
      return;
    }
    if (r == "cook") CookAll(w, log);
    if (r == "quests") {
      std::string msg;
      for (int i = 0; i < (int)w.quests.size(); ++i) {
        auto& q = w.quests[i];
        if (q.kind == QuestKind::None) continue;
        if (!q.accepted)
          w.TryAcceptQuest(i, &msg);
        else if (!q.completed && q.item != ItemId::None && w.CountItem(q.item) >= q.qty)
          w.TryTurnInQuest(i, &msg);
      }
    }
  };

  for (int step = 0; step < maxSteps; ++step) {
    stats->steps = step + 1;
    stats->days = w.AbsDay() - startDay;
    if (stats->days >= wantDays) break;

    AutoInstant(w, mem, log);
    AutoGoal g = AutoDecide(w, mem);
    mem.why = g.why ? g.why : "";
    stats->lastWhy = mem.why;

    if (g.op == AutoOp::Idle) {
      const float sit = w.sitting ? kSitTimeScale : 1.f;
      w.Tick(8.f / kGameMinutesPerRealSecond, true, sit);
      stuck++;
      if (stuck > 24) {
        AutoSleepDawn(w);
        stats->sleeps++;
        stuck = 0;
      }
      continue;
    }

    if (g.why && lastWhy && std::strcmp(g.why, lastWhy) == 0 && Dist(g.pos, lastPos) < 2.f) {
      stuck++;
      if (stuck > 18) {
        w.Tick(20.f / kGameMinutesPerRealSecond, true, 1.f);
        stuck = 0;
      }
    } else {
      stuck = 0;
    }
    lastWhy = g.why;
    lastPos = g.pos;

    w.sitting = false;
    w.player = AutoSnapWalkable(w, g.pos);
    if (g.act) {
      Interactable it = w.Query(w.player);
      if (it.kind == InteractKind::None) it = w.Query(g.pos);
      std::string speaker;
      const std::string r = w.Act(it, &speaker);
      handleAct(it, r, g.why);
    }
    w.Tick(2.f / kGameMinutesPerRealSecond, true, w.sitting ? kSitTimeScale : 1.f);
  }
  stats->days = w.AbsDay() - startDay;
  return stats->steps;
}

}  // namespace tide
