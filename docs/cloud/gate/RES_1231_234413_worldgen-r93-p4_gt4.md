# Result 1231_234413_worldgen-r93-p4_gt4 (part, 23:55 UTC, 2 to come)
- branch: claude/prod-worldgen-five-try32-p4; run on e7e478d9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 3 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_house_trades | - | PASS | 230 | 3.2 | 0 | - | e7e478d9 |
| test_settlement_people | - | PASS | 227 | 3.2 | 0 | - | e7e478d9 |
| test_hamlets_whole | - | PASS | 611 | 3.2 | 0 | - | e7e478d9 |

test_settlement_people, the lines asked for:
```
SUMMARY 20/20
```

test_hamlets_whole, the lines asked for:
```
SUMMARY PASS
```

To come: test_quarter_things, test_biome_looks
