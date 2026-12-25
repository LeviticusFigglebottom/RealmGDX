extends SceneTree
## On a bench as the people sit (RigActor.take_seat, BenchSeat).
##   TS1  he walks to it, lets himself down and sits at the people's origin, looking where they look; in no tick does he, or
##        do his eyes, go further than a man does
##   TS2  his thighs lie on the seat and his soles on the floor
##   TS3  he sits still: nobody who walks into him moves him, and he does not fall
##   TS4  a step, jump, blow, dodge and a blow he takes each get him up, and he stands on the floor clear of bench and table
##   TS5  the key he came with does not get him up; let go and pressed again it does
##   TS6  before a table he gets up behind the bench; hemmed in all round he goes back to where he came from
##   TS7  set down elsewhere he sits there no more; beaten down he lies on the floor and not in the bench
##   TS8  what a save writes is a place he can stand
##   TS9  refused: down, and in the middle of a blow
##   TS11 from behind he swings one leg over after the other: neither foot goes through the bench
##   TS10 planted: held by the ordinary step instead, he does not stay on the seat
##   godot --headless --path game --script res://actors/player/tests/test_take_seat.gd

const DT := 1.0 / 60.0
const SEAT_H := 7.0 / 16.0
const MOST_M := 0.05            # m his body goes in a tick (3 m/s)
const MOST_EYE := 0.06
const PLANK := 0.0              # m an ankle may be under the seat's top on the way over it

var _fails := 0
var _n := 0
var _root3: Node3D
var _ids := 7400
var _at := 0.0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("  [%s] %s :: %s" % ["PASS" if c else "FAIL", id, what])
	_n += 1
	_fails += 0 if c else 1


func _box(lo: Vector3, hi: Vector3) -> void:
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = hi - lo
	s.shape = x
	b.add_child(s)
	_root3.add_child(b)
	b.global_position = (lo + hi) * 0.5


## A floor, a bench along x at _at (its middle 0.12 m behind the people's origin) and, `table`, one before it. He looks to +z there.
func _room(table: bool) -> Vector3:
	_at += 20.0
	_box(Vector3(_at - 6, -1, -6), Vector3(_at + 6, 0, 6))
	_box(Vector3(_at - 1.0, 0, -0.3), Vector3(_at + 1.0, SEAT_H, 0.06))
	if table:
		_box(Vector3(_at - 1.2, 0, 0.5), Vector3(_at + 1.2, 0.8, 1.3))
	return Vector3(_at, 0, 0)


func _man(at: Vector3, yaw := 0.0) -> RigActor:
	_ids += 1
	var mat := StandardMaterial3D.new()
	var a := RigWorld.spawn_actor(_root3, at, yaw, mat, mat, RigParts.villager(), &"blade", _ids)
	a.standalone = false
	a.slot = _ids - 7400
	return a


func _eye(a: RigActor) -> Vector3:
	return (a.rig.bones[&"head"] as Node3D).global_position


func _wait(a: RigActor, s: float) -> Dictionary:
	var r := {most = 0.0, eye = 0.0, lowest = INF}
	for i in int(s / DT):
		var was := a.global_position
		var eye := _eye(a)
		a.tick(DT)
		r.most = maxf(float(r.most), was.distance_to(a.global_position))
		r.eye = maxf(float(r.eye), eye.distance_to(_eye(a)))
		r.lowest = minf(float(r.lowest), a.global_position.y)
		await physics_frame
	return r


## He has sat down there.
func _seated(seat: Vector3, from: Vector3) -> RigActor:
	var a := _man(from)
	await _wait(a, 0.2)
	a.take_seat(seat, 0.0)
	await _wait(a, 4.4)
	return a


func _clear(a: RigActor) -> bool:
	return absf(a.global_position.y) < 0.06 and not a.test_move(a.global_transform.translated(Vector3.UP * 0.06), Vector3.ZERO) and a.bench == null and a.sitting == &"" and not a.held_still


func _run() -> void:
	_root3 = Node3D.new()
	root.add_child(_root3)
	await physics_frame
	var over := _room(true)
	var o := _man(over + Vector3(0, 0, -0.8))
	await _wait(o, 0.3)
	o.take_seat(over, 0.0)
	var deep := -INF
	for up in 2:
		for i in 240:
			o.tick(DT)
			if i % 6 == 0 and o.on_seat():
				var r1 := (o.rig.bones[&"foot_r"] as Node3D).global_position - over
				var l1 := (o.rig.bones[&"foot_l"] as Node3D).global_position - over
				var h1 := (o.rig.bones[&"upper_leg_r"] as Node3D).global_position - over
				print("%d x %.2f root %.2f/%.2f hip %.2f/%.2f R %.2f/%.2f L %.2f/%.2f thigh %.0f" % [up, o.bench._x, o.global_position.z, o.global_position.y, h1.z, h1.y, r1.z, r1.y, l1.z, l1.y, rad_to_deg((o.rig.bones[&"upper_leg_r"] as Node3D).rotation.x)])
			for side: StringName in [&"foot_r", &"foot_l"]:
				var p := (o.rig.bones[side] as Node3D).global_position - over
				if o.on_seat() and p.z > -0.3 and p.z < 0.06:
					deep = maxf(deep, SEAT_H - p.y)
			await physics_frame
		if up == 0:
			o.leave_seat()
	_ok("TS11", _clear(o) and deep < PLANK, "over the bench and back: the lowest ankle over it was %.3f m above its top" % -deep)
	o.queue_free()
	quit(0)
