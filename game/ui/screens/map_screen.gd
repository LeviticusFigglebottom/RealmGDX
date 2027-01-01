class_name MapScreen
extends Control
## G-10 & G-29 Local & World Map Screen (docs/UI_STYLE.md §1–§4, docs/UI_SCREENS.md §3.3).
##
## Driven live by:
##   - NoticeFeed (`map_marker` channel items, toasts, journal & notice-board alerts for `player_slot`)
##   - Chronicle  (optional live settlements, active situations, famine/fire/threat flags)
##   - Site descriptors (settlements, dungeons, crossings, roads, river & local landmarks)
##
## Features:
##   - The walked ground itself, drawn by a penman on vellum (ui/map/chart_ground.gd, chart_canvas.gd)
##   - The hero and his heading, the tracked quest's banner, his own pin (set_chart_source)
##   - Local vs World zoom toggle (&"local" | &"world")
##   - Legend, selected-site inspector with local rumour/crisis status & travel action callback
##   - Strictly MULTIPLAYER_READY: bound explicitly to `player_slot: int`, ZERO player singletons.

signal site_selected(player_slot: int, site_id: int)
signal travel_requested(player_slot: int, site_id: int, site: Dictionary)
signal zoom_mode_changed(player_slot: int, zoom_mode: StringName)
signal pin_added(player_slot: int, pin: Dictionary)
## He sets his one pin on the land (`at`: world x, z), or takes it away.
signal land_pinned(player_slot: int, at: Vector2, label: String)
signal land_unpinned(player_slot: int)
signal land_surveyed(player_slot: int)   # he looks about him: what he sees goes on the chart
signal land_marked(player_slot: int, kind: String)
signal close_asked()                       # its own Close, while the window's is away with the title
signal land_unmarked(player_slot: int, id: int)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const Page := preload("res://ui/screens/hub_page.gd")
const FormatLib := preload("res://core/chronicle_format.gd")
const Canvas := preload("res://ui/map/chart_canvas.gd")
const GoalMark := preload("res://ui/kit/goal_mark.gd")

const MARK_KINDS: Array[String] = ["danger", "harvest", "shelter", "cache", "errand"]      # chart_source.gd's
const ZOOM_LOCAL := &"local"
const ZOOM_WORLD := &"world"
const COUNTRY_SHAPE := 1.22              # the whole country is as broad as it is high: so is its frame, with a margin for the names
const COLUMN_DU := 264.0                 # the column beside the chart: its words and buttons go on to a second line, they never widen it
const MATTERS := ["shortage", "famine", "feud", "threat", "debt", "missing_person", "succession", "plot_forming", "caravan_missing", "ambition_blocked", "heresy", "siege",
	"lost_item", "fire", "opportunity", "crisis", "granary_burnt", "grain_relief", "raid_threat", "raiders_cleared"]
const TOWN_M := 85.0                     # within so much of its green he is in the town

var player_slot: int = 0
var actor_id: int = 0
var origin_culture: String = "neutral"
var is_dark_place: bool = false
var is_rot_site: bool = false
var text_scale: float = 1.0
var viewport_h_override: int = 0

var active_skin_id: String = "neutral"
var active_rot_ground: bool = false
var active_theme: Theme = null
var active_spec: Dictionary = {}
## Set by the hub host: the realm material this page is drawn in ("" = standing alone in its culture skin),
## and whether the page wears its culture skin inside the hub.
var page_material: String = ""
var page_culture_skin: bool = false
var _page_theme: Theme = null

var _notice_feed: NoticeFeed = null
var _chronicle: Object = null
var _command_bus: CommandBus = null
var _seq_provider: Callable = Callable()
var _local_seq: int = 0
var _travel_callback: Callable = Callable()

var _raw_sites: Array = []
var _sites: Array[Dictionary] = []
var _markers_by_site: Dictionary = {}        # site_id: int -> Array[Dictionary]
var _all_map_markers: Array[Dictionary] = []
var _manual_pins_by_slot: Dictionary = {}    # player_slot: int -> Array[Dictionary]
var _world_pins: Array[Dictionary] = []       # pins the journey laid (quests, contracts, the waypoint): {label, pos (0..1), kind}
var _zoom_mode: StringName = ZOOM_WORLD
var _selected_site_id: int = 0
var _current_site_id: int = 0
var _error_message: String = ""

var _ui_built: bool = false
var _frame: MarginContainer
var _eyebrow_lbl: Label
var _slot_lbl: Label
var _title_lbl: Label
var _btn_local: Button
var _btn_world: Button
var _btn_fold: Button
var _btn_close: Button
var _folded := false                           # the column beside the chart is put away
var _sky_lbl: Label
var _error_panel: PanelContainer
var _error_lbl: Label
var _canvas_panel: PanelContainer
var _map_canvas: Canvas
var _legend_box: HFlowContainer
var _keys_lbl: Label
var _split: HBoxContainer
var _left: VBoxContainer
var _side: VBoxContainer                       # beside the whole country: the legend and the keys, so that the sheet is as high as the page
var _chart_source := Callable()               # (sites) -> what chart_source.gd reads; asked while the page is up
var _chart := {}
var _chart_t := 0.0
var _inspector_panel: PanelContainer
var _inspector_scroll: ScrollContainer
var _inspector_box: VBoxContainer


static func tr_key(key: String) -> String:
	return ScreenWords.w(key)


func _ready() -> void:
	name = "MapScreen"
	rotation = 0.0
	_ensure_ui()
	apply_skin(origin_culture, is_dark_place, is_rot_site)
	refresh()


func bind(
	p_player_slot: int,
	p_notice_feed: NoticeFeed = null,
	p_chronicle: Object = null,
	p_sites: Array = [],
	p_origin_culture: String = "neutral",
	p_dark_place: bool = false,
	p_rot_site: bool = false,
	p_travel_callback: Callable = Callable(),
	p_command_bus: CommandBus = null,
	p_actor_id: int = 0,
	p_seq_provider: Callable = Callable()
) -> void:
	player_slot = p_player_slot
	_notice_feed = p_notice_feed
	_chronicle = p_chronicle
	_raw_sites = p_sites.duplicate(true)
	_travel_callback = p_travel_callback
	_command_bus = p_command_bus
	actor_id = p_actor_id
	_seq_provider = p_seq_provider
	origin_culture = p_origin_culture if p_origin_culture.strip_edges() != "" else "neutral"
	is_dark_place = p_dark_place
	is_rot_site = p_rot_site
	_selected_site_id = 0
	_current_site_id = 0
	_error_message = ""
	_ensure_ui()
	apply_skin(origin_culture, is_dark_place, is_rot_site)
	refresh()


func set_player_slot(p_slot: int) -> void:
	player_slot = p_slot
	refresh()


func set_sites(p_sites: Array) -> void:
	_raw_sites = p_sites.duplicate(true)
	refresh()


## The pins the journey laid for this slot (docs/slice/b1/PLACES.md): `pos` on the chart (0..1 like a site's), `label`,
## `kind` ("pin", or "waypoint" for where the pinned quest leads now). Drawn with the slot's own pins.
func set_world_pins(p_pins: Array) -> void:
	_world_pins.clear()
	for p_v: Variant in p_pins:
		if p_v is Dictionary and (p_v as Dictionary).get("pos") is Vector2:
			_world_pins.append((p_v as Dictionary).duplicate(true))
	_render_all()


func get_world_pins() -> Array[Dictionary]:
	return _world_pins.duplicate(true)


func set_travel_callback(cb: Callable) -> void:
	_travel_callback = cb


## Where the chart comes from: a Callable (sites: Array) -> Dictionary (ui/map/chart_source.gd). Without one (tests, no
## valley) the page shows blank vellum with its list of places.
func set_chart_source(cb: Callable) -> void:
	_chart_source = cb
	_read_chart()


func _read_chart() -> void:
	_chart = _chart_source.call(_sites) if _chart_source.is_valid() and is_visible_in_tree() else _chart
	_chart_t = 0.0
	if _ui_built:
		_sync_canvas()
		_keep_where_true()


## The words follow the chart: read again, they may name another place. The whole column is written only if they are not in it.
func _keep_where_true() -> void:
	var here := where_words()
	if here == "" or _inspector_box == null or not is_visible_in_tree():
		return
	var l := _inspector_box.find_child("WhereYouStand", true, false) as Label
	if l == null or _survey_shape() != _inspector_box.get_meta(&"survey", []):
		_render_inspector()
		return
	l.text = here
	_say_task_words()
	_say_survey()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree() and _chart_source.is_valid():
		_read_chart()
		_inspector_scroll.scroll_vertical = 0         # opened anew: where he stands comes first


## The hero may walk on behind the open page, and the ground may still be drying: looked at twice a second.
func _process(dt: float) -> void:
	_chart_t += dt
	if _chart_t > 0.5 and _chart_source.is_valid() and is_visible_in_tree():
		_read_chart()


