extends SceneTree
## Who runs bends his arms and drives them (the lead, 1 January 2027: with nothing in hand the forward arm lay level before him, the hand
## open, like somebody who reaches for something). At three paces, over two seconds of his stride:
##   RA1  when a hand is furthest forward, the forearm points up by UP at least
##   RA2  ... and it is no further before his trunk than AHEAD
##   RA3  each elbow goes behind his trunk by BACK
##   RA4  an arm comes forward with the other leg
##   RA5  his empty hands are closed; walking they are open
##   RA6  with a sword in his right hand and no foe near his left arm runs as well, and the right one moves a little; on guard both keep it
##   RA7  the blade he runs with keeps CLEAR from his shins and thighs and its point over the ground, at every pace, alone and with a shield
##   RA8  with a shield, a spear, a bow or a staff the empty hand runs and the other goes along
##   RA9  the town's people run so too
##   PLANT  as it was (RigAnimator.run_reaches): RA1 and RA5 are red
##   godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_run_arms.gd

const Sheet := preload("res://tools/motion/stand_sheet.gd")
const DT := 1.0 / 60.0
const PACES := [3.0, 4.2, 6.0]
const UP := 15.0                     # degrees over the level
const AHEAD := 0.45                  # m
const BACK := 0.08                   # m
const CLEAR := 0.03                  # m, between the blade and the skin of his leg, and under its point
const LEG := [["upper_leg_", "lower_leg_", 0.085], ["lower_leg_", "foot_", 0.065]]      # a thigh and a shin, and how thick
const SWAYS := 0.25                  # m, before his trunk and behind it
var _p := 0
var _f := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	_p += int(ok)
	_f += int(not ok)
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", id, what])


func _run() -> void:
	VoxelRig.by_hand = true
	var a: RigActor = Sheet.person(root, "unarmed")
	a.set_physics_process(false)
	a.anim.ready = false
	await process_frame
	for v: float in PACES:
		var r := _stride(a, v)
		_ok("RA1", r.up >= UP, "%.1f m/s: the forearm of the hand in front points %.0f degrees over the level" % [v, r.up])
		_ok("RA2", r.ahead <= AHEAD, "%.1f m/s: that hand is %.2f m before his trunk" % [v, r.ahead])
		_ok("RA3", r.back >= BACK, "%.1f m/s: an elbow goes %.2f m behind it" % [v, r.back])
		_ok("RA4", r.cross > 0.9, "%.1f m/s: in %.0f of 100 ticks the arm in front is not the leg's in front" % [v, r.cross * 100.0])
		_ok("RA5", r.closed, "%.1f m/s: his hands are closed" % v)
	_ok("RA5", not _stride(a, 1.2).closed, "1.2 m/s: his hands are open")
	RigAnimator.run_reaches = true
	var was := _stride(a, 4.2)
	_ok("PLANT", was.up < UP and not was.closed, "as it was: %.0f degrees, his hands %s" % [was.up, "closed" if was.closed else "open"])
	RigAnimator.run_reaches = false
	a.queue_free()
	a = Sheet.person(root, "shirt")
	a.set_physics_process(false)
	a.anim.ready = false
	await process_frame
	var armed := _stride(a, 4.2)
	_ok("RA6", armed.sways.y >= SWAYS and armed.sways.x >= 0.06 and armed.sways.x < armed.sways.y, "a sword in his hand: his empty hand goes %.2f m to and fro, the other %.2f" % [armed.sways.y, armed.sways.x])
	RigAnimator.run_reaches = true
	was = _stride(a, 4.2)
	_ok("PLANT", was.sways.y < SWAYS, "as it was, a sword in his hand: the empty one %.2f m, the other %.2f" % [was.sways.y, was.sways.x])
	RigAnimator.run_reaches = false
	a.anim.ready = true
	var guards := _stride(a, 4.2)
	_ok("RA6", guards.sways.y < SWAYS, "on guard: the empty hand %.2f m, the other %.2f" % [guards.sways.y, guards.sways.x])
	for how: Array in [["owner", "arming_sword", "a sword and a shield", 0.15, 0.10], ["shirt", "ash_spear", "a spear", 0.0, SWAYS], ["shirt", "recurve_bow", "a bow", SWAYS, 0.08], ["mage", "spell_staff", "a staff", 0.0, SWAYS]]:
		a.queue_free()
		a = Sheet.dressed(root, (Sheet.PEOPLE[how[0]] as Dictionary).merged({arch = how[1]}, true))
		a.set_physics_process(false)
		a.anim.ready = false
		await process_frame
		var h := _stride(a, 4.2)
		_ok("RA8", h.sways.x >= how[3] and h.sways.y >= how[4], "%s: his right hand goes %.2f m to and fro, his left %.2f" % [how[2], h.sways.x, h.sways.y])
	for v: float in [3.9, 4.3]:                      # the town's own run without a run key (town_fighters RUN_MPS, FLEE_MPS)
		a.queue_free()
		a = Sheet.person(root, "unarmed")
		a.set_physics_process(false)
		a.anim.ready = false
		await process_frame
		var f := _stride(a, v, 0.0)
		_ok("RA9", f.up >= UP and f.ahead <= AHEAD and f.back >= BACK and f.closed, "one of the town at %.1f m/s: %.0f degrees, %.2f m before, %.2f behind, hands %s" % [v, f.up, f.ahead, f.back, "closed" if f.closed else "open"])
	for who: String in ["shirt", "owner", "traveller"]:
		a.queue_free()
		a = Sheet.person(root, who)
		a.set_physics_process(false)
		a.anim.ready = false
		await process_frame
		for v: float in [1.6] + PACES:
			var b := _stride(a, v)
			_ok("RA7", b.leg >= CLEAR and b.ground >= CLEAR, "%s, %.1f m/s: the blade passes his %s by %.1f cm, its point %.1f cm over the ground; the right hand goes %.2f m, the left %.2f" % [who, v, b.part, b.leg * 100.0, b.ground * 100.0, b.sways.x, b.sways.y])
	print("RUN_ARMS_SUMMARY: passed=%d failed=%d" % [_p, _f])
	a.queue_free()
	await process_frame
	quit(1 if _f > 0 else 0)


