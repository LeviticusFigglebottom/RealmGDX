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

- **Proof:** `game/tests/w_travel/test_arrival_truth.gd`, **6/6**, from New Journey: E at the wayfarers' waystone, `trip_1`,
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
