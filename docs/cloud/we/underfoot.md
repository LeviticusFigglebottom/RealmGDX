# WE: sleet, thaw and mud under foot and hoof. The table first (25 December)

The lead's order of 15:08 UTC. Counted by rule, no world and no picture: `game/tests/we/we_underfoot.gd` (`claude/cloud-we-join11`), seeds 1, 5 and 15, one year each, every hour of the clock, he standing in that land. An hour is of one
kind only, the first that fits: sleet, slush, thaw, deep snow, thin snow, frozen ruts, mud, good. Linux headless.

## How often (of 100 hours of the year)
| land | sleet | slush | thaw | deep snow | thin snow | frozen ruts | mud | good |
|---|---|---|---|---|---|---|---|---|
| temperate meadow | 2.1 | 1.7 | 7.9 | 8.6 | 1.7 | 0 | 34.5 | 43.6 |
| highland moor | 10.1 | 0 | 1.7 | 23.2 | 0.0 | 0 | 48.4 | 16.5 |
| taiga | 4.9 | 0.0 | 5.1 | 63.4 | 1.0 | 0.2 | 5.3 | 20.1 |
| fen | 11.4 | 0.1 | 2.8 | 18.8 | 0.3 | 0 | 58.1 | 8.4 |
| badlands | 0.8 | 0 | 0 | 0 | 0 | 0.0 | 0.7 | 98.4 |

*Sleet*: rain or storm at under 3 degrees. *Slush*: snow that thaws on ground already mud. *Thaw*: the same on firm ground. *Frozen ruts*: wet ground frozen hard, no snow on it.

## What he feels of it today
| kind | when | pace on earth: foot, horse | on stone | what he is told | the step sounds as | air, and the chill of one soaked (0 to 100) | what is wrong |
|---|---|---|---|---|---|---|---|
| **sleet** | autumn and winter; moor and fen in spring too | 0.82 to 1.00, 0.84 to 0.99 | 0.96 to 1.00 | rain; mud or snow by what lies there | by what lies there | 1 to 2 C, 58 to 59 | **it has no name.** It chills nearly twice as much as rain on a mild day (mud's hours: 23 to 36), and nothing says so before he is cold |
| **slush** | the meadow's winter | 0.85 to 0.92, 0.86 to 0.89 | 0.97 to 0.98 | "snow lies deep" on most | **dry snow** | 1 to 10 C, 33 to 59 | the word and the sound are those of frozen snow |
| **thaw** | winter; the taiga's spring | 0.76 to 0.86, 0.81 to 0.89 | 0.95 to 0.97 | "snow lies deep" | **dry snow** | 2 to 5 C, 48 to 58 | he is never told that it goes, and that the way will be mud after it |
| deep snow | winter | 0.76 to 0.85, 0.81 to 0.88 | 0.95 to 0.97 | snow | snow | -2 to -21 C | as it should be |
| **mud** | all year but in the frost | 0.92 to 0.95, 0.84 to 0.90 | 0.97 to 0.99 | mud | mud | 9 to 22 C | right in kind. **But it lies on 35 to 58 of 100 hours in meadow, moor and fen**: more often than dry ground in two of the three |
| frozen ruts | hardly ever | 1.00 | 1.00 | nothing | earth | | too rare to build for |

## What I read from it
1. **Mud is too common to be an event, and its cost is small enough to be a nuisance only.** From 0.15 on it counts as mud here, as it does for the step's sound. I do not change how long it lies: roads, fields, fires, caravans and prices all go by the same number. For the lead to say.
2. **Sleet is worth a name**: on moor and fen one hour in ten. It is the wettest cold there is in the game and the one weather that should send him under a roof soonest.
3. **Thaw and slush are worth a sound and a word**, no new number: the ground knows them already (snow lies, the air is over freezing).
4. Frozen ruts: left out.

## Built from it (`claude/cloud-we-underfoot`, 9/9 by rule and by keys)
- **Sleet:** the clock says "Sleet"; out in the country a word once a day, before he is chilled through; a land entered in it is told so. Rain under 3 C (`sleet_c`).
- **Thaw and slush:** one word on foot, another in the saddle, once in three days, silent when it freezes again at night; the step sounds wet. No pace and no chill was changed.
- Not proved: any sound by ear; sleet is still drawn as rain (look's).

## Decided and built, 25 December evening (`claude/cloud-we-mud`)
The lead's word: the wet stays one number; what he FEELS as mud begins later. Counted by `game/tests/we/we_mud_from.gd`, seeds 1, 5, 15, a year each (Linux headless, no picture).

| land | mud before (from 0.15) | mud now (from 0.70) | damp earth now | wanted | a stretch lasts, before and now | of 100 rains of six hours and more, mud comes after |
|---|---|---|---|---|---|---|
| temperate meadow | 34.5 | **14.5** | 20.0 | 12 to 18 | 26 h, 16 h | 78, now 39 |
| highland moor | 48.4 | **24.5** | 24.0 | 20 to 25 | 22 h, 13 h | 93, now 65 |
| fen | 58.1 | **33.8** | 24.3 | 35 | 27 h, 15 h | 85, now 68 |
| taiga | 5.3 | 1.3 | 4.1 | - | | |
| badlands | 0.7 | 0.1 | 0.6 | - | | |

- One threshold does for all lands: `mire_from` 0.7 in `data/world/weather_acts.json`. **Mud never begins without a rain** (0 of all stretches). The other way round it is not so: a short rain on dry ground leaves damp earth only.
- Damp earth: a softer step and hoof, no cost, no word. Laid stone and planks: never mud for foot and hoof. Wheels, hosts, caravans, fields, fires, prices: as before. Clay (`clings`) is mud at half the wet. In mud he loses about 11 of 100 of his pace, his horse 19.
- **A fault found and mended:** the step he truly hears (`people_voice.ground_at`) never asked the weather's ground. In the rain it was mud at once, an hour after the rain dry earth, and the wet step of the thaw was never heard. Now one answer, `WeatherActs.lies` (snow, slush, mud, damp), serves the step, the others' steps, the hoof, the word and the almanac's page.
- **The almanac told untruths:** "Muddy Roads (-20%)" whenever it rained and "Fair Roads" the day after. It now says what lies there and what it truly costs.
- **Sleet is foretold** by the hour (`WeatherActs.sleet_in_h`): "Sleet on the way, by evening. Get under a roof." in the open; in people's remarks, answers and small talk; on the page.
- Not proved: any sound by ear (a hoof in mud is the heavy step in mud, deeper; damp is 3.5 dB softer: numbers by judgement); sleet is still drawn as rain.
