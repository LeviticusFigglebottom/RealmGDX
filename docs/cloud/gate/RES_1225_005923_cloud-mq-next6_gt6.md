# Result 1225_005923_cloud-mq-next6_gt6 (part, 2 to come, by GT6)
- branch: claude/cloud-mq-next6 @ 274d7ccf; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 2 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: suites test_story_play_below, test_story_play_below_2, test_story_play_crown_2, test_story_play_faith, test_story_play_faith_2, test_story_play_guilds_2, 03:41 UTC. **What is not named here is free.**
Run on 274d7ccf, the sha the lane named READY at 02:12 UTC (093efc5f is in it), the same as GT5's part.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_story_play_below | 274d7ccf | pass | 831 | 6.0 | 0 |
| test_story_play_below_2 | 274d7ccf | pass | 802 | 5.7 | 0 |
| test_story_play_crown_2 | 274d7ccf | **FAIL** rc=-15 | 433 | 6.0 | 0 |
| test_story_play_faith | 274d7ccf | **FAIL** rc=-15 | 407 | 5.9 | 0 |

**test_story_play_crown_2** @ 274d7ccf (rc=-15, 433 s)
```
... last lines:
  crown (hand) history: ["petition:hand", "hand:map", "hills:spy", "cage:allow", "hour:serve"]
PASS P1 the lead found by its pin and taken up  [asks 1; ["petition:hand", "hand:map", "hills:spy", "cage:allow", "hour:serve"]]
PASS P2 the line ends as it was played, and the journal settles it  [ending=iron (of ["iron"]) journal=completed]
PASS P3 every meeting found from the screen  [[]]
PASS P4 a quick save and load (F5, F9) in the middle, and the line went on  [{ "ending": "completed", "iterations": 29, "walks": 5, "sleeps": 2, "asks": 1, "meetings": 5, "days": 4, "saved": true }]
PASS P10 the goal line names the meeting that is due  [[]]
  effects: ["purse", "deed", "nudge", "nudge", "deed", "proclaim", "rumour"]; seat {  }
  LIVED d5 15:00 night_watch (stories): They've beaten that drum since dawn. I know there's a war on. I'd like to know there's a lunch on.
  STEP 30 [d6 07:00 3525 MB] (-23,-16) sleep at the Flagon (E on the forecourt) (lives on, day 0 after the ending) => HUD said '[@interact] Rest at the tavern'; clock +960 min; You take a room for the night and sleep. You wake warm, dry and rested. By the Bread and Salt of the Empire of Osuric, a | goal 'Buy at the market, and read the notice board by the market cross.' | prompt '[@interact] Rest at the tavern'
  STEP 31 [d6 09:00 3526 MB] (-1,-4) walk to look: Look at the cage => HUD prompt '[@interact] Look at the cage' | goal 'Buy at the market, and read the notice board by the market cross.' | prompt '[@interact] Look at the cage'
  LIVED d6 09:00 sees Look at the cage: Room at the Bottom | The cage hangs open, with clean straw in it. There is a list nailed to the post. Ragna of Belimar writes very evenly, and has left a good hand's width at the bottom.
  LIVED d6 09:00 marta_quillfeather (stories): You stood with Ragna of Belimar, didn't you? No, no. Very wise. Lovely cage.
```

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
