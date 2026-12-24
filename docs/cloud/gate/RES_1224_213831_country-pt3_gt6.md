# Result 1224_213831_country-pt3_gt6 (complete, by GT6)
- branch: claude/pc-country-pt3 @ bff5aa4f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 6

taken by GT6: suites test_we_sickness_journey, test_we_wind_shot, test_controls_remap_page, test_controls_remap_journey, test_first_morning, 21:41 UTC. **What is not named here is free.**

**test_controls_remap_journey J8, a fault of the join itself:** red twice on bff5aa4f (30 of 32), green on both parents, f78f5492 and 8e62a8a1. With a pad on the Controls page Jump's pad button cannot be reached: the focus stands on `Reset_jump` ("Jump / Mantle is already as at first."), so A resets where it should rebind; Jump stays on A.
**Likely cause, by reading and not tried:** `game/ui/settings_controls_page.gd` was changed on both sides. The country's side has a second key and a Clear button in the row, with widths reckoned so that all "stand on one line"; the playtest's side widened `Pad_<action>` from 170 to 210. Joined, the row is 40 wider than it was reckoned for. Try 170 again, or make room elsewhere in the row.
The other four suites are green: we_sickness_journey, we_wind_shot, controls_remap_page, first_morning.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_we_sickness_journey | bff5aa4f | pass | 371 | 4.1 | 0 |
| test_we_wind_shot | bff5aa4f | pass | 40 | 2.5 | 0 |
| test_controls_remap_page | bff5aa4f | pass | 120 | 2.6 | 0 |
| test_controls_remap_journey | bff5aa4f | **FAIL** rc=2 | 185 | 4.1 | 0 |
| test_first_morning | bff5aa4f | pass | 195 | 4.1 | 0 |
| test_controls_remap_journey (again) | bff5aa4f | **FAIL** rc=2 | 217 | 4.0 | 0 |
| test_controls_remap_journey (parent_f78f54926) | f78f5492 | pass | 185 | 4.0 | 0 |
| test_controls_remap_journey (parent_8e62a8a1b) | 8e62a8a1 | pass | 100 | 3.2 | 0 |

**test_controls_remap_journey** @ bff5aa4f (rc=2, 185 s)
```
  FAIL: J8 by pad on the pause menu's page: Jump's pad button takes Y (Swap with the stance cycle) (reached false, swap focus false, jump JOY_BUTTON_A, focus Reset_jump, msg 'Jump / Mantle is already as at first.')
  FAIL: J8 in the world pad Y jumps (false); pad A no longer does (true)
```

**test_controls_remap_journey (again)** @ bff5aa4f (rc=2, 217 s)
```
  FAIL: J8 by pad on the pause menu's page: Jump's pad button takes Y (Swap with the stance cycle) (reached false, swap focus false, jump JOY_BUTTON_A, focus Reset_jump, msg 'Jump / Mantle is already as at first.')
  FAIL: J8 in the world pad Y jumps (false); pad A no longer does (true)
```