func _chart_places() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _chart.has("places"):
		out.assign(_chart["places"])
		return out
	for s: Dictionary in _sites:
		out.append({"id": int(s["id"]), "name": String(s.get("name", "")), "at": ((s["pos"] as Vector2) - Vector2(0.5, 0.5)) * 2000.0,
			"kind": "town" if String(s.get("kind", "settlement")) == "settlement" else String(s["kind"]), "rank": 0, "known": true, "crisis": bool(s.get("has_crisis", false))})
	return out


func _on_land_clicked(at: Vector2) -> void:
	if not _chart_source.is_valid():
		return
	for p: Dictionary in _chart.get("pins", []):
		if (p["at"] as Vector2).distance_to(at) < _map_canvas.view().size.x * 0.03:
			land_unpinned.emit(player_slot)
			_read_chart()
			_render_inspector()
			return
	land_pinned.emit(player_slot, at, "")
	_read_chart()
	_render_inspector()


func set_error(msg: String) -> void:
	_error_message = msg.strip_edges()
	_sync_error_banner()


func clear_error() -> void:
	_error_message = ""
	_sync_error_banner()


func get_error() -> String:
	return _error_message


func get_zoom_mode() -> StringName:
	return _zoom_mode


func get_sites() -> Array[Dictionary]:
	return _sites.duplicate(true)


func get_map_markers() -> Array[Dictionary]:
	return _all_map_markers.duplicate(true)


func get_markers_for_site(site_id: int) -> Array[Dictionary]:
	var arr: Array = _markers_by_site.get(site_id, [])
	var out: Array[Dictionary] = []
	for item_v in arr:
		if item_v is Dictionary:
			out.append((item_v as Dictionary).duplicate(true))
	return out


func get_manual_pins() -> Array[Dictionary]:
	var arr: Array = _manual_pins_by_slot.get(player_slot, [])
	var out: Array[Dictionary] = []
	for p_v in arr:
		if p_v is Dictionary:
			out.append((p_v as Dictionary).duplicate(true))
	return out


func get_selected_site() -> Dictionary:
	for s: Dictionary in _sites:
		if int(s.get("id", 0)) == _selected_site_id:
			return s.duplicate(true)
	for p: Dictionary in _chart.get("places", []):          # a place of the valley he walks: no journey to it
		if int(p["id"]) == _selected_site_id and bool(p["known"]):
			var site := p.duplicate()
			site.merge({"local": true, "reachable": false}, true)
			return site
	return {}


func apply_skin(
	culture_id: String,
	p_dark_place: bool = false,
	p_rot_site: bool = false,
	p_text_scale: float = -1.0,
	p_viewport_h: int = 0
) -> String:
	_ensure_ui()
	origin_culture = culture_id if culture_id.strip_edges() != "" else "neutral"
	is_dark_place = p_dark_place
	is_rot_site = p_rot_site and p_dark_place
	if p_text_scale > 0.0:
		text_scale = p_text_scale
	if p_viewport_h > 0:
		viewport_h_override = p_viewport_h

	var ctx := {
		"origin_culture": origin_culture,
		"is_dark_place": is_dark_place,
		"dark_place": is_dark_place,
		"is_rot_site": is_rot_site,
		"rot_site": is_rot_site,
	}
	active_skin_id = SkinLib.resolve_skin_id("map", ctx)
	active_rot_ground = active_skin_id == "dark" and SkinLib.is_rot_ground_context("map", ctx)
	var vh: int = _effective_viewport_h()
	active_spec = SkinLib.get_skin_spec(active_skin_id, "", active_rot_ground)
	active_theme = SkinLib.build_theme(active_skin_id, text_scale, vh, "", active_rot_ground)

	_page_theme = Page.resolve_theme(page_material, page_culture_skin or active_skin_id == "dark", active_theme, text_scale)
	theme = _page_theme
	_frame.rotation = 0.0
	_render_all()
	return active_skin_id


func set_zoom_mode(mode: StringName) -> bool:
	if mode != ZOOM_LOCAL and mode != ZOOM_WORLD:
		set_error(ScreenWords.w("screen.map.unknown_map_zoom_mode", {"mode": String(mode)}))
		return false
	_zoom_mode = mode
	clear_error()
	_render_all()
	_map_canvas.lead_back()
	zoom_mode_changed.emit(player_slot, _zoom_mode)
	return true


func toggle_zoom_mode() -> StringName:
	set_zoom_mode(ZOOM_LOCAL if _zoom_mode == ZOOM_WORLD else ZOOM_WORLD)
	return _zoom_mode


func select_site(site_id: int) -> bool:
	for s: Dictionary in _sites:
		if int(s.get("id", 0)) == site_id:
			_selected_site_id = site_id
			_folded = false                       # what is known of it stands in the column
			clear_error()
			_render_all()
			_bring(site_id)
			_turn_to_chosen()
			site_selected.emit(player_slot, site_id)
			return true
	for p: Dictionary in _chart.get("places", []):
		if int(p["id"]) == site_id and bool(p["known"]):
			_selected_site_id = site_id
			_folded = false
			clear_error()
			_render_all()
			_bring(site_id)
			_turn_to_chosen()
			return true
	set_error(ScreenWords.w("screen.map.site_is_not_charted_on_this_map", {"site_id": site_id}))
	return false


## The column turns to what is known of the place he has just chosen: where he stands and his marks fill most of it.
func _turn_to_chosen() -> void:
	if not is_visible_in_tree():
		return
	await get_tree().process_frame                # the words are laid out first
	var rule := _inspector_box.get_node_or_null("ChosenRule") as Control
	var foot := _inspector_box.get_node_or_null("Foot") as Control
	if rule == null or foot == null:
		return
	for _i in 5:                                  # a wrapping line may find its height a frame later and push the section on
		var high := _inspector_scroll.size.y
		var full := foot.position.y - _inspector_box.get_theme_constant("separation")
		foot.custom_minimum_size.y = maxf(0.0, high - (foot.position.y - rule.position.y)) if full > high else 0.0       # room below, so that this section can stand at the top
		await get_tree().process_frame
		if not is_instance_valid(rule) or not rule.is_inside_tree():
			return
		if absf(rule.position.y - _inspector_scroll.scroll_vertical) >= 2.0:      # (at rest for one frame is not yet at rest)
			_inspector_scroll.scroll_vertical = int(rule.position.y)


## The chosen place comes onto the chart when it lies beyond its edge.
func _bring(site_id: int) -> void:
	for p: Dictionary in _chart_places():
		if int(p["id"]) == site_id and _map_canvas.sheet_rect().has_point(p["at"]):
			_map_canvas.bring(p["at"])


## Steps the selection to the next charted place (+1) or the one before (-1), wrapping. Returns the new site id.
func select_next_site(dir: int = 1) -> int:
	var all: Array[Dictionary] = _chart_places().filter(func(p: Dictionary) -> bool: return bool(p["known"]))
	if all.is_empty():
		return 0
	var idx := 0
	for i in all.size():
		if int(all[i]["id"]) == _selected_site_id:
			idx = i
			break
	var next: Dictionary = all[posmod(idx + dir, all.size())]
	select_site(int(next.get("id", 0)))
	return _selected_site_id


const CHART_KEYS := {&"map_closer": 0.7, &"map_farther": 1.0 / 0.7}


## The chart by keys and controller, whatever has the focus: closer, farther, back to him. A controller has no cursor on
## the chart: its `map_select_site` button (R3) steps through the charted places.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _map_canvas == null:
		return
	var done := false
	for a: StringName in CHART_KEYS:
		if InputMap.has_action(a) and event.is_action_pressed(a, true):
			_map_canvas.zoom_step(CHART_KEYS[a])
			done = true
	if InputMap.has_action(&"map_to_me") and event.is_action_pressed(&"map_to_me"):
		_map_canvas.to_me()
		done = true
	if done:
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventJoypadButton):
		return
	if InputMap.has_action(&"map_select_site") and event.is_action_pressed(&"map_select_site"):
		select_next_site(1)
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func add_manual_pin(label: String, norm_pos: Vector2) -> Dictionary:
	var clean_lbl: String = label.strip_edges()
	if clean_lbl == "":
		clean_lbl = ScreenWords.w("screen.map.waymark")
	if not _manual_pins_by_slot.has(player_slot):
		_manual_pins_by_slot[player_slot] = []
	var arr: Array = _manual_pins_by_slot[player_slot]
	var pid: String = "pin_%d_%d" % [player_slot, arr.size() + 1]
	var pin := {
		"pin_id": pid,
		"player_slot": player_slot,
		"label": clean_lbl,
		"pos": Vector2(clampf(norm_pos.x, 0.08, 0.92), clampf(norm_pos.y, 0.10, 0.90)),
		"confidence": 100,
	}
	arr.append(pin)
	_render_all()
	pin_added.emit(player_slot, pin.duplicate(true))
	return pin


