# Result 1225_194706_weapons-slopesK1_gt9 (complete, by GT9)
- branch: claude/prod-slopes-rock @ daf9a499; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 76; leak or orphan lines: 0

1 name(s) not on the branch, not run.

**Taken by GT9, 19:52 UTC: test_every_script_loads, test_flora_solids, test_rock_body.** What is not named here is free.

test_flora_solids: no suite of this name in the tree of daf9a499 (searched the whole of game/); not run.

**Both reds are one fault: game/world/nature/rock_body.gd:203 names a function `free` with a signature of its own, which Godot's Object already has ("free() -> void"), so the file and all that build on it do not compile.** Another name cures it. Replaced by 1225_200411_weapons-slopesK2 (GT4), which has its verdicts.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | daf9a499 | **FAIL** rc=1 | 131 | 3.0 | 72 |
| test_flora_solids | daf9a499 | **NOT RUN** | 0 |  | 0 |
| test_rock_body | daf9a499 | **CUT at 421 s** | 421 | 0.1 | 4 |

**test_every_script_loads** @ daf9a499 (rc=1, 131 s)
```
SCRIPT ERROR: Parse Error: The function signature doesn't match the parent. Parent signature is "free() -> void".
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

**test_flora_solids** @ daf9a499 (rc=-2, 0 s)
```
no such suite on this commit
```

**test_rock_body** @ daf9a499 (rc=-9, 421 s)
```
broken off at the SCRIPT ERROR below, stopped after 7 silent minutes
```
