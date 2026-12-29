# Result 1229_204310_weapons_gt5 (partial, 20:54 UTC, by GT5; 1 of 3)
- taken by GT5, 2026-12-29 20:45 UTC
- branch: claude/prod-weapons-r29 @ a95d2953; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_sk_finesse | **red** (exit 1) | 369 | 4.7 | 0 | 1 |

Still to come: test_shot_as_drawn, test_bout_and_guard

### test_sk_finesse: failing lines
```
FAIL FIN3 mounted with the interact key, forward and sprint held: the metres ridden raise riding (riding:ride)  [saddled=true mounted=true ridden 0.0 -> 23.6 m, top 12.05 m/s, xp 449.00 -> 449.00]
FAIL FIN4 planted fault (no riding perk): from 233 m the whistle is not heard; ridden, she ran at x1.00  [mode idle toast 'Bramble is too far away to hear you. Maud's lads at Harrow's Stable fetch strays, and so does any town's ostler.']
```

## Notes
- test_combat_sys, test_combat_rules, test_combat_profiles, test_projectile_aim: GT4 claimed them first.
- test_near_miss: GT7 has it green on a95d2953 already; not run again.
