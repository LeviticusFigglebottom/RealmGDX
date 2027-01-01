extends SceneTree
## A foe's arrow never stays in the air where somebody was (the hero's first fight, 1 January: shafts hung beside him at
## the height of his breast). Each is loosed by the encounters' own hand at a hero on open ground.
##   AR1  it strikes him: it stands in a part of his body, goes with him when he walks, then falls off and lies
##   AR2  his shield takes it: it stands in the shield and goes with it, or falls; never more than three in one board
##   AR3  he rolls through it, or is getting up: it flies on and comes to rest in the ground
##   AR4  it misses him: it lands
##   AR5  it strikes one of his company: as with him
##   AR6  planted: one stopped in the air the way it was done before is told apart
##   AR7  who falls lets go what he fought with: it lies on the ground beside him, the hand is open, no part of it through him
## What each took from him is printed: the blow itself is not this file's (test_every_foe_hurts, test_overhaul_p6b_live_combat).
## AR_PICS=<folder>: in a window, a picture of each.
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_arrow_comes_to_rest.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const NEAR_M := 0.15
const ARCHER := "test_archer"

var passes := 0
var fails := 0
var _tmp_dirs: Array[String] = []
var lv: LivingValley
var enc: ValleyCombatEncounters
var hero: RigActor
var at0 := Vector3.ZERO
var bow_at := Vector3.ZERO
var bow := {}
var friend: RigActor = null


func _init() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	passes += int(cond)
	fails += int(not cond)
	print("  [%s] %s" % ["PASS" if cond else "FAIL", what])


func _tmp(n: String) -> String:
	var d := OS.get_user_data_dir().path_join("arrow_rest_" + n)
	DirAccess.make_dir_recursive_absolute(d)
	_tmp_dirs.append(d)
	return d


func _both(n: int) -> void:
	for _i in n:
		if hero != null:
			hero.vitals.stamina = hero.vitals.max_stamina
		await process_frame
		await physics_frame


func _shot(n: String) -> void:
	var d := OS.get_environment("AR_PICS")
	if d == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(d.path_join(n + ".jpg"), 0.9)


func _gy(x: float, z: float) -> float:
	return float(lv.world.landscape.ground_y_at(x, z))


## Level open ground, far from every foe.
func _open_ground() -> Vector3:
	var dsp := lv.world.get_world_3d().direct_space_state
	for r in range(30, 200, 10):
		for k in 24:
			var p := Vector3(sin(k * TAU / 24.0), 0.0, cos(k * TAU / 24.0)) * r
			p.y = _gy(p.x, p.z)
			var good := true
			for t: Dictionary in enc._all_targets():
				good = good and p.distance_to(t["pos"] as Vector3) > 45.0
			for j in 16:
				var q := p + Vector3(sin(j * TAU / 16.0), 0.0, cos(j * TAU / 16.0)) * (14.0 if j % 2 == 0 else 7.0)
				good = good and absf(_gy(q.x, q.z) - p.y) < 0.7 and not HitSweeper.world_blocks(dsp, p + Vector3.UP * 1.1, q + Vector3.UP * 1.1, [])
			if good:
				return p
	return Vector3.INF


func _stand(back := 0.0) -> void:
	lv.world.teleport_player(hero, at0 + Vector3(0.0, 0.05, -back))
	hero.velocity = Vector3.ZERO
	hero.vitals.reset()
	hero.command(&"move", {"dir": Vector3.ZERO})
	_face()
	await _both(8)


func _face() -> void:
	var to := bow_at - at0
	lv.player_ctrl.cam_yaw = atan2(-to.x, -to.z)
	hero.face_yaw = atan2(to.x, to.z)
	hero.rotation.y = hero.face_yaw


func _loose(at: Vector3) -> RangedArrowProjectile:
	enc._fire_marksman_arrow(bow, at)
	return enc._enemy_arrows.back()["node"]


func _tip(p: RangedArrowProjectile) -> Vector3:
	return p.global_transform * Vector3(0.0, 0.0, 0.04)


## {on: who carries it | "ground" | ""}: what holds a resting arrow, by its parent or by what lies within NEAR_M of its point.
func _held_by(p: RangedArrowProjectile) -> String:
	var n: Node = p.get_parent()
	while n != null:
		if n is RigActor:
			return ("shield of " if String(p.get_parent().get_meta(&"shield_kind", "")) != "" else "%s of " % p.get_parent().name) + ("him" if n == hero else "another")
		n = n.get_parent()
	var q := PhysicsShapeQueryParameters3D.new()
	var b := SphereShape3D.new()
	b.radius = NEAR_M
	q.shape = b
	q.transform = Transform3D(Basis.IDENTITY, _tip(p))
	q.collision_mask = HitSweeper.WORLD_LAYER
	return "ground" if not lv.world.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty() or _tip(p).y < _gy(p.global_position.x, p.global_position.z) + NEAR_M else ""


