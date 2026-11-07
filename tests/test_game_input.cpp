// Exercise the production Update/DrawNotice methods with deterministic input.
// Render is a recording double; no window, audio device or player save is opened.
#include "Game.hpp"
#include <cstdio>
#include <cstring>
#include <memory>
#include <set>
#include <string>

namespace {
std::set<int> pressed, down;
double now = 100;
int failures = 0;
std::string drawnText;
float drawnY = 0;
#define CHECK(c) do { if (!(c)) { std::printf("FAIL line %d: %s\n", __LINE__, #c); ++failures; } } while (0)
}
extern "C" bool TestKeyPressed(int k) { return pressed.count(k) != 0; }
extern "C" bool TestKeyDown(int k) { return down.count(k) != 0; }
extern "C" bool TestMousePressed(int) { return false; }
extern "C" double TestTime() { return now; }

namespace tide {
bool Render::Init() { return true; }
void Render::Shutdown() {}
void Render::DrawWorld(const World&, float, const std::vector<Vec2>*) {}
void Render::OverlayBegin() {}
void Render::OverlayPresent() {}
void Render::Present() {}
void Render::Text(float, float, const char*, float, Color) const {}
void Render::TextEllipsized(float, float y, float, const char* s, float, Color) const {
  drawnText = s; drawnY = y;
}
void Render::TextWrap(float, float, float, const char*, float, Color) const {}
float Render::Measure(const char* s, float size) const { return std::strlen(s) * size / 2; }
void Render::PaperCard(float, float, float, float, float) const {}
void Render::DrawIcon(int, float, float, float, float) const {}
void Render::PlayPickup() {}
void Render::PlayDoor() {}
void Render::PlayTill() {}
void Render::PlayFest() {}

struct GameInputTestAccess {
  static void Run() {
    auto g = std::make_unique<Game>();
    auto reset = [&] {
      g = std::make_unique<Game>(); g->world_.Init(12345);
      g->screen_ = Game::Screen::Play; g->autoThink_ = 100;
      pressed.clear(); down.clear(); now = 100; drawnText.clear();
    };
    auto frame = [&](std::initializer_list<int> keys) {
      pressed = keys; now += .016; g->Update(.016f); pressed.clear();
    };
    reset(); g->autoOn_ = true;
    frame({KEY_TAB});
    const float minute = g->world_.clock.minute;
    for (int i=0; i<60; ++i) frame({});
    CHECK(g->panel_ == Game::Panel::Bag && g->autoOn_);
    CHECK(g->world_.clock.minute == minute);
    g->bagSel_=12; g->world_.hotbarSel=2;
    g->world_.inv[12]={ItemId::Clam,17,3,2}; g->world_.inv[2]={ItemId::Wood,9,1,1};
    frame({KEY_E});
    const auto& a=g->world_.inv[2]; const auto& b=g->world_.inv[12];
    CHECK(a.id==ItemId::Clam && a.count==17 && a.day==3 && a.quality==2);
    CHECK(b.id==ItemId::Wood && b.count==9 && b.day==1 && b.quality==1);
    frame({}); g->DrawNotice();
    CHECK(!drawnText.empty() && drawnText==g->notice_ && drawnY>=338 && drawnY<kPixelH);
    frame({KEY_ESCAPE}); frame({});
    CHECK(g->panel_==Game::Panel::None && g->autoOn_);
    CHECK(g->world_.clock.minute>minute);
    frame({KEY_B}); frame({});
    CHECK(g->panel_==Game::Panel::Journal && g->autoOn_);
    frame({KEY_B}); CHECK(g->panel_==Game::Panel::None);

    reset(); g->world_.coopOn=true; g->world_.coopPos=g->world_.player;
    const float x=g->world_.coopPos.x;
    down={KEY_J}; frame({KEY_J});
    CHECK(g->panel_==Game::Panel::None && g->world_.coopPos.x<x);
    down.clear(); frame({KEY_B}); CHECK(g->panel_==Game::Panel::Journal);
    frame({KEY_J}); CHECK(g->panel_==Game::Panel::Journal);
    frame({KEY_B}); CHECK(g->panel_==Game::Panel::None);
    g->world_.coopOn=false; frame({KEY_J}); CHECK(g->panel_==Game::Panel::Journal);
    frame({KEY_J}); CHECK(g->panel_==Game::Panel::None);

    // The second player acts from coopPos, not the primary player's position.
    reset(); g->world_.scene=Scene::Coop; g->world_.clock.minute=330;
    g->world_.coopAnimals.clear(); Animal chicken; chicken.pos={48,48};
    g->world_.coopAnimals.push_back(chicken); g->world_.coopOn=true;
    g->world_.player={128,72}; g->world_.coopPos={48,48};
    CHECK(g->world_.Query(g->world_.coopPos).kind==InteractKind::Animal);
    frame({KEY_U}); CHECK(g->world_.coopAnimals[0].fed && g->world_.coopAnimals[0].petted);
    reset(); g->world_.scene=Scene::Coop; g->world_.clock.minute=330;
    g->world_.coopAnimals.clear(); g->world_.coopAnimals.push_back(chicken);
    g->world_.coopOn=true; g->world_.player={48,48}; g->world_.coopPos={128,72};
    frame({KEY_U}); CHECK(!g->world_.coopAnimals[0].fed && !g->world_.coopAnimals[0].petted);

    reset(); g->world_.inv[0]={ItemId::Wood,5,1,0}; g->world_.inv[1]={ItemId::Stone,7,1,0};
    g->world_.hotbarSel=0;
    frame({KEY_Z}); frame({KEY_TWO}); frame({KEY_Z});
    CHECK(g->world_.inv[0].count==5 && g->world_.inv[1].count==7);
    frame({KEY_Z}); CHECK(g->world_.inv[1].count==0);
    g->world_.hotbarSel=0; frame({KEY_Z}); now+=2.1; frame({KEY_Z});
    CHECK(g->world_.inv[0].count==5); // Expiry requires a fresh confirmation.
    frame({KEY_TAB}); frame({KEY_ESCAPE}); frame({KEY_Z});
    CHECK(g->world_.inv[0].count==5); // A panel cancels an armed discard.
    for (int field=0;field<4;++field) {
      g->discardSlot_=-1; frame({KEY_Z});
      auto& item=g->world_.inv[0];
      if(field==0) item.id=ItemId::Stone;
      if(field==1) ++item.count;
      if(field==2) ++item.day;
      if(field==3) ++item.quality;
      frame({KEY_Z}); CHECK(item.count>0);
    }
    frame({KEY_Z}); CHECK(g->world_.inv[0].count==0);

    reset();
    for (auto panel : {Game::Panel::Bag, Game::Panel::Cook, Game::Panel::Craft, Game::Panel::Dialog}) {
      g->panel_=panel; g->Note("operation failed"); frame({});
      drawnText.clear(); g->DrawNotice();
      CHECK(drawnText=="operation failed");
    }
    g->panel_=Game::Panel::None; g->noticeAge_=1;
    drawnText.clear(); g->DrawNotice(); CHECK(drawnText=="operation failed" && drawnY==76);
    g->noticeAge_=4.3f; drawnText.clear(); g->DrawNotice(); CHECK(drawnText.empty());
    std::printf("game input regression failures: %d\n", failures);
  }
};
}
int main() { tide::GameInputTestAccess::Run(); return failures ? 1 : 0; }
