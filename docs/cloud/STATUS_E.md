# Cloud E status: GitHub checks

Cloud E is a cloud thread working from the user's main channel. It never pushes integration, main or a lane branch.

## Handoff (2026-12-27 ~13:45 UTC)

Read this first. Everything below "## Now" is history. Cloud E never pushes a trunk, a batch, the hub's CI or a lane branch.

**Update Jan 2, for the new lead:** `claude/project-thread-j29d3b` is at `8660ad21eba34b193619dd20c1d44792e6f2ddad` = Z's preview head `claude/cloud-z-p4-2b` `c8fdc7b2` + two fixes that head fails on GitHub: the DIALOGUE.md counts (9 stale) and `var here: Array[int]` in `game/core/workers_end.gd` (op_lint). datalint and overhaul_checks pass on it; data_tools was still running when I wrote this.
- Base new work on the preview head or newer; it holds the repair base `fed5ee5c`. `cloud-gt6-runner`, `cloud-gt3-runner` and `cloud-gt4-tools` lack it.
- `cloud-gt4-map-pins` and `cloud-gt4-night-cures` add their own: the chronicle Windows DLLs need a rebuild on the PC (dll_lint D1), op_lint on `world/grammar/voxel_craft.gd::boundary_piece`, theme_lint T01 (a palette colour in `heard_mark.gd`, `scale_mark.gd`, `journal_screen.gd:833`, the rule `books` in `player_screens_host.gd`), and their own DIALOGUE counts.

**Update Dec 27:** the fix is now `ddcd5457774277663ce3c831316707c1bcae273e` = `claude/fix-playtest3-logic` at `95fd850f` + the checks fix (ffmpeg for the audio gates, DIALOGUE.md counts, data_tools `timeout-minutes: 45`). Fast-forward of fix-playtest3-logic. Locally datalint 0 errors, doccounts 95 tagged 0 stale. On ccfab41f (the same fix on cloud-z-final) GitHub ran data_tools 110/112 in 2,327 s; the two left were test_list_guard, which 95fd850f fixes. Still red on fix-playtest3-logic, its own: l10n literal_lint L401, five new player-facing strings in game/scenes/inn/inn_bubble.gd:1174 and game/scenes/valley/valley_errand_talk.gd:192, 212, 217 (put them in game/ui/strings/en_ui.json).

### Branches (all pushed; full shas)
| Branch | Sha | Base | State |
| --- | --- | --- | --- |
| `claude/project-thread-j29d3b` (follow-up) | `1e0e66397ad5219c9bfa4274b8717ad841507c0e` | `claude/cloud-z-batch10` `6f17d837` | **READY, not merged; fast-forward of batch 10 at 6f17d837.** = batch 10 + d3c2271f (data_tools installs ffmpeg; DIALOGUE.md counts) + 1e0e6639 (DIALOGUE.md on batch 10: 935 symbols / 5,693 fragments, people.json row, the dead `people.pole_phrase` tag now `people.trait_gossip`). GitHub: datalint, chronicle, overhaul_checks success; data_tools 108/112 (batch 10 alone: 104/112) |

### Open steps for the next lead
1. Take `claude/project-thread-j29d3b` (1e0e6639) into `claude/cloud-z-batch10` (fast-forward if batch 10 has not moved). It clears datalint and the four audio gates. Not batch 9 (closed).
2. Batch 10's own reds, left to their lanes:
   - input_lint tests + key_text_lint (K02): `data/stories/lines/beams.json:455` and `data/themes/prehistoric/stories/lines/beams.json:224`, "goes on holding the end of the beam", read as the key name End. Reword, or teach K02 that "the end of" is not a key.
   - op_lint tests + check: `game/scenes/valley/living_valley.gd` now has 5 kept lambdas against a baseline of 4 (lines 1518, 1527, 4229, 5242, 5268); one is new. Rewrite it as the lint's head says, or raise the baseline on purpose.
3. data_tools now takes 1,500-1,600 s of its 1,800 s limit; one slow runner will cancel it again. Raise `timeout-minutes` to 45 or split the job.
4. DIALOGUE.md counts go stale whenever a branch adds lines: run `python3 tools/doccounts/doccounts.py` before pushing new lines.

## Now" is history. Cloud E never pushes a trunk, cloud-z-all, the hub's CI or a lane branch.

Done by the lead: `claude/one` = b7919ac0 (all four checks green), `claude/cloud-z-next5` has it (c51d725a), hub data_tools installs ui_art.

### Branches (all pushed; full shas)
| Branch | Sha | Base | State |
| --- | --- | --- | --- |
| `claude/project-thread-j29d3b` (follow-up) | `d3c2271f01ffef3b8d6fde5f942510ba6671bb56` | `claude/cloud-z-next5` `c51d725a` | **READY, not merged; fast-forward of cloud-z-next5.** bdf8227e: data_tools.yml installs ffmpeg (audio_audit, audio_synth kit, level_audit, music_synth failed without it). d3c2271f: DIALOGUE.md counts 846 symbols / 4,225 fragments (seven rows). GitHub on d3c2271f: datalint, data_tools, chronicle, overhaul_checks all success |

### Open steps for the next lead
1. Fast-forward `claude/cloud-z-next5` to `claude/project-thread-j29d3b` (d3c2271f); take it into `claude/one` when next5 goes there.
2. Branches cut from cloud-z-next5 go green once they merge it again. DIALOGUE.md counts go stale whenever a branch adds lines: run `python3 tools/doccounts/doccounts.py` before pushing new lines.
3. Optional: `paths-ignore: ['docs/cloud/**']` on the hub's workflows, so mailbox pushes stop starting check runs.

## Now" is history. Cloud E never pushes a trunk, cloud-z-all, the hub's CI or a lane branch.

### Branches (all pushed; full shas)
| Branch | Sha | Base | State |
| --- | --- | --- | --- |
| `claude/project-thread-j29d3b` (checks fix) | `b7919ac0ae3fdb382da84a76b34442e8baf3a5cb` | `claude/one` `37ceeb02` | **READY, not merged.** = claude/one + merge of 505e1634 (chronicle test includes; DIALOGUE.md totals) + 4de45050 (BIOMES.md 37 with the country off; DIALOGUE.md fragments) + b7919ac0 (data_tools job limit 15 -> 30 minutes: four of the last five data_tools runs on claude/one were cancelled at 15 minutes with every gate so far passing). GitHub: datalint, overhaul_checks, data_tools (99/99, 690 s) success on b7919ac0; chronicle success on 4de45050. Merges cleanly into `claude/cloud-z-next5` 51f024dd |

### Open steps for the next lead
1. Merge `claude/project-thread-j29d3b` (b7919ac0) into `claude/one` (fast-forward), then into `claude/cloud-z-next5`. New cloud branches tonight start from one/next5 and fail datalint (doc counts) and chronicle (plots, rise build on Linux) until they have it.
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
