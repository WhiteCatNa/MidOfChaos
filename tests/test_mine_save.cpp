// Persistence contracts for live cave encounters. Loading a malformed combat
// record must leave the entire running World untouched, not just its mine floor.
#include "Content.hpp"
#include "World.hpp"
#include "test_paths.hpp"

#include <cstdio>
#include <fstream>
#include <sstream>
#include <string>
#include <vector>

using namespace tide;

namespace {
int checks = 0;
int failures = 0;
#define CHECK(value) do { ++checks; if (!(value)) { \
  std::printf("MINE_SAVE_FAIL %s:%d %s\n", __FILE__, __LINE__, #value); \
  ++failures; } } while (false)

struct TempFile {
  std::string path = tide_test::SavePath("mine_save");
  ~TempFile() { std::remove(path.c_str()); }
};

std::string Read(const std::string& path) {
  std::ifstream input(path);
  CHECK(bool(input));
  std::ostringstream result;
  result << input.rdbuf();
  return result.str();
}

bool Write(const std::string& path, const std::string& text) {
  std::ofstream output(path);
  output << text;
  return output.good();
}

std::string Serialized(const World& w) {
  TempFile temporary;
  CHECK(w.Save(temporary.path));
  return Read(temporary.path);
}

std::string Record(const std::string& text, const std::string& prefix) {
  const size_t start = text.find("\n" + prefix);
  CHECK(start != std::string::npos);
  if (start == std::string::npos) return {};
  const size_t end = text.find('\n', start + 1);
  return text.substr(start + 1, end - start - 1);
}

std::string Replace(const std::string& text, const std::string& prefix,
                    const std::string& replacement) {
  const size_t start = text.find("\n" + prefix);
  CHECK(start != std::string::npos);
  if (start == std::string::npos) return text;
  const size_t end = text.find('\n', start + 1);
  std::string result = text;
  result.replace(start + 1, end - start, replacement.empty() ? "" : replacement + "\n");
  return result;
}

std::string Fields(std::string record, const std::vector<std::pair<int, std::string>>& edits) {
  std::istringstream input(record);
  std::vector<std::string> tokens;
  for (std::string token; input >> token;) tokens.push_back(token);
  for (const auto& change : edits) {
    CHECK(change.first >= 0 && change.first < int(tokens.size()));
    if (change.first >= 0 && change.first < int(tokens.size())) tokens[change.first] = change.second;
  }
  std::string result;
  for (const auto& token : tokens) { if (!result.empty()) result += " "; result += token; }
  return result;
}

World Fixture(LayoutId layout = kCurrentLayoutId) {
  World w;
  w.InitForLayout(15001, layout);
  w.scene = Scene::Mine;
  w.mineKind = MineKind::Town;
  w.mineFloor = 37;
  w.GenerateMineFloor();
  w.player = {80.f, 72.f};
  w.mineMobs.clear();
  for (int i = 0; i < 5; ++i) {
    MineMob m;
    m.pos = {42.f + i * 14.f, 45.f + i};
    m.home = {40.f + i * 14.f, 44.f + i};
    m.attackTarget = {80.25f, 64.5f};
    m.kind = static_cast<MobKind>(i + int(MobKind::Bat));
    m.maxHp = 100.f + float(i * 10);
    m.hp = m.maxHp - 50.f;
    m.phase = 12.345678f + i;
    m.cooldown = 0.31234567f;
    if (i == 1) m.windup = 0.425f;
    if (i == 2 || i == 3) {
      m.fleeChecked = true;
      m.fleeing = i == 2;
      m.fled = i == 3;
      m.fleeTime = i == 2 ? 1.125f : 2.5f;
    }
    if (i == 4) { m.dead = true; m.hp = -5.f; }
    w.mineMobs.push_back(m);
  }
  w.mineStorySeen = 0xA5;
  w.mineAttackCooldown = 0.31234567f;
  return w;
}

bool SameMob(const MineMob& a, const MineMob& b) {
  return a.pos.x == b.pos.x && a.pos.y == b.pos.y && a.hp == b.hp &&
      a.dead == b.dead && a.kind == b.kind && a.home.x == b.home.x && a.home.y == b.home.y &&
      a.attackTarget.x == b.attackTarget.x && a.attackTarget.y == b.attackTarget.y &&
      a.maxHp == b.maxHp && a.phase == b.phase && a.cooldown == b.cooldown &&
      a.windup == b.windup && a.fleeTime == b.fleeTime && a.fleeChecked == b.fleeChecked &&
      a.fleeing == b.fleeing && a.fled == b.fled;
}

