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
| `3dd7b6eb` | claude/overhaul-integration (baseline) | running (74/75 so far, 1 FAIL) | 55/55 | exit 0; pytest 67/67; rig_scale PASS, road_vignettes PASS, ui_layout FAIL (static), 3 NEEDS_PC | pending | 2026-12-17 |
| `e9a8e1b` | claude/prod-combat-feel | running (74/75 so far, 1 FAIL) | 55/55 | same as baseline | - | 2026-12-17 |
| `b946984` | claude/prod-creator | pending | pending | pending | - | |
| `dd33d78` | claude/prod-ui | pending | pending | pending | - | |
| `e00fa59` | claude/prod-combat-anim | not run: tip is an ancestor of `3dd7b6eb` (0 commits ahead), covered by the baseline | | | | 2026-12-17 |
| `82f2e11` | claude/prod-perf | not run: tip is an ancestor of `3dd7b6eb` (0 commits ahead), covered by the baseline | | | | 2026-12-17 |
| - | claude/prod-mount-b | not on origin yet | | | | |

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
- Also failing identically on `claude/prod-combat-feel` `e9a8e1b` (not fixed there).

### F2. overhaul_checks ui_layout static FAIL (report-only, genuine)

- `game/ui/loading_veil.gd:70: _ground (ColorRect) anchored full-rect` is outside the full-rect allow list
  (added by `324f9fc7`, P1 perf loading card). Static source scan, so not environmental. The gate is report-only
  (exit 0). Same on `3dd7b6eb` and `e9a8e1b`.

### Not run / skipped

- overhaul_checks Godot probes (gear_clearance, ground_confetti, perf_budget runtime parts): NEEDS_PC by design in
  the static run; perf_budget needs a windowed run.

## Trial merge of all tips

Pending.
