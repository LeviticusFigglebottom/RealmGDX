extends SceneTree
## The plate behind the HUD's goal line is as large as its words (lead, 12-24: two lines on a plate for one, over leaves).
##   GP1  one to four lines, at three window shapes and every text size, said before the HUD is seen and after: the
##        plate holds every line with an even margin above and below, and nothing is cut
##   GP2  the text size changed while a goal stands: the plate follows, up and down again
##   GP3  the longest goal in the game's own data, at the length the first hour cuts at
##   GP4  the feedback plate, which wraps its words too: one line after three keeps no room for three
##   GP5  on every plate of the HUD the words stand on the full of its ground, not in its fading rim
##   GP6  the goal's and the feedback's plate are as wide as their longest line, with the same room left and right of it, and the
##        words stand on the full ground there too; planted: the old width, and the old room at the side
##   godot --headless --path game --script res://ui/tests/test_goal_plate.gd   (exit = failures)

const SHAPES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const SIZES: Array[float] = [0.85, 1.0, 1.25, 1.5, 1.75]
const SAID: Array[String] = ["Rest the night.", "Find work in town: the notice board by the market cross, or ask at the Flagon.",
	"Find work in town: the notice board by the market cross, or ask at the Sunken Flagon. Marta kn…"]
const Art := preload("res://ui/kit/ui_art.gd")

var fails := 0
var checks := 0


