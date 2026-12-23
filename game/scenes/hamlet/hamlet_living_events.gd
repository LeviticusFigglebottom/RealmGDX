class_name HamletLivingEvents
extends Node3D
## Wave 9A Belorgard Hamlet Seasonal Fairground, Town Crier, Archery Butts & Living Fauna.
##
## Mounts 3 lively, grounded village features cleanly inside Belorgard Hamlet away from all 4
## existing Wave 7 `HamletActivityStations`, houses, roads, central well, and player spawn:
##   1. `village_crier` — Grounded voxel Town Crier in crimson-and-ochre herald's tabard with
##      brass hand-bell pacing a deterministic square circuit around Belorgard's Proclamation Post
##      & Harvest Charity Box (flush on live terrain height with zero floating!). Interactive
##      Hearthfolk `UiSkin` overlay: Hear Today's Proclamation, Ask Regional Prices & Rumours,
##      Donate to the Harvest Charity Box (+Goodwill, live `NoticeFeed` toast & verified SFX).
##   2. `archery_butts` — Grounded straw-boss archery target butt on oak tripod with concentric
##      painted bullseye rings, quiver rack, bow stand & chalk score-slate. Backed live by
##      `ArcheryMilitiaSim` + deterministic `RealmRng` wind/draw resolution! Interactive actions:
##      Enter 3-Arrow Fair Shoot (5 silver entry), Loose Drawn Arrow (Steady Aim vs Quick Snap),
##      and Claim Marksman Ribbon & Purse (tracked per `slot_id: int`).
##   3. Ambient Fairground Polish — Two grounded animated courtyard fauna (`courtyard_goose` &
##      `village_hound`) moving deterministically around the village green + colorful matte cloth
##      overhead fair bunting strung between timber poles (pure lightweight voxel meshes skipped
##      cleanly when `build_visual_meshes=false` in headless mode!).
##
## Guarantees:
##   - Canonical InputMap actions ONLY (`interact`, `pause`, `menu_back`, `ui_cancel`).
##   - Deterministic state & locomotion driven strictly by `RealmRng` (zero engine RNG calls).
##   - Strict per-slot `PlayerSlots` isolation (`register_slot(slot_id, ...)`).
##   - Upright Hearthfolk `UiSkin` overlay (`rotation == 0.0`, zero clipping at 1280x720 & 1920x1080),
##     bidirectional PauseMenu & station modal mutual exclusion, lossless `$i64` persistence
##     (`export_state_dict() -> Dictionary` / `import_state_dict(state: Dictionary) -> bool`),
##     and zero leaked orphan nodes on teardown (`prepare_for_teardown()`).

signal event_modal_toggled(is_open: bool, event_id: String, slot_id: int)
signal event_action_performed(slot_id: int, event_id: String, action_id: String, receipt: Dictionary)

const ModalCard := preload("res://ui/kit/modal_card.gd")
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const PropBakerT := preload("res://world/prop_baker.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const _KeyCapKit = preload("res://ui/kit/ui_keycap.gd")
const ArcherySimT := preload("res://combat/archery/archery_militia_sim.gd")

const SCHEMA_FORMAT := "realm_hamlet_living_events/1"
const SCHEMA_VERSION := 1
const SOUNDS_CATALOG_PATH := "res://audio/sounds.json"
const INTERACT_RADIUS_M := 4.4
const MAX_SLOT_ID := 254
const MAX_AUDIO_RECEIPTS := 96

const ARCHERY_ENTRY_SILVER := 5
const ARCHERY_ARROWS_PER_ROUND := 3
const CHARITY_DONATION_SILVER := 5
const CHARITY_GOODWILL_GAIN := 15

## Strictly positive 64-bit domain tags (> 2^53 - 1) exercising lossless `$i64` JSON persistence.
const EVENT_SESSION_TAG := 0x6C00000000000000
const RIBBON_ID_TAG     := 0x6D00000000000000
const PROCLAMATION_TAG  := 0x6E00000000000000

const EVENT_ORDER: Array[String] = [
	"village_crier",
	"archery_butts",
]

const EVENT_DEFS := {
	"village_crier": {
		"title": (RealmTravelSignpost.HAMLET_PLACE_NAME + "hamlet.living_events.s_crier"),
		"short_label": "hamlet.living_events.town_crier",
		"prompt_verb": "hamlet.living_events.hear_proclamation_fair_news",
		"subtitle": "hamlet.living_events.a_bell_a_box_for_the_poor_and",
		"actions": [
			{"id": "hear_proclamation", "label": "hamlet.living_events.hear_the_proclamation", "hint": "hamlet.living_events.he_has_been_practising"},
			{"id": "ask_prices_rumours", "label": "hamlet.living_events.ask_for_news_of_the_roads", "hint": "hamlet.living_events.prices_wagons_weather"},
			{"id": "donate_charity", "label": "hamlet.living_events.put_in_the_poor_box", "hint": "hamlet.living_events.the_village_sees_who_gives"},
		],
	},
	"archery_butts": {
		"title": (RealmTravelSignpost.HAMLET_PLACE_NAME + "hamlet.living_events.butts"),
		"short_label": "hamlet.living_events.archery_butts",
		"prompt_verb": "hamlet.living_events.shoot_at_the_fair_butts",
		"subtitle": "hamlet.living_events.three_arrows_one_straw_target",
		"actions": [
			{"id": "enter_fair_shoot", "label": "hamlet.living_events.enter_the_shoot", "hint": "hamlet.living_events.three_arrows_and_mind_the_wind"},
			{"id": "loose_steady_arrow", "label": "hamlet.living_events.loose_taking_your_time", "hint": "hamlet.living_events.close_grouping"},
			{"id": "loose_snap_arrow", "label": "hamlet.living_events.loose_on_the_instant", "hint": "hamlet.living_events.riskier_and_the_crowd_likes_it"},
			{"id": "claim_ribbon_purse", "label": "hamlet.living_events.claim_your_ribbon", "hint": "hamlet.living_events.and_the_purse_that_goes_with_it"},
		],
	},
}

const WIND_PROFILES: Array[Dictionary] = [
	{"label": "hamlet.living_events.calm_upland_air", "dkts": 0},
	{"label": "hamlet.living_events.gentle_east_breeze", "dkts": 6},
	{"label": "hamlet.living_events.shifting_ridge_draft", "dkts": -10},
	{"label": "hamlet.living_events.brisk_pine_crosswind", "dkts": 14},
	{"label": "hamlet.living_events.crisp_valley_gust", "dkts": -15},
]

const GOODWILL_TIERS: Array[Dictionary] = [
	{"min_pts": 90, "title": ("hamlet.living_events.patron_of" + RealmTravelSignpost.HAMLET_PLACE_NAME)},
	{"min_pts": 45, "title": "hamlet.living_events.hearthfolk_benefactor"},
	{"min_pts": 15, "title": "hamlet.living_events.friend_of_the_green"},
	{"min_pts": 0,  "title": "hamlet.living_events.passing_wayfarer"},
]

var hamlet_seed: int = 1
var settlement_name: String = RealmTravelSignpost.HAMLET_PLACE_NAME
var settlement_serial: int = 4
var settlement_id: int = 0
var ignite_year: int = -1
var resident_count: int = 0
var building_count: int = 0
var local_slot: int = 0
var text_scale: float = 1.0
var manage_mouse_mode: bool = true

var archery_sim: ArcheryMilitiaSim = null

var _demo: Node = null
var _world: HamletWorld = null
var _hamlet: Dictionary = {}
var _site_data: Dictionary = {}
var _sound_bank: SoundBank = null
var _caption_strip: CaptionStrip = null
var _world_hud: WorldHudOrchestrator = null
var _pause_menu: Node = null
var _notice_feed: NoticeFeed = null

var _catalog: Dictionary = {}
var _catalog_count: int = 0

var _archery_shire_id: int = 0
var _events: Array[Dictionary] = []
var _events_by_id: Dictionary = {}
var _bunting_poles: Array[Vector3] = []
var _visual_nodes: Array[Node3D] = []
var _slot_states: Dictionary = {}            # slot_id (int) -> Dictionary
var _event_seq: int = 0
var _next_session_seq: int = 1
var _next_ribbon_seq: int = 1
var _next_proclamation_seq: int = 1

# Deterministic locomotion state (stored in integer milliseconds for exact save/load fidelity!)
var _sim_time_ms: int = 0
var _crier_home_pos: Vector3 = Vector3.ZERO
var _crier_circuit: Array[Vector2] = []
var _crier_world_pos: Vector3 = Vector3.ZERO
var _crier_yaw: float = 0.0
var _crier_bell_phase: float = 0.0
var _crier_pausing: bool = false

var _goose_loop: Array[Vector2] = []
var _goose_world_pos: Vector3 = Vector3.ZERO
var _goose_yaw: float = 0.0

var _hound_loop: Array[Vector2] = []
var _hound_world_pos: Vector3 = Vector3.ZERO
var _hound_yaw: float = 0.0

# Live animated visual sub-nodes (null when build_visual_meshes=false)
var _crier_actor_node: Node3D = null
var _crier_left_leg: Node3D = null
var _crier_right_leg: Node3D = null
var _crier_bell_arm: Node3D = null
var _goose_actor_node: Node3D = null
var _goose_left_foot: Node3D = null
var _goose_right_foot: Node3D = null
var _hound_actor_node: Node3D = null
var _hound_legs: Array[Node3D] = []
var _hound_tail: Node3D = null
var _target_arrow_nodes: Array[Node3D] = []

# Upright Hearthfolk UiSkin Modal & Proximity Prompt UI
var _modal_layer: CanvasLayer = null
var _modal_root: Control = null
var _modal_panel: PanelContainer = null
var _modal_eyebrow: Label = null
var _modal_title: Label = null
var _modal_subtitle: Label = null
var _modal_event_chips: Dictionary = {}      # event_id -> Button
var _modal_telemetry_title: Label = null
var _modal_telemetry_body: Label = null
var _modal_slate_label: Label = null
var _modal_feedback_panel: PanelContainer = null
var _modal_feedback_label: Label = null
var _modal_action_buttons: Array[Button] = []
var _modal_action_ids: Array[String] = []
var _modal_footer_label: Label = null
var _modal_close_btn: Button = null

var _prompt_layer: CanvasLayer = null
var _prompt_panel: PanelContainer = null
var _prompt_label: Label = null

var _modal_open: bool = false
var _active_event_id: String = ""
var _active_slot_id: int = 0
var _nearest_event_id: String = ""
var _nearest_distance_m: float = INF
var _pause_cb: Callable = Callable()
var _vp_resize_cb: Callable = Callable()
var _torn_down: bool = false


func _ready() -> void:
	name = "HamletLivingEvents"
	_read_sounds_catalog()


func _exit_tree() -> void:
	prepare_for_teardown()


# ==============================================================================
# Lifecycle, Hamlet Setup & Clean Zero-Orphan Teardown
# ==============================================================================

func setup_for_hamlet(
	demo: Node,
	world: HamletWorld,
	hamlet: Dictionary,
	site: Dictionary,
	build_visuals: bool = true
) -> Array[Dictionary]:
	prepare_for_teardown()
	_torn_down = false

	_demo = demo
	_world = world
	_hamlet = hamlet
	_site_data = site
	_read_sounds_catalog()

	if demo != null:
		hamlet_seed = int(demo.get("hamlet_seed")) if demo.get("hamlet_seed") != null else 1
		# The name the player reads (the hamlet's own name; RealmTravelSignpost.HAMLET_PLACE_NAME), not the Chronicle key.
		var shown: Variant = demo.get("place_name") if demo.get("place_name") != null else demo.get("settlement_name")
		settlement_name = String(shown) if shown != null else RealmTravelSignpost.HAMLET_PLACE_NAME
		settlement_serial = int(demo.get("hamlet_settlement")) if demo.get("hamlet_settlement") != null else 4
		ignite_year = int(demo.get("ignite_year")) if demo.get("ignite_year") != null else -1
		local_slot = int(demo.get("local_slot")) if demo.get("local_slot") != null else 0
		var npcs_v: Variant = demo.get("npc_actors")
		resident_count = (npcs_v as Array).size() if npcs_v is Array else 0
		_sound_bank = demo.get("sound_bank") as SoundBank
		_caption_strip = demo.get("caption_strip") as CaptionStrip
		_world_hud = demo.get("world_hud") as WorldHudOrchestrator
		_pause_menu = demo.get("pause_menu") as Node
		_notice_feed = demo.get("notice_feed") as NoticeFeed
		manage_mouse_mode = DisplayServer.get_name() != "headless" and not (demo.has_method(&"is_automated_mode") and bool(demo.call(&"is_automated_mode")))
	else:
		settlement_name = String(site.get("name", ScreenWords.w("hamlet.activity_stations.belorgard")))
		settlement_serial = int(site.get("settlement_serial", 4))
		manage_mouse_mode = DisplayServer.get_name() != "headless"

	settlement_id = int(site.get("id", (3 << 56) | settlement_serial))
	building_count = (hamlet.get("placed", []) as Array).size()

	# Initialize live deterministic ArcheryMilitiaSim (headless mute preserved!)
	var was_muted := AudioServer.is_bus_mute(0)
	archery_sim = ArcherySimT.new(hamlet_seed * 100003 + 9011, _current_tick())
	_archery_shire_id = archery_sim.shire_id_for_role("shire_butts")
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)

	register_slot(local_slot, {"display_name": ScreenWords.w("hamlet.activity_stations.wayfarer")})

	# Place grounded fairground events, fauna loops & overhead bunting cleanly clear of Wave 7 stations
	build_events(world, hamlet, build_visuals)

	# Build upright Hearthfolk UiSkin overlay & proximity prompt
	_build_ui()
	_connect_pause_menu(_pause_menu)

	var vp := get_viewport()
	if vp != null:
		_vp_resize_cb = Callable(self, &"_apply_modal_theme")
		if not vp.size_changed.is_connected(_vp_resize_cb):
			vp.size_changed.connect(_vp_resize_cb)

	return list_events()


func prepare_for_teardown() -> void:
	teardown()


func teardown() -> void:
	if _torn_down and _visual_nodes.is_empty() and _modal_layer == null and _prompt_layer == null:
		return
	_torn_down = true
	_modal_open = false
	_active_event_id = ""
	_nearest_event_id = ""
	_nearest_distance_m = INF

	var vp := get_viewport()
	if vp != null and _vp_resize_cb.is_valid() and vp.size_changed.is_connected(_vp_resize_cb):
		vp.size_changed.disconnect(_vp_resize_cb)
	_vp_resize_cb = Callable()

	if _pause_menu != null and is_instance_valid(_pause_menu) and _pause_cb.is_valid():
		if _pause_menu.has_signal(&"visibility_changed") and _pause_menu.is_connected(&"visibility_changed", _pause_cb):
			_pause_menu.disconnect(&"visibility_changed", _pause_cb)
	_pause_cb = Callable()

	if _world_hud != null and is_instance_valid(_world_hud) and _prompt_panel != null and is_instance_valid(_prompt_panel):
		_world_hud.unregister_hud_prompt(_prompt_panel)

	archery_sim = null

	for n: Node3D in _visual_nodes:
		if is_instance_valid(n):
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
	_visual_nodes.clear()
	_clear_actor_refs()

	if _modal_layer != null and is_instance_valid(_modal_layer):
		if _modal_layer.get_parent() != null:
			_modal_layer.get_parent().remove_child(_modal_layer)
		_modal_layer.free()
	_modal_layer = null
	_modal_root = null
	_modal_panel = null
	_modal_eyebrow = null
	_modal_title = null
	_modal_subtitle = null
	_modal_event_chips.clear()
	_modal_telemetry_title = null
	_modal_telemetry_body = null
	_modal_slate_label = null
	_modal_feedback_panel = null
	_modal_feedback_label = null
	_modal_action_buttons.clear()
	_modal_action_ids.clear()
	_modal_footer_label = null
	_modal_close_btn = null

	if _prompt_layer != null and is_instance_valid(_prompt_layer):
		if _prompt_layer.get_parent() != null:
			_prompt_layer.get_parent().remove_child(_prompt_layer)
		_prompt_layer.free()
	_prompt_layer = null
	_prompt_panel = null
	_prompt_label = null

	for ch in get_children():
		remove_child(ch)
		ch.free()

	_events.clear()
	_events_by_id.clear()
	_bunting_poles.clear()
	_crier_circuit.clear()
	_goose_loop.clear()
	_hound_loop.clear()
	_slot_states.clear()
	_demo = null
	_world = null
	_sound_bank = null
	_caption_strip = null
	_world_hud = null
	_pause_menu = null
	_notice_feed = null


