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
##   - Stylized handmade parchment / plaster / dark-stone cartographic canvas drawn cleanly in _draw()
##   - Rivers, roads, settlement/dungeon/crisis pins, compass rose & scale bar in reserved cells
##   - Local vs World zoom toggle (&"local" | &"world")
##   - Legend, selected-site inspector with local rumour/crisis status & travel action callback
##   - Strictly MULTIPLAYER_READY: bound explicitly to `player_slot: int`, ZERO player singletons.

signal site_selected(player_slot: int, site_id: int)
signal travel_requested(player_slot: int, site_id: int, site: Dictionary)
signal zoom_mode_changed(player_slot: int, zoom_mode: StringName)
signal pin_added(player_slot: int, pin: Dictionary)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SkinLib := preload("res://ui/ui_skin.gd")
const Page := preload("res://ui/screens/hub_page.gd")
const FormatLib := preload("res://core/chronicle_format.gd")

const ZOOM_LOCAL := &"local"
const ZOOM_WORLD := &"world"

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
var _error_panel: PanelContainer
var _error_lbl: Label
var _canvas_panel: PanelContainer
var _map_canvas: _MapCanvas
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
	zoom_mode_changed.emit(player_slot, _zoom_mode)
	return true


func toggle_zoom_mode() -> StringName:
	set_zoom_mode(ZOOM_LOCAL if _zoom_mode == ZOOM_WORLD else ZOOM_WORLD)
	return _zoom_mode


func select_site(site_id: int) -> bool:
	for s: Dictionary in _sites:
		if int(s.get("id", 0)) == site_id:
			_selected_site_id = site_id
			clear_error()
			_render_all()
			site_selected.emit(player_slot, site_id)
			return true
	set_error(ScreenWords.w("screen.map.site_is_not_charted_on_this_map", {"site_id": site_id}))
	return false


## Steps the selection to the next charted place (+1) or the one before (-1), wrapping. Returns the new site id.
func select_next_site(dir: int = 1) -> int:
	if _sites.is_empty():
		return 0
	var idx := 0
	for i in _sites.size():
		if int(_sites[i].get("id", 0)) == _selected_site_id:
			idx = i
			break
	var next: Dictionary = _sites[posmod(idx + dir, _sites.size())]
	select_site(int(next.get("id", 0)))
	return _selected_site_id


## A controller has no cursor on the chart: its `map_select_site` button (R3) steps through the charted places.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not (event is InputEventJoypadButton):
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
		var err := tr_key("empty.map_uncharted")
		set_error(err)
		return {"ok": false, "error": err}
	var sid: int = int(site.get("id", 0))
	if bool(site.get("is_current", false)) or sid == _current_site_id:
		var err2 := tr_key("error.map_same_place")
		set_error(err2)
		return {"ok": false, "error": err2}
	if String(site.get("no_road", "")) != "":
		set_error(String(site["no_road"]))
		return {"ok": false, "error": String(site["no_road"])}
	if not bool(site.get("reachable", true)):
		var err3 := tr_key("error.map_unreachable")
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


func refresh() -> void:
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
				"name": ChronicleFormat.tell_twin(String(cs.get("name", ScreenWords.w("screen.map.settlement", {"i": int((i + 1))})))),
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
	split.add_theme_constant_override("separation", 14)
	root_v.add_child(split)

	_canvas_panel = PanelContainer.new()
	_canvas_panel.name = "MapCanvasPanel"
	_canvas_panel.theme_type_variation = "InnerRecessPanel"
	_canvas_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas_panel.size_flags_stretch_ratio = 1.30
	_canvas_panel.clip_contents = true
	split.add_child(_canvas_panel)

	_map_canvas = _MapCanvas.new()
	_map_canvas.name = "CartographicCanvas"
	_map_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_canvas.custom_minimum_size = Vector2(220, 160)
	_map_canvas.site_clicked.connect(select_site)
	_canvas_panel.add_child(_map_canvas)

	_inspector_panel = PanelContainer.new()
	_inspector_panel.name = "SiteInspectorPanel"
	_inspector_panel.theme_type_variation = "LeafPanel"
	_inspector_panel.clip_contents = true
	_inspector_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inspector_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_inspector_panel.size_flags_stretch_ratio = 0.90
	split.add_child(_inspector_panel)

	_inspector_scroll = ScrollContainer.new()
	_inspector_scroll.name = "InspectorScroll"
	_inspector_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inspector_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_inspector_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_inspector_panel.add_child(_inspector_scroll)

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
	_slot_lbl.text = ScreenWords.w("screen.map.markers", {"all_map_markers": _all_map_markers.size()})
	_title_lbl.text = tr_key("screen.map.title_local") if _zoom_mode == ZOOM_LOCAL else tr_key("screen.map.title_world")
	Page.toolbar_button(_btn_local, page_theme(), text_scale, _zoom_mode == ZOOM_LOCAL)
	Page.toolbar_button(_btn_world, page_theme(), text_scale, _zoom_mode == ZOOM_WORLD)

	# Update custom-drawn map canvas
	if _map_canvas != null:
		var lbl_font: Font = page_theme().get_font("font", "SectionLabel") if page_theme() != null else null
		var body_font: Font = page_theme().get_font("font", "Label") if page_theme() != null else null
		var drawn_pins: Array[Dictionary] = get_manual_pins()
		drawn_pins.append_array(_world_pins)
		_map_canvas.configure(
			_sites,
			drawn_pins,
			_selected_site_id,
			_current_site_id,
			_zoom_mode,
			_chart_colors(),
			lbl_font,
			body_font,
			text_scale
		)

	_render_inspector()


