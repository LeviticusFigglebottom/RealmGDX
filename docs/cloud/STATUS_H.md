# Cloud H status: the three lanes' own failing checks

Cloud H is a cloud thread working from the user's main channel while the lead is paused. It never pushes integration, main or a lane branch.
These are the three lane-owned items `STATUS_E.md` listed (section 4). Each fix branch starts at that lane's head, so the lane can fast-forward to it.

## Now
Updated 2026-12-17 15:52 UTC, on integration `5c7e1292`.

| Lane | Lane head | Fix branch | Commits | Merge | GitHub data_tools on the fix |
|---|---|---|---|---|---|
| perf | `0341b5eb` | `claude/project-thread-vx9ycs-perf` | d8167dab | **fast-forward** prod-perf to it | 54/55: save_audit green; only fork_drift (shared, below) |
| combat-anim | `075bf48b` | `claude/project-thread-vx9ycs-combat-anim` | 75e9d34e | **fast-forward** prod-combat-anim to it | save_audit green; fork_drift + the numpy items (ui_art, gear_grids, ai_props) still red: the lane predates integration `5cbd11a5` |
| weapons | `b25a21f6` | `claude/project-thread-vx9ycs-weapons` | ae31687a, cff92b75 | **fast-forward** prod-weapons to it (the head says WIP, not to be merged into integration yet; this only fixes its checks) | 54/55: gear_grids tests 24/24, export --check PASS; only fork_drift |

datalint and overhaul_checks are green on all three fix heads. The last red, fork_drift, is the shared row that
`claude/project-thread-j29d3b` (`aeaa3fa0`) fixes: with that fork_drift.py, all three fix trees read "fresh".
So: merge j29d3b into integration, then each lane merges its fix branch and integration.

## What each fix is
- **perf** (`d8167dab`, docs/SAVES.md only). Not a rename: the manifest write moved from `tools/perf/bake_shipped_cache.gd`
  (which now only calls it) into `tools/perf/shipped_bake.gd::bake`. The row now names shipped_bake.gd, same target `none:tooling`.
- **combat-anim** (`75e9d34e`, docs/SAVES.md only). Rows for `game/rig/figure/tools/figure_stage.gd` and `head_stage.gd`,
  copied word for word, in the same place, from prod-people `24fab8d5`, so the two lanes merge without a clash.
- **weapons, the two blade tests** (`ae31687a`, test file only). `dbf3b758` (one-fist grips) moved the blades; the tests still
  sampled the old heights. The facet test looked for points at z = 46.0 (the old second width station; now 41.5) and found
  none; it reads the station from the form now. The taper test sampled the dagger at 52.6 cm, above its new tip (51);
  its heights are the same three places on the new blade (30, 41, 50.3). No forms changed.
- **weapons, the stale export** (`cff92b75`, gear_facets.py + the export). The export was not stale on the lane's machine:
  GitHub (Python 3.11, numpy 2.4.6) wrote a different file. Only the halberd's gilt line differed (silvered and masterwork
  mesh), in the order of its triangles. Its outline is symmetric, so earclip had ears of equal cut length and
  `np.linalg.norm` broke the tie in the last bit differently per numpy build and CPU (it arrived with `b25a21f6`;
  `dbf3b758` exported the same on both). earclip now uses `math.hypot` rounded to 1e-9, so the first ear wins everywhere.
  Re-exported: one mesh line changes, same faces, in the order GitHub already produced.

## Checks (cloud, Python 3.13)
- perf: data_tools 54/55 (fork_drift only); save_audit --check OK, pytest 47 + 1 skip.
- combat-anim: data_tools 54/55 (fork_drift only); save_audit --check OK.
- weapons: data_tools 54/55 (fork_drift only); gear_grids + ai_props pytest 357/357; gear_grids check 0 errors.
- Trial merge of perf's fix with j29d3b: clean, fork_drift fresh, save_audit OK. combat-anim and weapons clash with
  integration in their own files (player_controller.gd, horse_body.gd, STYLE_RULES.md), not in anything these fixes touch.

## For the lead
- Lanes on the PC: `git merge --ff-only origin/claude/project-thread-vx9ycs-<lane>` from each lane branch (all three are
  strict descendants of the lane heads above). If a lane moved on since, a normal merge is fine: the fixes touch SAVES.md
  rows, one test file, gear_facets.py earclip and voxel_gear_volumes.json.
- Weapons: if the weapons lane re-exports gear before merging, take its export after this fix (the earclip change), or
  run `python3 tools/gear_grids/gear_grids.py export` once on top.
