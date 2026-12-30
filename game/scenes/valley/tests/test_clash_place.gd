extends SceneTree
## Where a clash is seen, in the real valley:
##   CP1  a robber's sword on the hero's, parried and blocked: the spark is between the two drawn blades, no farther from either than half
##        the gap between them; planted, where it was before: beside them
##   CP2  the hero's sword on a barrow's wall: one spark a swing, on the stone and on the blade; three metres off it none
##   CP3  that ring tells nobody anything: no noise of his body beside a swing's own, and nobody in the barrow knows more than before
##   godot --headless --path game --fixed-fps 60 --script res://scenes/valley/tests/test_clash_place.gd

const TIGHT_M := 0.04

var _lv: LivingValley
var _a: RigActor
var _pass := 0
var _fail := 0
var _noises: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, good: bool, what: String) -> void:
	print("  [%s] %s %s" % ["PASS" if good else "FAIL", id, what])
	_pass += int(good)
	_fail += int(not good)


func _phys(n: int) -> void:
	for i in n:
		await physics_frame


func _face(at: Vector3) -> void:
	var d := at - _a.global_position
	_a.face_yaw = atan2(d.x, d.z)
	_lv.player_ctrl.cam_yaw = wrapf(_a.face_yaw + PI, -PI, PI)


func _off(p: Vector3, seg: Array) -> float:
	return p.distance_to(Geometry3D.get_closest_point_to_segment(p, seg[0], seg[1]))


func _run() -> void:
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	_lv.valley_seed = 42
	var tmp := OS.get_user_data_dir().path_join("test_clash_place_%d" % Time.get_ticks_msec())
	_lv.autosave_root = tmp.path_join("saves")
	_lv.prefs_dir = tmp.path_join("prefs")
	_lv.enable_autosave = false
	root.add_child(_lv)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 240000 and (_lv.player_actor == null or _lv.combat_encounters == null or not _lv._ready_done or _lv.world.is_held(_lv.player_actor)):
		await process_frame
	await _phys(40)
	_a = _lv.player_actor
	_lv.action_equip_weapon_in_slot(1, "arming_sword", "steel", "")
	_lv.action_select_weapon_slot(1)
	await _phys(50)
	await _blades()
	await _walls()
	print("test_clash_place: %d pass, %d not" % [_pass, _fail])
	quit(_fail)


func _blades() -> void:
	var home := _a.global_position
	for planted: bool in [false, true]:
		LivingValley.planted_beside = planted
		var worst := 0.0
		var seen := {}
		var told := PackedStringArray()
		for parry: bool in [true, false]:
			var at := home + Vector3(0.0, 0.0, -1.6)
			at.y = _lv.world.ground_y_at(at.x, at.z)
			_lv.world.teleport_player(_a, home + Vector3(0.0, 0.1, 0.0))
			var f := _lv.combat_encounters.spawn_battle_fighter({"id": "clash:%s%s" % [parry, planted], "display_name": "Robber", "kind": "bandit", "faction": "bandit", "role": &"commoner", "gear_kit": &"outlaw",
				"archetype": "arming_sword", "shield_kind": "", "material_tier": "iron", "hp": 90.0, "poise": 40.0, "attack_damage": 6.0, "attack_poise": 4.0, "move_speed": 3.2, "hostile": true, "mortal": true,
				"side": "b", "pos": at, "person_seed": 77, "brain_id": "bandit_skirmisher", "traits": {"bold": 95, "hot": 80}, "patrol_points": [at], "impact_material": "flesh"})
			f["aggro"] = true
			f["state"] = "chase"
			var vfx := _lv.combat_feedback_vfx
			vfx.last_clash = {}
			var up := false
			var got := 0
			for i in 2400:
				_a.vitals.hp = _a.vitals.max_hp
				_a.vitals.stamina = _a.vitals.max_stamina
				_face(f["pos"])
				var left := float(f.get("windup_sec", 0.6)) - float(f.get("state_t", 0.0)) if String(f["state"]) == "windup" else 9.0
				var want := not parry or left < 0.05 or String(f["state"]) == "active"
				if want != up:
					up = want
					_a.command(&"block", {"on": up})
				await physics_frame
				if vfx.last_clash.is_empty():
					continue
				var foe := f["actor"] as RigActor
				var mine := _a.weapon_segment()
				var his := foe.weapon_segment()
				var p := Geometry3D.get_closest_points_between_segments(mine[0], mine[1], his[0], his[1])
				var gap := p[0].distance_to(p[1])
				var off := maxf(_off(vfx.last_clash["at"], mine), _off(vfx.last_clash["at"], his))
				told.append("%s gap %.0f off %.0f" % [vfx.last_clash["kind"], gap * 100.0, off * 100.0])
				if gap <= LivingValley.BLADES_NEAR_M:
					seen[String(vfx.last_clash["kind"])] = true
					worst = maxf(worst, off - gap * 0.5)
				vfx.last_clash = {}
				got += 1
				if got >= 3:
					break
			_a.command(&"block", {"on": false})
			_lv.combat_encounters._fighters.erase(f)
			(f["actor"] as Node).queue_free()
			await _phys(60)
		var said := "%s: at worst %.0f cm beside the middle between the blades (limit %.0f; cm: %s)" % [", ".join(seen.keys()), worst * 100.0, TIGHT_M * 100.0, "; ".join(told)]
		if planted:
			_ok("CP1 planted, beside the blades as it was, is caught:", worst > TIGHT_M, said)
		else:
			_ok("CP1", worst <= TIGHT_M and seen.has("parry") and seen.has("steel"), said)
	LivingValley.planted_beside = false


