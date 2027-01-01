# Result 0101_041137_creatures-p4_gt4 (FINAL)
- branch: claude/prod-creatures-language-p4; run on cb5ece8c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_gorm_read | --fixed-fps 60 | RED (exit 1) | 216 | 4.4 | 0 | - | cb5ece8c |

test_gorm_read, the failing lines:
```
  [FAIL] [GR2] a parry against falling_cut: ["parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry", "parry"], against low_hew: ["missed"]
  [FAIL] [GF] planted, the rules swapped: { "holds": "falling_cut" } { "holds": "slant" }
GORM_READ_SUMMARY: passed=4 failed=2
```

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
```
