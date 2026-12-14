class_name ValleyActivityStations
extends Node3D
## Playable Living Valley Interactive RPG Activity Stations (Wave 7).
##
## Spawns 6 grounded, unmistakable 3D voxel-craft RPG Activity Stations around the
## Living Valley Village Green perimeter (strictly non-overlapping with ValleyPillarHub's
## 5 Waystones, village buildings, caravan road, and legacy interact anchors):
##   1. sparring_ring      -> Captain's Tilting Pell & Sparring Ring (CombatFeelDirector)
##   2. travellers_hearth  -> Traveller's Campfire & Cauldron (CampcraftHearthSim)
##   3. guild_strongbox    -> Guild Practice Strongbox & Tripwire Frame (LockpickTrapStealthSim)
##   4. royal_stables      -> Coaching Stables Post & Farrier Anvil (HorsemanshipStablesSim)
##   5. war_council_table  -> Sworn Retinue Banner & Map-Table (CompanionRetinueSim)
##   6. hunters_trailhead  -> Woodland Hunter's Spoor Post (WildlifeEcologySim)
##
## Interactive UiSkin Activity Modal (CanvasLayer):
##   - Opens via proximity + canonical `interact` InputMap action (or open_station(station_id, slot_id))
##   - Closes cleanly via canonical `menu_back` (`Esc`), Close button, or modal mutual exclusion
##   - Exposes 3 live interactive action buttons per station mutating the real underlying simulator,
##     dispatching verified SoundBank 146-SFX on-disk MP3 audio, posting to NoticeFeed & CaptionStrip,
##     and updating live fixed-point $i64 simulator telemetry
##
## Strictly MULTIPLAYER_READY:
##   - Every simulator & station ledger strictly isolated per `slot_id: int` (PlayerSlots)
##   - ZERO player singletons, ZERO raw KEY_* / MOUSE_BUTTON_*, ZERO raw RNG
##   - Lossless $i64 export_state_dict() / import_state_dict() & SHA-256 state_digest()
##     (ZERO var_to_bytes, ZERO store_var, ZERO direct FileAccess writes)
##   - 0-orphan clean teardown via clear_stations().

signal station_opened(slot_id: int, station_id: String)
signal station_closed(slot_id: int, station_id: String)
signal station_action_executed(slot_id: int, station_id: String, action_id: String, receipt: Dictionary)

const _SkinLib = preload("res://ui/ui_skin.gd")

const SCHEMA_FORMAT := "realm_valley_activity_stations/1"
const SCHEMA_VERSION := 1
const INTERACT_RADIUS_M := 3.6
const MAX_SLOT_ID := 120
const SPARRING_DUMMY_OFFSET := 128

## Strictly positive 64-bit domain tag (> 2^53 - 1) exercising lossless $i64 JSON persistence.
const STATION_STATE_TAG := 0x6B00000000000000

const STATION_ORDER: Array[String] = [
	"sparring_ring",
	"travellers_hearth",
	"guild_strongbox",
	"royal_stables",
	"war_council_table",
	"hunters_trailhead",
]

const STATION_SPECS: Array[Dictionary] = [
	{
		"id": "sparring_ring",
		"title": "Captain's Tilting Pell & Sparring Ring",
		"short_label": "Sparring Ring",
		"sim_label": "Master-at-Arms · Directional Guard & Parry",
		"voxel": Vector3i(264, 37, 336),
		"accent_hex": "#d99b38",
		"roof_hex": "#6a2824",
		"motto": "Master directional guard arcs, perfect-parry ripostes & steel-on-plate clashes.",
		"actions": [
			{
				"id": "perfect_parry",
				"label": "1. Execute Perfect Parry & Counter",
				"hint": "Match the incoming strike to turn the blade and stagger the pell",
				"cue": "combat_parry",
			},
			{
				"id": "riposte_strike",
				"label": "2. Riposte & Poise-Break Thrust",
				"hint": "Exploit the opening with a heavy counter-thrust",
				"cue": "clang_metal",
			},
			{
				"id": "directional_drill",
				"label": "3. Heavy Pell Arc Drill",
				"hint": "Cycle weapon stance across high, left, right & thrust guards",
				"cue": "clang_metal",
			},
		],
	},
	{
		"id": "travellers_hearth",
		"title": "Traveller's Campfire & Cauldron",
		"short_label": "Traveller's Hearth",
		"sim_label": "Roadside Hearth · Warmth, Broth & Blade Care",
		"voxel": Vector3i(230, 37, 424),
		"accent_hex": "#e87830",
		"roof_hex": "#4a3022",
		"motto": "Stoke seasoned oak, simmer venison pottage & whetstone-hone your steel.",
		"actions": [
			{
				"id": "stoke_oak",
				"label": "1. Stoke Seasoned Split Oak",
				"hint": "Kindle or feed the oak hearth for steady heat and long embers",
				"cue": "matter_ignite",
			},
			{
				"id": "brew_pottage",
				"label": "2. Brew & Sup Venison Pottage",
				"hint": "Simmer a hearty cauldron stew for warmth, stamina & high spirits",
				"cue": "fire_hearth",
			},
			{
				"id": "hone_whetstone",
				"label": "3. Whetstone-Hone Broadsword",
				"hint": "Restore blade durability & sharpen the edge on oiled stone",
				"cue": "fire_hearth",
			},
		],
	},
	{
		"id": "guild_strongbox",
		"title": "Guild Practice Strongbox & Tripwire Frame",
		"short_label": "Guild Strongbox",
		"sim_label": "Guild Artificer · 5-Pin Wardlock & Traps",
		"voxel": Vector3i(504, 37, 336),
		"accent_hex": "#7c8ee6",
		"roof_hex": "#2e3554",
		"motto": "Test 5-pin wardlock shear-line tension, disarm rigged crossbows & salvage coils.",
		"actions": [
			{
				"id": "pick_wardlock_pin",
				"label": "1. Set Wardlock Shear-Line Pin",
				"hint": "Apply steady tension on the 5-pin Treasury Wardlock",
				"cue": "ui_coin_clink",
			},
			{
				"id": "test_spool_tension",
				"label": "2. Probe Spool Counter-Rotation",
				"hint": "Feel for false-set binding without snapping your pick",
				"cue": "door_locked",
			},
			{
				"id": "disarm_crossbow_trap",
				"label": "3. Disarm Rigged Crossbow & Salvage",
				"hint": "Spot the tripwire catch, ease the latch & salvage a Bowstring Coil",
				"cue": "ui_coin_clink",
			},
		],
	},
	{
		"id": "royal_stables",
		"title": "Coaching Stables Post & Farrier Anvil",
		"short_label": "Royal Stables",
		"sim_label": "Master Farrier · Warhorse & Forge",
		"voxel": Vector3i(518, 37, 420),
		"accent_hex": "#c47a46",
		"roof_hex": "#543824",
		"motto": "Groom your Destrier, forge winter calkin shoes & drill the couched lance.",
		"actions": [
			{
				"id": "groom_destrier",
				"label": "1. Groom & Bond Ironclad Destrier",
				"hint": "Curry-comb coat sheen, cool lather & deepen your bond with your mount",
				"cue": "step_dirt_1",
			},
			{
				"id": "fit_winter_calkins",
				"label": "2. Forge & Fit Winter Calkin Shoes",
				"hint": "Hot-shoe hooves on the farrier anvil for sure grip in snow and mire",
				"cue": "clang_metal",
			},
			{
				"id": "test_charge_gait",
				"label": "3. Run Couched Lance Charge Drill",
				"hint": "Gauge full-gallop charge speed, momentum & lance shock impact",
				"cue": "step_dirt_1",
			},
		],
	},
	{
		"id": "war_council_table",
		"title": "Sworn Retinue Banner & Map-Table",
		"short_label": "War Council Table",
		"sim_label": "Retinue Standard · Formations & Morale",
		"voxel": Vector3i(286, 37, 266),
		"accent_hex": "#c44b45",
		"roof_hex": "#5a2422",
		"motto": "Command tactical formations, sound the brass Rally Horn & hearten sworn companions.",
		"actions": [
			{
				"id": "cycle_formation",
				"label": "1. Switch Tactical Formation",
				"hint": "Shift ranks between Shield Wall, Wedge Charge & Ambush Crescent",
				"cue": "ui_notice_chime",
			},
			{
				"id": "sound_rally_horn",
				"label": "2. Sound Brass Rally Horn",
				"hint": "Lift battle morale & steady every sworn shieldbearer",
				"cue": "ui_notice_chime",
			},
			{
				"id": "campfire_banter",
				"label": "3. Convene Retinue Council Banter",
				"hint": "Share table talk with your companions & take the measure of their spirits",
				"cue": "ui_notice_chime",
			},
		],
	},
	{
		"id": "hunters_trailhead",
		"title": "Woodland Hunter's Spoor Post",
		"short_label": "Hunter's Trailhead",
		"sim_label": "Woodland Tracker · Spoor, Wind & Game",
		"voxel": Vector3i(480, 37, 266),
		"accent_hex": "#58b068",
		"roof_hex": "#284d30",
		"motto": "Read Red Stag & Dire Wolf tracks, test the wind & judge the timberline.",
		"actions": [
			{
				"id": "inspect_spoor",
				"label": "1. Inspect Red Stag & Dire Wolf Spoor",
				"hint": "Study fresh hoofprints and claw-scored bark along the verge",
				"cue": "step_grass",
			},
			{
				"id": "check_wind_scent",
				"label": "2. Measure Upwind / Downwind Scent",
				"hint": "Gauge how far the valley breeze carries your scent toward quarry",
				"cue": "step_grass",
			},
			{
				"id": "survey_food_web",
				"label": "3. Survey Woodland Herds & Wolf Packs",
				"hint": "Weigh local game numbers, wolf packs & threat to passing caravans",
				"cue": "step_grass",
			},
		],
	},
]

const FORMATION_CYCLE: Array[String] = ["shield_wall", "wedge_charge", "ambush_crescent"]
const SPARRING_ARCS: Array[String] = ["HIGH", "LEFT", "RIGHT", "THRUST"]
const SPARRING_WEAPONS: Array[String] = ["blade", "polearm", "blunt"]

var world_seed: int = 4242
var default_slot: int = 0

## Live underlying Wave 6 / Wave 7 simulators (100% real canonical RefCounted instances).
var combat_sim: CombatFeelDirector = null
var campcraft_sim: CampcraftHearthSim = null
var stealth_sim: LockpickTrapStealthSim = null
var horsemanship_sim: HorsemanshipStablesSim = null
var retinue_sim: CompanionRetinueSim = null
var wildlife_sim: WildlifeEcologySim = null

## Optional scene bindings (never static / singleton).
var _session: ValleySession = null
var _sound_bank: SoundBank = null
var _audio_bridge: WorldAudioBridge = null
var _caption_strip: CaptionStrip = null
var _orchestrator: WorldHudOrchestrator = null

## Station placement & visual tree state.
var _stations: Array[Dictionary] = []
var _by_id: Dictionary = {}
var _visual_nodes: Array[Node3D] = []

## Per-slot isolated state & telemetry (slot_id: int -> Dictionary).
var _slot_states: Dictionary = {}
var _total_actions: int = 0
var _last_action_receipt: Dictionary = {}

## Interactive UiSkin Activity Modal (CanvasLayer).
var _modal_layer: CanvasLayer = null
var _modal_panel: PanelContainer = null
var _modal_eyebrow: Label = null
var _modal_title: Label = null
var _modal_subtitle: Label = null
var _modal_motto: Label = null
var _modal_close_btn: Button = null
var _station_tab_buttons: Dictionary = {}  # station_id -> Button
var _telemetry_grid: GridContainer = null
var _telemetry_labels: Array[Dictionary] = []  # [{k_lbl, v_lbl, card}]
var _action_buttons: Array[Button] = []
var _action_hints: Array[Label] = []
var _feed_panel: PanelContainer = null
var _feed_badge_lbl: Label = null
var _feed_detail_lbl: Label = null
var _feed_audio_lbl: Label = null
var _footer_lbl: Label = null

var _active_station_id: String = ""
var _active_slot_id: int = 0
var _modal_open: bool = false
var _modal_skin_id: String = "hearthfolk"
var _text_scale: float = 1.0
var _vp_connected: bool = false


func _init(p_seed: int = 4242) -> void:
	world_seed = p_seed
	_ensure_simulators()


func _ready() -> void:
	name = "ValleyActivityStations"
	_ensure_simulators()
	_ensure_modal_built()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.connect(_on_viewport_resized)
		_vp_connected = true


func _exit_tree() -> void:
	clear_stations()


# ==============================================================================
# Lifecycle, Bindings & Clean 0-Orphan Teardown
# ==============================================================================

func _ensure_simulators() -> void:
	if combat_sim == null:
		combat_sim = CombatFeelDirector.new(world_seed + 101)
	if campcraft_sim == null:
		campcraft_sim = CampcraftHearthSim.new(world_seed + 202)
	if stealth_sim == null:
		stealth_sim = LockpickTrapStealthSim.new(world_seed + 303)
	if horsemanship_sim == null:
		horsemanship_sim = HorsemanshipStablesSim.new(world_seed + 404)
	if retinue_sim == null:
		retinue_sim = CompanionRetinueSim.new(world_seed + 505)
	if wildlife_sim == null:
		wildlife_sim = WildlifeEcologySim.new(world_seed + 606)


