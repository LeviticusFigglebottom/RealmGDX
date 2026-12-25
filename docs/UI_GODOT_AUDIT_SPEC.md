# UI Godot audit and overhaul spec (Package C)

Status: design spec written ahead of the build, from code at `origin/main` `fb3428b`. Nothing here was rendered: the GDExtensions are Windows-only, so every claim about the screen comes from reading the code. Lines that need a running game to confirm are marked **VERIFY IN LIVE PLAY**. The local session treats this doc as its starting design and changes it where live play proves it wrong.

Binding inputs: `docs/UI_STYLE.md` (rules, registers, type), `docs/UI_SCREENS.md` (screen contracts), the plates in `docs/ui-mockups/`, and the decisions in the handoff prompt (skins follow the speaker, one skin per style group first, goblins use mismatched frames, upright text, WCAG 4.5:1, input only through `data/input/actions.json`, per-`player_slot` everything).

Ownership (from the handoff track table): the UI track owns `game/ui/**`, `game/audio/caption_strip.gd`, `game/scenes/menu/**`, `game/scenes/valley/valley_hud.gd`, `game/scenes/valley/valley_pause_menu.gd`, `game/dialogue/ui/**`, the `[display]` block of `game/project.godot`, and `docs/ui-mockups/**`. Surfaces built inside other tracks' files (the valley modals in `valley_activity_stations.gd`, `valley_road_encounters.gd`, `valley_wilderness_sites.gd`, and `quests/emergent/notice_board_view.gd`) are listed here, but the UI track changes them through the lead (see §5.4).

---

## 0. Units used in this doc

`project.godot:12-15` sets a 1600×900 base with `stretch/mode="canvas_items"` and `aspect="keep_height"`. So the UI canvas is always **900 units tall**, and its width follows the window's aspect:

| Window | Canvas (design units, "du") | Physical px per du |
|---|---|---|
| 1280×720 | 1600×900 | 0.80 |
| 1600×900 | 1600×900 | 1.00 |
| 1920×1080 | 1600×900 | 1.20 |
| 2560×1080 (21:9) | 2133×900 | 1.20 |
| 3840×2160 | 1600×900 | 2.40 |
| 1920×1200 (16:10, extra check) | 1440×900 | 1.33 |

Every size in this doc is in **du** unless it says px. Plates in `docs/ui-mockups/` are drawn at 1920×1080, so plate px ÷ 1.2 = du. Two consequences drive much of the audit:

1. **All 16:9 resolutions share one layout.** 720p, 1080p and 4K differ only in px per du. A layout bug that shows at one 16:9 size shows at all of them. The real layout variants are 21:9 (wider) and 16:10 (narrower).
2. **Edge margins written in du shrink on small windows.** The gate is "no rect within 20 **px** of the edge". At 720p, 20 px = 25 du. Every R0 safe pad below 25 du fails at 1280×720 (§1.3).

`UiSkin` font functions (`ui_skin.gd:214-240`) take `viewport_h` and scale against 1080. Callers pass the canvas height (`get_visible_rect().size.y`), which is always 900 now, so body = 19 du, dialogue = 23 du (22.5 rounded), label = 11 du, title = 30 du, content margin = 30 du. Those are fine numbers; the scaling path is just indirect (§3.8).

---

## 1. The real UI surface list (built from code)

The brief says 16 surfaces and names 19. The code has 19 named player surfaces plus 13 more that a player can reach today. Numbering below is used through the rest of the doc.

### 1.1 Inventory

| # | Surface | File(s) | Mounted by (valley path) | Notes |
|---|---|---|---|---|
| S01 | Main menu (title) | `game/scenes/menu/main_menu.gd` (4207 lines), `main_menu.tscn` | `scenes/launcher.gd:46` | plate `mainmenu.html` |
| S02 | New Journey wizard | `main_menu.gd:2015-2653`, `spawn_picker.gd`, `schema_config.gd`, `watch_mode.gd` | main menu | 5 steps: theme, preset, customise, watch, spawn |
| S03 | Load Journey | `main_menu.gd:2654-2796` | main menu | |
| S04 | Settings | `main_menu.gd:3156-3675` (title) and `valley_pause_menu.gd:225-305` (in game) | both | two different settings UIs |
| S05 | Pause menu | `game/scenes/valley/valley_pause_menu.gd` | `living_valley.gd:820` | |
| S06 | Gameplay HUD: compass, vitals, weapon strip, target bar, prompt, location banner, status banner | `game/scenes/valley/valley_hud.gd` | `living_valley.gd:805` | no crosshair, no lock-on marker |
| S07 | Captions and bark subtitles | `game/audio/caption_strip.gd` | `living_valley.gd:778-787` | |
| S08 | Notice toasts and arrival digest | `game/ui/notice_toast_bar.gd` | `world_hud_orchestrator.gd:325-330`; a second copy at `valley_hud.gd:885-889` | two instances |
| S09 | Dialogue panel | `game/dialogue/ui/dialogue_panel.gd` | inn scenes only; **not mounted in the Living Valley** | valley NPCs have no conversation UI |
| S10 | Journal | `game/ui/screens/journal_screen.gd` | `PlayerScreensHost` | plate `journal.html` |
| S11 | Inventory and equipment | `game/ui/screens/inventory_screen.gd` | `PlayerScreensHost` | plate `inventory.html` |
| S12 | Character and progression | `game/ui/screens_m7/character_screen.gd` | `PlayerScreensHost` (M7 tab row) | |
| S13 | Crafting | `game/ui/screens/crafting_screen.gd` | `PlayerScreensHost` | |
| S14 | Market and shop | `game/ui/screens/market_screen.gd` | `PlayerScreensHost` | plate `market.html` |
| S15 | World and local map | `game/ui/screens/map_screen.gd`, `game/ui/hud/atlas_compass_overlay.gd`, `valley_hud.gd:931-997` | `M` routes to the Atlas (`living_valley.gd:1087`) | three map surfaces |
| S16 | Chronicle viewer | `game/ui/screens/chronicle_viewer_screen.gd`; `game/ui/chronicle_book.gd` (`valley_hud.gd:911-919`, key B) | both | two chronicle surfaces |
| S17 | World codex | `game/ui/codex/world_codex_screen.gd` + `world_codex_model.gd` | `world_hud_orchestrator.gd:1438-1500`; also main menu `main_menu.gd:3011` | opens on waystone interact |
| S18 | Waypost travel | `game/ui/realm_travel_signpost.gd` (2D), `realm_travel_waypost_3d.gd` (3D post) | orchestrator / valley | |
| S19 | Dark-place override | `ui_skin.gd:131-180` resolver, `dark.json` | every skinned surface | not a screen, a skin switch |
| S20 | Onboarding hints | `game/ui/screens/onboarding_overlay.gd` | orchestrator `:309-314` | suppressed on live clean start (`living_valley.gd:1115`) |
| S21 | Companions and property | `game/ui/screens_m7/companions_property_screen.gd` | `PlayerScreensHost` | |
| S22 | Banking and council | `game/ui/screens_m7/banking_council_screen.gd` | `PlayerScreensHost` | regal register by content |
| S23 | Crime and standing | `game/ui/screens_m7/crime_status_screen.gd` | `PlayerScreensHost` | |
| S24 | Calendar HUD, season ribbon, atlas status pill | `game/ui/calendar_hud.gd`, `game/ui/hud/calendar_season_hud.gd`, orchestrator `:347-360` | orchestrator | all hidden by default (`world_hud_orchestrator.gd:73-76`) |
| S25 | Notice board (rumours, clue web) | `game/quests/emergent/notice_board_view.gd` | orchestrator `:1614-1700` | |
| S26 | Activity-station modal | `game/scenes/valley/valley_activity_stations.gd:1551-1955` | interact | right-side card |
| S27 | Road-encounter modal | `game/scenes/valley/valley_road_encounters.gd:1869-2130` | interact | right-side card |
| S28 | Wilderness-site modal | `game/scenes/valley/valley_wilderness_sites.gd:2013-2200` | interact | right-side card |
| S29 | World-space text | `game/dialogue/ui/bark_label.gd` (Label3D), `realm_travel_waypost_3d.gd:409-427`, ProximityBillboard Label3Ds (`valley_pillar_hub.gd:271-300`, `valley_road_encounters.gd:740-775`) | world | billboards and carved signs |
| S30 | Main-menu extras: Co-op lobby, Codex, Credits, Realm Tools modal | `main_menu.gd:2797, 3011, 3676, 1697-1760`; `net/coop_lobby_hud.gd` | main menu | Realm Tools sits on the title screen |
| S31 | Developer surfaces: console, perf HUD, worldline modal, render overlay, photo mode | `game/ui/dev_console.gd`, `polish/perf_telemetry_hud.gd`, `game/ui/worldline_view.gd` (`valley_hud.gd:921-929`), `rendering/feature_overlay.gd`, `polish/photo_mode.gd` | orchestrator / HUD | console bound to `dev_console` in world context |
| S32 | Scene-local copies in the hamlet, inn and dungeon scenes | `scenes/inn/inn_hud.gd`, `scenes/inn/pause_menu.gd`, `scenes/hamlet/hamlet_pause_menu.gd`, `hamlet_activity_stations.gd:1270-1320`, `hamlet_living_events.gd:1661-1710`, `inn_patron_tales_and_gear.gd:1633`, `inn_hearth_activities.gd:1665`, `dungeon_*:` overlay canvases at layer 24 | launcher routes `hamlet`, `inn`, `dungeon` | separate HUDs and pause menus per scene |

S19 (dark override) and S29 (world text) are rules, not panels. The other 30 are things a player can open or see. S30-S32 must either move onto the shared contract or be removed from the player path.

### 1.2 Patterns that repeat across surfaces

These cause most of what Aaron saw. Each surface entry in §1.3 points back to them by letter.

