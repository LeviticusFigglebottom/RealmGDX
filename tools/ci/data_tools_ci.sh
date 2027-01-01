#!/bin/bash
# Data tools CI wrapper (OFFLOAD JOB-021, docs/DATALINT.md "Data tools CI").
# Runs the Linux-verifiable Python data/tooling gates that used to be run by hand:
#   (1) tools/config_lint.py            0 errors, <= 2 warnings
#   (2) tools/config_docs.py --check    docs/CONFIG_SCHEMA.md sections 11-13 match data/config/schema.json
#   (2b) config_reach tests + check     every rule New Journey offers has a reader (schema `reach`, lane c-config)
#   (3) biome_sheets pytest suite
#   (4) biome_sheets render audit       0 look-alike / feature-twin pairs, <= 2 palette-twin pairs,
#                                       0 contradicted distinct_from claims, 0 cross-biome ramp duplicates,
#                                       0 unused biome-local groups
#   (5) textgen_preview pytest suite
#   (6) textgen_preview full run        seed 1, names + dialogue: 0 errors, 0 fragment-floor misses
#   (7) textgen_preview seeds 1-20      dialogue only: 0 errors, 0 floor misses, and the neutral speaker's
#                                       greeting / refusal / threat lines >= 70% unique on every seed
#   (8) m4_check pytest suite
#   (9) m4_check readiness audit        --strict: 0 errors (Markdown + JSON saved to $DATA_TOOLS_CI_OUT)
#  (10) fork_drift tests + doc check    --no-git --check docs/FORK_DRIFT.md
#  (11) integration_map tests + check   --check docs/INTEGRATION_PLAN.md
#  (12) surfacing_lint tests + strict   --strict coverage of all Deed/Situation/Event kinds
#  (13) save_audit tests + mapping      --check docs/SAVES.md (all persistence entry points mapped)
#  (14) ui_skin_lint tests + strict     13 culture/neutral/dark UI skins WCAG >= 4.5:1 & palette check
#  (14b) ui_art tests + contrast      kit pieces, texture sizes, determinism (needs scipy) & WCAG >= 4.5:1 over texture pixels
#  (15) input_lint tests + audit        122-action table schema & raw-key call-site report
#  (16) client_prefs tests + check      40 client/host prefs schema, world-knob collision & actions check
#  (17) audio_audit tests + strict      existing sounds + Batch-1 sound_requests coverage & prompt hygiene
#  (18) release_pkg tests + strict      Windows export preset, GDExtensions, 7 playable scenes, data roots & hygiene
#  (19) overhaul data/lint prep tools   visual_audit, gear_grids, world_grammar, combat_profiles, ai_schedules,
#                                       ai_combat, ai_traffic, mouse_capture_lint, shortcut_clash_lint,
#                                       camera_framing, raw_rng_lint, stringname_order_lint, and ai_budget
#                                       (tests + check gates)
#  (20) ai_props tests + check          voxel props (animals, carts, furniture, tools): bounds, palette,
#                                       connectedness, no crumbs, ground contact; export --check
#  (19) visual_audit tests              12-shot contact-sheet list, capture folder check & sheet builder
#  (21) signal_fit tests + check        handlers, callbacks and calls by name that do not fit what calls them
#  (21) theme_lint tests + check        hardcoded fantasy nouns/rules/palettes/theme paths/branches in core,
#                                       planners and UI must not rise above tools/theme_lint/baseline.json;
#                                       `branches` (B5 hard gate): no theme branch and no non-default theme
#                                       named in any scope, gated or report-only
#  (21b) voice_lint self test + check  docs/cloud/x/VOICE.md section 7 (V01-V07: all caps, raw ids, lab units, old
#                                       money words, twin/misspelt names, (s) plurals and [E] keys, one-line pools)
#                                       in walked-world text must not rise above tools/voice_lint/baseline.json
#  (21c) land_lint tests + check        whoever names a land or a climate to the player asks LandOf
#  (21) op_lint tests + check           script operators whose first run races between worker threads (engine a661dfdbc)
#       dll_lint tests + check           the Windows libraries were built from this tree's own sources (voxel, chronicle, figure)
#       shader_lint tests + check        every shader with its includes opened: nothing defined twice (no headless run compiles one)
#       music_synth tests              the score: tuning, rules of composition, bar lines and loudness of every piece (docs/MUSIC.md)
#  (21) audio_bus_lint tests + check   the mixer's buses are made in one place, never without the audio lock
#  (21) copy_write_lint tests + check   no write through a cast to a packed array: it fills a copy
#  (21) datalint tests + data check     cross-area rules over data/ (S003/S004 keys come from data/packs/registries.json)
#  (22) mod_lint tests + example packs  pack resolver twin, hostile fixtures; example_pack and heathland_kit lint clean (--strict)
#                                       and the Python/GDScript parity fixture is current
#  (23) world_vitality tests            the Rise and fall table's per-realm rise measure (planted histories)
#  (23) spec_ledger tests + check       the owner's demands with their state (cloud SP): row shape, sources, evidence of "met"
#  (23) gauges: fun, the counting      a journal written by hand with known counts, and three faults planted in it (cloud SP)
#  (23) gauge depth, planted faults     tools/gauges/depth.py --self-test --no-godot: counting, faults, halves, role anchors
#  (24) town_life tests + check         the business catalogue (docs/cloud/ct/TOWN_LIFE.md): rules C01-C12,
#                                       planted faults, and the lane's coverage floor (--min-kinds)
#  (24) dungeon_blueprints tests + lint room blueprints B01-B10 (planted faults; docs/cloud/s/BLUEPRINTS.md) and the
#                                       shipped programmes and blueprints lint clean
#  (24b) dungeon_loot tests + lint      site dungeon loot L01-L09: caps per room, site, tier and hoard (planted faults;
#                                       docs/cloud/db/LOOT.md)
#  (25) interior_blueprints tests + check  settlement room blueprints (docs/cloud/s/INTERIORS.md): rules I01-I12,
#                                       planted faults, and the GDScript parity fixture is current
#  (26) skill_trees_lint tests + check  cloud SK: six attributes, twenty skills, ten paired tiers; every key bounded and
#                                       read by its consumer, every skill learned by doing, both themes' words
# Each pytest suite runs in its own invocation because the tools' tests/conftest.py files clash.
# Every gate runs even if an earlier one failed; the script exits 1 if any gate failed.
#
# Nothing is written into the repo: reports go to $DATA_TOOLS_CI_OUT (default: a fresh /tmp folder),
# bytecode (-B; -I ignores PYTHONDONTWRITEBYTECODE) and the pytest cache are switched off.
#
# Usage:  python3 -m pip install -r tools/biome_sheets/requirements.txt -r tools/textgen_preview/requirements.txt -r tools/m4_check/requirements.txt
#         bash tools/ci/data_tools_ci.sh        (from anywhere)
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
OUT="${DATA_TOOLS_CI_OUT:-$(mktemp -d /tmp/data_tools_ci.XXXXXX)}"
mkdir -p "$OUT"
export PYTHONDONTWRITEBYTECODE=1
PY="${PYTHON:-python3}"
TEXTGEN_SEEDS="${DATA_TOOLS_CI_SEEDS:-$(seq -s ' ' 1 20)}"
JOBS="${DATA_TOOLS_CI_JOBS:-$(nproc 2>/dev/null || echo 2)}"

