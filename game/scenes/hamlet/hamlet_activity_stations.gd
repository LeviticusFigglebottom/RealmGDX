class_name HamletActivityStations
extends Node3D
## Wave 7 Belorgard Hamlet Live Interactive Village Stations & Hearthfolk Parchment UiSkin Modal.
##
## Mounts 4 grounded, visually unmistakable 3D voxel village stations around Belorgard Hamlet's
## village square (strictly grounded on hamlet terrain height with zero overlap against spawn,
## houses, central well, roads, or existing green props):
##   1. `hamlet_notice_board`     — Village Notice Board & Rumour Contracts (Chronicle gossip,
##                                  local harvest/wolf-bounty contracts, hamlet price causes)
##   2. `hamlet_blacksmith_anvil` — Smithy Anvil & Whetstone Bench (live `CampcraftHearthSim`
##                                  gear care: hone sword, rivet-patch armour, beeswax bowstring
##                                  with verified `clang_metal` 146-SFX MP3 audio)
##   3. `hamlet_market_stall`     — Canopied Market Stall & Grain Slate (buy/sell/inspect local
##                                  grain, timber, meat, wool & iron staples with live supply/
##                                  demand tags and verified `ui_coin_clink` 146-SFX MP3 audio)
##   4. `hamlet_wayfarer_hearth`  — Courtyard Brazier Hearth & Hitching Post (live
##                                  `CampcraftHearthSim` trail stew + `HorsemanshipStablesSim`
##                                  steed grooming & watering trough with verified `fire_hearth`
##                                  and `water_lap` 146-SFX MP3 audio)
##
## Guarantees:
##   - Canonical InputMap actions ONLY (`interact`, `menu_back`) — ZERO raw KEY_* / MOUSE_BUTTON_*.
##   - Deterministic integer/fixed-point state driven strictly by `RealmRng` — ZERO raw RNG.
##   - Strict per-slot `PlayerSlots` isolation — ZERO player singletons, ZERO cross-slot bleed.
##   - Upright Hearthfolk Parchment `UiSkin` interactive modal (`rotation == 0.0`, 3 real action
##     buttons per station), bidirectional PauseMenu mutual exclusion, lossless `$i64` persistence
##     (`export_state_dict()` / `import_state_dict()`), and ZERO leaked orphan nodes on teardown.

signal station_modal_toggled(is_open: bool, station_id: String, slot_id: int)
signal station_action_performed(slot_id: int, station_id: String, action_id: String, receipt: Dictionary)

const ModalCard := preload("res://ui/kit/modal_card.gd")
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const PropBakerT := preload("res://world/prop_baker.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const _KeyCapKit = preload("res://ui/kit/ui_keycap.gd")
const CampcraftSimT := preload("res://travel/campcraft/campcraft_hearth_sim.gd")
const HorsemanshipSimT := preload("res://travel/horsemanship/horsemanship_stables_sim.gd")

const SCHEMA_FORMAT := "realm_hamlet_activity_stations/1"
const SCHEMA_VERSION := 1
const SOUNDS_CATALOG_PATH := "res://audio/sounds.json"
const INTERACT_RADIUS_M := 4.2
## Least distance (voxels, 1/16 m) from a station's centre to the travel post: 4 m, so the hearth's apron and the
## post's arms stand about 2.5 m apart.
const POST_CLEAR_VOX := 64.0
const MAX_SLOT_ID := 254
const MAX_AUDIO_RECEIPTS := 96

## Strictly positive 64-bit domain tags (> 2^53 - 1) exercising lossless `$i64` hex serialization.
const SESSION_ID_TAG := 0x6A00000000000000
const CONTRACT_ID_TAG := 0x6B00000000000000

const STATION_ORDER: Array[String] = [
	"hamlet_notice_board",
	"hamlet_blacksmith_anvil",
	"hamlet_market_stall",
	"hamlet_wayfarer_hearth",
]

const STAPLE_ORDER: Array[String] = [
	"grain",
	"timber",
	"meat",
	"wool",
	"iron",
]

const STAPLE_SPECS := {
	"grain": {
		"label": "hamlet.activity_stations.upland_barley_grain",
		"unit": "bushel",
		"base_price": 8,
		"default_stock": 14,
		"cause_clear": "hamlet.activity_stations.full_upland_threshing_barns",
		"cause_fire": "hamlet.activity_stations.scorched_granary_eaves_push",
	},
	"timber": {
		"label": "hamlet.activity_stations.seasoned_pine_timber",
		"unit": "beam",
		"base_price": 11,
		"default_stock": 10,
		"cause_clear": "hamlet.activity_stations.ridge_woodcutters_haul_fresh",
		"cause_fire": "hamlet.activity_stations.post_fire_cottage_rebuilding",
	},
	"meat": {
		"label": "hamlet.activity_stations.smoked_upland_venison",
		"unit": "haunch",
		"base_price": 14,
		"default_stock": 7,
		"cause_clear": "hamlet.activity_stations.wolf_packs_along_the_pine_rim",
		"cause_fire": "hamlet.activity_stations.hunters_range_farther_from_the",
	},
	"wool": {
		"label": "hamlet.activity_stations.raw_hearthfolk_wool",
		"unit": "fleece",
		"base_price": 10,
		"default_stock": 12,
		"cause_clear": "hamlet.activity_stations.hillside_flocks_sheared_early",
		"cause_fire": "hamlet.activity_stations.displaced_weavers_bid_higher",
	},
	"iron": {
		"label": "hamlet.activity_stations.bog_smelted_iron_bar",
		"unit": "ingot",
		"base_price": 18,
		"default_stock": 5,
		"cause_clear": "hamlet.activity_stations.caravan_tolls_on_the_mountain",
		"cause_fire": "hamlet.activity_stations.nails_hinges_roof_brackets",
	},
}

const CONTRACT_TEMPLATES: Array[Dictionary] = [
	{
		"code": "wolf_bounty",
		"title": "hamlet.activity_stations.timber_wolf_bounty_along_the",
		"kind": "bounty",
		"reward_silver": 28,
		"objective": ("hamlet.activity_stations.drive_back_the_grey_pack" + RealmTravelSignpost.HAMLET_PLACE_NAME + "hamlet.activity_stations.s_north_pasture_and_bring"),
		"cause": "hamlet.activity_stations.sheep_losses_on_the_upland",
	},
	{
		"code": "harvest_haul",
		"title": "hamlet.activity_stations.harvest_wagon_threshing_haul",
		"kind": "harvest",
		"reward_silver": 22,
		"objective": "hamlet.activity_stations.escort_two_grain_carts_from_the",
		"cause": "hamlet.activity_stations.dry_upland_weather_opens_a",
	},
	{
		"code": "charcoal_escort",
		"title": "hamlet.activity_stations.smithy_charcoal_iron_pack_guard",
		"kind": "escort",
		"reward_silver": 34,
		"objective": "hamlet.activity_stations.guard_the_colliers_mule_train",
		"cause": "hamlet.activity_stations.low_iron_stocks_keep_hinge_and",
	},
]

const STATION_DEFS := {
	"hamlet_notice_board": {
		"title": "hamlet.activity_stations.the_notice_board",
		"short_label": "hamlet.activity_stations.notice_board",
		"prompt_verb": "hamlet.activity_stations.read_notices_contracts",
		"subtitle": "hamlet.activity_stations.harvest_tallies_wolf_bounties",
		"preferred_angle_deg": 42.0,
		"actions": [
			{"id": "inspect_gossip", "label": "hamlet.activity_stations.hear_the_gossip", "hint": "hamlet.activity_stations.what_the_village_is_saying"},
			{"id": "accept_contract", "label": "hamlet.activity_stations.take_a_job", "hint": "hamlet.activity_stations.wolves_on_the_rim_hands_wanted"},
			{"id": "check_price_causes", "label": "hamlet.activity_stations.ask_why_things_cost_what_they", "hint": "hamlet.activity_stations.somebody_always_knows"},
		],
	},
	"hamlet_blacksmith_anvil": {
		"title": "hamlet.activity_stations.the_smithy_bench",
		"short_label": "hamlet.activity_stations.smithy_anvil",
		"prompt_verb": "hamlet.activity_stations.hone_patch_gear",
		"subtitle": "hamlet.activity_stations.a_wheel_a_pot_of_warm_wax_and",
		"preferred_angle_deg": 136.0,
		"actions": [
			{"id": "hone_sword", "label": "hamlet.activity_stations.sharpen_your_sword", "hint": "hamlet.activity_stations.it_will_keep_its_edge_longer"},
			{"id": "patch_armour", "label": "hamlet.activity_stations.mend_your_armour", "hint": "hamlet.activity_stations.new_rivets_tighter_straps"},
			{"id": "wax_bowstring", "label": "hamlet.activity_stations.wax_your_bowstring", "hint": "hamlet.activity_stations.rain_will_not_slacken_it_for_a"},
		],
	},
	"hamlet_market_stall": {
		"title": "hamlet.activity_stations.the_market_stall",
		"short_label": "hamlet.activity_stations.market_stall",
		"prompt_verb": "hamlet.activity_stations.trade_local_staples",
		"subtitle": "hamlet.activity_stations.what_the_village_grows_cuts",
		"preferred_angle_deg": -138.0,
		"actions": [
			{"id": "buy_staple", "label": "hamlet.activity_stations.buy_local_staple", "hint": "hamlet.activity_stations.one_measure_from_the_stall"},
			{"id": "sell_staple", "label": "hamlet.activity_stations.sell_pack_staple", "hint": "hamlet.activity_stations.one_measure_from_your_pack"},
			{"id": "cycle_staple", "label": "hamlet.activity_stations.look_at_the_next_thing", "hint": "hamlet.activity_stations.grain_timber_meat_wool_iron"},
		],
	},
	"hamlet_wayfarer_hearth": {
		"title": "hamlet.activity_stations.the_hearth_and_the_hitching",
		"short_label": "hamlet.activity_stations.wayfarer_hearth",
		"prompt_verb": "hamlet.activity_stations.simmer_stew_tend_steed",
		"subtitle": "hamlet.activity_stations.a_kettle_on_the_coals_a_rail",
		"preferred_angle_deg": -44.0,
		"actions": [
			{"id": "brew_stew", "label": "hamlet.activity_stations.cook_and_eat", "hint": "hamlet.activity_stations.something_hot_by_the_brazier"},
			{"id": "groom_steed", "label": "hamlet.activity_stations.brush_your_horse", "hint": "hamlet.activity_stations.it_will_trust_you_the_more_for"},
			{"id": "water_steed", "label": "hamlet.activity_stations.water_your_horse", "hint": "hamlet.activity_stations.it_has_earned_it"},
		],
	},
}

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

var campcraft_sim: CampcraftHearthSim = null
var horsemanship_sim: HorsemanshipStablesSim = null

var _demo: Node = null
var _world: HamletWorld = null
var _hamlet: Dictionary = {}
var _site_data: Dictionary = {}
var _sound_bank: SoundBank = null
var _caption_strip: CaptionStrip = null
var _world_hud: WorldHudOrchestrator = null
var _pause_menu: Node = null
var _quest_log: PlayerQuestLog = null
var _notice_feed: NoticeFeed = null

var _catalog: Dictionary = {}
var _catalog_count: int = 0

var _stations: Array[Dictionary] = []
var _stations_by_id: Dictionary = {}
var _visual_nodes: Array[Node3D] = []
var _slot_states: Dictionary = {}          # slot_id (int) -> Dictionary
var _event_seq: int = 0
var _next_session_seq: int = 1
var _next_contract_seq: int = 1

var _modal_layer: CanvasLayer = null
var _modal_root: Control = null
var _modal_panel: PanelContainer = null
var _modal_eyebrow: Label = null
var _modal_title: Label = null
var _modal_subtitle: Label = null
var _modal_station_chips: Dictionary = {}  # station_id -> Button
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
var _active_station_id: String = ""
var _active_slot_id: int = 0
var _nearest_station_id: String = ""
var _nearest_distance_m: float = INF
var _pause_cb: Callable = Callable()
var _vp_resize_cb: Callable = Callable()
var _torn_down: bool = false


func _ready() -> void:
	name = "HamletActivityStations"
	_read_sounds_catalog()


func _exit_tree() -> void:
	teardown()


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
	teardown()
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
		_quest_log = demo.get("quest_log") as PlayerQuestLog
		_notice_feed = demo.get("notice_feed") as NoticeFeed
		manage_mouse_mode = DisplayServer.get_name() != "headless" and not (demo.has_method(&"is_automated_mode") and bool(demo.call(&"is_automated_mode")))
	else:
		settlement_name = String(site.get("name", ScreenWords.w("hamlet.activity_stations.belorgard")))
		settlement_serial = int(site.get("settlement_serial", 4))
		manage_mouse_mode = DisplayServer.get_name() != "headless"

	settlement_id = int(site.get("id", (3 << 56) | settlement_serial))
	building_count = (hamlet.get("placed", []) as Array).size()

	# Initialize live deterministic Campcraft & Horsemanship simulators (preserving headless mute!)
	var was_muted := AudioServer.is_bus_mute(0)
	campcraft_sim = CampcraftSimT.new(hamlet_seed * 100003 + 7001)
	horsemanship_sim = HorsemanshipSimT.new(hamlet_seed * 100003 + 7109)
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)

	register_slot(local_slot, {
		"display_name": ScreenWords.w("hamlet.activity_stations.wayfarer"),
		"mount_name": ScreenWords.w("hamlet.activity_stations.bramble"),
	})
	# The sound bank joins after the square's hearth is laid: its setup receipt ("Pitched Stone Ring Hearth
	# (net warmth ..)") is not a caption for the player (P4 ui).
	if _sound_bank != null and is_instance_valid(_sound_bank):
		campcraft_sim.attach_sound_bank(_sound_bank)
		horsemanship_sim.attach_sound_bank(_sound_bank)
	if _caption_strip != null and is_instance_valid(_caption_strip):
		campcraft_sim.attach_caption_strip(local_slot, _caption_strip)
		horsemanship_sim.attach_caption_strip(local_slot, _caption_strip)

	# Place & ground all 4 village stations around Belorgard's village square
	build_stations(world, hamlet, build_visuals)

	# Build upright Hearthfolk Parchment UiSkin modal & proximity prompt
	_build_ui()
	_connect_pause_menu(_pause_menu)

	var vp := get_viewport()
	if vp != null:
		_vp_resize_cb = Callable(self, &"_apply_modal_theme")
		if not vp.size_changed.is_connected(_vp_resize_cb):
			vp.size_changed.connect(_vp_resize_cb)

	return list_stations()


