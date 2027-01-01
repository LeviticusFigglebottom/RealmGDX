extends SceneTree
## He shuts the door behind him (1 January): who hunts him stands before it, the foremost beats on it or calls, a wolf scratches, and
## after a while they let him be. In the room at the foot of the tower in the crag's camp, with a door leaf hung in its arch here.
##   FD1  shut in: for as long as they stand there nobody is inside with him, and no blade takes health from him through door or wall
##   FD2  the foremost is at the door, they beat on it and call, and the others stand round it, none in another
##   FD3  his own blows through the door and the wall hurt nobody
##   FD4  they let him be in their time, go home, and do not begin again while he stays in there
##   FD5  he opens: they come in again
##   FD6  the pack: it scratches, nobody bites through the door, and it goes off
##   FD7  planted: besieges off: they go on round the house past that time
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_foe_doors.gd

var _p := 0
var _f := 0
var lv: LivingValley
var a: RigActor
var leaf: StaticBody3D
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


func _shut(on: bool) -> void:
	leaf.collision_layer = 1 if on else 0
	DoorWay._known.clear()
	DoorWay._shut.clear()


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


## Four blows of his at one who stands right before the door, he right behind it: the health they take.
func _strikes(f: Dictionary, out: Vector2, m: Vector2) -> float:
	var took := 0.0
	var begun_last := false
	var q := m + out * 0.6
	var near := m - out * 0.6
	for k in 4:
		f["pos"] = Vector3(q.x, lv.world.stand_y_at(q.x, q.y), q.y)
		f["hp"] = float(f["max_hp"])
		f["state"] = "idle"
		f["aggro"] = false
		a.global_position = Vector3(near.x, at.y, near.y)
		a.rotation.y = atan2(out.x, out.y)
		a.face_yaw = a.rotation.y
		lv.player_ctrl.cam_yaw = atan2(-out.x, -out.y)
		await _both(2)
		var begun := a.fsm.begin_attack(&"right")
		begun_last = begun
		for i in 50:
			f["pos"] = Vector3(q.x, (f["pos"] as Vector3).y, q.y)
			a.vitals.reset()
			await _both(1)
			took = maxf(took, float(f["max_hp"]) - float(f["hp"]))
	print("    he strikes: begun %s, he at %s, the other at %s, facing %.2f" % [begun_last, a.global_position, f["pos"], a.rotation.y])
	return took


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var d := OS.get_user_data_dir().path_join("foe_doors")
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
	var out: Vector2 = ((way[0] as Vector2) - (way[1] as Vector2)).normalized()
	leaf = StaticBody3D.new()
	leaf.add_to_group(DoorWay.LEAF)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.6, 2.4, 0.12)
	cs.shape = bx
	leaf.add_child(cs)
	lv.world.add_child(leaf)
	var m: Vector2 = (way[0] as Vector2) - out * (DoorWay.BEFORE_M + 0.3)
	leaf.global_position = Vector3(m.x, at.y + 1.2, m.y)
	leaf.rotation.y = atan2(out.x, out.y)
	_shut(true)
	await _both(3)
	var got := await _siege(men, 50.0)
	_ok(got.inside == 0 and got.hurt < 0.01, "FD1 shut in: %d frames somebody inside, %.1f health lost" % [got.inside, got.hurt])
	_ok(got.near > 120 and got.struck >= 2 and got.calls >= 1 and got.close > 0.3, "FD2 one at the door for %d frames, %d blows on it, %d calls, never nearer to each other than %.2f m" % [got.near, got.struck, got.calls, got.close])
	_ok(got.left > 8.0 and got.left < 40.0 and got.again == 0, "FD4 they let him be after %.1f s, and begin again in %d frames" % [got.left, got.again])
	# one of them put right behind the boards, and he strikes at him
	var f: Dictionary = men[0]
	var through := await _strikes(f, out, m)
	_shut(false)
	var free := await _strikes(f, out, m)
	_ok(through < 0.01 and free > 0.0, "FD3 his own blows through the boards: %.1f, and with the door open: %.1f" % [through, free])
	var open := await _siege(men, 15.0)
	_ok(open.inside > 60, "FD5 he has opened: %d frames somebody inside" % open.inside)
	_shut(true)
	var pack: Array = ce._wolves.filter(func(w: Dictionary) -> bool: return bool(w["alive"]) and not w.has("pack"))
	for g: Dictionary in men:
		g["aggro"] = false
		g["state"] = "idle"
		g["pos"] = (g["pos"] as Vector3) + Vector3(60, 0, 60)
		g["home_pos"] = g["pos"]
	var bit := await _siege(pack, 40.0)
	_ok(bit.inside == 0 and bit.hurt < 0.01 and bit.struck >= 2 and bit.left > 5.0 and bit.again == 0, "FD6 the pack scratches %d times, %.1f health lost, off after %.1f s" % [bit.struck, bit.hurt, bit.left])
	ce.besieges = false
	var old := await _siege(men, 45.0)
	_ok(old.left < 0.0 and old.struck == 0, "FD7 planted: as it was they go round the house for ever (%.1f)" % old.left)
	ce.besieges = true
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(0 if _f == 0 else 1)
