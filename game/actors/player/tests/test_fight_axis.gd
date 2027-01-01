extends "res://actors/player/tests/test_open_shoulder.gd"
## Third person, no lock, a foe on him (the lens over a shoulder, the view turned across): "forward" held, then a blow.
##   FA1  sword: his step and his blow go the same way (ONE degrees)
##   FA2  ... and the foe he faces is inside the narrowest thrust (HALF_THRUST degrees to either side)
##   FA3  ... and stands nearer to the middle of the picture than he himself, at most MIDDLE degrees from it: what the player sees there he hits
##   FA4  bow: drawn, step and shot go one way, to the middle of the picture
##   FA5  planted (steps by the lens's own line): FA2 is red
## In the real Living Valley.
##   godot --headless --fixed-fps 60 --path game --script res://actors/player/tests/test_fight_axis.gd

const ONE := 3.0
const HALF_THRUST := 15.0
const MIDDLE := 8.0


func _off(a: float, b: float) -> float:
	return rad_to_deg(angle_difference(a, b))


## Degrees from the middle of the picture (+ to the right).
func _in_picture(p: Vector3) -> float:
	var at := lv.player_ctrl.cam.global_transform.affine_inverse() * p
	return rad_to_deg(atan2(at.x, -at.z))


func _walk_and_strike(name: String, bow: bool) -> Dictionary:
	var pc := lv.player_ctrl
	var a := lv.player_actor
	_foe.valid = false
	_foe.state = "fight"
	lv.world.teleport_player(a, Vector3(13.5, float(lv.world.ground_y_at(13.5, -0.6)) + 0.1, -0.6))
	pc.cam_yaw = a.face_yaw + PI
	await _secs(1.5)
	_before(2.3)
	_foe.valid = true
	await _secs(1.6)
	var from := a.global_position
	Input.action_press(&"move_forward")
	if bow:
		Input.action_press(&"attack")
	for i in 60 if bow else 26:
		await physics_frame
		await process_frame
	var went := a.global_position - from
	var got := {"step": atan2(went.x, went.z), "far": went.length(), "turn": rad_to_deg(pc._fight_turn)}
	if bow:
		var ray := pc.aim_ray()
		got["blow"] = atan2((ray.forward as Vector3).x, (ray.forward as Vector3).z)
		got["striking"] = pc.ranged_aiming
	else:
		Input.action_press(&"attack")
		for i in 14:
			await physics_frame
			await process_frame
		got["blow"] = a.face_yaw
		got["striking"] = a.fsm.is_attack()
	Input.action_release(&"attack")
	Input.action_release(&"move_forward")
	var to: Vector3 = (_foe.feet as Vector3) - a.global_position
	got["foe"] = atan2(to.x, to.z)
	got["foe_seen"] = _in_picture(_foe.point)
	got["he_seen"] = _in_picture(a.global_position + Vector3.UP * 1.5)
	var z := pc.cam.global_basis.z
	got["lens"] = atan2(-z.x, -z.z)
	print("  [%s] %s: step %.1f off the blow, foe %.1f off the blow at %.2f m, the lens's line %.1f off the blow; in the picture the foe stands %.1f, he %.1f from the middle; view turned %.1f, went %.2f m" % ["note", name, _off(got.step, got.blow),
		_off(got.foe, got.blow), to.length(), _off(got.lens, got.blow), got.foe_seen, got.he_seen, got.turn, got.far])
	await _secs(1.2)
	return got


func _run() -> void:
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.enable_autosave = false
	root.add_child(lv)
	var t0 := Time.get_ticks_msec()
	while not bool(lv.get("_ready_done")) and Time.get_ticks_msec() - t0 < 240000:
		await process_frame
	var pc := lv.player_ctrl
	lv.world.teleport_player(lv.player_actor, Vector3(13.5, float(lv.world.ground_y_at(13.5, -0.6)) + 0.1, -0.6))
	pc.set_view(&"tp")
	await _secs(1.0)
	pc.lock.providers.append(func(_slot: int) -> Array: return [_foe] if bool(_foe.valid) else [])
	var s := await _walk_and_strike("sword", false)
	var more := "step %.1f, foe %.1f degrees off the blow; the foe %.1f, he %.1f from the picture's middle; the view turned %.1f, he went %.2f m" % [_off(s.step, s.blow), _off(s.foe, s.blow), s.foe_seen, s.he_seen, s.turn, s.far]
	_ok("FA0 the view is turned, he walks, he strikes", absf(s.turn) > 8.0 and s.far > 0.3 and bool(s.striking), "%s, striking %s" % [more, s.striking])
	_ok("FA1 step and blow are one axis", absf(_off(s.step, s.blow)) <= ONE, more)
	_ok("FA2 the foe is in the narrowest thrust", absf(_off(s.foe, s.blow)) <= HALF_THRUST, more)
	_ok("FA3 he strikes where the picture's middle is", absf(s.foe_seen) <= MIDDLE and absf(s.foe_seen) < absf(s.he_seen), more)
	lv.action_equip_weapon_in_slot(1, "wpn.ranged.longbow", "steel")
	await _secs(0.5)
	var b := await _walk_and_strike("bow", true)
	var said := "drawn %s; step %.1f, foe %.1f, lens %.1f degrees off the shot; the foe %.1f from the picture's middle" % [b.striking, _off(b.step, b.blow), _off(b.foe, b.blow), _off(b.lens, b.blow), b.foe_seen]
	_ok("FA4 bow: step and shot one way, to the picture's middle", bool(b.striking) and absf(_off(b.step, b.blow)) <= ONE and absf(_off(b.lens, b.blow)) <= ONE, said)
	PlayerController.steps_by_lens = true
	var p := await _walk_and_strike("planted", false)
	PlayerController.steps_by_lens = false
	_ok("FA5 planted: by the lens's own line he walks past the foe", absf(_off(p.foe, p.step)) > HALF_THRUST, "the foe %.1f degrees off his step" % _off(p.foe, p.step))
	print("FIGHT AXIS: %d checks, %d failed" % [_n, _bad])
	lv.prepare_for_teardown()
	lv.queue_free()
	await _secs(0.2)
	quit(1 if _bad > 0 else 0)
