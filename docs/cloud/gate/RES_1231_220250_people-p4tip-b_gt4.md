# Result 1231_220250_people-p4tip-b_gt4 (FINAL)
- branch: claude/prod-people-p4; run on 4904c836; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 2

**test_look_choices on 4904c836: all 8 checks green, with 2 SCRIPT ERROR lines, both the test's own.** `_piece` (test_look_choices.gd:153) makes its house by hand, `f` with door, out, side, w and d; `ValleyHouseRoom.in_house` (valley_house_room.gd:76) also reads `centre`, `half` and `looks`. With those three in `f` the lines go. As it stands `spot` breaks off there, so LC4 and LC5 may be reading less than they mean to. Seen on this sha by others before; read, not tried.
test_talk_named: 8 of 8 (its last line, "SUMMARY 0/0", is a helper's).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_talk_named | - | PASS | 592 | 5.2 | 0 | 2 | 4904c836 |
| test_look_choices (anew) | - | exit 0, but 2 SCRIPT ERROR | 236 | 4.5 | 2 | - | 4904c836 |

test_look_choices (anew), the failing lines:
```
SCRIPT ERROR: Invalid access to property or key 'centre' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'centre' on a base object of type 'Dictionary'.
SUMMARY 0/0
```
