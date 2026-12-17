# RealmGDX — Master Continuity Handoff for Lead Claude Code Session

**Written:** 2026-12-16 (after integrating all 13 finished PC + Cloud A/B lanes onto `claude/overhaul-integration`, passing 107/107 core Godot suites + 55/55 `data_tools_ci` + 8/8 exported-EXE release smoke/flow-probe, and preserving the 2 active WIP PC worktrees untouched).

**Audience:** A brand-new local Claude Code session/account on Aaron's Windows PC starting with **zero prior conversation context**, taking over as **lead designer & architect** of **REALM: Living World (`RealmGDX`)**, working locally and subagentically at full capacity to finish all remaining in-progress work, visual/GPU verification, and production polish through final ship-gate merge to `main`.

---

## 1. Mission & Owner Direction

**What RealmGDX is:** A 1:1 living-world voxel RPG built on **stock Godot 4.8-beta5 (Forward+ / Vulkan)** using GDScript plus two native Windows x86_64 C++ GDExtensions (`realm_voxel` + `chronicle`), aiming for **Barony-grade crisp voxel craft** (`1 voxel = 1/16 m`) combined with **Dwarf Fortress / Bannerlord simulation depth** (a persistent Chronicle, deeds -> rumours -> crime -> guards -> prices -> voxel world changes, living NPC schedules, elemental MatterSim fire/water/storm with cause attribution, character creator, orientation questline, and mounted travel).

**Owner's tone & visual bar (binding on every design choice):**
- *"Whimsical, but never cartoony. Serious and dark fantasy in some places, beautiful and regal in others, like a true immersive RPG."*
- Reference for soul and density: the hand-built voxel hamlet and Sunken Flagon inn (`docs/visual-audit/baseline/extra/x77_scene_hamlet.png`, `x77_scene_inn.png`) and `docs/UI_STYLE.md` + `docs/STYLE_RULES.md`.
- **Hard visual rule (`docs/CLAUDE_VISUAL_AUDIT_BRIEF.md`):** *"No UI, rig, weapon, shader, lighting, or world change may ever be merged or packaged on headless tests alone."* Every rendered change MUST be captured on the real GPU in a Forward+ window and visually inspected by opening the saved PNGs before trusting any subagent report.

