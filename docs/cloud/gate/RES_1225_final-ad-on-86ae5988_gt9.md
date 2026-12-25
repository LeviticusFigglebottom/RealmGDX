# Result 1225_final-ad-on-86ae5988_gt9 (complete, by GT9)
- branch: claude/cloud-z-final @ 86ae5988; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 8

**Taken by GT9, 21:07 UTC, from the parts a and d of cloud-z-final, by the lead's word: test_hamlet_play, and after it , test_wide_bodies; on 86ae59887.** What is not named here is free.

f1d0b415 is not in 86ae59887 either: test_town_life_journey is run plain first, and then with that one line laid over it in my own tree, so that its verdict on the game is known.
test_n_evening_e2e and test_town_life_journey: GT6 has them; test_wide_bodies: GT10. Not begun here.
21:38 UTC: test_town_life_journey plain is taken here after all, GT6 has freed it.
21:48 UTC: test_valley_mounts twice, alone on the box, for its PERF row (GT8 had 135 us beside other suites, no judgement).

**In short, 21:58 UTC, on 86ae59887:**
- **test_hamlet_play green** (1928 s).
- **test_town_life_journey: plain it is red as foretold** (TJ5a, then the SCRIPT ERROR at :103, cut by the runner); **with the one line of f1d0b415 it is green, 24 of 24, 0 SCRIPT ERROR** (177 s; local copy). So the game is in order and only the test's line is missing in this head.
- **test_valley_mounts, twice alone on the box: 110 of 112 both times.** PERF: a ridden tick 127.9 and 137.9 us of 100. Plain 267183680, alone too, has 137.4: **not the join's**, and this box is slower than the one the limit was made on. **MAUD "beside her (not at the rail) the prompt is to talk with her": red 2 of 2 here, green on plain 267183680 (1 of 1).** GT8 had it green on d2183722, which is the same game but for one line in another test, and GT10 had it red on motion-strap4: so it comes and goes, and came with the mount. The key at her side does open her talk (the next MAUD rows are green in the same runs); only the words shown first are not hers. For motion. Batch 10's plain head was run once only.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_hamlet_play | 86ae5988 | pass | 1928 | 5.5 | 0 |
| test_zz_tlk | 86ae5988 | pass | 177 | 4.8 | 0 |
| test_town_life_journey (plain) | 86ae5988 | **CUT at 529 s** | 529 | 4.9 | 1 |
| test_valley_mounts (alone1) | 86ae5988 | **FAIL** rc=2 | 180 | 4.6 | 0 |
| test_valley_mounts (alone2) | 86ae5988 | **FAIL** rc=2 | 180 | 4.7 | 0 |
| test_valley_mounts (base-alone) | 26718368 | **FAIL** rc=1 | 202 | 5.0 | 0 |

**test_town_life_journey (plain)** @ 86ae5988 (rc=-9, 529 s)
```
broken off at the SCRIPT ERROR below, stopped after 7 silent minutes
```

**test_valley_mounts (alone1)** @ 86ae5988 (rc=2, 180 s)
```
  [FAIL] MAUD :: beside her (not at the rail) the prompt is to talk with her
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 127.9 us, idle 5.0 us, live average 145.6 us
SUMMARY 110/112
```

**test_valley_mounts (alone2)** @ 86ae5988 (rc=2, 180 s)
```
  [FAIL] MAUD :: beside her (not at the rail) the prompt is to talk with her
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 137.9 us, idle 5.2 us, live average 144.0 us
SUMMARY 110/112
```

**test_valley_mounts (base-alone)** @ 26718368 (rc=1, 202 s)
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 137.4 us, idle 4.8 us, live average 128.9 us
SUMMARY 111/112
```
