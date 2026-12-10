# REALM: Crafting (`CRAFTING.md`)

*Status: v1.1, 2026-12-10 (integrated with STRUCTURES.md and GAPS.md after the critic pass: this file now owns the only station, heat-source and quench model; crafting draws no local dice; item promotion is bounded; one rollout shared with GAME_PLAN §6). Covers forging (weapons, armour, tools), cooking (food and drink with effects) and alchemy (potions, oils, powders) on **one shared material-property registry** that extends the MatterSim material definitions. Data: `data/crafting/` (core tokens, tags and numbers) and `data/themes/fantasy/crafting/` (every noun). Binding parents: GAME_PLAN §1 (pillars), §4.9 (items gap), §8 (owner decisions); SIM_CONTRACT §3 (fixed point), §4 (RNG), §6.10 (Item), §7 (traits), §10 (Deeds), §14 (theme boundary); SPEC.md (MatterSim fields); STYLE_RULES §3 (palettes) and §9 (NPC looks); RIG.md (weapon convention, viewmodel). Read but not edited: `data/combat/*`, `data/magic/*`, `data/monsters/*`, `data/cultures/*`, `data/biomes/*`. Everything this design needs from other owners is listed in §16 as a request.*

**Owner direction this implements (2026-12-10).** The REALM author has prototyped universe-rules material reactions, resource-driven economy and personality, a full inventory and character controller, a large cooking system, and forging in which every material has forge properties that form a table the result draws its stats, palette, effects and shape from ("BOTW cooking, but for weapons and armour"), with the heat source mattering too. The owner wants these **primarily as player-facing mechanics**, with NPCs using **cheap abstractions** so that the simulation does not grow unbounded or stagnant. This document follows that split throughout. The player gets the full per-reaction pipeline in the Bubble. NPCs get one precomputed profile per settlement (§11).

---

## 1. The idea in one paragraph

Every material in the world is one row in one registry: its MatterSim physics (density, hardness, brittle, conductivity, electric, melt, ignite, fuel, porosity, resist, sanctity, emission), plus craft-only axes (toughness, edge, flex, workability, purity, lustre, resonance, hardenability), a sparse **essence** vector over the magic substances, a curated palette ramp, an economy good and its sources. When you combine inputs, the craft function mixes their rows into a **property table**, then the **process** changes it: the fire you used, how hot and how evenly it burned, what you quenched in, how you tempered, how long you worked, how good your tools are and how skilled you are. The item's stats, quirks, colours and silhouette are all read off that final table. Nothing is rolled except one named, knob-controlled variance draw on quality. The same physics that burns a town decides whether your oil quench flares, so your smithy can burn down too, and the fire goes on your record (P1).

**Design rules used throughout.**
1. **One table, many readers.** Combat's gear rules, MatterSim, magic, the economy and crafting all read the same row. A crafted sword carries its own `matter_props`, so a silver-flecked blade really does carry sanctity in the existing sanctity rule (`data/combat/gear_materials.json` rules).
2. **Deterministic given inputs and process.** The only dice is `crafting.variance` (stream `CRF_Variance`), which adds a small quality spread (±5 of 255 at default) and never touches quirk thresholds.
3. **Bounded by construction.** Every axis is clamped, essences have soft caps, additives saturate and then hurt, an item has at most 2 quirks, and damage has a hard ceiling (§7). Exotic results come from exotic, scarce inputs, never from stacking.
4. **Player-facing depth, NPC-facing abstraction** (GAME_PLAN pillar P8). NPCs never simulate a quench. A settlement evaluates the same function once per product class and caches the result (§11). The CraftProfile owns NPC quality and look; a building's NPC recipe (STRUCTURES §9.3) owns quantity only.
7. **One owner.** `processes.json` is the only owner of heat sources, stations and quench media. STRUCTURES types name `st.*` ids and supply only what a building decides (station tier, fuels on hand, default trough).
5. **Every variable is visible (P3).** Each process step and each quirk has a tell: glow colour on the bar, the oil flare, the temper colour run, flecks, banding, veins, a ringing blade, a smell (§14).
6. **Core knows tokens.** `ferrous.bog`, `hs.monster_breath`, `fish.fatty` and `q.holy_water` are core tokens. "Bog iron", "dragonfire", "eel" (in the fen) or "herring" (on the coast), and "font-quenched" live in the theme pack.

## 2. Files

```
data/crafting/_index.json        manifest, requested RNG streams, requested knobs, requests to other owners
data/crafting/properties.json    property axes: shared (= MatterSim fields), craft-only, essence, food, alchemy; combine rules; clamps
data/crafting/materials.json     THE registry: 53 rows (metals, stones, crystal, monster parts by ref, 11 woods, hides, fibres,
                                 12 additives, 4 fuels, blood)
data/crafting/ingredients.json   49 food/alchemy archetypes on the same schema (matter + food + alchemy blocks)
data/crafting/processes.json     12 heat sources, 10 quench media, 5 tempers, 19 stations (each with `since`), time, tool, skill;
                                 the ONLY owner of stations, heat sources and quench media
data/crafting/derivation.json    the 17-step pipeline, alloys, techniques, stat maps to combat columns, power cap
data/crafting/quirks.json        22 derived quirks with thresholds, effects and tells
data/crafting/parts.json         voxel part templates, shape-variant selection, palette rules, rig/viewmodel conventions
data/crafting/palettes.json      requested curated ramps (4 shades each) and process variants (blackened, straw, blued, gilt...)
data/crafting/cooking.json       11 methods, doneness, 14 dish + 7 drink templates, 9 buffs, spoilage, feasts
data/crafting/cuisines.json      per culture: staples, flavour target, signature dishes, feast, shape weights, smith tradition
data/crafting/alchemy.json       bases, 6 processes, effects by substance x delivery (drink/throw/coat/burn), caps
data/crafting/knowledge.json     property reveal, experimentation journal, techniques, masters, skills
data/crafting/npc_profiles.json  settlement CraftProfile, THE biome -> fuel table, family look signatures, resource -> trait/role/skill
                                 tendencies, per-biome reference table (37 biomes)
data/crafting/inventory.json     the one item model: identity, per-player ledger, bounded promotion, weight/volume, containers,
                                 condition, provenance (GAPS G-30 and G-54 use it)
data/crafting/examples.json      7 worked examples computed by the reference derivation
data/themes/fantasy/crafting/    materials, ingredients, processes, quirks, dishes, grammar (all nouns)
```

All files are plain JSON (`format: realm-craft/1`, theme files `realm-theme-craft/1`) and parse with `python -I`. `examples.json` and the per-biome table in `npc_profiles.json` were computed by a reference implementation of `derivation.json`, in float. The reference generator also checks that every (station, heat source) pair it uses is legal by the station table (proposed config_lint rule **C1**). Chronicle runs the same order of operations in `fx`, and the results agree to the precision shown.

## 3. One registry that extends MatterSim

A row in `materials.json`:

```
ferrous.bog  kind metal  gear_class gear.ferrous  tier 1
  matter   {name: bog_iron, base: iron, props: {density 7.6, hardness 0.9, brittle 0.25, resist 0.15, electric 1.0,
            conductivity 7, melt 1450, corrode_into rust, shades metal_bog}}        <- exact define_material keys
  craft    {toughness .45, edge .50, flex .30, workability .70, purity .45, lustre .25, resonance .15,
            hardenability .35, work_c [850, 1200]}
  essence  {water .10}
  palette  {ramp metal.bog}
  economy  {good iron, tags [metal], value 0.6}
  sources  {resource_tokens [bog_iron], biomes {fen 1.0, lakeland .3, salt_marsh .3}}
  quirk_hooks [cold_short]
```

