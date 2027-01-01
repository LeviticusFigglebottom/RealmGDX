extends "res://scenes/dungeon/dungeon.gd"
## M2 playable: "One Evening at the Inn" (GAME_PLAN §6 M2). The existing dense dungeon (scenes/dungeon, reused as
## is) with the Sunken Flagon alive: the player (1st and 3rd person), nine inn regulars with traits, quirks, memory,
## topic dialogue and barks, combat, Flame / Tide / Storm on a MatterSim region over the whole inn, the crime chain,
## the OPENING arrival script, a minimal HUD and a pause / settings menu.
##
## What this scene changes about the dungeon (presentation and set dressing only; builders untouched):
##   - the inn interior (REGION_LO..REGION_HI) is carved out of the world volume into a live MatterRegion; its
##     meshes and collision come from InnMatterView (backface collision on, like every voxel collision here);
##   - guest room 3's door is a voxel plank door in that region (it can burn) instead of a swinging leaf;
##   - a water butt by the bar (bucket source for firefighting, owner decision 8) and a gibbet in the hall in view
##     of the inn door (the dark POI of docs/OPENING.md);
##   - the static patrons and the innkeeper puppet are replaced by living RigActors (InnBubble / InnNpc);
##   - the free camera and the old walker are gone: the player's PlayerController owns the cameras.
## Fall-through protection (docs/BACKLOG.md "Fall-through", ported from spikes/rig; tested by tests/test_fall.gd):
##   - collision for everything drawn: the dungeon's chunks all get collision before anyone appears (_build_meshes),
##     the live inn region streams nearest-first (InnMatterView.stream: the chunks round the spawn and every body
##     first, the rest on worker threads), and burned or fallen voxels rebuild their chunk's collision (no hole, no
##     phantom wall);
##   - a fence and a hold while chunks build, per player slot (InnBubble);
##   - edge walls round the dungeon volume, and a safety net per body: below the kill plane, outside the volume, or
##     sunk 0.25 m into solid voxels -> back to its last safe floor spot, logged to user://fall_log.txt (FallNet).
## Command line (after `--`): `--test-sweep [minutes=N] [seed=S]` runs tests/fall_sweep.gd in this scene with two
## scripted player slots and quits with its result (0 = pass); controls for the fall test: `nocover` (no region
## collision), `nofence` (with `slowbuild`), `norebuild` (burned voxels keep their collision), `nonet`.

const BubbleT := preload("res://scenes/inn/inn_bubble.gd")
const ViewT := preload("res://scenes/inn/inn_matter_view.gd")
const HudT := preload("res://scenes/inn/inn_hud.gd")
const InnCompass := preload("res://scenes/inn/inn_compass.gd")
const MenuT := preload("res://scenes/inn/pause_menu.gd")
const PrefsT := preload("res://scenes/inn/player_prefs.gd")
const ProcessPriorityT := preload("res://core/process_priority.gd")
const DataRootT := preload("res://core/data_root.gd")
const WorldHudT := preload("res://ui/world_hud_orchestrator.gd")
const SoundBankT := preload("res://audio/sound_bank.gd")
const AudioBridgeT := preload("res://audio/world_audio_bridge.gd")
const CaptionStripT := preload("res://audio/caption_strip.gd")
const HearthActivitiesT := preload("res://scenes/inn/inn_hearth_activities.gd")
const PatronTalesGearT := preload("res://scenes/inn/inn_patron_tales_and_gear.gd")

const REGION_LO := Vector3i(112, 40, 384)
const REGION_HI := Vector3i(368, 176, 600)      # exclusive; includes the inn ceiling, so the region bakes enclosed
const SPAWN_V := Vector3(194.5, DungeonBuilder.FY, 344.5)       # tunnel C, a few steps outside the inn door, facing in
const DOOR_IN_V := Vector3(200.5, DungeonBuilder.FY, 404.5)     # just inside the entrance (arrivals)
## The arrival view: into the inn, turned 20 degrees toward the bar and the room's middle. Straight ahead put Tobble's
## back (his seat is the world plan's "sleeper", at the near end of the long table) in the centre of the first frame
## (BACKLOG M2 follow-up, capture 01); now the room reads first and he sits to the left of it.
## M2 recheck 12-11: at 0.35 from z 360.5 his back still covered 36% of the frame's centre (the middle 30% x 30%) at
## 3.5 m; from a metre further out (z 344.5) at 0.5 he covers 11% at 4.2 m, under 5% of the frame
## (gate: test_followups F4, control `oldspawn`).
## First look 12-17: the hero stands a little right of the middle and turns a little right, which puts the lens behind him
## in the middle of the passage with the door frame round the whole room, and Tobble to the left.
## 12-17, round three: in from the cold. The hero stands at the doorway, 2.8 m nearer than the threshold (SPAWN_V, from
## where the way back out is offered), the lens behind him past the first posts, and the torches of the passage are on
## his back and the floor (_light_the_way_in).
## 12-17, round four: he stands just inside, with the door's posts behind the lens, so that the fire is seen on the one
## side and the bar on the other (ArrivalViewT); Tobble and Wendel's armchair are out of the way (InnLayout.MOVED).
## Round ten (lead): a step or two into the room, to the hearth's side, so the lens stands inside the room (not in the
## door) and Marta and the hearth's glow both sit inside the 15-degree picture, about 5 % in from each edge. From
## anywhere nearer the bar or deeper in, the two stand further apart than the picture is wide.
## 2026-12-21: that spot was inside the long table and its bench (DungeonInn._tables, x 166-230, z 412-440): the hero hung
## 0.15 m up, unable to walk. Now he stands on the carpet just inside the door, before the bench, with the lens 1.2 m behind
## him (ArrivalViewT.BOOM_M) past the door's posts: Marta at the bar on the one side and the hearth's mouth and glow on the
## other. Chosen from frames of a dozen clear spots (tried in steps of 2-3 voxels and 3 degrees): by the hearth's side
## Wendel's armchair fills the corner, and further back the posts or the open door hide Marta or the hearth. The gallows is
## in sight again for one who turns round here.
const ARRIVE_V := Vector3(190.0, DungeonBuilder.FY, 404.0)
## Round eight: turned 17 degrees toward the bar, so the arrival's wide view has Marta at the bar on the one side and
## the hearth on the other (from the lens just outside the door they are 98 degrees apart). Round nine: with the arrival
## view widened by 15 degrees (not 22) that is the picture's whole width: Marta stands 9 % in from the left and the
## hearth's mouth at the right edge; its fire is seen a step in, from the doorway (followups F5, F6; first minute FF05).
const SPAWN_YAW := 0.314
## Marta's place behind the bar, where the bar's own warm light hangs over the counter so her face reads from the door.
const BAR_LAMP_V := Vector3(300.0, DungeonBuilder.FY + 34.0, 444.0)
const DOORWAY_V := Vector3(190.0, DungeonBuilder.FY, 390.0)     # the way out ends here, and the torches light it
const ArrivalViewT := preload("res://scenes/inn/inn_arrival_view.gd")
const OLD_SPAWN_V := Vector3(200.5, DungeonBuilder.FY, 360.5)   # control `oldspawn`
const OLD_SPAWN_YAW := 0.35
const STRONG_DOOR_NO := 3                        # guest room 3: Marta's strongroom, locked; burnable
const BUTT := Vector3i(280, DungeonBuilder.FY, 512)             # water butt (lo corner), 12 x 12 x 11
const BUTT_STAND_V := Vector3(285.5, DungeonBuilder.FY, 505.0)  # open floor on its north side: where a fetcher fills
const STAIR_FOOT_V := Vector3(227.5, DungeonBuilder.FY, 460.0)  # in front of the stair's newel posts
const STAIR_TOP_V := Vector3(227.5, DungeonInn.DECK_Y, 548.0)   # on the balcony where the stair arrives
const GIBBET := Vector3i(212, DungeonBuilder.FY, 262)           # the post: in the hall, in line with tunnel C
## The gibbet's arm reaches west (-1), so the cage hangs in the middle of the view back down tunnel C from the
## inn door (reaching east, it hid behind a pillar at the edge of the frame).
const GIBBET_ARM := -1
const GALLOWS_HILL_V := Vector3(198.0, DungeonBuilder.FY + 62.0, 232.0)  # dark POI ridge silhouette behind the gibbet
const WELL_LO := Vector3i(124, DungeonBuilder.FY, 398)                   # live MatterSim courtyard well inside inn NW corner
const WELL_STAND_V := Vector3(130.0, DungeonBuilder.FY, 414.0)
const THATCH_LO := Vector3i(142, DungeonBuilder.FY, 396)                 # Tobble's dry thatch sheaves inside live MatterSim
const YARD_WELL_LO := Vector3i(164, DungeonBuilder.FY, 272)              # exterior yard well + thatch roof visible from doorway
const STRONGBOX_V := Vector3(314.5, DungeonInn.DECK_Y, 600.5)

const SPELLS := [
	{name = "Flame", bolt = "ember_dart", touch = "kindle", color = Color(1.0, 0.55, 0.2)},
	{name = "Tide", bolt = "water_jet", touch = "douse", color = Color(0.35, 0.65, 1.0)},
	{name = "Storm", bolt = "lightning", touch = "spark", color = Color(0.75, 0.8, 1.0)},
]

var auto_local_player := true                    # tests set false and join scripted players
## World config (host-owned, MULTIPLAYER_READY rule 10): knob overrides over the schema defaults. Set before the scene
## enters the tree (via `config_overrides`, `knob_overrides`, or CLI `--knob key=val`); ONE validated resolution
## (resolved_knobs) feeds both the matter registry (built first, in _make_region) and the Bubble's store, so every
## world override reaches magic.fire_spread_rate, sim.fire_response, magic.will_regen and time.day_length_min.
@export var config_overrides: Dictionary = {}
var knob_overrides := {}
var _cli_knob_overrides := {}
var _validated_overrides := {}
var _resolved_knobs := {}
var config_warnings: Array[String] = []
var fire_spread_applied := 1.0                   # the magic.fire_spread_rate the region was built with (tests)
static var _knob_schema_cache: Dictionary = {}
static var _knob_aliases_cache: Dictionary = {}
static var _head_aabb_cache: Dictionary = {}     # VoxelVolume instance_id -> tight occupied AABB (in part-local metres)
var local_name := "Wayfarer"
var local_preset := ""
var local_journey := {}          # cloud PR: {background, adopt_person} of the journey that came in by the door (KnownHere)
var region: MatterRegion
var registry: MatterRegistry
var mview
var bubble
var arrival_director: OpeningArrivalDirector = null
var pc: PlayerController
# local_slot: int = 0 is inherited from res://scenes/dungeon/dungeon.gd
var hud
var menu
var prefs
var input_binder: InputBinder
var panel: DialoguePanel
var sound_bank: SoundBank
var audio_bridge: WorldAudioBridge
var caption_layer: CanvasLayer
var caption_strip: CaptionStrip
var world_hud: WorldHudOrchestrator
var notice_feed: NoticeFeed
var game_session: GameSession
var autosave_manager: AutosaveManager
var quest_log: PlayerQuestLog
var item_ledger: ItemLedger
var crafting_data: CraftingData
var saves_root := AutosaveManager.DEFAULT_SAVES_ROOT
var world_id := "sunken_flagon_inn"
var auto_save_timer_enabled := true
var last_quicksave_result: Dictionary = {}
var last_quickload_result: Dictionary = {}
var spell := 0
var strong_door := {}
var load_ms := {}
var _region_ms := 0
var _inn_save_adapter: _InnSaveAdapter
var _last_calendar_tick := -1
var _world_modal_suppressed := false
var _help_before_world_modal := false
var hearth_activities: InnHearthActivities = null
var _activity_modal_suppressed := false
var _help_before_activity_modal := false
var patron_tales_gear: InnPatronTalesAndGear = null
var _tales_modal_suppressed := false
var _help_before_tales_modal := false
var _torn_down := false
## WS2: set when the Flagon was entered through Belorgard's tavern door (RealmLauncher.enter_interior):
## {interior, minute (the valley's minute of the day), place (the settlement's name)}. Empty for `--scene inn` and F7.
var interior_entry: Dictionary = {}
var _interior_start_tick := -1
var road_minute := -1                 # lane N: the minute of the day a traveller by the signpost's road comes in (-1: none)
## inn-purse: on a door entry, the journey's purse and satchel (JourneyPurse.capture: {slot, coin_cp, ledger}); the
## scene's ledger slot and the player's Person take them in (InnJourneyPurse). Empty for `--scene inn` and F7.
var interior_purse: Dictionary = {}
## The way back out: the threshold the player arrived on (SPAWN_V), turned toward the tunnel (-Z), within this reach.
const INTERIOR_EXIT_REACH_M := 2.0


class _InnSaveAdapter extends RefCounted:
	var _scene_ref: WeakRef

	func _init(p_scene: Node) -> void:
		_scene_ref = weakref(p_scene)

	func save_chunk_tag() -> String:
		return "BUBL"  # l10n: ok (a tag of the save file, or a cause the code reads)

	func save_section_tag() -> String:
		return "PSTR"  # l10n: ok (a tag of the save file, or a cause the code reads)

	func to_dict() -> Dictionary:
		var sc: Node = _scene_ref.get_ref()
		if sc == null or not is_instance_valid(sc):
			return {}
		return sc._serialize_inn_state()

	func from_dict(d: Variant) -> Dictionary:
		var sc: Node = _scene_ref.get_ref()
		if sc == null or not is_instance_valid(sc):
			return {"ok": false, "error": "inn scene no longer valid"}
		if not (d is Dictionary):
			return {"ok": false, "error": "inn snapshot must be a Dictionary"}
		return sc._restore_inn_state(d as Dictionary)
var gibbet_remains: Node3D                       # the gibbet's content.gore variants (presentation, per player)
var gallows_hill_vista: Node3D                   # distant Gallows Hill dark-POI vista (respects content.dark_places)
var kill_y := -4.0                               # m: under the dungeon volume's floor (y 0) = certainly fallen out
var control_nocover := false                     # fall-test controls (see the header); never set in play
var control_nofence := false
var control_norebuild := false
var control_nonet := false
var control_slowbuild := false
var control_noguides := false                    # test controls for the M2 fix gates (test_m2_fixes.gd): no newel
var control_oldspawn := false                    # the 12-10 arrival spot and view (test_followups F4 must FAIL)
var control_oldclose := false                    # negative control `oldclose`: old close-up dialogue camera on speaker
var control_noheadslide := false                 # guides at the stair foot / bodies may stand on heads
var control_oldsettle := false                   # the old debris settle pass (one 33^3 box at once) instead of the queue
var sweep: Node                                  # tests/fall_sweep.gd in --test-sweep mode
var _solid_tab := PackedByteArray()
var _respawns_seen := 0
var talk_scenes := InnTalkScenes.new(self)       # a story's own talks, and whoever speaks first
var talk_npc := 0                                # who the open conversation is with (presentation)
var dialogue_cam: Camera3D                       # the two-shot camera while a conversation is open
var _view_before_talk := &""              # palette id -> 1 if collision-solid (does not sway)
var player_gear: PlayerGear = null               # canonical per-slot equipment authority (A4: no phantom Q axe)
var weapon_loadout: WeaponLoadoutController = null
var _lock_miss_ms := -10000                      # rate limit subtle feedback when lock-on finds no target


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "nodata" in args:
		DataRootT.reset(OS.get_executable_path().get_base_dir().path_join("__missing_data__"))
	var data_err := DataRootT.missing_error()
	if data_err != "" and not ("nofailfast" in args):
		push_error(data_err)
		printerr(data_err)
		set_process(false)
		set_physics_process(false)
		set_process_unhandled_input(false)
		if not headless_mode():
			OS.alert(data_err, "REALM — Missing data folder")
		if lights != null and not lights.is_inside_tree():
			lights.free()
		get_tree().quit(2)
		return
	ProcessPriorityT.raise(args)
	control_nocover = "nocover" in args
	control_nofence = "nofence" in args
	control_norebuild = "norebuild" in args
	control_nonet = "nonet" in args
	control_slowbuild = "slowbuild" in args
	control_noguides = "noguides" in args
	control_noheadslide = "noheadslide" in args
	two_shot_frame_checks = not "oldshot" in args
	control_oldspawn = "oldspawn" in args
	control_oldclose = "oldclose" in args
	control_oldsettle = "oldsettle" in args
	_cli_knob_overrides = parse_knob_args(args)
	_resolve_world_knobs()
	for w: String in config_warnings:
		push_warning("InnEvening config: %s" % w)
	var test_sweep := "--test-sweep" in args or "test-sweep" in args
	if test_sweep:
		auto_local_player = false
	_test_sweep = test_sweep
	_bt = {"t0": Time.get_ticks_msec()}
	_steps = _build_steps()
	if staged_build:
		build_done = false     # the launcher runs build_step() a little at a time (and parks the inn meanwhile)
		return
	while not build_step():
		pass


# ---------- P1 perf: the build in steps ----------
## The inn is built by the steps below, in order. Opened normally (a door with its card, a test) they all run in
## _ready, exactly as before. Built behind play (staged_build, set before the tree: the launcher's Continue and New
## Journey show the valley first and then build the parked inn a few milliseconds a frame) each step is called on its
## own frame; a step that waits for worker threads returns false and is asked again next frame, so nothing blocks.
## build_finished is emitted when the last step is done; the launcher only unparks a finished inn.
signal build_finished
var staged_build := false
var build_done := true
var build_step_ms := {}      # step -> the longest single call (ms), for the perf lane's measurements
var _steps: Array = []       # [name, Callable -> Variant (false = call again next frame)]
var _bt := {}
var _test_sweep := false
var _region_task := -1


## Runs the next step (or the same one again when it is still waiting). True once every step is done.
func build_step() -> bool:
	if _steps.is_empty():
		return true
	var s: Array = _steps[0]
	var lt := Time.get_ticks_usec()
	var r: Variant = (s[1] as Callable).call()
	var ms := (Time.get_ticks_usec() - lt) / 1000.0
	LoadTrace.add(String(s[0]), lt)
	build_step_ms[s[0]] = maxf(float(build_step_ms.get(s[0], 0.0)), ms)
	if not (r is bool and not bool(r)):
		_steps.pop_front()
	if _steps.is_empty() and not build_done:
		build_done = true
		build_finished.emit()
	return _steps.is_empty()


func build_steps_left() -> int:
	return _steps.size()


## P1 perf: the steps left for the door's card (they matter only inside: the critters, the binds, the prefs). The
## world HUD is built behind play now, its pages on first open (PlayerScreensHost) and its bind in parts.
const DOOR_STEPS := ["inn.life_critters", "inn.people_binds", "inn.people_prefs", "inn.ready"]


## P1 perf (round nine): true once the staged build's tiles are added and their shadow soups and caster sets made:
## everything of the inn's that reaches the GPU. Only the collision bodies of "inn.meshes" may be left (physics only,
## built behind play in the usual slices), so the Continue card need not wait for them.
func meshes_drawn() -> bool:
	return staged_past("inn.meshes") or (not _mb.is_empty() and int(_mb.get("phase", 0)) >= 5)


## True when a staged build has done all it does behind play (only the door's steps are left, or none).
func staged_ready() -> bool:
	return _steps.is_empty() or String((_steps[0] as Array)[0]) in DOOR_STEPS


## P1 perf (round eight): true once a staged build is past the named step (it is no longer waiting to run).
## The launcher keeps the Continue card up until "inn.meshes" is past, so the tiles' GPU upload is behind it.
func staged_past(step: String) -> bool:
	for s: Array in _steps:
		if String(s[0]) == step:
			return false
	return true


## Every step left, at once (the door's card is up, or the inn is being dropped): the waits block from here on.
func finish_build() -> void:
	staged_build = false
	while not build_step():
		pass


