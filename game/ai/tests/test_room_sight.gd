extends SceneTree
## Who sits behind a hall's walls is not drawn, and nobody who can be seen is ever missing (RoomSight, ValleyResidents).
##   RS1  the rule against the geometry itself: wherever a straight line leads from an eye to a body through the opening, for
##        rooms of four quarter turns and one with two openings, the rule says "may be seen"; and it does hide many
##   RS2  PLANTED: the opening said to be in another wall: RS1's measure finds bodies that are missing
##   RS3  the valley at eight in the evening, the hero behind the hall: those in it are not drawn, their day goes on; before
##        its open door whoever stands in line with it is
##   RS4  he walks up to the door, in, and down the hall, an eye behind him as in third person: whoever a ray of the real walls
##        reaches is there whole, in every step; and all inside are there before he is at the door
##   RS6  he stands inside and the eye is pulled back through a wall, each of the four: everybody inside is there
##   RS7  at ten at night, looked at through the open door from 20 m, from seven places: whoever a ray reaches is there
##   RS5  PLANTED: the hall's door said to be in its back wall: RS4's measure finds somebody missing
##   godot --headless --path game --script res://ai/tests/test_room_sight.gd

const LJ := preload("res://tests/life/life_journey.gd")
const EYE_M := 1.65

var fails := 0
var lv: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String) -> void:
	fails += int(not cond)
	print("%s %s %s" % ["PASS" if cond else "FAIL", id, what])


static func _room(out: Vector3, half: Vector3) -> Dictionary:
	var c := Vector3(20.0, 1.0, -10.0)
	return {"room_center": c, "room_half": half, "top_y": 8.0, "door": c + Vector3(out.x * half.x, 0.0, out.z * half.z), "out_dir": out, "door_width": 1.25}


## Whether the straight line between two points passes one of the openings (as wide as they are).
static func _line(room: Dictionary, a: Vector3, b: Vector3) -> bool:
	for o: Dictionary in RoomSight.openings(room):
		var n := Vector2((o["out"] as Vector3).x, (o["out"] as Vector3).z)
		var pa := Vector2(a.x - (o["at"] as Vector3).x, a.z - (o["at"] as Vector3).z)
		var pb := Vector2(b.x - (o["at"] as Vector3).x, b.z - (o["at"] as Vector3).z)
		var da := pa.dot(n)
		var db := pb.dot(n)
		if da * db < 0.0 and absf(pa.lerp(pb, da / (da - db)).dot(n.orthogonal())) <= float(o["width"]) * 0.5:
			return true
	return false


## [bodies the rule hides though a line reaches them, bodies it hides rightly, lines that reach one]. `said` is the room as the
## rule is told it, `room` as it stands.
static func _against(room: Dictionary, said: Dictionary, rng: RandomNumberGenerator) -> Array:
	var c: Vector3 = room["room_center"]
	var h: Vector3 = room["room_half"]
	var out := [0, 0, 0]
	for _k in 4000:
		var p := c + Vector3(rng.randf_range(-h.x, h.x), 0.0, rng.randf_range(-h.z, h.z))
		var far := c + Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU) * rng.randf_range(8.0, 70.0)
		if RoomSight.inside(room, far):
			continue
		for pair: Array in [[far, p], [p, far]]:           # looking in, and looking out
			var reach := _line(room, pair[0], pair[1])
			var hid := not RoomSight.may_see(said, pair[0], pair[1])
			out[0] += int(reach and hid)
			out[1] += int(hid and not reach)
			out[2] += int(reach)
	return out


func _run() -> void:
	await process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var missing := 0
	var hidden := 0
	var lines := 0
	var wrong := 0
	for out: Vector3 in [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT]:
		var half := Vector3(5.75, 3.25, 4.25) if out.x == 0.0 else Vector3(4.25, 3.25, 5.75)
		var r := _room(out, half)
		for two: bool in [false, true]:
			if two:
				var side := out.rotated(Vector3.UP, PI * 0.5).round()
				r["openings"] = [{"at": r["door"], "out": out, "width": 1.25}, {"at": (r["room_center"] as Vector3) + side * half, "out": side, "width": 2.0}]
			var got := _against(r, r, rng)
			missing += got[0]
			hidden += got[1]
			lines += got[2]
		r.erase("openings")
		wrong += int(_against(r, _room(-out, half), rng)[0])
	_ok("RS1", missing == 0 and lines > 200 and hidden > 5000, "%d lines reach a body, %d of them hidden; %d hidden behind walls" % [lines, missing, hidden])
	_ok("RS2", wrong > 0, "(planted) the door said to be in the other wall: %d bodies missing" % wrong)
	await _live()
	print("ROOM SIGHT: %d failed" % fails)
	quit(1 if fails > 0 else 0)


