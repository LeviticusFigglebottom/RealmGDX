# WE part SKY: the open country's sky on one body (heat, lightning, fog, gales, signs, shelter)

Branch `claude/cloud-we-country-sky`, on `claude/cloud-we-country`. Only with `REALM_REGION=1`, but for the lines marked (valley too).
Rules: `game/world/weather/we_open_sky.gd` (pure, over `WeatherActs`); numbers: `open` in `data/world/weather_acts.json`; the walked half:
`game/scenes/valley/we/valley_open_sky.gd` (a `ValleyLife` provider); words: `country` in `data/themes/fantasy/realm/weather_words.json`.
Every rule goes through `WeatherActs.bears` and `strength`: one hard thing at a time, and `weather.consequences` 0 is none.

## What a player meets
- **Heat.** Above 27 C the sun gathers in him: by the hour, his work (running and fighting most), his clothes. He is told ("Shade, water or lighter
  clothes would ease it"), his condition reads "Hot", then "Worn by the heat". It takes at most 30 % of the wind he gets back; a horse's gaits cost her up
  to 45 % more. A roof, a crown within 3.5 m, a hill or canyon wall between him and the sun, water, and early and late hours ease it. Never harm; with
  needs off nothing. With needs full, thirst was already faster in hot air; now shade eases that too.
- **Lightning.** In a storm, on open ground that stands highest, or under a lone tree: the air hums, the horse shies, he is told
  what to do 10 s before (never under 6). Down off the height, or crouched low clear of the tree (on foot), and the bolt goes into the hill beside him. If he
  stays: 40 % of his health and a stagger, and he always keeps 12 %. A wood, a roof, a settlement are safe. The bolts' minutes are the seed's: F9 brings the
  same one. Armour does not count: the rule in `m9_armour_materials.gd` has no live armour in the valley behind it.
- **Dawn mist.** Fen, moor, lakes, salt marsh and the others whose data name a mist have it at dawn as often as their fog says, under a fair sky: thick from 5:30,
  gone by 10. It is fog to every rule, the sky, the sound, the calendar and the forecast at once (`WeOpenSky.shown_state`, `with_mist`). An evening foretells it.
- **Gale.** Straight against a full gale he and his horse go 30 % slower, at his back nothing. The wind puts out no torch: the valley has no such rule.
- **Signs.** Coming into a land its name and sky are said once a day. The land ahead shows its own weather (fog, rain, storm, snow, sand, heat): a line, and a cap
  of cloud over it. Six hours before a change the land shows it (swallows low, a yellow edge, a ring round the sun); (valley too) herds leave off grazing and the
  cattle lie down before foul weather. A hot day is told in the morning.
- **Travellers** (valley too) can be asked "What will the weather do?"; they say what truly comes and what lies over the land ahead.
- **Shelter** (valley too). In snow those who sheltered from rain now do too; in a storm, blizzard or blowing sand everybody on the road but couriers and the watch
  stands at the verge. Washing, beekeeping and children leave the roadside in the wet, all other work in hard weather; camps, resting travellers and shepherds stay, so a
  camp to sit at is still there. Travellers see him, and danger, from less far in fog and dark.

## Readers of the weather in the country, checked
Already right: lairs, wolves, herds, fauna, finding places, foes in a fight, the forester. Wired now: the flight of road parties, the encounters' and fauna's
idea of fog (they read the sim past `WeatherActs`), the barks. A waiting road encounter never notices anybody, in any weather: nothing to shorten.

## Changes in the lane lead's files
`weather_acts.gd`: `state()` answers fog in a dawn mist; `coming()` tells of the mist. `weather_climate_sim.gd`: `get_snapshot()` and `to_calendar_extra()` go through
`WeOpenSky`; the sim's own `weather_state`, its chain and its save are untouched. `weather_acts.json`: the row `open`.

## Tests
`test_we_open_sky` 22/22 (rules; each check asked of a broken world too), `test_we_open_sky_journey` 17/17 (New Journey, seed 15, W, crouch, F5, F9, the traveller's
card; faults: consequences 0, the same height standing and crouched, a settlement). In both, the planted faults are caught.
In the journey the clock is run on to a bolt, the body and the horse are set down on the hill, the roof that shades him is a box put there, and in OJ6 60 of heat is given him.

Neighbours on the joined branch: `test_we_sight` 25/25, `test_we_sight_journey` (failed once of three runs: J4, the talk gave another line; not explained), `test_we_fire_weather` 13/13,
`test_we_settlement_sky` 19/19, `test_n_needs_unit` 9/9, `test_swim_and_needs` 36/36, `test_weather_acts` 33/33, weather climate 1120, `test_weather_lands` 23/23, road life model 37,
wayside model 30/30. `test_valley_mounts` fails its time check (102.8 and 169.9 us of 100 on a box shared by three; this part adds one multiplication to that tick; not measured without it).

## Not proved
- No frame was drawn. The hum is an electric cue pitched up, very soft.
- Hilltops are few: some 2 to 3 % of the ground and 1 to 4 % of the roads (seeds 1, 4, 15) stand high enough on foot; more from the saddle.
- The planner's own countries of those seeds hold no dry land: there heat comes only with a heatwave. The dunes and the savanna are proved by rule, not walked.
- Dawn mist, the gale and the cattle lying down are not in the journey; mist and gale are proved in the unit test, the cattle by nothing.
- A save made in the second or two between a bolt's minute and its fall, while the warning still runs, loses that bolt.
- The hero's drink at a country river works while he wades (it did before); no new wells.

## For the PC to look at
- The cap over the land ahead (`WeLandCap`, 90 soft boxes, faded in over 6 s) at noon and dusk: too plain, too square, too near? Fog low, storm tall, sand as a wall.
- Dawn mist over fen and lake, 4:00 to 10:00: it moves by the hour (the sim's step), so it may come and go in jumps.
- The bolt on him and beside him, on foot and mounted; the horse's shy; "Hot" beside the bars.
- Cattle lying down and herds standing with rain six to eight hours off.

## Numbers someone may want to change (`open`)
`storm.chance` 0.6 in each 24 minutes (30 s), `harm` 0.4, `rise_m` 1.5; `heat.regen_loss` 0.3, `mount` 0.45, `rise_s` 0.8; `gale.loss` 0.3; `mist.often` 1.0.
