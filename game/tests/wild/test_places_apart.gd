extends SceneTree
## Cloud Y, by the lead's order of 24 December: nothing of the country stands on another thing of it. Real countries laid (RegionDesign,
## no world), and everything that takes ground asked for it: the bodies of the kinds of place (PoiBody.keep_of), the scenic places'
## forms, the design's own sites (houses, set pieces, mouths: keep_rects, keep_clear) and nature's set pieces.
##   PA1  no body and no scenic form stands on another, nor on a site
##   PA2  none stands in a road or in water (a body: its walls; its spot may be beside the road)
##   PA5  what is built across water (place_ground.json `across`: a fishing weir) stands in it: from the bank where one comes, dry and off the
##        roads, out over the water, its wings' feet too
##   PA3  no set piece of nature's stands on one of them, once the woods were told (`hold`); planted: untold, some do or one laid there is seen
##   PA4  planted: a body set down on its neighbour, and one on a site, are both told
## Every kind that has no body yet counts with 4 m. Env: Y_SEEDS=1,5,11
## Run: godot --headless --path game --script res://tests/wild/test_places_apart.gd   (half a minute a country)

const SetPieces := preload("res://world/pois/setpieces/poi_setpiece_plan.gd")

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## A thing's ground as a turned box: {id, mid, yaw, half}.
static func boxes(t: WildPlaces.Terrain, rows: Array) -> Array:
	var out: Array = []
	for r: Dictionary in rows:
		var poi := String(r["poi"])
		var at := Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z)
		if PoiBody.has_body(poi):
			var lie := PoiBody.site(t, poi, r)
			out.append({"id": String(r["id"]), "poi": poi, "mid": lie["mid"], "yaw": float(lie["yaw"]), "half": PoiBody.half_of(poi), "clear": bool(lie["clear"])})
		elif poi.begins_with(WildPlaces.SCENIC):
			var yaw := float(r.get("yaw", 0.0))
			var m := ScenicStand.middle(r["pos"], yaw, poi.trim_prefix(WildPlaces.SCENIC))
			out.append({"id": String(r["id"]), "poi": poi, "mid": Vector2(m.x, m.z), "yaw": yaw, "half": Vector2.ONE * ScenicStand.radius_of(poi) * 0.7, "clear": true})
		elif not poi.begins_with("site:"):
			out.append({"id": String(r["id"]), "poi": poi, "mid": at, "yaw": 0.0, "half": Vector2.ONE * 4.0, "clear": true})
	return out


static func corners(b: Dictionary) -> PackedVector2Array:
	var h: Vector2 = b["half"]
	var out := PackedVector2Array()
	for q: Vector2 in [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)]:
		out.append((b["mid"] as Vector2) + PoiBody.turn(q, float(b["yaw"])))
	return out


