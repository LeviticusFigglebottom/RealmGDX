# REALM: Living World — the vision (north star)

> Owner's direction, 2026-12-20 (restated, not quoted). Every spec, gap tracker and handoff answers to this page.
> Where another document disagrees, this page wins and the other is out of date. Status of each pillar against the
> code: section 5. Live dynamics measurement: section 4 and `docs/WORLD_VITALITY.md`.

## 1. What the game is

A fully customizable, modular, living world that you make and then live in. You choose its size, its biomes, its
cultures and its rules, or you take a logical preset and jump straight in. You choose who you are: a class of your own
or a preset character; a stranger who arrives at a point in history, or someone who already lives there (a ruler of a
kingdom, or one of their servants, or anyone between). You can start with a short guided beginning that teaches the
basic systems and ends with your own mount, or go straight to the sandbox.

The world runs whether you watch or not, with the depth of a strategy game: realms with rulers and armies, full-scale
wars, economies and trade, and settlements of every culture from little hamlets to cities and kingdoms of hundreds of
buildings. The people in it have lives, feelings and leanings that make them act as they do, and what they do spreads
through the world like the butterfly effect. What you do, to them and in general, has the same depth on a personal
scale that you can feel.

## 2. The rule that keeps it a game

All these moving parts must stay **fun**:

- **No convergence.** Over long play the world must not settle into one state: one realm owning everything, everyone
  dead, every price pinned.
- **No stall.** It must not grind to a halt where nothing happens because everything cancels out.
- **No blow-up.** One small act, or one villager's odd trait, must not wreck the world. A small cause changes the
  particulars (who rules, which town a war takes); it does not change the world's character.
- **You matter, and so does everyone else.** The player is not a hero who changes everything with a snap of the
  fingers, and not powerless either. Your choices have real, felt effects; so do everyone else's.

### 2.1 How every system is built: regulated, disruptable, bounded (owner direction 2026-12-21)

The owner's lens is cybernetics and entropy: dense, complex systems that neither collapse nor stagnate, but
fluctuate around a logical mean until something disrupts them, with character decisions that lead to logical
consequences, never too chaotic and never without effect. Every system in the game is built to that shape:

1. **A mean and a loop back to it (negative feedback).** Each system names the state it drifts toward and the loop
   that pulls it back when it strays: realms that over-reach meet uprisings and wars for a few towns (politics); a
   trade that sinks loses hands to one that pays, and stock past a fair store wears down (economy); hunger drives
   people to better-fed towns (demography). Without the loop the system converges (one realm, pinned prices) or
   runs away.
2. **Disruptions that are causes, not noise.** A war, a fire, a plague, a succession, a ruler's temper or the
   player's deed pushes a system off its mean through the same rules everyone follows, and the loop then pulls it
   back on its own time. The push is what the player reads as "this mattered"; the pull is what keeps the world
   playable.
3. **Decisions from character, in proportion.** People and rulers choose by their traits, needs and standing, so a
   choice is legible after the fact ("the greedy king raised the tolls"). One person's reach is bounded by their
   place: a villager's quirk moves a street, a ruler's temper moves a realm (section 4.2's blow-up band).
4. **Fixed rules where fun needs them.** Where a free system would be dull or cruel, a fixed rule bounds it, and the
   rule is named in code with its reason: an empire's mandate wanes after 150 years (`kImperialMandateTicks`); towns
   hold three months of timber, stone and tools so a burnt street is rebuilt and a war has its arms
   (`kHoldDaysLiving`); a town with no timber to buy raises its burnt houses by hand, slowly (`OP_FIRE_REBUILD`
   a[1]=1, living economy); farmers and herders never leave the land for a better-paying trade, so a market swing cannot
   starve a town; prices stay within `economy.price_band`.
5. **Measured, not assumed.** Every loop has a band in section 4.2 that the soak checks over 6 presets, 10 seeds and
   300 years, with small causes beside each run. A system that drifts out of its band is a bug, whichever direction
   it drifts.
6. **Bands are for quiet times; crises swing hard and recover (owner direction 2026-12-21).** The bands in section
   4.2 hold the world's long-run averages and a town's everyday life, not every moment. A war, siege, famine or fire
   is supposed to push numbers far out: in the walked town `TownPressure` (game/people/town_pressure.gd) turns the
   Chronicle's own settlement (siege -35, fire -25, ruins up to -30, famine -20, war -12, hunger and unrest by
   degree, plenty up to +15) into a mood that lands within about a day and lifts over about a week once the cause
   is gone, so a besieged and starving Belorgard sits around -68 against a quiet +14 and is back three weeks after
   the siege lifts (test_valley_vitality VV7-VV9). A burnt town stays gloomy while its houses stand in ruins and
   recovers as they are rebuilt (test_valley_town_crisis). The band only forbids the two extremes the owner named:
   a world frozen at its start, and a world that never comes back.

