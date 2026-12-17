# Cloud E status: GitHub checks

Cloud E is a cloud thread working from the user's main channel. It never pushes integration, main or a lane branch.

## Now
Updated 2026-12-17 14:40 UTC, on integration `5c7e1292`.

| What | Branch | Commit | State | Checks |
|---|---|---|---|---|
| Earlier E fixes (ci-fixes, grounding, older suites) | `claude/cloud-ci-fixes`, `claude/cloud-e-grounding`, `claude/project-thread-qke5fc` | 6085eaf7, 2b899243, 8e56583d | **already in integration** (5cbd11a5, 11bc98df, 2bfeb8f8); nothing to rebase | n/a |
| datalint R108 + fork_drift check | `claude/project-thread-j29d3b` | aeaa3fa0 (two commits on `5c7e1292`) | **ready to merge** into integration | GitHub on aeaa3fa0: datalint, data_tools (55/55), overhaul_checks all success |

## What failed on GitHub this morning, and why

1. **datalint, red on integration `5c7e1292` and on prod-creatures since 06:42 UTC** (also first-look, which merged it).
   15 x R108 "unknown species token": `data/ai/yard_animals.json` and `data/ai/mounts.json` now name animal-kit bodies
   (`data/creatures/<id>.json`: hen, dog, horse ...), and R108 only looked in `monsters/species.json`.
   Fix `7cafa68a`: R108 also accepts the animal kit's body ids; an unknown one still fails (two new fixture cases).
2. **data_tools "fork_drift doc check", red on almost every lane push.** The one row that moves is the plain total of
   GDScript files scanned, which changes with every new script in any project. Fix `aeaa3fa0`: `--check` leaves that row
   out; every shared-name and drift row is still checked; `--write-doc` still writes it. FORK_DRIFT.md says so.
3. **data_tools "ui_art" (numpy missing)** on lanes that have not merged integration since `5cbd11a5`:
   combat-anim, combat-feel, creator, mount-b, ui. Goes away when they merge integration.
4. **Lane-owned, not touched by E** (each lane's own fix):
   - prod-perf `0341b5eb`: save_audit. `game/tools/perf/shipped_bake.gd::bake` has no row in docs/SAVES.md, and the row
     for `game/tools/perf/bake_shipped_cache.gd` (line 409) matches nothing; looks like a rename, so rename the row.
   - prod-combat-anim `075bf48b`: save_audit. `game/rig/figure/tools/figure_stage.gd::_run` and `head_stage.gd::_run`
     (binary writes) need SAVES.md rows.
   - prod-weapons `b25a21f6`: gear_grids. Export is stale (`--check`), and two tests break on the new blades
     (`test_blades_taper_and_are_thin` index 43 out of bounds for size 42; `test_blade_facets_close_on_a_true_edge_and_point`
     argmin of empty sequence).

## Merge order for the lead
1. `claude/project-thread-j29d3b` @ `aeaa3fa0` into `claude/overhaul-integration` (fast-forward from `5c7e1292`).
2. Lanes merge integration after that; most lane data_tools and datalint reds then clear. The three lane-owned items above stay.
