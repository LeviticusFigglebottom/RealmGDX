# RealmGDX: what "a fully complete vertical slice in its production build" means, and what is missing

Read-only planning pass, 2026-12-15, on `claude/overhaul-integration` (HEAD `528b684`, 90 commits ahead of `main` `6fac1e0`).
Paths are relative to `C:\Users\Aaron\Documents\GitHub\RealmGDX`. No repo file was edited and Godot was not run;
the only tool run was the static part of `tools/overhaul_checks/run_checks.py`, with output in the scratchpad.

Sources: every doc named in the brief; the seven `docs/visual-audit/*/README.md`; the code of the live flow
(launcher → title → New Journey or Continue → valley → realm travel). The code reading came from three read-only
audit agents, and I re-checked the key claims myself (clock, dialogue panel, Opening, crime, release DLLs).

---

## (a) The definition, in the repo's own words

**No doc uses the phrase "vertical slice".** `grep -ri "vertical slice"` over `*.md` finds nothing. The owner's
phrase maps onto three layers that the docs do define. Each layer is binding.

### A1. The production build: what ships and how it is built
- **Platform and target:** a Windows x86_64 standalone, Forward+ (Vulkan), exported from `game/` with preset
  "Windows Desktop". Sources: `docs/RELEASE_BUILD.md:1-3`, `:79-99`; `game/export_presets.cfg` `[preset.0]`.
- **Build steps:**
  1. `verify_release_readiness.py --strict` (`RELEASE_BUILD.md:30-52`).
  2. The headless smoke suite, run twice with a bit-identical digest (`:59-67`).
  3. `build_windows_release.ps1 -SmokeTest -Zip` (`:89-99`).
  4. The exported-EXE smoke, 7 checks, 0 fatal errors (`:135-154`, `:177-187`).
  5. A pure release export with `-Mode release -StrictReleaseDll` (`:133`).
- **Entry point:** `run/main_scene = res://scenes/launcher.tscn`, which goes to the unified MainMenu (`RELEASE_BUILD.md:9`).
- **The mandatory last gate of the overhaul** (`docs/CLAUDE_VISUAL_AUDIT_BRIEF.md:171`): "12-Shot Live Forward+ Vulkan
  Visual Audit → Windows `--export-release` packaging & 7/7 exported-EXE smoke sign-off."
- **Hard rule** (`BRIEF:144`): "no UI, rig, weapon, shader, lighting, or world change may ever be merged or packaged
  on headless tests alone."

### A2. The content of the slice
- **Release content matrix:** the "4/4 linked playable realms" in `RELEASE_BUILD.md:214-231`:
  - Living Valley (`:228`);
  - Belorgard Hamlet (`:229`);
  - Sunken Flagon Inn (`:230`);
  - Sunken Vault Dungeon (`:231`).
- **Unified shell** (`:217-222`):
  - New Game wizard (themes, 6 presets, validated rules, causal map);
  - Continue and Load;
  - the 10-screen hub;
  - settings and remappable input;
  - audio, codex and photo mode.
- **The premise proof the slice has to carry** is GAME_PLAN M4, "The Living Valley / The Village Remembers"
  (`docs/GAME_PLAN.md:754-763`). The plan calls it "the real proof" (`:754`) and says "This milestone judges the
  whole premise" (`:763`). Its requirements:
  - a 2 × 2 km world with 3–5 hamlets, one generated dungeon and roads (`:755`);
  - player surfaces (`:757`): schedules, rest and rented rooms, swimming, fines, day labour, local map and journal,
    saves, one market with shops, sfx and bark voices, `wet_cold` needs;
  - Chronicle with notables, 8 goods, price boards, and caravans you can meet, escort or raid (`:758`);
  - jump in at year N (`:759`);
  - Situations feeding 6 quest kinds, one of which goes moot with a visible clock (`:760`);
  - a Chronicle book in the inn, and save/load with deltas (`:761`);
  - **the proof itself** (`:762`): do one deed (kill the bandit captain, deliver grain, or burn the granary) and,
    within 1–3 sessions, see the consequence in prices, dialogue, the map and the voxels.
- **Pillar P1** (`GAME_PLAN.md:17-18`): "Every milestone demo shows at least one such chain from end to end": a
  physical act becomes a deed, which changes the world.
- **Inherited M2 gates** (`GAME_PLAN.md:726-740`):
  - topic dialogue with 6 NPCs, barks;
  - Flame, Tide and Storm on MatterSim with cause attribution;
  - the crime chain: crime → witness → rumour → guard;
  - "one deed changes what an NPC says the next day".
- **The first 10 minutes** (`docs/OPENING.md:5-11`, `:46-59`): within ten minutes the player meets someone loud,
  hears about trouble, sees something dark, is tied to someone by their past, and does one thing the town talks
  about tomorrow. The scene-half gate is at `OPENING.md:76-86`.
