# Result 1224_233500_switch-mixed-2_gt3 (part, 36 to come, 01:45 UTC, by GT3)
- branch: claude/pc-country-on @ 4d04747b0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

Rows on 4d04747b0 begun after 00:43 UTC use T's mended test files of claude/cloud-t-switch 080afce9 (tests only, among them qa_play_lib.gd); the game itself is 4d04747b0.

- the whole list is GT3's; test_shipped_cache not run (T: the switch does not reach it)

**test_z_belorgard_fit: 8 of 9; one row, by a centimetre.** FIT1 "no two systems share one spot (< 1.0 m)": the weaver's loom (rehost:prop:weavers_loom) and the villains' board (villains:board) stand 0.99 m apart. The tree's own, not the switch's: the same two at the same 0.99 m were red before the switch in 1224_193459_cloud-n-next6 (GT5) and 1224_230524_dungeons-db-bodies6 (GT8); so not run again with REALM_REGION=0. Nothing a player would meet: both give their words, the nearer takes the key.

7 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_first_ten_minutes, test_old_deeds_live, test_road_life_journey, test_stories_journey, test_story_play_below, test_z_belorgard_fit, test_z_e_rule

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_first_ten_minutes | PASS | 534 | 5.2 | 1 |
| test_old_deeds_live | PASS | 126 | 3.8 | 2 |
| test_road_life_journey | PASS | 322 | 3.7 | 2 |
| test_stories_journey | PASS | 208 | 3.7 | 1 |
| test_story_claim | PASS | 52 | 2.5 | 2 |
| test_story_play_below | PASS | 656 | 5.3 | 2 |
| test_z_belorgard_fit | **red** | 1281 | 3.8 | 2 |
| test_z_e_rule | PASS | 325 | 3.7 | 2 |

test_z_belorgard_fit:
```
FAIL FIT1 no two systems share one spot (< 1.0 m)  [rehost:prop:weavers_loom ~ villains:board: 0.99 m]
```
