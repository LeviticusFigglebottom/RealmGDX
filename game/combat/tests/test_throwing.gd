extends SceneTree
## Thrown weapons in the real Living Valley, by the attack's own commands (Throwing, LivingValley.action_throw, ValleyGear):
##   AIM     the press with nobody near throws; the held one waits as long as the button is down; the arm goes back first
##   FLY     it leaves the hand on the release, not before, toward the crosshair, and strikes who stands there for the weapon's damage
##   HARD    a held throw is faster and hurts more than a flick
##   REST    a javelin stands in the turf, an axe in the straw man's post or beside him; it lies there as his, and he takes it up again
##   NEXT    the next like it comes to hand on the same key; after the last the hand is empty
##   FAR     at a mark out of reach it is not lobbed at 45 degrees, and the feather hangs where it comes down (ValleyWindAim)
##   NEAR    a foe at arm's length is struck with it, and it stays in the hand
##   SLING   looses a stone, not an arrow, and is whirled faster as it is drawn; a crossbow looses a bolt
##   SAVE    what is in the air is in the save, at his feet
##   godot --headless --fixed-fps 60 --path game --script res://combat/tests/test_throwing.gd

const U := preload("res://people/tests/t_util.gd")
var u = null
var lv: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _give(base: String, n: int) -> Array[ItemModel]:
	var g := lv.valley_gear.gear
	var out: Array[ItemModel] = []
	for i in n:
		var it := GearMaker.make(g.ledger.data, base, GearMaker.context(lv.session, 0, "middling", 700 + i))
		g.take_new(it, false)
		out.append(it)
	return out


func _hold_in_hand(it: ItemModel) -> void:
	lv.valley_gear.gear.equip(it.item_id)
	await _settle(4)


## Stands him `dist` from the straw man, looking at his chest.
func _face_dummy(dist: float, up := 0.0) -> Dictionary:
	var d := lv.combat_encounters.get_target_status("dummy_timber")
	var at: Vector3 = d["pos"]
	lv.world.teleport_player(lv.player_actor, at + Vector3(0.0, 0.2, dist))
	await _settle(2)
	var pc := lv.player_ctrl
	pc.set_view(&"fp")
	pc.cam_yaw = 0.0
	await _settle(8)
	var eye := pc.cam.global_position
	var to := at + Vector3(0.0, 1.15 + up, 0.0) - eye
	pc.cam_pitch = atan2(to.y, Vector2(to.x, to.z).length())
	pc.cam_yaw = atan2(-to.x, -to.z)
	await _settle(3)
	return d


## Presses, holds `held` seconds, lets go, and waits for it to leave and to land.
func _throw(held: float) -> Dictionary:
	var a := lv.player_actor
	var seen := {"flew_before": false, "back": 0.0}
	lv.last_projectile_fired = {}
	a.command(&"attack_press", {"dir": &"auto"})
	var t := 0.0
	while t < held:
		await physics_frame
		t += 1.0 / 60.0
		seen.flew_before = seen.flew_before or not lv.last_projectile_fired.is_empty()
		seen.back = maxf(seen.back, a.global_transform.affine_inverse().basis.z.z * 0.0 - (a.global_transform.affine_inverse() * (a.rig.bones[&"hand_r"] as Node3D).global_position).z)
	seen["state"] = a.fsm.state
	a.command(&"attack_release")
	for i in 90:
		await physics_frame
		if not lv.last_projectile_fired.is_empty():
			break
	seen["fired"] = lv.last_projectile_fired.duplicate()
	return seen


func _heaps() -> Array:
	return lv.valley_gear.gear.heaps()


