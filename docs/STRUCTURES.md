# REALM structure typology

*Status: v1.1, 2026-12-10 (integrated with CRAFTING.md and GAPS.md after the critic pass: one station and heat-source model owned by CRAFTING, one rollout shared with GAME_PLAN §6, a lean M4, biome signatures per milestone, a closed verb vocabulary). Data: `data/structures/` (core: tokens, roles, numbers, op references) and `data/themes/fantasy/structures/` (every player-visible noun). Implements the owner direction of 2026-12-10: (1) **different biomes, factions, religions, and rural versus urban places build different TYPES of structures**, from cottages to castles, palaces, keeps and walls, plus businesses and community buildings; (2) deep mechanics such as forging, cooking and material reactions are **player-facing**, and NPCs use cheap abstractions of them. Builds on GAME_PLAN §4.4/§4.5/§4.11, SIM_CONTRACT §6.4–6.5/§14, CONTENT_LIFT (BuildingPlan v2), STYLE_RULES, BIOMES (settlement blocks) and CULTURES (architecture, role_variants, faith, death customs). Nothing in those files is edited. This layer only adds to them.*

---

## 0. The answer in five lines

1. **<!-- count: structures.types -->132<!-- /count --> building types** in 9 groups (rural <!-- count: structures.types.rural -->29<!-- /count -->, urban civic <!-- count: structures.types.urban_civic -->16<!-- /count -->, commerce <!-- count: structures.types.commerce -->11<!-- /count -->, craft <!-- count: structures.types.craft -->18<!-- /count -->, religious <!-- count: structures.types.religious -->19<!-- /count -->, seats of power <!-- count: structures.types.seat -->16<!-- /count -->, defence <!-- count: structures.types.defence -->6<!-- /count -->, infrastructure <!-- count: structures.types.infrastructure -->4<!-- /count -->, dark <!-- count: structures.types.dark -->13<!-- /count -->). Each type lists its role tags, footprint and storeys, requirements, room program, exterior features, the sim facts that change it, its BuildingPlan grammar hooks, and (for businesses) staff, NPC recipe, hours, player verbs and player-facing stations.
2. **Whether a type appears at all depends on the world.** Biome exclusions and boosts, government (monarchy keep or palace, republic council hall, theocracy temple-citadel, chiefdom clan hall or hillfort), faction kind, faith structure, death customs, tier, threat and resources all decide which *types* exist. Culture and biome only decide how a type *looks*.
3. **One fixed precedence pipeline** (§7.1) combines biome, culture, faction, religion, era and wealth, so a Fjordfolk hall in a fen is "long, beast-gabled, on stilts, reed-thatched". You can always tell who built it and where it is.
4. **Settlements** come in 12 kinds (hamlet → capital, plus fortress town, port, mining camp, abbey town, colony, camp and warren) on 12 base layouts (plus 37 aliases covering every biome `layout_bias` and culture layout). They have districts, walls that depend on tier and threat, and history marks left by sieges, fires, booms, plagues and conquests.
5. **The deep crafts live in the buildings as stations, but CRAFTING owns them.** A type names `st.*` station ids from `data/crafting/processes.json`, the only owner of stations, heat sources and quench media. The building decides only what a building can decide: the station tier (from wealth, condition and guild), which fuels are on hand (from the single biome fuel table in `npc_profiles.json` plus culture), and the default trough medium. NPC smiths never run the player's table: the building's `npc_recipe` owns **quantity** only (`iron 1 + timber 0.5 → tools_weapons 1` per month), and the settlement CraftProfile (CRAFTING §11) owns **quality and look**.

## 1. What a structure type is

A type is **data**, the same as biomes and cultures (P6). It never draws voxels. Every type resolves to a `BuildingPlan` (CONTENT_LIFT §3) whose massing, facade tokens, roof, rooms and kits are **existing operations** (`cottage_builder`, `masonry`, `region_structures`, the dungeon, inn, shop, chapel, prison and undercroft set pieces, `dungeon_kit`, `bedroom_kit`) or `planned:` operations that must be written to STYLE_RULES. The rule from STYLE_RULES still applies: generators choose and combine operations, never raw voxels.

- **Ids are tokens.** In the sim a type is the TagId `bt.<id>` (for example `bt.stone_keep`). Its **role** is a SIM_CONTRACT §14.2 building-role token: the sim counts roles, and content reads types. Nine new roles are requested (§12): `seat`, `tower`, `bath`, `venue`, `school`, `hospice`, `bank`, `stable`, `bridge`.
- **Display nouns live in the theme.** `data/themes/fantasy/structures/types.json` gives every type and every variant (228 tokens) a name and a blurb, plus guild signs, station names, fuel names and a tavern/shop sign grammar. A prehistoric or steampunk pack renames them or disables them (§7.6 tech band).
- **Culture archetypes are reused, not duplicated.** CULTURES' `role_variants` (temple → stave_church and so on) bind to the types listed in `variation_matrix.json → role_binding` (temple → chapel and temple; hall → manor_house, clan_hall, tower_house, boss_hall; …). The requested role `seat` is a child of `hall` for counting, so Chronicle's hall counts include every seat type and CULTURES `role_variants.hall` re-skins seats (`variation_matrix.json → role_binding_note`).

## 2. Files

```
data/structures/_index.json            registry (id, group, role, setting, rollout, dark), counts, tiers, roles, RNG table, contract/knob requests
data/structures/_vocab.json            72 room kinds -> kits + slots{work, sleep, sit, store, owner_scope}; station kit binding and
                                       resolution (stations themselves are data/crafting/processes.json); 4 services; hours templates +
                                       modifiers; 148 player verbs (closed, each with a `since` milestone); exterior feature tokens;
                                       sim-fact defaults; policy surfaces; kit prefix -> source file
data/structures/types/<group>.json     the catalogue: rural, urban_civic, commerce, craft, religious, seat, defence, infrastructure, dark
data/structures/variation_matrix.json  biomes (37), cultures (11), role binding, government -> seats, faction kinds, faith structure -> temples,
                                       temple forms, placement, burial / plague / execution mappings, undead attitude, era, tech band, wealth, precedence
data/structures/settlements.json       12 kinds, 12 base layouts + 37 aliases, layout pick rule, 11 districts, walls, history marks
data/structures/examples.json          8 worked examples (inputs -> resolved), future contact-sheet goldens
data/themes/fantasy/structures/types.json        names, blurbs, variant names, guild signs, service names, sign grammar
                                                 (station, fuel and quench nouns: data/themes/fantasy/crafting/processes.json)
data/themes/fantasy/structures/settlements.json  kind/district/layout names, history-mark lines, example prose
data/themes/fantasy/structures/heraldry.json     charge nouns by family, wall-style and gate names
```

