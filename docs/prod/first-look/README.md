# First look: the first minutes of a new journey

Lane `claude/prod-first-look`. Frames are from the real New Journey flow, windowed, through
`tools/visual_audit/first_look.gd`. Sheets: `before_and_after.png` (round one), `before_and_after_2.jpg` (round two),
`before_and_after_3.jpg` (round three), `before_and_after_4.jpg` (round four; before on the left),
`before_and_after_5.jpg` (round five: the hearth from the door, before and after).

## Where I stopped (keep this current after every push)

Round nine is committed (f5053c07) and merged with integration 6453f306 (6baaa6d9). The full hand-off is in
`realm_claude/requests/lead_first-look_r9.md`. Still open:
- the night A/B pictures (`only=hours hours=22 views=square,west nightab`);
- the second ten-minute tour, with the new walker;
- sheet 33;
- the Wendel chair or two-shot balance (m2_fixes M2).

## What changed, round nine

- **The quest card shrinks to a tracker.**
  - It shows in full for its reading time (words / 3.8 a second, 6 to 30 s, not counting time hidden by talk or
    menus).
  - It then shrinks to one line: "Title · 2 of 5".
  - A new step comes back in full, and an offer stays full until it is answered.
  - The inn's story card does the same and keeps only its title.
- **Prompts beside the target.** The interact prompt stands at the end of its band on the side where the thing it
  names is (`ui/kit/prompt_side.gd`, in the inn and the valley), never over the hero.
- **A floor under the night.** The moon stands 30 degrees up (was 12) at light 0.5 (was 0.32), with ambient 0.44,
  exposure +0.12 and a 0.16 fill (`AtmosphereRig`). The tour prints `road10`, the picture's brightness 10 m ahead.
- **The fire in the firebox.**
  - The round-five basket is gone. The fire burns on the hearth's own logs under the spit.
  - The mouth's jambs and lintel are soot-dark rock.
  - Wendel's chair moves north so a head in the doorway sees the flame (followups F6). FF06 counts the soot.
- **The arrival view widens by 15 degrees again.**
  - From the arrival lens, Marta and the fire are 98 degrees apart: the whole width of that picture. Marta stands at
    the left edge and the hearth's glow at the right.
  - The fire itself is seen a step in.
  - Tobble moved 5 voxels along his bench, out of the middle of the view (F4).
- **The notice board can be reached on foot.** My old walker walked into a stall. With detours, the prompt at the
  board is the board. The world.md item is withdrawn.
- **Still true at night:** no trader stands at a stall (all four are 20 m or more away). Yet the stall card opens on
  any trader within 2.6 m. Proposed to the lead: no lane owns `valley_deeds` / `valley_people` now.

## What changed, round eight

Sheet: `frames/32_ten_real_minutes.jpg` is the New Journey walked at a player's pace, about ten real minutes. It has a
frame every 25 s (labelled in seconds) and the key stops: title, creator, the road in, the Flagon, Marta, the notice
board, a stall, and the road out to the first milestone. `first_look.gd`'s `pace` holds each page as long as its
unread words take at about 230 a minute. Text already read, such as the pinned quest card, does not count again. The
Advanced pages get only a glance, and lifepath stages are capped at 20 s.

- **The first face is a young adult** (`CharacterCreator.young_adult`, used by the creator and by the menu's own
  fallback). Grey or white hair takes a colour of youth from the same seed. Before this, seed 1 opened on a
  white-bearded elder. Presets and Randomise still reach every colour.
- **The first look inside** (frame `71_inn_first`): the hero faces 17 degrees toward the bar (`SPAWN_YAW` 0.30). The
  arrival view widens by 22 degrees instead of 15. Marta stands at 14 % across the screen (logged) and the hearth
  is at the right. The door fills are brighter (0.8 of a torch, was 0.55), and the bar has its own warm fill
  (`BarLamp`). FF05 now also requires Marta's head
  in the first picture (14 % across). The old yaw puts her at -13 %, off screen, and fails it (planted). Its "open
  ahead" ray is now 3.5 m rather than 6 m, because the long table stands 3.8 m out along the new line.
- **Dates in the realm's words**: "Dusk, the 17th of Ciderfall", on the inn's clock, the pause menu and the rest
  caption. The date comes from the valley's Chronicle day (`interior_day_tick` through the door), not from the inn's
  own count. FD13 checks it: before the launcher passed the key, the inn said "the 1st of Haytide" against the
  valley's 17th of Ciderfall.
