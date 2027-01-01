class_name RealmTravelSignpost
extends CanvasLayer
## Wave 9B — Cross-Realm Wayfarer Signpost Pill, Waypost & Carriage Route Overlay,
## and Deterministic Per-Slot Journey Itinerary Log.
##
## Features:
##   - Compact top-center Signpost Pill (`WAYPOST · <REALM> [F7]`) clear of every realm's
##     existing HUD corners (ValleyStatusCard, CalendarHud, NoticeToastBar, DungeonLauncherHud).
##   - Upright UiSkin Waypost & Carriage Route Overlay auto-switching skin register:
##       * `"hearthfolk"` parchment folio in Living Valley, Belorgard Hamlet & Sunken Flagon Inn
##       * `"dark"` iron-stone register automatically in Sunken Vault Dungeon
##   - Current Realm Banner + live per-slot Travel Log summary (leagues, journeys, visited realms).
##   - 4 Playable Realm Route Cards (2x2 grid) with register badges, road distances in leagues,
##     travel times, atmosphere notes, `HERE` current-location markers, and `DEPART FOR <REALM>` buttons.
##   - Recent Journey Itinerary Log recording every cross-realm hop with lossless `$i64` hop IDs.
##
## Guarantees:
##   - Strictly MULTIPLAYER_READY: all journey state keyed by `slot_id: int` (ZERO player singletons).
##   - Canonical InputMap actions ONLY (`open_travel`, `menu_back`, `ui_cancel`, `pause`) —
##     ZERO raw key/mouse enum literals, ZERO clash with `WorldHudOrchestrator`'s `open_map`.
##   - ZERO raw RNG, ZERO `var_to_bytes`/`store_var`; lossless `$i64` `export_state_dict()` /
##     `import_state_dict(state: Dictionary) -> bool` + deterministic `state_digest()`.
##   - 100% upright Controls (`rotation == 0.0`), responsive at 1280x720 & 1920x1080 with 0 clipping,
##     and 0-orphan teardown via `prepare_for_teardown()`.

signal travel_requested(slot_id: int, target_scene: String, opts: Dictionary)
signal overlay_opened(slot_id: int, current_scene: String, skin_id: String)
signal overlay_closed(slot_id: int, current_scene: String)
signal journey_recorded(slot_id: int, entry: Dictionary)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const _KeyCapKit = preload("res://ui/kit/ui_keycap.gd")
const Art := preload("res://ui/kit/ui_art.gd")
const PlayerText := preload("res://ui/kit/player_text.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")
const PadNav := preload("res://ui/kit/pad_nav.gd")
## The waypost folio is a docked card, never a full-screen form (docs/UI_GODOT_AUDIT_SPEC.md S23): at most this
## wide, inside the safe frame, with the world visible beside it.
const FOLIO_MAX_W := 700.0
const FOLIO_COMPACT_W := 640.0
const SCROLL_W := 14.0             # the folio's scroll bar, kept free beside its words

const SCHEMA_FORMAT := "realm_travel_signpost/1"
const SCHEMA_VERSION := 1
const MAX_SLOT_ID := 254
const MAX_LOG_ENTRIES := 32

## Strictly positive 64-bit domain tags (> 2^53 - 1) exercising lossless `$i64` persistence.
const JOURNAL_STATE_TAG := 0x6E00000000000000
const HOP_ID_TAG := 0x6F00000000000000

const ACTION_OPEN_TRAVEL := &"open_travel"
## The travel key as text writes it: the action marker (InputPrompt fills in the key or pad button bound now).
const DEFAULT_TRAVEL_HOTKEY_NAME := "[@open_travel]"

const REALM_ORDER: Array[String] = ["valley", "hamlet", "inn", "dungeon"]

## The hamlet's own name, the one field every player-visible label of the hamlet reads (travel post, waypost arms,
## place label, stations, notices, codex). The valley's town is Belorgard; the hamlet is a different place 3 leagues
## off. Save ids, the world id and the people key still use the Chronicle site's name (`hamlet_demo.settlement_name`).
## (Five lines of ui/strings/en_ui.json say the name too: rename it there as well; test_hamlet_place_name compares.)
const HAMLET_PLACE_NAME := "Halungard"  # l10n: ok (the name of a place, the same in every tongue)
const HAMLET_TITLE := HAMLET_PLACE_NAME + " Hamlet"  # l10n: ok (the name of a place)
const REALM_BIT_INDEX := {
	"valley": 0,
	"hamlet": 1,
	"inn": 2,
	"dungeon": 3,
}

const REALM_CATALOG: Array[Dictionary] = [
	{
		"id": "valley",
		"title": "travel.the_living_valley",
		"short_title": "travel.living_valley",
		"depart_label": "travel.depart_for_valley",
		"location_line": "travel.belorgard_crossroads_caravan",
		"register_badge": "travel.open_world",
		"skin_id": "hearthfolk",
		"badge_bg_light": "#6b4a1a",
		"badge_bg_dark": "#7a5822",
		"accent_light": "#7a5420",
		"accent_dark": "#d4a64e",
		"atmosphere": "travel.sunlit_meadow_commons_guild",
	},
	{
		"id": "hamlet",
		"title": HAMLET_TITLE,
		"short_title": HAMLET_PLACE_NAME,
		"depart_label": "travel.depart_for_hamlet",
		"location_line": "travel.uplands_valley_road_timber",
		"register_badge": "travel.village",
		"skin_id": "hearthfolk",
		"badge_bg_light": "#2d593b",
		"badge_bg_dark": "#356645",
		"accent_light": "#2e5c3e",
		"accent_dark": "#6bb37e",
		"atmosphere": "travel.timber_cottages_busy_market",
	},
	{
		"id": "inn",
		"title": "travel.the_sunken_flagon_inn",
		"short_title": "travel.sunken_flagon",
		"depart_label": "travel.depart_for_flagon_inn",
		"location_line": "travel.martas_taproom_warm_hearth_dice",
		"register_badge": "travel.tavern",
		"skin_id": "hearthfolk",
		"badge_bg_light": "#7f3419",
		"badge_bg_dark": "#8f4022",
		"accent_light": "#85381c",
		"accent_dark": "#df8754",
		"atmosphere": "travel.simmering_spiced_ale",
	},
	{
		"id": "dungeon",
		"title": "travel.the_sunken_vault_dungeon",
		"short_title": "travel.sunken_vault",
		"depart_label": "travel.depart_for_vault",
		"location_line": "travel.subterranean_crypt_reliquary",
		"register_badge": "travel.dark_crypt",
		"skin_id": "dark",
		"badge_bg_light": "#6e2422",
		"badge_bg_dark": "#8c302c",
		"accent_light": "#782824",
		"accent_dark": "#d66862",
		"atmosphere": "travel.torchlit_stone_vaults_ignitable",
	},
]

const ROUTE_LEG_SPECS := {
	"valley:hamlet": {"leagues": 3, "time": "travel.n_2_hrs_by_valley_road"},
	"valley:inn": {"leagues": 2, "time": "travel.n_1_hr_by_post_lane"},
	"valley:dungeon": {"leagues": 5, "time": "travel.n_4_hrs_to_barrow_descent"},
	"hamlet:inn": {"leagues": 4, "time": "travel.n_3_hrs_by_ridge_coach"},
	"hamlet:dungeon": {"leagues": 7, "time": "travel.n_5_hrs_across_upland_crag"},
	"inn:dungeon": {"leagues": 6, "time": "travel.n_4_hrs_by_lantern_road"},
}

var active_slot: int = 0
var current_scene_id: String = "valley"
var active_theme_id: String = "fantasy"
var show_travel_pill: bool = false
var allow_hotkey_toggle: bool = true
var dock_right: bool = true
var text_scale: float = 1.0
var can_open_callback: Callable = Callable()
var last_import_error: String = ""

## Per-slot isolated travel journals (`slot_id: int -> Dictionary`). ZERO singletons!
var _slot_journals: Dictionary = {}
var _hop_seq: int = 0
var _active_skin_id: String = "hearthfolk"
var _overlay_open: bool = false
var _prev_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _vp_connected: bool = false
var _torn_down: bool = false

