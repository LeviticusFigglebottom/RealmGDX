# Result 1225_065505_worldgen_gt6 (complete, by GT6)
- branch: claude/prod-worldgen-kept-nine @ e45374de; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: suites test_wild_country_nests, test_wild_country_places, test_places_apart, 06:57 UTC. **What is not named here is free.**

**test_wild_country_nests 8 of 8: WN1 is mended,** no den stands too near a camp's other ground any more. test_places_apart green.

**test_wild_country_places 8 of 8** (its first run was cut off by a restart of the container; this is the second, whole).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_wild_country_nests | e45374de | pass | 405 | 4.8 | 0 |
| test_wild_country_places | e45374de | pass | 1114 | 5.1 | 0 |
| test_places_apart | e45374de | pass | 114 | 3.1 | 0 |