**Owner's Playtest #1 verdict (`f82d09c`, 2026-12-16):**
- Verdict: *"pretty incredible ... seemed really solid."*
- Problems flagged and now actively targeted in the **Production Phase** (`C:\Users\Aaron\AppData\Local\Temp\realm_claude\briefs\PRODUCTION_PLAN.md`):
  1. **Combat feel & animations:** melee, bow, and staff felt flat -> weighty animations, hit-stop, camera kick, VFX, audio, parry/poise/riposte rhythm, and fun encounter tuning.
  2. **Load & transition hitches:** world load and tavern door hitches (and UI stacking caused by hitches) -> Flagon door now ~0.4–0.55 s via `WorldParking`; warm Continue & 1% lows >= 60 fps still need closing out.
  3. **Square declutter & HUD polish:** remove waypost from inn & crossroads center (done in P1), zero HUD overlap at both 16:9 and ultrawide 21:9 / 2000x840 (done in P4), player-word prompts, Bannerlord-style character creator (P5 + `b-classes`), and an 8-step orientation questline ("The Road In") culminating in earning/buying a horse ("Bramble" at Harrow's Stable).
- **Autonomy:** You are the lead. Make engineering and design decisions directly (record one-line decisions in the track README/spec), work continuously with parallel subagents in isolated worktrees, and do not stop to ask mid-flight unless truly blocked by an external constraint or destructive policy boundary.

---

## 2. Machine, Toolchain & Continuity Files

| Resource | Exact Path |
| --- | --- |
| Main repo checkout | `C:\Users\Aaron\Documents\GitHub\RealmGDX` (currently on `claude/overhaul-integration`) |
| GitHub remote | `LeviticusFigglebottom/RealmGDX` (private repo); `main` is at `6fac1e0` |
| Godot 4.8-beta5 console | `C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe` |
| GPU & Display | AMD Radeon RX 9070 XT (Vulkan Forward+), 3440x1440 monitor |
| Export templates | `%APPDATA%\Godot\export_templates\4.8.beta5\windows_release_x86_64.exe` (installed) |
| Release GDExtension DLLs | `game/bin/{chronicle,realm_voxel}.windows.template_release.x86_64.dll` (up to date; 0 C++ edits since `6fac1e0`) |
| Subagent worktrees root | `C:\Users\Aaron\AppData\Local\Temp\realm_claude\` |
| Shared agent brief | `C:\Users\Aaron\AppData\Local\Temp\realm_claude\TRACK_BRIEF.md` |
| Production phase plan | `C:\Users\Aaron\AppData\Local\Temp\realm_claude\briefs\PRODUCTION_PLAN.md` |
| Vertical slice plan | `C:\Users\Aaron\AppData\Local\Temp\realm_claude\briefs\VERTICAL_SLICE_PLAN.md` |
| Lead merge helper | `C:\Users\Aaron\AppData\Local\Temp\realm_claude\tools\lead_merge.sh` |
| GPU render mutex | `mkdir /c/Users/Aaron/AppData/Local/Temp/realm_claude/render.lock` (single windowed Godot at a time) |
| Prior Claude session memory | `C:\Users\Aaron\.claude\projects\C--Users-Aaron\memory\realm-gdx-{overhaul-state,playtest-1-feedback,project}.md` |
| Prior Claude transcript | `C:\Users\Aaron\.claude\projects\C--Users-Aaron\81a3864f-b313-48ef-9b43-331bb883bc37.jsonl` (stopped 2026-12-16 11:03 UTC at `88af99f`) |
| Cloud A/B mailboxes | Git branch `origin/claude/cloud-hub`: `docs/cloud/{INBOX.md,STATUS.md,INBOX_B.md,STATUS_B.md,PRODUCTION_PLAN.md}` |
| Latest built Windows EXE | `C:\Users\Aaron\Documents\GitHub\RealmGDX\dist\windows\RealmGDX.exe` (+ `PLAY_REALMGDX.bat`, `dist\RealmGDX-windows-x86_64.zip`) |

---

## 3. Exact Current Git & Build State (Verified 2026-12-16)

### Already Merged & Certified on `claude/overhaul-integration` (HEAD `73e4bd01` + this doc commit)
Base `88af99f` (all Phase 0–2 overhaul tracks + WS1–WS10 + `prod-mount` + `ws9b` + P3 r1 `c2da58a` + P5 r1 `8633943`) PLUS **all 13 finished PC & Cloud A/B lanes** cleanly merged and verified:

| # | Branch | Merge Commit | What Landed |
| --- | --- | --- | --- |
| 1 | `claude/prod-perf` (`82f2e11`) | `1ff61562` | P1 valley/inn parking (`WorldParking`), Flagon door 16.7 s -> 0.4–0.55 s, `LoadingVeil` card, square declutter & waypost moved to east highroad verge |
| 2 | `claude/prod-combat-anim` (`e00fa59`) | `a59556fd` | P2 weighty 3P melee/bow/staff animations, `RigActor` `anim_event` hooks, `test_anim_events` (11/11) |
| 3 | `origin/claude/prod-ui` (`70e6ef7`) | `a3c7e427` | P4 single `HudLayout` authority (16:9 + 21:9/2000x840 zero overlap), `UiKeyCap`, per-scene F1 `ControlsHelp`, `SettingsWindow`, poise groove & stamina pulse |
| 4 | `origin/claude/cloud-prod-quest` (`d68d22a`) | `0c317fa5` | 8-step orientation questline `"The Road In"`, bound to real Bramble mount & creator discipline flavour |
| 5 | `origin/claude/cloud-b-classes` (`c530229`) | `17f65de3` | Real Bannerlord lifepath & discipline data/effects (`lifepaths.json`, `disciplines.json`, `kit.json`, `CreatorRules`, `test_creator_rules` 156/156, `test_creator_journey` 28/28) |
| 6 | `origin/claude/cloud-talk-face` (`1cdc826`) | `ebda077f` | Valley & hamlet residents pause and turn to face player during dialogue + WS3 docs sync |
| 7 | `origin/claude/cloud-b-review` (`59e5629`) | `171f6b9d` | 6 slice regression fixes (loot/spells after rebuild, spell refusal text, props travel, Companions freed lambdas) |
| 8 | `origin/claude/cloud-b-integ-fix` (`8a908ce`) | `bbad8dcf` | `test_valley_life` LIFE-14/17 count sync |
| 9 | `origin/claude/cloud-tm09` (`f98fe16`) | `48b8c246` | Lockstep inn collision determinism & `test_core_init_counts` |
| 10 | `origin/claude/cloud-b-combat-sys` (`e0ee60e`) | `147cbbe3` | 60 Hz deterministic combat systems (`CombatSys`: parry windows, poise/stagger, stamina rhythm, combo data, telegraphs, AI answers) |
| 11 | `origin/claude/cloud-ws6b` (`49890c2`) | `3b81a8f7` | `CraftCellPatch.hide_site`/`restore_site`, barrow Will cost, `cast_touch` on Caps Lock, `ValleySpellHud`, `MatterWatch` move tracking |
| 12 | `origin/claude/cloud-b-load` (`b51347c`) | `73d745c6` | Fine load phases, threaded terrain grid, worker far-ring colors, export-safe cache keys (`LoadTrace`) |
| 13 | `origin/claude/cloud-b-pad` (`845e335`) | `46d5b288` | Gamepad/keyboard reachability across all valley & creator pages (`test_pad_pages` 73/73, `test_pad_creator`), canonical **127** action count synced everywhere |
| — | Mechanical integration seam fixes | `867fa390`, `73e4bd01` | Mapped 3 `b-load` probes in `docs/SAVES.md` (393/393), restored `Waystones` in `test_release_pkg.py`, fixed Godot 4.8 `String(Array)` in `test_creator_journey.gd`, wired `prod-perf` door parking <-> `prod-quest` `OrientationInteriorCard`/`ValleyOrientation` (`OQ01`–`OQ15` 16/16), updated `test_inn_purse.gd` for `b-classes` `ItemModel` kit upgrade (`IP01`–`IP10` 10/10) |

### Verified Gate Baseline at `73e4bd01` (All Strictly Headless on Windows Godot 4.8-beta5)
- **Core Godot CI (`tools/ci/run_godot_headless_ci.ps1 -Profile core`):** **107/107 PASS** (0 failures, 0 script errors, 0 orphans).
- **Python Hygiene (5/5 PASS):** `input_lint --strict-raw` (127 actions, 0 raw keys across 806 files), `raw_rng_lint check` (0/0), `mouse_capture_lint check` (0/0), `shortcut_clash_lint check` (0/0), `verify_release_readiness --strict` (6/6 PASS).
- **Data Tools CI (`bash tools/ci/data_tools_ci.sh`):** **55/55 PASS** (`datalint` 267 files 0 errors/warnings, `doccounts` 91/91 fresh, `fork_drift` fresh, `save_audit` 393/393 mapped, `ai_budget` 0 errors, `release_pkg` 20/20).
- **Overhaul Checks CI (`bash tools/ci/overhaul_checks_ci.sh`):** **67/67 pytest PASS**; `rig_scale` PASS (0), `road_vignettes` PASS (0/6 fail, max 52 m, 28 vignettes); static `ui_layout` flags 1 expected full-rect (`game/ui/loading_veil.gd:70` — see TODO #5).
- **Windows `--export-release` Standalone Build (`dist/windows/RealmGDX.exe`, 98.8 MB + `dist/RealmGDX-windows-x86_64.zip`, 82.94 MB):** **8/8 exported-EXE smoke PASS** (`276/276` SHA-256 manifest, `exe_check_boot` 127/127 actions & 4/4 worlds, all 4 scenes 0 fatal errors, **`flow_probe` 8/8 PASS with 0 ERROR lines**, `new_journey` 12.9 s, `continue` 14.6 s, bit-exact Chronicle save/Continue hash).

### Preserved Active WIP Worktrees (DO NOT LOSE — Unmerged Round-2 Local Work!)
1. **`C:\Users\Aaron\AppData\Local\Temp\realm_claude\realm-prod-combat-feel`** (branch `claude/prod-combat-feel` @ `ac0e92c` + **uncommitted edits** in `data/combat/encounter_tuning.json`, `game/combat/feel/encounter_tuning.gd`, `game/combat/feel/tests/test_combat_impact_feel.gd`, `game/world/dungeons/dungeon_bestiary.gd`):
   - Round-1 was merged at `c2da58a`; this worktree holds in-progress Round-2 tuning (caught mid-swing, goblin pack, heavy burst, ground dust ring).
2. **`C:\Users\Aaron\AppData\Local\Temp\realm_claude\realm-prod-creator`** (branch `claude/prod-creator` @ `8633943` + **uncommitted edits** across 10 files: `hero_builder.gd`, `hero_look.gd`, `hero_preview.gd`, `test_character_creator.gd`, `test_hero_look.gd`, `capture_heroes.gd`, `living_valley.gd`, `inn_bubble.gd`, `hamlet_demo.gd`, `procedural_dungeon_host.gd`):
   - Round-1 was merged at `8633943`; this worktree holds in-progress Round-2 face readability (dark-skin contrast, feminine silhouette distinction) and cross-scene voice/discipline hooks.
3. **`C:\Users\Aaron\AppData\Local\Temp\realm_ag\wave_m4_valley\m4_valley`** (branch `m4/living-valley` @ `eef402bc`):
   - Preserve untouched per standing rule.
4. **Ignore `origin/claude/cloud-b-ws6b`** (stale alias; the live finished branch `origin/claude/cloud-ws6b` `49890c2` is already merged).

---

## 4. Exact Remaining Work Queue (Prioritized End-to-End to Production Vertical Slice Ship)

Work through these with parallel subagents in isolated worktrees under `C:\Users\Aaron\AppData\Local\Temp\realm_claude\`, using `render.lock` for single-writer windowed GPU captures and inspecting every single captured PNG yourself before merging!

### Tier 1 — Finish In-Progress PC Round-2 Lanes & Cross-Lane Wire-Ups
1. **Finish P3 `combat-feel` Round-2 (`realm-prod-combat-feel`):**
   - Inspect uncommitted WIP in `realm-prod-combat-feel`, commit WIP, merge latest `claude/overhaul-integration` (bringing in P2 `prod-combat-anim`'s `anim_event` hooks + Cloud B's `b-combat-sys` `CombatSys` + P4 `prod-ui`'s poise/stamina HUD).
   - Wire `actor.notify_contact(...)` beside `combat_feel.on_player_hit` in `living_valley.gd:action_perform_melee_swing` (per `docs/prod/combat-feel/README.md:44`), reconcile `CombatFeelHooks` with `CombatSys`, check the `prod-quest` finding (`dummy_timber` collider from +Z blocking melee sweep in `docs/slice/prod-quest/README.md:106-109`), capture real-game 30 fps frame strips, verify `fight_log.gd` tuning table, and merge.
2. **Finish P5 `creator` Round-2 (`realm-prod-creator`):**
   - Inspect uncommitted WIP in `realm-prod-creator`, commit WIP, merge latest `claude/overhaul-integration` (bringing in Cloud B's real `b-classes` lifepath/discipline/kit data AND P4's shared `UiWindow`/`UiArt`/`UiKeyCap` kit).
   - Finish dark-skin face readability, feminine/masculine silhouette pass, discipline carry-over into the Sunken Flagon inn (`docs/prod/creator/README.md:133`), and voice bark hookup; re-capture live valley/inn/hamlet/dungeon character frames (`b_valley_*` post-fix) and merge.
3. **Finish P2 `combat-anim` Remaining Items (`realm-prod-combat-anim` -> rebase/merge integration):**
   - Complete first-person view-model animation parity (`docs/prod/combat-anim/README.md:138`).
   - Implement proper riding animation polish requested by `prod-mount` (`docs/slice/prod-mount/README.md:185-189`): real `ride` pose in `rig_style_defaults.gd` (replaces `sit` override so mounted riders stop claiming nearby benches), hands on reins, stirrup contact, trot posting, two-point gallop seat, mount/dismount clips, and whistle gesture.
   - Capture 30 fps real-game frame strips (1P + 3P melee/bow/staff + riding) and inspect every strip.
4. **Finish P4 `ui` Integration Polish (`realm-prod-ui` -> rebase/merge integration):**
   - Wire `ValleySpellHud` (now merged from `ws6b`!) into `HudLayout.place(self, HudLayout.SPELL, ...)` so it obeys the single HUD layout authority at 16:9 and 21:9 (`docs/prod/ui/README.md:108-110`).
   - Replace literal `"[E]"` in `game/scenes/valley/valley_mounts.gd` prompts with `UiKeyCap` bound-key text (`docs/slice/prod-mount/README.md:198`).
   - Add stamina-refuse vignette if appropriate, and decide on `Label3D` `no_depth_test` bark occlusion (`docs/prod/ui/README.md:111-116`).
5. **Apply Pending Input & Static-Gate Fixes:**
   - **Pending `INBOX_B 12:40` input decision (NOT YET APPLIED despite `46d5b288`'s commit message!):** `data/input/actions.json` currently still has `call_horse` on `KEY_BACKSLASH` and `debug_toggle_hints` on `KEY_H`. Move `call_horse` default to **`KEY_H`** (keep `JOY_BUTTON_TOUCHPAD`), move `debug_toggle_hints` off `H` to **`Ctrl+F1`** behind `--dev-shortcuts` in debug builds, update `test_input_and_prefs_wiring.gd` / `docs/INPUT.md` / `HOW_TO_PLAY.txt`, and verify `input_lint --strict-raw` + `shortcut_clash_lint` stay 0/0.
   - **Static `ui_layout` allowlist:** Add `# overhaul-ok: full-screen loading veil` (or allowlist entry) for `game/ui/loading_veil.gd:70` so static `ui_layout` is 0 findings under `OVERHAUL_CHECKS_STRICT=1`.

### Tier 2 — `prod-mount-b` Polish & P1 Performance Closing
6. **Complete `prod-mount-b` Follow-Ups (from `docs/slice/prod-mount/README.md:191-200` + `INBOX 12:40`):**
   - Add simple voxel-bounds collision on Harrow's Stable (like `polish-r4`'s grounded props) and horse proximity collision as needed.
   - Add hoofbeat audio / gallop dust VFX / neigh cues (`world_audio_bridge.gd` + `sounds.json`), gate night stable trading cleanly on Maud's schedule (or update her night text honestly), and give Maud Harrow a live WS3 `ValleyTalk` topic set.
   - Fix seat-claim while mounted once P2's `ride` pose lands.
