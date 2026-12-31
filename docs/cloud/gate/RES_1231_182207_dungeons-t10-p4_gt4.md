# Result 1231_182207_dungeons-t10-p4_gt4 (final)
- branch: claude/prod-dungeons-trial10-p4; run on 57740100; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 3 pass, 1 not green; SCRIPT ERROR 0

**test_db_barrow_king, two reds, the same two and the same numbers as GT5 has on a5b071bf.** The causes below are READ from the code, not tried:
- **BK4** (`later` 0, wanted 1): after the pause `_add_tick` calls `_start_room(["adds"])` with `most` = 1 and walks `add_ids` from the front. The one who has just fallen comes first, and his bones are whole (the test only sets `alive = false`), so `_bones_whole(rec)` gives HIM `rise_at` and counts him: n = 1, the loop breaks, and the one who waits stays held. If so it is the game's too: with one out at a time, a man felled and not broken rises again and again before the next steps out. Either the turn call (`_add_turn`) passes over the fallen, or the row allows for it.
- **BK5, the guard** (21 s, won, all three phases): the row wants more blows blocked than parried; it was 3 and 3 (`answered_by` asks for strictly more). The fight itself was won, with 94% of his health left.

test_valley_site_dungeon_mount is not mine and was free at 18:23 UTC.

The lane has mended BK4 on b21b8d14 (1231_183223). pause3 on this commit is measured WITH that fault; 1n3, 1n2 and 1n1 are left out here and run on b21b8d14.

