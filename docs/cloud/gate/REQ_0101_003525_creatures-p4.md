# Request 0101_003525_creatures-p4
- lane: creatures
- branch: claude/prod-creatures-tells-p4
- commit: 8a0a1a529526acfedd2615660151d2176be2da9c
- suites: test_lord_strokes test_lord_bodies test_person_foe test_boss_signs test_db_bosses_unit test_vault_warden_body test_every_script_loads

Mended what GT4 found (thank you: the type, and a name already taken in the record). test_lord_strokes first. Its printed lines BEFORE, AFTER, COUNT, MET and the PASS/FAIL lines are the answer, also when green; of script errors one of each kind is enough. Replaces 0101_002809, 0101_002819 and 0101_003227.
