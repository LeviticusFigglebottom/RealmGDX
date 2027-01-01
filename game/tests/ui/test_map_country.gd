extends SceneTree
## The map with the open country round Belorgard (REALM_REGION=1): one map, from the village green to the country's edge.
##   CM1  it opens on the ground about him; the sheet is the whole plan, and every village of it lies there where it stands
##   CM11 a town says "you are here" only when he is in it
##   CM10 opened before the whole country is drawn, the page has home, names and a line that says the rest comes, and it fills by itself
##   CM2  at every nearness and size no name lies on another, none is cut; planted: two names on one spot are caught
##   CM3  closer, the ground is drawn in a finer hand where he looks, one sheet at a time, and no more are kept than KEPT
##   CM4  looked far away from himself, an arrow at the edge says where he is; its key, and the controller's, bring him back
##   CM5  keys alone: take hold of the chart, move it, set a pin, let go; the page stays open and the focus is not lost
##   CM6  what he saw far out is seen on the sheet there, and nowhere else
##   CM9  every house of every other village and town is drawn where it stands, turned as it stands; planted: one moved is missed
##   CM8  a land's and a highroad's name is on the chart only once he has seen some of it, and out there the words say the land he stands in
##   CM15 the whole country fills its frame, the legend folded behind its button; unfolded it stands beside the chart; near, the chart has the breadth
##   CM16 the towns' names stay where they were as he learns the country (on the smallest frame most of them), none is without its name; planted: placed by what he knows alone, they go about
##   CM18 somebody who asks for him has a sign and a short name, and is never the place he stands by; planted: taken for a place
##   CM19 his own arrow lies over everything, also over the banner of his quest
##   CM22 a house's name stands by its own sign or is led to it; planted: led from the edge of the whole pile
##   CM23 the quest's name touches its own banner or is led to it, whatever lies there; planted: it stands by the pile's edge without a line
##   CM24 a house's line runs past another's sign only where no free place near spares it that; planted: the first free place, whatever its line passes
##   CM21 the whole country has the window to itself, the column folds away; planted: under title and tabs it is small
##   CM20 the column: where he stands, his quest (name, how far, which way, what to do), his marks, then the chosen place
##   CM17 the quest's name stands by its banner, in two lines rather than at the end of a long one
##   CM25 close over his town the houses of trade say what they are for, and no name lies on a roof while there is free ground; planted: they do
##   CM26 a sign without a name says its word when it is pointed at, and only then
##   CM7  what the page costs to open and to read again (told, no limit made up)
##   godot --headless --path game --script res://tests/ui/test_map_country.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const Source := preload("res://ui/map/chart_source.gd")
const Ground := preload("res://ui/map/chart_ground.gd")
const Book := preload("res://ui/map/place_book.gd")
const Goal := preload("res://quests/quest_goal.gd")
const UiWindow := preload("res://ui/kit/ui_window.gd")
const SHAPES: Array[Vector2] = [Vector2(842, 540), Vector2(1200, 560), Vector2(420, 640)]
const SPANS: Array[float] = [0.0, 1500.0, 700.0, 330.0, 210.0]      # 0: the whole

var u: Object
var v: LivingValley
var launcher: RealmLauncher


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "1")
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _until(ok: Callable, ms: int) -> bool:
	var end := Time.get_ticks_msec() + ms
	while not bool(ok.call()) and Time.get_ticks_msec() < end:
		await process_frame
	return bool(ok.call())


func _send(action: StringName, pad := false) -> void:
	for ev: InputEvent in InputMap.action_get_events(action):
		if (ev is InputEventKey and not pad) or (ev is InputEventJoypadButton and pad):
			for down: bool in [true, false]:
				var k := ev.duplicate()
				k.set(&"pressed", down)
				root.push_input(k)
				await _frames(2)
			return


func _overlaps(rows: Array, shape: Vector2) -> Array:
	var out: Array = []
	for a in rows.size():
		var la: Rect2 = rows[a]["label"]
		if not la.has_area():
			continue
		if not Rect2(Vector2.ZERO, shape).encloses(la):
			out.append("cut: %s" % rows[a]["text"])
		for b in rows.size():
			if a != b and ((b > a and la.intersects(rows[b]["label"])) or ((rows[b]["mark"] as Rect2).has_area() and la.intersects((rows[b]["mark"] as Rect2).grow(-0.5)))):
				out.append("%s on %s" % [rows[a]["text"], rows[b]["text"] if String(rows[b]["text"]) != "" else rows[b]["what"]])
	return out


## His quest is the inn, he stands before it, somebody asks for him there and his mark is set: the quest's name touches its own banner, or a
## line leads to that very banner.
func _quest_at_its_banner(canvas: Control, inn: Dictionary) -> void:
	var script := canvas.get_script() as GDScript
	var adrift := {false: [], true: []}
	var sheets := 0
	for old: bool in [false, true]:
		script.set(&"planted_pile", old)
		for shape: Vector2 in SHAPES:
			for span: float in [1400.0, 330.0, 260.0, 210.0]:
				var c := script.new() as Control
				for k: StringName in [&"near", &"ground", &"finer", &"places", &"lands", &"to_come", &"words", &"name_font", &"small_font"]:
					c.set(k, canvas.get(k))
				var at: Vector2 = inn["at"]
				c.set(&"hero", {"at": at + Vector2(8, 10), "yaw": 0.0})
				c.set(&"goal", {"at": at, "title": "Down the Meadow Road"})
				var mine: Array[Dictionary] = [{"at": at + Vector2(9, 8), "kind": "mark", "sign": "shelter", "label": "Shelter"}]
				c.set(&"pins", mine)
				c.size = shape
				c.set(&"_free_span", span)
				c.set(&"_free_at", at)
				for r: Dictionary in c.call(&"layout"):
					if r["what"] == "goal":
						sheets += int(not old)
						var l: Rect2 = r["label"]
						var m: Rect2 = r["mark"]
						var line: PackedVector2Array = script.call(&"lead_of", r)
						var led := not line.is_empty() and m.grow(3.0).has_point(line[0]) and l.grow(1.0).has_point(line[1])
						if not l.has_area() or not led and not l.grow(12.0).intersects(m):
							adrift[old].append([shape, span, l, m, line])
				c.free()
	script.set(&"planted_pile", false)
	u.check(sheets >= 8 and adrift[false].is_empty(), "CM23: in a crowd of signs the quest's name touches its banner or is led to it, on %d sheets" % sheets, adrift[false])
	u.check(not adrift[true].is_empty(), "CM23 planted: by the pile's edge it has neither", adrift[true])


