# Result 1225_043721_perf-life8_gt6 (part, 3 to come, by GT6)
- branch: claude/prod-perf-life8 @ c93964e1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_every_script_loads, test_wild_country_places, test_wild_country_nests, test_places_apart, test_wild_places_data, 04:39 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | c93964e1 | pass | 114 | 3.0 | 0 |
| test_wild_country_nests | c93964e1 | **FAIL** rc=1 | 411 | 4.9 | 0 |

**test_wild_country_nests** @ c93964e1 (rc=1, 411 s)
```
FAIL WN1 they keep their rules on the real country  [live lairs known true, faults ["country_saiga_flats: place"]]
PASS WN6 no SCRIPT ERROR; walked by keys (no teleport); never fell through the world  [errors 0 [] | how { "keys": 63, "step": 0, "tp": 0, "code": 0 } | FallNet respawns 0]
```
