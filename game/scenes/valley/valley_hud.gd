class_name ValleyHUD
extends CanvasLayer
## Integrated Living Valley HUD + Modal Overlays (Chronicle Book, Dev Worldline, Per-Player Map/Journal/Quests).
## Styled with canonical UiSkin (neutral HUD + culture-skinned Market Price Board/Book/Map + dark dungeon override)
## and mounts canonical NoticeToastBar bound to the active slot's NoticeFeed.
## Strictly MULTIPLAYER_READY: keyed by `active_slot: int` (zero player singletons!).

const _SkinLib = preload("res://ui/ui_skin.gd")
const _NoticeToastBar = preload("res://ui/notice_toast_bar.gd")
const _ChronicleBook = preload("res://ui/chronicle_book.gd")
const _WorldlineView = preload("res://ui/worldline_view.gd")

var active_slot: int = 0
var show_hints: bool = true
var text_scale: float = 1.0
var external_orchestrator_active: bool = false

var toast_bar: _NoticeToastBar

var _hud_skin_id: String = "neutral"
var _market_skin_id: String = "hearthfolk"
var _in_dungeon: bool = false
var _culture_id: String = "hearthfolk"
var _external_suppressed: bool = false

var _tl_panel: PanelContainer
var _eyebrow_lbl: Label
var _title_lbl: Label
var _stats_lbl: Label
var _needs_lbl: Label

var _market_panel: PanelContainer
var _market_eyebrow: Label
var _market_title: Label
var _market_grid: GridContainer

var _hints_panel: PanelContainer
var _hints_lbl: Label

var _status_toast_panel: PanelContainer
var _status_toast_lbl: Label
var _status_toast_timer: float = 0.0

var _book_modal: PanelContainer
var _book_ctrl: _ChronicleBook
var _wl_modal: PanelContainer
var _wl_ctrl: _WorldlineView
var _map_modal: PanelContainer
var _map_canvas: Control
var _map_journal_lbl: Label
var _map_quests_lbl: Label
var _cached_session: ValleySession = null


func _ready() -> void:
	layer = 15
	_build_hud()
	_apply_skins()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.connect(_on_viewport_resized)
	_layout()
	_sync_ambient_visibility()


func _exit_tree() -> void:
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.disconnect(_on_viewport_resized)


func _viewport_size() -> Vector2:
	var vp := get_viewport()
	if vp != null:
		var sz := vp.get_visible_rect().size
		if sz.x >= 320.0 and sz.y >= 240.0:
			return sz
	return Vector2(1600.0, 900.0)


func _on_viewport_resized() -> void:
	_apply_skins()
	_layout()


func is_any_overlay_open() -> bool:
	return (_book_modal != null and _book_modal.visible) \
		or (_wl_modal != null and _wl_modal.visible) \
		or (_map_modal != null and _map_modal.visible)


func close_all_overlays() -> void:
	if _book_modal != null:
		_book_modal.visible = false
	if _wl_modal != null:
		_wl_modal.visible = false
	if _map_modal != null:
		_map_modal.visible = false
	_sync_ambient_visibility()


func set_external_orchestrator_active(active: bool) -> void:
	external_orchestrator_active = active
	if toast_bar != null:
		toast_bar.auto_poll = not active
		if active:
			toast_bar.clear_toasts()
			toast_bar.set_suppressed(true)
	_layout()
	_sync_ambient_visibility()


func set_suppressed(on: bool) -> void:
	_external_suppressed = on
	_sync_ambient_visibility()


func is_ambient_suppressed() -> bool:
	return _external_suppressed or is_any_overlay_open()


func _sync_ambient_visibility() -> void:
	var hide_ambient := _external_suppressed or is_any_overlay_open()
	if _tl_panel != null:
		_tl_panel.visible = not hide_ambient
	if _market_panel != null:
		_market_panel.visible = not hide_ambient
	if _hints_panel != null:
		_hints_panel.visible = show_hints and (not hide_ambient)
	if _status_toast_panel != null:
		_status_toast_panel.visible = (not hide_ambient) and (_status_toast_timer > 0.0)
	if toast_bar != null:
		toast_bar.set_suppressed(external_orchestrator_active or hide_ambient)