func remove_manual_pin(pin_id: String) -> bool:
	if not _manual_pins_by_slot.has(player_slot):
		return false
	var arr: Array = _manual_pins_by_slot[player_slot]
	for i in arr.size():
		var p: Dictionary = arr[i]
		if String(p.get("pin_id", "")) == pin_id:
			arr.remove_at(i)
			_render_all()
			return true
	return false


func request_travel_to_selected() -> Dictionary:
	var site: Dictionary = get_selected_site()
	if site.is_empty():
		var err := tr_key("screen.map.uncharted")
		set_error(err)
		return {"ok": false, "error": err}
	var sid: int = int(site.get("id", 0))
	if bool(site.get("is_current", false)) or sid == _current_site_id:
		var err2 := tr_key("screen.map.err_same_place")
		set_error(err2)
		return {"ok": false, "error": err2}
	if String(site.get("no_road", "")) != "":
		set_error(String(site["no_road"]))
		return {"ok": false, "error": String(site["no_road"])}
	if not bool(site.get("reachable", true)):
		var err3 := tr_key("screen.map.err_unreachable")
		set_error(err3)
		return {"ok": false, "error": err3}

	# Optional CommandBus `&"travel_to"` emission (CommandOps BUILTIN req: ["place"])
	var emitted_cmd: GameCommand = null
	if _command_bus != null:
		var aid: int = actor_id
		if aid == 0 and _command_bus.slots != null:
			aid = _command_bus.slots.person_of(player_slot)
		var seq: int = _next_bus_seq()
		emitted_cmd = GameCommand.make(aid, &"travel_to", {
			"place": sid,
			"place_name": String(site.get("name", "")),
		}, player_slot, seq)
		var bus_err: String = _command_bus.submit(emitted_cmd)
		if bus_err != "":
			set_error(bus_err)
			return {"ok": false, "error": bus_err, "command": emitted_cmd}

	var cb_result: Variant = null
	if _travel_callback.is_valid():
		cb_result = _travel_callback.call(player_slot, sid, site.duplicate(true))
		if cb_result is Dictionary and not bool((cb_result as Dictionary).get("ok", true)):
			var cb_err: String = String((cb_result as Dictionary).get("error", ScreenWords.w("screen.map.travel_failed")))
			set_error(cb_err)
			return {"ok": false, "error": cb_err, "callback_result": cb_result}

	clear_error()
	travel_requested.emit(player_slot, sid, site.duplicate(true))
	return {"ok": true, "player_slot": player_slot, "site_id": sid, "site": site, "command": emitted_cmd, "callback_result": cb_result}


var held := false        # the host lays several things before it: it is made once, when all of them lie there (PlayerScreensHost._fill_held)


func refresh() -> void:
	if held:
		return
	_ensure_ui()
	_sites.clear()
	_markers_by_site.clear()
	_all_map_markers.clear()

	# 1. Gather live map_marker items for this player_slot from NoticeFeed
	_collect_notice_feed_markers()

	# 2. Build site list from explicit descriptors and/or live Chronicle settlements
	var built: Array[Dictionary] = []
	var chron_by_id: Dictionary = {}
	var chron_sits_by_place: Dictionary = {}
	if _chronicle != null and _chronicle.has_method(&"get_settlements"):
		for s_v in _chronicle.get_settlements():
			if s_v is Dictionary:
				chron_by_id[int((s_v as Dictionary).get("id", 0))] = s_v
		if _chronicle.has_method(&"view"):
			var v: Object = _chronicle.view()
			if v != null and v.has_method(&"get_active_situations"):
				for sit_v in v.get_active_situations(0):
					if sit_v is Dictionary:
						var pid: int = int((sit_v as Dictionary).get("place", 0))
						if not chron_sits_by_place.has(pid):
							chron_sits_by_place[pid] = []
						(chron_sits_by_place[pid] as Array).append(sit_v)

	if not _raw_sites.is_empty():
		for idx in _raw_sites.size():
			var rs_v: Variant = _raw_sites[idx]
			if not (rs_v is Dictionary):
				continue
			var rs: Dictionary = (rs_v as Dictionary).duplicate(true)
			var sid: int = int(rs.get("id", idx + 1))
			rs["id"] = sid
			if not rs.has("pos") or not (rs["pos"] is Vector2):
				rs["pos"] = _deterministic_pos_for_id(sid, idx, _raw_sites.size())
			if chron_by_id.has(sid):
				var cs: Dictionary = chron_by_id[sid]
				if not rs.has("population"):
					rs["population"] = int(cs.get("population", 0))
				rs["famine"] = bool(rs.get("famine", cs.get("famine", false)))
				rs["fire"] = bool(rs.get("fire", cs.get("fire", false)))
			built.append(_enrich_site(rs, chron_sits_by_place))
	elif not chron_by_id.is_empty():
		var ids: Array = chron_by_id.keys()
		ids.sort()
		var cap: int = mini(8, ids.size())
		for i in cap:
			var sid: int = int(ids[i])
			var cs: Dictionary = chron_by_id[sid]
			var roads: Array[int] = []
			if i > 0:
				roads.append(int(ids[i - 1]))
			if i + 1 < cap:
				roads.append(int(ids[i + 1]))
			var desc := {
				"id": sid,
				"name": ChronicleFormat.tell_twin(String(cs.get("name", ScreenWords.w("screen.map.settlement", {"i": i + 1})))),
				"kind": "settlement",
				"biome": ScreenWords.w("screen.map.valley"),
				"culture": origin_culture,
				"tier": int(cs.get("tier", 1)),
				"population": int(cs.get("population", 0)),
				"famine": bool(cs.get("famine", false)),
				"fire": bool(cs.get("fire", false)),
				"pos": _deterministic_pos_for_id(sid, i, cap),
				"roads": roads,
				"is_current": (i == 0),
				"reachable": true,
			}
			built.append(_enrich_site(desc, chron_sits_by_place))

	_sites = built

	# Resolve current & selected site cleanly
	_current_site_id = 0
	var sel_found := false
	for s: Dictionary in _sites:
		var sid: int = int(s.get("id", 0))
		if bool(s.get("is_current", false)):
			_current_site_id = sid
		if sid == _selected_site_id:
			sel_found = true
	if _current_site_id == 0 and not _sites.is_empty():
		_current_site_id = int(_sites[0].get("id", 0))
	if not sel_found:
		_selected_site_id = 0
		# Prefer a site with a live map_marker crisis so the inspector highlights live activity first
		for s: Dictionary in _sites:
			if bool(s.get("has_crisis", false)):
				_selected_site_id = int(s.get("id", 0))
				break
		if _selected_site_id == 0 and not _sites.is_empty():
			_selected_site_id = int(_sites[0].get("id", 0))

	if visible and _chart_source.is_valid():          # the window opens after the page is laid out: read now, it is laid out once
		_chart = _chart_source.call(_sites)
	_render_all()


# ------------------------------------------------------------------------------
# Internal data collection & helpers
# ------------------------------------------------------------------------------

func _collect_notice_feed_markers() -> void:
	if _notice_feed == null or not _notice_feed.has_slot(player_slot):
		return
	var seen: Dictionary = {}
	var sources: Array = []
	for t_v in _notice_feed.get_toasts(player_slot):
		if t_v is Dictionary:
			sources.append(t_v)
	for pt_v in _notice_feed.get_pending_toasts(player_slot):
		if pt_v is Dictionary:
			sources.append(pt_v)
	for j_v in _notice_feed.get_journal(player_slot):
		if j_v is Dictionary:
			sources.append(j_v)
	# Also inspect notice boards for known site IDs
	for rs_v in _raw_sites:
		if rs_v is Dictionary:
			var rsid: int = int((rs_v as Dictionary).get("id", 0))
			if rsid != 0:
				for nb_v in _notice_feed.get_notice_board(player_slot, rsid):
					if nb_v is Dictionary:
						sources.append(nb_v)
	# Also inspect any arrival_queues entries (via to_dict read-only snapshot) that carry map_marker!
	var snap: Dictionary = _notice_feed.to_dict(player_slot)
	var aq: Variant = snap.get("arrival_queues", {})
	if aq is Dictionary:
		for k in (aq as Dictionary).keys():
			var qlist: Variant = (aq as Dictionary)[k]
			if qlist is Array:
				for qi_v in (qlist as Array):
					if qi_v is Dictionary:
						sources.append(qi_v)

	for item_v in sources:
		var item: Dictionary = item_v
		var ekey: String = String(item.get("entry_key", ""))
		var channels: Array = item.get("channels", [])
		var is_map_marker: bool = ("map_marker" in channels) or _entry_has_map_marker(ekey)
		if not is_map_marker:
			continue
		var sid: int = int(item.get("settlement_id", 0))
		var ev_id: int = int(item.get("event_id", 0))
		var txt: String = String(item.get("text", "")).strip_edges()
		var dedup: String = "%d|%s|%d|%s" % [sid, ekey, ev_id, txt]
		if seen.has(dedup):
			continue
		seen[dedup] = true
		var rec := {
			"settlement_id": sid,
			"entry_key": ekey,
			"event_id": ev_id,
			"tick": int(item.get("tick", 0)),
			"date": FormatLib.format_tick_short(int(item.get("tick", 0))),
			"text": txt,
			"player_caused": bool(item.get("player_caused", false)),
			"marker_kind": _classify_marker_kind(ekey),
		}
		_all_map_markers.append(rec)
		if not _markers_by_site.has(sid):
			_markers_by_site[sid] = []
		(_markers_by_site[sid] as Array).append(rec)


