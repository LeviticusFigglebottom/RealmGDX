# The tasks a player is given: who, where, what, why, and what leads from one step to the next

MQ, 31 December, for the lead's order of 17:50 ("thirty tasks from all sources ... a table first, then the cures"). There are 47 rows, because it was as easy to read every one of a kind as to choose. The guided first line is not here (QUESTS).

**Read on** batch 11, `fab4e31a8e` ("before"), and on `claude/cloud-mq-p4` ("after"), from the game's own output: `game/tests/errands/probe_tasks.gd` prints the board world by world, `test_quest_where` the goal lines in a standing valley, and the data for what is said in talk. "Before" is what stood on the goal line, on the notice and in the journal; what a person says in a talk was mostly good already.

**What counts as a cause:** somebody he has met names the next one, or a deed of his own leads there. A step fails when the next name simply appears.

## In one look
| Source | Tasks | Steps after the first | Without a cause before | after |
|---|---|---|---|---|
| Great lines and the town's short stories | 12 | 111 | **71** | 0 |
| Villages' matters | 7 | 34 | **22** | 0 |
| Townspeople's errands | 10 | 5 | 0 | 0 |
| Notices of the board (pleas) | 8 | | 0 in the talk; **8 of 8 notices** told the wrong thing or nothing | 0 |

The counts are made by a rule a machine can hold (`test_story_lines` SL5, `HamletBook.validate`), each with a planted fault. The rule sees whether somebody or a deed is named. Whether the reason is a good one, only a reader can say.

## The table
yes = it said so; no = it did not; part = a newcomer could not have used it.

