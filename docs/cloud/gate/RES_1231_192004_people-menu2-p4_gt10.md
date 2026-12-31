# Result 1231_192004_people-menu2-p4_gt10 (part, 13 to come, by GT10)
- branch: claude/prod-people-p4-menu @ d5184c24; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 suites green, 3 red at the first run, 13 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 2

Run on the branch's tip d5184c24d7 (the request names 2acc5f7cea; GT3 and GT6 already answer on newer commits).
**Taken by GT10, 20:58 UTC: test_first_evening_keys, test_town_services_gate, test_town_givers, test_life_friends, test_life_companions, test_life_regard, test_life_regard_station, test_life_silence, test_valley_matters_3, test_pad_pages, test_text_fit_inn_talk, test_text_fit_world_cards, test_orientation_live, test_pleas_left.** What is not named here is free.
21:43 UTC: the rows not begun go to the tip 6b2a4c5aec. test_life_regard and test_life_companions there are answered by GT7 and GT3 (1231_212019_people-menu6b2a-p4), so mine are dropped. For the lane: on d5184c24d7 test_life_regard was red in RG1, RG3, RG3b and RG5 before I stopped it unfinished.
test_town_services_gate: stopped by me at about 32 minutes, in the second of its four seeds (it cannot end within 45 minutes beside another game). rc=-15 is that stop; its red rows stood before it.
It runs again on 6b2a4c5aec a seed at a time (GATE_BOOTS); seed 5 was green in all three places on d5184c24d7.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_evening_keys | d5184c24 | **FAIL** rc=1 | 307 | 6.6 | 0 |
| test_town_services_gate | d5184c24 | **FAIL** rc=-15 | 1994 | 6.2 | 0 |
| test_town_givers | d5184c24 | pass | 265 | 5.2 | 0 |
| test_life_friends | d5184c24 | pass | 259 | 5.0 | 0 |
| test_life_companions | d5184c24 | **FAIL** rc=1 | 257 | 5.1 | 0 |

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
