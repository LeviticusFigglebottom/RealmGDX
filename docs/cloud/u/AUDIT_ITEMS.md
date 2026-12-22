# Cloud U: audit items

Branch `claude/cloud-u-audit`. Everything here was run on Linux, headless; nothing was looked at on a GPU.

## 1. The destrier's bond (AUDIT_1 #4)

**Player-facing:** nothing new. It was already fixed before this branch: the Royal Stables' "groom" takes an hour, bonds
once a day (again after dawn, 06:00), and the card's button goes off and says when.

- The fix is lane X's `c7dd33b8c` (`ValleySkillLessons` "groom" bound, `valley_activity_stations.gd`
  `_exec_stables_action`), and the ledger's groom shares the bound. Its test is `game/tests/life/test_fix_forge.gd`
  (FF4 the first press, FF5 the second refused), through the card opened by E. Its planted fault is on the forge only.
- Added: `game/tests/life/test_groom_bound.gd`, **7/7**, through the stables' real action
  (`perform_station_action("royal_stables", "groom_destrier")`): bond +115, clock +60 minutes; the second is refused with
  bond 0 and clock 0; another slot has its own day; the slot's save section keeps the day taken; the next day it bonds
  again.
- **Planted fault (GB6):** the bound let through (`planted_off`), as before the fix: the second grooming bonds +115 and
  the test's check for a refusal fails.
- **Not done:** the save check is the section's own round trip (`to_dict` through JSON to `from_dict`), not a whole save
  file (`test_life_skills` SK10 does that for the same section's "shift" bound). The hamlet scene's `groom_steed`
  (`hamlet_activity_stations.gd`) has no bound; it is not on New Journey's path and was left alone.

## 2. The arrival card and the place name (QA PLAY_1)

**Player-facing:** after a waystone trip (or the ferry) the News on arrival card says the day in the game's calendar:
*"2.5 hours on the road from Belorgard. It is 17 Ciderfall, Year 5."* (was *"It is y  5 m07."*). The HUD's place, its
banner and the calendar all say *Zanigard* there (the place stayed *Belorgard Village*), and out past the last houses
*The country round Zanigard* (was *Belorgard Valley*). At home nothing changes.

| File | What |
| --- | --- |
| `game/scenes/valley/valley_road_travel.gd` | `date_said(tick)`: the trip's last tick through `PlayerWords.date_words` (the pause menu's words, now with the day); Chronicle dates inside heard news are said the same way |
| `game/scenes/valley/valley_world.gd` | `_own_district`: on another town's ground (region off, `built_hamlet_idx` not 0) the two districts named after Belorgard take the town's name; every reader of `get_district_at` agrees |

- **Proof:** `game/tests/w_travel/test_arrival_truth.gd`, **7/7**, from New Journey: E at the wayfarers' waystone, `trip_1`,
  the card, the HUD, out of town, and back home.
- **Planted faults (AT5):** QA's own date line and place name fail the checks, and so does the walked world when its
  ground is told it is Belorgard's again.
- **Not done:** the towns are still the same scene (Z's and the lead's open item). Other lines that name Belorgard
  outright stay as they are in another town, for example the watch's card ("The watch of Belorgard") and the healer's.

## 3. The valley map at the market stalls

**Player-facing:** every kept market stall's card has a last row, *"A map of the valley? (12 copper)"*. One press buys it:
the price Marta asks, the same roads, fog and journal line. The row goes once the player has a map (from anyone); with
too thin a purse it is off and says *"Come back when your purse is heavier."*

| File | What |
| --- | --- |
| `game/world/rumours/valley_rumours.gd` | `stall_choices` (the row) and `stall_buy` (the same `buy` as in talk) |
| `game/scenes/valley/valley_deeds_presenter.gd` (another lane's) | 5 lines: the row appended in `open_stall`; the `rumours:` choice in `_on_choice` |
| `data/surfacing/rumours.json` | `talk.map_hint` |

- **Proof:** `game/tests/rumours/test_map_stall.gd`, **7/7**: New Journey, a night at the Flagon, a kept stall in the
  morning by E, the row pressed: 12 copper, every road known, 31 to 200 map cells.
- **Planted fault (MS6):** a real sale through the card at another price (15) fails the sale's check; it is undone before
  the true sale. Money taken for no map also fails the check.
- **Not done:** the traveller's book is still sold only in talk.

## 4. A region road ridden end to end (REALM_REGION=1)

**Player-facing (region on):** the travellers on the country's roads stand on the ground. Before, every one met on this
ride stood on Belorgard's own landscape height, more than 1 m off the ground there. A traveller says the places the road
joins: *"This is the road to Halafell. Back that way lies Beliawyn; on ahead, Halafell"*. Before, a road between two
junctions was *"the crossroads"* at both ends (7 of the 14 roads of this country), Belorgard's own road ends were *"the
pass"*, and the road was called by its first place (*"This is Beliawyn"*).
**Region off:** after a waystone trip the valley's roads start from the town the player is in, and the road that led
there leads back to Belorgard (`test_arrival_truth` AT6; its planted fault is the roads as they were named before the
trip, which is what they stayed).

| File | What |
| --- | --- |
| `game/world/roadlife/road_life.gd` | `_ground` asks the world, not Belorgard's landscape; `_town_sid`: roads and the Chronicle's caravans measure from the town the ground was built as, not from wherever the session says the player is; the roads are built again for another town; `_place_past`: a region road's ends are the settlements (or a pass, or a wild site such as *the haunted manor*) reached past them; distances count that way too |
| `data/surfacing/road_life.json` | `places.region_road_words` |

- **Proof:** `game/tests/roadlife/test_region_ride.gd` (full profile, about 4 min), **8/8**: New Journey (seed 11) with
  the region on; Halafell to Belunford, 1,043 m by four region roads, from 10:00. Three runs met 8, 6 and 6 parties
  (**7.7, 5.8 and 5.8 per km**), 4 or 5 kinds, longest stretch with nobody 270 m; nobody off the ground. On arrival the
  settlement and the HUD say Belunford. One traveller is stopped, asked the way, and names where they are bound.
- **Bands:** 2.5 to 30 met per km, at least 3 kinds, at most 700 m with nobody, nobody off the ground or bound nowhere.
- **Planted faults:** the same road for 800 m with `travel.traffic_density` 0 meets nobody and fails the bands (RR6);
  the old ground source would put all of the parties met off the ground (RR7); six planted results fail the judge (RR2).
- **Not done:** the rider is a body stood along the road 2 m a frame (as in `test_measured_ride`), not a horse on the
  keys. One route, one preset, one seed, one time of day. The parties' drawn bodies were not checked (headless draws
  no people). Wayside scenes and animals are still the valley's only; people alone are counted. The ride waits where
  the ground ahead is not up yet: up to 16 s at the first page and up to 5 s on the way, on a shared CPU without a GPU.
  `WildEncounters._ground` (cloud Y) reads the same Belorgard-only landscape, so staged road encounters out in the
  country are likely off the ground too; not tested, not touched.