## Binds live LivingValley scene services cleanly (zero singletons; strictly slot-aware).
func bind_context(ctx: Dictionary) -> void:
	if ctx.has("world_seed") and int(ctx["world_seed"]) > 0:
		var new_seed := int(ctx["world_seed"])
		if new_seed != world_seed and _total_actions == 0 and _slot_states.is_empty():
			world_seed = new_seed
			combat_sim = null
			campcraft_sim = null
			stealth_sim = null
			horsemanship_sim = null
			retinue_sim = null
			wildlife_sim = null
	_ensure_simulators()

	if ctx.has("local_slot"):
		default_slot = clampi(int(ctx["local_slot"]), 0, MAX_SLOT_ID)
	if ctx.get("session") is ValleySession:
		_session = ctx["session"] as ValleySession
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

	# Wire SoundBank & CaptionStrip into simulators that support direct binding.
	if _sound_bank != null and is_instance_valid(_sound_bank):
		combat_sim.attach_sound_bank(_sound_bank)
		campcraft_sim.attach_sound_bank(_sound_bank)
		stealth_sim.attach_sound_bank(_sound_bank)
		horsemanship_sim.attach_sound_bank(_sound_bank)
	if _caption_strip != null and is_instance_valid(_caption_strip):
		combat_sim.attach_caption_strip(default_slot, _caption_strip)
		campcraft_sim.attach_caption_strip(default_slot, _caption_strip)
		stealth_sim.attach_caption_strip(default_slot, _caption_strip)
		horsemanship_sim.attach_caption_strip(default_slot, _caption_strip)
		retinue_sim.attach_caption_strip(default_slot, _caption_strip)

	ensure_slot_initialized(default_slot)


func _clear_visual_nodes() -> void:
	for n: Node3D in _visual_nodes:
		if is_instance_valid(n):
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
	_visual_nodes.clear()
	_stations.clear()
	_by_id.clear()


## Full idempotent teardown leaving 0 leaked orphan nodes and 0 dangling audio hooks.
func clear_stations() -> void:
	_modal_open = false
	_active_station_id = ""
	if _vp_connected:
		var vp := get_viewport()
		if vp != null and vp.size_changed.is_connected(_on_viewport_resized):
			vp.size_changed.disconnect(_on_viewport_resized)
		_vp_connected = false

	if combat_sim != null:
		combat_sim.detach_audio()
	if campcraft_sim != null:
		campcraft_sim.detach_audio()
	if stealth_sim != null:
		stealth_sim.detach_audio()
	if horsemanship_sim != null:
		horsemanship_sim.detach_audio()
	if retinue_sim != null:
		for sl_v: Variant in _slot_states.keys():
			retinue_sim.detach_caption_strip(int(sl_v))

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
	_station_tab_buttons.clear()
	_telemetry_grid = null
	_telemetry_labels.clear()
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

	_session = null
	_sound_bank = null
	_audio_bridge = null
	_caption_strip = null
	_orchestrator = null


## Alias matching ValleyPillarHub convention.
func teardown() -> void:
	clear_stations()


# ==============================================================================
# 3D Grounded Activity Station Construction (Zero Overlap on Village Green)
# ==============================================================================

func build_stations(world: ValleyWorld, build_visuals: bool = true) -> Array[Dictionary]:
	_clear_visual_nodes()
	_ensure_simulators()
	if world == null:
		return []

	for spec: Dictionary in STATION_SPECS:
		var vox: Vector3i = spec["voxel"] as Vector3i
		var gy: int = ValleyWorld.GROUND_Y
		if not world.ground.is_empty():
			var gx := clampi(vox.x, 0, ValleyWorld.NX - 1)
			var gz := clampi(vox.z, 0, ValleyWorld.NZ - 1)
			var sample_y := int(world.ground[gz * ValleyWorld.NX + gx])
			if sample_y > 0 and sample_y < ValleyWorld.NY - 4:
				gy = sample_y
		var grounded_vox := Vector3i(vox.x, gy + 1, vox.z)
		var wpos := world.world_pos(Vector3(float(grounded_vox.x) + 0.5, float(grounded_vox.y), float(grounded_vox.z) + 0.5))
		var rec: Dictionary = {
			"id": String(spec["id"]),
			"title": String(spec["title"]),
			"short_label": String(spec["short_label"]),
			"sim_label": String(spec["sim_label"]),
			"voxel": grounded_vox,
			"world_pos": wpos,
			"accent_hex": String(spec["accent_hex"]),
			"roof_hex": String(spec["roof_hex"]),
			"motto": String(spec["motto"]),
			"actions": (spec["actions"] as Array).duplicate(true),
			"grounded": wpos.is_finite() and gy >= ValleyWorld.GROUND_Y - 2,
		}
		_stations.append(rec)
		_by_id[String(rec["id"])] = rec

		if build_visuals:
			var st_root := _build_station_mesh(rec)
			add_child(st_root)
			_visual_nodes.append(st_root)

	return list_stations()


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


