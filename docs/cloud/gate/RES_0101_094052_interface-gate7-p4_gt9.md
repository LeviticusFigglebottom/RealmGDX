# Result 0101_094052_interface-gate7-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-interface-p4 @ 2d0ea7b3; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 09:42 UTC: test_town_services_gate.** What is not named here is free.

Run as asked: GATE_BOOTS="7:steppe_riders/village,canopy_kin/town,hedgefolk/village", one boot, 1051 s. **Two of the three places are whole; the third, Haliathas (hedgefolk, village), has every service and one red: witness.**

**What happened there:** three thefts with one pair of eyes near (p6, 21 to 24 of 117 out of doors, one within 14 m); the test wants two up to then. At the fourth one is enough, one saw it, a talk with him opened (no line "no talk with" is printed), and among what he said was no line of kind `witness`. So this is no lack of people to see him. Whoever saw it kept it to himself, or said something else first; the test does not print what.

The same row in the same way: Ulilmund (seed 6, fenfolk village), "2 saw it, 0 said so" in two runs and "1 said so" in a third (other runners' pages on the hub). If the test printed `talk.last_response.lines` there, the next red would name the cause.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_town_services_gate | 2d0ea7b3 | **FAIL** rc=1 | 1051 | 6.4 | 0 |

**test_town_services_gate** @ 2d0ea7b3 (rc=1, 1051 s)
```
FAIL Haliathas (hedgefolk, village, seed 7, settlement_hamlet_3): witness  [1 saw it, 0 said so []46]
SERVICES GATE: 1 FAILED
```