## The houses' names near by, with his quest and his mark at the inn: how many signs of others their lines pass, and which.
func _lines_past_nobody(canvas: Control, inn: Dictionary) -> void:
	var script := canvas.get_script() as GDScript
	var past := {false: [], true: []}
	var led := {false: 0, true: 0}
	for old: bool in [false, true]:
		script.set(&"planted_past", old)
		for shape: Vector2 in SHAPES + ([Vector2(1500, 900)] as Array[Vector2]):
			for span: float in [330.0, 260.0, 210.0]:
				var c := script.new() as Control
				for k: StringName in [&"near", &"ground", &"finer", &"places", &"lands", &"to_come", &"words", &"name_font", &"small_font"]:
					c.set(k, canvas.get(k))
				var at: Vector2 = inn["at"]
				c.set(&"hero", {"at": at + Vector2(8, 10), "yaw": 0.0})
				c.set(&"goal", {"at": at, "title": "Down the Meadow Road"})
				var mine: Array[Dictionary] = [{"at": at + Vector2(9, 8), "kind": "mark", "sign": "shelter", "label": "Shelter"}]
				c.set(&"pins", mine)
				c.size = shape
				c.set(&"_free_span", span)
				c.set(&"_free_at", at)
				var rows: Array[Dictionary] = c.call(&"layout")
				for r: Dictionary in rows:
					if not (r["label"] as Rect2).has_area():
						continue
					var line: PackedVector2Array = script.call(&"lead_of", r)
					led[old] += int(not line.is_empty())
					var n: int = script.call(&"passed", r, rows, line)
					if n > 0:
						past[old].append([r["text"], n, shape, span])
				c.free()
	script.set(&"planted_past", false)
	var sum := func(a: Array) -> int: return a.reduce(func(t: int, x: Array) -> int: return t + int(x[1]), 0)
	print("INFO CM24: lines %s, signs passed %d (planted %d): %s" % [led, sum.call(past[false]), sum.call(past[true]), past[false]])
	var inns: Array = past[false].filter(func(x: Array) -> bool: return x[0] == String(inn.get("short", inn["name"])))
	u.check(led[false] >= 5 and inns.is_empty(), "CM24: no line to the inn's name runs past another's sign", inns)
	u.check(sum.call(past[true]) > sum.call(past[false]), "CM24 planted: the first free place, and more signs are passed", past[true])


## He stands at the inn's door, in the middle of the town: its name stands by its own sign, or a line leads to that very sign.
func _names_at_their_signs(page: MapScreen, canvas: Control) -> void:
	var inn: Array = ((page.get(&"_chart") as Dictionary)["places"] as Array).filter(func(p: Dictionary) -> bool: return String(p.get("sign", "")) == "mug")
	u.check(inn.size() == 1, "CM22: the inn is on his map", inn.size())
	if inn.size() != 1:
		return
	_quest_at_its_banner(canvas, inn[0])
	_lines_past_nobody(canvas, inn[0])
	var script := canvas.get_script() as GDScript
	var adrift := {false: [], true: []}
	var named := {false: 0, true: 0}
	for old: bool in [false, true]:
		script.set(&"planted_pile", old)
		for shape: Vector2 in SHAPES:
			for span: float in [330.0, 260.0, 210.0]:
				var c := script.new() as Control
				for k: StringName in [&"near", &"ground", &"finer", &"places", &"lands", &"to_come", &"goal", &"pins", &"words", &"name_font", &"small_font"]:
					c.set(k, canvas.get(k))
				c.set(&"hero", {"at": (inn[0]["at"] as Vector2) + Vector2(4, 4), "yaw": 0.0})
				c.size = shape
				c.set(&"_free_span", span)
				c.set(&"_free_at", inn[0]["at"])
				for r: Dictionary in c.call(&"layout"):
					if int(r["id"]) == int(inn[0]["id"]) and (r["label"] as Rect2).has_area():
						named[old] += 1
						var l: Rect2 = r["label"]
						var line: PackedVector2Array = script.call(&"lead_of", r)
						var from: Vector2 = line[0] if not line.is_empty() else (r["at"] as Vector2).clamp(l.position, l.end)
						if from.distance_to(r["at"]) > float(r["h"]) * 0.8 + 12.0:
							adrift[old].append([shape, span, snappedf(from.distance_to(r["at"]), 0.1)])
				c.free()
	script.set(&"planted_pile", false)
	u.check(adrift[false].is_empty() and named[false] >= 5, "CM22: the inn's name belongs to its own sign: named on %d of 9 sheets" % named[false], adrift[false])
	u.check(not adrift[true].is_empty(), "CM22 planted: led from the edge of all that lies there it is adrift", adrift[true])


## The whole country is the largest picture of the map: the title and the tabs leave it the window, the column folds away.
func _unfolded(host: PlayerScreensHost, page: MapScreen, canvas: Control) -> void:
	var win := host.get(&"_win") as UiWindow
	var tabs := win.tab_row.get_parent() as Control
	var land := func() -> float:
		var r: Rect2 = canvas.call(&"sheet_rect")
		return ((canvas.call(&"to_canvas", r.end) as Vector2).y - (canvas.call(&"to_canvas", r.position) as Vector2).y) / win.window_rect().size.y
	page.set_zoom_mode(MapScreen.ZOOM_WORLD)
	await _frames(8)
	await _until(func() -> bool: return canvas.get(&"_shown") == canvas.call(&"_target"), 5000)
	var high: float = land.call()
	var close := page.find_child("MapCloseButton", true, false) as Button
	var column := page.find_child("SiteInspectorPanel", true, false) as Control
	u.check(high > 0.74 and not win.header_row.is_visible_in_tree() and not tabs.is_visible_in_tree() and close.is_visible_in_tree(), "CM21: the whole country is as high as the window lets it, and has its own Close", [high, win.window_rect()])
	host.set_process(false)
	win.give_page_all(false)
	await _frames(8)
	await _until(func() -> bool: return canvas.get(&"_shown") == canvas.call(&"_target"), 5000)
	u.check(float(land.call()) < 0.74, "CM21 planted: under the title and the tabs it is a small picture", land.call())
	host.set_process(true)
	await _frames(4)
	var wide := canvas.size.x
	page.fold_column(true)
	await _frames(6)
	u.check(not column.is_visible_in_tree() and canvas.size.x > wide * 1.2, "CM21: the column folds away and the chart has its breadth", [wide, canvas.size.x])
	var fold := page.find_child("FoldButton", true, false) as Button
	var room := fold.size.x - fold.get_theme_stylebox(&"normal").get_minimum_size().x
	u.check(fold.get_theme_font(&"font").get_string_size(fold.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fold.get_theme_font_size(&"font_size")).x <= room, "CM21: its button shows the whole of its words", [fold.text, room])
	page.select_site(int((page.get(&"_chart") as Dictionary)["places"][0]["id"]))
	await _frames(4)
	u.check(column.is_visible_in_tree(), "CM21: a place he chooses brings the column back")
	page.set_zoom_mode(MapScreen.ZOOM_LOCAL)
	await _frames(4)
	u.check(win.header_row.is_visible_in_tree() and tabs.is_visible_in_tree() and not close.visible, "CM21: near, title and tabs are there again")
	page.set_zoom_mode(MapScreen.ZOOM_WORLD)
	await _frames(4)
	close.pressed.emit()
	await _frames(3)
	u.check(not host.is_open(), "CM21: its Close closes the window")
	host.open_screen(&"journal")
	await _frames(4)
	u.check(win.header_row.is_visible_in_tree() and tabs.is_visible_in_tree(), "CM21: and another page has title and tabs")
	host.open_screen(&"map")
	page.set_zoom_mode(MapScreen.ZOOM_LOCAL)
	await _frames(4)