- **Pickpocketing only while crouched**: "[T] Lift Marta's purse" shows only to a crouched hero (inn_hud), and the
  controls help says "(crouched)". The stall card's "Lift something" choice is unchanged: it is a card, not a prompt,
  and test_pad_pages counts its two choices.
- **What the long walk showed (not fixed, in requests):**
  - The notice board (`ValleyDeeds.NOTICE_BOARD_POS`) cannot be reached from the square. A market stall stands in
    the way, and 10 m short the prompt is "Look", not the board.
  - The nearest "stall keeper" by the board is Dain Copper, a broker standing by a house, not at a stall. His
    "stall" card opens there. At the stall the prompt was empty.
  - The pinned quest card stays at full size over the lower left for the whole evening.
  - The night outside after the inn is dark, but it reads.

## What changed, round seven

Sheets: `frames/30_first_ten_minutes.jpg` (the walk: title to Marta and out into the square, a frame every 25 s and
at each step), `frames/31_lamp_behind_grass.jpg` (20:30 with a watchman's lantern 3.5 and 6.5 m behind the square's
grass, and noon; before on the left).

- **The yellow bush, fixed** (`shaders/voxel.gdshader`, `light()`). The leaves' translucency used
  `mix(0.35, 1, ATTENUATION)` for every light, so a lamp kept at least 35 % of its strength at any distance. A
  watchman's lantern 7 m behind a tuft lit it flat yellow. Now only the sun keeps that term. A lamp or torch falls
  off with ATTENUATION, at half strength, and is capped at a tint (peak 0.06). At 6.5 m the tuft was solid yellow and
  is now dark green. At 3.5 m it is green with a warm cast. Noon is the same: the frames differ only where people and
  the dog moved. The lantern in the shot is an OmniLight set like the residents' lanterns (warm, 1.7, 7.5 m), placed
  by the capture.
- **The walk, as a player** (`first_look.gd` `tour`, `leave`). What looked wrong, and where it went:
  - *Mine, fixed.* The bounty post's card showed engine words: "PlayerQuestLog · RumourContractEngine", "SLOT 0",
    "Per-Slot Isolated Purse & Ledger". The other inn cards had the same kind of subtitle ("CampcraftHearthSim",
    "Lossless $i64 Registry Ledger", "FestivalSim Live"). All are now plain words.
  - *Mine, fixed.* "Belongard" was a misspelling of Belorgard in about 40 notices, codex lines and encounters. It is
    put right at the display layer.
  - *Mine, fixed.* The title page was silent for the whole New Journey, about 75 s: no music and no clicks, because
    no SoundBank was given to the menu. It now plays the town's tune and stops when a journey hides the menu.
  - *Mine, fixed.* In the Flagon, `inn_theme` played twice and out of step, once from the area beds and once from the
    world HUD's director.
  - *Mine, fixed.* Walking out of the Flagon, the camera hung inside the hollow shell of the building (flat orange
    walls) until the hero moved. She now steps 4.4 m onto the forecourt.
  - *Mine, fixed in the capture only.* The capture's straight line from the bar to the door ran into the bounty post.
    A player goes round it, and now so does the capture.
  - *Others, in requests:* Marta calls herself a trader who wants a guild seat; a rumour line with an empty subject;
    a bare "Fidgets"; and a merchant's bark at the bar (ai.md). A flame hanging in the air by the armchair regular's
    head, a coal heap on the open floor, and a planter that reads as toy blocks (prod-scenes.md). The summary
    portrait has short hair while the text says a braid (prod-creator.md). Day birds indoors at dusk (polish.md).
  - *Others, for perf:* while the inn builds behind the door (at 125 s), about 150 of its placed loops (goblin
    prayer, prisoner, rats, drains) are playing and not paused (prod-perf.md). This comes from the log, not from
    listening.
  - The walk took about 215 s, not ten minutes. The capture reads no page and wastes no step. A player who reads the
    pages, the cards and Marta's lines would take about ten minutes over the same ground.
  - *Left as they are:* "[T] Lift Marta's purse" appears beside "Talk to Marta" on the first approach. It is a
    design question, not a bug. "Dusk, day 120" on entering reads oddly for a first evening (this is the calendar's
    count).

## What changed, round six

