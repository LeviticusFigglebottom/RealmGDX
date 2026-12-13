extends SceneTree
## Integrated Headless Gate Suite — Dungeon Scene Polish, Backlog Fixes & M5 Integration
## (docs/BACKLOG.md lines 9, 12, 16; strictly inside game/scenes/dungeon/).
##
## Run TWICE and assert 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   Godot --headless --path game --script res://scenes/dungeon/tests/test_dungeon_polish_integrated.gd
## Exit code = number of failed checks (0 = PASS).

const DT := 1.0 / 60.0
const S := 1.0 / 16.0
const DungeonSceneT := preload("res://scenes/dungeon/dungeon.gd")

var checks: Array = []


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, msg: String) -> void:
	checks.append({"ok": ok, "msg": msg})
	print(("  [PASS] " if ok else "  [FAIL] ") + msg)


func _frames(n: int = 2) -> void:
	for _i in n:
		await physics_frame
	await process_frame


func _make_test_actor(parent: Node3D, pos: Vector3, yaw: float, actor_id: int, slot: int, mat: Material, glow: Material) -> RigActor:
	var a := RigWorld.spawn_actor(parent, pos, yaw, mat, glow, RigParts.villager(RigWorld.look(slot)), &"blade", actor_id)
	a.slot = slot
	a.step_over = true
	a.standalone = false
	return a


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
	print("=== DUNGEON SCENE POLISH, BACKLOG & M5 INTEGRATED GATE SUITE ===")
	var t0 := Time.get_ticks_msec()
	var digest_ctx := HashingContext.new()
	digest_ctx.start(HashingContext.HASH_SHA256)

	# =========================================================================
	# Gate P1: DungeonSceneConfig Parameterization (docs/BACKLOG.md line 9)
	# =========================================================================
	print("-- Gate P1: DungeonSceneConfig Parameterization (FY, GALLERY_Y, Sun/Chapel Angles, Era Palette) --")
	var cfg_ref := DungeonSceneConfig.reference_default()
	cfg_ref.include_set_pieces = false
	var cfg_alt := DungeonSceneConfig.reference_default()
	cfg_alt.config_id = &"custom_elevated_crypt"
	cfg_alt.include_set_pieces = false
	cfg_alt.floor_y = 56
	cfg_alt.gallery_y = 132
	cfg_alt.sun_light_dir = Vector3(-0.28, -1.0, -0.22)
	cfg_alt.sun_energy = 13.5
	cfg_alt.chapel_light_dir = Vector3(0.32, -1.0, -0.24)
	cfg_alt.chapel_light_energy = 9.0
	cfg_alt.apply_era_palette(&"clan_crypt", &"cult_sanctum")

	# Export / import round-trip check
	var exported := cfg_alt.export_config_dict()
	var reimported := DungeonSceneConfig.import_config_dict(exported)
	check(cfg_ref.config_fingerprint() != cfg_alt.config_fingerprint()
		and cfg_alt.config_fingerprint() == reimported.config_fingerprint()
		and reimported.floor_y == 56 and reimported.gallery_y == 132,
		"P1.1 DungeonSceneConfig export/import round-trip & distinct fingerprints (%s vs %s)" % [
			cfg_ref.config_fingerprint(), cfg_alt.config_fingerprint()])

	# Instantiate TWO live dungeon.gd scenes with ref vs alt config and verify BOTH voxel geometry & lighting transform!
	var d_ref := DungeonSceneT.new()
	d_ref.use_disk_cache = false
	d_ref.apply_scene_config(cfg_ref)
	root.add_child(d_ref)
	await _frames(2)

	var d_alt := DungeonSceneT.new()
	d_alt.use_disk_cache = false
	d_alt.apply_scene_config(cfg_alt)
	root.add_child(d_alt)
	await _frames(2)

	# Measure real voxel floor elevation in HALL center (280, y, 220) and gallery deck top at (280, y, 118)
	var ref_floor_solid := d_ref.builder.volume.get_voxel(280, 47, 220) != 0 and d_ref.builder.volume.get_voxel(280, 48, 220) == 0
	var alt_floor_solid := d_alt.builder.volume.get_voxel(280, 55, 220) != 0 and d_alt.builder.volume.get_voxel(280, 56, 220) == 0
	var ref_gal_top := d_ref.builder.volume.get_voxel(280, 119, 118) != 0 and d_ref.builder.volume.get_voxel(280, 120, 118) == 0
	var alt_gal_top := d_alt.builder.volume.get_voxel(280, 131, 118) != 0 and d_alt.builder.volume.get_voxel(280, 132, 118) == 0
	var sky_ref: Vector3 = d_ref.builder.anchors.sky
	var sky_alt: Vector3 = d_alt.builder.anchors.sky
	var shaft_moved := sky_ref.distance_to(sky_alt) > 40.0
	var sun_moved := d_ref.sun.position.distance_to(d_alt.sun.position) > 2.0 and not is_equal_approx(d_ref.sun.light_energy, d_alt.sun.light_energy)
	var chapel_moved := d_ref.chapel_sun != null and d_alt.chapel_sun != null and d_ref.chapel_sun.position.distance_to(d_alt.chapel_sun.position) > 2.0 and not is_equal_approx(d_ref.chapel_sun.light_energy, d_alt.chapel_sun.light_energy)
	var env_changed := d_ref.environment.ambient_light_color != d_alt.environment.ambient_light_color and not is_equal_approx(d_ref.environment.volumetric_fog_density, d_alt.environment.volumetric_fog_density)
	var fig_ref: Node3D = d_ref.get_node("ScaleFigure_2")
	var fig_alt: Node3D = d_alt.get_node("ScaleFigure_2")
	var fig_shifted := (fig_alt.position.y - fig_ref.position.y) > 0.70  # +12 vox = +0.75 m

	check(ref_floor_solid and alt_floor_solid and ref_gal_top and alt_gal_top,
		"P1.2 Parameterized FY (48->56) & GALLERY_Y (120->132) genuinely shifted voxel geometry (floor_ok=%s/%s gal_ok=%s/%s)" % [
			ref_floor_solid, alt_floor_solid, ref_gal_top, alt_gal_top])
	check(shaft_moved and sun_moved and chapel_moved and env_changed and fig_shifted,
		"P1.3 Parameterized sun/chapel light angles, intensities, figures & biome atmosphere transformed live 3D scene (sky_d=%.1f vox)" % [
			sky_ref.distance_to(sky_alt)])

	digest_ctx.update(("P1|%s|%s|%.2f|%.2f\n" % [
		cfg_ref.config_fingerprint(), cfg_alt.config_fingerprint(),
		snappedf(sky_ref.distance_to(sky_alt), 0.01),
		snappedf(fig_alt.position.y - fig_ref.position.y, 0.001),
	]).to_utf8_buffer())

	d_ref.queue_free()
	d_alt.queue_free()
	await _frames(2)

	# Verify from_mission_plan parameterization across eras
	var mp_a := MissionGraph.generate(5001, &"imperial_vault", &"goblin_warren", &"sunken_sanctum")
	var mp_b := MissionGraph.generate(5004, &"clan_crypt", &"spider_nest", &"sunken_sanctum")
	var cfg_ma := DungeonSceneConfig.from_mission_plan(mp_a)
	var cfg_mb := DungeonSceneConfig.from_mission_plan(mp_b)
	check(cfg_ma.floor_y == 24 and cfg_ma.upper_floor_y == 40 and cfg_ma.ui_skin_id == "dark"
		and cfg_mb.use_rot_ground and not cfg_ma.use_rot_ground
		and cfg_ma.ambient_light_color != cfg_mb.ambient_light_color,
		"P1.4 DungeonSceneConfig.from_mission_plan lifts M5 FY/upper_FY & distinct dark-place era atmospheres")

	# =========================================================================
	# Gate P2: Classic dungeon.gd backface_collision=true + FallNet RigActor Sweeps
	# =========================================================================
	print("-- Gate P2: Classic dungeon.gd backface_collision=true + FallNet + RigActor Sweeps + Negative Controls --")
	var classic_cfg := DungeonSceneConfig.reference_default()
	classic_cfg.include_set_pieces = true
	var d_cls := DungeonSceneT.new()
	d_cls.use_disk_cache = false
	d_cls.apply_scene_config(classic_cfg)
	root.add_child(d_cls)
	await _frames(3)

	check(d_cls.dungeon_collision_shape_count > 0 and d_cls.dungeon_backface_shape_count == d_cls.dungeon_collision_shape_count,
		"P2.1 Classic dungeon.gd collision shapes all have backface_collision=true (%d/%d)" % [
			d_cls.dungeon_backface_shape_count, d_cls.dungeon_collision_shape_count])

	# Safe-spawn probe inside main hall
	var hall_target := d_cls.vpos(Vector3(250.5, float(classic_cfg.floor_y) + 2.0, 250.5))
	var sp_hall := d_cls.dungeon_safe_spawn(hall_target)
	check(bool(sp_hall["ok"]) and (sp_hall["normal"] as Vector3).y >= 0.7,
		"P2.2 Classic dungeon_safe_spawn probe succeeded (lifted=%d vox, normal.y=%.2f)" % [
			int(sp_hall["lifted_vox"]), (sp_hall["normal"] as Vector3).y])

	var rig_cls := _make_test_actor(d_cls, sp_hall["position"] as Vector3, 0.0, 2001, 0, d_cls._mat_voxel, d_cls._mat_glow)
	d_cls.register_fall_net_body(rig_cls, sp_hall["position"] as Vector3, rig_cls.actor_id)
	await _frames(2)

	# 2a. Thin-wall & pillar sprint push test (must NOT tunnel or sink into solid voxels!)
	var cls_falls := 0
	var wall_pushes := [
		[Vector3(388.0, classic_cfg.floor_y, 240.0), Vector3(1, 0, 0)],   # East hall wall
		[Vector3(222.0, classic_cfg.floor_y, 196.0), Vector3(1, 0, 0)],   # West pillar face
		[Vector3(170.0, classic_cfg.floor_y, 264.0), Vector3(-1, 0, 0)],  # Entrance tunnel jamb
	]
	for wp: Array in wall_pushes:
		var probe_w := d_cls.dungeon_safe_spawn(d_cls.vpos(wp[0] as Vector3))
		var p_start: Vector3 = probe_w["position"]
		rig_cls.global_position = p_start
		rig_cls.velocity = Vector3.ZERO
		d_cls.notify_body_teleported(rig_cls, p_start)
		var push_dir: Vector3 = (wp[1] as Vector3).normalized()
		rig_cls.command(&"move", {"dir": push_dir, "sprint": true})
		for _f in 60:
			rig_cls.tick(DT)
			await physics_frame
			if d_cls.dungeon_out_of_world(rig_cls.global_position) != "":
				cls_falls += 1
		rig_cls.command(&"move", {"dir": Vector3.ZERO, "sprint": false})

	check(cls_falls == 0 and int(d_cls.dungeon_fall_net.respawns) == 0,
		"P2.3 Thin-wall & pillar RigActor sprint pushes (3 walls x 60 ticks): falls=%d, FallNet respawns=%d" % [
			cls_falls, int(d_cls.dungeon_fall_net.respawns)])

	# 2b. Interior doorway crossing (Hall -> Tunnel C doorway + open swinging DungeonDoor)
	var door_start := d_cls.dungeon_safe_spawn(d_cls.vpos(Vector3(200.5, classic_cfg.floor_y, 286.0)))
	rig_cls.global_position = door_start["position"] as Vector3
	rig_cls.velocity = Vector3.ZERO
	d_cls.notify_body_teleported(rig_cls, rig_cls.global_position)
	rig_cls.command(&"move", {"dir": Vector3(0, 0, 1), "sprint": false})
	var crossed_doorway := false
	for _f in 120:
		rig_cls.tick(DT)
		await physics_frame
		if d_cls.dungeon_out_of_world(rig_cls.global_position) != "":
			cls_falls += 1
		var vz := (rig_cls.global_position.z / S) - classic_cfg.voxel_offset.z
		if vz > 316.0:
			crossed_doorway = true
			break
	rig_cls.command(&"move", {"dir": Vector3.ZERO, "sprint": false})

	# Also test swinging DungeonDoor toggle + passage
	var swung_ok := false
	if not d_cls._doors.is_empty():
		var test_door: DungeonDoor = null
		for dr: DungeonDoor in d_cls._doors:
			if not dr.locked:
				test_door = dr
				break
		if test_door != null:
			var was_open := test_door.is_open
			test_door.toggle()
			swung_ok = (test_door.is_open != was_open)
	check(crossed_doorway and swung_ok and cls_falls == 0,
		"P2.4 Interior doorway RigActor crossing & swinging DungeonDoor toggle: crossed=%s swung=%s falls=%d" % [
			crossed_doorway, swung_ok, cls_falls])

	# 2c. Gallery walkway & staircase sweep
	var gal_probe := d_cls.dungeon_safe_spawn(d_cls.vpos(Vector3(290.0, classic_cfg.gallery_y + 1, 118.0)))
	var gal_start: Vector3 = gal_probe["position"]
	rig_cls.global_position = gal_start
	rig_cls.velocity = Vector3.ZERO
	d_cls.notify_body_teleported(rig_cls, gal_start)
	rig_cls.command(&"move", {"dir": Vector3(-1, 0, 0), "sprint": false})
	var gal_moved_m := 0.0
	for _f in 90:
		rig_cls.tick(DT)
		await physics_frame
		if d_cls.dungeon_out_of_world(rig_cls.global_position) != "":
			cls_falls += 1
	gal_moved_m = gal_start.distance_to(rig_cls.global_position)
	rig_cls.command(&"move", {"dir": Vector3.ZERO, "sprint": false})

	# Descend gallery west staircase (x ~ 173, from z=142 down toward z=230)
	var stair_top := d_cls.dungeon_safe_spawn(d_cls.vpos(Vector3(173.0, classic_cfg.gallery_y, 132.0)))
	rig_cls.global_position = stair_top["position"] as Vector3
	rig_cls.velocity = Vector3.ZERO
	d_cls.notify_body_teleported(rig_cls, rig_cls.global_position)
	var stair_y0 := rig_cls.global_position.y
	rig_cls.command(&"move", {"dir": Vector3(0, 0, 1), "sprint": false})
	for _f in 180:
		rig_cls.tick(DT)
		await physics_frame
		if d_cls.dungeon_out_of_world(rig_cls.global_position) != "":
			cls_falls += 1
	rig_cls.command(&"move", {"dir": Vector3.ZERO, "sprint": false})
	var stair_descended := (stair_y0 - rig_cls.global_position.y) > 2.5

	check(bool(gal_probe["ok"]) and gal_moved_m > 1.5 and stair_descended and cls_falls == 0,
		"P2.5 Gallery walkway (dist=%.2f m) & staircase descent (dy=%.2f m): falls=%d" % [
			gal_moved_m, stair_y0 - rig_cls.global_position.y, cls_falls])

	# 2d. Multi-spot 2.4 m drop tests onto hall flags, gallery deck, and tunnel floor
	var drop_spots := [
		Vector3(260.0, classic_cfg.floor_y, 230.0),
		Vector3(310.0, classic_cfg.gallery_y, 118.0),
		Vector3(96.0, classic_cfg.floor_y, 264.0),
	]
	var drop_landed := 0
	for ds: Vector3 in drop_spots:
		var base_p := d_cls.dungeon_safe_spawn(d_cls.vpos(ds))
		var start_p: Vector3 = (base_p["position"] as Vector3) + Vector3(0.0, 2.2, 0.0)
		rig_cls.global_position = start_p
		rig_cls.velocity = Vector3.ZERO
		d_cls.notify_body_teleported(rig_cls, start_p)
		for _f in 90:
			rig_cls.tick(DT)
			await physics_frame
			if d_cls.dungeon_out_of_world(rig_cls.global_position) != "":
				cls_falls += 1
			if rig_cls.is_on_floor():
				drop_landed += 1
				break
	check(drop_landed == drop_spots.size() and cls_falls == 0 and int(d_cls.dungeon_fall_net.respawns) == 0,
		"P2.6 Classic dungeon 2.2m drop tests: %d/%d solid landings, falls=%d, FallNet respawns=%d" % [
			drop_landed, drop_spots.size(), cls_falls, int(d_cls.dungeon_fall_net.respawns)])

	# 2e. FallNet active safety-net verification (synthetic void drop triggers FallNet rescue back to safe spot!)
	var safe_spot: Vector3 = sp_hall["position"] as Vector3
	rig_cls.global_position = safe_spot
	rig_cls.velocity = Vector3.ZERO
	d_cls.notify_body_teleported(rig_cls, safe_spot)
	rig_cls.tick(DT)
	await physics_frame
	rig_cls.global_position = Vector3(safe_spot.x, d_cls.dungeon_kill_y() - 1.5, safe_spot.z)
	await physics_frame
	var rescued_y := rig_cls.global_position.y
	var fn_rescued := int(d_cls.dungeon_fall_net.respawns) >= 1 and rescued_y >= safe_spot.y - 0.5
	check(fn_rescued,
		"P2.7 Canonical FallNet catches synthetic kill-plane breach and rescues RigActor to safe floor (y=%.2f, respawns=%d)" % [
			rescued_y, int(d_cls.dungeon_fall_net.respawns)])

	d_cls.queue_free()
	await _frames(2)

	# 2f. NEGATIVE CONTROLS (1: collision_enabled=false; 2: backface_collision=false) — BOTH MUST FALL!
	var neg_nocol_fell := await _run_dungeon_negative_control(false, true)
	var neg_noback_fell := await _run_dungeon_negative_control(true, false)
	check(neg_nocol_fell and neg_noback_fell,
		"P2.8 Negative Controls caught REAL physics falls: no_collision=%s, backface_collision_false=%s" % [
			neg_nocol_fell, neg_noback_fell])

	digest_ctx.update(("P2|%d|%d|%s|%s|%s|%s\n" % [
		cls_falls, drop_landed, crossed_doorway, stair_descended, neg_nocol_fell, neg_noback_fell,
	]).to_utf8_buffer())

	# =========================================================================
	# Gate P3: 3 Seeded M5 ProceduralDungeonHost Physics Sweeps + Negative Control
	# =========================================================================
	print("-- Gate P3: Live ProceduralDungeonHost backface_collision=true & FallNet across 3 M5 Seeds --")
	var m5_seeds := [
		{"seed": 5001, "b": &"imperial_vault", "o": &"goblin_warren", "h": &"sunken_sanctum"},
		{"seed": 5002, "b": &"imperial_vault", "o": &"cult_sanctum", "h": &"vault_rotunda"},
		{"seed": 5008, "b": &"forgefolk_mine", "o": &"spider_nest", "h": &"sunken_sanctum"},
	]
	var total_m5_falls := 0
	for spec: Dictionary in m5_seeds:
		var host := ProceduralDungeonHost.new()
		host.auto_step = false
		root.add_child(host)
		var b_sum := host.build_dungeon(int(spec["seed"]), spec["b"], spec["o"], spec["h"], &"low", 100 + int(spec["seed"]))
		await _frames(3)
		var j0 := host.join_player(0, {"hp": 100})
		await _frames(2)

		var a0 := host.player_actor(0)
		var seed_falls := 0
		var doors_crossed := 0
		var stairs_climbed := 0
		var wall_ok := true

		# Open all gates in this physics sweep so we sweep EVERY room, doorway & staircase cleanly
		for dr: Dictionary in host.plan.doors:
			if bool(dr.locked):
				var gs := host.mechanics.gate_state(dr.id)
				if gs.get("required_key", &"") != &"":
					host.submit_dungeon_command(0, &"pickup_key", {"key_id": String(gs.required_key)})
					host.submit_dungeon_command(0, &"unlock_door", {"gate_id": String(dr.id)})
				elif gs.get("required_puzzle", &"") != &"":
					host.submit_dungeon_command(0, &"solve_puzzle", {"puzzle_id": String(gs.required_puzzle)})
		await _frames(2)

		# 3a. Thin-wall push in entrance room
		var er: Dictionary = host.plan.rooms[host.plan.entrance_room_id]
		var ew_start := host.safe_spawn_position(Vector3i(int(er.hi.x) - 6, int(er.floor_y), (int(er.lo.z) + int(er.hi.z)) / 2))
		host.teleport_slot(0, ew_start["position"] as Vector3)
		host.player_source(0).send(&"move", {"dir": Vector3(1, 0, 0), "sprint": true})
		for _f in 50:
			host.step_physics(DT)
			await physics_frame
			if host.out_of_world(a0.global_position) != "":
				seed_falls += 1
				wall_ok = false
		host.player_source(0).send(&"move", {"dir": Vector3.ZERO, "sprint": false})

		# 3b. Doorway crossing test across open doors in this seed
		for dr: Dictionary in host.plan.doors:
			var base_v: Vector3i = dr.base
			var dn: Vector3i = dr.n
			var pre_v := base_v + dn * 10
			var post_v := base_v - dn * 10
			var sp_pre := host.safe_spawn_position(pre_v, 8)
			if not bool(sp_pre["ok"]):
				continue
			host.teleport_slot(0, sp_pre["position"] as Vector3)
			var walk_dir := Vector3(-dn.x, 0.0, -dn.z).normalized()
			host.player_source(0).send(&"move", {"dir": walk_dir, "sprint": false})
			var goal_w := host.vpos(Vector3(post_v) + Vector3(0.5, 0.0, 0.5))
			var reached_other := false
			for _f in 120:
				host.step_physics(DT)
				await physics_frame
				if host.out_of_world(a0.global_position) != "":
					seed_falls += 1
				var to_goal := Vector2(goal_w.x - a0.global_position.x, goal_w.z - a0.global_position.z)
				if to_goal.dot(Vector2(walk_dir.x, walk_dir.z)) <= 0.15:
					reached_other = true
					break
			host.player_source(0).send(&"move", {"dir": Vector3.ZERO, "sprint": false})
			if reached_other:
				doors_crossed += 1

		# 3c. Staircase ascent sweep (plan.stair_links)
		for st: Dictionary in host.built.stair_links:
			var foot_v: Vector3i = st.foot
			var top_v: Vector3i = st.top
			var sp_ft := host.safe_spawn_position(foot_v, 8)
			if not bool(sp_ft["ok"]):
				continue
			host.teleport_slot(0, sp_ft["position"] as Vector3)
			var sdir := Vector3(float(top_v.x - foot_v.x), 0.0, float(top_v.z - foot_v.z)).normalized()
			var target_y := float(top_v.y) * S - 0.15
			host.player_source(0).send(&"move", {"dir": sdir, "sprint": false})
			var climbed := false
			for _f in 200:
				host.step_physics(DT)
				await physics_frame
				if host.out_of_world(a0.global_position) != "":
					seed_falls += 1
				if a0.global_position.y >= target_y:
					climbed = true
					break
			host.player_source(0).send(&"move", {"dir": Vector3.ZERO, "sprint": false})
			if climbed:
				stairs_climbed += 1

		# 3d. Ceiling-aware drop test (up to 1.6 m clear below ceiling) onto entrance & hero_vault floors
		var drops_ok := 0
		var space_m5 := host.get_world_3d().direct_space_state
		for target_v: Vector3i in [host.built.entrance_pos as Vector3i, host.built.hero_room_pos as Vector3i]:
			var sp_d := host.safe_spawn_position(target_v, 8)
			var base_p: Vector3 = sp_d["position"] as Vector3
			var up_q := PhysicsRayQueryParameters3D.create(base_p + Vector3(0.0, 0.3, 0.0), base_p + Vector3(0.0, 6.0, 0.0), 1)
			var up_hit := space_m5.intersect_ray(up_q)
			var ceil_clear := ((up_hit["position"] as Vector3).y - base_p.y) if not up_hit.is_empty() else 5.0
			var drop_h := clampf(ceil_clear - RigActor.HEIGHT - 0.20, 0.45, 1.80)
			var drop_p := base_p + Vector3(0.0, drop_h, 0.0)
			host.teleport_slot(0, drop_p)
			for _f in 90:
				host.step_physics(DT)
				await physics_frame
				if host.out_of_world(a0.global_position) != "":
					seed_falls += 1
				if a0.is_on_floor():
					drops_ok += 1
					break

		total_m5_falls += seed_falls
		var seed_ok: bool = (
			bool(b_sum["ok"]) and bool(j0["ok"])
			and host.collision_shape_count > 0
			and host.backface_shape_count == host.collision_shape_count
			and seed_falls == 0 and int(host.fall_net.respawns) == 0
			and wall_ok and doors_crossed == host.plan.doors.size()
			and stairs_climbed == (host.built["stair_links"] as Array).size()
			and drops_ok == 2
		)
		check(seed_ok, "P3 M5 Seed %d [%s/%s/%s]: backface=%d/%d doors=%d/%d stairs=%d/%d drops=%d/2 falls=%d respawns=%d" % [
			int(spec["seed"]), spec["b"], spec["o"], spec["h"],
			host.backface_shape_count, host.collision_shape_count,
			doors_crossed, host.plan.doors.size(),
			stairs_climbed, host.built.stair_links.size(),
			drops_ok, seed_falls, int(host.fall_net.respawns),
		])
		digest_ctx.update(("P3|%d|%s|%d|%d|%d|%d\n" % [
			int(spec["seed"]), String(b_sum["hash_hex"]), doors_crossed, stairs_climbed, drops_ok, seed_falls,
		]).to_utf8_buffer())
		host.queue_free()
		await _frames(2)

	# M5 Negative control (collision_enabled = false -> RigActor falls through floor!)
	var m5_neg_host := ProceduralDungeonHost.new()
	m5_neg_host.auto_step = false
	root.add_child(m5_neg_host)
	var m5_neg_cfg := DungeonSceneConfig.from_mission_plan(MissionGraph.generate(5001, &"imperial_vault", &"goblin_warren", &"sunken_sanctum"))
	m5_neg_cfg.collision_enabled = false
	m5_neg_host.build_dungeon(5001, &"imperial_vault", &"goblin_warren", &"sunken_sanctum", &"low", 9901, m5_neg_cfg)
	await _frames(2)
	m5_neg_host.join_player(0, {"hp": 100})
	var neg_a := m5_neg_host.player_actor(0)
	var m5_neg_start_y := neg_a.global_position.y
	var m5_neg_caught := false
	for _f in 90:
		m5_neg_host.step_physics(DT)
		await physics_frame
		if m5_neg_host.out_of_world(neg_a.global_position) != "" or int(m5_neg_host.fall_net.respawns) > 0 or neg_a.global_position.y < m5_neg_start_y - 1.5:
			m5_neg_caught = true
			break
	check(m5_neg_caught, "P3.4 M5 Negative Control (collision_enabled=false): real physics fall caught cleanly")
	m5_neg_host.queue_free()
	await _frames(2)

	# =========================================================================
	# Gate P4: Interactive DungeonMechanics Loop + 2-Slot Isolation + Audio + UiSkin("dark") + Format-3 .rlmsav
	# =========================================================================
	print("-- Gate P4: Live Mechanics Loop (Lever -> Gate -> Cross -> Trap -> Secret -> Loot), 2-Slot Isolation, Audio, UiSkin & .rlmsav --")
	var live_host := ProceduralDungeonHost.new()
	live_host.auto_step = false
	root.add_child(live_host)
	live_host.build_dungeon(5002, &"imperial_vault", &"cult_sanctum", &"vault_rotunda", &"low", 7702)
	await _frames(3)
	var lj0 := live_host.join_player(0, {"hp": 100, "lockpicking": 8, "perception": 10, "disarm": 10, "lockpicks": 3})
	var lj1 := live_host.join_player(1, {"hp": 100, "lockpicking": 4, "perception": 5, "disarm": 5, "lockpicks": 2})
	await _frames(2)

	# 4a. Verify locked puzzle_gate_1 physically BLOCKS RigActor before solving!
	var pg_door: Dictionary = {}
	for dr: Dictionary in live_host.plan.doors:
		if dr.id == &"puzzle_gate_1":
			pg_door = dr
			break
	var pg_pre := live_host.safe_spawn_position((pg_door.base as Vector3i) + (pg_door.n as Vector3i) * 10, 8)
	var pg_post_w := live_host.vpos(Vector3((pg_door.base as Vector3i) - (pg_door.n as Vector3i) * 10) + Vector3(0.5, 0.0, 0.5))
	var pg_dir := Vector3(-pg_door.n.x, 0.0, -pg_door.n.z).normalized()
	live_host.teleport_slot(0, pg_pre["position"] as Vector3)
	live_host.player_source(0).send(&"move", {"dir": pg_dir, "sprint": false})
	var blocked_while_locked := true
	for _f in 70:
		live_host.step_physics(DT)
		await physics_frame
		var rem := Vector2(pg_post_w.x - live_host.player_actor(0).global_position.x, pg_post_w.z - live_host.player_actor(0).global_position.z)
		if rem.dot(Vector2(pg_dir.x, pg_dir.z)) <= 0.25:
			blocked_while_locked = false
			break
	live_host.player_source(0).send(&"move", {"dir": Vector3.ZERO, "sprint": false})
	check(bool(lj0["ok"]) and bool(lj1["ok"]) and blocked_while_locked and bool(live_host.mechanics.gate_state(&"puzzle_gate_1").locked),
		"P4.1 Locked puzzle_gate_1 physically blocks RigActor slot 0 before lever/plate solved")

	# 4b. Slot 0 pulls wall_lever (sw_1a) via interact_nearest -> gate still locked!
	var pz0: Dictionary = live_host.plan.puzzles[0]
	var sw_a: Dictionary = pz0.switches[0]
	var sw_b: Dictionary = pz0.switches[1]
	var sp_swa := live_host.safe_spawn_position(sw_a.pos as Vector3i, 10)
	live_host.teleport_slot(0, sp_swa["position"] as Vector3)
	await _frames(2)
	var res_lever := live_host.interact_nearest(0, 3.0)
	var still_locked_after_lever := bool(live_host.mechanics.gate_state(&"puzzle_gate_1").locked)

	# 4c. Slot 1 walks RigActor onto weight_plate (sw_1b) -> auto pressure plate triggers -> puzzle_gate_1 opens!
	var sp_swb := live_host.safe_spawn_position(sw_b.pos as Vector3i, 10)
	live_host.teleport_slot(1, sp_swb["position"] as Vector3)
	for _f in 4:
		live_host.step_physics(DT)
		await physics_frame
	var unlocked_after_plate := not bool(live_host.mechanics.gate_state(&"puzzle_gate_1").locked)
	check(bool(res_lever.get("ok", false)) and still_locked_after_lever and unlocked_after_plate,
		"P4.2 Co-op puzzle loop: slot 0 lever keeps gate locked, slot 1 RigActor stepping on weight_plate opens puzzle_gate_1")

	# 4d. Slot 0 physically crosses the now-open puzzle_gate_1 threshold!
	live_host.teleport_slot(0, pg_pre["position"] as Vector3)
	live_host.player_source(0).send(&"move", {"dir": pg_dir, "sprint": false})
	var crossed_open_gate := false
	for _f in 120:
		live_host.step_physics(DT)
		await physics_frame
		var rem := Vector2(pg_post_w.x - live_host.player_actor(0).global_position.x, pg_post_w.z - live_host.player_actor(0).global_position.z)
		if rem.dot(Vector2(pg_dir.x, pg_dir.z)) <= 0.25:
			crossed_open_gate = true
			break
	live_host.player_source(0).send(&"move", {"dir": Vector3.ZERO, "sprint": false})
	check(crossed_open_gate and int(live_host.fall_net.respawns) == 0,
		"P4.3 Slot 0 RigActor physically crossed now-open puzzle_gate_1 threshold cleanly (0 FallNet respawns)")

	# 4e. Key pickup (slot 0), slot 1 denial, trap trigger (slot 0 only), secret wall & boss chest loot
	var s1_hp_before := int(live_host.mechanics.slot_state(1).hp)
	var pk0 := live_host.submit_dungeon_command(0, &"pickup_key", {"key_id": "key_vault"})
	var deny_s1 := live_host.submit_dungeon_command(1, &"unlock_door", {"gate_id": "locked_gate_1"})
	var unlock_s0 := live_host.submit_dungeon_command(0, &"unlock_door", {"gate_id": "locked_gate_1"})
	var tr0_id: StringName = live_host.plan.traps[0].id
	var trig_s0 := live_host.submit_dungeon_command(0, &"trigger_trap", {"trap_id": String(tr0_id)})
	var rev_sec := live_host.reveal_secret_wall(0, &"secret_wall_1")
	var loot_s0 := live_host.loot_chest(0, &"hero_hoard")

	var s0_st := live_host.mechanics.slot_state(0)
	var s1_st := live_host.mechanics.slot_state(1)
	var s0_loot := live_host.slot_loot_state(0)
	var s1_loot := live_host.slot_loot_state(1)
	check(bool(pk0.get("ok", false)) and not bool(deny_s1.get("ok", false)) and bool(unlock_s0.get("ok", false))
		and bool(trig_s0.get("ok", false)) and int(s0_st.hp) < 100 and int(s1_st.hp) == s1_hp_before
		and (s1_st.statuses as Array).is_empty() and bool(rev_sec.get("ok", false)) and bool(loot_s0.get("ok", false))
		and int(s0_loot["gold"]) > 0 and int(s1_loot["gold"]) == 0 and (s1_loot["loot_ids"] as Array).is_empty(),
		"P4.4 Strict 2-slot isolation: key/trap/secret/chest applied to slot 0 (HP=%d, gold=%d), slot 1 untouched (HP=%d, gold=%d)" % [
			int(s0_st.hp), int(s0_loot["gold"]), int(s1_st.hp), int(s1_loot["gold"])])

	# 4f. WorldAudioBridge subterranean cues + UiSkin("dark") audit panel
	var amb_cue := String(live_host.audio_bridge.current_ambience_cue())
	var dark_hud := live_host.build_dark_hud_panel(0, {"classic_falls": cls_falls, "m5_falls": total_m5_falls, "m5_seeds_verified": 3, "negative_control_caught": true})
	var dark_spec := UiSkin.get_skin_spec("dark", "", live_host.scene_config.use_rot_ground)
	var dark_val := UiSkin.validate_skin_spec(dark_spec, 900, 1.0)
	check(amb_cue.begins_with("amb_") and live_host.audio_cue_log.size() >= 7
		and dark_hud != null and is_zero_approx(dark_hud.rotation) and bool(dark_val["ok"]) and float(dark_val["contrast"]) >= 4.5,
		"P4.5 WorldAudioBridge subterranean cues (%s, %d events) & UiSkin('dark') HUD (WCAG %.2f:1, upright)" % [
			amb_cue, live_host.audio_cue_log.size(), float(dark_val["contrast"])])
	dark_hud.free()

	# 4g. Lossless Format-3 .rlmsav (DUNG mixed-scope chunk) round-trip into a brand new ProceduralDungeonHost!
	var pre_m_hash := live_host.mechanics.state_hash()
	var pre_s0_hash := live_host.mechanics.slot_hash(0)
	var pre_s1_hash := live_host.mechanics.slot_hash(1)
	var pre_h_hash := live_host.host_state_hash()
	var sav_dir := OS.get_user_data_dir().path_join("tmp_dungeon_polish_rlmsav")
	_clear_dir(sav_dir)
	var wr := live_host.save_to_rlmsav(sav_dir, "dungeon_polish_rt.rlmsav")
	var sav_path := String(wr.get("path", ""))
	var val_f := SaveGame.validate_file(sav_path)

	var restored_host := ProceduralDungeonHost.new()
	restored_host.auto_step = false
	root.add_child(restored_host)
	restored_host.build_dungeon(5002, &"imperial_vault", &"cult_sanctum", &"vault_rotunda", &"low", 7702)
	await _frames(2)
	restored_host.join_player(0, {"hp": 100})
	restored_host.join_player(1, {"hp": 100})
	var ld_res := restored_host.load_from_rlmsav(sav_path)
	_clear_dir(sav_dir)
	DirAccess.remove_absolute(sav_dir)

	var rt_ok: bool = (
		bool(wr.get("ok", false)) and bool(val_f.get("ok", false)) and bool(ld_res.get("ok", false))
		and restored_host.mechanics.state_hash() == pre_m_hash
		and restored_host.mechanics.slot_hash(0) == pre_s0_hash
		and restored_host.mechanics.slot_hash(1) == pre_s1_hash
		and restored_host.host_state_hash() == pre_h_hash
		and int(restored_host.slot_loot_state(0)["gold"]) == int(s0_loot["gold"])
		and int(restored_host.slot_loot_state(1)["gold"]) == 0
	)
	check(rt_ok,
		"P4.6 Format-3 .rlmsav DUNG round-trip bit-identical: mech=%s host=%s slot0=%s slot1=%s" % [
			pre_m_hash, pre_h_hash, pre_s0_hash, pre_s1_hash])

	var cue_tags: Array[String] = []
	for ce: Dictionary in live_host.audio_cue_log:
		cue_tags.append("%s:%s" % [ce["tag"], ce["cue"]])
	digest_ctx.update(("P4|%s|%s|%s|%s|%s\n" % [
		pre_m_hash, pre_s0_hash, pre_s1_hash, pre_h_hash, ",".join(cue_tags),
	]).to_utf8_buffer())

	restored_host.queue_free()
	live_host.queue_free()
	await _frames(2)

	# =========================================================================
	# Gate P5: Static Hygiene Lint across ALL game/scenes/dungeon/*.gd
	# =========================================================================
	print("-- Gate P5: Static Hygiene Lint (0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 unmapped to_dict) --")
	var lint := _static_hygiene_lint()
	check(lint.raw_key_hits.is_empty() and lint.singleton_hits.is_empty() and lint.rng_hits.is_empty()
		and lint.ser_hits.is_empty() and lint.dict_hits.is_empty(),
		"P5.1 Static hygiene lint (%d scripts): raw_keys=%d singletons=%d raw_rng=%d var_to_bytes=%d unmapped_to_dict=%d" % [
			lint.files_scanned, lint.raw_key_hits.size(), lint.singleton_hits.size(),
			lint.rng_hits.size(), lint.ser_hits.size(), lint.dict_hits.size()])
	if not lint.raw_key_hits.is_empty():
		print("    raw_key_hits: ", lint.raw_key_hits)
	if not lint.singleton_hits.is_empty():
		print("    singleton_hits: ", lint.singleton_hits)
	if not lint.rng_hits.is_empty():
		print("    rng_hits: ", lint.rng_hits)
	if not lint.ser_hits.is_empty():
		print("    ser_hits: ", lint.ser_hits)
	if not lint.dict_hits.is_empty():
		print("    dict_hits: ", lint.dict_hits)

	digest_ctx.update(("P5|%d|%d|%d|%d|%d|%d\n" % [
		lint.files_scanned, lint.raw_key_hits.size(), lint.singleton_hits.size(),
		lint.rng_hits.size(), lint.ser_hits.size(), lint.dict_hits.size(),
	]).to_utf8_buffer())

	var digest_hex := digest_ctx.finish().hex_encode()
	var fails := 0
	for c: Dictionary in checks:
		if not bool(c["ok"]):
			fails += 1
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest_hex)
	print("DUNGEON_POLISH_INTEGRATED: %s (%d/%d passed, %d ms)" % [
		"PASS" if fails == 0 else "FAIL", checks.size() - fails, checks.size(), elapsed])
	quit(fails)


