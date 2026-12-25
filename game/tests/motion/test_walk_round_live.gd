extends SceneTree
## Nobody who walks without physics goes through what stops the player (WalkRound, lane prod-motion), in the real Living
## Valley, headless. Run: godot --headless --path game --script res://tests/motion/test_walk_round_live.gd
##
##   CAMP    the siege camp (tents, stakes, trebuchet, ram) stands in the field and the town's route finder knows it
##   BAND    twelve of the war band follow their leader round and right through the camp, into a tent and out: bodies found
##           inside a prop, counted every tick; they come with him
##   TOWN    the band behind a leader who walks the town's own routes, and stands: they come, and they stand still
##   ENGAGE  the band goes for enemies on the far side of the tents
##   FIGHTERS ten soldiers behind the camp come at the player across it
##   TENT    he steps into a tent: they are not shaken off, they stand at its mouth, call him out, and strike when he is
##           within reach of it
##   RESIDENTS Belorgard's own people about their day for some minutes with a lock-up put up in the middle of their ways
##   WATCH   a guard with a warrant walks (ValleyWatchPursuit) to a player on the far side of the lock-up
##   PLANTED with WalkRound off the same walks are found inside
## The bar is zero. A body is inside when its middle is within 0.2 m of a prop's footprint.

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const DT := 0.05
const DEEP := 0.2

var _ok_n := 0
var _bad_n := 0
var _props := TownNav.new()
var _worst := {}


class Guard extends RefCounted:
	var eid := 7
	var pos := Vector3.ZERO
	var yaw := 0.0
	var speed_now := 0.0
	var zone := ""
	var target := ""
	var phase: StringName = &""
	var seated := false
	var pose_kind: StringName = &""
	var kind: StringName = &""
	var path := PackedVector2Array()


class Town extends RefCounted:
	var nav: TownNav
	var external_hold := {}
	var places: Object = null
	var guard: Guard
	func agent(_k: String) -> Object:
		return guard
	func _route(_a: Object, _t: Variant) -> void:
		pass


class Deeds extends RefCounted:
	func arrest_goal(_slot: int) -> Dictionary:
		return {"guard_key": "g"}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, detail := "") -> void:
	if ok:
		_ok_n += 1
	else:
		_bad_n += 1
	print("  [%s] %s%s" % ["PASS" if ok else "FAIL", id, "" if detail == "" else " -- " + detail])


func _stand(lv: LivingValley, p: Vector3, yaw := 0.0) -> void:
	lv.world.teleport_player(lv.player_actor, Vector3(p.x, float(lv.world.ground_y_at(p.x, p.z)) + 0.05, p.z))
	lv.player_actor.rotation.y = yaw
	lv.player_actor.face_yaw = yaw


func _step(lv: LivingValley, wb: ValleyWarBand) -> void:
	var enc := lv.combat_encounters
	enc.set_player_targets([{"slot": lv.local_slot, "actor": lv.player_actor, "sprinting": false, "gait": "", "untouchable": true}])
	enc.tick_encounters(DT, lv.player_actor.global_position, false, false, false)
	wb.tick(DT)


func _count(who: String, bodies: Array) -> int:
	var n := 0
	for p: Vector3 in bodies:
		if _props.box_index_at(Vector2(p.x, p.z), DEEP) >= 0:
			n += 1
	_worst[who] = int(_worst.get(who, 0)) + n
	return n


