# The ground of the 88 kinds of place

How a kind of place gets its ground in the wide country: `game/world/region/place_ground.gd`, `data/world/place_ground.json`, tested by `game/world/region/tests/test_place_ground.gd`.
**When.** Ground can only be levelled while the country is designed (`RegionSites.plan`, before a page is built); a pad laid later tears at page borders. `WildCountry.plan` runs after that today, so its places get no level ground. So the rows of the 88 move into the design: `RegionSites.plan` asks for them after the towns and set pieces, and they are in `design.places` from then on. `ValleyPlaces._plan_country` reads `design.places` where there are any, and plans only dens and scenic places itself. A kind that also stands in Belorgard may then stand once more in the wide country; that is allowed.

**What a kind asks for:** one row in `data/world/place_ground.json`: `{"ground": ..., "half": [x, z], "level": true|false, "faces": ...}`. `half` follows the body (below); whoever builds one corrects `faces` in its own row.
| ground | what you get | for example |
|---|---|---|
| `level` | a level plot | hermit_cottage, caravanserai, mausoleum_row |
| `rise` | the top of a swell, clearly over the land 60 m round, open to the wind; a small level top | windmill, gallows_hill, tor, hillfort, kurgan |
| `headland` | the highest dry ground by a lake or the great water, water in sight on one side | lighthouse, wreckers_light |
| `shore` | dry ground, its front at the water's edge | shipwreck, salt_pans, smugglers_cove, frozen_ship |
| `shallow` | standing water of wading depth, with a dry bank beside it | fishing_weir, drowned_village, stilt_village_ruin |
| `channel` | a stretch of the river 5 to 15 m wide with no bridge on it, both banks dry and level; +X lies across the water, +Z looks upstream | floodgate |
| `bridge` | one of the country's own bridges, its road through the middle | toll_bridge, troll_bridge |
| `bank` | a slope that rises behind it, a small level porch in front | crypt, cave_mouth, abandoned_mine, chalk_figure, barrow |
| `cliff` | a step of 6 m or more behind it | cliff_dwellings, waterfall_grotto, natural_arch, slot_canyon |
| `roadside`, `crossroads` | beside the road, at its level | wayshrine, gibbet_cage |
| `wood` | under trees, with a clearing of its size | woodcutters_camp, witch_hut, sacrificial_altar |
| `mire` | a mire's or pool's edge | bog_body_site, peat_cuttings |
| `open` | the land as it lies, no pad | standing_stones, battlefield, fossil_bed |

**What a body gets:** `{kind, id, pos (Vector2, on the 0.5 m lattice), y (the level it stands on), yaw (local +Z is its front), half, ground, biome, road (id, or ""), way: PackedVector2Array (from its front to the road, or empty), water_y and water_at (where its ground has water), back_m (how much the ground behind it rises), pads, keep_rects}`. Pads are already in the design. Nothing grows in `keep_rects`. No two bodies, towns, roads or mouths overlap.

**By the water and over it.** `edge_z`: where along the place's own +Z axis the water begins. In the usual row by the water, +Z is the side of the water. With `"faces": "land"` in its row the place stands the other way round: its front (+Z) is the dry bank and the way in, the water lies behind it, and `edge_z` is minus the row's own (`fishing_weir` 3.5, `waterhole` 0.5). `bridge` and `channel` also give `span_half` (half the water or the bridge's length across), `drop_m` (the level or deck down to the bed), and a bridge gives `lane_half` and `deck_y`.

**Rules for a body.** Take your foot from `y` inside `half`, and from the page's live ground outside it. Foundations go 1 m under `y`: the ground at the edge of a plot may fall by that much. Never level ground yourself, never ask for a height at build time to move the thing. What needs more than 24 m either way is several parts.
**No ground of that word near by** (a dry land has no lake): the kind is not placed there; it never falls back on other ground, a lighthouse in a field is worse than none. `design.place_why` counts what was refused and why.

**Where one stands who comes to it:** `call` and `call_y`: before its front, or on the land behind it where its front is water. The row's own `pos` is that point; `ground.pos` is the middle of the place.
**A body of craft** (structures, props, `poi` parts) fills `ground.parts` before `RegionSites.plan` hands the row on: it is then a site like any other, built by its block, with its stand-in from afar. Any other body reads `RegionDesign.places`.
**What keeps off** (plants, herds, roadside scenes) reads `RegionDesign.grounds()`: the sites and the places.

**The room is the body's own.** `half` and `lay` come from the body's row (`data/surfacing/bodies/<lane>.json`) as soon as it has one, over the
row in `place_ground.json`: whoever makes a body wider or smaller changes one file. A body that says `level` gets its whole floor level, also
where its word is `bank` or `cliff` (then it is cut into the hill, `back_max` 8 m at the most); an `open` one keeps the land, and on a bank only
its porch is level. `bridge`, `channel` and `shallow` are never levelled for a body. `half` is the widest a seed may build.
**What is kept free:** `keep_rects` is the ground and 2.5 m round it (no trunk, so no crown through a wall); `keep_clear` is where one stands
before it and the way from its front to its road, 4 m wide. Three metres before its front the land lies at most 1.4 m over or under its floor.
Checks: `test_place_room` (all kinds, 40 countries, the pager's own scatter of trees).

## A camp that moves with the season

`nomad_camp` has, beside `ground`, a list `grounds` in its row (WildCountry.design_rows, PlaceGround.seasons): two or three
grounds like any other, its own among them, `apart_m` (300) or more from each other, only in the kind's `lands`. Each has
`season`: `summer` (the open, high one), `winter` (the sheltered one), `between` (spring and autumn, where there is a third);
`open_m` (metres over the land 64 m round it, 4 taken off for full woods) and `water_m` (to the nearest water, -1: none within
150 m). They are in that order: summer first, winter last. All are level already, for pads can only be laid while the country
is designed. `ground` is where the country's plan put the camp and may be of any season. A list of one: the land has no second.
A ground far from water is taken only where there is no nearer choice. Checks: test_place_ground (`camp_faults`).

**A running journey keeps what it has.** The rows are written into the journey (RegionLay "places", "nests") the first time and read from
there afterwards: a better finder, or a body whose row grows, changes new journeys only. `country_rev` 0 (the game of 24 December) had no
grounds. Its first opening by a later game keeps every place and den where that game had them (`ValleyPlaces.grow_country`), gives the old
places nobody has found their body where it fits just there (`PlaceGround.behind`), and lays new ones once where nobody has been by the
map's own grey: 80 m and the place's own reach from any uncovered cell or mark, clear of places, dens, lairs, stones by the road and all
that has a site. `test_country_kept` opens three such journeys and compares every house, road, bridge, stone, place, den and lair.
