# Result 1224_192352_worldgen_gt5 (partial, 19:33 UTC, by GT5; 1 of 2)
- taken by GT5, 2026-12-24 19:24 UTC
- branch: claude/prod-worldgen-country @ 0ba9f26c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_region_sites | PASS | 291 | 2.9 | 0 | 0 |

Still to come: test_region_lands

## Notes
- test_every_script_loads, test_settlement_planner, _looks and _doors run once for both, on claude/look-ground 3144d7e6, which has 0ba9f26c in it: RES_1224_192911_look_gt5. One that is red there runs here too.
