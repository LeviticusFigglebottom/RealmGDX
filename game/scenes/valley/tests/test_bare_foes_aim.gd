extends SceneTree
## The crosshair and the barrow's foes, who have no collider (LivingValley._bare_body_on). One foe is stood one step
## before a wall and held still; the hero casts by the key and looses arrows at him, the crosshair on him:
##   BF1  from 1, 2 and 4 m, both views, aim assist on and off, the spell and the arrow take health from him
##   BF2  behind the stone of that wall he is not picked up, and nothing goes through to him (planted: the same
##        question asked past the stone finds him)
##   BF3  between the lens and the hero, behind his back, he is not picked up either
##   BF4  a dead one lying in the way does not catch the shot meant for the living one behind him
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_bare_foes_aim.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var passes := 0
var fails := 0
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
	var d := OS.get_user_data_dir().path_join("bare_foes_" + n)
	DirAccess.make_dir_recursive_absolute(d)
	_tmp_dirs.append(d)
	return d


func _both(n: int) -> void:
	for _i in n:
		await process_frame
		await physics_frame


func _key(action: StringName) -> InputEventKey:
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventKey:
			var k := (ev as InputEventKey).duplicate() as InputEventKey
			k.pressed = true
			return k
	return null


func _lay_on(lv: LivingValley, at: Vector3) -> void:
	var ray: Dictionary = lv._player_aim_ray()
	var to := (at - (ray["origin"] as Vector3)).normalized()
	var f := (ray["forward"] as Vector3).normalized()
	lv.player_ctrl.cam_yaw += wrapf(atan2(-to.x, -to.z) - atan2(-f.x, -f.z), -PI, PI)
	lv.player_ctrl.cam_pitch += asin(clampf(to.y, -1.0, 1.0)) - asin(clampf(f.y, -1.0, 1.0))


## A stand one step before a wall with 4 m of open floor before it: {at, way (toward the wall), wall (m)}, or {}.
func _before_wall(lv: LivingValley, b: DungeonBestiary) -> Dictionary:
	var dsp := lv.world.get_world_3d().direct_space_state
	var up := Vector3(0, 1.1, 0)
	var n := 0
	for col: Vector2i in b._stand_cols:
		n += 1
		if n % 23 != 0:
			continue
		for y: int in b._stand_cols[col]:
			var at := b.cell_to_world(Vector3(col.x, y, col.y))
			for k in 4:
				var way := Vector3(sin(k * TAU / 4.0), 0.0, cos(k * TAU / 4.0))
				var hit := dsp.intersect_ray(PhysicsRayQueryParameters3D.create(at + up, at + up + way * 1.3, 1, lv._player_shot_exclude()))
				if hit.is_empty() or (hit["position"] as Vector3).distance_to(at + up) < 0.6 or absf((hit["normal"] as Vector3).dot(way)) < 0.95:
					continue
				var free := true
				for d: float in [1.0, 2.0, 4.0, 5.0]:
					var c := b._stand_at(b.world_to_cell(at - way * d))
					free = free and c.x >= 0 and absf(b.cell_to_world(Vector3(c)).y - at.y) < 0.15
				for x: float in [-0.9, 0.0, 0.9]:
					for h: float in [0.6, 1.2, 2.0]:
						var s := way.cross(Vector3.UP) * x + Vector3(0, h, 0)
						free = free and not HitSweeper.world_blocks(dsp, at - way * 6.5 + s, at + s * Vector3(0.3, 1, 0.3), lv._player_shot_exclude())
				if free:
					return {"at": at, "way": way, "wall": (hit["position"] as Vector3).distance_to(at + up)}
	return {}


func _take_up(lv: LivingValley, arch: String) -> void:
	for i in range(1, 9):
		lv.action_select_weapon_slot(i)
		await _both(3)
		if lv._active_archetype() == arch:
			return


## One shot from `stand` with the crosshair kept on `mark`: what the solver said as it left {on_body, aim_point}.
func _shoot(lv: LivingValley, stand: Vector3, mark: Vector3, spell: bool) -> Dictionary:
	lv.world.teleport_player(lv.player_actor, stand)
	lv.player_actor.velocity = Vector3.ZERO
	lv.player_actor.vitals.reset()
	lv.player_actor.face_yaw = atan2(mark.x - stand.x, mark.z - stand.z)
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI
	await _both(24)
	for _i in 6:
		_lay_on(lv, mark)
		await _both(4)
	lv.last_projectile_fired = {}
	if spell:
		root.push_input(_key(&"cast_bolt"))
	else:
		lv.player_actor.command(&"attack_press", {"dir": &"auto"})
		for _i in 50:
			_lay_on(lv, mark)
			await _both(1)
		lv.player_actor.command(&"attack_release", {})
	var said := {}
	for _i in 60:
		if not lv.last_projectile_fired.is_empty():
			break
		_lay_on(lv, mark)
		said = lv._solve_shot(34.0, 0.0, 0.4)
		await _both(1)
	for _i in 180:
		await _both(1)
		if lv._active_projectiles.is_empty() and lv.player_actor.fsm.state == ActionFSM.State.IDLE:
			break
	return said


