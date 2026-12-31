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
##   SWING    mounted while she faces him: view and body turn softly to her heading (never in one frame), forward meanwhile
##            rides her on; his own hand, a blow, getting off and an open page each end the turn where it is; with
##            "Reduce Camera Motion" it is one cut (which is also the plant: the measure of the steps must see it)
##   CALL     the whistle brings her from 60 m within 3 m in under 20 s over the valley's ground
##   STABLING stabling puts her in her stall, saddling leads her out
##   SAVE     save -> Continue gives back the horse byte-exact (owned, at large, position, stamina); a quick save with
##            her stabled loads back stabled
##   PERF     a horse tick costs well under 0.1 ms; the horse is one mesh of one surface, the stable one more
## lane mount-b (docs/prod/mount-b/README.md):
##   SOLID    the stable's walls, partition, mangers, trough, rail and bale stop a walker; the stalls, the yard and the
##            way in from the road stay open; Maud's walk never crosses them; saddled, Bramble stands clear of them
##            at the ring; standing, she stops a walking player and never closes round one
##   SOUND    riding plays hoofbeats by gait and ground through the audio bridge, breath at the gallop, dust at the
##            canter and gallop on dry ground and none in the rain; a neigh on the whistle and on the first mount only
##   NIGHT    asleep in the loft, Maud does not trade: the card says so in her voice, buy and earn are refused; her
##            horse can still be led out
##   MAUD     the interact key beside her opens the valley talk: her greeting, her topics (the horse, the road, her
##            family, earning Bramble, what she has heard, trade), lines in turn; trade opens the card; she holds still
##   ORPHANS  none
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/tests/test_valley_mounts.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const E := preload("res://people/people_enums.gd")

var _passed := 0
var _failed := 0
var _tmp: Array[String] = []
var _events: Array = []
var _track: PackedStringArray = []            # where she went in the RIDE rows; told when they fail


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


## n ticks in the saddle, and where she goes meanwhile, twice a second. (Ticks, not frames: a slow machine puts several into a frame,
## and she was ridden on past the end of the way that had been looked at.)
func _ridden(hb: HorseBody, way: float, n: int) -> void:
	var t0 := Engine.get_physics_frames()
	var told := -30
	while Engine.get_physics_frames() - t0 < n:
		var i := Engine.get_physics_frames() - t0
		if i - told >= 30:
			told = i
			var p := hb.global_position
			_track.append("%d (%.1f, %.1f) %.1f %s %+.0f%s %s" % [i, p.x, p.z, hb.speed, hb.gait, rad_to_deg(angle_difference(way, hb.heading)), " passing" if hb._passing else "", hb.refusal])
		await _frames(1)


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
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look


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
	await _gate_swing(sc, vm, slot)
	await _gate_call(sc, vm, slot)
	await _gate_stabling(sc, vm, slot)
	await _gate_solid(sc, vm, slot)
	await _gate_sound(sc, vm, slot)
	await _gate_night(sc, vm, slot)
	await _gate_maud(sc, vm, slot)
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

## The heading, south first, along which she could go furthest from `at` (up to 140 m, dry), asked of her own feet step by step.
func _open_heading(hb: HorseBody, at: Vector3) -> float:
	var best := PI
	var far := -1.0
	for k in 24:
		var yaw := PI + float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0) * TAU / 24.0
		var d := Vector3(sin(yaw), 0.0, cos(yaw))
		var run := 0.0
		while run < 140.0:
			var p := at + d * run
			p.y = hb.terrain.ground_y(p.x, p.z)
			if is_finite(hb.terrain.water_y(p)) or hb._blocked_along(d, 1.0, p) != &"":
				break
			run += 0.75
		if run > far + 5.0:
			far = run
			best = yaw
	_track.append("from (%.1f, %.1f) %.0f degrees, %.0f m clear" % [at.x, at.z, rad_to_deg(best), far])
	return best


