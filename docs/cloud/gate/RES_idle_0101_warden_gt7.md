# RES idle_0101_warden_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 19:12 UTC. claude/cloud-z-p4-2b c8fdc7b2d. GT7's own question while the queue is empty: in test_life_regard he becomes a Warden in one run and not in the next (RG4, RG5, RG6; RES_idle_0101_regard-RG7_gt7). Which step at the hall fails?
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **5 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

**Settled and proved: test_life_regard goes from ten red rows to one with two lines in the test** (run 6, whole suite on c8fdc7b2d). RG3, RG3b, RG4 to RG11 and RG13 to RG16 are green; only RG12 is left.
```
	ValleyFirstHour.planted_no_pacing = true      # before RG3, in front of `var joined := await _rise(1)`
	OrientationLine.planted_all_at_once = true    # before "# ---- RG7 an ask refused"
```
**The cause: the realm's hall does not answer in a newcomer's first hour, and that is the game's own pacing, not a fault of the door** (QA audit 2 #5, data/ui/first_hour.json "new_systems"). One who is being shown the valley meets at most one new system in ten played minutes, and until Marta has welcomed him only the first of them all. The hall is one of them ("life:factions"). `ValleyFirstHour.pick` takes it out of what the key may find, so there is no prompt and E does nothing.
- Seen at the door: he stands 1.0 m from it, no fight, the hall is among the candidates and the pick is empty (runs 3 and 4). With the pacing off, at the very same spot, "[@interact] The Hall of the Empire of Osuric" stands there, E opens the card and he is raised (run 5).
- So its coming and going was this: by the next visit the ten minutes may be over (run 1: closed, then open) or not (run 2: closed twice).
- **RG3b, which I and others have called old, is the same thing:** not being sworn in, he gets no bread of the realm.
**For QUESTS and INTERFACE to weigh:** a person he stops before always answers ("must never stand there dumb"); the hall's door says nothing at all, however long he stands, not even why. That is as written, but page K sends him there ("Go to the Hall of ...", RG2) while its door keeps still.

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
