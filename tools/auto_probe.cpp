// Full-auto completion probe: run a fresh save on AutoRun for N years and
// print every Perfection component per season.  See docs/GAMEPLAY_REVIEW.md.
//   clang++ -std=c++17 -O2 -Isrc tools/auto_probe.cpp src/{Sim,Content,World,WorldPlay,Catalog,Play,Path,Auto}.cpp -o /tmp/auto_probe && /tmp/auto_probe 5
#include "World.hpp"
#include "Auto.hpp"
#include "Catalog.hpp"
#include <chrono>
#include <cstdio>
using namespace tide;
static void report(const World& w, int day, const AutoRunStats& st) {
  int skills = 0;
  for (int i = 0; i < (int)SkillId::COUNT; ++i) skills += w.SkillLevel(static_cast<SkillId>(i));
  int hearts = 0;
  for (const auto& n : w.npcs) hearts += std::min(kFriendHeartMax, HeartsOf(n.relation));
  int books = 0, notes = 0;
  for (auto b : w.lostBooks) books += b ? 1 : 0;
  for (auto n : w.secretNotes) notes += n ? 1 : 0;
  int bundles = 0;
  for (int i = 0; i < kBundleCount; ++i) bundles += w.bundles[i].done ? 1 : 0;
  std::printf("day %4d perf %5.1f | ach %d/%d skills %d/50 hearts %d/%d museum %d/%d walnuts %d/%d "
              "clock %d books %d/%d notes %d/%d bundles %d/%d money %d married %d | acts %d why=%s\n",
              day, w.Perfection(), w.AchievementCount(), kAchievementN - 1, skills, hearts,
              (int)NpcId::COUNT * kFriendHeartMax, w.museumN, kArtifactN + kMineralN, w.walnuts,
              kWalnutGoal, HasFlag(w.flags, Flag::GoldenClock) ? 1 : 0, books, kLostBookN, notes,
              kSecretNoteN, bundles, kBundleCount, w.money, HasFlag(w.flags, Flag::Married) ? 1 : 0,
              st.acts, st.lastWhy ? st.lastWhy : "");
  std::fflush(stdout);
}
int main(int argc, char** argv) {
  const int years = argc > 1 ? std::atoi(argv[1]) : 5;
  World w;
  w.Init(argc > 2 ? std::strtoull(argv[2], nullptr, 10) : 20261027);
  AutoMem mem;
  AutoRunStats st;
  std::string log;
  const auto t0 = std::chrono::steady_clock::now();
  for (int q = 1; q <= years * 4; ++q) {
    AutoRun(w, mem, 400 * 28, 28, &st, nullptr);
    report(w, w.AbsDay(), st);
  }
  for (int id = 0; id < kAchievementN; ++id)
    if (!(w.achBits & (1ull << id)))
      std::printf("missing %d %s%s\n", id, AchievementName(id),
                  id == 37 && !HasFlag(w.flags, Flag::JojaMember) ? " (alternate route)" : "");
  std::printf("secs %.1f\n", std::chrono::duration<double>(std::chrono::steady_clock::now() - t0).count());
}