func _entry_has_map_marker(entry_key: String) -> bool:
	if _notice_feed == null or entry_key == "":
		return false
	var ent: Dictionary = {}
	if entry_key.begins_with("deed."):
		ent = _notice_feed.entry_for_deed(entry_key)
	elif entry_key.begins_with("event."):
		ent = _notice_feed.entry_for_event(entry_key)
	elif entry_key.begins_with("situation."):
		var parts := entry_key.split(".")
		if parts.size() >= 3:
			ent = _notice_feed.entry_for_situation(parts[1], parts[2])
	var chs: Array = ent.get("channels", [])
	return "map_marker" in chs


static func _classify_marker_kind(entry_key: String) -> String:
	var k := entry_key.to_lower()
	if k.contains("arson") or k.contains("fire") or k.contains("burn") or k.contains("sack"):
		return "fire"
	if k.contains("raid") or k.contains("threat") or k.contains("battle") or k.contains("war") or k.contains("siege"):
		return "conflict"
	if k.contains("shortage") or k.contains("famine") or k.contains("caravan"):
		return "shortage"
	if k.contains("build") or k.contains("repair"):
		return "landmark"
	return "crisis"


func _enrich_site(site: Dictionary, chron_sits_by_place: Dictionary) -> Dictionary:
	var sid: int = int(site.get("id", 0))
	var markers: Array = _markers_by_site.get(sid, [])
	var sits: Array = chron_sits_by_place.get(sid, [])
	var has_crisis: bool = (not markers.is_empty()) or bool(site.get("famine", false)) or bool(site.get("fire", false)) or (not sits.is_empty()) or String(site.get("status", "")).to_lower() in ["crisis", "besieged", "famine", "fire", "raided"]
	site["markers"] = markers.duplicate(true)
	site["has_crisis"] = has_crisis
	if not site.has("status") or String(site["status"]).strip_edges() == "":
		if bool(site.get("fire", false)):
			site["status"] = ScreenWords.w("screen.map.fire")
		elif bool(site.get("famine", false)):
			site["status"] = ScreenWords.w("screen.map.famine")
		elif not markers.is_empty():
			site["status"] = ScreenWords.w("screen.map.crisis")
		elif not sits.is_empty():
			site["status"] = String((sits[0] as Dictionary).get("kind_token", ScreenWords.w("screen.map.crisis"))).replace("_", " ").capitalize()
		elif String(site.get("kind", "settlement")) == "dungeon":
			site["status"] = ScreenWords.w("screen.map.hostile")
		else:
			site["status"] = ScreenWords.w("screen.map.calm")
	if not site.has("reachable"):
		site["reachable"] = true
	return site


static func _deterministic_pos_for_id(site_id: int, idx: int, total: int) -> Vector2:
	var cols: int = maxi(2, int(ceil(sqrt(float(maxi(1, total))))))
	@warning_ignore("integer_division")
	var row: int = idx / cols
	var col: int = idx % cols
	var rows: int = maxi(1, int(ceil(float(maxi(1, total)) / float(cols))))
	var jx: float = (float(RealmRng.draw_u64(42, site_id, 7, idx, 0) & 0xFF) / 255.0 - 0.5) * 0.10
	var jy: float = (float(RealmRng.draw_u64(42, site_id, 7, idx, 1) & 0xFF) / 255.0 - 0.5) * 0.10
	var bx: float = 0.18 + (float(col) / float(maxi(1, cols - 1))) * 0.64
	var by: float = 0.22 + (float(row) / float(maxi(1, rows - 1))) * 0.56 if rows > 1 else 0.50
	return Vector2(clampf(bx + jx, 0.14, 0.86), clampf(by + jy, 0.18, 0.80))


func _next_bus_seq() -> int:
	if _seq_provider.is_valid():
		return int(_seq_provider.call(player_slot))
	if _command_bus != null and _command_bus.slots != null and _command_bus.slots.is_active(player_slot):
		return int(_command_bus.slots.row(player_slot).get("last_client_seq", 0)) + 1
	_local_seq += 1
	return _local_seq


# ------------------------------------------------------------------------------
# UI construction & rendering
# ------------------------------------------------------------------------------

func _effective_viewport_h() -> int:
	if viewport_h_override > 0:
		return viewport_h_override
	var vp := get_viewport()
	if vp != null:
		var sz := vp.get_visible_rect().size
		if sz.y > 0.0:
			return int(round(sz.y))
	return 900


## The Theme this page is drawn with (the hub window's material, or the culture skin when it stands alone).
func page_theme() -> Theme:
	return _page_theme if _page_theme != null else active_theme


func page_title() -> String:
	return tr_key("screen.map.title_local") if _zoom_mode == ZOOM_LOCAL else tr_key("screen.map.title_world")


func page_subtitle() -> String:
	var site: Dictionary = get_selected_site()
	return String(site.get("name", "")) if not site.is_empty() else ""


## Chart colours: the realm material's page and ink in the hub, the culture skin's when standing alone.
func _chart_colors() -> Dictionary:
	var th: Theme = page_theme()
	if th != null and th.has_meta("realm_material"):
		return {
			"ground_color": th.get_meta("ground_color"), "ink_color": th.get_meta("ink_color"),
			"muted_ink_color": th.get_meta("muted_ink_color"), "accent_color": th.get_meta("accent_color"),
			"metal_color": Color("#8a6a2c"),
		}
	return active_spec


