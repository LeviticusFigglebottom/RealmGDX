# Result 1222_124642_nature_d, core part (GT2) — IN PROGRESS
- branch: claude/prod-nature, commit a215626bc2d55fea92b0b85503b18bc42040341e (contains prod-look d488a9fb; merge-base with trial-stage3 d6028e77)
- runner: core profile, 3 parallel jobs, own XDG_DATA_HOME per suite, 900 s guard; Linux headless, llvmpipe / NOT GPU-verified

## Failures known so far (43/194)
Both come with prod-look d488a9fb (same lines there, RES_1222_122929_look_core.md); trial-stage3 d6028e77 passes them:
- test_data_packs FAIL 127 s: 20 x `FAIL [parity.<scenario>.list.biomes]`
- test_landmarks_dry FAIL 65 s: `[FAIL] approach watermill (-88.4, 22.5): ground -2.75 is not above the water level -1.60`