func _clear_actor_refs() -> void:
	_crier_actor_node = null
	_crier_left_leg = null
	_crier_right_leg = null
	_crier_bell_arm = null
	_goose_actor_node = null
	_goose_left_foot = null
	_goose_right_foot = null
	_hound_actor_node = null
	_hound_legs.clear()
	_hound_tail = null
	_target_arrow_nodes.clear()


func _connect_pause_menu(pm: Node) -> void:
	if pm == null or not is_instance_valid(pm):
		return
	if pm.has_signal(&"visibility_changed"):
		_pause_cb = Callable(self, &"_on_pause_menu_visibility_changed")
		if not pm.is_connected(&"visibility_changed", _pause_cb):
			pm.connect(&"visibility_changed", _pause_cb)


func _on_pause_menu_visibility_changed() -> void:
	if _pause_menu == null or not is_instance_valid(_pause_menu):
		return
	if bool(_pause_menu.get("visible")):
		if _modal_open:
			close_modal(false)
		set_prompt_suppressed(true)


# ==============================================================================
# 146-SFX Audio Catalog & Verified SoundBank Dispatch (Headless Mute Safe)
# ==============================================================================

func _read_sounds_catalog() -> void:
	if not _catalog.is_empty():
		return
	_catalog_count = 0
	if not FileAccess.file_exists(SOUNDS_CATALOG_PATH):
		return
	var raw := FileAccess.get_file_as_string(SOUNDS_CATALOG_PATH)
	if raw.is_empty():
		return
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return
	var arr: Variant = (parsed as Dictionary).get("sounds", [])
	if not (arr is Array):
		return
	for item_v: Variant in (arr as Array):
		if not (item_v is Dictionary):
			continue
		var item: Dictionary = item_v
		var cname := String(item.get("name", "")).strip_edges().to_lower()
		if cname != "":
			_catalog[cname] = {
				"kind": String(item.get("kind", "sfx")),
				"category": String(item.get("category", "dungeon")),
			}
	_catalog_count = _catalog.size()


func catalog_count() -> int:
	return _catalog_count


func has_catalog_cue(cue_id: String) -> bool:
	return _catalog.has(cue_id.strip_edges().to_lower())


func _dispatch_verified_audio(
	slot_id: int,
	cue_id: String,
	event_id: String,
	caption_text: String = "",
	is_ui: bool = false
) -> Dictionary:
	var norm := cue_id.strip_edges().to_lower()
	var verified := has_catalog_cue(norm)
	var was_muted := AudioServer.is_bus_mute(0)
	var played_live := false
	var source_tag := "catalog"
	var resolved_name := norm
	var wpos := get_event_world_pos(event_id)

	if _sound_bank != null and is_instance_valid(_sound_bank):
		var receipt: Dictionary
		if is_ui:
			receipt = _sound_bank.play_ui(StringName(norm), hamlet_seed, slot_id, SoundBank.BUS_SFX, 0.0, 1.0, caption_text)
		else:
			receipt = _sound_bank.play_3d(StringName(norm), wpos, SoundBank.BUS_SFX, hamlet_seed, slot_id, 1.0, 0.0, 26.0, caption_text)
		played_live = bool(receipt.get("ok", false))
		source_tag = String(receipt.get("source", "disk"))
		resolved_name = String(receipt.get("resolved_name", norm))

	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)

	_event_seq += 1
	var audio_rec := {
		"seq": _event_seq,
		"slot_id": slot_id,
		"event_id": event_id,
		"cue_id": norm,
		"resolved_name": resolved_name,
		"verified_in_catalog": verified,
		"played_live": played_live,
		"source": source_tag,
	}
	if _slot_states.has(slot_id):
		var st: Dictionary = _slot_states[slot_id]
		st["last_cue_id"] = norm
		var log_arr: Array = st["audio_receipts"]
		log_arr.append(audio_rec)
		if log_arr.size() > MAX_AUDIO_RECEIPTS:
			log_arr.pop_front()
	return audio_rec


# ==============================================================================
# Multi-Slot PlayerSlots Registration & Strict Per-Slot Isolation
# ==============================================================================

func sync_player_slots(player_slots: PlayerSlots, defaults: Dictionary = {}) -> Array[int]:
	var synced: Array[int] = []
	if player_slots == null:
		return synced
	for row_v: Variant in player_slots.players():
		if not (row_v is Dictionary):
			continue
		var row: Dictionary = row_v
		var sid := clampi(int(row.get("slot", 0)), 0, MAX_SLOT_ID)
		var cfg := defaults.duplicate(true)
		cfg["person_id"] = int(row.get("person", 1000 + sid))
		if not _slot_states.has(sid):
			register_slot(sid, cfg)
		else:
			(_slot_states[sid] as Dictionary)["person_id"] = int(cfg["person_id"])
		synced.append(sid)
	return synced


func register_slot(slot_id: int, config: Dictionary = {}) -> Dictionary:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	if _slot_states.has(sid):
		return (_slot_states[sid] as Dictionary).duplicate(true)

	var sess_id := EVENT_SESSION_TAG | _next_session_seq
	_next_session_seq += 1
	var dname := String(config.get("display_name", ScreenWords.w("hamlet.activity_stations.wayfarer_2", {"sid": sid})))
	var pid := int(config.get("person_id", 2000 + sid))

	# Register slot inside live ArcheryMilitiaSim & issue a fairground selfbow + broadhead sheaf
	if archery_sim == null:
		archery_sim = ArcherySimT.new(hamlet_seed * 100003 + 9011, _current_tick())
		_archery_shire_id = archery_sim.shire_id_for_role("shire_butts")
	if not archery_sim.is_slot_active(sid):
		archery_sim.register_slot(sid, dname, "hearthfolk", 3000, pid)
		archery_sim.submit_command(sid, &"archery_craft_bow_and_sheaf", {
			"shire_id": _archery_shire_id,
			"weapon_kind": "hunting_selfbow",
			"arrow_kind": "broadhead",
			"string_kind": "beeswaxed_silk",
		})

	var slot_state := {
		"slot_id": sid,
		"session_id_i64": sess_id,
		"person_id": pid,
		"display_name": dname,
		"silver_coins": int(config.get("silver_coins", 100)),
		# Town Crier & Harvest Charity Box state
		"proclamations_heard": 0,
		"last_proclamation_id_i64": 0,
		"last_proclamation_text": "",
		"rumours_asked": 0,
		"last_rumour_text": "",
		"charity_donations_count": 0,
		"charity_donated_silver": 0,
		"goodwill_points": 0,
		"goodwill_tier": ScreenWords.w("hamlet.living_events.passing_wayfarer"),
		# Belorgard Archery Butts & Fairground Shoot state
		"archery_round_seq": 0,
		"archery_round_active": false,
		"archery_round_complete": false,
		"archery_reward_claimed": false,
		"archery_arrows_remaining": 0,
		"archery_round_score": 0,
		"archery_round_hits": 0,
		"archery_round_bullseyes": 0,
		"archery_wind_dkts": 0,
		"archery_wind_label": ScreenWords.w("hamlet.living_events.calm_upland_air"),
		"archery_round_shots": [],
		"archery_arrows_shot_total": 0,
		"archery_arrows_hit_total": 0,
		"archery_bullseyes_total": 0,
		"archery_high_score": 0,
		"archery_silver_won_total": 0,
		"archery_rounds_completed": 0,
		"archery_ribbons_won": [],
		"archery_last_shot_summary": ScreenWords.w("hamlet.living_events.pay_to_shoot_three_arrows_at", {"money": VoiceWords.money(ARCHERY_ENTRY_SILVER), "hamlet_place_name": RealmTravelSignpost.HAMLET_PLACE_NAME}),
		# General telemetry
		"actions_taken": 0,
		"last_event_id": "",
		"last_action_id": "",
		"last_action_summary": (RealmTravelSignpost.HAMLET_PLACE_NAME + ScreenWords.w("hamlet.living_events.fairground_rings_with_bell")),
		"last_cue_id": "",
		"audio_receipts": [],
	}
	_slot_states[sid] = slot_state
	return slot_state.duplicate(true)


func active_slots() -> Array[int]:
	var ids: Array[int] = []
	for k: Variant in _slot_states.keys():
		ids.append(int(k))
	ids.sort()
	return ids


func get_slot_state(slot_id: int) -> Dictionary:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	if not _slot_states.has(sid):
		return {}
	var out := (_slot_states[sid] as Dictionary).duplicate(true)
	if archery_sim != null and archery_sim.is_slot_active(sid):
		out["archery_militia"] = archery_sim.get_slot_state(sid)
	return out


func get_archery_shire_state() -> Dictionary:
	if archery_sim == null:
		return {}
	return archery_sim.get_shire(_archery_shire_id)


func _ensure_slot(slot_id: int) -> Dictionary:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	if not _slot_states.has(sid):
		register_slot(sid)
	return _slot_states[sid] as Dictionary


# ==============================================================================
# Grounded Fairground Placement, Deterministic Locomotion & Voxel Builders
# ==============================================================================

func build_events(world: HamletWorld, hamlet: Dictionary, build_visuals: bool = true) -> Array[Dictionary]:
	for n: Node3D in _visual_nodes:
		if is_instance_valid(n):
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
	_visual_nodes.clear()
	_clear_actor_refs()
	_events.clear()
	_events_by_id.clear()
	_bunting_poles.clear()
	_crier_circuit.clear()
	_goose_loop.clear()
	_hound_loop.clear()

	if world == null or hamlet.is_empty():
		return []

	var anchors: Dictionary = hamlet.get("anchors", {}) as Dictionary
	var gc: Vector3i = anchors.get("green_centre", Vector3i(world.nx / 2, 53, world.nz / 2)) as Vector3i
	var sp: Vector3i = anchors.get("spawn_road", Vector3i(gc.x, gc.y, gc.z + 64)) as Vector3i
	var spawn_v2 := Vector2(float(sp.x), float(sp.z))
	var gc_v2 := Vector2(float(gc.x), float(gc.z))
	var gc_w := world.world_pos(Vector3(float(gc.x) + 0.5, float(gc.y), float(gc.z) + 0.5))
	var spawn_w := world.world_pos(Vector3(float(sp.x) + 0.5, float(sp.y), float(sp.z) + 0.5))

	# Collect Wave 7 station footprints so we never overlap or crowd them!
	var station_vox: Array[Vector2i] = []
	var station_world: Array[Vector3] = []
	if _demo != null and _demo.get("hamlet_stations") != null:
		var hs: Variant = _demo.get("hamlet_stations")
		if hs != null and hs.has_method(&"list_stations"):
			for srec: Dictionary in hs.call(&"list_stations"):
				var sw: Vector3 = srec.get("world_pos", Vector3.ZERO) as Vector3
				station_world.append(sw)
				var sv: Vector3i = srec.get("voxel", Vector3i.ZERO) as Vector3i
				station_vox.append(Vector2i(sv.x, sv.z))

	# Collect house footprints, stamped green props & road segments
	var house_rects: Array[Rect2i] = []
	for rec: Dictionary in hamlet.get("placed", []):
		if String(rec.get("type", "")) == "well":
			continue
		var info: Dictionary = rec.get("info", {}) as Dictionary
		var fp: Variant = info.get("ground_footprint", info.get("footprint", rec.get("lot", Rect2i())))
		if fp is Rect2i and (fp as Rect2i).size != Vector2i.ZERO:
			house_rects.append(fp as Rect2i)
		elif rec.get("lot", null) is Rect2i:
			house_rects.append(rec["lot"] as Rect2i)

	var prop_rects: Array[Rect2i] = []
	for sr_v: Variant in anchors.get("stall_rects", []):
		if sr_v is Rect2i:
			prop_rects.append((sr_v as Rect2i).grow(10))
	for key_p: String in ["signs", "benches", "green_lanterns", "stalls"]:
		for pt_v: Variant in anchors.get(key_p, []):
			if pt_v is Vector3i:
				var p3 := pt_v as Vector3i
				prop_rects.append(Rect2i(p3.x - 14, p3.z - 14, 28, 28))

	var road_segs: Array = hamlet.get("road_segs", []) as Array
	var reserved_vox: Array[Vector2i] = station_vox.duplicate()

	# 1. Place Belorgard Archery Butts on the sunny East open village green edge
	var butts_vox := _find_clear_fair_spot(
		world, gc, spawn_v2, deg_to_rad(-8.0),
		house_rects, prop_rects, road_segs, reserved_vox, 42.0, 12
	)
	reserved_vox.append(butts_vox)

	# 2. Place Belorgard Town Crier home anchor + square pacing circuit on the South-East fairground green
	var crier_vox := _find_clear_fair_spot(
		world, gc, spawn_v2, deg_to_rad(30.0),
		house_rects, prop_rects, road_segs, reserved_vox, 44.0, 14
	)
	reserved_vox.append(crier_vox)

	var placed_map := {
		"village_crier": crier_vox,
		"archery_butts": butts_vox,
	}

	for eid: String in EVENT_ORDER:
		var def: Dictionary = ScreenWords.said(EVENT_DEFS[eid])
		var picked: Vector2i = placed_map[eid]
		var gy := world.gh(picked.x, picked.y)
		var vox_pt := Vector3i(picked.x, gy + 1, picked.y)
		var wpos := world.world_pos(Vector3(float(vox_pt.x) + 0.5, float(vox_pt.y), float(vox_pt.z) + 0.5))
		var terr_y := world.ground_y(wpos)
		if is_finite(terr_y):
			wpos.y = terr_y
		var yaw := atan2(gc_w.x - wpos.x, gc_w.z - wpos.z)
		var dist_spawn_m := Vector2(wpos.x - spawn_w.x, wpos.z - spawn_w.z).length()
		var min_house_vox := 9999.0
		for hr: Rect2i in house_rects:
			min_house_vox = minf(min_house_vox, _rect_distance(float(picked.x), float(picked.y), hr))
		var min_house_m := min_house_vox * HamletWorld.S
		var min_station_m := 999.0
		for sw: Vector3 in station_world:
			min_station_m = minf(min_station_m, Vector2(wpos.x - sw.x, wpos.z - sw.z).length())

		var rec := {
			"id": eid,
			"title": String(def["title"]),
			"short_label": String(def["short_label"]),
			"prompt_verb": String(def["prompt_verb"]),
			"subtitle": String(def["subtitle"]),
			"voxel": vox_pt,
			"world_pos": wpos,
			"terrain_y": terr_y,
			"yaw": yaw,
			"grounded": wpos.is_finite() and is_finite(terr_y) and absf(wpos.y - terr_y) <= 0.02,
			"dist_to_spawn_m": dist_spawn_m,
			"dist_to_green_m": Vector2(float(picked.x) - gc_v2.x, float(picked.y) - gc_v2.y).length() * HamletWorld.S,
			"min_house_clearance_m": min_house_m,
			"min_station_clearance_m": min_station_m,
			"clear_of_spawn": dist_spawn_m >= 1.5,
			"clear_of_houses": min_house_m >= 0.5,
			"clear_of_stations": min_station_m >= 2.0,
		}
		_events.append(rec)
		_events_by_id[eid] = rec

	# Build deterministic Town Crier square pacing circuit centered around crier home (flush on terrain!)
	_crier_home_pos = (_events_by_id["village_crier"] as Dictionary)["world_pos"] as Vector3
	_crier_circuit = _build_safe_square_loop(world, _crier_home_pos, 0.92, house_rects, station_world)

	# Build two deterministic courtyard fauna patrol loops right on the sunny fairground lawn!
	var butts_w: Vector3 = (_events_by_id["archery_butts"] as Dictionary)["world_pos"] as Vector3
	var goose_seed_vox := _find_clear_fair_spot(
		world, gc, spawn_v2, deg_to_rad(10.0),
		house_rects, prop_rects, road_segs, reserved_vox, 18.0, 5
	)
	reserved_vox.append(goose_seed_vox)
	var goose_center := _vox_to_grounded_world(world, goose_seed_vox)
	_goose_loop = _build_safe_square_loop(world, goose_center, 0.65, house_rects, station_world)

	var hound_seed_vox := _find_clear_fair_spot(
		world, gc, spawn_v2, deg_to_rad(46.0),
		house_rects, prop_rects, road_segs, reserved_vox, 18.0, 5
	)
	reserved_vox.append(hound_seed_vox)
	var hound_center := _vox_to_grounded_world(world, hound_seed_vox)
	_hound_loop = _build_safe_square_loop(world, hound_center, 0.85, house_rects, station_world)

	# Place 3 grounded fairground bunting poles framing the Archery Butts, fauna lawn & Town Crier
	var pole_angles_deg: Array[float] = [14.0, -24.0, 52.0]
	for p_ang: float in pole_angles_deg:
		var pv := _find_clear_fair_spot(
			world, gc, spawn_v2, deg_to_rad(p_ang),
			house_rects, prop_rects, road_segs, reserved_vox, 18.0, 5
		)
		reserved_vox.append(pv)
		_bunting_poles.append(_vox_to_grounded_world(world, pv))

	# Snap deterministic actor transforms at current _sim_time_ms
	_update_locomotion_from_time()

	if build_visuals:
		var butts_vis := _build_archery_butts_visual(_events_by_id["archery_butts"] as Dictionary)
		add_child(butts_vis)
		_visual_nodes.append(butts_vis)

		var crier_post_vis := _build_crier_post_visual(_events_by_id["village_crier"] as Dictionary)
		add_child(crier_post_vis)
		_visual_nodes.append(crier_post_vis)

		_crier_actor_node = _build_crier_actor_visual()
		add_child(_crier_actor_node)
		_visual_nodes.append(_crier_actor_node)

		_goose_actor_node = _build_goose_visual()
		add_child(_goose_actor_node)
		_visual_nodes.append(_goose_actor_node)

		_hound_actor_node = _build_hound_visual()
		add_child(_hound_actor_node)
		_visual_nodes.append(_hound_actor_node)

		var bunting_vis := _build_festival_bunting_visual(butts_w, _crier_home_pos)
		add_child(bunting_vis)
		_visual_nodes.append(bunting_vis)

		# WS9: each prop's boxes draw as one mesh per moving part (docs/slice/ws9/README.md). The parts this script
		# turns, hides or recolours (legs, arms, tail, the arrows of a round) keep their own pivots and meshes.
		for vis: Node3D in [butts_vis, crier_post_vis, _crier_actor_node, _goose_actor_node, _hound_actor_node, bunting_vis]:
			PropBakerT.bake_owned(vis, self, true, true)   # WS9b: + per held material
		_sync_visual_actor_transforms()
		_sync_target_arrows_visual(local_slot)

	return list_events()


