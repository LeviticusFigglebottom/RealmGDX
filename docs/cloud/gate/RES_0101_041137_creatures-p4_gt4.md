# Result 0101_041137_creatures-p4_gt4 (FINAL)
- branch: claude/prod-creatures-language-p4; run on cb5ece8c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**After (cb5ece8c): GR1, GR3, GR4 green; GR2 and GF red, for one reason: against somebody who parries Gorm hardly ever strikes low.** In 70 s of parrying he brought 23 falling_cut (all turned, as it should be) and a single low_hew, which met nothing; in the second fight 25 falling_cut and no low_hew at all. Against one who stands still, or rolls, both blows came within the first four. So "what comes low no parry turns" cannot be shown, and a player who only parries has him beaten without ever meeting the low blow. What makes him choose (his distance after a parry, the turn of the two blows, a cooldown) I have not looked for. The parry's timing itself is right now: 48 of 48.
The lines in full stand below; before: 0101_041231.
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_gorm_read | --fixed-fps 60 | RED (exit 1) | 216 | 4.4 | 0 | - | cb5ece8c |

test_gorm_read, the lines asked for:
```
  stand: { "breaks": ["hit", "hit"], "holds": ["hit", "hit"], "drawn": { "breaks": "under", "holds": "slant" }, "ids": { "breaks": "low_hew", "holds": "falling_cut" } }
  [PASS] [GR1] no guard holds low_hew, a parry turns falling_cut
  [PASS] [GR3] who stands there is struck: ["hit", "hit"] ["hit", "hit"]
  roll: { "breaks": ["dodged", "dodged"], "holds": ["missed", "missed"], "drawn": { "breaks": "under", "holds": "slant" }, "ids": { "breaks": "low_hew", "holds": "falling_cut" } }
  [PASS] [GR3] a roll: ["dodged", "dodged"] ["missed", "missed"]
  parry: { "breaks": ["missed"], "holds": ["parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry"], "drawn": { "breaks": "under", "holds": "slant" }, "ids": { "breaks": "low_hew", "holds": "falling_cut" } }
  [FAIL] [GR2] a parry against falling_cut: ["parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry"], against low_hew: ["missed"]
  [PASS] [GR4] drawn: { "breaks": "under", "holds": "slant" }
  parry: { "breaks": [], "holds": ["parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry"], "drawn": { "holds": "slant" }, "ids": { "holds": "falling_cut" } }
  [FAIL] [GF] planted, the rules swapped: { "holds": "falling_cut" } { "holds": "slant" }
GORM_READ_SUMMARY: passed=4 failed=2
```