7. **Close Remaining P1 `perf` Targets (from `docs/prod/perf/README.md:144-161`, now stacked on `cloud-b-load`!):**
   - Re-measure windowed `door_perf.gd` + `route_perf.gd long=300` on the merged head (with `cloud-b-load` AND `ws9b` now integrated!).
   - Push **warm Continue load <= 12 s** (currently ~14.6 s headless / ~25 s before `b-load`; evaluate safe in-process overworld cache across title return respecting `CraftCellPatch` burnt granary).
   - Eliminate post-load **> 100 ms shader-pipeline compile hitches** (prewarm surface pipelines behind `LoadingVeil`), and profile/close the **1% low >= 60 fps @ 1080p High** gap (especially valley 30–37 fps & inn draw calls — re-measure inn now that `ws9b` is merged!).

### Tier 3 — Owed Real-GPU Windowed Visual Verification (RX 9070 XT, Hold `render.lock`)
8. **Verify `ws9b` Double-Sided Shadow Soups on Real Vulkan GPU (`STATUS.md` top priority!):**
   - Headless CI cannot verify Godot's double-sided collision-soup shadow rendering in hamlet, inn, and dungeon. Capture live windowed shots + real draw-call & FPS numbers first, BEFORE applying any optional `ws9b` shadow look trades (`hamlet` 2-split sun, `dungeon` light pool 4->2, resident casters 5->3).
