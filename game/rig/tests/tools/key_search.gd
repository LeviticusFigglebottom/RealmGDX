extends SceneTree
## Redraws swing keys (RigStances) by trying small changes and playing the whole blow each time, judged by the gates' own
## measures: wrists (test_hand_grip), edge, meet, thrust line, ground and shield (test_weapon_fit), arms out of the chest
## (test_arm_clear), both hands on a two-handed haft (test_hand_grip) and, with face=1, off the face in the wind-up (test_windup_pose_face). A change costs a little by itself,
## so the drawing stays where it was drawn unless a measure needs it. Prints the keys to paste; it writes nothing. What
## it finds must still be looked at: it knows nothing of how a pose reads.
## Args: runs=<arch>[+<shield>]:<dir>:<0|1>,...  keys=<key>[:r|l|rl|b],...  iter=300  seed=1  step=1.0  face=1  hold=0.15 (the cost of moving)
const DT := 1.0 / 60.0
const Fit := preload("res://rig/tests/test_weapon_fit.gd")
const Arm := preload("res://rig/tests/test_arm_clear.gd")
const Face := preload("res://rig/tests/test_windup_pose_face.gd")

var _fit: Object
var _arm: Object
var _face: Object
var _actors := {}
var _with_face := false
var _high := false
var _base := {}                 # run -> the tip at the meeting, before any change
var _rng := RandomNumberGenerator.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var runs: Array = []
	var keys: Array = []
	var iter := 300
	var step := 1.0
	var hold := 0.15
	_rng.seed = 1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("runs="):
			runs = Array(a.substr(5).split(","))
		elif a.begins_with("keys="):
			keys = Array(a.substr(5).split(","))
		elif a.begins_with("iter="):
			iter = int(a.substr(5))
		elif a.begins_with("seed="):
			_rng.seed = int(a.substr(5))
		elif a.begins_with("step="):
			step = float(a.substr(5))
		elif a.begins_with("hold="):
			hold = float(a.substr(5))
		elif a == "high=1":
			_high = true
		elif a == "face=1":
			_with_face = true
	FigureModel.enabled = false
	_fit = Fit.new()
	_arm = Arm.new()
	_face = Face.new()
	_face.inset_k = 0.0
	var stage := Node3D.new()
	root.add_child(stage)
	var mat := StandardMaterial3D.new()
	for r: String in runs:
		var kit := r.get_slice(":", 0)
		if not _actors.has(kit):
			var actor: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, mat, GearLayers.hero_desc(&"soldier"))
			actor.standalone = false
			actor.set_physics_process(false)
			var held: Array = _fit._arm(actor, kit.get_slice("+", 0), kit.get_slice("+", 1) if kit.contains("+") else "")
			_actors[kit] = [actor, held[0], held[1]]
			for i in 60:
				_tick(actor)
	await process_frame
	var orig := {}
	var parts := {}
	for k: String in keys:
		var n := k.get_slice(":", 0)
		parts[n] = k.get_slice(":", 1) if k.contains(":") else "r"
		orig[n] = _spec(n)
	var best := orig.duplicate(true)
	var said: Array[String] = []
	var cost := _cost(runs, said) + _stoop(orig)
	print("SEARCH start %.3f: %s" % [cost, "; ".join(said)])
	var t0 := Time.get_ticks_msec()
	for i in iter:
		var heat := step * lerpf(1.0, 0.25, float(i) / float(iter))
		var cand := best.duplicate(true)
		var n: String = cand.keys()[_rng.randi() % cand.size()]
		cand[n] = _nudge(cand[n], parts[n], heat)
		_put(cand)
		var c := _cost(runs) + hold * _moved(orig, cand) + _stoop(cand)
		if c < cost - 1e-5:
			cost = c
			best = cand
	_put(best)
	said.clear()
	var last := _cost(runs, said)
	print("SEARCH end %.3f (%.3f with the moves), %d tries, %.0f s: %s" % [last, cost, iter, (Time.get_ticks_msec() - t0) / 1000.0, "; ".join(said)])
	for n: String in best:
		print("KEY &\"%s\": %s" % [n, _print_spec(best[n], parts[n])])
	stage.queue_free()
	_fit.free()
	_arm.free()
	_face.free()
	await process_frame
	quit()


