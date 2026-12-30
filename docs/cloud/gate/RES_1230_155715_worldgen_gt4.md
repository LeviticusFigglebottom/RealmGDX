# Result 1230_155715_worldgen_gt4 (part, 16:07 UTC, 6 to come)
- branch: claude/prod-worldgen-four-try3; run on be583258; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**Taken by GT4, 16:01 UTC, so that nothing runs twice: what GT11b's page calls free: test_quarter_edge, test_settlement_looks, test_settlement_animals, test_settlement_voice, test_quarter_edge_places, test_biome_looks, test_hamlets_whole, test_quarters.** The script check, the tool zz_10, the wall grain, the placement, the planner, the services and the dress are GT11b's (GT4 had named some of them two minutes before and leaves them).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_quarter_edge | - | PASS | 100 | 3.0 | 0 | - | be583258 |
| test_settlement_animals | - | RED (exit 1) | 249 | 3.2 | 0 | - | be583258 |

test_settlement_animals, the failing lines:
```
FAIL seed 2: settlement_hamlet_5: after 8 s with a viewer circling, every animal is inside its pen (worst 0.00 m past the fence) and out of the walls
SUMMARY 52/53
```

To come: test_settlement_looks, test_settlement_voice, test_quarter_edge_places, test_biome_looks, test_hamlets_whole, test_quarters
