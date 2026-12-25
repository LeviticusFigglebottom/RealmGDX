extends SceneTree
## Every dungeon mouth of the real country, as a player comes to it: he stands on the road, holds the forward key and only turns his
## head. Along the walk to the forecourt, down to the foot of the way in, where the prompt must name the mouth, and out again.
##   W1  he gets there and back at every mouth, and is never held up for more than STUCK_S
##   W2  at the foot of the way in the key's pick is this mouth
##   W3  a wall set across the way in is told (the plant)
## SEED=2 another country (2 if none is said). REALM_COUNTRY=3 the country of that number. ONLY=ice_cave,crypt some kinds.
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
	var p := OS.get_user_data_dir().path_join("mouths_walked_" + tag)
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
	for f in int(secs * 60.0):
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


## The way of one mouth, walked: "" or what stopped him.
func _walk(e: Dictionary, way: Array[Vector2]) -> String:
	held = 0
	if not await _stand(way[0]):
		return "the land never came"
	var home := lv.player_actor.global_position
	for k in range(1, way.size()):
		var left := await _go(way[k], 0.45 if k == way.size() - 1 else 0.7)
		if left > 0.75:
			return "in: %.2f m short of point %d of %d, at %s" % [left, k, way.size() - 1, lv.player_actor.global_position.snappedf(0.01)]
	if e.has("door"):
		var door: Vector3 = e["door"]
		if absf(lv.player_actor.global_position.y - door.y) > 0.6:
			return "in: he stands at %.2f, the foot of the way is at %.2f" % [lv.player_actor.global_position.y, door.y]
	var t := lv.interact_target()
	if String(t.get("kind", "")) != "dungeon_mouth":
		return "PROMPT at the foot of the way the key picks '%s'" % [t.get("kind", "nothing")]
	for k in range(way.size() - 2, -1, -1):
		var left := await _go(way[k], 0.7)
		if left > 0.75:
			return "out: %.2f m short of point %d, at %s" % [left, k, lv.player_actor.global_position.snappedf(0.01)]
	if absf(lv.player_actor.global_position.y - home.y) > 1.0:
		return "out: he stands %.2f m off the height he began at" % (lv.player_actor.global_position.y - home.y)
	return ""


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
				for p in range(0, pads.size(), 8):               # the walk's discs, from the road on; every third is enough
					if is_equal_approx(pads[p + 2], RegionSites.TRACK_R) and (p / 8) % 3 == 0:
						way.append(Vector2(pads[p], pads[p + 1]))
		var m: Vector2 = e["mouth"]
		if way.is_empty():
			way.append(m + (e["out"] as Vector2) * 5.0)
		way.append(m)
		if e.has("door"):
			way.append(Vector2((e["door"] as Vector3).x, (e["door"] as Vector3).z))
		var why := await _walk(e, way)
		reached += 1 if why == "" or why.begins_with("PROMPT") else 0
		prompts += 1 if why == "" else 0
		if why != "":
			said.append("%s %s: %s" % [e["poi"], e["id"], why])
		if held > worst:
			worst = held
		last = [e, way]
		print("     %s %s: %s; longest held up %.2f s%s" % [e["poi"], e["id"], "walked" if why == "" else why, held / 60.0, " at %s" % held_at.snappedf(0.01) if held > 12 else ""])
	_ok(n > 0 and reached == n, "W1 %d of %d mouths walked in and out by the forward key%s" % [reached, n, "" if said.is_empty() else ": " + " | ".join(said)])
	_ok(worst <= int(STUCK_S * 60.0), "W1 never held up more than %.2f s" % (worst / 60.0))
	_ok(prompts == n, "W2 at the foot of %d of %d the key picks the mouth" % [prompts, n])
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
		_ok(await _walk(last[0], shut) != "", "W3 the plant: a wall across the way is told")
	for t: String in _tmp_dirs:
		OS.move_to_trash(t)
	print("MOUTHS WALKED: %s (%d checks, %d failed)" % ["PASS" if fails == 0 else "FAILED", checks, fails])
	quit(0 if fails == 0 else 1)