func _stride(a: RigActor, v: float, key := 1.0) -> Dictionary:
	var r := {up = 90.0, ahead = -INF, back = 0.0, cross = 0.0, closed = true, sways = Vector2.ZERO, leg = INF, part = "", ground = INF}
	var counted := 0
	var lo := {r = INF, l = INF}
	var hi := {r = -INF, l = -INF}
	for i in 180:
		a.sprint_blend = key * float(v > 2.8)            # (past his walk he goes faster only with the run key down, however slow a load makes his run)
		a.anim.sprint_blend = a.sprint_blend
		a.anim.speed = v
		a.anim.local_vel = Vector3(0.0, 0.0, v)
		a.fsm.tick(DT)
		a._pose(a.anim.evaluate(DT))
		if i < 60:
			continue
		r.closed = r.closed and a.rig._soft
		var inv := a.rig.global_transform.affine_inverse()
		var at := func(b: String) -> Vector3: return inv * (a.rig.bones[StringName(b)] as Node3D).global_position
		var trunk: Vector3 = at.call("torso")
		for s: String in ["r", "l"]:
			var elbow: Vector3 = at.call("lower_arm_" + s)
			var hand: Vector3 = at.call("hand_" + s)
			lo[s] = minf(lo[s], hand.z - trunk.z)
			hi[s] = maxf(hi[s], hand.z - trunk.z)
			r.back = maxf(r.back, trunk.z - elbow.z)
			if hand.z - trunk.z > r.ahead:
				r.ahead = hand.z - trunk.z
				r.up = rad_to_deg(atan2(hand.y - elbow.y, Vector2(hand.x - elbow.x, hand.z - elbow.z).length()))
		if a.weapon != null and a.weapon.get_node_or_null(^"Tip") != null:
			var base: Vector3 = inv * (a.weapon.get_node(^"Base") as Node3D).global_position
			var tip: Vector3 = inv * (a.weapon.get_node(^"Tip") as Node3D).global_position
			r.ground = minf(r.ground, tip.y)
			for s: String in ["r", "l"]:
				for part: Array in LEG:
					var two := Geometry3D.get_closest_points_between_segments(base, tip, at.call(part[0] + s), at.call(part[1] + s))
					var gap := two[0].distance_to(two[1]) - float(part[2])
					if gap < r.leg:
						r.leg = gap
						r.part = part[0] + s
		var hands: float = (at.call("hand_r") as Vector3).z - (at.call("hand_l") as Vector3).z
		var feet: float = (at.call("foot_r") as Vector3).z - (at.call("foot_l") as Vector3).z
		if absf(hands) > 0.15 and absf(feet) > 0.25:
			counted += 1
			r.cross += float(signf(hands) != signf(feet))
	r.sways = Vector2(hi.r - lo.r, hi.l - lo.l)
	r.cross /= maxf(1.0, counted)
	return r
