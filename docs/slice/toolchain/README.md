# Lane 0: Linux headless toolchain

Branch `claude/cloud-toolchain` (from `claude/overhaul-integration`). Gives a Linux container everything the
repo's headless suites need: both native GDExtensions built for `linux.x86_64`, the official Godot 4.8-beta5
Linux binary, an import of `game/`, and a Linux twin of the core headless CI runner.

## Use

```bash
git fetch origin claude/cloud-toolchain && git merge --no-edit origin/claude/cloud-toolchain
bash tools/ci/cloud_linux_toolchain.sh          # prints the godot path; [--repo PATH] [--no-import] [--jobs N] [--force-rebuild]
bash tools/ci/run_godot_headless_ci.sh          # core list, 23 steps; see --help
bash tools/ci/run_godot_headless_ci.sh --list   # what would run
bash tools/ci/run_godot_headless_ci.sh --only test_step0 --skip-python   # one suite
/home/user/.cache/realmgdx-cloud/godot/godot --headless --path game --script res://path/to/test.gd
```

`cloud_linux_toolchain.sh` (idempotent, cached under `${REALMGDX_CLOUD_CACHE:-/home/user/.cache/realmgdx-cloud}`):

1. installs `scons` with pip if missing;
2. clones godot-cpp into `$CACHE/godot-cpp-src` and checks out the pinned commit;
3. builds `realm_voxel` (gdx/) and `chronicle` (chronicle/gdx/, staged exactly like `chronicle/gdx/build.sh`) with
   `scons platform=linux target=template_debug custom_api_file=extension_api.json` in `$CACHE/build/<name>/w`.
   Outputs are stored as `$CACHE/out/<name>-<hash>/<name>.linux.template_debug.x86_64.so`, where the hash covers
   every source file, the SConstruct, `gdx/extension_api.json`, the godot-cpp commit and the g++ version, so a
   checkout with unchanged sources reuses the cached `.so` without running scons, and a lane that edits
   `gdx/src` gets its own rebuild. `$CACHE/scons-cache` is an SCons `CacheDir`;
4. downloads Godot 4.8-beta5 into a fresh directory, checks it against the release's `SHA512-SUMS.txt`, and
   exposes it as `$CACHE/godot/godot`;
5. steps 1-4 run under `flock $CACHE/toolchain.lock`, so concurrent runs from several worktrees are safe;
6. copies the two `.so` files into `<repo>/game/bin/` (gitignored: `game/bin/*.so`);
7. runs `godot --headless --path game --import` (log: `game/.godot/cloud_import.log`). Fails on timeout,
   crash (signal), or any "Can't open dynamic library" / "GDExtension dynamic library not found" line. A nonzero
   exit without those is reported as a warning (it was 0 in every run here);
8. lists the `*.import` / `*.uid` files the import generated but the repo does not track
   (`game/.godot/cloud_generated_untracked.txt`, 992 on this base). **Do not commit them** (stage by name);
9. native smoke: a throwaway script checks `VoxelWorld, VoxelVolume, TerrainStreamer, VoxelNav, MatterSim,
   Chronicle, ChronicleView` are registered, else it fails;
10. touches `$CACHE/READY` and prints the godot path.

`run_godot_headless_ci.sh` parses `tools/ci/run_godot_headless_ci.ps1` at run time (the `$godotSuites`,
full-profile `$godotSuites +=` and `$pythonChecks` tables), so a row added to the .ps1 runs on Linux too; it
errors out if it meets a row it cannot parse. Pass/fail is the .ps1's: exit code 0 of
`godot --headless --path game --script <res://...>` (or of `python3 <args>` from the repo root). Order is the
.ps1's (Python checks, then core suites). Options mirror the .ps1: `--profile core|full`, `--skip-python`,
`--fail-fast`, `--python`; plus `--list`, `--only SUBSTR` (repeatable, matches name or script path),
`--godot PATH`, `--logs DIR`, `-q`. The .ps1 has no timeout; Linux adds a per-test hang guard
(`--timeout`, default 900 s, counted as FAIL exit 124). Prints PASS/FAIL per test, a table, `N/M passed`, and
exits 1 on any failure.

