# REALM cultures, names and lore

*Status: v1 draft, 2026-12-10. Data lives in `data/cultures/` (core-facing parameters: tags, roles, numbers) and `data/themes/fantasy/cultures/` (every noun: names, grammars, deity and holiday names, proverbs, myth and era text). This document explains both. It implements GAME_PLAN §4.11 `Culture { proportions, motifs, colours, layout, dress, values→content }`, §4.3 name styles, §4.5 culture-flavoured policies and governments, §4.7 per-culture magic legality, and the culture seeding step of §4.1 worldgen. Owner decisions honoured: #3 (whimsical places, dark places and events as a layer), #7 (cultures tie into the biome registry), #8 (fire customs and visible remediation).*

---

## 1. What a culture is, and what it is for

A culture is **data**, read by worldgen, Chronicle and the content planners. It never draws voxels and never draws its own randomness. It decides:

- **who people are**: mean personality (the <!-- count: cultures.traits -->8<!-- /count --> traits), quirk and role leanings;
- **what they are called**: a naming scheme and a phonotactic grammar, plus epithets earned from deeds;
- **what they build**: frame proportions, motifs, materials, colours and layout for `BuildingPlan` and `SettlementPlan`, adapted to the biome;
- **what they wear**: curated palette groups by wealth tier for `NpcLook`;
- **what they believe**: a pantheon generator seeded with fixed anchor deities;
- **how they live through the year**: holidays with visible effects on prices, mood, schedules and fire risk;
- **what they forbid**: government and policy leanings, crime severities, punishments, magic law by substance;
- **how they face fire and death**: alarms, bucket sources, firebreak habits, burial and execution sites;
- **how they remember**: calendar reckoning, chronicler slant and era names.

**Design test (P3).** Every field must show up within about ten minutes of play. Each culture file ends with a `p3_surfaces` list: the design-ledger entry for that culture. Section 13 collects them.

**Variety without depth for its own sake.** A culture has about 15 distinctive levers, not 150. A Fjordfolk village must be recognisable at a glance: long low halls, beast-head finials, turf roofs, patronymics. Change one culture's weights and you get variety within that culture. You do not need a new simulation.

## 2. Files

```
data/cultures/_index.json            registry: id, kind, rollout, style family, top biomes, trait means; name_style map
data/cultures/_shared.json           values→traits table, architecture vocabulary + reference + legal ranges,
                                     policy tags, holiday activities, site variants, epithet triggers,
                                     name placeholders, requested palette ramps
data/cultures/_religion.json         pantheon generator: structures, 41 domains (substance/roles/values/biomes), rites, algorithm
data/cultures/_myth.json             world creation-myth generator: 7 beats, landmark hooks, value slants, effects
data/cultures/_eras.json             era detectors over the event log, naming and reckoning rules
data/cultures/<id>.json              one culture (schema realm-culture/1), 11 files
data/cultures/_observances.json      per-settlement weekly/fortnightly minor observances (market day, fair, saint's day, night watch); start-date bias
data/cultures/_settlement_identity.json  per-settlement identity derived from the Chronicle: known for, oddity, custom, showcase notable

data/themes/fantasy/cultures/<id>.json      names grammar, epithets, titles, deity names, holiday names and barks,
                                            proverbs, greetings, era overrides, golden samples
data/themes/fantasy/cultures/_religion.json domain epithets, structure names, rite barks
data/themes/fantasy/cultures/_myth.json     myth text grammar (one rule per beat option) + 2 sample myths
data/themes/fantasy/cultures/_eras.json     era name grammar + chronicler-slant adjective sets
data/themes/fantasy/cultures/_observances.json  observance names per culture, barks, saint pool, identity sentence lines
```

Core files carry `dev_note` keys. They are documentation only: loaders ignore them and the theme-noun lint should skip them. Everything a player reads comes from the theme files.

## 3. The catalogue

| Id | Name | Rollout | Homeland biomes (top 3) | Top values | Naming scheme | bay/plate/eave/pitch°/jetty | Magic law | Sample person, town | Core holidays |
|---|---|---|---|---|---|---|---|---|---|
| `hearthfolk` | Hearthfolk | v1 | temperate_meadow, mixed_forest, chalk_downs | hospitality, revelry, thrift | family_surname | 16/42/7/45/0 (= reference) | licensed | Piers Eadwinson, Bramford | harvest_home, bonfire_night |
| `fjordfolk` | Fjordfolk | v1 | pine_upland, taiga, coastal_cliffs | valour, kinship, honour | patronymic | 18/38/9/55/0 | free | Viggeir Leifson, Hvitvad | winternights, thing_moot |
| `imperial` | Imperials | v1 | karst, temperate_meadow, river_delta | order, glory, commerce | gens | 20/48/4/25/0 | licensed | Kaeso Terentonius Tuditanus, Pons Durum | founding_day, misrule |
| `clanfolk` | Clanfolk | v1 | highland_moor, pine_upland, alpine | kinship, hospitality, vengeance | clan | 14/36/3/50/0 | feared | Coll mac Alastach, Athewe | beltane, gathering |
| `fenfolk` | Fenfolk | v1 | fen, lakeland, salt_marsh | thrift, land_bond, secrecy | toponymic | 15/40/6/60/0 | licensed | Jelle ter Aaldijk, Wilgsluis | eel_fair, flood_vigil |
| `steppe_riders` | Steppe Riders | M8 | steppe, savanna, tundra | wanderlust, freedom, valour | lineage_epithet | 16/36/2/30/0 (round) | free | Jaltur of the Three Rams, Altan-Gatal | horse_games, first_milk |
| `wellfolk` | Wellfolk | M8 | oasis, desert_dunes, redrock_canyon | hospitality, commerce, piety | nisba | 14/46/1/0/0 (flat + parapet) | licensed | Salan sa Samim Rumani, Nakh-Jisr | night_of_wells, dry_month_fast |
| `canopy_kin` | Canopy Kin | catalogue | jungle, mangrove, archipelago | land_bond, kinship, revelry | teknonymy | 18/44/12/60/0 (stilts) | free | Nutita of Ombi-Ulo, Peta-Belo | rain_welcome, canoe_race |
| `hedgefolk` | Hedgefolk | M8 | witchwood, blossom_vale, deepwood | cunning, secrecy, land_bond | house_name | 14/38/8/62/3 (crooked 0.8) | free | Patience Buttonwort, Toadstepping | hollow_eve, bargain_night |
| `forgefolk` | Forgefolk | M8 | ashlands, obsidian_fields, crystal_barrens | craft, stoicism, ancestry | hold_and_craftname | 16/40/3/20/0 (basalt) | licensed | Barrin Gemborn, Thun-Mund | night_of_embers, quenching_day |
| `goblin_warren` | Goblins | M5 | underdeep, badlands, witchwood | cunning, vengeance, commerce | single_with_boast | 14/36/5/40/2 (crooked 1.0) | free | Krotgob the Very Tall, Snotwarren | loot_day |

