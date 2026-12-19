# Theme audit: fantasy assumptions in core code, planners and UI (B5 / M10)

Lane **c-theme**, branch `claude/cloud-c-theme`, audited at `3dd7b6eb` (`claude/overhaul-integration`).
Milestone B5 asks for a `prehistoric` pack (barter, no metal, no coin, its own buildings) that boots
Title -> New Journey -> Live World on unchanged core and planners, with no `if theme == ...` branch in core
logic. This file lists what stops that today, ranked by how badly a prehistoric run would break.

- Machine-made counts and the per-file table: `docs/prod/theme/FINDINGS.md`
  (`python3 -I -B tools/theme_lint/theme_lint.py report --out docs/prod/theme/FINDINGS.md`). FINDINGS.md is
  regenerated as fixes land; the counts below are the audit-time snapshot at `3dd7b6eb`.
- The word list is data: `tools/theme_lint/terms.json`. The lint (`check`) gates the core, planner and UI
  scopes against `tools/theme_lint/baseline.json`.
- Text that lives in `data/themes/fantasy/**` (or other theme data) is fine and is not a finding.

## Severity

| Level | Meaning under `--theme prehistoric` |
|---|---|
| **S1 boot/gate-blocking** | A crash, or the prehistoric pack's data/buildings can't be reached at all without a core edit (the M10 gate fails by definition). |
| **S2 wrong behaviour** | Boots, but fantasy rules, structures or sims run: a coin mint, a tavern in every hamlet, deeds about meat booked as grain. |
| **S3 wrong text/look** | Fantasy words, names or colours shown to the player. |

## Headline

1. **The active theme never reaches data loading.** `GameSession.theme_id`, `--theme`, the main-menu theme
   picker and `ThemeRegistry` carry a theme id all the way to the live scenes, but it only switches the UI
   skin and a HUD label. Every live loader reads `data/themes/fantasy/...` by a literal path (26 call sites in
   17 files). A `data/themes/prehistoric/` folder would never be read.
2. **There are two theme systems.** The M10 side-model (`game/themes/`: `ThemeRegistry`, `ThemePlannerCore`,
   `BarterPriceEngine`, the `prehistoric` manifest in `game/themes/prehistoric/data/prehistoric_theme.json`)
   passes its own headless gate test, but nothing in the live world (valley, hamlet, inn, chronicle) consults
   it for data. The live world uses the per-domain files under `data/themes/fantasy/`.
3. **Palettes are code, not data.** Every voxel material ramp (`iron`, `gold`, `oak`, `ale`, `potion`...) is a
   `#rrggbb` list in GDScript (`voxel_palette.gd`, the m4-m12 builders, every showcase builder): 4,816 hex or
   `Color()` literals in the gated scopes. A "distinct voxel palette/reskin" needs a core edit today.
4. **Structure types are code.** `StructureRegistry` dispatches type ids to builder classes from compiled
   `ALL_TYPES` lists; a theme can't add `pit_dwelling` or `hide_tent` without editing the registry. The valley
   site plan places a tavern, a smithy, a watchtower and a barrow by literal id.
5. **Core C++ is mostly clean.** `chronicle/src` has 11 findings (site-kind and knob names), `gdx/src` none.
   The fantasy words live in `chronicle/theme/theme.cpp`, a compiled "theme stand-in" (names, realm styles,
   goods), which is the next C++ change once a data-driven theme grammar exists.
6. **Only 2 `theme == ...` branches exist,** both in PC-lane files (`launcher.gd`, `main_menu.gd`).

## Counts

13,117 findings in 228 files (all scopes); **10,587 in 169 files in the gated scopes** (the lint baseline).

