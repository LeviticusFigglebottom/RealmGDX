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

### Not run / skipped

- overhaul_checks Godot probes (gear_clearance, ground_confetti, perf_budget runtime parts): NEEDS_PC by design in
  the static run; perf_budget needs a windowed run.

## Trial merge of all tips

Pending.
