# QA audit 17 (1 January 2027): does every quest tell plainly what he does, why, for whom, how big and by when, and does something show when an aim is done?

**Tree:** SK's `claude/cloud-sk-after` **662c16fbd1** with QA's drivers, branch `claude/cloud-qa-a17` (`game/tests/qa/pt17/qa_task.gd`). SK's tip has moved since; what was joined after 10:42 UTC is not in it. Linux, without a window: **no picture was looked at**, no sound, nothing on a graphics card.
**How:** New Journey by its buttons; he takes a quest from the board, in a talk or from whoever wakes him, then follows only the line under the sky and the mark, by keys and clicks, and speaks with the people one, three and eight days later. He sets the first evening's own line aside at once. HARNESS: the great lines (rows 17 to 20) are begun by hand, as they come weeks in.
**The game's errors in my 41 finished plays: none** (nine of them got no quest of the kind asked for, and some are repeats).

## My word
**Most quests are well told up to their last step. What fails is what comes after, and the size and the day.**
- **What, where and for whom: yes** in all but three of the 27 matters my player took himself (not: grain for another town, the town's iron, the ruler's morning).
- **How big and by when: the game knows it, and he is not shown it.** Over all plays (32 quests taken, repeats counted) the task's card came up **not once** for "begun" or "moved". Size and day stand in the journal only, behind J.
- **Done or lost: yes, always.** 30 of 30 endings had their card, repeats counted.
- **A consequence he can SEE: found in one case** (a battlefield after the War). My comparison goes by the names of things within 140 m; a thing without a name of its own it misses, so this is a question to the lanes and not a proof.

## 1. The ten worst, with the cause in the file
| | What he meets | Seen | Cause | Whose |
| --- | --- | --- | --- | --- |
| **1** | **The War ends by a house fire.** He holds the road, wins, sleeps on the field, and reads: "The Republic of Caelilwick is in Belorgard by morning." The town still belongs to its Empire, is not besieged, has its 1772 people; eight days later the same | world 11, 3 of 3 plays | `story_engine.gd:773`: "fallen" is `ruined != 0`, and `ruined` is the number of **burnt roofs not yet rebuilt** (SIM_CONTRACT). It stood at 9. Eleven lines listen for `town_fallen`; ten of them end by it. (That nine roofs burnt just then, or that the number was 0 only while he marched and another village was asked, I could not tell apart; either way nothing fell.) MQ's note of 1 January, "his own town had really fallen that night", rests on the same number | MQ |
| **2** | **Grain for another town cannot be followed.** No mark at any hour, the line names three places in one sentence; and when the days are over the card says **"Y80 M02 — Shortage failed in Elarthas"** | world 3, 2 of 2 | No mark: `quest_where.gd:57` gives the granary only while `roads_shut`; otherwise the far town is asked for, which is not walked. The words: `player_quest_log.gd`, `record_transition_for_subscribers`, puts the cause before the sentence for him, and the cause is the Chronicle's log line (`quest_director.gd:1904`) | W, MQ |
| **3** | **What came of his errand is never told.** He told the clerk about the oats. The clerk's word about it was due on day 3. He spoke with him on days 1, 3 and 8, on two of them twice: always "The carters' guild needs timber". Nobody was sent either | world 5, 2 of 2; the whistle's word came rightly (Garren has no work of his own) | `valley_errand_talk.gd:28` marks it as told when the talk opens; then `talk_menu.json` ranks "hook" 10 before "errand" 12, the line is laid by, and after two days it is old. So it goes with all that Rowan, Odile and Ser Aldric have to say afterwards, as long as they have work of their own: 6 of the 20 words, by reading. The knife's (14 coppers) would be paid without a word | MQ, PEOPLE |
| **4** | **The ruler is asked to look into his own answer.** He is the Empire; "the capital" has sent a wrong order; he walks to the officer and **bribes his own officer** with 45 coppers to lose it. And Gisla of Belordor, who wakes him in his house, is the same Gisla of Belordor who sits on the highroad with the order. Asked "Who is loyal?", they tell him "Dagna of Wilabrook will follow Hamon of Haliador, they say. It does no harm to be polite there." He is Hamon | ruler, world 3 | `own_life.json`, ruler's `fits` has story 68, and nothing asks whose realm the story is against; `story_engine.gd` `cast_line` does not know who has just come to him; `own_life_facts.gd:75` says the heir's sentence to the ruler too. Not changed on `cloud-x-morning` 3d7944f58a, by reading | X, MQ |
| **5** | **Three dusks in one afternoon.** "Three dusks we wait, and then a board goes up." He takes it at 15:54, searches the wood at 16:42, and the line says at once "It's the third dusk, and you haven't brought Hesk Marrow home." At 18:42 the board is up, the same day. The lost search reads "It's morning when Rowan finds you", and it is 16:42 | world 11, 2 of 2 | `count.json`, stage c6 has the hours "dusk" and no day; the losing end of c4 "in" spends no time | MQ |
| **6** | **Size and day are not shown when he takes it.** The errands of the townspeople run eight days: Garren does not say so, and no card does | all | `living_valley.gd` `_tell_task_news`: whoever has a page open when he takes it "has been told", and every quest is taken with a page open. What he was not told are the two things the card was made for | INTERFACE |
| **7** | **The first answer in the first talk is the lie that ends it.** The nets of Gwynilmar: he asks Godric, and row 1 is "It was Caelebrook. I saw them on the water. (35 coppers)"; row 2 is "I have some questions". Row 1 sets one village against the other, and the matter is over after one sentence | world 11, 2 of 2 | `hamlets/matters.json`, cut_nets, "blame" asks only for "cut", which that same talk gives; the other three ways ask for "owned". Reworded on `cloud-mq-large`, the condition is the same there | MQ |
| **8** | **The town asks for what it has.** "The forge has iron enough for now, and wants more laid by." For 4 bars he pays 28 and gets 32. The same is the first matter of the merchant and of the craftsman, and the craftsman hears before it: "The town's short, and it's put a price up." | worlds 3 and 11, 4 of 4 | `town_work.json`, "steady" is posted like "short"; `own_life.json`, craft, `leads.shortage` is said whatever the count is | MQ, X |
| **9** | **The first words have no subject.** Beggar and ruler: "Something's up in the square. ... **It** is nailed over the plate of the column, for all to read. Those who can read have gone quiet. Ask Goodman Tull." What is nailed there, nobody says. The notice's own title and its sentence ("asked the capital to let us off the stone") are left out | 2 lives | `own_life_matter.gd:30` takes the notice's "offer" and neither its title nor `lead.notice.matter` | X |
| **10** | **The journal begins with a lie: "Done: 1".** It is "A Bed for the Night". The noble, the guard, the beggar and whoever goes his own way have it, at the first minute, and never slept | all 33 journals I read | `orientation_line.gd:891` `_close_bed` completes it, also when it is only "no longer what he is after" | QUESTS |

