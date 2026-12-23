# QA audit 6 (2026-12-23, from 16:00 UTC): the next playtest before the owner gets it

**Tree:** `claude/pc-playtest3` b39e1a4d5, seed 1 (the seed New Journey offers), A Guided Beginning unless said. Drivers and the red test: `claude/cloud-qa-pl3` bb2df04fa, `game/tests/qa/pt6/`. About 20 runs by keys; no script error in any of them. Three runs were killed for lack of memory and played again.
**Pictures:** `look6/`, software renderer, **NOT GPU-verified**: shapes, stance, places and words only; never colour or light (the red and blue grass is this renderer's).
**First and second page.** From section 2 on, what follows the yard was played on the newer tip 85539dd18; the mended morning (section 6) on `prod-ui-first-morning` 2077447b6; the other worlds on next5 c779857d4.

## The frozen playtest, 5ab9c11bf: YES or NO?
**YES, on one condition: the bare hands after the yard are mended, or named in the notes. With neither, NO.**
Everything else the owner and the lead asked for is in it, and I found nothing that loses a journey, sticks for good or crashes: 16 runs, 0 script errors.
| Asked | On 5ab9c11bf |
| --- | --- |
| The morning above all | **yes.** Board at once, "It opens at half past seven", then a kept stall; `test_q6_morning_errand` green |
| The yard | **yes.** All its lessons done in an hour, none searched for |
| The curtain and the lamps | **yes by picture:** no window burns at three in the afternoon any more (`look6/arrival_frozen.jpg`). The curtain's own words I did not see again |
| The map | **yes, A-** (`look6/map.jpg`) |
| The stance after a blow, no foe near | ready 6 to 7 s, sword and shield put away after 8 to 9 s |
| The guard | up only while he holds the button |
| Saves | the morning at the board and the middle of a bout, each by F5/F9 and by title and Continue: nothing lost. A journey of the published build opens and saves |
| **The day after the yard** | **no.** Below |

**The condition.** The yard's last lesson lends him a staff. Aldric takes it back, and the pupil's hand is empty; his own sword is in the pack and nobody says so. The next goal is three outlaws. My player, who only does what the goal says, never beat them on this build: **down three times, 148 coppers became 28, and it was two in the morning of the third day.** On the two trees before it he won once with 33 health left, and once after a defeat.
What it costs, from the same spot with 100 health, the same careful player:
| | Seconds | Health left |
| --- | --- | --- |
| His own sword, three fights | 47, 58, 40 | 38, 58, 90 |
| Bare hands, three fights | 101, 96, 150 and one outlaw still standing | 5, 9, 1 |

- **The cure:** `game/items/valley_gear.gd` `return_loans`: when what he holds is the loan, his own weapon goes back in his hand. Red test `test_q6_lent_arms.gd`, QL2.
- **Or the notes:** "After Ser Aldric's last lesson your hands are empty: press 1 to take up your sword." (Tried: 1 and Q both do it.)
- A real player may see the words "Bare hands" in the corner and help himself. Mine did not look, and nothing else tells him.

## Verdict of the first page
**One thing I would not let the owner meet: the bare hands (1a below). Nothing else met so far stops this build. The owner's first complaint of this morning is answered: he now stands like a man, and the compass knows where he is going.** What is left is no longer the first minute but the first morning: the goal sends the newcomer to shut stalls for the better part of an hour, and **after Ser Aldric's last lesson he goes to three outlaws, and into the barrow, with bare hands.**

## 1. The owner's five points, as he would meet them
| Point | Now | What I saw |
| --- | --- | --- |
| The goal on the compass | **yes, B+** | From the first frame a gilt banner over the Flagon, "45 paces"; at the edge with an arrow when he turns away. It stands exactly over the right roof |
| The map | **yes, A-** | A drawn sheet at last: river, roads, woods, fields, every house of the town, the Flagon with its mug, the smithy, the market cross, his own red arrow, the gilt banner of his goal, a scale and a legend. From D this morning (`look6/map.jpg`). Small: the banner is named "Down the Meadow Road", which no newcomer connects with the Flagon beside it; "2,951 souls" for some twenty houses |
| Standing | **yes, B+** | Weight on one leg, arms hanging, sword at the hip, shield on the back by its strap (`look6/at_ease.jpg`) |
| What hangs on the body | **yes, B+** | Both lie against the body from all four sides; also at a walk and at a run (`moving_and_drawn.jpg`) |
| The shield down until he raises it | **yes, B+** | Arms away at peace in every picture, nothing in his view in first person (`through_his_eyes.jpg`). Measured with no foe near: after one blow, or a guard let go, he stands ready with the shield at shoulder height for 6 to 7 s and has everything put away after 8 to 9 s; the guard itself was never up without the button. Beside Ser Aldric, after a spar, at once (`drawn_and_guard.jpg`). If the owner still finds it long, the 6 s are what to shorten |

## 2. The first day, by who does only what the goal says and goes only where the compass points
Three plays, the same faults each time.
| When | What happens | |
| --- | --- | --- |
| 15:00 | The curtain says **"The road ends at dusk, at a village with its lamps already lit"**; it rises on a bright afternoon, and the card beside him says "with the afternoon half gone" | Cured on next5; this build still has it |
| 15:00 to 16:15 | To the door, in, Marta. Clear, each step done by the one key it names | good |
| **16:15 to 18:00** | The goal is "Rest the night", and **nothing on the screen says that beds are let from dusk**. Only Marta says so, and only if he asks her. The card says "Ask Marta for the room": he asks and is refused. An hour and three quarters to fill | **2** |
| **07:00 to 07:55** | Marta wakes him: "Buy at the market". The banner stands over **a shuttered stall** ("Its keeper opens it at half past seven"), then over **one without a keeper** ("come back when someone stands behind the counter"), three to five times. He has his grain at 07:55, 07:55 and 08:03 | **1** |
| 08:00 to 08:50 | Aldric's yard. Guard and parry are good lessons, his words are the best of the day. **The heavy blow is taught as "(Mouse 5)"**, a button most mice do not have. Holding the left button does it too, and nobody says so | **3** |
| **09:03** | **The last lesson is the staff. Aldric takes his staff back, and the pupil stands there with bare hands,** his own sword in the pack, no word said; the HUD's corner says "Bare hands". The next goal is three outlaws. My player, who does what the goal says, fought them **with his fists**: 84 s, 36 blows, 100 to 33 health | **1a** |
| 09:03 to 11:37 | The crag, Maud, Bramble (she is his for the asking, the crag being clear), the barrow's mouth: each found by the banner alone, no step stuck. **The whole guided road, title to barrow, by goal and compass: yes, B** | good |
| 11:37 | He arrives at the barrow with 33 health, the same as an hour before, and nothing on the way says so or sends him to the healer or his bread. As he goes in, **three notices at once,** one of them sixty words long | 5 |
| 08:00 to 09:00 | For the four lessons on the straw men the banner and the card's hint still say "Go to Ser Aldric and **spar with him** (E)" | 4 |

## 3. Everybody he stops before
**Yes: 20 of 20 people answered** (three walks; most of them before Marta's welcome), nearly all within a tenth of a second and in words of their own. The cure of this morning holds. It is quiet too: in the first 80 minutes one or two notices. (V198 only half looked at: on one walk the forge and "Ask Bram Ironheel to join you" came up a minute apart, because he had stopped before Bram.)
**What he hears, though:**
- **He has two old teachers, one out of doors and one in the Flagon.** Edyth in the farmlands: "Look who the road brought back. I taught you your trade once." Odile at the Flagon: "I still remember teaching you your letters." The valley and the inn seem to choose his one acquaintance each for itself (`journey_start.gd` "mentor", `opening_director.gd` 457). And the card has just called him a stranger. (X, Z)
- **Every one of them can be courted at first sight:** "Court Orin", "Court Garren", "Court Edyth", beside Charm, Bribe and Threaten, in the first minute of the acquaintance: ten or eleven things to say to somebody who has said good day. (X, SK)
- Torwald still offers **"Bread for Fenarfell"**, which cannot be done. (known; MQ)

## 4. Saving: nothing lost
| Moment | F5, F9 | Title, Continue |
| --- | --- | --- |
| The first minute, sword just drawn | all kept (he has put the sword away: right) | all kept |
| Grain bought, through his own eyes | **looks over his own shoulder again** (known, V189) | all else kept |
| Inside the Flagon | saved in there | he stands at the door outside, the step kept |
| The morning after, at the notice board | all kept | all kept |
| In the bout with Ser Aldric | all kept | all kept |
| Beaten down at the crag | he gets up again with 31 health, purse and pack untouched | not played |

**A journey of the published playtest (34a68b2fa), made in that very build,** with grain bought and the Flagon entered: opens by Continue in this one at the same place, minute, purse, pack and quest; saves; opens again. **Yes.**

## 5. An evening with what is new, by one who is told nothing (seed 1)
Three days in The Open World and two in "A Land at War": he tries every word the HUD shows him, asks everybody for rumours and how things are.
| | Does he find it? |
| --- | --- |
| **A quarrel in town** | **Yes, B+.** On day two four people name it by themselves ("Half the town's for Torwald and half for Maelis. The watch's pay, if you're asking"), and on day three the paper is in his way: "Put in a word with Torwald and Maelis" |
| **A bond** | **Yes.** Four people to ride with him by their own words on the HUD, and courting, too early (above) |
| **A house** | **Yes, by walking past it:** "For sale: Eastgate Cottage, 200 coppers". Nobody in town speaks of it |
| **A war side** | **No.** In "A Land at War" about 28 talks, the board and the hall: **not one sentence names the war.** U has the cure on `cloud-u-next`; it is not in this build |
| **A siege** | **No,** in neither |

## 6. The same morning on the mended branch
| | `prod-ui-first-morning` 2077447b6 |
| --- | --- |
| The evening | **yes.** "Marta lets her rooms from dusk, at six. Look about the town, or pass the time till then (N)." |
| The errand | **yes.** Board first (07:09), then "Buy at the market. It opens at half past seven", then a stall that is kept. No shut stall in his way; red test green, QE1 to QE3 |
| The yard | **yes.** All its lessons done in 71 minutes, none searched for; the heavy blow taught as the button held |
| **The bare hands** | **no, not in it yet.** Fists at the crag again, and this time he was **beaten down**; the crag took him from 09:29 to 14:02 and half his purse (about 74 coppers). QL2 red |

## 7. A second and a third world, on next5 c779857d4 (two evenings and days by the same player, seed 1)
**They differ now.** Of about 110 sentences heard, prices and buttons left out:
| | shared with The Old Empire |
| --- | --- |
| The Old Empire played again (the control) | 95 |
| Dark Age | 54 |
| Frontier Colonies | 60 |

People say where they live: "The Chiefdom of Selarbrook is kin, mostly"; "Keep to the road and be in by dark. That's the only law that matters"; "The woods aren't ours yet. Something else was here first"; and the best of them, "My aunt's village stopped sending letters. Nobody has gone to ask why." The quarrels differ too. **From D+ to C+** (row 1), by words only.
- **To the eye nothing differs.** The Old Empire and Dark Age, side by side: `look6/old_empire_and_dark_age.jpg`. The same bunting over the same full market, the same houses, the same hero with the same shield. The card says of Dark Age "The last two farms you passed had no smoke and no dogs. People here are indoors before dark"; behind the card the square is hung for a fair. **The cheapest thing that would show it: no bunting, two stalls shut, a fire at the gate.** (PR, look)
- **"Something bad happened at the caravan road. What, I couldn't tell you. Something."** answers nearly every second question for rumours (14 of 29), in all three worlds, for two days. (X)
- "In two days's Harvest Home" (`world.json` 520). "The standing stones is haunted", "the shrine at the wayside shrine heals the sick" (`surfacing/rumours.json` 90, 98). (X, U)
- "Best harvest I can remember. We'll feast tonight!" is still said in all three.

## 8. The first town beyond Belorgard, on next5 with the country switched on
**Halafell: about 160 things answer, where 17 did this morning** (`ROWS_2.md`). A smith, a baker, baths, an assize, a moot hall, a guildhall, a library, a tavern, a stable, two temples, a bowyer, a tailor, a pawnbroker; 37 houses with a room to look round; a road post that leads on or home; a bridge-warden who wants his penny before he lets you out of Belorgard ("Hard: Fulk says a road is not a gift. Do you pay?"). An hour on his clock, 24 s on the wall, no frame over 0.25 s. **Row 4: D as shipped (the country is off), C+ with it on** (before: C).
What holds it back:
- **All twenty stalls sell one thing: timber, at 8.** The same card twenty times. (W, CT)
- **Every barred shop still offers its theft.** "The door is barred. The Warm Loaf opens at 04:00", and below it "Lift a loaf from the cooling rack"; at the tavern "Dip into the till while the taverner pours", at night, with nobody pouring. Read on the cards of some fifteen shops, not pressed. (CT, X)
- Not judged: the shops by day (my player came to them after dark), a second town, a city, a castle, a harbour, how it looks.

## The most useful things to do, in this order
1. **The banner goes to a stall that is kept, and to the board until one is.** `quest_goal.gd` `_stall` takes the nearest stall and never asks whether anybody stands behind it. **Red test:** `test_q6_morning_errand.gd` (QE1, QE2). (PC interface, MQ)
   **1a. His own sword back in his hand when the lent arms go.** `valley_gear.gd` `return_loans` only removes them. **Red test:** `test_q6_lent_arms.gd` (QL2; QL1 and QL3 are the controls). (MQ, weapons)
2. **"Rest the night" says from when.** One half sentence on the card: "She lets her rooms from dusk"; the goal line may say "Pass the time till dusk". (MQ, Z)
3. **The heavy blow taught by the button he has:** "hold the left button". (SK, T: whatever `{heavy_attack}` prints when it is a side button)
4. **Banner and hint to the straw men** while the lesson is on the straw men. (MQ, PC interface)
5. **"A Land at War" names its war.** Take U's cure before the owner tries that card. (U, Z)
6. **A hurt man is told to mend before the barrow,** and the goodbye of the guided road comes as one card, not as three notices. (MQ)
7. **One old teacher, the same indoors and out,** and courting only after a second meeting. (X)
