extends SceneTree
## Step 1 Verification Suite: Swimming (`SwimController`) & `wet_cold` Needs (`NeedsSim`).
## Strictly multiplayer-ready (zero player singletons, zero raw RNG, bit-identical across runs).
## Run:
##   godot --headless --fixed-fps 60 --path game --script res://surfaces/tests/test_swim_and_needs.gd
## Exit code = number of failed checks (0 = PASS).

const S := 1.0 / 16.0

var _passed := 0
var _failed := 0
var _digest_items: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" - " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s%s" % [label, (" - " + detail) if detail != "" else ""])


func _rec(key: String, val: String) -> void:
	_digest_items.append("%s=%s" % [key, val])


func _clear_dir(abs_dir: String) -> void:
	if not DirAccess.dir_exists_absolute(abs_dir):
		return
	for fn: String in DirAccess.get_files_at(abs_dir):
		DirAccess.remove_absolute(abs_dir.path_join(fn))
	for sub: String in DirAccess.get_directories_at(abs_dir):
		_clear_dir(abs_dir.path_join(sub))
		DirAccess.remove_absolute(abs_dir.path_join(sub))


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	print("=== STEP 1: SWIMMING & WET_COLD NEEDS TESTS ===")

	_test_command_registration()
	await _test_swimming_physics_and_controls()
	_test_needs_sim_wet_cold()
	_test_two_player_isolation_and_persistence()
	_test_static_hygiene()

	var digest := RealmRng.hash_variant({"items": _digest_items})
	print("SWIM_AND_NEEDS_TESTS: passed=%d failed=%d digest=%s" % [_passed, _failed, digest])
	quit(0 if _failed == 0 else _failed)


# ------------------------------------------------------------------
# 1. Dynamic CommandOps registration (no BUILTIN clash)
# ------------------------------------------------------------------
func _test_command_registration() -> void:
	print("-- 1. CommandOps dynamic registration for &'swim' --")
	_check(not CommandOps.BUILTIN.has(&"swim"),
		"cmd.not_in_builtin", "CommandOps.BUILTIN stays canonical without &'swim'")

	var sc := SwimController.new()
	_check(CommandOps.has(&"swim") and CommandOps.route(&"swim") == CommandOps.Route.BUBBLE,
		"cmd.registered_bubble", "SwimController registers &'swim' on Route.BUBBLE")

	var slots := PlayerSlots.new()
	var bus := CommandBus.new(slots)
	slots.join(9001, 0, 0)
	var src := CommandSource.new(bus, 9001, 0)
	var ok_err := src.send(&"swim", {"vertical": -1.0})
	var int_err := src.send(&"swim", {"vertical": 0})
	var missing_err := src.send(&"swim", {})
	_check(ok_err == "" and int_err == "" and missing_err != "",
		"cmd.bus_validation", "float='%s' int='%s' missing='%s'" % [ok_err, int_err, missing_err])
	_rec("cmd_swim_route", str(CommandOps.route(&"swim")))
	sc = null


