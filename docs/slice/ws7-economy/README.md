# WS7: economy, items and progression bound in the valley

Lane `ws7-economy`, branch `claude/cloud-ws7-economy`. It covers plan R20–R23, workstream WS7 and decision Q5.

## What was built

| Piece | File | What it does |
|---|---|---|
| Hub binding | `game/scenes/valley/valley_economy_binding.gd` (`ValleyEconomyBinding`, one node under LivingValley) | `hub_ctx()` adds these keys to `WorldHudOrchestrator.bind_world`: the per-slot `ItemLedger` (`M9WorldState.item_ledger`), `CraftingData`, a `ProgressionWorld`, an `M8Session` (Council counting houses) and a `CcSession` (Crime). Inventory, Crafting, Market, Character, Companions, Council and Crime now show this journey's data, as the hamlet (`hamlet_demo.gd:751-765`) and the inn (`inn_evening.gd:1473-1492`) already did. |
| One purse | `game/scenes/valley/valley_purse.gd` (`ValleyPurse`) | `ValleySurfaces` holds the authoritative coin and the 8 market goods. The ledger's `coin`, its `<good>\|fresh\|common` stacks and the property-deeds coin mirror it. Any change made in a mirror (loot, a deed purchase) is carried into the authority as a delta, exactly once, and then the value is mirrored back to every surface. |
| Market | binding `_on_trade_command` | In the valley the Market page uses `apply_local_trade = false`. Its `buy`/`sell` command goes through the CommandBus to `ValleySurfaces`. The bus is flushed before the page redraws, so the coin shown is current. Crafted or looted items, and goods outside the 8 market goods, are sold from the stall's purse by the binding. |
| Skills from use | binding `_on_combat_hit` | Each `combat_hit` calls `WeaponSkills.record_combat_use` with the weapon in the active loadout slot. The action is kill, guard_break, stagger, headshot/range_shot, heavy_hit or light_hit. Dummy and sparring anti-cheese caps still apply. |
| Loot through LootRoller | binding `award_bandit_loot`, `award_hoard_result` | Picking up a bandit drop adds the weapon to the ledger as an ItemModel with provenance (`LootRoller.roll_npc_weapon`), plus the outlaw's pack (the `camp_loot` hoard). WS8 barrow kills (`DungeonBestiary.loot_rolled`, `roll_hoard`) land in the slot's ledger and purse too. |
| Starting kit | `valley_session.gd::_grant_starting_kit` | A fresh journey's satchel holds the arming sword from loadout slot 1, as a real item: forged by a smith of the hub hamlet and equipped in `main_hand`. |
| Caravans as Parties | `game/scenes/valley/valley_caravan_parties.gd` (`ValleyCaravanParties`) | Each AI cart (`RoadTraffic` type `cart`) is bound to one of the Chronicle's in-transit caravan Parties, and the binding sticks. **Meet**: news of cargo, destination, prices there and guards. **Escort**: stay within 18 m while the cart rolls 90 m; done gives `DEED_ESCORT_CARAVAN`, 30 cp and guild/watch standing; more than 70 m away abandons it. **Raid**: a seeded draw. Plundered gives `DEED_RAID_CARAVAN` and spoils from the `caravan_wreck` hoard via LootRoller. Repelled gives wounds. Either way the guards set a 60 cp bounty. The interact key near a cart opens the shared interaction card: Hail / Trade (the salt factor's barter) / Walk with them / Fall on the cart / Let them pass. |
| Q5 re-hosting | binding `REHOSTS`, `try_interact` | Four hidden mechanics now open from grounded props that already stand in the valley (see below). `show_legacy_kiosk_props` stays `false`. |
| Saves | `game/scenes/valley/valley_economy_save.gd` | Three adapters on the GameSession subsystem protocol: `LDGR` (item ledger), `PROG` (progression), and `TRVL`/`valley_player`. The last holds, per slot, position in mm, facing in mrad, hamlet and loadout; shared, it holds the road encounter, wilderness, station and caravan state. Quick save, the autosave ring and Continue all carry these, because they all go through `GameSession.save_to_file`. Continue puts the player back where the save was made, not at `spawn_road`. The quest-log format is untouched (it stays in `PLYR`). |

