# RES 0101_053918_people-ready3c-the-same-suite-again-on-purpose_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 10:45 UTC. claude/prod-people-p4-join cdab76d3e. **Taken by GT7, 05:44 UTC: test_talk_stays.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

**test_talk_stays, this run of the three (3c): every row green but ST6,** [true, true, false]: the card to read stands aside and comes back whole, but the one that falls due meanwhile does not come after it. ST5, the lens in the hall, is green.
GT6's run on the same commit (0101_053914) is green whole, so ST6 comes and goes: one red of two so far, GT4's run (3b) is the third.

## Red
- `test_talk_stays` rc 1, 247 s, 0 SCRIPT ERROR, peak 5837 MB, 1 beside at start
    - [FAIL] ST6 :: a card to read stands aside for a villager's talk as for a townsman's, comes back whole and is answered; one that falls due meanwhile comes after -- [true, true, false]
    - TALK STAYS: FAIL (7 checks, 1 failed)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
