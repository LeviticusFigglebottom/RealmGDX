# Fork drift report

`tools/fork_drift/fork_drift.py` finds GDScript files that were copied into more than one Godot project and shows how far the copies have drifted apart. It is the worklist for folding the M4–M8 spikes back into `game/`.

It is read-only. It writes nothing into the repo except the paths you pass with `--out`, `--json` or `--write-doc`. Python 3.11+, standard library only (pytest for the tests).

## What it does

1. **Finds the projects.** `game/` and every `spikes/*/` folder that has a `project.godot`.
2. **Collects the scripts.** Every `*.gd` file in those projects. Paths with a `tests/`, `.godot/`, `bin/`, `results/`, `reference/` or `analysis/` folder are skipped.
3. **Groups copies by file name.** A name counts as *shared* when it appears in two or more projects.
4. **Compares the copies** of each shared name:
   - **Exact versions:** distinct file bytes.
   - **Normalized versions:** distinct contents after removing comments (`#` and `##` outside strings), trailing whitespace, blank lines and CRLF. Indentation is kept.
   - **Labels:** `N1`, `N2` ... are normalized versions, most copies first. `N1a`, `N1b` ... are exact-bytes variants inside one normalized version. So `N1a` vs `N1b` means "only whitespace or comments differ".
   - **Changed lines:** added + removed normalized lines (Python `difflib`) between a copy and the most common version. The name's drift score is the largest of these.
   - **Status:** `identical`, `whitespace/comments only`, or `diverged`.
5. **Dates each copy** with `git log -1 --format=%cI -- <path>`. When git is missing, the folder is not a repo, or a file has no history, the date is `unknown` and the tool carries on. In a shallow clone, a date from the clone's boundary commit is marked `(shallow floor)`: the real last change may be older.
6. **Proposes a canonical copy** for each name:
   - `game`: the `game/` copy, when it is equal to or newer than every other copy.
   - `newest`: otherwise the newest copy by git date.
   - `newest-common`: copies tie on date; the one whose content is most common wins.
   - `newest-path`: copies tie on date and on how common they are; the first path wins.
   - `game-nodates` / `common-nodates`: no git dates at all.
   - `+game-twin` is added when the pick is a spike but `game/` holds the very same bytes; the `game/` copy is named instead.
   - **Confidence** is `low` when the pick came down to path order, had no date, or rests on a shallow-floor date. Check those by hand.
7. **Flags `class_name` collisions:** different file names that declare the same `class_name`, anywhere across the projects. They are reported, never failed. A collision inside one project is marked, because Godot refuses to load that.

Git dates say when a copy was last *committed*, not when its content was written. A spike that copied a file in a big merge looks "newer" than the file it copied. The canonical column is a proposal, not a verdict.

## How to run it

From the repo root:

```bash
# full Markdown + JSON report
python3 -I tools/fork_drift/fork_drift.py --root . --out /tmp/drift.md --json /tmp/drift.json

# is the summary block below still current? (exit 1 = stale)
python3 -I tools/fork_drift/fork_drift.py --root . --check docs/FORK_DRIFT.md

# refresh the summary and top-drift blocks below
python3 -I tools/fork_drift/fork_drift.py --root . --write-doc docs/FORK_DRIFT.md

# tests
PYTHONDONTWRITEBYTECODE=1 python3 -m pytest -q -p no:cacheprovider tools/fork_drift/tests
```

Other flags: `--no-git` skips the dates, `--quiet` prints only errors and `--check` results.

Exit codes: `0` done (and the doc is fresh), `1` the doc's summary block is stale or missing, `2` the inputs or the doc could not be read.

The report has five parts: Summary, Most drifted names, class_name collisions, Canonical-owner map (proposal), and Per-name detail (every copy with its version, date, changed lines against the most common version, and against the proposed canonical copy). The JSON holds the same data plus a plain `canonical_map` object (`name -> path`).

## Summary

`--check` compares only this block. It holds counts that do not depend on git, so it gives the same answer on a shallow clone, a full clone, or a machine without git. It skips the row of GDScript files scanned, because that total moves with every new script in any one project; every shared-name and drift row is still checked. `--write-doc` writes all rows.