func ok(cond: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += int(not cond)
	print("%s %s  %s" % ["ok  " if cond else "FAIL", what, "" if cond else str(detail)])


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## What is wrong with a plate and its words: "" when it holds them.
static func fault(panel: PanelContainer, l: Label) -> String:
	var lines := l.get_line_count()
	var tall := 0.0
	for i in lines:
		tall += l.get_line_height(i)
	var box := panel.get_theme_stylebox(&"panel")
	var room := panel.size.y - box.get_margin(SIDE_TOP) - box.get_margin(SIDE_BOTTOM)
	if l.get_visible_line_count() < lines:
		return "%d of %d lines seen" % [l.get_visible_line_count(), lines]
	if room < tall - 1.0 or room > tall + 1.0 + lines * 4.0:
		return "%d lines of %.0f on a plate with room for %.0f" % [lines, tall, room]
	if absf(l.position.y - box.get_margin(SIDE_TOP)) > 1.0 or absf(box.get_margin(SIDE_TOP) - box.get_margin(SIDE_BOTTOM)) > 1.5:
		return "uneven: %.1f above" % l.position.y
	return ""


func _hud() -> CanvasLayer:
	var h: CanvasLayer = (load("res://scenes/valley/valley_hud.gd") as GDScript).new()
	root.add_child(h)
	h.set_process(false)
	return h


func _run() -> void:
	var seen_lines := {}
	var bad: Array = []
	var n := 0
	for shape: Vector2i in SHAPES:
		root.size = shape
		for size: float in SIZES:
			for hidden: bool in [false, true]:
				for t: String in SAID:
					var h := _hud()
					await _frames(1)
					var panel: PanelContainer = h.get(&"_goal_panel")
					var l: Label = h.get(&"_goal_lbl")
					if hidden:                                      # as at the start of a journey: said while the HUD is away
						(h as CanvasLayer).visible = false
						h.call(&"set_goal", t)
						await _frames(1)
						h.call(&"set_text_scale", size)
						(h as CanvasLayer).visible = true
					else:
						h.call(&"set_text_scale", size)
						h.call(&"set_goal", t)
					await _frames(3)
					n += 1
					seen_lines[l.get_line_count()] = true
					var f := fault(panel, l)
					if f != "":
						bad.append([shape, size, hidden, t.left(12), f])
					h.free()
	ok(bad.is_empty() and n == 90, "GP1 %d plates hold their words, of %s lines" % [n, seen_lines.keys()], [bad.size(), bad.slice(0, 5)])
	var h := _hud()
	await _frames(2)
	var panel: PanelContainer = h.get(&"_goal_panel")
	var l: Label = h.get(&"_goal_lbl")
	h.call(&"set_goal", SAID[1])
	var steps: Array = []
	for size: float in [1.0, 1.75, 1.0, 0.85]:
		h.call(&"set_text_scale", size)
		await _frames(3)
		steps.append([size, fault(panel, l), panel.size.y])
	ok(steps.all(func(s: Array) -> bool: return s[1] == "") and steps[0][2] == steps[2][2] and steps[1][2] > steps[0][2], "GP2 the plate follows the text size both ways", steps)
	panel.size.y -= 20.0
	l.position.y -= 4.0
	ok(fault(panel, l) != "", "GP2 planted: a plate too small for its words is caught")
	h.free()
	await _gp3()
	await _gp4_5()
	await _gp6()
	print("goal_plate: %d checks, %d failed" % [checks, fails])
	quit(fails)


## Every goal the data holds, cut as ValleyFirstHour cuts it: the longest, at the largest text.
func _gp3() -> void:
	var all: Array[String] = []
	_goals(DataRoot.load_json("quests/errands.json"), all)
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://ui/strings/en_ui.json"))["strings"]
	var aims := 0                                       # the first line's goals are in the string table
	for k: String in table:
		if k.begins_with("quest.wilkin.aim."):
			all.append(table[k])
			aims += 1
	for i in all.size():                                # a name as long as the town's longest where the row leaves one open
		all[i] = RegEx.create_from_string("\\{[^}]*\\}").sub(all[i], "Marta Quillfeather", true)
	ok(aims >= 8 and all.size() - aims >= 8, "GP3 the goals are found where they are written: %d of the first line, %d of the errands" % [aims, all.size() - aims])
	if all.is_empty():
		return
	all.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	var most := 0
	var bad: Array = []
	var h := _hud()
	h.call(&"set_text_scale", 1.75)
	for t: String in all.slice(0, 12):
		h.call(&"set_goal", t if t.length() <= 96 else t.left(95) + "…")
		await _frames(3)
		var l: Label = h.get(&"_goal_lbl")
		most = maxi(most, l.get_line_count())
		var f := fault(h.get(&"_goal_panel"), l)
		if f != "":
			bad.append([t, f])
	h.free()
	ok(bad.is_empty() and all.size() > 8 and most <= 4, "GP3 the longest goals of the data (%d letters, %d lines) are whole at the largest text" % [all[0].length(), most], bad)


func _goals(v: Variant, out: Array[String]) -> void:
	if v is Dictionary:
		for k: String in v:
			if k.begins_with("objective") and v[k] is String:
				out.append(v[k])
			else:
				_goals(v[k], out)
	elif v is Array:
		for x: Variant in v:
			_goals(x, out)


## How dark a plate's ground is `d` du inside its box from the top (or the bottom): 0..1 of its full.
static func ground_at(box: StyleBox, d: float, below: bool) -> float:
	var img: Image = (box.get(&"texture") as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var x := img.get_width() / 2
	var e: Vector4 = box.get(&"expand")
	var y := int((d + (e.w if below else e.y)) / float(box.get(&"tex_scale")))
	y = clampi(img.get_height() - 1 - y if below else y, 0, img.get_height() - 1)
	return img.get_pixel(x, y).a / img.get_pixel(x, img.get_height() / 2).a


## The room beside the longest line: [left, right].
static func sides(panel: PanelContainer, l: Label) -> Array:
	var p := TextParagraph.new()
	p.width = l.size.x
	p.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	p.add_string(l.text, l.get_theme_font(&"font"), l.get_theme_font_size(&"font_size"))
	var w := 0.0
	for i in p.get_line_count():
		w = maxf(w, p.get_line_width(i))
	var x := l.get_global_rect().position.x - panel.get_global_rect().position.x
	return [x, panel.size.x - x - w]


## How full the ground is where the words begin, `d` du in from its left end.
static func ground_side(box: StyleBox, d: float) -> float:
	var img: Image = (box.get(&"texture") as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var y := img.get_height() / 2
	return img.get_pixel(clampi(int(d / float(box.get(&"tex_scale"))), 0, img.get_width() / 2), y).a / img.get_pixel(img.get_width() / 2, y).a


func _gp6() -> void:
	var bad: Array = []
	var old_caught := false
	for size: float in [1.0, 1.5]:
		var h := _hud()
		h.call(&"set_text_scale", size)
		for t: String in SAID:
			h.call(&"set_goal", t)
			h.set(&"_status_toast_timer", 0.0)
			h.call(&"show_toast", t, 30.0)
			await _frames(3)
			var g: Array = sides(h.get(&"_goal_panel"), h.get(&"_goal_lbl"))
			if absf(g[0] - g[1]) > 4.0:
				bad.append(["goal", size, t.left(12), g])
			var toast: PanelContainer = h.get(&"_status_toast_panel")
			var s: Array = sides(toast, h.get(&"_status_toast_lbl"))
			if s[1] > toast.get_theme_stylebox(&"panel").get_margin(SIDE_RIGHT) + 4.0:
				bad.append(["feedback", size, t.left(12), s])
			if t == SAID[1] and size == 1.0:
				(h.get(&"_goal_lbl") as Label).custom_minimum_size.x = 380.0
				await _frames(3)
				g = sides(h.get(&"_goal_panel"), h.get(&"_goal_lbl"))
				old_caught = g[1] - g[0] > 4.0
		h.free()
	ok(bad.is_empty(), "GP6 the plates are as wide as their longest line", bad)
	ok(old_caught, "GP6 planted: the old width is caught")
	var h2 := _hud()
	await _frames(2)
	var faint: Array = []
	for n: StringName in [&"_goal_panel", &"_status_toast_panel", &"_prompt_panel", &"_target_panel", &"_location_banner"]:
		var box := (h2.get(n) as PanelContainer).get_theme_stylebox(&"panel")
		var g := ground_side(box, box.get_margin(SIDE_LEFT))
		if g < 0.95:
			faint.append([n, g])
	ok(faint.is_empty(), "GP6 the words begin on the full ground of five plates", faint)
	var pill := (h2.get(&"_goal_panel") as PanelContainer).get_theme_stylebox(&"panel")
	ok(ground_side(pill, 22.0) < 0.95, "GP6 planted: the old room at the side is caught", ground_side(pill, 22.0))
	h2.free()


func _gp4_5() -> void:
	var h := _hud()
	await _frames(2)
	var toast: PanelContainer = h.get(&"_status_toast_panel")
	var l: Label = h.get(&"_status_toast_lbl")
	h.call(&"show_toast", "The ground near Evebrook would not hold. You were set down on firm land, some 220 paces south of it, and your horse stands by you.")
	await _frames(3)
	var tall := toast.size.y
	h.set(&"_status_toast_timer", 0.0)
	h.call(&"show_toast", "Saved.")
	await _frames(3)
	ok(tall > toast.size.y and l.get_line_count() == 1 and toast.size.y < 60.0, "GP4 the feedback plate goes back to one line", [tall, toast.size.y, l.get_line_count()])
	var faint: Array = []
	for n: StringName in [&"_goal_panel", &"_status_toast_panel", &"_prompt_panel", &"_target_panel", &"_location_banner"]:
		var box := (h.get(n) as PanelContainer).get_theme_stylebox(&"panel")
		for below: bool in [false, true]:
			var g := ground_at(box, box.get_margin(SIDE_BOTTOM if below else SIDE_TOP), below)
			if g < 0.8:
				faint.append([n, below, g])
	ok(faint.is_empty(), "GP5 the words of five plates stand on the full of their ground", faint)
	var thin := Art.slice(Art.WASH, {content = Vector4(22, 7, 22, 7), expand = Vector4.ZERO})
	ok(ground_at(thin, 7.0, false) < 0.5, "GP5 planted: words in the fading rim are caught", ground_at(thin, 7.0, false))
	h.free()
