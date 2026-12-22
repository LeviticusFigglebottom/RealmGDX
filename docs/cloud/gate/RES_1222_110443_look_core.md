# Result 1222_110443_look, core + overhaul part (GT2) — IN PROGRESS
- branch: claude/prod-look, commit 5f16e72fd8db4fcb7fa8e7e4d92204c4d5cf55fe (also answers 083226_look and 100958_look core, superseded)
- base: claude/trial-stage3 a83a67a0 (merge-base); trial-stage3 d6028e77 (contains it) passes all of these suites, see RES_1222_110734_lead_core.md
- runner: core profile, 3 parallel jobs, own XDG_DATA_HOME per suite, 900 s guard; Linux headless, llvmpipe / NOT GPU-verified. Overhaul checks after core.

## Failures known so far (40/194)
- **test_landmarks_dry: FAIL 64 s** (also failed at 3dbbd2ac earlier today; PASS 60 s on trial-stage3 d6028e77):
  `[FAIL] approach watermill (-88.4, 22.5): ground -2.75 is not above the water level -1.60`