## UI node references (all freed deterministically in `prepare_for_teardown()`).
var _ui_root: Control = null
var _pill_panel: PanelContainer = null
var _pill_btn: Button = null
var _overlay_panel: PanelContainer = null
var _folio_scroll: ScrollContainer = null
var _refit_queued := false
var _overlay_vbox: VBoxContainer = null
var _eyebrow_lbl: Label = null
var _close_btn: Button = null
var _title_lbl: Label = null
var _banner_panel: PanelContainer = null
var _banner_sb: StyleBoxFlat = null
var _banner_loc_lbl: Label = null
var _banner_stats_lbl: Label = null
var _routes_hdr_lbl: Label = null
var _routes_grid: GridContainer = null
var _route_cards: Dictionary = {}      # scene_id -> Dictionary of child widgets
var _log_panel: PanelContainer = null
var _log_sb: StyleBoxFlat = null
var _log_hdr_lbl: Label = null
var _log_visited_lbl: Label = null
var _log_entry_labels: Array[Label] = []
var _footer_lbl: Label = null


func _ready() -> void:
	name = "RealmTravelSignpost"
	add_to_group(&"back_key_takers")      # ValleyPauseMenu asks these before it opens
	layer = 24
	process_mode = Node.PROCESS_MODE_ALWAYS
	ensure_travel_input_action()
	_active_skin_id = resolve_skin_for_scene(current_scene_id)
	ensure_slot(active_slot, current_scene_id)
	_ensure_ui_built()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.connect(_on_viewport_resized)
		_vp_connected = true
	_refresh_ui()
	_apply_theme_and_layout()


func _exit_tree() -> void:
	prepare_for_teardown()


# ==============================================================================
# Static Helpers — Realm Metadata, Distances, Skin Resolution & Input Action
# ==============================================================================

## Lazily registers canonical `open_travel` InputMap action (F7) with ZERO raw key enums.
static func ensure_travel_input_action() -> void:
	PlayerController._ensure_actions()      # keys come from data/input/actions.json, nowhere else


static func is_valid_realm_id(scene_id: String) -> bool:
	return scene_id.strip_edges().to_lower() in REALM_ORDER


static func get_realm_spec(scene_id: String) -> Dictionary:
	var sid := scene_id.strip_edges().to_lower()
	for spec: Dictionary in ScreenWords.said(REALM_CATALOG):
		if String(spec["id"]) == sid:
			return spec
	return ScreenWords.said(REALM_CATALOG[0])


static func resolve_skin_for_scene(scene_id: String) -> String:
	var sid := scene_id.strip_edges().to_lower()
	if sid == "dungeon":
		return SkinLib.resolve_skin_id("dungeon", {"dark_place": true, "place_kind": "dungeon"})
	return SkinLib.resolve_skin_id("settlement", {"settlement_culture": "hearthfolk"})


static func route_info(from_scene: String, to_scene: String) -> Dictionary:
	var a := from_scene.strip_edges().to_lower()
	var b := to_scene.strip_edges().to_lower()
	if a == "" or b == "" or a == b:
		return {"leagues": 0, "time": ScreenWords.w("travel.current_location")}
	if not is_valid_realm_id(a) or not is_valid_realm_id(b):
		return {"leagues": 0, "time": ScreenWords.w("travel.direct_arrival")}
	var k1 := "%s:%s" % [a, b]
	if ROUTE_LEG_SPECS.has(k1):
		return (ScreenWords.said(ROUTE_LEG_SPECS[k1]) as Dictionary).duplicate()
	var k2 := "%s:%s" % [b, a]
	if ROUTE_LEG_SPECS.has(k2):
		return (ScreenWords.said(ROUTE_LEG_SPECS[k2]) as Dictionary).duplicate()
	return {"leagues": 3, "time": ScreenWords.w("travel.n_2_hrs_by_road")}


static func route_leagues(from_scene: String, to_scene: String) -> int:
	return int(route_info(from_scene, to_scene).get("leagues", 0))


static func route_time_label(from_scene: String, to_scene: String) -> String:
	return String(route_info(from_scene, to_scene).get("time", ScreenWords.w("travel.n_2_hrs_by_road")))


## The hours the signpost names, in minutes.
static func route_minutes(from_scene: String, to_scene: String) -> int:
	return route_time_label(from_scene, to_scene).get_slice(" ", 0).to_int() * 60


static func realm_bit(scene_id: String) -> int:
	var idx := int(REALM_BIT_INDEX.get(scene_id.strip_edges().to_lower(), -1))
	return (1 << idx) if idx >= 0 else 0


# ==============================================================================
# Per-Slot Journey State Management (Strictly Isolated by slot_id: int)
# ==============================================================================

func _norm_slot(slot_id: int) -> int:
	var eff := active_slot if slot_id < 0 else slot_id
	return clampi(eff, 0, MAX_SLOT_ID)


func ensure_slot(slot_id: int, initial_scene: String = "") -> Dictionary:
	var sid := _norm_slot(slot_id)
	if not _slot_journals.has(sid):
		var start_scene := initial_scene.strip_edges().to_lower()
		if not is_valid_realm_id(start_scene):
			start_scene = current_scene_id if is_valid_realm_id(current_scene_id) else "valley"
		var visited: Array[String] = [start_scene]
		_slot_journals[sid] = {
			"slot_id": sid,
			"current_scene": start_scene,
			"visited_realms": visited,
			"visited_mask": realm_bit(start_scene),
			"total_leagues": 0,
			"journeys_completed": 0,
			"last_theme_id": active_theme_id,
			"itinerary_log": [],
		}
	elif initial_scene != "" and is_valid_realm_id(initial_scene):
		var rec: Dictionary = _slot_journals[sid] as Dictionary
		var norm := initial_scene.strip_edges().to_lower()
		rec["current_scene"] = norm
		_mark_visited_in_record(rec, norm)
	return _slot_journals[sid] as Dictionary


func _mark_visited_in_record(rec: Dictionary, scene_id: String) -> void:
	var norm := scene_id.strip_edges().to_lower()
	if not is_valid_realm_id(norm):
		return
	var visited: Array = rec.get("visited_realms", []) as Array
	if not (norm in visited):
		visited.append(norm)
	# Keep canonical realm order for deterministic rendering & digests
	var ordered: Array[String] = []
	for rid: String in REALM_ORDER:
		if rid in visited:
			ordered.append(rid)
	rec["visited_realms"] = ordered
	rec["visited_mask"] = int(rec.get("visited_mask", 0)) | realm_bit(norm)


func mark_realm_visited(slot_id: int, scene_id: String, theme_id: String = "") -> Dictionary:
	var sid := _norm_slot(slot_id)
	var rec := ensure_slot(sid, scene_id)
	if theme_id.strip_edges() != "":
		rec["last_theme_id"] = theme_id.strip_edges().to_lower()
	if sid == active_slot:
		_refresh_ui()
	return rec.duplicate(true)


## Records a completed cross-realm journey into `slot_id`'s isolated itinerary log.
func record_journey(
	slot_id: int,
	from_scene: String,
	to_scene: String,
	theme_id: String = ""
) -> Dictionary:
	var sid := _norm_slot(slot_id)
	var norm_from := from_scene.strip_edges().to_lower()
	var norm_to := to_scene.strip_edges().to_lower()
	if not is_valid_realm_id(norm_to):
		return {"ok": false, "error": "invalid_destination:" + to_scene}

	var rec := ensure_slot(sid, norm_from if is_valid_realm_id(norm_from) else norm_to)
	if is_valid_realm_id(norm_from):
		_mark_visited_in_record(rec, norm_from)
	_mark_visited_in_record(rec, norm_to)

	var rinfo := route_info(norm_from, norm_to)
	var legs := int(rinfo.get("leagues", 0))
	var t_lbl := String(rinfo.get("time", ScreenWords.w("travel.n_2_hrs_by_road")))
	var eff_theme := theme_id.strip_edges().to_lower()
	if eff_theme == "":
		eff_theme = active_theme_id
	var skin := resolve_skin_for_scene(norm_to)

	_hop_seq += 1
	var hop_id_i64 := HOP_ID_TAG | ((sid & 0xFF) << 24) | (_hop_seq & 0xFFFFFF)
	var entry := {
		"seq": _hop_seq,
		"slot_id": sid,
		"hop_id_i64": hop_id_i64,
		"from_scene": norm_from,
		"to_scene": norm_to,
		"leagues": legs,
		"travel_time": t_lbl,
		"theme_id": eff_theme,
		"skin_id": skin,
	}

	rec["current_scene"] = norm_to
	rec["total_leagues"] = int(rec.get("total_leagues", 0)) + legs
	rec["journeys_completed"] = int(rec.get("journeys_completed", 0)) + 1
	rec["last_theme_id"] = eff_theme

	var log_arr: Array = rec.get("itinerary_log", []) as Array
	log_arr.append(entry)
	while log_arr.size() > MAX_LOG_ENTRIES:
		log_arr.remove_at(0)
	rec["itinerary_log"] = log_arr

	if sid == active_slot:
		current_scene_id = norm_to
		active_theme_id = eff_theme
		_active_skin_id = skin
		_refresh_ui()
		_apply_theme_and_layout()

	journey_recorded.emit(sid, entry.duplicate(true))
	return {
		"ok": true,
		"entry": entry.duplicate(true),
		"hop_id_i64": hop_id_i64,
		"leagues": legs,
		"travel_time": t_lbl,
		"total_leagues": int(rec["total_leagues"]),
		"journeys_completed": int(rec["journeys_completed"]),
		"visited_realms": (rec["visited_realms"] as Array).duplicate(),
		"visited_mask": int(rec["visited_mask"]),
		"skin_id": skin,
	}


