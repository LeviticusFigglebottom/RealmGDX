# Request 1223_142702_dungeons
- lane: dungeons
- branch: claude/prod-puzzles-by-hand
- commit: fddef41d0c1cdfcf2b8174f2124a03b32b303aaf
- suites: Replaces 1223_142436_dungeons (skip that one). Branch claude/prod-ladders, NOT the one this was sent from: git fetch origin claude/prod-ladders and check out its head 24682fd3f. Fresh import first. Only test_site_ladders: plain, with --plant=bare, and with --owed (LA4 red is expected there). Send its whole output, the indented lines too.
