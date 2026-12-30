# Result 1230_093019_perf-presets_gt11b (whole, 09:37 UTC, by GT11's second session)
- branch: claude/prod-perf-presets @ 3944cdbedb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **0 pass, 5 not**; SCRIPT ERROR lines, all runs: 255

taken whole, 09:31 UTC.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_config_validator_and_calendar_hud | 3944cdbedb | RED (exit 0, but SCRIPT ERROR) | 37 | 3.1 | 68 | 1 | 2 |
| test_bench_ride | 3944cdbedb | RED (exit 0, but SCRIPT ERROR) | 38 | 3.1 | 19 | 0 | 2 |
| test_every_script_loads | 3944cdbedb | RED | 113 | 3.1 | 65 | 0 | 2 |
| test_l10n_string_table | 3944cdbedb | RED (exit 0, but SCRIPT ERROR) | 32 | 3.1 | 67 | 2 | 2 |
| test_graphics_auto | 3944cdbedb | killed (memory?) | 161 | 3.1 | 18 | 0 | 2 |
| test_graphics_auto (run 2, beside 1) | 3944cdbedb | killed (memory?) | 113 | 3.1 | 18 | 0 | 1 |

### test_config_validator_and_calendar_hud, run 1: RED (exit 0, but SCRIPT ERROR) (exit 0)
```
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:141)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:141)
SCRIPT ERROR: Parse Error: Cannot infer the type of "mem" variable because the value doesn't have a set type.
at: GDScript::reload (res://polish/graphics_auto.gd:141)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:142)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:147)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:147)
SCRIPT ERROR: Parse Error: Cannot infer the type of "res" variable because the value doesn't have a set type.
at: GDScript::reload (res://polish/graphics_auto.gd:147)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:148)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:153)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:154)
SCRIPT ERROR: Parse Error: Cannot infer the type of "out" variable because the value doesn't have a set type.
at: GDScript::reload (res://polish/graphics_auto.gd:154)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:156)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:157)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:159)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:160)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:161)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://polish/graphics_quality.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://world/nature/ground_carpet.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://world/nature/flora_field.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://world/grammar/voxel_overworld.gd:0)
... 96 more such lines
--- last lines
[PASS] G27: Zero leaked orphan nodes after CalendarSeasonHud teardown & free (before=0 after=0 delta=0)
[PASS] G28: Deterministic SHA-256 CONFIG_CALENDAR_DIGEST generated cleanly (len=64)
CONFIG_CALENDAR_DIGEST=20202700733b8c59cedcfe19f2e4a8eaae6c785ce4e1cc90fac13ef0c57fe3fb
=== SUMMARY: 28 passed, 0 failed (total 28 gates) ===
```

### test_bench_ride, run 1: RED (exit 0, but SCRIPT ERROR) (exit 0)
```
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:141)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:141)
SCRIPT ERROR: Parse Error: Cannot infer the type of "mem" variable because the value doesn't have a set type.
at: GDScript::reload (res://polish/graphics_auto.gd:141)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:142)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:147)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:147)
SCRIPT ERROR: Parse Error: Cannot infer the type of "res" variable because the value doesn't have a set type.
at: GDScript::reload (res://polish/graphics_auto.gd:147)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:148)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:153)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:154)
SCRIPT ERROR: Parse Error: Cannot infer the type of "out" variable because the value doesn't have a set type.
at: GDScript::reload (res://polish/graphics_auto.gd:154)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:156)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:157)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:159)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:160)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:161)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://polish/graphics_quality.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://scenes/bench_ride.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://tests/prod_perf/test_bench_ride.gd:0)
--- last lines
ok   an empty leg has no numbers
ok   the way is cut where the town begins
ok   it is inert unless asked for
BENCH RIDE: PASS
```

### test_every_script_loads, run 1: RED (exit 1)
```
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:141)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:141)
SCRIPT ERROR: Parse Error: Cannot infer the type of "mem" variable because the value doesn't have a set type.
at: GDScript::reload (res://polish/graphics_auto.gd:141)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:142)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:147)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:147)
SCRIPT ERROR: Parse Error: Cannot infer the type of "res" variable because the value doesn't have a set type.
at: GDScript::reload (res://polish/graphics_auto.gd:147)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:148)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:153)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:154)
SCRIPT ERROR: Parse Error: Cannot infer the type of "out" variable because the value doesn't have a set type.
at: GDScript::reload (res://polish/graphics_auto.gd:154)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:156)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:157)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:159)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:160)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:161)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://polish/graphics_quality.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://world/nature/ground_carpet.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://world/nature/flora_field.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://world/grammar/voxel_overworld.gd:0)
... 91 more such lines
--- last lines
       [0] _initialize (res://tests/test_every_script_loads.gd:34)
FAIL ES0 3685 scripts load  [res://polish/graphics_auto.gd]
PASS ES0b no script on the known list loads by now (take it off)  []
PASS ES1 planted: a script that calls what is not there is caught
```