func get_slot_journal(slot_id: int = -1) -> Dictionary:
	var sid := _norm_slot(slot_id)
	return ensure_slot(sid).duplicate(true)


func get_slot_itinerary(slot_id: int = -1) -> Array[Dictionary]:
	var sid := _norm_slot(slot_id)
	var rec := ensure_slot(sid)
	var out: Array[Dictionary] = []
	for item: Variant in (rec.get("itinerary_log", []) as Array):
		if item is Dictionary:
			out.append((item as Dictionary).duplicate(true))
	return out


func get_visited_realms(slot_id: int = -1) -> Array[String]:
	var sid := _norm_slot(slot_id)
	var rec := ensure_slot(sid)
	var out: Array[String] = []
	for r: Variant in (rec.get("visited_realms", []) as Array):
		out.append(String(r))
	return out


func get_visited_mask(slot_id: int = -1) -> int:
	var sid := _norm_slot(slot_id)
	return int(ensure_slot(sid).get("visited_mask", 0))


func get_total_leagues(slot_id: int = -1) -> int:
	var sid := _norm_slot(slot_id)
	return int(ensure_slot(sid).get("total_leagues", 0))


func get_journeys_completed(slot_id: int = -1) -> int:
	var sid := _norm_slot(slot_id)
	return int(ensure_slot(sid).get("journeys_completed", 0))


# ==============================================================================
# Active Realm & Overlay Lifecycle API
# ==============================================================================

func set_current_realm(scene_id: String, slot_id: int = -1, theme_id: String = "") -> void:
	var norm := scene_id.strip_edges().to_lower()
	if is_valid_realm_id(norm):
		current_scene_id = norm
	if slot_id >= 0:
		active_slot = clampi(slot_id, 0, MAX_SLOT_ID)
	if theme_id.strip_edges() != "":
		active_theme_id = theme_id.strip_edges().to_lower()
	_active_skin_id = resolve_skin_for_scene(current_scene_id)
	ensure_slot(active_slot, current_scene_id)
	if _ui_root != null and is_instance_valid(_ui_root):
		_refresh_ui()
		_apply_theme_and_layout()


func set_show_travel_pill(vis: bool) -> void:
	show_travel_pill = vis
	if _pill_panel != null and is_instance_valid(_pill_panel):
		_pill_panel.visible = show_travel_pill and not _overlay_open


func active_skin_id() -> String:
	return _active_skin_id


## The pause menu's question to this group: does an open window here take the back key?
func back_is_taken() -> bool:
	return is_overlay_open()


func is_overlay_open() -> bool:
	return _overlay_open and _overlay_panel != null and is_instance_valid(_overlay_panel) and _overlay_panel.visible


func open_overlay(slot_id: int = -1) -> Dictionary:
	if _torn_down:
		return {"ok": false, "reason": "torn_down"}
	if slot_id >= 0:
		active_slot = clampi(slot_id, 0, MAX_SLOT_ID)
	ensure_slot(active_slot, current_scene_id)
	_ensure_ui_built()
	_active_skin_id = resolve_skin_for_scene(current_scene_id)
	var place: Variant = get_parent().get(&"active_world") if get_parent() != null else null      # the launcher's place
	if place is Node and is_instance_valid(place):
		text_scale = PlayerText.at(place as Node, text_scale)

	if not _overlay_open:                     # (without a window the owner writes no cursor itself)
		MouseCaptureOwner.hold(self, &"travel_signpost", true)

	_overlay_open = true
	if _pill_panel != null and is_instance_valid(_pill_panel):
		_pill_panel.visible = false
	if _overlay_panel != null and is_instance_valid(_overlay_panel):
		_overlay_panel.visible = true
	_refresh_ui()
	_apply_theme_and_layout()

	overlay_opened.emit(active_slot, current_scene_id, _active_skin_id)
	return {
		"ok": true,
		"open": true,
		"slot_id": active_slot,
		"current_scene": current_scene_id,
		"skin_id": _active_skin_id,
	}


func close_overlay(restore_mouse: bool = true) -> Dictionary:
	var was_open := _overlay_open
	_overlay_open = false
	if _overlay_panel != null and is_instance_valid(_overlay_panel):
		_overlay_panel.visible = false
	if _pill_panel != null and is_instance_valid(_pill_panel):
		_pill_panel.visible = show_travel_pill
	MouseCaptureOwner.hold(self, &"travel_signpost", false)
	if was_open:
		overlay_closed.emit(active_slot, current_scene_id)
	return {
		"ok": true,
		"was_open": was_open,
		"slot_id": active_slot,
		"current_scene": current_scene_id,
	}


func toggle_overlay(slot_id: int = -1) -> Dictionary:
	if is_overlay_open():
		return close_overlay(true)
	return open_overlay(slot_id)


func get_overlay_rect() -> Rect2:
	if _overlay_panel == null or not is_instance_valid(_overlay_panel):
		return Rect2()
	return _overlay_panel.get_global_rect()


func get_pill_rect() -> Rect2:
	if _pill_panel == null or not is_instance_valid(_pill_panel):
		return Rect2()
	return _pill_panel.get_global_rect()


func get_depart_button(scene_id: String) -> Button:
	var sid := scene_id.strip_edges().to_lower()
	if not _route_cards.has(sid):
		return null
	var card_d: Dictionary = _route_cards[sid] as Dictionary
	return card_d.get("btn", null) as Button


func get_close_button() -> Button:
	return _close_btn


func is_subtree_upright() -> bool:
	return _check_subtree_upright(self)


static func _check_subtree_upright(node: Node) -> bool:
	if node is Control and not is_zero_approx((node as Control).rotation):
		return false
	for ch: Node in node.get_children():
		if not _check_subtree_upright(ch):
			return false
	return true


## Validates upright layout, viewport containment, and button containment at any viewport size.
func validate_layout(viewport_override: Vector2 = Vector2.ZERO) -> Dictionary:
	_ensure_ui_built()
	var was_open := _overlay_open
	if not was_open and _overlay_panel != null:
		_overlay_panel.visible = true
	_refresh_ui()
	_apply_theme_and_layout(viewport_override)

	var vs := viewport_override if (viewport_override.x > 0.0 and viewport_override.y > 0.0) else _viewport_size()
	var rect := Rect2(_overlay_panel.position, _overlay_panel.size)
	var in_bounds := (
		rect.size.x > 300.0
		and rect.size.y > 240.0
		and rect.position.x >= -0.5
		and rect.position.y >= -0.5
		and rect.end.x <= vs.x + 0.5
		and rect.end.y <= vs.y + 0.5
	)

	var buttons_ok := true
	var min_sz := _overlay_panel.get_combined_minimum_size()
	if min_sz.x > vs.x + 0.5 or min_sz.y > vs.y + 0.5:
		buttons_ok = false
	for rid: String in REALM_ORDER:
		var btn := get_depart_button(rid)
		if btn == null or not is_instance_valid(btn) or not btn.visible:
			buttons_ok = false
			break
	if _close_btn == null or not is_instance_valid(_close_btn) or not _close_btn.visible:
		buttons_ok = false

	var upright := is_subtree_upright()
	if not was_open and _overlay_panel != null:
		_overlay_panel.visible = false

	return {
		"ok": in_bounds and buttons_ok and upright,
		"viewport": vs,
		"rect": rect,
		"min_size": min_sz,
		"in_bounds": in_bounds,
		"buttons_ok": buttons_ok,
		"upright": upright,
		"skin_id": _active_skin_id,
	}