func _build_station_mesh(rec: Dictionary) -> Node3D:
	var st_id := String(rec["id"])
	var root_n := Node3D.new()
	root_n.name = "ActivityStation_%s" % st_id
	root_n.position = rec["world_pos"] as Vector3

	var accent := Color.html(String(rec["accent_hex"]))
	var roof_c := Color.html(String(rec["roof_hex"]))

	var mat_stone := _make_mat(Color(0.54, 0.51, 0.46), 0.93)
	var mat_dark_stone := _make_mat(Color(0.36, 0.34, 0.31), 0.94)
	var mat_oak := _make_mat(Color(0.40, 0.27, 0.16), 0.88)
	var mat_dark_oak := _make_mat(Color(0.26, 0.17, 0.10), 0.90)
	var mat_iron := _make_mat(Color(0.24, 0.25, 0.28), 0.48, 0.65)
	var mat_steel := _make_mat(Color(0.72, 0.75, 0.80), 0.28, 0.82)
	var mat_brass := _make_mat(Color(0.82, 0.64, 0.26), 0.32, 0.72)
	var mat_cloth := _make_mat(roof_c, 0.86)
	var mat_accent := _make_mat(accent, 0.45, 0.25)
	var mat_parchment := _make_mat(Color(0.90, 0.83, 0.68), 0.90)
	var mat_sand := _make_mat(Color(0.74, 0.66, 0.49), 0.95)
	var mat_ember := _make_mat(Color(1.0, 0.46, 0.14), 0.40, 0.0, 2.3)
	var mat_lantern := _make_mat(accent.lightened(0.30), 0.30, 0.0, 1.8)

	match st_id:
		"sparring_ring":
			# Octagonal sand sparring pad + timber kerbs
			_add_box(root_n, Vector3(2.50, 0.08, 2.50), Vector3(0.0, 0.04, 0.0), mat_sand)
			for side_pos: Array in [
				[Vector3(0.0, 0.11, -1.26), Vector3(2.64, 0.16, 0.16)],
				[Vector3(0.0, 0.11, 1.26), Vector3(2.64, 0.16, 0.16)],
				[Vector3(-1.26, 0.11, 0.0), Vector3(0.16, 0.16, 2.36)],
				[Vector3(1.26, 0.11, 0.0), Vector3(0.16, 0.16, 2.36)],
			]:
				_add_box(root_n, side_pos[1] as Vector3, side_pos[0] as Vector3, mat_oak)
			# Center Tilting Pell post + crossbar arms + iron-banded target shield
			_add_box(root_n, Vector3(0.56, 0.24, 0.56), Vector3(0.0, 0.18, 0.0), mat_stone)
			_add_box(root_n, Vector3(0.28, 1.72, 0.28), Vector3(0.0, 1.06, 0.0), mat_oak)
			_add_box(root_n, Vector3(1.28, 0.18, 0.18), Vector3(0.0, 1.46, 0.0), mat_dark_oak)
			_add_box(root_n, Vector3(0.54, 0.64, 0.10), Vector3(0.0, 1.38, 0.20), mat_cloth)
			_add_box(root_n, Vector3(0.20, 0.20, 0.14), Vector3(0.0, 1.38, 0.24), mat_brass)
			_add_box(root_n, Vector3(0.32, 0.34, 0.32), Vector3(0.0, 1.98, 0.0), mat_iron)
			# Side weapon rack with practice steel sword & banner lance
			_add_box(root_n, Vector3(0.92, 0.14, 0.34), Vector3(-0.88, 0.14, -0.78), mat_dark_oak)
			_add_box(root_n, Vector3(0.10, 1.08, 0.10), Vector3(-1.24, 0.62, -0.78), mat_oak)
			_add_box(root_n, Vector3(0.10, 1.08, 0.10), Vector3(-0.52, 0.62, -0.78), mat_oak)
			_add_box(root_n, Vector3(0.92, 0.10, 0.10), Vector3(-0.88, 1.04, -0.78), mat_oak)
			_add_box(root_n, Vector3(0.08, 1.18, 0.04), Vector3(-0.98, 0.72, -0.72), mat_steel, Vector3(0, 0, -10))
			_add_box(root_n, Vector3(0.08, 1.18, 0.04), Vector3(-0.74, 0.72, -0.72), mat_steel, Vector3(0, 0, 8))
			# Corner captain pennant & lantern finial
			_add_box(root_n, Vector3(0.12, 2.38, 0.12), Vector3(1.12, 1.19, -1.08), mat_dark_oak)
			_add_box(root_n, Vector3(0.68, 0.44, 0.05), Vector3(0.76, 2.02, -1.08), mat_cloth)
			_add_box(root_n, Vector3(0.56, 0.10, 0.07), Vector3(0.76, 2.02, -1.08), mat_accent)
			_add_box(root_n, Vector3(0.24, 0.28, 0.24), Vector3(1.12, 2.48, -1.08), mat_lantern)

		"travellers_hearth":
			# Dressed fieldstone hearth ring + glowing oak embers
			_add_box(root_n, Vector3(1.56, 0.12, 1.56), Vector3(0.0, 0.06, 0.0), mat_dark_stone)
			for ring_pt: Vector3 in [
				Vector3(-0.62, 0.22, -0.62), Vector3(0.0, 0.24, -0.72), Vector3(0.62, 0.22, -0.62),
				Vector3(-0.72, 0.24, 0.0), Vector3(0.72, 0.24, 0.0),
				Vector3(-0.62, 0.22, 0.62), Vector3(0.0, 0.24, 0.72), Vector3(0.62, 0.22, 0.62),
			]:
				_add_box(root_n, Vector3(0.42, 0.28, 0.42), ring_pt, mat_stone)
			_add_box(root_n, Vector3(0.78, 0.20, 0.78), Vector3(0.0, 0.18, 0.0), mat_ember)
			_add_box(root_n, Vector3(0.88, 0.14, 0.16), Vector3(0.0, 0.26, 0.0), mat_dark_oak, Vector3(0, 34, 8))
			_add_box(root_n, Vector3(0.88, 0.14, 0.16), Vector3(0.0, 0.28, 0.0), mat_dark_oak, Vector3(0, -38, -8))
			# Forged iron tripod & suspended bubbling cast-iron cauldron
			_add_box(root_n, Vector3(0.08, 1.92, 0.08), Vector3(-0.56, 0.96, -0.44), mat_iron, Vector3(14, 0, -16))
			_add_box(root_n, Vector3(0.08, 1.92, 0.08), Vector3(0.56, 0.96, -0.44), mat_iron, Vector3(14, 0, 16))
			_add_box(root_n, Vector3(0.08, 1.92, 0.08), Vector3(0.0, 0.96, 0.64), mat_iron, Vector3(-18, 0, 0))
			_add_box(root_n, Vector3(0.06, 0.54, 0.06), Vector3(0.0, 1.48, 0.0), mat_iron)
			_add_box(root_n, Vector3(0.68, 0.48, 0.68), Vector3(0.0, 0.94, 0.0), mat_iron)
			_add_box(root_n, Vector3(0.56, 0.08, 0.56), Vector3(0.0, 1.18, 0.0), mat_accent)
			# Side whetstone bench & stacked split oak firewood
			_add_box(root_n, Vector3(0.74, 0.56, 0.46), Vector3(1.16, 0.28, -0.22), mat_oak)
			_add_box(root_n, Vector3(0.46, 0.16, 0.24), Vector3(1.16, 0.64, -0.22), mat_stone)
			_add_box(root_n, Vector3(0.56, 0.34, 0.44), Vector3(-1.12, 0.17, 0.36), mat_oak)
			_add_box(root_n, Vector3(0.24, 0.28, 0.24), Vector3(0.0, 2.02, 0.0), mat_lantern)

		"guild_strongbox":
			# Stone plinth + Guild artificer timber workbench
			_add_box(root_n, Vector3(2.16, 0.18, 1.24), Vector3(0.0, 0.09, 0.0), mat_stone)
			_add_box(root_n, Vector3(0.20, 0.82, 0.20), Vector3(-0.84, 0.58, -0.42), mat_dark_oak)
			_add_box(root_n, Vector3(0.20, 0.82, 0.20), Vector3(0.84, 0.58, -0.42), mat_dark_oak)
			_add_box(root_n, Vector3(0.20, 0.82, 0.20), Vector3(-0.84, 0.58, 0.42), mat_dark_oak)
			_add_box(root_n, Vector3(0.20, 0.82, 0.20), Vector3(0.84, 0.58, 0.42), mat_dark_oak)
			_add_box(root_n, Vector3(2.04, 0.14, 1.10), Vector3(0.0, 1.02, 0.0), mat_oak)
			# Iron-banded Guild 5-Pin Practice Strongbox with brass wardlock faceplate
			_add_box(root_n, Vector3(0.92, 0.60, 0.64), Vector3(-0.34, 1.38, 0.0), mat_dark_oak)
			_add_box(root_n, Vector3(0.98, 0.10, 0.68), Vector3(-0.34, 1.20, 0.0), mat_iron)
			_add_box(root_n, Vector3(0.98, 0.10, 0.68), Vector3(-0.34, 1.58, 0.0), mat_iron)
			_add_box(root_n, Vector3(0.26, 0.30, 0.08), Vector3(-0.34, 1.38, 0.34), mat_brass)
			# Rigged crossbow tripwire practice frame beside chest
			_add_box(root_n, Vector3(0.12, 1.10, 0.12), Vector3(0.46, 1.60, -0.34), mat_oak)
			_add_box(root_n, Vector3(0.12, 1.10, 0.12), Vector3(0.92, 1.60, 0.34), mat_oak)
			_add_box(root_n, Vector3(0.68, 0.12, 0.16), Vector3(0.66, 1.56, 0.0), mat_iron, Vector3(0, 26, 0))
			_add_box(root_n, Vector3(0.16, 0.16, 0.68), Vector3(0.66, 1.56, 0.0), mat_dark_oak)
			_add_box(root_n, Vector3(0.24, 0.24, 0.06), Vector3(0.46, 2.04, -0.34), mat_accent)
			_add_box(root_n, Vector3(0.22, 0.28, 0.22), Vector3(0.46, 2.28, -0.34), mat_lantern)

		"royal_stables":
			# Cobble farrier pad + hitching rail & Royal Post lantern
			_add_box(root_n, Vector3(2.40, 0.14, 1.60), Vector3(0.0, 0.07, 0.0), mat_stone)
			_add_box(root_n, Vector3(0.18, 1.44, 0.18), Vector3(-0.96, 0.82, -0.52), mat_oak)
			_add_box(root_n, Vector3(0.18, 2.16, 0.18), Vector3(0.96, 1.18, -0.52), mat_oak)
			_add_box(root_n, Vector3(2.14, 0.14, 0.14), Vector3(0.0, 1.24, -0.52), mat_dark_oak)
			_add_box(root_n, Vector3(0.54, 0.34, 0.08), Vector3(0.96, 1.84, -0.44), mat_accent)
			# Oak anvil stump + horned iron farrier anvil + quench tub + oats trough
			_add_box(root_n, Vector3(0.62, 0.68, 0.62), Vector3(-0.18, 0.46, 0.18), mat_dark_oak)
			_add_box(root_n, Vector3(0.76, 0.26, 0.36), Vector3(-0.18, 0.92, 0.18), mat_iron)
			_add_box(root_n, Vector3(0.32, 0.16, 0.22), Vector3(0.30, 0.96, 0.18), mat_steel)
			_add_box(root_n, Vector3(0.56, 0.44, 0.56), Vector3(0.78, 0.34, 0.30), mat_dark_oak)
			_add_box(root_n, Vector3(0.44, 0.08, 0.44), Vector3(0.78, 0.54, 0.30), mat_steel)
			_add_box(root_n, Vector3(0.84, 0.46, 0.42), Vector3(-0.78, 0.35, 0.44), mat_oak)
			_add_box(root_n, Vector3(0.70, 0.08, 0.30), Vector3(-0.78, 0.56, 0.44), mat_sand)
			_add_box(root_n, Vector3(0.24, 0.30, 0.24), Vector3(0.96, 2.38, -0.52), mat_lantern)

		"war_council_table":
			# Carved campaign dais + broad oak war map-table with splayed parchment map
			_add_box(root_n, Vector3(2.24, 0.16, 1.64), Vector3(0.0, 0.08, 0.0), mat_stone)
			_add_box(root_n, Vector3(0.22, 0.84, 0.22), Vector3(-0.78, 0.56, -0.46), mat_dark_oak)
			_add_box(root_n, Vector3(0.22, 0.84, 0.22), Vector3(0.78, 0.56, -0.46), mat_dark_oak)
			_add_box(root_n, Vector3(0.22, 0.84, 0.22), Vector3(-0.78, 0.56, 0.46), mat_dark_oak)
			_add_box(root_n, Vector3(0.22, 0.84, 0.22), Vector3(0.78, 0.56, 0.46), mat_dark_oak)
			_add_box(root_n, Vector3(1.92, 0.14, 1.24), Vector3(0.0, 1.02, 0.0), mat_oak)
			_add_box(root_n, Vector3(1.48, 0.04, 0.92), Vector3(0.0, 1.11, 0.0), mat_parchment)
			# Tactical formation tokens & brass rally horn on table
			_add_box(root_n, Vector3(0.18, 0.16, 0.12), Vector3(-0.36, 1.20, -0.10), mat_accent)
			_add_box(root_n, Vector3(0.18, 0.16, 0.12), Vector3(-0.14, 1.20, -0.10), mat_accent)
			_add_box(root_n, Vector3(0.18, 0.16, 0.12), Vector3(0.10, 1.20, 0.12), mat_iron)
			_add_box(root_n, Vector3(0.36, 0.12, 0.14), Vector3(0.46, 1.18, 0.16), mat_brass, Vector3(0, 24, 0))
			# Tall Sworn Retinue crimson-gold standard banner behind table
			_add_box(root_n, Vector3(0.12, 2.54, 0.12), Vector3(0.0, 1.35, -0.72), mat_iron)
			_add_box(root_n, Vector3(0.96, 0.10, 0.10), Vector3(0.0, 2.38, -0.72), mat_brass)
			_add_box(root_n, Vector3(0.84, 1.12, 0.06), Vector3(0.0, 1.80, -0.72), mat_cloth)
			_add_box(root_n, Vector3(0.28, 0.42, 0.08), Vector3(0.0, 1.88, -0.72), mat_brass)
			_add_box(root_n, Vector3(0.24, 0.28, 0.24), Vector3(0.0, 2.68, -0.72), mat_lantern)

		_: # hunters_trailhead
			# Moss-loam spoor inspection slab + ranger trailhead signpost + wind-vane
			_add_box(root_n, Vector3(1.88, 0.16, 1.48), Vector3(0.0, 0.08, 0.0), mat_dark_stone)
			_add_box(root_n, Vector3(1.56, 0.08, 1.16), Vector3(0.0, 0.18, 0.06), mat_sand)
			# Raised carved hoofprint & claw-track spoor stones
			_add_box(root_n, Vector3(0.28, 0.08, 0.28), Vector3(-0.34, 0.24, 0.12), mat_accent)
			_add_box(root_n, Vector3(0.28, 0.08, 0.28), Vector3(0.28, 0.24, -0.06), mat_brass)
			# Carved trailhead oak post with directional trail boards & antler crest
			_add_box(root_n, Vector3(0.22, 2.28, 0.22), Vector3(0.0, 1.24, -0.48), mat_oak)
			_add_box(root_n, Vector3(1.16, 0.20, 0.10), Vector3(0.24, 1.72, -0.44), mat_dark_oak)
			_add_box(root_n, Vector3(0.98, 0.18, 0.10), Vector3(-0.22, 1.42, -0.44), mat_oak)
			# Antler trophy silhouette + brass wind-scent vane
			_add_box(root_n, Vector3(0.42, 0.10, 0.08), Vector3(-0.26, 2.02, -0.48), mat_parchment, Vector3(0, 0, -28))
			_add_box(root_n, Vector3(0.42, 0.10, 0.08), Vector3(0.26, 2.02, -0.48), mat_parchment, Vector3(0, 0, 28))
			_add_box(root_n, Vector3(0.74, 0.08, 0.08), Vector3(0.0, 2.46, -0.48), mat_brass, Vector3(0, 45, 0))
			_add_box(root_n, Vector3(0.24, 0.28, 0.24), Vector3(0.0, 2.66, -0.48), mat_lantern)

	if DisplayServer.get_name() != "headless":
		var glow := OmniLight3D.new()
		glow.light_color = accent.lightened(0.35)
		glow.light_energy = 1.45 if st_id == "travellers_hearth" else 1.10
		glow.omni_range = 4.6
		glow.shadow_enabled = false
		glow.position = Vector3(0.0, 2.35, 0.0)
		root_n.add_child(glow)

		var lbl := Label3D.new()
		lbl.name = "ProximityBillboard"
		lbl.text = "%s\n[E] Approach" % String(rec["short_label"])
		lbl.font_size = 28
		lbl.pixel_size = 0.0042
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lbl.modulate = Color(0.99, 0.95, 0.84)
		lbl.outline_modulate = Color(0.07, 0.05, 0.04, 0.94)
		lbl.outline_size = 6
		lbl.position = Vector3(0.0, 2.75, 0.0)
		lbl.visible = false
		root_n.add_child(lbl)

	return root_n


## Keeps all 3D station billboards hidden by default; only reveals one within <= 3.0m when faced.
func update_proximity_labels(player_pos: Vector3, player_forward: Vector3 = Vector3.ZERO, max_dist_m: float = 3.0) -> void:
	var has_fwd := player_forward.length_squared() > 0.001
	var fwd_xz := Vector2(player_forward.x, player_forward.z).normalized() if has_fwd else Vector2.ZERO
	for n: Node3D in _visual_nodes:
		if not is_instance_valid(n):
			continue
		var lbl := n.get_node_or_null("ProximityBillboard") as Label3D
		if lbl == null:
			continue
		if not player_pos.is_finite():
			lbl.visible = false
			continue
		var delta := Vector2(n.position.x - player_pos.x, n.position.z - player_pos.z)
		var dist := delta.length()
		var facing := true
		if has_fwd and dist > 0.05:
			facing = fwd_xz.dot(delta / dist) >= 0.35
		lbl.visible = (dist <= max_dist_m) and facing


# ==============================================================================
# Station Queries & Proximity Resolution
# ==============================================================================

func list_stations() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s: Dictionary in _stations:
		out.append(s.duplicate(true))
	return out


func station_count() -> int:
	return _stations.size()


func get_station(station_id: String) -> Dictionary:
	var key := station_id.strip_edges().to_lower()
	if not _by_id.has(key):
		return {}
	return (_by_id[key] as Dictionary).duplicate(true)


func find_nearest_station(world_pos: Vector3, max_dist_m: float = INTERACT_RADIUS_M) -> Dictionary:
	if not world_pos.is_finite():
		return {}
	var best: Dictionary = {}
	var best_d := max_dist_m
	for s: Dictionary in _stations:
		var wp: Vector3 = s["world_pos"] as Vector3
		var d := Vector2(world_pos.x - wp.x, world_pos.z - wp.z).length()
		if d <= best_d:
			best_d = d
			best = s.duplicate(true)
			best["distance_m"] = d
	return best


func get_last_action_receipt() -> Dictionary:
	return _last_action_receipt.duplicate(true)


# ==============================================================================
# Per-Slot Simulator Initialization & Strict Multi-Player Isolation
# ==============================================================================

static func _sparring_dummy_slot(slot_id: int) -> int:
	return SPARRING_DUMMY_OFFSET + clampi(slot_id, 0, MAX_SLOT_ID)


static func _lock_id_for_slot(slot_id: int) -> String:
	return "valley_wardlock_s%d" % slot_id


static func _trap_id_for_slot(slot_id: int) -> String:
	return "valley_crossbow_s%d" % slot_id


