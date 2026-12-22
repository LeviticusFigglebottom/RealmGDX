# Lane N review part "town": a besieged town looks and acts besieged (play review item 26)

Branch `claude/cloud-n-rv-town` (from `origin/claude/cloud-z-all` 8ad22a4b). Item 26 of INBOX_Z (03:00 ET):
"A besieged town still has its bunting up, its market open and nobody on the road looking afraid; only the camp says
siege." Test: `game/scenes/valley/n/tests/test_n_siege_look_e2e.gd` (CI row `test_n_siege_look_e2e`, about 3 min).

## Cured before?

No. On 8ad22a4b a siege (`ValleySiege`, lane W) drew only the besiegers' camp; the market shut from day 3; the
residents' existing `town_acts` "siege" rule kept 70 % of people in, but only when the Chronicle's row said `besieged`
(a forced siege was not felt at all), and stall keepers, traders and the people still out did nothing different.

## How a siege is represented (what this reads)

- The Chronicle: `get_settlements()` row `besieged`, the host whose `goal` is the town (`get_parties`).
- `ValleySiege` (`game/scenes/valley/valley_siege.gd`, W) takes that into the walked town, or a forced one
  (`force()`), and saves it in TRVL (`valley_siege` subsystem). `ValleySiege.market_shut()` is the market rule (no
  truce bought).
- Nothing new is saved by this part: the look is drawn from ValleySiege's record every 0.2 s, so after a load it comes
  back by itself.

## What now happens (`ValleySiegeLook`, `game/scenes/valley/valley_siege_look.gd`, new)