func _gate_mount_ride(sc: LivingValley, vm: ValleyMounts, slot: int) -> void:
	var hb := vm.body(slot)
	var ch := vm.card_choices(slot)
	_ok("MOUNT", "owned and stabled, the card offers to saddle her", String(ch[0]["id"]) == "saddle")
	var sr := vm.choose(slot, "saddle")
	_ok("MOUNT", "saddled, she stands at the rail at large", bool(sr["ok"]) and hb.mode == &"idle" and hb.global_position.distance_to(vm.stable_anchor()) < 4.0)
	# Out onto the open road by the stable, headed where the ride has room: in the open country each world has a ground of its own.
	var start := vm.stable_anchor() + Vector3(-6.0, 0.0, 12.0)
	hb.place(start, PI)
	await physics_frame
	var way := _open_heading(hb, start)
	hb.place(start, way)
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
	sc.player_ctrl.cam_yaw = way + PI
	await _frames(30)
	_ok("RIDE", "the camera pulls back in the saddle", sc.player_ctrl.tp_distance > cam_d0 + 0.5, "%.2f -> %.2f m" % [cam_d0, sc.player_ctrl.tp_distance])
	Input.action_press(&"move_forward")
	await _ridden(hb, way, 240)
	var trot := hb.speed
	_ok("RIDE", "the real forward key trots her", hb.gait == &"trot" and trot > 3.5, "%.2f m/s %s on_road=%s" % [trot, hb.gait, hb.on_road])
	var d_trot := sc.player_ctrl.tp_distance
	var st0 := hb.stamina
	Input.action_press(&"sprint")
	await _ridden(hb, way, 240)               # (his view stays as it is: taken from her heading as she goes round a tree, it led into the water)
	_ok("RIDE", "sprint held gallops", hb.gait == &"gallop" or hb.speed > 8.0, "%.2f m/s %s refusal %s" % [hb.speed, hb.gait, hb.refusals])
	print("    " + "; ".join(_track))
	if hb.gait != &"gallop":
		for k in range(0, _track.size(), 4):
			printerr("  [FAIL] TRACK " + "; ".join(_track.slice(k, k + 4)))
	# (Four seconds of sprint: the first is canter, which costs nothing.)
	_ok("RIDE", "the gallop drains her stamina", hb.stamina < st0 - 2.0 * float(MountData.gait(&"gallop")["drain"]), "%.1f -> %.1f" % [st0, hb.stamina])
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


## In the saddle of a horse that faced him: true when he got on.
func _mount_facing(sc: LivingValley, vm: ValleyMounts, slot: int) -> bool:
	var pc := sc.player_ctrl
	var hb := vm.body(slot)
	if vm.is_mounted(slot):
		vm.dismount(slot, true)
	hb.place(vm.stable_anchor() + Vector3(-6.0, 0.0, 12.0), PI)
	_stand(sc, hb.global_position + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.3)
	pc.input_enabled = true
	pc.cam_yaw = hb.heading                          # he looks against her heading (a body's yaw is the view's + PI)
	sc.player_actor.face_yaw = hb.heading + PI
	sc.player_actor.rotation.y = hb.heading + PI
	await _frames(75)
	pc.cam_yaw = hb.heading
	return bool(vm.mount(slot)["ok"])


## The view over `secs`: the greatest step of one frame (as at 60 frames a second), and the body's (its hips, posed by the tick).
func _watch_view(sc: LivingValley, secs: float) -> Array[float]:
	var pc := sc.player_ctrl
	var hips := sc.player_actor.rig.bones[&"hips"] as Node3D
	var most := 0.0
	var most_body := 0.0
	var was := pc.cam_yaw
	var was_body := hips.global_rotation.y
	var next := maxf(root.get_process_delta_time(), 0.0001)
	while secs > 0.0:
		await process_frame
		# (The signal comes before the frame's own work: what has turned since the last one turned in THAT frame's time. Divided by
		# the new frame's, a long frame before a short one read as a jerk: 0.157 rad on a busy machine for a turn of 0.05.)
		var dt := next
		next = maxf(root.get_process_delta_time(), 0.0001)
		secs -= dt
		most = maxf(most, absf(angle_difference(was, pc.cam_yaw)) / (dt * 60.0))
		most_body = maxf(most_body, absf(angle_difference(was_body, hips.global_rotation.y)) / maxf(dt * 60.0, 1.0))
		was = pc.cam_yaw
		was_body = hips.global_rotation.y
	return [most, most_body]


