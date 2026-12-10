# REALM: Magic (`MAGIC.md`)

*Status: v1 design, 2026-12-10. Implements GAME_PLAN §4.7 (systemic magic on MatterSim) for milestone M9. The data is in `data/magic/` (core: ids, tags and numbers) and `data/themes/fantasy/magic/` (every noun). Binding parents: GAME_PLAN §1 (pillars) and §8 (owner decisions), SIM_CONTRACT §4 (RNG), §10 (Deeds), §12 (fire), §13 (knobs) and §14 (theme boundary), SPEC.md (MatterSim, bit-exact) and M0_PERF.md (budgets). Anything this file needs from other owners is listed in §12 as a request; nothing here edits their files.*

---

## 1. The idea in one paragraph

Magic is **a composer and a cost model, not new physics**. A spell is **Form × Substance (+ Modifiers)**, and it compiles into the ops MatterSim already has (`add_heat`, `paint`, `paint_box`, `set_cell`, `discharge`, `sample`, `probe`), plus a few actor-level ops in the Bubble (`impulse`, `status`). Everything interesting then happens because the world's materials already have temperature, soak, charge, integrity, corrosion and signed sanctity. You do not cast "lightning damage"; you energise cells, and whatever is soaked or iron carries it. You do not cast "burn the town"; you put 650 °C into twelve cells, and thatch does the rest. That is pillar P1 (physics → deed → world): every cast carries a blame slot, so the granary your ember dart lit is recorded as your arson.

**Design rules used throughout.**
1. **Seed, don't fill.** Spells touch few cells and let MatterSim rules spread the effect. This is both the fun (small cause, large visible consequence) and the perf guardrail (§9).
2. **Every variable is visible (P3).** Each substance has a cast tell, a light, a residue that lasts game hours, and an actor status with an animation. Every spell lists its tells in `spells.json`.
3. **Combos are discovered, not taught.** 42 interactions are listed in `interactions.json`. 25 of them are *emergent*: they need no magic code because the ported MatterSim rules already produce them.
4. **Core knows tags.** Core files name substances by core token (`heat`, `cold`, `charge`, `water`, `earth`, `rot`, `sanctity`, `mind`, plus the requested `air`), materials by neutral ids (`rot_ooze`, `profane_mist`), and casters by role. "Pyre", "Witchfire" and "hedge witch" exist only in the theme pack.

## 2. Files

```
data/magic/substances.json     9 schools-as-verbs: property, base cost, tells, residue, counters, schema mapping
data/magic/forms.json          8 forms: shape, radius in cells, range, windup, witness radius
data/magic/modifiers.json      12 modifier glyphs: cost multiplier, effect, minimum rank
data/magic/compose.json        the composer: pipeline, cost formula, 72-cell substance × form op matrix
data/magic/effect_ops.json     op vocabulary (exists / contracted / requested), status tells
data/magic/materials.json      19 MatterSim materials magic adds (exact define_material keys) + requested base links
data/magic/spells.json         68 curated spells: final ops, cells, Will, legality, deed, tells, combos, NPC users, sources
data/magic/interactions.json   42 combos: mechanism, sequence, rule, tell, attribution
data/magic/costs.json          Will pool, cost formula, rank floors, overcast, backlash per substance
data/magic/progression.json    skills, 5 ranks, practice, glyphs, learn sources, affinities
data/magic/budgets.json        perf caps and the degrade ladder (from M0_PERF)
data/magic/deeds.json          blame slots, attribution per effect, witnesses, residue tracing
data/magic/npc_casters.json    willingness formula (traits × law × threat) + 12 caster archetypes
data/magic/guilds.json         5 guild templates, 8 politics Situations, player membership
data/magic/prevalence.json     what none / rare / common / everywhere mean on screen; everyday cantrips
data/magic/legality.json       free / licensed / feared / banned regimes
data/magic/surges.json         wild-surge table
data/magic/reagents.json       11 reagent tags
data/magic/ley.json            ley-node kinds and biome bias
data/themes/fantasy/magic/     schools, spells, spell_grammar, guilds, casters, reagents, barks, tomes (all nouns)
```

All files are plain JSON (`format: realm-magic/1`) and parse with `python -I`. Keys in `materials.json` that start with `_` are tool metadata; `define_material` ignores unknown keys.

## 3. Schools as verbs

One school = one substance = one skill (`skill.magic.<substance>`). Each is a verb over one material property:

