# Result 0101_034229_creatures-p4_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-creatures-crag-p4 @ 08bfe3f5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 14; leak or orphan lines: 1

taken by GT6: suites test_n_family_e2e, 03:46 UTC. **What is not named here is free.**

Asked for in INBOX_GT6, 03:45 UTC: does the hero fall in the camp now that the fighters climb after him.
Runs on the newer e4720b60 (crag2).
05:13 UTC: on 08bfe3f5 after all, the READY sha (INBOX_GT6, 05:10).

**test_n_family_e2e on 08bfe3f5: red, but no word about the camp. It never gets there.** This sha stands on 3903675388, from before T's mended journeys: the first line's "Go on" card is not answered and the bed at the bar is not offered ("no word of the bed"), so the wedding, the dice and the child fail first and the run ends. Nothing in it speaks against the climbers. The same place is asked directly now: GT6's probe of the camp, the hero on that very thing, as on fab4e31a and eb1142ca (0101_022200).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_family_e2e | 08bfe3f5 | **FAIL** rc=12 | 439 | 5.8 | 14 |

**test_n_family_e2e** @ 08bfe3f5 (rc=12, 439 s)
```
  [FAIL] WED :: the interact key opens the wedding card
SCRIPT ERROR: Invalid call. Nonexistent function 'dismiss' in base 'Nil'.
  [FAIL] WED :: they are wed in the sim -- {  }
  [FAIL] WED :: the town's store holds the spouse bond
  [FAIL] WED :: a notice tells of the wedding
  [FAIL] WED :: the spouse moves in where the player lives (the Flagon)
  [FAIL] PET :: the interact key opens the stray's card
SCRIPT ERROR: Invalid call. Nonexistent function 'dismiss' in base 'Nil'.
  [FAIL] PET :: the hound is taken home (the sim's pet)
  [FAIL] DICE :: the interact key opens the table's card
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'dismiss' in base 'Nil'.
  [FAIL] PERFORM :: the interact key at the barrel opens its card
  [FAIL] CHILD :: a child is born over the nights -- nights=6
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array')
  [FAIL] SAVE :: Continue offers the journey -- no valid save available
  [FAIL] SAVE :: the valley comes back
```