- **New Game flow** (`GAME_PLAN.md:613-625`, M6 `:776-779`): theme, then preset, then customise with a forecast,
  then generate, then immerse or watch, then character background. "You are written into the world's actor graph."
- **Camera** (owner decision 2, `GAME_PLAN.md:917`): first and third person.
- **Tone** (decision 3, `:918`): whimsical visuals with dark places.
- **Death** (decision 5, `:920`): no permadeath by default; defeat becomes a situation.

### A3. The quality bars
- **The 12-shot live contact sheet:** the criteria for each shot are in `BRIEF:146-159`. The baseline result is in
  `docs/visual-audit/BASELINE.md:55-70`, captured with `game/tools/visual_audit/capture_contact_sheet.gd`.
- **Engineering invariants** (`BRIEF:42-47`):
  - no player singletons;
  - no raw keys;
  - no raw RNG;
  - **≤ 350 draw calls and 60–120 FPS at 1080p**;
  - text contrast ≥ 4.5:1;
  - 0 orphan nodes.
- **The six automated overhaul checks** (`tools/overhaul_checks/README.md`): rig_scale, gear_clearance,
  ground_confetti, road_vignettes, perf_budget, ui_layout.
- **World gates W1–W13** (`docs/VOXEL_WORLD_OVERHAUL_SPEC.md:778-797`) and the screenshot lines (`:799-812`).
  Wave 2 is the 512 m basin (`:754-763`).
- **Overhaul package acceptance criteria** (`BRIEF:57-138`):
  - A: world;
  - B: gear;
  - C: all 16 UI surfaces;
  - D: combat and camera;
  - E: AI.
- **Ship-quality items in scope** (M14, `GAME_PLAN.md:817-818`): adaptive music, accessibility, gamepad, credits
  screen, photo mode, min-spec sign-off.
- **Explicitly out of the release:**
  - human translations, storefront and signing, WAN multiplayer (`docs/GAPS.md:513-518`, `docs/BACKLOG.md:136-141`);
  - co-op play (decision 10, `GAME_PLAN.md:925`).

**Working definition used in this plan:** an exported release EXE, built with release DLLs, that passes the 7/7
smoke and the 12-shot live sheet. In it, a player goes launcher → title → New Journey with a preset and background →
the Living Valley. There they get the OPENING first 10 minutes, can talk, fight, cast, commit and witness a deed,
take and resolve a quest, trade, and reach the inn, the hamlet and a dungeon that holds monsters. Within 1–3 sessions
they see the consequence of a deed in prices, dialogue, the map and the voxels. All of it runs within budget, and
Continue restores it.

---

## (b) Requirement status

Status means what a player can reach through the live flow. Showcase scripts, tests, the dev console and hidden
nodes count as **partial** at best. The GAPS and BACKLOG "CLOSED" ledgers (`GAPS.md:5`, `:49-89`; `BACKLOG.md:3`)
come from headless suites. `BASELINE.md:55` found 0 of 12 shots passing on the same code, so those ledgers are not
used as evidence here.

### Build and platform

| # | Requirement (source) | Status | Evidence |
|---|---|---|---|
| R1 | Export preset Win x86_64, filters (RELEASE_BUILD:44-45) | Done | `game/export_presets.cfg` preset.0, exclude `tests/*`, `tools/*` |
| R2 | Release-template GDExtension DLLs (RELEASE_BUILD:133; GAPS:515 says "remaining") | **Done; the docs are stale** | `game/bin/{chronicle,realm_voxel}.windows.template_release.x86_64.dll` committed in `91ebd51` (12-13). No change under `gdx/`, `chronicle/src` or `game/bin` since, so they are current. Godot 4.8.beta5 export templates are installed under `%APPDATA%\Godot\export_templates\4.8.beta5` |
| R3 | Staged package and zip, 7/7 EXE smoke (RELEASE_BUILD:158-187) | **Stale** | `dist/windows` and the zip date from 2026-12-13 23:24. That is before the overhaul and from the baseline code (BASELINE 0/12). They must be rebuilt from the merged head |
| R4 | Smoke covers the real flow (BRIEF:11 "headless tests completely missed") | Partial | The EXE smoke boots `--scene X` directly (`test_exported_exe_smoke.ps1:381-391`). It never goes title → New Journey → valley, and never checks for runtime error spam |
| R5 | Overhaul merged to main; OVERHAUL_REPORT; one 12-shot after-sheet (memory/BRIEF §5) | Missing | Integration is 90 commits ahead of main. `docs/visual-audit/OVERHAUL_REPORT.md` is absent. The after/ shots are spread over 7 track folders and several commits (track READMEs) |

