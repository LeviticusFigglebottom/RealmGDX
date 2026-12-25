# Lane ws11-docs: production build docs, the player guide and the exported-EXE flow probe

Branch `claude/cloud-ws11-docs`, cut from `claude/overhaul-integration` `528b684` (2026-12-16). This lane is WS11's
non-rendering half (`VERTICAL_SLICE_PLAN.md` §(c) WS11). It does **not** merge integration into main, write
`OVERHAUL_REPORT.md` or take the 12-shot sheet; those are the PC lead's.

## What was built

1. **The vertical slice definition**, written down once: `docs/RELEASE_BUILD.md` §0 (working definition, layers A1–A3,
   the lead decisions, gates S1–S14 with their status).
2. **Docs corrected to what the code does**, with dated notes and nothing deleted: `docs/RELEASE_BUILD.md`,
   `docs/GAPS.md`, `docs/BACKLOG.md` (details and evidence below).
3. **`tools/release_pkg/HOW_TO_PLAY.txt` rewritten for players**: the journey flow, what there is to do, the default
   keys from `data/input/actions.json`, saving, troubleshooting. No hidden features, no developer tools.
4. **An exported-EXE flow probe**: `game/scenes/release_flow_probe.gd` (ships in the pck, inert unless the user arg
   `--flow-probe` is given) plus `test_exported_exe_smoke.ps1 -FlowProbe` (an 8th check with an error-count gate), passed
   through by `build_windows_release.ps1 -FlowProbe`. Headless test `test_release_flow_probe` in the core list.

## Decisions (one line each)

- The probe lives in `game/scenes/` (not `game/tools/`, which the export filter strips, `game/export_presets.cfg:23`).
- It is gated on an explicit command-line flag, not `OS.is_debug_build()`, because the PC lead must run it against the
  **release** EXE; it builds no UI and reads no input, so it adds no surface a player can reach.
- It is loaded with `preload` from the launcher and has no `class_name`, so a stale `.godot` class cache cannot break
  `launcher.gd`.
- Each step calls what the button calls (`launch_new_world`, `action_quick_save`, `request_return_to_menu`,
  `trigger_continue`), the same calls `game/tools/visual_audit/route_perf.gd` used for BASELINE's route.
- The Chronicle-hash comparison after Continue is reported, not gated: WS4's living clock may tick between save and load.
- Error gate: **0 fatal lines and at most `-FlowProbeMaxErrors` (default 0) ERROR header lines**, counted on every log line
  with repeats kept (the old de-duplicated count would hide spam like the 8,177 freed-arrow lines in BASELINE:49).
- Headless by default to match the other checks; `-FlowProbeWindowed` runs it in a real window (run both on the PC).
- Action/pref counts (Q7): the toolchain became READY, so I ran `--check-boot` headless on this branch: it prints
  `input=122/122 prefs=40` (below). Every doc now uses 122 / 40; the exported EXE re-confirms it on the merged head.
- HOW_TO_PLAY.txt describes features other lanes are adding as true (they ship together); every such line is listed below
  so the PC lead can trim a lane that does not merge.
- The `--scene` shortcuts stay in the guide (they are real launcher options in `PLAY_REALMGDX.bat`), with a note that
  they skip New Journey.
- The guide's old token tests were snapshot tests of the old text. I updated them to the new text (not deleted) and made
  them stronger: the pytest now checks every key the guide names against `actions.json`, and the wave8/wave10 gates now
  also fail if hidden or developer surfaces are advertised.

## Edits to shared files

| File | Function / place | Why |
|---|---|---|
| `game/scenes/launcher.gd` | new `const ReleaseFlowProbeT := preload(...)` (line 39) | load the probe script without a class name |
| `game/scenes/launcher.gd` | `_ready()`: 3 lines after `start_launcher(cli_options)` (lines 121-123) | attach the probe only when `--flow-probe` is on the command line and not with `--check-boot`; otherwise a no-op |

No edit to `living_valley.gd`, `valley_world.gd`, `world_hud_orchestrator.gd` or `main_menu.gd`.
`docs/FORK_DRIFT.md` refreshed (the new script changes the scanned-file count 1352 → 1353; the data-tools gate checks it).
The toolchain branch `origin/claude/cloud-toolchain` is merged in, as RULES.md says.

## What changed in each doc, with the evidence

