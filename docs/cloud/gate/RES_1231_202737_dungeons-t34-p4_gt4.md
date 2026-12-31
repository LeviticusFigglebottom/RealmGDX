# Result 1231_202737_dungeons-t34-p4_gt4 (part, 20:36 UTC, 12 to come)
- branch: claude/prod-dungeons-trial35-p4; run on 59456d6b, 8aa859bc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

taken by GT4: the whole table (thirteen runs of thirty fights, A = 8aa859bc, B = 59456d6b) and test_db_barrow_king on B. FREE: test_db_lord_event, test_db_barrow_refuge, test_db_barrow_e2e. The table grows here as the rows end.

| run | won | different fights | hero left | king left | dodged | parried | blocked | hit | guard broken | lost to plain | heavy | sweep | his people |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 dodge 0.5 one press A | 22 of 30 | 30 | 30% | 2% | 232 | 0 | 0 | 188 | 0 | 2297 | 952 | 439 | 2594 |

Hero left and king left are the means of the thirty fights; blows and lost health are the sums of the thirty.

**test_db_barrow_king on B (59456d6b): 33 of 35, two reds.**
- **BK5 "whoever reads a fifth of the signs and stands behind his shield pays for it":** 977 health lost in six fights with the king's rule, 800 without it: 1.22 times as much, the row wants 1.4 (won 5 of 6 with it, 6 of 6 without).
- **BF5, planted, red for the third time, and I think by the plant itself (read from the code, not tried):** the paper guard takes `ev.damage` from the hero for every blocked blow. But `ev.damage` is the blow AFTER `dmg *= guard_k` (0.33, dungeon_bestiary.gd, `_blow`: `base["damage"] = dmg`), so a guard "that stops nothing" still stops two thirds of every plain blow. Dividing by guard_k in the plant for blocked blows (not for the guard breakers, which are not lessened), or setting guard_k to 1 while it is planted, would make it a paper guard.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_db_barrow_king | - | RED (exit 1) | 302 | 3.9 | 0 | - | 59456d6b |
| duel2 1 dodge 0.5 one press A | --games=out1n6 --readers=new --vary=1 --fights=30 --style=dodge --more=read_tell:0.5;react_jitter_s:0.1;one_press:1 | PASS | 199 | 3.7 | 0 | - | 8aa859bc |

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

