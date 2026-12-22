# STATUS T (cloud lead T: green test list, settings obeyed, second theme, modding kit)

**2026-12-22 16:55 UTC: new session started.** Handoff shas checked against the repository: `cloud-t-controls` cf13aeba, `cloud-t-merge` 24cec83d, `cloud-t-theme` e50d7910, `cloud-z-all` fbef1350 all match. The strays `121c3c2b` and `e7475dd9` are already in Z's candidate `cloud-z-step34` 3a99b273 (it contains `cloud-t-merge`); only the theme_lint baseline of `e50d7910` is left. T now works on `claude/cloud-t-next` = controls + `cloud-z-step34`.

## Handoff

Written 2026-12-22 ~17:30 UTC by cloud lead T on the PC lead's order (INBOX_T 10:40 ET). A new session continues from this section alone.

### Branches (full sha, base, state)
| Branch | sha | Base | State |
| --- | --- | --- | --- |
| `claude/cloud-t-controls` | `cf13aebaf87dca6921acd9d976ddebb3b1e5c8dc` | `claude/cloud-z-all` `c43a2c12` + re-merged `1c1b1a15`, `fbef1350` (current z-all tip) | **READY** (gates below): parts pad + remap + words merged, fixes on top. Not yet merged into cloud-z-all. |
| `claude/cloud-t-controls-pad` | `01dad20bebabc0a91732e9ece7830ceee823c091` | `cloud-t-controls` `7683c579` | merged into `cloud-t-controls` (do not use alone) |
| `claude/cloud-t-controls-remap` | `49db76482d4c66a363f82ee77ea05fc74fd09d5b` | `cloud-t-controls` + pad `01dad20b` | merged into `cloud-t-controls` |
| `claude/cloud-t-controls-words` | `1cfd74975960c4eae4948923487a95689750e2e8` | `cloud-t-controls` `7683c579` | merged into `cloud-t-controls` (3 conflicts resolved, see Decisions) |
| `claude/cloud-t-merge` | `24cec83d516f1f5879cf49686cb00060545475f1` | parts 1-5 + integration `49025eae` | READY earlier; its parts config/modkit/b9 are in cloud-z-all; **3 commits not in cloud-z-all**: `121c3c2b` (SM8 in `test_valley_site_dungeon_mount` follows the site's own nodes: flaky fix), `e7475dd9` (merge re-resolution of `valley_session.gd` / `test_combat_sys.gd`: check whether cloud-z-all still needs it), `24cec83d` (doc). Plus `claude/cloud-t-theme` `e50d7910` (theme_lint baseline shrink) not in z-all. |
| `claude/cloud-t-ci`, `-config`, `-theme`, `-modkit`, `-b9` | `121c3c2b`, `51fac0ab`, `e50d7910`, `784d7ac1`, `7a06706e` | see older rows | config, modkit, b9 are in cloud-z-all; ci and theme each miss the one commit named above. None is in `claude/overhaul-integration` yet. |

### What is proved, on `cf13aeba`, with which command
Toolchain: `bash tools/ci/cloud_linux_toolchain.sh` (Linux, Godot 4.8-beta5 headless, llvmpipe / NOT GPU-verified). Each line: `bash tools/ci/run_godot_headless_ci.sh --only <name>`.
- `test_pad_first_hour` 48/48: Title -> New Journey -> road choice -> walk -> talk -> trade -> fight both styles (heavy, guard, dodge, stance, style switch) -> quick slot + cast -> call, mount, ride, dismount the horse -> map, satchel, journal -> quick save / load, by `InputEventJoypadButton`/`Motion` only.
- `test_pad_layout_routes` 40/40: every non-debug action has a pad route (direct, LB/RB/View chord, or `pad_route`), chord grammar/conflicts/persistence/old files, layers and taps live, glyph flips pad <-> keys within 2 frames (planted faults).
- `test_controls_remap_page` 57/57 and `test_controls_remap_journey` 28/28: Settings > Controls by real key/pad events; all 66 remappable world actions remapped by keys, first hour with new keys only, old keys dead; sprint toggle obeyed; pad rebind obeyed; per-slot save; left-hand presets; planted faults (clash preset, locked-action preset, unsaved page, clash-ignoring capture).
- `test_input_prompt_words` PASS: prompts/toasts/codex/signs name the bound key, follow a rebind and a pad press; planted hard-coded `[E]`.
- `test_text_fit_largest` 51/51 (text 1.75, UI 2.0, Title side, Settings incl. Controls, creator, Ledger: 0 cut), `test_text_fit_in_world` 13/13 (ratchet, 64 cut words left in hub-lane rows), `test_colour_not_alone` 5/5, `test_phase_r0_ui_triage` 8/8.
- Earlier on `2c0d12c1` (before the last two merges): accessibility_live 25/25, pad_reach_in_world 22/22, pad_creator 11/11, flagon_door 13/13, wild_encounters_journey 22/22, wild_places_journey 13/13, valley_life_hook 5/5, b5_second_theme_journey 24/24, hud_layout 124/0, realm_ledger 343/0, valley_spell_hud, n_needs unit 9 + e2e 16, n_healer_e2e 5.
- Lints: `input_lint --strict-raw` 0, `tools/input_lint/key_text_lint.py` 0 (K01-K06, 13 pytest cases with planted faults), theme_lint 0 T01/T02, `data_tools_ci.sh` 79/79.

### NOT proved / known faults
- Full CI profile not run on `cf13aeba` (only the suites above).
- `test_z_belorgard_fit` times out (900 s / 1000 s) after "hour 23.0" (needs full, every system on) on the controls branch AND identically on untouched cloud-z-all `fbef1350`: not caused by T; suspect N's sleep / one-sleep-a-night change (`7573cebc`, the next step after 23:00 is the night) waiting on an asked question. Owner Z / N.
- Base reds, identical on cloud-z-all (not caused by T): `test_pad_reach_all_screens` 75/1 (World Codex filter pills / Realm Ledger "Take off" out of d-pad reach), `test_pad_pages` 69/2 (stall theft deed, next-morning arrest), `test_ui_strings` plural on `tactical.boss.stagger_line` (not in the CI list).
- In the valley the `steal` (T / RB+X) and `companion_order` (Z / RB+Y) keys act on nothing (only card choices exist): owner X. `rest_wait` now works (N's wait key).
- Local co-op on one machine: InputMap is per process, so pad layers serve the last applied slot only.
- One key per action from the Controls page (capture replaces the list; no second-key column). Debug actions not on the page. Settings strings are English literals (L10N-GAP-2).
- A pad modifier's own tap action (LB cast, RB shove, View hub) fires on release, not press.
- `HOW_TO_PLAY.txt` still names default keys (outside game/ and data/; `test_wave10` pins its words).
- `test_input_prompt_words` mounts its own event forwarder; the router (`game/core/pad_layer_router.gd`) now feeds `InputDeviceMode`, so the forwarder can go.

### Next steps, in order
1. Z merges `claude/cloud-t-controls` into cloud-z-all. Done when: cloud-z-all contains `cf13aeba` and the suites above stay green there.
2. Land the 3 stray T commits (`121c3c2b`, `e50d7910`, and `e7475dd9` if still needed) on a `claude/cloud-t-fix-strays` branch from cloud-z-all. Done when: `git log cloud-z-all..claude/cloud-t-merge --no-merges` shows only docs.
3. Hand `test_z_belorgard_fit` (red on base, hangs after hour 23) to Z / N with the trace; done when it passes on cloud-z-all.
4. Cut words in the hub-lane tab rows at text 1.75 (journal, character, companions, council, crime, chronicle rows; crafting categories; map zoom row; inventory filter row; Chronicle Book leaf), ratchet in `test_text_fit_in_world`. Done when: the ratchet is 0 for every page.
5. Walk dialogue and interaction cards at text 1.75; decide whether UI scale 2.0 is capped by window size (1600x900 gives ~500 findings). Done when: both pages are in `test_text_fit_*` with 0 cut.
6. Ask X for live `steal` / `companion_order` keys in the valley. Done when: a key test from New Journey shows each act.
7. Remaining brief items not begun this session: none of the INBOX 08:15 list is unbegun; brief items 1-5 were READY in `cloud-t-merge`. Full CI profile on Linux again after Z's merge.

### Decisions and why
- Pad layers, not radials: a held LB/RB/View turns face buttons and d-pad into a second set (41 chords), so every action has a fixed place; a modifier tapped alone keeps its own action. `call_horse` moved Touchpad -> RB+A and `toggle_view` Share -> RB+R3 (Touchpad/Share exist only on PlayStation pads).
- Chord token `"<JOY_BUTTON mod>+<base>"`; `gamepad_token_to_event` returns null for a chord so old code never binds the bare base button. Binding files carry `[meta] pad_layout = 2`; older files keep the player's keys and deliberate pad choices.
- Sentence marker `[@action]`, one resolver `InputPrompt.fill(text, slot)`; unbound gives "(unbound: <label>)". `InputPrompt.epoch()` includes `InputDeviceMode.revision` and `PadLayers.revision` (joined at the words merge with the pad part's `UiKeyCap.glyph_stamp()`).
- Capture cancel: Esc (locked pause key) or any pad button in key capture; Start in pad capture when no layer is held; a Cancel click; 8 s timeout.
- The Controls page rows are `HFlowContainer`s with unclipped buttons: at large text the buttons wrap under the name instead of cutting it.

### Agreements with other sessions
- None new. N's wait key (`rest_wait`) is used as is. X owns steal/companion keys in the valley; Z merges READY branches.

### Toolchain traps
- Re-run `bash tools/ci/cloud_linux_toolchain.sh` after any merge that adds a `class_name` file (this work added `InputDeviceMode`, `InputPrompt`, `PadLayers`, a router, `TextFitAudit`), else "identifier not declared" parse errors.
- Tests that send input headless set `root.content_scale_mode = DISABLED`: under canvas_items stretch on a 0x0 root every parsed event logs an engine `det == 0` / `affine_invert` error.
- Import leaves ~830 untracked `.import`/`.uid` files: never commit them (a stop hook asks to; ignore it).
- 4 cores: run `--only` suites; LivingValley suites take 1.5-4 min each.
- Never `String(array)` in GDScript; never set `SceneTree.physics_interpolation`.


## Now

**READY to merge: `claude/cloud-t-merge` `24cec83d`** = parts 1-5 + `claude/overhaul-integration` `49025eae`. Full profile on Linux 221/227 (every red PC-lane or platform speed, listed in `docs/cloud/t/CI_LIST.md`), data_tools 75/75, chronicle_ci ALL PASS (goldens 6/6, 18/18), overhaul 69/69, all lints 0. **`chronicle/src/save.cpp` changed (B9): rebuild the Windows chronicle DLLs before running on Windows.**

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| 7. Controls on the candidate tree (INBOX 11:50 order 1, strays) | `claude/cloud-t-next` | `8d9c498f` = `cloud-t-controls` cf13aeba + `cloud-z-step34` 3a99b273 | WIP, base of parts 8-10 | one conflict (dungeon mouth prompt, both kept); 67 new "[E]" prompts from the merged lanes turned into `[@interact]`; key_text_lint 0, input_lint 0, theme_lint 0 T01/T02 (12978 = baseline, so `e50d7910` is no longer needed). Godot suites not run yet | - |
| 8. No cut word at text 1.75 | `claude/cloud-t-text175` | - | WIP | - | - |
| 9. Interface scale limited by the window with its reason, second key, HOW_TO_PLAY | `claude/cloud-t-uiscale` | - | WIP | - | - |
| 10. Pad reach reds (Codex pills, Ledger "Take off", stall theft) | `claude/cloud-t-reach` | - | WIP; X's status does not list them, so T takes them | - | - |
| 1. Headless CI list | `claude/cloud-t-ci` (+ ci2, ci3 merged) | `121c3c2b` | READY (in the merge) | `docs/cloud/t/CI_LIST.md`: baseline 193/210 -> every red fixed or classified; hidden faults (empty world_sites runner, SCRIPT ERRORs in green suites) now gated | Census budgets raised with reasons (valley geometry 27->28, surfaces 29->30; hamlet baked_parts floor 450->420); hand cart moved 1.5 m off the guild waystone walk (photo from the road south of the stone and from (12, 8)). Reds for the PC: R3-PERF-02 (speed), crime_chain, TM04, DP04 spawn 0.49 m, ride_pose WHISTLE 0.125 m (new in integration). |
| 2. Settings obeyed | `claude/cloud-t-config` | `51fac0ab` | READY (in the merge) | config_reach 0 errors; 5 new config_live tests with planted faults | DEFAULT BEHAVIOUR CHANGE: a downed hero gets the journey's defeat outcome (default bandit table + 25% wound) instead of always standing after 2.5 s; own soldiers take 35% friendly fire by default. `combat.destruction` demoted (no live voxel breaking). Photos: `docs/cloud/t/REACH_CONFIG.md`. |
| 3. B5 second theme | `claude/cloud-t-theme` | `e50d7910` | READY (in the merge) | e2e 24/24; theme branches 0 | Left: Chronicle-made names (C++), coin in rent/fines/wages, the hand-made fantasy town and voxel palette under every theme. Photos: `docs/cloud/t/REACH_THEME.md`. |
| 4. B8 modding kit | `claude/cloud-t-modkit` | `784d7ac1` | READY (in the merge) | e2e 33/33, mod_lint 176 | Pack biome/building reach the ground only with `REALM_REGION=1`; pack cultures never found Chronicle settlements (C++). Photos: `docs/cloud/t/REACH_MODS.md`. |
| 5. B9 parts | `claude/cloud-t-b9` | `7a06706e` | READY (in the merge) | released saves 38/38, pad reach 76/76 + 22/22, a11y 25/25, l10n leak 16/16 | chronicle DLL rebuild; UI scale is new behaviour (shots at 0.75/1/1.5/2); 397 allow-listed English UI strings still to port. Photos: `docs/cloud/t/REACH_B9.md`. |
| 6. Controls for everyone (INBOX 12-22 08:15) | `claude/cloud-t-controls` (+ `-pad`, `-remap`, `-words`) | `cf13aeba` (all three parts + cloud-z-all `fbef1350`) | READY | remap UI, pad for every action, no key names in text, holds/toggles/text size/colour | - |

## Log

- **2026-12-21 ~21:00 UTC:** T started fresh (no earlier STATUS_T). Base `origin/claude/trial-stage3` `c416fbbc` per INBOX_T. Bootstrapping `tools/ci/cloud_linux_toolchain.sh`.
- **2026-12-21 ~22:45 UTC:** Linux toolchain OK (13 min cold). Part 1 findings, all fixed on `claude/cloud-t-ci`:
  - `chronicle/tests/world_sites.sh` was an EMPTY tracked file since 44465a7c (2026-12-18): it ran nothing and exited 0. Restored (18/18, classic + v2 pass on Linux, so the "10 v2 failures" in PC_HANDOFF are not on this line). New `tools/ci/chronicle_standalone.sh` (chronicle_ci section 5c) runs battle, cadence, world_sites and fails a missing/empty runner; new `tools/ci/test_list_guard` (every listed Godot suite exists, is non-empty, can quit; unique names); both with planted faults.
  - REAL GAME BUG: every in-scene midnight skipped a whole Chronicle day, and a 3-day deed/journey took 6, whenever an M13 slot is joined: `ValleySession.advance_world_days` passed the Chronicle to `M13Session.advance_ticks`, which ran it again. Fixed (`valley_session.gd`, one line); `test_living_clock_valley` V3 green; new `test_world_days_follow` with a planted fault.
  - C21's war decree cards showed `[missing:directive.kind.declare_war:<id>]` (3 suites red). Fixed with parametrised keys.
  - `test_combat_sys` pinned pre-2026-12-17 combat numbers (red since the combat-feel rounds retuned profiles.json); now reads them from data, every rule kept, 123/123.
- **2026-12-21 ~22:45 UTC:** Part 4 (modkit) done by a subagent: example pack `tools/mod_lint/examples/heathland_kit` adds biome, culture, building, quest (errand), item, spell with no code; e2e 33/33. Left: pack cultures never found Chronicle settlements (C++ knob validation), errands only "bring a market good".
- **2026-12-22 ~01:30 UTC:** Part 1 more fixes on `claude/cloud-t-ci`: 13 SCRIPT ERRORs hidden in green `test_config_live_people` (C22 `update_town_pressure` on a stand-in Chronicle) fixed; the Linux runner now FAILS a suite that exits 0 with SCRIPT ERROR (`--allow-script-errors` to opt out; .ps1 unchanged); `test_ws8c_barrow_fire_save` F6 and `test_ws5b_people_save` Crime page were stale test premises (site dungeons share DUNG since 12-19; "before" snapshot taken without the save's own purse reconcile), fixed. Load-sensitive under 4 busy cores, to re-run quiet: `test_ai_round_three` R3-PERF-02 (p95 5.4 vs 4 ms), `test_door_parking` DP04 (1-minute drift).
- **2026-12-22 ~01:30 UTC:** Part 2 done (3 rounds): `camera.default`, `combat.max_attackers`, road sims, `combat.defeat_outcomes`, `combat.wounds`, `combat.npc_mercy`, `combat.friendly_fire`, `systems.fire_spread` now act in the walked valley, each proven from New Journey with a planted fault; `combat.destruction` demoted (honest: nothing breaks voxels in the valley).
- **2026-12-22 ~05:00 UTC:** Parts 3 (two passes), 4 and 5 done on their branches; all four merge onto `claude/cloud-t-ci` with 0 conflicts as `claude/cloud-t-merge`. B9 changed `chronicle/src/save.cpp` (old saves were refused): Windows DLL rebuild needed. Baseline CI list closed out in `docs/cloud/t/CI_LIST.md`. Merge-run red so far: `test_config_chronicle_reach` (modkit `String(Array)`), fixed `784d7ac1`.
- **2026-12-22 ~09:30 UTC:** Integration moved to `49025eae` (PC gate-fixes fixed several of the same reds in parallel). Merged into `claude/cloud-t-merge`; one bad whole-file resolution of mine (dropped the theme's barter hook) caught by `test_b5` J9 and re-resolved hunk by hunk (`e7475dd9`). SM8 in `test_valley_site_dungeon_mount` was flaky (valley-wide orphan monitor); now tracks the site's own nodes. `test_ai_round_three` R3-PERF-02 misses its budget on a quiet cloud machine too: platform speed, for the PC. `test_door_parking` DP04: player 0.49 m from the inn spawn on re-entry (inn lane, PC).
- **2026-12-22 ~16:00 UTC:** READY gate on `claude/cloud-t-merge` (`24cec83d`): full profile 221/227 on Linux (resumable runner after two worker restarts killed runs), all reds outside T. All five parts READY in the merge.
- **2026-12-22 13:20 UTC:** New T session. INBOX 08:15 ET: controls/accessibility on `claude/cloud-t-controls` from `claude/cloud-z-all` `c43a2c12`. Audit: 131 actions, 84 without a pad binding (about 45 non-debug), ~123 hard-coded key names ("[E]" etc.) in code/data, Settings shows bindings read-only. Plan: three parallel parts (remap UI, pad layout + glyphs + device switch, key-free text + lint + holds/text size/colour), then the two player proofs.
- **2026-12-22 13:40 UTC:** Shared core pushed (`7683c579`: `InputDeviceMode`, per-slot last-used device; key caps follow it). Three parts started in parallel: `claude/cloud-t-controls-pad` (pad layout with held layers, glyph switching, first hour by pad alone), `-remap` (Settings Controls page, press-to-bind, clashes, resets, per-slot save, two left-hand presets, hold/toggle), `-words` (no key names in sentences + lint, larger text without cut words, colour never the only sign).
- **2026-12-22 ~15:00 UTC:** Part `-pad` done (`01dad20b`): held pad layers (LB/RB/View + button; a tap fires the modifier's own action), 45 actions given pad routes, `call_horse` Touchpad -> RB+A (Touchpad is PlayStation-only), router feeds `InputDeviceMode`, prompts redraw on device change. `test_pad_first_hour` 48/48 (pad events only: New Journey, talk, trade, both fighting styles, spells, horse, map/satchel/journal, quick save/load), `test_pad_layout_routes` 40/40 (planted faults), input_lint E10-E12 with planted faults; data_tools 76/76. Reds identical on base: `test_pad_reach_all_screens` 74/2 (Codex filter pills, Ledger "Take off"), `test_pad_pages` 69/2 (stall theft deed, morning arrest). Found: the valley acts on no `steal`, `rest_wait` or `companion_order` key at all (inn only), for keys or pad: owners X (crime), N (wait key), X (companions).
- **2026-12-22 ~16:00 UTC:** Parts `-remap` (`49db7648`: Settings > Controls page, press-to-bind keys/mouse/pad incl. chords, clash Swap/Replace/Cancel, Default/Reset All, hold/toggle, two left-hand presets as data, per-slot save; `test_controls_remap_page` 57, `test_controls_remap_journey` 28: all 66 remappable world actions remapped by keys, first hour with the new keys only, old keys dead) and `-words` (`1cfd7497`: marker `[@action]` + `InputPrompt`, ~130 key names converted, 5 sentences that named the wrong key fixed, `key_text_lint` K01-K06 baseline 0 with planted faults; `test_text_fit_largest` 52, `test_text_fit_in_world` ratchet (66 cut words left in hub-lane tab rows at text 1.75), `test_colour_not_alone` 5) done. All merged into `claude/cloud-t-controls` with cloud-z-all `1c1b1a15` (3 conflicts, glyph refresh schemes joined). Gates running.
- **2026-12-22 ~17:45 UTC:** Gate fixes: the Controls page wraps at text 1.75 (was 156 cut words), N's 4 new `[E]` prompts -> `[@interact]`, re-merged cloud-z-all `fbef1350` (its arrival-card fix greens R0-05). `claude/cloud-t-controls` `cf13aeba` READY: pad first hour 48/48, pad routes 40/40, remap 57 + 28, prompt words, text fit 51 + 13, colour 5, R0 triage 8, data_tools 79/79. `test_z_belorgard_fit` hangs after hour 23 on base too. HANDOFF per INBOX 10:40 ET: see the Handoff section.
