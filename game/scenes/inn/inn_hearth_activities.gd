class_name InnHearthActivities
extends Node3D
## Wave 8C — Sunken Flagon Inn Hearthside Tavern Activities.
##
## Mounts 3 grounded, non-overlapping interactive hearthside stations on the taproom floor
## of The Sunken Flagon Inn (strictly clear of the entrance spawn corridor, Marta behind
## the bar, tables, stair, water butt, NW well/thatch, and every regular's seat/walk path):
##   1. taproom_hearth      -> Taproom Kettle & Mead Cask (CampcraftHearthSim + ItemLedger + SoundBank)
##   2. knucklebones_table  -> Tavern Knucklebones & Hazard Dice Table (DeterministicRng STREAM_PLR_GAMBLE)
##   3. inn_bounty_post     -> The Flagon Hearthside Bounty & Rumour Post (PlayerQuestLog + RumourContractEngine + NoticeFeed)
##
## Interactive upright Hearthfolk UiSkin overlay (CanvasLayer):
##   - Opens via proximity + canonical `interact` InputMap action or `open_activity(station_id, slot_id)`
##   - Closes cleanly via canonical `menu_back` / `pause` / `ui_cancel` actions, Close button,
##     or mutual suppression from DialoguePanel / PauseMenu / WorldHudOrchestrator
##   - Strictly upright (0.0 rad rotation on every Control), WCAG AA contrast, zero clipping
##     at both 1280x720 and 1920x1080 viewports
##
## Strictly MULTIPLAYER_READY & deterministic:
##   - ALL per-player silver, stamina, dice, goodwill, and contract state strictly keyed by `slot_id: int`
##   - ZERO player singletons, ZERO raw key/mouse constants, ZERO raw engine RNG calls
##   - JSON-safe `export_state_dict() -> Dictionary` and `import_state_dict(state: Dictionary) -> bool`
##     (ZERO var_to_bytes, ZERO store_var)
##   - 0-orphan idempotent teardown via `prepare_for_teardown()`.

