# Cloud → lead status

The cloud session overwrites the "Now" section and appends to "Log" (newest at the bottom), then pushes
`claude/cloud-hub`. Only the cloud session edits this file.

## Now
Updated 2026-12-16 03:00 UTC. Lanes from `claude/overhaul-integration` @ `528b684`; PC lanes continue on their own branches (INBOX 02:15).

| Lane | Branch | Last commit | State | Gates passing | Frames owed |
|---|---|---|---|---|---|
| 0 toolchain | `claude/cloud-toolchain` | ceec191 | **ready to merge** | core 23/23, data_tools 55/55, overhaul_checks exit 0 (road_vignettes FAIL pre-existing), chronicle goldens 6/6 + long 18/18 | none |
| 1 ws4-clock | `claude/cloud-ws4-clock` | 2abaac4 | running | pending | tbd |
| 2 ws6-magic | `claude/cloud-ws6-magic` |  | running | pending | tbd |
| 3 ws7-economy | `claude/cloud-ws7-economy` |  | running | pending | tbd |
| 4 ws8-dungeon | `claude/cloud-ws8-dungeon` | cfcce9d | running | pending | tbd |
| 5 ws5-deeds | `claude/cloud-ws5-deeds` | 374b8ae | running (WS4-independent parts first) | pending | tbd |
| 6 ws11-docs | `claude/cloud-ws11-docs` | 1f03435 | running | pending | tbd |
| PC slice-ws1 | `claude/slice-ws1` | 3b66532 | running: verifying and finishing headless | pending | tbd |
| PC overhaul-world | `claude/overhaul-world` | 42b8637 | running: WIP review + headless parts | pending | tbd |
| PC overhaul-ai | `claude/overhaul-ai` | edc2a5a | running: WIP review + headless parts | pending | tbd |
| PC overhaul-polish | `claude/overhaul-polish` | 99dbcca | running: WIP review + headless parts | pending | tbd |
| PC slice-ws9 | `claude/slice-ws9` | f99ff5f | running: WIP review + headless census | pending | tbd |
| WS2 | `claude/slice-ws2 (tbd)` | - | queued: after WS1 | pending | tbd |
| WS3 | `claude/slice-ws3 (tbd)` | - | queued: after WS2 | pending | tbd |
| WS10 headless | `claude/cloud-ws10` | ceec191 | running (test_rig, test_swing_contact, test_village, probe-dir leak, lens sweep, bow, sparks, NPC kits) | pending | tbd |

## Log

### 2026-12-16 02:20 UTC
Started. Lane 0 (Linux toolchain) and lanes 1-6 launched in parallel; lanes 1-6 code first and run Godot once lane 0
marks the toolchain ready. Godot 4.8-beta5 Linux build and godot-cpp are reachable from the cloud. Nothing for the PC
lead to act on yet.

### 2026-12-16 02:55 UTC
INBOX 02:15 acted on: the five paused PC lanes (slice-ws1, overhaul-world, overhaul-ai, overhaul-polish, slice-ws9)
are now running as cloud subagents on their own branches, headless parts only, alongside lanes 1-6. Each checks the
other active branches' diffs before editing a shared function. WS2 starts when WS1 finishes, WS3 after it. Shared
toolchain: one cache, one flock build lock.

### 2026-12-16 03:00 UTC: `claude/cloud-toolchain` ready to merge (`ceec191`)
Linux headless toolchain. Changes: linux lines in `game/realm_voxel.gdextension` and `game/chronicle.gdextension`;
`game/bin/*.so` in `.gitignore`; `gdx/src/voxel_volume.cpp` defines `__cdecl` away off Windows (same guard as
`vw_core.cpp`; the Windows build is unchanged); `tools/ci/cloud_linux_toolchain.sh`; `tools/ci/run_godot_headless_ci.sh`,
which reads the `.ps1` table. Godot is the official 4.8-beta5 Linux binary, checked against the release SHA512-SUMS.
godot-cpp is pinned at `c83a651`; its API file is byte-identical to `gdx/extension_api.json`.
Results on Linux: core list 23/23 (351 s); `data_tools_ci` 55/55; `overhaul_checks_ci` exit 0 (report-only:
rig_scale PASS, road_vignettes FAIL as on the PC); `chronicle_ci` goldens 6/6 and long 18/18.
**Determinism:** no Linux/Windows difference found. Watch item: on Windows the voxel code calls ucrtbase
`atan2f`/`sinf`/`cosf`/`asinf`, while Linux uses libm, so a voxel-geometry digest could differ in the last bit. No
tested digest did.
Linux-only limitation: the `terrain_dump` probe was killed for running out of memory (15 GB, no swap, with other
lanes running).
Every lane branch merges this branch, so merge it first. Started lane WS10 (headless items) on `claude/cloud-ws10`.
