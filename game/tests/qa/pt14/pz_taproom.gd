extends SceneTree
## QA, the lead's letter of 30 December: the Flagon's taproom by keys at evening, the room alone (no valley; about a minute): from the door to the
## bar, the hearth, up the stair and down, W held along a way a person sees (0.1 m grid, a body's width, over what is lower than a step);
## CAUGHT: half a second under 0.15 m/s with W down: on what, and how high it stands. Then the sit key by two tables, up again, walks; and one
## swing beside a laid table: does the blade stop on what lies on it? He goes round the guests.
var a: RigActor
var sc: Node
var pc: PlayerController
var caught := 0
var no: Array[RID] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func key(k: int, on: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k as Key
	e.physical_keycode = k as Key
	e.pressed = on
	Input.parse_input_event(e)


func ph(n: int) -> void:
	for _i in n:
		await physics_frame


func free_at(q: Vector3) -> bool:
	var cap := CapsuleShape3D.new()
	cap.radius = RigActor.RADIUS + 0.03
	cap.height = 1.3
	var qp := PhysicsShapeQueryParameters3D.new()
	qp.shape = cap
	qp.collision_mask = 1
	qp.exclude = no
	qp.transform = Transform3D(Basis.IDENTITY, q + Vector3(0, 0.27 + 0.65, 0))
	for id: int in sc.bubble.npcs:                                          # round whoever sits or stands there
		var n: RigActor = sc.bubble.npcs[id]
		if n.is_present() and absf(n.global_position.y - q.y) < 1.5 and Vector2(n.global_position.x - q.x, n.global_position.z - q.z).length() < 0.62:
			return false
	if a.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 0.4, 0), q - Vector3(0, 0.4, 0), 1, no)).is_empty():
		return false                                                          # (no floor there: the cellar's hatch)
	return a.get_world_3d().direct_space_state.intersect_shape(qp, 1).is_empty()


func way(at: Vector3, stop: float) -> Array[Vector3]:
	var o := a.global_position
	var was := {Vector2i.ZERO: Vector2i.ZERO}
	var line: Array[Vector2i] = [Vector2i.ZERO]
	var i := 0
	var end := Vector2i.ZERO
	var near := INF
	while i < line.size() and i < 30000:
		var c := line[i]
		i += 1
		var d := Vector2(o.x + c.x * 0.1 - at.x, o.z + c.y * 0.1 - at.z).length()
		if d < near:
			near = d
			end = c
		if d < stop:
			break
		for n: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var k := c + n
			if not was.has(k) and free_at(o + Vector3(k.x * 0.1, 0, k.y * 0.1)):
				was[k] = c
				line.append(k)
	var out: Array[Vector3] = []
	while end != Vector2i.ZERO:
		out.push_front(o + Vector3(end.x * 0.1, 0, end.y * 0.1))
		end = was[end]
	return out


func on_what(d: Vector3) -> String:
	var out: Array = []
	for h: float in [0.05, 0.15, 0.27, 0.45, 0.8, 1.2]:
		var from := a.global_position + Vector3(0, h, 0)
		var hit := a.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + d.normalized() * 0.7, 1, no))
		if not hit.is_empty():
			out.append("%.2f m high: %s at %.2f" % [h, (hit.collider as Node).name, from.distance_to(hit.position)])
	return "nothing before him" if out.is_empty() else "; ".join(out)


## What his body touches this tick: thing, height over his feet, which way it leans.
func touches() -> String:
	var out: Array = []
	for i in a.get_slide_collision_count():
		var c := a.get_slide_collision(i)
		if c.get_normal().y < 0.7:
			var co := c.get_collider() as Node
			out.append("%s %.2f m up, normal %s" % [co.name if co != null else "?", c.get_position().y - a.global_position.y, str(c.get_normal().snappedf(0.1))])
	return " touches " + str(out)


## Out of where he is by keys: eight ways by W, then each with a jump. The furthest he comes and how high.
func gets_out() -> String:
	var o := a.global_position
	var best := 0.0
	var hi := 0.0
	for jump: bool in [false, true]:
		for d in 8:
			pc.cam_yaw = d * PI / 4.0
			key(KEY_W, true)
			await ph(12)
			if jump:
				key(KEY_SPACE, true)
				await ph(4)
				key(KEY_SPACE, false)
			await ph(60)
			key(KEY_W, false)
			best = maxf(best, Vector2(a.global_position.x - o.x, a.global_position.z - o.z).length())
			hi = maxf(hi, a.global_position.y - o.y)
			if best > 2.5 and a.global_position.y > 2.8:
				return "OUT by %s%d eighths: %.1f m off, %.1f m up" % ["a jump, " if jump else "", d, best, hi]
	return "NOT OUT: %.1f m at the most, %.1f m up, at %s" % [best, hi, str(a.global_position.snappedf(0.1))]


