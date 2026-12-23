# Request 1223_063307_bossviews
- lane: bossviews
- branch: claude/prod-weapons-both-views
- commit: ac0fc4258d358227c633b68beef41dcb7bad9cf8
- suites: test_db_boss_answers test_vault_warden_answers:--player-session test_db_bots measure_boss_views

Two requests in one, please before the long arms2 pieces:
1. The tests test_db_boss_answers, test_vault_warden_answers and test_delve_bots (if there is one of that name, else leave it), as usual. The bots now parry by the player's own rule, so test_db_boss_answers may turn red: the rows say why, please give them back.
2. A measure, not a test: game/world/dungeons/db/tests/measure_boss_views.gd, first alone with -- --only=barrow_king (is it sound? how long?), then in parts side by side: -- --part=1/6 to 6/6, a limit of 60 minutes each. Please give back all V|, S| and [PASS]/[FAIL] lines and each part as soon as it is there. A red row there is a finding, not a fault.