# ------------------------------------------------------------------
# 2. Live RigActor + WaterField / VoxelLiquid pond physics + PlayerController
# ------------------------------------------------------------------
func _test_swimming_physics_and_controls() -> void:
	print("-- 2. Live RigActor swimming physics, diving/surfacing, heavy armour, shore exit & PlayerController --")
	var scene := Node3D.new()
	root.add_child(scene)

	var sz := Vector3i(96, 64, 96)
	var pal := VoxelPalette.new(&"overworld")
	var vol := VoxelVolume.new()
	vol.create(sz)
	pal.apply_to(vol)
	var stone_id: int = pal.groups[&"stone"][0]
	var sand_id: int = pal.groups[&"sand"][0]
	var grass_id: int = pal.groups[&"grass"][0]

	# Pond basin (lakebed top at y=4 voxels = 0.25m), stepped sand bank, grassy dry shore (top at y=36 voxels = 2.25m).
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(sz.x - 1, 3, sz.z - 1), stone_id)
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(3, 44, sz.z - 1), stone_id)
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(sz.x - 1, 44, 3), stone_id)
	vol.fill_box(Vector3i(0, 0, sz.z - 4), Vector3i(sz.x - 1, 44, sz.z - 1), stone_id)
	for step_i in 5:
		var x0 := 52 + step_i * 6
		var y_top := 20 + step_i * 4
		vol.fill_box(Vector3i(x0, 4, 4), Vector3i(x0 + 5, y_top - 1, sz.z - 5), sand_id)
	vol.fill_box(Vector3i(82, 4, 4), Vector3i(sz.x - 1, 35, sz.z - 5), grass_id)

	for ch: Dictionary in vol.build_chunks(64, S, Vector3.ZERO, true):
		var faces: PackedVector3Array = ch.faces
		if not faces.is_empty():
			RigWorld.add_collision(scene, faces)

	var water_vox := 34.0
	var wf := SwimController.WaterField.new(Vector2i(sz.x, sz.z), S, Vector3.ZERO)
	wf.fill_rect(4, 4, 76, sz.z - 4, water_vox)
	var liq_mesh := wf.build_liquid_mesh(8)
	var surf_count := liq_mesh.get_surface_count() if liq_mesh != null else 0
	_check(liq_mesh != null and surf_count > 0,
		"swim.voxel_liquid_mesh", "surfaces=%d" % surf_count)

	var swim := SwimController.new(wf.query_world_y)
	var entered_log: Array[int] = []
	var exited_log: Array[int] = []
	var drowned_log: Array[int] = []
	swim.entered_water.connect(func(sl: int, _p: Vector3) -> void: entered_log.append(sl))
	swim.exited_water.connect(func(sl: int, _p: Vector3) -> void: exited_log.append(sl))
	swim.drowned.connect(func(sl: int) -> void: drowned_log.append(sl))

	var slots := PlayerSlots.new()
	var bus := CommandBus.new(slots)
	var mat := StandardMaterial3D.new()

	await physics_frame
	await physics_frame

	var bed_y := 4.0 * S
	var water_y := water_vox * S
	var target_float_y := water_y - SwimController.BODY_HEIGHT * SwimController.TARGET_FLOAT_FRAC

	# --- 2A. Slot 0 unarmoured swimmer enters pond -> floats near TARGET_FLOAT_FRAC ---
	var a0 := RigWorld.spawn_actor(scene, Vector3(28.0, 34.0, 48.0) * S, PI * 0.5, mat, mat, RigParts.villager(), &"", 5001)
	a0.standalone = false
	a0.slot = slots.join(a0.actor_id, 0, 0)
	a0.set_swim_controller(swim)
	bus.register_actor(a0.actor_id, a0.execute)
	var src0 := CommandSource.new(bus, a0.actor_id, 0)

	var t_idx := 1
	for _f in 120:
		bus.step(t_idx)
		t_idx += 1
		a0.tick(1.0 / 60.0)
		await physics_frame
	var float_y := a0.global_position.y
	var st_float := swim.state_of(0)
	_check(bool(st_float["swimming"]) and a0.is_swimming and a0.in_water
		and absf(float_y - target_float_y) < 0.15 and float_y > bed_y + 0.60
		and not bool(st_float["head_under"]) and float(st_float["breath"]) >= 99.9
		and (0 in entered_log),
		"swim.buoyancy_float",
		"feet=%.3fm target=%.3fm bed=%.3fm water=%.3fm breath=%.1f" % [
			float_y, target_float_y, bed_y, water_y, float(st_float["breath"])])
	_rec("swim_float_y_mm", str(int(round(float_y * 1000.0))))

	# --- 2B. Dive drains breath (head_under = true), surface recovers breath to 100.0 ---
	src0.send(&"swim", {"vertical": -1.0})
	for _f in 110:
		bus.step(t_idx)
		t_idx += 1
		a0.tick(1.0 / 60.0)
		await physics_frame
	var dive_y := a0.global_position.y
	var st_dive := swim.state_of(0)
	var breath_dive := float(st_dive["breath"])
	_check(dive_y < float_y - 0.35 and bool(st_dive["head_under"]) and breath_dive < 90.0 and breath_dive > 0.0,
		"swim.dive_drains_breath",
		"dive_y=%.3fm breath=%.1f head_under=%s" % [dive_y, breath_dive, st_dive["head_under"]])
	_rec("swim_dive_breath_c", str(int(round(breath_dive * 100.0))))

	src0.send(&"swim", {"vertical": 1.0})
	for _f in 140:
		bus.step(t_idx)
		t_idx += 1
		a0.tick(1.0 / 60.0)
		await physics_frame
	var surf_y := a0.global_position.y
	var st_surf := swim.state_of(0)
	var breath_surf := float(st_surf["breath"])
	_check(surf_y > dive_y + 0.30 and not bool(st_surf["head_under"]) and absf(breath_surf - SwimController.MAX_BREATH) < 0.01,
		"swim.surface_recovers_breath_100",
		"surf_y=%.3fm breath=%.1f head_under=%s" % [surf_y, breath_surf, st_surf["head_under"]])
	_rec("swim_surf_breath_c", str(int(round(breath_surf * 100.0))))

	# --- 2C. Clean shore exit without falls or getting stuck ---
	src0.send(&"swim", {"vertical": 0.4})
	src0.send(&"move", {"dir": Vector3(1.0, 0.0, 0.0)})
	src0.send(&"look", {"yaw": PI * 0.5, "pitch": 0.0})
	var falls := 0
	for _f in 360:
		if a0.global_position.x > 85.0 * S and a0.is_on_floor():
			break
		bus.step(t_idx)
		t_idx += 1
		a0.tick(1.0 / 60.0)
		if a0.global_position.y < 1.0 * S:
			falls += 1
		await physics_frame
	src0.send(&"move", {"dir": Vector3.ZERO})
	src0.send(&"swim", {"vertical": 0.0})
	for _f in 20:
		bus.step(t_idx)
		t_idx += 1
		a0.tick(1.0 / 60.0)
		await physics_frame
	var st_exit := swim.state_of(0)
	_check(a0.global_position.x >= 80.0 * S and not bool(st_exit["in_water"]) and not a0.is_swimming
		and a0.is_on_floor() and absf(a0.global_position.y - 36.0 * S) < 0.2 and falls == 0 and (0 in exited_log),
		"swim.shore_exit_clean",
		"x=%.2fm y=%.2fm on_floor=%s falls=%d" % [a0.global_position.x, a0.global_position.y, a0.is_on_floor(), falls])
	_rec("swim_slot0_digest", swim.slot_digest(0))

	# --- 2D. PlayerController vertical swim forwarding (Jump=up, Crouch=down) + dry-land zero-leak ---
	var a_pc := RigWorld.spawn_actor(scene, Vector3(24.0, 34.0, 36.0) * S, 0.0, mat, mat, RigParts.villager(), &"", 5010)
	a_pc.standalone = false
	var pc_slot := slots.join(a_pc.actor_id, 0, 4)
	a_pc.slot = pc_slot
	a_pc.set_swim_controller(swim)
	bus.register_actor(a_pc.actor_id, a_pc.execute)
	var pc := PlayerController.new()
	pc.cameras = false
	pc.hosted = true
	scene.add_child(pc)
	pc.attach(a_pc, bus, pc_slot)

	# Float to equilibrium first
	for _f in 90:
		pc.poll(1.0 / 60.0)
		bus.step(t_idx)
		t_idx += 1
		a_pc.tick(1.0 / 60.0)
		await physics_frame
	var pc_float_y := a_pc.global_position.y

	# Hold Crouch -> dives via &"swim" {vertical: -1.0} without land-crouching
	Input.action_press(&"crouch")
	for _f in 70:
		pc.poll(1.0 / 60.0)
		bus.step(t_idx)
		t_idx += 1
		a_pc.tick(1.0 / 60.0)
		await physics_frame
	Input.action_release(&"crouch")
	var pc_dive_y := a_pc.global_position.y
	var pc_dive_v := a_pc.swim_vertical
	var pc_crouched_in_water := a_pc.crouched

	# Hold Jump -> surfaces via &"swim" {vertical: +1.0}
	Input.action_press(&"jump")
	for _f in 70:
		pc.poll(1.0 / 60.0)
		bus.step(t_idx)
		t_idx += 1
		a_pc.tick(1.0 / 60.0)
		await physics_frame
	Input.action_release(&"jump")
	var pc_surf_y := a_pc.global_position.y
	var pc_surf_v := a_pc.swim_vertical

	# Release both -> returns swim_vertical to 0.0
	pc.poll(1.0 / 60.0)
	bus.step(t_idx)
	t_idx += 1
	a_pc.tick(1.0 / 60.0)
	await physics_frame
	_check(pc_dive_v <= -0.99 and not pc_crouched_in_water and pc_dive_y < pc_float_y - 0.25
		and pc_surf_v >= 0.99 and pc_surf_y > pc_dive_y + 0.25 and absf(a_pc.swim_vertical) < 0.01,
		"swim.player_controller_vertical_cmds",
		"float=%.2fm dive=%.2fm(v=%.1f,crouch=%s) surf=%.2fm(v=%.1f) idle_v=%.1f" % [
			pc_float_y, pc_dive_y, pc_dive_v, pc_crouched_in_water, pc_surf_y, pc_surf_v, a_pc.swim_vertical])

	# Direct local RigActor.command(&"swim", ...) + clean set_swim_controller(null) detach
	a_pc.command(&"swim", {"vertical": -0.75})
	var local_cmd_ok := absf(a_pc.swim_vertical - (-0.75)) < 0.001
	a_pc.set_swim_controller(null)
	_check(local_cmd_ok and a_pc.swim_controller == null and not a_pc.is_swimming and not a_pc.in_water
		and absf(a_pc.swim_vertical) < 0.001 and absf(a_pc.floor_snap_length - RigActor.FLOOR_SNAP_LEN) < 0.001,
		"swim.local_command_and_detach_reset")
	a_pc.set_swim_controller(swim)

	# Dry-land PlayerController without SwimController must NEVER emit &'swim' and must crouch normally.
	var a_dry := RigWorld.spawn_actor(scene, Vector3(88.0, 36.5, 48.0) * S, 0.0, mat, mat, RigParts.villager(), &"", 5011)
	a_dry.standalone = false
	var dry_slot := slots.join(a_dry.actor_id, 0, 5)
	a_dry.slot = dry_slot
	bus.register_actor(a_dry.actor_id, a_dry.execute)
	var dry_swim_cmds := 0
	a_dry.executed.connect(func(c: GameCommand) -> void:
		if c.op == &"swim":
			dry_swim_cmds += 1
	)
	var pc_dry := PlayerController.new()
	pc_dry.cameras = false
	pc_dry.hosted = true
	scene.add_child(pc_dry)
	pc_dry.attach(a_dry, bus, dry_slot)
	Input.action_press(&"crouch")
	for _f in 10:
		pc_dry.poll(1.0 / 60.0)
		bus.step(t_idx)
		t_idx += 1
		a_dry.tick(1.0 / 60.0)
		await physics_frame
	Input.action_release(&"crouch")
	_check(dry_swim_cmds == 0 and a_dry.crouched and not a_dry.is_swimming,
		"swim.dry_land_zero_swim_cmds", "swim_cmds=%d crouched=%s" % [dry_swim_cmds, a_dry.crouched])

	# --- 2E. Heavy armour (> 15 kg) reduces buoyancy & sinks vs 15 kg threshold ---
	var a_heavy := RigWorld.spawn_actor(scene, Vector3(28.0, 34.0, 64.0) * S, 0.0, mat, mat, RigParts.villager(), &"", 5003)
	a_heavy.standalone = false
	a_heavy.slot = slots.join(a_heavy.actor_id, 0, 2)
	a_heavy.set_swim_controller(swim)
	_check(swim.set_armour_mass(2, 25.0), "swim.set_armour_mass_valid")
	bus.register_actor(a_heavy.actor_id, a_heavy.execute)
	var src_h := CommandSource.new(bus, a_heavy.actor_id, 2)
	for _f in 120:
		bus.step(t_idx)
		t_idx += 1
		a_heavy.tick(1.0 / 60.0)
		await physics_frame
	var heavy_idle_y := a_heavy.global_position.y
	src_h.send(&"swim", {"vertical": 1.0})
	for _f in 90:
		bus.step(t_idx)
		t_idx += 1
		a_heavy.tick(1.0 / 60.0)
		await physics_frame
	var heavy_surf_y := a_heavy.global_position.y
	var st_heavy := swim.state_of(2)
	_check(heavy_idle_y < bed_y + 0.35 and heavy_surf_y < bed_y + 0.45 and bool(st_heavy["head_under"]),
		"swim.heavy_armour_sinks",
		"idle_y=%.3fm surf_try_y=%.3fm bed=%.3fm head_under=%s" % [heavy_idle_y, heavy_surf_y, bed_y, st_heavy["head_under"]])
	_rec("swim_heavy_y_mm", str(int(round(heavy_idle_y * 1000.0))))

	# Prolonged submersion under heavy armour drains breath to 0 and emits drowned signal once
	for _f in 300:
		a_heavy.tick(1.0 / 60.0)
		await physics_frame
	var st_drowned := swim.state_of(2)
	_check(float(st_drowned["breath"]) == 0.0 and bool(st_drowned["drowned"]) and drowned_log.count(2) == 1,
		"swim.drowned_signal_once_at_zero_breath",
		"breath=%.1f drowned=%s signals=%d" % [float(st_drowned["breath"]), st_drowned["drowned"], drowned_log.count(2)])

	# Boundary check: 15.0 kg (not > 15 kg) still floats cleanly!
	var a_thresh := RigWorld.spawn_actor(scene, Vector3(28.0, 34.0, 74.0) * S, 0.0, mat, mat, RigParts.villager(), &"", 5012)
	a_thresh.standalone = false
	a_thresh.slot = slots.join(a_thresh.actor_id, 0, 6)
	a_thresh.set_swim_controller(swim)
	swim.set_armour_mass(6, 15.0)
	for _f in 120:
		a_thresh.tick(1.0 / 60.0)
		await physics_frame
	_check(a_thresh.global_position.y > bed_y + 0.60 and not bool(swim.state_of(6)["head_under"]),
		"swim.armour_15kg_boundary_floats", "feet_y=%.3fm" % a_thresh.global_position.y)

	# --- 2F. NPC (slot=-1, actor_id=1) isolation from Player Slot 1 ---
	var a_p1 := RigWorld.spawn_actor(scene, Vector3(28.0, 34.0, 26.0) * S, 0.0, mat, mat, RigParts.villager(), &"", 5004)
	a_p1.standalone = false
	a_p1.slot = slots.join(a_p1.actor_id, 0, 1)
	a_p1.set_swim_controller(swim)
	var a_npc := RigWorld.spawn_actor(scene, Vector3(88.0, 36.5, 60.0) * S, 0.0, mat, mat, RigParts.villager(), &"", 1)
	a_npc.standalone = false
	a_npc.slot = -1
	a_npc.set_swim_controller(swim)
	for _f in 30:
		a_p1.tick(1.0 / 60.0)
		a_npc.tick(1.0 / 60.0)
		await physics_frame
	var st_p1_iso := swim.state_of(1)
	var npc_st := swim.npc_state_of(1)
	_check(bool(st_p1_iso["in_water"]) and int(st_p1_iso["exit_count"]) == 0
		and not npc_st.is_empty() and not bool(npc_st["in_water"])
		and not (-2 in swim.slot_ids()),
		"swim.npc_disjoint_key_isolation",
		"p1_in_water=%s npc_in_water=%s player_slots=%s" % [st_p1_iso["in_water"], npc_st.get("in_water"), str(swim.slot_ids())])

	# --- 2G. Negative Control: swim.enabled = false sinks actor straight to lakebed ---
	var swim_off := SwimController.new(wf.query_world_y)
	swim_off.enabled = false
	var a_neg := RigWorld.spawn_actor(scene, Vector3(28.0, 34.0, 16.0) * S, 0.0, mat, mat, RigParts.villager(), &"", 5002)
	a_neg.standalone = false
	a_neg.slot = slots.join(a_neg.actor_id, 0, 3)
	a_neg.set_swim_controller(swim_off)
	for _f in 120:
		a_neg.tick(1.0 / 60.0)
		await physics_frame
	var neg_y := a_neg.global_position.y
	var st_neg := swim_off.state_of(3)
	_check(not bool(st_neg["swimming"]) and not a_neg.is_swimming and absf(neg_y - bed_y) < 0.15 and bool(st_neg["head_under"]),
		"swim.negative_control_disabled_sinks",
		"feet_y=%.3fm bed_y=%.3fm swimming=%s head_under=%s" % [neg_y, bed_y, st_neg["swimming"], st_neg["head_under"]])
	_rec("swim_neg_y_mm", str(int(round(neg_y * 1000.0))))

	scene.queue_free()
	await physics_frame
	await physics_frame


