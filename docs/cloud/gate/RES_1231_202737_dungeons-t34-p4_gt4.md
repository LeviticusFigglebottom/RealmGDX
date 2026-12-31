# Result 1231_202737_dungeons-t34-p4_gt4 (part, 20:36 UTC, 13 to come)
- branch: claude/prod-dungeons-trial35-p4; run on 59456d6b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

taken by GT4: the whole table (thirteen runs of thirty fights, A = 8aa859bc, B = 59456d6b) and test_db_barrow_king on B. FREE: test_db_lord_event, test_db_barrow_refuge, test_db_barrow_e2e. The table grows here as the rows end.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_db_barrow_king | - | RED (exit 1) | 302 | 3.9 | 0 | - | 59456d6b |

test_db_barrow_king, the failing lines:
```
  [FAIL] BF5 planted: a guard that stops nothing does not beat him, and the row would be red -- won true, { "blocked": 8, "dodged": 5, "hit": 4 }, boss 0%
  [FAIL] BK5 whoever reads a fifth of the signs and stands behind his shield pays for it, and can still win -- 977 health lost in 6 fights and 5 won; 800 and 6 where the king takes no heed of the guard
SUMMARY: 33/35 PASS, 2 FAIL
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
  [PASS] BK4 when he comes in the king rises and says so -- ["Beornoth Under-Lord rises from the high seat, the grave-gold still on his brow. \"Who comes to my hall unbidden?\""]
  [PASS] BK4 the dead of his hall draw back: he meets the king alone -- 3 of 3
  [PASS] BF3 planted: one who keeps no seat is up with nobody in his hall -- { &"engaged": false, &"seated": false, &"awake": true, &"went": 7.83164262771606, &"held": 0, &"house": 3, &"lines": [] }
  [PASS] BK4 he calls: one of his people comes, and when that one has fallen the next steps out some seconds later -- { &"first": 1, "waiting": 2, "after_fall": 0, "soon": 0, "later": 1 }
  [PASS] BF6 planted: with no number to hold them they all come at once -- { &"first": 3, "waiting": 0, "after_fall": 2, "soon": 2, "later": 2 }
  [PASS] BK5 beaten by one whose answer is the parry: 20 s, 100% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 6 }, flanged_mace
  [PASS] BK5 beaten by one whose answer is the dodge: 42 s, 74% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "dodged": 15, "blocked": 1 }, flanged_mace
  [PASS] BK5 beaten by one whose answer is the guard: 43 s, 75% of his health left, 2 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "blocked": 9, "dodged": 5, "hit": 2, "parried": 1 }, flanged_mace
  [PASS] BK5 of his people never more than one fights at a time, though bones nobody broke get up again -- [1, 1, 1]
  [PASS] BK5 and by one who raises his guard only at the sign, half a second after it: 22 s, no more blocks than parries -- { "parried": 3, "blocked": 3, "guard_break": 1, "hit": 1 }
  [FAIL] BF5 planted: a guard that stops nothing does not beat him, and the row would be red -- won true, { "blocked": 8, "dodged": 5, "hit": 4 }, boss 0%
  [FAIL] BK5 whoever reads a fifth of the signs and stands behind his shield pays for it, and can still win -- 977 health lost in 6 fights and 5 won; 800 and 6 where the king takes no heed of the guard
  [PASS] BF5 planted: against a king who takes no heed of the guard the row would be red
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
SUMMARY: 33/35 PASS, 2 FAIL
```

To come: duel2 1 dodge 0.5 one press A, duel2 1 dodge 0.5 one press B, duel2 2 dodge 0.35 one press A, duel2 2 dodge 0.35 one press B, duel2 3 dodge 0.35 A, duel2 3 dodge 0.35 B, duel2 4 guard_up 0.2 A, duel2 4 guard_up 0.2 B, duel2 5 guard_up 0.35 A, duel2 5 guard_up 0.35 B, duel2 6 plain_reader 0.35 A, duel2 6 plain_reader 0.35 B, duel2 7 plain_reader 0.35 no heed B
