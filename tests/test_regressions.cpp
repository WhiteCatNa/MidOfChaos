// High-value regression contracts for data validation and one-shot actions.

#include "Auto.hpp"
#include "Catalog.hpp"
#include "Path.hpp"
#include "World.hpp"
#include "test_paths.hpp"

#include <array>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <limits>
#include <sstream>
#include <string>

#if defined(__unix__) || defined(__APPLE__)
#include <csignal>
#include <sys/resource.h>
#include <sys/wait.h>
#include <unistd.h>
#endif

using namespace tide;

namespace {

int gFails = 0;

#define CHECK(cond)                                                                  \
  do {                                                                               \
    if (!(cond)) {                                                                   \
      std::printf("FAIL %s:%d  %s\n", __FILE__, __LINE__, #cond);                    \
      ++gFails;                                                                      \
    }                                                                                \
  } while (0)

int Occupied(const World& w) {
  int n = 0;
  for (const auto& s : w.inv)
    if (s.count > 0) ++n;
  return n;
}

template <size_t N>
bool SameInventory(const std::array<InvSlot, N>& a,
                   const std::array<InvSlot, N>& b) {
  for (size_t i = 0; i < N; ++i) {
    if (a[i].id != b[i].id || a[i].count != b[i].count || a[i].day != b[i].day ||
        a[i].quality != b[i].quality)
      return false;
  }
  return true;
}

// Fill every slot with a distinct artifact while optionally preserving one
// source item. This makes AddItem failures deterministic and tests rollback.
bool FillInventory(World& w, ItemId keep = ItemId::None) {
  w.inv = {};
  if (keep != ItemId::None && w.AddItem(keep, 1, w.AbsDay()) != 1) return false;
  int next = 0;
  while (Occupied(w) < kInvSlots) {
    const ItemId id = static_cast<ItemId>(static_cast<int>(ItemId::ArtFirst) + next++);
    if (id == keep) continue;
    if (static_cast<int>(id) >= static_cast<int>(ItemId::COUNT)) return false;
    if (w.AddItem(id, 1, w.AbsDay()) != 1) return false;
  }
  return true;
}

Weather ValidWeather(const FishDef& f) {
  if (f.rainOnly) return Weather::Rain;
  if (f.sunOnly) return Weather::Clear;
  return Weather::Cloudy;
}

int SeasonStart(Season s) { return 1 + static_cast<int>(s) * kDaysPerSeason; }

int RelationOf(const World& w, NpcId id) {
  for (const auto& n : w.npcs)
    if (n.id == id) return n.relation;
  return 0;
}

bool SaveReload(const World& source, const char* stem, World* loaded) {
  if (!loaded) return false;
  const std::string path = tide_test::SavePath(stem);
  const bool ok = source.Save(path) && loaded->Load(path);
  std::remove(path.c_str());
  return ok;
}

bool ReadText(const std::string& path, std::string* text) {
  if (!text) return false;
  std::ifstream in(path);
  if (!in) return false;
  std::ostringstream data;
  data << in.rdbuf();
  *text = data.str();
  return in.good() || in.eof();
}

bool WriteText(const std::string& path, const std::string& text) {
  std::ofstream out(path);
  if (!out) return false;
  out << text;
  out.flush();
  return out.good();
}

bool RemoveRecord(std::string* data, const std::string& prefix) {
  if (!data) return false;
  const std::string needle = "\n" + prefix;
  const size_t marker = data->find(needle);
  if (marker == std::string::npos) return false;
  const size_t begin = marker + 1;
  const size_t end = data->find('\n', begin);
  data->erase(begin, end == std::string::npos ? std::string::npos : end - begin + 1);
  return true;
}

bool DuplicateRecord(std::string* data, const std::string& prefix) {
  if (!data) return false;
  const std::string needle = "\n" + prefix;
  const size_t marker = data->find(needle);
  if (marker == std::string::npos) return false;
  const size_t begin = marker + 1;
  const size_t end = data->find('\n', begin);
  if (end == std::string::npos) return false;
  const std::string line = data->substr(begin, end - begin + 1);
  data->insert(end + 1, line);
  return true;
}

void PlaceAtFishSpot(World& w, FishSpotKind kind) {
  for(const auto& spot:FishSpots(w.layoutId))if(spot.water==kind){w.scene=spot.scene;w.player=spot.place.pos;return;}
  CHECK(false);
}

void ConfigureFishWorld(World& w, int index) {
  const FishDef f = FishOf(index);
  w.clock.day = SeasonStart(f.season);
  w.clock.minute = static_cast<float>(f.t0);
  w.forecast.weather = ValidWeather(f);
  PlaceAtFishSpot(w, f.spot);
  w.skillXp[static_cast<int>(SkillId::Fishing)] = 10000;
  w.toolTier[static_cast<int>(ToolId::Rod)] = 4;
}

}  // namespace

int main() {
  // Catalog metadata must agree with the authoritative fish table, and every
  // declared valid combination must reject its season/time/weather/location
  // mutations.
  {
    const int n = FishSpeciesCount();
    bool seenSpot[static_cast<int>(FishSpotKind::COUNT)] = {};
    for (int i = 0; i < n; ++i) {
      const FishDef f = FishOf(i);  // FishOf returns a shared scratch object.
      CHECK(f.index == i);
      CHECK(f.name != nullptr && f.name[0] != '\0');
      CHECK(f.season == FishSeason(i));
      CHECK(!f.anySeason);  // all kFish rows, including legends, are seasonal
      CHECK(f.hour0 == FishHourMin(i) && f.hour1 == FishHourMax(i));
      CHECK(f.t0 == f.hour0 * 60 && f.t1 == f.hour1 * 60);
      CHECK(f.spot == FishLocation(i));
      CHECK(f.difficulty == FishDifficulty(i));
      CHECK(f.legendary == FishIsLegend(i));
      CHECK(f.rainOnly == FishNeedsRain(i));
      CHECK(f.sunOnly == FishNeedsSun(i));
      CHECK(!(f.rainOnly && f.sunOnly));
      if (static_cast<int>(f.spot) < static_cast<int>(FishSpotKind::COUNT))
        seenSpot[static_cast<int>(f.spot)] = true;

      const Weather weather = ValidWeather(f);
      const Clock valid{1, SeasonStart(f.season), static_cast<float>(f.t0)};
      CHECK(FishAvailable(i, valid, weather, f.spot));

      Clock before = valid;
      before.minute = static_cast<float>(f.t0 - 1);
      CHECK(!FishAvailable(i, before, weather, f.spot));
      Clock after = valid;
      after.minute = static_cast<float>(f.t1 + 1);
      CHECK(!FishAvailable(i, after, weather, f.spot));

      Clock wrongSeason = valid;
      wrongSeason.day = SeasonStart(static_cast<Season>((static_cast<int>(f.season) + 1) % 4));
      CHECK(!FishAvailable(i, wrongSeason, weather, f.spot));

      const FishSpotKind wrongSpot = static_cast<FishSpotKind>(
          (static_cast<int>(f.spot) + 1) % static_cast<int>(FishSpotKind::COUNT));
      CHECK(!FishAvailable(i, valid, weather, wrongSpot));
      if (f.rainOnly) CHECK(!FishAvailable(i, valid, Weather::Clear, f.spot));
      if (f.sunOnly) CHECK(!FishAvailable(i, valid, Weather::Rain, f.spot));
    }
    for (int i = 0; i < static_cast<int>(FishSpotKind::COUNT); ++i) CHECK(seenSpot[i]);
    CHECK(!FishAvailable(-1, Clock{}, Weather::Clear, FishSpotKind::Ocean));
    CHECK(!FishAvailable(n, Clock{}, Weather::Clear, FishSpotKind::Ocean));
    const FishDef low = FishOf(-1);
    const FishDef high = FishOf(n);
    CHECK(low.index == 0);
    CHECK(high.index == n - 1);
  }

  // Explicit stale IDs and a valid fish made stale by moving to another day.
  {
    World w;
    w.Init(8102);
    w.fishGameId = FishSpeciesCount();
    std::string msg;
    CHECK(!w.TryCatchFish(&msg));
    CHECK(w.fishGameId == -1);

    w.scene = Scene::Overworld;
    PlaceAtFishSpot(w,FishSpotKind::River);
    w.clock.day = 29;  // summer; fish 0 is spring river fish
    w.clock.minute = 8 * 60.f;
    w.forecast.weather = Weather::Clear;
    w.fishGameId = 0;
    const int baitBefore = w.CountItem(ItemId::Bait);
    CHECK(!w.TryCatchFish(nullptr));
    CHECK(w.fishGameId == -1);
    CHECK(w.CountItem(ItemId::Bait) == baitBefore);
  }

  // No-fish context: spring river at midnight has no matching row.
  {
    World w;
    w.Init(8103);
    w.scene = Scene::Overworld;
    w.player = {100.f, 180.f};
    w.clock.day = 1;
    w.clock.minute = 0;
    w.forecast.weather = Weather::Clear;
    w.fishGameId = -1;
    const int baitBefore = w.CountItem(ItemId::Bait);
    std::string msg;
    w.StartFishGame();
    CHECK(w.fishGameId == -1);
    CHECK(!w.TryCatchFish(&msg));
    CHECK(w.fishGameId == -1);
    CHECK(w.CountItem(ItemId::Bait) == baitBefore);
    CHECK(!msg.empty());
    w.TickFishGame(1.f, 1.f);
    CHECK(w.fishGameId == -1);
  }

  // Each legendary fish can be landed once, and replaying the same stale hook
  // cannot mint another fish or alter the caught mask.
  {
    for (int legend = 0; legend < LegendFishCount(); ++legend) {
      const int index = LegendFishIndex(legend);
      CHECK(index >= 0);
      World w;
      w.Init(8200 + static_cast<uint64_t>(legend));
      ConfigureFishWorld(w, index);
      w.inv = {};
      CHECK(w.AddItem(ItemId::Bait, 2, w.AbsDay()) == 2);
      w.fishGameId = index;
      std::string msg;
      CHECK(w.TryCatchFish(&msg));
      const uint32_t caught = w.legendCaught;
      const int fishCount = w.CountItem(FishItem(index));
      CHECK((caught & (1u << legend)) != 0);
      w.fishGameId = index;
      CHECK(!w.TryCatchFish(&msg));
      CHECK(w.legendCaught == caught);
      CHECK(w.CountItem(FishItem(index)) == fishCount);
      CHECK(!msg.empty());
    }
  }

  // Lava is a one-shot route; a kettle is consumed only for the first use and
  // a reusable can is never consumed.
  {
    World kettle;
    kettle.Init(8301);
    kettle.scene = Scene::Volcano;
    kettle.mineFloor = kVolcanoFloors;
    kettle.toolTier[static_cast<int>(ToolId::Can)] = -1;
    kettle.inv = {};
    CHECK(kettle.AddItem(ItemId::LavaKettle, 1, kettle.AbsDay()) == 1);
    CHECK(kettle.TryDouseLava(nullptr));
    CHECK(kettle.lavaWet);
    CHECK(kettle.CountItem(ItemId::LavaKettle) == 0);
    CHECK(!kettle.TryDouseLava(nullptr));

    World can;
    can.Init(8302);
    can.scene = Scene::Volcano;
    can.mineFloor = kVolcanoFloors;
    can.toolTier[static_cast<int>(ToolId::Can)] = 0;
    can.inv = {};
    CHECK(can.AddItem(ItemId::LavaKettle, 1, can.AbsDay()) == 1);
    CHECK(can.TryDouseLava(nullptr));
    CHECK(can.CountItem(ItemId::LavaKettle) == 1);
    CHECK(!can.TryDouseLava(nullptr));
  }

  // A ready hive output is harvested once with flower quality; a repeated
  // interaction starts the next batch but does not duplicate the old honey.
  {
    World w;
    w.Init(8401);
    w.inv = {};
    w.player = {64.f, 248.f};
    CHECK(w.AddItem(ItemId::HiveKit, 1, w.AbsDay()) == 1);
    std::string msg;
    CHECK(w.TryPlaceMachine(MachineKind::Hive, &msg));
    int hive = -1;
    for (int i = 0; i < static_cast<int>(w.machines.size()); ++i)
      if (w.machines[i].kind == MachineKind::Hive) hive = i;
    CHECK(hive >= 0);
    w.hiveHasFlower = true;
    w.machines[hive].output = ItemId::Honey;
    w.machines[hive].readyDay = w.AbsDay();
    CHECK(w.TryHarvestMachine(hive, nullptr));
    const int honey = w.CountItem(ItemId::Honey);
    int flowerHoney = 0;
    for (const auto& s : w.inv)
      if (s.id == ItemId::Honey && s.quality == 2) flowerHoney += s.count;
    CHECK(honey == 1 && flowerHoney == 1);
    CHECK(w.TryHarvestMachine(hive, nullptr));
    CHECK(w.CountItem(ItemId::Honey) == honey);
    CHECK(w.machines[hive].output == ItemId::Honey);
  }

  // Query and Act preserve the concrete machine index when several machines
  // share one kind. Harvesting the second keg must leave the first untouched.
  {
    World w;
    w.Init(8402);
    w.inv = {};
    w.scene = Scene::Overworld;
    w.machines = {
        Machine{MachineKind::Keg, {80.f, 220.f}, ItemId::Fruit, ItemId::Wine,
                w.AbsDay() - 2, w.AbsDay()},
        Machine{MachineKind::Keg, {128.f, 220.f}, ItemId::Fruit, ItemId::Wine,
                w.AbsDay() - 2, w.AbsDay()},
    };
    const Interactable second = w.Query(w.machines[1].pos);
    CHECK(second.kind == InteractKind::Keg);
    CHECK(second.index == 1);
    CHECK(w.Act(second, nullptr).find("收上来") != std::string::npos);
    CHECK(w.CountItem(ItemId::Wine) == 1);
    CHECK(w.machines[0].output == ItemId::Wine);
    CHECK(w.machines[1].output == ItemId::None);
  }

  // A 3x3 crop block below its species growth requirement is not a giant crop.
  {
    World w;
    w.Init(8451);
    const int need = w.GrowNeed(CropId::Melon);
    for (int r = 0; r < 3; ++r)
      for (int c = 0; c < 3; ++c) {
        auto& t = w.farm[r * kFarmCols + c];
        t.crop = CropId::Melon;
        t.stage = need - 1;
        t.giant = false;
      }
    for (int day = 1; day <= 28; ++day) {
      w.clock.day = day;
      w.TryFormGiantCrops(false);
    }
    CHECK(!w.farm[0].giant);
    for (int r = 0; r < 3; ++r)
      for (int c = 0; c < 3; ++c) w.farm[r * kFarmCols + c].stage = need;
    bool formed = false;
    for (int day = 1; day <= 80 && !formed; ++day) {
      w.clock.day = 1 + ((day - 1) % kDaysPerSeason);
      w.TryFormGiantCrops(false);
      formed = w.farm[0].giant;
    }
    CHECK(formed);
  }

  // Late-game one-shot actions are idempotent on repeated calls.
  {
    World qi;
    qi.Init(8501);
    qi.inv = {};
    for (int i = 0; i < 4; ++i) CHECK(qi.TryQiQuest(nullptr));
    const int qMoney = qi.money;
    const int qWalnuts = qi.walnuts;
    CHECK(!qi.TryQiQuest(nullptr));
    CHECK(qi.qiQuests == 4 && qi.money == qMoney && qi.walnuts == qWalnuts);
    World qiReload;
    CHECK(SaveReload(qi, "qi_idempotent", &qiReload));
    const auto qiReloadInv = qiReload.inv;
    CHECK(!qiReload.TryQiQuest(nullptr));
    CHECK(qiReload.qiQuests == 4 && qiReload.money == qMoney &&
          qiReload.walnuts == qWalnuts && SameInventory(qiReloadInv, qiReload.inv));

    World shrine;
    shrine.Init(8502);
    shrine.scene = Scene::Wizard;
    shrine.inv = {};
    CHECK(shrine.AddItem(ItemId::PrismShard, 1, shrine.AbsDay()) == 1);
    CHECK(shrine.TryDarkShrine(nullptr));
    CHECK(shrine.CountItem(ItemId::ObsidianBlade) == 1);
    CHECK(!shrine.TryDarkShrine(nullptr));
    CHECK(shrine.CountItem(ItemId::ObsidianBlade) == 1);
    World shrineReload;
    CHECK(SaveReload(shrine, "shrine_idempotent", &shrineReload));
    CHECK(!shrineReload.TryDarkShrine(nullptr));
    CHECK(shrineReload.CountItem(ItemId::ObsidianBlade) == 1);

    World forge;
    forge.Init(8503);
    forge.scene = Scene::Volcano;
    forge.mineFloor = kVolcanoFloors;
    forge.inv = {};
    CHECK(forge.AddItem(ItemId::PrismShard, 1, forge.AbsDay()) == 1);
    CHECK(forge.TryForge(nullptr));
    CHECK(forge.CountItem(ItemId::GalaxyBlade) == 1);
    CHECK(!forge.TryForge(nullptr));
    CHECK(forge.CountItem(ItemId::GalaxyBlade) == 1);
    World forgeReload;
    CHECK(SaveReload(forge, "forge_idempotent", &forgeReload));
    CHECK(forgeReload.AddItem(ItemId::PrismShard, 1, forgeReload.AbsDay()) == 1);
    const int forgeShard = forgeReload.CountItem(ItemId::PrismShard);
    CHECK(!forgeReload.TryForge(nullptr));
    CHECK(forgeReload.forgeUses == 1 && forgeReload.weaponEq == ItemId::GalaxyBlade &&
          forgeReload.CountItem(ItemId::GalaxyBlade) == 1 &&
          forgeReload.CountItem(ItemId::PrismShard) == forgeShard);

    World movie;
    movie.Init(8504);
    movie.clock.day = 1;
    movie.movieDay = -1;
    const int before = RelationOf(movie, NpcId::Chen);
    auto& chen = movie.npcs[size_t(NpcId::Chen)];
    const int talkDay = chen.lastTalkDay;
    CHECK(!movie.TryInviteMovie(NpcId::Painter, nullptr));
    CHECK(!movie.TryInviteMovie(NpcId::COUNT, nullptr));
    CHECK(movie.movieDay == -1 && !chen.met);
    CHECK(movie.TryInviteMovie(NpcId::Chen, nullptr));
    CHECK(chen.met && chen.lastTalkDay == talkDay);
    CHECK(!movie.TryInviteMovie(NpcId::Lin, nullptr) && !movie.npcs[size_t(NpcId::Lin)].met);
    CHECK(RelationOf(movie, NpcId::Chen) == before + 8);
    CHECK(!movie.TryInviteMovie(NpcId::Chen, nullptr));
    CHECK(RelationOf(movie, NpcId::Chen) == before + 8);
    World movieReload;
    CHECK(SaveReload(movie, "movie_idempotent", &movieReload));
    CHECK(!movieReload.TryInviteMovie(NpcId::Chen, nullptr));
    CHECK(movieReload.npcs[size_t(NpcId::Chen)].met);
    CHECK(movieReload.movieDay == movie.AbsDay() &&
          RelationOf(movieReload, NpcId::Chen) == before + 8);

    // Native fixture for the one out-of-season guest and a capped reward.
    World partners;
    partners.Init(8507);
    SetFlag(partners.flags, Flag::Married);
    partners.spouseId = NpcId::Painter;
    auto& painter = partners.npcs[size_t(NpcId::Painter)];
    painter.relation = kRelationCap - 2;
    CHECK(!NpcInTown(painter.id, GetSeason(partners.clock.day)));
    CHECK(partners.TryInviteMovie(NpcId::Painter, nullptr));
    CHECK(painter.met && painter.relation == kRelationCap);
    CHECK(partners.movieGuest == NpcId::Painter && partners.movieDay == partners.AbsDay());

    World joja;
    joja.Init(8505);
    SetFlag(joja.flags, Flag::JojaMember);
    joja.money = 50000;
    CHECK(joja.TryBuyJojaRepair(0, nullptr));
    const int afterRepair = joja.money;
    CHECK(!joja.TryBuyJojaRepair(0, nullptr));
    CHECK(joja.money == afterRepair);
    World jojaReload;
    CHECK(SaveReload(joja, "joja_idempotent", &jojaReload));
    CHECK(!jojaReload.TryBuyJojaRepair(0, nullptr));
    CHECK(jojaReload.money == afterRepair && (jojaReload.jojaBought & 1) != 0 &&
          HasFlag(jojaReload.flags, Flag::HasMinecart));

    World cap;
    cap.Init(8506);
    cap.walnuts = kWalnutGoal;
    CHECK(!cap.TryCollectWalnut(nullptr));
  }

  // Shipping keeps quality as part of the stack key, and both direct shops
  // price each quality tier instead of silently downgrading it to normal.
  {
    World ship;
    ship.Init(8551);
    ship.inv = {};
    ship.bin = {};
    const int day = ship.AbsDay();
    ship.inv[0] = {ItemId::Clam, 1, day, 1};
    ship.hotbarSel = 0;
    CHECK(ship.TryShipSelected(nullptr));
    ship.inv[1] = {ItemId::Clam, 1, day, 3};
    ship.hotbarSel = 1;
    CHECK(ship.TryShipSelected(nullptr));
    CHECK(ship.bin[0].count == 1 && ship.bin[0].quality == 1);
    CHECK(ship.bin[1].count == 1 && ship.bin[1].quality == 3);
    const int expectedShip = SellPrice(ItemId::Clam, 0, 1) + SellPrice(ItemId::Clam, 0, 3);
    ship.money = 0;
    ship.SettleBin();
    CHECK(ship.money == expectedShip);

    World shop;
    shop.Init(8552);
    shop.inv = {};
    shop.money = 0;
    shop.inv[0] = {ItemId::CropGreens, 1, shop.AbsDay(), 0};
    shop.inv[1] = {ItemId::CropGreens, 1, shop.AbsDay(), 3};
    const int expectedShop = SellPrice(ItemId::CropGreens, 0, 0) +
                             SellPrice(ItemId::CropGreens, 0, 3);
    std::string msg;
    CHECK(shop.SellAtShop(&msg) == expectedShop);
    CHECK(shop.money == expectedShop);
    CHECK(shop.CountItem(ItemId::CropGreens) == 0);
    CHECK(shop.SellAtShop(nullptr) == 0);  // nullptr output is safe on an empty sale

    World zhen;
    zhen.Init(8553);
    zhen.inv = {};
    zhen.money = 0;
    zhen.inv[0] = {ItemId::Clam, 1, zhen.AbsDay(), 0};
    zhen.inv[1] = {ItemId::Clam, 1, zhen.AbsDay(), 3};
    const int expectedZhen = SellPrice(ItemId::Clam, 0, 0) + SellPrice(ItemId::Clam, 0, 3);
    CHECK(zhen.SellToZhen(&msg) == expectedZhen);
    CHECK(zhen.money == expectedZhen);
    CHECK(zhen.CountItem(ItemId::Clam) == 0);
    CHECK(zhen.SellToZhen(nullptr) == 0);

    // Corrupt/legacy saves can contain very large stack counts. Sale paths
    // must saturate instead of wrapping money negative.
    World hugeShop;
    hugeShop.Init(8554);
    hugeShop.inv = {};
    hugeShop.money = 0;
    hugeShop.inv[0] = {ItemId::CropGreens, std::numeric_limits<int>::max(),
                       hugeShop.AbsDay(), 3};
    CHECK(hugeShop.SellAtShop(nullptr) == std::numeric_limits<int>::max());
    CHECK(hugeShop.money == std::numeric_limits<int>::max());

    // An entire Zhen batch must fit the balance before any goods are removed.
    // Keep the original huge-stack/null-message control and strengthen it to
    // the product's atomic rejection rule instead of saturating away goods.
    auto saleState = [](const World& w) {
      const std::string path = tide_test::SavePath("zhen_balance_state");
      std::string encoded;
      CHECK(w.Save(path));
      CHECK(ReadText(path, &encoded));
      std::remove(path.c_str());
      return encoded;
    };
    auto unchangedSale = [&](const World& actual, const World& expected) {
      CHECK(saleState(actual) == saleState(expected));
      CHECK(actual.thought == expected.thought);
      CHECK(actual.toasts.size() == expected.toasts.size());
      if (actual.toasts.size() == expected.toasts.size())
        for (size_t i = 0; i < actual.toasts.size(); ++i) {
          CHECK(actual.toasts[i].text == expected.toasts[i].text);
          CHECK(actual.toasts[i].age == expected.toasts[i].age);
        }
    };
    World hugeZhen;
    hugeZhen.Init(8555);
    hugeZhen.inv = {};
    hugeZhen.money = 0;
    hugeZhen.inv[0] = {ItemId::Clam, std::numeric_limits<int>::max(), hugeZhen.AbsDay(), 3};
    const World hugeZhenBefore = hugeZhen;
    CHECK(hugeZhen.SellToZhen(nullptr) == 0);
    CHECK(hugeZhen.money == hugeZhenBefore.money);
    unchangedSale(hugeZhen, hugeZhenBefore);
    ZhenSaleReport blockedSale;
    std::string blockedMessage;
    CHECK(hugeZhen.SellToZhen(&blockedMessage, &blockedSale) == 0);
    CHECK(blockedSale.outcome == ZhenSaleOutcome::BalanceLimit &&
          blockedSale.soldCount == 0 && blockedSale.gained == 0);
    CHECK(!blockedMessage.empty());
    unchangedSale(hugeZhen, hugeZhenBefore);

    World saleEdge;
    saleEdge.Init(8555);
    saleEdge.AdvanceTo(330.f, 4); // legal dated stale/fresh controls
    saleEdge.inv = {};
    saleEdge.inv[0] = {ItemId::Clam, 2, saleEdge.AbsDay(), 0};
    saleEdge.inv[1] = {ItemId::Clam, 1, saleEdge.AbsDay(), 3};
    saleEdge.inv[2] = {ItemId::Stone, 3, saleEdge.AbsDay(), 0};
    saleEdge.inv[3] = {ItemId::Clam, 2, saleEdge.AbsDay() - 3, 0};
    const int edgePayment = 2 * SellPrice(ItemId::Clam, 0, 0) +
                            SellPrice(ItemId::Clam, 0, 3);
    CHECK(edgePayment > 0);
    World exactZhen = saleEdge;
    exactZhen.money = std::numeric_limits<int>::max() - edgePayment;
    ZhenSaleReport exactSale;
    CHECK(exactZhen.SellToZhen(&msg, &exactSale) == edgePayment);
    CHECK(exactZhen.money == std::numeric_limits<int>::max());
    CHECK(exactSale.outcome == ZhenSaleOutcome::Sold && exactSale.soldCount == 3 &&
          exactSale.gained == edgePayment && exactSale.notBoughtCount == 3 &&
          exactSale.notFreshCount == 2);
    CHECK(exactZhen.inv[0].count == 0 && exactZhen.inv[1].count == 0);
    CHECK(exactZhen.inv[2].id == ItemId::Stone && exactZhen.inv[2].count == 3 &&
          exactZhen.inv[3].id == ItemId::Clam && exactZhen.inv[3].count == 2 &&
          exactZhen.inv[3].day == saleEdge.inv[3].day && exactZhen.inv[3].quality == 0);

    World shortZhen = saleEdge;
    shortZhen.money = std::numeric_limits<int>::max() - edgePayment + 1;
    const World shortZhenBefore = shortZhen;
    ZhenSaleReport shortSale;
    CHECK(shortZhen.SellToZhen(&blockedMessage, &shortSale) == 0);
    CHECK(shortZhen.money == shortZhenBefore.money);
    CHECK(shortSale.outcome == ZhenSaleOutcome::BalanceLimit &&
          shortSale.soldCount == 0 && shortSale.gained == 0 &&
          shortSale.notBoughtCount == 3 && shortSale.notFreshCount == 2);
    CHECK(!blockedMessage.empty());
    unchangedSale(shortZhen, shortZhenBefore);

    World hugeBin;
    hugeBin.Init(8556);
    hugeBin.bin = {};
    hugeBin.money = 0;
    hugeBin.bin[0] = {ItemId::Clam, std::numeric_limits<int>::max(), hugeBin.AbsDay(), 3};
    hugeBin.SettleBin();
    CHECK(hugeBin.money == std::numeric_limits<int>::max());

    World hugeAuto;
    hugeAuto.Init(8557);
    hugeAuto.inv = {};
    hugeAuto.money = 0;
    hugeAuto.inv[0] = {ItemId::CropGreens, std::numeric_limits<int>::max(),
                       hugeAuto.AbsDay(), 3};
    CHECK(AutoSellSurplus(hugeAuto, false, nullptr) == std::numeric_limits<int>::max());
    CHECK(hugeAuto.money == std::numeric_limits<int>::max());
  }

  // Every transaction that grants an item must leave both the source and the
  // world state untouched when all inventory slots are occupied.
  {
    World fish;
    fish.Init(8601);
    CHECK(FillInventory(fish, ItemId::Bait));
    for (auto& s : fish.inv)
      if (s.id == ItemId::Bait) s.count = 2;
    fish.scene = Scene::Overworld;
    fish.player = {100.f, 180.f};
    fish.clock.day = 1;
    fish.clock.minute = 8 * 60.f;
    fish.forecast.weather = Weather::Clear;
    fish.fishGameId = 0;
    const auto fishBefore = fish.inv;
    CHECK(!fish.TryCatchFish(nullptr));
    CHECK(SameInventory(fishBefore, fish.inv));
    CHECK(fish.fishGameId == -1);

    World qi;
    qi.Init(8602);
    CHECK(FillInventory(qi));
    qi.walnuts = 4;
    const auto qiBefore = qi.inv;
    const int qiCount = qi.qiQuests;
    CHECK(!qi.TryQiQuest(nullptr));
    CHECK(SameInventory(qiBefore, qi.inv));
    CHECK(qi.qiQuests == qiCount && qi.walnuts == 4);

    World shrine;
    shrine.Init(8603);
    CHECK(FillInventory(shrine, ItemId::PrismShard));
    for (auto& s : shrine.inv)
      if (s.id == ItemId::PrismShard) s.count = 2;
    shrine.scene = Scene::Wizard;
    const auto shrineBefore = shrine.inv;
    CHECK(!shrine.TryDarkShrine(nullptr));
    CHECK(SameInventory(shrineBefore, shrine.inv));
    CHECK(shrine.CountItem(ItemId::PrismShard) == 2);

    World forge;
    forge.Init(8604);
    CHECK(FillInventory(forge, ItemId::PrismShard));
    for (auto& s : forge.inv)
      if (s.id == ItemId::PrismShard) s.count = 2;
    forge.scene = Scene::Volcano;
    forge.mineFloor = kVolcanoFloors;
    const auto forgeBefore = forge.inv;
    CHECK(!forge.TryForge(nullptr));
    CHECK(SameInventory(forgeBefore, forge.inv));
    CHECK(forge.CountItem(ItemId::PrismShard) == 2);

    World joja;
    joja.Init(8605);
    CHECK(FillInventory(joja));
    joja.money = 50000;
    const auto jojaBefore = joja.inv;
    const int money = joja.money;
    CHECK(!joja.TryJoinJoja(nullptr));
    CHECK(SameInventory(jojaBefore, joja.inv) && joja.money == money);

    World keepsake;
    keepsake.Init(8606);
    CHECK(FillInventory(keepsake));
    keepsake.forecast.weather = Weather::Rain;
    keepsake.money = 10000;
    const auto keepsakeBefore = keepsake.inv;
    const int keepsakeMoney = keepsake.money;
    CHECK(!keepsake.TryBuyKeepsake(nullptr));
    CHECK(SameInventory(keepsakeBefore, keepsake.inv) && keepsake.money == keepsakeMoney);

    World walnut;
    walnut.Init(8607);
    CHECK(FillInventory(walnut));
    walnut.walnuts = 7;
    CHECK(!walnut.TryCollectWalnut(nullptr));
    CHECK(walnut.walnuts == 7);

    World machine;
    machine.Init(8608);
    CHECK(FillInventory(machine));
    machine.machines = {Machine{MachineKind::Keg, {44.f, 55.f}, ItemId::Fruit,
                                ItemId::Wine, machine.AbsDay() - 2, machine.AbsDay()}};
    const auto machineInv = machine.inv;
    const Machine machineBefore = machine.machines[0];
    CHECK(!machine.TryHarvestMachine(0, nullptr));
    CHECK(SameInventory(machineInv, machine.inv));
    CHECK(machine.machines.size() == 1);
    CHECK(machine.machines[0].kind == machineBefore.kind &&
          machine.machines[0].input == machineBefore.input &&
          machine.machines[0].output == machineBefore.output &&
          machine.machines[0].startDay == machineBefore.startDay &&
          machine.machines[0].readyDay == machineBefore.readyDay);
  }

  // Invalid indices and null output pointers are part of the public test API;
  // these calls must fail or no-op without dereferencing nullptr.
  {
    World w;
    w.Init(8701);
    CHECK(!w.TryHarvestMachine(-1, nullptr));
    CHECK(!w.TryBuyJojaRepair(-1, nullptr));
    CHECK(!w.TryInviteMovie(static_cast<NpcId>(255), nullptr));
    CHECK(!w.TryDouseLava(nullptr));
    CHECK(!w.TryDarkShrine(nullptr));
    CHECK(!w.TryForge(nullptr));
    w.fishGameId = FishSpeciesCount();
    CHECK(!w.TryCatchFish(nullptr));
  }

  // v9 persists gameplay state added after the legacy v8 records, including
  // collection contents and empty-collection intent.  A tiny hand-written v8
  // file must remain readable as well.
  {
    World source;
    source.Init(8801);
    source.clock = Clock{3, 85, 777.5f};
    source.player = InteriorSpawn(Scene::Island);
    source.facing = -0.75f;
    source.fatigue = 17.f;
    source.stamina = 42.f;
    source.hp = 31.f;
    source.hpMax = 57.f;
    source.hasBoat = true;
    source.inBoat = true;
    source.sitting = true;
    source.moving = true;
    source.coopOn = true;
    source.coopPos = {112.f, 64.f};
    source.coopFacing = 1.25f;
    source.coopMoving = true;
    for (int i = 0; i < static_cast<int>(SkillId::COUNT); ++i) {
      source.skillXp[i] = 1000 + i * 37;
      source.skillProf[i] = static_cast<uint8_t>(i + 1);
      source.skillProf5[i] = static_cast<uint8_t>((i % 2) + 1);
      source.skillProf10[i] = static_cast<uint8_t>(((i + 1) % 2) + 1);
    }
    for (int i = 0; i < static_cast<int>(ToolId::COUNT); ++i) source.toolTier[i] = i;
    source.money = 43210;
    source.eco = 27;
    source.ecology = 0.41f;
    source.flags = static_cast<uint64_t>(Flag::Married) | static_cast<uint64_t>(Flag::IslandOpen);
    source.flags2 = static_cast<uint64_t>(Flag2::PondUpgraded);
    source.shopOpenToday = true;
    source.lastVisitorMinute = 615;
    source.lastLowSpawnDay = 84;
    source.lastHighSpawnDay = 85;
    source.wineJarsLeft = 3;
    source.sandDigsToday = 2;
    source.shellDigsToday = 4;
    source.winterVisitorMask = 0x1234;
    source.winterUniqueVisitors = 5;
    source.shopVisitsWinter = 6;
    source.forageCount = 19;
    source.diaryCount = 2;
    source.birdDaysLeft = 4;
    source.qiangBuildDay = 70;
    source.strangePlantGrown = true;
    source.spouseId = NpcId::Zhen;
    source.datingId = NpcId::Chen;
    source.marriedDays = 18;
    source.mineFloor = 44;
    source.lastPetDay = 80;
    source.petHearts = 7;
    source.houseLevel = 3;
    source.storyStage = 4;
    source.pondFish = ItemId::Fish;
    source.pondRoe = true;
    source.scarecrowOnFarm = false;
    source.hutchCritter = ItemId::Slime;
    source.hutchReady = true;
    source.skillResets = 2;
    source.walnuts = 71;
    source.grandpaCandles = 4;
    source.weddingOn = 300;
    source.childCount = 1;
    source.legendCaught = 0x15;
    source.achBits = 0x123456;
    source.farmLayout = FarmLayout::Beach;
    source.mineKind = MineKind::Volcano;
    source.mineElevator = 40;
    source.luckToday = 2;
    source.autoCollect = true;
    source.jojaBought = 21;
    source.movieGuest = NpcId::Mei;
    source.movieDay = 84;
    source.secretEvent = 3;
    source.appearance = 2;
    source.hiveN = 3;
    source.hiveHasFlower = true;
    source.mushroomCaveDay = 12;
    source.lastFish = ItemId::Fish;
    source.lastFishQuality = 3;
    source.lastFishTreasure = true;
    source.lastFishTrash = true;
    source.desertVisits = 9;
    source.qiQuests = 3;
    source.furnitureOwned = 44;
    source.wallpaper = 7;
    source.floorStyle = 8;
    source.lavaWet = true;
    source.forgeUses = 1;
    source.festLootDay = 84;
    source.fenceOk = true;
    source.foodBuff = BuffId::Mining;
    source.foodBuffDays = 2;
    source.cookLearned = 0x55;
    source.cookLearnedHi = 0xAA;
    source.fishGameId = 4;
    source.fishGameBar = 0.61f;
    source.fishGameProg = 0.73f;
    source.fishPos = 0.27f;
    source.pendingHeart = "一段未说完的潮声";
    source.pendingHeartKind = HeartPendingKind::Legacy;
    source.pendingHeartNpc = NpcId::Mei;
    source.rings = {ItemId::RingMagnet, ItemId::RingGlow};
    source.shoes = ItemId::ShoeTide;
    source.weaponEq = ItemId::GalaxyBlade;
    source.overworldPos = {222.f, 111.f};
    source.scene = Scene::Island;
    source.hotbarSel = 3;
    source.inv = {};
    source.inv[0] = {ItemId::CropGreens, 4, source.AbsDay(), 2};
    source.inv[4] = {ItemId::Honey, 1, source.AbsDay() - 1, 3};
    source.bin = {};
    source.bin[2] = {ItemId::Clam, 6, source.AbsDay() - 2, 1};
    source.farm[3] = {true, true, true, true, CropId::Pumpkin, 5, 3, 2, 2, true, true};
    source.ghFarm[1] = {true, false, true, false, CropId::Ancient, 6, 2, 1, 0, false, true};
    source.islandFarm[2] = {true, true, false, true, CropId::Starfruit, 5, 0, 3, 3, false, false};
    source.quests[1] = {QuestKind::Deliver, NpcId::Mei, NpcId::Chen, ItemId::Clam, 4, 88, true, false};
    source.casks[1] = {ItemId::RiceWine, 81};
    source.bundles[0].need = {ItemId::Clam, ItemId::CopperOre, ItemId::Wood};
    source.bundles[0].have = {1, 2, 3};
    source.bundles[0].done = true;
    source.lostBooks[3] = 1;
    source.secretNotes[7] = 1;
    source.museum = {};
    source.museum[0] = ItemId::Starfish;
    source.museum[1] = ItemId::RareSpecimen;
    source.museumN = 2;
    source.npcs[0].giftsThisWeek = 2;
    source.npcs[0].giftWeek = 12;
    source.npcs[0].pos = {123.f, 45.f};
    source.machines.clear();
    source.machines.push_back(Machine{MachineKind::Keg, Geometry(source.layoutId).initialTrees[3]+Vec2{16,16}, ItemId::Fruit,
                                      ItemId::Wine, 82, 84});
    source.coopAnimals.clear();
    source.coopAnimals.push_back(Animal{AnimalKind::Duck, {8.f, 9.f}, true, true, 91, true, true,
                                        false, 0});
    source.barnAnimals.clear();
    source.barnAnimals.push_back(Animal{AnimalKind::Pig, {18.f, 19.f}, false, true, 33, false, false,
                                        true, 1});
    source.mineRocks = {MineRock{{4.f, 5.f}, true, ItemId::CrystalOre}};
    source.mineMobs = {MineMob{{6.f, 7.f}, 12.f, false, MobKind::Dragon}};
    source.fruitTrees.clear();
    source.fruitTrees.push_back(FruitTree{Geometry(source.layoutId).initialTrees[0], 2, false, true, true, ItemId::OakResin});
    source.chests.clear();
    Chest chest{};
    chest.pos = {30.f, 31.f};
    chest.scene = Scene::Home;
    chest.slots[0] = {ItemId::CropMelon, 2, source.AbsDay(), 3};
    source.chests.push_back(chest);

    const std::string path = tide_test::SavePath("v9_roundtrip");
    CHECK(source.Save(path));
    std::ifstream header(path);
    std::string first;
    std::getline(header, first);
    CHECK(first == "CHAOjian 12");
    std::string layoutRecord;std::getline(header,layoutRecord);
    CHECK(layoutRecord=="layout_id "+std::to_string(int(source.layoutId)));
    World loaded;
    CHECK(loaded.Load(path));
    CHECK(loaded.seed == source.seed && loaded.clock.year == source.clock.year &&
          loaded.clock.day == source.clock.day &&
          std::fabs(loaded.clock.minute - source.clock.minute) < 0.001f);
    CHECK(loaded.player.x == source.player.x && loaded.player.y == source.player.y &&
          loaded.facing == source.facing && loaded.fatigue == source.fatigue &&
          loaded.stamina == source.stamina && loaded.hp == source.hp &&
          loaded.hpMax == source.hpMax && loaded.hasBoat == source.hasBoat &&
          loaded.inBoat == source.inBoat && loaded.sitting == source.sitting &&
          loaded.moving == source.moving);
    CHECK(loaded.coopOn == source.coopOn && loaded.coopPos.x == source.coopPos.x &&
          loaded.coopPos.y == source.coopPos.y && loaded.coopFacing == source.coopFacing &&
          loaded.coopMoving == source.coopMoving);
    CHECK(loaded.skillXp == source.skillXp && loaded.skillProf == source.skillProf &&
          loaded.skillProf5 == source.skillProf5 && loaded.skillProf10 == source.skillProf10 &&
          loaded.toolTier == source.toolTier);
    CHECK(loaded.money == source.money && loaded.eco == source.eco &&
          std::fabs(loaded.ecology - source.ecology) < 0.0001f &&
          loaded.flags == source.flags && loaded.flags2 == source.flags2);
    CHECK(loaded.shopOpenToday == source.shopOpenToday &&
          loaded.lastVisitorMinute == source.lastVisitorMinute &&
          loaded.lastLowSpawnDay == source.lastLowSpawnDay &&
          loaded.lastHighSpawnDay == source.lastHighSpawnDay &&
          loaded.wineJarsLeft == source.wineJarsLeft &&
          loaded.sandDigsToday == source.sandDigsToday &&
          loaded.shellDigsToday == source.shellDigsToday &&
          loaded.winterVisitorMask == source.winterVisitorMask &&
          loaded.winterUniqueVisitors == source.winterUniqueVisitors &&
          loaded.shopVisitsWinter == source.shopVisitsWinter);
    CHECK(loaded.forageCount == source.forageCount && loaded.diaryCount == source.diaryCount &&
          loaded.birdDaysLeft == source.birdDaysLeft && loaded.qiangBuildDay == source.qiangBuildDay &&
          loaded.strangePlantGrown == source.strangePlantGrown);
    CHECK(loaded.spouseId == source.spouseId && loaded.datingId == source.datingId &&
          loaded.marriedDays == source.marriedDays && loaded.mineFloor == source.mineFloor &&
          loaded.lastPetDay == source.lastPetDay && loaded.petHearts == source.petHearts &&
          loaded.houseLevel == source.houseLevel && loaded.storyStage == source.storyStage &&
          loaded.pondFish == source.pondFish && loaded.pondRoe == source.pondRoe &&
          loaded.scarecrowOnFarm == source.scarecrowOnFarm &&
          loaded.hutchCritter == source.hutchCritter && loaded.hutchReady == source.hutchReady);
    CHECK(SameInventory(source.inv, loaded.inv) && SameInventory(source.bin, loaded.bin));
    CHECK(loaded.farm[3].crop == CropId::Pumpkin && loaded.farm[3].giant &&
          loaded.farm[3].quality == 2 && loaded.ghFarm[1].speedGro &&
          loaded.islandFarm[2].crop == CropId::Starfruit);
    CHECK(loaded.quests[1].kind == source.quests[1].kind &&
          loaded.quests[1].from == source.quests[1].from &&
          loaded.quests[1].talkTo == source.quests[1].talkTo &&
          loaded.quests[1].item == source.quests[1].item &&
          loaded.quests[1].qty == source.quests[1].qty &&
          loaded.quests[1].reward == source.quests[1].reward &&
          loaded.quests[1].accepted == source.quests[1].accepted &&
          loaded.quests[1].completed == source.quests[1].completed);
    CHECK(loaded.casks[1].item == source.casks[1].item &&
          loaded.casks[1].startDay == source.casks[1].startDay);
    CHECK(loaded.bundles[0].need == source.bundles[0].need &&
          loaded.bundles[0].have == source.bundles[0].have &&
          loaded.bundles[0].done == source.bundles[0].done);
    CHECK(loaded.lostBooks == source.lostBooks && loaded.secretNotes == source.secretNotes &&
          loaded.museumN == source.museumN && loaded.museum[0] == source.museum[0] &&
          loaded.museum[1] == source.museum[1]);
    CHECK(loaded.scene == source.scene && loaded.overworldPos.x == source.overworldPos.x &&
          loaded.overworldPos.y == source.overworldPos.y && loaded.hotbarSel == source.hotbarSel);
    CHECK(loaded.machines.size() == 1 && loaded.machines[0].output == ItemId::Wine &&
          loaded.machines[0].input == ItemId::Fruit && loaded.machines[0].startDay == 82 &&
          loaded.machines[0].readyDay == 84 && loaded.machines[0].pos.x == source.machines[0].pos.x &&
          loaded.machines[0].pos.y == source.machines[0].pos.y);
    CHECK(loaded.coopAnimals.size() == 1 && loaded.coopAnimals[0].mood == 91 &&
          loaded.coopAnimals[0].fed && loaded.coopAnimals[0].petted && loaded.coopAnimals[0].outside &&
          loaded.barnAnimals.size() == 1 && loaded.barnAnimals[0].kind == AnimalKind::Pig &&
          loaded.barnAnimals[0].produceReady && loaded.barnAnimals[0].incubating &&
          loaded.barnAnimals[0].incubateDays == 1);
    CHECK(loaded.mineRocks.size() == 1 && loaded.mineRocks[0].broken && loaded.mineMobs.size() == 1 &&
          loaded.mineMobs[0].kind == MobKind::Dragon);
    CHECK(loaded.fruitTrees.size() == 1 && loaded.fruitTrees[0].blocked && loaded.chests.size() == 1 &&
          loaded.chests[0].slots[0].quality == 3);
    CHECK(loaded.qiQuests == 3 && loaded.movieDay == 84 && loaded.lavaWet && loaded.forgeUses == 1 &&
          loaded.pendingHeart == source.pendingHeart && loaded.pendingHeartNpc == NpcId::Mei);
    CHECK(loaded.rings == source.rings && loaded.weaponEq == ItemId::GalaxyBlade &&
          loaded.shoes == source.shoes && loaded.foodBuff == BuffId::Mining &&
          loaded.foodBuffDays == 2);
    CHECK(loaded.skillResets == source.skillResets && loaded.walnuts == source.walnuts &&
          loaded.grandpaCandles == source.grandpaCandles && loaded.weddingOn == source.weddingOn &&
          loaded.childCount == source.childCount && loaded.legendCaught == source.legendCaught &&
          loaded.achBits == source.achBits && loaded.farmLayout == source.farmLayout &&
          loaded.mineKind == source.mineKind && loaded.mineElevator == source.mineElevator &&
          loaded.luckToday == source.luckToday && loaded.autoCollect == source.autoCollect &&
          loaded.jojaBought == source.jojaBought);
    CHECK(loaded.movieGuest == source.movieGuest && loaded.secretEvent == source.secretEvent &&
          loaded.appearance == source.appearance && loaded.hiveN == source.hiveN &&
          loaded.hiveHasFlower == source.hiveHasFlower &&
          loaded.mushroomCaveDay == source.mushroomCaveDay &&
          loaded.desertVisits == source.desertVisits && loaded.furnitureOwned == source.furnitureOwned &&
          loaded.wallpaper == source.wallpaper && loaded.floorStyle == source.floorStyle &&
          loaded.festLootDay == source.festLootDay && loaded.fenceOk == source.fenceOk);
    CHECK(loaded.cookLearned == source.cookLearned && loaded.cookLearnedHi == source.cookLearnedHi &&
          loaded.fishGameId == source.fishGameId &&
          std::fabs(loaded.fishGameBar - source.fishGameBar) < 0.0001f &&
          std::fabs(loaded.fishGameProg - source.fishGameProg) < 0.0001f &&
          std::fabs(loaded.fishPos - source.fishPos) < 0.0001f);
    CHECK(loaded.lastFish == source.lastFish && loaded.lastFishQuality == 3 &&
          loaded.lastFishTreasure == source.lastFishTreasure &&
          loaded.lastFishTrash == source.lastFishTrash);
    CHECK(loaded.npcs[0].giftsThisWeek == 2 && loaded.npcs[0].giftWeek == 12 &&
          loaded.npcs[0].pos.x == 123.f && loaded.npcs[0].pos.y == 45.f);

    // Explicit zero counts must suppress Init() defaults on load.
    source.machines.clear();
    source.coopAnimals.clear();
    source.barnAnimals.clear();
    source.mineRocks.clear();
    source.mineMobs.clear();
    source.fruitTrees.clear();
    source.chests.clear();
    const std::string emptyPath = tide_test::SavePath("v9_empty_collections");
    CHECK(source.Save(emptyPath));
    World empty;
    CHECK(empty.Load(emptyPath));
    CHECK(empty.machines.empty() && empty.coopAnimals.empty() && empty.barnAnimals.empty() &&
          empty.mineRocks.empty() && empty.mineMobs.empty() && empty.fruitTrees.empty() &&
          empty.chests.empty());

    const std::string legacyPath = tide_test::SavePath("v8_compat");
    {
      std::ofstream legacy(legacyPath);
      legacy << "CHAOjian 8\n"
             << "seed 8802\n"
             << "year 2 day 30 minute 420\n"
             << "money 777 eco 4 ecology 0.5 flags 0\n"
             << "inv " << static_cast<int>(ItemId::CropGreens) << " 2 0 0\n";
    }
    World old;
    CHECK(old.Load(legacyPath));
    CHECK(old.seed == 8802 && old.clock.year == 2 && old.clock.day == 30 && old.money == 777 &&
          old.CountItem(ItemId::CropGreens) == 2);

    std::string validText;
    CHECK(ReadText(path, &validText));
    CHECK(validText.rfind("CHAOjian 12\n", 0) == 0);

    const std::string futurePath = tide_test::SavePath("future_save");
    {
      std::string futureText = validText;
      futureText.replace(0, std::string("CHAOjian 12\n").size(), "CHAOjian 13\n");
      std::ofstream future(futurePath);
      future << futureText;
    }
    World guard;
    guard.Init(8810);
    guard.money = 4321;
    LayoutLoadReport futureReport;
    CHECK(!guard.Load(futurePath, &futureReport));
    CHECK(futureReport.code == LayoutLoadCode::UnsupportedVersion);
    CHECK(guard.seed == 8810 && guard.money == 4321);  // failed loads are transactional

    const std::string truncatedPath = tide_test::SavePath("truncated_v9");
    {
      std::ofstream truncated(truncatedPath);
      truncated << "CHAOjian 9\nseed 8811\ncollections9 0 0 0 0 0 0 0\n";
    }
    CHECK(!guard.Load(truncatedPath));
    CHECK(guard.seed == 8810 && guard.money == 4321);

    const std::string badCountPath = tide_test::SavePath("bad_collection_count");
    std::string badCount = validText;
    const size_t countAt = badCount.find("\ncollections9 1 ");
    CHECK(countAt != std::string::npos);
    if (countAt != std::string::npos)
      badCount.replace(countAt + 1, std::string("collections9 1 ").size(),
                       "collections9 4097 ");
    CHECK(WriteText(badCountPath, badCount));
    CHECK(!guard.Load(badCountPath));

    const std::string badIndexPath = tide_test::SavePath("bad_collection_index");
    std::string badIndex = validText;
    const size_t indexAt = badIndex.find("\nmachine9 0 ");
    CHECK(indexAt != std::string::npos);
    if (indexAt != std::string::npos)
      badIndex.replace(indexAt + 1, std::string("machine9 0 ").size(),
                       "machine9 4096 ");
    CHECK(WriteText(badIndexPath, badIndex));
    CHECK(!guard.Load(badIndexPath));

    const std::string missingRecordPath = tide_test::SavePath("missing_collection_record");
    std::string missingRecord = validText;
    CHECK(RemoveRecord(&missingRecord, "machine9 0 "));
    CHECK(WriteText(missingRecordPath, missingRecord));
    CHECK(!guard.Load(missingRecordPath));

    const std::string duplicateRecordPath = tide_test::SavePath("duplicate_collection_record");
    std::string duplicateRecord = validText;
    CHECK(DuplicateRecord(&duplicateRecord, "machine9 0 "));
    CHECK(WriteText(duplicateRecordPath, duplicateRecord));
    CHECK(!guard.Load(duplicateRecordPath));

    const std::string minimalPath = tide_test::SavePath("minimal_fake_v9");
    CHECK(WriteText(minimalPath,
                    "CHAOjian 9\ncollections9 0 0 0 0 0 0 0\nend9\n"));
    CHECK(!guard.Load(minimalPath));
    CHECK(guard.seed == 8810 && guard.money == 4321);
    std::remove(path.c_str());
    std::remove(emptyPath.c_str());
    std::remove(legacyPath.c_str());
    std::remove(futurePath.c_str());
    std::remove(truncatedPath.c_str());
    std::remove(badCountPath.c_str());
    std::remove(badIndexPath.c_str());
    std::remove(missingRecordPath.c_str());
    std::remove(duplicateRecordPath.c_str());
    std::remove(minimalPath.c_str());
  }

  // Reject corrupt clocks and raw IDs before any narrowing conversions or
  // calendar/HUD use; a failed load must preserve the entire current save.
  {
    World source;
    source.Init(9901);
    const std::string validPath = tide_test::SavePath("valid_clock");
    const std::string invalidPath = tide_test::SavePath("invalid_clock");
    const std::string guardPath = tide_test::SavePath("load_guard");
    CHECK(source.Save(validPath));
    std::string valid;
    CHECK(ReadText(validPath, &valid));
    World guard;
    guard.Init(9902);
    guard.money = 12345;
    CHECK(guard.Save(guardPath));
    std::string before;
    CHECK(ReadText(guardPath, &before));
    auto rejectRecord = [&](const std::string& prefix, const std::string& replacement) {
      std::string bad = valid;
      const size_t marker = bad.find("\n" + prefix);
      CHECK(marker != std::string::npos);
      if (marker == std::string::npos) return;
      const size_t end = bad.find('\n', marker + 1);
      bad.replace(marker + 1, end - marker - 1, replacement);
      CHECK(WriteText(invalidPath, bad));
      CHECK(!guard.Load(invalidPath));
      CHECK(guard.Save(guardPath));
      std::string after;
      CHECK(ReadText(guardPath, &after));
      CHECK(after == before);
    };
    for (const char* row : {
             "year 0 day 1 minute 420", "year 1 day 0 minute 420",
             "year 1 day 113 minute 420", "year 2147483647 day 1 minute 420",
             "year 1 day 1 minute -180", "year 1 day 1 minute 1440",
             "year 1 day 1 minute nan", "year 1 day 1 minute inf"})
      rejectRecord("year ", row);
    rejectRecord("scene ", "scene 256 160 236 0");
    rejectRecord("scene ", "scene 0 160 236 -1");
    rejectRecord("player9 ", "player9 1e30 236 0 0 100 100 100 0 0 0 0 0 168 236 0 0");
    rejectRecord("player9 ", "player9 nan 236 0 0 100 100 100 0 0 0 0 0 168 236 0 0");
    rejectRecord("invx9 0 ", "invx9 0 65536 1 0 0");
    rejectRecord("invx9 0 ", "invx9 0 1 1 0 256");
    rejectRecord("invx9 0 ", "invx9 -1 1 1 0 0");
    rejectRecord("invx9 0 ", "invx9 0 1 -1 0 0");
    rejectRecord("invx9 0 ", "invx9 0 1 2147483648 0 0");
    rejectRecord("farm 0 ", "farm 0 1 1 256 1 0 0 0 0 0");
    rejectRecord("farm 0 ", "farm 0 1 1 1 -1 0 0 0 0 0");
    rejectRecord("equip9 ", "equip9 65536 0 0 0");
    rejectRecord("npcx9 0 ", "npcx9 0 1e30 0 0 -1");

    // Legacy saves share the same validation and remain supported when valid.
    CHECK(WriteText(invalidPath, "CHAOjian 8\nseed 99\nyear 1 day 1 minute -180\n"));
    CHECK(!guard.Load(invalidPath));
    CHECK(guard.money == 12345 && guard.seed == 9902);
    CHECK(WriteText(invalidPath, "CHAOjian 8\nseed 99\nyear 2 day 112 minute 1439.5\n"));
    World legacy;
    CHECK(legacy.Load(invalidPath));
    CHECK(legacy.clock.year == 2 && legacy.clock.day == 112);
    CHECK(!FormatClock(legacy.clock).empty());
    legacy.Tick(0.25f, true, 1.f);
    CHECK(legacy.clock.year == 3 && legacy.clock.day == 1);
    std::remove(validPath.c_str());
    std::remove(invalidPath.c_str());
    std::remove(guardPath.c_str());
  }

  // A failed save must leave the previous file readable and remove temporary
  // artifacts. Exercise a genuine short write without touching process limits
  // or signal handling in the parent test process.
  {
    namespace fs = std::filesystem;
    const fs::path root(tide_test::SavePath("atomic_save_dir"));
    CHECK(fs::create_directory(root));
    const std::string path = (root / "slot.txt").string();
    World source;
    source.Init(9911);
    source.money = 321;
    CHECK(source.Save(path));
    std::string original;
    CHECK(ReadText(path, &original));
    source.money = 987;
    CHECK(source.Save(path));
    World newer;
    CHECK(newer.Load(path) && newer.money == 987);
    CHECK(ReadText(path, &original));
#if defined(__unix__) || defined(__APPLE__)
    const pid_t pid = fork();
    CHECK(pid >= 0);
    if (pid == 0) {
      struct rlimit limit;
      if (getrlimit(RLIMIT_FSIZE, &limit) != 0) _exit(2);
      limit.rlim_cur = 512;
      if (setrlimit(RLIMIT_FSIZE, &limit) != 0) _exit(3);
      std::signal(SIGXFSZ, SIG_IGN);
      source.money = 999;
      _exit(source.Save(path) ? 1 : 0);
    }
    if (pid > 0) {
      int status = 0;
      CHECK(waitpid(pid, &status, 0) == pid);
      CHECK(WIFEXITED(status) && WEXITSTATUS(status) == 0);
    }
    std::string after;
    CHECK(ReadText(path, &after));
    CHECK(after == original);
    World retained;
    CHECK(retained.Load(path) && retained.money == 987);
#endif
    // Rename failure is portable and must also preserve an existing target.
    const fs::path blocked = root / "blocked";
    CHECK(fs::create_directory(blocked));
    CHECK(WriteText((blocked / "sentinel").string(), "keep me"));
    CHECK(!source.Save(blocked.string()));
    std::string sentinel;
    CHECK(ReadText((blocked / "sentinel").string(), &sentinel));
    CHECK(sentinel == "keep me");
    int entries = 0;
    for (const auto& entry : fs::directory_iterator(root)) {
      ++entries;
      CHECK(entry.path().filename() == "slot.txt" || entry.path().filename() == "blocked");
    }
    CHECK(entries == 2);
    fs::remove(blocked / "sentinel");
    fs::remove(blocked);
    fs::remove(path);
    fs::remove(root);
  }

  {
    // The trading-store counter must offer all six repairs through the real
    // Query -> Act path, not only the first four.
    World shop;
    shop.Init(94);
    shop.money = 100000;
    shop.scene = Scene::Joja;
    shop.player = shop.PlayPlace(InteractKind::JojaCounter).pos;
    for (int i = 0; i < 8; ++i) shop.Act(shop.Query(shop.player), nullptr);
    CHECK(shop.jojaBought == 63);
    CHECK(HasFlag(shop.flags, Flag::JojaWarehouse));
  }

  {
    // Island plots are reachable, tillable and stay in islandFarm.
    World island;
    island.Init(95);
    island.EnterScene(Scene::Island);
    for (int i = 0; i < kIslandFarmN; ++i) {
      const Interactable it = island.Query(IslandFarmCellPos(i));
      CHECK(it.kind == InteractKind::Farm && it.index == i);
    }
    island.stamina = kStaminaMax;
    island.Act(island.Query(IslandFarmCellPos(5)), nullptr);
    CHECK(island.islandFarm[5].tilled);
    CHECK(!island.farm[5].tilled);
  }

  {
    // Non-seafood stacks across days; seafood keeps per-day freshness stacks.
    World w;
    w.Init(96);
    for (auto& s : w.inv) s = InvSlot{};
    w.AddItem(ItemId::Tea, 1, 3);
    w.AddItem(ItemId::Tea, 1, 9);
    w.AddItem(ItemId::Clam, 1, 3);
    w.AddItem(ItemId::Clam, 1, 9);
    CHECK(AutoCountSlots(w) == 3);
    CHECK(w.CountItem(ItemId::Tea) == 2);
  }

  // Natural meteor nights must run the same reward side effect as scripted
  // events; a full bag keeps a saveable reward that the player can claim once.
  {
    World meteor;
    meteor.Init(771);
    meteor.AdvanceTo(330.f, 1);
    CHECK(meteor.secretEvent == 3);
    CHECK((meteor.flags2 & uint64_t(Flag2::EventMeteor)) != 0);
    CHECK(meteor.CountItem(ItemId::PrismShard) == 1);
    CHECK(!meteor.HasPendingMeteorShard());

    World full;
    full.Init(771);
    CHECK(FillInventory(full));
    full.AdvanceTo(330.f, 1);
    CHECK(full.secretEvent == 3 && full.HasPendingMeteorShard());
    CHECK(full.CountItem(ItemId::PrismShard) == 0);
    World loaded;
    CHECK(SaveReload(full, "pending_meteor", &loaded));
    CHECK(loaded.HasPendingMeteorShard());
    loaded.EnterScene(Scene::Home);
    loaded.player = InteriorJournal().pos;
    const auto claim = loaded.Query(loaded.player);
    CHECK(claim.kind == InteractKind::Journal && claim.index == 0);
    CHECK(std::strcmp(claim.title, "陨石碎片") == 0);
    loaded.Act(claim, nullptr);  // Still full: the reward remains available.
    CHECK(loaded.HasPendingMeteorShard() && loaded.CountItem(ItemId::PrismShard) == 0);
    loaded.hotbarSel = 0;
    CHECK(loaded.TryDiscardSelected(nullptr));
    loaded.Act(loaded.Query(loaded.player), nullptr);
    CHECK(!loaded.HasPendingMeteorShard() && loaded.CountItem(ItemId::PrismShard) == 1);
    loaded.Act(loaded.Query(loaded.player), nullptr);
    CHECK(loaded.CountItem(ItemId::PrismShard) == 1);
    World claimed;
    CHECK(SaveReload(loaded, "claimed_meteor", &claimed));
    CHECK(!claimed.HasPendingMeteorShard() && claimed.CountItem(ItemId::PrismShard) == 1);

    // Deep mining is an ordinary, repeatable source, independent of the rare
    // night schedule. Acquire a real generated drop through Query -> Act.
    bool foundShard = false;
    for (uint64_t seed = 1; seed <= 128 && !foundShard; ++seed) {
      World mine;
      mine.Init(seed);
      mine.EnterScene(Scene::Mine);
      mine.mineFloor = 110;
      mine.GenerateMineFloor();
      for (const auto& rock : mine.mineRocks) {
        if (rock.drop != ItemId::PrismShard) continue;
        mine.player = rock.pos;
        const auto it = mine.Query(mine.player);
        CHECK(it.kind == InteractKind::MineRock);
        mine.Act(it, nullptr);
        CHECK(mine.CountItem(ItemId::PrismShard) >= 1);
        foundShard = true;
        break;
      }
    }
    CHECK(foundShard);
  }

  // Seaweed must be obtainable after the two starter pieces are consumed:
  // otherwise cooking and reseeding the ropes can permanently block each other.
  {
    World shore;
    shore.Init(20261028);
    shore.TakeItem(ItemId::Seaweed, shore.CountItem(ItemId::Seaweed));
    bool gathered = false;
    for (int day = 0; day < 80 && !gathered; ++day) {
      shore.AdvanceTo(6 * 60.f, 1);
      for (int i = 0; i < 144 && !gathered; ++i) {
        for (const auto& bit : shore.drift) {
          if (bit.taken || bit.item != ItemId::Seaweed || !shore.CanWalk(bit.pos)) continue;
          shore.player = bit.pos;
          const auto it = shore.Query(shore.player);
          if (it.kind != InteractKind::Drift) continue;
          shore.Act(it, nullptr);
          gathered = shore.CountItem(ItemId::Seaweed) > 0;
          break;
        }
        shore.Tick(10.f / kGameMinutesPerRealSecond, true, 1.f);
      }
    }
    CHECK(gathered);
  }

  // Every fishing water type needs a reachable player interaction, not merely
  // a table entry that can be exercised by calling TryCatchFish in a fixture.
  {
    std::array<bool, static_cast<size_t>(FishSpotKind::COUNT)> covered{};
    for (const auto& spot : FishSpots()) {
      World w;
      w.Init(20261027);
      w.EnterScene(spot.scene);
      if (spot.scene == Scene::Mine || spot.scene == Scene::Skull) {
        w.mineKind = spot.scene == Scene::Mine ? MineKind::Town : MineKind::Skull;
        w.mineFloor = 1;
        w.GenerateMineFloor();
      }
      CHECK(FishWaterAt(spot.scene, spot.place.pos) == spot.water);
      const auto route = FindPath(w, w.player, spot.place.pos, spot.place.radius * 0.5f);
      CHECK(!route.empty());
      if (!route.empty()) {
        CHECK(Dist(route.back(), spot.place.pos) <= spot.place.radius);
        for (Vec2 p : route) CHECK(w.CanWalk(p));
      }
      // Stand on the reachable endpoint produced by FindPath rather than
      // teleporting onto the spot center (e.g. River bank {100,180} sits below
      // high-tide waterline while its interaction radius reaches the dike).
      w.player = route.empty() ? spot.place.pos : route.back();
      const auto interaction = w.Query(w.player);
      CHECK(interaction.kind == InteractKind::FishSpot);
      covered[static_cast<size_t>(spot.water)] = true;
      int sample = -1;
      for (int i = 0; i < FishSpeciesCount(); ++i)
        if (FishLocation(i) == spot.water) { sample = i; break; }
      CHECK(sample >= 0);
      if (sample < 0) continue;
      const FishDef fish = FishOf(sample);
      w.clock.day = SeasonStart(fish.season);
      w.clock.minute = float(fish.t0);
      w.forecast.weather = ValidWeather(fish);
      w.skillXp[int(SkillId::Fishing)] = 6000;
      w.toolTier[int(ToolId::Rod)] = 4;
      w.StartFishGame();
      const int hooked = w.fishGameId;
      CHECK(hooked >= 0 && FishLocation(hooked) == spot.water);
      // Follow the same state machine Game::HandlePlay ticks after pressing E.
      w.fishGameProg = 0.999f;
      w.TickFishGame(0.01f, 0.f);
      CHECK(w.fishGameId == -1);
      if (hooked >= 0) CHECK(w.CountItem(FishItem(hooked)) == 1);
    }
    for (bool water : covered) CHECK(water);
  }

  // The sewer fishing landmark must have an actual town entrance and return.
  {
    World w;
    w.Init(9920);
    const Place entrance = w.PlayPlace(InteractKind::SewerStatue);
    CHECK(entrance.radius > 0 && w.CanWalk(entrance.pos));
    CHECK(!FindPath(w, w.player, entrance.pos, 5.f).empty());
    w.player = entrance.pos;
    auto door = w.Query(w.player);
    CHECK(door.kind == InteractKind::SewerStatue);
    w.Act(door, nullptr);
    CHECK(w.scene == Scene::Sewer);
    w.player = InteriorDoor().pos;
    door = w.Query(w.player);
    CHECK(door.kind == InteractKind::DoorOut);
    w.Act(door, nullptr);
    CHECK(w.scene == Scene::Overworld && w.CanWalk(w.player));
    const auto normal=FindLandmark(w.layoutId,"sewer")->exitNormal;
    CHECK(Dist(w.player,entrance.pos+normal*(entrance.radius+6.f))<0.001f);
    CHECK(Dist(w.player,entrance.pos)>entrance.radius);
  }

  // A fresh world can obtain building wood from renewable tide debris without
  // injecting money/items; the shop also exposes a normal Query -> Act purchase.
  {
    int recipeCount = 0;
    const CraftRecipe* recipes = CraftRecipes(&recipeCount);
    int woodRecipe = -1;
    for (int i = 0; i < recipeCount; ++i)
      if (recipes[i].result == ItemId::Wood) woodRecipe = i;
    CHECK(woodRecipe >= 0);
    World gather;
    gather.Init(9921);
    for (int cycle = 0; cycle < 400 && gather.CountItem(ItemId::Wood) < 120; ++cycle) {
      AutoSleepLow(gather);
      for (int i = 0; i < int(gather.drift.size()); ++i) {
        if (gather.drift[i].taken || gather.drift[i].item != ItemId::Driftwood) continue;
        gather.player = gather.drift[i].pos;
        const auto it = gather.Query(gather.player);
        if (it.kind == InteractKind::Drift) gather.Act(it, nullptr);
      }
      gather.EnterScene(Scene::Home);
      gather.player = InteriorCraft().pos;
      CHECK(gather.Query(gather.player).kind == InteractKind::Craft);
      while (woodRecipe >= 0 && gather.CountItem(ItemId::Driftwood) > 0) {
        if (!gather.TryCraftIndex(woodRecipe, nullptr)) break;
      }
      gather.ExitInterior();
    }
    CHECK(gather.CountItem(ItemId::Wood) >= 120);

    World shop;
    shop.Init(9922);
    shop.EnterScene(Scene::Carpenter);
    shop.money = 960;  // Fixture for pricing/transaction boundaries, not the gather proof.
    shop.player = InteriorWoodPile().pos;
    const auto route = FindPath(shop, InteriorSpawn(Scene::Carpenter), shop.player, 5.f);
    CHECK(!route.empty());
    const int initialWood = shop.CountItem(ItemId::Wood);
    for (int i = 0; i < 8; ++i) {
      const auto it = shop.Query(shop.player);
      CHECK(it.kind == InteractKind::CarpenterDesk && it.index == 1);
      shop.Act(it, nullptr);
    }
    CHECK(shop.CountItem(ItemId::Wood) == initialWood + 80 && shop.money == 0);
    const auto before = shop.inv;
    CHECK(!shop.TryBuyWood(10, nullptr));
    CHECK(SameInventory(before, shop.inv) && shop.money == 0);
    CHECK(!shop.TryBuyWood(-1, nullptr));
    CHECK(!shop.TryBuyWood(std::numeric_limits<int>::max(), nullptr));
    shop.money = 120;
    CHECK(FillInventory(shop));
    const auto full = shop.inv;
    CHECK(!shop.TryBuyWood(10, nullptr));
    CHECK(shop.money == 120 && SameInventory(full, shop.inv));

    World clock;
    clock.Init(9923);
    clock.EnterScene(Scene::Carpenter);
    CHECK(clock.houseLevel == 0 && !HasFlag(clock.flags, Flag::HasGreenhouse));
    CHECK(clock.AddItem(ItemId::GoldenClockKit, 1, clock.AbsDay()) == 1);
    clock.player = InteriorDesk().pos;
    clock.Act(clock.Query(clock.player), nullptr);
    CHECK(HasFlag(clock.flags, Flag::GoldenClock));
    CHECK((clock.achBits & (1ull << 10)) != 0);
    CHECK(clock.CountItem(ItemId::GoldenClockKit) == 0 && clock.houseLevel == 0);
  }

  // Coastal collection is a transaction: a full bag cannot destroy a reward,
  // charge stamina/daily uses, or grant XP for an item that was not received.
  {
    const InteractKind kinds[] = {InteractKind::Rock, InteractKind::Bubble,
                                  InteractKind::ShellBed, InteractKind::Sand,
                                  InteractKind::Drift};
    for (InteractKind kind : kinds) {
      World w;
      w.Init(12001);
      w.tide.flatsWalkable = true;
      w.stamina = 75.f;
      w.rocks = {{Vec2{180.f, 148.f}, false, true, false, ItemId::Clam}};
      w.bubbles = {{Vec2{200.f, 148.f}, false}};
      w.drift = {{Vec2{220.f, 148.f}, ItemId::Driftwood, false}};
      const Vec2 at = kind == InteractKind::ShellBed ? ShellBed().pos : Vec2{180.f, 148.f};
      const Interactable action{kind, at, 10, "", "", 0};
      if (kind == InteractKind::Sand) {
        // Find a successful dig without depending on the private loot table.
        bool found = false;
        for (uint64_t candidate = 1; candidate <= 100; ++candidate) {
          World probe = w;
          probe.seed = candidate;
          probe.inv = {};
          probe.Act(action, nullptr);
          if (Occupied(probe) > 0) { w.seed = candidate; found = true; break; }
        }
        CHECK(found);
      }
      CHECK(FillInventory(w));
      const auto inventory = w.inv;
      const auto xp = w.skillXp;
      const uint64_t flags = w.flags;
      const int forage = w.forageCount;
      const auto message = w.Act(action, nullptr);
      CHECK(message.find("背包满") != std::string::npos);
      CHECK(SameInventory(inventory, w.inv));
      CHECK(w.stamina == 75.f && w.skillXp == xp && w.flags == flags);
      CHECK(w.forageCount == forage && w.shellDigsToday == 0 && w.sandDigsToday == 0);
      CHECK(!w.rocks[0].flipped && !w.rocks[0].looted && w.rocks[0].replaced);
      CHECK(!w.bubbles[0].dug && !w.drift[0].taken);
      w.inv[0] = {};
      w.inv[1] = {};  // Bubble may include a clam-seed bonus.
      w.Act(action, nullptr);
      CHECK(Occupied(w) > kInvSlots - 2);
      if (kind != InteractKind::Drift) CHECK(w.stamina < 75.f);
      if (kind == InteractKind::Rock) CHECK(w.rocks[0].looted && w.rocks[0].flipped);
      if (kind == InteractKind::Bubble) CHECK(w.bubbles[0].dug);
      if (kind == InteractKind::ShellBed) CHECK(w.shellDigsToday == 1);
      if (kind == InteractKind::Sand) CHECK(w.sandDigsToday == 1);
      if (kind == InteractKind::Drift) CHECK(w.drift[0].taken);
      if (kind == InteractKind::Rock || kind == InteractKind::Bubble || kind == InteractKind::Drift) {
        const auto once = w.inv;
        const auto onceXp = w.skillXp;
        const int onceForage = w.forageCount;
        const float stamina = w.stamina;
        w.Act(action, nullptr);
        w.Act(action, nullptr);
        CHECK(SameInventory(once, w.inv) && w.skillXp == onceXp && w.forageCount == onceForage);
        if (kind != InteractKind::Rock) CHECK(w.stamina == stamina);
        if (kind == InteractKind::Rock) {
          CHECK(!w.rocks[0].flipped && w.rocks[0].replaced);
          const float restoredEcology = w.ecology;
          const float restoredStamina = w.stamina;
          w.Act(action, nullptr);
          CHECK(w.ecology == restoredEcology && w.stamina == restoredStamina);
          CHECK(!w.rocks[0].flipped);
        }
      }
    }
  }

  // A full inventory may still accept a matching stack; rejected handles are safe.
  {
    World w;
    w.Init(12005);
    w.tide.flatsWalkable = true;
    w.rocks = {{Vec2{180.f, 148.f}, false, true, false, ItemId::Clam}};
    CHECK(FillInventory(w, ItemId::Clam));
    w.Act({InteractKind::Rock, w.rocks[0].pos, 10, "", "", 0}, nullptr);
    CHECK(w.CountItem(ItemId::Clam) == 2 && w.rocks[0].looted);
    const auto before = w.inv;
    const auto xp = w.skillXp;
    const float stamina = w.stamina;
    for (InteractKind kind : {InteractKind::Rock, InteractKind::Bubble, InteractKind::Drift}) {
      w.Act({kind, {}, 10, "", "", -1}, nullptr);
      w.Act({kind, {}, 10, "", "", 999999}, nullptr);
    }
    CHECK(SameInventory(before, w.inv) && w.skillXp == xp && w.stamina == stamina);
  }

  // The main bubble reward and its optional clam seed must fit together.
  {
    World w;
    w.Init(12002);
    w.bubbles = {{Vec2{200.f, 148.f}, false}};
    const Interactable action{InteractKind::Bubble, w.bubbles[0].pos, 10, "", "", 0};
    bool bonus = false;
    for (uint64_t candidate = 1; candidate <= 100; ++candidate) {
      World probe = w;
      probe.seed = candidate;
      probe.inv = {};
      probe.Act(action, nullptr);
      if (probe.CountItem(ItemId::SeedClam) > 0) { w.seed = candidate; bonus = true; break; }
    }
    CHECK(bonus && FillInventory(w, ItemId::FlowerClam));
    const auto full = w.inv;
    const auto xp = w.skillXp;
    const float stamina = w.stamina;
    CHECK(w.Act(action, nullptr).find("背包满") != std::string::npos);
    CHECK(SameInventory(full, w.inv) && !w.bubbles[0].dug);
    CHECK(w.stamina == stamina && w.skillXp == xp);
    w.inv[1] = {};
    w.Act(action, nullptr);
    CHECK(w.CountItem(ItemId::FlowerClam) == 2 && w.CountItem(ItemId::SeedClam) == 1);
    CHECK(w.bubbles[0].dug);

    World exhausted;
    exhausted.Init(w.seed);
    exhausted.inv = {};
    exhausted.bubbles = w.bubbles;
    exhausted.bubbles[0].dug = false;
    exhausted.stamina = 0;
    CHECK(exhausted.Act(action, nullptr).find("没力气") != std::string::npos);
    CHECK(Occupied(exhausted) == 0 && !exhausted.bubbles[0].dug);
  }

  // Empty sand digs still consume the normal use and effort, even with a full bag.
  {
    World w;
    w.Init(12003);
    w.tide.flatsWalkable = true;
    const Interactable action{InteractKind::Sand, {180.f, 148.f}, 10, "", "", 0};
    bool empty = false;
    for (uint64_t candidate = 1; candidate <= 100; ++candidate) {
      World probe = w;
      probe.seed = candidate;
      probe.inv = {};
      probe.Act(action, nullptr);
      if (Occupied(probe) == 0) { w.seed = candidate; empty = true; break; }
    }
    CHECK(empty && FillInventory(w));
    const auto full = w.inv;
    const auto xp = w.skillXp;
    const float stamina = w.stamina;
    w.Act(action, nullptr);
    CHECK(SameInventory(full, w.inv) && w.skillXp == xp && w.forageCount == 0);
    CHECK(w.stamina == stamina - 7.f && w.sandDigsToday == 1);
  }

  // Story drift does not need inventory capacity and remains a one-shot action.
  {
    for (ItemId item : {ItemId::InjuredBird, ItemId::Bottle, ItemId::DiaryPage}) {
      World w;
      w.Init(12004);
      CHECK(FillInventory(w));
      w.drift = {{Vec2{220.f, 148.f}, item, false}};
      const auto full = w.inv;
      const int eco = w.eco;
      const int diary = w.diaryCount;
      const Interactable action{InteractKind::Drift, w.drift[0].pos, 10, "", "", 0};
      w.Act(action, nullptr);
      w.Act(action, nullptr);
      CHECK(w.drift[0].taken && SameInventory(full, w.inv));
      if (item == ItemId::InjuredBird) CHECK(w.birdDaysLeft == 3);
      if (item == ItemId::Bottle) CHECK(w.eco == eco + 1);
      if (item == ItemId::DiaryPage) CHECK(w.diaryCount == diary + 1);
    }
  }

  // Field prompts must use the same maturity rule as harvesting, in every
  // growing area. A three-day seedling is not a mature four-day melon.
  {
    World w;
    w.Init(12100);
    w.inv = {};
    for (Scene scene : {Scene::Overworld, Scene::Greenhouse, Scene::Island}) {
      w.scene = scene;
      auto& tile = scene == Scene::Overworld ? w.farm[0] :
                   scene == Scene::Greenhouse ? w.ghFarm[0] : w.islandFarm[0];
      const Vec2 point = scene == Scene::Overworld ? FarmCellPos(0, 0) :
                         scene == Scene::Greenhouse ? GhCellPos(0, 0) : IslandFarmCellPos(0);
      tile = {};
      tile.tilled = true;
      tile.crop = CropId::Melon;
      tile.stage = 3;
      tile.watered = false;
      w.player = point;
      auto action = w.Query(point);
      CHECK(action.kind == InteractKind::Farm && std::string(action.verb) == "浇");
      tile.watered = true;
      action = w.Query(point);
      CHECK(action.kind == InteractKind::Farm && std::string(action.verb) == "看看");
      tile.stage = w.GrowNeed(tile.crop);
      action = w.Query(point);
      CHECK(action.kind == InteractKind::Farm && std::string(action.verb) == "收");
    }
  }
  // Consumable field upgrades cannot accidentally harvest/water or consume a
  // second scarecrow when the requested upgrade is already installed.
  {
    World w;
    w.Init(12101);
    w.inv = {};
    auto& tile = w.farm[0];
    tile.tilled = true;
    tile.crop = CropId::Greens;
    tile.stage = 0;
    CHECK(w.AddItem(ItemId::SpeedGro, 2, w.AbsDay()) == 2);
    w.hotbarSel = 0;
    w.ActFarmTile(tile, false);
    CHECK(tile.speedGro && !tile.fertilized && w.CountItem(ItemId::SpeedGro) == 1);
    const float stamina = w.stamina;
    w.ActFarmTile(tile, false);
    CHECK(tile.crop == CropId::Greens && tile.speedGro && w.CountItem(ItemId::SpeedGro) == 1);
    CHECK(w.stamina == stamina);
    tile.stage = w.GrowNeed(tile.crop);
    w.ActFarmTile(tile, false);
    CHECK(tile.crop == CropId::Greens && tile.speedGro && w.CountItem(ItemId::SpeedGro) == 1);
    CHECK(w.stamina == stamina);
    w.inv = {};
    w.ActFarmTile(tile, false);
    CHECK(tile.crop == CropId::None && !tile.speedGro && !tile.fertilized && tile.fertTier == 0);
    w.inv = {};
    CHECK(w.AddItem(ItemId::ScarecrowKit, 2, w.AbsDay()) == 2);
    w.scarecrowOnFarm = false;
    w.flags &= ~static_cast<uint64_t>(Flag::HasScarecrow);
    const Interactable action{InteractKind::Farm, FarmCellPos(0, 0), 6, "", "", 0};
    w.Act(action, nullptr);
    w.Act(action, nullptr);
    CHECK(w.scarecrowOnFarm && w.CountItem(ItemId::ScarecrowKit) == 1);
    w.inv = {};
    CHECK(w.AddItem(ItemId::SprinklerFine, 2, w.AbsDay()) == 2);
    w.ActFarmTile(tile, false);
    tile.watered = false;
    tile.crop = CropId::Greens;
    tile.stage = w.GrowNeed(tile.crop);
    w.ActFarmTile(tile, false);
    CHECK(tile.crop == CropId::Greens && tile.sprinklerTier == 2 && !tile.watered && w.CountItem(ItemId::SprinklerFine) == 1);
  }

  // Bulk trading must retain every crop's seed, not just the four starter
  // varieties. Newly bought seeds must survive an ordinary shop sale.
  for (int c = 1; c < int(CropId::COUNT); ++c) {
    World w;
    w.Init(12102);
    w.inv = {};
    const auto crop = static_cast<CropId>(c);
    CHECK(w.AddItem(CropSeedOf(crop), 2, w.AbsDay()) == 2);
    CHECK(w.AddItem(CropHarvestOf(crop), 1, w.AbsDay()) == 1);
    w.SellAtShop(nullptr);
    CHECK(w.CountItem(CropSeedOf(crop)) == 2);
  }

  // Construction plans remain queryable without a kit. Looking cannot spend
  // materials; carrying a kit enables real placement, then the actual machine.
  {
    const InteractKind kinds[] = {InteractKind::Keg, InteractKind::Jar, InteractKind::Hive,
        InteractKind::Tapper, InteractKind::MushroomBox, InteractKind::RecycleBin};
    const ItemId kits[] = {ItemId::KegKit, ItemId::JarKit, ItemId::HiveKit,
        ItemId::TapperKit, ItemId::MushroomBoxKit, ItemId::RecycleKit};
    for (int i = 0; i < 6; ++i) {
      World w;
      w.Init(12103);
      w.inv = {};
      w.player = w.PlayPlace(kinds[i]).pos;
      const auto plan = w.Query(w.player);
      CHECK(plan.kind == kinds[i] && plan.index == -1 && std::string(plan.verb) == "看图");
      const auto before = w.inv;
      const int money = w.money;
      w.Act(plan, nullptr);
      CHECK(w.machines.empty() && SameInventory(w.inv, before) && w.money == money);
      CHECK(w.AddItem(kits[i], 1, w.AbsDay()) == 1);
      w.hotbarSel = 0;
      const auto action = w.Query(w.player);
      CHECK(action.kind == kinds[i] && action.index == -1);
      w.Act(action, nullptr);
      CHECK(w.machines.size() == 1 && w.CountItem(kits[i]) == 0);
      CHECK(w.Query(w.player).kind == kinds[i] && w.Query(w.player).index == 0);
    }
    World w;
    w.Init(12104);
    w.player = {HomeRect().pos.x, HomeRect().pos.y + 8};
    CHECK(w.Query(w.player).kind == InteractKind::DoorHome);
  }

  // Elevator travel is a checked Core action. Its surface entry must really
  // leave the mine, and unavailable/remote requests must preserve the floor.
  {
    World w;
    w.Init(12110);
    std::string message;
    CHECK(!w.TryTakeMineElevator(5, &message));
    w.scene = Scene::Mine;
    w.mineKind = MineKind::Town;
    w.mineFloor = 10;
    w.GenerateMineFloor();
    w.player = w.PlayPlace(InteractKind::Elevator).pos;
    const auto inventory = w.inv;
    const int money = w.money;
    for (int floor : {-1, 2, 4, 6, 15, 121, 2147483647}) {
      CHECK(!w.TryTakeMineElevator(floor, &message));
      CHECK(w.mineFloor == 10 && w.scene == Scene::Mine && w.mineElevator == 10);
      CHECK(SameInventory(w.inv, inventory) && w.money == money);
    }
    w.player = {80, 88};
    CHECK(!w.TryTakeMineElevator(5, &message) && w.mineFloor == 10);
    w.player = w.PlayPlace(InteractKind::Elevator).pos;
    CHECK(w.TryTakeMineElevator(5, &message));
    CHECK(w.mineFloor == 5 && w.mineElevator == 10 && w.scene == Scene::Mine);
    w.player = w.PlayPlace(InteractKind::Elevator).pos;
    CHECK(w.TryTakeMineElevator(1, &message) && w.mineFloor == 1);
    w.player = w.PlayPlace(InteractKind::Elevator).pos;
    World doorExit = w;
    doorExit.ExitInterior();
    CHECK(w.TryTakeMineElevator(0, &message) && w.scene == Scene::Overworld);
    CHECK(Dist(w.player, doorExit.player) < 0.001f && w.CanWalk(w.player));
    CHECK(Dist(w.player, MineEntrance().pos) > MineEntrance().radius);
    CHECK(SameInventory(w.inv, inventory) && w.money == money);
    for (MineKind kind : {MineKind::Skull, MineKind::Volcano}) {
      w.scene = kind == MineKind::Skull ? Scene::Skull : Scene::Volcano;
      w.mineKind = kind;
      w.player = {80, 56};
      CHECK(!w.TryTakeMineElevator(5, &message));
    }
    for (int id = 0; id <= int(MobKind::Dragon); ++id) {
      for (int other = 0; other < id; ++other)
        CHECK(std::string(MobName(static_cast<MobKind>(id))) != MobName(static_cast<MobKind>(other)));
    }
  }

  // Island sprinklers must match the 4x3 islandFarm array (kIslandFarmN == 12)
  // without reading/writing adjacent World fields, and Beach outdoor farm must
  // ignore sprinkler bits in TickFarmDaily.
  {
    World w;
    w.Init(12201);
    const bool autoBefore = w.autoCollect;
    const int jojaBefore = w.jojaBought;
    const NpcId guestBefore = w.movieGuest;
    const int movieBefore = w.movieDay;
    const uint64_t cookBefore = w.cookLearned;
    const uint64_t cookHiBefore = w.cookLearnedHi;
    w.ApplySprinklers();
    CHECK(w.autoCollect == autoBefore && w.jojaBought == jojaBefore &&
          w.movieGuest == guestBefore && w.movieDay == movieBefore &&
          w.cookLearned == cookBefore && w.cookLearnedHi == cookHiBefore);
    for (int i = 0; i < kIslandFarmN; ++i) CHECK(!w.islandFarm[i].watered);

    w.islandFarm[5].tilled = true;
    w.islandFarm[5].sprinkler = true;
    w.islandFarm[5].sprinklerTier = 1;
    w.ApplySprinklers();
    CHECK(w.islandFarm[5].watered && w.islandFarm[1].watered && w.islandFarm[9].watered &&
          w.islandFarm[4].watered && w.islandFarm[6].watered);
    CHECK(!w.islandFarm[0].watered && !w.islandFarm[11].watered);

    World beach;
    beach.Init(12202);
    beach.farmLayout = FarmLayout::Beach;
    beach.forecast.weather = Weather::Clear;
    beach.farm[0].tilled = true;
    beach.farm[0].crop = CropId::Greens;
    beach.farm[0].stage = 0;
    beach.farm[0].watered = false;
    beach.farm[0].sprinkler = true;
    beach.farm[0].sprinklerTier = 2;
    beach.TickFarmDaily(false);
    CHECK(beach.farm[0].stage == 0 && !beach.farm[0].watered);
  }

  // Cooked meals and raw/artisan edibles restore HP as well as stamina, while
  // free Tea restores stamina only.
  {
    World w;
    w.Init(12203);
    w.inv = {};
    w.hp = 40.f;
    w.stamina = 40.f;
    CHECK(w.AddItem(ItemId::Fruit, 1, w.AbsDay()) == 1);
    w.hotbarSel = 0;
    CHECK(w.TryEatSelected(nullptr));
    CHECK(w.hp > 40.f && w.stamina > 40.f);

    w.inv = {};
    w.hp = 40.f;
    w.stamina = 40.f;
    CHECK(w.AddItem(ItemId::GrandmaClam, 1, w.AbsDay()) == 1);
    w.hotbarSel = 0;
    CHECK(w.TryEatSelected(nullptr));
    CHECK(w.hp >= 60.f && w.stamina >= 60.f && w.foodBuff == BuffId::Luck);

    w.inv = {};
    w.hp = 40.f;
    w.stamina = 40.f;
    CHECK(w.AddItem(ItemId::Cheese, 1, w.AbsDay()) == 1);
    w.hotbarSel = 0;
    CHECK(w.TryEatSelected(nullptr));
    CHECK(w.hp > 40.f && w.stamina > 40.f);

    w.inv = {};
    w.hp = 40.f;
    w.stamina = 40.f;
    CHECK(w.AddItem(ItemId::Tea, 1, w.AbsDay()) == 1);
    w.hotbarSel = 0;
    CHECK(w.TryEatSelected(nullptr));
    CHECK(w.hp == 40.f && w.stamina == 48.f);
  }

  // Eating from the back of a bag neither consumes a zero-benefit serving
  // nor swaps what the player is holding. Preview and rules cover every item.
  {
    World w;
    w.Init(12204);
    w.inv = {};
    w.hotbarSel = 0;
    w.inv[0] = InvSlot{ItemId::Fruit, 3, w.AbsDay(), 3};
    w.inv[17] = InvSlot{ItemId::Fruit, 2, w.AbsDay(), 0};
    const auto before = w.inv;
    CHECK(!w.TryEatSlot(17, nullptr) && SameInventory(before, w.inv));
    for (int bad : {-1, 24, 9999}) CHECK(!w.TryEatSlot(bad, nullptr));
    w.hp -= 3;
    CHECK(w.TryEatSlot(17, nullptr) && w.hp == w.hpMax);
    CHECK(w.inv[0].count == 3 && w.inv[0].quality == 3 && w.inv[17].count == 1 && w.hotbarSel == 0);
    w.inv[17] = InvSlot{ItemId::Tea, 1, w.AbsDay(), 0};
    w.hp -= 5;
    CHECK(!w.TryEatSlot(17, nullptr) && w.inv[17].count == 1);
    w.stamina -= 2;
    CHECK(w.TryEatSlot(17, nullptr) && w.stamina == kStaminaMax && w.hp == w.hpMax - 5);
    w.hp = w.hpMax;
    w.inv[17] = InvSlot{ItemId::FishSoup, 2, w.AbsDay(), 0};
    CHECK(w.TryEatSlot(17, nullptr) && w.foodBuff == BuffId::Fishing && w.foodBuffDays == 2);
    CHECK(!w.TryEatSlot(17, nullptr) && w.inv[17].count == 1);
    w.inv[18] = InvSlot{ItemId::BoiledClam, 2, w.AbsDay(), 0};
    CHECK(!w.TryEatSlot(18, nullptr));
    w.stamina -= 7;
    CHECK(w.TryEatSlot(18, nullptr) && w.stamina == kStaminaMax && w.foodBuffDays == 2);
    w.foodBuffDays = 1;
    CHECK(w.TryEatSlot(17, nullptr) && w.foodBuffDays == 2);
    const float base = w.hpMax;
    w.inv[19] = InvSlot{ItemId::StarFruit, 6, w.AbsDay(), 0};
    for (int i = 1; i <= 5; ++i) {
      CHECK(w.FoodFor(ItemId::StarFruit).maxHpGain == 5);
      CHECK(w.TryEatSlot(19, nullptr) && w.hpMax == base + 5 * i && w.hp == w.hpMax);
    }
    CHECK(!w.TryEatSlot(19, nullptr) && w.inv[19].count == 1 && w.FoodFor(ItemId::CropStar).maxHpGain == 0);
    CHECK(w.FoodFor(ItemId::COUNT).stamina == 0);
    for (int i = 1; i < int(ItemId::COUNT); ++i) {
      const auto id = static_cast<ItemId>(i);
      const auto food = w.FoodFor(id);
      w.stamina = 10;
      w.hp = 10;
      w.foodBuff = BuffId::None;
      w.foodBuffDays = 0;
      w.inv[23] = InvSlot{id, 2, w.AbsDay(), 2};
      CHECK(w.TryEatSlot(23, nullptr) == (food.stamina > 0));
      CHECK(w.stamina == 10 + food.stamina && w.hp == 10 + food.hp);
      CHECK(w.foodBuff == food.buff && w.foodBuffDays == food.days);
      CHECK(w.inv[23].count == (food.stamina > 0 ? 1 : 2));
      CHECK(w.hotbarSel == 0 && w.inv[0].count == 3);
    }
  }

  // The stove, basket, actual meal and save agree on every serving.
  {
    static_assert(int(ItemId::BoiledClam)==17 && int(ItemId::FriedEgg)==64 &&
                  int(ItemId::FishSoup)==65 && int(ItemId::FoodFirst)==393 &&
                  int(ItemId::CropExtraEnd)==566, "existing item ids moved");
    const Recipe* list = Recipes(nullptr);
    int n = 0;
    CHECK(Recipes(&n)==list && n==92);
    std::array<bool,size_t(ItemId::COUNT)> seen{};
    World autumn;
    autumn.Init(6812);
    autumn.AdvanceTo(600, 56);
    autumn.inv = {};
    for (int i=0; i<n; ++i) {
      World w = autumn;
      const auto& r = list[i];
      CHECK(!seen[size_t(r.result)]);
      seen[size_t(r.result)] = true;
      CHECK(std::string(r.name).find("灶上")==std::string::npos);
      CHECK(std::string(r.name).size()>=6 && std::string(r.desc).size()>=12);
      CHECK(r.result==ItemId::RiceWine || std::string(r.name)==ItemName(r.result));
      for (int j=0; j<i; ++j) CHECK(std::strcmp(r.name,list[j].name)!=0);
      for (size_t j=0; j<r.need.size(); ++j)
        if (r.need[j]!=ItemId::None) CHECK(w.AddItem(r.need[j],r.qty[j],w.AbsDay())==r.qty[j]);
      auto before = w.inv;
      const auto plan = w.PlanCooking(i);
      CHECK(plan.available && plan.reason.empty() && SameInventory(before,w.inv));
      for (int j=0; j<plan.ingredientCount; ++j)
        CHECK(plan.ingredients[j].required==plan.ingredients[j].owned);
      std::string msg;
      CHECK(w.TryCook(i,&msg) && SameInventory(plan.inventory,w.inv));
      CHECK(w.CountItem(r.result)==1 && Occupied(w)==1 && msg.find(ItemName(r.result))!=std::string::npos);
      CHECK(!IsCropHarvest(r.result) && !IsFruitOrBerry(r.result) && !IsSeafood(r.result));
      const auto meal = w.FoodFor(r.result);
      const int gain = std::max(8,r.buffMin*2);
      CHECK(meal.stamina==gain && meal.buff==r.buff);
      CHECK(meal.hp==(r.result==ItemId::Tea ? 0 : r.plated ? std::max(20,gain) : gain));
      CHECK(meal.days==(r.buff==BuffId::None ? 0 : r.plated ? 2 : 1));
      if (i < 12) CHECK(w.HasCookedRecipe(i));
      if (i==1 || i==10 || i==11 || i==17 || i==91) {
        World restored;
        CHECK(SaveReload(w,"kitchen-identity",&restored));
        CHECK(SameInventory(w.inv,restored.inv));
        CHECK(restored.FoodFor(w.inv[0].id).buff==r.buff);
      }
      w.stamina = 10;
      w.hp = 10;
      w.foodBuff = BuffId::None;
      w.foodBuffDays = 0;
      CHECK(w.TryEatSlot(0,&msg));
      CHECK(w.stamina==10+meal.stamina && w.hp==10+meal.hp && w.foodBuff==r.buff);
      CHECK(Occupied(w)==0);
    }
    for (auto pair : {std::pair<ItemId,ItemId>{ItemId::BoiledFlowerClam,ItemId::BoiledClam},
                      {ItemId::GreensEgg,ItemId::FriedEgg},{ItemId::RoeCongee,ItemId::FishSoup}}) {
      CHECK(IsGift(pair.first) && IsCookFood(pair.first) && ShopKeepsItem(pair.first));
      CHECK(ProcessKeg(pair.first)==ItemId::None && ProcessJar(pair.first)==ItemId::None);
      CHECK(SellPrice(pair.first,0,0)==SellPrice(pair.second,0,0));
      for (int j=0; j<int(NpcId::COUNT); ++j)
        CHECK(GiftTasteOf(static_cast<NpcId>(j),pair.first)==GiftTasteOf(static_cast<NpcId>(j),pair.second));
    }
    CHECK(!autumn.PlanCooking(-1).available && !autumn.PlanCooking(n).available);
    CHECK(!autumn.TryCook(-1,nullptr) && !autumn.TryCook(n,nullptr));
    World w = autumn;
    const int day = w.AbsDay();
    w.inv[0] = {ItemId::Clam,3,day-3,2};
    w.inv[1] = {ItemId::Clam,3,day,0};
    w.inv[2] = {ItemId::Clam,3,day-2,0};
    CHECK(w.PlanCooking(0).ingredients[0].starred==0);
    CHECK(w.TryCook(0,nullptr));
    CHECK(w.inv[0].count==3 && w.inv[1].count==2 && w.CountItem(ItemId::Clam)==5);
    const auto plan = w.PlanCooking(0);
    CHECK(plan.ingredients[0].starred==2 && plan.ingredients[0].highestQuality==2);
    CHECK(w.TryCook(0,nullptr) && w.inv[0].count==1 && w.inv[0].quality==2);
    CHECK(FillInventory(w, ItemId::Egg));
    w.inv[0].count = 2;
    auto before = w.inv;
    CHECK(!w.PlanCooking(7).available && !w.TryCook(7,nullptr) && SameInventory(before,w.inv));
    w.inv[0].count = 1;
    CHECK(w.PlanCooking(7).available && w.TryCook(7,nullptr));
    CHECK(w.CountItem(ItemId::FriedEgg)==1 && Occupied(w)==kInvSlots);
    w = autumn;
    w.inv[0]={ItemId::Seaweed,5,day,0};
    const auto repeat=w.PlanCooking(39);
    CHECK(!repeat.available && repeat.ingredientCount==1 && repeat.ingredients[0].required==6);
    CHECK(!w.TryCook(39,nullptr) && w.inv[0].count==5);
    w.inv[0].count=6;
    CHECK(w.PlanCooking(39).available && w.TryCook(39,nullptr) && w.CountItem(ItemId::Seaweed)==0);
    w = autumn;
    w.inv[0]={ItemId::Tea,kMaxTea,day,0};
    CHECK(!w.PlanCooking(3).available && !w.TryCook(3,nullptr));
    w.wineJarsLeft=0;
    CHECK(!w.PlanCooking(6).available && !w.TryCook(6,nullptr));
    w.Init(1218);
    w.AddItem(ItemId::Crab,2,w.AbsDay());
    CHECK(!w.PlanCooking(5).available && !w.TryCook(5,nullptr) && w.CountItem(ItemId::Crab)==2);
  }

  // Grain keg outputs and gold smelting must have positive value-add without
  // breaking shop gift preservation.
  {
    for (CropId c : {CropId::Corn, CropId::Hops, CropId::Wheat, CropId::Rice}) {
      const ItemId harvest = CropHarvestOf(c);
      const ItemId kegged = ProcessKeg(harvest);
      CHECK(kegged == ItemId::RiceWine);
      CHECK(SellPrice(kegged, 0, 0) > SellPrice(harvest, 0, 0));
    }
    CHECK(ShopKeepsItem(ItemId::RiceWine));
    CHECK(SellPrice(ItemId::GoldBar, 0, 0) > 5 * SellPrice(ItemId::GoldOre, 0, 0));
  }

  // SpeedGro accelerates crop maturity by exactly one day ("少长一天"), not 2x.
  {
    World w;
    w.Init(12204);
    w.forecast.weather = Weather::Clear;
    auto& tile = w.ghFarm[0];
    tile = {};
    tile.tilled = true;
    tile.crop = CropId::Ancient;  // 6-day crop -> 5 days with SpeedGro
    tile.speedGro = true;
    tile.stage = 0;
    for (int d = 1; d <= 4; ++d) {
      tile.watered = true;
      w.TickFarmDaily(false);
    }
    CHECK(tile.stage == 5 && !w.FarmReady(tile));
    tile.watered = true;
    w.TickFarmDaily(false);
    CHECK(tile.stage == 6 && w.FarmReady(tile));
  }

  // Combat level-ups immediately refresh hpMax and saturate XP safely.
  {
    World w;
    w.Init(12205);
    const float baseHp = w.hpMax;
    w.AddSkillXp(SkillId::Combat, 100);  // level 0 -> 1
    CHECK(w.SkillLevel(SkillId::Combat) == 1 && w.hpMax == baseHp + 5.f);
    w.AddSkillXp(SkillId::Combat, std::numeric_limits<int>::max());
    CHECK(w.skillXp[int(SkillId::Combat)] <= std::numeric_limits<int>::max() - 10000);
    const std::string path = tide_test::SavePath("combat_xp_cap");
    CHECK(w.Save(path));
    std::remove(path.c_str());
  }

  // GetCropDef and FishOf return stable per-ID references without aliasing.
  {
    const CropDef& greens = GetCropDef(CropId::Greens);
    const CropDef& melon = GetCropDef(CropId::Melon);
    CHECK(greens.id == CropId::Greens && melon.id == CropId::Melon && greens.id != melon.id);
    const FishDef& f0 = FishOf(0);
    const FishDef& f1 = FishOf(1);
    CHECK(f0.index == 0 && f1.index == 1 && std::string(f0.name) != f1.name);
  }

  // WalnutBush does not waste stamina when full/capped; single incubator blocks
  // simultaneous eggs across coop and barn; Parrot dialogue matches journal;
  // low-stamina effort builds fatigue; ForecastLows stays valid across year-end.
  {
    World w;
    w.Init(12206);
    w.scene = Scene::Island;
    w.walnuts = kWalnutGoal;
    const float st0 = w.stamina;
    w.Act({InteractKind::WalnutBush, w.PlayPlace(InteractKind::WalnutBush).pos, 10, "", "", 0}, nullptr);
    CHECK(w.stamina == st0 && w.walnutBushToday == 0);
    w.walnuts = 0;
    CHECK(FillInventory(w));
    w.Act({InteractKind::WalnutBush, w.PlayPlace(InteractKind::WalnutBush).pos, 10, "", "", 0}, nullptr);
    CHECK(w.stamina == st0 && w.walnutBushToday == 0);

    World inc;
    inc.Init(12207);
    inc.EnterScene(Scene::Coop);
    inc.inv = {};
    CHECK(inc.AddItem(ItemId::Egg, 1, inc.AbsDay()) == 1);
    CHECK(inc.AddItem(ItemId::DinoEgg, 1, inc.AbsDay()) == 1);
    inc.hotbarSel = 0;
    CHECK(inc.TryIncubate(nullptr));
    inc.hotbarSel = 1;
    CHECK(!inc.TryIncubate(nullptr) && inc.CountItem(ItemId::DinoEgg) == 1);

    const auto lines = TalkLines(NpcId::Parrot, {1, 1, 600.f}, {}, 0, 0, false, ItemId::None);
    CHECK(!lines.empty() && std::string(lines[0].text).find("船票") == std::string::npos);

    World tired;
    tired.Init(12208);
    tired.stamina = 25.f;
    tired.fatigue = 0.f;
    CHECK(tired.TrySpendStamina(8.f, nullptr));
    CHECK(tired.fatigue > 0.f);

    const auto yearEnd = ForecastLows({1, kDaysPerYear, 6 * 60.f}, 5);
    CHECK(yearEnd.size() == 5);
    for (const auto& m : yearEnd)
      CHECK(m.year >= 1 && m.day >= 1 && m.day <= kDaysPerYear && m.minuteOfDay >= 0 &&
            m.minuteOfDay < kMinutesPerDay);
  }

  // AutoDecide / AutoRun regressions:
  // 1) FruitTree #3 is Autumn (FruitTreeSeason), not Winter, and unready tapped sap is skipped.
  // 2) Island Volcano entry allows mem.mineN == 12 left over from an earlier 07:00 town mine trip.
  // 3) Idle morning wait on a Clear Autumn day with bus & Fishing >= 6 waits for the 12:00
  //    desert legend window instead of sleeping to dawn at ~10 AM.
  {
    World wt;
    wt.Init(12209);
    wt.clock.day = 90;  // Winter
    wt.clock.minute = 13 * 60.f;
    wt.tide.flatsWalkable = false;
    wt.shopOpenToday = true;
    wt.pondFish = ItemId::Fish;
    wt.pondRoe = false;
    for (auto& t : wt.fruitTrees) {
      t.stage = 3;
      t.harvested = false;
      t.tapped = true;
      t.sapReadyAbsDay = wt.AbsDay() + 1;
    }
    for (auto& n : wt.npcs) n.lastTalkDay = wt.AbsDay();
    for (auto& a : wt.coopAnimals) { a.fed = true; a.produceReady = false; }
    for (auto& a : wt.barnAnimals) { a.fed = true; a.produceReady = false; }
    wt.inv = {};
    AutoMem mem;
    mem.day = wt.AbsDay();
    mem.fishN = 6;
    mem.mineN = 30;
    mem.talkN = 6;
    mem.openedShop = true;
    const AutoGoal gTree = AutoDecide(wt, mem);
    CHECK(!gTree.why || std::strcmp(gTree.why, "果树") != 0);

    World isl;
    isl.Init(12210);
    isl.EnterScene(Scene::Island);
    isl.walnuts = kWalnutGoal;
    isl.qiQuests = 4;
    isl.stamina = 60.f;
    isl.hp = 100.f;
    isl.inv = {};
    CHECK(isl.AddItem(ItemId::PrismShard, 1, isl.AbsDay()) == 1);
    for (auto& n : isl.npcs) n.lastTalkDay = isl.AbsDay();
    AutoMem imem;
    imem.day = isl.AbsDay();
    imem.mineN = 12;
    const AutoGoal gVolc = AutoDecide(isl, imem);
    CHECK(gVolc.why && std::strcmp(gVolc.why, "火礁") == 0);

    World leg;
    leg.Init(12211);
    leg.clock.day = 60;  // Autumn
    leg.clock.minute = 9 * 60.f;
    leg.forecast.weather = Weather::Clear;
    leg.tide.flatsWalkable = false;
    leg.shopOpenToday = true;
    leg.pondFish = ItemId::Fish;
    leg.pondRoe = false;
    leg.sitting = true;
    SetFlag(leg.flags, Flag::HasBus);
    leg.skillXp[static_cast<size_t>(SkillId::Fishing)] = 2000;
    leg.legendCaught = 0x0Fu;  // only desert legend (bit 4, 12:00-16:00 Clear Autumn) left
    for (auto& t : leg.fruitTrees) { t.harvested = true; t.tapped = false; t.sapReadyAbsDay = -1; }
    for (auto& n : leg.npcs) n.lastTalkDay = leg.AbsDay();
    for (auto& a : leg.coopAnimals) { a.fed = true; a.produceReady = false; }
    for (auto& a : leg.barnAnimals) { a.fed = true; a.produceReady = false; }
    leg.inv = {};
    AutoMem lmem;
    lmem.day = leg.AbsDay();
    lmem.fishN = 6;
    lmem.mineN = 30;
    lmem.talkN = 6;
    lmem.openedShop = true;
    const int startDay = leg.AbsDay();
    AutoRunStats st{};
    AutoRun(leg, lmem, 65, 1, &st, nullptr);
    CHECK(st.sleeps == 0);
    CHECK(leg.AbsDay() == startDay);
    CHECK(leg.clock.minute >= 12 * 60.f);
    CHECK(leg.desertVisits >= 1);
  }

  // W3-1 / v7.2.0: TideLowHeight / IsSpringTideLow harmonic spring tide detection.
  {
    const auto day1Lows = ForecastLows(Clock{1, 1, 6 * 60.f}, 3);
    CHECK(day1Lows.size() == 3);
    CHECK(TideLowHeight(day1Lows[0]) <= kSpringTideLowThreshold);
    CHECK(IsSpringTideLow(day1Lows[0]));
    int springBySeason[4] = {0, 0, 0, 0};
    int normalBySeason[4] = {0, 0, 0, 0};
    for (int day = 1; day <= kDaysPerYear; ++day) {
      const auto lows = ForecastLows(Clock{1, day, 6 * 60.f}, 1);
      CHECK(lows.size() == 1);
      const float h = TideLowHeight(lows[0]);
      CHECK(h >= 0.02f && h <= 0.45f);
      const int sIdx = static_cast<int>(GetSeason(day));
      if (IsSpringTideLow(lows[0])) springBySeason[sIdx]++;
      else normalBySeason[sIdx]++;
    }
    for (int s = 0; s < 4; ++s) {
      CHECK(springBySeason[s] >= 4 && springBySeason[s] <= 12);
      CHECK(normalBySeason[s] >= 15);
    }
  }

  // W3-1 / v7.2.0 (UX-04): Structured shipping bin ledger in memory, save-format neutral.
  {
    World w;
    w.Init(72001);
    CHECK(w.lastBinSettlement.settleDay == -1);
    CHECK(w.lastBinSettlement.totalEarned == 0);
    CHECK(w.lastBinSettlement.totalItems == 0);
    CHECK(w.lastBinSettlement.entries.empty());

    const int shipDay = w.AbsDay();
    w.bin = {};
    // Slot 0 and Slot 1: same item, quality, and freshness day -> merged into one row.
    w.bin[0] = InvSlot{ItemId::Clam, 2, shipDay, 0};
    w.bin[1] = InvSlot{ItemId::Clam, 3, shipDay, 0};
    // Slot 2: same item, gold quality -> distinct row.
    w.bin[2] = InvSlot{ItemId::Clam, 1, shipDay, 2};
    // Slot 3: distinct item -> distinct row.
    w.bin[3] = InvSlot{ItemId::CropRadish, 4, shipDay, 0};

    const int moneyBefore = w.money;
    const int expectedClam0 = w.ValueOf(ItemId::Clam, 0, 0);
    const int expectedClam2 = w.ValueOf(ItemId::Clam, 0, 2);
    const int expectedRadish = w.ValueOf(ItemId::CropRadish, 0, 0);
    const int expectedTotal = expectedClam0 * 5 + expectedClam2 * 1 + expectedRadish * 4;

    w.AdvanceTo(6 * 60.f, 1);
    CHECK(w.lastBinSettlement.settleDay == w.AbsDay());
    CHECK(w.money - moneyBefore == expectedTotal);
    CHECK(w.lastBinSettlement.totalEarned == expectedTotal);
    CHECK(w.lastBinSettlement.totalItems == 10);
    CHECK(w.lastBinSettlement.entries.size() == 3);
    int sumSub = 0;
    bool sawMergedClam = false, sawGoldClam = false, sawRadish = false;
    for (const auto& e : w.lastBinSettlement.entries) {
      CHECK(e.subtotal == e.unitPrice * e.count);
      sumSub += e.subtotal;
      if (e.id == ItemId::Clam && e.quality == 0) {
        CHECK(e.count == 5 && e.unitPrice == expectedClam0);
        sawMergedClam = true;
      } else if (e.id == ItemId::Clam && e.quality == 2) {
        CHECK(e.count == 1 && e.unitPrice == expectedClam2);
        sawGoldClam = true;
      } else if (e.id == ItemId::CropRadish && e.quality == 0) {
        CHECK(e.count == 4 && e.unitPrice == expectedRadish);
        sawRadish = true;
      }
    }
    CHECK(sumSub == expectedTotal);
    CHECK(sawMergedClam && sawGoldClam && sawRadish);

    // Save/load preserves CHAOjian 12 compatibility and leaves transient ledger clear on load.
    const std::string tmpSave = tide_test::SavePath("w3_1_bin_ledger");
    CHECK(w.Save(tmpSave));
    World loaded;
    CHECK(loaded.Load(tmpSave));
    CHECK(loaded.money == w.money);
    CHECK(loaded.lastBinSettlement.settleDay == -1);
    CHECK(loaded.lastBinSettlement.entries.empty());
    std::remove(tmpSave.c_str());

    // Next morning with an empty bin clears previous day's ledger cleanly.
    w.AdvanceTo(6 * 60.f, 1);
    CHECK(w.lastBinSettlement.settleDay == w.AbsDay());
    CHECK(w.lastBinSettlement.totalEarned == 0);
    CHECK(w.lastBinSettlement.totalItems == 0);
    CHECK(w.lastBinSettlement.entries.empty());
  }

  if (gFails) {
    std::printf("test_regressions: %d checks failed\n", gFails);
    return 1;
  }
  std::printf("test_regressions: all checks passed\n");
  return 0;
}
