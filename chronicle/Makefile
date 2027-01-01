# Chronicle prototype. `make -j8` builds the Linux CLI; `make -j8 mingw` cross-builds the Windows .exe.
# The library is C++20 per SIM_CONTRACT §3.2 (it also compiles as C++17: `make STD=c++17`).
STD      ?= c++20
CXX      ?= g++
MINGW    ?= x86_64-w64-mingw32-g++-posix
CXXFLAGS ?= -O2
WARN      = -Wall -Wextra -Wno-missing-field-initializers
SRC       = $(wildcard src/*.cpp) $(wildcard theme/*.cpp) cli/chronicle_cli.cpp
HDR       = $(wildcard src/*.h) $(wildcard theme/*.h) cli/pool.h
LOBJ      = $(patsubst %.cpp,build/linux/%.o,$(SRC))
WOBJ      = $(patsubst %.cpp,build/mingw/%.o,$(SRC))

all: build/linux/chronicle_cli
mingw: build/mingw/chronicle_cli.exe

build/linux/%.o: %.cpp $(HDR)
	@mkdir -p $(dir $@)
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme -c $< -o $@
build/linux/chronicle_cli: $(LOBJ)
	$(CXX) $(LOBJ) -o $@ -pthread

build/mingw/%.o: %.cpp $(HDR)
	@mkdir -p $(dir $@)
	$(MINGW) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme -c $< -o $@
build/mingw/chronicle_cli.exe: $(WOBJ)
	$(MINGW) $(WOBJ) -o $@ -static -static-libgcc -static-libstdc++

lint:
	@bash tests/lint.sh

clean:
	rm -rf build
cxx17:
	@for f in $(SRC); do $(CXX) -std=c++17 -fsyntax-only $(WARN) -Isrc -Itheme $$f || exit 1; done; echo "c++17: ok"

.PHONY: all mingw lint clean cxx17

# S13: raw RNG output for PractRand (tests/practrand.sh)
build/linux/rng_stream: tools/rng_stream.cpp $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) -O2 $(WARN) -Isrc tools/rng_stream.cpp -o $@
rngstream: build/linux/rng_stream
.PHONY: rngstream

# M4 verifier regression gate (failing-before / passing-after negative controls)
LIB_LOBJ = $(filter-out build/linux/cli/chronicle_cli.o,$(LOBJ))
build/linux/m4_regressions: tests/m4_regressions.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/m4_regressions.cpp $(LIB_LOBJ) -o $@ -pthread
m4_regressions: build/linux/m4_regressions
.PHONY: m4_regressions

# Player directives (P5): validation, effects, hash neutrality, save/load and delta (tests/directives.sh)
build/linux/directives_test: tests/directives_test.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/directives_test.cpp $(LIB_LOBJ) -o $@ -pthread
directives_test: build/linux/directives_test
.PHONY: directives_test

# A ruler's war (cloud U): both hosts, the dawn hold, the meeting, upkeep, the feed rule, terms (tests/war_terms.sh)
build/linux/war_terms_test: tests/war_terms_test.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/war_terms_test.cpp $(LIB_LOBJ) -o $@ -pthread
war_terms_test: build/linux/war_terms_test
.PHONY: war_terms_test

# An heir takes up the road (cloud U): the slot's person is the child, the parent has a record of their own (tests/succeed.sh)
build/linux/succeed_test: tests/succeed_test.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/succeed_test.cpp $(LIB_LOBJ) -o $@ -pthread
succeed_test: build/linux/succeed_test
.PHONY: succeed_test

# A lord plots for a wrong of his own (SIM_CONTRACT 20.22): how many worlds, which wrongs, elsewhere nothing (tests/plot_causes.sh)
build/linux/plot_causes_test: tests/plot_causes_test.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/plot_causes_test.cpp $(LIB_LOBJ) -o $@ -pthread
plot_causes_test: build/linux/plot_causes_test
.PHONY: plot_causes_test

# The instanced battle (OP_P_BATTLE): the hold, the close's numbers, save/load with a held pair, no draw (tests/battle.sh)
build/linux/battle_test: tests/battle_test.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/battle_test.cpp $(LIB_LOBJ) -o $@ -pthread
battle_test: build/linux/battle_test
.PHONY: battle_test

# Live politics cadence (time.live_politics_days etc., staged): neutrality, history, reach, save/load (tests/cadence.sh)
build/linux/cadence_test: tests/cadence_test.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/cadence_test.cpp $(LIB_LOBJ) -o $@ -pthread
cadence_test: build/linux/cadence_test
.PHONY: cadence_test

# Worldgen / Cloud K & L read-only site & poi_events view (tests/world_sites.sh)
build/linux/world_sites_test: tests/world_sites_test.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/world_sites_test.cpp $(LIB_LOBJ) -o $@ -pthread
world_sites_test: build/linux/world_sites_test
.PHONY: world_sites_test

# Tax at the collector (OP_P_TAX): treasury in coin, refusal's unrest and standing, rejections, save/load (tests/tax.sh)
build/linux/tax_test: tests/tax_test.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/tax_test.cpp $(LIB_LOBJ) -o $@ -pthread
tax_test: build/linux/tax_test
.PHONY: tax_test

# A player's place (OP_P_PLACE, §20.19): founding, one household at a time, leaving, levy, raid, help, save/load (tests/places.sh)
build/linux/places_test: tests/places_test.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/places_test.cpp $(LIB_LOBJ) -o $@ -pthread
places_test: build/linux/places_test
.PHONY: places_test

# A player's place over the centuries (OP_P_PLACE, §20.19): durable properties, neighbours, safety, threads, save/delta (tests/places_centuries.sh)
build/linux/places_centuries_test: tests/places_centuries_test.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/places_centuries_test.cpp $(LIB_LOBJ) -o $@ -pthread
places_centuries_test: build/linux/places_centuries_test
.PHONY: places_centuries_test

# Plots against a ruler (OP_P_PLOT, §20.12): standing gates, coup, crushed, betrayed, a nobody's head, rising, save/load (tests/plots.sh)
build/linux/plots_test: tests/plots_test.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/plots_test.cpp $(LIB_LOBJ) -o $@ -pthread
plots_test: build/linux/plots_test
.PHONY: plots_test
# Succession by claim (OP_P_SEAT, §20.13): validation, the named claimant crowned, killed-then-crowned, save/load (tests/claim.sh)
build/linux/claim_test: tests/claim_test.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/claim_test.cpp $(LIB_LOBJ) -o $@ -pthread
claim_test: build/linux/claim_test
.PHONY: claim_test

# Roads up for a small realm (politics.model=living): leagues, momentum, claims by marriage, able rulers, rich towns (tests/rise.sh)
build/linux/rise_test: tests/rise_test.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/rise_test.cpp $(LIB_LOBJ) -o $@ -pthread
rise_test: build/linux/rise_test
.PHONY: rise_test

# Lairs that live, and the guard against a standstill (src/lairs.cpp; tests/lairs.sh)
build/linux/relief_test: tests/relief_test.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/relief_test.cpp $(LIB_LOBJ) -o $@ -pthread
relief_test: build/linux/relief_test
.PHONY: relief_test
build/linux/works_test: tests/works_test.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/works_test.cpp $(LIB_LOBJ) -o $@ -pthread
works_test: build/linux/works_test
.PHONY: works_test
build/linux/riot_test: tests/riot_test.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/riot_test.cpp $(LIB_LOBJ) -o $@ -pthread
riot_test: build/linux/riot_test
.PHONY: riot_test
build/linux/riot_play_test: tests/riot_play_test.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/riot_play_test.cpp $(LIB_LOBJ) -o $@ -pthread
riot_play_test: build/linux/riot_play_test
.PHONY: riot_play_test
build/linux/trial_test: tests/trial_test.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/trial_test.cpp $(LIB_LOBJ) -o $@ -pthread
trial_test: build/linux/trial_test
.PHONY: trial_test
build/linux/own_works_test: tests/own_works_test.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/own_works_test.cpp $(LIB_LOBJ) -o $@ -pthread
own_works_test: build/linux/own_works_test
.PHONY: own_works_test

build/linux/lairs_test: tests/lairs_test.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/lairs_test.cpp $(LIB_LOBJ) -o $@ -pthread
lairs_test: build/linux/lairs_test
.PHONY: lairs_test

# Live caravan hazards (economy.caravan_*, staged): no player = no change, delays/raids with a player, save/load (tests/caravan_delay.sh)
build/linux/caravan_delay_test: tests/caravan_delay_test.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/caravan_delay_test.cpp $(LIB_LOBJ) -o $@ -pthread
caravan_delay_test: build/linux/caravan_delay_test
.PHONY: caravan_delay_test

# The host's own sky on the roads (OP_ROAD_WEATHER, §20.18): shut passes, mud, hosts in snow, save/delta (tests/road_weather.sh)
build/linux/road_weather_test: tests/road_weather_test.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/road_weather_test.cpp $(LIB_LOBJ) -o $@ -pthread
road_weather_test: build/linux/road_weather_test
.PHONY: road_weather_test

# The common man who carries his ruler's answer to an envoy (cloud W; tests/bear.sh)
build/linux/bear_test: tests/bear_test.cpp $(LIB_LOBJ) $(HDR)
	@mkdir -p build/linux
	$(CXX) -std=$(STD) $(CXXFLAGS) $(WARN) -Isrc -Itheme tests/bear_test.cpp $(LIB_LOBJ) -o $@ -pthread
bear_test: build/linux/bear_test
.PHONY: bear_test