Status counts what a player reaches through the live flow (plan §(b) preamble). Line numbers are on this branch.

### `docs/RELEASE_BUILD.md`
- **Top note + §0 "Vertical slice definition"** (new): the plan's §(a) working definition, layers A1–A3, the lead
  decisions of plan §(e) (valley is the spine; inn and dungeon are interiors; F7 waypost is fast travel; new journeys
  start at 18:00; debug tools gated on `OS.is_debug_build()`; 512 m basin for this slice), and gates S1–S14.
  **Q11 is flagged as an owner call** (§0.3 item 5): 2 × 2 km / 3–5 hamlets is the next milestone, never claimed done.
- **§1 `--check-boot` counts:** PASS needs exactly 122 actions and 40 prefs (`game/scenes/launcher.gd:425`, `:428`);
  `data/input/actions.json` has 122 actions, `data/config/client_prefs.json` 40 prefs (34 per player, 6 host).
- **§4 release DLL note (Q6):** both `template_release` DLLs are in `game/bin/` (committed `91ebd51`, 2026-12-13; no
  change under `gdx/`, `chronicle/src`, `game/bin` since), mapped by `game/chronicle.gdextension:8` and
  `game/realm_voxel.gdextension:8`. Package layout now lists all four staged DLLs
  (`build_windows_release.ps1:284-291` copies every `*.dll`).
- **§4 flow probe** (new subsection): what it walks, the gate, the commands.
- **§5 (`e59f8cf` build):** marked a historical, pre-overhaul record; the package is stale (plan R3); its 79/35 are the
  old code's numbers; its smoke never walked the journey (plan R4).
- **§6 GOLD_60FPS (Q2):** superseded by the windowed BASELINE rows: hamlet 4.3/4.3/5.1 FPS and 9,438 draw calls
  (`BASELINE.md:116`), inn 37.8 FPS 1% low and 2,503 (`:117`), dungeon 2,376 (`:118`), valley square 678 at the median
  (`:111`). Certification retired until WS9 redoes it.
- **§7 content matrix (Q5):** the 18 valley landmarks are hidden (`living_valley.gd:56` `show_legacy_kiosk_props =
  false`; `:404`, `:410`, `:416`, `:422` `visible = show_legacy_kiosk_props`; `:2091` E reaches them only with the flag);
  quick save is F5 (`actions.json`, `living_valley.gd:2303-2306`); B is "Toggle Combat Style"; F8 Worldline and the deed
  keys need `--dev-shortcuts` (`:42`, `:2262`, `:2293-2301`); talk, magic and crime are inn-only (plan R13, R15, R16);
  Market/Inventory/Crafting have no ledger in the valley (plan R20, R21); no monsters in the barrow (plan R25); Codex,
  locale toggle and Watch History First are on the developer-only Realm Tools panel (`main_menu.gd:1624-1632`, `:1707`,
  `:1719`); the console is live (`world_hud_orchestrator.gd:79`).

### `docs/GAPS.md`
- **Note under the closure summary (Q1):** CLOSED means "a headless suite exists", not "a player can do it" (BASELINE
  0/12, `BASELINE.md:55`); the three wrong claims (GOLD_60FPS, 79/35, release DLLs as remaining work).
