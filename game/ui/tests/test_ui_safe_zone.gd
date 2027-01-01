extends SceneTree
## Headless safe-zone and text-size walk of the UI that can be built without loading the valley
## (docs/UI_GODOT_AUDIT_SPEC.md section 3).
##
## The project stretches canvas_items / keep_height, so the canvas is 900 units tall at every window size and only
## its width changes with the aspect ratio. The gate is "no drawn control within 20 px of a screen edge at
## 1280x720", which is 25 canvas units. This suite builds each surface inside a viewport of 1600x900 (16:9),
## 2133x900 (21:9) and 1440x900 (16:10) units (a headless root window has no real size to stretch from) and
## checks every visible drawing control:
##   - its drawn rect (clipped to any scroll area or clipping parent) keeps 25 units from every canvas edge,
##     unless it covers 95% of the canvas (scrims and backdrops, judged by name as tools/overhaul_checks does);
##   - text is upright;
##   - text is 12 units or larger (14.4 px at 1080p; the floor for body text is 14 px at 1080p).
## Surfaces: title, New Journey (both steps), Advanced (rules, history), Load, Settings (five tabs), Credits, Co-op,
## Realm Tools; the pause column (gilt and dark) with the settings window on each tab; the HUD with a prompt, a
## region banner, a toast, a crosshair and a lock-on plate; a caption with a named speaker; the interaction card.
## The valley-only screens (hub pages, codex, atlas, notice board) are walked by
## tests/overhaul_checks/ui_layout_probe.gd.
##
## Run: godot --headless --path game --script res://ui/tests/test_ui_safe_zone.gd
## Exit code = number of failures.

const CANVASES: Array[Vector2i] = [Vector2i(1600, 900), Vector2i(2133, 900), Vector2i(1440, 900)]
const MARGIN_DU := 25.0          # 20 px at 1280x720 (0.8 px per unit)
const MIN_TEXT_DU := 12          # 14.4 px at 1080p (1.2 px per unit)
const FULL_COVER := 0.95
const DRAWING := ["Label", "RichTextLabel", "Button", "LinkButton", "CheckBox", "CheckButton", "OptionButton",
	"MenuButton", "LineEdit", "TextEdit", "Panel", "PanelContainer", "ColorRect", "TextureRect", "NinePatchRect",
	"ProgressBar", "TextureProgressBar", "ItemList", "Tree", "TabBar", "HSlider", "VSlider", "SpinBox"]
const TEXT := ["Label", "RichTextLabel", "Button", "LinkButton", "CheckBox", "CheckButton", "OptionButton",
	"MenuButton", "LineEdit", "TextEdit"]
const SETTINGS_TABS: Array[String] = ["display", "audio", "controls", "accessibility", "gameplay"]

var fails := 0
var checks := 0
var rects_seen := 0
var texts_seen := 0
var smallest_text := 9999
var _allow := RegEx.new()
var _host: SubViewport = null
var _scratch := ""


class StubScene:
	extends Node
	var hud: Node = null
	var player_ctrl: Node = null
	var session: RefCounted = null
	var prefs_store: ClientPrefsStore = null
	var local_slot := 0
	var _in_dungeon := false


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL ", what)
	else:
		print("ok   ", what)


func _initialize() -> void:
	_allow.compile("(?i)(title|main_?menu|map|journal|codex|dim(mer)?\\b|backdrop|scrim|fade|vignette|letterbox|root|canvas)")
	call_deferred("_run")


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	_scratch = "user://ui_safe_zone_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(_scratch.path_join("saves"))
	for canvas: Vector2i in CANVASES:
		_host = SubViewport.new()
		_host.name = "Canvas%dx%d" % [canvas.x, canvas.y]
		_host.size = canvas
		_host.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(_host)
		await _frames(2)
		var got := _host.get_visible_rect().size
		ok(absf(got.x - float(canvas.x)) <= 1.0 and absf(got.y - 900.0) <= 0.5,
			"canvas is %dx900 units (got %.0fx%.0f)" % [canvas.x, got.x, got.y])
		await _title(canvas)
		await _pause(canvas)
		await _hud(canvas)
		await _caption(canvas)
		await _card(canvas)
		_host.queue_free()
		_host = null
		await _frames(2)
	await _backdrop()
	_static_font_scan()
	_remove_dir(_scratch)
	paused = false
	await _frames(3)
	print("SAFE_ZONE rects=%d texts=%d smallest_text_du=%d (%.1f px at 1080p)" % [rects_seen, texts_seen, smallest_text, float(smallest_text) * 1.2])
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(fails)