### Title, New Journey and the valley

| # | Requirement (source) | Status | Evidence |
|---|---|---|---|
| R6 | Title: live voxel diorama, ≤ 5 buttons, no dev items (BRIEF:148) | Partial | UI and polish recaptured shot 01 (title backdrop 91 draw calls, `ui/README:129-130`, `polish/README:69`). "Realm Tools" is still in the menu, hidden only by `visible=false` (`main_menu.gd:1624-1632`), with no debug-build gate. The dev console is on in live play (`world_hud_orchestrator.gd:79`) |
| R7 | New Game flow §5.1 and M6 | **Partial** | The wizard UI is live (`main_menu.gd:1925-2306`). The valley reads only seed, preset, overrides and theme (`living_valley.gd:162-187`, `:359-372`). It **ignores** the chosen settlement (always `settlements[0]`, `valley_session.gd:407-409`), the background, the adopted person and `chronicle_sets`. It regenerates a 2-year Chronicle (`living_valley.gd:45`) instead of using the wizard's world. Realm travel drops seed and preset, so returning to the valley boots seed 1 / old_empire (`realm_travel_signpost.gd:1045-1049`, `launcher.gd:833-835`) |
| R8 | Backgrounds and the OPENING tie (OPENING §2-4) | **Missing in the valley** | `Opening.apply` is called only in `scenes/inn/inn_bubble.gd:277`. The inn passes the *preset* id as a background id (`launcher.gd:1067-1069`), so the background falls back to "nobody". The wizard's background reaches no scene |
| R9 | Game time: 1 day ≈ 30 min feeds the sim (GAME_PLAN:221-228) | **Partial** | The sky clock runs (`atmosphere_rig.gd:100`, `:179`; `test_day_clock` 22/22). The Chronicle tick does **not** advance with it. It moves only on deeds, sleep and travel (`valley_session.gd:428`, `:699`), so prices and rumours never move while you play. A new journey still starts at hour 0 (BASELINE:26-29); the docs no longer discuss the start hour |

### Living Valley

| # | Requirement (source) | Status | Evidence |
|---|---|---|---|
| R10 | Valley voxel world look, roads 45–75 m (BRIEF Pkg A; WORLD_SPEC W1-W12) | Mostly done | `world/README:33-36`: confetti 0, roads 0/6 fail with a 52.4 m max gap, 51/51 landmarks. Still open: the square costs 673 draw calls (the waypost alone is 395), the highroad 1% low is 57.6 with a 119.5 ms frame, cold load is 36.4 s against 30 s, LIFE-04 is 11/12, one segfault (exit 139), and "the hamlet is still denser and warmer than Belorgard" (`:38-41`, `:76-82`). The static `road_vignettes` check still FAILs because it does not count runtime props; it needs the PC probe |
| R11 | 2 × 2 km, 3–5 hamlets, 1 generated dungeon, roads (GAME_PLAN:755) | Partial / unknown | One town (Belorgard) plus landmarks is evidenced. The basin is 512 m (WORLD_SPEC:754). There is a generated "Hollowbone Barrow" (`valley_world.gd:843-848`). I found no evidence of 3–5 walkable hamlets |
| R12 | Residents with schedules (G-24, BRIEF Pkg E) | Done in the valley | `ai/README:34-38`: schedules 76/76, 5-min soak with 0 errors, market stall keepers |

### Talk, combat and magic

| # | Requirement (source) | Status | Evidence |
|---|---|---|---|
| R13 | Topic dialogue and DialoguePanel (M2:732; UI spec S09 `UI_GODOT_AUDIT_SPEC.md:121`) | **Missing in valley and hamlet** | DialoguePanel exists only in the inn (`inn_evening.gd:1295`, `:2645`). The orchestrator has only a hook (`world_hud_orchestrator.gd:1237`). Valley residents have no talk path, and E falls through to "buy 1 grain" (`living_valley.gd:2149-2155`) |
| R14 | Melee combat feel (BRIEF Pkg D; M2:730) | Mostly done in the valley | Families, block, parry and stance (`living_valley.gd:2677-2908`). Camera, feel and polish READMEs pass framing and clearance. Still open: lens inside drawn meshes in 526 of 66,937 frames (`camera/README:63`); `test_rig` and `test_swing_contact` each 6 fails (`feel/README:93-97`); enemy blows not routed through `receive_hit` (`camera/README:115`, contradicted by `ai/README:19`); sparks hang 0.3 s (`polish/README:95`). The freed-arrow spam is fixed (`valley_combat_encounters.gd:2522`, `test_freed_arrow_regression`) |
| R15 | Flame, Tide and Storm on MatterSim with attribution (M2:731; P1) | **Missing in the valley** | The valley's G fires a generic "arcane" bolt (`living_valley.gd:2287-2290`). Its MatterSim is used only for deed arson (`valley_world.gd:797-815`). Real elemental magic is in the inn only (`inn_evening.gd:2703`, `inn_bubble.gd:191`) |

