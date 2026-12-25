extends SceneTree
## A dodge has feet (RigAnimator._dodge_legs, RigCombatMotion.dodge_body): six ways, by each table (third person, first
## person) and with none.
##   DF1  no sole goes into the ground, and in the roll neither does the head
##   DF2  a foot that stands does not slide: while it is on the ground it stays on its spot
##   DF3  his feet are under him again when it is over
##   DF4  against a wall the foot does not go into it further than his body stands from it
##   DF5  planted: with the legs as the keys have them the soles are in the ground
##   godot --headless --path game --script res://actors/player/tests/test_dodge_feet.gd

const DT := 1.0 / 60.0
const IN_GROUND := 0.03          # m
const SLIDES := 0.02             # m in a tick
const WAYS := {left = Vector3(1, 0, 0), right = Vector3(-1, 0, 0), ahead = Vector3(0, 0, 1), back = Vector3(0, 0, -1),
	ahead_left = Vector3(0.6, 0, 0.8), back_right = Vector3(-0.8, 0, -0.6)}

var _fails := 0
var _n := 0
var _root3: Node3D
var _at := 0.0
var _ids := 7600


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


func _dodge(view: String, way: Vector3, steps := true, wall := false) -> Dictionary:
	_at += 14.0
	_box(Vector3(_at - 6, -1, -6), Vector3(_at + 6, 0, 6))
	if wall:
		_box(Vector3(_at + 0.7, 0, -6), Vector3(_at + 2, 3, 6))
	_ids += 1
	var mat := StandardMaterial3D.new()
	var a := RigWorld.spawn_actor(_root3, Vector3(_at, 0.02, 0), 0.0, mat, mat, RigParts.villager(), &"blade", _ids)
	a.standalone = false
	a.anim.dodge_steps = steps
	if view != "":
		a.fsm.set_tuning(CombatProfiles.resolve("arming_sword", view), "arming_sword", CombatProfiles.doc().get("shared", {}) as Dictionary)
	for i in 40:
		a.tick(DT)
		await physics_frame
	var feet: Array[Node3D] = [a.rig.bones[&"foot_l"] as Node3D, a.rig.bones[&"foot_r"] as Node3D]
	var stands := feet[0].global_position.y
	var r := {low = 99.0, head = 99.0, slip = 0.0, ends = 0.0, over = -99.0, kind = "", went = 0.0}
	var from := a.global_position
	var was: Array[Vector3] = [feet[0].global_position, feet[1].global_position]
	var ok := a.dodge(a.global_transform.basis * way)
	r.kind = String(a.anim.dodge_kind()) if ok else "refused"
	var rolls := false
	for i in 50:
		a.tick(DT)
		await physics_frame
		var on := a.fsm.state == ActionFSM.State.DODGE
		rolls = r.kind == "roll" and absf(way.z) >= 0.5
		for f in 2:
			var at := feet[f].global_position
			r.low = minf(r.low, at.y - stands)
			if wall:
				r.over = maxf(r.over, at.x - _at - 0.7)
			if on and not rolls and at.y - stands < 0.012 and was[f].y - stands < 0.012 and i > 4 and i < 22:
				r.slip = maxf(r.slip, Vector2(at.x - was[f].x, at.z - was[f].z).length())
			was[f] = at
		if OS.has_environment("DF_TRACE"):
			print("   %s %02d st %d u %.2f l %.3f r %.3f hips %.3f gone %.2f left %.2f plant %.2f rot %.2f kn %.2f up %.2f" % [view, i, a.fsm.state, a.fsm.clip_t / 0.42, feet[0].global_position.y - stands, feet[1].global_position.y - stands, (a.rig.bones[&"hips"] as Node3D).global_position.y, a.anim.dodge_gone, a.anim.dodge_left, a.anim.plant_w, a.rig._body.rotation.x, (a.rig.bones[&"lower_leg_l"] as Node3D).global_position.y, (a.rig.bones[&"upper_leg_l"] as Node3D).global_position.y])
		r.head = minf(r.head, (a.rig.bones[&"head"] as Node3D).global_position.y)
	r.went = (a.global_position - from).length()
	for f in 2:
		var d := feet[f].global_position - a.global_position
		r.ends = maxf(r.ends, Vector2(d.x, d.z).length())
	a.queue_free()
	return r


func _run() -> void:
	_root3 = Node3D.new()
	root.add_child(_root3)
	for view: String in ["tp", "fp", ""]:
		for n: String in WAYS:
			var r := await _dodge(view, WAYS[n])
			var who := "%s, %s (%s, %.2f m)" % [view if view != "" else "no table", n, r.kind, r.went]
			_ok("DF1", r.kind != "refused" and r.low > -IN_GROUND and r.head > 0.05, "%s: the lowest sole %.3f m, the head's joint %.2f" % [who, r.low, r.head])
			_ok("DF2", r.slip < SLIDES, "%s: a standing foot slides %.3f m in a tick at most" % [who, r.slip])
			_ok("DF3", r.ends < 0.45, "%s: at the end a foot is %.2f m from the middle of him" % [who, r.ends])
	var w := await _dodge("tp", WAYS.left, true, true)
	_ok("DF4", w.over < 0.06, "against a wall 0.7 m off: a foot %.2f m past its face" % w.over)
	var bare := await _dodge("tp", WAYS.left, false)
	_ok("DF5", bare.low < -IN_GROUND, "planted, without the steps the lowest sole is %.3f m" % bare.low)
	print("DODGE FEET: %s (%d of %d)" % ["PASS" if _fails == 0 else "FAIL", _n - _fails, _n])
	quit(_fails)
