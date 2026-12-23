# Request 1223_045220_standstill
- lane: standstill
- branch: claude/fix-barrow-stalemates
- commit: 38659a5670c05d3593bfa0cf773f717b274ac837
- suites: test_barrow_no_standstill test_barrow_end test_barrow_keeps_him test_barrow_mouth test_barrow_nowhere_safe test_barrow_halls test_barrow_ways_round test_foes_come test_every_foe_hurts test_bare_foes_aim test_ws8b_valley_barrow test_ws8_valley_dungeon_combat test_ws8b_barrow_save test_ws8_dungeon_occupants test_site_dungeon_play test_bestiary_integrated test_combat_rules test_rig test_two_players test_defeat_order

Please run first, before anything longer.
A. On the branch's commit: every suite in the line.
B. On branch claude/check-standstill-bare, commit 96cc98184d4bbd2064b50c19d11139b67c0382dc (the build before the repair plus only the new test): test_barrow_no_standstill alone. It is EXPECTED to be red there. Please give every ST line of both in full, word for word, the numbers matter: ST3 says which of the player's own actions gets them out.
For any red in A, say whether it is red on 11e4f018e too.