| Core id | Verb | MatterSim property and op | What it does to the world | Fantasy school (theme) | Rollout |
|---|---|---|---|---|---|
| `heat` | kindle | temperature + (`add_heat`) | fuel ignites, ice melts, soak boils to steam, iron glows and burns its wearer | Pyre | M9 |
| `cold` | still | temperature − and phase (`add_heat` < 0) | water freezes into bridges and seals, soaked targets freeze in place, lava crusts, heated brittle things shatter | Rime | M9 |
| `charge` | conduct | charge / electric (`discharge`) | arcs flood soaked and iron cells; with nothing to conduct, the struck cell heats by power × 2 and thatch can light | Tempest | M9 |
| `water` | drench | soak / liquid (`paint`) | fires smothered, targets soaked and conductive, roofs wetted, rooms flooded | Tidecraft | M9 |
| `earth` | shape | solids / integrity (`paint`, `paint_box`, fixed, with `lifetime`) | walls, stairs, cages, plugs, firebreaks that crumble to sand on a clock | Earthcraft | M9 |
| `rot` | unmake | corrosion (`paint` corrosive liquid or fumes) | bars to rust, wood to mulch, crops wilt, floors give way | Canker | M9 |
| `sanctity` | hallow (signed) | sanctity field (`paint`, `paint_phase`) | opposite-signed neighbours eat each other: holy water burns the cursed, profane mist eats shrines | Litany (profane: Black Litany) | M9 |
| `air` | stir | gas (`push_gas`, requested) | moves smoke, steam, fumes and fire; shoves | Galecraft | after M9 |
| `mind` | sway | people, not matter (`status` + Deed) | calm, fear, charm; always wears off; always remembered | Glamour | last |

**A note on the current schema.** `magic.schools` lists `pyre, rime, tempest, earthcraft, litany`. GAME_PLAN §4.7 names five schools for five v1 substances, but the substances are Flame, Frost, Storm, Tide and Stone and the schools include Litany, so Tide has no school and Sanctity two names. This design resolves it as one school per substance (table above). `substances.json → schema_mapping` maps the existing option names to core ids, and §12 asks the schema owner to switch the options to core ids (or add the missing four).

**Signed sanctity is the key ported rule.** In `matter_sim.cpp` a cell with sanctity `s1` damages a neighbour with `s2` when `s1 × s2 < 0`, by `|s1 × s2| × 1.5`, and pays 30 integrity per bite. So "holy versus cursed" is a contest of fields: hallowed water against profane water, gold motes against profane mist. Desecration is visible physics, not a flag. The biome `sanctity_bias` (BIOMES.md §8) shifts the field, which is why Litany is weak in `blighted_land` and the profane is weak at an oasis spring.

## 4. Composition

**Forms** (`forms.json`): touch, bolt, cone, wave, rune, aura, ward, summon. Radii are MatterSim cells (1 cell = 1/16 m). The cone is four spheres of radius 3/5/7/9 along the aim (5,128 cells). The aura is a thin shell pulsed at 2 Hz, not a full sphere. The ward is a 48 × 32 × 4 box (3 m × 2 m × 0.25 m), clipped to open cells so a wall never deletes a house.

**Modifiers** (`modifiers.json`): wide, focused, lingering, swift, quiet, split, delayed, burst, profane, channel, bound (reagent), anchored. Rank limits how many you can stack (1/1/2/2/3).

**The composer pipeline** (`compose.json → pipeline`):
1. Check that the glyphs are known and that the rank allows the form and the modifier count.
2. Resolve the shape from the form and modifiers.
3. Pick the substance's op template from the 9 × 8 matrix; apply polarity (`profane`) and reagent intensity.
4. Probe-clip boxes to open cells; choose ignition seeds on fuel cells by probe.
5. Count cells; refuse above `min(magic.cell_cap, rank cap)`; compute the Will cost.
6. Acquire a blame slot, call `set_op_blame`, and submit the ops through the per-second budget queue (§9).
7. Emit tells (light, sound, sigil decal) and register witnesses.

**Ops are deliberately boring.** Two traps found while reading the port, encoded as rules in `effect_ops.json`:
- `paint` with material 0 (air) skips the solid check and **erases walls**. Magic never paints air. Clearing gas needs the requested `paint_phase` op.
- `paint` without `replace_solids` overwrites **liquids as well as gas**, so "bless the water in this font" also needs `paint_phase` (liquid mask), or it would replace the font's water with a sphere of new water.

**Spellmaking.** Daggerfall style: forms, substances and modifiers are separate glyphs. Any combination your rank allows can be composed at a writing desk, guild library or school shrine (or a campfire at rank 3+), in 30 game minutes. The 68 named spells are the curated catalogue that tutors sell, tomes contain and NPCs cast. A composed spell is named by the theme grammar from a hash of its recipe (`spell_grammar.json`), so it needs no RNG stream.

## 5. Costs, Will, overcast and backlash