static func _vox_to_grounded_world(world: HamletWorld, v2: Vector2i) -> Vector3:
	var gy := world.gh(v2.x, v2.y)
	var wp := world.world_pos(Vector3(float(v2.x) + 0.5, float(gy + 1), float(v2.y) + 0.5))
	var ty := world.ground_y(wp)
	if is_finite(ty):
		wp.y = ty
	return wp


func _find_clear_fair_spot(
	world: HamletWorld,
	gc: Vector3i,
	spawn_v2: Vector2,
	pref_angle_rad: float,
	house_rects: Array[Rect2i],
	prop_rects: Array[Rect2i],
	road_segs: Array,
	reserved_vox: Array[Vector2i],
	min_peer_vox: float = 40.0,
	box_half: int = 12
) -> Vector2i:
	var radii: Array[float] = [64.0, 76.0, 88.0, 54.0, 102.0, 118.0, 134.0]
	var angle_offsets_deg: Array[float] = [
		0.0, 10.0, -10.0, 20.0, -20.0, 32.0, -32.0, 45.0, -45.0,
		60.0, -60.0, 80.0, -80.0, 105.0, -105.0, 135.0, -135.0, 165.0, 180.0,
	]

	for strict_pass: int in [0, 1]:
		var road_pad := 10.0 if strict_pass == 0 else 2.0
		var use_props := strict_pass == 0
		for rad: float in radii:
			for off_deg: float in angle_offsets_deg:
				var ang := pref_angle_rad + deg_to_rad(off_deg)
				var cx := gc.x + roundi(cos(ang) * rad)
				var cz := gc.z + roundi(sin(ang) * rad)
				if cx < 24 or cz < 24 or cx >= world.nx - 24 or cz >= world.nz - 24:
					continue
				var p2 := Vector2(float(cx), float(cz))
				# 1. Clear of central well plaza & player spawn point
				if p2.distance_to(Vector2(float(gc.x), float(gc.z))) < 38.0:
					continue
				if p2.distance_to(spawn_v2) < 32.0:
					continue
				# 2. Generous separation from all Wave 7 stations & peer fairground features
				var too_close := false
				for ex: Vector2i in reserved_vox:
					if p2.distance_to(Vector2(float(ex.x), float(ex.y))) < min_peer_vox:
						too_close = true
						break
				if too_close:
					continue
				# 3. Zero overlap with buildings / cottages
				var spot_box := Rect2i(cx - box_half, cz - box_half, box_half * 2, box_half * 2)
				var hits_house := false
				for hr: Rect2i in house_rects:
					if hr.grow(10).intersects(spot_box):
						hits_house = true
						break
				if hits_house:
					continue
				# 4. Clear of existing stamped village props
				if use_props:
					var hits_prop := false
					for pr: Rect2i in prop_rects:
						if pr.intersects(spot_box):
							hits_prop = true
							break
					if hits_prop:
						continue
				# 5. Clear of main road centerlines
				var hits_road := false
				for seg_v: Variant in road_segs:
					if seg_v is Dictionary:
						var seg: Dictionary = seg_v
						var a: Vector2 = seg.get("a", Vector2.ZERO) as Vector2
						var b: Vector2 = seg.get("b", Vector2.ZERO) as Vector2
						var hw := float(seg.get("hw", 10.0))
						if _dist_point_seg(p2, a, b) < hw + road_pad:
							hits_road = true
							break
				if hits_road:
					continue
				# 6. Flat terrain & clear headroom above ground
				if not _terrain_patch_clear(world, cx, cz):
					continue
				return Vector2i(cx, cz)

	var fx := clampi(gc.x + roundi(cos(pref_angle_rad) * 78.0), 24, world.nx - 24)
	var fz := clampi(gc.z + roundi(sin(pref_angle_rad) * 78.0), 24, world.nz - 24)
	return Vector2i(fx, fz)


func _build_safe_square_loop(
	world: HamletWorld,
	center_w: Vector3,
	half_m: float,
	house_rects: Array[Rect2i],
	station_world: Array[Vector3]
) -> Array[Vector2]:
	var offsets := [
		Vector2(half_m, half_m),
		Vector2(-half_m, half_m),
		Vector2(-half_m, -half_m),
		Vector2(half_m, -half_m),
	]
	var out: Array[Vector2] = []
	for off_v: Vector2 in offsets:
		var cand := Vector2(center_w.x + off_v.x, center_w.z + off_v.y)
		var vf := world.vox(Vector3(cand.x, center_w.y, cand.y))
		var vx := clampi(floori(vf.x), 10, world.nx - 11)
		var vz := clampi(floori(vf.z), 10, world.nz - 11)
		var blocked := false
		for hr: Rect2i in house_rects:
			if hr.grow(4).has_point(Vector2i(vx, vz)):
				blocked = true
				break
		if not blocked:
			for sw: Vector3 in station_world:
				if cand.distance_to(Vector2(sw.x, sw.z)) < 1.35:
					blocked = true
					break
		if blocked:
			cand = Vector2(center_w.x + off_v.x * 0.45, center_w.z + off_v.y * 0.45)
		out.append(cand)
	return out


static func _terrain_patch_clear(world: HamletWorld, cx: int, cz: int) -> bool:
	var g0 := world.gh(cx, cz)
	for dz in range(-6, 7, 2):
		for dx in range(-6, 7, 2):
			var x := cx + dx
			var z := cz + dz
			if x < 8 or z < 8 or x >= world.nx - 8 or z >= world.nz - 8:
				return false
			var g := world.gh(x, z)
			if absi(g - g0) > 3:
				return false
			for dy in range(2, 26, 3):
				if world.solid_v(x, g + dy, z):
					return false
	return true


static func _dist_point_seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 1e-6:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func _rect_distance(x: float, z: float, r: Rect2i) -> float:
	var dx := maxf(maxf(float(r.position.x) - x, 0.0), x - float(r.end.x - 1))
	var dz := maxf(maxf(float(r.position.y) - z, 0.0), z - float(r.end.y - 1))
	return sqrt(dx * dx + dz * dz)


# ==============================================================================
# Deterministic Tick & Terrain-Flush Locomotion (Town Crier + Courtyard Fauna)
# ==============================================================================

func tick_events(dt: float) -> void:
	if _world == null or not is_instance_valid(_world):
		return
	var step_ms := clampi(int(round(clampf(dt, 0.0, 0.5) * 1000.0)), 0, 500)
	if step_ms <= 0:
		return
	_sim_time_ms += step_ms
	_update_locomotion_from_time()
	_sync_visual_actor_transforms()


func _update_locomotion_from_time() -> void:
	if _world == null or not is_instance_valid(_world):
		return
	var t_s := float(_sim_time_ms) * 0.001

	# 1. Town Crier: deterministic square circuit with crisp 0.75s bell-ringing proclamation pauses at each corner
	if _crier_circuit.size() == 4:
		var walk_dur := 2.15
		var pause_dur := 0.75
		var seg_cycle := walk_dur + pause_dur
		var full_cycle := seg_cycle * 4.0
		var cyc_t := fposmod(t_s, full_cycle)
		var seg_idx := int(floor(cyc_t / seg_cycle)) % 4
		var local_t := cyc_t - float(seg_idx) * seg_cycle
		var p0: Vector2 = _crier_circuit[seg_idx]
		var p1: Vector2 = _crier_circuit[(seg_idx + 1) % 4]
		var dir2 := p1 - p0
		var xz := p0
		if local_t < walk_dur:
			_crier_pausing = false
			var u := clampf(local_t / walk_dur, 0.0, 1.0)
			xz = p0.lerp(p1, u)
			if dir2.length_squared() > 1e-6:
				_crier_yaw = atan2(dir2.x, dir2.y)
		else:
			_crier_pausing = true
			xz = p1
			var to_home := Vector2(_crier_home_pos.x - p1.x, _crier_home_pos.z - p1.y)
			if to_home.length_squared() > 1e-6:
				_crier_yaw = atan2(-to_home.x, -to_home.y)
		var gy := _world.ground_y(Vector3(xz.x, _crier_home_pos.y, xz.y))
		if not is_finite(gy):
			gy = _crier_home_pos.y
		_crier_world_pos = Vector3(xz.x, gy, xz.y)
		_crier_bell_phase = t_s * (11.5 if _crier_pausing else 5.2)

	# 2. Courtyard Goose: unhurried deterministic village-green waddle
	if _goose_loop.size() == 4:
		var g_res := _sample_closed_loop(_world, _goose_loop, t_s * 0.56)
		_goose_world_pos = g_res["pos"] as Vector3
		_goose_yaw = float(g_res["yaw"])

	# 3. Village Hound: brisk friendly patrol around the green
	if _hound_loop.size() == 4:
		var h_res := _sample_closed_loop(_world, _hound_loop, t_s * 0.94 + 2.1)
		_hound_world_pos = h_res["pos"] as Vector3
		_hound_yaw = float(h_res["yaw"])


static func _sample_closed_loop(world: HamletWorld, pts: Array[Vector2], dist_m: float) -> Dictionary:
	var n := pts.size()
	var seg_lens: Array[float] = []
	var perim := 0.0
	for i in n:
		var l := pts[i].distance_to(pts[(i + 1) % n])
		seg_lens.append(maxf(0.05, l))
		perim += maxf(0.05, l)
	var rem := fposmod(dist_m, maxf(0.1, perim))
	var idx := 0
	while idx < n - 1 and rem > seg_lens[idx]:
		rem -= seg_lens[idx]
		idx += 1
	var p0: Vector2 = pts[idx]
	var p1: Vector2 = pts[(idx + 1) % n]
	var u := clampf(rem / maxf(0.05, seg_lens[idx]), 0.0, 1.0)
	var xz := p0.lerp(p1, u)
	var d2 := p1 - p0
	var yaw := atan2(d2.x, d2.y) if d2.length_squared() > 1e-6 else 0.0
	var gy := world.ground_y(Vector3(xz.x, 0.0, xz.y))
	if not is_finite(gy):
		gy = 0.0
	return {
		"pos": Vector3(xz.x, gy, xz.y),
		"yaw": yaw,
	}


func _sync_visual_actor_transforms() -> void:
	var t_s := float(_sim_time_ms) * 0.001
	if _crier_actor_node != null and is_instance_valid(_crier_actor_node):
		_crier_actor_node.position = _crier_world_pos
		_crier_actor_node.rotation.y = _crier_yaw
		var stride := 0.0 if _crier_pausing else sin(t_s * 6.8) * 0.42
		if _crier_left_leg != null:
			_crier_left_leg.rotation.x = stride
		if _crier_right_leg != null:
			_crier_right_leg.rotation.x = -stride
		if _crier_bell_arm != null:
			_crier_bell_arm.rotation.x = (-0.85 + sin(_crier_bell_phase) * 0.48) if _crier_pausing else (-0.42 + sin(_crier_bell_phase) * 0.18)

	if _goose_actor_node != null and is_instance_valid(_goose_actor_node):
		_goose_actor_node.position = _goose_world_pos
		_goose_actor_node.rotation.y = _goose_yaw
		_goose_actor_node.rotation.z = sin(t_s * 7.2) * 0.06
		var gstep := sin(t_s * 7.2) * 0.38
		if _goose_left_foot != null:
			_goose_left_foot.rotation.x = gstep
		if _goose_right_foot != null:
			_goose_right_foot.rotation.x = -gstep

	if _hound_actor_node != null and is_instance_valid(_hound_actor_node):
		_hound_actor_node.position = _hound_world_pos
		_hound_actor_node.rotation.y = _hound_yaw
		var hstep := sin(t_s * 9.0) * 0.45
		if _hound_legs.size() == 4:
			_hound_legs[0].rotation.x = hstep
			_hound_legs[1].rotation.x = -hstep
			_hound_legs[2].rotation.x = -hstep
			_hound_legs[3].rotation.x = hstep
		if _hound_tail != null:
			_hound_tail.rotation.z = sin(t_s * 12.0) * 0.42


# ==============================================================================
# Voxel-Style 3D Mesh Builders (Skipped Cleanly When build_visual_meshes=false)
# ==============================================================================

