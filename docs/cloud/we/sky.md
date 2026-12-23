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
