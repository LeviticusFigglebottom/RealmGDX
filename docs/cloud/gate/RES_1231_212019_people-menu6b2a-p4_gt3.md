# Result 1231_212019_people-menu6b2a-p4_gt3 (part, 2 to come, 21:40 UTC, by GT3)
- branch: claude/prod-people-p4-menu @ 6b2a4c5ae; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_life_friends, test_valley_matters.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_life_companions: 4 rows red here (LC6 camp, LC7 a weapon handed over, LC8 saved with it, LC10 parting); on the base fab4e31a8e all 11 are green. So it comes from this branch.** On f7ba0d61a5 it was two (LC6, LC10).

What the log shows: the companion's card has ["talk", "gear", "follow", "hold", "card:more", "leave"]. "camp" and the parting are no longer on its first page: `card:more` (talk_menu.gd) has folded them away. Either the test must open "more" first, or they are lost. A copy of the test that opens "more" runs now.

2 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: MY_COPY_test_life_companions_opens_more, test_country_companion, test_every_card, test_life_companions

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| MY_COPY_test_life_companions_opens_more | **red** | 288 | 4.9 | 2 |
| test_country_companion | PASS | 342 | 4.9 | 1 |
| test_every_card | PASS | 540 | 4.8 | 0 |
| test_life_companions | **red** | 185 | 4.9 | 1 |

MY_COPY_test_life_companions_opens_more:
```
FAIL LC10 parting ways: they say goodbye, walk off, leave the band and wait at their place again  [- | card=false in_party=true in_band=true leaving=0 waiting_body=false]
```

test_life_companions:
```
FAIL LC6 at night the party camps by a fire: the clock runs to morning, banter is spoken, approval nudged within bounds  [minute 1100 -> -1, nudged=0, lines=0]
FAIL LC7 a weapon handed over on the card is in the companion's hand and sets how they fight  [comp_bram: great_dane_axe/heavy -> great_dane_axe/heavy, damage 18.0 (own 18.0)]
FAIL LC8 quick save and load keep the party, approval, gear and earned terms; the bodies stand again  [party=["comp_alden", "comp_bram", "comp_maren", "comp_vespera"] bodies=4 gear=]
FAIL LC10 parting ways: they say goodbye, walk off, leave the band and wait at their place again  [- | card=false in_party=true in_band=true leaving=0 waiting_body=false]
```
