# Cloud C verify lane: full headless gates on Linux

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

## Results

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