**Before the next build goes out, in my judgement: 1 and 2 (the card's words); they are small.**

## 2. The table
Grades: 5 nothing to wish for, 4 good, 3 understood but something is missing, 2 he is misled or left alone, 1 broken. "Size, day": in the journal's record. Every row has a card at its end if it ended. "After" is what he was told or could see within eight days.

| # | Source | First words | Mark | Size, day | The word at the end | After | Grade |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Talk: the sergeant's whistle | "I left my whistle with Orin. He mended my buckle and I was short, so he keeps it." | yes | yes, 8 days | "You paid for the sergeant's buckle and got his whistle back." | told on day 3, and 18 coppers | **5** |
| 2 | Talk: Wendel's count | "This is my count for the clerk. ... you know nothing about the oats." | yes | yes, 8 | "You told the clerk to ask about the oats." | nothing (point 3) | 3 |
| 3 | A giver's own work: timber for the carters | "The carters' guild needs timber, and I'd sooner it wasn't said out loud." | yes | yes, 5 | "Two. I count two. The guild thanks you, which it does in copper." | nothing; in the same breath he asks for the next thing | 3 |
| 4 | A giver's own work: the sleepless child | "Would you carry a word to Matron Edyth for me?" | yes | yes, 4 | "An hour is a great deal. Take this, it is from the box" | nothing; the journal still says "Tell Matron Edyth" when he has | 4 |
| 5 | Board, the town: iron | "The forge has iron enough for now, and wants more laid by." | yes, by day | yes, 8 | "The clerk weighs the iron in one hand, nods, and pays" | nothing | 2 |
| 6 | Board, a shortage: bread for Elarthas | "Elarthas is running out of grain, and asks whoever has any to spare." | **no** | yes, 6 | "Y80 M02 — Shortage failed in Elarthas" | nothing | **1** |
| 7 | Board: a debt | "Yvain owes Hilda 29 coppers, and Hilda will have it, or the loom." | yes | yes, 9 | "You took the loom from Yvain. Hilda calls it settled." | nothing met. He need not hear Hilda; "For Yvain" is written under it, and it is Hilda who wants it | 3 |
| 8 | Board: a feud | "Bram says Delia moved the boundary stone. Delia says it moved by itself." | yes | yes, 4 | "They split the strip." | nothing met | 4 |
| 9 | Board: somebody missing | "Njal has not been home for three nights." | yes | yes, 1 | "You brought Njal home to Ansel, against Njal's will." | nothing met | 4 |
| 10 | Board: late wagons | "Two wagons of grain, from Corigard, are four days late." | yes | yes, 5 | "You got the wagons from Corigard moving again." | nothing met | 4 |
| 11 | Board: a keepsake | "Lost: a tin ring. It was Njal's mother's." | yes | yes, 11 | "You brought Njal what was lost." | nothing met. 18 coppers out, 20 back, and 6 for the bridge's toll on the way: honesty costs him 4 | 3 |
| 12 | A village's matter: the nets | "Cut, not torn. Everybody in Gwynilmar knows who did it, and everybody knows somebody different." | yes, 616 m | yes, 16 | "Gwynilmar set spears against Caelebrook, on a stranger's word." | not gone back to the village | 2 (point 7) |
| 13 | A village's matter: the barred granary | "They've barred their granary, and nobody says why." | yes | yes, 16 | not ended in my time; every step came out of the one before, over two villages | | 4 |
| 14 | Work below: the stone | "I have stood at the end of Hollowbone three times, and there is writing there. I never learned." | yes | yes; no day, and it says so on the board | not ended: my driver cannot walk the barrow | | 4, as far as played |
| 15 | The town's story: One Short | "Three dusks we wait, and then a board goes up." | yes | yes, 3 | "The Third Time, Rather Slowly: It goes in quite easily." | nothing met | 2 (point 5) |
| 16 | The town's story: In Answer to Yours | see point 9; then "That's mine. I wrote to them. Seven years ago." | yes | yes, 3 | "counts to forty in the wet grass, aloud ... 'Nobody ever sends the right number.'" | nothing met | **4**, the best of the day but for its first words |
| 17 | Great line: the War | "Levy's called. ... which makes it our business." | yes | size yes, no day | false (point 1) | a battlefield stands there; his line sends him to a village's nets | **1** |
| 18 | Great line: the Crown | "Riders from the Free City of Quenorgard took the terrace flocks again." | yes | size yes, no day | "The Iron Hand: Gisla of Bramigard governs." | nothing met. Beaten in the yard he reads "You broke off. It will be told against you." (`stories.json`, `fight.lost`) | 3 |
| 19 | Great line: the Guilds and the Knife | "Don't shout. If you shout, the watch comes" | yes | size yes, no day | left by my driver: no word on it | "locked you up": he stands free at the fountain, and the line sends him across the town to talk himself out of the lock-up | 2 |
| 20 | Great line: What You Left Behind | "There's someone at the back table asking for you. Not for you. For the other name." | yes | size yes, no day | "Paid in full: The coin goes, and with it the last thread to the old life." | not met | **4** |
| 21 | Life: the noble | his purse, his house, his mare; then the debt (row 7) | yes | yes | as 7 | nobody of his house says a word about it | 4 |
| 22 | Life: the beggar | point 9; "You've 10 coppers. I counted while you slept." | yes | yes | as 16 | as 16 | 3 |
| 23 | Life: the guard | "Torwald Reed has the day's work for you." | yes | no record: it is no entry | not ended: my driver did not take "The Flagon, the jetty and the mill are as they should be" for the report. A person would | his captain greets him six times with "I need somebody"; **row 1 is that other matter, and the report he was sent for is row 2** | 3 |
| 24 | Life: the ruler | point 4 | yes | yes | "In the River: There is no third day." | nothing | **1** |
| 25 | Life: the merchant | "The town wants something and is paying for it."; then point 8 | by day | yes | as 5; 44 out, 46 back, for a man with 1800 | nothing | 2 |
| 26 | Life: the craftsman | "The town's short, and it's put a price up."; then point 8 | by day | yes | as 5 | nothing | 2 |
| 27 | Life: the priest | "There's a family that's afraid of a knock, mother." | yes | yes | as 7 | nothing | **4** |
| 28 | Guild: an order on the hall's board* | "There are more hands held out at the door than I have bread to put in them. Grain, if you can." | not looked at | 7 days | paid 42 | "A promise is remembered, kept or not." | 4 |
| 29 | Court: the bench* | "Hear Harl Tenpenny: selling short weight to Marta Quillfeather" | not looked at | the hour it costs | "to the stocks for 24 hours" | **seen:** he kneels on the green; cried on the board; his people think worse of the judge | **5** |
| 30 | War: any sword, and the service* | the serjeant, for which realm, against whom, until which day | not looked at | yes | paid on the drumhead, made file-leader | the realm thinks better of him | 4 |
| 31 | House: the day's work in a household* | he asks for the day's work and hears: "Goodman Tull asked the capital to let us off the stone" | yes | no | not reached: **test_household_service HS02 is red on this tree**, and then stops on an error of its own | as row 23 | 2 |
| 32 | The lord of a delve** | a rumour tells his weakness; who wants him gone nobody says | | size yes, no day | spoken of in the next town | he is gone | 3 |

\* read from the lane's own test, run by me on this tree (`test_guild_live`, `test_w_court_live`, `test_enlist_journey` SERVE, `test_household_service`), not played by my driver. \** DB's `db/TASKS_DB.md`; not replayed. **Rumours, killings, the quarrel and the siege:** U's `u/TASKS_U.md`, taken as it stands, not judged by me.

## 3. Smaller
| What | Seen | Whose |
| --- | --- | --- |
| "ask Godric who cuts the nets, **after seven in the morning**" stands on the line from 18:00. He came at 19:54 and Godric spoke with him; the other village at 19:00 the same. Who believes the line waits a night for nothing | worlds 3 and 11 | MQ |
| The journal keeps the first aim when the line has gone on: "Buy two loads of timber" and "Tell Matron Edyth ..." after both are done | rows 3, 4 | MQ |
| "For Yvain", "For Goodman Tull": under a quest stands the one he is to ask, not the one who wants it. Right for most, wrong for the debt (`valley_quest_board.gd` `_journal_words`, the first of `first`) | row 7 | MQ |
| In the great lines no day is named and nothing says that time does not count (`due` -1 is the same silence as "nobody thought of it") | rows 17 to 20 | INTERFACE, MQ |
| "The treasury of the Empire of Bramenven stands at 29." 29 what? Said twice in one morning | row 24 | X |
| "Your horse has stood out in it for hours": still said to whoever has none. WE's cure (`cloud-we-has`) was not in this tree | nearly every play | known |

**X has rewritten the first morning since** (`cloud-x-morning`, 12:43 UTC): who wakes him now says who he is, and the late caravan is gone. The words of rows 21 to 27 are from before it; points 4, 8 and 9 stand there still, by reading.

## 4. What is right, and should stay
- **The petition and the whistle are the measure:** who, what, why, by when, two honest ways, and somebody who remembers.
- **The judge's bench** is the one matter with everything: it costs an hour, a man kneels on the green, the board cries it, his kin resent it.
- **The line under the sky** told him where to go and to whom at every step I played but the grain's.

## 5. Not done, and my driver's own faults
- Ended by nobody of mine: work below, the barred granary (1.2 km between its villages), the Guilds, the guard's round. Not met on the board in nine days: a band on the road, Twelve Beams. Not taken: the small errand to a village (it runs now).
- He takes the row that shares most words with the aim, and the first if several do. So the loom was taken three times, and the lie at Gwynilmar. That is what somebody does who reads quickly; it says nothing about the other ways.
- Mended on the way, and not the game's: he did not know the new trade window, nor "hook:ask"; waiting for the hour tired him out, so that he once gave up as it struck (`screen_errand.gd`, on my branch only).
- The people of the board's notices come back after seven days with a word (MQ's `test_pleas_play`). I did not meet them: "nothing met" is not "nothing there".

