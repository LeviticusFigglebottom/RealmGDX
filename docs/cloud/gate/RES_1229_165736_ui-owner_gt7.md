# RES 1229_165736_ui-owner_gt7
- **in work, 1 to go**, GT7, 2026-12-29 17:19 UTC. claude/prod-ui-r29 f6e24be31. **Taken by GT7, 16:59 UTC: test_keys_owner, test_one_counter_per_slot, test_valley_spell_matter, test_mouse_capture_modals, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- Run on the branch's newest commit, **0177c6f35**, which holds f6e24be31 (QUEUE.md: newest commit only). `test_keys_owner` ran on f6e24be31 itself; `test_one_counter_per_slot` is asked in 1229_165949_ui-pack2 as well and runs once, its row stands there.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_keys_owner | f6e24be31 | pass | 156 | 5.4 | 0 |
| test_valley_spell_matter | 0177c6f35 | pass | 70 | 3.3 | 0 |
| test_mouse_capture_modals | 0177c6f35 | pass | 114 | 4.5 | 0 |