Then (`38811281` merged, word list grown at the first spot-check, fixes in): **11,002 in 170 files gated**.
Now (`11bc98df` merged, word list grown again at the third-session spot-check, this session's fixes in): **12,692 in 175
files gated**, 15,822 in 239 files with the audit-only scopes (`FINDINGS.md`). At `0df08346` (fifth session, new
report-only scope `pc_models`): **12,694 in 175 files gated**, 20,666 in 320 files in all scopes; at `292dada3`:
**12,714 in 180 files gated**, 20,687 in all scopes; at `ef298243`: 12,793 (12,790 with 49 and 50 fixed); at
`abe8c832`: **12,792**; with 53-55 fixed: 12,773; after `502242af`, `28a14763` and `c8ac3ee2` (+37, other lanes): **12,810 in 187 files gated**. The tables below are the audit-time snapshot.

### Per category

| Scope | Gated | noun | rule | palette | path | branch | Total |
|---|---|---|---|---|---|---|---|
| core (`game/core`, `game/economy`, `game/themes/*.gd`, `chronicle/src`, `chronicle/gdx/src`, `gdx/src`) | yes | 13 | 319 | 167 | 3 | 0 | 502 |
| planners (`game/world`, `game/quests`) | yes | 1,338 | 3,340 | 4,146 | 28 | 0 | 8,852 |
| ui (`game/ui`) | yes | 224 | 291 | 702 | 16 | 0 | 1,233 |
| boot (`game/scenes`, PC lanes; audit only) | no | 438 | 757 | 1,300 | 23 | 2 | 2,520 |
| theme stand-in (`chronicle/theme`; audit only) | no | 1 | 9 | 0 | 0 | 0 | 10 |
| **all** | | **2,014** | **4,716** | **6,315** | **70** | **2** | **13,117** |

Groups (all scopes): hex palette 5,790, currency 2,430, tech (metal/forge) 1,928, structure 1,391,
`Color()` palette 525, feudal 358, item 317, role 193, species 113, theme path 70, theme branch 2.
Most frequent words: `iron` 1,502, `coin` 954, `gold` 907, `crown` 250, `inn` 193, `tavern` 165, `abbey` 160,
`purse` 154, `steel` 149, `cathedral` 141.

### Per directory (top level)

| Directory | Findings | Note |
|---|---|---|
| `game/world` | 8,562 | 72% are palettes and material ids inside voxel builders; 18 showcase sims are fantasy-only content |
| `game/scenes` | 2,520 | audit only (PC lanes) |
| `game/ui` | 1,233 | codex model 192, HUD orchestrator 151, chronicle book 84 |
| `game/economy` | 480 | all in `game/economy/mint/` (the Royal Mint content module) |
| `game/quests` | 290 | |
| `chronicle/src` | 11 | |
| `chronicle/theme` | 10 | audit only: it *is* the (compiled) fantasy theme |
| `game/core` | 9 | |
| `chronicle/gdx` | 1 | |
| `game/themes` (core files) | 1 | |
| `gdx/src` | 0 | |

The per-subdirectory and per-file tables are in `FINDINGS.md`.

## Ranked findings

`(PC)` marks a file a PC lane is editing: audited, not fixed here.

### S1 boot/gate-blocking

| # | Where | Hardcoded | Cat. | Under `prehistoric` |
|---|---|---|---|---|
| 1 | `game/world/heraldry/heraldry_generator.gd:537,540`; `game/world/land_plan/settlement_signage.gd:168`; `game/world/land_plan/monster_architecture.gd:153` | `themes/fantasy/structures/heraldry.json`, `themes/fantasy/monsters/tribes.json` | path | Planners read fantasy heraldry, signage and tribe data whatever the active theme; a prehistoric pack can't supply its own. |
| 2 | `game/quests/quest_data.gd:62`, `game/quests/m5_quest_catalog.gd:454` | `theme_name := "fantasy"` default; no caller passes the active theme | path | Quest text, nouns and consequences always come from `themes/fantasy/quests/`. |
| 3 | `game/ui/ui_skin.gd:135`; `game/ui/codex/world_codex_model.gd:437,771,850,1148,1150`; `game/ui/hud/calendar_season_hud.gd:509,528` (PC) | `themes/fantasy/ui`, `.../structures/types.json`, `.../monsters/*.json`, `.../magic/*.json`, `.../cultures/*.json` | path | Culture skins, codex entries and holiday banners stay fantasy. |
| 4 | Loaders outside the gated scopes (c-packs lane): `game/monsters/monster_data.gd:104-110`, `game/crafting/crafting_data.gd:157`, `game/progression/weapon_skills.gd:176`, `game/magic/m9_spell_composer.gd:465`, `game/people/hamlet_people.gd:101-106`, `game/people/notables/notables_v2_sim.gd:369`, `game/livelihoods/culinary/culinary_brewing_sim.gd:615,644`, `game/dialogue/text_grammar.gd:51,57`, `game/scenes/valley/journey_start.gd:163` | `themes/fantasy/...` literal or `"fantasy"` default | path | Same as 1-3 for monsters, crafting, weapon styles, spell names, person names, documents, dishes and all dialogue. `TextGrammar.shared()` is never given a theme. |
| 5 | `game/core/game_session.gd:21`; `game/scenes/valley/valley_session.gd:51,448` | `theme_id = "fantasy"` is stored and saved but nothing reads it for data | path | The id round-trips through saves, so a prehistoric save would *say* prehistoric and load fantasy. |
| 6 | `game/themes/prehistoric/data/prehistoric_theme.json` vs `data/themes/fantasy/**` | two pack formats: one registry manifest under `res://themes/` vs per-domain files under `data/themes/<id>/` | path | `ThemeRegistry` packs are only used by the HUD (`world_hud_orchestrator.gd:658-840`) and menus; the live world never asks them for goods, structures, names or palettes. B5's `data/themes/prehistoric/` needs the per-domain layout (c-packs' resolver). |
| 7 | `game/world/structures/structure_registry.gd:120-131` | builder dispatch built from compiled `ALL_TYPES` lists of the m3-m12 builders | noun | A theme building type (`pit_dwelling`, `mammoth_bone_lodge`) has no route to a builder; `ThemeOpRegistry` ops are not consulted. Needs a registration hook. |
| 8 | `game/world/voxel_palette.gd:69-297` (`_add(&"iron", ["#3a3a3c", ...])`, `gold`, `ale`, `potion`, `goblin`...), `game/world/structures/m4_biome_data.gd:532-606` | every material ramp is a hex list in code | palette | No palette or reskin can come from a theme pack. |
| 9 | `game/world/hamlet/hamlet_realizer.gd:376,542`, `game/world/hamlet/hamlet_stamper.gd:1925,1930`, `game/world/region_structures.gd:112,117,350,369,405,406` (516 `pal.groups[&"..."]` reads in `game/world` + `game/scenes`) | direct index into material groups by fantasy material id (`iron`, `oak`) | rule | A palette without an `iron` group (no-metal theme) crashes the stamper (`null[0]`). Today it can't happen only because palettes are code (8). |

### S2 wrong behaviour

| # | Where | Hardcoded | Cat. | Under `prehistoric` |
|---|---|---|---|---|
| 10 | `game/world/grammar/valley_site_plan.gd:68,74,82,109-128,147,154` | the valley hamlet: `tavern`/`tavern_hall`, `smithy`, `watchtower`, `barrow_arch`, signs and tubs keyed by them | noun | Every live world gets a tavern and a smithy; no theme-chosen anchors (GAME_PLAN 4.12 wants roles: `hearth`, `shelter`, `shrine`). |
| 11 | `game/scenes/launcher.gd:55,73-74` (PC), `game/scenes/inn/*` (PC) | the Inn scene is a fixed realm-travel destination | noun | Realm travel always offers the fantasy inn. |
| 12 | `chronicle/gdx/src/chronicle_gd.cpp:565-567` with `chronicle/theme/theme.cpp:19` | deed goods resolve through the fantasy ids `grain, meat_fish, timber, stone, iron, tools_weapons, cloth, luxury`; an unknown id silently becomes index 0 | rule | A deed about `smoked_meat` is booked as **grain**. Callers can pass core tokens (`STAPLE`...) instead (both are accepted). |
| 13 | `game/quests/quest_data.gd:29,37`, `game/quests/m5_quest_catalog.gd:51,59` | the 8 good ids are the fantasy theme ids (`iron`, `tools_weapons`) | rule | Quest goods can't follow a theme's goods list. |
| 14 | `game/economy/mint/royal_mint_sim.gd` (168), `royal_mint_voxel_builder.gd` (145) | coinage, assay, `gold_coin`/`copper_coin` voxels | rule | A coin mint exists in a barter world. It is a fantasy content module living in core (`game/economy`); it should be a fantasy-pack module. |
| 15 | `game/ui/world_hud_orchestrator.gd:5903-5955` (`_WAVE5_PILLAR_DEFS`) and the command table near 6119-6391 | a ~50-entry catalog of content sims (Royal Mint, Cathedrals, Monastic Abbeys, Tourneys, Royal Armoury...) | noun | The console and codex offer every fantasy sim under any theme. The catalog should come from the active pack. |
| 16 | 18 showcase sims under `game/world/*/` (`cathedrals`, `monasteries`, `festivals`, `pageants`, `menagerie`, `universities`, `troupes`, `libraries`, `baths`, `bridges`, `shipyards`, `maritime`, `salvage`, `archaeology`, `astronomy`, `botany`, `fauna`, `weather`), each with `"theme_id": "fantasy"` in its snapshot (e.g. `cathedral_megaproject_sim.gd:1972`) | fantasy-only content in the planner tree | noun/rule | Fine as fantasy-pack modules; wrong if run under another theme. They stamp `theme_id: fantasy` into their saved state. |
| 17 | `game/quests/density_director.gd:485,596,1538`, `game/world/pois/poi_registry.gd:99,787-811` | `coin`, `coin_cp`, `base_cp` purse and loot fields | rule | The purse is an abstract integer, so barter-on-the-same-formula (GAME_PLAN 4.12) works if the *unit* comes from the theme; field names are save keys, leave them. Loot rows (`"token": "iron"`, "Stamped Trade Ingots") are fantasy. |
| 18 | `chronicle/src/sites.cpp:622-623`, `chronicle/src/m4_views.cpp:438` | site-kind names `tavern`, `smithy`, `barracks`, `crypt`; hours template `tavern` | noun | Core tokens named after fantasy buildings; harmless as ids if a theme maps them, wrong if shown. C++ (Windows DLL rebuild), left alone. |
| 19 | `game/world/hamlet/hamlet_residents.gd:16-17,275,405`, `hamlet_schedule.gd:74,704,756,857`, `cottage_grammar.gd:13-19,265,525,1042`, `cottage_adapter.gd:22-26` | building ids `smithy_house`, `longhouse`; roles `priest`, `bard`; wealth `noble` | noun | Residents and schedules key behaviour off fantasy building/role ids. Mostly role-shaped (dwelling, workshop) and fixable by mapping roles in data. |
| 20 | `game/world/structures/structure_registry.gd:66-90` | `TYPE_TO_FURNISH_ARCHETYPE`: `tavern`, `inn`, `smithy`, `chapel`, `alchemist`, `palace`... -> furnish archetype | noun | A theme building can't pick its furniture set. |
| 21 | `game/world/plans/dungeon_plan.gd:83,148-157,180` | dungeon set pieces `chapel`, `inn`, `undercroft`; NPC `bard` | noun | The fixed slice dungeon is fantasy. |
| 22 | `game/scenes/menu/main_menu.gd:543` (PC), `game/scenes/launcher.gd:800` (PC) | `if pid == "fantasy"` / `saved_theme == "fantasy"` | branch | The only two theme branches. The menu one picks the fantasy skin by id instead of reading the pack's `ui_skin`. |

