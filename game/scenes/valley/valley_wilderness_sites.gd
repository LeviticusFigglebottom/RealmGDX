class_name ValleyWildernessSites
extends Node3D
## Playable Living Valley Wilderness Exploration Sites (Wave 9C).
##
## Mounts 4 distinct, grounded 3D wilderness landmarks on the countryside meadows & woodland
## slopes outside Belorgard square (flush on real terrain height abs(y - terrain_h) <= 0.15 m,
## strictly clear >= 6.0 m from ALL 5 Wave 5 Waystones, 6 Wave 7 Activity Stations,
## 3 Wave 8A Road Encounters, and hamlet buildings):
##   1. herbalist_glade         -> Moonwort Herbalist Glade (HerbalismSim + ItemLedger)
##   2. standing_stone_shrine   -> Elder Moss Standing-Stone Wayshrine (AstronomyOmensSim + WeatherClimateSim + AdaptiveMusicDirector)
##   3. wildlife_tracking_blind -> Stag-Hollow Spoor & Hunter's Blind (WildlifeEcologySim, G-33 colour-blind shape tags)
##   4. quarry_outcrop          -> Old Quarry Ore Outcrop & Prospector's Cairn (MiningFoundrySim + ItemLedger)
##
## Strictly MULTIPLAYER_READY:
##   - All discoveries, gathered herbs, lit shrines, census counts & ore yields keyed by `player_slot: int`
##     via `register_slot(slot_id, ...)`
##   - ZERO player singletons, ZERO raw KEY_* / MOUSE_BUTTON_* enums, ZERO raw RNG (RealmRng only)
##   - Lossless JSON-safe `$i64` persistence via `export_state_dict() -> Dictionary` and
##     `import_state_dict(state: Dictionary) -> bool` (ZERO var_to_bytes / store_var)
##   - Clean 0-orphan teardown via `prepare_for_teardown()`.

signal site_opened(slot_id: int, site_id: String)
signal site_closed(slot_id: int, site_id: String)
signal site_action_executed(slot_id: int, site_id: String, action_id: String, receipt: Dictionary)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _SkinLib = preload("res://ui/ui_skin.gd")
const _KeyCapKit = preload("res://ui/kit/ui_keycap.gd")

const SCHEMA_FORMAT := "realm_valley_wilderness_sites/1"
const SCHEMA_VERSION := 1
const INTERACT_RADIUS_M := 4.5
const MAX_SLOT_ID := 120

## Strictly positive 64-bit domain tag (> 2^53 - 1) exercising lossless $i64 JSON persistence.
const WILDERNESS_STATE_TAG := 0x7100000000000000

const SITE_ORDER: Array[String] = [
	"herbalist_glade",
	"standing_stone_shrine",
	"wildlife_tracking_blind",
	"quarry_outcrop",
]

const BOTANICAL_SPECIES_CYCLE: Array[String] = [
	"sunbloom",
	"feverfew",
	"evergreen_yarrow",
	"crimson_bloodcap",
]

const OMEN_BLESSING_CYCLE: Array[String] = [
	"omen_comet",
	"omen_blood_moon",
	"omen_solar_eclipse",
]

const SPOOR_CYCLE: Array[Dictionary] = [
	{"species_id": "red_deer", "kind": "hoofprint", "heading_base": 65},
	{"species_id": "dire_wolf_pack", "kind": "claw_bark", "heading_base": 145},
	{"species_id": "wild_boar", "kind": "scat_sign", "heading_base": 230},
]

const SITE_SPECS: Array[Dictionary] = [
	{
		"id": "herbalist_glade",
		"title": "valley.wilderness_sites.the_herb_beds",
		"short_label": "valley.wilderness_sites.herbalist_glade",
		"sim_label": "valley.wilderness_sites.field_apothecary_wild_herbs",
		"voxel": Vector3i(380, 37, 64),
		"accent_hex": "#6dc986",
		"trim_hex": "#2e5c42",
		"motto": "valley.wilderness_sites.moonwort_comfrey_and_wild_thyme",
		"actions": [
			{
				"id": "gather_herbs",
				"label": "valley.wilderness_sites.n_1_gather_moonwort_and_comfrey",
				"hint": "valley.wilderness_sites.cut_the_flowering_stems_and",
				"cue": "step_grass",
			},
			{
				"id": "brew_poultice",
				"label": "valley.wilderness_sites.n_2_make_a_poultice",
				"hint": "valley.wilderness_sites.steep_and_grind_dried_feverfew",
				"cue": "mug_set",
			},
			{
				"id": "log_botanical_note",
				"label": "valley.wilderness_sites.n_3_press_a_leaf_into_your_herbal",
				"hint": "valley.wilderness_sites.a_herb_you_have_pressed_is_a",
				"cue": "page_turn",
			},
		],
	},
	{
		"id": "standing_stone_shrine",
		"title": "valley.wilderness_sites.elder_moss_standing_stone",
		"short_label": "valley.wilderness_sites.moss_wayshrine",
		"sim_label": "valley.wilderness_sites.ancient_wayshrine_stars_sky",
		"voxel": Vector3i(580, 37, 64),
		"accent_hex": "#7ac7d6",
		"trim_hex": "#35535e",
		"motto": "valley.wilderness_sites.carved_basalt_monolith_circle",
		"actions": [
			{
				"id": "read_celestial_alignment",
				"label": "valley.wilderness_sites.n_1_read_celestial_alignment",
				"hint": "valley.wilderness_sites.study_the_moons_phase_rising",
				"cue": "ui_notice_chime",
			},
			{
				"id": "light_offering_candle",
				"label": "valley.wilderness_sites.n_2_light_wayfarers_offering",
				"hint": "valley.wilderness_sites.kindle_an_amber_candle_in_the",
				"cue": "matter_ignite",
			},
			{
				"id": "invoke_roadfarer_blessing",
				"label": "valley.wilderness_sites.n_3_invoke_roadfarers_blessing",
				"hint": "valley.wilderness_sites.speak_the_old_travellers_prayer",
				"cue": "spell_sanctity_cast",
			},
		],
	},
	{
		"id": "wildlife_tracking_blind",
		"title": "valley.wilderness_sites.the_hunters_blind",
		"short_label": "valley.wilderness_sites.hunters_blind",
		"sim_label": "valley.wilderness_sites.woodland_blind_tracks_wind_game",
		"voxel": Vector3i(44, 37, 356),
		"accent_hex": "#d9a54a",
		"trim_hex": "#5a4224",
		"motto": "valley.wilderness_sites.pine_boughs_woven_into_a_wall_a",
		"actions": [
			{
				"id": "inspect_spoor",
				"label": "valley.activity_stations.n_1_read_the_tracks",
				"hint": "valley.wilderness_sites.hoofprints_in_the_mud_clawed",
				"cue": "step_grass",
			},
			{
				"id": "check_wind_scent",
				"label": "valley.activity_stations.n_2_test_the_wind",
				"hint": "valley.wilderness_sites.learn_how_near_you_can_go",
				"cue": "spell_air_cast",
			},
			{
				"id": "submit_wildlife_census",
				"label": "valley.wilderness_sites.n_3_count_the_herds_and_packs",
				"hint": "valley.activity_stations.how_much_game_there_is_and_how",
				"cue": "page_turn",
			},
		],
	},
	{
		"id": "quarry_outcrop",
		"title": "valley.wilderness_sites.the_old_quarry",
		"short_label": "valley.wilderness_sites.quarry_outcrop",
		"sim_label": "valley.wilderness_sites.prospectors_cairn_iron_seam",
		"voxel": Vector3i(388, 37, 714),
		"accent_hex": "#cf7e4b",
		"trim_hex": "#4a3833",
		"motto": "valley.wilderness_sites.stepped_stone_with_a_red_vein",
		"actions": [
			{
				"id": "chip_ore_seam",
				"label": "valley.wilderness_sites.n_1_chip_at_the_seam",
				"hint": "valley.wilderness_sites.iron_near_the_surface_for",
				"cue": "clang_metal",
			},
			{
				"id": "assay_mineral_purity",
				"label": "valley.wilderness_sites.n_2_try_the_ore",
				"hint": "valley.wilderness_sites.wash_some_and_weigh_it_to_see",
				"cue": "step_stone_1",
			},
			{
				"id": "load_salvaged_ore",
				"label": "valley.wilderness_sites.n_3_load_ore_for_the_haulers",
				"hint": "valley.wilderness_sites.they_come_by_once_a_day_and_pay",
				"cue": "ui_coin_clink",
			},
		],
	},
]

var world_seed: int = 4242
var default_slot: int = 0

## Live canonical simulators (RefCounted, zero singletons, strict per-slot isolation).
var herbalism_sim: HerbalismSim = null
var astronomy_sim: AstronomyOmensSim = null
var weather_sim: WeatherClimateSim = null
var wildlife_sim: WildlifeEcologySim = null
var mining_sim: MiningFoundrySim = null
var _local_ledger: ItemLedger = null

## Optional runtime scene bindings (cleared cleanly in prepare_for_teardown()).
var _world: ValleyWorld = null
var _session: ValleySession = null
var _item_ledger: ItemLedger = null
var _sound_bank: SoundBank = null
var _audio_bridge: WorldAudioBridge = null
var _caption_strip: CaptionStrip = null
var _orchestrator: WorldHudOrchestrator = null
var _chronicle_synced: bool = false

## Site placements & 3D visual nodes.
var _sites: Array[Dictionary] = []
var _by_id: Dictionary = {}
var _visual_nodes: Dictionary = {} # site_id -> Node3D
var _shrine_candle_light: OmniLight3D = null

## Per-slot isolated state & telemetry (slot_id: int -> Dictionary).
var _slot_states: Dictionary = {}
var _total_actions: int = 0
var _last_action_receipt: Dictionary = {}
var _last_music_transition: Dictionary = {}

## Upright UiSkin Interactive Overlay (CanvasLayer).
## This system's modal is the shared right-side interaction card (res://ui/interaction_card_presenter.gd).
var _presenter: InteractionCardPresenter = null
## The card the modal is shown on, for tools and tests that walk its text (null before the first open).
var _modal_layer: Node = null

var _active_site_id: String = ""
var _active_slot_id: int = 0
var _modal_open: bool = false
var _modal_skin_id: String = "hearthfolk"
var _text_scale: float = 1.0
var _vp_connected: bool = false
var _torn_down: bool = false


func _init(p_seed: int = 4242) -> void:
	var zzt := Time.get_ticks_usec()
	world_seed = p_seed
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _init:237")
	_ensure_simulators()


func _ready() -> void:
	var zzt := Time.get_ticks_usec()
	name = "ValleyWildernessSites"
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _ready:242")
	_ensure_simulators()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _ready:243")
	_ensure_modal_built()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _ready:244")
	var vp := get_viewport()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _ready:245")
	if vp != null and not vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.connect(_on_viewport_resized)
		_vp_connected = true


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	prepare_for_teardown()


# ==============================================================================
# Lifecycle, Bindings & Zero-Orphan Teardown
# ==============================================================================

func _ensure_simulators() -> void:
	var zzt := Time.get_ticks_usec()
	if weather_sim == null:
		weather_sim = WeatherClimateSim.new(world_seed + 907, "temperate_meadow", 720, true)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _ensure_simulators:261")
	if herbalism_sim == null:
		herbalism_sim = HerbalismSim.new(world_seed + 911, 720, true)
		herbalism_sim.sync_weather_from_sim(weather_sim)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _ensure_simulators:264")
	if astronomy_sim == null:
		astronomy_sim = AstronomyOmensSim.new(world_seed + 919, 1440, "clear")
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _ensure_simulators:266")
	if wildlife_sim == null:
		wildlife_sim = WildlifeEcologySim.new(world_seed + 929)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _ensure_simulators:268")
	if mining_sim == null:
		mining_sim = MiningFoundrySim.new(world_seed + 937, 1440, 50)
		_seed_fallback_mining_settlements()


func _seed_fallback_mining_settlements() -> void:
	var zzt := Time.get_ticks_usec()
	if mining_sim == null or not mining_sim.settlements.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _seed_fallback_mining_settlements:276")
	mining_sim.settlements = [
		{
			"settlement_index": 0,
			"chronicle_settlement_id": 1001,
			"name": ScreenWords.w("valley.wilderness_sites.belorgard_quarry"),
			"population": 240,
			"immigrant_miners": 0,
			"chronicle_realm_id": 1,
			"realm_name": ScreenWords.w("valley.wilderness_sites.belorgard_march"),
			"culture_id": "hearthfolk",
			"geology_terrain": "mountain",
			"biome_id": "alpine",
			"royalty_bp": 1000,
			"metal_index_bp": 10500,
			"silver_rush_count": 0,
		},
		{
			"settlement_index": 1,
			"chronicle_settlement_id": 1002,
			"name": ScreenWords.w("valley.wilderness_sites.redmere_hills"),
			"population": 195,
			"immigrant_miners": 0,
			"chronicle_realm_id": 1,
			"realm_name": ScreenWords.w("valley.wilderness_sites.belorgard_march"),
			"culture_id": "hearthfolk",
			"geology_terrain": "hill",
			"biome_id": "pine_upland",
			"royalty_bp": 950,
			"metal_index_bp": 10000,
			"silver_rush_count": 0,
		},
		{
			"settlement_index": 2,
			"chronicle_settlement_id": 1003,
			"name": ScreenWords.w("valley.wilderness_sites.hollowbone_fen"),
			"population": 150,
			"immigrant_miners": 0,
			"chronicle_realm_id": 1,
			"realm_name": ScreenWords.w("valley.wilderness_sites.belorgard_march"),
			"culture_id": "hearthfolk",
			"geology_terrain": "bog",
			"biome_id": "fen",
			"royalty_bp": 900,
			"metal_index_bp": 9800,
			"silver_rush_count": 0,
		},
	]


func _active_weather_sim() -> WeatherClimateSim:
	var zzt := Time.get_ticks_usec()
	if _session != null and _session.weather_sim != null:
		return _session.weather_sim
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _active_weather_sim:328")
	_ensure_simulators()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _active_weather_sim:329")
	return weather_sim


func _active_ledger() -> ItemLedger:
	var zzt := Time.get_ticks_usec()
	if _item_ledger != null:
		return _item_ledger
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _active_ledger:335")
	if _local_ledger == null:
		_local_ledger = ItemLedger.new(null, world_seed + 941)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _active_ledger:337")
	return _local_ledger