| | under siege | when it lifts |
|---|---|---|
| bunting | the square's flag lines (`bunting_61/62/63/65`; 64 was never built) are hidden in the town chunk (`CraftCellPatch.hide_site`, no main-thread re-merge) | drawn as built again (`restore_site`) |
| stalls | while the market is shut (siege, no truce): `stall_a..e` hidden; in each place a bare table, two crates and a sack (AiVoxelModels, solid). The stall keepers, browsers and the road's traders (`stall_front`, `closing_stall`, `browsing`, `checking_caravan`, `loading_cart`, `hitching_mule`, `road_traffic`) stay indoors 05:00-23:30 (new town_acts rule `siege_shut`, 1000 per mille). No stall card opens; E at a stall says "The stall is packed away: the awning down, the stock crated. Nobody sells in a town under siege." The Market page refuses (W's `market_closed_reason`). | stalls back, keepers back at the counters, the ordinary shut-stall lines |
| people | a forced siege is felt like a Chronicle one (TownPressure `siege`: moods, the town's story and its barks, e.g. "Keep off the walls!"); the existing rule keeps 70 % in; whoever is out walks 1.6x (`ValleyResidents.hurry`) | reasons and pace as before |
| watch | two of the town's watch with spears and a barrier at the town's edge on the road toward the camp (24-36 m from the notice board, the first spot clear of buildings) | gone |
| TownMarks | if the class `TownMarks` exists at runtime (global class lookup), `set_town(sid, &"besieged", true, day, {by: "valley_siege", besieger_realm, since_tick})` on begin, cleared on lift (only our own mark); a `besieged` mark another lane set is read as a siege too | |

Market timing: `data/combat/walked_siege.json` `suspend_after_days` 3 -> 0 (reason written there): the stalls are
packed from the siege's first day (the reviewer saw an open market at once); prices still climb by severity and are
paid under a truce. W's `test_walked_siege_journey` stays 18/18 (it checks the market shut on day 3 and open under the truce).

Dev console (debug builds, the ` key; `DevGate`): `siege` lays siege now with the nearest host of an enemy realm
(`ValleySiege.force`); if the town's realm is at peace (a fresh New Journey often is), with the nearest host of any
other realm (forced, the Chronicle is not told). `siege lift` lifts it. This command is new (there was none); the
e2e uses it, typed key by key.

## Shared-file edits (function-scoped)

- `game/scenes/valley/valley_siege.gd` (W) `tick`: one line, `ValleySiegeLook.of(host).step()` every 0.2 s.
- `game/scenes/valley/valley_deeds.gd` `update_town_pressure`: the row through `ValleySiegeLook.row_for`, the reasons
  through `ValleySiegeLook.reasons_for` (two lines).
- `game/scenes/valley/valley_deeds_presenter.gd` `closed_stall_line` (the siege's line first), `try_interact` (no
  keeper while shut).
- `game/scenes/valley/living_valley.gd` `interact_candidates`: no stall keeper candidate while the stalls are shut.
- `game/ai/valley_residents.gd`: `hurry` / `SIEGE_HURRY`, set in `tick`'s plan pass, applied in `_live`.
- `data/ai/belorgard_residents.json` `town_acts.rules`: the new `siege_shut` rule (first).
- `data/combat/walked_siege.json`: `suspend_after_days` 0, a `look.words` section.
- `game/people/tests/test_town_acts.gd`: TA4 accepts `ValleySiegeLook.SHUT_TOKEN` as a real reason token (a token
  the valley adds, named by constant so a rename breaks it; not a loosening), 38/38.
- No edit in `game/world/settlement/`, `game/world/region/`, `game/rig/`, `game/ui/`, `chronicle/`. No saved field.

## Tests

`test_n_siege_look_e2e` (New Journey "A Land at War", seed 1, first town; keys only after the menu: N + "wait an
hour" to 09:00-16:00, ` siege Enter, the move key to a stall, E, ` siege lift Enter):

| run | result |
|---|---|
| fixed tree | **24/24**, 0 SCRIPT ERROR |
| unfixed tree (8ad22a4b code, siege laid directly since there was no console command) | **11/24**: 13 red (every LOOKS, PEOPLE and MARKET check, LIFT watch and keepers) |

Planted faults (each run once, then reverted):
- unfixed code: the 13 checks above (bunting, stalls, shutters, watch, reasons, keepers, indoors, hurry, talk, E at a
  stall, Market page, LIFT watch/keepers).
- P1 `besieged()` always true and the console command renamed: BEFORE bunting, stalls, reasons/keepers and SIEGE red (1/5).
- P2 the look sticks after the lift and a `push_error` on lift: LIFT bunting/stalls, watch, reasons/hurry,
  keepers/out, the shut stall's line, and ERRORS red (18/24).
- Not demonstrated by a plant: LIFT "the siege is lifted" and "a market open again" (W's `lift` / `apply_market`), BOOT.

Also run, green: `test_walked_siege_journey` 18/18 (a real Chronicle siege; the look runs there with 0 SCRIPT ERROR),
`test_town_acts` 38/38, `test_valley_town_crisis` green, `test_resident_schedules` 13/13, `data_tools_ci` 76/76.
Lints: datalint 0 errors, input_lint --strict-raw 0, theme_lint at baseline, config_reach 0 errors,
fork_drift fresh. Saves untouched.

TownMarks join (not committed): with `origin/claude/prod-burnt`'s `town_marks.gd` copied in and registered, the
lookup found it, the console siege wrote `{"by":"valley_siege",...}` (`town_changed` fired on and off), lift
cleared it, and a `besieged` mark set by another lane turned the look on and was not cleared by it.

## For the PC to photograph (Godot 4.8 with a display; debug build for the console)

New Journey, "A Land at War", seed 1, the first town offered, the first background. If the clock is not 09:00-16:00,
N and "Wait an hour". Shots at about 09:30, each before (no siege) and after ` siege Enter (wait 2 s), and again
after ` siege lift Enter:
1. Bunting: from the Flagon's forecourt (-22, -14) looking east over the square; the flag lines run at (0.5, -15.5),
   (10.5, -3.25), (-9.5, -1.5), (1.5, -25.5).
2. Stalls: stand 3 m in front of stall_a (-15.25, -5.5) at (-15.25, -2.5) looking north (-Z); and stall_d (10.5, -16)
   from (10.5, -13). Packed: a bare table, crates and a sack; no awning, nobody behind it.
3. The square's people: from the notice board (6.5, -22.5), a wide view; few out, walking fast.
4. The watch: with seed 1 the camp lies north-north-west (dir (-0.49, -0.87)): the two spearmen and the barrier at
   about (-8, -49), seen from (-6, -30) looking toward the camp at (-28, -84).
5. E at stall_a while besieged: the toast "The stall is packed away..." and no card.
Not GPU-verified: how the packed stall reads (a table where the striped stall stood) and the barrier's look. If the
table looks too bare, a lane with art time could dress it (boards over the counter).

## Not done / open

- Generated (region) towns: the region is off in New Journey; the look patches Belorgard's town chunk only.
- People "afraid" is moods, talk and pace; there is no cowering pose (none exists in ResidentPoses).
- The watch are stand-ins (StandIns), not residents: they do not patrol or fight; the town's guards keep their posts.
