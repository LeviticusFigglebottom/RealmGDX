extends SceneTree
## The bow as he plays it, in the living valley and below in the barrow, by the attack button (test_bow_draw has the sums on bare ground).
##   BP1  the yard, a straw man at 10 m: twelve seconds of tapping hurt him far less than twelve of full draws
##   BP2  the barrow, one of its own bodies at 6 m: the same
##   BP3  a full draw strikes the straw man at 30 m where the crosshair lies: the shot is laid for its own fall
##   BP4  the mark at the crosshair tells him: it closes with the string, a ring says full, both go when his arm tires
##   BP5  the marksman of the crag: how often he looses, and that each shot is drawn first
##   BP6  thrown things: he throws as many as he has, each costs breath; quick presses throw them too, and stab no air
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_bow_in_play.gd

var lv: LivingValley
var a: RigActor
var fails := 0
var checks := 0
var trace: Array[String] = []        # of the last spell of shooting


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(tag: String, good: bool, msg: String) -> void:
	checks += 1
	fails += 0 if good else 1
	print("  %s %s: %s" % ["ok  " if good else "FAIL", tag, msg])


func _both(n: int) -> void:
	for i in n:
		await process_frame
		await physics_frame


func _button(down: bool) -> void:
	if down:
		Input.action_press(&"attack")
	else:
		Input.action_release(&"attack")


func _lay_on(at: Vector3) -> void:
	var ray: Dictionary = lv._player_aim_ray()
	var to := (at - (ray["origin"] as Vector3)).normalized()
	var f := (ray["forward"] as Vector3).normalized()
	lv.player_ctrl.cam_yaw += wrapf(atan2(-to.x, -to.z) - atan2(-f.x, -f.z), -PI, PI)
	lv.player_ctrl.cam_pitch += asin(clampf(to.y, -1.0, 1.0)) - asin(clampf(f.y, -1.0, 1.0))


func _stand(at: Vector3, mark: Vector3) -> void:
	_button(false)
	lv.world.teleport_player(a, at)
	a.velocity = Vector3.ZERO
	a.face_yaw = atan2(mark.x - at.x, mark.z - at.z)
	lv.player_ctrl.cam_yaw = a.face_yaw + PI
	await _both(30)
	for i in 6:
		_lay_on(mark)
		await _both(3)
	a.vitals.reset()


## `secs` of shooting at `mark`: let go after two ticks (`tap`) or when the string is full. {shots, sum of what they carried}
func _spell(mark: Vector3, tap: bool, secs := 12.0) -> Dictionary:
	var shots := 0
	var last: Variant = lv.last_projectile_fired.get("projectile", null)
	var down := 0
	trace.clear()
	for i in int(secs * 60.0):
		_lay_on(mark)
		if OS.has_environment("BP_TRACE") and i % 30 == 0:
			print("   ", i, " ", a.fsm.clip, " ", ActionFSM.State.keys()[a.fsm.state], " ", snappedf(a.vitals.stamina, 1.0), " ", lv._active_archetype(), " at ", a.global_position)
		var ready := a.fsm.state == ActionFSM.State.WINDUP and a.fsm.charging
		if down == 0:
			_button(true)
			down = 1
		elif (tap and down >= 2) or (not tap and ready and a.fsm.draw_amount() >= 1.0):
			_button(false)
			down = -2
		else:
			down += 1
		await _both(1)
		var p: Variant = lv.last_projectile_fired.get("projectile", null)
		if p != last:
			last = p
			shots += 1
			trace.append("%.1f s, draw %.2f, breath %.0f" % [i / 60.0, lv.last_projectile_fired.get("draw", -1.0), a.vitals.stamina])
	_button(false)
	await _both(90)
	return {"shots": shots}


