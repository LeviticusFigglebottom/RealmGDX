# Result 0101_093520_quests-fc3-base_gt4 (FINAL)
- branch: claude/prod-quests-p4; run on e871b9b6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**FC3 is older than quests-after (red on e871b9b6 as well), and it is the test, not the game. Proven: with one press more in my copy all rows are green, FC0 to FC10.**
Since PEOPLE's menu (7aeca29141) a companion's card shows at most six rows (`TalkMenu.card`), and what cannot be done yet goes behind "Something else". The card before any deed: gear, follow, hold, dismiss, "Something else", leave; behind it: "talk (shut)", "camp (shut)". "Talk" has its reason there: "Sister Maren has seen nothing of how you go about things yet. Do something, and they will have words for it."
**Cure in test_fix_companions.gd, FC3:** before `_button("talk")`, if that row is not on the card, `await _press("card:more")`.
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_fix_companions | - | RED (exit 1) | 275 | 5.0 | 0 | - | e871b9b6 |
| test_fix_companions (trial: "Something else" pressed on the card) | - | PASS | 263 | 5.0 | 0 | - | e871b9b6 |

test_fix_companions, the failing lines:
```
FAIL FC3 before any deed, Talk on a companion's card is shut with a reason and nothing is said  [hint: ]
FIX COMPANIONS: 10/11 passed
```

test_fix_companions (trial: "Something else" pressed on the card), the lines asked for:
```
PASS FC0 New Journey: six companions wait in town, the party is empty  [purse=130 minute=901]
PASS FC1 the first-timer's E and first button take on only Maren; every other card shuts join, not first, with its reason  [joined=["comp_maren"] bad=[] purse 130->130]
PASS FC2 planted faults: Torin's terms wiped makes a second free join (caught); the Ledger's door is refused  [torin_free_join=true ledger=ask_in_person]
PROBE the card: ["gear", "follow", "hold", "dismiss", "card:more", "leave"]
PROBE behind more: ["talk (shut)", "camp (shut)", "card:back"]
PASS FC3 before any deed, Talk on a companion's card is shut with a reason and nothing is said  [hint: Sister Maren has seen nothing of how you go about things yet. Do something, and they will have words for it.]
PASS FC4 a lesson at the drill ring earns Bram: his join is open and first, and he joins  [first=join party=["comp_bram", "comp_maren"]]
PASS FC5 Vespera's talk: the wrong answer keeps her shut, the right one opens join; she joins  [hear_first=true shut_after_wrong=true open_after_right=true]
PASS FC6 Hilda's 300: shut while the purse is short; paid by her join button, she joins  [hint='Hilda Brennick wants 300 copper up front. Your purse holds 70.' paid=300]
PASS FC7 a good deed earns Alden and he is named; the party cap of 4 keeps him waiting  [told=Word of what you did reaches Ser Alden of Oakhaven. He would ride with you now, if you ask him. hint=Ser Alden of Oakhaven shakes their head. 'You already lead 4. There's no room for me.']
PASS FC8 a night at the Flagon: nobody leaves the party or the war band  [the words came: true, words after the press '[@interact] Ask for a bed for the night', the inn's card open: true, slept 840 min, party ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"], band ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"]]
PASS FC9 after a deed, talk gives each companion's own words (two differ)  [{ "comp_bram": "Bram Ironheel: \"I\'ll stand beside you. I\'ll not stand for that.\"", "comp_hilda": "Hilda Brennick: \"My axe is for fighting, not for that.\"" }]
PASS FC10 0 orphan nodes after the valley is torn down  [delta=0]
```