| # | Task | Who | Where | What | Why | What was wrong before | Now |
|---|---|---|---|---|---|---|---|
| **Asked by townspeople in talk** | | | | | | | |
| 1 | The Count at the Granary | part | no | yes | no | First names only, no place; the journal kept the order and not the reason | "At the market: take Wendel's count to Rowan Ash, and decide what to say about the oats." The journal keeps what was said when it was asked |
| 2 | A Slate at the Flagon | part | no | yes | no | same; and the Flagon is named, where the sergeant is not | "On the rounds: get Garren Pike's slate at the Flagon settled. Ask him for the money, or pay it yourself." |
| 3 | Bread at the Shrine | part | no | yes | no | same | same cure |
| 4 | The Empty Post | part | no | part | no | The second step told a fact ("Garren sat up with his sick mother") | "tell Torwald Reed that Garren sits up with a sick mother, or cover for him" |
| 5 | The Sergeant's Whistle | part | no | yes | no | same as 1 | same cure |
| 6 | A Knife by the Road | part | no | yes | no | same | same cure |
| 7 | Fifty-Nine or Sixty | part | no | yes | no | same | same cure |
| 8 | Bitter Tea | part | no | yes | no | same | same cure |
| 9 | An Iron Rose | part | no | yes | no | same | same cure |
| 10 | A Letter for Ser Aldric | part | no | yes | no | same | same cure |
| **One person's own work** | | | | | | | |
| 11 | Two loads for the carters | yes | yes | yes | yes | Once he had the goods, the line still told him to buy them | then "You have what Rowan Ash asked for. Go and hand it over." |
| 12 | A word in the smith's ear | yes | yes | yes | yes | Once the word was given, the line still told him to give it | then "The word is given. Go back and tell Rowan Ash." |
| 13 | An apology, carried | yes | no | yes | yes | No place for Harl | the place first, as in 1 |
| **The town's own work** | | | | | | | |
| 14 | Iron for the forge, and six more of its kind | yes | no | part | yes | "Bring 3 bars of iron here to the board": the line said "here" wherever he stood, the mark went to a stall that had none, and in some worlds no stall ever had any | "Buy 3 bars of iron at a market stall, by day, for the town.", then "Hand in 3 bars of iron at the notice board, by the market cross." The mark goes to who sells it |
| **Notices of the board** | | | | | | | |
| 15 | A debt | part | no | no | part | A writ about somebody, dated "the 11th of Firstthaw"; nobody to go to | "Bela owes Cass 36 coppers, and Cass will have it, or the loom. ... Ask for Bela, at the mill, by day." |
| 16 | A feud | no | no | no | no | **The notice was blank** | "Bela says Cass moved the boundary stone. Cass says it moved by itself. ..." |
| 17 | Somebody missing | part | no | part | part | as 15 | who has been gone how long, who asks, where they stand |
| 18 | Late wagons | part | no | part | yes | as 15, with a date nobody can reckon by | same cure |
| 19 | A band on the road | part | no | part | yes | as 15 | same cure |
| 20 | Wolves | part | no | part | yes | as 15 | same cure |
| 21 | Something lost | part | **wrong** | part | part | "Bring word to the Crooked Lantern or the alderman's door": neither exists in the valley | same cure |
| 22 | The lease of the mill | part | no | part | part | as 15 | same cure |
| 15 to 22 | *in the journal* | | | | | "Recover what Leofric owes Delia. (Draidor; **simmer**: 10 days left)": a word of the builders', and days that never counted down | the notice's own words |
| 23 | Grain for another town | no | part | part | part | "No grain shall leave Belunford until the stores are full. Give it to the carters": it reads as forbidden, and the line said only "Give it to the carters" | "Grain for Belunford: buy grain at the market, and give it to the carters at the tithe granary, or to one on the road." |
| 24 | What the Stone Says (below) | yes | yes | yes | yes | sound | not touched |
| 25 | Any sword (the levy) | yes | yes | yes | yes | sound | not touched |
| **The villages** | | | | | | | |
| 26 | The barred granary | yes | yes | no | part | 3 steps without a cause. The lines told a state ("they have forty sacks of the black rye") | every line a deed; whoever speaks, or the thing found, names the next one |
| 27 | Nets in the grass | yes | yes | no | part | 3 | same |
| 28 | The saw that hangs | yes | yes | no | part | 2 | same |
| 29 | A load sent back | yes | yes | no | part | 5 | same |
| 30 | A hammer in the night | yes | yes | no | part | 3 | same |
| 31 | Eleven sheep too many | yes | yes | no | part | 2 | same |
| 32 | The cart without a driver | yes | yes | no | part | 4 | same |
| 33 | Small errands to a village (eight) | yes | yes | no | yes | "a letter from the Flagon is for Sib" | "give Sib the letter from the Flagon", with the way there and the hour |
| **The town's short stories** | | | | | | | |
| 34 | Twelve Beams | yes | yes | no | part | 9 of 9 steps without a cause on the line; the results were good | |
| 35 | One Short | yes | yes | no | part | 4 of 8 | |
| 36 | Nine to a File | yes | yes | no | part | 7 of 7 | |
| 37 | Two Halls, One Town | yes | yes | no | part | 3 of 7; and it told beforehand who was behind the quarrel | |
| 38 | In Answer to Yours | yes | yes | no | part | 4 of 7 | |
| **The great lines** | | | | | | | |
| 39 | What You Left Behind | yes | yes | no | **told too much** | 3 of 11. The journal said whose the debt was *before* he asked the only one who knows | |
| 40 | The War | yes | yes | no | part | 7 of 11 | |
| 41 | The Crown | yes | yes | no | part | 3 of 11; told of the boy in the cage before one sees him | |
| 42 | The Thing Below | yes | yes | no | part | 9 of 10 | |
| 43 | The Faith | yes | yes | no | **told too much** | 7 of 9. The night's watch was decided on the card the evening before: "You saw the cart" | both ways now say the same thing until dawn |
| 44 | The Guilds and the Knife | yes | yes | no | part | 7 of 11 | |
| 45 | The Wild | yes | yes | no | part | 8 of 10 | |

Rows 34 to 45, the cure they share: the card at the end of a talk used to say `"Look for Orin. At the forge, tomorrow."`, in the mouth of whoever had just spoken, even a man he had fought. It now says why first: *"Letters haven't stopped them. Hand might: that is who the king leaves such things to, at the granary."*, then who, where and when. The same sentence stands in the journal, and the goal line names the deed. Both themes.

## Played, not only read
`game/tests/errands/screen_errand.gd` is somebody who reads nothing but the screen; with `mouse=1` he does all his choosing by real mouse events through the window (he still walks and speaks to people by keys).
| Task | How | Ended | Clicks, missed |
|---|---|---|---|
| The Sergeant's Whistle | mouse | yes, at once | 3, 0 |
| A feud, from the board | mouse | yes, both heard and one supper | 2, 0 |
| One Short, from the board | mouse | yes, five steps | 5, 0 |
| A debt, from the board | keys | yes | |
| Any sword | keys | yes, he signs | |
| What the Stone Says | keys | **not played to its end**: he finds the asker and goes down, and the driver cannot walk the barrow | |
| Grain for another town | keys | **never got one** in that world in nine days | |

