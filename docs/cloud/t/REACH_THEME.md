# REACH: the second theme (`prehistoric`) from Title to the walked world (B5 / M10)

Cloud lead T, part `theme`, branch `claude/cloud-t-theme`, audited at `c416fbbc` (`claude/trial-stage3`).
Headless Linux; anything rendered is llvmpipe / NOT GPU-verified. Earlier ranked audit (lane c-theme):
`docs/prod/theme/AUDIT.md`; machine counts: `docs/prod/theme/FINDINGS.md`. This file is the player's path.

## 1. The path today (before this part)

| Step | What the player does | State at `c416fbbc` |
|---|---|---|
| Title | New Journey | reachable |
| New Journey, "Your realm" page | "Setting" row of buttons (`ThemeSelectButton_<id>`) | **reachable**: Fantasy, Prehistoric, Steampunk buttons. `MainMenu.select_theme` switches `ThemeRegistry`, `SchemaConfig.theme_id`, the wizard skin |
| Begin | `launch_new_world()` -> `start_world` signal -> `RealmLauncher.start_world_scene` | **reachable**: `theme_id` rides the session config into `LivingValley.configure` -> `ValleySession.boot` -> `set_theme_id` -> `GameSession.theme_id` -> `ThemeData.set_active` (probe: menu -> valley gives `ThemeData.active_id() == "prehistoric"`, 48 s boot on 4 shared cores) |
| The walked world | walk, talk, trade, board | **fantasy in all but the UI skin.** `data/themes/prehistoric/` did not exist, so every `ThemeData` read fell back to `data/themes/fantasy/`: the notice board showed "The Empty Sacks of ..." (fantasy `quests/text_kinds.json`), the chronicle tags and months, settlement service words, hamlet roles were fantasy |
| Barter | - | **headless only**: `BarterPriceEngine` (`game/themes/barter_price_engine.gd`) quotes and executes slot trades in `test_m10_second_theme_gate.gd` / `test_m10_prehistoric_session_e2e.gd`; no person, place or prompt in the world offers it |
| Own buildings | - | **headless / capture only**: `ThemePlannerCore.build_structure_in_volume` builds the lodge, pit-dwelling and totem ring into a stand-alone `VoxelVolume` (`game/themes/tools/capture_m10_prehistoric.gd`); nothing places them in the valley |
| Own operation | - | **headless only**: `prehistoric_ops.gd` registers GDScript builder ops into a `ThemeOpRegistry` the world never creates. GAME_PLAN 4.12 names the prehistoric ops `hide_tent`, `post_ring`, `cave_paint`: none exists |
| Own quests / words | - | **fixtures only**: `game/themes/tests/fixtures/prehistoric/` (chronicle tags + calendar, quest prose/names/contracts/branches, services, hamlet roles, furnish archetypes) is served only when a test calls `ThemeData.set_pack_root` |
| Save / load | save, Continue | **reachable**: `theme_id` is in the RLMSAVE header and TRVL; reload restores it (`test_m10_prehistoric_session_e2e.gd`) |

## 2. Where core assumed fantasy (found on the path)

Theme-name branches (`if theme == ...`), the B5 hard gate:
- `game/scenes/menu/main_menu.gd` `_build_theme_ui_for_pack`: `if pid == "fantasy"` (skin choice).
- `game/scenes/menu/main_menu.gd` `_theme_tagline_for_pack`: `match id: "fantasy" / "prehistoric" / "steampunk"` (taglines in code).
- `game/scenes/launcher.gd` save routing: `saved_theme == "fantasy"` (TRVL fallback).
- theme_lint counted 2 branches at its audit; both in `game/scenes` (report-only scope, so never gated).

Hardcoded theme ids and theme packs (not branches, but the second theme cannot appear without editing them):
- `PrehistoricThemePack.register_into(reg)` called by name in `main_menu.gd` (`build_default_theme_registry`),
  `game/ui/world_hud_orchestrator.gd` (`_ensure_theme_registry`) and `game/ui/models/theme_choice_model.gd`
  (`build_registry`); the steampunk pack by a literal `res://themes/steampunk/...` path in all three.
- `main_menu.gd registered_theme_ids()`: a literal order `["fantasy", "prehistoric", "steampunk"]`.
- `"fantasy"` default literals: `main_menu.gd`, `launcher.gd` (4), `schema_config.gd` (2), `valley_session.gd` (2),
  `living_valley.gd`, `world_hud_orchestrator.gd` (4), `realm_travel_signpost.gd` (2), `realm_collectors.gd`,
  `realm_watch.gd`, `text_grammar.gd`, `post_m14_session.gd`, `bubble_ai_director.gd`, and a `"theme_id": "fantasy"`
  label in the export dict of ~60 showcase sims (`game/{world,crafting,livelihoods,travel,people,politics,combat,...}/*_sim.gd`).

