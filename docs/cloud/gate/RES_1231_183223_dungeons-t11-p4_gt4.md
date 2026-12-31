# Result 1231_183223_dungeons-t11-p4_gt4 (FINAL)
- branch: claude/prod-dungeons-trial11-p4; run on b21b8d14; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 6 pass, 0 not green; SCRIPT ERROR 0

**The pause makes no difference in pause3: 1n6, 1n4, 1n3, 1n2 and 1n1 give the same 30 ROW lines, letter for letter** (only the game's name differs). 1n6 and 1n4 are also the same as on 57740100, before the cure of BK4. Measured: that. Read from the code, not tried: `next_add_s` does reach the plan (db_barrow.gd:64), but the duel's bot is told to strike the king alone (`bot._force_id = bl.boss_id` in `_duel`, test_db_barrow_king.gd), so perhaps none of his people falls, and no pause ever begins. If so this tool cannot choose the pause, and a bot who strikes down who stands before him would be wanted.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| pause3 1n6 | --games=1n6 | PASS | 172 | 3.7 | 0 | - | b21b8d14 |
| pause3 1n4 | --games=1n4 | PASS | 173 | 3.7 | 0 | - | b21b8d14 |
| pause3 1n3 | --games=1n3 | PASS | 181 | 3.7 | 0 | - | b21b8d14 |
| pause3 1n2 | --games=1n2 | PASS | 235 | 3.7 | 0 | - | b21b8d14 |
| pause3 1n1 | --games=1n1 | PASS | 245 | 3.7 | 0 | - | b21b8d14 |
| pause3 99n6 | --games=99n6 | PASS | 300 | 3.7 | 0 | - | b21b8d14 |

pause3 1n6, the lines asked for:
```
TABLE game 1n6 style parry: won 10, by its own answer 10 of 10, all blows { "parried": 62, "hit": 2 }
TABLE game 1n6 style dodge: won 10, by its own answer 10 of 10, all blows { "dodged": 140, "blocked": 19, "guard_break": 9, "hit": 17 }
ROW game 1n6 style guard seed 7: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n6 style guard seed 1: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n6 style guard seed 2: WON 22 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n6 style guard seed 3: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n6 style guard seed 4: WON 25 s phase 2 answered false { "parried": 4, "blocked": 3, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n6 style guard seed 5: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n6 style guard seed 6: WON 22 s phase 2 answered false { "parried": 3, "blocked": 3, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n6 style guard seed 8: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n6 style guard seed 9: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n6 style guard seed 10: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
TABLE game 1n6 style guard: won 10, by its own answer 0 of 10, all blows { "parried": 31, "blocked": 30, "guard_break": 8, "hit": 2 }
```

pause3 1n4, the lines asked for:
```
TABLE game 1n4 style parry: won 10, by its own answer 10 of 10, all blows { "parried": 62, "hit": 2 }
TABLE game 1n4 style dodge: won 10, by its own answer 10 of 10, all blows { "dodged": 140, "blocked": 19, "guard_break": 9, "hit": 17 }
ROW game 1n4 style guard seed 7: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n4 style guard seed 1: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n4 style guard seed 2: WON 22 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n4 style guard seed 3: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n4 style guard seed 4: WON 25 s phase 2 answered false { "parried": 4, "blocked": 3, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n4 style guard seed 5: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n4 style guard seed 6: WON 22 s phase 2 answered false { "parried": 3, "blocked": 3, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n4 style guard seed 8: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n4 style guard seed 9: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n4 style guard seed 10: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
TABLE game 1n4 style guard: won 10, by its own answer 0 of 10, all blows { "parried": 31, "blocked": 30, "guard_break": 8, "hit": 2 }
```

pause3 1n3, the lines asked for:
```
TABLE game 1n3 style parry: won 10, by its own answer 10 of 10, all blows { "parried": 62, "hit": 2 }
TABLE game 1n3 style dodge: won 10, by its own answer 10 of 10, all blows { "dodged": 140, "blocked": 19, "guard_break": 9, "hit": 17 }
ROW game 1n3 style guard seed 7: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n3 style guard seed 1: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n3 style guard seed 2: WON 22 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n3 style guard seed 3: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n3 style guard seed 4: WON 25 s phase 2 answered false { "parried": 4, "blocked": 3, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n3 style guard seed 5: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n3 style guard seed 6: WON 22 s phase 2 answered false { "parried": 3, "blocked": 3, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n3 style guard seed 8: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n3 style guard seed 9: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n3 style guard seed 10: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
TABLE game 1n3 style guard: won 10, by its own answer 0 of 10, all blows { "parried": 31, "blocked": 30, "guard_break": 8, "hit": 2 }
```

pause3 1n2, the lines asked for:
```
TABLE game 1n2 style parry: won 10, by its own answer 10 of 10, all blows { "parried": 62, "hit": 2 }
TABLE game 1n2 style dodge: won 10, by its own answer 10 of 10, all blows { "dodged": 140, "blocked": 19, "guard_break": 9, "hit": 17 }
ROW game 1n2 style guard seed 7: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n2 style guard seed 1: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n2 style guard seed 2: WON 22 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n2 style guard seed 3: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n2 style guard seed 4: WON 25 s phase 2 answered false { "parried": 4, "blocked": 3, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n2 style guard seed 5: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n2 style guard seed 6: WON 22 s phase 2 answered false { "parried": 3, "blocked": 3, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n2 style guard seed 8: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n2 style guard seed 9: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n2 style guard seed 10: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
TABLE game 1n2 style guard: won 10, by its own answer 0 of 10, all blows { "parried": 31, "blocked": 30, "guard_break": 8, "hit": 2 }
```

pause3 1n1, the lines asked for:
```
TABLE game 1n1 style parry: won 10, by its own answer 10 of 10, all blows { "parried": 62, "hit": 2 }
TABLE game 1n1 style dodge: won 10, by its own answer 10 of 10, all blows { "dodged": 140, "blocked": 19, "guard_break": 9, "hit": 17 }
ROW game 1n1 style guard seed 7: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n1 style guard seed 1: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n1 style guard seed 2: WON 22 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n1 style guard seed 3: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n1 style guard seed 4: WON 25 s phase 2 answered false { "parried": 4, "blocked": 3, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n1 style guard seed 5: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n1 style guard seed 6: WON 22 s phase 2 answered false { "parried": 3, "blocked": 3, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n1 style guard seed 8: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n1 style guard seed 9: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n1 style guard seed 10: WON 21 s phase 2 answered false { "parried": 3, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
TABLE game 1n1 style guard: won 10, by its own answer 0 of 10, all blows { "parried": 31, "blocked": 30, "guard_break": 8, "hit": 2 }
```

pause3 99n6, the lines asked for:
```
TABLE game 99n6 style parry: won 10, by its own answer 10 of 10, all blows { "parried": 48, "hit": 2 }
TABLE game 99n6 style dodge: won 0, by its own answer 10 of 10, all blows { "dodged": 70, "parried": 1, "hit": 3 }
ROW game 99n6 style guard seed 7: WON 29 s phase 2 answered false { "parried": 5, "missed": 1, "blocked": 2 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "tell_heavy", "breath"]
ROW game 99n6 style guard seed 1: WON 29 s phase 2 answered false { "parried": 4, "missed": 1, "blocked": 2, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "tell_heavy", "breath"]
ROW game 99n6 style guard seed 2: WON 31 s phase 2 answered false { "parried": 6, "missed": 2, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "tell_sweep", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 99n6 style guard seed 3: WON 32 s phase 2 answered false { "parried": 5, "missed": 1, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "tell_heavy", "breath", "breath"]
ROW game 99n6 style guard seed 4: WON 32 s phase 2 answered false { "parried": 5, "missed": 1, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "tell_heavy", "breath", "breath"]
ROW game 99n6 style guard seed 5: WON 33 s phase 2 answered false { "parried": 5, "missed": 1, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "tell_heavy", "breath", "breath"]
ROW game 99n6 style guard seed 6: WON 34 s phase 2 answered false { "parried": 5, "missed": 1, "blocked": 2, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "tell_heavy", "breath", "breath"]
ROW game 99n6 style guard seed 8: WON 32 s phase 2 answered false { "parried": 5, "missed": 1, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "tell_heavy", "breath", "breath"]
ROW game 99n6 style guard seed 9: WON 32 s phase 2 answered false { "parried": 4, "missed": 1, "blocked": 3, "guard_break": 1, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "tell_heavy", "breath", "breath", "breath", "tell_heavy"]
ROW game 99n6 style guard seed 10: WON 32 s phase 2 answered false { "parried": 5, "missed": 1, "blocked": 3, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "tell_heavy", "breath", "breath"]
TABLE game 99n6 style guard: won 10, by its own answer 0 of 10, all blows { "parried": 49, "missed": 11, "blocked": 24, "hit": 3, "guard_break": 7 }
```
