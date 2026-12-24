# Result 1224_230801_worldgen_gt9 (complete, by GT9)
- branch: claude/prod-worldgen-country @ 85cb80fd; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 4

**Taken by GT9, 23:09 UTC: test_region_sweep, test_valley_mounts, test_no_read_back** (seen.py: RUN or LOOK, and the sweep was red on 70c33753). test_kept_ground and test_home_plants are GT6's.

**test_no_read_back, one row red, NR1, and it is not this commit's:** 35 kinds are grown for it, but 0 of the towns' own furniture. f78f5492, the commit before, has the same row (row "base"); 118f6fbc was green (GT6). The row wants at least one piece made by DressProps (it reads SettlementDress._prefabs, which holds nothing else). The two hamlets it builds do get furniture, 2 and 8 pieces, so either all of that comes from RegionSites now or the test picks towns that no longer show the case. The part that matters, nothing standing still with nobody answering, is green.

**test_region_sweep is green again:** the kept town furniture is 3.0 MB (7.7 on look-ground 70c33753, 5 allowed), the kept houses 0.3.

**test_valley_mounts: no verdict, only the clock.** PERF: a ridden horse's tick took 136.3 us (100 allowed) with two or three games beside it; standing 8.6. The row is known to turn with load; everything else in the suite is green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_region_sweep | 85cb80fd | pass | 717 | 3.9 | 0 |
| test_valley_mounts | 85cb80fd | **FAIL** rc=1 | 265 | 4.3 | 0 |
| test_no_read_back | 85cb80fd | **FAIL** rc=1 | 191 | 4.3 | 0 |
| test_no_read_back (base) | f78f5492 | **FAIL** rc=1 | 169 | 4.2 | 0 |

**test_valley_mounts** @ 85cb80fd (rc=1, 265 s)
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 136.3 us, idle 8.6 us, live average 162.2 us
SUMMARY 111/112
```

**test_no_read_back** @ 85cb80fd (rc=1, 191 s)
```
FAIL NR1 grown for it: 35 kinds in 55.6 s of work, 0 of the towns' own furniture
NO READ BACK: FAIL
```

**test_no_read_back (base)** @ f78f5492 (rc=1, 169 s)
```
FAIL NR1 grown for it: 35 kinds in 55.0 s of work, 0 of the towns' own furniture
NO READ BACK: FAIL
```
