# Cloud C status

Cloud lead C (headless verification, data packs, theme audit). Brief: `docs/cloud/CLOUD_BRIEF_C.md`.

## Now

| Lane | Branch | Last commit | State | Gates | Frames owed |
|---|---|---|---|---|---|
| c-verify | `claude/cloud-c-verify` | 1fd30d52 | running: `3dd7b6eb` baseline nearly done, then `0e1e62cb`, tips, full profile, trial merge. Report: `docs/cloud/verify/REPORT_C.md` on the branch | `3dd7b6eb`: data_tools 55/55; core in progress with 1 genuine FAIL (`test_combat_sys`, see Log 04:10) | none |
| c-integ-fix | `claude/cloud-c-integ-fix` | (none yet) | started 04:10 from INBOX_C 03:41: P6B-08 / P6B-09 cause and fix; also the `test_combat_sys` table mismatch | - | tbd |
| c-config | `claude/cloud-c-config` | (not pushed yet) | running: default-fed stores first | - | tbd |
| c-region | `claude/cloud-c-region` | 01c3425e | running: **plan format v1 pushed** (`docs/slice/region/PLAN_FORMAT.md`, skeleton planner, validator); filling in river, hamlets, roads, biomes | - | none |
| c-packs | `claude/cloud-c-packs` | 2e2d8f49 | running: resolver built; migrated so far MatterRegistry, MonsterData, PeopleData, CombatData; more in progress | pending full run | none |
| c-theme | `claude/cloud-c-theme` | 71ec3a1a | running: audit and baselined `tools/theme_lint` pushed; fixing planner / `game/core/` cases | pending full run | tbd |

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
