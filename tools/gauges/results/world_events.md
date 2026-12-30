# Gauge: world events

**Again on d972e8f90c (30 December, evening, six presets, seeds 1 to 3; `chronicle/` has not moved since the table below): no decree, election, trial, riot or flood in 18 histories of 300 years **without a player** (votes are not in this commit; they come with batch 12 and only where a player lives); plots in 0 of 3 histories of the Frontier and 1 of 3 of the Old Empire within a hundred years; longest stretch without a great event 8 years in the median, 13.2 at worst.**

Measured on `claude/cloud-z-r29` 2d2800f270, 30 December 2026, by `python3 tools/gauges/world_events.py` (six minutes). "Known" counts the living notables who hold the event in memory. The run of 23 December on 533491564 is in this file's history.

## Against 23 December
- **Better:** a yearly feast in every world (none before); the longest famine 3.4 years instead of 149; plagues, successions and fallen realms are remembered (nobody knew of one a month later before); wars name a cause in most cases (a peace that ended, a revolt), where 75 of 100 named none; a town is captured a quarter as often, so a siege is an event again.
- **A crown taken by force** happens in 22 of 60 histories (none before).
- **Still so:** no plague and hardly a famine names a cause; two of three sieges and nearly every battle are forgotten within a month; nothing in ruins a year later; elections, trials, riots, floods and decrees never happen in the histories; the Frontier has hardly a plot in a hundred years (1 seed of 10).
- **Quieter:** the longest stretch without a great event is 6.6 years in the middle and 21.6 at worst (4.6 and 18.6 before).

World events: 6 presets x 10 seeds, 300 years. Median per run; lowest to highest preset median.