func _run() -> void:
	u = U.new("throwing")
	var base := OS.get_user_data_dir().path_join("throwing_live")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = base.path_join("saves")
	lv.prefs_dir = base.path_join("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = base.path_join("quick.rlmsav")
	root.add_child(lv)
	var t0 := Time.get_ticks_msec()
	while not lv._ready_done and Time.get_ticks_msec() - t0 < 240000:
		await process_frame
	await _settle(20)
	if lv.hud_orchestrator != null and ValleyOrientation.is_asking(lv):
		ValleyOrientation.of(lv).choose("skip")
		await _settle(3)
	lv.player_ctrl.input_enabled = false
	var g := lv.valley_gear.gear
	var a := lv.player_actor
	var had := g.in_hand()
	u.check(had != null and not had.base_id.begins_with("wpn.thrown."), "NEXT he sets out with a weapon that is not for throwing", had)
	if had != null:
		g.unequip("main_hand")

	var jav := _give("wpn.thrown.javelin", 3)
	await _hold_in_hand(jav[0])
	u.check(Throwing.model(a.weapon) == "javelin", "a javelin is in his hand", GearHolds.model(a.weapon))
	var hits: Array = []
	lv.combat_encounters.combat_hit.connect(func(h: Dictionary) -> void: hits.append(h))

	# AIM, FLY
	var cell := g.quick_cell_of(jav[0].item_id)
	await _face_dummy(9.0)
	var s := await _throw(1.6)
	u.check(not s.flew_before and s.state == ActionFSM.State.WINDUP, "AIM he holds it back for as long as the button is down", s.state)
	u.check(s.back > 0.05, "AIM and the hand goes back behind the shoulder", s.back)
	u.check(String(s.fired.get("variant", "")) == "javelin" and bool(s.fired.get("hard", false)), "FLY let go, it leaves his hand", s.fired.get("variant", "none"))
	u.check(not lv._equipped_world_weapon.visible if is_instance_valid(lv._equipped_world_weapon) else true, "FLY and is in it no longer")
	u.check(_heaps().size() == 1 and lv.valley_gear.heap_near(a.global_position).is_empty(), "SAVE in the air it is in the book, and nobody can pick it up yet", _heaps().size())
	for i in 90:
		await physics_frame
	var hard_dmg := float(hits[0].get("damage", 0.0)) if not hits.is_empty() else 0.0
	u.check(hits.size() == 1 and String(hits[0].get("target_id", "")) == "dummy_timber", "FLY it strikes the straw man it was aimed at", hits.map(func(h: Dictionary) -> String: return "%s %.1f" % [h.get("target_id"), h.get("damage", 0.0)]))
	u.check(g.in_hand() == jav[1] and g.quick_cell_of(jav[1].item_id) == cell and a.weapon != null and a.weapon.visible, "NEXT the second comes to hand, on the same key", [cell, g.quick_cell_of(jav[1].item_id)])
	u.check(lv.valley_gear._flying.is_empty() and _heaps().size() == 1, "REST the first lies where it came down")

	# HARD against a flick
	hits.clear()
	await _face_dummy(6.0)
	s = await _throw(0.03)
	for i in 80:
		await physics_frame
	var soft := float(hits[0].get("damage", 0.0)) if not hits.is_empty() else 0.0
	u.check(String(s.fired.get("variant", "")) == "javelin" and not bool(s.fired.get("hard", true)) and soft > 0.0 and hard_dmg > soft * 1.2, "HARD a held throw hurts more than a flick", "%.1f against %.1f" % [hard_dmg, soft])

	# REST in the turf, and up again
	var far := a.global_position
	lv.world.teleport_player(a, far + Vector3(0.0, 0.2, 3.0))
	await _settle(4)
	lv.player_ctrl.cam_yaw = PI
	lv.player_ctrl.cam_pitch = -0.32
	await _settle(4)
	var n0 := g.ledger.list_items(0).size()
	s = await _throw(0.6)
	for i in 120:
		await physics_frame
	await _settle(3)
	var stuck: Array = _heaps().filter(func(h: Dictionary) -> bool: return bool((h.place as Dictionary).get("stuck", false)))
	u.check(stuck.size() >= 1, "REST thrown at the ground it stands in the turf", _heaps().map(func(h: Dictionary) -> Variant: return h.place))
	u.check(g.in_hand() == had and a.weapon != null and a.weapon.visible, "NEXT after the last his own weapon comes back to hand", [g.in_hand(), had])
	u.check(g.ledger.list_items(0).size() == n0 - 1, "REST it is out of his pack")
	if not stuck.is_empty():
		var at := ValleyGear._heap_at(stuck[-1])
		lv.world.teleport_player(a, at + Vector3(0.0, 0.3, -0.6))      # before it, his eyes on it (with his back to it a tied horse beside him came first)
		await _settle(3)
		var t := lv.interact_target()
		u.check(String(t.get("kind", "")) == "gear_heap", "REST he can take it up", t.get("kind", ""))
		if String(t.get("kind", "")) == "gear_heap":
			lv.valley_gear.take_heap(String(t.ref))
			await _settle(3)
			u.check(not g.ledger.list_items(0).filter(func(i: ItemModel) -> bool: return i.base_id == "wpn.thrown.javelin" and not g.ledger.is_away(0, i.item_id)).is_empty() and g.in_hand() == had,
					"REST and it is his again, his weapon still in hand", g.in_hand())

	# The axe and the knife
	for base_id: String in ["wpn.thrown.axe", "wpn.thrown.knife", "wpn.thrown.rock"]:
		var it := _give(base_id, 1)[0]
		await _hold_in_hand(it)
		hits.clear()
		await _face_dummy(5.0)
		s = await _throw(0.6)
		for i in 150:
			await physics_frame
		u.check(hits.size() == 1 and float(hits[0].get("damage", 0.0)) > 0.0 and lv.valley_gear._flying.is_empty(), "FLY %s strikes and comes to rest" % base_id, [hits.size(), s.fired.get("variant", "none"), lv.valley_gear._flying])

	# FAR
	lv.set_live_weather("clear")
	lv.session.weather_sim.wind_speed_dkts = 0
	lv.session.weather_sim._recompute_wind_vector()
	for how: Array in [["wpn.thrown.knife", &"fp", true], ["wpn.thrown.javelin", &"fp", true], ["wpn.thrown.knife", &"tp", true], ["wpn.thrown.knife", &"tp", false]]:
		var base_id := "%s, %s%s" % [how[0], how[1], "" if how[2] else ", planted, by where the lens is as it leaves"]
		for it: ItemModel in _give(how[0], 1):
			await _hold_in_hand(it)
		await _face_dummy(5.0)
		lv.player_ctrl.set_view(how[1])
		await _settle(20)
		LivingValley.throws_by_last_look = how[2]
		PlayerController.watches_shots = how[2]      # (since the lens stays over his shoulder until the throw is down, the old fault needs the old lens)
		a.command(&"attack_press", {"dir": &"auto"})
		for i in 60:
			await physics_frame
		if how[1] == &"fp":                       # (his own eyes were laid on the dummy, not the lens behind him)
			u.check(lv.wind_aim.mark.is_empty() and not lv.hud.is_wind_mark_visible(), "FAR %s: a mark within reach has no feather in still air" % base_id, lv.wind_aim.mark)
		lv.player_ctrl.cam_yaw = PI              # away over the open ground, at nothing
		lv.player_ctrl.cam_pitch = 0.0
		for i in 60:
			await physics_frame
		var m: Dictionary = lv.wind_aim.mark.duplicate()
		u.check(m.has("short_m") and lv.hud.is_wind_mark_visible(), "FAR %s: beyond it the feather hangs where it will come down" % base_id, m)
		var look := rad_to_deg(asin((lv._player_aim_ray()["forward"] as Vector3).y))
		lv.last_projectile_fired = {}
		a.command(&"attack_release")
		var met := {}
		var flat := Vector3.ZERO
		for i in 400:
			await physics_frame
			var p: Variant = lv.last_projectile_fired.get("projectile")
			if flat == Vector3.ZERO and is_instance_valid(p):
				flat = lv.last_projectile_fired["velocity"]
				(p as RangedArrowProjectile).impacted.connect(func(info: Dictionary) -> void:
					if met.is_empty():
						met.merge(info))
			if not met.is_empty():
				break
		var down: Vector3 = met.get("position", Vector3.INF)
		u.check(m.has("land") and (down.distance_to(m["land"]) < 1.2) == bool(how[2]), "FAR %s: and there it comes down" % base_id, "%s on %s, sent %s from %s; the feather %s, reckoned %s from %s" % [down, met.get("collider"),
			flat, lv.last_projectile_fired.get("muzzle"), m.get("land"), m.get("vel"), m.get("from")])
		var climb := rad_to_deg(atan2(flat.y, Vector2(flat.x, flat.z).length()))
		if how[2]:
			var loft := float(Throwing.row("javelin" if String(how[0]).contains("javelin") else "throwing_knife")["loft"])
			u.check(climb > look + 5.0 and climb < look + loft + 0.5, "FAR %s: sent off %.0f degrees above his look, %.0f are the most, not 45" % [base_id, climb - look, loft], climb)
		LivingValley.throws_by_last_look = true
		PlayerController.watches_shots = true
		for i in 40:
			await physics_frame
	lv.player_ctrl.set_view(&"fp")

	# NEAR
	var ax := _give("wpn.thrown.axe", 1)[0]
	await _hold_in_hand(ax)
	await _face_dummy(1.15)
	lv.player_ctrl.set_view(&"tp")
	hits.clear()
	lv.last_projectile_fired = {}
	a.face_yaw = PI
	await _settle(4)
	a.command(&"attack_press", {"dir": &"auto"})
	await physics_frame
	a.command(&"attack_release")
	for i in 60:
		await physics_frame
	u.check(lv.last_projectile_fired.is_empty() and g.in_hand() == ax, "NEAR a foe at arm's length is struck with it, not thrown at", [hits.size(), lv.last_projectile_fired.get("variant", "none")])

	# SLING, crossbow
	for row: Array in [["wpn.ranged.sling", "sling_stone"], ["wpn.ranged.crossbow", "bolt"]]:
		await _hold_in_hand(_give(row[0], 1)[0])
		await _face_dummy(8.0)
		var w0 := a.anim.whirl
		var turns: Array[float] = []
		var last := w0
		a.command(&"attack_press", {"dir": &"auto"})
		for i in 60:
			await physics_frame
			turns.append(fposmod(a.anim.whirl - last, TAU * 64.0) * 60.0 / TAU)
			last = a.anim.whirl
		a.command(&"attack_release")
		lv.last_projectile_fired = {}
		for i in 40:
			await physics_frame
		u.check(String(lv.last_projectile_fired.get("variant", "")) == row[1], "SLING %s looses a %s" % [row[0], row[1]], lv.last_projectile_fired.get("variant", "none"))
		if row[1] == "sling_stone":
			u.check(turns[12] < 2.2 and turns[58] > 3.0, "SLING it goes round faster as it is drawn", "%.1f, then %.1f turns a second" % [turns[12], turns[58]])
	lv.prepare_for_teardown()
	lv.queue_free()
	await _settle(8)
	quit(u.finish())
