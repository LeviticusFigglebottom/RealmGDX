extends SceneTree
## Third person outdoors, no lock: a foe at arm's length stood behind the hero's own head. The lens steps out to one shoulder
## and turns a little, so he stands clear beside it; only the view turns, never the aim. In the real Living Valley.
##   godot --headless --fixed-fps 60 --path game --script res://actors/player/tests/test_open_shoulder.gd

var _n := 0
var _bad := 0
var lv: LivingValley
var _foe := {"id": "stand_in", "valid": false, "point": Vector3.ZERO, "feet": Vector3.ZERO, "state": "fight"}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(what: String, ok: bool, more := "") -> void:
	_n += 1
	if not ok:
		_bad += 1
	print("  [%s] %s%s" % ["PASS" if ok else "FAIL", what, "" if more == "" else " -- " + more])


func _secs(s: float) -> void:
	for i in roundi(s * 60.0):
		await physics_frame
		await process_frame


## The foe `dist` metres before him.
func _before(dist: float) -> void:
	var a := lv.player_actor
	_foe.feet = a.global_position + Vector3(sin(a.face_yaw), 0.0, cos(a.face_yaw)) * dist
	_foe.point = _foe.feet + Vector3.UP * 1.2


## Degrees on the screen between the hero's head and the foe's.
func _apart() -> float:
	var c := lv.player_ctrl.cam
	var inv := c.global_transform.affine_inverse()
	var h: Vector3 = inv * (lv.player_actor.global_position + Vector3.UP * 1.5)
	var f: Vector3 = inv * ((_foe.feet as Vector3) + Vector3.UP * 1.5)
	return rad_to_deg(absf(atan2(h.x, -h.z) - atan2(f.x, -f.z)))


func _run() -> void:
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.enable_autosave = false
	root.add_child(lv)
	var t0 := Time.get_ticks_msec()
	while not bool(lv.get("_ready_done")) and Time.get_ticks_msec() - t0 < 240000:
		await process_frame
	var pc := lv.player_ctrl
	var a := lv.player_actor
	lv.world.teleport_player(a, Vector3(13.5, float(lv.world.ground_y_at(13.5, -0.6)) + 0.1, -0.6))
	pc.set_view(&"tp")
	pc.cam_yaw = a.face_yaw + PI
	await _secs(1.0)
	pc.lock.providers.append(func(_slot: int) -> Array: return [_foe] if bool(_foe.valid) else [])
	_before(1.7)
	await _secs(0.5)
	var still := _apart()
	var yaw := pc.cam_yaw
	_ok("nobody there: the lens is behind him", absf(pc._tp_shoulder_cur) < 0.05 and absf(pc._fight_turn) < 0.01, "%.2f m" % pc._tp_shoulder_cur)
	_foe.valid = true
	await _secs(1.6)
	var clear := _apart()
	_ok("he is on his guard and a foe stands before him: the lens is over a shoulder", a.anim.ready and absf(pc._tp_shoulder_cur) > 0.5 and absf(pc._fight_turn) > 0.15,
		"ready %s, %.2f m, %.2f rad" % [a.anim.ready, pc._tp_shoulder_cur, pc._fight_turn])
	# (half his own head is 3.6 degrees at four metres, half the foe's 2.5)
	_ok("the foe stands clear beside his head", clear > 7.0 and clear > still + 5.0, "%.1f degrees apart, %.1f before" % [clear, still])
	var ray := pc.aim_ray()
	var aim: Vector3 = ray.forward
	_ok("his aim has not turned with it", is_equal_approx(pc.cam_yaw, yaw) and absf(angle_difference(atan2(-aim.x, -aim.z), yaw)) < 0.01, "%.3f" % angle_difference(atan2(-aim.x, -aim.z), yaw))
	var side := pc._fight_side
	_before(3.2)
	await _secs(0.6)
	_ok("he steps back out of reach for a moment: the view stays", pc._fight_side == side)
	await _secs(2.4)
	_ok("he stays away: it goes back behind the hero", pc._fight_side == 0.0 and absf(pc._tp_shoulder_cur) < 0.12, "%.2f m" % pc._tp_shoulder_cur)
	_foe.state = "idle"
	_before(1.4)
	pc.readiness.linger_s = 0.0
	await _secs(1.5)
	_ok("one he only talks to does not move it", not a.anim.ready and pc._fight_side == 0.0, "ready %s" % a.anim.ready)
	print("OPEN SHOULDER: %d checks, %d failed" % [_n, _bad])
	lv.prepare_for_teardown()
	lv.queue_free()
	await _secs(0.2)
	quit(1 if _bad > 0 else 0)