func ambient_panel_rects() -> Dictionary:
	var out: Dictionary = {}
	if _tl_panel != null and _tl_panel.visible:
		out["status_card"] = Rect2(_tl_panel.position, _tl_panel.size)
	if _market_panel != null and _market_panel.visible:
		out["market_board"] = Rect2(_market_panel.position, _market_panel.size)
	if _hints_panel != null and _hints_panel.visible:
		out["hotkey_strip"] = Rect2(_hints_panel.position, _hints_panel.size)
	return out


func bind_notice_feed(feed: NoticeFeed, slot: int) -> void:
	active_slot = slot
	if toast_bar != null and feed != null and not external_orchestrator_active:
		toast_bar.bind_feed(feed, slot)


func poll_notices(now_ms: int = -1) -> int:
	if toast_bar != null and not external_orchestrator_active:
		return toast_bar.poll(now_ms)
	return 0


func show_arrival_digest(items: Array, settlement_name: String, settlement_culture: String) -> void:
	if toast_bar != null and not external_orchestrator_active:
		toast_bar.show_arrival_digest(items, settlement_name, settlement_culture)


func show_toast(msg: String, duration := 3.8) -> void:
	if _status_toast_panel == null:
		return
	_status_toast_lbl.text = msg
	_status_toast_timer = duration
	_layout()
	_sync_ambient_visibility()


func _process(dt: float) -> void:
	if _status_toast_timer > 0.0:
		_status_toast_timer -= dt
		if _status_toast_timer <= 0.0 and _status_toast_panel != null:
			_status_toast_panel.visible = false


