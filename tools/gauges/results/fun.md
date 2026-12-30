# Gauge: fun, as far as numbers carry

Measured on 2d2800f270 (the gauge itself at f7b9e41a11), 30 December 2026: four journeys of two game days, seed 11, begun as a new player's (the open country, the town's own Flagon). The eight of 23 December (022f03905) are in this file's history; two of its four pairs were seed 11, and only those are set beside these. Headless Linux: nothing here is about looks, sound or frame rate. No number here says "fun".

    python3 tools/gauges/fun.py --seeds 11       these four: half an hour each, 4.8 GB each, two at once at most

How to read it: **goal** does what the goal line says and takes notices when the guided road ends; **wander** declines the guided road and walks from place to place. An hour of the game's clock is 75 seconds of play; reading is counted at 200 words a minute, each word once.

## What stands out
1. **He reads two thirds of the time.** 60 to 75 percent of play goes to pages and talk; the four journeys of seed 11 on 23 December had 47 to 53. Walking 14 to 25, acting 5 to 8. Part of it is that the wanderer now meets people who have more to say; that it is much holds for all four.
2. **The first danger comes after 8.6 to 11.5 minutes of play, on the second day,** and in one of four journeys never. (The table's own count took Ser Aldric after his bout for a foe in the Old Empire; the first true foes there came at 11.5.) New: the wanderer in the Dark Age fell twice, and both times it led on. On 23 December nobody fell in eight journeys.
3. **Of 21 errands he took, none was done in two days;** one lapsed. The guided road's eight steps were all done. This player goes to the marks on his map; he does not think of another way.
4. **One goal line stands for 5 to 17 minutes** (10 to 22 before): "One Short: Old Fennick, by the watch fire", "In Answer to Yours: Goodman Tull, the green", "Klaaven, in Halafell".
5. **The tax collector says his one line again and again:** 5 times in ten minutes here, 11 in a run that is not counted. He turns back whenever a page opens and says it anew when it closes (`realm_arrivals_view.gd` 613 to 640; order to U).
6. **"The notice is yours. It is written in your journal."** 6 and 7 times, and it still does not name the errand. "Since the crag captain was cut down ..." six times in one journey.
7. **The worlds are further apart:** 26 and 15 percent of all different words the same in the Old Empire and the Dark Age at one seed, where it was 51 and 53. Wendel's thirty lines are gone.
8. **Never empty:** the longest stretch with nothing new is 0.4 to 0.8 minutes. A notice comes every 15 to 18 seconds of play (16 to 27 before); in the clock's ten minutes at most 5, over QA's limit of 4 once or twice in three of four.

## Not counted
Four earlier journeys of today are void: the player could not speak to Marta in the new hall and lost a day over it (mended: `fun_hall.gd`), and two were killed for want of memory. The old table of 23 December had its evenings in the room behind the Flagon's door, as every journey then.

## The table
| | goal dark_age 11 | goal old_empire 11 | wander dark_age 11 | wander old_empire 11 | least to most |
|---|---|---|---|---|---|
| minutes of play | 26 | 28 | 18 | 21 | 18 to 28 |
| game hours, awake + skipped | 21 + 28 | 22 + 26 | 14 + 38 | 19 + 31 | 14 to 22; 26 to 38 |
| first choice (min of play / game min) | 0.1 / 4 | 0.1 / 4 | 0.1 / 4 | 0.1 / 4 | 0.1 to 0.1; 4 to 4 |
| first choice after the arrival card (min of play / game min) | 0.6 / 31 | 0.6 / 31 | 1.4 / 67 | 0.9 / 44 | 0.6 to 1.4; 31 to 67 |
| first choice that told (min of play / game min) | 1.0 / 49 | 1.0 / 49 | 1.6 / 75 | 1.5 / 80 | 1 to 1.6; 49 to 80 |
| first danger (min of play / game min) | 8.6 / 1174 | 11.5 (by hand, see 2) | 8.7 / 1286 | never | 8.6 to 11.5; never 1 |
| first reward (min of play / game min) | 0.6 / 28 | 0.6 / 28 | 0.4 / 21 | 0.4 / 21 | 0.4 to 0.6; 21 to 28 |
| first surprise (min of play / game min) | 0.8 / 40 | 0.8 / 40 | 1.5 / 74 | 1.6 / 85 | 0.8 to 1.6; 40 to 85 |
| longest empty stretch, min of play | 0.6 | 0.8 | 0.4 | 0.6 | 0.4 to 0.8 |
| empty hours of the clock, of all awake | 0 of 21 | 0 of 22 | 0 of 14 | 0 of 17 | 0 to 0; 14 to 22 |
| longest under one goal line, min of play | 13 | 13 | 5 | 17 | 5 to 17 |
| different real choices offered an hour of play | 85 | 81 | 92 | 107 | 81 to 107 |
| walking | 17% | 16% | 25% | 14% | 14 to 25 |
| reading | 71% | 69% | 60% | 75% | 60 to 75 |
| acting | 8% | 8% | 6% | 5% | 5 to 8 |
| waiting | 4% | 7% | 10% | 7% | 4 to 10 |
| lines heard; repeated an hour of play | 116; 21 | 36; 0 | 8; 0 | 59; 6 | 8 to 116; 0 to 21 |
| errands seen; repeated an hour of play | 10; 0.0 | 7; 0.0 | 1; 0.0 | 5; 0.0 | 1 to 10; 0 to 0 |
| failures; led on | 2; 1 | 4; 2 | 5; 5 | 0; 0 | 0 to 5; 0 to 5 |
| falls; led on | 0; 0 | 0; 0 | 2; 2 | 0; 0 | 0 to 2; 0 to 2 |
| notices in ten game minutes awake: mean; most; tens over 4 | 0.73; 5; 2 | 0.69; 5; 1 | 0.80; 4; 0 | 0.70; 5; 2 | 0.69 to 0.8; 4 to 5; 0 to 2 |
| notices in ten minutes of play | 35 | 33 | 39 | 38 | 33 to 39 |
| same notice most often in ten min of play | 6 | 3 | 2 | 5 | 2 to 6 |
| not play: helped, minutes; times | 0.0; 2 | 0.1; 2 | 0.5; 1 | 2.7; 1 | 0 to 2.7; 1 to 2 |
| on foot by keys, km; speed m/s | 1.1; 4.1 | 1.1; 4.1 | 1.1; 4.2 | 0.7; 4.0 | 0.7 to 1.1; 4 to 4.2 |
| script errors; run complete | 0; yes | 0; yes | 0; yes | 0; yes | 0 to 0 |

**goal, dark_age, seed 11**

- first choice: day 1 15:04, "the arrival card"
- first choice after the arrival card: day 1 15:31, "talk with 72057594037927937"
- first choice that told: day 1 15:49, "talk: topic:rumours"
- first danger: day 2 10:34, "Crag Skirmisher, 9 m off"
- first reward: day 1 15:28, "done: Down the Meadow Road"
- first surprise: day 1 15:40, "Isolde of Fenarbrook is asking for you: outside the Flagon."
- emptiest: 0.6 min from day 2 11:59 (walking 0.6, waiting 0.2), ended by a prompt; 0.6 min from day 1 18:46 (reading 0.4, acting 0.0), ended by a prompt; 0.5 min from day 2 18:09 (reading 0.7), ended by a marker
- lines most repeated: 6x "since the crag captain was cut down, the watch counts the crag road cl"; 2x "news goes with the goods. i'll give you some of mine."; 2x "good harvest. i only wish we could sleep through a night of it."
- notices most repeated: 7x "The notice is yours. It is written in your journal."; 3x "The dawn bell rings over Belorgard. Shutters come down; the day's work"; 2x "You go down into Hollowbone Barrow."
- the goal line that stood longest: 13 min, "One Short: Old Fennick, by the watch fire."
- errands repeated: none
- failures: no answer to E 1x, led on; refused 1x, nothing after
- FAULT: the same notice 6 times within ten minutes of play: "The notice is yours. It is written in your journal."

**goal, old_empire, seed 11**

- first choice: day 1 15:04, "the arrival card"
- first choice after the arrival card: day 1 15:31, "talk with 72057594037927937"
- first choice that told: day 1 15:49, "talk: topic:rumours"
- first danger: day 2 09:38, "Ser Aldric, 1 m off"
- first reward: day 1 15:28, "done: Down the Meadow Road"
- first surprise: day 1 15:40, "Sigurd of Zanaedor is asking for you: outside the Flagon."
- emptiest: 0.8 min from day 2 12:42 (walking 0.6, waiting 0.2), ended by a prompt; 0.7 min from day 2 18:14 (reading 0.7), ended by a marker; 0.6 min from day 2 22:09 (reading 0.7, walking 0.1), ended by a offer
- lines most repeated: 1x "by the hanged man's toes, if you're selling, i'm not buying. if you're"; 1x "before you hear it wrong. they change the coins when odo of selothas's"; 1x "*hums tunelessly*"
- notices most repeated: 6x "The notice is yours. It is written in your journal."; 2x "You go down into Hollowbone Barrow."; 2x "You read the guild waystone."
- the goal line that stood longest: 13 min, "In Answer to Yours: Goodman Tull, the green."
- errands repeated: none
- failures: no answer to E 2x, nothing after; lost a bout 1x, led on; errand lost 1x, led on

**wander, dark_age, seed 11**

- first choice: day 1 15:04, "the arrival card"
- first choice after the arrival card: day 1 16:07, "Watchman Jory Wick"
- first choice that told: day 1 16:15, "Watchman Jory Wick: Pay the fine (40 coppers)"
- first danger: day 2 12:26, "Timber Pack-Runner, 15 m off"
- first reward: day 1 15:21, "75 copper"
- first surprise: day 1 16:14, "Isolde of Fenarbrook is asking for you: outside the Flagon."
- emptiest: 0.4 min from day 2 09:12 (reading 0.3), ended by a offer; 0.4 min from day 3 08:51 (reading 0.3), ended by a notice; 0.4 min from day 2 08:32 (reading 0.3), ended by a offer
- lines most repeated: 1x "if you're selling, i'm not buying. if you're buying, come in."; 1x "stranger, i'll save you asking. we follow yvain of rosemar. there's no"; 1x "*lights another candle*"
- notices most repeated: 2x "You put in a 6-hour shift at the forge. The smith pays you, and the wo"; 2x "The post says these deer are Ser Aldric of Belorgard's. Without a lice"; 2x "The bell has rung. By the Dusk Horn of the Chiefdom of Loridor, nobody"
- the goal line that stood longest: 5 min, "Gwynilmar, south of here: somebody cuts the nets there, every night."
- errands repeated: none
- failures: fell 2x, led on; refused 2x, led on; no answer to E 1x, led on

**wander, old_empire, seed 11**

- first choice: day 1 15:04, "the arrival card"
- first choice after the arrival card: day 1 15:44, "The Far Orchard"
- first choice that told: day 1 16:20, "The Far Orchard: a box of dates, pressed flat — 8 coppers"
- first reward: day 1 15:21, "75 copper"
- first surprise: day 1 16:25, "Sigurd of Zanaedor is asking for you: outside the Flagon."
- emptiest: 0.6 min from day 2 15:42 (reading 0.7), ended by a line; 0.5 min from day 1 16:50 (reading 0.3), ended by a notice; 0.5 min from day 2 17:03 (reading 0.3), ended by a line
- lines most repeated: 2x "you did not see me ask you this."; 2x "torwald carries a paper for names. ask torwald for it, get 3 people to"; 1x "i saw you come in at the gate. i see everybody, i've a good window."
- notices most repeated: 5x "Juta of Selilmar comes across to you with the roll under one arm."; 4x "You take a room for the night and sleep. You wake warm, dry and rested"; 3x "You read the guild waystone."
- the goal line that stood longest: 17 min, "Klaaven, in Halafell: Klaaven has the cut nets."
- errands repeated: none
- failures: none
- FAULT: the same notice 5 times within ten minutes of play: "Juta of Selilmar comes across to you with the roll under one arm."
- FAULT: the same notice 4 times within ten minutes of play: "You take a room for the night and sleep. You wake warm, dry and rested. By the B"

**The same player twice: of all different prompts, notices, lines and goals the two journeys showed, so many were word for word in both**

- another world: goal, dark_age 11 and old_empire 11: 26% (90 of 350)
- another world: wander, dark_age 11 and old_empire 11: 15% (39 of 261)