## A key as authored, or a stance's as "stance/<name>/<ready|block|rest>".
func _spec(n: String) -> Dictionary:
	if n.begins_with("stance/"):
		return (((RigStances.STANCES[StringName(n.get_slice("/", 1))] as Dictionary)[n.get_slice("/", 2)]) as Dictionary).duplicate(true)
	return (RigStances.ATTACKS.get(StringName(n), RigStances.CLASS_ATTACKS.get(StringName(n), {})) as Dictionary).duplicate(true)


func _put(set_: Dictionary) -> void:
	for n: String in set_:
		var at := "spec/" + n.trim_prefix("stance/") if n.begins_with("stance/") else "spec/" + n
		RigStances._cache[StringName(at)] = RigPoseKit.canon(set_[n])


func _r(s: float) -> Vector3:
	return Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn()) * s


func _nudge(sp: Dictionary, part: String, k: float) -> Dictionary:
	var out := sp.duplicate(true)
	for side: String in ["r", "l"]:
		if not part.contains(side) or not out.has(side):
			continue
		var a: Dictionary = out[side]
		var what := _rng.randi() % 4
		if what == 0 or what == 3:
			var p := "fist" if a.has("fist") else "wrist"
			a[p] = (a[p] as Vector3) + _r(0.6 * k)
		if a.has("fwd") and (what == 1 or what == 3):
			var turn := Basis(_r(1.0).normalized(), _rng.randfn() * 0.18 * k)
			a.fwd = (turn * (a.fwd as Vector3)).normalized()
			a.up = turn * (a.get("up", Vector3.UP) as Vector3)
		if a.has("fwd") and (what == 2 or what == 3):
			a.up = Basis((a.fwd as Vector3).normalized(), _rng.randfn() * 0.35 * k) * (a.get("up", Vector3.UP) as Vector3)
		elif a.has("out") and what != 0:
			a.out = (Basis(_r(1.0).normalized(), _rng.randfn() * 0.2 * k) * (a.out as Vector3)).normalized()
		if _rng.randf() < 0.3:
			a.pole = (a.get("pole", Vector3(0.6 * (-1.0 if side == "r" else 1.0), -0.6, -0.5)) as Vector3) + _r(0.3 * k)
	if part.contains("b") and _rng.randf() < 0.4:
		for b: String in ["torso", "hips"]:
			if out.has(b):
				var v: Vector3 = out[b]
				out[b] = Vector3(v.x + _rng.randfn() * 2.0 * k * (1.0 if b == "torso" else 0.0), v.y + _rng.randfn() * 4.0 * k, v.z)
	return out


## high=1: a hoist over the head stays one: the fist at 8.6 voxels or more, the weapon within 32 degrees of upright.
func _stoop(set_: Dictionary) -> float:
	var m := 0.0
	if _high:
		for n: String in set_:
			var r: Dictionary = set_[n].r
			if n.ends_with("_low"):       # trailing low behind a turned back
				m += maxf(0.0, (r.fwd as Vector3).normalized().y + 0.15) * 20.0 + maxf(0.0, (r.fist as Vector3).y - 3.0) * 4.0 + maxf(0.0, 50.0 - absf((set_[n].torso as Vector3).y)) * 0.2
				continue
			if n.ends_with("_round"):
				continue
			m += maxf(0.0, 8.6 - (r.fist as Vector3).y) * 4.0 + maxf(0.0, 0.85 - (r.fwd as Vector3).normalized().y) * 20.0
	return m


func _moved(a: Dictionary, b: Dictionary) -> float:
	var m := 0.0
	for n: String in a:
		for side: String in ["r", "l"]:
			if not (a[n] as Dictionary).has(side):
				continue
			var x: Dictionary = a[n][side]
			var y: Dictionary = b[n][side]
			var p := "fist" if x.has("fist") else "wrist"
			m += (x[p] as Vector3).distance_to(y[p]) * 0.3
			for d: String in ["fwd", "out"]:
				if x.has(d):
					m += (x[d] as Vector3).normalized().angle_to((y[d] as Vector3).normalized()) * 1.2
			if x.has("up"):
				m += (x.up as Vector3).normalized().angle_to((y.up as Vector3).normalized()) * 0.2
		for t: String in ["torso", "hips"]:
			if (a[n] as Dictionary).has(t):
				m += (a[n][t] as Vector3).distance_to(b[n][t]) * 0.03
	return m