func _run() -> void:
	print("== test_walk_round_live ==")
	var tmp := OS.get_user_data_dir().path_join("test_walk_round")
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	for _i in 6:
		await process_frame
	if lv.combat_encounters == null or int(lv.combat_encounters.get_encounter_summary().get("bandits", 0)) == 0:
		lv.rebuild_combat_encounters(false)
	var wb := ValleyWarBand.of(lv)
	wb.auto_tick = false
	lv.set_process(false)
	lv.set_physics_process(false)
	# The town's route finder, as AiDirector builds it (headless there is no director).
	var nav := TownNav.new()
	nav.build_from_body(lv.world.get("_arch_col_body"))
	WalkRound.town(nav)
	var houses := nav.boxes.size()
	WalkRound.sync(nav)
	var before := nav.boxes.size() - houses       # what the valley has put up itself in the town and about it
	var dir := Vector3(0, 0, 1)
	var camp := _field(lv, nav)
	var lines := camp - dir * 26.0
	var props := ValleySiegeProps.build(lv, Vector3.ZERO, dir, camp, lines, lv.world.ground_y_at)
	var pen_at := camp + Vector3(0, 0, -40)
	var pen := ValleyLawLife._pen(Vector3(pen_at.x, lv.world.ground_y_at(pen_at.x, pen_at.z), pen_at.z), pen_at + Vector3(0, 0, 3))
	lv.add_child(pen)
	await process_frame
	WalkRound.sync(nav)
	while nav.warm(1000000):
		pass
	_props.set_props(WalkRound._standing.values())
	_gate("CAMP", _props.boxes.size() >= 20 and nav.boxes.size() == houses + _props.boxes.size(), "%d houses and stalls, %d props" % [houses, _props.boxes.size()])
	var b := wb.band()
	b.slot_cap_fn = func(_s: int) -> int: return 20
	var slot := lv.local_slot
	lv.session.surfaces.credit_coin(slot, 9000)
	lv.session.purse.reconcile(slot)
	for _i in 20:
		if b.living(slot).size() < 12:
			wb.hire(slot, "yard_sword")
	for on: bool in [false, true]:
		WalkRound.on = on
		_worst.clear()
		var tag := "" if on else "PLANTED "
		var far := _band(lv, wb, slot, camp)
		_say(tag + "BAND", on, "BAND", "%d members, the last %.1f m from him at the end" % [wb.bodies.size(), far], far < 9.0)
		if on:
			_town(lv, wb, slot, nav)
		var met := _engage(lv, wb, slot, camp)
		_say(tag + "ENGAGE", on, "ENGAGE", "nearest to their foes %.1f m" % met, met < 3.5)
		var near := _fighters(lv, wb, camp)
		_say(tag + "FIGHTERS", on, "FIGHTERS", "%d of 10 crossed the camp to him" % near, near >= 8)
		if on:
			_tent(lv, wb, camp, props)
		_worst.erase("RESIDENTS")
		var went := _residents(lv, on)
		WalkRound.town(nav)                    # the residents' run had its own
		WalkRound.sync(nav)
		while nav.warm(1000000):
			pass
		_say(tag + "RESIDENTS", on, "RESIDENTS", "%d of them walked, %.0f m together" % [int(went.x), went.y], went.x >= 5.0)
		var end := _watch(lv, nav, pen_at)
		_say(tag + "WATCH", on, "WATCH", "stops %.1f m from him" % end, end < 2.6)
	WalkRound.on = true
	props.free()
	pen.free()
	WalkRound.sync(nav)
	_gate("CAMP struck", nav.boxes.size() == houses + before, "%d boxes left of %d" % [nav.boxes.size(), houses + before])
	lv.prepare_for_teardown()
	lv.queue_free()
	for _i in 4:
		await process_frame
	print("== test_walk_round_live: %d passed, %d failed ==" % [_ok_n, _bad_n])
	quit(1 if _bad_n > 0 else 0)


func _say(id: String, on: bool, who: String, detail: String, there: bool) -> void:
	var n := int(_worst.get(who, 0))
	if on:
		_gate(id, n == 0 and there, "%d times inside; %s" % [n, detail])
	else:
		_gate(id, n > 0, "%d times inside as it was; %s" % [n, detail])


## Open ground for the camp: the candidate with the fewest houses near.
func _field(lv: LivingValley, nav: TownNav) -> Vector3:
	var best := Vector3(0, 0, 120)
	var least := INF
	for a in 16:
		for r: float in [110.0, 140.0]:
			var p := Vector2(sin(a * TAU / 16.0), cos(a * TAU / 16.0)) * r
			var bad := 0.0
			for bx: Dictionary in nav.boxes:
				if (bx["c"] as Vector2).distance_to(p) < 60.0:
					bad += 1.0
			var h0 := float(lv.world.ground_y_at(p.x, p.y))
			for o: Vector2 in [Vector2(20, 0), Vector2(-20, 0), Vector2(0, 20), Vector2(0, -40)]:
				bad += absf(float(lv.world.ground_y_at(p.x + o.x, p.y + o.y)) - h0) * 0.5
			if bad < least:
				least = bad
				best = Vector3(p.x, h0, p.y)
	return best