echo "== environment"
echo "python:  $($PY --version 2>&1)"
echo "pytest:  $($PY -m pytest --version 2>&1 | head -1)"
echo "commit:  $(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo unknown)"
echo "out:     $OUT"

T0=$SECONDS
PASSED=0
TOTAL=0
FAILED=()
gate() {  # gate "name" command...  runs the command, records PASS/FAIL, never stops the script
  local name="$1"; shift
  local t=$SECONDS
  TOTAL=$((TOTAL + 1))
  echo
  echo "== $name"
  if "$@"; then
    PASSED=$((PASSED + 1))
    echo "-- PASS: $name ($((SECONDS - t)) s)"
  else
    echo "-- FAIL: $name ($((SECONDS - t)) s)"
    FAILED+=("$name")
  fi
}

# ------------------------------------------------------------------------------------------------- (1)
config_lint() {
  local log="$OUT/config_lint.txt"
  $PY -I -B tools/config_lint.py "$ROOT" | tee "$log"
  local rc=${PIPESTATUS[0]}
  $PY -I -B - "$log" "$rc" <<'PY'
import re, sys
log, rc = sys.argv[1], int(sys.argv[2])
text = open(log, encoding="utf-8").read()
m = re.search(r"^(\d+) errors, (\d+) warnings$", text, re.M)
if not m:
    sys.exit("config_lint: summary line '<n> errors, <n> warnings' not found")
errors, warnings = int(m.group(1)), int(m.group(2))
bad = []
if rc != 0 or errors:
    bad.append(f"{errors} errors (exit {rc}), want 0")
if warnings > 2:
    bad.append(f"{warnings} warnings, want <= 2")
if bad:
    sys.exit("config_lint: " + "; ".join(bad))
print(f"config_lint: {errors} errors, {warnings} warnings (limit 2)")
PY
}

