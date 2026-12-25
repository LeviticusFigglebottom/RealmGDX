# Result 1225_final-ad-on-86ae5988_gt9 (complete, by GT9)
- branch: claude/cloud-z-final @ 86ae5988; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 8

**Taken by GT9, 21:07 UTC, from the parts a and d of cloud-z-final, by the lead's word: test_hamlet_play, and after it , test_wide_bodies; on 86ae59887.** What is not named here is free.

f1d0b415 is not in 86ae59887 either: test_town_life_journey is run plain first, and then with that one line laid over it in my own tree, so that its verdict on the game is known.
test_n_evening_e2e and test_town_life_journey: GT6 has them; test_wide_bodies: GT10. Not begun here.
21:38 UTC: test_town_life_journey plain is taken here after all, GT6 has freed it.
21:48 UTC: test_valley_mounts twice, alone on the box, for its PERF row (GT8 had 135 us beside other suites, no judgement).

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