func _gate_swing(sc: LivingValley, vm: ValleyMounts, slot: int) -> void:
	var pc := sc.player_ctrl
	var a := sc.player_actor
	var hb := vm.body(slot)
	var told := _events.size()
	var stood := a.global_position
	var reduced := pc.motion_reduction
	pc.motion_reduction = false
	for eye: StringName in [&"tp", &"fp"]:
		pc.set_view(eye)
		var on: bool = await _mount_facing(sc, vm, slot)
		var began := absf(angle_difference(pc.cam_yaw, hb.heading + PI))
		var m := await _watch_view(sc, 2.4)
		var off := absf(angle_difference(pc.cam_yaw, hb.heading + PI))
		var body := absf(angle_difference(a.global_rotation.y, hb.heading))
		_ok("SWING", "%s: mounted while she faces him, view and body end on her heading" % eye, on and began > 2.8 and off < 0.2 and body < 0.2 and not pc.swinging(), "view %.2f -> %.2f rad off, body %.2f" % [began, off, body])
		_ok("SWING", "%s: and turn softly, no frame more than 0.15 rad" % eye, m[0] < 0.15 and m[0] > 0.01, "view %.3f rad in a frame, hips %.3f" % [m[0], m[1]])
	pc.set_view(&"tp")
	# Forward held from the first frame: she goes on, she does not turn back to where he looked.
	await _mount_facing(sc, vm, slot)
	var h0 := hb.heading
	var turned := 0.0
	Input.action_press(&"move_forward")
	var from := hb.global_position
	var rides := 0.0                         # s since he sits (she stands until then)
	while pc.swinging() or rides < 1.0:
		await process_frame
		rides += root.get_process_delta_time() if a.anim.getting_on == null else 0.0
		turned = maxf(turned, absf(angle_difference(h0, hb.heading)))
	_release_keys()
	_ok("SWING", "forward held meanwhile rides her on the way she faces", turned < 0.35 and (hb.global_position - from).dot(hb.forward()) > 0.5, "she turned %.2f rad at most and went %.2f m" % [turned, (hb.global_position - from).dot(hb.forward())])
	# His hand wins.
	await _mount_facing(sc, vm, slot)
	await _frames(20)
	pc.force_captured_input_for_test = true
	var before := pc.cam_yaw
	var went := pc.swinging()
	var ev := InputEventMouseMotion.new()
	ev.relative = Vector2(-60.0, 0.0)
	pc._input(ev)
	var by := angle_difference(before, pc.cam_yaw)
	var at := pc.cam_yaw
	await _frames(60)
	_ok("SWING", "the mouse turns the view meanwhile, and from then on it is his", went and by > 0.03 and not pc.swinging() and absf(angle_difference(at, pc.cam_yaw)) < 0.001, "by hand %.3f rad, afterwards %.4f" % [by, angle_difference(at, pc.cam_yaw)])
	pc.force_captured_input_for_test = false
	# A blow, getting off, a page.
	for what: String in ["a blow", "getting off", "an open page"]:
		await _mount_facing(sc, vm, slot)
		await _frames(20)
		went = pc.swinging()
		match what:
			"a blow":
				a.anim.hit_react(Vector3(0, 0, -1), 1.0)
			"getting off":
				vm.dismount(slot, true)
			_:
				sc.pause_menu.open()
		await _frames(4)
		at = pc.cam_yaw
		var over := not pc.swinging()
		await _frames(60)
		_ok("SWING", "%s ends the turn where it is" % what, went and over and absf(angle_difference(at, pc.cam_yaw)) < 0.001 and is_finite(pc.cam_yaw), "afterwards %.4f rad" % angle_difference(at, pc.cam_yaw))
		if what == "an open page":
			sc.pause_menu.close()
			await _frames(30)
			_ok("SWING", "and closing the page does not start it again", not pc.swinging() and absf(angle_difference(at, pc.cam_yaw)) < 0.001 and pc.input_enabled)
	# Reduce Camera Motion: one cut.
	pc.motion_reduction = true
	await _mount_facing(sc, vm, slot)
	_ok("SWING", "Reduce Camera Motion: the view is on her heading at once", absf(angle_difference(pc.cam_yaw, hb.heading + PI)) < 0.01 and not pc.swinging())
	pc.motion_reduction = false
	await _mount_facing(sc, vm, slot)
	var planted: Array = [0.0]
	var w0 := pc.cam_yaw
	pc._swing_t = pc._swing_s
	pc.cam_yaw += pc._swing_by
	planted[0] = absf(angle_difference(w0, pc.cam_yaw))
	_ok("SWING", "planted: a view that jumps is over the measure", float(planted[0]) > 0.15, "%.2f rad" % float(planted[0]))
	pc.motion_reduction = reduced
	vm.dismount(slot, true)
	await _frames(70)
	_stand(sc, stood)
	_events.resize(told)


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


# ------------------------------------------------------------------ SOLID (mount-b)