Sheets: `frames/26_dusk_to_dawn.jpg` (12 hours, the square, 18:00 to 06:30), `frames/25_aldrics_yard.jpg` (10:00, him
on his post with the spar prompt, and the yard from five sides), `frames/28_inn_basket_perf_flames.jpg`.

- **The inn's draw calls** (census inn 176 against 170): the two door fills in `InnEvening._light_the_way_in` are the
  inn's own `OmniLight3D`s, range 5 m, no shadows (they were pooled torches whose shadows reached the taproom).
  test_ws9_census_inn: estimate_in_play 156 (budget 170). The fire basket's flame was checked with perf's flame field
  (`voxel_flame.gd` and `voxel_flame_field.gd` from claude/prod-perf swapped in for one picture and two tests).
- **Dusk and dawn are graded** (`world/weather/atmosphere_rig.gd`). The sun's own light sinks through the gold
  (`sun_sink_for_hour`: 18:12-19:24, to 38 %; at dawn 05:12-06:36), then a rose hour (`rose_factor_for_hour`: full
  19:12-19:30, gone by 20:06; dawn 05:12-05:24), then the blue hour (full 19:42-20:00) and night (18:54-20:36). From
  full day to night is about two hours, and 19:00 is no longer full day.
- **The bright yellow bush at 20:30: not fixed.** It shows only when the night watch's torches stand in the square
  (sheet two, 20:30); in a later run at 20:30, with the watch elsewhere, the same tuft is dark green. No unshaded or
  emissive material is within 4 m of the hero there (probe `probe=4` in first_look.gd: only the voxel shaders, the
  hero's rig, the dog, a dressing lamp at 11.6 m). Most likely the torches' light behind ground foliage that uses
  `shaders/foliage_blade.gdshader`, whose BACKLIGHT term is tinted yellow (`backlight_tint` 1.05, 1.12, 0.55,
  strength 0.58-0.72 from `world/foliage/organic_prop_materials.gd`). Asked of its owner in `requests/first-look.md`.
- **Ser Aldric keeps his yard 08:00-13:00** (lead's ruling): `data/ai/belorgard_residents.json` has him at the shrine
  04:00-05:30 (a vigil before dawn), drilling alone in the yard from 05:30 and with the recruits 08:00-13:00 (the spec's
  06:00 sample stays "yard, drilling alone"). DAY.md and golden.json regenerated. The yard step's hint says
  "He keeps his yard for the recruits {hours:ser_aldric:drilling_recruits}": `OrientationLine.step_text` reads his
  schedule (ResidentScheduleTable) and says it in the calendar's words (`CalendarHud.phase_for_hour`): "from Morning
  into Noon, 08:00 to 13:00". If the schedule changes, the card follows.
- **Names of our own world at the display layer.** `ui/kit/our_world_names.gd` is a Translation, installed once by the
  title menu and the world HUD: every Control that draws a line naming "Murano Wharf", "Baltic Strand-Right Crown",
  "Aosta Foothill Gate" or "Como Silk Staple" draws the game's names instead (the table `names` in
  `data/ui/codex_words.json`, `PlayerWords.our_names`). The sims' records are unchanged. `town_name.gd` and this one
  each also apply the other's change, since the server takes the first translation that answers. PW10 tests it.
- **valley_hud's prompt** reads `parent_scene.interact_prompt()` when the scene has one (scenes' InteractPick).
- **The world HUD builds in steps** (`WorldHudOrchestrator.build_step()`, parts `_eb_*`): with `staged_build` set
  before it enters the tree, the inn runs one part per frame (new step `inn.people_whud_parts`). `_ensure_built()` still
  builds whatever is left at once for any caller. Worst part headless: the season ribbon, 22-38 ms (was 72-107 ms
  in one step).
- **The staged inn is dressed like the plain one** (`_dress_first`: door, chair, basket). FF06 builds it as the
  launcher does and reads the room from the live MatterRegion (the taproom is carved out of the world volume).

## What changed, round five

- **Fire seen from the Flagon's door.** An iron fire basket stands knee high in the mouth of the great hearth, with coals and
  three logs, and a tall flame burns in it (`inn_evening.gd` `_build_fire_basket`, lit in `_light_the_way_in`). The old fire
  lay a jamb's depth back and under the height of the settles, so the door saw only its glow. The flame script is untouched
  (note in `requests/prod-perf.md`). Gate F6 in `test_followups`.
