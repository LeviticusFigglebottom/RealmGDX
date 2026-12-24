# WE part SIGHT: fog, rain and dark shorten sight; people and beasts answer the weather; its signs can be read

Branch `claude/cloud-we-sight`. One place looks at the sky: `game/scenes/valley/we/we_weather_life.gd` (`WeWeatherLife`, owned and ticked by `AiDirector`, four looks a second). It asks `WeatherActs`; everybody asks it. Nothing new is saved: after a load the sky says the same again.

## What the player meets
- **Witnesses.** A theft or a fire in fog, rain, storm or dark is seen from less far (18 m x `WeatherActs.sight`; what is heard within 4 m is unchanged). The card's hint says beforehand "The fog is thick: nobody sees far in it."; afterwards "The fog hid you from Marta and 3 others." A fire lights its own scene: the dark does not count for it, the air does.
- **The watch.** A pursuing guard loses him sooner (120 m x sight, never under 40 m): "The watchman has lost you in the fog. He goes back to his rounds."
- **Foes and beasts.** The crag's men notice him at 22 m x sight, wolves at 18 m x the better of eyes and nose (fog does not fool a nose), lairs, stags, herds and the region's game likewise. Once a day for each cause: "The fog hides you. Somebody near would have seen you on a clear day." One already after him keeps him: a bandit within 14 m, a lair's beast within 12 m, whatever the weather.
- **Finding places.** His own sight is as short: places are found from nearer in fog and by night. A nest is still found 2 m outside its reach.
- **A light.** Pitch torch and horn lantern could be bought but did nothing. Now their quick key lights them and puts them out: he sees by it and the dark no longer hides him. Rain (not a lantern) puts a torch out, and it says so. Not saved lit.
- **Belorgard.** Storm, blizzard, blowing sand: whoever is idle goes in, to the Flagon or under the eaves; children are called in; Dain and Tessa cover their stalls and go, the others trade on. E at a covered stall says who has gone, when he is back and who still trades. The healer and the priest wait under their own eaves, where they can be asked. The watch keeps its posts and stands three times as long at each. In plain rain and snow only the idle and the children go in. When it passes they come back out. Hens, dogs and cats go under a wall. The Flagon's and the stable's lamps burn in a gloom by day, and the watch carries its lanterns.
- **The other settlements.** Their people go by the same sky: in plain rain or snow the children and those without work go home, in a storm everybody who has a roof (a watchman keeps his post), each within seven minutes and by the street; come upon in a storm, they are in already. "What will the weather do?" can be asked there too.
- **Slept through.** When the clock leaps (a night, a long wait) and the weather turned in it, everybody stands where it has long put them.
- **Signs.** Within eight hours of a change people remark on it in passing ("Storm by evening. Mark me."), the old nearly always, others one time in three; the region's flocks come down and fly low before rain or worse. "What will the weather do?" stands in every resident's talk beside small talk and is answered with what truly comes and the rough hour. Small talk itself now knows the live sky (it always said "clear").

## Tests
`test_we_sight` (unit), `test_we_sight_journey` 17/17 from New Journey (J8: weather that turned while he slept is taken in before he wakes; PLANTED: the fog lifts and the crag's men see him), `test_we_settlement_sky` 19/19 in two settlements of two seeds (PLANTED `WE_SKY_PLANT=deaf`: ten checks fail).

## Not proved
- Nothing was looked at: no picture, no llvmpipe render. Covers, carried light, low birds and the crowd under the eaves are checked only as state.
- Road traffic, and Maud at the stable, do not answer the weather or the question.
- Windows: the houses' panes glow the same at every hour, so there is nothing to light early.
- `bubble_ai_director.gd`'s severe-weather rule stays unused: the walked town never runs it.
- Penned beasts only stand or lie; the horses of the stable do not go under its roof.
- The turn costs one schedule plan per person, spread over six game minutes; no frame time was measured on the PC.

## For the PC to look at
- Market square, storm (pause menu, weather row), 10:00 to 16:00: the cloths over two or three stalls (`WeWeatherLife.cover_mesh`, plain boxes and one colour), who stands where under the eaves, the Flagon's lamp by day.
- The hero with a torch and with a lantern lit at 23:00, first and third person: does it sit well at the left hip.
- Clear sky with rain coming in the open country: flocks at 7 to 9 m, not through crowns or roofs.

## Shared files touched
`people/crime_witness.gd` (optional `sight` on an observer row, `hidden_from`), `valley_deeds.gd` (`weather_hid` in the record), `valley_deeds_presenter.gd`, `valley_law.gd`, `valley_law_life.gd`, `valley_watch_pursuit.gd`, `valley_combat_encounters.gd`, `living_valley.gd`, `wild_bestiary.gd`, `monster_ai.gd`, `wildlife_herds.gd`, `region_fauna_view.gd`, `yard_animals.gd`, `ai_director.gd`, `valley_residents.gd`, `resident_schedule_table.gd`, `valley_talk.gd`, `valley_places.gd`, `n/valley_sight.gd`, `flagon_door.gd`, `valley_mounts.gd`, `items/player_gear.gd`, `items/valley_gear.gd`, `items/data/items.json`, `data/ai/belorgard_residents.json`, `belorgard_places.json`, `ambient_barks.json`. Words: `data/themes/fantasy/realm/weather_words.json`.
`WeatherActs` gained `beast_finds`, `loses_at`, `shelter`, `gloom`, `lamp_hour`, `fair_in_h`; `weather_acts.json` the rows `shelter`, `gloom`, `open_flames`, `keep_m`.
Changed test: `people/tests/test_town_acts.gd` TA4 accepts the two sky tokens `weather_wet` and `weather_hard` (they come from the sky, not from TownPressure).

## Numbers someone may want to change
`keep_m` (foe 14, beast 12, watch 40 m); who shuts his stall (`who` in the `weather_hard` rule); shares 30 % Flagon, 35 % eaves; post stand x3; remarks 1 in 3 within 8 h; torch drowns at half its heat (plain rain does it); low flight 7 m.
