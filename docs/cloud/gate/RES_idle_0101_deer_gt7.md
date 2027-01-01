# RES idle_0101_deer_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 19:40 UTC. claude/cloud-z-p4-2b c8fdc7b2d. GT7's own question while the queue is empty: 13 arrows at the deer from 12 to 17 m and none hits (test_wild_hunt_journey HJ6, two runs); on batch 11 the first one kills. Why?
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**Found: two hunting systems lay claim to the same deer, and the one that fells it is not the one the warden's hunt counts by. It is old, on batch 11 too.**
- The arrows hit. What each struck, printed (c8fdc7b2d, seven shots): five times `BeastHunt` (game/world/fauna/beast_hunt.gd), target "beast:v1099511628516"; twice a wall or a cow's body in between. `ValleyHunt` (scenes/valley/n/valley_hunt.gd) sweeps the same animals of WildlifeHerds and calls the same one "beast:1099511628516". Whoever is met first has it, and the other does not know the id.
- **What the player gets when it is BeastHunt's,** walked up to on c8fdc7b2d and on batch 11, the same on both: "[@interact] Dress the deer" stands there and E takes it. By its data that is game meat, lard, rawhide and bone (ForageHunt). ValleyHunt's side stays empty: the ground is not one short (10.03 stays), no carcass or trail of its own, and the two goods the suite then sells at the hunt's buyer, meat_fish and beast_hide, stay at 0.
- **Chance, not the build:** on batch 11 the suite's own run gave the first deer to ValleyHunt (green but for the deer having heard him), my run on batch 11 to BeastHunt. On c8fdc7b2d every deer whose arrow I printed went to BeastHunt (two runs), and in the suite's other runs there ValleyHunt's last_hit stayed empty after every shot.
- **Why BeastHunt mostly has it, by reading:** its sweep gives the point where the arrow enters the body, ValleyHunt's `sweep` the point where the arrow is nearest to the middle, which is later on the same way. RangedArrowProjectile takes the smaller. ValleyHunt is left with what passes over or under BeastHunt's body, or ends a tick's way just short of it.
- **Mend, to choose by the lane:** one of the two leaves the valley's hunted herds to the other (BeastHunt.beasts_near skipping the species ValleyHunt.kind knows while the hunt is on, for one), or ValleyHunt takes "beast:v<id>" for its own. HJ6 to HJ9 hang on it. Not tried.
**Taken back, both mine of today:** that there is no meat and no hide for him, and that this came in since batch 11.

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
| test_wild_hunt_journey -- he walks up to what lies there, batch 11 | fab4e31a8 | pass | 272 | 4.8 | 0 |
