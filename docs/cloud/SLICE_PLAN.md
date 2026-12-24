# THE ROAD TO THE FULL SLICE

Written by the lead, 2026-12-22 evening, on the owner's order. It replaces the order of work in `PRODUCTION_PLAN.md` and `VERTICAL_SLICE_PLAN.md`; their quality bars stay in force, and so do `docs/VISION.md` and every accepted standard of look.

**The owner's order, in short:** a clear path to the full slice comes first. Nothing in work and nothing planned loses polish or fidelity for it. What does not serve the slice is written down with its owner, comes right after it, and is held to the same bar.

## 1. What the slice is
One release build in which a player, from New Journey and by his own keys, meets ALL of this, whole and finished:

| # | Part | Finished means | Owners |
|---|---|---|---|
| 1 | **Worlds** | Six presets and every way to start, each a different life after three days, told apart blind by QA; own settings change the world he walks in | PR, T |
| 2 | **The open country** | On by default. Home to a far city without a frozen frame, an unseen wall or a house appearing before his eyes; fits 16 GB and an 8 GB card | worldgen, perf |
| 3 | **Biomes and scenic places** | All 37 seen and judged on this PC, each with its own ground, plants, light, sound, beasts, and at least two places worth a detour | nature, look, Y |
| 4 | **Settlements and cultures** | Hamlet to capital for ten peoples: walls, districts, castle or its like, harbour; each kind of house in its people's form, with a keeper, a purpose and an inside | worldgen, CT, people |
| 5 | **Dungeons** | 25 generated kinds and the hand-made ones (Barrow, Vault, six new): sizes, puzzles, secrets, loot, four difficulties, each played door to door and judged | DB, dungeons |
| 6 | **Bosses** | Every one with a body of its own, tells that can be read, and an answer by parry, dodge and guard | DB, creatures, weapons |
| 7 | **Combat and movement** | On foot, mounted, thrown, shot, cast; swimming and climbing; first and third person | weapons, motion, SK |
| 8 | **Quests** | Seven great lines with their 41 endings, the generated ones and the errands; a choice is remembered a week later | MQ, Y |
| 9 | **Politics and war** | Councils, claims, decrees, plots, succession; war with hosts, battles, sieges and terms, to be joined from below or led from above | U, CT, MQ |
| 10 | **Economy** | One ledger; scarcity, caravans, trades and own businesses; no run that beats honest work beyond about twice; towns that recover | W, N |
| 11 | **A life** | Home, family, trades, needs, skills, crime and law, standing that grows | N, X, SK |
| 12 | **Drawn in** | Without a quest page the player learns what the place quarrels about and takes part: talk, trade, hearings, messengers | MQ, X, U |
| 13 | **A world that evolves** | Deterministic: same seed and same deeds, same history. Every band of VISION 4.2 holds over 300 years in all six presets; what he did is still seen years later | PR, U |
| 14 | **Modular** | Themes, presets, cultures, biomes, dungeons and quests are data; one small world of the second theme can be walked and one mod changes it | T |
| 15 | **Sound, screens, saves, speed** | Music and sound by place and event; every page at 16:9 and 21:9 and by pad; every published save opens; no hitch at a door | AU, T, perf, lead |

**Details that belong to row 7 and are easily forgotten:** a net and a flask with their real bodies and effects; Storm's bright core at two metres in first person; the pommel below the fist in first person; Aldric's poise against a second heavy blow; leaves that stir where a shot goes through; a fall flat on the back, for foes and for the hero.

**Finished**, for each row, is all six: reached by keys in the release build; holds under save and load; judged by the lead on real frames; its test has a planted fault that is caught; QA grades it B or better; it is fun.

## 2. The critical path
Each stage has one gate. Work of later stages goes on beside it where it does not get in the way.

