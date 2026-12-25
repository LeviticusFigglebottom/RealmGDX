extends SceneTree
## Cloud U: the wider world's matters come over this country's roads (WorldErrands; docs/cloud/u/TEN_DAYS.md). Ten seeds, his first ten days, no
## scene: a country of four towns with three ways out is laid under the real Chronicle.
##   ER1  on nine days of ten somebody of them is on the roads at noon; never more than CROWD at once
##   ER2  each has its true cause: a matter of the Chronicle, in a town that is not of this country, opened before they set out
##   ER3  who set out on a day is the same whenever it is asked (a load asks again), and moves on from hour to hour, camping by night
##   ER4  a matter hardly ever sends people two days running while there is another (it can on the day the list of matters
##        changes: nothing is kept to know yesterday's by; at most 3 days of 100)
##   ER5  every kind's words are whole: no open brace, a name, a town
##   ER6  planted: with nobody setting out ER1 sees the empty days
## Run: godot --headless --path game --script res://tests/roadlife/test_world_errands.gd

const CROWD := 4
const DAY := 1440

var checks := 0
var fails := 0


func _initialize() -> void:
	call_deferred(&"_run")


func _gate(tag: String, good: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not good)
	print("%s [%s] %s  (%s)" % ["PASS" if good else "FAIL", tag, what, detail])


## Home in the middle, three towns round it, a road on from each to the edge.
func _net(sids: Array) -> Dictionary:
	var at := {"h0": Vector2.ZERO, "h1": Vector2(600, 0), "h2": Vector2(-300, 520), "h3": Vector2(-300, -520), "edge_e": Vector2(1500, 0), "edge_s": Vector2(-800, 1300), "edge_n": Vector2(-800, -1300)}
	var roads := {}
	var rows: Array = []
	for r: Array in [["h0", "h1"], ["h0", "h2"], ["h0", "h3"], ["h1", "edge_e"], ["h2", "edge_s"], ["h3", "edge_n"]]:
		var id := "%s_%s" % r
		roads[id] = {"pts": PackedVector2Array([at[r[0]], at[r[1]]]), "len": (at[r[0]] as Vector2).distance_to(at[r[1]])}
		rows.append({"id": id, "from": r[0], "to": r[1]})
	return RoadRoutes.graph(roads, {"nodes": at.keys().map(func(n: String) -> Dictionary: return {"id": n}), "roads": rows,
		"hamlets": range(4).map(func(i: int) -> Dictionary: return {"settlement_id": sids[i], "node": "h%d" % i})})


func _run() -> void:
	var d := RoadLifeMix.doc()
	var days := 0
	var on_road := 0
	var planted := 0
	var most := 0
	var bad: Array = []
	var moved: Array = []
	var twice := 0
	var kinds := {}
	for sd in range(1, 11):
		var s := ValleySession.new()
		if not bool(s.boot({"seed": sd, "player_slots": [0]}).get("ok", false)):
			_gate("ER0", false, "the world is made", str(sd))
			continue
		var ch: Object = s.chronicle
		var vox := {}
		var names := {}
		for t: Dictionary in ch.call(&"get_settlements"):
			vox[int(t["id"])] = Vector2(float(t["x"]), float(t["z"]))
			names[int(t["id"])] = String(t["name"])
		var home: Vector2 = vox[int(s.active_settlement_id)]
		var sids: Array = vox.keys()
		sids.sort_custom(func(a: int, b: int) -> bool: return home.distance_to(vox[a]) < home.distance_to(vox[b]) or (vox[a] == vox[b] and a < b))
		var net := _net(sids.slice(0, 4))
		var who := func(_p: int) -> String: return "Bertha"
		var day0 := int(ch.call(&"get_tick")) / DAY
		var said := {}
		var last := 0
		for k in range(1, 11):
			var day := day0 + k
			ch.call(&"run_to_tick", day * DAY + 720)
			days += 1
			var here := WorldErrands.under_way(ch, d, net, vox, home, names, sd, float(day * DAY + 720), who)
			on_road += int(not here.is_empty())
			most = maxi(most, here.size())
			WorldErrands.planted_none = true
			planted += int(not WorldErrands.under_way(ch, d, net, vox, home, names, sd, float(day * DAY + 720), who).is_empty())
			WorldErrands.planted_none = false
			var e := WorldErrands.of_day(ch, net["sids"], vox, home, sd, day)
			said[day] = e
			if e.is_empty():
				continue
			kinds[e["kind"]] = int(kinds.get(e["kind"], 0)) + 1
			twice += int(int(e["sit"]) == last and (WorldErrands.matters(ch, net["sids"], vox, home, day)["rows"] as Array).size() > 1)
			last = int(e["sit"])
			var sit: Dictionary = ch.call(&"situation", int(e["sit"]))
			if sit.is_empty() or (net["sids"] as Dictionary).has(int(sit["place"])) or int(sit["created"]) >= day * DAY + 360 or String(sit["kind_token"]) != String(e["kind"]):
				bad.append("seed %d day %d: %s" % [sd, k, str(e)])
			var g8 := WorldErrands.gone_m(d, e, float(day * DAY + 480))
			var g18 := WorldErrands.gone_m(d, e, float(day * DAY + 1080))
			var g2 := WorldErrands.gone_m(d, e, float(day * DAY + 1440 + 60))
			var g3 := WorldErrands.gone_m(d, e, float(day * DAY + 1440 + 120))
			if not (g8 > 0.0 and g18 > g8 and is_equal_approx(g2, g3)):
				moved.append([g8, g18, g2, g3])
		for day: int in said:
			var again := WorldErrands.of_day(ch, net["sids"], vox, home, sd, day)
			for key: String in (said[day] as Dictionary):
				if key != "over" and again.get(key) != said[day][key]:
					moved.append("seed %d day %d: %s, then %s" % [sd, day, str(said[day]), str(again)])
					break
	_gate("ER1", on_road * 10 >= days * 9 and most <= CROWD, "somebody of the wider world is on the roads on most days, never a crowd", "%d of %d days, at most %d; %s" % [on_road, days, most, str(kinds)])
	_gate("ER2", bad.is_empty(), "each has its true cause in the Chronicle", str(bad.slice(0, 2)))
	_gate("ER3", moved.is_empty(), "the same people whenever it is asked; they walk by day and lie by night", str(moved.slice(0, 2)))
	_gate("ER4", twice <= 3, "hardly ever the same matter two days running", "%d" % twice)
	var words: Array = []
	for k: String in WorldErrands.doc()["kinds"]:
		var spec: Dictionary = WorldErrands.doc()["kinds"][k]
		for key: String in ["body", "news", "over", "hear"] + spec.keys().filter(func(n: String) -> bool: return n.ends_with("_none")):
			var t := RoadLife.fill(String(spec.get(key, "")), {"name": "Ivo", "place": "Fenarfell", "who": "Bertha", "to": "Evebrook", "people": "Two people", "road": "the road to Evebrook"})
			if t == "" or t.contains("{") or t.contains("}"):
				words.append("%s.%s: %s" % [k, key, t])
	_gate("ER5", words.is_empty() and kinds.keys().all(func(k: String) -> bool: return (WorldErrands.doc()["kinds"] as Dictionary).has(k)), "the words of every kind are whole", str(words))
	_gate("ER6", planted == 0 and on_road > 0, "planted: nobody sets out, and the days are empty", "%d" % planted)
	print("WORLD ERRANDS: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
