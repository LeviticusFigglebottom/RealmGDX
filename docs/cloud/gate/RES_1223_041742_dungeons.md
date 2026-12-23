# Result 1223_041742_dungeons (final, 04:33 UTC, by GT3; 3 of 3)
- branch: claude/prod-vault-stairs @ 2f8e59a1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds | peak GB |
|---|---|---|---|
| test_vault_way_up | **red** | 121 | 3.9 |
| test_vault_hero | PASS | 42 | 3.8 |
| test_vault_interior_cut | PASS | 36 | 3.4 |

test_vault_way_up:
```
[FAIL] VW6 the servants' stair: 21 treads down to 8, the highest 5 cells, least headroom 33, levels [108, 103, 98, 93, 88, 83, 78, 73, 68, 63, 58, 53, 48, 43, 38, 33, 28, 23, 18, 13, 8]
[FAIL] VW6 the cellar's stair: 8 treads down to 8, the highest 5 cells, least headroom 30, levels [43, 38, 33, 28, 23, 18, 13, 8]
```

## Notes
- **These three runs measured the OLD Vault.** The log says "Dungeon: loaded from cache": the shipped copy still matches, because its name is made of the plan's content and the data, not of the building script (dungeon.gd:815, shipped_cache.gd:36). So VW6 sees the old treads of 5 cells, and the two greens say nothing about the new stairs. The same would happen to a player until the cache is baked again.
- All three run again now with REALM_NO_SHIPPED_CACHE=1, which builds the level itself; the answer follows here.
