// Independent livestock behavior contracts. This file intentionally stays red
// against ca6c0dc until the separately owned Core fixes are applied. Fixtures
// never touch player saves, the Godot window, or another worktree's build.
#include "Catalog.hpp"
#include "Content.hpp"
#include "World.hpp"
#include "test_paths.hpp"

#include <array>
#include <cstdio>
#include <set>
#include <string>

using namespace tide;

namespace {
int checks = 0;
int failures = 0;
std::string currentCase;
#define CHECK(value) do { ++checks; if (!(value)) { \
  std::printf("HUSBANDRY_FAIL case=%s line=%d %s\n", currentCase.c_str(), __LINE__, #value); \
  ++failures; } } while (false)

struct Species {
  AnimalKind kind;
  const char* name;
  ItemId product;
  bool barn;
};
const std::array<Species, 10> species{{
    {AnimalKind::Chicken, "白鸡", ItemId::Egg, false},
    {AnimalKind::Duck, "鸭", ItemId::DuckEgg, false},
    {AnimalKind::Cow, "牛", ItemId::Milk, true},
    {AnimalKind::Goat, "山羊", ItemId::Milk, true},
    {AnimalKind::BrownChicken, "棕鸡", ItemId::BrownEgg, false},
    {AnimalKind::VoidChicken, "虚空鸡", ItemId::VoidEgg, false},
    {AnimalKind::Rabbit, "兔", ItemId::RabbitFoot, false},
    {AnimalKind::Sheep, "绵羊", ItemId::Wool, true},
    {AnimalKind::Pig, "猪", ItemId::Truffle, true},
    {AnimalKind::Dinosaur, "恐龙", ItemId::DinoEgg, true},
}};

struct TemporarySave {
  std::string path = tide_test::SavePath("husbandry");
  ~TemporarySave() { std::remove(path.c_str()); }
};

std::vector<Animal>& Animals(World& w, bool barn) {
  return barn ? w.barnAnimals : w.coopAnimals;
}

const std::vector<Animal>& Animals(const World& w, bool barn) {
  return barn ? w.barnAnimals : w.coopAnimals;
}

World Fixture(const Species& s, bool ready = false) {
  World w;
  w.Init(17001);
  w.scene = s.barn ? Scene::Barn : Scene::Coop;
  w.inv = {};
  w.bin = {};
  w.hotbarSel = 0;
  w.coopAnimals.clear();
  w.barnAnimals.clear();
  w.autoCollect = false;
  w.flags &= ~static_cast<uint64_t>(Flag::HasAutoFeed);
  w.forecast.weather = Weather::Clear;
  Animal a;
  a.kind = s.kind;
  a.pos = {56.f, 48.f};
  a.mood = ready ? 80 : 20;
  a.produceReady = ready;
  Animals(w, s.barn).push_back(a);
  w.player = a.pos;
  return w;
}

bool SameAnimal(const Animal& a, const Animal& b) {
  return a.kind == b.kind && a.pos.x == b.pos.x && a.pos.y == b.pos.y &&
      a.fed == b.fed && a.produceReady == b.produceReady && a.mood == b.mood &&
      a.petted == b.petted && a.outside == b.outside && a.incubating == b.incubating &&
      a.incubateDays == b.incubateDays;
}

bool SameInventory(const World& a, const World& b) {
  for (size_t i = 0; i < a.inv.size(); ++i) {
    const auto& x = a.inv[i]; const auto& y = b.inv[i];
    if (x.id != y.id || x.count != y.count || x.day != y.day || x.quality != y.quality) return false;
  }
  return true;
}

bool RoundTrip(const World& source, World* loaded) {
  TemporarySave file;
  const bool saved = source.Save(file.path);
  CHECK(saved);
  if (!saved) return false;
  const bool ok = loaded->Load(file.path);
  CHECK(ok);
  return ok;
}

bool ActAnimal(World& w, bool barn, int index = 0) {
  const auto& list = Animals(w, barn);
  CHECK(index >= 0 && index < int(list.size()));
  if (index < 0 || index >= int(list.size())) return false;
  w.player = list[index].pos;
  const Interactable target = w.Query(w.player);
  CHECK(target.kind == InteractKind::Animal && target.index == index);
  if (target.kind != InteractKind::Animal || target.index != index) return false;
  CHECK(!w.Act(target, nullptr).empty());
  return true;
}

