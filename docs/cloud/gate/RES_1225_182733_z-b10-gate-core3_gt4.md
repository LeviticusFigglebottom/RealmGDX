# Result 1225_182733_z-b10-gate-core3_gt4 (part, 19:46 UTC, 1 to come)
- branch: claude/cloud-z-batch10; run on 23883a83; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 0

Second handful of the second fifth (the first is in 1225_182733_z-b10-gate-core2_gt4).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_w_duties_live | - | PASS | 179 | 4.7 | 0 | 1414 | 23883a83 |
| test_w_lord_live | - | PASS | 287 | 4.6 | 0 | 4242 | 23883a83 |
| test_first_ten_minutes_stress | - | RED (exit -15) | 84 | 4.2 | 0 | - | 23883a83 |

test_first_ten_minutes_stress, the failing lines:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

==========================================================================
REALMGDX -- SLICE WS2 THE FIRST TEN MINUTES, STRESS (TM09 under adversarial streaming)
==========================================================================
```

To come: test_arrival_truth
