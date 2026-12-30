# Result 1230_122344_dungeons_gt13 (finished, 14:12 UTC, by GT13)
- branch: claude/prod-dungeons-r29 @ 884fbabc56; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 12:25 UTC: test_db_posts, test_last_procession, test_last_procession_live, test_db_bots, test_db_bots again.** What is not named here is free.
- **2 pass, 3 not, 0 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 1


- **test_db_posts PO7, one row:** the new line `rest/filled` in posts_text.json ("... and it fills your flasks: {items}.") uses the token `{items}`, which the test's list of known tokens does not have yet.
- **test_db_bots BT5, FOR THE LANE AT ONCE: the same sample, seed and skill no longer play the same run.** The first of the two runs dies to the lord's room after 78 s (a mummy, with Wigmund at 17 %), the second does not die at all; 2.2 against 1.6 minutes, 16 blows taken against 18, and so on. Every other run of this suite on the hub is green, the last on 6cde8006 and 3a1efe52e. A second run is on its way (23 minutes); this comparison is made inside one process, so load alone should not do it. **Where I would look, not proved:** 021d04eab5, "the lord's place is looked for by the worker, not on the stair's frame": if what the worker finds arrives at another tick in the second run, everything after it is another draw.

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
