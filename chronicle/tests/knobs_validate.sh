#!/bin/bash
# Focused tests for JOB-026: exact JSON exponent parsing and schema-driven knob validation at load.
set -u
cd "$(dirname "$0")/.."
CLI=./build/linux/chronicle_cli
P=../data/config/presets/old_empire.json
S=../data/config/schema.json
pass=0
fail=0

ok_case() {
  local label="$1"; shift
  local err
  err=$($CLI --config "$P" --schema "$S" --rules "$@" 2>&1 >/dev/null)
  local rc=$?
  if [ "$rc" = 0 ] && [ -z "$err" ]; then
    pass=$((pass + 1))
  else
    echo "FAIL [accept] $label: rc=$rc stderr='$err'"
    fail=$((fail + 1))
  fi
}

reject_case() {
  local label="$1"; shift
  local err
  err=$($CLI --config "$P" --schema "$S" --rules "$@" 2>&1 >/dev/null)
  local rc=$?
  if [ "$rc" = 1 ] && echo "$err" | grep -q '^config error:'; then
    pass=$((pass + 1))
  else
    echo "FAIL [reject] $label: expected rc=1 + 'config error:', got rc=$rc stderr='$err'"
    fail=$((fail + 1))
  fi
}

check_scale() {
  local label="$1" expected="$2"; shift 2
  local got
  got=$($CLI --preset "$P" --schema "$S" --seed 1 --quiet --no-rules --stream-scale 0x0903 "$@" 2>/dev/null | grep -oE 'chance_scale [0-9-]+' | cut -d' ' -f2)
  if [ "$got" = "$expected" ]; then
    pass=$((pass + 1))
  else
    echo "FAIL [scale] $label: expected $expected, got '$got'"
    fail=$((fail + 1))
  fi
}

# --- 1. Valid JSON scientific notation (exact integer / fixed-point math) ---
ok_case "float 5e-1"            --set combat.directional_assist=5e-1
ok_case "float 5.0E-1"          --set combat.directional_assist=5.0E-1
ok_case "float 1E+2"            --set time.day_length_min=1E+2
ok_case "float 1e+2"            --set time.travel_compression=1e+2
ok_case "float -2.5e-2"         --set content.age_bias=-2.5e-2
ok_case "float 0e-5"            --set content.age_bias=0e-5
ok_case "float -0.0e+9"         --set content.age_bias=-0.0e+9
ok_case "float 1e-100 in range" --set combat.directional_assist=1e-100
ok_case "weights 5e-1"          --set 'biomes.weights={"temperate_meadow":5e-1}'

# R23 (combat.directional_assist != 0.5) must NOT fire for 5e-1, and MUST fire for 8e-1.
r23_eq=$($CLI --config "$P" --schema "$S" --rules --set combat.directional_assist=5e-1 2>/dev/null | grep -c '^rule R23_')
r23_ne=$($CLI --config "$P" --schema "$S" --rules --set combat.directional_assist=8e-1 2>/dev/null | grep -c '^rule R23_')
if [ "$r23_eq" = 0 ] && [ "$r23_ne" = 1 ]; then
  pass=$((pass + 1))
else
  echo "FAIL [exponent R23]: 5e-1 hits=$r23_eq (want 0), 8e-1 hits=$r23_ne (want 1)"
  fail=$((fail + 1))
fi

# Exact Q16.16 stream scale equivalence & round-half-to-even tie-breaking for scientific notation.
check_scale "monsters.migration_rate=2e0"              131072 --set monsters.migration_rate=2e0
check_scale "monsters.migration_rate=5e-1"             32768  --set monsters.migration_rate=5e-1
check_scale "monsters.migration_rate=2.5e-1"           16384  --set monsters.migration_rate=2.5e-1
check_scale "monsters.migration_rate=1.25e-1"          8192   --set monsters.migration_rate=1.25e-1
check_scale "monsters.migration_rate=7.62939453125e-6" 0      --set monsters.migration_rate=7.62939453125e-6
check_scale "monsters.migration_rate=7.629394531251e-6" 1     --set monsters.migration_rate=7.629394531251e-6
check_scale "monsters.migration_rate=2.288818359375e-5" 2     --set monsters.migration_rate=2.288818359375e-5
check_scale "monsters.migration_rate=1.52587890625e-5" 1      --set monsters.migration_rate=1.52587890625e-5

# Identical year-0 hash for exponent spelling vs plain decimal (5e-1 == 0.5).
h_plain=$($CLI --preset "$P" --schema "$S" --seed 1 --years 0 --hash --quiet --set settlement.density=0.5 2>/dev/null | grep '^year=0 ')
h_exp=$($CLI --preset "$P" --schema "$S" --seed 1 --years 0 --hash --quiet --set settlement.density=5e-1 2>/dev/null | grep '^year=0 ')
if [ -n "$h_plain" ] && [ "$h_plain" = "$h_exp" ]; then
  pass=$((pass + 1))