- **Will** is the only pool: `max = 30 + 0.5·Wits + 0.3·Presence + 0.5·(best + second-best school skill)/2`. That gives about 74 for a new character, 96 for a journeyman and 128 for a master. Regen is 1.5 % of max per second after a 3 s pause, ×3 resting, ×2 on a ley node or at a school shrine, ×0.5 in combat.
- **Cost** = `max(rank_floor, base × form × size_term × Π modifiers × biome × magic.cost_scale)`, with `size_term = max(0.25, cells / 2145)` (2145 = cells in an r-8 sphere). Cost therefore follows cells touched, which is cubic in radius (GAME_PLAN §4.7), and **one number serves both balance and the perf budget**. Rank floors (1/3/6/10/15) stop high-rank spells that touch few cells (heat_metal, charm) from being free. Mind spells use a fixed size term by form.
- **Examples:** kindle 1, lightning 9, drench 12, fireball 33, stone wall 32, wall of fire 42, stair of stone 60.
- **Biome multipliers come from existing quirks:** birch_hills flame ×0.75, glacier flame ×1.5 and frost area ×2, tundra aurora storm ×0.5, desert_dunes tide effect ×0.5; `storm_call` is half price in rain.
- **Overcast:** you may go up to 50 % of max into debt. Backlash chance = `overspend / max × 2 × magic.backlash`, drawn on `magic.backlash` (MAG_Backlash, entity = caster, key = tick). Every substance's backlash is a visible, slightly comic, sometimes dangerous scene: Pyre sets your sleeves alight; Tide drops a bucket on you (and now you are the conductor); Tempest grounds through you; Earthcraft swallows your ankles.
- **Profane is cheaper on purpose.** Desecrate costs 16 where consecrate costs 24. The dark path is the cheap path, and the price is paid in law, infamy and backlash.

## 6. Interactions (the fun)

`interactions.json` lists 42. By mechanism: **emergent** (no magic code: the ported rules do it), **composer**, **bubble** (actor-level), **biome** (a quirk already in `data/biomes`). The headline combos:

| Combo | Why it works (already in MatterSim) | What you see |
|---|---|---|
| Soak then shock | conductance = max(electric, soak × liquid electric); a soaked group is one conductor | arcs jumping between wet people |
| Brine shock | brine electric 0.6 vs water 0.3 (salt reagent, or salt_marsh `brine`) | salt crust, brighter arcs |
| Freeze the river, thaw it under pursuers | ice melts at 0 °C at the biome ambient | white path across dark water, then cracks |
| Fire + oil | oil soaked into wood is `soakfuel`: longer burn | a running carpet of fire |
| Steam cloud | heat on soak boils it off into steam; steam scalds and blinds | billowing white, hiss |
| Extinguish / wet roofs | soak pins a cell at 100 °C until it boils off; below ignite → "smothered" | hiss, steam, black wet thatch |
| Thermal shock | shatter when ΔT > (1 − brittle) × 400: glass 80 °C, ice 160 °C | windows burst |
| Holy vs cursed | signed sanctity rule | gold and green sparks, the weaker side thinning |
| Rot the bars | corrosive 0.85 vs iron resist 0.5 | orange flakes, sagging bars, a jailbreak |
| Lightning lights thatch | discharge with no conductor heats the cell by power × 2 (bolt: +300 °C > thatch 200 °C) | a small flame on the ridge after a strike |
| Conjured ice puddle | an ice wall melts into real water, which conducts and refreezes at night | a dripping wall, a deadly puddle |
| Stone firebreak | conjured stone is not fuel | a grey wall between a burning house and the next |

Biome quirks plug straight in: crystal_barrens `resonance` (Storm chains ×3), mangrove `always_wet`, jungle `afternoon_deluge`, fungal_forest `spore_explosion`, obsidian_fields `live_fissures`, glacier `meltwater`, oasis `sacred_spring`, blighted_land `undead_regen` / `cleansing`, underdeep `cave_ins`.

## 7. Deeds: magic becomes history

