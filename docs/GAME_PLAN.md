# REALM: Living World — Master Game Plan

*Status: draft v1, 2026-12-10. Merges four design drafts (living-world simulation, player experience, engine, procedural content) and two critiques (feasibility, fun). Where the drafts disagreed, this document picks one answer and says why. Section 8 lists the open questions only the owner can answer.*

---

## 1. Pitch and design pillars

### Pitch

You are one person in a voxel world that keeps living without you. Kingdoms are founded, grow too large and split apart. Caravans carry grain along roads that exist because caravans use them. A baker has a temper, a lord holds a grudge and a pretender plots against him. Every one of them acts on who they are, and their actions change prices, borders and buildings. You play the game up close, the way you play Daggerfall: walk, talk, fight, cast, travel, loot, rest. The world around you runs on the kind of systems found in Bannerlord and Dwarf Fortress, but you never command it from a map. You change it the way a person would: by killing the right man, saving the wrong one, setting a granary on fire, or carrying a letter. Before play you shape the world (its size, its politics and its themes), then either step into it at the present day or watch its history unfold and jump in at any moment. The voxels are all generated, so the history shows up in the architecture: the scorched district from the siege of year 212, the stone guildhall from the boom, the patched coat on the gambler.

### Pillars

Each pillar is also a test for cutting things. A feature that serves none of them is cut.

**P1. Physics → deed → world.** Things that happen physically become events the world remembers, and those events feed the simulation.
- *This means:* a fire that spreads from your spell to a granary is recorded as your arson. The food stock drops, prices rise and the town turns hostile, and none of it is scripted. Every milestone demo shows at least one such chain from end to end.
- *This does NOT mean:* simulating everything everywhere. MatterSim runs only near the player. Faraway fires are settled as abstract events.

**P2. The world hands you problems, not a quest board.** Quests are real problems in the world's state that someone wants solved.
- *This means:* problems get worse or get solved without you. Any approach that achieves the goal counts. Problems you ignore have consequences you can see coming.
- *This does NOT mean:* pure procedural chores. About 30 hand-written story templates (complications, twists, sympathetic targets) give generated quests their shape.

**P3. Every number is visible.** A simulation variable may exist only if the player can perceive it within about 10 minutes of play, through a voxel change, a line of dialogue, a price, a rumour, a book, a proclamation or the map.
- *This means:* each variable gets a named way of being shown to the player, recorded in the design ledger.
- *This does NOT mean:* hiding depth. Depth is welcome when it is visible.

**P4. Nobody is the same within reach.** People, houses, dungeons, kingdoms and policies are built from parts combined by their own history and personality, never from reseeded noise.
- *This means:* within a settlement, and among notable people anywhere, nothing visibly repeats (uniqueness hashes plus re-rolls). Every notable has one quirk you can see within 30 seconds of meeting them.
- *This does NOT mean:* a mathematical guarantee across 150,000 background people. Uniqueness is promised where the player can perceive it.

**P5. Personal scale.** You are a person, not a cursor.
- *This means:* you can lead a war band of up to about 20 with orders you could shout. As a leader you give directives (raise taxes, make peace) that bias the AI.
- *This does NOT mean:* unit selection, a tactical map or managing your holdings tick by tick.

**P6. Theme is data.** Core systems know tags and roles, never nouns.
- *This means:* "sword", "mana", "king" and "grain" live in a theme pack. A steampunk or prehistoric world swaps the pack and adds a few small modules for its own operations.
- *This does NOT mean:* that a second theme ships early. The skeleton is proven by a tiny reskin. Real second themes come after fantasy is fun.

**P7. Configurable with sane defaults.** Every random choice reads its parameters from one declared schema, and presets are small sets of overrides on that schema.
- *This means:* a front screen with presets and about 8 basic sliders, plus an Advanced tab that is generated automatically and lists everything.
- *This does NOT mean:* that every combination of extremes is supported. Basic knobs have a tested range. Advanced knobs are best effort and labelled as such.

**P8. Player-deep, NPC-cheap** (adopted 2026-12-10, decision 11). Every hands-on mechanic (forging, cooking, alchemy, elections, gathering) declares three things: the player's full interactive loop; an NPC abstraction that is a pure function of fields Chronicle already stores, with no new per-NPC state machine; and a bounded exit into the sim (a goods tag with a quality tier, a capped unique Item, or a Deed).
- *This means:* the player forges a blade at a real heat and quench; the village smith's blades come from one cached CraftProfile and one monthly recipe.
- *This does NOT mean:* that NPC output is fake. The same function produces both, so the smith's wall, the loot and the economy agree (P3).

---

## 2. The answer up front: can we build new places at the same fidelity?

**Yes.** The reference game contains no models or textures. Every cottage, NPC, door, rock, chapel and dungeon hall is GDScript writing palette IDs into a `VoxelVolume`, and our GDExtension reproduces those volumes bit for bit (239/239 dumps; MatterSim 226/226). The charm comes from a small set of operations that we can reuse:

- frame-first timber bays (`cottage_builder.gd`: `BAY`, `PLATE`, per-wall bay tokens like `window`, `brace_r`, `door`);
- Barony-style form shading on body parts (`character_kit.gd`);
- hash-jittered picks from 3–4 hand-tuned shades per material group (`voxel_palette.gd`);
- the dungeon's carve → dress → frame → kit operations (`dungeon_builder.gd` says it was "built only from the operations the generator will use later");
- dense furnishing kits (`dungeon_kit.gd`, `bedroom_kit.gd`);
- flora, masonry, critters and atmosphere.

What is hand-authored is the **choices**: which bay gets the door, where the hall goes (`HALL`, `TUNNEL_A`, `ROADS` constants). So the work is to **lift those choices into data and let culture, personality and simulated history make them**. The operations remain the fixed, hand-tuned vocabulary. Generators only combine operations and never draw raw voxels, so their output cannot fall below the reference's quality. This is the core bet on content quality, and golden parity tests protect it: the existing cottage, villager, hall and region slice must rebuild pixel-identically through the new generators when given a "reference plan".

**Caveats, honestly stated:**

1. **Scale is the main new engine risk.** Voxels are 1/16 m. The village slice is 20 × 12.5 × 20 m and the dungeon 40 × 16 × 44 m as one dense ~115 MB grid. One square kilometre at 256 voxels tall is about 65 billion cells. An open world therefore needs **sparse chunked storage, on-demand generation, streaming, distance LOD and save deltas**. None of that exists yet. Full resolution only ever exists in a bubble of roughly 48 m around the player; everything beyond is a coarser view of the same deterministic functions.
2. **The 256-entry palette is too small.** One biome kit already uses 174 entries. Storage moves to 16-bit global material IDs, with an 8-bit palette built for each section when it is meshed, so the ported mesher stays untouched.
3. **The hand-authored interiors (chapel, inn, prison, shop, undercroft: about 3,000 lines of fixed coordinates) do not generalise for free.** They ship first as "vignette" prefabs (hero rooms with a footprint and sockets) and are turned into grammars one room kit at a time.
4. **Nobody moves.** NPCs today (`voxel_npc.gd`) are seated puppets: a rigid body plus a head pivot and hand pivots driven by sine waves. They have no legs, no walking, no hit reactions. A procedural voxel rig is a prerequisite for combat and for living towns.
5. **There is no simulation, AI, economy, quest, combat, dialogue, inventory or UI layer in the reference.** All of that is new work. Treat the voxel art as solved and everything else as greenfield.

---

## 3. Architecture overview

### 3.1 Layers

```
 ┌──────────────────────────────────────────────────────────────────────────────┐
 │ DATA LAYER  (theme packs + config schema; JSON/Resources, no engine code)     │
 │  themes/fantasy: materials, goods, roles, building/room types, cultures,      │
 │  bestiary, spells, policies, laws, text grammars, NPC part sets                │
 │  core/config_schema: every knob {key,type,range,default,tier,doc}             │
 └───────────────┬───────────────────────────────────────────────┬──────────────┘
                 │                                               │
 ┌───────────────▼───────────────┐    SiteDescriptor /     ┌──────▼──────────────────┐
 │ CHRONICLE (C++, headless,      │    BuildingPlan /       │ CONTENT PLANNERS         │
 │ deterministic)                 │──► NpcLook / Situations ►│ (GDScript first)         │
 │  Map: terrain/climate/roads    │                         │ settlement, building,    │
 │  Sites, Factions, People,      │ ◄── Events / Deeds ──── │ dungeon, NPC assembler   │
 │  Cohorts, Parties, Goods,      │                         └──────┬──────────────────┘
 │  Event log + causal graph      │                                │ plans (pure data)
 │  Sim tiers: World/Region/      │                         ┌──────▼──────────────────┐
 │  Bubble/Focus                  │                         │ VOXEL REALIZATION (C++)  │
 └───────────────┬───────────────┘                         │ VoxelWorld: bricks,      │
                 │ handles + queries                        │ sections, TerrainFn,     │
 ┌───────────────▼────────────────────────────────────┐    │ stamp, deltas, mesh, LOD,│
 │ PLAYER & LOCAL LAYER (GDScript, views over C++ data)│◄──►│ nav, MatterSim (near),   │
 │  avatar, rig/animation, combat FSM, spells→ops,     │    │ VoxelLiquid, Conditions  │
 │  dialogue, inventory, UI, quests journal, director  │    └─────────────────────────┘
 └────────────────────────────────────────────────────┘
```

