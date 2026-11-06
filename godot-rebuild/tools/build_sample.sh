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
moc_sdk="$(xcrun --sdk macosx --show-sdk-path)"
SDKROOT="$moc_sdk" cmake -S "$moc_root/godot-rebuild" -B "$moc_build" \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_ARCHITECTURES=arm64 -DGODOT_CPP_DIR="$moc_cpp"
cmake --build "$moc_build" -j "${MOC_JOBS:-4}"