- **<!-- count: cultures.kind.people -->Ten<!-- /count --> human cultures plus <!-- count: cultures.kind.monster_tribe -->one<!-- /count --> monster-tribe culture.** Goblins are `kind: monster_tribe` and `playable_origin: false`. They are seeded at lair and ruin Sites under `factions.monster_tribes`, as GAME_PLAN §4.10 asks: intelligent monsters have their own culture, architecture and politics. Non-human playable species stay postponed (GAME_PLAN §7.3).
- **The v1 <!-- count: cultures.rollout.v1 -->five<!-- /count -->** are the cultures whose homelands are the v1 biomes (meadow, mixed forest, pine upland, lakeland). <!-- count: cultures.rollout.v1 -->Five<!-- /count --> matches the default `culture.count = 5`. In The Old Empire preset `imperial` is the ruling core (`seeding.preset_role`), with four peoples living under it.
- **Coverage.** Every biome family has at least one culture whose homeland is in it: temperate (hearth, imperial, hedge), wetland (fen), highland (clan, forge), cold (fjord), arid (steppe, well), hot (well), volcanic and arcane (forge), dark (hedge, goblin), coastal (fjord, fen), tropical (canopy), subterranean (forge, goblin).
- **Trait means** (Bold, Kind, Honest, Greedy, Pious, Ambitious, Loyal, Hot), derived from values (§6):

| Culture | Means | Reads as |
|---|---|---|
| hearthfolk | 0, 33, 2, −11, 10, −11, 18, 6 | kind, content, generous homebodies |
| fjordfolk | 44, 5, 18, 0, −2, 1, 26, 10 | bold, honest, loyal |
| imperial | 6, 0, 4, 12, 16, 27, 28, −21 | ambitious, loyal, calm, a little greedy |
| clanfolk | 18, 20, 0, −20, 2, −7, 40, 22 | fiercely loyal, hot-tempered, generous |
| fenfolk | −4, 10, −3, 5, 7, −14, 18, −21 | calm, content, careful |
| steppe_riders | 42, 15, 0, −14, 0, 18, −6, 8 | bold, free, generous to guests |
| wellfolk | 5, 24, 12, −2, 16, 12, 14, −6 | kind, pious, honest traders |
| canopy_kin | 0, 38, 0, −12, 18, −21, 29, 5 | kindest, most content |
| hedgefolk | −12, 24, −32, −8, 4, −7, 8, 8 | kind but slippery |
| forgefolk | 10, −4, 27, 8, 10, −12, 20, −28 | honest, coolest heads |
| goblin_warren | 0, −11, −34, 16, −2, 29, 8, 24 | deceitful, greedy, ambitious, hot |

Means are clamped to ±60, so `people.trait_spread` still produces cowards among the Fjordfolk and liars among the Forgefolk.

## 4. Core file schema (`realm-culture/1`)

| Field | Read by | Content |
|---|---|---|
| `id`, `kind`, `rollout`, `playable_origin`, `style_family`, `language_family` | all | Identity. `language_family` gives an opinion bonus between cultures that share it and allows names to borrow across a border (§9). |
| `theme_text` | ui, grammar | Path of the theme file with every noun. |
| `seeding` | worldgen | `homeland_biomes{id: weight}`, `tolerated_families`, `avoid_families`, `spread`, `coast_bias`, `river_bias`, `default_weight`, optional `preset_role`. §9. |
| `values`, `trait_means` | chronicle.people | Value weights; derived trait means (§6). |
| `quirk_bias` | chronicle.people | Multipliers on quirk draws keyed by SIM_CONTRACT §7.2 effect tags (`habit:sing`, `fear:water`, `collector`…). |
| `role_bias` | chronicle.people, economy | Multipliers on core role tokens for household livelihoods. |
| `names` | grammar | `scheme`, `lineage_inherit`, `formats{}` with placeholders, scheme extras (`cognomen_from`, `teknonymy`, `craftname`, `true_name_hidden`). §5. |
| `epithet_bias` | grammar, chronicle.people | Multipliers on which earned epithets stick. |
| `architecture` | content.building | §7. |
| `settlement` | content.settlement, worldgen | `layout` weights, `walls_bias`, `firebreak_bias`, `green_space`, `dark_places{site_role: {variant: weight}}`. |
| `dress` | content.npc | §8. |
| `faith` | worldgen, chronicle.people | §10. Includes `v1_fallback`. |
| `holidays[]` | chronicle.economy, chronicle.people, fire_response, content.settlement | §11. |
| `law` | chronicle.politics, magic | §12. |
| `fire_customs`, `death_customs` | fire_response, content.poi | §12. |
| `reckoning` | chronicle.history, ui | §15. |
| `heraldry` | content (banners) | Tinctures (palette groups), divisions, charge families. Charge nouns are theme data. |
| `biome_variants{biome: overrides}` | content.building | How this culture builds in specific biomes (§7.3). |
| `p3_surfaces[]` | review | The visible consequences this culture promises (design ledger). |
| `rng` | lint | The streams and knobs this file parameterises. |