Every cast acquires a BlameTable slot `(actor, act = spell.<id>)` and calls `set_op_blame` before each op, exactly as SIM_CONTRACT §10.3 already specifies. Magic adds act tags, not a new attribution path:
- Direct hits → Assault/Wound/Kill (Direct). Fire, floods and rot → Arson, BuildingDamaged, Vandalism or Kill via Blame.
- **Combos credit the setup.** The Tide caster who soaked the group is recorded as an *instrument* of every kill, even below the 30 % DamageShare threshold, because the soak was the cause.
- **Runes pin their slot** while armed, so a trap fires in its author's name even after they have left, and the census never recycles the slot under it.
- Extinguishing, wetting roofs and stone firebreaks are **Extinguish** deeds (subkind firebreak for walls): joining the fight earns reputation (owner decision 8).
- Consecrate and Desecrate are their own deeds. Mind spells emit a **Bewitch** deed (requested kind), and casting a class the local law forbids emits **IllegalCasting** (requested), even when nothing else happens.
- **Witnesses:** casting is loud and bright by design. The form sets the witness radius (touch 6 m, bolt 25 m, wave 30 m); `quiet` multiplies it by 0.4 but leaves the residue.
- **Residue tracing:** scorch, frost shade, arc ferns, sand heaps, pitting, gold motes and profane stains last `residue_game_hours`. A caster of that school, a guild investigator or a priest can read it: trace becomes 1 and suspects narrow to known casters of that school in the settlement. "Pyre work. Hot, too. Someone who knows thatch."

## 8. NPC casters and guild politics

**Who casts in public** is gated by personality and law (GAME_PLAN §4.7 guardrail), with one formula (`npc_casters.json`):

```
w = class_base[legality class] + Σ weight_t · trait_t/100 + law_term + threat_term + crowd_term ;  cast if w > 0
```

Worked examples are in the data: a Kind, Calm hedge witch scores −0.70 for harmful magic and never torches the market, even when insulted; a Cruel, Hot outlaw caster under attack scores +0.56 and throws a fireball. Off-screen, the same score times an archetype's daily rate is rolled on `magic.npc_casting` (MAG_NpcCaster).

