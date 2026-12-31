extends SceneTree
## Cloud Y: the town at the middle of the country stays that one when he is in another. The session's active settlement is the town he was
## last in; the valley's own places, their news and the hearsay were reckoned by it, so that a visit laid them anew (25 December).
##   HT1  the valley's own town and its places are the same before and after he has been in each other town
##   HT5  whatever goes by on that road, a cart, a flock with its dog, a man on horseback, goes through the gate and past the booth, whichever
##        of the gates the seed builds; planted: a road half as wide is seen to be blocked
##   HT2  planted: reckoned by the town he is in, as it was, the sites the plan asks for are other ones in some town
## Run: godot --headless --path game --script res://tests/wild/test_home_town.gd

var checks := 0
var fails := 0


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## How far into the road the gate of the valley's toll stands, and how much of the road goes by beside its arch; [] without a toll.
func _gate_on(bel: ValleyLandscapeBuilder, s: ValleySession) -> Array:
	for p: Dictionary in ValleyPlaces.new().layout(bel, s)["places"]:
		if String(p["poi"]) != "toll_bridge":
			continue
		var g := PoiBody.planned(p)
		if g.is_empty():
			return [float(bel.call(&"_query_road_info", p["pos"].x, p["pos"].z).x), INF]
		var gate := (g["pos"] as Vector2) + PoiBody.turn(Vector2(0.0, PoiBody.ASTRIDE_M), float(g["yaw"]))
		var by := 0.0
		for d: float in [-1.0, 1.0]:
			var leg := gate + PoiBody.turn(Vector2(d * 4.6, 0.0), float(g["yaw"]))      # its outer foot
			by = maxf(by, -float(bel.call(&"_query_road_info", leg.x, leg.y).x))
		return [float(bel.call(&"_query_road_info", gate.x, gate.y).x), by]
	return []


## What of the toll's body, as `seed_v` builds it, stands in the way of those who go along its road: "" for nothing. `wide`: so many times as wide as
## they are.
func _barred(bel: ValleyLandscapeBuilder, s: ValleySession, seed_v: int, wide: float) -> String:
	for p: Dictionary in ValleyPlaces.new().layout(bel, s)["places"]:
		if String(p["poi"]) != "toll_bridge" or PoiBody.planned(p).is_empty():
			continue
		var g := PoiBody.planned(p)
		var mid: Vector2 = g["pos"]
		var yaw := float(g["yaw"])
		var spec := PoiBody.spec_of("toll_bridge", seed_v, "temperate_meadow", "hearthfolk", PoiBody.told(g).merged({"keep_canvas": true,
			"relief": PoiBody.relief("toll_bridge", mid, yaw, float(g["y"]), func(x: float, z: float) -> float: return float(bel.call(&"ground_y_at", x, z)))}))
		var c: PoiCanvas = PoiBody.make(spec, false)["canvas"]
		var road: PackedVector2Array = bel.road_splines["west_bridge_mill"]
		for i in range(1, road.size()):
			var n := maxi(int(road[i].distance_to(road[i - 1]) / 0.25), 1)
			for q in n:
				var at := PoiBody.turn(road[i - 1].lerp(road[i], float(q) / float(n)) - mid, -yaw)
				if absf(at.x) > 6.0 or absf(at.y) > PoiBody.half_of("toll_bridge").y:
					continue
				var land := PoiBody.land_at(spec, at.x, at.y)
				for who: Array in [[1.45, 2.1, "cart or dog"], [0.55, 2.9, "rider"]]:      # half as wide, as high (RoadLifeView: the dog runs 1.2 m to the side)
					var x := -float(who[0]) * wide
					while x <= float(who[0]) * wide:
						for h in range(3, int(float(who[1]) * PoiCanvas.INV)):
							if c.vol.get_voxel(c.vi(at.x + x), c.vy(land) + h, c.vk(at.y)) != 0:
								return "%s at %.1f, %.1f, %.1f m up" % [who[2], at.x + x, at.y, float(h) * PoiCanvas.S]
						x += PoiCanvas.S
		return ""
	return "no toll"


func _toll() -> void:
	var s := ValleySession.new()
	s.boot({"preset": "old_empire", "seed": 1, "jump_in_year": 0, "player_slots": [0]})
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(int(s.home_land_seed))
	var new := []
	while new.is_empty() and s.world_seed < 60:                  # not every valley has one
		s.world_seed += 1
		new = _gate_on(bel, s)
	var key := RegionLay.key_of(s.world_seed, ValleyPlaces.home_sid(s))
	(RegionLay.register(s).records.get_or_add(key, {}) as Dictionary)["places"] = "[]"      # his country is laid by now: it stays where it is
	var again := _gate_on(bel, s)
	_gate("HT3", new.size() == 2 and float(new[0]) < -3.0 and float(new[1]) <= 0.0 and again == new, "the toll stands across its road, and nothing of the road goes round it", "seed %d: %s, %s" % [s.world_seed, new, again])
	var barred: Array[String] = []
	var narrow := 0
	for sd in 12:
		var hit := _barred(bel, s, 700 + sd * 37, 1.0)
		if hit != "":
			barred.append("%d: %s" % [sd, hit])
		narrow += int(_barred(bel, s, 700 + sd * 37, 2.2) != "")
	_gate("HT5", barred.is_empty() and narrow == 12, "a cart and a rider go through the gate and past the booth", "%s; planted %d of 12" % [", ".join(barred), narrow])
	RegionLay.register(s).records = {key: {"places": "[]"}}
	var old := _gate_on(bel, s)
	_gate("HT4", old.size() == 2 and float(old[0]) > 1.0 and _gate_on(bel, s) == old, "a journey begun before keeps it in its meadow", str(old))


func _run() -> void:
	var moved: Array = []
	var asked := 0
	var other := 0
	for sd: int in [5, 11]:
		var s := ValleySession.new()
		s.boot({"preset": "old_empire", "seed": sd, "jump_in_year": 0, "player_slots": [0]})
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(int(s.home_land_seed))
		var home := ValleyPlaces.home_sid(s)
		var lay := str(ValleyPlaces.new().layout(bel, s))
		var near := func(sid: int) -> String:
			return str((s.chronicle.call(&"get_sites", "") as Array).filter(func(r: Dictionary) -> bool: return int(r.get("near", 0)) == sid).map(func(r: Dictionary) -> String: return str(r.get("id", r.get("name", "")))))
		for h: Dictionary in s.valley_map.hamlets:
			s.active_settlement_id = int(h["settlement_id"])
			asked += 1
			if ValleyPlaces.home_sid(s) != home or str(ValleyPlaces.new().layout(bel, s)) != lay:
				moved.append("%d: in %s" % [sd, h["name"]])
			other += int(near.call(int(h["settlement_id"])) != near.call(home))
	_gate("HT1", asked >= 6 and moved.is_empty(), "the valley's own places stay whichever town he is in", "%d towns, %s" % [asked, moved])
	_gate("HT2", other > 0, "planted: by the town he is in the plan would ask for other sites", "%d of %d towns" % [other, asked])
	_toll()
	print("test_home_town: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
