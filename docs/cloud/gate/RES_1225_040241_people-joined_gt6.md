# Result 1225_040241_people-joined_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-people-places @ 6c50e647; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_every_script_loads, test_place_folk, test_place_folk_walk, test_land_dress, test_in_stocks, test_skirts, test_finished_houses, test_figures, test_cover, 04:04 UTC. **What is not named here is free.**

**test_skirts, 112 of 113; the cloth is better, the planted fault has gone too small.** Red is only "planted, thighs a fifth wider are caught": 5 mm, more than 6 wanted (test_skirts.gd:137); it was 14 mm on 5c76c3f2. The seven real rows beside it gained the same 7 to 11 mm: the thighs are now 14 to 21 mm inside the dress, 7 to 13 before. By reading that is 04205ae3 ("Under a skirt the thigh's head keeps within the cloth", figure_body.gd), not tried by taking it out. The plant wants more width (say 1.3), not the body a change.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 6c50e647 | pass | 155 | 2.6 | 0 |
| test_place_folk | 6c50e647 | pass | 116 | 2.9 | 0 |
| test_land_dress | 6c50e647 | pass | 46 | 2.6 | 0 |
| test_in_stocks | 6c50e647 | pass | 48 | 2.6 | 0 |
| test_skirts | 6c50e647 | **FAIL** rc=1 | 141 | 2.6 | 0 |
| test_finished_houses | 6c50e647 | pass | 80 | 3.3 | 0 |
| test_figures | 6c50e647 | pass | 42 | 2.6 | 0 |
| test_cover | 6c50e647 | pass | 137 | 2.6 | 0 |

**test_skirts** @ 6c50e647 (rc=1, 141 s)
```
    x planted, thighs a fifth wider are caught (5 mm)
SKIRTS: 113 checks, 1 failed
```