# ------------------------------------------------------------------------------------------------- (2)
config_docs() {
  $PY -I -B tools/config_docs.py --check
}

# ------------------------------------------------------------------------------------------------- (3)(5)(8)
pytest_suite() {  # $1 = tests folder
  $PY -B -m pytest -q -p no:cacheprovider "$1"
}

# ------------------------------------------------------------------------------------------------- (4)
biome_audit() {
  local dir="$OUT/biome_sheets"
  $PY -I -B tools/biome_sheets/render.py --data data/biomes --out "$dir" || return 1
  $PY -I -B - "$dir/report.json" <<'PY'
import json, sys
js = json.load(open(sys.argv[1], encoding="utf-8"))
bad = []
pairs = [p for p in js["pairs"] if {"look-alike", "feature-twin"} & set(p["flags"])]
for p in pairs:
    bad.append(f"pair {p['a']} / {p['b']}: {', '.join(p['flags'])}")
palette_twins = [p for p in js["pairs"] if "palette-twin" in p["flags"]]
if len(palette_twins) > 2:
    bad.append(f"{len(palette_twins)} palette-twin pairs, want <= 2: "
               + ", ".join(f"{p['a']} / {p['b']}" for p in palette_twins))
failed = [(b, r) for b, rs in js["claims"].items() for r in rs if r["status"] == "fail"]
for b, r in failed:
    bad.append(f"contradicted claim {b}: \"{r['phrase']}\": {r['detail']}")
for d in js["ramp_duplicates"]:
    bad.append(f"ramp duplicate {d['a']} / {d['b']}")
for b, groups in js["unused_local_groups"].items():
    bad.append(f"unused groups in {b}: {', '.join(groups)}")
other = [p for p in js["pairs"] if p["flags"] and p not in pairs]
for p in other:
    print(f"note: pair {p['a']} / {p['b']}: {', '.join(p['flags'])} (limit 2)")
for b, groups in js["missing_groups"].items():
    print(f"note: unresolved palette groups in {b}: {', '.join(groups)} (not gated)")
print(f"biome audit: {len(pairs)} look-alike/feature-twin pairs, {len(palette_twins)} palette-twin pairs (limit 2), "
      f"{len(failed)} contradicted claims, {len(js['ramp_duplicates'])} ramp duplicates, "
      f"{sum(len(v) for v in js['unused_local_groups'].values())} unused groups ({len(js['biomes'])} biomes)")
if bad:
    print("\n".join("  " + b for b in bad))
    sys.exit(1)
PY
}

