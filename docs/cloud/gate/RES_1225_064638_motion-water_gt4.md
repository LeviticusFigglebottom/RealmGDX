# Result 1225_064638_motion-water_gt4 (final)
- branch: claude/prod-motion-water; run on 932b1774; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 2 not green; SCRIPT ERROR 8

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_dodge_feet | - | PASS | 79 | 3.0 | 0 | - | 932b1774 |
| test_n_water_rules | - | PASS | 210 | 4.1 | 0 | 1414 | 932b1774 |
| test_n_water_e2e | - | RED (exit 1) | 469 | 4.9 | 8 | 2828 | 932b1774 |
| test_out_of_the_water | - | RED (exit -15) | 3193 | 4.4 | 0 | - | 932b1774 |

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

test_out_of_the_water, the failing lines:
```
  [FAIL] OW8 :: steered as a player does, 0 kg: 3 of 54 places keep him over 10 s, the longest 33.4 s
  [FAIL] OW8 :: steered as a player does, 45 kg: 1 of 54 places keep him over 10 s, the longest 28.8 s
  [FAIL] OW5 :: in cloth the shore before him refuses him for ten seconds at 6 places, 4 at most
  [FAIL] OW6 :: in cloth he comes to stand dry on a low ledge and no further at 3 places, 0 at most
```
