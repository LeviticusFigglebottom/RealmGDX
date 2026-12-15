extends SceneTree
## Overhaul UI layout probe (runtime half of tools/overhaul_checks/ui_layout.py).
## Loads the valley, then for each target resolution and each screen (the plain HUD, the pause menu, every
## realm-hub screen, and anything the scene lists through an optional `overhaul_probe_screens()` /
## `overhaul_probe_open(name)` / `overhaul_probe_close(name)` hook) records every visible drawing Control's rect in
## screen pixels (clipped to every ScrollContainer and clip_contents parent above it; a control clipped to
## under half a pixel is not recorded), its rotation and text, plus the merchant bark's caption pill.
## The project stretches canvas_items / keep_height, so layout depends only on the aspect ratio: the window
## is set to a size with the target's aspect that fits the monitor, and rects are scaled to the target pixels.
## Works headless or windowed.
## Run: godot --path game --script res://tests/overhaul_checks/ui_layout_probe.gd -- out=<file.json>

const RESOLUTIONS := [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1080), Vector2i(3840, 2160)]
const BARK_SPEAKER := "merchant"
const BARK_TEXT := "Fine goods, fair weight."
const DRAWING := ["Label", "RichTextLabel", "Button", "LinkButton", "CheckBox", "CheckButton", "OptionButton",
	"MenuButton", "LineEdit", "TextEdit", "Panel", "PanelContainer", "ColorRect", "TextureRect", "NinePatchRect",
	"ProgressBar", "TextureProgressBar", "ItemList", "Tree", "TabBar", "HSlider", "VSlider", "SpinBox"]
const HUB_SCREENS := ["journal", "inventory", "map", "market", "crafting", "chronicle", "character", "companions", "council", "crime"]

var _out := "user://overhaul_checks/ui_layout.json"
var _lv: Node


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	call_deferred("_run")


func _run() -> void:
	var packed: PackedScene = load("res://scenes/valley/living_valley.tscn")
	_lv = packed.instantiate()
	root.add_child(_lv)
	await _frames(240)
	var runs: Array = []
	for res: Vector2i in RESOLUTIONS:
		_fit_window(res)
		await _frames(6)
		for screen: String in _screens():
			if not _open(screen):
				continue
			await _frames(6)
			var run := {resolution = [res.x, res.y], screen = screen, controls = _walk(res)}
			if screen == "hud":
				var bark: Dictionary = await _bark(res)
				if not bark.is_empty():
					run["bark"] = bark
			runs.append(run)
			_close(screen)
			await _frames(3)
	var doc := {probe = "ui_layout_probe.gd", runs = runs}
	DirAccess.make_dir_recursive_absolute(_out.get_base_dir())
	var f := FileAccess.open(_out, FileAccess.WRITE)
	if f == null:
		push_error("ui_layout_probe: cannot write %s" % _out)
	else:
		f.store_string(JSON.stringify(doc, "  "))
		f.close()
		print("ui_layout_probe: %d runs -> %s" % [runs.size(), _out])
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _fit_window(res: Vector2i) -> void:
	var screen := DisplayServer.screen_get_usable_rect().size if DisplayServer.get_name() != "headless" else Vector2i(1600, 1200)
	var k := minf(1.0, minf(float(screen.x) * 0.95 / res.x, float(screen.y) * 0.95 / res.y))
	var sz := Vector2i(int(round(res.x * k)), int(round(res.y * k)))
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(sz)
	root.size = sz


func _screens() -> Array[String]:
	var out: Array[String] = ["hud", "pause"]
	for s: String in HUB_SCREENS:
		out.append("hub:" + s)
	if _lv.has_method("overhaul_probe_screens"):
		for s in _lv.call("overhaul_probe_screens"):
			out.append("hook:" + String(s))
	return out