func _render_inspector() -> void:
	_clear_box(_inspector_box)

	# Legend header (never colour-only: shape + label)
	var leg_hdr := Label.new()
	leg_hdr.theme_type_variation = "SectionLabel"
	leg_hdr.text = tr_key("screen.map.sec_legend")
	_inspector_box.add_child(leg_hdr)

	var leg_line := Label.new()
	leg_line.theme_type_variation = "SubtitleLabel"
	leg_line.text = ScreenWords.w("screen.map.town_crypt_crisis_here")
	leg_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	leg_line.custom_minimum_size = Vector2(80, 0)
	_inspector_box.add_child(leg_line)

	_inspector_box.add_child(HSeparator.new())

	var site: Dictionary = get_selected_site()
	if site.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.name = "UnchartedLabel"
		empty_lbl.theme_type_variation = "SubtitleLabel"
		empty_lbl.text = tr_key("empty.map_uncharted")
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.custom_minimum_size = Vector2(80, 0)
		_inspector_box.add_child(empty_lbl)
		return

	var kind_s: String = String(site.get("kind", "settlement"))
	var status_s: String = String(site.get("status", ScreenWords.w("screen.map.calm")))
	var has_crisis: bool = bool(site.get("has_crisis", false))
	var badge_sym: String = "!" if has_crisis else ("▼" if kind_s == "dungeon" else "◆")

	var shdr := Label.new()
	shdr.theme_type_variation = "SectionLabel"
	shdr.text = "%s %s · %s" % [badge_sym, kind_s.to_upper(), status_s.to_upper()]
	_inspector_box.add_child(shdr)

	var stitle := Label.new()
	stitle.name = "SelectedSiteTitle"
	stitle.theme_type_variation = "HeadingLabel"
	stitle.text = String(site.get("name", ScreenWords.w("screen.map.unknown_place")))
	stitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stitle.custom_minimum_size = Vector2(80, 0)
	_inspector_box.add_child(stitle)

	var biome_s: String = String(site.get("biome", ScreenWords.w("screen.map.valley")))
	var cult_s: String = String(site.get("culture", origin_culture)).replace("_", " ").capitalize()
	var pop_v: int = int(site.get("population", 0))
	var meta_parts: Array[String] = [biome_s, cult_s]
	if pop_v > 0:
		meta_parts.append(ScreenWords.w("screen.map.souls", {"format_int_commas": FormatLib.format_int_commas(pop_v)}))
	if bool(site.get("is_current", false)) or int(site.get("id", 0)) == _current_site_id:
		meta_parts.append(ScreenWords.w("screen.map.you_are_here"))
	var sub := Label.new()
	sub.theme_type_variation = "SubtitleLabel"
	sub.text = " · ".join(meta_parts)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size = Vector2(80, 0)
	_inspector_box.add_child(sub)

	# Local rumour & live map_marker alerts
	var ahdr := Label.new()
	ahdr.theme_type_variation = "SectionLabel"
	ahdr.text = tr_key("screen.map.word_from_the_road")
	_inspector_box.add_child(ahdr)

	var markers: Array = site.get("markers", [])
	var rumour_s: String = String(site.get("rumour", "")).strip_edges()
	if markers.is_empty() and rumour_s == "":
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
			rl.text = "“%s”" % rumour_s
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
	travel_btn.disabled = is_here or no_way or no_road != ""
	travel_btn.pressed.connect(func() -> void: request_travel_to_selected())
	act_row.add_child(travel_btn)
	if no_road != "":
		var why := Label.new()
		why.name = "NoRoadWords"
		why.theme_type_variation = "SubtitleLabel"
		why.text = no_road
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		why.custom_minimum_size = Vector2(80, 0)
		_inspector_box.add_child(why)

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


