# Cloud U part 4: rumours that lead somewhere

Branch `claude/cloud-u-rumours`. People in Belorgard tell of real places round the town, true, exaggerated or false
by who they are; each rumour is a mark on the player's map in the teller's words, and walking there confirms or
corrects it. Signposts, a bought map, a traveller's book of tales and high places reveal too (the map side is
`MAP.md`). Reached from New Journey by walking up to a person and pressing E.

## What the player meets

| Where | How | What happens |
| --- | --- | --- |
| Marta Quillfeather at the Flagon's serving board (or any resident out and about) | E, then "Rumours?" | After the town's own rumours (DialogueService), the resident tells one about a place near the town in their voice: *"Travellers talk of it: the game at the millpond reeds walks up to be shot. Just past the last houses south-west, off the road."* A toast "Rumour marked on your map: they say ...", a journal line, the quest log's rumour list (`PlayerQuestLog.record_rumor`), a map mark in the teller's words, the road it lies along known as told, and danger on the map for outlaws or beasts. |
| The same teller again that day | "Rumours?" | Up to `per_day` new ones (innkeeper 3, guard and hunter and child 2, others 1), then "As I told you: ..." |
| The place itself | walk within 22 m | The rumour resolves against what is there now: **true** ("As told: ..."), **exaggerated** ("Not as bad as told: a few beasts at ..."), **false** ("Not as told: the windmill is quiet: nothing walks there"). A journal line ("A rumour was true / grew in the telling / was false"), and the mark reworded ("The millpond reeds: less than told"). |
| Marta (an innkeeper keeps a few for travellers) | E, "A map of the valley? (12 copper)" | Paid from the one purse; every road and a 40 m band along it revealed, the places along them marked. Once per slot. |
| Any kept market stall | E at its counter, "A map of the valley? (12 copper)" on the stall's card | The same sale as Marta's (`ValleyRumours.buy`): one price, the same roads and fog, one map a slot whoever sold it. It is a quick copy: one place on it is 55 m wrong until the player stands there (MAP.md). |
| Marta | E, "A traveller's book of the valley? (6 copper)" | The 3 farthest places not yet marked go on the map ("the book names the hillfort"). Once per slot. |
| The town's signpost where the highroad leaves the square (23.5, -7.75) | `[E] Read the signpost` | The roads that leave the square (and any road passing within 14 m) and the places along them go on the map; a toast and a journal line name them. Junction signposts the grammar places (and RoadTraffic's signpost stops) are readable the same way. |
| A high place (10 m or more above the square) | walk up | The fog lifts round you out to 90 m + 6 m per metre higher (at most 260 m); a toast once per 32 m spot. |

## Who tells what (the teller table, `data/surfacing/rumours.json` `tellers`)

| Teller | true / exaggerated / false | Accurate on (then) | Likes to talk of | per day | False rumours claim |
| --- | --- | --- | --- | --- | --- |
| innkeeper | 0.6 / 0.3 / 0.1 | - | everything; x3 on what travellers saw | 3 | haunt, treasure, outlaws |
| traveller | 0.6 / 0.3 / 0.1 | what they saw (0.85 / 0.15 / 0) | the road, outlaws, beasts | 1 | outlaws, haunt |
| guard | 0.7 / 0.2 / 0.1 | outlaws, villains, sightings (0.95 / 0.05 / 0) | outlaws x3, villains x3 | 2 | outlaws |
| hunter | 0.65 / 0.25 / 0.1 | beasts, game (0.95 / 0.05 / 0) | beasts x3, game x3 | 2 | beasts |
| child | 0.1 / 0.7 / 0.2 (exaggerates two steps) | - | haunts x3, graves, caves, ruins | 2 | haunt, treasure, beasts |
| pedlar (merchant) | 0.55 / 0.3 / 0.15 | work, dwellers | work, ruins, the road | 1 | treasure, outlaws |
| pilgrim (priest) | 0.6 / 0.3 / 0.1 | shrines, wonders | shrines x3, wonders x2 | 1 | haunt |
| courier | 0.7 / 0.2 / 0.1 | sightings, outlaws | outlaws, sightings | 1 | outlaws |
| townsfolk (everyone else) | 0.5 / 0.3 / 0.2 | - | a bit of everything | 1 | haunt, treasure |

