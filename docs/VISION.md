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

## 3. Pillars, and what "done" means for each

| # | Pillar | Done means (player-visible, in the shipped flow: title → New Journey → the world) |
|---|---|---|
| P1 | **World setup** | Size, biomes, cultures, presets and every advanced setting (all 23 kept) are offered in New Journey, and each one changes the world you then walk in (not only the history sim). |
| P2 | **Experience presets** | Logical one-click starts (for example: a guided beginning, a frontier sandbox, a court intrigue, a kingdom at war) that set world rules, start mode and character together. |
| P3 | **Character** | Choose a class of your own (creator with disciplines) or a preset character; both start with matching skills, gear and ties. |
| P4 | **Start modes** | (a) guided beginner quest that teaches the basic systems and ends with your own mount; (b) sandbox; (c) arrive at a chosen point in history as a custom character; (d) take over anyone alive in the world, rulers and servants included, with their household, holdings and duties. |
| P5 | **Settlements at every scale** | Each culture builds its own hamlets, villages, towns, cities and capitals; the largest hold hundreds of buildings; you can travel between them. |
| P6 | **People with lives** | Routines, needs, moods and feelings, personality leanings that drive their choices, relationships and memory of you. |
| P7 | **Realm layer at strategy depth** | Rulers, courts, armies, campaigns, sieges, battles, diplomacy, succession and rebellion; warbands you command. |
| P8 | **Economies** | Production, scarcity, prices, trade between settlements, caravans; your livelihoods feed and are fed by them. |
| P9 | **Bounded butterfly effect** | Causes spread through people, towns and realms; section 4's bands hold over centuries. |
| P10 | **Your impact, felt** | Deeds, reputation, crime, relationships, holdings and titles; the world visibly answers you (people, prices, quests, realms). |

## 4. World vitality: how section 2 is measured

### 4.1 The soak

`tools/world_vitality/world_vitality.py` runs the history simulator (`chronicle_cli`) over every preset, six seeds,
and checkpoints at years 10, 50, 100, 200 and 300. Next to each untouched run it runs two **small causes** at year 5,
each the size of one person's act: a ruler's temperament shifted (`--nudge ruler:ambitious:40@y5`) and one town set
alight (`--ignite s1@y5`). The current numbers: `docs/WORLD_VITALITY.md`.

### 4.2 The bands

A preset passes a band when at most one of its six seeds misses it.

| Lens | Band | Why |
|---|---|---|
| No convergence | From year 50: at least 2 realms. From year 100: effective realms (1 / Σ share²) ≥ 1.6. From year 200: no realm holds more than 85% of settlements. | One realm owning everything ends the strategy game. |
| No collapse | Population at every checkpoint ≥ 50% of year 10's. | A dying world is a stalled world. |
| No stall | Events per year in each later window ≥ 40% of the year 10–50 rate; at least 1 war, fallen realm or succession per century window. | Something must keep happening. |
| You matter | At year 100, at least half the seeds show a small cause changed who rules or which realm holds which town (≥ 2%). | A cause must reach beyond its own street. |
| No blow-up | At year 100, the median small cause moves population ≤ 25%, effective realms ≤ 40% (relative) and the top realm's share ≤ 0.25. | It changes the particulars, not the world's character. |

### 4.3 Where it stands (2026-12-21)

- **Shipped default (`world.generator = classic`)**: 5 of 6 presets **converge** into one realm within 50–100
  years and stay there; only `daggerfall_classic` (the largest world) passes every band. Cause found: towns rising
  against an over-stretched or foreign crown (`OP_UPRISING`, `chronicle/src/sys_politics.cpp`) only run under
  `world.generator = v2`.
- **`world.generator = v2`**: realms stay varied (`free_cities` passes every band) but several presets **lose most of
  their people** over 300 years (`dark_age` down to 9% of year 10) and the event rate **falls** with them.
- Small causes: everywhere they change rulers and the map without changing the world's character. Good.

Fixes in progress and their state: section 5, row P9.

## 5. Status against the code

Maintained by whichever session last changed a pillar. CLOUD = pure GDScript, data, C++ source or tests, provable
headless on Linux. PC = needs Vulkan frames, a Windows DLL rebuild, art, animation or play by feel.

| # | Where it stands | Next (owner) |
|---|---|---|
| P1 | New Journey offers realm, rules (with the 23 advanced settings, kept by owner decision 2026-12-20), history and origin steps (`game/scenes/menu/main_menu.gd` `STEP_REALM`..`STEP_ORIGIN`); presets are the 6 world presets in `data/config/presets/`. | Audit which knobs reach the walked world, not only the sim (CLOUD). |
| P2 | Only world-rule presets exist; no experience presets that also set start mode and character. | Add experience presets (CLOUD). |
| P3 | Origin step offers generated backgrounds per settlement (`game/scenes/menu/spawn_picker.gd`). | Audit creator/disciplines and preset characters (CLOUD). |
| P4 | Arrival in a chosen settlement after a watched history; one adoptable notable is picked by hash among a settlement's notables (`spawn_picker.gd:495`). No choice of whom to take over; no guided mount quest found yet. | Let the player pick anyone to take over, rulers and servants included; guided beginning ending with a mount (CLOUD); feel of the opening (PC). |
| P5 | The walked world is the 512 m valley with Belorgard plus linked scenes; 2 km and 3–5 hamlets is the next milestone (`docs/GAPS.md` §2.1). Cities of hundreds of buildings are not walkable yet. | Settlement scale-up: layouts and data CLOUD; streaming, draw calls and look PC. |
| P6 | NPC daily schedules and sheltering, notables with traits (`docs/VILLAGERS.md`, `docs/M6_NOTABLES_V2.md`). | Audit moods, feelings and memory of the player (CLOUD). |
| P7 | Chronicle realms, wars, battles, captures, successions, uprisings (v2 only), warbands. | Uprisings for every generator; see P9 (CLOUD source, PC DLL rebuild). |
| P8 | Chronicle prices, caravans, famines; valley economy binding (`docs/CHRONICLE_BALANCE_REPORT.md`). | Long-run gluts (tools at 0.5x by year 500) (CLOUD). |
| P9 | Section 4.3. | Make every preset pass the bands under the shipped default (CLOUD source + soak; PC rebuilds the Windows `chronicle` DLL). |
| P10 | Deeds, witnesses, bounties, reputation, quests from situations (`docs/GAPS.md` §2.1, `docs/DYNAMIC_QUESTS.md`). | Audit how the world answers the player over time (CLOUD). |
