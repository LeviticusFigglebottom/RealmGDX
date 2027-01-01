extends SceneTree
## A rider's cloak: at the trot it hangs down behind him, breaks over the saddle and swings as he rises; at the gallop it streams. (Seen in
## a film of 31 December: it stood out behind him like a board at a mere trot.)
##   CR1  halted and trotting its upper half hangs: no further out than HANGS
##   CR2  at the trot its hem swings, and never jumps
##   CR3  at the gallop it streams, clearly further out than at the trot
##   CR5  at the trot it is no board: its last link lies out from the first by BREAKS at least, over the saddle's edge
##   CR6  at the gallop a wave runs down it: the angle between its first link and its last goes to and fro by FLUTTERS
##   CR4  its hem lies on her croup and does not go into it
##   CR7  halted, walking and trotting it lies on her: its hem is no further over her croup than OVER, in any tick
##   PLANT  as it was (cloak_astride_dead): CR3 or CR4 is red
##   godot --headless --fixed-fps 60 --path game --script res://mounts/tests/test_cloak_rider.gd

const Smooth := preload("res://mounts/tests/ride_smooth_stage.gd")
const Sheet := preload("res://tools/motion/stand_sheet.gd")
const HANGS := 0.62                 # rad
const BREAKS := 0.35                # rad
const FLUTTERS := 0.2              # rad
const INTO := 0.04                  # m
const OVER := 0.05                  # m
var _p := 0
var _f := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(gate: String, ok: bool, what: String) -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", gate, what])
	_p += int(ok)
	_f += int(not ok)


func _run() -> void:
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	var stage := Node3D.new()
	root.add_child(stage)
	var g := Smooth.Made.new()
	var hb := HorseBody.new()
	stage.add_child(hb)
	hb.setup("bramble", g, true)
	hb.place(Vector3.ZERO, 0.0)
	var a: RigActor = Sheet.dressed(stage, Sheet.PEOPLE["owner"].merged({worn = ["cloak"], shield = ""}, true))
	a.standalone = true                 # (he ticks as in the game: unticked he stood on her back, and nothing here was a rider's)
	a.slot = 0
	a.collision_layer = 0
	a.collision_mask = 0
	var eye := Camera3D.new()
	hb.add_child(eye)
	eye.position = Vector3(3.0, 1.6, 0.0)
	eye.make_current()
	a.carrier = hb
	hb.rider = a
	hb.mode = &"ridden"
	# (no window: his figure is asked for and his skeleton stood in for, as test_cloak_statures does)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and not a.rig._full:
		await process_frame
		if a.rig.figure != null:
			a.rig._use_full(true)
	if not a.rig._skeleton.is_valid():
		a.rig._skeleton = root.get_world_3d().space
	a.rig.set_process(false)                # (its skin is laid here once a frame: twice, she went at half her pace for the cloak)
	for i in 60:
		await process_frame
	var got := {}
	for dead: bool in [false, true]:
		VoxelRig.cloak_astride_dead = dead
		for gait: String in ["halt", "walk", "trot", "canter", "gallop"]:
			got["%s%s" % [gait, " as it was" if dead else ""]] = await _ride(hb, a, gait)
	for k: String in got:
		print("       %s: %s" % [k, got[k]])
	_ok("CR0", got.trot.seen > 100 and got.gallop.seen > 100, "the cloak was laid in %d and %d ticks" % [got.trot.seen, got.gallop.seen])
	for gait: String in ["halt", "trot"]:
		_ok("CR1", got[gait].laid and got[gait].top < HANGS, "%s: its upper half %.2f rad from the plumb line" % [gait, got[gait].top])
	_ok("CR2", got.trot.swing > 0.02 and got.trot.jump < 0.03, "trot: the hem swings %.3f m, at most %.3f m in a tick" % [got.trot.swing, got.trot.jump])
	_ok("CR5", got.trot.breaks > BREAKS and got["trot as it was"].breaks < BREAKS, "trot: from its first link to its last it bends by %.2f rad; as it was %.2f" % [got.trot.breaks, got["trot as it was"].breaks])
	_ok("CR6", got.gallop.flutter > FLUTTERS and got["gallop as it was"].flutter < FLUTTERS, "gallop: it bends to and fro by %.2f rad; as it was %.2f" % [got.gallop.flutter, got["gallop as it was"].flutter])
	_ok("CR3", got.gallop.hem > got.trot.hem + 0.12 and got.gallop.top > got.trot.top + 0.2, "gallop: the hem %.2f m out, %.2f at the trot; its upper half %.2f and %.2f rad" % [got.gallop.hem, got.trot.hem, got.gallop.top, got.trot.top])
	for gait: String in ["halt", "trot", "canter", "gallop"]:
		_ok("CR4", got[gait].into < INTO, "%s: the hem %.3f m into her croup at most" % [gait, got[gait].into])
	for gait: String in ["halt", "walk", "trot"]:
		_ok("CR7", got[gait].over < OVER, "%s: the hem %.3f m over her croup at most" % [gait, got[gait].over])
	_ok("PLANT", got["gallop as it was"].top < got["trot as it was"].top + 0.2 or got["trot as it was"].into >= INTO, "as it was it neither streams nor lies on her")
	print("CLOAK_RIDER_SUMMARY: passed=%d failed=%d" % [_p, _f])
	stage.queue_free()
	await process_frame
	quit(1 if _f > 0 else 0)


