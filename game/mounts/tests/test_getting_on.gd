extends SceneTree
## Getting on the horse in the real valley, with the interact key, from wherever he stands by her:
##   BESIDE  beside her he gets on at once, from her left and from her right
##   ROUND   from before her head he goes to her side on his feet, never faster than a walk and never through her, and gets on there
##   SHUT    her near side walled up: he gets on from the other one
##   MIND    a step of his own on the way there ends it, and he stays on foot
##   FIGHT   a dodge, a stroke or a blow taken while he has a foot on the ground: he is beside her at once, on the ground, solid and
##           free, his hips do not jump, and the dodge or stroke is done; higher up a dodge brings him down again
##   AGAIN   the key once more on the way: down again
##   PLANT   put into the saddle from before her head without the walk, his hips go faster than a walk
## Exit code = failures. Run: godot --headless --path game --script res://mounts/tests/test_getting_on.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const FAST := 0.075                   # m a tick, 4.5 m/s

var _n := 0
var _bad := 0
var lv: LivingValley = null
var vm: ValleyMounts = null
var hb: HorseBody = null
var a: RigActor = null
var spot := Vector3.ZERO
var _was := Vector3.INF
var _most := 0.0                      # his hips' longest step since _mark()
var _nearest := INF


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, what: String, good: bool, seen := "") -> void:
	_n += 1
	var line := "  [%s] %s :: %s -- %s" % ["PASS" if good else "FAIL", gate, what, seen]
	if good:
		print(line)
	else:
		_bad += 1
		printerr(line)


func _hips() -> Vector3:
	return (a.rig.bones[&"hips"] as Node3D).global_position


func _mark() -> void:
	_was = _hips()
	_most = 0.0
	_nearest = INF


func _ticks(n: int, until := Callable()) -> int:
	for i in n:
		await physics_frame
		var h := _hips()
		_most = maxf(_most, h.distance_to(_was))
		_was = h
		if a.carrier == null:
			_nearest = minf(_nearest, ValleyMounts._reach(a.global_position, hb))
		if until.is_valid() and bool(until.call()):
			return i + 1
	return n


## She stands at the spot with her head to +z, he at `x` to her left and `z` before her.
func _place_him(x: float, z: float) -> void:
	if vm.is_mounted(lv.local_slot):
		vm.dismount(lv.local_slot, true)
		await _ticks(90)
	hb.place(spot, 0.0)
	hb.mode = &"idle"
	var p := spot + Vector3(x, 0.0, z)
	lv.world.teleport_player(a, Vector3(p.x, vm._floor_at(p, spot.y) + 0.05, p.z))
	a.face_yaw = atan2(-x, -z)
	await _ticks(50)
	a.vitals.hp = a.vitals.max_hp
	a.vitals.stamina = a.vitals.max_stamina
	_mark()


func _on() -> bool:
	return vm.is_mounted(lv.local_slot)


func _u() -> float:
	return a.anim.mount_u() if a.anim.getting_on != null else -1.0


func _free_again() -> bool:
	return not _on() and a.carrier == null and a.collision_mask != 0 and a.collision_layer != 0 and not a.anim.mount_active()


func _find_spot() -> bool:
	var c := vm.stable_anchor()
	for r in range(6, 60, 3):
		for k in 24:
			var p := c + Vector3(sin(TAU * k / 24.0), 0.0, cos(TAU * k / 24.0)) * r
			p.y = lv.world.ground_y_at(p.x, p.z)
			hb.place(p, 0.0)
			var good := true
			for q: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(1.2, 1.8), Vector2(-1.2, 1.8), Vector2(0, 2.0), Vector2(0, -2.0), Vector2(1.2, -1.7), Vector2(-1.2, -1.7), Vector2(2.4, 0), Vector2(-2.4, 0)]:
				var at := p + Vector3(q.x, 0.0, q.y)
				if not vm._open_at(hb, at) or absf(vm._floor_at(at, p.y) - p.y) > 0.15:
					good = false
					break
			if good:
				spot = p
				return true
	return false


