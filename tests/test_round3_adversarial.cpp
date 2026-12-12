// Round 3 adversarial C++ tests: ValidSavedWorld corruption rejection,
// atomic TryCraftIndex/TryCook rollback when inventory is full,
// outdoor-rain vs greenhouse-dry planting consistency, and shipping bin safety.

#include "Content.hpp"
#include "Types.hpp"
#include "World.hpp"

#include <array>
#include <cstdio>
#include <filesystem>
#include <limits>
#include <string>

using namespace tide;

namespace {

int gChecks = 0;
int gFails = 0;

#define CHECK(cond)                                                            \
  do {                                                                         \
    ++gChecks;                                                                 \
    if (!(cond)) {                                                             \
      std::printf("ROUND3_ADV_FAIL %s:%d  %s\n", __FILE__, __LINE__, #cond);   \
      ++gFails;                                                                \
    }                                                                          \
  } while (0)

template <size_t N>
bool SameInv(const std::array<InvSlot, N>& a, const std::array<InvSlot, N>& b) {
  for (size_t i = 0; i < N; ++i) {
    if (a[i].id != b[i].id || a[i].count != b[i].count ||
        a[i].day != b[i].day || a[i].quality != b[i].quality)
      return false;
  }
  return true;
}

void FillRemainingWithUniqueArtifacts(World& w, size_t startSlot) {
  int artIdx = 0;
  for (size_t i = startSlot; i < w.inv.size(); ++i) {
    const ItemId filler = static_cast<ItemId>(static_cast<int>(ItemId::ArtFirst) + artIdx);
    ++artIdx;
    w.inv[i] = InvSlot{filler, 1, w.AbsDay(), 0};
  }
}

void TestSaveCorruptionRejection() {
  const std::string path = "/tmp/moc_r3_adv_save.txt";
  std::filesystem::remove(path);

  // 1. Valid baseline save loads cleanly.
  World baseline;
  baseline.Init(20261213);
  baseline.money = 777;
  CHECK(baseline.Save(path));

  World loaded;
  loaded.Init(1);
  CHECK(loaded.Load(path));
  CHECK(loaded.money == 777);

  // 2. Corrupted states are rejected directly by Save() via ValidSavedWorld().
  {
    World bad = baseline;
    bad.knockoutCount = -3;
    CHECK(!bad.Save(path));
  }
  {
    World bad = baseline;
    bad.rescueCount = -1;
    CHECK(!bad.Save(path));
  }
  {
    World bad = baseline;
    bad.storyStage = -5;
    CHECK(!bad.Save(path));
  }
  {
    World bad = baseline;
    bad.petHearts = kHeartMax + 10;
    CHECK(!bad.Save(path));
  }

  // 3. Corrupted text payload on disk is rejected by Load() without mutating live world.
  {
    const std::string badPath = "/tmp/moc_r3_adv_corrupt.txt";
    std::FILE* fp = std::fopen(badPath.c_str(), "wb");
    CHECK(fp != nullptr);
    if (fp) {
      std::fputs("CHAOjian 12\nseed 1\nday -5\nmoney 500\n", fp);
      std::fclose(fp);
    }
    World probe;
    probe.Init(20261213);
    probe.money = 1234;
    CHECK(!probe.Load(badPath));
    CHECK(probe.money == 1234);
    std::filesystem::remove(badPath);
  }

  // 4. Saturated INT_MAX knockoutCount/rescueCount STILL accepted as valid by Save() & Load().
  {
    World sat = baseline;
    sat.knockoutCount = std::numeric_limits<int>::max();
    sat.rescueCount = std::numeric_limits<int>::max();
    CHECK(sat.Save(path));
    World probe;
    probe.Init(1);
    CHECK(probe.Load(path));
    CHECK(probe.money == 777);
  }

  std::filesystem::remove(path);
}

void TestAtomicCraftAndCookRollbackWhenFull() {
  // Atomic TryCraftIndex rollback when inventory is completely full and ingredient slots do not free.
  {
    World w;
    w.Init(20261213);
    int n = 0;
    const CraftRecipe* rs = CraftRecipes(&n);
    CHECK(n > 0);
    int targetIdx = -1;
    for (int i = 0; i < n; ++i) {
      if (rs[i].need[0] != ItemId::None && rs[i].qty[0] > 0) {
        targetIdx = i;
        break;
      }
    }
    CHECK(targetIdx >= 0);
    if (targetIdx >= 0) {
      const CraftRecipe& r = rs[targetIdx];
      w.inv.fill(InvSlot{});
      size_t slot = 0;
      for (int i = 0; i < 3; ++i) {
        if (r.need[i] == ItemId::None || r.qty[i] <= 0) continue;
        // Put extra quantity (+5) so consuming r.qty[i] will NOT free the slot.
        w.inv[slot++] = InvSlot{r.need[i], r.qty[i] + 5, w.AbsDay(), 0};
      }
      FillRemainingWithUniqueArtifacts(w, slot);
      const auto before = w.inv;
      std::string msg;
      CHECK(!w.TryCraftIndex(targetIdx, &msg));
      CHECK(SameInv(w.inv, before));
    }
  }

  // Atomic TryCook rollback when inventory is completely full and ingredient slots do not free.
  {
    World w;
    w.Init(20261213);
    int n = 0;
    const Recipe* rs = Recipes(&n);
    CHECK(n > 0);
    int targetIdx = -1;
    for (int i = 0; i < n; ++i) {
      if (rs[i].need[0] != ItemId::None && rs[i].qty[0] > 0) {
        targetIdx = i;
        break;
      }
    }
    CHECK(targetIdx >= 0);
    if (targetIdx >= 0) {
      const Recipe& r = rs[targetIdx];
      w.inv.fill(InvSlot{});
      size_t slot = 0;
      for (int i = 0; i < 3; ++i) {
        if (r.need[i] == ItemId::None || r.qty[i] <= 0) continue;
        w.inv[slot++] = InvSlot{r.need[i], r.qty[i] + 5, w.AbsDay(), 0};
      }
      FillRemainingWithUniqueArtifacts(w, slot);
      const auto before = w.inv;
      std::string msg;
      CHECK(!w.TryCook(targetIdx, &msg));
      CHECK(SameInv(w.inv, before));
    }
  }
}

void TestRainVsGreenhouseAndShippingSafety() {
  // Outdoor rain vs greenhouse dry consistency when planting a seed.
  {
    World w;
    w.Init(20261213);
    w.forecast.weather = Weather::Rain;
    w.stamina = kStaminaMax;
    w.inv.fill(InvSlot{});
    w.inv[0] = InvSlot{ItemId::SeedGreens, 4, w.AbsDay(), 0};
    w.hotbarSel = 0;

    FarmTile* outdoor = w.FarmAt(0, false);
    FarmTile* gh = w.FarmAt(0, true);
    CHECK(outdoor != nullptr && gh != nullptr);
    if (outdoor && gh) {
      *outdoor = FarmTile{};
      outdoor->tilled = true;
      outdoor->watered = false;
      *gh = FarmTile{};
      gh->tilled = true;
      gh->watered = false;

      w.ActFarmTile(*outdoor, false);
      CHECK(outdoor->crop != CropId::None);
      CHECK(outdoor->watered);  // Outdoor rain waters newly planted tile.

      w.ActFarmTile(*gh, true);
      CHECK(gh->crop != CropId::None);
      CHECK(!gh->watered);  // Greenhouse roof blocks outdoor rain!
    }
  }

  // TryShipSelected merge & SettleBinAt invalid/zero-slot clearing.
  {
    World w;
    w.Init(20261213);
    w.bin.fill(InvSlot{});
    // Inject degenerate zero-count/invalid slots into bin.
    w.bin[0] = InvSlot{ItemId::Clam, 0, w.AbsDay(), 0};
    w.bin[1] = InvSlot{ItemId::None, 5, w.AbsDay(), 0};
    w.inv.fill(InvSlot{});
    w.inv[0] = InvSlot{ItemId::Clam, 3, w.AbsDay(), 0};
    w.hotbarSel = 0;
    std::string msg;
    CHECK(w.TryShipSelected(&msg, 2));
    CHECK(w.CountItem(ItemId::Clam) == 1);
    const int moneyBefore = w.money;
    w.SettleBinAt(w.AbsDay());
    CHECK(w.money > moneyBefore);
    for (const auto& s : w.bin) {
      CHECK(s.id == ItemId::None && s.count == 0);
    }
  }
}

}  // namespace

int main() {
  TestSaveCorruptionRejection();
  TestAtomicCraftAndCookRollbackWhenFull();
  TestRainVsGreenhouseAndShippingSafety();
  if (gFails != 0) {
    std::printf("test_round3_adversarial: %d/%d FAILED\n", gFails, gChecks);
    return 1;
  }
  std::printf("test_round3_adversarial: all %d checks passed\n", gChecks);
  return 0;
}
