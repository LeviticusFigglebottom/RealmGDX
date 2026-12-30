# Result 1229_235230_weapons-warden_gt12 (complete, by GT12, 03:07 UTC)
- branch: claude/prod-weapons-port-1229 @ 3800ebd51c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **0 pass, 0 not, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

Run on the branch's tip 3800ebd51c, which contains the commit asked for. Suites that several requests of this branch name run once: every_script_loads, under_fire in port2; site_break, shut_leaf in doors; arrow_stock, combat_live_rules in arrows; shut_door in trees (RES_1229_23*_gt12.md).
**The branch does not compile at 3800ebd51c, its tip.** Five breaks, 1 to 3 in the game itself:
1. `valley_site_dungeons.gd:1362` calls `chunks_of(lo, hi)`, which no file of this branch has. It came in with 2e7a13e21c (doors); the function is from the Moments work and was not ported (see 3601d96885, valley_site_dungeons.gd:1116). So every commit since a1cd807e57 has it. `ValleySiteDungeons` and all that needs it do not load.
2. `arrow_stock.gd:67`, `var g := gear.gear`: since 3800ebd51c `gear` is an `Object`, so the type cannot be inferred.

Cure, tried here: `var g: PlayerGear = gear.gear`, and `chunks_of` taken over from 3601d96885 as it stands there. Rows named **.REPAIRED** ran on 3800ebd51c with cures 1 to 3 and nothing else: they tell what the tests say once it compiles, and are no pass for the commit. Rows without it ran on the commit itself.

3. (3b509f5b18, warden) `vault_warden_fight.gd:127` sets `met`, which `DbBossLive` has on claude/prod-weapons-answers (c662a11fab, line 58: he is not shot past his first phase before somebody stood in his room) and not here. Tried here: only `var met := false` in VaultWardenFight, so it compiles; the rule itself is NOT ported.
4. (same commit) `test_vault_warden_answers.gd` wants `TELL_S` and `rows_of(Hand, ...)` of the newer `test_db_boss_answers.gd` (249a2418d6, claude/prod-weapons-answers): it cannot load and was not run.
5. (dd45aaa1fd, place) `tools/visual_audit/place_film.gd:56`: its `_set(foe, me)` has the name of an engine method with another signature; it needs another name.

All five are what `test_every_script_loads` says on 3800ebd51c (RES_1229_230624_weapons-port2_gt12.md). Points 3 to 5 stay red there with .REPAIRED as far as they are not mended.

**03:06 UTC: superseded by 9bdfbfcab7** (1230_030317_weapons-port3a, 1230_030319_weapons-port3b), which carries the cures. Not run any more here: test_vault_warden.REPAIRED test_vault_warden_body.REPAIRED test_db_bosses_unit.REPAIRED test_db_boss_answers.REPAIRED test_big_foe_camera.REPAIRED test_wave8_dungeon_hazards.REPAIRED test_vault_journey.REPAIRED test_vault_crypt_walk.REPAIRED

