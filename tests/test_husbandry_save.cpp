// Strict animal9 boolean parsing without reinterpreting legacy animal state.
// This is separate from the frozen 1536-check husbandry behavior candidate.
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
std::string currentCase;
#define CHECK(value) do { ++checks; if (!(value)) { \
  std::printf("HUSBANDRY_SAVE_FAIL case=%s line=%d %s\n", currentCase.c_str(), __LINE__, #value); \
  ++failures; } } while (false)

struct TemporarySave {
  std::string path = tide_test::SavePath("husbandry_save");
  ~TemporarySave() { std::remove(path.c_str()); }
};

std::string Read(const std::string& path) {
  std::ifstream input(path);
  CHECK(bool(input));
  std::ostringstream text;
  text << input.rdbuf();
  return text.str();
}

bool Write(const std::string& path, const std::string& text) {
  std::ofstream output(path);
  output << text;
  return output.good();
}

std::string Serialized(const World& w) {
  TemporarySave file;
  CHECK(w.Save(file.path));
  return Read(file.path);
}

// Only complete Legacy S12 or already converted S10 input is accepted here.
// S9 lacks combat rows; both S9/S10 lack layout and S11 content metadata.
std::string LegacyVersion(const std::string& text, int version) {
  CHECK(version == 9 || version == 10);
  CHECK(text.rfind("CHAOjian 12\nlayout_id 1\n", 0) == 0 || text.rfind("CHAOjian 10\n", 0) == 0);
  std::istringstream input(text);
  std::string legacy;
  for (std::string line; std::getline(input, line);) {
    if (line.rfind("layout_id ", 0) == 0) continue;
    if (version == 9 && (line.rfind("mineai10 ", 0) == 0 || line.rfind("minestory10 ", 0) == 0)) continue;
    if (line.rfind("tree_sap11 ", 0) == 0 || line.rfind("heart_content11 ", 0) == 0 || line.rfind("pending_heart11 ", 0) == 0 || line.rfind("legacy_heart_archive11 ", 0) == 0) continue;
    legacy += (line.rfind("CHAOjian ", 0) == 0 ? "CHAOjian " + std::to_string(version) : line) + "\n";
  }
  CHECK(legacy.rfind("CHAOjian " + std::to_string(version) + "\n", 0) == 0 && legacy.find("\nlayout_id ") == std::string::npos);
  return legacy;
}

std::string EditRecord(const std::string& text, const std::string& prefix,
                       const std::vector<std::pair<int, std::string>>& edits) {
  const size_t start = text.find("\n" + prefix);
  CHECK(start != std::string::npos);
  if (start == std::string::npos) return {};
  const size_t end = text.find('\n', start + 1);
  CHECK(end != std::string::npos);
  if (end == std::string::npos) return {};
  std::istringstream record(text.substr(start + 1, end - start - 1));
  std::vector<std::string> values;
  for (std::string value; record >> value;) values.push_back(value);
  for (const auto& edit : edits) {
    CHECK(edit.first >= 0 && edit.first < int(values.size()));
    if (edit.first < 0 || edit.first >= int(values.size())) return {};
    values[edit.first] = edit.second;
  }
  std::string replacement;
  for (const auto& value : values) { if (!replacement.empty()) replacement += ' '; replacement += value; }
  std::string result = text;
  result.replace(start + 1, end - start - 1, replacement);
  return result;
}

const int fields[] = {6, 7, 9, 10, 11};
const char* fieldNames[] = {"fed", "prod", "petted", "outside", "incubating"};

bool FieldValue(const Animal& a, int index) {
  switch (index) {
    case 6: return a.fed;
    case 7: return a.produceReady;
    case 9: return a.petted;
    case 10: return a.outside;
    default: return a.incubating;
  }
}

