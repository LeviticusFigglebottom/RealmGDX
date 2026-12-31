extends SceneTree
## Cloud Y: the town at the middle of the country stays that one when he is in another. The session's active settlement is the town he was
## last in; the valley's own places, their news and the hearsay were reckoned by it, so that a visit laid them anew (25 December).
##   HT1  the valley's own town and its places are the same before and after he has been in each other town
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


func _toll() -> void:
	var s := ValleySession.new()
	s.boot({"preset": "old_empire", "seed": 1, "jump_in_year": 0, "player_slots": [0]})
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(int(s.home_land_seed))
	var new := _gate_on(bel, s)
	RegionLay.register(s).records["1:%d" % ValleyPlaces.home_sid(s)]["places"] = "[]"      # his country is laid by now: it stays where it is
	var again := _gate_on(bel, s)
	_gate("HT3", new.size() == 2 and float(new[0]) < -3.0 and float(new[1]) <= 0.0 and again == new, "the toll stands across its road, and nothing of the road goes round it", "%s, %s" % [new, again])
	RegionLay.register(s).records = {"1:%d" % ValleyPlaces.home_sid(s): {"places": "[]"}}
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
