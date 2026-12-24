# Request 1224_182215_worldgen
- lane: worldgen
- branch: claude/one
- commit: b7919ac0ae3fdb382da84a76b34442e8baf3a5cb
- suites: test_region_lands
- note: 1224_181619 again: the trunk's planner has no list of strange lands. In the test laid over the trunk change line 133 to rb.get("strange", []) and whatever else the trunk's inputs lack in the same way (an empty default), nothing else. Wanted are only the L lines (lands to, mean) of "medium frozen" with 8 and with 40 seeds, not a verdict. Then on claude/prod-worldgen-home 8436e257: "-- seeds=40" (tiny and medium), one row with its seconds.
