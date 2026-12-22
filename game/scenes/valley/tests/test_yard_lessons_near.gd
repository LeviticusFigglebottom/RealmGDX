extends SceneTree
## The yard's lessons count from wherever he stands (QA playtest 2: a spell cast nearer than 2.3 m to the straw man was
## a harmless touch, and the road waited for it). The spell is cast by its key, every blow goes through the body's own swing, the crosshair on the straw
## man, in both views:
##   YN1  the bolt strikes him from arm's length to 5.5 m
##   YN2  the arrow too
##   YN3  a quick cut and a heavy blow strike him from as near as he can stand
##   YN5  he presses, turns 50 degrees and lets go: the bolt goes where the crosshair is then, also at one who steps aside
##   YN4  the ground before his feet still takes the touch form; without a staff the cast says what is missing
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_yard_lessons_near.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const NEAR: Array[float] = [0.8, 1.0, 2.0, 2.6, 4.0, 5.5]

var passes := 0
var fails := 0
var hits: Array[Dictionary] = []
var _tmp_dirs: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	if cond:
		passes += 1
	else:
		fails += 1
	print("  [%s] %s" % ["PASS" if cond else "FAIL", what])


func _tmp(n: String) -> String:
	var d := OS.get_user_data_dir().path_join("yard_near_" + n)
	DirAccess.make_dir_recursive_absolute(d)
	_tmp_dirs.append(d)
	return d


func _both(n: int) -> void:
	for _i in n:
		await process_frame
		await physics_frame


## The key the player has for `action`, pressed.
func _key(action: StringName) -> InputEventKey:
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventKey:
			var k := (ev as InputEventKey).duplicate() as InputEventKey
			k.pressed = true
			return k
	return null


## Turns the lens so that the crosshair lies on `at` from where it stands now.
func _lay_on(lv: LivingValley, at: Vector3) -> void:
	var ray: Dictionary = lv._player_aim_ray()
	var to := (at - (ray["origin"] as Vector3)).normalized()
	var f := (ray["forward"] as Vector3).normalized()
	lv.player_ctrl.cam_yaw += wrapf(atan2(-to.x, -to.z) - atan2(-f.x, -f.z), -PI, PI)
	lv.player_ctrl.cam_pitch += asin(clampf(to.y, -1.0, 1.0)) - asin(clampf(f.y, -1.0, 1.0))


## The spell key, and what the player's hand does with the lens until the bolt is away.
func _cast_while(lv: LivingValley, hand: Callable) -> Dictionary:
	hits.clear()
	lv.last_projectile_fired = {}
	root.push_input(_key(&"cast_bolt"))
	for i in 60:
		await _both(1)
		if not lv.last_projectile_fired.is_empty():
			break
		hand.call(i)
	return lv.last_projectile_fired.duplicate()


