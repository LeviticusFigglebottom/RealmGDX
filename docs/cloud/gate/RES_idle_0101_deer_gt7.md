# RES idle_0101_deer_gt7
- **in work, 1 to go**, GT7, 2027-01-01 19:38 UTC. claude/cloud-z-p4-2b c8fdc7b2d. GT7's own question while the queue is empty: 13 arrows at the deer from 12 to 17 m and none hits (test_wild_hunt_journey HJ6, two runs); on batch 11 the first one kills. Why?
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**The arrows hit; two hunting systems lay claim to the same deer, and here the other one gets it.** Followed frame by frame: the arrow is stopped by `BeastHunt` (game/world/fauna/beast_hunt.gd), target "beast:v1099511628516", material flesh. BeastHunt sweeps the valley's own herds (WildlifeHerds) too, and so does `ValleyHunt` (scenes/valley/n/valley_hunt.gd), which calls the same beast "beast:1099511628516". Whichever outline the arrow meets first has it; the other does not know the id. When it is BeastHunt, ValleyHunt's side stays empty: no last_hit, no carcass of its own, no blood trail, and the ground's number does not fall (10.03 stays). That is HJ6 to HJ9.
- On c8fdc7b2d every shot of three runs went that way by what the suite saw; on batch 11 (one run) the first arrow was ValleyHunt's. Neither file differs between the two, so something about the shot does (where it is aimed, or from where). Not found yet.
- **Taken back:** I wrote here that there is no meat and no hide. BeastHunt fells the beast and has a carcass of its own to dress. What the player finds there is looked at in two more runs.

## Red
- `test_wild_hunt_journey:each arrow followed` rc 1, 604 s, 0 SCRIPT ERROR, peak 5169 MB, 1 beside at start
    - FAIL HJ6 stalked by keys, shot with the bow in hand; the ground is one short  [recurve_bow, 6 shots, from 13 m; 10.03 -> 10.03; last hit {  }]
    - FAIL HJ7 a wounded one can be followed: the marks end where it lies  [0 marks, widest gap 0.0 m, -1 m from the shot; ground 10.03]
    - FAIL HJ8 F9 brings back what lies there and the ground's number; dressed: meat and two hides  [[] -> []; n 10.03 10.03; meat 0 -> 0, hides 0; []]
    - FAIL HJ9 one buyer takes the meat and the hides, the same afternoon  [0 for the meat, 0 for the hides; d2 13:00; "Deer by Stag Hollow, some 140 paces east. Look for the prints there." The bow is on quick key 4. Hold to draw, let go to loose.]
- `test_wild_hunt_journey:what each arrow strikes` rc 1, 666 s, 0 SCRIPT ERROR, peak 5326 MB, 1 beside at start
    - FAIL HJ6 stalked by keys, shot with the bow in hand; the ground is one short  [recurve_bow, 7 shots, from 13 m; 10.03 -> 10.03; last hit {  }]
    - FAIL HJ7 a wounded one can be followed: the marks end where it lies  [0 marks, widest gap 0.0 m, -1 m from the shot; ground 10.03]
    - FAIL HJ8 F9 brings back what lies there and the ground's number; dressed: meat and two hides  [[] -> []; n 10.03 10.03; meat 0 -> 0, hides 0; []]
    - FAIL HJ9 one buyer takes the meat and the hides, the same afternoon  [0 for the meat, 0 for the hides; d2 14:09; "Deer by Stag Hollow, some 140 paces east. Look for the prints there." The bow is on quick key 4. Hold to draw, let go to loose.]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_wild_hunt_journey -- he walks up to what lies there, c8fdc7b2d | c8fdc7b2d | pass | 264 | 5.0 | 0 |
