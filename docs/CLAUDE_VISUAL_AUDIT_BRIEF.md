# REALM: Living World (`RealmGDX`) — Claude Visual, UX & World-Scale Audit Brief

> **Audience:** Claude (acting as Lead Graphical, UX, Character/Gear & Living-World Design Auditor — via Claude Code, cloud session, or interactive chat).
> **Authority:** You have **full creative, graphical, UX, and architectural redesign liberty** across **every HUD & UI surface**, **the large-scale overworld outside confined preset POIs**, **character/armor/weapon/shield cohesion**, **3rd-person Skyrim/Souls controls & combat feel**, and **living world AI**. You are **not** constrained to patching around confined `48 m × 48 m` test boxes or preserving weak visual placeholders.
> **Baseline Status:** Phase R0 emergency UI triage has already stabilized the worst live-play breakage (`CaptionStrip` 750 px box explosion, `UiMaterials` quilted checkerboard grid, `ValleyHUD` left-edge clipping, `NoticeToastBar` 2-pass wrap trap, and `project.godot` `canvas_items` stretch). Everything below is ready for deep visual, art-direction, and gameplay-feel audit & overhaul.

---

## 1. Context & Brutally Honest Live-Play Audit Summary

Hands-on live testing of the exported Windows `Forward+` Vulkan release exposed visual, stylistic, and process failures that headless automated tests completely missed (`27/27` CI and `24/24` headless release smoke passed while glaring defects appeared immediately on screen):

