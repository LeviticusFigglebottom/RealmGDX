extends SceneTree
## Each thrown weapon is its own (weapons.json `dmg` and `throw`): a knife, a javelin, an axe and a stone all did the same.
##   TE1  no two of the four do the same: damage, speed, wind, poise; what cuts cuts, what crushes crushes
##   TE2  planted: with those numbers out of the data, as before, TE1 sees it
##   TE3  thrown hard the four do on the average what one did before (25.2 before its make), within a tenth
##   TE4  in the valley: thrown by the attack's own command each does its own damage to the straw man, and the quick one leaves first
##   TE5  in a dungeon: a stone breaks more of a skeleton than its weight says, a knife less, and the heavy one shakes him
##   godot --headless --fixed-fps 60 --path game --script res://combat/tests/test_thrown_each.gd

const U := preload("res://people/tests/t_util.gd")
const Rig := preload("res://world/dungeons/tests/ws8b_barrow_rig.gd")
const FOUR := ["throwing_knife", "javelin", "throwing_axe", "sling_stone"]
const KIND := {"throwing_knife": "pierce", "javelin": "pierce", "throwing_axe": "cut", "sling_stone": "crush"}
var u = null
var lv: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


## What two of them have in common that should be their own ("" when nothing is).
func _alike() -> String:
	for i in FOUR.size():
		for j in range(i + 1, FOUR.size()):
			for hard: bool in [false, true]:
				var a := Throwing.force(FOUR[i], hard)
				var b := Throwing.force(FOUR[j], hard)
				for k: String in ["damage", "speed_mps", "poise", "armor_pierce"]:
					if is_equal_approx(float(a[k]), float(b[k])):
						return "%s and %s: %s %.1f, %s" % [FOUR[i], FOUR[j], k, a[k], "hard" if hard else "flicked"]
			if is_equal_approx(Throwing.wind(FOUR[i]), Throwing.wind(FOUR[j])):
				return "%s and %s: wind" % [FOUR[i], FOUR[j]]
	return ""


func _run() -> void:
	u = U.new("thrown_each")
	var said := []
	for n: String in FOUR:
		var f := Throwing.force(n, true)
		said.append("%s %.1f %s %.0f m/s poise %.0f wind %.2f" % [n, f.damage, f.damage_type, f.speed_mps, f.poise, Throwing.wind(n)])
	u.check(_alike() == "", "TE1 no two of the four do the same", _alike() + " | " + ", ".join(said))
	u.check(FOUR.all(func(n: String) -> bool: return String(Throwing.force(n, true).damage_type) == KIND[n]), "TE1 a stone crushes, an axe cuts, a knife and a javelin pierce")
	var sum := 0.0
	for n: String in FOUR:
		sum += float(Throwing.force(n, true).damage)
	u.check(absf(sum / 4.0 / 25.2 - 1.0) < 0.1, "TE3 on the average they do what one did", "%.1f against 25.2" % (sum / 4.0))
	var kept := {}
	for n: String in FOUR:
		var id := Throwing.weapon_id(n)
		var r: Dictionary = WeaponLoadoutController._weapons_by_id[id]
		kept[id] = r
		var bare := r.duplicate(true)
		bare.erase("throw")
		bare["dmg"] = {"pierce": 18.0}
		WeaponLoadoutController._weapons_by_id[id] = bare
	u.check(_alike() != "", "TE2 planted, the numbers of before: seen", _alike())
	for id: String in kept:
		WeaponLoadoutController._weapons_by_id[id] = kept[id]

	await _dungeon()
	await _valley()
	quit(u.finish())