## Binds live LivingValley services cleanly (zero singletons; strictly slot-aware).
func bind_context(ctx: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	_torn_down = false
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd bind_context:343")
	if ctx.has("world_seed") and int(ctx["world_seed"]) > 0:
		var new_seed := int(ctx["world_seed"])
		if new_seed != world_seed and _total_actions == 0 and _slot_states.is_empty():
			world_seed = new_seed
			weather_sim = null
			herbalism_sim = null
			astronomy_sim = null
			wildlife_sim = null
			mining_sim = null
			_local_ledger = null
			_chronicle_synced = false
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd bind_context:354")
	_ensure_simulators()

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd bind_context:356")
	if ctx.has("local_slot"):
		default_slot = clampi(int(ctx["local_slot"]), 0, MAX_SLOT_ID)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd bind_context:358")
	if ctx.get("world") is ValleyWorld:
		_world = ctx["world"] as ValleyWorld
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd bind_context:360")
	if ctx.get("session") is ValleySession:
		_session = ctx["session"] as ValleySession
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd bind_context:362")
	if ctx.get("item_ledger") is ItemLedger:
		_item_ledger = ctx["item_ledger"] as ItemLedger
	elif _session != null and _session.m9_world != null and _session.m9_world.item_ledger != null:
		_item_ledger = _session.m9_world.item_ledger
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd bind_context:366")
	if ctx.get("sound_bank") is SoundBank:
		_sound_bank = ctx["sound_bank"] as SoundBank
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd bind_context:368")
	if ctx.get("audio_bridge") is WorldAudioBridge:
		_audio_bridge = ctx["audio_bridge"] as WorldAudioBridge
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd bind_context:370")
	if ctx.get("caption_strip") is CaptionStrip:
		_caption_strip = ctx["caption_strip"] as CaptionStrip
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd bind_context:372")
	if ctx.get("hud_orchestrator") is WorldHudOrchestrator:
		_orchestrator = ctx["hud_orchestrator"] as WorldHudOrchestrator
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd bind_context:374")
	if ctx.has("skin_id"):
		var sk := String(ctx["skin_id"]).strip_edges().to_lower()
		if sk != "":
			_modal_skin_id = sk

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd bind_context:379")
	if not _chronicle_synced and _session != null and _session.chronicle != null:
		_sync_simulators_from_session()
		_chronicle_synced = true

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd bind_context:383")
	register_slot(default_slot)


func _sync_simulators_from_session() -> void:
	var zzt := Time.get_ticks_usec()
	if _session == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _sync_simulators_from_session:389")
	var wsim := _active_weather_sim()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _sync_simulators_from_session:390")
	if wsim != null:
		herbalism_sim.sync_weather_from_sim(wsim)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _sync_simulators_from_session:392")
	if _session.chronicle != null:
		var cur_tick := 1440
		if _session.chronicle.has_method(&"get_tick"):
			cur_tick = maxi(1440, int(_session.chronicle.call(&"get_tick")))
		var w_state := String(wsim.weather_state) if wsim != null else "clear"
		astronomy_sim.set_time(cur_tick, w_state)
		var m_res := mining_sim.bind_chronicle(_session.chronicle, DataRoot.dir())
		if not bool(m_res.get("ok", false)) or mining_sim.settlements.is_empty():
			_seed_fallback_mining_settlements()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _sync_simulators_from_session:401")
	if _session.notice_feed != null:
		# Note: we dispatch slot-scoped NoticeFeed entries ourselves with deterministic timestamps
		# so simulators never cause cross-slot notice bleed.
		pass


func _clear_visual_nodes() -> void:
	var zzt := Time.get_ticks_usec()
	for k: Variant in _visual_nodes.keys():
		var n: Variant = _visual_nodes[k]
		if n is Node3D and is_instance_valid(n):
			var n3 := n as Node3D
			if n3.get_parent() != null:
				n3.get_parent().remove_child(n3)
			n3.free()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _clear_visual_nodes:415")
	_visual_nodes.clear()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _clear_visual_nodes:416")
	_shrine_candle_light = null
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _clear_visual_nodes:417")
	_sites.clear()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _clear_visual_nodes:418")
	_by_id.clear()


## Full idempotent teardown leaving 0 leaked orphan nodes and 0 dangling connections.
func prepare_for_teardown() -> void:
	var zzt := Time.get_ticks_usec()
	if _torn_down:
		return
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd prepare_for_teardown:425")
	_torn_down = true
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd prepare_for_teardown:426")
	_modal_open = false
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd prepare_for_teardown:427")
	_active_site_id = ""

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd prepare_for_teardown:429")
	if _vp_connected:
		var vp := get_viewport()
		if vp != null and vp.size_changed.is_connected(_on_viewport_resized):
			vp.size_changed.disconnect(_on_viewport_resized)
		_vp_connected = false

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd prepare_for_teardown:435")
	_clear_visual_nodes()

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd prepare_for_teardown:437")
	if _presenter != null and is_instance_valid(_presenter):
		if _presenter.get_parent() != null:
			_presenter.get_parent().remove_child(_presenter)
		_presenter.free()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd prepare_for_teardown:441")
	_presenter = null
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd prepare_for_teardown:442")
	_modal_layer = null

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd prepare_for_teardown:444")
	for ch in get_children():
		remove_child(ch)
		ch.free()

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd prepare_for_teardown:448")
	_world = null
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd prepare_for_teardown:449")
	_session = null
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd prepare_for_teardown:450")
	_item_ledger = null
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd prepare_for_teardown:451")
	_sound_bank = null
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd prepare_for_teardown:452")
	_audio_bridge = null
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd prepare_for_teardown:453")
	_caption_strip = null
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd prepare_for_teardown:454")
	_orchestrator = null


func clear_sites() -> void:
	var zzt := Time.get_ticks_usec()
	prepare_for_teardown()


# ==============================================================================
# Terrain Height Grounding & 3D Wilderness Landmark Construction
# ==============================================================================

## Ground height at world (x, z): ValleyWorld.ground_y_at, right anywhere in the valley (ValleyGround).
static func sample_terrain_y(world: ValleyWorld, world_x: float, world_z: float) -> float:
	var zzt := Time.get_ticks_usec()
	if world == null:
		return 0.0
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd sample_terrain_y:469")
	return ValleyGround.height_at(world, world_x, world_z)


static func _grounded_world_pos_for_voxel(world: ValleyWorld, vox: Vector3i) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ValleyGround.grounded_voxel(world, vox)


## Grounds and mounts all 4 Belorgard Valley countryside wilderness exploration landmarks on `world`.
func build_sites(world: ValleyWorld, build_visuals: bool = true) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	_torn_down = false
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd build_sites:479")
	_clear_visual_nodes()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd build_sites:480")
	_ensure_simulators()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd build_sites:481")
	_world = world
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd build_sites:482")
	if world == null:
		return []

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd build_sites:485")
	for spec: Dictionary in ScreenWords.said(SITE_SPECS):
		var site_id := String(spec["id"])
		var vox: Vector3i = spec["voxel"] as Vector3i
		var g_info := _grounded_world_pos_for_voxel(world, vox)
		var grounded_vox: Vector3i = g_info["voxel"] as Vector3i
		var wpos: Vector3 = g_info["world_pos"] as Vector3

		var rec: Dictionary = {
			"id": site_id,
			"title": String(spec["title"]),
			"short_label": String(spec["short_label"]),
			"sim_label": String(spec["sim_label"]),
			"voxel": grounded_vox,
			"world_pos": wpos,
			"accent_hex": String(spec["accent_hex"]),
			"trim_hex": String(spec["trim_hex"]),
			"motto": String(spec["motto"]),
			"actions": (spec["actions"] as Array).duplicate(true),
			"grounded": wpos.is_finite(),
		}
		_sites.append(rec)
		_by_id[site_id] = rec

		if build_visuals:
			var node_root := _build_site_mesh(rec)
			add_child(node_root)
			_visual_nodes[site_id] = node_root

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd build_sites:513")
	return list_sites()


static func _make_mat(col: Color, rough: float = 0.88, metal: float = 0.0, emit_energy: float = 0.0) -> StandardMaterial3D:
	var zzt := Time.get_ticks_usec()
	var m := StandardMaterial3D.new()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _make_mat:518")
	m.albedo_color = col
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _make_mat:519")
	m.roughness = rough
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _make_mat:520")
	m.metallic = metal
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _make_mat:521")
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit_energy
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _make_mat:525")
	return m


static func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var zzt := Time.get_ticks_usec()
	var mi := MeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _add_box:530")
	var bx := BoxMesh.new()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _add_box:531")
	bx.size = sz
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _add_box:532")
	mi.mesh = bx
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _add_box:533")
	mi.material_override = mat
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _add_box:534")
	mi.position = pos
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _add_box:535")
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _add_box:537")
	parent.add_child(mi)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _add_box:538")
	return mi


static func _add_cyl(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, radial_segs: int = 12, top_radius: float = -1.0) -> MeshInstance3D:
	var zzt := Time.get_ticks_usec()
	var mi := MeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _add_cyl:543")
	var cm := CylinderMesh.new()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _add_cyl:544")
	cm.top_radius = radius if top_radius < 0.0 else top_radius
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _add_cyl:545")
	cm.bottom_radius = radius
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _add_cyl:546")
	cm.height = height
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _add_cyl:547")
	cm.radial_segments = radial_segs
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _add_cyl:548")
	mi.mesh = cm
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _add_cyl:549")
	mi.material_override = mat
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _add_cyl:550")
	mi.position = pos
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _add_cyl:551")
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _add_cyl:553")
	parent.add_child(mi)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _add_cyl:554")
	return mi


func _build_site_mesh(rec: Dictionary) -> Node3D:
	var zzt := Time.get_ticks_usec()
	var site_id := String(rec["id"])
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _build_site_mesh:559")
	var root_n := Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _build_site_mesh:560")
	root_n.name = "WildernessSite_%s" % site_id
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _build_site_mesh:561")
	root_n.position = rec["world_pos"] as Vector3

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _build_site_mesh:563")
	var mat_oak := _make_mat(Color(0.43, 0.29, 0.17), 0.88)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _build_site_mesh:564")
	var mat_dark_oak := _make_mat(Color(0.26, 0.17, 0.10), 0.90)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _build_site_mesh:565")
	var mat_weathered_wood := _make_mat(Color(0.48, 0.42, 0.34), 0.92)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _build_site_mesh:566")
	var mat_stone := _make_mat(Color(0.53, 0.51, 0.47), 0.93)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _build_site_mesh:567")
	var mat_basalt := _make_mat(Color(0.24, 0.25, 0.28), 0.91)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _build_site_mesh:568")
	var mat_moss := _make_mat(Color(0.24, 0.45, 0.22), 0.94)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _build_site_mesh:569")
	var mat_pine := _make_mat(Color(0.18, 0.36, 0.18), 0.92)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _build_site_mesh:570")
	var mat_loam := _make_mat(Color(0.25, 0.18, 0.12), 0.96)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _build_site_mesh:571")
	var mat_iron := _make_mat(Color(0.25, 0.27, 0.32), 0.42, 0.74)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _build_site_mesh:572")
	var mat_steel := _make_mat(Color(0.66, 0.71, 0.78), 0.30, 0.86)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _build_site_mesh:573")
	var mat_brass := _make_mat(Color(0.84, 0.65, 0.26), 0.32, 0.78)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _build_site_mesh:574")
	var mat_leather := _make_mat(Color(0.35, 0.21, 0.12), 0.85)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _build_site_mesh:575")
	var mat_canvas := _make_mat(Color(0.90, 0.85, 0.74), 0.90)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _build_site_mesh:576")
	var mat_candle_wax := _make_mat(Color(0.92, 0.86, 0.70), 0.78)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _build_site_mesh:577")
	var mat_flame := _make_mat(Color(1.0, 0.80, 0.34), 0.18, 0.0, 2.75)

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _build_site_mesh:579")
	match site_id:
		"herbalist_glade":
			_build_herbalist_glade_meshes(root_n, mat_oak, mat_dark_oak, mat_weathered_wood, mat_stone, mat_moss, mat_loam, mat_leather, mat_canvas, mat_brass, mat_flame)
		"standing_stone_shrine":
			_build_standing_stone_shrine_meshes(root_n, mat_basalt, mat_stone, mat_moss, mat_brass, mat_candle_wax, mat_flame)
		"wildlife_tracking_blind":
			_build_wildlife_blind_meshes(root_n, mat_oak, mat_dark_oak, mat_pine, mat_moss, mat_loam, mat_leather, mat_canvas, mat_stone)
		_:
			_build_quarry_outcrop_meshes(root_n, mat_basalt, mat_stone, mat_oak, mat_dark_oak, mat_iron, mat_steel, mat_brass, mat_flame)

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _build_site_mesh:589")
	if DisplayServer.get_name() != "headless":
		var lbl := Label3D.new()
		lbl.name = "ProximityBillboard"
		var prompt_txt := ScreenWords.w("valley.wilderness_sites.explore_landmark")
		if site_id == "herbalist_glade":
			prompt_txt = ScreenWords.w("valley.wilderness_sites.forage_brew")
		elif site_id == "standing_stone_shrine":
			prompt_txt = ScreenWords.w("valley.wilderness_sites.commune_bless")
		elif site_id == "wildlife_tracking_blind":
			prompt_txt = ScreenWords.w("valley.wilderness_sites.track_survey")
		elif site_id == "quarry_outcrop":
			prompt_txt = ScreenWords.w("valley.wilderness_sites.prospect_chip")
		InputPrompt.live(lbl, "%s\n[@interact] %s" % [String(rec["title"]), prompt_txt])
		lbl.font_size = 28
		lbl.pixel_size = 0.0042
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lbl.modulate = Color(0.99, 0.95, 0.84)
		lbl.outline_modulate = Color(0.07, 0.05, 0.04, 0.94)
		lbl.outline_size = 6
		var lbl_y := 3.30 if site_id == "standing_stone_shrine" else (2.75 if site_id == "wildlife_tracking_blind" else 2.65)
		lbl.position = Vector3(0.0, lbl_y, 0.0)
		lbl.visible = false
		root_n.add_child(lbl)

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _build_site_mesh:613")
	return root_n


## Keeps all 3D wilderness billboards hidden by default; only reveals one within <= 3.0m when faced.
func update_proximity_labels(player_pos: Vector3, player_forward: Vector3 = Vector3.ZERO, max_dist_m: float = 3.0) -> void:
	var zzt := Time.get_ticks_usec()
	var has_fwd := player_forward.length_squared() > 0.001
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd update_proximity_labels:619")
	var fwd_xz := Vector2(player_forward.x, player_forward.z).normalized() if has_fwd else Vector2.ZERO
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd update_proximity_labels:620")
	for k: Variant in _visual_nodes.keys():
		var n: Variant = _visual_nodes[k]
		if not (n is Node3D) or not is_instance_valid(n):
			continue
		var n3 := n as Node3D
		var lbl := n3.get_node_or_null("ProximityBillboard") as Label3D
		if lbl == null:
			continue
		if not player_pos.is_finite():
			lbl.visible = false
			continue
		var delta := Vector2(n3.position.x - player_pos.x, n3.position.z - player_pos.z)
		var dist := delta.length()
		var facing := true
		if has_fwd and dist > 0.05:
			facing = fwd_xz.dot(delta / dist) >= 0.35
		lbl.visible = (dist <= max_dist_m) and facing


func _build_herbalist_glade_meshes(
	root_n: Node3D,
	mat_oak: Material,
	mat_dark_oak: Material,
	mat_weathered_wood: Material,
	mat_stone: Material,
	mat_moss: Material,
	mat_loam: Material,
	mat_leather: Material,
	mat_canvas: Material,
	mat_brass: Material,
	mat_flame: Material
) -> void:
	var mat_moonwort := _make_mat(Color(0.68, 0.89, 0.95), 0.55, 0.0, 0.45)
	var mat_comfrey := _make_mat(Color(0.56, 0.36, 0.78), 0.75)
	var mat_thyme := _make_mat(Color(0.84, 0.78, 0.30), 0.78)
	var mat_foliage := _make_mat(Color(0.28, 0.56, 0.28), 0.88)
	var mat_glass := _make_mat(Color(0.32, 0.74, 0.54), 0.22, 0.15, 0.25)

	# 1. Grounded stepping flagstones flush at y=0.0
	for fp: Vector3 in [Vector3(0.0, 0.03, 0.85), Vector3(-0.62, 0.03, 0.22), Vector3(0.58, 0.03, 0.28), Vector3(0.0, 0.03, -0.18)]:
		_add_cyl(root_n, 0.34, 0.06, fp, mat_stone, Vector3.ZERO, 8)

	# 2. Three raised stone-and-timber herb beds (Moonwort left, Comfrey back-center, Wild Thyme right)
	var bed_specs := [
		{"pos": Vector3(-1.35, 0.0, 0.48), "rot": 14.0, "bloom": mat_moonwort, "stem": mat_foliage},
		{"pos": Vector3(-0.15, 0.0, -1.28), "rot": -4.0, "bloom": mat_comfrey, "stem": mat_moss},
		{"pos": Vector3(1.32, 0.0, 0.44), "rot": -16.0, "bloom": mat_thyme, "stem": mat_foliage},
	]
	for bspec: Dictionary in bed_specs:
		var bed := Node3D.new()
		bed.position = bspec["pos"] as Vector3
		bed.rotation_degrees.y = float(bspec["rot"])
		root_n.add_child(bed)
		# Timber curb & stone edging flush at y=0.0
		_add_box(bed, Vector3(1.56, 0.24, 0.92), Vector3(0.0, 0.12, 0.0), mat_oak)
		_add_box(bed, Vector3(1.42, 0.26, 0.78), Vector3(0.0, 0.15, 0.0), mat_loam)
		# Corner mossy edging stones
		for cx: float in [-0.74, 0.74]:
			for cz: float in [-0.42, 0.42]:
				_add_box(bed, Vector3(0.20, 0.28, 0.20), Vector3(cx, 0.14, cz), mat_stone)
		# Lush herb foliage mounds & flowering blooms
		for ix in 4:
			var bx := -0.50 + float(ix) * 0.33
			for iz in 2:
				var bz := -0.18 + float(iz) * 0.36
				_add_cyl(bed, 0.14, 0.22, Vector3(bx, 0.35, bz), bspec["stem"] as Material, Vector3(float(ix - 1) * 5.0, 0.0, float(iz * 8 - 4)), 7, 0.08)
				_add_box(bed, Vector3(0.11, 0.13, 0.11), Vector3(bx, 0.49, bz), bspec["bloom"] as Material, Vector3(8, float(ix * 25), 6))

	# 3. Weathered A-frame timber herb drying rack with hanging bound sprigs (y=0.0!)
	var rack := Node3D.new()
	rack.name = "TimberDryingRack"
	rack.position = Vector3(1.18, 0.0, -0.88)
	rack.rotation_degrees.y = -24.0
	root_n.add_child(rack)
	for sx: float in [-0.76, 0.76]:
		_add_box(rack, Vector3(0.09, 1.88, 0.09), Vector3(sx, 0.90, -0.24), mat_weathered_wood, Vector3(14, 0, 0))
		_add_box(rack, Vector3(0.09, 1.88, 0.09), Vector3(sx, 0.90, 0.24), mat_weathered_wood, Vector3(-14, 0, 0))
	_add_cyl(rack, 0.045, 1.78, Vector3(0.0, 1.72, 0.0), mat_oak, Vector3(0, 0, 90), 8)
	_add_cyl(rack, 0.035, 1.66, Vector3(0.0, 1.24, 0.0), mat_oak, Vector3(0, 0, 90), 8)
	# Hanging dried herb bundles
	var bundle_mats: Array[Material] = [mat_moonwort, mat_comfrey, mat_thyme, mat_foliage, mat_comfrey]
	for bi in bundle_mats.size():
		var bx := -0.56 + float(bi) * 0.28
		_add_cyl(rack, 0.075, 0.34, Vector3(bx, 1.48, 0.0), bundle_mats[bi], Vector3.ZERO, 7, 0.03)
		_add_cyl(rack, 0.04, 0.05, Vector3(bx, 1.66, 0.0), mat_canvas, Vector3.ZERO, 6)

	# 4. Mossy oak apothecary stump + granite mortar & wooden pestle + herbalist satchel (y=0.0!)
	var stump := Node3D.new()
	stump.name = "MortarWorkbench"
	stump.position = Vector3(-0.10, 0.0, 0.16)
	root_n.add_child(stump)
	_add_cyl(stump, 0.44, 0.70, Vector3(0.0, 0.35, 0.0), mat_dark_oak, Vector3.ZERO, 12, 0.38)
	_add_box(stump, Vector3(0.32, 0.10, 0.24), Vector3(-0.32, 0.05, 0.22), mat_moss)
	# Granite mortar bowl & angled pestle
	_add_cyl(stump, 0.16, 0.18, Vector3(-0.10, 0.79, 0.04), mat_stone, Vector3.ZERO, 12, 0.19)
	_add_cyl(stump, 0.032, 0.28, Vector3(-0.04, 0.92, 0.04), mat_oak, Vector3(0, 0, -28), 8)
	# Corked green glass tincture phials + rolled botanical scroll
	_add_cyl(stump, 0.045, 0.16, Vector3(0.16, 0.78, -0.10), mat_glass, Vector3.ZERO, 8, 0.03)
	_add_cyl(stump, 0.04, 0.14, Vector3(0.25, 0.77, -0.02), mat_glass, Vector3.ZERO, 8, 0.028)
	_add_cyl(stump, 0.045, 0.32, Vector3(0.12, 0.74, 0.18), mat_canvas, Vector3(0, 22, 90), 8)
	# Grounded leather herbalist satchel leaning against stump base (y=0.0!)
	_add_box(stump, Vector3(0.36, 0.30, 0.18), Vector3(-0.48, 0.15, 0.10), mat_leather, Vector3(0, 24, -12))
	_add_box(stump, Vector3(0.38, 0.12, 0.20), Vector3(-0.47, 0.24, 0.10), mat_leather, Vector3(0, 24, -12))
	_add_box(stump, Vector3(0.08, 0.07, 0.04), Vector3(-0.44, 0.19, 0.20), mat_brass, Vector3(0, 24, 0))

	# 5. Glade timber lantern post with warm light
	_add_box(root_n, Vector3(0.10, 1.92, 0.10), Vector3(-1.38, 0.96, -0.92), mat_dark_oak)
	_add_box(root_n, Vector3(0.46, 0.08, 0.08), Vector3(-1.18, 1.88, -0.92), mat_dark_oak)
	_add_box(root_n, Vector3(0.20, 0.26, 0.20), Vector3(-0.98, 1.72, -0.92), mat_flame)
	if DisplayServer.get_name() != "headless":
		var gl := OmniLight3D.new()
		gl.name = "HerbalistGladeLanternLight"
		gl.light_color = Color(0.98, 0.88, 0.56)
		gl.light_energy = 1.65
		gl.omni_range = 6.2
		gl.shadow_enabled = false
		gl.position = Vector3(-0.98, 1.74, -0.82)
		root_n.add_child(gl)


func _build_standing_stone_shrine_meshes(
	root_n: Node3D,
	mat_basalt: Material,
	mat_stone: Material,
	mat_moss: Material,
	mat_brass: Material,
	mat_candle_wax: Material,
	mat_flame: Material
) -> void:
	var mat_rune_glow := _make_mat(Color(0.58, 0.92, 0.96), 0.25, 0.0, 2.2)
	var mat_dark_moss := _make_mat(Color(0.18, 0.36, 0.17), 0.95)

	# 1. Circular stepped mossy stone apron flush at y=0.0
	_add_cyl(root_n, 2.45, 0.10, Vector3(0.0, 0.05, 0.0), mat_stone, Vector3.ZERO, 16)
	_add_cyl(root_n, 1.82, 0.12, Vector3(0.0, 0.12, 0.0), mat_basalt, Vector3.ZERO, 14)

	# 2. Central Hero Carved Basalt Monolith (height 3.15m) with glowing moss-veined star runes!
	var hero := Node3D.new()
	hero.name = "CentralMonolith"
	hero.position = Vector3(0.0, 0.0, -1.32)
	root_n.add_child(hero)
	_add_box(hero, Vector3(1.18, 0.32, 0.88), Vector3(0.0, 0.16, 0.0), mat_stone)
	_add_box(hero, Vector3(0.92, 2.55, 0.58), Vector3(0.0, 1.52, 0.0), mat_basalt)
	_add_cyl(hero, 0.44, 0.58, Vector3(0.0, 3.04, 0.0), mat_basalt, Vector3(0, 45, 0), 4, 0.14)
	# Moss cushions draped snugly across monolith base and shoulders
	_add_box(hero, Vector3(0.96, 0.14, 0.62), Vector3(0.0, 0.35, 0.0), mat_moss)
	_add_box(hero, Vector3(0.42, 0.14, 0.60), Vector3(-0.24, 2.74, 0.0), mat_moss, Vector3(0, 0, 4))
	_add_box(hero, Vector3(0.30, 0.14, 0.60), Vector3(0.30, 2.16, 0.0), mat_dark_moss, Vector3(0, 0, -3))
	# Faint star-constellation runes inlaid on front (+Z) face
	_add_box(hero, Vector3(0.06, 0.96, 0.04), Vector3(0.0, 1.66, 0.30), mat_rune_glow)
	_add_box(hero, Vector3(0.46, 0.06, 0.04), Vector3(0.0, 1.90, 0.30), mat_rune_glow)
	_add_box(hero, Vector3(0.34, 0.06, 0.04), Vector3(0.0, 1.44, 0.30), mat_rune_glow)
	_add_box(hero, Vector3(0.14, 0.14, 0.05), Vector3(0.0, 2.28, 0.30), mat_rune_glow, Vector3(0, 0, 45))
	_add_box(hero, Vector3(0.08, 0.08, 0.05), Vector3(-0.26, 2.08, 0.30), mat_rune_glow, Vector3(0, 0, 45))
	_add_box(hero, Vector3(0.08, 0.08, 0.05), Vector3(0.26, 2.08, 0.30), mat_rune_glow, Vector3(0, 0, 45))

	# 3. Four Flanking Standing Stones forming a sacred basalt circle (all flush at y=0.0!)
	var ring_stones := [
		{"pos": Vector3(-1.72, 0.0, -0.78), "h": 2.38, "w": 0.66, "rot_y": 32.0, "tilt": 5.0},
		{"pos": Vector3(1.72, 0.0, -0.78), "h": 2.42, "w": 0.66, "rot_y": -32.0, "tilt": -5.0},
		{"pos": Vector3(-1.86, 0.0, 0.96), "h": 1.92, "w": 0.58, "rot_y": 72.0, "tilt": -4.0},
		{"pos": Vector3(1.86, 0.0, 0.96), "h": 1.96, "w": 0.58, "rot_y": -72.0, "tilt": 4.0},
	]
	for rs: Dictionary in ring_stones:
		var st_n := Node3D.new()
		st_n.position = rs["pos"] as Vector3
		st_n.rotation_degrees = Vector3(0.0, float(rs["rot_y"]), float(rs["tilt"]))
		root_n.add_child(st_n)
		var sh := float(rs["h"])
		var sw := float(rs["w"])
		_add_box(st_n, Vector3(sw, sh, 0.44), Vector3(0.0, sh * 0.5, 0.0), mat_basalt)
		_add_cyl(st_n, sw * 0.52, 0.36, Vector3(0.0, sh + 0.16, 0.0), mat_basalt, Vector3(0, 45, 0), 4, 0.12)
		_add_box(st_n, Vector3(sw + 0.08, 0.18, 0.52), Vector3(0.0, 0.09, 0.0), mat_moss)
		_add_box(st_n, Vector3(0.05, 0.52, 0.04), Vector3(0.0, sh * 0.58, 0.23), mat_rune_glow)

	# 4. Carved Offering Altar, Brass Bowl & Warm Beeswax Offering Candles (flush at y=0.0!)
	_add_box(root_n, Vector3(1.06, 0.18, 0.72), Vector3(0.0, 0.09, -0.10), mat_stone)
	_add_box(root_n, Vector3(0.76, 0.64, 0.52), Vector3(0.0, 0.50, -0.10), mat_basalt)
	_add_box(root_n, Vector3(1.08, 0.12, 0.74), Vector3(0.0, 0.88, -0.10), mat_stone)
	# Brass offering bowl + clustered candles with glowing flames
	_add_cyl(root_n, 0.22, 0.12, Vector3(0.0, 1.00, -0.10), mat_brass, Vector3.ZERO, 12, 0.26)
	var candle_specs := [
		{"x": -0.34, "z": -0.06, "h": 0.22},
		{"x": -0.24, "z": -0.18, "h": 0.15},
		{"x": 0.28, "z": -0.08, "h": 0.20},
		{"x": 0.38, "z": -0.18, "h": 0.14},
		{"x": 0.0, "z": -0.10, "h": 0.28},
	]
	for cs: Dictionary in candle_specs:
		var ch := float(cs["h"])
		var cx := float(cs["x"])
		var cz := float(cs["z"])
		_add_cyl(root_n, 0.036, ch, Vector3(cx, 0.94 + ch * 0.5, cz), mat_candle_wax, Vector3.ZERO, 8)
		_add_cyl(root_n, 0.028, 0.09, Vector3(cx, 0.94 + ch + 0.05, cz), mat_flame, Vector3.ZERO, 6, 0.004)

	if DisplayServer.get_name() != "headless":
		var glow := OmniLight3D.new()
		glow.name = "WayshrineOfferingCandleLight"
		glow.light_color = Color(1.0, 0.78, 0.36)
		glow.light_energy = 2.35
		glow.omni_range = 7.6
		glow.shadow_enabled = false
		glow.position = Vector3(0.0, 1.48, 0.08)
		root_n.add_child(glow)
		_shrine_candle_light = glow

	# 5. Grounded Stone Wayfarer Bench facing the monolith (flush at y=0.0!)
	_add_box(root_n, Vector3(0.24, 0.44, 0.48), Vector3(-0.66, 0.22, 1.32), mat_basalt)
	_add_box(root_n, Vector3(0.24, 0.44, 0.48), Vector3(0.66, 0.22, 1.32), mat_basalt)
	_add_box(root_n, Vector3(1.68, 0.12, 0.56), Vector3(0.0, 0.50, 1.32), mat_stone)
	_add_box(root_n, Vector3(0.36, 0.05, 0.24), Vector3(-0.56, 0.58, 1.34), mat_moss)


func _build_wildlife_blind_meshes(
	root_n: Node3D,
	mat_oak: Material,
	mat_dark_oak: Material,
	mat_pine: Material,
	mat_moss: Material,
	mat_loam: Material,
	mat_leather: Material,
	mat_canvas: Material,
	mat_stone: Material
) -> void:
	var mat_pennant := _make_mat(Color(0.84, 0.26, 0.22), 0.80)
	var mat_hoof_tag := _make_mat(Color(0.45, 0.91, 0.78), 0.52, 0.0, 0.35)
	var mat_wolf_tag := _make_mat(Color(0.95, 0.72, 0.29), 0.52, 0.0, 0.35)
	var mat_antler := _make_mat(Color(0.84, 0.78, 0.66), 0.82)

	# 1. Woven pine-bough & hazel-wattle semi-circular hunter's blind (compact footprint, bases at y=0.0!)
	var blind := Node3D.new()
	blind.name = "WovenHunterBlind"
	blind.position = Vector3(-0.35, 0.0, -0.35)
	root_n.add_child(blind)
	# Rear & curved flanking stakes + woven wattle walls + pine-bough camo tufts
	var panel_specs := [
		{"pos": Vector3(-0.88, 0.0, -0.52), "rot_y": 38.0, "w": 1.12},
		{"pos": Vector3(0.0, 0.0, -0.92), "rot_y": 0.0, "w": 1.24},
		{"pos": Vector3(0.88, 0.0, -0.52), "rot_y": -38.0, "w": 1.12},
	]
	for ps: Dictionary in panel_specs:
		var pn := Node3D.new()
		pn.position = ps["pos"] as Vector3
		pn.rotation_degrees.y = float(ps["rot_y"])
		blind.add_child(pn)
		var pw := float(ps["w"])
		# Grounded ash stakes at edges
		_add_cyl(pn, 0.05, 1.62, Vector3(-pw * 0.46, 0.81, 0.0), mat_dark_oak, Vector3.ZERO, 8)
		_add_cyl(pn, 0.05, 1.62, Vector3(pw * 0.46, 0.81, 0.0), mat_dark_oak, Vector3.ZERO, 8)
		# Lower woven wattle hurdle (below viewing slit) + upper camouflage bough header
		_add_box(pn, Vector3(pw, 0.92, 0.14), Vector3(0.0, 0.46, 0.0), mat_oak)
		_add_box(pn, Vector3(pw + 0.08, 0.34, 0.22), Vector3(0.0, 1.40, 0.02), mat_pine)
		# Woven pine boughs strapped across exterior
		_add_box(pn, Vector3(pw * 0.84, 0.32, 0.18), Vector3(0.0, 0.38, -0.10), mat_pine, Vector3(6, 0, 5))
		_add_box(pn, Vector3(pw * 0.72, 0.26, 0.18), Vector3(0.0, 0.74, -0.09), mat_moss, Vector3(-5, 0, -6))

	# Slanted pine-bough roof overhang supported by inner posts
	_add_box(blind, Vector3(2.15, 0.14, 1.18), Vector3(0.0, 1.62, -0.52), mat_pine, Vector3(12, 0, 0))
	_add_box(blind, Vector3(1.96, 0.08, 1.04), Vector3(0.0, 1.54, -0.52), mat_oak, Vector3(12, 0, 0))

	# Hunter's log stool, quiver & leaning yew bow inside blind (y=0.0!)
	_add_cyl(blind, 0.22, 0.44, Vector3(0.0, 0.22, -0.22), mat_dark_oak, Vector3.ZERO, 10)
	_add_cyl(blind, 0.09, 0.56, Vector3(0.42, 0.28, -0.34), mat_leather, Vector3(0, 0, 10), 8)
	for ai in 3:
		_add_cyl(blind, 0.015, 0.68, Vector3(0.40 + float(ai) * 0.03, 0.38, -0.34), mat_canvas, Vector3(0, 0, 10), 6)
	_add_box(blind, Vector3(0.05, 1.38, 0.06), Vector3(-0.46, 0.68, -0.36), mat_oak, Vector3(0, 16, -12))

	# 2. Tall Wind-Pennant Pole indicating scent bearing (flush at y=0.0!)
	var pole := Node3D.new()
	pole.name = "WindPennantPole"
	pole.position = Vector3(1.12, 0.0, -0.82)
	root_n.add_child(pole)
	_add_box(pole, Vector3(0.32, 0.14, 0.32), Vector3(0.0, 0.07, 0.0), mat_stone)
	_add_cyl(pole, 0.042, 2.55, Vector3(0.0, 1.275, 0.0), mat_dark_oak, Vector3.ZERO, 8)
	# Fluttering crimson & cream split wind-pennant
	_add_box(pole, Vector3(0.76, 0.22, 0.03), Vector3(0.38, 2.34, 0.0), mat_pennant, Vector3(0, -14, -6))
	_add_box(pole, Vector3(0.54, 0.10, 0.035), Vector3(0.28, 2.34, 0.0), mat_canvas, Vector3(0, -14, -6))

	# 3. Pressed Stag Hoofprint & Antler Spoor Patch + G-33 Colour-Blind Trail Stakes (y=0.0!)
	var spoor_patch := Node3D.new()
	spoor_patch.name = "StagSpoorPatch"
	spoor_patch.position = Vector3(0.65, 0.0, 0.72)
	root_n.add_child(spoor_patch)
	_add_cyl(spoor_patch, 0.92, 0.05, Vector3(0.0, 0.025, 0.0), mat_loam, Vector3.ZERO, 12)
	# Sculpted cloven hoofprints across loam
	for hp: Vector3 in [Vector3(-0.36, 0.055, -0.22), Vector3(-0.08, 0.055, 0.04), Vector3(0.24, 0.055, -0.10), Vector3(0.46, 0.055, 0.18)]:
		_add_box(spoor_patch, Vector3(0.06, 0.02, 0.12), hp + Vector3(-0.03, 0.0, 0.0), mat_dark_oak, Vector3(0, 28, 0))
		_add_box(spoor_patch, Vector3(0.06, 0.02, 0.12), hp + Vector3(0.03, 0.0, 0.0), mat_dark_oak, Vector3(0, 28, 0))
	# Shed stag antler resting beside prints
	_add_cyl(spoor_patch, 0.028, 0.56, Vector3(-0.28, 0.08, 0.34), mat_antler, Vector3(82, 24, 14), 7)
	_add_cyl(spoor_patch, 0.020, 0.24, Vector3(-0.18, 0.16, 0.38), mat_antler, Vector3(36, 24, -22), 6)
	# G-33 distinct carved shape stakes (chevron hoofprint stake + triple-slash wolf stake)
	_add_cyl(spoor_patch, 0.035, 0.68, Vector3(-0.62, 0.34, 0.22), mat_oak, Vector3.ZERO, 7)
	_add_box(spoor_patch, Vector3(0.24, 0.24, 0.05), Vector3(-0.62, 0.58, 0.22), mat_hoof_tag, Vector3(0, 18, 45))
	_add_cyl(spoor_patch, 0.035, 0.64, Vector3(0.68, 0.32, -0.24), mat_oak, Vector3.ZERO, 7)
	_add_box(spoor_patch, Vector3(0.26, 0.18, 0.05), Vector3(0.68, 0.56, -0.24), mat_wolf_tag, Vector3(0, -18, 0))


func _build_quarry_outcrop_meshes(
	root_n: Node3D,
	mat_basalt: Material,
	mat_stone: Material,
	mat_oak: Material,
	mat_dark_oak: Material,
	mat_iron: Material,
	mat_steel: Material,
	mat_brass: Material,
	mat_flame: Material
) -> void:
	var mat_hematite := _make_mat(Color(0.56, 0.30, 0.22), 0.48, 0.62)
	var mat_ore_glint := _make_mat(Color(0.46, 0.54, 0.66), 0.26, 0.88, 0.18)
	var mat_slate := _make_mat(Color(0.32, 0.34, 0.38), 0.90)

	# 1. Stepped Basalt & Hematite Iron-Vein Rock Outcrop (all plinths flush at y=0.0!)
	var rock := Node3D.new()
	rock.name = "IronVeinOutcrop"
	rock.position = Vector3(-0.20, 0.0, -0.78)
	root_n.add_child(rock)
	_add_box(rock, Vector3(2.86, 0.72, 1.56), Vector3(0.0, 0.36, 0.0), mat_basalt)
	_add_box(rock, Vector3(2.14, 0.84, 1.22), Vector3(-0.22, 1.08, -0.14), mat_slate, Vector3(0, 4, 0))
	_add_box(rock, Vector3(1.26, 0.76, 0.88), Vector3(-0.46, 1.78, -0.24), mat_basalt, Vector3(0, -6, 4))
	_add_box(rock, Vector3(0.96, 0.58, 0.92), Vector3(1.06, 0.29, 0.32), mat_stone, Vector3(0, 18, 0))
	# Gleaming diagonal hematite iron-vein seams cutting across outcrop face
	_add_box(rock, Vector3(1.68, 0.22, 0.14), Vector3(-0.18, 0.92, 0.48), mat_hematite, Vector3(0, 0, 14))
	_add_box(rock, Vector3(1.24, 0.14, 0.16), Vector3(-0.24, 0.94, 0.52), mat_ore_glint, Vector3(0, 0, 14))
	_add_box(rock, Vector3(0.96, 0.18, 0.14), Vector3(-0.48, 1.58, 0.26), mat_hematite, Vector3(0, 0, -12))
	_add_box(rock, Vector3(0.68, 0.12, 0.16), Vector3(-0.48, 1.58, 0.29), mat_ore_glint, Vector3(0, 0, -12))

	# 2. Propped Steel-Headed Iron Pickaxe leaning against the ore seam (base flush at y=0.0!)
	var pick := Node3D.new()
	pick.name = "ProppedPickaxe"
	pick.position = Vector3(-0.68, 0.0, 0.32)
	pick.rotation_degrees = Vector3(-20.0, 18.0, 8.0)
	root_n.add_child(pick)
	_add_cyl(pick, 0.032, 1.12, Vector3(0.0, 0.56, 0.0), mat_oak, Vector3.ZERO, 8)
	_add_box(pick, Vector3(0.68, 0.09, 0.09), Vector3(0.0, 1.04, 0.0), mat_steel)
	_add_box(pick, Vector3(0.16, 0.07, 0.07), Vector3(-0.38, 1.01, 0.0), mat_iron, Vector3(0, 0, 14))
	_add_box(pick, Vector3(0.16, 0.07, 0.07), Vector3(0.38, 1.01, 0.0), mat_iron, Vector3(0, 0, -14))

	# 3. Grounded Wooden Ore Barrow heaped with chipped iron-ore chunks (wheel & legs flush at y=0.0!)
	var barrow := Node3D.new()
	barrow.name = "ProspectorOreBarrow"
	barrow.position = Vector3(0.72, 0.0, 0.78)
	barrow.rotation_degrees.y = -28.0
	root_n.add_child(barrow)
	# Front iron-rimmed wheel (radius 0.28 -> center y=0.28 so bottom sits strictly at y=0.0!)
	_add_cyl(barrow, 0.28, 0.09, Vector3(-0.84, 0.28, 0.0), mat_dark_oak, Vector3(90, 0, 0), 12)
	_add_cyl(barrow, 0.295, 0.05, Vector3(-0.84, 0.28, 0.0), mat_iron, Vector3(90, 0, 0), 12)
	# Twin rear timber legs flush at y=0.0 + push handles + wooden hopper tray
	_add_box(barrow, Vector3(0.09, 0.44, 0.09), Vector3(0.36, 0.22, -0.30), mat_dark_oak)
	_add_box(barrow, Vector3(0.09, 0.44, 0.09), Vector3(0.36, 0.22, 0.30), mat_dark_oak)
	_add_box(barrow, Vector3(1.88, 0.07, 0.07), Vector3(0.04, 0.44, -0.32), mat_oak)
	_add_box(barrow, Vector3(1.88, 0.07, 0.07), Vector3(0.04, 0.44, 0.32), mat_oak)
	_add_box(barrow, Vector3(1.06, 0.10, 0.72), Vector3(-0.14, 0.50, 0.0), mat_oak)
	_add_box(barrow, Vector3(1.08, 0.34, 0.08), Vector3(-0.14, 0.68, -0.36), mat_oak)
	_add_box(barrow, Vector3(1.08, 0.34, 0.08), Vector3(-0.14, 0.68, 0.36), mat_oak)
	_add_box(barrow, Vector3(0.08, 0.38, 0.76), Vector3(-0.66, 0.70, 0.0), mat_dark_oak, Vector3(0, 0, 14))
	_add_box(barrow, Vector3(0.08, 0.30, 0.76), Vector3(0.38, 0.66, 0.0), mat_dark_oak, Vector3(0, 0, -10))
	# Heaped hematite & glint iron-ore chunks inside barrow
	for oc: Array in [
		[Vector3(-0.28, 0.72, -0.10), Vector3(0.30, 0.24, 0.28), mat_hematite],
		[Vector3(0.04, 0.74, 0.10), Vector3(0.28, 0.26, 0.26), mat_ore_glint],
		[Vector3(-0.10, 0.88, -0.02), Vector3(0.24, 0.20, 0.24), mat_basalt],
		[Vector3(-0.42, 0.68, 0.12), Vector3(0.22, 0.18, 0.22), mat_ore_glint],
	]:
		_add_box(barrow, oc[1] as Vector3, oc[0] as Vector3, oc[2] as Material, Vector3(12, 24, 8))

	# 4. Stacked-Stone Prospector's Cairn & Hanging Brass Safety Lantern (flush at y=0.0!)
	var cairn := Node3D.new()
	cairn.name = "ProspectorsCairn"
	cairn.position = Vector3(1.56, 0.0, -0.58)
	root_n.add_child(cairn)
	_add_cyl(cairn, 0.46, 0.24, Vector3(0.0, 0.12, 0.0), mat_stone, Vector3.ZERO, 9, 0.40)
	_add_cyl(cairn, 0.36, 0.24, Vector3(0.0, 0.36, 0.0), mat_basalt, Vector3.ZERO, 9, 0.30)
	_add_cyl(cairn, 0.26, 0.22, Vector3(0.0, 0.59, 0.0), mat_stone, Vector3.ZERO, 8, 0.21)
	_add_cyl(cairn, 0.18, 0.18, Vector3(0.0, 0.79, 0.0), mat_basalt, Vector3.ZERO, 7, 0.12)
	# Lantern stake planted beside cairn
	_add_box(cairn, Vector3(0.07, 1.56, 0.07), Vector3(-0.34, 0.78, 0.22), mat_iron)
	_add_box(cairn, Vector3(0.36, 0.06, 0.06), Vector3(-0.18, 1.52, 0.22), mat_iron)
	_add_cyl(cairn, 0.11, 0.26, Vector3(-0.02, 1.34, 0.22), mat_flame, Vector3.ZERO, 8)
	_add_cyl(cairn, 0.13, 0.06, Vector3(-0.02, 1.48, 0.22), mat_brass, Vector3.ZERO, 8)
	_add_cyl(cairn, 0.13, 0.06, Vector3(-0.02, 1.20, 0.22), mat_brass, Vector3.ZERO, 8)
	if DisplayServer.get_name() != "headless":
		var ql := OmniLight3D.new()
		ql.name = "ProspectorLanternLight"
		ql.light_color = Color(1.0, 0.80, 0.42)
		ql.light_energy = 1.95
		ql.omni_range = 6.8
		ql.shadow_enabled = false
		ql.position = Vector3(-0.02, 1.34, 0.34)
		cairn.add_child(ql)


# ==============================================================================
# Queries & Proximity Resolution
# ==============================================================================

func list_sites() -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd list_sites:1019")
	for s: Dictionary in _sites:
		out.append(s.duplicate(true))
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd list_sites:1021")
	return out


func site_count() -> int:
	var zzt := Time.get_ticks_usec()
	return _sites.size()


func get_site(site_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var key := site_id.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd get_site:1030")
	if not _by_id.has(key):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd get_site:1032")
	return (_by_id[key] as Dictionary).duplicate(true)


func get_site_positions() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd get_site_positions:1037")
	for sid: String in SITE_ORDER:
		if _by_id.has(sid):
			out[sid] = (_by_id[sid] as Dictionary)["world_pos"] as Vector3
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd get_site_positions:1040")
	return out


func get_site_node(site_id: String) -> Node3D:
	var zzt := Time.get_ticks_usec()
	var key := site_id.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd get_site_node:1045")
	var n: Variant = _visual_nodes.get(key, null)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd get_site_node:1046")
	if n is Node3D and is_instance_valid(n):
		return n as Node3D
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd get_site_node:1048")
	return null


func find_nearest_site(world_pos: Vector3, max_dist_m: float = INTERACT_RADIUS_M) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not world_pos.is_finite():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd find_nearest_site:1054")
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd find_nearest_site:1055")
	var best_d := max_dist_m
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd find_nearest_site:1056")
	for s: Dictionary in _sites:
		var wp: Vector3 = s["world_pos"] as Vector3
		var d := Vector2(world_pos.x - wp.x, world_pos.z - wp.z).length()
		if d <= best_d:
			best_d = d
			best = s.duplicate(true)
			best["distance_m"] = d
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd find_nearest_site:1063")
	return best


func get_last_action_receipt() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _last_action_receipt.duplicate(true)


func get_last_music_transition() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _last_music_transition.duplicate(true)


# ==============================================================================
# Per-Slot Initialization & Strict Multi-Player Isolation
# ==============================================================================

func register_slot(slot_id: int, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1080")
	_ensure_simulators()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1081")
	if _slot_states.has(sid):
		return (_slot_states[sid] as Dictionary)

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1084")
	var was_muted := AudioServer.is_bus_mute(0)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1085")
	var person_id := int(opts.get("person_id", 3001 + sid))
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1086")
	if _session != null and _session.game_session != null and _session.game_session.slots != null:
		if _session.game_session.slots.is_active(sid):
			person_id = int(_session.game_session.slots.person_of(sid))
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1089")
	var display_name := String(opts.get("display_name", ScreenWords.w("valley.activity_stations.wayfarer"))).strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1090")
	if display_name == "":
		display_name = ScreenWords.w("valley.activity_stations.wayfarer")
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1092")
	var cult := String(opts.get("culture_id", _modal_skin_id)).strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1093")
	if cult == "":
		cult = "hearthfolk"

	# 1. HerbalismSim: join slot & spawn dedicated per-slot glade beds so harvests never collide across slots!
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1097")
	if not herbalism_sim.is_slot_active(sid):
		herbalism_sim.join_slot(sid, person_id, display_name)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1099")
	var active_sid := _session.active_settlement_id if _session != null else 1001
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1100")
	var p_sun := herbalism_sim.spawn_patch("sunbloom", "temperate_meadow", 380 + sid * 4, 64, active_sid)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1101")
	var p_fev := herbalism_sim.spawn_patch("feverfew", "temperate_meadow", 382 + sid * 4, 64, active_sid)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1102")
	var p_yar := herbalism_sim.spawn_patch("evergreen_yarrow", "temperate_meadow", 384 + sid * 4, 64, active_sid)

	# 2. AstronomyOmensSim: register scholar slot independently
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1105")
	if not astronomy_sim.has_slot(sid):
		astronomy_sim.register_slot(sid, display_name, cult)

	# 3. WildlifeEcologySim: register hunter/tracker slot with G-33 colour-blind shape cues enabled!
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1109")
	wildlife_sim.register_hunter_slot(sid, person_id, {"gore_level": "low", "colour_blind_cues": "shapes"})

	# 4. MiningFoundrySim: join slot & stake dedicated shallow-drift hematite iron outcrop claim
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1112")
	if mining_sim.settlements.is_empty():
		_seed_fallback_mining_settlements()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1114")
	if not mining_sim.is_slot_active(sid):
		mining_sim.join_slot(sid, person_id, display_name, 1400, cult)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1116")
	var claim_id := 0
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1117")
	var stk := mining_sim.prospect_and_stake(sid, 0, "shallow_drift", "hematite_iron", ScreenWords.w("valley.wilderness_sites.belorgard_quarry_bench"))
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1118")
	if bool(stk.get("ok", false)):
		claim_id = int(stk["claim_id"])
		# Shore surface quarry bench safely with oak props + pump + safety lantern
		mining_sim.shore_and_equip(sid, claim_id, 6, true, true, false)

	# 5. Bound or local ItemLedger: ensure slot is active without disturbing existing state
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1124")
	var ledger := _active_ledger()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1125")
	if ledger != null and not ledger.is_slot_active(sid):
		var sname := _session.settlement_name() if _session != null else ScreenWords.w("valley.wilderness_sites.belorgard")
		ledger.join_player(sid, person_id, display_name, sname, cult, 360)

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1129")
	var slot_rec := {
		"slot_id": sid,
		"person_id": person_id,
		"display_name": display_name,
		"culture_id": cult,
		"moonwort_patch_id": int(p_sun.get("patch_id", 0)),
		"comfrey_patch_id": int(p_fev.get("patch_id", 0)),
		"thyme_patch_id": int(p_yar.get("patch_id", 0)),
		"quarry_claim_id": claim_id,
		"herbs_gathered": 0,
		"poultices_brewed": 0,
		"botanical_notes_logged": 0,
		"botanical_cursor": 0,
		"alignments_read": 0,
		"sky_read_day": 0,
		"candles_lit": 0,
		"blessings_invoked": 0,
		"omen_cursor": 0,
		"morale_points": 60,
		"warmth_bonus": 0,
		"last_lunar_phase": "",
		"last_constellation": "",
		"last_music_mood": "",
		"spoor_inspected": 0,
		"spoor_cursor": 0,
		"last_spoor_glyph": "",
		"last_spoor_badge": "",
		"scent_checks": 0,
		"scent_cursor": 0,
		"last_scent_stance": "",
		"last_scent_mm": 0,
		"census_submissions": 0,
		"census_log": [],
		"ore_chipped_tons": 0,
		"assays_completed": 0,
		"last_assay_purity_bp": 0,
		"ore_loaded_loads": 0,
		"ore_load_day": -1,
		"salvage_coin_cp": 0,
		"coin_cp": 360,
		"discoveries": [],
		"action_counts": {
			"herbalist_glade": 0,
			"standing_stone_shrine": 0,
			"wildlife_tracking_blind": 0,
			"quarry_outcrop": 0,
		},
		"last_badge_by_site": {},
		"last_summary_by_site": {},
		"last_cue_by_site": {},
	}
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1180")
	_slot_states[sid] = slot_rec
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1181")
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd register_slot:1183")
	return slot_rec


func ensure_slot_initialized(slot_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return register_slot(slot_id)


func has_slot(slot_id: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return _slot_states.has(clampi(slot_id, 0, MAX_SLOT_ID))


func get_slot_summary(slot_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd get_slot_summary:1196")
	if not _slot_states.has(sid):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd get_slot_summary:1198")
	var out := (_slot_states[sid] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd get_slot_summary:1199")
	if _session != null and _session.surfaces != null and _session.surfaces.has_player(sid):
		out["coin_cp"] = maxi(0, _session.surfaces.coin_of(sid))      # the one purse
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd get_slot_summary:1201")
	return out


# ==============================================================================
# Live Interactive Wilderness Actions
# ==============================================================================

func perform_site_action(site_id: String, action_id: String, slot_id: int = -1, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := default_slot if slot_id < 0 else clampi(slot_id, 0, MAX_SLOT_ID)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1210")
	var clean_site := site_id.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1211")
	var clean_act := action_id.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1212")
	if not _by_id.has(clean_site):
		return {"ok": false, "error": "unknown_site:" + site_id}

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1215")
	var was_muted := AudioServer.is_bus_mute(0)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1216")
	var slot_rec := register_slot(sid)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1217")
	var result := _action_refusal(sid, slot_rec, clean_act)      # the one rule: the button asked it too (_refresh_modal)

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1219")
	match clean_site if result.is_empty() else "refused":
		"refused":
			pass
		"herbalist_glade":
			result = _exec_herbalist_action(sid, slot_rec, clean_act, opts)
		"standing_stone_shrine":
			result = _exec_shrine_action(sid, slot_rec, clean_act, opts)
		"wildlife_tracking_blind":
			result = _exec_wildlife_action(sid, slot_rec, clean_act, opts)
		"quarry_outcrop":
			result = _exec_quarry_action(sid, slot_rec, clean_act, opts)
		_:
			return {"ok": false, "error": "unsupported_site:" + clean_site}

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1233")
	if not bool(result.get("ok", false)):
		if String(result.get("text", "")) != "":           # a refusal in words stands on the card, as an act's result does
			(slot_rec["last_badge_by_site"] as Dictionary)[clean_site] = ScreenWords.w("valley.activity_stations.not_now")
			(slot_rec["last_summary_by_site"] as Dictionary)[clean_site] = String(result["text"])
			if _modal_open and _active_site_id == clean_site and _active_slot_id == sid:
				_refresh_modal()
		if was_muted or DisplayServer.get_name() == "headless":
			AudioServer.set_bus_mute(0, true)
		return result

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1243")
	var primary_cue := String(result.get("audio_cue", "ui_notice_chime"))
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1244")
	var badge_text := String(result.get("badge", clean_site.to_upper()))
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1245")
	var detail_text := String(result.get("detail", ""))
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1246")
	var notice_line := String(result.get("notice_line", "%s — %s" % [badge_text, detail_text]))

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1248")
	var counts: Dictionary = slot_rec["action_counts"] as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1249")
	counts[clean_site] = int(counts.get(clean_site, 0)) + 1
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1250")
	var disc_arr: Array = slot_rec["discoveries"] as Array
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1251")
	if not (clean_site in disc_arr):
		disc_arr.append(clean_site)
		disc_arr.sort()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1254")
	_total_actions += 1
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1255")
	(slot_rec["last_badge_by_site"] as Dictionary)[clean_site] = badge_text
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1256")
	(slot_rec["last_summary_by_site"] as Dictionary)[clean_site] = detail_text
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1257")
	(slot_rec["last_cue_by_site"] as Dictionary)[clean_site] = primary_cue

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1259")
	var audio_receipt := _dispatch_site_audio(sid, primary_cue, notice_line)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1260")
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1263")
	var notice_receipt := _dispatch_site_notice(sid, clean_site, notice_line)

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1265")
	var receipt := {
		"ok": true,
		"slot_id": sid,
		"site_id": clean_site,
		"action_id": clean_act,
		"badge": badge_text,
		"detail": detail_text,
		"notice_line": notice_line,
		"audio_cue": primary_cue,
		"audio_receipt": audio_receipt,
		"notice_receipt": notice_receipt,
		"music_receipt": result.get("music_receipt", {}),
		"sim_result": result.get("sim_result", {}),
		"site_action_count": int(counts[clean_site]),
		"total_actions": _total_actions,
	}
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1281")
	_last_action_receipt = receipt.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1282")
	site_action_executed.emit(sid, clean_site, clean_act, receipt)

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1284")
	if _modal_open and _active_site_id == clean_site and _active_slot_id == sid:
		_refresh_modal()

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd perform_site_action:1287")
	return receipt


func _ensure_ready_herb_patch(slot_rec: Dictionary, key: String, species_id: String, sid: int) -> int:
	var zzt := Time.get_ticks_usec()
	var pid := int(slot_rec.get(key, 0))
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _ensure_ready_herb_patch:1292")
	var p := herbalism_sim.get_patch(pid)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _ensure_ready_herb_patch:1293")
	var needs_spawn := p.is_empty() or int(p.get("regrowth_remaining_ticks", 0)) > 0
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _ensure_ready_herb_patch:1294")
	if needs_spawn:
		var active_sid := _session.active_settlement_id if _session != null else 1001
		var sp := herbalism_sim.spawn_patch(species_id, "temperate_meadow", 380 + sid * 4 + int(slot_rec["herbs_gathered"]), 64, active_sid)
		if bool(sp.get("ok", false)):
			pid = int(sp["patch_id"])
			slot_rec[key] = pid
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _ensure_ready_herb_patch:1300")
	return pid


func _exec_herbalist_action(sid: int, slot_rec: Dictionary, act_id: String, _opts: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ledger := _active_ledger()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _exec_herbalist_action:1305")
	var wsim := _active_weather_sim()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _exec_herbalist_action:1306")
	if wsim != null:
		herbalism_sim.sync_weather_from_sim(wsim)

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _exec_herbalist_action:1309")
	match act_id:
		"gather_herbs":
			var gathered_total := 0
			var species_notes: Array[String] = []
			var forage_receipts: Array[Dictionary] = []
			if herbalism_sim.season == "Winter":
				# Evergreen yarrow remains lush and harvestable through frost
				var y_pid := _ensure_ready_herb_patch(slot_rec, "thyme_patch_id", "evergreen_yarrow", sid)
				var ry := herbalism_sim.forage_specimen(sid, y_pid, "root_sparing", ledger)
				if not bool(ry.get("ok", false)):
					return ry
				gathered_total += int(ry.get("qty", 0))
				species_notes.append(ScreenWords.w("valley.wilderness_sites.wild_thyme_and_yarrow", {"qty": int(ry.get("qty", 0))}))
				forage_receipts.append(ry)
			else:
				var m_pid := _ensure_ready_herb_patch(slot_rec, "moonwort_patch_id", "sunbloom", sid)
				var r_moon := herbalism_sim.forage_specimen(sid, m_pid, "root_sparing", ledger)
				if not bool(r_moon.get("ok", false)):
					return r_moon
				var c_pid := _ensure_ready_herb_patch(slot_rec, "comfrey_patch_id", "feverfew", sid)
				var r_comf := herbalism_sim.forage_specimen(sid, c_pid, "root_sparing", ledger)
				if not bool(r_comf.get("ok", false)):
					return r_comf
				gathered_total = int(r_moon.get("qty", 0)) + int(r_comf.get("qty", 0))
				species_notes.append(ScreenWords.w("valley.wilderness_sites.moonwort_and_sunbloom", {"qty": int(r_moon.get("qty", 0))}))
				species_notes.append(ScreenWords.w("valley.wilderness_sites.comfrey_and_feverfew", {"qty": int(r_comf.get("qty", 0))}))
				forage_receipts.append(r_moon)
				forage_receipts.append(r_comf)

			slot_rec["herbs_gathered"] = int(slot_rec["herbs_gathered"]) + gathered_total
			var detail := ScreenWords.w("valley.wilderness_sites.you_cut_what_the_beds_could", {"herbalism_sim": String(herbalism_sim.season).to_lower(), "join": ", ".join(species_notes), "herbs_gathered": VoiceWords.count(int(slot_rec["herbs_gathered"]), "herb")})
			return {
				"ok": true,
				"audio_cue": "step_grass",
				"badge": ScreenWords.w("valley.wilderness_sites.gathered", {"count": VoiceWords.count(gathered_total, "herb")}),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.wilderness_sites.you_gathered_from_the_herb_beds", {"join": ", ".join(species_notes)}),
				"sim_result": {
					"gathered_qty": gathered_total,
					"season": herbalism_sim.season,
					"forages": forage_receipts,
					"herbs_gathered_total": int(slot_rec["herbs_gathered"]),
				},
			}

		"brew_poultice":
			# Ensure slot has at least 1 sunbloom + 1 feverfew (root-sparing glade forage + drying rack prep)
			herbalism_sim.trim_to_ledger(sid, ledger)      # what the bench or the chest took is not here twice
			var h_st := herbalism_sim.get_slot_state(sid)
			var fresh_m: Dictionary = h_st.get("fresh_herbs", {}) as Dictionary
			var dry_m: Dictionary = h_st.get("dried_herbs", {}) as Dictionary
			var have_sun := int((fresh_m.get("sunbloom", {}) as Dictionary).get("qty", 0)) + int((dry_m.get("sunbloom", {}) as Dictionary).get("qty", 0))
			var have_fev := int((fresh_m.get("feverfew", {}) as Dictionary).get("qty", 0)) + int((dry_m.get("feverfew", {}) as Dictionary).get("qty", 0))
			var prev_season := herbalism_sim.season
			if have_sun < 1 or have_fev < 1:
				if herbalism_sim.season == "Winter":
					# Sheltered herbalist coldframe provides live herbs when winter snow blankets open beds
					herbalism_sim.set_climate_state("Spring", herbalism_sim.weather_state, herbalism_sim.precipitation_bps, herbalism_sim.ambient_temp_dc)  # l10n: ok (the season as the weather keeps it)
				if have_sun < 1:
					var mp := _ensure_ready_herb_patch(slot_rec, "moonwort_patch_id", "sunbloom", sid)
					herbalism_sim.forage_specimen(sid, mp, "root_sparing", ledger)
				if have_fev < 1:
					var cp := _ensure_ready_herb_patch(slot_rec, "comfrey_patch_id", "feverfew", sid)
					herbalism_sim.forage_specimen(sid, cp, "root_sparing", ledger)
				if prev_season == "Winter":
					herbalism_sim.set_climate_state(prev_season, herbalism_sim.weather_state, herbalism_sim.precipitation_bps, herbalism_sim.ambient_temp_dc)
			# Dry one fresh feverfew on the glade drying rack (+15% potency) when available
			var cur_st := herbalism_sim.get_slot_state(sid)
			var cur_fresh: Dictionary = cur_st.get("fresh_herbs", {}) as Dictionary
			if cur_fresh.has("feverfew") and int((cur_fresh["feverfew"] as Dictionary).get("qty", 0)) >= 1:
				herbalism_sim.dry_herb(sid, "feverfew", 1, ledger)

			var b_res := herbalism_sim.brew_poultice(sid, "feverfew_salve", ledger, null, null, {
				"settlement_id": _session.active_settlement_id if _session != null else 1001,
				"apply_cure": false,
			})
			if not bool(b_res.get("ok", false)):
				return b_res
			slot_rec["poultices_brewed"] = int(slot_rec["poultices_brewed"]) + 1
			var pot_pct := int(b_res.get("potency_bps", 7800)) / 100
			var detail := ScreenWords.w("valley.wilderness_sites.you_made_a_made_so_far", {"display_name": String(b_res.get("display_name", ScreenWords.w("valley.wilderness_sites.field_poultice"))).to_lower(), "strength_word": _strength_word(pot_pct), "poultices_brewed": VoiceWords.count(int(slot_rec["poultices_brewed"]), "poultice")})
			return {
				"ok": true,
				"audio_cue": "mug_set",
				"badge": ScreenWords.w("valley.wilderness_sites.poultice_made"),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.wilderness_sites.you_made_a_at_the_herb_beds", {"display_name": String(b_res.get("display_name", ScreenWords.w("valley.wilderness_sites.field_poultice"))).to_lower(), "strength_word": _strength_word(pot_pct)}),
				"sim_result": b_res,
			}

		"log_botanical_note":
			var cursor := int(slot_rec["botanical_cursor"])
			slot_rec["botanical_cursor"] = cursor + 1
			var sp_id: String = BOTANICAL_SPECIES_CYCLE[cursor % BOTANICAL_SPECIES_CYCLE.size()]
			var note_txt := ScreenWords.w("valley.wilderness_sites.pressed_at_the_herb_beds_by_the", {"sp_id": sp_id.replace("_", " ")})
			var r_rec := herbalism_sim.record_herbal(sid, sp_id, "temperate_meadow", note_txt)
			if not bool(r_rec.get("ok", false)):
				return r_rec
			slot_rec["botanical_notes_logged"] = int(slot_rec["botanical_notes_logged"]) + 1
			var codex_entry := _record_codex_discovery(sid, "livelihoods", cursor)
			var sp_def: Dictionary = HerbalismSim.FLORA_CATALOG[sp_id] as Dictionary
			var detail := ScreenWords.w("valley.wilderness_sites.you_pressed_into_your_herbal_it", {"display_name": String(sp_def["display_name"]).to_lower(), "catalog_count": VoiceWords.count(int(r_rec.get("catalog_count", 1)), "kind")})
			return {
				"ok": true,
				"audio_cue": "page_turn",
				"badge": ScreenWords.w("valley.wilderness_sites.pressed_into_the_herbal"),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.wilderness_sites.you_pressed_into_your_herbal", {"display_name": String(sp_def["display_name"]).to_lower()}),
				"sim_result": {
					"species_id": sp_id,
					"entry_id": int(r_rec.get("entry_id", 0)),
					"catalog_count": int(r_rec.get("catalog_count", 0)),
					"mastery_bps": int(r_rec.get("mastery_bps", 0)),
					"codex_entry_id": codex_entry,
				},
			}
		_:
			return {"ok": false, "error": "unknown_herbalist_action:" + act_id}


const HAULERS_GONE := "valley.wilderness_sites.the_haulers_have_been_and_gone"
const NOTHING_TO_LOAD := "valley.wilderness_sites.there_is_nothing_chipped_to"


## Why `sid` may not do `act_id` at a wild place now ({ok false, error, text}); {} when it may. The one rule for the deed
## and for the button that offers it (S12).
func _action_refusal(sid: int, slot_rec: Dictionary, act_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var in_journey: bool = _session != null and _session.chronicle != null
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _action_refusal:1437")
	var tick := int(_session.chronicle.call(&"get_tick")) if in_journey else 0
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _action_refusal:1438")
	var today := tick / 1440
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _action_refusal:1439")
	match act_id:
		"read_celestial_alignment":
			# The same sky all day: one reading a day (QA audit 2: four presses, four star shapes learnt for nothing).
			if int(slot_rec.get("sky_read_day", 0)) == maxi(1440, tick) / AstronomyOmensSim.TICKS_PER_DAY:
				return {"ok": false, "error": "once_a_day", "text": ScreenWords.w(SKY_READ_TODAY)}
		"load_salvaged_ore":
			if not in_journey:
				return {}
			if int(slot_rec.get("ore_load_day", -1)) == today:
				return {"ok": false, "error": "once_a_day", "text": ScreenWords.w(HAULERS_GONE)}
			var sl: Dictionary = mining_sim.slots.get(sid, {})
			if int((sl.get("stamped_ore_stock", {}) as Dictionary).get("hematite_iron", 0)) <= 0 and int((sl.get("raw_ore_stock", {}) as Dictionary).get("hematite_iron", 0)) <= 0:
				return {"ok": false, "error": "no_ore", "text": ScreenWords.w(NOTHING_TO_LOAD)}
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _action_refusal:1452")
	return {}
const SKY_READ_TODAY := "valley.wilderness_sites.you_have_read_tonights_sky_it"
const MOON_WORDS := {
	"new_moon": "valley.wilderness_sites.there_is_no_moon_tonight", "waxing_crescent": "valley.wilderness_sites.the_moon_is_a_thin_sickle_and",
	"first_quarter": "valley.wilderness_sites.the_moon_is_half_full_and", "waxing_gibbous": "valley.wilderness_sites.the_moon_is_nearly_full",
	"full_moon": "valley.wilderness_sites.the_moon_is_full", "waning_gibbous": "valley.wilderness_sites.the_moon_is_just_past_full",
	"last_quarter": "valley.wilderness_sites.the_moon_is_half_full_and_2", "waning_crescent": "valley.wilderness_sites.the_moon_is_a_thin_sickle_and_2",
}


## What a reading of the sky says, in plain words: the moon, and the star shape learnt ("" when he knows them all).
static func sky_words(phase: String, star_shape: String) -> String:
	var zzt := Time.get_ticks_usec()
	var moon := ScreenWords.w(MOON_WORDS.get(phase, ScreenWords.w("valley.wilderness_sites.the_moon_keeps_behind_the_haze")))
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd sky_words:1465")
	if star_shape == "":
		return moon + ScreenWords.w("valley.wilderness_sites.you_know_every_star_shape_over")
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd sky_words:1467")
	var shape := "the " + star_shape.substr(4) if star_shape.begins_with("The ") else star_shape
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd sky_words:1468")
	return ScreenWords.w("valley.wilderness_sites.you_make_out_among_the_stars", {"moon": moon, "shape": shape})


## Why the slot reads no more of the sky today ("" when he may): for the shrine's button.
func sky_refusal(slot_id: int) -> String:
	var zzt := Time.get_ticks_usec()
	_ensure_simulators()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd sky_refusal:1474")
	return String(_action_refusal(slot_id, register_slot(slot_id), "read_celestial_alignment").get("text", ""))


## The wayside shrine's reading of the sky for the slot (ValleyPlaces "wayshrine", choice "stars"): the moon and one
## star shape learnt, once a day. The words only: the card says them, so no notice is sent as well.
func read_sky(slot_id: int = -1) -> String:
	var zzt := Time.get_ticks_usec()
	_ensure_simulators()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd read_sky:1481")
	var sid := default_slot if slot_id < 0 else clampi(slot_id, 0, MAX_SLOT_ID)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd read_sky:1482")
	var no := sky_refusal(sid)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd read_sky:1483")
	if no != "":
		return no
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd read_sky:1485")
	var r := _exec_shrine_action(sid, register_slot(sid), "read_celestial_alignment", {})
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd read_sky:1486")
	return String(r.get("notice_line", r.get("text", "")))


func _exec_shrine_action(sid: int, slot_rec: Dictionary, act_id: String, _opts: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var wsim := _active_weather_sim()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _exec_shrine_action:1491")
	var wsnap := wsim.get_snapshot() if wsim != null else {"weather_state": "clear", "ambient_temp_dc": 150, "season": ScreenWords.w("valley.wilderness_sites.spring"), "wind_speed_dkts": 80}
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _exec_shrine_action:1492")
	var w_state := String(wsnap.get("weather_state", "clear"))
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _exec_shrine_action:1493")
	var cur_tick := 1440
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _exec_shrine_action:1494")
	if _session != null and _session.chronicle != null and _session.chronicle.has_method(&"get_tick"):
		cur_tick = maxi(1440, int(_session.chronicle.call(&"get_tick")))
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _exec_shrine_action:1496")
	astronomy_sim.set_time(cur_tick, w_state)

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _exec_shrine_action:1498")
	match act_id:
		"read_celestial_alignment":
			slot_rec["sky_read_day"] = cur_tick / AstronomyOmensSim.TICKS_PER_DAY
			var eph := astronomy_sim.get_current_ephemeris()
			var pred := astronomy_sim.predict_eclipse(sid, 180)
			var a_st := astronomy_sim.get_slot_state(sid)
			var charted: Array = a_st.get("charted_constellations", []) as Array
			var zenith_list: Array = eph.get("zenith_constellations", []) as Array
			var pick_cid := ""
			for zc: Variant in zenith_list:
				var zcs := String(zc)
				if not (zcs in charted):
					pick_cid = zcs
					break
			if pick_cid == "":
				for cid: String in AstronomyOmensSim.CONSTELLATION_ORDER:
					if not (cid in charted):
						pick_cid = cid
						break

			var chart_res: Dictionary = {}
			var charted_name := ""
			if pick_cid != "":
				# Use shrine's clear twilight star-sighting alignment tick (22:00) for astrolabe charting
				var night_tick := (cur_tick / AstronomyOmensSim.TICKS_PER_DAY) * AstronomyOmensSim.TICKS_PER_DAY + 22 * AstronomyOmensSim.TICKS_PER_HOUR
				chart_res = astronomy_sim.chart_constellation(sid, pick_cid, {"tick": night_tick, "weather": "clear"})
				charted_name = String(chart_res.get("cultural_lore_name", pick_cid))
			else:
				astronomy_sim.read_tide_table(sid, 7)
				charted_name = ""

			slot_rec["alignments_read"] = int(slot_rec["alignments_read"]) + 1
			slot_rec["last_lunar_phase"] = String(eph.get("lunar_phase", "new_moon"))
			slot_rec["last_constellation"] = charted_name
			var pred_d: Dictionary = pred.get("prediction", {}) as Dictionary
			var detail := ScreenWords.w("valley.wilderness_sites.the_moon_is_a_the_sky_you", {"last_lunar_phase": String(slot_rec["last_lunar_phase"]).replace("_", " "), "w_state": w_state.replace("_", " "), "charted_name": charted_name if charted_name != "" else ScreenWords.w("valley.wilderness_sites.nothing_new"), "blood_moon_count": VoiceWords.count(int(pred_d.get("blood_moon_count", 0)), ScreenWords.w("valley.wilderness_sites.blood_moon")), "solar_eclipse_count": VoiceWords.count(int(pred_d.get("solar_eclipse_count", 0)), "eclipse", "eclipses"), "comet_count": VoiceWords.count(int(pred_d.get("comet_count", 0)), "comet")})
			return {
				"ok": true,
				"audio_cue": "ui_notice_chime",
				"badge": ScreenWords.w("valley.wilderness_sites.the_sky_read"),
				"detail": detail,
				"notice_line": sky_words(String(slot_rec["last_lunar_phase"]), charted_name),
				"sim_result": {
					"ephemeris": eph,
					"prediction": pred_d,
					"chart_result": chart_res,
					"charted_name": charted_name,
					"weather_state": w_state,
				},
			}

		"light_offering_candle":
			slot_rec["candles_lit"] = int(slot_rec["candles_lit"]) + 1
			slot_rec["warmth_bonus"] = mini(100, int(slot_rec["warmth_bonus"]) + 8)
			slot_rec["morale_points"] = mini(100, int(slot_rec["morale_points"]) + 5)
			var shelter_bps := 4500
			if wsim != null:
				wsim.set_slot_shelter(sid, shelter_bps)
			if sid == default_slot and _shrine_candle_light != null and is_instance_valid(_shrine_candle_light):
				_shrine_candle_light.light_energy = minf(3.2, 2.35 + float(int(slot_rec["candles_lit"])) * 0.18)
			var music_res := _trigger_shrine_music(sid, AdaptiveMusicDirector.STATE_PEACEFUL_SETTLEMENT, "wilderness_shrine_candle")
			slot_rec["last_music_mood"] = String(music_res.get("mood", String(AdaptiveMusicDirector.STATE_PEACEFUL_SETTLEMENT)))
			var temp_c := float(int(wsnap.get("ambient_temp_dc", 150))) / 10.0
			var detail := ScreenWords.w("valley.wilderness_sites.you_lit_an_offering_candle_in", {"candles_lit": VoiceWords.count(int(slot_rec["candles_lit"]), "candle"), "warmth_word": ValleyActivityStations._warmth_word(temp_c), "w_state": w_state.replace("_", " ")})
			return {
				"ok": true,
				"audio_cue": "matter_ignite",
				"badge": ScreenWords.w("valley.wilderness_sites.candle_lit"),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.wilderness_sites.you_lit_a_wayfarers_candle_at"),
				"music_receipt": music_res,
				"sim_result": {
					"candles_lit": int(slot_rec["candles_lit"]),
					"warmth_bonus": int(slot_rec["warmth_bonus"]),
					"shelter_bps": shelter_bps,
					"weather_state": w_state,
					"ambient_temp_dc": int(wsnap.get("ambient_temp_dc", 150)),
				},
			}

		"invoke_roadfarer_blessing":
			var o_idx := int(slot_rec["omen_cursor"])
			slot_rec["omen_cursor"] = o_idx + 1
			var omen_k: String = OMEN_BLESSING_CYCLE[o_idx % OMEN_BLESSING_CYCLE.size()]
			var active_sid := _session.active_settlement_id if _session != null else 1001
			var proc := astronomy_sim.proclaim_omen(
				sid,
				omen_k,
				active_sid,
				ScreenWords.w("valley.wilderness_sites.roadfarers_blessing_invoked_at", {"w_state": w_state})
			)
			slot_rec["blessings_invoked"] = int(slot_rec["blessings_invoked"]) + 1
			slot_rec["morale_points"] = mini(100, int(slot_rec["morale_points"]) + 12)
			slot_rec["warmth_bonus"] = mini(100, int(slot_rec["warmth_bonus"]) + 15)
			if _session != null and _session.needs != null:
				_session.needs.tick_slot(sid, 0.25, {
					"in_water": false,
					"submersion": 0.0,
					"rain": 0.0,
					"ambient_temp_c": 22.0,
					"near_hearth": true,
					"hearth_strength": 2.0,
				})
			var music_res := _trigger_shrine_music(sid, AdaptiveMusicDirector.STATE_VICTORY_FLOURISH, "wilderness_shrine_blessing")
			slot_rec["last_music_mood"] = String(music_res.get("mood", String(AdaptiveMusicDirector.STATE_VICTORY_FLOURISH)))
			var detail := ScreenWords.w("valley.wilderness_sites.the_roadfarers_blessing_is_on", {"blessings_invoked": VoiceWords.count(int(slot_rec["blessings_invoked"]), "blessing")})
			return {
				"ok": true,
				"audio_cue": "spell_sanctity_cast",
				"badge": ScreenWords.w("valley.wilderness_sites.roadfarers_blessing"),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.wilderness_sites.you_asked_the_roadfarers"),
				"music_receipt": music_res,
				"sim_result": {
					"blessings_invoked": int(slot_rec["blessings_invoked"]),
					"morale_points": int(slot_rec["morale_points"]),
					"warmth_bonus": int(slot_rec["warmth_bonus"]),
					"proclamation_id": int(proc.get("proclamation_id", 0)),
					"omen_kind": omen_k,
				},
			}
		_:
			return {"ok": false, "error": "unknown_shrine_action:" + act_id}


func _exec_wildlife_action(sid: int, slot_rec: Dictionary, act_id: String, _opts: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var wsim := _active_weather_sim()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _exec_wildlife_action:1625")
	var wsnap := wsim.get_snapshot() if wsim != null else {"season": ScreenWords.w("valley.wilderness_sites.spring"), "weather_state": "clear", "wind_azimuth_deg": 240, "wind_speed_dkts": 80}
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _exec_wildlife_action:1626")
	var w_az := posmod(int(wsnap.get("wind_azimuth_deg", 240)), 360)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _exec_wildlife_action:1627")
	var w_mmps := clampi(int(wsnap.get("wind_speed_dkts", 80)) * 51, 500, 35000)

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _exec_wildlife_action:1629")
	match act_id:
		"inspect_spoor":
			var idx := int(slot_rec["spoor_cursor"])
			slot_rec["spoor_cursor"] = idx + 1
			var sc: Dictionary = SPOOR_CYCLE[idx % SPOOR_CYCLE.size()] as Dictionary
			var sp_id := String(sc["species_id"])
			var sp_kind := String(sc["kind"])
			var heading := (int(sc["heading_base"]) + idx * 37) % 360
			var spawned := wildlife_sim.spawn_spoor_trail(sid, "temperate_woodland", sp_id, sp_kind, {
				"heading_deg": heading,
				"freshness_milli": 940,
			})
			var tid := int(spawned.get("trail_id", 0))
			var inspected := wildlife_sim.inspect_spoor_for_slot(sid, tid)
			if not bool(inspected.get("ok", false)):
				return inspected
			slot_rec["spoor_inspected"] = int(slot_rec["spoor_inspected"]) + 1
			slot_rec["last_spoor_glyph"] = String(inspected.get("shape_glyph", "chevron_hoof"))
			slot_rec["last_spoor_badge"] = String(inspected.get("badge_token", "^V"))
			var who := String(inspected.get("species_name", ScreenWords.w("valley.activity_stations.red_deer"))).to_lower()
			var sign_word := String(inspected.get("label", ScreenWords.w("valley.wilderness_sites.cloven_hoofprint"))).to_lower()
			var way := ValleyActivityStations.compass_word(int(inspected.get("heading_deg", heading)))
			return {
				"ok": true,
				"audio_cue": "step_grass",
				"badge": who.capitalize(),
				"detail": ScreenWords.w("valley.activity_stations.they_went", {"sign_word": sign_word.left(1).to_upper() + sign_word.substr(1), "who": who, "freshness_milli": ValleyActivityStations._fresh_word(int(inspected.get("freshness_milli", 940))), "way": way}),
				"notice_line": ScreenWords.w("valley.wilderness_sites.you_read_the_tracks_by_the", {"who": who, "way": way}),
				"sim_result": inspected,
			}

		"check_wind_scent":
			var s_cur := int(slot_rec["scent_cursor"])
			slot_rec["scent_cursor"] = s_cur + 1
			# Cycle downwind (+180), crosswind (+90), upwind (+0) approach bearings against live wind
			var offsets: Array[int] = [180, 90, 0]
			var approach_deg := posmod(w_az + offsets[s_cur % offsets.size()], 360)
			var deer_scent := wildlife_sim.compute_scent_detection_mm("red_deer", approach_deg, sid, w_az, w_mmps)
			var wolf_scent := wildlife_sim.compute_scent_detection_mm("dire_wolf_pack", approach_deg, sid, w_az, w_mmps)
			slot_rec["scent_checks"] = int(slot_rec["scent_checks"]) + 1
			slot_rec["last_scent_stance"] = String(deer_scent.get("stance", "downwind"))
			slot_rec["last_scent_mm"] = int(deer_scent.get("detection_distance_mm", 0))
			var side := {"downwind": ScreenWords.w("valley.wilderness_sites.go_in_with_the_wind_at_your"), "crosswind": ScreenWords.w("valley.wilderness_sites.go_in_across_the_wind"), "upwind": ScreenWords.w("valley.wilderness_sites.go_in_against_the_wind")}
			var detail := ScreenWords.w("valley.wilderness_sites.the_wind_is_out_of_the_and_a", {"compass_word": ValleyActivityStations.compass_word(w_az), "last_scent_stance": String(side.get(String(slot_rec["last_scent_stance"]), ScreenWords.w("valley.wilderness_sites.go_in_as_you_stand"))), "detection_distance_m": ValleyActivityStations.paces_words(int(deer_scent["detection_distance_mm"])), "detection_distance_m2": ValleyActivityStations.paces_words(int(wolf_scent["detection_distance_mm"]))})
			return {
				"ok": true,
				"audio_cue": "spell_air_cast",
				"badge": ScreenWords.w("valley.activity_stations.the_wind"),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.wilderness_sites.the_wind_by_the_blind_is_out_of", {"compass_word": ValleyActivityStations.compass_word(w_az)}),
				"sim_result": {
					"red_deer": deer_scent,
					"dire_wolf_pack": wolf_scent,
					"wind_azimuth_deg": w_az,
					"wind_speed_mmps": w_mmps,
					"approach_deg": approach_deg,
				},
			}

		"submit_wildlife_census":
			var bstate := wildlife_sim.get_biome_state("temperate_woodland")
			var ambush := wildlife_sim.compute_ambush_profile("temperate_woodland")
			var herbivores := int(bstate.get("herbivore_pop", 0)) / 1000
			var predators := int(bstate.get("predator_pop", 0)) / 1000
			var apex := int(bstate.get("apex_pop", 0)) / 1000
			var forage_pct := int(bstate.get("forage_stock", 0)) / 1000
			var raid_pct := int(bstate.get("road_raid_pressure", 0)) / 1000
			var amb_pct := int(ambush.get("ambush_odds_milli", 0)) / 10
			var seq := int(slot_rec["census_submissions"]) + 1
			slot_rec["census_submissions"] = seq
			var entry := {
				"seq": seq,
				"biome_id": "temperate_woodland",
				"herbivore_heads": herbivores,
				"predator_heads": predators,
				"apex_heads": apex,
				"forage_pct": forage_pct,
				"raid_pressure_pct": raid_pct,
				"ambush_odds_pct": amb_pct,
			}
			(slot_rec["census_log"] as Array).append(entry)
			var codex_entry := _record_codex_discovery(sid, "almanac", seq - 1)
			entry["codex_entry_id"] = codex_entry
			return {
				"ok": true,
				"audio_cue": "page_turn",
				"badge": ScreenWords.w("valley.wilderness_sites.counted"),
				"detail": ScreenWords.w("valley.wilderness_sites.you_counted_of_game_and_from", {"count": VoiceWords.count(herbivores, "head", "head"), "count2": VoiceWords.count(predators, "wolf", "wolves"), "raid_pct": raid_pct}),
				"notice_line": ScreenWords.w("valley.wilderness_sites.you_counted_the_wood_from_the", {"count": VoiceWords.count(herbivores, "head", "head"), "count2": VoiceWords.count(predators, "wolf", "wolves")}),
				"sim_result": entry,
			}
		_:
			return {"ok": false, "error": "unknown_wildlife_action:" + act_id}


func _ensure_active_quarry_claim(sid: int, slot_rec: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var cid := int(slot_rec.get("quarry_claim_id", 0))
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _ensure_active_quarry_claim:1726")
	var cl := mining_sim.get_claim(cid)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _ensure_active_quarry_claim:1727")
	var need_new := cl.is_empty() or int(cl.get("reserve_tons", 0)) < 2 or String(cl.get("status", "")) == "exhausted_bust"
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _ensure_active_quarry_claim:1728")
	if need_new:
		if mining_sim.settlements.is_empty():
			_seed_fallback_mining_settlements()
		var stk := mining_sim.prospect_and_stake(sid, 0, "shallow_drift", "hematite_iron", ScreenWords.w("valley.wilderness_sites.belorgard_quarry_seam"))
		if bool(stk.get("ok", false)):
			cid = int(stk["claim_id"])
			slot_rec["quarry_claim_id"] = cid
			mining_sim.shore_and_equip(sid, cid, 6, true, true, false)
	elif bool(cl.get("shaft_collapsed", false)) or int(cl.get("stability_bp", 8000)) < 5000:
		mining_sim.shore_and_equip(sid, cid, 6, true, true, false)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _ensure_active_quarry_claim:1738")
	return cid


## The slot's real purse once the ledger's coin has reached it (ValleyPurse), or `own` for the bare node without a journey
## (QA audit 4 item 5: "your pouch holds" named a purse nobody has).
func _purse_now(sid: int, own: int) -> int:
	var zzt := Time.get_ticks_usec()
	if _session == null or _session.surfaces == null or not _session.surfaces.has_player(sid):
		return own
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _purse_now:1746")
	if _session.purse != null:
		_session.purse.reconcile(sid)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _purse_now:1748")
	return maxi(0, _session.surfaces.coin_of(sid))


func _exec_quarry_action(sid: int, slot_rec: Dictionary, act_id: String, _opts: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ledger := _active_ledger()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _exec_quarry_action:1753")
	var cid := _ensure_active_quarry_claim(sid, slot_rec)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _exec_quarry_action:1754")
	if cid == 0:
		return {"ok": false, "error": "quarry_claim_unavailable"}

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _exec_quarry_action:1757")
	match act_id:
		"chip_ore_seam":
			var ex := mining_sim.excavate_shift(sid, cid, 2, null, false)
			if not bool(ex.get("ok", false)):
				return ex
			var tons := int(ex.get("extracted_tons", 2))
			slot_rec["ore_chipped_tons"] = int(slot_rec["ore_chipped_tons"]) + tons
			var m_st := mining_sim.get_slot_state(sid)
			var raw_iron := int((m_st.get("raw_ore_stock", {}) as Dictionary).get("hematite_iron", 0))
			var detail := ScreenWords.w("valley.wilderness_sites.you_chipped_of_iron_ore_from", {"count": VoiceWords.count(tons, "ton"), "count2": VoiceWords.count(raw_iron, "ton"), "reserve_remaining": VoiceWords.count(int(ex.get("reserve_remaining", 0)), "ton"), "stability_bp": ScreenWords.w("valley.wilderness_sites.holds_firm") if int(ex.get("stability_bp", 8000)) >= 6000 else ScreenWords.w("valley.wilderness_sites.is_getting_loose")})
			return {
				"ok": true,
				"audio_cue": "clang_metal",
				"badge": ScreenWords.w("valley.wilderness_sites.of_ore", {"count": VoiceWords.count(tons, "ton")}),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.wilderness_sites.you_chipped_of_iron_ore_at_the", {"count": VoiceWords.count(tons, "ton"), "count2": VoiceWords.count(raw_iron, "ton")}),
				"sim_result": ex,
			}

		"assay_mineral_purity":
			var survey := mining_sim.survey_ore_prospect(0, "shallow_drift", "hematite_iron")
			if not bool(survey.get("ok", false)):
				return survey
			var stamped_res: Dictionary = {}
			var m_st := mining_sim.get_slot_state(sid)
			var raw_iron := int((m_st.get("raw_ore_stock", {}) as Dictionary).get("hematite_iron", 0))
			if raw_iron >= 1:
				stamped_res = mining_sim.stamp_ore(sid, cid, "hematite_iron", 1)
			var cl := mining_sim.get_claim(cid)
			var purity_bp := int(cl.get("purity_bp", int(survey.get("purity_bp", 7400))))
			slot_rec["assays_completed"] = int(slot_rec["assays_completed"]) + 1
			slot_rec["last_assay_purity_bp"] = purity_bp
			var royalty_bp := int(cl.get("royalty_bp", 1000))
			var detail := ScreenWords.w("valley.wilderness_sites.the_vein_is_iron_the_realm", {"richness_word": _richness_word(purity_bp), "royalty_bp": int(royalty_bp / 100), "ok": ScreenWords.w("valley.wilderness_sites.you_washed_a_ton_of_it_clean") if bool(stamped_res.get("ok", false)) else ScreenWords.w("valley.wilderness_sites.you_tried_a_sample_from_the")})
			return {
				"ok": true,
				"audio_cue": "step_stone_1",
				"badge": ScreenWords.w("valley.wilderness_sites.iron", {"richness_word": _richness_word(purity_bp).capitalize()}),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.wilderness_sites.you_tried_the_old_quarrys_vein", {"richness_word": _richness_word(purity_bp), "royalty_bp": int(royalty_bp / 100)}),
				"sim_result": {
					"purity_bp": purity_bp,
					"royalty_bp": royalty_bp,
					"survey": survey,
					"stamped": stamped_res,
				},
			}

		"load_salvaged_ore":
			# In a journey the haulers take one load a day, of ore he has chipped, and what they pay for leaves with them. The
			# button paid about 44 coppers a click without end and left the ore in the pack (cloud Z; the land's own quarry,
			# ValleyLand, is where digging is a trade). Without a session the old rule stands: a load is chipped if there is none.
			var in_journey: bool = _session != null and _session.chronicle != null
			var today := int(_session.chronicle.call(&"get_tick")) / 1440 if in_journey else 0
			var m_sl: Dictionary = mining_sim.slots[sid] as Dictionary
			var stamped_map: Dictionary = m_sl["stamped_ore_stock"] as Dictionary
			var raw_map: Dictionary = m_sl["raw_ore_stock"] as Dictionary
			if int(stamped_map.get("hematite_iron", 0)) <= 0 and int(raw_map.get("hematite_iron", 0)) <= 0:
				var chip_r := mining_sim.excavate_shift(sid, cid, 2, null, false)
				if not bool(chip_r.get("ok", false)):
					return chip_r
				slot_rec["ore_chipped_tons"] = int(slot_rec["ore_chipped_tons"]) + int(chip_r.get("extracted_tons", 2))

			var used_concentrate := false
			var load_units := 1
			if int(stamped_map.get("hematite_iron", 0)) >= 1:
				stamped_map["hematite_iron"] = int(stamped_map["hematite_iron"]) - 1
				used_concentrate = true
			else:
				raw_map["hematite_iron"] = maxi(0, int(raw_map.get("hematite_iron", 0)) - 1)

			var cl := mining_sim.get_claim(cid)
			var purity_bp := int(cl.get("purity_bp", 7400))
			var base_val := int((MiningFoundrySim.ORE_SPECS["hematite_iron"] as Dictionary)["value_per_ton_cp"])
			var payout_cp := maxi(18, (base_val * (purity_bp + (1500 if used_concentrate else 0))) / MiningFoundrySim.BPS_MAX)

			# Credit real commodity stack & coin into slot's ItemLedger!
			if ledger != null and ledger.is_slot_active(sid):
				var ldst: Dictionary = ledger.slot_state(sid)
				var comms: Dictionary = ldst["commodities"] as Dictionary
				var q_band := "prime" if used_concentrate else "common"
				if in_journey:
					load_units = 0         # sold, not kept
				var skey := "ferrous.deep|raw|%s" % q_band
				if load_units <= 0:
					pass
				elif comms.has(skey):
					(comms[skey] as Dictionary)["count"] = int((comms[skey] as Dictionary)["count"]) + load_units
				else:
					comms[skey] = {
						"id": "ferrous.deep",
						"count": load_units,
						"freshness_state": "raw",
						"quality_band": q_band,
						"unit_kg": 1.8,
					}
				ldst["coin"] = int(ldst.get("coin", 0)) + payout_cp
				ledger._recompute_encumbrance(ldst)

			slot_rec["ore_load_day"] = today
			slot_rec["ore_loaded_loads"] = int(slot_rec["ore_loaded_loads"]) + 1
			slot_rec["salvage_coin_cp"] = int(slot_rec["salvage_coin_cp"]) + payout_cp
			slot_rec["coin_cp"] = _purse_now(sid, int(slot_rec["coin_cp"]) + payout_cp)
			var detail := ScreenWords.w("valley.wilderness_sites.you_packed_iron_ore_for_the", {"used_concentrate": "washed" if used_concentrate else "raw", "money": VoiceWords.money(payout_cp), "salvage_coin_cp": VoiceWords.money(int(slot_rec["salvage_coin_cp"])), "coin_cp": VoiceWords.money(int(slot_rec["coin_cp"]))})
			return {
				"ok": true,
				"audio_cue": "ui_coin_clink",
				"badge": ScreenWords.w("valley.wilderness_sites.ore_sold", {"money": VoiceWords.money(payout_cp)}),
				"detail": detail,
				"notice_line": ScreenWords.w("valley.wilderness_sites.you_packed_iron_ore_at_the_old", {"money": VoiceWords.money(payout_cp)}),
				"sim_result": {
					"load_units": load_units,
					"used_concentrate": used_concentrate,
					"purity_bp": purity_bp,
					"payout_cp": payout_cp,
					"coin_cp": int(slot_rec["coin_cp"]),
					"ledger_commodity_id": "ferrous.deep",
				},
			}
		_:
			return {"ok": false, "error": "unknown_quarry_action:" + act_id}


func _record_codex_discovery(slot_id: int, chapter_id: String, cursor: int) -> String:
	var zzt := Time.get_ticks_usec()
	if _orchestrator == null or not is_instance_valid(_orchestrator):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _record_codex_discovery:1883")
	var cm := _orchestrator.ensure_codex_model()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _record_codex_discovery:1884")
	if cm == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _record_codex_discovery:1886")
	cm.register_slot(slot_id)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _record_codex_discovery:1887")
	var ids := cm.get_chapter_entry_ids(chapter_id)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _record_codex_discovery:1888")
	if ids.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _record_codex_discovery:1890")
	var eid := String(ids[posmod(cursor, ids.size())])
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _record_codex_discovery:1891")
	cm.discover_entry(slot_id, eid)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _record_codex_discovery:1892")
	return eid


func _trigger_shrine_music(slot_id: int, mood: StringName, reason: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var was_muted := AudioServer.is_bus_mute(0)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _trigger_shrine_music:1897")
	var out := {
		"ok": false,
		"mood": String(mood),
		"applied": false,
		"reason": reason,
	}
	# Only apply live AdaptiveMusicDirector transition for local listener slot so Slot 1 never hijacks Slot 0's audio.
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _trigger_shrine_music:1904")
	if slot_id == default_slot and _orchestrator != null and is_instance_valid(_orchestrator):
		var fade_s := 0.0 if DisplayServer.get_name() == "headless" else 0.9
		var m_res := _orchestrator.set_music_mood(mood, fade_s, reason, false)
		out["ok"] = bool(m_res.get("ok", false))
		out["applied"] = bool(m_res.get("ok", false))
		out["director_result"] = m_res
		out["current_mood"] = String(_orchestrator.current_music_mood())
	else:
		out["ok"] = true
		out["applied"] = false
		out["current_mood"] = String(mood)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _trigger_shrine_music:1915")
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _trigger_shrine_music:1917")
	_last_music_transition = out.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _trigger_shrine_music:1918")
	return out


func _dispatch_site_audio(slot_id: int, cue_id: String, caption_text: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var was_muted := AudioServer.is_bus_mute(0)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _dispatch_site_audio:1923")
	var receipt: Dictionary = {"ok": false, "cue": cue_id, "source": "none"}
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _dispatch_site_audio:1924")
	if _sound_bank != null and is_instance_valid(_sound_bank):
		receipt = _sound_bank.play_ui(
			StringName(cue_id),
			world_seed + 900 + _total_actions,
			slot_id,
			SoundBank.BUS_SFX,
			0.0,
			1.0,
			caption_text
		)
	elif _audio_bridge != null and is_instance_valid(_audio_bridge):
		receipt = _audio_bridge.on_ui_event(&"notice", slot_id)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _dispatch_site_audio:1936")
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _dispatch_site_audio:1938")
	return receipt


func _dispatch_site_notice(slot_id: int, site_id: String, notice_line: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _session == null or _session.notice_feed == null:
		return {"ok": false, "reason": "no_notice_feed"}
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _dispatch_site_notice:1944")
	var nf := _session.notice_feed
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _dispatch_site_notice:1945")
	if not nf.has_slot(slot_id):
		nf.register_slot(slot_id)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _dispatch_site_notice:1947")
	var cur_tick := 1440
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _dispatch_site_notice:1948")
	if _session.chronicle != null and _session.chronicle.has_method(&"get_tick"):
		cur_tick = int(_session.chronicle.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _dispatch_site_notice:1950")
	var nf_st := nf._get_slot_state(slot_id)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _dispatch_site_notice:1951")
	var last_toast_ms := int(nf_st.get("last_toast_ms", 0))
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _dispatch_site_notice:1952")
	var notice_ms := maxi(cur_tick * 1000 + _total_actions * 5000 + 6000, last_toast_ms + nf.toast_min_interval_ms + 500)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _dispatch_site_notice:1953")
	var res := nf.push_event(slot_id, "TechniqueLearned", {
		"event_id": (19 << 56) | _total_actions,
		"tick": cur_tick,
		"now_ms": notice_ms,
		"settlement_id": _session.active_settlement_id,
		"player_settlement_id": _session.active_settlement_id,
		"in_settlement": true,
		"is_actor": true,
		"toast_when_override": true,
		"site_id": site_id,
		"text": notice_line,
	})
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _dispatch_site_notice:1965")
	if slot_id == default_slot and _orchestrator != null and _orchestrator.notice_toast_bar != null:
		_orchestrator.notice_toast_bar.poll(notice_ms)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _dispatch_site_notice:1967")
	return res


# ==============================================================================
# Upright UiSkin Wilderness Exploration Overlay (CanvasLayer — Upright & Unclipped)
# ==============================================================================

func is_modal_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _modal_open and _presenter != null and is_instance_valid(_presenter) and _presenter.is_open()


func active_site_id() -> String:
	var zzt := Time.get_ticks_usec()
	return _active_site_id if is_modal_open() else ""


func active_slot_id() -> int:
	var zzt := Time.get_ticks_usec()
	return _active_slot_id


func open_site(site_id: String, slot_id: int = -1, skin_override: String = "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var clean_id := site_id.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd open_site:1988")
	if not _by_id.has(clean_id):
		return {"ok": false, "error": "unknown_site:" + site_id}
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd open_site:1990")
	var sid := default_slot if slot_id < 0 else clampi(slot_id, 0, MAX_SLOT_ID)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd open_site:1991")
	register_slot(sid)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd open_site:1992")
	_ensure_modal_built()

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd open_site:1994")
	if skin_override.strip_edges() != "":
		_modal_skin_id = skin_override.strip_edges().to_lower()
	elif _session != null:
		var cult := _session.settlement_culture(_session.active_settlement_id)
		if cult != "":
			_modal_skin_id = cult

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd open_site:2001")
	_active_site_id = clean_id
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd open_site:2002")
	_active_slot_id = sid
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd open_site:2003")
	_modal_open = true
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd open_site:2004")
	_refresh_modal()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd open_site:2005")
	if not is_modal_open():
		_modal_open = false
		_active_site_id = ""
		return {"ok": false, "error": "interaction_card_blocked"}

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd open_site:2010")
	var open_audio := _dispatch_site_audio(sid, "ui_panel_open", "")
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd open_site:2011")
	site_opened.emit(sid, clean_id)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd open_site:2012")
	return {
		"ok": true,
		"site_id": clean_id,
		"slot_id": sid,
		"title": String((_by_id[clean_id] as Dictionary)["title"]),
		"audio_receipt": open_audio,
	}


func close_site(play_foley: bool = false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var prev_id := _active_site_id
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd close_site:2023")
	var prev_slot := _active_slot_id
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd close_site:2024")
	if not _modal_open:
		return {"ok": true, "was_open": false}
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd close_site:2026")
	_modal_open = false
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd close_site:2027")
	_active_site_id = ""
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd close_site:2028")
	if _presenter != null and is_instance_valid(_presenter):
		_presenter.dismiss()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd close_site:2030")
	if play_foley:
		_dispatch_site_audio(prev_slot, "ui_panel_close", "")
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd close_site:2032")
	site_closed.emit(prev_slot, prev_id)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd close_site:2033")
	return {"ok": true, "was_open": true, "site_id": prev_id, "slot_id": prev_slot}


func get_modal_rect() -> Rect2:
	var zzt := Time.get_ticks_usec()
	if _presenter == null or not is_instance_valid(_presenter):
		return Rect2()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd get_modal_rect:2039")
	return _presenter.rect()


func get_action_button(index: int) -> Button:
	var zzt := Time.get_ticks_usec()
	if _presenter == null or not is_instance_valid(_presenter) or not is_modal_open():
		return null
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd get_action_button:2045")
	return _presenter.choice_button_at(index)


func is_modal_upright() -> bool:
	var zzt := Time.get_ticks_usec()
	if _presenter == null or not is_instance_valid(_presenter):
		return true
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd is_modal_upright:2051")
	return _presenter.is_upright()


static func _subtree_upright(node: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	if node is Control and not is_zero_approx((node as Control).rotation):
		return false
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _subtree_upright:2057")
	for ch in node.get_children():
		if not _subtree_upright(ch):
			return false
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _subtree_upright:2060")
	return true


## Reflows the wilderness exploration overlay explicitly for a target viewport size.
## Where the card sits on a viewport of `vs` pixels, in that viewport's pixels. The card is laid out on the
## 900-du-high UI canvas (docked right, inside the safe margin), so this is its canvas rect at that viewport's scale.
func apply_layout_for_size(vs: Vector2) -> Rect2:
	var zzt := Time.get_ticks_usec()
	_ensure_modal_built()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd apply_layout_for_size:2068")
	var du := get_modal_rect()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd apply_layout_for_size:2069")
	if du.size == Vector2.ZERO or vs.y <= 0.0:
		return du
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd apply_layout_for_size:2071")
	var px_per_du := vs.y / 900.0
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd apply_layout_for_size:2072")
	var canvas_w := vs.x / px_per_du
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd apply_layout_for_size:2073")
	var pos := Vector2(canvas_w - 32.0 - du.size.x, (900.0 - du.size.y) * 0.5)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd apply_layout_for_size:2074")
	return Rect2(pos * px_per_du, du.size * px_per_du)


func _unhandled_input(event: InputEvent) -> void:
	var zzt := Time.get_ticks_usec()
	if not is_modal_open():
		return
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _unhandled_input:2080")
	var want_close := (InputMap.has_action(&"menu_back") and event.is_action_pressed(&"menu_back")) \
		or (InputMap.has_action(&"pause") and event.is_action_pressed(&"pause")) \
		or (InputMap.has_action(&"ui_cancel") and event.is_action_pressed(&"ui_cancel"))
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _unhandled_input:2083")
	if want_close:
		close_site(true)
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _ensure_modal_built() -> void:
	var zzt := Time.get_ticks_usec()
	if _presenter != null and is_instance_valid(_presenter):
		_presenter.bind(_orchestrator, _active_slot_id)
		return
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _ensure_modal_built:2094")
	_presenter = InteractionCardPresenter.new()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _ensure_modal_built:2095")
	_presenter.name = "ModalCardPresenter"
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _ensure_modal_built:2096")
	add_child(_presenter)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _ensure_modal_built:2097")
	_presenter.bind(_orchestrator, _active_slot_id)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _ensure_modal_built:2098")
	_presenter.choice_selected.connect(_on_card_choice)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _ensure_modal_built:2099")
	_presenter.dismissed.connect(func() -> void: close_site(true))


func _on_card_choice(choice_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if not is_modal_open() or not _by_id.has(_active_site_id):
		return
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _on_card_choice:2105")
	perform_site_action(_active_site_id, choice_id, _active_slot_id)


func _on_viewport_resized() -> void:
	var zzt := Time.get_ticks_usec()
	pass   # the card's window lays itself out for the viewport


## Kept for callers; the shared card takes its look from its realm material.
func _apply_modal_theme(_size_override: Vector2 = Vector2.ZERO) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func _build_telemetry_tiles(site_id: String, slot_id: int) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var slot_rec := register_slot(slot_id)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _build_telemetry_tiles:2119")
	match site_id:
		"herbalist_glade":
			var h_st := herbalism_sim.get_slot_state(slot_id)
			var cat_sz := (h_st.get("herbal_catalog", {}) as Dictionary).size()
			return [
				{"k": ScreenWords.w("valley.wilderness_sites.the_beds"), "v": ScreenWords.w("valley.wilderness_sites.a_meadow", {"herbalism_sim": String(herbalism_sim.season).capitalize(), "herbalism_sim2": herbalism_sim.weather_state.replace("_", " ")})},
				{"k": ScreenWords.w("valley.wilderness_sites.herbs_and_poultices"), "v": ScreenWords.w("valley.wilderness_sites.gathered_made", {"herbs_gathered": VoiceWords.count(int(slot_rec["herbs_gathered"]), "herb"), "poultices_brewed": VoiceWords.count(int(slot_rec["poultices_brewed"]), "poultice")})},
				{"k": ScreenWords.w("valley.wilderness_sites.your_herbal"), "v": "%s · %s" % [VoiceWords.count(cat_sz, "kind"), VoiceWords.count(int(slot_rec["botanical_notes_logged"]), "pressing")]},
				{"k": ScreenWords.w("valley.wilderness_sites.your_hand_with_herbs"), "v": _hand_word(int(h_st.get("mastery_bps", 1000)))},
			]

		"standing_stone_shrine":
			var eph := astronomy_sim.get_current_ephemeris()
			var a_st := astronomy_sim.get_slot_state(slot_id)
			var wsim := _active_weather_sim()
			var wsnap := wsim.get_snapshot() if wsim != null else {"weather_state": "clear", "ambient_temp_dc": 150}
			var mood_lbl := String(slot_rec.get("last_music_mood", "")).replace("_", " ").capitalize()
			if mood_lbl == "":
				mood_lbl = ScreenWords.w("valley.wilderness_sites.quiet_wilds")
			var c_lit := int(slot_rec["candles_lit"])
			var b_inv := int(slot_rec["blessings_invoked"])
			return [
				{"k": ScreenWords.w("valley.wilderness_sites.the_moon_and_sky"), "v": "%s · %s" % [
					String(eph.get("lunar_phase", "new_moon")).replace("_", " ").capitalize(),
					String(wsnap.get("weather_state", "clear")).replace("_", " "),
				]},
				{"k": ScreenWords.w("valley.wilderness_sites.the_stars"), "v": ScreenWords.w("valley.wilderness_sites.of_8_charted", {"charted_constellatio": int((a_st.get("charted_constellations", []) as Array).size()), "astronomer_rank": String(a_st.get("astronomer_rank", ScreenWords.w("valley.wilderness_sites.apprentice")))})},
				{"k": ScreenWords.w("valley.wilderness_sites.candles_and_blessings"), "v": "%s · %s" % [VoiceWords.count(c_lit, "candle"), VoiceWords.count(b_inv, "blessing")]},
				{"k": ScreenWords.w("valley.wilderness_sites.your_spirits"), "v": "%d of 100 · %s" % [int(slot_rec["morale_points"]), mood_lbl.to_lower()]},
			]

		"wildlife_tracking_blind":
			var bstate := wildlife_sim.get_biome_state("temperate_woodland")
			var trails := wildlife_sim.get_slot_spoor_trails(slot_id)
			return [
				{"k": ScreenWords.w("valley.activity_stations.the_woods"), "v": ScreenWords.w("valley.activity_stations.of_game", {"herbivore_pop": VoiceWords.count(int(bstate.get("herbivore_pop", 0)) / 1000, "head", "head"), "predator_pop": VoiceWords.count(int(bstate.get("predator_pop", 0)) / 1000, "wolf", "wolves")})},
				{"k": ScreenWords.w("valley.activity_stations.tracks"), "v": VoiceWords.count(trails.size(), "trail")},
				{"k": ScreenWords.w("valley.activity_stations.the_road"), "v": ScreenWords.w("valley.activity_stations.in_a_hundred_meet_trouble", {"road_raid_pressure": int((int(bstate.get("road_raid_pressure", 0)) / 1000))})},
			]

		_:
			var cid := int(slot_rec.get("quarry_claim_id", 0))
			var cl := mining_sim.get_claim(cid)
			var m_st := mining_sim.get_slot_state(slot_id)
			var raw_iron := int((m_st.get("raw_ore_stock", {}) as Dictionary).get("hematite_iron", 0))
			var conc_iron := int((m_st.get("stamped_ore_stock", {}) as Dictionary).get("hematite_iron", 0))
			var pur := int(cl.get("purity_bp", 7400))
			return [
				{"k": ScreenWords.w("valley.wilderness_sites.the_vein"), "v": ScreenWords.w("valley.wilderness_sites.iron_left", {"richness_word": _richness_word(pur).capitalize(), "reserve_tons": VoiceWords.count(int(cl.get("reserve_tons", 0)), "ton")})},
				{"k": ScreenWords.w("valley.wilderness_sites.your_ore"), "v": ScreenWords.w("valley.wilderness_sites.raw_washed", {"count": VoiceWords.count(raw_iron, "ton"), "count2": VoiceWords.count(conc_iron, "ton"), "assays_completed": VoiceWords.count(int(slot_rec["assays_completed"]), "trial")})},
				{"k": ScreenWords.w("valley.wilderness_sites.the_face"), "v": ScreenWords.w("valley.wilderness_sites.holds_firm") if int(cl.get("stability_bp", 8600)) >= 6000 else ScreenWords.w("valley.wilderness_sites.is_getting_loose")},
				{"k": ScreenWords.w("valley.wilderness_sites.hauls_and_pay"), "v": ScreenWords.w("valley.wilderness_sites.your_purse", {"ore_loaded_loads": VoiceWords.count(int(slot_rec["ore_loaded_loads"]), "load"), "salvage_coin_cp": VoiceWords.money(int(slot_rec["salvage_coin_cp"])), "coin_cp": VoiceWords.money(_purse_now(slot_id, int(slot_rec["coin_cp"])))})},
			]


func _refresh_modal() -> void:
	var zzt := Time.get_ticks_usec()
	if not _modal_open or not _by_id.has(_active_site_id):
		return
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _refresh_modal:2177")
	_ensure_modal_built()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _refresh_modal:2178")
	var spec: Dictionary = _by_id[_active_site_id] as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _refresh_modal:2179")
	var slot_rec := register_slot(_active_slot_id)

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _refresh_modal:2181")
	var facts: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _refresh_modal:2182")
	for td: Dictionary in _build_telemetry_tiles(_active_site_id, _active_slot_id):
		facts.append({"k": _card_words(String(td["k"])), "v": _card_value(String(td["v"]))})

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _refresh_modal:2185")
	var choices: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _refresh_modal:2186")
	for ad_v: Variant in (spec.get("actions", []) as Array):
		var ad: Dictionary = ad_v as Dictionary
		var no := _action_refusal(_active_slot_id, slot_rec, String(ad.get("id", "")))
		choices.append({"id": String(ad.get("id", "")), "text": _choice_words(String(ad.get("label", ""))), "hint": String(no.get("text", ad.get("hint", ""))), "enabled": no.is_empty()})

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _refresh_modal:2191")
	var notice: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _refresh_modal:2192")
	var last_badge := String((slot_rec["last_badge_by_site"] as Dictionary).get(_active_site_id, ""))
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _refresh_modal:2193")
	if last_badge != "":
		notice = {"title": _card_words(last_badge), "text": String((slot_rec["last_summary_by_site"] as Dictionary).get(_active_site_id, ""))}

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _refresh_modal:2196")
	var place := _session.settlement_name() if _session != null else ""
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _refresh_modal:2197")
	_presenter.present({
		"title": String(spec["title"]),
		"subtitle": (ScreenWords.w("valley.wilderness_sites.the_wilds", {"place": place})) if place != "" else String(spec["sim_label"]),
		"body": String(spec["motto"]),
		"facts": facts,
		"notice": notice,
		"choices": choices,
		"show_hints": true,
		"realm_material": "forge_iron",
		"text_scale": _text_scale,
	})
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _refresh_modal:2208")
	_modal_layer = _presenter.card()


## "1. Execute Perfect Parry & Counter" -> "Execute Perfect Parry & Counter": the card has no number keys.
static func _choice_words(text: String) -> String:
	var zzt := Time.get_ticks_usec()
	var re := RegEx.create_from_string("^\\s*\\d+[.)]\\s*")
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _choice_words:2214")
	return re.sub(text, "")


## A value as a player reads it: glyph tokens ("[triangle_up]") and a leading empty bracket dropped.
static func _card_value(text: String) -> String:
	var zzt := Time.get_ticks_usec()
	var re := RegEx.create_from_string("\\s*\\[[a-z0-9_]+\\]")
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _card_value:2220")
	var t := re.sub(text, "", true).strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _card_value:2221")
	return t.replace(ScreenWords.w("valley.activity_stations.stam"), ScreenWords.w("valley.activity_stations.stamina"))


## "PERFECT PARRIES / RIPOSTES" -> "Perfect parries / ripostes": the card sets its labels in small capitals itself.
static func _card_words(text: String) -> String:
	var zzt := Time.get_ticks_usec()
	var t := text.strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _card_words:2227")
	if t == "" or t != t.to_upper():
		return t
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _card_words:2229")
	t = t.to_lower()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _card_words:2230")
	return t.left(1).to_upper() + t.substr(1)


# ==============================================================================
# Lossless JSON-Safe $i64 Persistence (ZERO var_to_bytes / store_var)
# ==============================================================================

static func _decode_state_tree(v: Variant) -> Variant:
	var zzt := Time.get_ticks_usec()
	if v == null or v is bool or v is String or v is int:
		return v
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _decode_state_tree:2240")
	if v is StringName:
		return String(v)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _decode_state_tree:2242")
	if v is float:
		var fv := float(v)
		if is_finite(fv) and fv == floor(fv) and absf(fv) <= float(RealmRng.MAX_JSON_SAFE_INT):
			return int(fv)
		return fv
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _decode_state_tree:2247")
	if v is Array:
		var out_a: Array = []
		for item: Variant in (v as Array):
			out_a.append(_decode_state_tree(item))
		return out_a
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _decode_state_tree:2252")
	if v is Dictionary:
		var d: Dictionary = v as Dictionary
		if d.size() == 1 and d.has(RealmRng.I64_TAG) and d[RealmRng.I64_TAG] is String:
			var parsed := RealmRng.from_hex64(String(d[RealmRng.I64_TAG]), true)
			if bool(parsed.get("ok", false)):
				return int(parsed["value"])
		var out_d: Dictionary = {}
		for k: Variant in d.keys():
			out_d[String(k)] = _decode_state_tree(d[k])
		return out_d
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _decode_state_tree:2262")
	return v


func export_state_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_ensure_simulators()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd export_state_dict:2267")
	var slots_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd export_state_dict:2268")
	var sids: Array[int] = []
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd export_state_dict:2269")
	for k: Variant in _slot_states.keys():
		sids.append(int(k))
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd export_state_dict:2271")
	sids.sort()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd export_state_dict:2272")
	for sid: int in sids:
		var sr := (_slot_states[sid] as Dictionary).duplicate(true)
		slots_out[str(sid)] = sr

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd export_state_dict:2276")
	var raw_state := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"state_tag_i64": WILDERNESS_STATE_TAG | _total_actions,
		"total_actions": _total_actions,
		"chronicle_synced": _chronicle_synced,
		"slots": slots_out,
		"sub_sims": {
			"herbalism": herbalism_sim.export_state_dict(true),
			"astronomy": astronomy_sim.export_state_dict(true),
			"wildlife": RealmRng.plain(wildlife_sim.export_state_dict()),
			"mining": mining_sim.export_state_dict(),
		},
	}
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd export_state_dict:2291")
	var encoded: Variant = RealmRng.encode_json_safe(raw_state, true)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd export_state_dict:2292")
	if encoded is Dictionary:
		return encoded as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd export_state_dict:2294")
	return {}


func import_state_dict(state: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if not (state is Dictionary) or state.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd import_state_dict:2300")
	var decoded_v: Variant = _decode_state_tree(state)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd import_state_dict:2301")
	if not (decoded_v is Dictionary):
		return false
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd import_state_dict:2303")
	var root_d: Dictionary = decoded_v as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd import_state_dict:2304")
	if String(root_d.get("format", "")) != SCHEMA_FORMAT:
		return false
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd import_state_dict:2306")
	if int(root_d.get("schema_version", -1)) != SCHEMA_VERSION:
		return false

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd import_state_dict:2309")
	_ensure_simulators()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd import_state_dict:2310")
	var subs: Variant = root_d.get("sub_sims", {})
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd import_state_dict:2311")
	if not (subs is Dictionary):
		return false
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd import_state_dict:2313")
	var smap: Dictionary = subs as Dictionary

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd import_state_dict:2315")
	if smap.get("herbalism") is Dictionary:
		var rh := herbalism_sim.import_state_dict(smap["herbalism"], true)
		if not bool(rh.get("ok", false)):
			return false
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd import_state_dict:2319")
	if smap.get("astronomy") is Dictionary:
		var ra := astronomy_sim.import_state_dict(smap["astronomy"], true)
		if not bool(ra.get("ok", false)):
			return false
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd import_state_dict:2323")
	if smap.get("wildlife") is Dictionary:
		var wild_enc: Variant = RealmRng.encode_json_safe(smap["wildlife"], true)
		if wild_enc is Dictionary:
			wildlife_sim.import_state_dict(wild_enc as Dictionary)
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd import_state_dict:2327")
	if smap.get("mining") is Dictionary:
		var rm := mining_sim.import_state_dict(smap["mining"])
		if not bool(rm.get("ok", false)):
			return false

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd import_state_dict:2332")
	world_seed = int(root_d.get("world_seed", world_seed))
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd import_state_dict:2333")
	_total_actions = int(root_d.get("total_actions", 0))
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd import_state_dict:2334")
	_chronicle_synced = bool(root_d.get("chronicle_synced", false))

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd import_state_dict:2336")
	_slot_states.clear()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd import_state_dict:2337")
	var slots_in: Variant = root_d.get("slots", {})
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd import_state_dict:2338")
	if slots_in is Dictionary:
		for ks: Variant in (slots_in as Dictionary).keys():
			var kstr := String(ks).strip_edges()
			if not kstr.is_valid_int():
				continue
			var sid := kstr.to_int()
			var sv: Variant = (slots_in as Dictionary)[ks]
			if not (sv is Dictionary):
				continue
			var sr := (sv as Dictionary).duplicate(true)
			sr["slot_id"] = sid
			for ik: String in [
				"person_id", "moonwort_patch_id", "comfrey_patch_id", "thyme_patch_id",
				"quarry_claim_id", "herbs_gathered", "poultices_brewed", "botanical_notes_logged",
				"botanical_cursor", "alignments_read", "sky_read_day", "candles_lit", "blessings_invoked",
				"omen_cursor", "morale_points", "warmth_bonus", "spoor_inspected",
				"spoor_cursor", "scent_checks", "scent_cursor", "last_scent_mm",
				"census_submissions", "ore_chipped_tons", "assays_completed",
				"last_assay_purity_bp", "ore_loaded_loads", "ore_load_day", "salvage_coin_cp", "coin_cp",
			]:
				sr[ik] = int(sr.get(ik, 0))
			if sr.get("action_counts") is Dictionary:
				var ac: Dictionary = sr["action_counts"] as Dictionary
				for ak: Variant in ac.keys():
					ac[String(ak)] = int(ac[ak])
			_slot_states[sid] = sr

	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd import_state_dict:2365")
	if _modal_open:
		_refresh_modal()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd import_state_dict:2367")
	return true


func state_digest() -> String:
	var zzt := Time.get_ticks_usec()
	_ensure_simulators()
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd state_digest:2372")
	return RealmRng.hash_variant({
		"state": export_state_dict(),
		"sub_digests": {
			"herbalism": herbalism_sim.state_hash(),
			"astronomy": astronomy_sim.state_hash(),
			"wildlife": wildlife_sim.state_digest(),
			"mining": mining_sim.state_hash(),
		},
	})


# ------------------------------------------------------------------ words (docs/cloud/x/VOICE.md)

## A poultice's strength (percent) in words.
static func _strength_word(pct: int) -> String:
	var zzt := Time.get_ticks_usec()
	return "strong" if pct >= 80 else ("good" if pct >= 60 else "weak")


## An ore vein's richness (basis points of purity) in words.
static func _richness_word(bp: int) -> String:
	var zzt := Time.get_ticks_usec()
	return "rich" if bp >= 8000 else ("fair" if bp >= 6000 else "poor")


## A hand's skill (basis points of mastery) in words.
static func _hand_word(bp: int) -> String:
	var zzt := Time.get_ticks_usec()
	if bp >= 7500:
		return "a master's"
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _hand_word:2399")
	if bp >= 4000:
		return "practised"
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _hand_word:2401")
	if bp >= 2000:
		return "growing"
	zzt = LoadTrace.zz(zzt, "valley_wilderness_sites.gd _hand_word:2403")
	return ScreenWords.w("valley.wilderness_sites.new_to_it")