**Invariant 1:** voxels are a pure function of (seed, config, map, site plans and building history, delta log). The simulation never touches voxels. Voxels feed back only through explicit Events ("building 7 burned to 40%").

**Invariant 2:** physics is not part of the determinism contract, and **the Deed is the boundary**. MatterSim, movement and combat at the local tier are allowed to be non-deterministic. When something there matters (a kill, a fire, a theft), it is resolved into a `Deed`/`Event` record. That record enters Chronicle's sorted apply phase.

### 3.2 Simulation tiers (fixed in `SIM_CONTRACT.md` at M0)

Names are fixed so that agents don't build four incompatible versions. The voxel side uses *Map / Sites / Field / Chunks*. The sim side uses *World / Region / Bubble / Focus*. The two sets of names never overlap.

| Tier | Scope | Who is an individual | Update |
|---|---|---|---|
| **World** | everything | realms, settlements, parties (armies, caravans, warbands, monster packs), ~2–5k **notables** | bucketed: parties hourly, economy daily, notables weekly, factions monthly, demography yearly |
| **Region** | player's province + neighbours | + household heads of nearby settlements, on demand | schedules every 10 game-min, needs hourly |
| **Bubble** | streamed chunks (~48–150 m) | everyone present | real time, AI 4–10 Hz, 50–150 agents |
| **Focus** | who you talk to or fight | full dialogue, memory recall, combat AI | per frame, 1–20 |

**One canonical entity table.** Detail level changes how often and how richly a person updates. It never makes them a different object.

**Promotion.** A background commoner held in a cohort gets a stable ID, `hash(settlement_id, household_slot, birth_tick)`. Their name, face, traits and quirks are drawn deterministically from that ID's random stream, so the baker is the same every visit.
- *When:* a commoner is promoted when they are seen, named in a rumour or quest, or do something notable.
- *Leaving:* when they leave the bubble they fold back into the cohort, unless they remember the player or have a relationship with a notable. In that case they stay individual for good. That is how the world remembers you.

We **do not** do statistics-matched sampling (a player never counts farmers). Schedules that explain absences, such as "in the fields", are enough.

**Catch-up.** Re-entering a place whose local state has lapsed rolls it forward in closed form: schedule phase, needs decay, stock use. It does not replay ticks.

### 3.3 C++ vs GDScript (decided)

| C++ (`gdx/src`, GDExtension) | GDScript / data |
|---|---|
| Chronicle: all sim state and **every random draw that affects the sim**, systems, event log, saves | UI, chronicle viewer, new-game wizard |
| VoxelWorld, TerrainFn, stamping, deltas, mesh, LOD, nav | Content planners (settlement, building, dungeon, NPC), at first |
| MatterSim, VoxelLiquid, VoxelConditions (already ported) | Builders/ops (existing `world/*.gd`), consuming frozen plans |
| Rasterising plans into bricks (ported once builders prove slow) | Player controller, combat feel, animation, VFX, audio |
| Hot per-entity loops (>~1,000 entities per tick) | Dialogue assembly, quest templates, narration, theme hooks |

**Rule.** Every plan (`BuildingPlan`, `DungeonPlan`, `NpcLook`) carries its own seed, computed from Chronicle. GDScript builders consume a frozen plan and never read the world seed. As a result, builder speed and threading can never affect determinism.

**Overrides.** This overrides the content draft ("planners in GDScript own their randomness") and the player draft ("a GDScript Actor with float traits"). The GDScript `Actor` is a **view** over a C++ Person record.

### 3.4 Determinism contract

- **Counter-based RNG:** `rng(world_seed, entity_id, stream, tick, n)` (SplitMix/Philox). There is no global stream, so one extra draw never reshuffles anyone else. Named streams per domain.
- **Fixed-point arithmetic** for all money, stock, opinion, population and politics: `fx` (Q16.16 `i32`) for rates, ratios and politics; `fxl` (Q47.16 `i64`) for money, stock, population totals and every accumulator (SIM_CONTRACT §3.1). Float→fixed conversion needs an explicit cast and does not compile implicitly. This is the lesson from parity work, where MinGW and UCRT libm differ in the last ulp: we take floats out of the contract instead of chasing ulps.
- **Two-phase ticks:**
  - an **intent** phase that runs in parallel per province and is read-only, emitting commands;
  - commands are then sorted by (entity_id, seq);
  - an **apply** phase runs them serially.

  Results are identical on 1 thread or 6.
- **Goldens:** `chronicle_cli --preset X --seed S --years N --hash` must give identical per-decade state hashes on every build. A drift fails CI unless it is deliberately re-blessed. This is the same discipline as `harness/compare_dumps.py`.
- **Butterfly effect without RNG bookkeeping.** Divergence spreads only through causes: one saved merchant, one changed opinion, one rerouted caravan. That is honest chaos, sensitivity to the state of the world, and the causal graph makes it debuggable.

---

## 4. Systems

Each system is described with its purpose for fun, its core model, how it interacts with other systems, its knobs and its defaults. Knob keys refer to the schema in section 5.

### 4.1 World and worldgen

**Purpose for fun.** Vistas that promise places ("I can see the city, let's go"), distinct regions to travel between, and terrain that explains history: the fort sits on the ford for a reason.

**Core model.**
- **Map:** a ~16 m/cell C++ grid, so a 4 km world is 256². It holds height, temperature, rainfall, biome, rivers, resource fields (fertility, ore, fish, timber, stone), roads and province IDs.
- **Generation steps:**
  1. tectonic-lite height (domain-warped fbm);
  2. rivers by flow accumulation;
  3. climate bands;
  4. biomes;
  5. resources;
  6. founding sites scored on fords, crossroads, harbours, mines, shrines and defensible heights;
  7. cultures seeded by region;
  8. initial factions per preset.
- **Field:** `TerrainFn(x,y,z)` samples the map plus noise at 1/16 m on demand. It reuses the bit-exact `fbm`, `value_noise` and `hash3`.

**Biomes** are data: terrain profile, strata, flora table (the `flora.gd` species with density by slope, wetness and altitude), surface groups, water behaviour, critters, weather weights and an atmosphere preset.
- The **biome registry is data from M0** (owner decision 7): `data/biomes/` holds 37 biomes, each with its own palette, flora, terrain shaping, weather, POI table, creatures and 2–4 quirks (`docs/BIOMES.md`).
- The first 5 (tagged v1) are the ones the region slice already proves or nearly proves: meadow/farmland, pine upland, mixed forest, lake and river shore, and underground/cave.
- Shipping targets per owner decision 7: M3 ≥ 3 biomes, M4 ≥ 6, M8 ≥ 12, the full catalogue after. Each new biome lands with its own set of QA views.

**Interactions.**
- Resources drive settlement placement and recipes.
- Roads are drawn where caravans actually travel, and unused roads decay.
- Deforestation around a big city turns forest into heath (deferred: see cuts).
- Weather and wetness feed VoxelConditions, so rain soaks people and soaked people conduct Storm magic better.

**Knobs.** `world.size` (tiny 2 km / small 3 km / medium 4 km / large 6 km / huge 8 km / custom up to 64 km via `world.size_km`), `world.sea_level`, `world.mountainousness`, `world.river_density`, `world.climate` (frozen…hot), `biomes.enabled`, `biomes.weights`, `biomes.target_count`, `world.resource_richness`, `settlement.density`, `world.dungeon_density`, `world.wilderness_share`. (Exact keys: `data/config/schema.json`.)

**Default:** medium 4 × 4 km, about 40 settlements, about 60 dungeons and lairs.

### 4.2 History, timeline, spectate and jump-in

**Purpose for fun.** The world you enter has *reasons*. Watching history is a toy in its own right, and choosing when and as whom to enter is a memorable start.

**Core model.**
- **The epoch run** is the same Chronicle sim at World tier only, running at maximum speed. There is no separate legends generator, so history always agrees with the present.
- **Default epoch is 100 years** (the player meets the last 30–50 years through ruins, family lines and grudges). 300 years is allowed but not the default.
- Snapshots every 10 years exist for save and recovery. Scrubbing backwards in the viewer is deferred.

**Watch mode** is a stylised top-down map:
- borders animate, parties move as dots, settlements are glyphs sized by tier;
- a chronicle ticker shows event cards, which later get a **voxel postcard** of the site rendered with the capture tooling;
- speed runs from 1 day/s up to maximum.

**Jump in** at any moment opens a spawn picker. Choose a settlement, then either a background generated from the current state ("a refugee of the burning of Harrowmere", "a recruit of the Duke", "the miller's disinherited second son") or a specific existing person. Your origin is written into the actor graph: you have real kin, a hometown and perhaps a debt.

**Immerse now** is jump-in at the end of the default epoch with a recommended background.

**Event log and causal graph.**
- Every Event has `causes[2]` (event IDs) and an importance score: magnitude × fame of the actors × rarity × proximity to the player.
- The viewer shows events above a threshold.
- In game, the same log feeds **chronicle books** written by a biased chronicler whose traits colour the text, **ballads**, **rumours**, **proclamations** and the player's **Legend page**.
- A **"Why?"** link walks the causal graph.
- The **Worldline view** marks events whose causal chain reaches one of your deeds, e.g. "This war exists because you spared Ser Odo, 14 years ago". This is the butterfly effect made *felt*.