| Event | by year 30 | by year 100 | by year 300 | seeds without it by year 300 | lasts, days (median, longest) | begins from | ends by | known after 1 month / 1 year / 10 years | ruins a year later |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| wars | 18.75 (7 to 140) | 50.5 (44.5 to 574) | 275 (79.5 to 1769) | 0 of 60 | 120, 990 | a peace 56%, a revolt 11% | peace 83%, a realm fell 16%, still on 0% | 100% / 99% / 91% | - |
| sieges | 29.5 (5 to 281.5) | 75.5 (26.5 to 1173) | 268 (101 to 3667) | 0 of 60 | 33, 720 | a war 100% | lifted 61%, town taken 38%, still on 0% | 17% / 2% / 0% | 0% |
| sacks | 4.25 (0 to 35) | 10.5 (1 to 120.5) | 65.25 (17 to 368) | 0 of 60 | a moment | a captured town 74%, a war 25% | at once 100% | 86% / 73% / 6% | 0% |
| famines | 32.5 (4 to 183.5) | 96.5 (22.5 to 748.5) | 504.25 (101.5 to 2180) | 0 of 60 | 75, 1211 | nothing named 65%, a drought 33% | fed again 99%, still on 0% | 3% / 1% / 1% | 0% |
| plagues | 4 (1.5 to 8.5) | 13.75 (6.5 to 31.5) | 40 (16.5 to 100.5) | 0 of 60 | 360, 360 | nothing named 100% | ran its course 99%, still on 0% | 96% / 94% / 79% | - |
| successions | 6 (3.5 to 15.5) | 22.25 (16 to 74) | 99 (48 to 236.5) | 0 of 60 | a moment | a death 91%, a plot 8% | at once 100% | 99% / 99% / 83% | 0% |
| plots | 0.25 (0 to 19) | 1.25 (0 to 139) | 10.5 (0 to 395) | 7 of 60 | 202, 8248 | nothing named 97%, a succession 2% | closed 99%, still on 0% | 0% / 0% / 0% | 0% |
| feuds | 242.75 (128.5 to 978.5) | 765 (456 to 2967.5) | 2020.5 (1236 to 7249.5) | 0 of 60 | 7, 25 | nothing named 100% | moot 82%, failed 17%, still on 0% | 66% / 40% / 0% | 0% |
| festivals | 1011.5 (413 to 2575.5) | 3361.5 (1379.5 to 8515.5) | 9805.75 (4143.5 to 25185.5) | 0 of 60 | a moment | nothing named 100% | at once 100% | 0% / 0% / 0% | 0% |
| raids | 1477.5 (278.5 to 3367) | 5442.25 (884.5 to 10512.5) | 19109 (2547.5 to 35397.5) | 0 of 60 | a moment | a quarrel or threat 81%, nothing named 13% | at once 100% | 2% / 0% / 0% | 0% |
| battle | 70.25 (3 to 381.5) | 168.75 (41.5 to 1326) | 546 (193.5 to 3853) | 0 of 60 | a moment | a war 100% | at once 100% | 3% / 0% / 0% | - |
| town captured | 5.25 (1 to 134.5) | 15.75 (6.5 to 530.5) | 75.25 (21.5 to 1604) | 0 of 60 | a moment | a war 100% | at once 100% | 26% / 11% / 0% | 0% |
| revolt | 2.5 (1 to 18.5) | 6.75 (3.5 to 81.5) | 34.5 (11 to 251) | 0 of 60 | a moment | a plot 37%, a captured town 29% | at once 100% | 0% / 0% / 0% | 0% |
| realm falls | 2 (0 to 19) | 6.25 (2 to 84) | 35.25 (10 to 251.5) | 0 of 60 | a moment | a captured town 94%, a claim of blood 3% | at once 100% | 100% / 99% / 97% | 0% |
| succession disputed | 0 (0 to 1) | 0.25 (0 to 2.5) | 1.25 (0 to 7) | 17 of 60 | a moment | a succession 100% | at once 100% | 0% / 0% / 0% | 0% |
| coup | 0 (0 to 0.5) | 0 (0 to 10) | 0 (0 to 35.5) | 38 of 60 | a moment | a plot 99%, a disputed crown 0% | at once 100% | 100% / 98% / 75% | 0% |
| league | 1 (0 to 6) | 2.25 (0 to 16) | 3 (0 to 53.5) | 15 of 60 | a moment | nothing named 57%, a war 42% | at once 100% | 0% / 0% / 0% | 0% |
| drought | 8.25 (3 to 22) | 27.25 (12 to 74) | 84.25 (40 to 206.5) | 0 of 60 | 180, 180 | nothing named 100% | rain 99%, still on 0% | 0% / 0% / 0% | - |
| fire | 2.75 (0 to 26) | 6 (2 to 90.5) | 34.75 (4.5 to 279) | 0 of 60 | 1, 2 | a sack 91%, nothing named 4% | put out 100% | 0% / 0% / 0% | 0% |
| execution | 0 (0 to 2) | 0 (0 to 16.5) | 0.75 (0 to 58) | 27 of 60 | a moment | a plot 100% | at once 100% | 50% / 28% / 0% | 0% |
| exile | 0 (0 to 9.5) | 0 (0 to 75.5) | 1.5 (0 to 185) | 23 of 60 | a moment | a plot 81%, a succession 18% | at once 100% | 0% / 0% / 0% | 0% |
| decree | 0 (0 to 0) | 0 (0 to 0) | 0 (0 to 0) | 60 of 60 | a moment | - | - | - | - |
| wedding | 13 (10.5 to 41.5) | 23.5 (18.5 to 70) | 72 (39.5 to 161) | 0 of 60 | a moment | nothing named 100% | at once 100% | 0% / 0% / 0% | 0% |
| election | 0 (0 to 0) | 0 (0 to 0) | 0 (0 to 0) | 60 of 60 | a moment | - | - | - | - |
| trial | 0 (0 to 0) | 0 (0 to 0) | 0 (0 to 0) | 60 of 60 | a moment | - | - | - | - |
| riot | 0 (0 to 0) | 0 (0 to 0) | 0 (0 to 0) | 60 of 60 | a moment | - | - | - | - |
| flood | 0 (0 to 0) | 0 (0 to 0) | 0 (0 to 0) | 60 of 60 | a moment | - | - | - | - |
| colony founded | 0 (0 to 7) | 0 (0 to 7) | 0 (0 to 7) | 50 of 60 | a moment | nothing named 100% | at once 100% | 0% / 0% / 0% | 0% |
| situation: shortage | 264.25 (20 to 1747) | 816.25 (125 to 7214.5) | 3868.5 (636 to 21121) | 0 of 60 | 8, 14 | nothing named 72%, a drought 21% | failed 91%, moot 8%, still on 0% | 11% / 1% / 0% | 0% |
| situation: threat | 565 (164 to 1405) | 2033.25 (537 to 4622) | 6375.5 (1628.5 to 13970) | 0 of 60 | 9, 22 | nothing named 62%, another event 37% | moot 66%, failed 33%, still on 0% | 56% / 32% / 0% | 0% |
| situation: debt | 22.5 (4 to 565) | 87.5 (18 to 2455.5) | 345.25 (69.5 to 7033.5) | 0 of 60 | 7, 18 | nothing named 100% | moot 70%, failed 29%, still on 0% | 50% / 23% / 0% | 0% |
| situation: missing_person | 209.25 (99.5 to 883) | 760 (370.5 to 2934) | 2144.25 (1078 to 8389.5) | 0 of 60 | 5, 12 | nothing named 100% | moot 58%, failed 41%, still on 0% | 61% / 36% / 0% | 0% |
| situation: caravan_missing | 196.5 (143.5 to 1032.5) | 754.75 (502 to 4156) | 2913.75 (1567 to 13335) | 0 of 60 | 3, 9 | nothing named 78%, a lost caravan 21% | moot 90%, failed 9%, still on 0% | 58% / 33% / 0% | 0% |