## Decisions (one line each)
- The purse authority is `ValleySurfaces` (already saved in ECON and used by labour, rent, fines and bus trades); every other ledger mirrors it (this fixes "Market shows 0 while the player has 120 cp").
- The valley Market page trades through the bus, not through a local copy (`apply_local_trade=false`), so a buy is counted once.
- The Council (`M8Session`) and Crime (`CcSession`) models are built lazily the first time the hub binds. They are saved by WS5b (`ValleyPeopleSave`); the Council page's political verbs (notables, lobby tallies, each slot's political ledger) by `valley_politics` (cloud M polish).
- `ProgressionWorld` is bound to the live Chronicle once (`bind_chronicle`) when the slot joins.
- Live caravan deeds pass `advance_days: 0`; the Chronicle advances with the clock (WS4), not with the click.
- Raid odds are `power/(power+troops)`, where `power = 1 + best weapon skill / 20`; the draw is RealmRng `STREAM_ECO_CARAVAN`.
- Carts beyond the Chronicle's in-transit caravans are "local carters" (caravan_id 0): you can meet, escort and raid them, but no Chronicle deed is taken.
- A saved position is restored only when the save was made on the surface of the same hamlet. Otherwise the player gets the normal arrival spawn.
- `combat_hit` has no attacker slot, so skill gain goes to the scene's `local_slot`. The valley is single-local-slot today; split-screen needs the slot added to the hit result.
- The page's sell price is computed as `(buy*SELL_RATIO)/10000`, while the stall pays `ValleySurfaces.sell_price` (base*mult*ratio). These can differ by 1 cp from rounding. The purse is always the stall's payout; the page text is the PC lead's to align.

## Edits to shared files (for the merge)
`game/scenes/valley/living_valley.gd`: 5 one-line hooks, all calling `ValleyEconomyBinding.of(self)`:
1. `_bind_hud_orchestrator`: `ctx.merge(ValleyEconomyBinding.of(self).hub_ctx(), true)` before `bind_world`. This binds the ledger, crafting, progression, M8 and CC.
2. The Market rebind in the settlement-sync function (was `:1142`): pass `ledger()` and `market_state()` instead of `null` and `_build_orchestrator_market_state()`.
3. `_ready`, after the voxel-summary road and wilderness imports: `after_world_ready()`. This wires combat, applies the restored position, loadout and roadside state.
4. `action_quick_load`, after the imports: `after_world_ready()`.
5. `action_context_interact`, after the combat-interactables block: `if ValleyEconomyBinding.of(self).try_interact(pos): return`. This covers caravan carts and re-hosted props.

Other edits:
- `valley_session.gd` (lane file): progression, purse, adapters, `_join_progression`, `ensure_hub_models` and staged ledger/progression apply in `load_valley`.
- `surfaces/valley_surfaces.gd`: added `coin_of`, `credit_coin`, `goods_of`, `credit_goods`. No change to existing behaviour.
- `crafting/item_ledger.gd`: added `add_item`.
- `docs/SAVES.md`: one mapping row plus the valley envelope note.
- `docs/FORK_DRIFT.md`: left as on integration (the lead regenerates it). data_tools_ci's FORK_DRIFT staleness check is expected to flag the 4 new scripts until then.
- `tools/ci/run_godot_headless_ci.ps1`: added the `test_ws7_economy` core row.

## Gates
All of these run on the Linux headless toolchain (Godot 4.8-beta5).

- `godot --headless --path game --script res://scenes/valley/tests/test_ws7_economy.gd` gives **54/54 PASS**. The test is in the core list.
  - HUB: all 10 pages bound with real data on a fresh journey:
    - journal: 19 rows
    - inventory: the sword, coin 120
    - map: 6 sites
    - market: 8 goods, 120/2000
    - crafting: 69 blueprints
    - chronicle: 4 pages
    - character: 6 skills, 6 factions
    - companions: coin 120, 18 companions, 29 houses
    - council: 8 rows
    - crime: bound
  - PURSE: a buy (120→114), a commodity sell (→116) and an item sell (→144) each show the same coin on the authority, the ledger, the deeds coin, Market, Inventory and Companions. A ledger-side +7 is carried in exactly once.
  - SKILL and LOOT: blade XP goes 0→78 from hits; the dummy cap holds; bandit and barrow loot reach the ledger and the purse.
  - CARAV: meet, escort (completed, +30 cp, Chronicle deed), escort abandoned, raid plundered (Chronicle caravan emptied and idle a day later, bounty +60), raid repelled, seeded rolls, and the state round-trip all pass. 3 live AI carts are bound as Parties.
  - Q5: 4/4 props found and opened.
  - SAVE: the save carries `LDGR`, `PROG` and `TRVL`. The autosave carries road, wilderness, station and caravan state. After Continue, position, facing, loadout, ledger (22202 chars) and quest log are byte-exact, and the purse and its mirrors agree.
  - Orphans: 0.
