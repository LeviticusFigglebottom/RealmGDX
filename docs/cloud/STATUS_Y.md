# STATUS Y (cloud lead Y: encounters, villains, places worth finding)

## Handoff (2026-12-22, lane Y session 4; for the next Y session, and for Z)

### Branches (all pushed; never force-pushed)
| Branch | Full sha | Base | State |
|---|---|---|---|
| `claude/cloud-y-country` | `372fed6664e88e92af40550b7e7444fb9e3046f4` (after `0e5656d7`, where the gates ran, only the count tool and COUNTRY.md changed) | merge of `cloud-z-all` `fbef1350` (still its tip when this was written) | **READY. Merge this one branch**; it contains everything below and session 3's READY work |
| `claude/cloud-y-nests`, `claude/cloud-y-encsave` | `b30adf7b`, `e5629030` | `cloud-y-country` `e54691e4` | part branches, contained |
| older `claude/cloud-y-*` | see the log | - | contained or merged in `cloud-z-all` |

### What is new
1. **Audit 2, all three places and the text slips.** The den, the wallow and the grotto change the pack, the purse, health, or who comes at you; a
   driven-off pack lies low for 10 days. Mills and barrow tell sentences, not state lines. `docs/cloud/y/PLACES.md` "After QA audit 2".
2. **Density.** Uneven gaps, quiet after a find and after a town, 210 s of play between meetings, no kind of place twice in the country,
   no words while running past. Y's own looks, measured on three seeds: one in 163-236 s at a walk (the aim), 94-134 s at a sprint. All looks
   together (towns, tolls, carts included): 72-104 s at a walk, 51-68 s at a sprint, above the aim by number. `COUNTRY.md` "second pass".
3. **Country dens and hunting grounds**, 3-5 a seed, about half off in the pages; 27 nest kinds and 22 grounds by biome.
4. **The encounter before you is saved**, a running fight too. On the old code a load in mid-fight was booked as a win.
5. A den near the road sends its own beasts (before: any beast of the land, and its raw id could reach the words).

### What is proved, headless Linux (no frames), 0 SCRIPT ERROR in every run listed
Command: `XDG_DATA_HOME="$(mktemp -d)" $GODOT --headless --path game --script res://tests/wild/<test>.gd`
| On sha | Tests |
|---|---|
| `0e5656d7` | `test_wild_country_places` 6/6 + 2 SKIP (twice), `test_wild_country_nests` 8/8, `test_wild_places_reach` 9/9, `test_wild_places_change` 10/10, `test_wild_places_journey` 13/13, `test_wild_places_data` 14/14; fork_drift fresh, public_lint 0 |
| `3dda5744` (one small places fix before) | `test_wild_director` 58/58, `test_wild_nests` 12/12, `test_wild_country_data` 12/12, `test_villain_roll` 18/18, `test_wild_country_encounters` 8/8, `test_toll_takers_strike` 5/5, `data_tools_ci.sh` 78/78 (its lints included) |
| `5cfda135` (before the dens were thinned) | `test_wild_encounters_journey` 21/21, `test_wild_road_party` 6/6, `test_villains_journey` 16/16, `test_wild_encounter_save` 14/14 |
| `fb9692dd` or before | `overhaul_checks_ci.sh` exit 0 (report-only) |

Fail without the repair: `test_wild_places_change` 2/10 on `cloud-z-all` `fbef1350`; `test_wild_encounter_save` 4/14 on `e54691e4`.
No `chronicle/` change (no DLL rebuild).

