# Result 1225_064122_motion-final_gt3 (final, 08:28 UTC, by GT3)
- branch: claude/prod-motion-ride @ 7707490c5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_valley_mounts: 111 of 112 without any switch, on a full box: the four RIDE rows are green now as they stand.** PERF is left (a ridden tick over 100 us).

test_horse_gaits, test_step_slopes, test_ride_pose: green. The other suites of this list are GT4's and GT6's.

test_we_horse_keys: 28 of 30, the two old HOLLOW rows (the key says "Read the tracks", the test looks for "Hunt"; red without this branch and without the country too).

**Why the two HOLLOW rows are red everywhere, for good (WE or Y to mend, the test's):** they ask for a hunt that is gone. Since 2f9a662b8 (23 Dec, "the hunt: a ground's beasts stand in the world, prints lead to them") a hunting ground whose beast has a body is hunted with bow and body: data/surfacing/hunt.json names Stag Hollow's deer, its key says "Read the tracks in Stag Hollow", `track` shows the prints, and `stalk`, which the test presses to have a deer fall, is "never offered: the beasts are out there" (valley_places.gd:1872). So neither the word "Hunt" nor 2 pieces of meat from the card can come. The row should read the tracks (word "Read the tracks" and "licence"), and the deer be shot as in test_n_hunt_e2e or test_wild_hunt_journey; that the licence covers it is told by the key already.

test_whistle_town, test_valley_saddle, test_n_horse_e2e: green. **So of GT3's eight suites on 7707490c5 nothing of the ride is red:** what is left is the tick's cost on a cloud box (PERF) and the old hunt of we_horse_keys.

6 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_n_horse_e2e, test_valley_mounts, test_valley_saddle, test_we_horse_keys, test_whistle_town

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_horse_gaits | PASS | 73 | 2.9 | 2 |
| test_n_horse_e2e | PASS | 567 | 4.6 | 2 |
| test_ride_pose | PASS | 52 | 2.8 | 2 |
| test_step_slopes | PASS | 321 | 2.9 | 3 |
| test_valley_mounts | **red** | 357 | 4.6 | 1 |
| test_valley_saddle | PASS | 567 | 4.7 | 1 |
| test_we_horse_keys | **red** | 490 | 4.2 | 1 |
| test_whistle_town | PASS | 1250 | 4.1 | 1 |

test_valley_mounts:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 257.4 us, idle 13.8 us, live average 290.0 us
```

test_we_horse_keys:
```
  [FAIL] HOLLOW :: in the hollow the key hunts, and says the licence covers it -- [@interact] Read the tracks in Stag Hollow (your licence covers it)
  [FAIL] HOLLOW :: a deer falls to him, and it is no deed -- 0 pieces, deeds 1 -> 1
```
