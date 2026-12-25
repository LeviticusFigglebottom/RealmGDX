# Result 1225_161915_perf-near-pair_gt5 (partial, 18:40 UTC, by GT5; 1 of 2)
- taken by GT5, 2026-12-25 18:19 UTC, whole; base first, then near, each with nothing beside it (so the load is the same)
- claude/cloud-z-batch9 @ 8858bd92; claude/prod-perf-near @ 7c43889a; Godot 4.8-beta5 Linux headless (no GPU)

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_key_as_told_country_base | **red** (exit 1) | 395 | 5.3 | 0 | 1 |

Still to come: test_key_as_told_country_near

### test_key_as_told_country_base: 1 lines
```
  [FAIL] [KC2] where the HUD is empty E changes nothing (55 such spots)  [0 bad: ]
```

### test_key_as_told_country_base: failing lines
```
  [FAIL] [KC2] where the HUD is empty E changes nothing (55 such spots)  [0 bad: ]
```