## A walker's capsule (RigActor's size) swept from stable-frame voxel point `a` to `b` against the world layer (1):
## the fraction of the way it gets before it touches anything.
func _sweep(sc: LivingValley, vm: ValleyMounts, a: Vector3, b: Vector3, radius := RigActor.RADIUS) -> float:
	var pa := vm._stable_point(a)
	var pb := vm._stable_point(b)
	pb.y = pa.y
	var cap := CapsuleShape3D.new()
	cap.radius = radius
	cap.height = RigActor.HEIGHT - 0.3            # its feet step over a 0.3 m sill (the straw, the yard's lip)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	q.exclude = [sc.player_actor.get_rid()]
	q.transform = Transform3D(Basis.IDENTITY, pa + Vector3(0.0, 0.3 + cap.height * 0.5, 0.0))
	q.motion = pb - pa
	var space := sc.player_actor.get_world_3d().direct_space_state
	var r := space.cast_motion(q)
	var f := float(r[0]) if r.size() == 2 else 1.0
	if f < 1.0:
		q.transform.origin += q.motion * float(r[1])
		q.motion = Vector3.ZERO
		var info := space.get_rest_info(q)
		var obj: Variant = instance_from_id(int(info.get("collider_id", 0))) if not info.is_empty() else null
		var at := (vm.stable["xf"] as Transform3D).affine_inverse() * (info.get("point", Vector3.ZERO) as Vector3) / ValleyMounts.S
		print("      sweep %s -> %s stops at %.2f on %s at %s vox" % [a, b, f, (obj as Node).name if obj is Node else "?", at.snapped(Vector3.ONE * 0.1)])
	return f


func _gate_solid(sc: LivingValley, vm: ValleyMounts, slot: int) -> void:
	var sb := vm.stable_body
	var n := sb.get_child_count() if sb != null else 0
	print("    stable collision: %d boxes" % n)
	_ok("SOLID", "the stable has collision on the world layer, from its voxels", sb != null and sb.collision_layer == 1 and n > 20 and n < 400, "%d boxes" % n)
	await _frames(2)
	var into_back := _sweep(sc, vm, Vector3(-7, 0, 9), Vector3(-7, 0, -60))
	var stop_z := 9.0 - 69.0 * into_back
	_ok("SOLID", "walking into the left stall between its front posts: past its middle, stopped at the manger and the back wall", stop_z < -24.0 and stop_z > -47.0, "stopped at z %.1f vox" % stop_z)
	var through := _sweep(sc, vm, Vector3(-16, 0, -20), Vector3(16, 0, -20))
	var stop_x := -16.0 + 32.0 * through
	_ok("SOLID", "the partition stands between the stalls", through < 1.0 and stop_x < 0.0 and stop_x > -10.0, "stopped at x %.1f vox" % stop_x)
	_ok("SOLID", "the side wall stops a walker", _sweep(sc, vm, Vector3(-20, 0, -20), Vector3(-50, 0, -20)) < 1.0)
	_ok("SOLID", "the rail stops a walker coming straight off the road", _sweep(sc, vm, Vector3(0, 0, 30), Vector3(0, 0, 0)) < 1.0)
	_ok("SOLID", "the trough stops a walker", _sweep(sc, vm, Vector3(-39, 0, 18), Vector3(-39, 0, -2)) < 1.0)
	_ok("SOLID", "the bale stops a walker", _sweep(sc, vm, Vector3(42, 0, 6), Vector3(42, 0, -16)) < 1.0)
	_ok("SOLID", "the yard is open from end to end", _sweep(sc, vm, Vector3(-26, 0, 9), Vector3(44, 0, 9)) >= 1.0)
	var way_in := [_sweep(sc, vm, Vector3(44, 0, 30), Vector3(44, 0, 9)), _sweep(sc, vm, Vector3(44, 0, 9), Vector3(9, 0, 9)),
		_sweep(sc, vm, Vector3(9, 0, 9), Vector3(9, 0, -24))]
	_ok("SOLID", "the way in from the road (round the rail's end) reaches her stall", way_in[0] >= 1.0 and way_in[1] >= 1.0 and way_in[2] >= 1.0, str(way_in))
	var route_ok := true
	for pair: Array in [["stall_l", "master"], ["master", "stall_r_groom"], ["stall_r_groom", "trough"], ["trough", "stall_l"]]:
		var pts: Array[Vector3] = [vm.stable[pair[0]]]
		pts.append_array(vm.master_route(vm.stable[pair[0]], vm.stable[pair[1]]))
		var inv := (vm.stable["xf"] as Transform3D).affine_inverse()
		for i in pts.size() - 1:
			var f := _sweep(sc, vm, inv * pts[i] / ValleyMounts.S, inv * pts[i + 1] / ValleyMounts.S, 0.22)
			if f < 1.0:
				route_ok = false
				print("    route %s -> %s blocked on leg %d (%.2f)" % [pair[0], pair[1], i, f])
	_ok("SOLID", "Maud's walk (her body, 0.22 m) between the stalls, the yard and the trough goes round posts and walls, never through", route_ok)
	# Saddled at the ring she stands clear of the stable, the rail and the bale.
	var hb := vm.body(slot)
	if hb.mode != &"stabled":
		hb.place(vm.stable_anchor() + Vector3(2.0, 0.0, 3.0), 0.0)
		vm.stable_horse(slot)
	vm.saddle_horse(slot)
	var q := PhysicsShapeQueryParameters3D.new()
	var bx := BoxShape3D.new()
	bx.size = HorseBody.SOLID_BODY.size
	q.shape = bx
	q.collision_mask = 1
	q.transform = hb.global_transform * Transform3D(Basis.IDENTITY, HorseBody.SOLID_BODY.get_center())
	var touching := sc.player_actor.get_world_3d().direct_space_state.intersect_shape(q, 4)
	for t: Dictionary in touching:
		print("      saddled horse touches ", t.get("collider"), " ", (t.get("collider") as Node).get_parent() if t.get("collider") is Node else null)
	_ok("SOLID", "saddled, she stands at the ring clear of every wall, the rail and the bale", touching.is_empty() and hb.global_position.distance_to(vm.stable_anchor()) < 2.4,
		"%d contacts, %.2f m from the rail" % [touching.size(), hb.global_position.distance_to(vm.stable_anchor())])
	# A standing horse blocks a walker, and never closes round one.
	var a := sc.player_actor
	_stand(sc, hb.global_position + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.6)
	await _frames(40)
	var col := KinematicCollision3D.new()
	var lift := a.global_transform.translated(Vector3(0.0, 0.3, 0.0))
	var aim := Vector3(hb.global_position.x - a.global_position.x, 0.0, hb.global_position.z - a.global_position.z)
	if not a.test_move(lift, aim, col):
		col = null
	_ok("SOLID", "standing, she stops the player walking into her", hb.solid and col != null and col.get_collider() == hb.get_node_or_null("SolidBody"),
		"solid %s, hit %s" % [hb.solid, col.get_collider() if col != null else null])
	hb.place(hb.global_position, hb.heading)
	_stand(sc, hb.global_position)
	var p_in := a.global_position
	await _frames(40)
	_ok("SOLID", "with the player standing in her place she stays open and moves nobody", not hb.solid and Vector2(a.global_position.x - p_in.x, a.global_position.z - p_in.z).length() < 0.05)
	_stand(sc, hb.global_position + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.6)
	await _frames(40)
	_ok("SOLID", "once the player steps clear she is solid again", hb.solid)
	_ok("SOLID", "the camera's world probe does not see her (she is on the actor layer only)", (hb.get_node("SolidBody") as StaticBody3D).collision_layer == RigActor.ACTOR_LAYER
		and PlayerController.TP_PROBE_MASK & RigActor.ACTOR_LAYER == 0)


