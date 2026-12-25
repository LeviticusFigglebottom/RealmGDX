extends SceneTree
## Cloud Y (the lead, 25 December: "every place's kind, land, (x, z), yaw and the road it is seen from; I ride there"): the near
## country's places as this tree lays them for a new journey, a table a seed, on stdout. No world is built.
## Run: godot --headless --path game --script res://world/wild/places/tools/country_table.gd -- [seeds=1,2,3,4,5] [preset=old_empire]

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var a := {"seeds": "1,2,3,4,5", "preset": "old_empire"}
	for s: String in OS.get_cmdline_user_args():
		a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	PoiBody.warm()
	ScenicStand.Forms.warm()
	for ss: String in String(a["seeds"]).split(","):
		var v := ValleySession.new()
		v.boot({"preset": a["preset"], "seed": int(ss), "jump_in_year": 0, "player_slots": [0], "country_rev": 0})
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(int(v.home_land_seed))
		var plan := RegionDesign.make_plan(int(v.world_seed), v.chronicle.call(&"get_settlements"), int(v.active_settlement_id), {}, String(v.home_land))
		var d := RegionDesign.new()
		d.setup(bel, int(v.world_seed), plan, true)
		var t := WildCountry.RegionTerrain.new(d, RegionPlaces.hamlet_places(d.plan["hamlets"] as Array, []))
		var wp := WildPlaces.new(WildPlaces.whole(WildPlaces.load_json(ValleyPlaces.ACTS_REL)))
		var list := ValleyPlaces._country_places(wp, t, int(v.world_seed), [])
		print("| T | %s | seed | %d places | | | | | |" % [ss, list.size()])
		for r: Dictionary in list:
			var kind := String(r["poi"])
			var at: Vector3 = r["pos"]
			var yaw := float(r.get("yaw", 0.0))
			var fall := 0.0
			if PoiBody.has_body(kind):
				var lie := PoiBody.site(t, kind, r)
				yaw = float(lie["yaw"])
				at = Vector3((lie["mid"] as Vector2).x, float(lie["y"]), (lie["mid"] as Vector2).y)
				fall = float(lie["fall"])
			var see := _from_road(t, at, wp, kind)
			print("| T | %s | %s | %s | %d, %d | %d | %.1f | %s |" % [ss, kind, t.biome(at.x, at.z), roundi(at.x), roundi(at.z), roundi(rad_to_deg(yaw)), fall, see])
	quit()


## The nearest road, and the nearest spot of any road from where the ground lets his eye reach four metres of the place.
func _from_road(t: WildCountry.CountryTerrain, at: Vector3, _wp: WildPlaces, _kind: String) -> String:
	var near := INF
	var near_id := ""
	var best := INF
	var out := "from no road within 400 m"
	for rd: Dictionary in t.roads():
		var pts: PackedVector2Array = rd["points"]
		for i in range(1, pts.size()):
			var n := maxi(1, int(pts[i - 1].distance_to(pts[i]) / 6.0))
			for k in n:
				var q := pts[i - 1].lerp(pts[i], float(k) / float(n))
				var m := q.distance_to(Vector2(at.x, at.z))
				if m < near:
					near = m
					near_id = String(rd["id"])
				if m < best and m < 400.0 and _sees(t, q, at):
					best = m
					out = "%s at %d, %d (%d m)" % [rd["id"], roundi(q.x), roundi(q.y), roundi(m)]
	return "%s, %d m | %s" % [near_id, roundi(near), out]


func _sees(t: WildCountry.CountryTerrain, q: Vector2, at: Vector3) -> bool:
	var eye := t.height(q.x, q.y) + 1.7
	var top := t.height(at.x, at.z) + 4.0
	var n := maxi(2, int(q.distance_to(Vector2(at.x, at.z)) / 5.0))
	for i in range(1, n):
		var f := float(i) / float(n)
		var p := q.lerp(Vector2(at.x, at.z), f)
		if t.height(p.x, p.y) > lerpf(eye, top, f):
			return false
	return true
