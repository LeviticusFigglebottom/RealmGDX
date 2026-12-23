# RES 1223_155637_one-playtest3
- **in work, 217 to go**, GT7, 2026-12-23 16:12 UTC. claude/pc-playtest3 b39e1a4d5, the core profile, **rows 1 to 228** (GT3 has 229 to 457 in its own file).
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **11 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 4 suites.

- GT3's share, rows 229 to 457 (test_sk_might to the end), is in its own answer; `test_fix_companions` runs there first of all.

## Red
none

## Green (seconds)
input_lint 8, raw_rng_lint 18, mouse_capture_lint 8, shortcut_clash_lint 2, verify_release_readiness 2, test_every_script_loads 106, test_bout_and_guard 147 (orphans/leak lines), test_every_foe_hurts 92 (orphans/leak lines), test_yard_lessons_near 271 (orphans/leak lines), test_foes_come 302 (orphans/leak lines), lint_player_singleton 2
