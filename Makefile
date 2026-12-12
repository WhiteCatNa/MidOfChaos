CXX      ?= c++
PYTHON   ?= python3
UNAME_S  ?= $(shell uname -s)
CXXFLAGS ?= -std=c++17 -O2 -Wall -Wextra -I src
RAYLIB_CFLAGS = $(shell pkg-config --cflags raylib)
RAYLIB_LIBS   = $(shell pkg-config --libs raylib)

ifeq ($(UNAME_S),Darwin)
  SDKROOT ?= $(shell xcrun --sdk macosx --show-sdk-path)
  CXXFLAGS += -isysroot $(SDKROOT)
  RAYLIB_LIBS += -framework OpenGL -framework Cocoa -framework IOKit -framework CoreAudio -framework CoreVideo
endif

SIM_SRC := src/Sim.cpp src/Geometry.cpp src/LayoutMigration.cpp \
	 src/Content.cpp src/World.cpp src/WorldPlay.cpp \
	 src/Catalog.cpp src/Play.cpp src/Path.cpp src/Auto.cpp
APP_SRC := src/main.cpp src/Game.cpp src/Render.cpp $(SIM_SRC)
APP_OBJ := $(APP_SRC:.cpp=.o)
TEST_BINS := test_sim test_play test_stress test_playbook test_auto test_catalog \
	 test_complete test_autoflow test_regressions

.PHONY: all test assets run clean debug

all: intertidal

intertidal: $(APP_OBJ)
	$(CXX) $(CXXFLAGS) -o $@ $(APP_OBJ) $(RAYLIB_LIBS)

src/%.o: src/%.cpp
	$(CXX) $(CXXFLAGS) $(RAYLIB_CFLAGS) -c -o $@ $<

$(TEST_BINS): %: tests/%.cpp $(SIM_SRC)
	$(CXX) $(CXXFLAGS) -I tests -o $@ $< $(SIM_SRC)

test: $(TEST_BINS)
	@set -e; for t in $(TEST_BINS); do echo "== $$t =="; ./$$t; done
	$(PYTHON) tests/check_assets.py --root .
	$(PYTHON) tools/check_art.py
	$(PYTHON) tools/gen_glyphs.py --check

assets:
	$(PYTHON) tests/check_assets.py --root .
	$(PYTHON) tools/check_art.py

run: intertidal
	./intertidal

debug: CXXFLAGS := $(filter-out -O2,$(CXXFLAGS)) -O0 -g -DDEBUG
debug: clean intertidal

clean:
	rm -f $(APP_OBJ) intertidal $(TEST_BINS)
