# Result 1230_155217_dungeons_gt14 (part, 18 to come, 16:11 UTC, by GT14)
- branch: claude/prod-dungeons-r29 @ 6d233bf51; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **2 pass, 2 not**; SCRIPT ERROR lines: 35896; suites with orphan or leak lines: 0

**Taken by GT14, still to come:** test_site_puzzles_by_hand (all but PH6), test_site_puzzles_by_hand (PH6, drowned_choir), test_site_puzzles_by_hand (PH6, house_that_counts), test_site_puzzles_by_hand (PH6, last_shift), test_site_puzzles_by_hand (PH6, tower_downward), test_site_puzzles_by_hand (PH6, widows_light), test_site_puzzles_by_hand (PH6, seed 1), test_site_puzzles_by_hand (PH6, seed 2), test_site_puzzles_by_hand (PH6, seed 3), test_site_puzzles_by_hand (PH6, seed 4), test_site_puzzles_by_hand (PH6, seed 5), test_site_puzzles_by_hand (PH6, seed 6), test_site_puzzles_by_hand (PH6, seed 7), test_site_puzzles_by_hand (PH6, seed 8), test_site_puzzles_by_hand (PH6, seed 9), test_site_puzzles_by_hand (PH6, seed 10), test_site_puzzles_by_hand (PH6, seed 11), test_site_puzzles_by_hand (PH6, seed 12). What is not named is free.
Running now: test_site_puzzles_by_hand, test_site_puzzles_by_hand, test_site_puzzles_by_hand

test_site_puzzles_by_hand would take over five hours in one piece. It runs in parts, by its own switches: everything but PH6 (REALM_PZ_PURE=1), then PH6 place by place (REALM_PZ_QUICK=1 with REALM_PZ_ONLY=<name> or s<seed>_). **GT14 goes from seed 1 upwards; whoever is free takes seeds from 12 downwards: name them in your page and I drop them.**

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
| test_site_puzzles | 6d233bf5 | pass | 0 | 296 | 3344 | 0 | 0 | 1 |
| test_torch_at_brazier | 6d233bf5 | pass | 0 | 184 | 4710 | 0 | 0 | 1 |
| world/dungeons/tools/preset_check.gd (the tool asked for besides) | 6d233bf5 | **red** | 1 | 277 | 3853 | 35896 | 0 | 2 |
| test_site_puzzles_by_hand (PH6, borrowed_supper) | 6d233bf5 | **red** | 1 | 415 | 4169 | 0 | 0 | 2 |

world/dungeons/tools/preset_check.gd the tool asked for besides (6d233bf5):
```
no FAIL line; last lines:
built in 11137 ms, the end seen from 0 places in the first room
walk: ok
shortcut: ok
space: ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
view: ok
play: ok
PRESET CHECK faults=4
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
at: _ground (res://world/dungeons/site/site_great.gd:104)
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
at: _ground (res://world/dungeons/site/site_great.gd:104)
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
at: _ground (res://world/dungeons/site/site_great.gd:104)
```

test_site_puzzles_by_hand PH6, borrowed_supper (6d233bf5):
```
[FAIL] PH8 13 things say how they stand where the eye cannot tell, 62 are named until somebody has tried them -- ["pz0/basin0 says \'Basin 1 stands at 0 hands.\'", "pz0/basin1 says \'Basin 2 stands at 0 hands.\'", "s1_site_1 pz0 names []", "pz0/tap0 says \'\'", "pz0/gate1 says \'\'", "pz0/gate8 says \'\'", "pz0/plug1 says \'\'", "pz1/scale says \'The beam hangs level.\'"]
SUMMARY: 25/26 PASS, 1 FAIL
```
