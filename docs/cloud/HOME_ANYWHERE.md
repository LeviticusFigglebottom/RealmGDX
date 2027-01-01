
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

## The record of step 2 (written; test_home_place green on 2d7792696c, in the tree from the next push of claude/prod-worldgen-five)
`HomePlace` (`game/world/settlement/home_place.gd`). `HomePlace.of(session, design) -> Dictionary`, the same answer on every run:
- `kind`: `"basin"` or `"town"`; `settlement_id` (the Chronicle's), `id` (the plan's, as `hamlet_4`; `""` for the basin), `name`, `tier`, `people`, `pos` (Vector2), `radius`.
- `places`: role -> `{type, building_id, pos, door, dir}`; a role is absent where the town has none, so ask with `.get`. Roles: `inn`, `shop`, `smith`, `healer`, `temple`, `hall`, `stable`, `watch`, `board`, `yard` (also `free_m`), `gate`, `square`.
- `mouth`: `{site, pos, way_m}`, the dungeon with the shortest way from home.
- Who works at a role is not in it: that is the cast's (`SettlementPeople.cast`, by `building_id`), or the hand-written residents' in the basin.

Short ways to ask:
- `HomePlace.record(session, design)`: the country's own record of the home town (buildings, walls, quarters), `{}` for the basin. `HomePlace.id_of(session)`: only the plan's id, `""` = the basin.
- `HomePlace.sid(x)`: the Chronicle's number of the home settlement, also while no country is laid; `HomePlace.at_home(x)`: is he there now. `x` is the session or a node of its world.
- Do not use `AwayTown.home_of` for this: that is the basin's number and stays so.

How it is chosen and kept: the rule `start.place` of a New Journey (`"hub"` or nothing = the basin, `"hamlet_4"`, or `"any"`: the seed settles it). It is settled once and kept as `session.home_place`, in the save under TRVL `home_place`. A save without the word has its home in the basin, whatever its rules say.

Done by WORLDGEN: the record, its save, the place a journey starts at, and the count of ways to the dungeons (from home). Open, each for its owner:
- INTERFACE and X: the menu's list of lives (`main_menu.gd` `_build_takeover_list`) still asks the basin's settlement. `ValleyArrival.elsewhere` on claude/cloud-z-p4-reach reads `start.place` itself; `HomePlace.record(session, design)` gives the same.
- PEOPLE: whose neighbours and keepers he knows at the start. QUESTS: keeper, yard, smith and mouth of the first line by role.
- N and W: what only the home town has (stations, siege, hall, camp, night), one system at a time.

## How Belorgard stays whole
The preset beginning keeps today's basin and its authored data. The kind of home is decided once, when a journey begins, and kept in its save; a save without that word means the basin. Each step runs the old country numbers against their recorded sums.
