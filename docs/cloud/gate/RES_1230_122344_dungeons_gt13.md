# Result 1230_122344_dungeons_gt13 (finished, 14:13 UTC, by GT13)
- branch: claude/prod-dungeons-r29 @ 884fbabc56; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 12:25 UTC: test_db_posts, test_last_procession, test_last_procession_live, test_db_bots, test_db_bots again.** What is not named here is free.
- **2 pass, 3 not, 0 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 1


- **test_db_posts PO7, one row:** the new line `rest/filled` in posts_text.json ("... and it fills your flasks: {items}.") uses the token `{items}`, which the test's list of known tokens does not have yet.
- **test_db_bots BT5: NEW on 884fbabc56, red twice of twice, FOR THE LANE FIRST OF ALL: the same sample, seed and skill do not play the same run twice in one process.** Every other run of this suite on the hub is green (last 6cde8006, 3a1efe52e).
  - **Both processes gave the very same two runs, to the last number:** the first dies in the lord's room after 78 s and takes 2.2 minutes, the second, played again after the other 23, does not die and takes 1.6. So it is not the clock and not the load (I had guessed at the worker's timing here before: taken back). Something is left over from the runs in between, or is made the first time and found ready the second.
  - Looked for in the diff since 38f7885541, nothing proved: what may differ between a level built and a level found ready is `near_cells` (db_boss_live.gd: with it in `prep` the places are taken nearest first, without it as before); what may be carried on are the new `bodies_slain` and the hearth's counts in the save, if the second run of the same place gets the first one's save.

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_last_procession | 884fbabc56 | PASS | 74 | 3.6 | 1 | 0 |
| test_db_posts | 884fbabc56 | **red** | 979 | 4.1 | 0 | 0 |
| test_db_bots | 884fbabc56 | **red** | 1395 | 4.3 | 2 | 0 |
| test_last_procession_live | 884fbabc56 | PASS | 399 | 5.1 | 1 | 0 |
| test_db_bots again | 884fbabc56 | **red** | 1446 | 4.3 | 2 | 0 |

### test_db_posts
```
  [FAIL] PO7 54 lines, every one with words -- ["/rest/filled {items"]
```

### test_db_bots
```
  [FAIL] BT5 the same sample, seed and skill play the same run -- ["minutes: 2.2 vs 1.6", "deaths: 1 vs 0", "downtime_h: 6.0 vs 0.0", "revisits: 6 vs 2", "own_used: 1 vs 0", "clues_read: 2 vs 1", "loot_found: 2 vs 0", "purse_cp: 65 vs 64", "blows_taken: 16 vs 18", "blows_parried: 2 vs 4", "blows_blocked: 6 vs 8", "swings: 26 vs 27", "swing_hits: 26 vs 27", "spent: { \"walk\": 48, \"fight\": 32, \"
```

### test_db_bots again
```
  [FAIL] BT5 the same sample, seed and skill play the same run -- ["minutes: 2.2 vs 1.6", "deaths: 1 vs 0", "downtime_h: 6.0 vs 0.0", "revisits: 6 vs 2", "own_used: 1 vs 0", "clues_read: 2 vs 1", "loot_found: 2 vs 0", "purse_cp: 65 vs 64", "blows_taken: 16 vs 18", "blows_parried: 2 vs 4", "blows_blocked: 6 vs 8", "swings: 26 vs 27", "swing_hits: 26 vs 27", "spent: { \"walk\": 48, \"fight\": 32, \"
SUMMARY: 23/24 PASS, 1 FAIL (1400780 ms)
```