# ------------------------------------------------------------------------------
# Stylized Handmade Cartographic Canvas (_draw)
# ------------------------------------------------------------------------------

class _MapCanvas:
	extends Control

	signal site_clicked(site_id: int)

	var _sites: Array[Dictionary] = []
	var _pins: Array[Dictionary] = []
	var _selected_id: int = 0
	var _current_id: int = 0
	var _zoom_mode: StringName = &"world"
	var _spec: Dictionary = {}
	var _label_font: Font = null
	var _body_font: Font = null
	var _hit_rects: Array[Dictionary] = []
	var _name_px: int = 15
	var _mark_px: int = 12

	const ACTION_SELECT_SITE := &"map_select_site"

	static func _ensure_input_actions() -> void:
		PlayerController._ensure_actions()      # keys come from data/input/actions.json, nowhere else

	func _init() -> void:
		clip_contents = true
		rotation = 0.0
		mouse_filter = Control.MOUSE_FILTER_STOP
		_ensure_input_actions()

	func configure(
		p_sites: Array[Dictionary],
		p_pins: Array[Dictionary],
		p_selected: int,
		p_current: int,
		p_zoom: StringName,
		p_spec: Dictionary,
		p_label_font: Font,
		p_body_font: Font,
		p_text_scale: float = 1.0
	) -> void:
		_sites = p_sites
		_pins = p_pins
		_selected_id = p_selected
		_current_id = p_current
		_zoom_mode = p_zoom
		_spec = p_spec
		_label_font = p_label_font
		_body_font = p_body_font
		_name_px = Page.Metrics.font(15, p_text_scale, 13)
		_mark_px = Page.Metrics.font(12, p_text_scale, 12)
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and InputMap.has_action(ACTION_SELECT_SITE) and event.is_action_pressed(ACTION_SELECT_SITE):
			var mp: Vector2 = (event as InputEventMouseButton).position
			for h: Dictionary in _hit_rects:
				if (h["rect"] as Rect2).has_point(mp):
					site_clicked.emit(int(h["id"]))
					accept_event()
					return

	func _focus_norm() -> Vector2:
		for s: Dictionary in _sites:
			if int(s.get("id", 0)) == _selected_id:
				return s.get("pos", Vector2(0.5, 0.5)) as Vector2
		for s: Dictionary in _sites:
			if int(s.get("id", 0)) == _current_id:
				return s.get("pos", Vector2(0.5, 0.5)) as Vector2
		return Vector2(0.5, 0.5)

	func _to_screen(norm: Vector2, rect: Rect2) -> Vector2:
		if _zoom_mode == &"local":
			var focus: Vector2 = _focus_norm()
			var zoom_k: float = 2.0
			var rel: Vector2 = (norm - focus) * zoom_k + Vector2(0.5, 0.48)
			return Vector2(rect.position.x + rel.x * rect.size.x, rect.position.y + rel.y * rect.size.y)
		return Vector2(rect.position.x + norm.x * rect.size.x, rect.position.y + norm.y * rect.size.y)

	func _draw() -> void:
		_hit_rects.clear()
		var r := Rect2(Vector2.ZERO, size)
		if r.size.x < 16.0 or r.size.y < 16.0:
			return

		var ground: Color = _spec.get("ground_color", Color.html("#1a2a28")) as Color
		var ink: Color = _spec.get("ink_color", Color.html("#d8d4c8")) as Color
		var muted: Color = _spec.get("muted_ink_color", Color.html("#9fb4ac")) as Color
		var accent: Color = _spec.get("accent_color", Color.html("#c8f0dc")) as Color
		var metal: Color = _spec.get("metal_color", Color.html("#9a7632")) as Color
		var is_dark: bool = SkinLib.relative_luminance(ground) < 0.25

		var map_bg: Color = ground.darkened(0.14) if is_dark else ground.darkened(0.05)
		draw_rect(r, map_bg, true)
		draw_rect(r.grow(-2.0), Color(metal.r, metal.g, metal.b, 0.55), false, 1.0)

		# Subtle cartographic grid lines & hill contours
		var grid_col := Color(muted.r, muted.g, muted.b, 0.14)
		for gx in range(1, 5):
			var x: float = r.size.x * float(gx) / 5.0
			draw_line(Vector2(x, 4.0), Vector2(x, r.size.y - 4.0), grid_col, 1.0)
		for gy in range(1, 4):
			var y: float = r.size.y * float(gy) / 4.0
			draw_line(Vector2(4.0, y), Vector2(r.size.x - 4.0, y), grid_col, 1.0)

		# Stylized winding river across valley
		var river_pts := PackedVector2Array()
		var river_norm: Array[Vector2] = [
			Vector2(0.04, 0.24), Vector2(0.22, 0.34), Vector2(0.42, 0.44),
			Vector2(0.58, 0.58), Vector2(0.76, 0.66), Vector2(0.96, 0.78),
		]
		for rn: Vector2 in river_norm:
			river_pts.append(_to_screen(rn, r))
		var river_col: Color = Color.html("#3d6878") if not is_dark else Color.html("#3f7688")
		draw_polyline(river_pts, Color(river_col.r, river_col.g, river_col.b, 0.55), 6.0 if _zoom_mode == &"world" else 10.0, true)
		draw_polyline(river_pts, Color(ink.r, ink.g, ink.b, 0.28), 1.5, true)

		# Roads between connected sites
		var site_by_id: Dictionary = {}
		for s: Dictionary in _sites:
			site_by_id[int(s.get("id", 0))] = s
		var road_col := Color(metal.r, metal.g, metal.b, 0.72)
		var drawn_edges: Dictionary = {}
		for s: Dictionary in _sites:
			var a_id: int = int(s.get("id", 0))
			var pa: Vector2 = _to_screen(s.get("pos", Vector2(0.5, 0.5)) as Vector2, r)
			for nb_v in s.get("roads", []):
				var b_id: int = int(nb_v)
				if not site_by_id.has(b_id):
					continue
				var ekey: String = "%d|%d" % [mini(a_id, b_id), maxi(a_id, b_id)]
				if drawn_edges.has(ekey):
					continue
				drawn_edges[ekey] = true
				var sb: Dictionary = site_by_id[b_id]
				var pb: Vector2 = _to_screen(sb.get("pos", Vector2(0.5, 0.5)) as Vector2, r)
				draw_dashed_line(pa, pb, road_col, 2.0, 6.0)

		# Local landmarks ring when zoomed into LOCAL mode
		if _zoom_mode == &"local":
			var fc: Vector2 = _to_screen(_focus_norm(), r)
			draw_arc(fc, 38.0, 0.0, TAU, 32, Color(metal.r, metal.g, metal.b, 0.40), 1.5)
			if _label_font != null:
				for lm: Array in [[ScreenWords.w("screen.map.gate"), Vector2(-48, -24)], [ScreenWords.w("screen.map.market"), Vector2(36, -18)], [ScreenWords.w("screen.map.bridge"), Vector2(26, 26)]]:
					draw_string(_label_font, fc + (lm[1] as Vector2), String(lm[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, _mark_px, muted)

		# Empty chart notice if no sites
		if _sites.is_empty():
			if _body_font != null:
				draw_string(_body_font, Vector2(18.0, r.size.y * 0.5), MapScreen.tr_key("empty.map_uncharted"), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 36.0, _name_px, muted)
		else:
			# Draw site pins & upright labels
			for s: Dictionary in _sites:
				var sid: int = int(s.get("id", 0))
				var sp: Vector2 = _to_screen(s.get("pos", Vector2(0.5, 0.5)) as Vector2, r)
				if sp.x < 10.0 or sp.x > r.size.x - 10.0 or sp.y < 10.0 or sp.y > r.size.y - 26.0:
					continue
				var is_sel: bool = (sid == _selected_id)
				var is_cur: bool = (sid == _current_id) or bool(s.get("is_current", false))
				var is_crisis: bool = bool(s.get("has_crisis", false))
				var kind_s: String = String(s.get("kind", "settlement"))

				# Crisis double-halo ring (map_marker surfacing)
				if is_crisis:
					draw_arc(sp, 14.0, 0.0, TAU, 24, accent, 2.0)
					draw_arc(sp, 18.0, 0.0, TAU, 24, Color(accent.r, accent.g, accent.b, 0.45), 1.2)
				if is_sel:
					draw_arc(sp, 11.0, 0.0, TAU, 24, ink, 2.0)

				# Pin geometry (distinct by site kind — never colour-only!)
				if kind_s == "dungeon":
					var tri := PackedVector2Array([sp + Vector2(0, 8), sp + Vector2(-7, -5), sp + Vector2(7, -5)])
					draw_colored_polygon(tri, accent if is_crisis else muted)
					draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), ink, 1.4)
				else:
					var dia := PackedVector2Array([sp + Vector2(0, -7), sp + Vector2(7, 0), sp + Vector2(0, 7), sp + Vector2(-7, 0)])
					draw_colored_polygon(dia, accent if is_sel else metal)
					draw_polyline(PackedVector2Array([dia[0], dia[1], dia[2], dia[3], dia[0]]), ink, 1.4)

				if is_cur:
					draw_arc(sp, 4.0, 0.0, TAU, 16, ink, 2.0)

				# Crisp upright site name with subtle ground pill behind text for guaranteed >= 4.5:1 contrast
				var nm_txt: String = String(s.get("name", ScreenWords.w("screen.map.site")))
				if is_crisis:
					nm_txt = "! " + nm_txt
				if _body_font != null:
					var fsize: int = _name_px
					var tsz: Vector2 = _body_font.get_string_size(nm_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
					var tx: float = clampf(sp.x - tsz.x * 0.5, 8.0, maxf(8.0, r.size.x - tsz.x - 8.0))
					var ty: float = clampf(sp.y + 22.0, 18.0, r.size.y - 26.0)
					var pill := Rect2(Vector2(tx - 4.0, ty - fsize + 1.0), Vector2(tsz.x + 8.0, float(fsize) + 4.0))
					draw_rect(pill, Color(map_bg.r, map_bg.g, map_bg.b, 0.88), true)
					draw_string(_body_font, Vector2(tx, ty), nm_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, ink)

				_hit_rects.append({"id": sid, "rect": Rect2(sp - Vector2(18, 18), Vector2(36, 36))})

		# Manual player pins
		for p: Dictionary in _pins:
			var pp: Vector2 = _to_screen(p.get("pos", Vector2(0.5, 0.5)) as Vector2, r)
			draw_arc(pp, 6.0, 0.0, TAU, 16, accent, 1.5)
			if String(p.get("kind", "")) == "waypoint":
				draw_circle(pp, 3.0, accent)
			if _label_font != null:
				draw_string(_label_font, pp + Vector2(8.0, 4.0), "? " + String(p.get("label", ScreenWords.w("screen.map.pin"))), HORIZONTAL_ALIGNMENT_LEFT, -1, _mark_px, ink)

		# Reserved bottom-left Compass Rose (never overlaps labels)
		var cc := Vector2(24.0, r.size.y - 22.0)
		draw_line(cc + Vector2(0, -10), cc + Vector2(0, 10), metal, 1.5)
		draw_line(cc + Vector2(-8, 0), cc + Vector2(8, 0), metal, 1.2)
		if _label_font != null:
			draw_string(_label_font, cc + Vector2(-4, -12), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, _mark_px, ink)

		# Reserved bottom-right Scale Bar
		var sx1: float = r.size.x - 14.0
		var sx0: float = sx1 - 64.0
		var sy: float = r.size.y - 14.0
		draw_line(Vector2(sx0, sy), Vector2(sx1, sy), ink, 1.6)
		draw_line(Vector2(sx0, sy - 4), Vector2(sx0, sy + 2), ink, 1.4)
		draw_line(Vector2(sx1, sy - 4), Vector2(sx1, sy + 2), ink, 1.4)
		if _label_font != null:
			var sc_txt: String = "400 M" if _zoom_mode == &"local" else ScreenWords.w("screen.map.n_20_leagues")
			var sc_w: float = _label_font.get_string_size(sc_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, _mark_px).x
			draw_string(_label_font, Vector2(sx1 - sc_w, sy - 6.0), sc_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, _mark_px, muted)
