# RES 1231_225330_quests-qq_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 10:12 UTC. claude/prod-quests-plant-p4 1ce424673. **Taken by GT7, 23:05 UTC: test_to_the_crag, test_first_evening_hall.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**This commit carries a planted fault ("every step told again by a card, the call stays"), and both suites catch it:** test_to_the_crag by TC5, twice ("no card repeats the talk", wilkin_card and aldric_card), test_first_evening_hall by EH2 ("no card tells it a second time"). TC4, TC2 and the STOP at the saddle come after it, the card being in the way of the talks. Nothing here is a fault of the lane's line; on 730889661 both are green.

## Red
- `test_to_the_crag` rc 1, 225 s, 0 SCRIPT ERROR, peak 5258 MB, 1 beside at start
    - FAIL TC5 no card repeats the talk (wilkin_card) -- Marta's nephew Wilkin is two days late with a wagon of oil and salt. She fears that the men on the crag have him. Ser Aldric has seen their camp.Marta's nephew Wilkin is two days late with a wagon of oil and salt. She fears that the men on the crag have him. Ser Aldric has seen their camp.Marta's nephew Wilkin is two days late with a wagon of oil and salt. She fears 
    - FAIL TC4 Ser Aldric at a table: the aim says he may be asked --
    - FAIL TC5 no card repeats the talk (aldric_card) -- Gorm Ironhand and two others hold the old watchtower on the crag, south of town. Ser Aldric has marked it on my map. Maud Harrow saw the wagon leave.Gorm Ironhand and two others hold the old watchtower on the crag, south of town. Ser Aldric has marked it on my map. Maud Harrow saw the wagon leave.Gorm Ironhand and two others hold the old watchtower on the crag, south
    - FAIL TC2 Maud has lent him Bramble -- { "open": false, "pages": [], "most": 0, "scene": "", "took": [], "how": "keys(interrupted: )", "prompt": "", "called": "", "words": "[b][color=#7a2a22]› I know how to fight.[/color][/b]\nThen I\'ll save my breath. Take linen with you; Maelis sells it by the market cross. And stop at Harrow\'s, across the lane. Maud saw the wagon go by.\n[b][color=#7a2a22]› Farewell.[/color][/b]"
    - FAIL STOP the driver waits for: he is in the saddle -- ["Find Wilkin\'s wagon at the Watchtower Crag.", "", "", (19.47886, 2.252, 43.12312), "crag"]
- `test_first_evening_hall` rc 1, 277 s, 0 SCRIPT ERROR, peak 5377 MB, 1 beside at start
    - FAIL EH2 no card tells it a second time, the journal has it, and the aim says what is next -- ["Marta\'s nephew Wilkin is two days late with a wagon of oil and salt. She fears that the men on the crag have him. Ser Aldric has seen their camp.Marta\'s nephew Wilkin is two days late with a wagon of oil and salt. She fears that the men on the crag have him. Ser Aldric has seen their camp.Marta\'s nephew Wilkin is two da

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
