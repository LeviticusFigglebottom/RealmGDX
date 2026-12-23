# Result 1223_065742_dungeons (final, 07:27 UTC, by GT8)
- branch: claude/prod-moments @ bcb95cc6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 exit 0, 2 not 0, 0 to come**

crypt: mended, and its plant is caught (MO10 red as asked). **smugglers_cove: MO7 is still red**, on c390e468's mend too. Not a matter of load, read from the code (not tried): in `SiteStage._set_tide` the water field is written only when `step != _step`. `roundi(k * TIDE_STEPS)` already reaches the last step while k is a little under 1, so the new last call at `_tide >= 1.0` changes nothing, and the level that rose stays at 38.6 while the loaded one is set at k = 1 and stands at 38.8. The call at the end would have to write the field whatever `_step` says.

| suite | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| world/dungeons/tests/test_site_moments.gd -- --only=crypt | 0 | 272 | 0 | 0 |
| world/dungeons/tests/test_site_moments.gd -- --only=smugglers_cove | 1 | 305 | 0 | 0 |
| world/dungeons/tests/test_site_moments.gd -- --only=crypt --plant=stiff | 1 | 288 | 0 | 0 |

**world/dungeons/tests/test_site_moments.gd -- --only=crypt** (rc=0, 272s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MO1 9 kinds with a stage []
  [PASS] MO2 crypt: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [PASS] MO10 10 heads; off him by 0.00 and, when he has moved, 0.00; at the end off the door by 0.01
  [PASS] MO10 loaded again they still look at the door (0.00)
SUMMARY test_site_moments: 4 passed, 0 failed
```

**world/dungeons/tests/test_site_moments.gd -- --only=smugglers_cove** (rc=1, 305s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MO1 9 kinds with a stage []
  [PASS] MO2 smugglers_cove: staged in 5 of 6 levels, new faults of the walk [], no room in ["den 0 (chasm (414, 72, 414))"]
  [PASS] MO6 the water rises 0.48 m (30.8, 32.1, 38.6), the hull 0.32 m
  [FAIL] MO7 loaded while it rose: it stands at 38.8
SUMMARY test_site_moments: 3 passed, 1 failed
```

**world/dungeons/tests/test_site_moments.gd -- --only=crypt --plant=stiff** (rc=1, 288s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MO1 9 kinds with a stage []
  [PASS] MO2 crypt: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [FAIL] MO10 10 heads; off him by 0.73 and, when he has moved, 0.82; at the end off the door by 1.99
  [PASS] MO10 loaded again they still look at the door (0.00)
SUMMARY test_site_moments: 3 passed, 1 failed
```