9. **Capture & Visually Inspect Every Owed Lane Evidence Set:**
   - **Mounts (`M1`–`M13`):** Horse turnaround, mounting, walk/trot/canter/gallop strips, wide-arc turning, 1P saddle view, Harrow's Stable day/night, stable card, whistle call, dismount, villager/deer reactions (`docs/slice/prod-mount/README.md:163-184`).
   - **Orientation Quest (`#1`–`#11` + Aldric yard strip):** Every step of `"The Road In"` at 1920x1080 and 2560x1080 (`docs/slice/prod-quest/README.md:114-141`).
   - **World/AI/Magic/Deeds/Dungeon/Creator/Combat strips:** Any outstanding `docs/slice/*/README.md` or `docs/visual-audit/*/README.md` owed windowed frames (burning granary perf & look, Hollowbone Barrow combat, living clock dusk->dawn, updated creator faces across scenes, P2/P3 combat strips).

### Tier 4 — Final Production Vertical Slice Ship Gate & Merge to `main`
10. **Run the Mandatory 12-Shot Live Forward+ Contact Sheet (`game/tools/visual_audit/capture_contact_sheet.gd`):**
    - Capture all 12 shots (1920x1080 + 2560x1080, High preset) into `docs/visual-audit/after/` (256-colour palette PNGs), verify `python -I -B tools/visual_audit/contact_sheet.py check`, and visually inspect EVERY shot against `docs/visual-audit/BASELINE.md` (which scored 0/12 on `6fac1e0`). Fix anything that still fails by eye.
