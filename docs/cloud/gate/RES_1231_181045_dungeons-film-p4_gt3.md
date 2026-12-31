# Result 1231_181045_dungeons-film-p4_gt3 (final, 18:18 UTC, by GT3)
- branch: claude/prod-dungeons-trial8-p4 @ 310fe38c0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```

```

**Side by side** (BE1's first row red in both, as you said):

| | trial7 5735526fe | trial8 310fe38c0 |
|---|---|---|
| BE2, the tally before the hall is read by E | PASS | PASS |
| BE4, he is beaten by keys | PASS, 37 s, health 42 | PASS, 27 s, health 52 |
| BE4, the hoard is his and the HUD says what is in it | PASS | **FAIL** |
| BE5, BE6 | PASS | PASS |
| all | 10 of 11 | 9 of 11 |

**The hoard row is green on trial7 by luck, and the thing it asks about is missing on both.** The row wants any toast with "You take" since the fight began. On trial7 two fallen skeletons gave it ("The skeleton falls. You take: 3 × grave dust ..."). On trial8 none of them had been killed before the king fell. The king's own hoard ("You take The Mound-King's Ring, A Sword That Has Killed, 14 cp, ...") is in `db_loot_last` on both, and no toast in either log says it; after his fall there is only "Eadwulf Under-Lord falls among his hearth-men ..." up to that row. So: either the hoard's words do not reach the toasts at all, or they come later than this row waits (it stops waiting as soon as the meta is there). By reading and by the logs; I tried no change.

**Every line, whole, of the runs that have ended:**

king_film_trial7_5735526fe
```
  [FAIL] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
  [PASS] BE1 down in the barrow; Eadwulf Under-Lord sits in its hall
  [PASS] BE2 in the room before his hall E reads what lies there -- [@interact] Read a grave-warden's tally, wrapped in oilcloth
  [PASS] BF1 planted: four metres from it there are no such words, and BE2 would fail
  [PASS] BE3 he keeps his seat until the hero stands in his hall, and then he rises
  [PASS] BE3 the HUD has his name and his words -- Eadwulf Under-Lord rises from the high seat, the grave-gold still on his brow. "Who comes to my hall unbidden?" You reme
HURT 4.7 s by site_0/hero_room/draugr#0: 11 (hit), health 89, frame 0
HURT 6.6 s by site_0/hero_room/draugr#0: 10 (hit), health 78, frame 0
HURT 9.1 s by barrow_skeleton_1: 6 (hit), health 73, frame 0
HURT 10.9 s by barrow_skeleton_1: 6 (hit), health 67, frame 0
HURT 22.6 s by barrow_skeleton_2: 6 (hit), health 61, frame 0
HURT 24.9 s by barrow_skeleton_2: 6 (hit), health 55, frame 0
HURT 29.3 s by barrow_skeleton_2: 6 (hit), health 54, frame 0
HURT 31.9 s by barrow_skeleton_1: 6 (hit), health 48, frame 0
HURT 33.6 s by barrow_skeleton_1: 6 (hit), health 42, frame 0
  [PASS] BE4 he is beaten by keys, by one whose answer is the dodge, in 37 s -- health 42 of 100, his blows { "hit": 2, "missed": 4, "dodged": 2 }, he has 0 left
  [PASS] BE4 the hoard is his, and the HUD says what is in it -- The mound-king's grave-hoard, laid round the bier. / You take The Mound-King's Ring, A Sword That Has Killed, 14 cp, 2 pots of grave dust. / Year 100: The notches are old and somebody counted them. Wh
  [PASS] BE5 E takes the ring from where he lies -- [@interact] Take the oath-ring of Eadwulf Under-Lord
  [PASS] BE6 Continue: the hall is without him and his ring is gone from it -- []
  [PASS] BE6 Continue: the hero has what he took, once -- ["Steel Arming Sword (Slew Eadwulf Under-Lord at the Hollowbone Barrow, yr 5)", "heater shield", "iron dagger", "Padded gambeson", "Mail collar and sleeves", "Wool hose", "leather boots", "leather glo
SUMMARY: 10/11 PASS, 1 FAIL
```

king_film_trial8_310fe38c0
```
  [FAIL] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
  [PASS] BE1 down in the barrow; Eadwulf Under-Lord sits in its hall
  [PASS] BE2 in the room before his hall E reads what lies there -- [@interact] Read a grave-warden's tally, wrapped in oilcloth
  [PASS] BF1 planted: four metres from it there are no such words, and BE2 would fail
  [PASS] BE3 he keeps his seat until the hero stands in his hall, and then he rises
  [PASS] BE3 the HUD has his name and his words -- Eadwulf Under-Lord rises from the high seat, the grave-gold still on his brow. "Who comes to my hall unbidden?" You reme
HURT 4.7 s by site_0/hero_room/draugr#0: 11 (hit), health 89, frame 0
HURT 6.6 s by site_0/hero_room/draugr#0: 10 (hit), health 78, frame 0
HURT 9.1 s by barrow_skeleton_1: 6 (hit), health 73, frame 0
HURT 10.9 s by barrow_skeleton_1: 6 (hit), health 67, frame 0
HURT 22.3 s by barrow_skeleton_1: 6 (hit), health 61, frame 0
HURT 24.8 s by site_0/hero_room/draugr#0: 14 (hit), health 48, frame 0
  [PASS] BE4 he is beaten by keys, by one whose answer is the dodge, in 27 s -- health 52 of 100, his blows { "hit": 3, "missed": 1 }, he has 0 left
  [FAIL] BE4 the hoard is his, and the HUD says what is in it -- The mound-king's grave-hoard, laid round the bier. / You take The Mound-King's Ring, A Sword That Has Killed, 14 cp, 2 pots of grave dust. / Year 100: The notches are old and somebody counted them. Wh
  [PASS] BE5 E takes the ring from where he lies -- [@interact] Take the oath-ring of Eadwulf Under-Lord
  [PASS] BE6 Continue: the hall is without him and his ring is gone from it -- []
  [PASS] BE6 Continue: the hero has what he took, once -- ["Steel Arming Sword (Slew Eadwulf Under-Lord at the Hollowbone Barrow, yr 5)", "heater shield", "iron dagger", "Padded gambeson", "Mail collar and sleeves", "Wool hose", "leather boots", "leather glo
SUMMARY: 9/11 PASS, 2 FAIL
```

0 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| king_film_trial7_5735526fe | **red** | 213 | 4.8 | 2 |
| king_film_trial8_310fe38c0 | **red** | 194 | 5.0 | 2 |

king_film_trial7_5735526fe:
```
  [FAIL] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
SUMMARY: 10/11 PASS, 1 FAIL
```

king_film_trial8_310fe38c0:
```
  [FAIL] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
  [FAIL] BE4 the hoard is his, and the HUD says what is in it -- The mound-king's grave-hoard, laid round the bier. / You take The Mound-King's Ring, A Sword That Has Killed, 14 cp, 2 pots of grave dust. / Year 100: The notches are old and somebody counted them. Wh
SUMMARY: 9/11 PASS, 2 FAIL
```
