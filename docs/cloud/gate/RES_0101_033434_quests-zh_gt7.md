# RES 0101_033434_quests-zh_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 08:26 UTC. claude/prod-quests-p4 2197a7fff. **Taken by GT7, 03:35 UTC: test_first_half, test_crag_camp, test_one_truth, test_pad_first_hour.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**test_one_truth OT4:** mark and aim agree with each other (both the crag, 'Find Wilkin's wagon at the Watchtower Crag'), but the row wants them at Ser Aldric: the line has gone one step further than the test expects when it looks.
**test_pad_first_hour on 2197a7fff, four rows:** H12 the road question names no pad key, H09 twice (RB + A calls no horse, X does not mount), H11 quick load puts him 1.9 m off where he was saved. On 6c6337701 only H09 was red. **Green on plain fab4e31a8 (229 s), so all four are of this branch;** asked for again on fe5396dec (0101_042737_quests-zk).

## Red
- `test_one_truth` rc 1, 141 s, 0 SCRIPT ERROR, peak 4718 MB, 1 beside at start
    - [FAIL] OT4 the mark is at Ser Aldric, of whom the aim speaks -- ["crag", { "key": "orient_wilkin", "title": "Wilkin\'s Wagon", "pos": (-35.5, 20.75, 172.0), "person": false, "tall": 0.0, "way": "" }, (-23.0, 6.6625, -23.25), "Find Wilkin\'s wagon at the Watchtower Crag."]
    - TEST one_truth FAIL (1)
    - base fab4e31a8: still to run
- `test_pad_first_hour` rc 4, 655 s, 0 SCRIPT ERROR, peak 5613 MB, 0 beside at start
    - FAIL [H12] the road question names the pad's A (no number keys) for a pad player -- []
    - FAIL [H09] RB + A calls the horse ('') --
    - FAIL [H09] X mounts --
    - FAIL [H11] LB + Menu quick loads it: the hero is back where he was saved (walked 1.3 m on, 1.9 m off after the load; 'Journey restored.') --
    - base fab4e31a8: green 229 s

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_first_half | 2197a7fff | pass | 753 | 5.4 | 0 |
| test_crag_camp | 2197a7fff | pass | 137 | 4.7 | 0 |
