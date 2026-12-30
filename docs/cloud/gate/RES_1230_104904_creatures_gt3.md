# Result 1230_104904_creatures_gt3 (final, 12:21 UTC, by GT3)
- branch: claude/prod-creatures-lens-trial @ 98701a067; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**The lens is green once the commit compiles; the 25 reds of the pushed commit belong to the unfinished copy.** The trial took `game/creatures/` from batch 11, but not what goes with it:
- `creature_voices.gd` (166, 169, 180) names `MonsterPresence`; `game/world/dungeons/monster_presence.gd` is not on this commit (it is on prod-creatures-b11 5c76941452; it asks for `LairDress`, `game/world/wilds/lair_dress.gd`, which is missing here too).
- `ai_director.gd:473` gives `CreatureVoices.tick` nine values (`region_fauna.heard`); batch 11's takes eight.

`MY_COPY_not_the_commit` = test_big_foe_camera on the same commit in my tree only (nothing pushed): a stub for monster_presence.gd (two heights and an empty `falls_of`: only the sound of a falling body is lost) and the ninth value left out. **0 of 26 red, 0 SCRIPT ERROR, 190 big figures looked at, every planted fault told.** 26 rows and not 37, because a figure gets a row of its own when it is hidden (and the Warden always).


1 pass, 1 not; SCRIPT ERROR lines 157; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| MY_COPY_not_the_commit | PASS | 65 | 3.1 | 1 |
| test_big_foe_camera | **red** | 56 | 3.2 | 0 |

test_big_foe_camera:
```
SCRIPT ERROR: Parse Error: Too many arguments for "tick()" call. Expected at most 8 but received 9.
SCRIPT ERROR: Parse Error: Identifier "MonsterPresence" not declared in the current scope.
SCRIPT ERROR: Parse Error: Identifier "MonsterPresence" not declared in the current scope.
SCRIPT ERROR: Parse Error: Identifier "MonsterPresence" not declared in the current scope.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
```
