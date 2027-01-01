# RES 0101_121010_PEOPLE-cast-live2-let-it-run-3000-s_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 12:56 UTC. claude/prod-people-cast 9add78b01. **Taken by GT7, 12:19 UTC: test_home_cast_live.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**All six worlds played through in 1564 s, 16 of 18 rows green.** Four of the six are clean: nothing of the preset's town in what he read. The two that are not, whole:
- free_cities, the noble, 151 things: `PromptWords`, "Answer Maud of Keliwick". (Whether this Maud is the preset's or one this journey drew itself I have not looked into.)
- daggerfall_classic, the beggar, 129 things: a row of talk "You keep looking at the door, Marta."; `GoalWords` "Ask Ser Aldric about the crag."; `FeedbackWords` "Ser Aldric lets you go. "Another time, then."" and "Ser Aldric lends you what you lack for the lesson."

## Red
- `test_home_cast_live` rc 1, 1564 s, 0 SCRIPT ERROR, peak 5931 MB, 1 beside at start
    - [FAIL] HL2 free_cities, noble: nothing of the preset's town in 151 things he read -- [["PromptWords", "Maud", "Answer Maud of Keliwick"]]
    - [FAIL] HL2 daggerfall_classic, beggar: nothing of the preset's town in 129 things he read -- [["row", "Marta", "You keep looking at the door, Marta."], ["GoalWords", "Aldric", "Ask Ser Aldric about the crag."], ["FeedbackWords", "Aldric", "Ser Aldric lets you go. \"Another time, then.\""], ["FeedbackWords", "Aldric", "Ser Aldric lends you what you lack for the lesson."]]
    - TEST home_cast_live FAIL (16 of 18)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