func _bodies(wb: ValleyWarBand) -> Array:
	return wb.bodies.values().map(func(bd: Dictionary) -> Vector3: return bd["pos"])


func _band(lv: LivingValley, wb: ValleyWarBand, slot: int, camp: Vector3) -> float:
	_stand(lv, camp + Vector3(0, 0, -20), PI)
	wb.shout(slot, "follow")
	for bd: Dictionary in wb.bodies.values():
		bd["pos"] = lv.player_actor.global_position + Vector3(randf_range(-3, 3), 0, -4)
	for _i in 40:
		_step(lv, wb)
	_worst.erase("BAND")
	# he goes where the player can: between the tents, past the engines, into a tent's mouth, round behind and back
	for leg: Vector3 in [Vector3(-6, 0, -7), Vector3(0, 0, 0), Vector3(3, 0, 3), Vector3(4, 0, 16), Vector3(-9, 0, 17), Vector3(-2, 0, 2), Vector3(0, 0, 6.5), Vector3(0, 0, 1), Vector3(12, 0, 0), Vector3(12, 0, -16), Vector3(0, 0, -20)]:
		var to := camp + leg
		var from := lv.player_actor.global_position
		var d := Vector2(to.x - from.x, to.z - from.z).length()
		for i in range(1, ceili(d / (3.0 * DT)) + 1):
			_stand(lv, from.move_toward(to, i * 3.0 * DT), atan2(to.x - from.x, to.z - from.z))
			_step(lv, wb)
			_count("BAND", _bodies(wb))
	for _i in 160:
		_step(lv, wb)
		_count("BAND", _bodies(wb))
	var far := 0.0
	for p: Vector3 in _bodies(wb):
		far = maxf(far, Vector2(p.x - lv.player_actor.global_position.x, p.z - lv.player_actor.global_position.z).length())
	return far


func _town(lv: LivingValley, wb: ValleyWarBand, slot: int, nav: TownNav) -> void:
	_stand(lv, Vector3(2, 0, -6))
	for bd: Dictionary in wb.bodies.values():
		bd["pos"] = WalkRound.outside3(Vector3(randf_range(-2, 6), 0, -9))
	wb.shout(slot, "follow")
	var worst := 0.0
	var late := {}
	var stuck := ""
	var fidget := 0.0
	var inside := 0
	for goal: Vector2 in [Vector2(-22, 14), Vector2(18, 22), Vector2(30, -12), Vector2(-14, -24), Vector2(-34, 2), Vector2(4, 30), Vector2(2, -6)]:
		var from := Vector2(lv.player_actor.global_position.x, lv.player_actor.global_position.z)
		for wp: Vector2 in nav.find_path(from, WalkRound.outside(goal)):
			while from.distance_to(wp) > 0.01:
				var yaw := atan2(wp.x - from.x, wp.y - from.y)
				from = from.move_toward(wp, 3.0 * DT)
				_stand(lv, Vector3(from.x, 0, from.y), yaw)
				_step(lv, wb)
				for bd: Dictionary in wb.bodies.values():
					var p: Vector3 = bd["pos"]
					inside += 1 if nav.box_index_at(Vector2(p.x, p.z), DEEP) >= 0 else 0
		for i in 160:
			_step(lv, wb)
		var before := _bodies(wb)
		for i in 40:
			_step(lv, wb)
		for k in before.size():
			fidget = maxf(fidget, (before[k] as Vector3).distance_to(_bodies(wb)[k]))
		for bd: Dictionary in wb.bodies.values():
			var p := Vector2((bd["pos"] as Vector3).x, (bd["pos"] as Vector3).z)
			var d := p.distance_to(from)
			worst = maxf(worst, d)
			if d > 12.0 and stuck == "":
				stuck = "; one at %s, his way %s, in box %d" % [p.snappedf(0.1), WalkRound.of(bd).path, nav.box_index_at(p, WalkRound.BODY_M)]
	_gate("TOWN", worst < 12.0 and inside == 0 and fidget < 0.35, "eight seconds after each halt the last is %.1f m from him, %d times inside a house, the most anybody still shifts in two seconds %.2f m%s" % [worst, inside, fidget, stuck])


