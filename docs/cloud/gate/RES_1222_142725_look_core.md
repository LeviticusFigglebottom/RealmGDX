# Result 1222_142725_look, overhaul part (GT2)
- branch: claude/look-road-ramp, commit 8cb5ef9a6f77cdff8ae0f9f8f9e97969fd72f104; Linux headless, llvmpipe / NOT GPU-verified. The named suites are GT's.
- `tools/ci/overhaul_checks_ci.sh`: pytest 69 passed, exit 0 (report-only).
- Gates with the headless probes run here (gear_clearance 26 s, terrain_dump 154 s, world_layout 41 s):

| gate | 8cb5ef9a | d5e939fa (RES_1222_141041_look_core) |
|---|---|---|
| rig_scale | PASS | PASS |
| gear_clearance | PASS: 0 pairs clip past the limit (deepest 1.0 voxels) | PASS |
| ground_confetti | PASS: 0/3 worlds fail; region 1457 singles, 3528 tiny, 29 bumps; hamlet and valley 0 | PASS (same) |
| road_vignettes | PASS: 0/6 roads fail; longest bare stretch 52 m (limit 75); 28 vignettes over 1004 m | PASS (59 m) |
| perf_budget | NEEDS_PC | NEEDS_PC |
| ui_layout | NEEDS_PC: 0 full-rect outside the allow list (static, 129 files) | NEEDS_PC |
