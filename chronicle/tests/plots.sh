#!/bin/bash
# Plots against a ruler (OP_P_PLOT, SIM_CONTRACT §20.12): builds and runs tests/plots_test.cpp (standing gates, a coup
# on the same realm, a crushed strike's prison / exile and price / gallows, betrayal by the ruler's kin, a nobody's
# head, the informer's reward, a rising, save/load and delta mid-plot), then the claimant probe of the soak through
# chronicle_cli --players at threads 1 and 4 (same hash).
cd "$(dirname "$0")/.."
make -s -j"${JOBS:-2}" plots_test chronicle_cli >/dev/null 2>&1 || make -s -j"${JOBS:-2}" plots_test >/dev/null || { echo "plots: build FAILED"; exit 1; }
./build/linux/plots_test || exit 1
CLI=./build/linux/chronicle_cli
[ -x "$CLI" ] || { echo "plots: no chronicle_cli"; exit 1; }
SCRIPT=$(mktemp)
cat > "$SCRIPT" <<'PLY'
y5 0 join s1 lord_s1
y5+60 0 cmd 1 plot back claimant_s1
y5+1500 0 cmd 2 plot win_persuade court_s1
y5+3000 0 cmd 3 plot win_persuade court_s1
y5+4500 0 cmd 4 plot win_pay court_s1 200
y5+262800 0 cmd 5 plot strike
y5+264240 0 cmd 6 plot revolt
y6 0 leave 7
PLY
h1=$($CLI --preset ../data/config/presets/old_empire.json --seed 2 --years 8 --threads 1 --quiet --hash --players "$SCRIPT" --set politics.model=living 2>/dev/null | tail -1)
h4=$($CLI --preset ../data/config/presets/old_empire.json --seed 2 --years 8 --threads 4 --quiet --hash --players "$SCRIPT" --set politics.model=living 2>/dev/null | tail -1)
h0=$($CLI --preset ../data/config/presets/old_empire.json --seed 2 --years 8 --threads 1 --quiet --hash --set politics.model=living 2>/dev/null | tail -1)
rm -f "$SCRIPT"
if [ -n "$h1" ] && [ "$h1" = "$h4" ] && [ "$h1" != "$h0" ]; then echo "PASS [cli.claimant_probe_threads_1_eq_4_and_moves_history]"; else echo "FAIL [cli.claimant_probe_threads_1_eq_4_and_moves_history]: $h1 / $h4 / $h0"; exit 1; fi
echo "plots: ok"
