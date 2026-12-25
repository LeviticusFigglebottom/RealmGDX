extends SceneTree
## Windowed M4 Quests & Worldline UI Captures (1600 x 900).
## Run windowed (NOT --headless):
##   godot --path spikes/m4_quests --fixed-fps 30 --script res://tools/capture_quests_ui.gd
## Outputs:
##   spikes/m4_quests/results/chronicle_book_and_quests.png (1600x900)
##   spikes/m4_quests/results/worldline_divergence.png      (1600x900)

const _DataRoot = preload("res://core/data_root.gd")
const _QuestData = preload("res://quests/quest_data.gd")
const _PlayerQuestLog = preload("res://quests/player_quest_log.gd")
const _QuestDirector = preload("res://quests/quest_director.gd")
const _ChronicleBook = preload("res://ui/chronicle_book.gd")
const _WorldlineView = preload("res://ui/worldline_view.gd")
const _ChronicleFormat = preload("res://core/chronicle_format.gd")

const CAP_W := 1600
const CAP_H := 900


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not ClassDB.class_exists("Chronicle"):
		push_error("Chronicle GDExtension not loaded; run --headless --import first.")
		quit(1)
		return
	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://results"))

	await _capture_book_and_quests()
	await _capture_worldline_divergence()

	print("M4 QUESTS UI CAPTURES: DONE")
	quit(0)


