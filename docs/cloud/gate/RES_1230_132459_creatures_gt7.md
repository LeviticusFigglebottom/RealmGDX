# RES 1230_132459_creatures_gt7
- **FINAL**, GT7, 2026-12-30 14:07 UTC. claude/prod-creatures-b13 db9113812. **Taken by GT7, 13:25 UTC: test_every_script_loads, test_wild_monsters, test_beast_warns, test_monster_remains, test_creatures.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 3 red.** SCRIPT ERROR lines: 2. Orphan or leak lines: 0 suites.

- **`test_monster_remains` does not exist on db9113812** (there is `game/world/dungeons/monster_remains.gd`, but no suite of that name): not run.
- **`test_wild_monsters` does not parse on db9113812**: `var off` at line 459 while 443 of the same function has one already ("There is already a variable named "off" declared in this scope"). `test_every_script_loads` is red for that file alone; every script of the game loads. A copy with the second one renamed (`zz_repaired_wild_monsters`, in my tree only) is queued, so that its rows can be read.
- `test_beast_warns`: green. **Ended here, 13:43 UTC:** newer commits of this branch are asked for (1230_133612, 1230_133645, 1230_134008) and others have them. The repaired copy was stopped and `test_creatures` was **not run**.

## Red
- `test_every_script_loads` rc 1, 119 s, 1 SCRIPT ERROR, peak 3248 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: There is already a variable named "off" declared in this scope.
    - FAIL ES0 3720 scripts load  [res://ai/tests/test_wild_monsters.gd]
- `test_wild_monsters` rc 1, 2 s, 1 SCRIPT ERROR, peak 0 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: There is already a variable named "off" declared in this scope.
- `zz_repaired_wild_monsters` rc -15, 38 s, 0 SCRIPT ERROR, peak 3253 MB, 1 beside at start
    - no FAIL line; last lines:
    - Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_beast_warns | db9113812 | pass | 38 | 3.3 | 0 |
