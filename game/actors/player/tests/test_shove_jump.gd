extends SceneTree
## A shove goes through the man, a jump has arms, and crouched the lens goes down with him.
##   SV1  the off hand (shield on it, or empty) is drawn in and driven out by DRIVE_M or more, seen from where he stands, for a
##        blade, a mace and a two-handed haft; the trunk goes with it and the front foot steps out and comes back
##   SV2  it is out while it can hit (ActionFSM active), no sole goes into the ground
##   SV3  first person: the board goes from the lower left to the middle of the view and away from the eye; an empty hand comes up
##   SV4  planted: without the body's share the drive is shorter than DRIVE_M
##   JP1  off the ground his arms leave where he carried them, and are back when he has landed
##   godot --headless --path game --script res://actors/player/tests/test_shove_jump.gd

const DT := 1.0 / 60.0
const SHOVE_HIGH_M := 0.2
const DRIVE_M := 0.36

var _fails := 0
var _n := 0
var _root3: Node3D
var _at := 0.0
var _ids := 7900


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("  [%s] %s :: %s" % ["PASS" if c else "FAIL", id, what])
	_n += 1
	_fails += 0 if c else 1


func _man(family: StringName, stance: StringName) -> RigActor:
	_at += 14.0
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = Vector3(12, 1, 12)
	s.shape = x
	b.add_child(s)
	_root3.add_child(b)
	b.global_position = Vector3(_at, -0.5, 0)
	_ids += 1
	var mat := StandardMaterial3D.new()
	var a := RigWorld.spawn_actor(_root3, Vector3(_at, 0.02, 0), 0.0, mat, mat, RigParts.villager(), family, _ids)
	a.standalone = false
	if stance != &"":
		a.set_weapon_stance(stance)
	return a


func _shove(family: StringName, stance: StringName, plain := false) -> Dictionary:
	var a := _man(family, stance)
	for i in 40:
		a.tick(DT)
		await physics_frame
	var hand := a.rig.bones[&"hand_l"] as Node3D
	var foot := a.rig.bones[&"foot_l"] as Node3D
	var stands := foot.global_position
	var r := {back = 99.0, out = -99.0, live = -99.0, step = 0.0, low = 99.0, lean = 0.0, ends = 0.0, high = 0.0, face = Vector3.ZERO}
	a.command(&"shove", {})
	r.did = a.fsm.state == ActionFSM.State.SHOVE
	for i in 50:
		a.tick(DT)
		if plain:                               # what the keys alone do: the hand as it is on the trunk, the trunk standing
			var at := (a.rig.bones[&"torso"] as Node3D).global_transform.affine_inverse() * hand.global_position
			r.out = maxf(r.out, at.z)
			r.back = minf(r.back, at.z)
		else:
			var z := hand.global_position.z
			r.back = minf(r.back, z)
			r.out = maxf(r.out, z)
			if a.fsm.is_active():
				if z >= r.live:
					r.face = hand.global_basis.x.normalized()       # the way the board looks
					r.high = hand.global_position.y - (a.rig.bones[&"torso"] as Node3D).global_position.y
				r.live = maxf(r.live, z)
		r.step = maxf(r.step, foot.global_position.z - stands.z)
		r.low = minf(r.low, minf(foot.global_position.y, (a.rig.bones[&"foot_r"] as Node3D).global_position.y) - stands.y)
		r.lean = maxf(r.lean, rad_to_deg((a.rig.bones[&"torso"] as Node3D).global_basis.y.angle_to(Vector3.UP)))
		await physics_frame
	r.ends = absf(foot.global_position.z - stands.z)
	a.queue_free()
	return r


func _run() -> void:
	_root3 = Node3D.new()
	root.add_child(_root3)
	for row: Array in [["blade", &"blade", &""], ["shield", &"blade", &"shield_guard"], ["great axe", &"heavy", &""]]:
		var r := await _shove(row[1], row[2])
		_ok("SV1", r.did and r.out - r.back > DRIVE_M and r.step > 0.2 and r.ends < 0.05 and r.lean > 12.0,
			"%s: driven %.2f m, the foot steps %.2f m and ends %.2f off, the trunk leans %.0f degrees" % [row[0], r.out - r.back, r.step, r.ends, r.lean])
		_ok("SV2", r.live > r.out - 0.05 and r.low > -0.03, "%s: %.2f m of it while it can hit, the lowest sole %.3f m" % [row[0], r.live - r.back, r.low])
		if row[0] == "shield":
			_ok("SV5", r.high > SHOVE_HIGH_M and r.face.z > 0.85 and absf(r.face.y) < 0.35, "the shield lands upright at the chest: the fist %.2f m over the trunk's foot, its face looks %s" % [r.high, r.face])
	var bare := await _shove(&"blade", &"shield_guard", true)
	_ok("SV4", bare.out - bare.back < DRIVE_M, "planted, the arm alone: %.2f m" % (bare.out - bare.back))
	var c: Dictionary = (_man(&"blade", &"")).style.clip(&"blade_shove")
	for kind: StringName in [&"heater_shield", &"round_shield", &"tower_shield"]:
		var home: Vector3 = ViewStances.board(kind, &"ready").centre
		var hit: Vector3 = ViewStances.board_shove(kind, RigCombatMotion.shove_env(c, 0.25)).centre
		var px := func(p: Vector3) -> float: return p.x / -p.z
		_ok("SV3", absf(px.call(hit)) < absf(px.call(home)) * 0.5 and hit.z < home.z - 0.15, "%s: from %.2f to %.2f across the view, %.2f m further off" % [kind, px.call(home), px.call(hit), home.z - hit.z])
	var up: Vector3 = ViewStances.off(&"empty", &"push").grip
	var mid: Vector3 = ViewStances.board_shove(&"heater_shield", Vector2(0, 1)).centre
	_ok("SV3", mid.y / -mid.z > -0.40, "a shield comes up to %.2f of the view" % (mid.y / -mid.z))
	_ok("SV3", up.y / -up.z > -0.35, "an empty hand comes up to %.2f of the view" % (up.y / -up.z))

	var j := _man(&"blade", &"")
	for i in 40:
		j.tick(DT)
		await physics_frame
	var fist := j.rig.bones[&"hand_r"] as Node3D
	var rel := func() -> Vector3: return (j.rig.bones[&"hips"] as Node3D).global_transform.affine_inverse() * fist.global_position
	var rest: Vector3 = rel.call()
	var most := 0.0
	j.command(&"jump", {})
	for i in 40:
		j.tick(DT)
		if not j.is_on_floor():
			most = maxf(most, (rel.call() as Vector3).distance_to(rest))
		await physics_frame
	for i in 60:
		j.tick(DT)
		await physics_frame
	_ok("JP1", most > 0.08 and (rel.call() as Vector3).distance_to(rest) < 0.05, "in a jump the fist moves %.2f m from its carry and ends %.2f off it" % [most, (rel.call() as Vector3).distance_to(rest)])
	print("SHOVE JUMP: %s (%d of %d)" % ["PASS" if _fails == 0 else "FAIL", _n - _fails, _n])
	quit(_fails)
