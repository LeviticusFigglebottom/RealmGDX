extends SceneTree
## Cloud U: the places war makes in the open country (WarPlaces, pure; docs/cloud/u/WAR_PLACES.md), on the small net of
## test_road_routes. Each check has its planted fault.
##   WP1  a border post half way between two towns of two realms, none between towns of one; shut in war
##   WP2  a besieged town has the lines before its gate, and the host in them no second camp
##   WP3  a host that lies still has its camp beside the road; one on the march has none
##   WP4  a battlefield is fresh for FRESH_DAYS and gone after; its card has the dead and both realms
##   WP5  never on unfit ground, on Belorgard's page, on top of one another, or more than MAX
##   WP8  where the road has no room the lines lie elsewhere round their town
##   WP9  they lie before a town whose roads all end at a crossroads close by
##   WP7  each has room for its body beside its road; none is laid across one
##   WP6  every kind has a card, a way out of it, and words that fill
## Run: godot --headless --path game --script res://tests/war/test_war_places.gd

const RT := preload("res://tests/roadlife/test_road_routes.gd")

## Even ground and the net's roads (WildCountry.RegionTerrain's shape).
class Flat extends RefCounted:
	var roads: Dictionary
	var wide := 2.0
	func _init(p_roads: Dictionary) -> void:
		roads = p_roads
	func playable() -> Rect2:
		return Rect2(-2000, -2000, 4000, 4000)
	func height(_x: float, _z: float) -> float:
		return 10.0
	func river_edge(_x: float, _z: float) -> float:
		return 500.0
	func building_clear(_x: float, _z: float) -> bool:
		return true
	func road_edge(x: float, z: float) -> float:
		var best := INF
		for id: String in roads:
			var pts: PackedVector2Array = roads[id]["pts"]
			for i in range(1, pts.size()):
				best = minf(best, Geometry2D.get_closest_point_to_segment(Vector2(x, z), pts[i - 1], pts[i]).distance_to(Vector2(x, z)))
		return best - wide


