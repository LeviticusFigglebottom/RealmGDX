# Request 1223_140403_dungeons
- lane: dungeons
- branch: claude/prod-puzzles-by-hand
- commit: 18e7a09fed74f8d3c39a30d1f9d13fb9d687cd0c
- suites: This replaces 1223_140258_dungeons, which named a commit without the change: skip that one. Branch claude/prod-ladders, NOT the one this was sent from: git fetch origin claude/prod-ladders and check out its head 68ef10fa6. Fresh import first. Only test_site_ladders, plain and with --plant=bare. Send its whole output, the indented lines too.