**Pressure injectors** stop worlds settling into boring equilibria. They are seeded, so they stay deterministic: plague, drought, monster migration, comet or omen, a charismatic prophet, a new ore strike. A dynamism meter counts events per year, and if borders haven't moved in 50 years the injector rate rises.

**Game-time scale (decided).** This decides whether impact is ever felt.
- **The default is 1 game day ≈ 30 real minutes while walking around** (time scale 48×).
- Overland travel, sleep and waiting compress time strongly. A 3-day journey takes about 30 seconds of real time and rolls for encounters along the road graph.
- A typical 40-hour playthrough therefore covers about 1–2 game years.
- Cadences are set against this:
  - prices and rumours react within days;
  - a local consequence of a deed (a price spike, a guard posted, a funeral, a new building started) is visible **within 1–3 sessions**;
  - succession crises and wars play out over weeks to months, so a player sees several.
- The developer's "fast-forward 30 years" proof stays a dev and watch-mode tool, not the player's main experience.

**Knobs.** `history.epoch_years` (0–300, default 100), `history.start_mode` (immerse / watch), `time.day_length_min` (time scale = 1440 / it), `time.travel_compression`, `sim.dynamism` (event volatility), `sim.injector_rate`, `sim.injector_set` (toggle each), `chronicle.importance_threshold`.

### 4.3 People and personality

**Purpose for fun.** Fable-like charm. You can tell people apart within 30 seconds, and their temperament changes what they do to you and to the world.

**Core model (one schema, decided).**
- **8 trait axes**, stored as `i8` −100..100:
  - Bold–Timid
  - Kind–Cruel
  - Honest–Deceitful
  - Greedy–Generous
  - Pious–Profane
  - Ambitious–Content
  - Loyal–Fickle
  - Hot–Calm

  Curiosity and vanity, which other drafts proposed as axes, become quirks. Axes are chosen for visible differences in behaviour. Floats are rejected because they break determinism.
- **2–3 quirks** from a themed list (fears water, collects bones, sings when drunk, hates elves, hums while working, secret heretic, gambler). Traits drive the maths; quirks drive the charm.
- **Needs (6):** food, safety, rest, social, wealth, purpose. They exist only at Region tier and below. At World tier they collapse into cohort mood.
- **Ambitions (≤2):** slow goals such as become guild master, avenge my father, own the mill, marry above my station. Fulfilling or thwarting one produces an Event. *Thwarted ambitions are a main source of quests.*
- **Memories:** 32 for notables and anyone the player has touched, 4 for everyone else. Each is `{event, subject, valence, salience}` with decay.
- **Relationships:** sparse edges `{opinion, familiarity, bonds: kin|spouse|rival|oath|debt|lover|mentor}`, about 30 per notable. Opinion drifts with shared events and trait compatibility (cruel and kind drift apart; two gamblers bond).
- **Decisions** use utility AI over theme-supplied action templates: court, steal, petition lord, start business, join rebellion, desert, pilgrimage, murder rival, found hamlet. Each template has preconditions plus a score combining needs, traits, opinion and ambition. Noise comes from the counter RNG.

**Information model (merged, decided).** There is **one** information type, a **Fact** `{event_id, subject, source, confidence, age}`.
- Memories are facts a person holds personally.
- Rumours are facts passed on second-hand, with confidence decaying at each hop.
- Facts are exchanged on encounter in inns, markets and on roads, about 8 active per commoner.

This is also how news travels: a lord learns of your deed only when the rumour reaches his court. You can outrun your reputation, or silence a witness, which is a deed of its own.

**Looks express character.** Personality never edits voxels directly; it acts through possessions and body.
- A greedy merchant is well-fed and wears rings.
- A slovenly gambler has a patched coat.
- Deeds mark the player's own body the same way (section 4.9).

**Knobs.** `people.notable_density` (also a performance knob), `people.quirk_count`, `people.trait_spread`, `people.rumor_speed`, `people.memory_cap`, `people.name_style` (per culture).

### 4.4 Settlements and economy

**Purpose for fun.** Legible, physical change: price boards that move, caravans you can meet, a town that booms or starves for reasons you can name.

**Core model.**
- **Goods (start with 8, decided):** grain, meat/fish, timber, stone, iron, tools/weapons, cloth, luxury.
  - Each has tags (`food`, `fuel`, `luxury`, `military`, `arcane`) that systems key on.
  - Expand toward ~20 only when a quest or price board needs it (salt, ale, horses, reagents, books and relics come next).
  - Theme packs rename and re-tag goods.
- **Recipes:** building + workers + inputs → outputs per month, in chains of at most 2–3 links. Extraction depends on the site's resource fields.
- **Local prices:** `p = base × clamp((demand+ε)/(stock+ε), 0.25, 4)`, exponentially smoothed and computed daily. A price board in every market shows them as a voxel signboard plus UI.
- **Caravans are real Parties** choosing routes by arbitrage minus distance and danger. You can meet them on the road, raid them, escort them or tax them. This is Bannerlord's key lesson: the economy has to be things moving through space.
- **Growth and decline** depend on food security, safety, prosperity and migration. Tier and building list change over time. The ordered **building history** (founded, upgraded, damaged, burned, rebuilt) is exported to content (section 4.11). This resolves the conflict between the "site_seed + drifted list" and "grow from build intents" proposals: Chronicle emits intents in order, and content replays them.

**Interactions.**
- War drafts cohorts, production falls, prices rise, and the change is felt in every tavern.
- Banditry on a road makes caravans reroute, a town starves, and a famine situation appears.
- A player's arson destroys food stock, which raises prices and lowers the town's opinion of you.

**Knobs.** `economy.goods_set` (basic 8 / extended), `economy.volatility`, `economy.caravan_density`, `economy.road_decay`, `settlement.growth_rate`, `settlement.max_tier`, `settlement.size_distribution` (many small … one metropolis).

### 4.5 Factions, politics, policy and war

**Purpose for fun.** Kingdoms that feel different to live in, intrigue you can join or expose, and wars you can feel and nudge.

**Core model.**
- **Factions** nest as realm → vassal holding, which is the depth limit for v1. Other factions cut across that structure: guilds, cults, orders, bandit companies, colonies and monster tribes.
  - Each has a leader, members, laws, treasury, legitimacy, cohesion, claims, wars, treaties, admin capacity, culture and a heraldry seed.
- **Policies** are templates: effects on cohort mood by role and trait, treasury, legitimacy and unlocks, plus who loves or hates them in trait terms.
  - A Greedy council passes tolls; a Pious ruler passes tithes.
  - Each realm's **combination** of about 4–6 policies, with names generated from culture, makes it play differently.
  - Each policy needs a surface: a herald's proclamation, a toll booth on the bridge, a tithe collector at your door.
- **Succession: 2 laws in v1** (primogeniture, elective). Theocratic and strongest-claim come later. A succession crisis is a real event, with notable claimants who have ambitions.
- **Admin capacity** is the mechanism that makes "one massive kingdom leads to mutiny" happen.
  - Capacity comes from the capital, the roads and the ruler's skill. Holdings beyond capacity cost cohesion, and low cohesion raises unrest among vassals.
  - Vassals who are Ambitious and Fickle and who dislike the ruler form a hidden **plot** that recruits through relationship edges, then declares itself when strong enough.
  - Plots are prime quest material: find, join, betray or expose them.
- **War** runs casus belli → mobilisation → armies as Parties on the map.
  - At World tier, battles are auto-resolved: strength × terrain × leader × morale.
  - Inside the Bubble, **a battle is instantiated** around the player with real soldiers, and only that slice is simulated physically.
  - Both paths feed results back the same way.
- **Diplomacy** is kept small: truce, alliance, vassalise, marriage pact, tribute. All of it rests on notables' opinions of each other, so diplomacy is people, not meters.

**Knobs.** `politics.realm_count` (range), `politics.max_realm_share`, `politics.admin_capacity_mult`, `politics.plot_rate`, `politics.war_frequency`, `politics.succession_laws`, `politics.government_mix` (monarchy, council, theocracy, free city, chiefdom), `politics.independents` (colonies, city-states), `factions.guilds`, `factions.cults`, `factions.bandits`.

### 4.6 Combat and fighting styles

**Purpose for fun.** Close, physical fights where the environment kills as often as the blade, and opponents who fight like who they are.

**Core model.**
- **One Action FSM for every actor**, the player included: `idle → windup → active(hitbox) → recover`. Cancels into block or dodge are allowed only during windup. Timings live in data.
- **Input scheme (decided, staged).**
  - **v1:** light attack (tap), heavy attack (hold), thrust, block, dodge, and shove/bash. Feedback is strong: knockback, voxel chips and gibs, sound, hit-stop.
  - **`combat.style = directional`** (owner decision 6): Mount & Blade **directional swings** as a player option alongside `simple` (Barony/Minecraft immediacy). In scope by M9; weapon families, stances and timings are shared, only input mapping and the attack-direction layer differ.
  - Body zones (head, torso, limbs) are kept as a simple multiplier.