func _turns(lv: LivingValley, dummy: Vector3, side: Vector3, view: StringName) -> void:
	var chest := dummy + Vector3(0.0, 1.1, 0.0)
	# Onto him: he presses looking 50 degrees past, and has the crosshair on him as it leaves.
	var on := {}
	for d: float in [1.0, 2.0, 4.0]:
		await _stand(lv, dummy, side, d)
		lv.player_ctrl.cam_yaw += deg_to_rad(50.0)
		await _both(6)
		await _cast_while(lv, func(i: int) -> void:
			if i >= 3:
				_lay_on(lv, chest))
		on[d] = await _struck("spell_bolt")
		await _rest(lv)
	_ok(not on.values().has(false), "YN5 %s: pressed looking past him and turned onto him, it strikes at %s m" % [view, on])
	# Off him: he presses on him and turns away.
	await _stand(lv, dummy, side, 4.0)
	var fired := await _cast_while(lv, func(i: int) -> void:
		if i >= 3 and i < 8:
			lv.player_ctrl.cam_yaw += deg_to_rad(10.0))
	var way := ((fired.get("aim_point", Vector3.ZERO) as Vector3) - (fired.get("muzzle", Vector3.ZERO) as Vector3)) * Vector3(1, 0, 1)
	var look := (lv._player_aim_ray()["forward"] as Vector3) * Vector3(1, 0, 1)
	var off := rad_to_deg(way.angle_to(look))
	var struck := await _struck("spell_bolt")
	_ok(not fired.is_empty() and not struck and off < 25.0, "YN5 %s: turned away before it leaves, it goes where he looks (%.0f degrees off) and spares him" % [view, off])
	await _rest(lv)
	# One who steps aside, 2 m/s, and the crosshair kept on him.
	var body := _hit_body(lv, "dummy_timber")
	var row: Dictionary = lv.combat_encounters._targets_by_id["dummy_timber"]
	var was := body.global_position
	var across := side.cross(Vector3.UP).normalized()
	var stepped := {}
	for way_s: float in [-1.0, 1.0]:
		await _stand(lv, dummy, side, 3.0)
		var step := {"s": 0.0}
		await _cast_while(lv, func(_i: int) -> void:
			step.s = float(step.s) + 2.0 / 60.0
			body.global_position = was + across * way_s * float(step.s)
			row["pos"] = dummy + across * way_s * float(step.s)
			_lay_on(lv, chest + across * way_s * float(step.s)))
		stepped["%.1f m %s" % [float(step.s), "left" if way_s < 0.0 else "right"]] = await _struck("spell_bolt")
		body.global_position = was
		row["pos"] = dummy
		await _rest(lv)
	_ok(not stepped.values().has(false), "YN5 %s: he steps aside as it is cast, the crosshair on him: %s" % [view, stepped])


func _hit_body(at: Node, id: String) -> Node3D:
	for n: Node in at.find_children("HitBody_" + id, "StaticBody3D", true, false):
		return n as Node3D
	return null


## He stands `d` metres from the straw man, on the open side `side`, with the crosshair on its chest.
func _stand(lv: LivingValley, dummy: Vector3, side: Vector3, d: float) -> void:
	var p := dummy + side * d
	p.y = float(lv.world.landscape.ground_y_at(p.x, p.z)) + 0.1
	lv.world.teleport_player(lv.player_actor, p)
	lv.player_actor.velocity = Vector3.ZERO
	lv.player_actor.face_yaw = atan2(-side.x, -side.z)
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI
	await _both(24)
	await _aim(lv, dummy)


## Lays the crosshair on the straw man's chest, as the player's hand does.
func _aim(lv: LivingValley, dummy: Vector3) -> void:
	var chest := dummy + Vector3(0.0, 1.1, 0.0)
	for _i in 6:
		await _both(4)
		var ray: Dictionary = lv._player_aim_ray()
		var to := (chest - (ray["origin"] as Vector3)).normalized()
		var f := (ray["forward"] as Vector3).normalized()
		lv.player_ctrl.cam_yaw += wrapf(atan2(-to.x, -to.z) - atan2(-f.x, -f.z), -PI, PI)
		lv.player_ctrl.cam_pitch += asin(clampf(to.y, -1.0, 1.0)) - asin(clampf(f.y, -1.0, 1.0))
	await _both(4)


## Takes the first arm of the quick bar that is of `arch` ("" none: whatever cuts).
func _take_up(lv: LivingValley, arch: String) -> void:
	for i in range(1, 9):
		lv.action_select_weapon_slot(i)
		await _both(3)
		var a := lv._active_archetype()
		if a == arch or (arch == "" and not a in ["recurve_bow", "spell_staff"]):
			return


## Waits up to 2.5 s for a blow of `source` on a straw man.
func _struck(source: String) -> bool:
	for _i in 150:
		await _both(1)
		for h: Dictionary in hits:
			if String(h.get("target_kind", "")) == "dummy" and bool(h.get("hit", true)) and String(h.get("source", "melee")) == source:
				return true
	return false