Hardcoded fantasy data paths still read in the walked world (owed; most are PC-lane files):
- `game/ui/hud/calendar_season_hud.gd:509,528` (`themes/fantasy/cultures/...`; PC lane `game/ui/`).
- `game/scenes/valley/journey_start.gd:174` (`themes/fantasy/cultures/%s.json`).
- `game/world/dungeons/site/site_dungeon_story.gd:17-19`, `site_dungeon_entrance.gd:18`, `site_dungeon_planner.gd:14`.
- `game/themes/fantasy/fantasy_adapter.gd` (the default theme's own adapter; fine).

Folder-granular theme reads (a theme that ships one file of a folder loses the rest):
- `game/quests/quest_data.gd` and `game/quests/m5_quest_catalog.gd` resolve the whole `quests/` folder, so a
  theme with only `quests/director_prose.json` would have had no `text_kinds.json`.
- `game/dialogue/text_grammar.gd`: one shared grammar for `themes/<DataPacks.active_theme()>/dialogue`, built once
  per process; it does not follow `ThemeData.set_active` (two theme ids: `ThemeData` vs `DataPacks`).
- `game/ui/ui_skin.gd` `ThemeData.dir_path("ui")` (folder fallback; fine for a theme with no `ui/`).

Fantasy content in the walked valley (hand-authored, PC lanes; not data a theme can replace today):
- `game/scenes/valley/valley_landscape_builder.gd` `SITE_RECORDS`/`SITE_NAMES`/landmarks: the Sunken Flagon tavern,
  smithy, granary, watchtower, barrow, mill, by literal id (AUDIT finding 4/7).
- `game/scenes/valley/valley_deeds_presenter.gd`: board, granary, stall and arrest cards' words ("The Notice Board",
  "coppers", "Lift something", "Steel against the watch").
- `game/scenes/valley/living_valley.gd interact_prompt`: "Enter the Sunken Flagon", "The tithe granary".
- Residents' names: Chronicle's compiled theme stand-in `chronicle/theme/theme.cpp` (C++; AUDIT finding 5).
- The voxel palette of the valley itself (`voxel_palette.gd` and builders; AUDIT finding 3).

## 3. The path after this part (branch `claude/cloud-t-theme`)

