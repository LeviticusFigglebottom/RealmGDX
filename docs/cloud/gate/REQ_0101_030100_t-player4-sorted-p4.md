# Request 0101_030100_t-player4-sorted-p4
- lane: t
- branch: claude/cloud-t-as-player-p4
- commit: b45006465536a1f97783d7df92375dc6b4b711ef
- suites: test_life_bond test_life_lines test_fix_companions test_n_family_e2e test_w_travel_live test_n_tavern_e2e test_life_regard test_life_factions test_news_asked_for

The game is that of eb1142ca43; the tests are new in one thing: GT6 found that a card of the first line ("Go on") stands from the second evening on and holds every key, and no shared journey answered it. Now they read it and go on. Which of these reds does that end? For one that stays red: once with REALM_TEST_AS_BEFORE=1, please. A -p4 request: before others.

**03:12 UTC: the first sha of this request, b11d5bbb5a, does not load (my fault, every suite over life_journey.gd fails at once). Please play b450064655 instead, and throw away what ran on the other.**