- **`matter`** holds exactly the `MatterSim.define_material` keys. Where another owner already defines the material, the row holds a `ref` instead and that file's values win: dragon scale, chitin, bone, obsidian and crystal are refs into `data/monsters/materials.json`; lamp oil, brine, holy water and spring water are refs into `data/magic/materials.json`. Every other row is a proposal for the base material table (request §16). As a result, a bog-iron ingot dropped in the world rusts by the same corrosion rule as the blade made from it.
- **`gear_class`** keeps combat working. Constructions and loadouts still key on `gear.ferrous`, `gear.noble` and the rest, and the crafted item adds its own `matter_props` on top.
- **Who reads what.**

| Reader | Reads | Example |
|---|---|---|
| MatterSim (Bubble) | `matter` | a peat stack burns at `burn_temp` 850 and smoulders; a dropped silver ingot carries sanctity |
| Combat gear rules | the item's derived `matter_props` | charge arcs through electric 1.0 bog iron; holy water quench adds sanctity → the sanctity rule |
| Magic | `essence`, `resonance`, `sanctity` | `reagent.*` tags are ingredient rows; a magic flame forge is a cast with a Will cost and a legality class |
| Economy | `economy.good`, `value`, `sources` | bog iron feeds the `iron` good cheaply; a settlement's blade quality is a price-board column (§11) |
| Crafting / cooking / alchemy | everything | §4–§10 |

**Axes.** Shared axes are MatterSim fields, used as they are. Hardness is normalised by 1.6 (obsidian) and density by 8. Craft axes run from 0 to 1. Essence covers `heat, cold, charge, water, earth, rot, mind, air`. Sanctity is **not** part of the essence: it is the signed shared axis, clamped to ±0.6 on items, so a relic-grade holy object can only come from event history (Item.history), never from a recipe. Each axis declares its combine rule in `properties.json`:

| Rule | Axes | Why |
|---|---|---|
| mean | density, hardness, resist, electric, conductivity, toughness, edge, flex, purity, hardenability | the plain average |
| weakest_link | brittle | `m + 0.5 (max − m)`: one brittle inclusion makes the whole piece more brittle |
| taint | sanctity | a profane share of 1/8 or more caps the result at 0, so it cannot be averaged away |
| min_share | melt, ignite, workability | the weakest significant input decides |
| lustre / max_share | lustre, emission | a bright inclusion shows; a glow never exceeds a candle (0.5) |
| essence_soft | essence | `e = x·0.6/(x+0.6)`, which is monotonic and diminishing with an asymptote of 0.6 |

Shares are quantised to **sixteenths** before anything else, and the UI offers sixteenths.

## 4. The craft function

`craft(inputs, process, crafter, tool, station) → property table → item`. It is pure. It runs in three places with identical code paths:

- **Preview.** `Chronicle.craft_preview(args)` (requested §16) returns the card, with the variance shown as a band. The UI calls it live while you adjust shares or pick a quench.
- **Commit.** The player's craft is a journaled command, `submit("craft", args)`. Bubble measurements cross into the sim once, quantised: peak °C in 25 °C bands, evenness as `Lvl`, soak ratio in eighths, fold count, hammer-timing score (SIM_CONTRACT §3.3 ingest). Chronicle evaluates the function in `fx` in the apply phase and draws `CRF_Variance` (entity = crafter, key = craft serial), so a replay reproduces the item bit for bit.
- **NPC profiles.** The same function, evaluated once per product class per settlement (§11).

The 17 steps (`derivation.json → pipeline`; the order is part of the contract):