func _build_hud() -> void:
	# 1. Top-left compact Neutral UiSkin status card (Location, Date, Slot Vitals, Wet/Cold/Breath)
	_tl_panel = PanelContainer.new()
	_tl_panel.name = "ValleyStatusCard"
	_tl_panel.rotation = 0.0
	_tl_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tl_panel)
	var tlv := VBoxContainer.new()
	tlv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tlv.add_theme_constant_override("separation", 3)
	_tl_panel.add_child(tlv)

	_eyebrow_lbl = Label.new()
	_eyebrow_lbl.theme_type_variation = "SectionLabel"
	_eyebrow_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tlv.add_child(_eyebrow_lbl)

	_title_lbl = Label.new()
	_title_lbl.theme_type_variation = "TitleLabel"
	_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tlv.add_child(_title_lbl)

	_stats_lbl = Label.new()
	_stats_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tlv.add_child(_stats_lbl)

	_needs_lbl = Label.new()
	_needs_lbl.theme_type_variation = "SubtitleLabel"
	_needs_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tlv.add_child(_needs_lbl)

	# 2. Top-right canonical NoticeToastBar (strictly clear of Top-Left & Bottom-Left cards!)
	toast_bar = _NoticeToastBar.new()
	toast_bar.max_visible_toasts = 2
	toast_bar.toast_duration_s = 6.5
	add_child(toast_bar)

	# 3. Bottom-left Culture-Skinned Market Price Board card (Hearthfolk vellum in Draidor, etc.)
	_market_panel = PanelContainer.new()
	_market_panel.name = "MarketPriceBoardCard"
	_market_panel.rotation = 0.0
	_market_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_market_panel)
	var mv := VBoxContainer.new()
	mv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mv.add_theme_constant_override("separation", 4)
	_market_panel.add_child(mv)

	_market_eyebrow = Label.new()
	_market_eyebrow.theme_type_variation = "SectionLabel"
	_market_eyebrow.text = "LOCAL PRICE BOARD"
	_market_eyebrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mv.add_child(_market_eyebrow)

	_market_title = Label.new()
	_market_title.theme_type_variation = "TitleLabel"
	_market_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mv.add_child(_market_title)

	var msep := HSeparator.new()
	msep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mv.add_child(msep)

	_market_grid = GridContainer.new()
	_market_grid.columns = 4
	_market_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_market_grid.add_theme_constant_override("h_separation", 12)
	_market_grid.add_theme_constant_override("v_separation", 3)
	mv.add_child(_market_grid)

	# 4. Bottom-center compact hotkey bar (Neutral UiSkin)
	_hints_panel = PanelContainer.new()
	_hints_panel.name = "HotkeyStrip"
	_hints_panel.rotation = 0.0
	_hints_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hints_panel)
	_hints_lbl = Label.new()
	_hints_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hints_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hints_panel.add_child(_hints_lbl)

	# 5. Bottom-center transient UX action banner (Save/Load/Interact confirmation)
	_status_toast_panel = PanelContainer.new()
	_status_toast_panel.name = "ActionFeedbackBanner"
	_status_toast_panel.rotation = 0.0
	_status_toast_panel.visible = false
	_status_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_status_toast_panel)
	_status_toast_lbl = Label.new()
	_status_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_toast_panel.add_child(_status_toast_lbl)

	# 6. In-Inn Chronicle Book modal (`B`)
	_book_modal = PanelContainer.new()
	_book_modal.name = "ChronicleBookModal"
	_book_modal.rotation = 0.0
	_book_modal.visible = false
	add_child(_book_modal)
	_book_ctrl = _ChronicleBook.new()
	_book_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_book_ctrl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_book_modal.add_child(_book_ctrl)

	# 7. Dev Worldline Divergence modal (`F8` / `Shift+W`)
	_wl_modal = PanelContainer.new()
	_wl_modal.name = "WorldlineModal"
	_wl_modal.rotation = 0.0
	_wl_modal.visible = false
	add_child(_wl_modal)
	_wl_ctrl = _WorldlineView.new()
	_wl_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wl_ctrl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_wl_modal.add_child(_wl_ctrl)

	# 8. Per-Player Local Valley Map, Journal & Quest Board modal (`M`)
	_map_modal = PanelContainer.new()
	_map_modal.name = "ValleyMapModal"
	_map_modal.rotation = 0.0
	_map_modal.visible = false
	add_child(_map_modal)

	var mh := HBoxContainer.new()
	mh.add_theme_constant_override("separation", 18)
	_map_modal.add_child(mh)

	_map_canvas = Control.new()
	_map_canvas.custom_minimum_size = Vector2(500, 540)
	_map_canvas.draw.connect(_draw_valley_map)
	mh.add_child(_map_canvas)

	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", 8)
	mh.add_child(rv)

	var q_hdr := Label.new()
	q_hdr.text = "ACTIVE VALLEY QUESTS & CLOCKS"
	q_hdr.theme_type_variation = "SectionLabel"
	rv.add_child(q_hdr)

	_map_quests_lbl = Label.new()
	_map_quests_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_map_quests_lbl)

	rv.add_child(HSeparator.new())

	var j_hdr := Label.new()
	j_hdr.text = "PER-PLAYER JOURNAL (ISOLATED SLOT)"
	j_hdr.theme_type_variation = "SectionLabel"
	rv.add_child(j_hdr)

	_map_journal_lbl = Label.new()
	_map_journal_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_map_journal_lbl)


