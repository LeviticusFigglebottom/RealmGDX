extends SceneTree
## A cloak near by stands off from gown, legs and what hangs on the belt (VoxelRig._cloak_hangs). Pushed out at once, it falls back
## in its own time. Single pictures never showed what this looks at: with every step it had swung out and in by a foot, like a door.
##   CF1  walking, at a trot's pace, running, and through the start and the stop of each: the hem's way in one frame (HEM_FRAME)
##   CF2  ... and while the pace is steady it does not turn back by more than HEM_TURN
##   CF3  it is never short of what is under it, near by; from further off, in turns, by no more than LATE
##   CF5  in a leap it lies close as he goes up, rises as he falls, its hem after it, and hangs still again a second after the landing
##   CF6  planted: with no air under it (VoxelRig.cloak_board) it does not rise
##   CF4  planted: following each step at once, it is over HEM_FRAME or turns back, at every pace
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_cloak_falls.gd

const Sheet := preload("res://tools/motion/stand_sheet.gd")
const DT := 1.0 / 60.0
const PACES := {"walk": 1.5, "trot": 2.8, "run": 5.0}
const GAIN := 12.0                 # m/s2, how a body gets going and stops
const HEM_FRAME := 0.045           # m
const HEM_TURN := 0.10
const LATE := 0.06

var _n := 0
var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String) -> void:
	_n += 1
	_bad += int(not cond)
	print("  [%s] %s %s" % ["PASS" if cond else "FAIL", id, what])


func _run() -> void:
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	for worn: Array in [["cloak"], ["mail", "cloak"]]:
		var a := await _person(worn)
		var who := "+".join(worn)
		_ok("CF0", a.rig._full and a.rig._sway.has(VoxelRig.CLOAK_LOW), "%s: his near body is there, and the cloak on it" % who)
		if not a.rig._full:
			break
		for pace: String in PACES:
			var r := _go(a, PACES[pace], 0.0)
			_ok("CF1", r.most <= HEM_FRAME, "%s, %s: the hem goes %.0f mm in a frame at most (%d frames after he sets off), a foot %.0f; %s" % [who, pace, r.most * 1000.0, r.at, r.foot * 1000.0, r.by])
			_ok("CF2", r.turns == 0, "%s, %s: it turns back by more than %.0f mm %d times in %.1f s; it hangs between %.0f and %.0f mm out" % [who, pace, HEM_TURN * 1000.0, r.turns, STEADY * DT, r.lo * 1000.0, r.hi * 1000.0])
			var far := _go(a, PACES[pace], 12.0)
			_ok("CF3", r.short <= 0.0005 and far.short <= LATE, "%s, %s: short of what is under it by %.1f mm near by, by %.0f mm at 12 m" % [who, pace, r.short * 1000.0, far.short * 1000.0])
			VoxelRig.cloak_flaps = true
			var p := _go(a, PACES[pace], 0.0)
			VoxelRig.cloak_flaps = false
			_ok("CF4", p.most > HEM_FRAME or p.turns > 0, "%s, %s planted: %.0f mm in a frame, and %d times back" % [who, pace, p.most * 1000.0, p.turns])
		var j := _leap(a)
		_ok("CF5", j.up < 0.02 and j.down > 0.12 and j.late >= 2 and j.end < 0.02 and j.frame < 0.05, "%s, a leap: its hem is lifted %.0f mm going up, %.0f falling, bent the most %d ticks after that; %.0f a second after he landed; %.0f in a frame at most" % [who, j.up * 1e3, j.down * 1e3, j.late, j.end * 1e3, j.frame * 1e3])
		VoxelRig.cloak_board = true
		j = _leap(a)
		VoxelRig.cloak_board = false
		_ok("CF6", j.down < 0.02, "%s, planted, no air under it: %.0f mm" % [who, j.down * 1e3])
		a.queue_free()
	print("CLOAK FALLS: %d of %d" % [_n - _bad, _n])
	quit(1 if _bad > 0 else 0)


func _person(worn: Array) -> RigActor:
	var w: Dictionary = (Sheet.PEOPLE["owner"] as Dictionary).duplicate()
	w.merge({"shield": "", "worn": worn, "dress": "plain"}, true)
	var a := Sheet.dressed(root, w)
	a.anim.ready = false
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and not a.rig._full:
		await process_frame
		if a.rig.figure != null:
			a.rig._use_full(true)
	a.rig.set_process(false)
	if not a.rig._skeleton.is_valid():
		a.rig._skeleton = root.get_world_3d().space       # (nothing is drawn here: any id will do, or the cloak is not worked out)
	return a