## Idempotent 0-orphan teardown releasing all Controls and viewport hooks immediately.
func prepare_for_teardown() -> void:
	if _torn_down:
		return
	_torn_down = true
	_overlay_open = false
	if _vp_connected:
		var vp := get_viewport()
		if vp != null and vp.size_changed.is_connected(_on_viewport_resized):
			vp.size_changed.disconnect(_on_viewport_resized)
		_vp_connected = false

	_route_cards.clear()
	_log_entry_labels.clear()
	_pill_panel = null
	_pill_btn = null
	_overlay_panel = null
	_overlay_vbox = null
	_eyebrow_lbl = null
	_close_btn = null
	_title_lbl = null
	_banner_panel = null
	_banner_sb = null
	_banner_loc_lbl = null
	_banner_stats_lbl = null
	_routes_hdr_lbl = null
	_routes_grid = null
	_log_panel = null
	_log_sb = null
	_log_hdr_lbl = null
	_log_visited_lbl = null
	_footer_lbl = null

	if _ui_root != null and is_instance_valid(_ui_root):
		if _ui_root.get_parent() != null:
			_ui_root.get_parent().remove_child(_ui_root)
		_ui_root.free()
	_ui_root = null

	for ch: Node in get_children():
		remove_child(ch)
		ch.free()


# ==============================================================================
# Canonical InputMap Handling (ZERO raw key/mouse constants!)
# ==============================================================================

func _unhandled_input(event: InputEvent) -> void:
	if _torn_down or event == null:
		return
	if is_overlay_open():
		var want_close := (
			(InputMap.has_action(&"menu_back") and event.is_action_pressed(&"menu_back"))
			or (InputMap.has_action(&"ui_cancel") and event.is_action_pressed(&"ui_cancel"))
			or (InputMap.has_action(&"pause") and event.is_action_pressed(&"pause"))
			or (InputMap.has_action(ACTION_OPEN_TRAVEL) and event.is_action_pressed(ACTION_OPEN_TRAVEL))
		)
		if want_close:
			close_overlay(true)
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()
		return

	if allow_hotkey_toggle and InputMap.has_action(ACTION_OPEN_TRAVEL) and event.is_action_pressed(ACTION_OPEN_TRAVEL):
		if can_open_callback.is_valid() and not bool(can_open_callback.call()):
			return
		open_overlay(active_slot)
		var vp2 := get_viewport()
		if vp2 != null:
			vp2.set_input_as_handled()


# ==============================================================================
# Upright UiSkin Overlay & Signpost Pill Construction
# ==============================================================================

func _viewport_size() -> Vector2:
	var vp := get_viewport()
	if vp != null:
		var s := vp.get_visible_rect().size
		if s.x >= 320.0 and s.y >= 240.0:
			return s
	return Vector2(1280.0, 720.0)


func _on_viewport_resized() -> void:
	if not _torn_down and _ui_root != null and is_instance_valid(_ui_root):
		_apply_theme_and_layout()


