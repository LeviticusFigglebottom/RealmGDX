# Result 0101_041231_creatures-p4_gt4 (FINAL)
- branch: claude/prod-creatures-gormbefore-p4; run on 407e1739; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**Before (407e1739): GR2, GR4 and GF red, as you expected; GR3 too, by one "missed" of four for who only stands there.** The blows are overhead_chop (breaks the guard, drawn overhead) and sweep (turned, drawn right). Here both came against the parry too: 2 of 4 and 2 of 6. The lines stand:, roll:, parry: in full below; after: 0101_041137.
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_gorm_read | --fixed-fps 60 | RED (exit 1) | 173 | 4.4 | 0 | - | 407e1739 |

test_gorm_read, the lines asked for:
```
  stand: { "breaks": ["hit", "missed"], "holds": ["hit", "hit"], "drawn": { "breaks": "overhead", "holds": "right" }, "ids": { "breaks": "overhead_chop", "holds": "sweep" } }
  [PASS] [GR1] no guard holds overhead_chop, a parry turns sweep
  [FAIL] [GR3] who stands there is struck: ["hit", "missed"] ["hit", "hit"]
  roll: { "breaks": ["missed", "missed"], "holds": ["missed", "missed"], "drawn": { "breaks": "overhead", "holds": "right" }, "ids": { "breaks": "overhead_chop", "holds": "sweep" } }
  [PASS] [GR3] a roll: ["missed", "missed"] ["missed", "missed"]
  parry: { "breaks": ["guard_broken", "missed"], "holds": ["parry", "missed"], "drawn": { "breaks": "overhead", "holds": "right" }, "ids": { "breaks": "overhead_chop", "holds": "sweep" } }
  [FAIL] [GR2] a parry against sweep: ["parry", "missed"], against overhead_chop: ["guard_broken", "missed"]
  [FAIL] [GR4] drawn: { "breaks": "overhead", "holds": "right" }
  parry: { "breaks": ["guard_broken", "missed"], "holds": ["parry", "parry", "parry", "missed"], "drawn": { "holds": "right", "breaks": "overhead" }, "ids": { "holds": "sweep", "breaks": "overhead_chop" } }
  [FAIL] [GF] planted, the rules swapped: { "holds": "sweep", "breaks": "overhead_chop" } { "holds": "right", "breaks": "overhead" }
GORM_READ_SUMMARY: passed=2 failed=4
```
