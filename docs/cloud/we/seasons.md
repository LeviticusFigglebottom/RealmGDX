# One day in each season, out in the country (25 December)

Asked for by the lead: rain, storm, snow and fog as he meets them on the road and not in the valley. A driver and no gate (`game/tests/we/we_four_seasons.gd`): the Old Empire, seasons of 30 days, on
horseback by keys from Belorgard's edge to the middle of the second village, F5 and F9 halfway, then a minute in the village in that weather and a minute after it (the clearing is set). The day is the
first of its season with that weather; "set" where none came. Linux headless, NOT GPU-verified. He never stuck.

| seed, way | weather | met on the road | beside it | F9 | the village: out of doors in it, after it | beasts under their roof in it, after | washing in, shutters to |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1, 1113 m | spring rain | 4 parties | shepherds, field work, camps, the well | same land and sky, a few minutes on | 27, 31 | 1 of 1, 1 | yes, no |
| | summer storm (set) | 4, three of them the history's caravan | shepherds, travellers resting, camps; no field work | the same | 3, 38 | 1 of 1, 1 | yes, yes |
| | autumn fog (set) | 5 | field work, shepherds, camps | the same | 47, 29 | 0 of 1, 0 | no, no |
| | winter snow | 9 | camps, travellers resting, shepherds | it cleared in those minutes, as foretold | 47, 31 | 0 of 1, 0 | yes, no |
| 5, 1046 m | spring rain | 8 | field work, travellers resting, camps | same | 15, 18 | 6 of 6, 1 | yes, no |
| | summer storm | 5 | field work, travellers resting, camps | same | 15, 18 | 6 of 6, 0 | yes, yes |
| | autumn fog | 3 | field work, shepherds, travellers resting | same | 26, 15 | 0 of 6, 0 | no, no |
| | winter snow | 6 | shepherds, camps, travellers resting | same | 15, 18 | 6 of 6, 1 | yes, no |
| 15, 424 m | spring rain | 2, the pedlar at the verge | field work, a shepherd, a camp | same | 7, 30 | 10 of 10, 0 | yes, no |
| | summer storm (set) | 3, the pedlar at the verge | a shepherd, a traveller resting | same | 0, 30 | 10 of 10, 0 | yes, yes |
| | autumn fog | 2 | field work, a camp | same | 30, 30 | 0 of 10, 0 | no, no |
| | winter snow | 2, both at the verge | travellers resting, shepherds, a camp | same | 7, 28 | 10 of 10, 0 | yes, no |

The two counts of a village are most of a game hour apart, so the hour is in them as well: seed 1's 47 and 31 are not the snow's. Whether a party stands at the verge was only read right on seed 15.

**Shelter:** a roof he can walk under lies within 160 m on 8 to 35 of 100 metres of these roads and within 300 m on 75 to 100. It is told when he looks at it.
**The river** rose and fell with the rain (0.01 to 0.36 of its full height); it is told, and there is no ford to rise (`road_ahead.md`).
**Beasts:** crows, birds, hares, deer, foxes and boars were about in every weather. The driver does not tell what they did in it.

## Mended on this account
- **Open fires burned in the rain.** A camp's by the road and a place's own in the open go down in rain, storm and blizzard and burn again after it; under a roof they burn on, and so does a lighthouse.
  One rule with his own fire (`WeShelter.fire_burns`). `test_we_shelter` SH8, planted.
- **Winter never came to farmers and shepherds:** their multiplier asked for a fact named "winter"; it is "season_winter". On a lane at eleven, 300 days on three seeds: shepherds 183 in summer and 66 in
  winter (145 as it was), farmers 278 and 148 (223), all parties 3158 and 2422. `test_road_life_model` RL20: every multiplier in the roads' and the encounters' data is a fact that is told; planted.
  Seeds 1 and 5 above were ridden before this.
- The rides of `rides.md` found a tree that passed for a roof.

## Not as it should be, and not WE's
- **Snow lies in the numbers and not on the picture:** with snow lying at 0.48 to 1.0 what the ground says of itself (`RegionBiomeLook.snow_at`) was 0 on road and meadow alike. The numbers stand in the
  palette (`C_WEATHER`, 155) and no shader reads them yet. This is look's half.
- The history's own caravans roll on through a storm. Their pace is the Chronicle's, which has the storm in it; to stop them on the road only would part the two.

## Pictures wanted from the PC (seed 15, Old Empire, 30-day seasons)
| what | where | when |
| --- | --- | --- |
| the village in a storm: shutters, no washing, beasts under the thatch, nobody out | second village, (-520, 180) | summer, a storm, 10:00 |
| the same an hour after it | the same | 11:30 |
| the road in the rain, a pedlar at the verge | the road from Belorgard's west edge to it | spring, rain, 9:30 |
| a camp's fire by the road, in rain and after | any `camp` of the same road | after 21:00 |
| snow on roofs, road and meadow alike, when look's half is there | the same village | winter, snow, 10:00 |
| fog over the same road | the same | autumn, 8:00 |