func _remove_dir(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	for sub: String in d.get_directories():
		_remove_dir(path.path_join(sub))
	for f: String in d.get_files():
		d.remove(f)
	DirAccess.remove_absolute(path)


# ------------------------------------------------------------------ surfaces

func _title(canvas: Vector2i) -> void:
	var menu: Control = (load("res://scenes/menu/main_menu.gd") as GDScript).new()
	menu.name = "MainMenu"
	menu.set("prefs_dir", _scratch)
	menu.set("saves_root", _scratch.path_join("saves"))
	menu.set("auto_quit_on_exit", false)
	_host.add_child(menu)
	await _frames(4)
	_check(canvas, "title", menu)
	menu.call(&"start_new_game_flow", 1)
	await _frames(3)
	_check(canvas, "journey: your realm", menu)
	menu.call(&"set_wizard_step", 4)
	await _frames(3)
	_check(canvas, "journey: where you begin", menu)
	menu.call(&"set_wizard_step", 2)
	await _frames(3)
	_check(canvas, "advanced: world rules", menu)
	menu.call(&"set_wizard_step", 3)
	await _frames(3)
	_check(canvas, "advanced: history", menu)
	menu.call(&"set_wizard_step", 1)
	menu.call(&"show_screen", "load_game")
	await _frames(3)
	_check(canvas, "load journey (empty)", menu)
	menu.call(&"show_screen", "settings")
	var sw: Variant = menu.call(&"settings_window")
	for tab: String in SETTINGS_TABS:
		if sw != null:
			sw.call(&"select_tab", tab)
		await _frames(3)
		_check(canvas, "title settings: " + tab, menu)
	for screen: String in ["credits", "coop"]:
		menu.call(&"show_screen", screen)
		await _frames(3)
		_check(canvas, "title " + screen, menu)
	menu.call(&"show_screen", "title")
	menu.call(&"set_realm_tools_open", true)
	await _frames(3)
	_check(canvas, "realm tools", menu)
	menu.call(&"set_realm_tools_open", false)
	menu.queue_free()
	await _frames(3)


func _pause(canvas: Vector2i) -> void:
	var scene := StubScene.new()
	scene.name = "StubScene"
	scene.prefs_store = ClientPrefsStore.new(true, "", _scratch)
	_host.add_child(scene)
	var pm := ValleyPauseMenu.new()
	pm.name = "ValleyPauseMenu"
	pm.scene = scene
	scene.add_child(pm)
	await _frames(2)
	pm.open()
	await _frames(3)
	_check(canvas, "pause column", pm)
	var sw := pm.settings_window()
	sw.persist = false
	sw.open()
	for tab: String in SETTINGS_TABS:
		sw.select_tab(tab)
		await _frames(3)
		_check(canvas, "pause settings: " + tab, pm)
	sw.close()
	pm.set_dark_place(true)
	await _frames(3)
	_check(canvas, "pause column, dark place", pm)
	pm.close(false)
	paused = false
	scene.queue_free()
	await _frames(3)


func _hud(canvas: Vector2i) -> void:
	var hud := ValleyHUD.new()
	hud.name = "ValleyHUD"
	hud.active_slot = 0
	_host.add_child(hud)
	await _frames(3)
	hud.show_prompt("Speak with the salt merchant")
	hud.show_location_banner("Watchtower Crag & Hollowbone Barrow", "Late afternoon")
	hud.show_toast("The granary at Belorgard has burned.")
	hud.set_crosshair(&"aim")
	hud.set_lock_target(true, "Ser Aldric of the Long Road", 0.6, 0.4, "Duelist")
	await _frames(4)
	_check(canvas, "hud with prompt, banner, toast, crosshair, lock plate", hud)
	# The HUD's clusters draw themselves (the walk above sees only stock controls), so their own rects are checked too.
	var outside: Array[String] = []
	var clusters: Dictionary = hud.ambient_panel_rects()
	for key: String in clusters.keys():
		var r: Rect2 = clusters[key]
		if r.size.x < 1.0 or r.size.y < 1.0:
			continue
		if r.position.x < MARGIN_DU - 0.05 or r.position.y < MARGIN_DU - 0.05 or r.end.x > float(canvas.x) - MARGIN_DU + 0.05 or r.end.y > float(canvas.y) - MARGIN_DU + 0.05:
			outside.append("%s at [%.0f, %.0f, %.0f, %.0f]" % [key, r.position.x, r.position.y, r.size.x, r.size.y])
	ok(clusters.size() >= 3 and outside.is_empty(), "hud @%dx900: %d clusters keep %d units from every edge%s" % [canvas.x, clusters.size(), int(MARGIN_DU), _list(outside)])
	hud.queue_free()
	await _frames(3)


func _caption(canvas: Vector2i) -> void:
	var layer := CanvasLayer.new()
	layer.name = "CaptionLayer"
	layer.layer = 14
	_host.add_child(layer)
	var strip := CaptionStrip.new()
	strip.name = "CaptionStrip"
	strip.player_slot = 0
	strip.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(strip)
	await _frames(2)
	strip.push_caption(&"bark_merchant", "Fine goods, fair weight.", SoundBank.BUS_VOICE, "merchant", false)
	await _frames(4)
	_check(canvas, "caption, named speaker", strip)
	var shown := strip.active_caption_texts()
	var line := shown[0] if not shown.is_empty() else ""
	ok(line.to_lower().begins_with("merchant") and line.contains("Fine goods"), "caption names its speaker on the line (\"%s\")" % line)
	var one_line := true
	for l: Label in strip.active_labels():
		if l.get_line_count() > 1:
			one_line = false
	ok(one_line, "caption is one line at %dx900" % canvas.x)
	ok(strip.panel_rect().size.y <= 40.0, "caption pill is 48 px or less at 1080p (%.1f units = %.1f px)" % [strip.panel_rect().size.y, strip.panel_rect().size.y * 1.2])
	strip.clear_captions()
	strip.push_caption(&"bark_guard", "Move along.", SoundBank.BUS_VOICE, "", false)
	await _frames(3)
	shown = strip.active_caption_texts()
	line = shown[0] if not shown.is_empty() else ""
	ok(line.to_lower().begins_with("guard"), "a spoken caption with no speaker takes the name from its cue (\"%s\")" % line)
	layer.queue_free()
	await _frames(3)


func _card(canvas: Vector2i) -> void:
	var presenter := InteractionCardPresenter.new()
	presenter.name = "CardPresenter"
	_host.add_child(presenter)
	await _frames(2)
	presenter.present({
		"title": "Grand Guild Hall Notice-Post", "subtitle": "Draidor, the valley road",
		"body": "Cured mine-salt barrels, pack-mule barter and fresh road rumours along the East Caravan Pullout.",
		"facts": [{"k": "Caravan house & escort", "v": "Amber Road Syndicate, escort 14"}, {"k": "Pouch & barter", "v": "360 cp, salt x2, pelts x6"},
			{"k": "Wagon cargo & route", "v": "Salt barrels 13, value 1222 cp"}, {"k": "Trade rumours & audits", "v": "2 rumours, 0 manifest audits"}],
		"choices": [{"id": "buy", "text": "Buy Salt Provisions", "enabled": true, "hint": "Purchase cured mine-salt rations from the caravan's wagon cargo"},
			{"id": "trade", "text": "Trade Valley Pelts", "enabled": true, "hint": "Barter cured valley pelts for silver-copper coin at roadside factor rates"},
			{"id": "rumour", "text": "Purchase Regional Trade Rumour", "enabled": true, "hint": "Pay 12 cp for word of shortages and fair prices along the valley road"},
			{"id": "inspect", "text": "Inspect Caravan Manifest", "enabled": false, "hint": "Review the wagon's cargo tally, armed escort, merchant house and route"}],
		"show_hints": true, "footer": "The caravan leaves at dusk.", "realm_material": "forge_iron",
	})
	await _frames(4)
	_check(canvas, "interaction card, four facts and four choices", presenter)
	presenter.dismiss()
	presenter.queue_free()
	await _frames(3)


## The title's pictures, brought up headless: each is there in full size with its nearness, they come from several worlds, and the picture
## on the screen covers it, takes no mouse and never shows its own edge while the eye sways.
func _backdrop() -> void:
	var b: Control = (load("res://scenes/menu/title_backdrop.gd") as GDScript).new()
	b.name = "TitleBackdrop"
	b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(b)
	await _frames(1)
	var live := bool(b.call(&"build_live"))
	ok(live, "the title has pictures to show (%s)" % String(b.get("status")))
	if live:
		for i in 600:
			if b.find_child("TitleView", true, false) != null:
				break
			await _frames(1)
		var view := b.find_child("TitleView", true, false) as TextureRect
		ok(view != null and view.texture != null and view.texture.get_width() >= 2560 and view.mouse_filter == Control.MOUSE_FILTER_IGNORE and view.get_global_rect().encloses(b.get_global_rect()),
			"its picture covers the screen in full size and takes no mouse (%s)" % String(b.get("showing")))
		var far := 0.0
		for k in 400:
			var e: Vector2 = b.call(&"shift_at", float(k) * 0.5)
			far = maxf(far, maxf(absf(e.x), absf(e.y)))
		var spare := 0.5 - 0.5 / float(b.get("GROW"))
		ok(far > 0.0 and far < spare, "the sway moves the nearest thing by at most %.4f of the picture, of %.4f it keeps in hand" % [far, spare])
	b.call(&"teardown")
	b.queue_free()
	await _frames(3)


## Every UI script the track owns: no font size override written as a number under 12, and no floor under 12 in a
## computed one (`maxi(10, ...)`, `clampi(..., 10, 16)`). Catches screens this suite does not open.
func _static_font_scan() -> void:
	var roots: Array[String] = ["res://ui", "res://scenes/menu", "res://dialogue/ui"]
	var files: Array[String] = ["res://audio/caption_strip.gd", "res://scenes/valley/valley_hud.gd", "res://scenes/valley/valley_pause_menu.gd",
		"res://quests/emergent/notice_board_view.gd", "res://scenes/valley/valley_activity_stations.gd",
		"res://scenes/valley/valley_road_encounters.gd", "res://scenes/valley/valley_wilderness_sites.gd", "res://scenes/valley/valley_pillar_hub.gd"]
	for r: String in roots:
		_collect_gd(r, files)
	var literal := RegEx.new()
	literal.compile("font_size\"\\s*,\\s*(\\d+)\\s*\\)")
	var floor_a := RegEx.new()
	floor_a.compile("font_size\".*maxi\\(\\s*(\\d+)\\s*,")
	var floor_b := RegEx.new()
	floor_b.compile("font_size\".*clampi\\(.*,\\s*(\\d+)\\s*,\\s*\\d+\\s*\\)\\s*\\)")
	var bad: Array[String] = []
	var lines_seen := 0
	for path: String in files:
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
			continue
		var ln := 0
		while not f.eof_reached():
			var line := f.get_line()
			ln += 1
			if line.find("font_size") < 0:
				continue
			lines_seen += 1
			for rx: RegEx in [literal, floor_a, floor_b]:
				var m := rx.search(line)
				if m != null and int(m.get_string(1)) < MIN_TEXT_DU:
					bad.append("%s:%d (%s)" % [path.trim_prefix("res://"), ln, m.get_string(1)])
					break
		f.close()
	ok(lines_seen > 200 and bad.is_empty(), "no font size or font floor under %d units in %d UI scripts (%d font lines)%s" % [MIN_TEXT_DU, files.size(), lines_seen, _list(bad)])


func _collect_gd(dir_path: String, into: Array[String]) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	for sub: String in d.get_directories():
		if sub == "tests" or sub == "tools":
			continue
		_collect_gd(dir_path.path_join(sub), into)
	for f: String in d.get_files():
		if f.ends_with(".gd"):
			into.append(dir_path.path_join(f))


# ------------------------------------------------------------------ the walk

func _rect_of(c: Control) -> Rect2:
	return c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)