Every cross-reference was checked when the files were generated, and again after the integration pass (every room, `st.*` station, service, verb and variant resolves; every NPC recipe uses the basic 8 goods; every example respects its biome's `max_tier`). Every biome `special_buildings` entry and every culture `special_buildings`, `layout`, `death_customs.burial`, `plague_response`, `dark_places.execution`, `faith.temple.form/placement` and `role_variants` role maps to a type, a variant or a feature. Every `poi_ref` exists in `_pois.json`. Every room, station and hours template resolves. Every type and variant has theme text. All files parse with `python -I`. `tools/config_lint.py` still reports 0 errors (it does not scan these files yet; §13 proposes the rules).

## 3. Type schema (`realm-structure-types/1`)

| Field | Content |
|---|---|
| `id`, `group`, `role`, `tags[]` | Identity. `tags` are functional (`dwelling`, `storage`, `fuel_load_high`, `fire_risk`, `rumour_hub`, `faction_seat`, `dungeon_entrance`, `policy_surface`, `dark`…). Systems key on tags, never on ids. |
| `setting` | `rural`, `urban`, `both` or `wild` (outside settlements, like POIs). |
| `rollout` | `M3`, `M4`, `M5`, `M7`, `M8`, `M9` or `M12` (Structures breadth, GAME_PLAN §6). There is no unscheduled "catalogue" any more (owner decision 9). |
| `lite` | M4 types only: `{new_ops, deferred_ops, full_at}`. The M4 version is built from at most 12 new `planned:` ops across the whole M4 set; the deferred ops arrive at `full_at` (§11). |
| `footprint_bays` | `[[x_min,x_max],[z_min,z_max]]` in the builder culture's bays (14–20 voxels at 1/16 m, so 0.9–1.25 m). For compounds (`footprint_is: compound_envelope`: castle, palace, citadel, temple-citadel, hillfort, necropolis) the range is the whole envelope, split into component Building slots of at most 48 bays (≤ 60 m at a 20-voxel bay), inside the GAME_PLAN §4.11 cap of 64 m. |
| `storeys`, `tall`, `storeys_if_allowed` | Storey range, at most 2 for non-tall types (the supported `content.storeys_max`). `storeys_if_allowed` (3) applies only when the experimental `content.storeys_max = 3` is set. `tall: true` types (keeps, towers, temples, gatehouses) add **stair and defence levels** above at most `storeys_max` furnished floors. This is honest about GAME_PLAN's "multi-storey (>2) after M10". |
| `requires` | `tier [min,max]` (hamlet…metropolis) plus any of `resources{fertility, ore, fish, timber, stone}`, `goods`, `prosperity_min`, `threat_min`, `government[]`, `faction_kind[]`, `faith_structure[]`, `policy[]`, `culture[]`, `river`/`coast`/`road`, `elevation`, `era`, `capital`, `situation`. |
| `count` | How many: per settlement, per household (of a role), per N households, per district, per guild/order faction, per road segment. |
| `rooms[]` | `{room, n}`, where room is a `_vocab.rooms` kind (alternatives separated by `\|`) and n is a count or a range. Each room kind carries its kits, its storey, and optionally a station, light, sanctity or gore flag. |
| `exterior[]` | Exterior feature tokens (`_vocab.exterior_features`) or explicit ops. `?` marks an optional feature. |
| `grammar` | `plan_shape`, `massing[]` (range, wing, tower, courtyard ring, keep block…), `facade_tokens[]` (the reference tokens plus `shopfront`, `oriel`, `arch`, `slit`, `loading_door`, `gate_arch`, `great_door`…, as R2.2 allows), `roof` (`culture` = culture/biome roof, or a forced form), `ops[]`, `vignette` (an existing hero set piece). |
| `facts` | Type-specific ways sim facts show on the building. Every type also gets `_vocab.fact_defaults` (wealth, age, condition, damage, faction, style_culture, policy, prosperity, unrest, season). |
| `function` | Businesses and community buildings: `staff[[role,[n]]]`, `npc_recipe{in,out,per}` in the **basic 8 goods** (quantity only; `{none: why}` when a building moves no goods), `npc_recipe_extended` when `economy.goods_set = extended` adds ale, books, medicine, reagents or salt, `sells`, `buys`, `hours`, `player[]` (verb tokens from the closed vocabulary), `player_detail` (dev notes), `stations[]` (`st.*` ids owned by CRAFTING), `services[]` (millstones, altar, bath, printing press), `p3` (the visible surface). |
| `variants` | Named archetypes with gates (`culture`, `biome`, `biome_family`, `tier_min`, `policy`, …). |
| `culture_variant_from` | Which `role_variants` role re-skins it. |
| `poi_ref`, `dark`, `gore`, `compound`, `dev_note` | Links to `_pois.json`; the dark flag (weighted by `content.dark_places`, dressed by `content.gore`); the component types of a compound; documentation. |

## 4. The catalogue

`*` marks a requested role (§12). `lite` marks the M4 lite grammar (§11). Verbs are tokens from the closed vocabulary; a verb whose `since` is later than the type's rollout is dormant until then (§13 S1). The full entries are in `data/structures/types/*.json`.

| # | Id | Name | Group | Role | Setting | Tier | Bays (x,z) | Storeys | Rollout | Player verbs (first 4) |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `cottage` | Cottage | rural | dwelling | both | hamlet..metropolis | 3-5 x 2-3 | 1-2 | M3 | sleep, burgle, buy_property, set_fire |
| 2 | `farmstead` | Farmstead | rural | farmstead | rural | hamlet..town | 4-6 x 3-4 | 1-2 | M3 | work_shift, buy, hear_rumours, steal_livestock |
| 3 | `longhouse` | Longhouse | rural | dwelling | rural | hamlet..town | 8-14 x 3-4 | 1-1 | M8 | sleep, eat, hear_rumours |
| 4 | `barn` | Barn | rural | farmstead | rural | hamlet..city | 5-8 x 3-5 | 1-1 | M3 | store_goods, sleep, set_fire |
| 5 | `granary` | Granary | rural | granary | both | village..metropolis | 3-6 x 3-4 | 1-2 | M4 lite | sell, steal, set_fire, guard |
| 6 | `watermill` | Watermill | rural | mill | both | hamlet..city | 4-6 x 3-4 | 2-2 | M4 lite | sell_grain, buy_flour, work_shift, sabotage |
| 7 | `windmill` | Windmill | rural | mill | both | hamlet..city | 3-4 x 3-4 | 2-3 tall | M8 | sell_grain, buy_flour, climb, ring_alarm |
| 8 | `smithy` | Smithy | rural | smithy | both | hamlet..city | 3-5 x 3-4 | 1-2 | M4 lite | buy, sell, repair, forge |
| 9 | `charcoal_camp` | Charcoal Burners' Camp | rural | workshop | wild | hamlet..town | 2-4 x 2-4 | 1-1 | M4 lite | buy_fuel, work_shift, hear_rumours, hide |
| 10 | `sawmill` | Saw Mill | rural | workshop | both | village..city | 4-7 x 3-4 | 1-2 | M4 lite | buy_timber, work_shift, sabotage |
| 11 | `shepherd_hut` | Shepherd's Hut | rural | dwelling | wild | hamlet..town | 2-3 x 2-2 | 1-1 | M8 | sleep, buy_wool, hear_rumours |
| 12 | `hunting_lodge` | Hunting Lodge | rural | hall | wild | village..metropolis | 6-9 x 4-6 | 1-2 | M8 | hire, poach, petition, work_shift |
| 13 | `fishery` | Fishery | rural | dock | both | hamlet..city | 4-6 x 3-4 | 1-2 | M4 lite | buy_fish, work_shift, book_passage, cook |
| 14 | `wayside_shrine` | Wayside Shrine | rural | temple | wild | hamlet..metropolis | 1-2 x 1-2 | 1-1 | M3 | pray, make_offering, steal_offerings |
| 15 | `wayside_inn` | Wayside Inn | rural | tavern | rural | hamlet..town | 5-8 x 3-5 | 2-2 | M8 | rent_room, sleep, eat, drink |
| 16 | `toll_house` | Toll House | rural | gate | rural | hamlet..metropolis | 2-3 x 2-3 | 1-2 | M7 | pay_toll, evade_toll, smuggle, bribe |
| 17 | `watchtower` | Watchtower | rural | tower* | both | hamlet..metropolis | 2-4 x 2-4 | 2-4 tall | M5 | climb, ring_alarm, hire, take_job |
| 18 | `beacon` | Beacon | rural | tower* | wild | hamlet..metropolis | 1-2 x 1-2 | 1-2 tall | M8 | ring_alarm, sabotage |
| 19 | `well` | Well | rural | well | both | hamlet..metropolis | 1-2 x 1-2 | 1-1 | M3 | drink, hear_rumours, poison |
| 20 | `lockup` | Lock-up and Stocks | rural | jail | both | hamlet..town | 2-3 x 2-2 | 1-1 | M5 | visit_prisoner, break_out, pay_fine, throw_produce |
| 21 | `mine_head` | Mine Head | rural | workshop | wild | hamlet..city | 3-6 x 3-5 | 1-2 | M4 lite | work_shift, buy_ore, enter_dungeon, sabotage |
| 22 | `quarry` | Quarry | rural | workshop | wild | village..metropolis | 4-10 x 4-10 | 1-1 | M12 | work_shift, buy_stone |
| 23 | `kiln_works` | Kiln Works | rural | workshop | both | village..metropolis | 3-5 x 3-4 | 1-1 | M8 | buy, work_shift |
| 24 | `dovecote` | Dovecote | rural | farmstead | rural | hamlet..city | 2-3 x 2-3 | 2-2 | M12 |  |
| 25 | `posting_house` | Posting House | rural | stable* | both | village..metropolis | 5-8 x 4-6 | 1-2 | M8 | stable_mount, buy_horses, hire, steal_horse |
| 26 | `herder_camp` | Herders' Camp | rural | dwelling | wild | hamlet..town | 2-3 x 2-3 | 1-1 | M8 | sleep, buy_horses, eat |
| 27 | `salt_works` | Salt Works | rural | workshop | rural | hamlet..city | 4-8 x 3-6 | 1-1 | M12 | buy_salt, work_shift, smuggle |
| 28 | `townhouse_row` | Townhouse Row | urban_civic | dwelling | urban | town..metropolis | 2-4 x 3-5 | 2-2 (3 if allowed) | M8 | buy_property, rent_room, burgle, sleep |
| 29 | `merchant_house` | Merchant's House | urban_civic | dwelling | urban | town..metropolis | 4-6 x 4-6 | 2-2 (3 if allowed) | M8 | buy, sell, haggle, burgle |
| 30 | `tenement` | Tenement | urban_civic | dwelling | urban | city..metropolis | 4-8 x 3-5 | 2-2 (3 if allowed) | M8 | rent_room, hire, hear_rumours, hide |
| 31 | `shanty` | Shanty | urban_civic | dwelling | urban | town..metropolis | 1-3 x 1-3 | 1-1 | M12 | hire, hear_rumours, give_alms |
| 32 | `noble_mansion` | Noble Mansion | urban_civic | dwelling | urban | town..metropolis | 6-12 x 6-10 | 2-2 (3 if allowed) | M8 | petition, burgle, take_job, attend_feast |
| 33 | `moot_hall` | Moot Hall | urban_civic | hall | both | village..metropolis | 6-10 x 4-6 | 2-2 | M7 | petition, speak_at_assembly, vote, pay_fine |
| 34 | `courthouse` | Courthouse | urban_civic | hall | urban | town..metropolis | 6-10 x 5-8 | 2-2 | M7 | stand_trial, pay_fine, post_bail, witness |
| 35 | `gaol` | Gaol | urban_civic | jail | urban | town..metropolis | 6-10 x 5-8 | 1-2 (3 if allowed) | M7 | visit_prisoner, break_out, post_bail, be_captured |
| 36 | `barracks` | Barracks | urban_civic | barracks | both | town..metropolis | 6-12 x 4-6 | 1-2 | M7 | recruit, join_faction, train_skill, hire |
| 37 | `watch_house` | Watch House | urban_civic | barracks | urban | town..metropolis | 3-5 x 3-4 | 1-2 | M8 | ring_alarm, join_brigade, report_crime, take_job |
| 38 | `bathhouse` | Bathhouse | urban_civic | bath* | both | village..metropolis | 6-10 x 4-8 | 1-2 | M8 | bathe, hear_rumours, eavesdrop, heal |
| 39 | `theatre` | Playhouse | urban_civic | venue* | urban | city..metropolis | 10-16 x 8-12 | 1-2 | M12 | watch_show, perform, hear_rumours, pickpocket |
| 40 | `arena` | Arena | urban_civic | venue* | urban | city..metropolis | 14-24 x 10-18 | 1-2 | M12 | duel, gamble, watch_show, witness_execution |
| 41 | `library` | Library | urban_civic | school* | urban | town..metropolis | 5-9 x 4-6 | 2-2 | M12 | read_chronicle, research, buy_books, steal_tome |
| 42 | `academy` | Academy | urban_civic | school* | urban | city..metropolis | 8-14 x 6-10 | 2-2 (3 if allowed) | M9 | join_faction, rank_up, train_skill, research |
| 43 | `almshouse` | Almshouse | urban_civic | hospice* | both | town..metropolis | 5-9 x 3-5 | 1-2 | M8 | heal, cure, give_alms, volunteer |
| 44 | `cistern` | Cistern | infrastructure | well | urban | village..metropolis | 4-8 x 4-8 | 1-1 | M8 | drink, poison, enter_undercroft |
| 45 | `aqueduct` | Aqueduct | infrastructure | bridge* | both | city..metropolis | 2-3 x 20-60 | 1-3 tall | M12 | climb, sabotage |
| 46 | `bridge` | Bridge | infrastructure | bridge* | both | hamlet..metropolis | 2-4 x 4-30 | 1-1 | M4 lite | pay_toll, fight, sabotage |
| 47 | `printing_house` | Printing House | craft | workshop | urban | city..metropolis | 4-6 x 3-5 | 2-2 | M12 | print_pamphlet, buy_books, hire |
| 48 | `market_cross` | Market Square | commerce | market | both | village..metropolis | 4-8 x 4-8 | 1-1 | M4 lite | buy, sell, haggle, hear_rumours |
| 49 | `market_hall` | Market Hall | commerce | market | urban | town..metropolis | 8-14 x 5-8 | 2-2 | M8 | buy, sell, haggle, hear_rumours |
| 50 | `covered_bazaar` | Covered Bazaar | commerce | market | urban | town..metropolis | 12-30 x 4-8 | 1-1 | M12 | buy, sell, haggle, hear_rumours |
| 51 | `exchange` | Exchange | commerce | bank* | urban | city..metropolis | 8-12 x 6-8 | 2-2 | M8 | deposit, borrow, buy_shares, burgle |
| 52 | `trading_post` | General Store | commerce | market | both | hamlet..metropolis | 3-5 x 3-4 | 1-2 | M4 lite | buy, sell, haggle, hear_rumours |
| 53 | `tavern` | Tavern | commerce | tavern | both | hamlet..metropolis | 4-8 x 3-5 | 1-2 | M4 lite | rent_room, sleep, drink, eat |
| 54 | `inn` | Inn | commerce | tavern | urban | town..metropolis | 6-10 x 4-6 | 2-2 (3 if allowed) | M8 | rent_room, sleep, eat, drink |
| 55 | `gaming_house` | Gaming House | commerce | tavern | urban | town..metropolis | 4-6 x 3-5 | 2-2 | M12 | gamble, borrow, hire, hear_rumours |
| 56 | `caravanserai` | Caravanserai | commerce | tavern | both | village..metropolis | 12-20 x 12-20 | 1-2 | M8 | rent_room, stable_mount, store_goods, hire |
| 57 | `warehouse` | Warehouse | commerce | warehouse | urban | town..metropolis | 6-12 x 4-8 | 2-2 (3 if allowed) | M8 | store_goods, burgle, smuggle, work_shift |
| 58 | `wharf` | Wharf | commerce | dock | both | hamlet..metropolis | 4-20 x 3-8 | 1-1 | M8 | book_passage, work_shift, smuggle, hear_rumours |
| 59 | `shipyard` | Shipyard | craft | dock | both | town..metropolis | 8-16 x 6-10 | 1-1 | M12 | buy_boat, work_shift, sabotage |
| 60 | `lighthouse` | Lighthouse | infrastructure | tower* | wild | village..metropolis | 2-4 x 2-4 | 3-5 tall | M8 | climb, sabotage |
| 61 | `bakery` | Bakery | craft | workshop | both | village..metropolis | 3-6 x 3-5 | 1-2 | M7 | buy, cook, work_shift, hear_rumours |
| 62 | `brewery` | Brewhouse | craft | workshop | both | village..metropolis | 3-6 x 3-5 | 1-2 | M8 | buy, brew, work_shift |
| 63 | `shambles` | Shambles | craft | workshop | urban | town..metropolis | 3-6 x 3-5 | 1-2 | M12 | buy, work_shift |
| 64 | `tannery` | Tannery | craft | workshop | urban | town..metropolis | 3-6 x 3-5 | 1-2 | M12 | buy, sell, craft, train_skill |
| 65 | `dyeworks` | Dye Works | craft | workshop | urban | town..metropolis | 3-6 x 3-5 | 1-2 | M12 | buy, sell, craft, train_skill |
| 66 | `weaver` | Weaver's Shop | craft | workshop | both | village..metropolis | 3-6 x 3-5 | 1-2 | M12 | buy, sell, craft, train_skill |
| 67 | `pottery` | Pottery | craft | workshop | both | village..metropolis | 3-6 x 3-5 | 1-2 | M12 | buy, sell, craft, train_skill |
| 68 | `glassworks` | Glassworks | craft | workshop | urban | town..metropolis | 3-6 x 3-5 | 1-2 | M12 | buy, sell, craft, train_skill |
| 69 | `cooperage` | Cooper and Carpenter | craft | workshop | both | village..metropolis | 3-6 x 3-5 | 1-2 | M12 | buy, sell, craft, train_skill |
| 70 | `goldsmith` | Goldsmith | craft | workshop | urban | city..metropolis | 3-6 x 3-5 | 1-2 | M12 | buy, sell, appraise, burgle |
| 71 | `armourer` | Armourer | craft | workshop | urban | town..metropolis | 3-6 x 3-5 | 1-2 | M8 | buy, sell, repair, forge |
| 72 | `bowyer` | Bowyer and Fletcher | craft | workshop | both | village..metropolis | 3-6 x 3-5 | 1-2 | M12 | buy, sell, craft, train_skill |
| 73 | `apothecary` | Apothecary | craft | workshop | both | village..metropolis | 3-6 x 3-5 | 1-2 | M8 | buy, sell_herbs, cure, alchemy |
| 74 | `alchemist` | Alchemist's Workshop | craft | workshop | urban | town..metropolis | 3-6 x 3-5 | 1-2 | M9 | buy_reagents, alchemy, research, report_unlicensed |
| 75 | `guildhall` | Guildhall | craft | hall | urban | town..metropolis | 6-12 x 4-8 | 2-2 (3 if allowed) | M7 | join_faction, rank_up, take_job, train_skill |
| 76 | `chapel` | Chapel | religious | temple | both | hamlet..town | 4-7 x 3-5 | 1-1 | M4 lite | pray, make_offering, bless_item, confess |
| 77 | `temple` | Temple | religious | temple | urban | town..metropolis | 8-14 x 6-10 | 1-2 tall | M7 | pray, make_offering, bless_item, heal |
| 78 | `cathedral` | Cathedral | religious | temple | urban | city..metropolis | 16-30 x 10-16 | 1-2 tall | M8 | pray, confess, bless_item, pay_tithe |
| 79 | `monastery` | Monastery | religious | temple | rural | hamlet..town | 16-30 x 16-30 | 1-2 | M8 | pray, research, heal, buy_ale_books |
| 80 | `hermitage` | Hermitage | religious | temple | wild | hamlet..metropolis | 2-3 x 2-3 | 1-1 | M8 | pray, hear_lore, heal, train_skill |
| 81 | `stone_circle` | Stone Circle | religious | temple | wild | hamlet..metropolis | 6-16 x 6-16 | 1-1 | M8 | pray, make_offering, witness_rite, ley_magic |
| 82 | `grove_sanctuary` | Sacred Grove | religious | temple | wild | hamlet..metropolis | 8-16 x 8-16 | 1-1 | M4 lite | pray, make_offering, bargain, set_fire |
| 83 | `sky_altar` | Sky Altar | religious | temple | wild | hamlet..metropolis | 4-8 x 4-8 | 1-1 | M12 | pray, make_offering, read_omens |
| 84 | `ancestor_hall` | Ancestor Hall | religious | temple | both | hamlet..metropolis | 6-10 x 4-6 | 1-1 | M12 | pray, make_offering, read_lineage, deface_name |
| 85 | `mystery_sanctum` | Sanctum | religious | temple | urban | town..metropolis | 4-8 x 4-6 | 1-1 | M12 | join_faction, rank_up, witness_rite, expose |
| 86 | `twin_temple` | Twin Temple | religious | temple | urban | town..metropolis | 10-16 x 6-10 | 1-2 | M12 | pray, make_offering, take_job |
| 87 | `holy_well` | Holy Well | religious | well | wild | hamlet..metropolis | 2-4 x 2-4 | 1-1 | M12 | pray, heal, tie_rag, poison |
| 88 | `pilgrim_hospice` | Pilgrim Hospice | religious | hospice* | wild | hamlet..metropolis | 6-10 x 4-6 | 2-2 | M8 | sleep, eat, heal, take_job |
| 89 | `churchyard` | Churchyard | religious | crypt | both | hamlet..metropolis | 6-16 x 6-16 | 1-1 | M5 | bury, exhume, pray, hear_ghosts |
| 90 | `crypt` | Crypt | religious | crypt | both | village..metropolis | 4-10 x 4-10 | 1-1 | M5 | bury, exhume, loot, cleanse (dark) |
| 91 | `barrow` | Barrow | religious | crypt | wild | hamlet..metropolis | 6-14 x 4-10 | 1-1 | M5 | exhume, loot, pay_respects (dark) |
| 92 | `pyre_ground` | Pyre Ground | religious | crypt | wild | hamlet..metropolis | 4-8 x 4-8 | 1-1 | M8 | witness_rite, bury (dark) |
| 93 | `sky_burial_tower` | Tower of Silence | religious | crypt | wild | hamlet..metropolis | 3-6 x 3-6 | 1-3 tall | M12 | witness_rite, loot (dark) |
| 94 | `columbarium` | Urn Wall | religious | crypt | urban | village..metropolis | 4-10 x 2-4 | 1-2 | M12 | pay_respects, read_lineage, loot |
| 95 | `manor_house` | Manor House | seat | seat* | rural | hamlet..town | 6-10 x 4-6 | 2-2 | M7 | petition, take_job, pay_tithe, attend_feast |
| 96 | `fortified_manor` | Fortified Manor | seat | seat* | rural | hamlet..town | 8-14 x 8-14 | 2-2 (3 if allowed) | M7 | petition, take_job, siege, infiltrate |
| 97 | `motte_and_bailey` | Motte and Bailey | seat | seat* | both | hamlet..town | 20-40 x 20-40 | 1-3 tall | M7 | petition, siege, set_fire, recruit |
| 98 | `stone_keep` | Stone Keep | seat | seat* | both | village..city | 10-16 x 10-16 | 3-4 tall | M7 | petition, take_job, stand_trial, siege |
| 99 | `tower_house` | Tower House | seat | seat* | rural | hamlet..town | 5-8 x 5-8 | 3-5 tall | M8 | petition, feud, siege |
| 100 | `concentric_castle` | Castle | seat | seat* | both | town..metropolis | 40-64 x 40-64 | 2-4 tall | M8 | petition, stand_trial, join_faction, rank_up |
| 101 | `palace` | Palace | seat | seat* | urban | city..metropolis | 30-64 x 24-50 | 2-2 (3 if allowed) | M8 | petition, attend_court, join_faction, rank_up |
| 102 | `citadel` | Citadel | seat | seat* | urban | city..metropolis | 30-60 x 30-60 | 2-4 tall | M12 | recruit, petition, siege, infiltrate |
| 103 | `temple_citadel` | Temple-Citadel | seat | seat* | urban | town..metropolis | 30-60 x 24-50 | 2-3 tall | M12 | petition, confess, stand_trial, join_faction |
| 104 | `hillfort` | Hillfort | seat | seat* | wild | hamlet..town | 30-64 x 24-64 | 1-1 | M7 | petition, siege, feast |
| 105 | `river_fort` | River Fort | seat | seat* | both | village..city | 16-30 x 12-24 | 2-2 (3 if allowed) | M12 | pay_toll, smuggle, siege |
| 106 | `clan_hall` | Clan Hall | seat | seat* | both | hamlet..city | 10-18 x 5-8 | 1-1 | M7 | petition, feast, duel, speak_at_assembly |
| 107 | `council_hall` | Council Hall | seat | seat* | urban | town..metropolis | 10-16 x 6-10 | 2-3 tall | M7 | petition, vote, speak_at_assembly, bribe |
| 108 | `colonial_stockade` | Stockade Fort | seat | seat* | both | hamlet..town | 20-40 x 20-40 | 1-2 | M12 | petition, trade, recruit, take_job |
| 109 | `khan_camp` | Great Camp | seat | seat* | wild | hamlet..metropolis | 20-40 x 20-40 | 1-1 | M12 | petition, horse_games, duel, swear_oath |
| 110 | `boss_hall` | Boss's Hall | seat | seat* | wild | hamlet..metropolis | 8-16 x 6-12 | 1-2 | M5 | parley, trade, raid, rescue_captives (dark) |
| 111 | `palisade` | Palisade | defence | wall | both | hamlet..town | 1-1 x 20-200 | 1-1 | M5 | climb, set_fire, siege |
| 112 | `earthwork` | Earthwork | defence | wall | both | hamlet..city | 2-4 x 20-200 | 1-1 | M5 | climb |
| 113 | `curtain_wall` | Town Wall | defence | wall | urban | town..metropolis | 1-3 x 40-400 | 1-2 tall | M8 | climb, siege, smuggle, pay_toll |
| 114 | `gatehouse` | Gatehouse | defence | gate | urban | village..metropolis | 6-10 x 6-10 | 2-3 tall | M8 | pay_toll, evade_toll, smuggle, siege |
| 115 | `wall_tower` | Wall Tower | defence | tower* | urban | town..metropolis | 3-6 x 3-6 | 2-4 tall | M8 | climb, siege |
| 116 | `sea_wall` | Sea Wall | defence | wall | both | hamlet..metropolis | 2-4 x 20-300 | 1-1 | M8 | sabotage, repair |
| 117 | `gallows` | Gallows | dark | gallows | both | village..metropolis | 2-4 x 2-4 | 1-1 | M5 | witness_execution, cut_down_hanged, rescue_condemned (dark) |
| 118 | `gibbet` | Gibbet | dark | gallows | wild | hamlet..metropolis | 1-2 x 1-2 | 1-1 | M5 | cut_down_hanged, read_the_warning (dark) |
| 119 | `execution_scaffold` | Execution Scaffold | dark | gallows | urban | town..metropolis | 3-6 x 3-6 | 1-1 | M7 | witness_execution, rescue_condemned, heckle (dark) |
| 120 | `plague_house` | Plague House | dark | hospice* | both | village..metropolis | 3-6 x 3-5 | 1-2 | M5 | cure, loot, rescue, burn_it (dark) |
| 121 | `leper_house` | Lazar House | dark | hospice* | wild | town..metropolis | 6-12 x 4-6 | 1-1 | M12 | give_alms, cure, hide (dark) |
| 122 | `ossuary` | Ossuary | dark | crypt | both | village..metropolis | 4-8 x 4-8 | 1-1 | M5 | pray, exhume, loot (dark) |
| 123 | `necropolis_quarter` | Necropolis | dark | crypt | both | town..metropolis | 20-60 x 20-60 | 1-1 | M12 | pay_respects, exhume, loot, cleanse (dark) |
| 124 | `mausoleum` | Mausoleum | dark | crypt | both | village..metropolis | 3-6 x 3-6 | 1-1 | M8 | loot, pay_respects, read_lineage (dark) |
| 125 | `hex_hut` | Witch's Hut | dark | dwelling | wild | hamlet..metropolis | 2-4 x 2-3 | 1-1 | M5 | buy_potions, bargain, cure, take_job (dark) |
| 126 | `cult_lodge` | Cult Lodge | dark | temple | both | village..metropolis | 4-8 x 4-6 | 1-2 | M5 | join_faction, expose, infiltrate, rescue_victim (dark) |
| 127 | `anatomy_theatre` | Anatomy Theatre | dark | venue* | urban | city..metropolis | 6-10 x 6-10 | 2-2 | M12 | watch_show, sell_corpse, research, train_skill (dark) |
| 128 | `mass_grave` | Mass Grave | dark | crypt | wild | hamlet..metropolis | 6-16 x 4-10 | 1-1 | M8 | pay_respects, loot, lay_the_dead (dark) |
| 129 | `bandit_hideout` | Bandit Hideout | dark | dwelling | wild | hamlet..metropolis | 4-10 x 4-10 | 1-1 | M5 | raid, parley, join, rescue_captive (dark) |
| 130 | `stabbur` | Stabbur | rural | granary | rural | hamlet..town | 2-3 x 2-3 | 2-2 | M8 | steal, set_fire, store_goods, sleep |
| 131 | `corn_kiln` | Corn Kiln | rural | granary | rural | hamlet..town | 2-3 x 2-3 | 1-1 | M8 | work_shift, set_fire, steal, hear_rumours |
| 132 | `bellows_house` | Bellows House | craft | mill | both | village..metropolis | 3-4 x 2-3 | 1-2 | M8 | work_shift, sabotage, repair, hear_rumours |

**How groups differ, in one line each.**
- **Rural** buildings follow resources and farms. They stand alone or in loose clusters, have yards and outbuildings, and keep dawn-to-dusk hours.
- **Urban** buildings share party walls, stack up to the storey cap, have shopfronts and cellars, and are sorted into districts.
- **Commerce** types are the economy you can see: price boards, stalls, warehouses.
- **Craft** types are one workshop per craft, each with its own station, smell and edge-of-town placement rule.
- **Religious** types follow faith structure and death customs.
- **Seats** follow government, tier, threat and era.
- **Defence** follows threat and wealth.
- **Dark** types are places and events (owner decision 3) gated by `content.dark_places` and dressed by `content.gore`.

## 5. Interiors (room programs)

- **72 room kinds** in `_vocab.json → rooms`. Each lists its kits, drawn from the real reference functions:
  - `dk.*` (`DungeonKit.table`, `bench`, `keg`, `armour`…), `bk.*` (`BedroomKit.bed`, `four_poster`, `bunk`, `wardrobe`, `bathtub`…);
  - set-piece parts: `inn._bar`/`_hearth`/`_stage`/`_balcony`, `shop._counter`/`_shelves`/`_weapon_wall`, `chapel._pew`/`_niche`/`_sarcophagus`, `prison._cell`/`_guardroom`/`_interrogation`, `uc._cellar`/`_drains`, `rooms._paupers`/`_gilded`/`_secret_wardrobe`;
  - `planned:` kits for what does not exist yet: `anvil`, `forge_hearth`, `quench_trough`, `loom`, `dye_vat`, `tan_pit`, `oven`, `brew_copper`, `millstones`, `printing_press`, `throne`, `dais`, `stall`, `price_board`, `bath_pool`, `rack_weapons`, `strongbox`, `altar`, `font`, `bookshelf`, `lectern`, `sick_bed`, `net_rack`, `smoking_rack`, `portcullis`, `crenel`, `skull_grid`…
- **Counts and kit placement** are drawn on `content.interior_clutter` (CNT_Interior), knob `content.clutter`.
- **Wealth upgrades rooms in place**: `rooms._paupers` → `_company` → `_gilded`/`_damask`, and the culture `wealth_ladder` unlocks oriels, carved bays and stone ground floors.
- **Gore-gated rooms** (`interrogation`, `anatomy_floor`) and dark rooms (`crypt_vault`, `ossuary_gallery`, `gaol_cell`) follow STYLE_RULES §7. They never appear in the cosy layer except as an event.
- **The vignette rule.** Until set pieces are relocatable (CONTENT_LIFT §6, M5), a type whose `vignette` is `inn`, `shop`, `chapel` or `prison` may use that hero room as its main room, but **only one building per 2 × 2 km uses each hero room** (at M4: the valley's one inn-tavern with the Chronicle book, one general store, one chapel). Every other tavern, shop and chapel builds its main room by grammar from the same part kits (`inn._bar`, `inn._hearth`, `shop._counter`, `chapel._pew`) in a new arrangement, so interiors do not repeat across hamlets (P4). At M4 there is no separate inn type: the tavern has guest rooms.
- **Slots.** Every room kind exposes `slots{work, sleep, sit, store, owner_scope}` (`_vocab.rooms`). GAPS G-24 schedules anchor NPCs to work, sleep and sit slots; G-15 ownership and locks read `owner_scope` (household, business, renter, faith, faction, public).

## 6. Sim facts on buildings (P3)

Every type reacts to the same facts (`_vocab.fact_defaults`), each with a stream and a knob:

| Fact | Shows as |
|---|---|
| owner wealth / faction treasury band | wealth ladder (roof, infill), room upgrades, ornament rate, footprint toward the max |
| age (`Building.built`, `content.age_bias`) | ageing pass: north-face moss, sag, patched plaster, darker plinth (STYLE D15) |
| condition (25 % buckets) | scorched / burnt / collapsed states, boarded windows (STYLE §8) |
| damage history | history marks (§8.6) |
| faction | heraldic banners on seats, gates, guildhalls; guard dress |
| style_culture *(requested field)* | the builder's proportions survive a conquest, so old quarters stay in the old style |
| policy | 24 policy surfaces (`_vocab.policy_surfaces`): toll bar, full tithe barn, curfew bell and shut gates, licence plaque, occupied gallows, fire buckets on walls, alms window, offering shelves… |
| prosperity / unrest | stock in windows and stalls, or empty shelves; daubed slogans, boarded shopfronts |
| season / holiday | decor kits (bunting, lanterns, effigies, mourning black) |

Type-specific facts sit on the type. Examples:
- the granary's fill level is the town's food security;
- the smithy's fuel (from CRAFTING's biome fuel table) decides its heat and colour of smoke (§9.3);
- a half-built cathedral is a decline mark;
- the motte mound survives the keep that replaces it;
- the playhouse's current play dramatises the player's most salient deed.

## 7. Variation matrix

### 7.1 Precedence (how the axes combine)

1. **Type (Chronicle).**
   - `BuildIntent{type}` comes from demand by role, tier rules and the government, faith and faction tables.
   - Ties are broken on `settlement.growth` (ECO_Growth), knob `settlement.growth_rate`.
   - The sim needs only `type` and `role`.
2. **Exclusions.** A biome's `excluded[]` and the tech band remove types before step 1 scores them. There are no watermills on the tundra and no barns in the mangrove.
3. **Archetype.**
   - Order: culture `role_variants` (by role), then culture `type_variants`, then biome special or boost variant, then the type default.
   - Where more than one archetype fits, the pick is weighted on `content.building` (CNT_BuildingPlan), knob `content.variety`.
4. **Materials, roof, foundation, layout.**
   - These come from the biome `settlement` block with chance `culture.biome_adaptation`, otherwise from the culture's `materials_default`.
   - A culture `biome_variants` entry overrides both. This is CULTURES §7.2 unchanged.
5. **Climate adaptations always apply.** Physics beats taste: stilts in mangrove, sod and half-sunk walls in tundra, windcatchers in desert, cliff-cut fronts in canyon, ash gutters in the ashlands, even for a foreign culture.
6. **Proportions, motifs, ornament and colours** always come from the builder's `style_culture`, scaled by `culture.style_spread`.
7. **Era** of construction (§7.6).
8. **Wealth** (§7.7).
9. **Faction heraldry and policy surfaces.**
10. **History and condition** (§8.6).
11. **Dark and gore** (surfacing only, never sim state).

### 7.2 Biome

Materials, roofs, foundations and `layout_bias` stay in `data/biomes/*.json`. The matrix adds four things per biome:
- the climate adaptations every building gets;
- what defensive walls and seats are built of;
- the mill (forge fuel per biome is CRAFTING's single `biome_fuel` table, not repeated here);
- which types never appear (`excluded`) and which are common (`boost`);
- the milestone at which the biome ships and its **signature types** (lint S7): at least 2 type-level signatures (a boosted type reachable at the biome's `max_tier`, a biome-special variant, or one visible absence) rolled out by that milestone. All 37 biomes pass, including the six shipped by M4.

Boosts and seat forms are reachable: every boosted type and seat form fits the biome's `max_tier` (lint S2). The integration pass replaced the unreachable ones (academy and glassworks in crystal_barrens, academy in skyshard_reach, dyeworks in fungal_forest, plague houses in blighted_land, the necropolis quarter on necropolis_plain, citadels in alpine and warscar, the palace in blossom_vale).

Every one of the 37 biomes' `special_buildings` maps to a type and variant: `stave_church` → chapel, `vent_forge` → smithy, `kraal` → farmstead, `qanat_head` → cistern, and so on.

| Biome | Ships | Climate adaptations (every building) | Defence build | Seat form | Mill | Never built | Boosted | Signature types (lint S7) |
|---|---|---|---|---|---|---|---|---|
| `alpine` | M8 | low_slab_roofs_weighted_with_stones; avalanche_wedges; snow_galleries; terraces | curtain_wall(pass_wall) | stone_keep(pass)\|tower_house | watermill(overshot) | windmill | pilgrim_hospice x2, watchtower x1.5 | pilgrim_hospice, watchtower, cottage:chalet, no_windmill |
| `archipelago` | M12 | stone_footing; boat_sheds_at_every_house | curtain_wall(island) | island_keep | windmill | - | wharf x2, beacon x2, lighthouse x1.5 | wharf, beacon, lighthouse, chapel:island_chapel |
| `ashlands` | M12 | basalt; low_slab_roofs; ash_gutters; radial_away_from_cone | basalt (ash_wall) | stone_keep(basalt)\|hold_hall | none | - | smithy x2, armourer x2, bathhouse x1.5 | smithy, armourer, bathhouse, curtain_wall:basalt |
| `badlands` | M12 | adobe; compact_fortified; cisterns | adobe_wall | kasbah | animal_mill | watermill, fishery | cistern x2, quarry x1.5 | cistern, quarry, library:fossil_hall, no_watermill |
| `birch_hills` | M8 | painted_plank_walls; turf_roofs; drying_racks | palisade | clan_hall\|stone_keep | watermill | - | bathhouse x1.5 | bathhouse, chapel:stave_church |
| `blighted_land` | M8 | warped_shingle; boarded_windows; abandoned_houses | palisade(warded) | ruined_keep | none | - | pyre_ground x2, mass_grave x2 | pyre_ground, mass_grave, chapel:sealed_church |
| `blossom_vale` | M8 | pink_limewash; flower_boxes_x2; orchards | hedge_bank\|none | manor_house\|manor_house(pleasure_garden) | watermill | - | brewery x1.5 | brewery, market_cross:flower_market, wayside_shrine:fey_offering_stone |
| `chalk_downs` | M8 | flint_walls; steep_thatch; spring_line_sites | earthwork\|curtain_wall(flint) | hillfort(old)\|stone_keep | windmill | - | hillfort x2, barrow x2, windmill x1.5 | hillfort, barrow, windmill, chapel:flint_church, farmstead:sheep_fold, well:dew_pond |
| `coastal_cliffs` | M8 | slate_and_stone; roped_roofs_in_gales; houses_in_lee | curtain_wall(harbour) | stone_keep(headland) | windmill | - | lighthouse x2, fishery x2, wharf x1.5 | lighthouse, fishery, wharf, sea_wall:harbour_wall, chapel:chapel_of_drowned, watchtower:lookout |
| `crystal_barrens` | M12 | quartz_courses; iron_frames; mining_camp_layout | stone | stone_keep\|tower_house | none | farmstead | mine_head x2, kiln_works x2, hermitage x1.5 | mine_head, kiln_works, hermitage, guildhall:cutters, glassworks:lens_works, no_farmstead |
| `deepwood` | M4 | platforms_in_giant_trees; turf_and_bark; no_open_fields | palisade(giant_logs)\|none | clan_hall(tree)\|motte_and_bailey | none\|watermill | windmill | grove_sanctuary x2, hunting_lodge x1.5 | grove_sanctuary, hunting_lodge, cottage:treehouse, no_windmill |
| `desert_dunes` | M12 | thick_walls; small_windows; courtyard_plans; windcatchers; roof_terraces; shade_awnings | mudbrick | kasbah\|courtyard_palace | noria | watermill, barn, fishery, sawmill | cistern x3, caravanserai x2 | cistern, caravanserai, no_watermill |
| `fen` | M8 | stilts; causeways; tarred_black_boards; stepped_gables | earthwork(dike)+causeway_gate | river_fort\|polder_hall | windmill(drainage) | quarry | windmill x3, fishery x1.5, sea_wall x1.5 | windmill, fishery, sea_wall, gatehouse:causeway_gate |
| `fungal_forest` | M12 | stem_houses_in_giant_caps; no_foundations | spore_hedge\|palisade(stem) | stem_tower | none | windmill | apothecary x2, hex_hut x1.5 | apothecary, hex_hut, cottage:stem_house, farmstead:spore_garden, dyeworks:spore_dye, no_windmill |
| `glacier` | M12 | ice_block_domes; dug_in; no_fields | ice_wall | dug_in_hall | none | farmstead, watermill, windmill, barn, granary, sawmill, tannery, dyeworks, bathhouse | - | wayside_shrine:ice_shrine, shepherd_hut:guide_hut, no_farmstead |
| `highland_moor` | M8 | low_drystone; roped_thatch; no_braces; byre_under_one_roof | drystone | tower_house\|hillfort | watermill(click_mill) | - | tower_house x2, shepherd_hut x2 | tower_house, shepherd_hut, longhouse:blackhouse, brewery:still_house |
| `jungle` | M12 | stilts; steep_palm_thatch; longhouse_stilts; overgrowth_on_old_stone | palisade | stilt_great_house\|ziggurat_reuse | none | windmill | longhouse x2 | longhouse, wharf:canoe_landing, wayside_shrine:platform, no_windmill |
| `karst` | M12 | cliff_cut_terraces; terracotta; cave_houses | curtain_wall(limestone) | cliff_palace\|stone_keep | watermill | - | kiln_works x2, cistern x1.5 | kiln_works, cistern, cottage:cave_house, wayside_shrine:ladder_shrine |
| `lakeland` | M4 | piles_at_shore; boathouses_under_houses; reed_thatch | palisade+water | river_fort\|stone_keep_on_isle | watermill | - | fishery x2, wharf x2, bridge x1.5 | fishery, wharf, bridge |
| `mangrove` | M12 | stilts; plank_walkways_between_all_buildings; boat_landing_per_house; raised_storage | palisade(stilt) | stilt_great_house | none | watermill, windmill, quarry, barn | fishery x3, bridge x3 | fishery, bridge, wharf:jetty, no_watermill |
| `mixed_forest` | M3 | timber_rich: log/plank infill, shingle; clearings | palisade | motte_and_bailey\|stone_keep | watermill | - | charcoal_camp x2, sawmill x1.5, hunting_lodge x1.5 | charcoal_camp, sawmill, hunting_lodge |
| `necropolis_plain` | M8 | tombstone_reuse; slate; pilgrim_road | curtain_wall(old) | stone_keep | windmill | - | mausoleum x2, ossuary x2, churchyard x2 | mausoleum, ossuary, churchyard, chapel:chapel_of_rest, quarry:mason_yard, tavern:mourners_inn, chapel:bell_tower |
| `oasis` | M12 | courtyard_plans; tilework; palm_shade; water_channels | mudbrick\|sandstone | courtyard_palace | noria | - | caravanserai x3, covered_bazaar x2, bathhouse x1.5 | caravanserai, covered_bazaar, bathhouse, cistern:water_court, cistern:qanat_head |
| `obsidian_fields` | M12 | basalt+obsidian_mirror_courses; fortified_compact | basalt | stone_keep(obsidian) | none | farmstead, watermill | smithy x1.5 | smithy, wayside_shrine:mirror_shrine, no_farmstead |
| `pine_upland` | M3 | log_cabins; steep_shingle; stone_footing_on_slope | palisade(log) | stone_keep(granite)\|tower_house | watermill(overshot) | - | sawmill x2, mine_head x1.5, watchtower x1.3 | sawmill, mine_head, cottage:log_cabin |
| `redrock_canyon` | M12 | cliff_cut; adobe_flat_roofs_with_vigas; ladders_not_stairs; alcove_granaries | adobe_wall\|cliff_face | cliff_palace | animal_mill | watermill, barn | cistern x2 | cistern, chapel:kiva, granary:alcove, no_watermill |
| `river_delta` | M12 | mudbrick_on_raised_mounds; levees; canals; flood_marks | mudbrick+levee | palace(mudbrick)\|temple_citadel | noria\|watermill | - | granary x2, wharf x1.5, library x1.5 | granary, wharf, library, bridge:canal |
| `salt_marsh` | M8 | raised_mounds; sea_walls; silvered_boards | sea_wall+earthwork | river_fort\|fortified_manor | watermill(tide) | - | salt_works x3, sea_wall x2 | salt_works, sea_wall, watermill:tide |
| `savanna` | M12 | round_daub_houses; conical_thatch; kraal_rings; raised_granaries | thorn_boma | royal_kraal(clan_hall ring) | none | - | granary x1.5 | granary, farmstead:kraal |
| `skyshard_reach` | M12 | chained_isles; lifts; mage_enclave | none\|curtain_wall(isle) | tower_house | windmill | - | stone_circle x2, hermitage x2 | stone_circle, hermitage, academy:mage_tower, bridge:chain_lift, library:observatory |
| `steppe` | M8 | felt_round_tents; mobile_camps; winter_quarters_adobe | rammed_earth\|none | khan_camp | none | watermill | herder_camp x3, posting_house x2 | herder_camp, posting_house, barrow:kurgan, no_watermill |
| `taiga` | M8 | log_walls; turf_roofs; double_door_cold_lock; smokehouses | palisade(stockade) | clan_hall\|motte_and_bailey | watermill | - | longhouse x2, palisade x1.5 | longhouse, palisade, fishery:smokehouse, bathhouse:sauna |
| `temperate_meadow` | M3 | none (baseline) | palisade>curtain_wall | stone_keep\|palace | watermill | - | farmstead x1.5, watermill x1.5 | farmstead, watermill, granary:tithe, market_cross:village_green |
| `tundra` | M12 | half_sunk; sod_walls; whalebone_or_bone_frames; no_cellars (permafrost); airlock_tunnel_door | ice_wall\|none | turf_hall\|khan_camp | none | watermill, windmill, farmstead, granary, sawmill, quarry | herder_camp x3 | herder_camp, no_watermill |
| `underdeep` | M4 | dug_in; tunnel_warren; no_roofs | rock_wall\|none | hold_hall (dug) | none | farmstead, windmill, watermill, wharf, lighthouse, beacon | mine_head x3 | mine_head, market_cross:loot_market, no_farmstead |
| `warscar` | M8 | patched_canvas; scaffolds; rebuild | earthwork(siege lines) | ruined_keep\|stone_keep(repaired) | watermill | - | mass_grave x2 | mass_grave, almshouse:field_hospital |
| `witchwood` | M8 | crooked_frames; hex_marks; pumpkin_lanterns | hedge_bank\|palisade(thorn) | tower_house\|manor_house | watermill | - | hex_hut x3, apothecary x1.5 | hex_hut, apothecary, wayside_shrine:hex_post, farmstead:pumpkin_patch |

### 7.3 Culture (coordinated with CULTURES.md)

CULTURES owns proportions, motifs, materials, `role_variants`, special buildings, faith and death customs. The structure layer adds only:
- seat-of-power preference;
- wall style (tower shape, crenel, gate form);
- district habits;
- type variants for types that have no core role (bathhouse → sauna, thermae or hammam; council hall → thing-stead or basilica).

All 11 cultures' `special_buildings` are mapped.

| Culture | Seat preference | Towers / crenels / gate | District habits | Type variants beyond role_variants |
|---|---|---|---|---|
| `canopy_kin` | clan_hall 4, council_hall 2 | platform / none / carved_post_gate | ring around a great tree or great house; walkways; canoe landings | clan_hall->great_house, chapel->spirit_house, granary->raised_rice_barn |
| `clanfolk` | tower_house 4, clan_hall 2, hillfort 2 | square_pele / corbelled_parapet / low_arch_with_yett | scattered crofts; clan seat on a knoll; gathering field | gaol->pit_prison, brewery->still_house |
| `fenfolk` | council_hall 3, river_fort 2, fortified_manor 1 | round_brick / stepped / causeway_gate | linear along dike; boat market; mills on the dike crest | execution_scaffold->drowning_cage, gibbet->sluice_gibbet, clan_hall->polder_hall |
| `fjordfolk` | clan_hall 4, motte_and_bailey 1, stone_keep 1, council_hall 2 | square_timber / none (fighting gallery) / timber_with_beast_heads | farmsteads strung along the shore; naust row; thing field outside | bathhouse->sauna, council_hall->thing_stead |
| `forgefolk` | stone_keep 2, council_hall 3, citadel 1 | squat_square / slab_merlons / rune_lintel_gate | terraced around the vent; craft streets by metal; ancestor hall at the top | smithy->vent_forge, council_hall->guild_republic_hall, bathhouse->hot_spring_bath |
| `goblin_warren` | boss_hall 5 | lookout_pole / spikes / junk_barricade | warren around the boss hall; loot heap is the market | market_cross->loot_heap, gallows->hanging_cage |
| `hearthfolk` | manor_house 3, motte_and_bailey 1, stone_keep 2, concentric_castle 1, palace 1 | round / square / twin_tower_arch | village_green core; market cross at junction; church on high ground | bathhouse->bath_house, guildhall->timber_guildhall |
| `hedgefolk` | clan_hall 2, manor_house 2, council_hall 2, tower_house 1 | crooked_round / none / hedge_arch | huddled lanes; round doors into banks; moot tree | clan_hall->moot_tree_house, gallows->hanging_oak, palisade->hedge_bank |
| `imperial` | citadel 2, palace 3, council_hall 2, concentric_castle 1 | square / square_merlons / triumphal_arch_gate | grid insulae; forum at the crossing of the two main streets; baths and aqueduct in cities; tombs along roads outside gates | bathhouse->thermae, council_hall->basilica, barracks->castrum, market_cross->forum, palace->basilica_palace |
| `steppe_riders` | khan_camp 5, clan_hall 1 | none / none / standard_poles | camp ring; khan's tent at the centre facing the dawn; horse lines outside | tavern->kumis_tent, bathhouse->none, barracks->horse_lines |
| `wellfolk` | palace 3, council_hall 2, temple_citadel 2, citadel 1 | square_tapered / stepped_merlons / horseshoe_arch_bent_entrance | quarters by trade around the spring; covered bazaar spine; dead-end lanes for shade | bathhouse->hammam, palace->courtyard_palace, inn->caravanserai, gaol->well_prison |

### 7.4 Faction and realm

**Government → seat of power.** Weights per tier. Conditions in brackets are gates, not weights. The pick is drawn at the seat's BuildIntent on `settlement.growth`, scaled by `settlement.seat_grandeur` *(requested)*.

| Government | hamlet | village | town | city | metropolis | Also builds | Placement |
|---|---|---|---|---|---|---|---|
| monarchy | manor_house 4, fortified_manor (threat), motte_and_bailey (era:founding) | manor_house 3, fortified_manor 2, motte_and_bailey (era:founding), stone_keep 1 | stone_keep 3, fortified_manor 1, concentric_castle (threat>=0.5 & prosperity>=0.5) | concentric_castle 3, palace (threat<0.4), citadel 1 | palace 4, citadel 2, concentric_castle 1 | moot_hall (town+); courthouse (town+); barracks | highest defensible ground; palace at the head of the main axis |
| council | moot_hall (tier>=village) | moot_hall 3 | council_hall 4 | council_hall 4, citadel (threat>=0.5) | council_hall 4, citadel 1 | guildhall per guild; courthouse | on the market square; bell tower is the tallest civic object |
| theocracy | chapel 3 | chapel 2, temple 1 | temple_citadel 3, temple 1 | temple_citadel 4, cathedral 2 | temple_citadel 4, cathedral 3 | monastery near; courthouse (religious court); execution_scaffold (stake under magic_ban) | high ground or over the sacred spring (culture.faith.temple.placement) |
| free_city | - | moot_hall 3 | council_hall 3 | council_hall 3, palace (prosperity>=0.7 (merchant prince)), citadel (threat>=0.6) | council_hall 3, palace 2 | exchange; guildhall per guild; warehouse x N; market_hall | council hall and exchange face each other across the market |
| chiefdom | clan_hall 3, hillfort (elevation hilltop), tower_house (culture clanfolk) | clan_hall 3, hillfort 2, tower_house 1 | clan_hall 3, hillfort 1, motte_and_bailey 1 | clan_hall 2, stone_keep 2 | clan_hall 2, stone_keep 2 | gathering field; feast hall | centre of the settlement on a knoll; hillfort on the nearest summit |

**Faction kinds.**
- *VassalHolding*: one tier smaller, quartered arms.
- *Guild*: a guildhall whose variant is the guild template (merchants, smiths, masons, weavers, brewers, fishers, physicians, carters, mages, thieves (hidden behind a gaming house), mercenaries, scribes). Members' shops carry the guild sign.
- *Order*: a monastery, or a military commandery, plus a pilgrim hospice.
- *Cult*: a cult lodge (dark) or a mystery sanctum.
- *Colony*: a stockade first, then a grid town, then the realm's government seat.
- *CityState*: built as a free city.
- *MonsterTribe*: a boss hall.
- *BanditCompany*: a hideout, or a seized ruin.

**Heraldry** comes from `Faction.heraldry_seed`, through the culture's `heraldry` weights (tinctures are palette groups, plus divisions and charge families). Charge nouns are in the theme. It appears on gatehouses, seat banners, guildhall fronts, guard tabards and the toll board. A conquest swaps banners the same day, while the stone arms over the gate stay until a `convert` intent *(requested)*.

### 7.5 Religion

| Faith structure (`_religion.json`) | Village | Town | City | Shrine density |
|---|---|---|---|---|
| pantheon | chapel (patron), shrine per domain | temple ×1–3 (one per major deity) | temples ×2–4, cathedral of the patron optional | ×1.0 |
| dualist | chapel with two altars | twin temple | twin temple + one temple per power | ×0.8 |
| monolatry | chapel | temple | **cathedral** (one great temple) + saints' chapels | ×0.6 |
| animist | grove sanctuary or stone circle, wayside shrines ×3 | grove, holy well | spirit-house-form temple, grove | ×3.0, **never** a cathedral |
| ancestor_veneration | ancestor hall | ancestor hall, urn wall | + temple | ×1.0; **every dwelling gains a shrine niche** |
| mystery | public wayside shrine only | hidden sanctum | sanctum + public cult temple | ×0.5 |

- **Temple form.** The culture's `faith.temple.form` (hall_tower, stave_hall, columned, small_chapel, brick_chapel, cairn, dome_court, spirit_house, grove, forge_hall, junk_chapel) sets massing and roof.
- **Placement.** `placement` (high_ground, headland, forum, by_water, dike_crest, hilltop, over_spring, great_tree, edge_of_wood, over_vent, deepest_room) sets the lot.
- **Iconography.** Anchor-deity symbols are carved on gables, doors and banners.
- **Burial.** `death_customs.burial` (17 keys) maps to churchyard, crypt, barrow (kurgan, ship barrow, clan cairn), pyre ground, tower of silence, urn wall (ash-urn, roadside tombs, domed tomb), ossuary, tree burial, ancestor cave, bog markers, or a funeral boat at the wharf.
- **Plague response** maps to the plague pit POI, pyre ground, a quarantine-isle lazar house, a sealed quarter (plague houses plus gates across lanes), bog sinking or abandonment.
- **Execution customs** (16 keys) map to gallows, gibbet, scaffold (block, drowning cage, stake, cliff drop, slag pit, exile stone), arena, exile canoe or trampling field.
- **Undead attitude** dresses crypts:
  - `ward`: grilles and sanctity lamps;
  - `commune`: open niches with offerings;
  - `use`: a locked workroom and missing bones.

### 7.6 Era and tech

Era is the **construction era of each building**, read from Chronicle history (deterministic):

| Era | When | What changes |
|---|---|---|
| founding | first 10 % of the settlement's age | timber, palisades, thatch; frontier seats (motte, stockade) |
| growth | default | culture default × biome |
| boom | prosperity ≥ 0.7 for 5 years, or a golden_age era | public buildings one wealth step up; stone guildhalls; a new wall ring outside the old |
| decline | prosperity falling, or dark_years, plague or famine eras | patching in mismatched material, subdivision, scaffolded unfinished projects |
| conquest | the owner's culture changes | new builds in the conqueror's style; the seat replaced or refaced; the temple re-dedicated (old symbols chiselled off, STYLE C4) |
| rebuild | after a fire or siege | `fire_customs.rebuild_upgrade` chance of the next ladder step; fresh shades |

**Tech band.** Fantasy is `medieval`. The M10 `prehistoric` band disables 10 types and replaces cottage → hide tent or post-ring house, keep → hillfort, temple → stone circle, market → barter ring, without touching core.

### 7.7 Wealth

The tiers are poor, common, wealthy and noble. Public buildings use the faction treasury band.

| Tier | Rooms | Ornament | Condition | Roof (culture wealth_ladder) | Size |
|---|---|---|---|---|---|
| poor | minimum, `rooms._paupers` | ×0.3 | −1 bucket | step 0 | minimum |
| common | middle | ×1.0 | 0 | step 0–1 | middle |
| wealthy | maximum, `_company`, wealthy unlocks | ×1.4 | +1 | step 1–2 | near maximum |
| noble | maximum plus optional rooms, `_gilded`/`_damask`, noble unlocks | ×1.8 | +1 | step 2 | maximum |

`policy.sumptuary` caps unlocks below noble rank.

### 7.8 Worked examples

Full inputs and resolved fields are in `data/structures/examples.json`. Each becomes a contact-sheet gate when the planners exist.

| # | Inputs | Result (abridged) | What the player notices in 10 minutes |
|---|---|---|---|
| 1 | **Oasis theocracy capital**: wellfolk, oasis, theocracy, monolatry, city; siege repulsed | radial around the spring inside a walled maze; **temple-citadel** (dome court over the spring); mudbrick walls, tapered towers, horseshoe bent-entrance gate, barbican from the siege; palm shade and water channels in every court; caravanserais by the trade gate; hammam; domed tombs; gate-post gallows; solar-lens forges (`hs.solar_lens`: clean heat to 1200 °C by day, cold at night) | night market in the Dry Month, water wardens at the cistern, the great dome over the palms, forges that stop at dusk |
| 2 | **Fen clan village**: clanfolk settlers in fen, chiefdom, animist | causeway-linear; **clan hall** with low drystone proportions but on stilts with reed thatch (adaptation beats taste); holy well with a rag tree; dike plus causeway gate; drainage windmills ×3; eel houses; clan cairn on the one dry knoll; **peat forge: max 1000 °C, cannot forge-weld steel** | you can tell who (plaid, low halls) and where (stilts); the smith sends you to the hills for charcoal |
| 3 | **Hearth market town**: meadow, monarchy, pantheon; great fire of 212, then a boom | organic; **stone keep** on the old motte (the mound survives); patron temple on the rise; short curtain wall from the boom; tithe barn, village green inside the town, stone guildhall; crossroads gallows outside the gate | the baseline look, and the fire of 212 is readable in fresh shingle among old thatch plus a firebreak lane |
| 4 | **Imperial colony in jungle**, beside canopy kin | grid **colonial stockade** with blockhouses; imperial proportions with biome adaptation halved, so tile roofs leak in the deluge; stilts forced even for imperials; columned temple versus spirit-house platforms; milestone at the gate; stone quay versus canoe landing | two building languages facing each other across a ditch |
| 5 | **Fjord port**: coastal cliffs, chief becomes king | harbour-cove linear, terraced; **mead hall** on the headland plus the first courses of a **stone keep**; stave church, chapel of the drowned, lighthouse, nausts; ship barrows and a pyre field; cliff-drop executions; sea-coal forges | a half-built keep says the chief became a king |
| 6 | **Forgefolk guild republic**: ashlands, council, ancestor veneration, fortress town (town: ashlands `max_tier`) | radial away from the cone; **hall of the guilds** plus a stone keep cut into the crater rim; forge temple over the vent; ancestor hall with name pillars; ash-urn wall; basalt ash wall; **vent forges** (`st.vent_forge`, `hs.volcanic_vent`: free heat to 1250 °C, control 0.5, sulphurous, so the smiths flux with lime; skill-60 masters still make fine blades with a brimstone reek); hot-spring bath; assay house | the busiest forges in the world, wild and sulphurous, and on the Night of Embers every forge is cold |
| 7 | **Steppe khanate**: steppe riders, chiefdom, dualist | camp ring; **great camp** (tent facing dawn); rag cairns and a sky altar; horse lines; kurgans; a tower of silence; winter quarters; dung fires at a bloomery (950 °C at best), so bronze and bought bar iron, never forge-welded steel | a town that will be gone next season; only the barrows stay |
| 8 | **Witchwood hamlet**: hedgefolk, council, mystery, gore low | huddled; **moot-tree house**; yew-ring burial in a grove; a sanctum behind an ordinary door; herbalist; hex posts; pumpkin lanterns; witch's hut in the wood (×3 boost); hanging-oak gallows (gore low: a hooded silhouette, cut down within a day) | crooked charm, copper not iron, and one tree nobody walks under after dark |

## 8. Settlement layout typology

### 8.1 Kinds

The tier comes from SIM_CONTRACT `Settlement.tier`. The kind is decided at founding from `founding_reason`, the faction and the site, and can change with history: a mining camp booms into a town, a fortress town loses its threat but keeps its walls.

| Kind | Tier | Founded on | Required | Layout weights | Districts | Walls |
|---|---|---|---|---|---|---|
| hamlet | hamlet | found.ford, found.crossroads, found.shrine, found.resource | cottage, well | organic 3, linear 2, scattered 2 | - | none unless threat (palisade/hedge) |
| village | village | found.ford, found.crossroads, found.shrine, found.harbour, found.resource | cottage, well, chapel\|culture temple, tavern, market_cross | organic 4, linear 3, radial 1 | - | palisade/earthwork if threat >= walls_threshold |
| market_town | town | found.crossroads, found.ford, found.harbour | market_cross\|market_hall, temple, inn, tavern, moot_hall, granary, smithy, seat (GOV) | organic 3, linear 2, radial 2, grid 1 | market, craft, temple, noble? | palisade -> curtain_wall by threat+prosperity |
| city | city | found.crossroads, found.harbour, found.ford | market_hall, temple x2, cathedral\|temple_citadel?, seat (GOV), guildhall x2+, curtain_wall (threat), gatehouse, warehouse, gaol, barracks, inn x2 | organic 2, radial 2, grid 2, linear 1 | market, craft, noble, temple, slum, docks?, garrison? | curtain_wall ring(s), towers, gatehouses |
| capital | city..metropolis | realm seat | palace\|temple_citadel\|council_hall (GOV), citadel\|concentric_castle (threat), cathedral\|great temple, exchange?, barracks x2, market_hall x2 | radial 3, grid 2, organic 1 | palace, noble, market, craft, temple, slum, docks?, garrison, foreign | two or more rings; the palace inner precinct walled |
| fortress_town | village..city | found.pass, found.border, found.ford | stone_keep\|citadel\|concentric_castle, curtain_wall, gatehouse, barracks, smithy, armourer, granary, cistern\|well x2 | radial 4, grid 1 | garrison, market, craft | always walled, regardless of current threat (built when threat was high) |
| port | village..metropolis | found.harbour | wharf, warehouse, fishery, tavern, lighthouse? (harbour mouth), customs (toll_house variant) | linear 3, organic 2, grid 1 | docks, market, slum, temple, noble (on the hill) | sea_wall + harbour chain; land walls by threat |
| mining_camp | hamlet..town | found.mine | mine_head, tavern, smithy, dormitory housing (tenement variant: bunkhouse) | linear 3, scattered 2 | works, camp | stockade if raided |
| monastery_town | hamlet..town | found.shrine | monastery, pilgrim_hospice\|inn, market_cross | radial 3, linear 2 | precinct, market | precinct wall (low) around the monastery only |
| colony | hamlet..town | POL_Colony | colonial_stockade, warehouse, wharf\|trading_post, chapel | grid 5 | fort, grid, native? | stockade first; a stone curtain only at town |
| nomad_camp | hamlet..town | culture mobile | herder_camp x N, khan_camp (if seat) | camp_ring 5 | - | none |
| warren | hamlet..village | lair/ruin Site (MonsterTribe) | boss_hall, loot_heap (market_cross variant) | tunnel_warren 4, huddled 2 | - | junk barricade |

### 8.2 Layouts: rural vs urban

| Base | Algorithm | Typical |
|---|---|---|
| organic | A\* roads on slope from the founding point, lots peeled off the frontage, market at the busiest junction, temple on high ground | rural default; old urban cores |
| grid | two main axes with orthogonal blocks; forum or market at the crossing | imperial towns, colonies, districts re-planned after a fire (cultures with `firebreak_willingness ≥ 1.0`) |
| radial | rings around a focus (keep, temple, spring, vent); radial streets to the gates; later rings outside earlier walls | fortress towns, capitals |
| linear | one spine (road, river bank, dike, levee, causeway, sea wall, valley), lots on both sides, back lanes | road villages, ports, fen and delta towns |
| scattered | farmsteads each on their own land; church, hall and tavern clustered at a crossroads | rural only (`settlement.rural_spread` *requested*) |
| camp_ring, clearing_ring, compact_walled, huddled, terraced, tunnel_warren, walkway_web | culture and biome specials | |

All 37 alias keys (every biome `layout_bias` value and every culture layout) map onto a base plus parameters (`layout_aliases`). For example:
- `causeway_linear` → linear with spine = causeway and stilts;
- `radial_away_from_cone` → radial around the vent, with the open sector facing away from the cone;
- `kraal_ring` → clearing ring around the kraal.

**Pick.** `kind.layout × culture.settlement.layout × (biome base × culture.biome_adaptation)`, drawn on `content.settlement_layout` (CNT_SettlementPlan), knob `content.variety`.

### 8.3 Districts

The 11 district kinds are market, craft, noble, temple, slum, docks, garrison, palace, foreign, precinct and edge. When they appear:
- town and above: market, craft, temple;
- city and above: noble and slum;
- capitals: palace, garrison, foreign;
- ports: docks.

The rules put the noble district upwind and uphill, and the slum downwind, downstream, on flood-prone ground or against the wall. Tannery, dye works, kilns, gallows, plague houses and pyre grounds go in the "edge". `settlement.district_contrast` *(requested)* scales the wealth gap between districts. The requested `Building.district` field records each building's district.

### 8.4 Walls by tier and threat

Walls start when threat ≥ `settlement.walls_threshold`. Threat = max(province danger, war exposure, raid history).

| Tier | Low threat | High threat |
|---|---|---|
| hamlet | none or a hedge | palisade + ditch |
| village | hedge bank | palisade + earthwork + timber gate |
| town | earthwork or an old palisade | curtain wall in the biome's wall material + 2–4 gatehouses + towers |
| city | an old curtain ring with open gates | curtain + towers every 6–8 bays×8 + barbican + citadel |
| metropolis | inner old ring with suburbs outside | two rings (the newer outside), citadel, river chain |

- **Material** comes from the biome's `wall` entry (palisade, drystone, mudbrick, basalt, rammed earth, thorn boma, ice). Stone also needs `resources.stone ≥ 0.15` or trade.
- **Style** (tower shape, crenels, gate) comes from the culture.
- **Each ring is a `BuildIntent{wall}` with a cause**, so the oldest ring becomes a street line or is quarried for stone.
- **Fortress towns** stay walled after the threat ends.

### 8.5 Rural vs urban, in one rule

**Rural** buildings take the land: scattered or organic plots, yards, fields, `dawn_dusk` and `seasonal` hours, and a single building per function (one smithy, one mill).

**Urban** buildings take the street: party walls (fire spreads from lot to lot unless a firebreak bay interrupts it), shopfronts, storeys up to the cap, cellars, districts, several buildings per function sized by demand, guild-controlled crafts, and civic types that only exist at town tier and above (courthouse, moot hall, gaol, watch house, theatre, library, bathhouse).

The same household role builds a farmstead in the country and a townhouse row in town.

### 8.6 History leaves marks

`history_marks` maps Chronicle events onto the affected buildings' ageing pass, on `content.ruins` (CNT_Ageing), with strength `content.history_marks` *(requested)*:

| Event | Marks | Lasts |
|---|---|---|
| siege | breach patched in a different stone; scorch on gate and towers; filled siege lines (warscar); mass grave; a new barbican | ~60 years |
| fire | burnt district until rebuilt; rebuilt bays in fresh shades and one ladder step up; a firebreak lane; grid re-plan (grid-minded cultures); a watch house built afterwards | ~40 years |
| boom | stone guildhall; a new wall ring outside the old; re-fronted townhouses; a half-built cathedral if the boom ends | permanent |
| plague | sealed-quarter gates, lime marks, plague pit, abandoned houses, churchyard extension | ~30 years |
| famine | empty granary, shuttered bakery, shanties outside the walls | ~5 years |
| conquest | citadel cut through the old streets; re-dedicated temple; a quarter in the conqueror's style; the old seat ruined or turned into a gaol | permanent |
| flood | flood lines on walls, houses raised on new plinths, a levee or sea wall built afterwards | ~50 years |
| decline | subdivided mansions, ruined outskirts quarried, boarded shops, mismatched roof patches | while it lasts |

This is GAME_PLAN's "the scorched district from the siege of year 212, the stone guildhall from the boom", made into data.

## 9. Businesses and community buildings as functional places

### 9.1 Businesses

Each one has staff (core roles), an NPC recipe (the GAME_PLAN §4.4 abstraction, at most 2–3 links) in the **basic 8 goods** (grain, meat_fish, timber, stone, iron, tools_weapons, cloth, luxury), goods sold and bought, opening hours, player verbs and **player-facing stations** (`st.*`, owned by CRAFTING) or services. Fuel is not a good: it is the `fuel` tag on timber stock (charcoal camps add fuel-tagged timber). Meals and drink are a **service** (consumption of grain and meat_fish), not an output good. Where `economy.goods_set = extended`, `npc_recipe_extended` adds ale, books, medicine, reagents or salt. Mills and bakeries carry an `effect` (grain food value ×1.25 / ×1.1), so they matter to food security.

| Type | Rollout | Staff (core roles) | NPC recipe, basic goods (per month) | Extended goods | Hours | Player can | Stations (CRAFTING) / services |
|---|---|---|---|---|---|---|---|
| `farmstead` | M3 | farmer 1-4, laborer 0-3 | - -> grain 1.0, meat_fish 0.2 | - | dawn_dusk | work_shift, buy, hear_rumours, steal_livestock, set_fire | - |
| `watermill` | M4 | artisan 1-2, laborer 0-2 | grain 1.0 -> grain 1.0; milling multiplies grain food value x1.25 in settlement | - | seasonal | sell_grain, buy_flour, work_shift, sabotage, hear_rumours | millstones |
| `windmill` | M8 | artisan 1-1, laborer 0-1 | grain 1.0 -> grain 1.0; milling multiplies grain food value x1.25 in settlement | - | seasonal | sell_grain, buy_flour, climb, ring_alarm | millstones |
| `smithy` | M4 | artisan 1-2, laborer 0-2 | iron 1.0, timber 0.5 -> tools_weapons 1.0 | - | dawn_dusk | buy, sell, repair, forge, train_skill, work_shift, hire | st.forge |
| `charcoal_camp` | M4 | laborer 1-3 | timber 1.0 -> timber 0.6 | - | always | buy_fuel, work_shift, hear_rumours, hide | - |
| `sawmill` | M4 | artisan 1-2, laborer 1-4 | timber 1.0 -> timber 1.2 | - | dawn_dusk | buy_timber, work_shift, sabotage | - |
| `fishery` | M4 | fisher 1-4 | timber 0.1 -> meat_fish 1.0 | - | seasonal | buy_fish, work_shift, book_passage, cook | st.smokehouse |
| `wayside_inn` | M8 | merchant 1-1, laborer 1-3, entertainer 0-1 | grain 0.5, meat_fish 0.5 -> service: meals, drink, lodging | grain 0.3, meat_fish 0.3, ale 0.5 -> service: meals, drink, lodging | inn | rent_room, sleep, eat, drink, hear_rumours, take_job, hire, stable_mount, gamble, cook | st.kitchen |
| `mine_head` | M4 | miner 2-12, official 0-1 | timber 0.2 -> iron 1.0 | - | dawn_dusk | work_shift, buy_ore, enter_dungeon, sabotage | - |
| `quarry` | M12 | laborer 2-8, artisan 0-2 | - -> stone 1.0 | - | dawn_dusk | work_shift, buy_stone | - |
| `kiln_works` | M8 | artisan 1-2, laborer 1-2 | timber 0.5, stone 0.5 -> stone 0.8 | - | dawn_dusk | buy, work_shift | st.kiln |
| `salt_works` | M12 | laborer 1-4 | timber 0.3 -> luxury 0.2 | timber 0.3 -> salt 1.0 | seasonal | buy_salt, work_shift, smuggle | - |
| `bathhouse` | M8 | laborer 1-4, healer 0-1 | timber 0.5 -> service: baths | - | shop | bathe, hear_rumours, eavesdrop, heal | bath |
| `academy` | M9 | scholar 3-12, guard 0-2 | none (service only: teaching and licences (MAGIC guilds); no goods flow) | - | civic | join_faction, rank_up, train_skill, research, take_job, buy_reagents | st.alembic |
| `printing_house` | M12 | artisan 1-3 | cloth 0.2 -> luxury 0.2 | cloth 0.2 -> books 1.0 | shop | print_pamphlet, buy_books, hire | printing_press |
| `tavern` | M4 | merchant 1-1, laborer 1-3, entertainer 0-2 | grain 0.6, meat_fish 0.4 -> service: meals and drink (consumption) | ale 0.6, grain 0.2, meat_fish 0.2 -> service: meals and drink | tavern | rent_room, sleep, drink, eat, hear_rumours, gamble, hire, take_job, perform, brawl, cook | st.kitchen |
| `inn` | M8 | merchant 1-1, laborer 2-6, entertainer 0-2 | grain 0.6, meat_fish 0.4 -> service: meals, drink, lodging | ale 0.6, grain 0.2, meat_fish 0.2 -> service: meals, drink, lodging | inn | rent_room, sleep, eat, drink, hear_rumours, take_job, hire, read_chronicle | st.kitchen |
| `bakery` | M7 | artisan 1-3, laborer 0-2 | grain 1.0, timber 0.2 -> service: bread; baking: settlement food value of grain x1.1 (bread keeps) | - | shop | buy, cook, work_shift, hear_rumours | st.oven |
| `brewery` | M8 | artisan 1-3, laborer 0-2 | grain 0.8, timber 0.2 -> service: drink | grain 0.8, timber 0.2 -> ale 1.0 | shop | buy, brew, work_shift | st.brewhouse |
| `shambles` | M12 | artisan 1-3, laborer 0-2 | meat_fish 1.0 -> meat_fish 1.0 | - | shop | buy, work_shift | - |
| `tannery` | M12 | artisan 1-3, laborer 0-2 | meat_fish 0.2, timber 0.1 -> cloth 0.6, luxury 0.1 | - | shop | buy, sell, craft, train_skill, work_shift, hire | st.tannery |
| `dyeworks` | M12 | artisan 1-3, laborer 0-2 | cloth 0.5 -> cloth 0.5, luxury 0.2 | - | shop | buy, sell, craft, train_skill, work_shift, hire | st.dye_vat |
| `weaver` | M12 | artisan 1-3, laborer 0-2 | cloth 0.6 -> cloth 1.0 | - | shop | buy, sell, craft, train_skill, work_shift, hire | st.loom |
| `pottery` | M12 | artisan 1-3, laborer 0-2 | stone 0.3, timber 0.4 -> stone 0.3, luxury 0.1 | - | shop | buy, sell, craft, train_skill, work_shift, hire | st.kiln |
| `glassworks` | M12 | artisan 1-3, laborer 0-2 | stone 0.3, timber 0.8 -> luxury 0.6 | - | shop | buy, sell, craft, train_skill, work_shift, hire | st.glass_furnace |
| `cooperage` | M12 | artisan 1-3, laborer 0-2 | timber 0.8 -> tools_weapons 0.4 | - | shop | buy, sell, craft, train_skill, work_shift, hire | st.workbench |
| `goldsmith` | M12 | artisan 1-3, laborer 0-2 | luxury 0.4, iron 0.05 -> luxury 1.0 | - | shop | buy, sell, appraise, burgle, forge | st.forge |
| `armourer` | M8 | artisan 1-3, laborer 0-2 | iron 1.0, timber 0.5 -> tools_weapons 1.0 | - | shop | buy, sell, repair, forge, commission | st.forge |
| `bowyer` | M12 | artisan 1-3, laborer 0-2 | timber 0.5, cloth 0.1 -> tools_weapons 0.6 | - | shop | buy, sell, craft, train_skill, work_shift, hire | st.workbench |
| `apothecary` | M8 | artisan 1-3, laborer 0-2 | - -> service: remedies from the CraftProfile remedy slot | reagents 0.5 -> medicine 1.0 | shop | buy, sell_herbs, cure, alchemy, buy_poison | st.alembic |
| `alchemist` | M9 | artisan 1-3, laborer 0-2 | timber 0.3 -> service: reagents and remedies from the CraftProfile remedy slot | reagents 0.4, timber 0.3 -> reagents 0.8, medicine 0.2 | shop | buy_reagents, alchemy, research, report_unlicensed | st.alembic |
| `chapel` | M4 | priest 1-1, gravedigger 0-1 | - | - | temple | pray, make_offering, bless_item, confess, seek_sanctuary, take_job, bury, pay_tithe | altar |
| `temple` | M7 | priest 2-6, laborer 0-2, gravedigger 0-1 | - | - | temple | pray, make_offering, bless_item, heal, take_job, join_faction, pay_tithe, seek_sanctuary | altar |
| `cathedral` | M8 | priest 6-20, scholar 0-4, guard 0-4 | - | - | temple | pray, confess, bless_item, pay_tithe, join_faction, rank_up, seek_sanctuary, climb, burgle | altar |
| `monastery` | M8 | priest 6-30, laborer 2-10, scholar 0-4, healer 0-2 | grain 0.5 -> luxury 0.1 | grain 0.5 -> ale 0.5, books 0.2, medicine 0.1 | temple | pray, research, heal, buy_ale_books, join_faction, rank_up, seek_sanctuary, take_job | st.brewhouse, altar |
| `hex_hut` | M5 | healer 1-1 | none (a hermit trade: sells from the CraftProfile remedy slot; no goods flow) | - | private | buy_potions, bargain, cure, take_job, burn_it | st.alembic, st.hearth |

### 9.2 Community and civic places

| Type | Staff | Hours | Player can |
|---|---|---|---|
| `cottage` | household 1-6 | private | sleep (owned/rented/invited), burgle, buy_property, set_fire |
| `longhouse` | household 4-14 | private | sleep (guest_right), eat, hear_rumours |
| `barn` | farmer 0-2 | dawn_dusk | store_goods (owner), sleep (hay, trespass), set_fire |
| `granary` | official 0-1, laborer 1-3 | civic | sell (to official), steal, set_fire, guard (job) |
| `hunting_lodge` | noble 0-1, guard 1-3, laborer 1-2 | private | hire (as guide), poach (crime), petition, work_shift (beater) |
| `wayside_shrine` | - | always | pray, make_offering, steal offerings (Desecrate deed) |
| `toll_house` | official 1-1, guard 0-2 | always | pay_toll, evade_toll, smuggle, bribe |
| `watchtower` | guard 1-4 | always | climb, ring_alarm, hire, take_job (patrol) |
| `beacon` | guard 0-1 | always | ring_alarm (light it), sabotage |
| `well` | - | always | drink, hear_rumours (gossip spot), poison (crime) |
| `lockup` | guard 0-1 | always | visit_prisoner, break_out, pay_fine, throw produce (stocks) |
| `herder_camp` | herder 1-4 | private | sleep (guest_right), buy horses, eat |
| `townhouse_row` | household 2-8 | private | buy_property, rent_room, burgle, sleep |
| `tenement` | laborer 4-30, beggar 0-6, criminal 0-3 | private | rent_room (cheap), hire (thugs), hear_rumours (underworld), hide |
| `shanty` | beggar 1-4 | private | hire, hear_rumours, give alms |
| `noble_mansion` | noble 1-3, guard 1-4, laborer 2-8 | private | petition, burgle, take_job, attend feast (invitation) |
| `moot_hall` | official 1-4, guard 0-2 | civic | petition, speak_at_assembly, vote, pay_fine, buy_property (registry), read_chronicle |
| `courthouse` | official 1-3, guard 1-3 | civic | stand_trial, pay_fine, post_bail, witness (testify), petition, bribe |
| `gaol` | guard 2-8, executioner 0-1 | always | visit_prisoner, break_out, post_bail, be captured (COMBAT defeat), bribe |
| `barracks` | guard 10-60, soldier 0-100 | always | recruit, join_faction, train_skill (weapons), hire, duel, steal arms |
| `watch_house` | guard 2-8 | always | ring_alarm, join brigade (job), report crime, take_job |
| `theatre` | entertainer 3-10, merchant 0-1 | night | watch_show, perform, hear_rumours, pickpocket |
| `arena` | entertainer 2-10, guard 2-6 | night | duel, gamble, watch_show, witness_execution, rank_up (fighting) |
| `library` | scholar 1-4 | civic | read_chronicle, research, buy books, steal tome (lost_item) |
| `cistern` | official 0-1 | always | drink, poison (crime), enter undercroft |
| `aqueduct` | - | always | climb, sabotage |
| `bridge` | - | always | pay_toll, fight (choke point), sabotage |
| `market_cross` | merchant 2-12, official 0-1 | market | buy, sell, haggle, hear_rumours, take_job (notice board), pickpocket, watch prices |
| `market_hall` | merchant 6-20, official 1-2 | market | buy, sell, haggle, hear_rumours, take_job |
| `covered_bazaar` | merchant 10-40 | market | buy, sell, haggle, hear_rumours, smuggle |
| `exchange` | merchant 3-12, official 1-3, guard 2-4 | civic | deposit, borrow, buy shares (caravan venture), burgle (vault heist), take_job (debt collection) |
| `gaming_house` | criminal 1-4, merchant 0-1 | night | gamble, borrow (loan shark), hire, hear_rumours (underworld) |
| `caravanserai` | merchant 1-2, laborer 2-8, guard 1-4 | always | rent_room, stable_mount, store_goods, hire (caravan guard), take_job (escort), hear_rumours |
| `warehouse` | laborer 1-6, merchant 0-1 | dawn_dusk | store_goods, burgle, smuggle, work_shift (porter), set_fire |
| `wharf` | laborer 1-12, fisher 0-6, official 0-1 | dawn_dusk | book_passage, work_shift (docker), smuggle, hear_rumours (sailors) |
| `shipyard` | artisan 2-8, laborer 2-10 | dawn_dusk | buy boat, work_shift, sabotage |
| `lighthouse` | laborer 1-1 | always | climb, sabotage (wreckers) |
| `guildhall` | merchant 1-4, artisan 2-10, official 1-2 | civic | join_faction, rank_up, take_job (guild_contract), train_skill, buy licence, petition, expose member |
| `hermitage` | priest 1-1 | always | pray, hear lore, heal, train_skill (lore), seek_sanctuary |
| `stone_circle` | priest 0-2 | always | pray, make_offering, witness rite (holiday), ley magic (MAGIC) |
| `grove_sanctuary` | priest 0-2 | always | pray, make_offering, bargain (hedgefolk fey_bargains), set_fire (sacrilege) |
| `sky_altar` | priest 0-1 | always | pray, make_offering, read omens (auspice rite) |
| `ancestor_hall` | priest 0-2 | temple | pray, make_offering, read lineage (history), deface name (deed) |
| `mystery_sanctum` | priest 1-4 | night | join_faction (initiation), rank_up, witness rite, expose (deed) |
| `twin_temple` | priest 2-6 | temple | pray (choose side), make_offering, take_job (heresy) |
| `holy_well` | priest 0-1 | always | pray, heal (minor), tie rag (quest: healing), poison (sacrilege) |
| `pilgrim_hospice` | priest 1-4, laborer 0-2 | always | sleep, eat, heal, take_job (rescue) |
| `churchyard` | gravedigger 0-1 | always | bury, exhume (crime), pray, hear ghosts (night) |
| `crypt` | gravedigger 0-1, priest 0-1 | private | bury, exhume, loot, cleanse (temple_duty) |
| `barrow` | - | always | exhume, loot (grave goods by death_customs.grave_goods), pay respects |
| `pyre_ground` | priest 0-1 | always | witness rite, bury (cremate) |
| `sky_burial_tower` | priest 0-1 | always | witness rite, loot (sacrilege) |
| `columbarium` | - | always | pay respects, read lineage, loot |

**Hours** (`_vocab.hours`) are templates: dawn_dusk, shop 8–18, market 7–15, tavern 11–02, inn round the clock, temple 6–21, civic 9–17, always, night 20–05, seasonal, private. They are shifted by modifiers:
- curfew;
- the Dry Month (trade moves to night);
- the Night of Embers (forges cold);
- siege (gates shut, smithies work all night);
- plague (taverns, baths and theatres close; temples and hospices stay open);
- an active fire (staff leave for the bucket chain);
- the owner's traits (greedy +1 h, content −1 h, drunk opens late).

Schedules are deterministic. Who is there is PPL_Schedule.

### 9.3 Player-facing stations, NPC abstractions

This is the owner's rule from 2026-12-10 (GAME_PLAN pillar P8), applied to buildings. There is **one** station model and CRAFTING owns it: `data/crafting/processes.json` lists the stations (`st.*`), the heat sources (`hs.*`) and the quench media (`q.*`), and says which heat sources each station can burn and from which milestone the player may use it (`since`). A type lists `st.*` ids. The building supplies only what a building decides (`_vocab.station_resolution`):

| The building decides | Rule |
|---|---|
| **station tier** | A smithy, armourer or goldsmith resolves `st.forge` to `st.vent_forge` on a vent site; to `st.guild_forge` with a smiths' guild seat, tier ≥ city and wealth ≥ wealthy; to `st.forge` at wealth ≥ common and condition ≥ 50 %; otherwise to `st.bloomery`. A cracked hearth is a bloomery. A forge-hall temple adds `st.temple_forge`. |
| **fuels on hand** | CRAFTING's single `biome_fuel` table (`npc_profiles.json`), plus charcoal when a charcoal camp or timber trade supplies it, plus the culture's smith tradition. The station table then decides which of those it can burn: peat and dung only at a bloomery, hearth or campfire, so a fen or steppe smith never forge-welds steel. |
| **default trough** | The settlement CraftProfile quench (coasts brine, the frozen north snow, otherwise the culture's tradition). The player may bring any medium the station allows. |
| **kitchen tier** | Taverns, inns and caravanserais have `st.kitchen`; the bakery `st.oven`; dwellings `st.hearth`; camps `st.campfire`. |
| **furniture** | The kits in `_vocab.stations.kit_binding` (forge hearth, anvil, trough, oven, smoking rack…). |

Mills, altars, baths and the printing press are **services**, not crafting stations: they keep their own parameters (`_vocab.services`) and player verbs.

**The heat source matters**, and the numbers are CRAFTING's (§5.1 there): wood 900 + 150 °C with bellows, charcoal 1100 + 250, coal 1200 + 300 but sulphurous, peat 850 + 150, dung 800 + 150, the volcanic vent a free but wild 1250, the solar lens a clean 1200 by day only, plus the exotic sources the player brings (ember core, dragonfire, the `forge_breath` spell, holy and profane fire). What the player sees in a building is the station tier, the fuel stack by the hearth and its smoke, and the trough.

**NPCs never run stations.**
- A building's `npc_recipe` owns **quantity** only: a smithy is `iron 1 + timber 0.5 → tools_weapons 1` per month, in the basic 8 goods.
- The settlement **CraftProfile** (CRAFTING §11) owns **quality, stats and look**. It is computed once from representative inputs, and the resolved station tier and condition are among those inputs. Shops, loadouts and loot all read the same CraftProfile number, so what the player sees on the smith's wall and what the economy trades agree (P3).
- A kitchen is `grain + meat_fish → service: meals` (consumption, not an output good).

This keeps the deep systems from becoming an unbounded simulation, which is the owner's stated worry.

**Player use by milestone** (the shared rollout, GAME_PLAN §6): at M4 the smith *repairs* as an NPC service and taverns sell meals; there is no player crafting. Player forging and cooking start at M7 in `simple` mode; alchemy, the exotic heat sources and the guild, vent and temple forges at M9; weaving, pottery, glass, carpentry and tanning stations are reserved for M13 (GAPS G-71).

## 10. Owner direction applied (structures only)

- **(1) Types differ by biome, faction, religion and rural vs urban.** This is §4 + §7 + §8. Lint S7 checks it **per milestone**: every biome shipped at milestone N has at least 2 signature types rolled out by N. The biomes the owner plays first are covered at M4:

| Biome (ships) | Signatures by M4 |
|---|---|
| temperate_meadow (M3) | farmsteads ×1.5 and watermills ×1.5 (the baseline: open farmland and mills on every stream) |
| mixed_forest (M3) | charcoal camps ×2, a sawpit sawmill-lite ×1.5 |
| pine_upland (M3) | log-cabin cottages, sawmills ×2, mine heads ×1.5 |
| lakeland (M4) | stilt boathouse fisheries ×2, bridges ×1.5 (ferries become wharf landings at M8, not bridges) |
| underdeep (M4) | mine heads ×3; no farmsteads and no mills |
| deepwood (M4) | treehouse cottages, sacred groves ×2; no windmills |

  Government seats and faith-specific temples arrive at M7–M8, but from M4 the valley's biomes already differ by *type*, not only by material.
- **(2) Deep systems are player-facing.**
  - Material reactions are MatterSim in the bubble only (unchanged).
  - Forging and cooking are CRAFTING stations in buildings (§9.3), with a CraftProfile as the NPC abstraction.
  - Resources and neighbours driving the economy are already Chronicle's recipes and caravans. Here they only decide which business types exist (`requires.resources`, biome `boost`).
  - Personality comes through owner traits on hours and wealth.
  - Elections surface as the council hall's candidate banners and the moot hall's assembly (`vote`, `speak_at_assembly`).

  None of this adds a sim variable.

## 11. Milestone placement

This is the single rollout shared with CRAFTING.md, GAPS.md and GAME_PLAN §6 (integration pass, 2026-12-10). Nothing is unscheduled: the old "catalogue" bucket is the **M12 Structures breadth** milestone (owner decision 9).

- **M3** (5): `cottage`, `farmstead`, `barn`, `wayside_shrine`, `well`
- **M4** (13, lite): `granary`, `watermill`, `smithy`, `charcoal_camp`, `sawmill`, `fishery`, `mine_head`, `bridge`, `market_cross`, `trading_post`, `tavern`, `chapel`, `grove_sanctuary`
- **M5** (15): `watchtower`, `lockup`, `churchyard`, `crypt`, `barrow`, `boss_hall`, `palisade`, `earthwork`, `gallows`, `gibbet`, `plague_house`, `ossuary`, `hex_hut`, `cult_lodge`, `bandit_hideout`
- **M7** (16): `toll_house`, `moot_hall`, `courthouse`, `gaol`, `barracks`, `bakery`, `guildhall`, `temple`, `manor_house`, `fortified_manor`, `motte_and_bailey`, `stone_keep`, `hillfort`, `clan_hall`, `council_hall`, `execution_scaffold`
- **M8** (42): `longhouse`, `windmill`, `shepherd_hut`, `hunting_lodge`, `wayside_inn`, `beacon`, `kiln_works`, `posting_house`, `herder_camp`, `townhouse_row`, `merchant_house`, `tenement`, `noble_mansion`, `watch_house`, `bathhouse`, `almshouse`, `cistern`, `market_hall`, `exchange`, `inn`, `caravanserai`, `warehouse`, `wharf`, `lighthouse`, `brewery`, `armourer`, `apothecary`, `cathedral`, `monastery`, `hermitage`, `stone_circle`, `pilgrim_hospice`, `pyre_ground`, `tower_house`, `concentric_castle`, `palace`, `curtain_wall`, `gatehouse`, `wall_tower`, `sea_wall`, `mausoleum`, `mass_grave`
- **M9** (2): `academy`, `alchemist`
- **M12 Structures breadth** (36): `quarry`, `dovecote`, `salt_works`, `shanty`, `theatre`, `arena`, `library`, `aqueduct`, `printing_house`, `covered_bazaar`, `gaming_house`, `shipyard`, `shambles`, `tannery`, `dyeworks`, `weaver`, `pottery`, `glassworks`, `cooperage`, `goldsmith`, `bowyer`, `sky_altar`, `ancestor_hall`, `mystery_sanctum`, `twin_temple`, `holy_well`, `sky_burial_tower`, `columbarium`, `citadel`, `temple_citadel`, `river_fort`, `colonial_stockade`, `khan_camp`, `leper_house`, `necropolis_quarter`, `anatomy_theatre`

**New `planned:` operations by milestone** (`_index.json → ops_budget`, computed from the data): M3 10, **M4 12**, M5 33, M7 29, M8 49, M12 37; 170 in all. At 1–1.5 agent-days per op (written to STYLE_RULES and passed on a contact sheet) that is about **8–12 agent-months of content-op work**. M5, M7 and M8 need two content agents in parallel; if M8 slips, decorative ops (banner rows, flying buttresses, bell turrets) move to M12 before any type does.

- **M3 (generated hamlet).** Cottage, farmstead, barn, well and wayside shrine are enough for "founding → boom → fire → rebuild". The cottage grammar already exists (CONTENT_LIFT v2).
- **M4 (the living valley), lite.** Thirteen types built from **12 new ops** (forge hearth, anvil, market cross, price board, waterwheel, millstones, saw frame, charcoal clamp, net rack, headframe, carved post, stone arch bridge); everything else in their full grammar is deferred (`lite.deferred_ops`, `lite.full_at`).
  - The *granary* is the P1 proof chain ("burn the granary").
  - The *market square* carries the price board; the *general store* is the shop vignette.
  - The *tavern* is also the inn (guest rooms, `rent_room`, the Chronicle book in the one hero inn of the valley).
  - The *smithy* repairs (an NPC service); the *chapel* is the reference chapel vignette.
  - Biome signatures: watermill, charcoal camp, sawpit sawmill, stilt fishery, mine head, sacred grove, and the treehouse and log-cabin cottage variants.
- **M5 (quests, dungeons, monsters).** Dungeon entrances (crypt, ossuary, barrow), dark POIs (gallows, gibbet, plague house, witch's hut, cult lodge), lairs (bandit hideout, boss hall), defence (watchtower, palisade, earthwork), and the lock-up and churchyard for the crime and burial loops.
- **M7 (factions, property).** Seats (manor house, motte and bailey, stone keep, fortified manor, hillfort, clan hall, council hall), civic buildings (guildhall, moot hall, courthouse, gaol, barracks, temple, execution scaffold, toll house) and the bakery. Player forging and cooking start; the smithy and chapel get their full grammar. The fence's back room (a general-store variant) arrives with crime organisations (GAPS G-57).
- **M8 (scale and travel).** The city core (townhouses, tenements, mansions, market hall, warehouse, wharf with ferry landings, inn, wayside inn, posting house, watch house, bathhouse, almshouse, exchange and the town counting house for banking, GAPS G-56), walls, gatehouses, the castle and palace for the exit image, the cathedral and monastery, and two or more signature types for each of the 12+ M8 biomes.
- **M9 (magic and combat depth).** Academy and alchemist; alchemy and the exotic forges.
- **M12 (Structures breadth).** The 36 remaining types, plus the structure gaps now in GAPS: LandPlan (G-62), staged construction (G-63), signage text (G-64), siege wall integrity (G-68), monster-tribe architecture (G-72), mobile settlements (G-77) and interiors above two storeys (G-78).

## 12. RNG streams, knobs and requests

**Every random choice in this layer** (also in `_index.json → rng`):

| Choice | Stream (side) | Knobs |
|---|---|---|
| which type to build (Chronicle) | `settlement.growth` ECO_Growth (sim) | `settlement.growth_rate` |
| which seat type | `settlement.growth` ECO_Growth (sim) | `politics.government_mix` (indirect), `settlement.seat_grandeur`* |
| archetype, footprint, storeys, biome-vs-culture coin | `content.building` CNT_BuildingPlan (planner) | `content.variety`, `content.storeys_max`, `culture.biome_adaptation`, `culture.style_spread` |
| room counts, kits | `content.interior_clutter` CNT_Interior (planner) | `content.clutter` |
| layout, districts, wall line | `content.settlement_layout` CNT_SettlementPlan (planner) | `content.variety`, `settlement.firebreak_density`, `settlement.district_contrast`*, `settlement.rural_spread`* |
| ageing, history marks | `content.ruins` CNT_Ageing (planner) | `content.age_bias`, `content.ruin_frequency`, `content.history_marks`* |
| heraldry | **no stream**: `hash3(Faction.heraldry_seed, field)` through the culture's heraldry weights (SIM_CONTRACT §6.7) | `content.variety`, `culture.style_spread` |
| how many dark places | `worldgen.poi` (wild), `content.settlement_layout` (in town) | `content.dark_places`, `content.dark_events`; `content.gore` changes dressing only |

\* requested. **Requests** (append-only; the lead applies them; full text in `_index.json → requests`):
1. **Building roles** (SIM_CONTRACT §14.2): append `seat`, `tower`, `bath`, `venue`, `school`, `hospice`, `bank`, `stable`, `bridge`; `seat` has parent `hall` for role counts.
2. **Building fields:**
   - `style_culture: CultureId` (who built it; needed for conquest layering);
   - `district: u8`.

   Both change the state hash, so they ride the next contract bump.
3. **BuildIntent kind** `convert`, plus EventKind `BuildingConverted`. Uses: mansion → tenement, temple re-dedication, house → plague house, a seized guildhall.
4. **Stream `CNT_Heraldry`: withdrawn.** `Faction.heraldry_seed` already exists, so heraldry needs only a hash. This also clears the 0x0B0F collision with CRAFTING's `CNT_ItemLook`.
5. **Knobs:**
   - `settlement.district_contrast`, `settlement.seat_grandeur` and `settlement.rural_spread` (float 1.0, 0–2, advanced);
   - `content.history_marks` (float 1.0, 0–2, advanced, tone group).
6. **Storeys:** non-tall types are clamped to 2 storeys (`storeys_if_allowed: 3` applies only under the experimental `content.storeys_max = 3`). Furnished floors above 2 are GAPS G-78 (M12).

## 13. Lint (proposed for `tools/config_lint.py`)

- **S1** Every type file parses. Ids are unique. Roles are core or requested. Rollout and group are valid. Every room, `st.*` station (against `data/crafting/processes.json`), service, hours template and `poi_ref` resolves. **Every player verb is a key of `_vocab.player_verbs`**; a verb whose `since` is later than the type's rollout is reported as dormant, never as offered.
- **S2** Every biome `special_buildings` entry, every culture special, layout, burial, plague response, execution variant, temple form and placement, and every `role_variants` role is mapped. **Tier reachability:** every boosted type, seat form and worked example fits the biome's `max_tier`.
- **S3** Every type and variant has theme text. Core files contain no display text outside `dev_note`, `facts` and `player_detail` (designer notes, never shown); the theme-noun lint covers the rest.
- **S4** Every `planned:` op used by a type at or before the current milestone (its `lite.new_ops` at M4) has a recipe in the ops backlog. Otherwise warn.
- **S5** Dark types carry `dark: true`, and their gore-gated rooms follow the STYLE §7.2 levels.
- **S6** Every business with `stations` also has an `npc_recipe`, or explicitly `{none: why}`: the abstraction must exist. Every `npc_recipe` uses only the basic 8 goods; extended goods only in `npc_recipe_extended`.
- **S7** Distinctness, **per milestone**: every biome shipped at milestone N has ≥ 2 `signature_types` rolled out by N (M3 biomes are checked at M4); for each pair of biome families, the resolved top-10 types × archetype × materials differ (contact-sheet gate per biome rollout, BIOMES §11).
- **S8** The worked examples resolve to their `resolved` fields (once planners exist).
- **S9** A station is offered to the player only from its `processes.json` `since`; the (station, heat source) pairs in examples and profiles are legal (CRAFTING lint C1).

## 14. Gaps found while doing this (now in GAPS.md)

All of these are now numbered gaps with milestone slots in `GAPS.md` (owner decision 9):

1. Roads, fields and boundaries (hedgerows, field strips, drystone dykes, terraces, paddy): a `LandPlan` next to the SettlementPlan. **G-62, M12** (the M4 valley uses the existing region-slice field strips).
2. Interiors beyond two storeys. **G-78, M12.**
3. Set pieces are not relocatable until M5; handled by the one-hero-per-2-km vignette rule (§5).
4. Ships and boats as props and vehicles. **G-9** (ferries M8, rowboat M11, sailing and naval combat M13).
5. Signs and text on buildings (tavern names, guild signs, proclamations, playbills) via the DIALOGUE text grammar. **G-64, M12** (tavern and shop names from the seed grammar at M4).
6. Property ledger (`Building.owner` transfers, a deed document). **G-20, M7.**
7. Mobile settlements (the steppe camp; Chronicle "relocate"). **G-77, M12.**
8. Construction as a visible process (scaffolds, half-built walls, a cathedral rising over decades). **G-63, M12** (the M3 hamlet shows only finished buildings).
9. Siege engineering: wall `integrity` per segment for MatterSim and the instanced battle. **G-68, M8** (with instanced battles).
10. Monster-tribe architecture beyond goblins. **G-72, M12.**
