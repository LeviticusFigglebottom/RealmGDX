# Result 1223_123929_dungeons (final, 12:56 UTC, by GT8)
- branch: claude/prod-moments-one@22059f03; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| moments_ice_cavern | 0 | 215 | 0 | 0 |
| moments_lava_depth | 0 | 220 | 0 | 0 |
| moments_mine | 0 | 221 | 0 | 0 |
| moments_siege_tunnel | 1 | 224 | 0 | 0 |
| moments_spire | 1 | 142 | 0 | 0 |
| op_lint | 0 | 124 | 0 | 0 |

**moments_ice_cavern** (rc=0, 215 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MO1 20 kinds with a stage []
  [PASS] MO2 ice_cavern: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [PASS] MO14 ice_cavern: a hair first (gap 0.00), then 0.14, then 1.00 of 7 pieces toward way 0 of 3; he lives true; after a load way 0, 1.00
SUMMARY test_site_moments: 3 passed, 0 failed
```

**moments_lava_depth** (rc=0, 220 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MO1 20 kinds with a stage []
  [PASS] MO2 lava_depth: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [PASS] MO14 lava_depth: a hair first (gap 0.00), then 0.29, then 1.00 of 7 pieces toward way 0 of 4; he lives true; after a load way 0, 1.00
SUMMARY test_site_moments: 3 passed, 0 failed
```

**moments_mine** (rc=0, 221 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MO1 20 kinds with a stage []
  [PASS] MO2 mine: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [PASS] MO7 a save in which nothing has happened has no such row
  [PASS] MO3 nothing while he stands 0.9 m from the door (true); warned true; not on him in the way (fell: false); then it falls (true), passable false, written ["begun:0"]; way 0 of 2, in it ''
  [PASS] MO3 who stands still through all the stones loses 27 of 100 (100 before)
  [PASS] MO7 loaded after the fall: the heap lies in way 0 (true), it can be dug
  [PASS] MO4 from the outside: "[E] Pull the stones away", 4 pulls, open true, written ["begun:0", "dug"]
  [PASS] MO4 a second player from within: "[E] Pull the stones away", 4 pulls, open true, written ["begun:0", "dug"]
  [PASS] MO4 loaded again it is still open, and there is nothing to dig
  [PASS] MO8 begun by the second player: it falls here too (true, in it ''), and only once: ["begun:0"]
SUMMARY test_site_moments: 10 passed, 0 failed
```

**moments_siege_tunnel** (rc=1, 224 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MO1 20 kinds with a stage []
  [PASS] MO2 siege_tunnel: staged in 6 of 6 levels, new faults of the walk [], no room in []
  [PASS] MO7 a save in which nothing has happened has no such row
  [PASS] MO3 nothing while he stands 0.9 m from the door (true); warned true; not on him in the way (fell: false); then it falls (true), passable false, written ["begun:1"]; way 1 of 2, in it ''
  [PASS] MO3 who stands still through all the stones loses 27 of 100 (100 before)
  [PASS] MO7 loaded after the fall: the heap lies in way 1 (true), it can be dug
  [PASS] MO4 from the outside: "[E] Dig through the fall", 4 pulls, open true, written ["begun:1", "dug"]
  [PASS] MO4 a second player from within: "[E] Dig through the fall", 4 pulls, open true, written ["begun:1", "dug"]
  [PASS] MO4 loaded again it is still open, and there is nothing to dig
  [FAIL] MO8 begun by the second player: it falls here too (false, in it 'site_0/L0R01/wolf#0'), and only once: ["begun:0"]
SUMMARY test_site_moments: 9 passed, 1 failed
```

**moments_spire** (rc=1, 142 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] MO1 20 kinds with a stage []
  [FAIL] MO2 spire: staged in 6 of 6 levels, new faults of the walk ["hold 0: UNREACHABLE_ROOM:L2R00", "hold 0: UNREACHABLE_ROOM:L2R01", "hold 0: UNREACHABLE_HERO_ROOM:(484, 24, 345)", "hold 0: UNREACHABLE_LINK:K02@(121, 48, 411)", "hold 0: UNREACHABLE_LINK:K03@(584, 24, 274)", "hold 0: UNREACHABLE_POINT:boss@(484, 26, 345)", "hold 0: UNREACHABLE_POINT:lock:lock0@(356, 24, 360)", "hold 0: UNREACHABLE_POINT:mech:m_shortcut@(584, 24, 274)", "hold 0: UNREACHABLE_POINT:reward:0@(533, 24, 440)", "hold 0: STAIR_FOOT_UNREACHABLE:K02:spiral_up", "hold 0: STAIR_TOP_UNREACHABLE:K02:spiral_up", "hold 1: UNREACHABLE_ROOM:L2R00", "hold 1: UNREACHABLE_ROOM:L2R01", "hold 1: UNREACHABLE_ROOM:L2R02", "hold 1: UNREACHABLE_HERO_ROOM:(484, 24, 584)", "hold 1: UNREACHABLE_LINK:K02@(115, 48, 660)", "hold 1: UNREACHABLE_LINK:K03@(484, 24, 584)", "hold 1: UNREACHABLE_POINT:boss@(484, 26, 584)", "hold 1: UNREACHABLE_POINT:key:lock0@(81, 24, 444)", "hold 1: UNREACHABLE_POINT:lock:lock0@(367, 24, 593)", "hold 1: UNREACHABLE_POINT:mech:m_shortcut@(484, 24, 584)", "hold 1: UNREACHABLE_POINT:reward:1@(484, 24, 584)", "hold 1: STAIR_FOOT_UNREACHABLE:K02:spiral_up", "hold 1: STAIR_TOP_UNREACHABLE:K02:spiral_up"], no room in []
  [PASS] MO13 the rings turn 3.4 rad, after a load 0.17 in half a second; the hidden way 'secret:' was shut true, is open false, after a load false
SUMMARY test_site_moments: 2 passed, 1 failed
```

**op_lint** (rc=0, 124 s)
```
```

Run on claude/prod-moments-one 22059f03, as the text of the request says; its header names claude/pc-one-batch4 aaf29368, which was not run here.

op_lint: 0 open operators (92923f95's `site_live.gd::points` is mended).

**spire MO2 is red, and it matters: the new piece shuts a way.** In hold 0 the walk no longer reaches level 2: its rooms, the hero room, the links K02 and K03, the shortcut's mechanism, a reward and **the boss** (whole line below). The same plan without the piece passes, since the check counts only faults the piece brings.
It is so in both hold plans (0 and 1), in hold 1 with the key `lock0` out of reach too, so such a spire could not be finished. Common to both: the spiral stair K02 has neither foot nor top reachable ("STAIR_FOOT_UNREACHABLE:K02:spiral_up", "STAIR_TOP_..."), so the machine very likely stands on or before that stair. Dens and delves show no new fault.

mine: 10 of 10, MO4 is mended. **siege_tunnel MO8 now says why: a wolf (`site_0/L0R01/wolf#0`) stands in the way that should fall,** and by MO3's own rule it does not fall on a body. The moment behaves as meant; the test has to take a way with nobody in it, or put the wolf out of it first.

In all: mine, ice_cavern and lava_depth green; siege_tunnel red by the wolf; spire red, and that one is the game's.


