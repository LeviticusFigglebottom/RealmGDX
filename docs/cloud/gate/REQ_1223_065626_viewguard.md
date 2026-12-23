# Request 1223_065626_viewguard
- lane: viewguard
- branch: claude/prod-weapons-view-guard
- commit: f1417267ebd2ed031a7608f48d4d6e15157959b3
- suites: test_view_defence test_rig test_combat_rules test_bout_and_guard test_vault_fight test_db_boss_answers

1. test_view_defence, its whole output please (a table of all weapons).
2. The guard of the 25 bosses, in three parts, one after another or beside each other, all G| lines as they are:
   godot --headless --path game --script res://world/dungeons/db/tests/measure_boss_views.gd -- --only_guard=1 --part=1/3   (2/3, 3/3)
   About 15 meetings a blow, so far shorter than the full measure of 1223_063307_bossviews, which goes on as it is.
3. The other suites.
