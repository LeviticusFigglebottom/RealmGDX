# Result 1231_192004_people-menu2-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-people-p4-menu @ d5184c24; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 suites green, 10 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 15

Run on the branch's tip d5184c24d7 (the request names 2acc5f7cea; GT3 and GT6 already answer on newer commits).
**Taken by GT10, 20:58 UTC: test_first_evening_keys, test_town_services_gate, test_town_givers, test_life_friends, test_life_companions, test_life_regard, test_life_regard_station, test_life_silence, test_valley_matters_3, test_pad_pages, test_text_fit_inn_talk, test_text_fit_world_cards, test_orientation_live, test_pleas_left.** What is not named here is free.
21:43 UTC: the rows not begun go to the tip 6b2a4c5aec. test_life_regard and test_life_companions there are answered by GT7 and GT3 (1231_212019_people-menu6b2a-p4), so mine are dropped. For the lane: on d5184c24d7 test_life_regard was red in RG1, RG3, RG3b and RG5 before I stopped it unfinished.
test_town_services_gate: stopped by me at about 32 minutes, in the second of its four seeds (it cannot end within 45 minutes beside another game). rc=-15 is that stop; its red rows stood before it.
It runs again on 6b2a4c5aec a seed at a time (GATE_BOOTS); seed 5 was green in all three places on d5184c24d7.
Rows marked (base) are the same suite on claude/prod-people-p4 4904c836a7, the branch without the new talk menu, to say whose a red is.
22:55 UTC: rows not begun go to c91375b291. test_first_evening_keys there is GT7's (1231_224201_people-menu7-p4); mine was red once in FE7 on d5184c24d7, and green on claude/prod-people-p4 4904c836a7.
test_town_services_gate, seed 6: the same 11 rows red twice (d5184c24d7 and 6b2a4c5aec), from the gaol of the second place on; the healer, the watch and all of the first place are green before it. From there every service door offers only "go in" and "leave".
**Whose reds (base = claude/prod-people-p4 4904c836a7, without the new menu):** the menu branch's own: test_text_fit_inn_talk TI2 (red twice, green on the base) and test_life_regard_station RS4 (the planted fault is no longer caught; green on the base). Not the menu's: test_pleas_left LF2 (known on fab4e31a8e) and test_life_silence LS4 (red on both; the base also has LS5, the menu branch also LS1).
**test_town_services_gate, seed 6, is the menu branch's own:** on people-p4 4904c836a7 only one row is red (Ulilmund, witness: 1 of 2 said so); on d5184c24d7 and 6b2a4c5aec eleven are, from Ulilmund's gaol on, where the doors of gaol, court, healer, watch and stable offer only "go in" and "leave". It runs on the newest claude/prod-people-p4-join cf9840d265 now (0101_014231_people-join6-p4_gt10).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_evening_keys | d5184c24 | **FAIL** rc=1 | 307 | 6.6 | 0 |
| test_town_services_gate | d5184c24 | **FAIL** rc=-15 | 1994 | 6.2 | 0 |
| test_town_givers | d5184c24 | pass | 265 | 5.2 | 0 |
| test_life_friends | d5184c24 | pass | 259 | 5.0 | 0 |
| test_life_companions | d5184c24 | **FAIL** rc=1 | 257 | 5.1 | 0 |
| test_life_regard_station | 6b2a4c5a | **FAIL** rc=1 | 1049 | 5.1 | 0 |
| test_life_silence | 6b2a4c5a | **FAIL** rc=1 | 255 | 5.1 | 0 |
| test_valley_matters_3 | 6b2a4c5a | pass | 217 | 4.9 | 0 |
| test_pad_pages | 6b2a4c5a | pass | 130 | 4.7 | 0 |
| test_text_fit_inn_talk | 6b2a4c5a | **FAIL** rc=2 | 68 | 5.2 | 0 |
| test_text_fit_world_cards | 6b2a4c5a | pass | 251 | 5.2 | 0 |
| test_orientation_live | 6b2a4c5a | pass | 357 | 5.8 | 0 |
| test_pleas_left | 6b2a4c5a | **FAIL** rc=1 | 465 | 5.2 | 0 |
| test_town_services_gate (seed6) | 6b2a4c5a | **FAIL** rc=1 | 830 | 6.0 | 0 |
| test_town_services_gate (seed7) | 6b2a4c5a | **FAIL** rc=1 | 1113 | 5.8 | 0 |
| test_town_services_gate (seed8) | c91375b2 | pass | 953 | 5.8 | 0 |
| test_life_silence (once more) | 6b2a4c5a | **FAIL** rc=1 | 235 | 5.0 | 0 |
| test_text_fit_inn_talk (once more) | 6b2a4c5a | **FAIL** rc=1 | 80 | 5.4 | 0 |
| test_pleas_left (once more) | 6b2a4c5a | **FAIL** rc=1 | 478 | 5.2 | 0 |
| test_life_regard_station (once more) | c91375b2 | **FAIL** rc=1 | 1043 | 5.2 | 0 |
| test_life_silence (base) | 4904c836 | **FAIL** rc=1 | 245 | 5.0 | 0 |
| test_pleas_left (base) | 4904c836 | **FAIL** rc=1 | 453 | 5.2 | 0 |
| test_text_fit_inn_talk (base) | 4904c836 | pass | 74 | 5.4 | 0 |
| test_life_regard_station (base) | 4904c836 | pass | 351 | 5.1 | 0 |
| test_town_services_gate (seed6_base) | 4904c836 | **FAIL** rc=1 | 895 | 5.9 | 0 |

