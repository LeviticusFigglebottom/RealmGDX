# Result 1231_234413_worldgen-r93-p4_gt4 (part, 23:51 UTC, 3 to come)
- branch: claude/prod-worldgen-five-try32-p4; run on e7e478d9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_house_trades | - | PASS | 230 | 3.2 | 0 | - | e7e478d9 |
| test_settlement_people | - | PASS | 227 | 3.2 | 0 | - | e7e478d9 |

test_settlement_people, the lines asked for:
```
SUMMARY 20/20
```

To come: test_hamlets_whole, test_quarter_things, test_biome_looks
