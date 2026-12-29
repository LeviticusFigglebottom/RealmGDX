extends SceneTree
## Nobody hostile in the valley shrugs a hit off (P6B-08, 22 December: a bolt left a wolf whole). For each living foe the
## encounters hold, where he stands in the game: the spell by its key and the quick cut, the crosshair kept on him, from
## the first open side.
##   EF1  the bolt takes health from each of them      EF2  the cut too
##   EF4  the barrow's foes too (they have no collider: the crosshair must know them), near by, before a wall where there
##        is one, with the aim assist off; EF5 and by the cut
##   EF3  planted: one whose health is given back is told apart
## His Will is full before each spell (two bolts empty it), the wood's wolves do not turn away from him as they do by day in a calm
## world, and who lurks under the ceiling is out of a blade's reach: it is named with those without an open side, and shot at like all.
## A foe without an open side is named, not counted as good. EF_TRACE=1: what every shot met.
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_every_foe_hurts.gd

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
	var d := OS.get_user_data_dir().path_join("every_foe_" + n)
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


func _row(lv: LivingValley, id: String) -> Dictionary:
	return lv.combat_encounters._targets_by_id[id]


func _heart(t: Dictionary) -> Vector3:
	return (t["pos"] as Vector3) + Vector3(0.0, float(t.get("height", 1.3)) * 0.5, 0.0)


## The place `d` metres from him with nothing between his heart and an eye there.
func _open_side(lv: LivingValley, t: Dictionary, d: float) -> Vector3:
	var dsp := lv.world.get_world_3d().direct_space_state
	for k in 16:
		var a := float(k) * TAU / 16.0
		var p := (t["pos"] as Vector3) + Vector3(sin(a), 0.0, cos(a)) * d
		p.y = float(lv.world.landscape.ground_y_at(p.x, p.z)) + 0.1
		if absf(p.y - (t["pos"] as Vector3).y) < 1.6 and not HitSweeper.world_blocks(dsp, p + Vector3(0, 1.5, 0), _heart(t), lv._player_shot_exclude()) \
				and not HitSweeper.world_blocks(dsp, p + Vector3(0, 1.1, 0), _heart(t), lv._player_shot_exclude()):
			return p
	return Vector3.INF


func _take_up(lv: LivingValley, staff: bool) -> void:
	for i in range(1, 9):
		lv.action_select_weapon_slot(i)
		await _both(3)
		if (lv._active_archetype() == "spell_staff") == staff and lv._active_archetype() != "recurve_bow":
			return


## Nothing but the blow is asked here: his Will is whole, and the wolves stand their ground.
func _ready_him(lv: LivingValley) -> void:
	var w: Dictionary = lv._valley_spells().will_of(lv.player_actor.actor_id)
	w["cur"] = w["max"]
	var pl := ValleyLife.of(lv).provider("places") as ValleyPlaces
	if pl != null:                         # the pack's rest by day called off, as test_wolves_wary WW5 does
		pl._rests = ["%d:%d:%d" % [lv.session.get_instance_id(), ValleyPlaces.today(lv), int(ValleyPlaces.hour(lv) * 2.0)], false]


## One blow at `id`; the health it took, or -1 without an open side.
func _strike(lv: LivingValley, id: String, spell: bool, give_back := false) -> float:
	var t := _row(lv, id)
	var hp0 := float(t["hp"])
	var before := hp0
	var tries := 0
	while tries < 4 and float(t["hp"]) >= before and bool(t.get("alive", false)):
		tries += 1
		var place := _open_side(lv, t, 5.0 if spell else 1.3)
		if place == Vector3.INF:
			return -1.0
		lv.world.teleport_player(lv.player_actor, place)
		lv.player_actor.velocity = Vector3.ZERO
		lv.player_actor.vitals.reset()
		_ready_him(lv)
		await _both(3)
		lv.last_projectile_fired = {}
		for _i in 3:
			_lay_on(lv, _heart(t))
			await _both(1)
		if spell:
			root.push_input(_key(&"cast_bolt"))
		else:
			lv.player_actor.command(&"attack_press", {"dir": &"auto"})
			await _both(2)
			lv.player_actor.command(&"attack_release", {})
		var met := {}
		var rests := {}                      # what the crosshair rested on before anything left
		var touch := false
		for _i in 75:
			lv.player_actor.vitals.reset()
			_ready_him(lv)
			if lv.last_projectile_fired.is_empty():
				_lay_on(lv, _heart(t))
				if OS.get_environment("EF_TRACE") != "" and spell:
					var ray := lv._player_aim_ray()
					rests = AimSolver.aim_point(lv.world.get_world_3d().direct_space_state, ray["origin"], (ray["forward"] as Vector3).normalized(), lv._player_shot_exclude(), lv.player_actor.global_position + Vector3(0, 1.2, 0))
					touch = touch or lv.spell_touch_wanted()
			else:
				var bolt: Variant = lv.last_projectile_fired.get("projectile")
				if is_instance_valid(bolt) and not (bolt as RangedArrowProjectile).last_hit_info.is_empty():
					met = (bolt as RangedArrowProjectile).last_hit_info
			await _both(1)
			if give_back:
				t["hp"] = hp0
		if OS.get_environment("EF_TRACE") != "":
			if spell:
				print("      a bolt left %s, touch wanted %s, crosshair on %s at %s" % [not lv.last_projectile_fired.is_empty(), touch, rests.get("collider"), rests.get("point")])
			print("    %s %s try %d: hp %.1f -> %.1f, state %s, he %s, me %s, met %s" % [id, "bolt" if spell else "cut", tries, before, float(t["hp"]), t.get("state"), t["pos"],
				lv.player_actor.global_position, met])
	return hp0 - float(t["hp"])


