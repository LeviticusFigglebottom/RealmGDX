# Request 1225_175653_dungeons
- lane: dungeons
- branch: claude/prod-bot-key
- commit: 1d5fb96a9b8a630f7553810b3d0ef3c2beac8108
- suites: First, 5 minutes: test_site_puzzles_by_hand REALM_PZ_QUICK=1 REALM_PZ_ONLY=s1_site_12 REALM_BOTS_VERBOSE=1 (is the tower played to its end with the bot mended? the last 40 lines if red). Only if that is green: the same suite with REALM_PZ_ONLY=s1_, s2_, s5_, s9_, s12_ (the bot chooses his ways otherwise now), and test_db_bots if there is a suite of that name. The known PH1 plate4 does not count.
