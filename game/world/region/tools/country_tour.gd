extends "res://world/region/tools/region_tour.gd"
## The places of the open country in the real game, each near by and from its road, at the hours asked, many in one start.
##   REALM_REGION=1 godot --path game --script res://world/region/tools/country_tour.gd -- out=<dir> --saves-root=<dir>
##     --prefs-dir=<dir> [kinds=windmill,crypt] [hours=12.5,18.7] [views=near,road,side,coming,in] [each=1] [dry=1] and region_tour's own arguments
## The rows are the ones the game itself plans (ValleyPlaces: the valley's, the country's, dens and scenic places) and the region's
## dungeon mouths, and its hamlets (kind `hamlet`, from its green); nothing is put down for the picture. A kind the land did not get is named: "MISS <kind>". Kinds are brought
## together by a data folder whose lands name only those (REALM_DATA_DIR).
## each=n: at most n of a kind, those that show from their road first.
## Prints "PLACE <kind> <biome> at .. road .. m" for each, and SHOT rows as region_tour does.

const EYE := 1.7
const NEAR_M := 15.0
const SIDE_M := 11.0
const ROAD_FAR := 95.0      # a road further off than this shows him nothing: then a stand this far away, on the road's side

var _kinds: PackedStringArray = []
var _views: PackedStringArray = ["near", "road"]
var _dry := false
var _each := 99


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("kinds="):
			_kinds = a.trim_prefix("kinds=").split(",", false)
		elif a.begins_with("views="):
			_views = a.trim_prefix("views=").split(",", false)
		elif a.begins_with("each="):
			_each = a.trim_prefix("each=").to_int()
		elif a == "dry=1":
			_dry = true
	_want["water"] = 1                       # region_tour's hook for a list made in the running game
	_circle_s = 8.0
	await super._run()


## Every row of a place: [{kind, pos, note}].
func _rows() -> Array:
	var out: Array = []
	var lv := _valley()
	var vp: ValleyPlaces = ValleyLife.of(lv).provider("places") as ValleyPlaces
	if vp == null:
		print("country_tour: the valley has no places")
		return out
	vp.ensure_plan(lv)
	for r: Dictionary in vp.plan_list:
		out.append({"kind": String(r["poi"]).replace(":", "_"), "pos": r["pos"], "note": String(r.get("source", "")), "row": r})
	for r2: Dictionary in vp.nest_list:
		out.append({"kind": String(r2.get("poi", r2["kind"])).replace(":", "_"), "pos": r2["pos"], "note": "nest %s" % r2["id"]})
	for h: Dictionary in (lv.get("world") as ValleyWorld).hamlet_places:
		var hp: Vector2 = h["pos"]
		out.append({"kind": "hamlet", "pos": Vector3(hp.x, 0.0, hp.y), "note": "hamlet %d" % int(h["idx"]), "radius": float(h.get("radius_m", 60.0))})
	for st: Dictionary in _rg.design.sites:
		var parts: Array = st.get("parts", [])
		if not parts.is_empty() and String((parts[0] as Dictionary).get("kind", "")) == "poi":
			var spec: Dictionary = parts[0]["spec"]
			var c: Vector2 = st["pos"]
			out.append({"kind": String(spec["kind"]), "pos": Vector3(c.x, float(st["y"]), c.y), "note": "dungeon mouth %s" % spec["layout"]})
	for m: Dictionary in ValleyPlaces.mouth_rows(_rg.design.entrances):       # those whose own body holds the mouth
		out.append({"kind": String(m["poi"]), "pos": m["pos"], "note": "holds the mouth of %s" % m["id"], "row": m})
	for e: Dictionary in _rg.design.entrances:
		if not e.has("body"):                    # a piece of the dungeon's own stands there
			out.append({"kind": String(e["poi"]), "pos": Vector3((e["pos"] as Vector2).x, float(e["y"]), (e["pos"] as Vector2).y), "note": "%s before %s" % [e["piece"], e["id"]], "front": e["out"]})
	return out


