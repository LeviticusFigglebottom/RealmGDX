extends SceneTree
## A house one owns is offered to its owner within its walls and nowhere else (ValleyHouseRoom.in_house): "Furnish the room" answered in the
## street, half a metre past the wall, and he stood there with a table in his arms. The three houses of the walked town, each his by code:
##   HO1  from the street one walks all round the house, as near as a body comes; nowhere is he told to be in it, and nothing of the room
##        is offered (furnish, bed, chest, hearth, his own pieces, the way out), also with a piece in his arms
##   HO2  planted fault: asked as before, by the plot and by the pieces near the wall, the same walk does find the offer
##   HO3  within, wherever a body has room between the door and the walls, he is in his house, and is offered it
##   HO4  the same for his own body and the words on the screen, at the places HO2 found, and upstairs beside the bed
## Run: godot --headless --path game --script res://tests/life/test_life_house_outside.gd

const LJ := preload("res://tests/life/life_journey.gd")
const STEP := 0.25
const BEYOND_M := 1.6                  # so far past the plot the walk goes
const ROOM_WORDS: Array[String] = ["room", "bed", "chest", "hearth", "piece", "put", "out"]

var fails := 0
var v: LivingValley
var life: ValleyHomesLife
var room: ValleyHouseRoom
var _came := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String) -> void:
	fails += int(not ok)
	print("%s %s %s" % ["PASS" if ok else "FAIL", id, what])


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


## Where a body walks from `from` (house space) without crossing the doorway: every spot in the world, by its square.
func _walk(f: Dictionary, from: Vector3, outside: bool) -> Array[Vector3]:
	var c: Vector2 = f["centre"]
	var most: Vector2 = (f["half"] as Vector2) + Vector2.ONE * BEYOND_M
	var seen := {}
	var out: Array[Vector3] = []
	var todo: Array[Vector2i] = [Vector2i(roundi(from.x / STEP), roundi(from.z / STEP))]
	seen[todo[0]] = todo[0]
	while not todo.is_empty():
		var s: Vector2i = todo.pop_back()
		var q := Vector3(float(s.x) * STEP, 0.0, float(s.y) * STEP)
		if absf(q.x) < float(f["w"]) * 0.5 + 0.3 and q.z > -0.3 and q.z < 0.5:
			continue                                        # the doorway belongs to neither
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
				seen[s + d] = s
				todo.append(s + d)
	_came = seen
	return out


## The way the last walk took to `q` (house space), for the words of a red row.
func _way_to(q: Vector3) -> String:
	var s := Vector2i(roundi(q.x / STEP), roundi(q.z / STEP))
	var out := ""
	for _i in 40:
		out = "%s %s" % [Vector2(s) * STEP, out]
		if not _came.has(s) or _came[s] == s:
			break
		s = _came[s]
	return out


## The things of the room offered at `p`, looking four ways.
func _offers(site: String, p: Vector3) -> Array:
	var got := {}
	for d: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
		for t: Dictionary in life.interact_candidates(v, p, d):
			if String(t.get("site", "")) == site and String(t.get("do", "")) in ROOM_WORDS:
				got[String(t["do"])] = true
	return got.keys()


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "life_house_outside")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("HO0", false, "New Journey boots the valley: " + String(j.get("error", "")))
		quit(1)
		return
	for _i in 40:
		await process_frame
	life = ValleyLife.of(v).provider("property") as ValleyHomesLife
	room = life.room
	var homes := ValleyHomes.of(v.session)
	var slot := v.local_slot
	for site: String in ["cottage_e", "cottage_back_se", "cottage_back_sw"]:
		var hs := homes.house(site)
		var bid := int(hs["bid"])
		(homes.deeds_book().properties[bid] as Dictionary)["owner_slot"] = slot
		await LJ.walk_to(self, v, ValleyHomesLife.door_point(hs), 0.9)
		for _i2 in 90:
			await physics_frame
		var f := room.frame(v, site)
		var t0 := Time.get_ticks_msec()
		while not f.has("floor") and Time.get_ticks_msec() - t0 < 6000:      # asked before the walls stood, it is asked again by the clock
			await physics_frame
			f = room.frame(v, site)
		var n := (f.get("floor", {}) as Dictionary).size()
		_gate("HO0", homes.door_open_for(slot, bid) and n > 100, "%s is his, and its floor is read: %d squares below, %d above" % [site, n, (f.get("up", {}) as Dictionary).size()])
		if n == 0:
			continue
		var round := _walk(f, Vector3(0.0, 0.0, -1.5), true)
		var told: Array[Vector3] = []
		var bad := {}
		for p: Vector3 in round:
			if ValleyHouseRoom.in_house(f, p):
				told.append(p)
			for o: String in _offers(site, p):
				bad[o] = p
		room.hold(bid, "table")
		for p2: Vector3 in round:
			for o2: String in _offers(site, p2):
				bad[o2] = p2
		room.held = ""
		_gate("HO1", round.size() > 150 and told.is_empty() and bad.is_empty(), "%s: nowhere in %d places round it is he in the house, nothing of the room is offered %s %s" % [site, round.size(), told.slice(0, 5), bad])
		# as it was asked before
		var old := f.duplicate()
		old.erase("floor")
		old.erase("up")
		old["by_plot"] = true
		var was: Array[Vector3] = []
		for p3: Vector3 in round:
			if ValleyHouseRoom.in_house(old, p3):
				was.append(p3)
		_gate("HO2", not was.is_empty(), "planted fault, %s: by its plot he was in it at %d of them" % [site, was.size()])
		var inner := _walk(f, Vector3(0.0, 0.0, 0.9), false)
		var out_of_it: Array[Vector3] = []
		var none := 0
		for p4: Vector3 in inner:
			if not ValleyHouseRoom.in_house(f, p4):
				out_of_it.append(ValleyHouseRoom.to_house(f, p4))
			elif not _offers(site, p4).has("room"):
				none += 1
		_gate("HO3", inner.size() > 40 and out_of_it.is_empty() and none == 0, "%s: at all %d places within he is in it and may furnish %s, %d without%s" % [site, inner.size(), out_of_it.slice(0, 5), none, "" if out_of_it.is_empty() else "; he came there by " + _way_to(out_of_it[0])])
		var words: Array[String] = []
		for i in mini(6, was.size()):
			var at := was[i * was.size() / mini(6, was.size())]
			LJ.stand(v, at, ValleyHouseRoom.to_world(f, Vector3(0.0, 0.0, 3.0)))
			for _k in 8:
				await physics_frame
			await process_frame
			var said := LJ.prompt(v)
			if said.contains("Furnish") or said.contains("Set down") or said.contains("No room"):
				words.append(said)
		var bed := ValleyHouseRoom.look_at_kind(f, "bed")
		_gate("HO4", words.is_empty() and ValleyHouseRoom.in_house(f, bed), "%s: his body at those places reads none of it %s; by the bed (%.1f m up) he is in the house" % [site, words, ValleyHouseRoom.to_house(f, bed).y])
	await LJ.finish(self, j)
	print("test_life_house_outside: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(0 if fails == 0 else 1)