func _leap(a: RigActor) -> Dictionary:
	var r := {up = 0.0, down = 0.0, late = 0, end = 0.0, frame = 0.0}
	var y0 := a.position.y
	var vy := 0.0
	var top := 0
	var bent := 0.0
	var was := a.rig._cloak_lift
	for f in 170:
		if f == 30:
			vy = 3.6
		if f >= 30:
			a.position.y = maxf(y0, a.position.y + vy * DT)
			vy = vy - 9.8 * DT if a.position.y > y0 else 0.0
		a.anim.speed = 0.0
		a.anim.local_vel = Vector3.ZERO
		a.anim.on_floor = vy == 0.0
		a.anim.vy = vy
		a.fsm.tick(DT)
		a._pose(a.anim.evaluate(DT))
		a.rig._eye_m = 0.0
		a.rig.sync_skin(DT)
		var lift := a.rig._cloak_lift
		r.frame = maxf(r.frame, absf(lift - was))
		was = lift
		if vy > 0.0:
			r.up = maxf(r.up, lift)
		elif lift > r.down:
			r.down = lift
			top = f
		if a.rig._hem_turn > bent + 0.001:
			bent = a.rig._hem_turn
			r.late = f - top
		r.end = absf(lift)
	a.anim.on_floor = true
	a.anim.vy = 0.0
	return r


## What pushes the cloth out furthest now: how far down the cloak and how far out it is, and how the links hang.
func _pushes(a: RigActor) -> String:
	var most := Vector3(0.0, 0.0, -INF)
	for p in a.rig._cloak_touch:
		if atan2(p.y, p.x) > most.z:
			most = Vector3(p.x, p.y, atan2(p.y, p.x))
	return "pushed %.2f m down, %.2f out (%.2f rad), slant %.2f, links %s" % [most.x, most.y, most.z, a.rig._cloak_slant, a.rig._cloak_a]


## Off, at one pace, and still again. The first second is only to stand; `eye`: how far off he is seen from.
const STAND := 60
const STEADY := 240
func _go(a: RigActor, pace: float, eye: float) -> Dictionary:
	var r := {most = 0.0, at = 0, turns = 0, short = 0.0, lo = INF, hi = 0.0, foot = 0.0, by = ""}
	var speed := 0.0
	var was := NAN
	var feet := [Vector3.INF, Vector3.INF]
	var end := NAN          # the hem where it last turned
	var dir := 0
	for f in STAND + 30 + STEADY + 90:
		speed = move_toward(speed, pace if f >= STAND and f < STAND + 30 + STEADY else 0.0, GAIN * DT)
		a.anim.speed = speed
		a.anim.local_vel = Vector3(0.0, 0.0, speed)
		a.position.z += speed * DT              # (the wind of his own going lifts the cloak: on the spot there is none)
		a.fsm.tick(DT)
		a._pose(a.anim.evaluate(DT))
		a.rig._eye_m = eye
		a.rig.sync_skin(DT)
		var hem := a.rig._cloak_off.x
		if f >= STAND:
			if absf(hem - was) > r.most:
				r.most = absf(hem - was)
				r.at = f - STAND
				r.by = _pushes(a)
			for k in 2:
				var foot := a.rig.drawn_bone(FigureOps.bone_index(&"torso")).affine_inverse() * a.rig.drawn_bone(FigureOps.bone_index([&"foot_r", &"foot_l"][k])).origin
				if feet[k] != Vector3.INF:
					r.foot = maxf(r.foot, foot.distance_to(feet[k]))
				feet[k] = foot
			# what is asked now, whoever's turn it is
			a.rig._eye_m = 0.0
			a.rig._cloak_hangs(0.0)
			r.short = maxf(r.short, a.rig._cloak_want.x - hem)
			a.rig._cloak_off = Vector2(hem, a.rig._cloak_off.y)
		if f >= STAND + 30 and f < STAND + 30 + STEADY:
			r.lo = minf(r.lo, hem)
			r.hi = maxf(r.hi, hem)
			if is_nan(end):
				end = hem
			var by := hem - end
			if dir == 0 or signf(by) == dir:
				if dir != 0 or absf(by) > HEM_TURN:
					dir = int(signf(by))
					end = hem
			elif absf(by) > HEM_TURN:
				r.turns += 1
				dir = -dir
				end = hem
		was = hem
	return r
