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
