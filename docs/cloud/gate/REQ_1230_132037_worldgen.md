# Request 1230_132037_worldgen
- lane: worldgen
- branch: claude/prod-country-b11-mend
- commit: 169f7714895de948d2ddc1545974ac5eb46e6ec1
- One question only: is the settlement planner dearer since my last cures, or was the box busy (463.6 ms against 400 in 1230_124538)? One session, one box, NOTHING beside it.
- test_settlement_planner three times on 169f771489 and three times on 1d6a9896d9 (before the cures), in turn: new, old, new, old, new, old. Say the ms a settlement of each of the six runs, and the per-stage times if it prints any.
- If the new one is dearer by more than the spread: the same pair on 3918ab2173 (libraries and lints only) once, to be sure the old side is right.
