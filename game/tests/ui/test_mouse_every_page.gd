extends "res://tests/ui/test_every_card.gd"
## A newcomer with a mouse and no manual: every page, card, choice, shop and window of the real valley by InputEventMouse
## alone, sent through the root viewport (polish/mouse_reach_audit.gd). For each:
##
##   cursor    while it stands the pointer is free (the capture's one owner says so); gone, the pointer is held again
##   under     whatever can be pressed is what lies under the pointer, and it lights up there
##   wheel     what the page hides below, the wheel brings up
##   click     a left click on one of its buttons presses that button
##   close     a left click on its close button puts it away, and he walks again
##
##   CAL       planted: a button under a glass pane, a dark button and a held pointer are each caught
##   godot --headless --path game --script res://tests/ui/test_mouse_every_page.gd   (exit = failures)
##   MOUSE_ONLY="shop" walks only pages whose name holds the word; MOUSE_TABLE=<file> writes the table as markdown

const Mouse := preload("res://polish/mouse_reach_audit.gd")
const LedgerSpecsT := preload("res://ui/ledger/ledger_specs.gd")

var rows: Array[Dictionary] = []
var _hits := 0


func _run() -> void:
	print("=== test_mouse_every_page ===")
	only = OS.get_environment("MOUSE_ONLY")
	h = Host.new(self)
	h.TEXT_MAX = 1.0
	h.CANVAS = Vector2i(1600, 900)
	h.vp.size = h.CANVAS
	(h.vp.get_parent() as Control).size = Vector2(h.CANVAS)
	await _calibrate()
	v = await h.open_valley("mouse_every_page")
	v.atmosphere_rig.set_hour(10.0, true)
	v.ai_director.set_hour(10.0)
	await h.settle(20)
	_ready_the_world()
	MouseCaptureOwner.gameplay(v, true, 0)
	_shut_all()
	await h.settle(4)
	h.ok(_owner().desired_mode() == Input.MOUSE_MODE_CAPTURED, "CAL with no page open the pointer is held (%s)" % str(_owner().reasons()))
	for c: Array in _pages():
		if only == "" or String(c[0]).contains(only):
			await _one(String(c[0]), c[1])
	for c: Array in _cards():
		if only == "" or String(c[0]).contains(only):
			await _one("card / " + String(c[0]), c[1])
	_table()
	quit(await h.finish("MOUSE_EVERY_PAGE_SUMMARY"))


func _owner() -> MouseCaptureOwner:
	return MouseCaptureOwner.of(v, 0)


func _calibrate() -> void:
	var page := Control.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.vp.add_child(page)
	var b := Button.new()
	b.name = "Planted"
	b.text = "Planted"
	b.position = Vector2(300, 300)
	b.size = Vector2(200, 50)
	page.add_child(b)
	b.pressed.connect(func() -> void: _hits += 1)
	await h.settle(3)
	await Mouse.click(root, Vector2(400, 325))
	var r: Dictionary = await Mouse.walk(root, page)
	h.ok(_hits == 1 and (r["blocked"] as Array).is_empty(), "CAL a click sent to the window presses the button under it (%d, %s)" % [_hits, str(r)])
	var glass := ColorRect.new()
	glass.name = "Glass"
	glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_child(glass)
	await h.settle(2)
	r = await Mouse.walk(root, page)
	h.ok((r["blocked"] as Array).size() == 1, "CAL planted: a button under a glass pane is caught %s" % str(r["blocked"]))
	glass.free()
	var flat := StyleBoxFlat.new()
	for st: StringName in [&"normal", &"hover"]:
		b.add_theme_stylebox_override(st, flat)
	b.add_theme_color_override(&"font_hover_color", b.get_theme_color(&"font_color"))
	r = await Mouse.walk(root, page)
	h.ok((r["dark"] as Array).size() == 1, "CAL planted: a button that never lights up is caught")
	page.queue_free()
	await h.settle(2)


func _shut_all() -> void:
	ValleyTalk.of(v).close()
	if v.pause_menu.visible:
		v.pause_menu.close(true)
	var o := v.hud_orchestrator
	if o.is_photo_mode_open():
		o.exit_photo_mode()
	o.close_screens()
	o.close_interaction_card()
	for s: String in v.overhaul_probe_screens():
		v.overhaul_probe_close(s)
	if v.hud.is_any_overlay_open():
		v.hud.close_all_overlays()
	if v.valley_gear.is_exchange_open():
		v.valley_gear.get(&"_exchange").call(&"close")
	paused = false
	v.sync_modal_input_state(true)