- **P1. Raw positions under a CanvasLayer.** HUD widgets are added straight under a `CanvasLayer`, anchors forced to top-left (`valley_hud.gd:628-637`), then placed with `position =` every layout pass (`valley_hud.gd:1049-1176`, `world_hud_orchestrator.gd:2339-2422`, `caption_strip.gd:257-271`, `realm_travel_signpost.gd:1283-1297`, `valley_activity_stations.gd:1937-1950`). Nothing re-lays out when text changes unless the code remembers to call `_layout()`. Anchors and containers would do this for free.
- **P2. Full-screen panels that should be windows.** `PlayerScreensHost` stretches all ten screens to the full canvas minus 32/18 du (`player_screens_host.gd:154-172`, `:289`). The codex overlay is full canvas minus 24/16 (`world_hud_orchestrator.gd:1448-1466`). The notice board is full canvas minus 16/12 (`:1626-1643`). The Atlas is full canvas minus 68/44 (`atlas_compass_overlay.gd:512-524`). Every main-menu sub-view is a full-rect `PanelContainer` (`main_menu.gd:2019, 2658, 2801, 3015, 3160, 3680`). The worldline modal is 88% × 86% of the canvas (`valley_hud.gd:1166-1168`). And **interacting with a waystone opens the full-screen codex** (`living_valley.gd:2091` → `action_interact_waystone(best_id, true)` → `valley_pillar_hub.gd:353`, `open_codex_overlay = true`). This is the "random menus taking up the whole screen" complaint.
- **P3. Edge pads below the gate.** R0's safe pads are 24/14/20 du in `valley_hud.gd:639-650`, 16 du in `caption_strip.gd:26` and `notice_toast_bar.gd:17`, 20/16 du in `world_hud_orchestrator.gd:2350`, 12 du in `realm_travel_signpost.gd:1284-1296`, 18 du top margin in the screens host. At 1280×720 those are 11 to 19 px: all fail "no rect within 20 px of the edge".
- **P4. StyleBoxFlat instead of the skin.** 62 `StyleBoxFlat.new()` calls across the UI files (caption pill `caption_strip.gd:160-177`, toasts `notice_toast_bar.gd:191`, HUD banners `valley_hud.gd:668, 800, 861, 1021`, pause `valley_pause_menu.gd:493, 531, 550, 562`, onboarding `onboarding_overlay.gd:797, 842`, Atlas `atlas_compass_overlay.gd:191, 206, 219, 359`, season ribbon `calendar_season_hud.gd:1447-1690`, signpost `realm_travel_signpost.gd:780, 853, 876`, codex 7, main menu 7, station modals). Each hand-picks hex colours, so the HUD, toasts and captions share no material with the skinned screens, and dark-place overrides only work where someone wrote an `if skin == "dark"` branch.
- **P5. Hard-coded font sizes outside the theme.** 10 to 22 du set with `add_theme_font_size_override` on HUD and overlay labels: weapon slots 10 du (`valley_hud.gd:788`), weapon and condition labels 11 du (`:751, :764`), onboarding eyebrow and progress 10 du (`onboarding_overlay.gd:821, 824`), signpost stats 10 du (`realm_travel_signpost.gd:814`), Atlas 12-22 du (`atlas_compass_overlay.gd:558-769`). These ignore `accessibility.text_size` and fall below the label floor (11 du). At 720p, 10 du is 8 px.
- **P6. Unbounded or two-pass autowrap.** 166 `autowrap_mode` assignments in the UI and modal files; 156 have no explicit width on the label. Most sit inside a `ScrollContainer` with horizontal scroll disabled inside a full-rect screen, which bounds them. The risky ones are labels inside shrink-wrapped panels sized by `reset_size()` or `get_combined_minimum_size()`: `atlas_compass_overlay.gd:705, 727, 734, 757, 855, 871`, `calendar_season_hud.gd:1194, 1202, 1235, 1353-1367, 1404, 1426`, `onboarding_overlay.gd` (bounded at `:730, :739`), `valley_activity_stations.gd:1702, 1716, 1798, 1843, 1883` (panel sized by `reset_size()` at `:1940-1948`), `notice_board_view.gd:571, 578, 858, 1034-1083`. Once P2 is fixed and screens become windows sized by content, the bounded ones become risky too, so the contract in §3.5 applies everywhere.
- **P7. Duplicate surfaces.** Three maps (S15), two chronicle viewers (S16), two notice toast bars (S08), two settings UIs (S04), a status banner in the HUD (`valley_hud.gd:893-908`) that duplicates notice toasts, and scene-local HUDs and pause menus in the hamlet and inn (S32). Each copy drifts in look and behaviour.
- **P8. Developer text in player surfaces.** The notice board subtitle reads "Live C++ Chronicle · Hearthfolk Vellum UiSkin · Upright Text" (`notice_board_view.gd:491`). Station and encounter modals show "telemetry" tiles (`valley_activity_stations.gd:1955+`, `valley_road_encounters.gd:2075-2122`). The codex model is full of tracker ids and test counts shown as player text: "G-33 Geometric Reliefs" (`world_codex_model.gd:2282`), "SoundBank 146/146 (JOB-034)" (`:3069`), "JOB-034 Live MP3 Pack" (`:3058`), "Audio & Perf Telemetry" (`:156`), "Calendar Almanac (G-48)" (`:2972`), "CALENDAR G-48" tab (`world_codex_screen.gd:976`). The "Realm Tools" button sits on the title screen (`main_menu.gd:1679`). This is the "leftover test-harness chrome" the brief names.
- **P9. Layer order with ties and gaps.** CanvasLayer values today: HUD 15, orchestrator 20, dialogue 20 (tie), signpost 24, captions 25, station modal 28, road modal 29, wilderness modal 30, pause 40, perf HUD 55. Captions (25) draw above the player screens (20), and `living_valley.gd:1406` does not suppress captions when `is_screens_open()` or the dev console is open, so a bark can draw over the inventory. **VERIFY IN LIVE PLAY.**
- **P10. Mouse mode written by many surfaces.** `Input.mouse_mode` is set in `player_screens_host.gd:603-604, 629-633`, `valley_pause_menu.gd:664-693`, `realm_travel_signpost.gd:465`, `world_hud_orchestrator.gd:1919, 1977-1978, 2033-2035`, `scenes/inn/pause_menu.gd`. Each saves and restores "previous" mode on its own, so two modals opened in sequence can restore the wrong mode.

No Control in the UI code has a non-zero rotation (`grep` finds only `rotation = 0.0` resets and one 3D sun). So "menus at the wrong orientation" is not a rotated Control. The likely causes are (a) world-space text: carved waypost labels flip by 180° on the back face (`realm_travel_waypost_3d.gd:426`) and `BILLBOARD_FIXED_Y` labels tilt away when seen from above or below (`valley_pillar_hub.gd:276`, `valley_road_encounters.gd:750`); (b) full-screen panels appearing at odd moments (P2); (c) right-side station modals that read like a sideways column. **VERIFY IN LIVE PLAY**: capture each of these at the angle a player meets them.

### 1.3 Per-surface audit

Format: how it is built, what is wrong (with file:line and pattern letters), register and skin source per UI_STYLE §2, and the target layout. Target sizes are maxima at text size 1.0 on a 1600×900 canvas; §4 has the summary table.

**S01 Main menu (title).** Built: full-rect `Control` with a 3D diorama backdrop (`main_menu.gd:1300-1330`), root `MarginContainer` 42/32 du (`:1334-1338`), title view = HBox with a 432 du nav column (`:1516`) holding a `PanelContainer`, "REALM" at 64 du, tagline 17 du, five buttons (Continue, New Journey, Load Journey, Settings, Quit) at 40-44 du tall, and a "Realm Tools" button in a corner (`:1679`) that opens a modal with realm travel, codex, co-op, credits and language (`:1697-1760`). Wrong: Realm Tools is developer chrome on the first screen a player sees (P8); seven `StyleBoxFlat` (P4); the title wordmark reads "REALM" while the plate reads "RealmGDX" (decide one; the plate is not binding on the name). Mostly sound otherwise: five primary buttons meets the 12-shot sheet's "≤ 5 primary buttons". Register regal, skin `neutral`. Target: `mainmenu.html` as drawn. Full screen allowed. Nav column 420 du wide, anchored left at SAFE + 48 du, vertically centred; diorama visible across the rest. Move co-op and credits into a small text row under Quit; move language to Settings; drop Realm Tools from release builds (keep behind the debug build flag).

**S02 New Journey wizard.** Built: full-rect `PanelContainer` (`main_menu.gd:2019`) with a step strip ("1. Choose Your World" `:2052`), Back / Quick Begin / Next buttons 130-160 × 36 du (`:2143-2183`), seed `SpinBox` 150 du (`:2508`), and sub-panels from `schema_config.gd`, `watch_mode.gd`, `spawn_picker.gd` (each with its own `StyleBoxFlat`, `schema_config.gd` 3, `spawn_picker.gd` 2, `watch_mode.gd` 2). Wrong: full-screen form over the diorama (P2); the five-step wizard reads as a form ("formal form-wizard stiffness"); config-schema fields are exposed raw. Register regal; the window is an oak planning board and each origin card a charter in its own culture's skin. Target: `journey.html`. A centred book-like panel max 1180 × 780 du over a dimmed diorama, three steps not five: (1) choose a world (preset cards, with the seed under "More"), (2) choose your origin and spawn (origin culture card previews its skin), (3) review and begin. Watch mode and the full schema editor move under an "Advanced" disclosure. Quick Begin stays as the primary button on step 1.

**S03 Load Journey.** Built: full-rect `PanelContainer` (`main_menu.gd:2658`) with a scroll list (`:2698`). Wrong: full screen (P2). Register regal; the window is the player's chronicle, a leather-bound book. Target: `journey.html` load panel, max 1040 × 760 du centred; each save as a row with a thumbnail slot (16:9, 160 × 90 du), journey name, origin, in-game date, real date, play time; Load as primary; Delete needs a confirm dialog.

**S04 Settings.** Built twice. Title: full-rect panel (`main_menu.gd:3160`) with a tab bar (`:3220-3237`; the comment says 4 tabs, the file header says 5) and pref rows driven by `client_prefs.json` (sliders 150 du `:3504`, option buttons 180 du `:3545`). In game: an inline view inside the pause column with quality, master volume, music volume, FOV and text scale (`valley_pause_menu.gd:225-305`), on a `StyleBoxFlat` card (`:493`). Wrong: two UIs for one set of prefs (P7); the in-game one is missing controls, audio buses, accessibility and keybinds; full screen at the title (P2). Register regal, skin `menu_gilt`. Target: `pause.html` settings tabs, one `SettingsPanel` scene used by both callers: max 1040 × 760 du centred; tabs Display & Graphics, Audio, Controls, Accessibility, Gameplay; rows label (left, 360 du) + control (right); a live preview strip for text size and caption style on the Accessibility tab.