### Deeds, quests and the living sim

| # | Requirement (source) | Status | Evidence |
|---|---|---|---|
| R16 | Crime → witness → rumour → guard; deed changes next-day talk (M2:734-739; OPENING:58-59) | **Inn only; valley deeds are dev-only** | `CrimeWitness` is used only in `scenes/inn/inn_bubble.gd`. Valley deeds need `--dev-shortcuts` or the console (`living_valley.gd:2293-2298`, `:1115`). Killing bandits records no deed (`:3105-3119`) |
| R17 | Situations → quests, accept, resolve by predicate, moot with a visible clock (M4:760; M5:766-767) | **Partial / mostly missing** | `QuestDirector.sync` runs (`valley_session.gd:559`). `accept_quest_via_bus` (`:501`) has no live caller, so the journal stays empty. M5BeatEngine and SituationDensityDirector have no live users. Hamlet and inn quests are stubs (`hamlet_demo.gd:734`, `inn_evening.gd:1459`) |
| R18 | The M4 proof: deed → consequence in prices, dialogue, map and voxels within 1–3 sessions (GAME_PLAN:762) | **Missing as a player path** | It needs R9, R13, R16 and R17. Each piece exists only in the inn, behind the dev console, or headless |
| R19 | Chronicle book, Worldline, news on arrival (M4:761; GAME_PLAN:215-217) | Partial | The Chronicle tab is bound to the live Chronicle (`player_screens_host.gd:392`), and there is an arrival digest on travel. ValleyHUD's ChronicleBook has no caller, and Worldline is dev-only (`living_valley.gd:2262`) |

### Economy, items and saves

| # | Requirement (source) | Status | Evidence |
|---|---|---|---|
| R20 | Market with shops, price boards, caravans to meet, escort or raid (M4:757-758) | **Partial** | Prices come from Chronicle (`valley_session.gd:564-583`). The Market tab is bound with `ledger = null` (`living_valley.gd:1142`), so buy and sell are disabled and coin shows 0 while the player has 120 cp. The caravan card is hidden (`show_legacy_kiosk_props=false`, `:56`, `:416`, `:2091`). Road carts cannot be interacted with |
| R21 | Inventory, equipment, loot, crafting, skills from use (M5, M7; GAME_PLAN:425-462) | **Mostly missing in the valley** | Only the 4-slot weapon loadout and bandit drops are live (`living_valley.gd:2077-2082`). Inventory and Crafting get a null ledger (`player_screens_host.gd:388`, `:391`). Character, Companions and Council say "not bound" (`character_screen.gd:296`). The hamlet and inn do bind a real ItemLedger (`hamlet_demo.gd:751-765`, `inn_evening.gd:1473-1492`) |
| R22 | Activity stations, wilderness sites, road encounters (RELEASE_BUILD:228) | **Hidden** | `living_valley.gd:408-424`, `:2091`: not interactable. RELEASE_BUILD §7 still advertises them |
| R23 | Saves: save, Continue, autosave (M4:757, `:761`) | Partial | It works (`living_valley.gd:2168-2224`, `launcher.gd:624-671`). It does not save player position (respawn at `spawn_road`, `:1219`), the weapon loadout or the item ledger. Autosave leaves out road and wilderness state (`:2174-2178`) |

### Other scenes and UI

