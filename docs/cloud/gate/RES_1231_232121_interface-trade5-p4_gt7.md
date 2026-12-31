# RES 1231_232121_interface-trade5-p4_gt7
- **in work, 3 to go**, GT7, 2026-12-31 23:39 UTC. claude/prod-interface-p4 cce2f2115. **Taken by GT7, 23:24 UTC: test_mouse_every_page, test_card_to_read, test_talk_room, test_map_truth, test_every_place_page, test_text_fit_in_world.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_mouse_every_page` rc 1, 561 s, 0 SCRIPT ERROR, peak 4964 MB, 1 beside at start
    - FAIL: 1.75 914x514 valley / the hub / map: a click on 'Close' puts it away (the wheel does not bring it into view)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_card_to_read | cce2f2115 | pass | 36 | 3.2 | 0 |
| test_talk_room | cce2f2115 | pass | 32 | 3.2 | 0 |
