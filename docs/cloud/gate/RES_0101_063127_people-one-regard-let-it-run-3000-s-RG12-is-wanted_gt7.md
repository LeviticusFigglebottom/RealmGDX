# RES 0101_063127_people-one-regard-let-it-run-3000-s-RG12-is-wanted_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 11:06 UTC. claude/prod-people-p4-join 9c5667d79. **Taken by GT7, 06:49 UTC: test_life_regard.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 2 suites.

**Taken from GT5's end at 06:49 UTC by the lead's word (06:48), GT5 having nine suites of this commit: test_life_regard. GT5: please go on from your front and leave these, unless one already runs with you.**
**CORRECTION, 07:50 UTC: the proof has run, and it bears out only half of what I wrote at 07:05.** I had said RG7, RG8 and RG9 were QUESTS' rule at work and need not hold the build. With that rule switched off (`OrientationLine.planted_all_at_once`, on ba75789d9):
- **RG9 and RG10 turn green:** these two are the rule `OrientationLine.holds_others` (nobody stops him with his own matter while the first line is open), and the test wants the line ended or the switch on.
- **RG7 and RG8 stay red, so they are NOT explained by it and are open:** no guard asks the Warden for a shift ("There's work on the board that wants doing" is all he says), and the promise of RG8 follows from that. Green on plain fab4e31a8.
- RG4, RG5 and RG6 are red in that run and green without the switch; RG3, RG3b and RG12 are red in both.

**08:35 UTC, a probe of every guard and night (six days), and what it allows to say about RG7 and RG8:**
- In the journey as it is played, the first line's rule is enough by itself: `ValleyTalk._regard_ask` returns on its first line while `OrientationLine.holds` is true.
- **The run with the rule off says nothing about RG7 after all:** in it he is not taken for a Warden (the room costs 7 and not 3, RG4 to RG6 are red), and only a Warden or an Elder is asked for a shift (`_ask_watch`). **Taken back:** it was not the switch; whether he becomes a Warden comes and goes without it too (RES_idle_0101_regard-RG7_gt7).
- The nights pass (7 copper each, the purse goes down), so it is not the old bed at the door.
- Guards bring him the board's work instead (three times in six days).
**10:10 UTC: that clean test has run on a3292b54d, and RG7 and RG8 are green in it: QUESTS' rule alone, no fault (RES_idle_0101_regard-RG7_gt7).**

## Red
- `test_life_regard` rc 7, 1770 s, 0 SCRIPT ERROR, peak 5175 MB, 1 beside at start
    - FAIL RG3 joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour  [news: I know that face now. It took Belorgard a while, but it gets there. | brannoc: Back again? Good. We were running short of useful people.]
    - FAIL RG3b the realm's bread is real, one a day  [12 12 12, ]
    - FAIL RG7 a guard asks the Warden for a shift; a no costs his good opinion  [: Ask me anything but how the dice went. | 0 -> 0]
    - FAIL RG8 a promise to the watch: in the journal, broken by two idle nights, whole again after F9, kept by a shift  [, then  (0 -> 0), after F9 false, then  (0)]
    - FAIL RG9 a townsman asks the Elder for a motion; his yes puts it before the council; two asks a day at most  [: I was going to ask the next honest face. You'll do. | motions 0 -> 0 | asks 0]
    - FAIL RG10 a fall is told once and heard in the talk, its door shuts; the way back is told once  [told 1 and 2; room 7; news: People have stopped finishing the sentence when you walk in. You'll have noticed. | brannoc: I still call you by the title. I'm not sure whether I'm being polite or slow. | hall: The reeve finds your name, and keeps a finger on it. "Elder, it says here. It as]
    - FAIL RG12 no greeting twice in a day; when they are spent the old words serve  [{ "known": 2, "repeats": 0, "grammar": 10 }]
- `test_life_regard:mended copy, everybody at once, on ba75789d9` rc 8, 2542 s, 0 SCRIPT ERROR, peak 5281 MB, 1 beside at start
    - FAIL RG3 joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour  [news: Ah. I was told to deal straight with you. I would have anyway, mostly. | brannoc: There you are. I've heard your name twice this week, and neither time in a curse.]
    - FAIL RG3b the realm's bread is real, one a day  [12 12 12, ]
    - FAIL RG5 the Flagon keeps a Warden's room at half, and says so at the door  [7, was 7; A room for the night is 7 copper. You will sleep until first light (07:00).]
    - FAIL RG4 a Warden is spoken to as one, by each in his own way, and by one who dislikes him as he pleases  [news: You're the one who lends a hand. Sit, stand, as you like. | { "guard": "NOT OF THE POOL: You\'re no trouble. I keep a list, and you\'re not on it.", "trader": "NOT OF THE POOL: A face I know. I\'ll skip the speech I give to strangers." } | brannoc: I know that face now. It took Belorgard a while, but it ge
    - FAIL RG6 passing people, a word for the Warden through the bark gate
    - FAIL RG7 a guard asks the Warden for a shift; a no costs his good opinion  [: You've done right by people here, so I'll say it. There's work on the board that wants doing. | 0 -> 0]
    - FAIL RG8 a promise to the watch: in the journal, broken by two idle nights, whole again after F9, kept by a shift  [, then  (0 -> 0), after F9 false, then  (0)]
    - FAIL RG12 no greeting twice in a day; when they are spent the old words serve  [{ "known": 2, "repeats": 0, "grammar": 10 }]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_life_regard -- probe, what each guard asks and each night returns | ba75789d9 | pass | 1787 | 5.1 | 0 |
