class_name InnPatronTalesAndGear
extends Node3D
## Wave 10B — Sunken Flagon Inn Travelling Peddler, Hearth Skald & Guest-Book Chest.
##
## Mounts 3 grounded, non-overlapping interactive taproom landmarks inside The Sunken Flagon Inn
## (strictly clear of player spawn, entrance corridor, Marta behind the bar, all seated regulars,
## tables, stair foot, water butt, NW well/thatch, and all 3 Wave 8C InnHearthActivities stations):
##   1. inn_peddler_pack    -> Travelling Peddler's Pack & Curio Trunk
##                             (ItemLedger + CaravanRouteSim + SoundBank)
##   2. inn_hearth_skald    -> The Hearthside Skald's Stool & Harp
##                             (FestivalTourneySim + AdaptiveMusicDirector via world_hud + NoticeFeed)
##   3. inn_guestbook_chest -> The Flagon Guest-Book & Wayfarer Chest
##                             (lossless >2^53 $i64 Guest-Book registry + Wayfarer Stash + Hearth Rest)
##
## Interactive upright Hearthfolk UiSkin overlay (CanvasLayer):
##   - Opens via proximity + canonical `interact` InputMap action or `open_station(station_id, slot_id)`
##   - Closes cleanly via canonical `menu_back` / `pause` / `ui_cancel` actions, Close button,
##     or mutual suppression from DialoguePanel / PauseMenu / WorldHudOrchestrator / InnHearthActivities
##   - Strictly upright (0.0 rad rotation on every Control), WCAG AA contrast, zero clipping
##     at both 1280x720 and 1920x1080 viewports
##
## Strictly MULTIPLAYER_READY & deterministic:
##   - ALL purchases, verses, guest-book entries, and rest counts strictly keyed by `slot_id: int`
##   - ZERO player singletons, ZERO raw key/mouse constants, ZERO raw engine RNG calls
##   - Lossless `$i64` JSON-safe `export_state_dict() -> Dictionary` and `import_state_dict(state: Dictionary) -> bool`
##     (ZERO var_to_bytes, ZERO store_var)
##   - 0-orphan idempotent teardown via `prepare_for_teardown()`.

