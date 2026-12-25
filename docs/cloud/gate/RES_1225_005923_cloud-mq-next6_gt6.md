# Result 1225_005923_cloud-mq-next6_gt6 (part, 3 to come, by GT6)
- branch: claude/cloud-mq-next6 @ 274d7ccf; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: suites test_story_play_below, test_story_play_below_2, test_story_play_crown_2, test_story_play_faith, test_story_play_faith_2, test_story_play_guilds_2, 03:41 UTC. **What is not named here is free.**
Run on 274d7ccf, the sha the lane named READY at 02:12 UTC (093efc5f is in it), the same as GT5's part.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_story_play_below | 274d7ccf | pass | 831 | 6.0 | 0 |
| test_story_play_below_2 | 274d7ccf | pass | 802 | 5.7 | 0 |
| test_story_play_faith | 274d7ccf | **FAIL** rc=-15 | 407 | 5.9 | 0 |

**test_story_play_faith** @ 274d7ccf (rc=-15, 407 s)
```
... last lines:
  STEP 16 [d2 07:00 3545 MB] (3,-8) E on '[@interact] Speak with Hamon of Galunwick' => The Old Faith | Hamon of Galunwick kept the shrine forty years and is losing it in a week. 'They come to me for comfort and go to Thora of Selilric for bread. I don't blame them. I blame the bread.' A hard look. 'Miracles are real. I've seen one. It didn't come in a basket wi | goal 'The Faith: Hamon of Galunwick, the fountain. Hamon of Galunwick wants the shrine back and canno…' | prompt ''
  STEP 17 [d2 07:00 3544 MB] (3,-8) click 'soup' of ["find", "soup", "kneel", "side", "story:leave", "close"] on 'The Faith - act 1' => ok=true; the card said: The Old Faith | Hamon of Galunwick kept the shrine forty years and is losing it in a week. 'They come to me for comfort and go to Thora of Selilric for bread. I don't blame them. I blame the bread.' A; now: The Faith | The pot is thin and the line is long. Late on, Hamon of Galunwick says, 'If Thora of Selilric would come to me, there is a place for that kind of fire.'  Hamon of Galunwick: "Look for Edda of Kelumund. The mill, by day." 
  STEP 18 [d2 07:00 3544 MB] (3,-8) click 'close' of ["close"] on '' => ok=true; the card said: The Faith | The pot is thin and the line is long. Late on, Hamon of Galunwick says, 'If Thora of Selilric would come to me, there is a place for that kind of fire.'  Hamon of Galunwick: "Look for Edda; now:  |  | goal 'The Faith: Hamon of Galunwick, the fountain. Hamon of Galunwick wants the shrine back and canno…' | prompt ''
  STEP 19 [d2 07:00 3550 MB] (3,-8) quick save (F5) => Journey saved. | goal 'Read the notice board by the market cross. The market opens at half past seven.' | prompt ''
region settlement hamlet_1 "Halafell" at (220, -600): fish, strand round well_square, 57 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 25 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 23 buildings, fenfolk, pine_upland
  STEP 20 [d2 07:00 3044 MB] (3,-8) quick load (F9) => Journey restored.
Journey saved. | goal 'Read the notice board by the market cross. The market opens at half past seven.' | prompt ''
  STEP 21 [d2 07:00 3462 MB] (23,14) a shift at the forge => HUD said '[@interact] Work at the forge'; purse 123 -> 123; clock +0 min; Journey restored.
Journey saved. | goal 'Read the notice board by the market cross. The market opens at half past seven.' | prompt '[@interact] Work at the forge'
  STEP 22 [d2 08:00 3463 MB] (24,14) wait for the hours (the goal line says when: 'The Faith: Edda of Kelumund, by day (The Faith)') => wait key: wait_meeting; clock +60 min | goal 'The Faith: Edda of Kelumund, the mill, by day. Watch the shrine path all night with Edda of Kel…' | prompt '[@interact] Work at the forge'
```