void LegalStates(const std::string& valid10) {
  TemporarySave file;
  for (int version : {9, 10}) {
    const std::string valid = version == 9 ? LegacyVersion(valid10, 9) : valid10;
    for (int field : fields) for (int value : {0, 1}) {
      currentCase = "legal-v" + std::to_string(version) + "-field-" + std::to_string(field) + "=" + std::to_string(value);
      const std::string edited = EditRecord(valid, "animal9 0 0 ", {{field, std::to_string(value)}});
      CHECK(!edited.empty() && Write(file.path, edited));
      World loaded;
      const bool ok = loaded.Load(file.path);
      CHECK(ok);
      if (!ok) continue;
      CHECK(loaded.coopAnimals.size() == 5 && loaded.barnAnimals.size() == 5);
      if (loaded.coopAnimals.empty()) continue;
      CHECK(FieldValue(loaded.coopAnimals[0], field) == (value != 0));
    }

    // Preserve the existing regressions fixture: the Pig record deliberately
    // has both produceReady and incubating. This patch is about syntax only.
    currentCase = "legacy-pig-produce-and-incubate-v" + std::to_string(version);
    const std::string pig = EditRecord(valid, "animal9 1 3 ", {{7, "1"}, {11, "1"}, {12, "1"}});
    CHECK(Write(file.path, pig));
    World loaded;
    const bool ok = loaded.Load(file.path);
    CHECK(ok);
    if (ok && loaded.barnAnimals.size() > 3) {
      const auto& a = loaded.barnAnimals[3];
      CHECK(a.kind == AnimalKind::Pig && a.produceReady && a.incubating && a.incubateDays == 1);
    } else CHECK(false);

    // Keep the two other semantic combinations accepted pending a separate
    // gameplay/compatibility decision; no new rejection policy is invented.
    for (bool incubating : {false, true}) {
      currentCase = "legacy-timer-combination-v" + std::to_string(version) + (incubating ? "-zero" : "-positive");
      const std::string timer = EditRecord(valid, "animal9 0 0 ",
          {{7, "0"}, {11, incubating ? "1" : "0"}, {12, incubating ? "0" : "1"}});
      CHECK(Write(file.path, timer));
      World restored;
      const bool accepted = restored.Load(file.path);
      CHECK(accepted);
      if (accepted && !restored.coopAnimals.empty()) {
        CHECK(restored.coopAnimals[0].incubating == incubating);
        CHECK(restored.coopAnimals[0].incubateDays == (incubating ? 0 : 1));
      } else CHECK(false);
    }
  }

  currentCase = "old-v8-without-animal9";
  const std::string old = "CHAOjian 8\nseed 18008\nyear 2 day 30 minute 600\n"
                          "money 777 eco 4 ecology 0.5 flags 0\n";
  CHECK(Write(file.path, old));
  World legacy;
  CHECK(legacy.Load(file.path));
  CHECK(legacy.seed == 18008 && legacy.money == 777 && legacy.clock.year == 2 && legacy.clock.day == 30);
  CHECK(legacy.coopAnimals.size() == 5 && legacy.barnAnimals.size() == 5);
}

void RejectMalformedBooleans(const std::string& valid10) {
  TemporarySave file;
  int cases = 0;
  int rejected = 0;
  for (size_t i = 0; i < 5; ++i) for (const std::string value : {"-1", "2"}) {
    currentCase = std::string("reject-") + fieldNames[i] + "=" + value;
    const std::string malformed = EditRecord(valid10, "animal9 0 0 ", {{fields[i], value}});
    CHECK(!malformed.empty() && Write(file.path, malformed));
    World guard;
    guard.Init(18002);
    guard.money = 731;
    guard.scene = Scene::Home;
    guard.player = InteriorSpawn(Scene::Home);
    guard.thought = "unsaved animal thought";
    guard.toasts = {Toast{"unsaved first toast", 1.25f}, Toast{"unsaved second toast", 2.5f}};
    const std::string before = Serialized(guard);
    const bool loaded = guard.Load(file.path);
    ++cases;
    if (!loaded) ++rejected;
    if (loaded) std::printf("HUSBANDRY_SAVE_ACCEPTED_INVALID %s\n", currentCase.c_str());
    CHECK(!loaded);
    CHECK(Serialized(guard) == before); // every field emitted by World::Save
    CHECK(guard.thought == "unsaved animal thought");
    CHECK(guard.toasts.size() == 2);
    if (guard.toasts.size() == 2) {
      CHECK(guard.toasts[0].text == "unsaved first toast" && guard.toasts[0].age == 1.25f);
      CHECK(guard.toasts[1].text == "unsaved second toast" && guard.toasts[1].age == 2.5f);
    }
  }
  CHECK(cases == 10 && rejected == 10);
  std::printf("HUSBANDRY_SAVE_REJECTION cases=%d rejected=%d\n", cases, rejected);
}
} // namespace

int main() {
  currentCase = "canonical-s12-roundtrip";
  World modern;modern.Init(18001);const std::string modernText = Serialized(modern);
  CHECK(modernText.rfind("CHAOjian 12\nlayout_id 2\n", 0) == 0);
  TemporarySave modernFile;CHECK(Write(modernFile.path, modernText));
  World modernRestored;CHECK(modernRestored.Load(modernFile.path));
  CHECK(Serialized(modernRestored) == modernText);
  currentCase = "canonical-v10-source";
  World source;
  source.InitForLayout(18001, LayoutId::Legacy);
  const std::string valid10 = LegacyVersion(Serialized(source), 10);
  CHECK(valid10.rfind("CHAOjian 10\n", 0) == 0);
  LegalStates(valid10);
  RejectMalformedBooleans(valid10);
  std::printf("HUSBANDRY_SAVE_RESULT checks=%d failures=%d\n", checks, failures);
  return failures ? 1 : 0;
}