func _ensure_ui() -> void:
	if _ui_built:
		return
	_ui_built = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	# The hub window is the frame and the title bar; this container only lays the page out.
	_frame = MarginContainer.new()
	_frame.name = "MapFrame"
	_frame.anchor_right = 1.0
	_frame.anchor_bottom = 1.0
	Page.bare_frame(_frame)
	_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_frame.rotation = 0.0
	add_child(_frame)

	var root_v := VBoxContainer.new()
	root_v.name = "MapColumn"
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 8)
	_frame.add_child(root_v)

	# Kept for callers that read them; the window shows the title.
	_eyebrow_lbl = Label.new()
	_eyebrow_lbl.name = "MapEyebrow"
	_eyebrow_lbl.visible = false
	root_v.add_child(_eyebrow_lbl)
	_slot_lbl = Label.new()
	_slot_lbl.name = "MapSlotLabel"
	_slot_lbl.visible = false
	root_v.add_child(_slot_lbl)
	_title_lbl = Label.new()
	_title_lbl.name = "MapTitle"
	_title_lbl.text = tr_key("screen.map.title_world")
	_title_lbl.visible = false
	root_v.add_child(_title_lbl)

	# Toolbar: how near the chart is drawn.
	var zoom_row := Page.WordRow.new()
	zoom_row.name = "ZoomToggleRow"
	zoom_row.separation = 6
	root_v.add_child(zoom_row)

	var zoom_cap := Label.new()
	zoom_cap.name = "ZoomCaption"
	zoom_cap.theme_type_variation = "SectionLabel"
	zoom_cap.text = ScreenWords.w("screen.map.chart")
	zoom_cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	zoom_row.add_child(zoom_cap)

	_btn_local = Button.new()
	_btn_local.name = "LocalZoomButton"
	_btn_local.text = tr_key("screen.map.near")
	_btn_local.custom_minimum_size = Vector2(150, 0)
	_btn_local.pressed.connect(set_zoom_mode.bind(ZOOM_LOCAL))
	zoom_row.add_child(_btn_local)

	_btn_world = Button.new()
	_btn_world.name = "WorldZoomButton"
	_btn_world.text = tr_key("screen.map.whole_valley")
	_btn_world.custom_minimum_size = Vector2(150, 0)
	_btn_world.pressed.connect(set_zoom_mode.bind(ZOOM_WORLD))
	zoom_row.add_child(_btn_world)
	_btn_fold = Button.new()
	_btn_fold.name = "FoldButton"
	_btn_fold.custom_minimum_size = Vector2(184, 0)      # wide enough for either of its words
	_btn_fold.pressed.connect(func() -> void: fold_column(not _folded))
	zoom_row.add_child(_btn_fold)
	_btn_signs = Button.new()
	_btn_signs.name = "SignsButton"
	_btn_signs.custom_minimum_size = Vector2(130, 0)
	_btn_signs.pressed.connect(func() -> void: show_signs(not _signs))
	zoom_row.add_child(_btn_signs)
	_sky_lbl = Label.new()
	_sky_lbl.name = "SkyLine"
	_sky_lbl.theme_type_variation = "SubtitleLabel"
	_sky_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sky_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_sky_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sky_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	zoom_row.add_child(_sky_lbl)
	_btn_close = Button.new()                         # the window's own is away with its title while the country has all of it
	_btn_close.name = "MapCloseButton"
	_btn_close.text = ScreenWords.w("screen.hub.close")
	_btn_close.visible = false
	_btn_close.pressed.connect(func() -> void: close_asked.emit())
	zoom_row.add_child(_btn_close)

	_error_panel = PanelContainer.new()
	_error_panel.name = "ErrorBanner"
	_error_panel.theme_type_variation = "InnerRecessPanel"
	_error_panel.visible = false
	root_v.add_child(_error_panel)

	_error_lbl = Label.new()
	_error_lbl.name = "ErrorText"
	_error_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error_lbl.custom_minimum_size = Vector2(120, 0)
	_error_panel.add_child(_error_lbl)

	# Split body: Left Cartographic Canvas | Right Legend & Selected-Site Inspector
	var split := HBoxContainer.new()
	split.name = "MapSplit"
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 8)
	root_v.add_child(split)

	_canvas_panel = PanelContainer.new()
	_canvas_panel.name = "MapCanvasPanel"
	_canvas_panel.theme_type_variation = "InnerRecessPanel"
	_canvas_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas_panel.clip_contents = true
	var left := VBoxContainer.new()
	left.name = "ChartColumn"
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 4)
	split.add_child(left)
	left.add_child(_canvas_panel)
	_legend_box = HFlowContainer.new()              # one line under the chart
	_legend_box.name = "LegendBox"
	_legend_box.add_theme_constant_override("h_separation", 14)
	_legend_box.add_theme_constant_override("v_separation", 0)
	left.add_child(_legend_box)
	_keys_lbl = Label.new()
	_keys_lbl.name = "ChartKeys"
	_keys_lbl.theme_type_variation = "SubtitleLabel"
	_keys_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_keys_lbl.custom_minimum_size = Vector2(120, 0)
	left.add_child(_keys_lbl)

	PlayerController._ensure_actions()      # keys come from data/input/actions.json, nowhere else
	_map_canvas = Canvas.new()
	_map_canvas.name = "CartographicCanvas"
	_map_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_canvas.custom_minimum_size = Vector2(CHART_LEAST, 160)
	_map_canvas.site_clicked.connect(select_site)
	_map_canvas.land_clicked.connect(_on_land_clicked)
	_map_canvas.held_changed.connect(_say_keys)
	_map_canvas.focus_entered.connect(_say_keys)
	_map_canvas.focus_exited.connect(_say_keys)
	_canvas_panel.add_child(_map_canvas)

	_split = split
	_left = left
	_side = VBoxContainer.new()
	_side.name = "LegendColumn"
	_side.add_theme_constant_override("separation", 6)
	_side.visible = false
	split.add_child(_side)
	split.resized.connect(_shape_page)

	_inspector_panel = PanelContainer.new()
	_inspector_panel.name = "SiteInspectorPanel"
	_inspector_panel.theme_type_variation = "LeafPanel"
	_inspector_panel.clip_contents = true
	_inspector_panel.size_flags_horizontal = Control.SIZE_FILL
	_inspector_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(_inspector_panel)

	_inspector_scroll = ScrollContainer.new()
	_inspector_scroll.name = "InspectorScroll"
	_inspector_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inspector_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_inspector_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_column = VBoxContainer.new()
	_column.name = "InspectorColumn"
	_column.add_theme_constant_override("separation", 4)
	_inspector_panel.add_child(_column)
	_column.add_child(_inspector_scroll)

	_inspector_box = VBoxContainer.new()
	_inspector_box.name = "InspectorBody"
	_inspector_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inspector_box.add_theme_constant_override("separation", 5)
	_inspector_scroll.add_child(_inspector_box)


func _sync_error_banner() -> void:
	if not _ui_built:
		return
	_error_panel.visible = _error_message != ""
	_error_lbl.text = _error_message


func _clear_box(box: Node) -> void:
	for ch in box.get_children():
		box.remove_child(ch)
		ch.queue_free()


func _render_all() -> void:
	if not _ui_built:
		return
	_sync_error_banner()
	_eyebrow_lbl.text = String(active_spec.get("display_name", active_skin_id))
	_slot_lbl.text = ScreenWords.wp("screen.map.markers", _all_map_markers.size())
	_title_lbl.text = tr_key("screen.map.title_local") if _zoom_mode == ZOOM_LOCAL else tr_key("screen.map.title_world")
	Page.toolbar_button(_btn_local, page_theme(), text_scale, _zoom_mode == ZOOM_LOCAL)
	for b: Button in [_btn_local, _btn_world]:
		b.custom_minimum_size.x = 150.0 * maxf(1.0, text_scale)
	Page.toolbar_button(_btn_world, page_theme(), text_scale, _zoom_mode == ZOOM_WORLD)
	Page.toolbar_button(_btn_fold, page_theme(), text_scale, false)
	Page.toolbar_button(_btn_signs, page_theme(), text_scale, _signs)
	_btn_signs.text = _words("signs")
	Page.toolbar_button(_btn_close, page_theme(), text_scale, false)
	_btn_fold.text = _words("unfold" if _folded else "fold")
	_btn_close.visible = wants_window()
	_btn_world.text = tr_key("screen.map.whole_country" if _chart.has("finer") else "screen.map.whole_valley")

	_sync_canvas()
	_render_inspector()


## The whole country asks for all of the window: the title and the tabs leave it their height.
func wants_window() -> bool:
	return _zoom_mode == ZOOM_WORLD and _chart.has("finer")


## The column beside the chart folded away, or out again.
func fold_column(on: bool) -> void:
	_folded = on
	_render_all()


## What the signs on the chart mean, beside it: shown when he asks, for each says its word when he points at it.
func show_signs(on: bool) -> void:
	_signs = on
	_sync_legend()
	_render_all()


## The legend stands beside the chart in a narrow strip, so that the paper has the page's height. The whole country is square: its
## frame is, and what the frame leaves goes to the column. Near, the chart has all the breadth beside the two. With the column folded away the
## chart has all of it.
static var planted_legend_below := false      # tests: the legend under the chart, as it was near
static var planted_legend_beside := false     # tests: beside it in every window, as it was until 30 December
const CHART_LEAST := 220.0
const SIGNS: Array[String] = ["hero", "goal", "call", "pin", "mark", "town", "dungeon", "landmark", "been", "seen", "heard", "hint", "off"]
var _signs := false                           # the legend is unfolded
var _btn_signs: Button
var _column: VBoxContainer                    # what he reads beside the chart; over the whole country the keys stand at its foot


## The width the row of chart, legend and column has to be seen in: what of it stands past an edge that cuts it is none.
func _room_px() -> float:
	var ends := _split.get_global_rect().end.x
	var past := 0.0
	var up := _split.get_parent()
	while up is Control:
		if (up as Control).clip_contents or up is ScrollContainer:
			past = maxf(past, ends - (up as Control).get_global_rect().end.x)
		up = up.get_parent()
	return _split.size.x - past


func _shape_page() -> void:
	var square := wants_window()
	var side := 120.0 if _signs else 0.0
	for c: Control in _legend_box.get_children() if _signs else []:
		side = maxf(side, c.get_combined_minimum_size().x)
	_legend_box.visible = _signs
	# Beside the chart the legend leaves it its height, where all three have room; in a small window at a large text the page grew past
	# the window's edge with them, and there it stands under the chart.
	var gap := float(_split.get_theme_constant("separation"))
	var column := 0.0 if _folded else _inspector_panel.get_combined_minimum_size().x + gap
	var room := _room_px() >= CHART_LEAST + _canvas_panel.get_combined_minimum_size().x - _map_canvas.get_combined_minimum_size().x + gap + side + column
	var beside := _signs and _chart.has("finer") and not planted_legend_below and (room or planted_legend_beside)
	if beside != _side.visible:
		_side.visible = beside
		_legend_box.reparent(_side if beside else _left)
	var foot: Node = _column if square and not _folded else _left      # the country is square: its height is all it has
	if _keys_lbl.get_parent() != foot:
		_keys_lbl.reparent(foot)
	_inspector_panel.visible = not _folded
	_left.size_flags_horizontal = Control.SIZE_FILL if square and not _folded else Control.SIZE_EXPAND_FILL
	_inspector_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL if square else Control.SIZE_FILL
	var wide := 0.0
	_side.custom_minimum_size.x = side if beside else 0.0
	if square and not _folded:
		wide = maxf(CHART_LEAST, floorf(minf(_split.size.y * COUNTRY_SHAPE, _split.size.x - _side.custom_minimum_size.x - _inspector_panel.get_combined_minimum_size().x - _split.get_theme_constant("separation") * (2.0 if beside else 1.0))))
	if _left.custom_minimum_size.x != wide:
		_left.custom_minimum_size.x = wide