# ------------------------------------------------------------------
# 3. NeedsSim wet_cold cycle + hearth recovery + edge cases + MODE_OFF negative control
# ------------------------------------------------------------------
func _test_needs_sim_wet_cold() -> void:
	print("-- 3. NeedsSim wet_cold exposure, stamina debuff, shiver barks, hearth warming & MODE_OFF --")
	var needs := NeedsSim.new(NeedsSim.MODE_WET_COLD)
	var barks: Array = []
	needs.bark_emitted.connect(func(sl: int, kind: StringName, txt: String) -> void:
		barks.append([sl, kind, txt])
	)

	# Drive cold swimming exposure until full hypothermia so stamina_regen_mult hits 0.45 floor!
	for _i in 120:
		needs.tick_slot(0, 0.1, {
			"in_water": true, "submersion": 0.9, "ambient_temp_c": 2.0, "wind_chill": 0.6,
		})
	var chilled := needs.state_of(0)
	_check(float(chilled["wetness"]) >= 99.9 and float(chilled["cold"]) >= 99.9
		and absf(float(chilled["stamina_regen_mult"]) - 0.45) < 0.001
		and absf(float(chilled["body_temp_c"]) - 32.0) < 0.01
		and bool(chilled["shivering"]) and bool(chilled["hypothermia_downed"])
		and barks.size() >= 2 and barks[0][1] == &"shiver" and barks[0][2] == NeedsSim.SHIVER_BARKS[0],
		"needs.swim_chill_and_barks",
		"wet=%.1f cold=%.1f stam=%.2f temp=%.1fC barks=%d" % [
			float(chilled["wetness"]), float(chilled["cold"]), float(chilled["stamina_regen_mult"]),
			float(chilled["body_temp_c"]), barks.size()])
	_rec("needs_chilled_digest", needs.slot_digest(0))

	# Warm & dry near an active hearth -> wetness & cold return cleanly to 0.0!
	for _i in 80:
		needs.tick_slot(0, 0.1, {
			"in_water": false, "near_hearth": true, "hearth_strength": 1.2, "ambient_temp_c": 18.0,
		})
	var warmed := needs.state_of(0)
	_check(float(warmed["wetness"]) == 0.0 and float(warmed["cold"]) == 0.0
		and absf(float(warmed["stamina_regen_mult"]) - 1.0) < 0.0001
		and absf(float(warmed["body_temp_c"]) - 37.0) < 0.001
		and not bool(warmed["shivering"]) and not bool(warmed["hypothermia_downed"]),
		"needs.hearth_dries_and_warms_to_zero",
		"wet=%.1f cold=%.1f stam=%.2f" % [float(warmed["wetness"]), float(warmed["cold"]), float(warmed["stamina_regen_mult"])])
	_rec("needs_warmed_digest", needs.slot_digest(0))

	# Bridge helper tick_from_swim integrates SwimController state cleanly
	var sw_bridge := SwimController.new(func(_p: Vector3) -> float: return 2.0)
	var snap_wet := sw_bridge.to_dict(0)
	snap_wet["in_water"] = true
	snap_wet["submersion"] = 0.85
	sw_bridge.from_dict(0, snap_wet)
	var n_bridge := NeedsSim.new(NeedsSim.MODE_WET_COLD)
	for _i in 30:
		n_bridge.tick_from_swim(0, 0.1, sw_bridge, {"ambient_temp_c": 5.0})
	_check(float(n_bridge.state_of(0)["wetness"]) > 80.0 and float(n_bridge.state_of(0)["cold"]) > 20.0,
		"needs.tick_from_swim_bridge",
		"wet=%.1f cold=%.1f" % [float(n_bridge.state_of(0)["wetness"]), float(n_bridge.state_of(0)["cold"])])
	_check(n_bridge.warm_and_dry(0) and float(n_bridge.state_of(0)["wetness"]) == 0.0 and float(n_bridge.state_of(0)["cold"]) == 0.0,
		"needs.warm_and_dry_instant")

	# Edge case A: warm summer rain (28C) wets without cold/hypothermia
	var n_warm := NeedsSim.new(NeedsSim.MODE_WET_COLD)
	for _i in 200:
		n_warm.tick_slot(0, 0.1, {"in_water": false, "rain": 0.8, "ambient_temp_c": 28.0})
	var st_warm := n_warm.state_of(0)
	_check(float(st_warm["wetness"]) > 80.0 and float(st_warm["cold"]) == 0.0 and not bool(st_warm["hypothermia_downed"]),
		"needs.warm_rain_no_hypothermia", "wet=%.1f cold=%.1f" % [float(st_warm["wetness"]), float(st_warm["cold"])])

	# Edge case B: zero-strength hearth at -20C does NOT block cold
	var n_zero := NeedsSim.new(NeedsSim.MODE_WET_COLD)
	for _i in 50:
		n_zero.tick_slot(0, 0.1, {"in_water": false, "near_hearth": true, "hearth_strength": 0.0, "ambient_temp_c": -20.0})
	_check(float(n_zero.state_of(0)["cold"]) > 50.0,
		"needs.zero_strength_hearth_no_warmth", "cold=%.1f" % float(n_zero.state_of(0)["cold"]))

	# Edge case C: switching to MODE_OFF resets slot state cleanly including shiver_count
	needs.set_mode(NeedsSim.MODE_OFF)
	_check(int(needs.state_of(0)["shiver_count"]) == 0 and float(needs.state_of(0)["cold"]) == 0.0,
		"needs.set_mode_off_resets")

	# Negative control: MODE_OFF keeps wetness==0, cold==0, stam_mult==1.0, barks==0 under icy water!
	var needs_off := NeedsSim.new(NeedsSim.MODE_OFF)
	var off_barks := 0
	needs_off.bark_emitted.connect(func(_s: int, _k: StringName, _t: String) -> void: off_barks += 1)
	for _i in 120:
		needs_off.tick_slot(0, 0.1, {"in_water": true, "submersion": 1.0, "ambient_temp_c": -5.0, "wind_chill": 1.0})
	var st_off := needs_off.state_of(0)
	_check(float(st_off["wetness"]) == 0.0 and float(st_off["cold"]) == 0.0
		and float(st_off["stamina_regen_mult"]) == 1.0 and off_barks == 0,
		"needs.negative_control_mode_off",
		"wet=%.1f cold=%.1f stam=%.2f barks=%d" % [float(st_off["wetness"]), float(st_off["cold"]), float(st_off["stamina_regen_mult"]), off_barks])
	_rec("needs_off_digest", needs_off.slot_digest(0))