## 6. Later the same day: what was mended, and the rest of the runs
**X's `cloud-x-morning` 69b3bcfe9d, played on `claude/cloud-qa-a17x`** (world 3, old_empire; ruler, noble, craftsman, guard, beggar; the matters themselves not replayed to their ends):
- **Points 4 and 9 are cured.** The ruler is not asked about his own answer: the villages have written, for a barred granary. Who wakes him says who he is ("Gisla, my liege, of your own court"). To "Who is loyal?": "Dagna of Wilabrook comes after you, and can wait, they say." The treasury stands at 29 **crowns**. The petition begins with what it is: "Goodman Tull asked the capital to let us off the stone, and the answer is to bring it in by the third day."
- **Point 8, the craftsman's half: cured.** "The town's laying things by, and pays whoever brings them."
- **New there, small:** the craftsman hears one sentence twice running: "The forge has iron enough for now, and wants more laid by. The forge has iron enough for now, and wants more laid by. Bring 2 bars ..."
- **The morning in three turns reads well:** money, then house and horse, then the one matter, each in two or three sentences.

**The barred granary** (row 13), once more, longer: five steps over two villages and back, each out of the one before; it stood before its last answer when my clock ran out. **The Guilds** (row 19): "Sit it out. Days in the straw." does nothing he can see: the same card stays open, the clock stands still; the three days go by only elsewhere. Not met in nine days each: a band on the road (worlds 1, 3, 5), Twelve Beams (worlds 1, 3), the small errand to a village (world 11).