## 3. Pillars, and what "done" means for each

| # | Pillar | Done means (player-visible, in the shipped flow: title → New Journey → the world) |
|---|---|---|
| P1 | **World setup** | Size, biomes, cultures, presets and every advanced setting (all 23 kept) are offered in New Journey, and each one changes the world you then walk in (not only the history sim). |
| P2 | **Logical presets** | Pick a way to begin (guided, sandbox, a ruler, a servant, a merchant, a land at war) and a world preset, and jump straight into a tailored experience; or set every option yourself. |
| P3 | **Character** | Choose a class of your own (creator with disciplines) or a preset character; both start with matching skills, gear and ties. |
| P4 | **Ways to start** | (a) a guided beginning that teaches the basics and earns you a mount; (b) a sandbox start; (c) arrive at a point in a watched history as your own character; (d) take over anyone who already lives there, ruler to servant. |
| P5 | **Settlements at every scale** | Each culture builds its own hamlets, villages, towns, cities and capitals; the largest hold hundreds of buildings; you can travel between them. |
| P6 | **People with lives** | Routines, needs, moods and feelings, personality leanings that drive their choices, relationships and memory of you. |
| P7 | **Realm layer at strategy depth** | Rulers, courts, armies, campaigns, sieges, battles, diplomacy, succession and rebellion; warbands you command. |
| P8 | **Economies** | Production, scarcity, prices, trade between settlements, caravans; your livelihoods feed and are fed by them. |
| P9 | **Bounded butterfly effect** | Causes spread through people, towns and realms; section 4's bands hold over centuries. |
| P10 | **Your impact, felt** | Deeds, reputation, crime, relationships, holdings and titles; the world visibly answers you (people, prices, quests, realms). |

## 4. World vitality: how section 2 is measured

### 4.1 The soak

`tools/world_vitality/world_vitality.py` runs the history simulator (`chronicle_cli`) over every preset, ten seeds,
and checkpoints at years 10, 50, 100, 200 and 300. Next to each untouched run it runs two **small causes** at year 5,
each the size of one person's act: a ruler's temperament shifted (`--nudge ruler:ambitious:40@y5`) and one town set
alight (`--ignite hamlet@y5`); and, since 2026-12-21, a player's first year: someone arrives in the first town at
year 5, kills its bandit captain, settles a feud, brings 200 grain, pays off a debt and leaves at year 6
(`chronicle_cli --players`); and a ruler's year: the same town's ruler, taken over at year 5, declares war on a
neighbouring realm; and a claimant's year: the realm's most famous office holder, taken over at year 5, backs a
claimant, works on the court and strikes for the seat (SIM_CONTRACT §20.12). The current numbers: `docs/WORLD_VITALITY.md`.

### 4.2 The bands

A preset passes a band when at most one of its ten seeds misses it.

