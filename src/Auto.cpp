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

int AutoCookingNeed(const World& w, ItemId id) {
  int n = 0, need = 0;
  const Recipe* rs = Recipes(&n);
  for (int i = 0; i < 12 && i < n; ++i)
    if (!w.HasCookedRecipe(i))
      for (int k = 0; k < 3; ++k)
        if (rs[i].need[k] == id) need = std::max(need, rs[i].qty[k]);
  return need;
}

void CookAll(World& w, std::string* log) {
  int n = 0;
  const Recipe* rs = Recipes(&n);
  std::array<int, size_t(ItemId::COUNT)> counts{};
  int usedSlots = 0;
  auto refreshInv = [&]() {
    counts.fill(0);
    usedSlots = 0;
    for (const auto& s : w.inv) {
      if (s.count <= 0) continue;
      ++usedSlots;
      const size_t idx = size_t(s.id);
      if (idx < counts.size()) {
        const int64_t sum = static_cast<int64_t>(counts[idx]) + s.count;
        counts[idx] = static_cast<int>(std::min<int64_t>(std::numeric_limits<int>::max(), sum));
      }
    }
  };
  refreshInv();
  const Season season = GetSeason(w.clock.day);
  // Finish unfamiliar dishes before using their ingredients in repeat meals.
  for (int pass = 0; pass < 2; ++pass)
    for (int i = n - 1; i >= 0; --i) {
      const bool first = i < 12 && !w.HasCookedRecipe(i);
      if (first != (pass == 0)) continue;
      const Recipe& r = rs[i];
      const size_t resIdx = size_t(r.result);
      if (resIdx >= counts.size()) continue;
      if (!first && (counts[resIdx] >= 3 || usedSlots >= 14)) continue;
      if (r.grandma && r.result == ItemId::GrandmaCrab && season != Season::Autumn) continue;
      if (r.result == ItemId::RiceWine && w.wineJarsLeft <= 0) continue;
      if (r.result == ItemId::Tea && counts[size_t(ItemId::Tea)] >= kMaxTea) continue;
      bool ok = true;
      for (int k = 0; k < 3; ++k) {
        if (r.need[k] == ItemId::None || r.qty[k] <= 0) continue;
        bool seen = false;
        int required = 0;
        for (int j = 0; j < 3; ++j) {
          if (r.need[j] != r.need[k] || r.qty[j] <= 0) continue;
          if (j < k) {
            seen = true;
            break;
          }
          required += r.qty[j];
        }
        if (seen) continue;
        const size_t needIdx = size_t(r.need[k]);
        if (needIdx >= counts.size() || counts[needIdx] < required) {
          ok = false;
          break;
        }
      }
      if (!ok) continue;
      for (int k = 0; k < 3; ++k) {
        if (r.need[k] == ItemId::None || r.qty[k] <= 0) continue;
        bool seen = false;
        int required = 0;
        for (int j = 0; j < 3; ++j) {
          if (r.need[j] != r.need[k] || r.qty[j] <= 0) continue;
          if (j < k) {
            seen = true;
            break;
          }
          required += r.qty[j];
        }
        if (seen) continue;
        const int reserved = AutoQuestNeed(w, r.need[k]) -
                             (first ? AutoCookingNeed(w, r.need[k]) : 0);
        const int free = counts[size_t(r.need[k])] - std::max(0, reserved);
        if (free < required) {
          ok = false;
          break;
        }
      }
      std::string msg;
      if (ok && w.TryCook(i, &msg)) {
        refreshInv();
        if (log) {
          if (!log->empty()) *log += " ";
          *log += msg;
        }
      }
    }
}

bool AutoHasMachine(const World& w, MachineKind kind) {
  for (const auto& m : w.machines)
    if (m.kind == kind) return true;
  return false;
}

// One of each machine an achievement asks for (回收 / 酿酒 / 养蜂).
struct AutoMachineGoal {
  MachineKind kind;
  ItemId kit;
};
constexpr AutoMachineGoal kMachineGoals[] = {{MachineKind::Recycle, ItemId::RecycleKit},
                                             {MachineKind::Keg, ItemId::KegKit},
                                             {MachineKind::Hive, ItemId::HiveKit}};

int AutoCraftIndex(ItemId result) {
  int n = 0;
  const CraftRecipe* rs = CraftRecipes(&n);
  for (int i = 0; i < n; ++i)
    if (rs[i].result == result) return i;
  return -1;
}

// The first achievement machine not yet built and whose kit is not in the bag.
const CraftRecipe* AutoNextMachineRecipe(const World& w) {
  int n = 0;
  const CraftRecipe* rs = CraftRecipes(&n);
  for (const auto& g : kMachineGoals) {
    if (AutoHasMachine(w, g.kind) || w.CountItem(g.kit) > 0) continue;
    const int i = AutoCraftIndex(g.kit);
    return i >= 0 ? &rs[i] : nullptr;
  }
  return nullptr;
}

// The carpenter chain (暖棚 → 骡 → 潮沫棚 → 房子) and the wooden machines all eat
// wood, which only the 木工铺 pile sells in bulk.
bool AutoBuildingsLeft(const World& w) {
  return !HasFlag(w.flags, Flag::HasGreenhouse) || !HasFlag(w.flags, Flag::HasHorse) ||
         !HasFlag(w.flags, Flag::HasHutch) || w.houseLevel < 3 ||
         (!HasFlag(w.flags, Flag::GoldenClock) && w.CountItem(ItemId::GoldenClockKit) > 0);
}

bool AutoNeedsWood(const World& w) {
  if (AutoBuildingsLeft(w)) return true;
  const CraftRecipe* r = AutoNextMachineRecipe(w);
  return r && (r->need[0] == ItemId::Wood || r->need[1] == ItemId::Wood ||
               r->need[2] == ItemId::Wood);
}

Vec2 AutoMachineSpot(const World& w) {
  const Vec2 origin = HomeRect(w.layoutId).pos;
  for (int r = 1; r <= 8; ++r) {
    for (int dy = -r; dy <= r; ++dy) {
      for (int dx = -r; dx <= r; ++dx) {
        if (std::abs(dx) != r && std::abs(dy) != r) continue;
        const Vec2 p{origin.x + float(dx) * 12.f, origin.y + 12.f + float(dy) * 12.f};
        if (p.y < kVillageTop + 4.f || !w.CanWalk(p)) continue;
        if (SharedBuildingContains(p, 4.f, w.layoutId)) continue;
        bool clash = false;
        for (const auto& m : w.machines) {
          if (Dist(m.pos, p) < float(kTile) + 4.f) {
            clash = true;
            break;
          }
        }
        if (clash) continue;
        if (w.Query(p, true).kind != InteractKind::None) continue;
        return p;
      }
    }
  }
  return w.player;
}

