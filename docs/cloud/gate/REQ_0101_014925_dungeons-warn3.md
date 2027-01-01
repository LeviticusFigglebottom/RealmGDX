# Request 0101_014925_dungeons-warn3
- lane: dungeons-warn3
- branch: claude/prod-dungeons-warning
- commit: 069d9e52e9e80d3b478fb00cd02b48089eb89410
- suites: test_delve_settings test_db_first_room test_every_script_loads

Takes the place of 0101_013135_dungeons-warn and 0101_013944_dungeons-warn2, whose commits are out of date (952abafa5a has a red I know, DS07): run this one only. Wanted for the one next build, so early please. test_db_first_room took more than 400 s on the PC.
