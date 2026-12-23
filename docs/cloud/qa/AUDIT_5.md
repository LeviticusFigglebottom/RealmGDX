# QA audit 5 (2026-12-23, 13:41 UTC): the verdict on next3 and next4, in one page

**Trees:** `cloud-z-next3` ae3aa30aa, `cloud-z-next4` 69fef55be; T's camp on `cloud-t-one` adeb9f3ab. About 90 runs by keys and clicks, three players of QA side by side. No script error from the game in the runs read; a dozen runs were killed because the machine ran out of memory and were played again. Pictures: software renderer, NOT GPU-verified.
**Detail:** `ROWS_3.md` (SP's rows, drawn in), `ROWS_4.md` (dungeons, bosses), `ROWS_5.md` (second setting, mod, Crown, league, plot), `LOOK_1.md` (the first five minutes, with pictures).

## Verdict
**The world has begun to answer.** A quarrel is heard on the second day and settled by a vote on the seventh. People say why bread is dear and who did it. A lost fight costs a ransom and the story goes on. That is new, and it is what this game promises.
**What holds it back stands in the first five minutes and at the edges.** A newcomer sees a drawn sword in a market, a compass without his goal and a map without his inn. And where a system ends, only a sentence is left: a prison without a cell, a locked door that is open, an emperor born this morning.

| Row of the slice | Before | Now | One line |
| --- | --- | --- | --- |
| 1 Worlds and ways to begin | D+ | **D+** | Two seeds gave the same quarrel and 127 of 150 sentences the same; "A Land at War" tells its newcomer nothing of the war |
| 4 Settlements | D (C) | **not played again** | |
| 5 Dungeons | D (C-) | **D (C-)** | With the country on. The first dungeon of seed 1 cannot be finished by any key |
| 6 Bosses | - | **D- (C+)** | Good tells, real answers, over too soon; the Warden is four clicks |
| 7 Combat and movement | B- | **B-** | Spells win fights. Low beasts cannot be hit in third person, wolves cannot hurt a rider |
| 8 Quests | B- | **B-** | A story's foe can be fought, won and lost. The Crown's goal line is still silent |
| 9 Politics and war | B | **B** | The league is good. The failed plot is not |
| 10 Economy | C | **C+** | The inn's books, the forge, the burnt granary hold. Dear grain never comes down again |
| 11 A life | B- | **B-** | Wedding, heir, will, cells, stable, all by keys; the heir spoils it |
| 12 Drawn in | D | **B** | The gain of the day |
| 14 Modular | D | **D** (T's camp **B-**) | A pack works; the second setting waits for its merge |
| First five minutes, by picture | never graded | **C-** | See `LOOK_1.md` |
| 2, 3, 13, 15 | | **not graded** | They need the PC, or years |

## The ten that would improve it most, in this order
1. **Arms away in a peaceful town, the goal on the compass and on the map.** (motion; PC interface) *The owner saw it in a minute.*
2. **The great puzzles by hand,** before the country opens. (PC dungeons, in work)
3. **Low beasts struck in third person:** 1 blow of 58 landed. (batch 4 has the cure)
4. **An heir has to grow up, may not court his parent, and the realm has to know him.** Wedding on day 4, emperor on day 6. (`valley_family.gd`: `hand_on`, `court_status`) (N, U)
5. **A sentence has to be carried out:** prison, exile, the gallows are words. (`plot_desk.gd`) (U, X)
6. **"A Land at War" names its war** in the goal line, on the board and by Marta. (U, Z)
7. **The paper "they listen to":** somebody has to say where it is; Maelis has to be spoken to at her stall. (MQ)
8. **A wolf that bites the horse.** (weapons, motion)
9. **Prices that recover** after a fire. (N, W)
10. **People who know their own trade,** and do not praise the harvest beside a famine notice. (X, MQ)

## What QA got wrong, and changed
- It had walked the first evening many times and never looked at it. Every replay begins with a minute of pictures now (`pt_look.gd`).
- "The bot stands still in the crypt" was QA's own old driver. Withdrawn.
- Four answers of today were first the driver's fault and were played again before they were written down: the spells (it had put the staff away), the river (a ledge taken for the bank), the quarrel (the question stood fourteenth and was not pressed), the morning at Marta's.
