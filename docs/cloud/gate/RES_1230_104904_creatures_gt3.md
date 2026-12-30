# Result 1230_104904_creatures_gt3 (part, 1 to come, 11:04 UTC, by GT3)
- branch: claude/prod-creatures-lens-trial @ 98701a067; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_big_foe_camera.REPAIRED.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**The commit does not compile whole; its 25 reds are not to be read yet.** The trial took `game/creatures/` from batch 11, but not what goes with it:
- `creature_voices.gd` (166, 169, 180) names `MonsterPresence`; `game/world/dungeons/monster_presence.gd` is not on this commit (it is on prod-creatures-b11 5c76941452).
- `ai_director.gd:473` gives `CreatureVoices.tick` nine values (`region_fauna.heard`); batch 11's takes eight.

`REPAIRED` is the same commit in my tree only (nothing pushed), with a stub in place of monster_presence.gd (the real one asks for `LairDress` besides, also missing here; it serves only the sound of a falling body) and without the ninth value: it says what the lens itself does.


0 pass, 1 not; SCRIPT ERROR lines 157; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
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