- **The country opens by data.** `data/world/journey_starts.json` `country.open` (false). The New Journey page lists the
  region's other hamlets only when it is true, the rule `start.place` exists and the region is on. PW2 and PW8 test it both
  ways. The rule itself is not in the schema: it needs the Chronicle's id header and libraries rebuilt (cloud C, the lead).
- **Datalint clean.** The codex's chapters and filters are keyed `ch_<id>`; the starts file names no knob.
- **No names of our own world in the codex.** `codex_words.json` `names` lists 43 of them (Murano, Venetian, Baltic,
  Hanseatic, St. Bernard, Domesday, Tyrian, Bohemian, Carrara, Ceylon, Levant, Provence, Naples, Milanese and more) with what
  the game's world says instead; every line of every page goes through it. `player_text_scan.gd` `OUR_WORLD` catches some
  170 such names on every page a player can open (PW1, PW3, PW4).
- **species.json**: the two field tells no longer carry builders' remarks.
- **Owed frames**: 24 the Road In, step by step; 25 Ser Aldric's yard; 26 dusk to dawn; 27 the creator's eight presets from
  the front, three-quarters and the side. `first_look.gd` has the parts `creator`, `quest`, and a `yard` from five sides.

## What changed, round four

1. **Where you begin** offers only places the player arrives in (`scenes/menu/journey_places.gd`, words and pictures in
   `data/world/journey_starts.json`). Today that is Belorgard, so it is a page with a picture of the village and what stands
   in it, not a list of one. The region plan's hamlets join by themselves when the region is on and the knob
   `start.place` is in the schema; with more than one place the list comes back.
2. **No builders' words.** The codex, the photo card, the journal and the Chronicle speak to a player
   (`ui/codex/codex_words.gd`, `data/ui/codex_words.json`, `PlayerWords.dated`: "17 Ciderfall, Year 5"). Twelve codex pages
   about the program itself are left out. `tests/ui/test_player_words.gd` reads every page for such words. The credits are
   not read: they name files and licences.
3. **One year.** The Chronicle is right (its first year is 0); `CalendarHud.decompose_tick` added one, and no longer does.
4. **The Flagon's first picture**: the bar on the left, the fireplace on the right. The hero arrives past the door's posts,
   seen from closer and wider until the first step or look (`scenes/inn/inn_arrival_view.gd`). Tobble sits across the long table facing
   the door, Wendel's armchair stands beside the hearth and the bard one step back (`InnLayout.MOVED`; the
   reference plan is untouched).
5. **A light for every speaker** (`dialogue/talk_lens.gd`): a candle's light on the face and a softer one from the other side, the
   same everywhere, less by day and less in the sun.
6. **The hamlet's hero** carries their own weapons, and its HUD shows the four sockets (`scenes/hamlet/hamlet_hero_arms.gd`).
7. **Older saves** show the village's name on the title and in the load list; the file is not rewritten.

## What changed, round three

1. **Mountains**. The player's view reaches 1900 m on every preset (`GraphicsQuality.VIEW_FAR_M`, was 400 m), also for
   the photo, talk and loading lenses, so the far ring stands round the valley at every hour without a cut edge.
   Low keeps the same reach: shorter views cut crests off (at 1300 m, 6 % of all directions), and the ring is one draw.
2. **The talk panel fits its words** (`dialogue/ui/dialogue_panel.gd`). Low and narrow for a short talk, taller for a long
   one, more than five choices in two columns, no scrolling up to twelve. Under a face it has no medallion.
3. **Every speaker looks at the hero** (`dialogue/talk_lens.gd`, `inn_evening.gd`). The neck is steered by where the head
   really points, so a bench or a bowed pose no longer leaves a profile: at most 22 degrees off the lens for all eight.
4. **One HUD** (`ui/hud/hero_plates.gd`). The valley's crest, quiet bars and four weapon sockets in the Flagon and the
   vault. Schools of magic and the stance show while will is spent and for 4 s after a change. The barrow under the
   valley already has the valley's HUD. The hamlet has the bars; its scene carries no weapon sockets.
5. **Into the Flagon**. The hero stands in the doorway, 2.8 m nearer the room. The door's two torches light back and floor,
   and the fire lights the far end. Nobody's purse is offered before the first step or 6 s.
6. **Fewer lines at the top left**. Two stage directions at most, and nothing but the speaker's words during a talk.
7. **Saving in plain words**: "Journey saved.", "Journey restored.", "Evening saved.".

