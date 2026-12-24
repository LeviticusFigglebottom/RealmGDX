# WE part FIRE: rain, wind and lightning on fire and arrows

Branch `claude/cloud-we-fire`. Every rule asks `WeatherActs`; nothing new is saved.

## What a player meets
- **Rain on a burning building.** A fire on an open thatch dies back in rain; a fire in a room under a sound roof burns on. (Any cottage or the granary, spell fire.)
- **An arson that fails in rain.** The granary's card says so before he presses: "The thatch runs with rain. Fire put to it now would smoke and go out ...". If he tries, it smokes and goes out: the granary stands, prices do not move, and it is damage to property if seen, not arson. The same when the thatch is soaked after days of rain, or under deep snow. A spell fire seen there in rain is judged the same way until the building has truly lost a quarter of itself.
- **Sparks from roof to roof.** In a dry wind a burning roof throws sparks downwind. He is told ("The wind is carrying sparks onto the next roof. Water on the thatch would save it."), sees them fly, and 40 s or more later that roof takes fire, under the blame of whoever lit the first. Water sets it back, his own or a bold townsman's. The granary's card warns beforehand when a roof lies downwind.
- **Lightning.** In a storm, rarely, a bolt strikes a tree or a thatch 14 to 55 m from him, never within 8 m of a person out of doors. A tree burns 14 to 50 s. A thatch burns from inside. Nobody is blamed.
- **Wind on arrows, bolts, stones and thrown weapons**, his and the marksman's. While he draws, a small ivory feather stands beside the crosshair where the shot will come down, in both views. No feather in light air or at close range.

## How
| Part | File |
|---|---|
| rain drops on a burning site, inside its matter step (worker thread) | `we/valley_site_rain.gd` |
| sparks, heat on the next roof, waking it, lighting it | `we/valley_fire_wind.gd` |
| sparks drawn, lightning, deeds' fires as a source | `we/valley_weather_fire.gd`, `we/valley_sparks.gd` |
| the feather | `we/valley_wind_aim.gd`, `ValleyHUD.set_wind_mark` |

`WeatherClimateSim.apply_to_matter_sim` stays unused on live sites (a loop over every cell).

**Rain's cost:** median 0.41 ms, p95 0.61 ms a step on a house afire on the test box, on the worker; about 4 us when it does not rain.

**Bound:** two buildings are matter at once (`MAX_SITES`, unchanged). While both burn, a third gathers no heat. Only cottages and the granary can be matter: the tavern, the smithy and the rest neither catch nor pass fire. A second site is built on a worker thread (8 to 12 s on the shared test box), started when the roof is 30 % on its way.

Roofs within the longest reach (14 m): cottage_e and granary 1.8 m, cottage_nw and cottage_s 4.8 m, cottage_s and cottage_sw 5.9 m, cottage_ne and granary 8.1 m, cottage_n and cottage_ne 14.0 m. In the valley's usual dry winds (up to about 6 m/s) the reach is about 5 m, so in practice it is mostly the first pair, seldom the second.

## Numbers someone may want to change
`data/world/weather_acts.json`: `arrow_calm_ms` 3 (new), `arrow_push` 0.14 to 0.5 (now of the wind above calm), `carry.full_ms` 14 to 10, `thatch` (new). At 11 m/s across, 30 m out: 0.40 m at full draw, 0.73 m half drawn; at 10 m 0.02 and 0.04 m. Under thunder the archer bears half of it (one hard condition at a time).
In code: `CATCH_S` 40 to 75 s, `BLAZE_S` 120 s, `DROPS` 256, `NEAR_M`, `THATCH_SHARE` 0.35, `TREE_S`.

## Changed test
`test_weather_acts` A6: the upper bound on the push went from 3.5 to 6.0 m/s2, because the number above was raised on purpose.
