extends "res://surfaces/tests/test_leap_out.gd"
## Where a man stoops by himself (RigActor `stoops`): wading, under a roof that keeps him from a step, and nowhere else.
##   ST1  on dry land never: a lintel lower than he is, a cave whose floor rises under a low roof, the same with a blade swung
##   ST2  in the water with the sky over him never: at an upright bank, over the bed's steps, swinging a blade
##   ST3  wading under a low roof over a step: he goes through, and stands up again where there is room
##   ST4  in a fight there: a blow begun before he stoops lands in its own time
##   ST5  planted: without his own stoop the same roof and step hold him
##   godot --headless --path game --script res://surfaces/tests/test_own_stoop.gd

const HIGH := RigActor.HEIGHT
const DRY := WATER + 1.0
const STEP_M := 0.25


## Pushes east for `s` seconds; ticks he was stooped, whether he swung to the end, how far he got.
func _push(a: RigActor, s: float, swing := false) -> Dictionary:
	var r := {low = 0, last = 0, blows = 0, longest = 0}
	var since := 0
	var busy := false
	for i in int(s / DT):
		a.move_dir = Vector3(1, 0, 0)
		a.face_yaw = PI * 0.5
		var idle := a.fsm.state == ActionFSM.State.IDLE
		if busy and idle:
			r.blows += 1
			r.longest = maxi(r.longest, i - since)
			busy = false
		if swing and idle:
			a.vitals.stamina = a.vitals.max_stamina
			a.fsm.begin_attack(&"right", false, false)
			since = i
			busy = true
		a.tick(DT)
		r.low += int(a.crouched)
		if a.crouched:
			r.last = i
		await physics_frame
	return r


## A bed at `bed` with one step up of STEP_M three metres on, and a roof `over` the bed from a metre before the step to a metre and a half behind it.
func _low(at: float, bed: float, over: float) -> void:
	_box(Vector3(at - 8, bed - 1, -4), Vector3(at, bed, 4))
	_box(Vector3(at, bed - 1, -4), Vector3(at + 8, bed + STEP_M, 4))
	if over > 0.0:
		_box(Vector3(at - 1.0, bed + over, -4), Vector3(at + 1.5, bed + over + 0.2, 4))


func _run() -> void:
	_root3 = Node3D.new()
	root.add_child(_root3)
	_swim = SwimController.new(func(p: Vector3) -> float: return WATER if p.y < WATER else -INF)
	var x := 0.0
	for swing: bool in [false, true]:
		var how := ", a blade swung" if swing else ""
		for low: float in [HIGH - 0.3, HIGH + 0.1]:
			x += 20.0
			_low(x, DRY, low)
			await physics_frame
			var a := _man(x, 0.0, DRY, 3.0)
			var r := await _push(a, 4.0, swing)
			_ok("ST1", int(r.low) == 0 and not a.in_water and a.global_position.x < x + 0.1, "dry, a roof %.2f m over the floor and a step under it%s: stooped for %d ticks, stands %.2f before the step" % [low, how, r.low, x - a.global_position.x])
		x += 20.0
		_low(x, WATER - 0.6, 0.0)
		_box(Vector3(x + 4, WATER - 0.6, -4), Vector3(x + 5, WATER + 2.5, 4))
		await physics_frame
		var w := _man(x, 0.0, WATER - 0.6, 3.0)
		var rw := await _push(w, 6.0, swing)
		_ok("ST2", int(rw.low) == 0 and w.in_water and w.global_position.x > x + 3.0, "wading in the open, over the step to a wall%s: stooped for %d ticks, %.2f from the wall" % [how, rw.low, x + 4.0 - w.global_position.x])
	var free := 0
	for swing: bool in [false, true]:
		x += 20.0
		_low(x, WATER - 0.6, HIGH + 0.1)
		await physics_frame
		var a := _man(x, 0.0, WATER - 0.6, 3.0)
		var r := await _push(a, 7.0, swing)
		_ok("ST3", int(r.low) > 0 and a.global_position.x > x + 2.0 and not a.crouched, "wading under the roof%s: stooped for %d ticks, %.2f m behind the step, standing" % [" with a blade swung" if swing else "", r.low, a.global_position.x - x])
		if swing:
			x += 20.0
			_low(x, WATER - 0.6, 0.0)
			await physics_frame
			var b := _man(x, 0.0, WATER - 0.6, 3.0)
			free = int((await _push(b, 7.0, true)).longest)
			_ok("ST4", int(r.blows) >= 3 and int(r.longest) <= free + 1, "%d blows, the longest %d ticks; under the open sky %d" % [r.blows, r.longest, free])
	x += 20.0
	_low(x, WATER - 0.6, HIGH + 0.1)
	await physics_frame
	var held := _man(x, 0.0, WATER - 0.6, 3.0)
	held.stoops = false
	await _push(held, 7.0)
	_ok("ST5", held.global_position.x < x + 0.1, "planted, without his own stoop: he stands %.2f before the step" % (x - held.global_position.x))
	print("OWN STOOP: %d checks, %s" % [_n, "PASS" if _fails == 0 else "%d FAILED" % _fails])
	quit(_fails)
