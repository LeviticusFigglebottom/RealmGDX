extends SceneTree
## Whoever walks by a house is not in it (HouseFloor, HomeVisits.inside_of). By the plot he was: within a metre of the wall of a house asleep
## he woke its people through the wall, and that was a Trespass against him.
##   HW1  at every house with a room: round it, as near as a body comes, he is nowhere in it, and is offered no piece of it and no way out
##   HW2  within, wherever he comes to from the door, he is in it
##   HW3  planted fault: asked by the plot, the same walk outside is "inside" at some of those places
##   HW4  a house's floor is read in small steps, none of them felt, and known within two seconds of his coming; a house that does not close
##        (the open smithy) is a trade where nobody sleeps, and never makes a trespasser
##   HW6  until the floor is read he is in no house, and nothing is said or done to him
##   HW7  a house that does not close is known at the first reading, and whoever goes in is in it
##   HW5  by night, under the wall of a house asleep: no Trespass, and nobody wakes
##   HW5p planted: the same place counted to the floor, the same wait is one
## Run: godot --headless --path game --script res://tests/townlife/test_town_home_walls.gd

const LJ := preload("res://tests/life/life_journey.gd")
const STEP := 0.25
const BEYOND_M := 1.6

var fails := 0
var v: LivingValley
var hv: HomeVisits


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String) -> void:
	fails += int(not ok)
	print("%s %s %s" % ["PASS" if ok else "FAIL", id, what])


func _wait(n: int) -> void:
	for _i in n:
		await physics_frame
	await process_frame


func _trespasses() -> int:
	return v.session.deeds.log.filter(func(d: Dictionary) -> bool: return String(d.get("kind", "")) == "Trespass").size()


func _fits(p: Vector3) -> bool:
	var s := CapsuleShape3D.new()
	s.radius = 0.28
	s.height = 1.55
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = s
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0.0, 0.98, 0.0))
	q.collision_mask = 1
	q.exclude = [v.player_actor.get_rid()]
	return v.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Where a body walks from `from` (house space) without crossing the doorway.
