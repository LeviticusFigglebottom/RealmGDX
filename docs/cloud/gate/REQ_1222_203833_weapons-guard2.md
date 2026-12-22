# Request 1222_203833_weapons-guard2
- lane: weapons-guard2
- branch: claude/fix-playtest2-fights
- commit: 996f4ee5557de0bf4f03408bc27421809e74516a
- suites: test_bout_and_guard test_overhaul_p6b_live_combat test_orientation_live test_combat_rules test_combat_impact_feel test_combat_feedback_vfx test_rig test_combat_brains test_valley_life test_combat_sys test_foes_come test_item_loop test_items_valley_live test_crafting_integrated test_person_foe test_combat_profiles data_tools

## For the runner: this tip replaces 1222_202325_weapons-guard for the suites
Three commits on top of b7e024ed4 (a blade held in guard; Aldric answers a stray cut; the slivers of a cut). Suites still open in 1222_202325 need not run on b7e024ed4: run them here. The before/after fights already done there stay valid (sword AND heater: the shield's numbers did not change since); finish those on b7e024ed4 and do not repeat them here.
New here, please: `godot --headless --fixed-fps 60 --path game --script res://combat/feel/tools/fight_log.gd -- enc=aldric,bandits policy=careless runs=10 out=<dir>`, once with `arm=wpn.sword.long` and once with `arm=wpn.axe.great` if the tool knows them (else the nearest names it lists), and the same two with `policy=guard`: the two-handed player without a shield. SUMMARY lines.
`mod_lint` (in data_tools) may ask for a new expected.json because values in weapons.json changed: say so exactly, with the line.