1. **Systemic UI Explosion, Quilted Checkerboard Panels & Clipped HUD (Observed in Live Playtest Photos #1 & #2):**
   - **60%-of-Screen Bark Caption Box (`game/audio/caption_strip.gd:152-159, 331-354` prior to R0):** A single 5-word NPC bark (`"merchant: Fine goods, fair weight."`) expanded `CaptionPanel` to ~750 px tall across the center of the monitor. Root cause: Godot 4's 2-pass layout bug (`HBoxContainer` → `Label` with `AUTOWRAP_WORD_SMART` + `SIZE_EXPAND_FILL` and zero explicit `custom_minimum_size.x` before `_panel.reset_size()`), wrapping 1 character per line on pass 1 and locking the inflated height. The same latent hazard existed across `game/ui/notice_toast_bar.gd`, `game/scenes/valley/valley_hud.gd` (`_status_toast_panel`), and needs auditing across `CalendarSeasonHud`, `AtlasCompassOverlay`, `RealmTravelSignpost`, and all 10 `PlayerScreens`.
   - **Quilted Brown Sofa-Cushion Wallpaper (`game/ui/ui_materials.gd:191-192, 438-460` prior to R0):** `UiMaterials` synthesized a `96×96` center tile using `cell = 24, period = 4` low-frequency noise blobs added unattenuated onto `#120e0b` dark leather (a ~600% relative brightness swing!) and repeated it via `AXIS_STRETCH_MODE_TILE`, creating a loud repeating dark/light checkerboard across every `UiSkin` `PanelContainer` — betraying the calm, refined vellum/leather/slate art direction in `docs/ui-mockups/*.html`.
   - **Left-Edge Bottom-Left HUD Clipping & Unscaled Display (`game/scenes/valley/valley_hud.gd:996-1003`, `game/project.godot:10-14` prior to R0):** `"ARMING SWORD & HEATER SHIELD   CHILLED"` and `"1:SWORD  2:DANE AXE  3:BOW  4:STAFF"` clipped off the left edge of the monitor because `project.godot` lacked responsive `window/stretch/mode="canvas_items"` / `aspect="keep_height"` (note: Godot 4.8-beta5's `DisplayServerHeadless` reports `(0, 0)` and hits a `0/0 = NaN` engine bug under `aspect="expand"`, whereas `aspect="keep_height"` scales cleanly across `720p..4K`, expands horizontally across `21:9` ultrawides with zero letterboxing, and stays `NaN`-free in headless CI!) and `ValleyHUD` positioned raw nodes directly under a `CanvasLayer` without anchor locks, safe-zone clamping, or re-layout after text changes.
   - **Stiff / Disjointed Menus:** Several screens still feel like formal functional templates rather than one cohesive, inviting handcrafted fantasy RPG matching `docs/ui-mockups/*.html`.

2. **Smooth-vs-Blocky Character Frankenstein & "Asset-Pack" Weapon/Shield Clipping:**
   - **Clashing Smooth Armor Overlays (`game/rig/rig_parts.gd:605-710`):** `apply_visual_craft()` bolted smooth beveled `SurfaceTool` meshes (`Craft_PauldronR/L`, `Craft_Surcoat`, `Craft_Belt`, `Craft_CloakCollar/Drape`, `Craft_Greave`, `Craft_BootCap`, `Craft_HelmVisor`) directly onto `VillagerBuilder`'s blocky `13×26×8` Barony-proportioned voxel limbs (`docs/STYLE_RULES.md §1.3`), creating jarring style clashes and z-fighting/clipping.
   - **Mismatched Smooth Weapons & Clipping Off-Hand Shield (`game/combat/weapon_mesh_factory.gd`, `game/scenes/valley/living_valley.gd:2381-2408`):** Attaching smooth 600–1,130-triangle PBR weapons and curved Norman shields onto blocky voxel `weapon_r` / `weapon_l` sockets (`hand + (0, -1, 0)`) made equipment look ripped from an unrelated asset pack AND clipped straight through the player's forearm and torso.
   - **Non-Uniform Voxel Distortion (`game/scenes/valley/living_valley.gd:1241`):** Scaling the player rig non-uniformly (`player_actor.rig.scale = Vector3(1.26, 1.36, 1.26)`) stretched square voxels into vertical rectangles and broke bone/socket clearances.

3. **Loss of Realm's Whimsical Voxel Soul & Dull, Empty Outer Regions:**
   - **Wrong Pivot to Smooth Generic Heightfield Terrain (`game/scenes/valley/valley_landscape_builder.gd`, `game/world/foliage/organic_foliage_scatter.gd`, `game/shaders/terrain_splat_organic.gdshader`):** Pivoting `LivingValley` away from Realm's deliberate frame-first voxel craft (`CottageBuilder`, `RegionStructures`, `Masonry`, `Flora`, `HamletWorld`, `voxel.gdshader`) into a smooth heightfield with generic low-poly trees stripped away the warm, whimsical, handcrafted voxel charm that made the preset **Belorgard Hamlet** (`game/scenes/hamlet/hamlet_demo.tscn`) and **Sunken Flagon Inn** (`game/scenes/inn/inn_evening.tscn`) shine.
   - **Empty Outer World:** Outside Belorgard center, large expanses became bare flat-green lawns with sparse generic trees — lacking intentional RPG storytelling (cobbled roadside verges, dry-stone walls, hedgerows, travelling carts & wandering folk, streams & bridges, orchards, mills, wayside shrines, ruined watchtowers, hunter camps, charcoal clearings, and lived-in atmosphere).
   - **Process Root Cause (Headless Blind Merges):** Verifying visual, UI, rig, weapon, and world changes solely through headless GDScript tests allowed severe on-screen defects to ship without a single rendered frame being inspected.

---

## 2. Architectural Boundary: What to Keep vs. What You Have Full Liberty to Overhaul

Build directly on top of our hardened PC engineering foundation so design energy goes 100% into visual craft, cohesion, UX, world density, and gameplay feel:

| Layer | Disposition | Exact Scope |
| :--- | :--- | :--- |
| **Engineering & Systems Foundation** | **Keep & Leverage** | Compiled `template_release` C++ GDExtensions (`realm_voxel` + `chronicle`), single-pass Reverse-Z `ViewModel` (`game/rig/view_model.gd`), `GraphicsQuality` presets & `OmniLight3D` culling, `DataRoot` (`game/core/data_root.gd`), Format-3 `.rlmsav` saves with lossless `$i64` & CRC32 (`game/core/save_game.gd`), `CommandBus` / `PlayerSlots` (zero player singletons), `79`-action `InputMap` (`data/input/actions.json`, zero raw keys), `ClientPrefsStore` (`35` prefs), `SoundBank` (`146` studio cues + silenced 3 s synth loops), `WeaponLoadoutController`, `RangedArrowProjectile`, `ValleyCombatEncounters` plumbing, `27/27` data CI (`tools/ci/data_tools_ci.sh`), and `--export-release` Windows packager (`tools/release_pkg/`). |
| **Every HUD & UI Element (All 16 Surfaces)** | **Full Overhaul Liberty** | Main Menu, New Journey, Load Journey, Settings, Pause Menu, Minimal Gameplay HUD (compass, vitals, weapon strip/wheel, combat target bar, contextual prompts, location banners), Subtitles/Bark Captions (`CaptionStrip`), Notice Toasts & Arrival Digest (`NoticeToastBar`), Dialogue Panel, Journal, Inventory & Equipment, Character/Progression, Crafting, Market/Shop, World & Local Map, Chronicle Viewer, World Codex, Waypost Travel, Dark-Place Overrides, plus `UiMaterials`, `UiSkin`, and responsive display/safe-zone contracts. |
| **Large-Scale Overworld Outside Confined Preset POIs** | **Full Graphical Liberty** | Full-scale living RPG world beyond the `48 m × 48 m` hamlet/inn slices (`512 m × 512 m`+ seamless basin + `2 km` ringed vista) — deliberate logically-smoothed voxel terrain (zero single-cube `1/16 m` ground confetti!), rivers, waterfalls, stone/timber bridges, winding road networks, terraced farmland, deepwood forests, cliff crags, ruins, roadside storytelling vignettes every `45–75 m`, weather/daylight atmosphere, and biome transitions matching the whimsical handcrafted soul of Belorgard Hamlet & Sunken Flagon Inn. |
| **Character, Gear, Combat Feel & Lively AI** | **Full Cohesion Liberty** | 100% unified deliberate voxel characters, voxel-native armor/clothing layers, 12 matching deliberate voxel weapon archetypes + 3 voxel shields (retiring smooth `Craft_*` overlays and smooth asset-pack meshes; zero clipping; uniform voxel scale), Skyrim/Souls 3rd-person camera & controls + 1st-person (`V`) parity, combat feel/VFX/audio feedback, and lively scheduled villager, traveller, wildlife, and tactical combat AI. |

### Non-Negotiable Engineering Invariants (Apply to All 5 Packages)
- **Zero player singletons (`MULTIPLAYER_READY`):** Every HUD, camera, audio, loadout, and AI hook stays keyed by `player_slot: int` (no `/root/Player`, no global `local_player`).
- **Zero raw input keys:** All input flows through canonical `InputMap` actions in `data/input/actions.json` (verified by `tools/input_lint/input_lint.py --strict-raw`).
- **Deterministic simulation & synthesis:** Use `RealmRng` or integer hashes — zero raw `randf()`/`randi()` in gameplay, procedural UI, or audio paths.
- **Performance discipline:** Target `< 350` total draw calls and locked `60–120 FPS` at `1080p` via batched chunk/prop `MultiMeshInstance3D` instancing.
- **Accessibility & UI hygiene:** All text upright (`rotation == 0.0`), WCAG 2.1 body contrast `>= 4.5:1`, zero focus-stealing HUD overlays, `0` leaked orphan nodes on teardown.

---

## 3. The 5 Ready-to-Execute Audit Packages (Packages A–E)

Each package below audits existing code against **real live gameplay appearance, proportions, feel, and artistic cohesion** — never merely "does it pass headless assertions on paper?".

---

### Package A — Large-Scale Deliberate Voxel Overworld Beyond Preset POIs

- **Deliverable:** `docs/VOXEL_WORLD_OVERHAUL_SPEC.md`
- **Files to Inspect:**
  - Design docs: `docs/STYLE_RULES.md`, `docs/HAMLET.md`, `docs/COTTAGE_GRAMMAR.md`, `docs/BIOMES.md`, `docs/SCALE.md`, `docs/GAME_PLAN.md` (§2, §4.11, §8)
  - Beloved voxel craft baseline: `game/shaders/voxel.gdshader`, `game/world/voxel_palette.gd`, `game/world/cottage_builder.gd`, `game/world/region_builder.gd`, `game/world/region_structures.gd`, `game/world/flora.gd`, `game/world/masonry.gd`, `game/world/hamlet/hamlet_world.gd`, `game/world/hamlet/hamlet_realizer.gd`, `game/scenes/hamlet/hamlet_demo.gd`
  - Current Living Valley to audit & overhaul freely: `game/scenes/valley/valley_world.gd`, `game/scenes/valley/valley_landscape_builder.gd`, `game/world/foliage/organic_foliage_scatter.gd`, `game/shaders/terrain_splat_organic.gdshader`, `game/world/weather/atmosphere_rig.gd`
- **Acceptance Criteria:**
  - Unified deliberate voxel aesthetic across both village core and `512 m × 512 m`+ outer regions (zero clash between smooth heightfield/low-poly trees and voxel buildings/characters).
  - Logical macro-voxel terrain smoothing (`0.25 m–0.5 m` clean walkable terraces / gentle sculpted slopes + `1/16 m` deliberate architectural timber/masonry framing; **zero** random isolated `1/16 m` single-cube confetti clutter).
  - Clustered layered voxel foliage & trees batched via `MultiMeshInstance3D` within `< 350` total draw calls for locked `60–120 FPS`.
  - Dense intentional RPG storytelling every `45–75 m` outside Belorgard (cobbled roads, milestones, dry-stone farm walls, hedgerows, orchards, watermill & footbridge, wayside shrines, ruined watchtower, bandit camp, hunter lean-to, charcoal clearing, rocky barrow approach, and rich `2 km` ringed mountain vistas).
  - Upgraded `voxel.gdshader` + `AtmosphereRig` lighting guidelines for warm golden daylight, grounded crevice AO, crisp metallic glints, and clean horizon readability.
- **Ready-to-Paste Prompt for Claude:**
  > You have **full creative and graphical liberty** to audit, refine, or completely overhaul RealmGDX's large-scale overworld visuals outside the confined preset village/inn POIs, building on top of our PC engineering foundation (`template_release` DLLs, `GraphicsQuality`, `512 m × 512 m`+ world framework, `DataRoot`, saves, audio). Compare the beloved whimsical, lively voxel craft of our preset village (`game/world/hamlet/hamlet_world.gd`, `game/world/cottage_builder.gd`, `game/world/region_structures.gd`, `game/world/flora.gd`, `game/world/masonry.gd`, `game/shaders/voxel.gdshader`, `docs/STYLE_RULES.md`) against the current smooth-heightfield Living Valley (`game/scenes/valley/valley_landscape_builder.gd`, `game/scenes/valley/valley_world.gd`, `game/shaders/terrain_splat_organic.gdshader`, `game/world/foliage/organic_foliage_scatter.gd`). The smooth heightfield + low-poly trees look generic and empty outside town and clash with our voxel characters, while the original preset village was charming and lively (just slightly noisy with tiny `1/16 m` ground cubes). Design a flagship **Large-Scale Deliberate Voxel Overworld Spec** (`docs/VOXEL_WORLD_OVERHAUL_SPEC.md`) covering: (1) deliberate voxel terrain scale & logical smoothing (clean walkable terraced hills, sculpted cliff faces, smooth cobbled/dirt road corridors, stepped riverbanks & waterfalls — ZERO tiny single-cube confetti!), (2) lush clustered voxel foliage & layered voxel trees (`MultiMeshInstance3D` budgeted `< 350` draw calls total for locked 60–120 FPS), (3) upgrading `voxel.gdshader` + `AtmosphereRig` for rich golden sunlight, warm shadows, crisp distance clarity, and painterly biome mood across all horizons, and (4) a **Large-Scale Outer-Region RPG World Grammar** extending the preset village's handcrafted richness across the ENTIRE valley and beyond — dense roadside storytelling every `45–75 m` (dry-stone walls, hedgerows, milestones, orchards, mills, stone & timber bridges, wayside shrines, ruined watchtowers, hunter camps, charcoal clearings, rocky barrow caves, streams, and living biome vistas so nowhere ever feels like a dull empty test box).

---

### Package B — Unified Voxel Character, Armor, 12 Voxel Weapons & 3 Voxel Shields (Zero Clipping)

- **Deliverable:** `docs/VOXEL_GEAR_SPEC.md`
- **Files to Inspect:**
  - Design docs: `docs/STYLE_RULES.md` (§1.3 Barony proportions, §3.1 palette ramps), `docs/RIG.md`, `docs/COMBAT.md`
  - Character & rig pipeline: `game/world/villager_builder.gd`, `game/world/character_kit.gd`, `game/world/patron_builder.gd`, `game/rig/rig_parts.gd` (lines `605–720` smooth `Craft_*` overlays to retire), `game/rig/rig_animator.gd`, `game/rig/voxel_rig.gd`
  - Weapons, shields & equip wiring: `game/combat/weapon_kit.gd`, `game/combat/weapon_mesh_factory.gd`, `game/combat/weapon_loadout_controller.gd`, `game/scenes/valley/living_valley.gd` (`_spawn_local_player` line `1241` non-uniform scale `Vector3(1.26, 1.36, 1.26)`; `_apply_active_weapon_loadout_to_player` lines `2381–2435`)
  - Combat gear data: `data/combat/weapons.json`, `data/combat/shields.json`, `data/combat/gear_materials.json`, `data/combat/armour_pieces.json`
- **Acceptance Criteria:**
  - Zero smooth `Craft_*` `SurfaceTool` armor overlays and zero non-uniform rig scaling distortion; character body, clothing, and armor share one uniform voxel scale and `voxel.gdshader` surface language.
  - All **12 weapon archetypes** (`arming_sword`, `bastard_longsword`, `falchion`, `battle_axe`, `great_dane_axe`, `flanged_mace`, `lucerne_warhammer`, `ash_spear`, `halberd`, `rondel_dagger`, `recurve_bow`, `spell_staff`) and **3 off-hand shields** (`buckler`, `kite_shield`, `heater_shield`) specified as crisp, unmistakable, deliberate voxel crafts matching character proportions — zero "ripped from a smooth asset pack" look.
  - Exact bone-space socket offsets, grip pivots, forearm shield-strap mounts, and **provable zero-clipping clearance boxes** across idle, walk, sprint, block, parry, bow-draw, staff-cast, and 1H/2H swing poses.
- **Ready-to-Paste Prompt for Claude:**
  > Audit our player character, armor, weapons, and off-hand shields (`game/rig/rig_parts.gd`, `game/world/villager_builder.gd`, `game/combat/weapon_mesh_factory.gd`, `game/combat/weapon_kit.gd`, `game/rig/rig_animator.gd`, `game/scenes/valley/living_valley.gd`). Right now smooth beveled `Craft_*` armor meshes (`rig_parts.gd:605-710`) and smooth high-poly 600–1,130-triangle swords/shields (`weapon_mesh_factory.gd`) are bolted onto blocky `1/16 m` voxel bodies (which are also non-uniformly Y-stretched by `Vector3(1.26, 1.36, 1.26)` at `living_valley.gd:1241`), causing jarring smooth-vs-blocky clashes, asset-pack aesthetics, and severe shield/weapon clipping through limbs and torso. Redesign the entire character & equipment visual pipeline (`docs/VOXEL_GEAR_SPEC.md`): (1) remove smooth `Craft_*` meshes and non-uniform rig stretching; define cohesive **voxel-native armor & clothing layers** (pauldrons, cloaks, helms, surcoats, belts, boots) authored cleanly in `VoxelVolume` using `VoxelPalette` ramps with uniform scale aligned to `STYLE_RULES.md §1.2–§1.3`, (2) specify **12 deliberate voxel weapon archetypes + 3 deliberate voxel shields** crafted strictly in matching voxel proportions (crisp stepped silhouettes, metallic/brass/wood/glow voxel surfaces via `voxel.gdshader`, zero smooth asset-pack meshes), (3) specify exact bone-space `weapon_r` / `weapon_l` / `shield_l` socket transforms, grip pivots, and forearm shield-strap alignment for idle, walk, sprint, block, parry, bow-draw, and 2H carries with **provable zero-clipping clearance boxes** we can assert automatically and inspect visually in a 360° turnaround.

---

### Package C — Complete Overhaul & Audit of EVERY HUD & UI Element (All 16 Surfaces)

- **Deliverables:** `docs/UI_GODOT_AUDIT_SPEC.md` + new/updated HTML concept plates in `docs/ui-mockups/` (especially gameplay HUD, floating caption bar, pause menu, and title screen)
- **Files to Inspect:**
  - Design docs & concept art: `docs/UI_STYLE.md`, `docs/UI_SCREENS.md`, and all 10 existing plates in `docs/ui-mockups/` (`index.html`, `mainmenu.html`, `dialogue.html`, `inventory.html`, `journal.html`, `market.html`, `chronicle.html`, `settlement.html`, `magicdark.html`, `skins.html`)
  - Shared UI skin & HUD infrastructure: `game/ui/ui_materials.gd`, `game/ui/ui_skin.gd`, `game/audio/caption_strip.gd`, `game/ui/notice_toast_bar.gd`, `game/ui/screens/onboarding_overlay.gd`, `game/ui/calendar_hud.gd`, `game/ui/hud/calendar_season_hud.gd`, `game/ui/hud/atlas_compass_overlay.gd`, `game/ui/world_hud_orchestrator.gd`, `game/ui/realm_travel_signpost.gd`, `game/project.godot`
  - Player screens & scene UIs: `game/ui/screens/player_screens_host.gd`, `journal_screen.gd`, `inventory_screen.gd`, `map_screen.gd`, `market_screen.gd`, `crafting_screen.gd`, `chronicle_viewer_screen.gd`, `game/ui/codex/world_codex_screen.gd`, `game/scenes/menu/main_menu.gd`, `game/scenes/valley/valley_hud.gd`, `game/scenes/valley/valley_pause_menu.gd`, `game/dialogue/ui/dialogue_panel.gd`
- **Acceptance Criteria:**
  - All 16 player-facing UI & HUD surfaces audited end-to-end: Main Menu, New Journey, Load Journey, Settings, Pause Menu, Minimal Gameplay HUD (compass, vitals, weapon strip/wheel, combat target banner, contextual prompts, location banners), Captions/Subtitles (`CaptionStrip`), Notice Toasts & Arrival Digest, Dialogue Panel, Journal, Inventory & Equipment, Character/Progression, Crafting, Market/Shop, World & Local Map, Chronicle Viewer, World Codex, Waypost Travel, and Dark-Place Overrides.
  - `UiMaterials` & `UiSkin` deliver refined, gallery-clean vellum/leather/plaster/plank/slate/weave/stone/ledger textures faithful to `docs/ui-mockups/*.html` with **zero** repeating checkerboard artifacts across all 13 skins.
  - Universal responsive Godot 4 layout & safe-zone contract across `1280×720`, `1600×900`, `1920×1080`, `2560×1080` ultrawide, and `3840×2160` (`canvas_items` + `keep_height` — avoiding Godot 4.8-beta5's headless `0/0 = NaN` bug in `aspect="expand"` — anchor-locked `MarginContainer`s / safe-zone margins, zero `HBoxContainer` + unbounded `AUTOWRAP_WORD_SMART` + `reset_size()` hazards anywhere).
  - Menus and HUD feel inspiring, warm, handcrafted, and effortlessly navigable — zero formal form-wizard stiffness or leftover test-harness chrome.
- **Ready-to-Paste Prompt for Claude:**
  > You have **full creative and graphical liberty** to audit, refine, or completely overhaul **EVERY HUD and UI element** across RealmGDX (all 16 surfaces: Main Menu, New Journey, Load Journey, Settings, Pause Menu, Minimal Gameplay HUD [compass, vitals, weapon bar/wheel, combat target bar, contextual prompts, district banners], Subtitles/Bark Captions [`CaptionStrip`], Notice Toasts & Arrival Digest [`NoticeToastBar`], Dialogue Panel, Journal, Inventory & Equipment, Character/Progression, Crafting, Market/Shop, World & Local Map, Chronicle Viewer, World Codex, Waypost Travel, Dark-Place Overrides, plus `UiMaterials`, `UiSkin`, and `project.godot` display scaling). Live playtest photos exposed critical failures (emergency-triaged in Phase R0, now ready for holistic redesign): (a) a single bark caption (`CaptionStrip`) previously exploded into a 60%-of-screen dark-brown square due to Godot 4 `HBox`+`AUTOWRAP_WORD_SMART`+`reset_size()`, (b) `UiMaterials` rendered a loud repeating dark-brown quilted checkerboard cushion (`96×96` 4-cell blobs + `AXIS_STRETCH_MODE_TILE`) that looked nothing like your approved HTML mockups, (c) bottom-left `ValleyHUD` vitals & weapon strip clipped off the left viewport edge, and (d) menus felt stiff, formal, and visually disjointed instead of one cohesive, inspiring RPG. Deliver a unified **Complete HUD & UI Overhaul Spec + Concept Mockups** (`docs/UI_GODOT_AUDIT_SPEC.md` + new/updated HTML concept plates in `docs/ui-mockups/` for the gameplay HUD, floating caption bar, pause menu, and title screen) covering: (1) elevating `UiMaterials` & `UiSkin` so vellum/leather/plank/slate/stone achieve true handmade elegance with zero checkerboard tiling across all 13 skins, (2) a universal responsive Godot 4 layout & safe-zone contract (`canvas_items` stretch, anchor-locked `MarginContainer`s, zero unbounded-`AUTOWRAP`+`reset_size()` traps anywhere in all 16 surfaces), and (3) bespoke visual/UX polish for every single screen so nothing feels like a formal template or test harness.

---

### Package D — Combat Feel, Controls & Skyrim/Souls 3rd-Person Camera Cohesion

- **Deliverable:** `docs/COMBAT_CONTROLS_AUDIT_SPEC.md`
- **Files to Inspect:**
  - Design docs: `docs/COMBAT.md`, `docs/INPUT.md`, `docs/RIG.md`
  - Player locomotion, camera & animation: `game/actors/player/player_controller.gd`, `game/actors/player/rig_actor.gd`, `game/rig/rig_animator.gd`, `game/rig/view_model.gd`
  - Combat weapons, projectiles, VFX & integration: `game/combat/weapon_loadout_controller.gd`, `game/combat/action_fsm.gd`, `game/combat/hit_sweeper.gd`, `game/combat/vitals.gd`, `game/combat/vfx/weapon_trail_vfx.gd`, `game/combat/ranged_arrow_projectile.gd`, `game/scenes/valley/living_valley.gd`
- **Acceptance Criteria:**
  - Default 3rd-person over-the-shoulder framing feels natural and grounded (clear sightline past the hero, smooth spring collision, zero camera jitter, bulletproof `MOUSE_MODE_CAPTURED` lifecycle across every modal/pause/dialogue transition, clean 1st-person `V` parity).
  - Readable aiming reticle / soft-lock ergonomics for bows (`recurve_bow`) and staves (`spell_staff`) in both 3rd-person and 1st-person.
  - Distinct weight, timing, reach, stamina/poise rhythm, dodge i-frames, shield raise & parry feedback across 1H blade+shield, 2H heavy axe/warhammer, polearm spear/halberd, dagger, bow, and spell staff.
  - Stylized, crisp voxel-cohesive combat VFX (clean swing arcs, parry sparks, hit-stop / recoil cues) paired with crisp `SoundBank` audio timing — zero cluttered particle spam.
- **Ready-to-Paste Prompt for Claude:**
  > Audit RealmGDX's combat feel, controls, and default 3rd-person camera (`game/actors/player/player_controller.gd`, `game/actors/player/rig_actor.gd`, `game/rig/rig_animator.gd`, `game/rig/view_model.gd`, `game/combat/weapon_loadout_controller.gd`, `game/combat/action_fsm.gd`, `game/combat/vfx/weapon_trail_vfx.gd`, `game/combat/ranged_arrow_projectile.gd`, `game/scenes/valley/living_valley.gd`). Ensure every control and mechanic doesn't just pass headless unit assertions "on paper", but feels genuinely great in a live 3rd-person Skyrim/Souls-inspired voxel action RPG: (1) audit default 3rd-person over-the-shoulder framing, mouse-capture lifecycle across all modals, target soft-lock / reticle aiming for bows & spells, and 1st-person toggle (`V`) parity, (2) audit swing arcs, hitboxes, stamina/poise pacing, dodge i-frames, shield raise/parry timing, and distinct feel between 1H blade+shield, 2H heavy axe/warhammer, polearm spear/halberd, dagger, bow, and spell staff, (3) audit voxel-matching combat VFX (stylized crisp arc flashes & sparks, zero cluttered particles) and crisp audio feedback. Deliver `docs/COMBAT_CONTROLS_AUDIT_SPEC.md` with concrete parameter tables, pose/timing curves, and prioritized code changes.

---

### Package E — Lively Villager, Traveller, Companion & Enemy AI

- **Deliverable:** `docs/AI_BEHAVIOR_AUDIT_SPEC.md`
- **Files to Inspect:**
  - Design docs: `docs/VILLAGERS.md`, `docs/HAMLET.md`, `docs/NAV.md`, `docs/DIALOGUE.md`, `docs/OPENING.md`
  - Beloved lively preset NPC baseline: `game/world/hamlet/hamlet_npc_actor.gd`, `game/world/hamlet/hamlet_schedule.gd`, `game/world/hamlet/hamlet_residents.gd`, `game/scenes/inn/inn_npc.gd`
  - Current Living Valley AI & encounters to audit & elevate: `game/scenes/valley/valley_combat_encounters.gd`, `game/scenes/valley/valley_world.gd`, `game/scenes/valley/living_valley.gd`
- **Acceptance Criteria:**
  - Belorgard villagers regain and surpass the charm of `HamletNpcActor` / `InnNpc`: authentic daily work/hearth/market schedules (smith hammering, innkeeper tending taproom, market traders haggling, farmers tending crops, town watch patrolling), seated bench behavior, organic make-way & greeting head-turns, and restrained spatial barks (never spamming giant caption overlays).
  - Outer roads feel genuinely inhabited: travelling merchant carts / pack mules, pilgrims & hunters walking between landmarks, roadside campfires, and organic wildlife (grazing deer & birds reacting smoothly to footsteps and sprinting).
  - Fair, readable tactical combat AI for Bandits (skirmisher, heavy cleaver, archer) and Wolves (pack circling, howl/lunge telegraphs, leash/retreat sanity) with clear wind-up animations and fair recovery windows.
- **Ready-to-Paste Prompt for Claude:**
  > Audit our live NPC & enemy AI across `game/world/hamlet/hamlet_npc_actor.gd`, `game/world/hamlet/hamlet_schedule.gd`, `game/scenes/inn/inn_npc.gd`, `game/scenes/valley/valley_world.gd`, `game/scenes/valley/valley_combat_encounters.gd`, and `game/scenes/valley/living_valley.gd`. The preset Hamlet & Inn felt charming and alive because residents walked daily schedules, sat at benches, reacted to the player, and carried real Chronicle identities — whereas Living Valley feels static and hollow outside spawn. Produce a unified **Lively World & Combat AI Spec** (`docs/AI_BEHAVIOR_AUDIT_SPEC.md`) covering: (1) daily village life routines (smith hammering at forge, innkeeper tending taproom, market traders haggling, farmers tending fields, town watch patrolling roads, natural make-way & greeting head-turns, non-spammy spatial barks), (2) lively outer-road activity (travelling merchant carts with pack mules, pilgrims/hunters walking between landmarks, roadside campfires), and (3) readable, fair tactical combat AI for Bandits (skirmisher, heavy cleaver, archer), Wolves (pack circling & lunge telegraph), and Wildlife (grazing deer/birds that react organically to footsteps & sprints).

---

## 4. Mandatory PC Live-Render Verification Protocol (Zero Blind Merges!)

> **Hard Engineering Rule:** Going forward, **no UI, rig, weapon, shader, lighting, or world change may ever be merged or packaged on headless tests alone.** Every visual milestone must pass automated headless regression **AND** complete a **12-Shot Live `Forward+` Vulkan Visual Audit Contact Sheet** inspected directly by eyes/image review before merge:

| Shot # | Scene / Camera Angle | Mandatory Visual Sign-Off Criteria |
| :---: | :--- | :--- |
| **01** | **Main Menu Title Screen** | Live calm voxel diorama backdrop, clean typography & margins, `<= 5` primary buttons, zero test/dev clutter, zero checkerboard wallpaper. |
| **02** | **Pause Menu & Settings Screen** | Calm translucent proportions, legible contrast across all 4 Settings tabs, fits `720p` through `1080p`/`2560×1080` cleanly. |
| **03** | **In-World HUD + Live NPC Bark Caption** | `"merchant: Fine goods, fair weight."` renders as a sleek compact 1-line bottom-center subtitle pill (`<= 48 px` tall); bottom-left vitals & 4 weapon slots have `0 px` edge clipping; top compass & prompts sit inside safe zones. |
| **04** | **Player 360° Front / Back / Side Turnaround** | Unified deliberate voxel character & voxel-native armor, uniform voxel scale, zero smooth `Craft_*` clash, grounded feet on road/earth. |
| **05** | **1H Sword + Shield Idle & Active Block** | Matching deliberate voxel craft, crisp forearm shield-strap alignment, **zero** shield/weapon clipping through arm or torso. |
| **06** | **2H Dane Axe / Warhammer / Spear / Bow / Staff Poses** | All archetypes share one unified voxel scale & material grammar; clean two-hand grips, crisp silhouettes, bow draw & staff cast alignment verified. |
| **07** | **Belorgard Village Square (3rd-Person OTS)** | Whimsical, warm, lively voxel hamlet soul; scheduled villagers walking/sitting/working; natural sightline; zero glowing kiosk poles or floating billboard spam. |
| **08** | **Cottage & Sunken Flagon Architecture Close-Up** | Frame-first timber/plaster/thatch/stone voxel craft, crisp rooflines & warm windows, **zero** `1/16 m` single-cube confetti clutter. |
| **09** | **Outer Highroad, Stone Bridge & Watermill** | Dense roadside RPG storytelling every `45–75 m` (dry-stone walls, hedgerows, milestones, bridge, travelling cart/folk) — zero bare flat-green lawns. |
| **10** | **Outer Deepwood, Wayside Shrine & Ruined Watchtower** | Layered clustered voxel forest canopies, stepped cliffs & trails, lived-in atmosphere, crisp golden daylight & clean distance haze. |
| **11** | **Live Combat Encounter (Bandit / Wolf)** | Readable enemy telegraph wind-up, crisp voxel-cohesive swing arc & block/parry sparks, clean transient target health banner, fair camera framing. |
| **12** | **Ultrawide (`2560×1080`) & `1080p` Safe-Zone + Perf Check** | Every HUD cluster strictly inside safe margins (`>= 20 px`), `draw_calls <= 350`, steady `60–120 FPS` while orbiting and moving. |

---

## 5. Recommended Execution Order

1. **Now (Complete in Phase R0):** Emergency UI triage merged (`CaptionStrip`, `UiMaterials`, `ValleyHUD`, `NoticeToastBar`, `project.godot`) + this brief committed to `docs/CLAUDE_VISUAL_AUDIT_BRIEF.md`.
2. **Phase R1 (Claude Audits — Packages A–E):** Execute Packages A, B, C, D, and E (in parallel or priority order: **C → B → A → D → E**), reviewing each spec and HTML concept plate with Aaron before PC implementation.
3. **Phase R2 (PC Implementation — Package B):** Unified deliberate voxel character, voxel armor, 12 voxel weapons, 3 voxel shields, and zero-clipping sockets.
4. **Phase R3 (PC Implementation — Package A):** Large-scale deliberate, logically-smoothed voxel overworld, upgraded `voxel.gdshader`, clustered `MultiMesh` voxel foliage, and dense outer RPG regions.
5. **Phase R4 (PC Implementation — Package C):** Full concept-art-faithful overhaul across all 16 UI & HUD surfaces.
6. **Phase R5 (PC Implementation — Packages D & E):** Refined Skyrim/Souls 3rd-person controls, combat feel/VFX, and lively villager/traveller/enemy AI.
7. **Mandatory Gate:** 12-Shot Live `Forward+` Vulkan Visual Audit → Windows `--export-release` packaging & `7/7` exported-EXE smoke sign-off.
