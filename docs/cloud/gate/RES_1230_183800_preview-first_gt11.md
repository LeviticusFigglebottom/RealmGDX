# Result 1230_183800_preview-first_gt11 (final, 19:22 UTC, by GT11)
- branch: claude/cloud-db-preview @ f777cb9e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **1 pass, 1 not**; SCRIPT ERROR lines, all runs: 1

**Taken by GT11, 18:42 UTC: test_sk_people_harm, test_quick_save_behind_play** (given back by GT5 at 18:37).

**test_quick_save_behind_play: GREEN on f777cb9e** (462 s, 8.8 GB, alone).
**test_sk_people_harm: not green in two runs, each time another single shot that does nothing; no rule of the game is shown broken.** (This replaces my line of 19:04, written before the repeat had ended.)
- Run 1, alone on the box: one red row, PH2 javelin. The townsman stood where he was put, 6.0 m off; the javelin was let go and met nothing at all ("met ? at null"). All other rows green, PH3 to PH9 too.
- Run 2, beside two others: that javelin hits (27.2, an Assault), all of PH2 to PH6 green. Then in PH7 the Flame does nothing to edyth_barrow, who is walking (at (1.5, 3.25, -0.26), 1.5 m off her spot), **and the test falls over itself**: test_sk_people_harm.gd:395 reads `r["f"]` of the row she does not have, SCRIPT ERROR, and it never ends.
- For the lane: guard :395 as PH2 is guarded; and why the javelin of run 1 went past a man who stood still at 6 m.
- **On claude/cloud-z-b11 e961322b PH2, the javelin, is red just as in run 1:** the same townsman (maelis_coin) stands still on his spot and nothing is heard of a blow. **So it is not the preview's own; it comes with cloud-z-b11.** The javelin missed in two of three runs, so it is a real thing to look at and no rare chance: a javelin thrown at a man who stands 6 m off.
- (That run on e961322b was killed for memory at 241 s, after its rows PH0 to the ones in the log; the javelin row had been told by then. It runs once more in full.)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_sk_people_harm | f777cb9e | **FAIL** rc=1 | 179 | 4.8 | 0 | 1 | 0 |
| test_quick_save_behind_play | f777cb9e | pass | 462 | 8.8 | 0 | 1 | 0 |
| test_sk_people_harm (again) | f777cb9e | **stopped: a SCRIPT ERROR, then silent** | 354 | 5.0 | 1 | 0 | 2 |
| test_sk_people_harm (on cloud-z-b11 e961322b) | e961322b | **killed, probably for memory: no verdict** | 241 | 4.5 | 0 | 0 | 2 |
| test_sk_people_harm (on cloud-z-b11 e961322b, once more) | e961322b | **FAIL** rc=1 | 183 | 4.8 | 0 | 1 | 2 |

**test_sk_people_harm** @ f777cb9e (rc=1, 179 s)
```
FAIL PH2 javelin wounds them, and it is an Assault  [{ "heard": [], "burning": false, "law": "", "state": "his day", "said": [], "hp": -1.0 }]
```

**test_sk_people_harm (again)** @ f777cb9e (rc=-9, 354 s)
```
SCRIPT ERROR: Invalid access to property or key 'f' on a base object of type 'Dictionary'.
```

**test_sk_people_harm (on cloud-z-b11 e961322b)** @ e961322b (rc=-9, 241 s)
```
FAIL PH2 javelin wounds them, and it is an Assault  [{ "heard": [], "burning": false, "law": "", "state": "his day", "said": [], "hp": -1.0 }]
```

**test_sk_people_harm (on cloud-z-b11 e961322b, once more)** @ e961322b (rc=1, 183 s)
```
FAIL PH2 javelin wounds them, and it is an Assault  [{ "heard": [], "burning": false, "law": "", "state": "his day", "said": [], "hp": -1.0 }]
```
