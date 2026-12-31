# Result 1231_223529_quests-nn_gt4 (FINAL)
- branch: claude/prod-quests-esc-trial; run on 2d8746b2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

**All green on 2d8746b2, and Escape closes the talk within the push itself:** before it "open true", straight after `push_input` "handled true open false vis false", and so it stays for sixty frames; "goes on where it stood" is right too. So the red of 76dd2bb5 and 6d6fbaf1 (still open three frames later) does not come here. Whether it is mended since or comes and goes is not told by one run. Every DBG line is below.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_esc_probe | - | PASS | 182 | 4.5 | 0 | - | 2d8746b2 |

test_esc_probe, the lines asked for:
```
  [PASS] TS1 :: every scene in the folder is sound -- [["example.json", "past_compass.json", "past_kin.json", "past_rival.json", "past_slate.json", "past_teacher.json", "wilkin_aldric.json", "wilkin_aldric_again.json", "wilkin_aldric_course.json", "wilkin_buyer.json", "wilkin_fire.json", "wilkin_home_marta.json", "wilkin_marta.json", "wilkin_marta_asks.json", "wilkin_marta_crag.json", "wilkin_marta_found.json", "wilkin_marta_neighbour.json", "wilkin_marta_sergeant.json", "wilkin_marta_watching.json", "wilkin_marta_yes_after_all.json", "wilkin_maud.json", "wilkin_shut_in.json"], []]
  [PASS] TS1 :: planted: each fault is named, a sound one is not -- { "seven deciding": ["start: 7 rows decide the scene, the page has room for 6"], "no way on": ["start: no row ends the scene or leads on"], "to nowhere": ["start/a: goes to no node"], "service": ["start/a: a service needs done_when: the fact that says it was really done"], "after": ["start/a: after a row that is not there: b"], "no rows": ["start: no rows"] }
  [PASS] TS2 :: it waits for its time; its rows by what holds, its words filled in -- [false, { "npc": 5, "player": 1, "speaker": "Marta", "lines": [{ "who": 5, "text": "Over here a moment. My boy went up the hill for the goats and he\'s not back.", "kind": "scene" }], "menu": [{ "id": "scene:row:how_long", "label": "How long has he been gone?" }, { "id": "scene:row:weather", "label": "Is the hill dangerous?" }, { "id": "scene:row:night", "label": "I\'ll need a bed first." }, { "id": "scene:row:pay", "label": "What is it worth to you?" }, { "id": "scene:row:yes", "label": "I\'ll find him." }, { "id": "scene:row:later", "label": "Tell me about the hill path." }], "closed": false
  [PASS] TS2 :: said once and gone; what follows from it stands in its place -- ["how_long_sure", "weather", "night", "pay", "yes", "later"]
  [PASS] TS2 :: back at a node: its other words, the used rows gone, room for Goodbye -- { "npc": 5, "player": 1, "speaker": "Marta", "lines": [{ "who": 5, "text": "You came back. Will you look for him?", "kind": "scene" }], "menu": [{ "id": "scene:row:how_long_sure", "label": "Could he have gone to a friend\'s?" }, { "id": "scene:row:weather", "label": "Is the hill dangerous?" }, { "id": "scene:row:night", "label": "I\'ll need a bed first." }, { "id": "scene:row:yes", "label": "I\'ll find him." }, { "id": "farewell", "label": "Goodbye." }], "closed": false, "outcome": "", "scene": "example" }
  [PASS] TS2 :: opened again it goes on where it stood -- You came back. Will you look for him?
  [PASS] TS2 :: an act refused: her word, and the row stays -- { "npc": 5, "player": 1, "speaker": "Marta", "lines": [{ "who": 5, "text": "Not with that arm.", "kind": "scene" }], "menu": [{ "id": "scene:row:how_long_sure", "label": "Could he have gone to a friend\'s?" }, { "id": "scene:row:weather", "label": "Is the hill dangerous?" }, { "id": "scene:row:night", "label": "I\'ll need a bed first." }, { "id": "scene:row:yes", "label": "I\'ll find him." }, { "id": "farewell", "label": "Goodbye." }], "closed": false, "outcome": "", "scene": "example" }
  [PASS] TS2 :: it ends once and does not begin again by itself -- [{ "npc": 5, "player": 1, "speaker": "Marta", "lines": [{ "who": 5, "text": "Bless you. Take the path behind the mill.", "kind": "scene" }], "menu": [], "closed": false, "outcome": "", "scene_over": true, "after": [{ "id": "flagon:room", "label": "I\'ll need a bed first." }, { "id": "farewell", "label": "Goodbye." }] }, [[0, "example"]]]
  [PASS] TS2 :: of seven a question waits, never the row that ends it -- ["", ["q0", "q1", "q2", "q3", "q4", "end"], ["q1", "q2", "q3", "q4", "q5", "end"]]
  [PASS] TS4 :: it stands first, opens its scene, stays after it, and goes when dropped -- [["scene:keep:about", "topic:rumor"], { "npc": 5, "player": 1, "speaker": "Marta", "lines": [{ "who": 5, "text": "Any sign of him?", "kind": "scene" }], "menu": [{ "id": "scene:row:not_yet", "label": "Not yet. I\'m still looking." }, { "id": "farewell", "label": "Goodbye." }], "closed": false, "outcome": "", "scene": "example" }, 1]
  [PASS] TS3 :: no owner, no file, a freed owner, no row that holds: not running, and a late press gives the talk back -- [false, "example", "", "t", "", { "npc": 5, "player": 1, "speaker": "X", "lines": [], "menu": [], "closed": false, "outcome": "", "scene_over": true }, "t"]
  [PASS] TS5 :: the same page after a load; {} is an empty book; a node that is gone does not run -- [{ "ok": true, "error": "" }, { "ok": true, "error": "" }, { "ok": false, "error": "PLYR[0].talk_scenes: bad schema" }, { "ok": true, "error": "" }]
  [PASS] TS6 :: only the scene's rows on her page -- [["scene:keep:wilkin_after_all", "matters:claim", "errand:ask", "topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:ruler", "topic:prices", "topic:reasons", "topic:town", "flagon:room", "raised:ask", "attitude:charm", "attitude:bribe", "attitude:threaten", "stories:ask", "rumours:map", "rumours:tales", "rumours:other_side", "teach:charm", "farewell"], ["how_long", "weather", "night", "pay", "yes", "later"], "Over here a moment. My boy went up the hill for the goats and he\'s not back."]
  [PASS] TS6 :: six rows: Leave stands at the edge -- [P: (255.0, 764.0), S: (61.0, 39.0)]
DBG before open true vis true modal true asking false key marta_quillfeather after false last example
DBG hears RealmLauncher/WorldHost/LivingValley res://scenes/valley/living_valley.gd input false unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/PlayerController0 res://actors/player/player_controller.gd input true unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/ValleyEarth/Hand_0 res://scenes/valley/dg/valley_earth_hand.gd input false unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/WorldHudOrchestrator res://ui/world_hud_orchestrator.gd input false unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/WorldHudOrchestrator/HudRoot/AtlasActionCatcher  input false unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/WorldHudOrchestrator/PhotoModeController res://polish/photo_mode.gd input false unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/WorldHudOrchestrator/PerfTelemetryHud res://polish/perf_telemetry_hud.gd input false unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/ValleyPauseMenu res://scenes/valley/valley_pause_menu.gd input false unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/ValleyActivityStations res://scenes/valley/valley_activity_stations.gd input false unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/ValleyRoadEncounters res://scenes/valley/valley_road_encounters.gd input false unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/ValleyWildernessSites res://scenes/valley/valley_wilderness_sites.gd input false unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/ValleyMounts res://scenes/valley/valley_mounts.gd input false unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/ValleyHomestead res://scenes/valley/n/valley_homestead.gd input false unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/ValleyWorks res://scenes/valley/dg/valley_works.gd input true unhandled false
DBG hears RealmLauncher/WorldHost/LivingValley/ValleyWater res://scenes/valley/n/valley_water.gd input false unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/ValleyFamily res://scenes/valley/n/valley_family.gd input true unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/ValleyRest res://scenes/valley/n/valley_rest.gd input false unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/ArrivalCard/LoadingVeil res://ui/loading_veil.gd input true unhandled false
DBG hears RealmLauncher/WorldHost/LivingValley/ValleyArrival res://scenes/valley/valley_arrival.gd input true unhandled false
DBG hears RealmLauncher/WorldHost/LivingValley/ValleyWarBand res://combat/warband/valley_war_band.gd input false unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/ValleySellswords res://scenes/valley/valley_sellswords.gd input false unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/ValleyMusterField res://scenes/valley/valley_muster_field.gd input false unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/ValleyWarCampaign/WarMessenger res://world/realm/war_messenger.gd input false unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/ValleyService res://combat/service/valley_service.gd input false unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/ValleySiege res://scenes/valley/valley_siege.gd input false unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/ValleyTalk/DialoguePanel res://dialogue/ui/dialogue_panel.gd input false unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/SkActs res://scenes/valley/sk/sk_acts.gd input false unhandled true
DBG hears RealmLauncher/WorldHost/LivingValley/SettlementTalk/DialoguePanel res://dialogue/ui/dialogue_panel.gd input false unhandled true
DBG hears RealmLauncher/MenuCanvas/MainMenu/RootMargin/ScreenHost/TitleView/PadNav res://ui/kit/pad_nav.gd input false unhandled true
DBG hears RealmLauncher/MenuCanvas/MainMenu/WindowHost/NewGameWindow/PadNav res://ui/kit/pad_nav.gd input false unhandled true
DBG hears RealmLauncher/MenuCanvas/MainMenu/WindowHost/CharacterCreatorView/PadNav res://ui/kit/pad_nav.gd input false unhandled true
DBG hears RealmLauncher/MenuCanvas/MainMenu/WindowHost/AdvancedWorldRulesDrawer/PadNav res://ui/kit/pad_nav.gd input false unhandled true
DBG hears RealmLauncher/MenuCanvas/MainMenu/WindowHost/LoadGameWindow/PadNav res://ui/kit/pad_nav.gd input false unhandled true
DBG hears RealmLauncher/MenuCanvas/MainMenu/WindowHost/CoopLobbyWindow/PadNav res://ui/kit/pad_nav.gd input false unhandled true
DBG hears RealmLauncher/MenuCanvas/MainMenu/WindowHost/WorldCodexWindow/PadNav res://ui/kit/pad_nav.gd input false unhandled true
DBG hears RealmLauncher/MenuCanvas/MainMenu/WindowHost/CreditsWindow/PadNav res://ui/kit/pad_nav.gd input false unhandled true
DBG hears RealmLauncher/RealmTravelSignpost res://ui/realm_travel_signpost.gd input false unhandled true
DBG hears RealmLauncher/RealmTravelSignpost/RealmTravelUiRoot/RealmTravelPanel/PadNav res://ui/kit/pad_nav.gd input false unhandled true
DBG hears MouseCaptureOwner0 res://actors/player/mouse_capture_owner.gd input true unhandled false
DBG hears PadLayerRouter res://core/pad_layer_router.gd input true unhandled false
DBG focus Choice1:<Button#3710801477397> vp root:<Window#1322162062916>
DBG pushed handled true open false vis false menu ["how_long_sure", "weather", "night", "pay", "yes", "later"]
DBG f0 open false vis false lines Since the morning bell. He's never late for supper. menu ["how_long_sure", "weather", "night", "pay", "yes", "later"]
DBG f1 open false vis false lines Since the morning bell. He's never late for supper. menu ["how_long_sure", "weather", "night", "pay", "yes", "later"]
DBG f2 open false vis false lines Since the morning bell. He's never late for supper. menu ["how_long_sure", "weather", "night", "pay", "yes", "later"]
DBG f3 open false vis false lines Since the morning bell. He's never late for supper. menu ["how_long_sure", "weather", "night", "pay", "yes", "later"]
DBG f4 open false vis false lines Since the morning bell. He's never late for supper. menu ["how_long_sure", "weather", "night", "pay", "yes", "later"]
DBG f5 open false vis false lines Since the morning bell. He's never late for supper. menu ["how_long_sure", "weather", "night", "pay", "yes", "later"]
DBG f59 open false vis false lines Since the morning bell. He's never late for supper. menu ["how_long_sure", "weather", "night", "pay", "yes", "later"]
  [PASS] TS6 :: Escape leaves at once, and it goes on where it stood -- [true, "You came back. Will you look for him?", ["how_long_sure", "weather", "night", "pay", "yes", "later"]]
```