func _ensure_ui_built() -> void:
	if _ui_root != null and is_instance_valid(_ui_root):
		return

	var label_font := SkinLib.tracked_font(SkinLib.FONT_LABEL_REGULAR, 2)
	var title_font := SkinLib.load_font(SkinLib.FONT_TITLE_CINZEL)
	var body_reg := SkinLib.load_font(SkinLib.FONT_BODY_REGULAR)
	var body_semi := SkinLib.load_font(SkinLib.FONT_BODY_SEMIBOLD)
	var body_ital := SkinLib.load_font(SkinLib.FONT_BODY_ITALIC)

	_ui_root = Control.new()
	_ui_root.name = "RealmTravelUiRoot"
	_ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.rotation = 0.0
	add_child(_ui_root)

	# 1. Compact Top-Center Waypost Signpost Pill
	_pill_panel = PanelContainer.new()
	_pill_panel.name = "SignpostPillPanel"
	_pill_panel.rotation = 0.0
	_pill_panel.visible = show_travel_pill and not _overlay_open
	_ui_root.add_child(_pill_panel)

	_pill_btn = Button.new()
	_pill_btn.name = "OpenTravelButton"
	InputPrompt.live(_pill_btn, ScreenWords.raw("travel.waypost_living_valley"))
	_pill_btn.focus_mode = Control.FOCUS_NONE
	InputPrompt.live(_pill_btn, ScreenWords.raw("travel.open_cross_realm_waypost"), 0, &"tooltip_text")
	_pill_btn.flat = true
	_pill_btn.rotation = 0.0
	if label_font != null:
		_pill_btn.add_theme_font_override(&"font", label_font)
	_pill_btn.add_theme_font_size_override(&"font_size", 12)
	_pill_btn.pressed.connect(func() -> void: open_overlay(active_slot))
	_pill_panel.add_child(_pill_btn)

	# 2. Upright Cross-Realm Waypost & Carriage Route Overlay Panel
	_overlay_panel = PanelContainer.new()
	_overlay_panel.name = "RealmTravelPanel"
	_overlay_panel.rotation = 0.0
	_overlay_panel.visible = _overlay_open
	_ui_root.add_child(_overlay_panel)

	_overlay_vbox = VBoxContainer.new()
	_overlay_vbox.name = "RealmTravelVBox"
	_overlay_vbox.add_theme_constant_override(&"separation", 7)
	_overlay_vbox.rotation = 0.0
	# Larger text or a low screen: the folio scrolls inside its frame, nothing of it is cut.
	_folio_scroll = (load("res://ui/kit/outer_scroll.gd") as GDScript).new() as ScrollContainer
	_folio_scroll.name = "RealmTravelScroll"
	_overlay_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_overlay_panel.add_child(_folio_scroll)
	_folio_scroll.add_child(_overlay_vbox)
	_overlay_vbox.minimum_size_changed.connect(_queue_refit)
	# By pad: the focus stands on the first road out, the d-pad walks the four of them, and the back key closes.
	PadNav.attach(_overlay_panel, {"scroll": _folio_scroll, "preferred": _first_road})

	# Header bar: Eyebrow + Close button
	var hdr := HBoxContainer.new()
	hdr.name = "TravelHeaderRow"
	hdr.add_theme_constant_override(&"separation", 8)
	hdr.rotation = 0.0
	_overlay_vbox.add_child(hdr)

	_eyebrow_lbl = Label.new()
	_eyebrow_lbl.name = "TravelEyebrowLabel"
	_eyebrow_lbl.text = ScreenWords.w("travel.waypost_carriage_routes")
	_eyebrow_lbl.theme_type_variation = &"SectionLabel"
	_eyebrow_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_eyebrow_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_eyebrow_lbl.custom_minimum_size = Vector2(220.0, 18.0)
	if label_font != null:
		_eyebrow_lbl.add_theme_font_override(&"font", label_font)
	_eyebrow_lbl.add_theme_font_size_override(&"font_size", 12)
	_eyebrow_lbl.rotation = 0.0
	hdr.add_child(_eyebrow_lbl)

	_close_btn = Button.new()
	_close_btn.name = "CloseTravelButton"
	InputPrompt.live(_close_btn, ScreenWords.raw("travel.close"))
	_close_btn.focus_mode = Control.FOCUS_ALL
	_close_btn.custom_minimum_size = Vector2(96.0, 26.0)
	_close_btn.add_theme_font_size_override(&"font_size", 12)
	_close_btn.rotation = 0.0
	_close_btn.pressed.connect(func() -> void: close_overlay(true))
	hdr.add_child(_close_btn)

	_title_lbl = Label.new()
	_title_lbl.name = "TravelTitleLabel"
	_title_lbl.text = ScreenWords.w("travel.cross_realm_waypost")
	_title_lbl.theme_type_variation = &"TitleLabel"
	if title_font != null:
		_title_lbl.add_theme_font_override(&"font", title_font)
	_title_lbl.rotation = 0.0
	_overlay_vbox.add_child(_title_lbl)

	# Current Realm Banner & Live Travel Telemetry Strip
	_banner_panel = PanelContainer.new()
	_banner_panel.name = "CurrentRealmBanner"
	_banner_panel.rotation = 0.0
	_banner_sb = StyleBoxFlat.new()
	_banner_sb.set_border_width_all(1)
	_banner_sb.border_width_left = 4
	_banner_sb.set_corner_radius_all(2)
	_banner_sb.content_margin_left = 10
	_banner_sb.content_margin_right = 10
	_banner_sb.content_margin_top = 6
	_banner_sb.content_margin_bottom = 6
	_banner_panel.add_theme_stylebox_override(&"panel", _banner_sb)
	_overlay_vbox.add_child(_banner_panel)

	var banner_vb := VBoxContainer.new()
	banner_vb.add_theme_constant_override(&"separation", 2)
	banner_vb.rotation = 0.0
	_banner_panel.add_child(banner_vb)

	_banner_loc_lbl = Label.new()
	_banner_loc_lbl.name = "CurrentLocationLabel"
	_banner_loc_lbl.text = ScreenWords.w("travel.currently_at_the_living_valley")
	if body_semi != null:
		_banner_loc_lbl.add_theme_font_override(&"font", body_semi)
	_banner_loc_lbl.add_theme_font_size_override(&"font_size", 15)
	_banner_loc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner_loc_lbl.custom_minimum_size = Vector2(540.0, 22.0)
	_banner_loc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_banner_loc_lbl.rotation = 0.0
	banner_vb.add_child(_banner_loc_lbl)

	_banner_stats_lbl = Label.new()
	_banner_stats_lbl.name = "TravelStatsLabel"
	_banner_stats_lbl.text = ScreenWords.w("travel.n_0_journeys_0_leagues_travelled")
	if label_font != null:
		_banner_stats_lbl.add_theme_font_override(&"font", label_font)
	_banner_stats_lbl.add_theme_font_size_override(&"font_size", 12)
	_banner_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner_stats_lbl.custom_minimum_size = Vector2(540.0, 16.0)
	_banner_stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_banner_stats_lbl.rotation = 0.0
	banner_vb.add_child(_banner_stats_lbl)

	var sep1 := HSeparator.new()
	sep1.rotation = 0.0
	_overlay_vbox.add_child(sep1)

	# 4 Playable Realms Route Cards (2x2 GridContainer — crisp, balanced at 720p & 1080p)
	_routes_hdr_lbl = Label.new()
	_routes_hdr_lbl.name = "RoutesSectionLabel"
	_routes_hdr_lbl.text = ScreenWords.w("travel.carriage_wayfarer_routes")
	if label_font != null:
		_routes_hdr_lbl.add_theme_font_override(&"font", label_font)
	_routes_hdr_lbl.add_theme_font_size_override(&"font_size", 12)
	_routes_hdr_lbl.rotation = 0.0
	_overlay_vbox.add_child(_routes_hdr_lbl)

	_routes_grid = GridContainer.new()
	_routes_grid.name = "RealmRoutesGrid"
	_routes_grid.columns = 2
	_routes_grid.add_theme_constant_override(&"h_separation", 8)
	_routes_grid.add_theme_constant_override(&"v_separation", 8)
	_routes_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_routes_grid.rotation = 0.0
	_overlay_vbox.add_child(_routes_grid)

	_route_cards.clear()
	for spec: Dictionary in ScreenWords.said(REALM_CATALOG):
		var rid := String(spec["id"])
		var card := PanelContainer.new()
		card.name = "RouteCard_%s" % rid
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.rotation = 0.0

		var csb := StyleBoxFlat.new()
		csb.set_border_width_all(1)
		csb.border_width_top = 3
		csb.set_corner_radius_all(2)
		csb.content_margin_left = 10
		csb.content_margin_right = 10
		csb.content_margin_top = 7
		csb.content_margin_bottom = 7
		card.add_theme_stylebox_override(&"panel", csb)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 4)
		cvb.rotation = 0.0
		card.add_child(cvb)

		# Card top row: Register badge + HERE marker
		var top_row := HBoxContainer.new()
		top_row.add_theme_constant_override(&"separation", 6)
		top_row.rotation = 0.0
		cvb.add_child(top_row)

		var badge_pc := PanelContainer.new()
		badge_pc.rotation = 0.0
		var badge_sb := StyleBoxFlat.new()
		badge_sb.set_corner_radius_all(2)
		badge_sb.content_margin_left = 6
		badge_sb.content_margin_right = 6
		badge_sb.content_margin_top = 2
		badge_sb.content_margin_bottom = 2
		badge_pc.add_theme_stylebox_override(&"panel", badge_sb)
		top_row.add_child(badge_pc)

		var badge_lbl := Label.new()
		badge_lbl.text = String(spec["register_badge"])
		if label_font != null:
			badge_lbl.add_theme_font_override(&"font", label_font)
		badge_lbl.add_theme_font_size_override(&"font_size", 12)
		badge_lbl.add_theme_color_override(&"font_color", Color("#f7f0df"))
		badge_lbl.rotation = 0.0
		badge_pc.add_child(badge_lbl)

		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spacer.rotation = 0.0
		top_row.add_child(spacer)

		var here_lbl := Label.new()
		here_lbl.name = "HereMarker_%s" % rid
		here_lbl.text = ScreenWords.w("travel.here")
		if label_font != null:
			here_lbl.add_theme_font_override(&"font", label_font)
		here_lbl.add_theme_font_size_override(&"font_size", 12)
		here_lbl.rotation = 0.0
		top_row.add_child(here_lbl)

		var name_lbl := Label.new()
		name_lbl.text = String(spec["title"])
		if title_font != null:
			name_lbl.add_theme_font_override(&"font", title_font)
		name_lbl.add_theme_font_size_override(&"font_size", 15)
		name_lbl.rotation = 0.0
		cvb.add_child(name_lbl)

		var dist_lbl := Label.new()
		dist_lbl.text = ScreenWords.w("travel.n_0_leagues_current_location")
		if body_semi != null:
			dist_lbl.add_theme_font_override(&"font", body_semi)
		dist_lbl.add_theme_font_size_override(&"font_size", 12)
		dist_lbl.rotation = 0.0
		cvb.add_child(dist_lbl)

		var atmo_lbl := Label.new()
		atmo_lbl.text = String(spec["atmosphere"])
		if body_ital != null:
			atmo_lbl.add_theme_font_override(&"font", body_ital)
		elif body_reg != null:
			atmo_lbl.add_theme_font_override(&"font", body_reg)
		atmo_lbl.add_theme_font_size_override(&"font_size", 12)
		atmo_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		atmo_lbl.custom_minimum_size = Vector2(240.0, 32.0)
		atmo_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		atmo_lbl.rotation = 0.0
		cvb.add_child(atmo_lbl)

		var btn := Button.new()
		btn.name = "DepartButton_%s" % rid
		btn.text = String(spec["depart_label"])
		btn.focus_mode = Control.FOCUS_ALL
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 28.0)
		btn.add_theme_font_size_override(&"font_size", 12)
		btn.rotation = 0.0
		var cap_rid := rid
		btn.pressed.connect(func() -> void: _on_depart_pressed(cap_rid))
		cvb.add_child(btn)

		_routes_grid.add_child(card)
		_route_cards[rid] = {
			"card": card,
			"sb": csb,
			"badge_sb": badge_sb,
			"badge_lbl": badge_lbl,
			"here_lbl": here_lbl,
			"name_lbl": name_lbl,
			"dist_lbl": dist_lbl,
			"atmo_lbl": atmo_lbl,
			"btn": btn,
		}

	var sep2 := HSeparator.new()
	sep2.rotation = 0.0
	_overlay_vbox.add_child(sep2)

	# Recent Journey Itinerary Log (high-contrast dark-walnut / iron-slate ledger)
	_log_panel = PanelContainer.new()
	_log_panel.name = "JourneyItineraryPanel"
	_log_panel.rotation = 0.0
	_log_sb = StyleBoxFlat.new()
	_log_sb.set_border_width_all(2)
	_log_sb.set_corner_radius_all(3)
	_log_sb.content_margin_left = 10
	_log_sb.content_margin_right = 10
	_log_sb.content_margin_top = 7
	_log_sb.content_margin_bottom = 7
	_log_panel.add_theme_stylebox_override(&"panel", _log_sb)
	_overlay_vbox.add_child(_log_panel)

	var log_vb := VBoxContainer.new()
	log_vb.add_theme_constant_override(&"separation", 3)
	log_vb.rotation = 0.0
	_log_panel.add_child(log_vb)

	var log_top := HBoxContainer.new()
	log_top.add_theme_constant_override(&"separation", 8)
	log_top.rotation = 0.0
	log_vb.add_child(log_top)

	_log_hdr_lbl = Label.new()
	_log_hdr_lbl.name = "ItineraryHeaderLabel"
	_log_hdr_lbl.text = ScreenWords.w("travel.wayfarers_journey_log")
	_log_hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log_hdr_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_hdr_lbl.custom_minimum_size = Vector2(180.0, 14.0)
	if label_font != null:
		_log_hdr_lbl.add_theme_font_override(&"font", label_font)
	_log_hdr_lbl.add_theme_font_size_override(&"font_size", 12)
	_log_hdr_lbl.add_theme_color_override(&"font_color", Color("#f2cf74"))
	_log_hdr_lbl.rotation = 0.0
	log_top.add_child(_log_hdr_lbl)

	_log_visited_lbl = Label.new()
	_log_visited_lbl.name = "VisitedRealmsSummaryLabel"
	_log_visited_lbl.text = ScreenWords.w("travel.visited_valley")
	if label_font != null:
		_log_visited_lbl.add_theme_font_override(&"font", label_font)
	_log_visited_lbl.add_theme_font_size_override(&"font_size", 12)
	_log_visited_lbl.add_theme_color_override(&"font_color", Color("#c7d8a8"))
	# It grows with every realm seen: it wraps in its half of the line instead of pushing the folio wider.
	_log_visited_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_visited_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log_visited_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_log_visited_lbl.rotation = 0.0
	log_top.add_child(_log_visited_lbl)

	_log_entry_labels.clear()
	for i in 4:
		var elbl := Label.new()
		elbl.name = "ItineraryRow_%d" % i
		elbl.text = ""
		if body_reg != null:
			elbl.add_theme_font_override(&"font", body_reg)
		elbl.add_theme_font_size_override(&"font_size", 13)
		elbl.add_theme_color_override(&"font_color", Color("#f5ecd8"))
		elbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		elbl.custom_minimum_size = Vector2(520.0, 18.0)
		elbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		elbl.rotation = 0.0
		log_vb.add_child(elbl)
		_log_entry_labels.append(elbl)

	_footer_lbl = Label.new()
	_footer_lbl.name = "TravelFooterLabel"
	InputPrompt.live(_footer_lbl, ScreenWords.raw("travel.visit_any_roadside_waypost_or"))
	_footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_footer_lbl.custom_minimum_size = Vector2(520.0, 16.0)
	_footer_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_footer_lbl.add_theme_font_size_override(&"font_size", 12)
	_footer_lbl.rotation = 0.0
	_overlay_vbox.add_child(_footer_lbl)