## Who in the barrow knows of him, and how near he may come.
func _known() -> String:
	var b: DungeonBestiary = _lv.world.dungeon_bestiary
	return str(b.occupants.map(func(r: Dictionary) -> Array: return [r.id, r.awake, r.get("asleep", false), snappedf(float(r.get("told_until", -1.0)), 0.1)])) if b != null else ""


## One swing: [sparks off a wall, the noises of his body, the spark's distance from the wall, from the blade].
func _swing(at: Vector3) -> Array:
	var vfx := _lv.combat_feedback_vfx
	await _phys(70)
	vfx.last_clash = {}
	_noises.clear()
	_a.vitals.stamina = _a.vitals.max_stamina
	_a.command(&"attack_press", {"dir": &"right"})
	var n := 0
	var off_wall := 0.0
	var off_blade := 0.0
	for i in 90:
		if i == 2:
			_a.command(&"attack_release", {})
		_face(at)
		await physics_frame
		if not vfx.last_clash.is_empty():
			n += 1
			var p: Vector3 = vfx.last_clash["at"]
			off_blade = _off(p, _a.weapon_segment())
			var from := _a.global_position + Vector3(0.0, 1.2, 0.0)
			var h := _a.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + (p - from) * 1.3, HitSweeper.WORLD_LAYER))
			off_wall = p.distance_to(h["position"]) if not h.is_empty() else INF
			vfx.last_clash = {}
	return [n, _noises.duplicate(), off_wall, off_blade]


func _walls() -> void:
	_lv.action_toggle_dungeon()
	await _phys(90)
	var space := _a.get_world_3d().direct_space_state
	var from := _a.global_position + Vector3(0.0, 1.2, 0.0)
	var wall := Vector3.INF
	var n := Vector3.ZERO
	for k in 24:
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 24.0)
		var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + d * 14.0, HitSweeper.WORLD_LAYER))
		if not h.is_empty() and absf((h["normal"] as Vector3).y) < 0.2 and (not wall.is_finite() or from.distance_to(h["position"]) < from.distance_to(wall)):
			wall = h["position"]
			n = h["normal"]
	if not wall.is_finite():
		_ok("CP2", false, "no wall within 14 m of where he comes in")
		return
	_a.noise.connect(func(kind: StringName, _p: Vector3) -> void: _noises.append(kind))
	var floor_y := _a.global_position.y + 0.05
	var known := _known()
	_lv.world.teleport_player(_a, Vector3(wall.x, floor_y, wall.z) + n * 3.0)
	var open: Array = await _swing(wall)
	_lv.world.teleport_player(_a, Vector3(wall.x, floor_y, wall.z) + n * 0.9)
	var near: Array = await _swing(wall)
	var again: Array = await _swing(wall)
	_ok("CP2", int(open[0]) == 0 and int(near[0]) == 1 and int(again[0]) == 1 and float(near[2]) <= 0.05 and float(near[3]) <= 0.05,
		"three metres off the wall %d sparks, before it %d and %d; %.1f cm from the stone, %.1f cm from the blade" % [open[0], near[0], again[0], float(near[2]) * 100.0, float(near[3]) * 100.0])
	_ok("CP3", near[1] == open[1] and known == _known() and known.length() > 4, "his body's noises: %s in the open, %s at the wall; what the barrow knows of him is%s the same" % [open[1], near[1], "" if known == _known() else " NOT"])