func _sync_canvas() -> void:
	var th := page_theme()
	var pins: Array[Dictionary] = []
	pins.assign(_chart.get("pins", []) + _chart.get("marks", []))
	for p: Dictionary in get_manual_pins() + _world_pins:
		var pin_kind := String(p.get("kind", "pin"))
		if pin_kind != "waypoint" and not (_chart.has("pins") and (pin_kind in ["pin", "note", "danger"] or pin_kind.begins_with("rumour_"))):      # the chart has those itself
			pins.append({"at": p.get("at", ((p["pos"] as Vector2) - Vector2(0.5, 0.5)) * 2000.0), "label": String(p.get("label", "")), "kind": String(p.get("kind", "pin"))})
	_map_canvas.near = _zoom_mode == ZOOM_LOCAL
	_map_canvas.ground = _chart.get("ground", null)
	_map_canvas.finer = _chart.get("finer", Callable())
	_map_canvas.places = _chart_places()
	_map_canvas.lands.assign(_chart.get("lands", []))
	_map_canvas.to_come = _chart.get("to_come", PackedVector2Array())
	_map_canvas.hero = _chart.get("hero", {})
	_map_canvas.goal = _chart.get("goal", {})
	_map_canvas.pins = pins
	_map_canvas.selected_id = _selected_site_id
	_map_canvas.text_scale = text_scale
	_map_canvas.houses.assign(_chart.get("houses", []))
	var signs := {}
	for k: String in SIGNS:
		signs[k] = _words("legend." + k)
	_map_canvas.words = {"scale": _words("scale"), "you": _words("legend.hero"), "drawing": _words("drawing"), "signs": signs}
	_map_canvas.name_font = th.get_font("font", "HeadingLabel") if th != null else null
	_map_canvas.small_font = th.get_font("font", "Label") if th != null else null
	_map_canvas.set_fog(_chart.get("fog", null))
	_shape_page()
	_map_canvas.redraw()
	_map_canvas.ask_finer()
	_sync_legend.call_deferred()
	_say_keys()


static func _words(key: String) -> String:
	return UiPanelModel.shared_strings().tr_key("screen.map." + key)


## How the chart is moved, by the keys he has now; with a controller, what the hand on it does.
func _say_keys() -> void:
	var key := "keys_held" if _map_canvas.held else ("keys_focus" if InputDeviceMode.is_pad(player_slot) or _map_canvas.has_focus() else "keys")
	_keys_lbl.text = InputPrompt.fill(_words(key), player_slot)


## The legend names what stands on the chart now, each with its own sign.
func _sync_legend() -> void:
	if not is_instance_valid(_legend_box):
		return
	var kinds := _map_canvas.shown_kinds()
	if _legend_box.get_meta(&"kinds", []) == kinds and _legend_box.get_child_count() > 0:
		return
	_legend_box.set_meta(&"kinds", kinds)
	_clear_box(_legend_box)
	var u := Page.Metrics.font(16, text_scale, 14) / 16.0
	for k: String in SIGNS:
		if not kinds.has(k):
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		var sign := Control.new()
		sign.custom_minimum_size = Vector2(26, 24) * u
		sign.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sign.draw.connect(_draw_legend_sign.bind(sign, k, u))
		row.add_child(sign)
		var l := Label.new()
		l.text = _words("legend." + k)
		row.add_child(l)
		_legend_box.add_child(row)
	_shape_page()


func _draw_legend_sign(ci: Control, k: String, u: float) -> void:
	var c := ci.size * 0.5
	var tall := k in ["goal", "pin", "call"]
	_map_canvas.draw_sign(ci, k, c + Vector2(0, (11.0 if tall else 0.0) * u), (21.0 if tall else 15.0) * u)


func _render_inspector() -> void:
	var held := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var held_name := held.name if held != null and _inspector_box.is_ancestor_of(held) else &""
	var rule := _inspector_box.get_node_or_null("ChosenRule") as Control
	var foot := _inspector_box.get_node_or_null("Foot") as Control
	var turned := rule != null and _inspector_scroll.scroll_vertical > 0 and absf(rule.position.y - _inspector_scroll.scroll_vertical) < 2.0
	var room := foot.custom_minimum_size.y if foot != null else 0.0
	_clear_box(_inspector_box)
	if not _write_reading():
		_write_inspector()
		_list_readings()
	foot = Control.new()
	foot.name = "Foot"
	foot.custom_minimum_size.y = room if turned else 0.0
	_inspector_box.add_child(foot)
	if turned:                                    # it stood at the head of the chosen place, and does so with the new words
		_turn_to_chosen()
	if held_name != &"":                          # the pad stays where it was
		var again := _inspector_box.find_child(held_name, true, false) as Button
		if again != null and not again.disabled:
			again.grab_focus.call_deferred()


## (player_slot) -> what he has read below ground, by place (SiteReadings.places). It stands beside the chart: a list, and each place's texts.
var places_read := Callable()
var _reading_of := ""


func _list_readings() -> void:
	var of: Array = places_read.call(player_slot) if places_read.is_valid() else []
	if of.is_empty():
		return
	_inspector_box.add_child(HSeparator.new())
	_inspector_box.add_child(Page.line(tr_key("screen.map.read_there"), "SectionLabel"))
	for p: Dictionary in of:
		var b := Button.new()
		b.name = "Read_%s" % String(p["site_id"]).validate_node_name()
		b.text = String(p["title"])
		b.pressed.connect(open_reading.bind(String(p["site_id"])))
		_inspector_box.add_child(b)
		Page.list_row(b, page_theme(), text_scale, false)


func open_reading(site_id: String) -> void:
	_reading_of = site_id
	for p: Dictionary in _chart.get("places", []):
		if String(p.get("key", "")) == site_id and site_id != "":
			select_site(int(p["id"]))
			break
	_render_inspector()
	_inspector_scroll.scroll_vertical = 0
	var back := _inspector_box.get_node_or_null("BackToMap") as Button
	if back != null:
		back.grab_focus()


func _write_reading() -> bool:
	if _reading_of == "" or not places_read.is_valid():
		return false
	for p: Dictionary in places_read.call(player_slot):
		if String(p["site_id"]) == _reading_of:
			var back := Button.new()
			back.name = "BackToMap"
			back.text = tr_key("screen.map.back_from_reading")
			Page.word_tab(back, page_theme(), text_scale, false)
			back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			back.pressed.connect(open_reading.bind(""))
			_inspector_box.add_child(back)
			JournalScreen.write_place(_inspector_box, p)
			return true
	_reading_of = ""
	return false