# ------------------------------------------------------------------
# 4. 2-Player isolation, invalid slot rejection, to_dict/from_dict, GameSession PLYR & corrupt rejection
# ------------------------------------------------------------------
func _test_two_player_isolation_and_persistence() -> void:
	print("-- 4. 2-Player isolation, invalid slots, to_dict/from_dict, PLYR save/load & corrupt rejection --")
	var swim := SwimController.new()
	var needs := NeedsSim.new(NeedsSim.MODE_WET_COLD)
	swim.register_slot(0)
	swim.register_slot(1)
	needs.register_slot(0)
	needs.register_slot(1)

	var p1_swim_before := swim.slot_digest(1)
	var p1_needs_before := needs.slot_digest(1)

	# Heavily mutate Slot 0 in BOTH SwimController and NeedsSim
	swim.set_armour_mass(0, 22.5)
	var s0_snap := swim.to_dict(0)
	s0_snap["in_water"] = true
	s0_snap["swimming"] = true
	s0_snap["submersion"] = 0.82
	s0_snap["head_under"] = true
	s0_snap["water_y"] = 2.125
	s0_snap["breath"] = 41.5
	s0_snap["enter_count"] = 3
	s0_snap["exit_count"] = 2
	s0_snap["min_y_in_water"] = 0.5
	s0_snap["max_y_in_water"] = 1.75
	_check(bool(swim.from_dict(0, s0_snap)["ok"]), "iso.swim_slot0_populated")

	for _i in 65:
		needs.tick_slot(0, 0.1, {"in_water": true, "submersion": 0.9, "ambient_temp_c": 3.0})

	_check(swim.slot_digest(1) == p1_swim_before and needs.slot_digest(1) == p1_needs_before
		and float(swim.state_of(1)["armour_mass_kg"]) == 0.0 and float(swim.state_of(1)["breath"]) == 100.0
		and float(needs.state_of(1)["wetness"]) == 0.0 and float(needs.state_of(1)["cold"]) == 0.0,
		"iso.slot0_mutations_never_touch_slot1")

	# Reverse isolation: mutate Slot 1 -> Slot 0 stays untouched
	var p0_swim_mid := swim.slot_digest(0)
	var p0_needs_mid := needs.slot_digest(0)
	swim.set_armour_mass(1, 12.0)
	for _i in 25:
		needs.tick_slot(1, 0.1, {"in_water": false, "rain": 0.9, "ambient_temp_c": 9.0})
	_check(swim.slot_digest(0) == p0_swim_mid and needs.slot_digest(0) == p0_needs_mid
		and swim.slot_digest(0) != swim.slot_digest(1) and needs.slot_digest(0) != needs.slot_digest(1),
		"iso.slot1_mutations_never_touch_slot0")

	# Invalid slot rejection (negative & >= SaveGame.SHARED_SECTION)
	var bad_slots := [-1, -42, SaveGame.SHARED_SECTION, 999]
	var bad_slot_rejected := true
	for bs: int in bad_slots:
		if swim.register_slot(bs) or swim.set_armour_mass(bs, 10.0) or not swim.ensure_slot(bs).is_empty() \
				or not swim.state_of(bs).is_empty() or not swim.to_dict(bs).is_empty() \
				or bool(swim.from_dict(bs, s0_snap)["ok"]) or swim.slot_digest(bs) != "":
			bad_slot_rejected = false
		if needs.register_slot(bs) or not needs.ensure_slot(bs).is_empty() \
				or not needs.state_of(bs).is_empty() or not needs.tick_slot(bs, 0.1, {"in_water": true}).is_empty() \
				or needs.warm_and_dry(bs) or not needs.to_dict(bs).is_empty() \
				or bool(needs.from_dict(bs, needs.to_dict(0))["ok"]) or needs.slot_digest(bs) != "":
			bad_slot_rejected = false
	_check(bad_slot_rejected and swim.slot_ids() == [0, 1] and needs.slot_ids() == [0, 1],
		"iso.invalid_slots_rejected", "slots=%s" % str(swim.slot_ids()))

	# Canonical JSON round-trip via RealmRng (verifying 0 Inf/NaN in payloads for both wet & dry slots!)
	var swim_rt := SwimController.new()
	var needs_rt := NeedsSim.new(NeedsSim.MODE_WET_COLD)
	var rt_ok := true
	for sl: int in [0, 1]:
		var sw_json := RealmRng.canonical_json_checked(swim.to_dict(sl))
		var nd_json := RealmRng.canonical_json_checked(needs.to_dict(sl))
		if not bool(sw_json["ok"]) or not bool(nd_json["ok"]):
			rt_ok = false
			break
		var sw_dec := RealmRng.parse_json_safe(String(sw_json["text"]))
		var nd_dec := RealmRng.parse_json_safe(String(nd_json["text"]))
		if not bool(sw_dec["ok"]) or not bool(nd_dec["ok"]):
			rt_ok = false
			break
		var r1 := swim_rt.from_dict(sl, sw_dec["value"])
		var r2 := needs_rt.from_dict(sl, nd_dec["value"])
		if not bool(r1["ok"]) or not bool(r2["ok"]):
			rt_ok = false
			break
	_check(rt_ok and swim_rt.state_digest() == swim.state_digest() and needs_rt.state_digest() == needs.state_digest()
		and swim_rt.state_hash() == swim.state_hash() and needs_rt.state_hash() == needs.state_hash(),
		"persist.canonical_json_roundtrip_identical",
		"swim=%s needs=%s" % [swim_rt.state_digest().substr(0, 12), needs_rt.state_digest().substr(0, 12)])
	_rec("rt_swim_state_digest", swim_rt.state_digest())
	_rec("rt_needs_state_digest", needs_rt.state_digest())

	# End-to-end GameSession + SaveGame Format-3 PLYR chunk save & load!
	var scratch_dir := ProjectSettings.globalize_path("user://step1_swim_needs_tmp")
	_clear_dir(scratch_dir)
	DirAccess.make_dir_recursive_absolute(scratch_dir)
	var save_path := scratch_dir.path_join("swim_needs_plyr.rlmsav")

	var sess_a := GameSession.new(20261213, "step1-swim-test", false)
	sess_a.register_subsystem("swim", swim)
	sess_a.register_subsystem("needs", needs)
	sess_a.join_slot(1001, 0, 0)
	sess_a.join_slot(1002, 0, 1)
	var save_res := sess_a.save_to_file(save_path, {"keep_backup": false})

	var swim_loaded := SwimController.new()
	var needs_loaded := NeedsSim.new(NeedsSim.MODE_WET_COLD)
	var sess_b := GameSession.new(0, "", false)
	sess_b.register_subsystem("swim", swim_loaded)
	sess_b.register_subsystem("needs", needs_loaded)
	var load_res := sess_b.load_from_file(save_path, {"load_chronicle": false})
	_check(bool(save_res["ok"]) and bool(load_res["ok"])
		and swim_loaded.state_digest() == swim.state_digest()
		and needs_loaded.state_digest() == needs.state_digest(),
		"persist.game_session_plyr_roundtrip",
		"save_ok=%s load_ok=%s" % [save_res.get("ok"), load_res.get("ok")])
	_clear_dir(scratch_dir)

	# Corrupt snapshot rejection + transactional immutability!
	var good_swim_digest := swim.slot_digest(0)
	var good_needs_digest := needs.slot_digest(0)

	var base_sw := swim.to_dict(0)
	var bad_swim_snaps: Array = [
		null,
		"not_a_dict",
		{},
		{"schema_version": 2},
		{"schema_version": true},
		_patched(base_sw, {"breath": NAN}),
		_patched(base_sw, {"breath": INF}),
		_patched(base_sw, {"breath": -5.0}),
		_patched(base_sw, {"breath": 150.0}),
		_patched(base_sw, {"max_breath": 0.0}),
		_patched(base_sw, {"submersion": -0.1}),
		_patched(base_sw, {"submersion": 3.5}),
		_patched(base_sw, {"armour_mass_kg": -1.0}),
		_patched(base_sw, {"armour_mass_kg": true}),
		_patched(base_sw, {"enter_count": -1}),
		_patched(base_sw, {"in_water": 1}),
		_patched(base_sw, {"water_y": INF}),
		_patched(base_sw, {"min_y_in_water": 5.0, "max_y_in_water": 1.0}),
	]
	var sw_corrupt_all_rejected := true
	for i in bad_swim_snaps.size():
		var r := swim.from_dict(0, bad_swim_snaps[i])
		if bool(r["ok"]):
			sw_corrupt_all_rejected = false
			printerr("    corrupt swim snap #%d unexpectedly accepted!" % i)
	_check(sw_corrupt_all_rejected and swim.slot_digest(0) == good_swim_digest,
		"persist.swim_corrupt_rejected_transactionally", "cases=%d" % bad_swim_snaps.size())

	var base_nd := needs.to_dict(0)
	var bad_needs_snaps: Array = [
		null,
		123,
		{},
		{"schema_version": 99, "wetness": 0.0, "cold": 0.0},
		{"schema_version": "1", "wetness": 0.0, "cold": 0.0},
		_patched(base_nd, {"mode": "lava"}),
		_patched(base_nd, {"wetness": NAN}),
		_patched(base_nd, {"wetness": -1.0}),
		_patched(base_nd, {"wetness": 101.0}),
		_patched(base_nd, {"cold": INF}),
		_patched(base_nd, {"cold": -0.5}),
		_patched(base_nd, {"cold": 120.0}),
		_patched(base_nd, {"stamina_regen_mult": 0.2}),
		_patched(base_nd, {"stamina_regen_mult": 1.5}),
		_patched(base_nd, {"body_temp_c": 10.0}),
		_patched(base_nd, {"shiver_count": -2}),
		_patched(base_nd, {"shiver_count": true}),
		_patched(base_nd, {"shiver_cooldown": -1.0}),
		_patched(base_nd, {"shivering": "yes"}),
		_patched(base_nd, {"last_bark": 42}),
	]
	var nd_corrupt_all_rejected := true
	for i in bad_needs_snaps.size():
		var r := needs.from_dict(0, bad_needs_snaps[i])
		if bool(r["ok"]):
			nd_corrupt_all_rejected = false
			printerr("    corrupt needs snap #%d unexpectedly accepted!" % i)
	_check(nd_corrupt_all_rejected and needs.slot_digest(0) == good_needs_digest,
		"persist.needs_corrupt_rejected_transactionally", "cases=%d" % bad_needs_snaps.size())


