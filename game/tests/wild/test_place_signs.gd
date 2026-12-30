extends SceneTree
## Cloud Y (the lead's ride, 25 December): what leads a rider to a place of the open country (PlaceSigns), and what a body stands on.
##   PS1  every kind and site named in place_signs.json exists; a sign is birds or a smoke
##   PS2  on real countries: a place a little off its road has a way from the road to its spot, unbroken, dry, no longer than twice the
##        straight line; its floors keep every blade off it and nothing beside it; planted: a way told to nobody is overgrown
##   PS3  in a world: the way lies on the ground, birds turn by day and not at night, a smoke stands only where somebody lives
##   PS4  a body's turf is the colour of the ground it was asked at, in four shades (planted: the land's name gives another); without a
##        ground to ask it keeps its land's
##   PS5  the slope under a floor of boards is filled with earth, and the bank shows turf in its steps, no bare risers
##   PS6  on ground 4 the way is one skin over the ground's nodes, not squares; an old world keeps what it had
## Run: godot --headless --path game --script res://tests/wild/test_place_signs.gd

class Flat extends RefCounted:
	func ground_y_at(x: float, _z: float) -> float:
		return 3.0 + floorf(x * 0.05) * 0.5


var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _run() -> void:
	PoiBody.warm()
	ScenicStand.Forms.warm()
	var wp := WildPlaces.new(WildPlaces.whole(WildPlaces.load_json(ValleyPlaces.ACTS_REL)))
	var odd: Array = []
	var mouth_kinds: Array = wp.places.keys().filter(func(k9: String) -> bool: return PlaceWord.doc()["places"].get(k9, {}).has("down"))
	for k: String in PlaceSigns.part("kinds"):
		if not (PoiBody.has_body(k) or ScenicStand.seen_m(k) > 0.0 or k in mouth_kinds) or not String(PlaceSigns.part("kinds")[k]["sign"]) in ["birds", "smoke"]:
			odd.append(k)
	var ways := 0
	var far := 0
	var none: Array = []
	var bad: Array = []
	var sites := {}
	var overgrown := 0
	for sd: int in [1, 5]:
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(sd)
		var d := RegionDesign.new()
		d.setup(bel, sd, RegionDesign.make_plan(sd, [], 0, {}), true)
		for s: Dictionary in d.sites:
			for k2: String in PlaceSigns.part("sites"):
				if String(s["id"]).begins_with("poi_" + k2):
					sites[k2] = true
		var t := WildCountry.RegionTerrain.new(d, RegionPlaces.hamlet_places(d.plan["hamlets"] as Array, []))
		var roads := t.roads()
		for r: Dictionary in ValleyPlaces._country_places(wp, t, sd, []):
			if not PlaceSigns._has_way(r):
				continue
			var at := Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z)
			var way := PlaceSigns.way_of(t, roads, r["pos"], PlaceSigns.salt_of(String(r["id"])))
			if way.is_empty():
				if t.road_edge(at.x, at.y) > 12.0:
					none.append("%s %d m" % [r["poi"], roundi(t.road_edge(at.x, at.y))])
				continue
			ways += 1
			far += int(way.size() > 80)
			var fl := PlaceSigns.floors_of(way)
			var long := 0.0
			for i in way.size():
				if i > 0:
					long += way[i].distance_to(way[i - 1])
				if not NaturePlaces.in_bare(fl, way[i].x, way[i].y):
					bad.append("%s: a blade at %d of %d" % [r["id"], i, way.size()])
				elif not NaturePlaces.in_bare([], way[i].x, way[i].y):
					overgrown += 1
				if t.river_edge(way[i].x, way[i].y) < 0.0 or d.water_at(way[i].x, way[i].y) > t.height(way[i].x, way[i].y) + 0.05:
					bad.append("%s: wet" % r["id"])
			if way[-1].distance_to(at) > 0.01 or t.road_edge(way[0].x, way[0].y) > 2.5 or long > 2.0 * way[0].distance_to(at) + 1.0:
				bad.append("%s: from %.1f m off the road, ends %.1f m short, %.0f m long" % [r["id"], t.road_edge(way[0].x, way[0].y), way[-1].distance_to(at), long])
			var side := (way[-1] - way[0]).orthogonal().normalized() * 3.0
			if NaturePlaces.in_bare(fl, way[way.size() / 2].x + side.x, way[way.size() / 2].y + side.y):
				bad.append("%s: too broad" % r["id"])
	_gate("PS1", odd.is_empty() and sites.size() == (PlaceSigns.part("sites") as Dictionary).size(), "every kind and site with a sign exists", "%s | %s" % [odd, sites.keys()])
	_gate("PS2", ways >= 10 and far >= 10 and none.size() * 8 < ways and bad.is_empty() and overgrown > 0, "a way leads from the road to the spot of what lies a little off it", "%d ways, %d of them far ones, %s; no way to %s" % [ways, far, bad.slice(0, 4), none])

	var sg := PlaceSigns.new()
	root.add_child(sg)
	sg.world = Flat.new()
	var line := PackedVector2Array()
	for i in 30:
		line.append(Vector2(100.0 + float(i), 40.0))
	var state := {"s": "intact"}
	sg.state_of = func(_id: String) -> Dictionary: return {"state": state["s"]}
	sg.rows = {"a": {"pos": Vector3(129, 3, 40), "way": line, "sign": {"sign": "birds", "m": 300.0}, "seed": 5}, "b": {"pos": Vector3(129, 3, 60), "way": PackedVector2Array(), "sign": {"sign": "smoke", "m": 300.0}, "seed": 6}}
	var me: Array[Vector3] = [Vector3(90, 3, 40)]
	for i in 4:
		sg.tend(me, 12.0)
	var by_day := [sg.ways_up(), sg.skies_up()]
	var mm: MultiMesh = (sg._ways["a"] as MultiMeshInstance3D).multimesh
	var off := 0
	for o: Vector3 in (sg._ways["a"] as Node).get_meta(&"pieces"):
		if absf(o.y - 0.015 - sg.world.ground_y_at(o.x, o.z)) > 0.001 or absf(o.z - 40.0) > 1.5:
			off += 1
	var worn := sg._lay_worn(line)                    # as new journeys have it: one skin on the ground, broken only at the steps of it
	var worn_off := 0
	for o: Vector3 in worn.get_meta(&"pieces"):
		worn_off += int(absf(o.y - PlaceSigns.LIE_M - sg.world.ground_y_at(o.x, o.z)) > 0.001 or absf(o.z - 40.0) > 1.5)
	var faces := worn.mesh.get_faces()
	var steep := 0
	for t2 in range(0, faces.size(), 3):
		steep += int(maxf(faces[t2].y, maxf(faces[t2 + 1].y, faces[t2 + 2].y)) - minf(faces[t2].y, minf(faces[t2 + 1].y, faces[t2 + 2].y)) > 0.75)
	var sideways := 0.0
	for u2: Vector2 in worn.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]:
		sideways = maxf(sideways, absf(u2.x))
	_gate("PS6", (worn.get_meta(&"pieces") as PackedVector3Array).size() > 150 and worn_off == 0 and steep == 0 and sideways < 1.5 and not sg._new_ground(), "the way of ground 4 is one skin on the ground, narrower than a cart; a world without that ground keeps its squares",
		"%d pieces, %d off, %.2f m aside" % [(worn.get_meta(&"pieces") as PackedVector3Array).size(), worn_off, sideways])
	worn.free()
	for i in 3:
		sg.tend(me, 23.0)
	var at_night := sg.skies_up()
	state["s"] = "ruined"
	for i in 3:
		sg.tend(me, 23.0)
	var empty_house := sg.skies_up()
	me = [Vector3(900, 3, 40)]
	sg.tend(me, 12.0)
	_gate("PS3", by_day == [1, 2] and mm.instance_count > 60 and off == 0 and at_night == 1 and empty_house == 0 and sg.ways_up() == 0, "in the world: way on the ground, birds by day, smoke where somebody lives, nothing left behind",
		"%s, %d pieces, %d off the ground, night %d, ruined %d" % [by_day, mm.instance_count, off, at_night, empty_house])
	sg.queue_free()

	var brown := Color(0.12, 0.09, 0.05)
	var spec := PoiBody.spec_of("hillfort", 7, "highland_moor", "clanfolk")
	var plain := PoiBody.turf_of(spec)
	spec["tint"] = PoiBody.tints("hillfort", Vector2.ZERO, 0.0, func(x: float, _z: float) -> Color: return brown * (1.0 + 0.1 * sin(x)))
	var here := PoiBody.turf_of(spec)
	var near := here.size() == 4
	for hx: String in here:
		var c := Color.html(hx).srgb_to_linear()
		near = near and absf(c.r - brown.r) < 0.04 and absf(c.g - brown.g) < 0.04 and absf(c.b - brown.b) < 0.04
	var heather: Array = PoiStyle.group_hexes("heather", PoiStyle.biome_json("highland_moor"))
	var pink := Color.html(String(heather[0])).srgb_to_linear() if not heather.is_empty() else brown
	_gate("PS4", near and plain.is_empty() and absf(pink.b - brown.b) > 0.04, "a body's turf is the ground's own colour, not its land's name", "%s, the name gives %s" % [here, heather.slice(0, 1)])

	var faults: Array = []
	for kind: String in ["mushroom_hollow", "oracle_cave", "hermit_cottage"]:
		var sp := PoiBody.spec_of(kind, 11, "fungal_forest", "hearthfolk")
		sp["relief"] = PoiBody.relief(kind, Vector2.ZERO, 0.0, 0.0, func(x: float, _z: float) -> float: return minf(0.0, -0.18 * (x + 4.0)))
		sp["keep_canvas"] = true
		var c2: PoiCanvas = PoiBody.make(sp, false)["canvas"]
		var earth := {}
		for role: String in ["soil", "ground", "path"]:
			for id_v: int in c2.ids(role):
				earth[id_v] = true
		var turf := {}
		for id2: int in c2.ids("ground"):
			turf[id2] = true
		var boards := 0
		var bare := 0
		var banked := 0
		var half := PoiBody.half_of(kind)
		for k3 in range(PoiCanvas.BORDER + 1, c2.sz - PoiCanvas.BORDER - 1):
			for i3 in range(PoiCanvas.BORDER + 1, c2.sx - PoiCanvas.BORDER - 1):
				var top := c2.vol.get_column_top(i3, k3)
				if top == c2.gy and c2.vol.get_voxel(i3, c2.gy - 2, k3) != 0 and not earth.has(c2.vol.get_voxel(i3, c2.gy - 2, k3)) and c2.vol.get_voxel(i3, c2.gy - 2, k3) == c2.vol.get_voxel(i3, c2.gy, k3):
					boards += 1
				if top >= 0 and top < c2.gy - 1 and absf(float(i3 - c2.cx) * PoiCanvas.S) > half.x:
					banked += 1
					if not turf.has(c2.vol.get_voxel(i3, top - 1, k3)) and c2.vol.get_voxel(i3, top - 1, k3) != 0:
						bare += 1
		if boards > 4 or bare > 0 or banked < 50:
			faults.append("%s: %d boards deep, %d bare risers of %d" % [kind, boards, bare, banked])
	_gate("PS5", faults.is_empty(), "a slope under a floor is earth, and its steps are turf", str(faults))
	print("test_place_signs: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
