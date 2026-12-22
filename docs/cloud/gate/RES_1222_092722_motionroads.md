# Result 1222_092722_motionroads
- branch: claude/prod-motion-roads @ d4070c4ab1b58fd8e844b56e351b16ee4a41a464; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME, 3-4 jobs on 4 cores

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_road_life_model | PASS 37 checks | 3 | |
| test_followups | PASS 13/13 | 37 | direct (not a row in run_godot_headless_ci.ps1) |
| test_wayside_journey | PASS 25/25 | 488 | |
| test_road_life_journey | PASS 23/23 | 332 | |
| test_ws5b_watch_pursuit | PASS 14 checks | 75 | |
| test_hamlet_resident_lod | PASS 20/20 | 164 | |
| test_life_law | **FAIL 20/22** | 494 | LW19, LW21: base has it (cloud-ct-work 7e1c3003, RES_1222_092124_motionbase) |
| test_walk_round_live | **FAIL 9/10** | 92 | CAMP struck; new on this branch, see below |
| test_walk_smooth | PASS 478/478 | 602 | horse@144 passes here (it fails on cloud-ct-work 7e1c3003 and fix-prop-solids 5fa4af11) |

Failing lines:
```
test_walk_round_live  [FAIL] CAMP struck -- 44 boxes left
test_life_law  FAIL LW19 the assize: ... [prompt '[E] Go before the assize' verdict= eyewitnesses=0 hearsay=0 bounty 22->22 fine=0 serving=false]
test_life_law  FAIL LW21 a night later the syndicate's heat falls back toward where it started  [0.50 -> 0.50 after 60 min]
```
Base for walk_round_live: its parent 5fa4af11 (claude/fix-prop-solids) passes 10/10 (RES_1222_090123_motion), so CAMP struck comes in with 2f830519 / ac912d11 / d4070c4a: when the camp is struck, 44 collision boxes of it stay behind.

- SCRIPT ERROR: 0; engine orphans: none reported
