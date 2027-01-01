# Suites that go red by chance: part `clock`

Stopped by the lead on 30 December with the proving unfinished. "Merged" is 128df8db33 (cloud-t-chance2 52af92f23a joined; the later commits change this page only); "before" is b7d16d6f23 or e4f35b6f32, before that join. Runs are plain / slowed / hurried, green of all.

| suite, row | cause, and how it was shown | G, T or C | cure | runs after the cure | state |
|---|---|---|---|---|---|
| test_tpose_detector STRUCK LEAP, JAMMED LEAP | a townsperson who steps up a riser is set forward 0.19 m in one tick, and only the height was eased (`RigActor._step_up`). Red 2 of 2 in this base with the same people and ticks | G | `RigActor.step_behind`; row STAIR and its plant | merged: 1/1, 1/1, 1/1 | proved by 3 runs. test_rig and test_stairs_walked NOT run after it |
| test_tpose_detector, plant "thrown as before" | at cde09a0dbf the planted arms barely reached the limit | T | 8e1d793f65, in the base | it bit for 8 of 8 people at 14 of 14 moments (12 to 20 ticks, more than 2 asked), and in the 3 runs above | proved |
| test_road_life_model RL14b (new) | who came into being in plain sight was held back one frame, then counted as known | G | `RoadLifeView` keeps him waiting until he looks away; a waiting party has no key | merged: 1/1, 1/1, 1/1 | proved for the model. Red without the cure: by reading |
| test_road_life_journey RJ5 | the same | G | the same; the test looks at every frame | merged: plain 0/1 (popped 1, a party at 42 m), slowed 1/1, hurried none; both runs were stopped after RJ10 | **STILL RED**: a second cause, or the new frame check itself; not traced |
| test_road_life_journey RJ7, RJ8, RJ9 | not looked at: the card did not open after a right prompt | open | none | merged: plain 1/1, slowed 0/1 | **RED slowed**; not known whether old |
| test_road_life_journey RJ20, RJ21 | two and twenty seconds of the wall for what the road's own clock does (by reading) | T | they wait by the road's time | never reached | unproved |
| test_country_parties CP1 | after a long frame up to four physics frames pass before any node's turn: old rows beside today's Chronicle, where an arrived party reads "Belorgard to Belorgard" (by reading) | T | waits until the roads have been read | none | unproved |
| test_defeat_frame DF3, DF4 | CPU time on a shared box | C | the Chronicle's minutes in frames without the card, and saves, are counted; both plants bite; ms printed | before: 1/1, 1/1, 1/1 | green 3 of 3 before the join. It asks less than the old row of other long frames: join DF6 of prod-perf-wake with it |
| test_defeat_frame DF1b | a watchman's last word, by real seconds | T | e4a023a99a, in the base | the 3 runs above | green |
| test_fix_defeat DW1 | by day the pack hunts nobody; he came at dusk | T | 8c6b775f26, in the base | before: plain 1/1 | green once, slowed and hurried not run |
| test_yard_animals GREET | the dog walks as it is facing and leaves the clear line in an arc. Planted: 360 places and headings, old way 4 red (3.8 to 5.0 m), new way 0 | T | the guest comes from where the dog looks | before: plain 2/2, hurried 1/1, slowed none | cause and cure proved; slowed not run |
| test_riding_growers RG1, RG2 | what grew at once hung on the speed and cores of the box | T | the kinds are held in the making while counted; RG4, the plant, in every run | before: plain 1/1 | green once, on 4 cores; the plant bites |
| test_another_ground, the earth | the lodes' bare stone is asked for in every twentieth frame only. Planted (not asked yet): 12,212 places differ | T | the earth is asked before it is judged | none; the planted case with the cure was not played | unproved |
| test_another_ground, the memorial | a body still in the making is set down at the other journey's spot | G | another lane's: fe47c37e1a. None written here | - | theirs |
| test_sk_finesse FIN9 | he was "busy" for over ten seconds with the fighting state idle and full health, at a spot given by where the ride ended. That he swam is an inference: the row did not print it then | T | the whistle is blown where she can stand; the row says why | before: 1/1, 1/1, 1/1 | green 3 of 3; the cause is not shown |
| test_sk_finesse FIN4 | the words have a second sentence now, about the ostler: red every time, no chance | T | the row asks how they begin | before, with it: plain 1/1, slowed 1/1 | green |
| test_sk_finesse FIN3 | 21 m ridden give no riding, it is told by twenty-five | T | cd1346cdde on prod-weapons-r29. None written here | red in 1 of 3 here | theirs |
| test_sleep_frame SF1, SF1b | the weather of hours that pass in one go | G | 92cf6851d0 on prod-perf-wake, not in the base | not run | theirs |
| test_settlement_planner, cost | a clock | C | WORLDGEN's, a1fdd47d45 and ba3e039f3f | not run | theirs |

test_every_script_loads: green once, before the join.

## The start of the suites that open the valley

By a search over the test files, 656 suites open the valley and 610 of them have no `--fixed-fps` in their usage line, so they run on the real clock from the first frame. A long frame gives the game four physics steps at most (project setting), so `await physics_frame` two or three times can pass before any node has had its turn. No helper can fix the step from inside; the runner can, with `--fixed-fps 60`. 211 of the 610 read the wall's clock, so that needs a trial first. NOT tried: the probe that was to compare the starts gave one hurried run only.

## Seen on the way, not touched

- A whistled horse does not always come: in 5 calls from about 232 m she came once, twice was still under way after 60 s, once stood 4.6 m short of him, still "called", and once gave up 128 m off.
- A dog that has begun to greet gives up at the first corner of a wall.
