# WE: weather, season and water at the 88 kinds of place

Branch `claude/cloud-we-places2`, on Y's `claude/cloud-y-bodies` b5d6c5833 and Z's next6 (WE's weather in it). (`cloud-we-places` is its older draft, nobody needs it.) Rules: `game/world/pois/bodies/we/poi_sky.gd` (`PoiSky`); words and rules a kind:
`data/surfacing/place_weather.json`, 88 rows. One source: the sky and ground of the land the place lies in, as he meets it when he walks in.

## What a player meets
- **Every place of the 88 says how it is in this weather**, one sentence on its card (331 sentences, no two alike), and only while it is so.
- **In frost ice hangs from eaves and ledges,** never where a man stands to do a thing. Snow is not built in voxels: the overworld's own material lays it (the lead's rule).
- **Its people go in from a storm and a hard sky** and are back after it; whoever has a roof over his work, or a duty in it (lighthouse, ferry, clamps), stays.
- **The mill is tied down in a storm,** its cloths furled. **The salt pans** fill in the rain and whiten in a drought. **The weir** closes over, and no trap hangs under the ice. **The floodgate** is drawn up in high water and down when it is low or frozen in.
- **Work that weather forbids is refused with its reason,** on the card before he chooses, and at the thing itself: no raking in full pans, no cutting in frozen peat, no open skep in frost.
  Nothing else is lost by it, and it lasts no longer than the weather.
- `weather.consequences` 0: nothing is shut, nobody goes in.

## For the lanes (nothing has to be done)
`spec.sky`: `live acts snow` (0 to 3) `frost wet` (0 to 2) `flood` (0 to 2) `dry thaw storm state falls air_c season`. A spec made by hand has `PoiSky.MILD` (`live` false): the body is as it was before.
| ask | what for |
|---|---|
| `PoiSky.ice(spec)` | still water you draw is closed over: draw it as ice |
| `PoiSky.level(spec, usual)` | the height of running water you draw, over the floor |
| `PoiSky.freeze(c, y, i0, k0, i1, k1)` | a pond of your own closed over |
| `PoiSky.ripe(spec, usual)` | how ripe a salt pan lies |
| `PoiSky.sky(spec)["dry"]`, `["wet"]` | the pans are white, or full |
| a row's `draws: ["storm"]` | your script draws the storm (or `wet flood dry snow`): the body is grown again when it turns. Frost always does that, nothing else by itself |
| a row's `still` | conditions in which your parts of motion `wind` and `turn` stand |
Words of your kind you would rather have otherwise: change the row in `place_weather.json`, it is yours as much as mine.
Studio: `body_studio.gd -- kinds=<kind> sky=snow:3,frost:1`.

## Tests
`tests/we/test_we_places.gd` (every row, every body that stands; planted). `tests/we/test_we_places_journey.gd` (New Journey, keys: a storm and after, autumn into winter, F5 and F9 across it).

## Not proved
No frame was drawn on a GPU. **The snow that is drawn follows the land's look and not the weather** (nothing in the shaders reads the snow that lies): in a hard winter of the meadow the card speaks of snow nobody sees. Told to the lead for look. Water that worldgen lays (weir, floodgate) does not freeze by this; hot spring, ice shrine and well wait for Y's word. `flood` is one level for the whole country.
