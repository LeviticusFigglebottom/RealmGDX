# Result 0101_013202_t-player-pages-p4_gt6 (part, 5 to come, by GT6)
- branch: claude/cloud-t-as-player-p4 @ 3260f088; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 5 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_mouse_every_page, test_mouse_every_page_hamlet, test_mouse_every_page_inn, test_mouse_every_page_vault, test_every_place_page, test_every_place_page_hamlet, test_every_place_page_inn, test_every_place_page_vault, 02:05 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_mouse_every_page | 3260f088 | **FAIL** rc=5 | 620 | 5.1 | 0 |
| test_mouse_every_page_hamlet | 3260f088 | pass | 287 | 8.3 | 0 |
| test_mouse_every_page_inn | 3260f088 | pass | 164 | 5.8 | 0 |

**test_mouse_every_page** @ 3260f088 (rc=5, 620 s)
```
  FAIL: 1.00 1600x900 valley / a talk: a click on 'nothing' puts it away (not there)
  FAIL: 1.00 1600x900 valley / the start choice: a click on 'nothing' puts it away (not there)
  FAIL: 1.75 914x514 valley / the hub / map: a click on 'Close' puts it away (the wheel does not bring it into view)
  FAIL: 1.75 914x514 valley / a talk: a click on 'nothing' puts it away (not there)
  FAIL: 1.75 914x514 valley / the start choice: it opens
```