**S05 Pause menu.** Built: `CanvasLayer` layer 40 (`valley_pause_menu.gd:51`), full-rect dim `ColorRect` (`:80-83`), `CenterContainer` with a column panel whose stylebox is `StyleBoxEmpty` (`:488-492`), title "The Living Valley" 28/34 du (`:516`), italic status line, buttons 38-44 du tall, width 360-460 du (`:504`). Wrong: buttons float on the dimmed world with no material (P4 inverse: skin theme set, then overridden with an empty box); `compact` is decided by `vh <= 760 or vw <= 1320` (`:478`) but `vh` is always 900 under `canvas_items`, so the compact branch only fires on 16:10 or narrower; settings view is the partial copy above. Register regal, skin `menu_gilt`. Target: `pause.html`. Left-anchored column 400 du wide, full canvas height minus SAFE, as a carved gilt arch on velvet (`menu_gilt`, §2.4), over a 45% dim of the world (the world stays readable on the right). Items: Resume, Journal, Map, Settings, Save, Load, Quit to Title. Location, date and time as a small header. Settings opens the shared panel to the right of the column.

**S06 Gameplay HUD.** Built: `ValleyHUD extends CanvasLayer` (`valley_hud.gd:2`), layer 15 (`:103`), every widget a raw child of the layer with top-left anchors and an explicit position each pass (P1):
- compass ribbon 320-440 × 28 du at y = 14 (`:1052-1058`);
- location banner ≥ 280 du at y = 62 (`:1060-1069`), title 19 du Cinzel (`:697`), `StyleBoxFlat` (`:668`);
- combat target banner ≥ 246 du at y = 48 (`:1071-1080`) — it overlaps the compass zone (14 + 28 = 42) by design only 6 du apart, and overlaps the location banner (62) if both show; HP bar 210 × 6 (`:851`);
- vitals cluster bottom-left at x = 24, three bars 168-210 × 7 du (`:1082-1101`), weapon label 11 du, condition label 11 du, weapon slots row 10 du with hard-coded text "1:Sword 2:Axe 3:Bow 4:Staff" (`:777`);
- prompt panel bottom-centre ≥ 180 du, 48 du above the bottom (`:1103-1119`);
- status banner ("ActionFeedbackBanner", `:893-908`) bottom-centre 96 du above the bottom (`:1121-1156`) — a third toast system;
- its own `NoticeToastBar` (`:885-889`), suppressed when the orchestrator owns toasts.
Wrong: P1, P3 (top pad 14 du = 11 px at 720p), P4, P5, P7. No crosshair (the inn HUD has one, `inn_hud.gd:152`); no lock-on marker; no stamina "recovering" segment; no poise read on the target; weapon slot keys are written into the text instead of coming from the input binding (the slots are actually bound to `stance_guard`, `stance_flow`, `stance_press`, `spell_slot_1`, `living_valley.gd:2239-2246`, which the camera/combat track should split into `weapon_slot_1..4`). Register: the HUD wears `hud_iron` (§2.4); `dark` in dark places. Target: `hud.html`, cluster anchors in §3.3.

**S07 Captions.** Built: full-rect `Control` on its own layer 25 (`living_valley.gd:778-787`); one `PanelContainer` placed by hand (`caption_strip.gd:233-271`), width `clampf(vs.x * 0.48, 380, 760)` = 760 du on 16:9 whatever the text length (`:194-197`), font `vh / 56` = 16 du (`:597-602`), pad 18 × 9 du, up to 3 rows (`:21`), pill is a `StyleBoxFlat` (`:160-177`), speaker printed as `"%s: %s"` with the raw role id (`:508-509`, giving "merchant: Fine goods, fair weight."). Wrong: a 5-word bark gets a 760 du (912 px) bar, not a pill; three rows conflicts with the AI gate (one caption at a time, one line); 16 du safe edge (P3); P4; lower-case role id as the name. R0 fixed the 750 px explosion by sizing the label before layout (`:242-249`), and that fix holds. Register `hud_iron` (HUD), dark in dark places. Target: `hud.html` caption pill, §3.6.

**S08 Notice toasts and arrival digest.** Built: full-rect `Control`, toast stack placed at `clampf(vs.y * 0.11, 78, 128)` from the top and pushed below the calendar/perf column by the orchestrator (`world_hud_orchestrator.gd:2373-2380`); toast width 300-440 du (`notice_toast_bar.gd:253`); arrival digest up to 5 lines (`:13`), max height 260-380 du (`:222`); toast card `StyleBoxFlat` (`:191`); R0 fixed the two-pass wrap by giving the label an explicit width (`:268-273`). Wrong: two instances (P7); 16 du safe edge (P3); `StyleBoxFlat` cards (P4); toasts sit top-right under a calendar that is hidden by default, so the offset math is dead weight. Register: toasts are `hud_iron` text on a wash with an iron ring sigil; the digest wears the destination settlement's culture (`UI_SCREENS.md` §1.2). Target: `hud.html` toast stack and arrival digest, §3.3.

**S09 Dialogue panel.** Built: `CanvasLayer` layer 20 (`dialogue_panel.gd:67`), bottom-centred root width `min(vs.x * 0.68, max(dial_fs * 48, 760))` = 1080 du (`:309-310`), choices in three columns (`:311-319`), text scroll max `vs.y * 0.18` = 162 du (`:323`), speaker name at 1.22 × dialogue size; skin from the speaker's culture (`:255-271`), the only screen that already follows UI_STYLE §2 fully. Wrong: it is never mounted in the Living Valley, so valley NPCs have no conversation surface (the AI track's barks and the market need it); three fixed columns of choices force long choices to wrap into 330 du; no portrait slot although the plate has one. Register by speaker culture. Target: `dialogue.html` as drawn: bottom panel max 1100 × 360 du, portrait oval 140 × 170 du in its own left cell, name plaque above the text column, choices as one vertical list (numbered 1-9 with the `dialogue_choice_N` bindings) not columns. Since first-look round three, under a conversation camera (`sits_low`: the valley, the hamlet, the inn) the panel fits its words instead: no oval or plaque (the face itself stands above), as wide and tall as the speech and choices need, and a list of more than five choices goes on, still numbered downwards, in a second column, so that no choice is out of sight.

**S10-S14, S21-S23 Player screens (shared shell).** Built: `PlayerScreensHost extends Control`, full-rect with a scrim (`player_screens_host.gd:154-163`), shell margin 32/18 du (`:168-172`), two tab rows (core six, M7 four, `:193-207`), each screen full-rect inside the shell (`:289`); every screen builds a title row, error panel, `HBoxContainer` spread of a left and right column, each in a `ScrollContainer` with horizontal scroll disabled (e.g. `character_screen.gd:640-725`). Themes come from `UiSkin.build_theme` per screen (`character_screen.gd:245-252`), so these are the best-skinned surfaces in the game. Wrong: P2 (every one is full screen), P3 (18 du top), two rows of ten tabs, tab buttons restyled by duplicating the theme stylebox (`:929-944`); empty and error states reuse the same full-screen frame. Per screen:
- **S10 Journal** (`journal_screen.gd`, 19 autowrap labels, e.g. `:827-1025`): content fits the book spread on the plate. Register whimsical; skin origin culture. Target `journal.html`; full screen allowed (book spread max 1480 × 836 du).
- **S11 Inventory** (`inventory_screen.gd`, bag scroll `:728`, card scroll `:751`): Target `inventory.html`; max 1280 × 780 du; satchel grid left, paper doll centre, item card right with the maker's-culture tag.
- **S12 Character** (`character_screen.gd`): Target `character.html`; max 1200 × 780 du; absorbs S21 Companions & Holdings and S23 Standing as tabs, so the host drops to one tab row.
- **S13 Crafting** (`crafting_screen.gd`, blueprint scroll `:999`, preview scroll `:1125`): Target `crafting.html`; max 1280 × 780 du.
- **S14 Market** (`market_screen.gd`, slate scroll `:792`, office scroll `:812`): Target `market.html`; max 1240 × 760 du; skin settlement culture.
- **S22 Banking and council**: content belongs to the settlement, not the player. Target `settlement.html` (regal); max 1200 × 760 du; skin settlement culture. Opened from the counting house or council hall, not from the player tab row.

**S15 Map (three surfaces).** Built: (a) `map_screen.gd` in the screens host; (b) the Atlas folio, full canvas minus 68/44 du with a 44% backdrop (`atlas_compass_overlay.gd:509-524`), hard-coded fonts (P5), four `StyleBoxFlat` (P4), unbounded labels in shrink panels (P6, `:705-757`); (c) the HUD's own map modal (`valley_hud.gd:931-997`, canvas 500 × 540, `:945`). `M` goes to the Atlas (`living_valley.gd:1087`). Wrong: P7 above all. Register whimsical; skin origin culture. Target: `map.html`, one map surface built from the Atlas content and `map_screen.gd`'s inspector; full screen allowed; delete (c).

**S16 Chronicle.** Built: `chronicle_viewer_screen.gd` in the screens host (13 autowrap labels `:787-1157`) and `chronicle_book.gd` in a HUD modal 820-960 × 620-740 du (`valley_hud.gd:1160-1163`). Wrong: P7. Register by writer culture (dark for death and execution entries). Target: `chronicle.html`; one viewer, max 1280 × 800 du. The inn's diegetic Chronicle Book stays a world object that opens this viewer.

**S17 World codex.** Built: full canvas minus 24/16 du, 78% dim (`world_hud_orchestrator.gd:1448-1466`); 13 `UiSkin` calls, 7 `StyleBoxFlat`; detail labels unbounded inside expand columns (`world_codex_screen.gd:547-591`). Wrong: P2 (and it opens on waystone interact), P3 (16 du top), P8 (tracker ids in tab names and entries). Register regal (it is a library); the window is a leather-bound bestiary, entries may wear the writer's culture. Target: `codex.html`; max 1320 × 800 du; opened from the journal or pause menu, never by walking up to a waystone. A waystone shows the short world-space plaque (S29) and a prompt "Read the waystone", which opens the codex at that entry.

**S18 Waypost travel.** Built: `CanvasLayer` layer 24 (`realm_travel_signpost.gd:166`), a top-centre pill (`:1283-1284`) and a centred overlay clamped 12 du from edges (`:1295-1296`), labels with fixed 520-540 du widths (`:804, 817, 1028, 1039`), 10-11 du fonts (P5), `StyleBoxFlat` (P4), own mouse handling (P10). Register whimsical; skin of the settlement that owns the post. Target: `map.html` waypost travel panel: a right-anchored card 520 × max 680 du over the map, list of destinations with travel time, cost and road danger as words plus icon.

