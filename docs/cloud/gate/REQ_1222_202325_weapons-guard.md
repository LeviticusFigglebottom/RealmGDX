# Request 1222_202325_weapons-guard
- lane: weapons-guard
- branch: claude/fix-playtest2-fights
- commit: b7e024ed4b9daa1d44a85d70b511faa362bcee88
- suites: test_bout_and_guard test_overhaul_p6b_live_combat test_orientation_live test_combat_rules test_rig test_combat_brains test_valley_life test_combat_sys test_foes_come test_item_loop test_items_valley_live test_crafting_integrated test_person_foe test_combat_profiles data_tools

## For the runner: the guard, before and after (please before the wide suites)
Two commits of the same branch: BEFORE = `7913eaf7e` (only the measuring tool changed), AFTER = this request's commit.
On each: `godot --headless --fixed-fps 60 --path game --script res://combat/feel/tools/fight_log.gd -- enc=aldric,bandits,spider policy=P runs=10 out=<dir>` with P = `careless`, then `guard`, then `skilled` (three runs a commit, parallel is fine; the arm stays the default, sword and heater). Give the SUMMARY lines; I need win_rate, mean_time_s, mean_hp_left and guard_breaks_per_fight by enc and policy.
Then, on AFTER only, QA's own drivers (copy them in, do not commit them: `git checkout origin/claude/cloud-qa-pt2 -- game/tests/qa/pt2`): `pt_fights.gd -- only=yard`, `pt_fights.gd -- only=wolves`, `pt_fights.gd -- only=crag`, `pt_barrow.gd -- style=guard`. Give the DUELS block of each and the barrow's "downs". They run on real time: one at a time beside other jobs, or the reaction times are wrong. The yard's drivers expect a bout to go on after the hero is down; it now ends, that is the repair.
