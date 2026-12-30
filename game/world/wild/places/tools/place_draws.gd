extends SceneTree
## Cloud Y (docs/cloud/y/WORTH.md): what draws a rider in from the road to each place a new journey lays: a trodden way, a smoke, crows, its
## own height over the land. By the land's own heights; woods and houses are not counted. No world is built.
## Run: godot --headless --path game --script res://world/wild/places/tools/place_draws.gd -- [seeds=1,2,3,4,5] [preset=old_empire]

const RIDER_EYE := 2.6
const STEP_M := 10.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var a := {"seeds": "1,2,3,4,5", "preset": "old_empire"}
	for s: String in OS.get_cmdline_user_args():
		a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	PoiBody.warm()
	for ss: String in String(a["seeds"]).split(","):
		var v := ValleySession.new()
		v.boot({"preset": a["preset"], "seed": int(ss), "jump_in_year": 0, "player_slots": [0]})
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(int(v.home_land_seed))
		var plan := RegionDesign.make_plan(int(v.world_seed), v.chronicle.call(&"get_settlements"), int(v.active_settlement_id), {}, String(v.home_land))
		var d := RegionDesign.new()
		d.setup(bel, int(v.world_seed), plan, true)
		var t := WildCountry.RegionTerrain.new(d, RegionPlaces.hamlet_places(d.plan["hamlets"] as Array, []))
		var wp := WildPlaces.new(WildPlaces.whole(WildPlaces.load_json(ValleyPlaces.ACTS_REL)))
		var list := ValleyPlaces._country_places(wp, t, int(v.world_seed), [])
		var pts := road_points(t)
		for r: Dictionary in list:
			var at: Vector3 = r["pos"]
			var near := INF
			for q in pts:
				near = minf(near, q.distance_to(Vector2(at.x, at.z)))
			print("| D | %s | %s | %d, %d | road %d m | %s |" % [ss, r["poi"], roundi(at.x), roundi(at.z), roundi(near), ", ".join(draws(t, pts, String(r["id"]), String(r["poi"]), at))])
	quit()


## The country's roads, a point every ten metres.
static func road_points(t: WildCountry.CountryTerrain) -> PackedVector2Array:
	var out := PackedVector2Array()
	for r: Dictionary in t.roads():
		var pts: PackedVector2Array = r["points"]
		for i in range(1, pts.size()):
			var n := maxi(1, int(pts[i - 1].distance_to(pts[i]) / STEP_M))
			for k in n:
				out.append(pts[i - 1].lerp(pts[i], float(k) / float(n)))
	return out


## How many metres of road have a line to a thing `over` metres above the ground at `at`, no farther off than `m`.
static func road_seen(t: WildCountry.CountryTerrain, road: PackedVector2Array, at: Vector3, over: float, m: float) -> int:
	var n := 0
	var b := Vector3(at.x, t.height(at.x, at.z) + over, at.z)
	for q in road:
		var d := q.distance_to(Vector2(at.x, at.z))
		if d > m or d < 1.0:
			continue
		var a := Vector3(q.x, t.height(q.x, q.y) + RIDER_EYE, q.y)
		var clear := true
		for i in range(1, int(d / 6.0)):
			var c := a.lerp(b, i * 6.0 / d)
			if t.height(c.x, c.z) > c.y:
				clear = false
				break
		n += int(STEP_M) if clear else 0
	return n


## What draws him in, in words; empty when nothing does.
static func draws(t: WildCountry.CountryTerrain, road: PackedVector2Array, id: String, kind: String, at: Vector3) -> Array[String]:
	var out: Array[String] = []
	var way := PlaceSigns.way_of(t, t.roads(), at, PlaceSigns.salt_of(id))
	if way.size() > 1:
		out.append("a trodden way, %d m" % (way.size() - 1))
	var sg: Dictionary = PlaceSigns.part("kinds").get(kind, {})
	if not sg.is_empty():
		var s := road_seen(t, road, at, 18.0, float(sg["m"]))
		if s > 0:
			out.append("%s, seen along %d m of road" % ["a smoke" if String(sg["sign"]) == "smoke" else "crows", s])
	var tall := ScenicStand.tall_m(kind) if kind.contains(":") else PoiBody.tall_m(kind)
	var own := road_seen(t, road, at, tall * 0.9, clampf(tall * 40.0, 60.0, 400.0))
	if own > 0:
		out.append("itself, %d m high, along %d m of road" % [roundi(tall), own])
	return out