Two tests were changed, not loosened: `test_wild_country_places` walks seed 5 (seed 11's road now passes one country place on purpose),
thresholds as before; `test_wild_encounters_journey` may answer "wait" when beasts are drawn, which offer no talk.

### NOT proved
- WC3 (a country place hidden by a rise, live) and WC6 (the ten nature kinds) SKIP: no such spot on the route; `prod-nature` not merged.
- Saving an encounter with the country on, or one that carries a villain's or a den's hook, was not walked.
- No frames at all: everything here still needs the PC's eye.

### Known faults, not Y code
- **Engine crash, 3 times in about 45 long runs** (`test_wild_places_change`, `test_wild_country_places`, the count on seed 13): "/root: caller
  thread can't call propagate_notification", signal 11, the same addresses each time (godot+4462bd1, +4465595, +4465822, +4dd3ca5). Each
  passed when run again. It is the trace other lanes report (STATUS_GT, GT2, N, MQ). No Y code runs on a worker; the cause was not looked for here.
- The region's floor dropped nobody in the logs kept from this session; session 3 saw it in about half. Not looked into.
- The two shrines at (88,-14): with Z (`cloud-z-fix-audit2`).

### Shared and PC-lane files touched (all function-scoped)
`game/scenes/valley/valley_combat_encounters.gd` (`wolves_lie_low`, `set_wolves_lie_low`, one term in `_tick_wolf`);
`game/scenes/valley/valley_session.gd` (one line in `load_valley`).

### Next steps, in order (each with its "done when")
1. When `prod-nature` is in `cloud-z-all`: run `test_wild_country_places` with fine flora on. Done when WC6 passes, and the count (`country_count.gd`)
   on three seeds is not denser than COUNTRY.md's last table.
2. Beast bodies in encounters and country dens (card fights now): needs a beast spawner outside the PC's combat file. **Blocked** on the PC monsters lane.
3. A country journey over months: winter, famine, resettling (only in pure tests now).

### Photo list and species for the PC
Lists: `PLACES.md`, `ENCOUNTERS.md`, `VILLAINS.md`, `COUNTRY.md`. New, seed 11 old_empire: the wolf den after driving them off (112,147) at dusk; the grotto's ledge
(-73,-155); with `REALM_REGION=1`, the elk stand at (340,-245), and the wayside of seed 5 at (317,-15).
Bodies wanted most: wolf, dire_boar, cave_bear, hedge_goblin, giant_spider, moor_hound, gloom_moth; then black_dog, barrow_wight, red_deer, elk, roe_deer.

### Decisions and why
- Thinning stopped where the wild meets the aim: emptying the roads further to make up for the towns would make them dead.
- A running fight comes back as a fight: as "waiting" it could be farmed, left out it was an escape by F9.
- One thin trunk or post no longer hides a place (it did, from clear ground); walls, rises and thick woods still do.
- Session 3's decisions stand (an hour of play for no-repeat; places found only in sight; W's road party counts as the encounter).