## Versions

| Piece | Version |
|---|---|
| Godot | `Godot_v4.8-beta5_linux.x86_64` (4.8.beta5.official.a661dfdbc), SHA512 verified against the release's `SHA512-SUMS.txt` |
| godot-cpp | `c83a65144f01ad65b4fbbca76f1a4108d2fca1f2` (master, "gdextension: Sync with upstream commit a661dfdbc (4.8-beta5)": the same engine commit as the binary). Its `gdextension/extension_api-4-8.json` is byte-identical to the repo's `gdx/extension_api.json`; the build still passes `custom_api_file=extension_api.json` |
| Compiler | g++ (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0, x86_64 |
| SCons | 4.11.1 (pip) |
| Python | 3.13 (Pillow 13.0.0, numpy 2.5.3, pytest 9.1.1 already present; scipy 1.18.1 installed for `ui_art` tests) |

## Repo changes

- `game/realm_voxel.gdextension`, `game/chronicle.gdextension`: `linux.debug/release/editor.x86_64` all point at
  `res://bin/<name>.linux.template_debug.x86_64.so` (only a debug build is made). The `gdx/` and `spikes/**`
  copies are not used by `game/` and were left alone.
- `.gitignore`: `game/bin/*.so`.
- `gdx/src/voxel_volume.cpp`: `#define __cdecl` when not `_WIN32` (the exact guard `gdx/src/world/vw_core.cpp`
  already has). Without it g++ on Linux fails on `typedef float(__cdecl * crt_f1_t)(float)`. Windows build
  unchanged. This was the only compile error; chronicle built as-is.
- New: `tools/ci/cloud_linux_toolchain.sh`, `tools/ci/run_godot_headless_ci.sh`, this README.
- No shared game files (valley/launcher/menu) touched.

Decisions: debug only (template_debug .so for all three linux lines, as the task asked); godot-cpp pinned to the
4.8-beta5 sync commit rather than moving master; the toolchain never deletes the import's generated files, it only
lists them.

## Results (this branch, Linux container, 4 cores shared with other lanes)

| Gate | Command | Result |
|---|---|---|
| Import | `bash tools/ci/cloud_linux_toolchain.sh` | exit 0, no extension errors, native smoke OK (51 s cold, 28 s warm) |
| Core headless list | `bash tools/ci/run_godot_headless_ci.sh` | **23/23 passed** (5 Python + 18 Godot), 351 s |
| Data tools | `bash tools/ci/data_tools_ci.sh` | **55/55 passed**, 302 s |
| Overhaul checks | `bash tools/ci/overhaul_checks_ci.sh` | exit 0 (report-only); 65/65 pytest; rig_scale PASS, road_vignettes FAIL (static, 5/6 roads), gear_clearance / ground_confetti / perf_budget NEEDS_PC, ui_layout static clean |
| Chronicle | `CHRONICLE_CI_JOBS=3 bash tools/ci/chronicle_ci.sh` | `CHRONICLE_CI: ALL PORTABLE GATES PASS` (goldens 6/6, goldens-long 18/18), 7 min 12 s |

Core list per test (s): input_lint 3.7, raw_rng_lint 9.7, mouse_capture_lint 3.8, shortcut_clash_lint 1.2,
verify_release_readiness 0.1, lint_player_singleton 0.8, test_step0_core 15.7 (508/0, includes the native
registration checks), test_commands 0.3, test_zero_raw_rng_determinism 1.4, test_world_grammar 13.8,
test_day_clock 2.6, test_config_validator_and_calendar_hud 3.2, test_audio_bank 3.8, test_audio_pack_146 1.2,
test_world_audio_bridge 24.3, test_ui_skin 2.3, test_ui_safe_zone 22.1, test_hub_window_rule 3.9,
test_phase_r0_ui_triage 6.1, test_release_readiness 212.7, test_freed_arrow_regression 5.7,
test_resident_schedules 0.5, test_combat_brains 12.1. PC evidence for the same list: docs/visual-audit/ai/README.md
("21 of 21 steps pass"; the list has since grown to 23).

Digests printed by the core suites on Linux (none of them is compared against a hard-coded golden in the test;
they assert run-to-run equality, and no golden value was changed): STEP0 `84736c47fbbf03a5...`,
ZERO_RAW_RNG `01a633b0b6422170...`, DAY_CLOCK `277b2b1e9a4b2199...`, CONFIG_CALENDAR `ee89ae39f3c4850b...`,
BATCH1_PCM `d12aed0bc850e906...`, PHASE_R0_UI_TRIAGE `605f93fbf8d88d6e...`, RELEASE_SMOKE `97ebd933e54a0350...`.
The only recorded PC value found in docs is an old RELEASE_SMOKE_DIGEST `4f3cd71f3c87e482` (docs/GAPS.md Wave 7,
many commits ago; the smoke test's content changed since), so it is not evidence of a Linux/Windows difference.
Chronicle goldens (the real hard-coded goldens) all match on Linux.

### Failures and classification

- Core list: **none**.
- data_tools_ci: **none**.
- overhaul_checks (report-only, exit 0): `road_vignettes` FAIL in the static run = **genuine pre-existing**, world
  track (the PC READMEs report the same FAIL: docs/visual-audit/ai, ui, world).

Extra (not a gate): the three headless overhaul probes also run on Linux
(`godot --headless --path game --script res://tests/overhaul_checks/<probe>.gd -- out=<dir>`, then
`OVERHAUL_PROBE_DIR=<dir> bash tools/ci/overhaul_checks_ci.sh`): gear_clearance_probe 11 s, gear_clearance PASS;
world_layout_probe 94 s, road_vignettes PASS (0/6 roads fail, 28 vignettes); terrain_dump_probe wrote hamlet and
region then was **OOM-killed** (memory cgroup, 2.5 GB RSS while other lanes' Godot processes held most of the 15 GB;
no swap) before the valley dump, so ground_confetti reported FAIL on hamlet/region only. That is a **Linux-container
resource limit, not fixable here**; on the PC docs/visual-audit/world/README.md reports ground_confetti PASS through
the shared probe and docs/visual-audit/polish/README.md lists it as world-track.

### Linux-port findings

- Fixed (platform-neutral): `gdx/src/voxel_volume.cpp` `__cdecl` (see above).
- Not a failure but worth knowing: `voxel_volume.cpp` and `vw_core.cpp` call `ucrtbase.dll`'s `atan2f/sinf/cosf/asinf`
  on Windows for bit-exact parity with the reference and fall back to libm on Linux. Any voxel-geometry digest that
  depends on those last bits may legitimately differ between Linux and Windows; nothing in the core list, data
  tools or chronicle goldens showed a difference.
- Memory: 15 GB, no swap, shared by every lane. Run one Godot at a time; the valley terrain dump probe and other
  multi-GB scenes can be OOM-killed when other lanes are busy (exit 137).

## Timing

- Cold toolchain (nothing cached): Godot download+verify+unzip about 15 s; godot-cpp bindings + realm_voxel about
  3 min 20 s (2 min 25 s for godot-cpp and the first realm_voxel objects, then 53 s); chronicle 3 min 30 s (its
  godot-cpp is rebuilt because its env adds `-std=c++20`); import 51 s. Total about **8 minutes** on 4 cores
  shared with other agents.
- Warm (cached `.so`, same sources): about **30 s** (the import; the cache part takes 0 s).
- Full core list: **5 min 51 s** (test_release_readiness is 3.5 min of it).

## Frames owed

None: this lane changes no visuals.
