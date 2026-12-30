# RES 1230_154118_dungeons_gt7
- **in work, 4 to go**, GT7, 2026-12-30 16:22 UTC. claude/prod-dungeons-r29 b1495e93d. **Taken by GT7, 15:43 UTC: test_db_lord_ship, test_site_composer, test_last_procession, test_last_procession_live, test_db_bosses_unit, test_db_lord_sluice, test_db_lord_roost, test_slain_stay_down, test_site_late_ways; seeds 14 and 15 on b1495e93d and on 3cd6d29b7; the preset_check.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **7 green, 3 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

- **`test_db_lord_ship`, asked for first: green, 110 s, on b1495e93d.** Its lines:

```
  [PASS] SH1 the hall has his ship, and the fight that goes with her
  [PASS] SH1 he lies in his ship while nobody is near -- (560.0, 33.0, 85.0)
  [PASS] SH1 he sits up, calls, comes down and out -- ["up", "call", "down", "to", ""]
  [PASS] SH2 only out of his ship does he strike -- first wind-up after 11.9 s, at (558.4799, 20.0, 206.147)
  [PASS] SH3 the mast stands in his first phase
  [PASS] SH3 and in his dark
  [PASS] SH3 the last bowl ends his dark, and the mast groans -- groans
  [PASS] SH4 it strikes who stands in its shadow -- 22 of his health
  [PASS] SH4 nobody is left standing in it -- (486.1406, 24.0, 102.5454)
  [PASS] SH4 the way to him is open
  [PASS] SH5 a load in the middle: he is out of her, and the mast lies where it lay -- phase 2, mast down, arriving ""
  [PASS] SH5 who comes back after a fall finds her whole, and him quicker on his feet
  [PASS] SH2 struck where he lies he gets up as well
  [PASS] SH6 one of his people steps out at his word -- 1 of 2
  [PASS] SH7 the second of two blows is held back -- 0.80 and 1.40 s
  [PASS] SH7 and is as quick as ever the next time
  [PASS] SH8 no plain blow of his is shown shorter than 0.7 s in his dark -- 0.70 s, 4 blows
  [PASS] SH6 and the next some seconds after he has fallen -- 0, then 1
SUMMARY: 18/18 PASS, 0 FAIL
```

- `test_site_composer` on b1495e93d: 2 red.
  - **made_bearers_fire_2, space: L1 FIGHT_ROOM_TIGHT:L1R02 36<64, new** (b7c48b20f had only the next one, RES_1230_141757).
  - made_undermining_2, space: L0 FIGHT_ROOM_TIGHT:L0R07 62<64, as before.
- **`test_site_late_ways`: 10 of 11, red LW1, and preset_check names the cause: the Last Procession has a blocked door on b1495e93d.** `last_procession` there: `walk: ["L1 DOOR_BLOCKED_W:L1E08:L1R07:1", "L1 DOOR_BLOCKED_H:L1E08:L1R07:18"]`, digest da150ebfd535. LW1 is red by `walk false` alone, as far as its line shows; LW2 to LW8 are green. On b7c48b20f (digest 13d833ce43a0) `walk` was ok, and `plan` and `space` had the two old faults, which are gone now: so the cure of L1R07's size and of the pack's loop seems to have shut its door. (`play` is ok all the same, and test_last_procession and its live suite are green.) **The road runs on this commit are walked with that door.**
- Green: test_last_procession, test_last_procession_live, test_db_bosses_unit, test_db_lord_sluice, test_db_lord_roost, test_slain_stay_down.

**seed14 on b1495e93** (still running or cut: no verdict)
```
```

**seed15 on 3cd6d29b** (still running or cut: no verdict)
```
```

**seed15 on b1495e93** (still running or cut: no verdict)
```
```

**preset_check, four places, b1495e93d: faults=4**
```
== last_procession (seed 4242, mixed_forest): The Last Procession, 19 rooms, 2 levels, digest da150ebfd535
  plan: ok
  built in 9048 ms, the end seen from 0 places in the first room
  steps: 32 down, 53 wide, risers 4, 64 high over them, disc 98, 133697 stands (294 off the walked floor), 0 out of his reach
  walk: ["L1 DOOR_BLOCKED_W:L1E08:L1R07:1", "L1 DOOR_BLOCKED_H:L1E08:L1R07:18"]
  shortcut: ok
  space: ok
  view: ok
  play: ok
== made_bearers_fire_1 (seed 4242, mixed_forest): The Lamplit Howe, 15 rooms, 2 levels, digest 2ee4f8116b9f
  plan: ok
  built in 8757 ms, the end seen from 0 places in the first room
  walk: ok
  shortcut: ok
  space: ok
  view: ok
  play: ok
== made_bearers_fire_2 (seed 4242, mixed_forest): The Lamplit Howe, 15 rooms, 2 levels, digest c1715f93973e
  plan: ok
  built in 9372 ms, the end seen from 0 places in the first room
  walk: ok
  shortcut: ok
  space: ["L1 FIGHT_ROOM_TIGHT:L1R02:36<64"]
  view: ok
  play: ok
== made_undermining_2 (seed 4242, mixed_forest): The Hanging Bridges, 16 rooms, 2 levels, digest 4e52016fde00
  plan: ok
  built in 8353 ms, the end seen from 0 places in the first room
  walk: ok
  shortcut: ok
  space: ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
  view: ok
  play: ok
PRESET CHECK faults=4
```

## Red
- `test_site_composer` rc 1, 245 s, 0 SCRIPT ERROR, peak 3775 MB, 1 beside at start
    - [FAIL] [CO2:made_bearers_fire_2] space -- ["L1 FIGHT_ROOM_TIGHT:L1R02:36<64"]
    - [FAIL] [CO2:made_undermining_2] space -- ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
    - SUMMARY: 52/54 PASS, 2 FAIL
- `test_site_late_ways` rc 1, 173 s, 0 SCRIPT ERROR, peak 4956 MB, 1 beside at start
    - [FAIL] LW1 below: a grate, no ladder to climb, nothing to use (walk false, ladders ["W00"])
    - SUMMARY: 10/11 PASS, 1 FAIL
- `preset_check_four` rc 1, 177 s, 0 SCRIPT ERROR, peak 3851 MB, 0 beside at start
    - no FAIL line; last lines:
    -   walk: ok
    -   shortcut: ok
    -   space: ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
    -   view: ok
    -   play: ok
    - PRESET CHECK faults=4

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_db_lord_ship | b1495e93d | pass | 110 | 4.3 | 0 |
| test_last_procession | b1495e93d | pass | 68 | 3.7 | 0 |
| test_last_procession_live | b1495e93d | pass | 358 | 5.2 | yes |
| test_db_bosses_unit | b1495e93d | pass | 50 | 3.4 | 0 |
| test_db_lord_sluice | b1495e93d | pass | 173 | 4.0 | 0 |
| test_db_lord_roost | b1495e93d | pass | 187 | 4.0 | 0 |
| test_slain_stay_down | b1495e93d | pass | 38 | 3.3 | 0 |
