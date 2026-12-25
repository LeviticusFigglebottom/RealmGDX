# WE: the road changes with the weather, and he hears of it before he is in it

Branch `claude/cloud-we-road-sky`, on `claude/cloud-z-batch8` 1c814e3ba. Only with the country on (`REALM_REGION=1`).
Rules: `game/world/weather/we_road_ahead.gd` (`WeRoadAhead`, pure); the walked half: `game/scenes/valley/we/valley_road_ahead.gd` (`ValleyRoadAhead`, asked by `ValleyOpenSky`);
numbers: `road_ahead` in `data/world/weather_acts.json`; words: `road_ahead` in `data/themes/fantasy/realm/weather_words.json`.

## What was there, and what was missing
The ground of each land (snow, mud, ice), the river that rises, the mist at dawn and what they cost were there. He learned of them when his feet were in them.
Nobody told him of the road itself, and nobody told him what to do about it.

## What a player meets now
- **On a road, up to 640 m before the stretch,** one line, once in a turn of the weather (six hours): what lies on the road (deep snow, mud, morning mist), in which land, and what he can do:
  - **the way round**, when the country has one: which fork or which town it goes by, to the town his road leads to, and how much longer it is. It is at most three times as long and has at most a quarter of the bad ground on it;
  - **the time to wait**: "by noon", "by tomorrow morning", "in two days". It is the hour the forecast itself brings, reckoned with the same sums that will lay the ground;
  - when neither exists: that it lies for days, and that one can go through, slowly. No road is ever shut to his feet.
- **Before a river that is up,** from up to 150 m off: that it pulls or that it is in flood, where the next bridge stands (paces, compass) and when the water is down. Not when he is going to the bridge.
- **The mist over a marsh** is seen from outside it at dawn, with the cap of cloud the other weathers have.
- **A traveller who is asked about the weather** tells how the road is that he has come along. If it is good he says nothing of it.
- `weather.consequences` 0: none of it.

## What is not in it
- **There are no fords** in the country (water.md): every road crosses the river on a bridge, and the bridges stand over the flood. So the river bars only who leaves the road.
- **A pass** is a road through a land with deep snow. Within a land the snow lies as deep on the hill as in the hollow.
- Clay is no more muddy than other soil: mud goes by the rain each land gets. A number a land for its soil would be worldgen's.

## Tests
`tests/we/test_we_road_ahead.gd` (four countries: the net, the forecast hour by hour against the clock run on, every way round, words), `tests/we/test_we_road_ahead_e2e.gd` (New Journey, keys, F5 and F9). Each has its planted faults.

## Not proved
No frame was drawn on a GPU.