11. **Run Strict Overhaul Probes (`OVERHAUL_CHECKS_STRICT=1`):**
    - Run `GODOT="$GODOT" bash tools/overhaul_checks/run_probes.sh <outdir>` (all 6 gates: `rig_scale`, `gear_clearance`, `ground_confetti`, `road_vignettes`, `perf_budget`, `ui_layout`), confirm all 6 PASS under `OVERHAUL_CHECKS_STRICT=1`.
12. **Write `docs/visual-audit/OVERHAUL_REPORT.md` & Full CI Sign-Off:**
    - Run full `data_tools_ci.sh` (55/55), `overhaul_checks_ci.sh` (`OVERHAUL_CHECKS_STRICT=1`), and `tools/ci/run_godot_headless_ci.ps1 -Profile core` (and `-Profile full` check).
    - Build final Windows release EXE + zip:
      ```powershell
      powershell -ExecutionPolicy Bypass -File tools/release_pkg/build_windows_release.ps1 -Mode release -StrictReleaseDll -SmokeTest -FlowProbe -Zip
      ```
    - Also run windowed flow probe (`tools/release_pkg/test_exported_exe_smoke.ps1 -StageDir dist\windows -FlowProbe -FlowProbeWindowed`) while holding `render.lock` so the exported EXE is proven on the real Vulkan renderer too!
    - Merge `claude/overhaul-integration` -> `main`, push `main`, and present Aaron with the final report + real-game screenshots + ready-to-play `dist/windows/PLAY_REALMGDX.bat` & `dist/RealmGDX-windows-x86_64.zip`.

