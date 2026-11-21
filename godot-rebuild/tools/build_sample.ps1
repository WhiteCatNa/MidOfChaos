$ErrorActionPreference = 'Continue'

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$mocRoot = (Resolve-Path (Join-Path $scriptDir '..\..')).Path
$mocCpp = if ($env:GODOT_CPP_DIR) { $env:GODOT_CPP_DIR } else { Join-Path $mocRoot '.deps\godot-cpp' }
$mocBuild = if ($env:MOC_BUILD_DIR) { $env:MOC_BUILD_DIR } else { Join-Path $mocRoot 'build-godot' }
$jobs = if ($env:MOC_JOBS) { $env:MOC_JOBS } else { '4' }

$cmakeLists = Join-Path $mocCpp 'CMakeLists.txt'
if (-not (Test-Path $cmakeLists)) {
  $parent = Split-Path -Parent $mocCpp
  if (-not (Test-Path $parent)) {
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
  }
  & git clone --depth 1 --branch godot-4.5-stable https://github.com/godotengine/godot-cpp.git $mocCpp
  if ($LASTEXITCODE -ne 0) {
    throw "Failed to clone godot-cpp (exit code $LASTEXITCODE)"
  }
}

$mocRevision = (& git -C $mocCpp rev-parse HEAD).Trim()
if ($LASTEXITCODE -ne 0 -or $mocRevision -ne 'e83fd0904c13356ed1d4c3d09f8bb9132bdc6b77') {
  [Console]::Error.WriteLine('Use the verified godot-cpp godot-4.5-stable revision e83fd0904c13356ed1d4c3d09f8bb9132bdc6b77.')
  exit 1
}

& cmake -S (Join-Path $mocRoot 'godot-rebuild') -B $mocBuild -G Ninja -DCMAKE_BUILD_TYPE=Release "-DGODOT_CPP_DIR=$mocCpp"
if ($LASTEXITCODE -ne 0) {
  throw "CMake configure failed (exit code $LASTEXITCODE)"
}

& cmake --build $mocBuild -j $jobs
if ($LASTEXITCODE -ne 0) {
  throw "CMake build failed (exit code $LASTEXITCODE)"
}

$dllPath = Join-Path $mocRoot 'godot-rebuild\project\bin\tide_game.dll'
if (-not (Test-Path $dllPath)) {
  throw "Expected GDExtension binary was not created: $dllPath"
}
Write-Output "Built GDExtension: $dllPath"
