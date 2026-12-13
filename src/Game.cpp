#include "Game.hpp"
#include "Auto.hpp"
#include "Catalog.hpp"
#include "Path.hpp"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <ctime>
#include <filesystem>
#include <string>

namespace tide {
namespace {

bool KeyHit(int k) { return IsKeyPressed(k); }
Vector2 OverlayMouse() {
  const float sw = float(std::max(1, GetScreenWidth()));
  const float sh = float(std::max(1, GetScreenHeight()));
  return {GetMouseX() * float(kPixelW) / sw, GetMouseY() * float(kPixelH) / sh};
}
bool Clicked(Rectangle r) {
  return IsMouseButtonPressed(MOUSE_BUTTON_LEFT) && CheckCollisionPointRec(OverlayMouse(), r);
}
bool InteractPressed() {
  return KeyHit(KEY_E) || KeyHit(KEY_SPACE) || KeyHit(KEY_F) || KeyHit(KEY_KP_ENTER);
}

Color Ink(int a = 230) { return Color{52, 44, 36, (unsigned char)a}; }
Color Mute() { return Color{110, 96, 80, 220}; }

const char* BuffName(BuffId id) {
  switch (id) {
    case BuffId::Attack: return "强攻";
    case BuffId::Defense: return "护身";
    case BuffId::Speed: return "轻步";
    case BuffId::Fishing: return "稳竿";
    case BuffId::Mining: return "多矿";
    case BuffId::Luck: return "好运";
    default: return "";
  }
}

bool MachineForKit(ItemId id, MachineKind* kind) {
  if (!kind) return false;
  switch (id) {
    case ItemId::KegKit: *kind = MachineKind::Keg; return true;
    case ItemId::JarKit: *kind = MachineKind::Jar; return true;
    case ItemId::HiveKit: *kind = MachineKind::Hive; return true;
    case ItemId::TapperKit: *kind = MachineKind::Tapper; return true;
    case ItemId::MushroomBoxKit: *kind = MachineKind::MushroomBox; return true;
    case ItemId::RecycleKit: *kind = MachineKind::Recycle; return true;
    default: return false;
  }
}

bool MoveWithSlide(const World& w, Vec2& pos, Vec2 dir, float dt, bool allowBoatAndFatigue) {
  const bool inBoat = allowBoatAndFatigue && w.inBoat;
  float speed = inBoat ? 62.f : 48.f;
  if (allowBoatAndFatigue && w.fatigue > 78.f) speed *= 0.7f;
  if (HasFlag(w.flags, Flag::HasHorse) && w.scene == Scene::Overworld && !inBoat)
    speed *= 1.35f;
  speed *= w.MoveSpeedMultiplier();
  const Vec2 np = pos + dir * speed * dt;
  if (w.CanTraverse(pos, np)) {
    pos = np;
    return true;
  }
  bool moved = false;
  if (w.CanTraverse(pos, {np.x, pos.y})) {
    pos.x = np.x;
    moved = true;
  }
  if (w.CanTraverse(pos, {pos.x, np.y})) {
    pos.y = np.y;
    moved = true;
  }
  return moved;
}

bool IsDoorInteract(InteractKind kind) {
  switch (kind) {
    case InteractKind::DoorHome:
    case InteractKind::DoorShop:
    case InteractKind::DoorOut:
    case InteractKind::DoorMine:
    case InteractKind::DoorCoop:
    case InteractKind::DoorBarn:
    case InteractKind::DoorSmith:
    case InteractKind::DoorCarpenter:
    case InteractKind::DoorSaloon:
    case InteractKind::DoorHall:
    case InteractKind::DoorMuseum:
    case InteractKind::DoorGreenhouse:
    case InteractKind::DoorHutch:
    case InteractKind::DoorCellar:
    case InteractKind::WizardDoor:
    case InteractKind::MovieDoor:
    case InteractKind::JojaDoor:
    case InteractKind::SkullDoor:
    case InteractKind::VolcanoDoor:
    case InteractKind::IslandWarp:
    case InteractKind::SewerStatue:
      return true;
    default:
      return false;
  }
}

Camera2D PlayCam(const World& w) {
  Camera2D cam{};
  cam.zoom = 2.f;
  cam.offset = {float(kPixelW) * 0.5f, float(kPixelH) * 0.5f};
  if (w.scene != Scene::Overworld) {
    cam.target.x = std::floor(kRoomW * 0.5f);
    cam.target.y = std::floor(kRoomH * 0.45f);
  } else {
    // Same half-unit snap as Render::DrawWorld so clicks match what is drawn.
    auto snap = [](float v) { return std::floor(v * kRenderScale) / kRenderScale; };
    cam.target.x = snap(w.player.x);
    cam.target.y = snap(w.player.y - 8.f);
    cam.target.x = snap(std::clamp(cam.target.x, float(kViewW) * 0.5f, kWorldW - kViewW * 0.5f));
    cam.target.y = snap(std::clamp(cam.target.y, float(kViewH) * 0.5f, kWorldH - kViewH * 0.5f));
  }
  return cam;
}

Rectangle BagCell(int i) { return {36.f + (i % 6) * 58.f, 92.f + (i / 6) * 49.f, 54, 45}; }
const char* BagCategory(ItemId id) {
  if (IsSeafood(id) || IsFishItem(id)) return "赶海与渔获";
  if (CropFromSeed(id) != CropId::None) return "田间种子";
  if (IsCropHarvest(id) || IsAnimalProduct(id)) return "农场收成";
  if (IsCookFood(id) || IsArtisan(id)) return "料理与酿造";
  if (IsArtifact(id) || IsMineral(id)) return "标本与收藏";
  return "材料与用品";
}

int ItemPropId(ItemId id) {
  if (CropFromSeed(id) != CropId::None) return 32;
  if (IsFishItem(id)) return 46;
  if (IsCropHarvest(id)) return 36;
  if (IsCookFood(id)) return 31;
  if (IsArtifact(id) || IsMineral(id)) return 47;
  switch (id) {
    case ItemId::Clam:
    case ItemId::FlowerClam:
    case ItemId::RazorClam:
      return 3;
    case ItemId::Oyster:
      return 4;
    case ItemId::Seaweed:
      return 6;
    case ItemId::Snail:
    case ItemId::Urchin:
    case ItemId::Starfish:
    case ItemId::Octopus:
    case ItemId::Grouper:
    case ItemId::Crab:
    case ItemId::Fish:
      return 46;
    case ItemId::Bottle:
      return 8;
    case ItemId::Driftwood:
    case ItemId::Plank:
      return 7;
    case ItemId::InjuredBird:
    case ItemId::BirdGift:
      return 10;
    case ItemId::ForeignShell:
    case ItemId::RareSpecimen:
      return 47;
    case ItemId::SeedClam:
    case ItemId::OysterSpat:
    case ItemId::SeedVial:
    case ItemId::SeedGreens:
    case ItemId::SeedMelon:
    case ItemId::SeedTaro:
    case ItemId::SeedRadish:
    case ItemId::Bait:
      return 32;
    case ItemId::CropGreens:
    case ItemId::CropMelon:
    case ItemId::CropTaro:
    case ItemId::CropRadish:
      return 36;
    case ItemId::BoiledClam:
    case ItemId::SteamedCrab:
    case ItemId::GrandmaClam:
    case ItemId::GrandmaCrab:
    case ItemId::RiceWine:
    case ItemId::Tea:
    case ItemId::FriedEgg:
    case ItemId::FishSoup:
      return 31;
    case ItemId::DiaryPage:
      return 23;
    case ItemId::Keepsake:
      return 24;
    case ItemId::Buoy:
      return 15;
    default:
      return 13;
  }
}

}  // namespace

bool Game::Init() {
  if (!rend_.Init()) return false;
  world_.Init(Mix(uint64_t(time(nullptr)) ^ 0xA5A5A5A5ull));
  hintAge_ = 0;
  return true;
}

void Game::Shutdown() { rend_.Shutdown(); }

std::string Game::SavePath() const {
  // Both the build executable and the local .app use the project's save/ folder.
  // Walking ancestors also handles Contents/MacOS without storing saves in a bundle.
  std::filesystem::path dir = std::filesystem::path(GetApplicationDirectory());
  for (auto parent = dir; !parent.empty(); parent = parent.parent_path()) {
    if (std::filesystem::exists(parent / "CMakeLists.txt")) { dir = parent; break; }
    if (parent == parent.parent_path()) break;
  }
  dir /= "save";
  std::error_code ec;
  std::filesystem::create_directories(dir, ec);
  return (dir / "slot1.txt").string();
}

void Game::Note(const std::string& s) {
  notice_ = s;
  noticeAge_ = 0;
}

void Game::OpenDialog(NpcId id) {
  dialogNpc_ = id;
  dialogNpcIndex_ = -1;
  for (int i = 0; i < (int)world_.npcs.size(); ++i) {
    if (world_.npcs[i].id == id) {
      dialogNpcIndex_ = i;
      break;
    }
  }
  dialog_ = world_.Talk(id, false);
  dialogI_ = 0;
  panel_ = Panel::Dialog;
  world_.moving = false;
}

void Game::Run() {
  while (running_ && !WindowShouldClose()) {
    const float dt = std::min(GetFrameTime(), 0.05f);
    Update(dt);
    BeginDrawing();
    ClearBackground(Color{210, 200, 176, 255});
    Draw();
    EndDrawing();
  }
}

void Game::Update(float dt) {
  // A confirmation belongs to one unchanged stack, never just a time window.
  if (discardSlot_ >= 0) {
    if (discardSlot_ >= kInvSlots) {
      discardSlot_ = -1;
      discardArmAt_ = -10.0;
    } else {
      const auto& item = world_.inv[discardSlot_];
      if (screen_ != Screen::Play || panel_ != Panel::None ||
          world_.hotbarSel != discardSlot_ || item.id != discardItem_.id ||
          item.count != discardItem_.count || item.day != discardItem_.day ||
          item.quality != discardItem_.quality) {
        discardSlot_ = -1;
        discardArmAt_ = -10.0;
      }
    }
  }
  noticeAge_ += dt;
  hintAge_ += dt;
  const Panel panelWas = panel_;
  if (screen_ == Screen::Play && autoOn_ &&
      panel_ != Panel::Bag && panel_ != Panel::Journal) AutoPanels(dt);

  // Tab键全局可用，可以在任何时候打开/关闭背包
  if (screen_ == Screen::Play && panel_ != Panel::Dialog && KeyHit(KEY_TAB)) {
    panel_ = (panel_ == Panel::Bag) ? Panel::None : Panel::Bag;
    return;
  }

  if (screen_ == Screen::Play && panel_ == Panel::None) HandlePlay(dt);
  else if (screen_ == Screen::Title) {
    titleLock_ = std::max(0.f, titleLock_ - dt);
    if (titleLock_ > 0.f) {
      // Swallow the Enter that launched the process.
    } else {
    const Rectangle enter = {190, 196, 260, 18};
    const Rectangle load = {190, 216, 260, 18};
    if (KeyHit(KEY_ENTER) || KeyHit(KEY_SPACE) || Clicked(enter)) {
      screen_ = Screen::Intro;
    }
    for (int i = 0; i < 7; ++i) {
      if (KeyHit(KEY_ONE + i)) {
        world_.farmLayout = static_cast<FarmLayout>(i);
        screen_ = Screen::Intro;
      }
    }
    if (KeyHit(KEY_L) || Clicked(load)) {
      if (world_.Load(SavePath())) {
        screen_ = Screen::Play;
        Note("回来了。");
      } else {
        Note("没有存档。");
      }
    }
    }
  } else if (screen_ == Screen::Intro) {
    if (InteractPressed() || KeyHit(KEY_ENTER)) screen_ = Screen::Play;
  } else if (screen_ == Screen::Pause) {
    if (KeyHit(KEY_ESCAPE) || KeyHit(KEY_E)) screen_ = Screen::Play;
    if (KeyHit(KEY_P)) {
      screen_ = Screen::Play;
      panel_ = Panel::Profession;
      return;
    }
    if (KeyHit(KEY_S)) {
      Note(world_.Save(SavePath()) ? "记下了。" : "没能写下来。");
    }
    if (KeyHit(KEY_Q)) running_ = false;
  }

  // The key that opened a panel is still "pressed" this frame; do not also close or advance it.
  if (panel_ != panelWas && panel_ != Panel::None) return;

  if (panel_ == Panel::Dialog) {
    if (InteractPressed() || KeyHit(KEY_ENTER)) {
      dialogI_++;
      if (dialogI_ >= (int)dialog_.size()) panel_ = Panel::None;
    }
    if (KeyHit(KEY_G)) {
      std::vector<Line> g;
      if (world_.TryGift(dialogNpc_, &g) || (!g.empty() && g[0].text && g[0].text[0])) {
        dialog_ = g;
        dialogI_ = 0;
      } else {
        Note("包里没有合适的礼物。");
      }
    }
    if (KeyHit(KEY_Y)) {
      std::string m;
      if (world_.TryDate(dialogNpc_, &m)) {
        Note(m);
        panel_ = Panel::None;
      } else {
        Note(m);
      }
    }
    if (KeyHit(KEY_M)) {
      std::string m;
      if (world_.TryMarry(dialogNpc_, &m)) {
        Note(m);
        panel_ = Panel::None;
      } else {
        Note(m);
      }
    }
    if (KeyHit(KEY_ESCAPE)) panel_ = Panel::None;
  } else if (panel_ == Panel::Journal) {
    int pageN = 0;
    JournalPages(&pageN);
    if (KeyHit(KEY_LEFT) || KeyHit(KEY_A)) journalPage_ = std::max(0, journalPage_ - 1);
    if (KeyHit(KEY_RIGHT) || KeyHit(KEY_D)) journalPage_ = std::min(pageN, journalPage_ + 1);
    if (journalPage_ == pageN) {
      constexpr int kVisibleAchievements = 28;
      const int maxScroll = std::max(0, kAchievementN - kVisibleAchievements);
      if (KeyHit(KEY_UP) || KeyHit(KEY_W))
        collectionScroll_ = std::max(0, collectionScroll_ - 1);
      if (KeyHit(KEY_DOWN) || KeyHit(KEY_S))
        collectionScroll_ = std::min(maxScroll, collectionScroll_ + 1);
    }
    if (KeyHit(KEY_B) || (!world_.coopOn && KeyHit(KEY_J)) || KeyHit(KEY_ESCAPE) || InteractPressed()) panel_ = Panel::None;
  } else if (panel_ == Panel::Bag) {
    if (KeyHit(KEY_ESCAPE) || Clicked({584, 30, 24, 24})) {
      panel_ = Panel::None;
      return;
    }
    if (KeyHit(KEY_LEFT) || KeyHit(KEY_A)) bagSel_ = std::max(0, bagSel_ - 1);
    if (KeyHit(KEY_RIGHT) || KeyHit(KEY_D)) bagSel_ = std::min(kInvSlots - 1, bagSel_ + 1);
    if (KeyHit(KEY_UP) || KeyHit(KEY_W)) bagSel_ = std::max(0, bagSel_ - 6);
    if (KeyHit(KEY_DOWN) || KeyHit(KEY_S)) bagSel_ = std::min(kInvSlots - 1, bagSel_ + 6);
    for (int i = 0; i < kInvSlots; ++i) if (Clicked(BagCell(i))) bagSel_ = i;
    bagSel_ = ClampInt(bagSel_, 0, kInvSlots - 1);
    world_.hotbarSel = ClampInt(world_.hotbarSel, 0, kHotbarSlots - 1);
    if ((KeyHit(KEY_E) || KeyHit(KEY_ENTER) || Clicked({408, 249, 188, 26})) &&
        world_.inv[bagSel_].count > 0) {
      if (bagSel_ < 9) world_.hotbarSel = bagSel_;
      else std::swap(world_.inv[bagSel_], world_.inv[world_.hotbarSel]);
      Note("已经放到手边了。");
    }
    if (KeyHit(KEY_ONE) || Clicked({36, 299, 156, 26})) {
      std::string m;
      world_.SellToZhen(&m);
      Note(m);
    }
    if (KeyHit(KEY_TWO) || Clicked({202, 299, 176, 26})) {
      std::string m;
      world_.SellAtShop(&m);
      Note(m);
    }
  } else if (panel_ == Panel::Cook) {
    int n = 0;
    Recipes(&n);
    if (n > 0) {
      if (KeyHit(KEY_UP) || KeyHit(KEY_W)) cookSel_ = std::max(0, cookSel_ - 1);
      if (KeyHit(KEY_DOWN) || KeyHit(KEY_S)) cookSel_ = std::min(n - 1, cookSel_ + 1);
      cookSel_ = ClampInt(cookSel_, 0, n - 1);
      if (KeyHit(KEY_ENTER) || InteractPressed()) {
        std::string m;
        world_.TryCook(cookSel_, &m);
        Note(m);
      }
    }
    if (KeyHit(KEY_C) || KeyHit(KEY_ESCAPE)) panel_ = Panel::None;
  } else if (panel_ == Panel::Craft) {
    int n = 0;
    CraftRecipes(&n);
    if (n > 0) {
      if (KeyHit(KEY_UP) || KeyHit(KEY_W)) craftSel_ = std::max(0, craftSel_ - 1);
      if (KeyHit(KEY_DOWN) || KeyHit(KEY_S)) craftSel_ = std::min(n - 1, craftSel_ + 1);
      craftSel_ = ClampInt(craftSel_, 0, n - 1);
      if (KeyHit(KEY_ENTER) || InteractPressed()) {
        std::string m;
        world_.TryCraftIndex(craftSel_, &m);
        Note(m);
      }
    }
    if (KeyHit(KEY_ESCAPE)) panel_ = Panel::None;
  } else if (panel_ == Panel::Quest) {
    if (!world_.quests.empty()) {
      const int maxQ = (int)world_.quests.size() - 1;
      if (KeyHit(KEY_UP) || KeyHit(KEY_W)) questSel_ = std::max(0, questSel_ - 1);
      if (KeyHit(KEY_DOWN) || KeyHit(KEY_S)) questSel_ = std::min(maxQ, questSel_ + 1);
      questSel_ = ClampInt(questSel_, 0, maxQ);
      if (KeyHit(KEY_ENTER) || InteractPressed()) {
        std::string m;
        auto& q = world_.quests[questSel_];
        if (!q.accepted) world_.TryAcceptQuest(questSel_, &m);
        else world_.TryTurnInQuest(questSel_, &m);
        Note(m);
      }
    }
    if (KeyHit(KEY_ESCAPE) || KeyHit(KEY_Q)) panel_ = Panel::None;
  } else if (panel_ == Panel::Sleep) {
    if (KeyHit(KEY_ONE) || KeyHit(KEY_ENTER) || InteractPressed()) SleepToDawn();
    if (KeyHit(KEY_TWO)) SleepToLow();
    if (KeyHit(KEY_ESCAPE)) panel_ = Panel::None;
  } else if (panel_ == Panel::Profession) {
    bool ten = false;
    const int i = world_.PendingProfession(&ten);
    int branch = 0;
    if (KeyHit(KEY_ONE)) branch = 1;
    else if (KeyHit(KEY_TWO)) branch = 2;
    if (i >= 0 && branch != 0) {
      std::string m;
      world_.TryChooseProfession(static_cast<SkillId>(i), ten, branch, &m);
      Note(m);
      if (world_.PendingProfession(nullptr) < 0) panel_ = Panel::None;
    }
    if (KeyHit(KEY_P) || KeyHit(KEY_ESCAPE)) panel_ = Panel::None;
  } else if (panel_ == Panel::Elevator) {
    const int unlockedElev = HasFlag(world_.flags, Flag::HasElevator)
                                 ? std::max(world_.mineElevator, 10)
                                 : world_.mineElevator;
    const int maxFloor = (unlockedElev / 5) * 5;
    if (KeyHit(KEY_UP) || KeyHit(KEY_W)) elevatorSel_ = std::max(0, elevatorSel_ - 1);
    if (KeyHit(KEY_DOWN) || KeyHit(KEY_S)) elevatorSel_ = std::min(maxFloor / 5, elevatorSel_ + 1);
    elevatorSel_ = ClampInt(elevatorSel_, 0, maxFloor / 5);
    if (KeyHit(KEY_ENTER) || InteractPressed()) {
      std::string message;
      if (world_.TryTakeMineElevator(elevatorSel_ * 5, &message)) panel_ = Panel::None;
      Note(message);
    }
    if (KeyHit(KEY_ESCAPE)) panel_ = Panel::None;
  }
}

void Game::HandlePlay(float dt) {
  if (world_.TideForecastUnlocked() && (KeyHit(KEY_T) || Clicked({8, 8, 206, 48}))) {
    tideForecastOpen_ = !tideForecastOpen_;
    return;  // A HUD click must not also start a walking route.
  }
  if (tideForecastOpen_ && Clicked({8, 60, 240, 84})) return;
  if (world_.fishGameId >= 0) {
    if (!world_.fishingSession.id) {
      const auto recovered = world_.RecoverFishing();
      if (recovered.code == FishingCode::Restored) world_.ResumeFishing(world_.fishingSession.id);
      else if (!recovered.message.empty()) Note(recovered.message);
      if (world_.fishGameId < 0 || !world_.fishingSession.id) return;
    }
    const int hold = int(IsKeyDown(KEY_W) || IsKeyDown(KEY_UP)) - int(IsKeyDown(KEY_S) || IsKeyDown(KEY_DOWN));
    const float stepDt = std::clamp(dt, 1.f / 240.f, 0.05f);
    auto result = world_.StepFishing(world_.fishingSession.id, hold, stepDt);
    if (world_.fishGameId >= 0 && InteractPressed()) result = world_.ConfirmFishing(world_.fishingSession.id);
    if (world_.fishGameId >= 0 && KeyHit(KEY_ESCAPE)) result = world_.CancelFishing(world_.fishingSession.id);
    if (!result.message.empty() && result.code != FishingCode::Active && !result.replayed) Note(result.message);
    return;  // StepFishing owns the single world tick for this branch.
  }
  if (KeyHit(KEY_ESCAPE)) {
    if (tideForecastOpen_) { tideForecastOpen_ = false; return; }
    screen_ = Screen::Pause;
    return;
  }
  if (KeyHit(KEY_B) || (!world_.coopOn && KeyHit(KEY_J))) {
    panel_ = Panel::Journal;
    return;
  }
  // Tab键已在全局处理，这里移除重复代码
  if (KeyHit(KEY_C)) {
    panel_ = Panel::Cook;
    return;
  }
  if (KeyHit(KEY_X)) {
    std::string m;
    world_.TryEatSelected(&m);
    Note(m);
    return;
  }
  if (KeyHit(KEY_Z)) {
    std::string m;
    const ItemId held = world_.HotbarItem();
    if (held == ItemId::None) {
      Note("手里是空的。");
    } else if (discardSlot_ < 0 || GetTime() - discardArmAt_ > 2.0) {
      world_.hotbarSel = ClampInt(world_.hotbarSel, 0, kInvSlots - 1);
      discardArmAt_ = GetTime();
      discardSlot_ = world_.hotbarSel;
      discardItem_ = world_.inv[discardSlot_];
      Note(std::string("再按一次 Z 丢掉：") + ItemName(held));
    } else {
      discardArmAt_ = -10.0;
      discardSlot_ = -1;
      world_.TryDiscardSelected(&m);
      Note(m);
    }
    return;
  }
  if (KeyHit(KEY_R)) {
    std::string m;
    world_.TryEquipSelected(&m);
    Note(m);
    return;
  }
  if (KeyHit(KEY_V)) {
    std::string m;
    MachineKind kind{};
    if (world_.scene != Scene::Overworld) m = "机具要放在屋外平地。";
    else if (MachineForKit(world_.HotbarItem(), &kind)) world_.TryPlaceMachine(kind, &m);
    else m = "手里没有能放下的机具。";
    Note(m);
    return;
  }
  if (KeyHit(KEY_P)) {
    panel_ = Panel::Profession;
    return;
  }
  if (KeyHit(KEY_O)) {
    autoOn_ = !autoOn_;
    route_.clear();
    autoWhy_ = autoOn_ ? "看着潮水" : "";
    Note(autoOn_ ? "全自动开了。WASD 停。" : "全自动关了。");
  }

  Vec2 v;
  if (IsKeyDown(KEY_W) || IsKeyDown(KEY_UP)) v.y -= 1;
  if (IsKeyDown(KEY_S) || IsKeyDown(KEY_DOWN)) v.y += 1;
  if (IsKeyDown(KEY_A) || IsKeyDown(KEY_LEFT)) v.x -= 1;
  if (IsKeyDown(KEY_D) || IsKeyDown(KEY_RIGHT)) v.x += 1;
  if (v.Len() > 0.01f) {
    if (autoOn_) {
      autoOn_ = false;
      Note("手动了。");
    }
    route_.clear();
  }

  if (IsMouseButtonPressed(MOUSE_BUTTON_LEFT)) {
    const Vector2 ov = OverlayMouse();
    const bool topLeft = (ov.x < 218 && ov.y < 60) ||
                         (tideForecastOpen_ && world_.TideForecastUnlocked() && ov.x < 252 && ov.y < 148);
    const bool hudBlock = topLeft || (ov.x > 500 && ov.y < 60) || ov.y > 328;
    if (!hudBlock) {
      const Vec2 world = PixelToWorld(ov);
      const Interactable hit = world_.Query(world);
      if (hit.kind != InteractKind::None)
        GoTo(hit.pos, true, hit.title ? hit.title : "过去");
      else
        GoTo(world, false, "走过去");
    }
  }

  if (!route_.empty()) FollowRoute(dt);
  else if (v.Len() > 0.01f) {
    world_.moving = true;
    world_.sitting = false;
    MoveWithSlide(world_, world_.player, v.Norm(), dt, true);
    world_.facing = std::atan2(v.y, v.x);
  } else if (route_.empty()) {
    world_.moving = false;
  }

  if (KeyHit(KEY_F2)) {
    world_.coopOn = !world_.coopOn;
    if (world_.coopOn) {
      world_.coopPos = world_.player + Vec2{12.f, 0.f};
      if (!world_.CanWalk(world_.coopPos)) world_.coopPos = world_.player;
      Note("第二个人来了。IJKL 走，U 互动。");
    } else
      Note("第二个人回去了。");
  }
  if (world_.coopOn) {
    Vec2 v2;
    if (IsKeyDown(KEY_I)) v2.y -= 1;
    if (IsKeyDown(KEY_K)) v2.y += 1;
    if (IsKeyDown(KEY_J)) v2.x -= 1;
    if (IsKeyDown(KEY_L)) v2.x += 1;
    world_.coopMoving = v2.Len() > 0.01f;
    if (world_.coopMoving) {
      MoveWithSlide(world_, world_.coopPos, v2.Norm(), dt, false);
      world_.coopFacing = std::atan2(v2.y, v2.x);
    }
    if (KeyHit(KEY_U)) {
      const auto it = world_.Query(world_.coopPos);
      std::string speaker;
      const std::string r = it.kind == InteractKind::Animal
          ? world_.ActAnimalAt({it.animalArea,it.index}, world_.coopPos, &speaker)
          : world_.Act(it, &speaker);
      if (!r.empty() && r != "talk" && r != "sleep" && r != "cook" && r != "journal" &&
          r != "quests" && r != "craft" && r != "elevator")
        Note(r);
      else if (it.kind == InteractKind::None)
        Note("四下无人。");
    }
  }

  const float scale = world_.sitting ? kSitTimeScale : 1.f;
  world_.Tick(dt, true, scale);

  for (int i = 0; i < kHotbarSlots; ++i) {
    if (KeyHit(KEY_ONE + i) && world_.hotbarSel != i) {
      world_.hotbarSel = i;
      hudItFrame_ = -10000;
    }
  }

  if (InteractPressed()) DoInteract();

  if (autoOn_ && route_.empty()) {
    autoThink_ -= dt;
    if (autoThink_ <= 0.f) {
      autoThink_ = 0.35f;
      AutoThink();
    }
  }
}

void Game::DrawTitle() {
  rend_.DrawWorld(world_, GetFrameTime());
  rend_.OverlayBegin();
  DrawRectangle(0, 0, kPixelW, kPixelH, Fade(Color{16, 20, 28, 255}, 0.32f));
  rend_.PaperCard(170, 44, 300, 230, 0.96f);
  const float tw = rend_.Measure("潮间带", 16);
  rend_.Text(170 + (300 - tw) * 0.5f, 58, "潮间带", 16, Ink());
  rend_.TextWrap(190, 86, 260, TitlePoem(), 12, Mute());
  rend_.Text(200, 200, "Enter  走进铺子", 12, Ink());
  rend_.Text(200, 218, "L      从上次醒来", 12, Ink());
  rend_.Text(190, 236, "1-7    选农场类型", 12, Mute());
  if (noticeAge_ < 3 && !notice_.empty())
    rend_.Text(200, 254, notice_.c_str(), 12, Color{140, 70, 50, 255});
  rend_.OverlayPresent();
}

void Game::DrawIntro() {
  rend_.DrawWorld(world_, GetFrameTime());
  rend_.OverlayBegin();
  rend_.PaperCard(80, 28, 480, 304, 0.96f);
  rend_.TextWrap(96, 44, 448, IntroLetter(), 12, Ink());
  rend_.Text(96, 308, "E / Enter  收起信", 12, Mute());
  rend_.OverlayPresent();
}

void Game::DrawPause() {
  rend_.DrawWorld(world_, 0);
  rend_.OverlayBegin();
  rend_.PaperCard(180, 40, 280, 260, 0.96f);
  rend_.Text(286, 52, "暂停", 16, Ink());
  rend_.Text(200, 78, "Esc 回去  S 记下  Q 离开  P 选专精", 12, Ink());
  rend_.Text(200, 102, "手艺", 12, Mute());
  for (int i = 0; i < (int)SkillId::COUNT; ++i) {
    const auto id = static_cast<SkillId>(i);
    char line[80];
    std::snprintf(line, sizeof(line), "%s  %d", SkillName(id), world_.SkillLevel(id));
    rend_.Text(200, 120 + i * 16, line, 12, Ink());
  }
  char tools[96];
  std::snprintf(tools, sizeof(tools), "工具  锄%s 镐%s %s", ToolTierName(world_.toolTier[0]),
                ToolTierName(world_.toolTier[2]), RodTierDisplay(world_.toolTier[4]));
  rend_.Text(200, 208, tools, 12, Mute());
  char bun[64];
  std::snprintf(bun, sizeof(bun), "公所 %d/%d  标本 %d", world_.BundlesDone(), kBundleCount,
                world_.museumN);
  rend_.Text(200, 228, bun, 12, Mute());
  char gear[160];
  std::snprintf(gear, sizeof(gear), "装备 %s / %s / %s·%s", ItemName(world_.weaponEq),
                world_.shoes == ItemId::None ? "赤足" : ItemName(world_.shoes),
                world_.rings[0] == ItemId::None ? "空" : ItemName(world_.rings[0]),
                world_.rings[1] == ItemId::None ? "空" : ItemName(world_.rings[1]));
  rend_.TextEllipsized(200, 244, 248, gear, 10, Mute());
  if (!notice_.empty() && noticeAge_ < 3)
    rend_.TextEllipsized(200, 264, 248, notice_.c_str(), 12, Color{90, 90, 70, 255});
  rend_.OverlayPresent();
}

void Game::DrawNotice() {
  if (noticeAge_ < 4.2f && !notice_.empty()) {
    const float a =
        noticeAge_ < 0.3f ? noticeAge_ / 0.3f : (noticeAge_ > 3.4f ? (4.2f - noticeAge_) / 0.8f : 1.f);
    const float y = panel_ == Panel::None ? 72.f : 338.f;
    const float w = std::min(280.f, rend_.Measure(notice_.c_str(), 12) + 16);
    rend_.PaperCard(kPixelW * 0.5f - w * 0.5f, y, w, 20, 0.9f * a);
    rend_.TextEllipsized(kPixelW * .5f - w * .5f + 8, y + 4, w - 16, notice_.c_str(), 12,
               Color{52, 44, 36, (unsigned char)(240 * a)});
  }
}

void Game::DrawHud() {
  const bool forecastOn = world_.TideForecastUnlocked();
  rend_.PaperCard(8, 8, 206, 48, 0.94f);
  const int clockMin = int(world_.clock.minute);
  if (hudClockYear_ != world_.clock.year || hudClockDay_ != world_.clock.day ||
      hudClockMin_ != clockMin) {
    hudClockYear_ = world_.clock.year;
    hudClockDay_ = world_.clock.day;
    hudClockMin_ = clockMin;
    hudClock_ = FormatClockShort(world_.clock);
  }
  rend_.Text(16, 14, hudClock_.c_str(), 12, Ink());
  rend_.Text(162, 15, WeatherName(world_.forecast.weather), 10, Mute());
  rend_.Text(16, 32, TidePhaseName(world_.tide.phase), 10, Ink());
  DrawRectangle(54, 35, 82, 5, Color{178, 176, 151, 255});
  DrawRectangle(54, 35, int(std::clamp(world_.tide.height, 0.f, 1.f) * 82), 5,
                Color{69, 119, 130, 255});
  if (forecastOn)
    rend_.Text(147, 32, tideForecastOpen_ ? "T 收起" : "T 预报", 10, Mute());
  else
    rend_.Text(147, 32, world_.tide.flatsWalkable ? "可赶海" : "待退潮", 10, Mute());

  if (forecastOn && tideForecastOpen_ && panel_ == Panel::None) {
    if (hudFcYear_ != world_.clock.year || hudFcDay_ != world_.clock.day) {
      const auto lows = ForecastLows(world_.clock, 3);
      hudFcYear_ = world_.clock.year;
      hudFcDay_ = world_.clock.day;
      for (int i = 0; i < 3; ++i)
        hudFcLine_[i] = i < (int)lows.size() ? FormatTideLow(lows[i]) : std::string{};
    }
    rend_.PaperCard(8, 60, 240, 84, 0.94f);
    rend_.Text(16, 66, TideHint(world_.tide), 10, Ink());
    char forecastLabel[64];
    std::snprintf(forecastLabel, sizeof(forecastLabel), "低潮时刻    气运%+d", world_.luckToday);
    rend_.Text(16, 82, forecastLabel, 10, Mute());
    for (int i = 0; i < 3; ++i) {
      if (hudFcLine_[i].empty()) continue;
      rend_.Text(16, 98.f + float(i) * 13.f, hudFcLine_[i].c_str(), 10, Ink());
    }
  }

  rend_.PaperCard(kPixelW - 136, 8, 128, 48, 0.94f);
  char purse[64];
  std::snprintf(purse, sizeof(purse), "零钱 %d", world_.money);
  rend_.Text(kPixelW - 128, 14, purse, 12, Ink());
  char energy[64];
  std::snprintf(energy, sizeof(energy), "力气 %.0f", double(world_.stamina));
  rend_.Text(kPixelW - 128, 32, energy, 10, Ink());
  DrawRectangle(kPixelW - 70, 35, 52, 5, Color{178, 176, 151, 255});
  DrawRectangle(kPixelW - 70, 35,
                int(std::clamp(world_.stamina / kStaminaMax, 0.f, 1.f) * 52), 5,
                world_.stamina < 25 ? Color{184, 103, 71, 255} : Color{90, 134, 100, 255});
  if (world_.foodBuff != BuffId::None && world_.foodBuffDays > 0) {
    char buff[64];
    std::snprintf(buff, sizeof(buff), "食效 %s 余%d天", BuffName(world_.foodBuff),
                  world_.foodBuffDays);
    const float bw = rend_.Measure(buff, 10) + 12;
    const float bx = kPixelW - 8.f - bw;
    rend_.PaperCard(bx, 60, bw, 18, 0.88f);
    rend_.Text(bx + 6, 64, buff, 10, Color{70, 98, 72, 240});
  }
  if (autoOn_ || !route_.empty()) {
    const char* tag = autoOn_ ? (autoWhy_[0] ? autoWhy_ : "自动") : "寻路";
    const float tagW = rend_.Measure(tag, 12);
    const float tw = tagW + 16;
    rend_.PaperCard(kPixelW * 0.5f - tw * 0.5f, 8, tw, 16, 0.9f);
    rend_.Text(kPixelW * 0.5f - tagW * 0.5f, 10, tag, 12, Ink());
  }

  ++hudFrameCounter_;
  constexpr int kHudCacheTtl = 6;
  constexpr float kHudPosEps = 0.6f;
  Interactable it{};
  bool hudCanReuse = (hudItFrame_ != -10000) && (panel_ == hudItPanel_) &&
                     (world_.scene == hudItScene_) &&
                     (hudFrameCounter_ - hudItFrame_ < kHudCacheTtl) &&
                     (std::fabs(world_.player.x - hudItPos_.x) < kHudPosEps) &&
                     (std::fabs(world_.player.y - hudItPos_.y) < kHudPosEps) &&
                     (world_.tide.flatsWalkable == hudFlatsWalkable_) &&
                     (world_.clock.day == hudTideDay_) && (world_.flags == hudFlags_) &&
                     ((int)world_.drift.size() == hudDriftN_) &&
                     ((int)world_.bubbles.size() == hudBubbleN_) &&
                     (world_.hasBoat == hudHasBoat_) && (world_.inBoat == hudInBoat_);
  if (hudCanReuse) {
    it = hudIt_;
  } else {
    it = RefreshHudQuery();
  }
  if (it.kind != InteractKind::None && panel_ == Panel::None) {
    bool needRebuild = true;
    if (hudHasPrompt_) {
      const bool kindSame = hudPromptIt_.kind == it.kind && hudPromptIt_.index == it.index;
      const char* aVerb = hudPromptIt_.verb;
      const char* bVerb = it.verb;
      const char* aTitle = hudPromptIt_.title;
      const char* bTitle = it.title;
      bool verbEq = (aVerb == bVerb) || (aVerb && bVerb && std::strcmp(aVerb, bVerb) == 0);
      bool titleEq = (aTitle == bTitle) || (aTitle && bTitle && std::strcmp(aTitle, bTitle) == 0);
      if (kindSame && verbEq && titleEq) needRebuild = false;
    }
    if (needRebuild) {
      hudPrompt_.clear();
      if (hudPrompt_.capacity() < 64) hudPrompt_.reserve(64);
      hudPrompt_.append("E / \xe7\xa9\xba\xe6\xa0\xbc  ");
      if (it.verb) hudPrompt_.append(it.verb);
      hudPrompt_.append("  \xc2\xb7  ");
      if (it.title) hudPrompt_.append(it.title);
      hudPromptIt_ = it;
      hudHasPrompt_ = true;
      hudMeasured_ = rend_.Measure(hudPrompt_.c_str(), 12);
      hudPromptW_ = std::min(220.f, hudMeasured_ + 16);
    }
    rend_.PaperCard(kPixelW * 0.5f - hudPromptW_ * 0.5f, kPixelH - 52, hudPromptW_, 20, 0.9f);
    rend_.TextEllipsized(kPixelW * .5f - hudPromptW_ * .5f + 8, kPixelH - 48,
                         hudPromptW_ - 16, hudPrompt_.c_str(), 12, Ink());
  }

  if (world_.fishGameId >= 0) {
    rend_.PaperCard(200, 120, 240, 52, 0.92f);
    rend_.Text(208, 124, "稳住绿条", 12, Ink());
    DrawRectangle(208, 144, 224, 12, Color{80, 72, 64, 255});
    const float left = std::max(0.f,world_.fishGameBar-world_.FishingBarHalfWidth());
    const float right = std::min(1.f,world_.fishGameBar+world_.FishingBarHalfWidth());
    const int gx = 208 + int(left*224.f), gw = int((right-left)*224.f);
    DrawRectangle(gx, 144, gw, 12, Color{90, 160, 90, 255});
    const int fx = 208 + int(world_.fishPos * 224.f);
    DrawRectangle(fx-2, 144, 4, 12, Color{220, 180, 80, 255});
    DrawRectangle(208, 158, int(world_.fishGameProg * 224.f), 4, Color{70, 140, 90, 255});
  }

  const bool dungeon = world_.scene == Scene::Mine || world_.scene == Scene::Skull ||
                       world_.scene == Scene::Volcano;
  if (dungeon) {
    char status[128];
    std::snprintf(status, sizeof(status), "生命 %.0f/%.0f  %s  气运%+d", double(world_.hp),
                  double(world_.hpMax), world_.WearingRing(ItemId::RingGlow) ? "矿灯光戒" : "矿灯昏暗",
                  world_.luckToday);
    const float statusY = tideForecastOpen_ && forecastOn ? 148.f : 60.f;
    rend_.PaperCard(8, statusY, rend_.Measure(status, 10) + 16, 20, 0.92f);
    rend_.Text(16, statusY + 5, status, 10, Ink());
  }

  if (panel_ != Panel::Dialog) {
    const int slot = 22;
    const float hx = kPixelW * 0.5f - (kHotbarSlots * slot) * 0.5f;
    const float hy = float(kPixelH - 28);
    rend_.PaperCard(hx - 5, hy - 5, kHotbarSlots * slot + 8, 29, 0.94f);
    for (int i = 0; i < kHotbarSlots; ++i) {
      const int x = int(hx + i * slot);
      DrawRectangle(x, int(hy), 20, 20, Color{48, 40, 32, 230});
      DrawRectangle(x + 1, int(hy) + 1, 18, 18,
                    i == world_.hotbarSel ? Color{246, 224, 165, 255} : Color{201, 193, 155, 255});
      if (i == world_.hotbarSel) DrawRectangle(x + 3, int(hy) + 19, 14, 2, Color{66, 116, 121, 255});
      if (i < kInvSlots && world_.inv[i].count > 0) {
        const int pid = ItemPropId(world_.inv[i].id);
        rend_.DrawIcon(pid, float(x + 2), hy + 2, 16, 16);
        char n[8];
        std::snprintf(n, sizeof(n), "%d", world_.inv[i].count);
        rend_.Text(float(x + 11), hy + 9, n, 10, Ink());
      }
    }
  }

  float y = noticeAge_ < 4.2f && !notice_.empty() && panel_ == Panel::None ? 100.f : 84.f;
  for (int i = (int)world_.toasts.size() - 1; i >= 0; --i) {
    const auto& t = world_.toasts[i];
    const float a = t.age < 0.4f ? t.age / 0.4f : (t.age > 5.4f ? (6.5f - t.age) / 1.1f : 1.f);
    if (a <= 0) continue;
    const float w = std::min(240.f, rend_.Measure(t.text.c_str(), 12) + 12);
    rend_.PaperCard(kPixelW - 12 - w, y, w, 18, 0.8f * a);
    rend_.TextEllipsized(kPixelW - 6 - w, y + 4, w - 12, t.text.c_str(), 12,
               Color{52, 44, 36, (unsigned char)(230 * a)});
    y += 20;
  }

  if (hintAge_ < 50.f && world_.AbsDay() == 0 && panel_ == Panel::None) {
    const char* keys = "WASD 走动  鼠标点地  O 全自动  E 互动  B 手账  Tab 背包";
    const float fade = 1.f - hintAge_ / 50.f;
    rend_.PaperCard(8, kPixelH - 78, rend_.Measure(keys, 10) + 12, 18, 0.8f * fade);
    rend_.Text(14, kPixelH - 74, keys, 10, Color{52, 44, 36, (unsigned char)(230 * fade)});
  }

  if (world_.scene == Scene::Overworld && it.kind == InteractKind::Farm) {
    const FarmTile* t = world_.FarmAt(it.index, false);
    const ItemId hand = world_.HotbarItem();
    if (t && t->tilled) {
      // A-UI2: 洒水器预览 - 显示将要浇灌的格子
      const int tier = (hand == ItemId::SprinklerBest) ? 3
                     : (hand == ItemId::SprinklerFine ? 2
                     : (hand == ItemId::SprinklerKit ? 1 : 0));
      if (tier > 0 && FarmLayoutAllowsSprinkler(world_.farmLayout) && !t->sprinkler) {
        const int col = it.index % kFarmCols;
        const int row = it.index / kFarmCols;
        const Camera2D cam = PlayCam(world_);
        const Color fill = Color{72, 148, 176, 70};
        const Color edge = Color{218, 238, 232, 220};
        for (int dr = -2; dr <= 2; ++dr) {
          for (int dc = -2; dc <= 2; ++dc) {
            if (dc == 0 && dr == 0) continue;
            const bool reached = tier == 1 ? std::abs(dc) + std::abs(dr) == 1
                                           : (tier == 2 ? std::abs(dc) <= 1 && std::abs(dr) <= 1
                                                        : true);
            const int previewCol = col + dc;
            const int previewRow = row + dr;
            if (!reached || previewCol < 0 || previewCol >= kFarmCols || previewRow < 0 ||
                previewRow >= kFarmRows)
              continue;
            const Vec2 worldPos = FarmCellPos(previewCol, previewRow, world_.layoutId);
            const Vector2 screen = GetWorldToScreen2D({worldPos.x, worldPos.y}, cam);
            const float size = float(kTile) * cam.zoom;
            const Rectangle box = {std::floor(screen.x - size * 0.5f),
                                   std::floor(screen.y - size * 0.5f), size, size};
            DrawRectangleRec(box, fill);
            DrawRectangleLinesEx(box, 1.f, edge);
          }
        }
        rend_.PaperCard(kPixelW * 0.5f - 80, kPixelH - 80, 160, 24, 0.85f);
        const char* desc = tier == 3 ? "砗磲级 5×5" : (tier == 2 ? "优质 周围8格" : "基础 邻4格");
        rend_.Text(kPixelW * 0.5f - 70, kPixelH - 75, desc, 12, Ink());
      }

      // A-UI3: 肥料/激素提示 - 显示本格已有什么
      const bool holdingFert = (hand == ItemId::Fertilizer || hand == ItemId::FertilizerFine ||
                                hand == ItemId::FertilizerBest || hand == ItemId::SpeedGro);
      if (holdingFert && (t->fertilized || t->speedGro)) {
        const char* existing = t->speedGro ? "生长激素" :
                              (t->fertTier == 3 ? "高级肥" : (t->fertTier == 2 ? "优质肥" : "基础肥"));
        char msg[64];
        std::snprintf(msg, sizeof(msg), "已有：%s", existing);
        const float msgW = rend_.Measure(msg, 12);
        const float w = msgW + 16;
        rend_.PaperCard(kPixelW * 0.5f - w * 0.5f, kPixelH - 100, w, 18, 0.85f);
        rend_.Text(kPixelW * 0.5f - msgW * 0.5f, kPixelH - 96, msg, 12, Color{140, 80, 60, 255});
      }
    }
  }
}

void Game::DrawPanels() {
  if (panel_ == Panel::Dialog && dialogI_ < (int)dialog_.size()) {
    rend_.PaperCard(16, kPixelH - 88, kPixelW - 32, 76, 0.96f);
    const auto& ln = dialog_[dialogI_];
    rend_.Text(24, kPixelH - 82, ln.speaker ? ln.speaker : "", 12, Color{90, 60, 40, 255});
    const int hearts = world_.HeartsOfNpc(dialogNpc_);
    for (int i = 0; i < kHeartMax; ++i) {
      const int hx = 120 + i * 10;
      const int hy = kPixelH - 80;
      DrawRectangle(hx, hy, 8, 7, Color{80, 48, 48, 255});
      if (i < hearts) DrawRectangle(hx + 1, hy + 1, 6, 5, Color{200, 64, 72, 255});
    }

    // D-UI: 显示本周已送礼次数和生日提示
    const Npc* npc = nullptr;
    if (dialogNpcIndex_ >= 0 && dialogNpcIndex_ < (int)world_.npcs.size() &&
        world_.npcs[dialogNpcIndex_].id == dialogNpc_) {
      npc = &world_.npcs[dialogNpcIndex_];
    } else {
      for (int i = 0; i < (int)world_.npcs.size(); ++i) {
        if (world_.npcs[i].id == dialogNpc_) {
          dialogNpcIndex_ = i;
          npc = &world_.npcs[i];
          break;
        }
      }
    }
    if (npc) {
      const int birthday = NpcBirthdayDay(dialogNpc_);
      const bool isBirthday = (birthday >= 0 && world_.clock.day == birthday);
      char giftInfo[64];
      std::snprintf(giftInfo, sizeof(giftInfo), "本周已送 %d/2", npc->giftsThisWeek);
      rend_.Text(380, kPixelH - 80, giftInfo, 10, Mute());
      if (isBirthday) {
        rend_.Text(480, kPixelH - 80, "★生日", 10, Color{200, 120, 80, 255});
      }
    }

    rend_.TextWrap(24, kPixelH - 66, kPixelW - 56, ln.text, 12, Ink());
    rend_.Text(24, kPixelH - 22, "E 继续   G 赠送   Y 定情   M 成亲   Esc 离开", 12, Mute());
  }
  if (panel_ == Panel::Journal) {
    int n = 0;
    const JournalPage* pages = JournalPages(&n);
    journalPage_ = ClampInt(journalPage_, 0, n);
    rend_.PaperCard(40, 36, kPixelW - 80, kPixelH - 56, 0.96f);
    rend_.Text(52, 44, "外婆的手账", 12, Mute());
    if (journalPage_ < n) {
      const auto& pg = pages[journalPage_];
      const bool open = pg.startUnlocked || HasFlag(world_.flags, pg.unlock);
      if (open) {
        rend_.Text(52, 62, pg.title, 16, Ink());
        rend_.TextWrap(52, 86, kPixelW - 112, pg.body, 12, Ink());
      } else {
        rend_.Text(52, 62, "还没到这一页", 16, Mute());
        rend_.TextWrap(52, 86, kPixelW - 112, "手账会慢慢展开。做了某件事，才会多一页。", 12,
                       Mute());
      }
    } else {
      int books = 0;
      int notes = 0;
      for (uint8_t found : world_.lostBooks) books += found ? 1 : 0;
      for (uint8_t found : world_.secretNotes) notes += found ? 1 : 0;
      char line[160];
      rend_.Text(52, 62, "收集与成就", 16, Ink());
      std::snprintf(line, sizeof(line), "文物柜 %d/%d   矿物柜 %d/%d", world_.MuseumArtifactCount(),
                    kArtifactN, world_.MuseumMineralCount(), kMineralN);
      rend_.Text(52, 84, line, 12, Ink());
      std::snprintf(line, sizeof(line), "失落书 %d/%d   纸条 %d/%d   成就 %d/%d   完美 %.1f%%", books,
                    kLostBookN, notes, kSecretNoteN, world_.AchievementCount(), kAchievementN,
                    world_.Perfection());
      rend_.Text(52, 100, line, 12, Mute());

      constexpr int kVisibleAchievements = 28;
      const int maxScroll = std::max(0, kAchievementN - kVisibleAchievements);
      collectionScroll_ = ClampInt(collectionScroll_, 0, maxScroll);
      for (int slot = 0; slot < kVisibleAchievements; ++slot) {
        const int id = collectionScroll_ + slot;
        if (id >= kAchievementN) break;
        const bool earned = (world_.achBits & (1ull << id)) != 0;
        const int column = slot / 14;
        const int row = slot % 14;
        const int x = 54 + column * 250;
        const int y = 122 + row * 13;
        DrawRectangle(x, y + 3, 6, 6,
                      earned ? Color{72, 132, 84, 255} : Color{170, 158, 134, 255});
        std::snprintf(line, sizeof(line), "%02d  %s", id + 1, AchievementName(id));
        rend_.Text(float(x + 12), float(y), line, 12, earned ? Ink() : Mute());
      }
    }
    char foot[64];
    if (journalPage_ == n)
      std::snprintf(foot, sizeof(foot), "<  >  翻页    上下滚动    %d / %d", journalPage_ + 1, n + 1);
    else
      std::snprintf(foot, sizeof(foot), "<  >    %d / %d", journalPage_ + 1, n + 1);
    rend_.Text(52, kPixelH - 36, foot, 12, Mute());
  }
  if (panel_ == Panel::Bag) {
    DrawRectangle(0, 0, kPixelW, kPixelH, Color{22, 43, 40, 105});
    rend_.PaperCard(24, 24, 592, 312, 1.f);
    const Color sea{48, 100, 96, 255};
    const Color pale{218, 225, 207, 255};
    rend_.Text(38, 34, "随身竹筐", 18, Ink());
    int used = 0;
    for (const auto& item : world_.inv) if (item.count > 0) ++used;
    char line[128];
    std::snprintf(line, sizeof(line), "%d / %d 格    零钱 %d", used, kInvSlots, world_.money);
    rend_.Text(180, 39, line, 12, sea);
    rend_.Text(590, 34, "×", 16, sea);
    rend_.Text(38, 67, "随身物品  ·  数字角标对应快捷栏", 10, Mute());
    DrawLine(38, 84, 600, 84, Color{184, 191, 170, 255});
    for (int i = 0; i < kInvSlots; ++i) {
      const Rectangle cell = BagCell(i);
      const auto& item = world_.inv[i];
      DrawRectangleRec(cell, i == bagSel_ ? pale : Color{234, 229, 211, 255});
      DrawRectangleLinesEx(cell, i == bagSel_ ? 2.f : 1.f,
                           i == bagSel_ ? sea : Color{204, 198, 178, 255});
      if (item.count > 0) {
        rend_.DrawIcon(ItemPropId(item.id), cell.x + 14, cell.y + 4, 26, 26);
        std::snprintf(line, sizeof(line), "%d", item.count);
        rend_.Text(cell.x + cell.width - 4 - rend_.Measure(line, 10), cell.y + 31, line, 10, Ink());
        if (item.quality > 0) {
          const Color q[] = {{0,0,0,0}, {113,133,143,255}, {182,132,46,255}, {134,96,156,255}};
          rend_.Text(cell.x + 3, cell.y + 29, "★", 10, q[std::min(3, int(item.quality))]);
        }
      }
      if (i < 9) {
        std::snprintf(line, sizeof(line), "%d", i + 1);
        rend_.Text(cell.x + 4, cell.y + 2, line, 10, i == world_.hotbarSel ? sea : Mute());
      }
    }
    DrawRectangle(396, 92, 204, 190, Color{226, 225, 205, 255});
    bagSel_ = ClampInt(bagSel_, 0, kInvSlots - 1);
    const auto& item = world_.inv[bagSel_];
    if (item.count > 0) {
      rend_.DrawIcon(ItemPropId(item.id), 420, 99, 42, 42);
      rend_.Text(474, 110, BagCategory(item.id), 10, sea);
      rend_.TextEllipsized(408, 148, 188, ItemName(item.id), 16, Ink());
      std::snprintf(line, sizeof(line), "%s  ·  %d 件", item.quality ? QualityName(item.quality) : "普通品质", item.count);
      rend_.TextEllipsized(408, 173, 188, line, 12, Mute());
      const int fresh = ItemFreshnessDays(item.id, item.day, world_.AbsDay());
      const int price = world_.ValueOf(item.id, fresh, item.quality);
      std::snprintf(line, sizeof(line), "估值 %d 金 / 件", price);
      rend_.Text(408, 195, line, 12, Ink());
      rend_.Text(408, 218, IsSeafood(item.id) ? (fresh > 1 ? "已放久，尽早处理" : "渔获新鲜") : "收好这一份小小的日常。", 10, Mute());
      DrawRectangle(408, 249, 188, 26, sea);
      if (bagSel_ < 9) std::snprintf(line,sizeof(line),"E  选为手持物品");
      else std::snprintf(line,sizeof(line),"E  与快捷栏 %d 交换",world_.hotbarSel+1);
      rend_.Text(425, 255, line, 12, Color{248, 242, 218, 255});
    } else {
      rend_.Text(418, 123, "空着的一格", 16, sea);
      rend_.TextWrap(418, 159, 164, "给下一次退潮的收获，留一点位置。", 12, Mute());
    }
    DrawRectangle(36, 299, 156, 26, pale);
    DrawRectangle(202, 299, 176, 26, pale);
    rend_.Text(45, 305, "1  批量售卖渔获", 12, sea);
    rend_.Text(211, 305, "2  批量换物资", 12, sea);
    rend_.Text(402, 304, "方向键 / 点击选择", 10, Mute());
    rend_.Text(402, 318, "Tab / Esc 合上", 10, Mute());
  }
  if (panel_ == Panel::Cook) {
    int n = 0;
    const Recipe* rs = Recipes(&n);
    rend_.PaperCard(120, 28, 400, 304, 0.96f);
    rend_.Text(136, 36, "灶台", 16, Ink());
    rend_.Text(136, 56, "没有失败。只有做得好，和更好。", 12, Mute());
    const int vis = 11;
    int start = 0;
    if (cookSel_ >= vis) start = cookSel_ - vis + 1;
    for (int i = start; i < n && i < start + vis; ++i) {
      const float yy = 72 + float(i - start) * 14.f;
      if (i == cookSel_) DrawRectangle(128, int(yy) - 1, 384, 14, Fade(Color{200, 176, 130, 255}, 0.5f));
      rend_.Text(140, yy, rs[i].name, 12, Ink());
    }
    if (cookSel_ >= 0 && cookSel_ < n)
      rend_.TextWrap(136, 248, 368, rs[cookSel_].desc, 12, Mute());
    rend_.Text(136, 312, "上下选择   E 做   C 离开", 12, Mute());
  }
  if (panel_ == Panel::Craft) {
    int n = 0;
    const CraftRecipe* rs = CraftRecipes(&n);
    rend_.PaperCard(120, 28, 400, 304, 0.96f);
    rend_.Text(136, 36, "工作台", 16, Ink());
    rend_.Text(136, 56, "材料够了就能做；做好的东西进竹筐。", 12, Mute());
    const int vis = 11;
    const int start = craftSel_ >= vis ? craftSel_ - vis + 1 : 0;
    for (int i = start; i < n && i < start + vis; ++i) {
      const float yy = 72 + float(i - start) * 14.f;
      if (i == craftSel_) DrawRectangle(128, int(yy) - 1, 384, 14,
                                        Fade(Color{200, 176, 130, 255}, 0.5f));
      rend_.Text(140, yy, rs[i].name, 12, Ink());
    }
    if (craftSel_ >= 0 && craftSel_ < n)
      rend_.TextWrap(136, 248, 368, rs[craftSel_].desc, 12, Mute());
    rend_.Text(136, 312, "上下选择   E 制作   Esc 离开", 12, Mute());
  }
  if (panel_ == Panel::Sleep) {
    rend_.PaperCard(180, 100, 280, 140, 0.96f);
    rend_.Text(196, 112, "睡一会儿", 16, Ink());
    rend_.Text(196, 140, "1 / E   睡到天亮", 12, Ink());
    rend_.Text(196, 158, "2       睡到下次退潮", 12, Ink());
    rend_.Text(196, 186, "睡一觉，力气会回来。", 12, Mute());
  }
  if (panel_ == Panel::Quest) {
    rend_.PaperCard(80, 28, 480, 300, 0.96f);
    rend_.Text(96, 36, "告示板", 16, Ink());
    rend_.Text(96, 56, "镇上要人帮忙。第四条是村里的心事。", 12, Mute());
    for (int i = 0; i < (int)world_.quests.size(); ++i) {
      const auto& q = world_.quests[i];
      const float yy = 76 + i * 48.f;
      if (i == questSel_) DrawRectangle(88, int(yy) - 4, 464, 44, Fade(Color{200, 176, 130, 255}, 0.45f));
      char line[160];
      std::snprintf(line, sizeof(line), "%s  %s", QuestKindName(q.kind), NpcName(q.from));
      rend_.Text(100, yy, line, 12, Ink());
      if (q.kind == QuestKind::Talk || (q.kind == QuestKind::Story && q.item == ItemId::None)) {
        std::snprintf(line, sizeof(line), "去找%s说一声。报酬 %d  %s", NpcName(q.talkTo), q.reward,
                      q.completed ? "已完成" : (q.accepted ? "进行中" : "未接"));
      } else if (q.kind == QuestKind::None) {
        std::snprintf(line, sizeof(line), "这格空着。");
      } else {
        std::snprintf(line, sizeof(line), "%s x%d   报酬 %d  %s", ItemName(q.item), q.qty, q.reward,
                      q.completed ? "已完成" : (q.accepted ? "进行中" : "未接"));
      }
      rend_.Text(100, yy + 16, line, 12, Mute());
    }
    rend_.Text(96, 308, "上下选择   E 接下/交差   Esc 离开", 12, Mute());
  }
  if (panel_ == Panel::Profession) {
    rend_.PaperCard(120, 40, 400, 250, 0.96f);
    rend_.Text(136, 52, "专精", 16, Ink());
    bool ten = false;
    const int i = world_.PendingProfession(&ten);
    if (i < 0) {
      rend_.TextWrap(136, 84, 368, "手艺到五级和十级时，在这里选一条路。选过就不能改。", 12, Mute());
      for (int s = 0; s < (int)SkillId::COUNT; ++s) {
        const auto id = static_cast<SkillId>(s);
        char line[96];
        const char* a = world_.skillProf5[s] ? ProfessionName(id, false, world_.skillProf5[s]) : "—";
        const char* b = world_.skillProf10[s] ? ProfessionName(id, true, world_.skillProf10[s]) : "—";
        std::snprintf(line, sizeof(line), "%s  %d  %s / %s", SkillName(id), world_.SkillLevel(id), a, b);
        rend_.Text(136, 140 + s * 16, line, 12, Ink());
      }
      rend_.Text(136, 268, "P / Esc 离开", 12, Mute());
    } else {
      const auto id = static_cast<SkillId>(i);
      char head[96];
      std::snprintf(head, sizeof(head), "%s  %s", SkillName(id), ten ? "满级" : "五级");
      rend_.Text(136, 84, head, 12, Ink());
      rend_.Text(136, 108, "1  ", 12, Mute());
      rend_.Text(160, 108, ProfessionName(id, ten, 1), 12, Ink());
      rend_.Text(136, 132, "2  ", 12, Mute());
      rend_.Text(160, 132, ProfessionName(id, ten, 2), 12, Ink());
      rend_.TextWrap(136, 168, 368, "两条路只能走一条。力气、收成、潮窟，都会跟着变。", 12, Mute());
      rend_.Text(136, 268, "1 / 2 选择   P 离开", 12, Mute());
    }
  }
  if (panel_ == Panel::Elevator) {
    const int unlockedElev = HasFlag(world_.flags, Flag::HasElevator)
                                 ? std::max(world_.mineElevator, 10)
                                 : world_.mineElevator;
    const int maxFloor = (unlockedElev / 5) * 5;
    const int rows = maxFloor / 5 + 1;
    const int vis = std::min(8, rows);
    const float h = 66.f + float(vis) * 20.f;
    rend_.PaperCard(180, 100, 280, h, 0.96f);
    rend_.Text(196, 112, "潮窟电梯", 16, Ink());
    rend_.Text(196, 134, "上下选层   E 确认   Esc 取消", 12, Mute());
    int start = 0;
    if (elevatorSel_ >= vis) start = elevatorSel_ - vis + 1;
    for (int i = start; i < rows && i < start + vis; ++i) {
      const float yy = 154.f + float(i - start) * 20.f;
      if (i == elevatorSel_) DrawRectangle(188, int(yy) - 2, 264, 20, Fade(Color{200, 176, 130, 255}, 0.5f));
      char line[32];
      if (i == 0) std::snprintf(line, sizeof(line), "出口 (层 0)");
      else std::snprintf(line, sizeof(line), "层 %d", i * 5);
      rend_.Text(204, yy, line, 12, i == elevatorSel_ ? Ink() : Mute());
    }
  }
}

void Game::Draw() {
  switch (screen_) {
    case Screen::Title:
      DrawTitle();
      break;
    case Screen::Intro:
      DrawIntro();
      break;
    case Screen::Play:
      rend_.DrawWorld(world_, GetFrameTime(), route_.empty() ? nullptr : &route_);
      rend_.OverlayBegin();
      DrawHud();
      DrawPanels();
      DrawNotice();
      rend_.OverlayPresent();
      break;
    case Screen::Pause:
      DrawPause();
      break;
  }
}

int Game::BenchmarkRender() {
  // Rendering only: no ticking, saving or input; VSync and frame limiting are off.
  const Weather weather[] = {Weather::Clear, Weather::Rain, Weather::Clear, Weather::Clear};
  const float minute[] = {720, 720, 1260, 360};
  const char* name[] = {"village", "rain", "night", "high_tide"};
  world_ = World{};
  world_.Init(20261027);
  panel_ = Panel::None;
  hintAge_ = 60;
  for (int scene = 0; scene < 4; ++scene) {
    world_.PoseForShot(minute[scene], weather[scene], scene == 3 ? Vec2{200, 120} : Vec2{200, 236});
    std::vector<double> samples;
    samples.reserve(240);
    for (int frame = 0; frame < 270; ++frame) {
      const double start = GetTime();
      BeginDrawing();
      ClearBackground(BLACK);
      rend_.DrawWorld(world_, 1.f / 60.f);
      rend_.OverlayBegin();
      DrawHud();
      rend_.OverlayPresent();
      EndDrawing();
      if (frame >= 30) samples.push_back((GetTime() - start) * 1000);
    }
    double total = 0;
    for (double ms : samples) total += ms;
    std::sort(samples.begin(), samples.end());
    std::printf("render %s frames=%zu mean_ms=%.3f p95_ms=%.3f max_ms=%.3f\n", name[scene],
                 samples.size(), total / samples.size(), samples[size_t(samples.size() * .95)], samples.back());
  }
  return 0;
}

int Game::DumpShots() {
  world_.Init(20261027);  // Stable framing, terrain and villagers for visual comparisons.
  std::filesystem::path dir = std::filesystem::current_path();
  if (!std::filesystem::exists(dir / "CMakeLists.txt") &&
      std::filesystem::exists(dir.parent_path() / "CMakeLists.txt")) {
    dir = dir.parent_path();
  }
  dir /= "shots";
  std::error_code ec;
  std::filesystem::create_directories(dir, ec);

  const TideInfo highT = ComputeTide(Clock{1, 1, 6 * 60.f}, Weather::Clear);
  const float lowMin = 6 * 60.f + highT.minutesToNextLow;

  struct Shot {
    const char* name;
    float minute;
    Weather weather;
    Vec2 at;
  };
  const Shot shots[] = {
      {"high_tide", 6 * 60.f, Weather::Clear, {248, 236}},
      {"low_tide", lowMin, Weather::Clear, {248, 148}},
      {"dawn", 6 * 60.f + 20.f, Weather::Clear, {200, 236}},
      {"dusk", 18 * 60.f + 30.f, Weather::Clear, {200, 236}},
      {"clear", 12 * 60.f, Weather::Clear, {200, 236}},
      {"rain", 12 * 60.f, Weather::Rain, {200, 236}},
      {"night", 21 * 60.f, Weather::Clear, {200, 236}},
  };

  auto capture = [&](const char* name) -> bool {
    const auto full = (dir / (std::string(name) + ".png")).string();
    const auto px = (dir / (std::string(name) + "_px.png")).string();
    Image screen = LoadImageFromScreen();
    const bool a = ExportImage(screen, full.c_str());
    UnloadImage(screen);
    Image pix = LoadImageFromTexture(rend_.scene.texture);
    ImageFlipVertical(&pix);
    const bool b = ExportImage(pix, px.c_str());
    UnloadImage(pix);
    std::printf("%s  %s\n", name, (a && b) ? "ok" : "fail");
    return a && b;
  };

  const int wantBase = int(sizeof(shots) / sizeof(shots[0]));
  int ok = 0;
  for (const auto& s : shots) {
    world_.PoseForShot(s.minute, s.weather, s.at);
    for (int i = 0; i < 3; ++i) {
      BeginDrawing();
      ClearBackground(Color{0, 0, 0, 255});
      rend_.DrawWorld(world_, 99.f);
      rend_.Present();
      EndDrawing();
    }
    if (capture(s.name)) ++ok;
  }

  world_.PoseForShot(12 * 60.f, Weather::Clear, FarmCellPos(2, 2, world_.layoutId));
  world_.stamina = 28.f;
  world_.farm[0].tilled = true;
  world_.farm[1].tilled = true;
  world_.farm[1].watered = true;
  world_.farm[1].crop = CropId::Greens;
  world_.farm[1].stage = 2;
  world_.farm[2].tilled = true;
  world_.farm[2].crop = CropId::Greens;
  world_.farm[2].stage = 3;
  world_.npcs[0].relation = 85;
  panel_ = Panel::None;
  for (int i = 0; i < 3; ++i) {
    BeginDrawing();
    ClearBackground(Color{0, 0, 0, 255});
    rend_.DrawWorld(world_, 99.f);
    rend_.OverlayBegin();
    DrawHud();
    DrawNotice();
    rend_.OverlayPresent();
    EndDrawing();
  }
  if (capture("stamina")) ++ok;
  if (capture("farm")) ++ok;

  const int previewIndex = 4 * kFarmCols + 4;
  world_.farm[previewIndex].tilled = true;
  world_.farm[previewIndex].sprinkler = false;
  world_.inv[0] = {ItemId::SprinklerBest, 1, world_.AbsDay()};
  world_.hotbarSel = 0;
  world_.player = FarmCellPos(4, 4, world_.layoutId);
  for (int i = 0; i < 3; ++i) {
    BeginDrawing();
    ClearBackground(Color{0, 0, 0, 255});
    rend_.DrawWorld(world_, 99.f);
    rend_.OverlayBegin();
    DrawHud();
    DrawNotice();
    rend_.OverlayPresent();
    EndDrawing();
  }
  if (capture("sprinkler_preview")) ++ok;

  OpenDialog(NpcId::Chen);
  for (int i = 0; i < 3; ++i) {
    BeginDrawing();
    ClearBackground(Color{0, 0, 0, 255});
    rend_.DrawWorld(world_, 99.f);
    rend_.OverlayBegin();
    DrawHud();
    DrawPanels();
    DrawNotice();
    rend_.OverlayPresent();
    EndDrawing();
  }
  if (capture("hearts")) ++ok;

  panel_ = Panel::Quest;
  questSel_ = 0;
  world_.PoseForShot(10 * 60.f, Weather::Clear, QuestBoardPlace(world_.layoutId).pos);
  for (int i = 0; i < 3; ++i) {
    BeginDrawing();
    ClearBackground(Color{0, 0, 0, 255});
    rend_.DrawWorld(world_, 99.f);
    rend_.OverlayBegin();
    DrawHud();
    DrawPanels();
    DrawNotice();
    rend_.OverlayPresent();
    EndDrawing();
  }
  if (capture("quests")) ++ok;
  panel_ = Panel::None;

  world_.EnterScene(Scene::Home);
  for (int i = 0; i < 3; ++i) {
    BeginDrawing();
    ClearBackground(Color{0, 0, 0, 255});
    rend_.DrawWorld(world_, 99.f);
    rend_.OverlayBegin();
    DrawHud();
    DrawNotice();
    rend_.OverlayPresent();
    EndDrawing();
  }
  if (capture("interior")) ++ok;

  world_.ExitInterior();
  world_.hotbarSel = 2;
  world_.PoseForShot(12 * 60.f, Weather::Clear, {72, 248});
  for (int i = 0; i < 3; ++i) {
    BeginDrawing();
    ClearBackground(Color{0, 0, 0, 255});
    rend_.DrawWorld(world_, 99.f);
    rend_.OverlayBegin();
    DrawHud();
    DrawNotice();
    rend_.OverlayPresent();
    EndDrawing();
  }
  if (capture("hotbar")) ++ok;

  world_.PoseForShot(12 * 60.f, Weather::Clear, ShippingBinPlace(world_.layoutId).pos);
  world_.inv[0] = {ItemId::Clam, 4, world_.AbsDay()};
  world_.hotbarSel = 0;
  for (int i = 0; i < 3; ++i) {
    BeginDrawing();
    ClearBackground(Color{0, 0, 0, 255});
    rend_.DrawWorld(world_, 99.f);
    rend_.OverlayBegin();
    DrawHud();
    DrawNotice();
    rend_.OverlayPresent();
    EndDrawing();
  }
  if (capture("shipping")) ++ok;

  world_.clock.day = 71;
  world_.PoseForShot(18 * 60.f + 20.f, Weather::Clear, FestivalStallPlace(world_.layoutId).pos);
  for (int i = 0; i < 3; ++i) {
    BeginDrawing();
    ClearBackground(Color{0, 0, 0, 255});
    rend_.DrawWorld(world_, 99.f);
    rend_.OverlayBegin();
    DrawHud();
    DrawNotice();
    rend_.OverlayPresent();
    EndDrawing();
  }
  if (capture("festival")) ++ok;

  const char* walks[] = {"walk_south", "walk_west", "walk_east", "walk_north"};
  const float facings[] = {1.5708f, 3.1416f, 0.f, -1.5708f};
  for (int d = 0; d < 4; ++d) {
    world_.PoseForShot(12 * 60.f, Weather::Clear, {200.f, 236.f});
    world_.moving = true;
    world_.facing = facings[d];
    for (int i = 0; i < 3; ++i) {
      BeginDrawing();
      ClearBackground(Color{0, 0, 0, 255});
      rend_.DrawWorld(world_, 0.15f);
      rend_.Present();
      EndDrawing();
    }
    if (capture(walks[d])) ++ok;
  }
  world_.moving = false;

  world_.mineFloor = 4;
  world_.GenerateMineFloor();
  world_.EnterScene(Scene::Mine);
  world_.hp = 44.f;
  world_.stamina = 62.f;
  for (int i = 0; i < 3; ++i) {
    BeginDrawing();
    ClearBackground(Color{0, 0, 0, 255});
    rend_.DrawWorld(world_, 99.f);
    rend_.OverlayBegin();
    DrawHud();
    DrawNotice();
    rend_.OverlayPresent();
    EndDrawing();
  }
  if (capture("mine")) ++ok;
  world_.rings[0] = ItemId::RingGlow;
  for (int i = 0; i < 3; ++i) {
    BeginDrawing();
    ClearBackground(Color{0, 0, 0, 255});
    rend_.DrawWorld(world_, 99.f);
    rend_.OverlayBegin();
    DrawHud();
    DrawNotice();
    rend_.OverlayPresent();
    EndDrawing();
  }
  if (capture("combat")) ++ok;
  world_.rings[0] = ItemId::None;

  world_.ExitInterior();
  world_.EnterScene(Scene::Coop);
  for (int i = 0; i < 3; ++i) {
    BeginDrawing();
    ClearBackground(Color{0, 0, 0, 255});
    rend_.DrawWorld(world_, 99.f);
    rend_.OverlayBegin();
    DrawHud();
    DrawNotice();
    rend_.OverlayPresent();
    EndDrawing();
  }
  if (capture("animals")) ++ok;

  world_.ExitInterior();
  world_.skillXp[(int)SkillId::Farming] = 1400;
  world_.skillXp[(int)SkillId::Mining] = 600;
  world_.skillXp[(int)SkillId::Fishing] = 300;
  for (int i = 0; i < 3; ++i) {
    BeginDrawing();
    ClearBackground(Color{0, 0, 0, 255});
    DrawPause();
    EndDrawing();
  }
  if (capture("skills")) ++ok;

  for (int i = 0; i < 7; ++i)
    world_.museum[world_.museumN++] =
        static_cast<ItemId>(static_cast<int>(ItemId::ArtFirst) + i);
  for (int i = 0; i < 5; ++i)
    world_.museum[world_.museumN++] =
        static_cast<ItemId>(static_cast<int>(ItemId::MinFirst) + i);
  world_.achBits |= (1ull << 4) | (1ull << 11) | (1ull << 20);
  for (int i = 0; i < 4; ++i) world_.lostBooks[i] = 1;
  for (int i = 0; i < 6; ++i) world_.secretNotes[i] = 1;
  int journalN = 0;
  JournalPages(&journalN);
  journalPage_ = journalN;
  collectionScroll_ = 0;
  panel_ = Panel::Journal;
  for (int i = 0; i < 3; ++i) {
    BeginDrawing();
    ClearBackground(Color{0, 0, 0, 255});
    rend_.DrawWorld(world_, 99.f);
    rend_.OverlayBegin();
    DrawHud();
    DrawPanels();
    DrawNotice();
    rend_.OverlayPresent();
    EndDrawing();
  }
  if (capture("collection")) ++ok;
  panel_ = Panel::None;

  world_.EnterScene(Scene::Hall);
  world_.player = InteriorBundle().pos;
  for (int i = 0; i < 3; ++i) {
    BeginDrawing();
    ClearBackground(Color{0, 0, 0, 255});
    rend_.DrawWorld(world_, 99.f);
    rend_.OverlayBegin();
    DrawHud();
    DrawNotice();
    rend_.OverlayPresent();
    EndDrawing();
  }
  if (capture("bundles")) ++ok;

  world_.ExitInterior();
  world_.PoseForShot(10 * 60.f, Weather::Clear, FishSpotPlace(world_.layoutId).pos);
  world_.fishGameId = 0;
  world_.fishGameBar = 0.44f;
  world_.fishPos = 0.53f;
  world_.fishGameProg = 0.68f;
  for (int i = 0; i < 3; ++i) {
    BeginDrawing();
    ClearBackground(Color{0, 0, 0, 255});
    rend_.DrawWorld(world_, 99.f);
    rend_.OverlayBegin();
    DrawHud();
    DrawNotice();
    rend_.OverlayPresent();
    EndDrawing();
  }
  if (capture("fishing")) ++ok;
  world_.fishGameId = -1;

  world_.ExitInterior();
  SetFlag(world_.flags, Flag::HasHutch);
  world_.EnterScene(Scene::Hutch);
  for (int i = 0; i < 3; ++i) {
    BeginDrawing();
    ClearBackground(Color{0, 0, 0, 255});
    rend_.DrawWorld(world_, 99.f);
    rend_.OverlayBegin();
    DrawHud();
    DrawNotice();
    rend_.OverlayPresent();
    EndDrawing();
  }
  if (capture("hutch")) ++ok;

  world_.houseLevel = 3;
  SetFlag(world_.flags, Flag::House3);
  world_.EnterScene(Scene::Cellar);
  for (int i = 0; i < 3; ++i) {
    BeginDrawing();
    ClearBackground(Color{0, 0, 0, 255});
    rend_.DrawWorld(world_, 99.f);
    rend_.OverlayBegin();
    DrawHud();
    DrawNotice();
    rend_.OverlayPresent();
    EndDrawing();
  }
  if (capture("cellar")) ++ok;

  world_.ExitInterior();
  world_.skillXp[(int)SkillId::Farming] = 1400;
  panel_ = Panel::Profession;
  for (int i = 0; i < 3; ++i) {
    BeginDrawing();
    ClearBackground(Color{0, 0, 0, 255});
    rend_.DrawWorld(world_, 99.f);
    rend_.OverlayBegin();
    DrawHud();
    DrawPanels();
    DrawNotice();
    rend_.OverlayPresent();
    EndDrawing();
  }
  if (capture("profession")) ++ok;
  panel_ = Panel::None;

  struct LandmarkShot { const char* name; Scene scene; Vec2 pos; };
  const LandmarkShot landmarks[] = {
      {"river_bank", Scene::Overworld, {100, 180}},
      {"lake_bank", Scene::Overworld, {240, 304}},
      {"sewer_entrance", Scene::Overworld, {208, 320}},
      {"wood_pile", Scene::Carpenter, InteriorWoodPile().pos},
      {"room_home", Scene::Home, {80,72}},
      {"room_shop", Scene::Shop, {80,72}},
      {"room_hall", Scene::Hall, {80,72}},
      {"room_museum", Scene::Museum, {80,72}},
      {"room_saloon", Scene::Saloon, {80,72}},
      {"room_smith", Scene::Smith, {80,72}},
      {"room_cinema", Scene::Movie, {80,72}},
      {"room_wizard", Scene::Wizard, {80,72}},
      {"room_joja", Scene::Joja, {80,72}},
      {"island_gate", Scene::Island, {80,82}},
      {"sewer_pool", Scene::Sewer, {112, 72}},
      {"desert_pool", Scene::Desert, {80, 50}},
  };
  for (const auto& shot : landmarks) {
    world_.PoseForShot(12 * 60.f, Weather::Clear, shot.pos);
    world_.EnterScene(shot.scene);
    world_.player = shot.pos;
    for (int i = 0; i < 3; ++i) {
      BeginDrawing();
      ClearBackground(Color{0, 0, 0, 255});
      rend_.DrawWorld(world_, 0.1f);
      rend_.OverlayBegin();
      DrawHud();
      DrawNotice();
      rend_.OverlayPresent();
      EndDrawing();
    }
    if (capture(shot.name)) ++ok;
  }

  const Shot coastalShots[] = {
      {"coastal_clear", 12 * 60.f, Weather::Clear, {200, 236}},
      {"coastal_dusk", 18 * 60.f + 30, Weather::Clear, {200, 236}},
      {"coastal_rain", 12 * 60.f, Weather::Rain, {200, 236}},
      {"coastal_night", 21 * 60.f, Weather::Clear, {200, 236}},
      {"coastal_forecast", 12 * 60.f, Weather::Clear, {200, 236}},
      {"coastal_occlusion", 12 * 60.f, Weather::Clear, {154, 217}},
      {"coastal_rain_night", 21 * 60.f, Weather::Rain, {200, 236}},
      {"village_east", 12 * 60.f, Weather::Clear, {450, 248}},
      {"farmyard", 12 * 60.f, Weather::Clear, {140, 276}},
      {"village_civic", 12 * 60.f, Weather::Clear, {330,242}},
      {"village_south", 12 * 60.f, Weather::Clear, {280,300}},
      {"village_gates", 12 * 60.f, Weather::Clear, {540,250}},
      {"coastal_long_notice", 12 * 60.f, Weather::Clear, {200, 236}},
  };
  world_ = World{};
  world_.Init(20261027);
  SetFlag(world_.flags, Flag::ChenToldTide);
  panel_ = Panel::None;
  hintAge_ = 60;
  notice_.clear();
  for (const auto& shot : coastalShots) {
    world_.PoseForShot(shot.minute, shot.weather, shot.at);
    tideForecastOpen_ = std::strcmp(shot.name, "coastal_forecast") == 0;
    if (std::strcmp(shot.name, "coastal_long_notice") == 0) {
      notice_ = "做成了：温一壶米酒。没有失败，只有更好。做成了：粗茶。没有失败，只有更好。做成了：清蒸蟹。没有失败，只有更好。";
      noticeAge_ = 1;
      world_.Discover(notice_);
      if (!world_.toasts.empty()) world_.toasts.back().age = 1;
    }
    // Present both buffers before reading the screen (macOS swaps asynchronously).
    for (int frame = 0; frame < 3; ++frame) {
      rend_.time = 10;
      BeginDrawing();
      ClearBackground(BLACK);
      rend_.DrawWorld(world_, 0);
      rend_.OverlayBegin();
      DrawHud();
      DrawNotice();
      rend_.OverlayPresent();
      EndDrawing();
    }
    if (capture(shot.name)) ++ok;
  }
  tideForecastOpen_ = false;
  notice_.clear(); world_.toasts.clear();
  world_.EnterScene(Scene::Home);
  const auto savedInv=world_.inv;
  const ItemId samples[] = {ItemId::Clam,ItemId::Fish,ItemId::SeedGreens,ItemId::Plank,
                            ItemId::RiceWine,ItemId::ForeignShell};
  for (int mode=0; mode<3; ++mode) {
    world_.inv=savedInv;
    if (mode==1) for (int i=0;i<kInvSlots;++i)
      world_.inv[i]={samples[i%6],i==23?999:12+i,world_.AbsDay()-3,static_cast<uint8_t>(i%4)};
    if (mode==2) for (auto& item:world_.inv) item=InvSlot{};
    panel_=Panel::Bag; bagSel_=mode==1?23:0;
    for(int frame=0;frame<3;++frame) {
      BeginDrawing(); ClearBackground(BLACK); rend_.DrawWorld(world_,0);
      rend_.OverlayBegin(); DrawHud(); DrawPanels(); DrawNotice(); rend_.OverlayPresent(); EndDrawing();
    }
    if(capture(mode==0?"bag_default":mode==1?"bag_full":"bag_empty")) ++ok;
    if (mode == 0) {
      Note("已经放到手边了。"); noticeAge_ = 1.f;
      for (int frame=0; frame<3; ++frame) {
        BeginDrawing(); ClearBackground(BLACK); rend_.DrawWorld(world_,0);
        rend_.OverlayBegin(); DrawHud(); DrawPanels(); DrawNotice();
        rend_.OverlayPresent(); EndDrawing();
      }
      if (capture("bag_notice")) ++ok;
      notice_.clear();
    }
  }
  world_.inv=savedInv; bagSel_=0;
  for (int size=0;size<2;++size) {
    SetWindowSize(size==0?960:1920,size==0?540:1080);
    for(int frame=0;frame<3;++frame) {
      BeginDrawing(); ClearBackground(BLACK); rend_.DrawWorld(world_,0);
      rend_.OverlayBegin(); DrawHud(); DrawPanels(); DrawNotice(); rend_.OverlayPresent(); EndDrawing();
    }
    if(capture(size==0?"bag_960":"bag_1920")) ++ok;
  }
  SetWindowSize(kScreenW,kScreenH); panel_=Panel::None;
  const int want = wantBase + 29 + int(sizeof(landmarks) / sizeof(landmarks[0])) +
                   int(sizeof(coastalShots) / sizeof(coastalShots[0]));
  std::printf("shots dir %s  %d/%d\n", dir.string().c_str(), ok, want);
  return ok == want ? 0 : 1;
}

Vec2 Game::PixelToWorld(Vector2 px) const {
  const Vector2 w = GetScreenToWorld2D(px, PlayCam(world_));
  return {w.x, w.y};
}

void Game::SleepToDawn() {
  std::string msg;
  if (world_.TrySleep(0, &msg)) {
    panel_ = Panel::None;
    route_.clear();
    Note(msg.empty() ? "天亮了。" : msg);
    return;
  }
  AutoSleepDawn(world_);
  panel_ = Panel::None;
  route_.clear();
  Note("天亮了。");
}

void Game::SleepToLow() {
  std::string msg;
  if (world_.TrySleep(1, &msg)) {
    panel_ = Panel::None;
    route_.clear();
    Note(msg.empty() ? "醒来时，潮水正在往外走。" : msg);
    return;
  }
  AutoSleepLow(world_);
  panel_ = Panel::None;
  route_.clear();
  Note(world_.tide.typhoonSurge ? "醒来了。台风还在，先留在岸上。" : "醒来时，潮水正在往外走。");
}

Interactable Game::RefreshHudQuery() {
  const Interactable it = world_.Query(world_.player);
  hudIt_ = it;
  hudItPos_ = world_.player;
  hudItScene_ = world_.scene;
  hudItPanel_ = panel_;
  hudItFrame_ = hudFrameCounter_;
  hudFlatsWalkable_ = world_.tide.flatsWalkable;
  hudTideDay_ = world_.clock.day;
  hudFlags_ = world_.flags;
  hudDriftN_ = (int)world_.drift.size();
  hudBubbleN_ = (int)world_.bubbles.size();
  hudHasBoat_ = world_.hasBoat;
  hudInBoat_ = world_.inBoat;
  return it;
}

void Game::DoInteract() {
  const auto it = RefreshHudQuery();
  if (it.kind == InteractKind::None) {
    if (!autoOn_) Note(world_.tide.flatsWalkable ? "四下无人。" : TideHint(world_.tide));
    return;
  }
  if (autoOn_) {
    std::string log;
    const std::string result = AutoAct(world_, autoMem_, it, autoWhy_, nullptr, &log);
    if (!log.empty()) Note(log);
    else if (!result.empty() && result != "talk" && result != "sleep" && result != "cook" &&
             result != "quests" && result != "journal" && result != "craft") Note(result);
    hudItFrame_ = -10000;
    return;
  }
  if (it.kind == InteractKind::FishSpot) {
    const auto result = world_.TryBeginFishing(it.index);
    Note(result.message);
    hudItFrame_ = -10000;
    return;
  }
  if (it.kind == InteractKind::MineMob && world_.mineAttackCooldown > 0.f) {
    Note("还在收势。像潮退一样，急不得。");
    return;
  }
  std::string speaker;
  const std::string r = world_.Act(it, &speaker);
  if (IsDoorInteract(it.kind))
    rend_.PlayDoor();
  else if (it.kind == InteractKind::Farm || it.kind == InteractKind::MineRock)
    rend_.PlayTill();
  else if (it.kind == InteractKind::FestivalStall || it.kind == InteractKind::ShopCounter ||
           it.kind == InteractKind::TravelCart || it.kind == InteractKind::SaloonBar)
    rend_.PlayFest();
  else if (it.kind == InteractKind::Rock || it.kind == InteractKind::Bubble ||
           it.kind == InteractKind::Drift || it.kind == InteractKind::Plot ||
           it.kind == InteractKind::ShippingBin || it.kind == InteractKind::Animal ||
           it.kind == InteractKind::FishSpot)
    rend_.PlayPickup();
  if (r == "talk" && it.index >= 0 && it.index < (int)world_.npcs.size())
    OpenDialog(world_.npcs[it.index].id);
  else if (r == "sleep") panel_ = Panel::Sleep;
  else if (r == "cook") panel_ = Panel::Cook;
  else if (r == "craft") { panel_ = Panel::Craft; craftSel_ = 0; }
  else if (r == "journal") panel_ = Panel::Journal;
  else if (r == "quests") panel_ = Panel::Quest;
  else if (r == "elevator") { panel_ = Panel::Elevator; elevatorSel_ = 0; }
  else if (!r.empty()) Note(r);
  hudItFrame_ = -10000;
}

bool Game::GoTo(Vec2 goal, bool act, const char* why) {
  world_.sitting = false;
  routeGoal_ = goal;
  routeAct_ = act;
  routeI_ = 0;
  stuckT_ = 0;
  stuckAt_ = world_.player;
  if (why && why[0]) autoWhy_ = why;
  route_ = FindPath(world_, world_.player, goal, act ? 10.f : 5.f);
  if (route_.empty()) {
    if (Dist(world_.player, goal) <= (act ? 14.f : 8.f)) {
      if (act) DoInteract();
      return true;
    }
    if (!autoOn_) Note("走不过去。");
    return false;
  }
  return true;
}

void Game::FollowRoute(float dt) {
  if (routeI_ >= (int)route_.size()) {
    const bool act = routeAct_;
    route_.clear();
    routeI_ = 0;
    routeAct_ = false;
    world_.moving = false;
    if (act) DoInteract();
    return;
  }
  const Vec2 t = route_[static_cast<size_t>(routeI_)];
  if (!world_.CanWalk(t) && Dist(world_.player, t) > 6.f) {
    if (!GoTo(routeGoal_, routeAct_, autoWhy_)) route_.clear();
    return;
  }
  const float d = Dist(world_.player, t);
  if (d < 3.2f) {
    routeI_++;
    return;
  }
  const Vec2 dir = (t - world_.player).Norm();
  if (!MoveWithSlide(world_, world_.player, dir, dt, true)) {
    routeI_++;
    return;
  }
  world_.facing = std::atan2(dir.y, dir.x);
  world_.moving = true;
  if (Dist(world_.player, stuckAt_) < 0.6f) {
    stuckT_ += dt;
    if (stuckT_ > 1.6f) {
      stuckT_ = 0;
      if (!GoTo(routeGoal_, routeAct_, autoWhy_)) route_.clear();
    }
  } else {
    stuckT_ = 0;
    stuckAt_ = world_.player;
  }
}

void Game::AutoPanels(float dt) {
  autoPanelT_ += dt;
  if (panel_ == Panel::Dialog) {
    if (autoPanelT_ < 0.42f) return;
    autoPanelT_ = 0;
    if (autoMem_.giftDay != world_.AbsDay()) {
      ItemId gift = PreferredGift(dialogNpc_);
      if (gift == ItemId::None || AutoFreeCount(world_, gift) <= 0) gift = ItemId::None;
      if (gift != ItemId::None) {
        AutoSelectHotbar(world_, gift);
        std::vector<Line> g;
        if (world_.TryGift(dialogNpc_, &g)) {
          dialog_ = g;
          dialogI_ = 0;
          autoMem_.giftDay = world_.AbsDay();
          return;
        }
      }
    }
    dialogI_++;
    if (dialogI_ >= (int)dialog_.size()) panel_ = Panel::None;
    return;
  }
  if (panel_ == Panel::Cook) {
    if (autoPanelT_ < 0.2f) return;
    autoPanelT_ = 0;
    std::string m;
    AutoInstant(world_, autoMem_, &m);
    if (!m.empty()) Note(m);
    panel_ = Panel::None;
    return;
  }
  if (panel_ == Panel::Craft) {
    if (autoPanelT_ < 0.2f) return;
    autoPanelT_ = 0;
    int n = 0;
    CraftRecipes(&n);
    bool crafted = false;
    for (int i = 0; i < n; ++i) {
      std::string m;
      if (world_.TryCraftIndex(i, &m)) {
        Note(m);
        crafted = true;
        break;
      }
    }
    if (!crafted) panel_ = Panel::None;
    return;
  }
  if (panel_ == Panel::Quest) {
    if (autoPanelT_ < 0.15f) return;
    autoPanelT_ = 0;
    std::string m;
    bool work = false;
    for (int i = 0; i < (int)world_.quests.size(); ++i) {
      auto& q = world_.quests[i];
      if (q.kind == QuestKind::None) continue;
      if (!q.accepted) {
        if (world_.TryAcceptQuest(i, &m)) {
          Note(m);
          work = true;
          break;
        }
      } else if (!q.completed && q.item != ItemId::None && world_.CountItem(q.item) >= std::max(1, q.qty)) {
        if (world_.TryTurnInQuest(i, &m)) {
          Note(m);
          work = true;
          break;
        }
      }
    }
    if (!work) panel_ = Panel::None;
    return;
  }
  if (panel_ == Panel::Sleep) {
    if (autoPanelT_ < 0.28f) return;
    autoPanelT_ = 0;
    if (autoMem_.sleepFest && world_.clock.minute < 16 * 60) {
      world_.AdvanceTo(16 * 60 + 5.f, 0);
      world_.sitting = false;
      panel_ = Panel::None;
      route_.clear();
    } else if (autoMem_.sleepLow) {
      SleepToLow();
    } else {
      SleepToDawn();
    }
    autoMem_.sleepLow = false;
    autoMem_.sleepFest = false;
    return;
  }
  if (panel_ == Panel::Profession) {
    bool ten = false;
    const int i = world_.PendingProfession(&ten);
    if (i >= 0) {
      std::string m;
      world_.TryChooseProfession(static_cast<SkillId>(i), ten, 1, &m);
      Note(m);
    }
    if (world_.PendingProfession(nullptr) < 0) panel_ = Panel::None;
    return;
  }
  if (panel_ == Panel::Elevator) {
    if (autoPanelT_ < 0.2f) return;
    autoPanelT_ = 0;
    panel_ = Panel::None;
    return;
  }
  // Manual inventory/journal panels pause automation until the player closes them.
}

void Game::AutoThink() {
  std::string msg;
  AutoInstant(world_, autoMem_, &msg);
  if (!msg.empty()) Note(msg);
  AutoGoal g = AutoDecide(world_, autoMem_);
  autoWhy_ = (g.why && g.why[0]) ? g.why : autoMem_.why;
  if (g.op == AutoOp::Idle) return;

  // 防止重复交互：如果已经在执行路径或已到达目标，不要重复GoTo
  if (!route_.empty()) return;  // 正在走路，不要打断

  GoTo(g.pos, g.act || g.op == AutoOp::GoAct, g.why);
}

}  // namespace tide