| # | Requirement (source) | Status | Evidence |
|---|---|---|---|
| R24 | Sunken Flagon interior reachable from the valley (BASELINE:44; GAME_PLAN:756 "tavern with rooms") | **Missing** | `ai/README:82`: "the tavern evening is outdoors (no interior)". The inn is reached only by F7 realm travel |
| R25 | Dungeon with monsters (M4:755; M5:769) | **Missing** | Combat does not tick inside the dungeon (`living_valley.gd:2972`). MonsterAI and MonsterRigBuilder have no live users. `dungeon.gd` has no HUD and does not use ProceduralDungeonHost |
| R26 | Hamlet, inn and dungeon scenes within budget (BRIEF:46; RELEASE_BUILD:197-200 claims GOLD_60FPS) | **Fail** | BASELINE:116-118: hamlet 5 FPS and 9,438 draw calls; inn 37.8 FPS 1% low and 2,503 draw calls; dungeon 2,376 draw calls. No track touched them (track READMEs) |
| R27 | All 16 UI surfaces (BRIEF Pkg C) | Mostly done | Settings is now one window with 5 tabs (`ui/README:27`). `ui_layout` has 0 findings over 2,392 rects (`polish/README:55`). Still open: HUD and UI-open draw calls 426–591, with the HUD alone at 465 (`polish/README:84`); empty Character, Companions, Council and Crime pages (`:93`); G24, G29, G30, SR-07 and SR-36 fail (`ui/README:307`, `:315`); the dialogue panel is unaddressed |
| R28 | Gear and character cohesion (BRIEF Pkg B) | Done for the hero; NPCs open | gear_clearance 0 pairs, rig_scale PASS (`gear/README:30-38`; the static check here agrees: rig_scale PASS). Still open: NPCs and inn patrons wear no GearLayers kit (`gear/README:96`, `:105`; `feel/README:101`); the bow is held, not drawn (`gear/README:102`) |
| R29 | Camera: 1P/3P parity, mouse capture (decision 2; BRIEF Pkg D) | Mostly done | See the camera and polish READMEs. Open: the lens-in-mesh sweep and trunk collision (`ai/README:86`) |
| R30 | Credits screen (M14) | Done | Parsed and typeset from CREDITS.md (`main_menu.gd:1052-1059`, `:2877-2997`). The baseline "raw markdown" finding is fixed |

---

## (c) Workstreams, in the order the player meets them

Each workstream is sized for one agent. Every gate is either a rendered frame from `capture_contact_sheet.gd` /
`route_perf.gd` through `launcher.tscn`, or a headless test. Following the BRIEF:144 rule, a workstream that changes
what is on screen needs both.

### WS1. Journey continuity: title → New Journey → valley → travel and back
- **Scope:**
  - The valley consumes the wizard's settlement, background, adopted person and Chronicle (or replays the same
    `create_world` and epoch), instead of `settlements[0]` and a fresh 2-year run.
  - Realm travel carries seed, preset, overrides and background both ways.
  - Gate "Realm Tools" and the dev console (`allow_dev_console`) behind `OS.is_debug_build()` or a feature tag.
  - Choose a start hour (see question Q4).
- **Files:**
  - `scenes/valley/living_valley.gd:162-187`, `:359-372`;
  - `scenes/valley/valley_session.gd:388-409`;
  - `scenes/menu/main_menu.gd:880-901`, `:1624-1632`;
  - `ui/realm_travel_signpost.gd:1045-1049`;
  - `scenes/launcher.gd:777-835`, `:1067-1069`;
  - `ui/world_hud_orchestrator.gd:79`.
