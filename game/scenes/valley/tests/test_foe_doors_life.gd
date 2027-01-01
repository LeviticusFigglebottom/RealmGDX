extends SceneTree
## Somebody is in the house with him, and then he falls, saves and loads, or goes up where no blade reaches: nobody stays shut in, nobody is
## left in a wall. In the room at the foot of the tower in the crag's camp.
##   FL1  one or two come in to him and he falls there: when he is up again and half a minute has gone nobody is in the house any more,
##        and no step of theirs led through a wall
##   FL2  he saves with somebody in there, loads, and goes off: nobody is left in the house or in its walls
##   FL3  he is up on a loft in there: nobody goes round below him for ever; they say so and draw off
##   FL4  planted: their way out taken from them (DoorWay off the moment he falls): somebody is still in there, or goes through a wall
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_foe_doors_life.gd

var _p := 0
var _f := 0
var lv: LivingValley
var a: RigActor
var at := Vector3.ZERO
var way: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(ok: bool, what: String) -> void:
	_p += int(ok)
	_f += int(not ok)
	print("  [%s] %s" % ["PASS" if ok else "FAIL", what])


func _both(n: int) -> void:
	for _i in n:
		await process_frame
		await physics_frame


## Sets them on him from before the door and lets `secs` go by. {inside, hurt, near, first, calls, struck, round, left (s, -1: never), again}
func _siege(who: Array, secs: float, stays_in := true) -> Dictionary:
	var ce := lv.combat_encounters
	var out: Vector2 = ((way[0] as Vector2) - (way[1] as Vector2)).normalized()
	var got := {"inside": 0, "hurt": 0.0, "near": 0, "calls": ce.called_out, "struck": ce.boards_struck, "round": 0, "left": -1.0, "again": 0, "close": INF}
	for k in who.size():
		var f: Dictionary = who[k]
		var q: Vector2 = (way[0] as Vector2) + out.rotated((k - 1) * 0.5) * 6.0
		f["pos"] = Vector3(q.x, lv.world.stand_y_at(q.x, q.y), q.y)
		f["home_pos"] = f["pos"]
		f["hp"] = float(f["max_hp"])
		f["is_up"] = false
		f["aggro"] = true
		f["state"] = "circle" if f.has("role") else "chase"
		f["cooldown_t"] = 0.5
		for key: String in ["let_be", "through", "door_shut", "no_way_t", "waits"]:
			f.erase(key)
		ce._release_tokens(String(f["id"]))
	if who[0].has("role"):
		ce._wolf_home = at
		ce._wolf_den = at
	lv.world.teleport_player(a, at)
	await _both(20)
	for i in int(secs * 60.0):
		a.vitals.reset()
		if stays_in and a.global_position.distance_to(at) > 0.4:
			a.global_position = at
		await _both(1)
		got.hurt += a.vitals.max_hp - a.vitals.hp
		var busy := 0
		for f: Dictionary in who:
			var p := Vector2(f["pos"].x, f["pos"].z)
			got.inside += int(DoorWay._in(box, p))
			got.near += int(bool(f.get("first", false)) and p.distance_to(way[0]) < 1.0)
			busy += int(bool(f["aggro"]))
			for o: Dictionary in who:
				if o != f and i > 300 and bool(o["aggro"]) and bool(f["aggro"]):
					got.close = minf(got.close, p.distance_to(Vector2(o["pos"].x, o["pos"].z)))
		if busy == 0 and got.left < 0.0:
			got.left = i / 60.0
		elif got.left >= 0.0:
			got.again += int(busy > 0)
	got.calls = ce.called_out - got.calls
	got.struck = ce.boards_struck - got.struck
	print("    ", got)
	return got


var box: Dictionary = {}


## Until `n` of them are in there with him, at the most 20 s.
func _till_in(men: Array, n: int) -> bool:
	await _siege(men, 0.1)
	for i in 1200:
		a.vitals.reset()
		if a.global_position.distance_to(at) > 0.4:
			a.global_position = at
		await _both(1)
		if _in_there(men) >= n:
			return true
	return false


func _in_there(men: Array) -> int:
	return men.filter(func(f: Dictionary) -> bool: return DoorWay._in(box, Vector2(f["pos"].x, f["pos"].z))).size()


## `secs` go by; steps of theirs that led through a wall.
func _watch(men: Array, secs: float) -> int:
	var sp := lv.world.get_world_3d().direct_space_state
	var was := {}
	var bad := 0
	for i in int(secs * 60.0):
		await _both(1)
		for f: Dictionary in men:
			var p: Vector3 = f["pos"] + Vector3(0, 1.2, 0)
			var w: Vector3 = was.get(f["id"], p)
			if w.distance_to(p) > 0.005 and w.distance_to(p) < 1.0 and not sp.intersect_ray(PhysicsRayQueryParameters3D.create(w, p, HitSweeper.WORLD_LAYER)).is_empty():
				bad += 1
			was[f["id"]] = p
	return bad