func _bow() -> bool:
	for i in range(1, 9):
		lv.action_select_weapon_slot(i)
		await _both(4)
		if lv._active_archetype() == "recurve_bow":
			await _both(40)
			return true
	return false


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var base := OS.get_user_data_dir().path_join("bow_in_play")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = base.path_join("saves")
	lv.prefs_dir = base.path_join("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = base.path_join("quick.rlmsav")
	root.add_child(lv)
	var t0 := Time.get_ticks_msec()
	while not lv._ready_done and Time.get_ticks_msec() - t0 < 240000:
		await process_frame
	await _both(20)
	if lv.hud_orchestrator != null and ValleyOrientation.is_asking(lv):
		ValleyOrientation.of(lv).choose("skip")
	lv._ensure_gear()
	lv.valley_gear.lend_practice_arms("Ser Aldric")
	await _both(6)
	a = lv.player_actor
	_ok("BP0", await _bow(), "a bow in his hand")
	if lv.player_ctrl.view != &"fp":
		lv.toggle_camera_view()
	await _yard()
	await _foe()
	await _thrown()
	await _below()
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	OS.set_environment("REALM_REGION", "")
	print("BOW IN PLAY: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _yard() -> void:
	var enc := lv.combat_encounters
	var post: Vector3 = enc.get_target_status("dummy_timber").pos
	var got := {"n": 0, "dmg": 0.0}
	var on_hit := func(r: Dictionary) -> void:
		if String(r.get("target_id", "")) == "dummy_timber":
			got.n += 1
			got.dmg += float(r.get("damage", 0.0))
	enc.combat_hit.connect(on_hit)
	var mark := post + Vector3(0.0, 1.15, 0.0)
	await _stand(post + Vector3(0.0, 0.2, 10.0), mark)
	var tap := await _spell(mark, true)
	var t: Dictionary = got.duplicate()
	got.n = 0
	got.dmg = 0.0
	await _stand(post + Vector3(0.0, 0.2, 10.0), mark)
	var full := await _spell(mark, false)
	print("  the yard, 10 m, 12 s: tapped %d arrows, %d on him, %.0f damage; drawn %d arrows, %d on him, %.0f damage" % [tap.shots, t.n, t.dmg, full.shots, got.n, got.dmg])
	_ok("BP1", int(full.shots) >= 6 and int(got.n) >= int(full.shots) - 1 and float(t.dmg) < 0.35 * float(got.dmg), "tapping is worth %.0f, drawing %.0f" % [t.dmg, got.dmg])

	# BP3: 30 m, wherever the line is free
	got.n = 0
	var far := Vector3.INF
	for k in 24:
		var p := post + Vector3(0.0, 0.0, 30.0).rotated(Vector3.UP, TAU * k / 24.0)
		p.y = lv.world.ground_y_at(p.x, p.z)
		if lv.world.is_walkable(p) and absf(p.y - post.y) < 4.0 and not HitSweeper.world_blocks(lv.world.get_world_3d().direct_space_state, p + Vector3(0.0, 1.5, 0.0), mark.lerp(p + Vector3(0.0, 1.5, 0.0), 0.03), lv._player_shot_exclude()):
			far = p
			break
	_ok("BP3", far.is_finite(), "a free line of 30 m to the straw man")
	if far.is_finite():
		await _stand(far + Vector3(0.0, 0.2, 0.0), mark)
		var s := await _spell(mark, false)
		_ok("BP3", int(s.shots) >= 4 and int(got.n) >= int(s.shots) - 1, "30 m, full draws, the crosshair on his chest: %d of %d on him %s" % [got.n, s.shots, trace])
	enc.combat_hit.disconnect(on_hit)

	# BP4
	await _stand(post + Vector3(0.0, 0.2, 10.0), mark)
	var cross: Control = lv.hud._crosshair
	var seen: Array = []
	_button(true)
	for i in 60 * 12:
		await _both(1)
		if a.fsm.state == ActionFSM.State.WINDUP:
			seen.append([a.fsm.draw_amount(), cross._spread, cross.full])
	_button(false)
	await _both(60)
	var early: Array = seen.filter(func(r: Array) -> bool: return float(r[0]) > 0.05 and float(r[0]) < 0.25)
	var ringed: Array = seen.filter(func(r: Array) -> bool: return bool(r[2]))
	var wrong := ringed.filter(func(r: Array) -> bool: return float(r[0]) < 1.0).size()
	var end: Array = seen[-1] if not seen.is_empty() else [0.0, 0.0, true]
	_ok("BP4", not early.is_empty() and float(early[0][1]) > 0.6 and ringed.size() > 30 and wrong == 0 and float(ringed[0][1]) < 0.05,
		"the mark is %.2f open at the start, %.2f with the ring at full draw, the ring stands %.1f s" % [early[0][1] if not early.is_empty() else -1.0, ringed[0][1] if not ringed.is_empty() else -1.0, ringed.size() / 60.0])
	_ok("BP4", not bool(end[2]) and float(end[1]) > 0.3, "after twelve seconds the ring is gone and the mark %.2f open" % end[1])


func _foe() -> void:
	var enc := lv.combat_encounters
	var f: Dictionary = enc._targets_by_id.get("bandit_marksman", {})
	_ok("BP5", not f.is_empty(), "the crag has its marksman")
	if f.is_empty():
		return
	for id: String in enc._targets_by_id:              # he alone
		var o: Dictionary = enc._targets_by_id[id]
		if id != "bandit_marksman" and String(o.get("faction", "")) == "crag_bandits":
			o["alive"] = false
	var loosed: Array[float] = []
	var struck := [0]
	enc.enemy_attack_resolved.connect(func(e: Dictionary) -> void:
		if String(e.get("attacker_id", "")) == "bandit_marksman" and String(e.get("result", "")) in ["hit", "stagger", "blocked"]:
			struck[0] += 1)
	var known := {}
	var drawn: Array[float] = []
	var winding := 0.0
	var at: Vector3 = f.pos
	await _stand(at + Vector3(0.0, 0.3, 12.0), at + Vector3(0.0, 1.2, 0.0))
	f["aggro"] = true
	for i in 60 * 45:
		a.vitals.reset()
		await _both(1)
		if String(f.get("state", "")) == "windup":
			winding += 1.0 / 60.0
		for r: Dictionary in enc._enemy_arrows:
			var n: Object = r.node
			if is_instance_valid(n) and String(r.attacker_id) == "bandit_marksman" and not known.has(n.get_instance_id()):
				known[n.get_instance_id()] = true
				loosed.append(i / 60.0)
				drawn.append(winding)
				winding = 0.0
	var least := INF
	for i in range(1, loosed.size()):
		least = minf(least, loosed[i] - loosed[i - 1])
	_ok("BP5", loosed.size() >= 4 and least >= 1.8 and float(drawn.min()) >= 0.8, "in 45 s he looses %d arrows, never sooner than %.1f s after the last, each drawn for %.1f s or more; %d met the hero" % [loosed.size(), least, drawn.min() if not drawn.is_empty() else 0.0, struck[0]])


func _thrown() -> void:
	var enc := lv.combat_encounters
	var post: Vector3 = enc.get_target_status("dummy_timber").pos
	var g := lv.valley_gear.gear
	var first: ItemModel = null
	for i in 3:
		var it := GearMaker.make(g.ledger.data, "wpn.thrown.javelin", GearMaker.context(lv.session, 0, "middling", 700 + i))
		g.take_new(it, false)
		if first == null:
			first = it
	g.equip(first.item_id)
	await _both(30)
	_ok("BP6", Throwing.model(a.weapon) == "javelin", "a javelin in his hand")
	var mark := post + Vector3(0.0, 1.15, 0.0)
	await _stand(post + Vector3(0.0, 0.2, 8.0), mark)
	lv.last_projectile_fired = {}
	# as fast as the button goes, then one every two seconds
	for calm: bool in [false, true]:
		if calm:
			await _both(120)
			a.vitals.reset()
			for i in 3:
				var more := GearMaker.make(g.ledger.data, "wpn.thrown.javelin", GearMaker.context(lv.session, 0, "middling", 710 + i))
				g.take_new(more, false)
				if i == 0:
					g.equip(more.item_id)
			await _both(30)
		var times: Array[String] = []
		var last: Variant = lv.last_projectile_fired.get("projectile", null)
		var least := 100.0
		for i in 60 * 9:
			_button(i % 120 < 3 if calm else i % 4 < 2)
			await _both(1)
			least = minf(least, a.vitals.stamina)
			if OS.has_environment("BP_TRACE") and i % 6 == 0:
				print("   ", i, " ", a.fsm.clip, " ", ActionFSM.State.keys()[a.fsm.state], " ", snappedf(a.vitals.stamina, 1.0), " ", Throwing.model(lv._equipped_world_weapon), " ", lv._equipped_world_weapon != null and lv._equipped_world_weapon.visible)
			var p: Variant = lv.last_projectile_fired.get("projectile", null)
			if p != last and String(lv.last_projectile_fired.get("variant", "")) == "javelin":
				last = p
				times.append("%.1f s (breath %.0f)" % [i / 60.0, a.vitals.stamina])
		_button(false)
		if calm:
			_ok("BP6", times.size() == 3 and least < 99.0, "one every two seconds: thrown at %s, breath down to %.0f" % [times, least])
		else:
			_ok("BP6", times.size() == 3, "as fast as the button goes, nine seconds: thrown at %s, breath down to %.0f" % [times, least])


func _below() -> void:
	lv.action_toggle_dungeon()
	await _both(30)
	_ok("BP2", await _bow(), "below, the bow in his hand")
	var b := lv._dungeon_foes()
	b.hold_still = true
	# a body with 6 m of clear way before it
	var foe: Dictionary = {}
	var from := Vector3.INF
	for rec: Dictionary in b.occupants:
		if not bool(rec.alive) or bool(rec.get("lurk", false)):
			continue
		for k in 16:
			var c := b._stand_at(b.world_to_cell(b.cell_to_world(rec.cell) + Vector3(0.0, 0.0, 6.0).rotated(Vector3.UP, TAU * k / 16.0)))
			if c.x < 0 or absf(b.cell_to_world(Vector3(c)).y - b.cell_to_world(rec.cell).y) > 0.5 or b.parted(Vector3(rec.cell), Vector3(c)):
				continue
			var up := Vector3(0.0, b._height_of(rec) * 0.6, 0.0)
			if HitSweeper.world_blocks(lv.world.get_world_3d().direct_space_state, b.cell_to_world(Vector3(c)) + Vector3(0.0, 1.4, 0.0), b.cell_to_world(rec.cell) + up, lv._player_shot_exclude()):
				continue
			foe = rec
			from = b.cell_to_world(Vector3(c))
			break
		if not foe.is_empty():
			break
	_ok("BP2", not foe.is_empty(), "a body of the barrow with 6 m of clear way before it")
	if foe.is_empty():
		return
	var ai: MonsterAI = foe.ai
	var mark := b.cell_to_world(foe.cell) + Vector3(0.0, b._height_of(foe) * 0.6, 0.0)
	var lost: Array[float] = []
	var took := [0.0]
	b.combat_hit.connect(func(h: Dictionary) -> void:
		if String(h.get("target_id", "")) == String(foe.id):
			took[0] += float(h.get("damage", 0.0)))
	var shots: Array[int] = []
	for tap: bool in [true, false]:
		ai.max_hp = 9000.0
		ai.hp = 9000.0
		await _stand(from + Vector3(0.0, 0.05, 0.0), mark)
		took[0] = 0.0
		var r := await _spell(mark, tap)
		lost.append(took[0])
		shots.append(int(r.shots))
	print("  the barrow, %s, 6 m, 12 s: tapped %d arrows, %.0f damage; drawn %d arrows, %.0f damage" % [foe.display_name, shots[0], lost[0], shots[1], lost[1]])
	_ok("BP2", shots[1] >= 6 and lost[1] > 100.0 and lost[0] < 0.35 * lost[1], "below, tapping is worth %.0f, drawing %.0f" % [lost[0], lost[1]])
