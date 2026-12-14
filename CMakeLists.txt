cmake_minimum_required(VERSION 3.16)

# Must be set before project(): Apple clang 16 cannot parse macOS 26 libc++.
if(APPLE AND NOT CMAKE_OSX_SYSROOT)
  execute_process(
    COMMAND xcrun --sdk macosx --show-sdk-path
    OUTPUT_VARIABLE CMAKE_OSX_SYSROOT
    OUTPUT_STRIP_TRAILING_WHITESPACE)
endif()

project(intertidal LANGUAGES CXX)

# Default to Release if user did not specify build type (single-config generators)
if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
  set(CMAKE_BUILD_TYPE Release CACHE STRING "Choose the type of build." FORCE)
  set_property(CACHE CMAKE_BUILD_TYPE PROPERTY STRINGS "Debug" "Release" "RelWithDebInfo" "MinSizeRel")
endif()

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

option(INTERTIDAL_BUILD_APP "Build the raylib desktop application and input test" ON)

if(INTERTIDAL_BUILD_APP)
  if(APPLE AND EXISTS "/opt/homebrew/opt/raylib")
    list(APPEND CMAKE_PREFIX_PATH "/opt/homebrew/opt/raylib")
  endif()

  find_package(raylib REQUIRED)
endif()

# Per-config optimization for non-MSVC:
#   Release / RelWithDebInfo => -O2 + NDEBUG
#   Debug => -O0 -g, no NDEBUG, keeps -Wall -Wextra
if(NOT MSVC)
  if(NOT CMAKE_CXX_FLAGS_RELEASE STREQUAL "-O2 -DNDEBUG")
    set(CMAKE_CXX_FLAGS_RELEASE "-O2 -DNDEBUG" CACHE STRING "Flags for Release" FORCE)
  endif()
  if(NOT CMAKE_CXX_FLAGS_RELWITHDEBINFO STREQUAL "-O2 -g -DNDEBUG")
    set(CMAKE_CXX_FLAGS_RELWITHDEBINFO "-O2 -g -DNDEBUG" CACHE STRING "Flags for RelWithDebInfo" FORCE)
  endif()
  if(NOT CMAKE_CXX_FLAGS_MINSIZEREL STREQUAL "-Os -DNDEBUG")
    set(CMAKE_CXX_FLAGS_MINSIZEREL "-Os -DNDEBUG" CACHE STRING "Flags for MinSizeRel" FORCE)
  endif()
  if(NOT CMAKE_CXX_FLAGS_DEBUG STREQUAL "-O0 -g")
    set(CMAKE_CXX_FLAGS_DEBUG "-O0 -g" CACHE STRING "Flags for Debug" FORCE)
  endif()
  # Guarantee NDEBUG for multi-config generators as well
  add_compile_definitions($<$<CONFIG:Release>:NDEBUG> $<$<CONFIG:RelWithDebInfo>:NDEBUG> $<$<CONFIG:MinSizeRel>:NDEBUG>)
endif()

set(SIM_SOURCES
  src/Sim.cpp
  src/Geometry.cpp
  src/LayoutMigration.cpp
  src/Content.cpp
  src/World.cpp
  src/WorldPlay.cpp
  src/Catalog.cpp
  src/Play.cpp
  src/Path.cpp
  src/Auto.cpp
)

add_library(intertidal_sim STATIC ${SIM_SOURCES})
target_include_directories(intertidal_sim PUBLIC src)
if(MSVC)
  target_compile_options(intertidal_sim PRIVATE /W4)
else()
  target_compile_options(intertidal_sim PRIVATE -Wall -Wextra)
endif()

if(INTERTIDAL_BUILD_APP)
  add_executable(intertidal
    src/main.cpp
    src/Game.cpp
    src/Render.cpp
  )
  target_include_directories(intertidal PRIVATE src)
  target_link_libraries(intertidal PRIVATE intertidal_sim raylib)
  if(MSVC)
    target_compile_options(intertidal PRIVATE /W4)
  else()
    target_compile_options(intertidal PRIVATE -Wall -Wextra)
  endif()

  if(APPLE)
    target_link_libraries(intertidal PRIVATE
      "-framework OpenGL"
      "-framework Cocoa"
      "-framework IOKit"
      "-framework CoreAudio"
      "-framework CoreVideo")
  endif()

  # Re-sync assets on every build (a POST_BUILD step only runs when the binary
  # relinks, so regenerated art would otherwise be stale next to the exe).
  add_custom_target(sync_assets ALL
    COMMAND ${CMAKE_COMMAND} -E copy_directory
            ${CMAKE_SOURCE_DIR}/assets
            ${CMAKE_BINARY_DIR}/assets)
  add_dependencies(intertidal sync_assets)
