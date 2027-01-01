# Request 0101_013135_dungeons-warn
- lane: dungeons-warn
- branch: claude/prod-dungeons-warning
- commit: 76b734e8090bd3751aa3c10165d091778a374e10
- suites: test_db_first_room test_delve_settings test_every_script_loads

The reading at a dungeon's mouth. test_db_first_room took more than 400 s on the PC; FR3 is the row that matters.