- **Gates:**
  - Headless test: two wizard runs with different preset, settlement and background give different valley spawn
    settlement ids and different `Opening` ties.
  - Headless test: valley → F7 inn → F7 valley keeps the same seed and Chronicle hash.
  - The release export has no Realm Tools node and no console on `` ` ``.
  - Frames: shot 01, plus the first frame after New Journey at the chosen start hour.

### WS2. The first 10 minutes and the Sunken Flagon interior from the valley
- **Scope:**
  - Belorgard's tavern door enters the Sunken Flagon interior, through the inn scene as an interior transition with
    shared session state (see Q3).
  - `Opening.apply` runs for the player in the valley/inn session with the wizard's background.
  - The OPENING director's arrival mode works in the real flow.
- **Files:**
  - `people/opening.gd`;
  - `scenes/inn/inn_bubble.gd:277`;
  - `scenes/inn/inn_evening.gd`;
  - `scenes/valley/living_valley.gd` (door interact);
  - `world/hamlet` or the valley town builder for the door anchor;
  - `launcher.gd:1067`.
- **Gates:** the OPENING scene half (`OPENING.md:76-86`) run from New Journey rather than `--scene inn`:
  1. 30 s capture with ≥ 2 quirk barks;
  2. 2 min capture with the gallows visible;
  3. a MatterSim prop within 100 m;
  4. scripted talk to the tie partner, Harl, the purse, next evening Mags, then Rusk;
  5. two runs give the same state hash.

  The sim half (`test_opening.gd`, `test_next_day.gd`, `test_crime_chain.gd`) stays green.

### WS3. Talk in the valley and the hamlet
- **Scope:**
  - Mount `DialoguePanel` through the orchestrator's `connect_dialogue_panel` in the valley and the hamlet.
  - Valley and hamlet residents get an interact → topic dialogue (`DialogueService` and `TextGrammar`, as in
    `inn_bubble.gd`).
  - Barks use real names.
  - Remove the silent "E buys grain" fallback.
  - Build UI spec S09: portrait cell, vertical choice list.
- **Files:**
  - `dialogue/ui/dialogue_panel.gd`;
  - `ui/world_hud_orchestrator.gd:1237`;
  - `ai/valley_residents.gd`;
  - `scenes/valley/living_valley.gd:2149-2155`;
  - `scenes/hamlet/hamlet_demo.gd:989-1004`.
- **Gates:**
  - Frame: a valley resident conversation at 1080p and 2560×1080, passing the S09 measures and `ui_layout` runtime
    with 0 findings.
  - Headless: two residents' first lines differ by quirk (M2 "tell apart in 30 s").
  - Headless: E with nothing in reach does nothing.

### WS4. A living clock: the sim advances while you play
- **Scope:**
  - AtmosphereRig's day rollover (or each N game-minutes) advances Chronicle by the matching ticks, on a worker if
    needed.
  - Calendar, weather, prices and rumours refresh from it.
  - The arrival digest uses it.
  - ValleyHUD's ChronicleBook gets a live keybinding, and Worldline becomes a player surface instead of dev-only.
- **Files:**
  - `world/weather/atmosphere_rig.gd:100`, `:179`;
  - `scenes/valley/valley_session.gd:428`, `:699`;
  - `scenes/valley/living_valley.gd:1359-1363`, `:2262`;
  - `ui/chronicle_book.gd`, `ui/worldline_view.gd`.
- **Gates:**
  - Headless: 2 in-game days of walking (fixed delta) advance the Chronicle tick by 2 days.
  - Headless: a price on the board changes.
  - Headless: determinism is unchanged (same seed and same tick give the same hash).
  - Frame-time gate: no frame over 33 ms on the day rollover in `route_perf`.

### WS5. Deeds, crime and quests in the valley: the M4 proof
- **Scope:**
  - Valley kills, theft, arson and grain delivery become deeds via `CrimeWitness` and `submit_deed` (port the inn's
    path), feeding rumours, guards and DeedJudge.
  - A quest giver (dialogue `request.hook`) and the notice board can accept a quest from live UI.
  - Predicate resolution and moot, with a visible clock (proclamation, notice or map).
  - Wire M5BeatEngine and SituationDensityDirector into `valley_session`.
- **Files:**
  - `people/crime_witness.gd`, `people/deed_judge.gd`;
  - `scenes/valley/living_valley.gd:2293-2298`, `:3105-3119`;
  - `scenes/valley/valley_session.gd:501`, `:559`;
  - `quests/*`;
  - `ui/world_hud_orchestrator.gd:4247`.
- **Gates:**
  - Headless "M4 proof" test through the live session API: kill the bandit captain, burn the granary, or deliver
    grain. Then, after N simulated days, the price, a second-hand dialogue line with a named source, a map marker
    and a building condition (voxel) all differ from a control run with the same seed.
  - Frames: journal with an accepted quest; a moot proclamation; the granary before and after.

### WS6. Magic on MatterSim in the valley
- **Scope:**
  - Replace the valley's generic bolt with the inn's Flame, Tide and Storm compiled to MatterSim effect ops, with
    a cause slot and deed attribution.
  - NPC firefighting response (decision 8).
  - Cell caps and focus radius, per MAGIC.
- **Files:**
  - `scenes/valley/living_valley.gd:2287-2290`;
  - `scenes/valley/valley_world.gd:797-815`;
  - `matter/*`;
  - `inn_evening.gd:2703` and `inn_bubble.gd:191` as the reference.
- **Gates:**
  - Headless: "soak then shock" with no special case, and a burned door opening a route (M2 gates `GAME_PLAN:737-738`).
  - Headless: a spell fire on a building emits a deed with the player as cause.
  - Frames: the fire spreading, and the bucket response.
  - `perf_budget` holds during a cast.

### WS7. Economy, items and progression bound in the valley
- **Scope:**
  - Bind the per-slot ItemLedger, CraftingData and ProgressionWorld into the valley hub (as the hamlet and inn already
    do), so Inventory, Crafting, Market buy/sell, Character, Companions and Council show real data.
  - Skills gain from use.
  - Loot rolls through LootRoller.
  - Caravans become meetable, escortable and raidable Parties on the road (AI traffic carts gain interaction).
  - Decide and act on the hidden stations, wilderness sites and road encounters (Q5).
  - Save player position, loadout and ledger.
- **Files:**
  - `scenes/valley/living_valley.gd:56`, `:408-424`, `:1046-1093`, `:1142`, `:1219`, `:2091`, `:2168-2224`;
  - `ui/screens/player_screens_host.gd:387-392`;
  - `crafting/*`, `progression/*`;
  - `scenes/valley/valley_session.gd`.
- **Gates:**
  - Headless: buy, then sell, changes the coin shown in the Market tab and in surfaces identically.
  - Headless: save → quit → Continue restores position, loadout, ledger and quest log byte-exact.
  - Frames: every hub page non-empty on a fresh journey (shot x10 set); a caravan encounter.

### WS8. A dungeon worth entering
- **Scope:**
  - Combat ticks inside the dungeon, and the generated Hollowbone Barrow gets an occupant faction from the M5
    bestiary (MonsterAI, MonsterRigBuilder, at least 3 species including one that exploits MatterSim), plus loot.
  - Give the Sunken Vault scene the shared HUD and orchestrator.
- **Files:**
  - `scenes/valley/living_valley.gd:1280`, `:2972`;
  - `monsters/*`;
  - `world/dungeons/*`;
  - `scenes/dungeon/dungeon.gd`.
- **Gates:**
  - Headless: reachability lint (M5 exit) and monster spawn count > 0.
  - Frames: shot-11-style combat in the dungeon.
  - Dungeon draw calls ≤ 350 (WS9).

### WS9. Performance and the look of the hamlet, inn and dungeon scenes, and the valley's remaining budget
- **Scope:**
  - Hamlet at 5 FPS and 9,438 draw calls; inn 2,503 draw calls; dungeon 2,376 draw calls (BASELINE:116-118).
    Section merging, MultiMesh, the shadow-cascade setup (BASELINE:140-145), and the hamlet's 16,215 confetti voxels.
  - Valley: the waypost at 395 draw calls, HUD 465, square 673, highroad 119.5 ms hitch, cold load 36.4 s against
    30 s, and the segfault.
- **Files:**
  - `scenes/hamlet/*`, `scenes/inn/*`, `scenes/dungeon/*`, `world/hamlet/*`;
  - `ui/realm_travel_waypost_3d.gd`;
  - the HUD in `scenes/valley/valley_hud.gd` and the orchestrator;
  - `world/` streaming.
- **Gates:** `perf_budget` PASS from `tests/overhaul_checks/perf_probe.gd` for scene ∈ {valley square, highroad,
  deepwood, combat, hamlet, inn, dungeon}: ≤ 350 draw calls and ≥ 60 FPS 1% low at 1080p High, with the shot
  07, 08 and x77 frames unchanged in look. Cold load ≤ 30 s. 0 crashes in a 10-minute soak.

### WS10. Overhaul leftovers that show on screen
- **Scope:**
  - Camera lens inside drawn meshes in 526 frames; trunk colliders.
  - The `test_rig`, `test_swing_contact` and `test_village` failures.
  - The `receive_hit` routing conflict.
  - Bow draw pose; bandit wind-up across the face; telegraph ring that reads as a disc; hanging sparks.
  - NPC and patron GearLayers kits.
  - Plaque under the region banner.
  - G24, G29, G30, SR-07, SR-36, the `OVERHAUL_PROBE_DIR` leak, LIFE-04.
- **Files:** per the track READMEs (citations in R14, R27, R28).
- **Gates:**
  - Core CI and `data_tools_ci` fully green.
  - `run_probes.sh` with `--strict --require-probes`: all 6 checks PASS.
  - Shots 04–06 and 11 pass by eye.

### WS11. Production build and the docs telling the truth
- **Scope:**
  - Merge integration → main.
  - Take one 12-shot after-sheet at one commit.
  - Write `docs/visual-audit/OVERHAUL_REPORT.md`.
  - Extend `test_exported_exe_smoke.ps1` with a flow probe (title → New Journey → valley → save → Continue) and an
    error-count gate.
  - Build with `build_windows_release.ps1 -Mode release -StrictReleaseDll -SmokeTest -Zip`.
  - Rewrite `HOW_TO_PLAY.txt`.
  - Correct the stale claims in RELEASE_BUILD §5-7, GAPS §2 and §7, and BACKLOG: release DLLs exist; hidden
    features; GOLD_60FPS against the measured 5 FPS.
- **Files:**
  - `tools/release_pkg/*`;
  - `docs/RELEASE_BUILD.md`, `docs/GAPS.md`, `docs/BACKLOG.md`;
  - `docs/visual-audit/`.
- **Gates:**
  - 12/12 shots pass by eye on one commit.
  - 6/6 overhaul checks PASS.
  - The exported EXE built with release DLLs passes 7/7 plus the flow probe.
  - `verify_release_readiness.py --strict` passes.

**Suggested order and parallelism:**
- WS1 → WS2 → WS3 are the spine and touch overlapping files (launcher, valley, inn), so run them in sequence or with
  a file lock.
- WS4 and WS6 can run alongside WS3.
- WS5 depends on WS3 and WS4.
- WS7, WS8 and WS9 are independent of the spine and can start now.
- WS10 can start now.
- WS11 comes last.

---

## (d) Contradictions and open questions, with recommended answers

| # | Contradiction | Recommendation |
|---|---|---|
| Q1 | GAPS:5 and BACKLOG:3 say every M2–M14 gap is "CLOSED" and verified. BASELINE:55 found 0/12 shots, and this audit finds dialogue, crime, magic, the Opening, quests, inventory and crafting not reachable from the valley | Treat the closure ledgers as "a headless suite exists", not "a player can do it". Judge the slice by the live flow and frames (BRIEF:144). WS11 rewrites the ledgers |
| Q2 | RELEASE_BUILD:197-200 certifies the hamlet at 138 FPS GOLD_60FPS; BASELINE:116 measured 5 FPS and 9,438 draw calls windowed | The windowed BASELINE numbers are authoritative. Retire or redo the wave7 perf certification with the windowed perf probe (WS9) |
| Q3 | GAME_PLAN M4 is **one** valley world containing a tavern with rooms, hamlets and a dungeon (`:755-756`); RELEASE_BUILD §7 ships **four separate realms** linked by an F7 signpost. The valley tavern is a shell (BASELINE:44, `ai/README:82`) | Make the valley the spine. The inn and dungeon scenes become interiors entered through doors and portals with shared session state, with the F7 waypost kept as fast travel. The hamlet scene stays as a "second settlement" destination until 3–5 valley hamlets exist. This keeps the existing realms and honours M4 |
| Q4 | GAME_PLAN:221 has 1 day ≈ 30 min driving the sim, and OPENING:52 has an arrival "at dusk, 1–3 days before a holiday". The game starts at hour 0 (BASELINE:26-29), and the sim tick does not follow the sky clock (R9) | Start a new journey at dusk (18:00) on the OPENING start date (`start_bias`), and couple Chronicle ticks to the sky clock (WS4) |
| Q5 | RELEASE_BUILD:228 advertises 18 valley landmarks, stations, road encounters and wilderness sites as playable. The overhaul hid them (`show_legacy_kiosk_props=false`, `living_valley.gd:56`, `:408-424`) to kill "kiosk poles" (BRIEF:154) | Keep their mechanics but re-host them on grounded voxel props: the smithy at the forge, the caravan as a real AI cart, the shrine vignette. No floating kiosks. Remove the RELEASE_BUILD claims until that is done |
| Q6 | RELEASE_BUILD:133 and GAPS:515 say the release DLLs are "not yet built"; `game/bin` has them, current with the source (R2). The BRIEF:37 "keep" layer assumes they exist | Ship with `-Mode release -StrictReleaseDll`. Fix the docs |
| Q7 | RELEASE_BUILD §3 says 122 actions and 40 prefs (`:19`, `:146`); §5 and §7 and the BRIEF say 79 and 35 | Use whatever `--check-boot` prints on the merged head, and update every doc from that one number |
| Q8 | UI spec S01 (`UI_GODOT_AUDIT_SPEC.md:97`) wants Realm Tools removed from release builds behind a debug flag; it is hidden by `visible=false` only, and the dev console is on in live play | Gate both on `OS.is_debug_build()` (WS1). Release players must not reach deeds or time skips through the console |
| Q9 | BRIEF shot 10 asks for the shrine and watchtower in one frame; BASELINE:33 says that frame does not exist; WORLD_SPEC:812 moves shot 10 to the south switchback (Wave 2) | Use the WORLD_SPEC:812 camera as the canonical shot 10 |
| Q10 | AI README:19 says enemy blows go through `receive_hit` and valley bandits wear the outlaw kit; Camera :115 and Feel :98 say not | Settle it with a test on the merged head (WS10). The later branch (AI round two, merged last in `528b684`) is likely right, but verify |
| Q11 | GAME_PLAN M4 says 2 × 2 km with 3–5 hamlets; the overhaul's world spec scopes a 512 m basin, with "beyond 512 m not scheduled" (WORLD_SPEC:765) | For this slice accept the 512 m basin plus the existing linked scenes as the "valley". Record the 2 km / 3–5 hamlets as the next milestone, so it is not claimed done. **This is an owner call**: flag it in the report |
| Q12 | The owner's "vertical slice" has no doc definition | Adopt the working definition at the end of (a) and write it into a new short section of `docs/RELEASE_BUILD.md` as part of WS11, so later agents gate against one definition |

## (e) Lead decisions (2026-12-15, owner delegated open calls to the lead)
Q1–Q10 and Q12: adopted as recommended above. Q11: the 512 m basin plus linked scenes is this slice's valley; 2 km /
3–5 hamlets is the next milestone and is flagged to the owner in the report, never claimed done.
Q3 in practice: the valley is the spine; the Sunken Flagon (inn scene) is entered through the Belorgard tavern door;
the dungeon through its portal; F7 waypost stays as fast travel; the hamlet stays a second-settlement destination.
Q4: a new journey starts at 18:00 on the OPENING start date; Chronicle ticks follow the sky clock.
