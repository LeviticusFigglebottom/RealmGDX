# Result 1225_001617_cloud-y-bodies-second_gt4 (final)
- branch: claude/cloud-y-bodies88 (by Y's word of 03:12 UTC; it holds 760f0e99 whole); run on 3a3140e7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 4 pass, 1 not green; SCRIPT ERROR 0

Runs on 3a3140e7, as Y asked in INBOX_GT4. test_wild_country_places is left out: 8 of 8 with Y.

**test_beast_places: only BP10, which the lane announced.**

**test_we_places_journey: cannot begin on 3a3140e7; stopped here by hand after 33 minutes, no verdict.** Seed 5's country has no windmill, so line 101 looks for a place without a body to lend; since all kinds have bodies the list is empty and line 102 takes its first entry: "Out of bounds get index '0'", 60 s after the start, and the test then waits for ever. Cure: lend any place that is not a site's (as test_place_bodies_stand does now), and end with a red row when none is found.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_beast_lairs | - | PASS | 44 | 2.8 | 0 | - | 3a3140e7 |
| test_wild_places_change | - | PASS | 561 | 3.8 | 0 | 1414 | 3a3140e7 |
| test_beast_places | - | RED (exit 1) | 52 | 2.5 | 0 | - | 3a3140e7 |
| test_region_site_out | - | PASS | 43 | 2.7 | 0 | - | 3a3140e7 |
| test_wild_places_reach | - | PASS | 250 | 3.9 | 0 | 1414 | 3a3140e7 |

test_beast_places, the failing lines:
```
  [FAIL] BP10 the ground's own colour where it is known, each side its own (planted: without it the form is another) -- [354, 168, 0, 79]
```
