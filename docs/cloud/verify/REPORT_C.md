# Cloud C verify lane: full headless gates on Linux

## Handoff from the session-3 helper (pushed to `claude/cloud-c-old-verify`, 13:05 UTC)

A newer session (4) took over `claude/cloud-c-verify` at 12:28 UTC from another container; this helper did not know and
kept working until 13:00. Per the takeover rule its unpushed work is on `claude/cloud-c-old-verify` only, nothing was
pushed over session 4, and its runs on this box were stopped. What session 4 does not have yet:

1. **`11bc98df` core finished: 114/114** (5 Py + 109 Godot, 11:45-12:53 UTC, 4085 s, load 5-12, no rerun needed).
   With the script-error rule applied to the same logs: **113/114**, the one extra failure is `test_valley_load_stress`
   (F11: exit 0 after `VALLEY_LOAD_STRESS ALL_PASS passed=6 failed=0`, then at quit
   `SCRIPT ERROR: Static variable does not exist anymore. ... at: LoadTrace.wait_group (res://core/load_trace.gd:30)` and
   `ERROR: Pages in use exist at exit in PagedAllocator: N16WorkerThreadPool5GroupE`). No other suite of the 109 logs
   any SCRIPT ERROR / Parse Error / Failed to load script / Compile Error. data_tools 55/55, overhaul_checks exit 0
   (ui_layout static clean, so F2 is fixed). The PC's 107/107 on 3dd7b6eb and Linux agree: no Linux-only failure.
2. **Allow-list row for F11 (TEMPORARY)**, commit on this branch: `tools/ci/script_error_allowlist.txt` gets
   `test_valley_load_stress <TAB> Static variable does not exist anymore\..*at: LoadTrace\.wait_group \(res://core/load_trace\.gd:\d+\) <TAB> TEMPORARY (F11, owner prod-perf) ...`.
   Without it the rule makes integration red by itself. Checked: the row passes that log for that suite and still fails
   the same log under `test_valley_load_stress_long` (one row, one suite). The `_long` full-profile suite was not run
   here; if it prints the same line it needs its own row.
3. **F8 review notes** (the rule as pushed in `1e23d8e5`): one Python checker for both runners, Compile Error added,
   allow-list rows matched against the error line plus Godot's `at:` line (message and place), no wildcard suite,
   7/7 real-Godot self-test (`tools/script_error_check/selftest_godot.sh`, through gslot, 14 s), 8 pytest cases as a
   data_tools gate. `.ps1`: no `pwsh` on this box, so it is unrun; it now only calls the same checker on Godot's
   `--log-file` output, so the logic cannot drift. Known gap: with `-SkipPython` on a PC without Python the .ps1 stops at
   the allow-list check (by design: loud, not silent).
4. **Trial merge on `11bc98df`** (tips fetched 12:00: combat-anim `7eb96ed5`, weapons `4074cf04`, people `fee91415`,
   creatures `f7b1d5b2`, creator `e1f296b8`, first-look `196681c3`, perf `79695260`, combat-feel `184b168b`, scenes
   `e1295387`). Each tip alone onto integration: only people conflicts (`game/rig/rig_animator.gd`; combat-anim and
   weapons both contain people with it resolved). Pairs:
   - **combat-anim x weapons**: `game/rig/rig_stances.gd` `ATTACKS[&"heavy_overhead_wind"]` right hand (combat-anim
     `7eb96ed5` "point-high and forward of the head on the new body", gear_clearance 72/72: `fist (-11.0, 8.6, -1.0)`,
     `fwd (-0.4, 0.8, 0.45)`, `up (-0.2, 0.4, -0.89)`; weapons' people-merge `4074cf04`: `fist (-11.0, 8.6, -2.0)`,
     `fwd (-0.3, 0.85, -0.4)`, `up (-0.02, -0.43, -0.90)`), and the baked `game/rig/styles/brute.tres` / `default.tres`
     `heavy_overhead_wind` keys that follow from it. Suggested: combat-anim's newer values, then re-bake the styles with
     `game/rig/tools/make_styles.gd` (do not hand-merge the .tres).
   - **creatures x combat-anim** and **creatures x weapons**: `game/mounts/horse_body.gd` `_set_frame()` and
     `_place_rider()` (as F7b). creatures removed `_mesh` and `_bob`, so the combat-anim/weapons side of `_set_frame`
     (mesh swap) would not compile after the merge. Resolution used in the scratch merge: creatures' body with the early
     return kept (`if f == _frame: return` / `_frame = f`), the combat-anim `_hip_h` measurement kept, the `_bob` saddle
     bounce dropped (`var seat := seat_world()`). Needs a riding frame on the PC.
   - **first-look x combat-anim** (and x weapons): `game/actors/player/player_controller.gd` `_update_vm()`, the
     `vm.set_shown(...)` condition. combat-anim: hands shown in the saddle, hidden while mounting; first-look: hands only
     before the player's own lens (`cam.is_current() or not cam.is_inside_tree()`). Both rules combine:
     `view == &"fp" and (cam.is_current() or not cam.is_inside_tree()) and not actor.is_down() and (actor.is_riding() or
     (actor.sitting == &"" and actor.anim.sit_w < 0.5)) and not actor.anim.mount_active() and not actor.yielded`.
     first-look is now in integration (`5b5e526d`), so combat-anim and weapons meet this when they merge integration.
   - Every other pair merges cleanly; with the three resolutions the sequential merge of all nine is clean. Not
     run: data_tools and the parse check on the merged tree (stopped at the takeover).
