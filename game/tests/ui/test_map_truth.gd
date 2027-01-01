extends SceneTree
## The map tells the truth (owner's playtest, 12-23: "the visible map looked bad"). A guided journey begun through the
## real launcher, the page opened by the map's own key; what the page draws is held against the ground itself.
##   MT11 survey, own marks and sky stand on this page and there is no second sheet to open: a look about him draws what
##        he sees and no more, a mark lies where he stands until he lifts it, the sky's line is the sky's own and speaks of
##        no sea; the marks outlast a save too (MT8)
##   MT1  the map's key opens this page and no other; it says first where he stands
##   MT2  water, land, roads and houses: sampled points of the sheet against the world
##   MT3  he, the goal and the Flagon stand on the chart at their true places; the goal in the compass's own shape
##   MT4  no name over another or over a mark, none cut, near and far, at both text sizes, in several window shapes
##   MT5  a place he has not found keeps its name to itself, and no quest mark stands where nobody has sent him
##   MT6  the legend names what is on the chart, and nothing else
##   MT7  a click chooses a place; one on open land sets his pin, one on the pin takes it away
##   MT8  the land and the pins outlast a save
##   MT10 the wheel comes closer about the cursor, a drag moves the sheet, the buttons lead back
##   MT9  opening the drawn page costs no more than the slowest of the other pages
## The planted fault (`-- --planted`) moves the sheet twelve metres: MT2 must fail.
##   godot --headless --path game --script res://tests/ui/test_map_truth.gd [-- --planted]   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const Source := preload("res://ui/map/chart_source.gd")
const Goal := preload("res://quests/quest_goal.gd")
const SHAPES: Array[Vector2] = [Vector2(842, 540), Vector2(560, 380), Vector2(1200, 560), Vector2(420, 640)]

var u: Object
var v: LivingValley
var planted := false


func _initialize() -> void:
	planted = OS.get_cmdline_user_args().has("--planted")
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _press(action: StringName) -> void:
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventKey:
			for down: bool in [true, false]:
				var k := (ev as InputEventKey).duplicate() as InputEventKey
				k.pressed = down
				root.push_input(k)
				await _frames(2)
			return


