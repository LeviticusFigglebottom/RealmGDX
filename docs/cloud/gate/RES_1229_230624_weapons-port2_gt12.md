# Result 1229_230624_weapons-port2_gt12 (complete, by GT12, 03:07 UTC)
- branch: claude/prod-weapons-port-1229 @ 3800ebd51c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **4 pass, 11 not, 0 to come**; SCRIPT ERROR lines: 44545; leak or orphan lines: 11

Run on the branch's newest asked commit 3800ebd51c (1230_000608_weapons-vaultbow), which contains 571fc06855. test_every_script_loads runs once for all of them, in RES_1229_230624_weapons-port2_gt12.md; test_under_fire likewise.

**The branch does not compile at 3800ebd51c, its tip.** Five breaks, 1 to 3 in the game itself:
1. `valley_site_dungeons.gd:1362` calls `chunks_of(lo, hi)`, which no file of this branch has. It came in with 2e7a13e21c (doors); the function is from the Moments work and was not ported (see 3601d96885, valley_site_dungeons.gd:1116). So every commit since a1cd807e57 has it. `ValleySiteDungeons` and all that needs it do not load.
2. `arrow_stock.gd:67`, `var g := gear.gear`: since 3800ebd51c `gear` is an `Object`, so the type cannot be inferred.

Cure, tried here: `var g: PlayerGear = gear.gear`, and `chunks_of` taken over from 3601d96885 as it stands there. Rows named **.REPAIRED** ran on 3800ebd51c with cures 1 to 3 and nothing else: they tell what the tests say once it compiles, and are no pass for the commit. Rows without it ran on the commit itself.

3. (3b509f5b18, warden) `vault_warden_fight.gd:127` sets `met`, which `DbBossLive` has on claude/prod-weapons-answers (c662a11fab, line 58: he is not shot past his first phase before somebody stood in his room) and not here. Tried here: only `var met := false` in VaultWardenFight, so it compiles; the rule itself is NOT ported.
4. (same commit) `test_vault_warden_answers.gd` wants `TELL_S` and `rows_of(Hand, ...)` of the newer `test_db_boss_answers.gd` (249a2418d6, claude/prod-weapons-answers): it cannot load and was not run.
5. (dd45aaa1fd, place) `tools/visual_audit/place_film.gd:56`: its `_set(foe, me)` has the name of an engine method with another signature; it needs another name.

All five are what `test_every_script_loads` says on 3800ebd51c (RES_1229_230624_weapons-port2_gt12.md). Points 3 to 5 stay red there with .REPAIRED as far as they are not mended.

**test_under_fire BI2 (.REPAIRED):** the sling stone's hit on the dead does 10 where the row wants 26 (crush x1.3); steel 10, silver 25 and the beast's 20 are as the row wants them. The stone does the same 10 as the steel arrow. I found no line in the game's combat or dungeon code that gives `sling_stone` its own damage type, so that part of the port is probably missing (read, not proved). test_under_fire was changed since 571fc06855.

**Red again when alone, on the repaired copy, the same numbers both times:** test_net_flask NF12 (nothing hot where the flask burns: 0), test_valley_under_fire VF1 and VF2, test_under_fire BI2. After cures 1 to 3 test_every_script_loads names only place_film.gd and test_vault_warden_answers.gd.

