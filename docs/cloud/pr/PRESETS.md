# PRESETS: what each world and each way to begin really is, when played

Cloud PR, brief item 1. Headless Linux, New Journey by clicks, then keys and card buttons; seed 11. **Not seen on a GPU.**

- **Pass 1, the untouched tree:** `claude/cloud-z-nextfix` cb5c70ed0, six worlds, "The Open World" as the way to begin.
- Player: `game/tests/pr/pr_play_worlds.gd`; runs and comparison: `tools/pr_worlds/` (`run_worlds.sh`, `compare_worlds.py`).
- Each run also writes a **blind dossier** (`<tag>.txt`): only what was on the screen after arrival, without the world's
  title or the New Journey text. That is QA's paper for the blind test.
- Limits of pass 1: one seed, one run a world; day three ends in the morning; the walks outside the walls lasted under a
  minute and met nobody, so nothing is said here about dangers on the road. Pass 2 mends both.

- Withdrawn: a first version said the town bears two names. The driver read the labels' stored text; what is drawn says Belorgard
  everywhere (`game/scenes/valley/town_name.gd`). The driver now reads what is drawn.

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
6. **No open trouble of the town itself:** the code has no situation open here in any of the six; every notice is about another town.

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

**A promise no rule can keep today:** `WildMonsters`, the reader of `monsters.pressure` that sets lairs in the open country, is off while the region is off
(`game/ai/wild_monsters.gd` `enabled()`), and New Journey builds no region by default. The valley's own dens (the wolf den, the boar wallow) stand in every world alike.

# Pass 2: the repaired tree

`claude/cloud-pr-differ` 4d1f3748b. It sits on `claude/one`, so not every difference from pass 1 is PR's own work. The player now follows
a road past 85 m from the market cross for three minutes on days two and three, and stays to the third evening. He asks everyone
he speaks to what they make of the rulers. One run a world, seed 11, 0 script errors.

| World | What changed for the player | What still speaks against its words | Verdict |
|---|---|---|---|
| Dark Age | People name Ulf of Kelowyn and "one of four realms"; "keep your hands in your pockets" about magic; "My mother talked of warm summers"; they hope for "a house with stone walls and one good door". The sky is the taiga's. The board: wolves, the barrow-dead, a feud, a missing man. The road: toll-takers with a felled branch | "The Lord has blessed this valley"; day three's pilgrims sing | Half: kept in talk, not on the road |
| Shattered Provinces | "No crown here. The Free City of Ulemar makes its own law and sells it dear"; outlaws in talk; toll-takers who cuff him and take 39 coin in a day; travellers fleeing | Two of six realms are at war, **not his own, and no one says so**. The Chronicle Book says "at peace" | Half |

Both faults were mended afterwards (a war of his own realm on the day he arrives; the blessing is not said where it is not true) and are to be played again.

**A Merchant's Life** (the same tree): he arrives as the owner of Cobb and Daughters with 1,875 coin, and the card and the journal say so. The goal line sent
him to look for work at the notice board for three days (mended since). At his own door the prompt says "Shop at Cobb and Daughters", and
Ser Aldric calls him "Commoner". My player did not go in, so the till is proved only by `test_merchant_shop`, not by keys.

# Do the rules hold? F5, F9, Continue, and the barrow's door

`game/tests/pr/pr_play_rules_hold.gd`: a look round (what two people say of the rulers, the board, the sky, who is met on the road), F5, coin spent and a walk, F9,
the same look; down the barrow with E and up again; Esc, "Return to Title", "Continue" by their buttons; the same look. On 4d1f3748b:

| World | F9: coin and place | F9: rules, sky, road | Continue: rules, sky, road | The barrow |
|---|---|---|---|---|
| Dark Age | held | held | held | 7 rooms; 2 skeletons, 2 spiders, 3 goblins |
| Shattered Provinces | held | held | held | the same |
| Free Cities | held | held | held | the same |