Belorgard's residents map to kinds by role (`resident_roles`): tavernkeep -> innkeeper, guard -> guard, merchant ->
pedlar, priest -> pilgrim, a child (age band) -> child, the rest townsfolk. Parts 1 and 2 pass their own tellers
(`traveller`, `hunter`, `pedlar`, `pilgrim`, `courier`, ...) to `tell()`.

## Model

- **Subjects** (`ValleyRumours.subjects`): Y's wild places (`ValleyPlaces.plan_list`; topic from the template:
  camp -> outlaws, haunt, battle, grave, ruin, shrine, wonder, work, dweller, entrance -> cave), Y's nests and hunting
  grounds (beasts / game, level from `WildNests.stage_of`), Y's villains' lair that is not already a place (the cult
  in the quarry hollow), and what the player saw (`hear_event`). Each has a live level 0..3 (an occupied camp 2, a
  cleared one 0; a laid haunt 0; a looted ruin 1; a nest by its stage). The Chronicle comes in through these: Y's
  planner sets the Chronicle's own sites (`get_sites`) near the town on their bearing, its lairs drive the nests,
  `get_notables` drives the villains.
- **RumourMill** (`game/world/rumours/rumour_mill.gd`, pure): picks a subject within 320 m of the teller the slot has
  not heard of (weights: topics, heard_bonus, nearness), draws honesty from the table, makes a claim {topic, level},
  words it (`claims`), says the way (`way`: distance band, 8-way bearing from the teller, the road it lies along), and
  on arrival `outcome(claim, truth)`: same topic at or under the real level -> true, above -> exaggerated, another
  topic or nothing there now -> false. RNG: `RealmRng` `STREAM_TRV_NEWS` keyed by seed, teller and day.
- **In the open country** (`REALM_REGION=1`, 24 December 2026) a teller's reach is `country_reach_m`: a child still 320 m, townsfolk 700, a guard 1000,
  an innkeeper 1200, a hunter 1600, whoever travels 2000. The way is said in miles, by the country road's own words and the town it lies by ("a good mile
  north-east along the road to Halafell, by Osundor"). All 88 kinds have a name, a claim true and untrue, and at least two kinds of tellers
  (`test_rumours_model` RC1, RC2); the war's camps and lines too (topic `host`).
- **RumourBook** (`rumour_book.gd`, GameSession subsystem `rumours`, PLYR per slot): rumours and their state,
  per-teller-per-day counts, heard events, wares bought.
- **ValleyRumours** (`valley_rumours.gd`, ValleyLife provider `"rumours"`): `tell`, `hear_event`, the frame (reveal,
  roads walked, high views, arriving, fading), signposts on the interact key, the talk hooks, buying.

### Mean, loop, bounds, knobs (VISION 2.1)

| | |
| --- | --- |
| Mean | a slot holds about `mean_open` (4) open rumour marks: under it a teller always tells; between it and `cap_open` (8) with chance (cap - open) / (cap - mean + 1); at the cap they only retell. Measured (RM4, 120 days, 3 tellers a day each telling up to their per_day, the player following one every other day): open 4..8, mean 6.9. |
| Loop back | a followed rumour retires (resolved, the mark reworded); an unfollowed one fades after `fade_days` (7) and its subject may be told again; heard events fade after 10 days. |
| Bounds | `cap_open` 8; `per_day` per teller kind; `resolved_keep` 24 closed rumours; `heard_cap` 16; `told_keep` 64 tellers; the map's own caps (MAP.md). |
| Knobs | the `regulation` block and the teller table in `data/surfacing/rumours.json`; prices in `talk`. |

## The contract for parts 1 and 2 (PLAN.md)

```
var r := ValleyLife.of(lv).provider("rumours")
if r != null and r.has_method(&"tell"):
    var said: Dictionary = r.call(&"tell", lv, {kind = "traveller", id = "party:17", pos = p, name = "a carter", from_place = "", to_place = ""})
    # {} or {rumour_id, text, line, mark, honesty, subject} (+ retold = true when it is one already told)
if r != null and r.has_method(&"hear_event"):
    r.call(&"hear_event", lv, {kind = "fled_bandits", pos = p, name = "the ford on the mill road", level = 2})
```