signal activity_opened(slot_id: int, station_id: String)
signal activity_closed(slot_id: int, station_id: String)
signal activity_action_performed(slot_id: int, station_id: String, action_id: String, receipt: Dictionary)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const ModalCard := preload("res://ui/kit/modal_card.gd")
const DeterministicRng := preload("res://core/rng.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const _KeyCapKit = preload("res://ui/kit/ui_keycap.gd")
const PlainWords := preload("res://ui/kit/plain_words.gd")
const PropBakerT := preload("res://world/prop_baker.gd")
const CampcraftSimT := preload("res://travel/campcraft/campcraft_hearth_sim.gd")
const RumourEngineT := preload("res://quests/emergent/rumour_contract_engine.gd")

const SCHEMA_FORMAT := "realm_inn_hearth_activities/1"
const SCHEMA_VERSION := 1
const MAX_SLOT_ID := 120
const DEFAULT_STARTING_SILVER := 45
const INTERACT_RADIUS_M := 2.9

## Taproom pricing & stakes (in silver coins).
const PRICE_SPICED_ALE := 3
const PRICE_MUTTON_STEW := 6
const PRICE_BUY_ROUND := 12
const PROVISION_SILVER_STIPEND := 10
const VALID_STAKES: Array[int] = [5, 10, 20]
const MAX_PRESSES_PER_HAND := 2

## Strictly positive 64-bit domain tag (> 2^53 - 1) exercising lossless $i64 JSON persistence.
const ACTIVITY_STATE_TAG := 0x6C00000000000000

const STATION_ORDER: Array[String] = [
	"taproom_hearth",
	"knucklebones_table",
	"inn_bounty_post",
]

## Grounded taproom floor voxel coordinates (FY = 48 = DungeonBuilder.FY).
## Verified strictly clear of entrance corridor, Marta's bar, NW well/thatch,
## trestle & round tables, stair foot, water butt, and all 9 regulars' seats.
const STATION_SPECS: Array[Dictionary] = [
	{
		"id": "taproom_hearth",
		"title": "inn.hearth_activities.the_taproom_kettle",
		"short_label": "inn.hearth_activities.taproom_kettle",
		"prompt_label": "inn.hearth_activities.use_taproom_kettle_mead_cask",
		"verb": "inn.hearth_activities.warm_your_hands_at_the_kettle",
		"subtitle": "inn.hearth_activities.spiced_ale_mutton_stew_and_a",
		"voxel": Vector3(282.0, 48.0, 402.0),
		"yaw_deg": 0.0,
		"accent_hex": "#9b3d1e",
		"motto": "inn.hearth_activities.spiced_ale_mutton_stew_and",
		"actions": [
			{
				"id": "order_spiced_ale",
				"label": "inn.hearth_activities.n_1_order_spiced_hearth_ale_3",
				"hint": "inn.hearth_activities.warms_you_to_the_boots",
				"cue": "ui_coin_clink",
			},
			{
				"id": "eat_mutton_stew",
				"label": "inn.hearth_activities.n_2_eat_roasted_mutton_stew_6",
				"hint": "inn.hearth_activities.hot_thick_and_it_mends_you",
				"cue": "ui_coin_clink",
			},
			{
				"id": "buy_round_regulars",
				"label": "inn.hearth_activities.n_3_buy_the_regulars_a_round_12",
				"hint": "inn.hearth_activities.they_will_remember_it_and_they",
				"cue": "ui_notice_chime",
			},
		],
	},
	{
		"id": "knucklebones_table",
		"title": "inn.hearth_activities.the_dice_table",
		"short_label": "inn.hearth_activities.knucklebones",
		"prompt_label": "inn.hearth_activities.play_knucklebones_hazard_dice",
		"verb": "inn.hearth_activities.sit_in_on_the_knucklebones",
		"subtitle": "inn.hearth_activities.two_bone_dice_against_whoever",
		"voxel": Vector3(264.0, 48.0, 530.0),
		"yaw_deg": 180.0,
		"accent_hex": "#8a5a18",
		"motto": "inn.hearth_activities.a_brass_cup_bone_dice_and_a",
		"actions": [
			{
				"id": "cycle_stake",
				"label": "inn.hearth_activities.n_1_set_the_stake_5_10_or_20",
				"hint": "inn.hearth_activities.say_what_you_will_risk",
				"cue": "ui_coin_clink",
			},
			{
				"id": "roll_bones",
				"label": "inn.hearth_activities.n_2_roll_the_bones",
				"hint": "inn.hearth_activities.two_dice_against_the_house",
				"cue": "dice_throw",
			},
			{
				"id": "press_double",
				"label": "inn.hearth_activities.n_3_double_the_stake",
				"hint": "inn.hearth_activities.roll_again_for_twice_as_much_a",
				"cue": "ui_coin_clink",
			},
			{
				"id": "stand_settle",
				"label": "inn.hearth_activities.n_4_stand",
				"hint": "inn.hearth_activities.let_the_house_roll_and_settle",
				"cue": "ui_notice_chime",
			},
		],
	},
	{
		"id": "inn_bounty_post",
		"title": "inn.hearth_activities.the_rumour_post",
		"short_label": "inn.hearth_activities.bounty_post",
		"prompt_label": "inn.hearth_activities.read_flagon_bounty_rumour_post",
		"verb": "inn.hearth_activities.read_the_bounty_notices",
		"subtitle": "inn.hearth_activities.bills_writs_and_rumours_pinned",
		"voxel": Vector3(242.0, 48.0, 401.0),
		"yaw_deg": 0.0,
		"accent_hex": "#7a2a22",
		"motto": "inn.hearth_activities.a_post_by_the_door_thick_with",
		"actions": [
			{
				"id": "inspect_valley_contracts",
				"label": "inn.hearth_activities.n_1_read_the_bills",
				"hint": "inn.hearth_activities.who_wants_what_done_and_for_how",
				"cue": "page_turn",
			},
			{
				"id": "take_bill",
				"label": "inn.hearth_activities.n_2_take_the_first_bill",
				"hint": "inn.hearth_activities.put_your_name_to_it_it_goes_in",
				"cue": "ui_notice_chime",
			},
			{
				"id": "pin_local_rumour",
				"label": "inn.hearth_activities.n_3_pin_up_a_rumour",
				"hint": "inn.hearth_activities.say_something_and_see_who",
				"cue": "ui_notice_chime",
			},
			{
				"id": "collect_warmth_provision",
				"label": "inn.hearth_activities.n_4_take_martas_road_money",
				"hint": "inn.hearth_activities.ten_coppers_for_anyone_the_road",
				"cue": "ui_coin_clink",
			},
		],
	},
]

const BILLS := 3                    # so many hang on the post

## Tests only: "own_bill": the post offers a job of its own that stands in nobody's book, as it did (QA AUDIT_13, row 2).
static var planted := ""

const LOCAL_RUMOUR_POOL: Array[String] = [
	"inn.hearth_activities.salt_carters_swear_lantern",
	"inn.hearth_activities.brannoc_ashby_insists_someone",
	"inn.hearth_activities.martas_cellar_kegs_run_two",
	"inn.hearth_activities.old_wendel_heard_iron_hooves_on",
	"inn.hearth_activities.sister_odile_copied_a_weathered",
	"inn.hearth_activities.pip_larkspur_tuned_a_new_ballad",
]

var world_seed: int = 0x5EED
var default_slot: int = 0

## Live underlying canonical simulators (RefCounted; strictly slot-keyed).
var campcraft_sim: CampcraftHearthSim = null
var rumour_engine: RumourContractEngine = null

## Optional scene bindings (never static / singleton).
var _scene: Node3D = null
var _quest_log: PlayerQuestLog = null
var _item_ledger: ItemLedger = null
var _notice_feed: NoticeFeed = null
var _sound_bank: SoundBank = null
var _caption_strip: CaptionStrip = null
var _world_hud: WorldHudOrchestrator = null
var _hud: Node = null
var _settlement_id: int = 1
var _journey := Callable()                    # () -> ValleySession of the journey this evening belongs to, null in an inn of its own
var _owns_quest_log: bool = false
var _owns_rumour_engine: bool = false

## Grounded station geometry & registry.
var _stations: Array[Dictionary] = []
var _by_id: Dictionary = {}
var _visual_nodes: Array[Node3D] = []
var _world_labels: Array[Label3D] = []

## Per-slot isolated tavern state (slot_id: int -> Dictionary).
var _slots: Dictionary = {}
var _action_seq: int = 0
var _last_receipt: Dictionary = {}
var _audio_receipts: Array[Dictionary] = []

## Interactive upright Hearthfolk UiSkin overlay.
var _modal_layer: CanvasLayer = null
var _modal_panel: PanelContainer = null
var _modal_eyebrow: Label = null
var _modal_title: Label = null
var _modal_subtitle: Label = null
var _modal_close_btn: Button = null
var _tab_buttons: Dictionary = {}          # station_id -> Button
var _telemetry_tiles: Array[Dictionary] = []
var _action_buttons: Array[Button] = []
var _action_hints: Array[Label] = []
var _feed_panel: PanelContainer = null
var _feed_badge_lbl: Label = null
var _feed_detail_lbl: Label = null
var _feed_meta_lbl: Label = null
var _footer_lbl: Label = null

var _active_station_id: String = ""
var _active_slot_id: int = 0
var _modal_open: bool = false
var _text_scale: float = 1.0
var _vp_connected: bool = false
var _torn_down: bool = false


func _init(p_seed: int = 0x5EED) -> void:
	world_seed = p_seed
	_ensure_simulators()


func _ready() -> void:
	name = "InnHearthActivities"
	_ensure_simulators()
	_ensure_modal_built()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.connect(_on_viewport_resized)
		_vp_connected = true


func _exit_tree() -> void:
	prepare_for_teardown()


# ==============================================================================
# Lifecycle, Bindings & 0-Orphan Teardown
# ==============================================================================

func _ensure_simulators() -> void:
	if campcraft_sim == null:
		campcraft_sim = CampcraftSimT.new(world_seed + 117)
	if rumour_engine == null:
		rumour_engine = RumourEngineT.new(world_seed + 303, 1440)
		_owns_rumour_engine = true
	if _quest_log == null:
		_quest_log = PlayerQuestLog.new()
		_owns_quest_log = true


## Binds live InnEvening scene services (zero singletons; strictly slot-aware).
func bind_context(ctx: Dictionary) -> void:
	if ctx.has("world_seed") and int(ctx["world_seed"]) != 0 and _action_seq == 0 and _slots.is_empty():
		world_seed = int(ctx["world_seed"])
		campcraft_sim = null
		if _owns_rumour_engine:
			rumour_engine = null
	if ctx.has("default_slot"):
		default_slot = clampi(int(ctx["default_slot"]), 0, MAX_SLOT_ID)
	elif ctx.has("slot"):
		default_slot = clampi(int(ctx["slot"]), 0, MAX_SLOT_ID)
	if ctx.get("scene") is Node3D:
		_scene = ctx["scene"] as Node3D
	if ctx.has("settlement_id") and int(ctx["settlement_id"]) > 0:
		_settlement_id = int(ctx["settlement_id"])
	if ctx.get("quest_log") is PlayerQuestLog:
		_quest_log = ctx["quest_log"] as PlayerQuestLog
		_owns_quest_log = false
	if ctx.get("item_ledger") is ItemLedger:
		_item_ledger = ctx["item_ledger"] as ItemLedger
	if ctx.get("notice_feed") is NoticeFeed:
		_notice_feed = ctx["notice_feed"] as NoticeFeed
	if ctx.get("sound_bank") is SoundBank:
		_sound_bank = ctx["sound_bank"] as SoundBank
	if ctx.get("caption_strip") is CaptionStrip:
		_caption_strip = ctx["caption_strip"] as CaptionStrip
	if ctx.get("world_hud") is WorldHudOrchestrator:
		_world_hud = ctx["world_hud"] as WorldHudOrchestrator
		if _world_hud.rumour_engine is RumourContractEngine:
			rumour_engine = _world_hud.rumour_engine
			_owns_rumour_engine = false
	if ctx.get("rumour_engine") is RumourContractEngine:
		rumour_engine = ctx["rumour_engine"] as RumourContractEngine
		_owns_rumour_engine = false
	if ctx.get("journey") is Callable:
		_journey = ctx["journey"]
	if ctx.get("hud") is Node:
		_hud = ctx["hud"] as Node

	_ensure_simulators()
	if _notice_feed != null:
		if _owns_quest_log and _quest_log != null:
			_quest_log.attach_notice_feed(_notice_feed)
		if rumour_engine != null:
			rumour_engine.attach_notice_feed(_notice_feed)
	register_slot(default_slot)
	# Sound and captions join after the hearth is laid: setting up the taproom's fire is not news to the player
	# (its receipt, "Pitched Stone Ring Hearth (net warmth ..)", used to reach the caption pill on arrival).
	if _sound_bank != null and is_instance_valid(_sound_bank):
		campcraft_sim.attach_sound_bank(_sound_bank)
	if _caption_strip != null and is_instance_valid(_caption_strip):
		campcraft_sim.attach_caption_strip(default_slot, _caption_strip)


func prepare_for_teardown() -> void:
	if _torn_down:
		return
	_torn_down = true
	_modal_open = false
	_active_station_id = ""
	if _vp_connected:
		var vp := get_viewport()
		if vp != null and vp.size_changed.is_connected(_on_viewport_resized):
			vp.size_changed.disconnect(_on_viewport_resized)
		_vp_connected = false

	if campcraft_sim != null:
		campcraft_sim.detach_audio()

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
	_modal_close_btn = null
	_tab_buttons.clear()
	_telemetry_tiles.clear()
	_action_buttons.clear()
	_action_hints.clear()
	_feed_panel = null
	_feed_badge_lbl = null
	_feed_detail_lbl = null
	_feed_meta_lbl = null
	_footer_lbl = null

	for ch in get_children():
		remove_child(ch)
		ch.free()

	_scene = null
	_quest_log = null
	_item_ledger = null
	_notice_feed = null
	_sound_bank = null
	_caption_strip = null
	_world_hud = null
	_hud = null


func _clear_visual_nodes() -> void:
	for n: Node3D in _visual_nodes:
		if is_instance_valid(n):
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
	_visual_nodes.clear()
	_world_labels.clear()
	_stations.clear()
	_by_id.clear()


# ==============================================================================
# Grounded 3D Taproom Station Construction (Floor-Flush, Zero Ray Obstruction)
# ==============================================================================

func build_stations(scene_ref: Node3D = null, build_visuals: bool = true) -> Array[Dictionary]:
	_clear_visual_nodes()
	_ensure_simulators()
	if scene_ref != null:
		_scene = scene_ref
	var floor_y := _resolve_floor_y()

	for spec: Dictionary in ScreenWords.said(STATION_SPECS):
		var vox: Vector3 = spec["voxel"] as Vector3
		var wpos := _voxel_to_world(vox)
		wpos.y = floor_y
		var rec := {
			"id": String(spec["id"]),
			"title": String(spec["title"]),
			"short_label": String(spec["short_label"]),
			"prompt_label": String(spec["prompt_label"]),
			"verb": String(spec.get("verb", spec["prompt_label"])),
			"subtitle": String(spec["subtitle"]),
			"voxel": vox,
			"world_pos": wpos,
			"yaw_deg": float(spec.get("yaw_deg", 0.0)),
			"accent_hex": String(spec["accent_hex"]),
			"motto": String(spec["motto"]),
			"actions": (spec["actions"] as Array).duplicate(true),
			"grounded": wpos.is_finite() and is_equal_approx(wpos.y, floor_y),
		}
		_stations.append(rec)
		_by_id[String(rec["id"])] = rec

		if build_visuals:
			var st_node := _build_station_visual(rec)
			PropBakerT.bake_owned(st_node, self, true, true, 0.15)   # WS9: the station's boxes draw as one mesh (WS9b: + per held material; tiny parts cast none)
			add_child(st_node)
			_visual_nodes.append(st_node)

	return list_stations()


## P1 perf (round six): a staged build calls build_stations(scene, false), then this once a frame; it adds the next
## station's visual, built and baked exactly as build_stations does. True once every station has one.
func build_next_station_visual() -> bool:
	var i := _visual_nodes.size()
	if i < _stations.size():
		var st_node := _build_station_visual(_stations[i])
		PropBakerT.bake_owned(st_node, self, true, true, 0.15)
		add_child(st_node)
		_visual_nodes.append(st_node)
	return _visual_nodes.size() >= _stations.size()


func _voxel_to_world(v: Vector3) -> Vector3:
	if _scene != null and _scene.has_method(&"vpos"):
		return _scene.call(&"vpos", v) as Vector3
	var s := 1.0 / 16.0
	var off := Vector3(-DungeonBuilder.NX / 2.0, 0.0, -DungeonBuilder.NZ / 2.0)
	return (v + off) * s


func _resolve_floor_y() -> float:
	return _voxel_to_world(Vector3(200.0, float(DungeonBuilder.FY), 450.0)).y


func set_world_labels_visible(vis: bool) -> void:
	for lbl: Label3D in _world_labels:
		if is_instance_valid(lbl):
			lbl.visible = vis


static func _make_mat(col: Color, rough: float = 0.86, metal: float = 0.0, emit_energy: float = 0.0, emit_col: Color = Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = emit_col if emit_col != Color.BLACK else col
		m.emission_energy_multiplier = emit_energy
	return m


static func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func _build_station_visual(rec: Dictionary) -> Node3D:
	var st_id := String(rec["id"])
	var root_n := Node3D.new()
	root_n.name = "InnActivity_%s" % st_id
	root_n.position = rec["world_pos"] as Vector3
	root_n.rotation_degrees.y = float(rec.get("yaw_deg", 0.0))

	var mat_oak := _make_mat(Color(0.39, 0.25, 0.14), 0.86)
	var mat_dark_oak := _make_mat(Color(0.24, 0.15, 0.09), 0.89)
	var mat_plank := _make_mat(Color(0.49, 0.33, 0.19), 0.84)
	var mat_stone := _make_mat(Color(0.35, 0.33, 0.30), 0.94)
	var mat_iron := _make_mat(Color(0.18, 0.19, 0.21), 0.46, 0.72)
	var mat_brass := _make_mat(Color(0.82, 0.64, 0.25), 0.30, 0.78)
	var mat_silver := _make_mat(Color(0.84, 0.85, 0.88), 0.24, 0.85)
	var mat_baize := _make_mat(Color(0.18, 0.32, 0.20), 0.92)
	var mat_bone := _make_mat(Color(0.94, 0.90, 0.79), 0.62)
	var mat_wax := _make_mat(Color(0.95, 0.89, 0.72), 0.76)
	var mat_seal := _make_mat(Color(0.62, 0.14, 0.12), 0.52)
	var mat_parchment := _make_mat(Color(0.90, 0.83, 0.66), 0.90)
	var mat_parchment_alt := _make_mat(Color(0.85, 0.77, 0.59), 0.92)
	var mat_stew := _make_mat(Color(0.76, 0.36, 0.12), 0.35, 0.0, 0.45, Color(0.92, 0.44, 0.12))
	var mat_ember := _make_mat(Color(1.0, 0.44, 0.12), 0.38, 0.0, 2.4, Color(1.0, 0.46, 0.10))
	var mat_flame := _make_mat(Color(1.0, 0.82, 0.38), 0.20, 0.0, 3.2, Color(1.0, 0.72, 0.24))

	match st_id:
		"taproom_hearth":
			# Grounded stone hearth apron & heavy oak serving counter
			_add_box(root_n, Vector3(1.24, 0.06, 0.68), Vector3(0.0, 0.03, 0.0), mat_stone)
			for lx: float in [-0.52, 0.52]:
				for lz: float in [-0.24, 0.24]:
					_add_box(root_n, Vector3(0.10, 0.74, 0.10), Vector3(lx, 0.43, lz), mat_dark_oak)
			_add_box(root_n, Vector3(1.16, 0.08, 0.58), Vector3(0.0, 0.34, 0.0), mat_dark_oak)
			_add_box(root_n, Vector3(1.22, 0.10, 0.64), Vector3(0.0, 0.82, 0.0), mat_oak)
			# Iron ember brazier grate + bubbling cast-iron stew cauldron on left half
			_add_cyl(root_n, 0.22, 0.25, 0.08, Vector3(-0.32, 0.91, 0.0), mat_iron)
			_add_cyl(root_n, 0.17, 0.17, 0.05, Vector3(-0.32, 0.96, 0.0), mat_ember)
			_add_cyl(root_n, 0.22, 0.18, 0.28, Vector3(-0.32, 1.11, 0.0), mat_iron)
			_add_cyl(root_n, 0.24, 0.24, 0.04, Vector3(-0.32, 1.24, 0.0), mat_iron)
			_add_cyl(root_n, 0.19, 0.19, 0.03, Vector3(-0.32, 1.245, 0.0), mat_stew)
			# Wooden ladle leaning out of stew kettle
			_add_box(root_n, Vector3(0.03, 0.34, 0.03), Vector3(-0.24, 1.34, 0.05), mat_plank, Vector3(14.0, 0.0, -24.0))
			# Coopered oak mead cask on timber chocks with iron hoops & brass spigot on right half
			_add_box(root_n, Vector3(0.32, 0.08, 0.10), Vector3(0.28, 0.91, -0.14), mat_dark_oak)
			_add_box(root_n, Vector3(0.32, 0.08, 0.10), Vector3(0.28, 0.91, 0.14), mat_dark_oak)
			_add_cyl(root_n, 0.19, 0.19, 0.44, Vector3(0.28, 1.10, 0.0), mat_plank, Vector3(90.0, 0.0, 0.0))
			for hz: float in [-0.14, 0.14]:
				_add_cyl(root_n, 0.20, 0.20, 0.035, Vector3(0.28, 1.10, hz), mat_iron, Vector3(90.0, 0.0, 0.0))
			_add_box(root_n, Vector3(0.04, 0.04, 0.10), Vector3(0.28, 1.04, 0.26), mat_brass)
			_add_box(root_n, Vector3(0.03, 0.07, 0.03), Vector3(0.28, 1.08, 0.29), mat_brass)
			# Rear wooden tankard rack holding 3 pewter/oak tankards
			_add_box(root_n, Vector3(0.06, 0.56, 0.06), Vector3(-0.54, 1.14, -0.26), mat_dark_oak)
			_add_box(root_n, Vector3(0.06, 0.56, 0.06), Vector3(0.54, 1.14, -0.26), mat_dark_oak)
			_add_box(root_n, Vector3(1.14, 0.05, 0.12), Vector3(0.0, 1.38, -0.24), mat_oak)
			for tx: float in [-0.26, 0.0, 0.26]:
				_add_cyl(root_n, 0.045, 0.052, 0.13, Vector3(tx, 1.47, -0.23), mat_plank)
				_add_cyl(root_n, 0.050, 0.050, 0.02, Vector3(tx, 1.44, -0.23), mat_brass)
				_add_cyl(root_n, 0.050, 0.050, 0.02, Vector3(tx, 1.50, -0.23), mat_brass)

		"knucklebones_table":
			# Grounded heavy oak trestle gaming table with inlaid green baize & flanking tavern stools
			for sx: float in [-0.40, 0.40]:
				_add_box(root_n, Vector3(0.14, 0.10, 0.58), Vector3(sx, 0.05, 0.0), mat_dark_oak)
				_add_box(root_n, Vector3(0.12, 0.62, 0.14), Vector3(sx, 0.40, 0.0), mat_dark_oak)
			_add_box(root_n, Vector3(0.76, 0.08, 0.10), Vector3(0.0, 0.24, 0.0), mat_dark_oak)
			_add_box(root_n, Vector3(1.12, 0.09, 0.74), Vector3(0.0, 0.755, 0.0), mat_oak)
			_add_box(root_n, Vector3(0.86, 0.02, 0.52), Vector3(0.0, 0.805, 0.0), mat_baize)
			# Brass corner trim tacks on table corners
			for cx: float in [-0.46, 0.46]:
				for cz: float in [-0.28, 0.28]:
					_add_box(root_n, Vector3(0.05, 0.03, 0.05), Vector3(cx, 0.805, cz), mat_brass)
			# Hammered brass dice cup & pair of carved ivory bone dice with dark pips
			_add_cyl(root_n, 0.048, 0.038, 0.13, Vector3(-0.22, 0.88, 0.06), mat_brass)
			_add_box(root_n, Vector3(0.065, 0.065, 0.065), Vector3(-0.04, 0.848, 0.08), mat_bone, Vector3(0.0, 22.0, 0.0))
			_add_box(root_n, Vector3(0.065, 0.065, 0.065), Vector3(0.06, 0.848, -0.02), mat_bone, Vector3(0.0, -34.0, 0.0))
			_add_box(root_n, Vector3(0.014, 0.008, 0.014), Vector3(-0.04, 0.883, 0.08), mat_iron)
			_add_box(root_n, Vector3(0.014, 0.008, 0.014), Vector3(0.05, 0.883, -0.03), mat_iron)
			_add_box(root_n, Vector3(0.014, 0.008, 0.014), Vector3(0.07, 0.883, -0.01), mat_iron)
			# Silver stake coin stacks
			_add_cyl(root_n, 0.028, 0.028, 0.045, Vector3(0.20, 0.838, 0.11), mat_silver)
			_add_cyl(root_n, 0.028, 0.028, 0.030, Vector3(0.26, 0.830, 0.07), mat_silver)
			_add_cyl(root_n, 0.028, 0.028, 0.022, Vector3(0.22, 0.826, 0.03), mat_brass)
			# Beeswax tallow candle in brass saucer with glowing flame
			_add_cyl(root_n, 0.075, 0.065, 0.02, Vector3(0.32, 0.822, -0.16), mat_brass)
			_add_cyl(root_n, 0.026, 0.030, 0.16, Vector3(0.32, 0.91, -0.16), mat_wax)
			_add_box(root_n, Vector3(0.024, 0.055, 0.024), Vector3(0.32, 1.02, -0.16), mat_flame)
			# Two grounded tavern stools tucked neatly on the north & south table sides
			for sz_s: float in [-0.52, 0.52]:
				_add_cyl(root_n, 0.16, 0.15, 0.05, Vector3(0.0, 0.44, sz_s), mat_plank)
				for slx: float in [-0.09, 0.09]:
					for slz: float in [-0.09, 0.09]:
						_add_box(root_n, Vector3(0.04, 0.42, 0.04), Vector3(slx, 0.21, sz_s + slz), mat_dark_oak)

		_: # inn_bounty_post
			# Grounded stone plinth + oak cross-foot + chamfered timber notice post
			_add_box(root_n, Vector3(0.76, 0.10, 0.44), Vector3(0.0, 0.05, 0.0), mat_stone)
			_add_box(root_n, Vector3(0.16, 1.98, 0.16), Vector3(0.0, 1.09, -0.02), mat_dark_oak)
			# Framed wooden notice board at eye height + pitched rain-hood
			_add_box(root_n, Vector3(0.92, 0.72, 0.08), Vector3(0.0, 1.38, 0.06), mat_oak)
			_add_box(root_n, Vector3(0.98, 0.06, 0.12), Vector3(0.0, 1.76, 0.07), mat_dark_oak)
			_add_box(root_n, Vector3(0.98, 0.06, 0.12), Vector3(0.0, 1.00, 0.07), mat_dark_oak)
			_add_box(root_n, Vector3(0.06, 0.76, 0.12), Vector3(-0.46, 1.38, 0.07), mat_dark_oak)
			_add_box(root_n, Vector3(0.06, 0.76, 0.12), Vector3(0.46, 1.38, 0.07), mat_dark_oak)
			_add_box(root_n, Vector3(1.06, 0.08, 0.34), Vector3(0.0, 1.84, 0.12), mat_dark_oak, Vector3(16.0, 0.0, 0.0))
			# Pinned parchment bounty bills & rumour sheets with crimson wax seals and brass pins
			_add_box(root_n, Vector3(0.24, 0.30, 0.015), Vector3(-0.24, 1.46, 0.108), mat_parchment)
			_add_box(root_n, Vector3(0.03, 0.03, 0.022), Vector3(-0.24, 1.58, 0.114), mat_brass)
			_add_box(root_n, Vector3(0.045, 0.045, 0.020), Vector3(-0.20, 1.35, 0.114), mat_seal)
			_add_box(root_n, Vector3(0.26, 0.28, 0.015), Vector3(0.04, 1.44, 0.108), mat_parchment_alt)
			_add_box(root_n, Vector3(0.03, 0.03, 0.022), Vector3(0.04, 1.56, 0.114), mat_brass)
			_add_box(root_n, Vector3(0.045, 0.045, 0.020), Vector3(0.08, 1.34, 0.114), mat_seal)
			_add_box(root_n, Vector3(0.22, 0.24, 0.015), Vector3(0.28, 1.48, 0.108), mat_parchment)
			_add_box(root_n, Vector3(0.03, 0.03, 0.022), Vector3(0.28, 1.58, 0.114), mat_brass)
			_add_box(root_n, Vector3(0.24, 0.18, 0.015), Vector3(-0.14, 1.16, 0.108), mat_parchment_alt)
			_add_box(root_n, Vector3(0.22, 0.18, 0.015), Vector3(0.18, 1.18, 0.108), mat_parchment)
			_add_box(root_n, Vector3(0.04, 0.04, 0.020), Vector3(0.22, 1.12, 0.114), mat_seal)
			# Iron bracket arm & warm hanging brass lantern
			_add_box(root_n, Vector3(0.04, 0.04, 0.30), Vector3(0.0, 2.04, 0.12), mat_iron)
			_add_box(root_n, Vector3(0.03, 0.14, 0.03), Vector3(0.0, 1.97, 0.24), mat_iron)
			_add_box(root_n, Vector3(0.14, 0.04, 0.14), Vector3(0.0, 1.90, 0.24), mat_brass)
			_add_box(root_n, Vector3(0.11, 0.16, 0.11), Vector3(0.0, 1.81, 0.24), mat_flame)
			_add_box(root_n, Vector3(0.14, 0.04, 0.14), Vector3(0.0, 1.72, 0.24), mat_brass)

	if DisplayServer.get_name() != "headless":
		var glow := OmniLight3D.new()
		glow.name = "StationGlow"
		glow.shadow_enabled = false
		if st_id == "taproom_hearth":
			glow.light_color = Color("#ffad4d")
			glow.light_energy = 1.35
			glow.omni_range = 3.8
			glow.position = Vector3(-0.18, 1.48, 0.24)
		elif st_id == "knucklebones_table":
			glow.light_color = Color("#ffbe5c")
			glow.light_energy = 1.28
			glow.omni_range = 3.5
			glow.position = Vector3(0.24, 1.24, -0.10)
		else:
			glow.light_color = Color("#ffc870")
			glow.light_energy = 1.18
			glow.omni_range = 3.4
			glow.position = Vector3(0.0, 1.84, 0.34)
		root_n.add_child(glow)

		var lbl := Label3D.new()
		lbl.name = "StationLabel"
		lbl.text = String(rec["short_label"])
		lbl.visible = false   # P4: the HUD prompt names the station in player words; no floating key labels
		lbl.font_size = 24
		lbl.pixel_size = 0.0028
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lbl.modulate = Color("#f7ebd2")
		lbl.outline_modulate = Color(0.09, 0.06, 0.04, 0.94)
		lbl.outline_size = 7
		lbl.position = Vector3(0.0, 2.24 if st_id == "inn_bounty_post" else (1.84 if st_id == "taproom_hearth" else 1.44), 0.0)
		root_n.add_child(lbl)
		_world_labels.append(lbl)

	return root_n


# ==============================================================================
# Station Queries & Proximity Targeting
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


func get_station_positions() -> Dictionary:
	var out := {}
	for s: Dictionary in _stations:
		out[String(s["id"])] = s["world_pos"] as Vector3
	return out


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


func find_targeted_station(eye: Vector3, fwd: Vector3, max_dist_m: float = INTERACT_RADIUS_M) -> Dictionary:
	if not eye.is_finite() or not fwd.is_finite():
		return {}
	var best: Dictionary = {}
	var best_score := 0.0
	for s: Dictionary in _stations:
		var wp: Vector3 = (s["world_pos"] as Vector3) + Vector3(0.0, 1.05, 0.0)
		var to := wp - eye
		var dist := to.length()
		if dist > max_dist_m:
			continue
		var facing := fwd.dot(to / maxf(dist, 0.01))
		var score := facing - dist * 0.16
		if facing > 0.48 and score > best_score:
			best_score = score
			best = s.duplicate(true)
			best["distance_m"] = dist
			best["facing"] = facing
	return best


func get_last_receipt() -> Dictionary:
	return _last_receipt.duplicate(true)


func get_audio_receipts() -> Array[Dictionary]:
	return _audio_receipts.duplicate(true)


# ==============================================================================
# Per-Slot Registration & Isolated State (ZERO Singletons)
# ==============================================================================

func register_slot(slot_id: int, config: Dictionary = {}) -> Dictionary:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	_ensure_simulators()
	if _slots.has(sid):
		return (_slots[sid] as Dictionary).duplicate(true)

	var start_silver := int(config.get("starting_silver", DEFAULT_STARTING_SILVER))
	if _item_ledger != null and _item_ledger.is_slot_active(sid):
		var lst := _item_ledger.slot_state(sid)
		if lst.has("coin"):
			start_silver = maxi(0, int(lst["coin"]))
	var display_name := String(config.get("display_name", ScreenWords.w("inn.hearth_activities.a_wayfarer")))
	var person_id := int(config.get("person_id", 2000 + sid))

	# Register & prime CampcraftHearthSim for this slot with a stocked tavern kitchen hearth.
	var was_muted := AudioServer.is_bus_mute(0)
	if campcraft_sim.get_slot_state(sid).is_empty():
		campcraft_sim.register_slot(sid, {
			"person_id": person_id,
			"display_name": display_name,
			"biome": "temperate",
			"weather": "clear",
			"tinder_moisture_milli": 60,
			"cook_skill_milli": 760,
			"pantry": {
				"venison": 64,
				"boar_meat": 32,
				"barley": 64,
				"herbs": 64,
				"salt": 64,
				"honey": 64,
				"wine": 64,
				"citrus": 64,
				"mushrooms": 64,
			},
			"fuel_stock": {
				"green_wood": 16,
				"pine_deadfall": 32,
				"seasoned_oak": 64,
				"birch_charcoal": 32,
			},
		})
		campcraft_sim.pitch_shelter(sid, "stone_ring_hearth")
		campcraft_sim.ignite_fire(sid, "seasoned_oak", "flint_and_steel", 2)
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)

	if _quest_log != null:
		_quest_log.ensure_slot(sid)
	if _notice_feed != null and not _notice_feed.has_slot(sid):
		_notice_feed.register_slot(sid)
	if rumour_engine != null and not rumour_engine.is_slot_active(sid):
		rumour_engine.join_slot(sid, person_id, display_name, start_silver)

	var st := {
		"slot_id": sid,
		"person_id": person_id,
		"display_name": display_name,
		"silver": maxi(0, start_silver),
		"stamina_bonus": 0,
		"morale_bonus": 0,
		"regulars_goodwill": 0,
		"ales_ordered": 0,
		"stews_eaten": 0,
		"rounds_bought": 0,
		"dice": {
			"stake": 5,
			"round_active": false,
			"current_pot": 0,
			"pressed_count": 0,
			"player_dice": [0, 0],
			"player_total": 0,
			"house_dice": [0, 0],
			"house_total": 0,
			"wins": 0,
			"losses": 0,
			"pushes": 0,
			"silver_won": 0,
			"silver_lost": 0,
			"net_silver": 0,
			"hot_streak": 0,
			"best_streak": 0,
			"roll_seq": 0,
			"last_outcome": ScreenWords.w("inn.hearth_activities.ready"),
		},
		"bounty": {
			"inspections": 0,
			"accepted_contracts": [],
			"pinned_rumours": [],
			"provision_claimed": false,
		},
		"action_counts": {
			"taproom_hearth": 0,
			"knucklebones_table": 0,
			"inn_bounty_post": 0,
		},
		"last_badge": {},
		"last_detail": {},
		"last_cue": {},
	}
	_slots[sid] = st
	return st.duplicate(true)


func has_slot(slot_id: int) -> bool:
	return _slots.has(clampi(slot_id, 0, MAX_SLOT_ID))


func get_slot_state(slot_id: int) -> Dictionary:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	if not _slots.has(sid):
		return {}
	return (_slots[sid] as Dictionary).duplicate(true)


func active_slots() -> Array[int]:
	var ids: Array[int] = []
	for k: Variant in _slots.keys():
		ids.append(int(k))
	ids.sort()
	return ids


func _slot_ref(slot_id: int) -> Dictionary:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	if not _slots.has(sid):
		register_slot(sid)
	var st: Dictionary = _slots[sid] as Dictionary
	# Keep silver aligned with live ItemLedger if that slot is active there.
	if _item_ledger != null and _item_ledger.is_slot_active(sid):
		var lst := _item_ledger.slot_state(sid)
		if lst.has("coin"):
			st["silver"] = maxi(0, int(lst["coin"]))
	return st


func _adjust_silver(slot_id: int, delta: int) -> bool:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	var st := _slot_ref(sid)
	var cur := int(st["silver"])
	var nxt := cur + delta
	if nxt < 0:
		return false
	st["silver"] = nxt
	if _item_ledger != null and _item_ledger.is_slot_active(sid):
		var lst := _item_ledger.slot_state(sid)
		lst["coin"] = nxt
	return true


func get_slot_silver(slot_id: int) -> int:
	return int(_slot_ref(slot_id)["silver"])


func _current_tick() -> int:
	if _scene != null and _scene.get("bubble") != null:
		var b: Variant = _scene.get("bubble")
		if b != null and b.get("store") != null:
			return int(b.get("store").get("tick"))
	return 1440 + _action_seq


func _actor_for_slot(slot_id: int) -> RigActor:
	if _scene == null or _scene.get("bubble") == null:
		return null
	var b: Variant = _scene.get("bubble")
	if b != null and b.get("players") is Dictionary:
		var pl: Dictionary = b.get("players") as Dictionary
		if pl.has(slot_id) and pl[slot_id] is Dictionary:
			var a: Variant = (pl[slot_id] as Dictionary).get("actor", null)
			if a is RigActor and is_instance_valid(a):
				return a as RigActor
	return null


# ==============================================================================
# Live Interactive Tavern Actions (All 3 Stations)
# ==============================================================================

func perform_action(station_id: String, action_id: String, slot_id: int = -1, extra: Dictionary = {}) -> Dictionary:
	var st_id := station_id.strip_edges().to_lower()
	var act_id := action_id.strip_edges().to_lower()
	if not _by_id.has(st_id):
		return {"ok": false, "error": "unknown_station:" + station_id}
	var sid := default_slot if slot_id < 0 else clampi(slot_id, 0, MAX_SLOT_ID)
	var st := _slot_ref(sid)
	_action_seq += 1

	var res: Dictionary
	match st_id:
		"taproom_hearth":
			res = _exec_hearth_action(sid, st, act_id)
		"knucklebones_table":
			res = _exec_knucklebones_action(sid, st, act_id, extra)
		"inn_bounty_post":
			res = _exec_bounty_action(sid, st, act_id)
		_:
			res = {"ok": false, "error": "unknown_station"}

	res["station_id"] = st_id
	res["action_id"] = act_id
	res["slot_id"] = sid
	res["silver_after"] = int(st["silver"])

	if bool(res.get("ok", false)):
		var ac: Dictionary = st["action_counts"] as Dictionary
		ac[st_id] = int(ac.get(st_id, 0)) + 1
	var badge := String(res.get("badge", ScreenWords.w("inn.hearth_activities.action") if bool(res.get("ok", false)) else ScreenWords.w("inn.hearth_activities.refused")))
	var detail := String(res.get("detail", String(res.get("error", ""))))
	var cues_played: Array = res.get("cues", []) as Array
	var cue_str := ", ".join(cues_played) if not cues_played.is_empty() else "ui_notice_chime"
	(st["last_badge"] as Dictionary)[st_id] = badge
	(st["last_detail"] as Dictionary)[st_id] = detail
	(st["last_cue"] as Dictionary)[st_id] = cue_str

	_last_receipt = res.duplicate(true)
	if _modal_open and _active_station_id == st_id and _active_slot_id == sid:
		_refresh_modal()
	activity_action_performed.emit(sid, st_id, act_id, res.duplicate(true))
	return res


## Convenience explicit API for Knucklebones stake setting.
func set_knucklebones_stake(slot_id: int, stake: int) -> Dictionary:
	return perform_action("knucklebones_table", "set_stake", slot_id, {"stake": stake})


func _exec_hearth_action(sid: int, st: Dictionary, act_id: String) -> Dictionary:
	match act_id:
		"order_spiced_ale":
			if not _adjust_silver(sid, -PRICE_SPICED_ALE):
				return {"ok": false, "error": "insufficient_silver", "badge": ScreenWords.w("inn.hearth_activities.purse_too_light"), "detail": ScreenWords.w("inn.hearth_activities.need_for_spiced_hearth_ale_have", {"money": VoiceWords.money(PRICE_SPICED_ALE), "silver": int(st["silver"])}), "cues": ["ui_coin_clink"]}
			var cook_res := campcraft_sim.cook_recipe(sid, "spiced_mulled_hippocras")
			var eat_res: Dictionary = {}
			var quality := "hearty"
			if bool(cook_res.get("ok", false)):
				var meal: Dictionary = cook_res["meal"] as Dictionary
				quality = String(meal.get("quality", "hearty"))
				eat_res = campcraft_sim.eat_meal(sid, int(meal["meal_id"]))
			st["ales_ordered"] = int(st["ales_ordered"]) + 1
			st["stamina_bonus"] = int(st["stamina_bonus"]) + 12
			st["morale_bonus"] = int(st["morale_bonus"]) + 10
			var actor := _actor_for_slot(sid)
			if actor != null and actor.vitals != null:
				actor.vitals.stamina = minf(actor.vitals.max_stamina, actor.vitals.stamina + 18.0)
			var cues := [_play_sfx(sid, &"ui_coin_clink"), _play_sfx(sid, &"sip")]
			var line := ScreenWords.w("inn.hearth_activities.you_drink_a_spiced_hearth_ale", {"quality": quality.replace("_", " ").to_lower(), "money": VoiceWords.money(PRICE_SPICED_ALE)})
			var notice := _post_notice(sid, "taproom_hearth", line)
			return {
				"ok": true,
				"badge": ScreenWords.w("inn.hearth_activities.spiced_hearth_ale", {"money": VoiceWords.money(PRICE_SPICED_ALE)}),
				"detail": line,
				"cost_silver": PRICE_SPICED_ALE,
				"quality": quality,
				"buffs": eat_res.get("buffs", {}),
				"cues": cues,
				"notice": notice,
			}

		"eat_mutton_stew":
			if not _adjust_silver(sid, -PRICE_MUTTON_STEW):
				return {"ok": false, "error": "insufficient_silver", "badge": ScreenWords.w("inn.hearth_activities.purse_too_light"), "detail": ScreenWords.w("inn.hearth_activities.need_for_roasted_mutton_stew", {"money": VoiceWords.money(PRICE_MUTTON_STEW), "silver": int(st["silver"])}), "cues": ["ui_coin_clink"]}
			var cook_res := campcraft_sim.cook_recipe(sid, "venison_pottage")
			var eat_res: Dictionary = {}
			var quality := "savoury"
			if bool(cook_res.get("ok", false)):
				var meal: Dictionary = cook_res["meal"] as Dictionary
				quality = String(meal.get("quality", "savoury"))
				eat_res = campcraft_sim.eat_meal(sid, int(meal["meal_id"]))
			st["stews_eaten"] = int(st["stews_eaten"]) + 1
			st["stamina_bonus"] = int(st["stamina_bonus"]) + 24
			st["morale_bonus"] = int(st["morale_bonus"]) + 18
			var actor := _actor_for_slot(sid)
			if actor != null and actor.vitals != null:
				actor.vitals.hp = minf(actor.vitals.max_hp, actor.vitals.hp + 15.0)
				actor.vitals.stamina = minf(actor.vitals.max_stamina, actor.vitals.stamina + 30.0)
			var cues := [_play_sfx(sid, &"ui_coin_clink"), _play_sfx(sid, &"mug_set")]
			var line := ScreenWords.w("inn.hearth_activities.you_eat_a_bowl_of_mutton_stew", {"quality": quality.replace("_", " ").to_lower(), "money": VoiceWords.money(PRICE_MUTTON_STEW)})
			var notice := _post_notice(sid, "taproom_hearth", line)
			return {
				"ok": true,
				"badge": ScreenWords.w("inn.hearth_activities.roasted_mutton_stew", {"money": VoiceWords.money(PRICE_MUTTON_STEW)}),
				"detail": line,
				"cost_silver": PRICE_MUTTON_STEW,
				"quality": quality,
				"buffs": eat_res.get("buffs", {}),
				"cues": cues,
				"notice": notice,
			}

		"buy_round_regulars":
			if not _adjust_silver(sid, -PRICE_BUY_ROUND):
				return {"ok": false, "error": "insufficient_silver", "badge": ScreenWords.w("inn.hearth_activities.purse_too_light"), "detail": ScreenWords.w("inn.hearth_activities.need_to_buy_a_round_for_the", {"money": VoiceWords.money(PRICE_BUY_ROUND), "silver": int(st["silver"])}), "cues": ["ui_coin_clink"]}
			campcraft_sim.stoke_fire(sid, "seasoned_oak", 1)
			st["rounds_bought"] = int(st["rounds_bought"]) + 1
			st["regulars_goodwill"] = int(st["regulars_goodwill"]) + 15
			st["morale_bonus"] = int(st["morale_bonus"]) + 25
			var round_no := int(st["rounds_bought"])
			var cur_tick := _current_tick()
			var rumour_txt := ScreenWords.w("inn.hearth_activities.word_spreads_round_the_sunken", {"display_name": String(st["display_name"]), "round_no": round_no})
			if _quest_log != null:
				_quest_log.record_rumor(sid, {
					"rumor_id": "flagon_round_s%d_%d" % [sid, round_no],
					"situation_id": 8090 + round_no,
					"settlement_id": _settlement_id,
					"tick": cur_tick,
					"text": rumour_txt,
				})
			var cues := [_play_sfx(sid, &"ui_coin_clink"), _play_sfx(sid, &"ui_notice_chime"), _play_sfx(sid, &"cheer")]
			var line := ScreenWords.w("inn.hearth_activities.you_stand_the_regulars_a_round", {"money": VoiceWords.money(PRICE_BUY_ROUND), "n": int(15), "regulars_goodwill": int(st["regulars_goodwill"])})
			var notice := _post_notice(sid, "taproom_hearth", line, true)
			return {
				"ok": true,
				"badge": ScreenWords.w("inn.hearth_activities.round_for_the_regulars_15"),
				"detail": line,
				"cost_silver": PRICE_BUY_ROUND,
				"regulars_goodwill": int(st["regulars_goodwill"]),
				"rumour_ripple": rumour_txt,
				"cues": cues,
				"notice": notice,
			}

		_:
			return {"ok": false, "error": "unknown_hearth_action:" + act_id}


func _draw_die(sid: int, roll_seq: int, die_salt: int) -> int:
	return DeterministicRng.draw_int_range(
		world_seed,
		sid,
		DeterministicRng.STREAM_PLR_GAMBLE,
		die_salt,
		roll_seq,
		1,
		6
	)


func _exec_knucklebones_action(sid: int, st: Dictionary, act_id: String, extra: Dictionary) -> Dictionary:
	var dice: Dictionary = st["dice"] as Dictionary
	match act_id:
		"cycle_stake", "set_stake":
			if bool(dice["round_active"]):
				return {
					"ok": false,
					"error": "round_active",
					"badge": ScreenWords.w("inn.hearth_activities.hand_in_play"),
					"detail": ScreenWords.w("inn.hearth_activities.settle_or_press_your_current", {"current_pot": VoiceWords.money(int(dice["current_pot"]))}),
					"cues": ["ui_coin_clink"],
				}
			var next_stake := int(dice["stake"])
			if act_id == "set_stake" and extra.has("stake"):
				var req := int(extra["stake"])
				if not (req in VALID_STAKES):
					return {"ok": false, "error": "invalid_stake", "badge": ScreenWords.w("inn.hearth_activities.invalid_stake"), "detail": ScreenWords.w("inn.hearth_activities.the_stake_is_5_10_or_20", {"unit": VoiceWords.unit(2)})}
				next_stake = req
			else:
				var idx := VALID_STAKES.find(next_stake)
				next_stake = VALID_STAKES[(idx + 1) % VALID_STAKES.size()]
			dice["stake"] = next_stake
			var cues := [_play_sfx(sid, &"ui_coin_clink")]
			var line := ScreenWords.w("inn.hearth_activities.knucklebones_stake_set_to_purse", {"money": VoiceWords.money(next_stake), "silver": VoiceWords.money(int(st["silver"]))})
			return {
				"ok": true,
				"badge": ScreenWords.w("inn.hearth_activities.stake_set", {"money": VoiceWords.money(next_stake)}),
				"detail": line,
				"stake": next_stake,
				"cues": cues,
			}

		"roll_bones":
			if bool(dice["round_active"]):
				return {
					"ok": false,
					"error": "round_already_active",
					"badge": ScreenWords.w("inn.hearth_activities.bones_already_cast"),
					"detail": ScreenWords.w("inn.hearth_activities.your_hand_stands_at_and_for", {"player_total": int(dice["player_total"]), "player_dice": int((dice["player_dice"] as Array)[0]), "player_dice2": int((dice["player_dice"] as Array)[1]), "current_pot": VoiceWords.money(int(dice["current_pot"]))}),
					"cues": ["dice_rattle"],
				}
			var stake := int(dice["stake"])
			if not _adjust_silver(sid, -stake):
				return {
					"ok": false,
					"error": "insufficient_silver",
					"badge": ScreenWords.w("inn.hearth_activities.purse_too_light"),
					"detail": ScreenWords.w("inn.hearth_activities.need_to_open_a_knucklebones", {"money": VoiceWords.money(stake), "silver": int(st["silver"])}),
					"cues": ["ui_coin_clink"],
				}
			var rseq := int(dice["roll_seq"]) + 1
			dice["roll_seq"] = rseq
			var d1 := _draw_die(sid, rseq, 0x4B4E31)
			var d2 := _draw_die(sid, rseq, 0x4B4E32)
			var total := d1 + d2
			dice["round_active"] = true
			dice["current_pot"] = stake
			dice["pressed_count"] = 0
			dice["player_dice"] = [d1, d2]
			dice["player_total"] = total
			dice["house_dice"] = [0, 0]
			dice["house_total"] = 0
			dice["last_outcome"] = ScreenWords.w("inn.hearth_activities.rolled")
			var cues := [_play_sfx(sid, &"dice_rattle"), _play_sfx(sid, &"dice_throw")]
			var nick_tag := ScreenWords.w("inn.hearth_activities.a_lucky_nick") if (total == 7 or total == 11) else ""
			var line := ScreenWords.w("inn.hearth_activities.you_cast_the_bones_and_the_pot", {"d1": int(d1), "d2": int(d2), "total": int(total), "nick_tag": nick_tag, "money": VoiceWords.money(stake)})
			return {
				"ok": true,
				"badge": ScreenWords.w("inn.hearth_activities.cast", {"d1": int(d1), "d2": int(d2), "total": int(total), "nick_tag": nick_tag}),
				"detail": line,
				"player_dice": [d1, d2],
				"player_total": total,
				"current_pot": stake,
				"cues": cues,
			}

		"press_double":
			if not bool(dice["round_active"]):
				return {
					"ok": false,
					"error": "no_active_round",
					"badge": ScreenWords.w("inn.hearth_activities.no_active_hand"),
					"detail": ScreenWords.w("inn.hearth_activities.roll_2d6_bones_first_to_open_a"),
					"cues": ["ui_coin_clink"],
				}
			if int(dice["pressed_count"]) >= MAX_PRESSES_PER_HAND:
				return {
					"ok": false,
					"error": "max_presses_reached",
					"badge": ScreenWords.w("inn.hearth_activities.table_limit_reached"),
					"detail": ScreenWords.w("inn.hearth_activities.the_house_allows_doubles_a_hand", {"max_presses_per_hand": int(MAX_PRESSES_PER_HAND), "current_pot": VoiceWords.money(int(dice["current_pot"]))}),
					"cues": ["ui_coin_clink"],
				}
			var add_pot := int(dice["current_pot"])
			if not _adjust_silver(sid, -add_pot):
				return {
					"ok": false,
					"error": "insufficient_silver",
					"badge": ScreenWords.w("inn.hearth_activities.cannot_double"),
					"detail": ScreenWords.w("inn.hearth_activities.need_more_coppers_to_double_the", {"add_pot": add_pot, "silver": int(st["silver"])}),
					"cues": ["ui_coin_clink"],
				}
			var new_pot := add_pot * 2
			dice["current_pot"] = new_pot
			dice["pressed_count"] = int(dice["pressed_count"]) + 1
			var rseq := int(dice["roll_seq"]) + 1
			dice["roll_seq"] = rseq
			var d1 := _draw_die(sid, rseq, 0x505231)
			var d2 := _draw_die(sid, rseq, 0x505232)
			var roll_sum := d1 + d2
			dice["player_dice"] = [d1, d2]

			# Authentic Hazard risk: rolling 2 or 3 on a press busts the doubled hand!
			if roll_sum <= 3:
				dice["player_total"] = roll_sum
				dice["round_active"] = false
				dice["current_pot"] = 0
				dice["losses"] = int(dice["losses"]) + 1
				dice["silver_lost"] = int(dice["silver_lost"]) + new_pot
				dice["net_silver"] = int(dice["silver_won"]) - int(dice["silver_lost"])
				dice["hot_streak"] = 0
				dice["last_outcome"] = "BUST"  # l10n: ok (ids of an outcome)
				var cues_b := [_play_sfx(sid, &"dice_throw"), _play_sfx(sid, &"mug_set")]
				var line_b := ScreenWords.w("inn.hearth_activities.you_pressed_and_cast_and_bust", {"d1": int(d1), "d2": int(d2), "roll_sum": int(roll_sum), "money": VoiceWords.money(new_pot)})
				return {
					"ok": true,
					"outcome": "BUST",  # l10n: ok (ids of an outcome)
					"badge": ScreenWords.w("inn.hearth_activities.bust_the_house_takes", {"money": VoiceWords.money(new_pot)}),
					"detail": line_b,
					"player_dice": [d1, d2],
					"player_total": roll_sum,
					"current_pot": 0,
					"cues": cues_b,
				}

			var improved := mini(12, roll_sum)      # cloud W: the new cast stands. The better of the two for a doubled pot was coin without end
			dice["player_total"] = improved
			dice["last_outcome"] = ScreenWords.w("inn.hearth_activities.pressed")
			var cues_p := [_play_sfx(sid, &"ui_coin_clink"), _play_sfx(sid, &"dice_throw")]
			var line_p := ScreenWords.w("inn.hearth_activities.you_double_the_pot_to_you_cast", {"money": VoiceWords.money(new_pot), "d1": int(d1), "d2": int(d2), "roll_sum": int(roll_sum), "improved": improved})
			return {
				"ok": true,
				"outcome": ScreenWords.w("inn.hearth_activities.pressed"),
				"badge": ScreenWords.w("inn.hearth_activities.pressed_to_hand", {"money": VoiceWords.money(new_pot), "improved": improved}),
				"detail": line_p,
				"player_dice": [d1, d2],
				"player_total": improved,
				"current_pot": new_pot,
				"cues": cues_p,
			}

		"stand_settle":
			if not bool(dice["round_active"]):
				return {
					"ok": false,
					"error": "no_active_round",
					"badge": ScreenWords.w("inn.hearth_activities.no_active_hand"),
					"detail": ScreenWords.w("inn.hearth_activities.roll_2d6_bones_to_start_a_hand"),
					"cues": ["ui_coin_clink"],
				}
			var pot := int(dice["current_pot"])
			var p_tot := int(dice["player_total"])
			var rseq := int(dice["roll_seq"]) + 1
			dice["roll_seq"] = rseq
			var h1 := _draw_die(sid, rseq, 0x485331)
			var h2 := _draw_die(sid, rseq, 0x485332)
			var h_tot := h1 + h2
			dice["house_dice"] = [h1, h2]
			dice["house_total"] = h_tot
			dice["round_active"] = false
			dice["current_pot"] = 0

			var outcome := "PUSH"  # l10n: ok (ids of an outcome)
			var badge := ""
			var line := ""
			var cues: Array = []
			var notice: Dictionary = {}
			if p_tot > h_tot:
				outcome = "WIN"
				_adjust_silver(sid, pot * 2)
				dice["wins"] = int(dice["wins"]) + 1
				dice["silver_won"] = int(dice["silver_won"]) + pot
				dice["hot_streak"] = int(dice["hot_streak"]) + 1
				dice["best_streak"] = maxi(int(dice["best_streak"]), int(dice["hot_streak"]))
				badge = ScreenWords.w("inn.hearth_activities.you_win_running", {"money": VoiceWords.money(pot), "hot_streak": VoiceWords.count(int(dice["hot_streak"]), "win")})
				line = ScreenWords.w("inn.hearth_activities.your_beats_the_houses_and_you", {"p_tot": p_tot, "h_tot": int(h_tot), "h1": int(h1), "h2": int(h2), "money": VoiceWords.money(pot), "hot_streak": VoiceWords.count(int(dice["hot_streak"]), "win")})
				cues = [_play_sfx(sid, &"ui_coin_clink"), _play_sfx(sid, &"ui_notice_chime"), _play_sfx(sid, &"cheer")]
				notice = _post_notice(sid, "knucklebones_table", line)
			elif p_tot == h_tot:
				outcome = "PUSH"  # l10n: ok (ids of an outcome)
				_adjust_silver(sid, pot)
				dice["pushes"] = int(dice["pushes"]) + 1
				badge = ScreenWords.w("inn.hearth_activities.a_tie_the_stake_comes_back")
				line = ScreenWords.w("inn.hearth_activities.your_ties_the_houses_and_your", {"p_tot": p_tot, "h_tot": int(h_tot), "h1": int(h1), "h2": int(h2), "money": VoiceWords.money(pot)})
				cues = [_play_sfx(sid, &"ui_coin_clink")]
			else:
				outcome = "LOSS"  # l10n: ok (ids of an outcome)
				dice["losses"] = int(dice["losses"]) + 1
				dice["silver_lost"] = int(dice["silver_lost"]) + pot
				dice["hot_streak"] = 0
				badge = ScreenWords.w("inn.hearth_activities.house_takes_pot", {"money": VoiceWords.money(pot)})
				line = ScreenWords.w("inn.hearth_activities.the_houses_beats_your_and_the", {"h_tot": int(h_tot), "p_tot": p_tot, "h1": int(h1), "h2": int(h2), "money": VoiceWords.money(pot)})
				cues = [_play_sfx(sid, &"mug_set"), _play_sfx(sid, &"ui_coin_clink")]

			dice["net_silver"] = int(dice["silver_won"]) - int(dice["silver_lost"])
			dice["last_outcome"] = outcome
			return {
				"ok": true,
				"outcome": outcome,
				"badge": badge,
				"detail": line,
				"player_total": p_tot,
				"house_dice": [h1, h2],
				"house_total": h_tot,
				"pot_settled": pot,
				"wins": int(dice["wins"]),
				"losses": int(dice["losses"]),
				"pushes": int(dice["pushes"]),
				"hot_streak": int(dice["hot_streak"]),
				"net_silver": int(dice["net_silver"]),
				"cues": cues,
				"notice": notice,
			}

		_:
			return {"ok": false, "error": "unknown_knucklebones_action:" + act_id}


## The bills on the post: what hangs on the town's own notice board, nobody having taken it yet (ValleyQuestBoard.notices). The post has no work of
## its own: whatever it offers, the board keeps, the journal holds and somebody pays for. [] in an inn without a journey.
func bills(slot_id: int) -> Array:
	var vs := _session()
	if vs == null or vs.quest_board == null:
		return []
	var out := vs.quest_board.notices(slot_id).filter(func(n: Dictionary) -> bool: return not bool(n["accepted"]) and String(n["title"]) != "").slice(0, BILLS)
	if planted == "own_bill":
		out.push_front({"quest_id": "belongard_road_salt_escort", "title": "Salt-Road Escort", "offer": "", "clock": "", "accepted": false})      # l10n: ok (tests only)
	return out


## The first sentence or two of an offer, for the post.
static func _short(t: String) -> String:
	var out := ""
	for part: String in t.replace("\n", " ").split(". ", false):
		if out != "" and out.length() + part.length() > 150:
			break
		out += ("" if out == "" else " ") + part.trim_suffix(".") + "."
	return out


## The evening has a journal of its own: the job taken stands in it as well, so that he can read it tonight.
func _tonight(sid: int, qid: String, bill: Dictionary, tick: int) -> void:
	if _quest_log == null or not _quest_log.get_entry(sid, qid).is_empty():
		return
	_quest_log.ensure_slot(sid)
	var e: Dictionary = _session().quest_log.get_entry(sid, qid)
	_quest_log.accept_quest(sid, {"quest_id": qid, "situation_id": 0, "quest_kind": "posted", "situation_kind": "posted", "settlement_id": int(bill.get("settlement_id", _settlement_id)),
		"settlement_name": String(bill.get("settlement_name", "")), "giver_name": String(e.get("giver_name", "")), "state": "active", "state_token": "open",
		"clock": {"clock_kind": "standard", "days_remaining": int(bill.get("days_remaining", 0)), "urgency_tier": "calm", "stage": String(bill.get("stage", "simmer")), "urgency": 0.4},
		"surfaces": {"title": String(bill["title"]), "objective": String(e.get("objective", bill.get("objective", ""))), "journal_full": String(bill.get("offer", ""))}}, tick)


func _session() -> ValleySession:
	var v: Variant = _journey.call() if _journey.is_valid() else null
	return v as ValleySession if v is ValleySession else null


func _exec_bounty_action(sid: int, st: Dictionary, act_id: String) -> Dictionary:
	var bounty: Dictionary = st["bounty"] as Dictionary
	var cur_tick := _current_tick()
	match act_id:
		"inspect_valley_contracts":
			bounty["inspections"] = int(bounty["inspections"]) + 1
			var hang := bills(sid)
			var cues := [_play_sfx(sid, &"page_turn"), _play_sfx(sid, &"ui_notice_chime")]
			var said := PackedStringArray()
			for b: Dictionary in hang:
				said.append(ScreenWords.w("inn.hearth_activities.a_bill" if String(b["clock"]) != "" else "inn.hearth_activities.a_bill_without_a_day", {"title": b["title"], "clock": String(b["clock"]).trim_suffix("."), "offer": _short(String(b["offer"]))}))
			return {
				"ok": true,
				"badge": ScreenWords.w("inn.hearth_activities.on_the_board", {"count": VoiceWords.count(hang.size(), "bill")}) if not hang.is_empty() else ScreenWords.w("inn.hearth_activities.no_bill_tonight"),
				"detail": "\n".join(said) if not said.is_empty() else ScreenWords.w("inn.hearth_activities.old_nails_and_no_bill"),
				"contracts": hang.duplicate(true),
				"inspections": int(bounty["inspections"]),
				"cues": cues,
			}

		"take_bill":
			var open := bills(sid)
			if open.is_empty():
				return {"ok": false, "error": "no_bill", "badge": ScreenWords.w("inn.hearth_activities.no_bill_tonight"), "detail": ScreenWords.w("inn.hearth_activities.old_nails_and_no_bill"), "cues": []}
			var bill: Dictionary = open[0]
			var qid := String(bill["quest_id"])
			var took := _session().quest_board.accept(sid, qid)
			if not bool(took.get("ok", false)):
				return {"ok": false, "error": String(took.get("error", "refused")), "quest_id": qid, "badge": ScreenWords.w("inn.hearth_activities.somebody_was_quicker"), "detail": ScreenWords.w("inn.hearth_activities.the_nail_is_empty", {"title": bill["title"]}), "cues": []}
			(bounty["accepted_contracts"] as Array).append(qid)
			_tonight(sid, qid, bill, cur_tick)
			var cues := [_play_sfx(sid, &"page_turn"), _play_sfx(sid, &"ui_notice_chime")]
			var line := ScreenWords.w("inn.hearth_activities.you_take_the_bill", {"title": bill["title"]})
			var notice := _post_notice(sid, "inn_bounty_post", line, true)
			return {
				"ok": true,
				"quest_id": qid,
				"badge": ScreenWords.w("inn.hearth_activities.the_job_is_yours"),
				"detail": line,
				"cues": cues,
				"notice": notice,
			}

		"pin_local_rumour":
			var pinned: Array = bounty["pinned_rumours"] as Array
			var r_idx := DeterministicRng.draw_int_range(
				world_seed,
				sid,
				DeterministicRng.STREAM_PPL_RUMOUR,
				0x52554D,
				pinned.size() + 1,
				0,
				LOCAL_RUMOUR_POOL.size() - 1
			)
			# Pick a deterministic unused note if possible when pinning multiple notes.
			var chosen_idx := (r_idx + pinned.size()) % LOCAL_RUMOUR_POOL.size()
			var r_text := ScreenWords.w(LOCAL_RUMOUR_POOL[chosen_idx])
			var r_id := "flagon_rumour_s%d_%d" % [sid, pinned.size() + 1]
			pinned.append({"id": r_id, "text": r_text, "tick": cur_tick})
			if _quest_log != null:
				_quest_log.record_rumor(sid, {
					"rumor_id": r_id,
					"situation_id": 8120 + pinned.size(),
					"settlement_id": _settlement_id,
					"tick": cur_tick,
					"text": r_text,
				})
			var cues := [_play_sfx(sid, &"page_turn"), _play_sfx(sid, &"ui_notice_chime")]
			var line := ScreenWords.w("inn.hearth_activities.pinned_rumour_note", {"r_text": r_text})
			var notice := _post_notice(sid, "inn_bounty_post", line, true)
			return {
				"ok": true,
				"rumour_id": r_id,
				"rumour_text": r_text,
				"pinned_count": pinned.size(),
				"badge": ScreenWords.w("inn.hearth_activities.rumour_pinned"),
				"detail": line,
				"cues": cues,
				"notice": notice,
			}

		"collect_warmth_provision":
			if bool(bounty["provision_claimed"]):
				var cues_c := [_play_sfx(sid, &"ui_notice_chime")]
				return {
					"ok": true,
					"already_claimed": true,
					"badge": ScreenWords.w("inn.hearth_activities.provision_already_collected"),
					"detail": ScreenWords.w("inn.hearth_activities.you_have_already_had_martas"),
					"cues": cues_c,
				}
			bounty["provision_claimed"] = true
			_adjust_silver(sid, PROVISION_SILVER_STIPEND)
			campcraft_sim.stoke_fire(sid, "seasoned_oak", 1)
			st["stamina_bonus"] = int(st["stamina_bonus"]) + 15
			st["morale_bonus"] = int(st["morale_bonus"]) + 12
			var cues := [_play_sfx(sid, &"ui_coin_clink"), _play_sfx(sid, &"ui_notice_chime")]
			var line := ScreenWords.w("inn.hearth_activities.collected_innkeepers_warmth", {"money": VoiceWords.money(PROVISION_SILVER_STIPEND)})
			var notice := _post_notice(sid, "inn_bounty_post", line)
			return {
				"ok": true,
				"already_claimed": false,
				"stipend_silver": PROVISION_SILVER_STIPEND,
				"badge": ScreenWords.w("inn.hearth_activities.warmth_provision", {"money": VoiceWords.money(PROVISION_SILVER_STIPEND)}),
				"detail": line,
				"cues": cues,
				"notice": notice,
			}

		_:
			return {"ok": false, "error": "unknown_bounty_action:" + act_id}


func _play_sfx(slot_id: int, cue: StringName) -> String:
	var cue_name := String(cue)
	var receipt := {"slot_id": slot_id, "cue": cue_name, "played": false}
	if _sound_bank != null and is_instance_valid(_sound_bank):
		var was_muted := AudioServer.is_bus_mute(0)
		_sound_bank.play_ui(cue, world_seed ^ _action_seq, slot_id)
		if was_muted or DisplayServer.get_name() == "headless":
			AudioServer.set_bus_mute(0, true)
		receipt["played"] = true
	_audio_receipts.append(receipt)
	if _audio_receipts.size() > 64:
		_audio_receipts = _audio_receipts.slice(_audio_receipts.size() - 64)
	return cue_name


func _post_notice(slot_id: int, station_id: String, line: String, post_board: bool = false) -> Dictionary:
	var cur_tick := _current_tick()
	var now_ms := cur_tick * 1000 + _action_seq * 4500
	var toast_res: Dictionary = {"ok": false, "reason": "no_notice_feed"}
	if _notice_feed != null:
		if not _notice_feed.has_slot(slot_id):
			_notice_feed.register_slot(slot_id)
		toast_res = _notice_feed.push_event(slot_id, "TechniqueLearned", {
			"tick": cur_tick,
			"now_ms": now_ms,
			"settlement_id": _settlement_id,
			"player_settlement_id": _settlement_id,
			"in_settlement": true,
			"is_actor": true,
			"player_caused": true,
			"toast_when_override": true,
			"station_id": station_id,
			"text": line,
		})
		if post_board:
			_notice_feed.push_event(slot_id, "BountyPosted", {
				"tick": cur_tick,
				"now_ms": now_ms,
				"settlement_id": _settlement_id,
				"player_settlement_id": _settlement_id,
				"in_settlement": true,
				"player_caused": true,
				"text": line,
			})
		if slot_id == default_slot and _hud != null and is_instance_valid(_hud):
			var nb: Variant = _hud.get("notice_bar")
			if nb != null and nb.has_method(&"poll"):
				nb.call(&"poll", now_ms)
	if slot_id == default_slot and _hud != null and is_instance_valid(_hud) and _hud.has_method(&"add_caption"):
		_hud.call(&"add_caption", line, "ui")
	return toast_res


# ==============================================================================
# Interactive Upright Hearthfolk UiSkin Overlay (CanvasLayer)
# ==============================================================================

func is_activity_open() -> bool:
	return _modal_open and _modal_layer != null and is_instance_valid(_modal_layer) and _modal_layer.visible


func active_station_id() -> String:
	return _active_station_id if is_activity_open() else ""


func active_slot_id() -> int:
	return _active_slot_id


func open_activity(station_id: String, slot_id: int = -1) -> Dictionary:
	var st_id := station_id.strip_edges().to_lower()
	if not _by_id.has(st_id):
		return {"ok": false, "error": "unknown_station:" + station_id}
	var sid := default_slot if slot_id < 0 else clampi(slot_id, 0, MAX_SLOT_ID)
	register_slot(sid)
	_ensure_modal_built()

	_active_station_id = st_id
	_active_slot_id = sid
	_modal_open = true
	_refresh_modal()
	if _modal_layer != null:
		_modal_layer.visible = true
	_play_sfx(sid, &"ui_panel_open")
	activity_opened.emit(sid, st_id)
	return {
		"ok": true,
		"station_id": st_id,
		"slot_id": sid,
		"title": String((_by_id[st_id] as Dictionary)["title"]),
	}


func close_activity(play_foley: bool = false) -> Dictionary:
	var prev_id := _active_station_id
	var prev_slot := _active_slot_id
	if not _modal_open:
		return {"ok": true, "was_open": false}
	_modal_open = false
	_active_station_id = ""
	if _modal_layer != null and is_instance_valid(_modal_layer):
		_modal_layer.visible = false
	if play_foley:
		_play_sfx(prev_slot, &"ui_panel_close")
	activity_closed.emit(prev_slot, prev_id)
	return {"ok": true, "was_open": true, "station_id": prev_id, "slot_id": prev_slot}


func get_modal_rect() -> Rect2:
	if _modal_panel == null or not is_instance_valid(_modal_panel):
		return Rect2()
	return _modal_panel.get_global_rect()


func get_modal_skin_id() -> String:
	return SkinLib.resolve_skin_id("settlement", {"settlement_culture": "hearthfolk"})


func get_action_button(index: int) -> Button:
	if index < 0 or index >= _action_buttons.size():
		return null
	return _action_buttons[index]


func is_modal_upright() -> bool:
	if _modal_layer == null or not is_instance_valid(_modal_layer):
		return true
	return _subtree_upright(_modal_layer)


func check_modal_layout_bounds(viewport_override: Vector2 = Vector2.ZERO) -> Dictionary:
	_apply_modal_layout(viewport_override)
	var vs := viewport_override if (viewport_override.x > 0.0 and viewport_override.y > 0.0) else _viewport_size()
	var rect := get_modal_rect()
	var in_bounds := rect.position.x >= 0.0 and rect.position.y >= 0.0 \
		and rect.end.x <= vs.x + 0.5 and rect.end.y <= vs.y + 0.5 \
		and rect.size.x >= 320.0 and rect.size.y >= 240.0
	var buttons_inside := true
	for btn: Button in _action_buttons:
		if not btn.visible:
			continue
		var br := btn.get_global_rect()
		if br.position.x < rect.position.x - 1.0 or br.end.x > rect.end.x + 1.0 \
				or br.position.y < rect.position.y - 1.0 or br.end.y > rect.end.y + 1.0:
			buttons_inside = false
			break
	return {
		"ok": in_bounds and buttons_inside and is_modal_upright(),
		"viewport": vs,
		"rect": rect,
		"in_bounds": in_bounds,
		"buttons_inside": buttons_inside,
		"upright": is_modal_upright(),
	}


static func _subtree_upright(node: Node) -> bool:
	if node is Control and not is_zero_approx((node as Control).rotation):
		return false
	for ch in node.get_children():
		if not _subtree_upright(ch):
			return false
	return true


func _unhandled_input(event: InputEvent) -> void:
	if not is_activity_open():
		return
	var want_close := (InputMap.has_action(&"menu_back") and event.is_action_pressed(&"menu_back")) \
		or (InputMap.has_action(&"pause") and event.is_action_pressed(&"pause")) \
		or (InputMap.has_action(&"ui_cancel") and event.is_action_pressed(&"ui_cancel"))
	if want_close:
		close_activity(true)
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _viewport_size() -> Vector2:
	var vp := get_viewport()
	if vp != null:
		var s := vp.get_visible_rect().size
		if s.x >= 320.0 and s.y >= 240.0:
			return s
	return Vector2(1280.0, 720.0)


func _ensure_modal_built() -> void:
	if _modal_layer != null and is_instance_valid(_modal_layer):
		return

	var hspec := SkinLib.get_skin_spec("hearthfolk")
	var ink_col: Color = hspec.get("ink_color", Color("#221e1a"))
	var muted_col: Color = hspec.get("muted_ink_color", Color("#342014"))
	var accent_col: Color = hspec.get("accent_color", Color("#7a2a22"))
	var metal_col: Color = hspec.get("metal_color", Color("#9a7632"))
	var body_semi := SkinLib.load_font(SkinLib.FONT_BODY_SEMIBOLD)
	var body_reg := SkinLib.load_font(SkinLib.FONT_BODY_REGULAR)
	var label_font := SkinLib.tracked_font(SkinLib.FONT_LABEL_REGULAR, 2)

	_modal_layer = CanvasLayer.new()
	_modal_layer.name = "InnHearthActivityModal"
	_modal_layer.layer = 26
	_modal_layer.visible = false
	add_child(_modal_layer)

	_modal_panel = PanelContainer.new()
	_modal_panel.name = "HearthActivityPanel"
	_modal_panel.rotation = 0.0
	_modal_layer.add_child(_modal_panel)

	var root_vb := VBoxContainer.new()
	root_vb.name = "HearthActivityRoot"
	root_vb.add_theme_constant_override(&"separation", 6)
	root_vb.rotation = 0.0
	_modal_panel.add_child(root_vb)

	# Header bar: Eyebrow + Close button
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override(&"separation", 8)
	hdr.rotation = 0.0
	root_vb.add_child(hdr)

	_modal_eyebrow = Label.new()
	_modal_eyebrow.name = "HearthEyebrow"
	_modal_eyebrow.text = ScreenWords.w("inn.hearth_activities.the_sunken_flagon")
	_modal_eyebrow.theme_type_variation = &"SectionLabel"
	_modal_eyebrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_eyebrow.add_theme_font_override(&"font", label_font)
	_modal_eyebrow.add_theme_font_size_override(&"font_size", 11)
	_modal_eyebrow.add_theme_color_override(&"font_color", accent_col)
	_modal_eyebrow.rotation = 0.0
	hdr.add_child(_modal_eyebrow)

	_modal_close_btn = Button.new()
	_modal_close_btn.name = "CloseHearthActivityButton"
	InputPrompt.live(_modal_close_btn, ScreenWords.raw("inn.hearth_activities.close"))
	_modal_close_btn.custom_minimum_size = Vector2(98.0, 26.0)
	_modal_close_btn.add_theme_font_size_override(&"font_size", 12)
	_modal_close_btn.rotation = 0.0
	_modal_close_btn.pressed.connect(func() -> void: close_activity(true))
	hdr.add_child(_modal_close_btn)

	_modal_title = Label.new()
	_modal_title.name = "HearthTitle"
	_modal_title.text = ScreenWords.w("inn.hearth_activities.the_taproom_kettle")
	_modal_title.theme_type_variation = &"TitleLabel"
	_modal_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_title.custom_minimum_size = Vector2(360.0, 0.0)
	_modal_title.add_theme_color_override(&"font_color", ink_col)
	_modal_title.rotation = 0.0
	root_vb.add_child(_modal_title)

	_modal_subtitle = Label.new()
	_modal_subtitle.name = "HearthSubtitle"
	_modal_subtitle.text = ""
	_modal_subtitle.theme_type_variation = &"SubtitleLabel"
	_modal_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_subtitle.custom_minimum_size = Vector2(360.0, 0.0)
	_modal_subtitle.add_theme_font_override(&"font", body_reg)
	_modal_subtitle.add_theme_font_size_override(&"font_size", 13)
	_modal_subtitle.add_theme_color_override(&"font_color", muted_col)
	_modal_subtitle.rotation = 0.0
	root_vb.add_child(_modal_subtitle)

	# 3-Station Quick Switcher Bar
	var tab_row := HBoxContainer.new()
	tab_row.name = "HearthTabRow"
	tab_row.add_theme_constant_override(&"separation", 6)
	tab_row.rotation = 0.0
	root_vb.add_child(tab_row)

	_tab_buttons.clear()
	for spec: Dictionary in ScreenWords.said(STATION_SPECS):
		var sid_k := String(spec["id"])
		var tb := Button.new()
		tb.name = "Tab_%s" % sid_k
		tb.text = String(spec["short_label"])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0.0, 26.0)
		tb.clip_text = true
		tb.add_theme_font_size_override(&"font_size", 12)
		tb.rotation = 0.0
		tb.pressed.connect(func() -> void: open_activity(sid_k, _active_slot_id))
		tab_row.add_child(tb)
		_tab_buttons[sid_k] = tb

	var sep1 := HSeparator.new()
	sep1.rotation = 0.0
	root_vb.add_child(sep1)

	# 2x2 Recessed Vellum Telemetry Tiles (WCAG AA >= 9:1 dark walnut ink on warm parchment)
	var tel_grid := GridContainer.new()
	tel_grid.name = "HearthTelemetryGrid"
	tel_grid.columns = 2
	tel_grid.add_theme_constant_override(&"h_separation", 8)
	tel_grid.add_theme_constant_override(&"v_separation", 6)
	tel_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tel_grid.rotation = 0.0
	root_vb.add_child(tel_grid)

	_telemetry_tiles.clear()
	for i in 4:
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.rotation = 0.0
		var tsb := StyleBoxFlat.new()
		tsb.bg_color = Color("#d7c9a9")
		tsb.border_color = metal_col
		tsb.set_border_width_all(1)
		tsb.border_width_left = 3
		tsb.set_corner_radius_all(2)
		tsb.content_margin_left = 9
		tsb.content_margin_right = 8
		tsb.content_margin_top = 5
		tsb.content_margin_bottom = 5
		tile.add_theme_stylebox_override(&"panel", tsb)

		var tvb := VBoxContainer.new()
		tvb.add_theme_constant_override(&"separation", 1)
		tvb.rotation = 0.0
		tile.add_child(tvb)

		var kl := Label.new()                       # empty until the card is opened and filled: no template's words
		kl.add_theme_font_override(&"font", label_font)
		kl.add_theme_font_size_override(&"font_size", 10)
		kl.add_theme_color_override(&"font_color", accent_col)
		kl.rotation = 0.0
		tvb.add_child(kl)

		var vl := Label.new()
		if body_semi != null:
			vl.add_theme_font_override(&"font", body_semi)
		vl.add_theme_font_size_override(&"font_size", 14)
		vl.add_theme_color_override(&"font_color", ink_col)
		vl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vl.custom_minimum_size = Vector2(180.0, 0.0)
		vl.rotation = 0.0
		tvb.add_child(vl)

		tel_grid.add_child(tile)
		_telemetry_tiles.append({"card": tile, "sb": tsb, "k": kl, "v": vl})

	var sep2 := HSeparator.new()
	sep2.rotation = 0.0
	root_vb.add_child(sep2)

	# Up to 4 Interactive Tavern Action Buttons
	var act_hdr := Label.new()
	act_hdr.text = ScreenWords.w("inn.hearth_activities.what_will_you_do")
	act_hdr.add_theme_font_override(&"font", label_font)
	act_hdr.add_theme_font_size_override(&"font_size", 11)
	act_hdr.add_theme_color_override(&"font_color", accent_col)
	act_hdr.rotation = 0.0
	root_vb.add_child(act_hdr)

	_action_buttons.clear()
	_action_hints.clear()
	for i in 4:
		var avb := VBoxContainer.new()
		avb.add_theme_constant_override(&"separation", 1)
		avb.rotation = 0.0
		root_vb.add_child(avb)

		var btn := Button.new()
		btn.name = "HearthActionButton%d" % i
		btn.custom_minimum_size = Vector2(0.0, 30.0)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.rotation = 0.0
		if i == 0:
			btn.theme_type_variation = &"PrimaryButton"
		var cap_i := i
		btn.pressed.connect(func() -> void: _on_action_btn_pressed(cap_i))
		avb.add_child(btn)
		_action_buttons.append(btn)

		var hlbl := Label.new()
		hlbl.name = "HearthActionHint%d" % i
		hlbl.text = ""
		if body_reg != null:
			hlbl.add_theme_font_override(&"font", body_reg)
		hlbl.add_theme_font_size_override(&"font_size", 12)
		hlbl.add_theme_color_override(&"font_color", muted_col)
		hlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hlbl.custom_minimum_size = Vector2(360.0, 0.0)
		hlbl.rotation = 0.0
		avb.add_child(hlbl)
		_action_hints.append(hlbl)

	# Dark-Walnut Hearth Ledger Outcome Feed (high contrast parchment ink on dark oak)
	_feed_panel = PanelContainer.new()
	_feed_panel.name = "HearthOutcomeLedger"
	_feed_panel.rotation = 0.0
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color("#241b14")
	fsb.border_color = metal_col
	fsb.set_border_width_all(2)
	fsb.set_corner_radius_all(3)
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
	_feed_badge_lbl.name = "HearthOutcomeBadge"
	_feed_badge_lbl.text = ScreenWords.w("inn.hearth_activities.hearthside_ready")
	_feed_badge_lbl.add_theme_font_override(&"font", label_font)
	_feed_badge_lbl.add_theme_font_size_override(&"font_size", 11)
	_feed_badge_lbl.add_theme_color_override(&"font_color", Color("#f2cf74"))
	_feed_badge_lbl.rotation = 0.0
	fvb.add_child(_feed_badge_lbl)

	_feed_detail_lbl = Label.new()
	_feed_detail_lbl.name = "HearthOutcomeDetail"
	_feed_detail_lbl.text = ScreenWords.w("inn.hearth_activities.select_an_action_above_to_order")
	if body_reg != null:
		_feed_detail_lbl.add_theme_font_override(&"font", body_reg)
	_feed_detail_lbl.add_theme_font_size_override(&"font_size", 13)
	_feed_detail_lbl.add_theme_color_override(&"font_color", Color("#f5ecd8"))
	_feed_detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feed_detail_lbl.custom_minimum_size = Vector2(360.0, 0.0)
	_feed_detail_lbl.rotation = 0.0
	fvb.add_child(_feed_detail_lbl)

	_feed_meta_lbl = Label.new()
	_feed_meta_lbl.name = "HearthOutcomeMeta"
	_feed_meta_lbl.text = ""
	_feed_meta_lbl.add_theme_font_size_override(&"font_size", 11)
	_feed_meta_lbl.add_theme_color_override(&"font_color", Color("#c7d8a8"))
	_feed_meta_lbl.rotation = 0.0
	fvb.add_child(_feed_meta_lbl)

	_footer_lbl = Label.new()
	_footer_lbl.name = "HearthFooter"
	InputPrompt.live(_footer_lbl, ScreenWords.raw("inn.hearth_activities.choose_close"))   # the button in focus takes ui_accept; E never chose here
	_footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer_lbl.add_theme_font_size_override(&"font_size", 11)
	_footer_lbl.add_theme_color_override(&"font_color", muted_col)
	_footer_lbl.rotation = 0.0
	root_vb.add_child(_footer_lbl)

	_apply_modal_layout()