## He falls in there; [seconds until he is up again (-1: never), steps through a wall till half a minute after].
func _falls(men: Array) -> Array:
	lv.defeat_behind_fade = false
	lv._down_info = {"victor_kind": &"bandit"}
	a._down()
	var up := -1.0
	for i in 3600:
		await _both(1)
		if not a.is_down() and i > 5:
			up = i / 60.0
			break
	lv.world.teleport_player(a, lv.combat_encounters._bandit_home + Vector3(70.0, 0.5, 0.0))
	return [up, await _watch(men, 30.0)]


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var d := OS.get_user_data_dir().path_join("foe_doors_life")
	DirAccess.make_dir_recursive_absolute(d)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = d.path_join("s")
	lv.prefs_dir = d.path_join("p")
	lv.quick_save_base = d.path_join("quick.rlmsav")
	lv.enable_autosave = false
	root.add_child(lv)
	await _both(40)
	a = lv.player_actor
	var ce := lv.combat_encounters
	lv.ai_director.set_hour(13.0)
	var men: Array = ce._fighters.filter(func(f: Dictionary) -> bool: return String(f["kind"]) == "bandit")
	lv.world.teleport_player(a, ce._bandit_home + Vector3(1.0, 0.5, -1.0))
	var t0 := Time.get_ticks_msec()
	while lv.world.is_held(a) and Time.get_ticks_msec() - t0 < 240000:
		await process_frame
	await _both(60)
	at = a.global_position
	var h2 := Vector2(at.x, at.z)
	var n := WalkRound.walls(h2)
	var b := n.box_index_at(h2, 0.0)
	_ok(men.size() == 3 and b >= 0, "three outlaws, and he stands in the tower")
	box = n.boxes[b]
	way = DoorWay.way_in(lv.world.get_world_3d().direct_space_state, n, b, at, ce.sim_time)
	_ok(way.size() == 2, "its arch is found: %s" % [way])
	if way.size() != 2:
		quit(1)
		return
	var came := await _till_in(men, 1)
	var fell := await _falls(men)
	_ok(came and float(fell[0]) > 0.0 and int(fell[1]) == 0 and _in_there(men) == 0, "FL1 he fell with them in there (%s), was up after %.1f s: %d still inside, %d steps through a wall" % [came, fell[0], _in_there(men), fell[1]])
	lv._revive_grace_t = 0.0
	lv.world.teleport_player(a, at)
	await _both(60)
	came = await _till_in(men, 1)
	var saved := bool(lv.action_quick_save(true).get("ok", false))
	var loaded := bool(lv.action_quick_load(true).get("ok", false))
	await _both(60)
	a = lv.player_actor
	men = lv.combat_encounters._fighters.filter(func(f: Dictionary) -> bool: return String(f["kind"]) == "bandit")
	var stands := a.global_position.distance_to(at)
	var close := _in_there(men)
	lv.world.teleport_player(a, lv.combat_encounters._bandit_home + Vector3(70.0, 0.5, 0.0))
	var bad := await _watch(men, 30.0)
	_ok(came and saved and loaded and men.size() == 3 and bad == 0 and _in_there(men) == 0, "FL2 saved with one in there (%s %s %s), he stands %.1f m from where he was, %d of them inside then, %d half a minute later, %d steps through a wall" % [came, saved, loaded, stands, close, _in_there(men), bad])
	lv._revive_grace_t = 0.0
	ce = lv.combat_encounters
	var loft := StaticBody3D.new()
	loft.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(2.4, 0.2, 2.4)
	cs.shape = bx
	loft.add_child(cs)
	lv.world.add_child(loft)
	loft.global_position = at + Vector3(0, 2.5, 0)
	var below := at
	at = at + Vector3(0, 2.62, 0)
	var calls := ce.called_out
	var got := await _siege(men, 30.0)
	var blades := men.filter(func(f: Dictionary) -> bool: return not bool(f.get("ranged", false)))
	var off := blades.filter(func(f: Dictionary) -> bool: return bool(f.get("waits", false)) or not bool(f["aggro"])).size()
	_ok(off == blades.size() and ce.called_out > calls and a.global_position.y > below.y + 2.0, "FL3 he on the loft (%.1f m up): %d of %d with a blade have drawn off, %d calls, %d frames inside" % [a.global_position.y - below.y, off, blades.size(), ce.called_out - calls, got.inside])
	loft.free()
	at = below
	lv.world.teleport_player(a, at)
	await _both(30)
	came = await _till_in(men, 1)
	DoorWay.on = false
	var old := await _falls(men)
	_ok(came and (_in_there(men) > 0 or int(old[1]) > 0), "FL4 planted (one had come in: %s): %d still inside, %d steps through a wall" % [came, _in_there(men), old[1]])
	DoorWay.on = true
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(0 if _f == 0 else 1)