**test_first_evening_keys** @ d5184c24 (rc=1, 307 s)
```
FAIL FE7 in again: he does not sit at his place -- [false, false, false]
```

**test_town_services_gate** @ d5184c24 (rc=-15, 1994 s)
```
FAIL Ulilmund (fenfolk, village, seed 6, settlement_hamlet_2): gaol  [no card at the door of The Ulilmund Clink prompt '[@interact] Visit The Ulilmund Clink', cards ["go_in", "leave"]]
FAIL Ulilmund (fenfolk, village, seed 6, settlement_hamlet_2): court  [no card at the door of The Long Watch prompt '[@interact] Climb The Long Watch', cards ["go_in", "leave"]]
FAIL Ulilmund (fenfolk, village, seed 6, settlement_hamlet_2): homes  [1 of them van Veenwerd House '[@interact] For sale: van Veenwerd House, 320 coppers' ["go_in", "leave"]]
FAIL Ulilmund (fenfolk, village, seed 6, settlement_hamlet_2): witness  [2 saw it, 0 said so []35]
FAIL Alargard (wellfolk, town, seed 6, settlement_hamlet_3): healer  [no card at the door of The Green Jar prompt '[@interact] Consult The Green Jar', cards ["go_in", "leave"]]
FAIL Alargard (wellfolk, town, seed 6, settlement_hamlet_3): watch  [no card at the door of The Crow's Perch prompt '[@interact] Climb The Crow's Perch', cards ["go_in", "leave"]]
FAIL Alargard (wellfolk, town, seed 6, settlement_hamlet_3): gaol  [no card at the door of The Alargard Clink prompt '[@interact] Visit The Alargard Clink', cards ["go_in", "leave"]]
FAIL Alargard (wellfolk, town, seed 6, settlement_hamlet_3): court  [no card at the door of The Alargard Assize prompt '[@interact] Enter The Alargard Assize', cards ["go_in", "leave"]]
FAIL Alargard (wellfolk, town, seed 6, settlement_hamlet_3): stable  [no card at the door of The Horseshoe Yard prompt '[@interact] Visit The Horseshoe Yard', cards ["go_in", "leave"]]
FAIL Alargard (wellfolk, town, seed 6, settlement_hamlet_3): homes  [2 of them Nuri House '[@interact] For sale: Nuri House, 540 coppers' ["go_in", "leave"]]
FAIL Alargard (wellfolk, town, seed 6, settlement_hamlet_3): witness  [nothing to steal in sight of anybody ]
```