- **Six weapon families**, each with its own verbs:

  | Family | Verb | Physics tie-in |
  |---|---|---|
  | Blades | chain cuts, parry | cut rope, cloth, vines (low-hardness voxels) |
  | Heavy (axe, maul) | committed swings, stagger | break doors, crates and brittle stone (`hardness`, `shatter_into`); fell trees |
  | Polearms | reach, brace vs charge | hold chokepoints |
  | Short (dagger) | backstab, finish | pickpocket, silent kill |
  | Ranged (bow, crossbow, sling, thrown) | aim, arc | fire arrows ignite fuel; bolts pin to wood |
  | Unarmed/shield | shove, bash, grapple | shove into fire, water or off ledges |

- **Fighting styles are stance × family × perk**, not a skill tree. The three stances (Guard, Flow, Press) change stamina cost, the block window and which follow-ups chain. **NPCs choose stances by personality** (Bold → Press, Timid → Guard), so fights against different people feel different without bespoke AI.
- **Armour is MatterSim material data.** Iron conducts lightning and heats near fire; leather soaks and gets heavy. One material table serves both the world and gear.
- **Destruction scope:**
  - *Yes:* doors, crates, furniture, timber walls, thin stone, ice, vegetation, anything that burns.
  - *Slow, with picks:* digging.
  - *No:* sword-tunnelling past dungeons.
  - *Deferred:* structural collapse.
- **Prerequisite: the Character Rig milestone** (section 6, M2). It covers rigid voxel parts on a `Skeleton3D` or pivots (from `character_kit`'s `_limb`), procedural walk and run, attack keyframes, hit and stagger reactions, death ragdoll-lite, and sit/sleep/work poses reusing `voxel_npc`'s action vocabulary (wipe, drink, dice, strum, talk, sleep).

**Death and failure (default):** you are not permadead. You wake up robbed, in debt to a healer, or captured, which is itself a situation. Permadeath is a toggle.

**Knobs.** `combat.style` (simple / directional), `combat.directional_assist`, `combat.difficulty`, `combat.friendly_fire`, `content.gore` (off / low / full; the one gore knob, also read by combat for gibs), `combat.permadeath`, `combat.defeat_outcomes`, `combat.destruction`.

### 4.7 Magic (systemic, built on MatterSim)

**Purpose for fun.** Players discover combinations themselves: Tide then Storm electrocutes a soaked group. Freeze the river, cross it, then thaw it under your pursuers. Rot the prison bars.

**Core model.** **Spell = Form × Substance (+ later Modifiers)**. It compiles into **effect ops** that MatterSim already supports (`add_heat`, `paint`, `paint_box`, `discharge`, `sample`, `probe`, plus the `sanctity` field). The magic system is a composer and a cost model, not new physics.

**Forms:**
- v1: touch, bolt, cone.
- Later: wave, rune (a trap), aura, ward, summon (a material body with a `lifetime`).

**Substances:**
- v1 (5 physical):
  - Flame: heat and ignition.
  - Frost: negative heat, freezing water into ice bridges and seals.
  - Storm: `discharge` arcs along `electric` and soaked targets.
  - Tide: paints water; extinguishes fire, soaks targets, floods.
  - Stone: walls and stairs with `lifetime` decay.
- Then Rot (corrosive) and Sanctity (consecrates ground; undead avoid it).
- **Mind** (calm, fear, charm, acting on opinion) comes last.

**Schools are skills:** Pyre, Rime, Tempest, Earthcraft, Litany. They give a 3 × 5 grid at v1, already 15 spells with emergent combos.

**Cost:**
- a Will pool, with optional reagents that multiply effect;
- the cost of radius grows quickly (cubic);
- overcasting backlashes the substance onto you.

**Guardrails:**
- a hard cap on cells touched per cast;
- a MatterSim focus radius and a brick budget per frame;
- towns are generated with stone and plaster firebreaks;
- **NPC spell use is gated by personality and law.** A Calm, Kind hedge-witch doesn't torch the market; a Cruel bandit mage might. This prevents "everything is burning".

**Attribution.**
- MatterSim stamps a `cause` byte per cell. A **cause table** maps each slot to `(actor_id, act_id, time)`, and slots are recycled because the byte allows only 256 live sources.
- When a cell event matters (a burned building, a death), the Bubble resolves the cause and emits a `Deed` if a witness saw it, or later if it is traced.
- This is P1's backbone.

**Spellmaking:** a Daggerfall-style glyph composer. Forms and Substances are learned from tutors, tomes and shrines, all of them quest rewards. Spell names are generated from the theme grammar.

**Knobs.** `magic.prevalence` (none, rare, common, everywhere), `magic.npc_casters`, `magic.fire_spread_in_towns`, `magic.backlash`, `magic.schools` (toggle each), `magic.legality` (per culture default).

### 4.8 Quests and consequences

**Purpose for fun.** Problems that matter to someone, more than one way to solve them, and a visible clock.

**Core model (merged, decided).** There is one **Situation** type. It replaces both "tensions" and "situations".

```
Situation { kind, wanting_actors[], subjects[], place, urgency, clock, stakes, causes[] }
kinds (v1, 12): shortage, feud, threat(lair→settlement), debt, missing_person, succession,
  plot_forming, caravan_missing, ambition_blocked, heresy, siege, lost_item
```

- Chronicle emits Situations as a by-product of its systems. A **detector** also scans for predicates on demand when the player enters a region.
- **QuestInstance** = Situation + giver + **goal predicate** (a desired change in world state, e.g. `lair_7.threat < 0.2`) + suggested approaches + stakes per approach (reputation changes per faction, pay) + an optional twist.
- **Resolution is by predicate**, so any method counts: kill the leader, bribe them, relocate them, expose them to the garrison, recruit them into your band. If someone else solves it, the quest becomes **moot** and you hear about it through rumour.
- **The clock must be visible:** rumours grow worse, deadlines are posted, and the giver gets more desperate in dialogue.
- **Beat templates (≈30, hand-written):**
  - the giver lies (Greedy/Deceitful);
  - the target is sympathetic (the bandits are deserters with families);
  - a third party wants the opposite;
  - the item is cursed;
  - the reward is a trap;
  - the missing person doesn't want to be found.

  Generation picks a template and fills it from world state, so quests read as stories, not chores. Complications are themselves Situations, so quests chain naturally.
- **Daggerfall-style job sources** as well: guild contracts, temple duties and noble commissions, which are still Situation-backed.
- **Situation density director.** If no active Situation lies within about 10 minutes of travel from the player, the director nudges the sim deterministically: it advances an injector, routes a caravan or monster party nearby, or ripens a nearby ambition. This is the per-hour counterpart of the per-world dynamism meter, and it is how we avoid empty wilderness.

**Knobs.** `quests.density`, `quests.moot_enabled`, `quests.clock_speed`, `quests.twist_rate`, `quests.director_strength`, `quests.journal_hints` (full, light, none).

### 4.9 Player progression, reputation, property, companions

**Purpose for fun.** Daggerfall's medium loop (rank up, buy a house, get a horse) and Bannerlord's long loop (renown, vassalage, a title), at personal scale.

**Progression.**
- **Use-based skills** (~18): 6 weapon families, 5 magic schools, athletics, stealth, speech, trade, craft, lore and riding.
- **5 slow attributes:** Might, Grace, Wits, Presence, Vigor.
- There are no classes. Starting backgrounds are skill and kit bundles: Sellsword, Hedge-witch, Pilgrim, Smuggler, Nobody, plus backgrounds generated from the world state.
- **Perks only at 25/50/75/100**, and each perk changes a verb. "Parry-riposte opens a kick" is a perk; "+3%" is not.

**Body morphology.** Deeds change your body through the same `character_kit` path NPCs use:
- fire casting soot-stains your hands;
- piety gives a faint glow (the palette `glow` flag);
- fighting adds scars and bulk.

v1 is palette tinting only.

**Reputation** is a three-level ledger: personal opinion, local fame and infamy (kept separately, Fable style), and faction standing and rank. Deeds propagate from witnesses to rumour to local to faction. Personality weights the judgement: a pious priest hates your necromancy, a greedy fence admires your theft.

**Factions and rank.** Rank gates **verbs**:
- guild rank 3: contracts on members;
- knight: hold a manor;
- captain: recruit a band;
- council seat: vote and lobby on policies.

At the top you can lead a guild, a mercenary company or a holding, and later found or usurp a realm by issuing **directives** that bias the AI.

**Property** is bought, inherited, won or seized. It is a real cottage_builder house with a stash, a light staff/tax sim and income, and it can be targeted by rivals. MatterSim makes "they burned my house" literal.

**Companions.**
- Any NPC can join if their opinion of you is high and their personality fits.
- Their approval of your deeds is computed from their traits.
- They can leave, betray you, marry or die permanently.
- At most 4 travel with you.
- A war band of up to about 20 is unlocked by rank and takes 3 orders: hold, follow, charge.

**Items and inventory (a gap the drafts missed; owned here).**
- Weight-based inventory and equipment slots.
- Items are `{base type, material (MatterSim), quality, maker, history}`.
- **Unique artifacts carry history from the event log**: "the sword that killed King Aldo in 212".
- Loot tables come from dungeon occupants and their factions.
- Crafting is light in v1: repair, a few smithing and alchemy recipes that use goods.
- Enchanting is the spell composer applied to items, deferred to after spellmaking.

**Travel (owned here).**
- Walk, ride (mounts with a simple rig), or fast travel along the road graph with time compression.
- Encounters roll from real World-tier Parties near your path: the caravan you meet *is* that caravan.
- On arrival you get a "news since you left" digest.

**Dialogue (a gap the drafts missed; core, starts in M2).**
- Topic menus in the Daggerfall manner: rumours, people, places, work, your deeds, local prices.
- Attitude verbs: charm, threaten, bribe, lie, each skill-checked and judged by personality.
- Responses are assembled from a theme-scoped **text grammar** (Tracery-like) coloured by traits, quirks, mood and memory of you.
- Barks for ambient life.

Narration is half the fun budget: an emergent world nobody can read is just noise.

**Knobs.** `player.skill_rate`, `player.perk_pace`, `player.morphology`, `player.companion_cap`, `player.companion_death`, `player.needs` (off / wet-and-cold only / full), `player.crime_witnesses`, `player.property_upkeep`.

### 4.10 Enemies and monster ecology (a gap; owned here)

**Purpose for fun.** "All its enemies" should be as dynamic as its people, and distinct because of physics, not stat blocks.

**Core model.**
- A data-defined **bestiary**: body plan from voxel part kits (the skeleton, rat, bat, spider and goblin-priest builders prove the path), material affinities, behaviour template, diet and habitat.
- **Lairs** are World-tier entities that grow, breed and raid as Parties. They migrate under pressure (injectors, deforestation, war) and produce `threat` Situations.
- Dungeon occupants run a faction schedule: guards, sleepers, foragers.
- **Monsters use MatterSim:**
  - fire-breathers ignite fuel;
  - oozes corrode metal (armour `resist` matters);
  - ice-wights freeze water;
  - undead are repelled by sanctity;
  - storm-eels make wet ground deadly.
- Intelligent monsters (goblins, cultists) are factions with their own culture, architecture style and the same politics as everyone else.

**Knobs.** `monsters.pressure`, `monsters.species_set`, `monsters.lair_growth`, `monsters.raid_rate`, `monsters.undead`.

### 4.11 Content generation (buildings, interiors, dungeons, biomes, NPC looks)

**Purpose for fun.** Places that look hand-made, never repeat within reach, and show their own history.

**Plans** are pure, serialisable data. Voxels are produced from them.

```
BuildingPlan { type, footprint(bay-snapped), storeys, culture, seed, owner, wealth, age,
               condition, history[] (built, extended, damaged{fire|siege|neglect}, repaired),
               facade[[bay tokens]], rooms(graph), extensions[] }
DungeonPlan  { origin_story (mine|crypt|sewer|cave|ruin_keep|cult_den), era_layers[≤2],
               mission_graph, set_pieces[1..3], occupants(faction), loot, hazards }
NpcLook      { body, head parts, skin/hair ramps, garments, tool, wear, wealth tier }   // from Person
Culture      { proportions (bay 14–20, plate 36–50, pitch, eave), motifs (brace, gable, arch, window),
               colours (tint within ramps), layout (organic|grid|radial), dress, values→content }
```

**Buildings: frame-first shape grammar** generalised from `cottage_builder`:
1. massing (main block plus wings, jetty, tower or lean-to, snapped to the bay grid);
2. room graph (bay-aligned BSP with adjacency rules);
3. facade solve (doors toward the street, windows where rooms need light, braces near corners, chimneys over hearths, weighted by culture, with wealth unlocking oriel, painted and carved bays);
4. roof by culture motif and wealth (thatch → shingle → slate);
5. interior dressing through kit recipes per room type, weighted by the owner's wealth and traits (a collector's shelf of bones);
6. an ageing and damage pass (moss on north faces from wetness, sagging ridge, patched plaster, boarded windows, char and missing thatch, siege holes plus a rubble kit).