void SleepOneDay(World& w) {
  const int before = w.AbsDay();
  w.EnterScene(Scene::Home);
  w.player = InteriorBed().pos;
  const auto bed = w.Query(w.player);
  CHECK(bed.kind == InteractKind::Bed);
  CHECK(w.Act(bed, nullptr) == "sleep");
  // Native World exposes AdvanceTo; this is the same day advance used by the
  // Godot bed command. This is a Core fixture, not a claimed Godot walking test.
  w.AdvanceTo(330.f, 1);
  CHECK(w.AbsDay() == before + 1);
}

bool FillInventory(World& w) {
  w.inv = {};
  for (int i = 0; i < kInvSlots; ++i) {
    const auto id = static_cast<ItemId>(int(ItemId::ArtFirst) + i);
    if (w.AddItem(id, 1, w.AbsDay()) != 1) return false;
  }
  return true;
}

bool DinosaurSeen(const World& w) { return (w.achBits & (1ull << 34)) != 0; }

int DinosaurNotices(const World& w) {
  int count = 0;
  for (const auto& toast : w.toasts)
    if (toast.text == std::string("成就：") + AchievementName(34)) ++count;
  return count;
}

void EarnDinosaur() {
  currentCase = "incidental-checks-do-not-spoil-the-surprise";
  World life;
  life.Init(17011);
  life.CheckSeasonAchievements();
  CHECK(!DinosaurSeen(life) && DinosaurNotices(life) == 0);
  CHECK(life.TryInviteMovie(NpcId::Lin, nullptr));
  CHECK(!DinosaurSeen(life) && DinosaurNotices(life) == 0);
  CHECK(life.TryPetAnimal(1, 0, nullptr));
  life.CheckSeasonAchievements();
  CHECK(!DinosaurSeen(life));
  SleepOneDay(life);
  CHECK(!DinosaurSeen(life));

  const Species dino{AnimalKind::Dinosaur, "恐龙", ItemId::DinoEgg, true};
  for (bool ready : {false, true}) {
    currentCase = ready ? "earn-from-collect" : "earn-from-care";
    World w = Fixture(dino, ready);
    w.CheckSeasonAchievements();
    CHECK(!DinosaurSeen(w));
    if (!ActAnimal(w, true)) continue;
    CHECK(DinosaurSeen(w) && DinosaurNotices(w) == 1);
    CHECK(w.CountItem(ItemId::DinoEgg) == int(ready));
    ActAnimal(w, true);
    w.CheckSeasonAchievements();
    CHECK(DinosaurNotices(w) == 1);
    World old;
    if (RoundTrip(w, &old)) {
      SleepOneDay(old);
      CHECK(DinosaurSeen(old) && DinosaurNotices(old) == 0);
    }
  }
  currentCase = "pet-before-sleep";
  World pet = Fixture(dino);
  CHECK(!pet.TryPetAnimal(1, 9, nullptr) && !DinosaurSeen(pet));
  CHECK(pet.TryPetAnimal(1, 0, nullptr) && DinosaurSeen(pet));
  CHECK(!pet.TryPetAnimal(1, 0, nullptr) && DinosaurNotices(pet) == 1);

  currentCase = "failed-collection-no-achievement";
  World full = Fixture(dino, true);
  CHECK(FillInventory(full));
  ActAnimal(full, true);
  full.CheckSeasonAchievements();
  CHECK(!DinosaurSeen(full) && full.barnAnimals.front().produceReady);

  currentCase = "egg-in-hand-and-in-incubator";
  World egg;
  egg.Init(17012);
  egg.inv = {};
  egg.hotbarSel = 0;
  CHECK(egg.AddItem(ItemId::DinoEgg, 1, egg.AbsDay()) == 1);
  World kept = egg;
  kept.CheckSeasonAchievements();
  CHECK(DinosaurSeen(kept));
  CHECK(egg.TryIncubate(nullptr) && egg.CountItem(ItemId::DinoEgg) == 0);
  CHECK(DinosaurSeen(egg) && DinosaurNotices(egg) == 1);
}

