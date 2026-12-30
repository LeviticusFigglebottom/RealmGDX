# Result 1230_130329_dungeons_gt6 (complete, by GT6)
- branch: claude/prod-dungeons-r29 @ 7cbf20d4; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_site_composer, 13:04 UTC. **What is not named here is free.**

GT6 takes the whole of it, 13:06 UTC: test_site_composer, **test_barrow_road seeds 11, 12, 13 and 14** (three skills each), preset_check for made_bearers_fire_1 and _2 and over the ids of the index. A seed not in the table by 13:50 is free for whoever has room.

**The barrow road is not run on 7cbf20d4 here:** seeds 13 and 14 are answered by GT11b, 11 and 12 are asked on the new commit (1230_133024_dungeons, GT6 has them). preset_check over the ids of the index: no fault.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_site_composer | 7cbf20d4 | **FAIL** rc=1 | 253 | 3.9 | 0 |
| preset_check -- --ids=made_bearers_fire_1,made_bearers_fire_2 | 7cbf20d4 | **FAIL** rc=1 | 102 | 3.8 | 0 |
| preset_check (all_ids_of_the_index) | 7cbf20d4 | pass | 299 | 4.2 | 0 |

**test_site_composer** @ 7cbf20d4 (rc=1, 253 s)
```
  [FAIL] [CO2:made_bearers_fire_2] walk -- ["L0 UNREACHABLE_LINK:W00@(145, 104, 644)"]
  [FAIL] [CO2:made_undermining_2] space -- ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
SUMMARY: 52/54 PASS, 2 FAIL
```

**preset_check -- --ids=made_bearers_fire_1,made_bearers_fire_2** @ 7cbf20d4 (rc=1, 102 s)
```
... last lines:
  space: ok
  view: ok
  play: ok
== made_bearers_fire_2 (seed 4242, mixed_forest): The Lamplit Howe, 15 rooms, 2 levels, digest acf62d28f4a7
  plan: ok
  built in 8973 ms, the end seen from 0 places in the first room
  walk: ["L0 UNREACHABLE_LINK:W00@(145, 104, 644)"]
  shortcut: ok
  space: ok
  view: ok
  play: ok
PRESET CHECK faults=1
```

preset_check -- --ids=made_bearers_fire_1,made_bearers_fire_2 @ 7cbf20d4, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
== made_bearers_fire_1 (seed 4242, mixed_forest): The Lamplit Howe, 15 rooms, 2 levels, digest ed51b1130e9d
  plan: ok
  built in 8087 ms, the end seen from 0 places in the first room
  walk: ok
  shortcut: ok
  space: ok
  view: ok
  play: ok
== made_bearers_fire_2 (seed 4242, mixed_forest): The Lamplit Howe, 15 rooms, 2 levels, digest acf62d28f4a7
  plan: ok
  built in 8973 ms, the end seen from 0 places in the first room
  walk: ["L0 UNREACHABLE_LINK:W00@(145, 104, 644)"]
  shortcut: ok
  space: ok
  view: ok
  play: ok
PRESET CHECK faults=1
```

preset_check (all_ids_of_the_index) @ 7cbf20d4, lines asked for:
```
== borrowed_supper (seed 4242, mixed_forest): The Borrowed Supper, 7 rooms, 1 levels, digest acd6125bc320
== widows_light (seed 4242, mixed_forest): The Widow's Light, 14 rooms, 2 levels, digest 95a4fdcd2c17
== house_that_counts (seed 4242, mixed_forest): The House That Counts Its Dead, 14 rooms, 2 levels, digest 454273854d13
== last_shift (seed 4242, mixed_forest): Last Shift at Karrow Deep, 22 rooms, 3 levels, digest 2f228c7d629b
== tower_downward (seed 4242, mixed_forest): The Tower Built Downward, 29 rooms, 4 levels, digest 88b5850b5331
== drowned_choir (seed 4242, mixed_forest): The Drowned Choir, 37 rooms, 5 levels, digest 220dee045531
PRESET CHECK faults=0
```