func _soldier(lv: LivingValley, id: String, at: Vector3, side: String) -> Dictionary:
	return lv.combat_encounters.spawn_battle_fighter({"id": id, "display_name": "Footman", "kind": "soldier", "faction": "realm_9", "role": &"guard", "gear_kit": &"sergeant",
		"archetype": "falchion", "material_tier": "iron", "shield_kind": "heater", "armor_type": "mail", "armor_dr": 0.1, "impact_material": "metal", "person_seed": hash(id) & 0xFFFF,
		"brain_id": "bandit_skirmisher", "hp": 900.0, "poise": 90.0, "attack_damage": 4.0, "attack_poise": 4.0, "windup_sec": 0.44, "active_sec": 0.15, "recover_sec": 0.48,
		"reach_m": 1.6, "move_speed": 3.1, "hostile": true, "side": side, "friendly": false, "realm": 9, "person_key": "",
		"pos": Vector3(at.x, lv.world.ground_y_at(at.x, at.z), at.z), "patrol_points": []})


func _engage(lv: LivingValley, wb: ValleyWarBand, slot: int, camp: Vector3) -> float:
	_stand(lv, camp + Vector3(0, 0, -4), 0.0)
	var foes: Array = []
	for i in 3:
		foes.append(_soldier(lv, "wr_foe_%d_%d" % [i, Time.get_ticks_usec()], camp + Vector3(-8.0 + i * 8.0, 0, 13), "b"))
	for bd: Dictionary in wb.bodies.values():
		bd["pos"] = WalkRound.outside3(lv.player_actor.global_position + Vector3(randf_range(-3, 3), 0, randf_range(-3, 0)))
	wb.shout(slot, "charge")
	var best := INF
	for _i in 260:
		_step(lv, wb)
		_count("ENGAGE", _bodies(wb))
		for p: Vector3 in _bodies(wb):
			for f: Dictionary in foes:
				best = minf(best, Vector2(p.x - (f["pos"] as Vector3).x, p.z - (f["pos"] as Vector3).z).length())
	for f: Dictionary in foes:
		lv.combat_encounters.remove_battle_fighter(String(f["id"]))
	return best


func _fighters(lv: LivingValley, wb: ValleyWarBand, camp: Vector3) -> int:
	_stand(lv, camp + Vector3(1, 0, -13), 0.0)
	for bd: Dictionary in wb.bodies.values():                 # his band is behind him, not beside them
		bd["pos"] = lv.player_actor.global_position + Vector3(randf_range(-4, 4), 0, -14)
	wb.shout(slot_of(lv), "hold")
	for _i in 5:
		_step(lv, wb)
	var them: Array = []
	for i in 10:
		var f := _soldier(lv, "wr_sol_%d_%d" % [i, Time.get_ticks_usec()], camp + Vector3(-13.0 + i * 2.9, 0, 15.0), "b")
		f.erase("side")                       # no battle: they are the player's own foes
		f["aggro"] = true
		f["state"] = "chase"
		them.append(f)
	var enc := lv.combat_encounters
	var crossed := {}
	for i in 420:
		if i % 10 == 0:
			for f: Dictionary in them:
				if (f["pos"] as Vector3).z < camp.z - 2.0:
					crossed[f["id"]] = true
		enc.set_player_targets([{"slot": lv.local_slot, "actor": lv.player_actor, "sprinting": false, "gait": "", "untouchable": true}])
		enc.tick_encounters(DT, lv.player_actor.global_position, false, false, false)
		_count("FIGHTERS", them.map(func(f: Dictionary) -> Vector3: return f["pos"]))
	for f: Dictionary in them:
		f["side"] = "b"
		enc.remove_battle_fighter(String(f["id"]))
	return crossed.size()