**The play found what the reading had not.** Before the smith he had four rows, none of which said "whistle" ("Pay what he owes for the buckle", "Say that the captain has sent for it"), and the smith began at once with an errand of his own. The player stood before the right man for four days. Now every row of the ten errands says what it is about, and nobody asks him a favour while he has come with somebody else's business (`test_errands` ER7, planted).

## Not cured, and whose
- **What a notice's title is about** ("Ruts in the Mud", "The Ledger") comes from the Chronicle's words and does not always fit the notice under it. MQ, with batch 12's stories.
- **The crowded talk menus, and questions about people he has never heard of,** are not in this table: they belong to no task, and the order of 17:50 does not give them to me.
- **Two cold readings of the stories' hand-overs** (343 in each theme, then the six worst stories again): about 60 faults, then 14, nearly all one sentence that was untrue on one of several ways to a step. All cured; the last 14 cures have been read by nobody but me.
- The second theme has been read and checked, **not played**.

---

# Every kind of quest, by the one standard (the lead, 31 December)

One row a kind. **yes / no / part**: seen in the running game (the screen player, or a test that prints what the player reads). **?**: not known, nobody has looked; it is not a "no". Whoever owns a kind fills its row and cures what is red. The words for scale, day and the rest are the fields of `PlayerQuestLog.TASK`, written with `set_task`; INTERFACE alone draws them. MQ's rows are as on `claude/cloud-mq-tasks`.

*Cause*: who wants it, what is wrong, why him, in one sentence. *Link*: every step comes out of the one before. *Notice*: only where nothing else tells him. *Scale*, *day*: in the record. *Told*: somebody tells him the end. *Seen*: the world shows it.

