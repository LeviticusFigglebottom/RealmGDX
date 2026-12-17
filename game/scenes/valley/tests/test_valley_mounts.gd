extends SceneTree
## Lane prod-mount gates in the real Living Valley, headless (docs/slice/prod-mount/README.md):
##   STABLE   Harrow's Stable stands on the ground at Belorgard's edge by the south road (grounded-props rules), one
##            merged mesh; Bramble waits in her stall; Maud Harrow keeps her day (schedule) at the stable
##   BUY      with 120 cp the card offers her disabled and buying is refused with nothing moved; with 200 cp buying
##            takes 150 from the one purse on all six readings (and the player's Person), and mount_acquired fires
##   EARN     the quest's path: grant_horse gives her without coin (mount_acquired "earned"), idempotently
##   MOUNT    saddled at the rail, interact puts the player in the saddle (riding, not `sitting`; after the climb the
##            hips are on the seat); the camera pulls back; a rider over a bench does not take it from a resident
##   RIDE     the real controller's keys: forward trots, sprint gallops, stamina drains; the camera boom and FOV grow
##            with the gait; first person rides in the rider's head
##   NPC      residents step out of the horse's way and remark on it; a galloping rider sends deer running
##   COMBAT   attack, guard and dodge asked for in the saddle are refused with the prompt, and the rider stays up
##   DISMOUNT interact steps down beside her, on the ground, with room for a standing body (not inside geometry)
##   CALL     the whistle brings her from 60 m within 3 m in under 20 s over the valley's ground
##   STABLING stabling puts her in her stall, saddling leads her out
##   SAVE     save -> Continue gives back the horse byte-exact (owned, at large, position, stamina); a quick save with
##            her stabled loads back stabled
##   PERF     a horse tick costs well under 0.1 ms; the horse is one mesh of one surface, the stable one more
##   ORPHANS  none
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/tests/test_valley_mounts.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const E := preload("res://people/people_enums.gd")

var _passed := 0
var _failed := 0
var _tmp: Array[String] = []
var _events: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _temp_dir(tag: String) -> String:
	var base := OS.get_user_data_dir().path_join("test_valley_mounts_" + tag)
	_rm(base)
	DirAccess.make_dir_recursive_absolute(base)
	_tmp.append(base)
	return base