signal station_opened(slot_id: int, station_id: String)
signal station_closed(slot_id: int, station_id: String)
signal station_action_performed(slot_id: int, station_id: String, action_id: String, receipt: Dictionary)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const ModalCard := preload("res://ui/kit/modal_card.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const _KeyCapKit = preload("res://ui/kit/ui_keycap.gd")
const PlainWords := preload("res://ui/kit/plain_words.gd")
const PropBakerT := preload("res://world/prop_baker.gd")
const CaravanSimT := preload("res://world/caravans/caravan_route_sim.gd")
const FestivalSimT := preload("res://world/festivals/festival_tourney_sim.gd")
const AdaptiveMusicT := preload("res://polish/adaptive_music.gd")

const SCHEMA_FORMAT := "realm_inn_patron_tales_gear/1"
const SCHEMA_VERSION := 1
const MAX_SLOT_ID := 120
const DEFAULT_STARTING_SILVER := 45
const DEFAULT_STARTING_CURIOS := 3
const INTERACT_RADIUS_M := 2.9

## Travelling Peddler pricing (in silver coins).
const PRICE_FLINT_TINDER := 4
const PRICE_CLOAK_PATCH := 7
const PRICE_TORCH_OIL := 6
const SELL_CURIO_SILVER := 9

## Strictly positive 64-bit domain tags (> 2^53 - 1) exercising lossless $i64 JSON persistence.
const STATE_TAG_DOMAIN_BIT := 0x6D00000000000000
const GUESTBOOK_ID_DOMAIN_BIT := 0x6E00000000000000

const STATION_ORDER: Array[String] = [
	"inn_peddler_pack",
	"inn_hearth_skald",
	"inn_guestbook_chest",
]

## Grounded taproom floor voxel coordinates (FY = 48 = DungeonBuilder.FY).
## Verified strictly clear of entrance corridor, Marta's bar, NW well/thatch, water butt,
## trestle & round tables, stair foot, all 9/12 regulars' seats, and all 3 Wave 8C stations.
const STATION_SPECS: Array[Dictionary] = [
	{
		"id": "inn_peddler_pack",
		"title": "inn.patron_tales_and_gear.the_peddlers_pack",
		"short_label": "inn.patron_tales_and_gear.peddlers_pack",
		"prompt_label": "inn.patron_tales_and_gear.inspect_peddlers_pack_curio",
		"verb": "inn.patron_tales_and_gear.look_through_the_peddlers_pack",
		"subtitle": "inn.patron_tales_and_gear.road_gear_and_curios_off_the",
		"voxel": Vector3(316.0, 48.0, 532.0),
		"yaw_deg": -85.0,
		"accent_hex": "#8c4a1d",
		"motto": "inn.patron_tales_and_gear.everything_a_road_can_want_and",
		"actions": [
			{
				"id": "buy_flint_tinder",
				"label": "inn.patron_tales_and_gear.n_1_buy_flint_and_tinder_4",
				"hint": "inn.patron_tales_and_gear.dry_in_its_waxed_box_it_goes_in",
				"cue": "ui_coin_clink",
			},
			{
				"id": "buy_cloak_patch",
				"label": "inn.patron_tales_and_gear.n_2_buy_a_cloak_patch_7_coppers",
				"hint": "inn.patron_tales_and_gear.waxed_wool_to_keep_the_weather",
				"cue": "ui_coin_clink",
			},
			{
				"id": "buy_torch_oil",
				"label": "inn.patron_tales_and_gear.n_3_buy_torch_oil_6_coppers",
				"hint": "inn.patron_tales_and_gear.for_dark_places_and_what_lights",
				"cue": "ui_coin_clink",
			},
			{
				"id": "sell_road_curio",
				"label": "inn.patron_tales_and_gear.n_4_sell_something_you_found_9",
				"hint": "inn.patron_tales_and_gear.he_buys_what_the_road_drops",
				"cue": "ui_coin_clink",
			},
		],
	},
	{
		"id": "inn_hearth_skald",
		"title": "inn.patron_tales_and_gear.the_skalds_stool",
		"short_label": "inn.patron_tales_and_gear.hearth_skald",
		"prompt_label": "inn.patron_tales_and_gear.request_a_song_at_the_hearth",
		"verb": "inn.patron_tales_and_gear.ask_the_skald_for_a_song",
		"subtitle": "inn.patron_tales_and_gear.ballads_of_the_valley_and_a",
		"voxel": Vector3(208.0, 48.0, 556.0),
		"yaw_deg": -115.0,
		"accent_hex": "#7a2a22",
		"motto": "inn.patron_tales_and_gear.a_stool_a_harp_with_a_mended",
		"actions": [
			{
				"id": "request_sunken_vault_ballad",
				"label": "inn.patron_tales_and_gear.n_1_ask_for_the_ballad_of_the",
				"hint": "inn.patron_tales_and_gear.there_is_truth_in_the_third",
				"cue": "page_turn",
			},
			{
				"id": "request_belorgard_harvest_air",
				"label": "inn.patron_tales_and_gear.n_2_ask_for_the_harvest_air",
				"hint": "inn.patron_tales_and_gear.the_whole_room_knows_it",
				"cue": "ui_notice_chime",
			},
			{
				"id": "lead_dusk_drinking_chorus",
				"label": "inn.patron_tales_and_gear.n_3_lead_the_drinking_chorus",
				"hint": "inn.patron_tales_and_gear.loud_matters_more_than_good",
				"cue": "ui_notice_chime",
			},
		],
	},
	{
		"id": "inn_guestbook_chest",
		"title": "inn.patron_tales_and_gear.the_guest_book",
		"short_label": "inn.patron_tales_and_gear.guest_book",
		"prompt_label": "inn.patron_tales_and_gear.open_flagon_guest_book_wayfarer",
		"verb": "inn.patron_tales_and_gear.sign_the_guest_book",
		"subtitle": "inn.patron_tales_and_gear.sign_the_book_take_a_room_rest",
		"voxel": Vector3(248.0, 48.0, 558.0),
		"yaw_deg": -135.0,
		"accent_hex": "#5f4320",
		"motto": "inn.patron_tales_and_gear.names_back_to_the_inns_first",
		"actions": [
			{
				"id": "sign_guestbook",
				"label": "inn.patron_tales_and_gear.n_1_sign_your_name",
				"hint": "inn.patron_tales_and_gear.so_somebody_will_know_you_came",
				"cue": "page_turn",
			},
			{
				"id": "inspect_wayfarer_stash",
				"label": "inn.patron_tales_and_gear.n_2_look_over_your_kit",
				"hint": "inn.patron_tales_and_gear.what_you_carry_and_what_it",
				"cue": "page_turn",
			},
			{
				"id": "rest_until_first_light",
				"label": "inn.patron_tales_and_gear.n_3_rest_by_the_hearth_till_first",
				"hint": "inn.patron_tales_and_gear.wake_warm_and_whole",
				"cue": "ui_notice_chime",
			},
		],
	},
]

const SUNKEN_VAULT_LORE_HINTS: Array[String] = [
	"inn.patron_tales_and_gear.beneath_the_third_cellar",
	"inn.patron_tales_and_gear.old_masons_carved_a_sunken",
	"inn.patron_tales_and_gear.salt_peddlers_tell_of_a_sealed",
	"inn.patron_tales_and_gear.where_the_gibbet_road_dips_past",
]

const HARVEST_AIR_VERSES: Array[String] = [
	"inn.patron_tales_and_gear.raise_the_beechwood_bowl_to",
	"inn.patron_tales_and_gear.clap_the_oak_plank_twice_for",
	"inn.patron_tales_and_gear.fiddle_swift_and_harp_strings",
]

const GUESTBOOK_INSCRIPTIONS: Array[String] = [
	"inn.patron_tales_and_gear.arrived_dry_cloaked_at_dusk",
	"inn.patron_tales_and_gear.shared_spiced_ale_beside_the",
	"inn.patron_tales_and_gear.rested_by_the_stair_foot",
	"inn.patron_tales_and_gear.marked_safe_passage_from_tunnel",
]


class _FlagonRoadAtlas extends RefCounted:
	var _tick: int = 1440

	func _init(p_tick: int = 1440) -> void:
		_tick = p_tick

	func get_tick() -> int:
		return _tick

	func get_settlements() -> Array:
		return [
			{"id": 1, "name": ScreenWords.w("inn.hearth_activities.the_sunken_flagon"), "x": 1600, "z": 1600, "tier": 2, "population": 180, "owner": 1},
			{"id": 2, "name": ScreenWords.w("inn.patron_tales_and_gear.belorgard_causeway"), "x": 4800, "z": 2400, "tier": 2, "population": 260, "owner": 1},
			{"id": 3, "name": ScreenWords.w("inn.patron_tales_and_gear.harrow_ford"), "x": 8200, "z": 1800, "tier": 3, "population": 420, "owner": 1},
		]

	func get_site_descriptor(sid: int) -> Dictionary:
		match sid:
			1:
				return {"roads": [{"to": 2}]}
			2:
				return {"roads": [{"to": 1}, {"to": 3}]}
			3:
				return {"roads": [{"to": 2}]}
			_:
				return {"roads": []}


var world_seed: int = 0x5EED
var default_slot: int = 0

## Live underlying canonical simulators (RefCounted; strictly slot-keyed).
var caravan_sim: CaravanRouteSim = null
var festival_sim: FestivalTourneySim = null
var _peddler_caravan_id: int = 0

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
var _owns_item_ledger: bool = false

## Grounded station geometry & registry.
var _stations: Array[Dictionary] = []
var _by_id: Dictionary = {}
var _visual_nodes: Array[Node3D] = []
var _world_labels: Array[Label3D] = []

## Per-slot isolated state (slot_id: int -> Dictionary).
var _slots: Dictionary = {}
var _action_seq: int = 0
var _last_receipt: Dictionary = {}
var _audio_receipts: Array[Dictionary] = []
var _music_receipts: Array[Dictionary] = []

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
	name = "InnPatronTalesAndGear"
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
	if caravan_sim == null:
		caravan_sim = CaravanSimT.new(world_seed + 419, 1440)
		var atlas := _FlagonRoadAtlas.new(1440)
		caravan_sim.sync_from_chronicle(atlas)
		_ensure_peddler_caravan_stocked()
	if festival_sim == null:
		festival_sim = FestivalSimT.new(world_seed + 613, 1440)
		festival_sim.ballad_fee_cp = 0
		festival_sim.chronicle_lore["settlements"] = [
			{"id": 1, "name": ScreenWords.w("inn.hearth_activities.the_sunken_flagon")},
			{"id": 2, "name": ScreenWords.w("inn.patron_tales_and_gear.belorgard_valley")},
		]
		festival_sim.chronicle_lore["heroes"] = [
			{"name": ScreenWords.w("inn.hearth_activities.marta_quillfeather"), "settlement": ScreenWords.w("inn.hearth_activities.the_sunken_flagon")},
			{"name": ScreenWords.w("inn.patron_tales_and_gear.harl_tenpenny"), "settlement": ScreenWords.w("inn.patron_tales_and_gear.belorgard_valley")},
		]
		festival_sim.chronicle_lore["monsters"] = [
			{"foe": ScreenWords.w("inn.patron_tales_and_gear.the_sunken_vault_draugr_warden"), "place": ScreenWords.w("inn.patron_tales_and_gear.the_drowned_cellar_crypts")},
		]
		festival_sim.chronicle_lore["wars"] = [
			{"realm_name": ScreenWords.w("inn.patron_tales_and_gear.belorgard_march")},
		]
	if _item_ledger == null:
		var cdata := CraftingData.new()
		_item_ledger = ItemLedger.new(cdata, world_seed, _settlement_id, 1440)
		_owns_item_ledger = true


func _ensure_peddler_caravan_stocked() -> void:
	if caravan_sim == null:
		return
	var need_new := _peddler_caravan_id == 0 or not caravan_sim.caravans.has(_peddler_caravan_id)
	if not need_new:
		var p: Dictionary = caravan_sim.caravans[_peddler_caravan_id] as Dictionary
		var st := String(p.get("status", ""))
		if st == "delivered" or st == "destroyed" or st == "looted":
			need_new = true
		else:
			var cargo: Array = p.get("cargo", []) as Array
			for row: Dictionary in cargo:
				if int(row.get("qty", 0)) < 2:
					row["qty"] = 12
					row["line_value_cp"] = 12 * int(row.get("unit_cp", 20))
	if need_new:
		var disp := caravan_sim.dispatch_caravan(1, 2, "pack_mule_train", ["tools", "cloth", "spices"])
		if bool(disp.get("ok", false)) and disp.get("caravan") is Dictionary:
			_peddler_caravan_id = int((disp["caravan"] as Dictionary)["caravan_id"])
			var p2: Dictionary = caravan_sim.caravans[_peddler_caravan_id] as Dictionary
			for row: Dictionary in (p2.get("cargo", []) as Array):
				row["qty"] = maxi(16, int(row.get("qty", 16)))
				row["line_value_cp"] = int(row["qty"]) * int(row.get("unit_cp", 20))


## Binds live InnEvening scene services (zero singletons; strictly slot-aware).
func bind_context(ctx: Dictionary) -> void:
	if ctx.has("world_seed") and int(ctx["world_seed"]) != 0 and _action_seq == 0 and _slots.is_empty():
		world_seed = int(ctx["world_seed"])
		caravan_sim = null
		festival_sim = null
		_peddler_caravan_id = 0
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
	if ctx.get("item_ledger") is ItemLedger:
		_item_ledger = ctx["item_ledger"] as ItemLedger
		_owns_item_ledger = false
	if ctx.get("notice_feed") is NoticeFeed:
		_notice_feed = ctx["notice_feed"] as NoticeFeed
	if ctx.get("sound_bank") is SoundBank:
		_sound_bank = ctx["sound_bank"] as SoundBank
	if ctx.get("caption_strip") is CaptionStrip:
		_caption_strip = ctx["caption_strip"] as CaptionStrip
	if ctx.get("world_hud") is WorldHudOrchestrator:
		_world_hud = ctx["world_hud"] as WorldHudOrchestrator
	if ctx.get("hud") is Node:
		_hud = ctx["hud"] as Node

	_ensure_simulators()
	register_slot(default_slot)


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
# Grounded 3D Taproom Landmark Construction (Floor-Flush, Zero Ray Obstruction)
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


## P1 perf (round five): a staged build calls build_stations(scene, false), then this once a frame; it adds the next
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
	root_n.name = "InnTalesGear_%s" % st_id
	root_n.position = rec["world_pos"] as Vector3
	root_n.rotation_degrees.y = float(rec.get("yaw_deg", 0.0))

	var mat_oak := _make_mat(Color(0.42, 0.27, 0.15), 0.84)
	var mat_dark_oak := _make_mat(Color(0.24, 0.15, 0.09), 0.88)
	var mat_plank := _make_mat(Color(0.54, 0.37, 0.21), 0.80)
	var mat_maple := _make_mat(Color(0.68, 0.49, 0.27), 0.72)
	var mat_leather := _make_mat(Color(0.36, 0.17, 0.09), 0.78)
	var mat_leather_dark := _make_mat(Color(0.21, 0.10, 0.06), 0.80)
	var mat_wool_red := _make_mat(Color(0.56, 0.18, 0.14), 0.94)
	var mat_wool_ochre := _make_mat(Color(0.72, 0.54, 0.22), 0.93)
	var mat_cloak_green := _make_mat(Color(0.20, 0.33, 0.22), 0.92)
	var mat_iron := _make_mat(Color(0.18, 0.19, 0.22), 0.44, 0.76)
	var mat_brass := _make_mat(Color(0.84, 0.66, 0.26), 0.28, 0.80)
	var mat_glass_oil := _make_mat(Color(0.82, 0.52, 0.16), 0.22, 0.10, 0.45, Color(0.95, 0.62, 0.18))
	var mat_parchment := _make_mat(Color(0.92, 0.86, 0.70), 0.88)
	var mat_parchment_ink := _make_mat(Color(0.22, 0.16, 0.12), 0.90)
	var mat_crimson_book := _make_mat(Color(0.46, 0.11, 0.11), 0.74)
	var mat_seal := _make_mat(Color(0.68, 0.14, 0.12), 0.48)
	var mat_quill := _make_mat(Color(0.96, 0.94, 0.88), 0.60)
	var mat_string := _make_mat(Color(0.95, 0.88, 0.62), 0.35, 0.55)
	var mat_wax := _make_mat(Color(0.95, 0.89, 0.72), 0.76)
	var mat_flame := _make_mat(Color(1.0, 0.84, 0.40), 0.18, 0.0, 3.4, Color(1.0, 0.74, 0.24))

	match st_id:
		"inn_peddler_pack":
			# Grounded low timber merchant pallet & strapped oak-and-leather trunk
			_add_box(root_n, Vector3(1.18, 0.05, 0.76), Vector3(0.0, 0.025, 0.0), mat_dark_oak)
			_add_box(root_n, Vector3(0.96, 0.44, 0.54), Vector3(-0.04, 0.27, 0.04), mat_oak)
			# Domed oak trunk lid with brass edge trim
			_add_box(root_n, Vector3(0.98, 0.08, 0.56), Vector3(-0.04, 0.53, 0.04), mat_plank)
			_add_box(root_n, Vector3(0.92, 0.06, 0.44), Vector3(-0.04, 0.59, 0.04), mat_oak)
			# Dual stitched russet leather cinch straps & iron corner brackets
			for sx: float in [-0.30, 0.22]:
				_add_box(root_n, Vector3(0.08, 0.54, 0.58), Vector3(sx, 0.33, 0.04), mat_leather)
				_add_box(root_n, Vector3(0.09, 0.07, 0.04), Vector3(sx, 0.38, 0.33), mat_brass)
			for cx: float in [-0.51, 0.43]:
				for cz: float in [-0.22, 0.30]:
					_add_box(root_n, Vector3(0.05, 0.46, 0.05), Vector3(cx, 0.28, cz), mat_iron)
			# Center brass padlock & hasp
			_add_box(root_n, Vector3(0.10, 0.12, 0.04), Vector3(-0.04, 0.45, 0.32), mat_brass)
			_add_box(root_n, Vector3(0.07, 0.08, 0.05), Vector3(-0.04, 0.38, 0.33), mat_iron)
			# Rolled woolen bedroll lashed atop the left trunk lid
			_add_cyl(root_n, 0.13, 0.13, 0.48, Vector3(-0.24, 0.72, 0.04), mat_wool_red, Vector3(0.0, 0.0, 90.0))
			_add_cyl(root_n, 0.11, 0.11, 0.49, Vector3(-0.24, 0.72, 0.04), mat_wool_ochre, Vector3(0.0, 0.0, 90.0))
			for bx: float in [-0.38, -0.10]:
				_add_cyl(root_n, 0.136, 0.136, 0.04, Vector3(bx, 0.72, 0.04), mat_leather_dark, Vector3(0.0, 0.0, 90.0))
			# Warm brass storm lantern sitting on the right side of the trunk
			_add_cyl(root_n, 0.085, 0.095, 0.04, Vector3(0.28, 0.64, 0.08), mat_brass)
			_add_cyl(root_n, 0.068, 0.068, 0.18, Vector3(0.28, 0.75, 0.08), mat_flame)
			for la: int in 4:
				var ang := float(la) * PI * 0.5 + 0.4
				_add_box(root_n, Vector3(0.015, 0.20, 0.015), Vector3(0.28 + cos(ang) * 0.075, 0.75, 0.08 + sin(ang) * 0.075), mat_brass)
			_add_cyl(root_n, 0.04, 0.095, 0.07, Vector3(0.28, 0.87, 0.08), mat_brass)
			# Standing timber hanging road-wares rack behind the trunk
			_add_box(root_n, Vector3(0.07, 1.54, 0.07), Vector3(-0.48, 0.79, -0.26), mat_dark_oak)
			_add_box(root_n, Vector3(0.07, 1.54, 0.07), Vector3(0.46, 0.79, -0.26), mat_dark_oak)
			_add_box(root_n, Vector3(1.06, 0.07, 0.08), Vector3(-0.01, 1.50, -0.26), mat_oak)
			_add_box(root_n, Vector3(0.98, 0.05, 0.06), Vector3(-0.01, 1.12, -0.26), mat_plank)
			# Hanging waxed cloak, torch-oil vials, leather flint pouch & brass road bell on rack
			_add_box(root_n, Vector3(0.24, 0.42, 0.08), Vector3(-0.28, 1.24, -0.20), mat_cloak_green)
			_add_box(root_n, Vector3(0.16, 0.18, 0.08), Vector3(-0.02, 1.32, -0.20), mat_leather)
			_add_box(root_n, Vector3(0.04, 0.04, 0.09), Vector3(-0.02, 1.33, -0.19), mat_brass)
			for vx: float in [0.16, 0.27, 0.36]:
				_add_cyl(root_n, 0.032, 0.036, 0.13, Vector3(vx, 1.34, -0.20), mat_glass_oil)
				_add_cyl(root_n, 0.022, 0.022, 0.03, Vector3(vx, 1.42, -0.20), mat_brass)
			# Small side curio tray with brass compass curio & coiled rope
			_add_box(root_n, Vector3(0.30, 0.24, 0.28), Vector3(0.58, 0.14, 0.14), mat_plank)
			_add_cyl(root_n, 0.065, 0.065, 0.03, Vector3(0.58, 0.28, 0.14), mat_brass)
			_add_cyl(root_n, 0.09, 0.09, 0.05, Vector3(0.58, 0.09, -0.14), mat_wool_ochre)

		"inn_hearth_skald":
			# Grounded woven hearthside rug beneath the minstrel's corner
			_add_cyl(root_n, 0.72, 0.74, 0.02, Vector3(0.0, 0.01, 0.0), mat_wool_red, Vector3.ZERO, 16)
			_add_cyl(root_n, 0.56, 0.56, 0.024, Vector3(0.0, 0.012, 0.0), mat_wool_ochre, Vector3.ZERO, 16)
			# Carved oak minstrel stool with cushioned seat & turned legs
			_add_cyl(root_n, 0.20, 0.19, 0.06, Vector3(-0.02, 0.50, 0.06), mat_oak, Vector3.ZERO, 14)
			_add_cyl(root_n, 0.16, 0.17, 0.03, Vector3(-0.02, 0.545, 0.06), mat_leather, Vector3.ZERO, 14)
			for la: int in 4:
				var ang := float(la) * PI * 0.5 + 0.39
				var lx := -0.02 + cos(ang) * 0.13
				var lz := 0.06 + sin(ang) * 0.13
				_add_cyl(root_n, 0.024, 0.028, 0.49, Vector3(lx, 0.245, lz), mat_dark_oak)
			_add_cyl(root_n, 0.14, 0.14, 0.025, Vector3(-0.02, 0.18, 0.06), mat_dark_oak)
			# Propped wooden Celtic Hearth Harp resting on a low timber cradle (left of stool)
			_add_box(root_n, Vector3(0.32, 0.06, 0.22), Vector3(-0.36, 0.05, -0.04), mat_dark_oak)
			# Soundbox (angled upright back), carved forepillar, curved harmonic neck & 6 golden strings
			_add_box(root_n, Vector3(0.11, 0.92, 0.13), Vector3(-0.46, 0.50, -0.06), mat_maple, Vector3(0.0, 12.0, -14.0))
			_add_cyl(root_n, 0.032, 0.042, 1.04, Vector3(-0.20, 0.56, 0.02), mat_oak, Vector3(0.0, 12.0, 8.0))
			_add_box(root_n, Vector3(0.38, 0.075, 0.06), Vector3(-0.33, 1.00, -0.02), mat_maple, Vector3(0.0, 12.0, 18.0))
			_add_box(root_n, Vector3(0.28, 0.07, 0.11), Vector3(-0.34, 0.11, -0.03), mat_dark_oak, Vector3(0.0, 12.0, 0.0))
			for si: int in 6:
				var frac := float(si) / 5.0
				var sx := lerpf(-0.41, -0.25, frac)
				var sz := lerpf(-0.05, 0.01, frac)
				var sh := lerpf(0.68, 0.86, frac)
				var sy := 0.14 + sh * 0.5
				_add_cyl(root_n, 0.0045, 0.0045, sh, Vector3(sx, sy, sz), mat_string, Vector3.ZERO, 6)
				_add_cyl(root_n, 0.009, 0.009, 0.022, Vector3(sx, 0.95 + frac * 0.08, sz), mat_brass, Vector3(90.0, 0.0, 0.0), 6)
			# Propped wooden lute leaning gently beside the right side of the stool
			_add_cyl(root_n, 0.12, 0.10, 0.09, Vector3(0.26, 0.24, -0.02), mat_maple, Vector3(72.0, -18.0, 10.0), 12)
			_add_box(root_n, Vector3(0.045, 0.52, 0.03), Vector3(0.30, 0.58, -0.10), mat_dark_oak, Vector3(-16.0, -18.0, -8.0))
			_add_box(root_n, Vector3(0.05, 0.10, 0.04), Vector3(0.32, 0.84, -0.15), mat_dark_oak, Vector3(-42.0, -18.0, -8.0))
			# Standing brass candle-stand with beeswax pillar & glowing flame
			_add_cyl(root_n, 0.13, 0.15, 0.04, Vector3(0.46, 0.04, 0.14), mat_iron)
			_add_cyl(root_n, 0.022, 0.030, 1.06, Vector3(0.46, 0.58, 0.14), mat_brass)
			_add_cyl(root_n, 0.10, 0.07, 0.035, Vector3(0.46, 1.12, 0.14), mat_brass)
			_add_cyl(root_n, 0.032, 0.036, 0.20, Vector3(0.46, 1.24, 0.14), mat_wax)
			_add_box(root_n, Vector3(0.028, 0.065, 0.028), Vector3(0.46, 1.37, 0.14), mat_flame)
			# Wooden lyric lectern with illuminated lyric parchment sheet
			_add_box(root_n, Vector3(0.28, 0.05, 0.26), Vector3(0.10, 0.045, -0.34), mat_dark_oak)
			_add_box(root_n, Vector3(0.06, 0.94, 0.06), Vector3(0.10, 0.52, -0.34), mat_oak)
			_add_box(root_n, Vector3(0.44, 0.34, 0.035), Vector3(0.10, 1.02, -0.30), mat_oak, Vector3(-34.0, 0.0, 0.0))
			_add_box(root_n, Vector3(0.34, 0.26, 0.015), Vector3(0.10, 1.035, -0.28), mat_parchment, Vector3(-34.0, 0.0, 0.0))
			_add_box(root_n, Vector3(0.24, 0.02, 0.016), Vector3(0.10, 1.08, -0.25), mat_parchment_ink, Vector3(-34.0, 0.0, 0.0))
			_add_box(root_n, Vector3(0.22, 0.02, 0.016), Vector3(0.10, 1.02, -0.29), mat_parchment_ink, Vector3(-34.0, 0.0, 0.0))
			_add_box(root_n, Vector3(0.045, 0.045, 0.018), Vector3(0.20, 0.96, -0.33), mat_seal, Vector3(-34.0, 0.0, 0.0))

		_: # inn_guestbook_chest
			# Grounded oak runner feet + heavy iron-banded wayfarer chest
			for fx: float in [-0.42, 0.42]:
				_add_box(root_n, Vector3(0.12, 0.07, 0.56), Vector3(fx, 0.035, 0.0), mat_dark_oak)
			_add_box(root_n, Vector3(1.02, 0.56, 0.54), Vector3(0.0, 0.35, 0.0), mat_oak)
			_add_box(root_n, Vector3(1.06, 0.08, 0.58), Vector3(0.0, 0.67, 0.0), mat_plank)
			# Forged-iron reinforcing bands, corner plates, side handles & brass lock plate
			for bx: float in [-0.46, -0.18, 0.18, 0.46]:
				_add_box(root_n, Vector3(0.055, 0.64, 0.59), Vector3(bx, 0.39, 0.0), mat_iron)
			_add_box(root_n, Vector3(1.06, 0.045, 0.59), Vector3(0.0, 0.63, 0.0), mat_iron)
			_add_box(root_n, Vector3(0.13, 0.14, 0.04), Vector3(0.0, 0.52, 0.285), mat_brass)
			_add_box(root_n, Vector3(0.03, 0.06, 0.045), Vector3(0.0, 0.51, 0.292), mat_iron)
			for hx: float in [-0.53, 0.53]:
				_add_box(root_n, Vector3(0.04, 0.10, 0.16), Vector3(hx, 0.42, 0.0), mat_iron)
			# Open leather-bound Guest Ledger atop the wayfarer chest
			_add_box(root_n, Vector3(0.46, 0.025, 0.34), Vector3(-0.08, 0.725, 0.02), mat_crimson_book)
			_add_box(root_n, Vector3(0.20, 0.038, 0.30), Vector3(-0.19, 0.752, 0.02), mat_parchment, Vector3(0.0, 0.0, 6.0))
			_add_box(root_n, Vector3(0.20, 0.038, 0.30), Vector3(0.03, 0.752, 0.02), mat_parchment, Vector3(0.0, 0.0, -6.0))
			for ly: float in [-0.08, -0.02, 0.04, 0.10]:
				_add_box(root_n, Vector3(0.14, 0.008, 0.015), Vector3(-0.19, 0.774, ly + 0.02), mat_parchment_ink)
				_add_box(root_n, Vector3(0.14, 0.008, 0.015), Vector3(0.03, 0.774, ly + 0.02), mat_parchment_ink)
			# Crimson bookmark ribbon & wax seal on right page
			_add_box(root_n, Vector3(0.022, 0.015, 0.24), Vector3(-0.08, 0.768, 0.14), mat_seal)
			_add_box(root_n, Vector3(0.045, 0.014, 0.045), Vector3(0.08, 0.774, 0.11), mat_seal)
			# Brass inkwell & white goose-quill feather standing beside the ledger
			_add_cyl(root_n, 0.048, 0.056, 0.07, Vector3(0.26, 0.745, 0.10), mat_brass)
			_add_cyl(root_n, 0.032, 0.032, 0.02, Vector3(0.26, 0.782, 0.10), mat_parchment_ink)
			_add_box(root_n, Vector3(0.014, 0.26, 0.014), Vector3(0.29, 0.89, 0.11), mat_quill, Vector3(-12.0, 0.0, -24.0))
			_add_box(root_n, Vector3(0.055, 0.14, 0.012), Vector3(0.33, 0.96, 0.12), mat_quill, Vector3(-12.0, 0.0, -24.0))
			# Desk candle in brass saucer lighting the Guest-Book pages
			_add_cyl(root_n, 0.072, 0.064, 0.022, Vector3(0.34, 0.722, -0.14), mat_brass)
			_add_cyl(root_n, 0.026, 0.030, 0.17, Vector3(0.34, 0.818, -0.14), mat_wax)
			_add_box(root_n, Vector3(0.024, 0.055, 0.024), Vector3(0.34, 0.935, -0.14), mat_flame)
			# Folded wayfarer wool blanket tucked neatly on the left side of the chest
			_add_box(root_n, Vector3(0.28, 0.14, 0.36), Vector3(-0.38, 0.78, -0.02), mat_cloak_green)
			_add_box(root_n, Vector3(0.29, 0.04, 0.05), Vector3(-0.38, 0.78, -0.02), mat_leather)

	if DisplayServer.get_name() != "headless":
		var glow := OmniLight3D.new()
		glow.name = "StationGlow"
		glow.shadow_enabled = false
		if st_id == "inn_peddler_pack":
			glow.light_color = Color("#ffb95a")
			glow.light_energy = 1.45
			glow.omni_range = 4.2
			glow.position = Vector3(0.26, 1.12, 0.22)
		elif st_id == "inn_hearth_skald":
			glow.light_color = Color("#ffc468")
			glow.light_energy = 1.42
			glow.omni_range = 4.2
			glow.position = Vector3(0.32, 1.48, 0.22)
		else:
			glow.light_color = Color("#ffca76")
			glow.light_energy = 1.38
			glow.omni_range = 4.0
			glow.position = Vector3(0.20, 1.24, 0.12)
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
		lbl.position = Vector3(0.0, 1.88 if st_id == "inn_peddler_pack" else (1.72 if st_id == "inn_hearth_skald" else 1.42), 0.0)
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
		var wp: Vector3 = (s["world_pos"] as Vector3) + Vector3(0.0, 0.95, 0.0)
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


func get_music_receipts() -> Array[Dictionary]:
	return _music_receipts.duplicate(true)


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
	var display_name := String(config.get("display_name", ScreenWords.w("inn.hearth_activities.wayfarer_slot", {"sid": sid})))
	var person_id := int(config.get("person_id", 2100 + sid))
	var start_curios := maxi(0, int(config.get("starting_curios", DEFAULT_STARTING_CURIOS)))

	if _item_ledger != null and not _item_ledger.is_slot_active(sid):
		_item_ledger.join_player(sid, person_id, display_name, ScreenWords.w("inn.hearth_activities.the_sunken_flagon"), "hearthfolk", start_silver)

	if caravan_sim != null and not caravan_sim.is_slot_active(sid):
		caravan_sim.join_slot(sid, person_id, display_name, 5000)
	if festival_sim != null and not festival_sim.is_slot_active(sid):
		festival_sim.join_slot(sid, person_id, display_name, 500, "hearthfolk")
	if _quest_log != null:
		_quest_log.ensure_slot(sid)
	if _notice_feed != null and not _notice_feed.has_slot(sid):
		_notice_feed.register_slot(sid)

	var st := {
		"slot_id": sid,
		"person_id": person_id,
		"display_name": display_name,
		"silver": maxi(0, start_silver),
		"road_curios": start_curios,
		"curios_sold": 0,
		"peddler_purchases": 0,
		"kit": {
			"flint_tinder": 0,
			"cloak_patch": 0,
			"torch_oil": 0,
		},
		"skald": {
			"ballads_heard": 0,
			"harvest_airs_heard": 0,
			"choruses_led": 0,
			"morale_bonus": 0,
			"regulars_mood_bonus": 0,
			"lore_hints": [],
			"ballad_ids": [],
			"last_verse": "",
			"last_music_mood": "",
		},
		"guestbook": {
			"entry_seq": 0,
			"entries": [],
			"stash_inspections": 0,
			"hearth_rests": 0,
			"warmth_pct": 78,
			"stamina_pct": 82,
		},
		"action_counts": {
			"inn_peddler_pack": 0,
			"inn_hearth_skald": 0,
			"inn_guestbook_chest": 0,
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


func _sync_ledger_commodity(slot_id: int, comm_id: String, delta_qty: int, unit_kg: float) -> int:
	if _item_ledger == null or not _item_ledger.is_slot_active(slot_id):
		return maxi(0, delta_qty)
	var lst: Dictionary = _item_ledger.slot_state(slot_id)
	var comms: Dictionary = lst["commodities"] as Dictionary
	var skey := "%s|dry|fine" % comm_id
	var cur := int((comms[skey] as Dictionary).get("count", 0)) if comms.has(skey) else 0
	var nxt := maxi(0, cur + delta_qty)
	if nxt <= 0:
		comms.erase(skey)
	else:
		comms[skey] = {
			"id": comm_id,
			"count": nxt,
			"freshness_state": "dry",
			"quality_band": "fine",
			"unit_kg": unit_kg,
		}
	_item_ledger._recompute_encumbrance(lst)
	return nxt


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


func _alloc_guestbook_entry_id(sid: int, entry_seq: int) -> int:
	var salt := RealmRng.draw_u64(world_seed, sid + 1, RealmRng.STREAM_SYS_ID_SALT, entry_seq, 0x6762) & 0x3FFFFF
	return GUESTBOOK_ID_DOMAIN_BIT | ((sid & 0xFFFFF) << 42) | ((entry_seq & 0xFFFFF) << 22) | salt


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
		"inn_peddler_pack":
			res = _exec_peddler_action(sid, st, act_id)
		"inn_hearth_skald":
			res = _exec_skald_action(sid, st, act_id)
		"inn_guestbook_chest":
			res = _exec_guestbook_action(sid, st, act_id, extra)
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
	var cue_str := ", ".join(cues_played) if not cues_played.is_empty() else "page_turn"
	(st["last_badge"] as Dictionary)[st_id] = badge
	(st["last_detail"] as Dictionary)[st_id] = detail
	(st["last_cue"] as Dictionary)[st_id] = cue_str

	_last_receipt = res.duplicate(true)
	if _modal_open and _active_station_id == st_id and _active_slot_id == sid:
		_refresh_modal()
	station_action_performed.emit(sid, st_id, act_id, res.duplicate(true))
	return res


func _exec_peddler_action(sid: int, st: Dictionary, act_id: String) -> Dictionary:
	_ensure_peddler_caravan_stocked()
	var kit: Dictionary = st["kit"] as Dictionary
	match act_id:
		"buy_flint_tinder":
			if not _adjust_silver(sid, -PRICE_FLINT_TINDER):
				return {"ok": false, "error": "insufficient_silver", "badge": ScreenWords.w("inn.hearth_activities.purse_too_light"), "detail": ScreenWords.w("inn.patron_tales_and_gear.need_for_flint_and_tinder_kit", {"money": VoiceWords.money(PRICE_FLINT_TINDER), "silver": int(st["silver"])}), "cues": ["ui_coin_clink"]}
			kit["flint_tinder"] = int(kit["flint_tinder"]) + 1
			st["peddler_purchases"] = int(st["peddler_purchases"]) + 1
			var ledger_qty := _sync_ledger_commodity(sid, "peddler_flint_tinder_kit", 1, 0.35)
			var car_trade := caravan_sim.trade_enroute(sid, _peddler_caravan_id, "tools", 1, null)
			var cues := [_play_sfx(sid, &"ui_coin_clink"), _play_sfx(sid, &"page_turn")]
			var line := ScreenWords.w("inn.patron_tales_and_gear.you_buy_a_flint_and_tinder_kit", {"money": VoiceWords.money(PRICE_FLINT_TINDER), "flint_tinder": int(kit["flint_tinder"])})
			var notice := _post_notice(sid, "inn_peddler_pack", line)
			return {
				"ok": true,
				"item_id": "peddler_flint_tinder_kit",
				"cost_silver": PRICE_FLINT_TINDER,
				"qty_owned": int(kit["flint_tinder"]),
				"ledger_qty": ledger_qty,
				"caravan_id": _peddler_caravan_id,
				"caravan_trade_ok": bool(car_trade.get("ok", false)),
				"badge": ScreenWords.w("inn.patron_tales_and_gear.flint_and_tinder_kit", {"money": VoiceWords.money(PRICE_FLINT_TINDER)}),
				"detail": line,
				"cues": cues,
				"notice": notice,
			}

		"buy_cloak_patch":
			if not _adjust_silver(sid, -PRICE_CLOAK_PATCH):
				return {"ok": false, "error": "insufficient_silver", "badge": ScreenWords.w("inn.hearth_activities.purse_too_light"), "detail": ScreenWords.w("inn.patron_tales_and_gear.need_for_waxed_travel_cloak", {"money": VoiceWords.money(PRICE_CLOAK_PATCH), "silver": int(st["silver"])}), "cues": ["ui_coin_clink"]}
			kit["cloak_patch"] = int(kit["cloak_patch"]) + 1
			st["peddler_purchases"] = int(st["peddler_purchases"]) + 1
			var gb: Dictionary = st["guestbook"] as Dictionary
			gb["warmth_pct"] = mini(100, int(gb["warmth_pct"]) + 8)
			var ledger_qty := _sync_ledger_commodity(sid, "peddler_waxed_cloak_patch", 1, 0.45)
			var car_trade := caravan_sim.trade_enroute(sid, _peddler_caravan_id, "cloth", 1, null)
			var cues := [_play_sfx(sid, &"ui_coin_clink"), _play_sfx(sid, &"page_turn")]
			var line := ScreenWords.w("inn.patron_tales_and_gear.you_buy_a_waxed_cloak_patch_for", {"money": VoiceWords.money(PRICE_CLOAK_PATCH), "cloak_patch": int(kit["cloak_patch"])})
			var notice := _post_notice(sid, "inn_peddler_pack", line)
			return {
				"ok": true,
				"item_id": "peddler_waxed_cloak_patch",
				"cost_silver": PRICE_CLOAK_PATCH,
				"qty_owned": int(kit["cloak_patch"]),
				"ledger_qty": ledger_qty,
				"warmth_pct": int(gb["warmth_pct"]),
				"caravan_id": _peddler_caravan_id,
				"caravan_trade_ok": bool(car_trade.get("ok", false)),
				"badge": ScreenWords.w("inn.patron_tales_and_gear.waxed_cloak_patch", {"money": VoiceWords.money(PRICE_CLOAK_PATCH)}),
				"detail": line,
				"cues": cues,
				"notice": notice,
			}

		"buy_torch_oil":
			if not _adjust_silver(sid, -PRICE_TORCH_OIL):
				return {"ok": false, "error": "insufficient_silver", "badge": ScreenWords.w("inn.hearth_activities.purse_too_light"), "detail": ScreenWords.w("inn.patron_tales_and_gear.need_for_vault_torch_oil_vial", {"money": VoiceWords.money(PRICE_TORCH_OIL), "silver": int(st["silver"])}), "cues": ["ui_coin_clink"]}
			kit["torch_oil"] = int(kit["torch_oil"]) + 1
			st["peddler_purchases"] = int(st["peddler_purchases"]) + 1
			var ledger_qty := _sync_ledger_commodity(sid, "peddler_vault_torch_oil", 1, 0.30)
			var car_trade := caravan_sim.trade_enroute(sid, _peddler_caravan_id, "spices", 1, null)
			var cues := [_play_sfx(sid, &"ui_coin_clink"), _play_sfx(sid, &"page_turn")]
			var line := ScreenWords.w("inn.patron_tales_and_gear.you_buy_a_vial_of_torch_oil_for", {"money": VoiceWords.money(PRICE_TORCH_OIL), "torch_oil": int(kit["torch_oil"])})
			var notice := _post_notice(sid, "inn_peddler_pack", line)
			return {
				"ok": true,
				"item_id": "peddler_vault_torch_oil",
				"cost_silver": PRICE_TORCH_OIL,
				"qty_owned": int(kit["torch_oil"]),
				"ledger_qty": ledger_qty,
				"caravan_id": _peddler_caravan_id,
				"caravan_trade_ok": bool(car_trade.get("ok", false)),
				"badge": ScreenWords.w("inn.patron_tales_and_gear.vault_torch_oil_vial", {"money": VoiceWords.money(PRICE_TORCH_OIL)}),
				"detail": line,
				"cues": cues,
				"notice": notice,
			}

		"sell_road_curio":
			var curios_left := int(st["road_curios"])
			if curios_left <= 0:
				return {
					"ok": false,
					"error": "no_road_curios",
					"badge": ScreenWords.w("inn.patron_tales_and_gear.no_road_curios_left"),
					"detail": ScreenWords.w("inn.patron_tales_and_gear.you_have_no_road_curios_left_to"),
					"cues": ["page_turn"],
				}
			st["road_curios"] = curios_left - 1
			st["curios_sold"] = int(st["curios_sold"]) + 1
			_adjust_silver(sid, SELL_CURIO_SILVER)
			_sync_ledger_commodity(sid, "peddler_sold_curio_receipt", 1, 0.05)
			if caravan_sim != null and caravan_sim.settlements.has(1):
				var s1: Dictionary = caravan_sim.settlements[1] as Dictionary
				s1["merchant_wealth_cp"] = int(s1["merchant_wealth_cp"]) + SELL_CURIO_SILVER * 10
			var cues := [_play_sfx(sid, &"ui_coin_clink"), _play_sfx(sid, &"page_turn")]
			var line := ScreenWords.w("inn.patron_tales_and_gear.the_peddler_gives_you_for_a", {"money": VoiceWords.money(SELL_CURIO_SILVER), "silver": VoiceWords.money(int(st["silver"])), "road_curios": VoiceWords.count(int(st["road_curios"]), "curio")})
			var notice := _post_notice(sid, "inn_peddler_pack", line)
			return {
				"ok": true,
				"payout_silver": SELL_CURIO_SILVER,
				"curios_remaining": int(st["road_curios"]),
				"curios_sold": int(st["curios_sold"]),
				"badge": ScreenWords.w("inn.patron_tales_and_gear.curio_sold", {"money": VoiceWords.money(SELL_CURIO_SILVER)}),
				"detail": line,
				"cues": cues,
				"notice": notice,
			}

		_:
			return {"ok": false, "error": "unknown_peddler_action:" + act_id}


func _exec_skald_action(sid: int, st: Dictionary, act_id: String) -> Dictionary:
	var sk: Dictionary = st["skald"] as Dictionary
	var cur_tick := _current_tick()
	match act_id:
		"request_sunken_vault_ballad":
			var b_res := festival_sim.commission_ballad(sid, "monster", {
				"fee_cp": 0,
				"settlement_id": _settlement_id,
				"settlement_name": ScreenWords.w("inn.hearth_activities.the_sunken_flagon"),
			})
			var ballad: Dictionary = b_res.get("ballad", {}) as Dictionary
			var bid := int(ballad.get("ballad_id", 0))
			var hints: Array = sk["lore_hints"] as Array
			var h_idx := RealmRng.draw_int_range(
				world_seed,
				sid,
				RealmRng.STREAM_CNT_TEXT,
				0x5641554C,
				hints.size() + 1,
				0,
				SUNKEN_VAULT_LORE_HINTS.size() - 1
			)
			var chosen_idx := (h_idx + hints.size()) % SUNKEN_VAULT_LORE_HINTS.size()
			var hint_txt := ScreenWords.w(SUNKEN_VAULT_LORE_HINTS[chosen_idx])
			hints.append(hint_txt)
			if bid > 0:
				(sk["ballad_ids"] as Array).append(bid)
			sk["ballads_heard"] = int(sk["ballads_heard"]) + 1
			sk["morale_bonus"] = int(sk["morale_bonus"]) + 14
			sk["last_verse"] = hint_txt
			var music_r := _trigger_music_mood(sid, AdaptiveMusicT.STATE_TAVERN_HEARTH, 1.0, "skald_sunken_vault_ballad")
			sk["last_music_mood"] = String(music_r.get("mood", "tavern_hearth"))
			if _quest_log != null:
				_quest_log.record_rumor(sid, {
					"rumor_id": "skald_vault_lore_s%d_%d" % [sid, int(sk["ballads_heard"])],
					"situation_id": 8240 + int(sk["ballads_heard"]),
					"settlement_id": _settlement_id,
					"tick": cur_tick,
					"text": hint_txt,
				})
			var cues := [_play_sfx(sid, &"page_turn"), _play_sfx(sid, &"ui_notice_chime")]
			var line := ScreenWords.w("inn.patron_tales_and_gear.the_skald_sings_the_ballad_of", {"hint_txt": hint_txt})
			var notice := _post_notice(sid, "inn_hearth_skald", line)
			return {
				"ok": true,
				"ballad_id": bid,
				"ballad_title": String(ballad.get("title", ScreenWords.w("inn.patron_tales_and_gear.ballad_of_the_sunken_vault"))),
				"lore_hint": hint_txt,
				"morale_bonus": int(sk["morale_bonus"]),
				"music_receipt": music_r,
				"badge": ScreenWords.w("inn.patron_tales_and_gear.the_ballad_of_the_sunken_vault"),
				"detail": line,
				"cues": cues,
				"notice": notice,
			}

		"request_belorgard_harvest_air":
			var b_res := festival_sim.commission_ballad(sid, "hero", {
				"fee_cp": 0,
				"settlement_id": _settlement_id,
				"settlement_name": ScreenWords.w("inn.patron_tales_and_gear.belorgard_valley"),
			})
			var ballad: Dictionary = b_res.get("ballad", {}) as Dictionary
			var bid := int(ballad.get("ballad_id", 0))
			if bid > 0:
				(sk["ballad_ids"] as Array).append(bid)
			var air_no := int(sk["harvest_airs_heard"]) + 1
			sk["harvest_airs_heard"] = air_no
			sk["morale_bonus"] = int(sk["morale_bonus"]) + 12
			sk["regulars_mood_bonus"] = int(sk["regulars_mood_bonus"]) + 15
			var v_idx := RealmRng.draw_int_range(
				world_seed,
				sid,
				RealmRng.STREAM_CNT_TEXT,
				0x48415256,
				air_no,
				0,
				HARVEST_AIR_VERSES.size() - 1
			)
			var verse := ScreenWords.w(HARVEST_AIR_VERSES[(v_idx + air_no - 1) % HARVEST_AIR_VERSES.size()])
			sk["last_verse"] = verse
			var music_r := _trigger_music_mood(sid, AdaptiveMusicT.STATE_TAVERN_HEARTH, 1.0, "skald_belorgard_harvest_air")
			sk["last_music_mood"] = String(music_r.get("mood", "tavern_hearth"))
			var cues := [_play_sfx(sid, &"cheer"), _play_sfx(sid, &"ui_notice_chime")]
			var line := ScreenWords.w("inn.patron_tales_and_gear.the_skald_plays_a_belorgard", {"verse": verse})
			var notice := _post_notice(sid, "inn_hearth_skald", line)
			return {
				"ok": true,
				"ballad_id": bid,
				"verse": verse,
				"regulars_mood_bonus": int(sk["regulars_mood_bonus"]),
				"morale_bonus": int(sk["morale_bonus"]),
				"music_receipt": music_r,
				"badge": ScreenWords.w("inn.patron_tales_and_gear.a_belorgard_harvest_air"),
				"detail": line,
				"cues": cues,
				"notice": notice,
			}

		"lead_dusk_drinking_chorus":
			var b_res := festival_sim.commission_ballad(sid, "grand_chronicle", {
				"fee_cp": 0,
				"settlement_id": _settlement_id,
				"settlement_name": ScreenWords.w("inn.hearth_activities.the_sunken_flagon"),
			})
			var ballad: Dictionary = b_res.get("ballad", {}) as Dictionary
			var bid := int(ballad.get("ballad_id", 0))
			if bid > 0:
				(sk["ballad_ids"] as Array).append(bid)
			var chorus_no := int(sk["choruses_led"]) + 1
			sk["choruses_led"] = chorus_no
			sk["morale_bonus"] = int(sk["morale_bonus"]) + 18
			sk["regulars_mood_bonus"] = int(sk["regulars_mood_bonus"]) + 20
			var refrain := String(ballad.get("refrain", ScreenWords.w("inn.patron_tales_and_gear.raise_every_horn_to_the_sunken")))
			var b_title := String(ballad.get("title", ScreenWords.w("inn.patron_tales_and_gear.dusk_drinking_chorus")))
			var chorus_verse := ScreenWords.w("inn.patron_tales_and_gear.chorus", {"chorus_no": chorus_no, "b_title": b_title, "refrain": refrain})
			sk["last_verse"] = chorus_verse
			var music_r := _trigger_music_mood(sid, AdaptiveMusicT.STATE_VICTORY_FLOURISH, 0.5, "skald_dusk_drinking_chorus")
			sk["last_music_mood"] = String(music_r.get("mood", "victory_flourish"))
			if _quest_log != null:
				_quest_log.record_rumor(sid, {
					"rumor_id": "skald_chorus_s%d_%d" % [sid, chorus_no],
					"situation_id": 8280 + chorus_no,
					"settlement_id": _settlement_id,
					"tick": cur_tick,
					"text": chorus_verse,
				})
			var cues := [_play_sfx(sid, &"cheer"), _play_sfx(sid, &"ui_notice_chime")]
			var line := ScreenWords.w("inn.patron_tales_and_gear.you_lead_the_room_in_a_drinking", {"chorus_verse": chorus_verse})
			var notice := _post_notice(sid, "inn_hearth_skald", line, true)
			return {
				"ok": true,
				"ballad_id": bid,
				"chorus_verse": chorus_verse,
				"choruses_led": chorus_no,
				"regulars_mood_bonus": int(sk["regulars_mood_bonus"]),
				"morale_bonus": int(sk["morale_bonus"]),
				"music_receipt": music_r,
				"badge": ScreenWords.w("inn.patron_tales_and_gear.a_drinking_chorus"),
				"detail": line,
				"cues": cues,
				"notice": notice,
			}

		_:
			return {"ok": false, "error": "unknown_skald_action:" + act_id}


func _exec_guestbook_action(sid: int, st: Dictionary, act_id: String, extra: Dictionary) -> Dictionary:
	var gb: Dictionary = st["guestbook"] as Dictionary
	var kit: Dictionary = st["kit"] as Dictionary
	var cur_tick := _current_tick()
	match act_id:
		"sign_guestbook":
			var next_seq := int(gb["entry_seq"]) + 1
			gb["entry_seq"] = next_seq
			var entry_id := _alloc_guestbook_entry_id(sid, next_seq)
			var custom_note := String(extra.get("inscription", "")).strip_edges()
			if custom_note == "":
				var n_idx := RealmRng.draw_int_range(
					world_seed,
					sid,
					RealmRng.STREAM_CNT_TEXT,
					0x47424F4B,
					next_seq,
					0,
					GUESTBOOK_INSCRIPTIONS.size() - 1
				)
				custom_note = ScreenWords.w(GUESTBOOK_INSCRIPTIONS[(n_idx + next_seq - 1) % GUESTBOOK_INSCRIPTIONS.size()])
			var entry := {
				"entry_id": entry_id,
				"entry_seq": next_seq,
				"slot_id": sid,
				"signer_name": String(st["display_name"]),
				"tick": cur_tick,
				"inscription": custom_note,
			}
			(gb["entries"] as Array).append(entry)
			var hex_tag := RealmRng.to_hex64(entry_id)
			var cues := [_play_sfx(sid, &"page_turn"), _play_sfx(sid, &"ui_notice_chime")]
			var line := ScreenWords.w("inn.patron_tales_and_gear.you_sign_the_sunken_flagons", {"nth": _nth(next_seq), "custom_note": custom_note})
			var notice := _post_notice(sid, "inn_guestbook_chest", line)
			return {
				"ok": true,
				"entry_id": entry_id,
				"entry_hex": hex_tag,
				"entry_seq": next_seq,
				"entry": entry.duplicate(true),
				"badge": ScreenWords.w("inn.patron_tales_and_gear.guest_book_signed", {"next_seq": next_seq}),
				"detail": line,
				"cues": cues,
				"notice": notice,
			}

		"inspect_wayfarer_stash":
			gb["stash_inspections"] = int(gb["stash_inspections"]) + 1
			var enc_kg := 0.0
			var comm_types := 0
			if _item_ledger != null and _item_ledger.is_slot_active(sid):
				var lst := _item_ledger.slot_state(sid)
				enc_kg = float(lst.get("encumbrance_kg", 0.0))
				comm_types = (lst.get("commodities", {}) as Dictionary).size()
			var cues := [_play_sfx(sid, &"page_turn")]
			var line := ScreenWords.w("inn.patron_tales_and_gear.your_kit_flint_and_tinder_cloak", {"silver": VoiceWords.money(int(st["silver"])), "flint_tinder": int(kit["flint_tinder"]), "cloak_patch": int(kit["cloak_patch"]), "torch_oil": int(kit["torch_oil"]), "road_curios": int(st["road_curios"]), "enc_kg": "%.1f" % [enc_kg], "comm_types": int(comm_types)})
			return {
				"ok": true,
				"inspections": int(gb["stash_inspections"]),
				"silver": int(st["silver"]),
				"kit": kit.duplicate(true),
				"road_curios": int(st["road_curios"]),
				"encumbrance_kg": snappedf(enc_kg, 0.01),
				"commodity_stacks": comm_types,
				"guestbook_count": (gb["entries"] as Array).size(),
				"badge": ScreenWords.w("inn.patron_tales_and_gear.you_look_through_your_kit"),
				"detail": line,
				"cues": cues,
			}

		"rest_until_first_light":
			var rest_no := int(gb["hearth_rests"]) + 1
			gb["hearth_rests"] = rest_no
			gb["warmth_pct"] = 100
			gb["stamina_pct"] = 100
			var sk: Dictionary = st["skald"] as Dictionary
			sk["morale_bonus"] = int(sk["morale_bonus"]) + 15
			var actor := _actor_for_slot(sid)
			var actor_restored := false
			if actor != null and actor.vitals != null:
				actor.vitals.stamina = actor.vitals.max_stamina
				actor.vitals.hp = minf(actor.vitals.max_hp, actor.vitals.hp + 25.0)
				actor_restored = true
			var cues := [_play_sfx(sid, &"ui_notice_chime"), _play_sfx(sid, &"page_turn")]
			var line := ScreenWords.w("inn.patron_tales_and_gear.first_light_at_the_sunken", {"display_name": String(st["display_name"]), "rest_no": rest_no})
			var notice := _post_notice(sid, "inn_guestbook_chest", line, true)
			return {
				"ok": true,
				"hearth_rests": rest_no,
				"warmth_pct": 100,
				"stamina_pct": 100,
				"actor_vitals_restored": actor_restored,
				"badge": ScreenWords.w("inn.patron_tales_and_gear.rested_until_first_light"),
				"detail": line,
				"cues": cues,
				"notice": notice,
			}

		_:
			return {"ok": false, "error": "unknown_guestbook_action:" + act_id}


func _trigger_music_mood(slot_id: int, mood: StringName, fade_sec: float, reason: String) -> Dictionary:
	var receipt := {
		"slot_id": slot_id,
		"mood": String(mood),
		"reason": reason,
		"applied_to_director": false,
		"director_state": "",
	}
	if _world_hud != null and is_instance_valid(_world_hud) and _world_hud.has_method(&"set_music_mood"):
		var was_muted := AudioServer.is_bus_mute(0)
		var mres: Variant = _world_hud.set_music_mood(mood, fade_sec, reason, false)
		if was_muted or DisplayServer.get_name() == "headless":
			AudioServer.set_bus_mute(0, true)
		if mres is Dictionary and bool((mres as Dictionary).get("ok", false)):
			receipt["applied_to_director"] = true
			receipt["director_state"] = String((mres as Dictionary).get("state", mood))
	_music_receipts.append(receipt)
	if _music_receipts.size() > 64:
		_music_receipts = _music_receipts.slice(_music_receipts.size() - 64)
	return receipt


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

func is_station_open() -> bool:
	return _modal_open and _modal_layer != null and is_instance_valid(_modal_layer) and _modal_layer.visible


func active_station_id() -> String:
	return _active_station_id if is_station_open() else ""


func active_slot_id() -> int:
	return _active_slot_id


func open_station(station_id: String, slot_id: int = -1) -> Dictionary:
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
	station_opened.emit(sid, st_id)
	return {
		"ok": true,
		"station_id": st_id,
		"slot_id": sid,
		"title": String((_by_id[st_id] as Dictionary)["title"]),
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
		_play_sfx(prev_slot, &"ui_panel_close")
	station_closed.emit(prev_slot, prev_id)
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
	if not is_station_open():
		return
	var want_close := (InputMap.has_action(&"menu_back") and event.is_action_pressed(&"menu_back")) \
		or (InputMap.has_action(&"pause") and event.is_action_pressed(&"pause")) \
		or (InputMap.has_action(&"ui_cancel") and event.is_action_pressed(&"ui_cancel"))
	if want_close:
		close_station(true)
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
	_modal_layer.name = "InnPatronTalesGearModal"
	_modal_layer.layer = 27
	_modal_layer.visible = false
	add_child(_modal_layer)

	_modal_panel = PanelContainer.new()
	_modal_panel.name = "TalesGearPanel"
	_modal_panel.rotation = 0.0
	_modal_layer.add_child(_modal_panel)

	var root_vb := VBoxContainer.new()
	root_vb.name = "TalesGearRoot"
	root_vb.add_theme_constant_override(&"separation", 6)
	root_vb.rotation = 0.0
	_modal_panel.add_child(root_vb)

	# Header bar: Eyebrow + Close button
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override(&"separation", 8)
	hdr.rotation = 0.0
	root_vb.add_child(hdr)

	_modal_eyebrow = Label.new()
	_modal_eyebrow.name = "TalesGearEyebrow"
	_modal_eyebrow.text = ScreenWords.w("inn.hearth_activities.the_sunken_flagon")
	_modal_eyebrow.theme_type_variation = &"SectionLabel"
	_modal_eyebrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_eyebrow.add_theme_font_override(&"font", label_font)
	_modal_eyebrow.add_theme_font_size_override(&"font_size", 11)
	_modal_eyebrow.add_theme_color_override(&"font_color", accent_col)
	_modal_eyebrow.rotation = 0.0
	hdr.add_child(_modal_eyebrow)

	_modal_close_btn = Button.new()
	_modal_close_btn.name = "CloseTalesGearButton"
	InputPrompt.live(_modal_close_btn, ScreenWords.raw("inn.hearth_activities.close"))
	_modal_close_btn.custom_minimum_size = Vector2(98.0, 26.0)
	_modal_close_btn.add_theme_font_size_override(&"font_size", 12)
	_modal_close_btn.rotation = 0.0
	_modal_close_btn.pressed.connect(func() -> void: close_station(true))
	hdr.add_child(_modal_close_btn)

	_modal_title = Label.new()
	_modal_title.name = "TalesGearTitle"
	_modal_title.text = ScreenWords.w("inn.patron_tales_and_gear.the_peddlers_pack")
	_modal_title.theme_type_variation = &"TitleLabel"
	_modal_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_title.custom_minimum_size = Vector2(360.0, 0.0)
	_modal_title.add_theme_color_override(&"font_color", ink_col)
	_modal_title.rotation = 0.0
	root_vb.add_child(_modal_title)

	_modal_subtitle = Label.new()
	_modal_subtitle.name = "TalesGearSubtitle"
	_modal_subtitle.text = ""
	_modal_subtitle.theme_type_variation = &"SubtitleLabel"
	_modal_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_subtitle.custom_minimum_size = Vector2(360.0, 0.0)
	_modal_subtitle.add_theme_font_override(&"font", body_reg)
	_modal_subtitle.add_theme_font_size_override(&"font_size", 13)
	_modal_subtitle.add_theme_color_override(&"font_color", muted_col)
	_modal_subtitle.rotation = 0.0
	root_vb.add_child(_modal_subtitle)

	# 3-Landmark Quick Switcher Bar
	var tab_row := HBoxContainer.new()
	tab_row.name = "TalesGearTabRow"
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
		tb.pressed.connect(func() -> void: open_station(sid_k, _active_slot_id))
		tab_row.add_child(tb)
		_tab_buttons[sid_k] = tb

	var sep1 := HSeparator.new()
	sep1.rotation = 0.0
	root_vb.add_child(sep1)

	# 2x2 Recessed Vellum Telemetry Tiles (WCAG AA contrast)
	var tel_grid := GridContainer.new()
	tel_grid.name = "TalesGearTelemetryGrid"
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

		var kl := Label.new()
		kl.text = ScreenWords.w("inn.hearth_activities.metric", {"i": int((i + 1))})
		kl.add_theme_font_override(&"font", label_font)
		kl.add_theme_font_size_override(&"font_size", 10)
		kl.add_theme_color_override(&"font_color", accent_col)
		kl.rotation = 0.0
		tvb.add_child(kl)

		var vl := Label.new()
		vl.text = "--"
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

	# Up to 4 Interactive Action Buttons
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
		btn.name = "TalesGearActionButton%d" % i
		btn.text = ScreenWords.w("inn.hearth_activities.action_2", {"i": int((i + 1))})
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
		hlbl.name = "TalesGearActionHint%d" % i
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

	# Dark-Walnut Outcome Chronicle Strip
	_feed_panel = PanelContainer.new()
	_feed_panel.name = "TalesGearOutcomeLedger"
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
	_feed_badge_lbl.name = "TalesGearOutcomeBadge"
	_feed_badge_lbl.text = ScreenWords.w("inn.patron_tales_and_gear.taproom_landmark_ready")
	_feed_badge_lbl.add_theme_font_override(&"font", label_font)
	_feed_badge_lbl.add_theme_font_size_override(&"font_size", 11)
	_feed_badge_lbl.add_theme_color_override(&"font_color", Color("#f2cf74"))
	_feed_badge_lbl.rotation = 0.0
	fvb.add_child(_feed_badge_lbl)

	_feed_detail_lbl = Label.new()
	_feed_detail_lbl.name = "TalesGearOutcomeDetail"
	_feed_detail_lbl.text = ScreenWords.w("inn.patron_tales_and_gear.select_an_action_above_to_trade")
	if body_reg != null:
		_feed_detail_lbl.add_theme_font_override(&"font", body_reg)
	_feed_detail_lbl.add_theme_font_size_override(&"font_size", 13)
	_feed_detail_lbl.add_theme_color_override(&"font_color", Color("#f5ecd8"))
	_feed_detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feed_detail_lbl.custom_minimum_size = Vector2(360.0, 0.0)
	_feed_detail_lbl.rotation = 0.0
	fvb.add_child(_feed_detail_lbl)

	_feed_meta_lbl = Label.new()
	_feed_meta_lbl.name = "TalesGearOutcomeMeta"
	_feed_meta_lbl.text = ""
	_feed_meta_lbl.add_theme_font_size_override(&"font_size", 11)
	_feed_meta_lbl.add_theme_color_override(&"font_color", Color("#c7d8a8"))
	_feed_meta_lbl.rotation = 0.0
	fvb.add_child(_feed_meta_lbl)

	_footer_lbl = Label.new()
	_footer_lbl.name = "TalesGearFooter"
	InputPrompt.live(_footer_lbl, ScreenWords.raw("inn.hearth_activities.choose_close"))   # the button in focus takes ui_accept; E never chose here
	_footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer_lbl.add_theme_font_size_override(&"font_size", 11)
	_footer_lbl.add_theme_color_override(&"font_color", muted_col)
	_footer_lbl.rotation = 0.0
	root_vb.add_child(_footer_lbl)

	_apply_modal_layout()


func _on_action_btn_pressed(idx: int) -> void:
	if not is_station_open() or not _by_id.has(_active_station_id):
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
	var kit: Dictionary = st["kit"] as Dictionary
	var sk: Dictionary = st["skald"] as Dictionary
	var gb: Dictionary = st["guestbook"] as Dictionary
	match station_id:
		"inn_peddler_pack":
			var car_trades := 0
			if caravan_sim != null and caravan_sim.is_slot_active(slot_id):
				car_trades = int(caravan_sim.get_slot_state(slot_id).get("enroute_trades", 0))
			return [
				{"k": ScreenWords.w("inn.hearth_activities.purse"), "v": ScreenWords.w("inn.patron_tales_and_gear.sold", {"money": VoiceWords.money(silver), "road_curios": VoiceWords.count(int(st["road_curios"]), ScreenWords.w("inn.patron_tales_and_gear.road_curio")), "curios_sold": int(st["curios_sold"])})},
				{"k": ScreenWords.w("inn.patron_tales_and_gear.road_kit"), "v": ScreenWords.w("inn.patron_tales_and_gear.flint_cloak_patch_torch_oil", {"flint_tinder": int(kit["flint_tinder"]), "cloak_patch": int(kit["cloak_patch"]), "torch_oil": int(kit["torch_oil"])})},
				{"k": ScreenWords.w("inn.patron_tales_and_gear.caravan_route"), "v": ScreenWords.w("inn.patron_tales_and_gear.the_belorgard_mule_train", {"count": VoiceWords.count(car_trades, "trade")})},
				{"k": ScreenWords.w("inn.patron_tales_and_gear.the_peddler"), "v": ScreenWords.w("inn.patron_tales_and_gear.bought_from_him", {"peddler_purchases": int(st["peddler_purchases"])})},
			]

		"inn_hearth_skald":
			var mood_lbl := String(sk.get("last_music_mood", ""))
			if mood_lbl == "":
				mood_lbl = "tavern_hearth"
			return [
				{"k": ScreenWords.w("inn.patron_tales_and_gear.songs_heard"), "v": ScreenWords.w("inn.patron_tales_and_gear.vault_ballads_harvest_airs", {"ballads_heard": int(sk["ballads_heard"]), "harvest_airs_heard": int(sk["harvest_airs_heard"])})},
				{"k": ScreenWords.w("inn.patron_tales_and_gear.the_room"), "v": ScreenWords.w("inn.patron_tales_and_gear.choruses_led_warmer_for_it", {"choruses_led": int(sk["choruses_led"]), "regulars_mood_bonus": int(sk["regulars_mood_bonus"])})},
				{"k": ScreenWords.w("inn.patron_tales_and_gear.you_take_away"), "v": ScreenWords.w("inn.patron_tales_and_gear.spirits_hints_about_the_vault", {"morale_bonus": int(sk["morale_bonus"]), "lore_hints": int((sk["lore_hints"] as Array).size())})},
				{"k": ScreenWords.w("inn.patron_tales_and_gear.the_music"), "v": ScreenWords.w("inn.patron_tales_and_gear.the_tune", {"mood_lbl": mood_lbl.replace("_", " ")})},
			]

		_: # inn_guestbook_chest
			var entries: Array = gb["entries"] as Array
			var latest_seal := ScreenWords.w("inn.patron_tales_and_gear.nobody_yet")
			if not entries.is_empty():
				var last_e: Dictionary = entries[-1] as Dictionary
				latest_seal = String(last_e.get("signer_name", "yours"))
			return [
				{"k": ScreenWords.w("inn.patron_tales_and_gear.names"), "v": (ScreenWords.w("inn.patron_tales_and_gear.signed_the_latest_by", {"entries": entries.size(), "latest_seal": latest_seal})) if not entries.is_empty() else ScreenWords.w("inn.patron_tales_and_gear.no_names_yet")},
				{"k": ScreenWords.w("inn.patron_tales_and_gear.you"), "v": ScreenWords.w("inn.patron_tales_and_gear.warm_rested", {"warmth_pct": int(gb["warmth_pct"]), "stamina_pct": int(gb["stamina_pct"])})},
				{"k": ScreenWords.w("inn.patron_tales_and_gear.nights_here"), "v": ScreenWords.w("inn.patron_tales_and_gear.nights_by_the_fire_looks", {"hearth_rests": int(gb["hearth_rests"]), "stash_inspections": int(gb["stash_inspections"])})},
				{"k": ScreenWords.w("inn.patron_tales_and_gear.you_carry"), "v": ScreenWords.w("inn.patron_tales_and_gear.gear_curios", {"money": VoiceWords.money(silver), "torch_oil": int(int(kit["flint_tinder"]) + int(kit["cloak_patch"]) + int(kit["torch_oil"])), "road_curios": int(st["road_curios"])})},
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
			if _active_station_id == "inn_peddler_pack" and String(ad["id"]) == "sell_road_curio":
				lbl_txt = ScreenWords.w("inn.patron_tales_and_gear.n_4_sell_found_road_curio_9", {"road_curios": int(st["road_curios"])})
			_action_buttons[i].text = lbl_txt
			_action_hints[i].visible = true
			_action_hints[i].text = "  %s" % String(ad["hint"])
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
			choices.append({"id": str(i), "text": ModalCard.unnumbered(_action_buttons[i].text), "hint": String((acts[i] as Dictionary)["hint"]),
				"enabled": not _action_buttons[i].disabled})
		ModalCard.present(_modal_layer, _modal_panel, {"title": String(spec["title"]), "subtitle": ScreenWords.w("inn.hearth_activities.the_sunken_flagon"), "body": String(spec["motto"]),
			"facts": facts, "notice": {"title": last_b, "text": last_d} if last_b != "" else {}, "choices": choices},
			func(id: String) -> void: _on_action_btn_pressed(int(id)), func() -> void: close_station(true))
		return
	_apply_modal_layout()


# ==============================================================================
# Save-Safe Lossless $i64 Persistence & Deterministic Digest (ZERO var_to_bytes)
# ==============================================================================

func export_state_dict() -> Dictionary:
	_ensure_simulators()
	var slots_out: Dictionary = {}
	for sid: int in active_slots():
		var sr := _slot_ref(sid).duplicate(true)
		slots_out[str(sid)] = sr

	var raw := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"settlement_id": _settlement_id,
		"state_tag_i64": STATE_TAG_DOMAIN_BIT | _action_seq,
		"peddler_caravan_id": _peddler_caravan_id,
		"action_seq": _action_seq,
		"slots": slots_out,
		"caravan_sim": caravan_sim.export_state_dict(false),
		"festival_sim": festival_sim.export_state_dict(false),
	}
	return RealmRng.encode_json_safe(raw, true) as Dictionary


static func _unwrap_i64(v: Variant) -> Variant:
	if v is Dictionary:
		var dd: Dictionary = v as Dictionary
		if dd.size() == 1 and dd.has(RealmRng.I64_TAG) and dd[RealmRng.I64_TAG] is String:
			var parsed := RealmRng.from_hex64(String(dd[RealmRng.I64_TAG]), true)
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
	var root_v: Variant = _unwrap_i64(state)
	if not (root_v is Dictionary):
		return false
	var root_d: Dictionary = root_v as Dictionary
	if String(root_d.get("format", "")) != SCHEMA_FORMAT or int(root_d.get("schema_version", 0)) != SCHEMA_VERSION:
		return false

	world_seed = int(root_d.get("world_seed", world_seed))
	_settlement_id = int(root_d.get("settlement_id", _settlement_id))
	_peddler_caravan_id = int(root_d.get("peddler_caravan_id", 0))
	_action_seq = int(root_d.get("action_seq", 0))
	_ensure_simulators()

	if root_d.get("caravan_sim") is Dictionary:
		var cres := caravan_sim.import_state_dict(root_d["caravan_sim"] as Dictionary, false)
		if not bool(cres.get("ok", false)):
			return false
	if root_d.get("festival_sim") is Dictionary:
		var fres := festival_sim.import_state_dict(root_d["festival_sim"] as Dictionary, false)
		if not bool(fres.get("ok", false)):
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
			for ik: String in ["person_id", "silver", "road_curios", "curios_sold", "peddler_purchases"]:
				sr[ik] = int(sr.get(ik, 0))
			if sr.get("kit") is Dictionary:
				var kd: Dictionary = sr["kit"] as Dictionary
				for kk: String in ["flint_tinder", "cloak_patch", "torch_oil"]:
					kd[kk] = int(kd.get(kk, 0))
			if sr.get("skald") is Dictionary:
				var sd: Dictionary = sr["skald"] as Dictionary
				for sk_k: String in ["ballads_heard", "harvest_airs_heard", "choruses_led", "morale_bonus", "regulars_mood_bonus"]:
					sd[sk_k] = int(sd.get(sk_k, 0))
				var bids_out: Array = []
				for b_item: Variant in (sd.get("ballad_ids", []) as Array):
					bids_out.append(int(b_item))
				sd["ballad_ids"] = bids_out
			if sr.get("guestbook") is Dictionary:
				var gd: Dictionary = sr["guestbook"] as Dictionary
				for gk: String in ["entry_seq", "stash_inspections", "hearth_rests", "warmth_pct", "stamina_pct"]:
					gd[gk] = int(gd.get(gk, 0))
				var entries_out: Array = []
				for e_item: Variant in (gd.get("entries", []) as Array):
					if e_item is Dictionary:
						var ed := (e_item as Dictionary).duplicate(true)
						ed["entry_id"] = int(ed.get("entry_id", 0))
						ed["entry_seq"] = int(ed.get("entry_seq", 0))
						ed["slot_id"] = int(ed.get("slot_id", sid))
						ed["tick"] = int(ed.get("tick", 0))
						entries_out.append(ed)
				gd["entries"] = entries_out
			if sr.get("action_counts") is Dictionary:
				var ac: Dictionary = sr["action_counts"] as Dictionary
				for ak: Variant in ac.keys():
					ac[String(ak)] = int(ac[ak])
			_slots[sid] = sr
			if _item_ledger != null and _item_ledger.is_slot_active(sid):
				(_item_ledger.slot_state(sid) as Dictionary)["coin"] = int(sr["silver"])

	if _modal_open:
		_refresh_modal()
	return true


func state_digest() -> String:
	_ensure_simulators()
	return RealmRng.hash_variant({
		"tales_gear": export_state_dict(),
		"caravan_hash": caravan_sim.state_hash(),
		"festival_hash": festival_sim.state_hash(),
	})


## 1 -> "first", 2 -> "second", ... 11 -> "11th" (the guest-book's line).
static func _nth(n: int) -> String:
	var w := ["first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth"]
	if n >= 1 and n <= w.size():
		return w[n - 1]
	var suf: String = "th" if (n % 100) in [11, 12, 13] else {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")
	return "%d%s" % [n, suf]