static func _make_mat(col: Color, rough: float = 0.88, metal: float = 0.0, emit: Color = Color(0, 0, 0, 0), emit_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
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


func _build_archery_butts_visual(rec: Dictionary) -> Node3D:
	var root_n := Node3D.new()
	root_n.name = "Event_archery_butts"
	root_n.position = rec["world_pos"] as Vector3
	root_n.rotation.y = float(rec["yaw"])

	var m_earth := _make_mat(Color.html("#5e452b"), 0.96)
	var m_turf := _make_mat(Color.html("#4a7c30"), 0.94)
	var m_oak := _make_mat(Color.html("#4c321d"), 0.88)
	var m_plank := _make_mat(Color.html("#845c36"), 0.86)
	var m_yew := _make_mat(Color.html("#b25224"), 0.82)
	var m_straw := _make_mat(Color.html("#d8b458"), 0.94)
	var m_straw_dk := _make_mat(Color.html("#ba943c"), 0.95)
	var m_white := _make_mat(Color.html("#f5f0e4"), 0.90)
	var m_black := _make_mat(Color.html("#24242c"), 0.90)
	var m_azure := _make_mat(Color.html("#245ca8"), 0.88)
	var m_crimson := _make_mat(Color.html("#bc2428"), 0.88)
	var m_gold := _make_mat(Color.html("#f2c42c"), 0.84)
	var m_brass := _make_mat(Color.html("#cfa034"), 0.34, 0.68)
	var m_leather := _make_mat(Color.html("#683b1e"), 0.88)
	var m_ash := _make_mat(Color.html("#dac290"), 0.86)
	var m_slate := _make_mat(Color.html("#23292e"), 0.88)
	var m_cloth_red := _make_mat(Color.html("#a62426"), 0.92, 0.0)
	var m_cloth_gold := _make_mat(Color.html("#deb238"), 0.92, 0.0)

	# Grounded earthen turf & timber shooting pad (recessed -0.05m so edges sit flush on slopes)
	_add_box(root_n, Vector3(2.68, 0.16, 1.62), Vector3(0.0, 0.03, 0.0), m_earth)
	_add_box(root_n, Vector3(2.50, 0.08, 1.46), Vector3(0.0, 0.11, 0.0), m_turf)

	# Stout 3-legged oak timber tripod holding the straw target boss
	_add_box(root_n, Vector3(0.13, 2.08, 0.13), Vector3(-0.56, 1.04, 0.12), m_oak, Vector3(-10.0, 0.0, -14.0))
	_add_box(root_n, Vector3(0.13, 2.08, 0.13), Vector3(0.56, 1.04, 0.12), m_oak, Vector3(-10.0, 0.0, 14.0))
	_add_box(root_n, Vector3(0.13, 2.16, 0.13), Vector3(0.0, 1.06, -0.58), m_oak, Vector3(22.0, 0.0, 0.0))
	_add_box(root_n, Vector3(1.18, 0.11, 0.12), Vector3(0.0, 0.74, 0.16), m_plank)
	_add_box(root_n, Vector3(0.24, 0.16, 0.24), Vector3(0.0, 2.04, -0.06), m_oak)

	# Layered woven straw boss (tiered octagonal silhouette so it reads unmistakably round!)
	var boss_y := 1.38
	var boss_z := 0.16
	_add_box(root_n, Vector3(1.24, 1.24, 0.34), Vector3(0.0, boss_y, boss_z), m_straw_dk)
	_add_box(root_n, Vector3(1.36, 0.88, 0.32), Vector3(0.0, boss_y, boss_z), m_straw)
	_add_box(root_n, Vector3(0.88, 1.36, 0.32), Vector3(0.0, boss_y, boss_z), m_straw)
	# Concentric painted bullseye rings (white -> black -> azure -> crimson -> gold center)
	_add_box(root_n, Vector3(1.04, 1.04, 0.04), Vector3(0.0, boss_y, boss_z + 0.18), m_white)
	_add_box(root_n, Vector3(0.84, 0.84, 0.04), Vector3(0.0, boss_y, boss_z + 0.195), m_black)
	_add_box(root_n, Vector3(0.64, 0.64, 0.04), Vector3(0.0, boss_y, boss_z + 0.210), m_azure)
	_add_box(root_n, Vector3(0.44, 0.44, 0.04), Vector3(0.0, boss_y, boss_z + 0.225), m_crimson)
	_add_box(root_n, Vector3(0.22, 0.22, 0.04), Vector3(0.0, boss_y, boss_z + 0.240), m_gold)

	# 2 ambient planted practice arrows + 3 dynamic fair-shoot arrow markers
	var static_arrows := [
		Vector3(-0.24, boss_y + 0.18, boss_z + 0.42),
		Vector3(0.28, boss_y - 0.14, boss_z + 0.42),
	]
	for ap: Vector3 in static_arrows:
		_add_box(root_n, Vector3(0.032, 0.032, 0.50), ap, m_ash)
		_add_box(root_n, Vector3(0.09, 0.025, 0.11), ap + Vector3(0.0, 0.0, 0.20), m_white)
		_add_box(root_n, Vector3(0.025, 0.09, 0.11), ap + Vector3(0.0, 0.0, 0.20), m_crimson)

	_target_arrow_nodes.clear()
	var dyn_offsets := [
		Vector3(0.02, boss_y + 0.02, boss_z + 0.44),
		Vector3(-0.08, boss_y - 0.06, boss_z + 0.44),
		Vector3(0.11, boss_y + 0.08, boss_z + 0.44),
	]
	for i in dyn_offsets.size():
		var an := Node3D.new()
		an.name = "FairArrow_%d" % i
		an.position = dyn_offsets[i]
		an.visible = false
		_add_box(an, Vector3(0.034, 0.034, 0.54), Vector3.ZERO, m_ash)
		_add_box(an, Vector3(0.10, 0.028, 0.12), Vector3(0.0, 0.0, 0.22), m_gold)
		_add_box(an, Vector3(0.028, 0.10, 0.12), Vector3(0.0, 0.0, 0.22), m_crimson)
		root_n.add_child(an)
		_target_arrow_nodes.append(an)

	# Right side: Wooden Quiver Rack & Seasoned Yew Longbow Stand
	_add_box(root_n, Vector3(0.46, 0.10, 0.46), Vector3(1.02, 0.18, 0.18), m_oak)
	_add_box(root_n, Vector3(0.28, 0.62, 0.28), Vector3(1.02, 0.52, 0.18), m_leather)
	_add_box(root_n, Vector3(0.32, 0.06, 0.32), Vector3(1.02, 0.82, 0.18), m_brass)
	for qi in 4:
		var qx := 0.94 + float(qi % 2) * 0.14
		var qz := 0.12 + float(qi / 2) * 0.12
		_add_box(root_n, Vector3(0.032, 0.52, 0.032), Vector3(qx, 1.02, qz), m_ash, Vector3(6.0, 0.0, -5.0 + float(qi) * 3.0))
		_add_box(root_n, Vector3(0.075, 0.10, 0.025), Vector3(qx, 1.24, qz), m_white if (qi % 2 == 0) else m_crimson)
	# Curved yew longbow leaning on oak rest beside quiver
	_add_box(root_n, Vector3(0.08, 1.46, 0.08), Vector3(1.24, 0.86, -0.14), m_oak)
	_add_box(root_n, Vector3(0.06, 1.38, 0.07), Vector3(1.18, 0.94, 0.02), m_yew, Vector3(8.0, 0.0, -10.0))
	_add_box(root_n, Vector3(0.02, 1.30, 0.02), Vector3(1.24, 0.94, 0.12), m_white, Vector3(8.0, 0.0, -10.0))

	# Left side: Chalk Score-Slate Easel + Hanging Marksman Ribbons
	_add_box(root_n, Vector3(0.08, 1.48, 0.08), Vector3(-1.08, 0.78, 0.18), m_oak, Vector3(-10.0, 0.0, 6.0))
	_add_box(root_n, Vector3(0.08, 1.48, 0.08), Vector3(-0.74, 0.78, 0.18), m_oak, Vector3(-10.0, 0.0, -6.0))
	_add_box(root_n, Vector3(0.08, 1.48, 0.08), Vector3(-0.91, 0.78, -0.22), m_oak, Vector3(16.0, 0.0, 0.0))
	_add_box(root_n, Vector3(0.62, 0.74, 0.07), Vector3(-0.91, 1.12, 0.14), m_plank, Vector3(-10.0, 0.0, 0.0))
	_add_box(root_n, Vector3(0.52, 0.62, 0.08), Vector3(-0.91, 1.12, 0.15), m_slate, Vector3(-10.0, 0.0, 0.0))
	for si in 4:
		_add_box(root_n, Vector3(0.38, 0.026, 0.09), Vector3(-0.91, 1.30 - float(si) * 0.12, 0.16), m_white, Vector3(-10.0, 0.0, 0.0))
	# Fairground ribbon banner pole rising behind butts
	_add_box(root_n, Vector3(0.11, 2.75, 0.11), Vector3(-1.16, 1.40, -0.44), m_oak)
	_add_box(root_n, Vector3(0.18, 0.18, 0.18), Vector3(-1.16, 2.82, -0.44), m_brass)
	_add_box(root_n, Vector3(0.64, 0.18, 0.05), Vector3(-0.82, 2.54, -0.44), m_cloth_red)
	_add_box(root_n, Vector3(0.52, 0.16, 0.05), Vector3(-0.86, 2.36, -0.44), m_cloth_gold)

	if DisplayServer.get_name() != "headless":
		var lbl := Label3D.new()
		lbl.name = "ArcheryButtsLabel3D"
		InputPrompt.live(lbl, ScreenWords.raw("hamlet.living_events.archery_butts_3_arrow_fair"))
		lbl.font_size = 28
		lbl.pixel_size = 0.0038
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lbl.modulate = Color(0.99, 0.94, 0.80)
		lbl.outline_modulate = Color(0.09, 0.07, 0.05, 0.95)
		lbl.outline_size = 8
		lbl.position = Vector3(0.0, 2.92, 0.0)
		root_n.add_child(lbl)

	return root_n


func _build_crier_post_visual(rec: Dictionary) -> Node3D:
	var root_n := Node3D.new()
	root_n.name = "Event_village_crier_post"
	root_n.position = rec["world_pos"] as Vector3
	root_n.rotation.y = float(rec["yaw"])

	var m_stone := _make_mat(Color.html("#7c766b"), 0.94)
	var m_stone_dk := _make_mat(Color.html("#58534b"), 0.95)
	var m_oak := _make_mat(Color.html("#4c331e"), 0.88)
	var m_plank := _make_mat(Color.html("#845c36"), 0.86)
	var m_iron := _make_mat(Color.html("#2f3339"), 0.45, 0.72)
	var m_brass := _make_mat(Color.html("#cfa034"), 0.34, 0.68)
	var m_cloth_red := _make_mat(Color.html("#a42224"), 0.92, 0.0)
	var m_cloth_ochre := _make_mat(Color.html("#dfa62e"), 0.92, 0.0)
	var m_grain := _make_mat(Color.html("#d6b45c"), 0.92)
	var m_lantern := _make_mat(Color.html("#ffd87c"), 0.25, 0.0, Color.html("#ffc454"), 2.1)

	# Grounded cobble plinth for the Proclamation Post & Harvest Charity Box
	_add_box(root_n, Vector3(1.18, 0.22, 1.18), Vector3(0.0, 0.06, 0.0), m_stone_dk)
	_add_box(root_n, Vector3(0.96, 0.14, 0.96), Vector3(0.0, 0.20, 0.0), m_stone)
	# Tall proclamation pillar with heraldic crimson-and-ochre hanging banner + warm lantern
	_add_box(root_n, Vector3(0.20, 2.38, 0.20), Vector3(0.0, 1.42, 0.0), m_oak)
	_add_box(root_n, Vector3(0.26, 0.22, 0.26), Vector3(0.0, 2.66, 0.0), m_brass)
	_add_box(root_n, Vector3(0.76, 0.08, 0.08), Vector3(0.0, 2.28, 0.14), m_oak)
	_add_box(root_n, Vector3(0.54, 0.46, 0.04), Vector3(0.0, 1.98, 0.16), m_cloth_red)
	_add_box(root_n, Vector3(0.54, 0.22, 0.045), Vector3(0.0, 1.66, 0.16), m_cloth_ochre)
	_add_box(root_n, Vector3(0.32, 0.06, 0.06), Vector3(0.26, 2.36, 0.0), m_iron)
	_add_box(root_n, Vector3(0.18, 0.24, 0.18), Vector3(0.42, 2.18, 0.0), m_lantern)
	_add_box(root_n, Vector3(0.22, 0.05, 0.22), Vector3(0.42, 2.31, 0.0), m_iron)
	# Harvest Charity Alms Box banded with iron & brass coin slot + golden wheat sheaf
	_add_box(root_n, Vector3(0.42, 0.56, 0.36), Vector3(-0.34, 0.54, 0.22), m_plank)
	_add_box(root_n, Vector3(0.46, 0.06, 0.40), Vector3(-0.34, 0.84, 0.22), m_iron)
	_add_box(root_n, Vector3(0.46, 0.05, 0.40), Vector3(-0.34, 0.42, 0.22), m_iron)
	_add_box(root_n, Vector3(0.18, 0.04, 0.08), Vector3(-0.34, 0.88, 0.22), m_brass)
	_add_box(root_n, Vector3(0.26, 0.52, 0.26), Vector3(0.34, 0.50, 0.24), m_grain)
	_add_box(root_n, Vector3(0.29, 0.07, 0.29), Vector3(0.34, 0.50, 0.24), m_cloth_red)

	if DisplayServer.get_name() != "headless":
		var glow_l := OmniLight3D.new()
		glow_l.light_color = Color(1.0, 0.84, 0.52)
		glow_l.light_energy = 1.4
		glow_l.omni_range = 4.6
		glow_l.omni_attenuation = 1.4
		glow_l.shadow_enabled = false
		glow_l.position = Vector3(0.42, 2.18, 0.18)
		root_n.add_child(glow_l)

	return root_n


func _build_crier_actor_visual() -> Node3D:
	var root_n := Node3D.new()
	root_n.name = "Event_village_crier_actor"

	var m_boot := _make_mat(Color.html("#2f2218"), 0.90)
	var m_hose := _make_mat(Color.html("#3a342e"), 0.90)
	var m_crimson := _make_mat(Color.html("#a62022"), 0.90, 0.0)
	var m_ochre := _make_mat(Color.html("#e2a82e"), 0.90, 0.0)
	var m_cream := _make_mat(Color.html("#ede3cc"), 0.90, 0.0)
	var m_leather := _make_mat(Color.html("#4a2d18"), 0.88)
	var m_skin := _make_mat(Color.html("#e2b48c"), 0.86)
	var m_beard := _make_mat(Color.html("#523a26"), 0.92)
	var m_brass := _make_mat(Color.html("#e2b63c"), 0.28, 0.78)
	var m_parch := _make_mat(Color.html("#f4e8ca"), 0.88)
	var m_wax := _make_mat(Color.html("#9e2220"), 0.60)

	# Articulated left & right legs (grounded at y = 0.0!)
	_crier_left_leg = Node3D.new()
	_crier_left_leg.name = "LeftLeg"
	_crier_left_leg.position = Vector3(-0.12, 0.66, 0.0)
	_add_box(_crier_left_leg, Vector3(0.15, 0.44, 0.16), Vector3(0.0, -0.22, 0.0), m_hose)
	_add_box(_crier_left_leg, Vector3(0.17, 0.22, 0.24), Vector3(0.0, -0.55, 0.03), m_boot)
	root_n.add_child(_crier_left_leg)

	_crier_right_leg = Node3D.new()
	_crier_right_leg.name = "RightLeg"
	_crier_right_leg.position = Vector3(0.12, 0.66, 0.0)
	_add_box(_crier_right_leg, Vector3(0.15, 0.44, 0.16), Vector3(0.0, -0.22, 0.0), m_hose)
	_add_box(_crier_right_leg, Vector3(0.17, 0.22, 0.24), Vector3(0.0, -0.55, 0.03), m_boot)
	root_n.add_child(_crier_right_leg)

	# Quartered crimson-and-ochre heraldic tabard torso + belt & brass buckle
	_add_box(root_n, Vector3(0.24, 0.34, 0.29), Vector3(-0.12, 1.18, 0.0), m_crimson)
	_add_box(root_n, Vector3(0.24, 0.34, 0.29), Vector3(0.12, 1.18, 0.0), m_ochre)
	_add_box(root_n, Vector3(0.24, 0.32, 0.30), Vector3(-0.12, 0.85, 0.0), m_ochre)
	_add_box(root_n, Vector3(0.24, 0.32, 0.30), Vector3(0.12, 0.85, 0.0), m_crimson)
	_add_box(root_n, Vector3(0.52, 0.09, 0.33), Vector3(0.0, 0.99, 0.0), m_leather)
	_add_box(root_n, Vector3(0.11, 0.11, 0.05), Vector3(0.0, 0.99, 0.17), m_brass)
	# Shoulder heraldic collar trim
	_add_box(root_n, Vector3(0.54, 0.10, 0.34), Vector3(0.0, 1.36, 0.0), m_crimson)

	# Left arm holding unrolled proclamation scroll
	_add_box(root_n, Vector3(0.14, 0.46, 0.14), Vector3(-0.32, 1.12, 0.06), m_cream, Vector3(-28.0, 0.0, 8.0))
	_add_box(root_n, Vector3(0.12, 0.12, 0.12), Vector3(-0.33, 0.94, 0.22), m_skin)
	_add_box(root_n, Vector3(0.26, 0.32, 0.05), Vector3(-0.24, 1.02, 0.32), m_parch, Vector3(-16.0, 14.0, 0.0))
	_add_box(root_n, Vector3(0.07, 0.07, 0.06), Vector3(-0.24, 0.95, 0.34), m_wax)

	# Articulated Right Arm swinging the Brass Proclamation Hand-Bell!
	_crier_bell_arm = Node3D.new()
	_crier_bell_arm.name = "BellArm"
	_crier_bell_arm.position = Vector3(0.32, 1.32, 0.02)
	_add_box(_crier_bell_arm, Vector3(0.15, 0.44, 0.15), Vector3(0.0, -0.20, 0.06), m_cream)
	_add_box(_crier_bell_arm, Vector3(0.12, 0.12, 0.12), Vector3(0.0, -0.44, 0.10), m_skin)
	# Brass hand-bell (oak handle + flared gleaming brass bell + clapper)
	_add_box(_crier_bell_arm, Vector3(0.05, 0.16, 0.05), Vector3(0.0, -0.50, 0.18), m_leather, Vector3(72.0, 0.0, 0.0))
	_add_box(_crier_bell_arm, Vector3(0.15, 0.14, 0.15), Vector3(0.0, -0.52, 0.30), m_brass, Vector3(72.0, 0.0, 0.0))
	_add_box(_crier_bell_arm, Vector3(0.22, 0.08, 0.22), Vector3(0.0, -0.55, 0.39), m_brass, Vector3(72.0, 0.0, 0.0))
	root_n.add_child(_crier_bell_arm)

	# Head, hearty beard & feathered crimson-and-ochre herald's cap
	_add_box(root_n, Vector3(0.34, 0.34, 0.32), Vector3(0.0, 1.58, 0.0), m_skin)
	_add_box(root_n, Vector3(0.32, 0.14, 0.14), Vector3(0.0, 1.46, 0.12), m_beard)
	_add_box(root_n, Vector3(0.05, 0.05, 0.03), Vector3(-0.08, 1.61, 0.16), m_boot)
	_add_box(root_n, Vector3(0.05, 0.05, 0.03), Vector3(0.08, 1.61, 0.16), m_boot)
	_add_box(root_n, Vector3(0.46, 0.09, 0.44), Vector3(0.0, 1.76, 0.0), m_crimson)
	_add_box(root_n, Vector3(0.36, 0.16, 0.34), Vector3(0.0, 1.86, -0.02), m_crimson)
	_add_box(root_n, Vector3(0.38, 0.05, 0.36), Vector3(0.0, 1.80, -0.02), m_ochre)
	_add_box(root_n, Vector3(0.06, 0.28, 0.10), Vector3(0.20, 1.96, -0.04), m_ochre, Vector3(0.0, 0.0, -18.0))

	if DisplayServer.get_name() != "headless":
		var lbl := Label3D.new()
		lbl.name = "TownCrierLabel3D"
		InputPrompt.live(lbl, ScreenWords.raw("hamlet.living_events.town_crier_proclamations_fair"))
		lbl.font_size = 28
		lbl.pixel_size = 0.0038
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lbl.modulate = Color(0.99, 0.94, 0.80)
		lbl.outline_modulate = Color(0.09, 0.07, 0.05, 0.95)
		lbl.outline_size = 8
		lbl.position = Vector3(0.0, 2.38, 0.0)
		root_n.add_child(lbl)

	return root_n


func _build_goose_visual() -> Node3D:
	var root_n := Node3D.new()
	root_n.name = "Event_courtyard_goose"

	var m_white := _make_mat(Color.html("#f6f3ea"), 0.90)
	var m_wing := _make_mat(Color.html("#ded8ca"), 0.92)
	var m_orange := _make_mat(Color.html("#e47c22"), 0.82)
	var m_eye := _make_mat(Color.html("#1e1a18"), 0.85)

	_goose_left_foot = Node3D.new()
	_goose_left_foot.position = Vector3(-0.08, 0.20, 0.0)
	_add_box(_goose_left_foot, Vector3(0.04, 0.18, 0.04), Vector3(0.0, -0.09, 0.0), m_orange)
	_add_box(_goose_left_foot, Vector3(0.09, 0.03, 0.13), Vector3(0.0, -0.185, 0.04), m_orange)
	root_n.add_child(_goose_left_foot)

	_goose_right_foot = Node3D.new()
	_goose_right_foot.position = Vector3(0.08, 0.20, 0.0)
	_add_box(_goose_right_foot, Vector3(0.04, 0.18, 0.04), Vector3(0.0, -0.09, 0.0), m_orange)
	_add_box(_goose_right_foot, Vector3(0.09, 0.03, 0.13), Vector3(0.0, -0.185, 0.04), m_orange)
	root_n.add_child(_goose_right_foot)

	# Plump goose body, tucked wings, raised curving neck, head & orange bill
	_add_box(root_n, Vector3(0.30, 0.26, 0.46), Vector3(0.0, 0.34, 0.0), m_white)
	_add_box(root_n, Vector3(0.36, 0.18, 0.34), Vector3(0.0, 0.36, -0.02), m_wing)
	_add_box(root_n, Vector3(0.16, 0.12, 0.18), Vector3(0.0, 0.42, -0.26), m_white, Vector3(24.0, 0.0, 0.0))
	_add_box(root_n, Vector3(0.11, 0.30, 0.11), Vector3(0.0, 0.56, 0.20), m_white, Vector3(12.0, 0.0, 0.0))
	_add_box(root_n, Vector3(0.15, 0.14, 0.18), Vector3(0.0, 0.72, 0.24), m_white)
	_add_box(root_n, Vector3(0.10, 0.06, 0.15), Vector3(0.0, 0.69, 0.38), m_orange)
	_add_box(root_n, Vector3(0.16, 0.035, 0.035), Vector3(0.0, 0.74, 0.29), m_eye)
	return root_n


func _build_hound_visual() -> Node3D:
	var root_n := Node3D.new()
	root_n.name = "Event_village_hound"

	var m_fur := _make_mat(Color.html("#a46a34"), 0.92)
	var m_cream := _make_mat(Color.html("#e8d9be"), 0.92)
	var m_ear := _make_mat(Color.html("#5a371c"), 0.94)
	var m_collar := _make_mat(Color.html("#b02424"), 0.88)
	var m_brass := _make_mat(Color.html("#dfaf38"), 0.34, 0.70)
	var m_nose := _make_mat(Color.html("#221b18"), 0.80)

	_hound_legs.clear()
	var leg_pos := [
		Vector3(-0.13, 0.32, 0.24),
		Vector3(0.13, 0.32, 0.24),
		Vector3(-0.13, 0.32, -0.24),
		Vector3(0.13, 0.32, -0.24),
	]
	for i in leg_pos.size():
		var lp := Node3D.new()
		lp.name = "HoundLeg_%d" % i
		lp.position = leg_pos[i]
		_add_box(lp, Vector3(0.09, 0.28, 0.09), Vector3(0.0, -0.14, 0.0), m_fur)
		_add_box(lp, Vector3(0.10, 0.06, 0.12), Vector3(0.0, -0.29, 0.02), m_cream)
		root_n.add_child(lp)
		_hound_legs.append(lp)

	# Hound body, cream chest, red fair collar, snout, floppy ears & wagging tail
	_add_box(root_n, Vector3(0.34, 0.30, 0.68), Vector3(0.0, 0.46, 0.0), m_fur)
	_add_box(root_n, Vector3(0.28, 0.22, 0.22), Vector3(0.0, 0.44, 0.28), m_cream)
	_add_box(root_n, Vector3(0.36, 0.08, 0.10), Vector3(0.0, 0.56, 0.29), m_collar)
	_add_box(root_n, Vector3(0.06, 0.07, 0.04), Vector3(0.0, 0.50, 0.36), m_brass)
	_add_box(root_n, Vector3(0.26, 0.24, 0.28), Vector3(0.0, 0.66, 0.42), m_fur)
	_add_box(root_n, Vector3(0.16, 0.13, 0.18), Vector3(0.0, 0.61, 0.60), m_cream)
	_add_box(root_n, Vector3(0.08, 0.06, 0.06), Vector3(0.0, 0.64, 0.70), m_nose)
	_add_box(root_n, Vector3(0.07, 0.18, 0.12), Vector3(-0.15, 0.64, 0.40), m_ear, Vector3(0.0, 0.0, 14.0))
	_add_box(root_n, Vector3(0.07, 0.18, 0.12), Vector3(0.15, 0.64, 0.40), m_ear, Vector3(0.0, 0.0, -14.0))
	_hound_tail = Node3D.new()
	_hound_tail.name = "HoundTail"
	_hound_tail.position = Vector3(0.0, 0.56, -0.34)
	_add_box(_hound_tail, Vector3(0.08, 0.28, 0.08), Vector3(0.0, 0.12, -0.06), m_fur, Vector3(-28.0, 0.0, 0.0))
	root_n.add_child(_hound_tail)
	return root_n


func _build_festival_bunting_visual(butts_pos: Vector3, crier_pos: Vector3) -> Node3D:
	var root_n := Node3D.new()
	root_n.name = "Event_festival_bunting"

	var m_stone := _make_mat(Color.html("#6b665d"), 0.94)
	var m_oak := _make_mat(Color.html("#4d331d"), 0.88)
	var m_brass := _make_mat(Color.html("#cfa034"), 0.34, 0.68)
	var m_rope := _make_mat(Color.html("#8c744c"), 0.94)
	var flag_mats: Array[Material] = [
		_make_mat(Color.html("#b22628"), 0.92, 0.0),
		_make_mat(Color.html("#e4b032"), 0.92, 0.0),
		_make_mat(Color.html("#24589e"), 0.92, 0.0),
		_make_mat(Color.html("#267240"), 0.92, 0.0),
		_make_mat(Color.html("#f0e6cf"), 0.92, 0.0),
	]

	var pole_tops: Array[Vector3] = []
	var pole_h := 3.65
	for pi in _bunting_poles.size():
		var pp: Vector3 = _bunting_poles[pi]
		var pn := Node3D.new()
		pn.name = "BuntingPole_%d" % pi
		pn.position = pp
		_add_box(pn, Vector3(0.38, 0.24, 0.38), Vector3(0.0, 0.06, 0.0), m_stone)
		_add_box(pn, Vector3(0.14, pole_h, 0.14), Vector3(0.0, pole_h * 0.5, 0.0), m_oak)
		_add_box(pn, Vector3(0.22, 0.22, 0.22), Vector3(0.0, pole_h + 0.08, 0.0), m_brass)
		root_n.add_child(pn)
		pole_tops.append(pp + Vector3(0.0, pole_h - 0.14, 0.0))

	# String colorful matte bunting garlands between fairground poles (high overhead clearance!)
	var spans: Array[Array] = []
	if pole_tops.size() >= 2:
		spans.append([pole_tops[0], pole_tops[1]])
	if pole_tops.size() >= 3:
		spans.append([pole_tops[0], pole_tops[2]])
	if pole_tops.size() >= 1:
		var butts_anchor := butts_pos + Vector3(0.0, 2.75, 0.0)
		var crier_anchor := crier_pos + Vector3(0.0, 2.55, 0.0)
		if pole_tops[0].distance_to(butts_anchor) <= 12.0:
			spans.append([pole_tops[0], butts_anchor])
		if pole_tops[0].distance_to(crier_anchor) <= 12.0:
			spans.append([pole_tops[0], crier_anchor])

	var flag_idx := 0
	for sp_pair: Array in spans:
		var a: Vector3 = sp_pair[0]
		var b: Vector3 = sp_pair[1]
		var dist := a.distance_to(b)
		if dist < 1.2:
			continue
		var segs := clampi(int(round(dist / 0.58)), 4, 18)
		var sag := minf(0.42, dist * 0.055)
		var yaw := atan2(b.x - a.x, b.z - a.z)
		for si in segs:
			var u0 := float(si) / float(segs)
			var u1 := float(si + 1) / float(segs)
			var um := (u0 + u1) * 0.5
			var p0 := a.lerp(b, u0) - Vector3(0.0, sin(u0 * PI) * sag, 0.0)
			var p1 := a.lerp(b, u1) - Vector3(0.0, sin(u1 * PI) * sag, 0.0)
			var pm := (p0 + p1) * 0.5
			var seg_len := p0.distance_to(p1)
			var rope_mi := _add_box(root_n, Vector3(0.032, 0.032, seg_len + 0.02), pm, m_rope)
			rope_mi.look_at_from_position(pm, p1, Vector3.UP)
			# Hanging stepped cloth pennant (wider top + narrow lower tip)
			var fmat: Material = flag_mats[flag_idx % flag_mats.size()]
			flag_idx += 1
			var pf := a.lerp(b, um) - Vector3(0.0, sin(um * PI) * sag, 0.0)
			var upper := _add_box(root_n, Vector3(0.035, 0.20, 0.26), pf - Vector3(0.0, 0.12, 0.0), fmat)
			upper.rotation.y = yaw
			var tip := _add_box(root_n, Vector3(0.035, 0.15, 0.13), pf - Vector3(0.0, 0.28, 0.0), fmat)
			tip.rotation.y = yaw

	return root_n


func _sync_target_arrows_visual(slot_id: int) -> void:
	if _target_arrow_nodes.is_empty():
		return
	var st: Dictionary = _slot_states.get(slot_id, {}) as Dictionary
	var shots: Array = st.get("archery_round_shots", []) as Array
	for i in _target_arrow_nodes.size():
		var an := _target_arrow_nodes[i]
		if an == null or not is_instance_valid(an):
			continue
		an.visible = i < shots.size()


# ==============================================================================
# Queries & Proximity Prompt
# ==============================================================================

func list_events() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Dictionary in _events:
		var cp := e.duplicate(true)
		if String(cp["id"]) == "village_crier" and _crier_world_pos != Vector3.ZERO:
			cp["live_world_pos"] = _crier_world_pos
		else:
			cp["live_world_pos"] = cp["world_pos"]
		out.append(cp)
	return out


func event_count() -> int:
	return _events.size()


func get_event(event_id: String) -> Dictionary:
	var key := event_id.strip_edges().to_lower()
	if not _events_by_id.has(key):
		return {}
	var cp := (_events_by_id[key] as Dictionary).duplicate(true)
	cp["live_world_pos"] = get_event_world_pos(key)
	return cp


func get_event_world_pos(event_id: String) -> Vector3:
	var key := event_id.strip_edges().to_lower()
	if key == "village_crier" and _crier_world_pos != Vector3.ZERO:
		return _crier_world_pos
	if _events_by_id.has(key):
		return (_events_by_id[key] as Dictionary).get("world_pos", Vector3.ZERO) as Vector3
	return Vector3.ZERO


func get_event_positions() -> Dictionary:
	return {
		"village_crier": _crier_world_pos if _crier_world_pos != Vector3.ZERO else get_event_world_pos("village_crier"),
		"village_crier_home": _crier_home_pos,
		"archery_butts": get_event_world_pos("archery_butts"),
		"courtyard_goose": _goose_world_pos,
		"village_hound": _hound_world_pos,
		"bunting_poles": _bunting_poles.duplicate(),
	}


func get_fauna_positions() -> Dictionary:
	return {
		"courtyard_goose": _goose_world_pos,
		"village_hound": _hound_world_pos,
	}


func find_nearest_event(world_pos: Vector3, max_dist_m: float = INTERACT_RADIUS_M) -> Dictionary:
	if not world_pos.is_finite():
		return {}
	var best: Dictionary = {}
	var best_d := max_dist_m
	for e: Dictionary in _events:
		var eid := String(e["id"])
		var wp: Vector3 = e["world_pos"] as Vector3
		var d := Vector2(world_pos.x - wp.x, world_pos.z - wp.z).length()
		if eid == "village_crier" and _crier_world_pos != Vector3.ZERO:
			var dc := Vector2(world_pos.x - _crier_world_pos.x, world_pos.z - _crier_world_pos.z).length()
			d = minf(d, dc)
		if d <= best_d:
			best_d = d
			best = e.duplicate(true)
			best["live_world_pos"] = get_event_world_pos(eid)
			best["distance_m"] = d
	return best


func get_prompt_panel() -> PanelContainer:
	return _prompt_panel


func set_prompt_suppressed(suppressed: bool) -> void:
	if _prompt_panel != null and is_instance_valid(_prompt_panel):
		if suppressed:
			_prompt_panel.visible = false
		else:
			_prompt_panel.visible = (not _modal_open and _nearest_event_id != "")


func update_proximity(world_pos: Vector3, suppressed: bool = false) -> Dictionary:
	var near := find_nearest_event(world_pos, INTERACT_RADIUS_M)
	if near.is_empty():
		_nearest_event_id = ""
		_nearest_distance_m = INF
	else:
		_nearest_event_id = String(near["id"])
		_nearest_distance_m = float(near["distance_m"])

	if _prompt_panel != null and is_instance_valid(_prompt_panel):
		var show_prompt := (not suppressed) and (not _modal_open) and (_nearest_event_id != "") and not _is_pause_open()
		_prompt_panel.visible = show_prompt
		if show_prompt and _prompt_label != null:
			_prompt_label.text = InputPrompt.fill("[@interact] %s · %s" % [String(near["short_label"]), String(near["prompt_verb"])])
	return near


## The fair's sites as InteractPick candidates. The crier walks his round: he is reached where he stands (or at
## his post, whichever is nearer `from`) and is not a fixed thing; the rest are.
func pick_sites(from: Vector3) -> Array:
	var out: Array = []
	for e: Dictionary in _events:
		var eid := String(e["id"])
		var wp: Vector3 = e["world_pos"] as Vector3
		var live := get_event_world_pos(eid)
		var moving := live.distance_to(wp) > 0.5
		var at := live if (moving and Vector2(from.x - live.x, from.z - live.z).length() < Vector2(from.x - wp.x, from.z - wp.z).length()) else wp
		out.append({"id": "event:" + eid, "kind": "event", "site_id": eid, "short_label": String(e.get("short_label", "")),
			"pos": at, "reach": INTERACT_RADIUS_M, "fixed": not moving})
	return out


func try_interact_nearest(world_pos: Vector3, slot_id: int = -1) -> Dictionary:
	var sid := local_slot if slot_id < 0 else clampi(slot_id, 0, MAX_SLOT_ID)
	if _is_pause_open():
		return {"ok": false, "error": "pause_menu_open"}
	var near := find_nearest_event(world_pos, INTERACT_RADIUS_M)
	if near.is_empty():
		return {"ok": false, "error": "no_event_in_range"}
	return open_event(String(near["id"]), sid)


# ==============================================================================
# Upright Hearthfolk Parchment UiSkin Overlay & Canonical Input Routing
# ==============================================================================

func _build_ui() -> void:
	# 1. Bottom-Center Proximity Prompt CanvasLayer
	_prompt_layer = CanvasLayer.new()
	_prompt_layer.name = "FairEventPromptLayer"
	_prompt_layer.layer = 16
	add_child(_prompt_layer)

	var p_wrap := Control.new()
	p_wrap.name = "FairPromptWrap"
	p_wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	p_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_wrap.rotation = 0.0
	_prompt_layer.add_child(p_wrap)

	_prompt_panel = PanelContainer.new()
	_prompt_panel.name = "FairEventPromptPanel"
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.visible = false
	_prompt_panel.rotation = 0.0
	_prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt_panel.offset_bottom = -34.0
	_prompt_panel.offset_top = -80.0
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.11, 0.09, 0.07, 0.88)
	psb.border_color = Color(0.76, 0.59, 0.32, 0.92)
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(4)
	psb.content_margin_left = 18
	psb.content_margin_right = 18
	psb.content_margin_top = 8
	psb.content_margin_bottom = 8
	_prompt_panel.add_theme_stylebox_override(&"panel", psb)
	p_wrap.add_child(_prompt_panel)

	_prompt_label = Label.new()
	_prompt_label.name = "FairEventPromptLabel"
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_label.rotation = 0.0
	_prompt_label.add_theme_font_size_override(&"font_size", 15)
	_prompt_label.add_theme_color_override(&"font_color", Color(0.98, 0.92, 0.76))
	_prompt_panel.add_child(_prompt_label)

	# 2. Upright Hearthfolk Parchment UiSkin Overlay CanvasLayer
	_modal_layer = CanvasLayer.new()
	_modal_layer.name = "HamletFairEventModalLayer"
	_modal_layer.layer = 37
	_modal_layer.visible = false
	add_child(_modal_layer)

	_modal_root = Control.new()
	_modal_root.name = "FairEventModalRoot"
	_modal_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_root.rotation = 0.0
	_modal_layer.add_child(_modal_root)

	# Subtle warm scrim keeping the sunlit 3D fairground crisp & clear on the left
	var scrim := ColorRect.new()
	scrim.name = "FairEventModalScrim"
	scrim.color = Color(0.06, 0.05, 0.04, 0.16)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scrim.rotation = 0.0
	_modal_root.add_child(scrim)

	var outer_margin := MarginContainer.new()
	outer_margin.name = "FairEventModalMargin"
	outer_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override(&"margin_left", 24)
	outer_margin.add_theme_constant_override(&"margin_right", 24)
	outer_margin.add_theme_constant_override(&"margin_top", 20)
	outer_margin.add_theme_constant_override(&"margin_bottom", 20)
	outer_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_margin.rotation = 0.0
	_modal_root.add_child(outer_margin)

	var hsplit := HBoxContainer.new()
	hsplit.name = "FairEventModalDockRow"
	hsplit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hsplit.rotation = 0.0
	outer_margin.add_child(hsplit)

	var left_spacer := Control.new()
	left_spacer.name = "FairgroundViewportWindow"
	left_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_spacer.rotation = 0.0
	hsplit.add_child(left_spacer)

	var dock_v := CenterContainer.new()
	dock_v.name = "FairEventModalVerticalCenter"
	dock_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dock_v.rotation = 0.0
	hsplit.add_child(dock_v)

	_modal_panel = PanelContainer.new()
	_modal_panel.name = "HamletFairEventModalPanel"
	_modal_panel.rotation = 0.0
	dock_v.add_child(_modal_panel)

	var col := VBoxContainer.new()
	col.name = "FairEventModalColumn"
	col.add_theme_constant_override(&"separation", 7)
	col.rotation = 0.0
	_modal_panel.add_child(col)

	_modal_eyebrow = Label.new()
	_modal_eyebrow.name = "FairEventModalEyebrow"
	_modal_eyebrow.theme_type_variation = &"SectionLabel"
	_modal_eyebrow.rotation = 0.0
	col.add_child(_modal_eyebrow)

	# 2-Feature Selector Row (Town Crier | Archery Butts)
	var chip_row := HBoxContainer.new()
	chip_row.name = "FairEventSelectorRow"
	chip_row.add_theme_constant_override(&"separation", 8)
	chip_row.rotation = 0.0
	col.add_child(chip_row)
	_modal_event_chips.clear()
	for eid_k: String in EVENT_ORDER:
		var cbtn := Button.new()
		cbtn.name = "EventChip_%s" % eid_k
		cbtn.text = String((ScreenWords.said(EVENT_DEFS[eid_k]) as Dictionary)["short_label"])
		cbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cbtn.focus_mode = Control.FOCUS_NONE
		cbtn.rotation = 0.0
		var target_eid := eid_k
		cbtn.pressed.connect(func() -> void:
			if _modal_open:
				open_event(target_eid, _active_slot_id)
		)
		chip_row.add_child(cbtn)
		_modal_event_chips[eid_k] = cbtn

	_modal_title = Label.new()
	_modal_title.name = "FairEventModalTitle"
	_modal_title.theme_type_variation = &"TitleLabel"
	_modal_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_title.rotation = 0.0
	col.add_child(_modal_title)

	_modal_subtitle = Label.new()
	_modal_subtitle.name = "FairEventModalSubtitle"
	_modal_subtitle.theme_type_variation = &"SubtitleLabel"
	_modal_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_subtitle.rotation = 0.0
	col.add_child(_modal_subtitle)

	var sep1 := HSeparator.new()
	sep1.rotation = 0.0
	col.add_child(sep1)

	# Recessed live telemetry card
	var recess := PanelContainer.new()
	recess.name = "FairEventTelemetryRecess"
	recess.theme_type_variation = &"InnerRecessPanel"
	recess.rotation = 0.0
	col.add_child(recess)

	var rv := VBoxContainer.new()
	rv.name = "FairEventTelemetryColumn"
	rv.add_theme_constant_override(&"separation", 4)
	rv.rotation = 0.0
	recess.add_child(rv)

	_modal_telemetry_title = Label.new()
	_modal_telemetry_title.name = "FairEventTelemetryHeading"
	_modal_telemetry_title.theme_type_variation = &"SectionLabel"
	_modal_telemetry_title.rotation = 0.0
	rv.add_child(_modal_telemetry_title)

	_modal_telemetry_body = Label.new()
	_modal_telemetry_body.name = "FairEventTelemetryBody"
	_modal_telemetry_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_telemetry_body.rotation = 0.0
	rv.add_child(_modal_telemetry_body)

	_modal_slate_label = Label.new()
	_modal_slate_label.name = "FairEventSlateBody"
	_modal_slate_label.theme_type_variation = &"SubtitleLabel"
	_modal_slate_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_slate_label.rotation = 0.0
	rv.add_child(_modal_slate_label)

	# Live receipt feedback banner
	_modal_feedback_panel = PanelContainer.new()
	_modal_feedback_panel.name = "FairEventFeedbackBanner"
	_modal_feedback_panel.theme_type_variation = &"InnerRecessPanel"
	_modal_feedback_panel.rotation = 0.0
	col.add_child(_modal_feedback_panel)

	_modal_feedback_label = Label.new()
	_modal_feedback_label.name = "FairEventFeedbackLabel"
	_modal_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_feedback_label.rotation = 0.0
	_modal_feedback_panel.add_child(_modal_feedback_label)

	var sep2 := HSeparator.new()
	sep2.rotation = 0.0
	col.add_child(sep2)

	var actions_hdr := Label.new()
	actions_hdr.name = "FairEventActionsHeading"
	actions_hdr.text = ScreenWords.w("hamlet.activity_stations.what_you_can_do_here")
	actions_hdr.theme_type_variation = &"SectionLabel"
	actions_hdr.rotation = 0.0
	col.add_child(actions_hdr)

	var actions_box := VBoxContainer.new()
	actions_box.name = "FairEventActionsBox"
	actions_box.add_theme_constant_override(&"separation", 5)
	actions_box.rotation = 0.0
	col.add_child(actions_box)

	_modal_action_buttons.clear()
	_modal_action_ids = ["", "", "", ""]
	for i in 4:
		var abtn := Button.new()
		abtn.name = "FairActionButton_%d" % i
		abtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		abtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		abtn.rotation = 0.0
		if i == 0:
			abtn.theme_type_variation = &"PrimaryButton"
		var idx := i
		abtn.pressed.connect(func() -> void: _on_action_button_pressed(idx))
		actions_box.add_child(abtn)
		_modal_action_buttons.append(abtn)

	var sep3 := HSeparator.new()
	sep3.rotation = 0.0
	col.add_child(sep3)

	var footer := HBoxContainer.new()
	footer.name = "FairEventModalFooter"
	footer.add_theme_constant_override(&"separation", 10)
	footer.rotation = 0.0
	col.add_child(footer)

	_modal_footer_label = Label.new()
	_modal_footer_label.name = "FairEventFooterHint"
	_modal_footer_label.theme_type_variation = &"SubtitleLabel"
	_modal_footer_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_footer_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_modal_footer_label.rotation = 0.0
	footer.add_child(_modal_footer_label)

	_modal_close_btn = Button.new()
	_modal_close_btn.name = "CloseFairEventButton"
	_modal_close_btn.text = ScreenWords.w("hamlet.activity_stations.close") + (" [%s]" % _KeyCapKit.action_text(&"menu_back") if _KeyCapKit.action_text(&"menu_back") != "" else "")
	_modal_close_btn.rotation = 0.0
	_modal_close_btn.pressed.connect(func() -> void: close_modal(true))
	footer.add_child(_modal_close_btn)

	_apply_modal_theme()


