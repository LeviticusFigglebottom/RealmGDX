# RealmGDX: status

Recreate REALM's custom Godot fork ("Claude Render-Engine": modules `claude_voxel`, `claude_ui`) as a GDExtension
on **stock Godot 4.8-beta5**, 1:1. Spec and verified findings: `docs/SPEC.md`.

## Layout
| Path | What |
|---|---|
| `reference/` | Friend's package, extracted untouched from `Downloads\Send to Friend.zip`. The truth. Don't edit. |
| `analysis/api/` | Exact ClassDB API of the fork (`classdb.json`) and its doc XMLs |
| `harness/dump_behaviour.gd` | Behaviour dump; run on both engines, then `harness/compare_dumps.py dumps/ref dumps/ours` |
| `dumps/ref/` | Reference outputs (240 files) |
| `captures/ref/` | Reference screenshots (via the game's own `tools/capture.gd`) |
| `gdx/` | Extension source. Build: `wsl -d hymn -- bash /mnt/c/Users/<user>/Documents/GitHub/RealmGDX/gdx/build.sh` (run from PowerShell, not Git Bash) |
| `game_bin/` | Built DLL |
| `analysis/probe_ours/` | Stock beta5 test project with the extension (needs `.godot/extension_list.cfg`) |

## Parity scoreboard (dump files bit-exact vs reference)
- 2026-12-10 early: 6 / 239 (noise, box/column fills), black-box fitting.
- ✅ 2026-12-10: **239 / 239 bit-exact, plus `summary.json` metadata identical**, after porting from the
  Ghidra decompile: fills (blob/taper/cone), bake_sky (8^3 occupancy + 16-ray Fibonacci hemisphere), the mesher
  (AO, diagonal flip, sway stacking, sky alpha, surfaces solid/sway/glow), build_chunks (threaded), greedy
  collision, height image, **VoxelLiquid** (flow blur, chamfer shore distance, tops + falls) and
  **VoxelConditions** (wetness sim, R8 3D texture). One-step loop: `powershell -File harness/run_ours.ps1`.
- Bit-exactness detail: the reference's MSVC UCRT `atan2f/sinf/cosf/asinf` are called from `ucrtbase.dll` at
  runtime (see `crt_*` in voxel_volume.cpp), since MinGW libm can differ in the last ulp.
- ✅ 2026-12-10: **MatterSim** ported (40 methods; the game itself never calls it): `harness/run_matter.ps1` →
  226 / 226 dump files bit-exact + summary identical (scenarios m0/m60/m2/m3; see docs/SPEC.md). WebView is a faithful stub
  (the reference ships without Ultralight too).
- Next: pixel parity, i.e. the game on stock beta5 + extension vs the fork, all slice views + dungeon.

## Notes
- Fork base is upstream `b070e63b1` (2026-11-18), 108 commits behind beta5. Only one rendering file differs upstream.
- The reference package ships **without the Ultralight DLLs**, so WebView is disabled there too.
- Running the reference binary: approved by the owner 2026-12-10, for captures and dumps only.
- Ghidra decompile: owner-approved 2026-12-10. Full auto-analysis OOMs; use the light path in
  `analysis/ghidra/` (`run_decomp_list.ps1`, `-noanalysis` + `.pdata` entries → `decomp/*.c`). Helpers:
  `analysis/peek.py` (constants and disassembly), `analysis/find_xref.py` (RIP-relative xrefs).

## Game project ("REALM: Living World", built on this port)
M0 (contracts and spikes) closed 2026-12-10; M1 is next (two tracks). Start with `docs/M0_REPORT.md`.

| Doc | What |
|---|---|
| `docs/GAME_PLAN.md` | master plan; §8 owner decisions are binding |
| `docs/M0_REPORT.md` | M0 results, exit verdicts, verifier findings + fixes, the M1 Track S / Track V task lists |
| `docs/SIM_CONTRACT.md` | simulation contract v0.2 (tiers, ticks, fixed point, RNG streams, IDs, pipeline, saves, goldens) |
| `docs/CONFIG_SCHEMA.md` + `data/config/` | knob schema (192 knobs, 70 RNG streams), 6 presets; `python -I tools/config_lint.py`, `python -I tools/config_docs.py --check` |
| `docs/BIOMES.md` + `data/biomes/` | 37-biome registry, 83 POIs (21 dark, with gore variants) |
| `docs/STYLE_RULES.md` | content style rules lifted from the reference builders; builder goldens for M1 |
| `docs/M0_PERF.md` + `spikes/perf/` | perf spikes (a)(b)(c) on this PC |
| `chronicle/` | Chronicle prototype (spike d): `powershell -File chronicle\tests\run_tests.ps1` |
