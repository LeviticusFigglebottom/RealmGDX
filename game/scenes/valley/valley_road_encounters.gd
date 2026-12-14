class_name ValleyRoadEncounters
extends Node3D
## Playable Living Valley Roadside 3D Encounters (Wave 8A).
##
## Mounts 3 distinct, grounded, living 3D roadside encounters along the Belongard / Draidor
## valley roads (strictly non-overlapping with Wave 5 Waystones, Wave 7 Activity Stations,
## hamlet buildings, perimeter trees, and legacy interact anchors):
##   1. salt_caravan       -> Salt-Merchant Caravan (CaravanRouteSim + ItemLedger + RumourContractEngine)
##   2. road_patrol        -> Hearthguard Road Patrol (WildlifeEcologySim + MercenaryCompanySim,
##                            two watchmen smoothly patrolling grounded terrain via tick_encounters(dt))
##   3. wandering_minstrel -> Wandering Ballad Minstrel (FestivalTourneySim + AdaptiveMusicDirector)
##
## Strictly MULTIPLAYER_READY:
##   - All state keyed by `player_slot: int` via `register_slot(slot_id, ...)`
##   - ZERO player singletons, ZERO raw key/mouse enums, ZERO raw RNG (RealmRng only)
##   - Lossless JSON-safe `$i64` persistence via `export_state_dict() -> Dictionary` and
##     `import_state_dict(state: Dictionary) -> bool` (ZERO var_to_bytes / store_var)
##   - Clean 0-orphan teardown via `prepare_for_teardown()`.

signal encounter_opened(slot_id: int, encounter_id: String)
signal encounter_closed(slot_id: int, encounter_id: String)
signal encounter_action_executed(slot_id: int, encounter_id: String, action_id: String, receipt: Dictionary)

const _SkinLib = preload("res://ui/ui_skin.gd")

const SCHEMA_FORMAT := "realm_valley_road_encounters/1"
const SCHEMA_VERSION := 1
const INTERACT_RADIUS_M := 4.5
const MAX_SLOT_ID := 120

## Strictly positive 64-bit domain tag (> 2^53 - 1) exercising lossless $i64 JSON persistence.
const ENCOUNTER_STATE_TAG := 0x6E00000000000000

const PATROL_START_VOX := Vector3i(483, 37, 516)
const PATROL_END_VOX := Vector3i(483, 37, 604)
const PATROL_CYCLE_MS := 16000

const ENCOUNTER_ORDER: Array[String] = [
	"salt_caravan",
	"road_patrol",
	"wandering_minstrel",
]

const BALLAD_SUBJECT_CYCLE: Array[String] = [
	"grand_chronicle",
	"hero",
	"war",
	"monster",
]

const ROAD_TALES: Array[Dictionary] = [
	{
		"id": "tale_redmere_salt_ford",
		"title": "The Lantern at Redmere Salt Ford",
		"note": "Old carters hang amber glass on the east shafts so river-fog spirits grant dry axles across the valley ford.",
		"morale_gain": 8,
	},
	{
		"id": "tale_hearthguard_oath",
		"title": "Oath of the Twin Spears",
		"note": "Since the Wolf-Winter, Belongard watchmen walk in pairs with kettle helms and road-lanterns so no traveller marches alone.",
		"morale_gain": 9,
	},
	{
		"id": "tale_barrow_crossroads",
		"title": "The Milestone Echo of Hollowbone",
		"note": "Wayfarers who rest by the carved west milestone claim the wind carries bells from older roads beneath the meadow.",
		"morale_gain": 7,
	},
	{
		"id": "tale_harvest_caravan_bell",
		"title": "Silver Bells of the Autumn Salt-Train",
		"note": "When the salt-wagons chime past Draidor's granary, the tavern hearth stays lit past midnight for every drover.",
		"morale_gain": 10,
	},
]

const ENCOUNTER_SPECS: Array[Dictionary] = [
	{
		"id": "salt_caravan",
		"title": "Salt-Merchant Caravan",
		"short_label": "Salt Caravan",
		"sim_label": "Salt Factors · Caravan Barter & Road News",
		"voxel": Vector3i(652, 37, 354),
		"accent_hex": "#e0a13e",
		"trim_hex": "#7a2c24",
		"motto": "Cured mine-salt barrels, pack-mule barter & fresh road rumours along the East Caravan Pullout.",
		"actions": [
			{
				"id": "buy_salt_provisions",
				"label": "1. Buy Salt Provisions",
				"hint": "Purchase cured mine-salt rations from the caravan's wagon cargo",
				"cue": "ui_coin_clink",
			},
			{
				"id": "trade_valley_pelts",
				"label": "2. Trade Valley Pelts",
				"hint": "Barter cured valley pelts for silver-copper coin at roadside factor rates",
				"cue": "ui_coin_clink",
			},
			{
				"id": "purchase_trade_rumour",
				"label": "3. Purchase Regional Trade Rumour",
				"hint": "Pay 12 cp for word of shortages and fair prices along the valley road",
				"cue": "trader_hum",
			},
			{
				"id": "inspect_caravan_manifest",
				"label": "4. Inspect Caravan Manifest",
				"hint": "Review the wagon's cargo tally, armed escort, merchant house & route",
				"cue": "page_turn",
			},
		],
	},
	{
		"id": "road_patrol",
		"title": "Hearthguard Road Patrol",
		"short_label": "Hearthguard Patrol",
		"sim_label": "Hearthguard Watch · Road Safety & Bounties",
		"voxel": Vector3i(483, 37, 560),
		"accent_hex": "#c9534b",
		"trim_hex": "#3b475a",
		"motto": "Twin spear-and-shield watchmen pacing the Belongard East Road against wolf packs & poachers.",
		"actions": [
			{
				"id": "predator_threat_report",
				"label": "1. Request Predator Threat Report",
				"hint": "Ask the watchmen about wolf pack numbers, ambush spots & road safety",
				"cue": "ui_notice_chime",
			},
			{
				"id": "claim_bounty_stipend",
				"label": "2. Claim Road-Clearance Bounty Stipend",
				"hint": "Collect the watch's road-clearance stipend & ease wolf pressure on the lane",
				"cue": "ui_coin_clink",
			},
			{
				"id": "log_poaching_sighting",
				"label": "3. Log Poaching / Bandit Sighting",
				"hint": "Report fresh tracks to the watch to strengthen patrols along the trade road",
				"cue": "step_stone_1",
			},
			{
				"id": "escort_rally_check",
				"label": "4. Escort Rally Check",
				"hint": "Take the measure of the Hearthguard muster & lift patrol spirits",
				"cue": "clang_metal",
			},
		],
	},
	{
		"id": "wandering_minstrel",
		"title": "Wandering Ballad Minstrel",
		"short_label": "Wandering Minstrel",
		"sim_label": "Travelling Harper · Ballads & Valley Lore",
		"voxel": Vector3i(266, 37, 548),
		"accent_hex": "#66b576",
		"trim_hex": "#9b6c2c",
		"motto": "Lute ballads, chronicle-woven verses & wayfarer lore beside the West Crossroads milestone.",
		"actions": [
			{
				"id": "request_ballad",
				"label": "1. Request Hearthfolk Ballad",
				"hint": "Hear a seasonal lute song to lift your spirits by the roadside",
				"cue": "cheer",
			},
			{
				"id": "commission_chronicle_verse",
				"label": "2. Commission Chronicle Verse",
				"hint": "Weave local settlements and deeds into a four-stanza ballad",
				"cue": "ui_level_unlock",
			},
			{
				"id": "share_road_tale",
				"label": "3. Share Road Tale",
				"hint": "Swap valley tales to raise morale and record a note in your journal",
				"cue": "page_turn",
			},
		],
	},
]

var world_seed: int = 4242
var default_slot: int = 0

## Live canonical simulators (RefCounted, zero singletons, strict per-slot isolation).
var caravan_sim: CaravanRouteSim = null
var rumour_sim: RumourContractEngine = null
var wildlife_sim: WildlifeEcologySim = null
var mercenary_sim: MercenaryCompanySim = null
var festival_sim: FestivalTourneySim = null

## Optional runtime scene bindings (cleared cleanly in prepare_for_teardown()).
var _world: ValleyWorld = null
var _session: ValleySession = null
var _item_ledger: ItemLedger = null
var _sound_bank: SoundBank = null
var _audio_bridge: WorldAudioBridge = null
var _caption_strip: CaptionStrip = null
var _orchestrator: WorldHudOrchestrator = null
var _chronicle_synced: bool = false

## Encounter placement, live patrol kinematics & 3D visual nodes.
var _encounters: Array[Dictionary] = []
var _by_id: Dictionary = {}
var _visual_nodes: Dictionary = {} # encounter_id -> Node3D
var _patrol_root: Node3D = null
var _patrol_guards: Array[Dictionary] = [] # [{node, offset_local, left_leg, right_leg, spear_arm, lantern_arm}]
var _patrol_start_w: Vector3 = Vector3.ZERO
var _patrol_end_w: Vector3 = Vector3.ZERO
var _patrol_elapsed_ms: int = 4000 # Start at midpoint (t = 0.5)
var _patrol_heading_rad: float = 0.0
var _patrol_world_pos: Vector3 = Vector3.ZERO
var auto_tick_enabled: bool = true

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
var _tab_buttons: Dictionary = {} # encounter_id -> Button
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

var _active_encounter_id: String = ""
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
	name = "ValleyRoadEncounters"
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
	if caravan_sim == null:
		caravan_sim = CaravanRouteSim.new(world_seed + 811, 1440)
		_seed_fallback_caravan_graph()
	if rumour_sim == null:
		rumour_sim = RumourContractEngine.new(world_seed + 823, 1440)
	if wildlife_sim == null:
		wildlife_sim = WildlifeEcologySim.new(world_seed + 839)
	if mercenary_sim == null:
		mercenary_sim = MercenaryCompanySim.new(world_seed + 853, 1440)
		_seed_fallback_mercenary_board()
	if festival_sim == null:
		festival_sim = FestivalTourneySim.new(world_seed + 863, 1440)


func _seed_fallback_caravan_graph() -> void:
	if caravan_sim == null or caravan_sim.settlements.size() >= 2:
		return
	var s_specs := [
		{"id": 1001, "name": "Draidor", "x_m": 0, "z_m": 0, "tier": 2, "pop": 240, "owner": 1},
		{"id": 1002, "name": "Redmere Ford", "x_m": 420, "z_m": 160, "tier": 2, "pop": 195, "owner": 1},
		{"id": 1003, "name": "Belongard Keep", "x_m": -380, "z_m": 210, "tier": 3, "pop": 310, "owner": 2},
	]
	for sd: Dictionary in s_specs:
		var sid := int(sd["id"])
		var stock_map := {}
		var bps_map := {}
		for ci in CaravanRouteSim.COMMODITY_ORDER.size():
			var gid: String = CaravanRouteSim.COMMODITY_ORDER[ci]
			stock_map[gid] = 48 + ci * 4
			bps_map[gid] = 10000 + RealmRng.draw_int_range(world_seed, sid, RealmRng.STREAM_ECO_PRICE, 50 + ci, 0, -450, 550)
		caravan_sim.settlements[sid] = {
			"id": sid,
			"name": String(sd["name"]),
			"x_m": int(sd["x_m"]),
			"z_m": int(sd["z_m"]),
			"tier": int(sd["tier"]),
			"population": int(sd["pop"]),
			"owner_faction": int(sd["owner"]),
			"merchant_wealth_cp": 2400,
			"stock": stock_map,
			"price_bps": bps_map,
			"deliveries_received": 0,
			"caravans_lost_inbound": 0,
		}
		caravan_sim.adjacency[sid] = []
	caravan_sim._add_road_edge(1001, 1002, false)
	caravan_sim._add_road_edge(1001, 1003, false)
	caravan_sim._add_road_edge(1002, 1003, false)


func _seed_fallback_mercenary_board() -> void:
	if mercenary_sim == null or not mercenary_sim.contracts.is_empty():
		return
	if mercenary_sim.realms.is_empty():
		mercenary_sim.realms[1] = {
			"id": 1,
			"name": "Belongard March",
			"leader_name": "Warden Aldric",
			"capital": 1001,
			"wars": 1,
			"alive": true,
			"settlement_count": 2,
			"population": 480,
			"culture_id": "hearthfolk",
		}
		mercenary_sim.realms[2] = {
			"id": 2,
			"name": "Blackfen Raiders",
			"leader_name": "Reaver Vorn",
			"capital": 1003,
			"wars": 1,
			"alive": true,
			"settlement_count": 1,
			"population": 210,
			"culture_id": "clanfolk",
		}
	if mercenary_sim.settlements.is_empty():
		mercenary_sim.settlements[1001] = {
			"id": 1001,
			"name": "Draidor",
			"owner_realm": 1,
			"tier": 2,
			"population": 240,
			"besieged": false,
			"x_vox": 0,
			"z_vox": 0,
		}
		mercenary_sim.settlements[1003] = {
			"id": 1003,
			"name": "Hollowbone Edge",
			"owner_realm": 2,
			"tier": 1,
			"population": 140,
			"besieged": false,
			"x_vox": 6400,
			"z_vox": 2400,
		}
	mercenary_sim._generate_seasonal_contracts()


