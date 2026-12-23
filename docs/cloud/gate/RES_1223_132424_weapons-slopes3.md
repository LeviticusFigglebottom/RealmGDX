# Result 1223_132424_weapons-slopes3 (final)
- branch: claude/prod-slopes-keep @ 5f029402; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 7 pass, 1 red; SCRIPT ERROR 0

**Final on 5f029402: seven of eight green; test_region_pages red only for a cache that is not baked yet.**

**test_region_pages: one row red, the shipped field cache is not baked for this branch.** Belorgard's field is `voxel_field_b8815c9d9470ef1898789966.bin` here and game/shipped_cache has none of that name ("shipped -"), so the game makes the field itself on first load. The field's digest is the same with the region on and off (72e26a84), nothing is wrong with the ground. Bake with `tools/ci/shipped_cache_check.sh --write` once the ground is final. On 31a91c20 (batch 3) the row is green.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_horse_ride | - | PASS | 40 | 2.0 | 0 | - | 5f029402 |
| test_region_callers | - | PASS | 120 | 2.8 | 0 | - | 5f029402 |
| test_region_far | - | PASS | 298 | 4.7 | 0 | - | 5f029402 |
| test_house_room | - | PASS | 683 | 2.0 | 0 | - | 5f029402 |
| test_region_readers | - | PASS | 101 | 3.1 | 0 | - | 5f029402 |
| test_region_pages | - | RED (exit 1) | 446 | 3.5 | 0 | - | 5f029402 |
| test_valley_life | - | PASS | 219 | 3.3 | 0 | 122 | 5f029402 |
| test_two_journeys | - | PASS | 521 | 3.5 | 0 | 610 | 5f029402 |

test_region_pages, the failing lines:
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (72e26a8409cc2420; shipped -; read this run: on false, off false, user:voxel_field_b8815c9d9470ef1898789966.bin and user:voxel_field_b8815c9d9470ef1898789966.bin)
```