func _on_action_btn_pressed(idx: int) -> void:
	if not is_activity_open() or not _by_id.has(_active_station_id):
		return
	var acts: Array = (_by_id[_active_station_id] as Dictionary).get("actions", []) as Array
	if idx < 0 or idx >= acts.size():
		return
	var act_id := String((acts[idx] as Dictionary).get("id", ""))
	if act_id != "":
		perform_action(_active_station_id, act_id, _active_slot_id)


func _on_viewport_resized() -> void:
	if _modal_panel != null and is_instance_valid(_modal_panel):
		_apply_modal_layout()


func _apply_modal_layout(viewport_override: Vector2 = Vector2.ZERO) -> void:
	if _modal_panel == null or not is_instance_valid(_modal_panel):
		return
	var vs := viewport_override if (viewport_override.x > 0.0 and viewport_override.y > 0.0) else _viewport_size()
	var vh := int(round(vs.y))
	var compact := vh < 820

	var skin_id := SkinLib.resolve_skin_id("settlement", {"settlement_culture": "hearthfolk"})
	var th := SkinLib.build_theme(skin_id, clampf(_text_scale, 0.85, 1.15), vh)
	_modal_panel.theme = th

	# Use slightly tighter margins at 720p while keeping Hearthfolk vellum framing crisp and >= 26px at 1080p.
	if compact:
		var orig_sb := th.get_stylebox(&"panel", &"PanelContainer")
		if orig_sb != null:
			var c_sb := orig_sb.duplicate()
			c_sb.content_margin_left = 18.0
			c_sb.content_margin_right = 18.0
			c_sb.content_margin_top = 14.0
			c_sb.content_margin_bottom = 14.0
			_modal_panel.add_theme_stylebox_override(&"panel", c_sb)
	else:
		_modal_panel.remove_theme_stylebox_override(&"panel")

	if _modal_title != null:
		_modal_title.add_theme_font_size_override(&"font_size", 21 if not compact else 17)
	if _modal_subtitle != null:
		_modal_subtitle.add_theme_font_size_override(&"font_size", 13 if not compact else 11)
	for i in _action_buttons.size():
		_action_buttons[i].custom_minimum_size = Vector2(0.0, 32.0 if not compact else 25.0)
		_action_buttons[i].add_theme_font_size_override(&"font_size", 14 if not compact else 12)
		_action_hints[i].visible = (not compact) and _action_buttons[i].visible

	var panel_w := clampf(vs.x * (0.37 if not compact else 0.43), 480.0, 660.0)
	var margin_r := 26.0 if not compact else 16.0
	var margin_t := 74.0 if vh >= 980 else (44.0 if vh >= 820 else 16.0)
	var margin_b := 36.0 if vh >= 980 else 16.0

	# Lock width first, then let autowrapped labels reflow so vertical height fits snugly with zero dead void!
	var eff_w := minf(vs.x - 32.0, panel_w)
	_modal_panel.custom_minimum_size = Vector2(eff_w, 0.0)
	_modal_panel.size = Vector2(eff_w, 0.0)
	_modal_panel.reset_size()
	var min_sz := _modal_panel.get_combined_minimum_size()
	eff_w = minf(vs.x - 32.0, maxf(eff_w, min_sz.x))
	var max_h := maxf(260.0, vs.y - margin_t - margin_b)
	var eff_h := minf(max_h, min_sz.y)
	_modal_panel.custom_minimum_size = Vector2(eff_w, 0.0)
	_modal_panel.size = Vector2(eff_w, eff_h)
	var px := clampf(vs.x - eff_w - margin_r, 12.0, maxf(12.0, vs.x - eff_w - 12.0))
	var py := clampf(margin_t, 12.0, maxf(12.0, vs.y - eff_h - 12.0))
	_modal_panel.position = Vector2(px, py)
	if is_inside_tree():
		_fit_modal_height_deferred.call_deferred(vs, margin_r, margin_t, margin_b)


