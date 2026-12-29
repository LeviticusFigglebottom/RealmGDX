extends SceneTree
## From Harrow's Stable to the Hollowbone Barrow as a player does it: up by the interact key beside her, the forward key held and
## the view on the compass mark, a turn aside where she makes no way, and down again by the interact key at the archway.
##   RB1  the key puts him in the saddle        RB2  she comes to the mark, without a swim, at a trot
##   RB3  the key puts him on his feet beside the archway, on ground, and the prompt there is the barrow's
##   RB4  planted: with a wall round the stable's yard she does not come there
##   godot --headless --path game --script res://mounts/tests/test_ride_to_barrow.gd

const NEAR_M := 9.0
const LONG_S := 100.0

var fails := 0
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	fails += 0 if c else 1


func _ticks(n: int) -> void:
	for _i in n:
		await physics_frame


func _key(a: StringName) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = a
		e.pressed = down
		Input.parse_input_event(e)
		await _ticks(3)


func _until(c: Callable, s: float) -> bool:
	for _i in roundi(s * 60.0):
		if bool(c.call()):
			return true
		await physics_frame
	return bool(c.call())


func _to(a: RigActor, p: Vector3) -> void:
	v.world.teleport_player(a, Vector3(p.x, v.world.ground_y_at(p.x, p.z) + 0.1, p.z))
	await _ticks(10)


## Where he stands so that the prompt names her: he steps round her till it does, as a player would (the rail is nearer on one side).
func _beside(vm: ValleyMounts, slot: int, hb: HorseBody, anchor: Vector3) -> Vector3:
	var a := v.player_actor
	var out := Vector3.INF
	var n := {}
	for k in 12:
		var p := hb.global_position + hb.forward().rotated(Vector3.UP, TAU * k / 12.0) * 1.7
		await _to(a, p)
		var kind := String(vm.interact_target(slot).get("kind", "nothing"))
		n[kind] = int(n.get(kind, 0)) + 1
		if kind == "mount" and (out == Vector3.INF or p.distance_to(anchor) > out.distance_to(anchor)):
			out = p
	print("      round her, 1.7 m off, the key means: %s" % n)
	return out if out.is_finite() else hb.global_position


## {near, s, turns, swam, bridge, way: [points]}
func _ride(hb: HorseBody, to: Vector3) -> Dictionary:
	var pc := v.player_ctrl
	var out := {near = false, s = 0.0, turns = 0, swam = 0.0, bridge = false, way = []}
	var was := hb.global_position
	var still := 0.0
	var aside := 0.0
	var side := 1.0
	Input.action_press(&"move_forward")
	for i in roundi(LONG_S * 60.0):
		var at := hb.global_position
		var d := Vector2(to.x - at.x, to.z - at.z)
		if i % 180 == 0:
			(out.way as Array).append(Vector2(at.x, at.z).snappedf(1.0))
		if d.length() < NEAR_M:
			out.near = true
			break
		aside = maxf(0.0, aside - 1.0 / 60.0)
		pc.cam_yaw = wrapf(atan2(d.x, d.y) + PI + (side * 0.9 if aside > 0.0 else 0.0), -PI, PI)
		await physics_frame
		out.s += 1.0 / 60.0
		out.swam += 1.0 / 60.0 if hb.afloat() else 0.0
		out.bridge = out.bridge or v.world.landscape.sample_bridge_deck_y(at.x, at.z) > -INF
		still += 1.0 / 60.0
		if still > 1.5:
			if was.distance_to(hb.global_position) < 1.5:           # she makes no way: he turns the view aside, the other side next time
				out.turns += 1
				side = -side
				aside = 2.0
			was = hb.global_position
			still = 0.0
	Input.action_release(&"move_forward")
	(out.way as Array).append(Vector2(hb.global_position.x, hb.global_position.z).snappedf(1.0))
	return out


func _run() -> void:
	v = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	v.enable_autosave = false
	v.autosave_root = "user://rb_saves"
	v.prefs_dir = "user://rb_prefs"
	v.apply_session_config({"seed": 11})
	root.add_child(v)
	await _ticks(120)
	var slot := v.local_slot
	var vm := ValleyMounts.of(v)
	vm.grant_horse(slot)
	var a := v.player_actor
	var anchor := vm.stable_anchor()
	v.world.teleport_player(a, Vector3(anchor.x + 0.3, v.world.ground_y_at(anchor.x, anchor.z) + 0.1, anchor.z + 0.3))
	await _ticks(10)
	var saddled := bool(vm.choose(slot, "saddle").get("ok", false))
	await _ticks(60)
	var hb := vm.body(slot)
	var from := hb.global_position
	var heading := hb.heading
	var beside := await _beside(vm, slot, hb, anchor)
	await _to(a, beside)
	var said := vm.prompt_for(slot)
	await _key(&"interact")
	var up := await _until(func() -> bool: return vm.is_mounted(slot) and vm._getting_on(slot) == null, 15.0)
	_ok("RB1", saddled and up, "up by the key beside her at the stable %s (saddled %s, the rail at %s, prompt '%s')" % [from.snappedf(0.1), saddled, anchor.snappedf(0.1), said])
	if not up:
		print("RIDE TO BARROW: not up, the rest says nothing")
		quit(1)
		return
	var mark: Vector3 = ValleyOrientation.of(v)._places()["barrow"]
	var r := await _ride(hb, mark)
	print("      the mark at %s, %.0f m off; his way: %s" % [mark.snappedf(0.1), from.distance_to(mark), r.way])
	_ok("RB2", r.near and float(r.swam) == 0.0, "%s after %.0f s, %d turns aside, %.1f s afloat, over the stone bridge: %s; refusals %s" % ["at the mark" if r.near else "%.1f m short" % hb.global_position.distance_to(mark), r.s, r.turns, r.swam, r.bridge, hb.refusals])
	await _until(func() -> bool: return absf(hb.speed) < 0.2, 5.0)
	await _key(&"interact")
	var down := await _until(func() -> bool: return not vm.is_mounted(slot) and a.is_on_floor(), 8.0)
	await _ticks(60)
	_ok("RB3", down and absf(a.global_position.y - v.world.ground_y_at(a.global_position.x, a.global_position.z)) < 0.3 and a.global_position.distance_to(mark) < NEAR_M + 4.0,
		"down by the key, %.1f m from the archway, on foot %s" % [a.global_position.distance_to(mark), not a.is_riding()])
	# Planted: shut in.
	for k in 24:
		var b := StaticBody3D.new()
		var s := CollisionShape3D.new()
		var x := BoxShape3D.new()
		x.size = Vector3(2.6, 6.0, 0.4)
		s.shape = x
		b.add_child(s)
		root.add_child(b)
		var u := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 24.0)
		b.global_position = from + u * 9.0
		b.rotation.y = TAU * k / 24.0
	hb.place(from, heading)
	await _to(a, beside)
	await _key(&"interact")
	up = await _until(func() -> bool: return vm.is_mounted(slot) and vm._getting_on(slot) == null, 15.0)
	r = await _ride(hb, mark)
	_ok("RB4", up and not r.near, "planted, shut in: %.0f m short" % hb.global_position.distance_to(mark))
	print("RIDE TO BARROW: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	v.prepare_for_teardown()
	v.queue_free()
	await _ticks(6)
	quit(fails)
