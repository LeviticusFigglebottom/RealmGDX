extends SceneTree
## Every dungeon mouth of the real country, as a player comes to it: he stands on the road, holds the forward key and only turns his
## head. Along the walk to the forecourt and down to the foot of the way in; there he presses the key and stands in that dungeon,
## presses it again and stands before the same mouth, and walks back to the road. Nothing but the forward key and the key.
##   W1  he gets there and back at every mouth, and is never held up for more than STUCK_S
##   W2  at the foot of the way in the prompt is there and the key takes him into this mouth's own dungeon
##   W4  the key there brings him out before the same mouth
##   W3  a wall set across the way in is told (the plant)
## SEED=2 another country (2 if none is said). REALM_COUNTRY=3 the country of that number. ONLY=ice_cave,crypt some kinds.
## AFAR=60 so many metres along the road first, at a run: the land before a mouth must be there when he comes (ID= one mouth).
## AGAIN=30 ID=entrance_site_3 walks the way to one mouth so many times, each time a little aside: for a stop that is not there every time.
##
## Run: godot --headless --path game --script res://world/region/tests/test_mouths_walked.gd      (four to eight minutes)

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const STUCK_S := 0.5
const WAIT_MS := 330000

var fails := 0
var checks := 0
var lv: LivingValley
var held := 0
var held_at := Vector3.ZERO
var _tmp_dirs: Array[String] = []
var waited := 0                         # ticks the world held him because the land was not there yet
var stops: Array[String] = []           # where he was stopped, by what, and how he got on


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	checks += 1
	fails += 0 if c else 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1700.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 1700 s")
		quit(2))
	_run.call_deferred()


func _tmp(tag: String) -> String:
	var p := OS.get_user_data_dir().path_join("mouths_walked_%d_%s" % [OS.get_process_id(), tag])
	DirAccess.make_dir_recursive_absolute(p)
	_tmp_dirs.append(p)
	return p


## By the forward key toward `to` until within `stop`, or he has come no nearer for three seconds; how far he is from it then.
func _go(to: Vector2, stop: float, secs := 30.0) -> float:
	var A := lv.player_actor
	Input.action_press(&"move_forward")
	var best := INF
	var since := 0
	var left := INF
	var t0 := Time.get_ticks_msec()
	for f in int(secs * 60.0):
		while lv.world.is_held(A) and Time.get_ticks_msec() - t0 < WAIT_MS:       # the land there is still coming: a wait, no stop
			waited += 1
			await physics_frame
		var p := A.global_position
		left = Vector2(to.x - p.x, to.y - p.z).length()
		if left <= stop:
			break
		if left < best - 0.05:
			best = left
			since = 0
		else:
			since += 1
			if since > held:
				held = since
				held_at = p
		if since > 180:
			break
		lv.player_ctrl.cam_yaw = atan2(-(to.x - p.x), -(to.y - p.z))
		await physics_frame
	Input.action_release(&"move_forward")
	for i in 8:
		await physics_frame
	return left


func _stand(p: Vector2) -> bool:
	var vw: ValleyWorld = lv.world
	vw.teleport_player(lv.player_actor, Vector3(p.x, vw.ground_y_at(p.x, p.y) + 0.4, p.y))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < WAIT_MS and vw.is_held(lv.player_actor):
		await physics_frame
	for i in 40:
		await physics_frame
	return not vw.is_held(lv.player_actor)