### test_l10n_string_table, run 1: RED (exit 0, but SCRIPT ERROR) (exit 0)
```
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:141)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:141)
SCRIPT ERROR: Parse Error: Cannot infer the type of "mem" variable because the value doesn't have a set type.
at: GDScript::reload (res://polish/graphics_auto.gd:141)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:142)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:147)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:147)
SCRIPT ERROR: Parse Error: Cannot infer the type of "res" variable because the value doesn't have a set type.
at: GDScript::reload (res://polish/graphics_auto.gd:147)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:148)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:153)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:154)
SCRIPT ERROR: Parse Error: Cannot infer the type of "out" variable because the value doesn't have a set type.
at: GDScript::reload (res://polish/graphics_auto.gd:154)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:156)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:157)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:159)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:160)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:161)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://polish/graphics_quality.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://world/nature/ground_carpet.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://world/nature/flora_field.gd:0)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://world/grammar/voxel_overworld.gd:0)
... 94 more such lines
--- last lines
PASS [G24_uiskin_15x_text_scale_pseudo_no_clip] — orphans=0 (delta=0) errors=[]
PASS [G28_deterministic_master_digest] — sha256=34a8192cd1ddd16784c5990ff8fe0208807549152af2d29ad8b4a0b37ea71fb0
L10N_SUMMARY: passed=28 failed=0 keys=399
L10N_DIGEST=34a8192cd1ddd16784c5990ff8fe0208807549152af2d29ad8b4a0b37ea71fb0
```

### test_graphics_auto, run 1: killed (memory?) (exit -9)
```
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:141)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:141)
SCRIPT ERROR: Parse Error: Cannot infer the type of "mem" variable because the value doesn't have a set type.
at: GDScript::reload (res://polish/graphics_auto.gd:141)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:142)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:147)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:147)
SCRIPT ERROR: Parse Error: Cannot infer the type of "res" variable because the value doesn't have a set type.
at: GDScript::reload (res://polish/graphics_auto.gd:147)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:148)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:153)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:154)
SCRIPT ERROR: Parse Error: Cannot infer the type of "out" variable because the value doesn't have a set type.
at: GDScript::reload (res://polish/graphics_auto.gd:154)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:156)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:157)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:159)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:160)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:161)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://polish/tests/test_graphics_auto.gd:0)
SCRIPT ERROR: Invalid call. Nonexistent function 'rules' in base 'GDScript'.
at: _initialize (res://polish/tests/test_graphics_auto.gd:30)
--- last lines
SCRIPT ERROR: Invalid call. Nonexistent function 'rules' in base 'GDScript'.
          at: _initialize (res://polish/tests/test_graphics_auto.gd:30)
          GDScript backtrace (most recent call first):
              [0] _initialize (res://polish/tests/test_graphics_auto.gd:30)
```

### test_graphics_auto, run 2: killed (memory?) (exit -9)
```
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:141)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:141)
SCRIPT ERROR: Parse Error: Cannot infer the type of "mem" variable because the value doesn't have a set type.
at: GDScript::reload (res://polish/graphics_auto.gd:141)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:142)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:147)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:147)
SCRIPT ERROR: Parse Error: Cannot infer the type of "res" variable because the value doesn't have a set type.
at: GDScript::reload (res://polish/graphics_auto.gd:147)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:148)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:153)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:154)
SCRIPT ERROR: Parse Error: Cannot infer the type of "out" variable because the value doesn't have a set type.
at: GDScript::reload (res://polish/graphics_auto.gd:154)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:156)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:157)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:159)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:160)
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
at: GDScript::reload (res://polish/graphics_auto.gd:161)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
at: GDScript::reload (res://polish/tests/test_graphics_auto.gd:0)
SCRIPT ERROR: Invalid call. Nonexistent function 'rules' in base 'GDScript'.
at: _initialize (res://polish/tests/test_graphics_auto.gd:30)
--- last lines
SCRIPT ERROR: Invalid call. Nonexistent function 'rules' in base 'GDScript'.
          at: _initialize (res://polish/tests/test_graphics_auto.gd:30)
          GDScript backtrace (most recent call first):
              [0] _initialize (res://polish/tests/test_graphics_auto.gd:30)
```

**The commit does not compile, and one line cures it.** There is no class ScreenWords; the other files that use the word each say `const ScreenWords := preload(...)` at their head, and the new game/polish/graphics_auto.gd uses it (from line 141 on) without that line. All 65 SCRIPT ERRORs come from there: graphics_quality.gd and with it some fifty scripts fail to load. Nothing here is a verdict on the suites themselves, so I ran nothing twice. As soon as the cured sha is asked for, I run the seven again.
