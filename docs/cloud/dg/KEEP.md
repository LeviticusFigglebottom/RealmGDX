# DG keep: what a homestead holds on to

| Item | Where | Proved by |
|---|---|---|
| 1. Building and the hamlet in the open country | `ValleyWorks.land_why`, `_in_town_house`, `_gather_keep`: not on a town's plots, ricks or yards, nor where a place of the country stands | `test_dg_country_build_e2e` 35 of 35 |
| 2. A second player | `ValleyEarth.capture_slot` keeps the clods of a slot without hands here | `test_dg_two_slots_e2e` 23 of 23 |
| 3. A fire burning at the save | `alight` in the works' save row, `ValleyWorksFire.relight` | gate EMBERS of `test_dg_alive_fire_e2e` |
| 4. Carts and a road dug through | `game/ai/road_breaks.gd`, hooks in `road_traffic.gd`, news in `valley_caravan_parties.gd` | `test_road_breaks` 13 of 13; gate CART of `test_dg_alive_walls_e2e` |
| 5. A man walled in with no door | `HandBars.shut_in`, `valley_residents.gd`, a line in `valley_talk.gd` | gate SHUT of `test_dg_alive_walls_e2e` |

## Traps
- A bark is at most 48 letters with the speaker's name: lines of 24 at most.
- Only carts need `RoadBreaks`: people and beasts on the roads (RoadTraffic, RoadLife) go by `GroupWalk`, which asks HandBars.
- Hands cannot dig a road; only the ways (`dig(-1, ...)`) and what is dug beside it.
- A place of the country is known only near the player: ask the ground again when one stands there (`still_free` in `dg_alive_base.gd`).
- The import makes `.uid` files: stage by name.