func ensure_slot_initialized(slot_id: int) -> Dictionary:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	_ensure_simulators()
	if _slot_states.has(sid):
		return _slot_states[sid] as Dictionary
	var was_muted := AudioServer.is_bus_mute(0)

	var person_id := 1001 + sid
	if _session != null and _session.game_session != null and _session.game_session.slots != null:
		if _session.game_session.slots.is_active(sid):
			person_id = int(_session.game_session.slots.person_of(sid))

	# 1. CombatFeelDirector: register player slot + dedicated per-slot sparring pell dummy (zero cross-slot bleed!)
	var dummy_sid := _sparring_dummy_slot(sid)
	if not combat_sim.has_slot(sid):
		combat_sim.register_slot(sid, {
			"display_name": "Wayfarer",
			"weapon_family": "blade",
			"armour_material": "plate",
			"shield_material": "plate",
			"pos_x_mm": 0,
			"pos_z_mm": 0,
			"colour_blind_cues": "high_contrast_symbols",
		})
	if not combat_sim.has_slot(dummy_sid):
		combat_sim.register_slot(dummy_sid, {
			"display_name": "Captain's Pell Dummy",
			"weapon_family": "blade",
			"armour_material": "plate",
			"shield_material": "wood",
			"pos_x_mm": 1600,
			"pos_z_mm": 0,
			"colour_blind_cues": "high_contrast_symbols",
		})

	# 2. CampcraftHearthSim: register slot with seasoned oak, venison pantry & whetstone kit
	if campcraft_sim.get_slot_state(sid).is_empty():
		campcraft_sim.register_slot(sid, {
			"person_id": person_id,
			"display_name": "Traveller",
			"biome": "temperate",
			"weather": "clear",
			"tinder_moisture_milli": 120,
			"cook_skill_milli": 760,
			"blade_durability_milli": 64000,
			"blade_sharpness_milli": 900,
			"whetstone_uses": 16,
			"fuel_stock": {
				"green_wood": 4,
				"pine_deadfall": 6,
				"seasoned_oak": 16,
				"birch_charcoal": 6,
			},
			"pantry": {
				"venison": 12,
				"boar_meat": 6,
				"barley": 12,
				"herbs": 12,
				"salt": 12,
				"honey": 8,
				"wine": 4,
				"citrus": 6,
				"mushrooms": 12,
			},
		})
		campcraft_sim.pitch_shelter(sid, "stone_ring_hearth")

	# 3. LockpickTrapStealthSim: register slot + per-slot isolated 5-pin Treasury Wardlock & Tripwire Crossbow
	if stealth_sim.get_slot_state(sid).is_empty():
		stealth_sim.register_slot(sid, {
			"person_id": person_id,
			"display_name": "Apprentice",
			"pick_tier": "spring_steel",
			"spring_steel_count": 10,
			"iron_pick_count": 8,
			"lockpick_skill_milli": 720,
			"trap_disarm_skill_milli": 780,
			"perception_milli": 840,
			"pos_x_mm": 0,
			"pos_z_mm": 0,
		})
	var lid := _lock_id_for_slot(sid)
	if stealth_sim.get_lock_state(lid).is_empty():
		stealth_sim.add_lock(lid, "treasury_wardlock", 1200, 0, "Guild Master")
	var tid := _trap_id_for_slot(sid)
	if stealth_sim.get_trap_state(tid).is_empty():
		stealth_sim.add_trap(tid, "tripwire_crossbow", 1400, 0)

	# 4. HorsemanshipStablesSim: register slot + acquire Destrier Warhorse
	var mount_id := 0
	if not horsemanship_sim.has_slot(sid):
		horsemanship_sim.register_slot(sid, person_id, {
			"rider_name": "Wayfarer",
			"silver_coins": 320,
			"riding_skill_milli": 740,
			"supplies": {"oat_bag": 8, "sweet_apples": 6, "warm_bran_mash": 4, "curry_comb_uses": 24},
		})
		var m_res := horsemanship_sim.acquire_mount(sid, "destrier_warhorse", "Ironclad Destrier", {
			"shoe_type": "iron_shoes",
			"barding_tier": "mail_barding",
		})
		mount_id = int(m_res.get("mount_id", 0))
	else:
		mount_id = int(horsemanship_sim.get_slot_state(sid).get("active_mount_id", 0))

	# 5. CompanionRetinueSim: register slot + banner proximity
	retinue_sim.register_slot(sid, person_id)
	retinue_sim.set_war_banner_proximity(sid, true)

	# 6. WildlifeEcologySim: register hunter slot + seed fresh Red Stag & Dire Wolf spoor trails
	wildlife_sim.register_hunter_slot(sid, person_id, {"gore_level": "low", "colour_blind_cues": "shapes"})
	if wildlife_sim.get_slot_spoor_trails(sid).is_empty():
		wildlife_sim.spawn_spoor_trail(sid, "temperate_woodland", "red_deer", "hoofprint", {"heading_deg": 42, "freshness_milli": 960})
		wildlife_sim.spawn_spoor_trail(sid, "temperate_woodland", "dire_wolf_pack", "claw_bark", {"heading_deg": 215, "freshness_milli": 920})

	var slot_rec := {
		"slot_id": sid,
		"person_id": person_id,
		"mount_id": mount_id,
		"action_counts": {
			"sparring_ring": 0,
			"travellers_hearth": 0,
			"guild_strongbox": 0,
			"royal_stables": 0,
			"war_council_table": 0,
			"hunters_trailhead": 0,
		},
		"sparring_arc_idx": 0,
		"sparring_weapon_idx": 0,
		"formation_idx": 0,
		"spoor_toggle": 0,
		"lock_cycle": 0,
		"trap_cycle": 0,
		"last_summary_by_station": {},
		"last_badge_by_station": {},
		"last_cue_by_station": {},
		"last_scent_upwind_mm": 0,
		"last_scent_downwind_mm": 0,
		"last_foodweb_survey": {},
		"last_sparring_outcome": "",
		"last_sparring_sparks": 0,
	}
	_slot_states[sid] = slot_rec
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)
	return slot_rec


func get_slot_summary(slot_id: int) -> Dictionary:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	if not _slot_states.has(sid):
		return {}
	return (_slot_states[sid] as Dictionary).duplicate(true)


# ==============================================================================
# Live Interactive Station Actions (Mutate Simulators + 146-SFX Audio + NoticeFeed)
# ==============================================================================

func perform_station_action(station_id: String, action_id: String, slot_id: int = -1, opts: Dictionary = {}) -> Dictionary:
	var sid := default_slot if slot_id < 0 else clampi(slot_id, 0, MAX_SLOT_ID)
	var st_id := station_id.strip_edges().to_lower()
	var act_id := action_id.strip_edges().to_lower()
	if not _by_id.has(st_id):
		return {"ok": false, "error": "unknown_station:" + station_id}

	var was_muted := AudioServer.is_bus_mute(0)
	var slot_rec := ensure_slot_initialized(sid)
	var result: Dictionary = {}
	var primary_cue := "ui_notice_chime"
	var badge_text := ""
	var detail_text := ""
	var notice_line := ""

	match st_id:
		"sparring_ring":
			result = _exec_sparring_action(sid, slot_rec, act_id, opts)
		"travellers_hearth":
			result = _exec_hearth_action(sid, slot_rec, act_id, opts)
		"guild_strongbox":
			result = _exec_strongbox_action(sid, slot_rec, act_id, opts)
		"royal_stables":
			result = _exec_stables_action(sid, slot_rec, act_id, opts)
		"war_council_table":
			result = _exec_war_council_action(sid, slot_rec, act_id, opts)
		"hunters_trailhead":
			result = _exec_trailhead_action(sid, slot_rec, act_id, opts)
		_:
			return {"ok": false, "error": "unsupported_station:" + st_id}

	if not bool(result.get("ok", false)):
		if was_muted or DisplayServer.get_name() == "headless":
			AudioServer.set_bus_mute(0, true)
		return result

	primary_cue = String(result.get("audio_cue", "ui_notice_chime"))
	badge_text = String(result.get("badge", st_id.to_upper()))
	detail_text = String(result.get("detail", ""))
	notice_line = String(result.get("notice_line", "%s — %s" % [badge_text, detail_text]))

	var counts: Dictionary = slot_rec["action_counts"]
	counts[st_id] = int(counts.get(st_id, 0)) + 1
	_total_actions += 1
	(slot_rec["last_summary_by_station"] as Dictionary)[st_id] = detail_text
	(slot_rec["last_badge_by_station"] as Dictionary)[st_id] = badge_text
	(slot_rec["last_cue_by_station"] as Dictionary)[st_id] = primary_cue

	# 1. Dispatch real on-disk 146-SFX MP3 audio + CaptionStrip entry via SoundBank (headless mute safe!)
	var audio_receipt := _dispatch_station_audio(sid, primary_cue, notice_line)
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)

	# 2. Push structured entry to canonical NoticeFeed + poll NoticeToastBar (strictly per-slot isolated!)
	var notice_receipt := _dispatch_station_notice(sid, st_id, notice_line)

	var receipt := {
		"ok": true,
		"slot_id": sid,
		"station_id": st_id,
		"action_id": act_id,
		"badge": badge_text,
		"detail": detail_text,
		"notice_line": notice_line,
		"audio_cue": primary_cue,
		"audio_receipt": audio_receipt,
		"notice_receipt": notice_receipt,
		"sim_result": result.get("sim_result", {}),
		"station_action_count": int(counts[st_id]),
		"total_actions": _total_actions,
	}
	_last_action_receipt = receipt.duplicate(true)
	station_action_executed.emit(sid, st_id, act_id, receipt)

	if _modal_open and _active_station_id == st_id and _active_slot_id == sid:
		_refresh_modal()

	return receipt


func _calm_combat_pair(sid: int, dummy_sid: int) -> void:
	for _step in 45:
		var ps := combat_sim.get_slot_state(sid)
		var ds := combat_sim.get_slot_state(dummy_sid)
		var p_busy: bool = int(ps.get("hitstop_ticks", 0)) > 0 or int(ps.get("stagger_ticks", 0)) > 0 \
			or int(ps.get("guard_break_ticks", 0)) > 0 or bool((ps.get("telegraph", {}) as Dictionary).get("active", false)) \
			or int(ps.get("stamina_milli", 0)) < 35000
		var d_busy: bool = int(ds.get("hitstop_ticks", 0)) > 0 or int(ds.get("stagger_ticks", 0)) > 0 \
			or int(ds.get("guard_break_ticks", 0)) > 0 or bool((ds.get("telegraph", {}) as Dictionary).get("active", false)) \
			or int(ds.get("stamina_milli", 0)) < 35000
		if not p_busy and not d_busy:
			break
		combat_sim.step_slot(sid, 4)
		combat_sim.step_slot(dummy_sid, 4)


func _exec_sparring_action(sid: int, slot_rec: Dictionary, act_id: String, _opts: Dictionary) -> Dictionary:
	var dummy_sid := _sparring_dummy_slot(sid)
	match act_id:
		"perfect_parry":
			_calm_combat_pair(sid, dummy_sid)
			var arc_idx := int(slot_rec["sparring_arc_idx"]) % SPARRING_ARCS.size()
			var arc := SPARRING_ARCS[arc_idx]
			slot_rec["sparring_arc_idx"] = arc_idx + 1
			combat_sim.begin_telegraph(dummy_sid, arc)
			combat_sim.raise_guard(sid, arc, true)
			var clash := combat_sim.resolve_clash(dummy_sid, sid, {"auto_advance_to_active": true})
			var outcome := String(clash.get("outcome", "PERFECT_PARRY"))
			var vfx: Dictionary = clash.get("vfx", {}) as Dictionary
			var sparks := int(vfx.get("spark_count", 14))
			var hitstop := int(clash.get("hitstop_ticks", 8))
			var glyph := String((CombatFeelDirector.TELEGRAPH_SPECS[arc] as Dictionary)["shape_glyph"])
			slot_rec["last_sparring_outcome"] = outcome
			slot_rec["last_sparring_sparks"] = sparks
			var detail := "%s (%s) parried! Riposte window open · %d golden sparks · %dt hit-stop" % [
				arc, glyph, sparks, hitstop,
			]
			return {
				"ok": bool(clash.get("ok", false)) and outcome == "PERFECT_PARRY",
				"audio_cue": "combat_parry",
				"badge": "PERFECT PARRY!",
				"detail": detail,
				"notice_line": "Sparring Ring: PERFECT PARRY! (%s) — %d sparks, riposte staggered!" % [arc, sparks],
				"sim_result": clash,
			}

		"riposte_strike":
			# Keep dummy staggered/exposed if player just parried; clear player hit-stop cleanly first.
			for _i in 16:
				var ps := combat_sim.get_slot_state(sid)
				if int(ps.get("hitstop_ticks", 0)) <= 0 and not bool((ps.get("telegraph", {}) as Dictionary).get("active", false)):
					break
				combat_sim.step_slot(sid, 2)
			combat_sim.lower_guard(dummy_sid)
			var t_res := combat_sim.begin_telegraph(sid, "THRUST", {"is_crit": true})
			if not bool(t_res.get("ok", false)):
				_calm_combat_pair(sid, dummy_sid)
				combat_sim.begin_telegraph(sid, "THRUST", {"is_crit": true})
			var clash := combat_sim.resolve_clash(sid, dummy_sid, {"auto_advance_to_active": true})
			var outcome := String(clash.get("outcome", "RIPOSTE_STRIKE"))
			var dmg := int(clash.get("damage_milli", 0)) / 1000
			var kb := int(clash.get("knockback_mm_tick", 0))
			var sparks := int((clash.get("vfx", {}) as Dictionary).get("spark_count", 10))
			slot_rec["last_sparring_outcome"] = outcome
			slot_rec["last_sparring_sparks"] = sparks
			var detail := "%s landed for %d dmg · %d mm/t knockback · %d steel sparks" % [outcome, dmg, kb, sparks]
			return {
				"ok": bool(clash.get("ok", false)),
				"audio_cue": "clang_metal",
				"badge": outcome.replace("_", " "),
				"detail": detail,
				"notice_line": "Sparring Ring: %s — %d dmg, %d mm/t impulse!" % [outcome, dmg, kb],
				"sim_result": clash,
			}

		"directional_drill":
			_calm_combat_pair(sid, dummy_sid)
			var w_idx := (int(slot_rec["sparring_weapon_idx"]) + 1) % SPARRING_WEAPONS.size()
			slot_rec["sparring_weapon_idx"] = w_idx
			var wfam := SPARRING_WEAPONS[w_idx]
			var arc_idx := int(slot_rec["sparring_arc_idx"]) % SPARRING_ARCS.size()
			var arc := SPARRING_ARCS[arc_idx]
			slot_rec["sparring_arc_idx"] = arc_idx + 1
			combat_sim.set_slot_equipment(sid, wfam, "plate", "humanoid", "plate")
			combat_sim.begin_telegraph(sid, arc)
			var hud_desc := combat_sim.get_telegraph_hud_descriptor(sid, sid)
			var clash := combat_sim.resolve_clash(sid, dummy_sid, {"auto_advance_to_active": true})
			var outcome := String(clash.get("outcome", "DIRECT_HIT"))
			var sparks := int((clash.get("vfx", {}) as Dictionary).get("spark_count", 8))
			slot_rec["last_sparring_outcome"] = outcome
			slot_rec["last_sparring_sparks"] = sparks
			var detail := "Weapon %s · Arc %s [%s] -> %s (%d sparks)" % [
				wfam.to_upper(), arc, String(hud_desc.get("shape_glyph", "")), outcome, sparks,
			]
			return {
				"ok": bool(clash.get("ok", false)),
				"audio_cue": "clang_metal",
				"badge": "DRILL · %s" % wfam.to_upper(),
				"detail": detail,
				"notice_line": "Sparring Ring Drill: %s %s (%s) -> %s" % [wfam, arc, String(hud_desc.get("shape_glyph", "")), outcome],
				"sim_result": {"clash": clash, "hud_descriptor": hud_desc, "weapon_family": wfam},
			}
		_:
			return {"ok": false, "error": "unknown_sparring_action:" + act_id}


