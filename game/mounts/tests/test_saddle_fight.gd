extends "res://mounts/tests/test_ride_pose.gd"
## Fighting from the saddle (SaddleFight, RigAnimator._ride_fight), on the real horse with the hero's own strike pipeline.
##   CARRY    a long haft stands upright at every gait, clear of her neck and shoulders
##   LANCE    it comes down by itself after the run-up and not before; braced, it strikes a man on either side of her way, on
##            the tick its point is in him and no sooner; the shock throws the rider back and takes way off her; nobody is
##            struck by a lance that was not braced, or that passed him by
##   NECK     led to her near side the shaft goes over her neck, not through it
##   CUT      sword, axe, great sword and spear, at the walk, the trot and the gallop, to either side: the blow lands with the
##            steel in the body (LANDS_M), and the trunk goes with it
##   WAIT     let go too soon at the gallop, the arm waits for him. Planted: without that the same blow meets air
##   GUARD    the shield turns to where he looks and stops a blow from there; behind it, or without a shield, nothing is stopped
##   SHOOT    the bow points where he looks, ahead, abeam and over her croup; to his off side it does not come round
##   HORSE    she flinches from a blow: loses a stride, swings off, lays her ears back
## Exit code = failures. Run: godot --headless --fixed-fps 60 --path game --script res://mounts/tests/test_saddle_fight.gd

const Stage := preload("res://mounts/tests/saddle_stage.gd")
const LANDS_M := 0.10
var _gaps: Array[float] = []


func _stage(weapon: String, board := "") -> Stage:
	var st := Stage.new()
	st.build(root, weapon, board)
	_gaps.clear()
	st.rider.saddle.struck.connect(func(_k: StringName, res: Dictionary) -> void:
		if bool(res.get("hit", false)) and not st.host.foes.men.is_empty():
			var m := st.host.foes.men[0]
			_gaps.append(float(MeleeContact.blade_gap(st.rider.weapon_segment(), {"node": m, "feet": m.global_position}, MeleeContact.boxes_of({"node": m}))[0])))
	return st


func _hit(st: Stage) -> bool:
	return st.told.any(func(t: Array) -> bool: return bool((t[1] as Dictionary).get("hit", false)))


func _shaft(st: Stage) -> Vector3:
	var s := st.rider.weapon_segment()
	return ((s[1] as Vector3) - (s[0] as Vector3)).normalized()


## A charge at a man `side` metres off her line (+ her left); braced `before` metres short of him.
func _charge(st: Stage, side: float, before := 5.0, brace := true) -> void:
	st.gallop(4.6)
	st.foe(st.hb.global_position + Vector3(side, 0.0, 12.0))
	var m := st.host.foes.men[0]
	st.run(4.0, func() -> bool: return m.global_position.z - st.hb.global_position.z < before)
	if brace:
		st.rider.command(&"attack_press", {"dir": &"auto"})


func _run() -> void:
	print("== fighting from the saddle ==")
	AudioServer.set_bus_mute(0, true)
	await _carry()
	await _lance()
	await _cuts()
	await _guard()
	await _shoot()
	await _horse_answers()
	print("SADDLE FIGHT: %d checks, %d failed" % [_passed + _failed, _failed])
	quit(_failed)


func _carry() -> void:
	# The rider's own view: a shaft's butt is below it (it stood before his eyes), its point above.
	for shaft: String in ["ash_spear", "halberd"]:
		var made := WeaponMeshFactory.build_item("", shaft)
		_ok("VIEW", "%s is carried as a shaft there" % shaft, float(made.get_meta(&"butt_m", 0.0)) > ViewStances.RIDE_TAIL_M)
		made.free()
	var h: Dictionary = ViewStances.RIDE_HAFT
	var butt: Vector3 = (h.grip as Vector3) - (h.blade as Vector3).normalized() * 0.25
	_ok("VIEW", "a carried shaft's butt is out of the rider's own view", rad_to_deg(atan2(-butt.y, -butt.z)) > ViewModel.VM_FOV * 0.5 + 6.0, "%.0f degrees down" % rad_to_deg(atan2(-butt.y, -butt.z)))
	for w: String in ["ash_spear", "halberd", "great_dane_axe"]:
		var st := _stage(w)
		var worst := 0.0
		var lean := 0.0
		for g: Array in [[false, 2.0], [true, 1.3]]:
			st.go(Vector3(0, 0, 1), g[0])
			for i in roundi(float(g[1]) / DT):
				st.step()
				if i % 5 == 0:
					worst = maxf(worst, _sword_depth(st.rider, st.hb))
					lean = maxf(lean, rad_to_deg(_shaft(st).angle_to(Vector3.UP)))
		_ok("CARRY", "%s stands up from his hip at the trot and the canter" % w, lean < 50.0, "%.0f degrees off upright at most" % lean)
		_ok("CARRY", "%s is clear of her" % w, worst < 1.0, "%.2f voxels in" % worst)
		st.free_all()
		await process_frame


