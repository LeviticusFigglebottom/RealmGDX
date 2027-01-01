# RES 0101_063127_people-one-regard-let-it-run-3000-s-RG12-is-wanted_gt7
- **in work, 1 to go**, GT7, 2027-01-01 07:30 UTC. claude/prod-people-p4-join 9c5667d79. **Taken by GT7, 06:49 UTC: test_life_regard.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

**Taken from GT5's end at 06:49 UTC by the lead's word (06:48), GT5 having nine suites of this commit: test_life_regard. GT5: please go on from your front and leave these, unless one already runs with you.**
**RG7, RG8 and RG9 are QUESTS' rule at work, not a fault; the build need not wait for them (07:05 UTC, read in the code, a proof runs).** `OrientationLine.holds_others` (quests/orientation/orientation_line.gd:563): while the first line is open nobody stops him with a matter of his own; "THE one rule for it, asked by ... what a person asks of him unbidden (ValleyTalk._regard_ask)". The journey of this test has the line open from the start, so the guard may not ask for the shift (RG7), no promise follows (RG8), and the townsman brings no motion (RG9). That is also why they are red on Z's tip without the menu, and green on plain fab4e31a8, which has no such rule.
Mend for the test: end the line, or `OrientationLine.planted_all_at_once = true` (the switch made for tests), before RG7. A copy with that switch on runs here on ba75789d9 as "mended copy, everybody at once".

## Red
- `test_life_regard` rc 7, 1770 s, 0 SCRIPT ERROR, peak 5175 MB, 1 beside at start
    - FAIL RG3 joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour  [news: I know that face now. It took Belorgard a while, but it gets there. | brannoc: Back again? Good. We were running short of useful people.]
    - FAIL RG3b the realm's bread is real, one a day  [12 12 12, ]
    - FAIL RG7 a guard asks the Warden for a shift; a no costs his good opinion  [: Ask me anything but how the dice went. | 0 -> 0]
    - FAIL RG8 a promise to the watch: in the journal, broken by two idle nights, whole again after F9, kept by a shift  [, then  (0 -> 0), after F9 false, then  (0)]
    - FAIL RG9 a townsman asks the Elder for a motion; his yes puts it before the council; two asks a day at most  [: I was going to ask the next honest face. You'll do. | motions 0 -> 0 | asks 0]
    - FAIL RG10 a fall is told once and heard in the talk, its door shuts; the way back is told once  [told 1 and 2; room 7; news: People have stopped finishing the sentence when you walk in. You'll have noticed. | brannoc: I still call you by the title. I'm not sure whether I'm being polite or slow. | hall: The reeve finds your name, and keeps a finger on it. "Elder, it says here. It as]
    - FAIL RG12 no greeting twice in a day; when they are spent the old words serve  [{ "known": 2, "repeats": 0, "grammar": 10 }]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
