# Result 1230_133612_creatures_gt11b (part, 3 to come, 14:20 UTC, by GT11's second session)
- branch: claude/prod-creatures-b13 @ a9e2300e58; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **1 pass, 3 not**; SCRIPT ERROR lines, all runs: 2

Taken by GT11b, 14:00 UTC: the suites named here; what nobody has named is free.

Still to come: test_creatures, test_every_script_loads, test_wild_monsters

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_beast_warns | a9e2300e58 | pass | 32 | 3.2 | 0 | 0 | 2 |
| test_wild_monsters | a9e2300e58 | RED | 1 | 0 | 1 | 0 | 2 |
| test_every_script_loads | a9e2300e58 | RED | 120 | 3.2 | 1 | 0 | 2 |
| test_creatures | a9e2300e58 | RED | 217 | 3.1 | 0 | 2 | 2 |

### test_wild_monsters, run 1: RED (exit 1)
```
SCRIPT ERROR: Parse Error: There is already a variable named "off" declared in this scope.
at: GDScript::reload (res://ai/tests/test_wild_monsters.gd:459)
--- last lines
SCRIPT ERROR: Parse Error: There is already a variable named "off" declared in this scope.
          at: GDScript::reload (res://ai/tests/test_wild_monsters.gd:459)
ERROR: Failed to load script "res://ai/tests/test_wild_monsters.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

### test_every_script_loads, run 1: RED (exit 1)
```
SCRIPT ERROR: Parse Error: There is already a variable named "off" declared in this scope.
at: GDScript::reload (res://ai/tests/test_wild_monsters.gd:459)
FAIL ES0 3720 scripts load  [res://ai/tests/test_wild_monsters.gd]
--- last lines
       [0] _initialize (res://tests/test_every_script_loads.gd:34)
FAIL ES0 3720 scripts load  [res://ai/tests/test_wild_monsters.gd]
PASS ES0b no script on the known list loads by now (take it off)  []
PASS ES1 planted: a script that calls what is not there is caught
```

### test_creatures, run 1: RED (exit 7)
```
[FAIL] BUILD :: dust_devil builds - 13060 triangles, 18 bones, atlas 576, 13 clips, 3.61 m high
[FAIL] MIRROR :: dust_devil: left and right are one shape reflected - 3 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 27.2585 voxels
[FAIL] BUILD :: giant_scorpion builds - 44492 triangles, 50 bones, atlas 608, 13 clips, 1.14 m high
[FAIL] MIRROR :: giant_scorpion: left and right are one shape reflected - 117 pairs, worst vertex 0.00000, joint 1.07703, middle parts off centre 9.8968 voxels
[FAIL] BUILD :: harpy_flock builds - 5060 triangles, 33 bones, atlas 576, 14 clips, 1.54 m high
[FAIL] MIRROR :: harpy_flock: left and right are one shape reflected - 60 pairs, worst vertex 0.00000, joint 0.00000, middle parts off centre 6.9626 voxels
[FAIL] BAKED :: every creature is baked from its present data - 168 baked, stale ["black_dog", "blight_hound", "boar", "boss_obsidian_warden", "boss_pillar_troll", "boss_roost_dragon", "brown_bear", "brown_bear_young", "carrion_hound", "cat", "cave_bear", "cow", "deer", "dire_boar", "dog", "dust_devil", "fox", "giant_scorpion", "goat", "harpy_flock", "hyena_spirit", "jaguar", "kelpie", "lion", "ly
--- last lines
  [PASS] BACK :: a horse at -0.8 m/s, turning 0.4: its planted feet stay where they are - a foot on the ground goes 0.05 m/s over it
  [PASS] BACK :: feet stepping the wrong way are seen - 1.60 m/s
  [PASS] ORPHANS :: no orphan nodes - orphans=0
SUMMARY 1477/1484
```

**game/ai/tests/test_wild_monsters.gd does not parse on this commit: a second variable named "off" in one scope.** It is the one red script of test_every_script_loads too.