var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("RESULT war_places %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


static func _roads() -> Dictionary:
	var at := {"hub": Vector2.ZERO, "junction_1": Vector2(600, 0), "hamlet_1": Vector2(600, 800), "hamlet_2": Vector2(-900, 800), "edge_1": Vector2(1400, 0)}
	var out := {}
	for e: Array in [["r1", "hub", "junction_1"], ["r2", "hamlet_1", "junction_1"], ["r3", "hub", "hamlet_2"], ["r4", "hamlet_2", "hamlet_1"], ["r5", "junction_1", "edge_1"]]:
		out[e[0]] = RT._road(at[e[1]], at[e[2]])
	return out


static func _w() -> Dictionary:
	return {"day": 100, "basin": Rect2(-256, -256, 512, 512), "realms": {10: {"name": "Vararford", "enemies": []}, 20: {"name": "Haledor", "enemies": []}},
		"towns": {1: {"pos": Vector2.ZERO, "radius": 54.0, "name": "Aford", "owner": 10}, 2: {"pos": Vector2(600, 800), "radius": 50.0, "name": "Beton", "owner": 20}, 3: {"pos": Vector2(-900, 800), "radius": 50.0, "name": "Cewold", "owner": 10}},
		"hosts": [], "sieges": [], "battles": []}


static func _of(rows: Array, poi: String) -> Array:
	return rows.filter(func(r: Dictionary) -> bool: return r["poi"] == poi)


func _run() -> void:
	var net := RT._net()
	var roads := _roads()
	var yes := func(_r: Dictionary) -> bool: return true
	var plan := func(w: Dictionary) -> Array: return WarPlaces.plan(w, net, roads, yes)

	var posts := _of(plan.call(_w()), "border_post")
	var war := _w()
	war["realms"][10]["enemies"] = [20]
	var wposts := _of(plan.call(war), "border_post")
	_gate("WP1", posts.size() == 2 and not bool(posts[0]["site"]["war"]) and String(posts[0]["site"]["story"]).contains("at peace") and String(wposts[0]["site"]["story"]).contains("at war"),
		"a post on each road between two realms, open in peace, shut in war", str(posts.map(func(r: Dictionary) -> Array: return [r["id"], r["pos"]])))
	var one := _w()
	one["towns"][2]["owner"] = 10
	_gate("WP1p", _of(plan.call(one), "border_post").is_empty(), "planted: one realm on both sides, no post")

	var sg := _w()
	sg["hosts"] = [{"id": 7, "realm": 10, "troops": 600, "road": "r2", "s": 95.0, "still": true}]
	sg["sieges"] = [{"sid": 2, "host": 7, "realm": 10, "men": 600, "progress": 0.4}]
	var rows: Array = plan.call(sg)
	var lines := _of(rows, "siege_lines")
	var off := Vector2((lines[0]["pos"] as Vector3).x, (lines[0]["pos"] as Vector3).z).distance_to(Vector2(600, 800)) if not lines.is_empty() else 0.0
	_gate("WP2", lines.size() == 1 and off > 80.0 and off < 170.0 and _of(rows, "war_camp").is_empty() and String(lines[0]["site"]["story"]).contains("600 men of Vararford lie before Beton") and String(lines[0]["site"]["story"]).contains("cracks in the wall"), "the lines before the gate, and no second camp", "%.0f m off; %s" % [off, str(lines)])
	var out := (Vector2((lines[0]["pos"] as Vector3).x, (lines[0]["pos"] as Vector3).z) - Vector2(600, 800)).normalized()
	_gate("WP2", (lines[0]["face"] as Vector2).dot(out) > 0.99 and (posts[0]["face"] as Vector2).length() > 0.9, "one comes to the lines from the country's side, their bank toward the town; a post looks to its road")
	var lifted := sg.duplicate(true)
	lifted["sieges"] = []
	_gate("WP2p", _of(plan.call(lifted), "siege_lines").is_empty() and _of(plan.call(lifted), "war_camp").size() == 1, "planted: the siege lifted, the lines are gone and the host has its camp")

	var camp := _w()
	camp["hosts"] = [{"id": 8, "realm": 20, "troops": 300, "road": "r5", "s": 300.0, "still": true, "from": "Beton", "to": "Aford"}]
	var c := _of(plan.call(camp), "war_camp")
	var d := WarPlaces._point(roads["r5"], 300.0)[0] as Vector2
	_gate("WP3", c.size() == 1 and Vector2((c[0]["pos"] as Vector3).x, (c[0]["pos"] as Vector3).z).distance_to(d) < 40.0, "a host that lies still has its camp by the road", str(c))
	camp["hosts"][0]["still"] = false
	_gate("WP3p", _of(plan.call(camp), "war_camp").is_empty(), "planted: on the march, none")

	var b := _w()
	b["battles"] = [{"id": 5, "pos": Vector2(620, -300), "day": 88, "year": 3, "a": 10, "b": 20, "dead": 212}]
	var f := _of(plan.call(b), "battlefield")
	_gate("WP4", f.size() == 1 and int(f[0]["site"]["source"]["dead"]) == 212 and f[0]["site"]["source"]["sides"] == [10, 20] and String(f[0]["site"]["story"]).contains("12 days ago"), "a battle of twelve days ago lies where it was fought", str(f))
	b["day"] = 88 + WarPlaces.FRESH_DAYS + 1
	_gate("WP4p", _of(plan.call(b), "battlefield").is_empty(), "planted: two months on it is no fresh field")

	# On flat land with only the roads in the way, each finds room for its real footprint (the country's own test: WarPlaces.fits).
	var flat := Flat.new(roads)
	var room := func(w: Dictionary) -> Array: return WarPlaces.plan(w, net, roads, WarPlaces.fits.bind(flat, []))
	b["day"] = 90
	_gate("WP7", _of(room.call(sg), "siege_lines").size() == 1 and _of(room.call(lifted), "war_camp").size() == 1 and _of(room.call(_w()), "border_post").size() == 2 and _of(room.call(b), "battlefield").size() == 1,
		"each has room for its body beside the road")
	var stubs := roads.duplicate(true)                 # every road out ends at a crossroads nearer than the lines (Coregard, batch 3)
	for id: String in stubs:
		(stubs[id] as Dictionary)["len"] = 40.0
	var near_x := _of(WarPlaces.plan(sg, net, stubs, WarPlaces.fits.bind(flat, [])), "siege_lines")
	var at_x: Vector3 = near_x[0]["pos"] if near_x.size() == 1 else Vector3.INF
	var tw: Dictionary = sg["towns"][int((sg["sieges"] as Array)[0]["sid"])]
	_gate("WP9", near_x.size() == 1 and Vector2(at_x.x, at_x.z).distance_to(tw["pos"]) > float(tw["radius"]), "short roads out of the town: the lines lie before it all the same", str(at_x))
	flat.wide = 40.0
	var aside := _of(room.call(sg), "siege_lines")
	_gate("WP8", aside.size() == 1 and flat.road_edge((aside[0]["pos"] as Vector3).x, (aside[0]["pos"] as Vector3).z) > 0.5, "no room beside the road: the lines lie elsewhere round the town, not on it", str(aside.map(func(q: Dictionary) -> Vector3: return q["pos"])))
	flat.wide = 400.0
	_gate("WP7p", _of(room.call(sg), "siege_lines").is_empty(), "planted: roads everywhere, no lines are laid on them")

	var many := _w()
	for i in 30:
		many["battles"].append({"id": 100 + i, "pos": Vector2(300 + 20 * i, -500), "day": 99, "year": 3, "a": 10, "b": 20, "dead": 9})
	many["battles"].append({"id": 99, "pos": Vector2(50, 50), "day": 99, "year": 3, "a": 10, "b": 20, "dead": 9})
	var m: Array = plan.call(many)
	_gate("WP5", _clash(m) == "" and m.size() == WarPlaces.MAX and WarPlaces.plan(many, net, roads, func(_r: Dictionary) -> bool: return false).is_empty(), "spaced, bounded, off Belorgard's page, never on unfit ground", _clash(m))
	var bad := m.duplicate(true)
	bad[0]["pos"] = bad[1]["pos"]
	_gate("WP5p", _clash(bad) != "", "planted: two in one place are found")

	var wp: Dictionary = WildPlaces.whole({})
	var lame := _lame(wp)
	_gate("WP6", lame.is_empty(), "every kind has a card with a way out and words", str(lame))
	var cut := wp.duplicate(true)
	(cut["templates"] as Dictionary).erase("war_camp")
	_gate("WP6p", _lame(cut) == ["war_camp"], "planted: a kind without its card is found")


static func _clash(rows: Array) -> String:
	for i in rows.size():
		var a: Vector3 = rows[i]["pos"]
		if absf(a.x) < 256.0 and absf(a.z) < 256.0:
			return "%s on Belorgard's page" % rows[i]["id"]
		for j in i:
			if (rows[j]["pos"] as Vector3).distance_to(a) < WarPlaces.SPACE_M - 0.01:
				return "%s by %s" % [rows[i]["id"], rows[j]["id"]]
	return ""


static func _lame(wp: Dictionary) -> Array:
	var out: Array = []
	for k: String in ["war_camp", "siege_lines", "border_post"]:
		var e: Dictionary = (wp["places"] as Dictionary).get(k, {})
		var t: Dictionary = (wp["templates"] as Dictionary).get(String(e.get("template", "")), {})
		var free := (t.get("choices", []) as Array).filter(func(c: Dictionary) -> bool: return String(c["id"]) == "leave")
		var acts := (t.get("choices", []) as Array).filter(func(c: Dictionary) -> bool: return String(c["id"]) != "leave" and String(c.get("result", "")) != "")
		if String(e.get("prompt", "")) == "" or free.size() != 1 or acts.is_empty():
			out.append(k)
	return out