func _exec_hearth_action(sid: int, _slot_rec: Dictionary, act_id: String, _opts: Dictionary) -> Dictionary:
	var st := campcraft_sim.get_slot_state(sid)
	match act_id:
		"stoke_oak":
			var res: Dictionary
			var cue := "matter_ignite"
			if not bool(st.get("fire_lit", false)):
				res = campcraft_sim.ignite_fire(sid, "seasoned_oak", "flint_and_steel", 2)
				cue = "matter_ignite"
			else:
				res = campcraft_sim.stoke_fire(sid, "seasoned_oak", 1)
				cue = "fire_hearth"
			if not bool(res.get("ok", false)):
				return res
			var th: Dictionary = res.get("thermal", campcraft_sim.compute_thermal_balance(sid)) as Dictionary
			var temp_c := float(int(th.get("net_camp_temp_milli_c", 0))) / 1000.0
			var hrs := float(int(res.get("fire_hours_left_milli", 0))) / 1000.0
			var detail := "Seasoned Oak burning at %.1f°C (%s) · %.1fh fuel · low smoke %d%%" % [
				temp_c, String(th.get("exposure_status", "cozy")).to_upper(), hrs, int(res.get("smoke_plume_milli", 130)) / 10,
			]
			return {
				"ok": true,
				"audio_cue": cue,
				"badge": "HEARTH STOKED",
				"detail": detail,
				"notice_line": "Traveller's Hearth: Seasoned Oak stoked (%.1f°C, %.1fh fuel)." % [temp_c, hrs],
				"sim_result": res,
			}

		"brew_pottage":
			if not bool(st.get("fire_lit", false)):
				campcraft_sim.ignite_fire(sid, "seasoned_oak", "flint_and_steel", 2)
			var cook_res := campcraft_sim.cook_recipe(sid, "venison_pottage")
			if not bool(cook_res.get("ok", false)):
				return cook_res
			var meal: Dictionary = cook_res.get("meal", {}) as Dictionary
			var meal_id := int(meal.get("meal_id", 0))
			var eat_res := campcraft_sim.eat_meal(sid, meal_id)
			if not bool(eat_res.get("ok", false)):
				return eat_res
			var buffs: Dictionary = eat_res.get("buffs", {}) as Dictionary
			var w_c := float(int(buffs.get("warmth_milli_c", 0))) / 1000.0
			var stam_pct := int(buffs.get("stamina_buff_milli", 0)) / 10
			var mor_pct := int(buffs.get("morale_buff_milli", 0)) / 10
			var qual := String(meal.get("quality", "hearty")).to_upper()
			var detail := "Venison Pottage [%s] -> +%.1f°C warmth · +%d%% stamina · +%d%% morale" % [
				qual, w_c, stam_pct, mor_pct,
			]
			return {
				"ok": true,
				"audio_cue": "fire_hearth",
				"badge": "POTTAGE [%s]" % qual,
				"detail": detail,
				"notice_line": "Traveller's Hearth: Brewed %s Venison Pottage (+%.1f°C, +%d%% stamina)!" % [qual, w_c, stam_pct],
				"sim_result": {"cook": cook_res, "eat": eat_res},
			}

		"hone_whetstone":
			var h_res := campcraft_sim.hone_blade(sid)
			if not bool(h_res.get("ok", false)):
				return h_res
			var dur_pct := int(h_res.get("durability_after_milli", 0)) / 1000
			var sharp_m := int(h_res.get("sharpness_after_milli", 1000))
			var detail := "Blade honed on oiled whetstone -> %d%% durability · %d.%02dx edge" % [
				dur_pct, sharp_m / 1000, (sharp_m % 1000) / 10,
			]
			return {
				"ok": true,
				"audio_cue": "fire_hearth",
				"badge": "BLADE HONED",
				"detail": detail,
				"notice_line": "Traveller's Hearth: Broadsword honed (%d%% dur, %d.%02dx sharpness)." % [dur_pct, sharp_m / 1000, (sharp_m % 1000) / 10],
				"sim_result": h_res,
			}
		_:
			return {"ok": false, "error": "unknown_hearth_action:" + act_id}


func _exec_strongbox_action(sid: int, slot_rec: Dictionary, act_id: String, _opts: Dictionary) -> Dictionary:
	var lid := _lock_id_for_slot(sid)
	var tid := _trap_id_for_slot(sid)
	match act_id:
		"pick_wardlock_pin":
			var lk := stealth_sim.get_lock_state(lid)
			if lk.is_empty() or bool(lk.get("unlocked", false)):
				slot_rec["lock_cycle"] = int(slot_rec["lock_cycle"]) + 1
				stealth_sim.add_lock(lid, "treasury_wardlock", 1200, 0, "Guild Practice #%d" % int(slot_rec["lock_cycle"]))
				lk = stealth_sim.get_lock_state(lid)
			var pins: Array = lk.get("pins", []) as Array
			var pidx := clampi(int(lk.get("active_pin_index", 0)), 0, maxi(0, pins.size() - 1))
			var pin: Dictionary = pins[pidx] as Dictionary
			var sweet_mdeg := int(pin.get("sweet_spot_mdeg", 90000))
			var ideal_torque := int((LockpickTrapStealthSim.LOCK_TIERS["treasury_wardlock"] as Dictionary)["ideal_torque_milli"])
			var res := stealth_sim.apply_lockpick_tension(sid, lid, sweet_mdeg, ideal_torque)
			if not bool(res.get("ok", false)):
				return res
			var outcome := String(res.get("outcome", "SET_PIN"))
			var pset := int(res.get("pins_set", pidx + 1))
			var pcnt := int(res.get("pin_count", pins.size()))
			var cue := "ui_coin_clink"
			var detail := "%s (%d/%d pins set · shear %.1f° · torque %d)" % [
				outcome, pset, pcnt, float(sweet_mdeg) / 1000.0, ideal_torque,
			]
			return {
				"ok": true,
				"audio_cue": cue,
				"badge": "UNLOCKED!" if outcome == "UNLOCKED" else "PIN %d/%d SET" % [pset, pcnt],
				"detail": detail,
				"notice_line": "Guild Strongbox: %s (%d/%d Treasury Wardlock pins)." % [outcome, pset, pcnt],
				"sim_result": res,
			}

		"test_spool_tension":
			var lk := stealth_sim.get_lock_state(lid)
			if lk.is_empty() or bool(lk.get("unlocked", false)):
				slot_rec["lock_cycle"] = int(slot_rec["lock_cycle"]) + 1
				stealth_sim.add_lock(lid, "treasury_wardlock", 1200, 0, "Guild Practice #%d" % int(slot_rec["lock_cycle"]))
				lk = stealth_sim.get_lock_state(lid)
			var pins: Array = lk.get("pins", []) as Array
			var pidx := clampi(int(lk.get("active_pin_index", 0)), 0, maxi(0, pins.size() - 1))
			var pin: Dictionary = pins[pidx] as Dictionary
			var sweet_mdeg := int(pin.get("sweet_spot_mdeg", 90000))
			# Probe outside shear window so spool tension / bind stress is cleanly felt!
			var off_angle := clampi(sweet_mdeg + 19500, 5000, 175000)
			var res := stealth_sim.apply_lockpick_tension(sid, lid, off_angle, 710)
			if not bool(res.get("ok", false)):
				return res
			var outcome := String(res.get("outcome", "FALSE_SET"))
			var dur := int(res.get("durability_milli", 0))
			var detail := "Tension probe -> %s on pin %d (pick durability %d)" % [outcome, pidx + 1, dur]
			return {
				"ok": true,
				"audio_cue": "door_locked",
				"badge": outcome.replace("_", " "),
				"detail": detail,
				"notice_line": "Guild Strongbox: Tension probe triggered %s (dur %d)." % [outcome, dur],
				"sim_result": res,
			}

		"disarm_crossbow_trap":
			var tr := stealth_sim.get_trap_state(tid)
			if tr.is_empty() or String(tr.get("state", "")) != "armed":
				slot_rec["trap_cycle"] = int(slot_rec["trap_cycle"]) + 1
				stealth_sim.add_trap(tid, "tripwire_crossbow", 1400, 0)
				tr = stealth_sim.get_trap_state(tid)
			var det := stealth_sim.detect_trap(sid, tid)
			var req := maxi(1, int(tr.get("steps_required", 2)))
			var last_step: Dictionary = {}
			for _st in req:
				last_step = stealth_sim.attempt_trap_disarm_step(sid, tid, {"tool_bonus_milli": 200})
				if String(last_step.get("outcome", "")) == "DISARMED_SALVAGED":
					break
			var salv := String(last_step.get("salvaged_item", "bowstring_coil"))
			var scnt := int(last_step.get("salvaged_count", 1))
			var detail := "Tripwire Crossbow disarmed (glyph %s) · Salvaged %s (x%d)" % [
				String(det.get("glyph_id", "warning_triangle_trap")), salv, scnt,
			]
			return {
				"ok": bool(last_step.get("ok", false)) and String(last_step.get("outcome", "")) == "DISARMED_SALVAGED",
				"audio_cue": "ui_coin_clink",
				"badge": "TRAP DISARMED",
				"detail": detail,
				"notice_line": "Guild Strongbox: Rigged Crossbow disarmed — salvaged %s (x%d)!" % [salv, scnt],
				"sim_result": {"detect": det, "disarm": last_step},
			}
		_:
			return {"ok": false, "error": "unknown_strongbox_action:" + act_id}


func _exec_stables_action(sid: int, slot_rec: Dictionary, act_id: String, _opts: Dictionary) -> Dictionary:
	var mid := int(slot_rec.get("mount_id", 0))
	if mid == 0:
		mid = int(horsemanship_sim.get_slot_state(sid).get("active_mount_id", 0))
		slot_rec["mount_id"] = mid
	match act_id:
		"groom_destrier":
			var res := horsemanship_sim.groom_mount(sid, mid)
			if not bool(res.get("ok", false)):
				return res
			var b_after := int(res.get("bond_after_milli", 0)) / 10
			var tier := String(res.get("bond_tier", "steadied")).replace("_", " ").capitalize()
			var sheen := int(res.get("coat_sheen_milli", 0)) / 10
			var detail := "Destrier groomed · Bond %d%% (%s) · Coat Sheen %d%%" % [b_after, tier, sheen]
			return {
				"ok": true,
				"audio_cue": "step_dirt_1",
				"badge": "BOND %d%%" % b_after,
				"detail": detail,
				"notice_line": "Royal Stables: Groomed Destrier — Bond %d%% (%s)!" % [b_after, tier],
				"sim_result": res,
			}

		"fit_winter_calkins":
			var res := horsemanship_sim.farrier_hot_shoe(sid, mid, "winter_calkin_shoes")
			if not bool(res.get("ok", false)):
				return res
			var dur := int(res.get("shoe_durability_milli", 1350))
			var spent := int(res.get("silver_spent", 24))
			var rem := int(res.get("silver_remaining", 0))
			var detail := "Hot-shod Winter Calkin Shoes (dur %d · +270 snow/mud grip · %d silver left)" % [dur, rem]
			return {
				"ok": true,
				"audio_cue": "clang_metal",
				"badge": "CALKINS FITTED",
				"detail": detail,
				"notice_line": "Royal Stables: Farrier fitted Winter Calkin Shoes (-%d silver, dur %d)." % [spent, dur],
				"sim_result": res,
			}

		"test_charge_gait":
			var res := horsemanship_sim.execute_couched_lance_charge(sid, mid, "dirt_track", 600)
			if not bool(res.get("ok", false)):
				return res
			var spd := float(int(res.get("charge_speed_milli_mps", 0))) / 1000.0
			var kj := float(int(res.get("shock_power_milli_j", 0))) / 1000000.0
			var defl := int(res.get("barding_deflection_milli", 0)) / 10
			var detail := "Couched Lance Charge: %.1f m/s · %.1f kJ shock · %d%% barding deflection" % [spd, kj, defl]
			return {
				"ok": true,
				"audio_cue": "step_dirt_1",
				"badge": "CHARGE %.1f kJ" % kj,
				"detail": detail,
				"notice_line": "Royal Stables: Destrier charged at %.1f m/s (%.1f kJ shock impact)!" % [spd, kj],
				"sim_result": res,
			}
		_:
			return {"ok": false, "error": "unknown_stables_action:" + act_id}