void RoundTripAndLegacy() {
  const World source = Fixture();
  const std::string text = Serialized(source);
  CHECK(text.rfind("CHAOjian 12\nlayout_id 2\n", 0) == 0);
  TempFile save;
  CHECK(Write(save.path, text));
  World restored;
  CHECK(restored.Load(save.path));
  CHECK(restored.mineMobs.size() == source.mineMobs.size());
  if (restored.mineMobs.size() == source.mineMobs.size())
    for (size_t i = 0; i < source.mineMobs.size(); ++i) CHECK(SameMob(source.mineMobs[i], restored.mineMobs[i]));
  CHECK(restored.mineStorySeen == source.mineStorySeen);
  CHECK(restored.mineAttackCooldown == source.mineAttackCooldown);
  CHECK(Serialized(restored) == text);

  // Historical syntax must come from actual Legacy coordinates, not from a
  // Coastal save with its version changed. Only S9-supported rows survive.
  const World legacySource = Fixture(LayoutId::Legacy);
  const std::string legacyText = Serialized(legacySource);
  CHECK(legacyText.rfind("CHAOjian 12\nlayout_id 1\n", 0) == 0);
  std::istringstream lines(legacyText);
  std::string legacy;
  for (std::string line; std::getline(lines, line);) {
    if (line.rfind("layout_id ", 0) == 0) continue;
    if (line.rfind("mineai10 ", 0) == 0 || line.rfind("minestory10 ", 0) == 0) continue;
    if (line.rfind("tree_sap11 ", 0) == 0 || line.rfind("heart_content11 ", 0) == 0 || line.rfind("pending_heart11 ", 0) == 0 || line.rfind("legacy_heart_archive11 ", 0) == 0) continue;
    legacy += (line == "CHAOjian 12" ? "CHAOjian 9" : line) + "\n";
  }
  CHECK(legacy.rfind("CHAOjian 9\n", 0) == 0 && legacy.find("\nlayout_id ") == std::string::npos);
  CHECK(Write(save.path, legacy));
  World old;
  CHECK(old.Load(save.path));
  CHECK(old.mineMobs.size() == source.mineMobs.size());
  CHECK(old.mineStorySeen == 0 && old.mineAttackCooldown == 0.f);
  if (old.mineMobs.size() == source.mineMobs.size()) {
    for (size_t i = 0; i < old.mineMobs.size(); ++i) {
      const auto& m = old.mineMobs[i];
      CHECK(m.pos.x == source.mineMobs[i].pos.x && m.pos.y == source.mineMobs[i].pos.y);
      CHECK(m.hp == source.mineMobs[i].hp && m.kind == source.mineMobs[i].kind);
      CHECK(m.dead == source.mineMobs[i].dead);
      CHECK(!m.fleeChecked && !m.fleeing && !m.fled && m.maxHp == 0.f);
    }
    old.player = {20.f, 86.f};
    old.Tick(0.025f, true, 1.f);
    CHECK(old.mineMobs[0].maxHp == source.mineMobs[0].hp);
    CHECK(old.mineMobs[0].home.x == source.mineMobs[0].pos.x);
    CHECK(old.mineMobs[0].home.y == source.mineMobs[0].pos.y);
  }

  // Actual version-8 syntax predates all complete collection and combat rows.
  // This independently authored fixture is not a v10 file with a new header.
  std::ostringstream v8;
  v8 << "CHAOjian 8\nseed 15008\nyear 2 day 30 minute 600\n"
     << "money 777 eco 4 ecology 0.5 flags 0\n"
     << "scene " << int(Scene::Mine) << " 568 292 0\n"
     << "player 80 72 fatigue 0 boat 0 in 0\n"
     << "inv " << int(ItemId::CopperOre) << " 2 0 0\n";
  CHECK(Write(save.path, v8.str()));
  World oldest;
  CHECK(oldest.Load(save.path));
  CHECK(oldest.seed == 15008 && oldest.money == 777 && oldest.clock.year == 2 && oldest.clock.day == 30);
  CHECK(oldest.scene == Scene::Mine && oldest.player.x == 80.f && oldest.player.y == 72.f);
  CHECK(oldest.CountItem(ItemId::CopperOre) == 2);
  CHECK(oldest.mineStorySeen == 0 && oldest.mineAttackCooldown == 0.f);

  World empty = source;
  empty.mineMobs.clear(); empty.mineRocks.clear();
  CHECK(empty.Save(save.path) && restored.Load(save.path));
  CHECK(restored.mineMobs.empty() && restored.mineRocks.empty());
  CHECK(restored.mineStorySeen == empty.mineStorySeen);
}