func teardown() -> void:
	if _torn_down and _visual_nodes.is_empty() and _modal_layer == null and _prompt_layer == null:
		return
	_torn_down = true
	_modal_open = false
	_active_station_id = ""
	_nearest_station_id = ""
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

	if campcraft_sim != null:
		campcraft_sim.detach_audio()
		campcraft_sim = null
	if horsemanship_sim != null:
		horsemanship_sim.detach_audio()
		horsemanship_sim = null

	for n: Node3D in _visual_nodes:
		if is_instance_valid(n):
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
	_visual_nodes.clear()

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
	_modal_station_chips.clear()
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

	_stations.clear()
	_stations_by_id.clear()
	_slot_states.clear()
	_demo = null
	_world = null
	_sound_bank = null
	_caption_strip = null
	_world_hud = null
	_pause_menu = null
	_quest_log = null
	_notice_feed = null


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
	station_id: String,
	caption_text: String = "",
	is_ui: bool = false
) -> Dictionary:
	var norm := cue_id.strip_edges().to_lower()
	var verified := has_catalog_cue(norm)
	var was_muted := AudioServer.is_bus_mute(0)
	var played_live := false
	var source_tag := "catalog"
	var resolved_name := norm
	var wpos := Vector3.ZERO
	if _stations_by_id.has(station_id):
		wpos = (_stations_by_id[station_id] as Dictionary).get("world_pos", Vector3.ZERO) as Vector3

	if _sound_bank != null and is_instance_valid(_sound_bank):
		var receipt: Dictionary
		if is_ui:
			receipt = _sound_bank.play_ui(StringName(norm), hamlet_seed, slot_id, SoundBank.BUS_SFX, 0.0, 1.0, caption_text)
		else:
			receipt = _sound_bank.play_3d(StringName(norm), wpos, SoundBank.BUS_SFX, hamlet_seed, slot_id, 1.0, 0.0, 24.0, caption_text)
		played_live = bool(receipt.get("ok", false))
		source_tag = String(receipt.get("source", "disk"))
		resolved_name = String(receipt.get("resolved_name", norm))

	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)

	_event_seq += 1
	var audio_rec := {
		"seq": _event_seq,
		"slot_id": slot_id,
		"station_id": station_id,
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

	var was_muted := AudioServer.is_bus_mute(0)
	var sess_id := SESSION_ID_TAG | _next_session_seq
	_next_session_seq += 1
	var dname := String(config.get("display_name", ScreenWords.w("hamlet.activity_stations.wayfarer_2", {"sid": sid})))
	var mount_names: Array[String] = [ScreenWords.w("hamlet.activity_stations.bramble"), ScreenWords.w("hamlet.activity_stations.rowan"), ScreenWords.w("hamlet.activity_stations.alder"), ScreenWords.w("hamlet.activity_stations.sorrel"), ScreenWords.w("hamlet.activity_stations.hawthorn")]
	var mname := String(config.get("mount_name", mount_names[sid % mount_names.size()]))

	# Register slot in live CampcraftHearthSim with village smithy supplies & ready-lit brazier hearth
	if campcraft_sim == null:
		campcraft_sim = CampcraftSimT.new(hamlet_seed * 100003 + 7001)
	if not (sid in campcraft_sim.active_slots()):
		var prev_bank: SoundBank = _sound_bank
		campcraft_sim.attach_sound_bank(null)
		campcraft_sim.register_slot(sid, {
			"person_id": int(config.get("person_id", 1000 + sid)),
			"display_name": dname,
			"biome": "highland",
			"weather": "clear",
			"blade_durability_milli": 62000,
			"blade_sharpness_milli": 920,
			"armour_durability_milli": 58000,
			"armour_strap_integrity_milli": 600,
			"whetstone_uses": 12,
			"rivet_kits": 10,
			"beeswax_cakes": 10,
			"tallow_jars": 8,
			"pantry": {
				"venison": 8,
				"boar_meat": 6,
				"barley": 10,
				"herbs": 8,
				"salt": 8,
				"honey": 6,
				"wine": 4,
				"citrus": 4,
				"mushrooms": 8,
			},
			"fuel_stock": {
				"green_wood": 4,
				"pine_deadfall": 6,
				"seasoned_oak": 10,
				"birch_charcoal": 6,
			},
		})
		campcraft_sim.pitch_shelter(sid, "stone_ring_hearth")
		campcraft_sim.ignite_fire(sid, "seasoned_oak", "flint_and_steel", 2)
		if prev_bank != null and is_instance_valid(prev_bank):
			campcraft_sim.attach_sound_bank(prev_bank)

	# Register slot in live HorsemanshipStablesSim with a slightly road-dusty Belorgard mount
	if horsemanship_sim == null:
		horsemanship_sim = HorsemanshipSimT.new(hamlet_seed * 100003 + 7109)
	if not horsemanship_sim.has_slot(sid):
		var prev_hbank: SoundBank = _sound_bank
		horsemanship_sim.attach_sound_bank(null)
		horsemanship_sim.register_slot(sid, int(config.get("person_id", 1000 + sid)), {
			"rider_name": dname,
			"post_station": ScreenWords.w("hamlet.activity_stations.courtyard_post", {"settlement_name": settlement_name}),
			"starter_breed": "rouncey_allround",
			"starter_name": mname,
			"silver_coins": 140,
			"surface": "dirt_track",
		})
		# Give the steed a brief arrival road trot so lather & stamina visibly respond to watering/grooming!
		horsemanship_sim.ride_gait(sid, 0, "canter", "dirt_track", 3)
		if prev_hbank != null and is_instance_valid(prev_hbank):
			horsemanship_sim.attach_sound_bank(prev_hbank)

	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)

	var market_stock: Dictionary = {}
	var pack_staples: Dictionary = {}
	for st_id: String in STAPLE_ORDER:
		var sp: Dictionary = ScreenWords.said(STAPLE_SPECS[st_id])
		var stock_n := int(sp["default_stock"])
		if ignite_year >= 0 and (st_id == "timber" or st_id == "iron" or st_id == "grain"):
			stock_n = maxi(2, stock_n - 4)
		market_stock[st_id] = stock_n
		pack_staples[st_id] = 2

	var slot_state := {
		"slot_id": sid,
		"session_id_i64": sess_id,
		"person_id": int(config.get("person_id", 1000 + sid)),
		"display_name": dname,
		"silver_coins": int(config.get("silver_coins", 120)),
		"selected_staple_idx": 0,
		"pack_staples": pack_staples,
		"market_stock": market_stock,
		"contracts_accepted": [],
		"next_contract_idx": 0,
		"gossip_checked_count": 0,
		"price_causes_checked_count": 0,
		"last_gossip_line": "",
		"last_price_cause_line": "",
		"trades_bought": 0,
		"trades_sold": 0,
		"stews_brewed": 0,
		"steed_grooms": 0,
		"steed_waters": 0,
		"gear_hones": 0,
		"armour_patches": 0,
		"bowstring_waxes": 0,
		"actions_taken": 0,
		"last_station_id": "",
		"last_action_id": "",
		"last_action_summary": (ScreenWords.w("hamlet.activity_stations.ready_at") + RealmTravelSignpost.HAMLET_PLACE_NAME + ScreenWords.w("hamlet.activity_stations.village_square")),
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
	if campcraft_sim != null:
		out["campcraft"] = campcraft_sim.get_slot_state(sid)
	if horsemanship_sim != null:
		var hs := horsemanship_sim.get_slot_state(sid)
		if hs.get("mounts", null) is Dictionary:
			var mraw: Dictionary = hs["mounts"]
			var mstr: Dictionary = {}
			for mid_v: Variant in hs.get("mount_order", []):
				var mid := int(mid_v)
				if mraw.has(mid):
					mstr[RealmRng.to_hex64(mid)] = (mraw[mid] as Dictionary).duplicate(true)
			hs["mounts"] = mstr
		out["horsemanship"] = hs
		out["active_mount"] = horsemanship_sim.get_mount_state(sid)
	return out


func _ensure_slot(slot_id: int) -> Dictionary:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	if not _slot_states.has(sid):
		register_slot(sid)
	return _slot_states[sid] as Dictionary


# ==============================================================================
# 4 Grounded 3D Voxel Village Stations Placement & Procedural Meshes
# ==============================================================================

func build_stations(world: HamletWorld, hamlet: Dictionary, build_visuals: bool = true) -> Array[Dictionary]:
	for n: Node3D in _visual_nodes:
		if is_instance_valid(n):
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
	_visual_nodes.clear()
	_stations.clear()
	_stations_by_id.clear()

	if world == null or hamlet.is_empty():
		return []

	var anchors: Dictionary = hamlet.get("anchors", {}) as Dictionary
	var gc: Vector3i = anchors.get("green_centre", Vector3i(world.nx / 2, 53, world.nz / 2)) as Vector3i
	var sp: Vector3i = anchors.get("spawn_road", Vector3i(gc.x, gc.y, gc.z + 64)) as Vector3i
	var spawn_v2 := Vector2(float(sp.x), float(sp.z))
	var gc_v2 := Vector2(float(gc.x), float(gc.z))
	var gc_w := world.world_pos(Vector3(float(gc.x) + 0.5, float(gc.y), float(gc.z) + 0.5))

	# Gather house/building footprints, existing green props & main road segments for zero-overlap placement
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
	var chosen_vox: Array[Vector2i] = []
	# The travel post stands by the spawn (RealmTravelWaypost3D): no station within POST_CLEAR_VOX of it, so its
	# arms read from the green (the wayfarer's hearth stood against it, lane scenes round six).
	var post_cell := RealmTravelWaypost3D.hamlet_post_cell(sp)

	for st_id: String in STATION_ORDER:
		var def: Dictionary = ScreenWords.said(STATION_DEFS[st_id])
		var pref_rad := deg_to_rad(float(def["preferred_angle_deg"]))
		var picked := _find_clear_square_spot(
			world,
			gc,
			spawn_v2,
			pref_rad,
			house_rects,
			prop_rects,
			road_segs,
			chosen_vox,
			Vector2(float(post_cell.x), float(post_cell.y))
		)
		chosen_vox.append(picked)

		var gy := world.gh(picked.x, picked.y)
		var vox_pt := Vector3i(picked.x, gy + 1, picked.y)
		var wpos := world.world_pos(Vector3(float(vox_pt.x) + 0.5, float(vox_pt.y), float(vox_pt.z) + 0.5))
		var terr_y := world.ground_y(wpos)
		if is_finite(terr_y):
			wpos.y = terr_y
		var yaw := atan2(gc_w.x - wpos.x, gc_w.z - wpos.z)

		var spawn_w := world.world_pos(Vector3(float(sp.x) + 0.5, float(sp.y), float(sp.z) + 0.5))
		var dist_spawn_m := Vector2(wpos.x - spawn_w.x, wpos.z - spawn_w.z).length()
		var min_house_vox := 9999.0
		for hr: Rect2i in house_rects:
			min_house_vox = minf(min_house_vox, _rect_distance(float(picked.x), float(picked.y), hr))
		var min_house_m := min_house_vox * HamletWorld.S

		var rec := {
			"id": st_id,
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
			"clear_of_spawn": dist_spawn_m >= 1.5,
			"clear_of_houses": min_house_m >= 0.5,
		}
		_stations.append(rec)
		_stations_by_id[st_id] = rec

		if build_visuals:
			var mesh_root := _build_station_visual(rec)
			# WS9: the ~40 boxes of a station draw as one mesh (was ~150-210 draw calls each, with shadows).
			PropBakerT.bake_owned(mesh_root, self, true, true)   # WS9b: + per held material
			add_child(mesh_root)
			_visual_nodes.append(mesh_root)

	return list_stations()


func _find_clear_square_spot(
	world: HamletWorld,
	gc: Vector3i,
	spawn_v2: Vector2,
	pref_angle_rad: float,
	house_rects: Array[Rect2i],
	prop_rects: Array[Rect2i],
	road_segs: Array,
	existing_spots: Array[Vector2i],
	post_v2: Vector2 = Vector2(-1.0e9, -1.0e9)
) -> Vector2i:
	# Candidate search radiating smoothly from preferred quadrant around Belorgard's village green.
	# Radius 44..94 vox = 2.75m..5.88m from well center (right around the open village square!).
	var radii: Array[float] = [52.0, 62.0, 44.0, 72.0, 82.0, 92.0]
	var angle_offsets_deg: Array[float] = [0.0, 12.0, -12.0, 24.0, -24.0, 36.0, -36.0, 52.0, -52.0, 70.0, -70.0, 90.0, -90.0, 120.0, -120.0, 150.0, 180.0]

	for strict_pass: int in [0, 1]:
		var road_pad := 10.0 if strict_pass == 0 else 2.0
		var prop_pad := 1.0 if strict_pass == 0 else 0.0
		for rad: float in radii:
			for off_deg: float in angle_offsets_deg:
				var ang := pref_angle_rad + deg_to_rad(off_deg)
				var cx := gc.x + roundi(cos(ang) * rad)
				var cz := gc.z + roundi(sin(ang) * rad)
				if cx < 24 or cz < 24 or cx >= world.nx - 24 or cz >= world.nz - 24:
					continue
				var p2 := Vector2(float(cx), float(cz))
				# 1. Clear of central well plaza core & player spawn point
				if p2.distance_to(Vector2(float(gc.x), float(gc.z))) < 34.0:
					continue
				if p2.distance_to(spawn_v2) < 28.0:
					continue
				if p2.distance_to(post_v2) < POST_CLEAR_VOX:
					continue
				# 2. Well spaced from already-placed stations (min 36 vox = 2.25m apart)
				var too_close_st := false
				for ex: Vector2i in existing_spots:
					if p2.distance_to(Vector2(float(ex.x), float(ex.y))) < 38.0:
						too_close_st = true
						break
				if too_close_st:
					continue
				# 3. Zero overlap with buildings / houses
				var station_box := Rect2i(cx - 12, cz - 12, 24, 24)
				var hits_house := false
				for hr: Rect2i in house_rects:
					if hr.grow(10).intersects(station_box):
						hits_house = true
						break
				if hits_house:
					continue
				# 4. Zero overlap with existing stamped green stalls / benches / signposts
				if prop_pad > 0.0:
					var hits_prop := false
					for pr: Rect2i in prop_rects:
						if pr.intersects(station_box):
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
				# 6. Flat terrain & clear headroom above ground (zero solid voxel collisions!)
				if not _terrain_patch_clear(world, cx, cz):
					continue
				return Vector2i(cx, cz)

	# Guaranteed deterministic fallback around village green edge
	var fx := clampi(gc.x + roundi(cos(pref_angle_rad) * 56.0), 24, world.nx - 24)
	var fz := clampi(gc.z + roundi(sin(pref_angle_rad) * 56.0), 24, world.nz - 24)
	return Vector2i(fx, fz)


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
# Handcrafted Voxel-Style 3D Station Mesh Builders (4 Distinct Village Silhouettes)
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


func _build_station_visual(rec: Dictionary) -> Node3D:
	var st_id := String(rec["id"])
	var root_n := Node3D.new()
	root_n.name = "Station_%s" % st_id
	root_n.position = rec["world_pos"] as Vector3
	root_n.rotation.y = float(rec["yaw"])

	var m_stone := _make_mat(Color.html("#7c766b"), 0.94)
	var m_stone_dk := _make_mat(Color.html("#59544c"), 0.95)
	var m_oak := _make_mat(Color.html("#4c331e"), 0.88)
	var m_plank := _make_mat(Color.html("#7d5836"), 0.86)
	var m_pine := _make_mat(Color.html("#a47b4a"), 0.84)
	var m_iron := _make_mat(Color.html("#2e3238"), 0.44, 0.72)
	var m_steel := _make_mat(Color.html("#737c86"), 0.30, 0.82)
	var m_brass := _make_mat(Color.html("#b48938"), 0.34, 0.65)
	var m_shingle := _make_mat(Color.html("#4a3b32"), 0.90)
	var m_parchment := _make_mat(Color.html("#ece0c3"), 0.88)
	var m_parch_alt := _make_mat(Color.html("#e1d1ad"), 0.90)
	var m_wax := _make_mat(Color.html("#982820"), 0.55)
	var m_ink := _make_mat(Color.html("#2e2620"), 0.92)
	var m_linen := _make_mat(Color.html("#ece2cc"), 0.88)
	var m_crimson := _make_mat(Color.html("#8e2c24"), 0.84)
	var m_grain := _make_mat(Color.html("#d2b46a"), 0.92)
	var m_wool := _make_mat(Color.html("#dfd8c9"), 0.95)
	var m_wool_blue := _make_mat(Color.html("#496882"), 0.92)
	var m_slate := _make_mat(Color.html("#242a2e"), 0.86)
	var m_water := _make_mat(Color.html("#327ea0"), 0.16, 0.08)
	var m_sandstone := _make_mat(Color.html("#b9ab8d"), 0.92)
	var m_ember := _make_mat(Color.html("#ff6a1a"), 0.5, 0.0, Color.html("#ff7b24"), 2.4)
	var m_flame := _make_mat(Color.html("#ffc43d"), 0.3, 0.0, Color.html("#ffbe33"), 3.0)
	var m_stew := _make_mat(Color.html("#8f4b1d"), 0.32, 0.0, Color.html("#7a3a14"), 0.45)
	var m_lantern := _make_mat(Color.html("#ffd678"), 0.25, 0.0, Color.html("#ffc658"), 2.1)

	var label_y := 2.65
	var light_pos := Vector3.ZERO
	var light_col := Color(1.0, 0.78, 0.42)
	var has_light := false

	match st_id:
		"hamlet_notice_board":
			label_y = 2.86
			# Stepped cobble plinth (slightly recessed -0.05m so corners stay flush on sloped turf)
			_add_box(root_n, Vector3(1.86, 0.24, 0.92), Vector3(0.0, 0.07, 0.0), m_stone_dk)
			_add_box(root_n, Vector3(1.64, 0.14, 0.72), Vector3(0.0, 0.22, 0.0), m_stone)
			# Twin mortised oak posts + diagonal knee braces
			for sx: float in [-0.70, 0.70]:
				_add_box(root_n, Vector3(0.18, 2.12, 0.18), Vector3(sx, 1.32, 0.0), m_oak)
				_add_box(root_n, Vector3(0.14, 0.22, 0.44), Vector3(sx, 0.36, 0.0), m_oak)
			# Framed plank backboard & cross rails
			_add_box(root_n, Vector3(1.56, 0.14, 0.22), Vector3(0.0, 2.02, 0.0), m_oak)
			_add_box(root_n, Vector3(1.56, 0.12, 0.22), Vector3(0.0, 0.92, 0.0), m_oak)
			_add_box(root_n, Vector3(1.36, 1.04, 0.10), Vector3(0.0, 1.48, 0.0), m_plank)
			# 4 distinct pinned parchment notices with crimson wax seals & ink ruling bars (front & back!)
			var notices := [
				[Vector3(-0.42, 1.66, 0.065), Vector3(0.36, 0.40, 0.025), m_parchment],
				[Vector3(0.02, 1.60, 0.068), Vector3(0.38, 0.46, 0.025), m_parch_alt],
				[Vector3(0.44, 1.68, 0.065), Vector3(0.32, 0.36, 0.025), m_parchment],
				[Vector3(-0.22, 1.18, 0.066), Vector3(0.54, 0.30, 0.025), m_parch_alt],
				[Vector3(0.36, 1.22, 0.066), Vector3(0.38, 0.34, 0.025), m_parchment],
			]
			for nt: Array in notices:
				var p: Vector3 = nt[0]
				var s: Vector3 = nt[1]
				_add_box(root_n, s, p, nt[2])
				_add_box(root_n, Vector3(0.06, 0.06, 0.032), Vector3(p.x, p.y + s.y * 0.36, p.z + 0.008), m_wax)
				_add_box(root_n, Vector3(s.x * 0.72, 0.024, 0.030), Vector3(p.x, p.y + 0.02, p.z + 0.006), m_ink)
				_add_box(root_n, Vector3(s.x * 0.58, 0.022, 0.030), Vector3(p.x - 0.02, p.y - 0.07, p.z + 0.006), m_ink)
			# Gabled shingle roof canopy + brass crest ridge
			_add_box(root_n, Vector3(1.94, 0.12, 0.54), Vector3(0.0, 2.26, 0.19), m_shingle, Vector3(22.0, 0.0, 0.0))
			_add_box(root_n, Vector3(1.94, 0.12, 0.54), Vector3(0.0, 2.26, -0.19), m_shingle, Vector3(-22.0, 0.0, 0.0))
			_add_box(root_n, Vector3(1.98, 0.12, 0.16), Vector3(0.0, 2.40, 0.0), m_oak)
			_add_box(root_n, Vector3(0.18, 0.18, 0.18), Vector3(0.0, 2.52, 0.0), m_brass)
			# Side wrought-iron lantern arm & glowing glass lantern
			_add_box(root_n, Vector3(0.36, 0.06, 0.06), Vector3(0.88, 2.04, 0.06), m_iron)
			_add_box(root_n, Vector3(0.18, 0.24, 0.18), Vector3(1.02, 1.86, 0.06), m_lantern)
			_add_box(root_n, Vector3(0.22, 0.05, 0.22), Vector3(1.02, 1.99, 0.06), m_iron)
			_add_box(root_n, Vector3(0.22, 0.05, 0.22), Vector3(1.02, 1.72, 0.06), m_iron)
			has_light = true
			light_pos = Vector3(1.02, 1.86, 0.20)
			light_col = Color(1.0, 0.84, 0.50)

		"hamlet_blacksmith_anvil":
			label_y = 2.30
			# Ashlar forge work-pad flush with ground
			_add_box(root_n, Vector3(2.36, 0.18, 1.46), Vector3(0.0, 0.04, 0.0), m_stone_dk)
			_add_box(root_n, Vector3(2.20, 0.10, 1.30), Vector3(0.0, 0.12, 0.0), m_stone)
			# Heavy oak anvil block with dual forged iron hoop bands (center)
			_add_box(root_n, Vector3(0.56, 0.64, 0.56), Vector3(0.0, 0.48, 0.05), m_oak)
			_add_box(root_n, Vector3(0.60, 0.07, 0.60), Vector3(0.0, 0.34, 0.05), m_iron)
			_add_box(root_n, Vector3(0.60, 0.07, 0.60), Vector3(0.0, 0.66, 0.05), m_iron)
			# Classic horned blacksmith anvil (foot, waist, flat steel face, tapered bick/horn, heel)
			_add_box(root_n, Vector3(0.50, 0.11, 0.32), Vector3(0.0, 0.86, 0.05), m_iron)
			_add_box(root_n, Vector3(0.32, 0.18, 0.22), Vector3(0.0, 0.99, 0.05), m_iron)
			_add_box(root_n, Vector3(0.66, 0.14, 0.30), Vector3(-0.04, 1.14, 0.05), m_steel)
			_add_box(root_n, Vector3(0.24, 0.11, 0.20), Vector3(0.36, 1.15, 0.05), m_steel)
			_add_box(root_n, Vector3(0.18, 0.07, 0.12), Vector3(0.52, 1.16, 0.05), m_steel)
			_add_box(root_n, Vector3(0.20, 0.10, 0.24), Vector3(-0.44, 1.14, 0.05), m_iron)
			# Smith's cross-peen hammer resting atop the anvil face
			_add_box(root_n, Vector3(0.38, 0.05, 0.05), Vector3(-0.06, 1.24, 0.06), m_pine, Vector3(0.0, 18.0, 0.0))
			_add_box(root_n, Vector3(0.10, 0.09, 0.16), Vector3(0.08, 1.25, 0.02), m_iron, Vector3(0.0, 18.0, 0.0))
			# Left: Whetstone Grinding Bench (trestle frame, sandstone wheel, iron crank, water trough)
			for lx: float in [-0.94, -0.52]:
				_add_box(root_n, Vector3(0.10, 0.72, 0.10), Vector3(lx, 0.50, -0.22), m_oak)
				_add_box(root_n, Vector3(0.10, 0.72, 0.10), Vector3(lx, 0.50, 0.24), m_oak)
			_add_box(root_n, Vector3(0.58, 0.10, 0.56), Vector3(-0.73, 0.84, 0.01), m_plank)
			_add_box(root_n, Vector3(0.16, 0.44, 0.44), Vector3(-0.73, 1.06, 0.01), m_sandstone, Vector3(22.0, 0.0, 0.0))
			_add_box(root_n, Vector3(0.16, 0.44, 0.44), Vector3(-0.73, 1.06, 0.01), m_sandstone, Vector3(67.0, 0.0, 0.0))
			_add_box(root_n, Vector3(0.46, 0.05, 0.05), Vector3(-0.73, 1.06, 0.01), m_iron)
			_add_box(root_n, Vector3(0.32, 0.12, 0.34), Vector3(-0.73, 0.76, 0.01), m_water)
			# Right: Iron Coal Forge-Pot with glowing coals + weapon/tongs rack
			_add_box(root_n, Vector3(0.58, 0.66, 0.58), Vector3(0.76, 0.50, -0.04), m_stone_dk)
			_add_box(root_n, Vector3(0.64, 0.10, 0.64), Vector3(0.76, 0.84, -0.04), m_iron)
			_add_box(root_n, Vector3(0.46, 0.12, 0.46), Vector3(0.76, 0.88, -0.04), m_ember)
			_add_box(root_n, Vector3(0.24, 0.18, 0.24), Vector3(0.76, 0.98, -0.04), m_flame)
			# Upright timber tool rack behind anvil holding a steel broadsword blade & brass wax pot
			_add_box(root_n, Vector3(0.10, 1.38, 0.10), Vector3(-0.34, 0.84, -0.46), m_oak)
			_add_box(root_n, Vector3(0.10, 1.38, 0.10), Vector3(0.34, 0.84, -0.46), m_oak)
			_add_box(root_n, Vector3(0.84, 0.10, 0.12), Vector3(0.0, 1.44, -0.46), m_oak)
			_add_box(root_n, Vector3(0.08, 0.88, 0.03), Vector3(-0.12, 1.02, -0.40), m_steel)
			_add_box(root_n, Vector3(0.26, 0.05, 0.05), Vector3(-0.12, 0.62, -0.40), m_brass)
			_add_box(root_n, Vector3(0.18, 0.18, 0.18), Vector3(0.18, 0.94, -0.40), m_brass)
			has_light = true
			light_pos = Vector3(0.76, 1.24, 0.12)
			light_col = Color(1.0, 0.56, 0.22)

		"hamlet_market_stall":
			label_y = 2.98
			# Cobble stall floor mat
			_add_box(root_n, Vector3(2.58, 0.16, 1.68), Vector3(0.0, 0.03, 0.0), m_stone)
			# 4 tall corner oak posts (front higher for pitched canopy) + cross-beams
			for px: float in [-1.10, 1.10]:
				_add_box(root_n, Vector3(0.16, 2.42, 0.16), Vector3(px, 1.26, 0.64), m_oak)
				_add_box(root_n, Vector3(0.16, 2.12, 0.16), Vector3(px, 1.11, -0.64), m_oak)
				_add_box(root_n, Vector3(0.12, 0.12, 1.36), Vector3(px, 2.18, 0.0), m_oak, Vector3(-12.0, 0.0, 0.0))
			_add_box(root_n, Vector3(2.36, 0.12, 0.14), Vector3(0.0, 2.40, 0.64), m_oak)
			_add_box(root_n, Vector3(2.36, 0.12, 0.14), Vector3(0.0, 2.10, -0.64), m_oak)
			# 7-stripe crimson-madder & warm-linen pitched canopy + front scalloped valance
			for si in 7:
				var sx := -1.08 + float(si) * 0.36
				var mat_s: Material = m_crimson if (si % 2 == 0) else m_linen
				_add_box(root_n, Vector3(0.35, 0.10, 1.66), Vector3(sx, 2.34, 0.0), mat_s, Vector3(-12.0, 0.0, 0.0))
				_add_box(root_n, Vector3(0.35, 0.22, 0.06), Vector3(sx, 2.36, 0.80), mat_s)
			# Sturdy plank merchant counter
			_add_box(root_n, Vector3(2.08, 0.78, 0.64), Vector3(0.0, 0.48, 0.24), m_plank)
			_add_box(root_n, Vector3(2.20, 0.10, 0.76), Vector3(0.0, 0.90, 0.24), m_oak)
			# Wares atop counter: golden grain sacks, wool bolts, smoked meat, iron ingots
			_add_box(root_n, Vector3(0.36, 0.42, 0.32), Vector3(-0.76, 1.15, 0.22), m_grain)
			_add_box(root_n, Vector3(0.32, 0.34, 0.30), Vector3(-0.42, 1.11, 0.26), m_grain)
			_add_box(root_n, Vector3(0.36, 0.18, 0.26), Vector3(0.04, 1.04, 0.22), m_wool)
			_add_box(root_n, Vector3(0.32, 0.16, 0.24), Vector3(0.04, 1.21, 0.22), m_wool_blue)
			_add_box(root_n, Vector3(0.36, 0.06, 0.28), Vector3(0.48, 0.98, 0.24), m_pine)
			_add_box(root_n, Vector3(0.26, 0.16, 0.20), Vector3(0.48, 1.08, 0.24), m_wax)
			# Iron ingot crate + stacked pine timber logs on the sides
			_add_box(root_n, Vector3(0.34, 0.22, 0.28), Vector3(0.84, 1.06, 0.22), m_oak)
			_add_box(root_n, Vector3(0.24, 0.10, 0.18), Vector3(0.84, 1.18, 0.22), m_iron)
			for li in 3:
				_add_box(root_n, Vector3(0.56, 0.14, 0.16), Vector3(-0.78, 0.18 + float(li) * 0.14, -0.36), m_pine)
			# Hanging Chalkboard Grain Price Slate on the right front post
			_add_box(root_n, Vector3(0.46, 0.62, 0.08), Vector3(1.12, 1.54, 0.72), m_oak)
			_add_box(root_n, Vector3(0.36, 0.50, 0.10), Vector3(1.12, 1.54, 0.73), m_slate)
			for ci in 4:
				_add_box(root_n, Vector3(0.26, 0.024, 0.115), Vector3(1.12, 1.68 - float(ci) * 0.10, 0.735), m_linen)
			has_light = true
			light_pos = Vector3(0.0, 2.02, 0.56)
			light_col = Color(1.0, 0.88, 0.64)

		"hamlet_wayfarer_hearth":
			label_y = 2.48
			# Stepped stone courtyard apron
			_add_box(root_n, Vector3(2.44, 0.16, 1.52), Vector3(0.0, 0.03, 0.0), m_stone_dk)
			# Left: Ashlar fire-ring & iron brazier with glowing embers + hanging stew cauldron on tripod
			_add_box(root_n, Vector3(1.18, 0.24, 1.18), Vector3(-0.52, 0.18, 0.0), m_stone)
			_add_box(root_n, Vector3(0.86, 0.18, 0.86), Vector3(-0.52, 0.34, 0.0), m_iron)
			_add_box(root_n, Vector3(0.68, 0.14, 0.68), Vector3(-0.52, 0.44, 0.0), m_ember)
			_add_box(root_n, Vector3(0.34, 0.26, 0.34), Vector3(-0.52, 0.58, 0.0), m_flame, Vector3(0.0, 24.0, 0.0))
			_add_box(root_n, Vector3(0.20, 0.32, 0.20), Vector3(-0.46, 0.68, 0.04), m_flame)
			# 3 angled forged iron tripod legs + chain + bubbling cast-iron stew cauldron
			_add_box(root_n, Vector3(0.07, 1.56, 0.07), Vector3(-0.88, 1.00, 0.30), m_iron, Vector3(-16.0, 0.0, -18.0))
			_add_box(root_n, Vector3(0.07, 1.56, 0.07), Vector3(-0.16, 1.00, 0.30), m_iron, Vector3(-16.0, 0.0, 18.0))
			_add_box(root_n, Vector3(0.07, 1.56, 0.07), Vector3(-0.52, 1.00, -0.42), m_iron, Vector3(22.0, 0.0, 0.0))
			_add_box(root_n, Vector3(0.05, 0.52, 0.05), Vector3(-0.52, 1.44, 0.0), m_iron)
			_add_box(root_n, Vector3(0.50, 0.36, 0.50), Vector3(-0.52, 1.04, 0.0), m_iron)
			_add_box(root_n, Vector3(0.56, 0.06, 0.56), Vector3(-0.52, 1.22, 0.0), m_iron)
			_add_box(root_n, Vector3(0.42, 0.06, 0.42), Vector3(-0.52, 1.23, 0.0), m_stew)
			# Right: Oak Hitching Post & Rail + Carved Stone Watering Trough + Oat Bucket
			_add_box(root_n, Vector3(0.16, 1.18, 0.16), Vector3(0.32, 0.64, -0.34), m_oak)
			_add_box(root_n, Vector3(0.16, 1.18, 0.16), Vector3(1.12, 0.64, -0.34), m_oak)
			_add_box(root_n, Vector3(1.06, 0.12, 0.12), Vector3(0.72, 1.06, -0.34), m_oak)
			_add_box(root_n, Vector3(0.08, 0.08, 0.10), Vector3(0.52, 0.98, -0.26), m_brass)
			_add_box(root_n, Vector3(0.08, 0.08, 0.10), Vector3(0.92, 0.98, -0.26), m_brass)
			# Stone Watering Trough filled with clear blue water
			_add_box(root_n, Vector3(0.96, 0.54, 0.52), Vector3(0.72, 0.36, 0.24), m_stone)
			_add_box(root_n, Vector3(0.82, 0.10, 0.38), Vector3(0.72, 0.62, 0.24), m_water)
			# Wooden oat bucket & hay sheaf beside the trough
			_add_box(root_n, Vector3(0.28, 0.32, 0.28), Vector3(1.06, 0.26, 0.52), m_plank)
			_add_box(root_n, Vector3(0.22, 0.08, 0.22), Vector3(1.06, 0.42, 0.52), m_grain)
			has_light = true
			light_pos = Vector3(-0.52, 0.92, 0.24)
			light_col = Color(1.0, 0.64, 0.26)

	if DisplayServer.get_name() != "headless":
		if has_light:
			var glow_l := OmniLight3D.new()
			glow_l.light_color = light_col
			glow_l.light_energy = 1.65
			glow_l.omni_range = 5.4
			glow_l.omni_attenuation = 1.4
			glow_l.shadow_enabled = false
			glow_l.position = light_pos
			root_n.add_child(glow_l)

		var lbl := Label3D.new()
		lbl.name = "StationLabel3D"
		InputPrompt.live(lbl, "%s\n[@interact] %s" % [String(rec["short_label"]), String(rec["prompt_verb"])])
		lbl.font_size = 28
		lbl.pixel_size = 0.0038
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lbl.modulate = Color(0.99, 0.94, 0.82)
		lbl.outline_modulate = Color(0.09, 0.07, 0.05, 0.95)
		lbl.outline_size = 8
		lbl.position = Vector3(0.0, label_y, 0.0)
		root_n.add_child(lbl)

	return root_n


# ==============================================================================
# Station Queries & Proximity Prompt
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
	if not _stations_by_id.has(key):
		return {}
	return (_stations_by_id[key] as Dictionary).duplicate(true)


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


## The stations as InteractPick candidates (fixed things, reach INTERACT_RADIUS_M).
func pick_sites() -> Array:
	var out: Array = []
	for s: Dictionary in _stations:
		out.append({"id": "station:" + String(s["id"]), "kind": "station", "site_id": String(s["id"]),
			"short_label": String(s.get("short_label", "")), "pos": s["world_pos"] as Vector3,
			"reach": INTERACT_RADIUS_M, "fixed": true})
	return out


func get_prompt_panel() -> PanelContainer:
	return _prompt_panel


func set_prompt_suppressed(suppressed: bool) -> void:
	if _prompt_panel != null and is_instance_valid(_prompt_panel):
		if suppressed:
			_prompt_panel.visible = false
		else:
			_prompt_panel.visible = (not _modal_open and _nearest_station_id != "")


func update_proximity(world_pos: Vector3, suppressed: bool = false) -> Dictionary:
	var near := find_nearest_station(world_pos, INTERACT_RADIUS_M)
	if near.is_empty():
		_nearest_station_id = ""
		_nearest_distance_m = INF
	else:
		_nearest_station_id = String(near["id"])
		_nearest_distance_m = float(near["distance_m"])

	if _prompt_panel != null and is_instance_valid(_prompt_panel):
		var show_prompt := (not suppressed) and (not _modal_open) and (_nearest_station_id != "") and not _is_pause_open()
		_prompt_panel.visible = show_prompt
		if show_prompt and _prompt_label != null:
			_prompt_label.text = InputPrompt.fill("[@interact] %s · %s" % [String(near["short_label"]), String(near["prompt_verb"])])
	return near


func try_interact_nearest(world_pos: Vector3, slot_id: int = -1) -> Dictionary:
	var sid := local_slot if slot_id < 0 else clampi(slot_id, 0, MAX_SLOT_ID)
	if _is_pause_open():
		return {"ok": false, "error": "pause_menu_open"}
	var near := find_nearest_station(world_pos, INTERACT_RADIUS_M)
	if near.is_empty():
		return {"ok": false, "error": "no_station_in_range"}
	return open_station(String(near["id"]), sid)


# ==============================================================================
# Interactive Hearthfolk Parchment UiSkin Modal & Canonical Input Routing
# ==============================================================================

func _build_ui() -> void:
	# 1. Bottom-Center Proximity Prompt CanvasLayer
	_prompt_layer = CanvasLayer.new()
	_prompt_layer.name = "StationPromptLayer"
	_prompt_layer.layer = 16
	add_child(_prompt_layer)

	var p_wrap := Control.new()
	p_wrap.name = "PromptWrap"
	p_wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	p_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_wrap.rotation = 0.0
	_prompt_layer.add_child(p_wrap)

	_prompt_panel = PanelContainer.new()
	_prompt_panel.name = "StationPromptPanel"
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
	_prompt_label.name = "StationPromptLabel"
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_label.rotation = 0.0
	_prompt_label.add_theme_font_size_override(&"font_size", 15)
	_prompt_label.add_theme_color_override(&"font_color", Color(0.98, 0.92, 0.76))
	_prompt_panel.add_child(_prompt_label)

	# 2. Upright Hearthfolk Parchment UiSkin Modal CanvasLayer
	_modal_layer = CanvasLayer.new()
	_modal_layer.name = "HamletStationModalLayer"
	_modal_layer.layer = 36
	_modal_layer.visible = false
	add_child(_modal_layer)

	_modal_root = Control.new()
	_modal_root.name = "StationModalRoot"
	_modal_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_root.rotation = 0.0
	_modal_layer.add_child(_modal_root)

	# Soft directional vignette only — leaves the sunlit 3D village square crisp & visible on left!
	var scrim := ColorRect.new()
	scrim.name = "StationModalScrim"
	scrim.color = Color(0.06, 0.05, 0.04, 0.18)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scrim.rotation = 0.0
	_modal_root.add_child(scrim)

	var outer_margin := MarginContainer.new()
	outer_margin.name = "StationModalMargin"
	outer_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override(&"margin_left", 28)
	outer_margin.add_theme_constant_override(&"margin_right", 28)
	outer_margin.add_theme_constant_override(&"margin_top", 216)
	outer_margin.add_theme_constant_override(&"margin_bottom", 28)
	outer_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_margin.rotation = 0.0
	_modal_root.add_child(outer_margin)

	var hsplit := HBoxContainer.new()
	hsplit.name = "StationModalDockRow"
	hsplit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hsplit.rotation = 0.0
	outer_margin.add_child(hsplit)

	var left_spacer := Control.new()
	left_spacer.name = "ViewportSceneWindow"
	left_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_spacer.rotation = 0.0
	hsplit.add_child(left_spacer)

	var dock_v := CenterContainer.new()
	dock_v.name = "StationModalVerticalCenter"
	dock_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dock_v.rotation = 0.0
	hsplit.add_child(dock_v)

	_modal_panel = PanelContainer.new()
	_modal_panel.name = "HamletStationModalPanel"
	_modal_panel.rotation = 0.0
	dock_v.add_child(_modal_panel)

	var col := VBoxContainer.new()
	col.name = "StationModalColumn"
	col.add_theme_constant_override(&"separation", 9)
	col.rotation = 0.0
	_modal_panel.add_child(col)

	_modal_eyebrow = Label.new()
	_modal_eyebrow.name = "StationModalEyebrow"
	_modal_eyebrow.theme_type_variation = &"SectionLabel"
	_modal_eyebrow.rotation = 0.0
	col.add_child(_modal_eyebrow)

	# 4-Station quick indicator / selector strip (compact Cinzel chips)
	var chip_row := HBoxContainer.new()
	chip_row.name = "StationSelectorRow"
	chip_row.add_theme_constant_override(&"separation", 6)
	chip_row.rotation = 0.0
	col.add_child(chip_row)
	_modal_station_chips.clear()
	for sid_k: String in STATION_ORDER:
		var cbtn := Button.new()
		cbtn.name = "StationChip_%s" % sid_k
		cbtn.text = String((ScreenWords.said(STATION_DEFS[sid_k]) as Dictionary)["short_label"])
		cbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cbtn.focus_mode = Control.FOCUS_NONE
		cbtn.rotation = 0.0
		var target_sid := sid_k
		cbtn.pressed.connect(func() -> void:
			if _modal_open:
				open_station(target_sid, _active_slot_id)
		)
		chip_row.add_child(cbtn)
		_modal_station_chips[sid_k] = cbtn

	_modal_title = Label.new()
	_modal_title.name = "StationModalTitle"
	_modal_title.theme_type_variation = &"TitleLabel"
	_modal_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_title.rotation = 0.0
	col.add_child(_modal_title)

	_modal_subtitle = Label.new()
	_modal_subtitle.name = "StationModalSubtitle"
	_modal_subtitle.theme_type_variation = &"SubtitleLabel"
	_modal_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_subtitle.rotation = 0.0
	col.add_child(_modal_subtitle)

	var sep1 := HSeparator.new()
	sep1.rotation = 0.0
	col.add_child(sep1)

	# Recessed live telemetry card
	var recess := PanelContainer.new()
	recess.name = "StationTelemetryRecess"
	recess.theme_type_variation = &"InnerRecessPanel"
	recess.rotation = 0.0
	col.add_child(recess)

	var rv := VBoxContainer.new()
	rv.name = "StationTelemetryColumn"
	rv.add_theme_constant_override(&"separation", 5)
	rv.rotation = 0.0
	recess.add_child(rv)

	_modal_telemetry_title = Label.new()
	_modal_telemetry_title.name = "StationTelemetryHeading"
	_modal_telemetry_title.theme_type_variation = &"SectionLabel"
	_modal_telemetry_title.rotation = 0.0
	rv.add_child(_modal_telemetry_title)

	_modal_telemetry_body = Label.new()
	_modal_telemetry_body.name = "StationTelemetryBody"
	_modal_telemetry_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_telemetry_body.rotation = 0.0
	rv.add_child(_modal_telemetry_body)

	_modal_slate_label = Label.new()
	_modal_slate_label.name = "StationSlateBody"
	_modal_slate_label.theme_type_variation = &"SubtitleLabel"
	_modal_slate_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_slate_label.rotation = 0.0
	rv.add_child(_modal_slate_label)

	# Live action receipt feedback strip
	_modal_feedback_panel = PanelContainer.new()
	_modal_feedback_panel.name = "StationFeedbackBanner"
	_modal_feedback_panel.theme_type_variation = &"InnerRecessPanel"
	_modal_feedback_panel.rotation = 0.0
	col.add_child(_modal_feedback_panel)

	_modal_feedback_label = Label.new()
	_modal_feedback_label.name = "StationFeedbackLabel"
	_modal_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_feedback_label.rotation = 0.0
	_modal_feedback_panel.add_child(_modal_feedback_label)

	var sep2 := HSeparator.new()
	sep2.rotation = 0.0
	col.add_child(sep2)

	# 3 Real Interactive Action Buttons
	var actions_hdr := Label.new()
	actions_hdr.name = "StationActionsHeading"
	actions_hdr.text = ScreenWords.w("hamlet.activity_stations.what_you_can_do_here")
	actions_hdr.theme_type_variation = &"SectionLabel"
	actions_hdr.rotation = 0.0
	col.add_child(actions_hdr)

	var actions_box := VBoxContainer.new()
	actions_box.name = "StationActionsBox"
	actions_box.add_theme_constant_override(&"separation", 7)
	actions_box.rotation = 0.0
	col.add_child(actions_box)

	_modal_action_buttons.clear()
	_modal_action_ids = ["", "", ""]
	for i in 3:
		var abtn := Button.new()
		abtn.name = "ActionButton_%d" % i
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

	# Footer & Close button
	var footer := HBoxContainer.new()
	footer.name = "StationModalFooter"
	footer.add_theme_constant_override(&"separation", 12)
	footer.rotation = 0.0
	col.add_child(footer)

	_modal_footer_label = Label.new()
	_modal_footer_label.name = "StationFooterHint"
	_modal_footer_label.theme_type_variation = &"SubtitleLabel"
	_modal_footer_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_footer_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_modal_footer_label.rotation = 0.0
	footer.add_child(_modal_footer_label)

	_modal_close_btn = Button.new()
	_modal_close_btn.name = "CloseStationButton"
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
	var vh := int(round(vs.y)) if vs.y > 0.0 else 1080
	var th := SkinLib.build_theme("hearthfolk", clampf(text_scale, 0.80, 1.35), vh)
	_modal_panel.theme = th
	_modal_panel.rotation = 0.0

	var panel_w := clampf(vs.x * 0.315, 480.0, 610.0)
	if vs.x < 1100.0:
		panel_w = minf(vs.x - 64.0, 540.0)
	_modal_panel.custom_minimum_size = Vector2(panel_w, 0.0)
	var outer_m := _modal_root.get_node_or_null("StationModalMargin") as MarginContainer if _modal_root != null else null
	if outer_m != null:
		outer_m.add_theme_constant_override(&"margin_top", 224 if vh >= 960 else 28)

	# Crisp balanced typography on Hearthfolk parchment (fits cleanly inside 610px width)
	if _modal_title != null:
		_modal_title.add_theme_font_size_override(&"font_size", clampi(int(round(float(vh) * 0.025)), 20, 28))
	if _modal_telemetry_body != null:
		_modal_telemetry_body.add_theme_font_size_override(&"font_size", clampi(int(round(float(vh) * 0.0165)), 14, 18))
	if _modal_slate_label != null:
		_modal_slate_label.add_theme_font_size_override(&"font_size", clampi(int(round(float(vh) * 0.015)), 13, 16))
	if _modal_feedback_label != null:
		_modal_feedback_label.add_theme_font_size_override(&"font_size", clampi(int(round(float(vh) * 0.0155)), 14, 17))
	for abtn: Button in _modal_action_buttons:
		abtn.add_theme_font_size_override(&"font_size", 13)
	for cid: String in _modal_station_chips.keys():
		var cb: Button = _modal_station_chips[cid]
		cb.add_theme_font_size_override(&"font_size", 11)


func _is_pause_open() -> bool:
	return _pause_menu != null and is_instance_valid(_pause_menu) and bool(_pause_menu.get("visible"))


func is_modal_open() -> bool:
	return _modal_open


func get_active_station_id() -> String:
	return _active_station_id


func get_active_slot_id() -> int:
	return _active_slot_id


func get_modal_panel() -> PanelContainer:
	return _modal_panel


func get_action_buttons() -> Array[Button]:
	return _modal_action_buttons.duplicate()


func open_station(station_id: String, slot_id: int = -1) -> Dictionary:
	var key := station_id.strip_edges().to_lower()
	if not STATION_DEFS.has(key):
		return {"ok": false, "error": "unknown_station:" + station_id}
	if _is_pause_open():
		return {"ok": false, "error": "pause_menu_open"}

	var sid := local_slot if slot_id < 0 else clampi(slot_id, 0, MAX_SLOT_ID)
	_ensure_slot(sid)

	# Close WorldHud screens if open for strict modal mutual exclusion
	if _world_hud != null and is_instance_valid(_world_hud) and _world_hud.is_screens_open():
		_world_hud.close_screens()

	var was_open := _modal_open
	_modal_open = true
	_active_station_id = key
	_active_slot_id = sid

	if _prompt_panel != null and is_instance_valid(_prompt_panel):
		_prompt_panel.visible = false
	if _modal_layer != null and is_instance_valid(_modal_layer):
		_apply_modal_theme()
		_refresh_modal()
		_modal_layer.visible = true
	if manage_mouse_mode and DisplayServer.get_name() != "headless":
		MouseCaptureOwner.hold(self, &"station", true)

	var audio_rec := _dispatch_verified_audio(sid, "ui_panel_open", key, "", true)
	if not was_open:
		station_modal_toggled.emit(true, key, sid)
	return {
		"ok": true,
		"station_id": key,
		"slot_id": sid,
		"audio": audio_rec,
	}


func close_modal(recapture_mouse: bool = true) -> void:
	if not _modal_open:
		return
	var prev_station := _active_station_id
	var prev_slot := _active_slot_id
	_modal_open = false
	_active_station_id = ""
	if _modal_layer != null and is_instance_valid(_modal_layer):
		_modal_layer.visible = false
	_dispatch_verified_audio(prev_slot, "ui_panel_close", prev_station, "", true)
	MouseCaptureOwner.hold(self, &"station", false)
	station_modal_toggled.emit(false, prev_station, prev_slot)


func _unhandled_input(event: InputEvent) -> void:
	if not _modal_open:
		return
	if event.is_action_pressed(&"menu_back"):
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
	perform_station_action(_active_slot_id, _active_station_id, aid)


func press_action_button(idx: int) -> Dictionary:
	if not _modal_open or idx < 0 or idx >= _modal_action_buttons.size():
		return {"ok": false, "error": "button_unavailable"}
	var aid := _modal_action_ids[idx]
	var btn := _modal_action_buttons[idx]
	if btn == null or not is_instance_valid(btn):
		return {"ok": false, "error": "button_invalid"}
	var st_before := get_slot_state(_active_slot_id)
	var before_actions := int(st_before.get("actions_taken", 0))
	btn.pressed.emit()
	var st_after := get_slot_state(_active_slot_id)
	return {
		"ok": int(st_after.get("actions_taken", 0)) > before_actions,
		"action_id": aid,
		"station_id": _active_station_id,
		"slot_id": _active_slot_id,
		"summary": String(st_after.get("last_action_summary", "")),
		"cue_id": String(st_after.get("last_cue_id", "")),
	}


# ==============================================================================
# Live Station Actions (4 Stations x 3 Real Interactive Actions)
# ==============================================================================

func perform_station_action(
	slot_id: int,
	station_id: String,
	action_id: String,
	params: Dictionary = {}
) -> Dictionary:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	var key := station_id.strip_edges().to_lower()
	var act := action_id.strip_edges().to_lower()
	if not STATION_DEFS.has(key):
		return {"ok": false, "error": "unknown_station:" + station_id}

	var st := _ensure_slot(sid)
	var was_muted := AudioServer.is_bus_mute(0)
	var res: Dictionary = {"ok": false, "error": "unknown_action:" + act}

	match key:
		"hamlet_notice_board":
			res = _act_notice_board(sid, st, act)
		"hamlet_blacksmith_anvil":
			res = _act_blacksmith_anvil(sid, st, act)
		"hamlet_market_stall":
			res = _act_market_stall(sid, st, act, params)
		"hamlet_wayfarer_hearth":
			res = _act_wayfarer_hearth(sid, st, act)

	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)

	if bool(res.get("ok", false)):
		st["actions_taken"] = int(st["actions_taken"]) + 1
		st["last_station_id"] = key
		st["last_action_id"] = act
		st["last_action_summary"] = String(res.get("summary", ""))
		_push_notice_for_slot(sid, String(res.get("summary", "")))
		if _modal_open and _active_station_id == key and _active_slot_id == sid:
			_refresh_modal()
		station_action_performed.emit(sid, key, act, res.duplicate(true))

	return res