# ------------------------------------------------------------------ SOUND (mount-b)

func _bridge(sc: LivingValley) -> WorldAudioBridge:
	return sc.get("audio_bridge") as WorldAudioBridge


var _strides := 0.0        # ... at the canter and the gallop, in the last _ride
var _slowed := 0           # ticks in it at which she lost speed: a rise, or somebody in her way
var _begun := 0            # strides that began in it at the canter or the gallop


func _ride(hb: HorseBody, secs: float, sprint: bool, collect := false) -> void:
	_strides = 0.0
	_slowed = 0
	_begun = 0
	for _i in int(secs * 60.0):
		var was := hb.stride_phase()
		var fast := hb.speed
		hb._step(hb.forward(), sprint, collect, 1.0 / 60.0, true)
		if hb.gait in [&"canter", &"gallop"]:
			_strides += maxf(0.0, hb.stride_phase() - was)
			_begun += maxi(0, floori(hb.stride_phase()) - floori(was))
		_slowed += 1 if hb.speed < fast - 0.01 else 0
	await _frames(1)


func _gate_sound(sc: LivingValley, vm: ValleyMounts, slot: int) -> void:
	var hb := vm.body(slot)
	var hv := vm.voice(slot)
	_ok("SOUND", "Bramble has her voice", hv != null and hv.body == hb)
	if hv == null:
		return
	_ok("SOUND", "the ride before played her hooves and her first-mount neigh", hv.hoofbeats > 20 and hv.greeted, "%d hoofbeats, greeted %s" % [hv.hoofbeats, hv.greeted])
	var ws := sc.session.weather_sim
	ws.weather_state = "clear"
	ws.precipitation_bps = 0
	var br := _bridge(sc)
	br.clear_event_log()
	hv.heard.clear()
	hb.mode = &"idle"
	hb.place(vm.stable_anchor() + Vector3(-6.0, 0.0, 12.0), PI)
	var dust0 := hv.dust_puffs
	var hooves0 := hv.hoofbeats
	await _ride(hb, 4.0, false, true)
	var walk_hooves := hv.hoofbeats - hooves0
	_ok("SOUND", "at the walk: hoofbeats and no dust", hb.gait == &"walk" and walk_hooves >= 8 and hv.dust_puffs == dust0, "%s, %d hoofbeats" % [hb.gait, walk_hooves])
	hb.place(vm.stable_anchor() + Vector3(-6.0, 0.0, 12.0), PI)
	var breaths0 := hv.breaths
	await _ride(hb, 6.0, true)
	var kinds := {}
	var cues_ok := true
	for e: Dictionary in hv.heard:
		if String(e.get("cue", "")).begins_with("hoof_"):
			kinds[String(e.get("kind", ""))] = true
			cues_ok = cues_ok and ResourceLoader.exists("res://audio/sfx/%s.mp3" % String(e["cue"]))
	var mount_events := 0
	for ev: Dictionary in br.event_log():
		if StringName(ev.get("category", &"")) == &"mount":
			mount_events += 1
	_ok("SOUND", "galloping: hoofbeats by the ground under her, each a cue on disk, through the audio bridge", hb.gait == &"gallop" and cues_ok and mount_events > 20
		and kinds.keys().all(func(k: String) -> bool: return k in ["turf", "dirt", "stone", "wood", "water"]), "%s, kinds %s, %d bridge events" % [hb.gait, kinds.keys(), mount_events])
	# 7.8 strides hold seven beginnings or eight, by where in one she set off: so the strides are counted, not guessed at.
	var blew := hv.breaths - breaths0
	_ok("SOUND", "she breathes with the gallop, once a stride", _strides >= 7.0 and blew == _begun, "%d breaths, %d strides begun of %.1f run; she slowed in %d of 360 ticks" % [blew, _begun, _strides, _slowed])
	var dry_puffs := hv.dust_puffs - dust0
	await _frames(2)
	_ok("SOUND", "dust at the gallop on dry ground", dry_puffs >= 6 and vm.dust_node.puffs > 0, "%d puffs, %d cubes alive" % [dry_puffs, vm.dust_node.live_cubes()])
	ws.weather_state = "rain"
	ws.precipitation_bps = 4000
	var wet0 := hv.dust_puffs
	var wet_hooves0 := hv.hoofbeats
	hb.place(vm.stable_anchor() + Vector3(-6.0, 0.0, 12.0), PI)
	await _ride(hb, 6.0, true)
	_ok("SOUND", "in the rain: the hooves still sound, no dust", hv.hoofbeats - wet_hooves0 > 20 and hv.dust_puffs == wet0, "%d hoofbeats, %d puffs" % [hv.hoofbeats - wet_hooves0, hv.dust_puffs - wet0])
	ws.weather_state = "clear"
	ws.precipitation_bps = 0
	await _ride(hb, 3.0, false, true)
	for _i in 240:
		hb._step(Vector3.ZERO, false, false, 1.0 / 60.0, true)
	# The whistle: she answers with the long neigh; a second mount is not greeted again.
	var neighs0 := hv.neighs
	hb.place(sc.player_actor.global_position + Vector3(0.0, 0.0, 40.0), 0.0)
	vm.call_horse(slot)
	await _frames(45)
	var called := false
	for e: Dictionary in hv.heard:
		called = called or String(e.get("cue", "")) == "horse_neigh_1"
	_ok("SOUND", "whistled for, she neighs from where she is", called and hv.neighs == neighs0 + 1)
	hb.mode = &"idle"
	hb.speed = 0.0
	hb.place(sc.player_actor.global_position + Vector3(1.2, 0.0, 0.0), 0.0)
	var n1 := hv.neighs
	vm.mount(slot, "bramble")
	await _frames(30)
	_ok("SOUND", "the first mount of a session is greeted, a second is not", hv.greeted and hv.neighs == n1 and vm.is_mounted(slot))
	vm.dismount(slot)
	await _frames(4)