## Until it rests, falls and rests, or is gone; {on, secs, hung}
func _comes_to_rest(p: RangedArrowProjectile) -> String:
	for i in 260:
		await _both(1)
		if not is_instance_valid(p) or p.is_queued_for_deletion() or p.state == RangedArrowProjectile.State.EXPIRED:
			return "gone"
		if p.is_lodged():
			await _both(2)
			return _held_by(p) if is_instance_valid(p) else "gone"
	return "flies for ever"


func _count(rows: Array) -> Dictionary:
	var out := {}
	for r: Variant in rows:
		out[r] = int(out.get(r, 0)) + 1
	return out


func _row_him() -> void:
	var on: Array = []
	var lost: Array = []
	var goes := 0
	var lies := 0
	for i in 6:
		await _stand()
		var hp := hero.vitals.hp
		var p := _loose(hero.global_position)
		on.append(await _comes_to_rest(p))
		lost.append(snappedf(hp - hero.vitals.hp, 0.01))
		if i == 0:
			await _shot("1_struck")
		if not is_instance_valid(p) or on[-1] == "":
			continue
		var was := _tip(p)
		var him := hero.global_position
		hero.command(&"move", {"dir": Vector3(1.0, 0.0, 0.0)})
		await _both(30)
		if is_instance_valid(p):
			goes += int((_tip(p) - was).distance_to(hero.global_position - him) < 0.6 and hero.global_position.distance_to(him) > 0.5)
			if i == 1:
				await _shot("1_struck_and_walks")
		hero.command(&"move", {"dir": Vector3.ZERO})
		await _both(150)
		lies += int(is_instance_valid(p) and p.is_lodged() and _held_by(p) == "ground")
		if i == 1:
			await _shot("1_struck_fallen_out")
	print("    it took ", lost)
	_ok(on.all(func(o: String) -> bool: return o.ends_with("of him")) and goes == 6 and lies == 6, "AR1 he is struck: it stands in %s, goes with him %d of 6, has fallen off and lies %d of 6" % [_count(on), goes, lies])


func _row_shield() -> void:
	var on: Array = []
	var lost: Array = []
	var most := 0
	await _stand()
	hero.command(&"block", {"on": true, "dir": &""})
	await _both(40)
	for i in 6:
		hero.vitals.reset()
		_face()
		var hp := hero.vitals.hp
		var p := _loose(hero.global_position)
		on.append(await _comes_to_rest(p))
		lost.append(snappedf(hp - hero.vitals.hp, 0.01))
		var board := hero.rig.held(&"weapon_l")
		var n := 0
		for c: Node in board.get_children() if board != null else []:
			n += int(c is RangedArrowProjectile and not c.is_queued_for_deletion())
		most = maxi(most, n)
		if i in [0, 2]:
			await _shot("2_shield_%d" % (i + 1))
		await _both(30)
	lv.player_ctrl.cam_yaw += PI * 0.75
	await _both(20)
	await _shot("2_shield_from_before")
	hero.command(&"block", {"on": false})
	await _both(20)
	await _shot("2_shield_lowered")
	print("    it took ", lost)
	_ok(on.all(func(o: String) -> bool: return o in ["shield of him", "ground", "gone"]) and on.has("shield of him") and most <= 3, "AR2 the shield takes it: %s, %d at most in the board" % [_count(on), most])


func _row_past() -> void:
	var on: Array = []
	var whole := 0
	var past := 0
	for i in 6:
		await _stand()
		var hp := hero.vitals.hp
		var him := hero.global_position
		hero.command(&"dodge", {"dir": (bow_at - at0).normalized() * (1.0 if i % 2 == 0 else -1.0)})
		await _both(3 + i % 3)
		var p := _loose(hero.global_position)
		var o := await _comes_to_rest(p)
		if is_equal_approx(hp, hero.vitals.hp):
			whole += 1
			on.append(o)
			past += int(is_instance_valid(p) and (_tip(p) - him).dot((at0 - bow_at).normalized()) > 1.0)
			if i == 0:
				await _shot("3_rolled")
	_ok(whole >= 3 and past >= 3 and on.all(func(o: String) -> bool: return o == "ground"), "AR3 he rolls through %d of 6 unhurt: %s, %d of them behind him" % [whole, _count(on), past])


func _row_miss() -> void:
	var on: Array = []
	for i in 6:
		await _stand()
		var side := (bow_at - at0).normalized().cross(Vector3.UP) * (1.6 if i % 2 == 0 else -1.6)
		on.append(await _comes_to_rest(_loose(hero.global_position + side + Vector3.DOWN * 0.15 * i)))
	_ok(on.all(func(o: String) -> bool: return o in ["ground", "gone"]) and on.has("ground"), "AR4 it goes past him: %s" % _count(on))


func _row_friend() -> void:
	enc._ensure_proxy()
	friend = enc._proxy
	var side := (bow_at - at0).normalized().cross(Vector3.UP) * 3.0
	var there := at0 + side
	there.y = _gy(there.x, there.z)
	enc.ally_rows_fn = func() -> Array:
		friend.global_position = there
		return [{"slot": -1, "actor": friend, "pos": there, "sprinting": false, "gait": "", "untouchable": false, "held": false, "down": false, "proxy": false, "ally": true}]
	var on: Array = []
	for i in 4:
		await _stand()
		friend.vitals.reset()
		on.append(await _comes_to_rest(_loose(there)))
	enc.ally_rows_fn = Callable()
	_ok(on.all(func(o: String) -> bool: return o.ends_with("of another")), "AR5 one of his company is struck: %s" % _count(on))


