extends SceneTree
## RigActor._slip_out (the finer step of a man held under something that leans over him) lets nobody through anything:
##   SO1  pressed for ten seconds, walking and running, straight and aslant, against a wall, its corner, a closed door, a gate's bars, a
##        fence, the seam of two bodies, a slope of 50 degrees and a wall at the top of a slope of 40, he ends on the side he began
##   SO2  planted: the same step taken without asking whether the way is free brings men through
##   SO3  it is asked for only by one who wants to go and gets nowhere: not by one who stands, nor by one who walks in the open
## `-- cost` measures what it takes a crowd of 24 at a wall; `-- planted` runs SO2 and SO3 alone.
## godot --headless --fixed-fps 60 --path game --script res://actors/player/tests/test_slip_out.gd [-- cost|planted]

const LANE_M := 12.0
const ASLANT := [0.0, 0.6, -0.6]
const THINGS := ["wall", "corner", "door", "bars", "fence", "seam", "slope", "wall on a slope"]

var _fails := 0
var _host := Node3D.new()
var _mat := StandardMaterial3D.new()


## One that counts how often he asks.
class Asker extends RigActor:
	var asked := 0
	var usec := 0

	func _slip_out(before: Vector3, want: Vector3, dt: float) -> void:
		var was := global_position
		var t := Time.get_ticks_usec()
		super(before, want, dt)
		usec += Time.get_ticks_usec() - t
		asked += 1 if was != global_position else 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	_fails += 0 if good else 1
	print("%s %s" % ["ok  " if good else "FAIL", what])


func _box(at: Vector3, size: Vector3, turn := Basis.IDENTITY) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	b.add_child(cs)
	b.transform = Transform3D(turn, at)
	_host.add_child(b)


## The thing stands across z = 0 of its lane; he comes from z > 0 and walks toward -z.
func _build(what: String, x: float) -> void:
	_box(Vector3(x, -0.5, 0), Vector3(LANE_M, 1, 30))
	for side0: float in [-0.5, 0.5]:                   # nobody goes round it, nor back
		_box(Vector3(x + side0 * LANE_M, 4.0, 0), Vector3(0.5, 10, 30))
	match what:
		"wall":
			_box(Vector3(x, 1.5, 0), Vector3(LANE_M - 1.0, 3, 0.25))
		"corner":                                  # inside: two walls that meet before him
			for side: float in [-1.0, 1.0]:
				_box(Vector3(x + side * 2.0, 1.5, 2.0), Vector3(5.8, 3, 0.25), Basis(Vector3.UP, side * PI * -0.25))
		"door":                                    # a leaf of 6 cm between two posts, a crack of 1 cm all round
			_box(Vector3(x, 1.05, 0), Vector3(0.98, 2.08, 0.06))
			for side: float in [-1.0, 1.0]:
				_box(Vector3(x + side * 3.0, 1.5, 0), Vector3(5.0, 3, 0.25))
		"bars":                                    # 6 cm thick, 20 cm apart
			for i in 58:
				_box(Vector3(x - 5.7 + 0.2 * float(i), 1.5, 0), Vector3(0.06, 3, 0.06))
		"fence":
			for i in 6:
				_box(Vector3(x - 5.0 + 2.0 * float(i), 0.7, 0), Vector3(0.14, 1.4, 0.14))
			for y: float in [0.45, 0.85, 1.25]:
				_box(Vector3(x, y, 0), Vector3(LANE_M - 1.0, 0.1, 0.06))
		"seam":                                    # two bodies, 4 mm between them
			for side: float in [-1.0, 1.0]:
				_box(Vector3(x + side * 2.752, 1.5, 0), Vector3(5.5, 3, 0.25))
		"slope":
			_box(Vector3(x, 0, 0) + Basis(Vector3.RIGHT, deg_to_rad(50.0)) * Vector3(0, -0.5, -4.0), Vector3(LANE_M - 1.0, 1, 8), Basis(Vector3.RIGHT, deg_to_rad(50.0)))
		"wall on a slope":
			_box(Vector3(x, 0, 2.0) + Basis(Vector3.RIGHT, deg_to_rad(40.0)) * Vector3(0, -0.5, -4.0), Vector3(LANE_M - 1.0, 1, 8), Basis(Vector3.RIGHT, deg_to_rad(40.0)))
			_box(Vector3(x, 3.0, 0), Vector3(LANE_M - 1.0, 8, 0.25))