func _apply_modal_theme() -> void:
	if _modal_panel == null or not is_instance_valid(_modal_panel):
		return
	var vp := get_viewport()
	var vs := vp.get_visible_rect().size if vp != null else Vector2(1920.0, 1080.0)
	if _modal_root != null and is_instance_valid(_modal_root) and _modal_root.size.x >= 640.0 and _modal_root.size.y >= 480.0:
		vs = _modal_root.size
	var vh := int(round(vs.y)) if vs.y > 0.0 else 1080
	var compact := vh < 820
	var th := SkinLib.build_theme("hearthfolk", clampf(text_scale, 0.80, 1.35), vh)
	_modal_panel.theme = th
	_modal_panel.rotation = 0.0

	var panel_w := clampf(vs.x * 0.315, 470.0, 610.0)
	if vs.x < 1100.0:
		panel_w = minf(vs.x - 48.0, 520.0)
	_modal_panel.custom_minimum_size = Vector2(panel_w, 0.0)

	var outer_m := _modal_root.get_node_or_null("FairEventModalMargin") as MarginContainer if _modal_root != null else null
	if outer_m != null:
		outer_m.add_theme_constant_override(&"margin_top", 216 if vh >= 960 else 14)
		outer_m.add_theme_constant_override(&"margin_bottom", 24 if vh >= 960 else 14)
		outer_m.add_theme_constant_override(&"margin_left", 24 if vh >= 960 else 16)
		outer_m.add_theme_constant_override(&"margin_right", 24 if vh >= 960 else 16)

	var col := _modal_panel.get_node_or_null("FairEventModalColumn") as VBoxContainer
	if col != null:
		col.add_theme_constant_override(&"separation", 5 if compact else 8)
	var abox := col.get_node_or_null("FairEventActionsBox") as VBoxContainer if col != null else null
	if abox != null:
		abox.add_theme_constant_override(&"separation", 4 if compact else 6)

	if _modal_title != null:
		_modal_title.add_theme_font_size_override(&"font_size", 19 if compact else clampi(int(round(float(vh) * 0.024)), 20, 27))
	if _modal_subtitle != null:
		_modal_subtitle.add_theme_font_size_override(&"font_size", 12 if compact else 14)
	if _modal_telemetry_body != null:
		_modal_telemetry_body.add_theme_font_size_override(&"font_size", 13 if compact else clampi(int(round(float(vh) * 0.0158)), 14, 17))
	if _modal_slate_label != null:
		_modal_slate_label.add_theme_font_size_override(&"font_size", 12 if compact else 14)
	if _modal_feedback_label != null:
		_modal_feedback_label.add_theme_font_size_override(&"font_size", 12 if compact else 15)
	for abtn: Button in _modal_action_buttons:
		abtn.add_theme_font_size_override(&"font_size", 12 if compact else 13)
	for cid: String in _modal_event_chips.keys():
		var cb: Button = _modal_event_chips[cid]
		cb.add_theme_font_size_override(&"font_size", 11 if compact else 12)


