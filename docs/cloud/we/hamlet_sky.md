# The hamlets answer the sky (25 December)

The lead's order of 25 December, point 3: washing in, beasts under the roof, shutters, nobody at the well in a cloudburst.
Belorgard and every settlement of the open country, by the same code: `game/scenes/valley/we/hamlet_sky.gd` (`HamletSky`), told by `WeWeatherLife` what
`WeatherActs.shelter` asks. Nothing is saved: after F9 the sky says the same again. `weather.consequences` 0: none of it.

## What was there, what was missing
| | before | now |
|---|---|---|
| washing | drawn into the houses' one mesh, out in every weather | what hangs on a line is a mesh of its own; it comes in while it rains, snows or blows hard, and is hung out again |
| shutters | none that move | in a storm, blizzard or blowing sand boards swing to over nine windows of ten, one after another within forty seconds |
| beasts | hens, dogs and cats went under a wall in Belorgard; in the country none did; penned beasts lay where they were | a roof on four posts stands in the pens of sheep, goats, pigs, cattle, horses and mules; in the wet they walk under it. The country's hens and cats go to a wall as well |
| the well | Belorgard's was empty already; in the country who had work stood there in the rain | nobody but a watchman on his post stands at a well while it rains; who works goes on working |

People leave and come back on their own feet, as before; what comes into view in a storm stands as the storm has it.

## How
- `split_washing` takes the cloths off a grown line by where they hang, so no cache is baked anew. `SettlementDress.build` and `VoxelOverworld` make the two meshes.
- `windows_of` reads a house's windows off its own lit panes, once a house model, on the worker. The leaves are one MultiMesh a site, there only while a shutter is not wide open.
  A house of Belorgard that burnt or was rebuilt (`CraftCellPatch`) gets none.
- `YardAnimals` puts up one roof a tick when a yard wakes, at the rim of the pen, off streets, walls and trees, not on a slope; it is solid, so it is a roof for the hero too.
- The crowd's word for rain is `&"pour"`: `wet`, and nobody at `SettlementCrowd.WELLS`.
- Numbers: `hamlet_sky` in `data/world/weather_acts.json`. Words: `hamlet_sky` in `weather_words.json` ("The washing! Get it in!", Belorgard only).

## Tests
`tests/we/test_we_hamlet_sky.gd` (parts, two worlds), `tests/we/test_we_hamlet_sky_journey.gd` (New Journey, a country hamlet and Belorgard, F5 and F9 in the storm).
Planted fault for both: `WE_HAMLET_PLANT=deaf`.

## What the PC must look at (nothing was drawn here)
`tests/we/hamlet_sky_look.gd` draws a cottage with its shutters open, half to and shut, a line hung and bare, and a roof: `-- out=<dir>`.
- The boards over the panes lie 0.06 m before the frame; a flower box under the window stands before them. Do they look right, are they too plain, and where a house has painted shutters standing open beside the window, does it look like two pairs?
- A lit window behind shut boards at night: its lamp still lights the ground.
- The cloths fade out over a second. Nobody is seen taking them.
- The roofs in the pens by day in fair weather: they always stand. Is the thatch right for a stone or a desert people?
- Cows and horses side by side under it: do they touch?