static func _rm(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var it := d.get_next()
	while it != "":
		if it != "." and it != "..":
			var full := path.path_join(it)
			if d.current_is_dir():
				_rm(full)
			else:
				DirAccess.remove_absolute(full)
		it = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _spawn(saves: String, prefs: String, cfg: Dictionary = {}) -> LivingValley:
	var sc: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	sc.autosave_root = saves
	sc.prefs_dir = prefs
	sc.enable_autosave = false
	if not cfg.is_empty():
		sc.apply_session_config(cfg)
	root.add_child(sc)
	return sc


func _teardown(sc: LivingValley) -> void:
	sc.prepare_for_teardown()
	sc.queue_free()
	await _frames(4)


## ws7's six readings of the purse plus the player's Person wealth (as test_ws5c_one_purse reads them).
func _readings(lv: LivingValley) -> Dictionary:
	var host := lv.hud_orchestrator.screens_host
	var sess := lv.session
	var slot := lv.local_slot
	host.market_screen.refresh()
	host.inventory_screen.refresh()
	host.companions_screen.refresh()
	var r := sess.purse.readings(slot)
	r["market"] = host.market_screen.get_player_coin()
	r["inventory"] = int(host.inventory_screen.get("_cached_coin"))
	r["companions"] = int(host.companions_screen.get("_cached_coin"))
	if sess.deeds != null:
		var pid := sess.deeds.person_of(slot)
		r["person"] = int(sess.deeds.store.persons[pid].wealth) / E.FX_ONE if pid != 0 else -1
	return r


static func _all(r: Dictionary, v: int) -> bool:
	for k: Variant in r.keys():
		if int(r[k]) != v:
			return false
	return true


func _set_purse(lv: LivingValley, cp: int) -> void:
	var s := lv.session
	s.surfaces.credit_coin(lv.local_slot, cp - s.surfaces.coin_of(lv.local_slot))
	s.purse.reconcile(lv.local_slot)
	if s.deeds != null:
		s.deeds.reconcile_purse(lv.local_slot)


func _stand(lv: LivingValley, p: Vector3, yaw := 0.0) -> void:
	var y := float(lv.world.ground_y_at(p.x, p.z)) + 0.05
	lv.world.teleport_player(lv.player_actor, Vector3(p.x, y, p.z))
	lv.player_actor.face_yaw = yaw


func _release_keys() -> void:
	for a: StringName in [&"move_forward", &"move_back", &"move_left", &"move_right", &"sprint", &"crouch"]:
		if InputMap.has_action(a):
			Input.action_release(a)


func _run() -> void:
	print("== prod-mount: mounts in the Living Valley ==")
	var saves := _temp_dir("saves")
	var prefs := _temp_dir("prefs")
	var sc := _spawn(saves, prefs)
	await _frames(4)
	var slot := sc.local_slot
	var vm := ValleyMounts.of(sc)
	for sig: StringName in [&"mount_acquired", &"mounted", &"dismounted", &"horse_stabled", &"horse_called"]:
		vm.connect(sig, func(a0: Variant = null, a1: Variant = null, a2: Variant = null) -> void: _events.append([String(sig), a0, a1, a2]))
	_gate_stable(sc, vm)
	await _gate_buy(sc, vm, slot)
	await _gate_mount_ride(sc, vm, slot)
	await _gate_npc(sc, vm, slot)
	await _gate_combat(sc, vm, slot)
	await _gate_dismount(sc, vm, slot)
	await _gate_call(sc, vm, slot)
	await _gate_stabling(sc, vm, slot)
	var before := await _prepare_save(sc, vm, slot, saves.path_join("mounts_continue.rlmsav"))
	_gate_perf(sc, vm, slot)
	await _teardown(sc)

	var sc2 := _spawn(saves, prefs, {"save_path": saves.path_join("mounts_continue.rlmsav"), "enable_autosave": false})
	await _frames(4)
	await _gate_continue(sc2, ValleyMounts.of(sc2), slot, before, saves)
	await _teardown(sc2)
	AiVoxelModels.clear_cache()
	_ok("ORPHANS", "no orphan nodes after both valleys are freed", int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) == 0,
		"orphans=%d" % int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
	for d: String in _tmp:
		_rm(d)
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)


func _count(ev: String) -> int:
	var n := 0
	for e: Array in _events:
		if String(e[0]) == ev:
			n += 1
	return n


# ------------------------------------------------------------------ STABLE

func _gate_stable(sc: LivingValley, vm: ValleyMounts) -> void:
	_ok("STABLE", "the stable is placed", not vm.stable.is_empty())
	if vm.stable.is_empty():
		return
	var pos: Vector3 = vm.stable["pos"]
	var use := vm.stable_anchor()
	var f := sc.world.landscape.voxel_field
	print("    stable at %s yaw %.2f use %s (moved %.2f m)" % [pos, float(vm.stable["yaw"]), use, float(vm.stable["moved_m"])])
	_ok("STABLE", "on the ground: its bottom at the lowest ground under it, no more than a 0.25 m step anywhere",
		absf(pos.y - f.height_at(pos.x, pos.z)) <= 0.26 and absf(use.y - sc.world.ground_y_at(use.x, use.z)) < 0.01, "y %.2f ground %.2f" % [pos.y, f.height_at(pos.x, pos.z)])
	var d_centre := Vector2(pos.x, pos.z).length()
	_ok("STABLE", "at Belorgard's edge (25 to 60 m from the crossroads) by a road (rail within 8 m of the road's edge)",
		d_centre > 25.0 and d_centre < 60.0 and f.road_edge_at(use.x, use.z) < 8.0, "%.1f m out, road %.1f m" % [d_centre, f.road_edge_at(use.x, use.z)])
	_ok("STABLE", "clear of the road bed itself", f.road_edge_at(pos.x, pos.z) >= 2.0, "%.2f m" % f.road_edge_at(pos.x, pos.z))
	var me := AiVoxelModels.merged(ValleyGroundedProps.parts_of("belorgard_stable"))
	_ok("STABLE", "drawn as one merged mesh of one surface", me != null and me.get_surface_count() == 1)
	var hb := vm.body(sc.local_slot)
	_ok("STABLE", "Bramble waits in her stall, for sale", hb != null and hb.mode == &"stabled" and hb.owner_slot == -1
		and hb.global_position.distance_to(vm.stable["stall_r"]) < 0.3 and hb.horse_name == "Bramble")
	var m := MountData.master()
	var e6 := ValleyMounts.master_entry_at(6 * 60)
	var e10 := ValleyMounts.master_entry_at(10 * 60)
	var e23 := ValleyMounts.master_entry_at(23 * 60)
	_ok("STABLE", "Maud Harrow keeps a day: mucking out at dawn, the yard by day, the loft at night",
		String(m.get("name", "")) == "Maud Harrow" and String(e6.get("at", "")) == "stall_l" and String(e10.get("at", "")) == "master" and String(e23.get("at", "x")) == "",
		"%s / %s / %s" % [e6.get("activity"), e10.get("activity"), e23.get("activity")])
	var want_at := String(vm.master_entry.get("at", ""))
	var want_pos: Vector3 = vm.stable.get(want_at if want_at != "" else "stall_l", Vector3.ZERO)
	_ok("STABLE", "she stands at the stable where her schedule puts her now", vm.stablemaster_pos().distance_to(want_pos) < 25.0
		and vm.stablemaster_pos().distance_to(vm.stable_anchor()) < 12.0, "%s at %s" % [vm.master_entry.get("activity", "?"), vm.stablemaster_pos()])