func _rest(lv: LivingValley) -> void:
	for _i in 180:
		await _both(1)
		if lv.player_actor.fsm.state == ActionFSM.State.IDLE and lv._active_projectiles.is_empty():
			break
	lv.player_actor.vitals.reset()
	lv.last_projectile_fired = {}
	hits.clear()


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var lv := (load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = _tmp("saves")
	lv.prefs_dir = _tmp("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = _tmp("quick").path_join("quick.rlmsav")
	root.add_child(lv)
	await _both(20)
	var ce := lv.combat_encounters
	ce.combat_hit.connect(func(h: Dictionary) -> void: hits.append(h))
	lv._ensure_gear()
	lv.valley_gear.lend_practice_arms("Ser Aldric")
	await _both(4)
	var dummy: Vector3 = ce.get_target_status("dummy_timber")["pos"]
	var side := Vector3.BACK
	var dsp := lv.world.get_world_3d().direct_space_state
	for k in 12:
		var s := Vector3(sin(float(k) * TAU / 12.0), 0.0, cos(float(k) * TAU / 12.0))
		if not HitSweeper.world_blocks(dsp, dummy + s * 6.5 + Vector3(0, 1.1, 0), dummy + Vector3(0, 1.17, 0), lv._player_shot_exclude()):
			side = s
			break
	for view: StringName in [&"tp", &"fp"]:
		if lv.player_ctrl.view != view:
			lv.toggle_camera_view()
		await _both(20)
		await _take_up(lv, "spell_staff")
		_ok(lv._active_archetype() == "spell_staff", "YN1 %s: Aldric's practice staff is in his hand" % view)
		var bolts := {}
		var by_reach_only := 0
		for d: float in NEAR:
			await _stand(lv, dummy, side, d)
			hits.clear()
			var shot := lv._solve_shot(34.0, 0.0, 0.4)
			by_reach_only += int((shot["muzzle"] as Vector3).distance_to(shot["aim_point"] as Vector3) <= lv.spell_touch_reach())
			root.push_input(_key(&"cast_bolt"))
			bolts[d] = await _struck("spell_bolt")
			await _rest(lv)
		_ok(not bolts.values().has(false), "YN1 %s: the bolt strikes the straw man at %s m" % [view, bolts])
		await _stand(lv, dummy, side, 1.0)
		hits.clear()
		lv.action_cast_spell_touch()             # (what the key did here before)
		_ok(by_reach_only >= 2 and not await _struck("spell_bolt"), "YN1 %s planted: the touch, which %d of them were by reach alone, strikes nobody" % [view, by_reach_only])
		await _rest(lv)
		await _turns(lv, dummy, side, view)
		await _take_up(lv, "recurve_bow")
		var arrows := {}
		for d: float in NEAR:
			await _stand(lv, dummy, side, d)
			hits.clear()
			lv.player_actor.command(&"attack_press", {"dir": &"auto"})
			await _both(50)
			await _aim(lv, dummy)            # (a held draw: he lays the crosshair on again)
			lv.player_actor.command(&"attack_release", {})
			arrows[d] = await _struck("arrow")
			await _rest(lv)
		_ok(not arrows.values().has(false), "YN2 %s: the arrow strikes him at %s m" % [view, arrows])
		await _take_up(lv, "")
		for heavy: bool in [false, true]:
			var blows := {}
			for d: float in [0.8, 1.0, 1.4]:
				await _stand(lv, dummy, side, d)
				hits.clear()
				lv.player_actor.command(&"attack_press", {"dir": &"auto"})
				await _both(35 if heavy else 2)
				lv.player_actor.command(&"attack_release", {})
				blows[d] = await _struck("melee") and bool(lv.last_melee_swing.get("heavy", false)) == heavy
				await _rest(lv)
			_ok(not blows.values().has(false), "YN3 %s: a %s strikes him at %s m" % [view, "heavy blow" if heavy else "quick cut", blows])
	await _take_up(lv, "spell_staff")
	await _stand(lv, dummy, side, 5.5)
	lv.player_ctrl.cam_pitch = -1.45
	await _both(40)
	_ok(lv.spell_touch_wanted(), "YN4 the ground before his feet takes the touch form")
	await _take_up(lv, "")
	var no := lv.action_cast_spell()
	_ok(not bool(no.get("ok", true)), "YN4 no staff, no spell (%s)" % no.get("why", ""))
	root.remove_child(lv)
	lv.free()
	await process_frame
	OS.set_environment("REALM_REGION", "")
	for d2 in _tmp_dirs:
		OS.move_to_trash(d2)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)