func _on_depart_pressed(target_scene: String) -> void:
	if target_scene == current_scene_id:
		return
	travel_requested.emit(active_slot, target_scene, {
		"slot": active_slot,
		"theme_id": active_theme_id,
		"source": "signpost_overlay",
	})


func _refresh_ui() -> void:
	if _ui_root == null or not is_instance_valid(_ui_root):
		return

	var rec := ensure_slot(active_slot, current_scene_id)
	var cur_spec := get_realm_spec(current_scene_id)
	var is_dark := (_active_skin_id == "dark")
	var reg_tag := ScreenWords.w("travel.subterranean_crypt") if is_dark else ScreenWords.w("travel.the_realm")

	InputPrompt.live(_pill_btn, ScreenWords.w("travel.waypost", {"short_title": String(cur_spec["short_title"]).to_upper(), "default_travel_hotke": DEFAULT_TRAVEL_HOTKEY_NAME}))
	_eyebrow_lbl.text = ScreenWords.w("travel.waypost_carriage_routes_2", {"reg_tag": reg_tag})
	_title_lbl.text = ScreenWords.w("travel.cross_realm_waypost")

	var visited: Array = rec.get("visited_realms", []) as Array
	var total_lg := int(rec.get("total_leagues", 0))
	var journeys := int(rec.get("journeys_completed", 0))
	_banner_loc_lbl.text = ScreenWords.w("travel.currently_at", {"title": String(cur_spec["title"]), "location_line": String(cur_spec["location_line"])})
	_banner_stats_lbl.text = ScreenWords.w("travel.leagues_travelled_of_4_realms", {"journeys": journeys, "journeys2": ScreenWords.w("travel.journey") if journeys == 1 else ScreenWords.w("travel.journeys"), "total_lg": total_lg, "visited": visited.size()})

	for spec: Dictionary in ScreenWords.said(REALM_CATALOG):
		var rid := String(spec["id"])
		if not _route_cards.has(rid):
			continue
		var widgets: Dictionary = _route_cards[rid] as Dictionary
		var is_here := (rid == current_scene_id)
		var rinfo := route_info(current_scene_id, rid)
		var here_lbl: Label = widgets["here_lbl"] as Label
		var dist_lbl: Label = widgets["dist_lbl"] as Label
		var btn: Button = widgets["btn"] as Button

		here_lbl.visible = is_here
		here_lbl.text = ScreenWords.w("travel.here_2") if is_here else ""
		if is_here:
			dist_lbl.text = ScreenWords.w("travel.current_location_0_leagues")
			btn.text = ScreenWords.w("travel.current_location_here")
			btn.disabled = true
			btn.theme_type_variation = &""
		else:
			var legs := int(rinfo.get("leagues", 0))
			var t_str := String(rinfo.get("time", ""))
			dist_lbl.text = ScreenWords.w("travel.leagues", {"legs": legs, "t_str": t_str})
			btn.text = String(spec["depart_label"])
			btn.disabled = false
			btn.theme_type_variation = &"PrimaryButton"

	# Itinerary Log rows
	var short_tags := {
		"valley": ScreenWords.w("travel.valley"),
		"hamlet": HAMLET_PLACE_NAME,
		"inn": ScreenWords.w("travel.flagon"),
		"dungeon": ScreenWords.w("travel.vault"),
	}
	var visited_tokens: Array[String] = []
	for rid: String in REALM_ORDER:
		var mark := "✓" if (rid in visited) else "·"
		visited_tokens.append("%s %s" % [mark, String(short_tags.get(rid, rid))])
	_log_hdr_lbl.text = ScreenWords.w("travel.wayfarers_journey_log_2", {"journeys": journeys, "journeys2": ScreenWords.w("travel.journey") if journeys == 1 else ScreenWords.w("travel.journeys")})
	_log_visited_lbl.text = " ".join(visited_tokens)

	var log_arr: Array = rec.get("itinerary_log", []) as Array
	var max_rows := _log_entry_labels.size()
	if log_arr.is_empty():
		_log_entry_labels[0].visible = true
		_log_entry_labels[0].text = ScreenWords.w("travel.awaiting_first_departure_from", {"title": String(cur_spec["title"])})
		for i in range(1, max_rows):
			_log_entry_labels[i].visible = false
	else:
		var shown := mini(max_rows, log_arr.size())
		for i in max_rows:
			if i < shown:
				var idx := log_arr.size() - 1 - i
				var entry: Dictionary = log_arr[idx] as Dictionary
				var from_sp := get_realm_spec(String(entry.get("from_scene", "valley")))
				var to_sp := get_realm_spec(String(entry.get("to_scene", "valley")))
				var seq_i := int(entry.get("seq", idx + 1))
				var lg_i := int(entry.get("leagues", 0))
				var t_str := String(entry.get("travel_time", ScreenWords.w("travel.by_road")))
				_log_entry_labels[i].visible = true
				_log_entry_labels[i].text = ScreenWords.w("travel.leagues_2", {"seq_i": seq_i, "short_title": String(from_sp["short_title"]), "short_title2": String(to_sp["short_title"]), "lg_i": lg_i, "t_str": t_str})
			else:
				_log_entry_labels[i].visible = false


## The first road the traveller can take from here (the pad's first focus).
func _first_road() -> Control:
	for spec: Dictionary in ScreenWords.said(REALM_CATALOG):
		var b := get_depart_button(String(spec["id"]))
		if b != null and not b.disabled and b.is_visible_in_tree():
			return b
	return _close_btn


func _queue_refit() -> void:
	if _refit_queued or not is_inside_tree() or not _overlay_open:
		return
	_refit_queued = true
	(func() -> void:
		_refit_queued = false
		if not _torn_down and _overlay_panel != null and is_instance_valid(_overlay_panel):
			var vs := _viewport_size()
			_place_overlay(vs, _folio_w(vs))).call_deferred()


