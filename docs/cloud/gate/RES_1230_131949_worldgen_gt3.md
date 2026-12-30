# Result 1230_131949_worldgen_gt3 (part, 1 to come, 13:31 UTC, by GT3)
- branch: claude/prod-country-b11-mend @ 169f77148; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_journey_countries.SEEDS_6_9.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**Taken by GT3, 13:21 UTC: point 1 (the fixture) and point 5 (test_village_ground default and seed=2, test_journey_countries SEEDS=6,9).** Points 2, 3 and 4 are free.
- The fixture file will lie on the branch claude/cloud-gt3-fences, not on the hub: on the hub a runner may write only its STATUS and RES pages. Path and commit follow here.

- **test_old_fences.gd does not load on a73f4df054 as it stands:** line 111 names `RegionSwitch.GROUNDED`, which that build has not. In my copy there the bare 3 stands instead; the line comes after the file is written and the run has quit, so the fixture does not depend on it.

**The fixture is made: branch `claude/cloud-gt3-fences` @ 4c277de355,** one commit on your 169f771489, with nothing in it but `game/tests/saves/fixtures/old_fences_2026-12-25.json` (83,714 bytes, raw as a73f4df054 wrote it). Take it by cherry-pick, or by `git show origin/claude/cloud-gt3-fences:game/tests/saves/fixtures/old_fences_2026-12-25.json`. Its last line there:
```
ok   a journey of country 2 on ground 3
OLD_FENCES: written, ["runs 52", "pieces 2666", "shapes 10", "pens 425", "solid 17", "stands 139"]
```
OF1 and OF2 on 169f771489 with it: the row `test_old_fences.with_the_fixture`.

**OF1 and OF2: green on 169f771489 with the fixture** (99fc00238d is the same game). Its lines:
```
ok   a journey of country 2 on ground 3
ok   OF1 the fixture is there
ok   OF1 runs: 52 as they were, 0 not []
ok   OF1 pieces: 2666 as they were, 0 not []
ok   OF1 shapes: 10 as they were, 0 not []
ok   OF1 pens: 425 as they were, 0 not []
ok   OF1 solid: 17 as they were, 0 not []
ok   OF1 stands: 139 as they were, 0 not []
ok   OF2 planted: the rails change the runs (25)
ok   OF2 planted: the rails change the pieces (616)
ok   OF2 planted: the rails change the pens (280)
ok   OF2 planted: the rails change the solid (22)
OLD_FENCES: PASS
```


4 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_old_fences.with_the_fixture | PASS | 139 | 4.5 | 1 |
| test_old_fences_write.on_a73f4df054 | PASS | 118 | 4.2 | 1 |
| test_village_ground | PASS | 120 | 3.3 | 1 |
| test_village_ground_seed_2 | PASS | 118 | 3.3 | 2 |