| Lens | Band | Why |
|---|---|---|
| No convergence | From year 50: at least 2 realms. From year 100: effective realms (1 / Σ share²) ≥ 1.6 (The Old Empire: from year 200; one vast realm for its first century is its premise). From year 200: no realm holds more than 85% of settlements. | One realm owning everything ends the strategy game. |
| No collapse | Population at every checkpoint ≥ 50% of year 10's. | A dying world is a stalled world. |
| No stall | Events per year in each later window ≥ 40% of the year 10–50 rate; at least 1 war, fallen realm or succession per century window. | Something must keep happening. |
| You matter | At year 100, at least half the seeds show a small cause changed who rules or which realm holds which town (≥ 2%); the same for the player's first year alone and for a ruler's war alone. | A cause, and a player, must reach beyond their own street. |
| No blow-up | At year 100, the median small cause moves population ≤ 25%, effective realms ≤ 40% (relative) and the top realm's share ≤ 0.25. | It changes the particulars, not the world's character. |
| Markets move | From year 100: at most half of all (town, good) prices sit below 60% of the good's base, and at most half the towns hold tools at the price floor (≤ 30%). The ceiling likewise (≥ 3.7 times the base): at years 2, 6 and 10, while a journey opens, at most 40% of all prices stand there; from year 100 at most 25%, and no good stands there in more than half the towns. | Pinned prices, low or high, make trade, caravans and livelihoods meaningless (P8), and a want every town shares makes every preset alike. |

### 4.3 Where it stands (2026-12-21)

`docs/WORLD_VITALITY.md` has the tables. Six presets, ten seeds, 300 years:

| Run | Presets within every band |
|---|---:|
| Before Stage 3, what New Journey made (`world.generator = classic`, classic politics) | 0 of 6 |
| The v2 map (`world.generator = v2`), with the living stores | 3 of 6 (was 1 of 6) |
| The v2 map with `politics.model = living` and `economy.model = living` (cloud V: cold lands feed fewer people, the organic map) | **6 of 6** (was 3 of 6) |
| Classic map, `politics.model = living`, the economy as it was (with the markets band) | see `docs/WORLD_VITALITY.md` |
| **Now, what New Journey makes (classic map, `politics.model = living`, `economy.model = living`)** | **6 of 6** |

- **Prices at the ceiling, found and fixed (2026-12-23, run AA).** New Journey's worlds opened with about half of all prices
  pinned at four times their worth, the same in every preset; a band now holds the ceiling as it holds the floor. By preset at
  year 2 the share fell from 0.45-0.55 to 0.16-0.31, at year 100 to 0.03-0.05. 5 of 6 presets are within every band on seeds 1 to
  10 (free_cities misses one probe band, 0.064 against 0.060), 6 of 6 on seeds 11 to 20.
- **Convergence, found and fixed.** On the classic map one realm swallowed the world within 50–100 years in most
  seeds and stayed. Towns rising against an over-stretched or foreign crown (`OP_UPRISING`) and the rest of the
  v2 politics only ran on the v2 map. The new knob `politics.model` (auto | living) runs them on any map; New
  Journey hands `living` to every new world (`game/scenes/menu/schema_config.gd` `CHRONICLE_MENU_DEFAULTS`), the
  schema default stays `auto` so the goldens keep their meaning. An imperial court's extra strength now wanes after
  150 years (`kImperialMandateTicks`, `chronicle/src/sys_politics.cpp`): an Old Empire may rule its first century,
  not forever.
- **Pinned prices, found and fixed.** In New Journey's worlds tools sat at the price floor in every town for
  centuries, and iron, stone and timber in most (the M1 economy never wears stock down and households never change
  trade). The new knob `economy.model` (auto | living) gives each good a fair store (30 days; 90 for timber, stone
  and tools), reads its price against that store, wears stock down past 4/3 of it, and moves about one household in
  five a year out of a trade that has sunk below 60% of its worth into one that pays three times as much (never out
  of farming or herding). A first try that wore every good down to 40 days starved burnt towns of timber to rebuild
  and doubled famines; that is why the store differs by good. New Journey hands `living` to every new world; the
  schema default stays `auto` (classic and v2 goldens byte-identical before the bless).