func _open(screen: String) -> bool:
	if screen == "hud":
		return true
	if screen == "pause":
		var pm: Variant = _lv.get("pause_menu")
		if pm != null and (pm as Object).has_method("open"):
			pm.call("open")
			return true
		return false
	if screen.begins_with("hub:"):
		return _lv.has_method("action_open_realm_hub") and bool(_lv.call("action_open_realm_hub", StringName(screen.substr(4))))
	if screen.begins_with("hook:"):
		return bool(_lv.call("overhaul_probe_open", screen.substr(5)))
	return false


func _close(screen: String) -> void:
	if screen == "pause":
		var pm: Variant = _lv.get("pause_menu")
		if pm != null and (pm as Object).has_method("close"):
			pm.call("close", false)
	elif screen.begins_with("hub:"):
		var orch: Variant = _lv.get("hud_orchestrator")
		if orch != null and (orch as Object).has_method("close_screens"):
			orch.call("close_screens")
	elif screen.begins_with("hook:") and _lv.has_method("overhaul_probe_close"):
		_lv.call("overhaul_probe_close", screen.substr(5))


## Canvas units -> target screen pixels.
func _to_px(ctrl: Control, res: Vector2i) -> Rect2:
	var vp := ctrl.get_viewport()
	var xf := vp.get_final_transform() * ctrl.get_global_transform_with_canvas()
	var r := xf * Rect2(Vector2.ZERO, ctrl.size)
	var k := float(res.y) / float(maxi(1, root.size.y))
	return Rect2(r.position * k, r.size * k)


func _alpha(ci: CanvasItem) -> float:
	var a := ci.self_modulate.a
	var n: Node = ci
	while n != null and n is CanvasItem:
		a *= (n as CanvasItem).modulate.a
		n = n.get_parent()
	return a


func _walk(res: Vector2i) -> Array:
	var out: Array = []
	var stack: Array[Node] = [root]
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
		var r := _to_px(c, res)
		# What is drawn is what counts: a row scrolled out of its ScrollContainer, or the part of a control
		# outside a clipping parent, is not on screen (it used to be reported as "within 20 px of the edge").
		var clipped_away := false
		var up: Node = c.get_parent()
		while up != null and not clipped_away:
			if up is Control and ((up as Control).clip_contents or up is ScrollContainer):
				r = r.intersection(_to_px(up as Control, res))
				clipped_away = r.size.x < 0.5 or r.size.y < 0.5
			up = up.get_parent()
		if clipped_away:
			continue
		var txt: Variant = c.get("text")
		out.append({
			"path": "/root/" + String(root.get_path_to(c)), "class": c.get_class(),
			"rect": [snappedf(r.position.x, 0.1), snappedf(r.position.y, 0.1), snappedf(r.size.x, 0.1), snappedf(r.size.y, 0.1)],
			"rotation": c.get_global_transform_with_canvas().get_rotation(),
			"text": String(txt).left(80) if txt is String else "",
		})
	return out


func _bark(res: Vector2i) -> Dictionary:
	var cs: Variant = _lv.get("caption_strip")
	if cs == null:
		return {}
	var strip := cs as CaptionStrip
	strip.clear_captions()
	strip.push_caption(&"bark_merchant", BARK_TEXT, SoundBank.BUS_VOICE, BARK_SPEAKER, false)
	await _frames(4)
	var lines := 0
	var stack: Array[Node] = [strip]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			stack.append(ch)
		if n is Label and String((n as Label).text).contains("Fine goods"):
			lines = maxi(lines, (n as Label).get_line_count())
		elif n is RichTextLabel and String((n as RichTextLabel).text).contains("Fine goods"):
			lines = maxi(lines, (n as RichTextLabel).get_line_count())
	var pr := strip.panel_rect()
	var k := float(res.y) / float(maxi(1, root.size.y))
	var px := strip.get_viewport().get_final_transform() * pr
	strip.clear_captions()
	return {rect = [px.position.x * k, px.position.y * k, px.size.x * k, px.size.y * k], lines = lines}
