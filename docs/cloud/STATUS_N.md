# STATUS N: livelihoods, home and family (B6, B8 parts)

Base: `origin/claude/trial-stage3` (`c416fbbc`). Linux headless only; any render is `llvmpipe / NOT GPU-verified`.

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| reach audit | `claude/cloud-n-reach` | - | in progress (subagent) | - | - |
| 1 land (farm, livestock, hunt, fish, mine) | `claude/cloud-n-land` | `9e004670` | READY via `claude/cloud-n-all` | e2e 45/45, unit 17/17 (4 planted faults), lints 0, save_audit OK, mod_lint 169/169 after registry fix; full data_tools_ci rerun pending at integration | mill race (-99,27) at 18:00 New Journey: buy rod, cast; farm strip (101,32), pen gate (120,22) by day; quarry face (15,-144); produce buyer at market cross: sell fish twice, "(glutted)", recovers after 2 nights |
| 2 needs (off/light/full) | `claude/cloud-n-needs` | `4e3c5a30` | READY via `claude/cloud-n-all` | e2e 16/16, unit 9/9 (planted faults), data_tools_ci 70/70, overhaul OK, lints 0 | Needs: Full, green after ~12 game h: HUD "Hungry · Thirsty"; well (-8.5,6.5) prompt; Flagon serving hatch card beside the door; Edyth's step (-22.5,11.5) with Swamp Ague (drink at the cove first); day 2-3 a coughing resident |
| 3 home (build on own land, furnish, business) | `claude/cloud-n-home` | `3ffe256d` | READY via `claude/cloud-n-all` | e2e 60/60, unit 22/22 (7 planted save faults + bad sleep length), lints 0, overhaul OK, mod_lint OK after registry entry | walk south past Harrow's Stable: land agent's table ~(9,2.5,50), plot ~(15,2.25,55); pick Shopfront and photograph each stage at morning (plinth, half walls, walls to plate, finished townhouse); door at night; counter after a day's trade; check no float/sink, faces road, material matches town |
| 4 family, pets, tavern games | `claude/cloud-n-family` | `6a758689` | READY via `claude/cloud-n-all` | e2e 63/63 (real death in the bandit camp under permadeath, heir plays on), unit 19/19 (planted over-limit night caught), data_tools_ci 70/70, overhaul OK, lints 0 | Flagon forecourt 18:00-21:00: dice table and performer's barrel either side of the door, stray hound and cat 9 m along the front, a crowd; a resident's talk menu with "Court"; the green 07:00-10:00 the day after a proposal with the wedding card; hound at heel, whistle from 25 m; a resident's remembrance line after the heir takes over |
| 5 water and saddle (rowboat, swim, sailing, mounted rules) | `claude/cloud-n-water` | `387b92c9` | READY via `claude/cloud-n-all` | e2e 52/52, rules 35/35 (4 planted save faults), test_valley_mounts 100/100, data_tools_ci 70/70, overhaul OK | at 10:00: Wade's Boats post (-55,0,28.4) facing west; skiff off jetty head (-68.9,-1,30.25); rowing south; boat beached ~(-67,-1,42); diving at (-78,34) breath then gasp toast; stable card "Tack and gear"; gallop east along z=16 through the training yard west gate with a spear at the straw man |
| fix: time and sleep (AUDIT1 item 8 + round 2: F9 sky, nights mend, hatch room) | `claude/cloud-n-fix-time` | `ac35c5fe` | **READY** (merge of `cloud-z-all` `4cdf9647`) | on the merge: `test_n_time_e2e` 13/13 by keys (11/13 red on base), needs/home/weave e2e, orientation_live, life_property, W court and lord, z fit 9/9 green; data_tools_ci 76/76; lints 0. `test_w_travel_live` T4/T5 and `test_life_factions` F5-F11 red identically on the base (W, X) | Flagon forecourt 10:00 and 20:00, E: the card; N anywhere: "Pass the time"; F1 help row; dawn sky after a sleep at 23:40 |
| fix: healer dresses wounds; needs places in the one pick (QA round 2 #4) | `claude/cloud-n-fix-healer` | `b51009f4` | **READY** (merge of `cloud-z-all` `4cdf9647`) | on the merge: `test_n_healer_e2e` 5/5 by keys (3/5 red on base), `test_n_needs_e2e` green, `test_z_belorgard_fit` 9/9, data_tools_ci 76/76 | Edyth's door after a fight, Needs: full: the prompt names her, the dressing and its price |
| fix: land e2e MARKET (Z's CI red) | `claude/cloud-n-fix-land-market` | `148d5b11` | **READY** (on `4cdf9647`) | `test_n_land_e2e` 45/45, `test_n_land_unit` 17/17; test-only | - |
| fix: barrel and dog (AUDIT1 items 4, 3 for N) | `claude/cloud-n-fix-barrel-dog` | `e7d5ea03` | **READY** (fresh merge of `cloud-z-all` `4cdf9647`) | on the merge: `test_n_fix_barrel_dog` 23/23 by keys (8 red before the fix), `test_n_family_unit` 21/21, `test_n_family_e2e` green, 0 SCRIPT ERROR; data_tools_ci 76/76; 7 planted faults each red | barrel by the Flagon 19:00: a set takes an hour, tips <=14, once a night; Patch fed when hungry only |
| review (play review list of INBOX_Z 03:00 ET: 7, 9, 10, 12, 13, 15, 17, 18, 22-25, 26, 28-30, three picture items) | `claude/cloud-n-review` (parts `claude/cloud-n-rv-{fights,cards,words,band,town}`) | `8ad22a4b` (base) | in progress | - | - |

Overlap note: lane X (B2) owns buying/inheriting a town house, rest and decoration. Part 3 here keeps to a homestead
built from plans on the player's own land outside town and reuses whatever X lands for property.

## Log

### 2026-12-21
- 20:50 UTC session start. No earlier STATUS_N. Branch base `origin/claude/trial-stage3` per INBOX_N.
  Toolchain bootstrap (`tools/ci/cloud_linux_toolchain.sh`) running.
- Survey: `game/livelihoods/` (farming_fishing, full_needs_disease, homestead_business, family_heir_pets,
  rowboat_sim, livelihoods_session), `game/depth/` (sailing_naval, mounted_combat), `game/gather/` (dig_mine,
  forage_hunt) are tested simulation reached by tests through `ValleySession.submit_sim_command` and by HUD panels;
  the walked valley has no station, person or place offering them yet (details to `docs/cloud/n/REACH.md`).
  Template for closing the gap: `ValleyMounts` (node built from `ValleyEconomyBinding.after_world_ready`, own
  interact pick, prompt, save section).
- 21:10 UTC toolchain OK (godot 4.8-beta5 linux, 3 .so built, import exit 0, native smoke OK). Five part agents
  started in separate worktrees (`claude/cloud-n-{land,needs,home,family,water}`), each writing
  `docs/cloud/n/reach/<part>.md` and an e2e test from New Journey under `game/scenes/valley/n/tests/`.
  Baseline `data_tools_ci.sh` and `overhaul_checks_ci.sh` running on the base to separate pre-existing failures.
- 21:35 UTC baseline on `c416fbbc`: `data_tools_ci.sh` 70/70, `overhaul_checks_ci.sh` OK (report-only). INBOX_N unchanged.
  All five parts have pushed work in progress (commits in the table).
- 21:40 UTC part land done (`ValleyLand`, `game/scenes/valley/n/valley_land.gd`; data `data/ai/land.json`): six interact places
  (mill-race fishing, rented strip, goat pen, quarry face, hunting ground, produce buyer), tools bought, time and
  stamina costs on the living clock, stocks that refill daily, sales discount the Belorgard price up to 30% within
  `economy.price_band` and ease back by half a day. Save section `valley_land` (ECON, mixed). Shared-file hooks:
  `living_valley.gd` (3 one-liners), `valley_economy_binding.gd:340`, `valley_session.gd:668,2860`, CI list,
  `SAVES.md`, `data/packs/registries.json` + mod_lint fixture. Open: residents do not remark on the work; sales do
  not reach the Chronicle economy (valley-side discount); mining/hunting are card actions, not the voxel dig/stalk sims;
  eggs/milk sell as the one animal-food good. `test_valley_mounts` perf gate 128.9 us > 100 us under load ~11 with
  five Godots running (HorseBody only); to recheck on an idle box at integration.
- 21:50 UTC part needs done (`ValleyNeeds`, `game/scenes/valley/n/`): with Needs: Full, drain on the living clock
  only (exertion averaged; weather and night set warmth), bounded stamina-regen effect 0.5-1.25 (never downs or kills),
  HUD condition-line readout only when a need matters, village well, river (unclean, may give Swamp Ague), Flagon
  serving hatch (meal, ale, room), healer Matron Edyth Barrow (remedies via `cure_disease`), one bounded fever per
  journey (<=2 residents, coughing resident can pass it on, ends within 4 days, no deaths). Off proven to cost
  nothing (30 game h, digest unchanged). Removed the old per-frame full-needs tick in `living_valley.gd:1653`
  (it ticked one game hour per real minute). Save section `valley_needs` (TRVL, mixed).
  **PC decision:** `player.needs` default is `wet_cold` (= the brief's "light"), not off; New Journey already offers
  Off / Wet cold / Full. Left unchanged.
  **Found, outside N:** crossing midnight on the living clock appears to move the Chronicle a further day
  (`ValleySession._on_p5_day` -> `advance_world_days` -> `m13_session.advance_ticks`, `valley_session.gd` ~1952).
  Not changed; N's drains use the clock's own minutes.
- 21:50 UTC `claude/cloud-n-all` = base + land + needs (conflicts only in the two append points, both kept).
- 22:00 UTC part home done (`ValleyHomestead`, data `data/progression/homestead_live.json`): land agent's table south
  of town sells a plot (120), plan board (cottage/workshop/shopfront), materials carried or bought at the market,
  builders paid per stage, four stages over days, the house drawn from the town's own house grammar and cut at each
  stage's height (solid from walls on), furnishing at the door, sleep in own bed (free, autosave), a shop (bakehouse,
  produce stall, tool shop) priced within `economy.price_band`, selling within the settlement's Chronicle demand,
  upkeep, takings; residents remark on the build and prices. Save `valley_homestead` (TRVL). Fixed a real bug in
  `valley_sim_command_router.gd:842`: `business_withdraw` paid out but emptied a copy of the till (takings repeatable).
  Edited `game/livelihoods/homestead_business.gd` (3 plot plans, 2 setters) and `game/surfaces/valley_surfaces.gd`
  (`rest_at_home`). Integration: own bed and plot camping now call `ValleyNeeds.after_sleep`.
  Open: interior not walkable (door is an interact point); house voxels appear ~2 s late after a stage/load (worker
  thread); staff hiring not offered; smithy day labour only from >2.6 m (stables card takes the key at the anvil).
- 22:15 UTC part water done (`ValleyWater` + `ValleySaddle`, data `data/ai/water_craft.json`): Wade's Boats hire
  post at the millpond jetty (hire 6 + 20 deposit, buy 90), board/row with movement keys/land at banks, boats stay and
  save; swimming costs stamina, breath runs out to a forced gasp (-8 health, floor 1, nobody drowns); Harrow's Stable
  "Tack and gear" (war saddle, curb bridle, caparison, mail barding) with stats on `HorseBody`; fighting from the
  saddle only in a war saddle (stock saddle keeps today's refusal): strike with the weapon in hand via
  `MountedCombatSim`, couched lance after a 12 m gallop run-up (~2.8x), deterministic fall on heavy blows (-10, floor 1).
  Coastal sailing is headless only (`game/depth/coastal_voyage.gd`, wind, tacks, helm, 3 routes): the valley has no
  coast, nothing in the world offers it. No knob (would force a chronicle knob-id/DLL rebuild); behaviour gated by
  bought gear. Function-scoped edits in `valley_mounts.gd` (doc, `_on_rider_executed`, `card_choices`,
  `_on_card_choice`), `mounts/horse_body.gd` (3 gear vars), `rowboat_sim.gd` and `mounted_combat.gd` (appended).
  Save `n_water` (TRVL). Open: no swing animation from the saddle (strike resolves, body idles); rower uses the ride
  pose; boat/post meshes never seen on a GPU; boatwright is a post, not a resident; no world remarks on boats/gear.
- 22:20 UTC part family done (`ValleyFamily`, data `data/ai/valley_family.json`): "Court <name>" in the talk menu for
  eligible grown residents (walks and gifts once a day, traits weigh, 20% not looking, proposal at approval 80), wedding
  card on the green next day 07:00-20:00 (sim marriage + person-store spouse bond + notice), up to 3 children as
  person-store rows (eldest heir; the spouse's talk can name another heir or retire to the heir), death under the
  permadeath world rule with an heir hands on (gen 2, purse -10%, standing x0.65, horse and goods kept, parent kept as
  a dead person, town remembers), stray hound and cat to adopt/feed/stay/follow/whistle, dice table (house limit 100,
  8 rounds a night), performer's barrel (crowd from residents near, tips, opinion). No new save section (fields ride
  in `livelihoods_json`). Hooks: `valley_talk.gd:208,328`. **PC decision:** with permadeath on, a fall without an heir
  still lets the player get up (knob says "death ends the character"). Open: pets/table/barrel are plain boxes;
  children have no bodies; spouse lives at the Flagon even when a homestead is finished (toast only).
- 22:20 UTC on `claude/cloud-n-all` (land+needs+home+water): all 8 lane tests green (units 17/9/22/35, e2e 45/16/60/52).
- 23:20 UTC `claude/cloud-n-all` READY (`e3977e09`): fresh merge of the five parts on `c416fbbc` (base unchanged;
  `claude/overhaul-integration` still `29f4c86d`, older than the base). Gates in the Now row. `chronicle/` untouched,
  no knobs, goldens not run (nothing in `chronicle/` changed). Merge conflicts were only the shared append points
  (build hooks, save registrations, CI rows, `SAVES.md`, `data/packs/registries.json`; mod_lint fixture regenerated).
  Integration fix: own bed / plot camping now rests Needs: Full. New round started: `claude/cloud-n-weave`.
  **PC merge notes:** shared-file edits are listed per part above and in `docs/cloud/n/reach/*.md`; PC-lane dirs
  untouched (`game/ui`, `game/rig`, menu scenes, settlement/region, dungeons, chronicle/: no edits; checked by diff). New save
  sections: `valley_land` (ECON), `valley_needs`, `valley_homestead`, `n_water` (TRVL); rows in `docs/SAVES.md`.
- 23:58 UTC weave done and fast-forwarded into `claude/cloud-n-all` (`ValleyWeave`, data `data/ai/valley_weave.json`):
  family moves into the finished homestead (door lot residents know; toast, notice, door greeting; fixed the family
  reading the homestead's `house_ready`, true at a bare plot, instead of "finished"); residents within 6 m remark on a
  catch, harvest, hunt, glut, shop, boat or war gear (each kind once a day, <=6 a day, >=20 s apart); till/harvest/dig/
  hunt/rowing count as exertion for Needs: Full; **bug fixed:** the fishing card's "Cook a fish" never fed the player
  (the bus `eat` requires `item`; the fish left the pack, hunger stayed); eat your own grain/eggs/meat; quarry stone
  proven to reach the builders' pile. `docs/FORK_DRIFT.md` refreshed (1712 -> 1726 scripts; no new drift).
  Open: remark bounds not saved (a line may repeat after load); spouse waits on the doorstep at night (no interior).
- 00:00 UTC round 3 started: `claude/cloud-n-clock` investigates two agents' reports that one sleep (and maybe
  midnight) moves the days twice, which would double crop, shop, fever and child timings.
- 01:35 UTC clock round done, fast-forwarded into `claude/cloud-n-all` (`a9e5678d`). **Real pre-existing bug fixed
  (on the base `c416fbbc` too, since 06b66237 2026-12-19):** every day rollover ran the Chronicle a second day
  (`ValleySession.advance_world_days` -> `m13_session.advance_ticks(n_days*1440, chronicle)` ->
  `EnchantingCrafts.advance_chronicle_ticks` -> `run_to_tick`, after the callers had already moved it): one night's rest
  or crossing midnight moved the Chronicle +2 days, 1-day travel +2880 min. Fix: one line in `valley_session.gd`
  (`# lane N clock`): M13 follows the Chronicle's tick and no longer runs it. The existing `test_living_clock_valley` V3
  is green again. No `chronicle/` change; `chronicle_ci.sh` green, goldens unchanged. Two lane-N e2e tests had
  encoded the bug and were adjusted (reasons in `docs/cloud/n/reach/clock.md`). Weave remark bounds now save inside
  the ECON `valley_land` record (optional keys, `SAVES.md` row updated).
  `test_valley_mounts` perf gate (ridden tick < 100 us) fails only under heavy parallel load (111-134 us with 3-5
  Godots); 100/100 on an idle box (62 us). Not a lane-N regression.
  Seen once in a 5-parallel stress run: engine signal 11 after "caller thread can't call propagate_notification() on
  /root" (a worker thread touching the tree; not lane-N code). ValleyClock (residents) lags the sky up to 0.5 s after
  a time jump (AI lane).
- 01:35 UTC INBOX_N (evening): Z merges READY branches into `claude/cloud-z-all`; later fixes go on top of
  `claude/cloud-n-all` in small commits (done: `9ef0c6b1..a9e5678d` on top of `619d20db`). Not starting new work
  until `cloud-z-all` is ready to base on, per the inbox.
- Lane list status: items 1-5 done in the walked world except coastal sailing, which is headless only because the
  valley has no coast (blocked on world/region lanes: a coast and a harbour). Remaining look-and-feel items are
  PC-only (swing from the saddle, rower pose, pet/table/barrel/boat meshes, children's bodies, walkable homestead
  interior) and are listed in `docs/cloud/n/REACH.md`. PC decisions pending: `player.needs` default `wet_cold`
  (= "light"); permadeath with no heir still lets the player get up.

### 2026-12-22
- 09:10 UTC session start. INBOX_N read (QA audit 1; `AUDIT1_ORDERS.md`): repair before breadth. N owns item 8
  (time and sleep) and item 4's barrel and dog (with item 3's family prompt/act split). Base: `claude/cloud-z-all`
  `7e1c3003`. Two repair branches: `claude/cloud-n-fix-time` (here), `claude/cloud-n-fix-barrel-dog` (subagent).
  Toolchain bootstrapping. Causes found for item 8 so far: `ValleyOrientation.sleep_until_morning` adds the sky's
  minute to the Chronicle's day start, and the Chronicle steps in whole hours ahead of the sky, so a sleep at 23:54
  (Chronicle already at 00:00 of the next day) targets 07:00 a day later (+1866); `ValleyDefeat.apply` moves the
  Chronicle but not the sky (QA reads the sky: +4 min after "Hours have passed").
- 10:05 UTC fix-time pushed `ae050073`: `test_n_time_e2e` (New Journey, N/E/F5/F9 by `Input.parse_input_event`, card
  clicks) 13/13; on `cloud-z-all` 11 of 13 red, reproducing QA: E at 07:00 slept +764 min; a sleep at 23:40 after the
  Chronicle moved alone woke +1880 min; the defeat's 2 h moved the sky 2 min; hp 25 -> 25 after a paid night.
  QA round 2 (INBOX 10:00) agrees on the cause (defeat moved the Chronicle, not the sky) and adds F9 (sky not
  restored) and the healer: both taken. Shared edits listed in `docs/cloud/n/reach/fix_time.md`. Note for Z (item 3 /
  round 2 #9): E at the Flagon with no words on the HUD (8 m reach vs 3 m prompt) now opens the Flagon's card instead
  of sleeping; the reach itself is still Z's `legacy_key_action`.
- 10:55 UTC barrel/dog (subagent) done `dbb21aa5`: a set takes an hour on the clock and 15 stamina, pays once a night
  (night turns at 06:00), tips capped 2 + 2/skill + 1 per 4 listeners, at most 14; a pet eats only when hungry
  (>= 10), loyalty from one meal a day; the family's prompt and key come from one `key_target`, refreshed every
  physics frame (the 0.25 s prompt refresh against a fresh key decision made QA's mismatches). Shared edits:
  `family_heir_pets.gd:perform_act` (optional `tip_cap_cp`), `livelihoods_session.gd` (one line), CI row,
  `docs/SAVES.md` family row (`fed_day`, per-performance `night`). Open: a following pet is hard to reach (waits
  2.2 m ahead, reach 1.8 m); widening it let the dog take E from the Flagon, so needs a heel/sit or the legacy rest in
  the valley's pick (Z). "Press again" for the barrel did not reproduce (once-a-night held); the cap is new.
- Healer (QA round 2 #4) `claude/cloud-n-fix-healer`: Edyth dresses wounds (a copper per 5 hp missing, at least 3,
  half an hour). Its first run showed "[E] Talk to Pip Marsh" while E opened her card: `ValleyNeeds` read the key and
  wrote the prompt with its own chooser. The well, river, hatch and healer are now candidates of
  `LivingValley.interact_candidates` like the land places (three one-liners in `living_valley.gd`).
- Time branch also: the serving hatch's "room" is by night; `test_life_property` PR13 waits for dusk. Lane X's
  faction hall bunk keeps its own sleep without a night rule (X).
- **Pre-existing, not N:** `test_life_factions` F5/F7/F9/F10/F11 fail identically on untouched `cloud-z-all`
  `7e1c3003` (X). `test_n_land_e2e` MARKET (Z's red list) passed 45/45 here on `7e1c3003`: does not reproduce.
- Load: more than three headless Godots at once were OOM-killed in this container (15 GB); runs now one at a time.
- 11:30 UTC **barrel/dog READY** at `e7d5ea03` (gates above on the merge of `4cdf9647`). Healer: door point moved 2 m
  out (`b51009f4`) after Z's FIT2 caught it 1.3 m from her door step once the needs joined the valley's pick; fit 9/9.
  Time: weave e2e and W's court/lord/travel tests pressed E at the Flagon or camped by day and expected a night; their
  helpers now wait for dusk with the wait key and click the Flagon card's "sleep" (test-only edits, listed in
  `fix_time.md`). Re-running the time branch on the merge of `4cdf9647`.
- 11:50 UTC **healer READY** `b51009f4`. **land-market READY** `148d5b11`: on `4cdf9647` one kill gives 2 meat, not 3
  (the hunt's draws are keyed on the hour), so the second sale stops at glut 1050 under the 1200 mark and the buyer
  rightly says nothing; the check now asserts the rule both ways (glut words exactly when past the mark). Written
  reason, not a loosening: the old check asserted an outcome of the dice. In this run the "not past" side is the one
  exercised. Time branch: `test_n_time_e2e`, weave, W court, W lord green on the merge; travel/home/orientation/land
  running.
- 12:25 UTC **time READY** `ac35c5fe`. All four N repairs are READY for Z: `cloud-n-fix-barrel-dog` `e7d5ea03`,
  `cloud-n-fix-time` `ac35c5fe`, `cloud-n-fix-healer` `b51009f4`, `cloud-n-fix-land-market` `148d5b11`. They touch the
  same CI list tail (one row each) and `living_valley.gd` in different functions (time: the rest branch, defeat,
  quick load; healer: candidates, prompt, use): expect trivial conflicts only in `run_godot_headless_ci.ps1`.
  `chronicle/` untouched; no new save sections (barrel/dog adds two fields inside the family's saved data, SAVES row).
  PC-lane edits: one row in `game/ui/hud/controls_help.gd` (time). Open for others: Z, E's 8 m reach at the Flagon
  with no words (now a card, not a sleep); X, the faction hall bunk sleeps by day with its own clock code; a following
  pet is hard to reach (needs heel/sit, or the legacy rest in the valley's pick).
- 14:05 UTC session start. INBOX_N 09:15 ET: the play review's list (INBOX_Z 03:00 ET) is N's, on `claude/cloud-n-review`
  from `claude/cloud-z-all` `8ad22a4b`. Five parts in parallel worktrees: fights (7, 22-23 one story with ValleyDefeat,
  24, 10), cards (12, 13, 15, 29, 30), words (17, 18, 28, 25), band (9, followers beside/behind and stepping aside, war
  band panel in words, places found only in view), town (26, against `TownMarks` names from `claude/prod-burnt` behind an
  adapter, not merged). Each first checks what the audit repairs already cured (22's strike and the 20/12 damage are on
  the tree). Godot runs are capped at 3 at once (OOM at more). Toolchain bootstrapping.
- 15:10 UTC parts pushed WIP (`cloud-n-rv-fights` eaede796, `-cards` e44476be, `-words` c7a110a9, `-band` f5f24550,
  `-town` 06d17c30). INBOX_N 14:50 UTC (QA audit 2): items 8 and 4 CLOSED; four new: healer only a talk by day, the
  barrel's hour in one click, the barrel's E at (-18.4,-14.1) does nothing, the Flagon kitchen makes in no time. Taken on
  `claude/cloud-n-rv-audit2` from `cloud-z-all` `6874f0c5`.