func _exec_war_council_action(sid: int, slot_rec: Dictionary, act_id: String, opts: Dictionary) -> Dictionary:
	match act_id:
		"cycle_formation":
			var target_form := String(opts.get("formation_id", "")).strip_edges().to_lower()
			if target_form == "" or not (target_form in CompanionRetinueSim.FORMATION_ORDER):
				var next_i := (int(slot_rec["formation_idx"]) + 1) % FORMATION_CYCLE.size()
				slot_rec["formation_idx"] = next_i
				target_form = FORMATION_CYCLE[next_i]
			var res := retinue_sim.set_formation(sid, target_form)
			if not bool(res.get("ok", false)):
				return res
			var scode := String(res.get("short_code", target_form.to_upper()))
			var fdef := int(res.get("frontal_defence_milli", 1000)) / 10
			var cshk := int(res.get("charge_shock_milli", 1000)) / 10
			var badge_tok := String(res.get("emblem_badge", "[#]"))
			var detail := "%s %s active · Frontal Guard %d%% · Charge Shock %d%%" % [badge_tok, scode, fdef, cshk]
			return {
				"ok": true,
				"audio_cue": "ui_notice_chime",
				"badge": scode,
				"detail": detail,
				"notice_line": "War Council: Retinue shifted to %s (Guard %d%%, Shock %d%%)." % [scode, fdef, cshk],
				"sim_result": res,
			}

		"sound_rally_horn":
			var res := retinue_sim.restore_morale(sid, "rally_horn")
			if not bool(res.get("ok", false)):
				return res
			var m_after := int(res.get("morale_after", 0)) / 1000
			var m_state := String(res.get("state_after", "steady")).to_upper()
			var gain := int(res.get("gain_milli", 0)) / 1000
			var detail := "Brass Rally Horn sounded -> Battle Morale %d%% [%s] (+%d%%)" % [m_after, m_state, gain]
			return {
				"ok": true,
				"audio_cue": "ui_notice_chime",
				"badge": "MORALE %d%%" % m_after,
				"detail": detail,
				"notice_line": "War Council: Rally Horn lifted Retinue Morale to %d%% (%s)!" % [m_after, m_state],
				"sim_result": res,
			}

		"campfire_banter":
			var res := retinue_sim.trigger_campfire_banter(sid)
			if not bool(res.get("ok", false)):
				return res
			var topic := String(res.get("topic", "Campfire Council"))
			var lines: Array = res.get("lines", []) as Array
			var quote := ""
			if not lines.is_empty() and lines[0] is Dictionary:
				var l0: Dictionary = lines[0] as Dictionary
				quote = "%s: \"%s\"" % [String(l0.get("speaker", "Retinue")), String(l0.get("text", "")).substr(0, 72)]
			var detail := "%s (%d lines) · %s" % [topic, lines.size(), quote]
			return {
				"ok": true,
				"audio_cue": "ui_notice_chime",
				"badge": "COUNCIL BANTER",
				"detail": detail,
				"notice_line": "War Council Banter: %s (%d lines)." % [topic, lines.size()],
				"sim_result": res,
			}
		_:
			return {"ok": false, "error": "unknown_war_council_action:" + act_id}


func _exec_trailhead_action(sid: int, slot_rec: Dictionary, act_id: String, _opts: Dictionary) -> Dictionary:
	match act_id:
		"inspect_spoor":
			var toggle := int(slot_rec["spoor_toggle"])
			slot_rec["spoor_toggle"] = toggle + 1
			var sp_id := "red_deer" if (toggle % 2 == 0) else "dire_wolf_pack"
			var raw_kind := "hoofprint" if (toggle % 2 == 0) else "claw_bark"
			var spawned := wildlife_sim.spawn_spoor_trail(sid, "temperate_woodland", sp_id, raw_kind, {
				"heading_deg": (45 + toggle * 37) % 360,
				"freshness_milli": 960,
			})
			var tid := int(spawned.get("trail_id", 0))
			var insp := wildlife_sim.inspect_spoor_for_slot(sid, tid)
			if not bool(insp.get("ok", false)):
				return insp
			var detail := "%s · %s [%s %s] · Fresh %d%% · Conf %d%%" % [
				String(insp.get("species_name", sp_id)),
				String(insp.get("label", raw_kind)),
				String(insp.get("shape_glyph", "")),
				String(insp.get("badge_token", "")),
				int(insp.get("freshness_milli", 0)) / 10,
				int(insp.get("id_confidence_milli", 0)) / 10,
			]
			return {
				"ok": true,
				"audio_cue": "step_grass",
				"badge": "SPOOR · %s" % String(insp.get("badge_token", "^V")),
				"detail": detail,
				"notice_line": "Hunter's Trailhead: Inspected %s %s (%s)." % [
					String(insp.get("species_name", sp_id)),
					String(insp.get("label", raw_kind)),
					String(insp.get("shape_glyph", "")),
				],
				"sim_result": insp,
			}

		"check_wind_scent":
			var w_deg := wildlife_sim.wind_dir_deg
			var up := wildlife_sim.compute_scent_detection_mm("red_deer", w_deg, sid)
			var dn := wildlife_sim.compute_scent_detection_mm("dire_wolf_pack", (w_deg + 180) % 360, sid)
			var up_mm := int(up.get("detection_distance_mm", 0))
			var dn_mm := int(dn.get("detection_distance_mm", 0))
			slot_rec["last_scent_upwind_mm"] = up_mm
			slot_rec["last_scent_downwind_mm"] = dn_mm
			var detail := "Wind %d° -> Upwind Stag %.1fm vs Downwind Wolf %.1fm (stealth advantage)" % [
				w_deg, float(up_mm) / 1000.0, float(dn_mm) / 1000.0,
			]
			return {
				"ok": true,
				"audio_cue": "step_grass",
				"badge": "SCENT %.1fm/%.1fm" % [float(up_mm) / 1000.0, float(dn_mm) / 1000.0],
				"detail": detail,
				"notice_line": "Hunter's Trailhead: Wind %d° — Upwind %.1fm, Downwind %.1fm." % [w_deg, float(up_mm) / 1000.0, float(dn_mm) / 1000.0],
				"sim_result": {"upwind": up, "downwind": dn},
			}

		"survey_food_web":
			var bstate := wildlife_sim.get_biome_state("temperate_woodland")
			var ambush := wildlife_sim.compute_ambush_profile("temperate_woodland")
			var herb := int(bstate.get("herbivore_pop", 0)) / 1000
			var pred := int(bstate.get("predator_pop", 0)) / 1000
			var raid_pct := int(bstate.get("road_raid_pressure", 0)) / 1000
			var amb_pct := int(ambush.get("ambush_odds_milli", 0)) / 10
			var survey := {
				"herbivore_heads": herb,
				"predator_heads": pred,
				"raid_pressure_pct": raid_pct,
				"ambush_odds_pct": amb_pct,
				"forage_pct": int(bstate.get("forage_stock", 0)) / 1000,
			}
			slot_rec["last_foodweb_survey"] = survey
			var detail := "Woodland Web: %d Herbivores · %d Predators · Raid Pressure %d%% · Ambush %d%%" % [
				herb, pred, raid_pct, amb_pct,
			]
			return {
				"ok": true,
				"audio_cue": "step_grass",
				"badge": "RAID RISK %d%%" % raid_pct,
				"detail": detail,
				"notice_line": "Hunter's Trailhead: Woodland Food-Web — %d prey, %d wolves, %d%% raid risk." % [herb, pred, raid_pct],
				"sim_result": {"biome_state": bstate, "ambush": ambush, "survey": survey},
			}
		_:
			return {"ok": false, "error": "unknown_trailhead_action:" + act_id}


