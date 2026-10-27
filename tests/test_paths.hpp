#pragma once

#include <atomic>
#include <cstdint>
#include <filesystem>
#include <string>

#if defined(_WIN32)
#include <process.h>
#else
#include <unistd.h>
#endif

namespace tide_test {

inline std::uint64_t ProcessId() {
#if defined(_WIN32)
  return static_cast<std::uint64_t>(_getpid());
#else
  return static_cast<std::uint64_t>(getpid());
#endif
}

// Keep test saves isolated when multiple CTest/seed jobs run concurrently.
inline std::string SavePath(const char* stem) {
  static std::atomic<std::uint64_t> sequence{0};
  const std::uint64_t n = sequence.fetch_add(1, std::memory_order_relaxed);
  std::filesystem::path dir;
  std::error_code ec;
  dir = std::filesystem::temp_directory_path(ec);
  if (ec || dir.empty()) dir = std::filesystem::current_path(ec);
  std::string name = "intertidal_";
  name += stem ? stem : "test";
  name += "_" + std::to_string(ProcessId()) + "_" + std::to_string(n) + ".txt";
  return (dir / name).string();
}

}  // namespace tide_test
