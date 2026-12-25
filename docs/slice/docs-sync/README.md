# Lane docs-sync: the player guide and the docs match what is merged

Branch `claude/cloud-docs-sync`, from integration `5091478` (toolchain, WS1, WS2, WS4, WS5, WS5b, WS6, WS7, WS8, WS10,
WS11 docs, props, valley-crash, world/ai/polish round three, WS9 round one); integration `f82d09c` (+ ws8b, + the
mouse-capture fix and the smoke's 124-action check) merged in before the final gate run. The docs state `f82d09c`. Docs and tests only: no game code was
changed (the only `.gd` edits are comment lines in four test/capture files, below).

## What changed, per file, with evidence

### `tools/release_pkg/HOW_TO_PLAY.txt` (the player guide)

Every line that depended on a lane was checked against the code on `5091478`; the lane READMEs say what landed, the
code decided. Players, not developers: no file names, no tests, no developer keys; the tone rule applies.

| Section | Change | Evidence (code on `5091478`) |
|---|---|---|
| 2 NEW JOURNEY / ARRIVAL | you begin in the settlement you chose; someone there knows your face (learned at the Flagon); arrival "as evening falls, two days before a holiday" | WS1 `journey_start.gd`, `test_journey_continuity` 18/18 (JC01-JC10); WS2 ARRIVAL mode in the inn (`test_first_ten_minutes` TM02) |
| 3 THE VILLAGE (was BELORGARD) | heading no longer names the village: the valley's town takes the chosen settlement's name in play (`ValleySession.settlement_name`), so "Belorgard" would be wrong for most journeys | `valley_session.gd` `settlement_name()`; slice-ws2 README ("Step back out into Pellaemund") |
| 3 THE VILLAGE | the forge's anvil opens the farrier's trade; market stall card (buy grain, lift something); notice board (journal, map pin, clock, proclamations); tithe granary (give grain, set the thatch alight); the Flagon's door (E or walk in; way out at the door you came in by; time inside counts; E from the forecourt rents a room) | `valley_economy_binding.gd` `REHOSTS` (`royal_stables` on the forge); `valley_deeds_presenter.gd` (granary, board, stall, arrest cards); `flagon_door.gd`; `test_flagon_door` FD03/FD05/FD08/FD11/FD12 |
| 3 AROUND THE VALLEY (new) | the 4 + 8 re-hosted mechanics, named by their props in the guide's own words | `REHOSTS` (12 rows); `test_ws7_economy` Q5 12/12; `test_grounded_props` OPEN 8/8 |
| 3 THE ROADS AND THE WILD | the captain's fall reaches the watch; caravans: hail, trade for salt, walk with them (paid), fall on the cart; wreck by the verge; bounty | `valley_economy_binding.gd:562-573` (card text); WS5 captain deed; props lane wreck; `test_ws7_economy` CARAV |
| 3 HOLLOWBONE BARROW | the restless dead in the crypt (crushing blows best; a cut-down skeleton rises unless its bones are smashed or burnt), a great spider (drops from overhead, spits silk, silk snares, bites deeper), goblins with torches on straw (your Flame burns straw and silk too), lair hoards; arrows and spells find them | WS8 roster; W4 mace x1.8; ws8b (merged in `f82d09c`): `test_ws8b_species_hooks` 10/10, `test_ws8b_ranged_spells` 8/8 |
| 3 A VALLEY THAT REMEMBERS | living clock (unchanged, now true), news as notices; deeds: witnesses cry out, word spreads, one of the watch takes the warrant and comes to you: pay, go quietly, resist. "into what people say to you the next day" removed (valley talk is WS3, not merged). Chronicle book on F11, Your Worldline on F8 | WS4 `test_living_clock` 21/21; WS5 + ws5b pursuit; `actions.json` `open_chronicle_book`, `open_worldline` |
| 3 MAGIC | paragraph **unchanged** (cloud-ws6b rewrites it); a new note after it: the touch spell answers only in the Sunken Flagon for now (H there, no staff needed); in the valley choose with 5/6/7 and cast with G | `living_valley.gd` `_unhandled_input`: no `cast_touch` branch, H is `debug_toggle_hints`; `inn_evening.gd` casts G/H with no staff check |
| 3 TRADE, GEAR AND CRAFT | starting arming sword; loot from outlaws and barrow hoards into the pack; weapon skills grow with use; Character/Companions/Council/Standing show the journey | WS7 `_grant_starting_kit`, `test_ws7_economy` HUB/SKILL/LOOT |
| 4 CONTROLS | magic key lines **unchanged** (cloud-ws6b's hunk); a note after them (touch spell in the Flagon only); `N` line now "(in the Sunken Flagon; in the valley, rent a room at its door)"; new line `F11 Chronicle book  F8  Your Worldline   (in the valley)` | `rest_wait` is handled only in `inn_evening.gd`; F11/F8 only in `living_valley.gd` |
| 5 SAVING | autosave also on a night at the Flagon; a save keeps position, facing, slots, pack and purse, quests, the village's gossip, warrants and notice board; the barrow remembers its dead, wounds and taken hoards | `action_rest_tavern` (TRIGGER_SLEEP); WS7 `LDGR`/`PROG`/`TRVL`; ws5b `CRIM`/`NOTB`/`ECON`; ws8b `DUNG` barrow adapter, `test_ws8b_barrow_save` 11/11 |

`cast_touch` stays `H` in the guide and its test: that is what integration has. Cloud B's ws6b branch moves it to
Caps Lock and carries its own guide and pytest hunks for it.

### Guide tests (updated, none weakened)

- `tools/release_pkg/tests/test_release_pkg.py`: two new key lines checked against `actions.json`
  (`open_chronicle_book` F11, `open_worldline` F8); a new block of 19 merged-slice tokens the guide must carry (the
  door, notice board, proclamation, granary, stall theft, arrest choices, caravans, AROUND THE VALLEY props, the barrow
  occupants, Chronicle book, Worldline, "Talk to them (E)"); the smoke-script token `input=122/122` → `input=124/124`
  (the count moved, see below). The forbidden list is unchanged; its comment now says why the legacy kiosk card names
  stay out although 12 of those mechanics are reachable on props.
- `game/tests/wave10_codex_guide/test_wave10_codex_and_guide.gd`: comment only (W10C-24's "hidden" rationale, dated).
- `game/tests/wave8_hud_wiring/test_wave8_hud_perf_l10n.gd`: unchanged, passes.

### `docs/slice/ws11-docs/README.md`

The "lines that depend on other lanes" table is replaced by its merged-state version (state on `5091478` + evidence per
row); the original fallback table stays in the file's history.

### Action and preference counts (task 2)

`--check-boot` on `5091478` (Linux headless):
`REALM_LAUNCHER_BOOT_CHECK PASS ... chronicle=ok realm_voxel=ok input=124/124 prefs=40 menu=ok slot=0 worlds={valley, hamlet, inn, dungeon all true}`.
`data/input/actions.json` has 124 actions (world 63, debug 39, dialogue 13, menu 11; 9 groups); the code checks
`game/scenes/launcher.gd:438` (124) and `:441` (40 = 34 per player + 6 host).

| File | Change |
|---|---|
| `docs/RELEASE_BUILD.md` | top update note; §1 check-boot comment (124, `launcher.gd:438`, `:441`, the printed line, re-sync after b-pad); §4 item 3 `124/124`; §5 note `124`; §7 update note |
| `docs/GAPS.md` | update note under the 2026-12-16 correction; §2.1 G-34 row 124, Gap #10 row 40 |
| `docs/BACKLOG.md` | update note (124 / 40) |
| `docs/INPUT.md` | line 8 (124, with the history), world context 61 → 63, the "124 unique actions" line, two rows (`open_chronicle_book`, `open_worldline`) after `open_travel`, a dated note on the "43 actions" section |
| `docs/COMBAT_CONTROLS_AUDIT_SPEC.md` | dated note after "Net count as built: 122" |
| `tools/release_pkg/test_exported_exe_smoke.ps1` | the boot check expected `input=122/122` and would have failed the merged head's EXE: this lane changed it to `124/124` (header comment, the match, the details string); integration `f82d09c` made the identical change, so the merge took it cleanly |
| test comments | `test_input_and_prefs_wiring.gd` (lines 5, 93: a print string), `test_m6_integrated.gd` (3, 78), `test_launcher.gd` (6), `capture_main_menu.gd` (10): 122 → 124; their assertions already said 124 (WS4) |

Left as written on purpose: the visual-audit track READMEs (`ui`, `feel`, `camera`) record `input_lint` runs of their
day ("122 actions"); lane READMEs record their own runs.

**For the PC lead (code, not edited here):** `game/scenes/launcher.gd:333`, `ensure_core_initialized()` still returns
`"ok": ... action_count() == 122`. No caller reads that key today, so nothing fails, but it is false on every boot;
the doc comment at `:310`/`:312` and `:6` say 122 too. `game/tests/release_smoke/capture_release_smoke_card.gd:379`
prints "client_prefs (35) · actions (122)" on a capture card. Both belong to a code lane.

### Stale track READMEs (task 3, PC lead decision)

Dated corrections added under the stale bullets (the original text is kept):
- `docs/visual-audit/camera/README.md` (the `receive_hit` bullet, was :114-115) and `docs/visual-audit/feel/README.md`
  (the outlaw-kit bullet, was :98-100): Q10 settled by overhaul-ai, `game/ai/tests/test_ai_round_three.gd` R3-Q10-01
  (all three crag bandits role `bandit`, kit `outlaw`) and R3-Q10-02 (21 of 21 non-dodged blows land as the hero's
  `RigActor.hit_taken`; `try_player_block_or_parry` never called), suite 9/9 in the core list. The feel correction also
  notes WS10 closed the `test_rig` (174/0) and `test_swing_contact` (30/0) failures listed above it.
- `docs/visual-audit/gear/README.md` (shot 06 "held, not drawn", was :102): WS10's `test_bow_draw_pose` 8/0 (nock
  0.417 m from the bow hand at full draw, gate ≥ 0.30; rest pose fails as the control).

### `docs/RELEASE_BUILD.md` §0.4 and `docs/GAPS.md` §2.1 (task 4)

- §0.4: each gate S1–S14 gets a "Status on `5091478`" column with test names and numbers, next to the WS11 reading on
  `528b684` (kept). Rule stated at the top: headless-only is not done until the frame. Summary: S1, S2, S3, S13 open
  (PC runs or frames); S4 2/6 static PASS (rig_scale, road_vignettes 0/6 roads, 52 m) and 4 NEEDS_PC; S5 this lane's
  core run (below); S6, S8, S11, S12, S14 headless met, frames owed; S7 open (WS3 talk not merged; first 10 minutes
  headless met); S9 headless met, partial for a player (the dialogue consequence needs WS3); S10 headless met for
  cottages, partial (touch spell, witness sink and cottage double draw are on ws6b). §0.3 item 8 dated: 12 of 18
  landmarks re-hosted, 5 waystones still hidden. Q11 (2 km / 3-5 hamlets) is not claimed.
- §2.1: the table now has two columns, `528b684` (kept) and `5091478`, plus rows for magic and quests; frames owed per
  row. World scale row unchanged: owner call.
- `docs/SAVES.md`: the `game/tools/visual_audit/ws2_flagon_frames.gd` `none:tooling` row removed. It made
  `save_audit --check` (and its pytest) fail on `5091478` itself ("STALE mapping row ... matches no current entry
  point": the tool only calls `Image.save_png`, which save_audit does not count). Checked on a clean worktree of
  `5091478`: same failure, so pre-existing; now `--check OK: 374 entry points mapped`.

## Decisions (one line each)

- Pending branches' hunks are not touched: the MAGIC paragraph, the `H`/`Tab` key lines and the pytest `cast_touch` row
  belong to cloud-ws6b; the touch-spell truth is told in two new note paragraphs placed one unchanged line away, so
  `git merge-tree` with cloud-ws6b and cloud-b-ws6b merges HOW_TO_PLAY, the pytest and INPUT.md cleanly (checked).
- The village is not named in the guide's headings, because the valley's town carries the chosen settlement's name.
- ws8b merged while this lane ran (integration `f82d09c`): the barrow and saving lines were re-synced to it in the same
  branch (first written against `5091478` with the two gaps stated in-world, then rewritten).
- RELEASE_BUILD §5 gets a new §5.0 "verified record" from the PC lead's Windows release build of `f82d09c` (smoke 8/8,
  flow probe 8/8, reported via the cloud lead's inbox 07:15); S1 and S2 are marked met; the `e59f8cf` record is §5.1.
- `test_exported_exe_smoke.ps1` is a test script, so fixing its stale `122/122` is in this lane; `launcher.gd` is code
  and is only reported.
- `docs/FORK_DRIFT.md` is not touched.

## Re-sync after the pending branches merge

| Branch | What to re-sync |
|---|---|
| `claude/slice-ws3` (valley/hamlet talk) | Guide: add talking to villagers (E, the dialogue keys) in THE VILLAGE; put "and into what people say to you the next day" back in the deeds bullet; the OPENING tie can be met in the valley too (NEW JOURNEY line); E with nothing in reach no longer buys grain (`RELEASE_BUILD.md` §7 update note). Gates: S7 talk half, S9 dialogue half; GAPS §2.1 Dialogue row; ws11 table WS5 row |
| `claude/cloud-ws5c` (one purse for WS5's money; granary lights; **merged in integration `b736beb` after this lane's gate run**) | Probably no guide text; re-read the stall theft / grain lines against the purse. GAPS §2.1 law row if the evidence numbers move |
| `claude/cloud-ws7b` (journey purse and satchel through the door; background coin and kit; inn deeds reach Belorgard) | Guide NEW JOURNEY: the background sets your starting coin and kit; TRADE: "You set out with an arming sword" may change with the kit; THE VILLAGE Flagon bullet: what you do inside is remembered outside. ws11 table WS1 row ("recorded, not applied") |
| `claude/cloud-polish-r4` (props solid, wind-up pose) | No guide text. Props README "no collision" gap closes; nothing in RELEASE_BUILD/GAPS states it |
| `claude/cloud-ws9b` (WS9 round two) | S13 and GAPS §2.1 performance row: the new census numbers; the hamlet's "can run slowly" line goes only when the windowed `perf_probe` frame says the hamlet meets budget |
| `claude/cloud-ws8b` | **Merged (`91ffe98`) and already re-synced on this branch** (guide barrow and saving lines, S12, GAPS §2.1 dungeon row, ws11 table WS8 row). Nothing left |
| cloud B `claude/cloud-ws6b` / `claude/cloud-b-ws6b` (cast_touch on Caps Lock, spell HUD, granary site, deed sink, cottage draw) | Its own hunks replace the MAGIC paragraph, the `H`/`Tab` key lines and the pytest `cast_touch` row. **Then delete this lane's two touch-spell notes** (after MAGIC in section 3: "The touch spell answers only in the Sunken Flagon for now ..."; after the magic key lines: "In the valley the touch spell does not answer yet ..."), which become false. `docs/INPUT.md` row is theirs. S10 and GAPS §2.1 magic row (sink bound, double draw fixed); ws11 table WS5/WS6 and WS6 rows |
| cloud B `b-pad` (not on origin yet) | **The action count must be re-synced after b-pad merges**: run `--check-boot` on the merged head and update every place listed in the counts table above (RELEASE_BUILD §1/§4/§5/§7 and the top note, GAPS note and §2.1 G-34 row, BACKLOG note, INPUT.md lines 8/35/40 and the action table, COMBAT_CONTROLS note, `test_exported_exe_smoke.ps1` ×3 and the pytest token, the four test comments). If b-pad adds player keys, add them to the guide and to `GUIDE_KEY_LINES` |
| cloud B `b-review`, `b-load` (not on origin yet) | Unknown scope: diff them against `docs/`, `tools/release_pkg/` and `data/input/actions.json` when they appear |

## Gates (Linux headless, Godot 4.8-beta5, this branch)

Run on this branch after merging integration `f82d09c` (merge `git log --merges -1`); toolchain re-imported first.
The branch differs from `f82d09c` only in docs, the guide and its pytest, and comment lines in five test/capture
files (`git diff --name-only f82d09c HEAD`), so no runtime code is changed by this lane.

| Gate | Command | Result |
|---|---|---|
| `--check-boot` | `godot --headless --path game res://scenes/launcher.tscn -- --check-boot --saves-root <tmp> --prefs-dir <tmp>` | exit 0, `REALM_LAUNCHER_BOOT_CHECK PASS ... input=124/124 prefs=40 menu=ok ... worlds={valley, hamlet, inn, dungeon: true}` (same on `5091478`) |
| Guide pytest | `python3 -I -B -m pytest -q tools/release_pkg/tests` | **20 passed** (incl. `test_how_to_play_keys_match_default_bindings` with the F11/F8 rows and the new merged-slice tokens) |
| Guide Godot gates | `godot --headless --path game --script res://tests/wave10_codex_guide/test_wave10_codex_and_guide.gd`; same for `res://tests/wave8_hud_wiring/test_wave8_hud_perf_l10n.gd` | wave10 **28/28**, wave8 **32/32** (the first wave10 run caught "Talk to them (E)" split over two lines: W10C-25; fixed, and the pytest now checks that token too) |
| `test_release_readiness` | in the core list | **24/24** (`RELEASE_SMOKE_SUMMARY: passed=24 failed=0`) |
| `test_release_flow_probe` | in the core list | **12/12**, walk `steps=8/8` |
| Data tools | `bash tools/ci/data_tools_ci.sh` | **55/55** (FORK_DRIFT not stale on this head; on `5091478` it was 53/55, both failures the stale `ws2_flagon_frames` SAVES.md row, fixed here) |
| Overhaul checks | `bash tools/ci/overhaul_checks_ci.sh` | exit 0, 67 pytest; rig_scale PASS, road_vignettes PASS (0/6, 52 m), 4 NEEDS_PC |
| Core list | `bash tools/ci/run_godot_headless_ci.sh -q --timeout 1500` | **68/71** in one run. The 3 failures were exit 137 (killed by the shared box's OOM killer; 13 of 15 GB in use by other lanes): `test_flagon_door`, `test_first_ten_minutes`, `test_ws9_census_hamlet`. Re-run alone: `test_ws9_census_hamlet` **PASS**, `test_flagon_door` **12/12 PASS** (after one more 137), `test_first_ten_minutes` 137 twice, then **8/9**: TM09 (two-run state hash) A=`8f3eb2a1a0e7f91e`, B=`8d850909a87af198` (B = the WS2 README's value) |

**Known failure, not this lane's:** `test_first_ten_minutes` TM09 under memory pressure. TM01-TM08 pass; run B matches
WS2's recorded hash, run A differs. The WS2 README describes this class of failure (load wall time leaking into the
director's timings) and its fix (`people_hold`); this run had the OOM killer active around it. This lane changes no
runtime file, so the PC lead should rerun it on a quiet machine (`--only test_first_ten_minutes`) and treat a repeat as
a WS2 determinism report, not as a golden to update.

Integration moved on to `b736beb` (ws5c merged) after this run; not merged here (see the re-sync table: ws5c).

## Frames owed

None from this lane (docs and tests only). The frames that close the slice gates are listed per gate in
`docs/RELEASE_BUILD.md` §0.4 and per row in `docs/GAPS.md` §2.1, each pointing at the lane README that specifies it.