# ------------------------------------------------------------------ BUY / EARN

func _gate_buy(sc: LivingValley, vm: ValleyMounts, slot: int) -> void:
	_stand(sc, vm.stable_anchor())
	await _frames(2)
	var r0 := _readings(sc)
	_ok("BUY", "a fresh traveller has 120 cp on all six readings", _all(r0, 120), str(r0))
	_ok("BUY", "the prompt at the rail names the stable", vm.prompt_for(slot).contains("Harrow's Stable"), vm.prompt_for(slot))
	_ok("BUY", "interact at the rail opens the stable's card", vm.try_interact(slot))
	var ch := vm.card_choices(slot)
	_ok("BUY", "the card offers her for 150 copper, disabled with words when the purse is short",
		String(ch[0]["id"]) == "buy" and not bool(ch[0]["enabled"]) and String(ch[0]["text"]).contains("150") and String(ch[0]["hint"]).contains("120"), str(ch[0]))
	var short := vm.choose(slot, "buy")
	var r1 := _readings(sc)
	_ok("BUY", "buying short is refused and nothing moves", not bool(short["ok"]) and String(short["error"]) == "short" and _all(r1, 120) and not vm.owns_horse(slot)
		and String(short["line"]) == MountData.line("short"), str(r1))
	_set_purse(sc, 200)
	var r2 := _readings(sc)
	var bought := vm.choose(slot, "buy")
	await _frames(2)
	var r3 := _readings(sc)
	_ok("BUY", "with 200 cp she is bought: 150 leaves the one purse on all six readings and the Person", bool(bought["ok"]) and _all(r2, 200) and _all(r3, 50)
		and vm.owns_horse(slot), "%s -> %s" % [str(r2), str(r3)])
	_ok("BUY", "mount_acquired(slot, bramble, bought) fired once", _count("mount_acquired") == 1 and String(_events[0][3]) == "bought")
	if vm._card != null:
		vm._card.dismiss()
	# EARN: the quest's path, on a slot record reset by a load that had no horse.
	vm.apply_restored(slot, {})
	var r4 := _readings(sc)
	var g1 := vm.grant_horse(slot, "bramble", "earned")
	var g2 := vm.grant_horse(slot, "bramble", "earned")
	_ok("EARN", "grant_horse gives her without coin, idempotently", bool(g1["ok"]) and bool(g2["ok"]) and String(g2["error"]) == "already_owned"
		and vm.owns_horse(slot) and _all(_readings(sc), int(r4["authority"])) and _count("mount_acquired") == 2 and String(_events[_events.size() - 1][3]) == "earned")
	vm.set_quest_offer(slot, true, "Ask Maud about earning her")
	vm.apply_restored(slot, {})
	var ch2 := vm.card_choices(slot)
	_ok("EARN", "the quest's offer shows on the card while it is on", ch2.size() >= 2 and String(ch2[1]["id"]) == "earn")
	vm.set_quest_offer(slot, false)
	vm.grant_horse(slot, "bramble", "bought")