Longest stretch with no great event anywhere: median 6.6 years, worst 21.6.

MISSING or rare (fewer than half the seeds within a hundred years):
  plots: frontier_colonies 1 of 10

## A world with a player in it is rougher (d972e8f90c, 30 December)
    python3 tools/gauges/world_events.py --player 60 --seeds 1-3
**The roads take caravans only while a player lives in the world** (`sys_economy.cpp`, "live caravan hazards", so meant). In the same six years 18 worlds lose 4,699 caravans with a player and 319 without; missing-caravan quarrels 5,765 against 1,544, shortages 2,995 against 2,574, famines 332 against 272. **So the bands of 300 years, all measured without a player, are those of a gentler world than anybody plays.**

18 worlds, years 60 to 66; a player joins the greatest town at the start.

| Event | without a player | with one | worlds that have it with one |
| --- | --- | --- | --- |
| battle | 367 | 345 | 10 of 18 |
| caravan raid | 319 | 4699 | 18 of 18 |
| colony founded | 0 | 0 | 0 of 18 |
| coup | 1 | 0 | 0 of 18 |
| decree | 0 | 0 | 0 of 18 |
| drought | 45 | 45 | 15 of 18 |
| election | 0 | 0 | 0 of 18 |
| execution | 3 | 4 | 2 of 18 |
| exile | 15 | 9 | 2 of 18 |
| famine | 272 | 332 | 16 of 18 |
| festival | 4138 | 4130 | 18 of 18 |
| fire | 19 | 26 | 5 of 18 |
| flood | 0 | 0 | 0 of 18 |
| league | 2 | 2 | 2 of 18 |
| monster raid | 2665 | 2736 | 18 of 18 |
| plague | 16 | 16 | 12 of 18 |
| raiders strike | 3497 | 3422 | 18 of 18 |
| realm falls | 17 | 18 | 4 of 18 |
| revolt | 25 | 22 | 8 of 18 |
| riot | 0 | 0 | 0 of 18 |
| sack | 30 | 38 | 8 of 18 |
| siege | 281 | 271 | 12 of 18 |
| situation: caravan_missing | 1544 | 5765 | 18 of 18 |
| situation: debt | 698 | 682 | 17 of 18 |
| situation: feud | 1159 | 1165 | 18 of 18 |
| situation: missing_person | 1276 | 1241 | 18 of 18 |
| situation: plot_forming | 34 | 28 | 5 of 18 |
| situation: shortage | 2574 | 2995 | 16 of 18 |
| situation: threat | 2416 | 2421 | 18 of 18 |
| succession | 32 | 29 | 16 of 18 |
| succession disputed | 0 | 0 | 0 of 18 |
| town captured | 102 | 110 | 6 of 18 |
| trial | 0 | 0 | 0 of 18 |
| war | 143 | 140 | 12 of 18 |
| wedding | 26 | 22 | 13 of 18 |

