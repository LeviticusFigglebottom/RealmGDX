extends SceneTree
## Nobody wakes in a wall: a save older than its country's kept lay (RegionLay) has the country laid anew, and where he
## stood there may be a house now. The whole valley with the country on: the hero in the middle of a town house and his
## horse in the middle of another, saved, and that save opened again.
##   WC1  the save without the record (as an older build writes it): both stand clear, in no house and no wall, on a
##        street, on the ground, and the hero's body touches nothing solid but the ground
##   WC2  planted: the very same places with the guard off are inside those houses, so WC1 can fail
##   WC3  the save with its record: the country is the same, nobody is moved (he may have been in that house for a reason)
## godot --headless --path game --script res://tests/saves/test_save_wakes_clear.gd      (three to six minutes)

var _p := 0
var _f := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _valley(base: String, save := "") -> LivingValley:
	var lv := (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	if save != "":
		lv.apply_session_config({"save_path": save, "enable_autosave": false})
	else:
		lv.valley_seed = 42
	root.add_child(lv)
	await _frames(10)
	return lv


func _drop(lv: LivingValley) -> void:
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _frames(5)


func _settled(lv: LivingValley) -> void:
	var t0 := Time.get_ticks_msec()
	while lv.world.is_held(lv.player_actor) and Time.get_ticks_msec() - t0 < 200000:
		await physics_frame
	await _frames(40)


## The house whose walls hold `p` ("" none).
func _house_at(w: ValleyWorld, p: Vector3) -> String:
	for rec: Dictionary in w.region.design.settlement_recs:
		for b: Dictionary in rec["buildings"]:
			var h: Vector2 = b["half"]
			if Rect2((b["pos"] as Vector2) - h, h * 2.0).has_point(Vector2(p.x, p.z)):
				return String(b["id"])
	return ""


func _street_off(w: ValleyWorld, p: Vector3) -> float:
	var d := INF
	for rec: Dictionary in w.region.design.settlement_recs:
		for st: Dictionary in rec["streets"]:
			d = minf(d, SettlementPlanner.poly_dist(Vector2(p.x, p.z), st["points"]))
	for r: Dictionary in w.region.design.plan["roads"]:
		d = minf(d, SettlementPlanner.poly_dist(Vector2(p.x, p.z), r["points"]))
	return d


func _touches(lv: LivingValley) -> Array:
	var c := CapsuleShape3D.new()
	c.radius = 0.3
	c.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = c
	q.transform = Transform3D(Basis(), lv.player_actor.global_position + Vector3(0.0, 0.35 + 0.75, 0.0))
	q.collision_mask = 1
	q.exclude = [lv.player_actor.get_rid()]
	return lv.get_world_3d().direct_space_state.intersect_shape(q).map(func(r: Dictionary) -> String: return String((r["collider"] as Node).name))


func _go() -> void:
	OS.set_environment("REALM_REGION", "1")
	var base := OS.get_user_data_dir().path_join("test_save_wakes_clear")
	DirAccess.make_dir_recursive_absolute(base)
	var lv := await _valley(base)
	await _settled(lv)
	var w := lv.world
	var big: Dictionary = {}
	for rec: Dictionary in w.region.design.settlement_recs:
		if (rec["buildings"] as Array).size() > (big.get("buildings", []) as Array).size():
			big = rec
	var homes: Array = (big["buildings"] as Array).filter(func(b: Dictionary) -> bool: return minf((b["half"] as Vector2).x, (b["half"] as Vector2).y) > 3.0)
	var a: Dictionary = homes[homes.size() / 3]
	var b: Dictionary = homes[homes.size() / 3 + 1]
	var at := Vector3((a["pos"] as Vector2).x, float(a["y"]) + 0.4, (a["pos"] as Vector2).y)
	var horse_at := Vector3((b["pos"] as Vector2).x, float(b["y"]), (b["pos"] as Vector2).y)
	print("    hero in %s at %s, horse in %s at %s" % [a["id"], at, b["id"], horse_at])
	lv.player_actor.global_position = at
	var vm := ValleyMounts.of(lv)
	var hid := String(MountData.horse_ids()[0])
	vm.owned[lv.local_slot] = {hid: "bought"}
	var hb := vm.body(lv.local_slot, hid)
	hb.owner_slot = lv.local_slot
	hb.mode = &"idle"
	hb.place(horse_at, 0.0)
	var lay := RegionLay.register(lv.session)
	var kept: Dictionary = lay.records
	var with := base.path_join("with.rlmsav")
	var without := base.path_join("without.rlmsav")
	var r1: Dictionary = lv.session.save_valley(with)
	lay.records = {}                                # as a build before RegionLay writes it
	var r2: Dictionary = lv.session.save_valley(without)
	lay.records = kept
	_ok("WC0", bool(r1.get("ok", false)) and bool(r2.get("ok", false)), "both saves are written")
	await _drop(lv)

	lv = await _valley(base, without)
	await _settled(lv)
	w = lv.world
	var p := lv.player_actor.global_position
	vm = ValleyMounts.of(lv)
	var hp: Vector3 = vm.body(lv.local_slot, hid).global_position
	var touched := _touches(lv)
	_ok("WC1", w.laid_anew() and _house_at(w, p) == "" and _street_off(w, p) < 4.0 and absf(p.y - w.ground_y_at(p.x, p.z)) < 0.6 and touched.is_empty(),
		"laid anew: the hero wakes %.1f m from where he stood, %.1f m from a street's middle, %.2f m over the ground, touching %s" % [p.distance_to(at), _street_off(w, p), p.y - w.ground_y_at(p.x, p.z), touched])
	_ok("WC1", _house_at(w, hp) == "" and _street_off(w, hp) < 4.0 and hp.distance_to(horse_at) > 1.0, "and the horse %.1f m from where she stood, %.1f m from a street's middle" % [hp.distance_to(horse_at), _street_off(w, hp)])
	_ok("WC2", _house_at(w, at) != "" and _house_at(w, horse_at) != "", "planted: left where they were they would stand in %s and %s" % [_house_at(w, at), _house_at(w, horse_at)])
	await _drop(lv)

	lv = await _valley(base, with)
	await _settled(lv)
	p = lv.player_actor.global_position
	hp = ValleyMounts.of(lv).body(lv.local_slot, hid).global_position
	_ok("WC3", not lv.world.laid_anew() and Vector2(p.x - at.x, p.z - at.z).length() < 1.0 and Vector2(hp.x - horse_at.x, hp.z - horse_at.z).length() < 0.2,
		"with its record nobody is moved: hero %.2f m, horse %.2f m" % [Vector2(p.x - at.x, p.z - at.z).length(), Vector2(hp.x - horse_at.x, hp.z - horse_at.z).length()])
	await _drop(lv)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(1 if _f > 0 else 0)
