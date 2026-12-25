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
##   CM7  what the page costs to open and to read again (told, no limit made up)
##   godot --headless --path game --script res://tests/ui/test_map_country.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const Source := preload("res://ui/map/chart_source.gd")
const Ground := preload("res://ui/map/chart_ground.gd")
const Book := preload("res://ui/map/place_book.gd")
const Goal := preload("res://quests/quest_goal.gd")
const SHAPES: Array[Vector2] = [Vector2(842, 540), Vector2(1200, 560), Vector2(420, 640)]
const SPANS: Array[float] = [0.0, 1500.0, 700.0, 330.0, 210.0]      # 0: the whole

var u: Object
var v: LivingValley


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
			if a != b and ((b > a and la.intersects(rows[b]["label"])) or la.intersects((rows[b]["mark"] as Rect2).grow(-0.5))):
				out.append("%s on %s" % [rows[a]["text"], rows[b]["text"] if String(rows[b]["text"]) != "" else rows[b]["what"]])
	return out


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
	quit(u.finish())


func _has_roof(roofs: Array, at: Vector2) -> bool:
	return roofs.any(func(r: Rect2) -> bool: return r.get_center().distance_to(at) < 0.6)


func _boot() -> LivingValley:
	var tmp := OS.get_user_data_dir().path_join("map_country")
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
	await _until(func() -> bool: return launcher.active_world is LivingValley, 120000)
	var lv := launcher.active_world as LivingValley
	if lv == null:
		return null
	await _until(func() -> bool: return not ValleyArrival.is_arriving(lv), 60000)
	ValleyOrientation.of(lv).choose("begin")
	await _frames(5)
	if ValleyOrientation.is_asking(lv):
		(ValleyOrientation.of(lv).get(&"_choice") as Object).emit_signal(&"chosen", "told")
	await _frames(10)
	return lv
