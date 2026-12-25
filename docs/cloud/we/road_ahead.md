# WE: the road changes with the weather, and he hears of it before he is in it

Branch `claude/cloud-we-road-sky`, on `claude/cloud-z-batch8` 1c814e3ba. Only with the country on (`REALM_REGION=1`).
Rules: `game/world/weather/we_road_ahead.gd` (`WeRoadAhead`, pure); the walked half: `game/scenes/valley/we/valley_road_ahead.gd` (`ValleyRoadAhead`, asked by `ValleyOpenSky`);
numbers: `road_ahead` in `data/world/weather_acts.json`; words: `road_ahead` in `data/themes/fantasy/realm/weather_words.json`.

## What was there, and what was missing
The ground of each land (snow, mud, ice), the river that rises, the mist at dawn and what they cost were there. He learned of them when his feet were in them.
Nobody told him of the road itself, and nobody told him what to do about it.

## What a player meets now
- **On a road, up to 640 m before the stretch,** one line, once in a turn of the weather (six hours): what lies on the road (deep snow, mud, morning mist), in which land, and what he can do:
  - **the way round**: by road where the country has one (which fork or which town it goes by, to the town his road leads to), else off the road over open ground (which side of it is clear), and how much longer it is.
    It is at most three times as long, has at most a quarter of the bad ground on it, is dry and nowhere too steep. It is looked over every few metres before it is told, on a worker;
  - **the time to wait**: "by noon", "by tomorrow morning", "in two days". It is the hour the forecast itself brings, reckoned with the same sums that will lay the ground;
  - when neither exists: that it lies for days, and that one can go through, slowly. No road is ever shut to his feet.
- **Before a river that is up,** from up to 150 m off: that it pulls or that it is in flood, where the next bridge stands (paces, compass) and when the water is down. Not when he is going to the bridge.
- **The mist over a marsh** is seen from outside it at dawn, with the cap of cloud the other weathers have.
- **Clay:** where a land's own data say that its soil clings when wet (today the badlands' `gumbo`), mud takes twice as much of the pace of feet, hoofs and wheels (`WeatherActs.clings`; a cart keeps 70 % where it keeps 85 % in the fen), and it is told as clay.
- **A traveller who is asked about the weather** tells how the road is that he has come along. If it is good he says nothing of it.
- `weather.consequences` 0: none of it.

## What is not in it
- **There is no ford.** Probed for the lead (`world/region/tools/road_water_probe.gd`: every metre and a half of every country road against the water over it, river, lake, pool and mire): in the near country of seeds 1, 2, 3, 5, 11, 15 and
  in the wide one of seed 15 (81 roads, 37,414 points) **not one point of a road lies under water off a bridge**. Seed 2 has no country bridge at all; there Belorgard's is the only one. The test holds it for four near countries and the wide one, and a road laid through the river is caught.
  So the river bars only who leaves the road, and he is told of the bridge. A ford is the slopes lane's or worldgen's to dig; the words for it would be an hour's work.
- **Roads rarely go round.** The country's roads are a tree: over all stretches tried, one road round in the wide country and none in the four near ones. That is why open ground is looked over: 38 ways round out of 185 stretches. Else there is the time to wait.
- **A pass** is a road through a land with deep snow. Within a land the snow lies as deep on the hill as in the hollow.
- **The hour holds for one who waits for it.** Once he walks into a land, the sim goes on with the front he brought, and the land's days may turn out otherwise than they would have without him; from then on he is told by the new forecast. That is how the sim was before.

## Tests
`tests/we/test_we_road_ahead.gd` (four countries: the net, the forecast hour by hour against the clock run on, every way round, words), `tests/we/test_we_road_ahead_e2e.gd` (New Journey, keys, F5 and F9). Each has its planted faults.
On the last code of the rules: 52/52 and 17/17.

## Not proved
No frame was drawn on a GPU. The longest look took 15 ms on this busy box, before its forecast was kept for the hour; it is not measured on the PC.
No way round was walked by keys: it is proved dry and passable on the design, not among trees and bushes.
Snow, clay and mist were not met in the journey (it found mud); they are proved by rule.