func _alpha(ci: CanvasItem) -> float:
	var a := ci.self_modulate.a
	var n: Node = ci
	while n != null and n is CanvasItem:
		a *= (n as CanvasItem).modulate.a
		n = n.get_parent()
	return a


func _font_size(c: Control) -> int:
	if c is RichTextLabel:
		return c.get_theme_font_size(&"normal_font_size")
	return c.get_theme_font_size(&"font_size")


func _has_text(c: Control) -> bool:
	if c is OptionButton:
		return (c as OptionButton).item_count > 0
	var t: Variant = c.get("text")
	if t is String and String(t).strip_edges() != "":
		return true
	if c is LineEdit:
		return (c as LineEdit).placeholder_text.strip_edges() != ""
	return false


func _check(canvas: Vector2i, what: String, from: Node) -> void:
	var w := float(canvas.x)
	var h := float(canvas.y)
	var edge: Array[String] = []
	var small: Array[String] = []
	var rotated: Array[String] = []
	var covers: Array[String] = []
	var n_rects := 0
	var stack: Array[Node] = [from]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			stack.append(ch)
		if not (n is Control):
			continue
		var c := n as Control
		if not c.is_visible_in_tree() or not (c.get_class() in DRAWING) or _alpha(c) < 0.02:
			continue
		if c.size.x < 1.0 or c.size.y < 1.0:
			continue
		var r := _rect_of(c)
		var clipped := false
		var p: Node = c.get_parent()
		while p != null:
			if p is Control and ((p as Control).clip_contents or p is ScrollContainer):
				r = r.intersection(_rect_of(p as Control))
				if r.size.x < 0.5 or r.size.y < 0.5:
					clipped = true
					break
			p = p.get_parent()
		if clipped:
			continue
		n_rects += 1
		var path := String(from.get_path_to(c))
		if r.size.x * r.size.y >= FULL_COVER * w * h:
			if _allow.search(String(c.name)) == null:
				covers.append("%s (%s)" % [path, c.get_class()])
			continue
		if r.position.x < MARGIN_DU - 0.05 or r.position.y < MARGIN_DU - 0.05 or r.end.x > w - MARGIN_DU + 0.05 or r.end.y > h - MARGIN_DU + 0.05:
			edge.append("%s (%s) at [%.0f, %.0f, %.0f, %.0f]" % [path, c.get_class(), r.position.x, r.position.y, r.size.x, r.size.y])
		if c.get_class() in TEXT and _has_text(c):
			texts_seen += 1
			var fs := _font_size(c)
			smallest_text = mini(smallest_text, fs)
			if fs < MIN_TEXT_DU:
				small.append("%s %d du \"%s\"" % [path, fs, String(c.get("text")).left(40)])
			if absf(c.get_global_transform_with_canvas().get_rotation()) > 1e-4:
				rotated.append(path)
	rects_seen += n_rects
	var tag := "%s @%dx900" % [what, canvas.x]
	ok(n_rects > 0, "%s: drew something (%d rects)" % [tag, n_rects])
	ok(edge.is_empty(), "%s: no control within %d units of an edge%s" % [tag, int(MARGIN_DU), _list(edge)])
	ok(covers.is_empty(), "%s: nothing but a scrim or backdrop covers the canvas%s" % [tag, _list(covers)])
	ok(small.is_empty(), "%s: no text under %d units%s" % [tag, MIN_TEXT_DU, _list(small)])
	ok(rotated.is_empty(), "%s: all text upright%s" % [tag, _list(rotated)])


func _list(items: Array[String]) -> String:
	if items.is_empty():
		return ""
	var shown := items.slice(0, 6)
	return " -> %d: %s%s" % [items.size(), "; ".join(shown), " ..." if items.size() > 6 else ""]