func _walk(f: Dictionary, from: Vector3, outside: bool) -> Array[Vector3]:
	var c: Vector2 = f["centre"]
	var most: Vector2 = (f["half"] as Vector2) + Vector2.ONE * BEYOND_M
	var s0 := Vector2i(roundi(from.x / STEP), roundi(from.z / STEP))
	var seen := {s0: true}
	var out: Array[Vector3] = []
	var todo: Array[Vector2i] = [s0]
	while not todo.is_empty():
		var s: Vector2i = todo.pop_back()
		var q := Vector3(float(s.x) * STEP, 0.0, float(s.y) * STEP)
		if absf(q.x) < float(f["w"]) * 0.5 + 0.3 and q.z > -0.3 and q.z < 0.5:
			continue
		var p := ValleyHouseRoom.to_world(f, q)
		if absf(p.x - c.x) > most.x or absf(p.z - c.y) > most.y:
			continue
		if outside:
			p.y = float(v.world.ground_y_at(p.x, p.z))
		if not _fits(p):
			continue
		out.append(p)
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not seen.has(s + d):
				seen[s + d] = true
				todo.append(s + d)
	return out


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "town_home_walls")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("HW0", false, "New Journey boots the valley: " + String(j.get("error", "")))
		quit(1)
		return
	await _wait(40)
	hv = ValleyLife.of(v).provider("home_visits") as HomeVisits
	var hs := hv.homes(v)
	_gate("HW0", hs.size() >= 3, "%d houses have a room: %s" % [hs.size(), hs.keys()])
	var spots := {}
	for site: String in hs.keys():
		var h: Dictionary = hs[site]
		await LJ.walk_to(self, v, (h["door"] as Vector3) + (h["out"] as Vector3) * 1.5, 0.3)
		await _wait(60)
		for k: String in ["floor", "up", "open", "reads", "read_again", "reading"]:
			h.erase(k)
		var deep := ValleyHouseRoom.to_world(h, Vector3(0.0, 0.0, 1.2))
		_gate("HW6", not HomeVisits.within(h, deep), "%s: before its floor is read he is told nothing of it" % site)
		var steps := 0
		var most := 0.0
		var sum := 0.0
		while not h.has("floor") and int(h.get("reads", 0)) < 3 and steps < 2000:
			h["read_again"] = 0
			var t0 := Time.get_ticks_usec()
			HouseFloor.read(v, h)
			var ms := float(Time.get_ticks_usec() - t0) / 1000.0
			most = maxf(most, ms)
			sum += ms
			steps += 1
		var closed := h.has("floor")
		_gate("HW4", steps < 120 and sum / steps < 4.0 and (closed or HomeVisits.trade_of(site) != ""), "%s: %d squares below, %d above, in %d steps of %.1f ms (the longest %.1f)%s" % [site, (h.get("floor", {}) as Dictionary).size(),
			(h.get("up", {}) as Dictionary).size(), steps, sum / steps, most, "" if closed else ", an open house"])
		if not closed:
			_gate("HW7", hv.inside_of(v, deep) == site, "%s does not close: by its plot he is in it as soon as that is found" % site)
			continue
		var round := _walk(h, Vector3(0.0, 0.0, -1.5), true)
		var told: Array[Vector3] = []
		var was: Array[Vector3] = []
		var offered := 0
		for p: Vector3 in round:
			if HomeVisits.by_plot(h, p):
				was.append(p)
			if hv.inside_of(v, p) == site:
				told.append(ValleyHouseRoom.to_house(h, p))
			for t: Dictionary in hv.interact_candidates(v, p, h["out"]):
				var id := String(t["id"])
				offered += int(not id.begins_with(HomeVisits.ID_KNOCK) and id.contains(site))
		_gate("HW1", round.size() > 100 and told.is_empty() and offered == 0, "%s: in none of %d places round it is he in it %s; %d things within offered" % [site, round.size(), told.slice(0, 5), offered])
		_gate("HW3", not was.is_empty(), "planted fault, %s: by its plot he was in it at %d of them" % [site, was.size()])
		var inner := _walk(h, Vector3(0.0, 0.0, 0.9), false)
		var lost: Array[Vector3] = []
		for p2: Vector3 in inner:
			if hv.inside_of(v, p2) != site:
				lost.append(ValleyHouseRoom.to_house(h, p2))
		_gate("HW2", inner.size() > 20 and lost.is_empty(), "%s: at all %d places within he is in it %s" % [site, inner.size(), lost.slice(0, 5)])
		if not was.is_empty():
			spots[site] = was[was.size() / 2]
	# ---- the night
	var todo: Array = spots.keys().filter(func(k: String) -> bool: return not hv.household(v, k).is_empty() and HomeVisits.trade_of(k) == "")
	var of := todo.size()
	var asked := 0
	for _i in 40:
		for site3: String in todo.duplicate():
			if hv.home_state(v, site3) != "asleep":
				continue
			var n0 := _trespasses()
			LJ.stand(v, spots[site3])
			await _wait(120)
			var here := v.player_actor.global_position
			if hv.home_state(v, site3) != "asleep":
				continue                       # up again: asked later
			todo.erase(site3)
			asked += 1
			var q := ValleyHouseRoom.to_house(hs[site3], here)
			_gate("HW5", HomeVisits.by_plot(hs[site3], here) and _trespasses() == n0, "%s at %.1f h: two seconds under its wall %s, nobody wakes, %d Trespass" % [site3, TownLife.hour_of(v), q, _trespasses() - n0])
			var at := Vector2i(floori(q.x / HouseFloor.CELL_M), floori(q.z / HouseFloor.CELL_M))
			(hs[site3]["floor"] as Dictionary)[at] = true
			await _wait(120)
			_gate("HW5p", _trespasses() == n0 + 1, "planted fault, %s: the place counted to its floor, he is a trespasser (they are %s)" % [site3, hv.home_state(v, site3)])
			(hs[site3]["floor"] as Dictionary).erase(at)
		if todo.is_empty():
			break
		ValleyOrientation.pass_minutes(v, 60)
		await _wait(90)
	for left: String in todo:
		print("    %s never slept: %s" % [left, hv.household(v, left).map(func(p: Dictionary) -> String: return "%s in %s, asleep %s" % [p["name"], p["zone"], p["asleep"]])])
	_gate("HW5", asked >= 2 and todo.is_empty(), "%d of %d homes asked in their sleep, left %s" % [asked, of, todo])
	await LJ.finish(self, j)
	print("test_town_home_walls: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(0 if fails == 0 else 1)
