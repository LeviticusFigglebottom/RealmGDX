# Result 1225_074502_w-one-time_gt5 (final, 09:05 UTC, by GT5; 4 of 4)
- taken by GT5, 2026-12-25 07:48 UTC
- branch: claude/cloud-w-one-time @ 9767a560; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_country_war | PASS | 492 | 4.2 | 0 | 1 |
| test_walked_siege_journey | PASS | 676 | 4.6 | 0 | 1 |
| test_free_cities | **red** (exit 1) | 812 | 4.7 | 0 | 1 |
| test_free_cities_on_7952693a | **red** (exit 1) | 612 | 4.8 | 0 | 1 |





### test_free_cities: failing lines
```
CHECK FAIL FC02 the first townsman names the two guilds [{ "quarrel": "open", "quarrel_a": "the Bakers", "quarrel_b": "the Millers", "quarrel_over": "the town weight", "quarrel_end": "" }, 3, "Ah, a customer! Or a friend. Customers are better. Outlander, you came by the road, then. Shut your gate at dusk and you\'ll hear nothing worse than the neighbours. *Hm-hm-hmmm*"]
CHECK FAIL FC08 left alone it is settled without him; refused it is over; kept in a save ["lead", "alone", { "grain": 700 }, "refused"]
CHECK ok   FC10 0 SCRIPT ERROR []
TEST free_cities FAIL (13 checks, 2 failed)
```

### test_free_cities_on_7952693a: failing lines
```
CHECK FAIL FC02 the first townsman names the two guilds [{ "quarrel": "open", "quarrel_a": "the Bakers", "quarrel_b": "the Millers", "quarrel_over": "the town weight", "quarrel_end": "" }, 3, "Ah, a customer! Or a friend. Customers are better. Outlander, you came by the road, then. Shut your gate at dusk and you\'ll hear nothing worse than the neighbours. *Hm-hm-hmmm*"]
CHECK FAIL FC08 left alone it is settled without him; refused it is over; kept in a save ["lead", "alone", { "grain": 700 }, "refused"]
CHECK ok   FC10 0 SCRIPT ERROR []
TEST free_cities FAIL (13 checks, 2 failed)
```

## Notes
- test_every_script_loads, test_carters, test_grain_carts, test_n_share_e2e: GT6 claimed them first.
- test_free_cities, 11 of 13. FC08 asks only the story engine by itself, days counted by the test (what it prints is as asked: lead, alone, refused; another part of the row fails that is not printed), and FC02 wants the first townsman to name the two guilds in quarrel: neither asks how long a journey takes. It runs on batch 9 itself, 7952693a, next, to say so for certain.
- **test_free_cities is not W's: batch 9 itself, 7952693a, has the same two rows red with the same words.** For CT or MQ, whose townsman and story board they are.
