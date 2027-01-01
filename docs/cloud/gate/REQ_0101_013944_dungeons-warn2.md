# Request 0101_013944_dungeons-warn2
- lane: dungeons-warn2
- branch: claude/prod-dungeons-warning
- commit: 952abafa5afed70c21d266983819a7b8414303f4
- suites: test_db_first_room test_delve_settings test_every_script_loads

Takes the place of 0101_013135_dungeons-warn (that commit is out of date: run this one only). The lead wants it in the one next build, so please early. test_db_first_room took more than 400 s on the PC.
