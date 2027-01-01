# RES idle_0101_regard-RG7_gt7
- **in work, 1 to go**, GT7, 2027-01-01 10:51 UTC. claude/prod-people-p4-join a3292b54d. GT7's own question while the queue is empty: test_life_regard with the first line's rule switched off only right before RG7, when he is a Warden already.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

**Settled, on a3292b54da: RG7 and RG8 are QUESTS' rule and nothing else; no fault of the game.** The suite played as it is until he is a Warden (the room's rank reads "Warden"), then `OrientationLine.planted_all_at_once = true` and RG7: a guard asks him for the shift ("If the Warden stood a shift with them by tomorrow night, they'd settle"), his no costs the good opinion; RG8's promise stands in the journal, is broken by two idle nights, whole again after F9, and kept by a shift. My first try (RES_0101_063127) had set the switch from the beginning, and he never became a Warden in it.
**Mend for the test:** that one line before "# ---- RG7 an ask refused" (and off again after RG9), or end the first line in the journal there.
**RG5, the room at half, comes and goes:** two runs here of the same commit, the same up to RG7, one red (7 copper), one green.
The plain run beside it is for comparison.
The run with the switch ended after 799 s with three rows red: RG3, RG3b (old) and RG12 (known 2, grammar 10: two greetings out of what they know of him, then the old words).
**RG4, RG5 and RG6 come and go together, and what flips (10:38 UTC):** in the plain run beside it, same commit and same up to that point, he never became a Warden: the room costs 7, guard and trader greet him as anyone, no word through the bark gate, and RG7 then has no Warden to ask. In the run with the switch he was one, and all three are green. So one thing flips, the test's `_rise(3)` at the hall (walk there, E, press "rank" until he stands at rank 3). RG5 does not say which half of it failed, since `warden` is only one of its conditions. I have not found which step fails.
**Takes back:** my remark in RES_0101_063127 that the switch costs him his standing. It was this chance, not the switch.
**Would help:** a line in RG5's text with `warden`, `LJ.card_ids(v)` and the rank reached.

## Red
- `test_life_regard:the rule off from RG7 on` rc 3, 799 s, 0 SCRIPT ERROR, peak 5244 MB, 1 beside at start
    - FAIL RG3 joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour  [news: A face I know. I'll skip the speech I give to strangers. | brannoc: There you are. I've heard your name twice this week, and neither time in a curse.]
    - FAIL RG3b the realm's bread is real, one a day  [12 12 12, ]
    - FAIL RG12 no greeting twice in a day; when they are spent the old words serve  [{ "known": 2, "repeats": 0, "grammar": 10 }]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
