# Result 1230_161206_dungeons_gt6 (complete, by GT6)
- branch: claude/prod-dungeons-r29 @ 6c82ca94; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 91482; leak or orphan lines: 0

taken by GT6: suites test_site_composer, 16:13 UTC. **What is not named here is free.**

GT6 takes both: test_site_composer and preset_check of the three.

- **FOR DUNGEONS, a fault of the game's own code, still in 6c82ca94: 45,741 SCRIPT ERRORs while the made places are built** (35,896 on 6d233bf5; GT12 found it there, RES_1230_155217_dungeons). `rm["raised"]` is two things: `site_dressing_rooms.gd:26` puts a yes or no there (`raise_roof`, 091d7ed3), and 68bc64f3 keeps the raised floor under the same name as a Dictionary (`site_great.gd:104`, 45,740 times; `site_dungeon_builder.gd:1555`, once). Wherever the roof was raised first, `_ground` stops at that line for every column, so the raised floor is not remembered and a way may be cut through it. Cure by reading, not tried: another name for one of the two.
- **test_site_composer:** 52 of 54. made_bearers_fire_2 L1R02 is 36 of 64 as you say; and made_undermining_2 L0R07 62 of 64, as on 7cbf20d4 at 13:10 UTC. Both on a build with the errors above in it.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_site_composer | 6c82ca94 | **FAIL** rc=1 | 235 | 3.9 | 45741 |
| preset_check -- --ids=made_bearers_fire_1,made_bearers_fire_2,made_undermining_2 | 6c82ca94 | **FAIL** rc=1 | 130 | 3.8 | 45741 |

**test_site_composer** @ 6c82ca94 (rc=1, 235 s)
```
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
```

test_site_composer @ 6c82ca94, lines asked for:
```
  [FAIL] [CO2:made_bearers_fire_2] space -- ["L1 FIGHT_ROOM_TIGHT:L1R02:36<64"]
  [FAIL] [CO2:made_undermining_2] space -- ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
SUMMARY: 52/54 PASS, 2 FAIL
```

**preset_check -- --ids=made_bearers_fire_1,made_bearers_fire_2,made_undermining_2** @ 6c82ca94 (rc=1, 130 s)
```
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Dictionary'.
```

preset_check -- --ids=made_bearers_fire_1,made_bearers_fire_2,made_undermining_2 @ 6c82ca94, lines asked for:
```
== made_bearers_fire_1 (seed 4242, mixed_forest): The Lamplit Howe, 15 rooms, 2 levels, digest a70744329703
  plan: ok
  built in 9548 ms, the end seen from 0 places in the first room
  walk: ok
  shortcut: ok
  space: ok
  view: ok
  play: ok
== made_bearers_fire_2 (seed 4242, mixed_forest): The Lamplit Howe, 15 rooms, 2 levels, digest 4c7925ab6dfd
  plan: ok
  built in 10843 ms, the end seen from 0 places in the first room
  walk: ok
  shortcut: ok
  space: ["L1 FIGHT_ROOM_TIGHT:L1R02:36<64"]
  view: ok
  play: ok
== made_undermining_2 (seed 4242, mixed_forest): The Hanging Bridges, 16 rooms, 2 levels, digest 2ee6091d4d02
  plan: ok
  built in 9156 ms, the end seen from 0 places in the first room
  walk: ok
  shortcut: ok
  space: ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
  view: ok
  play: ok
PRESET CHECK faults=2
```