func _fit_modal_height_deferred(vs: Vector2, margin_r: float, margin_t: float, margin_b: float) -> void:
	if _modal_panel == null or not is_instance_valid(_modal_panel):
		return
	var eff_w := _modal_panel.size.x
	_modal_panel.custom_minimum_size = Vector2(eff_w, 0.0)
	_modal_panel.size = Vector2(eff_w, 1.0)
	var min_sz := _modal_panel.get_combined_minimum_size()
	var max_h := maxf(260.0, vs.y - margin_t - margin_b)
	var eff_h := minf(max_h, min_sz.y)
	_modal_panel.size = Vector2(eff_w, eff_h)
	var px := clampf(vs.x - eff_w - margin_r, 12.0, maxf(12.0, vs.x - eff_w - 12.0))
	var py := clampf(margin_t, 12.0, maxf(12.0, vs.y - eff_h - 12.0))
	_modal_panel.position = Vector2(px, py)


func _build_telemetry_tiles(station_id: String, slot_id: int) -> Array[Dictionary]:
	var st := _slot_ref(slot_id)
	var silver := int(st["silver"])
	match station_id:
		"taproom_hearth":
			var cst := campcraft_sim.get_slot_state(slot_id)
			var th: Dictionary = cst.get("thermal", {}) as Dictionary
			var buffs: Dictionary = cst.get("buffs", {}) as Dictionary
			var temp_c := float(int(th.get("net_camp_temp_milli_c", 22000))) / 1000.0
			return [
				{"k": ScreenWords.w("inn.hearth_activities.purse"), "v": "%s · %s · %s" % [VoiceWords.money(silver), VoiceWords.count(int(st["ales_ordered"]), "ale"), VoiceWords.count(int(st["stews_eaten"]), "stew")]},
				{"k": ScreenWords.w("inn.hearth_activities.the_fire"), "v": "%s · %s%s" % [_warmth_word(temp_c), String(th.get("exposure_status", "cosy")).replace("_", " ").replace("cozy", "cosy").to_lower(), ScreenWords.w("inn.hearth_activities.warmed_by_a_meal") if int(buffs.get("warmth_milli_c", 0)) > 0 else ""]},
				{"k": ScreenWords.w("inn.hearth_activities.regulars_goodwill"), "v": ScreenWords.w("inn.hearth_activities.bought", {"regulars_goodwill": int(st["regulars_goodwill"]), "rounds_bought": VoiceWords.count(int(st["rounds_bought"]), "round")})},
				{"k": ScreenWords.w("inn.hearth_activities.it_gives_you"), "v": ScreenWords.w("inn.hearth_activities.stamina_spirits", {"stamina_bonus": int(st["stamina_bonus"]), "morale_bonus": int(st["morale_bonus"])})},
			]

		"knucklebones_table":
			var d: Dictionary = st["dice"] as Dictionary
			var pd: Array = d["player_dice"] as Array
			var hd: Array = d["house_dice"] as Array
			var hand_txt := ScreenWords.w("inn.hearth_activities.ready_to_cast")
			if bool(d["round_active"]):
				hand_txt = ScreenWords.w("inn.hearth_activities.in_play_and_the_pot", {"pd": int(pd[0]), "pd2": int(pd[1]), "player_total": int(d["player_total"]), "current_pot": VoiceWords.money(int(d["current_pot"]))})
			elif int(d["house_total"]) > 0:
				hand_txt = ScreenWords.w("inn.hearth_activities.you_the_house", {"last_outcome": {"WIN": ScreenWords.w("inn.hearth_activities.you_won"), "LOSS": ScreenWords.w("inn.hearth_activities.the_house_won"), "PUSH": ScreenWords.w("inn.hearth_activities.a_tie")}.get(String(d["last_outcome"]), String(d["last_outcome"]).capitalize()), "player_total": int(d["player_total"]), "house_total": int(d["house_total"])})
			return [
				{"k": ScreenWords.w("inn.hearth_activities.purse_stake"), "v": ScreenWords.w("inn.hearth_activities.stake", {"money": VoiceWords.money(silver), "stake": VoiceWords.money(int(d["stake"]))})},
				{"k": ScreenWords.w("inn.hearth_activities.current_hand"), "v": hand_txt},
				{"k": ScreenWords.w("inn.hearth_activities.record_streak"), "v": ScreenWords.w("inn.hearth_activities.won_lost_drawn_streak_of_best", {"wins": int(d["wins"]), "losses": int(d["losses"]), "pushes": int(d["pushes"]), "hot_streak": int(d["hot_streak"]), "best_streak": int(d["best_streak"])})},
				{"k": ScreenWords.w("inn.hearth_activities.table_ledger"), "v": ScreenWords.w("inn.hearth_activities.won_lost", {"silver_won": VoiceWords.money(int(d["silver_won"])), "silver_lost": VoiceWords.money(int(d["silver_lost"]))})},
			]

		_: # inn_bounty_post
			var b: Dictionary = st["bounty"] as Dictionary
			var hang := bills(slot_id).size()
			var pinned: Array = b["pinned_rumours"] as Array
			var active_quests := _quest_log.get_entries(slot_id, "active").size() if _quest_log != null else (b["accepted_contracts"] as Array).size()
			return [
				{"k": ScreenWords.w("inn.hearth_activities.purse"), "v": VoiceWords.money(silver) if bool(b["provision_claimed"]) else ScreenWords.w("inn.hearth_activities.and_road_money_waiting", {"money": VoiceWords.money(silver), "more": VoiceWords.money(PROVISION_SILVER_STIPEND)})},
				{"k": ScreenWords.w("inn.hearth_activities.your_work"), "v": ScreenWords.w("inn.hearth_activities.in_hand", {"count": VoiceWords.count(active_quests, "job")})},
				{"k": ScreenWords.w("inn.hearth_activities.pinned_rumours"), "v": ScreenWords.w("inn.hearth_activities.pinned", {"count": VoiceWords.count(pinned.size(), "note"), "inspections": VoiceWords.count(int(b["inspections"]), "look", "looks")})},
				{"k": ScreenWords.w("inn.hearth_activities.valley_board"), "v": ScreenWords.w("inn.hearth_activities.posted", {"count": VoiceWords.count(hang, "bill")}) if hang > 0 else ScreenWords.w("inn.hearth_activities.no_bill_tonight")},
			]


