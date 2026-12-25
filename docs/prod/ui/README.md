# P4 `ui`: menus, HUD layout, controls help (branch `claude/prod-ui`)

The owner's playtest at about 2000x840 (2.4:1) showed the HUD in layers: the onboarding card and the F1 help on
top of each other, a help list that named keys that did nothing ("H cast touch"), a tiny spell pill, a story card
in the bottom-right corner, captions in the top-left, a caption pill showing a fragment ("96%).]"), 3D barks piled
on each other, and an inn pause menu in an older style with developer labels. This lane fixes those findings and
gives the HUD a single layout authority.

## Round two (2026-12-16 evening, Phase A lane `ui`)

What a player notices, title to first fight:

| finding | fix |
|---|---|
| The valley's spell bar (ws6b) hung at fixed offsets over the F1 help at 21:9, in its own flat style | `ValleySpellHud` places itself with `HudLayout.place(self, HudLayout.SPELL, ...)` and is drawn as the inn's bar: the `hud_iron` wash, Flame / Tide / Storm with the chosen one in gilt behind a diamond, and under them the two cast keys as iron key caps ("G Bolt", "Caps Lock Touch") read from the slot's bindings (pad buttons with a pad), at the HUD text scale. The spell slot grew to 84 du (y 636..720) and the help to 322 du, so the bar stays whole up to text x1.35. test_hud_layout L10. |
| Prompts wrote their key ("[E] Mount Bramble", "Close [Esc]", "[E] Approach", "Press [E] to equip") | Every player-facing prompt names the key bound now: `UiKeyCap.marker_cap` (the HUD's prompt cap turns an "[E]" or "[@action]" marker into the action's key), `action_text`, `prompt_line`. Mounts, stations, notice posts, road and wilderness billboards, hamlet, dungeon prompts, the activity cards' close buttons, the loot toast and the codex's field notes. |
| Lead input decision | `call_horse` defaults to H (pad Touchpad kept). `debug_toggle_hints` is the chord Ctrl+F1, live only in a debug build started with `--dev-shortcuts`. Chords are a schema feature now: token `"KEY_CTRL+KEY_F1"`, `InputBinder.key_token_to_event` / `event_to_token`, `input_lint` E06, `UiKeyCap` ("Ctrl+F1"). The valley checks the chord before `toggle_help`, whose F1 would also match. 127 actions. |
| A refused swing or dodge had only the groove flash | `ValleyHUD.refuse_stamina()` also shades the screen's edges for 0.55 s (warm umber, peak 55%); none under reduced motion. |
| Inventory provenance read "q=161" | Said in words: "fine work", "plain work", "in fine harmony". The stored record keeps its numbers. |
| Lead capture: the character page titled "Player Slot 0", the maker's tag "By Slot_0" | `PlayerWords` (game/ui/kit/player_words.gd): the hero's name from the journey (creator or background), else "Traveller". The simulations' handles stay as data. |
| Lead capture: Chronicle "SITUATION: Threat moot in Draidor", "[Cleared] The threat to Draidor is ended" | `ChronicleFormat.prose`: "The threat in Draidor comes to nothing", "A threat troubles Draidor", "The feud in Draidor grows more bitter"; why lines without the state tag; list rows without the tag prefix. |
| Lead capture: council headings and tabs washed out on parchment (measured on the capture: headings 2.5-2.9:1, the chosen tab's ivory 3.6:1) | The four m7 pages (character, companions, council, crime) take the hub page material's theme as the other pages do (`Page.resolve_theme`), not the culture skin's pale inks. |
| Lead capture: the faded weapon name unreadable over paving | The name fades out with the strip's calm and comes back at full strength in a fight or for 2.5 s after a weapon change: legible or gone. |
| Lead capture: "Work at the Smithy" mid-square | The `smithy_yard` anchor is a point 4 m south of the green's centre with no smithy near (the forge is at (22, 16)). The prompt and the act now use the forge (`ValleyWorld.smithy_pos`, reach 6.5 m). The "Inspect Market Board" prompt had no act behind it (WS3) and is gone. |

| My walk, 1920x1080: the orientation card ("The Road In") 594 du wide, its two choices squeezed beside the hint | The choices ("Show me the valley", "I know these roads") have their own right-aligned row; the card keeps to its 460 du column. The ONBOARDING slot is y 384, h 332 (the story card's slot shrank to 160, a heading and two lines). test_hud_layout L3 lays the card out with the longest body, hint and choices at three canvases. |
| My walk: the character page's line under the title read "Maud fenwick · 0 perks" (the hub lower-cased the badge) | The page says what is earned: "No perks earned yet", "3 perks earned". The name is the title. |
| My walk: "Chilled" under the vitals at a third of its ink when the strip is calm | The condition word holds full strength while it lasts (the strip around it still fades). |
| Culture-skinned pages (council, crime, market) | `Page.culture_page_theme` holds each skin's text inks against its own page ground and the recessed wells (5.2:1; section headings 6:1 and at least 15 du), so a skin chosen for its window stays readable on the page. |
| My walk: no staff in a blade-and-shield hero's hands, so no spell bar in the frames; Ser Aldric asleep at dusk | The journey tool lends a staff for its spell-bar shot and takes the spar at noon (both logged in its journey_log). |

Round-two frames (`docs/prod/ui/frames/`, 256 colours, real game, `game/tools/visual_audit/prod_ui_journey.gd`: title,
wizard, creator, Begin, valley, hub, smithy, staff, Ser Aldric's spar at 1920x1080, 2560x1080 and 1600x900; every
HUD frame's HudLayout audit: 0 overlaps, 0 outside, 24 of 24):

| frame | shows |
|---|---|
| before_07_lead_square_smithy_prompt_1920x1080 | the lead's capture of integration 3dd7b6eb: "Work at the Smithy" mid-square, the ghost weapon name over the paving |
| after_13_green_no_smithy_prompt_1920x1080 | the same view of the square: no smithy prompt, no weapon name when calm (a bark from Wendel Marsh instead) |
| after_14_smithy_prompt_at_forge_1920x1080 | the prompt at the forge, "[E] Work at the Smithy" |
| after_10_orientation_card_2560x1080 | the orientation card whole in its column, its two choices on their own row |
| after_11_help_1600x900 | F1 help beside the card, Caps Lock for touch-cast, bound keys only |
| after_12_character_name_1600x900 | "Maud Fenwick", "No perks earned yet" (lead: "Player Slot 0") |
| after_12_chronicle_prose_1920x1080 | "The threat in Galormar comes to nothing", why lines without tags (lead: "SITUATION: Threat moot in Draidor") |
| after_12_council_inks_1920x1080 | the culture page's headings at 15 du in a held ink (lead: washed out) |
| after_12_inventory_provenance_1920x1080 | "Forged: Crafted iron (arming sword, fine work)" and the maker's name |
| after_15_spell_bar_1920x1080 | the valley spell bar in its slot: Flame in gilt, G Bolt, Caps Lock Touch |
| after_17_first_spar_2560x1080 | Ser Aldric locked (name, health, "Locked"), his bark, the vitals and "Chilled" |

Decisions (my own, per the brief): the spell slot takes 24 du from the help (the help needs 297 of 322); chords only for developer shortcuts; the hero's name comes from the creator first, the background second.

## Shared components (for P5 `creator` and everyone else)

| piece | file | use it for |
|---|---|---|
| `HudLayout` | `game/ui/kit/hud_layout.gd` | Where any HUD piece goes. `HudLayout.place(c, HudLayout.<REGION>, canvas, align, fill_w)` or `HudLayout.tag(c, id)` plus `HudLayout.region(id, canvas)`. `HudLayout.audit_canvas(root)` lists overlaps and strays. `HudLayout.deepen(panel)` adds a deeper fill under a HUD card's words. |
| `UiKeyCap` (preload, no class_name) | `game/ui/kit/ui_keycap.gd` | One key drawn as an iron key cap (`hud_iron/keycap`), or a mouse glyph for mouse buttons. `action_caps(action, pad)` reads the InputMap and gives player words ("Caps Lock", "Esc", "L-Stick", "X"). Never write key names in code. |
| `ControlsHelp` (preload) | `game/ui/hud/controls_help.gd` | The per-scene controls list (F1). `bind_scene(&"inn" / &"valley" / &"dungeon", scene, slot)`, `toggle()`, `set_blocked(on)`, `layout_in(canvas)`. |
| `UiWindow` | `game/ui/kit/ui_window.gd` | Every window: forge-iron frame, title and subtitle, tabs, footer row, docking (`DOCK_RIGHT_OF`). |
| `SettingsWindow` | `game/ui/settings_window.gd` | The one settings window (title, valley pause, inn pause). `setup(prefs, slot, {dock, dock_reserve, scene, close_text})`. |
| `UiArt` | `game/ui/kit/ui_art.gd` | Materials `hud_iron`, `menu_gilt`, `forge_iron`, `manuscript`: `Art.theme(material, scale)`, `Art.slice("menu_gilt/arch")`, `Art.ink/accent`. Buttons: `PrimaryButton` variation for the lacquered plaque. Cards: `CardPanel` variation. |
| Gilt arch column | `game/scenes/valley/valley_pause_menu.gd`, `game/scenes/inn/pause_menu.gd` (`_build_arch`) | A pause or menu column: 400 du wide, docked at the left safe edge, over a 50% dim. |
| `UiMetrics` | `game/ui/kit/ui_metrics.gd` | `canvas_size`, `safe_rect`, `hud_frame`, `font(base_du, scale, floor)`, the canvas layers. |

P4 did not edit the New Journey wizard's steps.

## The HUD layout

The canvas is 900 du tall (`keep_height`, unchanged). Its width follows the window: 1600 at 16:9, 2133 at
2560x1080, 2143 at 2000x840. The HUD sits in the 16:9 frame (`UiMetrics.hud_frame`, 1536x836 du, 32 du safe
inset), centred. Inside the frame, three columns:

| left column, 460 du (story) | centre (the world) | right column, 460 du (systems) |
|---|---|---|
| `captions` y 0, h 200 | `compass` y 0, h 150 | `clock` y 0, h 104 |
| `story_card` y 212, h 160 | `digest` y 162, h 132 | `toasts` y 116, h 174 |
| `onboarding` y 384, h 332 | | `help` y 302, h 322 (reaches up to 640 du wide into the empty centre band, never over the crosshair) |
| | `feedback` y 664, h 52 | `spell` y 636, h 84 |
| `vitals` y 728, h 108 | `subtitle` y 724, h 52; `prompt` y 784, h 52 | `weapons` y 728, h 108 |

On a narrow canvas (1440x900) the columns shrink to 31% of the frame (never under 240 du). No two regions overlap
at any aspect (gate L1).

Who sits where:
- Inn HUD (`inn_hud.gd`, rewritten in `hud_iron`): the captions log, the story card, the vitals (Health, Stamina, Will bars), the spell bar ("◆ Flame Tide Storm" and the stance), the prompt, the help.
- Valley HUD (`valley_hud.gd`): its clusters are pinned inside region holders. Compass, place banner and target go in `compass`; vitals; weapons; prompt; feedback. The help is new.
- Orchestrator: CalendarHud goes in `clock`, the notice toasts in `toasts`, the arrival digest in `digest`, the onboarding card in `onboarding`.
- CaptionStrip: the pill's bottom edge is the `subtitle` region's, and its width is the centre column's.

## What was fixed (each seen in a real-game frame)

| finding | fix |
|---|---|
| Onboarding card and F1 help on top of each other | Separate regions (left / right). The help steps aside under any card, window, dialogue or pause and comes back after. |
| Help named keys that do nothing ("H cast touch"), a text block | The help is drawn as key caps read from the InputMap, per scene. The inn list has no weapon slots or lock-on; the valley list has no purse or sit. Touch-cast shows only where the scene has it, with the key the map holds (Caps Lock once WS6b merges). |
| F1 did nothing in the valley | `toggle_help` is wired in `living_valley._unhandled_input` to `ValleyHUD.toggle_help()`. |
| Tiny spell pill "Flame · stance guard · simple" | The spell bar reads "◆ Flame Tide Storm" with the chosen spell in gilt, and "Guard stance" below. |
| Story card at the bottom right, captions at the top left, overlapping the help at 21:9 | Left column, in order: captions, story card, onboarding card, vitals. |
| Caption pill showed "96%).]" | It was the campcraft sim's setup receipt ("Pitched Stone Ring Hearth (net warmth +12.2°C, wind block 96%).") sent as a footstep caption on arrival. The inn and hamlet now attach sound and captions after their hearth is laid. |
| A sound's caption ("[Hens cluck]") on the hero's back | Sounds stand lower left on the bars (`HudLayout.sound_rect`), on the onboarding card while one is up; spoken lines stay in the centre, one line at every text size. `test_caption_places` holds both against the real lens. |
| Barks three times (3D label, log, pill); 3D barks on top of each other | One written copy: the pill when bark captions are on, else the log. When two 3D barks overlap on screen, the older one bows out. The log turns *emote* markup into "(asides)". |
| Interact prompts rare in third person; floating key labels on stations | Reach is measured from the hero's head (the lens rides a 4 m boom). The prompt names the act in player words ("Read the bounty notices", "Warm your hands at the kettle") with the key cap. Station Label3Ds are hidden. |
| Inn pause: old centred box, uppercase buttons, dev labels ("Combat style (combat.style)") | The valley's gilt arch column with the inn's lines (Resume, Journal & Map, Settings, Rest until evening, Save journey, Photo mode, Return to title, Quit to desktop), the place and day/time, and the back key from the map. Settings opens the shared SettingsWindow beside it. The old grid is still built but hidden, for scripts. |
| Inn activity cards: "silver" for coppers; footers with dev text ("Hearthfolk UiSkin · DeterministicRng", "Slot 0 Isolated", "STATION READY · SLOT 0") | 66 player-facing strings now say coppers (keys and error codes unchanged). The footer reads "Purse: N coppers"; the idle badge reads "Ready when you are". |
| Load Journey with no saves: a blank window and a dead Load button | An empty-state page: a heading, a line naming the quick-save key from the map, and "Begin a New Journey". |
| Credits showed repository paths ("(docs/GAPS.md G-42)", "(game/shaders/)") | Repository references in parentheses are dropped from the typeset credits. |
| Help and onboarding card unreadable over bright signs or sky | `HudLayout.deepen()` adds a deeper fill under the help, the onboarding card and the story card. |
| 3D barks drawn across the story card and the help (owner view: "Truly, truly... worth a penny" over the story card) | `HudLayout.covers_card()`: a bark whose screen box crosses a visible deepened card (help, onboarding, story) stands back to nothing in 0.2 s while it does; its words stay in the caption log. test_hud_layout L8. |
| WS3 S09 talk panel (integration 190c29a) placed itself with its own maths, over the help and the onboarding card | `HudLayout.DIALOGUE`: a modal region, centred, up to 1100 x 360 du, its bottom 12 du above the spell slot. Vitals, weapons, spell bar, compass and subtitles stay beside it; in the valley the prompt, feedback line, crosshair, lock marker and help stand aside (`ValleyHUD.set_dialogue_open`). test_hud_layout L7 checks it at 6 canvases. |
| P3 request: stamina refused | `ValleyHUD.refuse_stamina()` flashes the stamina groove on the hero's `winded` noise. |
| P3 (integration c2da58a): poise on the targeted enemy | The target bar (COMPASS region) has a 9 du gilt poise groove under the health, with quarter ticks. It turns amber under 25%, and its frame glows gold while the target reels ("Reeling - strike!"). A word-only update keeps the poise; a new target clears it. Frames `after/valley_07_combat_poise_low_stamina_2000x840.png`, `after/valley_08_combat_reeling_1920x1080.png`. |
| P3: stamina pulse when running low; the groove showed the needs' regen pace, not stamina | The stamina groove now shows the hero's own stamina (RigActor vitals, every frame). Under 25% it breathes in its own colour (0.9 s); under reduced motion the outline holds steady instead. test_hud_layout L9. |

## Evidence

Real-game frames from `game/tools/visual_audit/prod_ui_frames.gd` (windowed, Vulkan, AMD RX 9070 XT), reduced to
256 colours. `before/` is the branch base; `after/` is this branch.

- **Owner view** (the inn at dusk, onboarding card open, F1 help open): `after/inn_01_owner_view_help_card_{2000x840,
  1920x1080,2560x1080,1600x900}.png`; before: `before/` of the same name.
- **Inn:** pause arch `after/inn_04_pause_2000x840.png`; station prompts in player words
  `after/inn_03_prompt_taproom_hearth_2000x840.png`, `after/inn_03_prompt_inn_bounty_post_1920x1080.png`.
- **Valley:** HUD `after/valley_01_hud_2000x840.png`, F1 help `after/valley_02_help_open_2000x840.png`, the S09 talk
  panel in its region `after/valley_06_talk_{2000x840,1600x900}.png`, pause `after/valley_03_pause_2000x840.png`,
  settings `after/valley_04_settings_display_2000x840.png`, hub map `after/valley_05_hub_map_2000x840.png`.
- **Title:** `after/title_01_title_2000x840.png`, load empty state `after/title_02_load_2000x840.png`, credits
  `after/title_04_credits_2000x840.png`.

The full set (124 frames: title, valley and inn screens at all four sizes, settings tabs, all hub pages, the New
Journey first page) was looked at frame by frame. The layout audit printed `overlaps=0` for all 32 HUD frames, and
`visible_conflicts=[]` for the talk panel at all four sizes.

## Gates

Round two (2026-12-16, last runs on this branch):

| Gate | Result |
|---|---|
| test_hud_layout (L1-L10: spell bar at 6 canvases x min/max text, orientation card, vignette) | 108/108 |
| test_input_and_prefs_wiring | 33/33 |
| test_pad_pages / test_pad_creator | 73/73 / 11/11 |
| test_valley_polish | 21/21 (was 20/21: the market-board E check now expects no grain; the smithy shift check stands at the forge) |
| test_valley_spell_hud, test_valley_mounts, test_flagon_door, test_release_dev_gate | 13/13, 58/58, 12/12, 10/10 |
| test_m7_screens, test_extra_screens, test_player_screens, test_ten_screens_host | 28/28, 27/27, 34/34, 19/19 |
| test_hub_window_rule, test_hub_empty_states, test_quests_integrated | 32/32, 36/36, 64/64 |
| test_orientation_line, test_orientation_live | 25/25, 16/16 |
| test_world_codex_integrated, test_wave10_codex_and_guide | 22/22, 28/28 |
| test_overhaul_p1_ui_detox, test_phase_r0_ui_triage | 20/20, 8/8 |
| input_lint `--scan game --strict-raw` | 127 actions, 0 schema errors, 0 raw keys |
| shortcut_clash_lint check, raw_rng_lint check | 0 / 0 |
| ui_layout (static) | 0 rotated, 0 full-rect outside the allow list, 0 unbounded autowrap |
| lint_player_singleton | 0 hits |
| `tools/ci/overhaul_checks_ci.sh` | rc 0 |
| `tools/ci/data_tools_ci.sh` | 52/55 before fixes: save_audit (x2, my journey tool's log write, now mapped in docs/SAVES.md: `--check OK`) and fork_drift doc (stale summary of 1450 vs 1452 scanned files; `docs/FORK_DRIFT.md` is not mine to commit) |

Round one:

| Gate | Result |
|---|---|
| `tools/ci/run_godot_headless_ci.ps1 -Profile core` | 78/78 PASS (2282 s, before the 190c29a merge) |
| `tools/ci/data_tools_ci.sh` | 55/55 (after the 190c29a merge) |
| `tools/ci/overhaul_checks_ci.sh` | rc 0 |
| `ui/tests/test_hud_layout.gd` (L1-L9, 6 canvases) | 67/67 |
| test_wave8_inn_activities 36/36, test_wave10_inn_tales 38/38, test_inn_purse 10/10 | PASS |
| test_m2_ux_and_knobs, test_ui_reskin, test_valley_polish, test_followups, test_opening_g32_scene_gate | rc 0 |
| test_ws3_dialogue_s09, test_ws3_talk, test_ws3_valley_talk_live, test_ws3_hamlet_talk_live | rc 0 |
| test_valley_polish | 20/21: INPUT `E_grain 0->0` (E at the market board buys no grain). Integration `c2da58a` fails it the same way; P4 does not touch interact |
| test_live_play_fixes_b | 9/10: ARCH (Belorgard draw calls 568 > 180) predates P4 |
| input_lint `--strict-raw`, raw_rng_lint, ui_skin_lint, lint_player_singleton | 0 hits each |

## Unfinished

Round two:

- **Spikes:** `input_lint --strict-raw` over `spikes/hamlet` still finds 4 raw keys (hamlet_demo F5/H/T,
  hamlet_pause_menu Escape); the CI gate scans `game` without them.
- **Markers kept:** the Flagon door and two combat prompts still carry "[E]" in their strings (tests assert them);
  the HUD draws the bound key in their place.
- **Stamina vignette:** in place and tested, but soft enough that a still frame 0.12 s after the refusal shows little.
- **Condition word unverified in a calm frame:** "Chilled" now sits outside the strip's fade; the tests pass and the
  combat frame shows it, but no calm frame with a condition was taken after the change.
- **Ser Aldric:** asleep when a journey starts at dusk (AI schedule); the first spar a new player can have is the next
  late morning. The journey tool sets noon for its spar frames.

Round one:

- **Inn waypost:** the valley's waypost still stands inside the Flagon's common room. That is P1's job; it is in
  `requests/prod-ui.md`.
- (done in round two) **WS6b spell HUD:** `valley_spell_hud.gd` is on `cloud-ws6b` and not merged. Once it merges it must place itself
  with `HudLayout.place(self, HudLayout.SPELL, ...)`; that is in the requests file. Until then the valley has no
  spell bar, and touch-cast shows H (the map at this commit). When WS6b lands it shows Caps Lock with no change here.
- (done in round two) **Stamina vignette:** P3 asked for a vignette with the refuse flash. The HUD does the flash and the low pulse,
  but it has no vignette layer.
- (done in round two) **Inventory provenance:** the provenance lines show "q=161" (from `crafting/item_model.gd` provenance strings,
  which are stored data). Not changed here.
- **Barks off-screen:** when two 3D barks overlap, the older one bows out. Barks are still Label3D with
  `no_depth_test`, so one can show through a wall.