<!-- fork_drift:summary:start -->
| Count | What |
|---:|---|
| 24 | Godot projects scanned (game/ + spikes/* with project.godot) |
| 1633 | GDScript files scanned (tests/, .godot/, bin/, results/, reference/, analysis/ skipped) |
| 214 | Script names copied into more than one project |
| 796 | Copies of those names |
| 46 | Names whose copies are all byte-identical |
| 168 | Names with more than one exact-bytes version |
| 12 | ... of which differ only in whitespace / comments |
| 156 | Names with more than one version after normalizing (real drift) |
| 1 | class_name collisions (one class_name, different file names) |
<!-- fork_drift:summary:end -->

## Most drifted names

Regenerated by `--write-doc`, but not checked by `--check`, so editing a copy does not make CI fail.

<!-- fork_drift:top:start -->
| # | Script | Copies | Exact versions | Normalized versions | Max changed lines vs most common |
|---:|---|---:|---:|---:|---:|
| 1 | `dungeon.gd` | 4 | 4 | 4 | 1810 |
| 2 | `simple_craft_sim.gd` | 2 | 2 | 2 | 1383 |
| 3 | `player_controller.gd` | 3 | 3 | 3 | 1348 |
| 4 | `rig_actor.gd` | 4 | 4 | 4 | 1321 |
| 5 | `trial_sim.gd` | 2 | 2 | 2 | 1188 |
| 6 | `view_model.gd` | 3 | 2 | 2 | 1165 |
| 7 | `rig_animator.gd` | 5 | 4 | 4 | 1033 |
| 8 | `underworld_sim.gd` | 2 | 2 | 2 | 929 |
| 9 | `cottage_builder.gd` | 9 | 5 | 5 | 898 |
| 10 | `render_sheets.gd` | 3 | 3 | 3 | 841 |
| 11 | `dungeon_grammar.gd` | 2 | 2 | 2 | 840 |
| 12 | `dungeon_builder.gd` | 10 | 6 | 5 | 805 |
| 13 | `valley_surfaces.gd` | 2 | 2 | 2 | 770 |
| 14 | `faction_ledger.gd` | 2 | 2 | 2 | 757 |
| 15 | `m4_structure_builder.gd` | 2 | 2 | 2 | 754 |
<!-- fork_drift:top:end -->

## Things worth knowing (2026-12-13, commit 7407d23)

- **The one `class_name` collision** is `RigArena`: `game/rig/rig_arena.gd` and `spikes/hamlet/rig/rig_arena.gd` against `spikes/rig/scenes/rig/arena.gd`. Pick one owner and one file name before the rig code is shared again.
- **The fall-through fix** (docs/BACKLOG.md, "Fall-through (fixed in spikes/rig; M2 must port)") is the known drift case. `rig_village.gd` has two normalized versions (434 changed lines) and `rig_actor.gd` has four (up to 745). In both, the `game/` copy is not the `spikes/rig` copy. `game/actors/player/rig_village.gd` has the kill plane, `collision_ready_at` and the edge walls, and `game/actors/player/collision_stream.gd` holds the chunked collision build, so the fix looks ported in a reworked form. Read the per-name detail for both before treating either side as canonical.
- **Dates verified on full PC clone (2026-12-13, commit 7407d23).** Rerunning `--write-doc` on the full clone cleared all 279 shallow-floor dates (`0` shallow dates) and reduced low-confidence picks from 64 (16 diverged) down to **5** (all 5 tied on the M3 hamlet merge `4b4e176`: `plan_rng.gd` → folds into `game/core/rng.gd`; `npc_assembler.gd`, `villager_body_builder.gd`, `cottage_condition.gd` → `spikes/hamlet` copies win; `perf_c.gd` → stays in M0/M1 test spikes).

## How to use this before integration

For each diverged name, most drifted first:

1. **Pick the canonical copy.** Start from the proposal. Read the per-name detail: which copies are `whitespace/comments only` (free to delete), and how many changed lines each other copy has against the proposal. Where a spike has real fixes the proposal lacks, merge them into the canonical copy first.
2. **Move it to the shared core in `game/`.** One owner path per script (for example `game/core/...`, `game/world/...`). Settle any `class_name` collision here: one name, one file.
3. **Delete the forks.** Point each spike at the `game/` copy, or leave the spike frozen and say so, then delete its copy. Re-run the tool: the name should drop out of the diverged count. Run `--write-doc` and commit the refreshed summary.

Byte-identical names (57 today) need only step 2 and step 3.

## CI

Add this one line to `tools/ci/data_tools_ci.sh` (this job does not edit `tools/ci`). It runs both the test suite and the freshness check, using the script's existing `gate` helper and `$PY`:

```bash
gate "fork_drift tests + doc check" bash -c "$PY -m pytest -q -p no:cacheprovider tools/fork_drift/tests && $PY -I -B tools/fork_drift/fork_drift.py --root . --no-git --quiet --check docs/FORK_DRIFT.md"
```

`--no-git` keeps the CI step fast and independent of clone depth; the checked counts do not use dates. The script already exports `PYTHONDONTWRITEBYTECODE=1`, so no `__pycache__` is left behind.