## What stands before him on the way to `to`: the heights at which a ray meets something, and what; then the ground ahead, every
## quarter metre.
func _before(to: Vector2) -> String:
	var A := lv.player_actor
	var p := A.global_position
	var d := (to - Vector2(p.x, p.z)).normalized()
	var space := A.get_world_3d().direct_space_state
	var out: Array[String] = []
	for h: float in [0.1, 0.3, 0.5, 0.9, 1.3, 1.7]:
		var from := p + Vector3(0, h, 0)
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(d.x, 0, d.y) * 1.2, A.collision_mask, [A.get_rid()])
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			out.append("%.1f up: %s at %.2f m" % [h, String((hit["collider"] as Node).get_path()).right(60), (hit["position"] as Vector3).distance_to(from)])
	var line: Array[String] = []
	for k in 9:
		var g := p + Vector3(d.x, 0, d.y) * 0.25 * float(k)
		var r2 := space.intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3(0, 1.7, 0), g - Vector3(0, 2.5, 0), A.collision_mask, [A.get_rid()]))
		line.append("%.2f" % ((r2["position"] as Vector3).y - p.y) if not r2.is_empty() else "none")
	var body := PhysicsShapeQueryParameters3D.new()             # his whole width, a hand above the ground, a hand further on
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.6
	body.shape = cap
	body.transform = Transform3D(Basis.IDENTITY, p + Vector3(d.x * 0.3, 1.0, d.y * 0.3))
	body.collision_mask = A.collision_mask
	body.exclude = [A.get_rid()]
	for hit2: Dictionary in space.intersect_shape(body, 6):
		var who := hit2["collider"] as Node3D
		out.append("touches %s at %s" % [String(who.get_path()).right(70), who.global_position.snappedf(0.1)])
	out.append("speed %.2f, held %s, fight '%s', health %s, on floor %s" % [A.velocity.length(), lv.world.is_held(A), ValleyKeyGate.fight_on(lv), A.get("health"), A.is_on_floor()])
	return "; before him: %s; ground ahead: %s" % [", ".join(out) if not out.is_empty() else "nothing", " ".join(line)]


## He is stopped: what a man does then. A step to the left, one to the right, a jump, each time on again; how far he is from `to` then.
func _round(to: Vector2, stop: float, where: String) -> float:
	var what := "%s, at %s%s" % [where, lv.player_actor.global_position.snappedf(0.01), _before(to)]
	var left := INF
	for a: StringName in [&"move_left", &"move_right", &"jump"]:
		Input.action_press(a)
		if a == &"jump":
			Input.action_press(&"move_forward")
		for i in (6 if a == &"jump" else 42):
			await physics_frame
		Input.action_release(a)
		left = await _go(to, stop)
		if left <= 0.75:
			stops.append("%s; he got on by %s" % [what, a])
			return left
	stops.append("%s; neither a step aside nor a jump helped" % what)
	return left


func _key() -> void:
	for down: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = &"interact"
		ev.pressed = down
		ev.strength = 1.0 if down else 0.0
		Input.parse_input_event(ev)
		for i in 4:
			await physics_frame


## Until the card before a door is gone and he stands free.
func _through(inside: bool) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000:
		await physics_frame
		if lv._in_dungeon == inside and not SiteDescent.is_waiting(lv) and not lv.world.is_held(lv.player_actor):
			break
	for i in 20:
		await physics_frame
	return lv._in_dungeon == inside


## In by the key and out by the key: "" or what went wrong.
func _door(e: Dictionary) -> String:
	var said := lv.interact_prompt()
	if String(lv.interact_target().get("kind", "")) != "dungeon_mouth" or said == "":
		return "KEY at the foot of the way there is nothing to press ('%s')" % said
	await _key()
	if not await _through(true):
		return "KEY the key ('%s') does not take him in" % said
	var slot := ValleyWorld.dungeon_slot_at(lv.player_actor.global_position)
	if slot != int(e["slot"]):
		return "KEY he stands in dungeon %d, this mouth's is %d" % [slot, int(e["slot"])]
	await _key()
	if not await _through(false):
		return "KEY inside, where he came in, the key does not bring him out ('%s')" % lv.interact_prompt()
	var p := lv.player_actor.global_position
	var off := Vector2(p.x, p.z).distance_to(e["mouth"])
	return "" if off < 1.5 else "KEY he comes out %.1f m from this mouth" % off


## The way of one mouth, walked: "" or what stopped him.
func _walk(e: Dictionary, way: Array[Vector2], by_key := true) -> String:
	held = 0
	waited = 0
	stops.clear()
	if not await _stand(way[0]):
		return "the land never came"
	var home := lv.player_actor.global_position
	for k in range(1, way.size()):
		var left := await _go(way[k], 0.45 if k == way.size() - 1 else 0.7)
		if left > 0.75:
			left = await _round(way[k], 0.45 if k == way.size() - 1 else 0.7, "in, point %d of %d" % [k, way.size() - 1])
		if left > 0.75:
			return "in: %.2f m short of point %d of %d, at %s" % [left, k, way.size() - 1, lv.player_actor.global_position.snappedf(0.01)] + _before(way[k])
	if e.has("door"):
		var door: Vector3 = e["door"]
		if absf(lv.player_actor.global_position.y - door.y) > 0.6:
			return "in: he stands at %.2f, the foot of the way is at %.2f" % [lv.player_actor.global_position.y, door.y]
	var foot := lv.player_actor.global_position
	var door_said := await _door(e) if by_key else ""
	if door_said != "":
		if lv._in_dungeon:
			lv.action_toggle_dungeon()                 # out of the way of the next mouth
			await _through(false)
		return door_said
	if by_key:                                        # he comes out above; the stair up is walked too
		await _go(Vector2(foot.x, foot.z), 0.5)
	for k in range(way.size() - 2, -1, -1):
		var left := await _go(way[k], 0.7)
		if left > 0.75:
			left = await _round(way[k], 0.7, "out, point %d" % k)
		if left > 0.75:
			return "out: %.2f m short of point %d, at %s" % [left, k, lv.player_actor.global_position.snappedf(0.01)] + _before(way[k])
	if absf(lv.player_actor.global_position.y - home.y) > 1.0:
		return "out: he stands %.2f m off the height he began at" % (lv.player_actor.global_position.y - home.y)
	return ""