void SpeciesAndProducts() {
  World initial;
  initial.Init(17002);
  std::array<int, 10> counts{};
  for (const auto* herd : {&initial.coopAnimals, &initial.barnAnimals})
    for (const auto& a : *herd) if (int(a.kind) < int(counts.size())) ++counts[int(a.kind)];
  for (const auto& s : species) {
    currentCase = std::string("species:") + s.name;
    CHECK(counts[int(s.kind)] == 1);
    World w = Fixture(s, true);
    CHECK(w.AnimalProduct(s.kind) == s.product);
    CHECK(AnimalProductOf(s.kind, 80) == s.product);
    const auto target = w.Query(w.player);
    CHECK(target.kind == InteractKind::Animal && target.index == 0);
    CHECK(std::string(target.title) == s.name);
    const int xp = w.skillXp[int(SkillId::Farming)];
    if (!ActAnimal(w, s.barn)) continue;
    CHECK(w.CountItem(s.product) == 1);
    CHECK(!Animals(w, s.barn)[0].produceReady);
    CHECK(w.skillXp[int(SkillId::Farming)] == xp + 6);
    bool metadata = false;
    for (const auto& slot : w.inv)
      if (slot.id == s.product && slot.count == 1 && slot.quality == 2 && slot.day == w.AbsDay())
        metadata = true;
    CHECK(metadata);
    const World paid = w;
    ActAnimal(w, s.barn);
    CHECK(SameInventory(w, paid));
    CHECK(w.skillXp == paid.skillXp);
    CHECK(SameAnimal(Animals(w, s.barn)[0], Animals(paid, s.barn)[0]));
  }
}

// Reactions use the disposition before the touch. Each row of this table
// exercises one period (cautious / at ease / close / after lights out).
void SmallGreetings() {
  std::set<std::string> voices;
  const int mood[]{49, 50, 80, 50};
  const int period[]{2, 3, 3, 2};
  for (const auto& s : species) {
    currentCase = std::string("greeting:") + s.name;
    for (int type = 0; type < 4; ++type) {
      std::string first;
      for (int n = 0; n <= period[type]; ++n) {
        World w = Fixture(s);
        Animal& a = Animals(w, s.barn).front();
        a.mood = mood[type];
        w.clock.day += n;
        w.clock.minute = type == 3 ? 1260.f : 1259.f;
        World copy = w;
        const int newMood = a.MoodAfterPet();
        std::string text, repeated;
        CHECK(w.TryPetAnimal(s.barn, 0, &text));
        CHECK(!text.empty() && text.size() <= 3 * 32);
        CHECK(a.mood == newMood && a.petted);
        CHECK(copy.TryPetAnimal(s.barn, 0, &repeated) && text == repeated);
        CHECK(!w.TryPetAnimal(s.barn, 0, &repeated) && text != repeated);
        if (n == 0) first = text;
        if (n < period[type]) CHECK(voices.insert(text).second);
        else CHECK(text == first);
      }
    }
  }
  CHECK(voices.size() == 100);
}

void CareIdempotency() {
  for (const auto& s : species) {
    currentCase = std::string("repeat-pet:") + s.name;
    World pet = Fixture(s);
    std::string message;
    CHECK(pet.TryPetAnimal(s.barn ? 1 : 0, 0, &message));
    CHECK(Animals(pet, s.barn)[0].petted && Animals(pet, s.barn)[0].mood > 20);
    const Animal once = Animals(pet, s.barn)[0];
    const auto xp = pet.skillXp;
    pet.TryPetAnimal(s.barn ? 1 : 0, 0, &message);
    CHECK(SameAnimal(Animals(pet, s.barn)[0], once));
    CHECK(pet.skillXp == xp);

    currentCase = std::string("repeat-feed:") + s.name;
    World feed = Fixture(s);
    if (!ActAnimal(feed, s.barn)) continue;
    CHECK(Animals(feed, s.barn)[0].fed && Animals(feed, s.barn)[0].petted);
    const Animal fed = Animals(feed, s.barn)[0];
    ActAnimal(feed, s.barn);
    CHECK(SameAnimal(Animals(feed, s.barn)[0], fed));

    currentCase = std::string("pet-feed-pet:") + s.name;
    World mixed = Fixture(s);
    CHECK(mixed.TryPetAnimal(s.barn ? 1 : 0, 0, &message));
    const int petMood = Animals(mixed, s.barn)[0].mood;
    ActAnimal(mixed, s.barn);
    CHECK(Animals(mixed, s.barn)[0].fed);
    CHECK(Animals(mixed, s.barn)[0].mood == petMood);
    mixed.TryPetAnimal(s.barn ? 1 : 0, 0, &message);
    CHECK(Animals(mixed, s.barn)[0].mood == petMood);

    currentCase = std::string("feed-pet-feed:") + s.name;
    mixed = Fixture(s);
    ActAnimal(mixed, s.barn);
    const int feedMood = Animals(mixed, s.barn)[0].mood;
    mixed.TryPetAnimal(s.barn ? 1 : 0, 0, &message);
    CHECK(Animals(mixed, s.barn)[0].mood == feedMood);
    ActAnimal(mixed, s.barn);
    CHECK(Animals(mixed, s.barn)[0].mood == feedMood);

    currentCase = std::string("pet-harvest-pet:") + s.name;
    mixed = Fixture(s, true);
    Animals(mixed, s.barn)[0].mood = 20;
    CHECK(mixed.TryPetAnimal(s.barn ? 1 : 0, 0, &message));
    const int beforeHarvest = Animals(mixed, s.barn)[0].mood;
    ActAnimal(mixed, s.barn);
    CHECK(mixed.CountItem(s.product) == 1);
    CHECK(Animals(mixed, s.barn)[0].mood == beforeHarvest);
    mixed.TryPetAnimal(s.barn ? 1 : 0, 0, &message);
    CHECK(Animals(mixed, s.barn)[0].mood == beforeHarvest);

    currentCase = std::string("invalid-pet-index:") + s.name;
    const World invalidBefore = mixed;
    CHECK(!mixed.TryPetAnimal(s.barn ? 1 : 0, -1, &message));
    CHECK(!mixed.TryPetAnimal(s.barn ? 1 : 0, 1000000, &message));
    CHECK(SameAnimal(Animals(mixed, s.barn)[0], Animals(invalidBefore, s.barn)[0]));
    CHECK(SameInventory(mixed, invalidBefore));
  }
}

