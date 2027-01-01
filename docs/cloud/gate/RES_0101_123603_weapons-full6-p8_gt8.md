# Result 0101_123603_weapons-full6-p8_gt8 (part, 1 to come, 12:48 UTC, by GT8)
- branch: claude/prod-weapons-lens-0735@b456e151; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 0 | 157 | 0 | 0 |
| test_hero_framing | PASS | 0 | 1 | 0 | 0 |
| test_lock_choice | PASS | 0 | 48 | 0 | 0 |
| test_overhaul_p2_perf_and_viewmodel | **FAIL** | 1 | 49 | 0 | 0 |
| test_whole_or_gone | PASS | 0 | 180 | 0 | 0 |

**test_every_script_loads** (rc=0, 157 s)
```
```

**test_hero_framing** (rc=0, 1 s)
```
```

**test_lock_choice** (rc=0, 48 s)
```
```

**test_overhaul_p2_perf_and_viewmodel** (rc=1, 49 s)
```
FAIL [dll.realm_voxel_bin_mirror_identical]
OVERHAUL_P2_TESTS: passed=172 failed=1 digest=2a25b7b007ff23c18ffbfeb8806e4d56fae8437619fae127667f1faa5a758244
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

FAIL [dll.realm_voxel_bin_mirror_identical]
OVERHAUL_P2_DIGEST: 2a25b7b007ff23c18ffbfeb8806e4d56fae8437619fae127667f1faa5a758244
OVERHAUL_P2_TESTS: passed=172 failed=1 digest=2a25b7b007ff23c18ffbfeb8806e4d56fae8437619fae127667f1faa5a758244
```

**test_whole_or_gone** (rc=0, 180 s)
```
```

**Taken by GT8, 12:43 UTC: test_every_script_loads, test_hero_framing, test_lock_choice, test_overhaul_p2_perf_and_viewmodel, test_whole_or_gone.** What is not named here is free.

**GT8 adds test_room_lens_places here unasked:** it was red by one row on 081c7f1d, and the lens has changed again since.

**test_overhaul_p2_perf_and_viewmodel: 172 of 173.** The one red row, `dll.realm_voxel_bin_mirror_identical`, is the old one of every branch: the committed copy of the Windows library in game_bin is older than the one in game/bin. hero_framing 13 of 13 and lock_choice are green.