| Step | What the player does | Now |
|---|---|---|
| New Journey, "Your realm" | press **Prehistoric** in the Setting row | the row is built from `ThemeRegistry.build_default()`: the default pack, every `data/themes/<id>/theme.json`, every `res://themes/<id>/<id>_pack.gd`; tooltip = the pack's `description` |
| Begin | | the valley boots under the theme (session, GameSession, ThemeData agree) |
| The walked world | walk west of the green (about 26-66 m west, 14-40 m south of the village centre) | **four theme places stand there**: Barter Ring (`barter_ring`, built by the data op `post_ring`), Mammoth-Bone Lodge, Winter Pit-Dwelling, Totem Hearth-Ring: the theme's own building types from `theme.json`, built by `ThemePlannerCore` + the theme's ops, on clear level ground off roads and water, with trimesh collision |
| Barter | walk to the ring, `[E] Barter with Ama Two-Rivers` | the card lists what you carry (a newcomer's pack from `economy/exchange.json`) and three trades at today's worth (the live Chronicle's relative prices, `BarterPriceEngine`); a button trades goods for goods: no currency, purse and Chronicle untouched |
| Its quest | at the lodge, `[E] Ask Hunt-Mother Nira what the clan needs` | the card offers the clan's work (the board's open Chronicle quest, worded by the theme's `quests/text_kinds.json`: "Before First Frost at Halorias", "... Sledges"); its button puts it in the journal |
| Its words | board, journal, chronicle | quest titles, offers, objectives, nouns (`quests/nouns.json`), chronicle tag labels and months, service cards, hamlet roles: the theme's |
| Its operation | - | `post_ring` is declared in `data/themes/prehistoric/structures/ops.json` and run by `ThemeOpRegistry.register_data_ops` (no script), when the ring is built |
| Save / load | quick save, Continue | theme id and the goods carried (PLYR subsystem `theme_sites`) come back |

Generic pieces added to core (no theme named; `theme_lint branches` = 0):
- `ThemeRegistry.build_default()`, `data_theme_ids()`, `ordered_ids()`: one discovery for menu, HUD, theme-choice model.
- `ThemeData.over_default()` / `merge_over()`: a theme document marked `"layer": "over_default"` names only what it
  changes; `QuestData` and `M5QuestCatalog` read theme quest files per file.
- `ThemeOpRegistry.register_data_ops()` / `register_pack_data_ops()`: builder ops as data steps (box, clear, disc,
  ring, posts, line, light, anchor); a pack names its file in `structures.data_ops`.
- `ThemeSites` + `ThemeSitesLedger` (`game/world/theme_sites/`): the active theme's `structures/world_sites.json` in
  the walked world; uses `exchange` (barter by `economy/exchange.json`), `work` (quest board hook), `look`.
- `ShippedCache.data_key()` hashes only the default theme's folder (a second theme reaches the key via
  `DataPacks.content_key()`), so adding a theme keeps the default journey's shipped caches.
- The three theme branches are gone (pack `description`, named skin from the pack's `ui_skin.id`,
  `ThemeData.DEFAULT_ID`); default-id literals in menu/launcher/HUD/session use `ThemeData.DEFAULT_ID`.

## 4. Still not reachable for a second theme (owed, with owner)

- The hand-authored valley town is still there under every theme: Sunken Flagon, smithy, granary, watchtower,
  barrow, mill (`valley_landscape_builder.gd` SITE_RECORDS, valley_world; PC lanes / settlement planner). The
  theme's places stand beside it; a theme cannot yet replace or hide the default town (AUDIT finding 4/7).
- Fantasy words on the valley's own cards and prompts (`valley_deeds_presenter.gd`, `living_valley.gd
  interact_prompt`, "coppers", "Sunken Flagon"); the orientation quest "The Road In" (`OrientationLine`).
- The good a shortage quest names comes from the Chronicle's core good id ("grain"), not the theme's goods.
- Residents' names: Chronicle's compiled stand-in (`chronicle/theme/theme.cpp`, C++).
- Dialogue grammar: one shared `TextGrammar` per process on `DataPacks.active_theme()`, which `ThemeData.set_active`
  does not move; the prehistoric theme ships no dialogue folder, and linking the two ids would leave it with no
  grammar. Needs per-file fallback in `TextGrammar` first.
- Valley voxel palette (code ramps), sky/biome look: unchanged (AUDIT finding 3).
- Hardcoded fantasy paths still on the path: `calendar_season_hud.gd:509,528` (PC lane `game/ui/hud`),
  `journey_start.gd:174`, `site_dungeon_*` const paths.
- The `"theme_id": "fantasy"` export labels of ~60 showcase sims (labels only, not branches).
- The barter goods live beside the coin purse (ThemeSitesLedger); the rest of the economy (stalls, inn, fines,
  wages) still pays in coin under a barter theme.

## 5. What the PC must photograph (llvmpipe here; NOT GPU-verified)

Start: Title -> New Journey -> "Your realm" page -> press **Prehistoric** in the Setting row -> preset Old Empire,
seed 9 -> Begin (Quick Begin is fine). The journey opens at dusk (start hour of the journey); take the day shots
after one sleep or with the dev clock at 10:00.

1. **New Journey, Setting row** with Prehistoric pressed (and its tooltip hovered): the theme choice.
2. **Barter Ring**, day 10:00, from about 12 m south-east of it, looking north-west (village centre (0,0) -> ring
   near (-26, 30) in world x,z): posts, bone caps, hide awnings, ochre stone. Check it sits on the ground (no float,
   no sink) and clear of the road.
3. **Mammoth-Bone Lodge** near (-44, 14) and **Winter Pit-Dwelling** near (-40, 40), day 10:00, each from its door
   side; walk in to check the collision (trimesh) lets you enter and does not trap you.
4. **Totem Hearth-Ring**: near (-60, 30) or the first clear ground outward (it moved to about (-66, 24) on seed 9);
   one shot at day 10:00 and one at night 22:00 (hearth light colour from the theme's ember shade).
5. **The barter card**: stand at the ring, the prompt "[E] Barter with Ama Two-Rivers" visible; press E; the card
   with "You carry" and the three trades; press the first; the toast and the updated card.
6. **The lodge card and the journal**: "[E] Ask Hunt-Mother Nira what the clan needs", the card with the clan's
   work, pressed; then the journal showing "Before First Frost at ..." (theme words).
7. **The notice board** in the village: titles in the theme's words.
8. A **wide shot** from the green looking west at dusk, all four places with the default town at the edge: the
   look the second theme has today (judge whether it reads as one place).

## 6. Tests and gates (this part)

- `game/themes/tests/test_b5_second_theme_journey.gd` (new, CI): 18 checks J1-J8 from New Journey by the menu's
  Setting button, Begin, the interact key and card buttons.
- `game/themes/tests/test_theme_data_layers_ops.gd` (new, CI): over_default layers, QuestData per file, data ops
  with planted bad steps, discovery.
- `tools/theme_lint/theme_lint.py branches` (T03, new, data_tools_ci): no theme branch and no non-default theme
  named, in any scope; planted faults in `tools/theme_lint/tests/test_theme_lint.py`.
- `test_m10_prehistoric_session_e2e` and `test_m10_second_theme_gate` now read the data theme (registered in CI).