- **What you can do grows with who you are** (owner direction 2026-12-21). A player's deeds carry by their
  standing (`deed_standing`, `chronicle/src/players.cpp`: fame, office, wealth and the notables who think well of
  them, 1 to 4): the town's opinion moves by the deed times standing; from 2 the province's notables hear of it,
  from 3 the realm's court does; the deed's material effects (safety, danger, unrest) grow by half the standing. A
  ruler can take their realm to war from the war-council table (`DIR_DECLARE_WAR`, one choice per bordering realm,
  `game/world/realm/tests/test_ruler_war.gd`), and the war's "why" leads back to the decree. In the soak a ruler's war
  in year 5 moves more of the realm map than a newcomer's year in most presets (year 100: 17-77% against 13-76%),
  and within five years adds a war and, in most seeds, captured towns.
- **Overturning a ruler, by standing** (SIM_CONTRACT §20.12, `OP_P_PLOT`). A player can start or join a plot, back
  a claimant, win the court by persuasion or a gift, strike for the seat of the same realm, raise a rising, or tell
  the ruler for favour. Odds are sums of the plotters' share of the people and of the court, the player's standing
  and the court's regard against legitimacy, cohesion and the ruler's support; the ruler's own kin always tell. A
  nobody may carry a plot's messages and hangs if it is found; a lord of standing 2 may seat a claimant and goes to
  prison for a year if the blow fails; from standing 3 a great lord may take the seat himself, and flees into exile
  with a price on his head if he loses. A seat taken by force costs legitimacy and the old court's regard, which
  invites the next plot. With the claimant probe (a lord backs a claimant in year 5), all 6 presets stay within every
  band; at year 100 it has changed who rules in every preset and moved 14-75% of the realm map (median by preset)
  while population moves 1-3%. In the soak no such lord took a cohesive realm's seat: most strikes were crushed.
- **A player's first year matters, in proportion.** With the player probe, all 6 presets stay within every band.
  By year 100 a player's year of deeds in one town has changed who rules in every preset and moved 13-76% of the
  realm map (median by preset), while population moves 1-4% and no preset becomes another kind of world.
- **Kingdoms rise as well as fall (C23, run F).** Measured per realm (a realm under a quarter of the towns at some
  decade, over 0.4 for two decades later), small realms already rose often before (8, 2, 9, 4, 6, 4 of 10 by preset);
  run E's "3 of 60" was the checkpoint column's blind spot. What was missing were causes and loops back: with
  `politics.model = living` a small realm now rises through leagues against the strongest (`EK_ALLIANCE_CALL`), a
  conquest's momentum, an able or beloved ruler, claims and unions by marriage (`EK_INHERITANCE`), rich towns' hired
  swords and a breakaway that keeps going, each readable in `why()`, and a riser meets the league, resentment in its
  own towns past 40% of the world, admin load and spent claims (`chronicle/src/sys_politics.cpp` "Roads up"). All 6
  presets stay in every band; a rise in 8, 3, 10, 6, 3, 2 of 10 runs: the quarter-to-a-half target is met in
  dark_age and shattered_provinces only (old_empire and frontier_colonies over, as before; free_cities just over;
  daggerfall_classic under). An Old Empire without the strong court now breaks within its first decade.
- **Small causes**: everywhere they change who rules and which realm holds which town, and no cause shifts what
  kind of world grows (two standard errors, ten seeds).
- **The v2 map keeps its people** (cloud V, run F of `docs/WORLD_VITALITY.md`). On v2 a low staple yield lowered every
  farmer's output, so a cold town had no size at which it fed itself, and its new households drifted out of farming
  while it went hungry. Poor land now feeds fewer people rather than hungrier ones (three quarters of a field's
  shortfall under 0.9 becomes land it cannot hold hands on, a quarter stays in the yield), poor land draws households to
  food trades, and a hungry town's new households take to the fields. With living politics and economy all 6 presets
  stay within every band on v2; cold towns are smaller (540 against 650 people in dark_age at year 100) and live closer
  to the land. The default generator flips only after the PC judges the map sheets (`docs/prod/worldgen/pics/`).