// Craft and set down the achievement machines on walkable Overworld ground near home.
bool AutoBuildMachines(World& w, std::string* log) {
  if (w.scene != Scene::Overworld || w.inBoat) return false;
  bool did = false;
  std::string msg;
  for (const auto& g : kMachineGoals) {
    if (AutoHasMachine(w, g.kind)) continue;
    if (w.CountItem(g.kit) == 0) {
      const int i = AutoCraftIndex(g.kit);
      if (i < 0 || !w.TryCraftIndex(i, &msg)) continue;
    }
    const Vec2 saved = w.player;
    w.player = AutoMachineSpot(w);
    const bool placed = w.TryPlaceMachine(g.kind, &msg);
    w.player = saved;
    if (placed) {
      did = true;
      if (log) {
        if (!log->empty()) *log += " ";
        *log += msg;
      }
    }
  }
  return did;
}

void DonateAll(World& w, std::string* log) {
  std::string msg;
  for (auto& b : w.bundles) {
    if (b.done) continue;
    for (int i = 0; i < kBundleSlots; ++i) {
      if (b.have[i] != 0) continue;
      // Bundle slots outrank every other reservation (ores for tools, 潮石, wood).
      if (w.CountItem(b.need[i]) <= 0) continue;
      if (!AutoSelectHotbar(w, b.need[i])) continue;
      if (w.TryDonateBundle(&msg) && log) {
        if (!log->empty()) *log += " ";
        *log += msg;
      }
    }
  }
  if (w.museumN < kMuseumSlots) {
    auto inMuseum = [&](ItemId id) {
      const auto museumEnd = w.museum.begin() + ClampInt(w.museumN, 0, kMuseumSlots);
      return std::find(w.museum.begin(), museumEnd, id) != museumEnd;
    };
    static const ItemId kSpec[] = {ItemId::RareSpecimen, ItemId::Starfish, ItemId::ForeignShell,
                                   ItemId::Urchin, ItemId::Snail, ItemId::Octopus};
    for (ItemId id : kSpec) {
      if (w.museumN >= kMuseumSlots) break;
      if (inMuseum(id)) continue;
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
      if (w.museumN >= kMuseumSlots) break;
      const ItemId id = w.inv[i].id;
      if (w.inv[i].count <= 0 || !(IsArtifact(id) || IsMineral(id))) continue;
      if (inMuseum(id)) continue;
      if (!AutoSelectHotbar(w, id)) continue;
      if (w.TryDonateMuseum(&msg, IsArtifact(id) ? 0 : 1) && log) {
        if (!log->empty()) *log += " ";
        *log += msg;
      }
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

// Tools climb 铜→铁→金→砗磲 one tier at a time, five bars per step: work on the
// lowest tool.  Returns false once all five are 砗磲.
bool AutoToolTarget(const World& w, ItemId* bar, ItemId* ore, int* orePerBar, int* pay) {
  int low = 4;
  for (int i = 0; i < (int)ToolId::COUNT; ++i) low = std::min(low, w.toolTier[i]);
  if (low >= 4) return false;
  static const ItemId kBar[] = {ItemId::CopperBar, ItemId::IronBar, ItemId::GoldBar, ItemId::CrystalBar};
  static const ItemId kOre[] = {ItemId::CopperOre, ItemId::IronOre, ItemId::GoldOre, ItemId::CrystalOre};
  static const int kPer[] = {3, 4, 5, 5};  // TrySmelt
  *bar = kBar[low];
  *ore = kOre[low];
  *orePerBar = kPer[low];
  *pay = 80 * (low + 1);
  return true;
}

// An uncaught legend that bites right now, and the landmark it bites at.
const FishSpotDef* AutoLegendSpot(const World& w) {
  for (int i = 0; i < FishSpeciesCount(); ++i) {
    if (!FishIsLegend(i)) continue;
    const int li = LegendIndex(i);
    if (li < 0 || (w.legendCaught & (1u << li))) continue;
    for (const auto& d : FishSpots(w.layoutId)) {
      if (d.scene == Scene::Desert && !HasFlag(w.flags, Flag::HasBus)) continue;
      if (FishAvailable(i, w.clock, w.forecast.weather, d.water)) return &d;
    }
  }
  return nullptr;
}

// Earliest start minute later today for an uncaught, reachable legend fish
// (e.g. 沙漠骨鱼 12:00-16:00 on a clear Autumn day). Prevents idle morning waits
// from sleeping straight through today's bite window.
int AutoNextLegendMinuteToday(const World& w) {
  if (w.SkillLevel(SkillId::Fishing) < 6) return -1;
  int best = -1;
  for (int i = 0; i < FishSpeciesCount(); ++i) {
    if (!FishIsLegend(i)) continue;
    const int li = LegendIndex(i);
    if (li < 0 || (w.legendCaught & (1u << li))) continue;
    const FishDef& f = FishOf(i);
    const int startMin = f.hour0 * 60;
    if (startMin <= int(w.clock.minute) || startMin >= kMinutesPerDay) continue;
    Clock probe = w.clock;
    probe.minute = float(startMin + 5);
    for (const auto& d : FishSpots(w.layoutId)) {
      if (d.scene == Scene::Desert && !HasFlag(w.flags, Flag::HasBus)) continue;
      if (FishAvailable(i, probe, w.forecast.weather, d.water)) {
        if (best < 0 || startMin < best) best = startMin;
        break;
      }
    }
  }
  return best;
}

// 潮石 only open at the smith's furnace; ore there also smelts into bars.
bool AutoSmithWork(const World& w) {
  if (AutoCountSlots(w) >= kInvSlots - 2) return false;
  if (w.CountItem(ItemId::Geode) > 0) return true;
  ItemId bar, ore;
  int per = 0, pay = 0;
  if (AutoToolTarget(w, &bar, &ore, &per, &pay) &&
      (w.CountItem(ore) >= per || (w.CountItem(bar) >= 5 && w.money >= pay + 500)))
    return true;
  const CraftRecipe* r = AutoNextMachineRecipe(w);
  const bool wantBar = r && (r->need[0] == ItemId::IronBar || r->need[1] == ItemId::IronBar ||
                             r->need[2] == ItemId::IronBar);
  return wantBar && w.CountItem(ItemId::IronBar) == 0 && w.CountItem(ItemId::IronOre) >= 4;
}

}  // namespace

// Amount of `id` that must not be sold or eaten: open quest orders plus what
// completion still needs (潮石 until the mineral cabinet is full, one of every
// specimen not yet in the museum).
int AutoQuestNeed(const World& w, ItemId id) {
  if (id == ItemId::None) return 0;
  int64_t n = AutoCookingNeed(w, id);
  for (const auto& npc : w.npcs)
    if (HeartsOf(npc.relation) < kFriendHeartMax && PreferredGift(npc.id) == id) {
      n += 1;
      break;
    }
  if (CropFromSeed(id) != CropId::None) n += w.CountItem(id);
  if ((id == ItemId::Slime || id == ItemId::SlimeEgg) && w.hutchCritter == ItemId::None &&
      !(w.achBits & (1ull << 32))) n += 1;
  if (id == ItemId::Fish && w.pondFish == ItemId::None && !w.HasCookedRecipe(11)) n += 1;
  for (const auto& q : w.quests) {
    if (!q.accepted || q.completed) continue;
    if (q.item == id) n += std::max(1, q.qty);
  }
  if (id == ItemId::Geode && w.MuseumMineralCount() < kMineralN) n += w.CountItem(id);
  // One-off rewards with no second source, and items an achievement checks in
  // the bag: never sell, eat or gift these.
  if (id == ItemId::Wood && AutoNeedsWood(w)) n += w.CountItem(id);
  for (const auto& b : w.bundles)
    for (int i = 0; i < kBundleSlots && !b.done; ++i)
      if (b.need[i] == id && b.have[i] == 0) n += 1;
  switch (id) {
    case ItemId::GoldenClockKit: case ItemId::SeedStar: case ItemId::SeedAncient:
    case ItemId::BirdGift: case ItemId::SeedVial:
    case ItemId::GalaxyBlade:
      n += w.CountItem(id);
      break;
    case ItemId::PrismShard:
      n += (!(w.achBits & (1ull << 33)) ? 1 : 0) +
           (!HasFlag(w.flags, Flag::WizardMet) ? 1 : 0);
      break;
    case ItemId::Keepsake:
      if (!HasFlag(w.flags, Flag::Married)) n += 1;
      break;
    case ItemId::SlimeBall:
      if (!(w.achBits & (1ull << 32))) n += 1;
      break;
    case ItemId::HatStraw:
      if (!(w.achBits & (1ull << 20))) n += 1;
      break;
    case ItemId::SeedClam: case ItemId::OysterSpat:
      n += w.CountItem(id);
      break;
    default:
      break;
  }
  {
    ItemId bar, ore;
    int per = 0, pay = 0;
    if (AutoToolTarget(w, &bar, &ore, &per, &pay) && (id == bar || id == ore)) n += w.CountItem(id);
  }
  if (const CraftRecipe* r = AutoNextMachineRecipe(w))
    for (int i = 0; i < 3; ++i) {
      if (r->need[i] == id) n += r->qty[i];
      // The bar comes from ore at the smith's furnace.
      if (r->need[i] == ItemId::IronBar && id == ItemId::IronOre && w.CountItem(ItemId::IronBar) == 0)
        n += 4;
    }
  if (IsArtifact(id) || IsMineral(id)) {
    const auto end = w.museum.begin() + ClampInt(w.museumN, 0, kMuseumSlots);
    if (std::find(w.museum.begin(), end, id) == end) n += 1;
  }
  return static_cast<int>(std::clamp<int64_t>(n, 0, std::numeric_limits<int>::max()));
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
  int64_t n = 0;
  std::array<int, size_t(ItemId::COUNT)> reserved{};
  std::array<bool, size_t(ItemId::COUNT)> init{};
  for (const auto& s : w.inv) {
    if (s.count <= 0) continue;
    const size_t idx = size_t(s.id);
    if (idx >= reserved.size()) continue;
    if (w.ValueOf(s.id, ItemFreshnessDays(s.id, s.day, w.AbsDay()), s.quality) <= 0) continue;
    if (!init[idx]) {
      reserved[idx] = AutoQuestNeed(w, s.id);
      init[idx] = true;
    }
    const int keep = std::min(s.count, reserved[idx]);
    reserved[idx] -= keep;
    n += s.count - keep;
  }
  return static_cast<int>(std::min<int64_t>(std::numeric_limits<int>::max(), n));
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
        if (w.ValueOf(s.id, ItemFreshnessDays(s.id, s.day, w.AbsDay()), s.quality) <= 0) continue;
    }
    const int others = std::max(0, w.CountItem(s.id) - s.count);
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
  mem.forageN = 0;
  mem.talkN = 0;
  mem.farmN = 0;
  mem.smithN = 0;
  mem.carpN = 0;
  mem.woodN = 0;
  mem.legendN = 0;
  mem.islandN = 0;
  mem.giftDay = -1;
  mem.soldZhen = false;
  mem.openedShop = false;
}

ItemId AutoSeasonSeed(const World& w) {
  const Season season = GetSeason(w.clock.day);
  for (int pass = 0; pass < 2; ++pass)
    for (int c = 1; c < (int)CropId::COUNT; ++c) {
      const auto id = static_cast<CropId>(c);
      if (!CropGrowsIn(id, season) || (pass == 0 && w.HasGrownCrop(id))) continue;
      const ItemId seed = CropSeedOf(id);
      if (seed != ItemId::None && w.CountItem(seed) > 0) return seed;
    }
  return ItemId::None;
}

int AutoSeasonSeedCount(const World& w) {
  int n = 0;
  for (int c = 1; c < (int)CropId::COUNT; ++c)
    if (CropGrowsIn(static_cast<CropId>(c), GetSeason(w.clock.day)))
      n += w.CountItem(CropSeedOf(static_cast<CropId>(c)));
  return n;
}

int AutoFreshSellCount(const World& w) {
  std::array<int64_t, size_t(ItemId::COUNT)> nonFresh{};
  for (const auto& s : w.inv) {
    if (s.count <= 0) continue;
    const size_t idx = size_t(s.id);
    if (idx >= nonFresh.size()) continue;
    if (!ZhenAccepts(s.id, s.day, w.AbsDay()))
      nonFresh[idx] += s.count;
  }
  int64_t n = 0;
  std::array<int, size_t(ItemId::COUNT)> reserved{};
  std::array<bool, size_t(ItemId::COUNT)> init{};
  for (const auto& s : w.inv) {
    if (s.count <= 0 || !ZhenAccepts(s.id, s.day, w.AbsDay())) continue;
    const size_t idx = size_t(s.id);
    if (idx >= reserved.size()) continue;
    if (!init[idx]) {
      const int64_t rem = std::max<int64_t>(0, int64_t(AutoQuestNeed(w, s.id)) - nonFresh[idx]);
      reserved[idx] = static_cast<int>(std::min<int64_t>(std::numeric_limits<int>::max(), rem));
      init[idx] = true;
    }
    const int keep = std::min(s.count, reserved[idx]);
    reserved[idx] -= keep;
    n += s.count - keep;
  }
  return static_cast<int>(std::min<int64_t>(std::numeric_limits<int>::max(), n));
}

template <size_t N, class CellPosFn>
AutoGoal AutoFarmGridGoal(World& w, const std::array<FarmTile, N>& grid, CellPosFn&& cell,
                          const char* harvestWhy, const char* waterWhy,
                          const char* plantWhy, const char* tillWhy) {
  const int seasonalSeeds = AutoSeasonSeedCount(w);
  int emptyTilled = 0;
  int harvestI = -1, waterI = -1, plantI = -1, tillI = -1;
  for (int i = 0; i < (int)grid.size(); ++i) {
    const auto& t = grid[i];
    if (w.FarmReady(t)) {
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
  if (harvestI >= 0 && AutoCountSlots(w) < kInvSlots - 1 && w.stamina > 4.f) {
    return Go(cell(harvestI), true, harvestWhy);
  }
  if (waterI >= 0 && w.stamina > 12.f) {
    return Go(cell(waterI), true, waterWhy);
  }
  if (plantI >= 0 && seasonalSeeds > 0 && w.stamina > 4.f) {
    const ItemId seed = AutoSeasonSeed(w);
    if (seed != ItemId::None) AutoSelectHotbar(w, seed);
    return Go(cell(plantI), true, plantWhy);
  }
  if (tillI >= 0 && seasonalSeeds > emptyTilled && w.stamina > 10.f) {
    return Go(cell(tillI), true, tillWhy);
  }
  return {};
}

AutoGoal AutoFarmGoal(World& w, AutoMem& mem) {
  (void)mem;
  return AutoFarmGridGoal(
      w, w.farm, [&](int i) { return FarmCellPos(i % kFarmCols, i / kFarmCols, w.layoutId); },
      "收获", "浇水", "下种", "锄地");
}

AutoGoal AutoRockGoal(World& w, AutoMem& mem) {
  if (!w.tide.flatsWalkable) return {};
  const int n = (int)w.rocks.size();
  if (n <= 0) return {};
  const float wl = w.WaterlineY();

  // Unfinished flip must be put back before anything else (even sleep).
  for (int i = 0; i < n; ++i) {
    const auto& r = w.rocks[i];
    if (r.pos.y < wl) continue;
    if (r.flipped && !r.replaced) return Go(r.pos, true, "放石");
  }

  if (w.stamina < 20.f || mem.rockN >= 4 || AutoCountSlots(w) >= kInvSlots - 1) return {};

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
  if (AutoCountSlots(w) >= kInvSlots - 1 || w.stamina < 12.f) return {};
  if (w.inBoat) {
    for (const auto& p : w.plots)
      if ((p.kind == PlotKind::CrabCage || p.kind == PlotKind::Longline) &&
          (p.ruined || !p.occupied || p.growth >= 0.98f))
        return Go(p.pos, true, "赶海");
    return {};
  }
  if (!w.tide.flatsWalkable) return {};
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
  if (w.CountItem(ItemId::Clam) < AutoCookingNeed(w, ItemId::Clam))
    for (const auto& p : w.plots)
      if (p.kind == PlotKind::ClamBed && p.pos.y >= w.WaterlineY() - 2.f &&
          ((!p.occupied && w.CountItem(ItemId::SeedClam) > 0) || p.ruined ||
           (p.occupied && p.growth >= 0.98f)))
        return Go(p.pos, true, "赶海");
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
  if (HasFlag(w.flags, Flag::PoToldShellBed) && w.shellDigsToday < 4) consider(ShellBed(w.layoutId).pos);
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
      w.scene != Scene::Saloon && w.scene != Scene::Island && w.scene != Scene::Desert)
    return {};
  auto tryTalk = [&](const Npc& n, const char* why) -> AutoGoal {
    if (!NpcOnMap(n) || n.lastTalkDay == w.AbsDay()) return {};
    const auto it = w.Query(n.pos);
    if (it.kind != InteractKind::Npc || it.index < 0 || w.npcs[it.index].id != n.id) return {};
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
    if (best && score >= bestScore) continue;
    if (tryTalk(n, "交谈").op == AutoOp::Idle) continue;
    best = &n;
    bestScore = score;
  }
  if (best) return Go(best->pos, true, NpcName(best->id));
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
  const float baseMin = std::isfinite(w.clock.minute) ? std::max(0.f, w.clock.minute) : 0.f;
  const float wait = std::isfinite(next.minutesToNextLow)
                         ? std::clamp(next.minutesToNextLow + 8.f, 0.f, float(kMinutesPerDay * 2))
                         : 8.f;
  float m = baseMin + wait;
  int add = 0;
  if (m >= float(kMinutesPerDay)) {
    add = int(std::floor(m / float(kMinutesPerDay)));
    m -= float(add) * float(kMinutesPerDay);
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
  if (AutoCountSlots(w) < kInvSlots - 6) return false;
  bool did = false;
  const int sel = w.hotbarSel;
  for (int i = 0; i < kInvSlots; ++i) {
    if (w.inv[i].count > 0 && w.inv[i].id == ItemId::Trash) {
      w.inv[i] = InvSlot{};
      did = true;
    }
  }
  static const auto recipeResults = [] {
    std::array<bool, size_t(ItemId::COUNT)> table{};
    int recipeN = 0;
    const Recipe* recipes = Recipes(&recipeN);
    for (int r = 0; r < recipeN; ++r) {
      const size_t idx = size_t(recipes[r].result);
      if (idx < table.size()) table[idx] = true;
    }
    return table;
  }();
  for (int i = 0; i < kInvSlots; ++i) {
    if (AutoCountSlots(w) < kInvSlots - 6) break;
    if (w.inv[i].count <= 0) continue;
    const ItemId id = w.inv[i].id;
    const size_t idx = size_t(id);
    const bool food = IsCookFood(id) || (idx < recipeResults.size() && recipeResults[idx]);
    if (!food) continue;
    while (AutoCountSlots(w) >= kInvSlots - 6 && AutoFreeCount(w, id) > 0 &&
           AutoSelectHotbar(w, id) && w.TryEatSelected(nullptr))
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
  if (AutoBuildMachines(w, log)) did = true;
  if (w.scene == Scene::Home && w.HasPendingMeteorShard() && w.TryCollectMeteorShard(&msg)) {
    did = true;
    if (log) {
      if (!log->empty()) *log += " ";
      *log += msg;
    }
  }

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

  const bool festivalDue = IsFestivalDay(w.clock.day) && w.festLootDay != w.AbsDay() &&
                           minute >= 15 * 60 + 30 && minute < 22 * 60;
  if (festivalDue && w.scene != Scene::Overworld) return leave();

  // —— interiors ——
  if (w.scene == Scene::Home) {
    if (tired || late || mem.sleepLow) return Go(InteriorBed().pos, true, "睡觉");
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
    if (AutoCountSlots(w) >= kInvSlots - 1) return leave();
    for (const auto& p : w.AnimalPresences()) {
      if (p.scene != Scene::Coop) continue;
      if (p.ref.index < 0 || p.ref.index >= (int)w.coopAnimals.size()) continue;
      const auto& a = w.coopAnimals[size_t(p.ref.index)];
      if (a.CanCare() && (!a.fed || a.produceReady)) return Go(p.pos, true, "鸡舍");
    }
    return leave();
  }
  if (w.scene == Scene::Barn) {
    if (AutoCountSlots(w) >= kInvSlots - 1) return leave();
    for (const auto& p : w.AnimalPresences()) {
      if (p.scene != Scene::Barn) continue;
      if (p.ref.index < 0 || p.ref.index >= (int)w.barnAnimals.size()) continue;
      const auto& a = w.barnAnimals[size_t(p.ref.index)];
      if (a.CanCare() && (!a.fed || a.produceReady)) return Go(p.pos, true, "牲口");
    }
    return leave();
  }
  // Legends: cast at the landmark when already in its scene.
  const FishSpotDef* legend = mem.legendN < 8 && w.SkillLevel(SkillId::Fishing) >= 6 && !tired ? AutoLegendSpot(w) : nullptr;
  if (legend && legend->scene == w.scene) return Go(legend->place.pos, true, "传奇鱼");

  // The 25th secret note waits on the first floor of the 深穴 (desert → cave).
  const bool deepNote = w.secretNotes[kSecretNoteN - 1] == 0;
  if (w.scene == Scene::Island || w.scene == Scene::Desert) {
    const auto talk = AutoTalkGoal(w, mem, 6);
    if (talk.op != AutoOp::Idle) return talk;
  }
  if (w.scene == Scene::Desert) {
    if (deepNote && !legend) return Go(w.PlayPlace(InteractKind::SkullDoor).pos, true, "深穴");
    return leave();
  }
  if (w.scene == Scene::Skull) return leave();
  if (w.scene == Scene::Volcano) {
    if (tired || w.hp < 28.f || mem.mineN >= 24) return leave();
    if (w.mineFloor >= kVolcanoFloors) return Go(w.PlayPlace(InteractKind::Forge).pos, true, "打造");
    if (w.mineFloor >= 3 && !w.lavaWet)
      return Go(w.PlayPlace(InteractKind::LavaKettleUse).pos, true, "浇熔岩");
    return Go(InteriorLadder().pos, true, "下矿");
  }
  if (w.scene == Scene::Mine) {
    const bool notesLeft = w.mineKind == MineKind::Town && w.mineFloor < kMineTownFloors;
    if (w.hp < 28.f || mem.mineN >= (notesLeft ? 30 : 12) || tired) return leave();
    const int unlockedElev =
        HasFlag(w.flags, Flag::HasElevator) ? std::max(w.mineElevator, 10) : w.mineElevator;
    if (w.mineKind == MineKind::Town && notesLeft && w.mineFloor == 1 && unlockedElev >= 5)
      return Go(w.PlayPlace(InteractKind::Elevator).pos, true, "电梯");
    // A few hits per floor, then down: the secret notes sit on every fifth
    // landing to floor 120, and a full clear of each floor never got past 12.
    const int perFloor = !notesLeft ? 99 : (w.mineFloor % 10 == 0 ? 8 : 4);
    if (mem.floorActs < perFloor) {
      // Rocks before mobs once the notes are in: deep mobs end the trip early
      // and the rocks carry the 潮石 the mineral cabinet still needs.
      if (!notesLeft)
        for (const auto& r : w.mineRocks)
          if (!r.broken) return Go(r.pos, true, "挖矿");
      for (const auto& m : w.mineMobs)
        if (!m.dead && !m.fled) return Go(m.pos, true, "打怪");
      for (const auto& r : w.mineRocks)
        if (!r.broken) return Go(r.pos, true, "挖矿");
    }
    return Go(InteriorLadder().pos, true, "下矿");
  }
  if (w.scene == Scene::Wizard) {
    if (!HasFlag(w.flags, Flag::WizardMet) && w.CountItem(ItemId::PrismShard) > 0)
      return Go(w.PlayPlace(InteractKind::DarkShrine).pos, true, "暗殿");
    return leave();
  }
  if (w.scene == Scene::Hutch) {
    if (!(w.achBits & (1ull << 32))) {
      if (w.hutchCritter == ItemId::None) {
        if (AutoSelectHotbar(w, ItemId::Slime) || AutoSelectHotbar(w, ItemId::SlimeEgg))
          return Go(InteriorHutchPen().pos, true, "潮池");
      } else if (w.hutchReady) return Go(InteriorHutchPen().pos, true, "潮池");
    }
    return leave();
  }
  if (w.scene == Scene::Smith) {
    if (mem.smithN < 24 && AutoSmithWork(w)) return Go(InteriorAnvil().pos, true, "开潮石");
    return leave();
  }
  if (w.scene == Scene::Island) {
    mem.islandDay = w.AbsDay();
    if (w.walnuts < kWalnutGoal && AutoCountSlots(w) < kInvSlots && mem.islandN < 40)
      return Go(w.PlayPlace(InteractKind::WalnutBush).pos, true, "金潮果");
    if (w.walnuts >= 30 && w.qiQuests < 4 && mem.islandN < 44)
      return Go(w.PlayPlace(InteractKind::QiBoard).pos, true, "雾灯人");
    if (w.walnuts >= 10 && !(w.achBits & (1ull << 33)) && w.CountItem(ItemId::PrismShard) > 0 &&
        w.stamina > 35.f && w.hp > 50.f && mem.mineN < 14)
      return Go(w.PlayPlace(InteractKind::VolcanoDoor).pos, true, "火礁");
    return leave();
  }
  if (w.scene == Scene::Movie) {
    if (!HasFlag(w.flags, Flag::HasMovie) && mem.movieDay != w.AbsDay())
      return Go(w.PlayPlace(InteractKind::MovieSeat).pos, true, "看电影");
    return leave();
  }
  if (w.scene == Scene::Carpenter) {
    // Wood first (ten a time from the pile), then one build step per talk at the
    // desk (金钟 kit first, then 暖棚 → 骡 → 潮沫棚 → 房子).
    if (AutoNeedsWood(w) && w.CountItem(ItemId::Wood) < 60 && w.money >= 1500 && mem.woodN < 6)
      return Go(InteriorWoodPile().pos, true, "买木");
    if (AutoBuildingsLeft(w) && mem.carpN < 3) return Go(InteriorDesk().pos, true, "木工");
    return leave();
  }
  if (w.scene == Scene::Hall || w.scene == Scene::Museum) return leave();
  if (w.scene == Scene::Greenhouse) {
    AutoGoal gh = AutoFarmGridGoal(
        w, w.ghFarm, [](int i) { return GhCellPos(i % kGhCols, i / kGhCols); },
        "暖棚", "暖棚", "暖棚", "暖棚");
    if (gh.op != AutoOp::Idle) return gh;
    return leave();
  }
  if (w.scene != Scene::Overworld) return leave();

  // —— overworld: survival (finish open rocks before resting) ——
  {
    AutoGoal rock = AutoRockGoal(w, mem);
    if (rock.op != AutoOp::Idle && rock.why && std::strcmp(rock.why, "放石") == 0) return rock;
  }
  // —— boat: set the empty crab cages / long lines (the only crab and plain-fish
  // source for the 公所 sea bundle), then tie up again ——
  {
    bool emptyCage = false;
    for (const auto& p : w.plots)
      if (!p.occupied && !p.ruined &&
          (p.kind == PlotKind::CrabCage || p.kind == PlotKind::Longline))
        emptyCage = true;
    bool readyCage = false;
    for (const auto& p : w.plots)
      if ((p.kind == PlotKind::CrabCage || p.kind == PlotKind::Longline) &&
          (p.ruined || (p.occupied && p.growth >= 0.98f))) readyCage = true;
    if (w.hasBoat && !w.inBoat && (emptyCage || readyCage) && AutoCountSlots(w) < kInvSlots - 1 && w.stamina > 20.f && minute < 17 * 60)
      return Go(BoatDock(w.layoutId).pos, true, "上船");
    if (w.inBoat) {
      AutoGoal sea = AutoForageGoal(w, mem);
      if (sea.op != AutoOp::Idle) return sea;
      return Go(BoatDock(w.layoutId).pos, true, "下船");
    }
  }


  // —— legend fish: go to whichever landmark has an uncaught legend biting ——
  if (legend) {
    switch (legend->scene) {
      case Scene::Overworld: return Go(legend->place.pos, true, "传奇鱼");
      case Scene::Mine: return Go(MineEntrance(w.layoutId).pos, true, "潮窟");
      case Scene::Sewer: return Go(w.PlayPlace(InteractKind::SewerStatue).pos, true, "水道");
      case Scene::Desert:
        if (HasFlag(w.flags, Flag::HasBus))
          return Go(w.PlayPlace(InteractKind::SkullDoor).pos, true, "荒滩车");
        break;
      default: break;
    }
  }

  // —— festivals: every stall visit is its own achievement (and 灯会 gives 红线) ——
  if (IsFestivalDay(w.clock.day) && minute >= 16 * 60 && minute < 22 * 60 &&
      w.festLootDay != w.AbsDay())
    return Go(FestivalStallPlace(w.layoutId).pos, true, "灯会");
  if (tired) {
    // A tired afternoon on a festival day is a nap until the stall opens.
    mem.sleepFest = IsFestivalDay(w.clock.day) && w.festLootDay != w.AbsDay() && minute < 16 * 60;
    mem.sleepLow = !mem.sleepFest && !low && w.tide.minutesToNextLow > 70.f;
    return Go(HomeRect(w.layoutId).pos, true, "回家");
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

  if (IsTravelCartDay(w.clock.day) && w.money >= 30 && AutoCountSlots(w) < kInvSlots - 1) {
    bool needSeed = w.SkillLevel(SkillId::Farming) < 10 && AutoSeasonSeedCount(w) == 0;
    for (int c = 1; c < (int)CropId::COUNT; ++c) {
      const CropId crop = static_cast<CropId>(c);
      if (!CropAnySeason(crop) && CropSeasonOf(crop) == GetSeason(w.clock.day) &&
          !w.HasGrownCrop(crop) && w.CountItem(CropSeedOf(crop)) == 0) needSeed = true;
    }
    for (const auto& bundle : w.bundles)
      for (int i = 0; i < kBundleSlots && !bundle.done; ++i)
        if (!bundle.have[i])
          for (int c = 1; c < (int)CropId::COUNT; ++c) {
            const auto crop = static_cast<CropId>(c);
            if (CropHarvestOf(crop) == bundle.need[i] &&
                CropGrowsIn(crop, GetSeason(w.clock.day)) &&
                w.CountItem(CropSeedOf(crop)) == 0) needSeed = true;
          }
    if (GetSeason(w.clock.day) == Season::Spring && !w.HasCookedRecipe(10) &&
        w.CountItem(ItemId::SeedGreens) == 0 && w.CountItem(ItemId::CropGreens) == 0) needSeed = true;
    if (needSeed) return Go(TravelCartPlace(w.layoutId).pos, true, "货郎");
  }


  if (w.clock.year >= 3 && w.grandpaCandles < 4 && w.GrandpaScore() >= 16)
    return Go(w.PlayPlace(InteractKind::GrandpaShrine).pos, true, "外婆龛");

  // —— museum: 潮石 → minerals (one smith trip a day, daytime) ——
  if (mem.smithN == 0 && AutoSmithWork(w) && minute >= 9 * 60 && minute < 18 * 60)
    return Go(SmithRect(w.layoutId).pos, true, "铁匠铺");

  // —— 外岛: 金潮果 and the 雾灯人 board, every few days once 阿强's boat is ready ——
  if (w.hasBoat && w.forecast.weather != Weather::Typhoon &&
      (w.walnuts < kWalnutGoal || w.qiQuests < 4 ||
       (!(w.achBits & (1ull << 33)) && w.CountItem(ItemId::PrismShard) > 0) ||
       w.HeartsOfNpc(NpcId::Parrot) < kFriendHeartMax ||
       w.HeartsOfNpc(NpcId::QQ) < kFriendHeartMax) && w.AbsDay() - mem.islandDay >= 3 &&
      minute >= 8 * 60 && minute < 15 * 60 && AutoCountSlots(w) < kInvSlots - 2)
    return Go(w.PlayPlace(InteractKind::IslandWarp).pos, true, "远礁");

  // —— 荒滩车 to the desert once the bus runs, for the 深穴 note ——
  if (deepNote && HasFlag(w.flags, Flag::HasBus) && minute >= 8 * 60 && minute < 17 * 60 &&
      w.hp > 50.f)
    return Go(w.PlayPlace(InteractKind::SkullDoor).pos, true, "荒滩车");

  // —— one film with a villager (影院 achievement) ——
  if (!HasFlag(w.flags, Flag::HasMovie) && mem.movieDay < 0 && minute >= 12 * 60 && minute < 18 * 60)
    return Go(w.PlayPlace(InteractKind::MovieDoor).pos, true, "影院");

  // —— carpenter: build chain ending in the golden clock (weekly, cash-gated) ——
  if (AutoNeedsWood(w) && w.money >= 1500 && w.AbsDay() - mem.carpDay >= 7 &&
      minute >= 9 * 60 && minute < 17 * 60)
    return Go(CarpenterRect(w.layoutId).pos, true, "木匠铺");

  if (!HasFlag(w.flags, Flag::WizardMet) && w.CountItem(ItemId::PrismShard) > 0 &&
      minute >= 8 * 60 && minute < 18 * 60)
    return Go(w.PlayPlace(InteractKind::WizardDoor).pos, true, "巫师塔");
  if (HasFlag(w.flags, Flag::HasHutch) && !(w.achBits & (1ull << 32)) &&
      ((w.hutchCritter == ItemId::None &&
        (w.CountItem(ItemId::Slime) > 0 || w.CountItem(ItemId::SlimeEgg) > 0)) || w.hutchReady))
    return Go(HutchRect(w.layoutId).pos, true, "潮沫棚");

  // Finish collection ingredients before an optional fishing/mining trip
  // consumes all the stamina. A daily cap still leaves time for other loops.
  if (mem.forageN < 6 &&
      (w.CountItem(ItemId::Clam) < AutoCookingNeed(w, ItemId::Clam) ||
       w.CountItem(ItemId::Seaweed) < AutoCookingNeed(w, ItemId::Seaweed))) {
    const auto forage = AutoForageGoal(w, mem);
    if (forage.op != AutoOp::Idle) return forage;
  }

  const bool needFirstMine =
      !HasFlag(w.flags, Flag::EnteredMine) && mem.mineN == 0 && w.hp > 35.f && minute < 19 * 60;
  // —— fish early so it is not starved by animals/mine ——
  const int fishCap = needFirstMine ? 3 : 6;
  const float fishMinStamina = needFirstMine ? 38.f : 22.f;
  if (mem.fishN < fishCap && w.stamina > fishMinStamina && AutoCountSlots(w) < kInvSlots - 1 &&
      AutoSeaFishNow(w)) {
    if (w.CountItem(ItemId::BaitDeluxe) > 0)
      AutoSelectHotbar(w, ItemId::BaitDeluxe);
    else if (w.CountItem(ItemId::Bait) > 0)
      AutoSelectHotbar(w, ItemId::Bait);
    return Go(FishSpotPlace(w.layoutId).pos, true, "钓鱼");
  }

  // —— combat / mine (before forage so sand-digging cannot starve it) ——
  const int mineOpenMin = needFirstMine ? 5 * 60 : 7 * 60;
  if (mem.mineN < (w.mineFloor < kMineTownFloors ? 24 : 10) && w.stamina > 28.f && w.hp > 35.f &&
      minute >= mineOpenMin && minute < 19 * 60) {
    if (w.CountItem(ItemId::WeaponPole) > 0) AutoSelectHotbar(w, ItemId::WeaponPole);
    else if (w.weaponEq == ItemId::None && w.CountItem(ItemId::Sword) > 0)
      AutoSelectHotbar(w, ItemId::Sword);
    return Go(MineEntrance(w.layoutId).pos, true, "潮窟");
  }

  // —— animals (skip when pack cannot take produce) ——
  if (AutoCountSlots(w) < 18) {
    for (const auto& p : w.AnimalPresences()) {
      const auto& herd = p.ref.area == 0 ? w.coopAnimals : w.barnAnimals;
      if (p.ref.index < 0 || p.ref.index >= (int)herd.size()) continue;
      const auto& a = herd[size_t(p.ref.index)];
      if (!a.CanCare() || (a.fed && !a.produceReady)) continue;
      if (p.scene == Scene::Overworld) return Go(p.pos, true, "动物");
      return Go(p.ref.area == 0 ? CoopRect(w.layoutId).pos : BarnRect(w.layoutId).pos, true,
                p.ref.area == 0 ? "鸡舍" : "牲口");
    }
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
  if (invFull && AutoCountSellable(w) > 0) {
    const int fresh = AutoFreshSellCount(w);
    if (fresh > 0 && !mem.soldZhen) {
      const Npc* z = FindNpc(w, NpcId::Zhen);
      if (z && NpcOnMap(*z)) return Go(z->pos, false, "交易");
      return Go(SaloonRect(w.layoutId).pos, true, "交易");
    }
    if (minute >= kShopOpenStartMin && minute <= kShopOpenEndMin)
      return Go(ShopRect(w.layoutId).pos, true, "开铺");
    return Go(ShippingBinPlace(w.layoutId).pos, true, "出货");
  }
  if (!mem.soldZhen && AutoFreshSellCount(w) >= 3 && minute >= 10 * 60 && minute < 19 * 60) {
    const Npc* z = FindNpc(w, NpcId::Zhen);
    if (z && NpcOnMap(*z)) return Go(z->pos, false, "交易");
    return Go(SaloonRect(w.layoutId).pos, true, "交易");
  }
  if (AutoCountSellable(w) >= 8 && minute >= 11 * 60) {
    if (minute >= kShopOpenStartMin && minute <= kShopOpenEndMin)
      return Go(ShopRect(w.layoutId).pos, true, "开铺");
    return Go(ShippingBinPlace(w.layoutId).pos, true, "出货");
  }

  // —— farm again if still work left ——
  {
    AutoGoal farm = AutoFarmGoal(w, mem);
    if (farm.op != AutoOp::Idle) return farm;
  }

  // —— machines (placed on walkable Overworld tiles) ——
  if (AutoCountSlots(w) < kInvSlots - 1) {
    for (int i = 0; i < (int)w.machines.size(); ++i) {
      const auto& m = w.machines[i];
      if (m.output == ItemId::None || m.readyDay > w.AbsDay()) continue;
      if (!w.CanWalk(m.pos)) continue;
      const auto q = w.Query(m.pos, true);
      if (q.index != i) continue;
      if (q.kind == InteractKind::Keg || q.kind == InteractKind::Jar ||
          q.kind == InteractKind::Hive || q.kind == InteractKind::Tapper ||
          q.kind == InteractKind::MushroomBox || q.kind == InteractKind::RecycleBin)
        return Go(m.pos, true, "收机器");
    }
  }

  // —— fruit / pond ——
  if (AutoCountSlots(w) < kInvSlots - 1) {
    const Season season = GetSeason(w.clock.day);
    for (int i = 0; i < (int)w.fruitTrees.size(); ++i) {
      const auto& t = w.fruitTrees[i];
      if (t.stage >= 3 &&
          ((!t.harvested && FruitTreeSeason(i) == season) ||
           (t.tapped && t.sapReadyAbsDay >= 0 && w.AbsDay() >= t.sapReadyAbsDay)))
        return Go(t.pos, true, "果树");
    }
  }
  if (w.pondRoe && AutoCountSlots(w) <= kInvSlots - 2)
    return Go(FishPondPlace(w.layoutId).pos, true, "鱼塘");
  if (w.pondFish == ItemId::None && w.CountItem(ItemId::Fish) > AutoCookingNeed(w, ItemId::Fish)) {
    AutoSelectHotbar(w, ItemId::Fish);
    return Go(FishPondPlace(w.layoutId).pos, true, "鱼塘");
  }

  // —— shop open once ——
  if (!w.shopOpenToday && !mem.openedShop && minute >= kShopOpenStartMin &&
      minute <= kShopOpenEndMin)
    return Go(ShopRect(w.layoutId).pos, true, "开铺");

  // —— NPC interaction (capped; do not flood the day) ——
  {
    AutoGoal talk = AutoTalkGoal(w, mem, 4);
    if (talk.op != AutoOp::Idle) return talk;
  }


  if (HasFlag(w.flags, Flag::HasGreenhouse)) {
    const bool canHarvest = AutoCountSlots(w) < kInvSlots - 1 && w.stamina > 4.f;
    const bool canWater = w.stamina > 12.f;
    for (int i = 0; i < (int)w.ghFarm.size(); ++i) {
      const auto& t = w.ghFarm[i];
      if ((canHarvest && w.FarmReady(t)) ||
          (canWater && t.tilled && t.crop != CropId::None && !t.watered))
        return Go(GreenhouseRect(w.layoutId).pos, true, "暖棚");
    }
  }

  // —— cash remaining sellables ——
  if (AutoCountSellable(w) >= 2) {
    std::string msg;
    AutoSellSurplus(w, true, &msg);
    AutoSellSurplus(w, false, &msg);
    if (AutoCountSellable(w) >= 2) return Go(ShippingBinPlace(w.layoutId).pos, true, "出货");
  }

  if (late) {
    mem.sleepLow = !low && w.tide.minutesToNextLow > 60.f;
    return Go(HomeRect(w.layoutId).pos, true, "回家");
  }
  if (!low && w.tide.minutesToNextLow > 90.f && minute >= 17 * 60 &&
      (mem.legendN >= 8 || AutoNextLegendMinuteToday(w) < 0)) {
    mem.sleepLow = true;
    return Go(HomeRect(w.layoutId).pos, true, "睡到退潮");
  }

  // one more talk if still early and quiet
  if (minute < 16 * 60) {
    AutoGoal talk = AutoTalkGoal(w, mem, 6);
    if (talk.op != AutoOp::Idle) return talk;
  }

  if (!w.sitting) return Go(DikeSit(w.layoutId).pos, true, "看海");
  return {};
}

std::string AutoAct(World& w, AutoMem& mem, const Interactable& it, const char* why,
                    AutoRunStats* stats, std::string* log) {
  std::string result;
  Interactable target = it;
  // A coordinate can represent several animals in an old save. Re-resolve the
  // first pending nearby animal for an animal-care goal, rather than repeatedly
  // acting on Query's already-cared-for representative at that coordinate.
  const bool animalGoal = why && (std::strcmp(why, "鸡舍") == 0 ||
      std::strcmp(why, "牲口") == 0 || std::strcmp(why, "动物") == 0);
  if (animalGoal) {
    for (const auto& p : w.AnimalPresences()) {
      if (p.scene != w.scene || Dist(w.player, p.pos) > p.radius) continue;
      const auto& herd = p.ref.area == 0 ? w.coopAnimals : w.barnAnimals;
      if (p.ref.index < 0 || p.ref.index >= (int)herd.size()) continue;
      const auto& a = herd[size_t(p.ref.index)];
      if (!a.CanCare() || (a.fed && !a.produceReady)) continue;
      target = {InteractKind::Animal, p.pos, p.radius, a.CanCollect() ? "收" : "喂",
                AnimalName(a.kind), p.ref.index, p.ref.area};
      result = w.ActAnimalAt(p.ref, w.player, nullptr);
      AutoAfterAct(w, mem, target, result, why, stats, log);
      return result;
    }
  }
  if (it.kind == InteractKind::Elevator && why && std::strcmp(why, "电梯") == 0) {
    const int unlockedElev =
        HasFlag(w.flags, Flag::HasElevator) ? std::max(w.mineElevator, 10) : w.mineElevator;
    const int targetFloor = (unlockedElev / 5) * 5;
    if (targetFloor >= 5 && w.TryTakeMineElevator(targetFloor, &result)) mem.floorActs = 0;
  } else if (it.kind == InteractKind::ShippingBin) {
    // Ship only surplus, even when the current hotbar holds a unique reward.
    for (int i = 0; i < kInvSlots; ++i) {
      const ItemId id = w.inv[i].id;
      const int slotCount = w.inv[i].count;
      if (slotCount <= 0 ||
          w.ValueOf(id, ItemFreshnessDays(id, w.inv[i].day, w.AbsDay()), w.inv[i].quality) <= 0)
        continue;
      const int free = AutoFreeCount(w, id);
      if (free <= 0) continue;
      const int count = std::min(slotCount, free);
      if (i < kHotbarSlots) {
        w.hotbarSel = i;
      } else {
        std::swap(w.inv[0], w.inv[i]);
        w.hotbarSel = 0;
      }
      w.TryShipSelected(&result, count);
      break;
    }
  } else {
    result = w.Act(it, nullptr);
  }
  AutoAfterAct(w, mem, it, result, why, stats, log);
  return result;
}

void AutoAfterAct(World& w, AutoMem& mem, const Interactable& it, const std::string& r,
                  const char* why, AutoRunStats* stats, std::string* log) {
  AutoRunStats local{};
  if (!stats) stats = &local;
  stats->acts++;
  if (why) {
    if (std::strcmp(why, "收获") == 0 || std::strcmp(why, "浇水") == 0 ||
        std::strcmp(why, "下种") == 0 || std::strcmp(why, "锄地") == 0 ||
        std::strcmp(why, "暖棚") == 0 || std::strcmp(why, "果树") == 0) {
      stats->farms++;
      mem.farmN++;
    } else if (std::strcmp(why, "翻石") == 0) {
      mem.rockN++;
    } else if (std::strcmp(why, "放石") == 0) {
      // Replacing a flipped rock completes the pair without consuming a second flip.
    } else if (std::strcmp(why, "赶海") == 0 || std::strcmp(why, "挖沙") == 0) {
      mem.forageN++;
    } else if (std::strcmp(why, "开潮石") == 0) {
      mem.smithN++;
    } else if (std::strcmp(why, "金潮果") == 0 || std::strcmp(why, "雾灯人") == 0) {
      mem.islandN++;
      // Stop on any refusal (full pack, a daily limit, board not lit).
      if (r.find("又一枚") == std::string::npos && r.find("给了") == std::string::npos)
        mem.islandN = std::strcmp(why, "金潮果") == 0 ? 40 : 44;
    } else if (std::strcmp(why, "看电影") == 0) {
      mem.movieDay = w.AbsDay();
    } else if (std::strcmp(why, "买木") == 0) {
      mem.carpDay = w.AbsDay();
      mem.woodN++;
      if (r.find("买到了") == std::string::npos) mem.woodN = 6;
    } else if (std::strcmp(why, "木工") == 0) {
      mem.carpDay = w.AbsDay();
      mem.carpN++;
      // A "要…" reply means the next step lacks money or material: stop for this week.
      if (r.find("要") != std::string::npos) mem.carpN = 3;
    } else if (std::strcmp(why, "传奇鱼") == 0) {
      mem.legendN++;
      stats->fishes++;
    } else if (std::strcmp(why, "钓鱼") == 0) {
      stats->fishes++;
      mem.fishN++;
    } else if (std::strcmp(why, "打怪") == 0 || std::strcmp(why, "挖矿") == 0 ||
               std::strcmp(why, "下矿") == 0 || std::strcmp(why, "潮窟") == 0 ||
               std::strcmp(why, "火礁") == 0) {
      stats->mines++;
      mem.mineN++;
      // A ladder or a fresh entry generates a new floor (also at the bottom).
      if (std::strcmp(why, "下矿") == 0 || std::strcmp(why, "潮窟") == 0 ||
          std::strcmp(why, "火礁") == 0)
        mem.floorActs = 0;
      else
        mem.floorActs++;
      if (std::strcmp(why, "火礁") == 0 && w.scene != Scene::Volcano)
        mem.mineN = std::max(mem.mineN, 14);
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
    if (mem.sleepFest && w.clock.minute < 16 * 60) {
      w.AdvanceTo(16 * 60 + 5.f, 0);
      w.sitting = false;
    } else if (mem.sleepLow) {
      AutoSleepLow(w);
    } else {
      AutoSleepDawn(w);
    }
    mem.sleepLow = false;
    mem.sleepFest = false;
    return;
  }
  if (r == "talk") {
    stats->talks++;
    mem.talkN++;
    NpcId id = NpcId::Chen;
    if (it.index >= 0 && it.index < (int)w.npcs.size()) id = w.npcs[it.index].id;
    w.Talk(id, false);
    // Proposal is the dialog's M key: 12 hearts plus a 红线.
    if (!HasFlag(w.flags, Flag::Married) && w.weddingOn < 0 && CanMarry(id) &&
        w.HeartsOfNpc(id) >= kMarryHearts && w.CountItem(ItemId::Keepsake) > 0) {
      std::string msg;
      w.TryMarry(id, &msg);
    }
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
      else if (!q.completed && q.item != ItemId::None && w.CountItem(q.item) >= std::max(1, q.qty))
        w.TryTurnInQuest(i, &msg);
    }
  }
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
        const int legendMin = (mem.legendN < 8 && w.stamina >= 20.f)
                                  ? AutoNextLegendMinuteToday(w)
                                  : -1;
        if (legendMin >= 0) {
          const float waitMin = std::min(60.f, float(legendMin + 5) - w.clock.minute);
          if (waitMin > 0.f) w.Tick(waitMin / kGameMinutesPerRealSecond, true, 1.f);
        } else {
          AutoSleepDawn(w);
          stats->sleeps++;
        }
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
      AutoAct(w, mem, it, g.why, stats, log);
    }
    w.Tick(2.f / kGameMinutesPerRealSecond, true, w.sitting ? kSitTimeScale : 1.f);
  }
  stats->days = w.AbsDay() - startDay;
  return stats->steps;
}

}  // namespace tide
