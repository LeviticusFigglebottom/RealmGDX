# A townsman's wish that somebody stops (spec G047; cloud MQ, on the people lane's ambitions, G046)

The people lane's `PeopleAmbitions` moves the wishes of the town's own on by night. When a living person has stopped one for six
days it opens the situation `ambition_blocked`. `WishPleas` makes that a plea of the same book as the board's other notices
(`PleaBook`, `ValleyPleas`, GENERATED.md); nothing is thought up, and the guild seat keeps its own play (`ValleyMatters`).

1. **Asked.** The notice board has it and says whom to ask for and where he is now. The holder's own talk has the row "What is it
   between you and Aldric?", then "I'll see what I can do". Who keeps a stall is spoken to from the stall's card.
2. **Heard.** Nobody stands in for anybody: the two go about their day, the journal says where each is, the pin follows them.
3. **Ended.** Rows of the talk, each with its price written on it. What is left out of the talk is what he has not earned yet: the
   other side must be heard for most of them.
4. **Settled.** His deed is recorded, `PeopleAmbitions.settle` is called once with it, the one who gained thinks better of him.
5. **A week later** one of the two says what came of it when greeted; the map says who, and he is told of it on a day no great line
   has taken (`OneVoice`).

It closes without him when the other comes round (also by his ordinary deeds) or when it is given up: the journal closes with
words, and somebody of the town says so if he had seen the notice (GENERATED.md, section 4).

| Wish | Stopped by | Ways, and the price |
| --- | --- | --- |
| the far field | its owner, whose horse lies there | the horse keeps its corner (3 hours, no pay) / 30 on top (the holder never hears of it) / tell the holder to let it be (16 for him; the holder resents it) |
| next year's harvest | the farmer, who wants the worry | if it hails they both stand in it (2 hours, no pay) / leave 30 as a pledge (one in two comes back) / leave the barley alone (14) |
| the captain's post | the captain | two captains, by night and by day (an hour, no pay) / pay the second's first year (40) / he is staying (18) |
| a bell, a hall for the sick, ten more for the watch | the richest in town, in words of their own (three of them, and anybody else) | noon and not dawn, an empty barn, ten by turns (2, 4 and 8 hours of his) / give what is missing (34, 38, 44) / it stays as it is (16 to 18) |
| a hand in marriage | the other's kin | tell them the worst (the holder hears of it) / a supper (14 and 2 hours) / give it up (14) |

Data: `data/pleas/pleas.json` `kinds.wish_<template>`, the second theme's words over them in `data/themes/prehistoric/pleas/pleas.json`.
A new template of the people lane's that somebody can stop needs a scene there: `test_wishes_live` WL2 plays each one there is, and
`test_plea_book` PB9 names one that has none.

Measured with nobody touching the town (`probe_wishes.gd`, six seeds, 90 days): the harvest 12 times, the field 10, the post 9, the
first on day 19 to 35. The bell, the hall, the ten and the hand were never stopped in those days: the richest thinks too well of the
three who ask, and nobody's sweetheart has kin. Their scenes are played by the test, not yet met in a world of their own accord.