## Binds live LivingValley services cleanly (zero singletons; strictly slot-aware).
func bind_context(ctx: Dictionary) -> void:
	_torn_down = false
	if ctx.has("world_seed") and int(ctx["world_seed"]) > 0:
		var new_seed := int(ctx["world_seed"])
		if new_seed != world_seed and _total_actions == 0 and _slot_states.is_empty():
			world_seed = new_seed
			caravan_sim = null
			rumour_sim = null
			wildlife_sim = null
			mercenary_sim = null
			festival_sim = null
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

	# Sync simulators against live Chronicle once when first bound.
	if not _chronicle_synced and _session != null and _session.chronicle != null:
		_sync_simulators_from_chronicle(_session.chronicle)
		_chronicle_synced = true

	register_slot(default_slot)


func _sync_simulators_from_chronicle(chronicle: Object) -> void:
	if chronicle == null:
		return
	var c_res := caravan_sim.sync_from_chronicle(chronicle)
	if not bool(c_res.get("ok", false)) or caravan_sim.settlements.size() < 2:
		_seed_fallback_caravan_graph()
	rumour_sim.synthesize_from_chronicle(chronicle)
	var m_res := mercenary_sim.sync_from_chronicle(chronicle, DataRoot.dir())
	if not bool(m_res.get("ok", false)) or mercenary_sim.contracts.is_empty():
		_seed_fallback_mercenary_board()
	festival_sim.ingest_chronicle_lore(chronicle)
	if chronicle.has_method(&"get_tick"):
		var cur_tick := maxi(1440, int(chronicle.call(&"get_tick")))
		var active_sid := _session.active_settlement_id if _session != null else 1001
		var active_name := _session.settlement_name() if _session != null else "Draidor"
		festival_sim.sync_season_from_tick(cur_tick, active_sid, active_name, chronicle)


func _clear_visual_nodes() -> void:
	for k: Variant in _visual_nodes.keys():
		var n: Variant = _visual_nodes[k]
		if n is Node3D and is_instance_valid(n):
			var n3 := n as Node3D
			if n3.get_parent() != null:
				n3.get_parent().remove_child(n3)
			n3.free()
	_visual_nodes.clear()
	_patrol_root = null
	_patrol_guards.clear()
	_encounters.clear()
	_by_id.clear()


## Full idempotent teardown leaving 0 leaked orphan nodes and 0 dangling connections.
func prepare_for_teardown() -> void:
	if _torn_down:
		return
	_torn_down = true
	_modal_open = false
	_active_encounter_id = ""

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


func clear_encounters() -> void:
	prepare_for_teardown()


# ==============================================================================
# Terrain Height Grounding & 3D Roadside Encounter Construction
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


