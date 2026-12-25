# Result 1225_044127_motion-ride_gt4 (final)
- branch: claude/prod-motion-ride; run on 35658503; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 4 pass, 1 not green; SCRIPT ERROR 0

**test_data_packs, 572 of 573; the one red is the missing bake, not the ride.** `cache.no_pack_still_hits_the_shipped_files` finds no shipped file for the inn under this tree's key (975a33e7). The last bake in this tree is ec723966 (24 December, checked in the history of game/shipped_cache); since then batches 3 to 6 changed files in data/world and data/biomes, which are part of the key. The same row is red on the other unbaked trees of the last days. By reading, not by a trial bake: only the lead bakes.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_sk_finesse_keys | - | PASS | 48 | 2.9 | 0 | - | 35658503 |
| test_data_packs | - | RED (exit 1) | 145 | 3.0 | 0 | - | 35658503 |
| test_we_water_unit | - | PASS | 97 | 3.7 | 0 | - | 35658503 |
| test_n_water_e2e | - | PASS | 390 | 4.8 | 0 | 4242 | 35658503 |
| test_we_water_e2e | - | PASS | 214 | 4.3 | 0 | 1414 | 35658503 |

test_data_packs, the failing lines:
```
FAIL [cache.no_pack_still_hits_the_shipped_files]: inn='' key='975a33e7'
```