**test_life_companions** @ d5184c24 (rc=1, 257 s)
```
FAIL LC6 at night the party camps by a fire: the clock runs to morning, banter is spoken, approval nudged within bounds  [minute 1099 -> -1, nudged=0, lines=0]
FAIL LC7 a weapon handed over on the card is in the companion's hand and sets how they fight  [comp_bram: great_dane_axe/heavy -> great_dane_axe/heavy, damage 18.0 (own 18.0)]
FAIL LC8 quick save and load keep the party, approval, gear and earned terms; the bodies stand again  [party=["comp_alden", "comp_bram", "comp_maren", "comp_vespera"] bodies=4 gear=]
FAIL LC10 parting ways: they say goodbye, walk off, leave the band and wait at their place again  [- | card=false in_party=true in_band=true leaving=0 waiting_body=false]
```

**test_life_regard_station** @ 6b2a4c5a (rc=1, 1049 s)
```
FAIL RS4 planted fault: the ruler is a stranger, and RS1's rule is red  [Maud of Nororias (ruler): The gods keep you, my lady. We pray for Maud by name, on the days we remember.]
test_life_regard_station: 7 checks, 1 failed
```

**test_life_silence** @ 6b2a4c5a (rc=1, 255 s)
```
FAIL LS1 a quiet word at the stall: the choices say what they are about, the price is paid, the panel says who keeps quiet  ['' '' took 4 paid 67 of 67: You've dropped this. Oh, it's mine? So it is. / Harl will say nothing of what you took from his stall.]
FAIL LS4 paid at last: the charge stands, the assize card and the trial count without what she will not say  [This very morning don't deny it, I saw - you've been greasing palms - mine, for one. If you've got anything that needs selling quietly, I know a fellow. I'm the fellow. | The assize sits under the scales of the waystone. Ser Aldric of Belorgard hears whoever gives themselves up. | Bounty on you: 38 coppers | Charges: bribery (16), theft (22) | Witnesses: 1 saw it, 1 heard it said | Casting licence: you hold none | deaf court 2, court 2 | Ser Aldric of Belorgard hears 1 eyewitness and 1 who heard it said of theft and bribery. Verdict: guilty, a fine and two hours in the stocks. You pay 19 coppers.]
```

**test_text_fit_inn_talk** @ 6b2a4c5a (rc=2, 68 s)
```
  FAIL: 1.25 914x514 TI2 1 things said and answered
  FAIL: 1.75 914x514 TI2 0 things said and answered
```

**test_pleas_left** @ 6b2a4c5a (rc=1, 465 s)
```
FAIL LF2 the end of what he left, from a townsman -- [[], [], 0]
PASS LF3 0 SCRIPT ERROR -- []
```

**test_town_services_gate (seed6)** @ 6b2a4c5a (rc=1, 830 s)
```
FAIL Ulilmund (fenfolk, village, seed 6, settlement_hamlet_2): gaol  [no card at the door of The Ulilmund Clink prompt '[@interact] Visit The Ulilmund Clink', cards ["go_in", "leave"]]
FAIL Ulilmund (fenfolk, village, seed 6, settlement_hamlet_2): court  [no card at the door of The Long Watch prompt '[@interact] Climb The Long Watch', cards ["go_in", "leave"]]
FAIL Ulilmund (fenfolk, village, seed 6, settlement_hamlet_2): homes  [1 of them van Veenwerd House '[@interact] For sale: van Veenwerd House, 320 coppers' ["go_in", "leave"]]
FAIL Ulilmund (fenfolk, village, seed 6, settlement_hamlet_2): witness  [2 saw it, 0 said so []35]
FAIL Alargard (wellfolk, town, seed 6, settlement_hamlet_3): healer  [no card at the door of The Green Jar prompt '[@interact] Consult The Green Jar', cards ["go_in", "leave"]]
FAIL Alargard (wellfolk, town, seed 6, settlement_hamlet_3): watch  [no card at the door of The Crow's Perch prompt '[@interact] Climb The Crow's Perch', cards ["go_in", "leave"]]
FAIL Alargard (wellfolk, town, seed 6, settlement_hamlet_3): gaol  [no card at the door of The Alargard Clink prompt '[@interact] Visit The Alargard Clink', cards ["go_in", "leave"]]
FAIL Alargard (wellfolk, town, seed 6, settlement_hamlet_3): court  [no card at the door of The Alargard Assize prompt '[@interact] Enter The Alargard Assize', cards ["go_in", "leave"]]
FAIL Alargard (wellfolk, town, seed 6, settlement_hamlet_3): stable  [no card at the door of The Horseshoe Yard prompt '[@interact] Visit The Horseshoe Yard', cards ["go_in", "leave"]]
FAIL Alargard (wellfolk, town, seed 6, settlement_hamlet_3): homes  [2 of them Nuri House '[@interact] For sale: Nuri House, 540 coppers' ["go_in", "leave"]]
FAIL Alargard (wellfolk, town, seed 6, settlement_hamlet_3): witness  [nothing to steal in sight of anybody ]
SERVICES GATE: 11 FAILED
```