## 5. Names

### 5.1 How text is realised (exact; the samples are goldens)

`SIM_CONTRACT §6.1` stores names as `NameRef {culture, name_seed, epithet}`. Text is realised in GDScript from the culture's theme grammar:

1. **Rng.** `NameRng(seed)` is the planner counter `ChronicleRng.rng(seed, 0, Stream.GEN_Name, 0, n)`, with n starting at 0 and incremented for every draw. Draws use the contract's `unit()` and `pick_weighted` (§4.2): integer weights become `w << 16`, target = `(unit() × total) >> 16`, and the first index whose cumulative weight exceeds the target wins.
2. **Grammar.** `rules{symbol: [[text, weight, gloss?], …]}`, or a single string. In text, `<symbol>` expands depth-first, left to right, one draw per expansion. Inside a symbol, `{key}` is filled from the context before lookup. If that rule is missing, the realiser tries the same symbol with every `{key}` replaced by `default`. In terminal text, `{key}` is also filled from the context.
3. **Finishing.** Whitespace is collapsed and runs of three or more identical letters are cut to two. With `capitalize: words`, the letter after the start, a space or a hyphen is upper-cased. Then `~x` makes `x` lower case and drops the `~`, which keeps particles small: "Jelle ter Aaldijk", "Coll mac Alastach". `_` in the compact source notation is a literal space.
4. **Reject and redraw.** If the result matches any `forbid` regex (tested on the lower-cased name) or its letter count falls outside `min_len..max_len`, the realiser expands again, continuing the same n sequence, up to 8 attempts. After that it keeps the last attempt, which is still deterministic.
5. **Glosses.** Terminals may carry a gloss: "Kesh-Gol" → "black river". Glosses are joined word by word. Books and maps show them ("Kesh-Gol, 'black river'"), so place names explain the land and the town's founding reason (P3).

The reference realiser lives in the culture work's scratch tooling. Its outputs are stored under `samples` in every theme file, with the seed rule written beside them. A GDScript port must reproduce them exactly, and that becomes a golden test.

### 5.2 Inputs a name needs

| Placeholder | Source |
|---|---|
| `{given}` | `given_m` / `given_f` with `name_seed` |
| `{family}` | `family` with **`NameRef.lineage_seed`** (requested field, §16) |
| `{parent}` | `given_m` with **`NameRef.parent_seed`** (requested field): the father's `name_seed` at birth |
| `{family_f}` | gens cultures: `family_f` with `lineage_seed`. Its weights match `family`, so Vellius → Vellia. |
| `{cognomen}` | `cognomen_<tag>`. The tag comes from `names.cognomen_from`: hair group, girth, an eye wound or traits, otherwise `random`. A red-haired Imperial is a Rufus. |
| `{ordinal_f}` | birth order among sisters (Maior, Minor, Tertia…) |
| `{nisba}` | `nisba` with the origin settlement's `name_seed`, so the name says where the person comes from |
| `{child}` | teknonymy: the eldest living child's given name, resolved at view time through kin bonds |
| `{hold}` | `hold` with `lineage_seed` |
| `{epithet}` | theme `epithets[tag]` for `NameRef.epithet`'s event, index = `name_seed mod len` |
| `{title}` | theme `titles[role]`, or `titles.ruler[government]` |

Settlement names realise rule `settlement` with context `{found: <founding_reason minus "found.">, biome_family}`. Realm names realise `realm_<government>`.

### 5.3 Naming schemes (each one is visible)

| Scheme | Culture | What the player sees |
|---|---|---|
| family_surname | hearthfolk | Trade and place surnames (Miller, Underhill), whimsical compounds (Puddlefoot) |
| patronymic | fjordfolk | "Helga Grimdotter": you know whose daughter she is. Noble houses add `-ing` names. |
| gens | imperial | Three names; the last describes the person (look and wound driven). Women by gens plus birth order. |
| clan | clanfolk | "mac/nic + father", "of Clan Glenlie" in formal speech |
| toponymic | fenfolk | "van/ter + home water": where someone grew up |
| lineage_epithet | steppe_riders | Given name plus earned epithet; "of the Seven Foxes" lineage; fame changes how you are addressed |
| nisba | wellfolk | Given name, father's name and origin-town adjective |
| teknonymy | canopy_kin | Parents are renamed "Mother-of-X" after a `Birth` event |
| house_name + true name | hedgefolk | Plant and virtue names, house compounds, plus a **hidden true name** (a quest reward with a dialogue power) |
| hold_and_craftname | forgefolk | At 30 an adult takes a craft surname from their best skill (Anvilhand), so progression shows in the name |
| single_with_boast | goblin_warren | "Krotgob the Very Tall" |

