# Overhaul quality checks

Automated versions of the gates in the visual, feel and living-world overhaul handoff. Each check prints
PASS, FAIL or NEEDS_PC (it needs a Godot probe run on the Windows PC and none was supplied).

| Check | What it measures | Limit | Where it runs |
|---|---|---|---|
| `rig_scale` | Literal non-uniform scales on character rigs (`.gd` assignments, `.tscn` transforms) | 0 | anywhere (static) |
| `gear_clearance` | How deep each weapon and shield sinks into the arms, torso and head across idle, walk, sprint, block, parry, bow draw, staff cast, light and heavy swing (10 frames each); soft-shaded or too heavy gear meshes; `Craft_*` overlays on the default body | 1 voxel (shield into torso: 0); 0 soft-shaded triangles, 3,000 triangles an item; 0 overlays | PC probe |
| `ground_confetti` | Single-voxel islands and 2-4 voxel specks resting on the ground, single-column terrain bumps; fine-step share reported | 0 islands, 0 bumps, <= 1 speck per 100 m2 in the worst 128 m tile | PC probe |
| `road_vignettes` | Spacing of roadside vignettes along each road outside Belorgard, merged within 10 m, within 25 m of the road; same type repeated | gaps 45-75 m (25-75 m within 300 m of a settlement edge, World spec 5.2), no repeat within 150 m | anywhere (static layout: literal road, landmark and combat tables plus the world grammar's seeded plan `docs/world-grammar/valley_plan_seed1.json`) or the headless `world_layout_probe.gd` (runtime layout) |
| `perf_budget` | Max and p95 draw calls, p50 frame time, 1% low FPS over a fixed camera path at 1920x1080 | <= 350 draw calls, >= 60 FPS 1% low | PC probe (windowed) |
| `ui_layout` | Static: rotated text, full-rect drawing panels outside the allow list (title, map, journal, dimmers ...), autowrapped labels that get no width. Runtime: rects within 20 px of the edge, sibling overlap, full-screen cover, the merchant bark's height and line count, at 1280x720, 1920x1080, 2560x1080, 3840x2160 | 0 of each; bark 1 line, <= 48 px at 1080p | static anywhere, runtime PC probe |

Limits live in `config.json`. A deliberate full-rect panel or similar can be accepted in code review with a
trailing `# overhaul-ok: <reason>` comment on its line.

## Running

```
python3 -m pip install -r tools/overhaul_checks/requirements.txt
python3 tools/overhaul_checks/run_checks.py                     # report only, writes summary.md / summary.json to /tmp/overhaul_checks
python3 tools/overhaul_checks/run_checks.py --strict            # exit 1 on any FAIL
```

On the PC (Git Bash), with Godot 4.8:

```
GODOT=/c/Users/<user>/Tools/godot-4.8-beta5/<godot exe> bash tools/overhaul_checks/run_probes.sh
```

That runs the five probes in `game/tests/overhaul_checks/` (under `tests/` so release exports, fork_drift
and save_audit leave them out, like the other verification scripts there) into a temp folder, then
`run_checks.py --probe-dir <folder> --strict --require-probes`, which fails on any FAIL and on any check that
got no probe data. Each check also runs alone, e.g.
`python3 tools/overhaul_checks/gear_clearance.py <folder>/gear_clearance.json`.

CI (`.github/workflows/overhaul_checks.yml`, `tools/ci/overhaul_checks_ci.sh`) runs the unit tests as a
blocking gate and the checks report-only. Set the repository variable `OVERHAUL_CHECKS_STRICT=1` to make a
FAIL fail the job. The probe checks show NEEDS_PC in CI because the game's GDExtensions are Windows-only.

## Conventions the overhaul should keep

- Roadside vignettes join the node group `roadside_vignette` with meta `vignette_type`, so
  `world_layout_probe.gd` can see props placed at run time.
- New full-screen menus that are meant to be full screen use a name the allow list matches, or carry
  `# overhaul-ok:`; new screens can be listed for the UI probe through `overhaul_probe_screens()`,
  `overhaul_probe_open(name)` and `overhaul_probe_close(name)` on the valley scene.
- Probes write dumps with `PackedByteArray.compress(FileAccess.COMPRESSION_GZIP)`, never
  `FileAccess.open_compressed`.

## Tests

```
python3 -B -m pytest -q -p no:cacheprovider tools/overhaul_checks/tests
```

Run this suite on its own: the tools' test folders each load their modules under unique names and have no
`conftest.py`, so suites must not be mixed in one pytest call.