`hear_event` kinds map to the topic `seen` (`topics.heard`); the player's map gets danger there at once.

## Tests

| Test | Result | Planted faults |
| --- | --- | --- |
| `game/tests/rumours/test_rumours_model.gd` | 24/24 (pure, seconds) | PF1 a guard on plain odds fails RM1; PF2 no regulation passes the cap (open 45..49); PF3 nondeterministic draws fail RM3; PF4 no danger fading; PF5 no mark cap; PF6 fog off |
| `game/tests/rumours/test_rumours_journey.gd` | 12/12 (New Journey, about 3 min) | RJ11 a forged rumour about a place that does not exist resolves false |

Both registered in `tools/ci/run_godot_headless_ci.ps1` after `test_villains_journey`.

## Edits outside my own files (listed)

| File | Lines | What |
| --- | --- | --- |
| `game/scenes/valley/valley_life.gd` | 1 | `add_provider("rumours", ValleyRumours.new())` in `register_all` |
| `game/scenes/valley/valley_session.gd` | 1 | `RumourBook.register(self); MapKnowledge.register(self)` in `_register_session_subsystems` |
| `game/scenes/valley/valley_talk.gd` | 2 | `_scene_choice`: `topic:rumours` and `rumours:*` go to `ValleyRumours.talk_choice` (which still runs the town's own rumour topic first); `_decorate`: `ValleyRumours.talk_decorate` adds the map and the tales rows for a teller who sells |
| `game/scenes/valley/living_valley.gd` | 3 | `_refresh_orchestrator_context`: the map's world pins are fed with the region on or off (was region on only); `_map_world_pins`: appends `MapKnowledge.world_pins` |
| `tools/ci/run_godot_headless_ci.ps1`, `docs/SAVES.md` | rows | the two tests; two save rows |

No edit in `game/ui/`, `game/rig/`, `game/world/settlement/`, `game/world/region/`, `chronicle/`.

## Photo list (PC; old_empire seed 11 New Journey, 18:00; all of mine headless, llvmpipe / NOT GPU-verified)

1. Marta at the Flagon's serving board (-18.9, -23.8), 18:00-19:00: E, "Rumours?": the panel with her rumour line
   after the town's; the toast "Rumour marked on your map: they say ...".
2. The same talk: the rows "A map of the valley? (12 copper)" and "A traveller's book of the valley? (6 copper)".
3. The millpond reeds (-62, 50) from the mill road at (-40, 30): the toast "Not as bad as told: ..." on arrival.
4. The town's signpost (23.5, -7.75) from (21, -9): the prompt `[E] Read the signpost` and the toast after E.
5. The map screen after 1-4: the rumour marks (kinds `rumour_rumoured`, `rumour_exaggerated`, `rumour_known`...),
   which `MapScreen` draws today as ordinary pins; the PC lane decides their look.
6. The valley's highest ground near (-220, -212) (25 m, the square is 3.25 m): walk up from the barrow; the "From up here ..." toast.

## Not done

- The market stall's card sells the map (AUDIT_ITEMS.md 3) but not the traveller's book: that is the innkeeper's, and
  any merchant's met out of their stall.
- Books on shelves (a library or a shrine's book) are not readable objects; the traveller's book is a ware.
- The region (`REALM_REGION=1`): see REACH_rumours.md.
- Rumours about far towns (Chronicle settlements beyond the valley) are not told: only what can be walked to.

## Gates run (2026-12-22, Linux headless)

`test_rumours_model` 24/24, `test_rumours_journey` 12/12 (0 SCRIPT ERROR); neighbours `test_valley_life_hook` 5/5,
`test_ws3_talk` 19/19, `test_region_places` 31/31 (it reads `_map_world_pins`); `data_tools_ci.sh` 75/76 then the one
failure fixed (mod_lint spec: `surfacing/rumours.json` added to `data/packs/registries.json`; its test file 159/159);
`overhaul_checks_ci.sh` OK; theme_lint 0 T01 (baseline unchanged), l10n_lint 0/0, input_lint --strict-raw 0,
raw_rng_lint 0, save_audit --check OK, datalint 0, fork_drift fresh, config_reach 0 errors. No Makefile (no `make lint`).