func _tick(actor: RigActor) -> void:
	actor.fsm.tick(DT)
	actor._pose(actor.anim.evaluate(DT))


func _cost(runs: Array, said: Array[String] = []) -> float:
	var total := 0.0
	for r: String in runs:
		var h: Array = _actors[r.get_slice(":", 0)]
		total += _play(h[0], h[1], h[2], r, said)
	return total


func _play(actor: RigActor, item: Node3D, sh: Node3D, run_: String, said: Array[String]) -> float:
	var arch := run_.get_slice(":", 0).get_slice("+", 0)
	var dir := StringName(run_.get_slice(":", 1))
	actor.fsm.set_block(false)
	actor.anim._stance_key = ""
	actor.anim.t = 0.0                    # the same breath every time, so two plays of one drawing cost the same
	for i in 14:
		_tick(actor)
	actor.vitals.stamina = actor.vitals.max_stamina
	actor.fsm.begin_attack(dir, run_.get_slice(":", 2) == "1", false)
	var tip := item.get_node("Tip") as Node3D
	var was := tip.global_position
	var bend := [0.0, 0.0]
	var bend_at := ["", ""]
	var over := 0.0
	var crossed := 0
	var through := 0.0
	var best := {}
	var low := 1e9
	var line := 0.0
	var skin := 0.0
	var faced := 0
	var off_haft := 0.0             # worst, m
	var off_sum := 0.0
	var two := int(item.get_meta(&"hands", 1)) == 2 and item.get_node_or_null("GripL") != null and arch != "spell_staff"
	for i in 240:
		_tick(actor)
		var st := actor.fsm.state
		if st == ActionFSM.State.IDLE:
			break
		var now := tip.global_position
		var v := (now - was) / DT
		was = now
		for s in 2:
			var sfx := "r" if s == 0 else "l"
			var b := rad_to_deg((actor.rig.bones[StringName("lower_arm_" + sfx)] as Node3D).global_basis.y.angle_to((actor.rig.bones[StringName("hand_" + sfx)] as Node3D).global_basis.y))
			over += maxf(0.0, b - 78.0) * 0.004
			if b > float(bend[s]):
				bend[s] = b
				bend_at[s] = "%s %.2f" % [ActionFSM.State.keys()[st], actor.fsm.clip_t]
		if two:
			var lf := item.global_transform.affine_inverse() * ((actor.rig.bones[&"hand_l"] as Node3D).global_transform * Vector3(0, -HandMesh.FIST, 0))
			var o := Vector2(lf.x, lf.z).length()
			off_haft = maxf(off_haft, o)
			off_sum += maxf(0.0, o - 0.015)
		if st == ActionFSM.State.ACTIVE:
			var bs := item.global_transform.basis.orthonormalized()
			if not best.has("vel") or v.length() > (best.vel as Vector3).length():
				best.merge({vel = v, basis = bs}, true)
			_fit._meet(best, now.z, v, item)
			if float(best.get("meet_reach", -1e9)) == now.z:
				best.at = now
		if i % 2 == 0:
			low = minf(low, _fit._low(item))
			if sh != null and _fit._crosses(item, sh):
				crossed += 1
				through += _through(item, sh)
			var d := _chest(actor)
			line = maxf(line, d.x)
			skin = maxf(skin, d.y)
		if _with_face and st == ActionFSM.State.WINDUP and i % 3 == 0:
			var seen: Array = _face._views_crossing(actor, true)
			seen.pop_back()
			faced += seen.size()
	var edge := 0.0
	if dir == &"thrust":
		edge = Fit._deg((best.basis as Basis).y, best.vel)
	elif GearHolds.edge_of(arch) != &"none":
		for p: Array in [[best.basis, best.vel], [best.meet_basis, best.meet_vel]]:
			var b: Basis = p[0]
			var vv: Vector3 = p[1]
			var e := Fit._deg(b.z, vv - b.y * vv.dot(b.y))
			edge = maxf(edge, minf(e, 180.0 - e) if Fit.either(arch) else e)
	if not _base.has(run_):
		_base[run_] = best.get("at", Vector3.ZERO)
	var off := (best.get("at", Vector3.ZERO) as Vector3).distance_to(_base[run_])
	said.append("%s wrist r %.0f (%s) l %.0f (%s), cross %d, edge %.0f, low %.0f cm, chest %.2f/%.2f, face %d, meets %.0f cm off, left hand %.1f cm off the haft" % [run_, bend[0], bend_at[0], bend[1], bend_at[1], crossed, edge, low * 100.0, line, skin, faced, off * 100.0, off_haft * 100.0])
	return maxf(0.0, float(bend[0]) - 78.0) * 0.15 + maxf(0.0, float(bend[1]) - 78.0) * 0.15 + over + crossed * 0.3 + through * 5.0 + maxf(0.0, edge - 21.0) * 0.1 \
			+ maxf(0.0, -0.012 - low) * 60.0 + maxf(0.0, line - 0.9) * 5.0 + maxf(0.0, skin - 1.5) * 8.0 + faced * 0.4 + maxf(0.0, off - 0.03) * 6.0 \
			+ maxf(0.0, off_haft - 0.015) * 20.0 + off_sum * 2.0


