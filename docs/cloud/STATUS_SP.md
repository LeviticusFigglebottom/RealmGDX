# STATUS SP: the spec ledger and its gauges

**2026-12-30, 16:55 UTC: new session, the lead's order of 16:50 (the whole measure again). Branch `claude/cloud-sp-m2`, measured on the named round-two sha d972e8f90c.** The section below is of this morning, on 2d2800f270.
- **17:40 UTC, running:** six graders play their rows by keys (drivers in `game/tests/gauges/rows/`), the ledger's 227 cited key suites run on the sha itself (`tools/spec_ledger/graded/results.tsv`), breadth goes over the six presets. Memory holds three games at most, so this takes the evening.
- **Done:** determinism of the history, 12 worlds, five ways: no difference. World events, 18 histories without a player: plots are rare (in none of 3 histories of the Frontier, 1 of 3 of the Old Empire within a hundred years); no trial, riot or flood. **Corrected, 20:30 UTC (PR's letter):** votes need a player in the world. The gauge has one now (`--player 60`): on d972e8f90c still no vote, for the commit does not have them; with batch 12's `cloud-pr-weddings` 162 in six years, in 11 of 18 worlds.
- **New, for the lead and PR: a world with a player in it is much rougher than the one all our bands were measured on.** In the same six years 18 worlds lose 4,699 caravans with a player and 319 without (meant so: the roads take caravans only then), and have 332 famines against 272. The 300-year bands of VISION 4.2 were never measured on the world he plays. To decide: measure the bands with a player from now on, or let the roads be as dangerous without one.
- **Breadth, six presets:** as this morning but for three cells. 7 of 11 peoples and every city stand in none of the six countries.
- **Dropped features:** three more have a carrier since this morning: round rooms (batch 11), the great water (`prod-slopes-seas`), the named captain (`prod-people-b11`). 13 are still with nobody.

**2026-12-30, begun 03:20 UTC: new session, the lead's order of 30 December. Branch `claude/cloud-sp-r29`, measured on `claude/cloud-z-r29` 2d2800f270.** Everything under "Now" further down is of 23 December and on 818bd4e47.

## 30 December, 03:35 UTC: all rows graded anew
**665 rows: 162 met (44 on 23 December), 421 partly, 18 out of reach (85), 19 missing (69), 40 not measured, 5 put off.** `SPEC_REPORT.md` is new, by pillar, with the twelve widest gaps.
- **83 of the 162 were played by QA; 79 were met only by a suite that presses keys**, with a green result on the gate. The ledger's check tests both (planted faults) and the pages show the second number in brackets. What only a soak or a test without keys proves stays partly there, the bands of VISION 4.2 among them.
- **No play and no gate run is on 2d2800f270 itself.** The newest are on 6cde800646 and e0bbd9badb, its ancestors.
- **To correct in the order: towns have no quarters on this commit.** `claude/prod-worldgen-number4` is not in it; new journeys get country number 2, the near one. Squares, cliffs, composed dungeons and the foes' senses are on branches too.
- **Fell back:** V123 crime and law (AUDIT_13 rows 8 and 10, H2), V198 the first hour.
- **Two regressions, red on 6cde800646:** `test_pleas_play` (an answered plea never ends; green on 25 December, red on 86ae59887d) and `test_valley_deeds_live` (story:petition not active in the journal).
- **My gauges had QA's fault of 03:00** and began in the old room of the Flagon. Mended (`game/tests/gauges/as_player.gd`): a gauge stops when its journey is not a new player's.
- 53 rows could not be looked at again and say so.

**The gauges on 2d2800f270** (results in `tools/gauges/results/` on `claude/cloud-sp-r29`; 04:33 UTC):
| Gauge | State | In one line |
| --- | --- | --- |
| World events, 60 histories of 300 years | done | a feast every year, longest famine 3.4 years instead of 149, wars name a cause, crowns taken by force in 22 of 60; plagues still name none, sieges are mostly forgotten in a month |
| Determinism | done | history: 12 worlds, five ways, no difference. The walked town: the same four ways. 60 against 30 frames a second: the two small differences of 23 December (S08), nothing new |
| Breadth, 9 worlds | done | notices he can act on 15 to 17 a month where it was 0 or 1; 7 to 15 kinds of dungeon; no two presets are one world any more; his own town still sees only carts and feasts |
| Fun, 4 journeys | done | first danger after 8.6 to 11.5 minutes, never in one; reading 60 to 75 % of play (47 to 53); 21 errands taken, none done; worlds 15 to 26 % alike in words (half before); the collector says one line 5 to 11 times (order to U). Four earlier runs of today are void, reasons in `fun.md` |
| Depth | done | 191 moments with a choice (88 before), 92 real decisions (60); half of the new moments are a thing to look at. **It found a fault of loading:** after F9 a villagers' matter that opened in the first timeline never opens again (order to MQ, `gauge_load_twice.gd`). Its week columns cannot be read this time, reason in `depth.md` |

**`claude/cloud-sp-r29` for Z, no hurry:** only `tools/gauges/`, `tools/spec_ledger/` and `game/tests/gauges/`; no game file, no `chronicle/`, no golden, no cache. Merges clean with the newest `cloud-z-r29`. `data_tools_ci`: 111 of 112 green, four of them only after `scipy` was installed here; the red one is `test_list_guard` over `test_site_level_ahead.gd`, unlisted at 2d2800f270 and listed since. op_lint, signal_fit and public_lint clean. **Not run:** the core list, `overhaul_checks_ci`, the long self-tests of breadth, fun and depth (their plants without Godot are green; two plants of breadth were tried in play and caught). `gauge_load_twice.gd` came after the lints ran.

**Dropped features:** 54 branches, 37 features: 3 in the base, 9 carried, 9 carried in part, **16 by nobody**. Orders are in INBOX_LEAD, the table at the end of `SPEC_LEDGER.md`.

**`cloud-z-r29` 820c11a05, 09:35 UTC, read only:** it cures the lost loot line after a lord (V58), the dead man's cry (O18, H1) and two dates of the journal (A72). Nobody has played them there, so no state moves.

**Waiting, for a written reason:** the graded rows can move only when QA has played a named sha or a batch joins. All five points of the order of 30 December are done.

**Next for SP:** when Z names the round-two sha and batch 11: `ledger.py --arrived REF`, then the rows its merges touch (O05 to O11, O04, V62 and the weapons' first). The next page for the owner then, or six hours from now.

## Now
**READY for Z: `claude/cloud-sp-gauges` `fdccb01ae749c8b11d3d6a1d18ede2257bb09500`,** on `claude/one` 818bd4e47. It adds the ledger's data and five gauges with their results; only files under `game/tests/gauges/`, `tools/gauges/`, `tools/spec_ledger/` and rows in `tools/ci/`. No game file, no `chronicle/`, no golden, no knob, no DLL. Gates on it: `data_tools_ci` 103/103, `test_gauge_depth` green, op_lint, signal_fit, public_lint clean. **Not run on it:** the core profile, `chronicle_ci`, `overhaul_checks_ci`; the long self-tests of breadth, fun and depth ran on earlier commits.

| Part | Command | Measured on | Planted faults |
| --- | --- | --- | --- |
| The ledger (`SPEC_LEDGER.md`), 638 rows | `tools/spec_ledger/ledger.py` | 818bd4e47, by reading and QA's plays | 9 caught, in CI |
| World events | `tools/gauges/world_events.py`, 3 minutes | 533491564; next5 and U's join ahead of their merge | 2 caught, in CI |
| Determinism | `tools/gauges/same_history.py --valley`, 7 minutes | 818bd4e47 | 2 caught, one in CI |
| Breadth | `tools/gauges/breadth.py --quick`, 10 minutes | 818bd4e47; ten seeds and the country on: 533491564 | 3 caught, by hand |
| Fun in numbers | `tools/gauges/fun.py`, half an hour a journey, 4.5 GB | 022f03905 | 3 in CI, 2 played |
| Depth, and who can do what in each world event | `tools/gauges/depth.py`, hours | 022f03905 | 19 checks in CI |

**638 demands: 44 met by a player, 391 partial, 85 built but not reached, 69 missing, 44 not measured, 5 put off by the lead.**

**What the depth gauge found** (`tools/gauges/results/depth.md`): 273 choices, 60 real decisions, 55 still different a week later. Deepest: trade, nature, talk. Weak: skills never close or open anything (S28), being wanted shuts nothing (S26), storming one's own town is not remembered (S27), a traveller has nothing in politics (S29). **A fault, reproduced on 818bd4e47: what is done at a work station is never loaded from a save (S25, Z).**

**Next, for whoever goes on:** when next5 becomes `claude/one`: `ledger.py --arrived origin/claude/one`, breadth and world events again, then QA's next twenty. The report for the owner is due every six hours, next about 21:00 UTC. At most three Godots at once on this machine.

**From 022f03905 to 818bd4e47.** Up, 26; twenty of them met, by QA's keys: V12, V46, V50, V72, V96, V99, V102, V109, V119, V123, V130, V135, V198, G056, P23, P75, A35, A73, A95, S09. **Down: none.** Seventeen rows are new since this morning's 621: S14 to S16 by the fun gauge, S17 to S24 out of QA's `ROWS_3` to `ROWS_5`, `LOOK_1` and Z's long play, S25 to S30 by the depth gauge.

**53 rows wait for next5**, 15 for MQ's join, 12 for W's trade, 10 for T's, 8 for U's.

S21, a sentence carried out: X and U had both taken it; settled at 14:41 UTC, **U owns it**.

**What the fun gauge found** (`tools/gauges/results/fun.md`): never empty, but little at stake (no fall in 163 waking hours), one goal line for 10 to 22 minutes, 28 errands taken and none done, and Wendel's 30 lines in 70 seconds. **QA's limit of four notices in ten minutes is counted in the game's minutes:** in minutes of play it is a notice every 16 to 27 seconds. Please weigh the limit.

**What the breadth gauge found** (`tools/gauges/results/breadth.md`, 28 worlds): of 15 to 85 notices a month none or one is about a town he can go to (S10). Presets differ no more than seeds do: 20 percent of what he lives in and does; three pairs of presets are one world under another name (V03). Of 25 kinds of dungeon one is in reach, four with the country on; no great boss, three with it on; eight bosses stand in no world counted. In 30 days none to three kinds of event come to his own town (S11).

## What the determinism gauge found
- The history is the same in 12 worlds over a year: again in another process, hour by hour, in uneven steps, with 8 workers, and across a save.
- The walked town is the same over ten days: twice in one process, in another process, with 4 workers, across a save.
- **The real scene at 60 and at 30 frames differs in small things (S08):** which idle lines were spoken; and after an hour of walking, his place by 3 mm and the climbing he is credited with, 15 % more at 30 frames (`sk_hooks_grit.gd:118`, for SK, not urgent).
- Small: the save rounds the last bit of a weight (1.9500000000000002 comes back as 1.95). The gauge compares to twelve places.

## What the world-events gauge found (6 presets, 10 seeds, 300 years)
- No festival and no crown taken by force in 60 histories.
- Sieges are common (55 to 1,386 a century by preset), yet no event is written for one, so nobody remembers it.
- Famines last half a year in the median, but 1.4 % last over five years, the longest 149 years (S05).
- 75 % of wars and all plagues name no cause. No notable holds a succession or a realm's fall in memory a month later; wars are remembered.
- The world is never quiet: longest stretch without a great event 18.6 years, median 4.6.

## Orders sent (23 December)
PR S05, S01, G019. U S02, S03/S04, S06. MQ V88, G047. X A100, V129. W A112/P146. CT P50. SK P06, G124. DB P24. T P94/G091.

**For the lead to pass on: lanes without an inbox here.** Five rows each, the most missed first; the earlier list (net and flask V77/V78, crates G095, stances G101, torch A53, ladder A27, leaves V82) is in the ledger.

| Lane | Row | Order |
| --- | --- | --- |
| people | A45 | Townsfolk stand and sit, but none carries goods or runs from rain. Wanted: two residents who carry real wares between houses, and shelter in rain. Measured: one shadowed for 24 hours, one rainy noon, by keys. |
| people | G045 | Needs are only words in talk. Wanted: a hungry, tired or frightened person does something else that day, plain to see. Measured: QA picks the one with the unmet need out of three by watching alone. |
| people | G050 | People marry and plot, but none steals or kills by own choice. Wanted: theft and murder of a rival, with a trail in the town. Measured: about one a season in the history; QA finds one culprit by asking. |
| people | G046 | Two ambition slots stand empty in every person. Wanted: five ambitions for notables, each ending in success or failure as an event. Measured: both events in the soak, one told in town. MQ hangs its quests on them. |
| people | G043 | Eight traits, and a player sees none. Wanted: a gesture, a pace or an act for each end of three axes. Measured: QA names bold, greedy and hot townspeople by watching one evening, right in two of three. |
| creatures | P37 | In the home valley one meets wolves, boar, spiders and stags, and little else of 107 species. Wanted: six more with bodies and habits of their own in its woods, hills and water. Measure: QA meets each within three days. |
| creatures | A46 | An intruder at night hears no dog, and beasts in town are only scenery. Wanted: a yard dog that barks at strangers after dark and wakes a witness. Measure: QA steals with and without the dog near and is seen only with it. |
| creatures | V33 | The country has beast lists by biome, but road beasts partly lack bodies. Wanted: three beasts of its own, bodied and moving, for each of the first six biomes. Measure: the PC frames 18 beasts and the lead passes each. |
| creatures | A54 | Foes do not care about light. Wanted: one kind that shrinks from a flame and one that comes to it, as their traits say. Measure: a test with a lit and an unlit brazier shows three metres' difference in where each stands. |
| dungeons | A53 | He walks into dark places with nothing in his hand. Wanted: a torch or lantern in the off hand that lights, burns down and gives him away. Measure: QA crosses the barrow by it, runs out once, and a goblin sees it sooner. |
| dungeons | A57 | 25 kinds of dungeon exist and none can be entered while the country is shut. Wanted: one generated mouth inside the home basin, a walk from town. Measure: QA finds it from talk, plays it door to door and reloads inside. |
| dungeons | A56 | The Vault's five seals open by a button after two seconds of clicks. Wanted: four that ask for hands and matter, such as weight, fire or water, each with two answers. Measure: QA opens each both ways and never by a button. |
| dungeons | P40 | Barrow dwellers stand and wait, day and night. Wanted: a watch roster with a guard, a sleeper and one who goes out for food. Measure: QA comes at noon and at midnight and finds different ones awake, one of them asleep. |
| dungeons | V56 | 426 room plans pass the lint, but their furniture is not built, so rooms look bare. Wanted: each plan's props in its room, with a clear way through. Measure: a contact sheet of twenty rooms, each named by its purpose at sight. |
| lead | G141 | The plan starts in first person, the game opens in third, and two settings disagree. Wanted: the owner's word, then one default in both places. Measure: a fresh journey opens in the chosen view and Settings says the same. |
| lead | A125 | No release build exists of the one tree, so no player can meet anything in it. Wanted: an exe of claude/one. Measure: smoke 8 of 8, flow 8 of 8, 100 starts without a crash. |
| lead | P150 | The title page offers cooperative play that leads to a lobby nobody can join. Wanted: the link gone for the slice. Measure: every line on the title page leads to something that works. |
| lead | G161 | Some valley systems serve only the first seat, against the rule of the plan. No player notices today, but it grows dearer. Wanted: a list of every such place. Measure: a lint counts them and the number may only fall. |
| lead | A130 | The rules of fire, water and matter were last proved equal to the original on 10 December, and their source has changed since. Wanted: a new run on the PC. Measure: 226 of 226 files equal, or each difference explained. |
| look | V201 | The bar is whimsical, dark in some places, regal in others, and nobody has judged this tree. Wanted: two places of each kind framed on the PC. Measure: six frames, each passed or sent back by the lead with one reason. |
| look | V196 | Title, pause, settings and hub pages work, but no one has said they look proper. Wanted: a contact sheet of every page at both sizes. Measure: no cut word, no empty page, no page below the bar left open. |
| look | V202 | Townspeople look and speak alike: 36 of 149 sentences came from more than one mouth; faces are unjudged. Wanted: no twins in sight. Measure: forty people photographed in the square, no two sharing face and dress. |
| look | V203 | Voxels should be the base, not the limit; people, beasts, tools and trees were not judged on this tree. Wanted: close frames of each kind. Measure: four sheets, every coarse one named with its lane. |
| look | V16 | The creator is the first thing a player sees and its look was never judged. Wanted: its pages and the six ready made faces on frames. Measure: each face passes at close range and is the same person in the valley. |
| motion | G140 | Whoever plays in first person wakes in third after every load. Wanted: the view kept in the save, and a first person body that reads well. Measure: QA saves, quits and continues in both views and nothing changes. |
| motion | G105 | Walk, run, blow, stagger, fall, sit and sleep are seen every minute and were judged only in part. Wanted: one strip each. Measure: seven films on this tree, each passed by the lead or sent back with its fault. |
| motion | A26 | Under water with no breath nothing happens; health stays full. Wanted, by the lead's word: a defeat, a rescuer on the bank, a price, and heavy armour that sinks. Measure: QA drowns once in mail and once in a shirt. |
| motion | A22 | A skiff can be hired at the millpond, yet nobody has rowed it, and the rower sits as on a horse. Wanted: hands on the oars and a stroke that moves the boat. Measure: QA rows across and lands, in both views. |
| motion | V83 | Whether hero, outlaw and Aldric fall flat on their backs is not known. Wanted: a fall that ends on the ground and a rise that starts there. Measure: three films; shoulders and heels touch the ground in each. |
| nature | A08 | The woods are full of plants and none can be picked; there is one herb card in one glade. Wanted: herbs, berries and mushrooms taken by E, a stub left, grown again. Measure: QA picks five kinds and finds them back after days. |
| nature | A97 | Winter leaves roofs bare and the pond open; only the first season was ever played. Wanted: snow on roofs and rime on still water, agreed with WE. Measure: one view in four seasons, told apart at a glance. |
| nature | V30 | The home valley shows one set of plants, and the 37 biomes' own are unjudged. Wanted: the first six biomes' plants finished on frames with the switch on. Measure: three kinds of its own in each, passed by the lead. |
| nature | V28 | No list says which of the 37 biomes are good enough. Wanted: one frame a biome with the switch on, six at a time. Measure: a page of 37 with yes or no and one reason each. |
| nature | V29 | The biomes' own ground has a shader and data that nobody has judged. Wanted: bare earth, sand, rock, peat, snow and ash that differ underfoot. Measure: six ground frames without plants, each named rightly by the lead. |
| perf | V192 | The owner still felt it lag, and no hour has been measured on this tree. Wanted: an hour of play with frame times. Measure: none over 100 ms, and the ten worst each with a named cause. |
| perf | V193 | Starting, continuing and quick loading are the longest waits a player has. Wanted: four times from the PC, then a target. Measure: New Journey, Continue, F9 and the inn, cold and warm, in seconds, the longest step named. |
| perf | V191 | Every door was once a stutter; the last inn run cut it to about 49 ms on an older tree. Wanted: door runs on this one. Measure: ten times in and out of inn and barrow, no frame over 50 ms. |
| perf | A84 | The town square last fell to 26 to 63 frames in its slowest moments, below the mark of 60; inn and hamlet are unknown. Wanted: the windowed probe in all four scenes. Measure: 350 draw calls or fewer, 60 at the lowest percent. |
| perf | G119 | A burning house is a great sight whose cost on a real card is unknown. Wanted: frame times while a cottage and the granary burn. Measure: none over 33 ms on the PC, with sound and crowd, or the cause named. |
| weapons | G095 | He strikes a crate or a door with an axe and nothing happens. Wanted: crates and wooden doors that crack, break and spill what they hold. Measure: QA breaks one of each by blows; an iron door holds. |
| weapons | V68 | The owner found bow, staff and melee flat; they were reworked and never shown again. Wanted: a film of all three on this tree. Measure: the owner's yes or no for each, with the weakest moment named. |
| weapons | G088 | The default style has no thrust; it needs the directional style. Wanted: a thrust on one key or a held step, shown among the keys. Measure: QA lands light, heavy, thrust, shove, block and dodge in one bout. |
| weapons | G099 | A shove off a ledge, into the river or into fire does the foe no harm, so the ground never matters. Wanted: falls, water and flame hurt him. Measure: QA ends three fights so, without a blade. |
| weapons | G098 | Fire arrows live only on a panel; in the valley an arrow lights nothing. Wanted: an arrow lit at a flame that sets straw and thatch alight. Measure: QA burns one hay heap from afar and is charged if seen. |
| worldgen | V38 | The waystone refuses every town while the country is shut. Wanted: the lead's word on opening the near villages first, with roads and keepers ready. Measure: QA walks to one other village, trades, sleeps and comes home. |
| worldgen | V37 | The largest towns should hold hundreds of buildings; three of twelve raised ones hold under three quarters of their least homes. Wanted: all twelve at their number. Measure: the raising tool over twelve towns, then one city walked with 200 buildings. |
| worldgen | V40 | Districts are rules that nobody has seen. Wanted: a city whose market, craft, poor and noble quarters differ by street, house and people. Measure: with the switch on, the lead names four districts by sight from frames. |
| worldgen | G002 | Nothing tells why a town stands where it does; ford, shrine and defensible height are not even counted. Wanted: these three in the founding score and in talk. Measure: ten seeds, each reason used, one townsman a town who names it. |
| worldgen | P54 | No town shows its past. Wanted: one grown town with a thatched old core, a stone quarter from the good years and a scar from a siege, each true to its history. Measure: QA names the three and finds them in the Chronicle. |

## Nobody
Every row has a lane. **Open with the lead, V06:** "A Merchant's Life" is hidden on next3 while the country is off; PR has given him a shop of his own (`cloud-pr-next`): may he be offered again? Open with the owner: A91 the written permission, G141 first or third person.

**First to bring into `claude/one`:** next5, for S18 (low beasts), S24 (news of the world) and the six worlds.

## Not measured here, for the PC lead
44 rows are "not measured"; those that need eyes, ears or a graphics card begin with "PC:" in the last column of the ledger (search for `PC:`).

## Log
- 2026-12-23 17:40 UTC: all five gauges done and on one branch, READY. Orders out of the depth gauge: Z S25, X S26, U S27, CT S12. `SPEC_REPORT.md` has the depth page.
- 2026-12-23 15:45 UTC: **next5 dc37a34a0 measured before it goes in.** Up: a yearly feast everywhere, the longest famine 3.1 years instead of 149, falls of rulers and realms remembered, two more rank verbs. **To weigh, lead and Z:** the board is nearly empty on it (1 notice in a month in Old Empire and Free Cities, 37 and 16 before), because what nobody can do is no longer posted; MQ's join fills it, so the two should go in close together. And Old Empire and Free Cities differ by only 7 percent there (19 before); asked of PR.
- 2026-12-23 15:15 UTC: determinism and breadth on 818bd4e47: nothing lost. History and town the same in every way tried; still none or one of 15 to 84 notices a month about a town in his reach (S10, waits for MQ's join), no boss, one dungeon. The breadth gauge had a third fault, mended: it tried each crime once, and since X's repair being seen is a throw for each deed.
- 2026-12-23 14:50 UTC: `claude/one` is 818bd4e47 (next4); ledger moved to it with QA's `ROWS_3` to `ROWS_5` and `LOOK_1`: 24 met before, 44 now. QA answered all twenty rows, thank you. Fun gauge done and merged. New orders: X S14, S16; MQ S15. `SPEC_REPORT.md`, second page, two and a half hours late: I waited for the fun gauge too long.
- 2026-12-23 11:27 UTC: **determinism on 022f03905 as before**: history and walked town the same in every way tried; only the two frame-rate differences of S08. **Breadth on 022f03905: nothing lost.** Two faults of my own gauges found and mended: breadth looked for the Barrow at its old place, and the world-events gauge could never have found a siege in anybody's memory. **Measured ahead of their merge:** U's `cloud-u-joined` brings coups to 43 of 60 histories (none before), plots to every preset, sieges of 30 days instead of 16; PR's `cloud-pr-next` alone makes plots rarer (0.75 a century, 3 before), told to both. Thirty rows are ready to be measured again when next4 becomes `claude/one`; QA has twenty of them to play. This machine (15 GB) holds three Godots at most: five runs were killed for want of memory at 10:20 to 10:40 UTC, none of them is counted.
- 2026-12-23 10:22 UTC: new session (the one before stopped at about 07:10). Ledger moved to 022f03905 with QA's `ROWS_1` and `ROWS_2`; 100 rows that waited on part branches now name the lanes' joined ones, and `--arrived` reads branch names. Run here on 022f03905: `test_two_journeys` 9/9, `test_barrow_end` all green, MQ's `test_story_fight` red. Orders: Z S09, V198; CT S12; W V110 (the herb strip); PR V15, V03; MQ S10. Goldens, `chronicle/` and `game/` features untouched. The toolchain builds here in about 11 minutes.
- 2026-12-23 06:40 UTC: determinism measured on ad69750d3, now with a walking hero. SPEC_REPORT's first page is out (06:11).
- 2026-12-23 06:20 UTC: the lead's three orders of 00:45 ET. (1) `ledger.py --arrived REF` names the rows whose wait a new `claude/one` ends. (2) Every open row has its one step and a rank; five orders to each lane. (3) Twenty rows handed to QA. Goldens untouched; `tools/ci` got two gates for the ledger and two for the gauges.
- 2026-12-23 06:05 UTC: ledger moved to ad69750d3, determinism gauge. Answers read: MQ has V88, G047, G025; W the forge game; T P94, G091, G058.
- 2026-12-23 05:30 UTC: ledger's first version, world-events gauge, first orders. Goldens, `chronicle/` and `game/` untouched.
- 2026-12-23 05:16 UTC: started.