---

## 5. Non-Negotiable Operating Rules & Gotchas (Learned the Hard Way)

1. **Subagent Architecture:** Spawn parallel background subagents in dedicated worktrees under `C:\Users\Aaron\AppData\Local\Temp\realm_claude\realm-<lane>` (never let two subagents edit the same worktree or touch `C:\Users\Aaron\Documents\GitHub\RealmGDX`). Use `TRACK_BRIEF.md` + per-lane briefs + `tools/lead_merge.sh` for clean integration.
2. **Single-Writer GPU Mutex (`render.lock`):** ONLY ONE windowed Godot process on Aaron's PC at a time! Every non-headless Godot run (captures, windowed probes, perf paths) must wrap itself with:
   `until mkdir "/c/Users/Aaron/AppData/Local/Temp/realm_claude/render.lock" 2>/dev/null; do sleep 20; done` ... `trap 'rmdir "/c/Users/Aaron/AppData/Local/Temp/realm_claude/render.lock" 2>/dev/null' EXIT`.
   Release it between runs; never hold it while editing. Headless runs need no lock.
3. **Isolate `user://` Per Worktree (`APPDATA`):** Concurrent Godot tests share `%APPDATA%\Godot\app_userdata\Realm` by default and WILL corrupt each other's save/door/flow tests (`test_flagon_door`, `test_journey_continuity`, `test_step0_core`). Always set per-worktree `APPDATA=<worktree>\.userdata` (gitignored via `.git/info/exclude`) for parallel runs!
4. **NEVER Use `git stash`:** The git stash stack is shared across ALL worktrees of the repo — another lane can pop your stash! Always use temporary WIP commits on your branch instead.
5. **Refresh Godot Class Cache After Merges:** Whenever you merge branches that add `class_name` scripts, run `"$GODOT" --headless --import --path game` BEFORE running GDScript tests, otherwise Godot hits stale `global_script_class_cache.cfg` compile errors and hangs.
6. **Clean Stray `.uid`/`.import` Noise:** Running `--headless --import` generates untracked `game/**/*.uid` and `*.import` files. Stage files by explicit name (never `git add -A`) and delete stray untracked `.uid`/`.import` files before committing/pushing.
7. **Godot 4.8 Strictness & Hangs:**
   - Never run a non-test helper `.gd` with `--script` (it hangs Godot).
   - Always use `str(arr)` (never `String(arr)`) on Arrays in GDScript 4.8 — `String(Array)` throws a runtime constructor error that aborts `_run()` before `quit()` and hangs headless tests indefinitely!
   - Always enforce a per-test timeout when batch-running headless suites.