## Where he stands `d` metres from a foe of the barrow with a clear way to it, the side with the wall nearest behind it:
## {at, wall (m behind it)}, or {}.
func _barrow_side(lv: LivingValley, b: DungeonBestiary, rec: Dictionary, d: float) -> Dictionary:
	var dsp := lv.world.get_world_3d().direct_space_state
	var him := b.cell_to_world(Vector3(rec.cell))
	var best := {}
	for k in 24:
		var way := Vector3(sin(k * TAU / 24.0), 0.0, cos(k * TAU / 24.0))
		var c := b._stand_at(b.world_to_cell(him + way * d))
		if c.x < 0:
			continue
		var at := b.cell_to_world(Vector3(c))
		if absf(at.y - him.y) > 0.3 or b.wall_between(Vector3(rec.cell), Vector3(c)) \
				or HitSweeper.world_blocks(dsp, at + Vector3(0, 1.1, 0), him + Vector3(0, 0.7, 0), lv._player_shot_exclude()):
			continue
		var q := PhysicsRayQueryParameters3D.create(him + Vector3(0, 0.7, 0), him + Vector3(0, 0.7, 0) - way * 6.0, 1, lv._player_shot_exclude())
		var hit := dsp.intersect_ray(q)
		var wall := him.distance_to((hit["position"] as Vector3) - Vector3(0, 0.7, 0)) if not hit.is_empty() else 6.0
		if best.is_empty() or wall < float(best.wall):
			best = {"at": at, "wall": wall}
	return best


