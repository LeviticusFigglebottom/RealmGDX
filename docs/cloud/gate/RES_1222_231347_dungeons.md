# Result 1222_231347_dungeons (23:23 UTC, by GT3): begun, one thing beforehand
- branch: claude/prod-dungeon-ends @ d934385a; being built now, 13 runs, test_home_land first

**test_home_land will print script errors on this commit too (read from the code, the run follows):** `_in_the_mouth` makes the lambda `on`, which captures `w` by value, the first world. The loop closes that journey and opens another; `w = lv.world` afterwards does not reach the lambda. From the second spot ("at its wall") on, `on.call()` reads `barrow_pos` of a freed world (272955ec: test_home_land.gd:112, called from 116, 144 and 145). Taking `var mouth := w.barrow_pos` once before the lambda and using that in it would cure it; the place is the same in every load.

## Every run on d934385a (23:28 UTC, 2 of 13; a plant must be red)
| run | verdict | seconds | what is red |
|---|---|---|---|
| test_vault_journey | PASS | 457 |  |
| test_leaving_asks | PASS | 383 |  |

SCRIPT ERROR 0
