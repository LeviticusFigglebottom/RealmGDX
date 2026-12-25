# WE: what lies on the lands, for whoever draws them

`game/world/weather/we_land_snow.gd` (`WeLandSnow`). Until now the snow that is drawn came from the land's look alone: a peak white all summer, a meadow green in the hardest winter, while feet, horses, roads and people went
by the snow that lies. This is the numbers' side; **the shaders are look's and do not read it yet.**

**Where:** the looks' palette, which every material with looks has already: `lk_pal(slot, 155)`, no new uniform, no new texture. Belorgard's default row (the last) has the home land's.
| channel | what |
|---|---|
| r | snow that lies, 0..1 (`WeatherActs.snow01`; from 0.12 feet feel it, at 0.75 it is deep) |
| g | wet of the ground, 0..1 (mud from 0.25) |
| b | how high the rivers run, 0..1 (one for the whole country) |
| a | 1: told. 0: nothing is told (weather off, a studio, an old palette): the look's own snow stands |

**When:** each land is read anew once a game hour, one land in a quarter second; what is shown goes toward it by at most 0.05 a second, so that it never jumps. After four hours and more at once (sleep, a waystone, a load) it is there.
The borders between lands need nothing: a cell has its two slots and their share already (`look_map`).

**For look:** in `lk_snow_much(s, y, steep)` the cover comes from `least`, `most` and the line. With `a` at 1, for instance: `r` 0 takes the snow back to the ground above the true line, `r` 1 brings the line down to the ground.
Roofs and shade first, trodden ways last: `lk_snow_on`'s `more` and `trodden` are there. The CPU's twin is `RegionBiomeLook._snow_lies` (prints, trees): `look.weather[slot]` is the same number there, on the main thread only.

Tests: `test_we_land_snow` (planted: a look that hears nothing), `test_we_country_e2e` CW7. Not proved: any frame.
