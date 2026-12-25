# Teachers and books for the skills that had none (spec P01, V122)

Path from the title: Title -> New Journey -> The Open World -> any discipline -> Belorgard.

| Step | Where | Input |
| --- | --- | --- |
| find one who teaches | a person of the town, wherever the day has them (the table below). Nothing announces them: no toast, no mark, no notice | E on them |
| ask | their talk, a row above the farewell, only while they can still teach him something | "Would you show me how you work the iron?" and the like |
| the card | what they say, how he stands with them, how far they can take him (and his own limit when that comes first), the level he will come out at, his purse; under the button the price and the hours | "Take the lesson", or "Pay with 4 bunches of herbs" |
| no | he is disliked (below -120 of regard), the watch wants him, he has had his lesson of them today, he has had two lessons today, two of them do not teach a stranger, he has not the coin | their own words; there is no button to press |
| a book | a stall's boards (one week in seven), a deep chest (one in eight), or the shelf of the Hartley house | bought or taken with the rest; at the shelf E to look, E again to read it there |
| reading it | the pack: choose it, "Read it"; or its quick key. Once each, not in a fight, not underground, and it asks an attribute | the page says all of that; "Read it through", two hours |

The healer's own card has the key as often as her talk: the row stands there too, beside her schools of magic.

## Who teaches what

Met by the test on foot and by the key, on one day with clear weather; the smith's hours are the forge's, the stall keepers
talk when the stall is closing (from four) or in the evening.

| Skill | Teacher (and who stands in) | To level | Price to a stranger | Hours | Asks | Met at |
| --- | --- | --- | --- | --- | --- | --- |
| Smithing | Mastersmith Orin Hartley | 90 | 35 + level | 2 | | the forge, 10:29 (21, 16) |
| Trade | Factor Maelis Pryor (Mistress Vela Ashcombe, 55) | 80 | 40 + level | 1.5 | | the market, 14:16 (-11, 9) |
| Charm | Marta Quillfeather, innkeeper | 65 | 30 + level, or 5 handfuls of wild berries | 1.5 | | the Flagon's lane, 14:19 (-16, 1) |
| Medicine | Matron Edyth Barrow (Sister Odile Vane, 45) | 75 | 35 + level, or 4 bunches of herbs | 2 | | the well, 14:22 (-17, 15) |
| Stewardship | Clerk Rowan Ash | 50 | 25 + level | 1.5 | | 14:34 (-5, 8) |
| Scouting | Warden Lyra Fenwick | 70 | 30 + level | 1.5 | | 14:40 (18, -7) |
| Tactics | Captain Torwald Reed (Sergeant Garren Pike, 45) | 70 | 40 + level | 1.5 | | his round, 14:46 (-10, -6) |
| Brawling | Sergeant Garren Pike | 60 | 30 + level | 1.5 | | his round, 14:55 (20, -21) |
| Leadership | Ser Aldric of Belorgard (Captain Torwald Reed, 55) | 75 | 45 + level | 1.5 | regard 40 | 15:06 (-15, 14) |
| Roguery | Broker Dain Holloway | 60 | 45 + level | 1.5 | regard 40 | the market closing, 16:13 (-14, -6) |
| Athletics | Caravaner Tessa Merrow | 55 | 25 + level | 1.5 | | 18:26 (12, -17) |
| Riding | Maud Harrow, Harrow's Stable | 70 | 35 + level | 1.5 | | the stable yard, 18:39 (18, 46) |
| **Engineering** | **nobody** | | | | | no builder or carpenter lives in the town; it is learned by building, at the homestead and on the walls |

Price by regard: x1.5 when they think ill of him, x1 to a stranger, x0.75 from 150, x0.5 from 300. The first of a row who is alive
**and in town** teaches: a war's levy takes smiths, merchants, brokers, caravaners and clerks away (RealmWatch), and their lessons
with them until they are home. In another town (with the country off) the holder of the same post teaches the same.

Weapons stay the drill-master's (`ValleySkillLessons`), the schools of magic the tutor's ([magic_tutors.md](magic_tutors.md)).

## The six books