func _lance() -> void:
	var st := _stage("ash_spear")
	st.go(Vector3(0, 0, 1))
	st.run(4.0)
	_ok("LANCE", "at the trot it stays up", st.rider.saddle.lance_down == 0.0)
	_ok("LANCE", "a shaft is wanted in the hand even so", st.rider.saddle.wants_weapon() and not st.rider.fsm.is_attack())
	st.free_all()
	for side: float in [-0.9, 0.85]:
		st = _stage("ash_spear")
		_charge(st, side, 11.0, false)
		var name := "his right" if side < 0.0 else "her near side"
		var far := rad_to_deg(_shaft(st).angle_to(Vector3.UP)) - 90.0
		_ok("LANCE", "it is carried level while he is far (%s)" % name, far > -12.0 and far < 16.0, "%.0f degrees below level" % far)
		var man := st.host.foes.men[0]
		st.run(2.0, func() -> bool: return man.global_position.z - st.hb.global_position.z < 5.0)
		st.rider.command(&"attack_press", {"dir": &"auto"})
		_ok("LANCE", "couched after the run-up (%s)" % name, st.rider.saddle.lance_down > 0.95 and rad_to_deg(_shaft(st).angle_to(Vector3.UP)) > 80.0,
			"%.2f down, %.0f degrees off upright" % [st.rider.saddle.lance_down, rad_to_deg(_shaft(st).angle_to(Vector3.UP))])
		var neck := 0.0
		var v0 := st.hb.speed
		for i in 60:
			st.step()
			neck = maxf(neck, _sword_depth(st.rider, st.hb))
			if _hit(st):
				break
		_ok("LANCE", "braced, it strikes the man on %s" % name, _hit(st), str(st.told))
		var down := rad_to_deg(_shaft(st).angle_to(Vector3.UP)) - 90.0
		_ok("LANCE", "and comes down on him no steeper than it must (%s)" % name, down > 8.0 and down < 36.0, "%.0f degrees below level" % down)
		_ok("LANCE", "with its point in him", not _gaps.is_empty() and _gaps[0] < 0.05 and _gaps[0] > -0.35, str(_gaps))
		_ok("LANCE", "worth the charge", _hit(st) and float(st.host.foes.hits[0].damage) > 50.0)
		_ok("NECK", "the shaft goes over her neck, not through it (%s)" % name, neck < 1.2, "%.2f voxels in" % neck)
		var back := 0.0
		var t0: float = (st.rider.anim._last[&"torso"] as Vector3).x
		for i in 40:
			st.rider.command(&"attack_press" if i % 4 == 0 else &"attack_release", {"dir": &"auto"})      # (he hammers the key)
			st.step()
			back = maxf(back, t0 - (st.rider.anim._last[&"torso"] as Vector3).x)
		_ok("LANCE", "one charge strikes once, however fast he presses", st.host.foes.hits.size() == 1, "%d blows" % st.host.foes.hits.size())
		_ok("LANCE", "the shock throws him back in the saddle and checks her", back > 14.0 and st.hb.speed < v0 * 0.9, "%.0f degrees, %.1f from %.1f m/s" % [back, st.hb.speed, v0])
		st.free_all()
		await process_frame
	for c: Array in [[-0.9, false, "not braced, it strikes nobody"], [-3.2, true, "a man three metres off is not struck"]]:
		st = _stage("ash_spear")
		_charge(st, c[0], 5.0, c[1])
		st.run(1.6)
		_ok("LANCE", c[2], not _hit(st) and st.host.foes.hits.is_empty(), str(st.told))
		st.free_all()
	# She balks before him, and he keeps on pressing: the shaft comes up, and the key is a thrust again.
	st = _stage("ash_spear")
	_charge(st, -0.9, 7.0)
	st.go(Vector3.ZERO)
	st.hb.speed = 0.0
	var up := false
	var thrust := false
	for i in 90:
		st.hb.speed = 0.0
		if i % 6 == 0:
			st.rider.command(&"attack_press", {"dir": &"auto"})
			st.rider.command(&"attack_release")
		st.step()
		up = up or st.rider.saddle.lance_down < 0.05
		thrust = thrust or st.rider.fsm.is_attack()
	_ok("LANCE", "she balks: the lance comes up and the key thrusts again", up and thrust, "down %.2f, thrust %s" % [st.rider.saddle.lance_down, thrust])
	st.free_all()
	await process_frame


