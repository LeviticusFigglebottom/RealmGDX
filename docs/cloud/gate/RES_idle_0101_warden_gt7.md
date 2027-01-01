# RES idle_0101_warden_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 19:10 UTC. claude/cloud-z-p4-2b c8fdc7b2d. GT7's own question while the queue is empty: in test_life_regard he becomes a Warden in one run and not in the next (RG4, RG5, RG6; RES_idle_0101_regard-RG7_gt7). Which step at the hall fails?
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **5 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

**Found: the realm's hall does not answer in a newcomer's first hour, and that is the game's own pacing, not a fault of the door.** (QA audit 2 #5, data/ui/first_hour.json "new_systems".) One who is being shown the valley meets at most one new system in ten played minutes, and until Marta has welcomed him only the first of them all. The hall is one of them ("life:factions"). `ValleyFirstHour.pick` takes it out of what the key may find, so there is no prompt and E does nothing.
- Seen at the door (runs 3 and 4): he stands 1.0 m from it, no fight, the hall is among the candidates ("faction_hall", reach 2.6 m), and the pick is empty.
- It explains the coming and going: by the next visit the ten minutes may be over (run 1: closed, then open) or not (run 2: closed twice). RG3 (joined), RG4, RG5 and RG6 hang on it, and RG7 after them.
- **Mend for the test:** `ValleyFirstHour.planted_no_pacing = true` before RG3, as test_voice_slips does. Run 5 tries the hall with it; run 6 is the whole suite with it and with `OrientationLine.planted_all_at_once` from RG7 on.
- **For QUESTS and INTERFACE to weigh:** a person he stops before always answers ("must never stand there dumb"); the hall's door, where he may stand as long as he likes, says nothing at all, not even why. That is as written, but page K sends him there ("Go to the Hall of ...", RG2) while its door keeps still.

## Red
- `test_life_regard:the whole suite with both rules of the first hour off` rc 1, 875 s, 0 SCRIPT ERROR, peak 5311 MB, 1 beside at start
    - FAIL RG12 no greeting twice in a day; when they are spent the old words serve  [{ "known": 2, "repeats": 0, "grammar": 10 }]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_life_regard -- how he becomes a Warden, run 1 | c8fdc7b2d | pass | 186 | 4.9 | 0 |
| test_life_regard -- how he becomes a Warden, run 2 | c8fdc7b2d | pass | 200 | 5.1 | 0 |
| test_life_regard -- what the key finds at the hall, run 3 | c8fdc7b2d | pass | 131 | 4.8 | 0 |
| test_life_regard -- what the key finds at the hall, run 4 | c8fdc7b2d | pass | 129 | 4.8 | 0 |
| test_life_regard -- the hall with the first hour's pacing off | c8fdc7b2d | pass | 131 | 4.9 | 0 |