func _act_notice_board(sid: int, st: Dictionary, act: String) -> Dictionary:
	var history_tag := ScreenWords.w("hamlet.activity_stations.year_20_fire_recovery") if ignite_year >= 0 else ScreenWords.w("hamlet.activity_stations.calm_highland_era")
	match act:
		"inspect_gossip":
			var count := int(st["gossip_checked_count"]) + 1
			st["gossip_checked_count"] = count
			var rumours := [
				ScreenWords.w("hamlet.activity_stations.residents_lots_woodcutters", {"settlement_name": settlement_name, "resident_count": resident_count, "building_count": building_count, "history_tag": history_tag}),
				ScreenWords.w("hamlet.activity_stations.reeves_bulletin_upland_barley", {"settlement_name": settlement_name}),
				ScreenWords.w("hamlet.activity_stations.lantern_watch_note_travellers", {"settlement_name": settlement_name}),
			]
			var line := String(rumours[(count - 1) % rumours.size()])
			st["last_gossip_line"] = line
			if _quest_log != null and sid == local_slot:
				_quest_log.record_rumor(sid, {
					"rumor_id": "hamlet_gossip_%d_%d" % [sid, count],
					"settlement_id": settlement_id,
					"text": line,
				})
			var audio_rec := _dispatch_verified_audio(sid, "page_turn", "hamlet_notice_board", line, false)
			return {
				"ok": true,
				"station_id": "hamlet_notice_board",
				"action_id": act,
				"slot_id": sid,
				"gossip_count": count,
				"gossip_line": line,
				"summary": line,
				"cue_id": "page_turn",
				"audio": audio_rec,
			}

		"accept_contract":
			var cidx := int(st["next_contract_idx"])
			var tpl: Dictionary = ScreenWords.said(CONTRACT_TEMPLATES[cidx % CONTRACT_TEMPLATES.size()])
			st["next_contract_idx"] = cidx + 1
			var cid := CONTRACT_ID_TAG | _next_contract_seq
			_next_contract_seq += 1
			var contract := {
				"contract_id": cid,
				"code": String(tpl["code"]),
				"title": String(tpl["title"]),
				"kind": String(tpl["kind"]),
				"reward_silver": int(tpl["reward_silver"]),
				"objective": String(tpl["objective"]),
				"settlement": settlement_name,
				"status": "active",
			}
			var contracts: Array = st["contracts_accepted"]
			contracts.append(contract)
			if _quest_log != null and sid == local_slot:
				_quest_log.ensure_slot(sid)
				_quest_log.accept_quest(sid, {
					"quest_id": "hamlet_contract_%s_%d" % [String(tpl["code"]), _next_contract_seq],
					"situation_id": settlement_serial,
					"quest_kind": "contract",
					"situation_kind": String(tpl["kind"]),
					"settlement_id": settlement_id,
					"settlement_name": settlement_name,
					"giver_name": ScreenWords.w("hamlet.activity_stations.notice_board_2", {"settlement_name": settlement_name}),
					"state": "active",
					"state_token": "open",
					"clock": {"clock_kind": "standard", "days_remaining": 4, "urgency_tier": "calm", "stage": "active", "urgency": 0.35},
					"surfaces": {
						"title": String(tpl["title"]),
						"objective": String(tpl["objective"]),
					},
				}, _current_tick())
			var summary := ScreenWords.w("hamlet.activity_stations.you_took_on_the_work_it_pays", {"title": String(contract["title"]), "reward_silver": VoiceWords.money(int(contract["reward_silver"]))})
			var audio_rec := _dispatch_verified_audio(sid, "ui_notice_chime", "hamlet_notice_board", summary, false)
			return {
				"ok": true,
				"station_id": "hamlet_notice_board",
				"action_id": act,
				"slot_id": sid,
				"contract": contract.duplicate(true),
				"contracts_count": contracts.size(),
				"summary": summary,
				"cue_id": "ui_notice_chime",
				"audio": audio_rec,
			}

		"check_price_causes":
			var pcount := int(st["price_causes_checked_count"]) + 1
			st["price_causes_checked_count"] = pcount
			var causes: Array[String] = []
			for st_id: String in STAPLE_ORDER:
				var q := compute_staple_quote(sid, st_id)
				causes.append("%s %s (%s)" % [st_id.capitalize(), VoiceWords.money(int(q["price_silver"])), _demand_word(String(q["demand_tag"]))])
			var line := ScreenWords.w("hamlet.activity_stations.price_causes", {"settlement_name": settlement_name, "join": ", ".join(causes), "ignite_year": ScreenWords.w("hamlet.activity_stations.post_fire_reconstruction") if ignite_year >= 0 else ScreenWords.w("hamlet.activity_stations.wolf_rim_raids_raise_meat_pass")})
			st["last_price_cause_line"] = line
			var audio_rec := _dispatch_verified_audio(sid, "page_turn", "hamlet_notice_board", line, false)
			return {
				"ok": true,
				"station_id": "hamlet_notice_board",
				"action_id": act,
				"slot_id": sid,
				"price_causes_count": pcount,
				"price_cause_line": line,
				"summary": line,
				"cue_id": "page_turn",
				"audio": audio_rec,
			}

	return {"ok": false, "error": "unknown_notice_board_action:" + act}