duel2 1 dodge 0.5 one press A, the lines asked for:
```
DUEL game out1n6 reader new seed 7: WON 48 s king 0% hero 54% phase 2 kit 5 king's { "hit": 5, "dodged": 9 } hurt by { "king:": 47.8, "barrow_skeleton_1": 96.2, "king:sweep": 22.4, "king:heavy": 30.0 } n { "king:": 3, "barrow_skeleton_1": 12, "king:sweep": 1, "king:heavy": 1 }
DUEL game out1n6 reader new seed 1: WON 45 s king 0% hero 50% phase 2 kit 2 king's { "hit": 6, "dodged": 10 } hurt by { "king:": 83.6, "barrow_skeleton_1": 32.5, "king:sweep": 24.4 } n { "king:": 5, "barrow_skeleton_1": 4, "king:sweep": 1 }
DUEL game out1n6 reader new seed 2: WON 47 s king 0% hero 49% phase 2 kit 5 king's { "hit": 6, "dodged": 6 } hurt by { "king:": 82.1, "barrow_skeleton_1": 96.7, "king:sweep": 22.4 } n { "king:": 5, "barrow_skeleton_1": 12, "king:sweep": 1 }
DUEL game out1n6 reader new seed 3: WON 47 s king 0% hero 39% phase 2 kit 5 king's { "dodged": 9, "hit": 7 } hurt by { "king:": 86.3, "barrow_skeleton_1": 71.1, "king:sweep": 24.4, "king:heavy": 30.0 } n { "king:": 5, "barrow_skeleton_1": 9, "king:sweep": 1, "king:heavy": 1 }
DUEL game out1n6 reader new seed 4: WON 41 s king 0% hero 50% phase 2 kit 3 king's { "dodged": 5, "hit": 5 } hurt by { "king:": 66.7, "barrow_skeleton_1": 71.5, "king:sweep": 22.4 } n { "king:": 4, "barrow_skeleton_1": 9, "king:sweep": 1 }
DUEL game out1n6 reader new seed 5: WON 42 s king 0% hero 46% phase 2 kit 2 king's { "dodged": 8, "hit": 5 } hurt by { "king:heavy": 26.0, "barrow_skeleton_1": 40.4, "king:": 55.0, "king:sweep": 23.5 } n { "king:heavy": 1, "barrow_skeleton_1": 5, "king:": 3, "king:sweep": 1 }
DUEL game out1n6 reader new seed 6: dead 50 s king 9% hero 0% phase 2 kit 5 king's { "hit": 6, "dodged": 7, "downed": 1 } hurt by { "king:": 71.3, "king:heavy": 57.0, "barrow_skeleton_1": 121.7 } n { "king:": 5, "king:heavy": 2, "barrow_skeleton_1": 15 }
DUEL game out1n6 reader new seed 8: WON 53 s king 0% hero 53% phase 2 kit 5 king's { "dodged": 12, "hit": 3 } hurt by { "barrow_skeleton_1": 127.8, "king:sweep": 22.4, "king:": 17.3, "king:heavy": 30.0 } n { "barrow_skeleton_1": 16, "king:sweep": 1, "king:": 1, "king:heavy": 1 }
DUEL game out1n6 reader new seed 9: WON 41 s king 0% hero 46% phase 2 kit 2 king's { "hit": 5, "dodged": 7 } hurt by { "king:": 66.1, "king:heavy": 30.0, "barrow_skeleton_1": 48.6 } n { "king:": 4, "king:heavy": 1, "barrow_skeleton_1": 6 }
DUEL game out1n6 reader new seed 10: dead 52 s king 12% hero 0% phase 2 kit 5 king's { "hit": 8, "dodged": 7 } hurt by { "king:": 120.3, "barrow_skeleton_1": 23.6, "king:heavy": 30.0, "barrow_skeleton_2": 76.4 } n { "king:": 7, "barrow_skeleton_1": 3, "king:heavy": 1, "barrow_skeleton_2": 10 }
DUEL game out1n6 reader new seed 11: WON 58 s king 0% hero 8% phase 2 kit 5 king's { "dodged": 12, "hit": 6 } hurt by { "king:": 68.1, "barrow_skeleton_1": 121.6, "king:sweep": 22.8, "king:heavy": 30.0 } n { "king:": 4, "barrow_skeleton_1": 15, "king:sweep": 1, "king:heavy": 1 }
DUEL game out1n6 reader new seed 12: WON 52 s king 0% hero 1% phase 2 kit 5 king's { "hit": 4, "dodged": 8 } hurt by { "king:": 30.1, "king:heavy": 28.8, "barrow_skeleton_1": 165.6, "king:sweep": 24.4 } n { "king:": 2, "king:heavy": 1, "barrow_skeleton_1": 20, "king:sweep": 1 }
DUEL game out1n6 reader new seed 13: dead 42 s king 7% hero 0% phase 2 kit 5 king's { "hit": 8, "dodged": 5, "downed": 1 } hurt by { "king:": 90.7, "king:heavy": 56.5, "barrow_skeleton_1": 80.2, "king:sweep": 22.8 } n { "king:": 6, "king:heavy": 2, "barrow_skeleton_1": 10, "king:sweep": 1 }
DUEL game out1n6 reader new seed 14: WON 49 s king 0% hero 49% phase 2 kit 5 king's { "dodged": 9, "hit": 4 } hurt by { "king:": 65.4, "barrow_skeleton_1": 136.7 } n { "king:": 4, "barrow_skeleton_1": 17 }
DUEL game out1n6 reader new seed 15: WON 56 s king 0% hero 34% phase 2 kit 5 king's { "dodged": 12, "hit": 4 } hurt by { "king:heavy": 56.8, "barrow_skeleton_1": 119.6, "king:": 17.1, "king:sweep": 23.5 } n { "king:heavy": 2, "barrow_skeleton_1": 15, "king:": 1, "king:sweep": 1 }
DUEL game out1n6 reader new seed 16: WON 43 s king 0% hero 53% phase 2 kit 5 king's { "dodged": 5, "hit": 7 } hurt by { "king:": 102.2, "barrow_skeleton_1": 72.3, "king:sweep": 22.8 } n { "king:": 6, "barrow_skeleton_1": 9, "king:sweep": 1 }
DUEL game out1n6 reader new seed 17: dead 52 s king 1% hero 0% phase 2 kit 5 king's { "hit": 8, "dodged": 8 } hurt by { "king:": 96.3, "barrow_skeleton_1": 95.0, "king:heavy": 58.7 } n { "king:": 6, "barrow_skeleton_1": 12, "king:heavy": 2 }
DUEL game out1n6 reader new seed 18: WON 39 s king 0% hero 81% phase 2 kit 2 king's { "hit": 4, "dodged": 8 } hurt by { "king:": 46.8, "barrow_skeleton_1": 40.0, "king:sweep": 22.8 } n { "king:": 3, "barrow_skeleton_1": 5, "king:sweep": 1 }
DUEL game out1n6 reader new seed 19: dead 45 s king 15% hero 0% phase 2 kit 5 king's { "hit": 8, "dodged": 7, "downed": 1 } hurt by { "king:": 85.6, "king:heavy": 84.2, "barrow_skeleton_1": 80.2 } n { "king:": 6, "king:heavy": 3, "barrow_skeleton_1": 10 }
DUEL game out1n6 reader new seed 20: WON 43 s king 0% hero 31% phase 2 kit 5 king's { "dodged": 7, "hit": 8 } hurt by { "king:": 103.2, "barrow_skeleton_1": 16.2, "king:heavy": 59.3, "barrow_skeleton_2": 40.3 } n { "king:": 6, "barrow_skeleton_1": 2, "king:heavy": 2, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 21: dead 48 s king 17% hero 0% phase 2 kit 5 king's { "dodged": 7, "hit": 7 } hurt by { "king:": 98.8, "king:heavy": 30.0, "barrow_skeleton_1": 121.3 } n { "king:": 6, "king:heavy": 1, "barrow_skeleton_1": 15 }
DUEL game out1n6 reader new seed 22: dead 44 s king 4% hero 0% phase 2 kit 5 king's { "hit": 9, "dodged": 5 } hurt by { "king:": 136.6, "barrow_skeleton_1": 83.3, "king:heavy": 30.0 } n { "king:": 8, "barrow_skeleton_1": 11, "king:heavy": 1 }
DUEL game out1n6 reader new seed 23: WON 52 s king 0% hero 8% phase 2 kit 5 king's { "dodged": 10, "hit": 8 } hurt by { "king:": 115.6, "king:heavy": 30.0, "barrow_skeleton_1": 96.7 } n { "king:": 7, "king:heavy": 1, "barrow_skeleton_1": 12 }
DUEL game out1n6 reader new seed 24: WON 40 s king 0% hero 55% phase 2 kit 3 king's { "dodged": 6, "hit": 5 } hurt by { "king:heavy": 26.7, "barrow_skeleton_1": 48.1, "king:": 57.5, "king:sweep": 22.8 } n { "king:heavy": 1, "barrow_skeleton_1": 6, "king:": 3, "king:sweep": 1 }
DUEL game out1n6 reader new seed 25: WON 49 s king 0% hero 37% phase 2 kit 5 king's { "hit": 8, "dodged": 7 } hurt by { "king:": 120.2, "barrow_skeleton_1": 23.9, "king:sweep": 22.4, "barrow_skeleton_2": 47.4 } n { "king:": 7, "barrow_skeleton_1": 3, "king:sweep": 1, "barrow_skeleton_2": 6 }
DUEL game out1n6 reader new seed 26: WON 46 s king 0% hero 37% phase 2 kit 5 king's { "hit": 8, "dodged": 4 } hurt by { "king:": 113.9, "king:heavy": 27.3, "barrow_skeleton_1": 8.2, "barrow_skeleton_2": 64.3 } n { "king:": 7, "king:heavy": 1, "barrow_skeleton_1": 1, "barrow_skeleton_2": 8 }
DUEL game out1n6 reader new seed 27: WON 45 s king 0% hero 32% phase 2 kit 5 king's { "dodged": 8, "hit": 7 } hurt by { "king:": 85.5, "barrow_skeleton_1": 80.8, "king:sweep": 22.4, "king:heavy": 30.0 } n { "king:": 5, "barrow_skeleton_1": 10, "king:sweep": 1, "king:heavy": 1 }
DUEL game out1n6 reader new seed 28: WON 45 s king 0% hero 55% phase 2 kit 5 king's { "dodged": 8, "hit": 6 } hurt by { "king:": 49.2, "barrow_skeleton_1": 63.4, "king:heavy": 58.8, "king:sweep": 24.4 } n { "king:": 3, "barrow_skeleton_1": 8, "king:heavy": 2, "king:sweep": 1 }
DUEL game out1n6 reader new seed 29: dead 52 s king 9% hero 0% phase 2 kit 5 king's { "hit": 7, "dodged": 8 } hurt by { "king:": 69.7, "king:heavy": 56.7, "barrow_skeleton_1": 100.9, "king:sweep": 22.8 } n { "king:": 4, "king:heavy": 2, "barrow_skeleton_1": 13, "king:sweep": 1 }
DUEL game out1n6 reader new seed 30: WON 45 s king 0% hero 42% phase 2 kit 5 king's { "dodged": 8, "hit": 6 } hurt by { "king:": 48.3, "king:heavy": 55.5, "barrow_skeleton_1": 81.0, "king:sweep": 23.5 } n { "king:": 3, "king:heavy": 2, "barrow_skeleton_1": 10, "king:sweep": 1 }
TABLE game out1n6 reader new won 22 of 30
```

To come: duel2 1 dodge 0.5 one press B, duel2 2 dodge 0.35 one press A, duel2 2 dodge 0.35 one press B, duel2 3 dodge 0.35 A, duel2 3 dodge 0.35 B, duel2 4 guard_up 0.2 A, duel2 4 guard_up 0.2 B, duel2 5 guard_up 0.35 A, duel2 5 guard_up 0.35 B, duel2 6 plain_reader 0.35 A, duel2 6 plain_reader 0.35 B, duel2 7 plain_reader 0.35 no heed B