## One blow at a man alongside; `at`: how far before him the button goes down.
func _blow(st: Stage, side: float, pace: StringName, at: float) -> void:
	if pace == &"gallop":
		st.gallop(4.6)
	else:
		st.rider.command(&"crouch", {"on": pace == &"walk"})
		st.go(Vector3(0, 0, 1))
		st.run(2.4)
	st.foe(st.hb.global_position + Vector3(side, 0.0, at + 3.0))
	var m := st.host.foes.men[0]
	st.run(6.0, func() -> bool: return m.global_position.z - st.hb.global_position.z < at)
	st.rider.command(&"attack_press", {"dir": &"auto"})
	st.run(0.05)
	st.rider.command(&"attack_release")


func _cuts() -> void:
	for w: String in ["arming_sword", "battle_axe", "great_sword", "ash_spear"]:
		for pace: StringName in [&"walk", &"trot", &"gallop"]:
			if w == "ash_spear" and pace == &"gallop":
				continue                          # that is the lance's
			for side: float in [-1.2, 1.15]:
				var st := _stage(w)
				_blow(st, side, pace, {&"walk": 1.6, &"trot": 3.0, &"gallop": 6.0}[pace])
				var turned := 0.0
				for i in 110:
					st.step()
					var t: Vector3 = st.rider.anim._last[&"torso"]
					turned = maxf(turned, absf(t.y) + absf(t.z))
					if _hit(st):
						break
				var tag := "%s at the %s, %s" % [w, pace, "right" if side < 0.0 else "left"]
				_ok("CUT", "%s: it lands" % tag, _hit(st), "%s, %s" % [str(st.told), ActionFSM.State.keys()[st.rider.fsm.state]])
				_ok("CUT", "%s: the steel is in him" % tag, not _gaps.is_empty() and _gaps[0] < LANDS_M, str(_gaps))
				_ok("CUT", "%s: the body goes with it" % tag, turned > 14.0, "%.0f degrees" % turned)
				st.free_all()
				await process_frame
	# Planted: the arm that does not wait.
	var st := _stage("arming_sword")
	st.rider.saddle.wait = false
	_blow(st, -1.2, &"gallop", 6.0)
	st.run(1.4)
	_ok("WAIT", "planted: without the wait the same blow meets air", not _hit(st), str(st.told))
	st.free_all()
	await process_frame


func _from(st: Stage, yaw: float) -> Dictionary:
	var at := Vector3(sin(yaw), 0.0, cos(yaw)) * 1.4
	return {attacker = null, attacker_id = 99, target = st.rider, target_id = st.rider.actor_id, zone = &"torso", bone = &"", point = st.rider.global_position + Vector3.UP * 1.2,
		from = st.rider.global_position + at, dir = -at.normalized(), push = -at, swing = &"right", heavy = false, family = &"blade", kind = &"swing", style = &"simple", stance = &"guard",
		from_back = false, damage = 10.0, dtype = "cut", knock = 1.0, poise = 5.0}