func _run() -> void:
	lv = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.enable_autosave = false
	root.add_child(lv)
	await _ticks_plain(20)
	vm = ValleyMounts.of(lv)
	a = lv.player_actor
	var slot := lv.local_slot
	vm.grant_horse(slot, "bramble", "bought")
	vm.saddle_horse(slot)
	hb = vm.body(slot, "bramble")
	_ok("SPOT", "there is an open place by the stable", _find_spot(), str(spot))
	for side: float in [1.0, -1.0]:
		await _place_him(side * 1.2, -0.1)
		vm.go_and_mount(slot, "bramble")
		var i := await _ticks(5, _on)
		var near := a.anim.getting_on.near if a.anim.getting_on != null else 0.0
		await _ticks(130)
		_ok("BESIDE", "he gets on at once from %s" % ("her left" if side > 0.0 else "her right"), i <= 2 and near == side and _on() and not a.anim.mount_active() and _most < FAST,
			"after %d ticks, side %.0f, longest step %.3f m" % [i, near, _most])
	for from: Vector2 in [Vector2(0.1, 2.3), Vector2(0.0, -2.2)]:
		await _place_him(from.x, from.y)
		vm.go_and_mount(slot, "bramble")
		var i := await _ticks(400, _on)
		var walked := _most
		var near := a.anim.getting_on.near if a.anim.getting_on != null else 0.0
		await _ticks(130)
		_ok("ROUND", "from %s he walks to her side and gets on" % ("before her head" if from.y > 0.0 else "behind her"), _on() and i > 20 and walked < FAST and _most < FAST and _nearest > 0.45,
			"%d ticks, side %.0f, steps %.3f and %.3f m, %.2f m from her at the nearest" % [i, near, walked, _most, _nearest])
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.6, 2.4, 2.4)
	cs.shape = box
	wall.add_child(cs)
	lv.add_child(wall)
	wall.global_position = spot + Vector3(1.1, 1.0, -0.2)
	await _place_him(0.35, 2.2)
	vm.go_and_mount(slot, "bramble")
	var took := await _ticks(400, _on)
	var on_side := a.anim.getting_on.near if a.anim.getting_on != null else 0.0
	await _ticks(130)
	_ok("SHUT", "her left walled up, he gets on from her right", _on() and on_side < 0.0 and _most < FAST and took > 20, "%d ticks, side %.0f, longest step %.3f m" % [took, on_side, _most])
	wall.free()
	await _place_him(0.1, 2.3)
	vm.go_and_mount(slot, "bramble")
	await _ticks(15)
	var led := a.led != null
	a.move_dir = Vector3(0.0, 0.0, 1.0)
	await _ticks(3)
	a.move_dir = Vector3.ZERO
	await _ticks(120)
	_ok("MIND", "his own step ends the walk", led and a.led == null and not _on(), "led %s, mounted %s" % [led, _on()])
	await _place_him(1.2, -0.1)
	a.command(&"dodge", {"dir": Vector3(1.0, 0.0, 0.0)})
	await _ticks(40)
	var hop := _most                      # an ordinary dodge's
	for what: String in ["a dodge", "a stroke", "a blow"]:
		await _place_him(1.2, -0.1)
		vm.go_and_mount(slot, "bramble")
		await _ticks(90, func() -> bool: return _u() > 0.3)
		var at := _u()
		var hp := a.vitals.hp
		match what:
			"a dodge":
				a.command(&"dodge", {"dir": Vector3(1.0, 0.0, 0.0)})
			"a stroke":
				a.command(&"attack_press", {})
			_:
				a.receive_hit({attacker = null, attacker_id = 99, target = a, target_id = a.actor_id, zone = &"torso", bone = &"", point = a.global_position,
					from = a.global_position + Vector3(1.0, 0.0, 0.0), dir = Vector3.LEFT, push = Vector3.LEFT, swing = &"right", heavy = false, family = &"sword", kind = &"swing",
					style = &"simple", stance = &"guard", from_back = false, damage = 12.0, dtype = "slash", knock = 0.3, poise = 2.0})
		var i := await _ticks(12, _free_again)
		var off := a.global_position.y - vm._floor_at(a.global_position, spot.y)
		var busy := a.fsm.is_busy()
		var p := a.global_position
		await _ticks(40)
		var good := i <= (10 if what == "a blow" else 3) and _free_again() and absf(off) < 0.12 and _most < (hop + 0.03 if what == "a dodge" else 0.12) and _nearest > 0.3
		if what == "a dodge":
			good = good and busy and a.global_position.x - p.x > 0.5
		elif what == "a stroke":
			good = good and busy
		else:
			good = good and a.vitals.hp < hp
		_ok("FIGHT", "%s while a foot is on the ground sets him free beside her" % what, good,
			"at %.2f, free after %d ticks, %.2f m over the ground, busy %s, then %.2f m along, longest step %.3f m (a dodge on foot %.3f), hp %.0f of %.0f" % [at, i, off, busy, a.global_position.x - p.x, _most, hop, a.vitals.hp, hp])
	for what: String in ["a dodge", "the key"]:
		await _place_him(1.2, -0.1)
		vm.go_and_mount(slot, "bramble")
		await _ticks(120, func() -> bool: return _u() > 0.6)
		var at := _u()
		if what == "a dodge":
			a.command(&"dodge", {"dir": Vector3(1.0, 0.0, 0.0)})
		else:
			vm.try_interact(slot)
		var i := await _ticks(60, _free_again)
		await _ticks(20)
		_ok("FIGHT" if what == "a dodge" else "AGAIN", "%s higher up brings him down again" % what, at >= 0.6 and i < 45 and _free_again() and _most < 0.12, "at %.2f, down after %d ticks, longest step %.3f m" % [at, i, _most])
	await _place_him(0.1, 2.3)
	vm.mount(slot, "bramble")
	await _ticks(130)
	_ok("PLANT", "without the walk he would glide", _most > FAST, "longest step %.3f m" % _most)
	vm.dismount(slot, true)
	await _ticks(60)
	lv.prepare_for_teardown()
	lv.queue_free()
	await _ticks_plain(4)
	print("GETTING ON: %d checks, %d failed" % [_n, _bad])
	quit(_bad)


func _ticks_plain(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame
