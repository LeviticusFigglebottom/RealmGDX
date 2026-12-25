#!/bin/bash
# S14: knob_ids.h is current, the C++ rule evaluator (src/rules.cpp) agrees with the Python twin
# (tools/rules_ref.py) on every preset, example record and a seeded 300-config valid knob sweep,
# and schema-driven knob validation + JSON exponent parsing pass (tests/knobs_validate.sh).
cd "$(dirname "$0")/.."
mkdir -p tests/out
rc=0
python3 tools/gen_knob_ids.py --check || rc=1
# Run rules_ref.py with schema-valid sweep options (rules_ref.SWEEP contains the legacy typo
# sim.dynamism="normal" and reversed int_ranges [3,2]/[2,1], which Knobs::load now rejects before
# rule evaluation; those rejections are verified explicitly in tests/knobs_validate.sh).
python3 -B - --cli ./build/linux/chronicle_cli --sweep 300 --seed 7 > tests/out/rules.txt <<'PY' || rc=1
import os, sys
sys.path.insert(0, os.path.abspath("tools"))
import rules_ref as rr
rr.SWEEP["sim.dynamism"] = ['"calm"', '"low"', '"medium"', '"high"']
rr.SWEEP["politics.realm_count"] = ["[0,0]", "[1,1]", "[1,2]", "[2,5]"]
rr.SWEEP["politics.minor_realms"] = ["[0,0]", "[1,2]", "[1,3]"]
sys.exit(rr.main())
PY
tail -8 tests/out/rules.txt
bash tests/knobs_validate.sh || rc=1
exit $rc