### 5.4 Epithets

`_shared.json → epithet_triggers` maps event kinds (Killed, Arson, FireFought, Rescue, Execution, Theft, Battle, Founded, Succession, PlotRevealed, AmbitionFulfilled, Deed + wound or trait conditions) to <!-- count: cultures.epithet_tags -->16<!-- /count --> epithet tags: slayer, burner, fire_tamer, rescuer, hangman, thief, victor, unlucky, founder, young, old, watchful, rich, maimed, good and cruel. When a trigger fires, Chronicle sets `NameRef.epithet` to that event. That is already a contract field, so it costs no new state. Each culture renders the tag its own way: the same arsonist is "Hall-Burner" to the Fjordfolk and "Firebrand" to the Hearthfolk. `epithet_bias` decides which epithets stick in that culture. **The player earns epithets the same way.**

### 5.5 `people.name_style`

`_index.json → name_style_map`. `culture` (the default) uses each person's own culture grammar. `anglo`, `norse`, `latin` and `fey` force the grammar of hearthfolk, fjordfolk, imperial and hedgefolk respectively for everyone. `mixed` picks one of those four per person on `GEN_Name` with n = 0.

## 6. Values → traits

`_shared.json → values` holds <!-- count: cultures.values -->22<!-- /count --> value tokens. Each has trait deltas, perceivable surfaces and a motto, for example `hospitality: kind +20, greedy −20, loyal +5`. A culture lists values with weights from 0.3 to 1.2.

```
trait_means[t] = clamp(round(Σ_v weight_v × delta_v[t]), −60, 60)
genesis:  t = clamp(trait_means[t] + bell(people.trait_spread × 25), −100, 100)      (SIM_CONTRACT §7.1)
```

The myth generator can add a small value bias to every culture (`gods_walk_disguised` → hospitality +0.2) before the means are computed. Values do more than set traits: each one names surfaces such as laws, building habits and barks. The other blocks in the file (policy bias, holidays, ornaments) are authored to agree with them, and a reviewer checks that they do.

## 7. Architecture → `BuildingPlan`

### 7.1 Parameters

`proportions {bay, plate, eave, verge, roof_pitch_deg, plinth_h, roof_thickness, jetty}`. These are the plan fields STYLE_RULES §11 lifts out of `cottage_builder.gd`. Bay is the post pitch, 16 in the reference; plate is the wall-plate height, 42 in the reference. The other blocks are:

