# Result 1231_213120_dungeons-t40-p4_gt4 (FINAL)
- branch: claude/prod-dungeons-p4; run on 30a1dcff; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 3 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 249 | 3.3 | 0 | - | 30a1dcff |
| test_db_barrow_king | - | PASS | 354 | 3.9 | 0 | - | 30a1dcff |
| test_db_lord_event | - | PASS | 1230 | 3.8 | 0 | - | 30a1dcff |

test_db_barrow_king, the lines asked for:
```
  [PASS] BK1 his seat in 5 places: open floor of the last room, off the ways in; his book a room before (["10 m across, 100% floor", "10 m across, 100% floor", "10 m across, 100% floor", "10 m across, 100% floor", "10 m across, 100% floor"]) -- []
  [PASS] BK1 the king has the name that is cut in the stone of his hall -- ["ORRIN", "ORRIN", "ORRIN", "ORRIN", "ORRIN"], the stone ORRIN
  [PASS] BK1 a journey from before keeps the king it had (and the row above would be red with his name) -- ["BEORNOTH", "BEORNOTH", "WIGMUND", "BEORNOTH", "HRODGAR"]
  [PASS] BK2 the barrow king, by name, his row's three phases, no false strokes here -- Orrin Fordkeeper
  [PASS] BK2 he has the weight of the first tier -- health 330, blow 15
  [PASS] BK2 the session knows the same place by its site id, and nobody else's -- {  }
  [PASS] BK2 his name can be spoken to him only while he stands open -- on guard false, open true, the key there: b|end:rest
  [PASS] BK2 anything else the key could do there goes before it (planted: a book at his feet) -- b|planted
  [PASS] BF4 planted: without his row nobody stands there (BK2 would name it)
  [PASS] BK3 the faction's save is the same with him as without -- 9 bodies, 8 in the save
  [PASS] BK3 a state saved before he was there is taken, and he sits there
  [PASS] BF2 planted: counted into the faction, an older save would be refused
  [PASS] BK4 with a hero at his door he keeps his seat -- { &"engaged": false, &"seated": true, &"awake": false, &"went": 0.0, &"held": 0, &"house": 3, &"lines": [] }
  [PASS] BK4 when he comes in the king rises and says so -- ["\"Who comes to my hall unbidden?\""]
  [PASS] BK4 the dead of his hall draw back: he meets the king alone -- 3 of 3
  [PASS] BF3 planted: one who keeps no seat is up with nobody in his hall -- { &"engaged": false, &"seated": false, &"awake": true, &"went": 7.83164262771606, &"held": 0, &"house": 3, &"lines": [] }
  [PASS] BK4 he calls: one of his people comes, and when that one has fallen the next steps out some seconds later -- { &"first": 1, "waiting": 2, "after_fall": 0, "soon": 0, "later": 1 }
  [PASS] BF6 planted: with no number to hold them they all come at once -- { &"first": 3, "waiting": 0, "after_fall": 2, "soon": 2, "later": 2 }
  [PASS] BK5 beaten by one whose answer is the parry: 20 s, 100% of his health left, 0 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "parried": 6 }, flanged_mace
  [PASS] BK5 beaten by one whose answer is the dodge: 71 s, 63% of his health left, 2 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "dodged": 20, "blocked": 1, "guard_break": 1, "hit": 4 }, flanged_mace
  [PASS] BK5 beaten by one whose answer is the guard: 34 s, 58% of his health left, 1 of his kit used, through all three phases -- boss 0%, phase 2, his blows { "blocked": 5, "dodged": 3, "hit": 2, "parried": 2 }, flanged_mace
  [PASS] BK5 of his people never more than one fights at a time, though bones nobody broke get up again -- [1, 1, 1]
  [PASS] BK5 and by one who raises his guard only at the sign, half a second after it: 22 s, no more blocks than parries -- { "parried": 3, "blocked": 3, "guard_break": 1, "hit": 1 }
  [PASS] BF5 planted: a guard that stops nothing does not beat him, and the row would be red -- won false, { "blocked": 9, "dodged": 3, "hit": 2 }, boss 26%
  [PASS] BK5 the same man who also parries and rolls does no worse than behind the shield alone -- 6 won and 610 lost against 3 and 948
  [PASS] BK5 when he first breaks a shield the king has a word for it, once a fight -- [0, 1, 0, 0, 0, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1]
  [PASS] BK5 whoever reads a fifth of the signs and stands behind his shield pays for it, and can still win -- 948 health lost to the king himself in 6 fights and 3 won; 484 and 6 where the king takes no heed of the guard
  [PASS] BF5 planted: against a king who takes no heed of the guard the row would be red
  [PASS] BK5 the blow to be parried, the sweep no guard holds and the dark all came -- ["phase", "tell_heavy", "dark", "breath", "tell_sweep"]
  [PASS] BF5 planted: a dodger who mostly parried is not one
  [PASS] BK5 one who reads nothing and never raises his guard falls to him in 19 s -- boss at 34%
  [PASS] BF1 planted: with blows that weigh nothing the stranger stands
  [PASS] BK6 his fall is saved; the place is not called cleared for it -- ["0/hero_room/draugr"]
  [PASS] BK6 with him fall the dead of his hall, for good -- 3
  [PASS] BK6 his hoard is the slayer's -- 2 things more
  [PASS] BK6 his name is in the deed history -- Orrin Fordkeeper
  [PASS] BK6 one thing of his lies there to be taken -- The oath-ring of Orrin Fordkeeper
  [PASS] BK6 after save and load the hall is without him, and his thing still lies there -- ["trophy"]
  [PASS] BK6 the key takes it, once -- [@interact] Take the oath-ring of Orrin Fordkeeper
  [PASS] BK6 a save with no row for the place finds him on his seat
SUMMARY: 40/40 PASS, 0 FAIL
```
