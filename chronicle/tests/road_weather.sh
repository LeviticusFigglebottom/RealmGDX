#!/bin/bash
# The weather the player sees on the roads (OP_ROAD_WEATHER, SIM_CONTRACT §20.14): builds and runs
# tests/road_weather_test.cpp (untold = as before, shut passes and what they do to prices, mud, hosts, save and delta).
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" road_weather_test >/dev/null || { echo "road_weather: build FAILED"; exit 1; }
./build/linux/road_weather_test
