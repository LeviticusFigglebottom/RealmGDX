extends SceneTree
## A cloak near by stands off from gown, legs and what hangs on the belt (VoxelRig._cloak_hangs). Pushed out at once, it falls back
## in its own time. Single pictures never showed what this looks at: with every step it had swung out and in by a foot, like a door.
##   CF1  walking, at a trot's pace, running, and through the start and the stop of each: the hem's way in one frame (HEM_FRAME)
##   CF2  ... and while the pace is steady it does not turn back by more than HEM_TURN
##   CF3  it is never short of what is under it, near by; from further off, in turns, by no more than LATE
##   CF5  in a leap it lies close as he goes up, rises as he falls, its hem after it, and hangs still again a second after the landing
##   CF6  planted: with no air under it (VoxelRig.cloak_board) it does not rise
##   CF4  planted: following each step at once, it is over HEM_FRAME or turns back, at every pace
##   CF7  how far it slants: at a walk no more than a cloth in no wind would (SLANT), at a run it streams, yet not like a board: its
##        last link hangs further out than its first by CURVE, and the hem swings with the steps by SWING at least
##   CF8  he stops: within BEGINS of standing still it is on its way in, a second later it hangs, and it has swung out once more, a little
##   CF9  planted: one straight board that comes in slowly (VoxelRig.cloak_stiff), and CF7 and CF8 are red
##   CF10 planted: a boot thrown up behind the hem takes it along at once (VoxelRig.cloak_kicked), and it goes over HEM_FRAME
##   CF11 a boot thrown up faster than cloth gives way (VoxelRig.KICK_PACE) is outside the cloak for no more than AHEAD_S at a time, and at
##        a walk by no more than AHEAD_WALK
##   Each pace is walked in PHASES: how the hem goes hangs on where in his step he sets off and stops.
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_cloak_falls.gd

const Sheet := preload("res://tools/motion/stand_sheet.gd")
const DT := 1.0 / 60.0
const PACES := {"walk": 1.5, "trot": 2.8, "run": 5.0}
const GAIN := 12.0                 # m/s2, how a body gets going and stops
const HEM_FRAME := 0.045           # m
const HEM_TURN := 0.10
const LATE := 0.06
const SLANT := {"walk": Vector2(5.0, 16.0), "trot": Vector2(18.0, 31.0), "run": Vector2(30.0, 42.0)}      # degrees, of the line from shoulder to
                                   # hem: as on the sheet the lead accepted on 30 December, a third less at a walk
                                   # (the walk is RED, 16.9 and CURVE 1.8: the chain of three links was seen in film beside the played cloak and
                                   # accepted by the lead on 1 January 2027; the line stands, it is not moved to what came out)
