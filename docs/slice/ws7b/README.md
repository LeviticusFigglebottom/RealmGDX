# WS7b: one journey purse through the Flagon's door, the background's coin and kit, inn deeds in Belorgard

Lane `ws7b` (started as "inn-purse"), branch `claude/cloud-ws7b`. Base: slice-ws2 `2debd9b` + integration `de00776`
(`9c40f32`), then integration `d654cf3` (`662bc62`), `f82d09c` (`169d41b`), `b736beb` (ws5c, `cbe2b57`) and `900cf90` (`feeddcb`) merged in. This is the WS7 extension that WS2's README left open,
plus the PC lead's added scope (inn deeds reach the valley's people).

## What was built

- **One purse and one satchel inside the Flagon (door entries).**
  - Going in: `FlagonDoor.enter` adds `journey_purse = JourneyPurse.capture(session, slot)` to the door's travel
    config: the purse in copper pennies (after `ValleyPurse.reconcile`) and the slot's ItemLedger save dict.
  - Inside: `InnEvening` keeps it (`interior_purse`). `_mount_world_hud` then makes `InnJourneyPurse` (a node under the
    inn scene). It loads the valley satchel into the inn's ledger slot. It also sets the ledger coin and the player's
    Person `wealth` (crowns) from the purse.
  - Each frame, `InnJourneyPurse` carries any change in either holder into one authority (cp) exactly once, then sets
    both holders back to it. The ledger holder covers the hearth's ale and stew, the dice, the bounty post, the
    provision stipend and the peddler. The Person holder covers thefts, fines, bribes and being robbed. The hearth's
    and the peddler's "silver" already read the ledger coin, so every reading inside agrees.
  - Going out: `RealmLauncher.leave_interior` pulls `journey_purse_out()` from the inn:
    `{slot, coin_in, coin_out, ledger_in, ledger_out, deeds}`.
  - Back in the valley: `FlagonDoor.after_world_ready` calls `JourneyPurse.apply_return` after the travel snapshot is
    restored. The coin delta and the market-goods deltas go into `ValleySurfaces` (the authority), the ledger slot
    becomes the inn's, and `ValleyPurse.adopt` sets every mirror. The valley's six readings then equal the inn's at
    the threshold, and items bought inside (for example the peddler's flint kit) are in the valley ledger.
- **A save made inside the inn** (quicksave or autosave, the inn's `BUBL/PSTR` section) stores the journey purse and
  satchel (`journey_purse` in `_serialize_inn_state`). A load inside restores them, and walking out afterwards hands
  back the loaded purse. The key is written only on door entries, so standalone inn saves are unchanged.
- **`--scene inn` and F7 are unchanged.** Without `via = "door"` and `journey_purse`, no `InnJourneyPurse` is made.
  The inn's ledger starts at 45 and the Person holds the preset's crowns, as before (gate IP08).
- **The background's starting coin and kit, once at journey start.** `ValleySession.boot` (the New Journey path,
  with a wizard background) calls `JourneyPurse.apply_background_start`:
  - the purse becomes `starting_coin` crowns × 10 cp;
  - each `starting_gear` entry goes into the satchel as a `kit.<name>` stack (for example `kit.short_dirk`, shown as
    "Short dirk");
  - the result is kept in `journey["background_start"]`, which is saved with the journey.
  A load or a travel return replaces the session from the save, so this is not applied again.
- **Inn deeds reach Belorgard's people** (`InnDeedsBridge`).
  - The inn exports the player's deeds since the door (from `bubble.deed_log`): kind, subkind, magnitude, flags,
    victim and witnesses as `{key, name, job}`.
  - On the walk out they are recorded in `session.deeds.store` as a Deed at the Flagon (place `inn`).
  - People are matched by name, as WS2's ValleyOpening matches the tie partner by role: Marta, Wendel, Harl and Odile
    live in both casts. Inn-only regulars (Tobble, Pip, Mags, Brannoc, Rusk) have no valley Person and are left out.
  - When the inn deed had any witness, Belorgard's innkeeper is also counted as a witness, because she hears of
    anything done in her taproom.
  - From there Belorgard's own sim takes over. The nightly mingling and the Flagon's rumours pass the deed on with a
    named source, and the watch takes a warrant for a witnessed crime.
  - Coin is not moved again: it already crossed in the purse.

## Decisions (one line each)

- Conversion: **1 crown = 10 copper pennies** (`JourneyPurse.CP_PER_CROWN`), for the wizard's coin, the inn's Person wealth, thefts, fines and bribes.
- The background's coin replaces the default 120 cp starting purse; a journey without a background keeps 120 (test_ws7_economy unchanged).
- Kit names are free text in the wizard, so they become `kit.*` ledger stacks, not ItemModels. The arming sword stays WS7's real item.
- The inn's ledger coin counts copper pennies, one to one. The inn's "silver" wording on the hearth and peddler cards is left for the UI owner to rename (below).
- The authority inside is reconciled every frame. Readouts, saves and the walk out reconcile first, so a change is never counted twice or lost.
- Person wealth keeps fractions of a crown (117 cp = 11.7 crowns). Deltas come back to pennies by rounding to the nearest penny; every inn coin move is in whole crowns, so the result is exact.
- The deeds ride in the `journey_purse` dict (`deeds` key) so the launcher needs one pass-through key, not two.
- The valley's copy of an inn theft has no victim when the inn victim does not live in Belorgard. It is still a crime (`Judge.is_crime`), so witnesses, rumours and the warrant work.
- F7 (realm travel) out of a door-entered inn hands the purse, satchel and deeds back like the door: `RealmLauncher._carry_interior_purse` holds them until the next valley arrival, even after more hops (PC lead decision).

## Edits to shared files (function + why)

- `game/scenes/launcher.gd`:
  - `travel_to_realm`: `"journey_purse"` added to the pass-through key list (one token).
  - `leave_interior` (WS2's function): +5 lines that pull `active_world.journey_purse_out()` into the opts, the same
    pattern as `interior_elapsed_min`.
  - `travel_to_realm`: +1 line after `_apply_journey_to_travel_cfg`, which calls the new `_carry_interior_purse` (F7
    out of a door-entered interior); new var `_pending_interior_purse`, which `_begin_journey` clears.
- `game/scenes/valley/valley_session.gd`, `boot`: +1 line after `journey["opening"] = ...`:
  `journey["background_start"] = JourneyPurse.apply_background_start(self, lead_slot, bg_in)`. ws5c, ws8b and b-ws6b
  edit other functions of this file (`_register_session_subsystems`, `ensure_hub_models`, `load_valley`,
  `_rebuild_subsystems`).
- `game/scenes/valley/flagon_door.gd` (WS2's file):
  - var `last_purse_return`;
  - `enter`: the `journey_purse` opt;
  - `after_world_ready`: +4 lines (`apply_return`, then `InnDeedsBridge.apply_to_valley`). They run whenever the
    valley's config carries `journey_purse`, whether the player left by the door or by F7.
- `game/scenes/inn/inn_evening.gd`:
  - var `interior_purse`;
  - `apply_session_config`: the `journey_purse` key on door entries;
  - `_mount_world_hud`: +2 lines after the ledger join;
  - `_serialize_inn_state`: return via `out` plus the `journey_purse` key;
  - `_restore_inn_state`: +2 lines;
  - new `journey_purse_out`.
- `tools/ci/run_godot_headless_ci.ps1`: core row `test_inn_purse`. The merge conflict with integration's rows was
  resolved by keeping all of them.
- No edit to `living_valley.gd`, `valley_world.gd`, `world_hud_orchestrator.gd`, `main_menu.gd` or slice-ws3's
  functions.
- New files: `game/scenes/valley/journey_purse.gd`, `game/scenes/valley/inn_deeds_bridge.gd`,
  `game/scenes/inn/inn_journey_purse.gd`, `game/tests/inn_purse/test_inn_purse.gd` (with their `.uid` files).

## Gates (Linux headless, Godot 4.8-beta5, cloud toolchain)

`godot --headless --path game --script res://tests/inn_purse/test_inn_purse.gd` gives **10/10 PASS** on the final head (with `XDG_DATA_HOME` set to a folder in the worktree). The journey is
New Journey, old_empire, seed 11, the first settlement, `market_craft` background (70 crowns):

| # | Result |
|---|---|
| IP01 | First frame: purse 700 cp (70 crowns × 10) on authority, ledger, deeds, Market, Inventory and Companions; Belorgard's Person wealth is 700 too (WS5c's `adopt_purse` takes the OPENING's coin write as setup, so the coin goes in once); kit `merchant_s_balance, short_dirk, oilcloth_pack, sample_of_grain` x1 each |
| IP02 | Valley 117 cp on all six readings |
| IP03 | Inside on entry: 117 on authority, ledger, Person (11.70 crowns), hearth, peddler, Inventory and Market; the background kit is in the inn's satchel |
| IP04 | An ale X=3 and a flint kit Y=4 give 110 on all seven readings; `peddler_flint_tinder_kit` x1 in the satchel |
| IP05 | Tobble's purse: 5 crowns lifted = +50 cp, 160 on all seven readings |
| IP06 | Quicksave at 160, a stew takes it to 154, quickload brings back 160 and the flint kit |
| IP07 | Outside: 117 − 3 − 4 + 50 = 160 on all six valley readings; flint kit and background kit in the valley ledger |
| IP09 | Control trip through the door with no deed: 0 second-hand holders, no warrant a day later. The theft goes to Belorgard as a Deed (Tobble is unmatched, 3 matched witnesses). A day later 12 residents hold it; Mastersmith Orin Forge (hops 1, from Marta Quillfeather): "This very morning Marta came running to tell me you stole from some poor soul…"; the warrant is held by Sergeant Garren Pike |
| IP10 | Door in, a second flint kit (4), then F7 out: inn purse 156 = valley 156 on all six readings and on Belorgard's Person; `peddler_flint_tinder_kit` x2 in the valley ledger |
| IP08 | F7 into the inn: not an interior, no InnJourneyPurse, ledger 45, Person 18 crowns (sellsword preset), as before |

Other gates, run on `169d41b` (this lane plus integration `f82d09c`) after the toolchain script was run again:

| Gate | Command | Result |
|---|---|---|
| Core list | `bash tools/ci/run_godot_headless_ci.sh --timeout 1800` | **69/72**. Two of the failures came from other agents writing to the same files: `test_journey_continuity` JC15 (the Chronicle hash after F7 back) and `test_flagon_door` FD07 (`coin 697->117`, which is another lane's purse). Both tests keep their snapshot and saves under the shared `user://` dir, and other agents ran the same tests at the same time. The third failure was `test_inn_purse`, killed by OOM (137) at IP08 after 8/8 gates had passed |
| Rerun of those three, alone | `XDG_DATA_HOME=<worktree>/logs_inn_purse/xdg bash tools/ci/run_godot_headless_ci.sh --skip-python --only test_flagon_door --only test_journey_continuity --only test_inn_purse` | **3/3**: `test_flagon_door` 12/12, `test_journey_continuity` 18/18, `test_inn_purse` 9/9 |
| Named regressions | from the core run | `test_ws7_economy` 54/54, `test_first_ten_minutes` 9/9 (two-run hash equal), `test_world_furnished_inn`, `test_opening`, `test_crime_chain`, `test_next_day`, every `test_ws5b_*`, `test_ws9_*` and `test_ws8b` row: PASS |
| Data tools | `bash tools/ci/data_tools_ci.sh` | **51/55**. `fork_drift doc check` fails because FORK_DRIFT.md is stale (3 new scripts): expected, not committed. `save_audit tests`, `save_audit mapping` (a stale row for `ws2_flagon_frames.gd`) and `release_pkg tests` (the exe smoke expects `input=122/122`) also fail on the unmodified base `f82d09c` (52/55 there, with the same three failures), so they are pre-existing |
| Overhaul checks | `bash tools/ci/overhaul_checks_ci.sh` | exit 0, pytest 67/67. `rig_scale` PASS, `road_vignettes` PASS (0/6), 4 NEEDS_PC |
| Static lints | `input_lint.py --strict-raw`, `raw_rng_lint.py check` | 0 raw-key matches; 0 errors (`lint_player_singleton` passes in the core list) |

Final head, after the ws5c, polish-r4 and docs-sync merges and the F7 fix. Each test was run alone with
`XDG_DATA_HOME` set to a folder in the worktree: `test_inn_purse` **10/10**, `test_ws5c_one_purse` **22/22**,
`test_ws7_economy` **54/54**, `test_flagon_door` **12/12**, `test_journey_continuity` **18/18**. `test_inn_purse` was
OOM-killed (137) once while other agents loaded the box, and its retry passed.

PC lead note: the shared user-data folder for `test_flagon_door`, `test_journey_continuity` and
`test_release_flow_probe` makes concurrent runs collide on Linux. Setting `XDG_DATA_HOME` per lane isolates them.

## Frames owed to the PC

All are on the same journey as the gates (New Journey, old_empire, seed 11, first settlement, `market_craft`
background), at 1920x1080, High preset:

1. **The inn purse readout on entry.** Walk in through the Flagon's door at 18:00. The first interior frame, after the
   room's collision stream completes, is taken at the arrival spot `InnEvening.vpos(SPAWN_V)` with yaw 0.5. Open the
   hub's Inventory page (and then the Market page). Must show "Purse 700 cp" (the background's 70 crowns; or the
   valley's purse if it was spent first), the arming sword, and the four `kit` stacks under "Goods in bulk".
2. **A purchase.** At the taproom hearth station (`InnEvening.get_inn_activity_positions()["taproom_hearth"]`, card
   open), choose "Order Spiced Hearth Ale". The card's purse tile must read 3 less than frame 1. Then the peddler's
   pack (`inn_peddler_pack`): "Buy Flint-and-Tinder Kit". Inventory now lists the flint kit and the purse is 7 less.
3. **The valley purse after leaving.** Back at the threshold, turned to -Z, press E. On the first valley frame on the
   forecourt (`tavern_entry.outside`, facing out), open Inventory, then Market, then Companions. All three must show
   the same purse as the inn's last frame (700 − 7 = 693 cp without a theft), and Inventory must list the flint kit.
4. Also by eye: the hearth and peddler cards still say "silver" for these pennies. The UI owner should rename them
   to "coppers" or "pennies".

## Merge notes

- `claude/cloud-ws7b` contains integration `900cf90`.
- WS5c's one purse and this lane agree on units. Belorgard's Person wealth counts copper pennies (WS5c); the inn's people count crowns (1 crown = 10 cp). The background coin goes into the purse once (`apply_background_start` at boot), and ValleyOpening's `adopt_purse` then mirrors it into Belorgard's Person without a delta. Inn deeds go to Belorgard with no coin. The core list conflicted twice; both times every integration row was kept and `test_inn_purse` was added last.
- `docs/FORK_DRIFT.md` is not committed. New scanned scripts: `journey_purse.gd`, `inn_deeds_bridge.gd`,
  `inn_journey_purse.gd`.
- slice-ws3 (valley talk): its branch had no diff against this base when it was checked. This lane does not touch
  the dialogue panel, resident talk or `action_context_interact`.
- The inn's "silver" text: see frame 4.