### S3 wrong text/look

| # | Where | Hardcoded | Cat. | Under `prehistoric` |
|---|---|---|---|---|
| 23 | `chronicle/theme/theme.cpp:11-40` (compiled stand-in, report only) | place/person name syllables, realm styles `Empire, Kingdom, Principality, Duchy`, goods `iron`, `tools and arms` | noun/rule | Chronicle lines read "the Kingdom of Belmere". Needs the theme grammar in data (C++ change; flag for PC). |
| 24 | `game/core/chronicle_format.gd:14-16,39,61` | month names `Firstthaw`...`Snowend` (not caught by the word list), tag labels `Crown`, `Fealty` | noun/rule | Calendar and chronicle ticker words. |
| 25 | `game/quests/quest_director.gd:22-30` | `TAVERN_NAMES` ("The Millwheel Inn"...), `RIVAL_NAMES`, `"reeve"` fallback (652), `"tavern"` key (674) | noun | Quest text names taverns. |
| 26 | `game/scenes/valley/valley_deeds.gd:39` (`COIN_WORD := "coppers"`), `valley_economy_binding.gd:647` (PC area) | currency word | rule | "You paid 4 coppers" in a barter world. The lexicon already has `currency` (fantasy adapter reads it). |
| 27 | `game/ui/chronicle_book.gd` (84), `game/ui/worldline_view.gd` (81), `game/ui/kit/ui_art.gd:48` (`forge_iron`, `hud_iron`), `game/ui/hud/*` (PC) | parchment inks and hex colours; art-kit piece names | palette | Parchment/iron look stays under any skin. |
| 28 | `game/world/weather/atmosphere_rig.gd` (115), `game/world/hamlet/hamlet_world.gd:456-523`, `game/world/foliage/*` (88) | sky, fog, lamp and foliage colours | palette | Look only; theme-neutral enough for prehistoric, but not themeable. |
| 29 | `chronicle/src/knob_ids.h:411,525,1251,1257,1683` | knob ids `monsters.undead`, `magic.witch_hunts`, `dragon`, `R01_stagnant_empire` | noun | Config keys; ids, not text. Lowest priority. |
| 30 | `game/core/game_session.gd:22,66`, `game/world/hamlet/site_source.gd:90,125` | default preset `old_empire` | rule | A preset id (data name). Accepted as is. |

### Added at the 187b7e51 spot-check

Grepped `game/core`, `game/economy`, `game/quests`, `game/world` and `game/ui` for the brief's words (sword, knight,
inn, tavern, gold, king, wolf, bandit, mage, wizard, castle, iron, steel), the prehistoric pack's own
`forbidden_fantasy_terms` and metal/wheel/armour words. The word list missed metalworking and wheeled transport
(`forge` 109, `wagon` 75 + `wagons` 22, `cart` 42 + `carts` 4, `carriage` 13, `foundry`, `ingot`), armour
(`armour`, `armor`, `armoury`, `armory`: 134), `throne` 36, `emperor`, and from the prehistoric pack's forbidden list
`silver` 382, `copper` 106, `bread` 49, `church`, `mana`. They are now in `terms.json` (+587 gated findings; the
baseline was re-measured 10,558 -> 11,145 for the grown measure, no code changed). Left out on purpose: `wolf`,
`bandit`, `shrine`, `temple`, `market`, `tower`, `dungeon`, `brick` (a prehistoric world has them or their
like), `spell`/`magic` (the prehistoric pack has shamanism), `grain` (also a wood/texture word in UI skins; the
grain good id is finding 12/13), `glass` (a surface id).

New ranked findings from the spot-check (the content tables the word list only partly saw):

