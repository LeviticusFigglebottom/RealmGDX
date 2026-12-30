extends SceneTree
## Cloud WE, ledger A115: the camp that moves with the season (CampRounds, docs/cloud/we/camp.md). Pure: a made-up steppe of hills and a
## river, no world.
##   CR1  a camp has two or three grounds: apart, clear of all other places, dry, off the road, even; the winter's lower than the summer's
##   CR2  the same seed and land give the same; every season has exactly one ground
##   CR3  in each season the camp stands on that one, under its own id, and the others are what it left, which name it
##   CR4  the tracks, its people and a traveller name the way and the distance, and it is true
##   CR5  worldgen's own grounds are taken as they are
##   CR7  the ground it has left: drawn, nothing hanging, the acts of its card at their things
##   CR8  the ground a camp comes back to is held for it all the year (nobody builds where its tents will stand); planted: held for the
##        cold hearths alone, part of the tents' ground lies open
##   CR6  planted: a camp that stays the year round, a way told wrong: caught
## godot --headless --path game --script res://tests/we/test_we_camp.gd

var checks := 0
var fails := 0


class Steppe extends WildCountry.CountryTerrain:
	func height(x: float, z: float) -> float:
		return 30.0 + 9.0 * sin(x / 170.0) * cos(z / 210.0) + 4.0 * sin(z / 90.0 + 1.0)
	func road_edge(x: float, z: float) -> float:
		return absf(z - 40.0) - 2.0
	func river_edge(x: float, _z: float) -> float:
		return absf(x + 500.0) - 6.0
	func building_clear(_x: float, _z: float) -> bool:
		return true
	func biome(_x: float, _z: float) -> String:
		return "steppe"


func _ok(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(420)])


func _initialize() -> void:
	_run.call_deferred()


func _rows() -> Array:
	return [WildCountry._row("nomad_camp", Vector3(300, 0, 420), "page"), WildCountry._row("kurgan", Vector3(620, 0, 400), "page"), WildCountry._row("tor", Vector3(40, 0, 700), "page")]


func _moves(rows: Array) -> bool:
	var at := {}
	for se in CampRounds.SEASONS:
		for r: Dictionary in CampRounds.as_of(rows, se):
			if String(r["poi"]) == CampRounds.KIND:
				at[r["pos"]] = true
	return at.size() >= 2


## Of the points a metre apart under every camp's tents on each of its grounds: [how many, how many of them the stand holds in every
## season, how many it would by the body alone that stands there that season].
func _held(t: Steppe, wc: WildCountry) -> void:
	var n := Vector3i.ZERO
	for s in 6:
		var list := _rows()
		CampRounds.plan(s + 1, t, wc, list)
		for se in CampRounds.SEASONS:
			var stand := PoiBodyStand.new()
			stand.setup(null, t, s, false)
			stand.set_rows(CampRounds.as_of(list, se))
			for r: Dictionary in stand.rows.values():
				if String(r["kind"]) != CampRounds.OLD:
					continue
				var q: Dictionary = (r["row"] as Dictionary).duplicate()
				q["poi"] = CampRounds.KIND
				var lie := PoiBodyStand.lie_of(t, q)
				var half := PoiBody.half_of(CampRounds.KIND)
				var alone := r.duplicate()
				alone.erase("also")
				var both := PoiBodyStand.held(r)
				var one := PoiBodyStand.held(alone)
				for i in range(-int(half.x) + 2, int(half.x) - 1, 2):
					for j in range(-int(half.y) + 2, int(half.y) - 1, 2):
						var at: Vector2 = (lie["mid"] as Vector2) + PoiBody.turn(Vector2(i, j), float(lie["yaw"]))
						var under := func(c: Vector3) -> bool: return Vector2(c.x, c.y).distance_to(at) < c.z
						n += Vector3i(1, int(both.any(under)), int(one.any(under)))
			stand.free()
	_ok("CR8", n.x > 1000 and n.y == n.x and n.z < n.x, "the tents' ground is held in the seasons they are away", "%d points, %d held, by the hearths alone %d" % [n.x, n.y, n.z])