static func _patched(base: Dictionary, patch: Dictionary) -> Dictionary:
	var out := base.duplicate(true)
	for k in patch.keys():
		out[k] = patch[k]
	return out


# ------------------------------------------------------------------
# 5. Static hygiene: 0 player singletons, 0 raw RNG, 0 var_to_bytes
# ------------------------------------------------------------------
func _test_static_hygiene() -> void:
	print("-- 5. Static hygiene (0 player singletons, 0 raw RNG, 0 var_to_bytes) --")
	var singleton_patterns := [
		r'static var (the_)?player ',
		r'static var (local_)?(player|controller)s?\s*[:=]',
		r'static var player_\w+',
		r'/root/(Player|player)',
		r'get_node(_or_null)?\("(%|\.\./)*Player"\)',
		r'get_first_node_in_group\(&?"player"\)',
		r'add_to_group\(&?"player"\)',
		r'PlayerController\.(instance|current|singleton)',
		r'Engine\.(register|get)_singleton\(&?"Player',
		r'\b(is_local_player|local_player)\b',
	]
	var sing_rxs: Array[RegEx] = []
	for p: String in singleton_patterns:
		var r := RegEx.new()
		r.compile(p)
		sing_rxs.append(r)

	var raw_rng_rx := RegEx.new()
	raw_rng_rx.compile(r'\b(randf|randi|randf_range|randi_range|randomize|RandomNumberGenerator)\b')
	var vtb_rx := RegEx.new()
	vtb_rx.compile(r'\b(var_to_bytes|bytes_to_var|store_var|get_var)\s*\(')

	var surface_files := [
		"res://surfaces/swim_controller.gd",
		"res://surfaces/needs_sim.gd",
	]
	var actor_files := [
		"res://actors/player/rig_actor.gd",
		"res://actors/player/player_controller.gd",
	]

	var sing_hits := 0
	var rng_hits := 0
	var vtb_hits := 0
	for fp: String in surface_files:
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for i in lines.size():
			var line := lines[i]
			if line.strip_edges().begins_with("#"):
				continue
			for r: RegEx in sing_rxs:
				if r.search(line):
					printerr("  HYGIENE SINGLETON %s:%d: %s" % [fp, i + 1, line.strip_edges()])
					sing_hits += 1
			if raw_rng_rx.search(line):
				printerr("  HYGIENE RAW_RNG %s:%d: %s" % [fp, i + 1, line.strip_edges()])
				rng_hits += 1
			if vtb_rx.search(line):
				printerr("  HYGIENE VAR_TO_BYTES %s:%d: %s" % [fp, i + 1, line.strip_edges()])
				vtb_hits += 1

	for fp: String in actor_files:
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for i in lines.size():
			var line := lines[i]
			if line.strip_edges().begins_with("#"):
				continue
			for r: RegEx in sing_rxs:
				if r.search(line):
					printerr("  HYGIENE ACTOR SINGLETON %s:%d: %s" % [fp, i + 1, line.strip_edges()])
					sing_hits += 1

	_check(sing_hits == 0, "hygiene.zero_player_singletons", "hits=%d" % sing_hits)
	_check(rng_hits == 0, "hygiene.zero_raw_rng_in_surfaces", "hits=%d" % rng_hits)
	_check(vtb_hits == 0, "hygiene.zero_var_to_bytes_in_surfaces", "hits=%d" % vtb_hits)