endif()

enable_testing()

# Geometry catalogue can be validated before the full World/ABI integration.
add_executable(test_geometry tests/test_geometry.cpp src/Geometry.cpp)
target_include_directories(test_geometry PRIVATE src)
if(NOT MSVC)
  target_compile_options(test_geometry PRIVATE -Wall -Wextra)
endif()
add_test(NAME geometry COMMAND test_geometry)
find_package(Python3 COMPONENTS Interpreter REQUIRED)
set(INTERTIDAL_ART_PYTHON "${Python3_EXECUTABLE}")
execute_process(
  COMMAND "${Python3_EXECUTABLE}" -c "import PIL"
  RESULT_VARIABLE _intertidal_pil_rc
  OUTPUT_QUIET ERROR_QUIET)
if(NOT _intertidal_pil_rc EQUAL 0)
  foreach(_py_cand IN ITEMS /usr/local/bin/python3 /opt/homebrew/bin/python3 /usr/bin/python3)
    if(EXISTS "${_py_cand}")
      execute_process(
        COMMAND "${_py_cand}" -c "import PIL"
        RESULT_VARIABLE _cand_pil_rc
        OUTPUT_QUIET ERROR_QUIET)
      if(_cand_pil_rc EQUAL 0)
        set(INTERTIDAL_ART_PYTHON "${_py_cand}")
        break()
      endif()
    endif()
  endforeach()
endif()

function(add_sim_test target test_name source)
  add_executable(${target} ${source})
  target_include_directories(${target} PRIVATE src tests)
  target_link_libraries(${target} PRIVATE intertidal_sim)
  if(MSVC)
    target_compile_options(${target} PRIVATE /W4)
  else()
    target_compile_options(${target} PRIVATE -Wall -Wextra)
  endif()
  add_test(NAME ${test_name} COMMAND ${target})
endfunction()

add_sim_test(test_sim sim tests/test_sim.cpp)
add_sim_test(test_social_heart_gate social_heart_gate tests/test_social_heart_gate.cpp)
add_sim_test(test_fishing_supply fishing_supply tests/test_fishing_supply.cpp)
add_sim_test(test_joint_fish_effect joint_fish_effect tests/test_joint_fish_effect.cpp)
add_sim_test(test_festival_typed festival_typed tests/test_festival_typed.cpp)
add_sim_test(test_play play tests/test_play.cpp)
add_sim_test(test_stress stress tests/test_stress.cpp)
add_sim_test(test_complete complete tests/test_complete.cpp)
add_sim_test(test_autoflow autoflow tests/test_autoflow.cpp)
add_sim_test(test_regressions regressions tests/test_regressions.cpp)
add_sim_test(test_mine_combat mine_combat tests/test_mine_combat.cpp)
add_sim_test(test_mine_save mine_save tests/test_mine_save.cpp)
add_sim_test(test_playbook playbook tests/test_playbook.cpp)
add_sim_test(test_auto auto tests/test_auto.cpp)
add_sim_test(test_catalog catalog tests/test_catalog.cpp)
add_sim_test(test_sleep_preview sleep_preview tests/test_sleep_preview.cpp)
add_sim_test(test_sleep_shipping sleep_shipping tests/test_sleep_shipping.cpp)
add_sim_test(test_rock_care rock_care tests/test_rock_care.cpp)
add_sim_test(test_sale_feedback sale_feedback tests/test_sale_feedback.cpp)

# Asset contracts are intentionally checked outside the C++ renderer so a
# missing/transparent atlas cell cannot be hidden by a successful headless boot.
add_test(NAME assets
  COMMAND ${Python3_EXECUTABLE} ${CMAKE_SOURCE_DIR}/tests/check_assets.py
          --root ${CMAKE_SOURCE_DIR})