func _inside() -> Array:
	var out: Array = []
	for a: ValleyResidents.Agent in lv.ai_director.residents.agents:
		if a.drawn and a.rig != null and RoomSight.inside(lv.world.landscape.tavern_entry, a.pos):
			out.append(a)
	return out


func _put(p: Vector3) -> void:
	lv.player_actor.global_position = p
	lv.player_actor.velocity = Vector3.ZERO


## Walks him from the square through the door to the back of the hall. {missing: who a ray reached and who was not whole,
## reached, before: how many of those inside were not whole as he came within 3 m of the door}
func _walk_in(cam: Camera3D) -> Dictionary:
	var e: Dictionary = lv.world.landscape.tavern_entry
	var od: Vector3 = e["out_dir"]
	var side := od.rotated(Vector3.UP, PI * 0.5)
	var door: Vector3 = e["door"]
	var way: Array = [door + od * 30.0 + side * 18.0, door + od * 9.0 + side * 3.0, door + od * 1.5, door - od * 1.5, door - od * 6.0]
	var got := {"missing": [], "reached": 0, "before": -1}
	var space := lv.world.get_world_3d().direct_space_state
	for i in way.size() - 1:
		var a: Vector3 = way[i]
		var b: Vector3 = way[i + 1]
		var steps := maxi(int(a.distance_to(b) / 0.12), 1)            # 7 m/s at 60 a second: he runs
		for k in steps:
			var p := a.lerp(b, float(k) / steps)
			var in_hall := RoomSight.inside(e, p)
			p.y = float(e["floor_y"]) if in_hall else lv.world.ground_y_at(p.x, p.z)
			_put(p + Vector3.UP * 0.05)
			var fwd := (b - a).normalized()
			cam.look_at_from_position(p - fwd.rotated(Vector3.UP, sin(k * 0.08) * 1.2) * 3.4 + Vector3.UP * 2.1, p + Vector3.UP * 1.4 + fwd * 0.01)
			await process_frame
			if k < 25 and i == 0:
				continue                                           # he has only just been set down here
			for w: ValleyResidents.Agent in _inside():
				var whole: bool = w.rig.visible and w.rig.is_visible_in_tree() and float(w.rig.get("_here")) >= 1.0
				if i == 1 and k == steps - 1:
					got["before"] = maxi(int(got["before"]), 0) + int(not whole)
				if whole and i < 2:
					continue
				for eye: Vector3 in [p + Vector3.UP * EYE_M, cam.global_position]:
					var q := PhysicsRayQueryParameters3D.create(eye, w.rig.head_global(), 1)
					var hit := space.intersect_ray(q)
					if hit.is_empty() or (hit["position"] as Vector3).distance_to(w.rig.head_global()) < 0.4:
						got["reached"] += 1
						if not whole:
							(got["missing"] as Array).append("%s from %.0f m" % [w.key, eye.distance_to(w.pos)])
	return got


func _whole(a: ValleyResidents.Agent) -> bool:
	return a.rig.visible and float(a.rig.get("_here")) >= 1.0


func _through_walls(cam: Camera3D) -> void:
	var e: Dictionary = lv.world.landscape.tavern_entry
	var c: Vector3 = e["room_center"]
	var h: Vector3 = e["room_half"]
	var gone := []
	var n := 0
	for w: Vector3 in [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]:
		for _i in 40:
			_put(c + w * h * 0.8 + Vector3.UP * 0.05)
			cam.look_at_from_position(c + w * (h + Vector3.ONE * 2.5) + Vector3.UP * 2.0, c + Vector3.UP)
			await process_frame
			for a: ValleyResidents.Agent in _inside():
				n += 1
				if not _whole(a):
					gone.append(a.key)
	_ok("RS6", n > 0 and gone.is_empty(), "the eye behind each wall, he inside: %d looks at those within, not there: %s" % [n, gone.slice(0, 5)])


func _by_night(cam: Camera3D) -> void:
	var e: Dictionary = lv.world.landscape.tavern_entry
	var od: Vector3 = e["out_dir"]
	var space := lv.world.get_world_3d().direct_space_state
	var gone := []
	var reached := 0
	for k in 7:
		var p: Vector3 = (e["door"] as Vector3) + od.rotated(Vector3.UP, (k - 3) * 0.22) * 20.0
		p.y = lv.world.ground_y_at(p.x, p.z)
		for _i in 60:
			_put(p)
			cam.look_at_from_position(p + Vector3.UP * 1.7, (e["door"] as Vector3) + Vector3.UP * 1.2)
			await process_frame
		for a: ValleyResidents.Agent in _inside():
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, a.rig.head_global(), 1))
			if hit.is_empty() or (hit["position"] as Vector3).distance_to(a.rig.head_global()) < 0.4:
				reached += 1
				if not _whole(a):
					gone.append(a.key)
	_ok("RS7", reached > 0 and gone.is_empty(), "%s at night, 20 m off: %d reached through the door, not there: %s" % [lv.ai_director.clock.hhmm(), reached, gone.slice(0, 5)])


