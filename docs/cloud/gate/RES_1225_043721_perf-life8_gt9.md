# Result 1225_043721_perf-life8_gt9 (complete, by GT9)
- branch: claude/prod-perf-life8 @ c93964e1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 5

**Taken by GT9, 04:38 UTC: test_region_switch, test_valley_life, test_companion_pose, test_town_nav, test_wild_places_change, test_town_plans, test_onward_start.** What is not named here is free.

**test_wild_places_change, 10 of 11, WC5, red twice in the same way (rows "" and "again"); green on 4d04747b and on Y's bodies.** The grotto's ledge gives its pearl at the first press as it should; at the second press there is no answer at all, where "refused: state" is wanted. What the log shows before it, both times: **he goes under on the way.** At the boar wallow he coughs up water (hp 50 to 32), on the way to the grotto he drowns (32 to 0, "Water is in your lungs", "Somebody on the bank saw you go under", 18 coppers the poorer), wakes in the town, and does the ledge at two at night on his second way there. So look first at what has made the water by the falls and at the wallow deep or deadly for one who walks straight on (batch 8 brings it, not the frame's work, as far as the history says); whether the missing second answer hangs on it I have not proved.

**The other six are green;** all GT9 took has ended.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_region_switch | c93964e1 | pass | 331 | 4.9 | 0 |
| test_valley_life | c93964e1 | pass | 195 | 4.3 | 0 |
| test_companion_pose | c93964e1 | pass | 36 | 3.1 | 0 |
| test_town_nav | c93964e1 | pass | 4 | 0.1 | 0 |
| test_wild_places_change | c93964e1 | **FAIL** rc=1 | 694 | 4.8 | 0 |
| test_town_plans | c93964e1 | pass | 38 | 2.9 | 0 |
| test_onward_start | c93964e1 | pass | 38 | 3.1 | 0 |
| test_wild_places_change (again) | c93964e1 | **FAIL** rc=1 | 672 | 4.8 | 0 |

**test_wild_places_change** @ c93964e1 (rc=1, 694 s)
```
FAIL WC5 the grotto's ledge gives a pearl once, then is bare  [Your arm goes numb to the shoulder. Among the mussel shells on the ledge your fingers close on a river pearl. | ]
PASS WC8 no SCRIPT ERROR  [[]]
```

**test_wild_places_change (again)** @ c93964e1 (rc=1, 672 s)
```
FAIL WC5 the grotto's ledge gives a pearl once, then is bare  [Your arm goes numb to the shoulder. Among the mussel shells on the ledge your fingers close on a river pearl. | ]
PASS WC8 no SCRIPT ERROR  [[]]
```
