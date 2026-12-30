# Does a day still hold enough? (cloud W, 25 December)

The lead's question: from waking in Belorgard, by horse to the second nearest village, an errand there, and home before dark; five seeds,
summer and winter. **Yes, for an errand of an hour on every day of both seasons on all five seeds, and for three hours of the village's own work besides.** The clock was not touched.

**Newer than the text below (17:35 UTC):** the road post had kept the pace of the old horse (4.2 m/s) while motion's new one trots at 6.4. It keeps hers now, so every way is a third shorter by the post than
in the first measure, in which seed 3's winter work had fitted on 23 days of 90. The table is the new one.

## The table
The middle day of the season, at the road post's own hours, out at 7. "Errand" is a letter from the board (one hour). "Work" is one of the village's own
matters (three hours): the last column is the hour he is home after that instead, and on how many of the season's 90 days he is home before the sun is down.

| Seed, place | Season | Dawn | Dusk | There | Errand | Back | Home at | Fits on | With work |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1, Draunbrook, 0.9 km | summer | 5:30 | 19:00 | 2.0 | 1 | 2.5 | 12:30 | 90 of 90 | 14:30, 90 of 90 |
|  | winter | 5:30 | 19:00 | 2.0 | 1 | 2.5 | 12:30 | 90 of 90 | 14:30, 90 of 90 |
| 2, Keluthas, 1.0 km | summer | 5:30 | 19:00 | 2.0 | 1 | 2.0 | 12:00 | 90 of 90 | 14:00, 90 of 90 |
|  | winter | 5:30 | 19:00 | 2.5 | 1 | 2.5 | 13:00 | 90 of 90 | 15:00, 90 of 90 |
| 3, Evilfell, 1.2 km | summer | 5:30 | 19:00 | 3.0 | 1 | 3.0 | 14:00 | 90 of 90 | 16:00, 90 of 90 |
|  | winter | 5:30 | 19:00 | 3.0 | 1 | 3.0 | 14:00 | 90 of 90 | 16:00, 90 of 90 |
| 4, Caelawyn, 0.7 km | summer | 5:30 | 19:00 | 1.5 | 1 | 1.5 | 11:00 | 90 of 90 | 13:00, 90 of 90 |
|  | winter | 5:30 | 19:00 | 2.0 | 1 | 2.0 | 12:00 | 90 of 90 | 14:00, 90 of 90 |
| 5, Evorias, 0.8 km | summer | 5:30 | 19:00 | 1.5 | 1 | 1.5 | 11:00 | 90 of 90 | 13:00, 90 of 90 |
|  | winter | 5:30 | 19:00 | 1.5 | 1 | 1.5 | 11:00 | 90 of 90 | 13:00, 90 of 90 |

**How the numbers came.** `game/tests/w_travel/probe_w_day_enough.gd`: New Journey, Quick Begin, its own session and country with no valley drawn; the plan the
road post itself asks (`ValleySession.plan_settlement_travel`), on all 360 days of that journey's weather. A second five countries (the wizard's
own pages, `way=wizard`) say the same: the errand fits on every day (on the worst, 1.4 km off, he is home at 19:00 sharp); the work fitted on 0 to 30 winter days of 90 where the village lies 1.2 km off or more (at the old pace; not measured again).
- **Waking:** the order says 6; every bed in the game wakes him at **7** (`WAKE_HOUR`). The table uses 7. At 6 he would be home an hour sooner.
- **Dawn and dusk are the same all the year:** the sky's sun is up from 5:30 to 19:00 in every season, only lower in winter; the last light
  goes at 20:36. What makes winter longer is snow on the road (half an hour to an hour each way), not the dark.
- **An errand:** a letter from the board costs no hours by rule, only the walk and the talk: 51 to 53 minutes by keys in summer (in winter see below). A village's own matter
  takes 2 to 12 hours by its data (`hamlets/matters.json`), the middle one 3.
- **Who rides himself is far sooner:** by keys 1.2 hours there, where the post says 2.0 now (it said 3.0 and 3.5).

## Played by keys, seed 1
| Season | Woke | There | Errand | Back | Home at | The post's hours there then |
| --- | --- | --- | --- | --- | --- | --- |
| summer | 7:03 | 1.2 h, at 8:22 | 53 min | 1.3 h | **10:41** | 3.0 |
| winter, snow | 7:03 | 1.2 h, at 8:24 | **4 h 22** | 1.3 h | **14:05** | 3.5 |

The winter errand was long because he did not find the woman the letter was for until 12:45; before that he had got no nearer than 41 m to
where the map said she stood. Two runs gave the same. I did not find out why: she is to stand before her own door until noon and before the inn after it, so either she
was not out in the snow that morning, or the test's walker could not get to that door. If a player meets the same, a winter errand is
half a day and not an hour.

## What is good
- A day holds an errand with hours to spare in all five, and work besides.
- Who stays loses nothing by it. At eight in the evening in Draunbrook, a village, twenty people sat at the inn's table. He could ask how the day went, ask about
  the road, throw dice for 6, call for a song, stand them a drink for 16; later comes the old story (N's `VILLAGE_EVENING.md`). He woke at 7.

## What is not
- **The bed is dear for a small errand:** 29 copper that night in Draunbrook, where the letter had brought 33. Against a good errand or an honest day at the
  forge (75) it is fair. So staying is worth it for the village's own work or its evening, not for a letter; and a letter of an hour never needs it.
- **A village's matter does not say how many hours it takes.** "Then we pull them out again. Every one, today." takes five, and the clock jumps. That
  is what can cost him the light, and only the road post tells him, afterwards. Not changed here: the words are lane MQ's.
- The goal line and the innkeepers say nothing about getting home before dark.

## What I changed
- **The road post says it:** it named the hour of arrival, and that the stalls would be shut, never the dark. Now: "You would be there about
  21:32, after dark, when the stalls are shut." Dark is the sky's own sun (`AtmosphereRig`). The words are in `data/travel/road_travel_live.json`.
- **The guide over a shut pass names his hour of arrival too.** His line had none, and he is the slowest way in winter.
- `test_w_day_enough_live` and `test_w_day_enough_winter_live`, with a planted fault: the post as it was.

Headless; nobody has seen the longer line on a card. By the harness in the played days: the season's middle, the horse, the notice for that village.
