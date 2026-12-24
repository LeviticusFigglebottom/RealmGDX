# Cloud E status: GitHub checks

Cloud E is a cloud thread working from the user's main channel. It never pushes integration, main or a lane branch.

## Handoff (2026-12-24 ~01:30 UTC)

Read this first. Everything below "## Now" is history. Cloud E never pushes a trunk, cloud-z-all, the hub's CI or a lane branch.

### Branches (all pushed; full shas)
| Branch | Sha | Base | State |
| --- | --- | --- | --- |
| `claude/project-thread-j29d3b` (checks fix) | `4de45050c81e341e735eca2d9aa8bfb7613a064a` | `claude/one` `37ceeb02` | **READY, not merged.** = claude/one + merge of 505e1634 (eb3bfda4 `#include <algorithm>` in chronicle tests plots_test.cpp and rise_test.cpp; 505e1634 DIALOGUE.md totals) + 4de45050 doc counts (BIOMES.md 37 with the country off, as 745024fc made it; DIALOGUE.md fragments 4,044 and three file rows). Local: datalint 0 errors, doccounts 93 tagged 0 stale. GitHub runs not started yet (2,345 runs queued repo-wide at 01:30 UTC); 505e1634 alone passed all four. Merges cleanly into `claude/cloud-z-next5` e8bf19df too |

### Open steps for the next lead
1. Merge `claude/project-thread-j29d3b` (4de45050) into `claude/one` (fast-forward), then into `claude/cloud-z-next5`. New cloud branches tonight start from one/next5 and fail datalint (doc counts) and chronicle (plots, rise build on Linux) until they have it.
2. Hub CI: every `claude/cloud-hub` push fails data_tools (ui_art: numpy missing), because the hub's tree is integration of Dec 15. On cloud-hub, run
   `git checkout origin/claude/overhaul-integration -- .github/workflows/data_tools.yml tools/ui_art/requirements.txt`, then commit.
   Better still, give the hub's four workflows `paths-ignore: ['docs/cloud/**']`: each mailbox push starts three runs, and the queue stood at 2,345 runs tonight.
3. R104 `forge_iron` / `joined_into` lines are warnings, not errors; leave them to the lines' owners.

## Now" is history. Cloud E never pushes integration, main, cloud-z-all, the hub's CI or a lane branch.

### Branches (all pushed; full shas)
| Branch | Sha | Base | State |
| --- | --- | --- | --- |
| `claude/project-thread-j29d3b` (checks fix) | `505e16346712259b03c7904ed4a182c7a6ec43ec` | cloud-z-all `8ad22a4b` | **READY, not merged.** Two commits: eb3bfda4 `#include <algorithm>` in chronicle tests plots_test.cpp and rise_test.cpp; 505e1634 docs/DIALOGUE.md totals 810 symbols / 3,856 fragments + town.json row. GitHub on it: datalint, data_tools, chronicle, overhaul_checks all success. Merges cleanly into cloud-z-all `fbef1350` (checked 15:58 UTC) |
| (Dec 17) same branch at `aeaa3fa0` | — | integration 5c7e1292 | merged into integration (datalint R108 animal-kit species; fork_drift check skips the file total) |

### Open steps for the next lead
1. Merge `claude/project-thread-j29d3b` (505e1634) into `claude/cloud-z-all`. Until then cloud-z-all and every branch cut from it fail datalint (DIALOGUE.md totals) and chronicle (plots, rise build on Linux).
2. Hub CI: every `claude/cloud-hub` push fails data_tools (ui_art: numpy missing), because the hub's tree is integration of Dec 15. On cloud-hub, run
   `git checkout origin/claude/overhaul-integration -- .github/workflows/data_tools.yml tools/ui_art/requirements.txt`, then commit.
   (Or give the hub's workflows `paths-ignore: ['docs/cloud/**']`.) Not done by E: it changes the shared mailbox's CI.
3. Lane-owned reds seen today, not touched by E: prod-perf-visit and prod-perf-engine data_tools.

## Now
Updated 2026-12-22 13:55 UTC. The Dec 17 fix (`aeaa3fa0`) is in integration; integration `ff0909c1` is green on all four checks.

| What | Branch | Commit | State | Checks |
|---|---|---|---|---|
| chronicle include + DIALOGUE.md totals, on `claude/cloud-z-all` `8ad22a4b` | `claude/project-thread-j29d3b` | 505e1634 (eb3bfda4, 505e1634) | **ready to merge into `claude/cloud-z-all`** (fast-forward from `8ad22a4b`) | GitHub on 505e1634: datalint, data_tools, chronicle, overhaul_checks all success |

## Dec 22: what fails on GitHub, and why

1. **chronicle "plots" and "rise", on cloud-z-all and every branch cut from it** (sk-wits, voice-lint, controls-words ...).
   Build error on the Linux runner: `plots_test.cpp` and `rise_test.cpp` use std::sort / std::binary_search without
   `#include <algorithm>` (MSVC lets it pass). Fix `eb3bfda4`. Linux: plots ALL PASS, rise ok.
2. **datalint (doccounts), on cloud-z-all and every branch cut from it** (voice-*, db-bots, controls-pad, country-enc ...).
   `docs/DIALOGUE.md` totals said 693 symbols / 3,522 fragments; the pack has 810 / 3,856 since `town.json` (P1 town talk).
   Fix `505e1634`: totals and a town.json row. doccounts 93 tagged, 0 stale.
3. **data_tools "ui_art" (numpy missing), on every `claude/cloud-hub` push.** The hub's tree is integration of Dec 15
   (`528b6844`) plus docs, so its data_tools.yml never got the ui_art install. Not fixed here. Two-file fix for whoever owns
   the hub: `git checkout origin/claude/overhaul-integration -- .github/workflows/data_tools.yml tools/ui_art/requirements.txt`
   on cloud-hub, then commit. (Or add `paths-ignore: ['docs/cloud/**']` to the push triggers.)

After merging 505e1634 into cloud-z-all, branches cut from it go green once they merge cloud-z-all again.

## Dec 17 (done)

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
