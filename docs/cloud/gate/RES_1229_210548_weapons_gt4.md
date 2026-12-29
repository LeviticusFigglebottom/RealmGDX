# Result 1229_210548_weapons_gt4 (final)
- branch: claude/prod-weapons-r29; run on 1d38ea0a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 6 pass, 1 not green; SCRIPT ERROR 0

**All green but one old red: the branch loads whole again, and test_companion_pose passes.** test_sk_finesse, 11 of 12: FIN4 is red in the same words on 86ae59887d (GT7, RES_1229_181704_weapons_gt7). test_weapon_fit and test_sk_finesse were asked on a9ff027a and run here on the newer sha.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 217 | 3.2 | 0 | - | 1d38ea0a |
| test_companion_pose | - | PASS | 75 | 3.1 | 0 | - | 1d38ea0a |
| test_swing_cost | --fixed-fps 60 | PASS | 174 | 3.2 | 0 | - | 1d38ea0a |
| test_wind_mercy_lock | --fixed-fps 60 | PASS | 102 | 3.2 | 0 | - | 1d38ea0a |
| test_swing_contact | --fixed-fps 60 | PASS | 86 | 3.2 | 0 | - | 1d38ea0a |
| test_weapon_fit, asked on a9ff027a | --fixed-fps 60 | PASS | 92 | 3.2 | 0 | - | 1d38ea0a |
| test_sk_finesse, asked on a9ff027a | - | RED (exit 1) | 525 | 4.8 | 0 | - | 1d38ea0a |

test_sk_finesse, asked on a9ff027a, the failing lines:
```
FAIL FIN4 planted fault (no riding perk): from 232 m the whistle is not heard; ridden, she ran at x1.00  [mode idle toast 'Bramble is too far away to hear you. Maud's lads at Harrow's Stable fetch strays, and so does any town's ostler.']
SK FINESSE: 11/12 passed
```
