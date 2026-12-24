# WE: weather, season and water at the 88 kinds of place

Branch `claude/cloud-we-places`, on Y's `claude/cloud-y-bodies` and WE's READY tree. Rules: `game/world/pois/bodies/we/poi_sky.gd` (`PoiSky`); words and rules a kind:
`data/surfacing/place_weather.json`, 88 rows. One source: the sky and ground of the land the place lies in, as he meets it when he walks in.

## What a player meets
- **Every place of the 88 says how it is in this weather**, one sentence on its card (331 sentences, no two alike), and only while it is so.
- **Snow lies on it today, not for ever.** A place in the taiga is bare in its summer; one in the meadow is white in a hard winter. Ice hangs from eaves and ledges in frost, never
  where a man stands. A yard is dark with wet.
- **Its people go in from a storm and a hard sky** and are back after it; whoever has a roof over his work, or a duty in it (lighthouse, ferry, clamps), stays.
- **The mill is tied down in a storm;** weir and floodgate stand frozen.
- **Work that weather forbids is refused with its reason,** on the card before he chooses, and at the thing itself: no raking in full pans, no cutting in frozen peat, no open skep in frost.
  Nothing else is lost by it, and it lasts no longer than the weather.
- `weather.consequences` 0: the snow lies, nothing is shut, nobody goes in.

## For the lanes (nothing has to be done)
`spec.sky`: `live acts snow` (0 to 3) `frost wet` (0 to 2) `flood` (0 to 2) `dry thaw storm state season`. A spec made by hand has `PoiSky.MILD` (`live` false): the body is as it was before.
| ask | what for |
|---|---|
| `PoiSky.ice(spec)` | still water you draw is closed over: draw it as ice |
| `PoiSky.level(spec, usual)` | the height of running water you draw, over the floor |
| `PoiSky.sky(spec)["dry"]`, `["wet"]` | the pans are white, or full |
| a row's `draws: ["storm"]` | your script draws the storm (cloths furled): the body is grown again when it turns |
| a row's `still` | conditions in which your parts of motion `wind` and `turn` stand |
Words of your kind you would rather have otherwise: change the row in `place_weather.json`, it is yours as much as mine.
Studio: `body_studio.gd -- kinds=<kind> sky=snow:3,frost:1`.

## Tests
`tests/we/test_we_places.gd` (every row, every body that stands; planted). `tests/we/test_we_places_journey.gd` (New Journey, keys: a storm and after, autumn into winter, F5 and F9 across it).

## Pictures
`places_sky.jpg`: the mill of the taiga bare, under snow, from its step, and the winter camp. **llvmpipe, software-rendered, NOT GPU-verified.**

## Not proved
No frame was drawn on a GPU. Water of the weir, the pans and the spring is drawn by their scripts: until those ask, it does not freeze. `flood` is one level for the whole country.
