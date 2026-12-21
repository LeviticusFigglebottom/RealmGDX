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

## 3. What this part changes (summary; details in the commits)

- `data/themes/prehistoric/` is a real data theme (manifest `theme.json`, chronicle, quests, settlements,
  structures, economy, people), the fixtures promoted into it.
- One generic theme discovery (`ThemeRegistry.build_default()`): the default pack, every `data/themes/<id>/theme.json`,
  every `res://themes/<id>/<id>_pack.gd` that can register itself. Menu, HUD orchestrator and the theme-choice model
  use it; the three theme branches above are data lookups now (`description`, `ui_skin`, `ThemeData.DEFAULT_ID`).
- `ThemeData` "layer over default" documents: a theme file with `"layer": "over_default"` is merged onto the
  default theme's copy, read per file (quests no longer folder-granular).
- Theme places in the walked world (`game/world/theme_sites/`): the active theme's `structures/world_sites.json`
  places its own building types beside the green, built by `ThemePlannerCore` with its ops; each site offers its
  use on the interact key: barter (the theme's `economy/exchange.json`, prices from the live Chronicle by
  `BarterPriceEngine`), the theme's work (a quest into the journal), rest. A theme that ships no
  `world_sites.json` (fantasy) gets nothing: fantasy output unchanged.
- Data-defined builder ops (`ThemeOpRegistry.register_data_ops`): the theme's `structures/ops.json` declares
  `post_ring` as steps of boxes, discs and rings by palette role; run when the walked world builds the site.
- Guard: `theme_lint.py branches` fails on any theme-name branch or non-default theme id literal in core,
  planners, UI and boot scopes (planted fault in its tests).

## 4. Still not reachable for a second theme (owed, with owner)

See section 2's last two lists: the hand-authored valley town and its cards (PC lanes), resident names (C++
theme stand-in), the valley palette (code ramps), the dialogue grammar (one per process, theme-wide files), the
calendar HUD and journey-start culture reads (PC lane / valley glue), the dungeon site text paths.
