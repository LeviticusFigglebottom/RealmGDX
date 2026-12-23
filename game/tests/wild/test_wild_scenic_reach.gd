extends "res://tests/wild/test_wild_country_nests.gd"
## Cloud Y, scenic places (docs/cloud/y/SCENIC.md), as a player meets one: REALM_REGION=1 (set by the test), New Journey by
## clicks, then keys along the roads to the nearest scenic place, off the road to it, its card and its acts by their buttons.
##   SR0  the country boots with each of its biomes' scenic places on it, once, clear of roads, towns and dens
##   SR1  the nearest is unknown at the start and found when it comes in sight: told once, pinned
##   SR2  at it: its own prompt, E, its card with its line; the look tells its tale and points on; an act of its own changes
##        something he can see (planted: no press, no change)
##   SR3  F5, another act, F9: as it was left
##   SR5  its form stands on its spot, solids and all, and he came up to it
##   SR4  no SCRIPT ERROR; keys, no teleport; never through the floor
##
## Run: godot --headless --path game --script res://tests/wild/test_wild_scenic_reach.gd   (about 10 min)


static func _state(pl: ValleyPlaces, v: LivingValley, p: Variant, id: String) -> Dictionary:
	var sl: Dictionary = pl.store(v).slot(v.local_slot)
	var out := has_now(p)
	out["boons"] = str(sl["boons"])
	var used: Array = (sl["used"] as Dictionary).keys().filter(func(k: Variant) -> bool: return String(k).contains("sc:"))
	used.sort()                                             # a save writes its keys in order
	out["used"] = str(used)
	out["place"] = str(pl.store(v).place(id))
	return out


## By keys to `to`; nose against a tree or a rock, a few steps to one side and on, then to the other. Never the library's
## stepping (its ground is the valley's own, which out here lies under the floor). The metres left.
func _hike(p: Variant, to: Vector3) -> float:
	var short: float = await p.walk_keys(to, 3.0, 40.0, true)
	for side: float in [7.0, -14.0, 20.0, -26.0]:
		if short <= 4.0:
			break
		if p.v._is_any_modal_open():
			await p.close_all()
		var here: Vector3 = p.v.player_actor.global_position
		var ahead := Vector3(to.x - here.x, 0.0, to.z - here.z).normalized()
		await p.walk_keys(here + Vector3(-ahead.z, 0.0, ahead.x) * side - ahead * 1.5, 1.5, 12.0, true)
		short = await p.walk_keys(to, 3.0, 40.0, true)
	return short