func _write_inspector() -> void:
	_inspector_panel.custom_minimum_size.x = COLUMN_DU * lerpf(1.0, text_scale, 0.22)
	_say_where()
	_say_task()
	_offer_survey()

	if _inspector_box.get_child_count() > 0:
		var rule := HSeparator.new()
		rule.name = "ChosenRule"
		_inspector_box.add_child(rule)

	var site: Dictionary = get_selected_site()
	if site.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.name = "UnchartedLabel"
		empty_lbl.theme_type_variation = "SubtitleLabel"
		empty_lbl.text = tr_key("screen.map.uncharted")
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.custom_minimum_size = Vector2(80, 0)
		_inspector_box.add_child(empty_lbl)
		return

	if bool(site.get("local", false)):
		_render_local_place(site)
		return
	var kind_s: String = String(site.get("kind", "settlement"))
	var status_s: String = String(site.get("status", ScreenWords.w("screen.map.calm")))
	var has_crisis: bool = bool(site.get("has_crisis", false))

	var stitle := Label.new()
	stitle.name = "SelectedSiteTitle"
	stitle.theme_type_variation = "HeadingLabel"
	stitle.text = String(site.get("name", ScreenWords.w("screen.map.unknown_place")))
	stitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stitle.custom_minimum_size = Vector2(80, 0)
	_inspector_box.add_child(stitle)
	var matters := matters_of(status_s)
	_said("WhatItIs", false).text = " ".join(PackedStringArray([town_words(site, origin_culture) if kind_s == "settlement" else _words("is.dungeon" if kind_s == "dungeon" else "is.landmark")] + matters))
	for p: Dictionary in _chart.get("places", []):
		if int(p["id"]) == int(site["id"]):
			_say_quest(p["at"], TOWN_M if kind_s == "settlement" else 14.0)

	# Local rumour & live map_marker alerts
	var markers: Array = site.get("markers", [])
	var rumour_s: String = String(site.get("rumour", "")).strip_edges()
	if not markers.is_empty() or rumour_s != "" or matters.is_empty():         # the roads are not quiet when he has just been told of a matter
		var ahdr := Label.new()
		ahdr.theme_type_variation = "SectionLabel"
		ahdr.text = tr_key("screen.map.word_from_the_road")
		_inspector_box.add_child(ahdr)
	if not matters.is_empty() and markers.is_empty() and rumour_s == "":
		pass
	elif markers.is_empty() and rumour_s == "":
		var quiet := Label.new()
		quiet.theme_type_variation = "SubtitleLabel"
		quiet.text = tr_key("screen.map.the_roads_are_quiet_no_word")
		quiet.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		quiet.custom_minimum_size = Vector2(80, 0)
		_inspector_box.add_child(quiet)
	else:
		for m_v in markers:
			if not (m_v is Dictionary):
				continue
			var m: Dictionary = m_v
			var ml := Label.new()
			ml.text = "! %s: %s" % [Page.plain_name(String(m.get("marker_kind", "crisis"))), String(m.get("text", ""))]
			ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ml.custom_minimum_size = Vector2(80, 0)
			_inspector_box.add_child(ml)
		if rumour_s != "":
			var rl := Label.new()
			rl.theme_type_variation = "SubtitleLabel"
			rl.text = VoiceWords.say("“%s”" % rumour_s)
			rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rl.custom_minimum_size = Vector2(80, 0)
			_inspector_box.add_child(rl)

	# Travel action row
	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 6)
	_inspector_box.add_child(act_row)

	var is_here: bool = bool(site.get("is_current", false)) or int(site.get("id", 0)) == _current_site_id
	var travel_btn := Button.new()
	travel_btn.name = "TravelHereButton"
	travel_btn.theme_type_variation = "PrimaryButton"
	var no_road := "" if is_here else String(site.get("no_road", ""))     # why nobody can set out for it, in the world's words
	var no_way := not is_here and not bool(site.get("reachable", true))
	travel_btn.text = ScreenWords.w("screen.map.you_are_here_2") if is_here else tr_key("screen.map.no_road_leads_there" if no_way else "screen.map.btn_travel")
	travel_btn.visible = not is_here          # the words above say so already
	travel_btn.disabled = is_here or no_way or no_road != ""
	travel_btn.pressed.connect(func() -> void: request_travel_to_selected())
	act_row.add_child(travel_btn)
	if no_road == "" and not is_here:
		no_road = String(site.get("way", ""))          # cloud WE: he may go, and the mud or the snow makes it long
	if no_road != "":
		var why := Label.new()
		why.name = "NoRoadWords"
		why.theme_type_variation = "SubtitleLabel"
		why.text = no_road
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		why.custom_minimum_size = Vector2(80, 0)
		_inspector_box.add_child(why)

	if _chart_source.is_valid():
		for p: Dictionary in _chart_places():
			if int(p["id"]) == _selected_site_id and _map_canvas.sheet_rect().has_point(p["at"]):
				_inspector_box.add_child(_pin_button(p["at"], String(p["name"])))

	# Quick site switcher buttons (for keyboard / gamepad navigation)
	if _sites.size() > 1:
		var ch_hdr := Label.new()
		ch_hdr.theme_type_variation = "SectionLabel"
		ch_hdr.text = ScreenWords.w("screen.map.charted_places")
		_inspector_box.add_child(ch_hdr)
		var pair: Page.WordRow = null
		for i in mini(4, _sites.size()):
			if i % 2 == 0:             # two and two; a name too long for half the leaf takes a line of its own
				pair = Page.WordRow.new()
				pair.separation = 6
				_inspector_box.add_child(pair)
			var s: Dictionary = _sites[i]
			var sid: int = int(s.get("id", 0))
			var sb := Button.new()
			sb.text = String(s.get("name", ScreenWords.w("screen.map.site")))
			sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sb.clip_text = true
			Page.toolbar_button(sb, page_theme(), text_scale, sid == _selected_site_id)
			sb.pressed.connect(select_site.bind(sid))
			pair.add_child(sb)


## A town as one would tell of it: "A town of some 1,800 people, hearthfolk, in the meadows." What is not known is left out.
static func town_words(site: Dictionary, origin := "") -> String:
	var n := int(site.get("population", 0))
	var size := "city" if n >= 6000 else ("town" if n >= 900 or n <= 0 else ("village" if n >= 150 else "hamlet"))      # theme-lint: ok (keys of the words below)
	var out := _words("size." + size)
	if n > 0:
		var step := 10 if n < 200 else (50 if n < 1000 else (100 if n < 10000 else 1000))
		out = _words("people").format({"what": out, "n": FormatLib.format_int_commas(maxi(step, roundi(float(n) / step) * step))})
	var folk := String(site.get("culture", origin)).replace("_", " ").to_lower()
	if folk != "":
		out += ", " + folk
	var land := "screen.map.land." + String(site.get("biome", "")).to_lower().replace(" ", "_")
	var where := UiPanelModel.shared_strings().tr_key(land)
	if where != land and where != "":
		out += ", " + where
	return out + "."


## What goes on in a town, in words: of its state ("Missing Person", "Famine, raid threat").
static func matters_of(status: String) -> Array[String]:
	var out: Array[String] = []
	for s: String in status.to_lower().split(",", false):
		var k := s.strip_edges().replace(" ", "_")
		if MATTERS.has(k):
			out.append(_words("matter." + k))
	return out


## If the quest he follows leads to this place, its name.
func _say_quest(at: Vector2, within: float) -> void:
	var g: Dictionary = _chart.get("goal", {})
	if g.has("at") and String(g.get("title", "")) != "" and at.distance_to(g["at"]) < within:
		_said("QuestHere", false).text = _words("quest_here").format({"quest": String(g["title"])})


## The first thing he reads: where he is, by the nearest place he knows.
func _say_where() -> void:
	var here := where_words()
	if here == "":
		return
	var head := Label.new()
	head.theme_type_variation = "SectionLabel"
	head.text = _words("stand")
	_inspector_box.add_child(head)
	var l := Label.new()
	l.name = "WhereYouStand"
	l.text = here
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(80, 0)
	_inspector_box.add_child(l)


## Then the quest he follows: its name, how far and which way, and what is to be done.
func _say_task() -> void:
	if task_name() == "":
		return
	var head := _said("TaskHead")
	head.theme_type_variation = "SectionLabel"
	head.text = _words("task")
	_said("TaskName", false)
	_said("TaskWay")
	_said("TaskLine", false)
	_say_task_words()


func task_name() -> String:
	return String((_chart.get("goal", {}) as Dictionary).get("name", ""))


func _say_task_words() -> void:
	var name_lbl := _inspector_box.find_child("TaskName", true, false) as Label
	if name_lbl == null:
		return
	var g: Dictionary = _chart["goal"]
	name_lbl.text = task_name()
	var way := _inspector_box.find_child("TaskWay", true, false) as Label
	var hero: Dictionary = _chart.get("hero", {})
	way.visible = hero.has("at") and not bool(hero.get("below", false))       # underground the compass leads him, not the country's map
	if way.visible:
		var m := (g["at"] as Vector2).distance_to(hero["at"])
		way.text = _words("here") if m < 12.0 else _words("task_way").format({"far": _paces(m), "way": _way(hero["at"], g["at"])})
	var line := _inspector_box.find_child("TaskLine", true, false) as Label
	line.text = String(g.get("line", ""))
	line.visible = line.text != "" and line.text != name_lbl.text


func _said(node_name: String, small := true) -> Label:
	var l := Label.new()
	l.name = node_name
	if small:
		l.theme_type_variation = "SubtitleLabel"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(80, 0)
	_inspector_box.add_child(l)
	return l


## Tests only (test_mouse_business.gd): the words over the signs take what room they need, as they did.
static var planted_no_room := false


## A label whose words change under the pointer keeps the height of the longest of them. The name of a sign took a second
## line, the signs stepped down from under the pointer, the name went, and they stepped up again: none could be clicked.
static func _keep_room(l: Label, texts: Array) -> void:
	if planted_no_room or l.size.x <= l.custom_minimum_size.x + 1.0:      # not laid out yet: a word a line, and the column would jump
		return
	var font := l.get_theme_font(&"font")
	var px := l.get_theme_font_size(&"font_size")
	var most := 0
	for t: String in texts:
		most = maxi(most, roundi(font.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, l.size.x, px).y / maxf(1.0, font.get_height(px))))
	var need := ceilf(most * font.get_height(px) + maxi(0, most - 1) * l.get_theme_constant(&"line_spacing"))
	if not is_equal_approx(l.custom_minimum_size.y, need):
		l.custom_minimum_size.y = need


## What the column is written for: with another set of marks, or down in a barrow, it is written anew.
func _survey_shape() -> Array:
	var ids: Array = [_chart.has("sight"), task_name() != ""]
	for m: Dictionary in _chart.get("marks", []):
		ids.append(m["id"])
	return ids