## [who came through, how often the finer step was taken]
func _press(run: bool, blind_m: float, slip := true) -> Array:
	var men: Array[PlayerController] = []
	var whose: Array[String] = []
	for k in THINGS.size():
		for a: float in ASLANT:
			var m := RigWorld.spawn_player(_host, Vector3(float(k) * LANE_M, 0.02, 3.4), 0.0, _mat, _mat)
			m.cam_yaw = a
			if not slip:
				m.actor.slip_look_m = 0.0
			m.actor.collision_mask = 1                 # the three in one lane do not stand in each other's way
			men.append(m)
			whose.append("%s, %.1f aslant" % [THINGS[k], a])
	for _i in 10:
		await physics_frame
	Input.action_press(&"move_forward")
	if run:
		Input.action_press(&"sprint")
	var was := PackedVector3Array()
	was.resize(men.size())
	for f in 600:
		for i in men.size():
			var a := men[i].actor
			if blind_m > 0.0 and f > 0 and a.global_position.distance_to(was[i]) < 0.004:
				a.global_position -= Vector3(sin(men[i].cam_yaw), 0, cos(men[i].cam_yaw)) * blind_m
			was[i] = a.global_position
		await physics_frame
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	var through: Array[String] = []
	var near := 0
	for i in men.size():
		var p := men[i].actor.global_position
		var slope := whose[i].begins_with("slope")
		if (p.y > 1.2 if slope else p.z < 0.0) or p.y < -0.5 or absf(p.x - floorf(float(i) / float(ASLANT.size())) * LANE_M) > LANE_M * 0.5:
			through.append(whose[i])
		near += 1 if p.z < 2.6 else 0
		men[i].free()
	await physics_frame
	return [through, near]


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	root.add_child(_host)
	for k in THINGS.size():
		_build(THINGS[k], float(k) * LANE_M)
	if "cost" in OS.get_cmdline_user_args():
		await _cost()
		quit(0)
		return
	for run: bool in ([] if "planted" in OS.get_cmdline_user_args() else [false, true]):
		var got := await _press(run, 0.0)
		var bare := await _press(run, 0.0, false)          # a slope of 50 degrees some climb by their step alone: that is not judged here
		var more: Array = (got[0] as Array).filter(func(w: String) -> bool: return not w in (bare[0] as Array) or not w.begins_with("slope"))
		_ok(more.is_empty() and int(got[1]) == THINGS.size() * ASLANT.size(), "SO1 %s ten seconds against %d things from three sides, all %d reached them, none is through: %s (up the slope with it: %d, without: %d)" % ["running" if run else "walking", THINGS.size(), got[1], more, (got[0] as Array).size() - more.size(), (bare[0] as Array).size()])
	# (A blind step of one tick's length the engine pushes out again by itself; one as long as he is wide it does not.)
	RigActor.steps_ask = false                     # (nor may the step itself ask whether he could stand there)
	var blind := await _press(false, 0.7)
	RigActor.steps_ask = true
	var held := THINGS.filter(func(t: String) -> bool: return not (blind[0] as Array).any(func(w: String) -> bool: return w.begins_with(t + ",")))
	_ok(held.is_empty(), "SO2 planted: with the way not asked for %d are through, some at every kind of thing; not at: %s" % [(blind[0] as Array).size(), held])
	# SO3: who stands and who walks freely never takes the finer step.
	var a := Asker.new()
	_host.add_child(a)
	a.global_position = Vector3(0, 0.02, 14.0)
	a.setup(RigParts.villager(), RigWorld.style(&"default"), _mat, _mat)
	a.slot = 0
	var pc := PlayerController.new()
	a.add_child(pc)
	pc.attach(a)
	pc.cam_yaw = 0.0
	for f in 240:
		if f == 120:
			Input.action_press(&"move_forward")
		await physics_frame
	Input.action_release(&"move_forward")
	_ok(a.global_position.z < 11.0, "SO3 he walked: to %s" % a.global_position.snappedf(0.01))
	_ok(a.asked == 0, "SO3 standing two seconds and walking two in the open he takes it %d times" % a.asked)
	print("SLIP OUT %s, %d fails" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)


## 24 men at a wall: what the finer step's asking costs all of them together in a tick.
func _cost() -> void:
	var men: Array[Asker] = []
	for i in 24:
		var a := Asker.new()
		_host.add_child(a)
		a.global_position = Vector3(-4.6 + 0.4 * float(i), 0.02, 0.6)
		a.setup(RigParts.villager(), RigWorld.style(&"default"), _mat, _mat)
		a.collision_mask = 1
		var pc := PlayerController.new()
		a.add_child(pc)
		pc.attach(a)
		pc.cam_yaw = 0.0
		men.append(a)
	Input.action_press(&"move_forward")
	for _i in 60:
		await physics_frame
	for a in men:
		a.usec = 0
	for _i in 600:
		await physics_frame
	Input.action_release(&"move_forward")
	var sum := 0
	for a in men:
		sum += a.usec
	print("COST 24 at a wall for ten seconds: %.1f microseconds a tick for all of them, at %s" % [float(sum) / 600.0, men[3].global_position.snappedf(0.01)])
