# Result 1222_141041_look, overhaul part (GT2)
- branch: claude/look-road-ramp, commit d5e939faeed30cc3f7e9f66870fe865d3f49937a; Linux headless, llvmpipe / NOT GPU-verified. The named suites are GT's.
- `tools/ci/overhaul_checks_ci.sh`: pytest 69 passed, exit 0 (report-only).
- Gates with the three headless probes run here (gear_clearance 19 s, terrain_dump 158 s, world_layout 42 s); perf_budget and the runtime UI part need the PC (windowed):

| gate | d5e939fa | prod-look d488a9fb (RES_1222_122929_look_core) |
|---|---|---|
| rig_scale | PASS | PASS |
| gear_clearance | PASS: 0 item/bone pairs clip past the limit (deepest 1.0 voxels) | PASS |
| ground_confetti | PASS: 0/3 worlds fail; region 1457 singles, 3528 tiny, 29 bumps; hamlet and valley 0 | PASS (same numbers) |
| road_vignettes | PASS: 0/6 roads fail; longest bare stretch 59 m (limit 75); 28 vignettes over 1004 m | PASS (52 m) |
| perf_budget | NEEDS_PC | NEEDS_PC |
| ui_layout | NEEDS_PC: 0 full-rect surfaces outside the allow list (static, 129 files) | FAIL (helm_view.gd) |