func _dispatch_station_audio(slot_id: int, cue_id: String, caption_text: String) -> Dictionary:
	var was_muted := AudioServer.is_bus_mute(0)
	var receipt: Dictionary = {"ok": false, "cue": cue_id, "source": "none"}
	if _sound_bank != null and is_instance_valid(_sound_bank):
		receipt = _sound_bank.play_ui(
			StringName(cue_id),
			world_seed + _total_actions,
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


func _dispatch_station_notice(slot_id: int, station_id: String, notice_line: String) -> Dictionary:
	if _session == null or _session.notice_feed == null:
		return {"ok": false, "reason": "no_notice_feed"}
	var nf := _session.notice_feed
	if not nf.has_slot(slot_id):
		nf.register_slot(slot_id)
	var cur_tick := 1440
	if _session.chronicle != null and _session.chronicle.has_method(&"get_tick"):
		cur_tick = int(_session.chronicle.call(&"get_tick"))
	var res := nf.push_event(slot_id, "TechniqueLearned", {
		"tick": cur_tick,
		"settlement_id": _session.active_settlement_id,
		"player_settlement_id": _session.active_settlement_id,
		"in_settlement": true,
		"is_actor": true,
		"toast_when_override": true,
		"station_id": station_id,
		"text": notice_line,
	})
	if slot_id == default_slot and _orchestrator != null and _orchestrator.notice_toast_bar != null:
		_orchestrator.notice_toast_bar.poll(cur_tick * 1000 + _total_actions * 5000)
	return res


# ==============================================================================
# Interactive UiSkin Activity Modal (CanvasLayer — Strictly Upright & WCAG AA)
# ==============================================================================

func is_modal_open() -> bool:
	return _modal_open and _modal_layer != null and is_instance_valid(_modal_layer) and _modal_layer.visible


func active_station_id() -> String:
	return _active_station_id if is_modal_open() else ""


func active_slot_id() -> int:
	return _active_slot_id


func open_station(station_id: String, slot_id: int = -1, skin_override: String = "") -> Dictionary:
	var st_id := station_id.strip_edges().to_lower()
	if not _by_id.has(st_id):
		return {"ok": false, "error": "unknown_station:" + station_id}
	var sid := default_slot if slot_id < 0 else clampi(slot_id, 0, MAX_SLOT_ID)
	ensure_slot_initialized(sid)
	_ensure_modal_built()

	if skin_override.strip_edges() != "":
		_modal_skin_id = skin_override.strip_edges().to_lower()
	elif _session != null:
		var cult := _session.settlement_culture(_session.active_settlement_id)
		if cult != "":
			_modal_skin_id = cult

	_active_station_id = st_id
	_active_slot_id = sid
	_modal_open = true
	_apply_modal_theme()
	_refresh_modal()
	if _modal_layer != null:
		_modal_layer.visible = true

	var open_audio := _dispatch_station_audio(sid, "ui_panel_open", "")
	station_opened.emit(sid, st_id)
	return {
		"ok": true,
		"station_id": st_id,
		"slot_id": sid,
		"title": String((_by_id[st_id] as Dictionary)["title"]),
		"audio_receipt": open_audio,
	}


func close_station(play_foley: bool = false) -> Dictionary:
	var prev_id := _active_station_id
	var prev_slot := _active_slot_id
	if not _modal_open:
		return {"ok": true, "was_open": false}
	_modal_open = false
	_active_station_id = ""
	if _modal_layer != null and is_instance_valid(_modal_layer):
		_modal_layer.visible = false
	if play_foley:
		_dispatch_station_audio(prev_slot, "ui_panel_close", "")
	station_closed.emit(prev_slot, prev_id)
	return {"ok": true, "was_open": true, "station_id": prev_id, "slot_id": prev_slot}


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


func _unhandled_input(event: InputEvent) -> void:
	if not is_modal_open():
		return
	var want_close := (InputMap.has_action(&"menu_back") and event.is_action_pressed(&"menu_back")) \
		or (InputMap.has_action(&"pause") and event.is_action_pressed(&"pause"))
	if want_close:
		close_station(true)
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _ensure_modal_built() -> void:
	if _modal_layer != null and is_instance_valid(_modal_layer):
		return

	_modal_layer = CanvasLayer.new()
	_modal_layer.name = "ValleyActivityStationModal"
	_modal_layer.layer = 28
	_modal_layer.visible = false
	add_child(_modal_layer)

	_modal_panel = PanelContainer.new()
	_modal_panel.name = "ActivityStationPanel"
	_modal_panel.rotation = 0.0
	_modal_layer.add_child(_modal_panel)

	var root_vb := VBoxContainer.new()
	root_vb.name = "StationRootColumn"
	root_vb.add_theme_constant_override(&"separation", 8)
	root_vb.rotation = 0.0
	_modal_panel.add_child(root_vb)

	# Header bar: Eyebrow + Close button
	var hdr_top := HBoxContainer.new()
	hdr_top.add_theme_constant_override(&"separation", 8)
	hdr_top.rotation = 0.0
	root_vb.add_child(hdr_top)

	_modal_eyebrow = Label.new()
	_modal_eyebrow.name = "StationEyebrowLabel"
	_modal_eyebrow.text = "VILLAGE GREEN"
	_modal_eyebrow.theme_type_variation = &"SectionLabel"
	_modal_eyebrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_eyebrow.rotation = 0.0
	hdr_top.add_child(_modal_eyebrow)

	_modal_close_btn = Button.new()
	_modal_close_btn.name = "CloseStationButton"
	_modal_close_btn.text = "Close [Esc]"
	_modal_close_btn.custom_minimum_size = Vector2(104.0, 26.0)
	_modal_close_btn.add_theme_font_size_override(&"font_size", 12)
	_modal_close_btn.rotation = 0.0
	_modal_close_btn.pressed.connect(func() -> void: close_station(true))
	hdr_top.add_child(_modal_close_btn)

	_modal_title = Label.new()
	_modal_title.name = "StationTitleLabel"
	_modal_title.text = "Activity Station"
	_modal_title.theme_type_variation = &"TitleLabel"
	_modal_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_title.rotation = 0.0
	root_vb.add_child(_modal_title)

	_modal_subtitle = Label.new()
	_modal_subtitle.name = "StationSimSubtitleLabel"
	_modal_subtitle.text = ""
	_modal_subtitle.theme_type_variation = &"SubtitleLabel"
	_modal_subtitle.rotation = 0.0
	root_vb.add_child(_modal_subtitle)

	_modal_motto = Label.new()
	_modal_motto.name = "StationMottoLabel"
	_modal_motto.text = ""
	_modal_motto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_motto.rotation = 0.0
	root_vb.add_child(_modal_motto)

	# 6-Station quick switcher strip (2 rows of 3)
	var tab_grid := GridContainer.new()
	tab_grid.name = "StationSwitcherGrid"
	tab_grid.columns = 3
	tab_grid.add_theme_constant_override(&"h_separation", 6)
	tab_grid.add_theme_constant_override(&"v_separation", 5)
	tab_grid.rotation = 0.0
	root_vb.add_child(tab_grid)

	_station_tab_buttons.clear()
	for spec: Dictionary in STATION_SPECS:
		var sid_k := String(spec["id"])
		var tb := Button.new()
		tb.name = "Tab_%s" % sid_k
		tb.text = String(spec["short_label"])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0.0, 26.0)
		tb.clip_text = true
		tb.add_theme_font_size_override(&"font_size", 11)
		tb.rotation = 0.0
		tb.pressed.connect(func() -> void: open_station(sid_k, _active_slot_id))
		tab_grid.add_child(tb)
		_station_tab_buttons[sid_k] = tb

	var sep1 := HSeparator.new()
	sep1.rotation = 0.0
	root_vb.add_child(sep1)

	# Current Station Status (2x2 crisp cards)
	var tel_hdr := Label.new()
	tel_hdr.text = "CURRENT STATUS"
	tel_hdr.theme_type_variation = &"SectionLabel"
	tel_hdr.rotation = 0.0
	root_vb.add_child(tel_hdr)

	_telemetry_grid = GridContainer.new()
	_telemetry_grid.name = "StationTelemetryGrid"
	_telemetry_grid.columns = 2
	_telemetry_grid.add_theme_constant_override(&"h_separation", 8)
	_telemetry_grid.add_theme_constant_override(&"v_separation", 6)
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
		tsb.border_color = Color.html("#8c6f3e")
		tsb.set_border_width_all(1)
		tsb.border_width_left = 3
		tsb.set_corner_radius_all(3)
		tsb.content_margin_left = 10
		tsb.content_margin_right = 8
		tsb.content_margin_top = 6
		tsb.content_margin_bottom = 6
		tile.add_theme_stylebox_override(&"panel", tsb)

		var tvb := VBoxContainer.new()
		tvb.add_theme_constant_override(&"separation", 2)
		tvb.rotation = 0.0
		tile.add_child(tvb)

		var kl := Label.new()
		kl.text = "METRIC %d" % (i + 1)
		kl.theme_type_variation = &"SectionLabel"
		kl.add_theme_font_size_override(&"font_size", 11)
		kl.add_theme_color_override(&"font_color", Color.html("#e7c36a"))
		kl.rotation = 0.0
		tvb.add_child(kl)

		var vl := Label.new()
		vl.text = "--"
		vl.add_theme_font_size_override(&"font_size", 14)
		vl.add_theme_color_override(&"font_color", Color.html("#f4ecdc"))
		vl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vl.rotation = 0.0
		tvb.add_child(vl)

		_telemetry_grid.add_child(tile)
		_telemetry_labels.append({"card": tile, "sb": tsb, "k": kl, "v": vl})

	var sep2 := HSeparator.new()
	sep2.rotation = 0.0
	root_vb.add_child(sep2)

	# 3 Interactive Action Buttons
	var act_hdr := Label.new()
	act_hdr.text = "ACTIONS"
	act_hdr.theme_type_variation = &"SectionLabel"
	act_hdr.rotation = 0.0
	root_vb.add_child(act_hdr)

	_action_buttons.clear()
	_action_hints.clear()
	for i in 3:
		var avb := VBoxContainer.new()
		avb.add_theme_constant_override(&"separation", 2)
		avb.rotation = 0.0
		root_vb.add_child(avb)

		var btn := Button.new()
		btn.name = "StationActionButton%d" % i
		btn.text = "Action %d" % (i + 1)
		btn.custom_minimum_size = Vector2(0.0, 34.0)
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
		hlbl.name = "StationActionHint%d" % i
		hlbl.text = ""
		hlbl.theme_type_variation = &"SubtitleLabel"
		hlbl.add_theme_font_size_override(&"font_size", 12)
		hlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hlbl.rotation = 0.0
		avb.add_child(hlbl)
		_action_hints.append(hlbl)

	# Live Outcome & Audio/Caption Feed Box
	_feed_panel = PanelContainer.new()
	_feed_panel.name = "StationOutcomeFeed"
	_feed_panel.rotation = 0.0
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color.html("#191410")
	fsb.border_color = Color.html("#c49a48")
	fsb.set_border_width_all(2)
	fsb.set_corner_radius_all(4)
	fsb.content_margin_left = 12
	fsb.content_margin_right = 12
	fsb.content_margin_top = 8
	fsb.content_margin_bottom = 8
	_feed_panel.add_theme_stylebox_override(&"panel", fsb)
	root_vb.add_child(_feed_panel)

	var fvb := VBoxContainer.new()
	fvb.add_theme_constant_override(&"separation", 3)
	fvb.rotation = 0.0
	_feed_panel.add_child(fvb)

	_feed_badge_lbl = Label.new()
	_feed_badge_lbl.name = "StationOutcomeBadge"
	_feed_badge_lbl.text = "READY"
	_feed_badge_lbl.theme_type_variation = &"SectionLabel"
	_feed_badge_lbl.add_theme_font_size_override(&"font_size", 12)
	_feed_badge_lbl.add_theme_color_override(&"font_color", Color.html("#f4cf6b"))
	_feed_badge_lbl.rotation = 0.0
	fvb.add_child(_feed_badge_lbl)

	_feed_detail_lbl = Label.new()
	_feed_detail_lbl.name = "StationOutcomeDetail"
	_feed_detail_lbl.text = "Choose an activity above to drill, tend your gear, or take counsel."
	_feed_detail_lbl.add_theme_font_size_override(&"font_size", 13)
	_feed_detail_lbl.add_theme_color_override(&"font_color", Color.html("#f0e7d6"))
	_feed_detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feed_detail_lbl.rotation = 0.0
	fvb.add_child(_feed_detail_lbl)

	_feed_audio_lbl = Label.new()
	_feed_audio_lbl.name = "StationOutcomeAudio"
	_feed_audio_lbl.text = ""
	_feed_audio_lbl.visible = false
	_feed_audio_lbl.theme_type_variation = &"SubtitleLabel"
	_feed_audio_lbl.add_theme_font_size_override(&"font_size", 11)
	_feed_audio_lbl.add_theme_color_override(&"font_color", Color.html("#b5d69c"))
	_feed_audio_lbl.rotation = 0.0
	fvb.add_child(_feed_audio_lbl)

	_footer_lbl = Label.new()
	_footer_lbl.name = "StationFooterLabel"
	_footer_lbl.text = "E Interact · Esc Close"
	_footer_lbl.theme_type_variation = &"SubtitleLabel"
	_footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer_lbl.add_theme_font_size_override(&"font_size", 11)
	_footer_lbl.rotation = 0.0
	root_vb.add_child(_footer_lbl)

	_apply_modal_theme()


func _on_action_button_pressed(idx: int) -> void:
	if not is_modal_open() or not _by_id.has(_active_station_id):
		return
	var acts: Array = (_by_id[_active_station_id] as Dictionary).get("actions", []) as Array
	if idx < 0 or idx >= acts.size():
		return
	var act_id := String((acts[idx] as Dictionary).get("id", ""))
	if act_id != "":
		perform_station_action(_active_station_id, act_id, _active_slot_id)


func _on_viewport_resized() -> void:
	if _modal_panel != null and is_instance_valid(_modal_panel):
		_apply_modal_theme()


func _apply_modal_theme() -> void:
	if _modal_panel == null or not is_instance_valid(_modal_panel):
		return
	var vp := get_viewport()
	var vs := vp.get_visible_rect().size if vp != null else Vector2(1600.0, 900.0)
	if vs.x < 320.0 or vs.y < 240.0:
		vs = Vector2(1600.0, 900.0)
	var vh := int(round(vs.y))
	var resolved_skin := _SkinLib.resolve_skin_id("settlement", {"settlement_culture": _modal_skin_id})
	var th := _SkinLib.build_theme(resolved_skin, clampf(_text_scale, 0.85, 1.15), vh)
	_modal_panel.theme = th

	var panel_w := clampf(vs.x * 0.37, 540.0, 680.0)
	var margin_r := 28.0
	var margin_t := 54.0 if vs.y >= 880.0 else 24.0
	_modal_panel.custom_minimum_size = Vector2(panel_w, 0.0)
	_modal_panel.reset_size()
	var min_sz := _modal_panel.get_combined_minimum_size()
	var eff_w := minf(vs.x - 40.0, maxf(panel_w, min_sz.x))
	_modal_panel.custom_minimum_size = Vector2(eff_w, 0.0)
	_modal_panel.size = Vector2(eff_w, 0.0)
	_modal_panel.reset_size()
	var final_sz := _modal_panel.get_combined_minimum_size()
	var max_h := vs.y - margin_t - (144.0 if vs.y >= 980.0 else 24.0)
	_modal_panel.size = Vector2(eff_w, minf(max_h, final_sz.y))
	_modal_panel.position = Vector2(maxf(20.0, vs.x - eff_w - margin_r), margin_t)

	if _modal_title != null:
		_modal_title.add_theme_font_size_override(&"font_size", 22 if vh >= 900 else 19)
	if _modal_motto != null:
		_modal_motto.add_theme_font_size_override(&"font_size", 13)