| Kind | Owner | Cause | Link | Notice | Scale | Day | Told | Seen | What is known, and how |
|---|---|---|---|---|---|---|---|---|---|
| A townsman's errand (10) | MQ | yes | yes | yes | yes | yes | yes | **no** | One played by mouse. Three days later somebody says what came of it; nothing in the town changes to look at |
| One person's own work (9) | MQ | yes | yes | yes | yes | yes | yes | **no** | As above |
| The town's own work (7 goods) | MQ | part | yes | yes | yes | yes | part | **no** | Played by keys. "The town" wants it, no person; the store is fuller, and nobody says so |
| A notice: debt, feud, somebody missing, wagons, band, wolves, lost thing, mill | MQ | yes | yes | yes | yes | yes | yes | ? | Debt by keys, feud by mouse. Told on the card and a week later; what stands there to be seen was not looked at in play |
| Grain for another town | MQ, W | yes | yes | ? | yes | yes | ? | ? | Read on the board only; the screen player got none in nine days |
| A village's matter (7) | MQ | yes | yes | yes | yes | yes | yes | yes | By keys in `test_hamlet_play`; the village looks different afterwards and keeps a thing of his |
| A small errand to a village (8) | MQ | yes | yes | yes | yes | yes | yes | **no** | By keys in `test_hamlet_board` |
| The town's short stories (5) | MQ | yes | yes | yes | yes | yes | yes | yes | *One Short* and *In Answer to Yours* by mouse |
| The great lines (7) | MQ | yes | yes | **cured** | yes | part | yes | yes | *War* and *Crown* from the screen alone, below. A day only where a step has a clock |
| Small into large (rule 6) | MQ | **cured** | yes | n/a | yes | n/a | yes | n/a | Six great lines come of 15 small matters he ended himself, the next morning, and whoever asks says so (`cloud-mq-large`). Played whole once, from a village's sheep to the Crown's end (`LARGE_LINE.md`) |
| The guided road | QUESTS | ? | ? | ? | ? | ? | ? | ? | |
| The word of the caller from his past; the master's work of the day | PR | ? | ? | ? | **no** | **no** | ? | ? | Neither stands in the journal, so neither has a record |
| A town rises for bread; works of the crown or a ruler | PR | yes | yes | yes | no | yes | yes | part | `pr/KINDS_PR.md`, played. The scale is theirs to write with `set_task` |
| The council's vote | PR | part | ? | yes | ? | yes | ? | ? | By data |
| A succession out of the Chronicle | PR, MQ | yes | **no** | yes | no | no | yes | part | It is news and leads him nowhere. The Crown (`LARGE_LINE.md`) is the line beside it, not the same thing |
| A wedding, a cradle, a burial; a log owed; service in a household | PR | yes | yes | n/a | no | yes | part | part | |
| The second month (4 matters) | PR, MQ | yes | yes | n/a | no | no | yes | yes | Each played to one ending |
| Work below | PR, DB | yes | yes | ? | yes | part | ? | ? | Taken and begun by keys; the driver cannot walk the barrow. "I'll go myself by noon" is not in the record yet |
| A lord; a lord settled another way; a place cleared; a place taken again; the errand of the Ledger | DB | part | yes | ? | no | no | yes | yes | `docs/cloud/db/TASKS_DB.md`, read off the running game; the Ledger is played by nobody yet. Red: who wants the lord gone is not said |
| Any sword, and the service after it | U | yes | ? | ? | yes | n/a | ? | ? | Signed by keys, not served |
| A rumour of a place; a rumour of trade | U | yes | yes | yes | no | no | yes | yes | "Why him" is open on purpose: it is told to whoever asks. Whoever told him asks after it when he comes back (`cloud-u-standard`). No task unless he keeps it |
| Who wants the realm's chair (a name at the wanted post) | U | yes | yes | yes | part | no | ? | ? | Told in the street since `cloud-u-news-p4`; from the post on it is Y's bounty |
| He has struck or killed somebody of a small place | U | yes | yes | yes | part | yes | yes | yes | "By tomorrow they know your name there." A line, no quest: nobody sets him an aim |
| He has killed on the road; nobody saw it; one of the dead one's house comes | U | yes | yes | yes | no | part | yes | yes | How soon the town knows is now what the game knows (`cloud-u-killing`) |
| Plots and murders at court | U | ? | ? | ? | ? | ? | ? | ? | Not played |
| A neighbour's envoy before a ruler | W | yes | yes | yes | yes | yes | yes | yes | Before: no row in the journal for one let wait. `test_war_small_matter` SM1, SM11 |
| A war brought to a ruler | W | yes | yes | yes | yes | yes | yes | yes | Before: "names no wrong", no row, the goal line spoke of a cart. Iron 20 to 63 and back to 9, three faces gone, one dead named. SM2 to SM11, `WAR_PLAYED.md` |
| The levy, seen from the town | W | yes | yes | yes | n/a | **no** | yes | yes | It is no task of his; who comes back is told by name |
| Walking beside a cart | W | yes | yes | yes | n/a | n/a | yes | part | Before: no goal while he walked, and the compass led elsewhere. Now line and compass are the cart's. Where beasts stopped one lately the carter says so and asks. WG4, RD2 |
| The den whose beasts stop the carts (new) | W | yes | yes | yes | yes | n/a | yes | yes | A lost cart lies by the road; emptied, the hold-ups by beasts really fall by 72 to 99 in a hundred. `test_w_road_den_live`, `CARTS_AND_DENS.md` |
| A loan at the counting house | W | yes | yes | yes | yes | yes | yes | part | Before: nothing in the journal but a machine's note (`bank_loan: {"branch_id"...}`), one word the day before. Paid, or somebody comes. WG1, WG2 |
| A piece ordered from the smith | W | yes | yes | yes | yes | n/a | part | yes | Before: only on his card. When it is ready the line says so; nobody comes to say it. WG3 |
| The thing he saves for | W | yes | yes | yes | yes | n/a | yes | yes | Before: on the map only. WW4, WW5 |
| A load carried for its price (the road post) | W | part | yes | n/a | **no** | **no** | yes | yes | A hint, not a task: the post names what to carry, the other town's card what it fetched. Left so on purpose |
| Falling on a cart | W | n/a | n/a | n/a | n/a | n/a | yes | yes | His own deed, no task: the cart lies stripped, a bounty, dearer goods |
| A siege he can answer; his own war by decree; service in the field | W | ? | ? | ? | ? | ? | ? | ? | Not played from the screen |
| A bounty on a villain | Y | yes | **cured** | part | **cured** | no | part | part | Taken up it stood nowhere and was never paid; now an aim, a reason, a price, and the watch pays (`cloud-y-villain-task`, in `cloud-mq-large`) |
| A villain who wants something of him | Y | yes | yes | yes | no | no | ? | part | A rumour in the journal, no task |
| The rising against a tyrant | Y | yes | part | yes | no | no | yes | part | No goal stands between the steps |
| A place's moment (73 kinds); a place he is told of; meetings on the road | Y | yes | yes | n/a | n/a | n/a | yes | yes | No tasks: they begin and end where they stand |
| A wish of one who lives there (31) | Y, PEOPLE | yes | yes | yes | yes | yes | yes | **no** | Written, not read by the game yet |
| A charge on his sheet (theft and the rest) | X | **cured** | n/a | yes | **cured** | n/a | yes | yes | Before: a bounty on the Crime page, and no word where it is settled or that it fades. Now: what they say he did, how much, which court, and in about how many days nobody asks. LT1, LT2. The watch that looks for him is what is to be seen |
| His word to the watch | X, SK | **cured** | yes | n/a | **cured** | **cured** | yes | yes | Before: "until tomorrow", said once by the guard. Now a day and an hour, and what a broken word costs. The same entry as the charge. LT3 |
| The hooded man's parcel | X | **cured** | yes | n/a | **cured** | n/a | yes | **no** | Before: one sentence of his, then nothing. Now to the well, then back to him after dark. Who fetches the parcel nobody sees. LT4 |
| Wares left with him | X | **cured** | yes | n/a | **cured** | **cured** | yes | yes | Before: one had to go and ask whether they were done. LT5 |
| A year on a guild's roll | X | **cured** | n/a | yes | **cured** | **cured** | yes | part | Before: told the morning after it was over. Now ten days ahead, with the hall and what the last day costs him. LT6 |
| A house or shop bought | X | n/a | n/a | n/a | n/a | n/a | yes | yes | Nobody sets it as a task; what it asks of him afterwards (upkeep, a shut door) is N's row |
| Beginning in an existing life: the matter somebody names to him | X | yes | yes | n/a | theirs | yes | yes | theirs | `cloud-x-own-life`. It is always a matter of yours, QUESTS', PR's or the board's: cause and day are said in the steward's own words, the rest is its owner's. What he turned down he hears the end of, once (being run now) |
| A hand, a house, the shop's upkeep | N | | | | | | | | on `claude/cloud-n-tasks`; N's rows follow |