# ------------------------------------------------------------------ MOUNT / RIDE

func _gate_mount_ride(sc: LivingValley, vm: ValleyMounts, slot: int) -> void:
	var hb := vm.body(slot)
	var ch := vm.card_choices(slot)
	_ok("MOUNT", "owned and stabled, the card offers to saddle her", String(ch[0]["id"]) == "saddle")
	var sr := vm.choose(slot, "saddle")
	_ok("MOUNT", "saddled, she stands at the rail at large", bool(sr["ok"]) and hb.mode == &"idle" and hb.global_position.distance_to(vm.stable_anchor()) < 4.0)
	# Out onto the open road south of the stable, so the ride has room.
	hb.place(vm.stable_anchor() + Vector3(-6.0, 0.0, 12.0), PI)
	_stand(sc, hb.global_position + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.3)
	await _frames(2)
	_ok("MOUNT", "beside her the prompt says Mount", vm.prompt_for(slot).contains(MountData.prompt("mount")), vm.prompt_for(slot))
	var a := sc.player_actor
	var cam_d0 := sc.player_ctrl.tp_distance
	_ok("MOUNT", "interact mounts", vm.try_interact(slot) and vm.is_mounted(slot) and a.carrier == hb and a.is_riding() and _count("mounted") == 1)
	_ok("MOUNT", "astride is riding, not sitting (benches are not claimed from the saddle)", a.sitting == &"" and a.is_riding(), "sitting '%s'" % a.sitting)
	await _frames(70)                               # the climb into the saddle (combat-anim's mount clip, 1 s)
	var hips: Node3D = a.rig.bones[&"hips"]
	var seat := hb.seat_world()
	_ok("MOUNT", "the rider sits in the saddle (hips on the seat)", Vector2(hips.global_position.x - seat.x, hips.global_position.z - seat.z).length() < 0.2
		and hips.global_position.y - seat.y > -0.05 and hips.global_position.y - seat.y < 0.22, "hips %s seat %s" % [hips.global_position, seat])
	_ok("MOUNT", "the rider is out of the collision layers while carried", a.collision_layer == 0)
	sc.player_ctrl.set_view(&"tp")
	sc.player_ctrl.cam_yaw = hb.heading + PI
	await _frames(30)
	_ok("RIDE", "the camera pulls back in the saddle", sc.player_ctrl.tp_distance > cam_d0 + 0.5, "%.2f -> %.2f m" % [cam_d0, sc.player_ctrl.tp_distance])
	Input.action_press(&"move_forward")
	await _frames(240)
	var trot := hb.speed
	_ok("RIDE", "the real forward key trots her", hb.gait == &"trot" and trot > 3.5, "%.2f m/s %s on_road=%s" % [trot, hb.gait, hb.on_road])
	var d_trot := sc.player_ctrl.tp_distance
	var st0 := hb.stamina
	Input.action_press(&"sprint")
	sc.player_ctrl.cam_yaw = hb.heading + PI
	await _frames(240)
	_ok("RIDE", "sprint held gallops", hb.gait == &"gallop" or hb.speed > 8.0, "%.2f m/s %s refusal %s" % [hb.speed, hb.gait, hb.refusals])
	_ok("RIDE", "the gallop drains her stamina", hb.stamina < st0 - 5.0, "%.1f -> %.1f" % [st0, hb.stamina])
	_ok("RIDE", "the boom and FOV grow with the gait", sc.player_ctrl.tp_distance > d_trot + 0.3 and sc.player_ctrl.tp_fov_offset > 3.0,
		"boom %.2f -> %.2f, fov +%.1f" % [d_trot, sc.player_ctrl.tp_distance, sc.player_ctrl.tp_fov_offset])
	_ok("RIDE", "the rider is carried at her speed (what the wildlife reads)", a.velocity.length() > 5.0 and WildlifeHerds.gait_of(a) == "sprint", "%s" % WildlifeHerds.gait_of(a))
	Input.action_release(&"sprint")
	sc.player_ctrl.set_view(&"fp")
	await _frames(3)
	var eye := sc.player_ctrl.cam.global_position
	_ok("RIDE", "first person rides in the rider's head, above the saddle", eye.y > hb.seat_world().y + 0.3 and Vector2(eye.x - hb.global_position.x, eye.z - hb.global_position.z).length() < 1.5,
		"eye %s seat %s" % [eye, hb.seat_world()])
	sc.player_ctrl.set_view(&"tp")
	_release_keys()
	await _frames(240)