## What he asks of the map first: where he is, what he is to do and where, and who waits for him.
func _the_task(page: MapScreen, canvas: Control, mk: MapKnowledge) -> void:
	var here := Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z)
	mk.mark(0, {"id": "story:cm18", "kind": "story", "pos": Vector3(here.x + 3.0, 0.0, here.y), "words": "Marta of Aldwick asks for you (What You Left Behind)", "source": "stories", "state": "known", "tick": 3})
	page.call(&"_read_chart")
	page.call(&"_render_all")
	await _frames(4)
	var chart: Dictionary = page.get(&"_chart")
	var called: Array = (chart["places"] as Array).filter(func(p: Dictionary) -> bool: return bool(p.get("call", false)) and String(p["name"]).begins_with("Marta of Aldwick"))
	u.check(called.size() == 1 and not page.where_words().contains("asks for you"), "CM18: somebody who asks for him is not the place he stands by", [called, page.where_words()])
	var as_place := chart.duplicate(true)
	for p: Dictionary in as_place["places"]:
		p.erase("call")
	u.check(MapScreen.where_of(as_place).contains("asks for you"), "CM18 planted: taken for a place, he stands by a sentence", MapScreen.where_of(as_place))
	for mode: StringName in [MapScreen.ZOOM_LOCAL, MapScreen.ZOOM_WORLD]:
		page.set_zoom_mode(mode)
		await _until(func() -> bool: return canvas.get(&"_shown") == canvas.call(&"_target"), 5000)
		var rows: Array[Dictionary] = canvas.call(&"layout")
		var order: Array[Dictionary] = (canvas.get_script() as GDScript).call(&"drawn_order", rows)
		var mine: Array = rows.filter(func(r: Dictionary) -> bool: return String(r.get("word", "")).begins_with("Marta of Aldwick"))
		u.check(order[-1]["what"] == "hero" and order[-2]["what"] == "goal", "CM19: his arrow lies over all, the banner of his quest under it alone (%s)" % mode, order.slice(-3).map(func(r: Dictionary) -> String: return r["what"]))
		u.check(mine.size() == 1 and mine[0]["what"] == "call" and String(canvas.call(&"_word_of", mine[0])) == "Marta of Aldwick asks for you", "CM18: who waits has a sign of their own and a short name (%s)" % mode, mine)
	var box := page.find_child("InspectorBody", true, false) as Control
	var stands: Array = ["WhereYouStand", "TaskHead", "TaskName", "TaskWay", "TaskLine", "MarksHead", "ChosenRule"].map(func(n: String) -> int:
		var c := box.find_child(n, true, false) as Control
		return c.get_index() if c != null and c.visible else -1)
	var rising := range(1, stands.size()).all(func(i: int) -> bool: return stands[i] > stands[i - 1])
	var g: Dictionary = chart["goal"]
	var way := (box.find_child("TaskWay", true, false) as Label).text
	u.check(stands[0] >= 0 and rising, "CM20: the column has where he stands, his quest (name, way, what to do), his marks, then the chosen place", stands)
	u.check((box.find_child("TaskName", true, false) as Label).text == String(g["name"]) and (way.contains("pace") and way.ends_with(" of you.") or here.distance_to(g["at"]) < 12.0)
		and (box.find_child("TaskLine", true, false) as Label).text == ValleyFirstHour.of(v).goal(), "CM20: in the words of the screen", [g, way])
	u.check(MapScreen._way(Vector2.ZERO, Vector2(0, -10)) == "north" and MapScreen._way(Vector2.ZERO, Vector2(10, 10)) == "south-east", "CM20: north is up the sheet", [MapScreen._way(Vector2.ZERO, Vector2(0, -10))])
	mk.confirm(0, "story:cm18", "faded", "", 4)
	page.call(&"_read_chart")
	page.call(&"_render_all")


