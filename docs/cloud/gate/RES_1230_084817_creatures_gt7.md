# RES 1230_084817_creatures_gt7
- **FINAL**, GT7, 2026-12-30 12:41 UTC. claude/prod-creatures-b11 a2747b614. **Taken by GT7, 08:48 UTC: test_every_script_loads, test_wild_monsters, test_db_boss_bodies, test_db_trophy.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 1 red.** SCRIPT ERROR lines: 2. Orphan or leak lines: 0 suites.

- **`test_wild_monsters` WILD-18 is red: before any blow a live body should play its idle and its signature once; here it feeds and walks** ("signature not first ["feed", "walk"]" for leshy, ghoul, dire boar, griffin and restless ghost). The suite was green on ba0d5da3a (slopes) and 11fb704d5 (the join) this morning, so it comes from this branch.
- Two SCRIPT ERRORs in it are the test's bare hero: `rig_actor.gd:495` asks `anim.getting_on` (since 3c6699978), and the row makes a `RigActor` without a rig. `anim != null and ...` there would keep such tests quiet; in the game a hero always has one.

## Red
- `test_wild_monsters` rc 1, 64 s, 2 SCRIPT ERROR, peak 3370 MB, 1 beside at start
    - SCRIPT ERROR: Invalid access to property or key 'getting_on' on a base object of type 'Nil'.
    - SCRIPT ERROR: Invalid access to property or key 'getting_on' on a base object of type 'Nil'.
    - FAIL: WILD-18 a live body plays its idle, and its signature once, before any blow  (["leshy: signature not first [\"feed\", \"walk\"], again [\"walk\", \"stand\", \"idle\", \"stand\"]", "ghoul: signature not first [\"feed\", \"walk\"], again [\"walk\", \"stand\", \"idle\", \"stand\"]", "dire_boar: signature not first [\"feed\", \"walk\"], again [\"walk\", \"stand\", \"idle\", \"stand\"]", "griffin: signature not firs
    - SUMMARY: 25/26 PASS, 1 FAIL

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | a2747b614 | pass | 118 | 3.3 | 0 |
| test_db_boss_bodies | a2747b614 | pass | 56 | 3.3 | 0 |
| test_db_trophy | a2747b614 | pass | 215 | 3.9 | 0 |