func _guard() -> void:
	var st := _stage("arming_sword", "heater_shield")
	st.go(Vector3(0, 0, 1))
	st.run(1.0)
	st.rider.saddle.look(PI * 0.5, 0.0)
	st.rider.command(&"block", {"on": true, "dir": &""})
	st.run(0.6)
	var board := st.rider.rig.held(&"weapon_l").get_node("ShieldCenter") as Node3D
	var off := board.global_position - (st.rider.rig.bones[&"torso"] as Node3D).global_position
	_ok("GUARD", "the shield is up on the side he looks to", st.rider.fsm.state == ActionFSM.State.BLOCK and rad_to_deg(atan2(off.x, off.z)) > 40.0, "%.0f degrees to his left" % rad_to_deg(atan2(off.x, off.z)))
	var r := st.rider.receive_hit(_from(st, PI * 0.5))
	_ok("GUARD", "it stops a blow from there", r in [&"blocked", &"parried"], String(r))
	st.run(0.4)
	r = st.rider.receive_hit(_from(st, -PI * 0.5))
	_ok("GUARD", "not one from behind it", r == &"hit", String(r))
	st.free_all()
	st = _stage("great_sword")
	var said: Array = []
	st.rider.saddle.refused.connect(func(w: StringName) -> void: said.append(w))
	st.rider.command(&"block", {"on": true, "dir": &""})
	st.run(0.2)
	_ok("GUARD", "without a shield there is no guard in the saddle, and he is told", st.rider.fsm.state != ActionFSM.State.BLOCK and said == [&"no_shield"], str(said))
	st.free_all()
	await process_frame


func _shoot() -> void:
	for deg: float in [0.0, 70.0, 140.0, -100.0]:
		var st := _stage("recurve_bow")
		st.go(Vector3(0, 0, 1))
		st.run(1.0)
		st.rider.saddle.look(deg_to_rad(deg), 0.0)
		st.rider.fsm.begin_attack(&"right", true)
		for i in 60:
			st.rider.anim.bow_draw_weight = minf(i / 34.0, 1.0)
			st.step()
		if deg < 0.0:
			_ok("SHOOT", "to his off side the bow does not come round", not st.rider.saddle.bears())
		else:
			var bow := st.rider.weapon
			var nock := bow.get_node("StringNock") as Node3D
			var way := (st.rider.rig.sockets[&"weapon_l"] as Node3D).global_position - nock.global_position
			var err := absf(rad_to_deg(angle_difference(atan2(way.x, way.z), deg_to_rad(deg))))
			_ok("SHOOT", "%d degrees round: the arrow lies where he looks" % int(deg), st.rider.saddle.bears() and err < 14.0, "%.1f degrees off" % err)
			_ok("SHOOT", "%d degrees round: the bow is drawn" % int(deg), float(bow.get(&"draw_amount")) > 0.9, str(bow.get(&"draw_amount")))
		st.free_all()
		await process_frame


func _horse_answers() -> void:
	for hard: bool in [false, true]:
		var st := _stage("arming_sword")
		st.gallop(3.0)
		var v0 := st.hb.speed
		var h0 := st.hb.heading
		var felt: Array = []
		st.hb.flinched.connect(func(h: bool) -> void: felt.append(h))
		var info := _from(st, -PI * 0.5)
		info.heavy = hard
		st.rider.receive_hit(info)
		st.run(0.3)
		_ok("HORSE", "the blow is not kept for when he gets down", st.rider.knock.length() < 0.01, str(st.rider.knock))
		_ok("HORSE", "a %s blow on him: she loses a stride and swings off" % ("heavy" if hard else "light"), felt == [hard] and st.hb.speed < v0 and st.hb.heading - h0 > 0.01,
			"%.1f from %.1f m/s, %.1f degrees away from it" % [st.hb.speed, v0, rad_to_deg(st.hb.heading - h0)])
		st.free_all()
		await process_frame
	for has: bool in [true, false]:              # standing, the whole of her shows it. Planted: a horse without the clip stands as if nothing were
		var st := _stage("arming_sword")
		st.run(0.5)
		var clip: Variant = st.hb.rig.motion.clips["hurt"]
		if not has:
			st.hb.rig.motion.clips.erase("hurt")
		var head := st.hb.rig.on_bone("head", Vector3.ZERO)
		st.rider.receive_hit(_from(st, -PI * 0.5))
		var shows := st.hb.rig.clip() == "hurt"
		var most := 0.0
		for i in 12:
			st.step()
			most = maxf(most, st.hb.rig.on_bone("head", Vector3.ZERO).distance_to(head))
		_ok("HORSE", "%sstruck as she stands she throws up her head" % ("" if has else "planted, without the clip: not "), shows == has, "%.2f m" % most)
		st.run(1.5)
		_ok("HORSE", "and stands quietly again", st.hb.rig.clip() != "hurt", st.hb.rig.clip())
		st.hb.rig.motion.clips["hurt"] = clip
		st.free_all()
		await process_frame