So on that tree the barrow did not follow the world: its builder (`ValleyWorld._start_dungeon_prefetch`) read none of `dungeon.depth`, `dungeon.set_pieces` or
`monsters.undead`. Since 0d0bb6cb2 its people follow the world, and its halls stay the same on purpose.

# Pass 3: the first evening and the night, `claude/cloud-pr-barrow` 0d0bb6cb2

Asked with QA's `qa/WORLDS_1.md` in mind (grade D): does a newcomer who reads no board and compares no prices know on the first evening which world he
chose? Three days each, with one night outside the walls (20:00 to 23:30, the deepwood trail out and back). One run a world, seed 11, 0 script errors.

| | Dark Age | The Old Empire | Shattered Provinces |
|---|---|---|---|
| The first strangers, unasked | "What walks out there is hungry"; "There are more dens than farms now" | "My grandfather said the Empire of Caeliabrook would last for ever. He said it less often towards the end"; "Nothing out there that a good dog can't smell" | "War. Yvain of Ithilholt decides, and we pay"; "There's a war on with the Duchy of Varenwick" |
| The night: metres walked | 1,121 | 1,113 | 1,099 |
| health lost | 14 | 13 | 16 |
| fights | 1, the wolf den | 1, the wolf den | 1, the wolf den |
| strangers and scenes met | a caravaneer, wolves on a kill, hunters after werewolves | a carter with a broken wheel | three caravaneers, five refugees |
| Verdict on the first evening | Told apart | Told apart | Told apart |

**Yes by talk, no by danger.** The people now tell him where he is before the first bed. The night differs in who is met, not in what it costs: in all three the health
goes in the same fight at the same den. One run each, so the few points between them say nothing. A Dark Age's dark is not yet hungry.

- The arrival card holds a sentence of the world also for a chosen way to begin; read by the player in the Provinces ("There is a war on. You met more carts leaving than
  coming..."). The two other runs were played before the driver asked for the card.
- The Provinces keep their promise but for "work for any sword": in three days the board offers wolves, a quarrel and debts, and nothing for the war.
- Slips: "Morning. If it is still morning" at 20:13 (mended since); "There's war on the wind" when it has already come.

# Pass 4: everything joined, `claude/cloud-pr-all` 242358f46

## The night again, with the wolves' bite by world

The same trail, 20:00 to 23:30, seed 11, one run each.

| | Dark Age | The Old Empire |
|---|---|---|
| Health lost | **54** | **32** |
| Blows that landed, mean blow | 4, 13.6 each | 4, 8.0 each |
| Lowest health; beaten down | 46; no | 68; no |
| Strangers and scenes | wolves on a kill | a carter |

The dark age's dark now bites: the same wolves at nearly the same minutes, each blow about 1.7 times as heavy. It still bites at one place only, the wolf den. Off it nothing
touched him in either world.

## Free Cities, three days

"Rich trading cities, proud guilds and quiet intrigue behind every door." In pass 1 an empire ruled here. Now:

| Of the promise | Met | |
|---|---|---|
| Trading cities | The Free City of Alenmere, 7 towns; the other realms are free cities and one Holy See | kept |
| Rich | A treasury of 227,099; tools, cloth, timber and iron at or under their fair price (in pass 1 at four times it). Only meat is still at four times | kept |
| Proud guilds | "The guilds put Ulf of Bramiawick there. The guilds could take the chair away"; "The guild halls have better roofs than the chapel. That tells you who's praying to what"; "Magic's lawful here, if you've the paper for it. The paper costs more than the magic" | kept, in talk |
| Quiet intrigue behind every door | "Two guilds want the same quay. That's all politics is, really." On the board from day two a debt, a suit at a guildhall, a missing man. **On the first evening the board is bare** | half |

**Verdict: kept but for the intrigue, which has nothing yet for him to do.** The night cost 21 health, all at the wolf den. The cheapest cure for the bare board: the suit or the debt
of day two posted on day one (`game/quests/density_director.gd`, by the world's own troubles).

Seen in passing: prosperity is 1.0 in all three towns of this pass, also in the Dark Age, and grain is a glut in all three. The scarcity a Dark Age speaks of cannot be read in its market.