**Twelve archetypes** by core role: folk_healer, village_caster, **fire_warden**, guild_teacher, war_caster, temple_caster, weather_caster, smith_caster, miner_caster, court_caster, outlaw_caster, cult_caster. Each has school weights, a rank range, a spell list, trait bias, off-screen effects (e.g. a smith_caster gives +10 % smithy output; a weather_caster reduces drought by 20 % or strikes a rival's barn) and a "visible as" line, so every caster is perceivable (P3).

**The fire warden is the owner-decision-8 caster.** In organised fire response, wardens cast `wetting_curtain` on neighbouring roofs first, then `drench` on the fire, then `stone_wall` as a firebreak if it jumps twice, and `call_spring` at a dry well. Everything they do is an Extinguish deed, visible next to the bucket chain.

**Guilds** are Factions (kinds Guild, Order, Cult) from five templates: academy, temple_order, hedge_circle, war_college and cabal. Their politics are **Situations**, so they surface as quests and rumours: licensing_raid and witch_trial (heresy), archmage_succession (succession), guild_schism and mage_duel (feud), forbidden_tome (lost_item), rogue_caster (threat) and cult_rising (plot_forming). Each has beats from the existing template list and a visible sign in the world (notices, an empty hut, a ducking stool, a second guild hall across the square). The player can join, rank up through contracts (ward a granary, fire-watch a festival, cleanse a crypt, bring in an unlicensed caster or warn them) and be expelled for Desecrate, IllegalCasting under the guild's licence, or arson in the guild's town.

## 9. Performance budget (from M0_PERF)

M0 measured a fully involved house at **76 ms/tick median, 95 ms p95** against a 33.3 ms budget: sim 19.4 ms, dirty-chunk remesh 35 ms (≈9 ms per chunk), fluid and gas remesh 10 ms. A light fire is 17 ms in total. Magic must never be the thing that tips a scene from "light fire" to "heavy fire" by itself, so (`budgets.json`):
- **Per cast:** cells ≤ `min(magic.cell_cap = 20000, rank cap 6k/10k/14k/18k/20k)`; ≤ 2 structural dirty chunks; ≤ 8 ignition seeds; discharge power ≤ 300. The catalogue's largest cast is the stair of stone (10,240 cells); the fireball is 7,474.
- **Per second (whole Bubble):** 60k cells touched, 24 magic ignitions, 3 discharges, 12k structural cells, 4 NPC casts. Excess casts queue (shown as a longer windup); they never fail silently.
- **Live caps:** 3,000 burning cells soft (heat ops scaled to radius × 0.7, with a guttering tell) and 6,000 hard (≈ one fully involved house: new magic ignitions fizzle; natural spread continues); 40k magic liquid cells; 24k conjured solid cells (the oldest crumble early, with the normal tell); 30k magic gas cells.
- **Degrade ladder:** step p95 > 22 ms → radius × 0.8 and aura pulses at 1 Hz; > 30 ms or more than 6 dirty chunks queued → structural ops deferred and NPC fire and flood casting paused; tick > 95 ms → new ignition and flood ops refused, and wardens switch to buckets.
- Reagents multiply intensity, never cells, so they cannot break the budget.

## 10. Learning and progression

- **Skill** 0–100 per school; **ranks** at 0/20/40/60/80 gate forms, the modifier count and the cell cap.
- **Practice:** XP = Will spent × (1.5 if the cast visibly did something) × 0.4; gain = XP / (10 + 0.6 × skill). Practice alone caps at 40.
- **Combo discovery:** the first time an interaction resolves with your cast as agent or instrument, you gain +2 in each school involved, and the journal says *You discovered: …*. This rewards experimenting (GAME_PLAN §4.7, "players discover combinations themselves").
- **Sources:** tutors (coin, rank, opinion), tomes (readable books, P3), shrines (one glyph per shrine; the POIs already exist in `_pois.json`: wayshrine, standing_stones, fairy_ring, ice_shrine, spore_shrine, resonance_spire, oracle_cave, hot_spring, witch_hut, necromancer_tower, sacrificial_altar), quests, one-shot scrolls (25 % chance to learn the glyph), and **observation**: watch an NPC cast the same spell three times and its recipe appears in your journal.
- **Affinities:** traits and roles bias starting glyphs and NPC aptitude (priests ×2 sanctity, miners ×1.6 earth, Profane people toward rot and the profane).

## 11. Prevalence, legality, surges, ley

- **`magic.prevalence`** (`prevalence.json`), described by what you see in the first ten minutes:
  - `none`: no casters, no tomes; the magic menu is hidden and fires are fought with buckets.
  - `rare`: 3 casters per 1,000 people; people stare when you cast.
  - `common`: 12 per 1,000; a warden at the bell tower, a smith with no bellows.
  - `everywhere`: 60 per 1,000; lamps light themselves street by street at dusk, laundry dries in a puff of steam, children practise sparks.

  Higher prevalence also raises `settlement.firebreak_density` by ×(1 + 0.25 × scale) (towns that live with fire magic build in stone) and the weights of magic POIs.
- **`magic.legality`:** free / licensed / feared / banned. Each regime lists its crime classes, fines, an NPC penalty per class, guard behaviour and visible signs (licence plaques; garlic and iron on doors; witch-finder posters). Laws are policies, so they change over history: a city burned by a mage bans magic for a generation.
- **One legality model (reconciled 2026-12-10).** The regime for a cast comes from the world knob, else the owner faction's policy tag (`magic_ban`, `magic_license`), else the culture's `magic_law.substances[substance]` (CULTURES). The spell's `legality_class` is then looked up in that regime. Witnesses judge the resulting `IllegalCasting` deed through the canonical judgement table, scaled by the regime's `npc_penalty`. See `legality.json → resolution`.
- **Wild surges** (`magic.surges`): mostly whimsical, matching owner decision 3. Petals, frogs, a glowing caster, a season flash, and a few dangerous rows (reversed, echo).
- **Ley nodes:** school, wild, dark and holy nodes on existing POIs, biased by biome.

## 12. Requests to other owners (not done here)

**Config knobs** (`data/config/schema.json`, group `magic` unless noted):

| Key | Type / default / range | Tier | Why |
|---|---|---|---|
| `magic.schools` (change) | options → core ids `heat cold charge water earth rot sanctity air mind`, default the first 7 | advanced | Tide has no school today; Rot/Sanctity/Mind/Air need toggles |
| `magic.cost_scale` | float 1.0, 0.25–3.0 (tested 0.5–2.0) | advanced | global Will cost (difficulty) |
| `magic.will_regen` | float 1.0, 0.25–4.0 | advanced | regen multiplier |
| `magic.learning_speed` | float 1.0, 0.25–4.0 | advanced | practice and lesson gains |
| `magic.spellmaking` | enum `free` / `tutor_only` / `off`, default `free` | advanced | Daggerfall composer on or off |
| `magic.mind_spells` | bool, default true | advanced | owners may not want Mind magic |
| `magic.profane` | bool, default true | advanced | turns the profane modifier and necromancy off |
| `magic.lore_density` | float 1.0, 0.0–3.0 | advanced | tomes, tutors and shrine glyphs (scales stream `magic.lore`) |
| `magic.guild_politics` | float 1.0, 0.0–3.0 | advanced | rate of guild Situations |
| `magic.witch_hunts` | float 1.0, 0.0–3.0 | advanced | witch-trial rate: witnessed spells under feared/banned, plus scapegoating after misfortune under any regime but free. The ONLY knob for witch hunts: the quests `witch_hunt` dark template is the frame on these trials, not a second source. |
| `magic.ley_density` | float 1.0, 0.0–3.0 | advanced | ley nodes |
| `magic.cast_variance` | float 1.0, 0.0–2.0 | advanced | bolt spread and arc randomness (local) |
| `magic.cells_per_second` | int 60000, 10000–400000 | hidden (`perf`) | per-second Bubble budget |
| `magic.npc_cast_budget` | int 4, 0–16 | hidden (`perf`) | NPC casts per second |
| `magic.burning_cells_cap` | int 6000, 1000–40000 | hidden (`perf`) | hard cap on fire cells from magic ignitions |

**RNG streams** (SIM_CONTRACT §4.3 append-only constants plus `rng_streams[]` registry entries):

| Constant | Registry name | Side | Knobs | Used for |
|---|---|---|---|---|
| `MAG_Aptitude` (0x0D 04) | `magic.aptitude` | sim | `magic.prevalence`, `people.talent_spread` | who is a caster and in which schools, at genesis/promotion (entity = person, key = 0) |
| `MAG_Lore` (0x0D 05) | `magic.lore` | sim | `magic.prevalence`, `magic.lore_density` | which tutor teaches what; tome and scroll contents in loot (CNT_Loot picks *that* a book drops; MAG_Lore picks *which*) |
| `MAG_Guild` (0x0D 06) | `magic.guilds` | sim | `magic.guild_politics`, `magic.prevalence` | guild founding, schisms, licensing raids, successions |
| `MAG_WitchHunt` (0x0D 07) | `magic.witch_hunts` | sim | `magic.witch_hunts`, `magic.legality`, `politics.law_harshness` | witch trials and accusations (false accusations use PPL_Lie) |
| `WG_Ley` (0x01 11; renumbered from 0x010E, which CULTURES WG_Faiths holds — see DESIGN_DATA_INDEX) | `worldgen.ley` | sim | `magic.ley_density`, `magic.prevalence` | ley-node placement at worldgen |
| — | `magic.local` | local | `magic.cast_variance`, `magic.wild_surges` | bolt spread, arc jitter, rune glyph look (Bubble only) |

Existing streams used as they are: `magic.npc_casting` (MAG_NpcCaster), `magic.backlash` (MAG_Backlash, entity = caster, key = tick), `magic.surges` (MAG_Surge), `matter.local`, `content.loot` (CNT_Loot), `people.decisions` (PPL_Decision, for residue investigations), and `people.deceit` (PPL_Lie, for false witch accusations). Spell naming uses a recipe hash, not RNG.

**Other requests:**
- **MatterSim ops (`gdx/src/matter_sim.*`, parity must stay 226/226):** `paint_phase(centre, r, material, phase_mask)` is required in M9. `damage_integrity(centre, r, amount, max_hardness)` is required for tremor. `push_gas(centre, r, dir, strength)` is needed for the air school after M9. `set_op_blame` is already contracted.
- **Base materials** (owner of the base material table): `iron.corrode_into = rust`; `wood`, `thatch` and `foliage` `corrode_into = mulch`; explicit `resist` values on stone (0.9) and glass (0.95) so rot does not eat masonry as fast as iron.
- **Core tokens** (SIM_CONTRACT §14.2, append-only): substance `air`; goods tag `reagent` (or reuse `arcane` and add sub-tags); roles stay as they are.
- **Deed and Event kinds** (append-only): `Bewitch`, `IllegalCasting`; events `GuildSchism`, `LicenceIssued` / `LicenceRevoked`, `WitchTrial`, `TomeFound`, `SpellDiscovered` (player only, for the journal).
- **Light kinds** (STYLE_RULES §5.1 `LOOK`): `SPELL_HEAT`, `SPELL_CHARGE`, `SPELL_HOLY`, `SPELL_PROFANE` (core tags, renamed 2026-12-10 from PYRE/ARC/HALO/WITCHFIRE so no theme noun sits in core, per rule 4 above).
- **Monsters owner:** undead carry a negative sanctity tag; `profane_ground_raises_dead` hooks MON_Spawn at burial sites below −0.4 sanctity.

## 13. Open questions (my calls, revisit at M9)

1. **Discharge cell cost** is estimated at power × 16. Calibrate it on the M9 perf rig. If the charge flood is cheaper, Tempest gets cheaper too.
2. **Actor soak:** actors are not MatterSim cells, so `wet` is a status refreshed from `sample(pos, 0.5 m).liquid` and from direct paints. Good enough, but a soaked actor does not wet the floor they stand on. That is cosmetic.
3. **Consecration lifetime** = time until the ground dries (biome `dry_rate_mult`), unless `anchored` to a shrine. This makes rain a temple's friend, which is the intended flavour, but it should be watched in fen and desert.
4. **Off-screen magic** (World tier) is only archetype effects and Events. Fires started off-screen by outlaw casters go through `FIRE_Ignite` with the caster as cause, so abstract fire stays one system.

## 14. Spell catalogue (generated from `spells.json`)

Will is per cast unless marked (/10 s for auras, /pulse for channels). Cells are MatterSim cells touched (discharge estimated at power × 16).

| id | Name (fantasy) | Substance x Form (+mods) | Rank | Cells | Will | Legality | Rollout |
|---|---|---|---|---|---|---|---|
| `kindle` | Kindle | heat x touch | 1 | 113 | 1 | benign | M9 |
| `ember_dart` | Ember Dart | heat x bolt | 1 | 929 | 3 | harmful | M9 |
| `flame_gout` | Dragon's Cough | heat x cone | 2 | 5128 | 19 | harmful | M9 |
| `fireball` | Fireball | heat x bolt +burst | 3 | 7474 | 33 | destructive | M9 |
| `heat_metal` | Smith's Grudge | heat x touch +focused+lingering | 2 | 34 | 3 | harmful | M9 |
| `forge_breath` | Forge Breath | heat x touch +focused+channel | 4 | 34 | 10 /pulse | utility | M9 |
| `fire_rune` | Hearth-Trap | heat x rune | 2 | 2349 | 9 | destructive | M9 |
| `wall_of_fire` | Wall of Fire | heat x ward +lingering | 4 | 6288 | 42 | destructive | M9 |
| `hearth_aura` | Hearthmantle | heat x aura | 1 | 1158 | 4 /10 s | benign | M9 |
| `ember_wisp` | Ember Wisp | heat x summon | 4 | 60 | 10 | destructive | post_M9 |
| `frost_touch` | Rimefinger | cold x touch | 1 | 113 | 1 | utility | M9 |
| `ice_dart` | Icicle | cold x bolt | 1 | 939 | 3 | harmful | M9 |
| `winter_breath` | Winter's Breath | cold x cone | 2 | 5396 | 20 | harmful | M9 |
| `rime_path` | Rime Road | cold x wave | 2 | 4192 | 21 | utility | M9 |
| `ice_wall` | Ice Wall | cold x ward | 3 | 6144 | 27 | utility | M9 |
| `slick_rune` | Skating Sigil | cold x rune | 2 | 3169 | 12 | utility | M9 |
| `frost_seal` | Frostseal | cold x touch +lingering | 3 | 268 | 6 | utility | M9 |
| `still_air` | Still Air | cold x aura | 2 | 1158 | 4 /10 s | utility | M9 |
| `lava_crust` | Crust the Wound | cold x wave +focused | 3 | 904 | 6 | utility | M9 |
| `frost_mote` | Snow Sprite | cold x summon | 3 | 30 | 6 | benign | post_M9 |
| `spark` | Spark | charge x touch | 1 | 640 | 1 | harmful | M9 |
| `lightning` | Lightning | charge x bolt | 2 | 2400 | 9 | harmful | M9 |
| `chain_lightning` | Forked Lightning | charge x bolt +split | 4 | 4320 | 29 | harmful | M9 |
| `arc_spray` | Crackle Fan | charge x cone | 2 | 3360 | 16 | harmful | M9 |
| `ground_crawler` | Marsh Crawler | charge x wave | 3 | 3840 | 26 | harmful | M9 |
| `shock_rune` | Thunder Sigil | charge x rune | 2 | 1920 | 10 | harmful | M9 |
| `storm_call` | Call the Storm | charge x summon +wide | 4 | 4000 | 33 | destructive | M9 |
| `static_fence` | Humming Gate | charge x ward +lingering | 3 | 960 | 9 | utility | M9 |
| `crackle_skin` | Crackle Skin | charge x aura | 3 | 1600 | 7 /10 s | harmful | M9 |
| `douse` | Douse | water x touch | 1 | 113 | 1 | benign | M9 |
| `water_jet` | Water Rope | water x bolt | 1 | 905 | 2 | benign | M9 |
| `drench` | Drench | water x cone | 1 | 5128 | 12 | benign | M9 |
| `surge` | Millrace | water x wave | 3 | 4192 | 14 | destructive | M9 |
| `flood_rune` | Puddle Sigil | water x rune | 2 | 2145 | 6 | utility | M9 |
| `rain_mantle` | Rain Cloak | water x aura | 2 | 68 | 3 /10 s | benign | M9 |
| `wetting_curtain` | Warden's Curtain | water x ward +lingering | 2 | 192 | 3 | benign | M9 |
| `call_spring` | Call Spring | water x summon | 3 | 33 | 6 | benign | post_M9 |
| `brine_lash` | Brine Lash | water x bolt +bound | 2 | 905 | 3 | harmful | M9 |
| `stone_plug` | Fill | earth x touch | 1 | 268 | 1 | utility | M9 |
| `stone_fist` | Stone Fist | earth x bolt | 1 | 113 | 2 | harmful | M9 |
| `gravel_spray` | Grit | earth x cone | 2 | 939 | 4 | harmful | M9 |
| `tremor` | Tremor | earth x wave | 3 | 4192 | 25 | destructive | M9 |
| `stone_wall` | Shield Wall | earth x ward | 2 | 6144 | 32 | utility | M9 |
| `stair_of_stone` | Goat's Stair | earth x wave | 3 | 10240 | 60 | utility | M9 |
| `stone_cage` | Box Sigil | earth x rune | 3 | 3520 | 16 | utility | M9 |
| `stone_servant` | Hob of Stone | earth x summon | 4 | 900 | 10 | utility | post_M9 |
| `gust` | Gust | air x cone | 1 | 5128 | 12 | benign | post_M9 |
| `clear_air` | Clear Air | air x aura | 2 | 1158 | 3 /10 s | benign | post_M9 |
| `rust_touch` | Rustfinger | rot x touch | 1 | 34 | 1 | feared | M9 |
| `rot_bolt` | Canker | rot x bolt | 2 | 268 | 3 | harmful | M9 |
| `blight_breath` | Blight | rot x cone | 2 | 5128 | 28 | feared | M9 |
| `withering_line` | Withering | rot x wave | 3 | 2144 | 16 | feared | M9 |
| `rot_rune` | Rot Sigil | rot x rune | 3 | 524 | 6 | feared | M9 |
| `rot_moat` | Rot Moat | rot x ward | 4 | 192 | 10 | feared | M9 |
| `bless_water` | Bless Water | sanctity x touch | 1 | 113 | 1 | benign | M9 |
| `smite` | Smite | sanctity x bolt | 1 | 524 | 2 | benign | M9 |
| `purge` | Purge | sanctity x cone | 2 | 5128 | 25 | benign | M9 |
| `procession` | Procession | sanctity x wave | 3 | 3216 | 22 | benign | M9 |
| `holy_sigil` | Saint's Sigil | sanctity x rune | 2 | 2145 | 11 | benign | M9 |
| `sanctuary` | Sanctuary | sanctity x aura | 3 | 136 | 6 /10 s | benign | M9 |
| `consecrate` | Consecrate | sanctity x ward +lingering | 3 | 2712 | 24 | benign | M9 |
| `desecrate` | Desecrate | sanctity x ward +profane | 3 | 2712 | 16 | forbidden | M9 |
| `profane_fire_bolt` | Witchfire | heat x bolt +profane | 3 | 1018 | 6 | forbidden | M9 |
| `raise_remains` | Grave Call | sanctity x summon +profane | 4 | 926 | 10 | forbidden | post_M9 |
| `soothe` | Soothe | mind x touch | 1 | 0 | 6 | forbidden | last |
| `charm` | Charm | mind x bolt | 2 | 0 | 10 | forbidden | last |
| `dread` | Dread | mind x cone | 3 | 0 | 20 | forbidden | last |
| `hush` | Hush | mind x wave | 3 | 0 | 36 | forbidden | last |

*68 spells: 57 at M9, 7 after M9 (air school, summons), 4 last (Mind). Fantasy names and flavour lines are in `data/themes/fantasy/magic/spells.json`.*

## Reconciliation notes (2026-12-10)

- **Light kinds** are core tags (`SPELL_HEAT`, `SPELL_CHARGE`, `SPELL_HOLY`, `SPELL_PROFANE`); the theme names stay in the theme pack.
- **One legality model:** world knob, else the faction's policy tag, else the culture's per-substance `magic_law`, then the spell's class (`legality.json → resolution`). `npc_penalty` scales the canonical `IllegalCasting` judgement; it is not a second opinion delta.
- **Witch hunts have one source:** `MAG_WitchHunt` / `magic.witch_hunts` opens `witch_trial`, and the quests `witch_hunt` template is its only frame. A scapegoating trigger (misfortune plus an odd person) was added, so trials can happen without any real magic.
- **Skills** in quests now use `skill.magic.<substance>`. The consolidated skill list and the count decision are in `docs/DESIGN_DATA_INDEX.md`.
- **Hidden multipliers need tells (P3):** spell cost changes from biome and ley must show a **Will-cost preview** on the cast HUD (the number turns gold near a ley node and grey in a dead zone), and ley nodes carry a **visible shimmer** (motes in the node's substance colour, stronger at night) so the player can find them without a wiki.
- `WG_Ley` is 0x0111 (0x010E–0x0110 are CULTURES' WG_Faiths, WG_Myth and WG_Calendar). `MAG_Lore` is now named in `progression.json` (tutor and tome sources).