func _build_telemetry_tiles(station_id: String, slot_id: int) -> Array[Dictionary]:
	var slot_rec := ensure_slot_initialized(slot_id)
	var act_cnt := int((slot_rec["action_counts"] as Dictionary).get(station_id, 0))
	match station_id:
		"sparring_ring":
			var ps := combat_sim.get_slot_state(slot_id)
			var ds := combat_sim.get_slot_state(_sparring_dummy_slot(slot_id))
			var sts: Dictionary = ps.get("stats", {}) as Dictionary
			var cur_arc := SPARRING_ARCS[int(slot_rec["sparring_arc_idx"]) % SPARRING_ARCS.size()]
			var glyph := String((CombatFeelDirector.TELEGRAPH_SPECS[cur_arc] as Dictionary)["shape_glyph"])
			return [
				{"k": "PERFECT PARRIES / RIPOSTES", "v": "%d Parries · %d Ripostes · %d Hits" % [int(sts.get("perfect_parries", 0)), int(sts.get("ripostes_landed", 0)), int(sts.get("hits_landed", 0))]},
				{"k": "WEAPON & GUARD ARC", "v": "%s · Next %s [%s]" % [String(ps.get("weapon_family", "blade")).capitalize(), cur_arc.capitalize(), glyph]},
				{"k": "STAMINA & PELL POISE", "v": "Stam %d%% · Pell Poise %d/%d" % [int(ps.get("stamina_milli", 0)) / 1000, int(ds.get("poise_milli", 0)) / 1000, int(ds.get("max_poise_milli", 60000)) / 1000]},
				{"k": "LAST CLASH & SPARKS", "v": "%s (%d sparks · %d drills)" % [String(slot_rec.get("last_sparring_outcome", "READY")), int(slot_rec.get("last_sparring_sparks", 0)), act_cnt]},
			]

		"travellers_hearth":
			var st := campcraft_sim.get_slot_state(slot_id)
			var th: Dictionary = st.get("thermal", {}) as Dictionary
			var buffs: Dictionary = st.get("buffs", {}) as Dictionary
			var gear: Dictionary = st.get("gear", {}) as Dictionary
			var stats: Dictionary = st.get("stats", {}) as Dictionary
			var fire_txt := "LIT (%.1fh)" % (float(int(st.get("fire_hours_left_milli", 0))) / 1000.0) if bool(st.get("fire_lit", false)) else "UNLIT"
			return [
				{"k": "HEARTH TEMP & STATUS", "v": "%.1f°C · %s · %s" % [float(int(th.get("net_camp_temp_milli_c", 0))) / 1000.0, String(th.get("exposure_status", "chilly")).to_upper(), fire_txt]},
				{"k": "ACTIVE STEW BUFFS", "v": "+%.1f°C Warmth · +%d%% Stam · +%d%% Morale" % [float(int(buffs.get("warmth_milli_c", 0))) / 1000.0, int(buffs.get("stamina_buff_milli", 0)) / 10, int(buffs.get("morale_buff_milli", 0)) / 10]},
				{"k": "BLADE & WHETSTONE", "v": "Dur %d%% · Edge %d.%02dx" % [int(gear.get("blade_durability_milli", 0)) / 1000, int(gear.get("blade_sharpness_milli", 1000)) / 1000, (int(gear.get("blade_sharpness_milli", 1000)) % 1000) / 10]},
				{"k": "CAULDRON & HEARTH LOG", "v": "%d Meals · %d Fires · %d Honed" % [int(stats.get("meals_cooked", 0)), int(stats.get("fires_lit", 0)), int(stats.get("gear_actions", 0))]},
			]

		"guild_strongbox":
			var sd := stealth_sim.get_slot_state(slot_id)
			var sts: Dictionary = sd.get("stats", {}) as Dictionary
			var lk := stealth_sim.get_lock_state(_lock_id_for_slot(slot_id))
			var tr := stealth_sim.get_trap_state(_trap_id_for_slot(slot_id))
			var salv: Dictionary = sd.get("salvage_inventory", {}) as Dictionary
			return [
				{"k": "5-PIN WARDLOCK STATUS", "v": "%d/%d Pins Set · %s" % [int(lk.get("active_pin_index", 0)), int(lk.get("pin_count", 5)), "UNLOCKED" if bool(lk.get("unlocked", false)) else "LOCKED"]},
				{"k": "SPRING-STEEL PICK", "v": "Dur %d/%d · False Sets %d" % [int(sd.get("pick_durability_milli", 0)), int(sd.get("pick_max_durability_milli", 3000)), int(sts.get("false_sets", 0))]},
				{"k": "CROSSBOW TRAP RIG", "v": "State: %s · Disarmed %d" % [String(tr.get("state", "armed")).to_upper(), int(sts.get("traps_disarmed", 0))]},
				{"k": "SALVAGED COMPONENTS", "v": "Bowstring Coils x%d · Pins Total %d" % [int(salv.get("bowstring_coil", 0)), int(sts.get("pins_set", 0))]},
			]

		"royal_stables":
			var ss := horsemanship_sim.get_slot_state(slot_id)
			var mid := int(slot_rec.get("mount_id", int(ss.get("active_mount_id", 0))))
			var m := horsemanship_sim.get_mount_state(slot_id, mid)
			var sts: Dictionary = ss.get("stats", {}) as Dictionary
			var lcr: Dictionary = ss.get("last_charge_report", {}) as Dictionary
			var kj := float(int(lcr.get("shock_power_milli_j", 0))) / 1000000.0
			return [
				{"k": "DESTRIER & BOND TIER", "v": "%s · %d%% (%s)" % [String(m.get("name", "Destrier")), int(m.get("bond_milli", 0)) / 10, String(m.get("bond_tier", "steadied")).replace("_", " ").capitalize()]},
				{"k": "FARRIER SHOES & HOOVES", "v": "%s · Dur %d" % [String(m.get("shoe_type", "iron_shoes")).replace("_", " ").capitalize(), int(m.get("shoe_durability_milli", 0))]},
				{"k": "CHARGE IMPACT & BARDING", "v": "%.1f kJ Shock · %d Charges · %s" % [kj, int(sts.get("charges_executed", 0)), String(m.get("barding_tier", "mail_barding")).replace("_", " ").capitalize()]},
				{"k": "STAMINA, LATHER & COIN", "v": "Stam %d%% · Lather %d%% · %d Silver" % [(int(m.get("stamina_milli", 0)) * 100) / maxi(1, int(m.get("stamina_max_milli", 1100))), int(m.get("lather_milli", 0)) / 10, int(ss.get("silver_coins", 0))]},
			]

		"war_council_table":
			var rs := retinue_sim.get_slot_state(slot_id)
			var tac := retinue_sim.compute_formation_tactics(slot_id)
			var pairs: Dictionary = rs.get("pair_rapport", {}) as Dictionary
			var banter_tot := 0
			for pk: Variant in pairs.keys():
				banter_tot += int((pairs[pk] as Dictionary).get("banter_count", 0))
			return [
				{"k": "ACTIVE FORMATION", "v": "%s %s (%d Sworn)" % [String(tac.get("emblem_badge", "[#]")), String(tac.get("short_code", "SHIELD_WALL")).replace("_", " ").capitalize(), int(tac.get("active_companions", 6))]},
				{"k": "BATTLE MORALE GAUGE", "v": "%d%% · %s" % [int(rs.get("morale_milli", 78000)) / 1000, String(rs.get("morale_state", "steady")).to_upper()]},
				{"k": "TACTICAL MODIFIERS", "v": "Guard %d%% · Shock %d%% · Evade %d%%" % [int(tac.get("frontal_defence_milli", 1000)) / 10, int(tac.get("charge_shock_milli", 1000)) / 10, int(tac.get("missile_evasion_milli", 1000)) / 10]},
				{"k": "COUNCIL BANTER & BANNER", "v": "%d Banters · War-Banner %s" % [banter_tot, "NEAR" if bool(rs.get("war_banner_near", true)) else "FAR"]},
			]

		_: # hunters_trailhead
			var trails := wildlife_sim.get_slot_spoor_trails(slot_id)
			var bstate := wildlife_sim.get_biome_state("temperate_woodland")
			var up_m := float(int(slot_rec.get("last_scent_upwind_mm", 0))) / 1000.0
			var dn_m := float(int(slot_rec.get("last_scent_downwind_mm", 0))) / 1000.0
			var lead_spoor := "Red Stag ^V · Dire Wolf ///"
			if not trails.is_empty():
				var last_t: Dictionary = trails[trails.size() - 1] as Dictionary
				lead_spoor = "%s [%s] %d%%" % [String(last_t.get("species_name", "Red Deer")), String(last_t.get("shape_glyph", "chevron_hoof")).replace("_", " ").capitalize(), int(last_t.get("freshness_milli", 0)) / 10]
			return [
				{"k": "ACTIVE SPOOR TRAILS", "v": "%d Trails · Latest: %s" % [trails.size(), lead_spoor]},
				{"k": "WIND-SCENT VECTOR", "v": "Wind %d° · Up %.1fm / Down %.1fm" % [wildlife_sim.wind_dir_deg, up_m, dn_m]},
				{"k": "WOODLAND FOOD-WEB", "v": "Prey %d · Wolves %d · Forage %d%%" % [int(bstate.get("herbivore_pop", 0)) / 1000, int(bstate.get("predator_pop", 0)) / 1000, int(bstate.get("forage_stock", 0)) / 1000]},
				{"k": "ROAD RAID PRESSURE", "v": "%d%% Raid Risk · %d Surveys" % [int(bstate.get("road_raid_pressure", 0)) / 1000, act_cnt]},
			]


func _refresh_modal() -> void:
	if _modal_panel == null or not is_instance_valid(_modal_panel) or not _by_id.has(_active_station_id):
		return
	var spec: Dictionary = _by_id[_active_station_id] as Dictionary
	var slot_rec := ensure_slot_initialized(_active_slot_id)
	var accent := Color.html(String(spec["accent_hex"]))

	_modal_eyebrow.text = "%s · VILLAGE GREEN" % [
		_session.settlement_name().to_upper() if _session != null else "DRAIDOR",
	]
	_modal_title.text = String(spec["title"])
	_modal_subtitle.text = String(spec["sim_label"])
	_modal_motto.text = String(spec["motto"])

	var short_tabs := {
		"sparring_ring": "Sparring",
		"travellers_hearth": "Hearth",
		"guild_strongbox": "Strongbox",
		"royal_stables": "Stables",
		"war_council_table": "War Council",
		"hunters_trailhead": "Trailhead",
	}
	var counts: Dictionary = slot_rec["action_counts"]
	for sid_k: String in STATION_ORDER:
		if not _station_tab_buttons.has(sid_k):
			continue
		var tb: Button = _station_tab_buttons[sid_k] as Button
		var cnt := int(counts.get(sid_k, 0))
		var mark := "▸ " if sid_k == _active_station_id else ""
		tb.text = "%s%s (%d)" % [mark, String(short_tabs.get(sid_k, sid_k)), cnt]
		tb.theme_type_variation = &"PrimaryButton" if sid_k == _active_station_id else &""

	var tiles := _build_telemetry_tiles(_active_station_id, _active_slot_id)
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
			_action_buttons[i].visible = true
			_action_buttons[i].text = String(ad["label"])
			_action_hints[i].visible = true
			_action_hints[i].text = "  %s" % String(ad["hint"])
		else:
			_action_buttons[i].visible = false
			_action_hints[i].visible = false

	var last_badge := String((slot_rec["last_badge_by_station"] as Dictionary).get(_active_station_id, ""))
	var last_detail := String((slot_rec["last_summary_by_station"] as Dictionary).get(_active_station_id, ""))
	if last_badge != "":
		_feed_badge_lbl.text = last_badge
		_feed_detail_lbl.text = last_detail
		_feed_audio_lbl.text = ""
		_feed_audio_lbl.visible = false
	else:
		_feed_badge_lbl.text = String(spec["short_label"]).to_upper()
		_feed_detail_lbl.text = "Select an action above at the %s." % String(spec["short_label"])
		_feed_audio_lbl.text = ""
		_feed_audio_lbl.visible = false
	_apply_modal_theme()


# ==============================================================================
# Lossless $i64 Persistence & Deterministic SHA-256 Digest (ZERO var_to_bytes)
# ==============================================================================

func export_state_dict() -> Dictionary:
	_ensure_simulators()
	var slots_out: Dictionary = {}
	var sids: Array[int] = []
	for k: Variant in _slot_states.keys():
		sids.append(int(k))
	sids.sort()
	for sid: int in sids:
		var sr := (_slot_states[sid] as Dictionary).duplicate(true)
		sr["slot_id_i64"] = RealmRng.to_hex64(sid)
		slots_out[str(sid)] = sr

	var outer_raw := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"state_tag_i64": STATION_STATE_TAG | _total_actions,
		"total_actions": _total_actions,
		"slots": slots_out,
	}
	var encoded: Dictionary = RealmRng.encode_json_safe(outer_raw, true) as Dictionary
	encoded["sub_sims"] = {
		"combat": combat_sim.export_state_dict(),
		"campcraft": campcraft_sim.export_state_dict(),
		"stealth": stealth_sim.export_state_dict(),
		"horsemanship": horsemanship_sim.export_state_dict(),
		"retinue": retinue_sim.export_state_dict(),
		"wildlife": wildlife_sim.export_state_dict(),
	}
	return encoded


func import_state_dict(d: Dictionary) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "state_not_dict"}
	var outer_only: Dictionary = {}
	for k: Variant in d.keys():
		if String(k) != "sub_sims":
			outer_only[String(k)] = d[k]
	var dec := RealmRng.decode_json_safe_checked(outer_only)
	if not bool(dec.get("ok", false)) or not (dec.get("value") is Dictionary):
		return {"ok": false, "error": "decode_failed:" + String(dec.get("error", ""))}

	var root_d: Dictionary = dec["value"] as Dictionary
	if String(root_d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_schema_format"}

	world_seed = int(root_d.get("world_seed", world_seed))
	_total_actions = int(root_d.get("total_actions", 0))

	_ensure_simulators()
	var subs: Variant = d.get("sub_sims", {})
	if subs is Dictionary:
		var smap: Dictionary = subs as Dictionary
		if smap.get("combat") is Dictionary:
			combat_sim.import_state_dict(smap["combat"] as Dictionary)
		if smap.get("campcraft") is Dictionary:
			campcraft_sim.import_state_dict(smap["campcraft"] as Dictionary)
		if smap.get("stealth") is Dictionary:
			stealth_sim.import_state_dict(smap["stealth"] as Dictionary)
		if smap.get("horsemanship") is Dictionary:
			horsemanship_sim.import_state_dict(smap["horsemanship"] as Dictionary)
		if smap.get("retinue") is Dictionary:
			retinue_sim.import_state_dict(smap["retinue"] as Dictionary)
		if smap.get("wildlife") is Dictionary:
			wildlife_sim.import_state_dict(smap["wildlife"] as Dictionary)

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
			sr.erase("slot_id_i64")
			sr["slot_id"] = sid
			for ik: String in [
				"person_id", "mount_id", "sparring_arc_idx", "sparring_weapon_idx",
				"formation_idx", "spoor_toggle", "lock_cycle", "trap_cycle",
				"last_scent_upwind_mm", "last_scent_downwind_mm", "last_sparring_sparks",
			]:
				sr[ik] = int(sr.get(ik, 0))
			if sr.get("action_counts") is Dictionary:
				var ac: Dictionary = sr["action_counts"] as Dictionary
				for ak: Variant in ac.keys():
					ac[String(ak)] = int(ac[ak])
			_slot_states[sid] = sr

	if _modal_open:
		_refresh_modal()

	return {
		"ok": true,
		"world_seed": world_seed,
		"total_actions": _total_actions,
		"slots": _slot_states.size(),
		"state_tag_i64": int(root_d.get("state_tag_i64", STATION_STATE_TAG)),
	}


func state_digest() -> String:
	_ensure_simulators()
	return RealmRng.hash_variant({
		"state": export_state_dict(),
		"sub_digests": {
			"combat": combat_sim.state_digest(),
			"campcraft": campcraft_sim.state_digest(),
			"stealth": stealth_sim.state_digest(),
			"horsemanship": horsemanship_sim.state_digest(),
			"retinue": retinue_sim.state_digest(),
			"wildlife": wildlife_sim.state_digest(),
		},
	})
