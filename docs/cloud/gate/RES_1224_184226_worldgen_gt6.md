# Result 1224_184226_worldgen_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-worldgen-country @ 86450d4b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

GT6 takes the last three rows of 1224_184226_worldgen from GT3, 24 December 18:44 UTC: test_far_water, test_hamlets_whole, test_home_land_climate. **The six rows above them stay with GT3.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_far_water | 86450d4b | **FAIL** rc=1 | 127 | 2.2 | 0 |

**test_far_water** @ 86450d4b (rc=1, 127 s)
```
FAIL world 1: water of the near ground with no far water within 4 m of it: 340 of 12154 samples
FAIL world 2: water of the near ground with no far water within 4 m of it: 187 of 10674 samples
FAR WATER: 2 FAILED (12 checks)
```