**Settlements grow from history.**
- The founding reason places the first buildings: a ford, crossroads, mine, shrine or harbour.
- Chronicle's ordered build intents place roads (A* on slope), lots off the frontage, the market at the busiest junction, the chapel on high ground, and walls when threat crosses a threshold, with later rings outside earlier ones.
- Ruins are kept and built over.
- You can read the past in the town: an old thatched core, the stone quarter from the boom, the burnt district from the siege.

**Dungeons: graph first, then geometry.**
1. A mission graph (start → keys, locks, loops, set piece → goal) built from the origin story, the current occupants and the quest that sent you.
2. **Era layering**: a crypt by culture A, broken into by culture B's mine, now a goblin den. Each layer is dressed in its own style.
3. Room boxes placed on the `BAY=32` grid by a relaxation pass; L-shaped tunnels built with the reference operations (carve, dress, tunnel_frame, pillar, stalactites, shaft, cave-in, crawl).
4. 1–3 hero set pieces (the reference chapel, inn, prison, shop and undercroft as vignette templates with sockets).
5. A liveliness pass that writes the `anchors` dict for torches, drips, roosts, webs, rats and skeletons, so the existing critters, light pools, drips and audio plug straight in.

WFC is used only for local cave detail, never for global layout.

**NPC assembler.** `character_kit` plus the five people builders merge into one `NpcAssembler`:
- parts jittered ±1–2 voxels within Barony proportions;
- combinatorial heads;
- clothing layers by culture, wealth, job and wear;
- **colours come only from curated ramps, never random RGB**, with at most about 6 palette groups per figure;
- a uniqueness hash with re-rolls within a settlement.

**Streaming fit.**
- Prefabs are generated **once per building**, not per chunk, when a site comes within about 300 m.
- They are cached on disk keyed by `(seed, site, building, archetype_version, condition_bucket)`.
- Buildings are capped at about 64 m.

**Knobs.** `content.variety` (a master slider for jitter ranges), `content.ruin_frequency`, `content.age_bias`, `content.clutter`, `content.storeys_max`, `dungeon.depth`, `dungeon.loop_ratio`, `dungeon.set_pieces`, `dungeon.era_layers`, `culture.count`, `culture.style_spread`.

### 4.12 Themes (fantasy first; how others slot in)

A **theme pack** = data + a small code module:

```
themes/fantasy/  theme.json, materials/*.json (palette ramps + MatterSim props), biomes/, cultures/,
                 goods/, recipes/, building_types/, room_types/, bestiary/, spells/, policies/,
                 laws/, institutions/, injectors/, grammars/*.txt, npc_parts/, builders/ (GDScript ops)
```

Planners and simulation work only with **role tokens** (`timber`, `entrance`, `light_bay`, `food`, `military`, `Substance.heat`). A theme's code module adds only operations that are new to its medium, registered through a fixed interface. It never patches core code.

- **Steampunk** (later):
  - materials: riveted iron, brass, coal smoke;
  - Storm becomes galvanics through `electric` devices, and Flame becomes boilers;
  - rifles are the Ranged family with a reload FSM;
  - factories are multi-recipe buildings, rail is a route type, unions are a faction kind;
  - an optional tech ladder system;
  - new operations: `pipe_run`, `rivet_plate`, `industrial_chimney`.
- **Prehistoric:**
  - no money (barter on the same price formula, with food as currency);
  - clans and chiefdoms;
  - taboos instead of policies;
  - shamanism (Sanctity plus Mind) as the only school;
  - high migration;
  - new operations: `hide_tent`, `post_ring`, `cave_paint`.
- **Sci-fi:**
  - provinces become systems and caravans become freighters;
  - plasma = heat, EMP = discharge, nanite = corrosive;
  - new operations: `panel_hull`, `emissive_strip`.

**The gate:** one milestone (M10) ships a deliberately tiny second pack (prehistoric reskin plus one new op) **after fantasy is fun**. If it needs a core change, the abstraction was wrong. Real second-theme mechanics are explicitly deferred.

### 4.13 Structures and settlement typology

Full design: `docs/STRUCTURES.md`; data: `data/structures/**`, theme names in `data/themes/fantasy/structures/`.

- **129 structure types** in 9 groups (rural, urban and civic, commerce, craft, religious, seats of power, defence, infrastructure, dark), each with a footprint, storeys, a room program, sim facts, a business function and player verbs. Kingdoms, castles, palaces, keeps, manors, guildhalls, markets, mills, temples per faith, taverns and almshouses are all types.
- **Variation matrix.** One precedence rule combines biome (climate adaptation, defence, seat form, excluded and boosted types, signature types), culture (CULTURES archetypes re-skin roles), faction and government (seat type: theocracy → temple-citadel, khanate → great camp), religion (temple form per faith structure), era, wealth and history marks. **Lint S7:** every biome shipped by a milestone has at least 2 signature types rolled out by that milestone.
- **Rural vs urban.** Settlement kind and tier pick the layout (scattered farms, a street village, a walled town with districts, a capital with a palace quarter), the wall by tier and threat, and the type mix.
- **Businesses and community buildings are functional places:** staff by role, an NPC recipe in the 8 basic goods (quantity only), hours, and player verbs from a closed vocabulary with a `since` milestone.
- **Rollout:** M3 5 types, **M4 13 types as a lite grammar with 12 new builder ops**, M5 15, M7 16, M8 42, M9 2, M12 36. About 170 new builder ops in all.

### 4.14 Crafting: forging, cooking and alchemy, derived from materials

Full design: `docs/CRAFTING.md`; data: `data/crafting/**`. This is P8 applied.