| # | Sev. | Where | Hardcoded | Cat. | Under `prehistoric` |
|---|---|---|---|---|---|
| 31 | S2 | `game/quests/m5_beat_engine.gd:21-104` `KIND_RESOLUTION_BRANCHES` | 54 resolution branches: "Deliver Relief Grain", "Take Silver From Both Houses", "Storm the Cellar by Steel", coin rewards | noun/rule | Every quest's choices are fantasy. **Fixed** (`quests/resolution_branches.json`). |
| 32 | S3 | `game/quests/quest_director.gd:44-111` `COMPLICATION_TITLES`, `COMPLICATION_PROSE`, `FALLBACK_BEAT_PROSE`; `"prize": "silver"` binding | stand-in quest prose with wagons, silver, steel, taverns | noun/rule | **Fixed** (`quests/director_prose.json`). The same three tables in `m5_quest_catalog.gd:297-400` stay: c-packs migrated that loader file. |
| 33 | S2 | `game/quests/emergent/rumour_contract_engine.gd:67-281` `ARCHETYPE_SPECS`, `ARCHETYPE_CLUE_TEMPLATES` | 6 contract archetypes: reeve's warrants, armourer's debts, chapel reliquaries, counting-houses, silver drafts | noun/rule/palette | **Fixed** (`quests/emergent_contracts.json`). |
| 34 | S2 | `game/world/hamlet/hamlet_residents.gd:16-20,263,275,405-409`, `hamlet_schedule.gd:74,704,756,857` | which building ids are a smith's/merchant's/farm (`smithy_house`, `longhouse`), cottage/spouse role draws (`bard`), `priest` benches and shrine, female name hints | noun | (finding 19) **Fixed** (`structures/hamlet_roles.json`). |
| 35 | S3 | `game/core/chronicle_format.gd:39-80` `TAG_LABELS` | "Crown", "Fealty" labels | rule | (finding 24) **Fixed** (`chronicle/tags.json`); the upper-case tokens are compiled chronicle ids (marked). Month names stay with 23. |
| 36 | S2 | `game/travel/encounters/road_encounter_director.gd:77`, `game/monsters/bosses/boss_encounter_sim.gd:57`, `game/world/baths/thermal_bathhouse_sim.gd:129`, `game/world/troupes/travelling_troupe_sim.gd:75` | `ARCHETYPE_SPECS` content tables of the same shape as 33 | noun/rule | Outside the gated scopes (`game/travel`, `game/monsters`) or fantasy showcase sims (16). Same fix shape as 33 when they are themed. |
| 37 | S2 | `game/scenes/menu/menu_format.gd:27` (PC) | a second copy of the chronicle tag labels | rule | Menu cards keep "Crown" under any theme; should call `ChronicleFormat.tag_labels()`. Owed after Phase A. |
| 38 | S3 | merged PC-lane look: `game/ui/road_choice_panel.gd:132` (`hud_iron/` art piece, first-look), `game/world/weather/atmosphere_rig.gd` (+14 dusk colours, first-look), `game/world/grammar/voxel_craft.gd` (+1 lamp colour, first-look), `game/ui/loading_veil.gd` (+3 card colours, prod-perf); at `38811281`: `game/ui/hud/scene_player_hud.gd` (new: `hud_iron/` pieces, health colours), `game/ui/notice_toast_bar.gd` (+2 `hud_iron`/`steel` pieces), `game/world/dungeons/occupant_body.gd` (new: `goblin` occupant kind; its 2 palette hits are black fades, a lint false positive) | art-kit piece name, colour literals | rule/palette | Look only. Baseline raised for exactly these (reasons in `baseline.json` "raised"). Owed after Phase A. |

### Third-session spot-check (at `11bc98df`)

25 entries checked against the code at the tip (file:line, claim, rank). "Moved" means the claim was true and the
line numbers drifted; the text above keeps the audit-time numbers and this table has today's.

| # | Checked | Result |
|---|---|---|
| 1 | `heraldry_generator.gd:521,539`, `settlement_signage.gd:168`, `monster_architecture.gd:153` | fixed: all go through `ThemeData`; only comments still spell `themes/fantasy/` |
| 2 | `quest_data.gd:63-70`, `m5_quest_catalog.gd` | fixed: `theme_name ""` reads the active theme |
| 3 | `ui_skin.gd:135`, `world_codex_model.gd`; `calendar_season_hud.gd:509,528` | fixed, except the PC HUD file (still literal) |
| 4 | the c-packs loaders | true on this branch; c-packs moved them to `DataPacks.theme_rel` on its branch (not merged) |
| 5 | `game_session.gd:21` | fixed: the `theme_id` setter drives `ThemeData` |
| 6 | two pack formats | true |
| 7 | `structure_registry.gd` | moved: dispatch built in `_ensure_dispatch()` at 98-126 |
| 8 | `voxel_palette.gd:75,107,232,257,271` | true |
| 9 | `hamlet_realizer.gd:376,542`, `hamlet_stamper.gd:1925,1930`, `region_structures.gd:112,117,350,369` | true; 517 `pal.groups[&"..."]` reads now |
| 10 | `valley_site_plan.gd:73,79,87,152,159` | moved; true (PC) |
| 11 | `launcher.gd:56` (`SCENE_INN`) | true (PC) |
| 12 | `chronicle_gd.cpp:560-568` | true (unknown good id still becomes index 0) |
| 13 | `quest_data.gd:30,38`, `m5_quest_catalog.gd:52,60` | moved; true |
| 14 | `royal_mint_sim.gd` (2,335 lines) | true |
| 15 | `world_hud_orchestrator.gd:5903` | true (PC) |
| 16 | 18 showcase sims with `"theme_id": "fantasy"` (`cathedral_megaproject_sim.gd:1972`) | true; rank fair (they are fantasy content and say so) |
| 17 | `density_director.gd:489,600,1542`, `poi_registry.gd:99` | true |
| 18 | `sites.cpp:621-623`, `m4_views.cpp:438` | true |
| 19 | `hamlet_residents.gd`, `hamlet_schedule.gd` | fixed (34). Rest of the claim (`cottage_grammar.gd:13-15,35,525,1042`, `cottage_adapter.gd`) is the builder's own type list: belongs with 7, not 19 |
| 21 | `dungeon_plan.gd:148-157` | true |
| 22 | `main_menu.gd:543`, `launcher.gd:844` | moved; true (PC) |
| 23 | `theme.cpp:8-9,27` | moved; true |
| 24 | `chronicle_format.gd:16-19` month names | true; now counted by the lint (`calendar` group). Tag labels fixed (35) |
| 26 | `valley_deeds.gd:39` | true (PC) |
| 31-33 | the three moved tables | fixed; **proved byte-identical** by `test_theme_fantasy_digest` against a clean `11bc98df` checkout (915 generated quests and contracts, 48 tag labels) |
| 37 | `menu_format.gd:27` | true (PC) |

Ranks: all fair. 16 could be argued down to S3 (the sims are honest fantasy content); kept S2 because they run
under any theme.

**Misses found by grepping for the words the list did not know** (now in `terms.json`, +1,706 gated findings; the
baseline was re-measured 10,986 -> 12,692 with no code change): church and civic offices (`magistrate` 22, `bailiff`
23, `clergy` 19, `mayor` 11, `alderman`, `burgher`, `nun`, `friar`, `cleric`, `chaplain`, `inquisitor`, `guildmaster`),
`mercenary`/`sellsword`, precious-metal crafts (`goldsmith` 21, `jeweller`), `royal` 209, `sovereign` 53, `regent`,
`monarch`, `guild` 160, `brass` 611 (almost all mint and showcase builders), `pewter`, `belfry`, horses and tack
(`horse`, `warhorse`, `stirrup`, `mule`), written documents (`book` 183, `letter`, `quill`, `writ`, `warrant`,
`charter` 191) and the ten fantasy month names. Left out on purpose: `ink`/`paper` (UI skin colour roles), `ledger`
(the core `ItemLedger`), `lantern`/`candle`, `bell`, `seal`, `wax`, roof and wall surfaces (`slate`, `shingle`,
`mortar`, `thatch`, `tile`: palette work, 8), `count`.