func _row_planted() -> void:
	await _stand()
	var p := _loose(at0 + Vector3(0.0, 0.0, 6.0))
	await _both(1)
	p.lodge_at(at0 + Vector3(1.0, 1.2, 0.0), Vector3.UP, null, "wood", false)
	await _both(2)
	_ok(is_instance_valid(p) and _held_by(p) == "", "AR6 planted: stopped in the air, it is held by nothing ('%s')" % (_held_by(p) if is_instance_valid(p) else "gone"))


func _box_of(n: Node3D) -> AABB:
	var out := AABB()
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var b := (n.global_transform.affine_inverse() * m.global_transform) * m.mesh.get_aabb() if m.mesh != null and m.visible else AABB()
		out = b if out.size == Vector3.ZERO else out.merge(b) if b.size != Vector3.ZERO else out
	return out


func _row_hand() -> void:
	var said: Array[String] = []
	var bad := 0
	var n := 0
	for f: Dictionary in enc._all_targets():
		if String(f.get("kind", "")) != "bandit" or not bool(f.get("alive", false)) or f.get("actor") == null:
			continue
		var body := f["actor"] as EncounterActor
		if not is_instance_valid(body) or body.weapon == null:
			continue
		n += 1
		f["hp"] = 1.0
		f["poise"] = 1.0
		var me := (f["pos"] as Vector3) + Vector3(sin(float(f["yaw"])), 0.0, cos(float(f["yaw"]))) * 1.4
		me.y = _gy(me.x, me.z)
		lv.world.teleport_player(hero, me + Vector3.UP * 0.05)
		hero.vitals.reset()
		var mv := lv.weapon_loadout.get_active_moveset()
		for _try in 6:
			if not bool(f["alive"]):
				break
			me = (f["pos"] as Vector3) + Vector3(sin(float(f["yaw"])), 0.0, cos(float(f["yaw"]))) * 1.4
			enc.apply_player_melee_hit(me + Vector3.UP * 1.0, ((f["pos"] as Vector3) - me).normalized(), mv, me)
			f["hp"] = minf(f["hp"], 1.0)
			await _both(4)
		var look := body.global_position - hero.global_position
		lv.player_ctrl.cam_yaw = atan2(-look.x, -look.z)
		for i in 150:
			hero.vitals.reset()
			await _both(1)
		await _shot("7_%s" % f["id"])
		var box := _box_of(body.weapon)
		var long := box.size.max_axis_index()
		var high := 0.0
		var through := 0
		for j in 21:
			var l := box.get_center()
			l[long] = box.position[long] + box.size[long] * j / 20.0
			var p := body.weapon.global_transform * l
			high = maxf(high, p.y - _gy(p.x, p.z))
			for h: Hurtbox in body._hurt_areas():
				if h.signed_distance(p) < -0.02:
					through += 1
					break
		var ok := high < 0.22 and through <= 1
		bad += int(not ok)
		said.append("%s (%s) up to %.2f m over the ground, %d of 21 points in him" % [f["id"], f.get("archetype", ""), high, through])
	_ok(n >= 3 and bad == 0, "AR7 %d fallen, what they held lies by them:\n      %s" % [n, "\n      ".join(said)])


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	lv = (load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = _tmp("saves")
	lv.prefs_dir = _tmp("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = _tmp("quick").path_join("quick.rlmsav")
	root.add_child(lv)
	await _both(20)
	lv._ensure_gear()
	lv.valley_gear.lend_practice_arms("Ser Aldric")
	await _both(4)
	enc = lv.combat_encounters
	hero = lv.player_actor
	await _both(40)
	lv.action_equip_weapon_in_slot(1, "arming_sword", "steel", "heater_shield")
	lv.action_select_weapon_slot(1)
	if lv.ai_director != null:
		lv.ai_director.set_hour(12.0)
	at0 = _open_ground()
	_ok(at0 != Vector3.INF, "AR0 open ground at %s" % at0)
	if at0 == Vector3.INF:
		quit(1)
		return
	bow_at = at0 + Vector3(0.0, 0.0, -12.0)
	bow_at.y = _gy(bow_at.x, bow_at.z)
	bow = (enc._targets_by_id["bandit_marksman"] as Dictionary).duplicate()
	bow.merge({"id": ARCHER, "pos": bow_at, "actor": null, "collider": null}, true)
	enc._targets_by_id[ARCHER] = bow
	lv.world.teleport_player(hero, at0)
	await _both(60)
	await _row_him()
	await _row_shield()
	await _row_past()
	await _row_miss()
	await _row_friend()
	await _row_planted()
	await _row_hand()
	enc._targets_by_id.erase(ARCHER)
	root.remove_child(lv)
	lv.free()
	await process_frame
	OS.set_environment("REALM_REGION", "")
	for d in _tmp_dirs:
		OS.move_to_trash(d)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)