## [[name, opener]]: what is no card of a lane's own (those are test_every_card's).
func _pages() -> Array:
	var out: Array = []
	for k: String in ItemSources.doc()["keepers"]:
		out.append(["shop / " + k, v.valley_gear.open_shop.bind(k)])
	out.append(["chest", v.valley_gear.open_chest.bind(0)])
	out.append(["talk", func() -> void: v.overhaul_probe_open("talk")])
	out.append(["road choice", func() -> void:
		var o := v.get_node_or_null(ValleyOrientation.NODE_NAME) as ValleyOrientation
		o.ask_road_choice()])
	for id: String in ValleyActivityStations.STATION_ORDER:
		out.append(["station / " + id, v.action_open_activity_station.bind(id)])
	for id: Variant in v.get_road_encounter_positions():
		out.append(["road meeting / " + String(id), v.action_open_road_encounter.bind(String(id))])
	for id: Variant in v.get_wilderness_site_positions():
		out.append(["wild site / " + String(id), v.action_open_wilderness_site.bind(String(id))])
	for i in 3:
		out.append(["market stall %d" % i, func() -> void: v.deeds_presenter.call(&"open_stall", i)])
	out.append(["watch", v.deeds_presenter.open_arrest])
	out.append(["wait", ValleyRest.of(v).open_wait])
	out.append(["inn bed", ValleyRest.of(v).ask_inn])
	out.append(["stable", ValleyMounts.of(v).open_stable_card.bind(0)])
	out.append(["saddle", ValleySaddle.of(v).open_card.bind(0)])
	out.append(["water", ValleyWater.of(v).open_card.bind(0)])
	for k: String in ["door", "table"]:
		out.append(["homestead / " + k, ValleyHomestead.of(v).open_card.bind(0, k)])
	for k: String in ["hatch", "healer"]:
		out.append(["needs / " + k, ValleyNeeds.of(v).open_card.bind(0, k)])
	for st: String in StationCraft.STATION_SPECS:
		out.append(["craft / " + st, ValleyCraftStations.of(v).open.bind(st)])
	for sid: StringName in PlayerScreensHost.SCREEN_ORDER:
		out.append(["hub / " + String(sid), v.action_open_realm_hub.bind(sid)])
	for pid: StringName in LedgerSpecsT.page_ids():
		out.append(["ledger / " + String(pid), v.action_toggle_realm_ledger.bind(pid)])
	out.append(["book", v.action_toggle_book])
	out.append(["worldline", v.action_toggle_worldline_ledger])
	out.append(["valley map", v.action_toggle_map])
	out.append(["codex", v.action_open_codex])
	out.append(["atlas", v.action_open_atlas])
	out.append(["notices", v.action_open_notice_board])
	out.append(["photo mode", v.action_toggle_photo_mode.bind(true)])
	out.append(["pause", func() -> void: v.pause_menu.open()])
	out.append(["pause / settings", func() -> void:
		v.pause_menu.open()
		v.pause_menu.settings_window()
		if not v.pause_menu.is_settings_open():
			v.pause_menu._show_settings_view(true, false)])
	return out


