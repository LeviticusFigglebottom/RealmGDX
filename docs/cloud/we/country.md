# WE: weather in the open country (core), 2026-12-23

Branch `claude/cloud-we-country` (on `claude/cloud-we-next4` + `claude/pc-one-batch5` b8ae65db5). `REALM_REGION=1`. Headless only: nothing here was seen on a screen.
**`chronicle/gdx` changed** (two fields in a settlement's row, `drought` and `drought_days`): the PC builds the DLL. Without it no drought is ever seen; nothing breaks. The history itself is untouched.

## What a player meets
- **Each land has its own ground.** Snow, mud and ice stay where they fell: from winter peaks into the dunes nothing comes along, and the peaks lie as he left them when he
  turns back (days between are lived through). Until now there was one ground for the whole world, and it walked with him.
- **Each land has its own weather.** Over a border the front above him holds (no sky flips), and forty game minutes on the land's own weather is there. The signs foretell that
  turn like any other (`peek_turns`, so birds, knees and answers are right). A land's own weather is a pure function of seed, land and calendar (`WeatherClimateSim.land_states`):
  what is seen from afar, said by travellers and met on arrival is one thing. Its odds are the biome's own `weather` block, as before; there is no second table.
- **Set down far off** (a waystone, a teleport) he meets that land's own weather at once; only who walks or rides over a border brings the front with him.
- **No plant holds him:** where a tree or bush has grown on the place he is set down on, he stands beside it (`ValleyWorld.beside_plants`, up to 6 m).
- **Rivers rise** with rain and thaw and fall again in about two dry days (`WeatherActs.river01`; one level for the country, since the rivers run through its lands).
- **A drought of the history is the sky he sees.** The Chronicle has cut harvests by drought all along while it rained on the player. Now rain passes by until the history's drought ends, the
  ground is dry, thatch burns, rivers fall, he is told when it comes and goes, and people say so when asked.
- **His strip drinks the rain.** The session told the farm "true" for rain where it reads a number: no field ever got a drop, and one midnight's sky stood for every day of a journey. Now each day gives what fell.
- **One hard condition at a time.** `WeatherActs.lead` names the hardest of footing, cold, heat, gale, thunder; that one is borne whole, any other by half at most and never as a second hard one
  (`bears`). His feet, his horse, those who fight him, his arrows and his body's warmth go by it. What he walks into himself (a flooded river, a hilltop under thunder) is outside it.
- **F5, F9:** the land, all grounds he has left, the river, the turn to come, the drought and what fell on the fields are in the save (optional fields; older saves open dry). The border watcher
  takes the land from the save, so a load on a seam no longer starts it over.
- `world.climate` no longer flattens the country: home lives under it as before, the lands (which the planner laid to that climate) have their own weather. It used to set every land to one biome's sky.

## A spring to a winter in nine lands (seed 5, share of the time)
| Land | mud, spring | mud, summer | lying snow, winter | rivers high, spring |
|---|---|---|---|---|
| meadow | 36 % | 13 % | half | 7 % |
| moor | 73 % | 37 % | deep | 20 % |
| fen | 75 % | 69 % | deep | 23 % |
| peaks | 26 % | 15 % | deep, till late spring | 16 % |
| steppe | 16 % | 5 % | half | 1 % |
| dunes | none | none | none | none |
| jungle | 91 % | 79 % | none | 75 % |

## Tests
`world/weather/tests/test_weather_lands.gd` 23/23 (pure, 7 s; plants: a save without the land's fields, the bare loads, the bare word that it rains). `tests/we/test_we_country_e2e.gd` from New Journey:
a border crossed with W, F5 and F9 in the middle, home again.

## Not proved
Frames; the cost of a crossing on the PC (2 ms here); a real drought of the history met in play (they are rare: the test sets the sky's own switch and reads the row).