test_db_barrow_refuge: killed for memory after 16 minutes without a line (a game of GT4's own beside it, not the suite): no verdict; it runs on 3a1f360e (1231_184559). test_barrow_halls: not begun, dropped on the lane's word.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_db_barrow_king | - | RED (exit 1) | 221 | 3.9 | 0 | - | 57740100 |
| pause3 99n6 | --games=99n6 | PASS | 217 | 3.7 | 0 | - | 57740100 |
| pause3 1n6 | --games=1n6 | PASS | 183 | 3.7 | 0 | - | 57740100 |
| pause3 1n4 | --games=1n4 | PASS | 173 | 3.7 | 0 | - | 57740100 |

test_db_barrow_king, the failing lines:
```
  [FAIL] BK4 he calls: one of his people comes, and when that one has fallen the next steps out some seconds later -- { &"first": 1, "waiting": 2, "after_fall": 0, "soon": 0, "later": 0 }
  [FAIL] BK5 beaten by one whose answer is the guard: 21 s, 94% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 3, "blocked": 3, "guard_break": 1 }, flanged_mace
SUMMARY: 28/30 PASS, 2 FAIL
```

test_db_barrow_king, the lines asked for:
```
  [PASS] BK1 his seat in 5 places: open floor of the last room, off the ways in; his book a room before (["10 m across, 100% floor", "10 m across, 100% floor", "10 m across, 100% floor", "10 m across, 100% floor", "10 m across, 100% floor"]) -- []
  [PASS] BK2 the barrow king, by name, his row's three phases, no false strokes here -- Beornoth Under-Lord
  [PASS] BK2 he has the weight of the first tier -- health 330, blow 15
  [PASS] BK2 the session knows the same place by its site id, and nobody else's -- {  }
  [PASS] BK2 where his name is spoken takes the key from neither the stone nor the chest (planted: at his seat it would) -- 2.7 m from his seat
  [PASS] BF4 planted: without his row nobody stands there (BK2 would name it)
  [PASS] BK3 the faction's save is the same with him as without -- 9 bodies, 8 in the save
  [PASS] BK3 a state saved before he was there is taken, and he sits there
  [PASS] BF2 planted: counted into the faction, an older save would be refused
  [PASS] BK4 with a hero at his door he keeps his seat -- { &"engaged": false, &"seated": true, &"awake": false, &"went": 0.0, &"held": 0, &"house": 3, &"lines": [] }
  [PASS] BK4 when he comes in the king rises and says so -- ["Beornoth Under-Lord rises from the high seat, the grave-gold still on his brow. \"Who comes to my hall unbidden?\"", "The dead along the walls draw back. He will have you to himself first."]
  [PASS] BK4 the dead of his hall draw back: he meets the king alone -- 3 of 3
  [PASS] BF3 planted: one who keeps no seat is up with nobody in his hall -- { &"engaged": false, &"seated": false, &"awake": true, &"went": 7.83164262771606, &"held": 0, &"house": 3, &"lines": [] }
  [FAIL] BK4 he calls: one of his people comes, and when that one has fallen the next steps out some seconds later -- { &"first": 1, "waiting": 2, "after_fall": 0, "soon": 0, "later": 0 }
  [PASS] BF6 planted: with no number to hold them they all come at once -- { &"first": 3, "waiting": 0, "after_fall": 2, "soon": 2, "later": 2 }
  [PASS] BK5 beaten by one whose answer is the parry: 20 s, 100% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 6 }, flanged_mace
  [PASS] BK5 beaten by one whose answer is the dodge: 65 s, 74% of his health left, 1 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "dodged": 16, "blocked": 2, "guard_break": 1, "hit": 2 }, flanged_mace
  [FAIL] BK5 beaten by one whose answer is the guard: 21 s, 94% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 3, "blocked": 3, "guard_break": 1 }, flanged_mace
  [PASS] BK5 the blow to be parried, the sweep no guard holds and the dark all came -- ["phase", "tell_heavy", "dark", "breath", "tell_sweep"]
  [PASS] BF5 planted: a dodger who mostly parried is not one
  [PASS] BK5 one who reads nothing and never raises his guard falls to him in 19 s -- boss at 34%
  [PASS] BF1 planted: with blows that weigh nothing the stranger stands
  [PASS] BK6 his fall is saved; the place is not called cleared for it -- ["0/hero_room/draugr"]
  [PASS] BK6 with him fall the dead of his hall, for good -- 3
  [PASS] BK6 his hoard is the slayer's -- 2 things more
  [PASS] BK6 his name is in the deed history -- Beornoth Under-Lord
  [PASS] BK6 one thing of his lies there to be taken -- The oath-ring of Beornoth Under-Lord
  [PASS] BK6 after save and load the hall is without him, and his thing still lies there -- ["trophy"]
  [PASS] BK6 the key takes it, once -- [@interact] Take the oath-ring of Beornoth Under-Lord
  [PASS] BK6 a save with no row for the place finds him on his seat
SUMMARY: 28/30 PASS, 2 FAIL
```

pause3 99n6, the lines asked for:
```
ROW game 99n6 style parry seed 7: WON 62 s phase 2 answered true { "parried": 8, "hit": 1 } cues ["phase", "tell_heavy", "phase", "phase", "dark", "breath", "tell_heavy", "tell_heavy", "dark", "breath"]
ROW game 99n6 style parry seed 1: WON 46 s phase 2 answered true { "parried": 6 } cues ["phase", "tell_heavy", "phase", "phase", "dark", "breath", "tell_heavy", "breath", "dark"]
ROW game 99n6 style parry seed 2: WON 55 s phase 2 answered true { "parried": 3, "hit": 1 } cues ["phase", "tell_heavy", "phase", "phase", "dark", "dark"]
ROW game 99n6 style parry seed 3: WON 50 s phase 2 answered true { "parried": 6 } cues ["phase", "tell_heavy", "phase", "phase", "dark", "breath", "tell_heavy", "dark"]
ROW game 99n6 style parry seed 4: WON 61 s phase 2 answered true { "parried": 4 } cues ["phase", "tell_heavy", "phase", "phase", "dark", "dark"]
ROW game 99n6 style parry seed 5: WON 61 s phase 2 answered true { "parried": 4 } cues ["phase", "tell_heavy", "phase", "phase", "dark", "dark"]
ROW game 99n6 style parry seed 6: WON 55 s phase 2 answered true { "parried": 4 } cues ["phase", "tell_heavy", "phase", "phase", "dark", "dark"]
ROW game 99n6 style parry seed 8: WON 62 s phase 2 answered true { "parried": 4 } cues ["phase", "tell_heavy", "phase", "phase", "dark", "dark"]
ROW game 99n6 style parry seed 9: WON 48 s phase 2 answered true { "parried": 5 } cues ["phase", "tell_heavy", "phase", "phase", "dark", "breath", "tell_heavy", "dark"]
ROW game 99n6 style parry seed 10: WON 59 s phase 2 answered true { "parried": 4 } cues ["phase", "tell_heavy", "phase", "phase", "dark", "dark"]
TABLE game 99n6 style parry: won 10, by its own answer 10 of 10, all blows { "parried": 48, "hit": 2 }
ROW game 99n6 style dodge seed 7: dead 132 s phase 2 answered true { "dodged": 7 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark"]
ROW game 99n6 style dodge seed 1: dead 143 s phase 2 answered true { "dodged": 8, "parried": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "tell_heavy"]
ROW game 99n6 style dodge seed 2: dead 92 s phase 2 answered true { "dodged": 6, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark"]
ROW game 99n6 style dodge seed 3: dead 105 s phase 2 answered true { "dodged": 7 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark"]
ROW game 99n6 style dodge seed 4: dead 82 s phase 2 answered true { "dodged": 7 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "dark"]
ROW game 99n6 style dodge seed 5: dead 109 s phase 2 answered true { "dodged": 6, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "dark", "dark"]
ROW game 99n6 style dodge seed 6: dead 187 s phase 2 answered true { "dodged": 7 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "dark"]
ROW game 99n6 style dodge seed 8: dead 116 s phase 2 answered true { "dodged": 8 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark"]
ROW game 99n6 style dodge seed 9: dead 104 s phase 2 answered true { "dodged": 8 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "dark"]
ROW game 99n6 style dodge seed 10: dead 134 s phase 2 answered true { "dodged": 6, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "dark"]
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

pause3 1n6, the lines asked for:
```
ROW game 1n6 style parry seed 7: WON 20 s phase 2 answered true { "parried": 6 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n6 style parry seed 1: WON 20 s phase 2 answered true { "parried": 6 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n6 style parry seed 2: WON 25 s phase 2 answered true { "parried": 7 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n6 style parry seed 3: WON 20 s phase 2 answered true { "parried": 6 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n6 style parry seed 4: WON 22 s phase 2 answered true { "parried": 6, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath"]
ROW game 1n6 style parry seed 5: WON 20 s phase 2 answered true { "parried": 6 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n6 style parry seed 6: WON 27 s phase 2 answered true { "parried": 7, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n6 style parry seed 8: WON 20 s phase 2 answered true { "parried": 6 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n6 style parry seed 9: WON 20 s phase 2 answered true { "parried": 6 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n6 style parry seed 10: WON 20 s phase 2 answered true { "parried": 6 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
TABLE game 1n6 style parry: won 10, by its own answer 10 of 10, all blows { "parried": 62, "hit": 2 }
ROW game 1n6 style dodge seed 7: WON 65 s phase 2 answered true { "dodged": 16, "blocked": 2, "guard_break": 1, "hit": 2 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "tell_sweep", "tell_heavy", "tell_sweep", "phase", "dark", "breath", "breath", "breath"]
ROW game 1n6 style dodge seed 1: WON 52 s phase 2 answered true { "dodged": 15, "blocked": 2, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "tell_sweep", "tell_heavy", "tell_sweep", "phase", "dark", "breath", "breath", "breath"]
ROW game 1n6 style dodge seed 2: WON 51 s phase 2 answered true { "dodged": 13, "hit": 1, "blocked": 2, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "tell_sweep", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n6 style dodge seed 3: WON 61 s phase 2 answered true { "dodged": 18, "blocked": 2, "hit": 1, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "tell_sweep", "tell_heavy", "phase", "dark", "breath", "tell_heavy", "breath", "breath"]
ROW game 1n6 style dodge seed 4: WON 53 s phase 2 answered true { "dodged": 13, "blocked": 2, "guard_break": 1, "hit": 2 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "tell_sweep", "tell_heavy", "phase", "dark", "breath", "breath", "tell_heavy", "breath"]
ROW game 1n6 style dodge seed 5: WON 54 s phase 2 answered true { "dodged": 11, "blocked": 2, "guard_break": 1, "hit": 3 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "tell_sweep", "tell_heavy", "phase", "dark", "breath", "breath", "tell_heavy", "breath"]
ROW game 1n6 style dodge seed 6: WON 52 s phase 2 answered true { "dodged": 12, "blocked": 2, "guard_break": 1, "hit": 3 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "tell_sweep", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n6 style dodge seed 8: WON 63 s phase 2 answered true { "dodged": 17, "blocked": 2, "guard_break": 1, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "tell_sweep", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n6 style dodge seed 9: WON 46 s phase 2 answered true { "dodged": 12, "blocked": 2, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "tell_sweep", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n6 style dodge seed 10: WON 52 s phase 2 answered true { "dodged": 13, "blocked": 1, "guard_break": 1, "hit": 3 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "tell_sweep", "tell_heavy", "phase", "dark", "breath", "breath", "tell_heavy", "breath"]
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
ROW game 1n4 style parry seed 7: WON 20 s phase 2 answered true { "parried": 6 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n4 style parry seed 1: WON 20 s phase 2 answered true { "parried": 6 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n4 style parry seed 2: WON 25 s phase 2 answered true { "parried": 7 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n4 style parry seed 3: WON 20 s phase 2 answered true { "parried": 6 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n4 style parry seed 4: WON 22 s phase 2 answered true { "parried": 6, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath"]
ROW game 1n4 style parry seed 5: WON 20 s phase 2 answered true { "parried": 6 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n4 style parry seed 6: WON 27 s phase 2 answered true { "parried": 7, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n4 style parry seed 8: WON 20 s phase 2 answered true { "parried": 6 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n4 style parry seed 9: WON 20 s phase 2 answered true { "parried": 6 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n4 style parry seed 10: WON 20 s phase 2 answered true { "parried": 6 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
TABLE game 1n4 style parry: won 10, by its own answer 10 of 10, all blows { "parried": 62, "hit": 2 }
ROW game 1n4 style dodge seed 7: WON 65 s phase 2 answered true { "dodged": 16, "blocked": 2, "guard_break": 1, "hit": 2 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "tell_sweep", "tell_heavy", "tell_sweep", "phase", "dark", "breath", "breath", "breath"]
ROW game 1n4 style dodge seed 1: WON 52 s phase 2 answered true { "dodged": 15, "blocked": 2, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "tell_sweep", "tell_heavy", "tell_sweep", "phase", "dark", "breath", "breath", "breath"]
ROW game 1n4 style dodge seed 2: WON 51 s phase 2 answered true { "dodged": 13, "hit": 1, "blocked": 2, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "tell_sweep", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n4 style dodge seed 3: WON 61 s phase 2 answered true { "dodged": 18, "blocked": 2, "hit": 1, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "tell_sweep", "tell_heavy", "phase", "dark", "breath", "tell_heavy", "breath", "breath"]
ROW game 1n4 style dodge seed 4: WON 53 s phase 2 answered true { "dodged": 13, "blocked": 2, "guard_break": 1, "hit": 2 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "tell_sweep", "tell_heavy", "phase", "dark", "breath", "breath", "tell_heavy", "breath"]
ROW game 1n4 style dodge seed 5: WON 54 s phase 2 answered true { "dodged": 11, "blocked": 2, "guard_break": 1, "hit": 3 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "tell_sweep", "tell_heavy", "phase", "dark", "breath", "breath", "tell_heavy", "breath"]
ROW game 1n4 style dodge seed 6: WON 52 s phase 2 answered true { "dodged": 12, "blocked": 2, "guard_break": 1, "hit": 3 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "tell_sweep", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n4 style dodge seed 8: WON 63 s phase 2 answered true { "dodged": 17, "blocked": 2, "guard_break": 1, "hit": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "tell_sweep", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n4 style dodge seed 9: WON 46 s phase 2 answered true { "dodged": 12, "blocked": 2, "guard_break": 1 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "tell_sweep", "tell_heavy", "phase", "dark", "breath", "breath", "breath", "tell_heavy"]
ROW game 1n4 style dodge seed 10: WON 52 s phase 2 answered true { "dodged": 13, "blocked": 1, "guard_break": 1, "hit": 3 } cues ["phase", "tell_heavy", "phase", "tell_heavy", "tell_sweep", "tell_heavy", "phase", "dark", "breath", "breath", "tell_heavy", "breath"]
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