func _tent(lv: LivingValley, wb: ValleyWarBand, camp: Vector3, props: Node3D) -> void:
	var tent := props.get_node(^"Tent3") as Node3D
	var out := tent.global_transform.basis.z
	_stand(lv, tent.global_position - out * 0.4, 0.0)
	for bd: Dictionary in wb.bodies.values():
		bd["pos"] = camp + Vector3(randf_range(-4, 4), 0, -45)
	wb.shout(lv.local_slot, "hold")
	for _i in 5:
		_step(lv, wb)
	var door := WalkRound.door_of(Vector2(lv.player_actor.global_position.x, lv.player_actor.global_position.z))
	var them: Array = []
	for i in 6:
		var f := _soldier(lv, "wr_tent_%d_%d" % [i, Time.get_ticks_usec()], camp + Vector3(-7.0 + i * 2.8, 0, 14.0), "b")
		f.erase("side")
		f["aggro"] = true
		f["state"] = "chase"
		them.append(f)
	var enc := lv.combat_encounters
	var calls := enc.called_out
	var swings := 0
	for i in 700:
		if i == 450:
			_stand(lv, tent.global_position + out * 1.4, 0.0)      # nearer the way in
		enc.set_player_targets([{"slot": lv.local_slot, "actor": lv.player_actor, "sprinting": false, "gait": "", "untouchable": true}])
		enc.tick_encounters(DT, lv.player_actor.global_position, false, false, false)
		_count("TENT", them.map(func(f: Dictionary) -> Vector3: return f["pos"]))
		if i > 450:
			for f: Dictionary in them:
				swings += 1 if String(f["state"]) == "active" else 0
	var near := 0
	for f: Dictionary in them:
		if door.distance_to(Vector2((f["pos"] as Vector3).x, (f["pos"] as Vector3).z)) < 3.2:
			near += 1
		f["side"] = "b"
		enc.remove_battle_fighter(String(f["id"]))
	_say("TENT", true, "TENT", "%d of 6 before the mouth, called out %d times, %d ticks of blows once he was in reach of it" % [near, enc.called_out - calls, swings],
		near >= 5 and enc.called_out > calls and swings > 0)


## [how many walked, metres]: the town's people on their real schedule, a lock-up across the ways between the square, the
## inn and the well.
func _residents(lv: LivingValley, on: bool) -> Vector2:
	var pens: Array = []
	for at: Vector2 in [Vector2(-6, -4), Vector2(9, 5), Vector2(-14, 12), Vector2(3, -16)]:
		var pen := ValleyLawLife._pen(Vector3(at.x, lv.world.ground_y_at(at.x, at.y), at.y), Vector3(at.x, 0.0, at.y + 3.0))
		lv.add_child(pen)
		pens.append(pen)
	var only := TownNav.new()
	for pen: Node3D in pens:
		var body := pen.get_child(0) as Node3D
		var s: Array = WalkRound._standing[body.get_instance_id()]
		only.add_box(s[0], s[1], s[2], s[3], s[4])
	lv._mount_ai_stack(true)
	var ai := lv.ai_director
	ai.clock.set_free_running()
	ai.clock.set_minute(7.0 * 60.0)
	WalkRound.sync(ai.nav)
	while ai.nav.warm(1000000):
		pass
	_stand(lv, Vector3(0, 0, -2))
	var was := {}
	var walked := {}
	for i in 2400:
		ai.tick(DT)
		for a: ValleyResidents.Agent in ai.residents.agents:
			if a.phase == &"indoors" or a.speed_now <= 0.05:
				was.erase(a.key)
				continue
			var p := Vector2(a.pos.x, a.pos.z)
			if was.has(a.key) and (was[a.key] as Vector2).distance_to(p) < 1.0:
				walked[a.key] = float(walked.get(a.key, 0.0)) + (was[a.key] as Vector2).distance_to(p)
				if only.box_index_at(p, DEEP) >= 0:
					_worst["RESIDENTS"] = int(_worst.get("RESIDENTS", 0)) + 1
			was[a.key] = p
	lv._unmount_ai_stack()
	for pen: Node3D in pens:
		pen.free()
	var sum := 0.0
	for k: String in walked:
		sum += float(walked[k])
	return Vector2(walked.size(), sum)


func slot_of(lv: LivingValley) -> int:
	return lv.local_slot


func _watch(lv: LivingValley, nav: TownNav, pen: Vector3) -> float:
	var t := Town.new()
	t.guard = Guard.new()
	t.guard.pos = pen + Vector3(0.3, 0, -9)
	t.nav = nav if WalkRound.on else TownNav.new()
	var chase := ValleyWatchPursuit.new()
	var deeds := Deeds.new()
	var at := pen + Vector3(-0.4, 0, 9)
	for i in 700:
		if i > 300:
			at += Vector3(0.06, 0, -0.03) if i < 450 else Vector3(0, 0, -0.08) if i < 600 else Vector3.ZERO     # he does not stand still
		chase.tick(DT, deeds, t, at)
		_count("WATCH", [t.guard.pos])
	return Vector2(t.guard.pos.x - at.x, t.guard.pos.z - at.z).length()