func _act_blacksmith_anvil(sid: int, st: Dictionary, act: String) -> Dictionary:
	match act:
		"hone_sword":
			var hr := campcraft_sim.hone_blade(sid)
			if not bool(hr.get("ok", false)):
				return hr
			st["gear_hones"] = int(st["gear_hones"]) + 1
			var dur_pct := int(hr["durability_after_milli"]) / 1000
			var sharp_m := int(hr["sharpness_after_milli"])
			var summary := ScreenWords.w("hamlet.activity_stations.honed_sword_on_whetstone_blade", {"dur_pct": dur_pct, "sharp_m": int(sharp_m / 1000), "sharp_m2": "%02d" % [(sharp_m % 1000) / 10]})
			var audio_rec := _dispatch_verified_audio(sid, "clang_metal", "hamlet_blacksmith_anvil", summary, false)
			return {
				"ok": true,
				"station_id": "hamlet_blacksmith_anvil",
				"action_id": act,
				"slot_id": sid,
				"campcraft_result": hr,
				"durability_after_milli": int(hr["durability_after_milli"]),
				"sharpness_after_milli": sharp_m,
				"summary": summary,
				"cue_id": "clang_metal",
				"audio": audio_rec,
			}

		"patch_armour":
			var pr := campcraft_sim.patch_armour(sid)
			if not bool(pr.get("ok", false)):
				return pr
			st["armour_patches"] = int(st["armour_patches"]) + 1
			var arm_pct := int(pr["durability_after_milli"]) / 1000
			var strap_pct := int(pr["strap_after_milli"]) / 10
			var summary := ScreenWords.w("hamlet.activity_stations.rivet_patched_armour_on_the", {"arm_pct": arm_pct, "strap_pct": strap_pct})
			var audio_rec := _dispatch_verified_audio(sid, "clang_metal", "hamlet_blacksmith_anvil", summary, false)
			return {
				"ok": true,
				"station_id": "hamlet_blacksmith_anvil",
				"action_id": act,
				"slot_id": sid,
				"campcraft_result": pr,
				"durability_after_milli": int(pr["durability_after_milli"]),
				"strap_after_milli": int(pr["strap_after_milli"]),
				"summary": summary,
				"cue_id": "clang_metal",
				"audio": audio_rec,
			}

		"wax_bowstring":
			var wr := campcraft_sim.wax_bowstring(sid)
			if not bool(wr.get("ok", false)):
				return wr
			st["bowstring_waxes"] = int(st["bowstring_waxes"]) + 1
			var summary := ScreenWords.w("hamlet.activity_stations.beeswaxed_hemp_bowstring_at")
			var audio_rec := _dispatch_verified_audio(sid, "clang_metal", "hamlet_blacksmith_anvil", summary, false)
			return {
				"ok": true,
				"station_id": "hamlet_blacksmith_anvil",
				"action_id": act,
				"slot_id": sid,
				"campcraft_result": wr,
				"bowstring_waxed": true,
				"rain_tension_loss_milli": int(wr.get("rain_tension_loss_milli", 0)),
				"summary": summary,
				"cue_id": "clang_metal",
				"audio": audio_rec,
			}

	return {"ok": false, "error": "unknown_anvil_action:" + act}