## From `m` metres up the road to the head of the way, at a run: "" or how long the world held him for land that was not there.
func _afar(d: RegionDesign, head: Vector2, m: float) -> String:
	var best := -1
	var far := INF
	for i in d._sax.size():
		var q := Geometry2D.get_closest_point_to_segment(head, Vector2(d._sax[i], d._saz[i]), Vector2(d._sbx[i], d._sbz[i]))
		if q.distance_to(head) < far:
			far = q.distance_to(head)
			best = i
	if best < 0:
		return "no road"
	var line: Array[Vector2] = [head]
	for step: int in [1, -1]:                          # to that side of it which goes far enough
		line = [head]
		var got := 0.0
		var i := best
		while i >= 0 and i < d._sax.size() and got < m:
			var to := Vector2(d._sbx[i], d._sbz[i]) if step > 0 else Vector2(d._sax[i], d._saz[i])
			var from := Vector2(d._sax[i], d._saz[i]) if step > 0 else Vector2(d._sbx[i], d._sbz[i])
			if i != best and from.distance_to(line[-1]) > 1.0:
				break                                  # another road begins
			got += to.distance_to(line[-1])
			line.append(to)
			i += step
		if got >= m:
			break
	if not await _stand(line[-1]):
		return "the land up the road never came"
	waited = 0
	held = 0
	var run := 0.0
	Input.action_press(&"sprint")
	for k in range(line.size() - 2, -1, -1):
		run += line[k].distance_to(line[k + 1])
		if await _go(line[k], 1.2) > 1.5:
			Input.action_release(&"sprint")
			return "stopped on the road at %s%s" % [lv.player_actor.global_position.snappedf(0.1), _before(line[k])]
	Input.action_release(&"sprint")
	print("     %.0f m at a run to the head of the way, held up %.2f s at %s, %.2f s until the land was there" % [run, held / 60.0, held_at.snappedf(0.01), waited / 60.0])
	return "" if waited == 0 else "the land was not there for %.2f s" % (waited / 60.0)