- **The walked town over 60 days** (`tests/world/test_valley_vitality.gd`, Belorgard's own PersonStore): moods stay
  in a living band every noon (the town's mean 13-29 on the -100..100 scale, spread 24 or more, nobody stuck at an
  extreme), the town's mood moves on most days, memory stays within its caps while rumours travel, and a petty
  theft on day 3 leaves its witnesses colder toward the player two months later, fading, without moving the town's
  mood; a killing is still half held. Not yet measured: the walked valley's prices and the player's standing over seasons of play.

## 5. Status against the code

Maintained by whichever session last changed a pillar. CLOUD = pure GDScript, data, C++ source or tests, provable
headless on Linux. PC = needs Vulkan frames, a Windows DLL rebuild, art, animation or play by feel.

| # | Where it stands | Next (owner) |
|---|---|---|
| P1 | New Journey offers realm, rules (with the 23 advanced settings, kept by owner decision 2026-12-20), history and origin steps (`game/scenes/menu/main_menu.gd` `STEP_REALM`..`STEP_ORIGIN`); presets are the 6 world presets in `data/config/presets/`. | Audit which knobs reach the walked world, not only the sim (CLOUD). |
| P2 | New Journey's first page offers six ways to begin ("How you want to begin": A Guided Beginning, The Open World, Rule a Realm, Serve a Household, A Merchant's Life, A Land at War; `data/config/experiences.json`, `game/core/journey_experiences.gd`, `tests/slice_ws1/test_journey_experiences.gd`). Each sets the opening's road, optionally the world preset and whose life to take over; with none chosen the journey asks on arrival. | More ways as the systems they lean on grow (a caravan master, a hedge mage) (CLOUD); the row's look (PC). |
| P3 | Character creator: face presets, four lifepath stages, four disciplines (`game/scenes/menu/creator/character_creator.gd`, `game/people/data/creator/`); six ready-made characters in a row at the top of the Look page (`pregens.json`, `CreatorRules.pregen_creator`), each taken whole and still editable; journey background carries name, purse and kit (`test_creator_pregens` 11/11). | PC: GPU look at the creator's new row and each ready-made face. |
| P4 | (a) "The Road In" ends with earning Bramble the mare (`game/scenes/valley/valley_orientation.gd`, `valley_mounts.gd`); (b) "I know these roads" sets it aside; (c) arrival after a watched history in a chosen place; (d) take over anyone alive who lives there, ruler to beggar (origin step "Or live as someone who is already here", `SpawnPicker.takeover_candidates` / `choose_takeover`, `tests/slice_ws1/test_takeover_anyone.gd`). A take-over arrives as "Your Place": who you are, whom you answer to and what your place lets you do (a ruler's decrees at the War Council Table, `DirectiveDesk`; a servant's work; a merchant's trade), with an opening tie to their own lord or counsellor (`ValleyOrientation.road_offer`, `JourneyStart.resolve_opening_tie`, `tests/slice_ws1/test_your_place.gd`). | The cards' and panel's look and the opening's feel (PC). |
| P5 | The walked world is the 512 m valley with Belorgard plus linked scenes; 2 km and 3–5 hamlets is the next milestone (`docs/GAPS.md` §2.1). Cities of hundreds of buildings are not walkable yet. | Settlement scale-up: layouts and data CLOUD; streaming, draw calls and look PC. |
| P6 | Audited 2026-12-21. The walked town's people (`PersonStore` via `ValleyPeople`, `game/people/`): six needs and an hourly mood from them plus what they recently learned (`PeopleSim._needs_and_mood`); eight traits and two quirks choose their evening (`PeopleSim` activity scoring with `quirk_bonus`); memory of facts and deeds (Info, cap 32), rumours that spread at shared tables, opinion and familiarity toward the player that conversation and deeds move (`DeedJudge`, `DialogueService`), faces that show their mood while they talk (`ValleyTalk._speak`). The realm's notables carry traits that drive plots, wars and tolls in the Chronicle. Opinions of the player fade slowly (owner decision 2026-12-21, `PeopleSim._fade_opinions_of_players`): a petty grudge or kindness wears off over a couple of months; a deed that cannot be undone (a killing, a fire, a rescue) keeps half its weight while it is remembered. The town feels what happens to it (C22, `TownPressure`): a siege, famine, fire, ruins, war or unrest in the Chronicle's Belorgard pulls every mood down within a day and lifts over a week once it ends (`test_valley_vitality` VV7-VV9, `test_valley_town_crisis`). | Barks and dialogue that name the crisis (`PersonStore.town_reasons`) (CLOUD); faces and moods under Vulkan (PC). |
| P7 | Chronicle realms, wars, battles, captures, successions, uprisings and living politics on any map (`politics.model`, Stage 3), warbands. A player's deeds carry by standing and a ruler can declare war on a bordering realm (C21, `test_ruler_war`). A player can overturn a ruler, by standing: start or join a plot, back a claimant, win the court, strike for the seat of the same realm or raise a rising, or tell the ruler for favour; failure means the gallows, prison or exile with a price on the head (`OP_P_PLOT`, SIM_CONTRACT §20.12; the war-council table's plots page, `PlotDesk`; `chronicle/tests/plots.sh`, `test_plot_live` 34/34; the soak's claimant probe keeps all 6 presets within every band). Realms fall and rise: a small realm's roads up (leagues against the strongest, a conquest's momentum, an able or beloved ruler, claims and unions by marriage, rich towns' hired swords, a breakaway that keeps going), each with a loop back and its cause in `why()` (C23, `chronicle/tests/rise_test.cpp`; `WORLD_VITALITY.md` run F: all bands held, rise target met in 2 of 6 presets). | the rise rate in old_empire, frontier_colonies (too often) and daggerfall_classic (too rare) (CLOUD, soak); PC: rebuild the Windows `chronicle` DLLs from this source (the old DLLs refuse the 324-knob schema and lack `submit_plot`); the plots page's look and feel (PC). |
| P8 | Chronicle prices, caravans, famines; valley economy binding (`docs/CHRONICLE_BALANCE_REPORT.md`). Living economy on in New Journey (`economy.model`, section 4.3): glutted prices fall from about 70% of town goods to 10-25%, tools leave the floor, all 6 presets keep their people over 300 years (`tests/config_live/test_world_living_economy.gd`). | The v2 map's sink with the living hold days (CLOUD); PC: rebuild the Windows `chronicle` DLLs (the 324-knob schema). |
| P9 | Section 4.3: New Journey's worlds pass every band in all 6 presets, markets included (`politics.model` and `economy.model` living; `tests/config_live/test_world_living_politics.gd`, `test_world_living_economy.gd`). The v2 map passes 3 of 6. | The v2 map's cold presets and shattered provinces' fire reach (CLOUD source + soak, before v2 becomes the default); a long-play soak of the walked valley's own layer (CLOUD); PC DLL rebuild as P7. |
| P10 | Deeds, witnesses, bounties, reputation, quests from situations (`docs/GAPS.md` §2.1, `docs/DYNAMIC_QUESTS.md`); the valley's causal ripples (`ValleyCausalRipples`, loops 1-10: elections, bounties, companions, heirs, trials, prices). Over centuries: a player's first year of deeds (bandit captain, feud, grain, debt) reaches every preset's history without changing its kind (section 4.3, the soak's player probe). A plot against a ruler is felt: a notice and a journal line for each act, the realm's talk when it comes out (a coup, a crushed plot, a betrayal, a rising), a price on the player's head reaches the walked town's watch as a bounty (`PlotDesk`, SIM_CONTRACT §20.12). | A long-play soak of the walked valley's own answer to the player (CLOUD); how it reads on screen (PC). |