func _build_steps() -> Array:
	var st: Array = []
	st.append(["inn.generate", func() -> Variant:
		if staged_build and not _generate_ready():
			return false
		_generate()
		_bt["t_gen"] = Time.get_ticks_msec()
		return true])
	st.append(["inn.dress", func() -> void:
		if staged_build:
			DungeonAudio.prefetch()   # P1 perf: the sounds load on workers before the audio step needs them
			_dress_split = true
			_dress_first()           # P1 perf: staged, each piece of the dressing is a step of its own
			return
		_dress()
		_bt["t1"] = Time.get_ticks_msec()])
	for pc: Array in [["inn.dress_butt", _build_butt], ["inn.dress_well", _build_courtyard_well],
			["inn.dress_thatch", _build_tobble_thatch], ["inn.dress_yard", _build_yard_well_thatch]]:
		var f: Callable = pc[1]
		st.append([pc[0], func() -> void:
			if _dress_split:
				f.call()])
	st.append(["inn.dress_gibbet", func() -> void:
		if _dress_split:
			if dark_places_enabled():
				_build_gibbet()
			_bt["t1"] = Time.get_ticks_msec()])
	st.append(["inn.region", func() -> void:
		_region_registry()
		_make_materials()
		if staged_build:         # pure data on a worker; the main thread goes on drawing the valley
			_region_task = WorkerThreadPool.add_task(func() -> void:
				builder.volume.bake_sky()
				_carve_volume(), false, ScreenWords.w("inn.evening.inn_sky_and_carve"))
		else:
			builder.volume.bake_sky()
			_carve_volume()])    # before the tiles mesh: they draw the volume without the live region
	st.append(["inn.carve_wait", func() -> Variant:
		if _region_task >= 0:
			if staged_build and not WorkerThreadPool.is_task_completed(_region_task):
				return false
			LoadTrace.wait_task(_region_task)
			_region_task = -1
		start_visual_tiles()     # P1 perf: the tiles and collision faces mesh on workers under the region
		if staged_build:
			_region_task = WorkerThreadPool.add_task(_finish_region, false, ScreenWords.w("inn.evening.inn_matter_region"))
		else:
			_finish_region()
		return true])
	st.append(["inn.region_wait", func() -> Variant:
		if _region_task >= 0:
			if staged_build and not WorkerThreadPool.is_task_completed(_region_task):
				return false
			LoadTrace.wait_task(_region_task)
			_region_task = -1
		_bt["t2"] = Time.get_ticks_msec()
		return true])
	st.append(["inn.tiles_wait", func() -> Variant:
		return not staged_build or visual_tiles_ready()])
	st.append(["inn.meshes", func() -> Variant:
		mesh_slice_us = 3000 if staged_build else 0     # a share a frame: tiles, soups, caster sets, bodies
		if not build_meshes_step():
			return false
		mesh_slice_us = 0
		_bt["t3"] = Time.get_ticks_msec()
		return true])
	st.append(["inn.environment", _build_environment])
	st.append(["inn.audio", _build_audio])
	st.append(["inn.lights", func() -> void:
		_build_lights()
		_light_the_way_in()])
	st.append(["inn.dust", _build_dust])
	# P1 perf (round seven): the three dungeon NPCs one a step (inn.trader was 60-87 ms in play)
	st.append(["inn.trader", _build_trader_only])
	st.append(["inn.prisoner", _build_prisoner])
	st.append(["inn.priest", _build_priest])
	st.append(["inn.doors", _build_doors])
	st.append(["inn.steam_camera", func() -> void:
		_build_steam()
		_build_camera()])
	st.append(["inn.life", func() -> void:
		# Staged, the valley is on screen: the inn's sky globals are not set now (reenter_interior sets them at the
		# door), and the water, the drips and the critters come on separate frames.
		if not staged_build:
			_build_life()
			return
		_life_split = true
		_life_water()])
	st.append(["inn.life_drips", func() -> void:
		if _life_split:
			_life_drips()])
	st.append(["inn.life_critters", func() -> void:
		if _life_split:
			_life_critters()])
	st.append(["inn.patrons", _build_patrons])
	st.append(["inn.sound_sources", _build_sound_sources])
	st.append(["inn.matter_clone", func() -> void:
		# P1 perf: staged, the matter view's snapshot of the region (a copy and its sky bake) is made on a worker
		if staged_build and region != null:
			var vol: VoxelVolume = region.volume
			var pal: VoxelPalette = builder.pal
			var out: Array = [null, -1]
			var reg := region
			_clone_job = {"out": out, "task": WorkerThreadPool.add_task(func() -> void:
				var c := ViewT.CollisionStreamT.copy_of(vol, pal)
				c.bake_sky()
				out[1] = 1 if ViewT.clone_matches(reg, c) else 0   # round five: the mesh check off the main thread
				out[0] = c, false, ScreenWords.w("inn.evening.inn_matter_clone"))}])
	st.append(["inn.matter_view", func() -> Variant:
		if not _clone_job.is_empty():
			if staged_build and not WorkerThreadPool.is_task_completed(int(_clone_job["task"])):
				return false
			WorkerThreadPool.wait_for_task_completion(int(_clone_job["task"]))
			_pre_clone = (_clone_job["out"] as Array)[0]
			_pre_clone_ok = int((_clone_job["out"] as Array)[1])
			_clone_job = {}
		_stream_split = staged_build
		_build_matter_view()
		return true])
	st.append(["inn.matter_stream", func() -> void:
		if _stream_split:
			_build_matter_stream()])
	st.append(["inn.matter_view_wait", func() -> Variant:
		if staged_build and not mview.bind_done():
			return false
		if not mview.bind_wait:
			mview.bind_wait = true
			mview.bind_done()
			while not mview.bind_done():
				OS.delay_usec(500)
		_bt["t4"] = Time.get_ticks_msec()
		return true])
	st.append(["inn.p.bubble", _build_bubble])
	st.append(["inn.p.npcs", func() -> Variant:
		if not _npcs_staged:
			return true          # spawned in _build_bubble (not staged)
		if _npc_queue.is_empty() and bubble.npcs.is_empty():
			_npc_queue = bubble.npc_ids()
		while not _npc_queue.is_empty():
			bubble.spawn_npc(int(_npc_queue.pop_front()), _mat_voxel, _mat_glow)
			if staged_build:
				break            # one regular a frame
		return _npc_queue.is_empty()])
	st.append(["inn.p.npcs_done", func() -> void:
		if _npcs_staged:
			_bubble_npcs_done(true)])
	st.append(["inn.p.to_collision", func() -> void:
		bubble.settle_legacy = control_oldsettle
		_sync_interior_clock()
		bubble.people_hold = is_interior()
		mview.stream.lockstep = is_interior() and not control_slowbuild   # TM09: the room's collision by sim frame, not by worker finish
		_col_split = staged_build
		if not _col_split:
			_build_audio_bridge()
			_start_collision()])
	st.append(["inn.p.audio_bridge", func() -> void:
		if _col_split:
			_build_audio_bridge()])
	st.append(["inn.p.start_collision", func() -> void:
		if _col_split:
			_start_collision()])
	# P1 perf (round six): was one step, inn.p.to_hearth, 88 ms in play; now three, each timed on its own
	st.append(["inn.p.to_hearth", _edge_walls])
	st.append(["inn.p.stair_ramp", _build_stair_ramp])
	st.append(["inn.p.hearth_activities", func() -> void:
		_build_hearth_activities(not staged_build)])
	st.append(["inn.p.hearth_visuals", func() -> Variant:
		if not staged_build or hearth_activities == null or not is_instance_valid(hearth_activities):
			return true
		return hearth_activities.build_next_station_visual()])
	st.append(["inn.p.to_tales_gear", func() -> void:
		_build_patron_tales_gear(not staged_build)])
	st.append(["inn.p.tales_gear_visuals", func() -> Variant:
		# P1 perf (round five): staged, the stations' visuals one a frame (all at once was 80-100 ms behind play)
		if not staged_build or patron_tales_gear == null or not is_instance_valid(patron_tales_gear):
			return true
		return patron_tales_gear.build_next_station_visual()])
	# P1 perf (round seven): the player's body and controller, then the session and autosave (was one 73-81 ms step)
	st.append(["inn.people", func() -> void:
		if auto_local_player:
			_blp_join_body()])
	# P1 perf (round ten): the player's controller (camera, input, arrival view) a frame after the body
	st.append(["inn.people_control", func() -> void:
		if auto_local_player:
			_blp_join_control()])
	st.append(["inn.people_session", func() -> void:
		if auto_local_player:
			_blp_join_session()])
	st.append(["inn.people_audio", func() -> void:
		if auto_local_player:
			_blp_audio()])
	st.append(["inn.people_hud", func() -> void:
		if auto_local_player:
			_blp_talk_hud()])
	st.append(["inn.people_menu", func() -> void:
		if auto_local_player:
			_blp_menu()])
	st.append(["inn.people_whud_data", func() -> void:
		if auto_local_player:
			_blp_world_hud_data()])
	st.append(["inn.people_whud_node", func() -> void:
		if auto_local_player:
			_blp_world_hud_node()])
	st.append(["inn.people_whud_parts", func() -> bool:
		# P1 perf (first-look, round six): staged, the world HUD's parts one a step (was all in people_whud_node)
		if world_hud == null or not is_instance_valid(world_hud):
			return true
		return world_hud.build_step()])
	st.append(["inn.people_whud_bind", func() -> void:
		if auto_local_player:
			_blp_world_hud_bind()])
	st.append(["inn.people_whud_rest", func() -> bool:
		# the world HUD's theme, soundscape and season ribbon, one a step (staged: bind_world deferred them)
		if world_hud == null or not is_instance_valid(world_hud):
			return true
		if not staged_build:
			world_hud.finish_deferred_bind_all()
			return true
		return not world_hud.finish_deferred_bind()])
	st.append(["inn.people_binds", func() -> void:
		if auto_local_player:
			_blp_binds()])
	st.append(["inn.people_prefs", func() -> void:
		if auto_local_player:
			_blp_finish()])
	st.append(["inn.ready", func() -> void:
		if _test_sweep:
			sweep = load("res://scenes/inn/tests/fall_sweep.gd").new()
			sweep.name = "FallSweep"
			sweep.set("scene", self)
			sweep.set("quit_when_done", true)
			add_child(sweep)
		var now := Time.get_ticks_msec()
		var t0 := int(_bt["t0"])
		load_ms = {generate = int(_bt["t1"]) - t0, region = int(_bt["t2"]) - int(_bt["t1"]),
			world_mesh = int(_bt["t3"]) - int(_bt["t2"]), set = int(_bt["t4"]) - int(_bt["t3"]),
			people = now - int(_bt["t4"]), total = now - t0}
		print("InnEvening: ready in %d ms %s" % [load_ms.total, load_ms])])
	if staged_build:   # the door's steps last (the critters only matter inside; nothing before them needs them)
		var play: Array = st.filter(func(s: Array) -> bool: return not (String(s[0]) in DOOR_STEPS))
		var door: Array = st.filter(func(s: Array) -> bool: return String(s[0]) in DOOR_STEPS)
		st = play + door
	return st


## The generate step's input: the volume prefetched on a worker (Dungeon.prefetch_generate) has finished. Staged
## with no prefetch running, one is started here, so even a cold cache never blocks a frame.
func _generate_ready() -> bool:
	if not use_disk_cache:
		return true
	if _gen_pre.is_empty():
		prefetch_generate(_ensure_scene_config())
	return WorkerThreadPool.is_task_completed(int(_gen_pre["task"]))


func _exit_tree() -> void:
	prepare_for_teardown()


func prepare_for_teardown() -> void:
	if _torn_down:
		return
	_torn_down = true
	if mview != null and is_instance_valid(mview) and mview.get("stream") != null:
		var st = mview.get("stream")
		if st != null and st.has_method(&"finish"):
			st.finish()
	if audio_bridge != null and is_instance_valid(audio_bridge):
		audio_bridge.detach_all()
	if caption_strip != null and is_instance_valid(caption_strip):
		caption_strip.unbind()
		caption_strip.clear_captions()
	if sound_bank != null and is_instance_valid(sound_bank):
		sound_bank.set_ambience(&"", 0.0)
		sound_bank.set_music(&"", 0.0)
		sound_bank.unbridge_all_material_audio()
	if world_hud != null and is_instance_valid(world_hud):
		world_hud.close_screens()
		world_hud.set_dev_console_open(false)
		if hud != null and is_instance_valid(hud):
			var pr: Variant = hud.get("_prompt")
			var cr: Variant = hud.get("_cross")
			if pr is Control:
				world_hud.unregister_hud_prompt(pr as Control)
			if cr is Control:
				world_hud.unregister_hud_prompt(cr as Control)
	if autosave_manager != null:
		autosave_manager.clear_slot_blockers(local_slot)
	if hearth_activities != null and is_instance_valid(hearth_activities):
		var cb_open := Callable(self, &"_on_hearth_activity_opened")
		var cb_close := Callable(self, &"_on_hearth_activity_closed")
		if hearth_activities.activity_opened.is_connected(cb_open):
			hearth_activities.activity_opened.disconnect(cb_open)
		if hearth_activities.activity_closed.is_connected(cb_close):
			hearth_activities.activity_closed.disconnect(cb_close)
		hearth_activities.prepare_for_teardown()
		if hearth_activities.get_parent() != null:
			hearth_activities.get_parent().remove_child(hearth_activities)
		hearth_activities.free()
	hearth_activities = null
	_activity_modal_suppressed = false
	if patron_tales_gear != null and is_instance_valid(patron_tales_gear):
		var cb_tg_open := Callable(self, &"_on_patron_tales_gear_opened")
		var cb_tg_close := Callable(self, &"_on_patron_tales_gear_closed")
		if patron_tales_gear.station_opened.is_connected(cb_tg_open):
			patron_tales_gear.station_opened.disconnect(cb_tg_open)
		if patron_tales_gear.station_closed.is_connected(cb_tg_close):
			patron_tales_gear.station_closed.disconnect(cb_tg_close)
		patron_tales_gear.prepare_for_teardown()
		if patron_tales_gear.get_parent() != null:
			patron_tales_gear.get_parent().remove_child(patron_tales_gear)
		patron_tales_gear.free()
	patron_tales_gear = null
	_tales_modal_suppressed = false
	BarkLabel.set_all_visible(true)


## Optional launcher hook to apply session configuration (e.g. saves_root / world_id) before _ready().
func apply_session_config(cfg: Dictionary) -> void:
	road_minute = int(cfg.get("road_minute", -1))
	if cfg.has("saves_root") and String(cfg["saves_root"]).strip_edges() != "":
		saves_root = String(cfg["saves_root"]).strip_edges()
	if cfg.has("world_id"):
		var clean_wid := AutosaveManager.sanitize_world_id(String(cfg["world_id"]))
		if clean_wid != "":
			world_id = clean_wid
	if String(cfg.get("via", "")) == "door":
		interior_entry = {
			"interior": String(cfg.get("interior", "sunken_flagon")),
			"minute": int(cfg.get("interior_minute", -1)),
			"day_tick": int(cfg.get("interior_day_tick", -1)),
			"place": String(cfg.get("local_place", "")),
		}
		if cfg.get("journey_purse") is Dictionary and not (cfg["journey_purse"] as Dictionary).is_empty():
			interior_purse = (cfg["journey_purse"] as Dictionary).duplicate(true)   # inn-purse: the journey's purse


func _is_automated_test_run() -> bool:
	var user_args := OS.get_cmdline_user_args()
	if headless_mode() or ("--capture" in user_args) or ("--test-sweep" in user_args) or ("test-sweep" in user_args):
		return true
	var cmd_args := OS.get_cmdline_args()
	return "--script" in cmd_args or "-s" in cmd_args


# ------------------------------------------------------------------ set dressing (before meshing)

func dark_places_enabled() -> bool:
	return float(resolved_knobs().get("content.dark_places", 1.0)) > 0.0


## The dressing every way in shares, staged or not: the strong door, Wendel's chair beside the hearth, the sooted mouth.
## (The staged build took only the door from here after a merge, and the chair stood before the fire again.)
func _dress_first() -> void:
	_stamp_strong_door()
	_shift_armchair()
	_soot_the_mouth()


func _dress() -> void:
	_dress_first()
	_build_butt()
	_build_courtyard_well()
	_build_tobble_thatch()
	_build_yard_well_thatch()
	if dark_places_enabled():
		_build_gibbet()


## Guest room 3's leaf as voxels in the doorway (DoorBuilder's own leaf, so it looks the same as its neighbours).
func _stamp_strong_door() -> void:
	for spot: Dictionary in builder.anchors.doors:
		if int(spot.get("number", 0)) == STRONG_DOOR_NO and spot.get("style", &"") == &"guest":
			strong_door = spot
	if strong_door.is_empty():
		push_warning("InnEvening: guest door %d not found" % STRONG_DOOR_NO)
		return
	var w: int = strong_door.w
	var h: int = strong_door.h
	var hinge: Vector3 = strong_door.hinge
	var along: Vector3i = strong_door.along
	var leaf := DoorBuilder.new(builder.pal).build(w, h, STRONG_DOOR_NO, &"guest", false)
	var iron: Array = builder.pal.groups[&"iron"]
	var timber: Array = builder.pal.groups[&"dtimber"]
	var hz := int(floor(hinge.z))
	var x0 := int(round(hinge.x))
	var y0 := int(hinge.y)
	var lo := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var hi := -lo
	for i in w:
		for j in h:
			for k in range(1, DoorBuilder.THICK):     # the two plank layers only: a boarded strongroom door (no ledges or studs)
				var v := leaf.get_voxel(i, j, k)
				if v == 0:
					continue
				if iron.has(v):
					v = timber[(i + j) % timber.size()]     # wooden straps and pegs: the whole leaf can burn through
				var x := x0 + (i + 1) * along.x if along.x != 0 else x0
				var z := hz + 1 - k if along.x != 0 else hz      # boards toward the room, studs on the balcony face
				var p := Vector3i(x, y0 + j, z)
				builder.volume.set_voxel(p.x, p.y, p.z, v)
				lo = lo.min(p)
				hi = hi.max(p)
	strong_door.cells_lo = lo
	strong_door.cells_hi = hi


## Round nine: the fire burns in the firebox, on the hearth's own logs under the spit, and the mouth that frames it is
## soot-dark (round five's basket stood in the mouth itself, and from the door its flame seemed to float before the
## chimney's lit stone). The flame sits a little south of the hearth's middle, where the line from the doorway clears
## the north jamb and the back of Wendel's chair (moved north for it, InnLayout.CHAIR_SHIFT_Z). It is lit in `_light_the_way_in`.
const HEARTH_FIRE_V := Vector3(DungeonInn.LO.x - 5.5, DungeonBuilder.FY + 4.0, DungeonInn.HEARTH_Z + 7.0)
const SOOT_DEPTH := 3                  # voxels of soot into each face of the mouth (jambs, lintel, hearthstone sides)

func _soot_the_mouth() -> void:
	var vol := builder.volume
	var x0 := DungeonInn.LO.x
	var zc := DungeonInn.HEARTH_Z
	var fy := DungeonBuilder.FY
	var open := func(x: int, y: int, z: int) -> bool:
		return x >= x0 and x < x0 + 12 and absi(z - zc) < 18 and y >= fy and y < fy + 28 - maxi(0, absi(z - zc) - 13)
	for x in range(x0, x0 + 12):
		for y in range(fy, fy + 32):
			for z in range(zc - 22, zc + 22):
				if open.call(x, y, z) or vol.get_voxel(x, y, z) == 0:
					continue
				var near := false
				for k in range(1, SOOT_DEPTH + 1):
					if open.call(x, y - k, z) or open.call(x, y, z - k) or open.call(x, y, z + k):
						near = true
						break
				if near:
					vol.set_voxel(x, y, z, builder.pal.ppick(&"drock", x, y, z, 4.0))


## Wendel's armchair, as the reference builds it (DungeonKit.armchair), carried to the side of the hearth: where it stood,
## its back hid the fire's mouth from everyone who came in.
func _shift_armchair() -> void:
	var o := Vector3i(DungeonInn.LO.x + 26, DungeonBuilder.FY, DungeonInn.HEARTH_Z - 34)
	var vol := builder.volume
	var cells := {}
	for x in range(o.x, o.x + 14):
		for y in range(o.y, o.y + 26):
			for z in range(o.z, o.z + 14):
				var v := vol.get_voxel(x, y, z)
				if v != 0:
					cells[Vector3i(x + InnLayout.CHAIR_SHIFT, y, z + InnLayout.CHAIR_SHIFT_Z)] = v
					vol.set_voxel(x, y, z, 0)
	for c: Vector3i in cells:
		vol.set_voxel(c.x, c.y, c.z, cells[c])


## A water butt by the bar's south end: a plank tub the region fills with water (the bucket source).
func _build_butt() -> void:
	var lo := BUTT
	var hi := BUTT + Vector3i(11, 10, 11)
	var plank: Array = builder.pal.groups[&"dplank"]
	var iron: Array = builder.pal.groups[&"iron"]
	for y in range(lo.y, hi.y + 1):
		for z in range(lo.z, hi.z + 1):
			for x in range(lo.x, hi.x + 1):
				var wall := x == lo.x or x == hi.x or z == lo.z or z == hi.z or y == lo.y
				if not wall:
					builder.volume.set_voxel(x, y, z, 0)
					continue
				var hoop := y == lo.y + 2 or y == hi.y - 2
				builder.volume.set_voxel(x, y, z, iron[0] if hoop else plank[(x + z) % plank.size()])


## A stone courtyard well in the NW alcove of the inn (live MatterSim water source, < 6 m from spawn).
func _build_courtyard_well() -> void:
	var lo := WELL_LO
	var hi := WELL_LO + Vector3i(11, 9, 11)
	var stone: Array = builder.pal.groups[&"dcobble"]
	var timber: Array = builder.pal.groups[&"dtimber"]
	for y in range(lo.y, hi.y + 1):
		for z in range(lo.z, hi.z + 1):
			for x in range(lo.x, hi.x + 1):
				var rim := x == lo.x or x == hi.x or z == lo.z or z == hi.z or y == lo.y
				if not rim:
					builder.volume.set_voxel(x, y, z, 0)
					continue
				builder.volume.set_voxel(x, y, z, stone[(x + y + z) % stone.size()])
	# Two low timber windlass posts & cross-bar on the east/west curb sides (well below the notice board).
	for px: int in [lo.x, hi.x]:
		for y in range(hi.y + 1, hi.y + 10):
			builder.volume.set_voxel(px, y, lo.z + 5, timber[1])
	for x in range(lo.x, hi.x + 1):
		builder.volume.set_voxel(x, hi.y + 8, lo.z + 5, timber[2])


## Tobble the thatcher's dry straw sheaves beside the north wall + eaves bundles over the entry lintel
## (real MatterSim "thatch" painted in _make_region, < 5 m from spawn).
func _build_tobble_thatch() -> void:
	var straw: Array = builder.pal.groups.get(&"canvas", builder.pal.groups[&"dplank"])
	var lo := THATCH_LO
	var hi := THATCH_LO + Vector3i(11, 7, 7)
	for y in range(lo.y, hi.y + 1):
		for z in range(lo.z, hi.z + 1):
			for x in range(lo.x, hi.x + 1):
				if y == hi.y and (x == lo.x or x == hi.x):
					continue
				builder.volume.set_voxel(x, y, z, straw[(x + y + z) % straw.size()])
	# Overhead eaves thatch tucked neatly above the doorway lintel (FY+50..FY+53, well above head height).
	for y in range(DungeonBuilder.FY + 50, DungeonBuilder.FY + 54):
		for z in range(397, 403):
			for x in range(180, 220):
				builder.volume.set_voxel(x, y, z, straw[(x + y + z) % straw.size()])


## Matching outdoor stone yard well & golden thatched shelter roof on the west side of the hall yard
## outside Tunnel C: clearly visible in the doorway vista toward Gallows Hill without blocking any F2 ray.
func _build_yard_well_thatch() -> void:
	var lo := YARD_WELL_LO
	var hi := YARD_WELL_LO + Vector3i(11, 9, 11)
	var stone: Array = builder.pal.groups[&"dcobble"]
	var timber: Array = builder.pal.groups[&"dtimber"]
	var straw: Array = builder.pal.groups.get(&"canvas", builder.pal.groups[&"dplank"])
	for y in range(lo.y, hi.y + 1):
		for z in range(lo.z, hi.z + 1):
			for x in range(lo.x, hi.x + 1):
				var rim := x == lo.x or x == hi.x or z == lo.z or z == hi.z or y == lo.y
				if not rim:
					builder.volume.set_voxel(x, y, z, 0)
					continue
				builder.volume.set_voxel(x, y, z, stone[(x + y + z) % stone.size()])
	for px: int in [lo.x, hi.x]:
		for pz: int in [lo.z, hi.z]:
			for y in range(hi.y + 1, hi.y + 15):
				builder.volume.set_voxel(px, y, pz, timber[1])
	# Pitched golden thatch awning over the yard well.
	for step in 5:
		var y := hi.y + 14 + step
		for z in range(lo.z - 1, hi.z + 2):
			for x in range(lo.x - 1 + step, hi.x + 2 - step):
				builder.volume.set_voxel(x, y, z, straw[(x + y + z) % straw.size()])


## The gibbet: a post, an arm and an iron cage hanging in the hall where tunnel C opens, a slumped skeleton inside.
func _build_gibbet() -> void:
	var timber: Array = builder.pal.groups[&"dtimber"]
	var iron: Array = builder.pal.groups[&"iron"]
	var g := GIBBET
	var ax := GIBBET_ARM
	builder.volume.fill_box(g + Vector3i(-3, 0, -3), g + Vector3i(3, 2, 3), timber[0])
	builder.volume.fill_box(g + Vector3i(-1, 0, -1), g + Vector3i(1, 86, 1), timber[1])
	builder.volume.fill_box(Vector3i(mini(g.x - ax, g.x + 26 * ax), g.y + 84, g.z - 1), Vector3i(maxi(g.x - ax, g.x + 26 * ax), g.y + 86, g.z + 1), timber[2])
	for k in 12:
		builder.volume.set_voxel(g.x + (1 + k) * ax, g.y + 72 + k, g.z, timber[1])
		builder.volume.set_voxel(g.x + (2 + k) * ax, g.y + 72 + k, g.z, timber[1])
	for y in range(g.y + 70, g.y + 84):
		builder.volume.set_voxel(g.x + 22 * ax, y, g.z, iron[0])
	var c0 := Vector3i(mini(g.x + 15 * ax, g.x + 29 * ax), g.y + 34, g.z - 7)
	var c1 := Vector3i(maxi(g.x + 15 * ax, g.x + 29 * ax), g.y + 70, g.z + 7)
	for y in range(c0.y, c1.y + 1):
		for z in range(c0.z, c1.z + 1):
			for x in range(c0.x, c1.x + 1):
				var edge_x := x == c0.x or x == c1.x
				var edge_z := z == c0.z or z == c1.z
				var floor_or_top := y == c0.y or y == c1.y
				var bar := (edge_x and (z - c0.z) % 3 == 0) or (edge_z and (x - c0.x) % 3 == 0) or (edge_x and edge_z)
				if floor_or_top or (bar and (edge_x or edge_z)) or ((y - c0.y) % 12 == 0 and (edge_x or edge_z)):
					builder.volume.set_voxel(x, y, z, iron[0] if (x + y + z) % 5 else iron[mini(1, iron.size() - 1)])