**03:06 UTC: superseded by 9bdfbfcab7** (1230_030317_weapons-port3a, 1230_030319_weapons-port3b), which carries the cures. Not run any more here: nothing

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_brace.REPAIRED | 3800ebd5 | pass | 62 | 3.1 | 0 | 2 |
| test_brace | 3800ebd5 | **FAIL** rc=0 | 54 | 3.0 | 196 | 2 |
| test_every_script_loads.REPAIRED | 3800ebd5 | **FAIL** rc=1 | 150 | 3.2 | 5 | 2 |
| test_every_script_loads | 3800ebd5 | **FAIL** rc=1 | 139 | 3.1 | 200 | 2 |
| test_foe_throws.REPAIRED | 3800ebd5 | pass | 151 | 4.4 | 0 | 2 |
| test_foe_throws | 3800ebd5 | **FAIL** rc=1 | 169 | 4.4 | 22939 | 2 |
| test_net_flask.REPAIRED.again | 3800ebd5 | **FAIL** rc=1 | 159 | 5.1 | 0 | 0 |
| test_net_flask.REPAIRED | 3800ebd5 | **FAIL** rc=1 | 179 | 4.7 | 0 | 2 |
| test_net_flask | 3800ebd5 | **FAIL** rc=1 | 167 | 4.6 | 21205 | 2 |
| test_under_fire.REPAIRED.again | 3800ebd5 | **FAIL** rc=1 | 61 | 3.6 | 0 | 0 |
| test_under_fire.REPAIRED | 3800ebd5 | **FAIL** rc=1 | 66 | 3.6 | 0 | 2 |
| test_valley_under_fire.REPAIRED.again | 3800ebd5 | **FAIL** rc=1 | 51 | 3.2 | 0 | 0 |
| test_valley_under_fire.REPAIRED | 3800ebd5 | **FAIL** rc=1 | 48 | 3.2 | 0 | 2 |
| test_ws8b_species_hooks.REPAIRED | 3800ebd5 | pass | 100 | 3.7 | 0 | 2 |
| test_ws8c_lurk_lock.REPAIRED | 3800ebd5 | pass | 72 | 3.7 | 0 | 2 |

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

**test_every_script_loads.REPAIRED** @ 3800ebd5 (rc=1, 150 s)
```
SCRIPT ERROR: Parse Error: The function signature doesn't match the parent. Parent signature is "_set(StringName, Variant) -> bool".
SCRIPT ERROR: Parse Error: Invalid argument for "rows_of()" function: argument 1 should be "DelveBot" but is "Hand".
SCRIPT ERROR: Parse Error: Cannot find member "TELL_S" in base "res://world/dungeons/db/tests/test_db_boss_answers.gd".
SCRIPT ERROR: Parse Error: Invalid argument for "rows_of()" function: argument 1 should be "DelveBot" but is "Hand".
SCRIPT ERROR: Parse Error: Invalid argument for "rows_of()" function: argument 1 should be "DelveBot" but is "Hand".
FAIL ES0 3681 scripts load  [res://tools/visual_audit/place_film.gd, res://scenes/dungeon/tests/test_vault_warden_answers.gd]
```

**test_every_script_loads** @ 3800ebd5 (rc=1, 139 s)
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

**test_foe_throws** @ 3800ebd5 (rc=1, 169 s)
```
SCRIPT ERROR: Parse Error: Cannot infer the type of "g" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "w" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Function "chunks_of()" not found in base self.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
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
```

**test_net_flask.REPAIRED.again** @ 3800ebd5 (rc=1, 159 s)
```
CHECK FAIL NF12 and it is hot there 0
TEST net_flask FAIL (71 checks, 1 failed)
```

**test_net_flask.REPAIRED** @ 3800ebd5 (rc=1, 179 s)
```
CHECK FAIL NF12 and it is hot there 0
TEST net_flask FAIL (71 checks, 1 failed)
```

**test_net_flask** @ 3800ebd5 (rc=1, 167 s)
```
SCRIPT ERROR: Parse Error: Cannot infer the type of "g" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "w" variable because the value doesn't have a set type.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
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
```

**test_under_fire.REPAIRED.again** @ 3800ebd5 (rc=1, 61 s)
```
  [FAIL] BI2 of 20: steel 10, silver 25, a stone 10; on a beast steel 20, silver 20
```

**test_under_fire.REPAIRED** @ 3800ebd5 (rc=1, 66 s)
```
  [FAIL] BI2 of 20: steel 10, silver 25, a stone 10; on a beast steel 20, silver 20
```

**test_valley_under_fire.REPAIRED.again** @ 3800ebd5 (rc=1, 51 s)
```
  [FAIL] VF1 the cleaver goes 1.2 m to the one side and 1.1 to the other, is near after 7.9 s, not told after 8.2 (chase, chase)
  [FAIL] VF2 the shield comes on in 9.2 s, raised 77 % of the way, 0.00 m off the line
```

**test_valley_under_fire.REPAIRED** @ 3800ebd5 (rc=1, 48 s)
```
  [FAIL] VF1 the cleaver goes 1.2 m to the one side and 1.1 to the other, is near after 7.9 s, not told after 8.2 (chase, chase)
  [FAIL] VF2 the shield comes on in 9.2 s, raised 77 % of the way, 0.00 m off the line
```