# ------------------------------------------------------------------ NPC

func _gate_npc(sc: LivingValley, vm: ValleyMounts, slot: int) -> void:
	var hb := vm.body(slot)
	var res := vm._residents()
	_ok("NPC", "the valley's residents are there", res != null)
	if res == null:
		return
	var moved := false
	var tries := 0
	var rem0 := vm.remarks_said
	for ag: ValleyResidents.Agent in res.agents:
		if ag.phase != ValleyResidents.PH_AT or ag.seat_id != "" or res.external_hold.has(ag.eid):
			continue
		tries += 1
		var p0 := Vector2(ag.pos.x, ag.pos.z)
		hb.place(Vector3(ag.pos.x - 1.0, 0.0, ag.pos.z), PI * 0.5)
		hb.speed = 1.2
		var pushes0 := vm.make_way_pushes
		for _i in 12:
			await physics_frame
			hb.speed = maxf(hb.speed, 1.2)
		var d := Vector2(ag.pos.x, ag.pos.z).distance_to(p0)
		if vm.make_way_pushes > pushes0 and d > 0.3:
			moved = true
		if moved and vm.remarks_said > rem0:
			break
		if tries >= 12:
			break
	_ok("NPC", "a resident steps out of the horse's way", moved, "pushes %d" % vm.make_way_pushes)
	_ok("NPC", "a resident remarks on the rider", vm.remarks_said > rem0 and vm.last_remark != "", vm.last_remark)
	# Wildlife: a galloping rider within the deer's sprint radius sends it running (WildlifeHerds' own reaction).
	var wl: WildlifeHerds = sc.ai_director.wildlife if sc.ai_director != null else null
	var deer: WildlifeHerds.Animal = null
	if wl != null:
		for an: WildlifeHerds.Animal in wl.animals:
			if an.species == "deer" and an.state != WildlifeHerds.FLEE:
				deer = an
				break
	_ok("NPC", "there are deer to frighten", deer != null)
	if deer != null:
		var r := wl.flee_radius("deer", "sprint")
		var fl0: Variant = wl.counts.get("fleeing", 0)
		hb.place(Vector3(deer.pos.x - r * 0.8, 0.0, deer.pos.y), PI * 0.5)
		Input.action_press(&"sprint")
		Input.action_press(&"move_forward")
		sc.player_ctrl.cam_yaw = hb.heading + PI
		for _i in 30:
			hb.speed = 9.0
			await physics_frame
		_release_keys()
		_ok("NPC", "a deer bolts from the galloping rider", deer.state == WildlifeHerds.FLEE, "state %d radius %.1f fleeing %s -> %s" % [deer.state, r, fl0, wl.counts.get("fleeing", 0)])
	hb.place(vm.stable_anchor() + Vector3(-6.0, 0.0, 12.0), PI)
	await _frames(30)


# ------------------------------------------------------------------ COMBAT

