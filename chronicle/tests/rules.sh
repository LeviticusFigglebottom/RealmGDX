#!/bin/bash
# S14: knob_ids.h is current, and the C++ rule evaluator (src/rules.cpp) agrees with the Python twin
# (tools/rules_ref.py) on every preset, example record and a seeded 300-config knob sweep.
cd "$(dirname "$0")/.."
mkdir -p tests/out
rc=0
python3 tools/gen_knob_ids.py --check || rc=1
python3 tools/rules_ref.py --cli ./build/linux/chronicle_cli --sweep 300 --seed 7 > tests/out/rules.txt || rc=1
tail -8 tests/out/rules.txt
exit $rc