## The gibbet's remains, one node per content.gore level (owner decision 3: every dark POI has off / low / full
## variants). off: the cage hangs empty, its door ajar on the ground below; low: bleached bones slumped in the
## cage; full: the same bones in rotted rags with dark leavings dripped on the flagstones under it. It is a client
## pref, so this is presentation: `set_gibbet_gore` swaps the variant live.
## Where the cage hangs (voxels, its middle): tests and captures look at it.
static func gibbet_cage() -> Vector3:
	return Vector3(GIBBET.x + 22 * GIBBET_ARM, GIBBET.y + 50, GIBBET.z)


## Voxel point dx along the gibbet's arm from the post.
func _ga(dx: float, dy: float, dz: float) -> Vector3:
	return Vector3(GIBBET.x + dx * GIBBET_ARM, GIBBET.y + dy, GIBBET.z + dz)


func _gibbet_skeleton() -> void:
	gibbet_remains = Node3D.new()
	gibbet_remains.name = "GibbetRemains"
	add_child(gibbet_remains)
	var bones := Node3D.new()
	bones.name = "bones"
	gibbet_remains.add_child(bones)
	var sk := SkeletonBuilder.new(&"slumped")
	sk.build()
	var npc := VoxelNpc.new()
	npc.setup(sk.parts(), _mat_voxel, _mat_glow)
	npc.position = vpos(_ga(22, 35, -2))
	npc.rotation.y = PI if GIBBET_ARM < 0 else 0.0
	bones.add_child(npc)
	var full := Node3D.new()
	full.name = "full"
	gibbet_remains.add_child(full)
	var rag := StandardMaterial3D.new()
	rag.albedo_color = Color("#3b3024")
	rag.roughness = 0.95
	var stain := StandardMaterial3D.new()
	stain.albedo_color = Color("#2a120c")
	stain.roughness = 0.6
	# rags hanging off the bones and through the bars
	for r: Array in [[_ga(20, 44, -3), Vector3(6, 9, 1)], [_ga(24, 40, 2), Vector3(5, 12, 1)],
			[_ga(16, 30, 1), Vector3(1, 8, 3)], [_ga(27, 31, -4), Vector3(2, 7, 1)],
			[_ga(21, 27, 0), Vector3(3, 14, 2)], [_ga(24, 29, -2), Vector3(2, 10, 1)]]:      # through the cage floor
		_box_at(full, r[0], r[1], rag)
	# dark leavings on the floor under the cage, and a trail of them out from under it onto the open flags between
	# the post and tunnel C, where the view from the inn door lands (the cage hangs over the hall's stair, which hid
	# the old pool under it: BACKLOG M2 follow-up, capture 13)
	for d: Array in [[_ga(22, 0.1, 0), Vector3(14, 0.2, 10)], [_ga(19, 0.12, 5), Vector3(6, 0.2, 5)],
			[_ga(26, 0.12, -6), Vector3(4, 0.2, 3)]] + LEAVINGS.map(func(e: Array) -> Array: return [_ga(e[0].x, e[0].y, e[0].z), e[1]]):
		_box_at(full, d[0], d[1], stain)
	# what dropped through the cage floor and was dragged out by the crows: a rag-wrapped bundle and a few bones
	for r: Array in [[_ga(6, 1.5, 20), Vector3(7, 3, 5)], [_ga(9, 1.0, 25), Vector3(4, 2, 3)]]:
		_box_at(full, r[0], r[1], rag)
	var bone := StandardMaterial3D.new()
	bone.albedo_color = Color("#cfc6ad")
	bone.roughness = 0.8
	for r: Array in [[_ga(4, 0.6, 16), Vector3(6, 1.2, 1.2)], [_ga(11, 0.6, 21), Vector3(1.2, 1.2, 5)], [_ga(3, 1.2, 26), Vector3(3, 2.4, 3)]]:
		_box_at(full, r[0], r[1], bone)
	var empty := Node3D.new()
	empty.name = "off"
	gibbet_remains.add_child(empty)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("#3d3a38")
	iron.roughness = 0.7
	_box_at(empty, _ga(7, 1, 18), Vector3(13, 1, 10), iron)    # the cage door, fallen and kicked out onto the open flags
	set_gibbet_gore("low")


## The full-gore floor leavings in front of the post, toward tunnel C (voxel centre and size, along the arm). Tests
## check that the inn door sees them.
const LEAVINGS := [[Vector3(5, 0.1, 18), Vector3(12, 0.2, 9)], [Vector3(10, 0.12, 24), Vector3(6, 0.2, 7)],
		[Vector3(3, 0.12, 22), Vector3(5, 0.2, 5)], [Vector3(13, 0.12, 12), Vector3(4, 0.2, 4)]]


static func leavings_points() -> Array:
	var out := []
	for d: Array in LEAVINGS:
		var v: Vector3 = d[0]
		out.append(Vector3(GIBBET.x + v.x * GIBBET_ARM, GIBBET.y + v.y, GIBBET.z + v.z))
	return out


