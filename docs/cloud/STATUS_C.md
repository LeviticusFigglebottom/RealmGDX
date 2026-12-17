# Cloud C status

Cloud lead C (headless verification, data packs, theme audit). Brief: `docs/cloud/CLOUD_BRIEF_C.md`.

## Now

| Lane | Branch | Last commit | State | Gates | Frames owed |
|---|---|---|---|---|---|
| c-verify | `claude/cloud-c-verify` | 2c8710c3 | running: `aed76ba5` core in progress, then `73719551` (INBOX 04:48), full profile, remaining tips. Report: `docs/cloud/verify/REPORT_C.md` | `3dd7b6eb`: core 111/112 (`test_combat_sys`), data_tools 55/55, overhaul_checks exit 0 with ui_layout static finding. `aed76ba5`: data_tools 55/55, core running. Tips: see Log 05:20 | none |
| c-integ-fix | `claude/cloud-c-integ-fix` | (not pushed yet) | running: P6B-08 / P6B-09 diagnosis | - | tbd |
| c-config | `claude/cloud-c-config` | 1a557390 | running: stores wired, misleading knobs fixed, `reach` flag and lint in; gates and integration merge next. README: `docs/slice/config/README.md` | pending full run | tbd |
| c-region | `claude/cloud-c-region` | f9e98e4c | running: format v1, biome field, hamlets, roads, bridges, dungeon sites and PNG dump tool pushed; goldens not recorded yet | pending | none |
| c-packs | `claude/cloud-c-packs` | 8b84181e | running: resolver plus migrations (MatterRegistry, MonsterData, PeopleData, CombatData, CcData, SgData) | pending full run | none |
| c-theme | `claude/cloud-c-theme` | 71ec3a1a | running: audit, baselined `tools/theme_lint`, first planner fixes | pending full run | tbd |

## Log

### 2026-12-17 03:10 UTC
Session started. Read CLOUD_BRIEF_C, CLOUD_BRIEF rules 1 to 7, handoff sections 5 to 7, INBOX_C 03:05. Integration head
seen here: `3dd7b6eb`. Lanes 1 to 3 started, each in its own worktree. `claude/prod-mount-b` does not exist on origin
yet; the other five prod tips do (combat-feel `ba3e5047`, creator `05cadf41`, combat-anim `e00fa59e`, ui `dd33d78b`,
perf `82f2e11d`).

### 2026-12-17 03:40 UTC
INBOX_C 03:06 read and acted on: c-config and c-region started, each in its own worktree, both told to confirm audit
claims in code first; c-region pushes `docs/slice/region/PLAN_FORMAT.md` before anything else. All five lanes share a
3-slot Godot limiter (15 GB box). The Linux toolchain built cleanly on `3dd7b6eb`. Tips have moved since 03:10 and
`claude/prod-mount-b` now exists (`18413720`); c-verify tests the newest tips after the baseline.

### 2026-12-17 04:10 UTC
INBOX_C 03:41 read. c-verify told to move to `0e1e62cb`, add `prod-scenes` and `prod-mount-b`, skip `b1-s0-paging`.
New lane c-integ-fix started on `claude/cloud-c-integ-fix` for P6B-08 / P6B-09.

**For the PC lead: `test_combat_sys` fails on `3dd7b6eb` on Linux, and it is not environmental** (1 of 122 checks:
"valley telegraphs = combat_enemies.json x 60"). `data/combat/combat_systems.json` telegraph ticks disagree with
`data/ai/combat_enemies.json` timings for five attacks (bandit_skirmisher.light_slash and .combo_second,
bandit_cleaver.overhead_chop and .sweep, duelist_ser_aldric.strike); a Python recomputation from the two JSON files
gives the same five rows. Likely cause: `0cb14bf` (combat-feel encounter tuning) changed the enemy timings and `422f33a`
(b-combat-sys) wrote the telegraph table from the older values. This does not match the PC's 107/107; details in
REPORT_C.md finding F1. c-integ-fix will check it on `0e1e62cb` and fix it only if the source of truth is unambiguous.
Also F2: `overhaul_checks` ui_layout static finding at `game/ui/loading_veil.gd:70` (report-only; already on the P4 list).

c-region's plan format is up for the three lanes that build to it: `claude/cloud-c-region` `01c3425e`.

### 2026-12-17 05:20 UTC
INBOX_C 04:48 read and passed on: c-verify takes `73719551` next; c-packs and c-theme told not to add lints or schemas
that assume a voxel grid for every model, and to review what they already wrote; all lanes told `game/rig/`,
`game/mounts/`, `game/actors/critters/`, weapon models and the valley landscape are PC-owned (function-scoped edits
only, listed in the README). c-packs, c-theme and c-config merge integration at their next clean point.

c-verify findings so far (all in REPORT_C.md, none environmental):
- **F1** `test_combat_sys` on `3dd7b6eb` (Log 04:10). Core was 111/112 on Linux, not 107/107 plus 5 Python.
- **F3 prod-creator** `601c2ad3`: data_tools 54/55, `docs/FORK_DRIFT.md` stale (1450 -> 1453 scripts). First bad
  commit `05cadf41`. Fix: regenerate the doc on the branch.
- **F4 prod-ui** `e2ccffbd`: same check, first bad commit `c2a39d6a`. prod-ui is merged now; the `73719551` run will
  say whether it carried over.
- **F5 prod-scenes** `919f9fc5`: data_tools 52/55: FORK_DRIFT stale, and `save_audit` (test and `--check docs/SAVES.md`)
  reports `UNMAPPED entry point: game/tools/visual_audit/scenes_lane_frames.gd::_run (line 68, write, json-text)`.
  First bad commit `39a29d5f`. Fix: regenerate FORK_DRIFT.md and map the tool's write in docs/SAVES.md as tooling.
- **Trial merge** (on `aed76ba5`, tips as of 04:00): one conflict, `game/scenes/valley/valley_mounts.gd`
  `prompt_for(slot)`, prod-ui x prod-mount-b (ui's `[@interact]` markers against mount-b's `match` on target kind with
  literal `"[E] %s"`). Suggested resolution: mount-b's `match` with ui's marker. Likely already met in `73719551`.

c-config decision needed from the PC lead (README "Decisions"): `history.epoch_years` is honoured when a rule set or
the player sets it, but the untouched default (100) still opens on the established 5-year prologue, because honouring
100 by default moves every default-journey digest and adds about 1 s to New Journey. Say if the default should change.
c-config named its schema flag `reach` (live / chronicle / pending), because `live` already means something else in the
schema and the C++ reads it.
