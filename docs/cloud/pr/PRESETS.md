# PRESETS: what each world and each way to begin really is, when played

Cloud PR, brief item 1. Headless Linux, New Journey by clicks, then keys and card buttons; seed 11. **Not seen on a GPU.**

- **Pass 1, the untouched tree:** `claude/cloud-z-nextfix` cb5c70ed0, six worlds, "The Open World" as the way to begin.
- Player: `game/tests/pr/pr_play_worlds.gd`; runs and comparison: `tools/pr_worlds/` (`run_worlds.sh`, `compare_worlds.py`).
- Each run also writes a **blind dossier** (`<tag>.txt`): only what was on the screen after arrival, without the world's
  title or the New Journey text. That is QA's paper for the blind test.
- Limits of pass 1: one seed, one run a world; day three ends in the morning; the walks outside the walls lasted under a
  minute and met nobody, so nothing is said here about dangers on the road. Pass 2 mends both.

## The short answer

**On the untouched tree the six are one town with different prices, a different notice board and a different year.**
Six of six runs went to their end, 0 script errors, no fight, no defeat, health 100. A newcomer has 225 coin at the start and
173 to 181 after two nights in every world, and the same goal line on arrival.

Known cause, repaired on `claude/cloud-pr-rules`: New Journey hands the walked world only the rows changed by hand, so a
preset's own rules reached the history and nothing else, and no rule was kept in a save (`config_overrides` = `{}` in all six runs).

## Pass 1, world by world

"Said": what New Journey promises on the card (`PRESET_SENTENCES`, `game/scenes/menu/main_menu.gd`).

| World | Said | Met by keys in three days | Verdict |
|---|---|---|---|
| The Old Empire | "One vast realm rules from sea to sea. Will it hold in your lifetime?" | The Empire of Caeliabrook holds 30 of 40 towns in year 5, legitimacy 0.27 (code). The board: hunger in three towns, no grain may leave. A new-made peace in the annals. Nobody spoken to (11) names the realm, the ruler or a doubt | **Half** |
| Shattered Provinces | "A dozen feuding lords, shifting borders and work for any sword." | Seven living realms, three of them of size (18, 15, 11 towns). **None at war.** Our town belongs to a Free City. Board: hunger, a missing man, goblins. Prosperity 0.91, the best of the six. No work for a sword but the goblins | **Not kept** |
| Free Cities | "Rich trading cities, proud guilds and quiet intrigue behind every door." | Our town, 5,019 souls, is ruled by **the Empire of Caeliabrook, a monarchy**; no living free city, no council. Cloth, tools, timber, meat and luxuries at four times their fair price. A debt and a far siege on the board | **Not kept** |
| Frontier Colonies | "Young settlements cut from the wild, far from any crown." | The Colony of Caeliabrook, 1,551 souls, year 40; grain waggons overdue. But it holds 14 towns, and its tax collector stands at the board on day three | **Half** |
| The Wide Country | "A wide land thick with dungeons, errands and things to find." | 90 towns, five notices on the board. The one world at **war**: toll 6 copper instead of 3, bread dear, grumbling, and people who say so. Its dungeons are not met: the roads are shut | **Half** (alive, but by accident, not by its promise) |
| Dark Age | "Few hearths are left alight, and the dark between them is hungry." | 20 towns, year 150. Wolves, a feud, a missing man and a sermon on the board. But full barns, prosperity 0.90, the only cheap tools of the six, clear skies, the weather of a mild meadow, and "The Lord has blessed this valley" | **Not kept** |

### The town in numbers (code)