# ------------------------------------------------------------------ NIGHT (mount-b)

func _gate_night(sc: LivingValley, vm: ValleyMounts, slot: int) -> void:
	var hb := vm.body(slot)
	if hb.mode != &"stabled":
		hb.place(vm.stable_anchor() + Vector3(2.0, 0.0, 3.0), 0.0)
		vm.stable_horse(slot)
	var h0 := float(sc.ai_director.clock.minute_of_day()) / 60.0
	sc.ai_director.set_hour(23.0)
	await _frames(8)
	_ok("NIGHT", "at 23:00 Maud is asleep in the loft, not in the yard", not vm.master_awake() and (vm.master_rig == null or not vm.master_rig.visible))
	_stand(sc, vm.stable_anchor())
	await _frames(2)
	_ok("NIGHT", "the rail still opens the card", vm.try_interact(slot) and vm._card != null and vm._card.is_open())
	var line := MountData.line("asleep")
	_ok("NIGHT", "the card says she is shut, in her voice", line.contains("We're shut") and line.contains("first light"), line)
	var ch := vm.card_choices(slot)
	var ids := ch.map(func(c: Dictionary) -> String: return String(c["id"]))
	_ok("NIGHT", "her horse can still be led out (saddle enabled), there is no talk", ids.has("saddle") and bool(ch[ids.find("saddle")]["enabled"]) and not ids.has("talk"), str(ids))
	vm.apply_restored(slot, {})
	vm.set_quest_offer(slot, true, "Ask Maud how a stranger might earn her")
	_set_purse(sc, 500)
	ch = vm.card_choices(slot)
	_ok("NIGHT", "buying and earning are offered but shut, with the reason", not bool(ch[0]["enabled"]) and not bool(ch[1]["enabled"])
		and String(ch[0]["hint"]) == MountData.line("shut_hint"), str(ch.slice(0, 2)))
	var r := vm.choose(slot, "buy")
	_ok("NIGHT", "buy at night is refused and nothing moves", not bool(r["ok"]) and String(r["error"]) == "closed" and not vm.owns_horse(slot) and sc.session.surfaces.coin_of(slot) == 500)
	vm._card.dismiss()
	sc.ai_director.set_hour(10.0)
	await _frames(8)
	ch = vm.card_choices(slot)
	_ok("NIGHT", "by day she trades again", vm.master_awake() and bool(ch[0]["enabled"]) and bool(ch[1]["enabled"]))
	vm.set_quest_offer(slot, false)
	vm.grant_horse(slot, "bramble", "bought")
	_set_purse(sc, 50)
	print("    (clock was %.1f h)" % h0)