func _go() -> void:
	u = U.new("map_country")
	v = await _boot()
	u.check(v != null and v.world.region != null, "CM0: a journey stands in the open country")
	if v == null or v.world.region == null:
		quit(u.finish())
		return
	var w := v.world
	var mk := MapKnowledge.of(v.session)
	var host: PlayerScreensHost = v.hud_orchestrator.screens_host
	await _until(func() -> bool: return mk.revealed_cells(0) > 0, 30000)
	await _send(&"open_map")
	await _frames(10)
	var page := host.map_screen
	var canvas: Control = page.get(&"_map_canvas")
	var opened: Rect2 = canvas.call(&"view")          # as it opens, before anything below moves it
	var whole: RefCounted = Ground.of(w, "country")
	var home: RefCounted = Ground.of(w, "valley")
	await _until(func() -> bool: return bool(home.get(&"ready")), 120000)
	var early: RefCounted = Ground.new()                    # a broad sheet not drawn yet, however fast this PC is
	early.set(&"rect", whole.get(&"rect"))
	page.set_process(false)                          # it would read the real sheets anew
	page.set_zoom_mode(MapScreen.ZOOM_WORLD)
	canvas.set(&"finer", func(_view: Rect2) -> Array[RefCounted]: return [home] as Array[RefCounted] if not early.get(&"ready") else [] as Array[RefCounted])
	canvas.set(&"ground", early)
	canvas.call(&"ask_finer")
	await _frames(2)
	u.check(bool(canvas.call(&"waits")) and (canvas.get(&"_over") as Array).has(home) and (canvas.call(&"layout") as Array).size() > 2 and String((canvas.get(&"words") as Dictionary)["drawing"]).contains("drawn"),
		"CM10: opened early, home and the names are there and a line says the rest comes", [canvas.call(&"waits"), (canvas.get(&"_over") as Array).size(), canvas.get(&"words")])
	early.set(&"ready", true)
	early.emit_signal(&"drawn")
	await _frames(1)
	u.check(not bool(canvas.call(&"waits")) and not (canvas.get(&"_over") as Array).has(home), "CM10: and it fills by itself when the sheet is there")
	page.set_process(true)
	page.set_zoom_mode(MapScreen.ZOOM_LOCAL)
	page.call(&"_read_chart")
	await _until(func() -> bool: return bool(whole.get(&"ready")), 120000)
	await _until(func() -> bool: return canvas.get(&"_shown") == canvas.call(&"_target"), 5000)            # back from the wide view, and at rest

	# CM1
	var foot := v.player_actor.global_position
	var me := Vector2(foot.x, foot.z)
	var half := float(w.region.design.half)
	u.check(host.is_open() and opened.has_point(me) and opened.size.y < 300.0, "CM1: it opens on the ground about him", opened)
	u.check(canvas.call(&"sheet_rect") == Rect2(-half, -half, half * 2.0, half * 2.0), "CM1: the sheet is the whole plan, %d m across" % roundi(half * 2.0), canvas.call(&"sheet_rect"))
	var places: Array = canvas.get(&"places")
	var lost: Array = []
	for h: Dictionary in w.hamlet_places:
		if not places.any(func(p: Dictionary) -> bool: return String(p["kind"]) == "town" and (p["at"] as Vector2).distance_to(h["pos"]) < 2.0):
			lost.append(h.get("name", h["pos"]))
	u.check(lost.is_empty() and w.hamlet_places.size() > 0, "CM1: all %d villages lie on it where they stand" % w.hamlet_places.size(), lost)

	u.check(Ground.finer(w, whole.get(&"rect")).is_empty(), "CM10: once the whole is drawn, home does not lie on it", Ground.finer(w, whole.get(&"rect")).size())

	# CM11
	var chart: Dictionary = page.get(&"_chart")
	var hero_was: Dictionary = (chart["hero"] as Dictionary).duplicate()
	var town := {"id": (places.filter(func(p: Dictionary) -> bool: return String(p["kind"]) == "town" and (p["at"] as Vector2).distance_to(me) < 60.0)[0] as Dictionary)["id"], "is_current": true}
	var there := bool(page.call(&"_stands_in", town))
	chart["hero"]["at"] = me + Vector2(0, half * 0.6)
	u.check(there and not bool(page.call(&"_stands_in", town)), "CM11: 'you are here' only where he is", [there, town])
	chart["hero"] = hero_was

	# CM2
	var crowd: Array[Dictionary] = []
	crowd.assign(places.filter(func(p: Dictionary) -> bool: return String(p["kind"]) != "wild").map(func(p: Dictionary) -> Dictionary:
		var q := p.duplicate()
		q["known"] = true
		return q))
	var all: Dictionary = Book._all(Book.provider(v))            # and every wild place found
	for id: String in all:
		var q: Dictionary = (all[id] as Dictionary).duplicate()
		q.merge({"id": Book.id_of(id), "key": id, "kind": "wild", "state": "seen", "name": q["title"], "known": true, "rank": 3, "area": 0.0, "peril": false})
		crowd.append(q)
	var lands_all: Array[Dictionary] = []
	var by: Dictionary = w.region.design.get_meta(&"chart_land_names")
	for n: String in by:
		lands_all.append({"name": n, "road": by[n]["road"], "at": by[n]["spots"][0]})
	print("CM2: %d places and %d names of lands and roads" % [crowd.size(), lands_all.size()])
	var bad: Array = []
	var named := 0
	for scale: float in [1.0, 1.5]:
		for shape: Vector2 in SHAPES:
			for span: float in SPANS:
				for at: Vector2 in [me, Vector2(half * 0.7, -half * 0.6)]:
					var c: Control = (canvas.get_script() as GDScript).new()
					for k: String in ["ground", "hero", "goal", "pins", "name_font", "small_font", "words"]:
						c.set(k, canvas.get(k))
					c.set(&"places", crowd)
					c.set(&"lands", lands_all)
					c.set(&"text_scale", scale)
					c.size = shape
					c.set(&"_free_span", span)
					c.set(&"_free_at", at)
					var rows: Array = (c.call(&"layout") as Array) + (c.call(&"land_rows") as Array).map(func(l: Dictionary) -> Dictionary: return {"what": "land", "text": l["name"], "label": l["label"], "mark": Rect2()})
					named += rows.filter(func(r: Dictionary) -> bool: return (r["label"] as Rect2).has_area()).size()
					for b: String in _overlaps(rows, shape):
						bad.append("%s (%s, %.1f, %d m)" % [b, shape, scale, roundi(span)])
					c.free()
	u.check(bad.is_empty() and named > 100, "CM2: %d names on 60 sheets, none on another, none cut" % named, bad.slice(0, 6))
	var two: Array = [{"what": "town", "text": "A", "mark": Rect2(0, 0, 10, 10), "label": Rect2(20, 20, 50, 12)}, {"what": "town", "text": "B", "mark": Rect2(90, 0, 10, 10), "label": Rect2(40, 24, 50, 12)}]
	u.check(_overlaps(two, Vector2(200, 100)).size() == 1, "CM2 planted: two names on one spot are caught", _overlaps(two, Vector2(200, 100)))

	# CM16: he learns more and more of the country and goes about in it; the towns' names stay where they were
	var tame := crowd.filter(func(p: Dictionary) -> bool: return String(p["kind"]) != "wild")
	var wild := crowd.filter(func(p: Dictionary) -> bool: return String(p["kind"]) == "wild")
	var towns := tame.filter(func(p: Dictionary) -> bool: return String(p["kind"]) == "town")
	var moved := {true: [], false: []}
	var sheets := 0
	var far_names: Array = []
	var nameless: Array = []
	for scale: float in [1.0, 1.5]:
		for shape: Vector2 in [Vector2(450, 370), Vector2(740, 606), Vector2(990, 812)]:
			for keeps: bool in [true, false]:
				var stood := {}
				for step in 7:
					var c: Control = (canvas.get_script() as GDScript).new()
					for k: String in ["ground", "name_font", "small_font", "words"]:
						c.set(k, canvas.get(k))
					var known: Array[Dictionary] = []
					known.assign(tame + wild.filter(func(p: Dictionary) -> bool: return posmod(int(p["id"]) * 7, 6) < step))
					var stands: Vector2 = (towns[step % towns.size()] as Dictionary)["at"]
					c.set(&"places", known)
					c.set(&"to_come", Book.spots(v) if keeps else PackedVector2Array())
					c.set(&"hero", {"at": stands, "yaw": 0.0})
					c.set(&"goal", {"at": (towns[(step / 2) % towns.size()] as Dictionary)["at"], "title": "Down the Meadow Road"})
					c.set(&"text_scale", scale)
					c.size = shape
					sheets += int(keeps)
					for r: Dictionary in c.call(&"layout"):
						if r["what"] == "town":
							var off := (r["label"] as Rect2).get_center() - (r["at"] as Vector2)
							if not (r["label"] as Rect2).has_area():
								nameless.append([r["text"], shape, scale])
							elif not stood.has(r["id"]):
								stood[r["id"]] = off
							elif off.distance_to(stood[r["id"]]) > 2.0:
								moved[keeps].append([r["text"], shape, scale, step])
								stood[r["id"]] = off
						elif r["what"] == "goal" and keeps:
							var gap: Rect2 = (r["label"] as Rect2)
							var line: PackedVector2Array = c.call(&"lead_of", r)
							if not gap.has_area() or (not line.is_empty() and line[0].distance_to(line[1]) > 40.0 * scale):
								far_names.append([shape, scale, step, line])
					c.free()
	print("CM16: on %d sheets %d names of towns moved; without the places to come %d" % [sheets, moved[true].size(), moved[false].size()])
	var by_size := {}
	for m: Array in moved[true] + far_names.map(func(f: Array) -> Array: return ["quest", f[0], f[1], f[2]]):
		var key := "%s %d %.1f" % ["quest" if m[0] == "quest" else "town", int((m[1] as Vector2).x), m[2]]
		by_size[key] = int(by_size.get(key, 0)) + 1
	print("CM16, CM17 by size: %s" % by_size)
	# On the frames of the default interface scale they stay. On the smallest (the interface at its largest, five towns and all
	# places in 340 units of land) not every name finds room twice: there it is only fewer than without the places to come.
	var small := func(m: Array) -> bool: return (m[1] as Vector2).x < 700.0
	var strays: Array = moved[true].filter(func(m: Array) -> bool: return not small.call(m))
	u.check(nameless.is_empty(), "CM16: no town is without its name", nameless)
	u.check(strays.size() * 10 <= sheets * 2 / 3, "CM16: the towns' names stay where they were as he learns his map: %d of %d moved" % [strays.size(), sheets * 2 / 3 * towns.size()], strays)
	u.check(moved[true].filter(small).size() * 2 <= sheets * 2 / 3 and moved[false].size() > moved[true].size() * 2, "CM16: on the smallest frame %d moved; planted: names placed by what he knows alone go about %d times" % [moved[true].filter(small).size(), moved[false].size()], moved[true].filter(small))
	var adrift := far_names.filter(func(f: Array) -> bool: return (f[0] as Vector2).x >= 700.0)
	u.check(adrift.size() * 10 <= sheets * 2 / 3, "CM17: the quest's name stands by its banner: %d of %d far off (and %d of %d on the smallest frame)" % [adrift.size(), sheets * 2 / 3, far_names.size() - adrift.size(), sheets / 3], adrift)

	# CM15: the whole country fills its frame, the legend stands beside it; near too
	page.set_zoom_mode(MapScreen.ZOOM_WORLD)
	await _frames(6)
	var land: Vector2 = canvas.call(&"to_canvas", Vector2(half, half)) - canvas.call(&"to_canvas", Vector2(-half, -half))
	var legend := page.find_child("LegendBox", true, false) as Control
	var signs := page.find_child("SignsButton", true, false) as Button
	u.check(signs.is_visible_in_tree() and not legend.is_visible_in_tree(), "CM15: the signs' list is folded behind its button")
	var unlisted := canvas.size
	signs.pressed.emit()
	await _frames(6)
	land = canvas.call(&"to_canvas", Vector2(half, half)) - canvas.call(&"to_canvas", Vector2(-half, -half))
	u.check(legend.is_visible_in_tree() and unlisted.x >= canvas.size.x, "CM15: the button unfolds it, and folded the chart has its room", [unlisted, canvas.size])
	print("CM15: frame %s, land %s" % [canvas.size, land])
	u.check(land.x > canvas.size.x * 0.72 and land.y > canvas.size.y * 0.8 and legend.get_global_rect().position.x >= canvas.get_global_rect().end.x and not page.find_child("SiteInspectorPanel", true, false).get_global_rect().intersects(canvas.get_global_rect()),
		"CM15: the whole country fills its frame, its legend beside it", [canvas.size, land, legend.get_global_rect(), canvas.get_global_rect()])
	page.set_zoom_mode(MapScreen.ZOOM_LOCAL)
	await _frames(6)
	var near := canvas.size
	u.check(near.x > near.y * 1.2 and legend.get_global_rect().position.x >= canvas.get_global_rect().end.x, "CM15: near, the legend stands beside the chart as well", [near, legend.get_global_rect()])
	MapScreen.planted_legend_below = true
	page.call(&"_shape_page")
	await _frames(6)
	u.check(canvas.size.y < near.y - 20.0 and legend.get_global_rect().position.y >= canvas.get_global_rect().end.y, "CM15 planted: under the chart it takes the paper's height", [near, canvas.size])
	MapScreen.planted_legend_below = false
	signs.pressed.emit()
	page.call(&"_shape_page")
	await _frames(6)
	await _until(func() -> bool: return canvas.get(&"_shown") == canvas.call(&"_target"), 5000)

	await _close_over_town(v, canvas)

	# CM3
	var drawn := {}
	var spots := 0
	var n := {"most": 0, "together": 0}
	for i in 10:
		var at := Vector2.from_angle(i * TAU / 10.0) * half * 0.75
		canvas.set(&"_free_at", at)
		canvas.set(&"_free_span", 210.0)
		canvas.call(&"redraw")
		canvas.call(&"ask_finer")
		var fine := func() -> bool:
			var kept: Array = w.landscape.get_meta(Ground.LANDS, [])
			n["most"] = maxi(n["most"], kept.size())
			n["together"] = maxi(n["together"], kept.filter(func(g: RefCounted) -> bool: return not g.get(&"ready")).size())
			return (canvas.get(&"_over") as Array).any(func(g: RefCounted) -> bool: return (g.get(&"rect") as Rect2).size.x < 800.0 and (g.get(&"rect") as Rect2).has_point(at))
		if await _until(fine, 60000):
			var g: RefCounted = (canvas.get(&"_over") as Array).filter(func(o: RefCounted) -> bool: return (o.get(&"rect") as Rect2).size.x < 800.0)[-1]
			spots += 1
			drawn[g.get(&"kind")] = absf(float(g.call(&"height_at", at)) - float(w.region.design.sample_height(at.x, at.y)))
	u.check(spots == 10 and drawn.size() >= 8 and (drawn.values().max() as float) < 1.5, "CM3: ten far spots, each drawn in a finer hand with its own ground", drawn)
	u.check(n["together"] == 1 and n["most"] <= Ground.KEPT + 1, "CM3: one sheet at a time, and at most %d kept" % n["most"], n)
	u.check(Ground.finer_for(Rect2(-half, -half, half * 2.0, half * 2.0), whole.get(&"rect")).is_empty(), "CM3: the whole country asks for no finer sheet")

	# CM9
	var roofs: Array = whole.get(&"houses")
	var homes := 0
	var gone := []
	for rec: Dictionary in w.region.design.settlement_recs:
		for b: Dictionary in rec["buildings"]:
			homes += 1
			if not _has_roof(roofs, b["pos"]):
				gone.append([rec["name"], b["id"]])
	u.check(homes > 10 and gone.is_empty(), "CM9: %d houses of the other villages are drawn where they stand" % homes, gone.slice(0, 5))
	u.check(not _has_roof(roofs, Vector2(w.region.design.settlement_recs[0]["buildings"][0]["pos"]) + Vector2(1.5, 0)), "CM9 planted: a house a pace and a half off is missed")

	# CM4
	var rows: Array = canvas.call(&"layout")
	var hid := []
	var arrow := rows.filter(func(r: Dictionary) -> bool: return r["what"] == "hero_off")
	var mid: Vector2 = (canvas.call(&"view") as Rect2).get_center()
	u.check(arrow.size() == 1 and (arrow[0]["dir"] as Vector2).dot((me - mid).normalized()) > 0.99 and Rect2(Vector2.ZERO, canvas.size).has_point(arrow[0]["at"]), "CM4: an arrow at the edge says where he is", arrow)
	for a: int in 48:                                 # wherever he looks from, the arrow and the scale and the rose are apart
		canvas.set(&"_free_at", me + Vector2.from_angle(a * TAU / 48.0) * half * 0.6)
		canvas.set(&"_free_span", 260.0)
		canvas.call(&"redraw")
		canvas.set(&"_shown", canvas.call(&"_target"))
		canvas.set(&"_rows_ok", false)
		for r: Dictionary in canvas.call(&"layout"):
			if (r["what"] == "hero_off" or r["what"] == "goal" and bool(r.get("off", false))) and ((r["mark"] as Rect2).intersects(canvas.call(&"_scale_rect")) or (r["mark"] as Rect2).intersects(canvas.call(&"_rose_rect"))):
				hid.append(a)
	u.check(hid.is_empty(), "CM4: the arrow to him and the goal's pin lie on neither the scale nor the rose", hid)
	for pad: bool in [false, true]:
		canvas.call(&"bring", Vector2(half * 0.7, half * 0.7))
		await _frames(3)
		var away := not (canvas.call(&"_target") as Rect2).has_point(me)
		await _send(&"map_to_me", pad)
		u.check(away and (canvas.call(&"_target") as Rect2).has_point(me), "CM4: %s brings the chart back to him" % ("the controller" if pad else "its key"))
	var was := (canvas.call(&"_target") as Rect2).size.y
	await _send(&"map_farther")
	var off := (canvas.call(&"_target") as Rect2).size.y
	await _send(&"map_closer")
	u.check(off > was * 1.2 and absf((canvas.call(&"_target") as Rect2).size.y - was) < was * 0.02, "CM4: farther and closer again by their keys", [was, off])

	# CM12
	var bare := {"covered": [], "aside": 0, "seen": 0}
	var goal_at := Vector2((towns_at(canvas)[0] as Vector2))
	for scale: float in [1.0, 1.5]:
		for shape: Vector2 in SHAPES:
			for up: int in 24:                         # the town he is sent to goes up over the upper edge, step by step, and to the left and right of it
				var c: Control = (canvas.get_script() as GDScript).new()
				for k: String in ["ground", "hero", "places", "name_font", "small_font", "words"]:
					c.set(k, canvas.get(k))
				c.set(&"goal", {"at": goal_at + Vector2(0, -20), "title": "Down the Meadow Road"})
				c.set(&"text_scale", scale)
				c.size = shape
				c.set(&"_free_span", 700.0)
				c.set(&"_free_at", goal_at + Vector2((up % 3 - 1) * 160.0, 280.0 + up * 5.0))
				var laid: Array = c.call(&"layout")
				var flag: Dictionary = laid.filter(func(r: Dictionary) -> bool: return r["what"] == "goal")[0]
				var true_at: Vector2 = c.call(&"to_canvas", goal_at + Vector2(0, -20))
				if absf((flag["at"] as Vector2).y - true_at.y) > 1.0:
					bare["seen"] += 1
					bare["aside"] += int(absf((flag["at"] as Vector2).x - true_at.x) > 1.0)
					if _on_town(laid):
						bare["covered"].append([scale, shape, up])
				c.free()
	u.check((bare["covered"] as Array).is_empty() and bare["aside"] > 10, "CM12: the banner of his quest hangs beside the town's sign at the upper edge, not on it: %d views, %d stepped aside" % [bare["seen"], bare["aside"]], bare)
	var hung: Array[Dictionary] = [{"what": "goal", "mark": Rect2(0, 0, 30, 34)}, {"what": "town", "mark": Rect2(10, 20, 11, 11)}]
	u.check(_on_town(hung), "CM12 planted: a banner on the town's sign is caught")
	u.check((canvas.get_script() as GDScript).call(&"drawn_order", hung)[-1]["what"] == "goal", "CM12: it is drawn over every other sign")

	# CM13
	var home_id := int(town["id"])
	var scroll := page.find_child("InspectorScroll", true, false) as ScrollContainer
	var rests := func() -> bool:
		var rule := page.find_child("ChosenRule", true, false) as Control
		return scroll.scroll_vertical == 0 or absf(rule.position.y - scroll.scroll_vertical) < 2.0
	var still: Array = []
	(page.get(&"_chart") as Dictionary)["goal"] = {"at": goal_at, "title": "Down the Meadow Road"}
	for scale: float in [1.0, 1.5]:
		page.set(&"text_scale", scale)
		page.call(&"_render_all")
		await _frames(4)
		page.select_site(home_id)
		await _frames(6)
		still.append([bool(rests.call()), scroll.scroll_vertical])
		page.call(&"_render_all")                      # written anew under his eyes
		await _frames(6)
		still.append([bool(rests.call()), scroll.scroll_vertical])
	u.check(still.all(func(s: Array) -> bool: return s[0] and s[1] > 0), "CM13: the column stands at the beginning of the chosen place, at both text sizes and written anew", still)
	scroll.scroll_vertical -= 37
	u.check(not bool(rests.call()), "CM13 planted: a column in the middle of a section is caught", scroll.scroll_vertical)
	page.set(&"text_scale", 1.0)
	page.call(&"_render_all")
	await _frames(4)
	var said := " ".join(PackedStringArray(page.find_child("InspectorBody", true, false).find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)))
	var leads := String(((page.get(&"_chart") as Dictionary).get("goal", {}) as Dictionary).get("title", ""))      # (the chart may have been read anew meanwhile, with the quest he really has)
	u.check(leads != "" and said.contains("Your quest leads here: %s." % leads) and not said.to_lower().contains("settlement"), "CM13: the town is told in words, with the quest that leads there", said)
	var dumb: Array = preload("res://people/people_enums.gd").SITUATION_KINDS.filter(func(k: StringName) -> bool:
		var m := MapScreen.matters_of(String(k).replace("_", " ").capitalize())
		return m.size() != 1 or m[0].contains("screen.map") or not m[0].ends_with("."))
	# CM18, CM19, CM20
	await _the_task(page, canvas, mk)
	# CM22
	await _names_at_their_signs(page, canvas)
	# CM21
	await _unfolded(host, page, canvas)
	u.check(dumb.is_empty() and MapScreen.matters_of("Calm").is_empty() and MapScreen.matters_of("Famine, raid threat").size() == 2, "CM13: every matter the realm knows has its sentence", dumb)
	host.close()
	await _frames(3)
	host.open_screen(&"map")
	await _frames(4)
	u.check(scroll.scroll_vertical == 0, "CM13: opened anew, where he stands comes first", scroll.scroll_vertical)

	# CM5
	canvas.grab_focus()
	await _frames(2)
	await _send(&"ui_accept")
	var in_hand := bool(canvas.get(&"held"))
	var c0 := (canvas.call(&"_target") as Rect2).get_center()
	Input.action_press(&"menu_right")
	await _frames(20)
	Input.action_release(&"menu_right")
	await _frames(2)
	var c1 := (canvas.call(&"_target") as Rect2).get_center()
	u.check(in_hand and c1.x > c0.x + 1.0 and absf(c1.y - c0.y) < 0.5 and canvas.has_focus(), "CM5: in his hand the chart moves the way he presses, and the focus stays", [c0, c1])
	canvas.set(&"_free_at", me + Vector2(0, 400))
	canvas.call(&"redraw")
	await _until(func() -> bool: return canvas.get(&"_shown") == canvas.call(&"_target"), 5000)            # the sheet has come to rest
	await _send(&"ui_accept")
	var pin := Goal.pin(v, 0)
	u.check(not pin.is_empty() and Vector2(pin["pos"].x, pin["pos"].z).distance_to(me + Vector2(0, 400)) < 3.0, "CM5: accept on bare land sets his pin in the middle", pin)
	await _send(&"menu_back")
	u.check(not bool(canvas.get(&"held")) and host.is_open(), "CM5: back lets go of the chart, the page stays")

	# CM6
	var far := Vector2(-half * 0.8, half * 0.5)
	mk.reveal(0, Vector3(far.x, 0, far.y), 60.0)
	page.call(&"_read_chart")
	var fog: Image = ((page.get(&"_chart") as Dictionary)["fog"] as Texture2D).get_image()
	var seen := func(at: Vector2) -> bool:
		var c := MapKnowledge.cell_of(at.x, at.y)
		return fog.get_pixelv(c).r > 0.5
	u.check(bool(seen.call(far)) and not bool(seen.call(-far)) and bool(seen.call(me)), "CM6: what he saw far out is seen there and nowhere else", [seen.call(far), seen.call(-far), seen.call(me)])

	# CM8
	var hidden: Array = Source.lands(w, mk, 0).map(func(l: Dictionary) -> String: return String(l["name"]))
	var fresh := lands_all.filter(func(l: Dictionary) -> bool: return not hidden.has(l["name"]))
	if not fresh.is_empty():
		mk.reveal(0, Vector3(fresh[0]["at"].x, 0, fresh[0]["at"].y), 40.0)
	var now: Array = Source.lands(w, mk, 0).map(func(l: Dictionary) -> String: return String(l["name"]))
	u.check(not fresh.is_empty() and now.has(fresh[0]["name"]) and now.size() < lands_all.size(), "CM8: a land's name comes when he has seen some of it: %d of %d" % [now.size(), lands_all.size()], [hidden, now])
	var out_there := {"hero": {"at": Vector2(900, 900), "yaw": 0.0}, "places": [], "land": "Clover Downs"}
	u.check(MapScreen.where_of(out_there) == "Clover Downs", "CM8: with nothing near he is told the land he stands in", MapScreen.where_of(out_there))

	# CM7
	host.close()
	await _frames(3)
	var t := Time.get_ticks_usec()
	host.open_screen(&"map")
	var open_ms := (Time.get_ticks_usec() - t) / 1000.0
	t = Time.get_ticks_usec()
	page.call(&"_read_chart")
	var read_ms := (Time.get_ticks_usec() - t) / 1000.0
	mk.reveal(0, Vector3(far.x + 100, 0, far.y), 60.0)
	t = Time.get_ticks_usec()
	page.call(&"_read_chart")
	print("CM7: the page opens in %.1f ms, is read again in %.1f ms, with new ground seen in %.1f ms; the whole country was read in %.0f ms on a worker, a fine sheet in %s ms"
		% [open_ms, read_ms, (Time.get_ticks_usec() - t) / 1000.0, whole.get(&"build_ms"), (w.landscape.get_meta(Ground.LANDS, []) as Array).map(func(g: RefCounted) -> int: return roundi(g.get(&"build_ms")))])

	# CM14
	host.close()
	await _frames(3)
	var ear := Ear.new()
	OS.add_logger(ear)
	await _send(&"quick_save")
	await _frames(10)
	var left: Array[RefCounted] = []
	var half_drawn: Array[bool] = []
	for k: String in ["valley", "country", "land:768:600:600"]:      # each cut off in the middle by a load
		var g: RefCounted = Ground.new()
		g.call(&"_start", v.world, k)
		host.open_screen(&"map")
		await _frames(1)
		host.close()
		await _frames(1)
		half_drawn.append(not bool(g.get(&"ready")))
		var land_was := v.world.landscape
		await _send(&"quick_load")
		u.check(await _until(func() -> bool: return v.world.landscape != land_was and not bool(launcher.get(&"_veiled_busy")), 60000), "CM14: the quick load gives him another valley (%s)" % k)
		left.append(g)
	var stopped := await _until(func() -> bool: return left.all(func(g: RefCounted) -> bool: return g.get(&"_ls") == null), 20000)
	u.check(half_drawn == [true, true, true] and stopped and not left.any(func(g: RefCounted) -> bool: return g.get(&"ready")), "CM14: loaded while the map is drawn, the sheets of the valley he left stop, and none of them counts as drawn",
		[half_drawn, left.map(func(g: RefCounted) -> Array: return [g.get(&"kind"), g.get(&"ready"), g.get(&"_gone")])])
	var anew := Ground.of(v.world, "valley")
	host.open_screen(&"map")
	u.check(not left.has(anew) and await _until(func() -> bool: return bool(anew.get(&"ready")) and (page.get(&"_chart") as Dictionary)["ground"] != null, 120000) and (anew.get(&"houses") as Array).size() > 0, "CM14: the journey he went back to draws its own")
	await _frames(5)
	var before := _sheets_kept(v.world)
	var old: RefCounted = Ground.new()                 # headless draws no picture: one is hung up by hand
	var picture := SubViewport.new()
	picture.name = "ChartSheet_old"
	v.world.add_child(picture)
	old.set(&"_vp", picture)
	await _frames(2)
	var hung_up := _sheets_kept(v.world)
	old = null
	await _frames(2)
	u.check(hung_up == before + 1 and _sheets_kept(v.world) == before and before == 0, "CM14: a sheet nobody holds any more takes its picture out of the world", [before, hung_up, _sheets_kept(v.world)])
	u.check(ear.heard.is_empty(), "CM14: and nothing cried out on the way", ear.heard.slice(0, 4))
	ear.call(&"_log_error", "f", "chart_ground.gd", 1, "planted", "", false, Logger.ERROR_TYPE_SCRIPT, [] as Array[ScriptBacktrace])
	u.check(ear.heard.size() > 0, "CM14 planted: a script's error is heard")
	OS.remove_logger(ear)
	quit(u.finish())


