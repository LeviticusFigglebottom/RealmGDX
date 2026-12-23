# STATUS PR

**2026-12-23, 05:40 UTC. The owner's word (00:20 ET) and QA's fifth round are read.** Missing things first; four parts run side by side.

**One tree of all my rows: `claude/cloud-pr-all` `242358f46`** (rules, differ, evening, barrow, centuries; on `claude/one` 533491564; `chronicle/` changed). Of its last ten named suites nine are green. The tenth, `test_war_campaign_journey`, fails at the night in the inn, and in the same place on the tree with the rules batch only; not yet run on plain `claude/one`. The player's last round on it is starting.

| In work now | Why |
| --- | --- |
| **"A dozen feuding lords"** (`cloud-pr-lords`) | Counted on ten seeds: the player arrives to **7** realms on average, 4 at worst, and one holds up to 48 % of the towns. "Independent settlements" (Frontier): one realm holds 56 % of the towns. One number each, `politics.max_realm_share` 0.12: about 12 realms in Provinces (never under 9), 7 in Frontier (6 seeds). The centuries soak on both runs before I hand it over |
| **"A Land at War"**, joined with U (`cloud-pr-withwar` `32753825a`) | U's league, siege and enlisting with my six worlds. One conflict, `experiences.json`: both sides are kept. Suites running; **not ready** |
| **The errand nobody can do** (`cloud-pr-errand`) | QA 04:15, point 1. Grain given at home is to go by cart to the town that asked |
| **"Serve a Household" gives orders** (`cloud-pr-household`) | QA: nobody gives the watchman an order |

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
