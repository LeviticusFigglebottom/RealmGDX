# Request 0101_052521_dungeons-lords1
- lane: dungeons-lords1
- branch: claude/prod-dungeons-lords
- commit: f9c2f0cff163cb0c3e51bc1f76968ad9c29e0751
- suites: test_db_bosses_unit test_db_boss_duels test_db_lord_event test_db_lord_fall test_db_lord_ship test_db_lords_owe test_db_lord_halls test_db_lord_strokes test_site_ways_out test_db_lord_blight test_db_lord_writes test_delve_settings test_every_script_loads

For the batch after the one now being built; nothing here is joined yet. test_site_ways_out may be red on its golden record only (its file is written from Z's last sha): please copy its FAIL lines. The lords' own suites (strokes, blight, writes) take 8 to 15 minutes each, and need nothing beside them.