## Under the words of where he stands: how far he sees, a look about him, and his own marks.
func _offer_survey() -> void:
	_inspector_box.set_meta(&"survey", _survey_shape())
	if not _chart.has("marks"):
		_sky_lbl.text = ""
		return
	if _chart.has("sight"):
		_said("SightWords")
		var look := Button.new()
		look.name = "SurveyButton"
		look.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		look.pressed.connect(func() -> void:
			land_surveyed.emit(player_slot)
			_read_chart())
		_inspector_box.add_child(look)
	_said("SeenWords")
	_say_survey()
	if _chart.has("sight"):
		var head := _said("MarksHead")
		head.theme_type_variation = "SectionLabel"
		head.text = _words("marks")
		var full := (_chart["marks"] as Array).size() >= MapKnowledge.NOTES_MAX
		if full:                                           # none of his own gives way to a new one: he is told, and lifts one himself
			_said("MarksFull").text = _words("marks_full")
		var said: Array = MARK_KINDS.map(func(k: String) -> String: return "%s: %s" % [_words("marks"), _words("mark." + k).to_lower()])
		head.resized.connect(func() -> void: _keep_room(head, said))
		var row := HBoxContainer.new()                     # one row at every text size: the five share the column's width
		row.name = "MarkKinds"
		row.add_theme_constant_override("separation", 4)
		_inspector_box.add_child(row)
		for k: String in MARK_KINDS:
			var b := Button.new()
			b.name = "Mark_" + k
			b.disabled = full
			b.custom_minimum_size = Vector2(36, 42 * lerpf(1.0, text_scale, 0.6))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.draw.connect(func() -> void: _map_canvas.draw_sign(b, "mark", b.size * 0.5, minf(20.0 * lerpf(1.0, text_scale, 0.6), b.size.x * 0.37), {"sign": k}))
			for on: Signal in [b.focus_entered, b.mouse_entered]:      # its name, where the row's own words stand
				on.connect(func() -> void: head.text = "%s: %s" % [_words("marks"), _words("mark." + k).to_lower()])
			for off: Signal in [b.focus_exited, b.mouse_exited]:
				off.connect(func() -> void: head.text = _words("marks"))
			b.pressed.connect(func() -> void:
				land_marked.emit(player_slot, k)
				_read_chart())
			row.add_child(b)
	var u := Page.Metrics.font(16, text_scale, 14) / 16.0
	var from: Vector2 = (_chart.get("hero", {}) as Dictionary).get("at", Vector2.ZERO)
	var marks: Array = (_chart["marks"] as Array).duplicate()                   # the nearest first
	marks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return from.distance_squared_to(a["at"]) < from.distance_squared_to(b["at"]))
	for m: Dictionary in marks:
		var line := HBoxContainer.new()
		line.name = "MarkRow_%d" % int(m["id"])
		var sign := Control.new()
		sign.custom_minimum_size = Vector2(24, 24) * u
		sign.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sign.draw.connect(func() -> void: _map_canvas.draw_sign(sign, "mark", sign.size * 0.5, 15.0 * u, m))
		line.add_child(sign)
		var l := Label.new()
		l.text = String(m["label"])
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_child(l)
		var off := Button.new()
		off.name = "Unmark_%d" % int(m["id"])
		off.text = _words("btn_unmark")
		off.pressed.connect(func() -> void:
			land_unmarked.emit(player_slot, int(m["id"]))
			_read_chart())
		line.add_child(off)
		_inspector_box.add_child(line)


## The words of sight, chart and sky, kept true while the page is open.
func _say_survey() -> void:
	_sky_lbl.text = String(_chart.get("sky", ""))
	var seen := _inspector_box.find_child("SeenWords", true, false) as Label
	if seen == null:
		return
	var wide := _chart.has("finer")                     # the open country, or Belorgard's valley alone
	seen.text = _words("seen_little" if wide else "seen_little_valley") if int(_chart["seen_pct"]) <= 1 else _words("seen" if wide else "seen_valley").format({"pct": int(_chart["seen_pct"])})
	if int(_chart["hearsay"]) > 0:
		seen.text += " " + _words("hearsay").format({"places": VoiceWords.count(int(_chart["hearsay"]), "place")})
	if _chart.has("sight"):
		var s: Dictionary = _chart["sight"]
		(_inspector_box.find_child("SightWords", true, false) as Label).text = _words("sight_thick" if bool(s["thick"]) else "sight").format({"far": VoiceWords.count(roundi(float(s["m"]) / 10.0) * 10, "pace")})
		var look := _inspector_box.find_child("SurveyButton", true, false) as Button
		look.disabled = int(s["fresh"]) == 0
		look.text = _words("btn_surveyed" if look.disabled else "btn_survey")


func where_words() -> String:
	return where_of(_chart)


static func _paces(m: float) -> String:
	return VoiceWords.count(maxi(10, roundi(m / 10.0) * 10), "pace")


## Which way `to` lies, seen from `from`: "north-east".
static func _way(from: Vector2, to: Vector2) -> String:
	var d := to - from
	return _words("way.%d" % posmod(roundi(atan2(d.x, -d.y) / (TAU / 8.0)), 8))


## Where he stands, said by a chart (ui/map/chart_source.gd read()).
static func where_of(chart: Dictionary) -> String:
	var hero: Dictionary = chart.get("hero", {})
	if hero.is_empty():
		return ""
	var town := ""
	var best := {}
	var best_m := INF
	for p: Dictionary in chart.get("places", []):
		var m := (p["at"] as Vector2).distance_to(hero["at"])
		if String(p["kind"]) == "town" and m < TOWN_M:
			town = String(p["name"])
		elif bool(p["known"]) and not bool(p.get("call", false)) and float(p.get("area", 0.0)) == 0.0 and m < best_m:      # somebody who asks for him is no place; of a place he only heard of he does not know how far it is
			best_m = m
			best = p
	if town == "":
		town = String(chart.get("land", ""))
	if best.is_empty():
		return town
	var key := "stand_below" if bool(hero.get("below", false)) else ("stand_by" if best_m < 14.0 else "stand_from")
	var said := _words(key).format({"place": best["name"], "far": _paces(best_m), "way": _way(best["at"], hero["at"])})
	return _words("stand_in").format({"town": town, "where": said}) if town != "" and not bool(hero.get("below", false)) else said


## Is he in this town now? By where he stands, when the chart knows it; else by the realm's own word.
func _stands_in(site: Dictionary) -> bool:
	var id := int(site.get("id", 0))
	var hero: Dictionary = _chart.get("hero", {})
	if hero.has("at"):
		return (_chart.get("places", []) as Array).any(func(p: Dictionary) -> bool: return int(p["id"]) == id and (p["at"] as Vector2).distance_to(hero["at"]) < TOWN_M)
	return bool(site.get("is_current", false)) or id == _current_site_id


func _render_local_place(site: Dictionary) -> void:
	var title := Label.new()
	title.name = "SelectedSiteTitle"
	title.theme_type_variation = "HeadingLabel"
	title.text = String(site["name"])
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size = Vector2(80, 0)
	_inspector_box.add_child(title)
	if String(site.get("kind", "")) == "wild":
		_say_wild(site)
	if float(site.get("area", 0.0)) == 0.0:                # of a place he only heard of he does not know that it is the one
		_say_quest(site["at"], 14.0)
	if _chart.get("hero", {}).has("at"):
		var far := Label.new()
		far.theme_type_variation = "SubtitleLabel"
		var m := (site["at"] as Vector2).distance_to(_chart["hero"]["at"])
		if float(site.get("area", 0.0)) > 0.0:             # only the round is known: the way to it, and that the place must be looked for
			far.text = _words("away_round" if m > float(site["area"]) else "in_round").format({"far": VoiceWords.count(maxi(10, roundi((m - float(site["area"])) / 10.0) * 10), "pace")})
		else:
			far.text = _words("here") if m < 12.0 else _words("away").format({"far": VoiceWords.count(roundi(m / 10.0) * 10, "pace")})
		far.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		far.custom_minimum_size = Vector2(80, 0)
		_inspector_box.add_child(far)
	_inspector_box.add_child(_pin_button(site["at"], String(site["name"])))


## A wild place in words: what he knows of it, how he knows it, and nothing besides.
func _say_wild(site: Dictionary) -> void:
	var state := String(site["state"])
	_said("PlaceState").text = _words("legend." + state)
	if state != "heard" and String(site.get("line", "")) != "":
		var l := _said("PlaceLine", false)
		l.text = String(site["line"])
	for t: Dictionary in (site.get("said", []) as Array).slice(0, 2):
		if String(t["who"]) == "":
			continue
		var l := _said("PlaceSaid", false)
		l.text = _words("said" if bool(t["open"]) else "was_said").format({"who": WildPlaces.cap(String(t["who"])), "words": String(t["words"])})


## Sets his pin on the chosen place, or takes it away: the pad's way to what a click on the land does.
func _pin_button(at: Vector2, label: String) -> Button:
	var on := false
	for p: Dictionary in _chart.get("pins", []):
		on = on or (p["at"] as Vector2).distance_to(at) < 2.0
	var btn := Button.new()
	btn.name = "PinButton"
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.text = _words("btn_del_pin" if on else "btn_add_pin")
	btn.pressed.connect(func() -> void:
		if on:
			land_unpinned.emit(player_slot)
		else:
			land_pinned.emit(player_slot, at, label)
		_read_chart()
		_render_inspector())
	return btn
