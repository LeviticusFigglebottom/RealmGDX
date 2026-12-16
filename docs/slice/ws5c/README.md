# WS5c: follow-ups to WS5/WS5b (one purse for WS5's money; the burnt granary's lights)

Lane `ws5c`, branch `claude/cloud-ws5c`. Base: ws5b (`d7fcea0`) + valley-crash (`4010b10`) + integration `de00776`,
then integration `d654cf3` (ws5b, valley-crash, slice-ws2; `ef54d89`) and `f82d09c` (`cb4dd9c`) merged at the
cloud lead's request (all core rows kept, FORK_DRIFT not refreshed by this lane).

## What was built

### 1. WS5's money goes through the one purse
Before: "Pay the fine" on the arrest card charged the player's Person in Belorgard's PersonStore. That Person had the
store's default 40 coin (and, after WS2's OPENING, the background's coin in "crowns"), not the traveller's real money,
which is ws7's purse (`ValleySurfaces`, copper pennies). A fresh traveller could not pay a 42-coin arson fine with
120 cp in the purse, and nothing said why.

Now:
- **One source of truth.** `ValleyDeeds.reconcile_purse(slot)` keeps the player's Person wealth equal to the purse.
  Coin the people's ledger moves for the player (a Theft or Gift deed, a bribe in a valley conversation, a fine handed
  to the watch, a robbery after a defeat) is carried into the purse once, as a delta, and then the wealth is set to
  the purse again. This is ws7's `ValleyPurse` rule, with Belorgard's ledger as one more mirror. It runs:
  - when the slot joins;
  - at the start of each deed and again once the deed has applied;
  - after every `sync()` (the Chronicle's hours);
  - before and after each arrest choice;
  - after a stall grain purchase.
- **The fine.**
  - `arrest_choice` sets the Person's wealth to the purse before the guard speaks, so the guard's own check (the
    dialogue's `wealth < fine`) is the purse's check.
  - The `pay` command then moves the fine to the guard in the people's ledger and closes the warrant for the whole
    watch (`PeopleSim._close_warrant`). The reconcile after it takes the same coin from the purse, and ws7's
    `ValleyPurse.reconcile` carries it to the item ledger and the deeds coin.
  - A journal line follows: "Paid the watch's fine".
  - The result now carries `fine`, `purse`, `affordable` and `paid`.
- **The arrest card** shows "Your purse: N coppers".
  - "Pay the fine (F coppers)" is enabled only when the purse holds F. Otherwise it is disabled with the hint "Your
    purse holds N coppers, K short of the fine. The watch does not take promises."
  - Go quietly and Resist get hints of their own.
  - Paying anyway (through the API) takes nothing; the guard answers with his "no coin" line and the warrant stands.
  - After paying, a toast: "You count F coppers into the guard's hand. Your purse holds N."
- **Stall theft.** The coin moves once, through the Theft deed (keeper → player in the people's ledger, then into the
  purse). Before, `_pack_adjust` also credited it, which would now have counted it twice.
- **Grain.**
  - The stall card's "Buy a measure of grain" is `ValleyDeedsPresenter.buy_grain()`. It checks the purse against
    today's price first ("A measure of grain costs P coppers today, and your purse holds N."), then makes the bus's
    canonical `buy` and reconciles ws7's mirrors. Before, the toast said "You buy…" even when the buy was refused.
  - Giving grain to the granary (`_pack_adjust`) now also reconciles the mirrors, so the ledger's grain stack follows.
- **Caravan bounties (ws7).** Unchanged, and they need no change. A raid's 60 cp bounty is a `ValleySurfaces`
  `issue_fine` (the purse's own law record), and an escort fee is `credit_coin` plus `ValleyPurse.reconcile`.
  Neither touches the people's ledger; the Person mirror catches up at its next reconcile.
- **Coinage words.** In the valley the people's ledger counts the purse's copper pennies, so guards ask for
  "coppers". `DialogueService.coin_word` defaults to "crowns" (the inn is unchanged), and `ValleyDeeds.ensure` sets it
  to "coppers". The fine formula moved into `DialogueService.arrest_fine(cause)` so the valley can read it.
- **WS2's OPENING** seeds the Person's wealth from the wizard's background coin (crowns). That is a seeding, not a
  payment, so `ValleyOpening.apply_slot` calls `deeds.adopt_purse(slot)` right after it. The Person takes the purse
  again and nothing is carried into the purse.

### 2. The burnt granary's own lights go out
- **Where the lights come from.** Each prefab carries `lights` (windows, hearth), and `VoxelOverworld._build_dressing`
  adds them as OmniLight3D children of the dressing root. That loop now tags each light with its site (meta
  `craft_site`).
- **Tracking.** `CraftCellPatch.index` gathers the kept chunks' tagged lights once at build: `dress.lights` is
  `{site: [[light, built energy], ...]}`, one pass over the dressing root's children. Only the town chunk is kept, so
  43 lights are tracked.
- **Switching.** A `replace` patch with `light_scale >= 0` sets the site's lights to that fraction of their built
  energy in the same main-thread swap as the mesh (0 means `visible = false` and energy 0). `restore` relights them at
  full energy, and `hide` (ws6b's call) leaves them as they are.
- **The granary.** `ValleyGranaryMesh` passes `light_scale_for(state)`: burnt → 0 (out), scorched → `SCORCHED_LIGHT`
  0.3 (dim), intact → restore. A load builds the valley with the patch run to its end, so a Continue shows the right
  lights at once.
- **New calls:** `CraftCellPatch.site_lights(ow, id)` and `CraftCellPatch.set_lights(dress, si, scale)`.

## Decisions (one line each)
- The purse (`ValleySurfaces`) is the authority; Belorgard's Person wealth is a mirror and its changes are carried in as deltas (same rule as ws7's ValleyPurse), so a bribe in a WS3 conversation also reaches the purse.
- One coin of Belorgard's people = one copper penny of the purse; valley guards say "coppers" and the inn keeps "crowns" (no crown↔copper rate exists anywhere in the repo, so none was invented).
- The fine stays the dialogue's (10 + 20 × deed magnitude: 42 for the granary's arson); only its denomination moved.
- An unaffordable fine is shown disabled with the shortfall rather than hidden, so the player learns the price.
- The fire glow over the ash (`ValleyWorld._build_lighting`, ValleyLighting, while `granary_burned`) is a fire, not the building's lights; it is left as WS5 built it (frame 3 of WS5 expects it). The PC lead may want it to fade after the first night: that is `valley_world.gd`, not touched here.
- Scorched lights at 30 % (a lamp or two in a sooted barn); burnt fully out.
- `hide` (ws6b) does not touch lights: the MatterSim cottage that replaces the drawing is still lit as before.
- The ws5b merge note "Pay the fine needs coin in Belorgard's own ledger" is resolved; `test_ws5b_watch_pursuit` still goes quietly (unchanged test).

## Edits to shared files (by function)
- `game/dialogue/dialogue_service.gd` (no other branch changes it; CRLF kept):
  - new `var coin_word := "crowns"`;
  - new `func arrest_fine(cause)`;
  - `_ctx`: the bounty text uses `coin_word`;
  - `_arrest_open`: the fine comes from `arrest_fine`, and the label uses `coin_word`.
- `game/world/grammar/voxel_overworld.gd` `_build_dressing`: one line, `ol.set_meta(&"craft_site", i)` in the prefab-light loop. ws6b changes only `_build_flora` and the water functions.
- `game/scenes/valley/valley_opening.gd` (WS2) `apply_slot`: one line, `d.adopt_purse(slot)` after `Opening.apply`. No branch changes this file.
- `tools/ci/run_godot_headless_ci.ps1`: core rows `test_ws5c_one_purse` and `test_ws5c_granary_lights`, after the ws5b rows.
- WS5/WS5b lane files:
  - `valley_deeds.gd`: `ensure`, `join_slot`, `sync`, `record`, `steal_from_stall`, `arrest_choice`, `_pack_adjust`; new `purse_coin`, `adopt_purse`, `reconcile_purse`, `COIN_WORD`.
  - `valley_deeds_presenter.gd`: `open_arrest` and `_on_choice` (stall, arrest); new `_arrest_row` and `buy_grain`.
  - `craft_cell_patch.gd`: `index` and `_swap`; new `light_scale`, `_site_lights_of`, `site_lights`, `set_lights`.
  - `valley_granary_mesh.gd`: `update`; new `light_scale_for` and `SCORCHED_LIGHT`.
- Not edited: `living_valley.gd`, `valley_world.gd`, `valley_session.gd`, `valley_economy_binding.gd`, `valley_purse.gd`, `people_sim.gd`, `docs/FORK_DRIFT.md`.
- Collision check: done against cloud-ws4-clock, ws6-magic, ws7-economy, ws8-dungeon, ws5-deeds, ws11-docs, overhaul-world/ai/polish, slice-ws1, slice-ws9, cloud-ws8b, cloud-polish-r4, slice-ws3 and cloud-b-ws6b. No function above is changed on any of them. `cloud-b-review`, `cloud-b-pad` and `cloud-b-load` did not exist on origin when checked.

## Gates (Linux headless, Godot 4.8-beta5, cloud toolchain .so)
Each test: `godot --headless --path game --script <res path>`.

### test_ws5c_one_purse.gd: 22/22 PASS (real LivingValley)
- FRESH: 120 on all six readings (ValleySurfaces, item ledger, deeds coin, Market, Inventory, Companions), and the Person's wealth is 120 too.
- Arson at the granary card: Captain Torwald Reed takes the warrant after 10 h. No coin moved (still 120 everywhere). Fine F = 42.
- SHORT (purse 41):
  - the card shows "Pay the fine (42 coppers)", disabled;
  - its hint: "Your purse holds 41 coppers, 1 short of the fine. The watch does not take promises.";
  - Go quietly and Resist are still offered;
  - paying anyway takes nothing; the guard says "Come back when your purse is heavier." and the warrant stands.
- FINE (purse back to 120):
  - the card's button is pressed and the purse is 78 on all six readings and the Person;
  - all three guards (Torwald Reed, Garren Pike, Lyra Fenwick) count the crime handled and none holds the warrant;
  - a Judgement cites the arson;
  - two hours on, nobody takes it again;
  - the journal says "Paid the watch's fine".
- THEFT: 4 cp from Vela Loom's stall. The purse goes 78 → 82 on every reading, and the keeper lost exactly 4.
- GRAIN:
  - bought for 48 cp (82 → 34 everywhere; one grain in the purse's goods and in the ledger);
  - given to the granary, it leaves both, and no coin moves;
  - with 38 cp against a price of 39, the stall says "A measure of grain costs 39 coppers today, and your purse holds 38." and nothing moves.
- 0 orphans, and no script errors except a known one that is not this lane's (below).

### test_ws5c_granary_lights.gd: 16/16 PASS (ValleySession + ValleyWorld with visuals, seed 1)
- **Counts:**
  - 70 lights in the valley world; 69 of them are prefab lights of the dressing (`stats.craft_lights`);
  - 43 are tracked in the town chunk;
  - the granary has 3 (1.5 energy each); the control building (the tavern) has 6.
- **Arson at 22:00:**
  - the granary is drawn burnt, and its 3 lights are `visible = false` with energy 0;
  - the patch switched exactly 3 lights;
  - lit overworld lights within 6 m of the granary went 3 → 0;
  - the tavern's 6 lights are byte-identical.
- **Draws and lights:** one extra draw (replacement meshes 0 → 1). The light count goes 70 → 71: no site light is added, and the one extra is ValleyLighting's fire glow over the ash (see Decisions).
- **Next night:** still out.
- **Relief:** scorched, the 3 lights visible at 0.45 (0.3 × 1.5); the tavern is unchanged.
- **Restore:** the lights are back at 1.5.
- **Load:** a new ValleyWorld on the scorched session has the lights at 0.45 at once.

### Core list and the other gates
Run on `cb4dd9c` (integration `f82d09c` merged; toolchain script rerun after the merge). The 2 h background limit
killed one full run, so the core list ran in two halves with `bash tools/ci/run_godot_headless_ci.sh -q --only ...`.
Tests killed by the OOM killer (exit 137, 15 GB box shared by other lanes) were rerun alone.

| Gate | Result |
|---|---|
| Core list, Godot suites (68) | **68/68 PASS** after OOM reruns |
| Core list, Python checks (5) | **5/5 PASS** (input_lint `--strict-raw`, raw_rng_lint, mouse_capture_lint, shortcut_clash_lint, verify_release_readiness `--strict`) |
| `test_m4_proof` | 21/21 |
| `test_m4_proof_live_clock` | PASS |
| `test_valley_deeds_live` | PASS |
| `test_valley_crime_chain` | PASS (the fine is now paid from the purse) |
| `test_ws7_economy` | PASS |
| `test_ws5b_granary_mesh` | 19/19 (rerun alone after a 137). Main-thread slice 1.4 ms; worst frame 25.7 ms against the control's 89.1 ms; total 819 ms. |
| `test_ws5b_people_save` | PASS |
| `test_ws5b_watch_pursuit` | 14/14 |
| `test_ws5b_market_price` | PASS |
| `test_ws5c_one_purse` | 22/22 |
| `test_ws5c_granary_lights` | 16/16 |
| WS2 gates | `test_flagon_door`, `test_first_ten_minutes`, `test_world_furnished_inn` PASS |
| WS9 census gates | PASS |
| `test_release_readiness` | PASS (rerun alone after a 137) |
| `test_journey_continuity` | PASS (rerun alone after a 137) |
| `bash tools/ci/data_tools_ci.sh` | 52/55; the 3 failures are integration's, see below. The FORK_DRIFT check passes (summary fresh). |
| `bash tools/ci/overhaul_checks_ci.sh` | exit 0, 67 passed. rig_scale PASS, road_vignettes PASS, 4 checks NEEDS_PC. |

`test_first_ten_minutes` TM09 (two runs from New Journey give the same state hash) failed once, in the run before
the `f82d09c` merge: the inn's OpeningArrivalDirector digest differed between the two runs. It passed in the final
run. It is in the inn's own store, which this lane does not touch; reported as a possible flake.

### data_tools_ci failures (not this lane's; the same files on integration f82d09c)
This branch's diff against integration touches none of the files these checks read.
- **save_audit tests** and **save_audit mapping**: `docs/SAVES.md` line 409 maps `game/tools/visual_audit/ws2_flagon_frames.gd`, which matches no entry point. This is a stale WS2 row.
- **release_pkg tests**: `test_exported_exe_smoke.ps1` no longer carries the token `input=122/122`. f82d09c moved the smoke check to 124 actions, but the pytest still expects 122.

## Known failures / not this lane's
- **Companions page lambda errors.** Refreshing the Companions page (`companions_property_screen.refresh`) in a live
  valley logs 16 "Lambda capture at index N was freed" errors.
  - It is the same on the unmodified base: a probe on `ef54d89` without this lane's changes (spawn the valley, one
    `companions_screen.refresh()`, tear down) logged 16.
  - `test_ws5c_one_purse` needs that page for ws7's sixth reading, so it counts these errors apart and asserts zero
    others.
  - UI owner: some lambda with 8 captures outlives the page's nodes.

## Frames owed (PC lead: `launcher.tscn`, New Journey, Belorgard)
1. **Arrest card, fine affordable.**
   - New Journey (120 cp). Burn the granary at its card (stand at (19.25, ground, -18.75), interact, "Set the thatch alight").
   - Wait or sleep until the toast "<guard> of the watch is asking after you"; ws5b's pursuit brings the guard to you.
   - Frame when the arrest card opens (third person, guard in view). Must show:
     - the card titled with the guard's name, "The watch of Belorgard";
     - the fact "Your purse: 120 coppers";
     - "Pay the fine (42 coppers)" enabled, with the hint "The watch takes 42 coppers from your purse…";
     - Go quietly and Resist, each with its hint.
   - Then press Pay. Frame of the toasts ("You count 42 coppers into the guard's hand. Your purse holds 78.").
   - Then the Inventory, Market and Companions pages, each showing 78.
2. **Arrest card, fine unaffordable.**
   - Same as frame 1, but first spend the purse below 42 at the Market (for example, buy grain until fewer than 42 cp remain).
   - Frame of the card. Must show: "Your purse: N coppers", "Pay the fine (42 coppers)" greyed out with the hint "Your purse holds N coppers, K short of the fine. The watch does not take promises.", and Go quietly / Resist enabled.
   - Check the disabled button's contrast against the card (WCAG 4.5:1 for the hint text).
3. **Granary at night after the arson.**
   - Before: game time 22:00 on day 1, camera at (17.0, ground + 3.0, -13.5) looking at (24.25, ground + 2.5, -19.75). One frame of the intact granary with its three window/hearth lights lit.
   - Then burn it at its card and take the same camera about 2 s later. Must show:
     - no warm window or hearth light from inside the granary;
     - only the fire glow over the ash (ValleyLighting);
     - the tavern and other buildings' windows still lit as before.
   - The next night (sleep at the Flagon, 22:00, same camera): no light from the granary.
   - After the relief grain (scorched), the same camera at 22:00: three dim lights (30 %).

## Merge notes
- Merge after ws5b and valley-crash (both already in integration `d654cf3`, which this branch contains).
- `test_ws5b_watch_pursuit` is unchanged; its comment about the fine needing coin in Belorgard's ledger is now out of date (left as is: the test is ws5b's).
