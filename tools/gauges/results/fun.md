# Gauge: fun, as far as numbers carry

Measured 2026-12-23 on `claude/one` 022f03905 (branch `claude/cloud-sp-fun` adds only the gauges). Headless Linux: nothing here is about looks, sound or frame rate.

    python3 tools/gauges/fun.py                          the table below: 8 journeys of two game days; 22 to 45 minutes of the wall each, 4.5 GB of memory each
    python3 tools/gauges/fun.py --read out/*.jsonl       count journals already played
    python3 tools/gauges/fun.py --self-test-count        planted faults in a journal written by hand: a second, no Godot; runs in `data_tools_ci.sh`
    python3 tools/gauges/fun.py --self-test              planted faults, played: three journeys of twelve minutes; about an hour on a shared machine

How to read it:
- Two players, both worked by a script with keys and clicks from New Journey on. **goal** does what the goal line says; when the guided road ends he takes notices and goes to the marks on his map. **wander** declines the guided road, walks from place to place and presses E on what he has not tried. Two worlds, two seeds, two days of the game.
- **A minute of play is not a minute of the game's clock.** The clock gives an hour in 75 seconds. The sun goes round in half an hour, and sleep and shifts skip a good part of it: two days are 18 to 30 minutes of play. Where QA says "ten minutes", they are ten minutes of the clock, 12.5 seconds of play.
- Reading is counted at 200 words a minute, each word once.
- No number here says "fun". They say where a player waits, reads, is alone, or is told the same again.

## The table
| | goal old_empire 11 | wander old_empire 11 | goal old_empire 5 | wander old_empire 5 | goal dark_age 11 | wander dark_age 11 | goal dark_age 5 | wander dark_age 5 | least to most |
|---|---|---|---|---|---|---|---|---|---|
| minutes of play | 30 | 26 | 29 | 18 | 21 | 26 | 28 | 18 | 18 to 30 |
| game hours, awake + skipped | 24 + 24 | 21 + 27 | 23 + 25 | 16 + 33 | 17 + 31 | 22 + 26 | 23 + 25 | 17 + 33 | 16 to 24; 24 to 33 |
| first choice (min of play / game min) | 0.1 / 4 | 0.1 / 4 | 0.1 / 4 | 0.1 / 4 | 0.1 / 4 | 0.1 / 4 | 0.1 / 4 | 0.1 / 4 | 0.1 to 0.1; 4 to 4 |
| first choice after the arrival card (min of play / game min) | 1.3 / 29 | 1.1 / 52 | 1.3 / 29 | 0.9 / 403 | 1.3 / 29 | 1.1 / 52 | 1.3 / 29 | 0.9 / 403 | 0.9 to 1.3; 29 to 403 |
| first choice that told (min of play / game min) | 3.7 / 295 | 1.3 / 62 | 3.2 / 960 | 1.0 / 960 | 3.7 / 295 | 1.3 / 62 | 3.2 / 960 | 1.0 / 960 | 1 to 3.7; 62 to 960 |
| first danger (min of play / game min) | 8.1 / 1184 | 6.2 / 358 | 6.7 / 1193 | 12.6 / 2533 | 8.2 / 1185 | 16.7 / 1783 | 6.5 / 1183 | 12.3 / 2517 | 6.2 to 16.7; 358 to 2533 |
| first reward (min of play / game min) | 0.6 / 28 | 0.4 / 21 | 0.6 / 28 | 0.4 / 21 | 0.6 / 28 | 0.4 / 21 | 0.6 / 28 | 0.4 / 21 | 0.4 to 0.6; 21 to 28 |
| first surprise (min of play / game min) | 6.2 / 1081 | 6.2 / 358 | 4.7 / 1097 | 5.8 / 1620 | 6.2 / 1081 | 11.3 / 1081 | 4.7 / 1097 | 5.8 / 1620 | 4.7 to 11.3; 358 to 1620 |
| longest empty stretch, min of play | 2.0 | 0.8 | 1.5 | 1.2 | 0.6 | 1.1 | 1.0 | 1.2 | 0.6 to 2 |
| empty hours of the clock, of all awake | 1 of 24 | 0 of 20 | 1 of 23 | 0 of 15 | 0 of 17 | 0 of 21 | 0 of 23 | 0 of 15 | 0 to 1; 15 to 24 |
| longest under one goal line, min of play | 19 | 15 | 10 | 18 | 10 | 22 | 19 | 18 | 10 to 22 |
| different real choices offered an hour of play | 73 | 89 | 84 | 50 | 72 | 71 | 81 | 46 | 46 to 89 |
| walking | 29% | 29% | 26% | 43% | 25% | 27% | 27% | 39% | 25 to 43 |
| reading | 47% | 53% | 51% | 33% | 51% | 50% | 50% | 32% | 32 to 53 |
| acting | 8% | 4% | 7% | 4% | 9% | 4% | 7% | 8% | 4 to 9 |
| waiting | 16% | 14% | 16% | 20% | 15% | 19% | 16% | 21% | 14 to 21 |
| lines heard; repeated an hour of play | 87; 42 | 54; 7 | 109; 55 | 8; 0 | 88; 66 | 63; 11 | 110; 64 | 8; 0 | 8 to 110; 0 to 66 |
| errands seen; repeated an hour of play | 7; 2.0 | 4; 2.3 | 5; 0.0 | 0; 0.0 | 7; 0.0 | 1; 0.0 | 5; 4.2 | 0; 0.0 | 0 to 7; 0 to 4.2 |
| failures; led on | 8; 6 | 5; 3 | 4; 2 | 2; 2 | 0; 0 | 2; 0 | 4; 3 | 2; 1 | 0 to 8; 0 to 6 |
| falls; led on | 0; 0 | 0; 0 | 0; 0 | 0; 0 | 0; 0 | 0; 0 | 0; 0 | 0; 0 | 0 to 0; 0 to 0 |
| notices in ten game minutes awake: mean; most; tens over 4 | 0.67; 4; 0 | 0.48; 4; 0 | 0.62; 5; 1 | 0.41; 5; 1 | 0.76; 4; 0 | 0.43; 4; 0 | 0.59; 5; 1 | 0.51; 5; 1 | 0.41 to 0.76; 4 to 5; 0 to 1 |
| notices in ten minutes of play | 32 | 24 | 30 | 22 | 37 | 22 | 29 | 28 | 22 to 37 |
| same notice most often in ten min of play | 5 | 3 | 4 | 3 | 5 | 2 | 4 | 4 | 2 to 5 |
| not play: helped, minutes; times | 0.3; 5 | 1.1; 4 | 0.6; 8 | 2.1; 6 | 0.3; 5 | 1.3; 6 | 0.6; 8 | 3.0; 6 | 0.3 to 3; 4 to 8 |
| on foot by keys, km; speed m/s | 1.9; 3.6 | 1.8; 4.1 | 1.5; 3.4 | 1.8; 3.7 | 1.1; 3.6 | 1.6; 3.8 | 1.6; 3.5 | 1.7; 4.0 | 1.1 to 1.9; 3.4 to 4.1 |
| script errors; run complete | 0; yes | 0; yes | 0; yes | 0; yes | 0; yes | 0; yes | 0; yes | 0; yes | 0 to 0 |

Set not cut: all eight journeys came to their end, no script error. Seven were played on 7274516ed, the last (wander, dark_age, 5) on 03710f20d, played again after a slip of the script (below); the seven do not have that slip.

## What stands out
1. **After the guided road the goal line stands still.** The eight steps of the first day change every 0.6 to 2.2 minutes of play. Then one line stays on the screen for 9 to 19 minutes, until the journey ends or its errand is lost: "Settle the breach of faith troubling Zanigard", "Bring Draiaric's grain stores back", "End the danger from The Wolf Ridge above Elorven". All name places beyond Belorgard's own valley, and the country beyond it is off as shipped (ROWS_1, ROWS_2). For the wanderer it is 15 to 22 minutes in all four (in two of them the line is "Find work in town", and he never went to the board). **In eight journeys no errand but the guided road's was completed:** 28 taken, 5 lost by their term, 0 done. Limit: this player goes to the marks on his map; he did not look for another way to those towns.
2. **The Flagon's Wendel cannot stop.** In all four goal journeys he speaks 30 to 32 times in 70 seconds, one line every 2.5 seconds ("*Fidgets*", "*Whittles*"). He makes 15 to 17 of the 21 to 30 repeated lines of each of these journeys. By the code: `game/people/opening_director.gd:250` asks for a third regular's habit; a regular who comes after the first 30 seconds is no longer noted (`:339`), so the wish stays open and is queued again each step. The wanderer, who never goes in, hears 0 to 11 repeats an hour.
3. **The first day is the same day in both worlds.** With the same seed the goal's man meets his first choice, reward and surprise in the same minute of the clock in the Old Empire and in Dark Age, and his first foe within ten minutes of it. About half of all different words on his screen are word for word the same (51% and 53%). Another seed changes more (40% and 43% the same), though a seed also changes what this player picks. Dark Age is no more dangerous: 4, 3, 3 and 6 foes in two days against 7, 4, 3 and 3.
4. **Nothing is at stake in two days.** 0 falls in eight journeys, about 163 waking hours. The first foe stands before the goal's man after 6.5 to 8.2 minutes of play, on the second day; before the wanderer after 6.2 to 16.7. The first evening holds no danger in seven of eight.
5. **He reads more than he does anything else.** Pages and talk take 32 to 53% of play, walking 25 to 43%, acting 4 to 9%. There is much to choose: 46 to 89 different real choices an hour, the first after a minute. And there is little emptiness: the longest stretch with nothing new is 0.6 to 2.0 minutes, never the three that count as a fault.
6. **"The notice is yours. It is written in your journal."** is the one notice that repeats: five times in ten minutes. It answers his own click, so it is a small thing, but it never names the errand. In one journey "From up here you can see far across the valley." came four times in ten minutes.
7. **One press of E at the smithy takes six hours**, without a question before it. Six of eight journeys lost an evening or a day in this way, 11 shifts in all; four in the evening, when the shop beside it says "shut: opens at 06:00".

## Beside QA's judgement
| Point | QA (played and judged) | Numbers | |
| --- | --- | --- | --- |
| Do the worlds differ on the first evening | D: "on paper yes, in the evening he lives through no" (WORLDS_1) | half the words the same, the same minute for the first choice, reward and surprise | **agree** |
| Dark Age more dangerous | no, it is the easier world (WORLDS_1) | 16 foes against 17, 0 falls in both | **agree** |
| People do not speak of their world | "Best harvest I can remember" beside three starving towns (WORLDS_1, ROWS_2 row 12: D) | 1 to 11 lines of good times in each journey, in both worlds, 49 in all; the goal's man in the Old Empire hears them with "Bread for ..." in his journal | **agree** |
| Notices | at most 2 in ten minutes of the first hour (AUDIT_4: first hour B); limit 4 | mean 0.4 to 0.8 in ten minutes of the clock; five in 4 of the 8 journeys, once each: over the limit | **differ**: within QA's limit nearly always, but in minutes of play it is a notice every 16 to 27 seconds. The limit is set in the wrong minutes |
| The goal always on the screen | good (AUDIT_4) | on the screen, yes; the same line for 10 to 22 minutes, for an errand nobody finished | **differ**: QA counted that a line is there, not whether it leads anywhere. ROWS_1 comes near it: in four great lines the goal line does not name the next meeting |
| Quests | row 8: B-, all seven great lines played to an ending | 0 of 28 errands done; no great line begun | **differ, and not the same thing**: QA's player was made for those lines. A player who takes what the board offers finishes nothing in two days |
| New things in the first hour | V198 no: five systems in six minutes on the way to the Flagon | a new thing at least every two minutes, never an empty stretch | **not contrary**: the gauge sees that something is new, not that it is too much at once. It has no measure for overload; V198 stays QA's |
| Repeated lines | 36 of 149 sentences came from two or more mouths (AUDIT_4) | 0 to 66 repeats an hour of play | **agree**, but most of ours are Wendel, whom QA does not name |
| Combat | row 7: B-, "on foot it is good" | 12 fights with blows, none lost, 0 to 56 health each | **no judgement**: numbers show that it is won, not that it is good. The guard-and-answer script wins Ser Aldric's bout in 16 seconds |
| Work at the smithy | honest work is "tight and right" (ROWS_2) | six hours for one key, at night too | **differ**: QA judged the wage, the numbers the lost evening |

## What the numbers cannot show
- Whether a line is funny, a choice matters to him, a place is worth the walk. "Something new" counts a signpost as much as a wolf.
- **Views, sound, the feel of a blow, frame time.** A walk through fine land counts as a walk with nothing new.
- **Too much at once.** Only emptiness is counted, not crowding.
- Whether a choice still tells a week later: that is the depth gauge's.
- Surprise is measured by its form (unasked, not seen before). A bell at dusk and a lesson's word count; four of the eight "first surprises" are of that kind.
- "Led on" is generous: any new mark, errand, journal line or goal within a minute of play counts, whether it has to do with the failure or not.
- The players are two scripts. They read every word, never get lost in a menu, never give up; a person is slower, and leaves. "Waiting" (14 to 21%) is partly the script's own standing about. 0.3 to 3 minutes a journey the harness carried him past a hedge or a wall; that is left out of every minute.
- Not played: the other four worlds, more than two days, a rogue, a lord, a mage, a player who dies, the open country (`REALM_REGION=1`), other ways to begin.

## Are the counts true
A second count, written apart and straight from the rows, gave the same play time, shares, repeated lines and notices for all eight. By hand against the journal of goal, old_empire, 11 (t = seconds in the journal):
| Counted | In the journal |
| --- | --- |
| first choice, 0.1 min | t 5.2 the arrival card, "Show me the valley" / "I know these roads" |
| first reward, 0.6 min | t 37 `orient_arrival` completed; no coin went out |
| first choice that told, 3.7 min | t 226 "Heard any rumours?", two marks and a rumour more than before |
| first surprise, 6.2 min | t 370.6 the proclamation, 29.9 s after his last key; the goal line had changed 30 s before |
| first danger, 8.1 min | t 499.4 Crag Skirmisher, 14 m, on him. Ser Aldric at t 386.9 is marked as a bout and not counted |
| 3 of the 5 "The notice is yours" | t 335.1, 337.7, 340.4: three clicks, three errands more; the other two t 714.9, 717.5 |
| errand lost, led on | "Bread for Zanaven", one day left when he took it at t 335.1, failed overnight; a proclamation and a rumour within seconds |

## What was put right in the gauge before this table
- **At 20 frames a second the script's cuts and arrows did not land** (bow 0 of 8, at 60 frames 8 of 8; Aldric's bout never won in three minutes, at 60 won in 16 to 24 seconds). It plays at 60 now; earlier journals are worth nothing.
- Ser Aldric's blows were counted as danger and falls once the script had turned its back on a bout still running. The journal now asks the game whether a bout is on.
- The "honest man" slipped the smith's tongs under his coat. The town's own data now says which acts are a thief's.
- He turned back at once at the foot of the barrow's stair; he now looks round. He walked on with wolves at his heels; he now turns. A wolf that howls at the edge of its ground and goes back held him for six hours; it is now let be.
- Mounting a horse was counted as "no answer".
- The clean run of the played self-test must no longer be free of every repeated notice, only of the planted one: the game itself repeats "The notice is yours" five times.

## Each journey
**goal, old_empire, seed 11**

- first choice: day 1 15:04, "the arrival card"
- first choice after the arrival card: day 1 15:29, "talk with Marta"
- first choice that told: day 1 19:55, "talk: topic:rumours"
- first danger: day 2 10:44, "Crag Skirmisher, 14 m off"
- first reward: day 1 15:28, "done: Down the Meadow Road"
- first surprise: day 2 09:01, "A proclamation is nailed to the notice board: The collector of the Empire of Caeliabrook"
- emptiest: 2.0 min from day 3 08:38 (walking 1.1, waiting 0.7), ended by a offer; 0.7 min from day 3 14:11 (walking 0.3, waiting 0.2), ended by a place; 0.7 min from day 2 12:03 (walking 0.4, waiting 0.2), ended by a prompt
- lines most repeated: 8x "*fidgets*"; 6x "*shaves a curl of wood off a little carved fox*"; 4x "*whittles*"
- notices most repeated: 5x "The notice is yours. It is written in your journal."; 3x "From up here you can see far across the valley."; 2x "You read the assize waystone."
- the goal line that stood longest: 19 min, "Settle the breach of faith troubling Zanigard before mobs take to the lane."
- errands repeated: 2x "Bread for _"
- failures: refused 4x, led on; refused 2x, nothing after; goal not to be done 1x, led on; errand lost 1x, led on
- FAULT: the same notice 5 times within ten minutes of play: "The notice is yours. It is written in your journal."

**wander, old_empire, seed 11**

- first choice: day 1 15:04, "the arrival card"
- first choice after the arrival card: day 1 15:52, "For sale: Eastgate Cottage"
- first choice that told: day 1 16:02, "For sale: Eastgate Cottage: Buy the house"
- first danger: day 1 20:58, "Timber Wolf Alpha, 14 m off"
- first reward: day 1 15:21, "75 copper"
- first surprise: day 1 20:58, "Timber Wolf Alpha"
- emptiest: 0.8 min from day 3 08:02 (walking 0.5, reading 0.3), ended by a prompt; 0.7 min from day 3 10:33 (walking 0.4, reading 0.2), ended by a notice; 0.7 min from day 3 09:31 (walking 0.5, waiting 0.1), ended by a prompt
- lines most repeated: 2x "is it getting dark? it's getting dark."; 2x "best harvest i can remember. we'll feast tonight!"; 2x "come back when your purse is heavier."
- notices most repeated: 3x "The notice is yours. It is written in your journal."; 2x "You read the guild waystone."; 2x "You have worked your shift today. The smith has work again after dawn "
- the goal line that stood longest: 15 min, "Bring Zanaven's grain stores back to 7 cartloads' worth."
- errands repeated: 2x "Bread for _"
- failures: refused 2x, nothing after; refused 2x, led on; errand lost 1x, led on

**goal, old_empire, seed 5**

- first choice: day 1 15:04, "the arrival card"
- first choice after the arrival card: day 1 15:29, "talk with Marta"
- first choice that told: day 2 07:00, "The Sunken Flagon: Take a room and sleep until 07:00 (12 copper)"
- first danger: day 2 10:53, "Crag Skirmisher, 15 m off"
- first reward: day 1 15:28, "done: Down the Meadow Road"
- first surprise: day 2 09:17, ""Good. Again, and this time do not shut your eyes.""
- emptiest: 1.5 min from day 3 13:46 (walking 0.9, waiting 0.5), ended by a offer; 0.9 min from day 2 16:47 (waiting 0.7, reading 0.2), ended by a prompt; 0.8 min from day 3 13:00 (walking 0.7, reading 0.2), ended by a notice
- lines most repeated: 8x "*fidgets*"; 4x "*whittles*"; 4x "*shaves a curl of wood off a little carved fox*"
- notices most repeated: 5x "The notice is yours. It is written in your journal."; 3x "You buy a measure of grain for 3 coppers."; 2x "Ser Aldric yields with a salute. You catch your breath."
- the goal line that stood longest: 10 min, "Bring Draiaric's grain stores back to 8 cartloads' worth."
- errands repeated: none
- failures: errand lost 2x, led on; refused 2x, nothing after
- FAULT: the same notice 4 times within ten minutes of play: "The notice is yours. It is written in your journal."

**wander, old_empire, seed 5**

- first choice: day 1 15:04, "the arrival card"
- first choice after the arrival card: day 1 21:43, "The Sunken Flagon"
- first choice that told: day 2 07:00, "The Sunken Flagon: Take a room and sleep until 07:00 (12 copper)"
- first danger: day 3 09:13, "Timber Wolf Alpha, 15 m off"
- first reward: day 1 15:21, "75 copper"
- first surprise: day 2 18:00, "The dusk bell rings over Belorgard. Lamps are lit and the watch changes."
- emptiest: 1.2 min from day 3 10:50 (walking 0.8, waiting 0.2), ended by a notice; 1.2 min from day 2 21:14 (walking 0.8, waiting 0.4), ended by a place; 1.0 min from day 2 16:36 (waiting 0.7, walking 0.3), ended by a prompt
- lines most repeated: 1x "welcome to belorgard, wanderer. mind the mud."; 1x "good times! the barns are full and the ale is flowing."; 1x "*fidgets*"
- notices most repeated: 3x "You have worked your shift today. The smith has work again after dawn "; 2x "Your lungs burn. Swim up!"; 2x "You take a room for the night and sleep. You wake warm, dry and rested"
- the goal line that stood longest: 18 min, "Find work in town: the notice board by the market cross, or ask at the Flagon."
- errands repeated: none
- failures: no answer to E 1x, led on; refused 1x, led on

**goal, dark_age, seed 11**

- first choice: day 1 15:04, "the arrival card"
- first choice after the arrival card: day 1 15:29, "talk with Marta"
- first choice that told: day 1 19:55, "talk: topic:rumours"
- first danger: day 2 10:45, "Crag Skirmisher, 14 m off"
- first reward: day 1 15:28, "done: Down the Meadow Road"
- first surprise: day 2 09:01, "A proclamation is nailed to the notice board: The collector of the Empire of Caeliabrook"
- emptiest: 0.6 min from day 3 07:08 (waiting 0.4, reading 0.1), ended by a offer; 0.6 min from day 1 15:29 (walking 0.3), ended by a line; 0.6 min from day 2 17:27 (reading 0.5, walking 0.0), ended by a read
- lines most repeated: 8x "*fidgets*"; 6x "*shaves a curl of wood off a little carved fox*"; 4x "*whittles*"
- notices most repeated: 6x "The notice is yours. It is written in your journal."; 3x "You put in a 6-hour shift at the forge. The smith pays you, and the wo"; 3x "Smithing 40. The smith adds 2 copper for a skilled hand."
- the goal line that stood longest: 10 min, "See that Juta of Wilimere keeps what is hers."
- errands repeated: none
- failures: none
- FAULT: the same notice 5 times within ten minutes of play: "The notice is yours. It is written in your journal."

**wander, dark_age, seed 11**

- first choice: day 1 15:04, "the arrival card"
- first choice after the arrival card: day 1 15:52, "For sale: Eastgate Cottage"
- first choice that told: day 1 16:02, "For sale: Eastgate Cottage: Buy the house"
- first danger: day 2 20:43, "Timber Wolf Alpha, 14 m off"
- first reward: day 1 15:21, "75 copper"
- first surprise: day 2 09:01, "A proclamation is nailed to the notice board: The collector of the Empire of Caeliabrook"
- emptiest: 1.1 min from day 2 16:22 (waiting 0.7, walking 0.3), ended by a prompt; 0.9 min from day 3 09:14 (walking 0.5, waiting 0.4), ended by a prompt; 0.8 min from day 2 21:44 (walking 0.7, waiting 0.3), ended by a prompt
- lines most repeated: 3x "too much drink in good times. keep it civil."; 2x "i'm just ordinary. painfully ordinary."; 2x "i'm working towards the guild seat."
- notices most repeated: 2x "You read the guild waystone."; 2x "You have worked your shift today. The smith has work again after dawn "; 2x "The dawn bell rings over Belorgard. Shutters come down; the day's work"
- the goal line that stood longest: 22 min, "End the danger from The Wolf Ridge above Fenunric."
- errands repeated: none
- failures: refused 2x, nothing after

**goal, dark_age, seed 5**

- first choice: day 1 15:04, "the arrival card"
- first choice after the arrival card: day 1 15:29, "talk with Marta"
- first choice that told: day 2 07:00, "The Sunken Flagon: Take a room and sleep until 07:00 (12 copper)"
- first danger: day 2 10:43, "Crag Skirmisher, 15 m off"
- first reward: day 1 15:28, "done: Down the Meadow Road"
- first surprise: day 2 09:17, ""Good. Again, and this time do not shut your eyes.""
- emptiest: 1.0 min from day 3 10:57 (walking 0.5, waiting 0.4), ended by a notice; 0.9 min from day 2 17:15 (waiting 0.7, walking 0.2), ended by a prompt; 0.9 min from day 2 12:01 (walking 0.6, waiting 0.3), ended by a prompt
- lines most repeated: 8x "*fidgets*"; 5x "since the crag captain was cut down, the watch counts the crag road cl"; 4x "*whittles*"
- notices most repeated: 5x "The notice is yours. It is written in your journal."; 3x "You buy a measure of grain for 3 coppers."; 3x "From up here you can see far across the valley."
- the goal line that stood longest: 19 min, "End the danger from The Wolf Ridge above Elorven."
- errands repeated: 3x "The _ _"
- failures: refused 2x, led on; errand lost 1x, led on; refused 1x, nothing after
- FAULT: the same notice 4 times within ten minutes of play: "The notice is yours. It is written in your journal."

**wander, dark_age, seed 5**

- first choice: day 1 15:04, "the arrival card"
- first choice after the arrival card: day 1 21:43, "The Sunken Flagon"
- first choice that told: day 2 07:00, "The Sunken Flagon: Take a room and sleep until 07:00 (12 copper)"
- first danger: day 3 08:57, "Timber Wolf Alpha, 15 m off"
- first reward: day 1 15:21, "75 copper"
- first surprise: day 2 18:00, "The dusk bell rings over Belorgard. Lamps are lit and the watch changes."
- emptiest: 1.2 min from day 3 09:02 (walking 0.7, waiting 0.3), ended by a danger; 1.2 min from day 2 21:16 (walking 0.8, waiting 0.4), ended by a place; 1.0 min from day 2 16:37 (waiting 0.7, walking 0.3), ended by a prompt
- lines most repeated: 1x "truth is, oh, hello! are you lost? everybody's a little lost."; 1x "too much drink in good times. keep it civil."; 1x "*fidgets*"
- notices most repeated: 4x "From up here you can see far across the valley."; 3x "You have worked your shift today. The smith has work again after dawn "; 2x "You put in a 6-hour shift at the forge. The smith pays you, and the wo"
- the goal line that stood longest: 18 min, "Find work in town: the notice board by the market cross, or ask at the Flagon."
- errands repeated: none
- failures: no answer to E 1x, led on; no answer to E 1x, nothing after
- FAULT: the same notice 4 times within ten minutes of play: "From up here you can see far across the valley."

**The same player twice: of all different prompts, notices, lines and goals the two journeys showed, so many were word for word in both**

- another seed: goal, old_empire 11 and old_empire 5: 40% (121 of 304)
- another world: goal, old_empire 11 and dark_age 11: 53% (134 of 251)
- another seed: wander, old_empire 11 and old_empire 5: 20% (40 of 202)
- another world: wander, old_empire 11 and dark_age 11: 27% (68 of 255)
- another world: goal, old_empire 5 and dark_age 5: 51% (145 of 285)
- another world: wander, old_empire 5 and dark_age 5: 52% (61 of 118)
- another seed: goal, dark_age 11 and dark_age 5: 43% (117 of 273)
- another seed: wander, dark_age 11 and dark_age 5: 20% (43 of 217)