func _click(canvas: Control, at: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = at
	for down: bool in [true, false]:
		e.pressed = down
		canvas.call(&"_gui_input", e.duplicate())
	await _frames(3)


func _row(canvas: Control, what: String) -> Dictionary:
	for w: Dictionary in canvas.call(&"layout"):
		if String(w["what"]) == what:
			return w
	return {}


## Lines from a sign to its name that run through another name or sign, or that are long for a small place.
func _crossings(c: Control, rows: Array, shape: Vector2) -> Array:
	var out: Array = []
	for a in rows.size():
		var lead: PackedVector2Array = c.call(&"lead_of", rows[a])
		if lead.is_empty():
			continue
		for b in rows.size():
			if a != b and (rows[b]["label"] as Rect2).has_area() and bool(c.call(&"struck", rows[b]["label"], lead)):
				out.append("%s through %s %s" % [rows[a]["text"], rows[b]["text"], shape])
			if a != b and bool(c.call(&"struck", (rows[b]["mark"] as Rect2).grow(-2.0), lead)):
				out.append("%s over the sign of %s %s" % [rows[a]["text"], rows[b]["text"], shape])
		if int(rows[a]["rank"]) > 1 and lead[0].distance_to(lead[1]) > 60.0:
			out.append("%s %d off its sign %s" % [rows[a]["text"], lead[0].distance_to(lead[1]), shape])
	return out


## The sheet has done gliding.
func _at_rest(canvas: Control) -> void:
	var until := Time.get_ticks_msec() + 20000
	await _frames(2)
	while canvas.is_processing() and Time.get_ticks_msec() < until:
		await process_frame


func _go() -> void:
	u = U.new("map_truth")
	var tmp := OS.get_user_data_dir().path_join("map_truth")
	for d: String in ["saves", "prefs"]:
		DirAccess.make_dir_recursive_absolute(tmp.path_join(d))
	var launcher := (load("res://scenes/launcher.tscn") as PackedScene).instantiate() as RealmLauncher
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
	await _frames(20)
	v = launcher.active_world as LivingValley
	u.check(v != null, "MT0: a guided journey stands in the valley")
	if v == null:
		quit(u.finish())
		return
	var until := Time.get_ticks_msec() + 30000
	while ValleyArrival.is_arriving(v) and Time.get_ticks_msec() < until:
		await process_frame
	ValleyOrientation.of(v).choose("begin")
	await _frames(5)
	if ValleyOrientation.is_asking(v):
		(ValleyOrientation.of(v).get(&"_choice") as Object).emit_signal(&"chosen", "told")
	await _frames(10)
	var w := v.world
	var ground: RefCounted = Source.Ground.of(w)
	until = Time.get_ticks_msec() + 60000
	while int(ground.get(&"_task")) >= 0 and Time.get_ticks_msec() < until:
		await process_frame
	await _frames(3)
	var host: PlayerScreensHost = v.hud_orchestrator.screens_host

	# He has looked about him once before he opens it (the look comes with the world's clock, not with the frame).
	until = Time.get_ticks_msec() + 30000
	while MapKnowledge.of(v.session).revealed_cells(0) == 0 and Time.get_ticks_msec() < until:
		await process_frame

	# MT1
	await _press(&"open_map")
	await _frames(10)
	var page := host.map_screen
	u.check(host.is_open() and page.is_visible_in_tree() and not v.hud_orchestrator.is_atlas_open(), "MT1: the map's key opens the drawn map")
	var here := page.where_words()
	var label := page.find_child("WhereYouStand", true, false) as Label
	u.check(here.contains(v.session.settlement_name()) and label != null and label.text == here, "MT1: it says first where he stands", here)
	var canvas: Control = page.get(&"_map_canvas")

	# MT2: against the voxel ground's own river, the roads' own lines and the houses' own sites
	var shift := Vector2(12.0, 0.0) if planted else Vector2.ZERO
	var wrong: Array = []
	var wet := 0
	var asked := 0
	for i in 40:
		for j in 40:
			var p := Vector2(-240.0 + i * 12.3, -240.0 + j * 12.3)
			var edge := w.landscape.voxel_field.river_edge_at(p.x, p.y)
			if absf(edge) < 3.0:
				continue
			asked += 1
			wet += int(edge < 0.0)
			if (float(ground.call(&"water_at", p + shift)) < 0.0) != (edge < 0.0):
				wrong.append(p)
	u.check(wrong.is_empty() and wet >= 15 and asked >= 1000, "MT2: %d points, %d of them wet: water is water and land is land" % [asked, wet], wrong.slice(0, 5))
	wrong.clear()
	var ways := 0
	for id: String in w.landscape.road_splines:
		for q: Vector2 in (w.landscape.road_splines[id] as PackedVector2Array):
			ways += 1
			var near := INF
			for r: Dictionary in ground.get(&"roads"):
				var pts: PackedVector2Array = r["pts"]
				for k in pts.size() - 1:
					near = minf(near, Geometry2D.get_closest_point_to_segment(q, pts[k] + shift, pts[k + 1] + shift).distance_to(q))
			if near > 2.0:
				wrong.append([id, q, near])
	u.check(wrong.is_empty() and ways > 20, "MT2: %d points of the roads lie on the drawn roads" % ways, wrong.slice(0, 5))
	wrong.clear()
	var homes := 0
	for s: Dictionary in w.landscape.site_plan.sites:
		if String(s["kind"]) == "structure" and String(s["type"]) == "cottage":
			homes += 1
			if not (ground.get(&"houses") as Array).any(func(r: Rect2) -> bool: return Rect2(r.position + shift, r.size).get_center().distance_to(s["pos"]) < 1.0):
				wrong.append(s["pos"])
	u.check(wrong.is_empty() and homes > 3, "MT2: %d cottages are drawn where they stand" % homes, wrong.slice(0, 5))

	# MT3
	await _frames(40)
	var hero := _row(canvas, "hero")
	var hp := v.player_actor.global_position
	u.check(not hero.is_empty() and (canvas.call(&"to_world", hero["at"]) as Vector2).distance_to(Vector2(hp.x, hp.z)) < 1.0, "MT3: he stands on the chart where he stands")
	var g := Goal.goal(v, 0)
	var gr := _row(canvas, "goal")
	u.check(not gr.is_empty() and not bool(gr.get("off", false)) and (canvas.call(&"to_world", gr["at"]) as Vector2).distance_to(Vector2(g["pos"].x, g["pos"].z)) < 1.0, "MT3: so does the goal", [gr.get("text", ""), g])
	var flagon := {}
	for r: Dictionary in canvas.call(&"layout"):
		if String(r["text"]) == Source.words("place.tavern_door"):
			flagon = r
	u.check(not flagon.is_empty() and (flagon["label"] as Rect2).has_area(), "MT3: the Flagon stands on the chart by its name as it opens", [flagon, hp, (canvas.get(&"places") as Array).filter(func(r: Dictionary) -> bool: return String(r["name"]) == Source.words("place.tavern_door")), MapKnowledge.of(v.session).revealed_cells(0), canvas.call(&"view")])
	if flagon.is_empty():
		quit(u.finish())
		return

	# MT3 with somebody asking for him in the Flagon and his quest there too (QA: its name stood on a house over the road)
	var inn: Dictionary = (canvas.get(&"places") as Array).filter(func(r: Dictionary) -> bool: return String(r["name"]) == Source.words("place.tavern_door"))[0]
	var on_roofs := {}
	for planted: bool in [true, false]:
		(canvas.get_script() as GDScript).set(&"planted_on_a_house", planted)
		on_roofs[planted] = []
		for shape: Vector2 in SHAPES:
			for scale: float in [1.0, 1.5]:
				var c: Control = (canvas.get_script() as GDScript).new()
				for k: String in ["ground", "places", "hero", "name_font", "small_font", "words"]:
					c.set(k, canvas.get(k))
				c.set(&"near", true)
				c.set(&"text_scale", scale)
				c.set(&"goal", {"at": inn["at"], "title": "Down the Meadow Road"})
				c.set(&"pins", [{"at": inn["at"], "label": "Delia of Osiagard asks for you", "id": "story:x", "kind": "mark"}] as Array[Dictionary])
				c.size = shape
				var rows: Array = c.call(&"layout")
				var roofs: Array = c.call(&"_roofs", rows)
				for r: Dictionary in rows:
					if String(r["text"]) == Source.words("place.tavern_door") and (r["label"] as Rect2).has_area() and roofs.any(func(q: Rect2) -> bool: return q.intersects(r["label"])):
						(on_roofs[planted] as Array).append([shape, scale, r["label"]])
				c.free()
	u.check((on_roofs[false] as Array).is_empty(), "MT3: its name never stands on another house, whoever asks for him there", on_roofs[false])
	print("  INFO before: on another house in ", on_roofs[true])

	# MT4, MT6 in several shapes
	var bad: Array = []
	var named := 0
	var struck: Array = []
	var leads := 0
	for near: bool in [true, false]:
		for scale: float in [1.0, 1.5]:
			for shape: Vector2 in SHAPES:
				var c: Control = (canvas.get_script() as GDScript).new()
				for k: String in ["ground", "places", "hero", "goal", "pins", "name_font", "small_font", "words"]:
					c.set(k, canvas.get(k))
				c.set(&"near", near)
				c.set(&"text_scale", scale)
				c.size = shape
				var rows: Array = c.call(&"layout")
				var paper := Rect2(Vector2.ZERO, shape)
				struck.append_array(_crossings(c, rows, shape))
				leads += rows.filter(func(r: Dictionary) -> bool: return not (c.call(&"lead_of", r) as PackedVector2Array).is_empty()).size()
				for a in rows.size():
					var la: Rect2 = rows[a]["label"]
					if not la.has_area():
						continue
					named += 1
					if not paper.encloses(la):
						bad.append("cut: %s %s" % [rows[a]["text"], shape])
					for b in rows.size():
						if a != b and (la.intersects(rows[b]["label"]) or la.intersects(rows[b]["mark"])):
							bad.append("%s over %s %s" % [rows[a]["text"], rows[b]["text"], shape])
				if not rows.any(func(r: Dictionary) -> bool: return String(r["what"]) == "town" and (r["label"] as Rect2).has_area()):
					bad.append("no town named: near %s, text %.1f, %s" % [near, scale, shape])
				c.free()
	u.check(bad.is_empty() and named > 40, "MT4: %d names in 16 sheets, none over another, none cut, the town always named" % named, bad.slice(0, 6))
	u.check(struck.is_empty() and leads > 0, "MT4: none of the %d lines from a sign to its name runs through another name or sign, and none of a small place is long" % leads, struck.slice(0, 6))
	u.check(bool(canvas.call(&"struck", Rect2(10, 10, 40, 10), PackedVector2Array([Vector2(30, 0), Vector2(32, 40)]))) and not bool(canvas.call(&"struck", Rect2(10, 10, 40, 10), PackedVector2Array([Vector2(60, 0), Vector2(62, 40)]))),
		"MT4 planted: a line through a name is seen, one beside it is not")

	# MT5
	var mk := MapKnowledge.of(v.session)
	var told: Array = []
	for p: Dictionary in canvas.get(&"places"):
		if String(p["kind"]) == "landmark" and not mk.is_revealed(0, p["at"].x, p["at"].y) and bool(p["known"]):
			told.append(p["name"])
	var quests := (canvas.call(&"layout") as Array).filter(func(r: Dictionary) -> bool: return String(r["what"]) == "goal" or (String(r["what"]) == "pin"))
	u.check(told.is_empty() and quests.size() == 1, "MT5: no name of a place he has not found, no pin nobody set", [told, quests.map(func(r: Dictionary) -> String: return r["text"])])

	# MT6
	var kinds: Array = canvas.call(&"shown_kinds")
	page.call(&"_sync_legend")
	u.check((page.get(&"_legend_box") as Node).get_children().filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size() == kinds.size(), "MT6: the legend has a row for each kind of sign shown", kinds)

	# MT7
	await _click(canvas, flagon["at"])
	u.check(String(page.get_selected_site().get("name", "")) == String(flagon["text"]), "MT7: a click chooses the Flagon")
	var land: Vector2 = (hero["at"] as Vector2) + Vector2(-60, 110)
	var at: Vector2 = canvas.call(&"to_world", land)
	await _click(canvas, land)
	var pin := Goal.pin(v, 0)
	u.check(not pin.is_empty() and Vector2(pin["pos"].x, pin["pos"].z).distance_to(at) < 1.0, "MT7: a click on the land sets his pin", pin)

	# MT10
	await _at_rest(canvas)
	var span0: float = (canvas.call(&"view") as Rect2).size.y
	var under: Vector2 = canvas.call(&"to_world", Vector2(200, 150))
	canvas.call(&"zoom_at", Vector2(200, 150), 0.6)
	await _at_rest(canvas)
	var v1: Rect2 = canvas.call(&"view")
	var still := (canvas.call(&"to_world", Vector2(200, 150)) as Vector2).distance_to(under)
	canvas.call(&"move_by", Vector2(80, 0))
	var v2: Rect2 = canvas.call(&"view")
	u.check(absf(v1.size.y - span0 * 0.6) < 2.0 and still < 2.0 and v2.position.x < v1.position.x - 5.0, "MT10: closer about the place under the cursor, and along with a drag", [span0, v1, v2, still])
	page.set_zoom_mode(MapScreen.ZOOM_WORLD)
	page.set_zoom_mode(MapScreen.ZOOM_LOCAL)
	for _k in 90:
		await process_frame

	# MT8: written with the quick save's key, taken away, and back with the quick load's
	host.close()
	await _frames(5)
	await _press(&"quick_save")
	await _frames(30)
	var saved_pin := Goal.pin(v, 0)
	var seen := int(mk.slot(0)["revealed"])
	Source.clear_pin(v, 0)
	mk.reveal(0, Vector3(150, 0, 150), 60.0)
	var changed := Goal.pin(v, 0).is_empty() and int(mk.slot(0)["revealed"]) > seen
	await _press(&"quick_load")
	await _frames(60)
	mk = MapKnowledge.of(v.session)
	var back := Goal.pin(v, 0)
	u.check(changed and not back.is_empty() and (back["pos"] as Vector3).distance_to(saved_pin["pos"]) < 1.0 and int(mk.slot(0)["revealed"]) == seen, "MT8: the quick save brings back his pin and the land he had seen", [saved_pin, back, seen, mk.slot(0)["revealed"]])
	await _press(&"open_map")
	await _frames(40)
	page = host.map_screen
	canvas = page.get(&"_map_canvas")
	await _click(canvas, canvas.call(&"to_canvas", at))
	u.check(Goal.pin(v, 0).is_empty(), "MT7: a click on the pin takes it away")

	# MT9
	host.close()
	var cost := {}
	for sid: StringName in [&"journal", &"inventory", &"map", &"market", &"crafting"]:
		for _k in 3:                       # the first opening builds the page
			host.close()
			await _frames(3)
			var t := Time.get_ticks_usec()
			host.open_screen(sid)
			cost[sid] = minf(float(cost.get(sid, INF)), (Time.get_ticks_usec() - t) / 1000.0)
	host.close()
	var map_ms: float = cost[&"map"]
	cost.erase(&"map")
	u.check(map_ms <= (cost.values().max() as float), "MT9: the drawn page opens as quickly as the others: %.1f ms" % map_ms, cost)
	print("      the ground: read in %.0f ms on a worker, handed over in %.1f ms" % [ground.get(&"build_ms"), ground.get(&"hand_ms")])

	# MT11
	host.open_screen(&"map")
	await _frames(3)
	var mp := host.map_screen
	var button := func(n: String) -> Button: return mp.find_child(n, true, false) as Button
	var atlas := MapKnowledge.of(v.session)
	var foot := v.player_actor.global_position
	var sight := Source.sight(v, atlas, 0, Vector2(foot.x, foot.z))
	var far := float(sight["m"])
	var spot := func(r: float) -> Vector3: return foot + Vector3(cos(0.7), 0.0, sin(0.7)) * r
	var before := atlas.revealed_cells(0)
	u.check(button.call("AtlasButton") == null and not v.hud_orchestrator.is_atlas_open(), "MT11: no button leads to a second sheet")
	var column := mp.find_child("SiteInspectorPanel", true, false) as Control
	var wide_at := func() -> Array:                        # of the column, at both text sizes
		var out: Array = []
		for scale: float in [1.0, 1.5]:
			mp.set(&"text_scale", scale)
			mp.call(&"_render_all")
			await _frames(4)
			out.append(roundi(column.size.x))
		mp.set(&"text_scale", 1.0)
		mp.call(&"_render_all")
		await _frames(4)
		return out
	var width: Array = await wide_at.call()
	u.check(int(sight["fresh"]) > 0 and not (button.call("SurveyButton") as Button).disabled, "MT11: there is something new to see from here", sight)
	(button.call("SurveyButton") as Button).pressed.emit()
	await _frames(4)
	u.check(atlas.revealed_cells(0) - before == int(sight["fresh"]) and atlas.is_revealed(0, (spot.call(far - 24.0) as Vector3).x, (spot.call(far - 24.0) as Vector3).z),
		"MT11: a look about him draws what he sees from here (%d m)" % roundi(far), [before, atlas.revealed_cells(0)])
	u.check((button.call("SurveyButton") as Button).disabled, "MT11: and then there is nothing new to see")
	var pct := Source.seen_pct(atlas, 0, (mp.get(&"_chart") as Dictionary)["ground"].get(&"rect"))
	u.check((mp.find_child("SeenWords", true, false) as Label).text.contains("%d%%" % pct if pct > 1 else Source.words("seen_little" if (mp.get(&"_chart") as Dictionary).has("finer") else "seen_little_valley")) and pct > 0, "MT11: the share he has seen is said", pct)
	for kind: String in ["danger", "shelter", "danger"]:
		(button.call("Mark_" + kind) as Button).pressed.emit()
		await _frames(3)
	var width_marked: Array = await wide_at.call()
	u.check(width_marked == width, "MT11: the column keeps its width when he has looked about and marked, so the map does not jump", [width, width_marked])
	var chosen := {}
	for p: Dictionary in (mp.get(&"_chart") as Dictionary)["places"]:
		if bool(p["known"]) and not chosen.has(p["kind"]):
			mp.select_site(int(p["id"]))
			chosen[p["kind"]] = await wide_at.call()
	u.check(chosen.size() > 1 and chosen.values().all(func(w: Array) -> bool: return w == width), "MT11: nor does it change with the place he chooses", [width, chosen])
	var laid: Array = atlas.slot(0)["notes"]
	u.check(laid.size() == 2 and laid.all(func(n: Dictionary) -> bool: return Vector2(float(n["pos"][0]) - foot.x, float(n["pos"][1]) - foot.z).length() < 1.5),
		"MT11: two kinds of mark where he stands, the same one laid once", laid)
	var on_chart: Array = (mp.get(&"_map_canvas") as Control).call(&"layout").filter(func(w: Dictionary) -> bool: return w["what"] == "mark")
	u.check(on_chart.size() == 2 and mp.find_child("LegendBox", true, false).get_child_count() > 0, "MT11: both on the chart", on_chart)
	var hero_row: Dictionary = (mp.get(&"_map_canvas") as Control).call(&"layout").filter(func(w: Dictionary) -> bool: return w["what"] == "hero")[0]
	u.check(on_chart.all(func(w: Dictionary) -> bool: return not (w["mark"] as Rect2).grow(-0.5).intersects(hero_row["mark"])) and not (on_chart[0]["mark"] as Rect2).grow(-0.5).intersects(on_chart[1]["mark"]),
		"MT11: neither covers his arrow, nor the other", [hero_row["mark"], on_chart.map(func(w: Dictionary) -> Rect2: return w["mark"])])
	var filled: Array[int] = []
	while atlas.slot(0)["notes"].size() < MapKnowledge.NOTES_MAX:
		filled.append(atlas.note(0, Vector3(-60.0 - filled.size(), 0, 60), "", 0, "cache"))
	mp.call(&"_read_chart")
	await _frames(3)
	u.check((button.call("Mark_danger") as Button).disabled and mp.find_child("MarksFull", true, false) != null and atlas.note(0, foot, "", 0, "errand") == 0,
		"MT11: with the chart full of his marks he is told so, and none of them gives way", atlas.slot(0)["notes"].size())
	for id: int in filled:
		atlas.unpin(0, id)
	mp.call(&"_read_chart")
	await _frames(3)
	u.check(not (button.call("Mark_danger") as Button).disabled and mp.find_child("MarksFull", true, false) == null, "MT11 planted: with room again nothing is said")
	# The crowd as he sees it when all about him is found and his mark is laid.
	var chart: Control = mp.get(&"_map_canvas")
	var crowd: Array = []
	for scale: float in [1.0, 1.5]:
		for shape: Vector2 in SHAPES:
			var c: Control = (chart.get_script() as GDScript).new()
			for k: String in ["ground", "places", "hero", "goal", "pins", "name_font", "small_font", "words"]:
				c.set(k, chart.get(k))
			c.set(&"near", true)
			c.set(&"text_scale", scale)
			c.size = shape
			crowd.append_array(_crossings(c, c.call(&"layout"), shape))
			c.free()
	u.check(crowd.is_empty(), "MT11: with all about him found, no line crosses a name or a sign, and none of a small place is long", crowd.slice(0, 6))
	for scale: float in [1.0, 1.5]:
		mp.set(&"text_scale", scale)
		mp.call(&"_render_all")
		await _frames(4)
		var kinds_row := mp.find_child("MarkKinds", true, false) as Control
		var signs: Array = Source.MARK_KINDS.map(func(k: String) -> Rect2: return (button.call("Mark_" + k) as Control).get_global_rect())
		u.check(signs.all(func(r: Rect2) -> bool: return is_equal_approx(r.position.y, signs[0].position.y) and (kinds_row.get_parent() as Control).get_global_rect().grow(1.0).encloses(r)),
			"MT11: the five signs stand in one row at text %.1f" % scale, signs)
	mp.set(&"text_scale", 1.0)
	mp.call(&"_render_all")
	await _frames(3)
	(button.call("Mark_cache") as Button).grab_focus()
	await _frames(2)
	u.check((mp.find_child("MarksHead", true, false) as Label).text.ends_with("cache"), "MT11: the sign in focus is named", (mp.find_child("MarksHead", true, false) as Label).text)
	for n: Dictionary in laid.duplicate():
		if n["kind"] == "danger":
			(button.call("Unmark_%d" % int(n["id"])) as Button).pressed.emit()
	await _frames(3)
	u.check((atlas.slot(0)["notes"] as Array).size() == 1 and String(atlas.slot(0)["notes"][0]["kind"]) == "shelter", "MT11: one lifted, the other stays", atlas.slot(0)["notes"])
	var sky := (mp.find_child("SkyLine", true, false) as Label).text
	var eph := v.hud_orchestrator.astronomy_sim.get_current_ephemeris()
	u.check(sky.to_lower().begins_with(String(eph["lunar_phase"]).replace("_", " ")) and not sky.contains("tide") and not sky.contains("screen."), "MT11: the sky in one line, and nothing of a sea in a valley that has none", sky)
	var texts := []
	for l: Label in mp.find_children("*", "Label", true, false):
		texts.append(l.text)
	u.check(not texts.any(func(t: String) -> bool: return t.contains("screen.map")), "MT11: every word of the page is written", texts)
	host.close()
	await _frames(3)

	# MT8: and so does Continue, from the title
	Source.set_pin(v, 0, Vector2(40, 60), "")
	await _press(&"quick_save")
	await _frames(30)
	launcher.call(&"return_to_menu")
	await create_timer(1.5).timeout
	var plaque := (launcher.menu_node as Node).find_child("ContinueButton", true, false) as Button
	plaque.pressed.emit()
	until = Time.get_ticks_msec() + 90000
	while launcher.active_world as LivingValley == null and Time.get_ticks_msec() < until:
		await process_frame
	await create_timer(2.0).timeout
	v = launcher.active_world as LivingValley
	back = Goal.pin(v, 0) if v != null else {}
	u.check(not back.is_empty() and Vector2(back["pos"].x, back["pos"].z).distance_to(Vector2(40, 60)) < 1.0 and MapKnowledge.of(v.session).is_revealed(0, hp.x, hp.z), "MT8: Continue brings back his pin and the seen land", back)
	host = v.hud_orchestrator.screens_host
	await _press(&"open_map")
	await _frames(40)
	u.check(host.map_screen.is_visible_in_tree() and not _row(host.map_screen.get(&"_map_canvas"), "pin").is_empty(), "MT8: and the map shows it")
	u.check(not _row(host.map_screen.get(&"_map_canvas"), "mark").is_empty() and String(MapKnowledge.of(v.session).slot(0)["notes"][0].get("kind", "")) == "shelter", "MT8: his mark is there too, of its own kind", MapKnowledge.of(v.session).slot(0)["notes"])
	launcher.queue_free()
	await _frames(5)
	quit(u.finish())
