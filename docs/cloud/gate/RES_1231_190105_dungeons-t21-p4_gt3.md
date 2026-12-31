# Result 1231_190105_dungeons-t21-p4_gt3 (final, 19:09 UTC, by GT3)
- branch: claude/prod-dungeons-trial21-p4 @ 1f9a5b6cd; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```

```

**11 of 12. The red is BE1 "drawn in its own colours": 0 pieces found.** Nothing is drawn bare; the row now asks for at least one piece, and `_undressed()` finds no ArrayMesh without a material_override under refuge, secret or traps on this headless box. Consequences:
- The same row was green twice on t17 with `[]`: it had looked at nothing there. That green is worth nothing.
- BF0, the planted fault, did not run at all (it needs a piece).
- Whether the pieces are missing in the game, or only not built without a window, I cannot say from here. If only the latter, the row can be judged on the PC alone and should say so in place of red.

**The dodge key: 14 presses, 8 gave no roll.** Five of the eight came in RECOVER, after his own blow or roll (breath 85, 74, 30, 63, 33), one in WINDUP (6), one in ACTIVE (37), and one in IDLE with 7 breath, too little. So in three of those presses he had more than 60 breath and the key did nothing: a player feels that as a key that is not heard. Holding a press made in RECOVER until its end would answer it (a guess, not tried).

The king is beaten in 28 s, health 25 of 100. No "stood still" line. One object leaked at exit.

**Every line, whole, of the runs that have ended:**

test_db_barrow_e2e_dodge_journey1
```
    TOAST [d1 15:01] Found: The picture stone
    TOAST [d1 15:02] Your scouting improves: level 1.
  [PASS] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
    TOAST [d1 15:05] You go down into Hollowbone Barrow.
  [PASS] BE1 down in the barrow; Beornoth Under-Lord sits in its hall
  [FAIL] BE1 whatever hangs in the barrow is drawn in its own colours, not as bare white boards -- 0 pieces, bare: []
    TOAST [d1 15:14] The grave-warden's tally says: "He was burned once and did not rise for a hundred years. And mark this: when he lifts his blade his ring hand opens, and he is open with it." Learnt: fire hurts him, and when his ring hand opens he is open.
    TOAST [d1 15:14] You know now how Beornoth Under-Lord may be fought.
  [PASS] BE2 in the room before his hall E reads what lies there -- [@interact] Read a grave-warden's tally, wrapped in oilcloth (0.6 m from it, learnt true)
  [PASS] BF1 planted: four metres from it there are no such words, and BE2 would fail
    TOAST [d1 15:16] Beornoth Under-Lord rises from the high seat, the grave-gold still on his brow. "Who comes to my hall unbidden?" You remember what you were told: fire hurts him, and when his ring hand opens he is open.
  [PASS] BE3 he keeps his seat until the hero stands in his hall, and then he rises
  [PASS] BE3 the HUD has his name and his words -- Beornoth Under-Lord rises from the high seat, the grave-gold still on his brow. "Who comes to my hall unbidden?" You rem
    TOAST [d1 15:22] "Rise, my hearth-men. Rise and hold the hall!" The niches in the walls are full of moving bones.
    TOAST [d1 15:24] Get clear!
    TOAST [d1 15:26] Beornoth Under-Lord drags the blade back low along the flagstones: it will sweep. No guard will hold that. Get clear. Step in under it; the old oath-ring leaves his left side bare.
    TOAST [d1 15:29] Beornoth Under-Lord pinches out the grave-candles with his fingers. "In the dark I am king still."
    TOAST [d1 15:32] You eat: heel of bread.
    TOAST [d1 15:33] No food or dressing on your quick bar.
    TOAST [d1 15:34] Meet it!
    TOAST [d1 15:35] No food or dressing on your quick bar.
    TOAST [d1 15:36] Beornoth Under-Lord lifts the old blade high over his head with both hands. Meet it: a blow like that can be turned. His ring hand is open now: strike before it falls.
    TOAST [d1 15:40] The light comes back.
    TOAST [d1 15:41] Beornoth Under-Lord falls among his hearth-men, and the hall is quiet at last. Nobody holds the dead of the hall up any longer. They fall where they stand.
    the dodge key pressed 14 times, no roll came of 8: ["2.9 s: RECOVER, breath 85", "4.6 s: RECOVER, breath 74", "12.7 s: RECOVER, breath 30", "14.7 s: WINDUP, breath 6", "17.6 s: IDLE, breath 7", "21.1 s: RECOVER, breath 63", "23.3 s: ACTIVE, breath 37", "26.5 s: RECOVER, breath 33"]
    TOAST [d1 15:48] The mound-king's grave-hoard, laid round the bier. You take The Mound-King's Ring, A Sword That Has Killed, 12 coppers, a pot of grave dust. Year 100: The notches are old and somebody counted them. Whose they were, nobody wrote down.
  [PASS] BE4 he is beaten by keys, by one whose answer is the dodge, in 28 s -- health 25 of 100, his blows { "hit": 5, "dodged": 2, "missed": 1 }, he has 0 left
  [PASS] BE4 the hoard is his, and the HUD says what is in it -- The mound-king's grave-hoard, laid round the bier. / You take The Mound-King's Ring, A Sword That Has Killed, 12 cp, a pot of grave dust. / Year 100: The notches are old and somebody counted them. Who
    TOAST [d1 15:49] You take the oath-ring of Beornoth Under-Lord. A twisted gold ring with a dark stone, too wide for any living hand. Men swore on it, and he held them to it after they were dead. A buyer of old things will not ask twice. The sworn dead are slow to lift their heads at whoever carries it.
  [PASS] BE5 E takes the ring from where he lies -- [@interact] Take the oath-ring of Beornoth Under-Lord
  [PASS] BE6 Continue: the hall is without him and his ring is gone from it -- []
  [PASS] BE6 Continue: the hero has what he took, once -- ["Steel Arming Sword (Slew Beornoth Under-Lord at the Hollowbone Barrow, yr 5)", "heater shield", "iron dagger", "Padded gambeson", "Mail collar and sleeves", "Wool hose", "leather boots", "leather gl
SUMMARY: 11/12 PASS, 1 FAIL
```

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_db_barrow_e2e_dodge_journey1

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_barrow_e2e_dodge_journey1 | **red** | 165 | 5.1 | 2 |

test_db_barrow_e2e_dodge_journey1:
```
  [FAIL] BE1 whatever hangs in the barrow is drawn in its own colours, not as bare white boards -- 0 pieces, bare: []
SUMMARY: 11/12 PASS, 1 FAIL
```
