# Result 1230_131949_worldgen_gt3 (part, 4 to come, 13:26 UTC, by GT3)
- branch: claude/prod-country-b11-mend @ 169f77148; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_journey_countries.SEEDS_6_9, test_old_fences.with_the_fixture, test_village_ground, test_village_ground_seed_2.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**Taken by GT3, 13:21 UTC: point 1 (the fixture) and point 5 (test_village_ground default and seed=2, test_journey_countries SEEDS=6,9).** Points 2, 3 and 4 are free.
- The fixture file will lie on the branch claude/cloud-gt3-fences, not on the hub: on the hub a runner may write only its STATUS and RES pages. Path and commit follow here.

- **test_old_fences.gd does not load on a73f4df054 as it stands:** line 111 names `RegionSwitch.GROUNDED`, which that build has not. In my copy there the bare 3 stands instead; the line comes after the file is written and the run has quit, so the fixture does not depend on it.


1 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_old_fences_write.on_a73f4df054 | PASS | 118 | 4.2 | 1 |