- `jitter {bay, plate, crooked}`: crooked 0–1 is ridge sag, post lean and chimney lean;
- `masonry {course, block, bond, style}`;
- `motifs` (weights over the vocabulary in `_shared.json → architecture.motifs`: brace, gable, arch, window, door, finial, chimney);
- `ornament_rates` (flower_box, carved_bargeboard, rune_band, hex_marks, trophy_skulls, windcatcher…);
- `materials_default` (walls, frame, roof, foundation and roof_styles in the same shape as a biome's `settlement` block);
- `wealth_ladder` (roof and infill by wealth, and what wealthy and noble owners unlock);
- `colours` (door, shutter and limewash groups);
- `role_variants` (core building role → archetype token: temple → stave_church);
- `special_buildings`, and for steppe `mobile`.

**Effective value** = `REF + round((culture − REF) × culture.style_spread)`, clamped to `legal_ranges`. With `style_spread = 0` every culture builds the reference cottage, which keeps the G-COT golden reachable under any preset (STYLE_RULES §13). Jitter amplitudes scale with `content.variety`. Doors keep 28 voxels where `plate ≥ 38`; below that the builder lowers the door head (clanfolk blackhouses are meant to feel low).

### 7.2 Biome blend (`culture.biome_adaptation`, default 0.8)

For each building, on `content.building`: with chance `biome_adaptation` the materials, roof styles, foundation and layout come from the **biome's** `settlement` block, otherwise from the culture's `materials_default`. A `biome_variants[biome]` entry for that culture overrides both. **Proportions, motifs, ornaments and colours always come from the culture**, so a Fjordfolk hall in a fen is a long, beast-gabled hall on stilts with reed thatch. You can tell who lives there and where it is.

### 7.3 Biome variants (examples)

- hearthfolk × lakeland: reed-thatched half-timber on piles, curved braces kept.
- fjordfolk × tundra: half-sunk turf houses with whale-bone ribs.
- imperial × karst: white terraced towns between the spires.
- wellfolk × redrock_canyon: cliff dwellings.
- canopy_kin × mangrove: walkway webs.
- hedgefolk × blossom_vale: pink-washed thatch ("the prettiest place in the world, which is suspicious").
- forgefolk × underdeep: deep holds lit by forge glow.

Every key in `biome_variants` and `homeland_biomes` is checked against `data/biomes/`.

### 7.4 Silhouettes at a glance

Hearth: thatch, 45°, flower boxes. Fjord: long, low, turf, beast heads. Imperial: wide bays, tall walls, terracotta at 25°, colonnades, grid. Clan: low drystone, roped thatch, no braces. Fen: tall, narrow, 60°, stepped gables, tar. Steppe: round felt. Well: flat roofs, domes, windcatchers. Canopy: stilts, 60° saddle roofs, 12-voxel eaves. Hedge: crooked, jettied, 62°, round doors. Forge: squat basalt, 20° slabs, vent towers. Goblin: everything mismatched.

## 8. Dress → `NpcLook`

- `skin_ramps`, `hair_groups`: weights over curated ramps (STYLE_RULES §3.1 N6). Every human culture mixes several skin ramps; skin is never tied 1:1 to a culture.
- `hair_styles`, `beards`, `headwear`: weights over the patron head parts (`short|long|bald|tied`, `''|stubble|full|long`, `''|hood|cap|brim`).
- `tiers{poor, common, wealthy, noble}`: per garment slot (tunic, trous, boot, belt, over), weighted palette groups. An empty key means no garment, as with the barefoot Canopy Kin. Wealth shows through material groups (`wool`, `linen`, `plum`, `damask`, `brass`, `gold`), never through new hues.
- `accent_metal` per tier: the one metal accent rule.
- `signature_garment`, `props` (N7 silhouette props), `body` (girth range, head jitter), `role_dress` (priest, guard, executioner…), plus extras: imperial `sumptuary`, canopy `tattoo` (one band per epithet earned: **deeds visible on the body**), hedgefolk "no iron".
- **Requested ramps** (`_shared.json → requested_palette`): `skin_fair`, `skin_olive`, `skin_brown`, `skin_deep`, `madder`, `woad`, `saffron`, `indigo`, `moss_dye`, `undyed`, `hibiscus`, `tar`, `tattoo`, `limewash_ochre`, `limewash_pink`. Each has proposed hex values (light → dark) and a fallback group that exists today, so the data works before the materials owner adds them. Also referenced but not yet defined: `feather_cape`, `shell`, `rope` as garment groups, and `copper`, `rust` as accents. Copper and rust exist in the reference palette; the others fall back to `damask`, `linen` and `belt`.

## 9. Seeding cultures at worldgen (`WG_Cultures`, knobs `culture.count`, `culture.style_spread`)

Proposed algorithm for the worldgen owner (step 7 of GAME_PLAN §4.1):

1. **Candidate scores.** For each enabled culture, score = `default_weight × culture.weights[c]` × Σ over land cells of `homeland_biomes[b]` (else `tolerated_families[family(b)]`, else 0.1; 0 if the family is in `avoid_families`). `monster_tribe` cultures are excluded here and placed with lairs instead.
2. **Pick** `culture.count` cultures without replacement by `pick_weighted` on `WG_Cultures` (entity 0, key = pick index). A preset's `preset_role` can force a culture in: The Old Empire forces `imperial`.
3. **Grow regions.** Seed each chosen culture at its best-scoring province and flood-fill by province adjacency, cost = 1 / cell score. Apply `spread`: `contiguous`, `coastal_chain` (coast cells cost ×0.5), `waterways` (river cells ×0.5), `nomadic` (no permanent holdings; camps move, §11), `oasis_nodes`, `mountain_holds`, `pockets_in_forest`, `valley_pockets`, `river_chain`, `core_and_colonies` (the core region plus colonies founded later by `POL_Colony`).
4. **Borders blend.** Within one province of a border, a share `culture.border_blend` (requested) of households take the neighbouring culture's names and looks. Those draws are on `GEN_Name` and `GEN_Look`, with the household's culture still decided by the region. Mixed names are the visible sign of a frontier.
5. **Style spread** applies to architecture (§7.1). Cultures that share a `language_family` start with opinion +5 toward each other's people.

## 10. Faith and pantheons (`_religion.json`)

**Rollout.** GAME_PLAN §7.3 puts "religion beyond trait plus temple" second in the cut order, and generated myths after M10. So v1 uses `faith.v1_fallback`: one faith `TagId` per culture plus its temple variant. The generator is the M7 layer, and every piece of it is optional data.

**Generator** (stream `WG_Faiths`, requested; knob `culture.lore_variety`, requested). The full algorithm is in the file. In short:

1. structure (pantheon, dualist, monolatry, animist, ancestor_veneration or mystery) from the culture's weights;
2. deity count from the structure range, widened by `lore_variety`;
3. **anchor deities first** (2–3 per culture, fixed slots with domains, substance, temperament and symbol), so the Hearthfolk always have Old Mother Ember and the Forgefolk always fear the Cinder Wyrm;
4. extra deities by domain, weighted by culture bias × the culture's actual seeded biomes × its values (a Fjordfolk region far inland gets fewer sea gods);
5. temperament from the <!-- count: cultures.traits -->8<!-- /count --> trait axes;
6. rivalries from opposed domains;
7. substances sanctified or abhorred;
8. sects (Cult factions seeding `heresy` Situations) at `heresy_rate × people.faith_diversity`.

**Surfaces.** Temple variant and placement, domain symbols on shrines, holy-day processions, clergy dress and barks quoting epithets, magic legality per substance, Pious approval of player deeds that match a deity's temperament (a Cruel god's priests approve the gallows), heresy quests.

## 11. Holidays

Each holiday has:
- `anchor`: `season` + `at` (also stored as `year_frac`, so it maps onto any `time.days_per_season`), an `event` (ship-burning on a noble's death, the imperial Triumph after a victory) or `chosen` (the goblin boss's birthday, whenever he likes);
- `duration_days`, `activities[]` (from `_shared.json → holiday_activities`), `core` (whether it is in the v1/M4 set);
- `effects {mood, demand{good_tag: mult}, crime_mult, fire_ignite_mult, schedule}`, plus extras (policy votes, census, nocturnal markets);
- `dark`, `gate` (Harvest Home becomes a vigil in a lean year), `requires` (Ice Fair only where water freezes), and `effigy`.