else
  echo "FAIL [hash parity 5e-1 vs 0.5]: '$h_plain' vs '$h_exp'"
  fail=$((fail + 1))
fi

# Valid edge values: divisors, multiples, u32 max int salt, hex/random seeds.
ok_case "int divides 360 (90)"       --set time.days_per_season=90
ok_case "int divides 360 (180)"      --set time.days_per_season=180
ok_case "int multiple_of 10 (20)"    --set history.snapshot_interval_years=20
ok_case "int u32 max salt"           --set rng.salt.sys=4294967295
ok_case "seed random"                --set world.seed=random
ok_case "seed hex"                   --set world.seed=0x5EED0F2026
ok_case "seed decimal string"        --set 'world.seed="12345"'

# --- 2. Invalid knob rejections (parity with tools/config_lint.py) ---
reject_case "float above range"            --set settlement.density=4.0
reject_case "float epsilon above range"    --set combat.directional_assist=1.000000001e0
reject_case "float below range"            --set world.size_km=-4.0
reject_case "float exponent below range"   --set settlement.density=9.99e-2
reject_case "float malformed exp 5e"       --set settlement.density=5e
reject_case "float malformed exp 5e+"      --set settlement.density=5e+
reject_case "float malformed 1..2"         --set settlement.density=1..2
reject_case "int above range"              --set biomes.target_count=65
reject_case "int below range"              --set perf.max_settlements=0
reject_case "int above u32 max salt"       --set rng.salt.sys=4294967296
reject_case "int as decimal 400.5"         --set perf.max_settlements=400.5
reject_case "int as decimal 400.0"         --set perf.max_settlements=400.0
reject_case "int as exponent 1e2"          --set perf.max_settlements=1e2
reject_case "int not divisor of 360 (31)"  --set time.days_per_season=31
reject_case "int not divisor of 360 (7)"   --set time.days_per_season=7
reject_case "int not multiple_of 10 (15)"  --set history.snapshot_interval_years=15
reject_case "bool as string yes"           --set magic.fire_spread_in_towns=yes
reject_case "bool as int 1"                --set magic.fire_spread_in_towns=1
reject_case "enum unknown option"          --set world.size=no_such_option
reject_case "enum sim.dynamism normal"     --set sim.dynamism=normal
reject_case "enum unavailable arcade"      --set combat.style=arcade
reject_case "enum unavailable full"        --set player.morphology=full
reject_case "set unavailable option"       --set 'politics.succession_laws=["theocratic"]'
reject_case "set pre-migration options"    --set 'magic.schools=["earthcraft","litany"]'
reject_case "set duplicate option"         --set 'magic.schools=["heat","heat"]'
reject_case "int_range reversed realm"     --set 'politics.realm_count=[3,2]'
reject_case "int_range reversed minor"     --set 'politics.minor_realms=[2,1]'
reject_case "int_range reversed dungeon"   --set 'dungeon.depth=[5,2]'
reject_case "int_range below min"          --set 'dungeon.depth=[0,3]'
reject_case "int_range above max"          --set 'dungeon.depth=[1,7]'
reject_case "weights unknown biome"        --set 'biomes.weights={"no_such_biome":1.0}'
reject_case "weights out of range"         --set 'biomes.weights={"temperate_meadow":11.0}'
reject_case "weights bad static domain"    --set 'politics.government_mix={"anarchy":1.0}'
reject_case "biome_set unknown biome"      --set 'biomes.enabled=["no_such_biome"]'
reject_case "seed invalid string"          --set world.seed=not_a_seed
reject_case "seed raw int"                 --set world.seed=12345
reject_case "unknown knob"                 --set no.such_knob=1
reject_case "requested_alias start.season" --set start.season=spring

# Preset file setting a macro knob must be rejected.
tmp_preset=$(mktemp /tmp/knobs_macro_XXXXXX.json)
cat > "$tmp_preset" <<'EOF'
{"id":"bad_macro","schema_version":2,"overrides":{"politics.realm_structure":0.5}}
EOF
err_macro=$($CLI --preset "$tmp_preset" --schema "$S" --rules 2>&1 >/dev/null)
rc_macro=$?
rm -f "$tmp_preset"
if [ "$rc_macro" = 1 ] && echo "$err_macro" | grep -q '^config error:'; then
  pass=$((pass + 1))
else
  echo "FAIL [reject] preset macro knob: rc=$rc_macro stderr='$err_macro'"
  fail=$((fail + 1))
fi

echo "knobs_validate: $pass passed, $fail failed"
[ "$fail" = 0 ]