func _dungeon() -> void:
	var main := Rig.build()
	var holder := Node3D.new()
	root.add_child(holder)
	var best := Rig.bestiary(holder, main)
	var hero := Rig.hero(holder, 1, 2201)
	var skel := Rig.first(best, "skeleton")
	Rig.freeze_others(best, [])
	hero.global_position = best.cell_to_world(Vector3(Rig.stand_at_range(main.reach, Vector3i(skel.cell), 3.0, 6.0, 4.0)))
	best.tick_combat(0.05, Rig.rows(hero))
	var got := {}
	for n: String in FOUR:
		for r: Dictionary in best.occupants:
			r.poise = r.max_poise
			r.reel_t = 0.0
			r.reel_kind = ""
			(r.ai as MonsterAI).hp = (r.ai as MonsterAI).max_hp
		var from := hero.global_position + Vector3(0.0, 1.45, 0.0)
		var f := Throwing.force(n, true)
		var sol := RangedArrowProjectile.solve_launch(from, best.cell_to_world(skel.cell) + Vector3(0.0, 0.6, 0.0), float(f.speed_mps))
		var p := Throwing.missile(n, "iron", true, from, sol.velocity, 1.0, hero.actor_id)
		p.headshot_mult = 1.0
		p.collision_mask = 1
		p.set_physics_process(false)
		holder.add_child(p)
		for _i in 240:
			if p.step_ballistic(1.0 / 60.0, holder.get_world_3d().direct_space_state):
				break
		var res: Dictionary = p.last_hit_info.get("target_result", {})
		var rec := best.find(String(res.get("target_id", "")))
		got[n] = {"type": String(res.get("damage_type", "")), "share": float(res.get("damage", 0.0)) / float(f.damage),
			"poise": float(rec.get("max_poise", 0.0)) - float(rec.get("poise", 0.0)), "reels": bool(res.get("staggered", false))}
		p.queue_free()
	u.check(FOUR.all(func(n: String) -> bool: return got[n].type == KIND[n]), "TE5 the dead in the barrow are struck each in its own way", got)
	u.check(float(got["sling_stone"].share) > 1.0 and float(got["throwing_knife"].share) < 1.0, "TE5 a stone breaks bones, a knife goes between them")
	u.check(bool(got["throwing_axe"].reels) or float(got["throwing_axe"].poise) > float(got["throwing_knife"].poise), "TE5 the axe shakes him more than the knife")
	holder.queue_free()
	await _settle(3)


func _valley() -> void:
	var base := OS.get_user_data_dir().path_join("thrown_each")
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
	var hits: Array = []
	lv.combat_encounters.combat_hit.connect(func(h: Dictionary) -> void: hits.append(h))
	var did := {}
	for n: String in FOUR:
		var it := GearMaker.make(g.ledger.data, Throwing.weapon_id(n), GearMaker.context(lv.session, 0, "middling", 700))
		g.take_new(it, false)
		g.equip(it.item_id)
		await _settle(4)
		var at: Vector3 = lv.combat_encounters.get_target_status("dummy_timber")["pos"]
		lv.world.teleport_player(a, at + Vector3(0.0, 0.2, 5.0))
		await _settle(2)
		lv.player_ctrl.set_view(&"fp")
		lv.player_ctrl.cam_yaw = 0.0
		await _settle(8)
		var to := at + Vector3(0.0, 1.0, 0.0) - lv.player_ctrl.cam.global_position
		lv.player_ctrl.cam_pitch = atan2(to.y, Vector2(to.x, to.z).length())
		lv.player_ctrl.cam_yaw = atan2(-to.x, -to.z)
		await _settle(3)
		hits.clear()
		lv.last_projectile_fired = {}
		a.command(&"attack_press", {"dir": &"auto"})
		await physics_frame
		a.command(&"attack_release")
		var frames := 0
		while lv.last_projectile_fired.is_empty() and frames < 120:
			await physics_frame
			frames += 1
		for i in 90:
			await physics_frame
		did[n] = {"frames": frames, "raw": float(hits[0].get("raw_damage", 0.0)) if not hits.is_empty() else 0.0,
			"type": String(hits[0].get("damage_type", "")) if not hits.is_empty() else "", "speed": float(lv.last_projectile_fired.get("speed_mps", 0.0))}
	print("  as thrown: ", did)
	u.check(FOUR.all(func(n: String) -> bool: return float(did[n].raw) > 0.0 and String(did[n].type) == KIND[n]), "TE4 each strikes the straw man in its own way")
	var raws := {}
	var speeds := {}
	for n: String in FOUR:
		raws[snappedf(did[n].raw, 0.1)] = n
		speeds[snappedf(did[n].speed, 0.1)] = n
	u.check(raws.size() == 4 and speeds.size() == 4, "TE4 no two for the same damage or at the same speed", [raws, speeds])
	u.check(int(did["throwing_knife"].frames) < int(did["javelin"].frames) and int(did["javelin"].frames) < int(did["throwing_axe"].frames), "TE4 the knife leaves first, the axe last")
	lv.prepare_for_teardown()
	lv.queue_free()
	await _settle(8)
