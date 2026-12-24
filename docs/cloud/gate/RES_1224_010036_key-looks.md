# Result 1224_010036_key-looks (part, 13 to come, by GT6)
- branch: claude/prod-key-looks @ 565484fc; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **18 pass, 3 red, 13 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 18

1 name(s) not on the branch, not run.

Taken by GT6, 24 December 01:07 UTC. The long suite test_site_puzzles_by_hand runs in parts: once over all places without PH6, then PH6 place by place (REALM_PZ_QUICK=1 with REALM_PZ_ONLY).

**test_z_audit2 ZA3:** 4 of 45 left on 565484fc, where b86fa50b had 6. All four stand 1.3 or 1.7 m before the door and 0.5 or 1.0 m to the side, turned 0.6 rad towards the player's chest; the door loses the key to the chest there. By reading, not by a trial: that is the commit's own rule ("until another thing in reach is what he looks at", `living_valley.gd`, end of `interact_candidates`), so rule and row contradict each other. Either the row leaves out places where he looks at the chest, or the door keeps the key on the whole step.

**test_valley_mounts PERF** is a timing that flips with load (three games beside); a number, no verdict on the branch.
test_z_audit2 runs again on 1bdac007, which changes that test alone; everything else here stays valid for it.
On 1bdac007 test_z_audit2 is green (the lane's new ZA3 row).
**PH6 s5_site_2 (the mine), and last_shift if it is red below:** known and not this branch's. Both were red the same way on the puzzles' own branch and were mended there by 936646bb (the keys-only player sees a secret wall); that commit is not in the trunk 37ceeb025, so not here either.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_z_audit2 | 565484fc | **FAIL** rc=1 | 257 | 4.3 | 0 |
| test_key_by_the_look | 565484fc | pass | 165 | 3.3 | 0 |
| test_every_script_loads | 565484fc | pass | 121 | 2.2 | 0 |
| test_valley_deeds_live | 565484fc | pass | 82 | 3.1 | 0 |
| test_key_as_told | 565484fc | pass | 102 | 3.0 | 0 |
| test_flagon_door | 565484fc | pass | 110 | 4.4 | 0 |
| test_valley_interact_pick | 565484fc | pass | 88 | 3.0 | 0 |
| test_interact_pick | 565484fc | pass | 2 | 0.0 | 0 |
| test_orientation_live | 565484fc | pass | 325 | 4.6 | 0 |
| test_z_first_hour | 565484fc | pass | 199 | 3.1 | 0 |
| test_martas_room | 565484fc | pass | 126 | 4.8 | 0 |
| test_items_valley_live | 565484fc | pass | 171 | 3.5 | 0 |
| test_first_morning | 565484fc | **NOT RUN** | 0 |  | 0 |
| test_valley_mounts | 565484fc | **FAIL** rc=1 | 271 | 3.6 | 0 |
| test_n_needs_e2e | 565484fc | pass | 229 | 3.4 | 0 |
| test_site_puzzles_by_hand (all_places_without_PH6) | 565484fc | pass | 530 | 3.0 | 0 |
| test_site_puzzles_by_hand (only_s1_) | 565484fc | pass | 185 | 3.0 | 0 |
| test_site_puzzles_by_hand (only_s2_) | 565484fc | pass | 299 | 3.0 | 0 |
| test_site_puzzles_by_hand (only_s3_) | 565484fc | pass | 217 | 2.9 | 0 |
| test_site_puzzles_by_hand (only_s4_) | 565484fc | pass | 275 | 2.9 | 0 |
| test_site_puzzles_by_hand (only_s5_) | 565484fc | **FAIL** rc=1 | 307 | 3.2 | 0 |
| test_z_audit2 (mended_row) | 1bdac007 | pass | 247 | 4.3 | 0 |

**test_z_audit2** @ 565484fc (rc=1, 257 s)
```
FAIL ZA3 on the Flagon's step the words are the door's own  [4 of 45 other: ["1.3/0.5/0.6 \'[@interact] Open your chest\'", "1.3/1.0/0.6 \'[@interact] Open your chest\'", "1.7/0.5/0.6 \'[@interact] Open your chest\'", "1.7/1.0/0.6 \'[@interact] Open your chest\'"]]
```

**test_first_morning** @ 565484fc (rc=-2, 0 s)
```
no such suite on this commit
```

**test_valley_mounts** @ 565484fc (rc=1, 271 s)
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 112.0 us, idle 5.4 us, live average 170.7 us
SUMMARY 111/112
```

**test_site_puzzles_by_hand (only_s5_)** @ 565484fc (rc=1, 307 s)
```
  [FAIL] PH6 s5_site_2 mine: 1 puzzles, 20 rooms, 7 min -- ["pz0 counterweight_scales L0 L0R05"] [] (66969 ms)
SUMMARY: 22/23 PASS, 1 FAIL
```

**Free for all:** the 13 parts still to come (s6_ to s12_ and the six places) are given back unbegun, 24 December 19:08 UTC. All of them are green on claude/prod-puzzles-by-hand 162dd335, so ask the lane first whether they are still wanted here.
