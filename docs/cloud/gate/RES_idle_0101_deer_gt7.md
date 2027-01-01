# RES idle_0101_deer_gt7
- **in work, 1 to go**, GT7, 2027-01-01 19:25 UTC. claude/cloud-z-p4-2b c8fdc7b2d. GT7's own question while the queue is empty: 13 arrows at the deer from 12 to 17 m and none hits (test_wild_hunt_journey HJ6, two runs); on batch 11 the first one kills. Why?
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**So far: the arrows do hit, by where they come to rest, and the hunt does not hear of it.** Six shots from 13 to 14 m, full draw. The first two looked at frame by frame: the arrow stops at (203.51, 9.76, 31.13), the beast stood at (203.0, 31.2); the second at (170.71, 9.27, 7.23), the beast at (170.3, 7.1). Within half a second that beast is no longer in the herd's list, yet `ValleyHunt.last_hit` stays empty and the ground's number stays 10.03: no meat, no hides, no blood trail. On batch 11 (fab4e31a8) the same suite kills with its first arrow, and the number falls to 9.03.
The arrow's own code and ValleyHunt's are the same on both. A second run prints what each arrow says it struck.

## Red
- `test_wild_hunt_journey:each arrow followed` rc 1, 604 s, 0 SCRIPT ERROR, peak 5169 MB, 1 beside at start
    - FAIL HJ6 stalked by keys, shot with the bow in hand; the ground is one short  [recurve_bow, 6 shots, from 13 m; 10.03 -> 10.03; last hit {  }]
    - FAIL HJ7 a wounded one can be followed: the marks end where it lies  [0 marks, widest gap 0.0 m, -1 m from the shot; ground 10.03]
    - FAIL HJ8 F9 brings back what lies there and the ground's number; dressed: meat and two hides  [[] -> []; n 10.03 10.03; meat 0 -> 0, hides 0; []]
    - FAIL HJ9 one buyer takes the meat and the hides, the same afternoon  [0 for the meat, 0 for the hides; d2 13:00; "Deer by Stag Hollow, some 140 paces east. Look for the prints there." The bow is on quick key 4. Hold to draw, let go to loose.]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
