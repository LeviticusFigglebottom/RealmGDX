# Result 1222_122929_look, core + overhaul part (GT2) — IN PROGRESS
- branch: claude/prod-look, commit d488a9fbd207bf70f291cf21beeaf2855e602ebf
- base: claude/trial-stage3 (merge-base a83a67a0); trial-stage3 d6028e77 passes all of the suites below (RES_1222_110734_lead_core.md)
- runner: core profile, 3 parallel jobs, own XDG_DATA_HOME per suite, 900 s guard; Linux headless, llvmpipe / NOT GPU-verified

## Overhaul (done)
- `tools/ci/overhaul_checks_ci.sh`: pytest 69 passed; exit 0 (report-only).
- Gates, with the three headless probes run here (gear_clearance 19 s, terrain_dump 117 s, world_layout 48 s); perf and runtime UI need the PC (windowed):
  | gate | d488a9fb | trial-stage3 d6028e77 (static only) |
  |---|---|---|
  | rig_scale | PASS | PASS |
  | gear_clearance | PASS: 0 item/bone pairs clip past the limit (deepest 1.0 voxels) | NEEDS_PC |
  | ground_confetti | PASS: 0/3 worlds fail; region 1457 singles, 3528 tiny, 29 bumps; hamlet and valley 0 | NEEDS_PC |
  | road_vignettes | PASS: 0/6 roads fail, longest bare stretch 52 m, 28 vignettes / 1004 m | PASS |
  | perf_budget | NEEDS_PC | NEEDS_PC |
  | ui_layout | **FAIL (new)**: `game/ui/hud/helm_view.gd:29: _rect (ColorRect) anchored full-rect` is outside the allow list (HelmView from 98bc8053) | NEEDS_PC (0 full-rect outside the list) |

## Core failures known so far (38/194)
- **test_data_packs: FAIL 157 s, new** (PASS 150 s on d6028e77): `test_data_packs: 549 passed, 20 failed`, every one a biome list parity: `FAIL [parity.no_packs.list.biomes]`, `[parity.example.list.biomes]`, `[parity.two_packs.list.biomes]` ... `[parity.remove_then_add.list.biomes]` (all 20 scenarios). Likely from 745024fc (the country's three biomes moved to their own file, lists 37 off / 40 on): the loader's biome list and the independent read disagree.
- **test_landmarks_dry: FAIL 92 s** (also at 3dbbd2ac and 5f16e72f; PASS on d6028e77): `[FAIL] approach watermill (-88.4, 22.5): ground -2.75 is not above the water level -1.60`