1. **quantise**: shares to 1/16; measurements to their bands.
2. **mix**: combine rules over the base inputs (additives removed, shares renormalised).
3. **alloy**: `alloy.carburised` (ferrous + carbon dust → toward steel; t ≥ 0.75 relabels the material), `alloy.bronze` (copper + tin, snap window 1/16–3/16, brittle above), `alloy.electrum`, `alloy.crucible` (guild forge bar).
4. **additives**: `f = min(share / max_share, 1)`, then add `at_saturation × f`. **Every 1/16 past `max_share` costs −0.08 purity and +0.05 brittle**, and the journal says "too much".
5. **heat**: a work window from the metals (a snapped alloy uses its own). Cold methods (knap, grind, carve, lace, sew, tan) skip steps 5–9. Below the window the metal is cold-worked (brittle rises); above it the metal burns (purity falls). `W = h × (0.6 + 0.4 × evenness × soak)`.
6. **fuel**: impurity (coal's sulphur) unless fluxed; heat-source transfers (dragonfire adds heat essence, holy flame adds sanctity) × uptake, where `uptake = 0.5 + 0.5 resonance`.
7. **folds**: `purity += (1 − purity)·0.35·f/(f+3)`, a small edge gain, and 3 % mass lost per fold.
8. **quench**: `hg = hardenability × severity × 0.35`; brittle rises with severity²; medium transfers (holy water +0.25 sanctity; blood carries half the bled creature's essence).
9. **temper**: brittle ×(1 − 0.6k), part of the quench hardness is given back, toughness rises.
10. **technique**: pattern weld, differential hardening (clay coat, hamon line), inlay, etch, work-hammering for bronze and noble metals.
11. **precision**: `p = 0.20 W + 0.60 skill + 0.20 tool`. Edge is scaled by p, plus a purity bonus.
12. **clamp**: every axis to its range; essence via the soft cap.
13. **quality**: `q01 = 0.15 W + 0.40 p + 0.20 purity + 0.15 station + 0.10 fit`, giving `Item.quality` u8 and combat's bands (crude < 64, common < 160, fine < 224, masterwork). It is calibrated so that a village smith (skill 35–45, a forge, common tools) lands in *common* and a guild master (skill 85) sits at the masterwork line.
14. **variance**: `bell(0.01 × crafting.variance)` on `CRF_Variance`.
15. **stats**: mapped to the combat columns (below).
16. **quirks**: up to 2 (§7).
17. **look**: an `ItemLook` plan (§8).

**Stat maps** (`derivation.json → stat_maps`), all feeding the existing columns in `data/combat/weapons.json` and `armour_pieces.json`:

| Column | Rule | Clamp |
|---|---|---|
| dmg_mult (cut/pierce) | `0.75 + 0.30 edge + 0.15 hardness_n + 0.05 density_n` | 0.6–1.25 |
| dmg_mult (blunt) | `0.70 + 0.35 density_n + 0.10 hardness_n` | 0.6–1.25 |
| durability_mult | `0.3 + 1.2 toughness (1 − brittle) + 0.2 hardness_n` | 0.25–2.0 |
| mass_mult | `density / reference(part role) × 0.97^folds` | 0.3–2.5 |
| armour_mult | `0.70 + 0.25 hardness_n + 0.25 toughness − 0.20 brittle` | 0.6–1.3 |
| value_mult | `(0.5 + lustre) × tier_mult × quality value × quirk multipliers` | |
| **power cap** | final light damage ≤ base × 1.40 × `crafting.power_cap`; durability ≤ base × 3 | |

## 5. The process matters

### 5.1 Heat sources (`processes.json → heat_sources`)

| Token (theme noun) | Max °C (base + bellows) | Control | Evenness | Impurity | Transfer | Note |
|---|---|---|---|---|---|---|
| `hs.wood_fire` (wood fire) | 900 + 150 | 0.9 | 0.45 | 0.02 | — | cannot work iron without bellows; fine for bronze, silver, gold and cooking |
| `hs.charcoal` (charcoal forge) | 1100 + 250 | 0.9 | 0.70 | 0.01 | — | the default |
| `hs.coal` (coal forge) | 1200 + 300 | 0.8 | 0.60 | 0.12 | — | hot but sulphurous; flux it |
| `hs.peat` (peat hearth) | 850 + 150 | 0.95 | 0.55 | 0.05 | — | barely works bog iron; perfect smoke for eels and malt |
| `hs.dung` (dung fire) | 800 + 150 | 0.95 | 0.50 | 0.04 | — | steppe and tundra |
| `hs.volcanic_vent` (fire-vent) | 1250 | 0.5 | 0.50 | 0.15 | heat +0.05 | free, wild, sulphurous; forgefolk flux with lime |
| `hs.ember_core` (ember-heart hearth) | 1450 + 100 | 0.8 | 0.80 | 0 | heat +0.12 | a looted elemental heart; 3 forgings per core |
| `hs.monster_breath` (dragonfire) | 1700 | 0.4 | 0.35 | 0 | heat +0.25 | the hottest and least even fire: a legend or a puddle |
| `hs.magic_flame` (witchfire) | channelled `forge_breath` spell: +160 per pulse, cap 1500 | 1.0 | 0.95 | 0 | resonance +0.08 | **is** MAGIC's `forge_breath` (rank 4, M9): its Will cost (10 per pulse) and its legality class (utility) apply, nothing extra |
| `hs.profane_fire` (corpse-fire) | 1100 | 0.7 | 0.60 | 0.03 | sanctity −0.20, rot +0.10 | illegal under feared/banned |
| `hs.holy_flame` (altar flame) | 1000 + 200 | 0.9 | 0.70 | 0.01 | sanctity +0.12 | needs a consecrated hearth (sanctity ≥ 0.4 cells) and the temple's consent |
| `hs.solar_lens` (sun-glass forge) | 1200 | 0.85 | 0.85 | 0 | lustre +0.03 | a lens array focusing daylight (crystal_barrens, oasis): clean and even, dead at night and under cloud ≥ 0.5 |

**Stations gate fuels** (`processes.json → stations[].heat_sources`; `hs.*.stations` is derived from it). Peat and dung burn only at a campfire, hearth, kitchen, smokehouse or **bloomery** (the village smith's bloom hearth: smelts and forges, station score 0.30), never at a forge, so no peat or dung smith forge-welds steel. A forge (0.50) burns wood, charcoal, coal, an ember core or a solar lens; a guild forge (0.85) charcoal, coal or an ember core; the vent forge only the vent; the temple forge only holy flame. Dragonfire, witchfire and corpse-fire work at any forging station (the creature or the caster is the fire). Each station has a `since` milestone: campfire, hearth, kitchen, oven, smokehouse, bloomery, forge and knapping stone at M7; guild, vent and temple forges, brewhouse and alembic at M9; workbench, loom, dye vat, kiln, glass furnace and tannery are reserved for M13.

**Tie to MatterSim (player side).** The hearth is a real MatterSim brick. Fuel cells use the fuel material's `burn_temp` (charcoal 1100, coal 1200, peat 850, dung 800; requested base materials). Bellows raise it while you pump (MAGIC's requested `push_gas`, or a small `bellows` op). The workpiece's temperature is `sample()`d at three probe points every 0.25 s. **Peak** is the maximum held for at least 2 s. **Evenness** is `1 − (Tmax − Tmin)/Tmax` across the probes. The glowing bar is drawn with MatterSim's own hot-cell colouring, so you judge heat by colour, as smiths do. If the fire cannot reach the metal's window ("not hot enough"), the bar will not shape: star iron needs 1250 °C, which a charcoal forge barely reaches with good bellows. That gating is the BOTW-style reason to hunt an ember core or bargain with a drake.

**Control.** NPCs and previews hold heat at `target = lo + 0.6 (hi − lo)`. Wild fires overshoot by `(max − target) × (1 − control × (0.5 + 0.5 skill))`. A vent or dragonfire in unskilled hands burns the steel.

### 5.2 Quench, temper, time, tool, skill, station

| Quench | Severity | Transfer | Tell / hazard |
|---|---|---|---|
| `q.air` | 0.10 | — | scale-dark |
| `q.water` | 0.80 | — | steam puff; a **deterministic** hairline crack (brittle +0.05, a dark line on the blade) when post-quench brittle > 0.30 and evenness < 0.6. The preview warns; no dice |
| `q.brine` | 0.95 | resist −0.05, water +0.05 | harshest; the coast's quench |
| `q.oil` | 0.45 | toughness +0.05 | **flares**: lamp oil ignites at 180 °C (MatterSim). In a thatched smithy the flare carries your blame slot, so a fire is your Deed (P1) |
| `q.fat` | 0.40 | toughness +0.05 | the kitchen-smith's quench |
| `q.blood` | 0.60 | sanctity −0.08, rot +0.03, **half the bled creature's essence** | drake blood makes a hot blade. A person's blood is Desecrate; a notable's blood names them in the item's history |
| `q.holy_water` | 0.80 | sanctity +0.25 | sanctity motes rise (MatterSim boil_into); a priest notices the waste |
| `q.profane_water` | 0.80 | sanctity −0.25, rot +0.08 | illegal under feared/banned |
| `q.snow` | 0.70 | cold +0.08 | only below 0 °C or with a frost reagent |
| `q.spring_water` | 0.80 | resonance +0.05 | from a ley spring |

**Temper** bands are none / straw / bronze / blue / grey (k = 0, 0.35, 0.55, 0.75, 0.90), and each is also a curated palette variant. Over-tempering shows as the colour running into the next band. **Time:** soaking under the ideal time costs evenness; soaking over twice the ideal costs purity, and decarburises steel (edge −0.03 per extra 5 minutes); each fold costs one heat and 3 % mass. **Tool:** a masterwork hammer is 20 % of precision, and a rock hammer caps precision at 0.6. **Skill:** in `standard` complexity, the player's hammer-timing score is blended 50/50 with the character's skill. **Station** (campfire 0.10 … guild forge 0.85) adds to quality and gates methods.

## 6. Worked examples (`examples.json`)

### Example A: a fen arming sword

**Inputs:** bog iron 15/16 + silver dust 1/16. **Process:** charcoal forge with bellows, oil quench, straw temper, 3 folds, skill 40, common hammer (0.5), forge.

```
heat     source max 1275 C, held at 1140 C, window 850-1200 (in window), evenness 0.70  -> W 0.88
mix      density 7.60  hardness 0.90  brittle 0.25 (wl)  resist 0.15  edge 0.50  toughness 0.45  purity 0.45
dust     silver 1/16 = half of max_share 1/8 -> sanctity +0.10, lustre +0.06, resonance +0.05, toughness -0.02
fuel     charcoal impurity -0.01
folds 3  purity 0.44 -> 0.54
quench   oil: hg = 0.35 x 0.45 x 0.35 = 0.055 hardness; brittle +0.028; toughness +0.05 x uptake 0.60
temper   straw k 0.35: brittle x0.79, toughness +0.04
precision p = 0.20(0.88) + 0.60(0.40) + 0.20(0.5) = 0.516 -> edge 0.511
TABLE    density 7.60 hardness 0.95 brittle 0.22 resist 0.15 sanctity 0.10 toughness 0.51 edge 0.51
         purity 0.54 lustre 0.31 resonance 0.20 essence{water 0.09}
quality  0.15(0.88)+0.40(0.516)+0.20(0.538)+0.15(0.50)+0.10 = 0.62 -> q 158 (common, two points under fine)
```

**Item card:** *cold-short rust-prone bog-iron arming sword, oil-quenched and straw-tempered*. Damage ×1.04 (light cut 18 → 18.7), durability ×0.89 (357 hits), 1.01 kg, value ×1.46. **Quirks:** `cold_short` (below −5 °C it gets brittle +0.25, so the brittle rule can shatter it) and `rusts_fast`. **Palette:** the `metal.bog` ramp in the straw variant over the blackened oil scale, a lit-shade edge row, and about one silver fleck per 24 blade voxels at positions given by `hash3(look_seed)`. Guard and pommel are bronze (bright), the grip is bog oak with a leather wrap. **Shape:** straight taper (workability 0.70 rules out *leaf*; edge 0.5 rules out *needle*), with a fenfolk bar guard and disc pommel. **Journal near miss:** "The silver almost took." Sanctity 0.10 is within half of the holy_edge threshold of 0.20.

### Examples B–G (full cards in `examples.json`)

| # | Inputs and process | Result | Lesson |
|---|---|---|---|
| B | as A but silver 2/16, **holy-water** quench, **blue** temper | sanctity 0.36 → **holy_edge** (×1.35 vs undead, a warm glint voxel); brittle 0.19; q 158 | the medium matters as much as the dust |
| C | bog iron, **peat** hearth, water, no temper, skill 25, bloomery (a poor fen village knife) | peak 944 (barely in window); brittle 0.34; q 127 common; cold_short + rusts_fast | the regional baseline |
| D | bloom iron 11/16 + deep iron 2/16 + carbon 2/16 + lime 1/16, **coal** + lime flux, brine, straw, 8 folds, pattern weld, skill 85, guild forge (longsword) | carburised t 0.85 (steel); purity 0.83; edge 0.79; dmg ×1.16 (21 → 26.3); 638 hits; q 219 **fine, 5 points from masterwork**; pattern_bloom | flux cancels coal's sulphur; a master still needs a better hammer for masterwork |
| E | star iron 15/16 + ember dust 1/16, **dragonfire** measured 1590 °C at evenness 0.42, **drake blood**, blue (greatsword) | heat essence 0.35 → **ember_veined** + pattern_bloom; dmg 28 → 34.8 (under the 39.2 cap); 911 hits; value ×4.4 | exotic needs exotic inputs, and dragonfire is hard to hold |
| F | obsidian, knapped (no fire) | edge 0.99, brittle 0.92 → **razor** + brittle_warning; 0.13 kg; dmg ×1.21; durability ×0.51 | cold methods skip heat entirely |
| G | copper 14/16 + tin 2/16, wood fire + bellows, water, 4 hammer passes (spear) | bronze snap weight 1.0; window 600–850, held at 840; q 166 fine; no quirks | quenching barely matters for bronze; workability makes it forgiving |

## 7. Bounding and balance

The owner's worry is unbounded or stagnant state. Crafting is bounded in four layers:

1. **Input space.** At most 5 inputs per item, 3 per part, 1 additive per part. Shares come in 1/16 steps; temperatures in 25 °C bands; there are 12 heat sources, 10 quench media, 5 tempers and 0–12 folds. The recipe space is finite and enumerable: the **craft key** (a u64 hash of the quantised inputs and process) identifies it, and identical keys stack and share a mesh.
2. **Property space.** Every axis is clamped. Essence is soft-capped at an asymptote of 0.6 (e.g. ember dust saturated + dragonfire + drake blood only reaches 0.35). Sanctity is capped at ±0.6. Additives saturate at `max_share`, and past it they *reduce* purity and raise brittleness. More is never better, and the journal tells you so.
3. **Stat space.** Combat multipliers are clamped (§4). There is a hard ceiling of 1.40 × base damage (`crafting.power_cap`) and 3 × base durability. Quality bands reuse combat's table, which tops out at ×1.15 damage. **Legendary power comes only from history** (the sword that killed a king, through Item.history and grammar) and from the reserved enchant slot, never from a recipe.
4. **Quirk space.** 22 quirks, at most 2 per item (`crafting.max_quirks`), at most one from the sanctity group, chosen by priority. Quirk effects are seeds for existing ops (add_heat 120 °C, discharge 40), so MatterSim's own guardrails (cell caps, brick budgets) apply.

**Tiers and scarcity.** Tier 1 is local (bog iron, bloom iron, copper, flint, common woods). Tier 2 is regional or traded (steel, deep iron, silver, obsidian, chitin). Tier 3 is rare and quest- or loot-bound (star iron, gold, crystal, drake scale, heartwood). Tier-3 inputs come from World-tier stocks (lairs, hoards, omen injector craters), so the economy limits them, not a drop rate. **No recursion:** reforging an item smelts it (−10 % mass) and re-derives it from scratch, and quirks never carry over. **Balance target:** a well-made regional blade is ×1.04–1.10. Crafting's reward is identity (look, quirks, history), not power creep.

## 8. Voxel item generation (`parts.json`)

**Conventions (from `spikes/rig/combat/weapon_kit.gd`).** One `VoxelVolume` per item at 1/16 m. The grip sits at the origin, the blade or haft runs along +z, and the striking edge faces −y. The markers `Base` and `Tip` (the swept hit segment) and `GripL` (two-handed) are computed from the part layout, so `HitSweeper`, `Hurtbox` zones and the first-person `ViewModel` work unchanged. Total length = reach_m × 16 × 0.95 (polearms × 0.8).

**Assembly by operations, never raw voxels (STYLE_RULES §0).** Layouts: blade = pommel → grip → guard → blade; heavy = butt → haft → head; polearm = butt → haft → socket → head; bow = limbs + grip; shield = board + rim + boss. Each part template is a short list of ops: `extrude_profile`, `bevel_edge`, `fuller`, `tip_shape`, `wrap`, `cap`, `socket`, `binding_rings`, `pattern_overlay`, `condition_overlay`.

**Shape variants come from the property table.** Each variant has affinities to axes. `score = Σ affinity × value + log(culture weight) + 0.1 × bell(content.variety)` on the planner stream `crafting.look`; the highest score wins, with ties broken by index.
- Blade profiles: straight_taper, leaf (soft workable alloys → bronze-age swell), fullered (needs precision ≥ 0.75), broad (what a novice or a poor fire makes), needle, scalloped (knapped glass), curved (culture only), slim (featherweight), broad_taper.
- Guards: bar, disc, lobed, crescent, swept, none.
- Pommels: disc, nut, wheel, ring, stone (the one allowed glow voxel), skull (dark-layer cultures).
- Heads: bearded, wedge, flanged, knobbed, leaf, bodkin, winged.

**A worked selection.** The same craft made by a fenfolk smith gets a bar guard and disc pommel; made by a fjordfolk smith it gets a lobed guard and nut pommel. A player who has learned a master's style can pin it.

**Palettes are curated, never computed (STYLE §3.1, N6).** Each part takes its dominant input's ramp (`palettes.json`: 4 shades, lit → dark, the same order as the `people` kit used by `weapon_kit.gd`). The process picks a curated **variant** of that ramp: blackened (oil), grey (water), straw, bronzed, blued, grey (tempers), gilt (holy water), rust_dark (blood), frosted (snow), bruise (profane), verdigris and tarnish (age). A second input at 1/16 or more adds a pattern:
- **flecks**: dust, where `hash3 < share × 0.5`, capped at 8 % of voxels;
- **banding**: folds with two metals, period `max(2, 8 − folds/2)`;
- **veins**: essence additives, a `value_noise` line with at most 3 glow voxels (STYLE §3.4);
- **inlay**: a technique; 3–6 voxels on the ricasso.

The −y edge row always takes the lit shade, as the reference does. Condition overlays: notches (worn), missing voxels (damaged, from combat's durability states), rust/verdigris/tarnish by corrosion step, char on burned grips. Budget: at most 4 ramps plus 1 accent per item, at most 3 glow voxels.

**Rig and viewmodel compatibility.** The world-space weapon is what hits. The FP `ViewModel` draws the same mesh at scale 0.42 on layer 12. Hard caps keep generated items under the 15 % screen-coverage limit that RIG.md measured: one-handed blade width ≤ 3 voxels (+1 guard), heads ≤ 7 × 5. The contact-sheet lint runs `ViewModel.coverage()` on every generated item.

**Armour.** Pieces are 1-voxel-proud shells over the rig's 15 part volumes (`rig_parts.gd`), form-shaded with the N2 light rule, with a darker trim row at each edge (N5) and rivets as single J5 accents. Mail is a 2-shade checker of the metal ramp (never per-voxel noise, J4). Scale is offset rows with a darker bottom voxel. The armour ramp counts toward the figure's ~6-group budget.

**Caching.** An `ItemLook` plan is keyed by (craft key, condition bucket). Volumes are at most 7 × 12 × 40, so generation is well under 2 ms.

## 9. Cooking (`cooking.json`, `cuisines.json`)

**Ingredients by biome.** There are 49 archetypes, such as `grain.hardy`, `fish.fatty`, `spice.hot`, `monster.ember_flesh` and `reagent.dream`. Each has a food block (nutrition, fat, moisture, the six flavours sweet/salty/sour/bitter/savoury/pungent, toxicity, potency), `spoil_days`, a `cook_window_c`, an essence and its biome sources. The theme names them by region: `fish.fatty` is eel in the fen, salmon in the taiga and herring on the coast; `milk` is mare's milk on the steppe and reindeer milk on the tundra. A world with 37 biomes needs no 37 ingredient lists.

**Methods** are physics:

| Method | Physics |
|---|---|
| roast | 180–260 °C |
| boil | blends flavours; extracts essence into the broth, the same physics as alchemy's decoction |
| fry | 160–190 °C. Fat over 190 °C on a real hearth is a **grease fire** with the cook's blame slot |
| bake | needs an oven |
| smoke | real smoke cells in a smokehouse; the fuel flavours it: peat smoke adds bitter and pungent, which is why fen eels and moor whisky taste of it |
| dry | rate from biome ambient and humidity; fails in fen and jungle |
| salt | cure; spoilage ×0.1 |
| ferment | 10–30 °C for days; sour, potent, alcoholic; a dirty vessel spoils the batch |
| distil | spirits ignite low, so a still fire is a real fire |
| steep | tea and tisanes |

**Doneness** compares the core temperature (MatterSim sample of the pot or spit) with each ingredient's window: underdone (raw toxicity stays: undercooked meat 0.2, raw beans 0.15), done, overdone, or burnt (smokes, bitter +0.4).

**Dishes** are templates with slots: stew, roast, pie, bread, flatbread, porridge, dumpling, skewer, cured, sausage, ferment, soup, sweet, the feast centrepiece, and seven drinks. Quality is `0.35 harmony + 0.20 doneness + 0.20 precision + 0.15 freshness + 0.10 station`. **Harmony** is the distance from the eater's culture flavour target (`cuisines.json`): a fenfolk eel pie delights a fenfolk and puzzles a wellfolk. Cooking for a companion uses *their* cuisine.

**Buffs** (one meal slot and one drink slot):

| Buff | Effect |
|---|---|
| fed | stamina regen |
| warming | offsets combat's **cold rule** by 10 + 30 × heat °C: northerners eat pepper stew before a fight in mail |
| cooling | offsets the hot-climate rule |
| hearty | max stamina |
| fortified | poise |
| clear_head | Will regen (tea) |
| bracing | spirits: courage and speech up, parry and accuracy down, drunk sway |
| soothing | wounds and sleep |
| visions | Mind casting (dreamcap) |

Eating the same template 3 times in 2 game days halves its buff (palate fatigue, P4). With `player.needs = off`, food rewards but is never required (GAPS G-5: cooked-food buffs work at every needs setting).

**Spoilage** is closed-form. Freshness decays linearly by `spoil_days`, a temperature multiplier from biome ambient (cellar 10 °C, ice house 0 °C) and a container multiplier (salt box 0.2, crock 0.6), and is computed only when the item is looked at, never ticked. The states are fresh, stale, turning and spoiled; a spoiled item uses the `food.spoiled` palette variant and attracts the flies critter. Sickness is one draw on the sim stream `CRF_Feast` keyed by the **eater** (entity = eater, key = the eater's meal serial): eating is a journaled `eat` command, so replays and every client agree (MULTIPLAYER_READY rules 2–4). NPCs never roll; settlements use the abstract food-security model.

**Regional cuisine** comes per culture (`cuisines.json`): staples, fats, method weights, a flavour target, signature dishes, a drink, a feast holiday and centrepiece, a hospitality custom and taboos. Examples: fenfolk smoked eel, eel pie and peat-dark ale at the Eel Fair; steppe riders' borts, buuz and kumis with a fish taboo; wellfolk bread-and-salt that binds host and guest with an oath bond for 3 days; hedgefolk, where thanking someone for food creates a debt bond. Staples are re-filled from local availability, weighted by `culture.biome_adaptation`.

**Feasts as social events.** A feast is an Event (requested kind `Feast`) with the host as agent and guests as witnesses, so it travels as Facts. Its quality is `Q = mean dish quality × variety × abundance × hospitality fit`. Each guest's opinion of the host moves by `round(Q × 120 × (1 + Generous/200 + Kind/400) × 0.5^n)`, where n is the number of the same host's feasts that guest witnessed in the last 30 game days (read from the guest's own Facts, so no new state). The host gains fame × 0.5^m for m feasts in the last 30 days. Greedy guests notice the cost. A feast every night buys nothing after the third. A feast with Q ≥ 0.8 spawns a rumour ("the finest feast since…"); Q < 0.3 spawns mockery. A spoiled dish sickens guests (`CRF_Feast`, one draw per guest keyed by the guest, event `FeastSickness`). Rivals seated together may brawl (Hot). A deliberate poisoning is the `Poison` deed. **NPC holiday feasts are abstract:** `Q_npc` comes from food security, the profile's cuisine quality and luxury stock, and scales the holiday's existing mood effect. No dishes are simulated. Player verbs: host a feast, bring a dish to a holiday, cook for a companion, poison a dish.

## 10. Alchemy (`alchemy.json`)

The pipeline is the same, and effects are MAGIC substances. A potion is `base` (water, spirit, oil, holy water or milk) + up to 4 inputs, processed by steep, decoct, distil, calcine, ferment or sublime. Each process sets extraction and concentration: distilling concentrates ×1.6 and risks a still fire; calcining grave dust releases real `rot_fumes`. Essence is `essence_soft(Σ share × essence × potency × extract × concentrate)`. The dominant substance decides the family, and a second one at ≥ 0.5 × the first adds a side effect. Bitter herbs cut toxicity. Volatility ≥ 0.6 makes a thrown flask burst at 1.5 × radius.

**Delivery** (drink, throw, coat, burn) maps each substance to existing ops and statuses:

| Substance | Throw (with the thrower's blame slot) | Drink | Coat |
|---|---|---|---|
| heat | lamp_oil + add_heat (fire flask) | warm, or fire breath (a cone of ember_motes) | ember oil |
| cold | add_heat −300 (rime_ice bridges) | cool, frost skin | rime oil |
| charge | discharge 60 | quickened | storm oil |
| water | spring_water r3 (douses, soaks) | water breathing | — |
| earth | conjured_stone r1 | stoneskin | — |
| rot | rot_ooze r2 (corrodes armour) | poison (a Poison deed if fed to someone) | venom |
| sanctity | sanctified_water (holy water flask) | blessed | `treat.blessed` |
| healing | — | regen 1 + 4e/s; stops bleeding (herb.bitter, troll blood) | salve |

*Dependencies:* `air` (featherfall, `push_gas` bursts) is an essence axis that MAGIC has **requested** but core does not have yet; rows carrying air essence are inert until it lands. `healing` is an alchemy-only effect family driven by ingredient hooks, **not** a MAGIC substance.

Coatings are the treatments in `gear_materials.json`, which is where forging and alchemy meet. Caps: potency 0.6, 2 effects, one active potion per family, and doubled toxicity on overdose. Legality follows the dominant substance's class through MAGIC `legality.json`. NPC apothecaries sell one regional remedy and one coating from their profile.

## 11. NPC side: regional output profiles (`npc_profiles.json`)

**The abstraction.** Each settlement holds one `CraftProfile`: 8 product classes (blade, heavy, polearm, armour_metal, armour_soft, bow, staple_dish, remedy). Each product holds a craft key, a quality, the combat stats, a look and up to 2 quirks, plus `cuisine_quality`, in roughly 400 bytes. It is computed by running **the same derivation once** with representative inputs:

- the settlement's top resource token mapped to a material (`bog_iron` → bog iron, `silver` → silver dust on bloom iron, `ore` → deep iron, `copper` → bronze, `obsidian` → knapped obsidian), else the cheapest import on a road within 3 days;
- the biome's default fuel from **the single `biome_fuel` table** (`npc_profiles.json`; STRUCTURES reads it and keeps none of its own): peat in fen, moor and salt marsh; dung on steppe, savanna, tundra, desert dunes and glacier; vents in ashlands and obsidian fields; coal in underdeep, alpine, karst, badlands and coastal cliffs; solar lenses in crystal barrens and oasis; wood in deepwood, jungle, mangrove and fungal forest; charcoal elsewhere;
- the station the settlement's smithy resolves to (STRUCTURES §9.3: tier from wealth, condition and guild), which must be legal for that fuel (peat and dung mean a bloomery);
- the culture's smith tradition for quench, temper, folds and technique, overridden by biome custom (coasts quench in brine, the frozen north in snow, witchwood in blood);
- the best local artisan's skill (or 30 + 10 × tier).

It is recomputed only when an input changes: founding, a resource strike or exhaustion, a trade route opening or closing, the best smith dying or improving by 20 points, a majority culture change, or decade compaction. That is a handful of fx evaluations per settlement per change, with **no per-tick work, no per-item simulation and no growing state**. Tie-breaks draw on `CRF_Profile` (entity = settlement, key = rev), scaled by `crafting.regional_spread`.

**Use.** NPC loadouts (COMBAT §16) draw material and quality from the profile instead of `wealth_material` (wealth tier adds −40 … +50 quality). Shops stock it, loot from a caravan carries the *origin's* profile, and price boards show a quality column ("fen blades: cheap, soft"). That column is a **rank** against the world's profile median (quintiles: cheap, plain, sound, good, prized), not the absolute combat band, so a 158-versus-160 difference never flips a word; item cards keep the absolute band. **Family signature:** every biome family's smiths leave one guaranteed look mark on profile items (wetland blackened, cold frosted, volcanic glowing veins, temperate an inlay, arcane flecks, dark bruise…; `family_signature`), so regions read apart at a glance even where the numbers are close. Regional quirks create demand: holy-edged alpine blades sell at ×1.5 near necropolis, blight and warscar biomes.

**Reference table** (`ref_blade`, the one-handed straight blade, per biome with its homeland culture; all 37 are in the file, regenerated with the single fuel table and station gating):

| Biome | Culture | Metal / fuel / station / quench | q (band) | Quirks | Look (+ family signature) |
|---|---|---|---|---|---|
| fen | fenfolk | bog / peat / bloomery / oil | 149 common | cold_short, rusts_fast | metal.bog straw, bar guard, disc pommel; variant blackened |
| alpine | clanfolk | iron + silver dust / coal / forge / water | 160 fine | holy_edge | metal.iron bronzed, crescent guard, wheel pommel; variant bronzed |
| ashlands | forgefolk | bloom + sulfur / volcanic_vent / vent_forge / brine | 167 fine | brimstone_reek | metal.iron blued, bar guard, stone pommel; pattern veins |
| crystal_barrens | forgefolk | bloom + crystal dust / solar_lens / forge / brine | 182 fine | - | metal.iron blued, bar guard, stone pommel; pattern flecks |
| necropolis_plain | goblin_warren | bloom + grave dust / charcoal / bloomery / profane_water | 150 common | grave_touched | metal.iron bruise, none guard, skull pommel; variant bruise |
| taiga | fjordfolk | bloom / charcoal / forge / brine | 163 fine | - | metal.iron blued, lobed guard, nut pommel; variant frosted |
| steppe | steppe_riders | bloom / dung / bloomery / fat | 146 common | - | metal.iron straw, crescent guard, ring pommel; variant straw |
| deepwood | hedgefolk | bloom / wood_fire / bloomery / blood | 146 common | - | metal.iron straw, none guard, nut pommel; pattern inlay |
| redrock_canyon | wellfolk | copper / charcoal / forge / oil | 154 common | - | metal.copper blued, crescent guard, stone pommel; variant straw |
| underdeep | goblin_warren | deep / coal / bloomery / blood | 154 common | - | metal.deep rust_dark, none guard, skull pommel; variant rust_dark |

Stats differ modestly (dmg ×1.04–1.10, durability ×0.91–1.24, quality 144–182) while looks differ by family signature, ramp, guard and pommel, and 5 of 37 biomes add a regional quirk. That is the intended balance: a region is recognisable at a glance without being a power ladder.

**Resources drive skills and personality** (`resource_tendencies`). Each resource token carries a trait nudge (the 8 axes in SIM_CONTRACT order), role multipliers and skill means. Examples:

| Resource | Trait nudge | Roles / skills |
|---|---|---|
| ore | Bold +3, Honest +2, Loyal +2, Hot +2 | miner ×2, craft +10 |
| bog_iron | Content, Loyal, Calm −3 | patient fen smiths |
| silver, spice, pearls | Greedy +4, Ambitious +3 | merchant |
| salt | Greedy +3, Calm | merchant |
| fish | Bold +2, Pious +2, Calm | fisher ×2 |
| wine, whisky | Generous, Hot +3 | |
| herbs | Kind +3, Pious +2 | healer, alchemy +10 |
| reagents | Deceitful −3, Profane −3, Ambitious | |
| funerary | Pious +4, Loyal | gravedigger |
| salvage | Cruel, Deceitful, Greedy, Hot | criminal |
| horses | Bold +4 | riding +10 |

At genesis, `t = clamp(culture_mean + resource_nudge + bell(...))`. The nudge is a weighted sum over the settlement's top 3 resources, scaled by `crafting.resource_personality` and clamped to ±10 per axis. It is deterministic (no new draw; the bell is the existing `GEN_Traits`). This is the owner's "land and resources shape people's skills and personality", done as one bounded additive term rather than a simulation. **This is the only resource → person term**: GAPS G-44 keeps only the hardship imprint (famine, war, plague at birth).

**How the player sees it (P3).** A ±2–4 trait nudge under a ±25 bell is invisible on its own, so it is flavour. The visible surfaces are the **role multipliers** (who you meet: a salt town is thick with merchants, an ore town with miners and smiths), the artisans' **skill means** (better local goods), and **resource barks** ("Patience is in the peat").

## 12. Discovery and progression (`knowledge.json`)

- **Properties start unknown** (`crafting.discovery`: open / journal / hidden). They are revealed as you go: by handling (weight), by use (20 hits gives hints of hardness, toughness, brittleness and edge), by crafting (axes the craft changed: hinted after 1 craft, known after 3), with assay tools (touchstone for noble purity, lodestone, candle for ignite, taste for flavour and toxicity), by a master's lesson, from books (which can be wrong when the author was Deceitful: a FABRICATED fact with an author Person), by salvage (smelting reveals inputs but not process), and by **observation** (watch an NPC complete the same craft 3 times, as in MAGIC §10).
- **Experimentation journal.** Every craft logs its key, inputs, process and card, plus **near misses**: quirk conditions missed by ≤ 0.05 (or by half the threshold for sanctity and essence) get one line naming the axis and direction ("the silver almost took; a harsher quench or more dust"). The first appearance of a quirk, alloy or technique gives +2 skill and a "You discovered: …" line. Any entry can be saved as a **Pattern**, written into a blank book (you become its author; NPCs who read it learn it as a Fact with you as source), or used for NPC commissions.
- **Techniques and perks** (verbs, GAME_PLAN §4.9):
  - 25: carburising, inlay, assaying by eye;
  - 50: pattern welding, differential hardening (both taught by fjordfolk and forgefolk masters);
  - 75: essence infusion (uptake 1.0), sublimation, fermentation control;
  - 100: maker's mark (your masterworks carry a "made by you" Fact; forgefolk give you a craft-name), a signature dish (counts double at feasts), a named elixir.
- **Masters** are NPCs with skill ≥ 60 and a repertoire drawn once on `CRF_Repertoire`. Honest masters teach truly; a Deceitful master holds back one rule, and the journal later says "he lied about the oil". Apprenticeship is a requested Situation kind. Two masters of opposed traditions (oil versus brine) in one town are a feud seed.
- **Skills.** Proposal: keep `craft` and add `cooking` and `alchemy`. Fallback if the lead keeps 18 skills: cooking uses `craft` at ×0.5 XP, and alchemy uses `lore`. XP rewards quality, novelty and tier; practice alone caps at 40, as in MAGIC.

## 13. Inventory model (`inventory.json`)

- **One item model.** Commodities (goods and ingredients) are stacks with no identity, keyed by (id, freshness state, quality band), and never entities. Everything else is an item record: ~40 bytes (craft key, quality, look seed, condition, maker, origin, made tick, owner of record). Loot, shop stock and NPC kit are records whose craft key is built from the origin settlement's CraftProfile representative inputs; uncrafted class kit uses the class-default key. GAPS G-30 (inventory) and G-54 (loot) use this record; there is no separate item base catalogue.
- **Where records live.** Unpromoted records live in a **per-player item ledger**: host-authoritative, keyed by player id, serialised by the same versioned delta encoders as saves (MULTIPLAYER_READY rules 6 and 9), outside the Chronicle state hash.
- **Promotion is bounded** (the owner's worry about unbounded state). Crafting alone never promotes. An item becomes a Chronicle Item entity (SIM_CONTRACT §6.10) only when it matters to someone else:
  - it is the **instrument of a Deed** (promoted at Deed submission, so the Event can name it);
  - it **leaves a player's hands** into the world (sold, given, dropped and taken, stolen) and is fine or better, masterwork or quirked;
  - it is given to or taken from a notable;
  - a quest names it;
  - it is an heirloom older than 30 years.

  **Caps:** at most `crafting.promoted_cap` (default 64) promoted items whose last link is a given player, and at most `crafting.settlement_item_cap` (default 8, GAPS P8) held by NPCs per settlement. Over a cap, the least recently referenced item that no live Event, quest or notable names is demoted back to a record (its EventIds are kept). Items named only by compacted events demote at decade compaction. The entity table is therefore bounded by players × cap + settlements × cap + live Deeds. **Stats are never stored**: they are recomputed from the craft key, so the record stays tiny and reproducible.
- **Physical properties.** Weight comes from base mass × mass_mult, or density × volume; soaked items add weight (the gear soak rule). Volume comes from the part bounding box or per-good unit volume. Long items (> 1.2 m) are bulky and go on the back slot. Total weight feeds combat's `load_frac`.
- **Containers.**

| Container | Capacity | Notes |
|---|---|---|
| belt pouch | 1.5 l | quick access, 0.5 s |
| satchel | 8 l | |
| pack | 35 l | 2 s to reach; you cannot fight while doing it |
| quiver | | ammo |
| bandolier | | potions and thrown weapons, quick access |
| oilskin bag | | waterproof |
| salt box | | spoilage ×0.2 |
| crock | | spoilage ×0.6; fragile |
| iron box | | fireproof, lockable |
| false bottom | | concealed (a search rolls against Wits) |
| chests, barrels, crates | | world objects made of MatterSim cells: fire and flood reach their contents by flags |

  Containers nest at most 2 deep. Taking from a container you don't own is Theft (ItemLedger attribution).
- **Condition.** Durability (combat states sound, worn, damaged, broken), corrosion steps, dents, soak, a burned flag and freshness. Repair is a smith's service priced from their profile and adds a history line; a broken item can only be reforged.
- **Provenance.** Maker, origin, materials (from the craft key) and a history of EventIds (kills, owners, thefts, repairs). Deeds name items as instrument actors. The artifact name grammar reads history first ("the blade that killed King Aldo in 212"), then quirks, maker and material. Stolen goods (owner of record ≠ holder) sell to fences at ×0.5, and the owner recognises them on sight.
- **Requested Item fields:** `craft_key u64`, `look_seed u32`, `quirks u8[2]` (so `crafting.max_quirks` is capped at 2), `origin`, `made`, `condition` (+ corrosion and flags), and `freshness`.

## 14. P3 ledger: how each variable is seen

| Variable | Surface |
|---|---|
| heat / peak | bar glow colour (MatterSim hot-cell colour); "not hot enough" line; burnt scale |
| evenness | patchy glow; uneven temper colours |
| quench medium | steam (water), flare (oil), motes (holy water), frost (snow); palette variant |
| temper | the colour band on the blade (straw, bronze, blue) |
| folds / pattern | visible banding; the piece gets smaller |
| additives | flecks, veins, smell (brimstone) |
| quirks | each has a tell (quirks.json); items announce them on the card and in grammar |
| purity / quality | maker's mark on masterwork (combat); price; the smith's bark |
| regional profile | the look of every NPC's weapon; price-board quality column |
| doneness / freshness | colour variants; smoke from burnt food; flies on spoiled food |
| harmony | eater's bark and companion approval |
| feasts | rumours, opinion changes, fame |
| resource personality | the role mix you meet (role multipliers), local skill in the goods, and resource barks ("Patience is in the peat"); the trait nudge itself is flavour |
| regional quality | the price-board rank word and the family look signature on every NPC blade |

## 15. RNG streams and knobs (requested; `_index.json`)

| Constant (proposed) | Registry | Side | Knobs | Use |
|---|---|---|---|---|
| `CRF_Variance` (0x0E01) | `crafting.variance` | sim | `crafting.variance` | the only randomness in a craft: quality bell. Entity = crafter, key = craft serial |
| `CRF_Profile` (0x0E02) | `crafting.profiles` | sim | `crafting.regional_spread`, `content.variety` | profile tie-breaks and representative skill. Entity = settlement, key = rev |
| `CRF_Repertoire` (0x0E03) | `crafting.lore` | sim | `crafting.lore_density` | masters' techniques; book contents. Entity = person, key 0 |
| `CRF_Feast` (0x0E04) | `crafting.feasts` | sim | `crafting.feast_impact`, `crafting.spoilage` | food sickness for any eater (the player's meals, feast guests): entity = the eater, key = the eater's meal serial; lean holiday feasts: entity = settlement |
| `CNT_ItemLook` (lead assigns; 0x0B0F requested) | `crafting.look` | planner | `content.variety` | shape-score jitter; flecks and veins use `hash3(look_seed)`. STRUCTURES withdrew its `CNT_Heraldry` request for the same number, so there is no collision |
| — | `crafting.local` | local | — | cosmetic only (sparks, sizzle, steam puffs). It never changes committed state: quench cracks are deterministic and food sickness is on `CRF_Feast` |

0x0E (CRF) is a new domain. The final numbers are the lead's call in DESIGN_DATA_INDEX, and `rng.salt.crf` joins the salt list.

**Knobs** (new group `crafting`):

| Knob | Values | Default | Tier | What it does |
|---|---|---|---|---|
| `crafting.complexity` | simple / standard / deep | **simple** | advanced, **per-player client preference** (MULTIPLAYER_READY rule 10) | simple auto-optimises the process; deep shows exact numbers. The default is revisited after the M7 hammer-timing playtest; it no longer takes a front-screen slot |
| `crafting.variance` | 0–2 | 1 | advanced | |
| `crafting.discovery` | open / journal / hidden | journal | advanced | |
| `crafting.spoilage` | 0–3 | 1 | advanced | 0 = never |
| `crafting.buff_strength` | 0–2 | 1 | advanced | |
| `crafting.power_cap` | 0.7–1.3, tested 0.9–1.1 | 1 | advanced | |
| `crafting.max_quirks` | 0–2 | 2 | advanced | capped by `Item.quirks u8[2]` |
| `crafting.regional_spread` | 0–2 | 1 | advanced | |
| `crafting.resource_personality` | 0–2 | 1 | advanced | |
| `crafting.lore_density` | 0–3 | 1 | advanced | |
| `crafting.feast_impact` | 0–2 | 1 | advanced | |
| `crafting.station_required` | bool | true | advanced | |
| `crafting.promoted_cap` | 16–256 | 64 | advanced | promoted Item entities per player before least-recently-referenced demotion |
| `crafting.settlement_item_cap` | 0–32 | 8 | advanced | promoted Item entities held by NPCs per settlement |

## 16. Requests to other owners (nothing here edits their files)

1. **SIM_CONTRACT:**
   - §4.3/§13.3: the CRF domain and its streams.
   - §6.10 Item: the fields in §13.
   - §6.4 Settlement: `craft_profile` side data.
   - §7.1 genesis: the `resource_nudge` term.
   - §17: `Chronicle.craft_preview` and the `craft` command.
   - EventKinds `Crafted` (masterwork only, or the first appearance of a quirk per player), `Feast`, `FeastSickness`, `TechniqueLearned`, `PatternWritten`; DeedKind `Poison`; command kinds `craft` and `eat`.
2. **schema.json:** the `crafting` group, the `crafting` system and the 14 knobs.
3. **Base material table:** charcoal, coal, peat, dung_cake, blood, tallow, spirits; the metal rows in `materials.json`; corrosion products `verdigris` and `tarnish`. MAGIC's requested `push_gas` doubles as bellows.
4. **COMBAT:** crafted items carry their own `matter_props` (the class rows stay as defaults for uncrafted kit). When crafting is on, `loadouts.json → wealth_material` reads the settlement profile.
5. **Palette owner:** append the ramps and variants in `palettes.json` (append-only, each declaring order and surface).
6. **QUESTS:** Situation kind `apprenticeship`; beat templates "the commission" and "the poisoned feast".
7. **GAME_PLAN §4.9:** skills `cooking` and `alchemy` (or the fallback); crafting is no longer "light in v1" but staged (§17).
8. **Content (buildings):** done in STRUCTURES v1.1: types list `st.*` ids, `_vocab.stations.kit_binding` names the furniture kits and `_vocab.station_resolution` the tier rule.
9. **MONSTERS:** creature essence for blood quench (drake heat 0.4, frost wyrm cold 0.5, storm roc charge 0.4) as a field on species.
10. **MAGIC:** the essence axis `air` (requested by MAGIC, not yet core); `hs.magic_flame` is bound to the `forge_breath` spell's cost and legality.

## 17. Rollout (shared with STRUCTURES, GAPS and GAME_PLAN §6)

- **M4:** no player crafting. The smith repairs as an NPC service; taverns sell meals.
- **M5 (loot with history):** registry, derivation and CraftProfiles drive loot, shop stock and loadout looks and stats; the per-player item ledger and bounded promotion; item cards.
- **M7 (inventory and equipment UI):** containers, condition and provenance; player forging and cooking in `simple` mode at campfire, hearth, kitchen, oven, smokehouse, bloomery and forge; the experimentation journal (per player id). The owner playtests the hammer-timing minigame here.
- **M9 (with magic depth):** `standard` and `deep` modes; alchemy and essences; the exotic heat sources (ember core, dragonfire, `forge_breath`, holy and profane fire, solar lens) and the guild, vent and temple forges; holy and profane quenches; coatings; feasts as player verbs.
- **M13 (breadth):** apprenticeships, books written by the player, NPC commissions (GAPS G-70), mount gear (G-73), enchanting (G-74), armour shells beyond plate, mail and scale, and the reserved stations for weaving, dyeing, pottery, glass, carpentry and tanning (G-71).

## 18. Open questions (my calls, revisit at M7)

1. **Hammer-timing minigame.** Is it fun? Until the M7 owner playtest answers, `simple` is the default and the minigame only counts in `standard`.
2. **Promotion caps.** Are 64 per player and 8 per settlement right for save size? Measured at M7.
3. **Bog iron's cold-short flaw** is realistic and gives the fen a story ("mind the frost"), but it could feel punishing in taiga campaigns. `crafting.max_quirks = 0` removes it along with everything else. A finer toggle may be wanted.
4. **Resource personality** is surfaced through role mix and barks, not trait numbers. If the M4 playtest still cannot feel "salt-town greed", raise the role multipliers before adding systems.