# ------------------------------------------------------------------------------------------------- (6)
textgen_full() {
  local dir="$OUT/textgen"
  mkdir -p "$dir"
  $PY -I -B tools/textgen_preview/preview.py --data data --seed 1 --names 1000 --lines 200 --out "$dir/full_seed1.md" \
    || return 1
  $PY -I -B - "$dir/full_seed1.json" <<'PY'
import json, sys
s = json.load(open(sys.argv[1], encoding="utf-8"))
errors = s["meta"]["errors"]
floor = s["dialogue"]["floor"]
misses = [r["symbol"] for r in floor["rows"] if not r["ok"]]
print(f"textgen seed 1 (names + dialogue): {errors} errors, {len(misses)} floor misses of {floor['checked']} checked")
if errors or misses or floor["failing"]:
    for r in floor["rows"]:
        if not r["ok"]:
            print(f"  floor miss {r['symbol']}: {r['forms']} forms, floor {r['floor']}")
    sys.exit(1)
PY
}

# ------------------------------------------------------------------------------------------------- (7)
textgen_seeds() {
  local dir="$OUT/textgen"
  mkdir -p "$dir"
  # Same command as legacy Job 17 (docs/OFFLOAD_JOBS.md), run in parallel; each seed is independent.
  printf '%s\n' $TEXTGEN_SEEDS | xargs -P "$JOBS" -I{} \
    $PY -I -B tools/textgen_preview/preview.py --data data --seed {} --names 200 --lines 200 --only dialogue \
      --out "$dir/seed_{}.md" > "$dir/seeds.log" 2>&1
  local rc=$?
  if [ $rc -ne 0 ]; then cat "$dir/seeds.log"; return 1; fi
  $PY -I -B - "$dir" $TEXTGEN_SEEDS <<'PY'
import json, os, sys
d, seeds = sys.argv[1], [int(x) for x in sys.argv[2:]]
TOPICS, PROFILE, MIN = ("greeting", "refusal", "threat"), "neutral", 0.70
bad, worst = [], {t: (2.0, None) for t in TOPICS}
print(f"{'seed':>4}  {'errors':>6}  {'floor':>5}  " + "  ".join(f"{t:>8}" for t in TOPICS))
for n in seeds:
    s = json.load(open(os.path.join(d, f"seed_{n}.json"), encoding="utf-8"))
    errors = s["meta"]["errors"]
    misses = [r["symbol"] for r in s["dialogue"]["floor"]["rows"] if not r["ok"]]
    ratios = []
    for t in TOPICS:
        prof = s["dialogue"]["topics"][t]["profiles"][PROFILE]
        r = prof["unique"] / prof["n"]
        ratios.append(r)
        if r < worst[t][0]:
            worst[t] = (r, n)
        if r < MIN:
            bad.append(f"seed {n}: {PROFILE} {t} {r:.1%} unique, want >= {MIN:.0%}")
    if errors:
        bad.append(f"seed {n}: {errors} errors")
    if misses:
        bad.append(f"seed {n}: floor misses {', '.join(misses)}")
    print(f"{n:>4}  {errors:>6}  {len(misses):>5}  " + "  ".join(f"{r:>8.1%}" for r in ratios))
print("min   " + " " * 15 + "  ".join(f"{worst[t][0]:>8.1%}" for t in TOPICS)
      + "   (seeds " + ", ".join(str(worst[t][1]) for t in TOPICS) + ")")
if bad:
    print("\n".join("  " + b for b in bad))
    sys.exit(1)
PY
}