New ranked findings:

| # | Sev. | Where | Hardcoded | Cat. | Under `prehistoric` |
|---|---|---|---|---|---|
| 39 | S1 | `data/` outside `data/themes/` (the core layer): `structures` 1,044 fantasy words, `combat` 703, `monsters` 506, `crafting` 397, `cultures` 334, `ai` 258, `biomes` 256, `magic` 208, `quests` 197 (`story_templates.json`, `situation_kinds.json`, `consequences.json`...), `surfacing`, `dialogue`, `l10n`, `config` | fantasy prose and ids in the theme-neutral layer | noun/rule | c-packs layers `core -> data/themes/<t>/overrides/ -> packs`. With fantasy text in core, a prehistoric theme must override nearly every core file to say nothing fantasy; quest beats from `data/quests/story_templates.json` show "tavern", "reeve", "purse" under any theme. Needs a content split (core = neutral ids, words in the theme) with c-packs; the lint scans code only and does not gate data. |
| 40 | S2 | `game/world/hamlet/`: `hamlet_nav.gd:65,149,220,328,391,577`, `hamlet_residents.gd:53,264`, `grammar_adapter.gd:91`, `hamlet_realizer.gd:642-647`, `hamlet_world.gd:429`, `hamlet_schedule.gd:64`, `hamlet_stamper.gd:397-410,550,755,1156,1184,1674`, `cottage_adapter.gd:81,98`, `plan_adapter.gd:110`, `structure_registry.gd:956` | which type ids are not homes (`well`, `wayside_shrine`, `barn`) and which is the water source (`well`) | rule | A theme's `spring` or `fire_pit` would be treated as a house (beds, residents, setbacks). Not caught by the word list (the ids are neutral words). Same fix shape as 34 (`building_groups` in `hamlet_roles.json`), but only useful once a theme can place its own types at all (7): left open with 7. |
| 41 | S3 | `game/world/land_plan/settlement_signage.gd:20-60,146,315-330` | shop kinds `smithy`, `bakery`, `alchemist`; sign words "Forge & Anvil", "Alembic & Vial"; `TAVERN_ADJECTIVES` "Golden", "Silver", "Iron"; glyphs keyed by shop | noun | Showcase-only builder (`capture_m12_showcase.gd`); signs say smithy and alchemist. Table move to `structures/signage.json` when signage enters the live world. |
| 42 | S3 | `game/world/structures/m4_structure_builder.gd:1500` (`stype_has_flowers`: `tavern`, `trading_post`, `watermill`) and the per-type branches of the m3-m12 builders | look rules keyed by fantasy type ids | rule | Part of 7: a theme type gets no flowers, porch or chimney rule without a builder edit. |
| 43 | S1 (merge) | `game/core/data_packs.gd:21` on `claude/cloud-c-packs` (`const DEFAULT_THEME := "fantasy"`) | the default theme id spelled a second time | path | Not on this branch: the theme lint fails (T01) on the merge of c-packs. Fix at the merge: `const DEFAULT_THEME := ThemeData.DEFAULT_ID`, or end the line with `# theme-lint: ok (default theme id, same as ThemeData.DEFAULT_ID)`. |
| 44 | S3 | `game/quests/m5_beat_engine.gd:629,707,1206,1233`, `quest_director.gd:574,1527-1540`, `rumour_contract_engine.gd:720-723,837,919,941,2210` | "Tavern talk in...", moot solvers ("the parish elder", "a passing guild convoy"), contest prizes ("a silver cup"), "Reeve of", "Tavern whispers in...", "the overdue wagons", chronicle anchor words, issuer roles, the save envelope's `theme_id: "fantasy"` | noun/rule/path | **Fixed** this session (theme data; digest-identical under fantasy). |

### Fourth-session check (at `5b5e526d`)

**Integration since `11bc98df`** (23 commits, PC lanes: first-look round two, scenes, E triage) touched no planner,
quest, chronicle or `game/core/` file. Gated findings it brought, compared file by file with the lint run on a clean
`5b5e526d` checkout: `game/world/grammar/voxel_craft.gd:21` palette +3 (the `ember` coal group `#e8540f`,
`#c2400e`, `#8e2c0a` under the fire ring's new flame) and `game/world/grammar/voxel_overworld.gd` palette -1 (the
falls mist ramp left for `falls_mist.gdshader`). Both are look, part of 38, owed after Phase A; baseline 12,692 ->
12,694 with the list in `baseline.json` "raised". This branch adds **none** in any scope (all scopes: 16,102 findings
on integration, 15,829 here; every per-file difference is a decrease in a file this lane fixed).

**Spot-check of 20 findings** (one seeded random gated hit for each of the 20 most frequent words; file:line at
`8c2b05ac`):

| Word | Hit | Verdict |
|---|---|---|
| `iron` | `caravan_voxel_builder.gd:722` `&"iron"` material | true (8, 9) |
| `gold` | `salvage_voxel_builder.gd:1297` `&"gold"` material | true (8) |
| `coin` | `cathedral_megaproject_sim.gd:671` error code `negative_start_coin` | true rule, internal id: nothing shown |
| `brass` | `poi_registry.gd:35` "A weathered brass sky-wheel..." | true, shown text |
| `silver` | `world_codex_model.gd:3186` codex field notes | true, shown text |
| `crown` | `royal_mint_sim.gd:2199` save key `crown_treasury_cp` | true rule; a save key, renaming needs a migration |
| `royal` | `menagerie_voxel_builder.gd:58` `&"velvet_royal"` | weak: a colour name (royal purple), still a fantasy material id |
| `charter` | `maritime_shipping_sim.gd:1907` `charter_paid` | weak: ship hire, not a feudal charter; the trade is still fantasy |
| `book` | `library_press_sim.gd:886` `book_id` | true for a theme without writing |
| `guild` | `bathhouse_voxel_builder.gd:1214` `guild_banner` waypoint | true |
| `inn` | `world_codex_model.gd:2819` "The Sunken Flagon Inn ..." | true, shown text |
| `abbey` | `stone_bridge_sim.gd:1931` `used_live_abbey_sim` | true rule, internal flag |
| `purse` | `orientation_line.gd:608` service `&"purse"` | true rule, internal service name |
| `tavern` | `interior_kit_assembler.gd:852` `tavern_bar_kegs` | true |
| `cathedral` | `university_scholastic_sim.gd:496` "Cathedral Town %d" | true, shown fallback |
| `steel` | `cathedral_works_voxel_builder.gd:772` `&"steel"` material | true |
| `crypt` | `world_codex_model.gd:2504` aliases `crypt_lore_lectern` | true |
| `forge` | `market_screen.gd:853` art piece `forge_iron/recess` | true (38 kind: art-kit name) |
| `copper` | `heraldry_generator.gd:180` tincture `"copper": "or"` | true |
| `noble` | `travelling_troupe_sim.gd:1122` venue `noble_masque_hall` | true |