- **Player depth.** Item stats are derived from MatterSim material properties, the heat source (wood, charcoal, coal, peat, dung, a volcanic vent, a solar lens, an ember core, dragonfire, a spell, holy or profane fire), the station, the quench and the temper. Cooking derives buffs and spoilage from ingredients and heat; alchemy from essences. Three complexity modes (`simple` default, per player).
- **NPC abstraction.** Each settlement has one cached **CraftProfile** per product class from its biome fuel, culture, resources and smithy tier. Shops, loot and NPC kit read it, so a fen blade and an ashlands blade look and behave differently.
- **Bounded exit.** One item model: stacks for goods, ~40-byte records in a per-player ledger, and promotion to a Chronicle Item only when the item matters to someone else, capped per player and per settlement.
- **One owner.** CRAFTING owns stations, heat sources and quench media; STRUCTURES buildings only name station ids and supply tier, fuel on hand and the trough.
- **Rollout:** M5 profiles and loot; M7 player forging and cooking (simple); M9 alchemy, exotic heat and deep modes; M13 commissions, enchanting, mount gear and other crafts.

### 4.15 Gap register

`docs/GAPS.md` lists 78 gaps (player digging and building, livelihoods, mounts and boats, crime and justice, home and family, audio, UI, accessibility, saves, performance, modding and more), each with a priority, a sketch, its stream and knob, and a milestone. Owner decision 9 schedules all of them; §6 below carries the placement.

---

## 5. New Game flow and the config schema

### 5.1 Flow

1. **Theme**: only "Fantasy: Realm" at first.
2. **Preset**: six cards with a one-line description and a thumbnail map.
3. **Customise**:
   - **Basic** tab with 8 sliders: world size, settlement density, realm structure (many small ↔ one empire), magic prevalence, monster pressure, history length, chaos (dynamism), difficulty.
   - **Advanced** tab generated from the schema, grouped by system, including all feature toggles.
   - A live **"world forecast"** shows warnings from validation (5.4).
4. **Generate**: worldgen runs, then the epoch runs while a progress bar shows headline events.
5. **Start mode**:
   - **Immerse now**: jump in at the end of the epoch.
   - **Watch & jump**: watch mode at chosen speed; jump in at any time.
6. **Character**: pick a generated background (from the current state), a preset background or full custom. You are written into the world's actor graph.

### 5.2 Presets

| Setting | **The Old Empire** (default) | **Shattered Provinces** | **Free Cities** | **Frontier Colonies** | **Daggerfall Classic** | **Dark Age** |
|---|---|---|---|---|---|---|
| Pitch | one vast realm; will it hold? | a dozen feuding lords | rich trade city-states, guild intrigue | independent settlements carving out the wild | big map, many dungeons, dense jobs | sparse, monsters ascendant |
| world.size | medium | medium | small | medium | large | medium |
| settlement_density | 1.0 | 1.2 | 0.6 (larger towns) | 0.7 (hamlets) | 1.0 | 0.5 |
| realm_count | 1 (+2 small) | 10–14 | 4–6 city-states | 0 at start (colonies form factions) | 3–5 | 2–4 weak |
| max_realm_share | 0.85 | 0.25 | 0.3 | n/a | 0.45 | 0.4 |
| admin_capacity_mult | 0.6 (mutiny ~yr 60–120) | 1.0 | 1.2 | 0.8 | 1.0 | 0.7 |
| plot_rate | high | high | medium (guild plots) | low | medium | medium |
| war_frequency | low then high | high | medium (trade wars) | low | medium | medium |
| economy.volatility | medium | medium | high | medium | medium | high |
| monsters.pressure | low | medium | low | high | medium | very high |
| magic.prevalence | common | common | common (mage guilds) | rare | common | rare, feared |
| dungeon_density | 1.0 | 1.0 | 0.6 | 1.2 | 2.0 | 1.5 |
| quests.density | 1.0 | 1.2 | 1.2 | 1.0 | 1.5 | 1.0 |
| epoch_years | 100 | 80 | 120 | 40 | 100 | 150 |
| dynamism | medium | high | medium | medium | medium | high |

There is also **Custom**, which starts from the current selection.

### 5.3 Schema and the "everything RNG is configurable" principle

Every tunable is declared exactly once:

```json
{ "key":"politics.max_realm_share", "type":"float", "range":[0.1,1.0], "default":0.4,
  "tier":"basic|advanced|hidden", "group":"Politics", "affects":["mutiny_pressure"],
  "theme_scoped":false, "supported_range":[0.15,0.9], "doc":"Largest share of settlements..." }
```

- Every generator and system reads distribution parameters through `Knobs.get(key)` and draws randomness through `rng.stream(purpose)`.
- A CI lint fails on raw `randf()`/`randi()` in sim, worldgen and content code.
- Presets are sparse override dictionaries.
- The setup UI, save headers and the chronicle's "world settings" page are all **generated from the schema**, so a new knob costs no UI work.
- Each knob must change something visible, either in a contact sheet or in a 50-year soak test, or it is demoted to hidden.

**Honest scope (decided).** "Everything configurable" means **everything is in the schema**. Basic and preset knobs (about 30) have a tested supported range and are fuzzed in CI. Advanced knobs are best effort, and values outside `supported_range` show an "experimental" badge.

**Knob groups (abbreviated; full list lives in `data/config/schema.json`, documented in `docs/CONFIG_SCHEMA.md`):**
- **World:** size, sea level, mountainousness, rivers, climate, biome mix, resources, wilderness share.
- **Settlements:** density, size distribution, max tier, growth rate, ruin frequency.
- **People:** notable density, trait spread, quirk count, rumour speed, name styles, cultures count, culture style spread.
- **Economy:** goods set, volatility, caravan density, road decay.
- **Politics:** realm count, max share, admin capacity, plot rate, war frequency, succession laws, government mix, independents, guilds, cults, bandits.
- **History:** epoch years, dynamism, injector rate, each injector on/off.
- **Monsters:** pressure, species set, lair growth, raids, undead.
- **Magic:** prevalence, schools, NPC casters, fire spread, legality, backlash.
- **Quests:** density, moot, clock speed, twist rate, director strength, hints.
- **Player:** difficulty, permadeath, needs, skill rate, companion cap/death, crime witnesses, morphology, directional combat, gore.
- **Content:** variety, clutter, age bias, storeys, dungeon depth, loops, set pieces, era layers.
- **Time:** day length (time scale), travel compression, season length.
- **Systems (toggles):** magic, religion, plague, monsters, migration, plots, succession crises, dynamic roads, rumour delay, naval (later).

**Feature toggles are whole systems.** Rule: every system must run correctly with its neighbours switched off. A toggle-matrix CI job runs random subsets × 3 seeds × 50 years and checks for no crash, no NaN, and dynamism within range.

### 5.4 Validation: keeping worlds fun

1. **Static rules:** incompatible combinations get a warning or auto-adjustment. For example, one realm at 100% share with admin capacity 2.0 means nothing ever happens, so the UI suggests lowering capacity.
2. **Forecast run:** after Customise, a 20-year headless preview on a sub-sampled world, in a few seconds. It reports predicted dynamism, starvation risk and the number of factions, and flags "stagnant" or "collapse" outcomes.
3. **Soak health metrics in CI** (20 seeds × each preset × 200 years). The assertions are tied to what players perceive: living factions, border changes per century, wars per century, starvation rate, price bounds, Situations per region per game-month.
4. **Runtime guards:** the dynamism meter raises the injector rate when a world stagnates; the situation density director handles the player's vicinity; admin capacity limits snowballing.

---

## 6. Milestone roadmap

Owner review is the bottleneck, so we plan for at most **one milestone demo every ~2 weeks**, with parallel agent tracks underneath. Every feel-bearing milestone ships with a **10-minute owner playtest script** of specific questions, and the answers are recorded as gates in the design-rigor ledger. Every milestone review answers one question: *"What story did the owner tell about this session?"* If there isn't one, the next milestone goes to surfacing (dialogue, rumours, narration), not new systems.

**Realistic time to M4, the first full proof of the premise: about 4–5 months.** Anything promising the full vision sooner is not credible.

### M0: Contracts and spikes (1–2 weeks)
- Finish the remaining MatterSim and pixel-parity work.
- Write **`SIM_CONTRACT.md`**: tier names, cadences, ID scheme, promotion rule, the trait list, fixed-point types, the Deed boundary, and cause-table recycling.
- Write the config-schema format and a style-rules document for content.
- **Perf spikes on this PC:**
  - (a) `build_chunks` per 64³ section plus sky bake with neighbour occupancy;
  - (b) `CottageBuilder` time for one house;
  - (c) a 10-second scripted MatterSim fire, flood and shock in the region slice with 20 dummy actors;
  - (d) a Chronicle prototype doing 100 years of 40 settlements.
- **Exit:** numbers recorded.
  - If section p95 is over 15 ms, the streaming design changes (bigger bricks, or sky only on change).
  - If a cottage takes seconds, porting the rasteriser to C++ is pulled into M3.
- **Deferred:** everything else.

### M1: Two parallel tracks (3–4 weeks)
- **Track S, "Chronicle core + watch":**
  - a C++ library plus `chronicle_cli`;
  - entity tables, counter RNG, two-phase ticks, the event log with causes, snapshot save and load, per-decade hash goldens;
  - World tier with provinces, settlements on grain/timber/ore, realms with legitimacy, cohesion and admin capacity, war, annexation and mutiny;
  - a crude Godot 2D map viewer with borders, ticker and speed.
  - **Demo:** The Old Empire fractures differently on 3 seeds, and a one-trait nudge at year 1 produces a measurably different year 100 (divergence test in CI).