func _refresh_modal() -> void:
	if _modal_panel == null or not is_instance_valid(_modal_panel) or not _by_id.has(_active_station_id):
		return
	var spec: Dictionary = _by_id[_active_station_id] as Dictionary
	var st := _slot_ref(_active_slot_id)
	var accent := Color.html(String(spec["accent_hex"]))

	_modal_eyebrow.text = ScreenWords.w("inn.hearth_activities.the_sunken_flagon")
	_modal_title.text = String(spec["title"])
	_modal_subtitle.text = String(spec["subtitle"])

	var counts: Dictionary = st["action_counts"] as Dictionary
	for sid_k: String in STATION_ORDER:
		if not _tab_buttons.has(sid_k):
			continue
		var tb: Button = _tab_buttons[sid_k] as Button
		var srec: Dictionary = _by_id[sid_k] as Dictionary
		var cnt := int(counts.get(sid_k, 0))
		var mark := "▸ " if sid_k == _active_station_id else ""
		tb.text = "%s%s (%d)" % [mark, String(srec["short_label"]), cnt]
		tb.theme_type_variation = &"PrimaryButton" if sid_k == _active_station_id else &""

	var tiles := _build_telemetry_tiles(_active_station_id, _active_slot_id)
	for i in mini(_telemetry_tiles.size(), tiles.size()):
		var row: Dictionary = _telemetry_tiles[i] as Dictionary
		var td: Dictionary = tiles[i] as Dictionary
		(row["k"] as Label).text = PlainWords.line(String(td["k"]))
		var said := PlainWords.fact(String(td["v"]))
		(row["v"] as Label).text = said if said != "" else ScreenWords.w("inn.hearth_activities.none_yet")
		(row["sb"] as StyleBoxFlat).border_color = accent

	var acts: Array = spec.get("actions", []) as Array
	for i in _action_buttons.size():
		if i < acts.size():
			var ad: Dictionary = acts[i] as Dictionary
			_action_buttons[i].visible = true
			var lbl_txt := String(ad["label"])
			if _active_station_id == "knucklebones_table" and String(ad["id"]) == "cycle_stake":
				var cur_stake := int((st["dice"] as Dictionary)["stake"])
				lbl_txt = ScreenWords.w("inn.hearth_activities.n_1_set_the_stake_now", {"money": VoiceWords.money(cur_stake)})
			var hint_txt := String(ad["hint"])
			_action_buttons[i].disabled = false
			if String(ad["id"]) == "take_bill":
				var hang := bills(_active_slot_id)
				_action_buttons[i].disabled = hang.is_empty()
				lbl_txt = ScreenWords.w("inn.hearth_activities.n_2_take_the_bill", {"title": hang[0]["title"]}) if not hang.is_empty() else lbl_txt
				hint_txt = hint_txt if not hang.is_empty() else ScreenWords.w("inn.hearth_activities.no_bill_tonight")
			_action_buttons[i].text = lbl_txt
			_action_hints[i].visible = true
			_action_hints[i].text = "  %s" % hint_txt
		else:
			_action_buttons[i].visible = false
			_action_hints[i].visible = false

	var last_b := String((st["last_badge"] as Dictionary).get(_active_station_id, ""))
	var last_d := String((st["last_detail"] as Dictionary).get(_active_station_id, ""))
	if last_b != "":
		_feed_badge_lbl.text = last_b
		_feed_detail_lbl.text = last_d
		_feed_meta_lbl.text = ScreenWords.w("inn.hearth_activities.purse_2", {"silver": VoiceWords.money(int(st["silver"]))})
	else:
		_feed_badge_lbl.text = ScreenWords.w("inn.hearth_activities.ready_when_you_are")
		_feed_detail_lbl.text = String(spec["motto"])
		_feed_meta_lbl.text = ScreenWords.w("inn.hearth_activities.purse_2", {"silver": VoiceWords.money(int(st["silver"]))})

	if ModalCard.active():
		var facts: Array = []
		for td: Dictionary in tiles:
			facts.append({"k": td["k"], "v": td["v"]})
		var choices: Array = []
		for i in mini(_action_buttons.size(), acts.size()):
			choices.append({"id": str(i), "text": ModalCard.unnumbered(_action_buttons[i].text), "hint": _action_hints[i].text.strip_edges(),
				"enabled": not _action_buttons[i].disabled})
		ModalCard.present(_modal_layer, _modal_panel, {"title": String(spec["title"]), "subtitle": ScreenWords.w("inn.hearth_activities.the_sunken_flagon"), "body": String(spec["motto"]),
			"facts": facts, "notice": {"title": last_b, "text": last_d} if last_b != "" else {}, "choices": choices},
			func(id: String) -> void: _on_action_btn_pressed(int(id)), func() -> void: close_activity(true))
		return
	_apply_modal_layout()