**S0. The playtest** (tonight's line, `claude/trial-s4b`). Horse, barrow for old journeys, the Vault's hole, a night at the Flagon; pictures, QA's replay, engine audits, release build, 100 starts. Gate: the owner's yes to publish.

**S1. One tree.** The playtest line and the cloud tree become `claude/one`; from then on nobody works on another base.
 - Z builds it: the batch QA passed + W's join + the newest trial. Conflicts are settled once, by W's `JOIN.md`.
 - The PC takes it as soon as it imports, and does not wait for the whole list: DLLs, goldens, caches, all published saves, first pictures.
 - Gate: core list green, saves open, seven players of QA without a crash.

**S2. Every eye on it.** All "PC must look at" lists are photographed and judged by the lead: people, pages, dungeons, towns, magic, war, trades. Faults go to their lane, the worst first. Gate: no picture below the bar left open; QA grades every row of section 1 for the first time.

**S3. The country opens.** Memory (four steps), hitches, ways rule, silhouettes, laid towns in the save. Gate: an hour's ride home, village, town, city and back, with numbers; the switch goes on by default.

**S4. Whole and full.** In parallel, by the table's rows: cities and castles, peoples' building forms, 37 biomes, bosses' bodies, all dungeons, seven lines, war from both sides, being drawn in. Gate: every row at "finished" but for balance.

**S5. Lived in.** QA plays thirty days in each preset as six kinds of people, and centuries run beside it. Fun, pace, balance, words, difficulty. Gate: every row B or better, none dull; the bands of VISION 4.2 hold.

**S6. The production build.** 12 shots of 12 at both sizes, strict checks, the full lists, patched engine, 100 cold and warm starts, smoke and flow; to `main`. The owner decides on publishing.

## 3. Who does what now, and next
| Lane | Now | Then, for the slice |
|---|---|---|
| **lead (PC)** | S0; every picture | S1 on the PC, S2's judging |
| **perf** | the save copied in parts; the playtest's audits | S3 hitches with worldgen; crowd and slowest frames |
| **worldgen** | the country's memory, steps 1 to 4 | S3 whole; then building forms, cities, castles, harbours |
| **look** | banks and slopes | S2 photographer; light and ground of the biomes; scenic places with Y |
| **nature** | trees as one branch | the 37 biomes, plants first, six at a time |
| **people** | the inn's tables, hands, food; silence in danger | ten peoples' dress; court, council and battle; crowds |
| **motion** | swimming | climbing out, walking round things, mounted fighting |
| **weapons** | barrow runs, the lance | bosses' three answers with DB; balance over all arms and foes |
| **creatures** | deaths and moments | a body for every boss; beasts by biome |
| **dungeons** | the barrow, the Vault's hole | S2 for 25 kinds; hand-made ones built with DB; roost; fire and burnt houses |
| **Z** | the batch, next2 | S1: `claude/one`, then a batch a day into it |
| **W** | the join | one ledger; outlying markets; trade talks that move a price |
| **U** | siege, enlisting, the messenger | war whole, both sides, small realms with weight |
| **MQ** | a night at the Flagon | the world draws him in; the seven lines on real frames |
| **CT** | three towns walked | council hall, court, guild and market as places where something is decided; insides |
| **N** | fights know no sleep; the purse | a month of honest work worth living; home and family |
| **X** | sleep in slices, gaps of a life | standing that grows from nobody to a man of rank, felt in every talk |
| **Y** | threads for days two to four | scenic places and their stories, by biome |
| **DB** | the six by hand, the bots | difficulty, length and bosses after play |
| **SK** | magic on the batch | composer and schools whole, casters under law |
| **T** | its list on the batch | second theme walked, mod kit, pages by pad |
| **QA** | the batch, then the playtest | grades section 1 after every stage; thirty days in S5 |
| **PR (new)** | six presets and ways to start, played and measured | S5's centuries |
| **SP (new, 23 Dec)** | the spec ledger, orders out of it, gauges of breadth, depth, events, fun and determinism | reads and acts on `SPEC_REPORT.md` |
| **AU (started 23 Dec)** | sound and music by place, people and event | mix, listened to by the lead |
| **GT3, GT4** | test runners | the same |

## 4. Rules that keep it straight
1. **One tree.** After S1, a branch older than two days is merged forward before anything new is added to it.
2. **Small batches, daily.** Named suites for a batch; the full list at a stage's gate only.
3. **The path first.** A lane with a job on the current stage's gate does that before anything else. A finished lane asks for the next item; it does not wait.
4. **No trade of quality for speed.** What is not good enough stays out and is named; it is never let through thinner. No arbitrary limits of time either.
5. **Repair before adding.** A fault a player would meet outranks a feature.
6. **Nothing is lost.** Whatever is put off goes into section 5 with its owner the same day.

## 5. Right after the slice, at the same bar
Kept here so that nothing is forgotten; each is taken up when the slice stands, in this order, unless a gate needs it sooner.
| Item | Owner |
|---|---|
| Second theme's full world with its own look, beyond the walked proof | T, worldgen |
| 397 English strings still to move, then languages | T |
| Houses out in the country that burn, are mended and built on (the record foresees it already) | worldgen, dungeons |
| Large boats, sea journeys, islands at full depth | N, motion |
| Cooperative play, for which saves and players are already kept separate | lead, later |
| Mod browser and guide for makers | T |
| Photo mode's extras, credits | look, T |
| Smaller cards and weaker PCs: presets measured on them | perf |
| The held sounds, the repository's history, reporting the engine's fault | the owner decides |
| Every "seen, not touched" of the STATUS files | its lane; QA keeps the list in `qa/LATER.md` |

If a lane finds something intended that stands neither in section 1 nor here, it adds it here and tells the lead.

## 6. Where it stands
| Stage | State, 2026-12-23 05:45 ET |
|---|---|
| S0 | **DONE: published 23 December, `playtest-2026-12-23`, 34a68b2fa, 173582280 bytes, 100 of 100 starts clean** |
| S1 | `claude/one` = 022f03905. Next candidate `cloud-z-next4` (war, siege, league, the world draws him in); its Windows DLLs are being built. PC batches 1 (5bd352fbf) and 2 (natural slopes, beasts near the hero, music) at GT7. Then the six worlds that differ (`cloud-pr-next`) before everything else |
| Batch | ways 05c7bd30e READY; crowns bf9fac189; wide-bodies 5eed965ae; lance b9208294d; people-2 91221f037 (six suites out); masonry 0d8f357bb (rebake); spider 2a0dec577 (spider7 out, my look); hit 42cae4e84 (film); apothecary 5c17e1cff; U's league ed11a46af; HUD prompt f721f6dd5 |
| Held | near bda6c70a6 (town shown twice for some frames); far woods a21135094 (one view left); nature (thorns, trunks); ten peoples (skirts, hands, sack, hats) |
| S2 | the ledger is out: 660 demands, 18 met, 426 partial, 95 not reachable, 73 missing, 48 not measured. Every missing row has a lane or stands in section 5 |
| S3 | ways ridden by cart measure on seven sets; great water with harbour, castles in fortress towns, near: worldgen. **What keeps the country off now:** the hero held 6.0 and 7.5 s with a window (perf, first task); far ground and silhouettes (look, one mend to run); no hour's ride measured. The planner showed only 7 of 37 lands: new choice and climate in work |
| S4, S5 | the Vault's Warden becomes a live fight (weapons); 25 bosses measured blow by blow; twelve bosses' bodies, 14 to come; about 25 beasts of their own; new lanes DG (digging, building, hamlet) and WE (weather that acts) |
| Row 1 and 3, 06:15 ET | **Worlds that differ, the lead's orders:** lands chosen anew: temperate worlds 8.5 lands on the mean, 38 different sets in 40 seeds (before: 6 lands, 23 sets in 1000 worlds); in recount. **The home basin follows the world's climate** (until now a temperate meadow in every world): worldgen with nature and look; temperate stays as it is, begun journeys keep theirs. **Old battlefields of the history are laid in the country** (warscar), S4. One truth for land and climate between Chronicle and country: list first |
| Row 1 and 3, 07:50 ET | **The home village gets a plan of its own.** Seen on the five-climate sheet: the land differs, the square is the same in every world. The guided journey keeps Belorgard; every other new world gets a home village by its own plan (form, 20 to 45 houses, its people's house forms), with the needed places found by role, never by a fixed coordinate. First step, worldgen: the list of everything that knows Belorgard by coordinate. Must stand before S4 is called whole |
| Row 1 and 3, 08:05 ET | **Home village, decided:** no second plan in Belorgard's basin; the home of every world but the guided one is a village of the country, made by the town maker. A: a duty list (inn and bed, smith, market, healer, watch with court, temple, stable, homes, ferry, waystone) met by role in EVERY town, used by keys in 40 towns; B: green, quay, hill with keep as true layouts, eight homes on a sheet; C: journeys begin there, quests, compass and map find people by role; D: the basin as ordinary country, after S3. Worldgen, A now |
| Row on dungeons, 07:50 ET | **Great puzzles by hand** (QA ROWS_4: 7 of 36 places could not be finished by any key). The dungeons lane builds a handle on each thing itself, no panel; the country does not open before `test_site_puzzles_by_hand` is green |

## 7. The order from 24 December (it wins over section 3 where they differ)
**The owner, 24 Dec 12:22 ET:** full but optimal capacity, "with a priority on the full production slice open country/full procedural poi build".

1. **The country opens.** One tree, `claude/pc-country`, joined by the lead: worldgen's home, nature's bodies, look's lands, slopes' border, perf's nearest ground first, the puzzles by hand, next5. Then the quiet ride, the hour's ride with numbers, and the switch goes on. None of the conditions is dropped.
2. **All 88 kinds of place get a body:** `PLACE_BODIES.md`.
3. **Towns of their own form** (worldgen, CT, people) and **a real dungeon behind every mouth** (DB, dungeons).
4. Work begun is finished and named READY; nothing else new is opened before these.
5. **Capacity:** headless suites run in the cloud, by request, not in the PC's queue; the PC's memory is for windows and pictures. A suite once for a sha, never twice without a cause.
