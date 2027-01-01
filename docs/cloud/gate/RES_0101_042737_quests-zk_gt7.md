# RES 0101_042737_quests-zk_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 11:14 UTC. claude/prod-quests-p4 fe5396dec. **Taken by GT7, 04:29 UTC: test_pad_first_hour, test_one_truth, test_z_audit2.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 3 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**fe5396dec: test_pad_first_hour is down from four red rows to one,** H09 (RB + A calls no horse). **test_one_truth OT4** as on 2197a7fff: mark and aim both stand at the crag already.
**test_z_audit2 ZA4 on fe5396dec:** a word with Marta in the street counts (1) and the goal then reads 'Ask Marta what is wrong.' (step ask); the row wants it not to answer 'Go into the Flagon ...'. So either the rule has changed with the new first line, or a talk in the street really skips the Flagon.

## Red
- `test_pad_first_hour` rc 1, 635 s, 0 SCRIPT ERROR, peak 5684 MB, 1 beside at start
    - FAIL [H09] RB + A calls the horse ('') --
- `test_one_truth` rc 1, 125 s, 0 SCRIPT ERROR, peak 4721 MB, 1 beside at start
    - [FAIL] OT4 the mark is at Ser Aldric, of whom the aim speaks -- ["crag", { "key": "orient_wilkin", "title": "Wilkin\'s Wagon", "pos": (-35.5, 20.75, 172.0), "person": false, "tall": 0.0, "way": "" }, (-23.0, 6.6625, -23.25), "Find Wilkin\'s wagon at the Watchtower Crag."]
    - TEST one_truth FAIL (1)
- `test_z_audit2` rc 1, 211 s, 0 SCRIPT ERROR, peak 5775 MB, 1 beside at start
    - FAIL ZA4 a word with Marta in the street does not meet 'Go into the Flagon ...'  [d36197 10:10 (+19h10), talked true ('[@interact] Talk to Marta Quillfeather'), counted 1, step ask, goal 'Ask Marta what is wrong.']

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