func _folio_w(vs: Vector2) -> float:
	return minf((FOLIO_MAX_W if vs.y >= 820.0 else FOLIO_COMPACT_W) * clampf(text_scale, 1.0, 1.25), Metrics.safe_rect(vs).size.x)


func _apply_theme_and_layout(viewport_override: Vector2 = Vector2.ZERO) -> void:
	if _ui_root == null or not is_instance_valid(_ui_root):
		return

	var vs := viewport_override if (viewport_override.x > 0.0 and viewport_override.y > 0.0) else _viewport_size()
	var vh := int(roundf(vs.y))
	var compact := vh < 820
	var is_dark := (_active_skin_id == "dark")

	var th: Theme = SkinLib.build_theme(_active_skin_id, Metrics.text_scale(text_scale), vh)
	_overlay_panel.theme = th

	# Frame art from the kit: a vellum page for the daylight skins, an iron plate for dark places.
	var frame_pad := 20.0 if compact else 28.0
	var frame := Art.slice("forge_iron/plate" if is_dark else "manuscript/page",
		{content = Vector4(frame_pad + (4.0 if is_dark else 38.0), frame_pad, frame_pad + 4.0, frame_pad)})   # the page's vine border runs down its left edge
	_overlay_panel.add_theme_stylebox_override(&"panel", frame)

	var spec := SkinLib.get_skin_spec(_active_skin_id)
	var ink_col: Color = spec.get("ink_color", Color("#efe8d8") if is_dark else Color("#221e1a"))
	var muted_col: Color = spec.get("muted_ink_color", Color("#c2b8a4") if is_dark else Color("#4a3828"))
	var accent_col: Color = spec.get("accent_color", Color("#c89e48") if is_dark else Color("#7a2a22"))
	var metal_col: Color = spec.get("metal_color", Color("#8a7e64") if is_dark else Color("#9a7632"))

	# Style compact top-center Signpost Pill
	# The pill is HUD furniture: outlined words on the hud_iron wash, no bordered box.
	_pill_panel.add_theme_stylebox_override(&"panel", Art.slice("hud_iron/wash", {content = Vector4(22.0, 4.0, 22.0, 6.0)}))
	for sb_name: StringName in [&"normal", &"hover", &"pressed", &"focus"]:
		_pill_btn.add_theme_stylebox_override(sb_name, StyleBoxEmpty.new())
	_pill_btn.add_theme_font_size_override(&"font_size", Metrics.font(13.0, Metrics.hud_text_scale(text_scale), Metrics.FLOOR_HUD_NUMBER))
	Art.outline_label(_pill_btn, 4)
	_pill_btn.add_theme_color_override(&"font_color", Color("#f5ebd2"))
	_pill_btn.add_theme_color_override(&"font_hover_color", Color("#ffd97d"))
	_pill_btn.add_theme_color_override(&"font_pressed_color", Color("#ffd97d"))

	# Header & Banner palette (WCAG AA compliant in BOTH Hearthfolk & Dark registers)
	_eyebrow_lbl.add_theme_color_override(&"font_color", Color("#e6c36e") if is_dark else accent_col)
	_title_lbl.add_theme_color_override(&"font_color", ink_col)
	_title_lbl.add_theme_font_size_override(&"font_size", Metrics.font(28.0, text_scale))
	_routes_hdr_lbl.add_theme_color_override(&"font_color", Color("#e6c36e") if is_dark else accent_col)
	_footer_lbl.add_theme_color_override(&"font_color", muted_col)

	var safe: Rect2 = Metrics.safe_rect(vs)
	var target_w := _folio_w(vs)
	var inner_w := target_w - frame.get_minimum_size().x
	# Two cards a row while a card still holds a line of large text; else one under the other.
	_routes_grid.columns = 2 if text_scale < 1.3 else 1
	var gaps := (7.0 if compact else 10.0) * float(_routes_grid.columns - 1)
	var card_w := floorf((inner_w - gaps - SCROLL_W) / float(_routes_grid.columns)) - (18.0 if compact else 24.0)
	inner_w -= SCROLL_W

	_banner_sb.bg_color = Color("#1c1f26") if is_dark else Color("#d9cca9")
	_banner_sb.border_color = Color("#c89e48") if is_dark else accent_col
	_banner_loc_lbl.add_theme_color_override(&"font_color", ink_col)
	_banner_loc_lbl.add_theme_font_size_override(&"font_size", Metrics.font(17.0, text_scale))
	_banner_loc_lbl.custom_minimum_size = Vector2(inner_w - 22.0, 20.0 if compact else 24.0)
	_banner_stats_lbl.add_theme_color_override(&"font_color", Color("#d8c89e") if is_dark else Color("#5c2818"))
	_banner_stats_lbl.add_theme_font_size_override(&"font_size", Metrics.font(14.0, text_scale))
	_banner_stats_lbl.custom_minimum_size = Vector2(inner_w - 22.0, 17.0)

	# 4 Route Cards palette & compact spacing
	_overlay_vbox.add_theme_constant_override(&"separation", 5 if compact else 8)
	_routes_grid.add_theme_constant_override(&"h_separation", 7 if compact else 10)
	_routes_grid.add_theme_constant_override(&"v_separation", 6 if compact else 10)

	for rspec: Dictionary in ScreenWords.said(REALM_CATALOG):
		var rid := String(rspec["id"])
		if not _route_cards.has(rid):
			continue
		var w: Dictionary = _route_cards[rid] as Dictionary
		var is_here := (rid == current_scene_id)
		var csb: StyleBoxFlat = w["sb"] as StyleBoxFlat
		var badge_sb: StyleBoxFlat = w["badge_sb"] as StyleBoxFlat
		var here_lbl: Label = w["here_lbl"] as Label
		var name_lbl: Label = w["name_lbl"] as Label
		var dist_lbl: Label = w["dist_lbl"] as Label
		var atmo_lbl: Label = w["atmo_lbl"] as Label
		var btn: Button = w["btn"] as Button

		var accent_hex := String(rspec["accent_dark"] if is_dark else rspec["accent_light"])
		var badge_hex := String(rspec["badge_bg_dark"] if is_dark else rspec["badge_bg_light"])
		var card_accent := Color.html(accent_hex)
		badge_sb.bg_color = Color.html(badge_hex)

		if is_dark:
			csb.bg_color = Color("#242830") if is_here else Color("#1b1e24")
			csb.border_color = Color("#e6c36e") if is_here else card_accent
		else:
			csb.bg_color = Color("#e8dcc0") if is_here else Color("#d9cca9")
			csb.border_color = Color("#7a2a22") if is_here else card_accent
		csb.border_width_top = 3 if not is_here else 4
		csb.content_margin_left = 8 if compact else 11
		csb.content_margin_right = 8 if compact else 11
		csb.content_margin_top = 5 if compact else 8
		csb.content_margin_bottom = 5 if compact else 8

		here_lbl.add_theme_color_override(&"font_color", Color("#f2cf74") if is_dark else Color("#7a2a22"))
		name_lbl.add_theme_color_override(&"font_color", ink_col)
		name_lbl.add_theme_font_size_override(&"font_size", Metrics.font(17.0, text_scale))
		dist_lbl.add_theme_color_override(&"font_color", card_accent if not is_here else (Color("#f2cf74") if is_dark else Color("#6e241c")))
		dist_lbl.add_theme_font_size_override(&"font_size", Metrics.font(14.0, text_scale))
		atmo_lbl.add_theme_color_override(&"font_color", muted_col)
		atmo_lbl.add_theme_font_size_override(&"font_size", Metrics.font(16.0, text_scale))
		atmo_lbl.custom_minimum_size = Vector2(card_w, 44.0)
		here_lbl.add_theme_font_size_override(&"font_size", Metrics.font(14.0, text_scale))
		if w.get("badge_lbl") is Label:
			(w["badge_lbl"] as Label).add_theme_font_size_override(&"font_size", Metrics.font(14.0, text_scale))
		btn.custom_minimum_size = Vector2(0.0, 28.0 if compact else 32.0)
		btn.add_theme_font_size_override(&"font_size", Metrics.font(14.0, text_scale))

	# Journey Itinerary Log ledger panel (dark walnut / deep iron slate, high-contrast parchment ink)
	_log_sb.bg_color = Color("#14171d") if is_dark else Color("#241b14")
	_log_sb.border_color = metal_col
	_log_sb.content_margin_top = 5 if compact else 8
	_log_sb.content_margin_bottom = 5 if compact else 8
	for i in _log_entry_labels.size():
		_log_entry_labels[i].add_theme_font_size_override(&"font_size", Metrics.font(14.0, text_scale))
		_log_entry_labels[i].custom_minimum_size = Vector2(inner_w - 22.0, 18.0 if compact else 20.0)
		if i >= (2 if compact else 3):
			_log_entry_labels[i].visible = false
	_footer_lbl.custom_minimum_size = Vector2(inner_w, 17.0)
	for small: Control in [_eyebrow_lbl, _close_btn, _routes_hdr_lbl, _log_hdr_lbl, _log_visited_lbl, _footer_lbl]:
		if small != null:
			small.add_theme_font_size_override(&"font_size", Metrics.font(14.0, text_scale))

	# Position top-center compact pill
	var pill_min := _pill_panel.get_combined_minimum_size()
	var pill_w := maxf(240.0, pill_min.x)
	var pill_h := maxf(30.0, pill_min.y)
	_pill_panel.size = Vector2(pill_w, pill_h)
	# Under the compass (top centre, 30 du tall from the safe edge), never on top of it.
	_pill_panel.position = Vector2(roundf((vs.x - pill_w) * 0.5), Metrics.SAFE + 30.0 + 8.0)

	# Position Waypost Overlay panel (right-docked folio at 1080p/720p, 0 clipping!)
	_overlay_panel.custom_minimum_size = Vector2(target_w, 0.0)
	_overlay_panel.size = Vector2(target_w, 1.0)
	_overlay_panel.reset_size()
	_place_overlay(vs, target_w)
	if is_inside_tree():
		_fit_overlay_deferred.call_deferred(vs, compact)


