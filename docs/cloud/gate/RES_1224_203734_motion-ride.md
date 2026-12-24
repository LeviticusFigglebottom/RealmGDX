# Result 1224_203734_motion-ride (complete, by GT6)
- branch: claude/prod-motion-ride @ 303d042e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

Taken by GT6, 24 December 20:38 UTC.

**The mare gains him what she should: 225 s against 393 s, 57 % of his time (under 66 % wanted).** Never held, never off the ground (0.25 m at the worst), wind 33 at the end; 172 s of canter, 36 s of gallop.
**One red row:** she does not keep to the road, 10.9 m off its line at the furthest (2117 m ridden, 1959 m on foot); on foot 2.8 m. The suite is new with this commit, so there is no base. It ran without --fixed-fps, as its head says, with two other games beside; the time is the game's own, so the load does not reach the numbers above.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_ride_beats_running | 303d042e | **FAIL** rc=1 | 761 | 3.8 | 0 |

**test_ride_beats_running** @ 303d042e (rc=1, 761 s)
```
  [FAIL] ROAD :: she keeps to the road -- 10.9 m
RIDE BEATS RUNNING: 9 checks, 1 failed
```