- **Track V, "Sparse world, same pixels":**
  - `VoxelWorld` (32³ bricks: uniform, paletted or dense; 16-bit global IDs; 64³ sections with a 66³ padded mesher copy; sparse sky occupancy);
  - load the existing region (768 × 704) into it and match the reference captures;
  - meanwhile, Content M0 "lift without change": `CottageBuilder(BuildingPlan)`, `VillagerBuilder(NpcLook)`, the dungeon regions as `DungeonPlan`, all with golden parity.
- **Exit:** goldens green; chunk-invariance test (a section generated alone, in 3 × 3, or in random load order is byte- and mesh-identical); parity captures within floor. The old `VoxelVolume` path stays as the parity oracle permanently.

### M2: "One Evening at the Inn" (3–4 weeks), the first owner-playable
Runs in the existing dense dungeon or region volume, so no streaming is needed.
- **Character rig:** procedural voxel limbs, walk and run, attack poses, hit, stagger, death, and the existing seated actions.
- **Player:** the walker from `dungeon.gd` extended to first and third person.
- **Combat:** Blades and Heavy families, light/heavy/block/dodge/shove, stances.
- **Magic:** Flame, Tide and Storm bolts and touch on MatterSim, with cause attribution.
- **NPCs:** 6 with traits, quirks, memory, **topic dialogue** with the text grammar, and barks.
- **World state:** a hand-seeded stub.
- **Crime chain:** crime → witness → rumour → guard response.
- **Gates (owner playtest):**
  - tells two NPCs apart within 30 s;
  - soak then shock works with no special-case code;
  - burning a door opens a route;
  - one deed changes what an NPC says the next day;
  - "is swinging and burning fun?" (2–3 iterations budgeted).
- **Deferred:** directional swings, the other 4 families, the spell composer.

### M3: Streaming + a generated hamlet (4 weeks)
- `TerrainFn` from a small map, a threaded streaming ring, one 1/4 m LOD ring, a heightfield beyond it plus fog.
- Prefab cache.
- Cottage grammar with a 24-cottage contact sheet; NPC assembler with a 48-villager sheet.
- One hamlet stamped from a Chronicle `SiteDescriptor` with a building history (founding → boom → fire → rebuild), plus voxel nav (single layer, explicit stair and ladder links).
- **Exit:**
  - walk 2 km with no hitches (section gen p95 < 15 ms/worker, upload < 4 ms/frame);
  - seam test;
  - the owner rates the contact sheets "all distinct, all on-style";
  - two hamlets from the same seed with different histories read differently.

### M4: "The Living Valley" / "The Village Remembers" (5–6 weeks), the real proof
- A 2 × 2 km world with 3–5 hamlets plus 1 small generated dungeon (operations-only plus one hero room) and roads.
- Structures M4 lite: 13 types (granary, mill, smithy, market cross, general store, tavern with rooms, chapel, sacred grove, charcoal camp, sawmill, fishery, mine head, bridge) from 12 new ops; each of the 6 biomes shows at least 2 signature types (STRUCTURES §10).
- Player surfaces from GAPS: NPC schedules on room slots, rest and rented rooms, swimming, fines, day labour, a local map and journal (per player), first saves, one market with shops, material sfx and bark voices, `wet_cold` needs.
- Chronicle with about 300 notables plus cohorts, 8 goods, local prices and price boards, caravans as Parties you can meet, escort or raid, and one rivalry that can escalate to raids.
- Jump in at year N; residents are materialised with schedules.
- Situations → the first 6 quest kinds with beat templates, including one that can go moot with a visible clock.
- Chronicle book in the inn; save and load with deltas.
- **Proof:** do one deed (kill the bandit captain, deliver grain during a famine, or burn the granary). Within 1–3 sessions, see the consequence in prices, dialogue, the map and the voxels. In the dev view, fast-forward against a control run and open the Worldline.
- **This milestone judges the whole premise.** If it is not compelling, we fix surfacing and loops before adding breadth.

### M5: Quests, dungeons and monsters (4 weeks)
- All 12 Situation kinds and about 30 beat templates.
- The situation density director.
- Mission-graph dungeons with 2-layer eras and 2 hero templates.
- Bestiary v1 (6 species including one MatterSim-exploiting monster), lairs as growing, raiding Parties.
- Loot tables; items with history: CRAFTING CraftProfiles, the item model and its per-player ledger.
- From GAPS: digging, mining and hunting, foraging, ladders and rope, full stealth, locks, pickpocketing, traps, puzzles.
- Structures: 15 types (dungeon entrances, dark places, lairs, watchtowers, palisades, the lock-up and churchyard).
- **Exit:** a 12-dungeon contact sheet, a reachability lint, an owner play-through of 3 generated quests with different resolutions.

### M6: New Game flow (3 weeks)
- Schema-generated UI, 6 presets, forecast validation, the toggle-matrix and fuzz CI.
- Watch mode polished: event cards with voxel postcards, jump-in spawn picker with generated backgrounds.
- Notables v2: ambitions, 2 succession laws, plots, policies with surfaces.
- **Exit:** the owner builds 3 worlds from different presets and each tells a recognisably different story within 30 minutes of watching.

### M7: Progression, factions and companions (4 weeks)
- Use-based skills and perks for all 6 weapon families.
- Reputation ledger, faction rank verbs, council votes.
- Property (buy or inherit a generated house).
- Companions with approval (party of 4).
- Inventory and equipment UI, journal, map.
- Player forging and cooking in `simple` mode (owner playtests the hammer timing); trials, disguise, crime organisations and the fence.
- Structures: 16 types (seats, civic buildings, temples, the bakery).

### M8: Scale and travel (4 weeks)
- A medium 4 × 4 km world with about 40 settlements.
- Town silhouettes at distance, mounts, fast travel with encounters and "news on arrival".
- Region-tier schedules at scale, instanced battles around the player with a war band of 3 orders.
- Biomes to ≥ 12 (owner decision 7; ≥ 3 at M3 and ≥ 6 at M4).
- Structures: 42 types (the city core, walls and gatehouses, castle and palace, cathedral and monastery, inns, counting house); banking, siege and wall integrity, ferries, market days.
- **Exit:** perf budgets hold; the owner rides from a city to a distant visible castle.

### M9: Magic and combat depth (3–4 weeks)
- Spell composer with all 5 schools plus Rot and Sanctity, more forms (rune, ward, wave).
- Armour as materials, NPC casters gated by law and personality.
- Morphology from deeds.
- The directional combat style (`combat.style = directional`), required by owner decision 6.
- Crafting depth: alchemy, the exotic heat sources and forges, `standard` and `deep` modes. Structures: academy, alchemist.

### M10: Second-theme gate (2 weeks)
A tiny prehistoric pack (reskin, barter currency, 3 building types, 1 new operation) runs on unchanged core and planners.

### M11: Livelihoods and Home (~5 weeks)
Plan-based building, fishing, farming, `player.needs = full`, the rowboat, disease, furnishing and running a business, the heir, courtship and family, pets, gambling and performing (GAPS §5).

### M12: Structures breadth (~6 weeks)
The 36 remaining structure types (theatre, arena, library, aqueduct, shipyard, glassworks, citadels, temple-citadels, columbaria…), fields and boundaries (LandPlan), staged construction, signage, monster-tribe architecture, mobile settlements, interiors above 2 storeys.

### M13: Depth breadth (~8 weeks)
Mounted combat and mount gear, sailing and naval combat, free voxel building, modding, lord play, standing for election, NPC commissions, enchanting, the reserved crafts (weaving, dyeing, pottery, glass, carpentry, tanning).

### M14: Ship quality (~4 weeks)
Adaptive music, full accessibility, gamepad, localisation string tables (if shipping), min-spec sign-off, credits screen, photo mode.

**Cost.** M11–M14 and the gaps slotted into M2–M9 add about 20–24 agent-months beyond the M0–M10 plan (GAPS §5); one milestone demo every ~2 weeks still holds because content agents run in parallel.

**After M14, in rough order:** religion as doctrines and generated myths, Mind magic, 300-year epochs with keyframe scrub, culture drift, the steampunk theme with real mechanics, deeper vassalage, co-op play (the code is ready by decision 10).

---

## 7. Risks, mitigations, cuts

### 7.1 Risks (ranked)

1. **Emergent ≠ noticed.** Dwarf Fortress and Kenshi prove that a rich simulation can be illegible.
   - *Mitigation:* narration and surfacing (dialogue topics, rumours, proclamations, books, the Worldline, event cards) start in M2 and get half the "fun budget".
   - Each simulation variable needs a named surface (P3 review checklist).
2. **Streaming at 1/16 m:** draw calls, mesh memory, generation hitches.
   - *Mitigation:* the M0 spikes, prefab caching, uploads capped per frame, larger sections at LOD, MultiMesh flora.
   - *Fallback:* cap the full-resolution radius at 32 m and lean on fog (Daggerfall had fog).
3. **Melee feel cannot be tuned by agents.**
   - *Mitigation:* timings in data, a debug overlay, owner playtest scripts, and 2–3 iterations budgeted per feel milestone.
   - Start simple (tap, hold, block) before directional swings.
4. **Stagnant or explosive worlds.**
   - *Mitigation:* soak metrics from M1, pressure injectors, admin-capacity overextension, the dynamism meter, the situation director, and forecast validation in the UI.