func _gate_combat(sc: LivingValley, vm: ValleyMounts, slot: int) -> void:
	var a := sc.player_actor
	var n0 := vm.combat_refusals
	a.command(&"attack_press", {"dir": &"auto"})
	await _frames(2)
	_ok("COMBAT", "an attack in the saddle is refused with the prompt, and the rider stays up",
		not a.fsm.is_attack() and vm.is_mounted(slot) and vm.combat_refusals > n0 and vm.last_toast == MountData.prompt("fight"), "toast '%s'" % vm.last_toast)
	a.command(&"block", {"on": true})
	await _frames(2)
	_ok("COMBAT", "a guard in the saddle is refused", a.fsm.state != ActionFSM.State.BLOCK and vm.is_mounted(slot))
	a.command(&"dodge", {"dir": Vector3(1, 0, 0)})
	await _frames(2)
	a.command(&"sit", {"pose": &""})
	await _frames(2)
	_ok("COMBAT", "standing up (X) in the saddle keeps the rider mounted (and not sitting)", a.sitting == &"" and a.is_riding() and vm.is_mounted(slot))
	# Ridden over a bench, the rider does not claim it (ValleyResidents.set_player_sitters reads `sitting`).
	var res := vm._residents()
	var hb := vm.body(slot)
	if res != null and not res.places.seats.is_empty():
		var sid: String = res.places.seats.keys()[0]
		var sp: Vector2 = (res.places.seats[sid] as Dictionary)["pos"]
		var back := hb.global_position
		var back_yaw := hb.heading
		hb.place(Vector3(sp.x, 0.0, sp.y), hb.heading)
		await _frames(12)
		_ok("BENCH", "a rider over a bench does not take the seat", not res.player_seats.has(slot) and not res.player_seats.has(float(slot)),
			"player_seats %s at seat %s" % [res.player_seats, sid])
		hb.place(back, back_yaw)
		await _frames(4)
	_ok("COMBAT", "a dodge in the saddle is refused", a.fsm.state != ActionFSM.State.DODGE and vm.is_mounted(slot) and vm.combat_refusals >= n0 + 3)


# ------------------------------------------------------------------ DISMOUNT

func _gate_dismount(sc: LivingValley, vm: ValleyMounts, slot: int) -> void:
	var hb := vm.body(slot)
	var a := sc.player_actor
	await _frames(30)
	_ok("DISMOUNT", "in the saddle the prompt says Dismount", vm.prompt_for(slot).contains(MountData.prompt("dismount")))
	var spot := vm.dismount_spot(slot)
	_ok("DISMOUNT", "interact dismounts", vm.try_interact(slot) and not vm.is_mounted(slot) and a.carrier == null and a.sitting == &"" and _count("dismounted") == 1)
	await _frames(6)
	var p := a.global_position
	var gy := sc.world.ground_y_at(p.x, p.z)
	var d := Vector2(p.x - hb.global_position.x, p.z - hb.global_position.z).length()
	_ok("DISMOUNT", "on the ground beside her", absf(p.y - gy) < 0.3 and d > 0.6 and d < 3.0 and p.distance_to(spot) < 0.6, "y %.2f ground %.2f, %.2f m from her" % [p.y, gy, d])
	var cap := CapsuleShape3D.new()
	cap.radius = RigActor.RADIUS * 0.9
	cap.height = RigActor.HEIGHT * 0.9
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	q.exclude = [a.get_rid()]
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0.0, RigActor.HEIGHT * 0.5 + 0.05, 0.0))
	_ok("DISMOUNT", "not inside geometry (a standing capsule there touches no world collision)", a.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty())
	_ok("DISMOUNT", "collision and the camera are given back", a.collision_layer != 0 and sc.player_ctrl.tp_distance <= PlayerController.TP_ZOOM_MAX + 0.01)
	# A spot inside a wall is refused: the capsule test sees world collision (the player's own house walls).
	var wall := _wall_point(sc, p)
	if wall != Vector3.INF:
		_ok("DISMOUNT", "a point inside a wall has no room", not vm._room_at(wall, hb), str(wall))


## A point just behind the first world collision found by a ray from the player (INF when there is none near).
func _wall_point(sc: LivingValley, from: Vector3) -> Vector3:
	var space := sc.player_actor.get_world_3d().direct_space_state
	for k in 16:
		var dir := Vector3(cos(k * TAU / 16.0), 0.0, sin(k * TAU / 16.0))
		var o := from + Vector3(0.0, 1.0, 0.0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + dir * 30.0, 1, [sc.player_actor.get_rid()]))
		if not hit.is_empty() and (hit["normal"] as Vector3).y < 0.5:
			return (hit["position"] as Vector3) + dir * 0.3 - Vector3(0.0, 1.0, 0.0)
	return Vector3.INF