func _is_pause_open() -> bool:
	return _pause_menu != null and is_instance_valid(_pause_menu) and bool(_pause_menu.get("visible"))


func is_modal_open() -> bool:
	return _modal_open


func get_active_event_id() -> String:
	return _active_event_id


func get_active_slot_id() -> int:
	return _active_slot_id


func get_modal_panel() -> PanelContainer:
	return _modal_panel


func get_action_buttons() -> Array[Button]:
	var out: Array[Button] = []
	for b: Button in _modal_action_buttons:
		if b != null and is_instance_valid(b) and b.visible:
			out.append(b)
	return out


func open_event(event_id: String, slot_id: int = -1) -> Dictionary:
	var key := event_id.strip_edges().to_lower()
	if not EVENT_DEFS.has(key):
		return {"ok": false, "error": "unknown_event:" + event_id}
	if _is_pause_open():
		return {"ok": false, "error": "pause_menu_open"}

	var sid := local_slot if slot_id < 0 else clampi(slot_id, 0, MAX_SLOT_ID)
	_ensure_slot(sid)

	# Mutual exclusion with WorldHud screens & Wave 7 station modal
	if _world_hud != null and is_instance_valid(_world_hud) and _world_hud.is_screens_open():
		_world_hud.close_screens()
	if _demo != null and _demo.get("hamlet_stations") != null:
		var hs: Variant = _demo.get("hamlet_stations")
		if hs != null and is_instance_valid(hs) and hs.has_method(&"is_modal_open") and bool(hs.call(&"is_modal_open")):
			hs.call(&"close_modal", false)

	var was_open := _modal_open
	_modal_open = true
	_active_event_id = key
	_active_slot_id = sid

	if _prompt_panel != null and is_instance_valid(_prompt_panel):
		_prompt_panel.visible = false
	if _modal_layer != null and is_instance_valid(_modal_layer):
		_apply_modal_theme()
		_refresh_modal()
		_modal_layer.visible = true
	if manage_mouse_mode and DisplayServer.get_name() != "headless":
		MouseCaptureOwner.hold(self, &"living_event", true)

	var audio_rec := _dispatch_verified_audio(sid, "ui_panel_open", key, "", true)
	if not was_open:
		event_modal_toggled.emit(true, key, sid)
	return {
		"ok": true,
		"event_id": key,
		"slot_id": sid,
		"audio": audio_rec,
	}


func close_modal(recapture_mouse: bool = true) -> void:
	if not _modal_open:
		return
	var prev_event := _active_event_id
	var prev_slot := _active_slot_id
	_modal_open = false
	_active_event_id = ""
	if _modal_layer != null and is_instance_valid(_modal_layer):
		_modal_layer.visible = false
	_dispatch_verified_audio(prev_slot, "ui_panel_close", prev_event, "", true)
	MouseCaptureOwner.hold(self, &"living_event", false)
	event_modal_toggled.emit(false, prev_event, prev_slot)


func _unhandled_input(event: InputEvent) -> void:
	if not _modal_open:
		return
	if event.is_action_pressed(&"menu_back") or event.is_action_pressed(&"ui_cancel"):
		close_modal(true)
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _on_action_button_pressed(idx: int) -> void:
	if not _modal_open or idx < 0 or idx >= _modal_action_ids.size():
		return
	var aid := _modal_action_ids[idx]
	if aid == "":
		return
	perform_event_action(_active_slot_id, _active_event_id, aid)


func press_action_button(idx: int) -> Dictionary:
	if not _modal_open or idx < 0 or idx >= _modal_action_buttons.size():
		return {"ok": false, "error": "button_unavailable"}
	var aid := _modal_action_ids[idx]
	var btn := _modal_action_buttons[idx]
	if btn == null or not is_instance_valid(btn) or not btn.visible or aid == "":
		return {"ok": false, "error": "button_invalid"}
	var st_before := get_slot_state(_active_slot_id)
	var before_actions := int(st_before.get("actions_taken", 0))
	btn.pressed.emit()
	var st_after := get_slot_state(_active_slot_id)
	return {
		"ok": int(st_after.get("actions_taken", 0)) > before_actions,
		"action_id": aid,
		"event_id": _active_event_id,
		"slot_id": _active_slot_id,
		"summary": String(st_after.get("last_action_summary", "")),
		"cue_id": String(st_after.get("last_cue_id", "")),
	}


