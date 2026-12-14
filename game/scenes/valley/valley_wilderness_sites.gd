class_name ValleyWildernessSites
extends Node3D
## Playable Living Valley Wilderness Exploration Sites (Wave 9C).
##
## Mounts 4 distinct, grounded 3D wilderness landmarks on the countryside meadows & woodland
## slopes outside Belongard square (flush on real terrain height abs(y - terrain_h) <= 0.15 m,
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

const _SkinLib = preload("res://ui/ui_skin.gd")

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
		"title": "Moonwort Herbalist Glade",
		"short_label": "Herbalist Glade",
		"sim_label": "Field Apothecary · Wild Herbs & Salves",
		"voxel": Vector3i(380, 37, 64),
		"accent_hex": "#6dc986",
		"trim_hex": "#2e5c42",
		"motto": "Flowering moonwort, comfrey & wild thyme beds, timber drying rack, and mortar stone along the North Meadow.",
		"actions": [
			{
				"id": "gather_herbs",
				"label": "1. Gather Moonwort & Comfrey",
				"hint": "Harvest flowering stems from the glade beds while sparing the roots",
				"cue": "step_grass",
			},
			{
				"id": "brew_poultice",
				"label": "2. Brew Field Poultice",
				"hint": "Steep and grind dried feverfew and moonwort into a soothing salve",
				"cue": "mug_set",
			},
			{
				"id": "log_botanical_note",
				"label": "3. Log Botanical Survey Note",
				"hint": "Press a fresh cutting into your Illustrated Herbal to deepen your craft",
				"cue": "page_turn",
			},
		],
	},
	{
		"id": "standing_stone_shrine",
		"title": "Elder Moss Standing-Stone Wayshrine",
		"short_label": "Moss Wayshrine",
		"sim_label": "Ancient Wayshrine · Stars, Sky & Hearthlight",
		"voxel": Vector3i(580, 37, 64),
		"accent_hex": "#7ac7d6",
		"trim_hex": "#35535e",
		"motto": "Carved basalt monolith circle etched with moss-veined star runes, stone bench & amber offering candles.",
		"actions": [
			{
				"id": "read_celestial_alignment",
				"label": "1. Read Celestial Alignment",
				"hint": "Study the moon's phase, rising stars & sky omens above the stones",
				"cue": "ui_notice_chime",
			},
			{
				"id": "light_offering_candle",
				"label": "2. Light Wayfarer's Offering Candle",
				"hint": "Kindle an amber candle in the shrine's lee for quiet shelter and warmth",
				"cue": "matter_ignite",
			},
			{
				"id": "invoke_roadfarer_blessing",
				"label": "3. Invoke Roadfarer's Blessing",
				"hint": "Speak the old travellers' prayer for steadied spirits on the long road",
				"cue": "spell_sanctity_cast",
			},
		],
	},
	{
		"id": "wildlife_tracking_blind",
		"title": "Stag-Hollow Spoor & Hunter's Blind",
		"short_label": "Hunter's Blind",
		"sim_label": "Woodland Blind · Tracks, Wind & Game",
		"voxel": Vector3i(44, 37, 356),
		"accent_hex": "#d9a54a",
		"trim_hex": "#5a4224",
		"motto": "Woven pine-bough blind, cloven hoofprint & antler spoor markers, and wind-pennant on the West Woodland Verge.",
		"actions": [
			{
				"id": "inspect_spoor",
				"label": "1. Inspect Fresh Stag & Wolf Spoor",
				"hint": "Read fresh hoofprints and claw-scored bark along the hollow",
				"cue": "step_grass",
			},
			{
				"id": "check_wind_scent",
				"label": "2. Check Wind-Scent Bearing",
				"hint": "Test the breeze to gauge upwind and downwind scent carry",
				"cue": "spell_air_cast",
			},
			{
				"id": "submit_wildlife_census",
				"label": "3. Submit Valley Wildlife Census",
				"hint": "Tally local deer herds, wolf packs & raid threat for the valley wardens",
				"cue": "page_turn",
			},
		],
	},
	{
		"id": "quarry_outcrop",
		"title": "Old Quarry Ore Outcrop & Prospector's Cairn",
		"short_label": "Quarry Outcrop",
		"sim_label": "Prospector's Cairn · Iron Seam & Assay",
		"voxel": Vector3i(388, 37, 714),
		"accent_hex": "#cf7e4b",
		"trim_hex": "#4a3833",
		"motto": "Stepped basalt & hematite iron-vein outcrop, propped iron pickaxe, ore barrow & prospector's cairn lantern.",
		"actions": [
			{
				"id": "chip_ore_seam",
				"label": "1. Chip Iron-Vein Ore Seam",
				"hint": "Work the shallow hematite vein with the prospector's pick",
				"cue": "clang_metal",
			},
			{
				"id": "assay_mineral_purity",
				"label": "2. Assay Mineral Purity",
				"hint": "Wash and weigh ore concentrate to test the seam's true yield",
				"cue": "step_stone_1",
			},
			{
				"id": "load_salvaged_ore",
				"label": "3. Load Salvaged Ore into Pack",
				"hint": "Pack iron ore for haulage and settle the quarryman's coin tally",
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
var _modal_layer: CanvasLayer = null
var _modal_panel: PanelContainer = null
var _modal_eyebrow: Label = null
var _modal_title: Label = null
var _modal_subtitle: Label = null
var _modal_motto: Label = null
var _modal_close_btn: Button = null
var _tab_buttons: Dictionary = {} # site_id -> Button
var _telemetry_grid: GridContainer = null
var _telemetry_labels: Array[Dictionary] = []
var _action_rows: Array[VBoxContainer] = []
var _action_buttons: Array[Button] = []
var _action_hints: Array[Label] = []
var _feed_panel: PanelContainer = null
var _feed_badge_lbl: Label = null
var _feed_detail_lbl: Label = null
var _feed_audio_lbl: Label = null
var _footer_lbl: Label = null

var _active_site_id: String = ""
var _active_slot_id: int = 0
var _modal_open: bool = false
var _modal_skin_id: String = "hearthfolk"
var _text_scale: float = 1.0
var _vp_connected: bool = false
var _torn_down: bool = false


func _init(p_seed: int = 4242) -> void:
	world_seed = p_seed
	_ensure_simulators()


func _ready() -> void:
	name = "ValleyWildernessSites"
	_ensure_simulators()
	_ensure_modal_built()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.connect(_on_viewport_resized)
		_vp_connected = true


func _exit_tree() -> void:
	prepare_for_teardown()


# ==============================================================================
# Lifecycle, Bindings & Zero-Orphan Teardown
# ==============================================================================

func _ensure_simulators() -> void:
	if weather_sim == null:
		weather_sim = WeatherClimateSim.new(world_seed + 907, "temperate_meadow", 720, true)
	if herbalism_sim == null:
		herbalism_sim = HerbalismSim.new(world_seed + 911, 720, true)
		herbalism_sim.sync_weather_from_sim(weather_sim)
	if astronomy_sim == null:
		astronomy_sim = AstronomyOmensSim.new(world_seed + 919, 1440, "clear")
	if wildlife_sim == null:
		wildlife_sim = WildlifeEcologySim.new(world_seed + 929)
	if mining_sim == null:
		mining_sim = MiningFoundrySim.new(world_seed + 937, 1440, 50)
		_seed_fallback_mining_settlements()


func _seed_fallback_mining_settlements() -> void:
	if mining_sim == null or not mining_sim.settlements.is_empty():
		return
	mining_sim.settlements = [
		{
			"settlement_index": 0,
			"chronicle_settlement_id": 1001,
			"name": "Draidor Quarry",
			"population": 240,
			"immigrant_miners": 0,
			"chronicle_realm_id": 1,
			"realm_name": "Belongard March",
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
			"name": "Redmere Hills",
			"population": 195,
			"immigrant_miners": 0,
			"chronicle_realm_id": 1,
			"realm_name": "Belongard March",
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
			"name": "Hollowbone Fen",
			"population": 150,
			"immigrant_miners": 0,
			"chronicle_realm_id": 1,
			"realm_name": "Belongard March",
			"culture_id": "hearthfolk",
			"geology_terrain": "bog",
			"biome_id": "fen",
			"royalty_bp": 900,
			"metal_index_bp": 9800,
			"silver_rush_count": 0,
		},
	]


func _active_weather_sim() -> WeatherClimateSim:
	if _session != null and _session.weather_sim != null:
		return _session.weather_sim
	_ensure_simulators()
	return weather_sim


func _active_ledger() -> ItemLedger:
	if _item_ledger != null:
		return _item_ledger
	if _local_ledger == null:
		_local_ledger = ItemLedger.new(null, world_seed + 941)
	return _local_ledger


## Binds live LivingValley services cleanly (zero singletons; strictly slot-aware).
func bind_context(ctx: Dictionary) -> void:
	_torn_down = false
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
	_ensure_simulators()

	if ctx.has("local_slot"):
		default_slot = clampi(int(ctx["local_slot"]), 0, MAX_SLOT_ID)
	if ctx.get("world") is ValleyWorld:
		_world = ctx["world"] as ValleyWorld
	if ctx.get("session") is ValleySession:
		_session = ctx["session"] as ValleySession
	if ctx.get("item_ledger") is ItemLedger:
		_item_ledger = ctx["item_ledger"] as ItemLedger
	elif _session != null and _session.m9_world != null and _session.m9_world.item_ledger != null:
		_item_ledger = _session.m9_world.item_ledger
	if ctx.get("sound_bank") is SoundBank:
		_sound_bank = ctx["sound_bank"] as SoundBank
	if ctx.get("audio_bridge") is WorldAudioBridge:
		_audio_bridge = ctx["audio_bridge"] as WorldAudioBridge
	if ctx.get("caption_strip") is CaptionStrip:
		_caption_strip = ctx["caption_strip"] as CaptionStrip
	if ctx.get("hud_orchestrator") is WorldHudOrchestrator:
		_orchestrator = ctx["hud_orchestrator"] as WorldHudOrchestrator
	if ctx.has("skin_id"):
		var sk := String(ctx["skin_id"]).strip_edges().to_lower()
		if sk != "":
			_modal_skin_id = sk

	if not _chronicle_synced and _session != null and _session.chronicle != null:
		_sync_simulators_from_session()
		_chronicle_synced = true

	register_slot(default_slot)


func _sync_simulators_from_session() -> void:
	if _session == null:
		return
	var wsim := _active_weather_sim()
	if wsim != null:
		herbalism_sim.sync_weather_from_sim(wsim)
	if _session.chronicle != null:
		var cur_tick := 1440
		if _session.chronicle.has_method(&"get_tick"):
			cur_tick = maxi(1440, int(_session.chronicle.call(&"get_tick")))
		var w_state := String(wsim.weather_state) if wsim != null else "clear"
		astronomy_sim.set_time(cur_tick, w_state)
		var m_res := mining_sim.bind_chronicle(_session.chronicle, DataRoot.dir())
		if not bool(m_res.get("ok", false)) or mining_sim.settlements.is_empty():
			_seed_fallback_mining_settlements()
	if _session.notice_feed != null:
		# Note: we dispatch slot-scoped NoticeFeed entries ourselves with deterministic timestamps
		# so simulators never cause cross-slot notice bleed.
		pass


func _clear_visual_nodes() -> void:
	for k: Variant in _visual_nodes.keys():
		var n: Variant = _visual_nodes[k]
		if n is Node3D and is_instance_valid(n):
			var n3 := n as Node3D
			if n3.get_parent() != null:
				n3.get_parent().remove_child(n3)
			n3.free()
	_visual_nodes.clear()
	_shrine_candle_light = null
	_sites.clear()
	_by_id.clear()


## Full idempotent teardown leaving 0 leaked orphan nodes and 0 dangling connections.
func prepare_for_teardown() -> void:
	if _torn_down:
		return
	_torn_down = true
	_modal_open = false
	_active_site_id = ""

	if _vp_connected:
		var vp := get_viewport()
		if vp != null and vp.size_changed.is_connected(_on_viewport_resized):
			vp.size_changed.disconnect(_on_viewport_resized)
		_vp_connected = false

	_clear_visual_nodes()

	if _modal_layer != null and is_instance_valid(_modal_layer):
		if _modal_layer.get_parent() != null:
			_modal_layer.get_parent().remove_child(_modal_layer)
		_modal_layer.free()
	_modal_layer = null
	_modal_panel = null
	_modal_eyebrow = null
	_modal_title = null
	_modal_subtitle = null
	_modal_motto = null
	_modal_close_btn = null
	_tab_buttons.clear()
	_telemetry_grid = null
	_telemetry_labels.clear()
	_action_rows.clear()
	_action_buttons.clear()
	_action_hints.clear()
	_feed_panel = null
	_feed_badge_lbl = null
	_feed_detail_lbl = null
	_feed_audio_lbl = null
	_footer_lbl = null

	for ch in get_children():
		remove_child(ch)
		ch.free()

	_world = null
	_session = null
	_item_ledger = null
	_sound_bank = null
	_audio_bridge = null
	_caption_strip = null
	_orchestrator = null


func clear_sites() -> void:
	prepare_for_teardown()


# ==============================================================================
# Terrain Height Grounding & 3D Wilderness Landmark Construction
# ==============================================================================

## Queries exact grounded world terrain height at (world_x, world_z) via ValleyWorld's height table.
static func sample_terrain_y(world: ValleyWorld, world_x: float, world_z: float) -> float:
	if world == null:
		return 0.0
	var vp := world.vox(Vector3(world_x, 0.0, world_z))
	var gx := clampi(floori(vp.x), 0, ValleyWorld.NX - 1)
	var gz := clampi(floori(vp.z), 0, ValleyWorld.NZ - 1)
	var gy: int = ValleyWorld.GROUND_Y
	if not world.ground.is_empty():
		var sample_y := int(world.ground[gz * ValleyWorld.NX + gx])
		if sample_y > 0 and sample_y < ValleyWorld.NY - 4:
			gy = sample_y
	return world.world_pos(Vector3(vp.x, float(gy + 1), vp.z)).y


static func _grounded_world_pos_for_voxel(world: ValleyWorld, vox: Vector3i) -> Dictionary:
	var gy: int = ValleyWorld.GROUND_Y
	if world != null and not world.ground.is_empty():
		var gx := clampi(vox.x, 0, ValleyWorld.NX - 1)
		var gz := clampi(vox.z, 0, ValleyWorld.NZ - 1)
		var sample_y := int(world.ground[gz * ValleyWorld.NX + gx])
		if sample_y > 0 and sample_y < ValleyWorld.NY - 4:
			gy = sample_y
	var grounded_vox := Vector3i(vox.x, gy + 1, vox.z)
	var wpos := world.world_pos(Vector3(float(grounded_vox.x) + 0.5, float(grounded_vox.y), float(grounded_vox.z) + 0.5)) if world != null else Vector3.ZERO
	return {
		"voxel": grounded_vox,
		"world_pos": wpos,
		"ground_y_vox": gy,
	}


## Grounds and mounts all 4 Belongard Valley countryside wilderness exploration landmarks on `world`.
func build_sites(world: ValleyWorld, build_visuals: bool = true) -> Array[Dictionary]:
	_torn_down = false
	_clear_visual_nodes()
	_ensure_simulators()
	_world = world
	if world == null:
		return []

	for spec: Dictionary in SITE_SPECS:
		var site_id := String(spec["id"])
		var vox: Vector3i = spec["voxel"] as Vector3i
		var g_info := _grounded_world_pos_for_voxel(world, vox)
		var grounded_vox: Vector3i = g_info["voxel"] as Vector3i
		var wpos: Vector3 = g_info["world_pos"] as Vector3
		var gy := int(g_info["ground_y_vox"])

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
			"grounded": wpos.is_finite() and gy >= ValleyWorld.GROUND_Y - 2,
		}
		_sites.append(rec)
		_by_id[site_id] = rec

		if build_visuals:
			var node_root := _build_site_mesh(rec)
			add_child(node_root)
			_visual_nodes[site_id] = node_root

	return list_sites()


static func _make_mat(col: Color, rough: float = 0.88, metal: float = 0.0, emit_energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit_energy
	return m


static func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = sz
	mi.mesh = bx
	mi.material_override = mat
	mi.position = pos
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, radial_segs: int = 12, top_radius: float = -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius if top_radius < 0.0 else top_radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = radial_segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func _build_site_mesh(rec: Dictionary) -> Node3D:
	var site_id := String(rec["id"])
	var root_n := Node3D.new()
	root_n.name = "WildernessSite_%s" % site_id
	root_n.position = rec["world_pos"] as Vector3

	var mat_oak := _make_mat(Color(0.43, 0.29, 0.17), 0.88)
	var mat_dark_oak := _make_mat(Color(0.26, 0.17, 0.10), 0.90)
	var mat_weathered_wood := _make_mat(Color(0.48, 0.42, 0.34), 0.92)
	var mat_stone := _make_mat(Color(0.53, 0.51, 0.47), 0.93)
	var mat_basalt := _make_mat(Color(0.24, 0.25, 0.28), 0.91)
	var mat_moss := _make_mat(Color(0.24, 0.45, 0.22), 0.94)
	var mat_pine := _make_mat(Color(0.18, 0.36, 0.18), 0.92)
	var mat_loam := _make_mat(Color(0.25, 0.18, 0.12), 0.96)
	var mat_iron := _make_mat(Color(0.25, 0.27, 0.32), 0.42, 0.74)
	var mat_steel := _make_mat(Color(0.66, 0.71, 0.78), 0.30, 0.86)
	var mat_brass := _make_mat(Color(0.84, 0.65, 0.26), 0.32, 0.78)
	var mat_leather := _make_mat(Color(0.35, 0.21, 0.12), 0.85)
	var mat_canvas := _make_mat(Color(0.90, 0.85, 0.74), 0.90)
	var mat_candle_wax := _make_mat(Color(0.92, 0.86, 0.70), 0.78)
	var mat_flame := _make_mat(Color(1.0, 0.80, 0.34), 0.18, 0.0, 2.75)

	match site_id:
		"herbalist_glade":
			_build_herbalist_glade_meshes(root_n, mat_oak, mat_dark_oak, mat_weathered_wood, mat_stone, mat_moss, mat_loam, mat_leather, mat_canvas, mat_brass, mat_flame)
		"standing_stone_shrine":
			_build_standing_stone_shrine_meshes(root_n, mat_basalt, mat_stone, mat_moss, mat_brass, mat_candle_wax, mat_flame)
		"wildlife_tracking_blind":
			_build_wildlife_blind_meshes(root_n, mat_oak, mat_dark_oak, mat_pine, mat_moss, mat_loam, mat_leather, mat_canvas, mat_stone)
		_:
			_build_quarry_outcrop_meshes(root_n, mat_basalt, mat_stone, mat_oak, mat_dark_oak, mat_iron, mat_steel, mat_brass, mat_flame)

	if DisplayServer.get_name() != "headless":
		var lbl := Label3D.new()
		lbl.name = "ProximityBillboard"
		var prompt_txt := "[E] Explore Landmark"
		if site_id == "herbalist_glade":
			prompt_txt = "[E] Forage & Brew"
		elif site_id == "standing_stone_shrine":
			prompt_txt = "[E] Commune & Bless"
		elif site_id == "wildlife_tracking_blind":
			prompt_txt = "[E] Track & Survey"
		elif site_id == "quarry_outcrop":
			prompt_txt = "[E] Prospect & Chip"
		lbl.text = "%s\n%s" % [String(rec["title"]), prompt_txt]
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

	return root_n


## Keeps all 3D wilderness billboards hidden by default; only reveals one within <= 3.0m when faced.
func update_proximity_labels(player_pos: Vector3, player_forward: Vector3 = Vector3.ZERO, max_dist_m: float = 3.0) -> void:
	var has_fwd := player_forward.length_squared() > 0.001
	var fwd_xz := Vector2(player_forward.x, player_forward.z).normalized() if has_fwd else Vector2.ZERO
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
	var out: Array[Dictionary] = []
	for s: Dictionary in _sites:
		out.append(s.duplicate(true))
	return out


func site_count() -> int:
	return _sites.size()


func get_site(site_id: String) -> Dictionary:
	var key := site_id.strip_edges().to_lower()
	if not _by_id.has(key):
		return {}
	return (_by_id[key] as Dictionary).duplicate(true)


func get_site_positions() -> Dictionary:
	var out: Dictionary = {}
	for sid: String in SITE_ORDER:
		if _by_id.has(sid):
			out[sid] = (_by_id[sid] as Dictionary)["world_pos"] as Vector3
	return out


func get_site_node(site_id: String) -> Node3D:
	var key := site_id.strip_edges().to_lower()
	var n: Variant = _visual_nodes.get(key, null)
	if n is Node3D and is_instance_valid(n):
		return n as Node3D
	return null


func find_nearest_site(world_pos: Vector3, max_dist_m: float = INTERACT_RADIUS_M) -> Dictionary:
	if not world_pos.is_finite():
		return {}
	var best: Dictionary = {}
	var best_d := max_dist_m
	for s: Dictionary in _sites:
		var wp: Vector3 = s["world_pos"] as Vector3
		var d := Vector2(world_pos.x - wp.x, world_pos.z - wp.z).length()
		if d <= best_d:
			best_d = d
			best = s.duplicate(true)
			best["distance_m"] = d
	return best


func get_last_action_receipt() -> Dictionary:
	return _last_action_receipt.duplicate(true)


func get_last_music_transition() -> Dictionary:
	return _last_music_transition.duplicate(true)


# ==============================================================================
# Per-Slot Initialization & Strict Multi-Player Isolation
# ==============================================================================

func register_slot(slot_id: int, opts: Dictionary = {}) -> Dictionary:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	_ensure_simulators()
	if _slot_states.has(sid):
		return (_slot_states[sid] as Dictionary)

	var was_muted := AudioServer.is_bus_mute(0)
	var person_id := int(opts.get("person_id", 3001 + sid))
	if _session != null and _session.game_session != null and _session.game_session.slots != null:
		if _session.game_session.slots.is_active(sid):
			person_id = int(_session.game_session.slots.person_of(sid))
	var display_name := String(opts.get("display_name", "Wayfarer")).strip_edges()
	if display_name == "":
		display_name = "Wayfarer"
	var cult := String(opts.get("culture_id", _modal_skin_id)).strip_edges().to_lower()
	if cult == "":
		cult = "hearthfolk"

	# 1. HerbalismSim: join slot & spawn dedicated per-slot glade beds so harvests never collide across slots!
	if not herbalism_sim.is_slot_active(sid):
		herbalism_sim.join_slot(sid, person_id, display_name)
	var active_sid := _session.active_settlement_id if _session != null else 1001
	var p_sun := herbalism_sim.spawn_patch("sunbloom", "temperate_meadow", 380 + sid * 4, 64, active_sid)
	var p_fev := herbalism_sim.spawn_patch("feverfew", "temperate_meadow", 382 + sid * 4, 64, active_sid)
	var p_yar := herbalism_sim.spawn_patch("evergreen_yarrow", "temperate_meadow", 384 + sid * 4, 64, active_sid)

	# 2. AstronomyOmensSim: register scholar slot independently
	if not astronomy_sim.has_slot(sid):
		astronomy_sim.register_slot(sid, display_name, cult)

	# 3. WildlifeEcologySim: register hunter/tracker slot with G-33 colour-blind shape cues enabled!
	wildlife_sim.register_hunter_slot(sid, person_id, {"gore_level": "low", "colour_blind_cues": "shapes"})

	# 4. MiningFoundrySim: join slot & stake dedicated shallow-drift hematite iron outcrop claim
	if mining_sim.settlements.is_empty():
		_seed_fallback_mining_settlements()
	if not mining_sim.is_slot_active(sid):
		mining_sim.join_slot(sid, person_id, display_name, 1400, cult)
	var claim_id := 0
	var stk := mining_sim.prospect_and_stake(sid, 0, "shallow_drift", "hematite_iron", "Belongard Quarry Bench")
	if bool(stk.get("ok", false)):
		claim_id = int(stk["claim_id"])
		# Shore surface quarry bench safely with oak props + pump + safety lantern
		mining_sim.shore_and_equip(sid, claim_id, 6, true, true, false)

	# 5. Bound or local ItemLedger: ensure slot is active without disturbing existing state
	var ledger := _active_ledger()
	if ledger != null and not ledger.is_slot_active(sid):
		var sname := _session.settlement_name() if _session != null else "Draidor"
		ledger.join_player(sid, person_id, display_name, sname, cult, 360)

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
	_slot_states[sid] = slot_rec
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)
	return slot_rec


func ensure_slot_initialized(slot_id: int) -> Dictionary:
	return register_slot(slot_id)


func has_slot(slot_id: int) -> bool:
	return _slot_states.has(clampi(slot_id, 0, MAX_SLOT_ID))


func get_slot_summary(slot_id: int) -> Dictionary:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	if not _slot_states.has(sid):
		return {}
	return (_slot_states[sid] as Dictionary).duplicate(true)


# ==============================================================================
# Live Interactive Wilderness Actions
# ==============================================================================

func perform_site_action(site_id: String, action_id: String, slot_id: int = -1, opts: Dictionary = {}) -> Dictionary:
	var sid := default_slot if slot_id < 0 else clampi(slot_id, 0, MAX_SLOT_ID)
	var clean_site := site_id.strip_edges().to_lower()
	var clean_act := action_id.strip_edges().to_lower()
	if not _by_id.has(clean_site):
		return {"ok": false, "error": "unknown_site:" + site_id}

	var was_muted := AudioServer.is_bus_mute(0)
	var slot_rec := register_slot(sid)
	var result: Dictionary = {}

	match clean_site:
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

	if not bool(result.get("ok", false)):
		if was_muted or DisplayServer.get_name() == "headless":
			AudioServer.set_bus_mute(0, true)
		return result

	var primary_cue := String(result.get("audio_cue", "ui_notice_chime"))
	var badge_text := String(result.get("badge", clean_site.to_upper()))
	var detail_text := String(result.get("detail", ""))
	var notice_line := String(result.get("notice_line", "%s — %s" % [badge_text, detail_text]))

	var counts: Dictionary = slot_rec["action_counts"] as Dictionary
	counts[clean_site] = int(counts.get(clean_site, 0)) + 1
	var disc_arr: Array = slot_rec["discoveries"] as Array
	if not (clean_site in disc_arr):
		disc_arr.append(clean_site)
		disc_arr.sort()
	_total_actions += 1
	(slot_rec["last_badge_by_site"] as Dictionary)[clean_site] = badge_text
	(slot_rec["last_summary_by_site"] as Dictionary)[clean_site] = detail_text
	(slot_rec["last_cue_by_site"] as Dictionary)[clean_site] = primary_cue

	var audio_receipt := _dispatch_site_audio(sid, primary_cue, notice_line)
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)

	var notice_receipt := _dispatch_site_notice(sid, clean_site, notice_line)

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
	_last_action_receipt = receipt.duplicate(true)
	site_action_executed.emit(sid, clean_site, clean_act, receipt)

	if _modal_open and _active_site_id == clean_site and _active_slot_id == sid:
		_refresh_modal()

	return receipt


func _ensure_ready_herb_patch(slot_rec: Dictionary, key: String, species_id: String, sid: int) -> int:
	var pid := int(slot_rec.get(key, 0))
	var p := herbalism_sim.get_patch(pid)
	var needs_spawn := p.is_empty() or int(p.get("regrowth_remaining_ticks", 0)) > 0
	if needs_spawn:
		var active_sid := _session.active_settlement_id if _session != null else 1001
		var sp := herbalism_sim.spawn_patch(species_id, "temperate_meadow", 380 + sid * 4 + int(slot_rec["herbs_gathered"]), 64, active_sid)
		if bool(sp.get("ok", false)):
			pid = int(sp["patch_id"])
			slot_rec[key] = pid
	return pid


func _exec_herbalist_action(sid: int, slot_rec: Dictionary, act_id: String, _opts: Dictionary) -> Dictionary:
	var ledger := _active_ledger()
	var wsim := _active_weather_sim()
	if wsim != null:
		herbalism_sim.sync_weather_from_sim(wsim)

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
				species_notes.append("Wild Thyme / Yarrow x%d" % int(ry.get("qty", 0)))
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
				species_notes.append("Moonwort/Sunbloom x%d" % int(r_moon.get("qty", 0)))
				species_notes.append("Comfrey/Feverfew x%d" % int(r_comf.get("qty", 0)))
				forage_receipts.append(r_moon)
				forage_receipts.append(r_comf)

			slot_rec["herbs_gathered"] = int(slot_rec["herbs_gathered"]) + gathered_total
			var h_st := herbalism_sim.get_slot_state(sid)
			var detail := "Root-sparing harvest (%s): %s · Total Gathered %d · Mastery %d%%" % [
				herbalism_sim.season,
				", ".join(species_notes),
				int(slot_rec["herbs_gathered"]),
				int(h_st.get("mastery_bps", 1000)) / 100,
			]
			return {
				"ok": true,
				"audio_cue": "step_grass",
				"badge": "HERBS GATHERED (+%d)" % gathered_total,
				"detail": detail,
				"notice_line": "Moonwort Glade: Harvested %s into your herb satchel." % ", ".join(species_notes),
				"sim_result": {
					"gathered_qty": gathered_total,
					"season": herbalism_sim.season,
					"forages": forage_receipts,
					"herbs_gathered_total": int(slot_rec["herbs_gathered"]),
				},
			}

		"brew_poultice":
			# Ensure slot has at least 1 sunbloom + 1 feverfew (root-sparing glade forage + drying rack prep)
			var h_st := herbalism_sim.get_slot_state(sid)
			var fresh_m: Dictionary = h_st.get("fresh_herbs", {}) as Dictionary
			var dry_m: Dictionary = h_st.get("dried_herbs", {}) as Dictionary
			var have_sun := int((fresh_m.get("sunbloom", {}) as Dictionary).get("qty", 0)) + int((dry_m.get("sunbloom", {}) as Dictionary).get("qty", 0))
			var have_fev := int((fresh_m.get("feverfew", {}) as Dictionary).get("qty", 0)) + int((dry_m.get("feverfew", {}) as Dictionary).get("qty", 0))
			var prev_season := herbalism_sim.season
			if have_sun < 1 or have_fev < 1:
				if herbalism_sim.season == "Winter":
					# Sheltered herbalist coldframe provides live herbs when winter snow blankets open beds
					herbalism_sim.set_climate_state("Spring", herbalism_sim.weather_state, herbalism_sim.precipitation_bps, herbalism_sim.ambient_temp_dc)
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
			var detail := "Brewed %s (%d%% potency · Item #%d) · Total Poultices: %d" % [
				String(b_res.get("display_name", "Field Poultice")),
				pot_pct,
				int(b_res.get("alchemy_item_id", 0)),
				int(slot_rec["poultices_brewed"]),
			]
			return {
				"ok": true,
				"audio_cue": "mug_set",
				"badge": "POULTICE BREWED (%d%%)" % pot_pct,
				"detail": detail,
				"notice_line": "Moonwort Glade: Brewed %s (%d%% potency)." % [
					String(b_res.get("display_name", "Field Poultice")), pot_pct
				],
				"sim_result": b_res,
			}

		"log_botanical_note":
			var cursor := int(slot_rec["botanical_cursor"])
			slot_rec["botanical_cursor"] = cursor + 1
			var sp_id: String = BOTANICAL_SPECIES_CYCLE[cursor % BOTANICAL_SPECIES_CYCLE.size()]
			var note_txt := "Field pressing at Belongard North Meadow Glade — %s dew-bloom documented." % sp_id.replace("_", " ").capitalize()
			var r_rec := herbalism_sim.record_herbal(sid, sp_id, "temperate_meadow", note_txt)
			if not bool(r_rec.get("ok", false)):
				return r_rec
			slot_rec["botanical_notes_logged"] = int(slot_rec["botanical_notes_logged"]) + 1
			var codex_entry := _record_codex_discovery(sid, "livelihoods", cursor)
			var sp_def: Dictionary = HerbalismSim.FLORA_CATALOG[sp_id] as Dictionary
			var detail := "Pressed %s (%s) · Illustrated Herbal: %d species · Mastery %d%%" % [
				String(sp_def["display_name"]),
				String(sp_def["latin_name"]),
				int(r_rec.get("catalog_count", 1)),
				int(r_rec.get("mastery_bps", 1300)) / 100,
			]
			return {
				"ok": true,
				"audio_cue": "page_turn",
				"badge": "HERBAL NOTE #%d" % int(slot_rec["botanical_notes_logged"]),
				"detail": detail,
				"notice_line": "Botanical Survey: Recorded %s (%s) in Illustrated Herbal." % [
					String(sp_def["display_name"]), String(sp_def["latin_name"])
				],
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


func _exec_shrine_action(sid: int, slot_rec: Dictionary, act_id: String, _opts: Dictionary) -> Dictionary:
	var wsim := _active_weather_sim()
	var wsnap := wsim.get_snapshot() if wsim != null else {"weather_state": "clear", "ambient_temp_dc": 150, "season": "Spring", "wind_speed_dkts": 80}
	var w_state := String(wsnap.get("weather_state", "clear"))
	var cur_tick := 1440
	if _session != null and _session.chronicle != null and _session.chronicle.has_method(&"get_tick"):
		cur_tick = maxi(1440, int(_session.chronicle.call(&"get_tick")))
	astronomy_sim.set_time(cur_tick, w_state)

	match act_id:
		"read_celestial_alignment":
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
				charted_name = "All 8 Constellations Charted"

			slot_rec["alignments_read"] = int(slot_rec["alignments_read"]) + 1
			slot_rec["last_lunar_phase"] = String(eph.get("lunar_phase", "new_moon"))
			slot_rec["last_constellation"] = charted_name
			var illum_pct := int(eph.get("lunar_illumination_bps", 0)) / 100
			var pred_d: Dictionary = pred.get("prediction", {}) as Dictionary
			var detail := "Moon: %s (%d%%) · Charted: %s · Sky: %s · 180d Omens: %d Blood / %d Eclipse / %d Comet" % [
				String(slot_rec["last_lunar_phase"]).replace("_", " ").capitalize(),
				illum_pct,
				charted_name,
				w_state.capitalize(),
				int(pred_d.get("blood_moon_count", 0)),
				int(pred_d.get("solar_eclipse_count", 0)),
				int(pred_d.get("comet_count", 0)),
			]
			return {
				"ok": true,
				"audio_cue": "ui_notice_chime",
				"badge": "ALIGNMENT READ · %s" % String(slot_rec["last_lunar_phase"]).to_upper(),
				"detail": detail,
				"notice_line": "Elder Moss Wayshrine: Read %s alignment & charted %s." % [
					String(slot_rec["last_lunar_phase"]).replace("_", " "), charted_name
				],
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
			var detail := "Offering Candle #%d lit (%.1f°C %s · Lee Shelter 45%%) · Warmth +%d · Music: %s" % [
				int(slot_rec["candles_lit"]),
				temp_c,
				w_state,
				int(slot_rec["warmth_bonus"]),
				String(slot_rec["last_music_mood"]),
			]
			return {
				"ok": true,
				"audio_cue": "matter_ignite",
				"badge": "OFFERING CANDLE LIT #%d" % int(slot_rec["candles_lit"]),
				"detail": detail,
				"notice_line": "Elder Moss Wayshrine: Lit Wayfarer's Offering Candle #%d (+8 warmth, calm mood)." % int(slot_rec["candles_lit"]),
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
				"Roadfarer's Blessing invoked at Elder Moss Wayshrine under %s skies." % w_state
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
			var detail := "Roadfarer's Blessing #%d granted · Morale %d/100 · Warmth +%d · Flourish: %s" % [
				int(slot_rec["blessings_invoked"]),
				int(slot_rec["morale_points"]),
				int(slot_rec["warmth_bonus"]),
				String(slot_rec["last_music_mood"]),
			]
			return {
				"ok": true,
				"audio_cue": "spell_sanctity_cast",
				"badge": "ROADFARER'S BLESSING",
				"detail": detail,
				"notice_line": "Elder Moss Wayshrine: Roadfarer's Blessing granted (+12 morale, +15 warmth, musical flourish)!",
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
	var wsim := _active_weather_sim()
	var wsnap := wsim.get_snapshot() if wsim != null else {"season": "Spring", "weather_state": "clear", "wind_azimuth_deg": 240, "wind_speed_dkts": 80}
	var w_az := posmod(int(wsnap.get("wind_azimuth_deg", 240)), 360)
	var w_mmps := clampi(int(wsnap.get("wind_speed_dkts", 80)) * 51, 500, 35000)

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
			var conf_pct := int(inspected.get("id_confidence_milli", 700)) / 10
			var detail := "[%s] %s (%s) · Heading %d° · Freshness %d%% · Confidence %d%%" % [
				String(slot_rec["last_spoor_badge"]),
				String(inspected.get("species_name", "Red Deer")),
				String(inspected.get("label", "Cloven Hoofprint")),
				int(inspected.get("heading_deg", heading)),
				int(inspected.get("freshness_milli", 940)) / 10,
				conf_pct,
			]
			return {
				"ok": true,
				"audio_cue": "step_grass",
				"badge": "SPOOR [%s] %s" % [String(slot_rec["last_spoor_badge"]), String(inspected.get("species_name", "")).to_upper()],
				"detail": detail,
				"notice_line": "Stag-Hollow Blind: Tracked %s [%s %s] heading %d°." % [
					String(inspected.get("species_name", "Red Deer")),
					String(slot_rec["last_spoor_badge"]),
					String(slot_rec["last_spoor_glyph"]),
					int(inspected.get("heading_deg", heading)),
				],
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
			var deer_m := float(int(deer_scent["detection_distance_mm"])) / 1000.0
			var wolf_m := float(int(wolf_scent["detection_distance_mm"])) / 1000.0
			var detail := "Wind %d° (%.1f m/s) · Stalk %d° [%s] · Stag Scent %.1fm · Wolf Scent %.1fm" % [
				w_az,
				float(w_mmps) / 1000.0,
				approach_deg,
				String(slot_rec["last_scent_stance"]).to_upper(),
				deer_m,
				wolf_m,
			]
			return {
				"ok": true,
				"audio_cue": "spell_air_cast",
				"badge": "WIND BEARING · %s" % String(slot_rec["last_scent_stance"]).to_upper(),
				"detail": detail,
				"notice_line": "Stag-Hollow Blind: %s bearing (%d°) — Stag %.1fm / Wolf %.1fm scent range." % [
					String(slot_rec["last_scent_stance"]).capitalize(), approach_deg, deer_m, wolf_m
				],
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
			var detail := "Census #%d Filed: %d Deer/Boar · %d Wolves · %d Apex · Forage %d%% · Road Raid %d%%" % [
				seq, herbivores, predators, apex, forage_pct, raid_pct,
			]
			return {
				"ok": true,
				"audio_cue": "page_turn",
				"badge": "WILDLIFE CENSUS #%d" % seq,
				"detail": detail,
				"notice_line": "Valley Wildlife Census #%d: %d prey, %d wolves, %d%% forage, %d%% road-raid pressure." % [
					seq, herbivores, predators, forage_pct, raid_pct
				],
				"sim_result": entry,
			}
		_:
			return {"ok": false, "error": "unknown_wildlife_action:" + act_id}


func _ensure_active_quarry_claim(sid: int, slot_rec: Dictionary) -> int:
	var cid := int(slot_rec.get("quarry_claim_id", 0))
	var cl := mining_sim.get_claim(cid)
	var need_new := cl.is_empty() or int(cl.get("reserve_tons", 0)) < 2 or String(cl.get("status", "")) == "exhausted_bust"
	if need_new:
		if mining_sim.settlements.is_empty():
			_seed_fallback_mining_settlements()
		var stk := mining_sim.prospect_and_stake(sid, 0, "shallow_drift", "hematite_iron", "Belongard Quarry Seam")
		if bool(stk.get("ok", false)):
			cid = int(stk["claim_id"])
			slot_rec["quarry_claim_id"] = cid
			mining_sim.shore_and_equip(sid, cid, 6, true, true, false)
	elif bool(cl.get("shaft_collapsed", false)) or int(cl.get("stability_bp", 8000)) < 5000:
		mining_sim.shore_and_equip(sid, cid, 6, true, true, false)
	return cid


func _exec_quarry_action(sid: int, slot_rec: Dictionary, act_id: String, _opts: Dictionary) -> Dictionary:
	var ledger := _active_ledger()
	var cid := _ensure_active_quarry_claim(sid, slot_rec)
	if cid == 0:
		return {"ok": false, "error": "quarry_claim_unavailable"}

	match act_id:
		"chip_ore_seam":
			var ex := mining_sim.excavate_shift(sid, cid, 2, null, false)
			if not bool(ex.get("ok", false)):
				return ex
			var tons := int(ex.get("extracted_tons", 2))
			slot_rec["ore_chipped_tons"] = int(slot_rec["ore_chipped_tons"]) + tons
			var m_st := mining_sim.get_slot_state(sid)
			var raw_iron := int((m_st.get("raw_ore_stock", {}) as Dictionary).get("hematite_iron", 0))
			var detail := "Chipped %dt Hematite Iron · Raw Stock %dt · Seam Left %dt · Stability %d%%" % [
				tons,
				raw_iron,
				int(ex.get("reserve_remaining", 0)),
				int(ex.get("stability_bp", 8000)) / 100,
			]
			return {
				"ok": true,
				"audio_cue": "clang_metal",
				"badge": "ORE CHIPPED (+%dT)" % tons,
				"detail": detail,
				"notice_line": "Old Quarry Outcrop: Chipped %dt Hematite Iron (stock now %dt)." % [tons, raw_iron],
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
			var detail := "Assay #%d: Hematite Iron %d.%02d%% Purity · Royalty %d.%02d%% · %s" % [
				int(slot_rec["assays_completed"]),
				purity_bp / 100, purity_bp % 100,
				royalty_bp / 100, royalty_bp % 100,
				"Washed +1t Concentrate" if bool(stamped_res.get("ok", false)) else "Outcrop Surface Sample",
			]
			return {
				"ok": true,
				"audio_cue": "step_stone_1",
				"badge": "ASSAY %d.%02d%% IRON" % [purity_bp / 100, purity_bp % 100],
				"detail": detail,
				"notice_line": "Quarry Assay: Hematite vein rated %d.%02d%% purity (Crown royalty %d.%02d%%)." % [
					purity_bp / 100, purity_bp % 100, royalty_bp / 100, royalty_bp % 100
				],
				"sim_result": {
					"purity_bp": purity_bp,
					"royalty_bp": royalty_bp,
					"survey": survey,
					"stamped": stamped_res,
				},
			}

		"load_salvaged_ore":
			# Ensure slot has at least 1 stamped or raw iron unit (auto-chip if empty)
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
				var skey := "ferrous.deep|raw|%s" % q_band
				if comms.has(skey):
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

			slot_rec["ore_loaded_loads"] = int(slot_rec["ore_loaded_loads"]) + 1
			slot_rec["salvage_coin_cp"] = int(slot_rec["salvage_coin_cp"]) + payout_cp
			slot_rec["coin_cp"] = int(slot_rec["coin_cp"]) + payout_cp
			var detail := "Packed %s Iron Ore · Payout +%d cp · Total Salvage %d cp · Pouch %d cp" % [
				"Concentrate" if used_concentrate else "Raw",
				payout_cp,
				int(slot_rec["salvage_coin_cp"]),
				int(slot_rec["coin_cp"]),
			]
			return {
				"ok": true,
				"audio_cue": "ui_coin_clink",
				"badge": "ORE LOADED (+%d CP)" % payout_cp,
				"detail": detail,
				"notice_line": "Old Quarry Outcrop: Packed salvaged iron ore (+%d cp)." % payout_cp,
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
	if _orchestrator == null or not is_instance_valid(_orchestrator):
		return ""
	var cm := _orchestrator.ensure_codex_model()
	if cm == null:
		return ""
	cm.register_slot(slot_id)
	var ids := cm.get_chapter_entry_ids(chapter_id)
	if ids.is_empty():
		return ""
	var eid := String(ids[posmod(cursor, ids.size())])
	cm.discover_entry(slot_id, eid)
	return eid


func _trigger_shrine_music(slot_id: int, mood: StringName, reason: String) -> Dictionary:
	var was_muted := AudioServer.is_bus_mute(0)
	var out := {
		"ok": false,
		"mood": String(mood),
		"applied": false,
		"reason": reason,
	}
	# Only apply live AdaptiveMusicDirector transition for local listener slot so Slot 1 never hijacks Slot 0's audio.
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
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)
	_last_music_transition = out.duplicate(true)
	return out


func _dispatch_site_audio(slot_id: int, cue_id: String, caption_text: String) -> Dictionary:
	var was_muted := AudioServer.is_bus_mute(0)
	var receipt: Dictionary = {"ok": false, "cue": cue_id, "source": "none"}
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
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)
	return receipt


func _dispatch_site_notice(slot_id: int, site_id: String, notice_line: String) -> Dictionary:
	if _session == null or _session.notice_feed == null:
		return {"ok": false, "reason": "no_notice_feed"}
	var nf := _session.notice_feed
	if not nf.has_slot(slot_id):
		nf.register_slot(slot_id)
	var cur_tick := 1440
	if _session.chronicle != null and _session.chronicle.has_method(&"get_tick"):
		cur_tick = int(_session.chronicle.call(&"get_tick"))
	var nf_st := nf._get_slot_state(slot_id)
	var last_toast_ms := int(nf_st.get("last_toast_ms", 0))
	var notice_ms := maxi(cur_tick * 1000 + _total_actions * 5000 + 6000, last_toast_ms + nf.toast_min_interval_ms + 500)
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
	if slot_id == default_slot and _orchestrator != null and _orchestrator.notice_toast_bar != null:
		_orchestrator.notice_toast_bar.poll(notice_ms)
	return res


# ==============================================================================
# Upright UiSkin Wilderness Exploration Overlay (CanvasLayer — Upright & Unclipped)
# ==============================================================================

func is_modal_open() -> bool:
	return _modal_open and _modal_layer != null and is_instance_valid(_modal_layer) and _modal_layer.visible


func active_site_id() -> String:
	return _active_site_id if is_modal_open() else ""


func active_slot_id() -> int:
	return _active_slot_id


func open_site(site_id: String, slot_id: int = -1, skin_override: String = "") -> Dictionary:
	var clean_id := site_id.strip_edges().to_lower()
	if not _by_id.has(clean_id):
		return {"ok": false, "error": "unknown_site:" + site_id}
	var sid := default_slot if slot_id < 0 else clampi(slot_id, 0, MAX_SLOT_ID)
	register_slot(sid)
	_ensure_modal_built()

	if skin_override.strip_edges() != "":
		_modal_skin_id = skin_override.strip_edges().to_lower()
	elif _session != null:
		var cult := _session.settlement_culture(_session.active_settlement_id)
		if cult != "":
			_modal_skin_id = cult

	_active_site_id = clean_id
	_active_slot_id = sid
	_modal_open = true
	_refresh_modal()
	if _modal_layer != null:
		_modal_layer.visible = true

	var open_audio := _dispatch_site_audio(sid, "ui_panel_open", "")
	site_opened.emit(sid, clean_id)
	return {
		"ok": true,
		"site_id": clean_id,
		"slot_id": sid,
		"title": String((_by_id[clean_id] as Dictionary)["title"]),
		"audio_receipt": open_audio,
	}


func close_site(play_foley: bool = false) -> Dictionary:
	var prev_id := _active_site_id
	var prev_slot := _active_slot_id
	if not _modal_open:
		return {"ok": true, "was_open": false}
	_modal_open = false
	_active_site_id = ""
	if _modal_layer != null and is_instance_valid(_modal_layer):
		_modal_layer.visible = false
	if play_foley:
		_dispatch_site_audio(prev_slot, "ui_panel_close", "")
	site_closed.emit(prev_slot, prev_id)
	return {"ok": true, "was_open": true, "site_id": prev_id, "slot_id": prev_slot}


func get_modal_rect() -> Rect2:
	if _modal_panel == null or not is_instance_valid(_modal_panel):
		return Rect2()
	return _modal_panel.get_global_rect()


func get_action_button(index: int) -> Button:
	if index < 0 or index >= _action_buttons.size():
		return null
	return _action_buttons[index]


func is_modal_upright() -> bool:
	if _modal_layer == null or not is_instance_valid(_modal_layer):
		return true
	return _subtree_upright(_modal_layer)


static func _subtree_upright(node: Node) -> bool:
	if node is Control and not is_zero_approx((node as Control).rotation):
		return false
	for ch in node.get_children():
		if not _subtree_upright(ch):
			return false
	return true


## Reflows the wilderness exploration overlay explicitly for a target viewport size.
func apply_layout_for_size(vs: Vector2) -> Rect2:
	_ensure_modal_built()
	_apply_modal_theme(vs)
	return get_modal_rect()


func _unhandled_input(event: InputEvent) -> void:
	if not is_modal_open():
		return
	var want_close := (InputMap.has_action(&"menu_back") and event.is_action_pressed(&"menu_back")) \
		or (InputMap.has_action(&"pause") and event.is_action_pressed(&"pause")) \
		or (InputMap.has_action(&"ui_cancel") and event.is_action_pressed(&"ui_cancel"))
	if want_close:
		close_site(true)
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _ensure_modal_built() -> void:
	if _modal_layer != null and is_instance_valid(_modal_layer):
		return

	_modal_layer = CanvasLayer.new()
	_modal_layer.name = "ValleyWildernessSiteModal"
	_modal_layer.layer = 30
	_modal_layer.visible = false
	add_child(_modal_layer)

	_modal_panel = PanelContainer.new()
	_modal_panel.name = "WildernessSitePanel"
	_modal_panel.rotation = 0.0
	_modal_layer.add_child(_modal_panel)

	var root_vb := VBoxContainer.new()
	root_vb.name = "WildernessRootColumn"
	root_vb.add_theme_constant_override(&"separation", 6)
	root_vb.rotation = 0.0
	root_vb.minimum_size_changed.connect(_on_modal_content_min_size_changed)
	_modal_panel.add_child(root_vb)

	# Header bar: Eyebrow + Close button
	var hdr_top := HBoxContainer.new()
	hdr_top.add_theme_constant_override(&"separation", 8)
	hdr_top.rotation = 0.0
	root_vb.add_child(hdr_top)

	_modal_eyebrow = Label.new()
	_modal_eyebrow.name = "WildernessEyebrowLabel"
	_modal_eyebrow.text = "BELONGARD VALLEY WILDERNESS"
	_modal_eyebrow.theme_type_variation = &"SectionLabel"
	_modal_eyebrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_eyebrow.rotation = 0.0
	hdr_top.add_child(_modal_eyebrow)

	_modal_close_btn = Button.new()
	_modal_close_btn.name = "CloseWildernessButton"
	_modal_close_btn.text = "Close [Esc]"
	_modal_close_btn.custom_minimum_size = Vector2(102.0, 24.0)
	_modal_close_btn.add_theme_font_size_override(&"font_size", 12)
	_modal_close_btn.rotation = 0.0
	_modal_close_btn.pressed.connect(func() -> void: close_site(true))
	hdr_top.add_child(_modal_close_btn)

	_modal_title = Label.new()
	_modal_title.name = "WildernessTitleLabel"
	_modal_title.text = "Wilderness Landmark"
	_modal_title.theme_type_variation = &"TitleLabel"
	_modal_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_title.rotation = 0.0
	root_vb.add_child(_modal_title)

	_modal_subtitle = Label.new()
	_modal_subtitle.name = "WildernessSimSubtitleLabel"
	_modal_subtitle.text = ""
	_modal_subtitle.theme_type_variation = &"SubtitleLabel"
	_modal_subtitle.rotation = 0.0
	root_vb.add_child(_modal_subtitle)

	_modal_motto = Label.new()
	_modal_motto.name = "WildernessMottoLabel"
	_modal_motto.text = ""
	_modal_motto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_motto.rotation = 0.0
	root_vb.add_child(_modal_motto)

	# 4-Site quick switcher bar
	var tab_row := HBoxContainer.new()
	tab_row.name = "WildernessSwitcherRow"
	tab_row.add_theme_constant_override(&"separation", 5)
	tab_row.rotation = 0.0
	root_vb.add_child(tab_row)

	_tab_buttons.clear()
	for spec: Dictionary in SITE_SPECS:
		var sid_k := String(spec["id"])
		var tb := Button.new()
		tb.name = "SiteTab_%s" % sid_k
		tb.text = String(spec["short_label"])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0.0, 24.0)
		tb.clip_text = false
		tb.add_theme_font_size_override(&"font_size", 11)
		tb.rotation = 0.0
		tb.pressed.connect(func() -> void: open_site(sid_k, _active_slot_id))
		tab_row.add_child(tb)
		_tab_buttons[sid_k] = tb

	var sep1 := HSeparator.new()
	sep1.rotation = 0.0
	root_vb.add_child(sep1)

	# Field Status Cards (2x2 crisp cards)
	var tel_hdr := Label.new()
	tel_hdr.text = "FIELD NOTES"
	tel_hdr.theme_type_variation = &"SectionLabel"
	tel_hdr.rotation = 0.0
	root_vb.add_child(tel_hdr)

	_telemetry_grid = GridContainer.new()
	_telemetry_grid.name = "WildernessTelemetryGrid"
	_telemetry_grid.columns = 2
	_telemetry_grid.add_theme_constant_override(&"h_separation", 8)
	_telemetry_grid.add_theme_constant_override(&"v_separation", 5)
	_telemetry_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_telemetry_grid.rotation = 0.0
	root_vb.add_child(_telemetry_grid)

	_telemetry_labels.clear()
	for i in 4:
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.rotation = 0.0
		var tsb := StyleBoxFlat.new()
		tsb.bg_color = Color.html("#1e1914")
		tsb.border_color = Color.html("#9c7940")
		tsb.set_border_width_all(1)
		tsb.border_width_left = 3
		tsb.set_corner_radius_all(3)
		tsb.content_margin_left = 9
		tsb.content_margin_right = 8
		tsb.content_margin_top = 4
		tsb.content_margin_bottom = 4
		tile.add_theme_stylebox_override(&"panel", tsb)

		var tvb := VBoxContainer.new()
		tvb.add_theme_constant_override(&"separation", 1)
		tvb.rotation = 0.0
		tile.add_child(tvb)

		var kl := Label.new()
		kl.text = "METRIC %d" % (i + 1)
		kl.theme_type_variation = &"SectionLabel"
		kl.add_theme_font_size_override(&"font_size", 10)
		kl.add_theme_color_override(&"font_color", Color.html("#ecc86e"))
		kl.rotation = 0.0
		tvb.add_child(kl)

		var vl := Label.new()
		vl.text = "--"
		vl.add_theme_font_size_override(&"font_size", 13)
		vl.add_theme_color_override(&"font_color", Color.html("#f4ecdc"))
		vl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vl.rotation = 0.0
		tvb.add_child(vl)

		_telemetry_grid.add_child(tile)
		_telemetry_labels.append({"card": tile, "sb": tsb, "k": kl, "v": vl})

	var sep2 := HSeparator.new()
	sep2.rotation = 0.0
	root_vb.add_child(sep2)

	# 3 Interactive Wilderness Action Buttons
	var act_hdr := Label.new()
	act_hdr.text = "WILDERNESS EXPLORATION ACTIONS"
	act_hdr.theme_type_variation = &"SectionLabel"
	act_hdr.rotation = 0.0
	root_vb.add_child(act_hdr)

	_action_rows.clear()
	_action_buttons.clear()
	_action_hints.clear()
	for i in 3:
		var avb := VBoxContainer.new()
		avb.add_theme_constant_override(&"separation", 1)
		avb.rotation = 0.0
		root_vb.add_child(avb)
		_action_rows.append(avb)

		var btn := Button.new()
		btn.name = "WildernessActionButton%d" % i
		btn.text = "Action %d" % (i + 1)
		btn.custom_minimum_size = Vector2(0.0, 30.0)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.rotation = 0.0
		if i == 0:
			btn.theme_type_variation = &"PrimaryButton"
		var cap_idx := i
		btn.pressed.connect(func() -> void: _on_action_button_pressed(cap_idx))
		avb.add_child(btn)
		_action_buttons.append(btn)

		var hlbl := Label.new()
		hlbl.name = "WildernessActionHint%d" % i
		hlbl.text = ""
		hlbl.theme_type_variation = &"SubtitleLabel"
		hlbl.add_theme_font_size_override(&"font_size", 11)
		hlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hlbl.rotation = 0.0
		avb.add_child(hlbl)
		_action_hints.append(hlbl)

	# Outcome & NoticeFeed / Audio Receipt Panel
	_feed_panel = PanelContainer.new()
	_feed_panel.name = "WildernessOutcomeFeed"
	_feed_panel.rotation = 0.0
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color.html("#191410")
	fsb.border_color = Color.html("#c49a48")
	fsb.set_border_width_all(2)
	fsb.set_corner_radius_all(4)
	fsb.content_margin_left = 10
	fsb.content_margin_right = 10
	fsb.content_margin_top = 6
	fsb.content_margin_bottom = 6
	_feed_panel.add_theme_stylebox_override(&"panel", fsb)
	root_vb.add_child(_feed_panel)

	var fvb := VBoxContainer.new()
	fvb.add_theme_constant_override(&"separation", 2)
	fvb.rotation = 0.0
	_feed_panel.add_child(fvb)

	_feed_badge_lbl = Label.new()
	_feed_badge_lbl.name = "WildernessOutcomeBadge"
	_feed_badge_lbl.text = "WILDERNESS SITE READY"
	_feed_badge_lbl.theme_type_variation = &"SectionLabel"
	_feed_badge_lbl.add_theme_font_size_override(&"font_size", 11)
	_feed_badge_lbl.add_theme_color_override(&"font_color", Color.html("#f4cf6b"))
	_feed_badge_lbl.rotation = 0.0
	fvb.add_child(_feed_badge_lbl)

	_feed_detail_lbl = Label.new()
	_feed_detail_lbl.name = "WildernessOutcomeDetail"
	_feed_detail_lbl.text = "Choose an action above to forage herbs, commune at the shrine, track wildlife, or assay ore."
	_feed_detail_lbl.add_theme_font_size_override(&"font_size", 12)
	_feed_detail_lbl.add_theme_color_override(&"font_color", Color.html("#f0e7d6"))
	_feed_detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feed_detail_lbl.rotation = 0.0
	fvb.add_child(_feed_detail_lbl)

	_feed_audio_lbl = Label.new()
	_feed_audio_lbl.name = "WildernessOutcomeAudio"
	_feed_audio_lbl.text = ""
	_feed_audio_lbl.visible = false
	_feed_audio_lbl.theme_type_variation = &"SubtitleLabel"
	_feed_audio_lbl.add_theme_font_size_override(&"font_size", 10)
	_feed_audio_lbl.add_theme_color_override(&"font_color", Color.html("#b5d69c"))
	_feed_audio_lbl.rotation = 0.0
	fvb.add_child(_feed_audio_lbl)

	_footer_lbl = Label.new()
	_footer_lbl.name = "WildernessFooterLabel"
	_footer_lbl.text = "E Interact · Esc Close"
	_footer_lbl.theme_type_variation = &"SubtitleLabel"
	_footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer_lbl.add_theme_font_size_override(&"font_size", 10)
	_footer_lbl.rotation = 0.0
	root_vb.add_child(_footer_lbl)

	_apply_modal_theme()


func _on_action_button_pressed(idx: int) -> void:
	if not is_modal_open() or not _by_id.has(_active_site_id):
		return
	var acts: Array = (_by_id[_active_site_id] as Dictionary).get("actions", []) as Array
	if idx < 0 or idx >= acts.size():
		return
	var act_id := String((acts[idx] as Dictionary).get("id", ""))
	if act_id != "":
		perform_site_action(_active_site_id, act_id, _active_slot_id)


func _on_viewport_resized() -> void:
	if _modal_panel != null and is_instance_valid(_modal_panel):
		_apply_modal_theme()


func _apply_modal_theme(size_override: Vector2 = Vector2.ZERO) -> void:
	if _modal_panel == null or not is_instance_valid(_modal_panel):
		return
	var vp := get_viewport()
	var vs := size_override
	if vs.x < 320.0 or vs.y < 240.0:
		vs = vp.get_visible_rect().size if vp != null else Vector2(1600.0, 900.0)
	if vs.x < 320.0 or vs.y < 240.0:
		vs = Vector2(1600.0, 900.0)
	var vh := int(round(vs.y))
	var compact := vh < 820

	var resolved_skin := _SkinLib.resolve_skin_id("settlement", {"settlement_culture": _modal_skin_id})
	var th := _SkinLib.build_theme(resolved_skin, clampf(_text_scale, 0.85, 1.15), vh)
	_modal_panel.theme = th

	if _modal_title != null:
		_modal_title.add_theme_font_size_override(&"font_size", 17 if compact else 21)
	if _modal_motto != null:
		_modal_motto.add_theme_font_size_override(&"font_size", 11 if compact else 13)
	for i in _action_buttons.size():
		_action_buttons[i].custom_minimum_size = Vector2(0.0, 28.0 if compact else 34.0)
		_action_buttons[i].add_theme_font_size_override(&"font_size", 12 if compact else 13)
		_action_hints[i].add_theme_font_size_override(&"font_size", 10 if compact else 11)

	var panel_w := clampf(vs.x * (0.44 if compact else 0.36), 520.0, 675.0)
	var margin_r := 20.0 if compact else 28.0
	var margin_t := 16.0 if compact else 54.0
	var margin_b := 16.0 if compact else 142.0

	_modal_panel.custom_minimum_size = Vector2(panel_w, 0.0)
	_modal_panel.size = Vector2(panel_w, 0.0)
	_modal_panel.reset_size()
	var min_sz := _modal_panel.get_combined_minimum_size()
	var eff_w := minf(vs.x - 32.0, maxf(panel_w, min_sz.x))
	_modal_panel.custom_minimum_size = Vector2(eff_w, 0.0)
	_modal_panel.size = Vector2(eff_w, 0.0)
	_modal_panel.reset_size()
	var final_sz := _modal_panel.get_combined_minimum_size()
	var max_h := maxf(240.0, vs.y - margin_t - margin_b)
	var eff_h := minf(max_h, final_sz.y)
	var pos_x := clampf(vs.x - eff_w - margin_r, 12.0, maxf(12.0, vs.x - eff_w - 12.0))
	var pos_y := clampf(margin_t, 12.0, maxf(12.0, vs.y - eff_h - 12.0))
	_modal_panel.size = Vector2(eff_w, eff_h)
	_modal_panel.position = Vector2(pos_x, pos_y)
	_modal_panel.set_meta(&"target_eff_w", eff_w)
	_modal_panel.set_meta(&"target_max_h", max_h)
	_modal_panel.set_meta(&"target_margin_r", margin_r)
	_modal_panel.set_meta(&"target_margin_t", margin_t)
	if size_override == Vector2.ZERO and is_inside_tree():
		call_deferred(&"_on_modal_content_min_size_changed")


func _on_modal_content_min_size_changed() -> void:
	if _modal_panel == null or not is_instance_valid(_modal_panel):
		return
	var vp := get_viewport()
	var vs := vp.get_visible_rect().size if vp != null else Vector2(1600.0, 900.0)
	if vs.x < 320.0 or vs.y < 240.0:
		return
	var eff_w := float(_modal_panel.get_meta(&"target_eff_w", _modal_panel.size.x))
	var max_h := float(_modal_panel.get_meta(&"target_max_h", vs.y - 96.0))
	var margin_r := float(_modal_panel.get_meta(&"target_margin_r", 28.0))
	var margin_t := float(_modal_panel.get_meta(&"target_margin_t", 54.0))
	var min_h := _modal_panel.get_combined_minimum_size().y
	var target_h := clampf(min_h, 240.0, maxf(240.0, max_h))
	if absf(_modal_panel.size.y - target_h) > 1.0 or absf(_modal_panel.size.x - eff_w) > 1.0:
		_modal_panel.size = Vector2(eff_w, target_h)
		var pos_x := clampf(vs.x - eff_w - margin_r, 12.0, maxf(12.0, vs.x - eff_w - 12.0))
		var pos_y := clampf(margin_t, 12.0, maxf(12.0, vs.y - target_h - 12.0))
		_modal_panel.position = Vector2(pos_x, pos_y)


func _build_telemetry_tiles(site_id: String, slot_id: int) -> Array[Dictionary]:
	var slot_rec := register_slot(slot_id)
	match site_id:
		"herbalist_glade":
			var h_st := herbalism_sim.get_slot_state(slot_id)
			var cat_sz := (h_st.get("herbal_catalog", {}) as Dictionary).size()
			return [
				{"k": "GLADE SEASON & HABITAT", "v": "%s · Temperate Meadow (%s)" % [herbalism_sim.season, herbalism_sim.weather_state.capitalize()]},
				{"k": "HERBS & POULTICES", "v": "%d Gathered · %d Field Poultices" % [int(slot_rec["herbs_gathered"]), int(slot_rec["poultices_brewed"])]},
				{"k": "ILLUSTRATED HERBAL", "v": "%d Species · %d Survey Notes" % [cat_sz, int(slot_rec["botanical_notes_logged"])]},
				{"k": "HERBALISM MASTERY", "v": "%d%% · Satchel Ready" % [int(h_st.get("mastery_bps", 1000)) / 100]},
			]

		"standing_stone_shrine":
			var eph := astronomy_sim.get_current_ephemeris()
			var a_st := astronomy_sim.get_slot_state(slot_id)
			var wsim := _active_weather_sim()
			var wsnap := wsim.get_snapshot() if wsim != null else {"weather_state": "clear", "ambient_temp_dc": 150}
			var mood_lbl := String(slot_rec.get("last_music_mood", "")).replace("_", " ").capitalize()
			if mood_lbl == "":
				mood_lbl = "Quiet Wilds"
			var c_lit := int(slot_rec["candles_lit"])
			var b_inv := int(slot_rec["blessings_invoked"])
			return [
				{"k": "LUNAR PHASE & SKY", "v": "%s (%d%%) · %s" % [
					String(eph.get("lunar_phase", "new_moon")).replace("_", " ").capitalize(),
					int(eph.get("lunar_illumination_bps", 0)) / 100,
					String(wsnap.get("weather_state", "clear")).capitalize(),
				]},
				{"k": "STAR ATLAS & ALIGNMENTS", "v": "%d/8 Charted · %s" % [(a_st.get("charted_constellations", []) as Array).size(), String(a_st.get("astronomer_rank", "Apprentice"))]},
				{"k": "CANDLES & BLESSINGS", "v": "%d %s · %d %s · +%d Warmth" % [c_lit, "Candle" if c_lit == 1 else "Candles", b_inv, "Blessing" if b_inv == 1 else "Blessings", int(slot_rec["warmth_bonus"])]},
				{"k": "SPIRITS & ATMOSPHERE", "v": "Morale %d/100 · %s" % [int(slot_rec["morale_points"]), mood_lbl]},
			]

		"wildlife_tracking_blind":
			var bstate := wildlife_sim.get_biome_state("temperate_woodland")
			var trails := wildlife_sim.get_slot_spoor_trails(slot_id)
			var g33_lbl := "%s (%s)" % [String(slot_rec["last_spoor_badge"]), String(slot_rec["last_spoor_glyph"]).replace("_", " ").capitalize()] if String(slot_rec["last_spoor_badge"]) != "" else "Tracks Ready"
			var scent_lbl := "%s (%.1fm)" % [String(slot_rec["last_scent_stance"]).to_upper(), float(int(slot_rec["last_scent_mm"])) / 1000.0] if String(slot_rec["last_scent_stance"]) != "" else "Ready to Sample"
			return [
				{"k": "WOODLAND GAME & PACKS", "v": "%d Prey · %d Wolves · %d%% Raid Risk" % [int(bstate.get("herbivore_pop", 0)) / 1000, int(bstate.get("predator_pop", 0)) / 1000, int(bstate.get("road_raid_pressure", 0)) / 1000]},
				{"k": "SPOOR TRACKER", "v": "%d Trails · %s" % [trails.size(), g33_lbl]},
				{"k": "WIND-SCENT BEARING", "v": "%d Checks · %s" % [int(slot_rec["scent_checks"]), scent_lbl]},
				{"k": "VALLEY WILDLIFE CENSUS", "v": "%d Reports Filed · Forage %d%%" % [int(slot_rec["census_submissions"]), int(bstate.get("forage_stock", 0)) / 1000]},
			]

		_:
			var cid := int(slot_rec.get("quarry_claim_id", 0))
			var cl := mining_sim.get_claim(cid)
			var m_st := mining_sim.get_slot_state(slot_id)
			var raw_iron := int((m_st.get("raw_ore_stock", {}) as Dictionary).get("hematite_iron", 0))
			var conc_iron := int((m_st.get("stamped_ore_stock", {}) as Dictionary).get("hematite_iron", 0))
			var pur := int(cl.get("purity_bp", 7400))
			return [
				{"k": "HEMATITE VEIN SEAM", "v": "Purity %d.%02d%% · Reserve %dt" % [pur / 100, pur % 100, int(cl.get("reserve_tons", 0))]},
				{"k": "ORE STOCK & ASSAYS", "v": "Raw %dt · Conc %d · %d Assays" % [raw_iron, conc_iron, int(slot_rec["assays_completed"])]},
				{"k": "BENCH STABILITY & SAFETY", "v": "Stability %d%% · Safety Lantern Armed" % [int(cl.get("stability_bp", 8600)) / 100]},
				{"k": "QUARRY HAUL & COIN", "v": "%d Loads (+%d cp) · Pouch %d cp" % [int(slot_rec["ore_loaded_loads"]), int(slot_rec["salvage_coin_cp"]), int(slot_rec["coin_cp"])]},
			]


func _refresh_modal() -> void:
	if _modal_panel == null or not is_instance_valid(_modal_panel) or not _by_id.has(_active_site_id):
		return
	var spec: Dictionary = _by_id[_active_site_id] as Dictionary
	var slot_rec := register_slot(_active_slot_id)
	var accent := Color.html(String(spec["accent_hex"]))

	_modal_eyebrow.text = "%s · WILDERNESS" % [
		_session.settlement_name().to_upper() if _session != null else "DRAIDOR",
	]
	_modal_title.text = String(spec["title"])
	_modal_subtitle.text = String(spec["sim_label"])
	_modal_motto.text = String(spec["motto"])

	var short_tabs := {
		"herbalist_glade": "Glade",
		"standing_stone_shrine": "Shrine",
		"wildlife_tracking_blind": "Blind",
		"quarry_outcrop": "Quarry",
	}
	var counts: Dictionary = slot_rec["action_counts"] as Dictionary
	for sid_k: String in SITE_ORDER:
		if not _tab_buttons.has(sid_k):
			continue
		var tb: Button = _tab_buttons[sid_k] as Button
		var cnt := int(counts.get(sid_k, 0))
		var mark := "▸ " if sid_k == _active_site_id else ""
		tb.text = "%s%s (%d)" % [mark, String(short_tabs.get(sid_k, sid_k)), cnt]
		tb.theme_type_variation = &"PrimaryButton" if sid_k == _active_site_id else &""

	var tiles := _build_telemetry_tiles(_active_site_id, _active_slot_id)
	for i in mini(_telemetry_labels.size(), tiles.size()):
		var row: Dictionary = _telemetry_labels[i] as Dictionary
		var td: Dictionary = tiles[i] as Dictionary
		(row["k"] as Label).text = String(td["k"])
		(row["v"] as Label).text = String(td["v"])
		(row["sb"] as StyleBoxFlat).border_color = accent

	var acts: Array = spec.get("actions", []) as Array
	for i in _action_buttons.size():
		if i < acts.size():
			var ad: Dictionary = acts[i] as Dictionary
			_action_rows[i].visible = true
			_action_buttons[i].text = String(ad["label"])
			_action_hints[i].text = "  %s" % String(ad["hint"])
		else:
			_action_rows[i].visible = false

	var last_badge := String((slot_rec["last_badge_by_site"] as Dictionary).get(_active_site_id, ""))
	var last_detail := String((slot_rec["last_summary_by_site"] as Dictionary).get(_active_site_id, ""))
	if last_badge != "":
		_feed_badge_lbl.text = last_badge
		_feed_detail_lbl.text = last_detail
		_feed_audio_lbl.text = ""
		_feed_audio_lbl.visible = false
	else:
		_feed_badge_lbl.text = String(spec["short_label"]).to_upper()
		_feed_detail_lbl.text = "Choose an action above to explore %s." % String(spec["title"])
		_feed_audio_lbl.text = ""
		_feed_audio_lbl.visible = false
	_apply_modal_theme()


# ==============================================================================
# Lossless JSON-Safe $i64 Persistence (ZERO var_to_bytes / store_var)
# ==============================================================================

static func _decode_state_tree(v: Variant) -> Variant:
	if v == null or v is bool or v is String or v is int:
		return v
	if v is StringName:
		return String(v)
	if v is float:
		var fv := float(v)
		if is_finite(fv) and fv == floor(fv) and absf(fv) <= float(RealmRng.MAX_JSON_SAFE_INT):
			return int(fv)
		return fv
	if v is Array:
		var out_a: Array = []
		for item: Variant in (v as Array):
			out_a.append(_decode_state_tree(item))
		return out_a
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
	return v


func export_state_dict() -> Dictionary:
	_ensure_simulators()
	var slots_out: Dictionary = {}
	var sids: Array[int] = []
	for k: Variant in _slot_states.keys():
		sids.append(int(k))
	sids.sort()
	for sid: int in sids:
		var sr := (_slot_states[sid] as Dictionary).duplicate(true)
		slots_out[str(sid)] = sr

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
			"wildlife": RealmRng.decode_json_safe(wildlife_sim.export_state_dict()),
			"mining": mining_sim.export_state_dict(),
		},
	}
	var encoded: Variant = RealmRng.encode_json_safe(raw_state, true)
	if encoded is Dictionary:
		return encoded as Dictionary
	return {}


func import_state_dict(state: Dictionary) -> bool:
	if not (state is Dictionary) or state.is_empty():
		return false
	var decoded_v: Variant = _decode_state_tree(state)
	if not (decoded_v is Dictionary):
		return false
	var root_d: Dictionary = decoded_v as Dictionary
	if String(root_d.get("format", "")) != SCHEMA_FORMAT:
		return false
	if int(root_d.get("schema_version", -1)) != SCHEMA_VERSION:
		return false

	_ensure_simulators()
	var subs: Variant = root_d.get("sub_sims", {})
	if not (subs is Dictionary):
		return false
	var smap: Dictionary = subs as Dictionary

	if smap.get("herbalism") is Dictionary:
		var rh := herbalism_sim.import_state_dict(smap["herbalism"], true)
		if not bool(rh.get("ok", false)):
			return false
	if smap.get("astronomy") is Dictionary:
		var ra := astronomy_sim.import_state_dict(smap["astronomy"], true)
		if not bool(ra.get("ok", false)):
			return false
	if smap.get("wildlife") is Dictionary:
		var wild_enc: Variant = RealmRng.encode_json_safe(smap["wildlife"], true)
		if wild_enc is Dictionary:
			wildlife_sim.import_state_dict(wild_enc as Dictionary)
	if smap.get("mining") is Dictionary:
		var rm := mining_sim.import_state_dict(smap["mining"])
		if not bool(rm.get("ok", false)):
			return false

	world_seed = int(root_d.get("world_seed", world_seed))
	_total_actions = int(root_d.get("total_actions", 0))
	_chronicle_synced = bool(root_d.get("chronicle_synced", false))

	_slot_states.clear()
	var slots_in: Variant = root_d.get("slots", {})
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
				"botanical_cursor", "alignments_read", "candles_lit", "blessings_invoked",
				"omen_cursor", "morale_points", "warmth_bonus", "spoor_inspected",
				"spoor_cursor", "scent_checks", "scent_cursor", "last_scent_mm",
				"census_submissions", "ore_chipped_tons", "assays_completed",
				"last_assay_purity_bp", "ore_loaded_loads", "salvage_coin_cp", "coin_cp",
			]:
				sr[ik] = int(sr.get(ik, 0))
			if sr.get("action_counts") is Dictionary:
				var ac: Dictionary = sr["action_counts"] as Dictionary
				for ak: Variant in ac.keys():
					ac[String(ak)] = int(ac[ak])
			_slot_states[sid] = sr

	if _modal_open:
		_refresh_modal()
	return true


func state_digest() -> String:
	_ensure_simulators()
	return RealmRng.hash_variant({
		"state": export_state_dict(),
		"sub_digests": {
			"herbalism": herbalism_sim.state_hash(),
			"astronomy": astronomy_sim.state_hash(),
			"wildlife": wildlife_sim.state_digest(),
			"mining": mining_sim.state_hash(),
		},
	})
