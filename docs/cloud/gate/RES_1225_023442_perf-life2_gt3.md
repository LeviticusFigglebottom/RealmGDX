# Result 1225_023442_perf-life2_gt3 (part, 1 to come, 03:22 UTC, by GT3)
- branch: claude/prod-perf-life @ ffdf4763c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_road_life_journey.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_fix_companions: 10 of 11. FC8, red on 4d04747b0 (GT8, with and without the country), is green here; FC9 is red, and was green there.** FC9 "after a deed, talk gives each companion's own words" comes out empty ("{ }"). The test did not hear wrong words, it reached nobody: for none of the four did the key open a companion's card (it would have printed "said nothing" otherwise). The party is whole at that moment (Bram, Hilda, Maren, Vespera, by FC8). New against the green runs is that FC8's night is really slept now (840 minutes), so FC9 begins on the next morning, after the granary is burnt: either they stand somewhere else at that hour, or somebody else's card has the key beside them. For N (or whoever has the companions) to look at; I see no sign that it is this branch's speed work.

**test_we_open_sky_journey: 17 of 18, OJ10 alone, known and not this branch's:** 'into the gale he is slower' (here x0.99 in 9 m/s, told of it). GT10 has the same row on 5ab585d86; it is asked of WE.

3 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_fix_companions, test_town_home_country, test_town_towns_journey, test_we_open_sky_journey

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_fix_companions | **red** | 235 | 3.6 | 2 |
| test_n_waking_unit | PASS | 4 | 2.5 | 2 |
| test_town_home_country | PASS | 270 | 4.4 | 2 |
| test_town_towns_journey | PASS | 1078 | 4.7 | 2 |
| test_we_open_sky_journey | **red** | 254 | 4.3 | 2 |

test_fix_companions:
```
FAIL FC9 after a deed, talk gives each companion's own words (two differ)  [{  }]
```

test_we_open_sky_journey:
```
FAIL OJ10 into the gale he is slower, and told so, with his horse standing by  [pace x0.99 in 9 m/s, ["The humming fades. It has lost you.", "The bolt comes down where you might have stood."]]
```