# ==============================================================================
# Live Event Actions: Town Crier & Belorgard Archery Butts Fair Shoot
# ==============================================================================

func perform_event_action(
	slot_id: int,
	event_id: String,
	action_id: String,
	params: Dictionary = {}
) -> Dictionary:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	var key := event_id.strip_edges().to_lower()
	var act := action_id.strip_edges().to_lower()
	if not EVENT_DEFS.has(key):
		return {"ok": false, "error": "unknown_event:" + event_id}

	var st := _ensure_slot(sid)
	var was_muted := AudioServer.is_bus_mute(0)
	var res: Dictionary = {"ok": false, "error": "unknown_action:" + act}

	match key:
		"village_crier":
			res = _act_village_crier(sid, st, act)
		"archery_butts":
			res = _act_archery_butts(sid, st, act, params)

	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)

	if bool(res.get("ok", false)):
		st["actions_taken"] = int(st["actions_taken"]) + 1
		st["last_event_id"] = key
		st["last_action_id"] = act
		st["last_action_summary"] = String(res.get("summary", ""))
		_push_notice_for_slot(sid, String(res.get("summary", "")))
		if sid == local_slot and key == "archery_butts":
			_sync_target_arrows_visual(sid)
		if _modal_open and _active_event_id == key and _active_slot_id == sid:
			_refresh_modal()
		event_action_performed.emit(sid, key, act, res.duplicate(true))

	return res


func _act_village_crier(sid: int, st: Dictionary, act: String) -> Dictionary:
	var history_tag := ScreenWords.w("hamlet.living_events.post_fire_rebuild_season") if ignite_year >= 0 else ScreenWords.w("hamlet.living_events.autumn_harvest_fair")
	match act:
		"hear_proclamation":
			var count := int(st["proclamations_heard"]) + 1
			st["proclamations_heard"] = count
			var pid64 := PROCLAMATION_TAG | _next_proclamation_seq
			_next_proclamation_seq += 1
			var phase_txt := String(_demo.call(&"current_day_label")) if (_demo != null and _demo.has_method(&"current_day_label")) else "Market Green"  # l10n: ok (ids of the hours of the day)
			var decrees := [
				ScreenWords.w("hamlet.living_events.oyez_folk_gather_on_the_green", {"settlement_name": settlement_name, "history_tag": history_tag, "phase_txt": phase_txt, "resident_count": resident_count}),
				ScreenWords.w("hamlet.living_events.oyez_by_the_reeves_bell_across", {"building_count": building_count, "settlement_name": settlement_name}),
				ScreenWords.w("hamlet.living_events.oyez_the_harvest_alms_are", {"settlement_name": settlement_name}),
			]
			var idx := RealmRng.draw_int_range(hamlet_seed, sid * 313 + count * 41, RealmRng.STREAM_TRV_NEWS, count, 1, 0, decrees.size() - 1)
			var text := String(decrees[(count - 1 + idx) % decrees.size()])
			st["last_proclamation_id_i64"] = pid64
			st["last_proclamation_text"] = text
			var audio_rec := _dispatch_verified_audio(sid, "ui_notice_chime", "village_crier", text, false)
			return {
				"ok": true,
				"event_id": "village_crier",
				"action_id": act,
				"slot_id": sid,
				"proclamation_id_i64": pid64,
				"proclamations_heard": count,
				"proclamation": text,
				"summary": text,
				"cue_id": "ui_notice_chime",
				"audio": audio_rec,
			}

		"ask_prices_rumours":
			var rcount := int(st["rumours_asked"]) + 1
			st["rumours_asked"] = rcount
			var rumours := [
				ScreenWords.w("hamlet.living_events.word_in_upland_barley_holds_its", {"settlement_name": settlement_name}),
				ScreenWords.w("hamlet.living_events.they_say_in_that_timber_and", {"settlement_name": settlement_name}),
				ScreenWords.w("hamlet.living_events.gossip_at_the_fair_the_hunters", {"settlement_name": settlement_name}),
			]
			if ignite_year >= 0:
				rumours[0] = ScreenWords.w("hamlet.living_events.word_in_since_the_fire_everyone", {"settlement_name": settlement_name})
			var rline := String(rumours[(rcount - 1) % rumours.size()])
			st["last_rumour_text"] = rline
			var audio_rec := _dispatch_verified_audio(sid, "page_turn", "village_crier", rline, false)
			return {
				"ok": true,
				"event_id": "village_crier",
				"action_id": act,
				"slot_id": sid,
				"rumours_asked": rcount,
				"rumour": rline,
				"summary": rline,
				"cue_id": "page_turn",
				"audio": audio_rec,
			}

		"donate_charity":
			if int(st["silver_coins"]) < CHARITY_DONATION_SILVER:
				return {"ok": false, "error": "insufficient_silver", "required_silver": CHARITY_DONATION_SILVER}
			st["silver_coins"] = int(st["silver_coins"]) - CHARITY_DONATION_SILVER
			st["charity_donations_count"] = int(st["charity_donations_count"]) + 1
			st["charity_donated_silver"] = int(st["charity_donated_silver"]) + CHARITY_DONATION_SILVER
			var gw := int(st["goodwill_points"]) + CHARITY_GOODWILL_GAIN
			st["goodwill_points"] = gw
			var tier := _resolve_goodwill_tier(gw)
			st["goodwill_tier"] = tier
			var summary := ScreenWords.w("hamlet.living_events.you_put_in_the_harvest_poor_box", {"money": VoiceWords.money(CHARITY_DONATION_SILVER), "settlement_name": settlement_name, "gw": gw, "tier": tier.replace("_", " ").to_lower(), "silver_coins": VoiceWords.money(int(st["silver_coins"]))})
			var audio_rec := _dispatch_verified_audio(sid, "ui_coin_clink", "village_crier", summary, false)
			return {
				"ok": true,
				"event_id": "village_crier",
				"action_id": act,
				"slot_id": sid,
				"silver_delta": -CHARITY_DONATION_SILVER,
				"silver_after": int(st["silver_coins"]),
				"charity_donated_silver": int(st["charity_donated_silver"]),
				"goodwill_points": gw,
				"goodwill_tier": tier,
				"summary": summary,
				"cue_id": "ui_coin_clink",
				"audio": audio_rec,
			}

	return {"ok": false, "error": "unknown_crier_action:" + act}


static func _resolve_goodwill_tier(pts: int) -> String:
	for row: Dictionary in ScreenWords.said(GOODWILL_TIERS):
		if pts >= int(row["min_pts"]):
			return String(row["title"])
	return ScreenWords.w("hamlet.living_events.passing_wayfarer")


@warning_ignore("integer_division")
func _act_archery_butts(sid: int, st: Dictionary, act: String, params: Dictionary = {}) -> Dictionary:
	if act == "loose_arrow":
		var style_p := String(params.get("style", "steady")).strip_edges().to_lower()
		act = "loose_snap_arrow" if style_p == "snap" else "loose_steady_arrow"

	match act:
		"enter_fair_shoot":
			if bool(st["archery_round_active"]):
				return {"ok": false, "error": "round_already_active"}
			if bool(st["archery_round_complete"]) and not bool(st["archery_reward_claimed"]):
				return {"ok": false, "error": "claim_previous_ribbon_first"}
			if int(st["silver_coins"]) < ARCHERY_ENTRY_SILVER:
				return {"ok": false, "error": "insufficient_silver", "required_silver": ARCHERY_ENTRY_SILVER}

			st["silver_coins"] = int(st["silver_coins"]) - ARCHERY_ENTRY_SILVER
			var rseq := int(st["archery_round_seq"]) + 1
			st["archery_round_seq"] = rseq
			var widx := RealmRng.draw_int_range(
				hamlet_seed, sid * 977 + rseq * 31, RealmRng.STREAM_TRV_WEATHER, rseq, 1, 0, WIND_PROFILES.size() - 1
			)
			var wprof: Dictionary = ScreenWords.said(WIND_PROFILES[widx])
			st["archery_round_active"] = true
			st["archery_round_complete"] = false
			st["archery_reward_claimed"] = false
			st["archery_arrows_remaining"] = ARCHERY_ARROWS_PER_ROUND
			st["archery_round_score"] = 0
			st["archery_round_hits"] = 0
			st["archery_round_bullseyes"] = 0
			st["archery_wind_dkts"] = int(wprof["dkts"])
			st["archery_wind_label"] = String(wprof["label"])
			st["archery_round_shots"] = []
			var summary := ScreenWords.put(ScreenWords.w("hamlet.living_events.you_paid_s_to_shoot_three") + RealmTravelSignpost.HAMLET_PLACE_NAME + ScreenWords.w("hamlet.living_events.fair_your_purse_holds_s_the"), [
				VoiceWords.money(ARCHERY_ENTRY_SILVER), VoiceWords.money(int(st["silver_coins"])), String(wprof["label"]).to_lower()
			])
			st["archery_last_shot_summary"] = summary
			var audio_rec := _dispatch_verified_audio(sid, "ui_coin_clink", "archery_butts", summary, false)
			return {
				"ok": true,
				"event_id": "archery_butts",
				"action_id": act,
				"slot_id": sid,
				"round_seq": rseq,
				"silver_delta": -ARCHERY_ENTRY_SILVER,
				"silver_after": int(st["silver_coins"]),
				"arrows_remaining": ARCHERY_ARROWS_PER_ROUND,
				"wind_dkts": int(wprof["dkts"]),
				"wind_label": String(wprof["label"]),
				"summary": summary,
				"cue_id": "ui_coin_clink",
				"audio": audio_rec,
			}

		"loose_steady_arrow", "loose_snap_arrow":
			if not bool(st["archery_round_active"]) or int(st["archery_arrows_remaining"]) <= 0:
				return {"ok": false, "error": "no_active_shoot_round"}

			var style := "snap" if act == "loose_snap_arrow" else "steady"
			var rseq := int(st["archery_round_seq"])
			var shot_idx := ARCHERY_ARROWS_PER_ROUND - int(st["archery_arrows_remaining"]) + 1

			# Ensure quiver stocked & execute LIVE ArcheryMilitiaSim ballistic resolution!
			var m_st := archery_sim.get_slot_state(sid)
			var quiver: Dictionary = m_st.get("arrow_quiver", {}) as Dictionary
			if int(quiver.get("broadhead", 0)) <= 1:
				archery_sim.submit_command(sid, &"archery_craft_bow_and_sheaf", {
					"shire_id": _archery_shire_id,
					"weapon_kind": "hunting_selfbow",
					"arrow_kind": "broadhead",
					"string_kind": "beeswaxed_silk",
				})
			var ball := archery_sim.submit_command(sid, &"archery_shoot_ballistic_trial", {
				"shire_id": _archery_shire_id,
				"range_m": 45,
				"target_azimuth_deg": 90,
				"arrow_kind": "broadhead",
				"target_profile": "clout_butt",
			})
			if not bool(ball.get("ok", false)):
				return {"ok": false, "error": "archery_sim_failed:" + String(ball.get("error", ""))}

			var muzzle_dmps := int(ball.get("muzzle_vel_dmps", 440))
			var draw_lb_bp := int(ball.get("effective_draw_lb_bp", 5500))
			var skill_bp := int(archery_sim.get_slot_state(sid).get("archery_skill_bp", 4200))
			var wind_abs := absi(int(st["archery_wind_dkts"]))

			# Deterministic RealmRng draw steadiness & gust perturbation (zero engine RNG!)
			var draw_roll := RealmRng.draw_int_range(
				hamlet_seed, sid * 1301 + rseq * 53 + shot_idx * 19 + (7 if style == "snap" else 3),
				RealmRng.STREAM_PLR_GAMBLE, rseq, shot_idx, 0, 1000
			)
			var skill_trim := clampi((skill_bp - 4000) / 140, 0, 35)
			var spread_mm := 0
			if style == "steady":
				spread_mm = maxi(6, ((1000 - draw_roll) * 23) / 100 + wind_abs * 3 - skill_trim)
			else:
				spread_mm = maxi(4, ((1000 - draw_roll) * 34) / 100 + wind_abs * 5 - skill_trim)

			var ring_name := ScreenWords.w("hamlet.living_events.straw_rim")
			var points := 1
			var is_hit := false
			var is_bullseye := false
			if spread_mm <= 75:
				ring_name = ScreenWords.w("hamlet.living_events.gold_bullseye")
				points = 12 if style == "snap" else 10
				is_hit = true
				is_bullseye = true
			elif spread_mm <= 145:
				ring_name = ScreenWords.w("hamlet.living_events.inner_crimson")
				points = 8
				is_hit = true
			elif spread_mm <= 220:
				ring_name = ScreenWords.w("hamlet.living_events.azure_ring")
				points = 6
				is_hit = true
			elif spread_mm <= 300:
				ring_name = ScreenWords.w("hamlet.living_events.outer_ring")
				points = 4
				is_hit = true

			var shot_rec := {
				"shot_num": shot_idx,
				"style": style,
				"shot_id_i64": int(ball.get("shot_id", 0)),
				"ring": ring_name,
				"points": points,
				"offset_mm": spread_mm,
				"muzzle_vel_dmps": muzzle_dmps,
				"effective_draw_lb_bp": draw_lb_bp,
				"is_hit": is_hit,
				"is_bullseye": is_bullseye,
			}
			(st["archery_round_shots"] as Array).append(shot_rec)
			st["archery_arrows_remaining"] = int(st["archery_arrows_remaining"]) - 1
			st["archery_round_score"] = int(st["archery_round_score"]) + points
			st["archery_arrows_shot_total"] = int(st["archery_arrows_shot_total"]) + 1
			if is_hit:
				st["archery_round_hits"] = int(st["archery_round_hits"]) + 1
				st["archery_arrows_hit_total"] = int(st["archery_arrows_hit_total"]) + 1
			if is_bullseye:
				st["archery_round_bullseyes"] = int(st["archery_round_bullseyes"]) + 1
				st["archery_bullseyes_total"] = int(st["archery_bullseyes_total"]) + 1
			if int(st["archery_round_score"]) > int(st["archery_high_score"]):
				st["archery_high_score"] = int(st["archery_round_score"])

			var finished := int(st["archery_arrows_remaining"]) <= 0
			if finished:
				st["archery_round_active"] = false
				st["archery_round_complete"] = true

			var summary := ScreenWords.w("hamlet.living_events.arrow_of_3_points_points_this", {"shot_idx": int(shot_idx), "style": ScreenWords.w("hamlet.living_events.loosed_on_the_instant") if style == "snap" else ScreenWords.w("hamlet.living_events.loosed_with_care"), "ring_name": ring_name.to_lower(), "points": int(points), "archery_round_score": int(st["archery_round_score"]), "finished": ScreenWords.w("hamlet.living_events.claim_your_ribbon_2") if finished else ""})
			st["archery_last_shot_summary"] = summary
			var audio_rec := _dispatch_verified_audio(sid, "wpn_ranged_release", "archery_butts", summary, false)
			return {
				"ok": true,
				"event_id": "archery_butts",
				"action_id": act,
				"slot_id": sid,
				"shot": shot_rec,
				"archery_ballistics": ball,
				"round_score": int(st["archery_round_score"]),
				"arrows_remaining": int(st["archery_arrows_remaining"]),
				"round_complete": finished,
				"summary": summary,
				"cue_id": "wpn_ranged_release",
				"audio": audio_rec,
			}

		"claim_ribbon_purse":
			if not bool(st["archery_round_complete"]) or bool(st["archery_reward_claimed"]):
				return {"ok": false, "error": "no_completed_round_to_claim"}

			var rscore := int(st["archery_round_score"])
			var rbulls := int(st["archery_round_bullseyes"])
			var ribbon_name := ScreenWords.w("hamlet.living_events.fletchers_token")
			var purse_silver := 3
			if rscore >= 24 or rbulls >= 2:
				ribbon_name = ScreenWords.w("hamlet.living_events.gold_marksman_ribbon")
				purse_silver = 18
			elif rscore >= 16:
				ribbon_name = ScreenWords.w("hamlet.living_events.silver_yeoman_ribbon")
				purse_silver = 12
			elif rscore >= 9:
				ribbon_name = ScreenWords.w("hamlet.living_events.crimson_fair_ribbon")
				purse_silver = 7

			var rid64 := RIBBON_ID_TAG | _next_ribbon_seq
			_next_ribbon_seq += 1
			var ribbon_rec := {
				"ribbon_id": rid64,
				"title": ribbon_name,
				"score": rscore,
				"bullseyes": rbulls,
				"purse_silver": purse_silver,
				"settlement": settlement_name,
			}
			(st["archery_ribbons_won"] as Array).append(ribbon_rec)
			st["silver_coins"] = int(st["silver_coins"]) + purse_silver
			st["archery_silver_won_total"] = int(st["archery_silver_won_total"]) + purse_silver
			st["archery_rounds_completed"] = int(st["archery_rounds_completed"]) + 1
			st["archery_high_score"] = maxi(int(st["archery_high_score"]), rscore)
			st["archery_reward_claimed"] = true
			st["archery_round_complete"] = false

			# Advance live Belorgard Shire Yeoman Levy readiness via ArcheryMilitiaSim!
			var muster_res := archery_sim.submit_command(sid, &"archery_sunday_butts_muster", {
				"shire_id": _archery_shire_id,
				"action": "practice_butts",
			})
			var summary := ScreenWords.put(ScreenWords.w("hamlet.living_events.you_claimed_the_s_and_its_purse") + RealmTravelSignpost.HAMLET_PLACE_NAME + ScreenWords.w("hamlet.living_events.bowmen_drilled_beside_you"), [
				ribbon_name, VoiceWords.money(purse_silver), rscore
			])
			st["archery_last_shot_summary"] = summary
			var audio_rec := _dispatch_verified_audio(sid, "cheer", "archery_butts", summary, false)
			return {
				"ok": true,
				"event_id": "archery_butts",
				"action_id": act,
				"slot_id": sid,
				"ribbon": ribbon_rec,
				"purse_silver": purse_silver,
				"silver_after": int(st["silver_coins"]),
				"muster_result": muster_res,
				"summary": summary,
				"cue_id": "cheer",
				"audio": audio_rec,
			}

	return {"ok": false, "error": "unknown_archery_action:" + act}