## What stands before the player: every window of the kit that shows, topmost last; else the open thing's own root.
func _page_now() -> Control:
	var best: Control = null
	var layer := -999
	for n: Node in v.find_children("*", "Control", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or c.get_script() == null or n.is_queued_for_deletion():
			continue
		var path := String((c.get_script() as Script).resource_path)
		if not (path.ends_with("ui_window.gd") or path.ends_with("road_choice_panel.gd") or path.ends_with("valley_pause_menu.gd")
				or path.ends_with("dialogue_panel.gd")):
			continue
		var cl := c.get_canvas_layer_node()
		var at := cl.layer if cl != null else 0
		if at >= layer:
			layer = at
			best = c
	if best != null:
		return best
	var talk := ValleyTalk.of(v)
	if talk.is_open():
		return talk.panel.get(&"_root") as Control
	for m: String in ["_book_modal", "_wl_modal", "_ledger_modal", "_map_modal"]:
		var c: Variant = v.hud.get(StringName(m))
		if c is Control and (c as Control).is_visible_in_tree():
			return c
	for m: String in ["_codex_overlay", "_notice_board_overlay", "atlas_overlay", "_atlas_window", "photo_mode"]:
		var c: Variant = v.hud_orchestrator.get(StringName(m))
		if c is Control and (c as Control).is_visible_in_tree():
			return c
	return v.pause_menu.get(&"_main_view") as Control if v.pause_menu.visible else null


func _open(opener: Callable) -> Control:
	_shut_all()
	await h.settle(2)
	opener.call()
	await h.settle(4)
	return _page_now()


static func _named(page: Control, words: Array) -> BaseButton:
	for c: Control in Mouse.Pad.interactive_under(page):
		if c is BaseButton and words.any(func(w: String) -> bool: return String(c.name).begins_with(w)):
			return c as BaseButton
	for c: Control in Mouse.Pad.interactive_under(page):      # a talk is left by its last line
		if c is Button and (c as Button).text.contains("Farewell"):
			return c as BaseButton
	return null


func _one(tag: String, opener: Callable) -> void:
	var page := await _open(opener)
	var row := {"page": tag, "faults": [] as Array[String], "controls": 0}
	rows.append(row)
	var bad: Array = row["faults"]
	if page == null:
		row["none"] = true
		print("  INFO %s: nothing opened" % tag)
		return
	if _owner().desired_mode() != Input.MOUSE_MODE_VISIBLE:
		bad.append("NO CURSOR (held; reasons %s)" % str(_owner().reasons()))
	var r: Dictionary = await Mouse.walk(root, page)
	row["controls"] = r["controls"]
	if int(r["controls"]) == 0:
		bad.append("nothing on it can be pressed")
	for k: String in ["blocked", "dark", "unseen"]:
		var a: Array = r[k]
		if not a.is_empty():
			bad.append("%s %d: %s" % [k, a.size(), "; ".join(PackedStringArray(a.slice(0, 3)))])
	# a click on the first thing that is no way out
	page = await _open(opener)
	if page != null:
		for c: Control in Mouse.Pad.interactive_under(page):
			if c is BaseButton and not c is OptionButton and not String(c.name).begins_with("Close") and not String(c.name) in ["MainMenuButton", "QuitDesktopButton"]:
				if not await Mouse.bring(root, c):
					continue
				var got := [0]
				(c as BaseButton).pressed.connect(func() -> void: got[0] += 1)
				var at := Mouse.seen_rect(c).get_center()
				var who := Mouse.says(c)
				await Mouse.click(root, at)
				if int(got[0]) != 1:
					bad.append("a click on %s pressed it %d times" % [who, got[0]])
				break
	# the close button
	page = await _open(opener)
	var x := _named(page, ["Close", "Leave", "ResumeButton", "BackButton"]) if page != null else null
	if x == null:
		bad.append("no close button for the mouse" + (" on %s: %s" % [page.get_path(), "; ".join(PackedStringArray(Mouse.Pad.interactive_under(page).slice(-4).map(func(c: Control) -> String: return Mouse.says(c))))] if page != null else ""))
	else:
		await Mouse.bring(root, x)
		await Mouse.click(root, Mouse.seen_rect(x).get_center())
		await h.settle(4)
		var still := _page_now()
		if still != null:
			bad.append("the close button left %s standing: %s" % [String(still.name), "; ".join(PackedStringArray(Mouse.Pad.interactive_under(still).slice(0, 3).map(func(c: Control) -> String: return Mouse.says(c))))])
		elif not v.player_ctrl.input_enabled:
			bad.append("closed, and he does not walk")
		elif _owner().desired_mode() != Input.MOUSE_MODE_CAPTURED:
			bad.append("closed, and the pointer stays free %s" % str(_owner().reasons()))
	h.ok(bad.is_empty(), "%s: %d things, by the mouse alone%s" % [tag, r["controls"], "" if bad.is_empty() else "  >> " + " | ".join(PackedStringArray(bad))])


func _table() -> void:
	var f := FileAccess.open(OS.get_environment("MOUSE_TABLE"), FileAccess.WRITE) if OS.get_environment("MOUSE_TABLE") != "" else null
	if f == null:
		return
	f.store_line("| page | things | by the mouse alone |\n|---|---|---|")
	for r: Dictionary in rows:
		f.store_line("| %s | %s | %s |" % [r["page"], r["controls"], "not opened here" if r.has("none") else ("good" if (r["faults"] as Array).is_empty() else "<br>".join(PackedStringArray(r["faults"])).replace("|", "/"))])
	f.close()