void FullBackpack() {
  for (const auto& s : species) {
    currentCase = std::string("full-backpack:") + s.name;
    World w = Fixture(s, true);
    CHECK(FillInventory(w));
    const World before = w;
    ActAnimal(w, s.barn);
    CHECK(SameAnimal(Animals(w, s.barn)[0], Animals(before, s.barn)[0]));
    CHECK(SameInventory(w, before) && w.skillXp == before.skillXp);
    CHECK(w.stamina == before.stamina && w.money == before.money);
    // Free one actual slot and collect the preserved product exactly once.
    w.inv[0] = {};
    ActAnimal(w, s.barn);
    CHECK(w.CountItem(s.product) == 1 && !Animals(w, s.barn)[0].produceReady);
    const World collected = w;
    ActAnimal(w, s.barn);
    CHECK(SameInventory(w, collected) && w.skillXp == collected.skillXp);
    CHECK(SameAnimal(Animals(w, s.barn)[0], Animals(collected, s.barn)[0]));
  }
}

void DailyAndSavedCare() {
  for (const auto& s : species) {
    currentCase = std::string("saved-care-and-next-day:") + s.name;
    World w = Fixture(s);
    ActAnimal(w, s.barn);
    World loaded;
    if (!RoundTrip(w, &loaded)) continue;
    CHECK(Animals(loaded, s.barn).size() == 1);
    if (Animals(loaded, s.barn).size() != 1) continue;
    CHECK(SameAnimal(Animals(w, s.barn)[0], Animals(loaded, s.barn)[0]));
    CHECK(SameInventory(w, loaded));
    const Animal saved = Animals(loaded, s.barn)[0];
    std::string message;
    loaded.TryPetAnimal(s.barn ? 1 : 0, 0, &message);
    ActAnimal(loaded, s.barn);
    CHECK(SameAnimal(Animals(loaded, s.barn)[0], saved));

    // Continue from the saved state, not from a fixture with manually cleared
    // daily flags. Sleeping must reset care and enable the next day's produce.
    World nextDay;
    if (!RoundTrip(w, &nextDay)) continue;
    SleepOneDay(nextDay);
    CHECK(Animals(nextDay, s.barn)[0].produceReady);
    CHECK(!Animals(nextDay, s.barn)[0].petted && !Animals(nextDay, s.barn)[0].fed);
    nextDay.EnterScene(s.barn ? Scene::Barn : Scene::Coop);
    const int beforePet = Animals(nextDay, s.barn)[0].mood;
    CHECK(nextDay.TryPetAnimal(s.barn ? 1 : 0, 0, &message));
    CHECK(Animals(nextDay, s.barn)[0].mood > beforePet);
    const int once = Animals(nextDay, s.barn)[0].mood;
    nextDay.TryPetAnimal(s.barn ? 1 : 0, 0, &message);
    CHECK(Animals(nextDay, s.barn)[0].mood == once);
    ActAnimal(nextDay, s.barn);
    CHECK(nextDay.CountItem(s.product) == 1);
    World harvested;
    if (!RoundTrip(nextDay, &harvested)) continue;
    const World earned = harvested;
    ActAnimal(harvested, s.barn);
    CHECK(SameInventory(harvested, earned) && harvested.skillXp == earned.skillXp);
    CHECK(SameAnimal(Animals(harvested, s.barn)[0], Animals(earned, s.barn)[0]));
  }
}