**S19 Dark-place override.** Built: `UiSkin.resolve_skin_id` returns `dark` when `dark_place`, `is_dark_place`, `register_override == "dark"` or `place_kind` is in `DARK_PLACE_KINDS` (`ui_skin.gd:43-55, 131-180`); `rot_ground` swap for rot sites (`:107-118`). Wrong: surfaces built from `StyleBoxFlat` (P4) only go dark where they branch by hand (`caption_strip.gd:162`, `valley_hud.gd:1022`); HUD banners, pause, onboarding, Atlas and signpost never go dark. Target: `magicdark.html`; every surface takes its frame from the theme, so the override reaches all of them.

**S20 Onboarding hints.** Built: card 380-460 du wide at x = 24 (`onboarding_overlay.gd:877-886`), above the vitals, bounded labels at 360 du (`:697-756`), 10-11 du fonts (`:821, 824, 856`), `StyleBoxFlat` (`:797, 842`). Wrong: P3, P4, P5. Register `hud_iron` (a book sigil with text on a wash). Target: `hud.html` hint card: left, above the vitals, 400 × max 180 du, one hint at a time with its key cap from the binding.

**S24 Calendar HUD, season ribbon, atlas pill.** Hidden by default. When enabled, the season ribbon is 648-700 du wide at the top centre (`world_hud_orchestrator.gd:2400-2411`), far too large for a HUD element, and nine unbounded autowrap labels sit inside it (P6). Target: fold date, season, moon and weather into the pause header and the journal's almanac page; keep the top-right calendar card (`calendar_hud.gd`, 260-380 du) as an optional HUD pref only.

**S25 Notice board.** Built: full canvas minus 16/12 du (`world_hud_orchestrator.gd:1626-1643`), inner full-rect layout (`notice_board_view.gd:453-468`), two columns 396/400 du min (`:508, :612`), dev subtitle text (`:491`). Wrong: P2, P3, P8. Register whimsical; skin writer (posting settlement) culture. Target: reuse the chronicle viewer's window, max 1240 × 780 du; pinned notices as a grid of paper slips; consequence ledger on the right page.

**S26-S28 Station, encounter and wilderness modals.** Built: each makes its own `CanvasLayer` (layers 28, 29, 30), a right-anchored panel 540-680 du wide whose height reaches `vs.y - 54 - 24` = 822 du on a 900 canvas (`valley_activity_stations.gd:1937-1950`), autowrap labels in a panel sized by `reset_size()` (P6), `StyleBoxFlat` tiles (P4), telemetry tiles (P8). Wrong: near-full-height columns read as a sideways menu; three copies of one modal. Register by the settlement or place (dark for barrows and ruins). Target: one shared `InteractionCard` (in `game/ui/`), right-anchored, 520 × max 560 du, with title, one-line motto, up to four action buttons and an outcome line; the three scene files call it instead of building their own.

**S29 World-space text.** Barks use a billboarded, outlined `Label3D` sized in screen pixels (`bark_label.gd:3-25`), so they also stack above heads while the caption shows the same line. Waypost labels are carved on both plank faces, the back one rotated 180° (`realm_travel_waypost_3d.gd:409-427`), which reads correctly from each side; check the font is not mirrored. Proximity billboards use `BILLBOARD_FIXED_Y` and appear within 3 m when faced (`valley_pillar_hub.gd:287-300`). Target: one rule, §3.9.

**S30 Main-menu extras.** Co-op lobby, codex, credits and Realm Tools are full-rect views (P2). Target: co-op and credits use the load panel's window size; codex uses S17's window; Realm Tools leaves the release build.

**S31 Developer surfaces.** The console is reachable in the world context with the backquote key (`actions.json` `dev_console`), 560-960 × 340-520 du at the top centre (`world_hud_orchestrator.gd:2383-2388`). Target: debug builds only, plus a ClientPref to enable in release; all dev surfaces obey the safe margin so they don't pollute captures; worldline modal leaves the HUD file.

**S32 Scene-local copies.** The hamlet and inn have their own HUDs and pause menus, and the dungeon scenes build overlay canvases at layer 24. The launcher still routes to them (`launcher.gd:48-50`). Target: they mount the same `ValleyHUD`, pause menu, caption strip and `InteractionCard` as the valley, or the launcher stops offering those scenes as player destinations. The lead decides which; the UI contract applies either way.

---

## 2. UiSkin and UiMaterials audit

### 2.1 What is good

- **Data model.** 13 skin JSONs in `data/themes/fantasy/ui/` (neutral, dark, 11 cultures) with ground, ink, ink_muted, accent, metal as palette groups plus hex, material `{kind, grain, noise_opacity}`, frame kind, corner ornament, margin, and per-culture title font. `ui_skin_lint` checks contrast, palette and fonts in CI (`tools/ci/data_tools_ci.sh:236-237`). Keep all of this.
- **Resolver.** `resolve_skin_id` already encodes UI_STYLE §2 (speaker, settlement, writer, origin, maker, neutral kinds, dark kinds). Keep it, and map the neutral kinds to the realm materials of UI_STYLE §2 (`hud_iron` for HUD kinds, `menu_gilt` for pause, settings and menus, `forge_iron` for crafting, `manuscript` illumination for journal, map and codex); the main menu keeps its own board.
- **Theme coverage.** `build_theme_from_spec` (`ui_skin.gd:822-1019`) sets Label, TitleLabel, SubtitleLabel, SectionLabel, RunicBandLabel, RichTextLabel, Button, PrimaryButton, FlatChoiceButton, OptionButton, LineEdit, separators, ProgressBar and an `InnerRecessPanel` variation. Screens that use only these variations swap skins correctly.
- **Contrast safety.** `_ensure_contrast` and `_best_contrast_ink` (`:1290-1304`) keep ink legible on every ground.
- **Determinism.** Integer-hash noise only (`ui_materials.gd:37-62`), no `randf`.
- **Goblin scavenged frames** are already data: `goblin_warren.json` names the stolen motifs (imperial meander, fjordfolk knotwork, hearthfolk double rule, steppe stitched), matching the decision.

### 2.2 What is wrong

1. **R0 removed the checkerboard by removing the material.** Before R0 a 24-px-cell, period-4 blob noise was added at full strength to dark leather and tiled every 96 px, which made the quilt. After R0 the amplitudes are 0.005 to 0.012 (`ui_materials.gd:445-546`) times `surface_scale` 0.42 (dark) or 0.72 (light) times `amp` (≈ 0.7-1.5). The result is about ±0.3% per channel, under one code value of an RGBA8 texture (1/255 = 0.39%). The panels now render as a flat fill (possibly with faint banding). The plates show visible, quiet material at the JSONs' own `noise_opacity` of 0.08-0.18. So the checkerboard is gone, but the "handmade elegance" target is not met.
2. **Low resolution, then magnified.** The panel texture is 160 × 160 px with a 32 px slice (`:13-15`). Drawn in du, it is magnified 1.2× at 1080p and 2.4× at 4K, so frame rules and ornaments blur at 4K. **VERIFY IN LIVE PLAY** at 3840×2160.
3. **Centre tiles at 96 px.** Non-double-rule frames set `AXIS_STRETCH_MODE_TILE` for both axes (`:191-197`), so the centre repeats every 96 du. Any visible grain will show a 96-du grid again. The plank seam every 48 px and the ledger rule every 24 px (`:476, :540`) are honest regular structures; the organic grounds must not repeat that visibly.
4. **One baked texture per (skin, colours, material, frame)** is generated pixel by pixel in GDScript at first use (`_synthesize_panel_image`, `:335-425`). Fine for 13 skins, but every StyleBoxFlat surface (P4) bypasses it, so half the game never shows a material.
5. **Recess, buttons, choices and progress bars are `StyleBoxFlat`** (`:207-333`). Acceptable for small parts, but their corner radius and border colour should come from the same frame art so buttons look cut from the same material.
6. **Font sizing is tied to `viewport_h / 1080`** while the canvas is always 900 tall. It works, but it invites code that passes physical height and double-scales. §3.8 fixes the path.
7. **No style groups.** Each culture is its own skin. The decision is one skin per style group first.

### 2.3 Target: textures and nine-slice per material