func _run_dungeon_negative_control(collision_on: bool, backface_on: bool) -> bool:
	var cfg := DungeonSceneConfig.reference_default()
	cfg.include_set_pieces = false
	cfg.collision_enabled = collision_on
	cfg.backface_collision = backface_on
	var d := DungeonSceneT.new()
	d.use_disk_cache = false
	d.apply_scene_config(cfg)
	root.add_child(d)
	await _frames(3)
	var start_pos := d.vpos(Vector3(260.5, float(cfg.floor_y) + 2.0, 230.5))
	var actor := _make_test_actor(d, start_pos, 0.0, 2900 + (1 if collision_on else 0), 0, d._mat_voxel, d._mat_glow)
	if d.dungeon_fall_net != null:
		d.register_fall_net_body(actor, start_pos, actor.actor_id)
	var fell := false
	for _f in 90:
		actor.tick(DT)
		await physics_frame
		if d.dungeon_out_of_world(actor.global_position) != "" or (d.dungeon_fall_net != null and int(d.dungeon_fall_net.respawns) > 0) or actor.global_position.y < start_pos.y - 1.2:
			fell = true
			break
	d.queue_free()
	await _frames(2)
	return fell


func _static_hygiene_lint() -> Dictionary:
	var files: Array[String] = [
		"res://scenes/dungeon/dungeon.gd",
		"res://scenes/dungeon/dungeon_door.gd",
		"res://scenes/dungeon/dungeon_scene_config.gd",
		"res://scenes/dungeon/procedural_dungeon_host.gd",
	]
	var raw_key_re := RegEx.new()
	raw_key_re.compile("\\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)\\b")
	var singleton_re := RegEx.new()
	singleton_re.compile("\\b(GlobalPlayer|PlayerSingleton|current_player|local_player|get_player\\s*\\(|/root/Player|get_first_node_in_group)\\b")
	var rng_re := RegEx.new()
	rng_re.compile("\\b(randf|randf_range|randi|randi_range|randfn|randomize|RandomNumberGenerator)\\b")
	var ser_re := RegEx.new()
	ser_re.compile("\\b(var_to_bytes|bytes_to_var|store_var|get_var)\\b")
	var dict_re := RegEx.new()
	dict_re.compile("^\\s*(?:static\\s+)?func\\s+(to_dict|from_dict)\\s*\\(")

	var rk_hits: Array[String] = []
	var s_hits: Array[String] = []
	var r_hits: Array[String] = []
	var ser_hits: Array[String] = []
	var d_hits: Array[String] = []
	for path: String in files:
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for li in lines.size():
			var code := lines[li].split("#")[0]
			if raw_key_re.search(code) != null:
				rk_hits.append("%s:%d" % [path, li + 1])
			if singleton_re.search(code) != null:
				s_hits.append("%s:%d" % [path, li + 1])
			if rng_re.search(code) != null:
				r_hits.append("%s:%d" % [path, li + 1])
			if ser_re.search(code) != null:
				ser_hits.append("%s:%d" % [path, li + 1])
			if dict_re.search(code) != null:
				d_hits.append("%s:%d" % [path, li + 1])
	return {
		"files_scanned": files.size(),
		"raw_key_hits": rk_hits,
		"singleton_hits": s_hits,
		"rng_hits": r_hits,
		"ser_hits": ser_hits,
		"dict_hits": d_hits,
	}