void SheltersAndMachines() {
  currentCase = "real-shelter-entrances";
  World w;
  w.Init(17003);
  for (Scene scene : {Scene::Coop, Scene::Barn}) {
    w.scene = Scene::Overworld;
    const Place entrance = scene == Scene::Coop ? CoopRect() : BarnRect();
    w.player = entrance.pos;
    CHECK(w.CanWalk(w.player));
    const auto door = w.Query(w.player);
    CHECK(door.kind == (scene == Scene::Coop ? InteractKind::DoorCoop : InteractKind::DoorBarn));
    w.Act(door, nullptr);
    CHECK(w.scene == scene && w.CanWalk(w.player));
    for (size_t i = 0; i < Animals(w, scene == Scene::Barn).size(); ++i) ActAnimal(w, scene == Scene::Barn, int(i));
    w.player = InteriorDoor().pos;
    const auto exit = w.Query(w.player);
    CHECK(exit.kind == InteractKind::DoorOut);
    w.Act(exit, nullptr);
    CHECK(w.scene == Scene::Overworld && w.CanWalk(w.player));
  }

  currentCase = "coop-machines-normal-initial-animals";
  w.Init(17004);
  w.EnterScene(Scene::Coop);
  for (InteractKind kind : {InteractKind::Incubator, InteractKind::AutoFeeder}) {
    const Place p = w.PlayPlace(kind);
    CHECK(p.radius > 0.f && w.CanWalk(p.pos));
    w.player = p.pos;
    const auto target = w.Query(w.player);
    CHECK(target.kind == kind);
  }
  currentCase = "coop-machines-empty-shelter";
  w.coopAnimals.clear();
  for (InteractKind kind : {InteractKind::Incubator, InteractKind::AutoFeeder}) {
    w.player = w.PlayPlace(kind).pos;
    CHECK(w.Query(w.player).kind == kind);
  }
}

void Incubation() {
  const std::array<std::pair<ItemId, AnimalKind>, 5> eggs{{
      {ItemId::Egg, AnimalKind::Chicken}, {ItemId::BrownEgg, AnimalKind::BrownChicken},
      {ItemId::VoidEgg, AnimalKind::VoidChicken}, {ItemId::DuckEgg, AnimalKind::Duck},
      {ItemId::DinoEgg, AnimalKind::Dinosaur}}};
  for (const auto& egg : eggs) {
    currentCase = std::string("incubation:") + ItemName(egg.first);
    World w;
    w.Init(17005);
    w.EnterScene(Scene::Coop);
    w.inv = {};
    w.inv[0] = {egg.first, 2, w.AbsDay(), 0};
    w.hotbarSel = 0;
    const bool barn = egg.first == ItemId::DinoEgg;
    const size_t before = Animals(w, barn).size();
    std::string message;
    CHECK(w.TryIncubate(&message));
    CHECK(w.CountItem(egg.first) == 1 && Animals(w, barn).size() == before + 1);
    if (Animals(w, barn).size() != before + 1) continue;
    const Animal newborn = Animals(w, barn).back();
    CHECK(newborn.kind == egg.second && newborn.incubating && newborn.incubateDays == 2);
    CHECK(!newborn.produceReady && w.CanWalk(newborn.pos));
    SetFlag(w.flags, Flag::HasAutoFeed);
    SleepOneDay(w);
    CHECK(Animals(w, barn).back().incubating && Animals(w, barn).back().incubateDays == 1);
    CHECK(!Animals(w, barn).back().produceReady);
    World reloaded;
    if (!RoundTrip(w, &reloaded)) continue;
    CHECK(Animals(reloaded, barn).size() == before + 1);
    if (Animals(reloaded, barn).size() != before + 1) continue;
    CHECK(SameAnimal(Animals(w, barn).back(), Animals(reloaded, barn).back()));
    SleepOneDay(reloaded);
    CHECK(!Animals(reloaded, barn).back().incubating && Animals(reloaded, barn).back().incubateDays == 0);
    CHECK(!Animals(reloaded, barn).back().produceReady);
    SleepOneDay(reloaded);
    CHECK(Animals(reloaded, barn).back().produceReady);

    currentCase = std::string("incubator-capacity:") + ItemName(egg.first);
    World full;
    full.Init(17006);
    full.EnterScene(Scene::Coop);
    full.inv = {};
    full.inv[0] = {egg.first, 2, full.AbsDay(), 0};
    full.hotbarSel = 0;
    Animals(full, barn).resize(8);
    const World unchanged = full;
    CHECK(!full.TryIncubate(&message));
    CHECK(SameInventory(full, unchanged) && Animals(full, barn).size() == 8);
    CHECK(full.money == unchanged.money && full.skillXp == unchanged.skillXp);
  }
  currentCase = "incubator-invalid-input";
  for (ItemId item : {ItemId::None, ItemId::Milk, ItemId::Stone, ItemId::SlimeEgg}) {
    World w;
    w.Init(17007);
    w.EnterScene(Scene::Coop);
    w.inv = {};
    if (item != ItemId::None) w.inv[0] = {item, 1, w.AbsDay(), 0};
    w.hotbarSel = 0;
    const World before = w;
    std::string message;
    CHECK(!w.TryIncubate(&message));
    CHECK(SameInventory(w, before));
    CHECK(w.coopAnimals.size() == before.coopAnimals.size() && w.barnAnimals.size() == before.barnAnimals.size());
  }
}