void MalformedRecords() {
  const std::string original = Serialized(Fixture());
  const std::string ai = Record(original, "mineai10 0 ");
  const std::string story = Record(original, "minestory10 ");
  World guard;
  guard.Init(15999);
  guard.money = 731;
  guard.mineStorySeen = 3;
  guard.mineAttackCooldown = 0.45f;
  guard.thought = "unsaved thought sentinel";
  guard.toasts = {Toast{"unsaved toast sentinel", 1.25f}};
  const std::string before = Serialized(guard);
  TempFile temporary;
  int rejected = 0;
  auto reject = [&](const std::string& name, const std::string& text) {
    CHECK(Write(temporary.path, text));
    const bool loaded = guard.Load(temporary.path);
    if (loaded) std::printf("MINE_SAVE_ACCEPTED_INVALID %s\n", name.c_str());
    CHECK(!loaded);
    CHECK(Serialized(guard) == before); // all persisted state is transactional
    CHECK(guard.thought == "unsaved thought sentinel");
    CHECK(guard.toasts.size() == 1 && guard.toasts[0].text == "unsaved toast sentinel" &&
          guard.toasts[0].age == 1.25f);
    if (!loaded) ++rejected;
    if (loaded) {
      guard.Init(15999); guard.money = 731; guard.mineStorySeen = 3; guard.mineAttackCooldown = 0.45f;
      guard.thought = "unsaved thought sentinel";
      guard.toasts = {Toast{"unsaved toast sentinel", 1.25f}};
    }
  };
  reject("missing first AI", Replace(original, "mineai10 0 ", ""));
  reject("missing last AI", Replace(original, "mineai10 4 ", ""));
  reject("missing story", Replace(original, "minestory10 ", ""));
  reject("duplicate AI", Replace(original, "mineai10 0 ", ai + "\n" + ai));
  reject("duplicate story", Replace(original, "minestory10 ", story + "\n" + story));
  reject("truncated AI", Replace(original, "mineai10 0 ", "mineai10 0 42"));
  reject("truncated story", Replace(original, "minestory10 ", "minestory10 1"));
  reject("missing terminal", Replace(original, "end9", ""));
  reject("trailing combat record", original + ai + "\n");
  std::string future = original; future.replace(0, std::string("CHAOjian 12").size(), "CHAOjian 13");
  reject("future version", future);

  for (const auto& edit : std::vector<std::pair<int, std::string>>{
      {1,"-1"}, {1,"5"}, {1,"4096"}, {1,"2147483647"},
      {2,"nan"}, {3,"inf"}, {4,"1000000000"}, {5,"-1000000000"},
      {6,"-1"}, {6,"1000001"}, {7,"-1"}, {7,"1001"}, {8,"-0.01"}, {8,"11"},
      {9,"-0.01"}, {9,"1.1"}, {10,"-0.1"}, {10,"3.1"},
      {11,"-1"}, {11,"2"}, {12,"-1"}, {12,"2"}, {13,"-1"}, {13,"2"}})
    reject("AI field " + std::to_string(edit.first) + "=" + edit.second,
           Replace(original, "mineai10 0 ", Fields(ai, {edit})));
  for (const auto& edit : std::vector<std::pair<int, std::string>>{
      {1,"256"}, {1,"-1"}, {2,"-0.1"}, {2,"11"}, {2,"nan"}, {2,"inf"}})
    reject("story field " + std::to_string(edit.first) + "=" + edit.second,
           Replace(original, "minestory10 ", Fields(story, {edit})));

  reject("flee without decision", Replace(original,"mineai10 0 ",Fields(ai,{{12,"1"}})));
  reject("fled without decision", Replace(original,"mineai10 0 ",Fields(ai,{{13,"1"}})));
  reject("fleeing and fled", Replace(original,"mineai10 0 ",Fields(ai,{{11,"1"},{12,"1"},{13,"1"}})));
  std::string deadFlee = Replace(original,"mineai10 0 ",Fields(ai,{{11,"1"},{12,"1"}}));
  deadFlee = Replace(deadFlee,"minemob9 0 ",Fields(Record(deadFlee,"minemob9 0 "),{{5,"1"}}));
  reject("dead and fleeing", deadFlee);
  std::string deadFled = Replace(original,"mineai10 0 ",Fields(ai,{{11,"1"},{13,"1"}}));
  deadFled = Replace(deadFled,"minemob9 0 ",Fields(Record(deadFled,"minemob9 0 "),{{5,"1"}}));
  reject("dead and fled", deadFled);
  reject("fleeing and attacking", Replace(original,"mineai10 0 ",Fields(ai,{{9,"0.5"},{11,"1"},{12,"1"}})));
  reject("fled and attacking", Replace(original,"mineai10 0 ",Fields(ai,{{9,"0.5"},{11,"1"},{13,"1"}})));
  reject("invalid death boolean", Replace(original,"minemob9 0 ",Fields(Record(original,"minemob9 0 "),{{5,"2"}})));
  std::printf("MINE_SAVE_REJECTED_INVALID cases=%d\n", rejected);
}
} // namespace

int main() {
  RoundTripAndLegacy();
  MalformedRecords();
  std::printf("MINE_SAVE checks=%d failures=%d\n", checks, failures);
  return failures ? 1 : 0;
}