func compute_staple_quote(slot_id: int, staple_id: String) -> Dictionary:
	var st := _ensure_slot(slot_id)
	var key := staple_id.strip_edges().to_lower()
	if not STAPLE_SPECS.has(key):
		key = "grain"
	var sp: Dictionary = ScreenWords.said(STAPLE_SPECS[key])
	var mstock: Dictionary = st["market_stock"]
	var stock := int(mstock.get(key, int(sp["default_stock"])))
	var base_p := int(sp["base_price"])
	var demand_tag := ScreenWords.w("hamlet.activity_stations.steady")
	var delta := 0
	if stock <= 4:
		demand_tag = "Scarce"  # l10n: ok (ids of a price band)
		delta = 4
	elif stock <= 7:
		demand_tag = "High Demand"  # l10n: ok (ids of a price band)
		delta = 2
	elif stock >= 14:
		demand_tag = "Surplus"  # l10n: ok (ids of a price band)
		delta = -2
	var buy_p := maxi(3, base_p + delta)
	var sell_p := maxi(2, buy_p - 2)
	var cause := String(sp["cause_fire"] if ignite_year >= 0 else sp["cause_clear"])
	var pack: Dictionary = st["pack_staples"]
	return {
		"staple": key,
		"label": String(sp["label"]),
		"unit": String(sp["unit"]),
		"stock": stock,
		"owned": int(pack.get(key, 0)),
		"price_silver": buy_p,
		"sell_silver": sell_p,
		"demand_tag": demand_tag,
		"cause": cause,
	}