func _barrow(lv: LivingValley) -> void:
	lv.action_toggle_dungeon()
	await _both(30)
	var b := lv._dungeon_foes()
	_ok(b != null and b.alive_count() >= 5, "EF4 down in the barrow, %d foes" % (b.alive_count() if b != null else 0))
	if b == null:
		return
	lv.player_ctrl.aim_assist = 0.0
	b.hold_still = OS.get_environment("EF_LOOSE") == ""      # (each by himself: with all eight about him he is struck out of his cast)
	for spell: bool in [true, false]:
		await _take_up(lv, spell)
		var took := {}
		var whole: Array[String] = []
		var shut := []
		var walled := 0
		for rec: Dictionary in b.occupants:
			if not bool(rec.alive):
				continue
			if not spell and bool(rec.get("lurk", false)):
				shut.append(rec.id)
				continue
			var ai: MonsterAI = rec.ai
			ai.hp = ai.max_hp
			var hp0 := ai.hp
			var seen := {}
			for tries in 5:
				if ai.hp < hp0 or not bool(rec.alive):
					break
				seen = _barrow_side(lv, b, rec, 1.7 if spell else 1.1)
				if seen.is_empty():
					break
				lv.world.teleport_player(lv.player_actor, seen.at)
				lv.player_actor.velocity = Vector3.ZERO
				lv.player_actor.vitals.reset()
				_ready_him(lv)
				lv.last_projectile_fired = {}
				var body := func() -> Vector3: return b._body_pos(rec) + Vector3(0.0, b._height_of(rec) * 0.45, 0.0)
				for _i in 5:
					_lay_on(lv, body.call())
					await _both(1)
				if spell:
					root.push_input(_key(&"cast_bolt"))
				else:
					lv.player_actor.command(&"attack_press", {"dir": &"auto"})
					await _both(2)
					lv.player_actor.command(&"attack_release", {})
				var said := {}
				var met := {}
				var states := []                 # what became of his cast
				for _i in 70:
					var st: String = ActionFSM.State.keys()[lv.player_actor.fsm.state]
					if states.is_empty() or states[-1] != st:
						states.append(st)
					lv.player_actor.vitals.reset()
					if lv.last_projectile_fired.is_empty():
						_lay_on(lv, body.call())
						said = lv._solve_shot(34.0, 0.0, 0.4)
					else:
						var bolt: Variant = lv.last_projectile_fired.get("projectile")
						if is_instance_valid(bolt) and not (bolt as RangedArrowProjectile).last_hit_info.is_empty():
							met = (bolt as RangedArrowProjectile).last_hit_info
					await _both(1)
				if OS.get_environment("EF_TRACE") != "":
					if spell:
						print("      hero ", states)
						print("      left %s, on_body %s, muzzle %s, aim %s, met %s" % [not lv.last_projectile_fired.is_empty(), said.get("on_body"), said.get("muzzle"), said.get("aim_point"), met.get("position", "nothing")])
					print("    %s %s try %d: hp %.1f -> %.1f, he %s lurk %s, me %s, wall %.1f m behind" % [rec.id, "bolt" if spell else "cut", tries + 1, hp0, ai.hp, b._body_pos(rec), rec.get("lurk", false), lv.player_actor.global_position, seen.wall])
			if seen.is_empty() and ai.hp >= hp0:
				shut.append(rec.id)
				continue
			walled += int(not seen.is_empty() and float(seen.wall) < 1.6)
			took[String(rec.id)] = snappedf(hp0 - ai.hp, 0.1)
			if ai.hp >= hp0:
				whole.append(String(rec.id))
		print("  no open side: ", shut)
		_ok(whole.is_empty() and took.size() >= 4 and (walled >= 1 or not spell), "%s takes health from the barrow's foes: %s, %d of them before a wall%s" % ["EF4 the bolt" if spell else "EF5 the cut",
			took, walled, "" if whole.is_empty() else " UNHURT " + str(whole)])


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var lv := (load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = int(OS.get_environment("EF_SEED")) if OS.get_environment("EF_SEED") != "" else 42
	lv.autosave_root = _tmp("saves")
	lv.prefs_dir = _tmp("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = _tmp("quick").path_join("quick.rlmsav")
	root.add_child(lv)
	await _both(20)
	lv._ensure_gear()
	lv.valley_gear.lend_practice_arms("Ser Aldric")
	await _both(4)
	_ready_him(lv)
	await _both(60)
	var foes: Array[String] = []
	for t: Dictionary in lv.combat_encounters._all_targets():
		if String(t.get("kind", "")) in (["dummy", "duelist", "stag"] if OS.get_environment("EF_STAGS") == "" else ["dummy", "duelist", "bandit", "wolf"]) or bool(t.get("friendly", false)) or not bool(t.get("alive", false)):
			continue
		foes.append(String(t["id"]))
	print("foes: ", foes)
	var shut: Array[String] = []
	for spell: bool in [true, false]:
		await _take_up(lv, spell)
		var took := {}
		var whole: Array[String] = []
		for id: String in foes:
			var t := _row(lv, id)
			if not bool(t.get("alive", false)) or not bool(t.get("present", true)):
				continue
			t["hp"] = float(t.get("max_hp", t["hp"]))
			var n := await _strike(lv, id, spell)
			if n < 0.0:
				shut.append(id)
				continue
			took[id] = snappedf(n, 0.1)
			if n <= 0.0:
				whole.append(id)
		_ok(whole.is_empty() and took.size() >= 6, "%s takes health from every foe: %s%s" % ["EF1 the bolt" if spell else "EF2 the cut", took, "" if whole.is_empty() else " UNHURT " + str(whole)])
	print("  no open side: ", shut)
	for id: String in foes:
		if bool(_row(lv, id).get("alive", false)) and not shut.has(id):
			await _take_up(lv, true)
			_ok(await _strike(lv, id, true, true) <= 0.0, "EF3 planted: %s, given his health back, is told apart" % id)
			break
	await _barrow(lv)
	root.remove_child(lv)
	lv.free()
	await process_frame
	OS.set_environment("REALM_REGION", "")
	for d in _tmp_dirs:
		OS.move_to_trash(d)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)