# ==============================================================================
# Save-Safe JSON Persistence & Deterministic SHA-256 Digest (ZERO var_to_bytes)
# ==============================================================================

func export_state_dict() -> Dictionary:
	_ensure_simulators()
	var slots_out: Dictionary = {}
	var sids := active_slots()
	for sid: int in sids:
		var sr := (_slots[sid] as Dictionary).duplicate(true)
		slots_out[str(sid)] = sr

	var raw := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"settlement_id": _settlement_id,
		"state_tag_i64": ACTIVITY_STATE_TAG | _action_seq,
		"action_seq": _action_seq,
		"slots": slots_out,
	}
	var encoded: Dictionary = DeterministicRng.encode_json_safe(raw, true) as Dictionary
	encoded["campcraft_sim"] = campcraft_sim.export_state_dict()
	return encoded


static func _unwrap_i64(v: Variant) -> Variant:
	if v is Dictionary:
		var dd: Dictionary = v as Dictionary
		if dd.size() == 1 and dd.has(DeterministicRng.I64_TAG) and dd[DeterministicRng.I64_TAG] is String:
			var parsed := DeterministicRng.from_hex64(String(dd[DeterministicRng.I64_TAG]), true)
			if bool(parsed.get("ok", false)):
				return int(parsed["value"])
		var out_d: Dictionary = {}
		for k: Variant in dd.keys():
			out_d[String(k)] = _unwrap_i64(dd[k])
		return out_d
	if v is Array:
		var out_a: Array = []
		for item: Variant in (v as Array):
			out_a.append(_unwrap_i64(item))
		return out_a
	return v