func _act_market_stall(sid: int, st: Dictionary, act: String, params: Dictionary = {}) -> Dictionary:
	var sel_idx := int(st["selected_staple_idx"]) % STAPLE_ORDER.size()
	var staple_id := String(params.get("staple", STAPLE_ORDER[sel_idx])).strip_edges().to_lower()
	if not STAPLE_SPECS.has(staple_id):
		staple_id = STAPLE_ORDER[sel_idx]
	else:
		st["selected_staple_idx"] = STAPLE_ORDER.find(staple_id)

	match act:
		"buy_staple":
			var q := compute_staple_quote(sid, staple_id)
			var price := int(q["price_silver"])
			if int(q["stock"]) <= 0:
				return {"ok": false, "error": "out_of_stock"}
			if int(st["silver_coins"]) < price:
				return {"ok": false, "error": "insufficient_silver"}
			st["silver_coins"] = int(st["silver_coins"]) - price
			var mstock: Dictionary = st["market_stock"]
			var pack: Dictionary = st["pack_staples"]
			mstock[staple_id] = int(mstock[staple_id]) - 1
			pack[staple_id] = int(pack.get(staple_id, 0)) + 1
			st["trades_bought"] = int(st["trades_bought"]) + 1
			var q_after := compute_staple_quote(sid, staple_id)
			var summary := ScreenWords.w("hamlet.activity_stations.you_bought_of_for_your_purse", {"unit": _a(String(q["unit"])), "label": String(q["label"]).to_lower(), "money": VoiceWords.money(price), "silver_coins": VoiceWords.money(int(st["silver_coins"])), "label2": String(q["label"]), "demand_tag": _demand_word(String(q_after["demand_tag"]))})
			var audio_rec := _dispatch_verified_audio(sid, "ui_coin_clink", "hamlet_market_stall", summary, false)
			return {
				"ok": true,
				"station_id": "hamlet_market_stall",
				"action_id": act,
				"slot_id": sid,
				"staple": staple_id,
				"silver_delta": -price,
				"silver_after": int(st["silver_coins"]),
				"owned_after": int(pack[staple_id]),
				"stock_after": int(mstock[staple_id]),
				"demand_tag": String(q_after["demand_tag"]),
				"summary": summary,
				"cue_id": "ui_coin_clink",
				"audio": audio_rec,
			}

		"sell_staple":
			var q := compute_staple_quote(sid, staple_id)
			var sell_p := int(q["sell_silver"])
			var pack: Dictionary = st["pack_staples"]
			if int(pack.get(staple_id, 0)) <= 0:
				return {"ok": false, "error": "no_pack_staple"}
			pack[staple_id] = int(pack[staple_id]) - 1
			var mstock: Dictionary = st["market_stock"]
			mstock[staple_id] = int(mstock[staple_id]) + 1
			st["silver_coins"] = int(st["silver_coins"]) + sell_p
			st["trades_sold"] = int(st["trades_sold"]) + 1
			var q_after := compute_staple_quote(sid, staple_id)
			var summary := ScreenWords.w("hamlet.activity_stations.you_sold_of_for_your_purse", {"unit": _a(String(q["unit"])), "label": String(q["label"]).to_lower(), "money": VoiceWords.money(sell_p), "silver_coins": VoiceWords.money(int(st["silver_coins"])), "label2": String(q["label"]), "demand_tag": _demand_word(String(q_after["demand_tag"]))})
			var audio_rec := _dispatch_verified_audio(sid, "ui_coin_clink", "hamlet_market_stall", summary, false)
			return {
				"ok": true,
				"station_id": "hamlet_market_stall",
				"action_id": act,
				"slot_id": sid,
				"staple": staple_id,
				"silver_delta": sell_p,
				"silver_after": int(st["silver_coins"]),
				"owned_after": int(pack[staple_id]),
				"stock_after": int(mstock[staple_id]),
				"demand_tag": String(q_after["demand_tag"]),
				"summary": summary,
				"cue_id": "ui_coin_clink",
				"audio": audio_rec,
			}

		"cycle_staple":
			var nxt := (int(st["selected_staple_idx"]) + 1) % STAPLE_ORDER.size()
			st["selected_staple_idx"] = nxt
			var nkey := STAPLE_ORDER[nxt]
			var q := compute_staple_quote(sid, nkey)
			var summary := ScreenWords.w("hamlet.activity_stations.the_slate_shows_to_buy_to_sell", {"label": String(q["label"]).to_lower(), "price_silver": VoiceWords.money(int(q["price_silver"])), "sell_silver": VoiceWords.money(int(q["sell_silver"])), "demand_tag": _demand_word(String(q["demand_tag"]))})
			var audio_rec := _dispatch_verified_audio(sid, "page_turn", "hamlet_market_stall", summary, false)
			return {
				"ok": true,
				"station_id": "hamlet_market_stall",
				"action_id": act,
				"slot_id": sid,
				"staple": nkey,
				"quote": q,
				"summary": summary,
				"cue_id": "page_turn",
				"audio": audio_rec,
			}

	return {"ok": false, "error": "unknown_market_action:" + act}


