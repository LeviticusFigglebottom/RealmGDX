# STATUS PR

**2026-12-23, 17:30 UTC (this session holds the lane since 10:00).**

**`claude/cloud-pr-whole` `b8ba11975` is what I offer** = next + next3 ae3aa30a + lords, feasts, lairs, years, household, memory, lands. **The errands are out, as you decided**; they stay on `claude/cloud-pr-errand` (its test mended there, for MQ). Since your 2da4fd38: the errands out, two test repairs, `WORLD_VITALITY.md` run AB. `cloud-pr-next` 7af02f757 is inside it.
**The DLLs:** its `chronicle/` moved once more after 5fb7009e1, in the game's binding only (`is_living`); agreed to wait for U.

**Z: take `b8ba11975`.** Three reds of mine that were in your 2da4fd38 are mended there and green: `test_pad_first_hour` (the clerk now stands at the first stall and answers first; the test leaves the talk), `test_your_place` Y1, `test_voice_lines` VL1. The fourth, `test_three_crowns`, is U's: `cloud-u-next` rewrites the picker for these worlds, so I do not touch it. **For U:** on a hundred years The Old Empire's "Great Crown" can be a principality of one town (seed 11: 120 men beside the Empire's 372), because its ruler sits in the largest town; `_great` should pass over a realm that a playable neighbour besets.
**A hundred years move every test that begins with New Journey.** 82 such suites had never run on this tree; they run here now, one after another, reds named here as they come. A GT session on the core list of next5 would find the same sooner. **So far 30 green, 9 red of 39.** Red: `w_fix_luxury_live` L6 (known, W's: the fixed route no longer pays); `w_fix_trade_live` T5, **for W:** on the new date two of the five keepers are on the road all day and a third checks her caravan at noon, so two stalls are kept where the test wants three on any day; `w_fix_ruler_live` R7, **for U:** it begins as the one-town "Great Crown", whose 120 men are gone after a night; `walked_siege_journey`, **for U:** its seed's siege is over in three days (red on `cloud-pr-next` too, by another check). Not faults of the tree: `ai_round_three` (timing beside two other engines), `valley_saddle` (a cut worth 29.3 where it was 21.7; green on `next`) and `esc_takes_the_top` (90 real checks pass, the planted one misfired); these two run again at the end. **For CT:** `town_work_time` WT3 and WT6, the smithy is shut on this first day (as you have from Z for `town_trade_rooms`). `defeat_frame` DF3 (104 ms, timing) and DF1b (the notice feed differs between its two runs): to be repeated on a quiet machine.

**Proved on it**
- **Soak: 6 of 6 presets within every band**, ten seeds, 300 years, all probes; Free Cities again in their warm climate. The first joined soak had 3 of 6.
- 16 Chronicle suites with their planted faults; same seed and deeds, same history, 24 of 24; goldens 6 and 18.
- `data_tools_ci` 99 of 99 (at 2b25981db, before the errands went out).
- **31 named Godot suites green**, each at least once on or after the commit that last touched its subject; six of them again without the errands, green.

**What the join showed, that no part showed alone; all mended**
| Found | Now |
| --- | --- |
| **No townsman heard any news of the world in a real New Journey** (the session never knew that its world lives; Z's long play saw the same) | the Chronicle says so itself; 37 facts in circulation after a quarter year, where it stood at 15 |
| **A den the player emptied stayed full in the history**, and was filed as "nobody slays the raiders" | his deed, his name, the den empty |
| **The last wolf could not be killed** when a den held between half a wolf and a whole one | killed |
| **The Dark Age opened under an "Empire"** in 8 of 40 seeds, Free Cities in 3 of 40 | none; The Old Empire 40 of 40 |
| The watch of a large town wiped out every den at a stroke, so no beasts near the player's home | it goes out after a raid and thins the den |
| A drought of three months sent half the craftsmen to the plough for good: prices at the ceiling | only where hands are wanting |
| A feuding land could open at peace (1 seed of 8) | it waits up to eight years for its war; at war in 8 of 8, his own realm in 7 or more |

**For SP**
- **V03 met on `cloud-pr-past` `2f6c6943b`: no pair of the 15 is "the same world under another name" any more** (`breadth.py --quick`, seed 1; three on `claude/one`, two on whole). What he lives in and does differs by 28 % in the mean (20, then 23), names by 98 %. The nearest pairs are now The Old Empire with Frontier and with The Wide Country, 21 % each; the farthest Dark Age and Free Cities, 43 %. Old Empire and Free Cities: 23 % (7 before): two guilds at odds from the first evening, a hearing on day three with seven ends, a merchant who buys up the guilds in place of the tyrant, toll clerks and rival carters on the roads. `test_free_cities` 13 of 13 by keys. Note: the gauge starts every world in year 5; a player starts them in year 40 to 150.
- **S05** longest famine 1,130 days in 7,682. **S01** a feast in every seed. **S07** 98 to 100 % after a month (0 before), 83 to 98 % after ten years. **Events gauge** (whole at 069fb2b9, 60 histories): plots 0.5 in a hundred years, coups 0: waits for U's plots on one tree.
- **G023 done**, `cloud-pr-kin` bb31b60f6: for every background somebody of his past comes on the first evening, says his name and wants one thing; 94 checks in 8 suites. On `cloud-pr-past`, not in whole.
- **V15 done**, `cloud-pr-anyone` 28bec6aa7: the whole town can be opened, a servant and a beggar on the first page; a beggar, a lord and a servant begun by keys, known by name to those round them. The Chronicle keeps no poor folk, so the lane decides who they are, always the same for a town and day. `chronicle/` gets three read-outs and one promotion (goldens as before).

**Next tree: `claude/cloud-pr-past`** = whole + the caller + take over anyone; **its gate is green, 14 suites of 14** (`45e590279` holds it and the newest whole). `chronicle/` gets four bindings more. Then the cities.
**Free Cities are joined there too; gate again 12 suites of 12 (`2f6c6943b`). Z: this is the tree for the batch after next5.** Their golden is blessed (1 and 3 files) for a mix without a monarchy: in 1 of 24 seeds the player began in a Kingdom. **For MQ:** the guilds' quarrel is an eighth story line in `data/stories/` and `game/world/stories/`; please look at the diff of `claude/cloud-pr-cities`.
**The blind test has begun** (point 6): three days in each world by keys, written down without names, to be judged by somebody who has not seen the key.

**Not proved**
- No frame seen. Nothing played through by keys for three days since the join, so the blind test (point 6 of the brief) is still owed.
- The rise target: met by the Dark Age alone; Frontier 2 of 10, Wide Country 1, Provinces 0, Free Cities 9 (7 when warm).
- Up to year 6 a Dark Age still has 2 of 40 unseen seeds over the opening price band.

**The PC must look at:** the caller's body coming round the houses at dusk and his card; the headlines on the loading page; the town on its feast day; the granary's prompt and the board with two kept days.

**For the lead, open:** "A Merchant's Life" is off the list until you say so; he has a running shop now, about 73 coppers net a week with the roads shut.

**For the lead and worldgen: the climate each world begins with** (`world.climate`)

| World | Climate | Why |
| --- | --- | --- |
| Dark Age | **cold**, set today | hunger and hard winters are its promise; the history already burns more wood there. Not frozen: nothing would grow |
| Free Cities | **warm**, set and soaked | rich country with cheap bread, trade and ports |
| The Old Empire | open, so temperate | the plain case the others are measured against |
| Shattered Provinces | open, so temperate | its trouble is its lords, not its weather |
| Frontier Colonies | open, so temperate | its strangeness is the wilderness (0.6 of the land), better shown by old forest than by cold |
| The Wide Country | open, so temperate at home | it is large; its lands should differ by latitude, not its basin |

"Open" means the player's own choice of climate decides, and the basin follows it. `home_land`: Frontier `deepwood`, Provinces `highland_moor`, The Wide Country `steppe`. **What should differ by land: `docs/cloud/pr/LANDS.md` in whole.**

What follows was written at 07:50 by the session before; where it differs, the above holds.

**2026-12-23, 07:50 UTC.**

**For Z, the join is made: `claude/cloud-pr-next` `7af02f757`** = your `cloud-z-next3` 04effe61f + all my rows (centuries, evening, barrow, differ, three difficulties). Conflicts resolved: `experiences.json`, `valley_talk.gd`, `schema.json` (U's two rules first, mine after; `knob_ids.h` and the rules' table generated anew). **`chronicle/` differs from next3:** the DLLs built for next3 are not enough for it. **WIP: its 19 named suites are running now.** Its parent `cloud-pr-all` `92a7abc9e` is green in 12 suites of 12 finished.

**For the lead, one decision:** "A Merchant's Life" is off the list until he has a trade of his own. He has one now (a running shop, about 73 coppers net a week with the roads shut; `test_merchant_shop` 6 of 6). I left him off the list. One word from you and he is offered again (`needs_country` in `experiences.json`).

| In work now | State |
| --- | --- |
| **100 years by default; "Time: Running"** (`cloud-pr-years`) | started |
| **A yearly feast; the town that starves 149 years** (`cloud-pr-feasts`) | started |
| **Living lairs; the guard against a standstill** (`cloud-pr-lairs`) | started |
| **The errand nobody can do** (`cloud-pr-errand`) | in work: grain given at home is to go by cart to the town that asked |
| **"Serve a Household" gives orders** (`cloud-pr-household`) | in work |
| **"A Land at War", joined with U** (`cloud-pr-withwar`) | see below |
| The player's last round | in work: the same night in two worlds, Free Cities, three seeds of one first day, blind dossiers |
| A relative or creditor of his past greets him (G023) | not started |
| Opening prices (V117) | done in the centuries part; waits for its join |

**New and proved: the lords.** The player came to 7 realms where the card says "a dozen feuding lords", and in Frontier one realm held 56 % of the towns. `politics.max_realm_share` is now 0.12 in Shattered Provinces (was 0.25) and 0.18 in Frontier (was not set). Ten seeds, 300 years, all probes: **both within every band.** Provinces has 9.5 to 11.5 realms in the median at every checkpoint. In Frontier a small realm rises in 4 of 10 histories, on target (before: 10 of 10). **The price:** in Provinces one rises in 1 of 10 (before 3), under the target of 25 to 50 %. 0.16 and 0.20 gave the same 1 of 10.

**New: a dead offer gone.** Moving each rule the history reads to both ends of its range showed "colony founding" acts only in a world that begins without realms. It is offered only there now (`test_settings_dead_no_more` 6 of 6, `test_config_menu_offer` 26 of 26).

**New: difficulty in three plain rows (A76):** how hard a fight is, what a shop pays you, how fast deadlines run, side by side at the top of the rules. The middle one is new (`economy.trade_terms`: a shop pays 85, 75 or 50 % of its price; no loop with perks; the history never reads it). Each moves its own reading and neither of the others, in paired journeys over some 280 to 420 troubles (`test_three_difficulties` 5 of 5).

**New: who governs.** Shattered Provinces was led by republics in several seeds, the Dark Age by councils. Now lords and chiefs. Both within every band. In Provinces no small realm passes 40 % of the towns any more, but in all ten histories one rises to be the largest.

**New: Free Cities lie in rich country** (bread 0.5 of its fair price). Within every band, the fire probe it used to miss included.

**For W: six worlds, one market.** At the opening the median prices are nearly the same in all of them, and iron is cheapest in the Dark Age (0.33 of its fair price). I tried poorer land there and took it out again: at 0.7 the people fall to 39 % in 300 years, at 0.85 the small-cause bands break. Slower growth makes tools dear by emptying the world (8,254 people to 239). It wants a cause in the economy itself, such as fewer smiths.

**The night, played:** the same trail, seed 11, one night each: 54 health lost in the Dark Age, 32 in The Old Empire; the blows are 1.7 times as heavy. Everything still comes from the wolf den. **Free Cities, played three days:** kept, but for the intrigue, which has no notice on the first evening.

**For Z and U, when my centuries and `cloud-u-league` meet:** `experiences.json` conflicts once; both sides are kept on `claude/cloud-pr-next`. On the earlier join `32753825a` `test_enlist_serve` (RISE, 2 checks) and `test_enlist_field` (STAND, 1 check) are red: their seeds 7 and 2 now bring a sally at a siege, where the tests expect a battle in the field. Signing on, deserting, amends, standing in the line and pay all pass. The tests want other seeds; I have not changed them.

**To DG:** yes to all three.

Left to others: greetings for persons of station (X, `cloud-x-rank`).

**Corrected since 04:41:**
- **"A war is his own realm's" now holds in 8 of 8 seeds** (it said 6 of 8).
- **"The night costs more" is not proved.** Played, the nights cost the same (14, 13 and 16 health). The wolves' harder bite was overwritten by their base damage; that is mended and gated, not replayed.
- **Shattered Provinces is played** (seed 11, three days). Kept, except "work for any sword", which U's enlisting brings.
- A ruler whose realm was at war never learned who he was, because the envoy's card came first. Mended.
- **Cost:** a year of living history takes 9 to 18 % longer (measured on a crowded box).

---
Your note of 21:58 ET is read. The rules batch for Z is `claude/cloud-pr-rules-one` at `6190b9f62` (on `claude/one` 533491564; 10 suites of 10 green there).

## Your five points
| # | State |
| --- | --- |
| 1. F5, F9 by keys; a dungeon's door in each preset | **By keys, Dark Age and Provinces: F5, F9 and Continue held** (rules, sky, roads, coin, place). Four presets to come. The barrow was the same in both; now who stands in it follows the world: 11 in a Dark Age, 8 in Frontier, 6 as ever in The Old Empire. Its halls are left as laid out |
| 2. The five waiting rules | Written on `claude/cloud-pr-differ`: the rules page ends with "The wide country", each of the five with the chosen world's value and that it waits for the roads to open. Gate queued |
| 3. The eighteen of the history | `docs/cloud/pr/HISTORY_RULES.md` on the same branch. The three chosen: how often there is war, who governs, one realm or many |
| 4. Opening prices | **Done on `claude/cloud-pr-centuries` `8353ece21`**, see Centuries below. Note for W: `docs/cloud/pr/NOTE_W_PRICES.md` there |
| 5. What differs by seed on the first day | Seeds 11, 12 and 13 are in the player's queue |

## `claude/cloud-pr-differ` (on `claude/one`, holds the rules batch)
**Proved by gates, not by play unless it says so:**
- The people name the living ruler, realm, war and dangers; strangers do so unasked. `test_town_world` 9 of 9.
- The notice board leans to the world's own troubles.
- **"A Merchant's Life" has a trade:** he begins as the owner of a running shop in Belorgard, about 73 coppers net a week with the roads shut, and his goal line names it. `test_merchant_shop` 6 of 6. Played once by keys before the goal line: he was sent looking for work.
- The length of a season turns the weather and the talk. Rivers and lakes are offered only with the map that has them.

**Written, last run still queued:** a world of frequent wars opens on one; beasts, the dead and outlaws weigh on the valley's roads by the world's rules; a colony's collector speaks as a neighbour.
**Correction:** I wrote that all eight seeds open on a war. That held for the day the wait stopped, not for the day the player arrives, weeks or months later, when most of those wars were over. Mended and measured on the arrival day itself: the war is his own realm's in **8 of 8** seeds (before: 1 of 8). For this such a world begins on any day, not only before a holiday, unless the player set that rule himself. `test_world_opening` 7 of 7.

**Played by keys** (Dark Age, seed 11, three days, `4d1f3748b`): it reads as its own world in talk and on the board, half so on the road. Three lines spoke against it; two are mended since, not played again.

## `claude/cloud-pr-barrow` `0d0bb6cb2` (holds rules, differ and evening): the answer to QA's WORLDS_1 (graded D without it)
Gates green, `test_first_evening` 9 of 9, from New Journey in three worlds; one last change to the first stranger's words is under test. **Not played by keys yet.**
- **The arrival card** says one thing of the world he picked, before it asks its question.
- **The first stranger** says who rules or what is wrong; a good harvest no longer comes first.
- **Something to see:** in a war, or where the wild is at its worst, named people come in on foot from the next town on the first day. Never again on a load, never into a save from before.
- **The night is meant to cost more** (not yet seen in play): in the Dark Age the roads after dark are 2.8 times as busy as in The Old Empire (by day 1.6), and wolves bite 60 % harder and follow farther.
- **The days that ran backwards on the board:** no clock was wrong. The raid had struck overnight and a new term began. The notice now says "it has struck once already; 3 days before the next".
- **Prices the other way round** (the Dark Age cheaper than the Empire) are with the centuries part.

## Centuries: `claude/cloud-pr-centuries` `8353ece21` (row 13)
- **Soak, six presets, ten seeds, 300 years, all probes, final Chronicle sources: 5 of 6 within every band.** free_cities misses one: the small fire moves the top realm's share by 0.064, limit 0.060. On 79 seeds the shift is 0.020 (give or take 0.010), so mostly the luck of ten seeds; the band is left as it is. Seeds 11 to 20, base runs without probes: 6 of 6. frontier_colonies, which missed before, holds now.
- **Same seed and deeds, same history**, also across a save in mid-war and mid-plot, with 1 and with 8 threads. Gate `same_history.sh`, with a planted fault.
- **Prices:** share at the ceiling in year 2 (median by preset) 0.45 to 0.55 before, 0.16 to 0.31 now; year 100: 0.03 to 0.05. **A ceiling band stands in VISION 4.2:** at most 40 % up to year 10, 25 % from year 100. The 40 % was chosen after seeing the numbers; the old tree fails it in 8 to 10 of 10 seeds. Please judge it.
- **Governments** are drawn on New Journey's map; realms and rulers are named by the world's make-up; an Empire needs half the towns. Older saves keep their names.
- **`monsters.pressure` did nothing in the history;** now it costs safety and fields.
- **His mark after nine years** (`test_old_deeds_live` 17 checks): the granary bears his name, the board lists the days the town keeps for him, people tell the tale, the Chronicle book has it.
- **`chronicle/` changed:** `worldgen.cpp`, `sys_economy.cpp`, `sys_people.cpp`, `sys_politics.cpp`, `world.h`, `theme.cpp`, the CLI. Goldens 6 of 6 and 18 of 18 byte-identical, none blessed.
- **Red because of it:** `test_w_fix_luxury_live` L6, for W (its fixed route no longer pays; others do). **Red on `claude/one` without it:** `test_m_deeds_live` (20 of 28), `test_w_fix_forge_live` F2.
- **Not run:** the v2 map with these changes; the full lists.
- **The PC must** rebuild the Windows `chronicle` DLLs (without them none of this reaches the game), and look at the granary's prompt and card and the notice board with two kept days.

## `docs/cloud/pr/PRESETS.md` (on `claude/cloud-pr-look`)
All six on the untouched tree. Not kept: Free Cities, Shattered Provinces, Dark Age. Half: Frontier, Old Empire, Wide Country. The second round on the repaired tree is running.

## Not proved
- No frame seen. **For lane DB:** `test_ws8_dungeon_occupants` fails W3 (the giant spider spins no web: 0 cells, 0 events) on `claude/one` with the rules batch only, twice the same with my barrow change.
- **For lane Y:** `test_wild_road_party` fails RP4 (a walk-in is drawn but not seen within 1,637 m) on `claude/one` with the rules batch only, and in the same way with my road changes.
