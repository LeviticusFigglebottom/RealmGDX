# Result 1231_180841_dungeons-king2-p4_gt4 (FINAL)
- branch: claude/prod-dungeons-trial6-p4; run on 836c65e2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

Superseded by 1231_181324_dungeons-king3-p4 on a5b071bf. Only test_db_barrow_king had begun and runs to its end here; test_valley_site_dungeon_mount (GT5) and test_db_lord_ship (GT4) run on the newer commit.

Read with the newer commit in mind: the BK4 row is rewritten on a5b071bf (one at a time instead of two), so this red may be answered there. The rows for BK5 are the same in both test files: whether those two reds stand on a5b071bf is what the run of GT5 on 1231_181324 will say. Not looked for a cause here.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_db_barrow_king | - | RED (exit 1) | 240 | 3.9 | 0 | - | 836c65e2 |

test_db_barrow_king, the failing lines:
```
  [FAIL] BK4 he calls: two of his people come, and when one has fallen the next steps out some seconds later -- { &"first": 2, "waiting": 1, "after_fall": 1, "soon": 1, "later": 1 }
  [FAIL] BK5 beaten by one whose answer is the guard: 53 s, 65% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 3, "blocked": 2, "guard_break": 1 }, flanged_mace
  [FAIL] BK5 the blow to be parried, the sweep no guard holds and the dark all came -- ["phase", "tell_heavy", "dark", "breath"]
SUMMARY: 27/30 PASS, 3 FAIL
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
  [FAIL] BK4 he calls: two of his people come, and when one has fallen the next steps out some seconds later -- { &"first": 2, "waiting": 1, "after_fall": 1, "soon": 1, "later": 1 }
  [PASS] BF6 planted: with no number to hold them they all come at once -- { &"first": 3, "waiting": 0, "after_fall": 2, "soon": 2, "later": 2 }
  [PASS] BK5 beaten by one whose answer is the parry: 28 s, 92% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 6 }, flanged_mace
  [PASS] BK5 beaten by one whose answer is the dodge: 132 s, 73% of his health left, 2 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "dodged": 7, "blocked": 1 }, flanged_mace
  [FAIL] BK5 beaten by one whose answer is the guard: 53 s, 65% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 3, "blocked": 2, "guard_break": 1 }, flanged_mace
  [FAIL] BK5 the blow to be parried, the sweep no guard holds and the dark all came -- ["phase", "tell_heavy", "dark", "breath"]
  [PASS] BF5 planted: a dodger who mostly parried is not one
  [PASS] BK5 one who reads nothing and never raises his guard falls to him in 20 s -- boss at 21%
  [PASS] BF1 planted: with blows that weigh nothing the stranger stands
  [PASS] BK6 his fall is saved; the place is not called cleared for it -- ["0/hero_room/draugr"]
  [PASS] BK6 with him fall the dead of his hall, for good -- 3
  [PASS] BK6 his hoard is the slayer's -- 2 things more
  [PASS] BK6 his name is in the deed history -- Beornoth Under-Lord
  [PASS] BK6 one thing of his lies there to be taken -- The oath-ring of Beornoth Under-Lord
  [PASS] BK6 after save and load the hall is without him, and his thing still lies there -- ["trophy"]
  [PASS] BK6 the key takes it, once -- [@interact] Take the oath-ring of Beornoth Under-Lord
  [PASS] BK6 a save with no row for the place finds him on his seat
SUMMARY: 27/30 PASS, 3 FAIL
```