func _act_wayfarer_hearth(sid: int, st: Dictionary, act: String) -> Dictionary:
	match act:
		"brew_stew":
			var cs := campcraft_sim.get_slot_state(sid)
			if not bool(cs.get("fire_lit", false)):
				campcraft_sim.ignite_fire(sid, "seasoned_oak", "flint_and_steel", 1)
			var recipe := "venison_pottage"
			var cook_res := campcraft_sim.cook_recipe(sid, recipe)
			if not bool(cook_res.get("ok", false)):
				recipe = "barley_ale_broth"
				cook_res = campcraft_sim.cook_recipe(sid, recipe)
			if not bool(cook_res.get("ok", false)):
				return cook_res
			var meal: Dictionary = cook_res["meal"] as Dictionary
			var eat_res := campcraft_sim.eat_meal(sid, int(meal["meal_id"]))
			st["stews_brewed"] = int(st["stews_brewed"]) + 1
			var buffs: Dictionary = eat_res.get("buffs", {}) as Dictionary
			var summary := ScreenWords.w("hamlet.activity_stations.you_cooked_and_ate_it_warms_you", {"label": String(meal["label"]).to_lower(), "quality": String(meal["quality"]).replace("_", " ").to_lower(), "stamina_buff_milli": int(int(buffs.get("stamina_buff_milli", 0)) / 10)})
			var audio_rec := _dispatch_verified_audio(sid, "fire_hearth", "hamlet_wayfarer_hearth", summary, false)
			return {
				"ok": true,
				"station_id": "hamlet_wayfarer_hearth",
				"action_id": act,
				"slot_id": sid,
				"meal": meal,
				"buffs": buffs,
				"summary": summary,
				"cue_id": "fire_hearth",
				"audio": audio_rec,
			}

		"groom_steed":
			var gr := horsemanship_sim.groom_mount(sid)
			if not bool(gr.get("ok", false)):
				return gr
			st["steed_grooms"] = int(st["steed_grooms"]) + 1
			var m := horsemanship_sim.get_mount_state(sid)
			var summary := ScreenWords.w("hamlet.activity_stations.groomed_at_the_hitching_rail", {"name": String(m.get("name", ScreenWords.w("hamlet.activity_stations.steed"))), "bond_after_milli": int(int(gr["bond_after_milli"]) / 10), "bond_tier": String(gr["bond_tier"]).replace("_", " ").capitalize(), "coat_sheen_milli": int(int(gr["coat_sheen_milli"]) / 10)})
			var audio_rec := _dispatch_verified_audio(sid, "innkeeper_polish", "hamlet_wayfarer_hearth", summary, false)
			return {
				"ok": true,
				"station_id": "hamlet_wayfarer_hearth",
				"action_id": act,
				"slot_id": sid,
				"horsemanship_result": gr,
				"bond_after_milli": int(gr["bond_after_milli"]),
				"coat_sheen_milli": int(gr["coat_sheen_milli"]),
				"summary": summary,
				"cue_id": "innkeeper_polish",
				"audio": audio_rec,
			}

		"water_steed":
			var wr := horsemanship_sim.water_mount(sid)
			if not bool(wr.get("ok", false)):
				return wr
			st["steed_waters"] = int(st["steed_waters"]) + 1
			var m := horsemanship_sim.get_mount_state(sid)
			var summary := ScreenWords.w("hamlet.activity_stations.watered_at_the_stone_trough", {"name": String(m.get("name", ScreenWords.w("hamlet.activity_stations.steed"))), "lather_before_milli": int(int(wr["lather_before_milli"]) / 10), "lather_after_milli": int(int(wr["lather_after_milli"]) / 10), "stamina_max_milli": int((int(wr["stamina_after_milli"]) * 100) / maxi(1, int(m.get("stamina_max_milli", 1000))))})
			var audio_rec := _dispatch_verified_audio(sid, "water_lap", "hamlet_wayfarer_hearth", summary, false)
			return {
				"ok": true,
				"station_id": "hamlet_wayfarer_hearth",
				"action_id": act,
				"slot_id": sid,
				"horsemanship_result": wr,
				"lather_after_milli": int(wr["lather_after_milli"]),
				"stamina_after_milli": int(wr["stamina_after_milli"]),
				"summary": summary,
				"cue_id": "water_lap",
				"audio": audio_rec,
			}

	return {"ok": false, "error": "unknown_hearth_action:" + act}


# ==============================================================================
# Live Modal Refresh & HUD Readout Summary
# ==============================================================================