No absurd hit: 18 true, 2 weak (another sense of the word, still in fantasy content). Tree crowns, hair and
leaf colours among `crown`/`gold`/`book` hits: 9 of 1,288, none in the top. Two lint corrections from this check:

- **False positive fixed.** The c-packs trial merge showed `letter`/`letters` (writing group) firing on id
  validation messages ("lower-case letters, digits", "differ only by letter case": 5 T01 on
  `game/core/packs/`). `terms.json` now has `other_senses`: narrow phrases blanked before matching. No count on
  this branch changed (every existing `letter` hit is a written letter); self-test added.
- **Known gap, not fixed.** `.gdshader` files are not scanned: in the gated scopes 6 shaders under
  `game/world/grammar/` hold about 18 colour constants (water, terrain, falls, smoke). They are look (8), owed
  with palettes as data; adding the suffix would only move the baseline. `Color(1.0 / maxf(...))` style
  expressions that start with a number count as a palette (1 hit, `voxel_overworld.gd`): harmless.
- **Model kinds.** Palette detection is any non-grey `#rrggbb` or numeric `Color()` literal in any file of the
  scope; nothing reads voxel grids, palette groups or volumes, so box, low-poly and shader models are counted
  alike (STYLE_RULES section 1).

**Later heads.** `e5dcbf03` (shipped world caches) added no gated finding (audit-only: `game/scenes/launcher.gd` rule
+2, `game/scenes/inn/inn_evening.gd` noun +32). `aa8059c2` (prod-scenes round four) rewrote hamlet work-site picking;
the merge kept this lane's `workplace_first` group in the new `_work_at_yard` and brought one new finding:

| # | Sev. | Where | Hardcoded | Cat. | Under `prehistoric` |
|---|---|---|---|---|---|
| 45 | S2 | `game/world/hamlet/hamlet_schedule.gd:25-42` `WORK_ORDER` / `WORK_ORDER_DEFAULT` (integration `aa8059c2`) | which trade works at which site kind (`smith`, `innkeep`, `bard`, `baker`... -> barn, stall, farm, craft, yard); the lint sees only `bard` | rule | A theme's trades (`flint_knapper`, `gatherer`) get the default order; its sites are fine (kinds are neutral). Move the table verbatim to `structures/hamlet_roles.json` (`work_order`, `work_order_default`) read by `HamletTheme`, with the fixture theme given the keys. **Fixed** at the merge (third session): moved verbatim to `structures/hamlet_roles.json` `work_order`, read by `HamletTheme.work_order`; `WORK_ORDER_DEFAULT` (site kinds only) stays in code; fixture theme has the key. |

### Fifth-session check (at `0df08346`)

