# Result 1230_115622_perf-lifebase_gt3 (part, 1 to come, 12:20 UTC, by GT3)
- branch: claude/cloud-z-r29 @ 4d2c38e5b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_struck_people.third.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_valley_life LIFE-01, 02 and 04 are red on the plain join 4d2c38e5bf, so they are not perf's:** number for number the rows of b99b382799 (RES_1230_111145_perf-unseen_gt11b). Two are the test's (19 residents counted, 23 there), LIFE-04 is Brannoc Ashby in the granary's wall; green on claude/prod-people-dead2-r29 a9322df5b5.


1 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_valley_life

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_struck_people | **red** | 202 | 4.4 | 1 |
| test_struck_people.again | PASS | 206 | 4.5 | 1 |
| test_valley_life | **red** | 228 | 4.3 | 2 |

test_struck_people:
```
FAIL SP2 the bold strike back; one Assault a quarrel  [["Orin Hartley", 0]]
```

test_valley_life:
```
  [FAIL] [LIFE-01] AiDirector is mounted with 19 residents and the old route-walkers are gone -- agents=23 legacy=0 clock_mode=follow
  [FAIL] [LIFE-02] At 06:00, 12:00, 18:00 and 00:00 every resident is in the zone and activity the schedule table gives -- checked=92 mismatches=0
  [FAIL] [LIFE-04] From 05:30 to 09:00 people leave their doors, walk to work and are at their stations (>= 90 %), none inside a wall -- sim=263s awake=16 at_place=16 peak_walking=10 in_wall=1 Brannoc Ashby(in wall) 
```
