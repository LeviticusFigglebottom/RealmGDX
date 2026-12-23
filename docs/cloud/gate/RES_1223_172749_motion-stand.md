# RES 1223_172749_motion-stand
- **in work, 3 to go**, GT7, 2026-12-23 17:33 UTC. claude/prod-motion-stand 4793f1edd, the named suites.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **6 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- `test_weapon_fit` prints its verdict and never exits on Linux (known): it is ended 20 s after the verdict and judged by it.

## Red
none

## Green (seconds)
test_arm_clear 20, test_shoulder_attach 10, test_relaxed_no_cost 8, test_skirts 62, test_figures 6, test_at_ease 225