func _put(b: DungeonBestiary, rec: Dictionary, at: Vector3, alive := true) -> void:
	rec.cell = b.world_to_cell(at)
	rec.erase("drawn")
	rec.lurk = false
	rec.alive = alive
	var ai: MonsterAI = rec.ai
	ai.max_hp = 1000.0
	ai.hp = 1000.0 if alive else 0.0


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
	lv._ensure_gear()
	lv.valley_gear.lend_practice_arms("Ser Aldric")
	await _both(4)
	lv.action_toggle_dungeon()
	await _both(30)
	var b := lv._dungeon_foes()
	var spot := _before_wall(lv, b) if b != null else {}
	_ok(b != null and b.occupants.size() >= 2 and not spot.is_empty(), "the barrow has its foes and a place one step before a wall (%s)" % [spot])
	if fails > 0:
		quit(1)
		return
	var folk: Array = b.occupants.duplicate()
	var foe: Dictionary = {}
	var other: Dictionary = {}
	for rec: Dictionary in folk:                # one of a man's height, so that the two views aim alike
		if foe.is_empty() and b._height_of(rec) > 1.3:
			foe = rec
		elif other.is_empty():
			other = rec
	b.occupants.clear()
	b.occupants.append(foe)
	b.hold_still = true
	var at: Vector3 = spot.at
	var way: Vector3 = spot.way
	var ai: MonsterAI = foe.ai
	var breast := Vector3(0.0, b._height_of(foe) * 0.6, 0.0)
	print("  the foe: %s, %.2f m high, %.2f m thick" % [foe.display_name, b._height_of(foe), float(foe.radius) * 2.0])
	for view: StringName in [&"tp", &"fp"]:
		if lv.player_ctrl.view != view:
			lv.toggle_camera_view()
		await _both(20)
		for spell: bool in [true, false]:
			await _take_up(lv, "spell_staff" if spell else "recurve_bow")
			for assist: float in [1.0, 0.0]:
				lv.player_ctrl.aim_assist = assist
				var word := "%s, %s, assist %s" % [view, "spell" if spell else "arrow", "on" if assist > 0.0 else "off"]
				var hurt := {}
				for d: float in [1.0, 2.0, 4.0]:
					_put(b, foe, at)
					# a hand's breadth beside his middle, as a player aims: the assist's 2.5 degrees do not reach it near by
					await _shoot(lv, at - way * d, at + breast + way.cross(Vector3.UP) * float(foe.radius) * 0.6, spell)
					hurt["%d m" % int(d)] = ai.hp < 1000.0
				_ok(not hurt.values().has(false), "BF1 %s: one step before a wall he is hurt: %s" % [word, hurt])
				# behind the stone
				var beyond := at + way * (float(spot.wall) + float(foe.radius) + 0.5)
				_put(b, foe, beyond)
				var said := await _shoot(lv, at - way * 2.0, beyond + breast, spell)
				var past := lv._bare_body_on(at - way * 2.0 + breast, beyond + breast) if lv.has_method(&"_bare_body_on") else {"t": 1.0}
				_ok(ai.hp >= 1000.0 and not bool(said.get("on_body", true)) and not past.is_empty(), "BF2 %s: behind the wall he is neither picked up nor hurt (hp %.0f)" % [word, ai.hp])
				# behind the hero's back, on the lens's way
				_put(b, foe, at - way * 3.0)
				said = await _shoot(lv, at - way * 2.0, at + breast + way * float(spot.wall), spell)
				_ok(ai.hp >= 1000.0 and not bool(said.get("on_body", true)), "BF3 %s: behind the hero's back he is neither picked up nor hurt (hp %.0f)" % [word, ai.hp])
				# a dead one in the way
				b.occupants.append(other)
				_put(b, foe, at)
				_put(b, other, at - way * 1.5, false)
				await _shoot(lv, at - way * 4.0, at + breast, spell)
				_ok(ai.hp < 1000.0, "BF4 %s: a dead %s in the way does not catch his shot (hp %.0f)" % [word, other.display_name, ai.hp])
				b.occupants.erase(other)
	b.occupants.clear()
	b.occupants.append_array(folk)
	root.remove_child(lv)
	lv.free()
	await process_frame
	OS.set_environment("REALM_REGION", "")
	for d2 in _tmp_dirs:
		OS.move_to_trash(d2)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)