func _live() -> void:
	var j: Dictionary = await LJ.begin(self, "room_sight")
	lv = j.get("v") as LivingValley
	if lv == null or lv.world.landscape.tavern_entry.is_empty():
		_ok("RS3", false, "no valley with a hall: %s" % j)
		return
	if lv.ai_director == null or not lv.ai_director.residents.visuals:
		lv._mount_ai_stack(true)       # build the bodies too (headless boots without them)
	var d: AiDirector = lv.ai_director
	var cam := Camera3D.new()
	lv.add_child(cam)
	cam.make_current()
	d.set_hour(20.0)
	var e: Dictionary = lv.world.landscape.tavern_entry
	var sq: Vector3 = (e["door"] as Vector3) + (e["out_dir"] as Vector3) * -28.0 + (e["out_dir"] as Vector3).rotated(Vector3.UP, PI * 0.5) * 10.0
	sq.y = lv.world.ground_y_at(sq.x, sq.z)
	for _i in 240:
		_put(sq)
		cam.look_at_from_position(sq + Vector3(0.0, 2.0, 3.0), e["door"])
		await process_frame
	var folk := _inside()
	var shown := folk.filter(func(a: ValleyResidents.Agent) -> bool: return a.rig.visible)
	var at_it := folk.filter(func(a: ValleyResidents.Agent) -> bool: return a.phase == ValleyResidents.PH_AT and a.rig.position.is_equal_approx(a.pos))
	_ok("RS3", folk.size() >= 8 and shown.is_empty() and at_it.size() >= folk.size() - 2, "%d in the hall, %d of them drawn, %d at what they do; %d meshes in all" % [folk.size(), shown.size(), at_it.size(), d.drawn_mesh_count()])
	var front: Vector3 = (e["door"] as Vector3) + (e["out_dir"] as Vector3) * 20.0
	front.y = lv.world.ground_y_at(front.x, front.z)
	for _i in 60:
		_put(front)
		cam.look_at_from_position(front + Vector3.UP * 2.0, e["door"])
		await process_frame
	var line := _inside().filter(func(a: ValleyResidents.Agent) -> bool: return _line(e, front, a.pos))
	_ok("RS3", not line.is_empty() and line.all(func(a: ValleyResidents.Agent) -> bool: return a.rig.visible), "straight before the door, 20 m off: %d in line with it, all drawn" % line.size())
	var got: Dictionary = await _walk_in(cam)
	_ok("RS4", (got["missing"] as Array).is_empty() and int(got["reached"]) > 50 and int(got["before"]) == 0, "%d looks reach somebody inside, missing: %s; not there yet as he stands before the door: %d" % [got["reached"], (got["missing"] as Array).slice(0, 5), got["before"]])
	print("     from inside: %d meshes in all" % d.drawn_mesh_count())
	await _through_walls(cam)
	d.set_hour(22.0)
	await _by_night(cam)
	d.set_hour(20.0)
	for _i in 120:
		_put(sq)
		cam.global_position = sq + Vector3.UP * 2.0
		await process_frame
	var was := e.duplicate()
	e["door"] = (e["room_center"] as Vector3) * 2.0 - (e["door"] as Vector3)
	e["out_dir"] = -(e["out_dir"] as Vector3)
	e["openings"] = [{"at": e["door"], "out": e["out_dir"], "width": 1.25}]
	e["door"] = was["door"]
	e["out_dir"] = was["out_dir"]
	var said: Array = []
	# far enough for the walls to count, in line with the true door: a ray reaches them, the wrong rule hides them
	for back: float in [18.0, 22.0, 28.0]:
		var p: Vector3 = (e["door"] as Vector3) + (e["out_dir"] as Vector3) * back
		p.y = lv.world.ground_y_at(p.x, p.z)
		for _i in 60:
			_put(p)
			cam.look_at_from_position(p + Vector3.UP * 1.7, e["door"])
			await process_frame
		for w: ValleyResidents.Agent in _inside():
			if not w.rig.visible and _line(was, p, w.pos):
				said.append(w.key)
	_ok("RS5", not said.is_empty(), "(planted) the door said to be in the back wall, seen from straight before the true one: missing %s" % [said.slice(0, 5)])
	e.erase("openings")
	await LJ.finish(self, j)