## One way in many times over: how often he was stopped, where, by what, and how he got on.
func _again(e: Dictionary, way: Array[Vector2], n: int) -> void:
	var stopped := 0
	var shut := 0
	var slow := 0
	var side := (way[1] - way[0]).normalized().orthogonal()
	await _stand(way[0])
	for t in n:
		stops.clear()
		held = 0
		lv.world.teleport_player(lv.player_actor, Vector3(way[0].x, lv.world.ground_y_at(way[0].x, way[0].y) + 0.3, way[0].y) + Vector3(side.x, 0, side.y) * (float(t % 9) - 4.0) * 0.1)
		for i in 12 + t % 5:
			await physics_frame
		for k in range(1, way.size()):
			if await _go(way[k], 0.6) > 0.75 and await _round(way[k], 0.6, "try %d, point %d" % [t, k]) > 0.75:
				shut += 1
				break
		stopped += 1 if not stops.is_empty() else 0
		slow += 1 if held > 30 else 0
		if held > 15 or not stops.is_empty():
			print("     try %d: held up %.2f s at %s %s" % [t, held / 60.0, held_at.snappedf(0.01), " | ".join(stops)])
	print("AGAIN %s %s: %d walks, %d held over half a second, %d stopped, %d of them for good" % [e["poi"], e["id"], n, slow, stopped, shut])


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var sd := int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 2
	var only := OS.get_environment("ONLY").split(",", false)
	lv = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = sd
	lv.autosave_root = _tmp("saves")
	lv.prefs_dir = _tmp("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = _tmp("quick").path_join("quick.rlmsav")
	root.add_child(lv)
	for _i in 6:
		await physics_frame
	var vw: ValleyWorld = lv.world
	vw.arrival_timeout_s = 300.0
	var d: RegionDesign = vw.region.design
	print("--- seed %d, the country of number %d, %d mouths" % [sd, d.country_rev, d.entrances.size()])
	var reached := 0
	var prompts := 0
	var worst := 0
	var n := 0
	var said: Array[String] = []
	var last: Array = []
	for e: Dictionary in d.entrances:
		if not only.is_empty() and not only.has(String(e["poi"])):
			continue
		n += 1
		var way: Array[Vector2] = []
		for st: Dictionary in d.sites:
			if String(st["id"]) == String(e["id"]):
				var pads: PackedFloat64Array = st["pads"]
				for p in range(0, pads.size(), 8):               # the walk's discs, from the road on; every third is enough, or every one where it turns
					if is_equal_approx(pads[p + 2], RegionSites.TRACK_R) and (d.country_rev >= RegionSites.MOUTHS_LIE or (p / 8) % 3 == 0):
						way.append(Vector2(pads[p], pads[p + 1]))
		var m: Vector2 = e["mouth"]
		if way.is_empty():
			way.append(m + (e["out"] as Vector2) * 5.0)
		way.append(m)
		if e.has("door"):
			way.append(Vector2((e["door"] as Vector3).x, (e["door"] as Vector3).z))
		if OS.get_environment("AFAR") != "":
			if String(e["id"]).ends_with(OS.get_environment("ID")):
				var far := await _afar(d, way[0], float(OS.get_environment("AFAR")))
				for k in range(1, way.size()):
					if await _go(way[k], 0.6) > 0.75:
						far += " stopped before point %d" % k
						break
				print("AFAR %s %s: %s" % [e["poi"], e["id"], "in, no wait" if far == "" and waited == 0 else far + " (%.2f s waited in all)" % (waited / 60.0)])
			continue
		if OS.get_environment("AGAIN") != "":
			if String(e["id"]).ends_with(OS.get_environment("ID")):
				await _again(e, way, int(OS.get_environment("AGAIN")))
			continue
		var why := await _walk(e, way)
		reached += 1 if why == "" or why.begins_with("KEY") else 0
		prompts += 1 if why == "" else 0
		if why != "":
			said.append("%s %s: %s" % [e["poi"], e["id"], why])
		if held > worst:
			worst = held
		last = [e, way]
		print("     %s %s: %s; longest held up %.2f s%s" % [e["poi"], e["id"], "walked" if why == "" else why, held / 60.0, " at %s" % held_at.snappedf(0.01) if held > 12 else ""] + ("; %.1f s until the land was there" % (waited / 60.0) if waited > 0 else ""))
		for st2: String in stops:
			print("       stopped %s" % st2)
	if OS.get_environment("AGAIN") != "" or OS.get_environment("AFAR") != "":
		quit(0)
		return
	_ok(n > 0 and reached == n, "W1 %d of %d mouths walked in and out by the forward key%s" % [reached, n, "" if said.is_empty() else ": " + " | ".join(said)])
	_ok(worst <= int(STUCK_S * 60.0), "W1 never held up more than %.2f s" % (worst / 60.0))
	_ok(prompts == n, "W2 W4 at the foot of %d of %d there is a prompt, the key takes him into that dungeon and out before the same mouth" % [prompts, n])
	if not last.is_empty():
		var m2: Vector2 = last[0]["mouth"]
		var wall := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(16, 8, 16)
		cs.shape = bx
		wall.add_child(cs)
		lv.add_child(wall)
		wall.global_position = Vector3(m2.x, vw.ground_y_at(m2.x, m2.y), m2.y)
		var shut: Array[Vector2] = [m2 + (last[0]["out"] as Vector2) * 11.0, m2]
		_ok(await _walk(last[0], shut, false) != "", "W3 the plant: a wall across the way is told")
	for t: String in _tmp_dirs:
		OS.move_to_trash(t)
	print("MOUTHS WALKED: %s (%d checks, %d failed)" % ["PASS" if fails == 0 else "FAILED", checks, fails])
	quit(0 if fails == 0 else 1)