## Two large ones, from the first word to nine days after
Played by `screen_errand.gd -- kind=line:war` (seed 11, old_empire) and `kind=line:crown` (seed 5, dark_age), `mouse=1`. **Begun by hand,** as if the asker had just spoken: from a new journey they come weeks in. Every step was found from the line under the sky; what stands here is where a newcomer would not have known what he does or why.

**The War** (muster, camp, march, the night before the battle; ended as *The Gate in the Night*)
1. **He held the line on the south road, slept on the field, and the story was over. Nobody said why.** In that world his own town had really fallen that night, and a story that the world ends was closed in the journal without a word. *Cured:* it is told to him on a card, with what happened (`test_story_engine` SE5c, planted).
2. The rumour then said that the town fell "after the bread ran out". It had not been besieged. *Cured:* a sentence that is true on all three ways to that end.
3. From the first day after, the line sends him to a village's cut nets while his town is held by the enemy. **Not cured:** his own great matter leaves no goal behind.

**The Crown** (the petition, the king's hand, the claimant's camp, the cage, the yard; ended as *The Iron Hand*)
1. **He drew on the king's hand twice, and next day Wendel said: "You stood with Gisla, didn't you? Very wise."** *Cured:* a sentence that does not say what he did.
2. He lost the fight at the cage at eight in the morning, and the next word he read was at half past six in the evening, after he had come to: that he is asked for in the yard, by the one he had just fought. **Not cured:** nobody says that she let him live, or why.
3. The end came with a second lost fight, in the yard. Whether a card told him of it is not in the log I kept.
4. In the nine days after, two of three talks with Wendel spoke of it. He spoke with nobody else, and did not go to look at the cage.
