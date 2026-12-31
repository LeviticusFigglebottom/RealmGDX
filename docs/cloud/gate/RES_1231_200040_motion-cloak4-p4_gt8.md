# Result 1231_200040_motion-cloak4-p4_gt8 (FINAL, 20:56 UTC, by GT8)
- branch: claude/prod-motion-cloak-p4@ef7ea4c0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_cloak_rider | no verdict (killed) | 143 | 1609 | 5 | 0 |

**test_cloak_rider** (rc=143, 1609 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

SCRIPT ERROR: Out of bounds get index '47' (on base: 'Dictionary')
          at: _ride (res://mounts/tests/test_cloak_rider.gd:110)
          GDScript backtrace (most recent call first):
              [0] _ride (res://mounts/tests/test_cloak_rider.gd:110)
SCRIPT ERROR: Out of bounds get index '47' (on base: 'Dictionary')
          at: _ride (res://mounts/tests/test_cloak_rider.gd:110)
          GDScript backtrace (most recent call first):
              [0] _ride (res://mounts/tests/test_cloak_rider.gd:110)
SCRIPT ERROR: Out of bounds get index '47' (on base: 'Dictionary')
          at: _ride (res://mounts/tests/test_cloak_rider.gd:110)
          GDScript backtrace (most recent call first):
              [0] _ride (res://mounts/tests/test_cloak_rider.gd:110)
SCRIPT ERROR: Out of bounds get index '47' (on base: 'Dictionary')
          at: _ride (res://mounts/tests/test_cloak_rider.gd:110)
          GDScript backtrace (most recent call first):
              [0] _ride (res://mounts/tests/test_cloak_rider.gd:110)
       halt: { &"laid": true, &"top": 0.10904437303543, &"hem": 0.02418791440626, &"swing": 0.0000865906477, &"seen": 120, &"jump": 0.00000467523932, &"into": 0.41020629405975, &"v": 0.0 }
       trot: { &"laid": true, &"top": 0.36303002983332, &"hem": 0.40138116230567, &"swing": 0.04283979535103, &"seen": 120, &"jump": 0.00770905613899, &"into": 0.35748538970947, &"v": 6.4 }
       canter: { &"laid": true, &"top": 0.46913499161601, &"hem": 0.4897717607518, &"swing": 0.05552595853806, &"seen": 120, &"jump": 0.01027229428291, &"into": 0.2885529756546, &"v": 8.2 }
       gallop: { &"laid": true, &"top": 0.54988921880722, &"hem": 0.55082370440165, &"swing": 0.04093593358994, &"seen": 120, &"jump": 0.00895148515701, &"into": 0.25723443031311, &"v": 10.8 }
       halt as it was: {  }
       trot as it was: {  }
       canter as it was: {  }
       gallop as it was: {  }
  [PASS] CR0 the cloak was laid in 120 and 120 ticks
  [PASS] CR1 halt: its upper half 0.11 rad from the plumb line
  [PASS] CR1 trot: its upper half 0.36 rad from the plumb line
  [PASS] CR2 trot: the hem swings 0.043 m, at most 0.008 m in a tick
  [FAIL] CR3 gallop: the hem 0.55 m out, 0.40 at the trot; its upper half 0.55 and 0.36 rad
  [FAIL] CR4 halt: the hem 0.410 m into her croup at most
  [FAIL] CR4 trot: the hem 0.357 m into her croup at most
  [FAIL] CR4 canter: the hem 0.289 m into her croup at most
  [FAIL] CR4 gallop: the hem 0.257 m into her croup at most
SCRIPT ERROR: Invalid access to property or key 'top' on a base object of type 'Dictionary'.
          at: _run (res://mounts/tests/test_cloak_rider.gd:74)
          GDScript backtrace (most recent call first):
              [0] _run (res://mounts/tests/test_cloak_rider.gd:74)
              [1] _ride (res://mounts/tests/test_cloak_rider.gd:110)
Terminated
```

**Taken by GT8, 20:01 UTC: test_cloak_rider.** What is not named here is free.

**test_cloak_rider broke off on ef7ea4c0: `Invalid access to property or key 'top'` at test_cloak_rider.gd:74** (_run, called from _ride:110); after it the test stood still and never ended, so I stopped it (rc 143 or 124 is that, not a clock). The newer a26c1266 (1231_203342_motion-cloak8-p4) runs next at GT8.