8. **The town is Belorgard on every screen**: the New Journey page, the loading card, the HUD, the pause menu, saves, the
   journal's pages and the codex. The Chronicle's own name for it ("recorded_name" in `valley_map.gd`) stays in ids,
   saves, digests and the ledger. `scenes/valley/town_name.gd` is a Translation that shows the one for the other wherever
   a Control draws text, so quests, rumours, annals and makers' marks follow without being rewritten.
9. **The valley's pause menu** offers Photo Mode, as the hamlet's and the Flagon's do, and leads to the codex (until
   now only a waystone did) and to the almanac, which nothing reached. Back or pause folds the almanac away; the first-evening card steps
   aside for it.

### Cost (gdrun `-m`, High, 1920x1080, vsync off, switched back and forth four times)

| What | Frame p50 | GPU | Draws |
|---|---|---|---|
| View 400 to 1900 m: road | 10.89 to 10.96 ms | 9.66 to 9.82 | 367 to 366 |
| ... looking north / south | 10.41 to 10.49 / 9.74 to 10.10 | 8.97 to 9.16 / 8.51 to 8.70 | 288 to 287 / 302 to 305 |
| ... from the valley's far corner | 10.22 to 10.80 | 8.81 to 9.53 | 342 to 369 |
| Fires, mist by the falls | within noise | at most 0.01 | +1, +7 |
| Camera search at the start of a talk | median 0.58 ms, worst 0.91 ms (once a talk, 12 speakers) | | |

## What changed, round two

1. **Every talk shows the speaker** (`dialogue/talk_lens.gd`, one lens for the inn, the valley and the hamlet). Face and
   shoulders stand over the panel, hat included, near eye level and lit. The lens tries places round the speaker until
   nothing stands between; the speaker turns to it and puts down what their hands are doing. The listener, their weapon
   and first-person hands are not drawn. Compass, bars and banners step aside.
2. **Falls** (`falls_mist.gdshader`, `voxel_craft.gd` prop `falls_rock`). Soft drifting mist without rings; nine mossed
   boulders break the fall's edges.
3. **Dusk words follow the light**: "Amber Dusk" from 17:30, "Blue Dusk" from 19:15, "Starlit Night" from 20:54.
4. **Flames** (`voxel_fire.gdshader`, `voxel_flame.gd`). One shape for bowls, braziers, torches, forge, candles and
   hearths: yellow at the root, orange to red at a moving tip. The valley's fires are one draw call.
5. **Arrival**. The hero starts 3.8 m further up the lane, past the dark grass bank. Tufts soften the kerbs.
6. **Words**. A line told by the inn's story card is not pinned beside it. "Truly, truly. Mind, that's worth a penny".
7. **Saving in the Flagon**. A save made inside wrote the inn's own world, and Continue opened a stranger's square at
   night without the quest. It now writes the journey, with the purse, satchel and deeds from inside; Continue stands at
   the Flagon's door. Quick-load inside restores the room, if it was saved on this visit.
8. **Far mountain** (`voxel_overworld.gd`, far ring). The rows of dashes were the sides of its 4 m steps, lit as walls.
   They are lit as the slope now. The player's own lens ends at 400 m, so only picture tools see this mountain.

## What changed, round one

1. **Arrival** (`scenes/valley/valley_arrival.gd`). A new journey opens on the south lane with the hero seen from behind,
   the village ahead and the Flagon's lamp lit. The lens settles for 5 s; any key or a push of the look ends it. The card
   and stray prompts wait until it is over.
2. **Dusk** (`world/weather/atmosphere_rig.gd`). The sun goes east, south, west; 18:00 is golden, then blue, with stars
   and lit windows. Clear mornings are clear.
3. **First choice** (`ui/road_choice_panel.gd`). A proper panel with two large answers, keys 1, 2, Enter and Esc.
4. **Waterfall** (`world/grammar/falls_sheet.gdshader`, `voxel_overworld.gd`). One curved sheet over three ledges with
   foam, mist and spray, in place of hanging slabs.
5. **Sunken Barrow** (`voxel_craft.gd`, `valley_site_plan.gd`). A portal of great stones with a capstone, fire bowls,
   candles and a level forecourt. Nothing floats. Banks beside graded roads have turf, earth and rock.
6. **The walk**. `smithy_yard` is at the forge. The Flagon and the stable have working lamps. Fences no longer hang on
   cliffs, the hay fork is a fork, figures at the lens are hidden, and chimney smoke is a soft ribbon.