| Book | Skill | Asks | Common price |
| --- | --- | --- | --- |
| The Post and the Sword | blade | Wits 2 | 70 |
| Sums for Honest Traders | trade | Wits 2 | 70 |
| The Lesser Herbal | medicine | Lore 2 | 75 |
| Rolls of a Well-Run Estate (also on the Hartley house's shelf) | stewardship | Lore 3 | 80 |
| Holding the Hill | tactics | Wits 3 | 90 |
| First Runes | elements | Lore 3 | 90 |

400 practice each, less than half an hour of doing the thing, once in a life. The book stays: sold, lent, left. One he cannot
learn from (his skill is at his limit) is not spent. `magic.lore_density` is not asked: these are not magic's. They lie beside
what was on the boards and in the chests before, by a draw of their own (`finds` in `sources.json`), so every stall and chest of an
older world holds what it held.

## The balance

One lesson gives at most 0.6 of an hour of doing the thing (`skill_trees/bots.json` `xp_per_hour`) and takes an hour and a half or
two: whoever does the thing for as long always learns more. One a day of one person, two a day in all, until dawn.
A path gives its main skill about two hours a day, so a lesson is 24 to 30 % of a day of that; the two best lessons of a day are
35 % of what the leanest path (the healer) learns in a day over all its skills. The brief's "an hour or two of doing" and "at most
a third of a day" cannot both hold; the third was kept.

A beginner (attributes 2, no focus, from level 0), lessons to a stranger:

| Skill | after a day: taught / doing it 2 h | after a week: taught / doing it 2 h a day | a week's coin |
| --- | --- | --- | --- |
| Smithing | 16 / 29 | 40 / 60 | 421 |
| Trade | 15 / 28 | 38 / 59 | 448 |
| Charm | 14 / 28 | 36 / 57 | 368 |
| Medicine | 14 / 28 | 36 / 57 | 403 |
| Stewardship | 12 / 25 | 33 / 52 | 318 |
| Scouting | 13 / 26 | 34 / 55 | 358 |
| Tactics | 15 / 28 | 38 / 59 | 448 |
| Brawling | 16 / 31 | 40 / 63 | 386 |
| Leadership | 13 / 26 | 34 / 55 | 463 |
| Roguery | 14 / 28 | 36 / 57 | 473 |
| Athletics | 12 / 25 | 33 / 52 | 318 |
| Riding | 14 / 28 | 36 / 57 | 403 |

Early levels are cheap for everybody (`novice_mult`): the first lesson is worth a dozen, one at level 25 about three. A lesson a day
costs about what a shift at the forge pays.

## Where it is

Rules `data/progression/skill_teachers.json`; words `data/themes/<theme>/progression/skill_teachers.json` (both themes);
`game/progression/skill_teachers.gd` (who, terms, price), `game/progression/skill_book.gd` (`lesson`, `lesson_would`, `check_book`,
`read_book`, the day's `taught`), `game/scenes/valley/sk/valley_teachers.gd` (the row, the card, purse and clock). Books:
`skill_trees/rules.json` `books`, `game/items/data/items.json` (`book`), `sources.json` (`finds`), `HomeVisits` (the shelf).

## Proof

Linux, headless, Godot 4.8-beta5, each `godot --headless --path game --script res://tests/<name>.gd`:

| Test | Result | What it plays |
| --- | --- | --- |
| `sk/test_sk_teachers` | 9 of 9 | the rules on the real data, no valley |
| `sk/test_sk_teachers_live` | 11 of 11 | from New Journey: all twelve people found on foot and asked by E, lessons, refusals, herbs for coin, a book bought at a stall and read from the pack, the shelf, F5 and F9 |

Helps, not played: the purse is filled, the hours waited out with the clock, the regard set, herbs put in the pack as gathered, the
mark of a charge put on the law's record, attributes and levels set where a check is about them. The levy that is away when seed 11 begins
(Orin Hartley, Harl Tenpenny, Vela Ashcombe) is sent home first, as peace does. Walking is the test's own step along the ground;
in the house he is set beside the shelf.

Planted faults, each tried and taken back. `SK_TEACH_FAULT` (`game/tests/sk/sk_teach_fault.gd`) sets or takes out an entry of
`skill_teachers.json` (`t:`), `sources.json` (`s:`) or the skill book's rules (`b:`); *code* = one line changed by hand.

| Fault | Red |
| --- | --- |
| `t:lessons.riding.who.0=["nobody",5]` | TR1 |
| *code*: `lesson_would` forgets his own limit | TR2 |
| `t:refuse_below=-1000` | TR3, TL3 |
| `t:per_day=9` | TR4, TL2 |
| `t:lessons.unarmed.xp=1400` | TR5 |
| *code*: a load forgets the day's teachers | TR6, TL10 |
| `b:books.estate_rolls.min=1` | TR7 |
| `s:chests.finds.from_tier=1` | TR8 |
| `t:lessons.medicine.who.1` taken out | TR9 |
| *code*: a line said before he asked | TL0 |
| `t:lessons.smithing.minutes=5` | TL1 |
| *code*: nobody asks whether the watch wants him | TL4 |
| `t:lessons.medicine.favour` taken out | TL5 |
| `t:lessons.scouting.who.0=["nobody",70]` | TL6 |
| `t:lessons.stewardship.who.0=["rowan_ash",90]` | TL7 |
| `s:keepers.market.finds.pct.*=0`; `b:books.drill_manual.minutes=5` | TL8 |
| `t:shelves={}` | TL9 |

`core/tests/test_data_packs`: 568 of 569; `cache.no_pack_still_hits_the_shipped_files` is red. The shipped caches' names hash all of
`data/themes/fantasy` and `data/magic`, both changed on the base after the last bake, and the words here change them again: a bake is due when the parts are joined
(`tools/ci/shipped_cache_check.sh --write`).

Not proved: a book out of a deep chest by the player's own hand (the table is); a lesson in another town; berries and wild herbs picked
for the purpose; the second theme on the screen (its words and their places are compared); a real charge by the watch; the look of
anything (no graphics card here). Not built: a teacher for engineering; unlearning a perk of these skills (only the drill-master's
weapon skills have it, `SkillBook.retrain`); rivals.

## Photo list (PC)

1. The forge by day, Orin's talk with the lesson's row, then his card for a stranger, 100 % and the largest text (four facts and three choices fit?).
2. The same card on the second asking that day (words, no button), and Marta's with "Pay with 5 handfuls of wild berries".
3. Matron Edyth's card at the well with both rows, the schools' and the healing.
4. Maud in the stable yard: her talk has eight rows and more now; does it scroll?
5. The market's boards in a week with a book; the pack with it chosen; its page.
6. The Hartley house, the shelf: the line of the first look, the prompt of the second, the page.