const CURVE := {"walk": 2.0, "trot": 6.0, "run": 6.0}      # degrees
const AHEAD_S := 0.12              # s
const AHEAD_WALK := 0.03           # m
const PHASES := 4
const TELLS := 6.0                 # degrees: by so much each pace shows in the cloak
const SWING := 0.015               # m
const BEGINS := 0.25               # s: by then a fifth of the way
const HANGS := 0.03                # m: so near to where it comes to rest
const PAST := Vector2(0.004, 0.08) # m: that swing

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
		var outs: Array[float] = []
		for pace: String in PACES:
			var r := _go(a, PACES[pace], 0.0)
			_ok("CF1", r.most <= HEM_FRAME, "%s, %s: the hem goes %.0f mm in a frame at most (%d frames after he sets off), a foot %.0f; %s" % [who, pace, r.most * 1000.0, r.at, r.foot * 1000.0, r.by])
			_ok("CF2", r.turns == 0, "%s, %s: it turns back by more than %.0f mm %d times in %.1f s; it hangs between %.0f and %.0f mm out" % [who, pace, HEM_TURN * 1000.0, r.turns, STEADY * DT, r.lo * 1000.0, r.hi * 1000.0])
			outs.append(r.slant)
			for again in PHASES - 1:
				a._pose(a.anim.evaluate(DT * 7.0))
				var o := _go(a, PACES[pace], 0.0)
				_ok("CF1", o.most <= HEM_FRAME and o.turns == 0 and _settles(o), "%s, %s, phase %d: %.0f mm in a frame, %d times back; %s; %s" % [who, pace, again + 2, o.most * 1000.0, o.turns, o.stops, o.by])
				r.ahead = maxi(r.ahead, o.ahead)
				r.by_far = maxf(r.by_far, o.by_far)
			_ok("CF11", r.ahead * DT <= AHEAD_S and (pace != "walk" or r.by_far <= AHEAD_WALK), "%s, %s: a boot is outside the cloak for %.2f s at most, by up to %.0f mm" % [who, pace, r.ahead * DT, r.by_far * 1000.0])
			_ok("CF7", _slants(r, pace), "%s, %s: it slants %.1f degrees, its last link %.1f more than its first; the hem swings %.0f mm" % [who, pace, r.slant, r.curve, (r.hi - r.lo) * 1000.0])
			_ok("CF8", _settles(r), "%s, from a %s: %s" % [who, pace, r.stops])
			VoxelRig.cloak_stiff = true
			var stiff := _go(a, PACES[pace], 0.0)
			VoxelRig.cloak_stiff = false
			_ok("CF9", not _slants(stiff, pace) and not _settles(stiff), "%s, %s, planted: %.0f degrees, %.0f more; %s" % [who, pace, stiff.slant, stiff.curve, stiff.stops])
			var far := _go(a, PACES[pace], 12.0)
			_ok("CF3", r.short <= 0.0005 and far.short <= LATE, "%s, %s: short of what is under it by %.1f mm near by, by %.0f mm at 12 m" % [who, pace, r.short * 1000.0, far.short * 1000.0])
			VoxelRig.cloak_flaps = true
			var p := _go(a, PACES[pace], 0.0)
			VoxelRig.cloak_flaps = false
			_ok("CF4", p.most > HEM_FRAME or p.turns > 0, "%s, %s planted: %.0f mm in a frame, and %d times back" % [who, pace, p.most * 1000.0, p.turns])
		VoxelRig.cloak_kicked = true
		var kicked := 0.0
		for pace: String in PACES:
			for q in PHASES:
				a._pose(a.anim.evaluate(DT * 7.0))
				kicked = maxf(kicked, _go(a, PACES[pace], 0.0).most)
		VoxelRig.cloak_kicked = false
		_ok("CF10", kicked > HEM_FRAME, "%s, planted, a boot takes it along at once: %.0f mm in a frame" % [who, kicked * 1000.0])
		_ok("CF7", outs[1] - outs[0] >= TELLS and outs[2] - outs[1] >= TELLS, "%s: from shoulder to hem it slants %.0f degrees at a walk, %.0f at a trot, %.0f at a run" % [who, outs[0], outs[1], outs[2]])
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


## How far what is under it stands out through the line of its links (m). (Not the hem's way out against a straight cloak's: a bent one
## ends higher up on the same line.)
func _short_of(a: RigActor) -> float:
	var s: Dictionary = a.rig._sway[VoxelRig.CLOAK_LOW]
	var long := (s.tip as Vector3).distance_to(s.at)
	var worst := 0.0
	for t in a.rig._cloak_touch:
		var at := Vector2.ZERO
		for i in 3:
			var l := long * ((FigureBody.CLOAK_JOINTS[i + 1] if i < 2 else 1.0) - FigureBody.CLOAK_JOINTS[i])
			var end := at + Vector2(cos(a.rig._cloak_a[i]), sin(a.rig._cloak_a[i])) * l
			if t.x <= end.x:                      # (what is lower than its hem is not under it)
				worst = maxf(worst, t.y - (at.y + tan(a.rig._cloak_a[i]) * (t.x - at.x)))
				break
			at = end
	return worst


