# Result 1225_055343_people-elbows_gt10 (part, 1 to come, by GT10)
- branch: claude/prod-people-places @ 89209f1f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 2 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 05:58 UTC: test_elbows, test_place_folk, test_place_looks, test_said_gestures, test_court_day.** What is not named here is free.

**test_place_folk, 144 of 145: PF3 (the nine kinds) is mended; PF8 toll_bridge on falling ground stays red.** Traced on this commit with six seeds, each level and on the test's own slope (the land falls towards -x, 0.1 a metre):
- Level: there is a way at all six.
- **On the slope it depends on the booth's side only.** Booth uphill (+x: seeds 112, 214, 416): there is a way, the road before the counter lies 0.62 m under the booth's level. Booth downhill (-x: seeds 11, 213, 315): there is none ("goal not reachable"), the road lies 1.12 m under it. The test's own seed is 213.
- At the downhill booth the spot `act:toll` stays at height 0.0, so it hangs 1.12 m over the road; `PlaceWays.settle` lowers only the kinds in its `STANDS`, and `act` is not among them. Lowering it is not enough by itself: to the floor right under it there is no way either. What bars that way is not found.
- `_side` in toll_bridge.gd changes the booth's side where the land rises into it, but not where it falls away.

**test_place_looks is green (PL6 mended). test_said_gestures is green. test_elbows, EL2:** the cause is found on 8f0d6d17, see RES_1225_061542_people-elb9_gt10.md: the upper sleeve ends 0.2 board heights over the elbow, which is 57 % of the upper arm for five of the eight builds.

**toll_bridge, the cause is found:** see RES_1225_060304_people-walk_gt10.md. It is the slabs of the way-in at the front, which stay up while the land falls; the way ends there, not at the booth.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_elbows | 89209f1f | **FAIL** rc=2 | 64 | 3.1 | 0 |
| test_place_folk | 89209f1f | **FAIL** rc=1 | 123 | 3.2 | 0 |
| test_place_looks | 89209f1f | pass | 159 | 3.0 | 0 |
| test_said_gestures | 89209f1f | pass | 42 | 3.0 | 0 |

**test_elbows** @ 89209f1f (rc=2, 64 s)
```
FAIL EL2 native bones: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
FAIL EL2 script: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
```

**test_place_folk** @ 89209f1f (rc=1, 123 s)
```
FAIL PF8 toll_bridge 2: he is spoken to over his counter  [2.3 m; goal not reachable]
```
