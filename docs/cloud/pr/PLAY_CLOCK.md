# The play clock: for whoever runs a journey faster than the clock

A run with fixed frames plays its minutes in seconds. Whatever goes by `Time.get_ticks_msec()` then happens later in the journey than
it would for a player. What decides something in the world goes by the time played:

- the land whose weather he has (`LivingValley._carry_weather_biome`), the town whose law he stands under (`ValleyLawTowns.here`), how
  warm he is dressed (`ValleyWeRoads.insulation_of`): `LivingValley.play_ms()`
- a door that was knocked at (`HandBars.knock`, `ValleyWorks._doors`): `HandBars.clock_ms`
- the name of a foe in a plea or a story, from which his blade and his pack are drawn: the Chronicle's minute and a count of fights

`game/scenes/valley/tests/test_play_clock.gd` and rows SF4 of `game/tests/stories/test_story_fight_fall.gd` hold this.

## Still by the machine's clock

These only keep an answer for a while before they ask for it again. At the pace of play the answer is a fraction of a second to three
seconds old; in a run at N times that pace it is N times as old in the journey's time.

| where | kept for |
|---|---|
| `valley_mounts.gd`, the ground under a horse | 250 ms |
| `settlement_services.gd`, the places of service near him (also asked again when he has moved) | 3 s |
| `valley_homes.gd`, the doors of the houses | `ValleyHomesCountry.DOORS_MS` |
| `valley_hamlet.gd`, the survey of his own hamlet | `KEEP_MS` |
| `earth_ways_places.gd`, the ways dug near him | see the file |
| `beast_lairs.gd`, the lairs near him | 90 ms |
| `region_pager.gd`, which regions are looked for and stored | see the file |
| words that are not said twice in a row: the hunt, the earth in hand, a lock-on that finds nobody | see the files |

A test that compares two journeys, or old code with new, at high speed must expect small differences from these, or put a clock in
frames in their place in BOTH codes, as the comparison of two days in December did: without it the rain came at another hour.
