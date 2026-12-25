# Magic, part tutors: a school from a person, a book, or as a story's pay (spec G124)

Path from the title: Title -> New Journey -> The Open World -> any discipline -> Belorgard.

| Step | Where | Input |
| --- | --- | --- |
| who teaches, and where the day has them | the writing table's card, "Who teaches the schools" (about x -19, z 15) | E |
| a lesson (in her talk, or on her healer's card when that has the key): cold (Elements 3), earth (Mysteries 3) | Matron Edyth Barrow, wherever she is: the well's bench 10:00 to 14:00, her door in the north-west lane 16:00 to 21:30 | E on her, "Would you teach me one of the schools?", "Learn ..." |
| the price | by her regard: 40 and 50 coppers to a stranger, x1.5 when she thinks ill of him, x0.75 and x0.5 as it warms | the card's line |
| no | below -120 of regard, while the watch wants him, on a day his hand did rot; earth below 60 | the card says why, in her words |
| a favour | six bunches of herbs in the pack (glade, wood's edge): +80 regard and one lesson owed, once in three days | "Hand over 6 bunches of herbs" |
| when she is dead | Sister Odile Vane teaches; when both are, nobody | the same |
| a tome | the market stall's wares (about one week in eight), a deep chest, grave goods in a barrow or crypt hoard | bought, or taken with the rest |
| reading it | the pack: choose it, "Read it"; or its quick key | I, the button; the page says what it teaches and asks; "Read it through" |
| a story's pay | The Guilds and the Knife, the guild master's offer on the realm hall's steps (third meeting) | "Keep the coin. That book on the pledge shelf." beside "Take the coin." |

Three tomes: *Borrowed Stone* (earth, Mysteries 1, three hours), *The Patient Trap* (the sigil, practice 3, two hours; the
table asks 6), *The Kept Door* (the mantle, practice 4, three hours; the table asks 10). **The book stays** when read: it is sold, dropped, put in a
chest or read by another person; what is spent is the hours. One out of a grave is another's: it reads as well, and an honest
stall will not have it (as with all grave goods). Not in a fight, not underground.

Rules: `data/magic/walked.json` `tutor`, `tomes`; words `data/themes/fantasy/magic/walked.json` `tutor`, `tome`; things
`game/items/data/items.json`; where they lie `game/items/data/sources.json`. Any story may pay with one: the effect
`{"do": "item", "thing": "tome_mantle"}`.

## P05: the pace knobs

`player.skill_rate` reached the skill trees already, but a landed blow carried it twice (the weapon model's XP and the
book's rate): once now. `player.perk_pace` reached only the older weapon model: `SkillBook.tier_step` follows it now (a
tier each 13 levels at 0.5, 25 at 1, 50 at 2, where the last tiers lie past what can be learned). A choice made stays made.

Found on the way: the pack's page had no body behind it in the walked valley (`gear_host` went to the roadside cards only),
so eating from the pack fed nobody and nothing could be laid down from it. `living_valley.gd` hands it over now.

The war's sergeant and one meeting of The Crown stood 0.7 m from the smith's rack in the training yard, and the rack always
won E: the lead could be neither taken nor refused, and no later story came, the guilds' among them. The yard's anchor in
`data/stories/stories.json` stands now where the stories' own lane has put it since (40.5, 21.5).

Half an hour spent (a spell written, Rot learned) moved the sky and not the Chronicle: `ValleyLawLife.pass_minutes` counted
from the last whole hour each time. The watch and the town could stand hours behind the light. It takes the one way time is
passed now (`ValleyOrientation.pass_minutes`), as another lane had already written it.

The second theme (`data/themes/prehistoric/magic/walked.json`) lacked the words of the tutor and the tomes, and those of
the river's ice, the bars and the marks too. It has them all; `test_sk_magic_words` compares the two files.

## Proof

Linux, headless, Godot 4.8-beta5, each `godot --headless --path game --script res://tests/<name>.gd`:

| Test | Result | What it plays |
| --- | --- | --- |
| `sk/test_sk_magic_tutor` | 19 of 19 | from New Journey: the table's card, the lesson, prices and refusals, the favour, a grave's tome, reading, quick save and load, the second teacher, the guilds' story to its book, and a tome bought, put on a quick key, read, laid down, taken up and sold at the market |
| `sk/test_sk_pace` | 4 of 4 | the pace knobs, by the road a journey takes (no valley is built) |
| `sk/test_sk_magic_words` | 3 of 3 | the second theme has every word, with the same places to fill |

Red here and on `claude/cloud-sk-magic-next` 0f58f26be alike, so not of this part: `sk/test_sk_magic_saves` MS5 (no prompt at
the barrow's door after two loads), `saves/test_health_and_minute` HM2, `test_n_needs_e2e` NE07 (a room at the Flagon), and in
`data_tools_ci.sh` (97 of 99) `signal_fit check` and `mod_lint tests`.

Helps, not played: practice, coin and the six herbs are given; the tutor's regard is set; the barrow's dead are struck down
from the test; the hours and weeks are waited out with the clock. Walking is the test's own step along the ground, cards and
the pack are pressed by their buttons.

Planted faults, each tried and taken back. `SK_MAGIC_FAULT` takes a rule out of `data/magic/walked.json`:

| Fault | Red |
| --- | --- |
| `schools.cold.at="table"` | MT0, MT1 |
| `tutor.refuse_below=-1000` | MT2a |
| the old `pass_minutes` | MT2c (0 minutes of 120) |
| `schools.cold.minutes=5` | MT2b |
| `tutor.favour.gives=0`; `schools.earth.regard` taken out | MT3, MT6; MT3 |
| no tomes in `sources.json` | MT4a, MT4b, MT9a |
| `tomes.tome_earth.level=0` | MT5a |
| the pack without the body behind it (`gear_host`) | MT5a, MT5b, MT9c |
| a stall that pays nothing | MT5c, MT9d |
| `tutor.people` the other way round | MT7 |
| `tomes.tome_mantle` taken out; its `level=9` | MT8; MT8b |
| `tomes.tome_sigil.level=9` | MT9b |
| `SK_PACE_FAULT=1` | SP2, SP4 |

Not proved: a tome out of a deep chest or a barrow by a fight of the player's own (the tables and the drop are, the fight is
not); a lesson with the watch after him (the rule is, no crime is played); the second theme on the screen; the look of
anything (no graphics card here).

## Photo list (PC)

1. Noon, the well: Edyth on the bench, the talk's rows with the lesson's; then her card for a stranger, 100 % and the largest text.
2. The same card with regard at -400 (every line shut) and at 400.
3. The writing table's card with four facts: does the fourth fit?
4. The pack with *Borrowed Stone* chosen ("Read it"), its page, and the book lying on the ground after "Drop".
5. The realm hall's steps: the guild master's card with five choices.
