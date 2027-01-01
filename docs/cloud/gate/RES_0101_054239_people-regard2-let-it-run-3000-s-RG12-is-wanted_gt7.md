# RES 0101_054239_people-regard2-let-it-run-3000-s-RG12-is-wanted_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 07:28 UTC. claude/prod-people-p4-join cdab76d3e. **Taken by GT7, 05:43 UTC: test_life_regard.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

**RG12, as wanted: red by two lines said twice.** Twelve talks, none mute, seven known greetings; twice came "You're back. Sit down." and "Would you carry a word to Matron Edyth for me?" (the second is an errand's first word, the first Marta's). RG15, its plant, bites.
**The whole suite ran to its end (1776 s) on cdab76d3e: red are RG3, RG3b, RG7, RG8, RG9, RG10 and RG12;** RG1, RG4, RG5, RG6 and RG11 are green again, which were red on bcfec17e2 or on Z's tip.
**What is left has one thing in common: nobody asks him for anything.** RG7's guard asks the Warden for no shift, RG8's promise follows from it, RG9's townsman asks the Elder for no motion. On plain fab4e31a8 all three are green; RG3 and RG7 are red on Z's tip without the menu too (RES_0101_044907), so these do not come from the menu alone. RG3b is old.

## Red
- `test_life_regard` rc 8, 1776 s, 0 SCRIPT ERROR, peak 5221 MB, 1 beside at start
    - FAIL RG3 joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour  [news: They say you did right by us. I'd sooner hear it from you, but I'll take it. | brannoc: You'll find folk nod first, these days. That's how it starts here.]
    - FAIL RG3b the realm's bread is real, one a day  [12 12 12, ]
    - FAIL RG7 a guard asks the Warden for a shift; a no costs his good opinion  [: Where do you want us? I'd have said the ford, but it's yours to say. | 0 -> 0]
    - FAIL RG8 a promise to the watch: in the journal, broken by two idle nights, whole again after F9, kept by a shift  [, then  (0 -> 0), after F9 false, then  (0)]
    - FAIL RG9 a townsman asks the Elder for a motion; his yes puts it before the council; two asks a day at most  [: I was going to ask the next honest face. You'll do. | motions 0 -> 0 | asks 0]
    - FAIL RG10 a fall is told once and heard in the talk, its door shuts; the way back is told once  [told 1 and 2; room 7; news: So you've slipped. Everyone does it once. It's the second time they write down. | brannoc: I still call you by the title. I'm not sure whether I'm being polite or slow. | hall: The reeve finds your name, and keeps a finger on it. "Elder, it says here. It as]
    - FAIL RG12 as the player hears it, the menu's own rules on: twelve talks, each opens with a word, none of them said twice  [{ "talks": 12, "known": 7, "repeats": 2, "mute": 0, "twice": ["You\'re back. Sit down.", "Would you carry a word to Matron Edyth for me?"] }]
    - FAIL RG12 no greeting twice in a day; when they are spent the old words serve  [{ "known": 2, "repeats": 0, "grammar": 10 }]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