**Integration since `aa8059c2`** (142 commits: creatures on one kit `5c7e1292`, bodies/faces/clothes/weapons
`38439304` with the new sculpted figure (`game/rig/figure/`, `gdx_figure/`), cloud E's datalint and fork_drift fixes,
cloud I's repaired suites) touched 4 gated files (`game/world/dungeons/`), none of which gained or lost a finding:
**the gate stays at 12,694**. Almost all of the new code is in PC-owned model folders the lint did not read at all
(`game/rig`, `game/mounts`, `game/actors`, `game/people`, `game/creatures`, `game/combat`, `gdx_figure/src`). So that
it is not absorbed unseen, those folders are now a report-only scope, `pc_models` (`terms.json`; audited, never
gated, so a PC lane is not blocked; model-kind neutral: the figure is sculpted, not a voxel grid, and is counted the
same way). Measured on this branch before the merge (`e9075a15`) and after (`2b444077`), file by file:

- `pc_models`: 4,592 -> **4,790** (+198 in 14 files; +179 in `game/rig/figure/`).
- `boot` (`game/scenes`): 3,157 -> **3,170** (+13 in 4 files: the character creator, hero preview, valley activity
  stations and combat encounters).
- gated (core, planners, ui) and `theme_stand_in`: unchanged. All scopes: **20,666 findings in 320 files**
  (`FINDINGS.md`; 15,863 in 240 before the new scope).

The list is in `baseline.json` "raised" (at `0df08346`). Two ranked findings come of it; both are PC-owned, owed after
Phase A:

| # | Sev. | Where | Hardcoded | Cat. | Under `prehistoric` |
|---|---|---|---|---|---|
| 46 | S2 (PC) | `game/rig/figure/figure_spec.gd:9-44,157-159` (`HERO_KITS` keyed `man_at_arms`, `knight`, `hedge_mage`, `spellblade`; `METALS := [iron, mail, latten, metal]`), `figure_body.gd:496,709,738-756` (armour lofted in `m(&"iron")`), `figure_gear.gd`, `figure_head.gd`, `figure_ops.gd`, `game/people/creator/hero_look.gd` (skin, hair, eye, cloth and gear ramps as `#rrggbb`) | which kits a hero can wear, that armour and buckles are iron/mail/latten, and the figure's colour ramps | rule/palette | A no-metal theme still sculpts mail and iron plates; a palette without `iron` reaches the same gap as 9. Kits and ramps belong in theme data (`people/kits.json`, palette ramps with 8), metals read by role (9a). Model-kind neutral: the fix is a table, not a grid. |
| 47 | S3 (PC) | `game/people/creator/inn_discipline.gd:19-27,70` (`WEAPON_WORDS` "an arming sword", "a heater shield"; `tier := "iron"`), `game/scenes/menu/creator/character_creator.gd:44,55-61,380-381` (origin rows `became.sellsword`, "crown"/"purse" words, `arming_sword`), `game/actors/player/rig_actor.gd:912-915` and `game/rig/view_model.gd:863-864` (edge tables by weapon id `flanged_mace`, `halberd`), `game/rig/gear/voxel_gear.gd:186`, `game/mounts/horse_body.gd:52-120,551` (`horse`, `stirrup`), `game/people/villagers/inn_guest.gd:14` (`priest`) | weapon and gear names shown at creation and on the HUD; weapon ids as rule keys; the mount is a horse | noun/rule | Creation offers an arming sword and a heater shield, the HUD names them; a theme's own weapon ids get no edge rule. Weapon words to theme data next to the item names (39); edge rules keyed by a weapon's own data (`data/combat/voxel_gear_forms.json` is the natural place). |

`creature_painter.gd:111` `Color(1, 0, 1)` is a debug magenta (missing-material marker), not a look: no finding.

### Fifth-session check, second head (at `292dada3`)

Integration moved again during this session (`292dada3`: combat-feel round five with the barrow halls and the indoor
lens, cloud D's 2 km valley with `game/world/region/` and native `gdx/src/region/`, prod-scenes, cloud G ground
cover). Measured file by file on this branch before (`dfd3702f`) and after the merge (`6c906483`): **gated
12,694 -> 12,714** (+20 in 7 files), `boot` 3,170 -> 3,171 (+1, `valley_economy_binding.gd`), everything else unchanged
(`gdx/src/region/` has none). The gate was re-baselined with `init` and every file is listed in `baseline.json`
"raised"; this lane adds none.

| # | Sev. | Where | Hardcoded | Cat. | Under `prehistoric` |
|---|---|---|---|---|---|
| 48 | S3 | combat-feel (+12): `game/world/dungeons/barrow_halls.gd:176-290` (new: `goblin_tribe` lair, 4 light-pool colours), `dungeon_bestiary.gd` (`barrow` +1), `dungeon_occupants.gd:27` (`goblin_tribe` row), `game/world/interior_view.gd:59-61` (new: indoor rim/fill/key light colours); cloud D (+8): `game/world/region/region_pager.gd:670-679,829` (bridge browns, haze), `region_sites.gd:236` (`longhouse` structure kind for the byre), `region_design.gd:224` (`cart` in a planned-prop filter) | dungeon species and lair ids, light and bridge colours, a structure kind and a prop word | noun/palette/rule | The barrow still houses goblins and the 2 km valley still builds a longhouse byre and timber bridges in these browns; lights are mood, theme-neutral in practice. Owed by their lanes: colours with palettes as data (8), lair and structure kinds with 7 and 39. Weak: `cart` is a prop-op filter, nothing shown. |

### Sixth- and seventh-session checks (at `ef298243` and `abe8c832`)

New planners since `292dada3`: cloud F's settlements (`game/world/settlement/`, region flag only), cloud D's paged
far country (`region_pager.gd`), the quest and dungeon groundwork (`game/quests/dynamic/`, `dungeon_roster.gd`),
first-look's codex words and hero plates, combat-feel round six and the vault fight. Measured file by file before
and after each merge (`baseline.json` "raised" has every file and line):

- `ef298243` (merged at `74776080`): **gated 12,714 -> 12,793** (+79: cloud F +38, cloud D +2, first-look +39 net).
  The quest and dungeon groundwork and five of cloud F's files add **none** (they read data).
- `abe8c832` (merged at `93f8249d`): **gated 12,790 -> 12,792** (+2: combat-feel's second-fire light pools in
  `barrow_halls.gd:241,271`), `boot` +2 (`game/scenes/dungeon/vault_fight.gd` bone-dust ramp), `pc_models` +1
  (`game/combat/dungeon_fight.gd` `steel`).
- This lane's fixes since: 12,792 -> **12,773** (49, 50, 53, 54, two compiled-token lines marked).
- `07954815` (merged at `79d3e4c5`): none. `502242af` (merged at `3f7bc90f`): **gated 12,773 -> 12,776** (+3, combat-feel
  round eight: `dungeon_bestiary.gd:107` `skeleton_sword` gear id, `dungeon_occupants.gd:47` `goblin_tribe` rule, `interior_view.gd:58`
  near-light colour; with 48), `boot` +7 (`inn_evening.gd`), `pc_models` +9 (`rig_view_stances.gd` stance rows by weapon id, with 47).
- `28a14763` (merged at `0dab96a7`): **gated 12,776 -> 12,804** (+28, cloud F's settlement dress and inn variants: finding 56).
- `c8ac3ee2` (merged at `c7f9ea4f`): **gated 12,804 -> 12,810** (+6, first-look's graded dawn/dusk ramp in
  `atmosphere_rig.gd:790-795`, with 28 and 38), `boot` -2.
- `6453f306` (merged at `a7870107`): **gated 12,810 -> 12,862** (+55 brought, mostly prod-worldgen's v2 bridge and site
  plans and the pen kit; 3 moved out at the merge: 57 and the bridge's house-of-rest test, now `settlement_types` `lodging_kinds`).

| # | Sev. | Where | Hardcoded | Cat. | Under `prehistoric` |
|---|---|---|---|---|---|
| 49 | S3 | `game/core/chronicle_format.gd` `UNWORDED_EVENTS` (integ-fix): words for the event kinds the compiled chronicle writes as "kind 24" ("an army is raised", "the capital is moved", fallback "something the annals do not name") | event words | noun/rule | Chronicle lines about armies and capitals in a world of bands. **Fixed**: `chronicle/tags.json` `unworded_events`, `unworded_fallback` (`ChronicleFormat.unworded_event`). |
| 50 | S2 | `game/world/settlement/settlement_planner.gd:696-748` (cloud F): every settlement on a road gets a `tavern`; homes default `cottage`, rich add `townhouse`, poor drop `townhouse`/`shop_house` | building types added by rule | noun | Every road settlement grows a tavern, whatever the theme. **Fixed**: `structures/hamlet_roles.json` `settlement_types` (`HamletTheme.settlement_lodging_type`, `settlement_types`); a theme that names no lodging gets none by rule. |
| 51 | S3 | cloud F ids: role and door kind `inn` (`settlement_planner.gd:699,748`, `settlement_people.gd:81,183,280,345`, `settlement_doors.gd:20,124,202`, craft prefix `settlement_inn`), `settlement_crowd.gd:44` (`LOOK_ROLE` `innkeep` -> `innkeeper` look id), rule keys `inn_roads`/`inn_wealth` in `data/world/settlement_rules.json` | role, door-kind and look ids | noun | Ids, not text: nothing is shown, and the building type behind the role is now the theme's (50). Renaming them changes plans, door metadata and craft keys (CONTENT_VERSION). Accepted as ids until roles are designed with 7 and 39; the look id belongs with the people data (39). |
| 52 | S3 | first-look: `game/ui/codex/codex_words.gd` (new: the codex's coin/purse/forge/guild/cart words, 53 hits, 23 moved from `world_codex_screen.gd`), `game/ui/hud/hero_plates.gd` (PC HUD: `iron` plate tints, sword/longsword/mace labels) | codex words, HUD weapon labels and tints | rule/noun | The codex explains coin and forges; the HUD names a longsword. `codex_words.gd` is one table already: move it whole to `ui/codex_words.json` when first-look is done with it (owed by first-look / PC after Phase A); weapon labels with 47. |
| 53 | S3 | `game/world/settlement/settlement_services.gd:297-382` (cloud F): the stall and bed cards and toasts ("Buy %s for %d cp", "Your purse", "The Inn", "Slept the night at the inn of %s"), card material `forge_iron` | shown text, currency unit, art-kit material | rule/noun | A prehistoric settlement sells in copper pennies at an inn with an iron card. **Fixed**: `settlements/services.json` (`SettlementServices.word`, card material through `_with_material`); the code keeps neutral stand-ins only. |
| 54 | S3 | `game/core/chronicle_format.gd:16` `MONTH_NAMES` (with the unused copy `quest_director.gd:23`); copies in `game/ui/calendar_hud.gd:35` (used by `game/ui/kit/player_words.gd:66`) and `game/scenes/menu/menu_format.gd:11` (PC) | month names (rest of 24) | noun | Dates in quests and the chronicle say Firstthaw and Snowend. **Fixed in core**: `chronicle/calendar.json` `months` (`ChronicleFormat.month_names`); the compiled chronicle writes months as numbers, so nothing has to match it. The HUD and menu copies are PC-owned: owed after Phase A (call `ChronicleFormat.month_names()`). |
| 55 | S3 | `game/quests/quest_director.gd:585-587`, `game/quests/m5_beat_engine.gd:1244`: the `#site#` of a threat quest, "%s Outskirts" and "The Wolf Ridge above %s" (not in the word list) | shown place words | noun | Harmless words, but fixed text in two engines. **Fixed**: `quests/director_prose.json` `bindings` and `quests/resolution_branches.json` `prose` (`site_outskirts`, `site_wolf_ridge`). |
| 56 | S3 | cloud F at `28a14763`: `game/world/settlement/dress/dress_props.gd` (new: sign letters and lantern lofted in `&"iron"` lines 65-179, `flail_floor` prop id, a lantern colour), `settlement_dress.gd` (new: `inn` role, `inn_horses`/`inn_pen` rule keys), `settlement_planner.gd:422-1087` (inn variants from `rules.inns`, `inn` record key) | material group by fantasy metal, ids | rule/noun | Ids again (as 51): the inn variants are already data (`data/world/settlement_rules.json` `inns`); the lodging type is the theme's (50). The `iron` material reads crash a no-metal palette like 9 (same fix: material by role). Owed by cloud F with 9 and 51. |
| 57 | S2 | `game/world/hamlet/hamlet_schedule.gd:33` `GATHER_HALLS` (prod-scenes, `6453f306`): `tavern`, `tavern_hall`, `longhouse` | which buildings a dusk gathering fills | noun | A theme's meeting hut gets a doorstep gathering only. **Fixed** at the merge: `structures/hamlet_roles.json` `building_groups` `gather_hall` (`HamletTheme.building_in`). |
| 58 | S2 | prod-worldgen v2 (`6453f306`): `chronicle/src/site_plan.cpp` (structure ids by settlement role: `curtain_wall`, `gatehouse`, `smithy_house`, `castle`...), `world_data.cpp`, `game/world/settlement/settlement_planner.gd:170-171` (`PLAN_SKIP`, the plan ids the region does not build as work), `:1233` (`castle` plan key), `game/world/grammar/voxel_craft.gd` (pen kit groups and metal parts) | the Chronicle's settlement structures are fantasy ids compiled in C++ | noun/rule/palette | A prehistoric Chronicle still plans gatehouses and castles; the planner skips by those ids. Same fix as 7 and 18 (structure kinds by role, the theme naming its types); C++, Windows DLL: owed by prod-worldgen with the PC lead. The house-of-rest test the bridge added reads theme data (`lodging_kinds`). |

Also from these merges, folded into 48 (owed by their lanes): `region_pager.gd:35-37` far-country wood/water/road
colours (cloud D, `ef298243`), `barrow_halls.gd:241,271` second-fire light pools (combat-feel, `abe8c832`). Report only:
`vault_fight.gd:410-411` bone-dust ramp (prod-scenes), `dungeon_fight.gd:179` `steel` (the weapon-trail preset
key, moved unchanged out of `living_valley.gd`), `region_sites.gd:355` `longhouse` byre type (48, with 7).

## What a prehistoric run would see today

Booting `--theme prehistoric` registers the prehistoric `ThemeRegistry` pack, swaps the UI skin, and then
builds the fantasy valley (tavern, smithy, iron lamps), fantasy dialogue, quests, heraldry, chronicle names and
coin prices. Nothing crashes, because nothing prehistoric is ever read. The crash risks (9, and missing files
once loaders do follow the theme) appear the moment the theme id reaches the loaders, so the path fix comes
with a fallback to the core/fantasy file until the c-packs resolver owns layering.

## Fix order (this lane: planners, `game/core/`, UI callers)

How a fix is made: the table moves verbatim to `data/themes/fantasy/<domain>/<file>.json` and is read through
`ThemeData` (`table()`, or `int_table()` for integer-only tables, so types and text stay byte-identical); a theme
without the file falls back to the fantasy copy; a test-only stub theme
(`game/themes/tests/fixtures/prehistoric/`, served through `ThemeData.set_pack_root`) proves the callers change
output with no code edit (`test_theme_data`). When the c-packs resolver lands, `ThemeData.load_json` delegates to
`DataPacks.load_json("themes/<active>/<sub>")` and the pack root becomes one of its layers.

1. **Done** (`28ea2bd7`): theme-folder reads go through `ThemeData`, which follows `GameSession.theme_id`
   (findings 1-3, 5; the planner/UI/core call sites). Byte-identical under `fantasy`.
2. **Done**: furnish archetypes (20, `92b7e4c1`) and quest meeting-house/rival/given names (25, `71ec3a1a`) are
   theme data. Chronicle tag labels and month names (24) stay: the month names must match the compiled
   `chronicle/theme/theme.cpp` date text that `ChronicleFormat` normalises, so they move with 23.
3. **Done** at `187b7e51`: quest resolution branches (31), director prose (32), emergent contract archetypes
   (33), hamlet building/role groups (34 = 19), chronicle tag labels (35 = 24); `crown_r` in
   `theme_op_registry.gd` marked (a tree crown radius).
3a. Open: material access by role with a theme-data alias table, so a palette without `iron` doesn't crash (9).
   Not done here: `VoxelPalette` is shared with the PC model work (rig, mounts, critters, weapons), and the
   alias belongs with palettes-as-data (8); it needs the PC lead.
4. Open, needs design with c-packs and the PC lead: structure-type registration hook (7), palettes as data
   (8), valley site plan by role (10), sim catalog per pack (15), chronicle theme grammar in data (23, C++),
   deed goods by core token (12, caller side in `game/scenes/valley`, PC).
5. **Owed after Phase A** (PC-owned files, audited, not edited): valley site plan and landmarks (10:
   `valley_site_plan.gd` is the valley landscape), the inn and launcher (11, 22), `valley_deeds.gd` coin word
   (26), HUD colours and catalog (15, 27: `world_hud_orchestrator.gd`, `game/ui/hud/*`), `calendar_season_hud.gd`
   theme paths (3), `menu_format.gd` tag labels (37), weapon/rig/mount/critter palettes (8, model-kind neutral).
6. **Left to c-packs** (loader files it migrated, `git diff --stat` of `claude/cloud-c-packs`): `quest_data.gd`
   and `m5_quest_catalog.gd` good ids and stand-in tables (13, 32), `world_grammar.gd`, `monster_data.gd`,
   `crafting_data.gd`, `people_data.gd`.
