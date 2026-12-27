extends SceneTree
## A body that only stands at its place (EncounterActor.stand_tick: a camp's captain, a levy, a serjeant).
##   ST1  whoever stands beside it sees it in every frame to the last bit as when it was posed by encounter_tick
##   ST2  behind his back, and a mile off, it is posed a few times a second only, and no time is lost: its clocks stay together
##   ST3  he turns to it: in that same frame it stands as the one that was posed all along
##   ST4  the levy's line on the muster field, beside its banner: in every frame it stands to the last bit as the same line posed in every frame
## Planted (-- --planted): the time between two poses is thrown away; ST2 must fail.
## Run: godot --headless --path game --script res://ai/tests/test_stand_tick.gd

const DT := 1.0 / 60.0
var _fails := 0


class Now extends RefCounted:
	func get_tick() -> int:
		return 7


class Journey extends RefCounted:
	var chronicle := Now.new()
	var realm_watch: RefCounted = null


class Host extends Node3D:
	var session := Journey.new()
	var player_actor: Node3D = null
	var local_slot := 0
	var _in_dungeon := false


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", what])
	_fails += int(not ok)


func _pose_of(a: EncounterActor) -> Array:
	var out: Array = []
	for b: Node3D in a.rig._bone_list:
		out.append(b.transform)
	return out


func _apart(a: EncounterActor, b: EncounterActor) -> float:
	var x := _pose_of(a)
	var y := _pose_of(b)
	var worst := 0.0 if x.size() == y.size() and x.size() > 8 else INF
	for i in mini(x.size(), y.size()):
		worst = maxf(worst, (x[i] as Transform3D).basis.get_rotation_quaternion().angle_to((y[i] as Transform3D).basis.get_rotation_quaternion()))
	return worst


func _run() -> void:
	var planted := "--planted" in OS.get_cmdline_user_args()
	var homes: Array[Node3D] = [Node3D.new(), Node3D.new()]
	var men: Array[EncounterActor] = []
	for h: Node3D in homes:
		root.add_child(h)
		men.append(ValleySiegeProps.figure(h, "SellswordCaptain", 1717, "sergeant", "arming_sword", "steel", "", Vector3.ZERO, 0.0))
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	cam.look_at_from_position(Vector3(0, 1.7, 5), Vector3(0, 1.2, 0))
	await process_frame
	var other_bones := 0
	for i in 240:
		men[0].encounter_tick(DT)
		men[1].stand_tick(DT)
		other_bones += int(_pose_of(men[0]) != _pose_of(men[1]) or _pose_of(men[0]).size() < 9)
	_check(other_bones == 0 and men[1].stood == 240, "ST1 beside him: posed in %d of 240 frames, in %d of them a bone stood otherwise" % [men[1].stood, other_bones])
	for at: Array in [["behind his back at 30 m", Vector3(0, 1.7, 30), Vector3(0, 1.7, 60)], ["a mile off", Vector3(0, 1.7, 1600), Vector3(0, 1.2, 0)]]:
		cam.look_at_from_position(at[1], at[2])
		var before := men[1].stood
		var clock := men[1]._clock
		var other := men[0]._clock
		for i in 600:
			men[0].encounter_tick(DT)
			men[1].stand_tick(DT)
			if planted:
				men[1]._stand_due = fmod(men[1]._stand_due, DT * 2.0) if men[1].stood % 2 == 0 else men[1]._stand_due
		var lost := (men[0]._clock - other) - (men[1]._clock - clock) - men[1]._stand_due
		var n := men[1].stood - before
		_check(n > 15 and n < 40 and absf(lost) < 0.001, "ST2 %s: posed %d times in ten seconds, %.4f s of his time lost" % [at[0], n, lost])
	cam.look_at_from_position(Vector3(0, 1.7, 5), Vector3(0, 1.2, 0))
	var stood := men[1].stood
	men[0].encounter_tick(DT)
	men[1].stand_tick(DT)
	var off := _apart(men[0], men[1])
	_check(men[1].stood == stood + 1 and off < 0.05, "ST3 turned to: posed in that frame, %.4f rad from the one posed all along" % off)
	await _levies(cam)
	print("STAND TICK: %s" % ("PASS" if _fails == 0 else "FAIL (%d)" % _fails))
	quit(_fails)


## The line a company is mustered into, twice: one as the field ticks it, one posed in every frame.
func _levies(cam: Camera3D) -> void:
	var lines: Array[ValleyMusterField] = []
	for i in 2:
		var h := Host.new()
		root.add_child(h)
		var f := ValleyMusterField.new()
		f.host = h
		f.auto_tick = false
		h.add_child(f)
		f._field_pos = Vector3.ZERO
		f._host_row = {"id": 3, "troops": 600, "name": "", "leader": "", "realm_name": "the realm"}
		f._last_tick = 7                       # the same day: the host is still out
		f._acc = -1.0e6
		f._build_line(3)
		lines.append(f)
	cam.look_at_from_position(Vector3(0, 1.7, 5), Vector3(0, 1.2, -4))
	await process_frame
	var n := lines[0].levy_bodies.size()
	var otherwise := 0
	for i in 240:
		lines[0].tick(DT)
		for k in n:
			var a: EncounterActor = lines[1].levy_bodies[k]
			a.targets = []
			a.move_speed_now = 0.0
			a.encounter_tick(DT)
			otherwise += int(_pose_of(lines[0].levy_bodies[k]) != _pose_of(a))
	var stood: int = (lines[0].levy_bodies[0] as EncounterActor).stood
	_check(n >= 4 and otherwise == 0 and stood == 240, "ST4 the levy's %d men beside him: posed in %d of 240 frames, otherwise %d times" % [n, stood, otherwise])