Approach: keep the runtime bake (it lets one grayscale source serve every culture's colours), but bake from authored grayscale sources instead of inline noise, at 2× resolution, and draw at du size using `ImageTexture.set_size_override()` so a 2× image draws at 1× du size and stays sharp at 4K. **VERIFY IN LIVE PLAY** that `StyleBoxTexture` honours the size override for its margins (if it does not, author at 1× and accept softer frames at 4K, or draw frames with a `NinePatchRect` child).

Sources, committed as PNG under `game/ui/textures/` and generated once by a deterministic script under `game/ui/tools/` (integer hashes, no `randf`):

- **Ground detail** `materials/<kind>.png`: 512 × 512, grayscale, mean 0.5, tileable. Drawn as a 256 × 256 du tile. Luminance RMS after tinting: 1.5-3.5% of the ground's luminance (dark grounds at the upper end, so the grain survives quantisation). Spectral rule for organic kinds (vellum, leather, slate, plaster, stone): energy only at feature sizes 2-24 src px (1-12 du); no feature larger than 24 src px, no single mark that the eye can find twice. Regular kinds (plank, weave, ledger) carry their real structure: plank boards every 96 src px with grain along x, weave threads at 6 src px pitch, ledger rules every 48 src px.
- **Frame masks** `frames/<frame>.png`: 2× nine-slice alpha masks. Corner 64 src px (32 du). Edge strips periodic with a 64 src px period (knotwork, meander, stitched, stepped) or plain (double_rule, iron). Two channels: R = metal (tinted with `metal`), G = ink line (tinted with `ink`).
- **Corner ornaments** `ornaments/<ornament>.png`: 2×, 96 src px, alpha, drawn inside the corner slice (brass_scroll, rune_knot, gilt_key, iron_rivet, thorn, plain).

Bake per skin: `ground × detail` for the centre, frame mask over it, ornament in each corner, a soft 12 du inner edge shadow in the slice (the handmade look comes from the edge wear here, which never tiles). Texture: 640 × 640 (64 corner + 512 centre + 64 corner), size override 320 × 320 du, `texture_margin` 32 du, `axis_stretch` `TILE_FIT` both axes (periods fit a whole count, so ornaments never cut mid-pattern). Mipmaps on and canvas filter `LINEAR_WITH_MIPMAPS` for the UI layers so 720p downscaling stays clean. Memory: 640² × 4 B ≈ 1.6 MB per baked skin, ≈ 25 MB for 13 skins plus rot variants.

Per material:

| Material | Used by (today) | Detail source | Tile | Frame default | Notes |
|---|---|---|---|---|---|
| vellum | hearthfolk, hedgefolk | fibre: elongated 2-12 px streaks along y, faint 1 px flecks | 256 du | double_rule / stitched | warmest; a 3% darker margin band inside the slice |
| leather | neutral, goblin_warren | pebble: isotropic 2-6 px cells, 1-2 px creases | 256 du | double_rule (brass) | must read on #120e0b: use RMS 3.5% and a slightly lifted mid-tone |
| plank | fjordfolk | grain along x, boards every 48 du, knots ≤ 10 du, at most 1 per tile | 256 du | knotwork | seams are honest, so repetition along y is fine |
| slate | market price board | micro-speckle 1-3 px, chalk dust smears ≤ 24 px at 1.5% | 256 du | oak `stepped` | |
| plaster | imperial, wellfolk | troweled: 8-24 px soft strokes at 1.5% | 256 du | meander / stepped | quietest, for the regal register |
| weave | clanfolk, canopy_kin, steppe_riders | warp/weft at 3 du pitch, slub every 7-13 threads | 256 du | knotwork / stepped / stitched | |
| stone | dark, forgefolk | pitted 2-8 px, faint tool marks at 45° | 256 du | double_rule (iron) / stepped | cold, low saturation |
| ledger | fenfolk | paper fibre + accent rules every 24 du | 256 du | double_rule | rules at 9% mix of accent as today |

Small parts: buttons, recess boxes, tabs and progress bars become `StyleBoxTexture` nine-slices cut from the same baked image (a 96 × 40 du button slice and a 64 × 64 du recess slice taken from the centre with a 1 du ink rule), so a button looks like the panel's material, not a flat box. Keep `StyleBoxFlat` only for 1-2 du rules and the progress fill.

### 2.4 The realm materials: `hud_iron`, `forge_iron`, `menu_gilt`, `manuscript`

Decided 2026-12-14 ("mix by screen"), after the panel-and-font plates read as corporate: each kind of screen gets its own look, and every look is drawn ornament and silhouette, never a box with text in it.

- **`hud_iron` (HUD, captions, toasts, hints, prompts).** Dark forged iron, low and sharp so the world stays the picture (Dark Souls and Elden Ring references in UI_STYLE §11). No panels: the vitals are a forged crest with the origin's sigil and enamel bars that end in spear points, each with an engraved glyph stud; weapons sit in diamond sockets on an iron rail with drawn icons, the item in hand in a large socket with an ember rim; the compass is a thin blade with a gilt notch; the boss bar has iron horns. Text sits on a soft dark wash (radial, no edges) with a dark outline on the letters. Build these as texture art (`TextureRect`, `NinePatchRect`), not `StyleBoxFlat`. It reads the dark override (cold ink, darker washes) and culture colours from data.
- **`forge_iron` (crafting).** The same metal as a riveted plate with cut corners and iron spurs, hammered dark, lit from below by the hearth. Contents keep their cultures.
- **`menu_gilt` (pause, settings, New Journey, Load, character, co-op and credits).** The gilded storybook: carved gilt frames (an arch for pause, chamfered rectangles elsewhere) with a pearl line and corner scrollwork on dark velvet, gems in claw settings, laurel sprigs on the chosen line, cloth pennants for tabs, carved plaques for buttons with the main one lacquered red. Book pages inside stay in the player's origin culture.
- **`manuscript` (journal, map, codex).** Illumination over the culture's page: gold-leaf initials on a quartered lapis and vermilion ground with white penwork, and painted bars in the outer margin with ivy leaves and gold bezants. Pages keep 44 du on the vine side so text never meets the vine.

### 2.5 Style-group-first skin plan

`data/cultures/*.json` already carry `style_family`: anglo (hearthfolk, fenfolk, clanfolk), norse (fjordfolk, forgefolk), latin (imperial), fey (hedgefolk), mixed (canopy_kin, steppe_riders, wellfolk, goblin_warren). "Mixed" is not a usable group, so this plan assigns the four mixed cultures by material and look:

| Group | Base skin (art authored first) | Members | Frame set | Corner ornament | Register default |
|---|---|---|---|---|---|
| realm | neutral (data only) | HUD (`hud_iron`), crafting (`forge_iron`), pause, settings and the other menus (`menu_gilt`), journal, map and codex illumination (`manuscript`), §2.4 | forged iron; gilt frame with pearls; vine margin | rivet and spur; gilt scrollwork with a gem; ivy and bezant | regal or dark by screen, never a generic box |
| anglo | hearthfolk | hearthfolk, fenfolk, clanfolk | double_rule | brass_scroll | whimsical (fenfolk dark by data) |
| norse | fjordfolk | fjordfolk, forgefolk | knotwork | rune_knot | regal halls, dark deep halls |
| latin | imperial | imperial, wellfolk | meander | gilt_key | regal |
| fey and wild | hedgefolk | hedgefolk, canopy_kin, steppe_riders | stitched | thorn | whimsical |
| dark | dark | dark places, rot ground | double_rule, iron | iron_rivet | dark |
| goblin | (composed) | goblin_warren | scavenged: four corners taken from anglo, norse, latin and fey sets, each corner a different metal tint | mismatched | dark |

Phase 1 (this overhaul): each culture keeps its own colours and title font from its JSON (cheap and already done) but uses its group's frame set and ornament. Its material stays as its JSON says (all eight materials are authored anyway). Add `"style_group": "<group>"` to each skin JSON; `ui_skin_lint` accepts unknown keys today (it checks named fields only), so this passes lint; add a lint rule that the group exists. Phase 2 (later): per-culture frames from `frame_kind` replace the group frame where they differ (clanfolk knotwork, canopy_kin and wellfolk and forgefolk stepped).

Goblin composition rule: corners are picked by a deterministic hash of the screen kind, so the same goblin ledger always shows the same mismatched corners, and text never touches any of them (content margin 30 du as for every skin). Edges use the plain double rule in tarnished iron between the stolen corners.

Speaker rule (decided): when speaker and place differ, the speaker's skin wins for dialogue; the settlement's skin wins for shop, price board and settlement screens; captions stay `hud_iron` (or dark); toasts are `hud_iron` text on a wash with an iron ring sigil.

---

## 3. Responsive layout and safe-zone contract (Godot 4)

### 3.1 Display settings

Keep `game/project.godot:12-15` as is: base 1600×900, `stretch/mode="canvas_items"`, `stretch/aspect="keep_height"`. R0 is in. `aspect="expand"` hits a 0/0 NaN in 4.8-beta5 headless (brief §1) and `keep_height` behaves well at 21:9. Add `display.ui_scale` wiring (pref exists in `data/config/client_prefs.json:316`, range 0.75-2.0, unused outside the season HUD): apply it as `Window.content_scale_factor`, clamped to 0.90-1.15 at runtime, because at 1.15 the canvas is 1391×783 du and every max panel size in §4 must still fit (they are sized for that). Set the pref's data range to 0.9-1.15 in the same change (the UI track coordinates the data edit with the lead).

### 3.2 Safe zone

- `SAFE = 32 du` from every canvas edge (25.6 px at 720p, 38 px at 1080p, 77 px at 4K). Everything that is not a full-bleed backdrop sits inside it.
- One `UiSafeFrame` node per player HUD and per modal layer: a full-rect `MarginContainer` with margins = SAFE, so children anchor to the safe rect, not the canvas.
- **Ultrawide.** On canvases wider than 16:9, HUD clusters anchor to a centred HUD frame of `min(canvas_w, 1600 du)` wide by default, so vitals and weapon strip don't sit at the far corners of a 2133 du canvas. A ClientPref `display.hud_frame` = `16_9` (default) | `full` spreads them to the safe edges. Menus and windows centre on the canvas either way. **VERIFY IN LIVE PLAY** at 2560×1080 that `16_9` reads better than `full`.
- 16:10 (1440 du) is the narrowest supported canvas. Every max width below fits in 1440 − 2 × 32 = 1376 du.

### 3.3 HUD clusters and anchors

All clusters are `Control`s parented to `UiSafeFrame` (or the HUD frame), positioned with anchor presets and offsets, never with `position =` in a layout pass. Text inside them is in containers that size to content (`SIZE_SHRINK_*` inside an anchored parent), so a text change re-lays out by itself.

| Cluster | Anchor preset | Offset from its anchor (du) | Size (du) | Visible when |
|---|---|---|---|---|
| Compass ribbon | `PRESET_CENTER_TOP` | top 0 | 400 × 26 | always (fades to 40% when calm) |
| Lock-on target bar | `PRESET_CENTER_TOP` | top 36 | 360 × 44 (name 13 du label, HP 6 du, poise 3 du) | a target is locked or a named foe is hit |
| Boss bar | `PRESET_CENTER_BOTTOM` | bottom −132 | 720 × 40 | boss engaged (replaces target bar) |
| Location banner | `PRESET_CENTER_TOP` | top 36 | max 560 × 64 | 3.5 s on arrival; hidden while the target bar shows |
| Notice toasts | `PRESET_TOP_RIGHT` | top 0, right 0 | 400 wide, ≤ 2 cards, each ≤ 112 tall | on notice |
| Arrival digest | `PRESET_TOP_RIGHT` | top 0 (replaces toasts while shown) | 440 × max 300 | 9 s on arrival |
| Vitals | `PRESET_BOTTOM_LEFT` | 0, 0 | 280 × 72 (health 240 × 8, stamina 200 × 6 with a "recovering" ghost segment, focus 200 × 6) | fades to 35% when full and calm |
| Weapon strip | `PRESET_BOTTOM_RIGHT` | 0, 0 | 300 × 88 (4 slots 48 × 48, active name 13 du label, key caps from bindings) | always in combat; fades when calm |
| Interact prompt | `PRESET_CENTER_BOTTOM` | bottom −16 | max 520 × 36 | target in reach |
| Caption pill | `PRESET_CENTER_BOTTOM` | bottom −64 | see §3.6 | caption active |
| Hint card | `PRESET_BOTTOM_LEFT` | bottom −88 | 400 × max 180 | onboarding hint |
| Crosshair | `PRESET_CENTER` | 0 | 24 × 24 | first person, or aiming bow or staff in third person (policy owned by the camera/combat spec) |
| Lock-on marker | world-projected | on target's chest point | 20 × 20 | target locked (position owned by the camera/combat spec; the UI draws it) |
| Perf HUD (dev) | `PRESET_TOP_LEFT` | 0, 0 | 280 × 210 | F3 |

No-overlap rule: caption max width = (weapon strip left edge − vitals right edge) − 2 × 16 du. On 16:9 that is 1600 − 64 − 300 − 280 − 32 = 924 → capped at 900. On 16:10 it is 764. Prompt and caption are stacked, never side by side. The location banner and target bar share a slot and never show together.

### 3.4 CanvasLayer order and modal stacking

One table for every scene (replaces P9):

| Layer | Contents |
|---|---|
| 0 | main-menu canvas and backdrop |
| 10 | gameplay HUD (`ValleyHUD`), crosshair, lock-on marker |
| 12 | hint card |
| 14 | captions and toasts (suppressed while any layer ≥ 20 surface is open) |
| 20 | dialogue panel, interaction card |
| 30 | windows: player screens, map, journal, codex, chronicle, notice board, waypost travel |
| 40 | pause and settings |
| 50 | loading and fades |
| 55 | perf HUD (dev) |
| 60 | error modal, dev console |

Stacking rules: one window at a time on layer 30; opening a window closes the dialogue panel or interaction card below it; pause (40) opens over a window and returns to it on Resume. Each window has a 45-60% scrim behind it (`ColorRect` on the same layer, full-bleed, `MOUSE_FILTER_STOP`). Focus: on open, focus the first actionable control (`grab_focus()` on the primary button or the first list row); on close, return focus to the control that opened it, or release it (`gui_release_focus()`) when returning to the world. Tabs cycle with `menu_tab_prev` / `menu_tab_next`; `menu_back` / `ui_cancel` closes the top surface only.

A single `UiModalStack` per player slot (in `game/ui/`) owns this: `push(surface)`, `pop()`, `top()`, `is_open()`. The suppression list in `living_valley.gd:1376-1410` becomes one call: HUD, captions and toasts hide when `UiModalStack.top()` is on layer ≥ 20. That fixes the missing `is_screens_open()` in the caption line.

### 3.5 Labels and text

1. **No autowrap without a bounded width.** A `Label` or `RichTextLabel` with `autowrap_mode != AUTOWRAP_OFF` must have either `custom_minimum_size.x > 0` set to the column width before its parent sizes, or an ancestor whose width comes from anchors or an explicit size (a window, a `UiSafeFrame` child, a `ScrollContainer` with horizontal scroll disabled inside one). Shrink-wrapped parents (`reset_size()`, `get_combined_minimum_size()` used to size the panel) never count as bounded.
2. **Never size a panel from a wrapping label's minimum size.** Measure with `Font.get_multiline_string_size(text, align, column_w, size)` (as R0 did in `caption_strip.gd:206-231`) and set the height, or let a container do it.
3. **Single-line labels** (titles, names, key caps, HUD numbers) use `autowrap_mode = AUTOWRAP_OFF` and `text_overrun_behavior = OVERRUN_TRIM_ELLIPSIS` with a bounded width, and expose the full text in a tooltip.
4. **Floors at text size 1.0:** body ≥ 16 du (19 by default), labels ≥ 11 du, HUD numbers ≥ 13 du, dialogue 23 du, caption 18 du, prompt 16 du. No `add_theme_font_size_override` with a literal: sizes come from the theme variations or from `UiMetrics` helpers that apply `accessibility.text_size`.
5. **Upright:** `rotation == 0` on every Control and every ancestor; no `Node2D` parent with rotation above a Control; text never inside a rotated `SubViewport`.
6. **Content margin:** ≥ 28 du between a frame rule or ornament and text (UI_STYLE §3 rule 3's 26 px at 1080p is 22 du; 28 du keeps today's skins).

### 3.6 Caption pill

Target for `"merchant: Fine goods, fair weight."`:

- Speaker shown as a name, not a role id: the NPC's given name when the player knows it, else the capitalised role ("Merchant"). The speaker is a Cinzel label in the accent colour (12 du), the line is EB Garamond 18 du, on one line.
- Caption = `hud_iron` text on a soft dark wash (no box edge), pad 16 du horizontal, 7 du vertical. Height = font line height (EB Garamond at 18 du ≈ 23 du) + 14 = **37 du = 44 px at 1080p**, inside the 48 px gate. **VERIFY IN LIVE PLAY**: measure the actual line height of the bundled EB Garamond; if the pill exceeds 40 du (48 px), drop the vertical pad to 5 du.
- Width fits the text: `min(text_w + 32, max_w)` with `max_w` from §3.3 (900 on 16:9) and a 200 du minimum. The sample line is about 300 du wide, so the pill is about 330 du (≈ 400 px at 1080p), not 760.
- One caption on screen at a time (matches the AI gate). Priority: spoken dialogue > directed bark > ambient bark. A higher priority line replaces a lower one; an equal one queues for at most 1.5 s, then drops.
- One line at text size ≤ 1.25. Above that, a caption may wrap to two lines (accessibility wins over the one-line rule; the gate measures at 1.0).
- Duration: `clamp(0.9 + 0.06 × chars, 2.0, 6.0)` s, fade 0.3 s (cut when `accessibility.motion_reduction`).
- When a caption shows, the matching `bark_label.gd` world label is not spawned for the same line (one place per line).

### 3.7 Which screens may be full screen, and maximum sizes

Full screen (backdrop to the canvas edge, chrome inside SAFE): **title (S01), map (S15), journal (S10)**. Every other panel has a maximum size and centres or anchors inside SAFE:

| Panel | Max w × h (du) | Anchor |
|---|---|---|
| New Journey | 1180 × 780 | centre |
| Load Journey, co-op lobby, credits | 1040 × 760 | centre |
| Settings | 1040 × 760 | centre (to the right of the pause column in game) |
| Pause column | 400 × (900 − 64) | left |
| Dialogue | 1100 × 360 | bottom centre, bottom −16 |
| Inventory | 1280 × 780 | centre |
| Character (with Standing, Companions tabs) | 1200 × 780 | centre |
| Crafting | 1280 × 780 | centre |
| Market | 1240 × 760 | centre |
| Settlement, banking and council | 1200 × 760 | centre |
| Chronicle viewer, notice board | 1280 × 800 | centre |
| Codex | 1320 × 800 | centre |
| Waypost travel card | 520 × 680 | right, over the map |
| Interaction card (stations, encounters, wild sites) | 520 × 560 | right, vertically centred |
| Confirm dialog | 520 × 240 | centre |
| Dev console | 960 × 420 | top centre |

At `display.ui_scale` 1.15 the canvas is 1391 × 783 du on 16:9 and 1252 × 783 on 16:10, so any max size larger than the safe canvas shrinks to it (`size = min(max, safe_rect)`), and contents scroll.

### 3.8 Text scaling

- Base sizes per UI_STYLE §4: body `vs.y / 48`, dialogue `vs.y / 40`. On the 900 du canvas: body 18.75 → 19 du, dialogue 22.5 → 23 du. Keep `UiSkin.body_font_size` and friends, but have every caller pass `UiMetrics.CANVAS_H = 900` instead of reading the viewport, so a future change to stretch mode can't double-scale. Remove the `vh <= 760` style branches (`valley_pause_menu.gd:478`, `valley_activity_stations.gd:1953`, `dialogue_panel.gd` paths): under `keep_height` they never fire on 16:9.
- `accessibility.text_size` range is 0.85-1.75 (`client_prefs.json:331-344`). `UiSkin` clamps to 0.75-1.75, the caption strip to 0.85-1.75, the pause menu caps at 1.08/1.24 (`valley_pause_menu.gd:479-480`), the station modal at 1.15 (`valley_activity_stations.gd:1933`), the signpost at 1.15 (`realm_travel_signpost.gd:1159`). Target: every surface honours the full 0.85-1.75 range; the largest setting is **1.75** (body 33 du, dialogue 39 du, label 19 du). Panels grow to their max size and then scroll; HUD clusters grow to 1.35× and then stop (a 1.75× compass would cover the world), except captions and prompts, which follow the full range.

### 3.9 World-space text

- Barks: drawn by the caption pill (§3.6) by default. The floating `Label3D` above the head is a ClientPref `accessibility.overhead_barks` (default off) so lines don't show twice.
- Signs and plaques: `BILLBOARD_DISABLED` for carved text, readable from the front face only; a back face carries the same text unmirrored, as `realm_travel_waypost_3d.gd:426` does now.
- Proximity labels: `BILLBOARD_ENABLED` (full billboard) rather than `FIXED_Y`, so text faces the camera when looked at from above or below; fixed screen-pixel size with `fixed_size = true` and a 16 du equivalent; never more than one proximity label visible.

### 3.10 Mouse mode

The camera/combat spec (`docs/COMBAT_CONTROLS_AUDIT_SPEC.md`) owns the capture policy and the single place that writes `Input.mouse_mode`. The UI's part: every surface declares `needs_cursor` when it registers with `UiModalStack`, and the capture owner releases the cursor while `UiModalStack` holds any surface that needs it. No UI file writes `Input.mouse_mode` directly; the writes listed in P10 are removed.

Needs a visible cursor: S01-S05, S09 (choices are clickable), S10-S18, S21-S23, S25-S28, S30, dev console, photo mode's panel. No cursor: S06, S07, S08, S20, S24, S29, the perf HUD.

---

## 4. Per-surface target designs mapped to plates

Plates that exist: `docs/ui-mockups/{mainmenu,dialogue,inventory,journal,market,chronicle,settlement,magicdark,skins}.html`, plus the seven drawn for this spec at 1920×1080 with notes under each screen: `hud.html`, `pause.html`, `journey.html`, `character.html`, `crafting.html`, `map.html`, `codex.html`. They were drawn without a live-build baseline, so the UI track checks them against its Phase 0 captures and corrects them before building from them. Dark-place versions of any surface follow `magicdark.html`.

| # | Surface | Plate | Skin | Register | Max size (du) |
|---|---|---|---|---|---|
| S01 | Main menu | `mainmenu.html` | neutral | regal | full screen |
| S02 | New Journey | `journey.html` | `menu_gilt`; origin cards in their culture | regal | 1180 × 780 |
| S03 | Load Journey | `journey.html` | `menu_gilt` holding the chronicle page | regal | 1040 × 760 |
| S04 | Settings | `pause.html` (tabs) | `menu_gilt` | regal | 1040 × 760 |
| S05 | Pause | `pause.html` | `menu_gilt` (arch) | regal | 400 × 836 column |
| S06 | Gameplay HUD | `hud.html` | `hud_iron`; dark in dark places | quiet (drawn iron, no panels) | clusters per §3.3 |
| S07 | Caption | `hud.html` | `hud_iron` text on a wash; dark | quiet | ≤ 900 × 40 |
| S08 | Toasts / arrival digest | `hud.html` | toasts `hud_iron` text on a wash with a ring sigil; digest a chalk slate in the destination culture | quiet / whimsical | 400 × 232 / 440 × 300 |
| S09 | Dialogue | `dialogue.html` | speaker culture | by culture | 1100 × 360 |
| S10 | Journal | `journal.html` | origin culture | whimsical | full screen |
| S11 | Inventory | `inventory.html` | origin culture; item tag maker culture | whimsical | 1280 × 780 |
| S12 | Character (+S21, S23 tabs) | `character.html` | `menu_gilt`; leaves in origin culture | regal | 1200 × 780 |
| S13 | Crafting | `crafting.html` | `forge_iron`; output tag maker culture | dark | 1280 × 780 |
| S14 | Market | `market.html` | settlement culture | by culture (Imperial forum regal) | 1240 × 760 |
| S15 | Map | `map.html` | origin culture with `manuscript` illumination | whimsical | full screen |
| S16 | Chronicle | `chronicle.html` | writer culture; dark for death entries | by culture | 1280 × 800 |
| S17 | Codex | `codex.html` | leather-bound bestiary with `manuscript` illumination; entries by writer culture | regal | 1320 × 800 |
| S18 | Waypost travel | `map.html` (travel card) | owning settlement culture | whimsical | 520 × 680 |
| S19 | Dark-place override | `magicdark.html` | dark (rot ground at rot sites) | dark | as the overridden surface |
| S20 | Hint | `hud.html` | `hud_iron`: book sigil and text on a wash | quiet | 400 × 180 |
| S22 | Banking and council | `settlement.html` | settlement culture | regal | 1200 × 760 |
| S24 | Calendar (optional) | `hud.html` | `hud_iron`: moon ring and text on a wash | quiet | 300 × 80 |
| S25 | Notice board | `chronicle.html` (ledger pages) | posting settlement culture | whimsical | 1280 × 800 |
| S26-S28 | Interaction card | `hud.html` (interaction card) + `magicdark.html` for barrows and ruins | settlement or place culture; dark | by place | 520 × 560 |
| S30 | Co-op, credits | `journey.html` panel style | `menu_gilt` | regal | 1040 × 760 |
| — | Skin set | `skins.html` | all | all | — |

If a parallel plate does not include a surface listed against it (for example the interaction card in `hud.html`), the build uses the nearest plate's materials and this doc's sizes, and the plate is extended later.

---

## 5. Build order and acceptance

### 5.1 Order

Each step ends with captures beside the plate at 1920×1080 and 2560×1080, per the handoff's before/after rule.

1. **Foundations** (no visible redesign yet): `UiMetrics` (CANVAS_H, SAFE, floors, text-size helper), `UiSafeFrame`, `UiModalStack` with the layer table, the control-walk script (§5.3) running against today's build to produce the baseline failure list.
2. **Materials and skins:** texture generator, 8 ground sources, 6 frame masks, ornaments, the new bake with size override, `hud_iron`, `forge_iron`, `menu_gilt`, `manuscript`, `style_group` in the 13 JSONs, `ui_skin_lint` rule for groups. Capture the 13 skins with `game/ui/tests/capture_ui_skin_board.gd` before and after.
3. **Gameplay HUD, caption pill, toasts, hint card** (S06, S07, S08, S20): rebuild on anchors (§3.3); delete the HUD status banner, the HUD's second toast bar, the HUD map modal and the chronicle and worldline modals from `valley_hud.gd`; add crosshair and lock-on marker hooks for the camera/combat track.
4. **Pause and shared Settings** (S04, S05).
5. **Windows shell:** turn `PlayerScreensHost` into a windowed host with max sizes per screen and one tab row; move S21 and S23 into Character tabs; move S22 out to the settlement path.
6. **Interaction card** (S26-S28) and the waystone change (prompt, no full-screen codex) — through the lead, since the scene files belong to the World and AI tracks.
7. **Dialogue panel in the valley** (S09) with a portrait cell and a vertical choice list; coordinate with the AI track for who calls it.
8. **Map consolidation** (S15, S18), **chronicle consolidation** (S16, S25), **codex** (S17) with a copy pass removing tracker ids and test counts from `world_codex_model.gd`.
9. **Main menu, New Journey, Load Journey** (S01-S03, S30); Realm Tools out of release.
10. **Scene-local copies** (S32): mount the shared HUD, pause, captions and interaction card in the hamlet, inn and dungeon scenes, or remove them from the launcher's player choices (lead decides).
11. **Dark-place pass** (S19): walk every surface with `dark_place = true` and with rot ground.

### 5.2 Acceptance lines (the UI gate)

Each line is checked by the control-walk script (§5.3), a capture, or an existing lint.

1. At 1280×720, 1920×1080, 2560×1080 and 3840×2160 (plus 1920×1200 as an extra), with each surface in §1.1 open in turn: no visible Control rect closer than 20 px to any window edge, except nodes tagged full-bleed (backdrops, scrims, the 3D title backdrop).
2. Same runs: no two visible sibling Controls under a non-container parent overlap by more than 1 px², and no two HUD clusters in §3.3 overlap.
3. Same runs: every visible Control and all its ancestors have `rotation == 0`.
4. With the bark `"merchant: Fine goods, fair weight."` pushed through `CaptionStrip.push_caption` at text size 1.0 and 1920×1080: the caption panel is one line and its height is ≤ 48 px.
5. No visible `Label` with autowrap on fails the bounded-width check (§5.3 check D) in any run; static check: no `autowrap_mode` assignment in the UI-owned files without either a `custom_minimum_size` on the same label or a bounded-ancestor comment that the reviewer can verify.
6. No panel larger than 90% of the canvas area is visible unless the surface is S01, S10 or S15.
7. Panel ground textures show no visible tiling: on a capture of each skin board panel (1920×1080), the normalised autocorrelation of the ground region's luminance has no peak above 0.35 at any offset of 32 px or more, and the ground's luminance RMS is between 1% and 4% of its mean (not flat, not loud).
8. `bash tools/ci/data_tools_ci.sh` passes, including `ui_skin_lint --strict` on all 13 skins.
9. Every body text colour pair still measures ≥ 4.5:1 (already in `ui_skin_lint`; the walk also samples rendered Label colours against their panel's ground meta).
10. Every surface capture sits beside its plate in `docs/visual-audit/ui/README.md`.
11. Opening and closing every surface in sequence leaves `UiModalStack` empty and 0 orphan nodes (`Performance.OBJECT_ORPHAN_NODE_COUNT` unchanged).
12. `grep -rn "Input.mouse_mode =" game/ui game/scenes/menu game/dialogue game/audio/caption_strip.gd game/scenes/valley/valley_hud.gd game/scenes/valley/valley_pause_menu.gd` returns nothing.
13. No player-visible string matches `JOB-\d+|G-\d{2}|UiSkin|C\+\+|telemetry|WCAG` (case-insensitive) in the codex model, notice board, station modals or menus (a grep over the files plus a runtime text scan of visible Labels in the walk).
14. All surfaces are reachable and usable with keyboard only and with a gamepad (focus moves, tabs cycle, back closes); captured as a short focus-walk log.

### 5.3 Control-walk check (sketch, not a file)

The script lives at `game/ui/tests/ui_control_walk.gd` when built. It runs windowed on Aaron's PC (it needs a real window size, so not headless), drives the real valley scene and opens each surface through the game's own actions.

```gdscript
# Sketch only. Runs from the valley scene after load.
const RESOLUTIONS := [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1080),
		Vector2i(3840, 2160), Vector2i(1920, 1200)]
const EDGE_PX := 20.0
const FULL_SCREEN_OK := [&"title", &"map", &"journal"]

var failures: Array[String] = []

func run(valley: Node) -> void:
	for res in RESOLUTIONS:
		DisplayServer.window_set_size(res)
		await _frames(3)
		for surface in _surface_openers(valley):        # [{id, open: Callable, close: Callable}]
			surface.open.call()
			await _frames(3)
			_walk(surface.id, res)
			surface.close.call()
			await _frames(2)
		_check_caption(valley, res)
	_report(failures)                                    # writes docs/visual-audit/ui/control_walk.md

func _walk(surface_id: StringName, res: Vector2i) -> void:
	var px_per_du := float(res.y) / 900.0
	var win := Rect2(Vector2.ZERO, Vector2(res))
	var hud_clusters: Array[Rect2] = []
	for ctrl in _visible_controls(get_tree().root):      # is_visible_in_tree, modulate.a > 0.01, size > 0
		var r := _to_px(ctrl.get_global_rect(), ctrl)    # canvas -> window px via get_global_transform_with_canvas()
		# A. edge margin
		if not ctrl.get_meta(&"ui_full_bleed", false) and _is_leaf_or_panel(ctrl):
			if r.position.x < EDGE_PX or r.position.y < EDGE_PX \
					or r.end.x > win.size.x - EDGE_PX or r.end.y > win.size.y - EDGE_PX:
				_fail(surface_id, res, ctrl, "within %d px of edge: %s" % [EDGE_PX, r])
		# B. rotation, self and ancestors
		if not _upright_chain(ctrl):
			_fail(surface_id, res, ctrl, "rotated")
		# C. sibling overlap under non-container parents
		var p := ctrl.get_parent()
		if p is Control and not (p is Container):
			for sib in p.get_children():
				if sib != ctrl and sib is Control and sib.is_visible_in_tree() \
						and not sib.get_meta(&"ui_overlay_ok", false):
					var inter := r.intersection(_to_px(sib.get_global_rect(), sib))
					if inter.get_area() > 1.0:
						_fail(surface_id, res, ctrl, "overlaps sibling " + sib.name)
		# D. bounded autowrap
		if ctrl is Label and ctrl.autowrap_mode != TextServer.AUTOWRAP_OFF and ctrl.text.length() >= 16:
			var lines := maxi(1, ctrl.get_line_count())
			if ctrl.size.x < 120.0 or float(ctrl.text.length()) / lines < 8.0:
				_fail(surface_id, res, ctrl, "unbounded autowrap (%d lines, %.0f du wide)" % [lines, ctrl.size.x])
		# E. clipping: a label shorter than its own minimum height, outside a ScrollContainer
		if ctrl is Label and not _inside_scroll(ctrl) and ctrl.get_minimum_size().y > ctrl.size.y + 1.0:
			_fail(surface_id, res, ctrl, "text clipped")
		# F. full-screen panels
		if (ctrl is PanelContainer or ctrl is Panel) and not ctrl.get_meta(&"ui_full_bleed", false):
			if r.get_area() > 0.9 * win.get_area() and not surface_id in FULL_SCREEN_OK:
				_fail(surface_id, res, ctrl, "full-screen panel")
		# G. font floor
		if ctrl is Label and ctrl.get_theme_font_size(&"font_size") < 11:
			_fail(surface_id, res, ctrl, "font below 11 du")
		# H. developer text
		if (ctrl is Label or ctrl is Button) and DEV_TEXT_RE.search(ctrl.text) != null:
			_fail(surface_id, res, ctrl, "developer text: " + ctrl.text.left(40))
		if ctrl.has_meta(&"ui_hud_cluster"):
			for other in hud_clusters:
				if other.intersects(r):
					_fail(surface_id, res, ctrl, "HUD cluster overlap")
			hud_clusters.append(r)

func _check_caption(valley: Node, res: Vector2i) -> void:
	if res != Vector2i(1920, 1080):
		return
	var strip: CaptionStrip = valley.caption_strip
	strip.clear_captions()
	strip.push_caption(&"bark_merchant", "Fine goods, fair weight.", &"barks", "merchant", false)
	await _frames(3)
	var r := strip.panel_rect()                          # canvas du
	var h_px := r.size.y * float(res.y) / 900.0
	var lbl: Label = strip.active_labels()[0]
	if lbl.get_line_count() != 1 or h_px > 48.0:
		failures.append("caption: %d lines, %.1f px tall" % [lbl.get_line_count(), h_px])
```

Notes: `_to_px` must use the Control's canvas transform (`get_global_transform_with_canvas()`) times the window's stretch transform, so rects under different CanvasLayers compare in one space. `_is_leaf_or_panel` skips pure layout containers that legitimately span the safe frame. `DEV_TEXT_RE` is `(?i)JOB-\d+|\bG-\d{2}\b|UiSkin|C\+\+|telemetry|WCAG`. `active_labels()` is a small accessor the caption strip gains.

Tiling check (acceptance 7) runs on PNGs, not in the walk: crop the panel's ground (inside the content margin), convert to luminance, subtract the mean, compute the normalised 2D autocorrelation via FFT, mask offsets under 32 px, and fail if the max is above 0.35; also fail if RMS / mean is under 1% or over 4%. A short Python script beside the planned `tools/visual_audit/capture_contact_sheet.gd` (the handoff plan's capture folder, not yet created) is the natural home.

### 5.4 Coordination with other tracks

- **Camera and combat:** owns `Input.mouse_mode` and the crosshair and lock-on policy; the UI draws crosshair, lock-on marker, target bar and boss bar from data it publishes per `player_slot` (target id, name, HP ratio, poise ratio, aim state, view mode). Ask for input actions `weapon_slot_1..4` and `lock_on` in `data/input/actions.json` so the weapon strip's key caps don't read stance actions.
- **AI:** one caption on screen and one line (§3.6) matches the AI gate; the AI track sets bark priority and speaker display names; the valley needs a DialoguePanel host for conversations.
- **World and AI (scene files):** S26-S28 and the waystone flow live in their files; the UI track supplies `InteractionCard` and the lead routes the call-site edits.
- **Gear:** none, except the inventory paper doll uses the new voxel kit renders.

---

## 6. Verify in live play

1. The flat-fill result of R0 on the 13 skins: confirm panels show no grain today, then confirm the new grounds show material with no tiling at 1080p and 4K.
2. Frame sharpness at 3840×2160 with the 2× sources and `set_size_override`; whether `StyleBoxTexture` margins honour the override.
3. The caption pill's real height with the bundled EB Garamond at 18 du (target 37 du / 44 px).
4. Where "menus at the wrong orientation" actually comes from: waypost back faces, `FIXED_Y` billboards seen from slopes, station modals, the waystone codex. Capture each at the angle a player meets it.
5. Whether a bark can draw over the inventory today (P9: caption layer 25 over screens layer 20, no suppression for `is_screens_open()`).
6. 21:9 at 2560×1080: `display.hud_frame = 16_9` versus `full`.
7. The pause menu's look over a bright noon scene and a dark interior with the 45% dim (legibility of the world behind and of the column).
8. Font rendering under `canvas_items` at 720p (fonts at 0.8 px per du: 11 du labels become 8.8 px; check Cinzel labels stay legible, or raise the label floor to 12 du).
9. HUD fade levels (compass 40%, vitals 35% when calm) in motion and in combat.
10. Keyboard and gamepad focus through every window, including the New Journey steps and settings sliders.
11. Text size 1.75 on every window: nothing clips, panels scroll.
12. The dark override on every surface in a barrow and at a rot site.

---

## 7. Decisions (settled by the UI track, December 2026)

Each line is the decision and its reason. The build follows these; where an earlier section says otherwise, this
section wins.

- **S32 scene-local HUDs:** the hamlet, inn and dungeon scenes keep their own scene HUDs for now; only the valley
  (the game a player gets from New Journey) is on the shared HUD and pause. Their files belong to other tracks.
- **Title wordmark:** "REALM". It is what the code and the save files say; "RealmGDX" is the repository's name.
- **Ultrawide default:** `16_9` HUD frame, centred. `ValleyHUD.set_hud_frame_mode("full")` moves the clusters to
  the canvas edges; windows always centre on the canvas.
- **Label floor:** 12 du, not 11. At 1280x720 a du is 0.8 px, so 11 du is 8.8 px and Cinzel's thin strokes break
  up; 12 du is 9.6 px and holds. Body floor 16 du, HUD numbers 13 du.
- **Stamina bar length:** fixed (214 du). The player's stats do not change maximum stamina in this build, so a
  growing bar would never grow.
- **Pause dim:** 50%. (To be re-checked against the noon and night captures; 45-60% was the allowed range.)
- **Calm HUD opacity:** vitals and weapon strip 0.75 when full and out of combat (0.35 and 0.45 were lost against bright ground, playtest of 12-23); the compass stays at full
  strength because it is a navigation tool. Earlier code and one test used 0.25, which made the bars unreadable
  on snow and noon sand.
- **Target bar and place name share one slot** under the compass; the target bar wins while a target is shown.
- **Action feedback line:** the HUD keeps one feedback line ("Journey saved", "You rest until dawn") at bottom
  centre above the caption. The live game calls it from about 23 places; the spec's inventory missed it.
- **Bottom-centre stack**, measured from the safe frame's bottom edge: interact prompt at 8 du, caption pill at
  64 du (37 du tall), feedback line at 116 du. They never overlap at text sizes up to 1.35.
- **Captions:** one at a time, on one line. Spoken dialogue beats a directed bark beats an ambient bark; a line
  that cannot have the pill waits up to 1.5 s and is then dropped. The earlier strip stacked three.
- **Caption speaker:** a role id is shown as a name ("merchant" becomes "Merchant"); the strip does this itself
  so no caller has to change.
- **HUD layer:** 10; hints 12, captions 14, dialogue 20, windows 30, pause 40, fades 50, developer 60
  (`game/ui/kit/ui_metrics.gd`).
- **Art resolution:** textures are drawn at 2 px per du, so they are 1:1.2 at 1080p and still above 1:1 at 1440p;
  at 4K they are magnified 1.2 times with mipmapped linear filtering.
- **No import files for UI art:** the PNGs are loaded directly on a source checkout, and through the resource
  loader in an exported build, the same way `UiSkin.load_font` loads fonts.
- **Interaction card (S26-S28 and the waystone):** one card, `game/ui/interaction_card.gd`, shown through
  `InteractionCardPresenter`. 520 du wide, as tall as its contents up to 700 du (section 3.7 said 560; a station
  with four facts, three choices and their hints is 670 du tall in the 1080p capture). Title on up to two lines.
- **Card material:** `forge_iron` for stations, road encounters, wilderness sites and the waystone. The `hud_iron`
  wash is see-through, so the contrast of body text on it depends on the sky behind; the plate does not.
- **Waystone:** the interact key opens its card; the codex opens only from the card's "Read more in the codex".
- **Card choices carry no number prefix** ("Execute Perfect Parry", not "1. Execute..."): the card has no number keys.
- **Notice board:** rebuilt on the kit (manuscript). Writs on the left, the writ being read on the right; the
  three-outcome ledger and the two-player slot readout are gone, and a settled writ says how it ended in one paragraph.
- **Accuse is always allowed once a writ is open,** and is drawn as the main button only at 50% certainty or more.
- **Long caption lines are shown in parts,** one line at a time, instead of being cut with an ellipsis. Above
  text size 1.25 a line may wrap to two lines as before.
- **A spoken caption always has a name:** from the caller, else from the cue ("bark_merchant" gives "Merchant"),
  else "A voice". Sound captions in brackets have none.
- **Region banner time of day** comes from the scene's atmosphere rig (the hour of the sky on screen); the
  Chronicle tick is the fallback only where a scene has no rig.
- **Pause in dark places:** the same arch, tarnished to cold iron (`menu_gilt/arch_dark`), chosen when the scene
  reports it is underground.
- **Words on a lit line** (hovered or focused text buttons, over the gilt glow) use the brightest ink on dark
  materials and the rubric red on the page; the accent gold on the glow measured 2.88-4.48:1.
- **World rules (Advanced):** rule names and descriptions are written for a player; the dotted keys show only
  with "Expert: show rule keys".
- **Worldline view** is a developer view: `debug_worldline`, live only with the developer-shortcut launch flag.
- **Codex chapter tabs carry no count when all ten share a row** ("III. Beasts", not "III. Beasts (20"): the count is
  in the tab's tooltip and the open chapter's count is in the progress line under the tabs.
- **Camera rows in Settings:** `camera.fov_deg` reads "First-Person Field of View" (55 to 110, the range of the pref
  row and of `PlayerController`), and the five rows the camera track added read "Third-Person Field of View",
  "Shoulder Offset", "Camera Distance", "Toggle Target Lock" and "Aim Assist". Metre values stepped under 1 m show
  decimals ("0.05 m", "4.0 m"). Sliders take their range from the schema; the window holds no clamp of its own.
- **Title backdrop draw calls are bounded by what is built:** 256-voxel chunks, two sun splits to 48 m, and only
  chunks within 72 m of the eye cast; the bound (surfaces + 2 x casting surfaces + 4) is kept at or under 350 by
  turning casters off, farthest first. Built today: 28 surfaces, bound 88.
- **12 du is the floor everywhere, including computed sizes:** the realm signpost, the season almanac and the
  language pill no longer go to 9-11 du. `ui/tests/test_ui_safe_zone.gd` scans every UI script for a smaller size.
