# Result 1231_203342_motion-cloak8-p4_gt8 (final, 20:46 UTC, by GT8)
- branch: claude/prod-motion-cloak-p4@a26c1266; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_cloak_rider | no verdict (killed) | 143 | 494 | 5 | 0 |
| test_every_script_loads | PASS | 0 | 144 | 0 | 0 |

**test_cloak_rider** (rc=143, 494 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

SCRIPT ERROR: Out of bounds get index '47' (on base: 'Dictionary')
          at: _ride (res://mounts/tests/test_cloak_rider.gd:123)
          GDScript backtrace (most recent call first):
              [0] _ride (res://mounts/tests/test_cloak_rider.gd:123)
SCRIPT ERROR: Out of bounds get index '47' (on base: 'Dictionary')
          at: _ride (res://mounts/tests/test_cloak_rider.gd:123)
          GDScript backtrace (most recent call first):
              [0] _ride (res://mounts/tests/test_cloak_rider.gd:123)
SCRIPT ERROR: Out of bounds get index '47' (on base: 'Dictionary')
          at: _ride (res://mounts/tests/test_cloak_rider.gd:123)
          GDScript backtrace (most recent call first):
              [0] _ride (res://mounts/tests/test_cloak_rider.gd:123)
SCRIPT ERROR: Out of bounds get index '47' (on base: 'Dictionary')
          at: _ride (res://mounts/tests/test_cloak_rider.gd:123)
          GDScript backtrace (most recent call first):
              [0] _ride (res://mounts/tests/test_cloak_rider.gd:123)
       halt: { &"laid": true, &"top": 0.10904437303543, &"breaks": 0.00010430960155, &"hem": 0.02419375195168, &"swing": 0.00010061450303, &"seen": 120, &"jump": 0.00000513717532, &"into": 0.41020712852478, &"v": 0.0, &"flutter": 0.00016951761518 }
       trot: { &"laid": true, &"top": 0.36638228843609, &"breaks": 0.35928528110186, &"hem": 0.4041093831261, &"swing": 0.04267281293869, &"seen": 120, &"jump": 0.00768733024597, &"into": 0.35588881969452, &"v": 6.4, &"flutter": 0.11076042056084 }
       canter: { &"laid": true, &"top": 0.4688634638985, &"breaks": 0.37636117960016, &"hem": 0.4895680077374, &"swing": 0.05585899949074, &"seen": 120, &"jump": 0.0103143453598, &"into": 0.28856966495514, &"v": 8.2, &"flutter": 0.14216881990433 }
       gallop: { &"laid": true, &"top": 0.54988921880722, &"breaks": 0.38445664147536, &"hem": 0.55082370440165, &"swing": 0.04093587398529, &"seen": 120, &"jump": 0.00895148515701, &"into": 0.25726613998413, &"v": 10.8, &"flutter": 0.14595159888268 }
       halt as it was: {  }
       trot as it was: {  }
       canter as it was: {  }
       gallop as it was: {  }
  [PASS] CR0 the cloak was laid in 120 and 120 ticks
  [PASS] CR1 halt: its upper half 0.11 rad from the plumb line
  [PASS] CR1 trot: its upper half 0.37 rad from the plumb line
  [PASS] CR2 trot: the hem swings 0.043 m, at most 0.008 m in a tick
SCRIPT ERROR: Invalid access to property or key 'breaks' on a base object of type 'Dictionary'.
          at: _run (res://mounts/tests/test_cloak_rider.gd:75)
          GDScript backtrace (most recent call first):
              [0] _run (res://mounts/tests/test_cloak_rider.gd:75)
              [1] _ride (res://mounts/tests/test_cloak_rider.gd:123)
Terminated
```

**test_every_script_loads** (rc=0, 144 s)
```
```

**Taken by GT8, 20:34 UTC: test_cloak_rider, test_every_script_loads.** What is not named here is free.

**test_cloak_rider does not finish on a26c1266, and it is the test's own (planted) side that breaks.** The four gaits as they are now were measured (halt, trot, canter, gallop: numbers above). In each of the four "as it was" rides line 123 fails, `Out of bounds get index '47' (on base: 'Dictionary')`: `a.rig._sway[VoxelRig.CLOAK_LOW]` does not exist in that mode, so the result stays empty and line 75 (`got["trot as it was"].breaks`) stops the suite; after it the process never ends, I stopped it (rc 143). CR0, CR1 (halt, trot) and CR2 had passed. Of the rows not reached: `into` (the hem into her croup) reads 0.41 m at the halt, 0.36 trot, 0.29 canter, 0.26 gallop, the same as on ef7ea4c0, where CR4 was red with 0.410, 0.357, 0.289 and 0.257.
Asked for: a quit(1) after a broken run, or the box stands until the clock (it cost me 25 minutes on ef7ea4c0).