5. **Tips data_tools** (12:00-12:20): combat-anim `7eb96ed5` 52/55 and weapons `232832e4` 52/55, same three gates:
   fork_drift doc (1466 -> 1488 GDScript files) and save_audit tests + mapping (`UNMAPPED entry point:
   game/rig/figure/tools/figure_stage.gd::_run (line 13, write, binary)` and `head_stage.gd::_run (line 22, write,
   binary)`, from prod-people, F6). Not run: people, creatures, creator, first-look, perf, combat-feel (stopped).

## Summary (session 3, 2026-12-17, newest first)

| Time (UTC) | Head / tip | Gate | Result | Failures |
|---|---|---|---|---|
| 12:13 | integration moved to `38342b39` (cloud-E triage + two prod-scenes merges; 9 game files) | data_tools + delta + full additions | queued behind the 11bc98df core run (more than half done, not interrupted) | |
| 12:55- | integration `38342b39` | delta (33 core suites touching LivingValley, HamletDemo, ValleyEconomyBinding, GraphicsQuality, ...) + the 17 full-only suites = 50 | running | |
| 11:45-12:53 | integration `11bc98df` | core (114 = 5 Py + 109 Godot) | **114/114** (4085 s); with the script-error rule **113/114** | rule: test_valley_load_stress (F11, exit-time, TEMPORARY allow-list row) |
| 12:00 | prod-combat-anim `7eb96ed5` | data_tools | 52/55 | fork_drift doc (1466 -> 1488), save_audit tests + mapping (people's figure_stage/head_stage writes unmapped, F6) |
| 12:10 | prod-weapons `232832e4` | data_tools | 52/55 | same three as combat-anim |
| 11:47 | integration `11bc98df` | data_tools | **55/55** | none |
| 11:50 | integration `11bc98df` | overhaul_checks | exit 0, pytest 67/67; ui_layout static clean (F2 fixed) | none |
| 11:53 | `claude/cloud-c-verify` | script-error rule self-test (real Godot, 7 cases) | **7/7** | none |

Baseline files for the other lanes: `<wt>/baseline/11bc98df/` (`core.txt`, `data_tools.txt`, `overhaul.txt`, `SUMMARY.md`).

## Summary (session 2)

| Commit | What | core | data_tools | overhaul_checks | full | Failures |
|---|---|---|---|---|---|---|
| `d1a0c32f` | integration head (combat-feel r4 + perf third pass); baseline per PC lead 07:25 | running | queued | queued | queued (full additions) | |
| `7470334e` | integration head 07:13 | stopped at 9/112 (all pass) when d1a0c32f arrived | - | - | - | |
| `187b7e51` | previous integration head | stopped at 77/112 (75/77 passed) when 7470334e arrived | not run | not run | not run (moved to 7470334e) | test_valley_matter_perf (load, F9), test_ws5b_granary_mesh (timing under load, F10) |
| `b0765c27` | prod-combat-feel | queued | 54/55 | - | - | fork_drift doc (F6) |
| `e1f296b8` | prod-creator | queued | 54/55 | - | - | fork_drift doc (F6) |
| `79d8806f` | prod-combat-anim | queued | 55/55 | - | - | |
| `cc09169e` | prod-perf | queued | 55/55 | - | - | |
| `baac027c` | prod-scenes | queued | 54/55 | - | - | fork_drift doc (F6) |
| `7e3d35d6` | prod-creatures | queued | 52/55 | - | - | fork_drift doc, save_audit x2 (F6) |
| `c409e0af` | prod-first-look | queued | 54/55 | - | - | fork_drift doc (F6) |
| `9caa1959` | prod-people | queued | 52/55 | - | - | fork_drift doc, save_audit x2 (F6) |
| `e114fad4` | prod-weapons | queued | 54/55 | - | - | fork_drift doc (F6) |

Trial merge: on `187b7e51` 5 conflicting pairs (F7); redone on `7470334e` for the 8 remaining tips (F7b).
Runner change (task 3): `run_godot_headless_ci.sh/.ps1` fail a suite that exits 0 after a script error (F8).


Lane `c-verify` (cloud lead C). Linux container, 4 cores, 15 GB, no swap; Godot 4.8-beta5 official Linux binary,
native extensions built by `tools/ci/cloud_linux_toolchain.sh` (template_debug). Each target runs in its own
worktree with its own `XDG_DATA_HOME`. Gates:

- **core**: `bash tools/ci/run_godot_headless_ci.sh` (core profile: 5 Python + 107 Godot = 112 steps), 900 s per-test guard
- **data_tools**: `bash tools/ci/data_tools_ci.sh`
- **overhaul_checks**: `bash tools/ci/overhaul_checks_ci.sh` (report-only; the Godot probes are not run, so
  gear_clearance / ground_confetti / perf_budget are NEEDS_PC by design)
- **full**: `run_godot_headless_ci.sh --profile full`

A run interrupted by the agent's own job limit was resumed with `--only` for the tests that had no result yet;
results are the union (no test counted twice).

## Session 1 results (history)

| Commit | Branch | core | data_tools | overhaul_checks | full | Date (UTC) |
|---|---|---|---|---|---|---|
| `3dd7b6eb` | claude/overhaul-integration (first baseline) | 111/112 (FAIL test_combat_sys, F1) | 55/55 | exit 0; pytest 67/67; rig_scale PASS, road_vignettes PASS, ui_layout FAIL (static, F2), 3 NEEDS_PC | dropped (superseded by `aed76ba5`, per lead) | 2026-12-17 |
| `e9a8e1b` | claude/prod-combat-feel (old tip) | stopped at 84/85 (FAIL test_combat_sys); tip was then merged into integration `0e1e62cb` | 55/55 | same as baseline | - | 2026-12-17 |
| `aed76ba5` | claude/overhaul-integration (new baseline; `0e1e62cb` + docs/STYLE_RULES.md only) | running | 55/55 | same as `3dd7b6eb` | queued | 2026-12-17 |
| `601c2ad3` | claude/prod-creator | queued | 54/55 (FAIL fork_drift doc check, F3) | pending | - | 2026-12-17 |
| `e2ccffbd` | claude/prod-ui | queued | pending | pending | - | |
| `de5462f8` | claude/prod-combat-anim | queued | pending | pending | - | |
| `1b4ee7f2` | claude/prod-perf | queued | pending | pending | - | |
| `919f9fc5` | claude/prod-scenes | queued | pending | pending | - | |
| `5dc9e714` | claude/prod-mount-b | queued | pending | pending | - | |

## Findings

### F1. test_combat_sys fails on the integration head `3dd7b6eb` (genuine, not environmental)

- Test: `test_combat_sys` (`res://combat/systems/tests/test_combat_sys.gd`), core list. `COMBAT SYS: 122 checks, 1 failed`.
- Message: `x valley telegraphs = combat_enemies.json x 60 (14 rows) ["bandit_skirmisher.light_slash",
  "bandit_skirmisher.combo_second", "bandit_cleaver.overhead_chop", "bandit_cleaver.sweep", "duelist_ser_aldric.strike"]`
- Why it is not environmental: it is a pure data comparison. A Python recomputation of the same rule
  (`ceil(windup_s*60)` with floor 24, `ceil(active_s*60)`, `ceil(recover_s*60)`) over the two JSON files gives the
  same five rows:

  | attack | data/ai/combat_enemies.json (s -> ticks) | data/combat/combat_systems.json telegraphs |
  |---|---|---|
  | bandit_skirmisher.light_slash | 0.6/0.15/0.5 -> 36/9/30 | 27/9/30 |
  | bandit_skirmisher.combo_second | 0.5/0.15/0.9 -> 30/9/54 | 24/9/45 |
  | bandit_cleaver.overhead_chop | 0.85/0.2/1.3 -> 51/12/78 | 51/12/66 |
  | bandit_cleaver.sweep | 0.75/0.22/0.9 -> 45/14/54 | 39/14/54 |
  | duelist_ser_aldric.strike | 0.75/0.16/0.6 -> 45/10/36 | 33/10/32 |

- Likely cause: two lanes merged into integration tuned the same timings separately. `0cb14bf` (P3 combat-feel,
  "encounter tuning rounds") changed `data/ai/combat_enemies.json`; `422f33a` (b-combat-sys) wrote the telegraph
  table in `data/combat/combat_systems.json` from the older values and added this test to the core list. Each
  passed alone; the merge does not. One of the two tables needs regenerating from the other (owner's call).
- The PC's reported 107/107 on this head does not match; the PC may have run before both were in, or not
  re-run after the merge.
- Also failing identically on `claude/prod-combat-feel` `e9a8e1b`.
- **Status on the new head `aed76ba5` (= `0e1e62cb` + docs): PASS** (test_combat_sys exit 0); combat-feel rounds
  two/three retuned the tables. Handed to lane c-integ-fix by the lead; no bisect done here.

### F2. overhaul_checks ui_layout static FAIL (report-only, genuine)

- `game/ui/loading_veil.gd:70: _ground (ColorRect) anchored full-rect` is outside the full-rect allow list
  (added by `324f9fc7`, P1 perf loading card). Static source scan, so not environmental. The gate is report-only
  (exit 0). Same on `3dd7b6eb` and `e9a8e1b`.

### F3. prod-creator: docs/FORK_DRIFT.md stale (data_tools gate `fork_drift doc check (--no-git)`)

- Message: `fork_drift: docs/FORK_DRIFT.md: summary block is STALE; run --write-doc docs/FORK_DRIFT.md`;
  `-| 1450 | GDScript files scanned` / `+| 1453 | GDScript files scanned` on tip `601c2ad3` (1452 on the older tip `b946984`).
- Not environmental (file count of the tree). Passes on the merge-base `3dd7b6eb` and on `05cadf41^`.
- First bad commit: `05cadf41` "P5 creator round two: save WIP" (adds `game/people/creator/hero_voice.gd`,
  `inn_discipline.gd`, `tools/dump_creator_text.gd` without regenerating the doc). Fix:
  `python3 tools/fork_drift/fork_drift.py --root . --no-git --write-doc docs/FORK_DRIFT.md` on the branch.

### F4. prod-ui: docs/FORK_DRIFT.md stale (data_tools `fork_drift doc check (--no-git)`)

- On tip `e2ccffbd`: `-| 1450 |` / `+| 1452 | GDScript files scanned`. Not environmental.
- First bad commit: `c2a39d6a` "ui: bound keys in prompts, H calls the horse, ..." (adds
  `game/tools/visual_audit/prod_ui_journey.gd`, `game/ui/kit/player_words.gd`); its parent `dd33d78b` passes.
- prod-ui has since been merged into integration (`5b0fd314`); see that row for whether it carried over.

### F5. prod-scenes: docs/FORK_DRIFT.md stale and docs/SAVES.md missing a row (3 data_tools gates)

- Tip `919f9fc5`, data_tools 52/55: `fork_drift doc check` (`1450` -> `1454` GDScript files),
  `save_audit tests` (`test_real_repo_mapping_is_complete`) and `save_audit mapping (--check docs/SAVES.md)`, both
  `UNMAPPED entry point: game/tools/visual_audit/scenes_lane_frames.gd::_run (line 68, write, json-text)`.
- First bad commit for all three: `39a29d5f` "scenes: player HUD for the hamlet and the vault, ..." (adds
  `scenes_lane_frames.gd`, `inn_captions.gd`, `scene_pause_menu.gd`, `scene_player_hud.gd`); parent `83db55f6` passes
  both checks. Fix: regenerate FORK_DRIFT.md and map the tool's log write in docs/SAVES.md as tooling (prod-ui did the
  same for its journey tool in `6b89bf9f`).

### Not run / skipped

- overhaul_checks Godot probes (gear_clearance, ground_confetti, perf_budget runtime parts): NEEDS_PC by design in
  the static run; perf_budget needs a windowed run.

## Trial merge of all tips

### Against `aed76ba5` (= `0e1e62cb` + docs), tips as of 04:00 UTC

Order: creator `601c2ad3`, combat-anim `de5462f8`, ui `e2ccffbd`, perf `1b4ee7f2`, scenes `919f9fc5`, mount-b `5dc9e714`
(combat-feel was already in integration). The first five merge with no conflict (auto-merged files:
`game/scenes/valley/living_valley.gd` (creator, ui, perf), `game/scenes/hamlet/hamlet_demo.gd` (ui, scenes),
`game/scenes/valley/valley_mounts.gd` (ui), `game/ui/loading_veil.gd` (perf), the scenes' dungeon/inn/launcher
files and `tools/ci/run_godot_headless_ci.ps1` (scenes)).

**One conflict: `game/scenes/valley/valley_mounts.gd`, `prod-ui` x `prod-mount-b`** (pairwise check: mount-b merges
cleanly with every other tip alone). One hunk in `prompt_for(slot)`: prod-ui rewrote the prompts to bound-key markers
(`"[@interact] %s"`, the loop over owned horses and the stable-reach test); prod-mount-b replaced the same body with
`match String(interact_target(slot).get("kind", ""))` over `mount` / `card` / `maud` with literal `"[E] %s"`. The
resolution is mount-b's `match` with prod-ui's `[@interact]` marker (and the new `talk_maud` case). prod-ui is now
in integration (`5b0fd314`), so mount-b will meet this conflict when it merges integration.

Trial merges were made in a scratch detached worktree and never pushed.

## Session 2 findings

### F6. Tips: data_tools failures (docs not regenerated on the branches; none environmental)

All bisected with the single gate command on each first-parent commit since the merge-base (Python only).

| Tip | data_tools | Failing gates | First bad commit |
|---|---|---|---|
| combat-feel `b0765c27` | 54/55 | fork_drift doc (1450 -> 1452) | `93dffad3` |
| creator `e1f296b8` | 54/55 | fork_drift doc (1452 -> 1455) | `05cadf41` (F3) |
| combat-anim `79d8806f` | 55/55 | - | - |
| perf `cc09169e` | 55/55 | - | - |
| scenes `baac027c` | 54/55 | fork_drift doc (1455 -> 1460); its F5 save_audit row is fixed since `0b7ce4a7` | `39a29d5f` (F5) |
| creatures `7e3d35d6` | 52/55 | fork_drift doc (1450 -> 1463; already stale on its base, mount-b `7460c522`); save_audit tests + mapping: `UNMAPPED entry point: game/tools/creatures/creature_dump.gd::_initialize (line 6, write, json-text)` | save_audit: `0cf58bd0` |
| first-look `c409e0af` | 54/55 | fork_drift doc (1455 -> 1459) | `01d8afe2` |
| people `9caa1959` | 52/55 | fork_drift doc (1452 -> 1466); save_audit tests + mapping: `UNMAPPED entry point: game/rig/figure/tools/figure_stage.gd::_run (line 13, write, binary)` and `game/rig/figure/tools/head_stage.gd::_run (line 22, write, binary)` | fork_drift: `05cadf41` (from creator); save_audit: `5c476322` |
| weapons `e114fad4` | 54/55 | fork_drift doc (1455 -> 1457) | `6347ce44` |

Fixes: regenerate the doc (`python3 -I -B tools/fork_drift/fork_drift.py --root . --no-git --write-doc docs/FORK_DRIFT.md`,
which the merger has to do anyway since every tip changes the count); map the new tool writes in docs/SAVES.md as
tooling (as prod-ui did in `6b89bf9f` and prod-scenes in `0b7ce4a7`).

### F7. Trial merge (session 2): the 9 unmerged tips onto `187b7e51`

Tips as fetched 06:30 UTC: combat-feel `b0765c27`, creator `e1f296b8`, combat-anim `79d8806f`, perf `cc09169e`,
scenes `baac027c`, creatures `7e3d35d6`, first-look `c409e0af`, people `9caa1959`, weapons `e114fad4`
(prod-ui `07f8be36` and prod-mount-b `7460c522` are already in integration). Sequential merge in that order: the first
six merge cleanly; first-look, people and weapons conflict. Pairwise check (`git merge-tree` on 187b7e51 + A, then B)
over all 36 pairs finds exactly five conflicting pairs; everything else merges cleanly. Made in a scratch detached
worktree, never pushed.

1. **`prod-combat-feel` x `prod-first-look`**
   - `game/travel/cartography/cartography_sim.gd`, `explore_step()`: the three discovery toasts. combat-feel:
     `"New country on your map: %s."` (biome id with `_` replaced), `"You have found %s. It is marked on your map."`,
     `"%s is on your map now. Some %d souls live there."`; first-look: the same biome line plus `.capitalize()`,
     `"On your map: %s."`, `"On your map: %s, %d souls."`. Suggested: one wording per line, owner's call; keep
     first-look's `.capitalize()` whichever text wins (the raw biome id reads lower-case otherwise).
   - `game/ui/notice_toast_bar.gd`, `_category_label()`: combat-feel replaced the capitals headings with the `HEADINGS`
     table in player words ("Word of your deed", "Something learned", ...) plus `_must_wait()` / `set_held()`;
     first-look kept the old capitals and added `"✦ DISCOVERY"` for `event.spelldiscovered` ("every find is filed
     under it"). Suggested: take combat-feel's `HEADINGS` body; carry first-look's point by giving
     `event.spelldiscovered` a heading that fits any find (maps, digs, presses, spells), e.g. "A find", not "Something learned".
2. **`prod-first-look` x `prod-scenes`**: both lanes wrote "inn barks/gestures as prose" independently.
   - `game/scenes/inn/inn_bubble.gd`, `_on_bark()`: scenes floats only `InnCaptionsT.spoken(text)`; first-look floats
     `text` when `float_barks and BarkLabel.spoken(text) != ""`.
   - `game/scenes/inn/inn_evening.gd`, `_build_local_player()` (the `bubble.bark_shown` lambda): scenes uses
     `InnCaptionsT.bark_line(speaker, t)` -> (plain, who) and one caption (pill or log); first-look uses
     `BarkLabel.spoken/told` and sets `bubble.float_barks` so a bark shown as a pill does not also float.
   - `game/scenes/inn/inn_hud.gd`, `add_caption()`: scenes `InnCaptionsT.caption_line(text)`; first-look an inline
     `BarkLabel.told(...)` / `BarkLabel.plain(...)`.
   - Suggested: keep one helper (scenes' `inn_captions.gd`, which is also used by its tests) and port first-look's
     "never floating twice" rule on top: the `float_barks` flag in `inn_bubble.gd`, set from the pill result in the
     `bark_shown` lambda. The first-look hunk in `bubble.caption.connect` (drop `(Pip: sing)` cues) merged cleanly;
     check it against scenes' gesture handling.
3. **`prod-perf` x `prod-people`**: `game/rig/voxel_rig.gd`, `sync_skin()`. perf: sets only bones whose transform
   changed (`_skin_last` cache, `full` on `_skin_dirty`); people: after the loop writes `GONE` for `_hide` bones and the
   parent transform for each shown face/hand set (`FigureOps.bone_index`). Suggested: keep perf's loop and append
   people's block after it, and keep the cache honest: wherever people's block writes a bone index that is inside
   `_bone_list`, store what it wrote in `_skin_last[i]` (or set `_skin_dirty = true` when `_shown`/`_hide` change),
   else perf's skip can leave a stale face/hand transform. Needs a frame check by the PC (rig look).
4. **`prod-weapons` x `prod-perf`** and 5. **`prod-weapons` x `prod-people`**: `game/rig/voxel_rig.gd`, whole file.
   Line endings only: the repo is `* -text`, the file is CRLF on integration (399/399 lines), and prod-weapons
   rewrote it LF (`git diff --stat` 843 lines, with `--ignore-cr-at-eol` 59). With `-Xignore-cr-at-eol` both pairs
   merge with no conflict. Suggested: prod-weapons restores CRLF on `voxel_rig.gd` (no other file on any tip
   has this problem), or the merger uses `-Xignore-cr-at-eol` and keeps CRLF.

### F7b. Trial merge on `7470334e` (tips fetched 07:20 UTC)

Tips: combat-feel `5c6602a3`, creator `e1f296b8`, combat-anim `8f811005` (contains a prod-weapons merge), perf
`42c2b83f`, scenes `825e1c2e`, creatures `122a9830`, people `73580324`, weapons `d36be726`. Each tip alone onto
`7470334e`, and every pair (`git merge-tree`). Never pushed.

- **combat-feel x integration**: the F7.1 conflict, now against integration itself since first-look landed:
  `cartography_sim.gd` `explore_step()` (three discovery toasts) and `notice_toast_bar.gd` `_category_label()`.
  Same suggested resolution as F7.1. combat-feel has to merge integration and settle it on its branch.
- **scenes x integration**: the F7.2 conflict (inn barks as prose, two implementations): `inn_bubble.gd` `_on_bark()`,
  `inn_evening.gd` `_build_local_player()`, `inn_hud.gd` `add_caption()`. Same suggestion: keep scenes' `InnCaptions`
  helper and port first-look's `float_barks` (no bark floating twice) onto it. scenes must merge integration.
- creator, perf, creatures merge cleanly alone and with each other.
- **creatures x weapons** (and so creatures x combat-anim, which carries weapons): `game/mounts/horse_body.gd`.
  `_set_frame()`: creatures only stores the frame name (the creature builder draws the horse); weapons swaps
  `AiVoxelModels.mesh(MODEL + "_" + f)` per frame. `_place_rider()`: creatures takes `seat_world()` as is ("her back
  carries the seat: it rises and pitches with the gait"); weapons reads the rider's hip height from the rig's rest
  pose (`_hip_h`) and adds its own saddle bob `_bob`. Suggested: creatures' `_set_frame` (no mesh swap; keep the early
  return on an unchanged frame), weapons' `_hip_h` measurement, and drop weapons' `_bob` if creatures' seat already
  rises with the gait (else the rider bounces twice). Needs a riding frame check on the PC.
- **weapons / combat-anim / people / perf in `game/rig/voxel_rig.gd`**: weapons (and combat-anim through it) still
  store the file LF while integration, perf, people, creatures keep CRLF (`* -text`), so every pair with weapons or
  combat-anim conflicts on the whole file; with `-Xignore-cr-at-eol` only the real hunks are left. people x perf:
  `sync_skin()`, as F7.3. Per the PC lead these three land together and are being settled on the PC: note only.

### F9. test_valley_matter_perf: load-sensitive, no regression found (task 2)

Gate: `main-thread matter cost per frame through the fire: p95 <= 4 ms` (budgets.json `site_ladder.main_ms_target`),
plus n > 600 frames, >= 300 steps, > 3000 burning cells at peak (all of those always passed). Each run alone
(one test, `--only`), three rounds alternating the commits, 07:00-08:00 UTC. The box was never quiet: other agents
held the other Godot slots and Python gates; 1-min load average 5 to 19 on 4 cores during the runs.

| Commit | p95 ms per run (load avg before run) | Result |
|---|---|---|
| `3dd7b6eb` | 2.173 (11.7), 3.721 (15.1), 1.334 (12.2) | 3/3 pass |
| `73719551` | 2.259 (10.2), 1.933 (19.4), 2.191 (7.9) | 3/3 pass (the earlier failure did not reproduce) |
| `187b7e51` | 1.217 (13.7), **4.974** (15.3), 2.197 (5.1); and **5.574** inside the 187b7e51 core run | 2/4 pass |

Medians 0.08-0.14 ms on every commit; the matter work itself is identical (1501 steps, peak 58.7k-60.1k burning
cells, 16 % of the house lost, same burn hash). The p95 swings 1.2 -> 5.6 ms on the same commit with the load, and
3dd7b6eb reached 3.7 ms under load 15. Verdict: **busy box, not a real slowdown**: the gate measures wall-clock main
thread time per frame, which a 3-4x oversubscribed shared box inflates. A failure here on the cloud box means
"rerun alone"; the PC's number is the one to trust. (If wanted: the cloud runner could rerun a perf-labelled failure
once before calling it, but that is the owner's call; not changed here.)

### F10. test_ws5b_granary_mesh failed once inside the 187b7e51 core run: load, not real

- `[FAIL] RELIEF: no main-thread slice over 33 ms — 37.89 ms` (18/19), in the core run at load ~10; the test's own
  control frame that run was 89.7 ms ("this box's noise").
- Alone on `d1a0c32f`, twice: 19/19, the same slice 15.30 ms and 1.42 ms. Environmental (shared box); no action.

### F11. test_valley_load_stress: a script error at exit after ALL_PASS (real, caught by the new rule, F8)

- Log, after `VALLEY_LOAD_STRESS ALL_PASS passed=6 failed=0`:
  `SCRIPT ERROR: Static variable does not exist anymore. Since the order in which static variables are destructed is
  arbitrary, ...` `at: LoadTrace.wait_group (res://core/load_trace.gd:28)` followed by
  `ERROR: Pages in use exist at exit in PagedAllocator: N16WorkerThreadPool5GroupE`.
- Reproduces every time: 187b7e51 core run, d1a0c32f alone twice (3/3). Exit code 0, so today's gate passes.
- Cause (reading, not bisected with Godot): `LoadTrace.wait_group()` reads the static `pump` Callable; it came in
  with `cd4a1ab7` "P1 perf close-out" (not in 3dd7b6eb or 73719551). A worker group (most likely the barrow/prefetch
  worker started during the valley load) is still running when the test quits, and its `wait_group` runs after
  GDScript statics are torn down; the PagedAllocator line says a WorkerThreadPool group was never waited. The checks
  are all done by then, so the test result is right; the same race could bite on a real quit during a load.
  Owner: prod-perf (wait for / cancel the prefetch group on exit, or make the test wait for it before `quit`).

### F8. Runner: a suite that exits 0 after a script error now fails (task 3, PC lead request)

- Change (on this branch, merged with integration 187b7e51 first): `tools/ci/run_godot_headless_ci.sh` greps each Godot
  suite's log for `SCRIPT ERROR|Parse Error|Failed to load script`; any such line not allowed for that suite in the
  new `tools/ci/script_error_allowlist.txt` (rows: suite TAB regex TAB reason; a row without a reason is rejected)
  makes the suite FAIL (`FAIL (script error, exit 0)`), prints the first lines, and lists them under the summary.
  `tools/ci/run_godot_headless_ci.ps1`: the same rule, reading Godot's own log written with `--log-file` (checked on
  Linux that 4.8-beta5 writes the same lines there), case-sensitive match, temp dir removed at the end.
  **The .ps1 part is untested on Windows** (no PowerShell here); it is ~35 lines, the suite tables are untouched
  (the .sh still parses them: `--list` gives 112 core / 129 full).
- Tested on Linux in a scratch worktree with a probe suite that loads a script with a parse error and exits 0:
  before, PASS; with the rule, `FAIL` with `SCRIPT ERROR: Parse Error: Expected parameter name.`; with an allow-list
  row for it, PASS; a row without a reason stops the runner (exit 2).
- The allow-list starts empty: no suite in the runs so far prints such a line on purpose.
- Suites the rule catches today (exit 0 + script error), from the logs of every run in this report:

  | Suite | Commit(s) | Error line |
  |---|---|---|
  | test_valley_load_stress | 187b7e51, d1a0c32f | `SCRIPT ERROR: Static variable does not exist anymore. ...` at `LoadTrace.wait_group (res://core/load_trace.gd:28)` (F11) |

  (Updated as the baseline core and full runs finish.)
