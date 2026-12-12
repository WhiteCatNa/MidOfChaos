#include "Game.hpp"

#include <cstring>

int main(int argc, char** argv) {
  const bool shots = argc > 1 && std::strcmp(argv[1], "--shots") == 0;
  const bool benchmark = argc > 1 && std::strcmp(argv[1], "--benchmark") == 0;
  const bool offline = shots || benchmark;
  SetTraceLogLevel(shots ? LOG_INFO : LOG_WARNING);
  SetConfigFlags(benchmark ? 0 : FLAG_VSYNC_HINT | FLAG_WINDOW_RESIZABLE);
  InitWindow(tide::kScreenW, tide::kScreenH, "潮间带");
  SetWindowMinSize(960, 540);
  SetExitKey(KEY_NULL);
  SetTargetFPS(benchmark ? 0 : 60);
  if (!offline) InitAudioDevice();

  tide::Game game;
  if (!game.Init()) {
    if (!offline && IsAudioDeviceReady()) CloseAudioDevice();
    CloseWindow();
    return 1;
  }
  const int rc = shots ? game.DumpShots() : benchmark ? game.BenchmarkRender() : 0;
  if (!offline) game.Run();
  game.Shutdown();
  if (!offline && IsAudioDeviceReady()) CloseAudioDevice();
  CloseWindow();
  return rc;
}