func _box_at(parent: Node3D, voxel_center: Vector3, voxel_size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = voxel_size * S
	bm.material = mat
	mi.mesh = bm
	mi.position = vpos(voxel_center)
	parent.add_child(mi)


func set_gibbet_gore(level: String) -> void:
	if gibbet_remains == null:
		return
	gibbet_remains.get_node("bones").visible = level != "off"
	gibbet_remains.get_node("full").visible = level == "full"
	gibbet_remains.get_node("off").visible = level == "off"


## Atmospheric Gallows Hill ridge silhouette & iron beacon beyond the gibbet in the hall vista
## (strictly gated by content.dark_places > 0; placed behind z=262 so F2 leavings rays stay 100% clear).
func _build_gallows_hill_vista() -> void:
	if not dark_places_enabled():
		return
	gallows_hill_vista = Node3D.new()
	gallows_hill_vista.name = "GallowsHillVista"
	add_child(gallows_hill_vista)
	var hill_mat := StandardMaterial3D.new()
	hill_mat.albedo_color = Color("#1d1a1f")
	hill_mat.roughness = 0.96
	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color("#2c2a30")
	iron_mat.roughness = 0.65
	var lantern_mat := StandardMaterial3D.new()
	lantern_mat.albedo_color = Color("#d9a85c")
	lantern_mat.emission_enabled = true
	lantern_mat.emission = Color("#d98b3c")
	lantern_mat.emission_energy_multiplier = 1.6
	# Dark weathered rise & stark distant cross-beam framing Gallows Hill down tunnel C.
	_box_at(gallows_hill_vista, Vector3(198.0, DungeonBuilder.FY + 6.0, 224.0), Vector3(34.0, 12.0, 14.0), hill_mat)
	_box_at(gallows_hill_vista, Vector3(198.0, DungeonBuilder.FY + 44.0, 228.0), Vector3(2.2, 68.0, 2.2), iron_mat)
	_box_at(gallows_hill_vista, Vector3(192.0, DungeonBuilder.FY + 76.0, 228.0), Vector3(16.0, 2.2, 2.2), iron_mat)
	_box_at(gallows_hill_vista, Vector3(186.0, DungeonBuilder.FY + 68.0, 228.0), Vector3(2.5, 4.0, 2.5), lantern_mat)


# ------------------------------------------------------------------ the live region

func _make_region() -> void:
	_carve_region()
	_finish_region()


## P1 perf: the region's voxels are copied out of the world volume and carved from it here, on the main thread and
## BEFORE the visual tiles mesh the volume (they must see it carved, as they always did); the MatterRegion itself is
## made from the copy by _finish_region, which touches only its own data (a worker may run it).
var _region_buf := PackedByteArray()
var _region_t0 := 0


func _carve_region() -> void:
	_region_registry()
	_carve_volume()


func _region_registry() -> void:
	_region_t0 = Time.get_ticks_msec()
	registry = MatterRegistry.new().load_all()
	# magic.fire_spread_rate (owner decision 8): how readily built fuel catches from its neighbours in the Bubble
	fire_spread_applied = float(resolved_knobs().get("magic.fire_spread_rate", 1.0))
	registry.scale_fire_spread(fire_spread_applied)


## The volume part of the carve: pure data (a worker may run it).
func _carve_volume() -> void:
	var lo := REGION_LO
	var size := REGION_HI - REGION_LO
	var ws := builder.volume.get_size()
	var data := builder.volume.get_data()
	var buf := PackedByteArray()
	for y in size.y:
		for z in size.z:
			var base := ws.x * ((lo.z + z) + ws.z * (lo.y + y)) + lo.x
			buf.append_array(data.slice(base, base + size.x))
	data = PackedByteArray()
	builder.volume.fill_box(lo, REGION_HI - Vector3i.ONE, 0)
	_region_buf = buf


func _finish_region() -> void:
	var lo := REGION_LO
	var size := REGION_HI - REGION_LO
	var buf := _region_buf
	_region_buf = PackedByteArray()
	var vol := VoxelVolume.new()
	vol.create(size)
	builder.pal.apply_to(vol)
	vol.set_data(buf)
	vol.bake_sky()
	region = MatterRegion.new()
	region.origin = lo
	region.voxel_offset = OFF
	region.create_from_local(vol, builder.pal, registry)
	region.focus_radius_m = 24.0
	# Water in the butt and courtyard well (liquids are sim-only), plus dry MatterSim thatch for Tobble's sheaves.
	var bl := BUTT + Vector3i(1, 1, 1) - lo
	region.paint_box(0, bl, bl + Vector3i(9, 7, 9), "water", false)
	var wl := WELL_LO + Vector3i(1, 1, 1) - lo
	region.paint_box(0, wl, wl + Vector3i(9, 6, 9), "water", false)
	var tl := THATCH_LO - lo
	region.paint_box(0, tl, tl + Vector3i(11, 6, 7), "thatch", false)
	var el := Vector3i(180, DungeonBuilder.FY + 50, 397) - lo
	region.paint_box(0, el, el + Vector3i(39, 3, 5), "thatch", false)
	region.settle(30)
	_region_ms = Time.get_ticks_msec() - _region_t0


## Parses `--knob key=val` or `--knob=key=val` CLI user args into a raw overrides Dictionary.
static func parse_knob_args(args: PackedStringArray) -> Dictionary:
	var out := {}
	var i := 0
	while i < args.size():
		var a := String(args[i])
		var spec := ""
		if a == "--knob" and i + 1 < args.size():
			spec = String(args[i + 1])
			i += 2
		elif a.begins_with("--knob="):
			spec = a.substr(7)
			i += 1
		else:
			i += 1
			continue
		var eq := spec.find("=")
		if eq > 0:
			out[spec.substr(0, eq).strip_edges()] = spec.substr(eq + 1).strip_edges()
	return out


static func _ensure_knob_schema() -> void:
	if not _knob_schema_cache.is_empty():
		return
	var s: Variant = PeopleData.data("config/schema.json")
	if not (s is Dictionary):
		return
	for k: Dictionary in (s as Dictionary).get("knobs", []):
		_knob_schema_cache[String(k["key"])] = k
	var aliases: Variant = (s as Dictionary).get("requested_aliases", {})
	if aliases is Dictionary:
		for ak in aliases:
			_knob_aliases_cache[String(ak)] = String(aliases[ak])


## Validates and coerces knob overrides against data/config/schema.json (unknown keys and bad enums are skipped with
## warnings; numeric values are clamped to schema hard bounds).
static func validate_knob_overrides(raw: Dictionary, warnings_out: Array = []) -> Dictionary:
	_ensure_knob_schema()
	var out := {}
	for raw_key in raw:
		var key := String(raw_key)
		if _knob_aliases_cache.has(key):
			key = String(_knob_aliases_cache[key])
		if not _knob_schema_cache.has(key):
			warnings_out.append(ScreenWords.w("inn.evening.unknown_knob_ignored", {"key": key}))
			continue
		var def: Dictionary = _knob_schema_cache[key]
		var typ := String(def.get("type", ""))
		var val: Variant = raw[raw_key]
		match typ:
			"bool":
				if val is bool:
					out[key] = val
				elif val is String:
					var ls := (val as String).to_lower()
					if ls in ["true", "1", "yes", "on"]:
						out[key] = true
					elif ls in ["false", "0", "no", "off"]:
						out[key] = false
					else:
						warnings_out.append(ScreenWords.w("inn.evening.invalid_bool_for", {"key": key, "val": str(val)}))
				else:
					warnings_out.append(ScreenWords.w("inn.evening.invalid_bool_for", {"key": key, "val": str(val)}))
			"float":
				var ok_f := false
				var fv := 0.0
				if val is float or val is int:
					fv = float(val)
					ok_f = true
				elif val is String and (val as String).is_valid_float():
					fv = float(val)
					ok_f = true
				if not ok_f or is_nan(fv) or is_inf(fv):
					warnings_out.append(ScreenWords.w("inn.evening.invalid_float_for", {"key": key, "val": str(val)}))
					continue
				var rng: Variant = def.get("range", null)
				if rng is Array and (rng as Array).size() == 2:
					var lo := float(rng[0])
					var hi := float(rng[1])
					if fv < lo or fv > hi:
						warnings_out.append(ScreenWords.w("inn.evening.clamped_from_to", {"key": key, "fv": str(fv), "lo": str(lo), "hi": str(hi)}))
						fv = clampf(fv, lo, hi)
				out[key] = fv
			"int":
				var ok_i := false
				var iv := 0
				if val is int:
					iv = int(val)
					ok_i = true
				elif val is float and is_equal_approx(val, roundf(val)):
					iv = int(roundf(val))
					ok_i = true
				elif val is String and (val as String).is_valid_int():
					iv = int(val)
					ok_i = true
				if not ok_i:
					warnings_out.append(ScreenWords.w("inn.evening.invalid_int_for", {"key": key, "val": str(val)}))
					continue
				var rng_i: Variant = def.get("range", null)
				if rng_i is Array and (rng_i as Array).size() == 2:
					var lo_i := int(rng_i[0])
					var hi_i := int(rng_i[1])
					if iv < lo_i or iv > hi_i:
						warnings_out.append(ScreenWords.w("inn.evening.clamped_from_to_2", {"key": key, "iv": int(iv), "lo_i": lo_i, "hi_i": hi_i}))
						iv = clampi(iv, lo_i, hi_i)
				out[key] = iv
			"enum":
				var sv := String(val)
				var opts: Array = def.get("options", [])
				var unavail: Array = def.get("unavailable", [])
				if sv in opts and not (sv in unavail):
					out[key] = sv
				else:
					warnings_out.append(ScreenWords.w("inn.evening.invalid_enum_for_options", {"key": key, "sv": sv, "opts": opts}))
			"set":
				var items: Array = []
				if val is Array:
					items = val
				elif val is String:
					for tok in (val as String).split(",", false):
						items.append(tok.strip_edges())
				else:
					warnings_out.append(ScreenWords.w("inn.evening.invalid_set_for", {"key": key, "val": str(val)}))
					continue
				var opts_s: Array = def.get("options", [])
				var unavail_s: Array = def.get("unavailable", [])
				var clean: Array = []
				var bad := false
				for it in items:
					var s_it := String(it)
					if not (s_it in opts_s) or (s_it in unavail_s):
						warnings_out.append(ScreenWords.w("inn.evening.invalid_set_item_for", {"key": key, "s_it": s_it}))
						bad = true
						break
					if not (s_it in clean):
						clean.append(s_it)
				if not bad:
					out[key] = clean
			_:
				out[key] = val
	return out


## Programmatic hook to merge world config overrides before the scene enters the tree.
func apply_config_overrides(overrides: Dictionary) -> void:
	for key in overrides:
		config_overrides[key] = overrides[key]
	_resolved_knobs.clear()
	_validated_overrides.clear()


func _resolve_world_knobs() -> void:
	config_warnings.clear()
	var merged := {}
	for key in knob_overrides:
		merged[key] = knob_overrides[key]
	for key in config_overrides:
		merged[key] = config_overrides[key]
	for key in _cli_knob_overrides:
		merged[key] = _cli_knob_overrides[key]
	_validated_overrides = validate_knob_overrides(merged, config_warnings)
	_resolved_knobs = PeopleData.knob_defaults()
	for key in _validated_overrides:
		_resolved_knobs[key] = _validated_overrides[key]


## The world's knobs as the Bubble's store will hold them: schema defaults + validated overrides.
func resolved_knobs() -> Dictionary:
	if _resolved_knobs.is_empty():
		_resolve_world_knobs()
	return _resolved_knobs.duplicate(true)


func _build_matter_view() -> void:
	mview = ViewT.new()
	mview.name = "MatterView"
	mview.col_root = Node3D.new()
	mview.col_root.name = "RegionCollision"
	add_child(mview.col_root)
	add_child(mview)
	mview.mat_voxel.set_shader_parameter(&"conditions", 0.0)
	mview.mat_voxel.set_shader_parameter(&"sky_floor", 0.5)
	mview.mat_glow.set_shader_parameter(&"energy", 2.4)
	mview.pal_for_clone = builder.pal             # WS9b: tiles rebuilt on workers from a snapshot (inn_matter_view.gd)
	mview.pre_clone = _pre_clone                  # P1 perf: made on a worker by the staged build (inn.matter_clone)
	mview.pre_clone_ok = _pre_clone_ok if _pre_clone != null else -1
	_pre_clone = null
	_pre_clone_ok = -1
	mview.caster_sets = light_caster_sets
	mview.bind_wait = not staged_build     # P1 perf: staged, the first tiles are polled (inn.matter_view_wait)
	mview.bind(region)
	mview.no_rebuild = control_norebuild
	if not staged_build:
		_build_matter_stream()


## P1 perf: the region's collision stream (a copy of its volume), a step of its own when staged.
func _build_matter_stream() -> void:
	mview.make_stream(builder.pal)
	mview.stream.disabled_fence = control_nofence
	mview.stream.delay_ms = 1500 if control_slowbuild else 0


## The region's collision: the chunks round the spawn, the door and every regular first (built in parallel before
## anyone moves), the rest nearest-first in the background (InnMatterView.stream; the Bubble attaches them).
func _start_collision() -> void:
	if control_nocover:
		push_warning("InnEvening: CONTROL nocover - the inn region is drawn without collision")
		return
	var t0 := Time.get_ticks_msec()
	var pts := [vpos(SPAWN_V), vpos(DOOR_IN_V)]
	for id: int in bubble.npcs:
		pts.append((bubble.npcs[id] as Node3D).global_position)
	var n: int
	if control_slowbuild:
		n = mview.stream.build_near([vpos(SPAWN_V)], 0)   # control: only the spawn's own chunk before the first frame
	else:
		n = mview.stream.build_near(pts, 1)
	mview.stream.start_background([vpos(SPAWN_V)])
	print("InnEvening: region collision for %d of %d chunks near the spawn and the regulars in %d ms; the rest in the background" % [
		n, mview.stream.total(), Time.get_ticks_msec() - t0])


## The inn stair is reference content with 6-voxel risers (docs/SCALE.md §9: over the body's 4-voxel step-up, so it
## could only be climbed by jumping; the fall sweep walked up it 0/6). A walking ramp of collision lies along its
## noses, one slab per tread (40.6 degrees, under the body's 50-degree floor limit): the stair is walked up and down.
## A slab is there only while its tread is: a tread that burns away takes its slab with it (no phantom stair).
const RAMP_X := Vector2i(DungeonInn.STAIR_X + 3, DungeonInn.STAIR_X + DungeonInn.STAIR_W - 3)
var _ramp: Array = []                            # per tread: [StaticBody3D, tread cells lo, hi]
var _ramp_t := 0.0


func _build_stair_ramp() -> void:
	var zf := DungeonInn.BALC_Z - 70
	var w := float(RAMP_X.y - RAMP_X.x)
	for st in range(1, 11):
		var nose := Vector2(zf + (st - 1) * 7, DungeonBuilder.FY + st * 6)    # (z, y) of the tread's front top edge
		var foot := nose - Vector2(7, 6)
		var mid := (nose + foot) * 0.5
		var along := (nose - foot)
		var ang := atan2(along.y, along.x)
		var body := StaticBody3D.new()
		body.name = "StairRamp%d" % st
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(w, 1.0, along.length() + 0.4) * S
		cs.shape = sh
		# the slab's top face on the nose line: its centre half a voxel under it
		var n := Vector3(0, cos(ang), -sin(ang))
		cs.position = vpos(Vector3((RAMP_X.x + RAMP_X.y) * 0.5, mid.y, mid.x)) - n * 0.5 * S
		cs.rotation = Vector3(-ang, 0, 0)
		body.add_child(cs)
		add_child(body)
		var lo := Vector3i(RAMP_X.x, DungeonBuilder.FY + st * 6 - 1, int(nose.x))
		_ramp.append([body, lo, lo + Vector3i(RAMP_X.y - RAMP_X.x - 1, 0, 6), true])
	if not control_noguides:
		_build_stair_guides()


## The newel posts' caps at the stair foot overhang the way in at head height (FY+24..25, reference content: SCALE H1
## wants 30 over the disc at a stair foot). A body walking straight at the stair off-centre (lateral offset 8 to 10 of
## the 26-wide stair) met a cap with its head, the step-up found no room, and it stood there (M2 verifier: 36 of 55
## walks). Two guide boards of collision, one in front of each post at 45 degrees, slide such a body in toward the
## middle (like a flared bottom step), so it arrives under the treads where the head clears both caps.
const STAIR_GUIDE := 6                           # voxels each guide reaches out (along x and z) from its cap's corner
var stair_guides: Array = []


func _build_stair_guides() -> void:
	var zf := DungeonInn.BALC_Z - 70                # the first tread's nose; the caps' front face is zf - 4
	var cap_z := zf - 4
	var inner := [Vector2(DungeonInn.STAIR_X + 3.5, cap_z), Vector2(DungeonInn.STAIR_X + DungeonInn.STAIR_W - 3.5, cap_z)]
	for side in 2:
		var sgn := -1.0 if side == 0 else 1.0      # west guide reaches -x, east guide +x
		var a: Vector2 = inner[side]                # (x, z): just inside the cap's inner corner
		var b2 := a + Vector2(sgn * STAIR_GUIDE, -STAIR_GUIDE)
		var mid := (a + b2) * 0.5
		var body := StaticBody3D.new()
		body.name = "StairGuide%d" % side
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(1.0, 30.0, a.distance_to(b2)) * S
		cs.shape = sh
		cs.position = vpos(Vector3(mid.x, DungeonBuilder.FY + 15.0, mid.y))
		cs.rotation = Vector3(0, atan2(b2.x - a.x, b2.y - a.y), 0)
		body.add_child(cs)
		add_child(body)
		stair_guides.append(body)


## Physics step (the Bubble's collision step): a slab follows its tread (twice a second).
func stair_ramp_step(delta: float) -> void:
	_ramp_t += delta
	if _ramp_t < 0.5:
		return
	_ramp_t = 0.0
	for r: Array in _ramp:
		var lo: Vector3i = r[1]
		var hi: Vector3i = r[2]
		var n := 0
		var solid := 0
		for z in range(lo.z, hi.z + 1, 2):
			for x in range(lo.x, hi.x + 1, 2):
				n += 1
				if solid_v(Vector3i(x, lo.y, z)):
					solid += 1
		var on := solid * 10 >= n * 6
		if on != bool(r[3]):
			r[3] = on
			var body: StaticBody3D = r[0]
			body.collision_layer = 1 if on else 0
	# a guide stands while its newel post's cap does (a burnt post takes its guide with it)
	var cap_y := DungeonBuilder.FY + 24
	var cap_z := DungeonInn.BALC_Z - 72
	for side in stair_guides.size():
		var x := DungeonInn.STAIR_X + 1 if side == 0 else DungeonInn.STAIR_X + DungeonInn.STAIR_W - 2
		var gb: StaticBody3D = stair_guides[side]
		gb.collision_layer = 1 if solid_v(Vector3i(x, cap_y, cap_z)) else 0


func stair_ramp_enabled() -> int:
	var k := 0
	for r: Array in _ramp:
		k += 1 if bool(r[3]) else 0
	return k


## Invisible walls just outside the dungeon volume's four sides (nothing walks off the edge of the world).
func _edge_walls() -> void:
	var body := StaticBody3D.new()
	body.name = "EdgeWalls"
	body.collision_layer = 1
	body.collision_mask = 0
	var x0 := OFF.x * S
	var x1 := (DungeonBuilder.NX + OFF.x) * S
	var z0 := OFF.z * S
	var z1 := (DungeonBuilder.NZ + OFF.z) * S
	var y0 := kill_y - 16.0
	var y1 := DungeonBuilder.NY * S + 20.0
	var cy := (y0 + y1) * 0.5
	var hy := y1 - y0
	for bx: Array in [[Vector3(x0 - 0.5, cy, (z0 + z1) * 0.5), Vector3(1.0, hy, z1 - z0 + 2.0)],
			[Vector3(x1 + 0.5, cy, (z0 + z1) * 0.5), Vector3(1.0, hy, z1 - z0 + 2.0)],
			[Vector3((x0 + x1) * 0.5, cy, z0 - 0.5), Vector3(x1 - x0 + 2.0, hy, 1.0)],
			[Vector3((x0 + x1) * 0.5, cy, z1 + 0.5), Vector3(x1 - x0 + 2.0, hy, 1.0)]]:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = bx[1]
		cs.shape = sh
		cs.position = bx[0]
		body.add_child(cs)
	add_child(body)


## The world's box (world metres) for the safety net.
func world_box() -> AABB:
	return AABB(vpos(Vector3.ZERO) + Vector3(0, kill_y - 1.0, 0), Vector3(DungeonBuilder.NX, 0, DungeonBuilder.NZ) * S + Vector3(0, DungeonBuilder.NY * S - kill_y + 1.0, 0))


## A collision-solid voxel at a world voxel (the live region inside its box, the dungeon volume elsewhere). This is
## what is DRAWN, independent of the physics shapes: the fall test and the safety net judge bodies against it.
func solid_v(c: Vector3i) -> bool:
	if c.x < 0 or c.z < 0 or c.y < 0 or c.x >= DungeonBuilder.NX or c.z >= DungeonBuilder.NZ or c.y >= DungeonBuilder.NY:
		return false
	var id := 0
	if region != null and c.x >= REGION_LO.x and c.y >= REGION_LO.y and c.z >= REGION_LO.z and c.x < REGION_HI.x and c.y < REGION_HI.y and c.z < REGION_HI.z:
		var l := c - REGION_LO
		id = region.volume.get_voxel(l.x, l.y, l.z)
	else:
		id = builder.volume.get_voxel(c.x, c.y, c.z)
	if id == 0:
		return false
	if _solid_tab.is_empty():
		_solid_tab.resize(256)
		_solid_tab.fill(1)
		var e: Array = builder.pal.get("_entries")
		for i in range(1, mini(256, e.size())):
			_solid_tab[i] = 1 if float(e[i][1]) <= 0.0 else 0
	return _solid_tab[id] == 1


## Why a body's feet at `pos` are out of the world ("" = they are not): 0.5 m or more inside solid voxels (its
## centre column), or no solid voxel at all under it (it dropped out of the volume).
func out_of_world(pos: Vector3) -> String:
	var v := pos / S - OFF
	var x := floori(v.x)
	var z := floori(v.z)
	var fy := floori(v.y + 0.05)
	if x < 0 or z < 0 or x >= DungeonBuilder.NX or z >= DungeonBuilder.NZ:
		return "outside the world"  # l10n: ok (a tag of the save file, or a cause the code reads)
	# sunk: the four voxels above the feet are solid (a body that dropped through a floor with no collision onto
	# the solid under it is a quarter metre or more inside it; 0.5 m missed a body sunk into the inn's 8-voxel slab)
	var inside := 0
	for y in range(fy + 1, fy + 5):
		if solid_v(Vector3i(x, y, z)):
			inside += 1
	if inside >= 4:
		return ScreenWords.w("inn.evening.sunk_0_25_m_into_solid_voxels")
	for y in range(mini(fy, DungeonBuilder.NY - 1), -1, -1):
		if solid_v(Vector3i(x, y, z)):
			return ""
	return ScreenWords.w("inn.evening.no_floor_under_it_out_of_the")


## A respawn spot still has a floor under it (it may have burned away since it was remembered).
func has_floor(pos: Vector3) -> bool:
	var v := pos / S - OFF
	var x := floori(v.x)
	var z := floori(v.z)
	var fy := floori(v.y + 0.05)
	for y in range(fy, fy - 4, -1):
		if solid_v(Vector3i(x, y, z)):
			return true
	return false


# ------------------------------------------------------------------ overrides of the dungeon's set

## The innkeeper is a living RigActor now (Marta); the trader, prisoner and goblin priest stay as they were.
func _build_trader() -> void:
	_build_trader_only()
	_build_prisoner()
	_build_priest()


func _build_trader_only() -> void:
	var t := TraderBuilder.new(builder.pal)
	t.build()
	var tp := t.parts()
	tp.cues = [[&"trader_hum", 12.0, 26.0]]
	_place_npc(tp, builder.anchors.trader)


func _build_prisoner() -> void:
	var pr := PrisonerBuilder.new(builder.pal)
	pr.build()
	var pp := pr.parts()
	pp.voice = &"prisoner_mutter"
	pp.cues = [[&"bars_rattle", 18.0, 40.0], [&"cough", 12.0, 30.0]]
	_place_npc(pp, builder.anchors.prisoner)


func _build_priest() -> void:
	var gp := GoblinPriestBuilder.new(builder.pal)
	gp.build()
	var gpp := gp.parts()
	gpp.voice = &"goblin_prayer"
	gpp.cues = [[&"page_turn", 7.0, 15.0], [&"goblin_grumble", 14.0, 30.0]]
	_place_npc(gpp, builder.anchors.priest)


## The seated patrons are the living cast now; the crypt's dead stay, and one more hangs in the gibbet when dark_places > 0.
func _build_patrons() -> void:
	for spot: Dictionary in builder.anchors.get("skeletons", []):
		var sk := SkeletonBuilder.new(spot.pose)
		sk.build()
		_place_npc(sk.parts(), spot)
	if dark_places_enabled():
		_gibbet_skeleton()
		_build_gallows_hill_vista()


## Every door but the strongroom's swings (that one is voxels in the region).
func _build_doors() -> void:
	var db := DoorBuilder.new(builder.pal)
	for spot: Dictionary in builder.anchors.doors:
		if spot == strong_door:
			continue
		var door := DungeonDoor.new()
		door.setup(spot, db, _mat_voxel, vpos(spot.hinge))
		add_child(door)
		door.swung.connect(func(open: bool, locked: bool) -> void:
			_audio.play(&"door_locked" if locked else (&"door_open" if open else &"door_close"), door.handle_position(), -2.0))
		_doors.append(door)


func _build_walker() -> void:
	pass


func player_position() -> Vector3:
	if pc != null and pc.cam != null:
		return pc.cam.global_position
	return _cam.global_position if _cam else Vector3.ZERO


# ------------------------------------------------------------------ people

func _build_bubble() -> void:
	bubble = BubbleT.new()
	bubble.name = "InnBubble"
	add_child(bubble)
	bubble.spawn_at = vpos(OLD_SPAWN_V if control_oldspawn else ARRIVE_V) + Vector3(0, 0.05, 0)
	bubble.door_at = vpos(DOOR_IN_V) + Vector3(0, 0.05, 0)
	if _resolved_knobs.is_empty():
		_resolve_world_knobs()
	bubble.setup(self, region, registry, _validated_overrides)
	if mview != null:
		mview.watch_magic(bubble.magic)      # his spell is seen to fly and to burst, as in the valley: also on the bench it did not get past
	arrival_director = bubble.arrival_director
	arrival_director.place = String(interior_entry.get("place", ""))
	bubble.doors = _doors
	bubble.strongbox_at = vpos(STRONGBOX_V) + Vector3(0, 0.5, 0)
	var marta: int = bubble.store.person_by_key(&"marta")
	var tobble: int = bubble.store.person_by_key(&"tobble")
	bubble.props["takings"] = {pos = bubble.strongbox_at, kind = "strongbox", owner = marta, taken = false, label = ScreenWords.w("inn.evening.martas_strongbox")}
	var hearth_v: Vector3 = builder.anchors.hearth[0] if not (builder.anchors.hearth as Array).is_empty() else Vector3(116.0, DungeonBuilder.FY + 3.0, float(DungeonInn.HEARTH_Z))
	bubble.props["hearth"] = {pos = vpos(hearth_v + Vector3(8.0, 2.0, 0.0)), kind = "hearth", owner = marta, taken = true, label = ScreenWords.w("inn.evening.the_inn_hearth")}
	bubble.props["well"] = {pos = vpos(Vector3(WELL_LO) + Vector3(5.5, 6.0, 5.5)), kind = "well", owner = marta, taken = true, label = ScreenWords.w("inn.evening.the_courtyard_well")}
	bubble.props["thatch"] = {pos = vpos(Vector3(THATCH_LO) + Vector3(5.5, 4.0, 3.5)), kind = "thatch", owner = tobble, taken = true, label = ScreenWords.w("inn.evening.tobbles_thatch_sheaves")}
	if not strong_door.is_empty():
		var a: Vector3i = strong_door.cells_lo - REGION_LO
		# one air layer on the room side: MatterWatch reads fully solid bottom rows as a sill, and a boarded
		# leaf is solid in every row
		var b: Vector3i = strong_door.cells_hi - REGION_LO + Vector3i(0, 0, 1)
		bubble.watch.watch_opening(&"strongroom_door", a, b, marta)
		bubble.props["strongroom_door"] = {pos = Vector3.ZERO, kind = "door", owner = marta, taken = true, label = ScreenWords.w("inn.evening.the_strongroom_door")}
		bubble.watch.watch_footprint(&"inn", Vector3i(0, 0, 0), REGION_HI - REGION_LO - Vector3i.ONE, marta, 6)
	bubble.fire.add_water_source(region.cell_to_world(Vector3(BUTT - REGION_LO) + Vector3(6, 8, 6)), vpos(BUTT_STAND_V))
	bubble.fire.add_water_source(region.cell_to_world(Vector3(WELL_LO - REGION_LO) + Vector3(6, 7, 6)), vpos(WELL_STAND_V))
	bubble.stair_foot = vpos(STAIR_FOOT_V)
	bubble.stair_top = vpos(STAIR_TOP_V)
	bubble.deck_y = vpos(Vector3(0, DungeonInn.DECK_Y, 0)).y
	if staged_build:
		_npcs_staged = true      # P1 perf: the regulars come one a step (inn.p.npcs), then _bubble_npcs_done
		return
	bubble.spawn_npcs(_mat_voxel, _mat_glow)
	_bubble_npcs_done(false)


var _npc_queue: Array = []
var _npcs_staged := false
var _life_split := false
var _clone_job := {}
var _pre_clone: VoxelVolume = null
var _pre_clone_ok := -1                    # P1 perf: the clone worker's mesh check (1 / 0), -1 when not run
var _dress_split := false
var _col_split := false
var _stream_split := false


func _bubble_npcs_done(refresh: bool) -> void:
	if refresh:
		bubble.refresh_schedule(true)
	for id: int in bubble.npcs:
		var n: RigActor = bubble.npcs[id]
		n.hit_taken.connect(func(info: Dictionary) -> void: _gore(n, info))
		n.noise.connect(func(kind: StringName, at: Vector3) -> void: _actor_noise(kind, at))


func _build_audio_bridge() -> void:
	var was_muted := AudioServer.is_bus_mute(0)
	sound_bank = SoundBankT.new()
	sound_bank.name = "SoundBank"
	add_child(sound_bank)
	sound_bank.setup()
	audio_bridge = AudioBridgeT.new()
	audio_bridge.name = "WorldAudioBridge"
	add_child(audio_bridge)
	audio_bridge.setup(sound_bank, null, local_slot, 0x5EED)
	if bubble != null:
		if bubble.magic != null:
			audio_bridge.attach_magic(bubble.magic)
		if bubble.watch != null:
			audio_bridge.attach_matter_watch(bubble.watch)
		for id: int in bubble.npcs:
			var n: RigActor = bubble.npcs[id]
			audio_bridge.attach_actor(n, "humanoid", "flesh", _surface_for_actor)
	if was_muted or headless_mode():
		AudioServer.set_bus_mute(0, true)


func _surface_for_actor(_actor: RigActor, at: Vector3) -> int:
	if builder == null or builder.pal == null:
		return VoxelPalette.Surface.WOOD
	var vf := at / S - OFF + Vector3(0.0, -0.5, 0.0)
	var c := Vector3i(floori(vf.x), floori(vf.y), floori(vf.z))
	var id := 0
	if region != null and c.x >= REGION_LO.x and c.y >= REGION_LO.y and c.z >= REGION_LO.z and c.x < REGION_HI.x and c.y < REGION_HI.y and c.z < REGION_HI.z:
		var l := c - REGION_LO
		id = region.volume.get_voxel(l.x, l.y, l.z)
		if id == 0 and l.y > 0:
			id = region.volume.get_voxel(l.x, l.y - 1, l.z)
	elif c.x >= 0 and c.y >= 0 and c.z >= 0 and c.x < DungeonBuilder.NX and c.y < DungeonBuilder.NY and c.z < DungeonBuilder.NZ:
		id = builder.volume.get_voxel(c.x, c.y, c.z)
		if id == 0 and c.y > 0:
			id = builder.volume.get_voxel(c.x, c.y - 1, c.z)
	if id == 0:
		return VoxelPalette.Surface.WOOD
	return builder.pal.surface_of(id)


static func _ensure_screen_actions() -> void:
	PlayerController._ensure_actions()      # keys come from data/input/actions.json, nowhere else


func _build_local_player() -> void:
	_blp_join()
	_blp_audio()
	_blp_talk_hud()
	_blp_menu()
	_blp_world_hud()
	_blp_binds()
	_blp_finish()


## P1 perf: _build_local_player in four parts, so the staged build can run them on separate frames.
var _blp_p := {}
var _blp_controlled := false


func _blp_join() -> void:
	_blp_join_body()
	_blp_join_control()
	_blp_join_session()


func _blp_join_body() -> void:
	prefs = PrefsT.load_prefs(local_slot)
	input_binder = InputBinder.new(true)
	input_binder.load_slot(local_slot)
	input_binder.sync_from_client_prefs(local_slot, prefs.store)
	input_binder.apply_slot_to_input_map(local_slot)
	_ensure_screen_actions()
	var lt := Time.get_ticks_usec()
	var p: Dictionary = bubble.join_player(local_slot, local_name, ScreenWords.w("inn.evening.a_road_stained_cloak_and_a"), _mat_voxel, _mat_glow, Vector3.INF, local_preset, local_journey, String(interior_purse.get("tie_partner", "*")))
	LoadTrace.add("inn.people_join_player", lt)
	var kv: Node = FlagonDoor.launcher_of(self) if is_interior() else null      # cloud X rank: the Flagon's people know who he is
	var pv: Variant = kv.get(&"_parked_valley") if kv != null else null
	_lodge_in_the_town()
	if pv is LivingValley and is_instance_valid(pv):
		ValleyRegard.mark((pv as LivingValley).session, local_slot, bubble.store, int(p.person))
	var a: RigActor = p.actor
	a.rotation.y = OLD_SPAWN_YAW if control_oldspawn else SPAWN_YAW
	a.face_yaw = a.rotation.y
	_blp_p = p


func _blp_join_control() -> void:
	var p: Dictionary = _blp_p
	if _blp_controlled:
		return
	_blp_controlled = true
	var a: RigActor = p.actor
	pc = bubble.host.add_controller(a, local_slot, true, {
		"combat.style": prefs.combat_style,
		"prefs_store": prefs.store,
		"input_binder": input_binder,
	})
	pc.host_owns_weapon_swap = true
	if pc.lock != null:
		pc.lock.add_provider(Callable(self, &"_lock_on_candidates"))
	pc.lock_on_missed.connect(_on_lock_on_missed)
	bubble.players[local_slot].source = pc.source     # one CommandSource (one client_seq) per slot
	pc.cam.make_current()
	if prefs.camera == "third_person":
		pc.set_view(&"tp")
	if not control_oldspawn:
		ArrivalViewT.start(pc, self)
	a.hit_taken.connect(func(info: Dictionary) -> void: _gore(a, info))
	a.noise.connect(func(kind: StringName, at: Vector3) -> void: _actor_noise(kind, at))
	_blp_p = p


func _blp_join_session() -> void:
	var p: Dictionary = _blp_p
	# Unified GameSession + AutosaveManager + shared per-slot NoticeFeed (zero singletons)
	var safe_wid := AutosaveManager.sanitize_world_id(world_id)
	world_id = safe_wid if safe_wid != "" else "sunken_flagon_inn"
	game_session = GameSession.new(0x5EED, world_id, true)
	game_session.config_overrides = _validated_overrides.duplicate(true)
	game_session.ironman = bool(_validated_overrides.get("combat.permadeath", false))
	game_session.join_slot(int(p.person), int(bubble.store.settlement_id), local_slot)
	_inn_save_adapter = _InnSaveAdapter.new(self)
	game_session.register_subsystem("inn_state", _inn_save_adapter)
	notice_feed = game_session.notice_feed
	autosave_manager = AutosaveManager.new(prefs.store, saves_root, true)
	_blp_p = p


func _blp_audio() -> void:
	var a: RigActor = _blp_p.actor

	# Attach local player RigActor + CaptionStrip onto WorldAudioBridge / SoundBank
	if audio_bridge == null or sound_bank == null:
		_build_audio_bridge()
	audio_bridge.attach_actor(a, "humanoid", "flesh", _surface_for_actor)
	caption_layer = CanvasLayer.new()
	caption_layer.name = "CaptionLayer"
	caption_layer.layer = 18
	add_child(caption_layer)
	caption_strip = CaptionStripT.new()
	caption_strip.name = "CaptionStrip"
	caption_strip.player_slot = local_slot
	caption_strip.set_anchors_preset(Control.PRESET_FULL_RECT)
	caption_layer.add_child(caption_strip)
	audio_bridge.attach_caption_strip(caption_strip, local_slot)
	# Restrain CaptionStrip's panel StyleBox to a compact bottom-center strip so bark captions never occlude 3D play.
	var cs_panel: Variant = caption_strip.get("_panel")
	if cs_panel is PanelContainer:
		var cs_sb := StyleBoxFlat.new()
		cs_sb.bg_color = Color(0.08, 0.06, 0.05, 0.78)
		cs_sb.border_color = Color(0.66, 0.54, 0.32, 0.72)
		cs_sb.set_border_width_all(1)
		cs_sb.set_corner_radius_all(2)
		cs_sb.content_margin_left = 18
		cs_sb.content_margin_right = 18
		cs_sb.content_margin_top = 8
		cs_sb.content_margin_bottom = 8
		(cs_panel as PanelContainer).add_theme_stylebox_override("panel", cs_sb)


func _blp_talk_hud() -> void:
	var p: Dictionary = _blp_p
	panel = DialoguePanel.new()
	panel.player_id = int(p.person)
	panel.bind_input(input_binder, local_slot)
	add_child(panel)
	panel.choice_selected.connect(func(npc: int, choice: String) -> void:
		var turned := talk_scenes.turn_page(npc, choice, _offered)      # the page's own rows (TalkMenu)
		if not turned.is_empty():
			_show_talk(turned)
			return
		if _scene_choice(npc, choice):              # a story's own rows (TalkScenes)
			return
		if choice == ValleyStories.ASK_ID:          # cloud MQ: "Anyone need a hand?" of the innkeeper in her own house
			_show_talk(_with_room(ValleyStories.inn_answer(self, npc)))
			return
		if choice.begins_with(ValleyErrandTalk.PREFIX):   # cloud MQ: a resident's errand, asked or answered at her bar
			_show_talk(_with_room(ValleyErrandTalk.inn_answer(self, npc, choice)))
			return
		if choice.begins_with(FlagonRoom.ASK):
			_room_choice(choice)
			return
		send(&"dialogue_choice", {"npc": npc, "choice": choice}))
	bubble.dialogue_response.connect(func(pid: int, resp: Dictionary) -> void:
		if pid == int(p.person):
			_show_talk(_usual_talk(resp)))
	hud = HudT.new()
	hud.text_scale = float(prefs.get_pref("accessibility.text_size")) if prefs != null else 1.0      # the player's, as in the valley
	hud.scene = self
	add_child(hud)
	panel.bottom_px = get_viewport().get_visible_rect().size.y - hud.bars_top    # never over the bars
	panel.sits_low = true                                                       # which leave for the talk (hud.dialogue_open)
	if FlagonDoor.launcher_of(self) != null:
		bubble.taken_out.connect(_taken_out)
	bubble.caption.connect(func(t: String, k: String) -> void:
		# "(Pip: sing)" is a cue for the figure, which acts it; only what reads as prose goes into the log.
		if not (k == "tell" and t.begins_with("(")):
			hud.add_caption(t, k))
	bubble.bark_shown.connect(func(sid: int, t: String, pri: int, _at: Vector3) -> void:
		var speaker_name: String = bubble.store.first_name(sid)
		var said := BarkLabel.spoken(t)
		bubble.float_barks = true
		if t.contains("*"):
			var line := BarkLabel.told(speaker_name, t)
			if line != "":
				hud.add_caption(line, "bark")
			bubble.float_barks = said != ""
			return
		# One written copy of a bark: the caption pill when bark captions are on, else the room log (P4 ui).
		var pill := sound_bank != null and sound_bank.emit_bark_caption(local_slot, &"bark_npc", said, speaker_name, SoundBank.BUS_VOICE)
		bubble.float_barks = not pill
		if not pill:
			hud.add_caption("%s: %s" % [speaker_name, said], "bark"))
	panel.visibility_changed.connect(func() -> void:
		if panel.visible and is_inn_activity_open():
			action_close_inn_activity()
		if panel.visible and is_inn_tales_gear_open():
			action_close_inn_tales_gear()
		hud.dialogue_open(panel.visible)
		_dialogue_camera(panel.visible)
		if panel.visible:
			BarkLabel.set_all_visible(false)
		elif (menu == null or not menu.visible) and not is_inn_activity_open() and not is_inn_tales_gear_open():
			BarkLabel.set_all_visible(true))


func _blp_menu() -> void:
	menu = MenuT.new()
	menu.scene = self
	menu.bind_prefs_store(prefs.store, local_slot, input_binder)
	add_child(menu)
	menu.visibility_changed.connect(_on_pause_menu_visibility_changed)


func _blp_world_hud() -> void:
	_mount_world_hud(_blp_p)


func _blp_world_hud_data() -> void:
	_mwh_data(_blp_p)


func _blp_world_hud_node() -> void:
	_mwh_node()


func _blp_world_hud_bind() -> void:
	_mwh_bind(_blp_p)


func _blp_binds() -> void:
	_bind_hearth_activities(_blp_p)
	_bind_patron_tales_gear(_blp_p)


func _blp_finish() -> void:
	var p: Dictionary = _blp_p
	_sync_inn_gear_and_loadout()
	_apply_prefs()
	# the hook was captioned at join, before this HUD existed: pin it (with the dusk line) where tells can't push it
	_realm_day0 = bubble.store.day_of(bubble.store.tick)
	hud.pin_opening([String(p.opening.get("hook", "")), OpeningArrivalDirector.arrival_line(
		int(bubble.store.tick), realm_date(), InnPresenter.patrons(bubble.store).size())])
	if arrival_director != null:
		verify_arrival_landmarks(local_slot)
		hud.set_arrival_horizon(arrival_director.horizon_prompt_for(local_slot))
		arrival_director.horizon_changed.connect(func(sl: int, prompt_d: Dictionary) -> void:
			if sl == local_slot and hud != null and is_instance_valid(hud):
				hud.set_arrival_horizon(prompt_d))
	# the Bubble stands the body on the floor on its first physics frame (InnBubble.place_on_floor) and the safety
	# net watches it from then on (a respawn shows a caption)
	bubble.net.label = "InnEvening"


## Verifies Gallows Hill dark-POI sight-line (respecting content.dark_places) from `from_eye`.
func dark_poi_sightline_status(from_eye: Vector3 = Vector3.INF) -> Dictionary:
	var enabled := dark_places_enabled()
	var eye := from_eye if from_eye != Vector3.INF else door_eye()
	var cage_w := vpos(gibbet_cage())
	var vista_present := gibbet_remains != null and is_instance_valid(gibbet_remains) and gibbet_remains.visible
	var hill_present := gallows_hill_vista != null and is_instance_valid(gallows_hill_vista) and gallows_hill_vista.visible
	if not enabled:
		return {
			"dark_places_enabled": false,
			"visible": vista_present or hill_present,
			"los_clear": false,
			"suppressed": not vista_present and not hill_present,
			"name": ScreenWords.w("inn.evening.gallows_hill"),
			"dist_m": snappedf(eye.distance_to(cage_w), 0.01),
		}
	var los_clear := false
	if is_inside_tree() and get_world_3d() != null:
		var q := PhysicsRayQueryParameters3D.create(eye, cage_w, 1)
		if pc != null and pc.actor != null:
			q.exclude = [pc.actor.get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		los_clear = hit.is_empty() or (hit.position as Vector3).distance_to(cage_w) < 1.2
	return {
		"dark_places_enabled": true,
		"visible": vista_present and hill_present,
		"los_clear": los_clear,
		"suppressed": false,
		"name": ScreenWords.w("inn.evening.gallows_hill"),
		"dist_m": snappedf(eye.distance_to(cage_w), 0.01),
	}


## Reports distances and live MatterSim cell counts for interactive arrival props (hearth, well, thatch).
func matter_prop_distances(from_pos: Vector3 = Vector3.INF) -> Dictionary:
	var origin: Vector3 = from_pos if from_pos != Vector3.INF else ((bubble.spawn_at as Vector3) if bubble != null else vpos(SPAWN_V))
	var out := {}
	if bubble == null or region == null:
		return out
	# Hearth cells: wood/ember around the west firebox
	var hearth_lo := Vector3i(DungeonInn.LO.x - 10, DungeonBuilder.FY, DungeonInn.HEARTH_Z - 12) - REGION_LO
	var hearth_hi := Vector3i(DungeonInn.LO.x + 2, DungeonBuilder.FY + 10, DungeonInn.HEARTH_Z + 12) - REGION_LO
	var hearth_cells := _count_region_materials(hearth_lo, hearth_hi, ["wood", "thatch", "fire", "char"])
	var well_cnt: Dictionary = region.count_box(WELL_LO - REGION_LO, WELL_LO - REGION_LO + Vector3i(11, 9, 11))
	var well_cells := int(well_cnt.get("liquid", 0))
	var thatch_cells := _count_region_materials(THATCH_LO - REGION_LO, THATCH_LO - REGION_LO + Vector3i(11, 7, 7), ["thatch"])
	for pid: String in ["hearth", "well", "thatch"]:
		if not bubble.props.has(pid):
			continue
		var p: Dictionary = bubble.props[pid]
		var ppos: Vector3 = p.get("pos", origin)
		var dist: float = origin.distance_to(ppos)
		var cells := hearth_cells if pid == "hearth" else (well_cells if pid == "well" else thatch_cells)
		out[pid] = {
			"id": pid,
			"label": String(p.get("label", pid)),
			"pos": ppos,
			"dist_m": snappedf(dist, 0.01),
			"within_100m": dist < OpeningArrivalDirector.MATTER_PROP_MAX_DIST_M,
			"material_cells": cells,
		}
	return out


func _count_region_materials(lo: Vector3i, hi: Vector3i, mat_names: Array) -> int:
	if region == null or region.sim == null:
		return 0
	var sz: Vector3i = region.volume.get_size()
	var x0 := clampi(lo.x, 0, sz.x - 1)
	var y0 := clampi(lo.y, 0, sz.y - 1)
	var z0 := clampi(lo.z, 0, sz.z - 1)
	var x1 := clampi(hi.x, 0, sz.x - 1)
	var y1 := clampi(hi.y, 0, sz.y - 1)
	var z1 := clampi(hi.z, 0, sz.z - 1)
	var n := 0
	for y in range(y0, y1 + 1):
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				var m: int = region.sim.get_cell(Vector3i(x, y, z))
				if m != 0 and region.sim.get_material_name(m) in mat_names:
					n += 1
	return n


## The eye at the inn door (the threshold the player arrived on, SPAWN_V, in tunnel C in line with the gibbet): where
## OPENING.md section 4 asks the gallows to be seen from. The arrival spot (bubble.spawn_at, ARRIVE_V) is inside the
## room and is not the door.
func door_eye() -> Vector3:
	return vpos(SPAWN_V) + Vector3(0.0, 1.55, 0.0)


func verify_arrival_landmarks(slot: int) -> Dictionary:
	if arrival_director == null or bubble == null or not bubble.players.has(slot):
		return {"ok": false}
	var a: RigActor = bubble.players[slot].actor
	var spawn_p: Vector3 = bubble.spawn_at
	# The gibbet is seen from the inn door (OPENING.md section 4: "visible from the inn door"), not from the arrival
	# spot: since round ten that spot is inside the room, beside the door, and the front wall stands between it and
	# the cage, so pillar 4 could never be verified (session P). The MatterSim props are still measured from the spawn.
	var dark_info := dark_poi_sightline_status(door_eye())
	var props_dict := matter_prop_distances(spawn_p)
	var props_arr: Array = []
	for pid: String in ["hearth", "well", "thatch"]:
		if props_dict.has(pid):
			props_arr.append(props_dict[pid])
	var res := arrival_director.verify_scene_landmarks(slot, a.global_position if a != null else spawn_p, dark_info, props_arr)
	if slot == local_slot and hud != null and is_instance_valid(hud):
		hud.set_arrival_horizon(arrival_director.horizon_prompt_for(slot))
	return res


func _mount_world_hud(p: Dictionary) -> void:
	_mwh_data(p)
	_mwh_node()
	_mwh_bind(p)


## P1 perf: _mount_world_hud in three parts (the staged build runs them on separate frames).
func _mwh_data(p: Dictionary) -> void:
	var setl_id := int(bubble.store.settlement_id)
	var cur_tick := int(bubble.store.tick)
	var hook_txt := String(p.opening.get("hook", ""))

	quest_log = PlayerQuestLog.new()
	quest_log.attach_notice_feed(notice_feed)
	quest_log.ensure_slot(local_slot)
	if hook_txt.strip_edges() != "":
		quest_log.accept_quest(local_slot, {
			"quest_id": "inn_opening_evening",
			"situation_id": 1,
			"quest_kind": "rumour",
			"situation_kind": "evening_at_inn",
			"settlement_id": setl_id,
			"settlement_name": ScreenWords.w("inn.hearth_activities.the_sunken_flagon"),
			"giver_name": ScreenWords.w("inn.hearth_activities.marta_quillfeather"),
			"state": "active",
			"state_token": "open",
			"clock": {"clock_kind": "standard", "days_remaining": 1, "urgency_tier": "calm", "stage": "simmer", "urgency": 0.35},
			"surfaces": {"title": ScreenWords.w("inn.evening.one_evening_at_the_sunken"), "objective": hook_txt},
		}, cur_tick)
	ValleyErrandTalk.sync_inn_quest_log(self)

	crafting_data = CraftingData.new()
	item_ledger = ItemLedger.new(crafting_data, 0x5EED, setl_id, cur_tick)
	item_ledger.join_player(local_slot, int(p.person), local_name, ScreenWords.w("inn.hearth_activities.the_sunken_flagon"), "hearthfolk", 45)
	if is_interior() and not interior_purse.is_empty():   # inn-purse: the journey's purse and satchel, not the inn's
		InnJourneyPurse.of(self).seed_from(interior_purse, item_ledger, bubble.store, int(p.person), local_slot)


func _mwh_node() -> void:
	world_hud = WorldHudT.new()
	world_hud.name = "WorldHudOrchestrator"
	world_hud.player_slot = local_slot
	world_hud.manage_mouse_mode = not headless_mode()
	world_hud.staged_build = staged_build
	add_child(world_hud)


var _realm_day0 := -1


## The day as the realm says it ("the 17th of Ciderfall"): the valley's Chronicle day the door was walked through on,
## moved on by the nights slept here; without a valley (F7, `--scene inn`) the inn's own count, in the same words.
## The calendar's words, never a raw day count (lead's ruling, round seven).
func realm_date() -> String:
	var st: Variant = bubble.store if bubble != null else null
	var store_day := int(st.day_of(int(st.tick))) if st != null else 0
	var base := int(interior_entry.get("day_tick", -1))
	var t := base + maxi(0, store_day - (_realm_day0 if _realm_day0 >= 0 else store_day)) * 1440 if base >= 0 else store_day * 1440
	var d := CalendarHud.decompose_tick(t)
	return ScreenWords.w("inn.evening.the_of", {"day": ChronicleFormat.ordinal(int(d["day"])), "month_name": String(d["month_name"])})


func _mwh_bind(p: Dictionary) -> void:
	# One score: the world HUD's music director plays the tavern's (inn_theme) and the skald's moods; the area beds
	# played it a second time beside it, out of step (first-look, round seven).
	if _audio != null and is_instance_valid(_audio):
		_audio.music_on = false
	var setl_id := int(bubble.store.settlement_id)
	var cur_tick := int(bubble.store.tick)
	var hook_txt := String(p.opening.get("hook", ""))
	var wdir_res := autosave_manager.resolve_world_dir(game_session.world_id)
	var save_dir_s := String(wdir_res.get("path", "")) if bool(wdir_res.get("ok", false)) else ""
	world_hud.bind_world({
		"defer_acoustics": staged_build,   # P1 perf: theme, soundscape, season ribbon as steps (inn.people_whud_rest)
		"player_slot": local_slot,
		"actor_id": int(p.person),
		"game_session": game_session,
		"notice_feed": notice_feed,
		"quest_log": quest_log,
		"ledger": item_ledger,
		"crafting_data": crafting_data,
		"command_bus": bubble.host.bus,
		"prefs_store": prefs.store,
		"input_binder": input_binder,
		"origin_culture": "hearthfolk",
		"settlement_culture": "hearthfolk",
		"settlement_id": setl_id,
		"place_name": ScreenWords.w("inn.hearth_activities.the_sunken_flagon"),
		"sites": [{
			"id": setl_id,
			"name": ScreenWords.w("inn.hearth_activities.the_sunken_flagon"),
			"kind": "inn",
			"culture": "hearthfolk",
			"x": 0.0,
			"y": 0.0,
			"discovered": true,
		}],
		"opening_hook": hook_txt,
		"tick": cur_tick,
		"weather": ScreenWords.w("inn.evening.hearthlight"),
		"save_dir": save_dir_s,
	})
	_last_calendar_tick = cur_tick

	# CalendarHud replaces the legacy top-right InnHud clock plate; InnHud.notice_bar stays the single
	# live toast renderer tucked cleanly underneath CalendarHud (no duplicate toast stack!).
	if hud != null:
		var clk_panel: Variant = hud.get("_clock_panel")
		if clk_panel is Control:
			(clk_panel as Control).visible = false
		if world_hud.notice_toast_bar != null:
			world_hud.notice_toast_bar.auto_poll = false
			if hud.notice_bar != null:
				hud.notice_bar.position.y = world_hud.notice_toast_bar.position.y
		var pr: Variant = hud.get("_prompt")
		if pr is Control:
			world_hud.register_hud_prompt(pr as Control)
		var cr: Variant = hud.get("_cross")
		if cr is Control:
			world_hud.register_hud_prompt(cr as Control)

	# Keep OnboardingOverlay non-blocking and automatically suppressed during headless / automated gate runs.
	if world_hud.onboarding_overlay != null:
		world_hud.onboarding_overlay.set_suppressed_reason(&"automated_test", _is_automated_test_run())

	# Wire mutual suppression with DialoguePanel, PauseMenu, and InnHUD/CaptionStrip.
	world_hud.connect_dialogue_panel(panel)
	world_hud.modal_state_changed.connect(_on_world_hud_modal_state_changed)


func _on_pause_menu_visibility_changed() -> void:
	if menu != null and menu.visible and is_inn_activity_open():
		action_close_inn_activity()
	if menu != null and menu.visible and is_inn_tales_gear_open():
		action_close_inn_tales_gear()
	if world_hud == null or menu == null:
		return
	var keep_p := bool(menu.get("keep_prompts"))
	if menu.visible and keep_p:
		# Preserve U2 negative control (`keep_prompts=true`) while still closing any open screens/console.
		world_hud.close_screens()
		world_hud.set_dev_console_open(false)
		return
	world_hud.set_pause_open(menu.visible)


func _on_world_hud_modal_state_changed(sl: int, _state: Dictionary) -> void:
	if sl != local_slot or world_hud == null:
		return
	var world_modal := world_hud.is_screens_open() or world_hud.is_dev_console_open()
	if world_modal and is_inn_activity_open():
		action_close_inn_activity()
	if world_modal and is_inn_tales_gear_open():
		action_close_inn_tales_gear()
	var any_modal := world_hud.is_any_modal_open() or is_inn_activity_open() or is_inn_tales_gear_open()
	if caption_strip != null:
		caption_strip.set_suppressed(any_modal)
	if world_modal and not _world_modal_suppressed:
		_world_modal_suppressed = true
		if hud != null:
			var hlp: Variant = hud.get("_help")
			if hlp is Control:
				_help_before_world_modal = (hlp as Control).visible
				(hlp as Control).visible = false
		_enforce_world_modal_hud_suppression()
		BarkLabel.set_all_visible(false)
	elif not world_modal and _world_modal_suppressed:
		_world_modal_suppressed = false
		var talking: bool = panel != null and bool(panel.visible)
		var pause_open: bool = menu != null and bool(menu.visible)
		if not talking and not pause_open and not is_inn_activity_open() and not is_inn_tales_gear_open():
			if hud != null:
				var hlp2: Variant = hud.get("_help")
				if hlp2 is Control:
					(hlp2 as Control).visible = _help_before_world_modal
				if hud.notice_bar != null:
					hud.notice_bar.set_suppressed(false)
				if pc != null and is_instance_valid(pc.actor):
					hud.update_from(pc.actor, 0.0)
			BarkLabel.set_all_visible(true)
		_help_before_world_modal = false


## `visuals` false (a staged build): the stations without their visuals; the step after adds those one a frame.
func _build_hearth_activities(visuals := true) -> void:
	if hearth_activities != null and is_instance_valid(hearth_activities):
		return
	hearth_activities = HearthActivitiesT.new(0x5EED)
	hearth_activities.name = "InnHearthActivities"
	add_child(hearth_activities)
	hearth_activities.build_stations(self, visuals)


func _bind_hearth_activities(p: Dictionary) -> void:
	if hearth_activities == null or not is_instance_valid(hearth_activities):
		_build_hearth_activities()
	_build_patron_tales_gear()
	var setl_id := int(bubble.store.settlement_id) if (bubble != null and bubble.store != null) else 1
	hearth_activities.bind_context({
		"world_seed": 0x5EED,
		"default_slot": local_slot,
		"scene": self,
		"settlement_id": setl_id,
		"quest_log": quest_log,
		"item_ledger": item_ledger,
		"notice_feed": notice_feed,
		"sound_bank": sound_bank,
		"caption_strip": caption_strip,
		"world_hud": world_hud,
		"hud": hud,
		"journey": journey_session,
	})
	hearth_activities.register_slot(local_slot, {
		"person_id": int(p.get("person", 2000 + local_slot)),
		"display_name": local_name,
	})
	var cb_open := Callable(self, &"_on_hearth_activity_opened")
	var cb_close := Callable(self, &"_on_hearth_activity_closed")
	if not hearth_activities.activity_opened.is_connected(cb_open):
		hearth_activities.activity_opened.connect(cb_open)
	if not hearth_activities.activity_closed.is_connected(cb_close):
		hearth_activities.activity_closed.connect(cb_close)


## The journey this evening belongs to (its valley waits outside), null in an inn of its own.
func journey_session() -> ValleySession:
	var launcher := FlagonDoor.launcher_of(self) if is_interior() else null
	var v: Variant = launcher.get(&"_parked_valley") if launcher != null else null
	return (v as LivingValley).session if v is LivingValley and is_instance_valid(v) else null


func action_open_inn_activity(station_id: String, slot_id: int = -1) -> Dictionary:
	if hearth_activities == null or not is_instance_valid(hearth_activities):
		return {"ok": false, "error": "hearth_activities_not_ready"}
	if is_inn_tales_gear_open():
		action_close_inn_tales_gear()
	if panel != null and bool(panel.visible):
		panel.close()
	if menu != null and bool(menu.visible):
		menu.close()
	if world_hud != null and (world_hud.is_screens_open() or world_hud.is_dev_console_open()):
		world_hud.close_screens()
		world_hud.set_dev_console_open(false)
	var sid := local_slot if slot_id < 0 else slot_id
	return hearth_activities.open_activity(station_id, sid)


func action_close_inn_activity() -> Dictionary:
	if hearth_activities == null or not is_instance_valid(hearth_activities):
		return {"ok": true, "was_open": false}
	return hearth_activities.close_activity(false)


func is_inn_activity_open() -> bool:
	return hearth_activities != null and is_instance_valid(hearth_activities) and hearth_activities.is_activity_open()


func get_inn_activity_positions() -> Dictionary:
	if hearth_activities == null or not is_instance_valid(hearth_activities):
		return {}
	return hearth_activities.get_station_positions()


func _on_hearth_activity_opened(_sl: int, _station_id: String) -> void:
	_activity_modal_suppressed = true
	if pc != null:
		pc.input_enabled = false
	if not headless_mode():
		MouseCaptureOwner.hold(self, &"station", true)
	if caption_strip != null:
		caption_strip.set_suppressed(true)
	if hud != null:
		var hlp: Variant = hud.get("_help")
		if hlp is Control:
			_help_before_activity_modal = (hlp as Control).visible
			(hlp as Control).visible = false
	_enforce_activity_modal_hud_suppression()
	BarkLabel.set_all_visible(false)


func _on_hearth_activity_closed(_sl: int, _station_id: String) -> void:
	_activity_modal_suppressed = false
	var vp := get_viewport()
	if vp != null:
		vp.gui_release_focus()
	var talking: bool = panel != null and bool(panel.visible)
	var pause_open: bool = menu != null and bool(menu.visible)
	var world_modal := _is_world_hud_modal_open()
	if not talking and not pause_open and not world_modal and not is_inn_tales_gear_open():
		if caption_strip != null:
			caption_strip.set_suppressed(false)
		if hud != null:
			var hlp: Variant = hud.get("_help")
			if hlp is Control:
				(hlp as Control).visible = _help_before_activity_modal
			if hud.has_method(&"world_prompts"):
				hud.world_prompts(true)
			if pc != null and is_instance_valid(pc.actor):
				hud.update_from(pc.actor, 0.0)
		BarkLabel.set_all_visible(true)
	_help_before_activity_modal = false
	sync_modal_input_state()


func _build_patron_tales_gear(visuals := true) -> void:
	if patron_tales_gear != null and is_instance_valid(patron_tales_gear):
		return
	patron_tales_gear = PatronTalesGearT.new(0x5EED)
	patron_tales_gear.name = "InnPatronTalesAndGear"
	add_child(patron_tales_gear)
	patron_tales_gear.build_stations(self, visuals)


func _bind_patron_tales_gear(p: Dictionary) -> void:
	if patron_tales_gear == null or not is_instance_valid(patron_tales_gear):
		_build_patron_tales_gear()
	var setl_id := int(bubble.store.settlement_id) if (bubble != null and bubble.store != null) else 1
	patron_tales_gear.bind_context({
		"world_seed": 0x5EED,
		"default_slot": local_slot,
		"scene": self,
		"settlement_id": setl_id,
		"quest_log": quest_log,
		"item_ledger": item_ledger,
		"notice_feed": notice_feed,
		"sound_bank": sound_bank,
		"caption_strip": caption_strip,
		"world_hud": world_hud,
		"hud": hud,
	})
	patron_tales_gear.register_slot(local_slot, {
		"person_id": int(p.get("person", 2100 + local_slot)),
		"display_name": local_name,
	})
	var cb_open := Callable(self, &"_on_patron_tales_gear_opened")
	var cb_close := Callable(self, &"_on_patron_tales_gear_closed")
	if not patron_tales_gear.station_opened.is_connected(cb_open):
		patron_tales_gear.station_opened.connect(cb_open)
	if not patron_tales_gear.station_closed.is_connected(cb_close):
		patron_tales_gear.station_closed.connect(cb_close)


func action_open_inn_tales_gear(station_id: String, slot_id: int = -1) -> Dictionary:
	if patron_tales_gear == null or not is_instance_valid(patron_tales_gear):
		return {"ok": false, "error": "patron_tales_gear_not_ready"}
	if is_inn_activity_open():
		action_close_inn_activity()
	if panel != null and bool(panel.visible):
		panel.close()
	if menu != null and bool(menu.visible):
		menu.close()
	if world_hud != null and (world_hud.is_screens_open() or world_hud.is_dev_console_open()):
		world_hud.close_screens()
		world_hud.set_dev_console_open(false)
	var sid := local_slot if slot_id < 0 else slot_id
	return patron_tales_gear.open_station(station_id, sid)


func action_close_inn_tales_gear() -> Dictionary:
	if patron_tales_gear == null or not is_instance_valid(patron_tales_gear):
		return {"ok": true, "was_open": false}
	return patron_tales_gear.close_station(false)


func is_inn_tales_gear_open() -> bool:
	return patron_tales_gear != null and is_instance_valid(patron_tales_gear) and patron_tales_gear.is_station_open()


func get_inn_tales_gear_positions() -> Dictionary:
	if patron_tales_gear == null or not is_instance_valid(patron_tales_gear):
		return {}
	return patron_tales_gear.get_station_positions()


func _on_patron_tales_gear_opened(_sl: int, _station_id: String) -> void:
	_tales_modal_suppressed = true
	if pc != null:
		pc.input_enabled = false
	if not headless_mode():
		MouseCaptureOwner.hold(self, &"tales_gear", true)
	if caption_strip != null:
		caption_strip.set_suppressed(true)
	if hud != null:
		var hlp: Variant = hud.get("_help")
		if hlp is Control:
			_help_before_tales_modal = (hlp as Control).visible
			(hlp as Control).visible = false
	_enforce_activity_modal_hud_suppression()
	BarkLabel.set_all_visible(false)


func _on_patron_tales_gear_closed(_sl: int, _station_id: String) -> void:
	_tales_modal_suppressed = false
	var vp := get_viewport()
	if vp != null:
		vp.gui_release_focus()
	var talking: bool = panel != null and bool(panel.visible)
	var pause_open: bool = menu != null and bool(menu.visible)
	var world_modal := _is_world_hud_modal_open()
	if not talking and not pause_open and not world_modal and not is_inn_activity_open():
		if caption_strip != null:
			caption_strip.set_suppressed(false)
		if hud != null:
			var hlp: Variant = hud.get("_help")
			if hlp is Control:
				(hlp as Control).visible = _help_before_tales_modal
			if hud.has_method(&"world_prompts"):
				hud.world_prompts(true)
			if pc != null and is_instance_valid(pc.actor):
				hud.update_from(pc.actor, 0.0)
		BarkLabel.set_all_visible(true)
	_help_before_tales_modal = false
	sync_modal_input_state()


func _enforce_activity_modal_hud_suppression() -> void:
	if hud == null:
		return
	var pr: Variant = hud.get("_prompt")
	if pr is Label:
		(pr as Label).text = ""
		(pr as Label).visible = false
	var cr: Variant = hud.get("_cross")
	if cr is Control:
		(cr as Control).visible = false
	var hlp: Variant = hud.get("_help")
	if hlp is Control:
		(hlp as Control).visible = false
	var hzp: Variant = hud.get("_horizon_panel")
	if hzp is Control:
		(hzp as Control).visible = false


func _enforce_world_modal_hud_suppression() -> void:
	if hud == null:
		return
	var pr: Variant = hud.get("_prompt")
	if pr is Label:
		(pr as Label).text = ""
		(pr as Label).visible = false
	var cr: Variant = hud.get("_cross")
	if cr is Control:
		(cr as Control).visible = false
	var hlp: Variant = hud.get("_help")
	if hlp is Control:
		(hlp as Control).visible = false
	var hzp: Variant = hud.get("_horizon_panel")
	if hzp is Control:
		(hzp as Control).visible = false
	if hud.notice_bar != null:
		hud.notice_bar.set_suppressed(true)


func _sync_audio_prefs() -> void:
	if prefs == null:
		return
	var was_muted := AudioServer.is_bus_mute(0)
	if audio_bridge != null:
		audio_bridge.sync_prefs(prefs.store, local_slot)
	elif sound_bank != null:
		sound_bank.bind_prefs(prefs.store, local_slot)
	else:
		PrefsT.apply_audio_buses(prefs.store, local_slot)
	if was_muted or headless_mode():
		AudioServer.set_bus_mute(0, true)


## Saves a real Format-3 `.rlmsav` quicksave snapshot via AutosaveManager.
## Entered through the Flagon's door, this room is part of the valley's journey: the journey is what is saved (RealmLauncher
## holds its valley), never this scene's own evening, which Continue would open as a stranger's world.
func quicksave(label: String = "Sunken Flagon Quicksave", force: bool = true) -> Dictionary:
	var keeper: Node = FlagonDoor.launcher_of(self) if is_interior() else null
	if keeper != null and keeper.has_method(&"save_journey_from_interior"):
		last_quicksave_result = keeper.call(&"save_journey_from_interior")
		if bool(last_quicksave_result.get("ok", false)):
			_unsaved_s = 0.0
		_save_room()
		if hud != null:
			if bool(last_quicksave_result.get("ok", false)):
				hud.add_caption(ScreenWords.w("inn.evening.journey_saved"), "ui")
			else:
				hud.add_caption(ScreenWords.w("inn.evening.this_journey_keeps_itself_there") if String(last_quicksave_result.get("code", "")) == "ironman" else ScreenWords.w("inn.evening.the_journey_could_not_be_saved"), "refusal")
		return last_quicksave_result
	if autosave_manager == null or game_session == null:
		last_quicksave_result = {"ok": false, "code": "not_ready", "saved": false, "error": "autosave manager not initialized"}
		return last_quicksave_result
	if autosave_manager.saves_root != saves_root:
		autosave_manager.set_saves_root(saves_root)
	var res := autosave_manager.save_quicksave(game_session, label, {"force": force})
	last_quicksave_result = res
	if bool(res.get("ok", false)) and bool(res.get("saved", false)):
		_unsaved_s = 0.0
		if hud != null:
			hud.add_caption(ScreenWords.w("inn.evening.evening_saved"), "ui")
		if sound_bank != null:
			sound_bank.play_ui(&"ui_notice_chime", 0x5EED, local_slot)
	elif hud != null:
		hud.add_caption(ScreenWords.w("inn.evening.the_evening_could_not_be_saved"), "refusal")
	return res


## The room as it is, for this scene's quickload only: beside the journeys' saves, where the title screen never looks.
func _save_room() -> void:
	if autosave_manager == null or game_session == null:
		return
	autosave_manager.set_saves_root(_room_saves_root())
	_room_saved = bool(autosave_manager.save_quicksave(game_session, ScreenWords.w("inn.hearth_activities.the_sunken_flagon"), {"force": true}).get("ok", false))
	autosave_manager.set_saves_root(saves_root)


var _room_saved := false                              # this visit: an earlier evening's room (and its purse) is not come back to


func _room_saves_root() -> String:
	return saves_root.trim_suffix("/") + "_rooms"


## Loads the latest Format-3 `.rlmsav` quicksave snapshot via AutosaveManager and restores live inn state.
func quickload() -> Dictionary:
	if autosave_manager == null or game_session == null:
		last_quickload_result = {"ok": false, "code": "not_ready", "error": "autosave manager not initialized"}
		return last_quickload_result
	if is_interior() and not _room_saved:
		last_quickload_result = {"ok": false, "code": "no_save", "error": "nothing has been saved in this room yet"}
		if hud != null:
			hud.add_caption(ScreenWords.w("inn.evening.nothing_has_been_saved_in_this"), "refusal")
		return last_quickload_result
	var root_dir := _room_saves_root() if is_interior() else saves_root
	if autosave_manager.saves_root != root_dir:
		autosave_manager.set_saves_root(root_dir)
	var res := autosave_manager.load_quicksave(game_session, game_session.world_id, {"load_chronicle": false})
	last_quickload_result = res
	if bool(res.get("ok", false)):
		notice_feed = game_session.notice_feed
		if hud != null:
			hud.bind_notice_feed(notice_feed, local_slot)
			hud.add_caption(ScreenWords.w("inn.evening.quick_loaded_the_evening"), "ui")
		if world_hud != null:
			world_hud.notice_toast_bar.bind_feed(notice_feed, local_slot)
			world_hud.notice_toast_bar.auto_poll = false
			var wdir_res := autosave_manager.resolve_world_dir(game_session.world_id)
			var save_dir_s := String(wdir_res.get("path", "")) if bool(wdir_res.get("ok", false)) else ""
			world_hud.dev_console.bind_session(game_session, local_slot, save_dir_s)
		if sound_bank != null:
			sound_bank.play_ui(&"ui_panel_open", 0x5EED, local_slot)
	elif hud != null:
		hud.add_caption(ScreenWords.w("inn.evening.there_is_no_saved_evening_to_go"), "refusal")
	return res


func _serialize_inn_state() -> Dictionary:
	var a := local_actor()
	var pos := a.global_position if a != null else Vector3.ZERO
	var will_cur := 100.0
	if bubble != null and bubble.magic != null and a != null:
		var wd: Dictionary = bubble.magic.will_of(a.actor_id)
		will_cur = float(wd.get("cur", 100.0))
	var takings: Dictionary = bubble.props.get("takings", {}) if bubble != null else {}
	var out := {
		"schema_version": 1,
		"tick": int(bubble.store.tick) if (bubble != null and bubble.store != null) else 0,
		"spell": int(spell),
		"local_slot": int(local_slot),
		"player_pos": [pos.x, pos.y, pos.z],
		"player_yaw": float(a.rotation.y) if a != null else 0.0,
		"cam_yaw": float(pc.cam_yaw) if pc != null else 0.0,
		"cam_pitch": float(pc.cam_pitch) if pc != null else 0.0,
		"hp": float(a.vitals.hp) if (a != null and a.vitals != null) else 100.0,
		"stamina": float(a.vitals.stamina) if (a != null and a.vitals != null) else 100.0,
		"will": will_cur,
		"stance": String(a.stance) if a != null else "guard",
		"strongbox_taken": bool(takings.get("taken", false)),
		"arrival_director": arrival_director.export_state_dict() if arrival_director != null else {},
		"hearth_activities": hearth_activities.export_state_dict() if (hearth_activities != null and is_instance_valid(hearth_activities)) else {},
		"patron_tales_gear": patron_tales_gear.export_state_dict() if (patron_tales_gear != null and is_instance_valid(patron_tales_gear)) else {},
	}
	var jp := InnJourneyPurse.find(self)   # inn-purse: a save made inside keeps the journey's purse and satchel
	if jp != null and jp.is_active():
		out["journey_purse"] = jp.to_save_dict()
	return out


func _restore_inn_state(d: Dictionary) -> Dictionary:
	if int(d.get("schema_version", 0)) != 1:
		return {"ok": false, "error": "unsupported inn snapshot schema_version"}
	var pos_arr: Variant = d.get("player_pos", null)
	if not (pos_arr is Array) or (pos_arr as Array).size() != 3:
		return {"ok": false, "error": "inn snapshot missing valid player_pos"}
	var px := float((pos_arr as Array)[0])
	var py := float((pos_arr as Array)[1])
	var pz := float((pos_arr as Array)[2])
	if not (is_finite(px) and is_finite(py) and is_finite(pz)):
		return {"ok": false, "error": "inn snapshot player_pos must be finite"}
	if bubble != null and bubble.store != null and d.has("tick"):
		bubble.store.tick = int(d["tick"])
	spell = clampi(int(d.get("spell", spell)), 0, SPELLS.size() - 1)
	var a := local_actor()
	if a != null:
		a.global_position = Vector3(px, py, pz)
		a.velocity = Vector3.ZERO
		var pyaw := float(d.get("player_yaw", a.rotation.y))
		if is_finite(pyaw):
			a.rotation.y = pyaw
			a.face_yaw = pyaw
		a.reset_physics_interpolation()
		if bubble != null:
			bubble.teleported(a)
		if a.vitals != null:
			var hp_v := float(d.get("hp", a.vitals.hp))
			var st_v := float(d.get("stamina", a.vitals.stamina))
			if is_finite(hp_v):
				a.vitals.hp = clampf(hp_v, 0.0, a.vitals.max_hp)
			if is_finite(st_v):
				a.vitals.stamina = clampf(st_v, 0.0, a.vitals.max_stamina)
		if bubble != null and bubble.magic != null and d.has("will"):
			var w_v := float(d["will"])
			if is_finite(w_v):
				var wd: Dictionary = bubble.magic.will_of(a.actor_id)
				wd.cur = clampf(w_v, 0.0, float(wd.get("max", 100.0)))
		var st_name := StringName(String(d.get("stance", String(a.stance))))
		if st_name in [&"guard", &"flow", &"press"]:
			a.stance = st_name
	if pc != null:
		var cy := float(d.get("cam_yaw", pc.cam_yaw))
		var cp := float(d.get("cam_pitch", pc.cam_pitch))
		if is_finite(cy):
			pc.cam_yaw = cy
		if is_finite(cp):
			pc.cam_pitch = clampf(cp, -1.45, 1.45)
	if bubble != null and bubble.props.has("takings") and d.has("strongbox_taken"):
		(bubble.props["takings"] as Dictionary)["taken"] = bool(d["strongbox_taken"])
	if arrival_director != null and d.has("arrival_director") and d["arrival_director"] is Dictionary and not (d["arrival_director"] as Dictionary).is_empty():
		arrival_director.import_state_dict(d["arrival_director"] as Dictionary)
		if hud != null:
			hud.set_arrival_horizon(arrival_director.horizon_prompt_for(local_slot))
	if hearth_activities != null and is_instance_valid(hearth_activities) and d.has("hearth_activities") and d["hearth_activities"] is Dictionary and not (d["hearth_activities"] as Dictionary).is_empty():
		hearth_activities.import_state_dict(d["hearth_activities"] as Dictionary)
	if patron_tales_gear != null and is_instance_valid(patron_tales_gear) and d.has("patron_tales_gear") and d["patron_tales_gear"] is Dictionary and not (d["patron_tales_gear"] as Dictionary).is_empty():
		patron_tales_gear.import_state_dict(d["patron_tales_gear"] as Dictionary)
	if d.get("journey_purse") is Dictionary and InnJourneyPurse.find(self) != null:   # inn-purse
		InnJourneyPurse.find(self).from_save_dict(d["journey_purse"] as Dictionary)
	if world_hud != null and bubble != null and bubble.store != null:
		_last_calendar_tick = int(bubble.store.tick)
		world_hud.update_calendar_from_tick(_last_calendar_tick, ScreenWords.w("inn.hearth_activities.the_sunken_flagon"), {"weather": ScreenWords.w("inn.evening.hearthlight")})
	if hud != null and a != null:
		hud.update_from(a, 0.0)
	return {"ok": true, "error": ""}


func send(op: StringName, args := {}) -> String:
	if pc == null or pc.source == null:
		return ScreenWords.w("inn.evening.no_player")
	return pc.source.send(op, args)


func local_actor() -> RigActor:
	return pc.actor if pc != null else null


func _apply_prefs() -> void:
	if pc == null or prefs == null:
		return
	pc.combat.style = StringName(prefs.combat_style)
	# content.gore is this player's pref, not world config: it reaches the host's dialogue for this player only
	# through the slot's own prefs command, and the gibbet / hit particles here read it locally
	pc._send(&"prefs", {"style": pc.combat.style, "gore": prefs.gore})
	pc.set_view(&"tp" if prefs.camera == "third_person" else &"fp")
	pc.bind_prefs(prefs.store, input_binder, false)
	if input_binder != null:
		input_binder.sync_from_client_prefs(local_slot, prefs.store)
	_sync_audio_prefs()
	if world_hud != null:
		world_hud.apply_client_prefs(prefs.store)
	if menu != null:
		menu.text_scale = float(prefs.get_pref("accessibility.text_size"))
	set_gibbet_gore(prefs.gore)
	prefs.save()


# ------------------------------------------------------------------ input (presentation -> commands)

## Leaving asks (LeaveQuestion): play in this room since the last save, and in the valley waiting at the door.
var _unsaved_s := 0.0

func unsaved_play_s() -> float:
	var keeper: Node = FlagonDoor.launcher_of(self) if is_interior() else null
	var v: Variant = keeper.get(&"_parked_valley") if keeper != null else null
	return _unsaved_s + (float((v as Object).call(&"unsaved_play_s")) if v is LivingValley and is_instance_valid(v) else 0.0)


func save_before_leaving() -> Dictionary:
	return quicksave()


func _is_world_hud_modal_open() -> bool:
	return world_hud != null and (
		world_hud.is_screens_open()
		or world_hud.is_dev_console_open()
		or world_hud.is_photo_mode_open()
		or world_hud.is_codex_open()
		or world_hud.is_notice_board_open()
		or world_hud.is_atlas_open()
		or world_hud.is_interaction_card_open()
	)


var _had_modal := false

## KeysOwner's three questions, by method's name: it may outlive this room.
func _page_stands(n: StringName) -> bool:
	return world_hud == null or world_hud.page_stands(n)


func _let_page_go(n: StringName) -> void:
	if world_hud != null:
		world_hud.forget_page(n)


func _menu_stands() -> bool:
	return menu != null and menu.visible


## Single authoritative modal input & cursor sync for the inn (A9: prevents leaked capture holds or dead WASD/E).
func sync_modal_input_state() -> void:
	if pc == null:
		return
	var talking: bool = panel != null and bool(panel.visible)
	var pause_open: bool = menu != null and bool(menu.visible)
	var world_modal := _is_world_hud_modal_open()
	var activity_open := is_inn_activity_open()
	var tales_open := is_inn_tales_gear_open()
	var resting_now := bubble != null and bool(bubble.resting)
	var keys := KeysOwner.of(pc)
	if not keys.stands.is_valid():
		keys.stands = _page_stands
		keys.let_go = _let_page_go
		keys.stands_still = _menu_stands
	var claims := {&"talk": talking, &"pause": pause_open, &"activity": activity_open, &"tales": tales_open, &"rest": resting_now}
	if world_hud != null:
		claims.merge(world_hud.pages_open())
	var any_modal := keys.hold(claims)
	MouseCaptureOwner.hold(self, &"dialogue", talking)
	MouseCaptureOwner.hold(self, &"station", activity_open)
	MouseCaptureOwner.hold(self, &"tales_gear", tales_open)
	MouseCaptureOwner.hold(self, &"world_modal", world_modal)
	if _had_modal and not any_modal and is_inside_tree():      # once, as the last page shuts: a window this list does not know keeps its focus
		var vp := get_viewport()
		if vp != null and vp.gui_get_focus_owner() != null:
			vp.gui_release_focus()
	_had_modal = any_modal


## Canonical inn equipment sync (A4/A5): arms pc.actor + 1P viewmodel + HUD + InnDiscipline from PlayerGear.
func _sync_inn_gear_and_loadout() -> void:
	if pc == null or pc.actor == null or not is_instance_valid(pc.actor):
		return
	player_gear = SceneGear.for_slot(local_slot, item_ledger)
	weapon_loadout = SceneGear.loadout(player_gear)
	_apply_inn_loadout()


func _apply_inn_loadout() -> void:
	if pc == null or pc.actor == null or not is_instance_valid(pc.actor) or weapon_loadout == null:
		return
	var disc := pc.actor.get_node_or_null(^"InnDiscipline") as InnDiscipline
	if disc != null:
		disc.sync_from_loadout(weapon_loadout, pc)
	else:
		SceneGear.arm(pc.actor, pc, weapon_loadout)
	if hud != null and is_instance_valid(hud):
		hud._sync_weapons(pc.actor)


## Cycles only among weapons the player actually carries in PlayerGear (never conjures a phantom axe).
func action_cycle_weapon_slot(delta: int = 1) -> Dictionary:
	if pc == null or pc.actor == null or pc.actor.fsm.is_busy():
		return {}
	if player_gear == null or weapon_loadout == null:
		_sync_inn_gear_and_loadout()
	if player_gear == null or weapon_loadout == null:
		return {}
	if player_gear.cycle(delta) != 0:
		player_gear.sync_loadout(weapon_loadout)
		_apply_inn_loadout()
	return weapon_loadout.get_active_loadout()


## A key of the quick bar: the thing in the cell; from the fifth on, with no thing there, the spell that stands there.
func action_press_cell(cell: int) -> void:
	if cell >= 5:
		if player_gear == null:
			_sync_inn_gear_and_loadout()
		var e: Dictionary = player_gear.quick(cell) if player_gear != null else {}
		if String(e.get("kind", "")) != "item":
			spell = clampi(cell - 5, 0, SPELLS.size() - 1)
			for i in SPELLS.size():
				if String(SPELLS[i].name) == String(e.get("name", "")):
					spell = i
			if hud != null:
				hud.add_caption(ScreenWords.w("inn.evening.spell", {"spells": SPELLS[spell].name}), "ui")
			return
	action_select_weapon_slot(cell)


func action_select_weapon_slot(slot_num: int) -> Dictionary:
	if pc == null or pc.actor == null or pc.actor.fsm.is_busy():
		return {}
	if player_gear == null or weapon_loadout == null:
		_sync_inn_gear_and_loadout()
	if player_gear == null or weapon_loadout == null:
		return {}
	var c := QuickBar.cell(player_gear, slot_num)
	if c.is_empty():
		return weapon_loadout.get_active_loadout()
	var iid := int(c.get("item_id", 0))
	if iid > 0 and bool(player_gear.equip(iid, "main_hand").get("ok", false)):
		player_gear.sync_loadout(weapon_loadout)
		_apply_inn_loadout()
	return weapon_loadout.get_active_loadout()


## Lock-on candidates inside the Sunken Flagon (A3): live present non-down patrons & watch; hostiles prioritized by LockOnTargeter.
func _lock_on_candidates(_p_slot: int = 0) -> Array:
	var rows: Array = []
	if bubble == null or pc == null or pc.actor == null:
		return rows
	for id: int in bubble.npcs:
		var n: RigActor = bubble.npcs[id]
		if n == null or not is_instance_valid(n) or not n.is_present() or n.is_down():
			continue
		var n_mode: Variant = n.get(&"mode")
		var n_foe: Variant = n.get(&"foe")
		var hostile: bool = (n_mode is StringName and (n_mode as StringName) == &"fight") \
			or (n_foe is RigActor and is_instance_valid(n_foe) and n_foe == pc.actor)
		rows.append({
			"id": "inn_npc:%d" % id,
			"name": bubble.store.first_name(id) if bubble.store != null else n.name,
			"point": n.global_position + Vector3(0.0, 1.05 if n.sitting != &"" else 1.35, 0.0),
			"feet": n.global_position,
			"height": 1.2 if n.sitting != &"" else 1.7,
			"radius": RigActor.RADIUS,
			"valid": true,
			"hostile": hostile,
			"aggro": hostile,
			"bystander": not hostile,
			"hp": n.vitals.hp if n.vitals != null else 100.0,
			"max_hp": n.vitals.max_hp if n.vitals != null else 100.0,
		})
	return rows


func _on_lock_on_missed(_sl: int) -> void:
	var now_ms := Time.get_ticks_msec()
	if now_ms - _lock_miss_ms < 600:
		return
	_lock_miss_ms = now_ms
	if sound_bank != null:
		sound_bank.play_ui(&"ui_click", 0x5EED, local_slot)


var _inn_spike_frames := 0


func _process(delta: float) -> void:
	if pc == null:
		return
	_inn_spike_frames += 1
	if _inn_spike_frames > 5:
		var dt_ms := delta * 1000.0
		if dt_ms >= ValleyPlayLog.SPIKE_MS and dt_ms <= float(ValleyPlayLog.AWAY_MS):
			var cause := "talk" if (panel != null and bool(panel.visible)) else ("combat" if (pc.actor != null and pc.actor.fsm != null and pc.actor.fsm.is_busy()) else "roam")
			ValleyPlayLog.note_spike(dt_ms, "inn", cause)
	_unsaved_s += delta
	OrientationInteriorCard.tick(self)  # prod-quest: the orientation's current step on this interior's card
	var a := pc.actor
	var talking: bool = panel != null and bool(panel.visible)
	var pause_open: bool = menu != null and bool(menu.visible)
	var world_modal := _is_world_hud_modal_open()
	var activity_open := is_inn_activity_open()
	var tales_open := is_inn_tales_gear_open()
	sync_modal_input_state()
	_dialogue_camera(talking)
	_called_away()
	talk_scenes.tick(delta)
	if autosave_manager != null:
		autosave_manager.set_slot_blocked(local_slot, AutosaveManager.BLOCK_DIALOGUE, talking)
		if auto_save_timer_enabled and not _is_automated_test_run() and not pause_open and not is_interior():   # inside the Flagon the journey's own saves stand
			autosave_manager.tick_timer(delta, game_session)
			if autosave_manager.has_pending() and autosave_manager.can_trigger_now():
				autosave_manager.flush_pending(game_session)
	if hud:
		hud.update_from(a, delta)
		if world_modal:
			_enforce_world_modal_hud_suppression()
		elif activity_open or tales_open:
			_enforce_activity_modal_hud_suppression()
		# Station prompts ("Read the bounty notices") come from InnHud.update_from in player words (P4 ui).
		InnCompass.tick(self, vpos(DOORWAY_V))
	if world_hud != null and bubble != null and bubble.store != null:
		var cur_tick := int(bubble.store.tick)
		if cur_tick != _last_calendar_tick:
			_last_calendar_tick = cur_tick
			world_hud.update_calendar_from_tick(cur_tick, ScreenWords.w("inn.hearth_activities.the_sunken_flagon"), {"weather": ScreenWords.w("inn.evening.hearthlight")})
			if hud != null and hud.notice_bar != null and world_hud.notice_toast_bar != null:
				hud.notice_bar.position.y = world_hud.notice_toast_bar.position.y
	# The safety net (InnBubble.net) caught this player: say so (it is a bug: user://fall_log.txt has the spot).
	var r: int = int(bubble.net.by_actor.get(a.actor_id, 0))
	if r > _respawns_seen:
		_respawns_seen = r
		hud.add_caption(ScreenWords.w("inn.evening.you_were_put_back_on_your_feet"), "refusal")


## A conversation is a portrait of the one who speaks (TalkLens, shared with the valley): face and shoulders at eye
## level above the panel, lit, with a clear line over the bar and the tables. The speaker turns to it (the rig only, so
## nothing here reaches the sim). Presentation only; the player's own view comes back when the conversation closes.
const TWO_SHOT_BACK := 1.8                       # control `oldshot`: the old place, over the player's shoulder
const TWO_SHOT_SIDE := 0.85
const TWO_SHOT_UP := 0.3
const TALK_PANEL_TOP := 0.57                     # the panel's top edge down the screen, until it has been laid out
const TALK_TURN_RAD_S := 4.5
const SEATED_TURN := deg_to_rad(85.0)            # how far a seated speaker's face comes round (neck and waist)

const SHOT_RECOMPOSE_M := 0.75                   # D4: distance hysteresis so idle sway never re-cuts the dialogue lens

var _shot := {}                                  # TalkLens.compose's answer for the open conversation
var _shot_key := ""
var _shot_actor_id := 0
var _shot_npc_pos := Vector3.INF
var _shot_player_pos := Vector3.INF
var _turned: RigActor = null                     # whose rig is turned for the talk
var _put_down: StringName = &""                  # what their hands were at: the cup, the spoon, the pipe


func _dialogue_camera(talking: bool) -> void:
	var n: RigActor = bubble.npcs.get(talk_npc) if talking else null
	_turn_speakers(n)
	if talking and talk_npc < 0 and _placed_camera():
		return
	if n == null:
		_shot_key = ""
		_shot_actor_id = 0
		_shot_npc_pos = Vector3.INF
		_shot_player_pos = Vector3.INF
		_shot = {}
		if dialogue_cam != null and dialogue_cam.current:
			(dialogue_cam as TalkLens).leave(pc.cam)
			if _view_before_talk != &"":
				pc.set_view(_view_before_talk)
			_view_before_talk = &""
		return
	if dialogue_cam == null:
		dialogue_cam = TalkLens.new()
		add_child(dialogue_cam)
	if not dialogue_cam.current:
		_view_before_talk = pc.view
		pc.set_view(&"tp")                         # the player's own body is in the world, not a pair of hands
		(dialogue_cam as TalkLens).enter(pc.cam, pc.actor)
	var speaker_changed := _shot.is_empty() or _shot_actor_id != n.actor_id
	var moved_far := speaker_changed or n.global_position.distance_to(_shot_npc_pos) > SHOT_RECOMPOSE_M or pc.actor.global_position.distance_to(_shot_player_pos) > SHOT_RECOMPOSE_M
	if moved_far:
		_shot_actor_id = n.actor_id
		_shot_npc_pos = n.global_position
		_shot_player_pos = pc.actor.global_position
		_shot_key = "%d %s %s" % [n.actor_id, n.global_position.snapped(Vector3.ONE * 0.4), pc.actor.global_position.snapped(Vector3.ONE * 0.4)]
		_shot = compose_shot(pc.actor, n)
		if speaker_changed:
			(dialogue_cam as TalkLens).cut()
	(dialogue_cam as TalkLens).frame(_shot.at, face_point(n), float(_shot.face_yaw), _panel_top(), head_top(n))


## The portrait of somebody a story has put into the room; false when there is no face to show (spoken to through a door).
func _placed_camera() -> bool:
	if _shot.is_empty() or _shot_actor_id != talk_npc:
		_shot = talk_scenes.portrait(talk_npc, head_center(pc.actor), pc.actor.get_rid())
		if _shot.is_empty():
			return false
		_shot_actor_id = talk_npc
		if dialogue_cam == null:
			dialogue_cam = TalkLens.new()
			add_child(dialogue_cam)
		if not dialogue_cam.current:
			_view_before_talk = pc.view
			pc.set_view(&"tp")
			(dialogue_cam as TalkLens).enter(pc.cam, pc.actor)
		(dialogue_cam as TalkLens).cut()
	var rig := talk_scenes.rig_of(talk_npc)
	if rig == null:
		return false
	rig.glance(dialogue_cam.global_position, 0.5)
	(dialogue_cam as TalkLens).frame(_shot.at, TalkLens.face_of(rig), float(_shot.face_yaw), _panel_top(), 0.3)
	return true


## The open panel's top edge as a share of the screen's height.
func _panel_top() -> float:
	var r := panel.panel_rect() if panel != null else Rect2()
	var h := get_viewport().get_visible_rect().size.y
	return clampf(r.position.y / h, 0.4, 0.9) if r.size.y > 1.0 and h > 1.0 else TALK_PANEL_TOP


## Turns the speaker's drawn figure to the lens, and whoever spoke before back to how they stood.
func _turn_speakers(n: RigActor) -> void:
	var dt := get_process_delta_time()
	if _turned != null and (not is_instance_valid(_turned) or _turned.rig == null):
		_turned = null
	if _turned != null and _turned != n:
		_turned.rig.rotation.y = move_toward(_turned.rig.rotation.y, 0.0, TALK_TURN_RAD_S * dt)
		_turned.anim.look_yaw = 0.0
		if _put_down != &"":
			_turned.anim.action = _put_down
			_put_down = &""
		if is_zero_approx(_turned.rig.rotation.y):
			_turned = null
		elif n == null:
			return
	if n == null or n.rig == null or _shot.is_empty():
		return
	if _turned != n:
		_turned = n
		_put_down = n.anim.action
		n.anim.action = &""                        # a raised cup or a bowed head hides a face
	var off := angle_difference(n.rotation.y, float(_shot.face_yaw))
	if n.sitting == &"":
		n.rig.rotation.y = wrapf(rotate_toward(n.rig.rotation.y, off, TALK_TURN_RAD_S * dt), -PI, PI)
	n.anim.look_yaw = TalkLens.turn_neck(n.rig, n.anim.look_yaw, float(_shot.face_yaw), 1.0 if n.sitting == &"" else SEATED_TURN, dt)


## The middle of a body's face.
static func face_point(who: RigActor) -> Vector3:
	if who.rig == null or not who.rig.bones.has(&"head"):
		return who.global_position + Vector3(0.0, 1.5 if who.sitting == &"" else 1.0, 0.0)
	return TalkLens.face_of(who.rig)


## How far the top of a figure's hat or hair stands over the middle of the face, and a little air (m).
static func head_top(who: RigActor) -> float:
	var y := -INF
	for c: Vector3 in head_corners(who):
		y = maxf(y, c.y)
	return clampf(y - face_point(who).y + 0.10, TalkLens.TOP_M, 1.05) if y > -INF else TalkLens.TOP_M


func compose_shot(a: RigActor, n: RigActor) -> Dictionary:
	var others: Array = []
	if bubble != null:
		for id: int in bubble.npcs:
			var o: RigActor = bubble.npcs[id]
			if o != a and o != n and o.is_present() and not o.is_down() and o.global_position.distance_to(n.global_position) < 5.0:
				others.append(head_center(o))
	var skip: Array[RID] = [a.get_rid(), n.get_rid()]
	return TalkLens.compose(get_world_3d().direct_space_state, face_point(n), head_center(a), n.rotation.y,
		PI if n.sitting == &"" else SEATED_TURN, others, skip)


## The conversation camera's transform for a player body and the one it talks to.
const TWO_SHOT_MIN := 0.9                        # m: the camera keeps at least this far from both heads
const TWO_SHOT_PORTRAIT_MIN := TalkLens.NEAR_M
const TWO_SHOT_PORTRAIT_MAX := TalkLens.FAR_M
const TWO_SHOT_CLEARANCE := TalkLens.CLEAR_M     # m: sphere clearance around camera from solid world geometry
const TWO_SHOT_SPEAKER_HEAD_FRAC := 0.20         # speaker's tight head+hat box must stay under 20% of frame (25% for the old, larger heads)
const TWO_SHOT_BYSTANDER_FRAC := 0.10            # no third-party NPC head fills more than 10% of the frame
const TWO_SHOT_BYSTANDER_MIN := 0.90             # m: keep camera clear of bystander heads
const TWO_SHOT_CLOSE_CONTROL := 0.55             # negative control `oldclose`: pre-fix close-up right in speaker's face


func two_shot(a: RigActor, n: RigActor) -> Transform3D:
	var ph := head_center(a)
	var nh := face_point(n)
	if control_oldclose or not two_shot_frame_checks:
		var to_p := Vector3(ph.x - nh.x, 0.0, ph.z - nh.z)
		var dir := to_p.normalized() if to_p.length() > 0.05 else Vector3(0, 0, -1)
		var c := nh + dir * TWO_SHOT_CLOSE_CONTROL if control_oldclose \
			else ph + dir * TWO_SHOT_BACK + dir.cross(Vector3.UP) * TWO_SHOT_SIDE + Vector3(0, TWO_SHOT_UP, 0)
		return Transform3D(Basis.looking_at(nh - c, Vector3.UP), c)
	return TalkLens.aim(compose_shot(a, n).at, nh, TALK_PANEL_TOP, head_top(n))


## How good a conversation camera place is: {ok, xf, d_player, d_npc, in_frame, sees_past, wall, wall_clear, head_frac,
## npc_head_frac, face_hidden, bystander_frac, bystander_near, bystander_occludes, off_face, face_top, foot}.
## ok: the lens is 1.35 to 2.40 m from the speaker, touches no wall, sees the whole face and both shoulders over the
## furniture, nobody stands in the line or close before the lens, the face is turned no more than 52 degrees from it,
## and head and shoulders stand in the picture above the talk panel.
const TWO_SHOT_HEAD_FRAC := 0.2
const TWO_SHOT_FACE_HIDDEN := 0.1
const TWO_SHOT_FOV := 60.0                       # the dialogue camera's (vertical) fov
const TWO_SHOT_ASPECT := 16.0 / 9.0
var two_shot_frame_checks := true                # control `oldshot` (test_m2_fixes M2 must FAIL): without the frame checks


## Actual world centre of an actor's head box (or the default standing/seated eye estimate).
static func head_center(who: RigActor) -> Vector3:
	var pts := head_corners(who)
	if pts.is_empty():
		return who.global_position + Vector3(0, 1.45 if who != null and who.sitting == &"" else 1.0, 0)
	var sum := Vector3.ZERO
	for p: Vector3 in pts:
		sum += p
	return sum / float(pts.size())


## Tight occupied voxel bounds of a head part (excludes empty air padding in patron VoxelVolumes).
static func _tight_head_aabb(part: Dictionary) -> AABB:
	var v: VoxelVolume = part.volume
	var vid := v.get_instance_id()
	if _head_aabb_cache.has(vid):
		return _head_aabb_cache[vid]
	var sz := v.get_size()
	var lo := Vector3i(sz.x, sz.y, sz.z)
	var hi := Vector3i(-1, -1, -1)
	for y in sz.y:
		for z in sz.z:
			for x in sz.x:
				if v.get_voxel(x, y, z) != 0:
					lo = lo.min(Vector3i(x, y, z))
					hi = hi.max(Vector3i(x, y, z))
	var box: AABB
	if hi.x < lo.x:
		box = RigPhysique.part_box(part)
	else:
		box = RigPhysique.part_box(part, Vector3(lo), Vector3(hi + Vector3i.ONE))
	_head_aabb_cache[vid] = box
	return box


## A body's head (and hat) as its 8 world corners (tight occupied voxels), or [] without a rig.
static func head_corners(who: RigActor) -> Array:
	if who == null or who.rig == null or not who.rig.bones.has(&"head"):
		return []
	var part: Dictionary = who.rig.desc.parts.get(&"head", {})
	if part.is_empty():
		return []
	var box := _tight_head_aabb(part)
	var xf: Transform3D = (who.rig.bones[&"head"] as Node3D).global_transform
	var out := []
	for i in 8:
		out.append(xf * box.get_endpoint(i))
	return out


## The screen rectangle (normalised device coordinates, -1..1, clipped to the frame) of world points seen from a
## camera transform with the dialogue camera's lens (or another vertical fov, 16:9); Rect2(-1,-1,2,2) when any point is
## behind the near plane (it fills the view).
static func screen_box(xf: Transform3D, pts: Array, fov := TWO_SHOT_FOV) -> Rect2:
	var ty := tan(deg_to_rad(fov) * 0.5)
	var inv := xf.affine_inverse()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p: Vector3 in pts:
		var l: Vector3 = inv * p
		if l.z > -0.05:
			return Rect2(-1, -1, 2, 2)
		var q := Vector2(l.x / -l.z / (ty * TWO_SHOT_ASPECT), l.y / -l.z / ty)
		lo = lo.min(q)
		hi = hi.max(q)
	lo = lo.clamp(Vector2(-1, -1), Vector2(1, 1))
	hi = hi.clamp(Vector2(-1, -1), Vector2(1, 1))
	return Rect2(lo, (hi - lo).max(Vector2.ZERO))


## Like screen_box, but returns an empty Rect2 when every point lies behind the camera (invisible bystanders)
## and clips near-plane-straddling edges to z = -0.05 so distant off-screen bystanders never falsely fill 100%.
static func screen_box_in_front(xf: Transform3D, pts: Array, fov := TWO_SHOT_FOV) -> Rect2:
	if pts.is_empty():
		return Rect2()
	var ty := tan(deg_to_rad(fov) * 0.5)
	var inv := xf.affine_inverse()
	var locals: Array[Vector3] = []
	var any_front := false
	var any_behind := false
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p: Vector3 in pts:
		var l: Vector3 = inv * p
		locals.append(l)
		if l.z < -0.05:
			any_front = true
			var q := Vector2(l.x / -l.z / (ty * TWO_SHOT_ASPECT), l.y / -l.z / ty)
			lo = lo.min(q)
			hi = hi.max(q)
		else:
			any_behind = true
	if not any_front:
		return Rect2()
	if any_behind:
		for i in locals.size():
			var a: Vector3 = locals[i]
			if a.z >= -0.05:
				continue
			for j in locals.size():
				var b: Vector3 = locals[j]
				if b.z < -0.05:
					continue
				var t := (-0.05 - a.z) / maxf(b.z - a.z, 1e-6)
				var clip := a.lerp(b, t)
				var q := Vector2(clip.x / 0.05 / (ty * TWO_SHOT_ASPECT), clip.y / 0.05 / ty)
				lo = lo.min(q)
				hi = hi.max(q)
	lo = lo.clamp(Vector2(-1, -1), Vector2(1, 1))
	hi = hi.clamp(Vector2(-1, -1), Vector2(1, 1))
	return Rect2(lo, (hi - lo).max(Vector2.ZERO))


func shot_quality(c: Vector3, _ph: Vector3, _nh: Vector3, a: RigActor, n: RigActor) -> Dictionary:
	var ph := head_center(a)
	var nh := face_point(n)
	var others: Array = []
	var heads: Array = []
	if bubble != null:
		for id: int in bubble.npcs:
			var o: RigActor = bubble.npcs[id]
			if o != a and o != n and o.is_present() and not o.is_down() and c.distance_to(head_center(o)) < 5.0:
				others.append(head_center(o))
				heads.append(head_corners(o))
	var skip: Array[RID] = [a.get_rid(), n.get_rid()]
	var r := TalkLens.judge(get_world_3d().direct_space_state, c, nh, ph, n.rotation.y, PI if n.sitting == &"" else SEATED_TURN, others, skip)
	var dn := c.distance_to(nh)
	var top := head_top(n)
	var xf := TalkLens.aim(c, nh, TALK_PANEL_TOP, top)
	var fov := TalkLens.fov_of(c, nh, TALK_PANEL_TOP, top)
	var nr := screen_box(xf, head_corners(n), fov)
	var bystander_frac := 0.0
	var bystander_occludes := 0.0
	for k in heads.size():
		var br := screen_box_in_front(xf, heads[k], fov)
		bystander_frac = maxf(bystander_frac, br.get_area() / 4.0)
		# Two heads can only cover one another when their cones from the lens meet; a box with a corner behind the lens
		# is drawn over half the screen by screen_box_in_front, however far off to the side its head is.
		var dk := maxf(c.distance_to(others[k]), 0.1)
		var apart: float = ((others[k] as Vector3) - c).angle_to(nh - c)
		if dk < dn and nr.get_area() > 0.0 and apart < atan(TalkLens.HEAD_R * 1.3 / dk) + atan(0.5 / dn):
			bystander_occludes = maxf(bystander_occludes, br.intersection(nr).get_area() / nr.get_area())
	var foot := screen_box(xf, [nh - Vector3(0.0, 0.42, 0.0)], fov).position.y       # the shoulders, up the screen
	var floor_y := 1.0 - 2.0 * TALK_PANEL_TOP
	var crown := Vector3.ZERO                          # the middle of the hat's top: the box's own corners stand out past any hat
	var hc := head_corners(n)
	hc.sort_custom(func(p: Vector3, q: Vector3) -> bool: return p.y > q.y)
	var chin := Vector3.ZERO
	for k2 in mini(4, hc.size()):
		crown += hc[k2] * 0.25
		chin += hc[hc.size() - 1 - k2] * 0.25
	var crown_y := screen_box(xf, [crown], fov).end.y if hc.size() == 8 else nr.end.y
	var chin_y := screen_box(xf, [chin], fov).position.y if hc.size() == 8 else nr.position.y
	var in_frame := crown_y < 0.98 and chin_y > floor_y and foot > floor_y and absf(nr.get_center().x) < 0.35
	# The listener's own figure is not drawn in a talk (TalkLens.enter): their head can neither fill the picture nor hide the
	# face. (test_followups F1 holds the lens to it.)
	var face_hidden := 0.0
	var head_frac := 0.0
	var npc_head_frac := nr.get_area() / 4.0
	var seg := nh - c
	var t := clampf((ph - c).dot(seg) / maxf(seg.length_squared(), 1e-6), 0.0, 1.0)
	var wall: bool = int(r.hidden) > 0 or int(r.shoulders) < 2
	var ok: bool = bool(r.ok) and in_frame and dn >= TWO_SHOT_PORTRAIT_MIN - 0.02 and dn <= TWO_SHOT_PORTRAIT_MAX \
		and head_frac < TWO_SHOT_HEAD_FRAC and npc_head_frac < TWO_SHOT_SPEAKER_HEAD_FRAC and face_hidden <= TWO_SHOT_FACE_HIDDEN
	return {ok = ok, score = -float(r.cost), xf = xf, d_player = c.distance_to(ph), d_npc = dn, in_frame = in_frame, head_box = nr, shoulders_y = foot, crown_y = crown_y,
		sees_past = (c + seg * t).distance_to(ph), wall = wall, wall_clear = r.wall_clear, head_frac = head_frac,
		npc_head_frac = npc_head_frac, face_hidden = face_hidden, bystander_ok = not r.crossed, bystander_frac = bystander_frac,
		bystander_near = r.other_near, bystander_occludes = bystander_occludes, bystander_ray = r.crossed, off_face = r.off_face,
		front_facing = float(r.off_face) <= TalkLens.OFF_FACE_MAX, hidden = r.hidden, shoulders = r.shoulders,
		portrait_range_ok = (dn >= TWO_SHOT_PORTRAIT_MIN and dn <= TWO_SHOT_PORTRAIT_MAX)}


## Convenience inspection helper returning two-shot distance, LOS and portrait-framing metrics for any NPC.
func dialogue_camera_metrics(a: RigActor, n: RigActor) -> Dictionary:
	var xf := two_shot(a, n)
	var ph := a.global_position + Vector3(0, 1.45, 0)
	var nh := n.global_position + Vector3(0, 1.45 if n.sitting == &"" else 1.0, 0)
	return shot_quality(xf.origin, ph, nh, a, n)


## The interact rule (InteractPick, one rule for the whole game), held for this scene's player: the prompt and the
## key both ask interaction(), so they always agree.
var _interact_pick := InteractPick.new()
const PROP_BIAS_DEG := -30.0         # the hearth, the well and the thatch, and the way out: only when nothing else is looked at


## Everything E / T can reach from where the hero stands, as InteractPick candidates; each carries the result
## interaction() returns for it ("out"). The strongbox keeps its hard priority (bias_deg).
## Who bars the door on a killer, runs, kneels by the dead, calls the watch or fights has no "Hail and well met" for him.
const NOT_FOR_A_TALK: Array[StringName] = [&"hold", &"out", &"flee", &"kneel", &"calls", &"fight"]

func interaction_candidates() -> Array:
	var out: Array = []
	var a := pc.actor
	var feet := a.global_position
	for id: int in bubble.npcs:
		var n: RigActor = bubble.npcs[id]
		if not n.is_present() or n.is_down() or n.mode in NOT_FOR_A_TALK:
			continue
		out.append({"id": "npc:%d" % id, "pos": n.global_position, "reach": 3.0, "fixed": false,
			"out": {kind = "npc", id = id, name = bubble.store.first_name(id)}})
	out.append_array(talk_scenes.candidates())
	for i in _doors.size():
		var door: DungeonDoor = _doors[i]
		out.append({"id": "door:%d" % i, "pos": door.handle_position(), "reach": 2.6, "fixed": true,
			"out": {kind = "door", index = i, locked = door.locked, open = door.is_open}})
	var box: Dictionary = bubble.props["takings"]
	if not box.taken:
		out.append({"id": "strongbox", "pos": box.pos, "reach": 2.0, "fixed": true, "bias_deg": InteractPick.PRIORITY_DEG,
			"out": {kind = "strongbox", name = "Marta's strongbox"}})
	for prop_id: String in ["hearth", "well", "thatch"]:
		if bubble.props.has(prop_id):
			var pr: Dictionary = bubble.props[prop_id]
			out.append({"id": "prop:" + prop_id, "pos": pr.pos, "reach": 3.2, "fixed": true, "bias_deg": PROP_BIAS_DEG,
				"out": {kind = prop_id, name = String(pr.get("label", prop_id))}})
	for pair: Array in [["inn_activity", hearth_activities], ["inn_tales_gear", patron_tales_gear]]:
		var host: Variant = pair[1]
		if host == null or not is_instance_valid(host):
			continue
		var at: Dictionary = host.call(&"get_station_positions")
		for sid: String in at:
			out.append({"id": "%s:%s" % [pair[0], sid], "pos": at[sid], "reach": 2.9, "fixed": true, "station": sid, "host": host, "out_kind": pair[0]})
	if is_interior():
		var fwd := -pc.cam.global_basis.z
		if at_interior_exit(feet, fwd):
			out.append({"id": "flagon_exit", "pos": feet, "reach": 1.0, "fixed": true, "bias_deg": PROP_BIAS_DEG,
				"out": {kind = "flagon_exit", name = String(interior_entry.get("place", "")), dist = 0.0}})
	return out


## What E / T would do right now (the HUD prompt shows it): the thing the hero looks at (InteractPick), looked for
## along the lens's look from the hero's own feet (in third person the lens rides a boom up to 4 m back).
func interaction() -> Dictionary:
	if pc == null:
		return {}
	var a := pc.actor
	if a.is_down():
		return {}
	var fwd := -pc.cam.global_basis.z
	var t := _interact_pick.pick(interaction_candidates(), a.global_position, fwd)
	if t.is_empty():
		return {}
	if t.has("station"):
		var rec: Dictionary = (t.host as Object).call(&"find_nearest_station", t.pos, 0.05)
		return {
			kind = String(t.out_kind),
			station_id = String(t.station),
			name = String(rec.get("short_label", "")),
			prompt_label = String(rec.get("prompt_label", "")),
			verb = String(rec.get("verb", rec.get("prompt_label", ""))),
			dist = float(t.distance_m),
			at = t.pos,
		}
	var res: Dictionary = (t.out as Dictionary).duplicate()
	if not res.has("dist") and res.kind != "door" and res.kind != "strongbox":
		res["dist"] = float(t.distance_m)
	res["at"] = t.pos                    # where the thing stands: the HUD sets its prompt to that side (round nine)
	return res


# ------------------------------------------------------------------ WS2: the door back to the valley

## True when the Flagon was entered through the valley's tavern door (so its door leads back out).
func is_interior() -> bool:
	return not interior_entry.is_empty()


## The Flagon's people live in the town outside its door: under its name, its ruler and this journey's world (QA AUDIT_8; until
## now they had a town and a lord of their own). A room built ahead, before he is at the door, is told when he comes in.
func _lodge_in_the_town() -> void:
	var la: Node = FlagonDoor.launcher_of(self) if is_interior() else null
	if la == null or bubble == null:
		return
	for k: StringName in [&"_parked_valley", &"active_world"]:
		var v: Variant = la.get(k)
		if v is LivingValley and is_instance_valid(v) and (v as LivingValley).session != null:
			var d: Variant = (v as LivingValley).session.get(&"deeds")
			if d != null and is_instance_valid(d):
				TownWorld.lodge(bubble.store, (d as Object).get(&"store"))
			return


## The valley's minute of the day becomes the inn's: the evening store starts at 18:00 and runs on to it (a day
## visit opens the next morning's room). Runs before the first player joins, so arrival stamps count from here.
func _sync_interior_clock() -> void:
	if bubble == null or bubble.store == null:
		return
	if is_interior():
		var town := String(interior_entry.get("place", ""))
		if town != "":                                   # the room stands in the journey's town: nobody in it is of Brackenford
			bubble.dialogue.overrides["settlement"] = town
			bubble.barks.overrides["settlement"] = town
	if is_interior() or road_minute >= 0:
		var want := int(interior_entry.get("minute", -1)) if is_interior() else road_minute
		if want >= 0:
			var delta := posmod(want - posmod(int(bubble.store.tick), 1440), 1440)
			if delta > 0:
				bubble.advance_minutes(delta)
	_interior_start_tick = int(bubble.store.tick)


## P1 perf: the Flagon kept warm (RealmLauncher parks it while the player is back in the valley) is walked into
## again: the new door config (the valley's minute, the place), the inn's clock run on to that minute, and the player
## on the threshold facing in, as a fresh build would put them.
func reenter_interior(cfg: Dictionary) -> Dictionary:
	apply_sky_globals()   # P1 perf: a kept inn's water mirrors its own dark, not the valley's last sky
	apply_session_config(cfg)
	_lodge_in_the_town()
	_sync_interior_clock()
	if arrival_director != null:      # the card says the hour he came back at
		arrival_director.place = String(interior_entry.get("place", ""))
		if hud != null:
			hud.set_arrival_horizon(arrival_director.horizon_prompt_for(local_slot))
	# inn-purse: this visit's purse and satchel (the valley's, as they are at the door), as a fresh build takes them.
	var jp := InnJourneyPurse.find(self)
	if jp != null and cfg.get("journey_purse") is Dictionary and not (cfg["journey_purse"] as Dictionary).is_empty():
		jp.seed_from(cfg["journey_purse"] as Dictionary, item_ledger, bubble.store, jp.person, local_slot)
	_sync_inn_gear_and_loadout()
	OrientationInteriorCard.reset(self)
	var a: RigActor = pc.actor if pc != null else null
	if a != null and is_instance_valid(a):
		var at: Vector3 = bubble.spawn_at if bubble != null and bubble.spawn_at is Vector3 else vpos(ARRIVE_V) + Vector3(0, 0.05, 0)
		a.global_position = at
		a.velocity = Vector3.ZERO
		a.rotation.y = OLD_SPAWN_YAW if control_oldspawn else SPAWN_YAW
		a.face_yaw = a.rotation.y
		pc.cam_yaw = a.rotation.y + PI
		a.reset_physics_interpolation()
		if not control_oldspawn:
			ArrivalViewT.start(pc, self)
		if pc.cam != null:
			pc.cam.make_current()
	return {"ok": true, "minute": int(interior_entry.get("minute", -1)), "start_tick": _interior_start_tick}


## Game minutes since the player came in (the valley's clock moves on by this much when they walk out).
func interior_elapsed_minutes() -> int:
	if bubble == null or bubble.store == null or _interior_start_tick < 0:
		return 0
	return maxi(0, int(bubble.store.tick) - _interior_start_tick)


## The two torches by the door light whoever comes in: their own flames, a little off the wall, so that the light falls on
## a back and on the floor and not only on the stones behind them.
func _light_the_way_in() -> void:
	var way := vpos(DOORWAY_V)
	for p: Vector3 in builder.anchors.get("torches", []):
		var at := vpos(p)
		var off := way - at
		if absf(off.x) < 2.5 and off.z > 0.5 and off.z < 5.0:
			# Its own small light, without shadows: as a pooled torch it stood nearest the eye, took the shadow slot and
			# threw the taproom's bodies into its cube (shadow draws 34 -> 144, ws9 census inn 176 of 170).
			var look: Dictionary = LightPool.LOOK[LightPool.Kind.TORCH]
			var fill := OmniLight3D.new()
			fill.name = "DoorFill"
			fill.light_color = look.color
			fill.light_energy = float(look.energy) * 0.8     # round eight: warm enough to read a face at the door
			fill.omni_range = 5.0
			fill.omni_attenuation = float(look.atten)
			fill.light_specular = 0.2
			fill.shadow_enabled = false
			add_child(fill)
			fill.global_position = at + Vector3(signf(off.x) * 1.0, 0.5, 0.4)
	# Round eight: the bar's lamp. Marta's face and the counter read from the door (no shadow: a fill, like the door's).
	var bar := OmniLight3D.new()
	bar.name = "BarLamp"
	bar.light_color = Color(1.0, 0.74, 0.45)
	bar.light_energy = 1.1
	bar.omni_range = 4.5
	bar.omni_attenuation = 1.2
	bar.light_specular = 0.15
	bar.shadow_enabled = false
	add_child(bar)
	bar.global_position = vpos(BAR_LAMP_V)
	# The fire at the end of the room is what one comes in for: it lights the boards before it, and is seen from the door.
	for h: Vector3 in builder.anchors.get("hearth", []):
		var fire := vpos(h)
		if fire.distance_to(way) < 9.0:
			lights.add(LightPool.Kind.FIRE, fire + Vector3(signf(way.x - fire.x) * 2.2, 1.1, 0.0), 1.1)
			_flame(HEARTH_FIRE_V, 2.2, 48)               # live fire on the hearth's logs, in the firebox under the spit


## Between the threshold and the doorway the player arrived in, turned toward the way out.
func at_interior_exit(feet: Vector3, fwd: Vector3) -> bool:
	var ex := Geometry3D.get_closest_point_to_segment(feet, vpos(SPAWN_V), vpos(DOORWAY_V))
	if Vector2(feet.x - ex.x, feet.z - ex.z).length() > INTERIOR_EXIT_REACH_M or absf(feet.y - ex.y) > 1.5:
		return false
	return Vector2(fwd.x, fwd.z).normalized().dot(Vector2(0.0, -1.0)) > 0.3


## inn-purse: the journey's purse and satchel as they leave through the door (RealmLauncher.leave_interior hands
## them to the valley): {slot, coin_in, coin_out, ledger_in, ledger_out}; {} for `--scene inn` and F7.
func journey_purse_out() -> Dictionary:
	var jp := InnJourneyPurse.find(self)
	return jp.export_out() if jp != null else {}


## After a save from inside (RealmLauncher.save_journey_from_interior): the purse as the valley now has it is the new zero.
func rebase_interior_purse(jp: Dictionary) -> void:
	var p := InnJourneyPurse.find(self)
	if p != null and not jp.is_empty():
		interior_purse = jp.duplicate(true)
		p.seed_from(jp, p.ledger, p.store, p.person, p.slot)


## Walks back out through the door into the valley (deferred: the launcher frees this scene).
## Marta's word about the room (FlagonRoom), for one who came in by the valley's door: elsewhere there is no night to sell.
var _marta_resp: Dictionary = {}

func _with_room(resp: Dictionary) -> Dictionary:
	if bool(resp.get("closed", false)) or not is_interior() or int(resp.get("npc", 0)) != int(bubble.store.person_by_key(&"marta")):
		return resp
	OrientationInteriorCard.marta_spoke(self)
	var v: Variant = FlagonDoor.launcher_of(self).get(&"_parked_valley") if FlagonDoor.launcher_of(self) != null else null
	if v is LivingValley and is_instance_valid(v):
		resp = ValleyOrientation.marta_opens(v, resp, bubble.store)
	_marta_resp = resp
	var out := resp.duplicate(false)
	out["menu"] = FlagonRoom.with_row(resp.get("menu", []))
	return out


## The room's own people and what they know of the town, on the page of a talk.
func _usual_talk(resp: Dictionary) -> Dictionary:
	return _with_room(ValleyStories.inn_decorate(self, ValleyErrandTalk.inn_decorate(self, ValleyWaysDown.inn_decorate(self, resp))))


var _offered: Dictionary = {}          # what the talk now offers, all of it; the page shows what TalkMenu makes of it


## Whatever is shown on the talk's page comes through here: a scene's rows stand in place of the usual ones while it runs.
func _show_talk(resp: Dictionary) -> void:
	var opening := not panel.visible or talk_npc != int(resp.get("npc", talk_npc))
	talk_npc = int(resp.get("npc", talk_npc))
	panel.text_scale = float(world_hud.text_scale) if world_hud != null else 1.0
	_offered = resp if bool(resp.get("turned", false)) else talk_scenes.dress(resp)
	panel.show_response(talk_scenes.page(_offered, opening))


## Whoever must fight, flee or put out a fire ends the talk and says so.
func _called_away() -> void:
	var n: RigActor = bubble.npcs.get(talk_npc) if panel != null and panel.visible and talk_npc > 0 else null
	if n == null or bool(_offered.get("closed", false)) or ResidentTalk.planted_mute:
		return
	var mode := StringName(n.get(&"mode"))
	if not mode in [&"fight", &"flee", &"fire"]:
		return
	panel.close()
	n.set(&"talk_to", null)            # nobody keeps them any more: they come back to their place by themselves
	var says: Array = TalkMenu.doc()["called_away"]["fire" if mode == &"fire" else "fight"]
	BarkLabel.spawn(bubble, n.global_position + Vector3.UP * 1.9, String(says[posmod(talk_npc, says.size())]), 3.4, 90, talk_npc)


## Speak to somebody of the room: on their scene when one is theirs, else as usual.
func talk_to(npc: int) -> void:
	var resp := talk_scenes.open(npc)
	if resp.is_empty():
		if npc > 0:
			send(&"dialogue_choice", {"npc": npc, "choice": "open"})
		return
	_say_scene(resp)


func _say_scene(resp: Dictionary) -> void:
	var rig := talk_scenes.rig_of(int(resp["npc"]))
	if rig != null:
		ResidentTalk.play_lines(rig, int(resp["npc"]), resp["lines"], 0, pc.actor)
	if int(resp["npc"]) > 0:
		bubble.npcs[int(resp["npc"])].talk_to = pc.actor      # no command opened this talk, so nothing else keeps her here
	_show_talk(resp)


## True when `choice` was a scene's (TalkScenes) and has been answered.
func _scene_choice(npc: int, choice: String) -> bool:
	var resp := talk_scenes.choose(npc, choice)
	if resp.is_empty():
		return false
	if bool(resp["closed"]):
		panel.close()                      # she keeps her place in it
		if npc > 0:
			bubble.npcs[npc].talk_to = null
	elif resp.has("service"):
		var ask := String(resp["service"])
		_marta_resp = resp
		if ask.begins_with(FlagonRoom.ASK):
			_room_choice(ask)
		else:
			panel.choice_selected.emit(npc, ask)
	elif resp.has("after"):
		resp["menu"] = resp["after"]
		_say_scene(resp)
	elif bool(resp.get("scene_over", false)) and npc > 0:
		_say_scene(_usual_talk(resp))
	else:
		_say_scene(resp)
	return true


func _room_choice(choice: String) -> void:
	var launcher := FlagonDoor.launcher_of(self)
	if _marta_resp.is_empty() or launcher == null:
		return
	if choice == FlagonRoom.TAKE:
		action_leave_interior(true)
		return
	var v: Variant = launcher.get(&"_parked_valley")
	var vs: ValleySession = (v as LivingValley).session if v is LivingValley and is_instance_valid(v) else null
	var sf: ValleySurfaces = vs.surfaces if vs != null else null
	var jp := InnJourneyPurse.find(self)
	var minute := int((launcher.get(&"active_interior") as Dictionary).get("minute", 1080)) + interior_elapsed_minutes()
	_show_talk(FlagonRoom.answer(_marta_resp, choice, _marta_resp.get("menu", []), sf.room_rate(FlagonRoom.INN_ID, local_slot) if sf != null else ValleySurfaces.INN_ROOM_RATE,
		int(jp.readings()["authority"]) if jp != null and jp.is_active() else (sf.coin_of(local_slot) if sf != null else 0), FlagonRoom.wake_at(minute),
		FlagonRoom.refusal(vs, local_slot, minute), ValleyRegard.room_words(vs, local_slot, "room_said") if vs != null else ""))


## `to_room`: he has taken Marta's room: the way out leads through the night (RealmLauncher.leave_interior).
func _taken_out(slot: int, guard: String) -> void:
	if slot == local_slot:
		action_leave_interior(false, {"taken": guard})


func action_leave_interior(to_room: bool = false, more := {}) -> Dictionary:
	if not is_interior():
		return {"ok": false, "reason": "not_an_interior"}
	var launcher := FlagonDoor.launcher_of(self)
	if launcher == null:
		return {"ok": false, "reason": "no_launcher"}
	if panel != null and panel.visible:
		panel.close()
	launcher.call_deferred(&"leave_interior_veiled" if launcher.has_method(&"leave_interior_veiled") else &"leave_interior",
		{"slot": local_slot, "interior_elapsed_min": interior_elapsed_minutes(), "to_room": to_room}.merged(more))  # P1 perf: behind the loading card
	return {"ok": true, "deferred": true, "elapsed_min": interior_elapsed_minutes()}


## The save and load keys while a talk, a page or a game of the room is open (LivingValley has the same).
func _quick_key_over_a_page(event: InputEvent) -> bool:
	var saves := InputMap.has_action(&"quick_save") and event.is_action_pressed(&"quick_save")
	var loads := InputMap.has_action(&"quick_load") and event.is_action_pressed(&"quick_load")
	if not (saves or loads) or (menu != null and menu.visible) or (world_hud != null and world_hud.is_dev_console_open()):
		return false
	if not ((panel != null and panel.visible) or is_inn_activity_open() or is_inn_tales_gear_open() or (world_hud != null and world_hud.is_screens_open())):
		return false
	var said := ""
	if saves:
		said = ScreenWords.w("inn.evening.journey_saved") if bool(quicksave().get("ok", false)) else ScreenWords.w("inn.evening.the_journey_could_not_be_saved")
	else:
		var caps := preload("res://ui/kit/ui_keycap.gd")
		said = ScreenWords.w("inn.evening.close_this_first_then_takes_you", {"caps": caps.action_text(&"quick_load", caps.pad_connected())})
	if _over_page == null:
		_over_page = OverPageLine.new()
		add_child(_over_page)
	_over_page.say(said, world_hud.text_scale if world_hud != null else 1.0)
	get_viewport().set_input_as_handled()
	return true


var _over_page: OverPageLine = null


## Playtest 3, A9: a rest ("Rest until evening" in the pause menu, or N beside the keys of the pages) held the keys until
## the next evening with one line of text to say so, and stood still under every page he opened to find out why. Now any
## key a player tries ends it: walking, E, jump, Esc, N.
const REST_ENDS: Array[StringName] = [&"move_forward", &"move_back", &"move_left", &"move_right", &"jump", &"interact", &"pause", &"rest_wait"]

func _rest_broken_by(event: InputEvent) -> bool:
	if bubble == null or not bool(bubble.resting) or event.is_echo() or (menu != null and menu.visible) or _is_world_hud_modal_open():
		return false
	for a: StringName in REST_ENDS:
		if InputMap.has_action(a) and event.is_action_pressed(a):
			bubble.break_rest()
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if pc == null:
		return
	if _quick_key_over_a_page(event):
		return
	if _rest_broken_by(event):
		get_viewport().set_input_as_handled()
		return
	if is_inn_activity_open():
		var close_act := event.is_action_pressed(&"pause") \
			or (InputMap.has_action(&"menu_back") and event.is_action_pressed(&"menu_back")) \
			or (InputMap.has_action(&"ui_cancel") and event.is_action_pressed(&"ui_cancel"))
		if close_act:
			action_close_inn_activity()
			get_viewport().set_input_as_handled()
		return
	if is_inn_tales_gear_open():
		var close_tg := event.is_action_pressed(&"pause") \
			or (InputMap.has_action(&"menu_back") and event.is_action_pressed(&"menu_back")) \
			or (InputMap.has_action(&"ui_cancel") and event.is_action_pressed(&"ui_cancel"))
		if close_tg:
			action_close_inn_tales_gear()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"pause"):
		if (panel != null and panel.visible) or (world_hud != null and world_hud.is_any_modal_open()):
			return
		for n: Node in get_tree().get_nodes_in_group(&"back_key_takers"):   # windows outside the scene: the waypost's journal
			if bool(n.call(&"back_is_taken")):
				return
		if menu != null:
			menu.open()
			get_viewport().set_input_as_handled()
		return
	if world_hud != null and world_hud.is_screens_open():
		var vp := get_viewport()
		var focus_owner := vp.gui_get_focus_owner() if vp != null else null
		if focus_owner is LineEdit or focus_owner is TextEdit:
			return
		if event.is_action_pressed(&"toggle_style"):
			world_hud.toggle_screen(&"market")
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed(&"crouch"):
			world_hud.toggle_screen(&"crafting")
			get_viewport().set_input_as_handled()
			return
		return
	if world_hud != null and world_hud.is_dev_console_open():
		return
	if event.is_action_pressed(&"toggle_help"):
		if hud != null:
			hud.toggle_help()
			get_viewport().set_input_as_handled()
		return
	if not pc.input_enabled:
		return
	if InputMap.has_action(&"quick_save") and event.is_action_pressed(&"quick_save"):
		quicksave()
		get_viewport().set_input_as_handled()
		return
	if InputMap.has_action(&"quick_load") and event.is_action_pressed(&"quick_load"):
		quickload()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"interact"):
		var it := interaction()
		if hud != null and bool(hud.offers_nothing(it)):
			it = {}                       # the HUD has no words for it yet, so the key does nothing
		match String(it.get("kind", "")):
			"npc":
				talk_to(int(it.id))
			"door":
				send(&"use", {"target": "door:%d" % int(it.index)})
			"hearth", "well", "thatch":
				send(&"use", {"target": "prop:%s" % String(it.kind)})
			"inn_activity":
				action_open_inn_activity(String(it.get("station_id", "")), local_slot)
			"inn_tales_gear":
				action_open_inn_tales_gear(String(it.get("station_id", "")), local_slot)
			"flagon_exit":
				action_leave_interior()
			# Nothing in view, or only what the take key does: the HUD offers this key nothing, and it does nothing (it
			# used to open the nearest table behind his back).
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"steal"):
		var it := interaction()
		if String(it.get("kind", "")) == "npc" and not bool(it.get("placed", false)):
			send(&"take_item", {"from": int(it.id), "item": "purse"})
		elif String(it.get("kind", "")) == "strongbox":
			send(&"take_item", {"from": int(bubble.props.takings.owner), "item": "takings"})
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"swap_weapon"):
		action_cycle_weapon_slot(1)
		get_viewport().set_input_as_handled()
	elif QuickBar.cell_of_event(event) != 0:
		action_press_cell(QuickBar.cell_of_event(event))
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"cast_bolt"):
		cast_readied()                  # one cast key: a touch at what is in reach, else the bolt (Stage 3)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"spell_radial"):
		spell = (spell + 1) % SPELLS.size()
		if hud != null:
			hud.add_caption(ScreenWords.w("inn.evening.spell", {"spells": SPELLS[spell].name}), "ui")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"rest_wait"):
		send(&"request_compression", {"factor": 60.0, "until": "evening"})
		get_viewport().set_input_as_handled()