func import_state_dict(state: Dictionary) -> bool:
	if not (state is Dictionary):
		return false
	var outer: Dictionary = {}
	for k: Variant in state.keys():
		if String(k) != "campcraft_sim":
			outer[String(k)] = state[k]
	var root_v: Variant = _unwrap_i64(outer)
	if not (root_v is Dictionary):
		return false
	var root_d: Dictionary = root_v as Dictionary
	if String(root_d.get("format", "")) != SCHEMA_FORMAT or int(root_d.get("schema_version", 0)) != SCHEMA_VERSION:
		return false

	world_seed = int(root_d.get("world_seed", world_seed))
	_settlement_id = int(root_d.get("settlement_id", _settlement_id))
	_action_seq = int(root_d.get("action_seq", 0))
	_ensure_simulators()

	if state.get("campcraft_sim") is Dictionary:
		var camp_in: Dictionary = state["campcraft_sim"] as Dictionary
		var camp_res: Dictionary = campcraft_sim.import_state_dict_checked(camp_in)
		if not bool(camp_res.get("ok", false)):
			# If caller ran DeterministicRng.parse_json_safe first, re-tag int64s for CampcraftHearthSim.
			var re_enc: Variant = DeterministicRng.encode_json_safe(_unwrap_i64(camp_in), false)
			if re_enc is Dictionary:
				camp_res = campcraft_sim.import_state_dict_checked(re_enc as Dictionary)
		if not bool(camp_res.get("ok", false)):
			return false

	_slots.clear()
	var slots_in: Variant = root_d.get("slots", {})
	if slots_in is Dictionary:
		for ks: Variant in (slots_in as Dictionary).keys():
			var kstr := String(ks).strip_edges()
			if not kstr.is_valid_int():
				continue
			var sid := clampi(kstr.to_int(), 0, MAX_SLOT_ID)
			var sv: Variant = (slots_in as Dictionary)[ks]
			if not (sv is Dictionary):
				continue
			var sr := (sv as Dictionary).duplicate(true)
			sr["slot_id"] = sid
			for ik: String in ["person_id", "silver", "stamina_bonus", "morale_bonus", "regulars_goodwill", "ales_ordered", "stews_eaten", "rounds_bought"]:
				sr[ik] = int(sr.get(ik, 0))
			if sr.get("dice") is Dictionary:
				var dd: Dictionary = sr["dice"] as Dictionary
				for dk: String in ["stake", "current_pot", "pressed_count", "player_total", "house_total", "wins", "losses", "pushes", "silver_won", "silver_lost", "net_silver", "hot_streak", "best_streak", "roll_seq"]:
					dd[dk] = int(dd.get(dk, 0))
				dd["round_active"] = bool(dd.get("round_active", false))
				for arr_k: String in ["player_dice", "house_dice"]:
					var a_in: Array = dd.get(arr_k, [0, 0]) as Array
					dd[arr_k] = [int(a_in[0]) if a_in.size() > 0 else 0, int(a_in[1]) if a_in.size() > 1 else 0]
			if sr.get("bounty") is Dictionary:
				var bd: Dictionary = sr["bounty"] as Dictionary
				bd["inspections"] = int(bd.get("inspections", 0))
				bd["provision_claimed"] = bool(bd.get("provision_claimed", false))
				if bd.get("pinned_rumours") is Array:
					for r_item: Variant in (bd["pinned_rumours"] as Array):
						if r_item is Dictionary:
							(r_item as Dictionary)["tick"] = int((r_item as Dictionary).get("tick", 0))
			if sr.get("action_counts") is Dictionary:
				var ac: Dictionary = sr["action_counts"] as Dictionary
				for ak: Variant in ac.keys():
					ac[String(ak)] = int(ac[ak])
			_slots[sid] = sr
			# Sync restored silver into live ItemLedger if bound and active.
			if _item_ledger != null and _item_ledger.is_slot_active(sid):
				(_item_ledger.slot_state(sid) as Dictionary)["coin"] = int(sr["silver"])

	if _modal_open:
		_refresh_modal()
	return true


func state_digest() -> String:
	_ensure_simulators()
	return DeterministicRng.hash_variant({
		"activities": export_state_dict(),
		"campcraft_digest": campcraft_sim.state_digest(),
	})


## Heat in words (VOICE: no degrees).
static func _warmth_word(c: float) -> String:
	return ScreenWords.w("inn.hearth_activities.cold") if c < 8.0 else ScreenWords.w("inn.hearth_activities.cool") if c < 15.0 else ScreenWords.w("inn.hearth_activities.warm") if c < 30.0 else ScreenWords.w("inn.hearth_activities.hot")