**Rules.** Holidays are calendar-fixed, so they need no runtime randomness. The non-core holidays active in a given world are picked once per culture on the requested `WG_Calendar`, scaled by the requested `culture.holiday_density`. `fire_ignite_mult` multiplies `FIRE_Ignite` chance for the holiday's nights through `sim.town_fire_rate`'s bound scale, and `fire_response` pre-stages buckets on those nights. Bonfire Night, Beltane, Midwinter Blot and Hollow Eve are where the player most often **sees NPC firefighting**. That serves owner decision #8, and the risk is visible in advance.

**Favourites.**
- Bonfire Night: the effigy wears the player's likeness when the player's infamy is the highest in the settlement.
- The Thing: a public policy vote the player can speak at.
- Misrule: a beggar is crowned for three days and crime spikes.
- The Dry Month: the town sleeps at noon and trades at night.
- Night of Embers: every fire goes out, then flame is carried house to house, and outlaws stay dark.
- Bargain Night: a neighbour may vanish (`missing_person`).
- First-footing: the first visitor over a notable's threshold shifts their opinion for the year.
- The Moving: a steppe camp packs up and relocates.

**Holidays the player actually sees (reconciled 2026-12-10, fun review).** A 30-minute day makes a game year ~180 real hours, so 5 core holidays a year is roughly one per 36 real hours: about a 5% chance of meeting one in the first two hours. Three fixes, all data here:
- **Minor observances** (`_observances.json`): each settlement keeps 2–3 small recurring days on a 7–30 day cycle (market day, weekly rite, fortnight fair, guild day, a local saint's day with candles on every sill near thatch, a night watch when a lair or threat is close). They reuse the holiday activity ids, so crowds, brawls, pickpockets and fire risk come for free, and each one carries quest hooks. Knob `culture.minor_observances` (requested); placement on the requested `WG_Calendar`.
- **Start-date bias**: the game opens 1–3 days before a core holiday of the start culture (`start.near_holiday_days`, requested, default 2) in a chosen or random season (`start.season`, requested). Draws on `GEN_Background` key 1.
- **History-scale fields are backstory surfaces**, not live feedback: eras, generation-long magic-law changes and culture border blending are marked `backstory` in the P3 ledger (§13), and they reach the player through books, criers and ballads that quote the chroniclers.

## 11b. Settlement identity (`_settlement_identity.json`)

An M4 valley of 3–5 hamlets will share one culture and one biome, so culture-wide levers cannot tell them apart. Every settlement therefore gets a **one-sentence identity built from its own Chronicle and map**: a *known for* (its top good, its worst disaster, its most famous deed, its founding reason, or a notorious dark event), a local *oddity* (a landmark built into the houses, a named goose that guards the bridge, a rivalry with the next village, a shared obsession, a monster scar), a *custom* (one of its observances, run twice as often) and a *showcase notable* (the resident with the most extreme quirk, who greets you first). The sentence appears on first sight, in inn small talk and on road signs. A **contact-sheet gate** prints every hamlet's sentence; no two may match. Stream `CNT_SettlementIdentity` (requested, planner) only breaks ties; knob `settlement.identity_strength` (requested).

## 12. Law, policy, magic, fire and death

- `government_bias` multiplies `politics.government_mix` for realms of that culture. `succession_bias` weights succession laws. Goblins add `strongest_claim`, which is currently `unavailable` in the schema, so goblin succession is a request. (`strongest_claim` is v2: SIM_CONTRACT §6.7 allows only Primogeniture and Elective in v1, so until then its weight folds into elective.)
- `policy_bias` multiplies the selection weight of policy tags (`_shared.json → policy_tags`, <!-- count: cultures.policy_tags -->26<!-- /count --> proposed tags, each with its visible surface: toll booth, tithe collector, licence badge, curfew bell, thing-moot…). These tags are **proposals for the politics/policies owner**. If they already exist under other names, map them there.
- `crime_severity` (1–5) and `punishments{severity: {method: weight}}` feed `POL_Justice` × `politics.law_harshness`. Methods are tokens, and execution methods map onto `settlement.dark_places.execution` site variants (crossroads gallows, drowning cage at the sluice, cliff drop, exile stone…), so the town's dark POIs follow from its law. The steppe's bloodless executions and the Forgefolk's "name-striking" (chiselling ancestors off the name pillar) show that dark content is a place and event layer, as owner decision #3 asks.
- `magic_law {default, substances{heat, cold, charge, water, earth, rot, sanctity, mind}}` is what `magic.legality = culture` resolves to, per substance. Rot is legal only among the Hedgefolk; Mind is banned almost everywhere. It is the regime axis of the single magic-law model in `data/magic/legality.json → resolution`: substance → regime here, then spell class → crime/fine/penalty there; an owner faction's `magic_ban`/`magic_license` policy overrides it.
- `fire_customs {alarm, brigade_bias, bucket_source, firebreak_willingness, rebuild_upgrade}`:
  - `brigade_bias` multiplies `sim.fire_brigade_share`;
  - `firebreak_willingness` multiplies the organised firebreak chance;
  - `rebuild_upgrade` is the chance a rebuilt building steps up the wealth ladder's roof or infill. You can see this: Imperial rebuilds in stone and tile, fen rebuilds in brick with stepped gables, Hearth puts fresh shingle among old thatch.

  Alarms are visible and audible: church bell, war horn, crossed windmill sails, anvil ringing, slit drum.
- `death_customs`: burial variants, mourning group, plague response (pits, pyres, quarantine isle, sealed quarter, bog sinking), undead attitude (`ward`, `commune`, `use`), grave goods (feeds loot), and wake.

## 13. Visible consequences (P3 ledger, abridged)

| Culture | Within ten minutes you notice |
|---|---|
| hearthfolk | thatch + flower boxes; trade surnames; stocks by the market cross; fresh shingle where a fire was; Bonfire Night effigy |
| fjordfolk | patronymics; beast-head gables; barrows outside every steading; the Thing; blood-price coin bags instead of hangings |
| imperial | three names that describe people; grid streets and fountains; licence badges; census tables; dates "of the City" |
| clanfolk | plaid colours by clan; rag tree at the holy well; Gathering games; feuds in every rumour |
| fenfolk | tall black stilt houses; mills crossing sails for fire; dike vigil; drowning cages at the sluice |
| steppe_riders | the camp moves; epithets as names; Year of the Hare; blue rags on cairns |
| wellfolk | domes and windcatchers; night markets in the Dry Month; free water on the Night of Wells; water wardens |
| canopy_kin | Mother-of-X renaming; tattoo bands per deed; canoe-race feast debts; houses pushed off stilts in fires |
| hedgefolk | crooked houses with hex marks; true names; pumpkin lanterns; legal Rot magic; copper not iron |
| forgefolk | craft-names; Night of Embers; name pillars and name-striking; maker's marks; soot-tinted artisans |
| goblin_warren | loot worn wrong from named raids; the priest preaching to empty pews; raids before Loot Day |

**Live vs backstory surfaces.** Everything in the table above is *live*: visible within a session. These are *backstory* surfaces: true, generated and quotable, but slower than a play session, so they must not be counted as P3 feedback: era names and reckoning, a culture's magic law changing "for a generation", border blending of cultures, pantheon drift, myth retellings. They reach the player as text (criers, sermons, ballads and books quoting chroniclers) and as dressing (a ruined temple of a forgotten god).

## 14. World myth (`_myth.json`)

**<!-- count: cultures.myth.beats -->Seven<!-- /count --> beats:** before, maker, land, people, wound, sundering, promise. Each option has a tag plus optional `requires` (world facts), `after` (coherence with earlier beats), `hook` (a landmark that becomes a sacred Site) and `effect`.

- **Shared world myth.** It is drawn once on the requested `WG_Myth`. Hooks turn real landmarks into myth places: the highest peak becomes "the Anvil", the necropolis is "the god's grave", the deepest dungeon is "the prison of the god" (an endgame quest hook). Pilgrim Parties route to these places.
- **Effects.**
  - Promise `return_at_omen` and `chosen_one` hook the `omen` and `prophet` injectors. A prophet can proclaim the player.
  - `final_fire` biases apocalypse cults and reads big fires as signs.
  - `debt_unpaid` raises local dark events.
  - `gods_walk_disguised` adds hospitality to everyone and a rumour topic ("that beggar might be a god").
- **Culture retellings.** The maker, wound and promise beats are redrawn per culture through `value_slants`; fidelity falls as `lore_variety` rises. If culture A's retold wound blames a domain held by culture B's anchor deity, A starts out disliking B ("their god stole the fire"). That friction feeds opinion seeds and `heresy` Situations.
- **Text.** The theme `_myth.json` has one sentence rule per option, in a whimsical-dark voice. <!-- count: cultures.myth.samples -->Two<!-- /count --> sample myths are included. One reads: *"In the beginning nothing had a name, because nobody had thought to say one. Durnmar sang one long note, and the note would not stop. Where the note pooled it became the Long Mere… One day someone ordinary will be chosen, and everything will change. It might be you. It probably isn't."*

## 15. Eras and reckoning (`_eras.json`)

- **Detectors** read the event log: founding, reign, war, plague, famine, great_fire (a point era), golden_age, long_peace, dark_years, monster_tide, schism, omen, plus `year` for cycle calendars. Each has a start, an end, a minimum length and a priority. At most 2 eras overlap per realm.
- **Eras are events.** They are proposed as `EraBegan`/`EraEnded` EventKinds, so they are hashed and survive compaction.
- **Naming per culture.** `name_seed = rng(world_seed, era_event_id, GEN_EraName, culture_index, 0)`. The same war is "the Wolf-Age" in a Fjordfolk saga, "the Muddy War" in a Fenfolk ledger and "the Big Stabbing" to the goblins. `reckoning.chronicler_slant × history.chronicler_bias` picks the adjectives. This is GAME_PLAN §4.2's "biased chronicler", made concrete.
- **Reckoning modes** decide how dates print in books and dialogue: regnal ("the 12th year of Queen Ysolde"), founding ("212 of the City"), myth_epoch, cycle ("the Year of the Hare"), flood_count, winters, remembered_disaster.

## 16. RNG streams, knobs and contract requests

**Existing streams used** (no change needed):
- `worldgen.culture` (WG_Cultures): seeding;
- `people.names` (GEN_Name): all name text through `NameRng`;
- `people.traits` (GEN_Traits): trait means;
- `people.quirks` (GEN_Quirks): quirk bias;
- `people.looks` (GEN_Look, CNT_NpcLook): dress;
- `people.faith` (GEN_Faith): personal faith and sect membership;
- `content.building` (CNT_BuildingPlan): motif, material and biome-blend draws;
- `content.settlement_layout` (CNT_SettlementPlan): layout;
- `politics.policy` (POL_Policy), `politics.justice` (POL_Justice), `fire.response` (FIRE_Response): read the bias tables.

**Streams requested** (append-only constants):

| Constant | Registry | Knobs | Used for |
|---|---|---|---|
| `WG_Faiths` (0x010E) | `worldgen.lore` | `culture.lore_variety`, `people.faith_diversity`, `systems.religion` | pantheon generation |
| `WG_Myth` (0x010F) | `worldgen.lore` | `culture.lore_variety` | world myth and culture retellings |
| `WG_Calendar` (0x0110) | `worldgen.lore` | `culture.holiday_density` | which non-core holidays each culture keeps in this world |
| `GEN_EraName` (0x020A) | `history.eras` | `history.era_min_years`, `history.chronicler_bias` | era names per culture |
| `CNT_SettlementIdentity` (0x0B0E) | `content.settlement_identity` (new, side planner) | `settlement.identity_strength` | tie-breaks for settlement identity slots |

`WG_Calendar` also places the minor observances (key = settlement id), under `culture.minor_observances`. `WG_Ley` (MAGIC) takes 0x0111 after these three; see docs/DESIGN_DATA_INDEX.md for the consolidated numbering. `GEN_EraName` would fit a history domain better than person genesis; the lead may move it (no data depends on the constant).

**Knobs requested:**

| Key | Type, default, range | Doc |
|---|---|---|
| `culture.enabled` | set of culture ids, default all `people` cultures | which cultures can be seeded |
| `culture.weights` | weights over the culture registry, {} (missing = 1.0), 0.0–8.0 | like `biomes.weights` |
| `culture.lore_variety` | float 1.0, 0.0–2.0 | how far pantheons and myth retellings stray from the anchors (0 = canonical faiths, identical retellings) |
| `culture.holiday_density` | float 1.0, 0.0–2.0 | share of non-core holidays kept (0 = core only) |
| `culture.border_blend` | float 0.25, 0.0–1.0 | share of border households with neighbour-culture names and looks; append to `people.names` and `people.looks` knob lists |
| `history.era_min_years` | int 5, 1–30 | shortest era that gets a name |
| `history.chronicler_bias` | float 1.0, 0.0–2.0 | how strongly chroniclers' culture slants era names and book text (0 = neutral) |
| `culture.minor_observances` | float 1.0, 0.0–2.0 | how many weekly/fortnightly observances a settlement keeps and how big the crowd is (0 = none) |
| `settlement.identity_strength` | float 1.0, 0.0–2.0 | settlement identity layer (0 = off; 2 = every slot filled and exaggerated) |
| `start.near_holiday_days` | int 2, 0–10 | the game opens this many days before a core holiday of the start culture (0 = calendar start) |
| `start.season` | enum random (spring / summer / autumn / winter / random) | start season |

`history.chronicler_bias` is the ONLY chronicler knob: DIALOGUE's `dialogue.chronicler_bias` was merged into it (one knob slants era names and book text).

Also: add `worldgen` to `content.dark_events.read_by`, which the myth effect `debt_unpaid` needs. Make `politics.succession_laws: strongest_claim` available for monster tribes, or map goblins to `elective`.

**SIM_CONTRACT requests:**
1. `NameRef` gains `u32 lineage_seed` and `u32 parent_seed`. `lineage_seed` is inherited per the culture's `lineage_inherit` (paternal, father_name, clan, house, hold, lineage or none); `parent_seed` is the father's `name_seed` at birth.
2. EventKinds `EraBegan`, `EraEnded`. (`PeaceMade` is requested once, in the consolidated list in docs/DESIGN_DATA_INDEX.md.) Holiday anchors use the contract `Death` event with a rank condition, never the DEM stream name `NotableDeath`.
4. Adding NameRef fields changes the state hash: bump the contract version with request 1.
3. Faction `faith_patron: u16` (the realm's patron deity index) when the religion generator lands (M7).

## 17. Lint (proposed additions to `tools/config_lint.py`)

- C1: every culture file parses. Every biome key exists in `data/biomes/`. Every value token is in `_shared.values`. Every motif option is in the vocabulary. Proportions are within `legal_ranges`.
- C2: `trait_means` equals the formula in §6. Fail if hand-edited.
- C3: every core culture has a theme file. Every grammar symbol a format or rule references resolves. Every holiday id, deity slot and epithet tag has text.
- C4: the theme samples reproduce under the GDScript realiser (golden).
- C5: core files contain no display text outside `dev_note` (the theme-noun lint skips `dev_note`).
- C6: every palette group in `dress` and `colours` is a reference group, a `_shared_palette` group, or listed in `requested_palette` with a fallback.

## 18. Open questions (my calls, recorded)

- **Real-world flavour.** Cultures borrow sound and feel from real languages (Latin, Norse, Gaelic, Frisian, Turkic/Mongolic, Arabic, Austronesian) the way the `people.name_style` options already do. Sacred names and terms of living traditions are replaced with invented ones (no Tengri, tapu, Brigid…). Every culture mixes several skin ramps. Reviewers should keep checking the barks and proverbs for caricature.
- **Mobile settlements.** The steppe camp's `mobile` block needs a Chronicle verb ("relocate settlement along a route"). Until it exists, steppe camps are static and only `migration_day` changes their schedule.
- **Teknonymy** and **craft-names** change a person's display name mid-life. Rumours and books should keep the name in use when the fact was learned, so the change itself is noticed ("you mean Mother-of-Kailo? She used to be Nasa.").