- **New §2.1 "What a player reaches"**: 14 rows mapping the coverage-map areas to what a player reaches, each with a
  file:line or a plan row (`living_valley.gd:1141` market with a null ledger; `player_screens_host.gd:387`, `:390`;
  `living_valley.gd:2972` combat ticks only outside the dungeon; `inn_bubble.gd:277` Opening; the 512 m basin vs
  M4's 2 km as the owner call).
- **§7.2 note:** the valley stations/encounters/sites rows describe hidden modules; GOLD_60FPS superseded.
- **§7.3:** the release-template DLL item struck as done (`91ebd51`), and a note that the slice gates S1–S14 and the M4
  world scale are open too.

### `docs/BACKLOG.md`
- Correction note under the audit status (same points); the "Rebuild the Chronicle DLL" heading now reads release DLLs
  DONE `91ebd51`; notes on the Waves 7–10 log and the remaining-work list; the release-DLL item struck as done.

## HOW_TO_PLAY.txt: lines that depend on other lanes

**2026-12-16, lane docs-sync: every lane in this table is merged into integration (`f82d09c`).** The table below is
the merged state; each row was checked against the code on that head and the guide was rewritten where the merged code
differs from what this lane assumed. The table as first written (the "if the lane is not merged" fallbacks) is in this
file's history (`git log -p docs/slice/ws11-docs/README.md`). What changed in the guide since, and what must be
re-synced after the still-open branches merge, is in `docs/slice/docs-sync/README.md`.

| Lane | Guide text (section) | State on `f82d09c` | Evidence |
|---|---|---|---|
| WS1 journey | "as evening falls", now "two days before a holiday" (2, ARRIVAL) | **Merged, true** | `journey_start.gd` + WS4 `LivingClock.begin_journey`: tick 2875320, 18:00, 2 days before Harvest Home (`test_journey_continuity` JC08-JC10, 18/18) |
| WS1 journey | "choose your settlement and your background ... you are written into it" (2, NEW JOURNEY) | **Merged, true** | spawn in the chosen settlement, OPENING tie from the background (`test_journey_continuity` JC01-JC07). Background coin and kit are recorded, not applied (WS1 README "Known limits"; cloud-ws7b applies them), so the guide does not promise them |
| WS2 first 10 minutes | "press E at the tavern door, or simply walk in, to step inside ... rest (N) ... turn back to the door ... E rents a room" (3, THE VILLAGE) | **Merged, true** | `flagon_door.gd`; `test_flagon_door` 12/12 (FD03 key, FD12 walk-in, FD05 way out, FD08 time inside counts, FD11 rest at the forecourt); `test_first_ten_minutes` 9/9 |
| WS4 living clock | "Time passes while you play ... prices and rumours move with them" (3) | **Merged, true** | `test_living_clock` 21/21 (+2880 ticks over 2 walked days, 8/8 goods moved) |
| WS4 living clock | "The Chronicle book (F11) ... Your Worldline (F8)" (3) and the key line `F11 Chronicle book  F8  Your Worldline` (4) | **Merged, true** (keys now named, valley only) | `open_chronicle_book` F11, `open_worldline` F8 in `data/input/actions.json`; `living_valley.gd` `_unhandled_input`; `test_living_clock_valley` 11/11 |
| WS5 deeds and quests | the deed / witness / watch bullet (3) and the notice board, granary and stall bullets (3, THE VILLAGE) | **Merged, true**, except "what people say to you the next day" in the valley, which needs WS3 talk (removed from the valley lines). *2026-12-16, talk-face: WS3 merged (`e4388e9`); the line is back in the deeds bullet, and THE VILLAGE now opens with talking to its people (`test_ws3_talk` T4: Marta names Rowan as her source the next evening)* | `valley_deeds_presenter.gd` cards; `test_valley_deeds_live` 16/16, `test_valley_crime_chain` 28/28, `test_valley_quest_board` 24/24, `test_m4_proof` 21/21; ws5b watch pursuit and saves |
| WS5 / WS6 | "The valley knows who started a fire." (3, MAGIC) | **Merged, true at the Chronicle level** (a spell fire is a `DEED_BURN_BUILDING` with the player as cause). The WS6 -> WS5 witness sink (`ValleySpellCaster.deed_sink`) is not bound on this head; cloud-ws6b binds it | `test_valley_spell_deed` 10/10; `grep deed_sink` finds no assignment outside tests |
| WS6 magic | the MAGIC paragraph (3) and the `H` key line (4) | **Merged, partly true**: G casts the chosen Flame / Tide / Storm bolt with a staff (5/6/7 choose); H (`cast_touch`) is **not** bound in the valley (`living_valley.gd` handles `debug_toggle_hints` on H), only in the Sunken Flagon. A note paragraph after MAGIC and one after the magic key lines say so; the paragraph and key lines themselves are left as they are because cloud-ws6b rewrites them (Caps Lock) | WS6 README "Decisions"; `living_valley.gd` `_unhandled_input` |
| WS7 economy | TRADE, GEAR AND CRAFT (3), caravans (3, THE ROADS AND THE WILD), saves (5) | **Merged, true** | `test_ws7_economy` 54/54 (HUB 10/10 pages, PURSE, SKILL, LOOT, CARAV, Q5 12/12, SAVE byte-exact) |
| WS7 + props | AROUND THE VALLEY (3): 4 re-hosted mechanics + 8 new grounded props | **Merged, true** | `REHOSTS` in `valley_economy_binding.gd` (12 rows); `test_grounded_props` 54/54 (OPEN 8/8) |
| WS8 + ws8b dungeon | "Things live down there in the dark. Go armed." and the occupants bullets (3, HOLLOWBONE BARROW), "The barrow remembers too" (5) | **Merged, true** (ws8b merged in `91ffe98`: arrows and spells hit them, the barrow is saved, skeletons rise unless smashed or burnt, the spider drops and spits silk) | `test_ws8_dungeon_occupants` 11/11, `test_ws8_valley_dungeon_combat` 6/6, `test_ws8b_ranged_spells` 8/8, `test_ws8b_barrow_save` 11/11, `test_ws8b_species_hooks` 10/10 |
| WS9 performance | "It is still being finished and can run slowly." (3, Belorgard Hamlet) | **Kept**: WS9 round one is a headless census proxy (hamlet start view 6998 -> 881 estimated, still over 350 when scaled); only the windowed `perf_budget` frame can retire the line | `docs/slice/ws9/README.md` census table |

## The flow probe on the PC

The probe runs inside the exported game. Build first (or reuse a fresh `dist\windows` from the merged head):

```powershell
# 1. Build the release package from the merged head with release DLLs, smoke + flow probe, zip
powershell -ExecutionPolicy Bypass -File tools/release_pkg/build_windows_release.ps1 -Mode release -StrictReleaseDll -SmokeTest -FlowProbe -Zip

# 2. Or against an existing staged package: headless, then in a real Forward+ window
powershell -ExecutionPolicy Bypass -File tools/release_pkg/test_exported_exe_smoke.ps1 -StageDir dist\windows -FlowProbe
powershell -ExecutionPolicy Bypass -File tools/release_pkg/test_exported_exe_smoke.ps1 -StageDir dist\windows -FlowProbe -FlowProbeWindowed

# Options: -FlowProbeMaxErrors <n> (default 0), -FlowProbeTimeoutSeconds <s> (default 900; each step gets a third),
#          -FlowProbeSettleSeconds <s> (time standing in the valley before saving and after Continue; default 5)
# Run the probe by hand (prints the step lines; exit 0 = PASS):
.\dist\windows\RealmGDX.exe --headless -- --flow-probe --saves-root "$env:TEMP\fp_saves" --prefs-dir "$env:TEMP\fp_prefs"
```

Expected output (the part the probe adds; the first seven rows are unchanged):

```text
[5/5] Running exported-EXE flow probe (headless, timeout=900s, max ERROR lines=0)...
  REALM_FLOW_PROBE step=title status=PASS seconds=0.0 detail=title screen shown
  REALM_FLOW_PROBE step=new_journey status=PASS seconds=12.5 detail=settlement=<name> preset=<preset> seed=<seed>
  REALM_FLOW_PROBE step=valley_ready status=PASS seconds=5.x detail=New Journey -> Living Valley, stood 5.0 s
  REALM_FLOW_PROBE step=save status=PASS seconds=1.x detail=saved format=3 hash=0x...
  REALM_FLOW_PROBE step=return_to_title status=PASS seconds=1.x detail=back on the title screen
  REALM_FLOW_PROBE step=continue status=PASS seconds=13.x detail=Continue loads quick.rlmsav
  REALM_FLOW_PROBE step=valley_restored status=PASS seconds=5.x detail=Continue -> Living Valley, stood 5.0 s; chronicle hash same as saved: yes
  REALM_FLOW_PROBE step=final_title status=PASS seconds=1.x detail=back on the title screen
  REALM_FLOW_PROBE_RESULT PASS steps=8/8 failed_step=none
...
flow_probe          PASS       0   NN.NN  steps=8/8, errors=0 (max 0), fatal=0, warnings=W, log_lines=N, headless
====================================================================================================
EXPORTED_EXE_SMOKE_RESULT: PASS (8/8 checks passed, 0 failed)
```

(The seconds are from the Linux headless editor-template run of the same walk; "chronicle hash same as saved" may read
`no` once WS4's clock ticks between save and load, which does not fail the step.)

**Gates** (the `flow_probe` row fails if any is not met):
1. the process exits 0 within the timeout;
2. `REALM_FLOW_PROBE_RESULT PASS steps=8/8`;
3. **fatal = 0**: no line matching `SCRIPT ERROR`, `Parse Error`, `FATAL`, `CRASH`, `Assertion failed`,
   `Failed to load resource`, `Cannot load` (case-insensitive; the probe's own lines excluded);
4. **ERROR lines ≤ `-FlowProbeMaxErrors` (default 0)**: lines starting `ERROR:`, `SCRIPT ERROR:`, `USER ERROR:`,
   `USER SCRIPT ERROR:`, every repeat counted. On failure the script prints the 10 most frequent distinct ERROR lines
   with counts. Raise the threshold only with a written reason in the release notes.

If a probe step fails after WS1/WS2 change the menu or the valley API, the step names say where; the calls are in
`release_flow_probe.gd` `_step_*` (one function per step).

## Gates (this branch, Linux headless toolchain)

| Gate | Command | Result |
|---|---|---|
| Flow probe test | `bash tools/ci/run_godot_headless_ci.sh --only test_release_flow_probe --skip-python` | PASS 12/12 (47 s); the walk itself 8/8; 0 ERROR, 0 fatal, 0 WARNING lines in the whole run's output |
| release_pkg pytest | `python3 -I -B -m pytest -q tools/release_pkg/tests` | 20 passed (18 before + 2 new) |
| Flow probe through the real CLI hook | `godot --headless --path game --log-file <log> res://scenes/launcher.tscn -- --flow-probe --flow-probe-settle=5 --saves-root <dir> --prefs-dir <dir>` | exit 0; `REALM_FLOW_PROBE_RESULT PASS steps=8/8`; log: 0 ERROR, 0 fatal, 0 WARNING lines |
| `--check-boot` | `godot --headless --path game res://scenes/launcher.tscn -- --check-boot --saves-root <dir> --prefs-dir <dir>` | exit 0; `REALM_LAUNCHER_BOOT_CHECK PASS ... chronicle=ok realm_voxel=ok input=122/122 prefs=40 menu=ok slot=0 worlds={ "valley": true, "hamlet": true, "inn": true, "dungeon": true }` |
| Data tools CI | `bash tools/ci/data_tools_ci.sh` | **55/55 PASS** (first run 54/55: `fork_drift doc check` was stale because the new script raised the scanned count 1352 → 1353; fixed by refreshing `docs/FORK_DRIFT.md` as RULES.md requires) |
| Overhaul checks CI | `bash tools/ci/overhaul_checks_ci.sh` | exit 0 (report-only; the static road_vignettes findings are the base's, this lane changes no world) |
| Core headless list | `bash tools/ci/run_godot_headless_ci.sh` | **24/24 PASS** (5 Python + 19 Godot, incl. the new `test_release_flow_probe`). In the full run `test_release_readiness` was killed by the kernel for lack of memory (exit 137 at 552 s, 7 agents share 15 GB); rerun alone with `--only test_release_readiness`: **24/24 gates PASS**, exit 0, `RELEASE_SMOKE_DIGEST=97ebd933e54a03502e17403b98a8f2517d8c100e9e3be027b28e302da6cd221f` |
| Guide tests I edited (not in the core list) | `godot --headless --path game --script res://tests/wave10_codex_guide/test_wave10_codex_and_guide.gd`, same for `res://tests/wave8_hud_wiring/test_wave8_hud_perf_l10n.gd` | wave10 **28/28 PASS**, wave8 **32/32 PASS** |
| Lints | `input_lint --strict-raw`, `raw_rng_lint check`, `lint_player_singleton` | clean (inside the core list) |

Known failures: none on this branch. Note for the PC: in the CLI run above the New Journey step took 114 s on this
loaded 4-core box (12.5 s inside the unit test); `-FlowProbeTimeoutSeconds` defaults to 900 s for the whole walk.
Determinism: no golden digest was changed. `RELEASE_SMOKE_DIGEST` above is a run-twice identity value on Linux, not a
golden; I did not compare it with a Windows run.

## Frames owed

None from this lane: it changes no world, UI, rig or shader. The PC lead's WS11 half (one 12-shot after-sheet,
`OVERHAUL_REPORT.md`) is unchanged. What the PC lead must **run**: the flow probe commands above against the release
EXE built from the merged head, headless and `-FlowProbeWindowed`, and paste the `flow_probe` row and the
`EXPORTED_EXE_SMOKE_RESULT` line into `RELEASE_BUILD.md` §5 as the new verified record (gates S1, S2).
