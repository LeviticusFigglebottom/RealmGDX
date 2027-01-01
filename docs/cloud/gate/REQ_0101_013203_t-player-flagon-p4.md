# Request 0101_013203_t-player-flagon-p4
- lane: t
- branch: claude/cloud-t-as-player-p4
- commit: 3260f0880a010acae3d2dba91efe97c7d5bc9d6f
- suites: test_killing_in_the_hall test_flagon_door test_flagon_own_hall test_flagon_upper test_flagon_look test_flagon_night_counts test_martas_room test_inn_purse test_inn_town test_n_own_bar

**By the lead's order of 1 January, before all else: it can hold the one next build.** cloud-z-p4's tip eba0ed5446 with QUESTS' newest, and every shared journey of the tests now begins as a player's does: the new hall, one word at the Flagon's door. Small answers as they come, please, one suite at a time.
For a red suite: play it once more with REALM_TEST_AS_BEFORE=1 in the environment (the same tree with the old beginning) and give both verdicts with the failing lines. That tells whether the hall is the cause.