set_tests_properties(assets PROPERTIES WORKING_DIRECTORY ${CMAKE_SOURCE_DIR})
add_test(NAME art
  COMMAND ${INTERTIDAL_ART_PYTHON} ${CMAKE_SOURCE_DIR}/tools/check_art.py)
set_tests_properties(art PROPERTIES WORKING_DIRECTORY ${CMAKE_SOURCE_DIR})
# Every character in a string literal must be baked into the font atlas.
add_test(NAME glyphs
  COMMAND ${Python3_EXECUTABLE} ${CMAKE_SOURCE_DIR}/tools/gen_glyphs.py --check)

# Input state regressions run the real controller with deterministic input and a
# recording renderer, without opening a graphics context or touching saves.
if(INTERTIDAL_BUILD_APP)
  add_sim_test(test_game_input game_input tests/test_game_input.cpp)
  target_sources(test_game_input PRIVATE src/Game.cpp)
  target_link_libraries(test_game_input PRIVATE $<TARGET_PROPERTY:intertidal,LINK_LIBRARIES>)
  target_compile_definitions(test_game_input PRIVATE
    IsKeyPressed=TestKeyPressed IsKeyDown=TestKeyDown
    IsMouseButtonPressed=TestMousePressed GetTime=TestTime)
endif()

# M3 animal care, save compatibility, and incubation phase regressions.
add_sim_test(test_husbandry husbandry tests/test_husbandry.cpp)
add_sim_test(test_husbandry_save husbandry_save tests/test_husbandry_save.cpp)
add_sim_test(test_incubation_phase incubation_phase tests/test_incubation_phase.cpp)

add_sim_test(test_save11 save11 tests/test_save11.cpp)
add_sim_test(test_sap_timing sap_timing tests/test_sap_timing.cpp)
add_sim_test(test_heart_delivery heart_delivery tests/test_heart_delivery.cpp)
# A fixture emitter is not an additional test or a player-facing debug API.
add_executable(gen_save11_fixtures tests/tools/gen_save11_fixtures.cpp)
target_link_libraries(gen_save11_fixtures PRIVATE intertidal_sim)

add_sim_test(test_sleep_farm sleep_farm tests/test_sleep_farm.cpp)

add_executable(gen_social_player tests/native_social_player_fixtures.cpp)
target_link_libraries(gen_social_player PRIVATE intertidal_sim)
add_executable(gen_social_route tests/native_social_route_fixtures.cpp)
target_link_libraries(gen_social_route PRIVATE intertidal_sim)
add_sim_test(test_pasture pasture tests/test_pasture.cpp)
add_sim_test(test_fishing_session fishing_session tests/test_fishing_session.cpp)
add_sim_test(test_fishing_bait fishing_bait tests/test_fishing_bait.cpp)
add_sim_test(test_bait_craft bait_craft tests/test_bait_craft.cpp)
add_sim_test(test_fishing_prepared fishing_prepared tests/test_fishing_prepared.cpp)
add_sim_test(test_museum_save museum_save tests/test_museum_save.cpp)
add_sim_test(test_museum_donation museum_donation tests/test_museum_donation.cpp)
add_sim_test(test_museum_geode museum_geode tests/test_museum_geode.cpp)
add_sim_test(test_museum_building_bases museum_building_bases tests/test_museum_building_bases.cpp)
add_sim_test(test_lost_book_reading lost_book_reading tests/test_lost_book_reading.cpp)
add_sim_test(test_secret_note_reading secret_note_reading tests/test_secret_note_reading.cpp)
add_sim_test(test_secret_note_actions secret_note_actions tests/test_secret_note_actions.cpp)

add_sim_test(test_coastal_world coastal_world tests/test_coastal_world.cpp)
add_sim_test(test_night_watch night_watch tests/test_night_watch.cpp)
add_sim_test(test_village_walks village_walks godot-rebuild/tests/test_village_walks.cpp)
add_sim_test(test_layout_migration layout_migration tests/test_layout_migration.cpp)
add_sim_test(test_round1_adversarial round1_adversarial tests/test_round1_adversarial.cpp)
add_sim_test(test_round2_adversarial round2_adversarial tests/test_round2_adversarial.cpp)
add_sim_test(test_round3_adversarial round3_adversarial tests/test_round3_adversarial.cpp)
add_sim_test(test_opt30_wave1 opt30_wave1 tests/test_opt30_wave1.cpp)