func _apply_skins() -> void:
	var vs := _viewport_size()
	var vh := int(round(vs.y))
	var hud_ctx := {"is_dark_place": _in_dungeon, "dark_place": _in_dungeon}
	_hud_skin_id = _SkinLib.resolve_skin_id("hud", hud_ctx)
	var hud_theme := _SkinLib.build_theme(_hud_skin_id, text_scale, vh)
	var neutral_theme := _SkinLib.build_theme("neutral", text_scale, vh)

	var mkt_ctx := {
		"settlement_culture": _culture_id,
		"is_dark_place": _in_dungeon,
		"dark_place": _in_dungeon,
	}
	_market_skin_id = _SkinLib.resolve_skin_id("price_board", mkt_ctx)
	var mkt_theme := _SkinLib.build_theme(_market_skin_id, text_scale, vh)

	var book_skin := _SkinLib.resolve_skin_id("chronicle", mkt_ctx)
	var book_theme := _SkinLib.build_theme(book_skin, text_scale, vh)

	var map_skin := _SkinLib.resolve_skin_id("map", {"origin_culture": _culture_id, "is_dark_place": _in_dungeon})
	var map_theme := _SkinLib.build_theme(map_skin, text_scale, vh)

	if _tl_panel != null:
		_tl_panel.theme = hud_theme
		_title_lbl.add_theme_font_size_override("font_size", 19)
		_stats_lbl.add_theme_font_size_override("font_size", 14)
		_needs_lbl.add_theme_font_size_override("font_size", 13)
	if _market_panel != null:
		_market_panel.theme = mkt_theme
		_market_title.add_theme_font_size_override("font_size", 17)
		if _market_grid != null:
			for ch in _market_grid.get_children():
				if ch is Label:
					(ch as Label).add_theme_font_size_override("font_size", 13)
	if _hints_panel != null:
		_hints_panel.theme = hud_theme
		_hints_lbl.add_theme_font_size_override("font_size", 12)
	if _status_toast_panel != null:
		_status_toast_panel.theme = hud_theme
		_status_toast_lbl.add_theme_font_size_override("font_size", 14)
	if _book_modal != null:
		_book_modal.theme = book_theme
	if _wl_modal != null:
		_wl_modal.theme = neutral_theme
	if _map_modal != null:
		_map_modal.theme = map_theme
	if toast_bar != null:
		toast_bar.set_dark_override(_in_dungeon, false)


func _layout() -> void:
	var vs := _viewport_size()
	if _tl_panel != null:
		_tl_panel.position = Vector2(18.0, 16.0)
		_tl_panel.custom_minimum_size = Vector2(clampf(vs.x * 0.30, 380.0, 520.0), 0.0)
		_tl_panel.reset_size()

	if _hints_panel != null:
		var hw := clampf(vs.x * 0.72, 720.0, 1180.0)
		_hints_panel.custom_minimum_size = Vector2(hw, 0.0)
		_hints_panel.reset_size()
		var h_actual := maxf(32.0, _hints_panel.size.y)
		_hints_panel.position = Vector2((vs.x - maxf(hw, _hints_panel.size.x)) * 0.5, vs.y - h_actual - 10.0)

	var hint_top := _hints_panel.position.y if (_hints_panel != null and _hints_panel.visible) else (vs.y - 16.0)

	if _market_panel != null:
		var mw := clampf(vs.x * 0.25, 360.0, 440.0)
		_market_panel.custom_minimum_size = Vector2(mw, 0.0)
		_market_panel.reset_size()
		var mh_actual := maxf(180.0, _market_panel.size.y)
		if external_orchestrator_active and _tl_panel != null:
			# Stack cleanly beneath the top-left Status Card so bottom-left OnboardingOverlay has ZERO overlap.
			var tl_h := maxf(116.0, maxf(_tl_panel.get_combined_minimum_size().y, _tl_panel.size.y))
			_market_panel.position = Vector2(18.0, _tl_panel.position.y + tl_h + 12.0)
		else:
			_market_panel.position = Vector2(18.0, hint_top - mh_actual - 12.0)

	if _status_toast_panel != null:
		var sw := clampf(vs.x * 0.40, 420.0, 680.0)
		_status_toast_panel.custom_minimum_size = Vector2(sw, 0.0)
		_status_toast_panel.reset_size()
		var sh_actual := maxf(40.0, _status_toast_panel.size.y)
		_status_toast_panel.position = Vector2((vs.x - maxf(sw, _status_toast_panel.size.x)) * 0.5, hint_top - sh_actual - 12.0)

	if _book_modal != null:
		var bw := clampf(vs.x * 0.60, 820.0, 960.0)
		var bh := clampf(vs.y * 0.80, 620.0, 740.0)
		_book_modal.position = Vector2((vs.x - bw) * 0.5, (vs.y - bh) * 0.5)
		_book_modal.size = Vector2(bw, bh)

	if _wl_modal != null:
		var ww := clampf(vs.x * 0.88, 1080.0, 1440.0)
		var wh := clampf(vs.y * 0.86, 680.0, 790.0)
		_wl_modal.position = Vector2((vs.x - ww) * 0.5, (vs.y - wh) * 0.5)
		_wl_modal.size = Vector2(ww, wh)

	if _map_modal != null:
		var mpw := clampf(vs.x * 0.74, 980.0, 1180.0)
		var mph := clampf(vs.y * 0.76, 600.0, 690.0)
		_map_modal.position = Vector2((vs.x - mpw) * 0.5, (vs.y - mph) * 0.5)
		_map_modal.size = Vector2(mpw, mph)


