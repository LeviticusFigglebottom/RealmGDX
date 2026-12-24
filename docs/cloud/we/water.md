# The country's river: low, high and in flood (cloud WE, part WATER)

## How it was before this part (looked up 23 Dec)
- **On foot.** Water over half his height (0.81 m) floats him (`SwimController`). It costs stamina and nobody drowns (`ValleyWater`). The
  current was drawn and heard (`WaterFlow`), but it pushed **nobody**: neither swimmer, wader nor horse.
- **On horseback.** `HorseBody` refused water deeper than 1.1 m. The river was a wall for a rider, except at a bridge.
- **Shallow crossings: there are none.** `world/region/tools/ford_probe.gd` takes a cross-section every 6 m, over five worlds. The
  figure is the deepest water on the section:

| world | sections | shallowest | typical | under 1.1 m | wet width | bridges |
|---|---|---|---|---|---|---|
| 1 | 283 | 1.27 m | 2.25 m | 0 | 5 to 22 m | 1 |
| 2 | 271 | 1.08 m | 2.25 m | 1 | 7.5 to 23 m | 0 |
| 5 | 257 | 1.46 m | 2.25 m | 0 | 6 to 22.5 m | 1 |
| 11 | 289 | 1.14 m | 2.25 m | 0 | 6 to 23 m | 1 |
| 15 | 272 | 1.15 m | 2.25 m | 0 | 5 to 22 m | 0 |

  The one shallower section is always the sill on Belorgard's own north border. The bed is dug to one depth everywhere
  (`region_rules.json` `river.depth_m` 2.25). **Two of the five worlds have no country bridge at all.**
- **Note for the worldgen lane:** a true ford wants the bed raised to 0.5 to 0.8 m under the surface over some 8 m, where a lane or trail
  meets the river. That changes the plan's digest and the bakes, so it is not done here. Everything below then works on it unchanged:
  wading is held up to 0.35 m and pulled at the thighs, and a horse walks what is under 1.1 m.

## What a player meets now
Width decides instead of depth. North of Belorgard the river is under 12 m wide, and a horse swims it. South of Belorgard it is 18 m
and more, and she does not.

| | low | high (from 0.3) | flood (from 0.65) |
|---|---|---|---|
| water | as drawn | up to 0.3 m higher, browning | up to 0.45 m higher, brown |
| current | as drawn (1.5 m/s mid-river at the test place) | faster | up to twice that |
| on foot | he swims over, some 5 m down | farther down | some 8 m down; quick water moves a man who stands thigh-deep |
| on horseback, narrow | she swims it under him | the same, carried farther | she balks, and he is told why |
| on horseback, wide | she balks, and is said to swim it north of Belorgard | the same | she balks |

- **Signs before he steps in:** height, colour, speed and a deeper, louder voice (`WaterVoice`). One sentence at the bank for each state,
  at most once a day; one when a high river first has him ("Swim across it, not against it: by the bank it lets go"). Asked about the
  weather, people add that the river is up or in flood.
- **A bridge is always safe:** the lowest in the test world stands 1.98 m over that flood.
- **No trap:** a swimming horse looks for the place where the bank lets her out. Left alone out of her depth she swims ashore.
  The current never lifts anybody up a bank, and it has less hold there.
- **Belorgard** keeps its level, its colour and its still pull. The change comes in over the first 60 m outside its border. Lakes, pools
  and mires do not rise: their rims stand only 0.3 m over them.

## How it is made
- `WeatherActs.river01` -> `river_ways(r)` = {rise, quick, silt}; numbers in `weather_acts.json` `river`.
- `ValleyWeWater` carries it to **`RegionPager.set_river`**, the only place it is set. `water_y`, `current` and `is_walkable` read the same
  three numbers as the water material (`rise`, `quicker`, `silt`). A load sets them at once; otherwise they ease.
- **An honest raised picture without a new bake.** The water mesh also gets the cells a flood would cover (`RegionWater.brim`), hidden
  inside the bank at low water. The shader lifts the whole sheet, and `COLOR.b` says how much of the rise each point takes
  (`RegionWater.share`, which the rule asks too). Raised by 0.6 m the water spreads 4.6 m at the most past its nominal edge in the five worlds, and
  nowhere past 6 m; the level is known to 12 m.
- Nothing new is saved: the height was in the weather's save already.

## Tests
- `tests/we/test_we_water_unit.gd`: rise and fall; on one page of river, at three heights, each half metre compared between drawn sheet and rule,
  and the brim against the bank; the current; the horse's own answers metre by metre.
- `tests/we/test_we_water_e2e.gd`: a journey by keys, on foot and mounted, with F5 and F9 in the flood.
- Results with the new trunk joined (23 Dec): `test_we_water_unit` 22/22, `test_we_water_e2e` 19/19, `test_horse_river` pass, `test_n_water_e2e` 60/60,
  `test_far_water` 12 pass. Before that join only: `test_horse_ride` 71/71, `test_water`, `test_swim_and_needs` 36/36, `test_hub_bridge_ridden`, all pass.
- **Red: `test_we_ice_e2e` 21/22.** SE4 "a feast is kept, and told": nothing was told. It was 22/22 before the join. Not compared with the trunk alone.
- **Red: `test_out_of_the_water`, 2 rows in plate, in Belorgard** (OW5: 5 places, 4 at most; OW2: 1 of 54 holds him). Run before the join. Whether
  it is red without this part is **not known**: the comparison ran out of memory once and was stopped once.
- **Red: `test_valley_mounts` 111/112.** The time of a ridden tick: 114 to 117 us here, 111.5 us without this part, 100 allowed, on a busy box.

## Not proved, and open
- **Look.** One stretch was rendered at three heights with OpenGL on llvmpipe (NOT GPU-verified, plain grass for ground, and with the shader's
  depth-reading branch off, since it does not work there): the shader compiles, the brim climbs the bank without a gap, green turns to brown. The
  brown was made lighter after that. The PC should look at the flood's colour, the brim along the banks at half height, the
  60 m where it changes at Belorgard's border, and the far water: past the near pages it keeps its old colour and level.
- **Sound** was not listened to.
- **A thaw** brings the river to 0.26 in the test (9000 of lying snow in spring, no rain), just under what counts as high (0.3).
- After two days of rain it stands at 0.72: in flood, 0.32 m up.
- 14 of 16 places on the tested page let a horse over within 24 m. At the other two the rider has to look farther.
- **Cost.** A page of river has 11 % more water corners and takes some 10 to 25 % longer to mesh, on a worker (measured on a busy box). No frame
  time was measured in the country.
- The horse's swim is her walking clip with her back at the water; there is no swimming clip.

## The hole in the flood (24 December)
On the country's new ground she came over a river in flood at 1 of 16 places. She looks at two points before her, 0.9 and 1.6 m on; the ground lies in cells of half a metre, and one deep cell between the two was never
asked about. She stepped in, was afloat, and whoever is afloat is let on, so that nobody is caught. She asks the point between as well now (`HorseBody.water_between`; planted in `test_we_water_unit` H).
