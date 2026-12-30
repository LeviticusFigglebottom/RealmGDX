# Result 1229_230624_weapons-port2_gt12 (part, 8 to come, by GT12, 01:34 UTC)
- branch: claude/prod-weapons-port-1229 @ 3800ebd51c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **0 pass, 1 not, 8 to come**; SCRIPT ERROR lines: 196; leak or orphan lines: 0

**GT12 holds: test_foe_throws, test_net_flask, test_under_fire, test_valley_under_fire, test_ws8b_species_hooks, test_ws8c_lurk_lock, test_every_script_loads, test_brace.again.** What is not named here or below is free.

Run on the branch's newest asked commit 3800ebd51c (1230_000608_weapons-vaultbow), which contains 571fc06855. test_every_script_loads runs once for all of them, in RES_1229_230624_weapons-port2_gt12.md; test_under_fire likewise.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_brace | 3800ebd5 | **FAIL** rc=0 | 54 | 3.0 | 196 | 2 |

**test_brace** @ 3800ebd5 (rc=0, 54 s)
```
SCRIPT ERROR: Parse Error: Cannot infer the type of "g" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "w" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Function "chunks_of()" not found in base self.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleySiteDungeons".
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