- Core list on the merged head (integration 799aa17 + this lane): `bash tools/ci/run_godot_headless_ci.sh` gives **27/28** (872 s).
  - The failure is `test_release_flow_probe` FP10: `Couldn't open directory .../app_userdata/Realm/flow_probe_test_tmp/live_saves`. That folder is shared under one user-data dir by every agent running the same test at the same time. Re-run alone (`--only test_release_flow_probe`) it passes **12/12**.
  - Before the merges, `test_release_readiness` was once killed (137) under memory pressure; alone it passes (1/1, 448 s). In the final run it passed.
- `bash tools/ci/data_tools_ci.sh` (run before the integration merges): 53/55 before the `docs/SAVES.md` row. The 2 failures were save_audit, which saw my new adapters unmapped. After the row: `save_audit --check` OK (370 entry points mapped) and pytest 47 passed, 1 skipped.
- `bash tools/ci/overhaul_checks_ci.sh`: exit 0, 65 tests passed. `road_vignettes` FAIL is report-only and pre-existing (static road layout, untouched).
- Extra regressions:
  - `test_valley_polish`: 21/21.
  - `test_crafting_integrated`: 43/43.
  - `test_m4_surfaces_and_dungeon`: 61/61.
  - `test_living_valley_integrated`: 28/29. The one failure, V5 `live_valley_walkability_zero_fall_tour` (visited 1/7), is **pre-existing**: identical 28/29 on base `26e5cfc`. It uses only ValleySession + ValleyWorld + a bare actor, none of which this lane touched.

## Frames owed (PC lead)
1. **Hub x10 on a fresh journey (shot set x10).** New Journey, at Belorgard green (`spawn_road`), 18:00 on day 1 (Q4), 1920x1080. Open each tab in turn: journal, inventory, map, market, crafting, chronicle, character, companions, council, crime. Each frame must show real rows:
   - Inventory: the arming sword, "Purse 120 cp".
   - Market: 8 goods, "Your purse 120 cp · the stall holds 2000 cp".
   - Character: 6 weapon skills.
   - Companions: purse 120.
   - Council: counting houses.
2. **Market buy/sell.** Same place. Market after buying 2 grain (purse 114), then Inventory showing grain x2 and purse 114.
3. **Caravan encounter.** Third person, about 3 m beside the east arterial road cart (`RoadTraffic` group type `cart`, dir 0 slot 0), around 10:00 while carts move. The card "A Caravan on the Road" is open with Hail / Trade / Walk with them / Fall on the cart / Let them pass. Then three more frames:
   - after Hail: the news notice;
   - mid-escort: the player walking beside the moving cart;
   - after a plunder: "The Cart is Yours" notice and the bounty toast.
4. **Re-hosted stations (4 frames).** Third person, standing within 2.5 m of each prop, card open:
   - the forge (`ValleyWorld.smithy_pos`) with "Coaching Stables Post & Farrier Anvil";
   - the nearest roadside campfire (`world.campfires`) with "Traveller's Campfire & Cauldron";
   - (the wayside shrine is cloud Y's place since 22 December; the reading of the sky is on its card);
   - the old quarry (`quarry_pos`) with "Old Quarry Ore Outcrop & Prospector's Cairn".
5. **Continue.** Quick-save off the road (e.g. 3 m east of the green), quit to menu, Continue. The frame must show the player at that spot holding the saved weapon (e.g. halberd in slot 2), not at the road spawn.

## Props, art and UI owed (Q5: mechanics kept, no grounded prop yet)
- Activity stations:
  - `sparring_ring`: tilting pell and drill ring at the training yard. The combat spar with Ser Aldric is already live.
  - `guild_strongbox`: a strongbox and tripwire frame in a guild or market shop.
  - `war_council_table`: a banner and map table (watchtower or inn).
  - `hunters_trailhead`: a spoor post at a woodland edge.
- Wilderness sites:
  - `herbalist_glade`: herb beds and a drying rack.
  - `wildlife_tracking_blind`: a hunter's blind near the stags.
- Road encounters (actors for the AI track):
  - `road_patrol`: a walking pair of patrol rigs on the east road.
  - `wandering_minstrel`: a musician posed at a wayside stop.
- Caravan visuals:
  - a stripped or raided cart state;
  - an escort marker or telegraph and the hover prompt "Hail the carters" (UI telegraph is the PC lead's);
  - remove the RELEASE_BUILD §7 claims for the items above until they have props (Q5).

## For the PC lead
- Merge note: the 5 living_valley hooks are listed above. All are single lines in functions this lane does not otherwise own.
- The Council's M8 and Crime's CcSession states are not yet in the valley save (decision above).
- The caravan card text and the Market sell-price rounding are UI-owned and need review.