func _run() -> void:
	var p := QP.new(self, "y_scenic")
	var wall := Time.get_ticks_msec()
	var seed_s := OS.get_environment("Y_COUNTRY_SEED")
	var booted: bool = await p.boot(true, "old_empire", int(seed_s) if seed_s.is_valid_int() else SEED)
	var v: LivingValley = p.v if booted else null
	if v == null or v.world == null or v.world.region == null:
		_gate("SR0", false, "New Journey boots with the country on")
		_finish_scenic(p)
		return
	var w := v.world
	var d := w.region.design
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	var rows := pl.country_list.filter(func(r: Dictionary) -> bool: return String(r["poi"]).begins_with(WildPlaces.SCENIC))
	var t := WildCountry.RegionTerrain.new(d, w.hamlet_places, w.wild_monsters)
	var lands := {}
	for pg: Rect2 in t.pages():
		lands[t.biome(pg.get_center().x, pg.get_center().y)] = true
	var bad: Array = []
	var have := {}
	for r: Dictionary in rows:
		var at: Vector3 = r["pos"]
		var b := String(pl.wp.places[r["poi"]]["biome"])
		have[b] = int(have.get(b, 0)) + 1
		var why := pl.wc.ground_ok(t, at.x, at.z)
		if why != "" or t.biome(at.x, at.z) != b:
			bad.append("%s %s in %s" % [r["poi"], why, t.biome(at.x, at.z)])
		print("  SCENIC %s at (%d, %d) %s, %.0f m from a road" % [r["poi"], roundi(at.x), roundi(at.z), b, WildCountryNests.road_dist(t.roads(), Vector2(at.x, at.z))])
	var missing: Array = lands.keys().filter(func(b: Variant) -> bool: return int(have.get(b, 0)) == 0)
	_gate("SR0", not rows.is_empty() and bad.is_empty() and missing.is_empty(), "each land of the country has its own places", "%d, lands %s, without any %s, faults %s" % [rows.size(), str(have), str(missing), str(bad)])
	var g := CP.road_graph(d)
	var from_hub := CP.shortest(g, "hub")
	var target := {}
	var route := {"length_m": INF}
	for r: Dictionary in rows:
		var rt := road_to(d, g, from_hub, Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z))
		var pts: PackedVector2Array = rt["points"]
		if pts.is_empty():
			continue
		rt["length_m"] = float(rt["length_m"]) + 2.0 * pts[pts.size() - 1].distance_to(Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z))
		if float(rt["length_m"]) < float(route["length_m"]):
			route = rt
			target = r
	if target.is_empty():
		_gate("SR1", false, "a scenic place the roads lead to")
		_finish_scenic(p)
		return
	var id := String(target["id"])
	var rec: Dictionary = pl.wp.places[target["poi"]]
	var at: Vector3 = target["pos"]
	var found: Dictionary = pl.store(v).slot(v.local_slot)["discovered"]
	var known0 := found.has(id)
	var pins0: int = p.markers().size()
	var falls0 := w.respawns
	print("  to %s: %.0f m by %s" % [id, float(route["length_m"]), str(route["roads"])])
	var lost := false
	var stops: Array[Vector3] = []
	for q: Vector2 in route["points"]:
		stops.append(Vector3(q.x, 0.0, q.y))
	var from := stops[stops.size() - 1] if not stops.is_empty() else v.player_actor.global_position
	var gap := Vector2(at.x - from.x, at.z - from.z)
	for k in range(1, int(gap.length() / 30.0)):              # from the road across the country, in steps
		stops.append(from + Vector3(gap.normalized().x, 0.0, gap.normalized().y) * 30.0 * k)
	for i in stops.size():
		await ground_ready(p, v.player_actor.global_position, stops[i])
		await _hike(p, stops[i])
		if v._is_any_modal_open():
			await p.close_all()
		if i % 10 == 0:
			print("  leg %d of %d %s" % [i, stops.size(), p.clock_str()])
		if w.respawns > falls0:
			print("  fell through the floor at leg %d, (%d, %d)" % [i, roundi(stops[i].x), roundi(stops[i].z)])
			lost = true
			break
	var dist := INF
	if not lost:
		var me: Vector3 = v.player_actor.global_position
		await ground_ready(p, me, at)
		await _hike(p, at)
		p.look_at(at)
		await p.frames(20)
		me = v.player_actor.global_position
		dist = Vector2(at.x - me.x, at.z - me.z).length()
	var told: Array = p.toasts.filter(func(x: Dictionary) -> bool: return String(x["text"]).containsn(String(rec["title"])))
	_gate("SR1", not known0 and found.has(id) and told.size() == 1 and p.markers().size() > pins0, "found when it comes in sight, told once, on the map", "%s, pins %d -> %d" % [str(told), pins0, p.markers().size()])
	var prompt: String = p.hud_prompt()
	await p.key("E")
	await p.frames(6)
	var body: String = p.card_text()
	var s0 := _state(pl, v, p, id)
	var idle := str(s0) == str(_state(pl, v, p, id))
	await p.press_card("look")
	await p.frames(6)
	var tale := String(pl.last_outcome.get("text", ""))
	var act: Dictionary = (rec["more"] as Array)[0]
	var other: Dictionary = (rec["more"] as Array)[1]
	if (act["effect"] as Dictionary).has("hours"):          # one that waits for its hour comes second: the first is free at any
		act = (rec["more"] as Array)[1]
		other = (rec["more"] as Array)[0]
	await p.press_card(String(act["id"]))
	await p.frames(6)
	var said := String(pl.last_outcome.get("text", ""))
	var s1 := _state(pl, v, p, id)
	_gate("SR2", prompt.ends_with("] " + String(rec["prompt"])) and body.contains(String(rec["line"]).left(30)) and tale.begins_with(String(rec["tale"]).left(60)) and idle and str(s1) != str(s0),
		"its prompt, its card, its tale; an act of its own changes something", "%.1f m '%s' | %s | %s | %s -> %s" % [dist, prompt, tale.right(110), said, str(s0), str(s1)])
	await p.close_all()
	# Its form stands there (ScenicView), with what a body cannot walk through, and he has walked up to the spot all the same.
	var form := String(target["poi"]).trim_prefix(WildPlaces.SCENIC)
	var n := (pl.scenic.stood.get(id) as Node3D) if pl.scenic != null else null
	var shapes := n.find_children("*", "CollisionShape3D", true, false).size() if n != null else -1
	var want: int = (ScenicPieces.make(form, 1)["solids"] as Array).size() if ScenicPieces.has(form) else -2
	_gate("SR5", n != null and shapes == want and n.global_position.distance_to(Vector3(at.x, w.ground_y_at(at.x, at.z), at.z)) < 0.2 and dist < pl.reach_of(id),
		"its form stands on its spot with its solids, and he could walk up to it", "form %s, %d of %d solids, %.1f m from it" % [form, shapes, want, dist])
	var keep := ["boons", "used", "place", "pack", "purse"]
	await p.key("F5")
	await p.frames(10)
	await p.key("E")
	await p.frames(6)
	await p.press_card(String(other["id"]) if not (other["effect"] as Dictionary).has("hours") else String(act["id"]))
	await p.press_card("look")
	await p.frames(6)
	pl.store(v).slot(v.local_slot)["used"] = {}             # planted: what a load must bring back, whatever the acts gave
	var s2 := _state(pl, v, p, id)
	await p.close_all()
	await p.key("F9")
	await p.frames(60)
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	var s3 := _state(pl, v, p, id)
	var same := keep.all(func(k: String) -> bool: return s3[k] == s1[k])
	var moved := not keep.all(func(k: String) -> bool: return s2[k] == s1[k])
	_gate("SR3", same and moved and pl.is_discovered(v, id), "a load brings it back as it was left", "%s | %s | %s" % [str(s1), str(s2), str(s3)])
	_gate("SR4", p.trap.count == 0 and int(p.how["tp"]) == 0 and w.respawns == falls0, "no SCRIPT ERROR; by keys; never through the floor", "%d %s how %s falls %d" % [p.trap.count, str(p.trap.lines.slice(0, 4)), str(p.how), w.respawns - falls0])
	print("  wall %.0f s" % ((Time.get_ticks_msec() - wall) / 1000.0))
	_finish_scenic(p)


func _finish_scenic(p: Variant) -> void:
	print("test_wild_scenic_reach: %d/%d passed" % [checks - fails, checks])
	if p != null and p.v != null:
		await p.finish()
	quit(1 if fails > 0 else 0)