## Grounds and mounts all 3 Belongard Valley roadside encounters on `world`.
func build_encounters(world: ValleyWorld, build_visuals: bool = true) -> Array[Dictionary]:
	_torn_down = false
	_clear_visual_nodes()
	_ensure_simulators()
	_world = world
	if world == null:
		return []

	var p_start_g := _grounded_world_pos_for_voxel(world, PATROL_START_VOX)
	var p_end_g := _grounded_world_pos_for_voxel(world, PATROL_END_VOX)
	_patrol_start_w = p_start_g["world_pos"] as Vector3
	_patrol_end_w = p_end_g["world_pos"] as Vector3

	for spec: Dictionary in ENCOUNTER_SPECS:
		var enc_id := String(spec["id"])
		var vox: Vector3i = spec["voxel"] as Vector3i
		var g_info := _grounded_world_pos_for_voxel(world, vox)
		var grounded_vox: Vector3i = g_info["voxel"] as Vector3i
		var wpos: Vector3 = g_info["world_pos"] as Vector3
		var gy := int(g_info["ground_y_vox"])

		var rec: Dictionary = {
			"id": enc_id,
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
		_encounters.append(rec)
		_by_id[enc_id] = rec

		if build_visuals:
			var node_root := _build_encounter_mesh(rec)
			add_child(node_root)
			_visual_nodes[enc_id] = node_root
			if enc_id == "road_patrol":
				_patrol_root = node_root

	# Apply deterministic patrol position for current _patrol_elapsed_ms immediately!
	_apply_patrol_kinematics()
	return list_encounters()


## Deterministically sets patrol elapsed phase (ms) and re-grounds watchmen immediately.
func set_patrol_elapsed_ms(ms: int) -> void:
	_patrol_elapsed_ms = posmod(ms, PATROL_CYCLE_MS)
	_apply_patrol_kinematics()


## Deterministically advances roadside patrol locomotion and keeps every watchman grounded on terrain.
func tick_encounters(dt: float) -> void:
	if _torn_down or _world == null or _encounters.is_empty():
		return
	# Politely halt patrol movement while the player is speaking with the patrol watchmen.
	var patrol_conversing := is_modal_open() and _active_encounter_id == "road_patrol"
	if not patrol_conversing and is_finite(dt) and dt > 0.0:
		var step_ms := clampi(roundi(dt * 1000.0), 1, 250)
		_patrol_elapsed_ms = (_patrol_elapsed_ms + step_ms) % PATROL_CYCLE_MS
	_apply_patrol_kinematics()


func _apply_patrol_kinematics() -> void:
	if _world == null or not _by_id.has("road_patrol"):
		return
	var half_cycle := PATROL_CYCLE_MS / 2
	var going_forward := _patrol_elapsed_ms < half_cycle
	var seg_ms := _patrol_elapsed_ms if going_forward else (PATROL_CYCLE_MS - _patrol_elapsed_ms)
	var t := clampf(float(seg_ms) / float(maxi(1, half_cycle)), 0.0, 1.0)
	var pos_xz := _patrol_start_w.lerp(_patrol_end_w, t)
	var ground_y := sample_terrain_y(_world, pos_xz.x, pos_xz.z)
	_patrol_world_pos = Vector3(pos_xz.x, ground_y, pos_xz.z)

	var dir_vec := (_patrol_end_w - _patrol_start_w) if going_forward else (_patrol_start_w - _patrol_end_w)
	var flat_dir := Vector2(dir_vec.x, dir_vec.z)
	if flat_dir.length() > 0.001:
		_patrol_heading_rad = atan2(flat_dir.x, flat_dir.y)

	var rec: Dictionary = _by_id["road_patrol"] as Dictionary
	rec["world_pos"] = _patrol_world_pos
	var pv := _world.vox(_patrol_world_pos)
	rec["voxel"] = Vector3i(floori(pv.x), floori(pv.y), floori(pv.z))
	rec["grounded"] = _patrol_world_pos.is_finite() and absf(_patrol_world_pos.y - ground_y) <= 0.01

	if _patrol_root != null and is_instance_valid(_patrol_root):
		_patrol_root.position = _patrol_world_pos
		_patrol_root.rotation.y = _patrol_heading_rad

		var stride_phase := float(_patrol_elapsed_ms) * 0.0065
		for gi in _patrol_guards.size():
			var g: Dictionary = _patrol_guards[gi] as Dictionary
			var gnode: Node3D = g.get("node") as Node3D
			if gnode == null or not is_instance_valid(gnode):
				continue
			var off_l: Vector3 = g["offset_local"] as Vector3
			# Ground each watchman individually on live terrain height relative to patrol root.
			var world_off := off_l.rotated(Vector3.UP, _patrol_heading_rad)
			var gx := _patrol_world_pos.x + world_off.x
			var gz := _patrol_world_pos.z + world_off.z
			var gy_local := sample_terrain_y(_world, gx, gz) - _patrol_world_pos.y
			gnode.position = Vector3(off_l.x, gy_local, off_l.z)

			var swing := sin(stride_phase + float(gi) * 1.45) * 12.0
			var l_leg: Node3D = g.get("left_leg") as Node3D
			var r_leg: Node3D = g.get("right_leg") as Node3D
			var s_arm: Node3D = g.get("spear_arm") as Node3D
			if l_leg != null and is_instance_valid(l_leg):
				l_leg.rotation_degrees.x = swing
			if r_leg != null and is_instance_valid(r_leg):
				r_leg.rotation_degrees.x = -swing
			if s_arm != null and is_instance_valid(s_arm):
				s_arm.rotation_degrees.x = -swing * 0.35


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


static func _add_cyl(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, radial_segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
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


func _build_encounter_mesh(rec: Dictionary) -> Node3D:
	var enc_id := String(rec["id"])
	var root_n := Node3D.new()
	root_n.name = "RoadEncounter_%s" % enc_id
	root_n.position = rec["world_pos"] as Vector3

	var accent := Color.html(String(rec["accent_hex"]))
	var trim_c := Color.html(String(rec["trim_hex"]))

	var mat_oak := _make_mat(Color(0.42, 0.28, 0.16), 0.88)
	var mat_dark_oak := _make_mat(Color(0.25, 0.16, 0.09), 0.90)
	var mat_canvas := _make_mat(Color(0.91, 0.86, 0.74), 0.92)
	var mat_salt := _make_mat(Color(0.93, 0.92, 0.88), 0.95)
	var mat_iron := _make_mat(Color(0.24, 0.25, 0.29), 0.44, 0.70)
	var mat_steel := _make_mat(Color(0.74, 0.77, 0.82), 0.28, 0.84)
	var mat_brass := _make_mat(Color(0.84, 0.65, 0.25), 0.30, 0.76)
	var mat_stone := _make_mat(Color(0.56, 0.54, 0.49), 0.93)
	var mat_dark_stone := _make_mat(Color(0.38, 0.36, 0.33), 0.94)
	var mat_leather := _make_mat(Color(0.32, 0.20, 0.12), 0.84)
	var mat_skin := _make_mat(Color(0.83, 0.68, 0.56), 0.82)
	var mat_trim := _make_mat(trim_c, 0.85)
	var mat_accent := _make_mat(accent, 0.76)
	var mat_lantern := _make_mat(Color(1.0, 0.82, 0.40), 0.22, 0.0, 2.25)

	match enc_id:
		"salt_caravan":
			_build_salt_caravan_meshes(root_n, mat_oak, mat_dark_oak, mat_canvas, mat_salt, mat_iron, mat_brass, mat_leather, mat_skin, mat_trim, mat_accent, mat_lantern)
		"road_patrol":
			_build_road_patrol_meshes(root_n, mat_oak, mat_iron, mat_steel, mat_brass, mat_leather, mat_skin, mat_accent, mat_trim, mat_lantern)
		_:
			_build_minstrel_meshes(root_n, mat_stone, mat_dark_stone, mat_oak, mat_dark_oak, mat_iron, mat_brass, mat_leather, mat_skin, mat_accent, mat_trim, mat_canvas, mat_lantern)

	if DisplayServer.get_name() != "headless":
		var lbl := Label3D.new()
		lbl.name = "ProximityBillboard"
		var prompt_txt := "[E] Parley & Trade"
		if enc_id == "road_patrol":
			prompt_txt = "[E] Hail Watchmen"
		elif enc_id == "wandering_minstrel":
			prompt_txt = "[E] Hear Ballads"
		lbl.text = "%s\n%s" % [String(rec["title"]), prompt_txt]
		lbl.font_size = 28
		lbl.pixel_size = 0.0042
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lbl.modulate = Color(0.99, 0.95, 0.84)
		lbl.outline_modulate = Color(0.07, 0.05, 0.04, 0.94)
		lbl.outline_size = 6
		lbl.position = Vector3(0.0, 2.85 if enc_id == "salt_caravan" else 2.65, 0.0)
		lbl.visible = false
		root_n.add_child(lbl)

	return root_n


## Keeps all 3D encounter billboards hidden by default; only reveals one within <= 3.0m when faced.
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


func _build_salt_caravan_meshes(
	root_n: Node3D,
	mat_oak: Material,
	mat_dark_oak: Material,
	mat_canvas: Material,
	mat_salt: Material,
	mat_iron: Material,
	mat_brass: Material,
	mat_leather: Material,
	mat_skin: Material,
	mat_trim: Material,
	mat_accent: Material,
	mat_lantern: Material
) -> void:
	# 1. Grounded 4-wheel medieval covered salt-wagon (wheel radius 0.42m -> bottom flush at y=0.0!)
	for wx: float in [-1.05, 1.05]:
		_add_box(root_n, Vector3(0.14, 0.14, 1.82), Vector3(wx, 0.42, 0.0), mat_dark_oak)
		for wz: float in [-0.88, 0.88]:
			_add_cyl(root_n, 0.42, 0.11, Vector3(wx, 0.42, wz), mat_dark_oak, Vector3(90, 0, 0), 14)
			_add_cyl(root_n, 0.44, 0.07, Vector3(wx, 0.42, wz), mat_iron, Vector3(90, 0, 0), 14)
			_add_cyl(root_n, 0.12, 0.16, Vector3(wx, 0.42, wz), mat_brass, Vector3(90, 0, 0), 10)
			# Crossed wheel spokes
			_add_box(root_n, Vector3(0.74, 0.06, 0.12), Vector3(wx, 0.42, wz), mat_oak)
			_add_box(root_n, Vector3(0.06, 0.74, 0.12), Vector3(wx, 0.42, wz), mat_oak)

	# Wagon bed, slatted timber walls, and rear loading board
	_add_box(root_n, Vector3(2.96, 0.14, 1.56), Vector3(0.0, 0.64, 0.0), mat_oak)
	_add_box(root_n, Vector3(2.96, 0.56, 0.10), Vector3(0.0, 0.99, -0.73), mat_oak)
	_add_box(root_n, Vector3(2.96, 0.56, 0.10), Vector3(0.0, 0.99, 0.73), mat_oak)
	_add_box(root_n, Vector3(0.10, 0.56, 1.46), Vector3(-1.43, 0.99, 0.0), mat_dark_oak)
	_add_box(root_n, Vector3(0.10, 0.36, 1.46), Vector3(1.43, 0.89, 0.0), mat_dark_oak)
	# Driver seat & twin front harness shafts extending toward pack-mule
	_add_box(root_n, Vector3(0.42, 0.12, 1.38), Vector3(-1.32, 1.24, 0.0), mat_dark_oak)
	_add_box(root_n, Vector3(1.68, 0.08, 0.08), Vector3(-2.22, 0.82, -0.34), mat_oak)
	_add_box(root_n, Vector3(1.68, 0.08, 0.08), Vector3(-2.22, 0.82, 0.34), mat_oak)

	# Stacked mine-salt barrels & linen salt sacks inside wagon bed
	for sx: float in [-0.75, 0.05, 0.85]:
		_add_cyl(root_n, 0.24, 0.58, Vector3(sx, 1.00, -0.26), mat_oak, Vector3.ZERO, 10)
		_add_cyl(root_n, 0.25, 0.06, Vector3(sx, 1.18, -0.26), mat_iron, Vector3.ZERO, 10)
		_add_box(root_n, Vector3(0.56, 0.34, 0.44), Vector3(sx, 0.88, 0.32), mat_salt)

	# Arched linen canvas wagon canopy (5-facet vaulted cover + Redmere crimson-gold trim)
	_add_box(root_n, Vector3(2.86, 0.68, 0.08), Vector3(0.0, 1.56, -0.74), mat_canvas)
	_add_box(root_n, Vector3(2.86, 0.68, 0.08), Vector3(0.0, 1.56, 0.74), mat_canvas)
	_add_box(root_n, Vector3(2.86, 0.56, 0.08), Vector3(0.0, 2.04, -0.52), mat_canvas, Vector3(44, 0, 0))
	_add_box(root_n, Vector3(2.86, 0.56, 0.08), Vector3(0.0, 2.04, 0.52), mat_canvas, Vector3(-44, 0, 0))
	_add_box(root_n, Vector3(2.88, 0.12, 0.72), Vector3(0.0, 2.24, 0.0), mat_canvas)
	# Structural hoop ribs + merchant trim stripes
	for hx: float in [-1.36, -0.46, 0.46, 1.36]:
		_add_box(root_n, Vector3(0.08, 0.72, 1.56), Vector3(hx, 1.56, 0.0), mat_dark_oak)
	_add_box(root_n, Vector3(2.90, 0.16, 0.10), Vector3(0.0, 1.46, 0.76), mat_trim)
	_add_box(root_n, Vector3(2.90, 0.16, 0.10), Vector3(0.0, 1.46, -0.76), mat_trim)
	_add_box(root_n, Vector3(1.10, 0.24, 0.12), Vector3(0.0, 1.46, 0.77), mat_accent)

	# Hanging warm amber caravan lantern on front iron crook
	_add_box(root_n, Vector3(0.06, 0.82, 0.06), Vector3(-1.46, 1.68, 0.74), mat_iron)
	_add_box(root_n, Vector3(0.06, 0.06, 0.36), Vector3(-1.46, 2.08, 0.90), mat_iron)
	_add_box(root_n, Vector3(0.22, 0.28, 0.22), Vector3(-1.46, 1.88, 1.04), mat_lantern)
	if DisplayServer.get_name() != "headless":
		var glow := OmniLight3D.new()
		glow.name = "SaltCaravanLanternLight"
		glow.light_color = Color(1.0, 0.78, 0.42)
		glow.light_energy = 1.85
		glow.omni_range = 6.5
		glow.shadow_enabled = false
		glow.position = Vector3(-1.46, 1.92, 1.12)
		root_n.add_child(glow)

	# 2. Grounded Pack-Mule silhouette harnessed ahead of wagon (all 4 hooves strictly at y=0.0!)
	var mat_mule := _make_mat(Color(0.45, 0.35, 0.26), 0.90)
	var mat_hoof := _make_mat(Color(0.16, 0.14, 0.12), 0.75)
	var mule_n := Node3D.new()
	mule_n.name = "PackMule"
	mule_n.position = Vector3(-2.45, 0.0, 0.0)
	root_n.add_child(mule_n)
	for lx: float in [-0.40, 0.40]:
		for lz: float in [-0.17, 0.17]:
			_add_box(mule_n, Vector3(0.13, 0.10, 0.13), Vector3(lx, 0.05, lz), mat_hoof)
			_add_box(mule_n, Vector3(0.12, 0.68, 0.12), Vector3(lx, 0.44, lz), mat_mule)
	_add_box(mule_n, Vector3(1.18, 0.50, 0.48), Vector3(0.0, 0.96, 0.0), mat_mule)
	_add_box(mule_n, Vector3(0.28, 0.48, 0.26), Vector3(-0.62, 1.24, 0.0), mat_mule, Vector3(0, 0, 26))
	_add_box(mule_n, Vector3(0.44, 0.26, 0.24), Vector3(-0.88, 1.38, 0.0), mat_mule, Vector3(0, 0, -14))
	# Iconic long mule ears
	_add_box(mule_n, Vector3(0.07, 0.30, 0.07), Vector3(-0.74, 1.62, -0.09), mat_mule, Vector3(-12, 0, 12))
	_add_box(mule_n, Vector3(0.07, 0.30, 0.07), Vector3(-0.74, 1.62, 0.09), mat_mule, Vector3(12, 0, 12))
	_add_box(mule_n, Vector3(0.08, 0.44, 0.08), Vector3(0.62, 0.86, 0.0), mat_hoof, Vector3(0, 0, -16))
	# Leather saddle + twin salt panniers
	_add_box(mule_n, Vector3(0.60, 0.14, 0.56), Vector3(0.02, 1.22, 0.0), mat_leather)
	_add_box(mule_n, Vector3(0.54, 0.42, 0.24), Vector3(0.02, 1.00, -0.36), mat_salt)
	_add_box(mule_n, Vector3(0.54, 0.42, 0.24), Vector3(0.02, 1.00, 0.36), mat_salt)

	# 3. Grounded Salt-Merchant Factor figure + roadside salt casks (boots/bases at y=0.0!)
	var merch := Node3D.new()
	merch.name = "SaltMerchantFigure"
	merch.position = Vector3(0.55, 0.0, 1.48)
	root_n.add_child(merch)
	_add_box(merch, Vector3(0.16, 0.14, 0.22), Vector3(-0.11, 0.07, 0.0), mat_leather)
	_add_box(merch, Vector3(0.16, 0.14, 0.22), Vector3(0.11, 0.07, 0.0), mat_leather)
	_add_box(merch, Vector3(0.15, 0.62, 0.16), Vector3(-0.11, 0.45, 0.0), mat_dark_oak)
	_add_box(merch, Vector3(0.15, 0.62, 0.16), Vector3(0.11, 0.45, 0.0), mat_dark_oak)
	_add_box(merch, Vector3(0.48, 0.66, 0.30), Vector3(0.0, 1.08, 0.0), mat_trim)
	_add_box(merch, Vector3(0.50, 0.10, 0.32), Vector3(0.0, 0.84, 0.0), mat_leather)
	_add_box(merch, Vector3(0.14, 0.14, 0.10), Vector3(0.24, 0.82, 0.12), mat_brass)
	_add_box(merch, Vector3(0.14, 0.54, 0.14), Vector3(-0.31, 1.08, 0.04), mat_trim, Vector3(-16, 0, 0))
	_add_box(merch, Vector3(0.14, 0.54, 0.14), Vector3(0.31, 1.08, 0.08), mat_trim, Vector3(-28, 0, 0))
	# Tally-board held in merchant's right hand
	_add_box(merch, Vector3(0.26, 0.32, 0.04), Vector3(0.26, 1.02, 0.24), mat_canvas, Vector3(-24, -18, 0))
	_add_box(merch, Vector3(0.28, 0.28, 0.28), Vector3(0.0, 1.56, 0.0), mat_skin)
	_add_box(merch, Vector3(0.42, 0.10, 0.42), Vector3(0.0, 1.72, 0.0), mat_accent)
	_add_box(merch, Vector3(0.28, 0.14, 0.28), Vector3(0.0, 1.80, 0.0), mat_trim)

	# Roadside display barrels & salt sack grounded at y=0.0
	_add_cyl(root_n, 0.25, 0.62, Vector3(1.52, 0.31, 1.24), mat_oak, Vector3.ZERO, 10)
	_add_cyl(root_n, 0.26, 0.06, Vector3(1.52, 0.48, 1.24), mat_iron, Vector3.ZERO, 10)
	_add_box(root_n, Vector3(0.56, 0.36, 0.42), Vector3(1.98, 0.18, 1.02), mat_salt)


func _build_road_patrol_meshes(
	root_n: Node3D,
	mat_oak: Material,
	mat_iron: Material,
	mat_steel: Material,
	mat_brass: Material,
	mat_leather: Material,
	mat_skin: Material,
	mat_accent: Material,
	mat_trim: Material,
	mat_lantern: Material
) -> void:
	_patrol_guards.clear()
	var offsets: Array[Vector3] = [
		Vector3(0.34, 0.0, 0.52),
		Vector3(-0.42, 0.0, -0.52),
	]
	for gi in offsets.size():
		var g_root := Node3D.new()
		g_root.name = "HearthguardWatchman_%d" % gi
		g_root.position = offsets[gi]
		root_n.add_child(g_root)

		# Left & right legs pivoted at hip (y=0.76) with grounded boots touching y=0.0!
		var l_leg := Node3D.new()
		l_leg.position = Vector3(-0.12, 0.76, 0.0)
		g_root.add_child(l_leg)
		_add_box(l_leg, Vector3(0.15, 0.62, 0.16), Vector3(0.0, -0.31, 0.0), mat_trim)
		_add_box(l_leg, Vector3(0.17, 0.14, 0.24), Vector3(0.0, -0.69, 0.03), mat_leather)

		var r_leg := Node3D.new()
		r_leg.position = Vector3(0.12, 0.76, 0.0)
		g_root.add_child(r_leg)
		_add_box(r_leg, Vector3(0.15, 0.62, 0.16), Vector3(0.0, -0.31, 0.0), mat_trim)
		_add_box(r_leg, Vector3(0.17, 0.14, 0.24), Vector3(0.0, -0.69, 0.03), mat_leather)

		# Hearthguard crimson surcoat over mail hauberk + belt
		_add_box(g_root, Vector3(0.48, 0.66, 0.30), Vector3(0.0, 1.09, 0.0), mat_accent)
		_add_box(g_root, Vector3(0.52, 0.14, 0.32), Vector3(0.0, 1.36, 0.0), mat_iron)
		_add_box(g_root, Vector3(0.50, 0.10, 0.32), Vector3(0.0, 0.84, 0.0), mat_leather)
		# Head + wide-brimmed iron kettle helm
		_add_box(g_root, Vector3(0.26, 0.26, 0.26), Vector3(0.0, 1.56, 0.0), mat_skin)
		_add_cyl(g_root, 0.28, 0.07, Vector3(0.0, 1.69, 0.0), mat_steel, Vector3.ZERO, 12)
		_add_cyl(g_root, 0.18, 0.16, Vector3(0.0, 1.78, 0.0), mat_steel, Vector3.ZERO, 12)

		# Right arm + tall 2.35m ash spear with steel leaf blade
		var spear_arm := Node3D.new()
		spear_arm.position = Vector3(0.32, 1.34, 0.0)
		g_root.add_child(spear_arm)
		_add_box(spear_arm, Vector3(0.14, 0.52, 0.14), Vector3(0.0, -0.24, 0.06), mat_trim, Vector3(-18, 0, 0))
		_add_cyl(spear_arm, 0.032, 2.28, Vector3(0.04, -0.10, 0.16), mat_oak, Vector3(4, 0, 0), 8)
		_add_box(spear_arm, Vector3(0.10, 0.34, 0.04), Vector3(0.04, 1.14, 0.24), mat_steel, Vector3(4, 0, 0))
		_add_box(spear_arm, Vector3(0.08, 0.14, 0.08), Vector3(0.04, 0.92, 0.22), mat_brass)

		# Left arm + heraldic round shield + warm road lantern on lead watchman
		var shield_arm := Node3D.new()
		shield_arm.position = Vector3(-0.32, 1.34, 0.0)
		g_root.add_child(shield_arm)
		_add_box(shield_arm, Vector3(0.14, 0.50, 0.14), Vector3(0.0, -0.22, 0.08), mat_trim, Vector3(-24, 0, 0))
		_add_cyl(shield_arm, 0.34, 0.07, Vector3(-0.10, -0.26, 0.16), mat_accent, Vector3(0, 0, 90), 14)
		_add_cyl(shield_arm, 0.36, 0.04, Vector3(-0.11, -0.26, 0.16), mat_iron, Vector3(0, 0, 90), 14)
		_add_cyl(shield_arm, 0.10, 0.11, Vector3(-0.12, -0.26, 0.16), mat_brass, Vector3(0, 0, 90), 10)

		if gi == 0:
			# Lead watchman carries warm iron-caged road lantern
			_add_box(shield_arm, Vector3(0.04, 0.18, 0.22), Vector3(-0.04, -0.34, 0.30), mat_iron)
			_add_box(shield_arm, Vector3(0.18, 0.24, 0.18), Vector3(-0.04, -0.48, 0.38), mat_lantern)
			if DisplayServer.get_name() != "headless":
				var glow := OmniLight3D.new()
				glow.name = "PatrolLanternLight"
				glow.light_color = Color(1.0, 0.80, 0.44)
				glow.light_energy = 1.55
				glow.omni_range = 5.8
				glow.shadow_enabled = false
				glow.position = Vector3(-0.04, -0.44, 0.44)
				shield_arm.add_child(glow)

		_patrol_guards.append({
			"node": g_root,
			"offset_local": offsets[gi],
			"left_leg": l_leg,
			"right_leg": r_leg,
			"spear_arm": spear_arm,
		})


func _build_minstrel_meshes(
	root_n: Node3D,
	mat_stone: Material,
	mat_dark_stone: Material,
	mat_oak: Material,
	mat_dark_oak: Material,
	mat_iron: Material,
	mat_brass: Material,
	mat_leather: Material,
	mat_skin: Material,
	mat_accent: Material,
	mat_trim: Material,
	mat_canvas: Material,
	mat_lantern: Material
) -> void:
	# 1. Carved stone roadside milestone + wrought-iron milestone lantern (flush at y=0.0!)
	var ms := Node3D.new()
	ms.name = "RoadsideMilestone"
	ms.position = Vector3(-0.88, 0.0, -0.42)
	root_n.add_child(ms)
	_add_box(ms, Vector3(0.84, 0.18, 0.84), Vector3(0.0, 0.09, 0.0), mat_dark_stone)
	_add_box(ms, Vector3(0.50, 1.24, 0.38), Vector3(0.0, 0.80, 0.0), mat_stone)
	_add_box(ms, Vector3(0.40, 0.14, 0.30), Vector3(0.0, 1.49, 0.0), mat_stone)
	_add_box(ms, Vector3(0.36, 0.48, 0.05), Vector3(0.0, 0.96, 0.20), mat_canvas)
	# Iron lantern crook atop milestone
	_add_box(ms, Vector3(0.06, 0.86, 0.06), Vector3(0.22, 1.72, 0.0), mat_iron)
	_add_box(ms, Vector3(0.42, 0.06, 0.06), Vector3(0.40, 2.12, 0.0), mat_iron)
	_add_box(ms, Vector3(0.22, 0.28, 0.22), Vector3(0.56, 1.94, 0.0), mat_lantern)
	if DisplayServer.get_name() != "headless":
		var glow := OmniLight3D.new()
		glow.name = "MilestoneLanternLight"
		glow.light_color = Color(1.0, 0.82, 0.46)
		glow.light_energy = 1.65
		glow.omni_range = 6.0
		glow.shadow_enabled = false
		glow.position = Vector3(0.56, 1.96, 0.14)
		ms.add_child(glow)

	# 2. Grounded Wandering Minstrel figure holding wooden lute diagonally across chest
	var bard := Node3D.new()
	bard.name = "WanderingMinstrelFigure"
	bard.position = Vector3(0.24, 0.0, 0.22)
	bard.rotation_degrees.y = 18.0
	root_n.add_child(bard)
	_add_box(bard, Vector3(0.15, 0.14, 0.22), Vector3(-0.11, 0.07, 0.0), mat_leather)
	_add_box(bard, Vector3(0.15, 0.14, 0.22), Vector3(0.11, 0.07, 0.0), mat_leather)
	_add_box(bard, Vector3(0.14, 0.62, 0.15), Vector3(-0.11, 0.45, 0.0), mat_dark_oak)
	_add_box(bard, Vector3(0.14, 0.62, 0.15), Vector3(0.11, 0.45, 0.0), mat_dark_oak)
	_add_box(bard, Vector3(0.44, 0.64, 0.28), Vector3(0.0, 1.08, 0.0), mat_accent)
	# Saffron travelling shoulder cape & sash
	_add_box(bard, Vector3(0.50, 0.22, 0.34), Vector3(0.0, 1.32, -0.02), mat_trim)
	_add_box(bard, Vector3(0.46, 0.56, 0.08), Vector3(0.0, 1.02, -0.18), mat_trim, Vector3(8, 0, 0))
	# Arms strumming lute
	_add_box(bard, Vector3(0.13, 0.48, 0.13), Vector3(-0.27, 1.12, 0.12), mat_accent, Vector3(-42, 0, 14))
	_add_box(bard, Vector3(0.13, 0.48, 0.13), Vector3(0.27, 1.08, 0.14), mat_accent, Vector3(-48, 0, -16))
	# Head + feathered bard's cap
	_add_box(bard, Vector3(0.26, 0.26, 0.26), Vector3(0.0, 1.56, 0.0), mat_skin)
	_add_box(bard, Vector3(0.36, 0.14, 0.34), Vector3(0.0, 1.72, -0.02), mat_accent, Vector3(-6, 0, 8))
	var mat_feather := _make_mat(Color(0.88, 0.28, 0.22), 0.72)
	_add_box(bard, Vector3(0.06, 0.34, 0.08), Vector3(0.18, 1.88, -0.04), mat_feather, Vector3(-12, 0, -24))

	# Wooden medieval lute held across chest (pear soundbox + rosette + fretted neck + pegbox)
	var lute := Node3D.new()
	lute.name = "MinstrelLute"
	lute.position = Vector3(0.02, 1.06, 0.24)
	lute.rotation_degrees = Vector3(8, 10, -34)
	bard.add_child(lute)
	_add_cyl(lute, 0.20, 0.14, Vector3(0.0, -0.04, 0.0), mat_oak, Vector3(90, 0, 0), 12)
	_add_cyl(lute, 0.06, 0.16, Vector3(0.0, -0.04, 0.01), mat_dark_oak, Vector3(90, 0, 0), 10)
	_add_box(lute, Vector3(0.08, 0.48, 0.06), Vector3(0.0, 0.32, 0.0), mat_dark_oak)
	_add_box(lute, Vector3(0.10, 0.14, 0.06), Vector3(0.0, 0.58, -0.04), mat_brass, Vector3(-36, 0, 0))

	# Grounded roadside timber bench + rolled minstrel travel pack & scrolls (y=0.0!)
	_add_box(root_n, Vector3(0.14, 0.44, 0.42), Vector3(0.68, 0.22, -0.52), mat_dark_oak)
	_add_box(root_n, Vector3(0.14, 0.44, 0.42), Vector3(1.52, 0.22, -0.52), mat_dark_oak)
	_add_box(root_n, Vector3(1.16, 0.10, 0.46), Vector3(1.10, 0.48, -0.52), mat_oak)
	_add_cyl(root_n, 0.14, 0.48, Vector3(1.22, 0.66, -0.52), mat_leather, Vector3(0, 12, 90), 10)
	_add_cyl(root_n, 0.06, 0.34, Vector3(0.84, 0.59, -0.46), mat_canvas, Vector3(0, -22, 90), 8)


# ==============================================================================
# Queries & Proximity Resolution
# ==============================================================================

func list_encounters() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Dictionary in _encounters:
		out.append(e.duplicate(true))
	return out


func encounter_count() -> int:
	return _encounters.size()


func get_encounter(encounter_id: String) -> Dictionary:
	var key := encounter_id.strip_edges().to_lower()
	if not _by_id.has(key):
		return {}
	return (_by_id[key] as Dictionary).duplicate(true)


func get_encounter_positions() -> Dictionary:
	var out: Dictionary = {}
	for eid: String in ENCOUNTER_ORDER:
		if _by_id.has(eid):
			out[eid] = (_by_id[eid] as Dictionary)["world_pos"] as Vector3
	return out


func get_encounter_node(encounter_id: String) -> Node3D:
	var key := encounter_id.strip_edges().to_lower()
	var n: Variant = _visual_nodes.get(key, null)
	if n is Node3D and is_instance_valid(n):
		return n as Node3D
	return null


func find_nearest_encounter(world_pos: Vector3, max_dist_m: float = INTERACT_RADIUS_M) -> Dictionary:
	if not world_pos.is_finite():
		return {}
	var best: Dictionary = {}
	var best_d := max_dist_m
	for e: Dictionary in _encounters:
		var wp: Vector3 = e["world_pos"] as Vector3
		var d := Vector2(world_pos.x - wp.x, world_pos.z - wp.z).length()
		if d <= best_d:
			best_d = d
			best = e.duplicate(true)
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
	var person_id := int(opts.get("person_id", 2001 + sid))
	if _session != null and _session.game_session != null and _session.game_session.slots != null:
		if _session.game_session.slots.is_active(sid):
			person_id = int(_session.game_session.slots.person_of(sid))
	var display_name := String(opts.get("display_name", "Wayfarer")).strip_edges()
	if display_name == "":
		display_name = "Wayfarer"
	var cult := String(opts.get("culture_id", _modal_skin_id)).strip_edges().to_lower()
	if cult == "":
		cult = "hearthfolk"

	# 1. CaravanRouteSim: join slot & dispatch dedicated per-slot salt caravan so trades never collide across slots!
	if not caravan_sim.is_slot_active(sid):
		caravan_sim.join_slot(sid, person_id, display_name, 360)
	var c_sids := CaravanRouteSim._sorted_int_keys(caravan_sim.settlements)
	var caravan_id := 0
	if c_sids.size() >= 2:
		var orig_id := c_sids[sid % c_sids.size()]
		var dest_id := c_sids[(sid + 1) % c_sids.size()]
		var disp := caravan_sim.dispatch_caravan(orig_id, dest_id, "covered_trade_wagon", ["salt", "grain", "cloth", "spices"], 14)
		if bool(disp.get("ok", false)):
			caravan_id = int(disp["caravan_id"])

	# 2. RumourContractEngine: join slot independently
	if not rumour_sim.is_slot_active(sid):
		rumour_sim.join_slot(sid, person_id, display_name, 250)

	# 3. WildlifeEcologySim: register hunter/warden slot
	wildlife_sim.register_hunter_slot(sid, person_id, {"gore_level": "low", "colour_blind_cues": "shapes"})

	# 4. MercenaryCompanySim: join slot, charter dedicated Hearthguard patrol banner & sign open road-watch contract
	if not mercenary_sim.is_slot_active(sid):
		mercenary_sim.join_slot(sid, person_id, "Hearthguard Warden", 3200)
	var comp_id := 0
	var existing_comps := mercenary_sim.list_companies_for_slot(sid)
	if not existing_comps.is_empty():
		comp_id = int(existing_comps[0]["company_id"])
	else:
		var c_res := mercenary_sim.charter_company(sid, {
			"company_name": "Hearthguard Road Watch S%d" % sid,
			"culture_id": cult,
			"pikemen": 8,
			"crossbowmen": 4,
			"heavy_lancers": 0,
			"sappers": 0,
			"initial_ration_days": 10,
			"motto": "Lantern and Spear Keep Belongard Road",
		})
		if bool(c_res.get("ok", false)):
			comp_id = int(c_res["company_id"])

	var merc_contract_id := 0
	if comp_id != 0:
		var open_cons := mercenary_sim.list_contracts("open")
		if open_cons.is_empty():
			mercenary_sim._generate_seasonal_contracts()
			open_cons = mercenary_sim.list_contracts("open")
		if not open_cons.is_empty():
			var chosen_cid := int(open_cons[0]["contract_id"])
			for oc: Dictionary in open_cons:
				if String(oc.get("contract_type", "")) == "garrison_duty" or String(oc.get("contract_type", "")) == "caravan_screen":
					chosen_cid = int(oc["contract_id"])
					break
			var s_res := mercenary_sim.sign_contract(sid, comp_id, chosen_cid)
			if bool(s_res.get("ok", false)):
				merc_contract_id = chosen_cid

	# 5. FestivalTourneySim: join slot independently
	if not festival_sim.is_slot_active(sid):
		festival_sim.join_slot(sid, person_id, display_name, 500, cult)

	# 6. Optional bound ItemLedger: ensure slot active without altering existing slot state
	if _item_ledger != null and not _item_ledger.is_slot_active(sid):
		var sname := _session.settlement_name() if _session != null else "Draidor"
		_item_ledger.join_player(sid, person_id, display_name, sname, cult, 360)

	var slot_rec := {
		"slot_id": sid,
		"person_id": person_id,
		"display_name": display_name,
		"caravan_id": caravan_id,
		"company_id": comp_id,
		"merc_contract_id": merc_contract_id,
		"coin_cp": 360,
		"salt_provisions": 2,
		"valley_pelts": 6,
		"rumour_cursor": 0,
		"rumours_purchased": [],
		"manifest_audits": 0,
		"threat_reports": 0,
		"bounty_stipends_claimed": 0,
		"total_bounty_cp": 0,
		"sightings_logged": 0,
		"rally_checks": 0,
		"morale_points": 60,
		"ballads_heard": 0,
		"verses_commissioned": 0,
		"ballad_cursor": 0,
		"road_tales_shared": 0,
		"journal_notes": [],
		"last_music_mood": "",
		"action_counts": {
			"salt_caravan": 0,
			"road_patrol": 0,
			"wandering_minstrel": 0,
		},
		"last_badge_by_encounter": {},
		"last_summary_by_encounter": {},
		"last_cue_by_encounter": {},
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
# Live Interactive Encounter Actions
# ==============================================================================

func perform_encounter_action(encounter_id: String, action_id: String, slot_id: int = -1, opts: Dictionary = {}) -> Dictionary:
	var sid := default_slot if slot_id < 0 else clampi(slot_id, 0, MAX_SLOT_ID)
	var enc_id := encounter_id.strip_edges().to_lower()
	var act_id := action_id.strip_edges().to_lower()
	if not _by_id.has(enc_id):
		return {"ok": false, "error": "unknown_encounter:" + encounter_id}

	var was_muted := AudioServer.is_bus_mute(0)
	var slot_rec := register_slot(sid)
	var result: Dictionary = {}

	match enc_id:
		"salt_caravan":
			result = _exec_salt_caravan_action(sid, slot_rec, act_id, opts)
		"road_patrol":
			result = _exec_road_patrol_action(sid, slot_rec, act_id, opts)
		"wandering_minstrel":
			result = _exec_minstrel_action(sid, slot_rec, act_id, opts)
		_:
			return {"ok": false, "error": "unsupported_encounter:" + enc_id}

	if not bool(result.get("ok", false)):
		if was_muted or DisplayServer.get_name() == "headless":
			AudioServer.set_bus_mute(0, true)
		return result

	var primary_cue := String(result.get("audio_cue", "ui_notice_chime"))
	var badge_text := String(result.get("badge", enc_id.to_upper()))
	var detail_text := String(result.get("detail", ""))
	var notice_line := String(result.get("notice_line", "%s — %s" % [badge_text, detail_text]))

	var counts: Dictionary = slot_rec["action_counts"] as Dictionary
	counts[enc_id] = int(counts.get(enc_id, 0)) + 1
	_total_actions += 1
	(slot_rec["last_badge_by_encounter"] as Dictionary)[enc_id] = badge_text
	(slot_rec["last_summary_by_encounter"] as Dictionary)[enc_id] = detail_text
	(slot_rec["last_cue_by_encounter"] as Dictionary)[enc_id] = primary_cue

	var audio_receipt := _dispatch_encounter_audio(sid, primary_cue, notice_line)
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)

	var notice_receipt := _dispatch_encounter_notice(sid, enc_id, notice_line)

	var receipt := {
		"ok": true,
		"slot_id": sid,
		"encounter_id": enc_id,
		"action_id": act_id,
		"badge": badge_text,
		"detail": detail_text,
		"notice_line": notice_line,
		"audio_cue": primary_cue,
		"audio_receipt": audio_receipt,
		"notice_receipt": notice_receipt,
		"music_receipt": result.get("music_receipt", {}),
		"sim_result": result.get("sim_result", {}),
		"encounter_action_count": int(counts[enc_id]),
		"total_actions": _total_actions,
	}
	_last_action_receipt = receipt.duplicate(true)
	encounter_action_executed.emit(sid, enc_id, act_id, receipt)

	if _modal_open and _active_encounter_id == enc_id and _active_slot_id == sid:
		_refresh_modal()

	return receipt


func _ensure_slot_caravan_salt_stock(caravan_id: int) -> void:
	if caravan_sim == null or not caravan_sim.caravans.has(caravan_id):
		return
	var party: Dictionary = caravan_sim.caravans[caravan_id] as Dictionary
	var cargo: Array = party.get("cargo", []) as Array
	for row_v: Variant in cargo:
		if row_v is Dictionary and String((row_v as Dictionary).get("good_id", "")) == "salt":
			var rd := row_v as Dictionary
			if int(rd.get("qty", 0)) < 2:
				rd["qty"] = int(rd.get("qty", 0)) + 6
				rd["line_value_cp"] = int(rd["qty"]) * int(rd.get("unit_cp", 30))
			return


func _exec_salt_caravan_action(sid: int, slot_rec: Dictionary, act_id: String, _opts: Dictionary) -> Dictionary:
	var cid := int(slot_rec.get("caravan_id", 0))
	match act_id:
		"buy_salt_provisions":
			_ensure_slot_caravan_salt_stock(cid)
			# Keep slot coin topped up in caravan_sim mirror if player earned pelts/bounties in slot_rec
			var c_slot := caravan_sim.slots.get(sid, {}) as Dictionary
			if not c_slot.is_empty():
				c_slot["coin_cp"] = maxi(int(c_slot.get("coin_cp", 0)), int(slot_rec["coin_cp"]))
			var t_res := caravan_sim.trade_enroute(sid, cid, "salt", 1, _item_ledger)
			if not bool(t_res.get("ok", false)):
				return t_res
			var cost_cp := int(t_res.get("total_cost_cp", 33))
			slot_rec["coin_cp"] = maxi(0, int(slot_rec["coin_cp"]) - cost_cp)
			slot_rec["salt_provisions"] = int(slot_rec["salt_provisions"]) + 1
			var rem_qty := int(t_res.get("remaining_caravan_qty", 0))
			var detail := "Bought 1 Cured Salt Barrel for %d cp · Stock %d · Pouch %d cp (wagon left: %d)" % [
				cost_cp, int(slot_rec["salt_provisions"]), int(slot_rec["coin_cp"]), rem_qty,
			]
			return {
				"ok": true,
				"audio_cue": "ui_coin_clink",
				"badge": "SALT BOUGHT (-%d CP)" % cost_cp,
				"detail": detail,
				"notice_line": "Salt-Merchant Caravan: Bought Salt Provisions (-%d cp, now %d barrels)." % [cost_cp, int(slot_rec["salt_provisions"])],
				"sim_result": t_res,
			}

		"trade_valley_pelts":
			var pelts_have := int(slot_rec["valley_pelts"])
			if pelts_have <= 0:
				# Deterministic fresh valley pelt bundle restocked from road trapping if exhausted
				pelts_have = 2
				slot_rec["valley_pelts"] = pelts_have
			var price_roll := RealmRng.draw_int_range(
				world_seed,
				cid ^ (sid * 919),
				RealmRng.STREAM_ECO_TRADE,
				int((slot_rec["action_counts"] as Dictionary).get("salt_caravan", 0)) + 1,
				0,
				24,
				34
			)
			slot_rec["valley_pelts"] = pelts_have - 1
			slot_rec["coin_cp"] = int(slot_rec["coin_cp"]) + price_roll
			if caravan_sim.slots.has(sid):
				var csl: Dictionary = caravan_sim.slots[sid] as Dictionary
				csl["coin_cp"] = int(csl.get("coin_cp", 0)) + price_roll
				csl["enroute_trades"] = int(csl.get("enroute_trades", 0)) + 1
			if _item_ledger != null and _item_ledger.is_slot_active(sid):
				var ldst: Dictionary = _item_ledger.slot_state(sid)
				ldst["coin"] = int(ldst.get("coin", 0)) + price_roll
			var detail := "Sold 1 Cured Valley Pelt for +%d cp · Pelts left %d · Pouch %d cp" % [
				price_roll, int(slot_rec["valley_pelts"]), int(slot_rec["coin_cp"]),
			]
			return {
				"ok": true,
				"audio_cue": "ui_coin_clink",
				"badge": "PELT TRADED (+%d CP)" % price_roll,
				"detail": detail,
				"notice_line": "Salt-Merchant Caravan: Traded Valley Pelt for +%d cp (%d pelts remaining)." % [price_roll, int(slot_rec["valley_pelts"])],
				"sim_result": {
					"pelt_payout_cp": price_roll,
					"pelts_remaining": int(slot_rec["valley_pelts"]),
					"coin_cp": int(slot_rec["coin_cp"]),
				},
			}

		"purchase_trade_rumour":
			var fee_cp := 12
			if int(slot_rec["coin_cp"]) < fee_cp:
				return {"ok": false, "error": "insufficient_coin_for_rumour"}
			var cursor := int(slot_rec["rumour_cursor"])
			slot_rec["rumour_cursor"] = cursor + 1
			slot_rec["coin_cp"] = int(slot_rec["coin_cp"]) - fee_cp
			if caravan_sim.slots.has(sid):
				var csl: Dictionary = caravan_sim.slots[sid] as Dictionary
				csl["coin_cp"] = maxi(0, int(csl.get("coin_cp", 0)) - fee_cp)

			var contracts := rumour_sim.list_contracts()
			var rumour_headline := ""
			var rumour_archetype := "caravan_relief"
			var rumour_contract_id := 0
			var clue_snippet := ""
			if not contracts.is_empty():
				var picked: Dictionary = contracts[cursor % contracts.size()] as Dictionary
				rumour_contract_id = int(picked.get("contract_id", 0))
				rumour_headline = String(picked.get("title", picked.get("headline", "Road Rumour")))
				rumour_archetype = String(picked.get("archetype", "caravan_relief"))
				var ccase := rumour_sim.get_case(rumour_contract_id)
				if ccase != null and not ccase.clues.is_empty():
					var c0: Dictionary = ccase.clues[cursor % ccase.clues.size()] as Dictionary
					clue_snippet = String(c0.get("title", "Waybill Lead"))
					var cid_str := String(c0.get("clue_id", ""))
					var sl_st := rumour_sim.get_slot_state(sid)
					var acc_ids: Array = sl_st.get("accepted_contract_ids", []) as Array
					if not (rumour_contract_id in acc_ids):
						rumour_sim.accept_contract(sid, rumour_contract_id)
					if cid_str != "":
						rumour_sim.investigate_clue(sid, rumour_contract_id, cid_str)
			else:
				var fallback_leads := [
					"Redmere Salt-Tariff Surge — East Road barrels fetching +18% beyond Belongard Ford.",
					"Timber Convoy Delayed — Wheelwrights paying premium silver for seasoned oak axles.",
					"Grain Speculators Watching Draidor — Tithe Granary prices tightening before harvest.",
				]
				rumour_headline = fallback_leads[cursor % fallback_leads.size()]
				clue_snippet = "Caravan Factor Whisper"

			var r_rec := {
				"seq": cursor + 1,
				"contract_id": rumour_contract_id,
				"archetype": rumour_archetype,
				"headline": rumour_headline,
				"clue": clue_snippet,
				"fee_cp": fee_cp,
			}
			(slot_rec["rumours_purchased"] as Array).append(r_rec)
			var detail := "[%s] %s · Lead: %s (-%d cp)" % [
				rumour_archetype.replace("_", " ").to_upper(), rumour_headline, clue_snippet, fee_cp,
			]
			return {
				"ok": true,
				"audio_cue": "trader_hum",
				"badge": "TRADE RUMOUR #%d" % (cursor + 1),
				"detail": detail,
				"notice_line": "Salt-Merchant Rumour: %s (%s)." % [rumour_headline, clue_snippet],
				"sim_result": r_rec,
			}

		"inspect_caravan_manifest":
			var car := caravan_sim.get_caravan(cid)
			if car.is_empty():
				return {"ok": false, "error": "missing_slot_caravan"}
			slot_rec["manifest_audits"] = int(slot_rec["manifest_audits"]) + 1
			var cargo_arr: Array = car.get("cargo", []) as Array
			var parts: Array[String] = []
			for row_v: Variant in cargo_arr:
				if row_v is Dictionary:
					var rd := row_v as Dictionary
					parts.append("%s x%d (%dcp)" % [String(rd.get("good_id", "")), int(rd.get("qty", 0)), int(rd.get("unit_cp", 0))])
			var house := String(car.get("merchant_house", "Redmere Salt Factors"))
			var escort := int(car.get("escort_strength", 14))
			var route_m := int(car.get("total_distance_m", 420))
			var val_cp := int(car.get("cargo_value_cp", 0))
			var detail := "%s · %s -> %s (%dm, Escort %d, Value %d cp) · %s" % [
				house, String(car.get("origin_name", "Draidor")), String(car.get("destination_name", "Redmere")),
				route_m, escort, val_cp, ", ".join(parts),
			]
			return {
				"ok": true,
				"audio_cue": "page_turn",
				"badge": "MANIFEST AUDITED",
				"detail": detail,
				"notice_line": "Caravan Manifest (%s): %d goods worth %d cp, Escort %d." % [house, cargo_arr.size(), val_cp, escort],
				"sim_result": {
					"caravan_id": cid,
					"merchant_house": house,
					"escort_strength": escort,
					"cargo_value_cp": val_cp,
					"cargo_count": cargo_arr.size(),
					"route_m": route_m,
				},
			}
		_:
			return {"ok": false, "error": "unknown_salt_caravan_action:" + act_id}


func _exec_road_patrol_action(sid: int, slot_rec: Dictionary, act_id: String, _opts: Dictionary) -> Dictionary:
	var comp_id := int(slot_rec.get("company_id", 0))
	match act_id:
		"predator_threat_report":
			slot_rec["threat_reports"] = int(slot_rec["threat_reports"]) + 1
			var bstate := wildlife_sim.get_biome_state("temperate_woodland")
			var ambush := wildlife_sim.compute_ambush_profile("temperate_woodland")
			var wolves := int(bstate.get("predator_pop", 0)) / 1000
			var prey := int(bstate.get("herbivore_pop", 0)) / 1000
			var raid_pct := int(bstate.get("road_raid_pressure", 0)) / 1000
			var amb_pct := int(ambush.get("ambush_odds_milli", 0)) / 10
			var risk_band := "HIGH" if raid_pct >= 55 else ("MODERATE" if raid_pct >= 25 else "LOW")
			var detail := "Belongard Road Risk [%s]: %d Dire Wolves · %d Prey · %d%% Raid Pressure · %d%% Ambush Odds" % [
				risk_band, wolves, prey, raid_pct, amb_pct,
			]
			return {
				"ok": true,
				"audio_cue": "ui_notice_chime",
				"badge": "THREAT · %s (%d%%)" % [risk_band, raid_pct],
				"detail": detail,
				"notice_line": "Hearthguard Report: %s threat — %d wolves near East Road (%d%% raid risk)." % [risk_band, wolves, raid_pct],
				"sim_result": {
					"risk_band": risk_band,
					"predator_heads": wolves,
					"herbivore_heads": prey,
					"raid_pressure_pct": raid_pct,
					"ambush_odds_pct": amb_pct,
				},
			}

		"claim_bounty_stipend":
			var stipend_cp := 0
			var pay_res: Dictionary = {}
			if comp_id != 0 and mercenary_sim.companies.has(comp_id):
				var comp: Dictionary = mercenary_sim.companies[comp_id] as Dictionary
				if int(comp.get("pending_retainer_cp", 0)) <= 0:
					# Credit deterministic road-clearance watch stipend to company pending retainer before collecting!
					comp["pending_retainer_cp"] = 45
				pay_res = mercenary_sim.pay_and_collect(sid, comp_id, "collect_retainer")
				if bool(pay_res.get("ok", false)):
					stipend_cp = int(pay_res.get("retainer_collected_cp", 45))
			if stipend_cp <= 0:
				stipend_cp = 45
			# Record road-clearance predator den pressure reduction in WildlifeEcologySim (per-slot ledger updated!)
			var cull_res := wildlife_sim.cull_predator_den(sid, "temperate_woodland", 1)
			slot_rec["bounty_stipends_claimed"] = int(slot_rec["bounty_stipends_claimed"]) + 1
			slot_rec["total_bounty_cp"] = int(slot_rec["total_bounty_cp"]) + stipend_cp
			slot_rec["coin_cp"] = int(slot_rec["coin_cp"]) + stipend_cp
			if caravan_sim.slots.has(sid):
				var csl: Dictionary = caravan_sim.slots[sid] as Dictionary
				csl["coin_cp"] = int(csl.get("coin_cp", 0)) + stipend_cp
			var detail := "Road-Clearance Stipend paid: +%d cp · Claims %d · Total Bounties %d cp · Pouch %d cp" % [
				stipend_cp, int(slot_rec["bounty_stipends_claimed"]), int(slot_rec["total_bounty_cp"]), int(slot_rec["coin_cp"]),
			]
			return {
				"ok": true,
				"audio_cue": "ui_coin_clink",
				"badge": "BOUNTY +%d CP" % stipend_cp,
				"detail": detail,
				"notice_line": "Hearthguard Patrol: Claimed +%d cp road-clearance bounty stipend!" % stipend_cp,
				"sim_result": {
					"stipend_cp": stipend_cp,
					"mercenary_pay": pay_res,
					"wildlife_cull": cull_res,
				},
			}

		"log_poaching_sighting":
			var s_idx := int(slot_rec["sightings_logged"]) + 1
			slot_rec["sightings_logged"] = s_idx
			var spoor := wildlife_sim.spawn_spoor_trail(sid, "temperate_woodland", "dire_wolf_pack", "claw_bark", {
				"heading_deg": (110 + s_idx * 41) % 360,
				"freshness_milli": 940,
			})
			# Boost road patrol safety on slot's caravan route edge
			var safety_after := 72
			var cid := int(slot_rec.get("caravan_id", 0))
			if caravan_sim.caravans.has(cid):
				var car: Dictionary = caravan_sim.caravans[cid] as Dictionary
				var edges: Array = car.get("route_edges", []) as Array
				if not edges.is_empty():
					var ek := String(edges[0])
					if caravan_sim.road_edges.has(ek):
						var re: Dictionary = caravan_sim.road_edges[ek] as Dictionary
						safety_after = clampi(int(re.get("patrol_safety", 60)) + 6, 0, 100)
						re["patrol_safety"] = safety_after
			var detail := "Sighting #%d logged with Watch · Wolf/Poacher trail #%d marked · Road safety now %d%%" % [
				s_idx, int(spoor.get("trail_id", s_idx)), safety_after,
			]
			return {
				"ok": true,
				"audio_cue": "step_stone_1",
				"badge": "SIGHTING LOGGED #%d" % s_idx,
				"detail": detail,
				"notice_line": "Hearthguard Patrol: Logged poaching/bandit sighting #%d (road safety %d%%)." % [s_idx, safety_after],
				"sim_result": {
					"sighting_seq": s_idx,
					"spoor": spoor,
					"patrol_safety": safety_after,
				},
			}

		"escort_rally_check":
			slot_rec["rally_checks"] = int(slot_rec["rally_checks"]) + 1
			var morale_bp := 8200
			var headcount := 12
			var rations := 200
			if comp_id != 0 and mercenary_sim.companies.has(comp_id):
				var comp: Dictionary = mercenary_sim.companies[comp_id] as Dictionary
				comp["morale_bp"] = clampi(int(comp.get("morale_bp", 7800)) + 350, 0, MercenaryCompanySim.MAX_MORALE_BP)
				morale_bp = int(comp["morale_bp"])
				headcount = int(comp.get("headcount", 12))
				rations = int(comp.get("rations_units", 200))
			var cid := int(slot_rec.get("caravan_id", 0))
			var escort_after := 16
			if caravan_sim.caravans.has(cid):
				var car: Dictionary = caravan_sim.caravans[cid] as Dictionary
				car["escort_strength"] = int(car.get("escort_strength", 14)) + 2
				escort_after = int(car["escort_strength"])
			var detail := "Hearthguard Muster Verified: %d Watchmen · Morale %d%% · Rations %d · Road Escort %d" % [
				headcount, morale_bp / 100, rations, escort_after,
			]
			return {
				"ok": true,
				"audio_cue": "clang_metal",
				"badge": "RALLY · MORALE %d%%" % (morale_bp / 100),
				"detail": detail,
				"notice_line": "Hearthguard Patrol: Escort rally check complete (Morale %d%%, Escort %d)." % [morale_bp / 100, escort_after],
				"sim_result": {
					"company_id": comp_id,
					"headcount": headcount,
					"morale_bp": morale_bp,
					"rations_units": rations,
					"escort_strength": escort_after,
				},
			}
		_:
			return {"ok": false, "error": "unknown_road_patrol_action:" + act_id}


func _exec_minstrel_action(sid: int, slot_rec: Dictionary, act_id: String, _opts: Dictionary) -> Dictionary:
	var active_sid := _session.active_settlement_id if _session != null else 1001
	var active_name := _session.settlement_name() if _session != null else "Draidor"
	var cur_tick := 1440
	if _session != null and _session.chronicle != null and _session.chronicle.has_method(&"get_tick"):
		cur_tick = maxi(1440, int(_session.chronicle.call(&"get_tick")))

	match act_id:
		"request_ballad":
			var chronicle_obj: Object = _session.chronicle if _session != null else null
			var fest_res := festival_sim.sync_season_from_tick(cur_tick, active_sid, active_name, chronicle_obj)
			var fest: Dictionary = fest_res.get("festival", {}) as Dictionary
			var fest_name := String(fest.get("festival_name", "Hearthfolk Road Fair"))
			var season_name := String(fest.get("season", festival_sim.current_season))
			slot_rec["ballads_heard"] = int(slot_rec["ballads_heard"]) + 1
			slot_rec["morale_points"] = mini(100, int(slot_rec["morale_points"]) + 6)
			var music_res := _trigger_minstrel_music(sid, AdaptiveMusicDirector.STATE_TAVERN_HEARTH, "road_minstrel_ballad")
			slot_rec["last_music_mood"] = String(music_res.get("mood", String(AdaptiveMusicDirector.STATE_TAVERN_HEARTH)))
			var mood_pretty := String(slot_rec["last_music_mood"]).replace("_", " ").capitalize()
			var detail := "Lute Air of %s (%s) · Morale %d/100 · %s" % [
				fest_name, season_name, int(slot_rec["morale_points"]), mood_pretty,
			]
			return {
				"ok": true,
				"audio_cue": "cheer",
				"badge": "HEARTHFOLK BALLAD",
				"detail": detail,
				"notice_line": "Wandering Minstrel: Played %s lute ballad (+6 morale, tavern mood swell)." % fest_name,
				"music_receipt": music_res,
				"sim_result": {
					"festival": fest,
					"ballads_heard": int(slot_rec["ballads_heard"]),
					"morale_points": int(slot_rec["morale_points"]),
				},
			}

		"commission_chronicle_verse":
			var cursor := int(slot_rec["ballad_cursor"])
			slot_rec["ballad_cursor"] = cursor + 1
			var subj: String = BALLAD_SUBJECT_CYCLE[cursor % BALLAD_SUBJECT_CYCLE.size()]
			# Sync slot coin into festival_sim so commission never fails on coin drift
			if festival_sim.slots.has(sid):
				var fsl: Dictionary = festival_sim.slots[sid] as Dictionary
				fsl["coin_cp"] = maxi(int(fsl.get("coin_cp", 0)), 100)
			var chronicle_obj: Object = _session.chronicle if _session != null else null
			var b_res := festival_sim.commission_ballad(sid, subj, {
				"settlement_id": active_sid,
				"settlement_name": active_name,
				"fee_cp": 15,
			}, chronicle_obj)
			if not bool(b_res.get("ok", false)):
				return b_res
			var ballad: Dictionary = b_res.get("ballad", {}) as Dictionary
			var b_title := String(ballad.get("title", "Ballad of %s" % active_name))
			var stanzas: Array = ballad.get("stanzas", []) as Array
			var first_line := ""
			if not stanzas.is_empty() and stanzas[0] is Array and not (stanzas[0] as Array).is_empty():
				first_line = String((stanzas[0] as Array)[0])
			slot_rec["verses_commissioned"] = int(slot_rec["verses_commissioned"]) + 1
			slot_rec["coin_cp"] = maxi(0, int(slot_rec["coin_cp"]) - 15)
			slot_rec["morale_points"] = mini(100, int(slot_rec["morale_points"]) + 10)
			(slot_rec["journal_notes"] as Array).append("Verse: %s" % b_title)
			var music_res := _trigger_minstrel_music(sid, AdaptiveMusicDirector.STATE_VICTORY_FLOURISH, "road_minstrel_verse")
			slot_rec["last_music_mood"] = String(music_res.get("mood", String(AdaptiveMusicDirector.STATE_VICTORY_FLOURISH)))
			var detail := "\"%s\" (%d stanzas · -15 cp) · %s" % [b_title, stanzas.size(), first_line]
			return {
				"ok": true,
				"audio_cue": "ui_level_unlock",
				"badge": "VERSE COMMISSIONED",
				"detail": detail,
				"notice_line": "Wandering Minstrel: Commissioned \"%s\" (%d stanzas, Chronicle lore woven)!" % [b_title, stanzas.size()],
				"music_receipt": music_res,
				"sim_result": {
					"ballad_id": int(ballad.get("ballad_id", 0)),
					"title": b_title,
					"subject_kind": subj,
					"stanza_count": stanzas.size(),
					"first_line": first_line,
					"chronicle_bound": bool(ballad.get("chronicle_bound", false)),
				},
			}

		"share_road_tale":
			var idx := int(slot_rec["road_tales_shared"])
			slot_rec["road_tales_shared"] = idx + 1
			var tale: Dictionary = ROAD_TALES[idx % ROAD_TALES.size()] as Dictionary
			var morale_gain := int(tale["morale_gain"])
			slot_rec["morale_points"] = mini(100, int(slot_rec["morale_points"]) + morale_gain)
			var note_line := "%s — %s" % [String(tale["title"]), String(tale["note"])]
			(slot_rec["journal_notes"] as Array).append(note_line)
			if festival_sim.slots.has(sid):
				var fsl: Dictionary = festival_sim.slots[sid] as Dictionary
				fsl["renown"] = int(fsl.get("renown", 20)) + 4

			# Safely record a codex discovery entry for this slot when WorldHudOrchestrator is mounted
			var codex_entry_id := ""
			if _orchestrator != null and is_instance_valid(_orchestrator):
				var cm := _orchestrator.ensure_codex_model()
				if cm != null:
					cm.register_slot(sid)
					var almanac_ids := cm.get_chapter_entry_ids("almanac")
					if not almanac_ids.is_empty():
						codex_entry_id = String(almanac_ids[idx % almanac_ids.size()])
						cm.discover_entry(sid, codex_entry_id)

			var detail := "%s (+%d Morale -> %d/100 · Journal Notes: %d)" % [
				String(tale["title"]), morale_gain, int(slot_rec["morale_points"]), (slot_rec["journal_notes"] as Array).size(),
			]
			return {
				"ok": true,
				"audio_cue": "page_turn",
				"badge": "ROAD TALE LOGGED",
				"detail": detail,
				"notice_line": "Road Tale Shared: \"%s\" (+%d morale & codex journal note)." % [String(tale["title"]), morale_gain],
				"sim_result": {
					"tale_id": String(tale["id"]),
					"title": String(tale["title"]),
					"note": String(tale["note"]),
					"morale_gain": morale_gain,
					"morale_points": int(slot_rec["morale_points"]),
					"codex_entry_id": codex_entry_id,
				},
			}
		_:
			return {"ok": false, "error": "unknown_minstrel_action:" + act_id}


func _trigger_minstrel_music(slot_id: int, mood: StringName, reason: String) -> Dictionary:
	var was_muted := AudioServer.is_bus_mute(0)
	var out := {
		"ok": false,
		"mood": String(mood),
		"applied": false,
		"reason": reason,
	}
	# Only apply live AdaptiveMusicDirector mood swell for the local listener slot so Slot 1 never hijacks Slot 0's audio.
	if slot_id == default_slot and _orchestrator != null and is_instance_valid(_orchestrator):
		var fade_s := 0.0 if DisplayServer.get_name() == "headless" else 0.8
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


func _dispatch_encounter_audio(slot_id: int, cue_id: String, caption_text: String) -> Dictionary:
	var was_muted := AudioServer.is_bus_mute(0)
	var receipt: Dictionary = {"ok": false, "cue": cue_id, "source": "none"}
	if _sound_bank != null and is_instance_valid(_sound_bank):
		receipt = _sound_bank.play_ui(
			StringName(cue_id),
			world_seed + 500 + _total_actions,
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


func _dispatch_encounter_notice(slot_id: int, encounter_id: String, notice_line: String) -> Dictionary:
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
	var notice_ms := maxi(cur_tick * 1000 + _total_actions * 5000 + 4000, last_toast_ms + nf.toast_min_interval_ms + 500)
	var res := nf.push_event(slot_id, "TechniqueLearned", {
		"event_id": (16 << 56) | _total_actions,
		"tick": cur_tick,
		"now_ms": notice_ms,
		"settlement_id": _session.active_settlement_id,
		"player_settlement_id": _session.active_settlement_id,
		"in_settlement": true,
		"is_actor": true,
		"toast_when_override": true,
		"encounter_id": encounter_id,
		"text": notice_line,
	})
	if slot_id == default_slot and _orchestrator != null and _orchestrator.notice_toast_bar != null:
		_orchestrator.notice_toast_bar.poll(notice_ms)
	return res


# ==============================================================================
# Upright UiSkin Encounter Overlay (CanvasLayer — Strictly Upright & Unclipped)
# ==============================================================================

func is_modal_open() -> bool:
	return _modal_open and _modal_layer != null and is_instance_valid(_modal_layer) and _modal_layer.visible


func active_encounter_id() -> String:
	return _active_encounter_id if is_modal_open() else ""


func active_slot_id() -> int:
	return _active_slot_id


func open_encounter(encounter_id: String, slot_id: int = -1, skin_override: String = "") -> Dictionary:
	var enc_id := encounter_id.strip_edges().to_lower()
	if not _by_id.has(enc_id):
		return {"ok": false, "error": "unknown_encounter:" + encounter_id}
	var sid := default_slot if slot_id < 0 else clampi(slot_id, 0, MAX_SLOT_ID)
	register_slot(sid)
	_ensure_modal_built()

	if skin_override.strip_edges() != "":
		_modal_skin_id = skin_override.strip_edges().to_lower()
	elif _session != null:
		var cult := _session.settlement_culture(_session.active_settlement_id)
		if cult != "":
			_modal_skin_id = cult

	_active_encounter_id = enc_id
	_active_slot_id = sid
	_modal_open = true
	_refresh_modal()
	if _modal_layer != null:
		_modal_layer.visible = true

	var open_audio := _dispatch_encounter_audio(sid, "ui_panel_open", "")
	encounter_opened.emit(sid, enc_id)
	return {
		"ok": true,
		"encounter_id": enc_id,
		"slot_id": sid,
		"title": String((_by_id[enc_id] as Dictionary)["title"]),
		"audio_receipt": open_audio,
	}


func close_encounter(play_foley: bool = false) -> Dictionary:
	var prev_id := _active_encounter_id
	var prev_slot := _active_slot_id
	if not _modal_open:
		return {"ok": true, "was_open": false}
	_modal_open = false
	_active_encounter_id = ""
	if _modal_layer != null and is_instance_valid(_modal_layer):
		_modal_layer.visible = false
	if play_foley:
		_dispatch_encounter_audio(prev_slot, "ui_panel_close", "")
	encounter_closed.emit(prev_slot, prev_id)
	return {"ok": true, "was_open": true, "encounter_id": prev_id, "slot_id": prev_slot}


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


## Reflows the encounter overlay explicitly for a target viewport size (used on resize & layout tests).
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
		close_encounter(true)
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _ensure_modal_built() -> void:
	if _modal_layer != null and is_instance_valid(_modal_layer):
		return

	_modal_layer = CanvasLayer.new()
	_modal_layer.name = "ValleyRoadEncounterModal"
	_modal_layer.layer = 29
	_modal_layer.visible = false
	add_child(_modal_layer)

	_modal_panel = PanelContainer.new()
	_modal_panel.name = "RoadEncounterPanel"
	_modal_panel.rotation = 0.0
	_modal_layer.add_child(_modal_panel)

	var root_vb := VBoxContainer.new()
	root_vb.name = "EncounterRootColumn"
	root_vb.add_theme_constant_override(&"separation", 6)
	root_vb.rotation = 0.0
	_modal_panel.add_child(root_vb)

	# Header bar: Eyebrow + Close button
	var hdr_top := HBoxContainer.new()
	hdr_top.add_theme_constant_override(&"separation", 8)
	hdr_top.rotation = 0.0
	root_vb.add_child(hdr_top)

	_modal_eyebrow = Label.new()
	_modal_eyebrow.name = "EncounterEyebrowLabel"
	_modal_eyebrow.text = "BELONGARD VALLEY ROAD"
	_modal_eyebrow.theme_type_variation = &"SectionLabel"
	_modal_eyebrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_eyebrow.rotation = 0.0
	hdr_top.add_child(_modal_eyebrow)

	_modal_close_btn = Button.new()
	_modal_close_btn.name = "CloseEncounterButton"
	_modal_close_btn.text = "Close [Esc]"
	_modal_close_btn.custom_minimum_size = Vector2(102.0, 24.0)
	_modal_close_btn.add_theme_font_size_override(&"font_size", 12)
	_modal_close_btn.rotation = 0.0
	_modal_close_btn.pressed.connect(func() -> void: close_encounter(true))
	hdr_top.add_child(_modal_close_btn)

	_modal_title = Label.new()
	_modal_title.name = "EncounterTitleLabel"
	_modal_title.text = "Roadside Encounter"
	_modal_title.theme_type_variation = &"TitleLabel"
	_modal_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_title.rotation = 0.0
	root_vb.add_child(_modal_title)

	_modal_subtitle = Label.new()
	_modal_subtitle.name = "EncounterSimSubtitleLabel"
	_modal_subtitle.text = ""
	_modal_subtitle.theme_type_variation = &"SubtitleLabel"
	_modal_subtitle.rotation = 0.0
	root_vb.add_child(_modal_subtitle)

	_modal_motto = Label.new()
	_modal_motto.name = "EncounterMottoLabel"
	_modal_motto.text = ""
	_modal_motto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_motto.rotation = 0.0
	root_vb.add_child(_modal_motto)

	# 3-Encounter quick switcher bar
	var tab_row := HBoxContainer.new()
	tab_row.name = "EncounterSwitcherRow"
	tab_row.add_theme_constant_override(&"separation", 6)
	tab_row.rotation = 0.0
	root_vb.add_child(tab_row)

	_tab_buttons.clear()
	for spec: Dictionary in ENCOUNTER_SPECS:
		var eid_k := String(spec["id"])
		var tb := Button.new()
		tb.name = "EncTab_%s" % eid_k
		tb.text = String(spec["short_label"])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0.0, 24.0)
		tb.clip_text = true
		tb.add_theme_font_size_override(&"font_size", 11)
		tb.rotation = 0.0
		tb.pressed.connect(func() -> void: open_encounter(eid_k, _active_slot_id))
		tab_row.add_child(tb)
		_tab_buttons[eid_k] = tb

	var sep1 := HSeparator.new()
	sep1.rotation = 0.0
	root_vb.add_child(sep1)

	# Roadside Status Cards (2x2 crisp cards)
	var tel_hdr := Label.new()
	tel_hdr.text = "ROAD REPORT"
	tel_hdr.theme_type_variation = &"SectionLabel"
	tel_hdr.rotation = 0.0
	root_vb.add_child(tel_hdr)

	_telemetry_grid = GridContainer.new()
	_telemetry_grid.name = "EncounterTelemetryGrid"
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

	# Up to 4 Interactive Action Buttons (dynamically hides slot 3 for 3-action encounters)
	var act_hdr := Label.new()
	act_hdr.text = "ROADSIDE ACTIONS"
	act_hdr.theme_type_variation = &"SectionLabel"
	act_hdr.rotation = 0.0
	root_vb.add_child(act_hdr)

	_action_rows.clear()
	_action_buttons.clear()
	_action_hints.clear()
	for i in 4:
		var avb := VBoxContainer.new()
		avb.add_theme_constant_override(&"separation", 1)
		avb.rotation = 0.0
		root_vb.add_child(avb)
		_action_rows.append(avb)

		var btn := Button.new()
		btn.name = "EncounterActionButton%d" % i
		btn.text = "Action %d" % (i + 1)
		btn.custom_minimum_size = Vector2(0.0, 29.0)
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
		hlbl.name = "EncounterActionHint%d" % i
		hlbl.text = ""
		hlbl.theme_type_variation = &"SubtitleLabel"
		hlbl.add_theme_font_size_override(&"font_size", 11)
		hlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hlbl.rotation = 0.0
		avb.add_child(hlbl)
		_action_hints.append(hlbl)

	# Outcome & NoticeFeed / Audio Receipt Panel
	_feed_panel = PanelContainer.new()
	_feed_panel.name = "EncounterOutcomeFeed"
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
	_feed_badge_lbl.name = "EncounterOutcomeBadge"
	_feed_badge_lbl.text = "ROADSIDE PARLEY"
	_feed_badge_lbl.theme_type_variation = &"SectionLabel"
	_feed_badge_lbl.add_theme_font_size_override(&"font_size", 11)
	_feed_badge_lbl.add_theme_color_override(&"font_color", Color.html("#f4cf6b"))
	_feed_badge_lbl.rotation = 0.0
	fvb.add_child(_feed_badge_lbl)

	_feed_detail_lbl = Label.new()
	_feed_detail_lbl.name = "EncounterOutcomeDetail"
	_feed_detail_lbl.text = "Choose an action above to trade, collect patrol bounties, or hear a valley ballad."
	_feed_detail_lbl.add_theme_font_size_override(&"font_size", 12)
	_feed_detail_lbl.add_theme_color_override(&"font_color", Color.html("#f0e7d6"))
	_feed_detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feed_detail_lbl.rotation = 0.0
	fvb.add_child(_feed_detail_lbl)

	_feed_audio_lbl = Label.new()
	_feed_audio_lbl.name = "EncounterOutcomeAudio"
	_feed_audio_lbl.text = ""
	_feed_audio_lbl.visible = false
	_feed_audio_lbl.theme_type_variation = &"SubtitleLabel"
	_feed_audio_lbl.add_theme_font_size_override(&"font_size", 10)
	_feed_audio_lbl.add_theme_color_override(&"font_color", Color.html("#b5d69c"))
	_feed_audio_lbl.rotation = 0.0
	fvb.add_child(_feed_audio_lbl)

	_footer_lbl = Label.new()
	_footer_lbl.name = "EncounterFooterLabel"
	_footer_lbl.text = "E Interact · Esc Close"
	_footer_lbl.theme_type_variation = &"SubtitleLabel"
	_footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer_lbl.add_theme_font_size_override(&"font_size", 10)
	_footer_lbl.rotation = 0.0
	root_vb.add_child(_footer_lbl)

	_apply_modal_theme()


func _on_action_button_pressed(idx: int) -> void:
	if not is_modal_open() or not _by_id.has(_active_encounter_id):
		return
	var acts: Array = (_by_id[_active_encounter_id] as Dictionary).get("actions", []) as Array
	if idx < 0 or idx >= acts.size():
		return
	var act_id := String((acts[idx] as Dictionary).get("id", ""))
	if act_id != "":
		perform_encounter_action(_active_encounter_id, act_id, _active_slot_id)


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
		_action_buttons[i].custom_minimum_size = Vector2(0.0, 26.0 if compact else 32.0)
		_action_buttons[i].add_theme_font_size_override(&"font_size", 12 if compact else 13)
		_action_hints[i].add_theme_font_size_override(&"font_size", 10 if compact else 11)

	var panel_w := clampf(vs.x * (0.43 if compact else 0.36), 510.0, 670.0)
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


func _build_telemetry_tiles(encounter_id: String, slot_id: int) -> Array[Dictionary]:
	var slot_rec := register_slot(slot_id)
	var counts: Dictionary = slot_rec["action_counts"] as Dictionary
	match encounter_id:
		"salt_caravan":
			var cid := int(slot_rec.get("caravan_id", 0))
			var car := caravan_sim.get_caravan(cid)
			var salt_left := 0
			for rv: Variant in (car.get("cargo", []) as Array):
				if rv is Dictionary and String((rv as Dictionary).get("good_id", "")) == "salt":
					salt_left = int((rv as Dictionary).get("qty", 0))
			var house := String(car.get("merchant_house", "Redmere Salt Factors"))
			return [
				{"k": "CARAVAN HOUSE & ESCORT", "v": "%s · Escort %d" % [house, int(car.get("escort_strength", 14))]},
				{"k": "POUCH & BARTER", "v": "%d cp · Salt x%d · Pelts x%d" % [int(slot_rec["coin_cp"]), int(slot_rec["salt_provisions"]), int(slot_rec["valley_pelts"])]},
				{"k": "WAGON CARGO & ROUTE", "v": "Salt Barrels %d · Value %d cp" % [salt_left, int(car.get("cargo_value_cp", 0))]},
				{"k": "TRADE RUMOURS & AUDITS", "v": "%d Rumours · %d Manifest Audits" % [(slot_rec["rumours_purchased"] as Array).size(), int(slot_rec["manifest_audits"])]},
			]

		"road_patrol":
			var bstate := wildlife_sim.get_biome_state("temperate_woodland")
			var comp := mercenary_sim.get_company(int(slot_rec.get("company_id", 0)))
			var wolves := int(bstate.get("predator_pop", 0)) / 1000
			var raid_pct := int(bstate.get("road_raid_pressure", 0)) / 1000
			return [
				{"k": "PREDATOR THREAT", "v": "%d Dire Wolves · %d%% Road-Raid Risk" % [wolves, raid_pct]},
				{"k": "HEARTHGUARD BANNER", "v": "%d Watchmen · Morale %d%%" % [int(comp.get("headcount", 12)), int(comp.get("morale_bp", 7800)) / 100]},
				{"k": "BOUNTY STIPENDS & COIN", "v": "%d Claims (+%d cp) · Pouch %d cp" % [int(slot_rec["bounty_stipends_claimed"]), int(slot_rec["total_bounty_cp"]), int(slot_rec["coin_cp"])]},
				{"k": "PATROL LOG & SIGHTINGS", "v": "%d Sightings · %d Rally Checks" % [int(slot_rec["sightings_logged"]), int(slot_rec["rally_checks"])]},
			]

		_:
			var f_slot := festival_sim.get_slot_state(slot_id)
			var mood_lbl := String(slot_rec.get("last_music_mood", "")).replace("_", " ").capitalize()
			if mood_lbl == "":
				mood_lbl = "Quiet Road"
			return [
				{"k": "SEASON & FESTIVAL LORE", "v": "%s · Year %d · Renown %d" % [festival_sim.current_season, festival_sim.current_year, int(f_slot.get("renown", 20))]},
				{"k": "VALLEY AIR & BALLADS", "v": "%s · %d Ballads Heard" % [mood_lbl, int(slot_rec["ballads_heard"])]},
				{"k": "CHRONICLE VERSES & MORALE", "v": "%d Verses · Morale %d/100" % [int(slot_rec["verses_commissioned"]), int(slot_rec["morale_points"])]},
				{"k": "ROAD TALES & JOURNAL", "v": "%d Tales · %d Notes (%d actions)" % [int(slot_rec["road_tales_shared"]), (slot_rec["journal_notes"] as Array).size(), int(counts.get("wandering_minstrel", 0))]},
			]


func _refresh_modal() -> void:
	if _modal_panel == null or not is_instance_valid(_modal_panel) or not _by_id.has(_active_encounter_id):
		return
	var spec: Dictionary = _by_id[_active_encounter_id] as Dictionary
	var slot_rec := register_slot(_active_slot_id)
	var accent := Color.html(String(spec["accent_hex"]))

	_modal_eyebrow.text = "%s · VALLEY ROAD" % [
		_session.settlement_name().to_upper() if _session != null else "DRAIDOR",
	]
	_modal_title.text = String(spec["title"])
	_modal_subtitle.text = String(spec["sim_label"])
	_modal_motto.text = String(spec["motto"])

	var short_tabs := {
		"salt_caravan": "Salt Caravan",
		"road_patrol": "Road Patrol",
		"wandering_minstrel": "Minstrel",
	}
	var counts: Dictionary = slot_rec["action_counts"] as Dictionary
	for eid_k: String in ENCOUNTER_ORDER:
		if not _tab_buttons.has(eid_k):
			continue
		var tb: Button = _tab_buttons[eid_k] as Button
		var cnt := int(counts.get(eid_k, 0))
		var mark := "▸ " if eid_k == _active_encounter_id else ""
		tb.text = "%s%s (%d)" % [mark, String(short_tabs.get(eid_k, eid_k)), cnt]
		tb.theme_type_variation = &"PrimaryButton" if eid_k == _active_encounter_id else &""

	var tiles := _build_telemetry_tiles(_active_encounter_id, _active_slot_id)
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

	var last_badge := String((slot_rec["last_badge_by_encounter"] as Dictionary).get(_active_encounter_id, ""))
	var last_detail := String((slot_rec["last_summary_by_encounter"] as Dictionary).get(_active_encounter_id, ""))
	if last_badge != "":
		_feed_badge_lbl.text = last_badge
		_feed_detail_lbl.text = last_detail
		_feed_audio_lbl.text = ""
		_feed_audio_lbl.visible = false
	else:
		_feed_badge_lbl.text = String(spec["short_label"]).to_upper()
		_feed_detail_lbl.text = "Choose an action above to speak with %s." % String(spec["title"])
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
		"state_tag_i64": ENCOUNTER_STATE_TAG | _total_actions,
		"total_actions": _total_actions,
		"patrol_elapsed_ms": _patrol_elapsed_ms,
		"chronicle_synced": _chronicle_synced,
		"slots": slots_out,
		"sub_sims": {
			"caravan": caravan_sim.export_state_dict(true),
			"rumour": rumour_sim.export_state_dict(true),
			"wildlife": RealmRng.decode_json_safe(wildlife_sim.export_state_dict()),
			"mercenary": mercenary_sim.export_state_dict(true),
			"festival": festival_sim.export_state_dict(true),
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

	if smap.get("caravan") is Dictionary:
		var rc := caravan_sim.import_state_dict(smap["caravan"], true)
		if not bool(rc.get("ok", false)):
			return false
	if smap.get("rumour") is Dictionary:
		var rr := rumour_sim.import_state_dict(smap["rumour"], true)
		if not bool(rr.get("ok", false)):
			return false
	if smap.get("wildlife") is Dictionary:
		var wild_enc: Variant = RealmRng.encode_json_safe(smap["wildlife"], true)
		if wild_enc is Dictionary:
			wildlife_sim.import_state_dict(wild_enc as Dictionary)
	if smap.get("mercenary") is Dictionary:
		var rm := mercenary_sim.import_state_dict(smap["mercenary"], true)
		if not bool(rm.get("ok", false)):
			return false
	if smap.get("festival") is Dictionary:
		var rf := festival_sim.import_state_dict(smap["festival"], true)
		if not bool(rf.get("ok", false)):
			return false

	world_seed = int(root_d.get("world_seed", world_seed))
	_total_actions = int(root_d.get("total_actions", 0))
	_patrol_elapsed_ms = posmod(int(root_d.get("patrol_elapsed_ms", 4000)), PATROL_CYCLE_MS)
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
				"person_id", "caravan_id", "company_id", "merc_contract_id",
				"coin_cp", "salt_provisions", "valley_pelts", "rumour_cursor",
				"manifest_audits", "threat_reports", "bounty_stipends_claimed",
				"total_bounty_cp", "sightings_logged", "rally_checks",
				"morale_points", "ballads_heard", "verses_commissioned",
				"ballad_cursor", "road_tales_shared",
			]:
				sr[ik] = int(sr.get(ik, 0))
			if sr.get("action_counts") is Dictionary:
				var ac: Dictionary = sr["action_counts"] as Dictionary
				for ak: Variant in ac.keys():
					ac[String(ak)] = int(ac[ak])
			_slot_states[sid] = sr

	_apply_patrol_kinematics()
	if _modal_open:
		_refresh_modal()
	return true


func state_digest() -> String:
	_ensure_simulators()
	return RealmRng.hash_variant({
		"state": export_state_dict(),
		"sub_digests": {
			"caravan": caravan_sim.state_hash(),
			"rumour": rumour_sim.state_hash(),
			"wildlife": wildlife_sim.state_digest(),
			"mercenary": mercenary_sim.state_hash(),
			"festival": festival_sim.state_hash(),
		},
	})