static func meet(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	return not Geometry2D.intersect_polygons(a, b).is_empty()


static func round_box(p: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 12:
		out.append(p + Vector2(cos(TAU * i / 12.0), sin(TAU * i / 12.0)) * r)
	return out


static func of_rect(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


## Which boxes stand on each other or on a site's ground.
static func clashes(bs: Array, sites: Array) -> Array[String]:
	var out: Array[String] = []
	for i in bs.size():
		var a := corners(bs[i])
		var ra := (bs[i]["half"] as Vector2).length()
		for j in range(i + 1, bs.size()):
			if (bs[i]["mid"] as Vector2).distance_to(bs[j]["mid"]) < ra + (bs[j]["half"] as Vector2).length() and meet(a, corners(bs[j])):
				out.append("%s on %s" % [bs[i]["id"], bs[j]["id"]])
		for st: Dictionary in sites:
			if (st["pos"] as Vector2).distance_to(bs[i]["mid"]) > 140.0:
				continue
			var hit := false
			for rc: Rect2 in st.get("keep_rects", []):
				hit = hit or meet(a, of_rect(rc))
			for kc: Vector3 in st.get("keep_clear", []):
				hit = hit or meet(a, round_box(Vector2(kc.x, kc.y), maxf(kc.z - 1.0, 0.5)))
			if hit:
				out.append("%s on the site %s" % [bs[i]["id"], st["id"]])
	return out


## "" where water lies under the feet of what is built across it and none where one comes to it, else what is wrong.
static func _across(d: RegionDesign, t: WildPlaces.Terrain, b: Dictionary, edge: float) -> String:
	var said: Array[String] = []
	var half: Vector2 = b["half"]
	for q: Vector2 in [Vector2(0, edge - 2.0), Vector2(0, edge - 5.0), Vector2(0, edge - 9.0), Vector2(-half.x * 0.4, edge - 5.0), Vector2(half.x * 0.4, edge - 5.0)]:
		var w: Vector2 = (b["mid"] as Vector2) + PoiBody.turn(q, float(b["yaw"]))
		if not SetPieces.wet(d, w.x, w.y):
			said.append("dry at %s" % q)
	for q2: Vector2 in [Vector2(0, half.y * 0.7), Vector2(-half.x * 0.7, half.y * 0.7), Vector2(half.x * 0.7, half.y * 0.7)]:
		var w2: Vector2 = (b["mid"] as Vector2) + PoiBody.turn(q2, float(b["yaw"]))
		if t.road_edge(w2.x, w2.y) < 0.0 or SetPieces.wet(d, w2.x, w2.y):
			said.append("a road or water at %s" % q2)
	return ", ".join(said)


func _run() -> void:
	PoiBody.warm()
	ScenicStand.Forms.warm()
	var wp := WildPlaces.new(WildPlaces.whole(WildPlaces.load_json(ValleyPlaces.ACTS_REL)))
	var env := OS.get_environment("Y_SEEDS")
	var bad: Array[String] = []
	var wet: Array[String] = []
	var trodden: Array[String] = []
	var untold := 0
	var astray: Array[String] = []
	var n_across := 0
	var planted := false
	var n := 0
	for s: String in (env if env != "" else "1,5,11").split(","):
		var sd := int(s)
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(sd)
		var d := RegionDesign.new()
		d.setup(bel, sd, RegionDesign.make_plan(sd, [], 0, {}), true)
		var t := WildCountry.RegionTerrain.new(d, RegionPlaces.hamlet_places(d.plan["hamlets"] as Array, []))
		var rows := ValleyPlaces._country_places(wp, t, sd, [])
		var bs := boxes(t, rows)
		n += bs.size()
		for c in clashes(bs, d.sites):
			bad.append("seed %d %s" % [sd, c])
		for b: Dictionary in bs:
			var half: Vector2 = b["half"]
			var ground := PlaceGround.row_of(String(b["poi"]))
			if ground.has("across"):
				n_across += 1
				var wrong := _across(d, t, b, float(ground["edge_z"]))
				if wrong != "":
					astray.append("seed %d %s: %s" % [sd, b["id"], wrong])
				continue
			var in_way := 0
			for q: Vector2 in [Vector2.ZERO, Vector2(0.7, 0.7), Vector2(-0.7, 0.7), Vector2(0.7, -0.7), Vector2(-0.7, -0.7)]:
				var w: Vector2 = (b["mid"] as Vector2) + PoiBody.turn(q * half, float(b["yaw"]))
				in_way += int(t.road_edge(w.x, w.y) < 0.0 or t.river_edge(w.x, w.y) < 0.0)
			if in_way > 0:
				wet.append("seed %d %s: %d of 5 in a road or water" % [sd, b["id"], in_way])
		var held := ScenicStand.new()
		held.setup(d, rows, sd, false)
		var g := held.ground_held()
		held.free()
		var bh := PoiBodyStand.ground_held(t, rows)
		var circles: Array[Vector3] = []
		circles.assign((g[0] as Array) + (bh[0] as Array))
		var np := NaturePlaces.new()
		var rs := RegionRoadside.new()
		rs.setup(d, sd)
		np.setup(d, sd, rs)
		for told: bool in [false, true]:
			if told:
				np.hold(circles, [])
			for b: Dictionary in bs:
				var r := (b["half"] as Vector2).length()
				for it: Dictionary in np.items_in(Rect2((b["mid"] as Vector2) - Vector2.ONE * (r + 6.0), Vector2.ONE * (r + 6.0) * 2.0)):
					if meet(corners(b), round_box(it["pos"], float(it["radius"]) * 0.8)):
						if told:
							trodden.append("seed %d %s under nature's %s" % [sd, b["id"], it["kind"]])
						else:
							untold += 1
		if not planted and bs.size() > 1 and not d.sites.is_empty():
			var a: Dictionary = (bs[0] as Dictionary).duplicate()
			a["mid"] = (bs[1]["mid"] as Vector2) + Vector2(1, 1)
			a["id"] = "planted"
			var site: Dictionary = d.sites.filter(func(st: Dictionary) -> bool: return not (st.get("keep_rects", []) as Array).is_empty() or not (st.get("keep_clear", []) as Array).is_empty())[0]
			var c := a.duplicate()
			c["mid"] = ((site["keep_rects"] as Array)[0] as Rect2).get_center() if not (site.get("keep_rects", []) as Array).is_empty() else Vector2(((site["keep_clear"] as Array)[0] as Vector3).x, ((site["keep_clear"] as Array)[0] as Vector3).y)
			planted = clashes([a, bs[1]], []).size() == 1 and clashes([c], d.sites).size() >= 1 and meet(corners(bs[0]), round_box((bs[0]["mid"] as Vector2) + Vector2(1, 0), 2.0))
		print("  seed %d: %d places on the ground, %d sites" % [sd, bs.size(), d.sites.size()])
	_gate("PA1", n > 0 and bad.is_empty(), "no body and no scenic form stands on another, nor on a site", "%d places; %s" % [n, str(bad.slice(0, 8))])
	_gate("PA2", wet.is_empty(), "none stands in a road or in water", str(wet.slice(0, 8)))
	_gate("PA5", astray.is_empty(), "a weir stands in its water and its fisher on the bank", "%d of them; %s" % [n_across, str(astray.slice(0, 8))])
	_gate("PA3", trodden.is_empty(), "no set piece of nature's stands on one of them (untold, %d would)" % untold, str(trodden.slice(0, 8)))
	_gate("PA4", planted, "planted: a body on its neighbour, one on a site, a piece of nature's in one")
	print("test_places_apart: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
