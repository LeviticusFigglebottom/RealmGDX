# Result 1222_141603_motionsolids2
- branch: claude/fix-prop-solids @ 6deb8e23b584c185d13eaf827e950bf15f4090b3; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME, 3-4 jobs on 4 cores; answered by GT3

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_m_battle_live | PASS 29/29 | 109 | direct (not a row in run_godot_headless_ci.ps1) |
| test_m_warband_live | PASS 40/40 | 73 | direct; 20-member band tick 6.15 ms under 3-4 jobs (8f4b4379 gave 5.8-8.9 ms, base 7e1c3003 4.3-4.8 ms: timing, no verdict) |
| test_walk_round_live | PASS 14/14 | 125 | row |
| test_life_companions | PASS 11/11 | 224 | row |
| data_tools | PASS 76/76 | 644 | |

- SCRIPT ERROR: 0 in every suite; orphans: none reported. All green.
