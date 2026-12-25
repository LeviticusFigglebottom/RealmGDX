# Result 1225_064638_motion-water_gt4 (final)
- branch: claude/prod-motion-water; run on 932b1774; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 8

**test_out_of_the_water: ended by me after 53 minutes; 41a262ad3 replaces this commit and GT10 runs it there.** Until then, on 932b17740: OW4 and OW7 all green, OW1 in cloth green (54 places, none holds him), and four rows red:
```
  [FAIL] OW8 :: steered as a player does, 0 kg: 3 of 54 places keep him over 10 s, the longest 33.4 s
  [FAIL] OW8 :: steered as a player does, 45 kg: 1 of 54 places keep him over 10 s, the longest 28.8 s
  [FAIL] OW5 :: in cloth the shore before him refuses him for ten seconds at 6 places, 4 at most
  [FAIL] OW6 :: in cloth he comes to stand dry on a low ledge and no further at 3 places, 0 at most
     A PLAYER (-65.4, 16.4) to (-73.6, 11.6), 0 kg: 19.4 s, at (-75.87, -1.03, 12.18)
     A PLAYER (-134.9, 190.1) to (-146.1, 188.6), 0 kg: 20.4 s, at (-147.05, -0.79, 190.54)
     A PLAYER (-69.4, 5.9) to (-74.1, 6.5), 0 kg: 33.4 s, at (-75.68, -1.0, -0.06)
     A PLAYER (-69.4, 5.9) to (-74.1, 6.5), 45 kg: 28.8 s, at (-75.59, -1.0, -0.02)
     A PLAYER (-131.6, 240.6) to (-130.1, 240.6), 0 kg: held, at (-130.9, -1.99, 241.81)
     LOW LEDGE (-69.9, -134.6) to (-68.7, -134.6), 0 kg, dry after ten seconds but no further that way: at (-68.22, -1.07, -134.68), 0.53 over the water
     IN VAIN (-86.8, 24.5) to (-87.0, 24.4), 0 kg, ten seconds, then another shore: at (-89.8, -2.65, 24.2): he stood on it and slid back
     LOW LEDGE (-65.4, 16.4) to (-73.6, 11.6), 0 kg, dry after ten seconds but no further that way: at (-75.83, -1.2, 10.23), 0.40 over the water
     IN VAIN (-127.6, 183.1) to (-121.9, 183.9), 0 kg, ten seconds, then another shore: at (-122.21, -1.68, 183.78): the edge lies 0.87 over the water, within his reach and yet refused
     IN VAIN (-134.9, 190.1) to (-146.1, 188.6), 0 kg, ten seconds, then another shore: at (-145.82, -2.0, 188.56): the edge lies 0.70 over the water, within his reach and yet refused
     IN VAIN (-131.1, 200.9) to (-124.9, 200.9), 0 kg, ten seconds, then another shore: at (-125.13, -1.99, 200.9): the edge lies 0.19 over the water, within his reach and yet refused
     IN VAIN (-127.6, 210.4) to (-125.8, 210.4), 0 kg, ten seconds, then another shore: at (-126.16, -1.99, 210.58): the edge lies 0.43 over the water, within his reach and yet refused
     IN VAIN (-69.4, 5.9) to (-74.1, 6.5), 0 kg, ten seconds, then another shore: at (-69.37, -2.59, 6.87): a deck over his head
     LOW LEDGE (-73.8, 9.1) to (-74.0, 9.2), 0 kg, dry after ten seconds but no further that way: at (-75.84, -1.24, 10.43), 0.36 over the water
     LOW LEDGE (-69.9, -134.6) to (-68.7, -134.6), 45 kg, dry after ten seconds but no further that way: at (-68.22, -1.07, -134.67), 0.53 over the water
     IN VAIN (-127.6, 183.1) to (-121.9, 183.9), 45 kg, ten seconds, then another shore: at (-122.21, -1.83, 183.46): the edge lies 0.89 over the water, within his reach and yet refused
     IN VAIN (-127.6, 210.4) to (-125.8, 210.4), 45 kg, ten seconds, then another shore: at (-126.16, -1.99, 210.58): the edge lies 0.43 over the water, within his reach and yet refused
     IN VAIN (-132.4, 246.6) to (-131.2, 247.1), 45 kg, ten seconds, then another shore: at (-131.38, -1.75, 247.07): the edge lies 0.71 over the water, within his reach and yet refused
```

**test_n_water_e2e, 36 of 47, 8 script errors: he does not drown** (held under 25 s he still has 78.8 hp), and all after it follows from that: he is not carried to the post, the boat stays out, and the cards are asked of what is not there (`_present_card` on Nil). The same count on 0534d195 (GT10); traced there and by GT9 (1225_075902, 1225_081228 motion-drown).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_dodge_feet | - | PASS | 79 | 3.0 | 0 | - | 932b1774 |
| test_n_water_rules | - | PASS | 210 | 4.1 | 0 | 1414 | 932b1774 |
| test_n_water_e2e | - | RED (exit 1) | 469 | 4.9 | 8 | 2828 | 932b1774 |

test_n_water_e2e, the failing lines:
```
  [FAIL] DROWN :: held under past his breath the water beats him: down, not dead -- after 25.0 s, hp 78.8
  [FAIL] DROWN :: Osric Wade had him out: he wakes by the post, three hours on, for the price it says --  | 0 of 524, 45 min, (-66.98495, -0.870149, 41.83662)
  [FAIL] SAVE :: a save made as he goes down has the fall in it
  [FAIL] RETURN :: the boat is boarded again from the bank
  [FAIL] RETURN :: rowed back to the jetty head -- 60.0 s
  [FAIL] RETURN :: the prompt offers to tie up
  [FAIL] RETURN :: interact ties her up and steps onto the jetty
  [FAIL] RETURN :: the card offers the return -- { "id": "return", "text": "Return the hired skiff", "hint": "Tie her up at the jetty head first.", "enabled": false }
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
  [FAIL] RETURN :: the deposit comes back and the skiff is his again -- 524 -> 524
  [FAIL] GEAR :: interact at the rail opens Harrow's Stable
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'dismiss' in base 'Nil'.
  [FAIL] GEAR :: the gear card opens
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'dismiss' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'Nil'.
N_WATER_E2E_SUMMARY: passed=36 failed=11
```