8. **Hard Repo Invariants:**
   - Keep `window/stretch/aspect="keep_height"` in `game/project.godot`.
   - Per-`player_slot` state only (no player singletons; `lint_player_singleton.gd` clean).
   - Zero raw keys (`input_lint.py --strict-raw` clean), zero raw RNG (`raw_rng_lint.py check` 0/0), zero `var_to_bytes`/`store_var`, `>= 4.5:1` WCAG text contrast, upright text only, 0 orphan nodes.
   - Never touch `reference/`, `.wslconfig`, WSL `/root/realm`, `m4/living-valley` worktree, or `docs/OFFLOAD_JOBS.md`.
   - Commit as `git -c user.name="LeviticusFigglebottom" -c user.email="LeviticusFigglebottom@users.noreply.github.com" commit`.
   - Refresh `docs/FORK_DRIFT.md` (`python -I -B tools/fork_drift/fork_drift.py --root . --no-git --write-doc docs/FORK_DRIFT.md`) whenever a script shared with `spikes/` changes, and update `docs/SAVES.md` whenever persistence code changes (`save_audit.py --check docs/SAVES.md`).
   - Never run multiple `tools/*/tests` pytest suites in one invocation (their `conftest.py` files clash; use `bash tools/ci/data_tools_ci.sh`).
   - Write files with LF (`\n`, `newline=''` in Python on Windows; `.gitattributes` has `* -text`).
