# Result 1231_194048_quests-i_gt6 (complete, by GT6)
- branch: claude/prod-quests-p4 @ a676663a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: suites test_orientation_card_moves_on, test_orientation_never_sticks, test_orientation_save_and_multislot, 19:42 UTC. **What is not named here is free.**

**test_orientation_save_and_multislot on a676663a: 8 of 11; the three reds (OS01, OS02 twice) are one: 60 coppers paid where the test asks for 100.** `_finish` pays the captain's 40 only with the fact `crag` (all three dead), and the test's step "crag" (line 18) sets `gorm` alone, the one man. If that is what the game should do, the cure is `["crag"]` in line 18 (`set_fact` sets `gorm` with it). It runs so now in my own tree, nothing pushed: the row "line_18_crag". **Yours to say: who has killed only Gorm and brings Wilkin home gets 60, not 100. Is that meant?**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_orientation_card_moves_on | a676663a | pass | 215 | 4.8 | 0 |
| test_orientation_never_sticks | a676663a | pass | 72 | 3.5 | 0 |
| test_orientation_save_and_multislot | a676663a | **FAIL** rc=1 | 72 | 3.5 | 0 |
| test_orientation_save_and_multislot (line_18_crag) | a676663a | pass | 64 | 3.5 | 0 |

**test_orientation_save_and_multislot** @ a676663a (rc=1, 72 s)
```
CHECK FAIL OS01 chained 8-reload walkthrough reaches ST_COMPLETE with exact +100 cp reward ["complete", 60]
CHECK FAIL OS02 only the one who brought him home is paid [0, 60, 0]
CHECK FAIL OS02 3-slot RLMSAVE round-trip preserves every slot's exact orientation state & purse 
TEST orientation_save_and_multislot FAIL (11 checks, 3 failed)
```

test_orientation_save_and_multislot (line_18_crag) @ a676663a, lines asked for:
```
CHECK ok   OS01 boot ValleySession cleanly 
CHECK ok   OS01 the line is offered and begun 
CHECK ok   OS01 all 8 steps survive Format-3 RLMSAVE save -> fresh reload -> advance []
CHECK ok   OS01 chained 8-reload walkthrough reaches ST_COMPLETE with exact +100 cp reward ["complete", 100]
CHECK ok   OS02 boot 3-slot ValleySession [0, 1, 2] 
CHECK ok   OS02 3 slots stand at three places at once ["crag", "complete", true, "flagon"]
CHECK ok   OS02 only the one who brought him home is paid [0, 100, 0]
CHECK ok   OS02 3-slot RLMSAVE round-trip preserves every slot's exact orientation state & purse 
CHECK ok   OS03 let go, saved and read again: once, unpaid, and he may still say yes []
CHECK ok   OS04 G-40 onboarding pacing telemetry verifies <=1800s first-consequence gate per slot [420, -1]
CHECK ok   OS04 zero orphan nodes leaked across all orientation sessions [0, 0]
TEST orientation_save_and_multislot PASS (11 checks, 0 failed)
```