7. **Into the Flagon** (`scenes/inn/`). The hero enters with the door frame round the whole room. Stage directions read as
   prose ("Wendel whittles curled pine shavings.") or are not shown; only speech floats, and a floating line cut by
   the edge of the screen is hidden.
8. **First conversation** (`dialogue/ui/dialogue_panel.gd`). The name fills its plaque, the list ends on a whole row with
   "3 more below", and the panel sits low so that both speakers are in view, with a soft light on them.
9. **Continue and notices**. "Galormar (old_empire)" reads "Galormar". A resumed journey turns the lens to the nearest open
   view. Discovery notices and the chronicle's "Because:" lines are in plain words.

## Gates

Round five, on integration `774f6161` (only what the changes touch):

| Check | Result |
|---|---|
| datalint (`python -I -B tools/datalint/datalint.py data`) | 0 errors, 0 warnings |
| pytest tools/datalint, tools/client_prefs, tools/config_fuzz (before round five's edits) | 159 passed, 1 skipped |
| test_player_words (PW2, PW8 with `country.open` both ways; `OUR_WORLD` names) | 8/8 |
| test_followups with F6 (new): the basket's flame from the arrival lens and from a head in the doorway | pass |
| test_flagon_first_minute, test_first_look, test_m2_fixes, test_crime_chain | 5/5, 14/14, pass, 50/50 |
| test_knobs, test_m2_ux_and_knobs (before the basket) | 7/7, 20/20 |
| test_wave10_codex_and_guide, test_ws9b_casters | 28/28, 27/27 |

Round four, after merging integration `3e2e735d`:

| Check | Result |
|---|---|
| test_player_words (new): PW1 924 codex pages, PW2 places, PW3 title pages, PW4 valley pages, PW5 year, PW6 control, PW7 old saves, PW8 the region's plan | 8/8 |
| test_first_look, test_flagon_first_minute | 14/14, 5/5 |
| test_followups, with F5 (new): the bar and the hearth's mouth from the doorway | pass; bar 6/6, hearth 7/7 points |
| test_m2_fixes, test_m2_ux_and_knobs, test_knobs, test_ui_reskin, test_inn_captions_prose | pass (two-shot 119/119), pass, pass, pass, 10/10 |
| test_crime_chain, test_presenter, dialogue test_multiplayer, test_opening, test_opening_g32_scene_gate | 50/50, 5/5, 12/12, 55/55, 28/28 |
| test_first_ten_minutes, test_flagon_door, test_inn_purse, test_orientation_live | 9/9, 12/12, 10/10, 16/16 |
| test_playable_slice_release, wave4, wave5, wave3, test_unified_playable_audit, test_overhaul_p1_ui_detox | 36/36, 29/29, 36/36, pass, pass, 20/20 |
| test_world_codex_integrated, test_wave10_codex_and_guide, test_m6_integrated, test_m14_ship_quality | 22/22, 28/28, 17996/0, 235/0 |
| test_calendar_and_console, config_validator_and_calendar_hud, astronomy, festivals, weather | 106/106, 28/28, 22/22, 22/22, 1120/1120 |
| test_hamlet_integration, test_wave7_hamlet_stations, test_wave9_realm_travel, test_launcher | 61/61, 30/30, 36/36, pass |
| test_ws3_talk, hamlet_talk_live, valley_talk_live, talk_face_hamlet, talk_face_valley | 19/19, 5/5, 11/11, 14/14, 15/15 |
| test_hud_layout, test_ui_safe_zone, test_creator_journey, test_wave10_inn_tales, test_wave8_inn_activities | 124/124, 382/382, 28/28, 38/38, 36/36 |
| test_player_screens, test_extra_screens, test_quests_integrated, test_settle_drain | pass |
| Lints: input `--strict-raw --scan game`, raw RNG, mouse capture, shortcut clash, UI skins | 0 errors each |
| test_settle_arson | 4/6, then 5/6: its wall-time limits (worst pass 30 ms, note_bricks 5 ms) were missed (69.8 ms; then 6.9 ms) while other runs shared the machine |
| test_fall | 0 falls in all eight parts (the first run stopped at 700 s; the second ran to its end); it fails on one line, the same wall-time limit (worst settle pass 83 ms of 30) |

Tests whose meaning changed in round four: test_calendar_and_console expects the Chronicle's year (one less than before).
test_followups has F5. No check was removed.

Earlier rounds:

Round three, on the tree of `f9ac08cd`:

| Check | Result |
|---|---|
| test_flagon_first_minute (new): FF01 one HUD, FF02 the spell bar, FF03 the feed, FF04 every face, FF05 coming in | 5/5 |
| test_first_look, with FL10 view, FL11 panel, FL12 save words | 12/12 |
| test_followups, test_m2_fixes, test_m2_ux_and_knobs, test_opening_g32_scene_gate | all pass; 28/28 |
| test_first_ten_minutes, test_flagon_door, test_door_parking (before the last merge) | 9/9, 12/12, 10/10 |
| test_hud_layout, test_ui_safe_zone, test_vault_hero | 124/124, 382/382, 11/11 |
| test_ws3_dialogue_s09, valley_talk_live, hamlet_talk_live, ws3_talk | 8/8, 11/11, 5/5, 19/19 |
| test_wave8_inn_activities, test_inn_captions_prose, test_m14_ship_quality | 36/36, 10/10, 235/0 |
| test_inn_purse, test_orientation_live | 10/10, 16/16 |
| Lints: input, raw RNG, mouse capture | 0 hits each |
| test_overhaul_p4_valley_world | 9/10: P4-06, four MultiMeshes of `DungeonBestiary` have no visibility range (not this lane's; the test names them now) |
| **After the merge of `0df08346` (new figures):** test_first_look, with FL13 photo mode, FL14 the town's name | 14/14 |
| test_unified_playable_audit, test_unified_m9_m14_playable, wave 4 wiring, wave 5 integrated | 28/28, 32/32, 29/29, 36/36 |
| test_flagon_first_minute, test_followups, test_m2_fixes, test_m2_ux_and_knobs, test_opening_g32_scene_gate | 5/5, pass, pass, pass, 28/28 |
| test_playable_slice_release, test_overhaul_p1_ui_detox, test_valley_polish, test_living_valley_integrated | 36/36, 20/20, 21/21, 29/29 |
| test_hud_layout, test_ui_safe_zone, test_vault_hero, test_m6_integrated | 124/124, 382/382, 11/11, 17890/0 |
| test_first_ten_minutes, test_flagon_door, test_door_parking, test_orientation_live, test_inn_purse | 9/9, 12/12, 10/10, 16/16, 10/10 |
| The four ws3 talk suites, test_creator_journey, test_mouse_capture_modals, test_m14_ship_quality | 8, 5, 19, 11; 28; 19; 235; none failed |
| wave 7 hamlet, wave 8 encounters, wave 8 inn, wave 9 wilderness | 30/30, 36/36, 36/36, 38/38 |
| test_wave7_valley_stations | 36/36 twice; one earlier run ended in a crash of the engine (139) after W7-23, not explained |
| test_overhaul_p4_valley_world | 9/10, P4-06 as above |

Tests whose meaning changed in round three's last part: the sky line and the season ribbon are checked as off while walking,
then shown on request with every old check (wave 4 G02, G07, G26; wave 5 W5-04 to 06, 32, 33). The ribbon must clear everything
on today's HUD, where the old test knew one card. The village green has its own music, so the m9-m14 suite walks out of
it before it expects the road's. The audit's wizard goes realm, Advanced (rules, history), origin, who you are. The
speaker's head may fill 20 % of the frame, not 25 %: the new heads are smaller, and the too-close control must still fail.

Draw calls in the arrival shot: at most 240 (limit 350). Round two's results follow.

| Check | Result |
|---|---|
| test_first_look | 9/9 |
| test_followups, test_m2_ux_and_knobs, test_m2_fixes | all pass; 121 of 121 places round the inn's regulars give a clear portrait |
| test_opening_g32_scene_gate | 28/28 |
| test_inn_purse (IP06 now also holds an indoor save to the journey's file) | 10/10 |
| test_flagon_door, test_wave8_inn_activities | 12/12, 36/36 |
| test_ws3_talk, test_ws3_hamlet_talk_live | 19/19, 5/5 |
| test_world_grammar, test_valley_ground, test_landmarks_dry, test_valley_grounding | 49/49, 16/16, 55/55, 7/7 |
| test_first_ten_minutes, test_orientation_line, test_orientation_live | 9/9, 25/25, 16/16 |
| test_hud_layout, test_ui_safe_zone | 124/124, 382/382 |
| test_valley_polish, test_valley_mounts | 21/21, 97/97 |
| test_day_clock, test_weather_climate_integrated | 22/22, 1120/1120 |
| test_tavern_interior, test_actor_fade_and_stick, test_ws9b_casters, test_zero_raw_rng | 60/60, 45/45, 27/27, 12/12 |
| Ground confetti, 4 windows, `--strict` | 0 singles, 0 tiny, 0 bumps |
| Lints: input `--strict-raw --scan game`, raw RNG, mouse capture | 0 hits each |
| data_tools_ci.sh | 1 fail: `docs/FORK_DRIFT.md` is stale (refreshed at integration, not by lanes) |
| test_grand_full_game_e2e | 43/44: G35 expects 126 actions, the data has 127 (not this lane's) |

The ground, orientation, first ten minutes, weather, tavern, fade, casters, RNG and grand audit rows ran before the last
merge of integration and the last camera and far mountain edits; the others after it.

Tests whose meaning changed: test_followups F1 and the M2 camera checks ask for the speaker's face and shoulders over the
panel, where they asked for both heads; the listener is not drawn, so their head no longer counts as in the way.
test_day_clock expects "Blue Dusk" at 19:30 and 20:00. test_inn_captions_prose expects "Truly, truly. Mind, ...". No stored golden file was changed.

Draw calls in the arrival shot: at most 240 (blade; limit 350).

## Frames (`frames/`)

| Frame | What it shows |
|---|---|
| 01, 02, 03 | The arrival at 4.5 s, with the new figures; 02 (staff) and 03 (the choice, bow) are from round one |
| 04, 05 | The falls at 09:00 and 20:00 |
| 06, 07 | The barrow's mouth and the stable at 20:00, "Blue Dusk". The hero's head hides the stable's lantern |
| 08, 09 | The yard, from round one, and the Flagon's door, round three |
| 10 | The first view inside, round five: the bar, the stair, the fireplace with live fire in its basket |
| 11 | Marta's first talk, round four |
| 12 | All 26 speakers with the people lane's new faces. Old Wendel no longer holds a tankard |
| 13, 14 | Continue from a save made on the lane, and from one made inside the Flagon |
| 15 | The far mountain at 10:00 through a 1600 m lens (round two) |
| 16 | The mountains at 05:36, 17:30 and 20:30: east, north, south, west. At noon and 08:00 they are pale (sheet 3) |
| 17 | A long answer: the panel grows, every choice stays in sight |
| 30 | Round seven: the first minutes walked as a player, title to Marta and out into the square at dusk (24 frames, in order) |
| 32 | Round eight: ten real minutes at a player's pace, a frame every 25 s and the key stops (40 frames, in order) |
| 31 | Round seven: a lantern behind the square's grass at 20:30 (3.5 and 6.5 m) and noon, before and after; a close-up of the tuft at the bottom |
| 18 | The vault with the valley's HUD |
| 19 | Round three: the New Journey page, the pause menu, the annals, the almanac |
| 20 | Where you begin, round four |
| 21 | The pause menu, the almanac, the annals, the codex, the photo card, and the arrival |
| 22 | Mags, Marta and Tobble while they talk |
| 23 | The HUD in the barrow and in the hamlet |
| 24 | Round five: The Road In from "Dusk on the Meadow Road" to its end, the card as the player has it at each place |
| 25 | Ser Aldric's yard at 10:00 from four sides and from within; last, the yard step of the Road In |
| 26 | The square from 17:00 to 07:00 in twelve pictures |
| 27 | The creator's eight presets: front, three-quarters, side (the preview's own picture, enlarged) |

The "before" frames on the second sheet were stored with 256 colours, which adds banding of its own. The mountain's
"before" is the people lane's picture, from another camera.

## Not done, not verified

- The region's other hamlets cannot be chosen yet: `start.place` is not in the schema and `country.open` is false. The list is tested with both put in by hand.
- Round five's frames show faults that are not this lane's: Ser Aldric is not in his yard at 10:00; the straight way from the square to the yard ends against a hand cart; a bush by the green shows bright at 20:30; from the side the creator's faces are flat, and the elder's white hair reads as a patch behind the ear.
- Names of our world outside the codex (the craft sims' notices and shop names: "Murano Wharf", "Baltic Strand-Right Crown") are untouched.
- Split screen: the game has none to play yet. In half-screen shapes the talk is good at 800x900; at 1600x450 a neighbour's
  face can stand large at the edge. A real split needs layers per player: the listener is hidden for every lens.