# ==============================================================================
# Live Modal Refresh & HUD Readout Summary
# ==============================================================================

func _refresh_modal() -> void:
	if _modal_panel == null or not is_instance_valid(_modal_panel) or _active_event_id == "":
		return
	var def: Dictionary = ScreenWords.said(EVENT_DEFS[_active_event_id])
	var st := _ensure_slot(_active_slot_id)

	_modal_eyebrow.text = ScreenWords.w("screen.hamlet.fair_eyebrow", {"place": settlement_name, "amount": VoiceWords.money(int(st["silver_coins"]))})
	_modal_title.text = String(def["title"])
	_modal_subtitle.text = String(def["subtitle"])

	for cid: String in _modal_event_chips.keys():
		var cb: Button = _modal_event_chips[cid]
		cb.theme_type_variation = &"PrimaryButton" if cid == _active_event_id else &""

	match _active_event_id:
		"village_crier":
			var proc_s := String(st["last_proclamation_text"])
			if proc_s == "":
				proc_s = (ScreenWords.w("hamlet.living_events.ring_the_bell_below_to_hear") + RealmTravelSignpost.HAMLET_PLACE_NAME + ScreenWords.w("hamlet.living_events.fairground_proclamation"))
			var rum_s := String(st["last_rumour_text"])
			if rum_s == "":
				rum_s = ScreenWords.w("hamlet.living_events.ask_the_crier_for_highland")
			_modal_telemetry_title.text = ScreenWords.w("hamlet.living_events.the_criers_bell_and_the_poor", {"goodwill_points": int(st["goodwill_points"]), "goodwill_tier": String(st["goodwill_tier"]).replace("_", " ").to_lower()})
			_modal_telemetry_body.text = ScreenWords.w("hamlet.living_events.the_cry_the_roads", {"proc_s": proc_s, "rum_s": rum_s})
			_modal_slate_label.text = ScreenWords.w("hamlet.living_events.heard_rumours_you_gave_in", {"proclamations_heard": int(st["proclamations_heard"]), "rumours_asked": int(st["rumours_asked"]), "charity_donated_silv": VoiceWords.money(int(st["charity_donated_silver"])), "charity_donations_co": VoiceWords.count(int(st["charity_donations_count"]), "gift")})

		"archery_butts":
			var shire_d := archery_sim.get_shire(_archery_shire_id) if archery_sim != null else {}
			var levy_bp := int(shire_d.get("yeoman_levy_readiness_bp", 4600))
			var round_state := ScreenWords.w("hamlet.living_events.ready_to_enter", {"money": VoiceWords.money(ARCHERY_ENTRY_SILVER)})
			if bool(st["archery_round_active"]):
				round_state = ScreenWords.w("hamlet.living_events.shooting_left", {"archery_arrows_remai": VoiceWords.count(int(st["archery_arrows_remaining"]), "arrow")})
			elif bool(st["archery_round_complete"]) and not bool(st["archery_reward_claimed"]):
				round_state = ScreenWords.w("hamlet.living_events.round_over_claim_your_ribbon")
			var shots_arr: Array = st["archery_round_shots"] as Array
			var shot_parts: Array[String] = []
			for sv: Variant in shots_arr:
				var sd: Dictionary = sv
				shot_parts.append("#%d %s (+%d)" % [int(sd["shot_num"]), String(sd["ring"]), int(sd["points"])])
			var shots_line := ScreenWords.w("hamlet.living_events.arrows") + (", ".join(shot_parts) if not shot_parts.is_empty() else ScreenWords.w("hamlet.living_events.none_loosed_this_round"))
			_modal_telemetry_title.text = ScreenWords.w("hamlet.living_events.the_archery_butts", {"round_state": round_state})
			_modal_telemetry_body.text = ScreenWords.put(ScreenWords.w("hamlet.living_events.wind_s_this_round_d_points_your"), [
				String(st["archery_wind_label"]),
				int(st["archery_round_score"]),
				int(st["archery_high_score"]),
			]) + shots_line
			var ribbons: Array = st["archery_ribbons_won"] as Array
			_modal_slate_label.text = ScreenWords.w("hamlet.living_events.hits_of_bullseyes_ribbons_won", {"archery_arrows_hit_t": int(st["archery_arrows_hit_total"]), "archery_arrows_shot_": int(st["archery_arrows_shot_total"]), "archery_bullseyes_to": int(st["archery_bullseyes_total"]), "ribbons": ribbons.size(), "archery_silver_won_t": VoiceWords.money(int(st["archery_silver_won_total"])), "levy_bp": int(levy_bp / 100)})

	var last_sum := String(st.get("last_action_summary", ""))
	_modal_feedback_label.text = last_sum

	var acts: Array = def["actions"] as Array
	for i in _modal_action_buttons.size():
		var abtn := _modal_action_buttons[i]
		if i < acts.size():
			var ad: Dictionary = acts[i]
			_modal_action_ids[i] = String(ad["id"])
			abtn.visible = true
			abtn.text = "%s  ·  %s" % [String(ad["label"]).replace("{money}", VoiceWords.money(CHARITY_DONATION_SILVER if String(ad["id"]) == "donate_charity" else ARCHERY_ENTRY_SILVER)), String(ad["hint"])]
			if _active_event_id == "archery_butts":
				var active_r := bool(st["archery_round_active"])
				var claimable := bool(st["archery_round_complete"]) and not bool(st["archery_reward_claimed"])
				var primary_idx := 1 if active_r else (3 if claimable else 0)
				abtn.theme_type_variation = &"PrimaryButton" if i == primary_idx else &""
				if i == 0:
					abtn.disabled = active_r or claimable
				elif i == 1 or i == 2:
					abtn.disabled = not active_r
				elif i == 3:
					abtn.disabled = not claimable
			else:
				abtn.theme_type_variation = &"PrimaryButton" if i == 0 else &""
				abtn.disabled = false
		else:
			_modal_action_ids[i] = ""
			abtn.visible = false

	InputPrompt.live(_modal_footer_label, ScreenWords.raw("hamlet.living_events.fair_actions_close", {"actions_taken": int(st["actions_taken"])}))
	if ModalCard.active():
		var choices: Array = []
		for i in mini(_modal_action_buttons.size(), acts.size()):
			choices.append({"id": str(i), "text": _modal_action_buttons[i].text.get_slice("  ·  ", 0), "hint": String((acts[i] as Dictionary)["hint"]),
				"enabled": not _modal_action_buttons[i].disabled})
		var facts := ModalCard.facts_of(_modal_telemetry_body.text)
		facts.append_array(ModalCard.facts_of("\n".join(_modal_slate_label.text.split(" · ", false))) if _modal_slate_label.text.count(": ") > 1 else ModalCard.facts_of(_modal_slate_label.text))
		ModalCard.present(_modal_layer, _modal_panel, {"title": String(def["title"]), "subtitle": "%s, %s" % [settlement_name, ScreenWords.w("hamlet.living_events.the_fairground")], "body": String(def["subtitle"]),
			"facts": facts, "notice": {"title": "", "text": last_sum} if last_sum != "" and int(st["actions_taken"]) > 0 else {}, "choices": choices},
			func(id: String) -> void: _on_action_button_pressed(int(id)), func() -> void: close_modal(true))


func hud_status_summary(slot_id: int = -1) -> String:
	var sid := local_slot if slot_id < 0 else clampi(slot_id, 0, MAX_SLOT_ID)
	var st := _ensure_slot(sid)
	return ScreenWords.w("hamlet.living_events.fair_best_goodwill", {"archery_high_score": int(st["archery_high_score"]), "goodwill_points": int(st["goodwill_points"])})


func _current_tick() -> int:
	if _demo != null and _demo.has_method(&"_compute_hamlet_tick"):
		return int(_demo.call(&"_compute_hamlet_tick"))
	return 1440 * 14


func _push_notice_for_slot(slot_id: int, text: String) -> void:
	if text.strip_edges() == "" or _notice_feed == null or slot_id != local_slot:
		return
	if not _notice_feed.has_slot(slot_id):
		_notice_feed.register_slot(slot_id)
	_event_seq += 1
	_notice_feed.push_event(slot_id, "event.TechniqueLearned", {
		"event_id": (0x6F << 56) | _event_seq,
		"tick": _current_tick(),
		"now_ms": (_current_tick() + _event_seq * 6) * 1000,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"is_actor": true,
		"player_caused": true,
		"importance": 0.82,
		"toast_when_override": true,
		"text": text,
	})


# ==============================================================================
# Lossless `$i64` Persistence (`export_state_dict` / `import_state_dict`) & Digest
# ==============================================================================

func export_state_dict() -> Dictionary:
	var slots_out: Dictionary = {}
	for sid: int in active_slots():
		var sd := (_slot_states[sid] as Dictionary).duplicate(true)
		sd["slot_id_i64"] = RealmRng.to_hex64(sid)
		slots_out[str(sid)] = sd

	var raw := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"hamlet_seed": hamlet_seed,
		"settlement_name": settlement_name,
		"settlement_serial": settlement_serial,
		"settlement_id": settlement_id,
		"ignite_year": ignite_year,
		"archery_shire_id": _archery_shire_id,
		"sim_time_ms": _sim_time_ms,
		"event_seq": _event_seq,
		"next_session_seq": _next_session_seq,
		"next_ribbon_seq": _next_ribbon_seq,
		"next_proclamation_seq": _next_proclamation_seq,
		"slots": slots_out,
		"archery_sim_state": archery_sim.export_state_dict(true) if archery_sim != null else {},
	}
	return RealmRng.encode_json_safe(raw, true) as Dictionary


func import_state_dict(state: Dictionary) -> bool:
	var res := import_state_dict_checked(state)
	return bool(res.get("ok", false))


func import_state_dict_checked(state: Dictionary) -> Dictionary:
	if not (state is Dictionary):
		return {"ok": false, "error": "state_not_dict"}
	var dec := RealmRng.decode_json_safe_checked(state)
	if not bool(dec["ok"]) or not (dec["value"] is Dictionary):
		return {"ok": false, "error": "decode_failed:" + String(dec.get("error", ""))}
	var root_d: Dictionary = dec["value"]
	if String(root_d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_schema_format"}
	if int(root_d.get("schema_version", -1)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	var new_slots: Dictionary = {}
	var slots_v: Variant = root_d.get("slots", {})
	if not (slots_v is Dictionary):
		return {"ok": false, "error": "slots_not_dict"}
	for ks: Variant in (slots_v as Dictionary).keys():
		var kstr := String(ks).strip_edges()
		if not kstr.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key"}
		var sid := kstr.to_int()
		if sid < 0 or sid > MAX_SLOT_ID:
			return {"ok": false, "error": "slot_out_of_range"}
		var sv: Variant = (slots_v as Dictionary)[ks]
		if not (sv is Dictionary):
			return {"ok": false, "error": "slot_not_dict"}
		var sd := (sv as Dictionary).duplicate(true)
		var hex_chk := RealmRng.from_hex64(sd.get("slot_id_i64", ""))
		if not bool(hex_chk["ok"]) or int(hex_chk["value"]) != sid:
			return {"ok": false, "error": "slot_id_hex_mismatch"}
		sd.erase("slot_id_i64")
		_restore_slot_int_types(sd, sid)
		new_slots[sid] = sd

	var arch_d: Variant = root_d.get("archery_sim_state", {})
	var new_arch: ArcheryMilitiaSim = null
	if arch_d is Dictionary and not (arch_d as Dictionary).is_empty():
		new_arch = ArcherySimT.new(int(root_d.get("hamlet_seed", hamlet_seed)) * 100003 + 9011)
		var imp_a := new_arch.import_state_dict(arch_d as Dictionary, true)
		if not bool(imp_a.get("ok", false)):
			return {"ok": false, "error": "archery_sim_import_failed:" + String(imp_a.get("error", ""))}

	hamlet_seed = int(root_d.get("hamlet_seed", hamlet_seed))
	settlement_name = String(root_d.get("settlement_name", settlement_name))
	settlement_serial = int(root_d.get("settlement_serial", settlement_serial))
	settlement_id = int(root_d.get("settlement_id", settlement_id))
	ignite_year = int(root_d.get("ignite_year", ignite_year))
	_archery_shire_id = int(root_d.get("archery_shire_id", _archery_shire_id))
	_sim_time_ms = maxi(0, int(root_d.get("sim_time_ms", 0)))
	_event_seq = int(root_d.get("event_seq", 0))
	_next_session_seq = maxi(1, int(root_d.get("next_session_seq", 1)))
	_next_ribbon_seq = maxi(1, int(root_d.get("next_ribbon_seq", 1)))
	_next_proclamation_seq = maxi(1, int(root_d.get("next_proclamation_seq", 1)))
	_slot_states = new_slots
	if new_arch != null:
		archery_sim = new_arch

	_update_locomotion_from_time()
	_sync_visual_actor_transforms()
	_sync_target_arrows_visual(local_slot)
	if _modal_open:
		_refresh_modal()

	return {"ok": true, "slots": _slot_states.size(), "event_seq": _event_seq}


static func _restore_slot_int_types(sd: Dictionary, sid: int) -> void:
	sd["slot_id"] = sid
	for k: String in [
		"session_id_i64", "person_id", "silver_coins",
		"proclamations_heard", "last_proclamation_id_i64", "rumours_asked",
		"charity_donations_count", "charity_donated_silver", "goodwill_points",
		"archery_round_seq", "archery_arrows_remaining", "archery_round_score",
		"archery_round_hits", "archery_round_bullseyes", "archery_wind_dkts",
		"archery_arrows_shot_total", "archery_arrows_hit_total", "archery_bullseyes_total",
		"archery_high_score", "archery_silver_won_total", "archery_rounds_completed",
		"actions_taken",
	]:
		if sd.has(k):
			sd[k] = int(sd[k])
	for b_k: String in ["archery_round_active", "archery_round_complete", "archery_reward_claimed"]:
		if sd.has(b_k):
			sd[b_k] = bool(sd[b_k])
	if sd.get("archery_round_shots", null) is Array:
		for sh_v: Variant in (sd["archery_round_shots"] as Array):
			if sh_v is Dictionary:
				var shd: Dictionary = sh_v
				for sk: String in ["shot_num", "shot_id_i64", "points", "offset_mm", "muzzle_vel_dmps", "effective_draw_lb_bp"]:
					if shd.has(sk):
						shd[sk] = int(shd[sk])
	if sd.get("archery_ribbons_won", null) is Array:
		for rb_v: Variant in (sd["archery_ribbons_won"] as Array):
			if rb_v is Dictionary:
				var rbd: Dictionary = rb_v
				for rk: String in ["ribbon_id", "score", "bullseyes", "purse_silver"]:
					if rbd.has(rk):
						rbd[rk] = int(rbd[rk])
	if sd.get("audio_receipts", null) is Array:
		for ar_v: Variant in (sd["audio_receipts"] as Array):
			if ar_v is Dictionary:
				var ard: Dictionary = ar_v
				if ard.has("seq"):
					ard["seq"] = int(ard["seq"])
				if ard.has("slot_id"):
					ard["slot_id"] = int(ard["slot_id"])


func state_digest() -> String:
	return RealmRng.hash_variant(export_state_dict())