func _run() -> void:
	var t := Steppe.new()
	var wc := WildCountry.new(WildPlaces.new(WildPlaces.with_acts(WildPlaces.load_json(WildPlaces.DATA_REL), WildPlaces.load_json("surfacing/nature_acts.json"))))
	var n_moving := 0
	for s in 6:
		var list := _rows()
		CampRounds.plan(s + 1, t, wc, list)
		var again := _rows()
		CampRounds.plan(s + 1, t, wc, again)
		var rs: Array = list[0]["rounds"]
		n_moving += int(rs.size() >= 2)
		var fine := rs.size() in [2, 3]
		var named := {}
		for i in rs.size():
			var p: Vector3 = rs[i]["pos"]
			for se: String in rs[i]["seasons"]:
				named[se] = int(named.get(se, 0)) + 1
			if i > 0:
				fine = fine and wc.ground_ok(t, p.x, p.z) == "" and t.road_edge(p.x, p.z) >= 14.0 and WildCountry._apart(Vector2(p.x, p.z), CampRounds.ROOM_M, list)
			for j in i:
				fine = fine and Vector2(p.x, p.z).distance_to(Vector2((rs[j]["pos"] as Vector3).x, (rs[j]["pos"] as Vector3).z)) >= CampRounds.APART_M
		_ok("CR1", fine, "seed %d: its grounds are apart, clear and dry" % (s + 1), rs)
		if rs.size() == 3:
			_ok("CR1", (rs[1]["pos"] as Vector3).y < (rs[2]["pos"] as Vector3).y, "seed %d: the winter's lies lower than the summer's" % (s + 1), [rs[1]["pos"], rs[2]["pos"]])
		_ok("CR2", str(list) == str(again) and named.size() == 4 and named.values().all(func(k: int) -> bool: return k == 1), "seed %d: the same again, and one ground a season" % (s + 1), named)
	_ok("CR1", n_moving == 6, "it moves in every one of them", n_moving)
	var rows := _rows()
	CampRounds.plan(1, t, wc, rows)
	var id := String(rows[0]["id"])
	for se in CampRounds.SEASONS:
		var now := CampRounds.as_of(rows, se)
		var here: Array = now.filter(func(r: Dictionary) -> bool: return String(r["poi"]) == CampRounds.KIND)
		var left: Array = now.filter(func(r: Dictionary) -> bool: return String(r["poi"]) == CampRounds.OLD)
		_ok("CR3", here.size() == 1 and String(here[0]["id"]) == id and left.size() == (rows[0]["rounds"] as Array).size() - 1 and left.all(func(r: Dictionary) -> bool: return String(r["camp"]) == id)
			and now.size() == rows.size() + left.size(), "in %s it stands on one ground, and has left the others" % se, here[0]["pos"])
	_ok("CR3", _moves(rows), "and not on the same all year")
	var dirs: Array = WildPlaces.load_json(WildPlaces.DATA_REL)["words"]["dirs"]
	var w := CampRounds.way(Vector3.ZERO, Vector3(300, 0, -300), dirs)
	_ok("CR4", String(w["dir"]) == "north-east" and int(w["dist"]) == 400 and String(CampRounds.way(Vector3.ZERO, Vector3(0, 0, 200), dirs)["dir"]) == "south", "north is up the map", w)
	var winter := CampRounds.as_of(rows, "winter")
	var camp: Dictionary = winter.filter(func(r: Dictionary) -> bool: return String(r["poi"]) == CampRounds.KIND)[0]
	var old: Dictionary = winter.filter(func(r: Dictionary) -> bool: return String(r["poi"]) == CampRounds.OLD)[0]
	var said := CampRounds.tracks(old, camp, dirs)
	var true_way := CampRounds.way(old["pos"], camp["pos"], dirs)
	_ok("CR4", said.contains(String(true_way["dir"])) and said.contains(str(true_way["dist"])) and not said.contains("{"), "the tracks", said)
	var nx := CampRounds.next(rows[0], "autumn", dirs)
	_ok("CR4", nx.contains("winter") and not nx.contains("{") and not CampRounds.heard(Vector3.ZERO, camp, dirs).contains("{"), "its people, and a traveller", [nx, CampRounds.heard(Vector3.ZERO, camp, dirs)])
	var laid := func(which: Array) -> Dictionary:
		var gs: Array = []
		for q in which.size():
			gs.append({"pos": Vector2(500.0 * float(q), 2.0), "y": 3.0 + float(q), "yaw": 0.0, "season": which[q]})
		var row := [WildCountry._row("nomad_camp", Vector3(0, 0, 2), "page", {"grounds": gs, "ground": gs[0]})]
		CampRounds.plan(1, t, wc, row)
		return row[0]
	var three: Dictionary = laid.call(["summer", "between", "winter"])
	var two: Dictionary = laid.call(["summer", "winter"])
	var at := func(r: Dictionary) -> Array: return CampRounds.SEASONS.map(func(se: String) -> int: return CampRounds.at_in(r, se))
	_ok("CR5", at.call(three) == [1, 0, 1, 2] and at.call(two) == [0, 0, 1, 1] and (CampRounds.as_of([two], "winter")[1]["ground"] as Dictionary)["y"] == 4.0 and (three["rounds"][2]["pos"] as Vector3) == Vector3(1000, 5, 2),
		"worldgen's own grounds, three or two, as they are laid", [at.call(three), at.call(two)])
	for sl: float in [0.0, 0.08]:
		var rel := PoiBody.relief(CampRounds.OLD, Vector2.ZERO, 0.0, 0.0, func(x: float, _z: float) -> float: return -x * sl)
		var left := PoiBody.make(PoiBody.spec_of(CampRounds.OLD, 9, "steppe", "hearthfolk", {"relief": rel, "keep_canvas": true}), false)
		var on_card := wc.wp.choices_of(CampRounds.OLD, ["day"] as Array[String]).map(func(c: Dictionary) -> String: return "act:" + String(c["id"]))
		var hooks: Array = (left["hooks"] as Array).map(func(h: Dictionary) -> String: return String(h["kind"]))
		_ok("CR7", (left["faces"] as PackedVector3Array).size() > 100 and hooks.size() == 2 and hooks.all(func(h: String) -> bool: return h in on_card) and int(left["floaters"]) == 0, "what it leaves is drawn on a slope of %.2f, each act of its card at its thing" % sl, [hooks, left["floaters"], left["tall"]])
	_held(t, wc)
	var stays := _rows()
	stays[0]["rounds"] = [{"pos": stays[0]["pos"], "seasons": CampRounds.SEASONS}]
	var lie := CampRounds.tracks(camp, old, dirs)
	_ok("CR6", not _moves(stays) and not lie.contains(" " + String(true_way["dir"]) + ","), "planted: one that never moves, and a way told backwards", lie)
	print("WE CAMP: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