func _fit_overlay_deferred(vs: Vector2, compact: bool) -> void:
	if _torn_down or _overlay_panel == null or not is_instance_valid(_overlay_panel):
		return
	var target_w := _folio_w(vs)
	_overlay_panel.custom_minimum_size = Vector2(target_w, 0.0)
	_overlay_panel.size = Vector2(target_w, 1.0)
	_place_overlay(vs, target_w)


## Docked right (or centred) inside the middle 16:9 frame: 32 du clear of every canvas edge, beside the HUD on a wider one.
func _place_overlay(vs: Vector2, target_w: float) -> void:
	var safe: Rect2 = Metrics.safe_rect(vs)
	_folio_scroll.custom_minimum_size.y = 0.0
	_folio_scroll.custom_minimum_size.y = minf(_overlay_vbox.get_combined_minimum_size().y, safe.size.y - _overlay_panel.get_combined_minimum_size().y)
	var ov_min := _overlay_panel.get_combined_minimum_size()
	var ov_w := maxf(target_w, minf(ov_min.x, safe.size.x))
	var ov_h := minf(ov_min.y, safe.size.y)
	_overlay_panel.size = Vector2(ov_w, ov_h)
	var ox: float = (Metrics.hud_frame(vs).end.x - ov_w) if dock_right else roundf(safe.position.x + (safe.size.x - ov_w) * 0.5)
	ox = clampf(ox, safe.position.x, maxf(safe.position.x, safe.end.x - ov_w))
	var oy: float = clampf(roundf((vs.y - ov_h) * 0.5), safe.position.y, maxf(safe.position.y, safe.end.y - ov_h))
	_overlay_panel.position = Vector2(roundf(ox), oy)


# ==============================================================================
# Lossless $i64 Persistence & Deterministic SHA-256 Digest (ZERO var_to_bytes)
# ==============================================================================

func export_state_dict() -> Dictionary:
	var slots_out: Dictionary = {}
	var sids: Array[int] = []
	for k: Variant in _slot_journals.keys():
		sids.append(int(k))
	sids.sort()
	for sid: int in sids:
		var sr: Dictionary = (_slot_journals[sid] as Dictionary).duplicate(true)
		sr["slot_id"] = sid
		slots_out[str(sid)] = sr

	var raw := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"state_tag_i64": JOURNAL_STATE_TAG | (_hop_seq & 0xFFFFFFFF),
		"hop_seq": _hop_seq,
		"active_slot": active_slot,
		"current_scene_id": current_scene_id,
		"active_theme_id": active_theme_id,
		"slots": slots_out,
	}
	return RealmRng.encode_json_safe(raw, true) as Dictionary


func import_state_dict(state: Dictionary) -> bool:
	last_import_error = ""
	if not (state is Dictionary) or state.is_empty():
		last_import_error = "state_empty_or_not_dict"
		return false
	var dec := RealmRng.decode_json_safe_checked(state)
	if not bool(dec.get("ok", false)) or not (dec.get("value") is Dictionary):
		last_import_error = "decode_failed:" + String(dec.get("error", ""))
		return false

	var root_d: Dictionary = dec["value"] as Dictionary
	if String(root_d.get("format", "")) != SCHEMA_FORMAT:
		last_import_error = "invalid_schema_format"
		return false
	if int(root_d.get("schema_version", 0)) != SCHEMA_VERSION:
		last_import_error = "unsupported_schema_version"
		return false

	var tag_i64 := int(root_d.get("state_tag_i64", 0))
	if (tag_i64 & JOURNAL_STATE_TAG) != JOURNAL_STATE_TAG:
		last_import_error = "invalid_state_tag_i64"
		return false

	_hop_seq = maxi(0, int(root_d.get("hop_seq", 0)))
	active_slot = clampi(int(root_d.get("active_slot", 0)), 0, MAX_SLOT_ID)
	var imp_scene := String(root_d.get("current_scene_id", "valley")).strip_edges().to_lower()
	if is_valid_realm_id(imp_scene):
		current_scene_id = imp_scene
	var imp_theme := String(root_d.get("active_theme_id", "fantasy")).strip_edges().to_lower()
	if imp_theme != "":
		active_theme_id = imp_theme
	_active_skin_id = resolve_skin_for_scene(current_scene_id)

	_slot_journals.clear()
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
			var sd: Dictionary = sv as Dictionary
			var cur_s := String(sd.get("current_scene", "valley")).strip_edges().to_lower()
			if not is_valid_realm_id(cur_s):
				cur_s = "valley"
			var visited_clean: Array[String] = []
			var raw_vis: Variant = sd.get("visited_realms", [])
			if raw_vis is Array:
				for rid: String in REALM_ORDER:
					if rid in (raw_vis as Array):
						visited_clean.append(rid)
			if visited_clean.is_empty():
				visited_clean.append(cur_s)
			var mask_recomputed := 0
			for vr: String in visited_clean:
				mask_recomputed |= realm_bit(vr)
			var log_clean: Array[Dictionary] = []
			var raw_log: Variant = sd.get("itinerary_log", [])
			if raw_log is Array:
				for item: Variant in (raw_log as Array):
					if item is Dictionary:
						var idict := item as Dictionary
						log_clean.append({
							"seq": int(idict.get("seq", 0)),
							"slot_id": int(idict.get("slot_id", sid)),
							"hop_id_i64": int(idict.get("hop_id_i64", 0)),
							"from_scene": String(idict.get("from_scene", "")).strip_edges().to_lower(),
							"to_scene": String(idict.get("to_scene", "")).strip_edges().to_lower(),
							"leagues": int(idict.get("leagues", 0)),
							"travel_time": String(idict.get("travel_time", "")),
							"theme_id": String(idict.get("theme_id", active_theme_id)),
							"skin_id": String(idict.get("skin_id", "hearthfolk")),
						})
			while log_clean.size() > MAX_LOG_ENTRIES:
				log_clean.remove_at(0)
			_slot_journals[sid] = {
				"slot_id": sid,
				"current_scene": cur_s,
				"visited_realms": visited_clean,
				"visited_mask": int(sd.get("visited_mask", mask_recomputed)) | mask_recomputed,
				"total_leagues": maxi(0, int(sd.get("total_leagues", 0))),
				"journeys_completed": maxi(0, int(sd.get("journeys_completed", 0))),
				"last_theme_id": String(sd.get("last_theme_id", active_theme_id)),
				"itinerary_log": log_clean,
			}

	if _ui_root != null and is_instance_valid(_ui_root):
		_refresh_ui()
		_apply_theme_and_layout()
	return true


func state_digest() -> String:
	return RealmRng.hash_variant(export_state_dict())
