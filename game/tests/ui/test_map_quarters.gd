extends SceneTree
## The quarters of a place on the map (ui/map/chart_ground.gd): their ground tinted, their names large and pale under the houses.
##   QM1  a hamlet is one quarter: tinted, no name of its own on the sheet, and its line has no corner left
##   QM2  in a place of several each has its name, wholly inside it and on no street; planted: a name put on a street is caught
##   QM3  where streets leave no room the quarter has its wash and no name
##   QM4  never on the broad sheets, and a country without quarters is drawn as ever
##   QM5  the names lie under the houses: the strokes are parted between ways and houses
##   godot --headless --path game --script res://tests/ui/test_map_quarters.gd   (exit = failures)

const U := preload("res://tests/compass/journey_util.gd")
const Ground := preload("res://ui/map/chart_ground.gd")


func _initialize() -> void:
	_go.call_deferred()


func _square(x: float, z: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x, z), Vector2(x + w, z), Vector2(x + w, z + h), Vector2(x, z + h)])


func _place(id: String, at: Vector2, quarters: Array, streets: Array) -> Dictionary:
	return {"hamlet_id": id, "pos": at, "radius": 60.0, "quarters": quarters, "streets": streets, "buildings": []}


func _sheet(design: RegionDesign, side: float) -> RefCounted:
	var g: RefCounted = Ground.new()
	g.set(&"rect", Rect2(-side * 0.5, -side * 0.5, side, side))
	var inks: Dictionary[String, Color] = {"quarter_ink": Color.BROWN}
	g.set(&"_col", inks)
	g.set(&"_washes", ThemeData.table("lands/chart.json").get("quarters", {}))
	g.set(&"_name_font", load(String(Ground.NAME_FONT)))
	g.call(&"_draw_quarters", design)
	return g


## The names that touch a street or leave their quarter.
func _faults(rows: Array, streets: Array[Dictionary]) -> Array:
	return rows.filter(func(q: Dictionary) -> bool:
		if not q.has("at"):
			return false
		var wide := (load(String(Ground.NAME_FONT)) as Font).get_string_size(q["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0
		var half := Vector2(float(q["font_m"]) * wide, float(q["font_m"]) * 0.72) * 0.5
		for i in 41:                                     # along the writing, its top, its middle and its foot
			for v: float in [-1.0, 0.0, 1.0]:
				var p := (q["at"] as Vector2) + Vector2(half.x * (i / 20.0 - 1.0), half.y * v).rotated(float(q["turn"]))
				if not Geometry2D.is_point_in_polygon(p, q["poly"]):
					return true
				for w: Dictionary in streets:
					var pts: PackedVector2Array = w["pts"]
					for k in pts.size() - 1:
						if Geometry2D.get_closest_point_to_segment(p, pts[k], pts[k + 1]).distance_to(p) < float(w["half"]):
							return true
		return false)


func _go() -> void:
	var u: Object = U.new("map_quarters")
	var street := {"points": PackedVector2Array([Vector2(0, -60), Vector2(0, 60)]), "half_width": 2.5, "real": false}
	var lane := {"points": PackedVector2Array([Vector2(-60, 4), Vector2(60, 12)]), "half_width": 2.0, "real": false}
	var d := RegionDesign.new()
	d.settlement_recs = [
		_place("one", Vector2(-250, -250), [{"id": "q0", "kind": "landing", "name": "The Landing", "edge": _square(-280, -280, 60, 50)}], []),
		_place("many", Vector2.ZERO, [
			{"id": "q0", "kind": "market", "name": "The Market", "edge": _square(-60, -55, 58, 56)},
			{"id": "q1", "kind": "craft", "name": "Weavers' Lane", "edge": _square(2, -55, 56, 58)},
			{"id": "q2", "kind": "homes", "name": "Under the Wall", "edge": _square(-40, 14, 90, 44)}], [street, lane]),
		_place("narrow", Vector2(250, 250), [
			{"id": "q0", "kind": "poor", "name": "Riverside", "edge": _square(240, 240, 12, 12)},
			{"id": "q1", "kind": "homes", "name": "Mill End", "edge": _square(255, 240, 60, 40)}], [])] as Array[Dictionary]
	var g := _sheet(d, 768.0)
	var rows: Array = g.get(&"quarters")
	var of := func(id: String) -> Array: return rows.filter(func(q: Dictionary) -> bool: return q["place"] == id)
	var one: Dictionary = (of.call("one") as Array)[0]
	var sharpest := 0.0
	var poly: PackedVector2Array = one["poly"]
	for i in poly.size():
		sharpest = maxf(sharpest, absf((poly[i] - poly[i - 1]).angle_to(poly[(i + 1) % poly.size()] - poly[i])))
	u.check(one["name"] == "" and not one.has("at") and sharpest < deg_to_rad(40.0) and not (g.get(&"_v") as PackedVector2Array).is_empty(), "QM1: a hamlet's ground is tinted, without a name or a corner", [one["name"], rad_to_deg(sharpest)])
	var many: Array = of.call("many")
	var streets: Array[Dictionary] = [{"pts": street["points"], "half": 2.5}, {"pts": lane["points"], "half": 2.0}]
	u.check(many.size() == 3 and many.all(func(q: Dictionary) -> bool: return q.has("at")) and _faults(many, streets).is_empty(), "QM2: each quarter has its name, inside it and on no street", many.map(func(q: Dictionary) -> Array: return [q["name"], q.get("at", "none"), q.get("font_m", 0.0), q.get("turn", 0.0)]))
	var bad: Dictionary = many[2].duplicate()
	bad["at"] = Vector2(0, 30)
	u.check(_faults([bad], streets).size() == 1, "QM2 planted: a name across a street is caught")
	var narrow: Array = of.call("narrow")
	u.check(narrow.size() == 2 and not narrow[0].has("at") and narrow[1].has("at"), "QM3: no room, no name; its neighbour has one", narrow.map(func(q: Dictionary) -> bool: return q.has("at")))
	u.check((_sheet(d, 2304.0).get(&"quarters") as Array).is_empty(), "QM4: none on a broad sheet")
	for rec: Dictionary in d.settlement_recs:
		rec.erase("quarters")
	var old := _sheet(d, 768.0)
	u.check((old.get(&"quarters") as Array).is_empty() and (old.get(&"_v") as PackedVector2Array).is_empty(), "QM4: a country without quarters is drawn as ever")
	var steps := FileAccess.get_file_as_string("res://ui/map/chart_ground.gd")
	var at := steps.find("_draw_quarters.bind(")
	u.check(at > 0 and at < steps.find("_split = _i.size()", at) and steps.find("_split = _i.size()", at) < steps.find("_draw_houses.bind(", at), "QM5: the names lie between the ways and the houses")
	quit(u.finish())
