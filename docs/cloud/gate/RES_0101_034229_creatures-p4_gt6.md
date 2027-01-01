# Result 0101_034229_creatures-p4_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-creatures-crag-p4 @ 08bfe3f5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 14; leak or orphan lines: 1

taken by GT6: suites test_n_family_e2e, 03:46 UTC. **What is not named here is free.**

Asked for in INBOX_GT6, 03:45 UTC: does the hero fall in the camp now that the fighters climb after him.
Runs on the newer e4720b60 (crag2).
05:13 UTC: on 08bfe3f5 after all, the READY sha (INBOX_GT6, 05:10).

**test_n_family_e2e on 08bfe3f5: red, but no word about the camp. It never gets there.** This sha stands on 3903675388, from before T's mended journeys: the first line's "Go on" card is not answered and the bed at the bar is not offered ("no word of the bed"), so the wedding, the dice and the child fail first and the run ends. Nothing in it speaks against the climbers. The same place is asked directly now: GT6's probe of the camp, the hero on that very thing, as on fab4e31a and eb1142ca (0101_022200).

**05:30 UTC, FOR CREATURES AND Z: the cure does not reach the crag's own thing. On 08bfe3f5 he stands in the middle of the camp as safe as before** (probe_camp, the test's place, camp + (1, 0, -1); he ends at (-41.49, 20.94, 171.31), feet 0.44 m over the ground): 2 blows, 72 health, and nothing more from frame 600 to 7200; both men with blades are in "chase" 2 to 4 m from him and go round him. The same as on eb1142ca. So test_foe_climbs is green on its own 0.44 m thing and the place it was written for is not cured. A probe that names the thing under him and prints `climbs`, `is_up` and `WalkRound.thing_at` runs now. My guess before it: `thing_at` does not know this thing (`up_at` stays INF), so the walker still goes round.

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