void WeatherAndAutomaticCare() {
  currentCase = "pasture-weather-and-season";
  World w;
  w.Init(17008);
  std::string message;
  for (int day : {1, 29, 57, 85}) {
    w.clock.day = day;
    for (Weather weather : {Weather::Clear, Weather::Rain, Weather::Storm, Weather::Typhoon}) {
      w.forecast.weather = weather;
      w.TryLetOutAnimals(&message);
      const bool outside = day != 85 && weather == Weather::Clear;
      for (const auto* herd : {&w.coopAnimals, &w.barnAnimals})
        for (const auto& a : *herd) CHECK(a.outside == outside);
    }
  }
  for (bool automaticCollection : {false, true}) {
    currentCase = automaticCollection ? "automatic-collect" : "automatic-feed";
    World care = Fixture(species[0]);
    if (automaticCollection) care.autoCollect = true;
    else SetFlag(care.flags, Flag::HasAutoFeed);
    SleepOneDay(care);
    if (automaticCollection) {
      CHECK(care.CountItem(ItemId::Egg) == 1 && !care.coopAnimals[0].produceReady);
      CHECK(FillInventory(care));
      SleepOneDay(care);
      CHECK(care.coopAnimals[0].produceReady);
    } else CHECK(care.coopAnimals[0].produceReady);
  }
}

void ProduceShippingDay() {
  for (const auto& s : species) {
    currentCase = std::string("shipping-next-day:") + s.name;
    World w = Fixture(s, true);
    if (!ActAnimal(w, s.barn)) continue;
    CHECK(w.inv[0].id == s.product && w.inv[0].count == 1);
    const InvSlot harvest = w.inv[0];
    const int value = w.ValueOf(harvest.id, ItemFreshnessDays(harvest.id, harvest.day, w.AbsDay() + 1), harvest.quality);
    w.ExitInterior();
    w.player = ShippingBinPlace().pos;
    const auto box = w.Query(w.player);
    CHECK(box.kind == InteractKind::ShippingBin);
    CHECK(!w.Act(box, nullptr).empty());
    CHECK(w.CountItem(s.product) == 0 && w.bin[0].id == s.product && w.bin[0].count == 1);
    const int money = w.money;
    SleepOneDay(w);
    CHECK(w.money == money + value);
    CHECK(w.bin[0].count == 0 && Animals(w, s.barn)[0].produceReady);
    const int settled = w.money;
    w.SettleBin();
    CHECK(w.money == settled);
  }
}
} // namespace

int main() {
  EarnDinosaur();
  SpeciesAndProducts();
  SmallGreetings();
  CareIdempotency();
  FullBackpack();
  DailyAndSavedCare();
  SheltersAndMachines();
  Incubation();
  WeatherAndAutomaticCare();
  ProduceShippingDay();
  std::printf("HUSBANDRY_RESULT checks=%d failures=%d\n", checks, failures);
  return failures ? 1 : 0;
}