### Toolchain traps
`cloud_linux_toolchain.sh` took 15-20 min from cold. Three godots at once on 4 cores is the most that stays reliable. After a merge that adds a `class_name`,
run `--import`. Count `^SCRIPT ERROR`. On rc=134 read the log's tail: the engine crash above, run it again and write it down.

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| **days two to four (threads) + the other villages** (INBOX 18:05 ET, all four points) | `claude/cloud-y-onward` | `69bf029b` | **READY** on `cloud-z-all` `48e000a1` + `cloud-y-country` | on this merge: `test_onward_data` 8/8, `test_onward_journey` 13/13, `test_onward_villages` 25/25, places_reach 9/9, wild_encounters 21/21, villains 16/16, stories 11/11, z_e_rule 8/8, talk_live 11, released formats 50/50, 0 SCRIPT ERROR; theme 0 T01, data_tools 84/86 with one colour default red, repaired in the head (that lint and its tests rerun green, the whole list not) | `ONWARD.md` and `VILLAGES.md`, photo lists. No `chronicle/` change |
| the same on the one tree | `claude/cloud-y-one` | `ba012807` | WIP: merged with `claude/one` 53349156, lints clean, suites to run | prompts use `[@interact]` | **Z: take this one if you build on `one`** |
| scenic places by biome, 74 (INBOX evening) | `claude/cloud-y-scenic` | see log | WIP: words, acts, planner; the walk by keys running | `test_wild_scenic` 5/5, `test_wild_country_data` 12/12, `test_wild_country_places` 6/6 + 2 SKIP | `SCENIC.md`: 74 forms written for look and nature, **none built** |
| **all of session 4** (audit 2, density, country dens, saved encounter) | `claude/cloud-y-country` | `0e5656d7` | **READY** (contains `cloud-z-all` `fbef1350`) | see the Handoff table | the Handoff photo list |
| **country (INBOX 07:05 ET items 1-4, merged)** | `claude/cloud-y-country` | `b4895b9e` | superseded by the row above | 12 Y suites green, 2 SKIP with reasons (see Handoff); data_tools 76/76; input strict 0, theme 0 T01 (12978 = baseline), raw_rng 0, l10n strict 0/0, save_audit OK, fork_drift fresh | merge this one branch (contains fix-roadparty and the three country parts). `docs/cloud/y/COUNTRY.md` before/after; photo lists in `ENCOUNTERS.md` and `PLACES.md` "Country" sections |
| country: encounters fit the ground (item 3) | `claude/cloud-y-country-enc` | `47663e85` + pacing in progress | gates green on its merge with fix-roadparty (contains `cloud-z-all` `8ad22a4b`): director 50/50, `test_wild_country_encounters` 8/8 (4/8 on base code: CE3 refugees inside Belunford, CE4 no ground, CE5 no country roads, CE6 no hour window), encounters_journey 22/22, road_party 6/6; lints 0, theme baseline, save_audit OK | not READY yet: play-time pacing after the count (one meeting a minute) being added |
| country: every place an act; nature set pieces (item 2) | `claude/cloud-y-country-places` | - | running (subagent) | - | - |
| country: count as a player meets it (item 1) | `claude/cloud-y-country-count` | `403a1c23` | "before" table done | tool `game/tests/wild/tools/country_count.gd` (not CI), 3 seeds x 3 towns, 0 SCRIPT ERROR | `docs/cloud/y/COUNTRY.md` |
| fix road party (OWNERS "Road encounters" open item) | `claude/cloud-y-fix-roadparty` | `64c71d62` | **READY** (fresh merge of `cloud-z-all` `8ad22a4b`) | new `test_wild_road_party` 6/6 on the merge (**3/6 on `cloud-z-all` `b274da63` without the repair**: RP2 highwaymen drawn while the pilgrims' party stood; RP3 the party set down in a river, the wading "Drink" prompt took E from every side), places_reach 9/9 on the merge; director 37/37, encounters_journey 22/22, data_tools 76/76 before the merge; theme_lint 0 T01 (12978 = baseline); raw_rng 0; input strict 0; save_audit OK; fork_drift fresh. `test_w_travel_live` 12/18 on the merge, the **same 6 fail on plain `cloud-z-all` `8ad22a4b`** (T4 road never met over 11 legs, T5 counting house card): W's, not caused here | No `chronicle/` change. Shared edit: `valley_road_travel.gd` `_stage` + new static `_dry_spot` (W lane, 14 lines). Test registered in `run_godot_headless_ci.ps1`. No photos needed |
| fix places (QA audit 1 #10) | `claude/cloud-y-fix-places` | `22cfa3bc` | **READY** (fresh merge of `cloud-z-all` `4cdf9647`) | new `test_wild_places_reach` 9/9 (QA explorer route by clicks and keys; **3/9 on `cloud-z-all` 7e1c3003 without the fix**), places_data 11/11 (+WD9-WD11, planted fault WD10), director 37/37 (+WD1w, planted fault), nests 10/10, places_journey 13/13, encounters_journey 22/22, villain_roll 18/18, villains_journey 16/16, z_belorgard_fit 9/9 (FIT6 0 pairs, FIT8 0 spots); 0 SCRIPT ERROR; data_tools 76/76; overhaul OK (2 PASS, 4 NEEDS_PC); theme_lint 0 T01 (12978 = baseline); raw_rng 0; input strict 0; l10n strict 0/0; save_audit OK; fork_drift fresh | No `chronicle/` change. No PC-lane file touched. Test registered in `run_godot_headless_ci.ps1`. `game/tests/qa/qa_play_lib.gd` copied verbatim from `claude/cloud-qa-play1` (QA: same bytes, no `.uid` committed). Photos (llvmpipe / NOT GPU-verified, none taken): seed 11 old_empire, shrine from (94,-17) 18:20, Stag Hollow from (131,90) 18:45, stones from (136,133) 19:00, den from (120,137) 19:00 pack up, crag camp from (-29,145) 19:30, switchback lookout from (-58,148) 19:40 facing SE. Detail: `docs/cloud/y/PLACES.md` "After QA audit 1" |
| all (merge of 1-4) | `claude/cloud-y-all` | `0f0ce289` | **READY** (fresh merge on `trial-stage3` `c416fbbc` + `cloud-x-reach` `e0cb6679`) | 8 Y suites 127/127 (director 35, villain_roll 18, places_data 8, nests 10, life_hook 5, encounters_journey 22, places_journey 13, villains_journey 16), 0 SCRIPT ERROR, 0 leaks; neighbours green: valley_extended_wiring_save 18/18, valley_vitality, valley_town_crisis, valley_deeds_live; data_tools 70/70; overhaul 69/69; theme_lint 0 T01 (13067 = baseline); raw_rng 0; input strict 0; l10n strict 0/0; save_audit OK; fork_drift fresh | Merge this one branch (it contains parts 1-4 and X's `ValleyLife` hook). No `chronicle/` change: no DLL rebuild. PC-lane edits: `game/ui/strings/en_ui.json` (+10 keys), `game/ui/models/atlas_travel_model.gd` (1 line). Shared edits: `valley_session.gd` (fast-travel roll, 3 subsystem lines), `town_pressure.gd` (`W_TYRANT` -20 term), `valley_deeds.gd` (4 lines), `valley_life.gd` (3 providers). Photo lists: `docs/cloud/y/ENCOUNTERS.md`, `VILLAINS.md`, `PLACES.md` (llvmpipe / NOT GPU-verified: no frames taken) |
| 0 reach audit | `claude/cloud-y-encounters` | `f05eff86` | done | - | `docs/cloud/y/REACH.md` |
| 1 road and wild encounters | `claude/cloud-y-encounters` | `5bdd7fb2` | done on its branch | `test_wild_director` 35/35, `test_wild_encounters_journey` 22/22, data_tools 70/70, overhaul OK, lints 0 | `docs/cloud/y/ENCOUNTERS.md` photo list (5 shots: mill road afternoon (-95,15)->(-200,48), highroad morning, farmland junction (88,-6) after 20:00 ghost, deepwood trail dusk, a fight mid-swing). PC-lane edits: `game/ui/strings/en_ui.json` (+10 `atlas.encounter.*`), `game/ui/models/atlas_travel_model.gd` (1 line: warning tone). `valley_session.gd`: fast-travel roll uses the director; `WildEncounterLog` subsystem line |
| 2 villains | `claude/cloud-y-villains` | `6d88c2ad` | done on its branch | `test_villain_roll` 18/18, `test_villains_journey` 16/16, data_tools/overhaul green, lints 0 | `docs/cloud/y/VILLAINS.md` photo list (wanted post (9.5,-22.5) noon, chief's lookout (-66,156) late afternoon, lookout fight, tyrant patrol (46,-5) morning, resistance contact (-30,3.5) dusk, cult hollow (12,-148) night on seed 11; tyrant needs seed 13) |
| 3 places outside towns | `claude/cloud-y-places` | `f25cf55e` | done; merged in `claude/cloud-y-all` | `test_wild_places_data` 8/8, `test_wild_places_journey` 13/13 (re-run by the lead), data_tools 70/70, overhaul OK, lints 0 | `docs/cloud/y/PLACES.md` photo list (10 shots: shrine (88,-14) at 18:00, stones (136,145) at dusk, falls, Stag Hollow at dawn, wolf den at dusk, gibbet and altar at night, crag camp, map pin, a marker post at 30 m); placeholder marker posts only. No PC-lane edits; one line in `valley_session.gd` (`WildPlacesStore` subsystem) |
| 4 hunting grounds and nests | `claude/cloud-y-places` | `f25cf55e` | done on its branch | `test_wild_nests` 10/10 | see part 3 |

## Log

- **2026-12-21 ~22:00 UTC:** Session start (scheduled run). Base `origin/claude/trial-stage3` (`c416fbbc`) per INBOX_Y,
  plus `claude/cloud-x-reach` (`e0cb6679`, fast-forward) to reuse X's `ValleyLife` interact hook and the New Journey test
  helpers (`tests/life/life_journey.gd`) instead of a second hook in `living_valley.gd`. Linux toolchain bootstrap
  running; reach audit (`docs/cloud/y/REACH.md`) in progress.
- **2026-12-21 ~22:35 UTC:** Reach audit pushed (`docs/cloud/y/REACH.md`, `f05eff86`): road encounters other than the
  Chronicle-bound caravans are fixed anchors or hidden behind `show_legacy_kiosk_props`; the fast-travel encounter is a
  flat five-word roll with a journal line; no villain is a Chronicle person in play (bandit captain kill is a debug key);
  POIs other than dungeon mouths have no occupant or interaction; wildlife is look-only. Three parts started in parallel
  worktrees (encounters; villains; places + hunting grounds), composing through `ValleyLife` providers and an
  `encounter_hooks` contract (villains and nests feed the encounter director). Chronicle is read only, not edited.
- **2026-12-21 ~23:25 UTC:** Baseline on the base commit: data_tools 70/70, overhaul_checks 69/69 (report-only).
- **2026-12-21 ~23:40 UTC:** Parts 3 and 4 done on `claude/cloud-y-places` (`f25cf55e`). All 88 POI types resolve to a reason
  to go (`data/surfacing/wild_places.json`: occupant by state, story from Chronicle history, ritual, reward, choices; a
  `setpiece` field so duet-l's set pieces attach by POI id later). The valley's countryside gets up to 14 places (11 for
  old_empire seed 11), found within 16 m (toast, journal, map pin per slot); shrine offerings, looters who come back
  after 6 days, neglect from low prosperity. Hunting grounds (stalk, track, snares: meat and hides into the pack) and two
  nests (wolf den wakes the valley's real wolf pack; boar wallow is a card fight) on a seasonal logistic with a
  breeding floor and bounded resettling, tied to LairSim lairs 101/102. Limits: region towns' country not covered;
  blessings other than healing have no effect yet; wolf den calls a private `_alert_wolf_pack` (guarded).
  Species needing 3D bodies most (places): dire_boar, wolf, red_deer, rabbit, wildfowl, crow_murder, carrion_hound.
- **2026-12-21 ~23:55 UTC:** Part 1 done on `claude/cloud-y-encounters` (`5bdd7fb2`). Walk out of Belorgard and something
  waits ahead on the road, drawn from the live world (wars and armies, famine and sieges, refugee heralds, caravans,
  unrest and garrison, lairs, hour, season, weather, biome, money, fame, infamy, the slot's own past traces) and from
  `data/monsters` species by habitat, lair and night; ten kinds (highwaymen, deserters, refugees, pilgrims, hunters,
  patrol, duel, broken cart, beast on a kill, ghost) with talk/avoid/help/rob/fight choices; money, time, health, goods,
  standing, a law deed told to a named Belorgard person, a rumour, a journal line and a slot log. Pacing: about 300 m
  between encounters at rate 1, quiet stretch 150 m and 20 min, 4-kind memory, rate 0-3 (0 = none), never closer than
  60 m / 8 min. Fights with people spawn real bodies (`ValleyCombatEncounters.spawn_battle_fighter`); beasts and
  ghosts are resolved by odds (no beast spawner outside the PC-owned combat file). Fast travel now draws the director's
  kind. Not yet: the live encounter is not saved across a load (it wanders off), region roads, a duel yield rule.
  Species needing 3D bodies most (encounters): wolf, black_dog, barrow_wight, werewolf, draugr.
- **2026-12-22 ~00:05 UTC:** `claude/cloud-y-all` = encounters + places (conflicts only in the one-line lists:
  `valley_life.gd` register_all, CI rows, `registries.json`). Added `looters` and `cultists` kinds (hook-only) so the
  places provider's hooks are staged instead of dropped. `test_wild_director` 35/35 on the merge.
- **2026-12-22 ~00:50 UTC:** Part 2 done on `claude/cloud-y-villains` (`6d88c2ad`). Villains are real Chronicle people cast by
  named rules (tyrant: the valley realm's cruel or greedy ruler or one over a restless town; usurper: the crisis
  claimant or an ambitious noble; bandit chief / robber baron bound to the nearest Chronicle lair; cult leader: a
  pious, dishonest, ambitious priest), at most 3 live. Followers grow logistically; success builds the realm's heat,
  which fades and eats into the band (mean about 0.385 of the cap, measured 0.351); fall below 10% or on death; a
  45-day vacuum, then someone new. Met at a wanted post by the notice board, the chief's lookout on the switchback,
  a cult hollow, the tyrant's patrol on the highroad and a resistance contact; expose (needs evidence from
  encounters), bounty, ransom, pay, join (a price on your head), seize, challenge (a real fighter; the kill is the
  Chronicle's bandit-captain deed and the person dies there). Tyrant fear enters `TownPressure` (-20). Overthrow uses
  R's plot desk when present, else a bounded abstract rising that records a defeat deed but does not depose in the
  Chronicle (R's job). Grudges send highwaymen through the encounter director with the chief's name.
  Notes for others: R: overthrow defers to `session.plot_desk()`; the Chronicle's lairs have `occupant: ""` in
  old_empire, so sect sanctums and raider holds are not told apart. P: tyrant fear has reason key `tyrant` for barks.
- **2026-12-22 ~01:15 UTC:** `claude/cloud-y-all` (`0f0ce289`) = parts 1-4 merged: **READY**. Gates in the Now table, all run
  on this merge. REACH "after" table and the merged species order for the PC monsters lane in `docs/cloud/y/REACH.md`:
  wolf, dire_boar, black_dog, barrow_wight, red_deer, werewolf, draugr, then rabbit, wildfowl, crow_murder, carrion_hound.
  Next (not started): Y places and encounters in the region's country (`REALM_REGION=1`), saving the live road
  encounter, beast bodies once a spawner outside the PC-owned combat file exists.
- **2026-12-22 ~09:40 UTC:** New scheduled session. Read INBOX_Y (audit 1 orders) and `AUDIT1_ORDERS.md`: Y takes item 10
  (places worth finding), repair before breadth, no new system. Branch `claude/cloud-y-fix-places` from `cloud-z-all`
  `7e1c3003`. Causes found in code: a place's prompt was offered only within 2.6 m of its post (the explorer stood
  6-12 m from the stones, den, hollow and camp: nothing to press); pray/look/listen/scout were words only; boons
  other than healing did nothing; nests were never "found" (the den's wolves bit first); "moved on" toasts were told
  for road encounters never seen (Y's `toast_wandered`). Repairs in progress: places as areas (reach by template and
  place), a vantage at the switchback lookout, talk/look choices mark the nearest unfound place on the map once a day,
  boons do what they say (reveal / ward / luck / omen, stated on the card), watching a nest makes a fight or drive
  go better, nests and grounds found with a warning, "No sign now of the {who} you saw" only for those seen. Test:
  `game/tests/wild/test_wild_places_reach.gd` drives QA's explorer route by clicks and keys (`qa_play_lib.gd` copied
  verbatim from `claude/cloud-qa-play1`). Not Y's: the repeated "bound for Uloholt" traveller line and the caravan's
  "meet" (not in Y code).
- **2026-12-22 ~11:40 UTC:** `claude/cloud-y-fix-places` **READY** (`22cfa3bc`, fresh merge of `cloud-z-all` `4cdf9647`). Audit item 10
  reproduced as the explorer played it (New Journey by clicks, keys through `Input.parse_input_event`, card buttons) at
  his six spots: on `cloud-z-all` 7e1c3003 the HUD showed no prompt at any of them (3/9); with the repair every one
  has a prompt and its act changes something (9/9): the shrine's prayer and the stones' look mark the nearest unfound
  place; reading Stag Hollow's sign and watching the den from cover mark them tracked (a stalk, fight or drive goes
  better); counting the crag camp marks a place; the switchback lookout marks every unfound place within 230 m. Pins
  now reach the map at once (the bus was not flushed: QA's "pinned late"). Boons do what they say; "moved on" only
  for encounters seen. New check WD9 (every one of 88 POI types, at four hours, has a free act with a consequence)
  with planted fault WD10. Not done / not Y's: the repeated "bound for Uloholt" traveller reply and the caravan's
  "meet" are not in Y code (road travellers; X or P); the stepping fallback (`LJ.walk_to`) carried the body 5 times
  where the W key stuck on terrain (QA's lib records this as "step"); no frames taken.
- **2026-12-22 ~12:30 UTC:** New scheduled session. INBOX_Y has nothing after 05:50 ET; `cloud-y-fix-places` is merged in
  `cloud-z-all` (`b22b2bd0`). Next repair, no new system: the open item in `docs/cloud/z/OWNERS.md` ("W's road party and
  a Y walk-in encounter do not check each other"). Branch `claude/cloud-y-fix-roadparty` from `cloud-z-all` `b274da63`:
  while W's road party stands it is the encounter (no walk-in drawn, quiet stretch runs from its end); a trip's
  encounter counts as the last one; a waiting walk-in left behind by a trip is traced as passed with no "No sign now"
  toast on arrival. Test `test_wild_road_party` (New Journey by clicks, waystone trip by E and button, walk by keys).
- **2026-12-22 ~13:10 UTC:** INBOX_Y 07:05 ET read (the wide country). Survey of the region for Y: every Y system assumes
  the basin (town = distance from origin, basin roads only, places within 228 m, facts per settlement, repeat memory
  counts kinds not time). Three parts started in parallel worktrees, each based on `cloud-y-fix-roadparty` (`d0b97bfe`,
  which contains `cloud-z-all` `b274da63`): country encounters, country places (+ ten nature kinds, via a duck-typed
  adapter: `claude/prod-nature` is not in `cloud-z-all`, so its set pieces are proved only in a local scratch merge),
  and the count (`COUNTRY.md`, "before" table). Road-party test first run: 4/6, RP3 failed because a river's "Drink"
  prompt wins over W's road party prompt at 2 m (W: the party's prompt loses the pick next to water); test now walks
  round the party.
- **2026-12-22 ~16:30 UTC:** `claude/cloud-y-fix-roadparty` **READY** (gates in the Now table). For W/N: a road party
  stood in a river after a trip; standing in water the wading "Drink" candidate (pos = the body, score about -20) beats
  every other prompt, so anything set down in water cannot be used; repaired for the party only (`_dry_spot`). Z: the
  OWNERS.md "Road encounters" open item can be closed when this merges. Count "before" (`COUNTRY.md`, on foot,
  played time by physics frames): seeds 11/13/5 loops of 13.7/17.3/11.1 min; looks 28-30 per 10 min but nearly all
  are wild encounters (one every 280-360 m, about a minute) each told again 30 s later as "No sign now ..."; encounters
  fired inside Uliamund, Alistead, Osustead, Halafell; places only inside the basin (one farmstead a seed outside);
  0-3 things to act on between towns; no travellers on region roads (road traffic is basin-only: not Y's); arriving in an
  outlying town is not told (not Y's). Encounters part: towns, roads, ground, facts by position and the hour window done;
  adding a play-time quiet stretch (150 s at rate 1, floor 45 s; WD16 + planted fault) and no "No sign now" when he
  walked on past them himself.
- **2026-12-22 ~15:40 UTC:** Country parts merged on `claude/cloud-y-country`. Count "after" (same tool, seeds 11/13/5, on
  foot): encounters 13/14/9 -> 3/4/3 a loop (play-time quiet stretch, 150 s at rate 1), "No sign now" echoes 14/14/10
  -> 0, country places met 2/2/3 -> 5/6/8, acts per 10 min 3.7/6.9/2.7 -> 6.6/13.3/9.0, longest nothing 72/58/67 ->
  104/99/95 s. Still above the owner's aim by count (a look every 39-59 s; acts include townsfolk passed in towns).
  Places: 26-29 country places a seed, found only in sight (range, 75 deg cone, ray over ground and through walls; also
  in the valley); farmstead act; ten nature kinds' acts via a duck-typed adapter, proved only in a local scratch merge
  with `claude/prod-nature` (WC6 SKIP on this branch). WC3 (a place hidden by a rise, live) is a SKIP, not a pass: on
  seeds 11, 13 and 5 no place along the walked roads is hidden by a rise; the rule is proved by CD1-CD3 with planted
  faults and the valley reach test. **For the PC / region lane:** walking by keys in the country the body fell 5-16 m
  through the floor in about half of the places agent's runs (round the farmstead yard, by road_3, road_8, and road_5
  in the prod-nature merge), sometimes where `ground_live_at` said the floor was in; FallNet sent it back to Belorgard.
  The country-encounters agent saw the same at Belunford (about (484, 267)), twice in one run. Not Y code.
- **2026-12-22 ~17:30 UTC:** HANDOFF order read (INBOX_Y 10:40 ET). `claude/cloud-y-country` READY (`b4895b9e`); Handoff
  section written at the top. QA audit 2 items for Y not begun (listed in the Handoff). Session ends.
- **2026-12-22 ~17:00 UTC:** new session started (INBOX_Y 11:45 ET). The Handoff's shas match the repository. Merging `cloud-z-all`
  `fbef1350` into `cloud-y-country`, toolchain bootstrapping; then audit 2 items, then density.
- **2026-12-22 ~17:45 UTC:** On `claude/cloud-y-country` (WIP, `adcc6608`, merged with `cloud-z-all` `fbef1350`): audit 2 places done:
  the den, the wallow and the grotto now change pack, purse, health or who comes at you; mills' and barrow's raw lines
  told as sentences (`test_wild_places_change` 10/10 by clicks and keys; `test_wild_places_data` 13/13). One earlier run of
  that test ended in an engine crash (signal 11 on a worker thread, "caller thread can't call propagate_notification"),
  the next run was clean: not Y code as far as seen, watching. Pacing: quiet after a find and after an outlying town,
  uneven gaps between road places, no kind of place twice, no words while running past; three-seed count running.
  Two part branches in work: `claude/cloud-y-nests` (country dens and hunting grounds), `claude/cloud-y-encsave` (the
  encounter before you is saved). The two shrines at (88,-14) stay with Z (`cloud-z-fix-audit2`).
- **2026-12-22, end of session 4:** `claude/cloud-y-country` **READY** (`0e5656d7`). Audit 2 closed on Y's side, density tuned and counted again on
  three seeds, country dens and hunting grounds, the live encounter saved, dens send their own beasts. What is left waits on `prod-nature` or the
  PC monsters lane, or is listed under next steps.
- **2026-12-22 ~23:05 UTC:** new session started (session 5). INBOX_Y 18:05 ET read; the Handoff's shas match the repository. Working on
  `claude/cloud-y-onward` from `cloud-z-all` `48e000a1`: threads for days two to four, the other villages, the QA driver. Toolchain bootstrapping.
- **2026-12-23 ~00:00 UTC (session 5):** `claude/cloud-y-onward` WIP, works by keys: four threads (satchel, bitten man, child's prints, lamp on the hill),
  one a day from day two, never two at once, each with a place not yet found, a choice, a consequence somebody in town tells of the day after.
  `test_onward_data` 8/8, `test_onward_journey` 12/12 (F5/F9 in the middle and after). Driver for QA: `game/tests/wild/tools/onward_days.gd`. The other
  villages with the country off are in work on `claude/cloud-y-onward-villages`. Not READY yet: gates on the merge still to run.
- **2026-12-23 ~03:10 UTC (session 5):** threads and villages **READY** (`claude/cloud-y-onward` `69bf029b`). One journey run ended in the known engine crash (signal 11, "propagate_notification",
  the same addresses as in the Handoff) before a thread had begun; run again twice, 13/13 each. **QA:** the driver for days two to four is `game/tests/wild/tools/onward_days.gd`
  (arguments in its head, table in `ONWARD.md`). New: `claude/cloud-y-one` brings both onto `claude/one`; `claude/cloud-y-scenic` has 74 scenic places.
