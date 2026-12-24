# Result 1224_201330_playtest_gt5 (final, 20:35 UTC, by GT5; 4 of 4)
- taken by GT5, 2026-12-24 20:14 UTC
- branch: claude/pc-playtest3 @ 31225bab; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_shipped_cache | **red** (exit 1) | 65 | 2.3 | 0 | 0 |
| test_data_packs | **red** (exit 1) | 244 | 2.3 | 0 | 0 |
| test_continue_there | PASS | 506 | 3.5 | 0 | 1 |
| test_overhaul_p4_valley_world | PASS | 341 | 5.4 | 0 | 1 |



### test_shipped_cache: failing lines
```
  [FAIL] [SC04] the default inn finds its file; anything else takes the cold path; the switch turns it off -- inn= other= field= off=
  [FAIL] [SC05] a mod that changes terrain or prefab data misses the shipped files; the shipped data finds them again -- changed 2 files, inn before= mod= back=, data key 634c51a2 -> 2979d5b8
```

### test_data_packs: failing lines
```
FAIL [cache.no_pack_still_hits_the_shipped_files]: inn='' key='634c51a2'
```

## Notes
- **test_shipped_cache: the inn's shipped file is not of this commit's builder (SC04, SC05: the lookup finds nothing), so it wants a bake before the playtest is handed over (tools/ci/shipped_cache_check.sh --write, the lead's); until then the inn is built anew at a first start.** Not a fault of play: the field, the terrain and the 12 houses' files are in order. The same two rows are red on other branches since 23 Dec (RES of 5e4d9591, a9b3fb17).
- test_data_packs: 568 green, 1 red, and that one is the same missing inn (cache.no_pack_still_hits_the_shipped_files): the bake mends both.