func refresh(session: ValleySession, world: ValleyWorld, cam_label: String, in_dungeon: bool) -> void:
	_cached_session = session
	if _title_lbl == null or session == null or session.chronicle == null:
		return
	var sid := session.active_settlement_id
	var sname := session.settlement_name(sid)
	var bname := String(world.biome_id) if world != null else "temperate_meadow"
	var cult := session.settlement_culture(sid)
	if cult != _culture_id or in_dungeon != _in_dungeon:
		_culture_id = cult
		_in_dungeon = in_dungeon
		_apply_skins()

	_eyebrow_lbl.text = "HOLLOWBONE BARROW · FLOODED RELIQUARY" if in_dungeon else ("THE LIVING VALLEY · %s" % bname.replace("_", " ").to_upper())
	_title_lbl.text = "%s  ·  %s" % [sname, String(session.chronicle.call(&"get_date"))]

	var pstate := session.surfaces.player_state(active_slot) if session.surfaces.has_player(active_slot) else {}
	var coin := int(pstate.get("coin", 0))
	var hp := int(pstate.get("hp", 100))
	var n_quests := session.quest_director.get_quests_by_state("active").size()
	var n_caravans := session.valley_map.active_road_caravans(8).size()
	_stats_lbl.text = "Slot %d  |  HP %d  |  Coin %d cp  |  Quests %d  |  Caravans %d  |  %s" % [
		active_slot, hp, coin, n_quests, n_caravans, cam_label
	]

	var nst: Dictionary = session.needs.state_of(active_slot)
	var sst: Dictionary = session.swim.state_of(active_slot)
	var water_tag := "  ·  SWIMMING" if bool(sst.get("swimming", false)) else ("  ·  WADING" if bool(sst.get("in_water", false)) else "")
	_needs_lbl.text = "Wet %d%%  ·  Cold %d%%  ·  Stamina %d%%  ·  Breath %d%%%s" % [
		int(round(float(nst.get("wetness", 0.0)))),
		int(round(float(nst.get("cold", 0.0)))),
		int(round(float(nst.get("stamina_regen_mult", 1.0)) * 100.0)),
		int(round(float(sst.get("breath", 100.0)))),
		water_tag,
	]

	if show_hints:
		_hints_lbl.text = "WASD Move · V Cam · E Interact · J/I/M/K/L Hub · B Book · F8 Worldline · ` Console · F1-F3 Deeds · F4 Dungeon · F5 Travel · F6/F9 Save/Load · Esc Menu"
	_sync_ambient_visibility()

	# Update Culture-Skinned Bottom-Left Market Price Board
	var pb := session.price_board(sid)
	var msum := session.valley_map.summary_for_settlement(sid)
	var badges: Array = msum.get("alert_badges", [])
	var badge_s := ("  [%s]" % ", ".join(PackedStringArray(badges))) if not badges.is_empty() else ""
	_market_eyebrow.text = "%s PRICE BOARD (%s)" % [sname.to_upper(), _market_skin_id.replace("_", " ").to_upper()]
	_market_title.text = "Market Slate%s" % badge_s
	if _market_grid != null:
		for ch in _market_grid.get_children():
			_market_grid.remove_child(ch)
			ch.queue_free()
		for r: Dictionary in pb.get("goods", []).slice(0, 6):
			var c_name := Label.new()
			c_name.text = String(r["label"])
			c_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			c_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c_name.add_theme_font_size_override("font_size", 13)
			_market_grid.add_child(c_name)

			var c_price := Label.new()
			c_price.text = "%.2f" % float(r["price"])
			c_price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			c_price.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c_price.add_theme_font_size_override("font_size", 13)
			_market_grid.add_child(c_price)

			var c_band := Label.new()
			c_band.text = "(%s)" % String(r["band"]).to_upper()
			c_band.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			c_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c_band.add_theme_font_size_override("font_size", 12)
			_market_grid.add_child(c_band)

			var c_cp := Label.new()
			c_cp.text = "%d/%d cp" % [int(r["shop_buy_cp"]), int(r["shop_sell_cp"])]
			c_cp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			c_cp.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c_cp.add_theme_font_size_override("font_size", 13)
			_market_grid.add_child(c_cp)

	if _map_modal != null and _map_modal.visible:
		_refresh_map_modal(session)
	_layout()