## How far inside the board's outline (m) the part of the weapon that stands in it is: what a change can work down.
func _through(item: Node3D, sh: Node3D) -> float:
	var inv := sh.global_transform.affine_inverse()
	var box := (sh.get_node("Mesh") as MeshInstance3D).mesh.get_aabb()
	var c := (sh.get_node("ShieldCenter") as Node3D).position
	var worst := 0.0
	for p: Vector3 in _fit._points(item):
		var q := inv * p
		if absf(q.z - c.z + 0.03) < 0.03:
			worst = maxf(worst, minf(box.size.x * 0.42 - absf(q.x), box.size.y * 0.40 - absf(q.y - c.y)))
	return worst


## (the arms' line, their surface) into the torso, voxels, as test_arm_clear reads them.
func _chest(actor: RigActor) -> Vector2:
	var out := Vector2.ZERO
	var tm := actor.rig.meshes[&"torso"] as MeshInstance3D
	var tinv := tm.global_transform.affine_inverse()
	var tbox := tm.mesh.get_aabb()
	var vox := Arm.S * actor.rig.global_transform.basis.get_scale().y
	for b: StringName in Arm.ARM:
		var shd := (actor.rig.bones[StringName("upper_arm_" + String(b).right(1))] as Node3D).global_position
		var down := ((actor.rig.bones[Arm.NEXT[b]] as Node3D).global_position - (actor.rig.bones[b] as Node3D).global_position).normalized()
		var pts: Array[Vector3] = _arm._points(actor.rig, b)
		for j in pts.size():
			var p := pts[j]
			if p.distance_to(shd) < Arm.JOINT_VOX * vox or (String(b).begins_with("upper") and (p - shd).dot(down) < Arm.JOINT_VOX * vox):
				continue
			var d: float = _arm._depth(tbox, tinv * p) / vox
			if j < Arm.AXIS_N:
				out.x = maxf(out.x, d)
			else:
				out.y = maxf(out.y, d)
	return out


static func _v(v: Vector3) -> String:
	return "Vector3(%.2f, %.2f, %.2f)" % [v.x, v.y, v.z]


func _print_spec(sp: Dictionary, part: String) -> String:
	var out: Array[String] = []
	for k: String in sp:
		if sp[k] is Dictionary:
			if part.contains(k):
				var a: Array[String] = []
				for q: String in sp[k]:
					a.append("%s = %s" % [q, _v((sp[k][q] as Vector3).normalized() if q in ["fwd", "up", "out"] else sp[k][q])])
				out.append("%s = {%s}" % [k, ", ".join(a)])
		elif part.contains("b") and sp[k] is Vector3:
			out.append("%s = %s" % [k, _v(sp[k])])
	return "  ".join(out)