| | Free Cities | Dark Age | Old Empire | Wide Country | Shattered | Frontier |
|---|---|---|---|---|---|---|
| Year | 120 | 150 | 5 | 5 | 80 | 40 |
| Towns in the world | 14 | 20 | 40 | 90 | 48 | 28 |
| Living realms (towns each) | 8, 4, 1, 1 | 8, 8, 3, 1 | 30, 3, 2, 1 x5 | 31, 24, 23, 5, 3, 3, 1 | 18, 15, 11, 1 x4 | 14, 9, 5 |
| Realms at war | 0 | 0 | 0 | 3 | 0 | 0 |
| Our realm's rule | monarchy | monarchy | monarchy | monarchy | free city | colony |
| Souls in our town | 5,019 | 2,699 | 1,277 | 4,104 | 2,570 | 1,551 |
| Food / prosperity / unrest | 1.0 / 0.76 / 0 | 1.0 / 0.90 / 0 | 1.0 / 0.70 / 0.11 | 0.49 / 0.58 / 0.40 | 1.0 / 0.91 / 0 | 1.0 / 0.76 / 0.16 |
| Price against the fair one: grain | 0.6 | 0.3 | 0.2 | 1.5 | 1.0 | 0.4 |
| iron | 0.7 | 0.7 | 4.1 | 4.0 | 4.0 | 4.0 |
| tools and arms | 4.0 | 0.7 | 3.9 | 4.1 | 4.0 | 4.0 |
| cloth | 4.0 | 0.7 | 4.1 | 1.9 | 0.7 | 1.2 |
| timber | 4.0 | 4.1 | 4.0 | 4.1 | 0.8 | 4.0 |

## What is the same in all six

1. **The town.** Belorgard, the same streets, the same twelve or so people with the same trades and hopes ("the guild seat"),
   the same stalls, the same inn at 12 copper.
2. **The realm's name.** Four of six are "the Empire of Caeliabrook", the fifth "the Colony of Caeliabrook"
   (`chronicle/theme/theme.cpp` `realm_name`: the first realm is always "Empire", the place comes from the seed alone).
3. **The sky.** The weather of a temperate meadow, also in the cold Dark Age. The same day of the year, 17 Ciderfall, at 15:00.
4. **The pages.** Crime, character and worldline: 100% of the lines shared; journal 95%; council 81-85%; chronicle 75-86%; the stall
   88-100% (names and numbers taken out). The board (22-43%) and talk (20-28%) differ most, talk by who was met and which place was gossiped of.
5. **The law.** Tax 2 in the hundred, base toll 3 copper, "no bounty stands against you", the same two bands of thieves.
6. **Two names for one town.** The board and the map say Belorgard; the annals of the same town say Seliaias, Pellaemund or
   Belomund. A player cannot know that they mean where he stands.
7. **No open trouble of the town itself:** the code has no situation open here in any of the six; every notice is about another town.

## Dullest first, and the cheapest cure

| # | World | Why it is dull | Cure, by what exists |
|---|---|---|---|
| 1 | Free Cities | Its name is a lie on the first page that is opened | `politics.government_mix` read by the classic map too (`chronicle/src/worldgen.cpp`, where only `gen_v2` draws a government); opening prices no longer at the ceiling. **Pending: centuries lane** |
| 2 | Shattered Provinces | Feuding lords at peace, in the richest town of the six | A world with `war_frequency` high should not open on a day without a war: choose the opening day by the state of the realm (`JourneyStart.opening_start`), or open an old quarrel at arrival. Levy and claim notices from `game/quests/density_director.gd` |
| 3 | Dark Age | Everything is well there | The preset's rules in the walked world (rules lane). **But see below: `monsters.pressure` moves no beast in the valley** (`WildMonsters.enabled()` wants the region). Until the country is on, danger must come by the road encounters (`data/surfacing/wild_encounters.json`), the board and talk |
| 4 | Frontier Colonies | A crown's collector three days after "far from any crown" | No collector, or a colony's own words for him, where the realm is a colony (`RealmCollectors`) |
| 5 | Old Empire | The question "will it hold" is never put | Talk about the ruler by legitimacy and cohesion (differ lane) |
| 6 | The Wide Country | Lively, but not by its promise | More places to find than elsewhere needs the country's roads; until then the sentence promises too much |
| - | All | One realm's name for all | Name and style of the first realm by the preset. **Pending: centuries lane** |
| - | All | Two names for one town | The annals say the town's walked name (`ValleySession.recorded_name` is there for the reverse) |

**A promise no rule can keep today:** `WildMonsters` (the reader of `monsters.pressure`, `monsters.undead`) is off while the region is off
(`game/ai/wild_monsters.gd` `enabled()`), and New Journey builds no region by default. So "monsters ascendant" cannot be met in the walked valley.
