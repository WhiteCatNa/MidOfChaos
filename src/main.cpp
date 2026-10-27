#include "Game.hpp"

#include <cstring>

int main(int argc, char** argv) {
  const bool shots = argc > 1 && std::strcmp(argv[1], "--shots") == 0;
  SetTraceLogLevel(shots ? LOG_INFO : LOG_WARNING);
  SetConfigFlags(FLAG_VSYNC_HINT);
  InitWindow(tide::kScreenW, tide::kScreenH, "潮间带");
  SetWindowMinSize(960, 540);
  SetExitKey(KEY_NULL);
  SetTargetFPS(60);
  if (!shots) InitAudioDevice();

  tide::Game game;
  if (!game.Init()) {
    if (!shots) CloseAudioDevice();
    CloseWindow();
    return 1;
  }
  const int rc = shots ? game.DumpShots() : 0;
  if (!shots) game.Run();
  game.Shutdown();
  if (!shots) CloseAudioDevice();
  CloseWindow();
  return rc;
}