func toggle_chronicle_book(session: ValleySession) -> bool:
	if _book_modal == null:
		return false
	var next_vis := not _book_modal.visible
	close_all_overlays()
	if next_vis and session != null:
		_book_ctrl.open_for_settlement(session.chronicle, session.active_settlement_id, active_slot, session.quest_log)
		_book_modal.visible = true
		_layout()
		_sync_ambient_visibility()
	return _book_modal.visible


func toggle_worldline(session: ValleySession, deed_name := "burn_granary") -> bool:
	if _wl_modal == null:
		return false
	var next_vis := not _wl_modal.visible
	close_all_overlays()
	if next_vis and session != null:
		var rep := _WorldlineView.run_scenario({
			preset = session.preset_name,
			seed = session.world_seed,
			jump_in_year = session.jump_in_year,
			settlement_id = session.active_settlement_id,
			deed = deed_name,
			forward_days = 5,
			player_slot = active_slot,
		})
		_wl_ctrl.display_report(rep)
		_wl_modal.visible = true
		_layout()
		_sync_ambient_visibility()
	return _wl_modal.visible


func toggle_local_map(session: ValleySession) -> bool:
	if _map_modal == null:
		return false
	var next_vis := not _map_modal.visible
	close_all_overlays()
	if next_vis and session != null:
		_cached_session = session
		_refresh_map_modal(session)
		_map_modal.visible = true
		_layout()
		_sync_ambient_visibility()
		_map_canvas.queue_redraw()
	return _map_modal.visible


func _refresh_map_modal(session: ValleySession) -> void:
	var qlines: PackedStringArray = []
	for q: Dictionary in session.quest_director.get_all_quests().slice(0, 6):
		var st := String(q.get("state", "active")).to_upper()
		var clk_d: Dictionary = q.get("clock", {}) if q.get("clock") is Dictionary else {}
		var surfs: Dictionary = q.get("surfaces", {}) if q.get("surfaces") is Dictionary else {}
		var clk := "%dd left (%s)" % [int(clk_d.get("days_remaining", 0)), String(clk_d.get("stage", ""))] if st == "ACTIVE" else st
		qlines.append("• [%s] %s @ %s — %s" % [
			String(q.get("quest_kind", "")),
			String(surfs.get("title", q.get("quest_id", ""))),
			String(q.get("settlement_name", "")),
			clk,
		])
	if qlines.is_empty():
		qlines.append("No active valley situations yet. Perform a deed or advance days.")
	_map_quests_lbl.text = "\n".join(qlines)

	var pstate := session.surfaces.player_state(active_slot) if session.surfaces.has_player(active_slot) else {}
	var jlines: PackedStringArray = []
	var jarr: Array = pstate.get("journal", [])
	for i in range(maxi(0, jarr.size() - 6), jarr.size()):
		var je: Dictionary = jarr[i]
		jlines.append("• [%s] %s: %s" % [String(je.get("kind", "note")).to_upper(), String(je.get("title", "")), String(je.get("body", ""))])
	if session.notice_feed != null and session.notice_feed.has_slot(active_slot):
		var nf_j: Array = session.notice_feed.get_journal(active_slot)
		for i in range(maxi(0, nf_j.size() - 3), nf_j.size()):
			var ne: Dictionary = nf_j[i]
			jlines.append("• [NOTICE] %s" % String(ne.get("text", "")))
	if jlines.is_empty():
		jlines.append("Journal clear (Slot %d). Rent a tavern room, work a shift, trade, or act on the valley." % active_slot)
	_map_journal_lbl.text = "\n".join(jlines)
	if _map_canvas != null:
		_map_canvas.queue_redraw()