func _water_shots(d: RegionDesign, _n: int) -> Array:
	var out: Array = []
	var seen := {}
	var rows := _rows()
	for r0: Dictionary in rows:
		var at := Vector2((r0["pos"] as Vector3).x, (r0["pos"] as Vector3).z)
		r0["way"] = _road_point(d, at)
		r0["gap"] = at.distance_to(r0["way"])
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["kind"] != b["kind"]:
			return String(a["kind"]) < String(b["kind"])
		if a.has("radius"):
			return float(a["radius"]) < float(b["radius"])      # the smallest first: a hamlet more than a town
		return absf(float(a["gap"]) - 45.0) < absf(float(b["gap"]) - 45.0))
	var number := {}
	var ground := WildCountry.RegionTerrain.new(d, RegionPlaces.hamlet_places(d.plan["hamlets"] as Array, []))
	for r: Dictionary in rows:
		var kind := String(r["kind"])
		seen[kind] = true
		if not _kinds.is_empty() and not _kinds.has(kind):
			continue
		var p3: Vector3 = r["pos"]
		var p := Vector2(p3.x, p3.z)
		if r.has("radius") and maxf(absf(p.x), absf(p.y)) <= RegionDesign.HALF_B:
			continue                               # Belorgard itself is no hamlet of the country
		number[kind] = int(number.get(kind, 0)) + 1
		var way: Vector2 = r["way"]
		var gap := float(r["gap"])
		var toward := (way - p).normalized() if gap > 1.0 else Vector2(0, 1)
		var biome := d.biome_at(p.x, p.y) if maxf(absf(p.x), absf(p.y)) > RegionDesign.HALF_B else "belorgard"
		print("country_tour: PLACE %s %s at (%.0f, %.0f) road %.0f m, %s" % [kind, biome, p.x, p.y, gap, r["note"]])
		var views := {
			"near": [p + toward.rotated(0.45) * NEAR_M, 1.8],
			"side": [p + toward.rotated(2.3) * SIDE_M, 1.8],
			"road": [way if gap >= 24.0 and gap <= ROAD_FAR else p + toward * clampf(gap, 40.0, ROAD_FAR), 2.6],
			"coming": [p + toward * clampf(gap, 60.0, 80.0), 2.6]}      # as a rider comes to it, the road's side, 60 to 80 m off
		if r.has("row") and PoiBody.has_body(kind):
			# Where one comes in to it (PoiBody: its front is +z), a little to the side, not out of the reeds or the hill behind.
			var lie := PoiBody.site(ground, kind, r["row"])
			for gr: Dictionary in d.grounds():                 # planned with the land: `pos` is where one stops before it, its body lies further in
				if String(gr["kind"]) == kind and (gr.get("call", Vector2.INF) as Vector2).distance_to(p) < 1.0:
					lie = {"mid": gr["pos"], "yaw": float(gr["yaw"])}
			if String(r["note"]).begins_with("holds the mouth"):
				lie = {"mid": r["row"]["ground"]["pos"], "yaw": float(r["row"]["ground"]["yaw"])}
			p = lie["mid"]
			var half := PoiBody.half_of(kind)
			var from := (lie["mid"] as Vector2) + PoiBody.turn(Vector2(half.x * 0.35, half.y + 3.5), float(lie["yaw"]))
			views["near"] = [from, clampf(PoiBody.tall_m(kind) * 0.35, 1.2, 4.0)]
			views["in"] = [(lie["mid"] as Vector2) + PoiBody.turn(Vector2(0.0, half.y * 0.95), float(lie["yaw"])), 0.9]      # among its things
			views["side"] = [(lie["mid"] as Vector2) + PoiBody.turn(Vector2(half.x * 0.9, half.y + 1.0), float(lie["yaw"])), 1.8]
		if r.has("front"):
			var fr: Vector2 = r["front"]
			views["near"] = [p + fr.rotated(0.35) * 19.0, 2.0]
			views["in"] = [p + fr * 9.0, 1.4]
			views["side"] = [p + fr.rotated(1.2) * 17.0, 2.0]
		if r.has("radius"):
			# A hamlet: over its green, and from outside its last house, high enough to look over the first roofs.
			var out_m := float(r["radius"]) + 22.0
			var gate := Vector2(0, 1)
			var least := INF
			for q8 in 24:
				var dir := Vector2.from_angle(TAU * float(q8) / 24.0)
				var road_m := (_road_point(d, p + dir * out_m)).distance_to(p + dir * out_m)
				if road_m < least:
					least = road_m
					gate = dir
			views = {"near": [p + gate * 24.0, 1.8, 5.0], "side": [p + gate.rotated(1.2) * out_m, 2.0, 11.0], "road": [p + gate * out_m, 2.0, 7.0]}
		if int(number[kind]) > _each:
			continue
		for v: String in _views:
			for hour: float in _hours:
				out.append({"name": "%s_%d_%s_%s" % [kind, number[kind], biome, v], "at": views[v][0], "look": p, "h": views[v][2] if (views[v] as Array).size() > 2 else EYE, "lh": views[v][1], "hour": hour,
					"settle": 9.0 if PoiBody.has_body(kind) and PoiBody.row(kind).has("bands") else 1.6,      # what comes and goes with the hour grows when he is there
					"note": "%s, %.0f m off" % [r["note"], (views[v][0] as Vector2).distance_to(p)]})
	print("country_tour: dungeon sites %s; mouths %s" % [(d.plan["sites"] as Array).map(func(ps: Dictionary) -> String: return "%s%s" % [ps.get("poi", ps.get("kind")), "*" if ps.get("in_body", false) else ""]),
		d.entrances.map(func(e: Dictionary) -> String: return "%s as %s" % [e["poi"], e["piece"]])])
	for k: String in _kinds:
		if not seen.has(k):
			print("country_tour: MISS %s (the land has %s)" % [k, d.biome_ids])
	_hours = [12.0]                          # each shot has its own hour from here
	return [] if _dry else out


## The nearest point of a road of the country.
func _road_point(d: RegionDesign, p: Vector2) -> Vector2:
	var best := Vector2.INF
	var near := INF
	for id: Variant in d.road_splines:
		for q: Vector2 in (d.road_splines[id] as PackedVector2Array):
			var m := q.distance_squared_to(p)
			if m < near:
				near = m
				best = q
	return best if near < INF else p + Vector2(0, 60)


## The hour of a picture is the journey's too, not only the light's: who is about, and what comes and goes with the hour, go by its clock.
func _shot(lv: Node, world: ValleyWorld, pc: PlayerController, s: Dictionary, hour: float, dir_out := "") -> Dictionary:
	var to := int(roundf(float(s.get("hour", hour)) * 60.0))
	var on := posmod(to - int(roundf(ValleyPlaces.hour(lv) * 60.0)), 1440)
	if on > 0:
		ValleyOrientation.pass_minutes(lv, on)
	print("country_tour: %s, its journey's clock stands at %.2f" % [s["name"], ValleyPlaces.hour(lv)])
	return await super(lv, world, pc, s, hour, dir_out)