func walk(name_: String, pts: Array[Vector3]) -> void:
	var from := a.global_position
	var k := 0
	var t := 0
	var still := 0
	var here := 0
	var last := from
	key(KEY_W, true)
	while k < pts.size() and t < 60 * 25 and here < 4:
		for j in range(mini(k + 8, pts.size() - 1), k - 1, -1):                 # the furthest point of the way he has come by
			if Vector2(pts[j].x - a.global_position.x, pts[j].z - a.global_position.z).length() < 0.3:
				k = j + 1
				break
		if k >= pts.size():
			break
		var to := pts[mini(k + 2, pts.size() - 1)] - a.global_position
		pc.cam_yaw = atan2(-to.x, -to.z)
		await physics_frame
		t += 1
		still += 1
		if still < 30:
			continue
		var gone := last.distance_to(a.global_position)          # in half a second (he may tremble where he is held)
		last = a.global_position
		still = 0
		if gone < 0.12:
			here += 1
			caught += 1
			print("[tap] %s: CAUGHT at %s, his way goes on to %s: %s   <<<<<" % [name_, str(a.global_position.snappedf(0.01)), str(pts[mini(k + 2, pts.size() - 1)].snappedf(0.01)), on_what(to * Vector3(1, 0, 1)) + touches()])
			k += 2
	key(KEY_W, false)
	await ph(15)
	print("[tap] %s: %s, %.1f m in %.1f s, now at %s" % [name_, "there" if k >= pts.size() else "NOT THERE, %d of %d" % [k, pts.size()], from.distance_to(a.global_position), t / 60.0, str(a.global_position.snappedf(0.1))])


func _run() -> void:
	sc = (load("res://scenes/inn/inn_evening.tscn") as PackedScene).instantiate()
	root.add_child(sc)
	for _i in 900:
		await process_frame
		if sc.get("pc") != null and sc.pc.actor != null and sc.bubble != null and not sc.bubble.npcs.is_empty():
			break
	await ph(150)
	pc = sc.pc
	a = pc.actor
	no.append(a.get_rid())
	for id: int in sc.bubble.npcs:
		var n: RigActor = sc.bubble.npcs[id]
		no.append(n.get_rid())
		if Array(OS.get_cmdline_user_args()).has("people=0"):
			n.collision_layer = 0
	var st: Dictionary = sc.hearth_activities.call(&"get_station_positions")
	var marta: RigActor = sc.bubble.npcs.get(sc.bubble.store.person_by_key(&"marta"))
	print("[tap] he stands at %s; input %s" % [str(a.global_position.snappedf(0.1)), pc.input_enabled])
	var door := a.global_position
	await walk("door to bar", way(marta.global_position, 2.2))
	if a.global_position.y < 2.5:
		print("[tap] HE HAS FALLEN %.1f m behind the bar, at %s; by keys: %s" % [3.0 - a.global_position.y, str(a.global_position.snappedf(0.01)), await gets_out()])
	if a.global_position.y < 2.5:
		a.global_position = door                                              # HARNESS
		await ph(20)
	await walk("bar to hearth", way(st["taproom_hearth"], 0.8))
	var foot: Vector3 = sc.hearth_activities.call(&"_voxel_to_world", sc.STAIR_FOOT_V)
	var top: Vector3 = sc.hearth_activities.call(&"_voxel_to_world", sc.STAIR_TOP_V)
	await walk("hearth to stair", way(foot, 0.4))
	var up: Array[Vector3] = []
	for i in 21:
		up.append(foot.lerp(top, i / 20.0))
	var y0 := a.global_position.y
	await walk("up the stair", up)
	print("[tap] %.1f m higher" % (a.global_position.y - y0))
	up.reverse()
	await walk("down the stair", up)
	await walk("stair to dice", way(st["knucklebones_table"], 0.9))
	# two tables: beside a seated guest's bench he presses the sit key
	var sat := 0
	var used: Array[Vector3] = []
	for id: int in sc.bubble.npcs:
		var n: RigActor = sc.bubble.npcs[id]
		if sat >= 2 or n.sitting == &"" or used.any(func(u: Vector3) -> bool: return u.distance_to(n.global_position) < 2.5):
			continue
		used.append(n.global_position)
		sat += 1
		await walk("to %s's table" % sc.bubble.store.first_name(id), way(n.global_position, 1.0))
		key(KEY_X, true)
		await ph(4)
		key(KEY_X, false)
		await ph(130)
		print("[tap]   the sit key: sitting '%s', on a bench %s, %.2f m over the floor, %.1f m from the guest; prompt '%s'" % [a.sitting, a.bench != null, a.global_position.y - door.y, a.global_position.distance_to(n.global_position), sc.hud.prompt_text()])
		var f := a.global_position
		pc.cam_yaw += PI
		key(KEY_W, true)
		await ph(110)
		key(KEY_W, false)
		await ph(10)
		print("[tap]   up again by W: sitting '%s', %.2f m gone%s" % [a.sitting, f.distance_to(a.global_position), "   <<<<< HELD" if f.distance_to(a.global_position) < 0.3 else ""])
		caught += int(f.distance_to(a.global_position) < 0.3)
	# one blow beside a laid table, toward it at a slant
	var t0 := a.global_position
	for turn in 4:
		pc.cam_yaw = turn * PI / 2.0
		await ph(12)
		a.vitals.stamina = 100.0
		var s0 := a.fsm.swing_id
		var tip0 := (a._segment()[1] as Vector3)
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = true
		Input.parse_input_event(mb)
		await ph(6)
		mb = mb.duplicate()
		mb.pressed = false
		Input.parse_input_event(mb)
		var states := {}
		var far := 0.0
		for _i in 55:
			await physics_frame
			states[a.fsm.state] = int(states.get(a.fsm.state, 0)) + 1
			far = maxf(far, tip0.distance_to(a._segment()[1]))
		print("[tap] a blow to the %s: swings +%d, the tip went %.2f m, ticks by state %s, before him %s" % [["north", "west", "south", "east"][turn], a.fsm.swing_id - s0, far, str(states), on_what(Vector3(-sin(pc.cam_yaw), 0, -cos(pc.cam_yaw)))])
	print("[tap] caught %d times; he was moved %.2f m by the blows" % [caught, t0.distance_to(a.global_position)])
	quit(0)