# ------------------------------------------------------------------ MAUD (mount-b)

func _gate_maud(sc: LivingValley, vm: ValleyMounts, slot: int) -> void:
	sc.ai_director.set_hour(10.0)
	for _i in 900:                                   # let her walk to where the morning has her
		await _frames(1)
		if vm.master_path.size() <= 1 and vm.stablemaster_pos().distance_to(vm.stable.get(String(vm.master_entry.get("at", "master")), Vector3.ZERO)) < 0.3:
			break
	var mp := vm.stablemaster_pos()
	_stand(sc, mp + (vm.stable_anchor() - mp).normalized() * 0.7)
	await _frames(2)
	_ok("MAUD", "beside her (not at the rail) the prompt is to talk with her", String(vm.interact_target(slot).get("kind", "")) == "maud"
		and vm.prompt_for(slot).contains(MountData.prompt("talk_maud")), vm.prompt_for(slot))
	var vt := ValleyTalk.of(sc)
	_ok("MAUD", "interact opens the valley talk with her", vm.try_interact(slot) and vt.is_open() and vt.talking != 0)
	var r0 := vt.last_response
	var greet := false
	for l: Dictionary in r0.get("lines", []):
		greet = greet or String(l.get("text", "")) == vm.master_greeting()
	var ids: Array = (r0.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m["id"]))
	_ok("MAUD", "she greets by what she is doing and offers her own topics", greet and ids.has("maud:horse") and ids.has("maud:road") and ids.has("maud:family")
		and ids.has("maud:earn") and ids.has("maud:heard") and ids.has("maud:trade") and ids.has("farewell") and not ids.has("attitude:bribe"), str(ids))
	_ok("MAUD", "she is one of Belorgard's people, by name", String(r0.get("speaker", "")).contains("Maud") or String(sc.session.deeds.store.call(&"display_name", vt.talking)).contains("Maud"),
		String(r0.get("speaker", "")))
	var p_hold := vm.stablemaster_pos()
	var a1 := vt.choose("maud:road")
	var a2 := vt.choose("maud:road")
	var t1 := String((a1.get("lines", [{}]) as Array)[0].get("text", ""))
	var t2 := String((a2.get("lines", [{}]) as Array)[0].get("text", ""))
	_ok("MAUD", "asked again, she tells more (lines in turn)", t1 != "" and t2 != "" and t1 != t2, "%s | %s" % [t1.left(40), t2.left(40)])
	var fam := vt.choose("maud:family")
	var heard := vt.choose("maud:heard")
	var earn := vt.choose("maud:earn")
	_ok("MAUD", "family, what she has heard, and (owning her) how to earn her", not (fam.get("lines", []) as Array).is_empty() and not (heard.get("lines", []) as Array).is_empty()
		and String((earn.get("lines", [{}]) as Array)[0].get("text", "")) == String(MountData.master()["talk"]["earn"]["owned"]))
	await _frames(20)
	_ok("MAUD", "she holds still while she talks", vm.stablemaster_pos().distance_to(p_hold) < 0.01)
	var tr := vt.choose("maud:trade")
	await _frames(3)
	_ok("MAUD", "trade closes the talk and opens the stable's card", bool(tr.get("closed", false)) and not vt.is_open() and vm._card != null and vm._card.is_open())
	vm._card.dismiss()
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
	# mount-b: what one footfall costs (the ground under the hoof, the cue through the bridge).
	bt = Time.get_ticks_usec()
	for i in 200:
		vm.ground_kind(hb.global_position + Vector3(i * 0.07, 0.0, 0.0), false)
	var c_k := float(Time.get_ticks_usec() - bt) / 200.0
	bt = Time.get_ticks_usec()
	for i in 200:
		vm.play_mount(StringName("hoof_dirt_%d" % (1 + i % 3)), hb.global_position, slot, -6.0, 30.0)
	var c_p := float(Time.get_ticks_usec() - bt) / 200.0
	print("    per footfall: ground kind %.1f us, hoof cue %.1f us" % [c_k, c_p])
	var live := float(hb.tick_usec) / maxf(1.0, float(hb.ticks))
	hb.mode = &"idle"
	hb.place(vm.stable_anchor() + Vector3(-6.0, 0.0, 14.0), PI)
	# Best of three batches: the box is shared by several agents, a batch can lose the CPU for a while.
	var ridden := INF
	var middle := INF                       # (the ground asked under her two ends alone, as before 31 December: beside it, in the same run)
	var idle := INF
	for _b in 3:
		HorseBody.all_under = false
		hb.place(vm.stable_anchor() + Vector3(-6.0, 0.0, 14.0), PI)
		var t_m := Time.get_ticks_usec()
		for _i in 300:
			hb._step(hb.forward().rotated(Vector3.UP, 0.2), true, false, 1.0 / 60.0, true)
		middle = minf(middle, float(Time.get_ticks_usec() - t_m) / 300.0)
		HorseBody.all_under = true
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
	print("    live average %.1f us/tick over %d ticks (riding, calling, standing); ridden gallop %.1f us (asked under her two ends alone: %.1f); idle %.1f us" % [live, hb.ticks, ridden, middle, idle])
	var per := ridden
	_ok("PERF", "a ridden horse tick costs under 100 us in the valley, a standing one under 10 us", per < 100.0 and idle < 10.0, "ridden %.1f us, idle %.1f us, live average %.1f us" % [per, idle, live])
	var anim := INF
	for _b in 3:
		var t_a := Time.get_ticks_usec()
		for _i in 200:
			hb.rig.advance(1.0 / 60.0, true)
		anim = minf(anim, float(Time.get_ticks_usec() - t_a) / 200.0)
	_ok("PERF", "posing her whole body (37 joints, four legs solved to the ground) costs under 0.4 ms a tick", anim < 400.0, "%.0f us" % anim)
	var draws := 0
	for outfit: Array in [[], ["riding_tack"]]:
		draws = maxi(draws, CreatureLibrary.get_model("horse", outfit).skin_mesh().get_surface_count())
	var probe := HorseBody.new()
	vm.add_child(probe)
	probe.setup("bramble", vm.terrain, true)
	var mis := 0
	for c in probe.rig.get_children(true):
		if c is MeshInstance3D:
			mis += 1
	_ok("PERF", "the horse is one MeshInstance3D of one surface, with her tack or without (one draw call, plus its shadow)", draws == 1 and mis == 1 and probe.draw_meshes() == 1)
	probe.queue_free()
