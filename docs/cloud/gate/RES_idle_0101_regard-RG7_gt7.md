# RES idle_0101_regard-RG7_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 18:55 UTC. claude/prod-people-p4-join a3292b54d. GT7's own question while the queue is empty: test_life_regard with the first line's rule switched off only right before RG7, when he is a Warden already.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 2 suites.

**Settled, on a3292b54da: RG7 and RG8 are QUESTS' rule and nothing else; no fault of the game.** The suite played as it is until he is a Warden (the room's rank reads "Warden"), then `OrientationLine.planted_all_at_once = true` and RG7: a guard asks him for the shift ("If the Warden stood a shift with them by tomorrow night, they'd settle"), his no costs the good opinion; RG8's promise stands in the journal, is broken by two idle nights, whole again after F9, and kept by a shift. My first try (RES_0101_063127) had set the switch from the beginning, and he never became a Warden in it.
**Mend for the test:** that one line before "# ---- RG7 an ask refused" (and off again after RG9), or end the first line in the journal there.
**RG5, the room at half, comes and goes:** two runs here of the same commit, the same up to RG7, one red (7 copper), one green.
The plain run beside it is for comparison.
The run with the switch ended after 799 s with three rows red: RG3, RG3b (old) and RG12 (known 2, grammar 10: two greetings out of what they know of him, then the old words).
**RG4, RG5 and RG6 come and go together, and what flips (10:38 UTC):** in the plain run beside it, same commit and same up to that point, he never became a Warden: the room costs 7, guard and trader greet him as anyone, no word through the bark gate, and RG7 then has no Warden to ask. In the run with the switch he was one, and all three are green. So one thing flips, the test's `_rise(3)` at the hall (walk there, E, press "rank" until he stands at rank 3). RG5 does not say which half of it failed, since `warden` is only one of its conditions. **Found at 18:55 UTC on c8fdc7b2d: the hall does not answer in the first hour; RES_idle_0101_warden_gt7.**
**Takes back:** my remark in RES_0101_063127 that the switch costs him his standing. It was this chance, not the switch.
**Would help:** a line in RG5's text with `warden`, `LJ.card_ids(v)` and the rank reached.
**The plain run ended at 11:02 UTC** (3284 s): 10 of 19 red, RG3, RG3b, RG4 to RG8 among them. RG4 to RG7 follow from his not being a Warden in that run.

## Red
- `test_life_regard:the rule off from RG7 on` rc 3, 799 s, 0 SCRIPT ERROR, peak 5244 MB, 1 beside at start
    - FAIL RG3 joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour  [news: A face I know. I'll skip the speech I give to strangers. | brannoc: There you are. I've heard your name twice this week, and neither time in a curse.]
    - FAIL RG3b the realm's bread is real, one a day  [12 12 12, ]
    - FAIL RG12 no greeting twice in a day; when they are spent the old words serve  [{ "known": 2, "repeats": 0, "grammar": 10 }]
- `test_life_regard` rc 10, 3284 s, 0 SCRIPT ERROR, peak 5208 MB, 1 beside at start
    - FAIL RG3 joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour  [news: A face I know. I'll skip the speech I give to strangers. | brannoc: There you are. I've heard your name twice this week, and neither time in a curse.]
    - FAIL RG3b the realm's bread is real, one a day  [12 12 12, ]
    - FAIL RG5 the Flagon keeps a Warden's room at half, and says so at the door  [7, was 7; A room for the night is 7 copper. You will sleep until first light (07:00).]
    - FAIL RG4 a Warden is spoken to as one, by each in his own way, and by one who dislikes him as he pleases  [news: There you are. I've heard your name twice this week, and neither time in a curse. | { "guard": "NOT OF THE POOL: Evening, morning, whatever it is. You\'re one who turns up.", "trader": "NOT OF THE POOL: Someone spoke well of you at this very counter. I didn\'t argue." } | brannoc: You'll find folk nod firs
    - FAIL RG6 passing people, a word for the Warden through the bark gate
    - FAIL RG7 a guard asks the Warden for a shift; a no costs his good opinion  [: The road watch knows you. That saves us both some questions. | 0 -> 0]
    - FAIL RG8 a promise to the watch: in the journal, broken by two idle nights, whole again after F9, kept by a shift  [, then  (0 -> 0), after F9 false, then  (0)]
    - FAIL RG9 a townsman asks the Elder for a motion; his yes puts it before the council; two asks a day at most  [: I was going to ask the next honest face. You'll do. | motions 0 -> 0 | asks 0]
    - FAIL RG10 a fall is told once and heard in the talk, its door shuts; the way back is told once  [told 1 and 2; room 7; news: It's come round to us that the realm has cooled on you. I'm sorry. It mends, mostly. | brannoc: There's talk. I don't join in. I don't stop it, either. | hall: The reeve finds your name, and keeps a finger on it. "Elder, it says here. It as]
    - FAIL RG12 no greeting twice in a day; when they are spent the old words serve  [{ "known": 2, "repeats": 0, "grammar": 10 }]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
