# RES 1230_132459_creatures_gt7
- **in work, 2 to go**, GT7, 2026-12-30 13:29 UTC. claude/prod-creatures-b13 db9113812. **Taken by GT7, 13:25 UTC: test_every_script_loads, test_wild_monsters, test_beast_warns, test_monster_remains, test_creatures.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 2 red.** SCRIPT ERROR lines: 2. Orphan or leak lines: 0 suites.

- **`test_monster_remains` does not exist on db9113812** (there is `game/world/dungeons/monster_remains.gd`, but no suite of that name): not run.

## Red
- `test_every_script_loads` rc 1, 119 s, 1 SCRIPT ERROR, peak 3248 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: There is already a variable named "off" declared in this scope.
    - FAIL ES0 3720 scripts load  [res://ai/tests/test_wild_monsters.gd]
- `test_wild_monsters` rc 1, 2 s, 1 SCRIPT ERROR, peak 0 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: There is already a variable named "off" declared in this scope.

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