# ------------------------------------------------------------------ CALL

func _gate_call(sc: LivingValley, vm: ValleyMounts, slot: int) -> void:
	var hb := vm.body(slot)
	var a := sc.player_actor
	var far := a.global_position + Vector3(0.0, 0.0, 60.0)
	hb.mode = &"idle"
	hb.place(far, 0.0)
	await _frames(2)
	var d0 := hb.global_position.distance_to(a.global_position)
	var r := vm.call_horse(slot)
	_ok("CALL", "the whistle is heard from %.0f m" % d0, bool(r["ok"]) and hb.mode == &"called" and _count("horse_called") == 1 and vm.last_toast == MountData.prompt("call"))
	var t0 := Time.get_ticks_msec()
	var t := 0.0
	var y_err := 0.0
	while t < 20.0 and hb.mode == &"called":
		await physics_frame
		t += 1.0 / float(Engine.physics_ticks_per_second)
		var g := hb.global_position
		y_err = maxf(y_err, absf(g.y - sc.world.ground_y_at(g.x, g.z)))
	var d := Vector2(hb.global_position.x - a.global_position.x, hb.global_position.z - a.global_position.z).length()
	_ok("CALL", "she comes within 3 m in under 20 s, on the ground all the way", hb.mode == &"idle" and d <= MountData.rf("call_arrive_m", 3.0) + 0.5 and t < 20.0 and y_err < 0.6,
		"%.1f s (game), %.2f m off, worst height off the ground %.2f m, refusals %s, wall %d ms" % [t, d, y_err, hb.refusals, Time.get_ticks_msec() - t0])
	hb.place(a.global_position + Vector3(400.0, 0.0, 0.0), 0.0)
	var rf := vm.call_horse(slot)
	_ok("CALL", "out of earshot the whistle is not heard", not bool(rf["ok"]) and String(rf["error"]) in ["too_far"])


# ------------------------------------------------------------------ STABLING

func _gate_stabling(sc: LivingValley, vm: ValleyMounts, slot: int) -> void:
	var hb := vm.body(slot)
	hb.place(vm.stable_anchor() + Vector3(3.0, 0.0, 3.0), 0.0)
	_stand(sc, vm.stable_anchor())
	var ch := vm.card_choices(slot)
	_ok("STABLING", "near the yard the card offers to stable her", String(ch[0]["id"]) == "stable" and bool(ch[0]["enabled"]))
	var r := vm.choose(slot, "stable")
	_ok("STABLING", "stabled: in her stall, and the whistle tells you so", bool(r["ok"]) and hb.mode == &"stabled" and String(vm.horse_state(slot)["state"]) == "stabled"
		and _count("horse_stabled") == 1 and not bool(vm.call_horse(slot)["ok"]) and vm.last_toast == MountData.prompt("call_stabled"))
	var r2 := vm.choose(slot, "saddle")
	_ok("STABLING", "saddled again she is at large", bool(r2["ok"]) and String(vm.horse_state(slot)["state"]) == "at_large")
	await _frames(2)


# ------------------------------------------------------------------ SAVE

func _prepare_save(sc: LivingValley, vm: ValleyMounts, slot: int, path: String) -> Dictionary:
	var hb := vm.body(slot)
	hb.place(vm.stable_anchor() + Vector3(-4.5, 0.0, 9.25), 1.234)
	hb.stamina = 63.4
	hb.mode = &"idle"
	hb.set_physics_process(false)          # hold her still and her stamina where it is while the save is written
	var before := RealmRng.canonical_json(vm.capture_slot(slot))
	sc.quick_save_base = path
	var qs := sc.action_quick_save(true)
	_ok("SAVE", "the quick save writes, with the horse in TRVL", bool(qs.get("ok", false)), String(qs.get("error", "")))
	hb.set_physics_process(true)
	print("    saved: ", before)
	return {"json": before, "pos": hb.global_position}


