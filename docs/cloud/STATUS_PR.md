# STATUS PR

**2026-12-23, 11:20 UTC (a new session holds the lane since 10:00).**

**`claude/cloud-pr-whole` `155fe408a` = `cloud-pr-next` + `cloud-z-next3` ae3aa30a + lords, feasts, lairs, years, errand, household. NOT READY: do not take it yet.** `cloud-pr-next` 7af02f757 stands; its named suites were not finished by the last session and are being run on the joined tree instead.

| On the joined tree | State |
| --- | --- |
| Same seed and deeds, same history, 1 and 8 threads, across a save | 24 of 24; planted fault caught. A fourth seed was added: of 18 saves only 2 fell in a war of the players' own |
| `feast.sh`, `lairs.sh` | green; longest famine in the Dark Age test 368 days |
| Goldens | free_cities blessed (1 and 3 files), for `world.resource_richness` 1.3; without that row all 24 are as before |
| **Soak, 6 presets, 10 seeds, 300 years, all probes** | **3 of 6 within every band.** Each part alone held. dark_age and daggerfall_classic: too many prices at the ceiling up to year 10 in 2 seeds of 10 (one is allowed). free_cities and daggerfall_classic: a small fire moves the realm map at year 100. Cause sought on seeds not used before; no band is changed |
| Green so far | town_feast, watch_and_century, world_opening |
| Red, the test's own fault, mended, to run again | household_service HS04, living_den LD02 and LD09, errand_can_be_done ED01 |
| Killed for memory, no verdict | first_evening |

**In work:** a relative or creditor greets him (G023, `cloud-pr-kin`); fallen rulers are remembered (S07, `cloud-pr-memory`); take over anyone (V15, `cloud-pr-anyone`). **SP:** the events gauge runs on the joined tree now (plots, coups, longest famine), the breadth gauge after it.

**Dens, measured (6 seeds a preset):** 51 % of towns have one in the Dark Age, 6 % in The Old Empire, and about half of those are raided within a year. The largest town had one in 1 of 72 samples: a strong watch hunts it down. So a player who lives there seldom meets a raid.

**For the lead and worldgen: the climate each world begins with** (`world.climate`)

| World | Climate | Why |
| --- | --- | --- |
| Dark Age | **cold**, set today | hunger and hard winters are its promise; the history already burns more wood there. Not frozen: nothing would grow |
| Free Cities | **warm**, my proposal, not set yet | rich country with cheap bread, trade and ports. It changes the history, so I soak it before I set it |
| The Old Empire | open, so temperate | the plain case the others are measured against |
| Shattered Provinces | open, so temperate | its trouble is its lords, not its weather |
| Frontier Colonies | open, so temperate | its strangeness is the wilderness (0.6 of the land), better shown by old forest than by cold |
| The Wide Country | open, so temperate at home | it is large; its lands should differ by latitude, not its basin |

"Open" means the player's own choice of climate decides, and the basin should follow that too. **`cloud-pr-next` first after next4: understood;** its named suites run now, on that very commit, verdicts here.

What follows was written at 07:50.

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