func _refresh_modal() -> void:
	if _modal_panel == null or not is_instance_valid(_modal_panel) or _active_station_id == "":
		return
	var def: Dictionary = ScreenWords.said(STATION_DEFS[_active_station_id])
	var st := _ensure_slot(_active_slot_id)
	var cs := campcraft_sim.get_slot_state(_active_slot_id) if campcraft_sim != null else {}
	var m := horsemanship_sim.get_mount_state(_active_slot_id) if horsemanship_sim != null else {}

	_modal_eyebrow.text = ScreenWords.w("screen.hamlet.square_eyebrow", {"place": settlement_name, "amount": int(st["silver_coins"])})
	_modal_title.text = String(def["title"])
	_modal_subtitle.text = String(def["subtitle"])

	for cid: String in _modal_station_chips.keys():
		var cb: Button = _modal_station_chips[cid]
		cb.theme_type_variation = &"PrimaryButton" if cid == _active_station_id else &""

	match _active_station_id:
		"hamlet_notice_board":
			var contracts: Array = st["contracts_accepted"]
			var latest_c := ScreenWords.w("hamlet.activity_stations.none_yet")
			if not contracts.is_empty():
				var last_c: Dictionary = contracts[contracts.size() - 1]
				latest_c = "%s (%s, %s)" % [String(last_c["title"]), VoiceWords.money(int(last_c["reward_silver"])), String(last_c["status"]).replace("_", " ").to_lower()]
			var gossip_s := String(st["last_gossip_line"])
			if gossip_s == "":
				gossip_s = ScreenWords.w("hamlet.activity_stations.has_people_under_roofs", {"settlement_name": settlement_name, "resident_count": resident_count, "building_count": building_count})
			_modal_telemetry_title.text = ScreenWords.w("hamlet.activity_stations.news_and_work_on_the_board", {"count": VoiceWords.count(contracts.size(), "job")})
			_modal_telemetry_body.text = ScreenWords.w("hamlet.activity_stations.gossip_your_job", {"gossip_s": gossip_s, "latest_c": latest_c})
			var cause_s := String(st["last_price_cause_line"])
			_modal_slate_label.text = cause_s if cause_s != "" else ""

		"hamlet_blacksmith_anvil":
			var gear: Dictionary = cs.get("gear", {}) as Dictionary
			var sup: Dictionary = cs.get("supplies", {}) as Dictionary
			var sharp_m := int(gear.get("blade_sharpness_milli", 920))
			var wax_s := ScreenWords.w("hamlet.activity_stations.waxed_against_the_rain") if bool(gear.get("bowstring_waxed", false)) else ScreenWords.w("hamlet.activity_stations.dry_and_the_rain_will_slacken")
			_modal_telemetry_title.text = ScreenWords.w("screen.hamlet.gear_bench")
			_modal_telemetry_body.text = ScreenWords.put(
				ScreenWords.w("hamlet.activity_stations.your_sword_d_sound_edge_d_02d")
				+ ScreenWords.w("hamlet.activity_stations.your_armour_d_sound_straps_d")
				+ ScreenWords.w("hamlet.activity_stations.bowstring_s"), [
				int(gear.get("blade_durability_milli", 62000)) / 1000,
				sharp_m / 1000, "%02d" % [(sharp_m % 1000) / 10],
				int(gear.get("armour_durability_milli", 58000)) / 1000,
				int(gear.get("armour_strap_integrity_milli", 600)) / 10,
				wax_s,
			])
			_modal_slate_label.text = ScreenWords.w("screen.hamlet.gear_stock", {
				"whetstones": int(sup.get("whetstone_uses", 0)),
				"rivets": int(sup.get("rivet_kits", 0)),
				"wax": int(sup.get("beeswax_cakes", 0)),
			})

		"hamlet_market_stall":
			var sel_idx := int(st["selected_staple_idx"]) % STAPLE_ORDER.size()
			var active_s := STAPLE_ORDER[sel_idx]
			var q := compute_staple_quote(_active_slot_id, active_s)
			_modal_telemetry_title.text = ScreenWords.w("hamlet.activity_stations.the_price_slate", {"label": String(q["label"]), "demand_tag": _demand_word(String(q["demand_tag"]))})
			_modal_telemetry_body.text = ScreenWords.put(
				ScreenWords.w("hamlet.activity_stations.to_buy_s_to_sell_s_on_the_stall")
				+ ScreenWords.w("hamlet.activity_stations.why_s"), [
				VoiceWords.money(int(q["price_silver"])), VoiceWords.money(int(q["sell_silver"])), int(q["stock"]), int(q["owned"]), String(q["cause"])
			])
			var slate_parts: Array[String] = []
			for sk: String in STAPLE_ORDER:
				var sq := compute_staple_quote(_active_slot_id, sk)
				var mark := ">" if sk == active_s else ""
				slate_parts.append("%s%s %s (%d)" % [mark, sk.capitalize(), VoiceWords.money(int(sq["price_silver"])), int(sq["stock"])])
			_modal_slate_label.text = ""

		"hamlet_wayfarer_hearth":
			var th: Dictionary = cs.get("thermal", {}) as Dictionary
			var buffs: Dictionary = cs.get("buffs", {}) as Dictionary
			var meal_lbl := String(buffs.get("active_meal_recipe", "")).replace("_", " ").capitalize()
			if meal_lbl == "":
				meal_lbl = ScreenWords.w("hamlet.activity_stations.none_yet_2")
			var st_pct := (int(m.get("stamina_milli", 0)) * 100) / maxi(1, int(m.get("stamina_max_milli", 1000)))
			_modal_telemetry_title.text = ScreenWords.w("hamlet.activity_stations.the_courtyard_hearth_and_the")
			_modal_telemetry_body.text = ScreenWords.put(
				ScreenWords.w("hamlet.activity_stations.the_brazier_s_s_you_ate_s_d")
				+ ScreenWords.w("hamlet.activity_stations.s_trusts_you_d_s_d_fresh"), [
				_warmth_word(int(th.get("net_camp_temp_milli_c", 18000))),
				String(th.get("exposure_status", "cosy")).replace("_", " ").replace("cozy", "cosy").to_lower(),
				meal_lbl,
				int(buffs.get("stamina_buff_milli", 0)) / 10,
				String(m.get("name", ScreenWords.w("hamlet.activity_stations.bramble"))),
				int(m.get("bond_milli", 0)) / 10,
				String(m.get("bond_tier", "steadied")).replace("_", " ").capitalize(),
				st_pct,
				int(m.get("lather_milli", 0)) / 10,
			])
			_modal_slate_label.text = ScreenWords.w("hamlet.activity_stations.coat_stews_brushings_waterings", {"coat_sheen_milli": int(int(m.get("coat_sheen_milli", 650)) / 10), "stews_brewed": int(st["stews_brewed"]), "steed_grooms": int(st["steed_grooms"]), "steed_waters": int(st["steed_waters"])})

	var last_sum := String(st.get("last_action_summary", ""))
	_modal_feedback_label.text = last_sum

	var acts: Array = def["actions"] as Array
	for i in mini(3, acts.size()):
		var ad: Dictionary = acts[i]
		_modal_action_ids[i] = String(ad["id"])
		var btn_label := String(ad["label"])
		if _active_station_id == "hamlet_market_stall":
			var active_sk := STAPLE_ORDER[int(st["selected_staple_idx"]) % STAPLE_ORDER.size()]
			var qm := compute_staple_quote(_active_slot_id, active_sk)
			if i == 0:
				btn_label = ScreenWords.w("hamlet.activity_stations.buy_of", {"unit": _a(String(qm["unit"])), "label": String(qm["label"]).to_lower(), "price_silver": VoiceWords.money(int(qm["price_silver"]))})
			elif i == 1:
				btn_label = ScreenWords.w("hamlet.activity_stations.sell_of", {"unit": _a(String(qm["unit"])), "label": String(qm["label"]).to_lower(), "sell_silver": VoiceWords.money(int(qm["sell_silver"]))})
		_modal_action_buttons[i].text = "%s  ·  %s" % [btn_label, String(ad["hint"])]

	InputPrompt.live(_modal_footer_label, ScreenWords.raw("hamlet.activity_stations.actions_taken_close", {"actions_taken": int(st["actions_taken"])}))
	if ModalCard.active():
		var choices: Array = []
		for i in mini(3, acts.size()):
			choices.append({"id": str(i), "text": _modal_action_buttons[i].text.get_slice("  ·  ", 0), "hint": String((acts[i] as Dictionary)["hint"]),
				"enabled": not _modal_action_buttons[i].disabled})
		var facts := ModalCard.facts_of(_modal_telemetry_body.text)
		facts.append_array(ModalCard.facts_of("\n".join(_modal_slate_label.text.split(" · ", false))) if _modal_slate_label.text.count(": ") > 1 else ModalCard.facts_of(_modal_slate_label.text))
		ModalCard.present(_modal_layer, _modal_panel, {"title": String(def["title"]), "subtitle": "%s, %s" % [settlement_name, ScreenWords.w("hamlet.activity_stations.the_village_square")], "body": String(def["subtitle"]),
			"facts": facts, "notice": {"title": "", "text": last_sum} if last_sum != "" and int(st["actions_taken"]) > 0 else {}, "choices": choices},
			func(id: String) -> void: _on_action_button_pressed(int(id)), func() -> void: close_modal(true))


func hud_status_summary(slot_id: int = -1) -> String:
	var sid := local_slot if slot_id < 0 else clampi(slot_id, 0, MAX_SLOT_ID)
	var st := _ensure_slot(sid)
	var contracts_n := (st["contracts_accepted"] as Array).size()
	var cs := campcraft_sim.get_slot_state(sid) if campcraft_sim != null else {}
	var blade_pct := int((cs.get("gear", {}) as Dictionary).get("blade_durability_milli", 62000)) / 1000
	var m := horsemanship_sim.get_mount_state(sid) if horsemanship_sim != null else {}
	var bond_pct := int(m.get("bond_milli", 380)) / 10
	return ScreenWords.w("hamlet.activity_stations.stations_purse_contracts_blade", {"stations": _stations.size(), "silver_coins": VoiceWords.money(int(st["silver_coins"])), "contracts_n": int(contracts_n), "blade_pct": blade_pct, "bond_pct": bond_pct})


func _current_tick() -> int:
	if _demo != null and _demo.has_method(&"_compute_hamlet_tick"):
		return int(_demo.call(&"_compute_hamlet_tick"))
	return 1440


func _push_notice_for_slot(slot_id: int, text: String) -> void:
	if text.strip_edges() == "" or _notice_feed == null or slot_id != local_slot:
		return
	if not _notice_feed.has_slot(slot_id):
		_notice_feed.register_slot(slot_id)
	_notice_feed.push_event(slot_id, "TechniqueLearned", {
		"tick": _current_tick(),
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"is_actor": true,
		"toast_when_override": false,
		"text": text,
	})


# ==============================================================================
# Lossless `$i64` Persistence (`export_state_dict` / `import_state_dict`) & SHA-256 Digest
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
		"event_seq": _event_seq,
		"next_session_seq": _next_session_seq,
		"next_contract_seq": _next_contract_seq,
		"slots": slots_out,
		"campcraft_state": campcraft_sim.export_state_dict() if campcraft_sim != null else {},
		"horsemanship_state": horsemanship_sim.export_state_dict() if horsemanship_sim != null else {},
	}
	return RealmRng.encode_json_safe(raw, true) as Dictionary


func import_state_dict(d: Dictionary) -> void:
	import_state_dict_checked(d)


func import_state_dict_checked(d: Dictionary) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "state_not_dict"}
	var dec := RealmRng.decode_json_safe_checked(d)
	if not bool(dec["ok"]) or not (dec["value"] is Dictionary):
		return {"ok": false, "error": "decode_failed:" + String(dec.get("error", ""))}
	var root_d: Dictionary = dec["value"]
	if String(root_d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_schema_format"}

	hamlet_seed = int(root_d.get("hamlet_seed", hamlet_seed))
	# The live scene's name wins over a saved one: a save from before the hamlet had its own name says "Belorgard".
	if settlement_name.is_empty():
		settlement_name = String(root_d.get("settlement_name", settlement_name))
	settlement_serial = int(root_d.get("settlement_serial", settlement_serial))
	settlement_id = int(root_d.get("settlement_id", settlement_id))
	ignite_year = int(root_d.get("ignite_year", ignite_year))
	_event_seq = int(root_d.get("event_seq", 0))
	_next_session_seq = int(root_d.get("next_session_seq", 1))
	_next_contract_seq = int(root_d.get("next_contract_seq", 1))

	var new_slots: Dictionary = {}
	var slots_v: Variant = root_d.get("slots", {})
	if slots_v is Dictionary:
		for ks: Variant in (slots_v as Dictionary).keys():
			var kstr := String(ks).strip_edges()
			if not kstr.is_valid_int():
				return {"ok": false, "error": "invalid_slot_key"}
			var sid := kstr.to_int()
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

	_slot_states = new_slots

	var camp_d: Variant = d.get("campcraft_state", {})
	if camp_d is Dictionary and not (camp_d as Dictionary).is_empty():
		if campcraft_sim == null:
			campcraft_sim = CampcraftSimT.new(hamlet_seed * 100003 + 7001)
		var cr := campcraft_sim.import_state_dict_checked(camp_d as Dictionary)
		if not bool(cr.get("ok", false)):
			return {"ok": false, "error": "campcraft_import_failed:" + String(cr.get("error", ""))}

	var horse_d: Variant = d.get("horsemanship_state", {})
	if horse_d is Dictionary and not (horse_d as Dictionary).is_empty():
		if horsemanship_sim == null:
			horsemanship_sim = HorsemanshipSimT.new(hamlet_seed * 100003 + 7109)
		var hr := horsemanship_sim.import_state_dict_checked(horse_d as Dictionary)
		if not bool(hr.get("ok", false)):
			return {"ok": false, "error": "horsemanship_import_failed:" + String(hr.get("error", ""))}

	if _modal_open:
		_refresh_modal()

	return {"ok": true, "slots": _slot_states.size(), "event_seq": _event_seq}


static func _restore_slot_int_types(sd: Dictionary, sid: int) -> void:
	sd["slot_id"] = sid
	for ik: String in [
		"session_id_i64", "person_id", "silver_coins", "selected_staple_idx",
		"next_contract_idx", "gossip_checked_count", "price_causes_checked_count",
		"trades_bought", "trades_sold", "stews_brewed", "steed_grooms", "steed_waters",
		"gear_hones", "armour_patches", "bowstring_waxes", "actions_taken",
	]:
		sd[ik] = int(sd.get(ik, 0))
	for dict_k: String in ["pack_staples", "market_stock"]:
		if sd.get(dict_k, null) is Dictionary:
			var sub: Dictionary = sd[dict_k]
			for sk: Variant in sub.keys():
				sub[sk] = int(sub[sk])
	if sd.get("contracts_accepted", null) is Array:
		for c_v: Variant in (sd["contracts_accepted"] as Array):
			if c_v is Dictionary:
				var cd: Dictionary = c_v
				cd["contract_id"] = int(cd.get("contract_id", 0))
				cd["reward_silver"] = int(cd.get("reward_silver", 0))
	if sd.get("audio_receipts", null) is Array:
		for r_v: Variant in (sd["audio_receipts"] as Array):
			if r_v is Dictionary:
				var rd: Dictionary = r_v
				rd["seq"] = int(rd.get("seq", 0))
				rd["slot_id"] = int(rd.get("slot_id", sid))


func state_digest() -> String:
	return RealmRng.hash_variant(export_state_dict())


## Heat in words (VOICE: no degrees): the brazier is "cold", "warm", "hot".
static func _warmth_word(milli_c: int) -> String:
	var c := milli_c / 1000
	return "cold" if c < 8 else "cool" if c < 15 else "warm" if c < 30 else "hot"


static func _a(noun: String) -> String:
	return ("an " if noun.left(1).to_lower() in ["a", "e", "i", "o", "u"] else "a ") + noun


## The stall's demand tag in words: "scarce", "in demand", "plentiful", "steady".
static func _demand_word(tag: String) -> String:
	return {"Scarce": "scarce", "High Demand": ScreenWords.w("hamlet.activity_stations.in_demand"), "Surplus": "plentiful"}.get(tag, "steady")