## Hears the script errors, from the workers too.
class Ear extends Logger:
	var heard: Array[String] = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _traces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			heard.append("%s:%d %s %s" % [file, line, code, rationale])


static func towns_at(canvas: Control) -> Array:
	return (canvas.get(&"places") as Array).filter(func(p: Dictionary) -> bool: return String(p["kind"]) == "town").map(func(p: Dictionary) -> Vector2: return p["at"])


static func _on_town(rows: Array) -> bool:
	var flags := rows.filter(func(r: Dictionary) -> bool: return r["what"] == "goal")
	return rows.any(func(r: Dictionary) -> bool: return r["what"] == "town" and (r["mark"] as Rect2).intersects(flags[0]["mark"]))


## CM25, CM26: close over his town.
func _close_over_town(v: LivingValley, canvas: Control) -> void:
	var here := Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z)
	canvas.set(&"_free_at", here)
	canvas.set(&"_free_span", 120.0)
	canvas.call(&"redraw")
	canvas.call(&"ask_finer")
	await _until(func() -> bool: return (canvas.get(&"_over") as Array).any(func(g: RefCounted) -> bool: return bool(g.get(&"ready")) and (g.get(&"rect") as Rect2).size.x < 600.0 and (g.get(&"rect") as Rect2).has_point(here)), 60000)
	var on_land := {}
	var named: Array = []
	for planted: bool in [true, false]:
		canvas.get_script().set(&"planted_on_the_land", planted)
		canvas.call(&"redraw")
		await _frames(3)
		var close: Array = canvas.call(&"layout")
		var solid: Dictionary = canvas.call(&"_solid_land", Rect2(Vector2.ZERO, canvas.size))
		on_land[planted] = close.filter(func(r: Dictionary) -> bool: return (r["label"] as Rect2).has_area() and (solid["roofs"] as Array).any(func(q: Rect2) -> bool: return q.intersects((r["label"] as Rect2).grow(-2.0)))).map(func(r: Dictionary) -> String: return r["text"])
		named = close.filter(func(r: Dictionary) -> bool: return r["what"] == "house")
	var told := named.filter(func(r: Dictionary) -> bool: return (r["label"] as Rect2).has_area())
	print("CM25: on roofs %s; houses told %s of %d" % [on_land, told.map(func(r: Dictionary) -> String: return r["text"]), named.size()])
	u.check(not told.is_empty() and told.all(func(r: Dictionary) -> bool: return not String(r["text"]) in on_land[false]), "CM25: close over the town its houses of trade say what they are for, beside their roofs", [told.size(), _why_bare(canvas, named)])
	u.check((on_land[false] as Array).size() <= 1 and (on_land[true] as Array).size() > (on_land[false] as Array).size(), "CM25: no name lies on a house while there is free ground; planted: they do", on_land)
	var mute := (canvas.call(&"layout") as Array).filter(func(r: Dictionary) -> bool: return not (r["label"] as Rect2).has_area() and r["what"] in ["house", "call", "landmark", "mark"])
	if not mute.is_empty():
		canvas.call(&"_ask_at", (mute[0]["mark"] as Rect2).get_center())
		var asked: Dictionary = canvas.get(&"_asked")
		u.check(not asked.is_empty() and String(canvas.call(&"_word_of", asked)) != "", "CM26: a sign without a name says its word when it is pointed at", [mute[0]["what"], asked.get("what", "")])
		canvas.call(&"_ask_at", Vector2.INF)
		u.check((canvas.get(&"_asked") as Dictionary).is_empty(), "CM26: and no longer once the pointer is gone")