# ------------------------------------------------------------------ Capture 1: Chronicle Book + Quest Board
func _capture_book_and_quests() -> void:
	var qdata := _QuestData.new()
	qdata.load_all()
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(4)
	ch.create(_DataRoot.preset_path("old_empire"), 1, _DataRoot.schema_path())
	ch.run_years(8)

	var s1: int = (3 << 56) | 1
	var s4: int = (3 << 56) | 4  # Belorgard
	var dir := _QuestDirector.new(qdata, 1)
	var log := _PlayerQuestLog.new()
	log.ensure_slot(0)
	log.ensure_slot(1)
	dir.ensure_player_joined(ch, 0, s4)
	dir.ensure_player_joined(ch, 1, s1)
	dir.sync(ch, log, 0)

	# Slot 0 accepts all current open quests at y8 (including Belorgard's threat & organic shortages)
	var threat_q := {}
	for q: Dictionary in dir.get_quests_by_state("active"):
		log.accept_quest(0, q, int(ch.get_tick()))
		if String(q["quest_kind"]) == "clear_threat" and int(q["settlement_id"]) == s4:
			threat_q = q

	# Slot 0 clears Belorgard's threat via real Chronicle Deed so Belorgard's Book records a Worldline deed!
	if not threat_q.is_empty():
		dir.deed_kill_bandit_captain(ch, 0, s4, int(threat_q["situation_id"]), log)

	# Advance day-by-day until Slot 0's OWN journal genuinely contains:
	#   - a real active tracked quest past midpoint (pressing/critical visible clock bar + complication),
	#   - a real resolved Worldline quest tracked by Slot 0 (Belorgard's cleared threat), AND
	#   - a real organically MOOT quest that Slot 0 ACCEPTED and that resolved without player intervention!
	var active_with_comp := {}
	var resolved_wl_q := {}
	var moot_q := {}
	for _day in range(1, 26):
		ch.advance_days(1)
		dir.sync(ch, log, 0)
		for q: Dictionary in dir.get_quests_by_state("active"):
			log.accept_quest(0, q, int(ch.get_tick()))

		var best_prog := -1.0
		active_with_comp = {}
		for entry: Dictionary in log.get_entries(0, "active"):
			var q := dir.get_quest(String(entry["quest_id"]))
			if q.is_empty():
				continue
			var prog := float((q.get("clock", {}) as Dictionary).get("progress", 0.0))
			if not (q.get("active_complication", {}) as Dictionary).is_empty() and prog > best_prog:
				best_prog = prog
				active_with_comp = q
		for entry: Dictionary in log.get_entries(0, "completed"):
			var q := dir.get_quest(String(entry["quest_id"]))
			if not q.is_empty() and bool(q.get("player_linked", false)):
				resolved_wl_q = q
		for entry: Dictionary in log.get_entries(0, "moot"):
			var q := dir.get_quest(String(entry["quest_id"]))
			if not q.is_empty() and not String(q.get("moot_cause", "")).is_empty():
				moot_q = q
		if best_prog >= 0.40 and not resolved_wl_q.is_empty() and not moot_q.is_empty():
			break

	if active_with_comp.is_empty():
		for entry: Dictionary in log.get_entries(0, "active"):
			var q := dir.get_quest(String(entry["quest_id"]))
			if not q.is_empty():
				active_with_comp = q
				break

	if not active_with_comp.is_empty():
		log.record_rumor(0, {
			"rumor_id": "rumor_" + String(active_with_comp["quest_id"]),
			"situation_id": int(active_with_comp.get("situation_id", 0)),
			"settlement_id": int(active_with_comp.get("settlement_id", s4)),
			"tick": int(ch.get_tick()),
			"text": String((active_with_comp.get("surfaces", {}) as Dictionary).get("ambient_rumour", "")),
		})

	# Render into a dedicated native 1600x900 SubViewport (immune to OS DPI / taskbar clamping!)
	var svp := SubViewport.new()
	svp.size = Vector2i(CAP_W, CAP_H)
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.transparent_bg = false
	root.add_child(svp)

	var canvas := Control.new()
	canvas.position = Vector2.ZERO
	canvas.size = Vector2(CAP_W, CAP_H)
	canvas.clip_contents = true
	svp.add_child(canvas)

	var table_bg := ColorRect.new()
	table_bg.color = Color("#1d1510")
	table_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(table_bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override(&"margin_left", 16)
	margin.add_theme_constant_override(&"margin_right", 16)
	margin.add_theme_constant_override(&"margin_top", 12)
	margin.add_theme_constant_override(&"margin_bottom", 12)
	canvas.add_child(margin)

	var outer_vb := VBoxContainer.new()
	outer_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_vb.add_theme_constant_override(&"separation", 10)
	margin.add_child(outer_vb)

	# Top Inn Bar
	var top_bar := _panel(Color("#2a1c13"), Color("#7c5c34"), 8)
	outer_vb.add_child(top_bar)
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override(&"separation", 14)
	top_bar.add_child(top_hb)
	top_hb.add_child(_lbl("REALM M4 — IN-INN CHRONICLE BOOK & LIVE QUEST BOARD", 19, Color("#f7e7c4")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(sp)
	top_hb.add_child(_lbl("Old Empire (Seed 1)  |  %s  |  Belorgard  |  H=%s" % [
		_ChronicleFormat.format_date_short(String(ch.get_date()), int(ch.get_tick())),
		String(ch.state_hash()),
	], 13, Color("#d4bc94")))

	# Main Split Row
	var split := HBoxContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override(&"separation", 14)
	outer_vb.add_child(split)

	# LEFT PANEL: Live In-Inn Chronicle Book (Belorgard)
	var book := _ChronicleBook.new()
	book.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book.size_flags_vertical = Control.SIZE_EXPAND_FILL
	book.size_flags_stretch_ratio = 1.28
	split.add_child(book)
	book.open_for_settlement(ch, s4, 0, log)
	book.set_chapter(0, 0)  # Valley Annals (with Belorgard Worldline deed + why() chains)

	# RIGHT PANEL: Belorgard 8-Good Live Prices + M4 Quest Board (Active + Resolved Worldline + MOOT)
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 1.0
	right_col.add_theme_constant_override(&"separation", 10)
	split.add_child(right_col)

	# Right Top: Live 8-Good Belorgard Price Strip
	var pb: Dictionary = ch.view().prices(s4)
	var price_box := _panel(Color("#241b15"), Color("#705535"), 10)
	right_col.add_child(price_box)
	var pb_vb := VBoxContainer.new()
	pb_vb.add_theme_constant_override(&"separation", 6)
	price_box.add_child(pb_vb)
	pb_vb.add_child(_lbl("BELORGARD MARKET BOARD (LIVE CHRONICLE 8-GOOD PRICES)", 13, Color("#f2cf84")))
	var pgrid := GridContainer.new()
	pgrid.columns = 4
	pgrid.add_theme_constant_override(&"h_separation", 8)
	pgrid.add_theme_constant_override(&"v_separation", 5)
	pb_vb.add_child(pgrid)
	for g in pb.get("goods", []):
		var cell := _panel(Color("#30241b"), Color("#56412a"), 5)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override(&"separation", 1)
		cell.add_child(cv)
		var tid := String(g["theme_id"])
		var glbl := String(_ChronicleBook.GOOD_LABELS.get(tid, tid.capitalize()))
		var band := String(g["band"])
		var bcol := _price_band_col(band)
		cv.add_child(_lbl(glbl, 11, Color("#d4c4a8")))
		cv.add_child(_lbl("%.2f  [%s]" % [float(g["price"]), band.to_upper()], 12, bcol))
		pgrid.add_child(cell)

	# Quest Board Section Header
	var qb_hdr := HBoxContainer.new()
	qb_hdr.add_theme_constant_override(&"separation", 8)
	right_col.add_child(qb_hdr)
	qb_hdr.add_child(_lbl("QUEST BOARD & JOURNAL (SLOT 0)", 15, Color("#f7e7c4")))
	var sp_q := Control.new()
	sp_q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qb_hdr.add_child(sp_q)
	qb_hdr.add_child(_badge("SLOT 0: %d TRACKED" % log.get_entries(0).size(), Color("#2e5b3f"), Color("#effaf2")))
	qb_hdr.add_child(_badge("SLOT 1: %d (ISOLATED)" % log.get_entries(1).size(), Color("#314968"), Color("#e3f0ff")))

	# Card 1: Active Quest with Visible Clock Bar + Complication Note!
	if not active_with_comp.is_empty():
		right_col.add_child(_build_active_quest_card(active_with_comp))

	# Card 2: Resolved Worldline Quest (Belorgard Threat Cleared by Slot 0)
	if not resolved_wl_q.is_empty():
		right_col.add_child(_build_resolved_quest_card(resolved_wl_q))

	# Card 3: Organic MOOT Quest Card with exact Chronicle why() cause!
	if not moot_q.is_empty():
		right_col.add_child(_build_moot_quest_card(moot_q))

	var img := await _grab_frame(svp)
	var out_path := "res://results/chronicle_book_and_quests.png"
	img.save_png(out_path)
	print("SAVED ", ProjectSettings.globalize_path(out_path))

	svp.queue_free()
	await process_frame
	await process_frame


# ------------------------------------------------------------------ Capture 2: Dev Worldline Divergence Viewer
func _capture_worldline_divergence() -> void:
	var s1: int = (3 << 56) | 1
	var diff := _WorldlineView.run_scenario({
		"preset": "old_empire",
		"seed": 1,
		"jump_in_year": 2,
		"settlement_id": s1,
		"deed": "burn_granary",
		"forward_days": 5,
		"player_slot": 0,
		"amount": 90,
	})

	var svp := SubViewport.new()
	svp.size = Vector2i(CAP_W, CAP_H)
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.transparent_bg = false
	root.add_child(svp)

	var view := _WorldlineView.new()
	view.position = Vector2.ZERO
	view.size = Vector2(CAP_W, CAP_H)
	view.clip_contents = true
	svp.add_child(view)
	view.display_report(diff)

	var img := await _grab_frame(svp)
	var out_path := "res://results/worldline_divergence.png"
	img.save_png(out_path)
	print("SAVED ", ProjectSettings.globalize_path(out_path))

	svp.queue_free()
	await process_frame
	await process_frame


# ------------------------------------------------------------------ Quest Board Card Builders
func _build_active_quest_card(q: Dictionary) -> PanelContainer:
	var card := _panel(Color("#271e17"), Color("#b87c2a"), 10)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	card.add_child(vb)

	var cl: Dictionary = q.get("clock", {})
	var surf: Dictionary = q.get("surfaces", {})
	var comp: Dictionary = q.get("active_complication", {})
	var tier := String(cl.get("urgency_tier", "calm"))

	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 6)
	vb.add_child(top)
	top.add_child(_badge("ACTIVE", Color("#256343"), Color("#f2fff6")))
	top.add_child(_badge(String(q.get("quest_kind", "")).replace("_", " ").to_upper(), Color("#523a22"), Color("#f7e3bd")))
	top.add_child(_badge("URGENCY: " + tier.to_upper(), Color("#9c2d1e") if tier == "critical" else Color("#9e5c16"), Color("#fff8ea")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_lbl("@ " + String(q.get("settlement_name", "")), 12, Color("#d4bc94")))

	vb.add_child(_lbl(String(surf.get("title", "Active Quest")), 16, Color("#fff0ce")))
	vb.add_child(_lbl(String(surf.get("objective", "")), 13, Color("#e4d6bc"), true))
	vb.add_child(_lbl("Giver (%s): \"%s\"" % [String(q.get("giver_name", "")), String(surf.get("giver_offer", ""))], 12, Color("#d2bfa0"), true))

	# Visible Clock Progress Bar
	var clk_row := HBoxContainer.new()
	clk_row.add_theme_constant_override(&"separation", 8)
	vb.add_child(clk_row)
	var days_left := int(cl.get("days_remaining", 0))
	var ticks_left := int(cl.get("ticks_remaining", 0))
	var prog := float(cl.get("progress", 0.5))
	clk_row.add_child(_lbl("CLOCK (%s / %s):" % [String(cl.get("clock_kind", "standard")), String(cl.get("stage", "boil"))], 11, Color("#f2cf84")))
	var track := ColorRect.new()
	track.color = Color("#3e2e20")
	track.custom_minimum_size = Vector2(210, 14)
	clk_row.add_child(track)
	var fill := ColorRect.new()
	fill.color = Color("#d94832") if tier == "critical" else Color("#df9328")
	fill.position = Vector2(2, 2)
	fill.size = Vector2(maxf(6.0, 206.0 * clampf(prog, 0.0, 1.0)), 10.0)
	track.add_child(fill)
	clk_row.add_child(_lbl("%dd (%d ticks) left" % [days_left, ticks_left], 11, Color("#ffd494")))

	# Active Complication Note
	if not comp.is_empty():
		var cbox := _panel(Color("#362018"), Color("#b34a2b"), 7)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override(&"separation", 2)
		cbox.add_child(cvb)
		cvb.add_child(_lbl("COMPLICATION TRIGGERED — %s" % String(comp.get("title", "")), 11, Color("#ff9d76")))
		cvb.add_child(_lbl(String(comp.get("summary", "")), 12, Color("#f3dcc9"), true))
		vb.add_child(cbox)

	# Approaches line
	var app_names: Array[String] = []
	for a in surf.get("approaches", []):
		if a is Dictionary:
			app_names.append(String(a["approach"]).capitalize())
	var twist_lbl := String(q.get("template_id", "")).replace("_", " ").capitalize()
	vb.add_child(_lbl("Story Twist: %s  |  Approaches: %s" % [twist_lbl, ", ".join(app_names)], 11, Color("#b8a58a")))
	return card


func _build_resolved_quest_card(q: Dictionary) -> PanelContainer:
	var card := _panel(Color("#1b2620"), Color("#3e8759"), 9)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 3)
	card.add_child(vb)

	var surf: Dictionary = q.get("surfaces", {})
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 6)
	vb.add_child(top)
	top.add_child(_badge("RESOLVED", Color("#226b3f"), Color("#f2fff6")))
	top.add_child(_badge("WORLDLINE", Color("#8c2318"), Color("#fff4dc")))
	top.add_child(_lbl(_format_card_title(String(surf.get("title", "")), String(q.get("settlement_name", ""))), 14, Color("#e4f7ea")))

	vb.add_child(_lbl("Thanks: \"%s\"" % String(surf.get("giver_thanks", "")), 12, Color("#bfe2cb"), true))
	var why_arr: Array = q.get("why", [])
	if not why_arr.is_empty():
		vb.add_child(_lbl("Chronicle Cause: " + _ChronicleFormat.format_why_line(String(why_arr[0])), 11, Color("#98caa8"), true))
		if why_arr.size() >= 2:
			vb.add_child(_lbl("   ↳ " + _ChronicleFormat.format_why_line(String(why_arr[1])), 11, Color("#88b898"), true))
	return card


func _build_moot_quest_card(q: Dictionary) -> PanelContainer:
	var card := _panel(Color("#252120"), Color("#867360"), 9)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 4)
	card.add_child(vb)

	var surf: Dictionary = q.get("surfaces", {})
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 6)
	vb.add_child(top)
	top.add_child(_badge("MOOT (RESOLVED WITHOUT PLAYER)", Color("#6b5848"), Color("#f7efe4")))
	top.add_child(_lbl(_format_card_title(String(surf.get("title", "")), String(q.get("settlement_name", ""))), 14, Color("#e8dfd2")))

	vb.add_child(_lbl("Rumor: \"%s\"" % String(surf.get("giver_moot", "")), 12, Color("#d4c7b4"), true))
	vb.add_child(_lbl("Chronicle Cause (view.why): %s" % String(q.get("moot_cause", "")), 12, Color("#f2be7e"), true))
	var why_arr: Array = q.get("why", [])
	if not why_arr.is_empty():
		vb.add_child(_lbl("   ↳ Event: " + _ChronicleFormat.format_why_line(String(why_arr[0])), 11, Color("#b8ab9a"), true))
	return card


static func _format_card_title(title: String, settlement_name: String) -> String:
	if settlement_name.is_empty() or title.findn(settlement_name) != -1:
		return title
	return "%s — %s" % [title, settlement_name]


# ------------------------------------------------------------------ Helpers
func _grab_frame(svp: SubViewport) -> Image:
	for _i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img


static func _panel(bg: Color, bdr: Color, pad: int) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = bdr
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(5)
	sb.set_content_margin_all(pad)
	p.add_theme_stylebox_override(&"panel", sb)
	return p


static func _badge(txt: String, bg: Color, fg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override(&"panel", sb)
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override(&"font_size", 11)
	l.add_theme_color_override(&"font_color", fg)
	p.add_child(l)
	return p


static func _lbl(txt: String, sz: int, col: Color, wrap := false) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func _price_band_col(band: String) -> Color:
	match band:
		"scarce": return Color("#ff7b72")
		"dear": return Color("#f5a742")
		"fair": return Color("#e6dcc6")
		"cheap": return Color("#7ae2a0")
		"glut": return Color("#7cc7ff")
		_: return Color("#e6dcc6")