# ------------------------------------------------------------------------------------------------- (9)
m4_readiness() {
  local md="$OUT/m4_readiness.md"
  local js="$OUT/m4_readiness.json"
  $PY -I -B tools/m4_check/check_m4.py --data data --docs docs --out "$md" --json "$js" --strict
  local rc=$?
  if [ -f "$js" ]; then
    $PY -I -B - "$js" <<'PY'
import json, sys
doc = json.load(open(sys.argv[1], encoding="utf-8"))
for f in doc["findings"]:
    if f["severity"] == "error":
        print(f"  ERROR {f['check']} {f['subject']}: {f['message']}")
PY
  fi
  return $rc
}

gate "config_lint (0 errors, <= 2 warnings)"                     config_lint
gate "config_docs --check"                                        config_docs
gate "config_reach tests"                                         pytest_suite tools/config_reach/tests
gate "config_reach check (the menu offers no rule nothing reads)"  $PY -I -B tools/config_reach/config_reach.py check --json "$OUT/config_reach.json"
gate "biome_sheets tests"                                         pytest_suite tools/biome_sheets/tests
gate "biome_sheets render audit"                                  biome_audit
gate "textgen_preview tests"                                      pytest_suite tools/textgen_preview/tests
gate "textgen_preview seed 1 (0 errors, 0 floor misses)"          textgen_full
gate "textgen_preview seeds 1-20 (neutral greet/refuse/threat >= 70%)" textgen_seeds
gate "m4_check tests"                                             pytest_suite tools/m4_check/tests
gate "m4_check readiness (--strict, 0 errors)"                    m4_readiness
gate "fork_drift tests"                                           pytest_suite tools/fork_drift/tests
gate "fork_drift doc check (--no-git)"                            $PY -I -B tools/fork_drift/fork_drift.py --root . --no-git --quiet --check docs/FORK_DRIFT.md
gate "integration_map tests"                                      pytest_suite tools/integration_map/tests
gate "integration_map --check (spike/class map complete)"         $PY -I -B tools/integration_map/integration_map.py --root . --check docs/INTEGRATION_PLAN.md
gate "surfacing_lint tests"                                       pytest_suite tools/surfacing_lint/tests
gate "surfacing_lint coverage (--strict)"                         $PY -I -B tools/surfacing_lint/surfacing_lint.py --data data --contract docs/SIM_CONTRACT.md --out "$OUT/surfacing.md" --json "$OUT/surfacing.json" --strict
gate "public_lint tests"                                          pytest_suite tools/public_lint/tests
gate "public_lint (no home folder with a name, no compiled Python)" $PY -I -B tools/public_lint/public_lint.py --root .
gate "save_audit tests"                                           pytest_suite tools/save_audit/tests
gate "save_audit mapping (--check docs/SAVES.md)"                 $PY -I -B tools/save_audit/save_audit.py --root . --check docs/SAVES.md --out "$OUT/saves.md" --json "$OUT/saves.json"
gate "ui_skin_lint tests"                                         pytest_suite tools/ui_skin_lint/tests
gate "ui_skin_lint skins (--strict)"                              $PY -I -B tools/ui_skin_lint/ui_skin_lint.py --skins data/themes/fantasy/ui --cultures data/cultures --out "$OUT/ui_skins.md" --json "$OUT/ui_skins.json" --strict
gate "ui_art tests"                                               pytest_suite tools/ui_art/tests
gate "ui_art contrast (every text colour over the real texture pixels, >= 4.5:1)"  $PY -I -B tools/ui_art/contrast_check.py --write "$OUT/ui_contrast.md"
gate "input_lint tests"                                           pytest_suite tools/input_lint/tests
gate "input_lint schema & raw-key audit"                          $PY -I -B tools/input_lint/input_lint.py --data data/input/actions.json --scan game spikes/hamlet --out "$OUT/input.md" --json "$OUT/input.json"
gate "client_prefs tests"                                         pytest_suite tools/client_prefs/tests
gate "client_prefs schema, actions & doc check"                   $PY -I -B tools/client_prefs/client_prefs.py --schema data/config/client_prefs.json --actions data/input/actions.json --check-docs docs/CLIENT_PREFS.md
gate "audio_audit tests"                                          pytest_suite tools/audio_audit/tests
gate "audio_audit coverage (--strict)"                            $PY -I -B tools/audio_audit/audio_audit.py --data data --sounds game/audio/sounds.json --assets game/audio --requests data/audio/sound_requests.json --out "$OUT/audio.md" --json "$OUT/audio.json" --strict
gate "release_pkg tests"                                          pytest_suite tools/release_pkg/tests
gate "release_pkg readiness (--strict)"                           $PY -I -B tools/release_pkg/verify_release_readiness.py --root . --strict --out "$OUT/release_readiness.md" --json "$OUT/release_readiness.json"
gate "visual_audit tests"                                         pytest_suite tools/visual_audit/tests
gate "gear_grids tests"                                           pytest_suite tools/gear_grids/tests
gate "gear_grids check"                                           $PY -I -B tools/gear_grids/gear_grids.py check
gate "gear_grids export --check"                                  $PY -I -B tools/gear_grids/gear_grids.py export --check
gate "world_grammar tests"                                        pytest_suite tools/world_grammar/tests
gate "world_grammar check"                                        $PY -I -B tools/world_grammar/plan_vignettes.py check
gate "combat_profiles tests"                                      pytest_suite tools/combat_profiles/tests
gate "combat_profiles check"                                      $PY -I -B tools/combat_profiles/profiles.py check
gate "world_vitality rise measure tests (Rise and fall, per realm)" pytest_suite tools/world_vitality/tests
gate "quest_sides self-test (planted sides of the sky)"             $PY -I -B tools/quest_sides/quest_sides.py --self-test
gate "quest_sides check (no quest text names a side of the sky)"    $PY -I -B tools/quest_sides/quest_sides.py
gate "gauge depth, planted faults that need no Godot"               $PY -I -B tools/gauges/depth.py --self-test --no-godot
gate "spec_ledger planted faults"                                  $PY -I -B tools/spec_ledger/ledger.py --self-test
gate "spec_ledger rows (states, sources, a play behind every met)"  $PY -I -B tools/spec_ledger/ledger.py --check
gate "gauge fun: known counts, three planted faults (cloud SP)"     $PY -I -B tools/gauges/fun.py --self-test-count
gate "signal_fit tests"                                           pytest_suite tools/signal_fit/tests
gate "signal_fit check (handlers fit their signals)"              $PY -I -B tools/signal_fit/signal_fit.py
gate "town_life tests (planted faults C01-C13, M01-M10)"                    pytest_suite tools/town_life/tests
gate "seats_lint (each people's seat of a realm, S01-S10)"                      $PY -I -B tools/town_life/seats_lint.py
gate "town_life --check (rules C01-C13, M01-M10, O01-O02, coverage floor)"            $PY -I -B tools/town_life/town_lint.py --check --min-kinds 30
gate "dungeon_blueprints tests (planted faults B01-B10)"           pytest_suite tools/dungeon_blueprints/tests
gate "dungeon_blueprints lint (programmes and room blueprints)"    $PY -I -B tools/dungeon_blueprints/blueprint_lint.py --root "$ROOT" --report "$OUT/dungeon_blueprints.md"
gate "dungeon_loot tests (planted faults L01-L09)"                pytest_suite tools/dungeon_loot/tests
gate "moment items (what the places' moments give is in the lists)"  $PY -I -B tools/moments/moment_items.py --check
gate "dungeon_loot lint (no showers of junk; docs/cloud/db/LOOT.md)" $PY -I -B tools/dungeon_loot/loot_lint.py --root "$ROOT" --report "$OUT/dungeon_loot.md"
gate "interior_blueprints tests (planted faults I01-I12)"          pytest_suite tools/interior_blueprints/tests
gate "interior_blueprints --check (rules I01-I12, parity fixture)" $PY -I -B tools/interior_blueprints/interior_lint.py --check --json "$OUT/interior_blueprints.json"
gate "skill_trees_lint tests (planted faults)"                    pytest_suite tools/skill_trees/tests
gate "skill_trees_lint (cloud SK: every perk wired, bounded, a real choice)" $PY -I -B tools/skill_trees/skill_trees_lint.py
gate "ai_schedules tests"                                         pytest_suite tools/ai_schedules/tests
gate "ai_schedules check"                                         $PY -I -B tools/ai_schedules/schedules.py check
gate "ai_combat tests"                                            pytest_suite tools/ai_combat/tests
gate "ai_combat check"                                            $PY -I -B tools/ai_combat/enemies.py check
gate "ai_traffic tests"                                           pytest_suite tools/ai_traffic/tests
gate "ai_traffic check"                                           $PY -I -B tools/ai_traffic/traffic.py check
gate "ai_props tests"                                             pytest_suite tools/ai_props/tests
gate "ai_props check"                                             $PY -I -B tools/ai_props/ai_props.py check
gate "ai_props export --check"                                    $PY -I -B tools/ai_props/ai_props.py export --check
gate "mouse_capture_lint check"                                   $PY -I -B tools/input_lint/mouse_capture_lint.py check
gate "shortcut_clash_lint check"                                  $PY -I -B tools/input_lint/shortcut_clash_lint.py check
gate "key_text_lint check (no key name in a player sentence: [@action])" $PY -I -B tools/input_lint/key_text_lint.py check
gate "camera_framing tests"                                       pytest_suite tools/camera_framing/tests
gate "camera_framing check"                                       $PY -I -B tools/camera_framing/framing.py check
gate "determinism_lint tests"                                     pytest_suite tools/determinism_lint/tests
gate "raw_rng_lint check"                                         $PY -I -B tools/determinism_lint/raw_rng_lint.py check
gate "stringname_order_lint check"                                $PY -I -B tools/determinism_lint/stringname_order_lint.py check
gate "ai_budget tests"                                            pytest_suite tools/ai_budget/tests
gate "ai_budget check"                                            $PY -I -B tools/ai_budget/ai_budget.py check
gate "ai_budget report --check"                                   $PY -I -B tools/ai_budget/ai_budget.py report --out docs/ai-budget --check
gate "theme_lint tests"                                           pytest_suite tools/theme_lint/tests
gate "theme_lint check (no new hardcoded theme nouns/palettes)"   $PY -I -B tools/theme_lint/theme_lint.py check
gate "theme_lint branches (B5: no theme branch, no theme named)" $PY -I -B tools/theme_lint/theme_lint.py branches
gate "voice_lint self test (a planted fault per rule V01-V07)"    $PY -I -B tools/voice_lint/test_voice_lint.py
gate "voice_lint check (VOICE.md 7: no new findings per file)"    $PY -I -B tools/voice_lint/voice_lint.py check
gate "land_lint tests"                                            pytest_suite tools/land_lint/tests
gate "land_lint check (one voice for the land)"                   $PY -I -B tools/land_lint/land_lint.py
gate "op_lint tests"                                              pytest_suite tools/op_lint/tests
gate "op_lint check (no open operators in worker code)"           $PY -I -B tools/op_lint/op_lint.py
gate "dll_lint tests"                                             pytest_suite tools/dll_lint/tests
gate "dll_lint check (the Windows libraries are of this tree's sources)" $PY -I -B tools/dll_lint/dll_lint.py
gate "shader_lint tests"                                          pytest_suite tools/shader_lint/tests
gate "shader_lint check (nothing twice in one shader)"          $PY -I -B tools/shader_lint/shader_lint.py
gate "audio_synth kit tests"                                        pytest_suite tools/audio_synth/tests
gate "level_audit (made sounds held to data/audio/mix.json)"          $PY -B tools/audio_synth/level_audit.py
gate "music_synth tests (instruments, composition, files)"          pytest_suite tools/music_synth/tests
gate "audio_bus_lint tests"                                         pytest_suite tools/audio_bus_lint/tests
gate "audio_bus_lint check (buses only under the audio lock)"       $PY -I -B tools/audio_bus_lint/audio_bus_lint.py
gate "road_gauge tests"                                           pytest_suite tools/roadside/tests
gate "copy_write_lint tests"                                      pytest_suite tools/copy_write_lint/tests
gate "copy_write_lint check (no write lost in a cast)"            $PY -I -B tools/copy_write_lint/copy_write_lint.py
gate "datalint tests"                                             pytest_suite tools/datalint/tests
gate "datalint data (baseline)"                                   $PY -I -B tools/datalint/datalint.py data --contract docs/SIM_CONTRACT.md --schema data/config/schema.json --baseline tools/datalint/baseline.json --no-info --json "$OUT/datalint.json"
gate "mod_lint tests"                                             pytest_suite tools/mod_lint/tests
gate "mod_lint example pack (--strict)"                           $PY -I -B tools/mod_lint/mod_lint.py tools/mod_lint/examples/example_pack --strict --out "$OUT/mod_lint_example.txt" --json "$OUT/mod_lint_example.json"
gate "mod_lint heathland_kit example (--strict)"                 $PY -I -B tools/mod_lint/mod_lint.py tools/mod_lint/examples/heathland_kit --strict --out "$OUT/mod_lint_heathland.txt" --json "$OUT/mod_lint_heathland.json"
gate "mod_lint parity fixture --check"                            $PY -I -B tools/mod_lint/tests/gen_expected.py --check
gate "worldgen_audit tests"                                       pytest_suite tools/worldgen_audit/tests
gate "worldgen_audit static biome envelope (--strict)"            $PY -I -B tools/worldgen_audit/worldgen_audit.py --root . --out "$OUT/worldgen_audit.md" --json "$OUT/worldgen_audit.json" --strict
gate "plan_kinds tests (planted faults)"                          pytest_suite tools/worldgen/tests
gate "plan_kinds (no building of a plan is dropped unsaid)"        $PY -I -B tools/worldgen/plan_kinds_lint.py
gate "chronicle_balance tests"                                    pytest_suite tools/chronicle_balance/tests
gate "l10n_lint tests"                                            pytest_suite tools/l10n_lint/tests
gate "by_chance tests (a row that turns is named)"                    pytest_suite tools/ci/by_chance_tests
gate "test_list_guard tests (planted faults)"                       pytest_suite tools/ci/test_list_guard/tests
gate "test_list_guard (every listed test can run and end)"           $PY -I -B tools/ci/test_list_guard/test_list_guard.py
gate "place voices: nine planted faults (cloud Y)"                   $PY -I -B tools/moments/voices_check.py --self-test
gate "place voices: every row whole"                              $PY -I -B tools/moments/voices_check.py
gate "l10n_lint check (G-35 en_ui & panel model keys)"            $PY -I -B tools/l10n_lint/l10n_lint.py --strict --json "$OUT/l10n_lint.json"
gate "l10n key_usage (B9: every en_ui key used or allow-listed)"   $PY -I -B tools/l10n_lint/key_usage.py --json "$OUT/l10n_key_usage.json"
gate "l10n literal_lint (A79: no new player words in code)"         $PY -I -B tools/l10n_lint/literal_lint.py check

echo
echo "== summary ($PASSED/$TOTAL passed, $((SECONDS - T0)) s, reports in $OUT)"
if [ ${#FAILED[@]} -gt 0 ]; then
  for f in "${FAILED[@]}"; do echo "FAILED: $f"; done
  exit 1
fi
echo "all data tool gates passed ($PASSED/$TOTAL)"
