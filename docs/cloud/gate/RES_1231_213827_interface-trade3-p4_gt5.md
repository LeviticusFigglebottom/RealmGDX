# Result 1231_213827_interface-trade3-p4_gt5 (FINAL, 22:31 UTC, by GT5; 2 of 2)
- taken by GT5, 2026-12-31 21:45 UTC
- branch: claude/prod-interface-p4 @ 8b06cc71; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_mouse_every_page | **red** (exit 1) | 1022 | 4.8 | 0 | 1 |
| test_mouse_every_card | PASS | 527 | 4.9 | 0 | 1 |



### test_mouse_every_page: failing lines
```
  FAIL: 1.75 914x514 valley / shop smith: the pointer gets hold of all 17 things: MISSED Window/Column/Content/Columns/Theirs/TheirsWell/TheirsWellScroll/TheirsWellList/@GridContainer@11437/@Button@11484 '' (deaf); Window/Column/Content/Columns/Theirs/TheirsWell/TheirsWellScroll/TheirsWellList/@GridContainer@11437/@Button@11483 '' (deaf); Window/Column/Content/Columns/Theirs/TheirsWell/TheirsWellScroll/TheirsWellList/@GridContainer@11437/@Button@11482 '' (deaf)
```

## Notes
- test_mouse_every_page: 499 green, 1 red. **The smith's shop at text 1.75 on 914 x 514: three things in his goods' grid (Theirs, TheirsWellScroll, three buttons without words) are deaf to the pointer, of 17.** The market stall on the same size passes (20 of 20), and both shops pass at 1.00 on 1600 x 900 (38 of 38). All the reds that earlier commits had here (the codex, the map, the photo mode, Settings) are gone. Only that page: PLACE_TEXT=1.75 PLACE_ONLY='shop smith'.
