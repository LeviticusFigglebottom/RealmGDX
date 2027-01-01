
# A journey whose home is a generated town

WORLDGEN, 1 January. From reading the code; nothing of it has been played. The five steps are accepted; step 5 waits until 1 to 4 have been played.

## What exists
The rule `start.place` already begins a journey in another settlement of the country, and the New Journey page offers it: he arrives on that town's road. But the hand-made valley still lies in the middle of the map, and much of the game still treats it as home.

## What hangs on the hand-made basin
- **Ground:** a fixed square of 512 m at the map's origin. The country's plan, its roads, pages and river are built round it; about 50 scripts name its builder.
- **Places:** hand-set zones, seats, patrols and use points; the craft stations at the smithy.
- **People:** 18 hand-written residents with their ties, schedules and memories in the save.
- **The first line:** inn, market, yard, crag, stable and barrow at fixed coordinates.
- **Only in the walked town, by their own descriptions:** the siege, the faction hall, the sellswords' camp, the night life, and one set of houses to buy. Country towns have houses to buy of their own.
- **Saves:** `home_land`, `home_land_seed`, `home_land_rev`. The draw of a home land changes only what grows there and its colours.

## What country number 5 gives a town already
Ground, walls, quarters, trades, named people with homes and days, shops, beds, boards, law, schools, empty houses for sale.

## Steps, each playable by itself
1. **The start made good.** Towns and cities are offered first, the promised bed is there, every town has its yard. WORLDGEN. PEOPLE: the home town's people come from the world in every beginning but the preset.
2. **Home is a record, not a place.** One question, answered by the basin or by the plan. WORLDGEN makes it, PEOPLE and N read it. Fields below.
3. **The first line asks for roles.** Keeper, master of the yard, smith and mouth come from the record; its words lose their fixed names. QUESTS with PEOPLE.
4. **What only the home town has follows home.** Stations, siege, hall, camp, night: one system at a time. N, X, W.
5. **The valley becomes an ordinary place, or is absent.** The country is planned round the chosen home and the square is ordinary land: plan, pages, far view, river. It needs a country number of its own. WORLDGEN with PERF and NATURE.

After step 4 the player has a generated home while the valley still lies somewhere in the world. Only step 5 removes it.

## The record of step 2 (the fields are fixed here; the code is NOT written yet)
`HomePlace.of(session, design) -> Dictionary`, the same answer on every run:
- `kind`: `"basin"` or `"town"`; `settlement_id`, `id` (the plan's record, `""` for the basin), `name`, `tier`, `people`, `pos` (Vector2), `radius`.
- `places`: role -> `{type, building_id, pos, door, dir}`, a role absent where the town has none. Roles: `inn`, `shop`, `smith`, `healer`, `temple`, `hall`, `stable`, `board`, `yard` (also `free_m`), `gate`, `square`.
- `mouth`: `{site, pos}`, the nearest dungeon a beginner can enter.
- Who works at a role is not in it: that is the cast's (`SettlementPeople.cast`, by `building_id`), or the hand-written residents' in the basin.

## How Belorgard stays whole
The preset beginning keeps today's basin and its authored data. The kind of home is decided once, when a journey begins, and kept in its save; a save without that word means the basin. Each step runs the old country numbers against their recorded sums.