## Why the houses' words have no room: of the places at their walls, how many lie off the paper, on a sign, on a house, on a road.
func _why_bare(canvas: Control, named: Array) -> Array:
	var page := Rect2(Vector2.ZERO, canvas.size)
	var land: Dictionary = canvas.call(&"_solid_land", page)
	var taken: Array = []
	for r: Dictionary in canvas.call(&"layout"):
		taken.append_array([r["mark"], r["label"]])
	return named.slice(0, 12).map(func(w: Dictionary) -> Array:
		var n := {"off": 0, "taken": 0, "house": 0, "road": 0, "free": 0}
		var ts: Vector2 = (canvas.get(&"name_font") as Font).get_string_size(String(w["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(w.get("px", 14)))
		for at: Vector2 in canvas.call(&"_round", w["mark"], ts):
			var r := Rect2(at, ts).grow_individual(5.0, 0.0, 5.0, 0.0)
			var on_house: bool = (land["roofs"] as Array).any(func(q: Rect2) -> bool: return q.intersects(r))
			var cost: float = canvas.get_script().call(&"_on_land", r, land["roofs"], land["ways"])
			n["off" if not page.encloses(r) else ("taken" if taken.any(func(q: Rect2) -> bool: return q.has_area() and q != w["mark"] and q.intersects(r)) else ("house" if on_house else ("road" if cost > 0.0 else "free")))] += 1
		return [w["text"], (w["mark"] as Rect2).size.round(), ts.round(), n])


func _sheets_kept(w: ValleyWorld) -> int:
	return w.get_children().filter(func(c: Node) -> bool: return String(c.name).contains("ChartSheet")).size()


func _has_roof(roofs: Array, at: Vector2) -> bool:
	return roofs.any(func(r: Rect2) -> bool: return r.get_center().distance_to(at) < 0.6)


func _boot() -> LivingValley:
	var tmp := OS.get_user_data_dir().path_join("map_country")
	DirAccess.remove_absolute(tmp.path_join("quick.rlmsav"))
	for d: String in ["saves", "prefs"]:
		DirAccess.make_dir_recursive_absolute(tmp.path_join(d))
	launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = tmp.path_join("saves")
	launcher.prefs_dir = tmp.path_join("prefs")
	root.add_child(launcher)
	await _frames(3)
	var menu := launcher.menu_node
	menu.ensure_initialized()
	menu.set_world_seed(9)
	menu.select_experience("guided")
	menu.prepare_spawn_picker()
	menu.launch_new_world()
	await _until(func() -> bool: return launcher.active_world is LivingValley, 120000)
	var lv := launcher.active_world as LivingValley
	if lv == null:
		return null
	lv.quick_save_base = tmp.path_join("quick.rlmsav")
	await _until(func() -> bool: return not ValleyArrival.is_arriving(lv), 60000)
	ValleyOrientation.of(lv).choose("begin")
	await _frames(5)
	if ValleyOrientation.is_asking(lv):
		(ValleyOrientation.of(lv).get(&"_choice") as Object).emit_signal(&"chosen", "told")
	await _frames(10)
	return lv