func _draw_valley_map() -> void:
	if _map_canvas == null or _cached_session == null:
		return
	var sz := _map_canvas.size
	_map_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.14, 0.13, 0.10, 1.0))
	_map_canvas.draw_rect(Rect2(Vector2(2, 2), sz - Vector2(4, 4)), Color(0.68, 0.54, 0.32, 0.9), false, 2.0)

	var to_px := func(pos_m: Vector2) -> Vector2:
		var u := (pos_m.x + 1000.0) / 2000.0
		var v := (pos_m.y + 1000.0) / 2000.0
		return Vector2(lerpf(36.0, sz.x - 36.0, u), lerpf(44.0, sz.y - 44.0, v))

	var vm := _cached_session.valley_map
	for r: Dictionary in vm.roads:
		_map_canvas.draw_line(to_px.call(r["a"]), to_px.call(r["b"]), Color(0.64, 0.56, 0.40, 0.8), 3.0)

	var font := ThemeDB.fallback_font
	_map_canvas.draw_string(font, Vector2(14, 24), "2 x 2 km LIVING VALLEY MAP  (4 Hamlets · 6 Biomes · 1 Dungeon)", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.96, 0.86, 0.62))

	for h: Dictionary in vm.hamlets:
		var pt: Vector2 = to_px.call(h["pos_m"])
		var fam := bool(h["famine"])
		var burn := bool(h["burned_granary"])
		var col := Color(0.92, 0.28, 0.22) if (fam or burn) else Color(0.38, 0.78, 0.44)
		_map_canvas.draw_circle(pt, 11.0, col)
		_map_canvas.draw_circle(pt, 11.0, Color(0.96, 0.90, 0.74), false, 2.0)
		var lbl := "%s [%s] G:%.2f" % [String(h["name"]), String(h["biome"]), float(h["grain_price"])]
		_map_canvas.draw_string(font, pt + Vector2(-58, -16), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.96, 0.94, 0.86))
		if not (h["alert_badges"] as Array).is_empty():
			var bs := ", ".join(PackedStringArray(h["alert_badges"]))
			_map_canvas.draw_string(font, pt + Vector2(-58, 24), bs, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.52, 0.36))

	for z: Dictionary in vm.zones:
		var pt: Vector2 = to_px.call(z["pos_m"])
		var zcol := Color(0.66, 0.42, 0.88) if String(z["kind"]) == "dungeon" else Color(0.28, 0.76, 0.62)
		_map_canvas.draw_rect(Rect2(pt - Vector2(8, 8), Vector2(16, 16)), zcol)
		_map_canvas.draw_string(font, pt + Vector2(-48, 22), "%s [%s]" % [String(z["name"]), String(z["biome"])], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.84, 0.88, 0.96))

	for c: Dictionary in vm.active_road_caravans(8):
		var pt: Vector2 = to_px.call(c["pos_m"])
		_map_canvas.draw_circle(pt, 5.5, Color(0.98, 0.82, 0.26))
