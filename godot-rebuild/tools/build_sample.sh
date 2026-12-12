#!/usr/bin/env bash
set -euo pipefail
moc_root="$(cd "$(dirname "$0")/../.." && pwd)"
moc_cpp="${GODOT_CPP_DIR:-$moc_root/.deps/godot-cpp}"
moc_build="${MOC_BUILD_DIR:-$moc_root/build-godot}"
if [[ ! -f "$moc_cpp/CMakeLists.txt" ]]; then
  mkdir -p "$(dirname "$moc_cpp")"
  git clone --depth 1 --branch godot-4.5-stable https://github.com/godotengine/godot-cpp.git "$moc_cpp"
fi
moc_revision="$(git -C "$moc_cpp" rev-parse HEAD)"
if [[ "$moc_revision" != e83fd0904c13356ed1d4c3d09f8bb9132bdc6b77 ]]; then
  echo "Use the verified godot-cpp godot-4.5-stable revision e83fd0904c13356ed1d4c3d09f8bb9132bdc6b77." >&2
  exit 1
fi
moc_os="$(uname -s)"
case "$moc_os" in
  Darwin)
    moc_sdk="$(xcrun --sdk macosx --show-sdk-path)"
    moc_jobs="${MOC_JOBS:-$(sysctl -n hw.ncpu 2>/dev/null || echo 4)}"
    SDKROOT="$moc_sdk" cmake -S "$moc_root/godot-rebuild" -B "$moc_build" \
      -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_ARCHITECTURES="${MOC_OSX_ARCH:-arm64}" -DGODOT_CPP_DIR="$moc_cpp"
    cmake --build "$moc_build" -j "$moc_jobs"
    moc_bin="$moc_root/godot-rebuild/project/bin/libtide_game.dylib"
    ;;
  Linux)
    moc_jobs="${MOC_JOBS:-$(nproc 2>/dev/null || echo 4)}"
    cmake_gen=()
    if [[ ! -f "$moc_build/CMakeCache.txt" ]] && command -v ninja >/dev/null 2>&1; then
      cmake_gen=(-G Ninja)
    fi
    cmake -S "$moc_root/godot-rebuild" -B "$moc_build" ${cmake_gen[@]+"${cmake_gen[@]}"} \
      -DCMAKE_BUILD_TYPE=Release -DGODOT_CPP_DIR="$moc_cpp" \
      -DCMAKE_SHARED_LINKER_FLAGS="-Wl,-Bsymbolic -Wl,--exclude-libs,ALL"
    cmake --build "$moc_build" -j "$moc_jobs"
    moc_bin="$moc_root/godot-rebuild/project/bin/libtide_game.so"
    ;;
  *)
    echo "Unsupported OS for build_sample.sh: $moc_os" >&2
    exit 1
    ;;
esac
if [[ ! -f "$moc_bin" ]]; then
  echo "Expected GDExtension binary was not produced: $moc_bin" >&2
  exit 1
fi
