# The rehearsal of the switch (T, for the lead)

**24 December, 23:40 UTC.** Tree: `claude/cloud-t-switch` d7bfed25c = `claude/pc-country-pt3` f389ba79b (with your bake) + the switch. T's words (ade0b6197) are being joined on top on `claude/cloud-t-join`.

## The switch as it is turned here
`region_switch.gd` was on no pushed branch, so T wrote it: `game/world/region/region_switch.gd` (RegionSwitch). If you have one of your own, compare these points:
- **`NEW_JOURNEYS := NEAR` is the one line to turn** (`NONE` = off again).
- **A journey's country is decided when it begins and saved: `TRVL.country_rev`** (-1 the old valley, 0 the near country, 1 will be FC's). FC's field, one meaning.
- **A save without the number stays in the old valley for good**, unless it carries a `region_lay` record (begun by the developer's switch).
- `REALM_REGION` =1 or =0 still wins over everything, for tools and tests; unset is what a player has.
- At the title the next journey's country counts, not the last one's.

## What turning it showed so far
| What | State |
|---|---|
| Every script loads (20efa2eb9) | green |
| A new journey stands in the country, is saved, opened again, the hero where he stood | green |
| Saves of 18, 21 and 23 December and the seed 7 one: old valley, old hamlets, hero on the ground, saved by today's game and opened again | green on 20efa2eb9 |
| Such a save opened by F9 inside a running journey of the country | **was a fault, mended (f07de5b2e):** Belorgard's roster kept the country's towns (Torostead, Caelebrook ...). Its test runs again now |
| Lists of lands kept for the whole run (nests, the sound of a land) stayed those of the journey before | mended by reading (c3420d92c); no test of its own |

## Suites
495 suites that enter the valley or the menu and do not set the switch themselves are asked of the runners (`gate/REQ_1224_233500_switch-*.md`). Rows follow here.