## What pushes the cloth out furthest now: how far down the cloak and how far out it is, and how the links hang.
func _pushes(a: RigActor) -> String:
	var most := Vector3(0.0, 0.0, -INF)
	for p in a.rig._cloak_touch:
		if atan2(p.y, p.x) > most.z:
			most = Vector3(p.x, p.y, atan2(p.y, p.x))
	return "it is %.2f m long, pushed %.2f m down, %.2f out (%.2f rad), slant %.2f, links %s" % [((a.rig._sway[VoxelRig.CLOAK_LOW] as Dictionary).tip as Vector3).distance_to((a.rig._sway[VoxelRig.CLOAK_LOW] as Dictionary).at), most.x, most.y, most.z, a.rig._cloak_slant, a.rig._cloak_a]


func _slants(r: Dictionary, pace: String) -> bool:
	return r.slant >= SLANT[pace].x and r.slant <= SLANT[pace].y and r.curve >= CURVE[pace] and r.hi - r.lo >= SWING


## The hem after he stands still (r.after: m out, a tick each).
func _settles(r: Dictionary) -> bool:
	var h: PackedFloat32Array = r.after
	var rest := h[h.size() - 1]
	var way := h[0] - rest
	var begun := h.size()
	var near := 0
	for i in h.size():
		if h[i] - rest < way * 0.8:
			begun = mini(begun, i)
		if absf(h[i] - rest) > HANGS:
			near = i + 1
	var low := INF
	var past := 0.0
	for x in h:
		low = minf(low, x)
		past = maxf(past, x - low)
	r.stops = "from %.0f mm out it begins to fall after %.2f s, hangs after %.2f s, %.0f mm out, and swings out again by %.1f mm" % [h[0] * 1e3, begun * DT, near * DT, rest * 1e3, past * 1e3]
	return begun * DT <= BEGINS and near * DT <= 1.0 and past >= PAST.x and past <= PAST.y


## Off, at one pace, and still again. The first second is only to stand; `eye`: how far off he is seen from.
const STAND := 60
const STEADY := 240
func _go(a: RigActor, pace: float, eye: float) -> Dictionary:
	var r := {most = 0.0, at = 0, turns = 0, short = 0.0, lo = INF, hi = 0.0, foot = 0.0, by = "", slant = 0.0, curve = 0.0, stops = "", ahead = 0, by_far = 0.0, after = PackedFloat32Array()}
	var speed := 0.0
	var was := NAN
	var feet := [Vector3.INF, Vector3.INF]
	var end := NAN          # the hem where it last turned
	var dir := 0
	var waits := 0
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
			r.short = maxf(r.short, _short_of(a))
			if eye == 0.0 and not VoxelRig.cloak_kicked:
				var given := a.rig._cloak_kicks.duplicate()
				VoxelRig.cloak_kicked = true
				a.rig._cloak_hangs(0.0)
				VoxelRig.cloak_kicked = false
				var ahead := 0.0
				for q in given.size():
					ahead = maxf(ahead, a.rig._cloak_kicks[q] - given[q])
				a.rig._cloak_kicks = given
				waits = waits + 1 if ahead > 0.01 else 0
				r.ahead = maxi(r.ahead, waits)
				r.by_far = maxf(r.by_far, ahead)
			a.rig._cloak_off = Vector2(hem, a.rig._cloak_off.y)
		if f >= STAND + 30 + STEADY and speed == 0.0:
			r.after.append(hem)
		if f >= STAND + 90 and f < STAND + 30 + STEADY:
			var l := a.rig._cloak_a
			r.slant += rad_to_deg(l[0] * 0.36 + l[1] * 0.32 + l[2] * 0.32) / (STEADY - 60)
			r.curve += rad_to_deg(l[2] - l[0]) / (STEADY - 60)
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