## Casts the selected substance: the bolt at whatever the crosshair is on (a world point), or a touch.
## Reach of the touch form, from the eye: what the crosshair rests on within this takes the touch, else the bolt.
const TOUCH_REACH_FROM_EYE_M := 2.4


## The one cast: the readied spell's touch form at what is within reach under the crosshair, else its bolt.
func cast_readied() -> void:
	var eye := pc.cam.global_position
	var fwd := -pc.cam.global_basis.z
	var q := PhysicsRayQueryParameters3D.create(eye, eye + fwd * TOUCH_REACH_FROM_EYE_M, 1 | RigActor.ACTOR_LAYER)
	q.exclude = [pc.actor.get_rid()]
	cast(not get_world_3d().direct_space_state.intersect_ray(q).is_empty())


func cast(touch: bool) -> void:
	var sp: Dictionary = SPELLS[spell]
	var eye := pc.cam.global_position
	var fwd := -pc.cam.global_basis.z
	var q := PhysicsRayQueryParameters3D.create(eye, eye + fwd * 40.0, 1 | RigActor.ACTOR_LAYER)
	q.exclude = [pc.actor.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var point: Vector3 = hit.position if not hit.is_empty() else eye + fwd * 40.0
	send(&"cast", {"spell": sp.touch if touch else sp.bolt, "point": point})


# ------------------------------------------------------------------ feedback

func _actor_noise(kind: StringName, at: Vector3) -> void:
	if audio_bridge != null:
		return
	if _audio == null:
		return
	match kind:
		&"hit_head", &"hit_torso", &"hit_arm", &"hit_leg":
			_audio.play(&"door_close", at, -8.0)
		&"block", &"parry":
			_audio.play(&"door_locked", at, -6.0)


## Blood on a landed hit (Blood: the same for the inn as for the valley and the dungeons; the setting is gameplay.gore).
## What he has it from: the blow's own record (RigActor.receive_hit), so the wound is where the blade was.
func _gore(a: RigActor, info: Dictionary) -> void:
	var dmg := float(info.get("damage", 0.0))
	if a.last_hit != info or dmg <= 0.0 or info.get("result", &"hit") in [&"block", &"parry", &"parried"]:
		return
	var by := info.get("attacker") as RigActor
	var held: Array = []
	if by != null and is_instance_valid(by) and not (info.get("kind", &"swing") in [&"arrow", &"spell"]):
		held.append(by.weapon)
		if pc != null and by == pc.actor and pc.vm != null:
			held.append(pc.vm.weapon)
	var dir: Vector3 = info.get("push", info.get("dir", Vector3.FORWARD))
	dir.y = 0.0
	var side := {&"right": -1.0, &"left": 1.0}.get(info.get("swing", &""), 0.0) as float
	Blood.on(self).blow({"at": info.get("point", a.global_position + Vector3(0.0, 1.1, 0.0)), "dir": dir,
		"swing": dir.cross(Vector3.UP) * side if side != 0.0 else dir + Vector3.DOWN * 0.4,
		"way": Blood.way_of("", String(info.get("dtype", "cut")), String(info.get("family", &""))), "species": "human", "share": dmg / maxf(1.0, a.vitals.max_hp),
		"heavy": bool(info.get("heavy", false)), "kill": a.dead or a.vitals.hp <= 0.0, "zone": String(info.get("zone", &"torso")), "rig": a.rig, "weapon": held,
		"by": by.rig if by != null and is_instance_valid(by) else null})


func headless_mode() -> bool:
	return DisplayServer.get_name() == "headless"
