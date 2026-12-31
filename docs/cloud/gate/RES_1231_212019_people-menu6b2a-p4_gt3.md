# Result 1231_212019_people-menu6b2a-p4_gt3 (part, 1 to come, 21:45 UTC, by GT3)
- branch: claude/prod-people-p4-menu @ 6b2a4c5ae; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_life_friends.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_life_companions, 4 rows red: the test is behind the new card, the game is whole.** On the base fab4e31a8e all 11 rows are green; here the companion's card is folded: ["talk", "gear", "follow", "hold", "card:more", "leave"], and behind `card:more` lie ["camp", "dismiss", "card:back"]. The test presses "camp" and "dismiss" on the first page.

**Proved with MY_COPY_test_life_companions_opens_more** (the same test; its `_open_card` presses `card:more` when what it wants is not on the first page): LC6 the camp, LC7 the weapon, LC8 the save are green again (LC7 and LC8 had only fallen with the camp).

**LC10, parting, is still red in the copy, for the old reason:** he burnt the granary in LC5, and as he opens the card the watch's own stands there (["arrest:pay", "stake:fine", "arrest:jail", "arrest:resist"]). That is chance: on the base the watch came later. The test should answer the watch (`_answer_watch`) before it opens the last card, as it does before the camp. So "dismiss" behind "more" was seen on the card, but parting itself was not walked through here.

**One question for the lane:** with camp and parting behind "more", does a newcomer find the camp? (The lead's measure.)

test_every_card 4407 of 4407; test_country_companion 7 of 7.

3 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: MY_COPY_test_life_companions_opens_more, test_country_companion, test_every_card, test_life_companions

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| MY_COPY_test_life_companions_opens_more | **red** | 288 | 4.9 | 2 |
| test_country_companion | PASS | 342 | 4.9 | 1 |
| test_every_card | PASS | 540 | 4.8 | 0 |
| test_life_companions | **red** | 185 | 4.9 | 1 |
| test_valley_matters | PASS | 232 | 4.9 | 2 |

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
