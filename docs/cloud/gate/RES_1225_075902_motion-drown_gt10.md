# Result 1225_075902_motion-drown_gt10 (complete, by GT10)
- branch: claude/prod-motion-water @ 0534d195; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 8; leak or orphan lines: 2

**Taken by GT10, 08:02 UTC: test_n_water_e2e.** What is not named here is free.

The run that ended after 26 s (08:09 UTC) was stopped by me to make room for test_country_kept, on which the owner's version waits; nothing of the game or the test ended it. This is the whole run, without DROWN_TRACE; the one with it is request 1225_081228_motion-drown2.

**test_n_water_e2e on 0534d195, 36 of 47; it starts with DROWN, and the rest goes wrong after it:**
- **He does not drown:** 25 s with crouch held, hp stays at 78.8, exactly what he had after the swim before. No health at all is lost, so by the numbers he is not choking for one moment.
- When the test looks 30 s later he is at (-66.96, -0.88, 41.62), above the water on the bank, within 0.7 m of where he had walked out before (-67.54, -0.85, 41.43). The test had set him into the pond at (-80, 30). Whether he never stayed there or came out by himself this run does not tell; the trace of 1225_081228_motion-drown2 (GT9 has it) will.
- SAVE "has the fall in it" wants the drowning and falls with it. RETURN (the boat not boarded again) and GEAR follow in the same run; the SCRIPT ERRORs are `present`, `dismiss` and `is_open` called on a card that is not there.
- The suite was green on 35658503.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_water_e2e | 0534d195 | **FAIL** rc=1 | 528 | 5.0 | 8 |

**test_n_water_e2e** @ 0534d195 (rc=1, 528 s)
```
  [FAIL] DROWN :: held under past his breath the water beats him: down, not dead -- after 25.0 s, hp 78.8
  [FAIL] DROWN :: Osric Wade had him out: he wakes by the post, three hours on, for the price it says --  | 0 of 524, 44 min, (-66.9609, -0.881415, 41.62072)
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
```