func _ride(hb: HorseBody, a: RigActor, gait: String) -> Dictionary:
	hb.winded = gait == "canter"
	hb.stamina = 45.0 if gait == "canter" else 100.0
	hb.place(Vector3(0.0, 0.0, 3.0), 0.0)
	hb.speed = MountData.gait_speed(StringName(gait)) if gait != "halt" else 0.0
	hb.sprint_t = 5.0
	var r := {laid = false, top = 0.0, breaks = 0.0, hem = 0.0, swing = 0.0, seen = 0, jump = 0.0, into = 0.0, over = -INF, v = 0.0, where = ""}
	var lo := INF
	var hi := -INF
	var least := INF
	var most := -INF
	var was := INF
	var n := 0
	for i in 200:
		a.move_dir = Vector3(0, 0, 1) if gait != "halt" and (gait != "walk" or hb.speed < MountData.gait_speed(&"walk")) else Vector3.ZERO
		a.sprint = gait in ["canter", "gallop"]
		await process_frame
		a.rig._use_full(true)
		a.rig.sync_skin(1.0 / 60.0)
		if i < 80 or a.rig._cloak_a.size() != 3 or not a.rig._sway.has(VoxelRig.CLOAK_LOW):
			continue
		r.laid = a.rig._cloak_laid
		n += 1
		r.top += a.rig._cloak_a[0]
		var l0: Vector3 = a.rig._cloak_links[0].basis.y.normalized()
		var bent := l0.angle_to(a.rig._cloak_links[2].basis.y.normalized())
		r.breaks += bent
		least = minf(least, bent)
		most = maxf(most, bent)
		# (how far its hem is behind the place on his shoulders where it hangs, whichever way his trunk leans)
		var low: Dictionary = a.rig._sway[VoxelRig.CLOAK_LOW]
		var x := hb.global_transform.affine_inverse() * a.rig.global_transform
		var out := (x * (a.rig._cloak_links[0] * (low.at as Vector3))).z - (x * (a.rig._cloak_links[2] * (low.tip as Vector3))).z
		r.hem += out
		lo = minf(lo, out)
		hi = maxf(hi, out)
		r.jump = maxf(r.jump, absf(out - was)) if was != INF else 0.0
		was = out
		# her croup, as drawn: under the hem
		var hem: Vector3 = a.rig.global_transform * (a.rig._cloak_links[2] * (a.rig._sway[VoxelRig.CLOAK_LOW] as Dictionary).tip)
		var rump: Dictionary = hb.cloth_bodies()[0]          # (her back goes up and down at the trot, by a hand's breadth: a fixed height said that the hem was in her)
		var croup: float = (rump.b as Vector3).y + float(rump.r)
		r.over = maxf(r.over, hem.y - croup)
		if croup - hem.y > r.into:
			r.into = croup - hem.y
			var hips := a.rig.global_transform * a.rig.drawn_bone(0).origin
			var tail: Vector3 = hb.global_transform.affine_inverse() * hem
			r.where = "his hips %.2f over the ground, the hem %.2f behind her middle at %.2f; links %s" % [hips.y - hb.global_position.y, -tail.z, tail.y, a.rig._cloak_a]
	r.seen = n
	r.top /= maxf(1.0, n)
	r.breaks /= maxf(1.0, n)
	r.hem /= maxf(1.0, n)
	r.swing = hi - lo
	r.flutter = most - least
	r.v = hb.speed
	return r