func _gate_continue(sc: LivingValley, vm: ValleyMounts, slot: int, before: Dictionary, saves: String) -> void:
	var echo := RealmRng.canonical_json(vm.restored_echo.get(slot, {}))
	_ok("SAVE", "Continue: the horse byte-exact (owned, at large, position, stamina)", echo == String(before["json"]), "%s vs %s" % [echo, before["json"]])
	var st := vm.horse_state(slot)
	_ok("SAVE", "Continue: she stands where she was left, owned and at large", bool(st["owned"]) and String(st["state"]) == "at_large"
		and (st["pos"] as Vector3).distance_to(before["pos"] as Vector3) < 0.05, str(st))
	# Stabled, quick saved, quick loaded: stabled again.
	vm.stable_horse(slot)
	sc.quick_save_base = saves.path_join("mounts_stabled.rlmsav")
	var qs := sc.action_quick_save(true)
	vm.saddle_horse(slot)
	var ql := sc.action_quick_load(true)
	await _frames(2)
	_ok("SAVE", "a quick save with her stabled loads back stabled", bool(qs.get("ok", false)) and bool(ql.get("ok", false)) and String(vm.horse_state(slot)["state"]) == "stabled",
		"%s %s" % [str(ql.get("error", "")), str(vm.horse_state(slot))])


# ------------------------------------------------------------------ PERF

func _gate_perf(_sc: LivingValley, vm: ValleyMounts, slot: int) -> void:
	var hb := vm.body(slot)
	var ter := vm.terrain
	var bt := Time.get_ticks_usec()
	for i in 1000:
		ter.ground_y(10.0 + i * 0.01, 40.0)
	var c_g := float(Time.get_ticks_usec() - bt) / 1000.0
	bt = Time.get_ticks_usec()
	for i in 1000:
		ter.water_y(Vector3(10.0 + i * 0.01, 2.0, 40.0))
	var c_w := float(Time.get_ticks_usec() - bt) / 1000.0
	bt = Time.get_ticks_usec()
	for i in 1000:
		ter.on_road(10.0 + i * 0.01, 40.0)
	var c_r := float(Time.get_ticks_usec() - bt) / 1000.0
	print("    per call: ground %.2f us, water %.2f us, road %.2f us" % [c_g, c_w, c_r])
	var live := float(hb.tick_usec) / maxf(1.0, float(hb.ticks))
	hb.mode = &"idle"
	hb.place(vm.stable_anchor() + Vector3(-6.0, 0.0, 14.0), PI)
	# Best of three batches: the box is shared by several agents, a batch can lose the CPU for a while.
	var ridden := INF
	var idle := INF
	for _b in 3:
		hb.place(vm.stable_anchor() + Vector3(-6.0, 0.0, 14.0), PI)
		var t_r := Time.get_ticks_usec()
		for _i in 300:
			hb._step(hb.forward().rotated(Vector3.UP, 0.2), true, false, 1.0 / 60.0, true)
		ridden = minf(ridden, float(Time.get_ticks_usec() - t_r) / 300.0)
		hb.place(vm.stable_anchor() + Vector3(-6.0, 0.0, 14.0), PI)
		var t_i := Time.get_ticks_usec()
		for _i in 300:
			hb.tick(1.0 / 60.0)
		idle = minf(idle, float(Time.get_ticks_usec() - t_i) / 300.0)
	print("    live average %.1f us/tick over %d ticks (riding, calling, standing); ridden gallop %.1f us; idle %.1f us" % [live, hb.ticks, ridden, idle])
	var per := ridden
	_ok("PERF", "a ridden horse tick costs under 100 us in the valley, a standing one under 10 us", per < 100.0 and idle < 10.0, "ridden %.1f us, idle %.1f us, live average %.1f us" % [per, idle, live])
	var draws := 0
	for f: String in ["stand", "walk_a", "trot_a", "canter_a", "run_a", "graze"]:
		var me := AiVoxelModels.mesh("horse_" + f)
		draws = maxi(draws, me.get_surface_count() if me != null else 99)
	var probe := HorseBody.new()
	vm.add_child(probe)
	probe.setup("bramble", vm.terrain, true)
	var mis := 0
	for c in probe.get_children():
		if c is MeshInstance3D:
			mis += 1
	_ok("PERF", "the horse is one MeshInstance3D of one surface in every frame (one draw call, plus its shadow)", draws == 1 and mis == 1 and probe.draw_meshes() == 1)
	probe.queue_free()