5. **Systemic chaos becoming unfun** (towns burning hourly, quests going moot before you arrive).
   - *Mitigation:* firebreak generation, NPC spell gating, quest clocks tuned to travel time, visible clocks, the chaos knob, news on arrival.
6. **Hand-authored interiors don't generalise.**
   - *Mitigation:* vignette prefabs first, then extract one room kit at a time.
7. **Bubble consistency and the promotion/demotion handoff** become a bug factory.
   - *Mitigation:* one serializer, round-trip tests, schedules that explain absences.
8. **Determinism leaks:** a stray float or an unordered-map iteration.
   - *Mitigation:* fixed-point types, sorted-iteration helpers, the 1-vs-6-thread hash test nightly.
9. **MatterSim cost in combat**, and its gameplay use is unproven.
   - *Mitigation:* the M0 spike, per-cast cell caps, a focus radius, a brick budget.
10. **Agent drift and inconsistent style.**
    - *Mitigation:* `SIM_CONTRACT.md`, the content style-rules doc, lint on captures, owner contact sheets, and the design-rigor ledger (every issue found becomes a gate).
11. **Save migration across changing generators.**
    - *Mitigation:* versioned per-system chunks; archetype versions drop stale deltas inside changed footprints instead of misapplying them; intent-level deltas where possible.
12. **UI and audio volume.**
    - *Mitigation:* UI generated from the schema where possible, a minimal consistent UI kit, and reuse of the existing sfx.
    - Audio variety is a known gap. Procedural ambience and one sfx asset pass are planned after M8.

### 7.2 Contradictions resolved (summary)

| Conflict | Decision | Why |
|---|---|---|
| Tier names and cadences (4 versions) | World/Region/Bubble/Focus; cadences in 3.2 and 4.2; fixed in `SIM_CONTRACT.md` | prevents incompatible agent builds |
| Trait axes (3 sets; float vs i8) | Bold, Kind, Honest, Greedy, Pious, Ambitious, Loyal, Hot as i8; curiosity and vanity as quirks | visible behaviour; deterministic |
| Actor ownership | C++ canonical Person; GDScript Actor is a view | determinism; one source of truth |
| Rumours vs memories | one Fact model | one information path |
| Tensions vs situations | one Situation type | same idea twice |
| Planner randomness in GDScript | plans carry their own seed from Chronicle | builder speed can't affect determinism |
| Palette 8-bit vs 16-bit | 16-bit global plus 8-bit per-section local palette, in M1 | retrofitting later would re-bless every golden |
| History export | ordered building history in `SiteDescriptor` | content replays it; ruins appear naturally |
| Epoch length | 100 years by default; 300 optional | players perceive about 30–50 years; saves time |
| Goods | 8 to start | a player feels 8, not 25 |
| Combat input | tap, hold, block, stances first; directional as a `combat.style` option by M9 (owner decision 6) | feel first; rig cost |
| Physics determinism | not in the contract; the Deed is the boundary | MatterSim and movement are float-heavy |
| Four "first playables" | merged ladder M0–M4 | only one sequence is buildable |
| Second theme gate | one gate, M10, after fantasy is fun | proves the abstraction, not the fun |

### 7.3 Cut or postponed (and why)

- **Postponed:**
  - Keyframe scrub-back, the in-game side-by-side divergence UI (kept as a dev tool), the per-playthrough "fate salt", and the player input replay log. These are debug features dressed up as features.
  - Clipmap rings beyond one, billboards past 1 km and multi-level HPA*. Engine-team-year scope; fog and a single ring suffice.
  - Structural collapse. A support graph is expensive; door and wall breaking delivers most of the fun.
  - Mind magic and free-form spell modifiers. The physical combos are the fun claim.
  - Genetics, culture drift and sim-driven biome shift. Invisible within a session.
  - Vassal depth beyond 2 and succession laws beyond 2. Two laws already produce crises.
  - Statistics-matched cohort sampling. Nobody counts farmers.
  - A Gini metric in CI. Players don't perceive it.
  - Era layering beyond 2, non-human playable species.
  - (Now scheduled by decision 9: storeys beyond 2 at M12, naval play at M13.)
- **Cut order if we slip:**
  1. individual commoner simulation outside the Region tier;
  2. religion beyond trait plus temple;
  3. war bands beyond follow/hold;
  4. needs beyond wet and cold;
  5. morphology beyond tint;
  6. personality-driven clutter, falling back to wealth-only.
- **Never cut:**
  - the physics → deed → world chain (cause attribution plus the causal graph);
  - caravans as physical parties;
  - succession and plots;
  - rumours as information;
  - predicate-resolved quests with beat templates;
  - dialogue topics;
  - the config schema;
  - the determinism and chunk-invariance harnesses;
  - golden parity and contact sheets;
  - history-driven ruins and ageing.

---

## 8. Owner decisions (answered 2026-12-10, binding)

| # | Question | Owner's answer | What it changes |
|---|---|---|---|
| 1 | Rights to the reference content | **The friend wants us to build on it.** | REALM's builders, kits, palette and shaders are a legitimate base. Credit the friend in-game. |
| 2 | Camera | **Both** first and third person | Both from M2. First person is the default. Rig and animation must read well from both. |
| 3 | Tone | **Whimsical fantasy visuals, with dark-fantasy themes and areas in contrast:** dungeons, gallows, crypts, gore | Palettes and builders stay warm and charming. Dark content is a *place and event* layer (gallows, crypts, executions, plague pits, battlefields), not a global grimdark filter. A gore setting `content.gore` (off/low/full, default low). Dark POIs are first-class biome and settlement features. |
| 4 | Game day | **~30 real minutes**, with travel and sleep compressed | As planned. |
| 5 | Death | **No permadeath by default**; defeat becomes a situation; permadeath is a toggle | As planned. |
| 6 | Combat | **Simple attacks plus stances first. The combat *style* is a player option**, including Minecraft/Barony-like immediacy and directional (Mount & Blade) swings | `combat.style` = `simple` \| `directional` (\| `arcade` later). Weapon families and stances are shared; only input mapping and the attack-direction layer differ. Directional is in scope by M9, no longer "only if asked". |
| 7 | World size | **Fully customisable, and massive if desired, with dozens of distinct biomes**, each with its own look, points of interest (POIs) and quirks | `world.size` goes up to `huge` and a custom km value (experimental above the tested tier, with a performance warning). The biome **registry is data from M0**: a catalogue of 24+ fantasy biomes with palette, flora, terrain shaping, weather, POI tables, creatures and quirks. M3 must ship ≥ 3 biomes; M4 ≥ 6; M8 ≥ 12; full catalogue after. Simulation tiers must keep huge worlds cheap (World tier only far away). |
| 8 | Fire burning towns | **Yes, with obvious remediation attempts** (bucket chains, firebreaks, wetting, rebuild drives), plus a setting | NPC firefighting is a required behaviour, visible to the player. `magic.fire_spread_in_towns` (on by default) and `sim.fire_response` (none/basic/organised). Burned districts feed history and rebuilding. |
| 9 | Scope of the gap list (2026-12-10) | **Every gap identified is valid and is to be implemented.** That covers player digging, building and terraforming; farming, livestock, hunting, fishing and mining; optional survival needs; mounts and boats; disease; stealth, theft and lockpicking; climbing and swimming; law and prison for the player; housing and inheritance; music and audio; UI/UX; tutorial; accessibility and gamepad; localisation; modding tools. The friend's mechanics are included too: inventory, cooking, forging, elections. | Nothing in `GAPS.md` is "nice-to-have" or "out of scope" except multiplayer (row 10). Each gap gets a milestone slot; breadth items can go after M10 but must be scheduled. |
| 10 | Multiplayer | **Not in the initial release, but built for from day one**, so that adding it later is easy and seamless | Binding architecture rules are in `docs/MULTIPLAYER_READY.md`: no "the player" singleton, every player action is a command, the simulation is authoritative and separate from presentation, more than one player is allowed everywhere, and state is serialised as deltas. Each milestone's verifier checks these rules. |
| 11 | Structures, crafting and the friend's mechanics (2026-12-10) | **Different biomes must have different structure types, and so must factions, religions, and rural vs urban settlements: kingdoms, castles, palaces and the like, plus businesses and general community buildings.** The friend's mechanics (material reactions, cooking, forging where the heat source matters, resources and neighbours shaping economy, skills and personality, elections, full inventory) are welcome **primarily as player-facing mechanics** | Pillar **P8 Player-deep, NPC-cheap**. §4.13 and `STRUCTURES.md` (129 types, biome signatures linted per milestone); §4.14 and `CRAFTING.md` (CraftProfiles for NPCs, bounded items); `GAPS.md` G-62–G-78 added; milestones M11–M14 added to §6. |

**Lead decisions on the structures/crafting/gaps integration (2026-12-10, under rows 9–10):**
- M11–M14 are accepted, with about 20–24 agent-months.
- The lean M4 (13 types from 12 new builder parts, 5–6 weeks) is accepted.
- Crafting defaults to `simple`; the hammer-timing minigame gets an owner playtest at M7.
- Item caps are 64 promoted items per player and 8 per settlement, both configurable.
- Bog-iron "cold-short" gets its own toggle (everything RNG/flavour is configurable).
- Mounted combat (G-8) is upgraded from "strong nice" to **must**, per row 9, in M13.
- Co-op goes after M14, with the code ready per row 10.