**test_town_services_gate (seed7)** @ 6b2a4c5a (rc=1, 1113 s)
```
FAIL Dunewick (canopy_kin, town, seed 7, settlement_hamlet_2): gaol  [The Keys of Dunewick: jailed false, there false, out false ]
SERVICES GATE: 1 FAILED
```

**test_life_silence (once more)** @ 6b2a4c5a (rc=1, 235 s)
```
FAIL LS1 a quiet word at the stall: the choices say what they are about, the price is paid, the panel says who keeps quiet  ['' '' took 4 paid 67 of 67: You've dropped this. Oh, it's mine? So it is. / Harl will say nothing of what you took from his stall.]
FAIL LS4 paid at last: the charge stands, the assize card and the trial count without what she will not say  [This very morning don't deny it, I saw - you've been greasing palms - mine, for one. If you've got anything that needs selling quietly, I know a fellow. I'm the fellow. | The assize sits under the scales of the waystone. Ser Aldric of Belorgard hears whoever gives themselves up. | Bounty on you: 38 coppers | Charges: bribery (16), theft (22) | Witnesses: 1 saw it, 1 heard it said | Casting licence: you hold none | deaf court 2, court 2 | Ser Aldric of Belorgard hears 1 eyewitness and 1 who heard it said of theft and bribery. Verdict: guilty, a fine and two hours in the stocks. You pay 19 coppers.]
```

**test_text_fit_inn_talk (once more)** @ 6b2a4c5a (rc=1, 80 s)
```
  FAIL: 1.75 914x514 TI2 0 things said and answered
```

**test_pleas_left (once more)** @ 6b2a4c5a (rc=1, 478 s)
```
FAIL LF2 the end of what he left, from a townsman -- [[], [], 0]
PASS LF3 0 SCRIPT ERROR -- []
```

**test_life_regard_station (once more)** @ c91375b2 (rc=1, 1043 s)
```
FAIL RS4 planted fault: the ruler is a stranger, and RS1's rule is red  [Maud of Nororias (ruler): The gods keep you, my lady. We pray for Maud by name, on the days we remember.]
test_life_regard_station: 7 checks, 1 failed
```

**test_life_silence (base)** @ 4904c836 (rc=1, 245 s)
```
FAIL LS4 paid at last: the charge stands, the assize card and the trial count without what she will not say  [You've dropped this. Oh, it's mine? So it is. / Dain will say nothing of what you took from his stall and the bribe you offered. The charge stands, with one witness fewer. | The assize sits under the scales of the waystone. Ser Aldric of Belorgard hears whoever gives themselves up. | Bounty on you: 54 coppers | Charges: theft (16), bribery (16), theft (22) | Witnesses: 0 saw it, 5 heard it said | Will not speak: 2 others who know | Casting licence: you hold none | deaf court 7, court 5 | Ser Aldric of Belorgard hears 0 eyewitnesses and 5 who heard it said of theft and bribery. Verdict: guilty, a fine and two hours in the stocks. You pay 27 coppers.]
FAIL LS5 a frightened keeper says nothing while it lasts; worn off, the theft is charged  [cowed true, held ["Theft/stall(22)"], 8520 min later ["Threaten/silence(16)"]]
```

**test_pleas_left (base)** @ 4904c836 (rc=1, 453 s)
```
FAIL LF2 the end of what he left, from a townsman -- [[], [], 0]
PASS LF3 0 SCRIPT ERROR -- []
```

**test_town_services_gate (seed6_base)** @ 4904c836 (rc=1, 895 s)
```
FAIL Ulilmund (fenfolk, village, seed 6, settlement_hamlet_2): witness  [2 saw it, 1 said so ["settlement_hamlet_2_p38: I saw your hand go where it had no business. I will say so to whoever asks."]35]
SERVICES GATE: 1 FAILED
```
