extends SceneTree
## A sword, a heater shield and a dagger through an hour's play: put away and laid anew (_seat_gear: his head hidden from his own
## eyes and shown again, his body dressed anew or loaded) in every state he is in, and then looked at standing. The board lies where it lay when he first put it on his back.
##   GP1  put away in a state, then standing: no point of the board further than OFF from where it belongs
##   GP2  laid anew in a state (a door, a load, his own eyes and back), then standing: the same
##   GP3  another man of the same looks beside him takes a bow under his board and off again: the same
## Nothing of the cure is named here, so it runs on older code as well.
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_gear_through_play.gd   (exit = failed checks)

const Sheet := preload("res://tools/motion/stand_sheet.gd")
const DT := 1.0 / 60.0
const OFF := 0.03
const MAN := {body = "masc", build = "heavy", height = "tall", skin = "umber", hair = "wild", beard = "short", dress = "man_at_arms", arch = "arming_sword", shield = "heater_shield", worn = ["armed"]}

var _n := 0
var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	_n += 1
	_bad += 0 if ok else 1
	print("  [%s] %s :: %s" % ["PASS" if ok else "FAIL", id, what])


func _man() -> RigActor:
	var a := Sheet.dressed(root, MAN)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and not a.rig._full:
		await process_frame
		if a.rig.figure != null:
			a.rig._use_full(true)
	a.rig.set_process(false)
	if not a.rig._skeleton.is_valid():
		a.rig._skeleton = root.get_world_3d().space
	ArmsWorn.hang(a.rig, [GearHolds.make("rondel_dagger")], a.weapon)
	return a


func _put(a: RigActor, away: bool) -> void:
	a.rig.stowed = away
	a.anim.stowed = away
	a.rig.sling(&"")


func _go(a: RigActor, st: String, ticks: int) -> void:
	_enter(a, st)
	for f in ticks:
		_step(a, st, f)
		a.rig.sync_skin(DT)


## What the player's lens does when it goes into his eyes in a tight place and out again, and what F does.
func _own_eyes_and_back(a: RigActor) -> void:
	var was := (a.rig.meshes[&"head"] as MeshInstance3D).layers
	a.rig.set_part_layers([&"head"], 1 << 18)
	a.rig.set_part_layers([&"head"], was)


## The board in his trunk's space, as he stands.
func _lies(a: RigActor) -> Transform3D:
	_go(a, "stand", 90)
	var at := a.rig.sockets[&"shield_back"] as Node3D
	return at.transform * a.rig.held(&"weapon_l").transform


func _run() -> void:
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	var a: RigActor = await _man()
	_go(a, "stand", 30)
	_put(a, true)
	var first := _lies(a)
	var says := func(what: String) -> String:
		var now := _lies(a)
		var c := (a.rig.held(&"weapon_l").get_node(^"Mesh") as MeshInstance3D).get_aabb().get_center()
		return "%s: up to %.1f cm from where it belongs, its middle %.1f cm further behind him" % [what, _apart(first, now) * 100.0, ((first * c).z - (now * c).z) * 100.0]
	for st: String in ["run", "crouch", "sit", "swim", "halt", "gallop"]:
		_go(a, "stand", 30)
		_put(a, false)
		_go(a, st, 60)
		_put(a, true)
		var said: String = says.call("put away at \"%s\"" % st)
		_ok("GP1", _apart(first, _lies(a)) < OFF, said)
		_put(a, false)
		_put(a, true)
		_go(a, st, 60)
		_own_eyes_and_back(a)
		said = says.call("laid anew at \"%s\"" % st)
		_ok("GP2", _apart(first, _lies(a)) < OFF, said)
		a.rig._seat_gear()
		_put(a, false)
		_put(a, true)
	a.rig._seat_gear()
	_ok("GP2", _apart(first, _lies(a)) < OFF, says.call("after all of it, laid anew standing"))
	_go(a, "gallop", 60)
	_own_eyes_and_back(a)
	_go(a, "run", 60)
	print("       at a run afterwards: %.1f cm" % (_apart(first, (a.rig.sockets[&"shield_back"] as Node3D).transform * a.rig.held(&"weapon_l").transform) * 100.0))
	a.rig._seat_gear()
	var b: RigActor = await _man()
	b.position.x = 2.0
	_go(b, "stand", 30)
	_put(b, true)
	for i in 3:
		ArmsWorn.hang(b.rig, [GearHolds.make("recurve_bow")], b.weapon)
		_put(b, false)
		_put(b, true)
	ArmsWorn.hang(b.rig, [], b.weapon)
	a.rig._seat_gear()
	_ok("GP3", _apart(first, _lies(a)) < OFF, says.call("laid anew after another of his looks had a bow under his board"))
	print("GEAR THROUGH PLAY: %d checks, %d failed" % [_n, _bad])
	quit(_bad)


func _apart(a: Transform3D, b: Transform3D) -> float:
	var most := 0.0
	for p: Vector3 in [Vector3.ZERO, Vector3(0.3, 0.0, 0.0), Vector3(0.0, 0.4, 0.0), Vector3(0.0, -0.4, 0.0)]:
		most = maxf(most, (a * p).distance_to(b * p))
	return most


func _enter(a: RigActor, st: String) -> void:
	a.anim.crouch = st in ["crouch", "sneak"]
	a.anim.sit = &"sit_ground" if st == "sit" else &""
	if st in ["halt", "trot", "gallop"]:
		if _horse == null:
			_mount(a)
		return
	_get_off(a)
	a.anim.swim = st == "swim"
	a.anim.swim_v = Vector3(0.0, 0.0, 1.0) if st == "swim" else Vector3.ZERO
	a.rig.cloth_wet = 1.0 if st == "swim" else 0.0
	a.anim.on_floor = st != "fall"
	a.anim.sprint_blend = 1.0 if st == "sprint" else 0.0


func _step(a: RigActor, st: String, f: int) -> void:
	var v: float = {"walk": 1.6, "run": 4.2, "sprint": 6.4, "back": -1.6, "sneak": 1.4}.get(st, 0.0)
	a.anim.speed = absf(v)
	a.anim.local_vel = Vector3(0.0, 0.0, v)
	if _horse != null:
		a.command(&"move", {"dir": Vector3.ZERO if st == "halt" else _horse.global_basis.z, "sprint": st == "gallop"})
		a.tick(DT)
		_horse.tick(DT)
		_horse.animate(DT)
		return
	a.anim.swim_ph = fposmod(f * DT * 0.7, 1.0)
	a.position.z += v * DT
	a.fsm.tick(DT)
	a._pose(a.anim.evaluate(DT))


var _horse: HorseBody
var _floor: StaticBody3D


func _mount(a: RigActor) -> void:
	if _floor == null:
		_floor = StaticBody3D.new()
		var fs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2000.0, 1.0, 2000.0)
		fs.shape = box
		fs.position.y = -0.5
		_floor.add_child(fs)
		root.add_child(_floor)
	_horse = HorseBody.new()
	root.add_child(_horse)
	_horse.set_physics_process(false)
	_horse.setup("bramble", HorseTerrain.new(), false)
	_horse.place(Vector3.ZERO, 0.0)
	a.carrier = _horse
	_horse.rider = a
	_horse.mode = &"ridden"
	_horse._place_rider()


func _get_off(a: RigActor) -> void:
	if _horse != null:
		a.carrier = null
		_horse.free()
		_horse = null
