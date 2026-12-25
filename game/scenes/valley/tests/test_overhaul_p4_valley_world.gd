extends SceneTree
## Phase 4 Verification Suite — Massive 512 m x 512 m Sculpted Living Valley & 2 km Mountain Horizon.
##
## Run headless TWICE and assert 0 failures, 0 leaked orphan nodes, and bit-identical SHA-256 digest:
##   Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_overhaul_p4_valley_world.gd

const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")

var _passed := 0
var _failed := 0
var _digest_parts: PackedStringArray = []
var _base_orphans := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, title: String, detail: String = "", token: String = "") -> void:
	_digest_parts.append("%s|%s|%s" % [gid, "1" if cond else "0", token])
	if cond:
		_passed += 1
		print("  [PASS] [%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)])
	else:
		_failed += 1
		printerr("  [FAIL] [%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)])


func _orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


## The woods hold 3793 trees at this seed, about 11 000 before: RegionFlora's rule gives every grown tree its room, so there are
## fewer and larger ones, on purpose (crowns stood over 44 % of the basin in the first voxel woods and stand over 34 % now, both
## counted at the default seed). The floor lies a twentieth under it.
const TREES_MIN := 3600
const BARROW_VIEW_MAX := 40             # pieces of the barrow in one view: measured 35 of its 36, from the reliquary back to the entrance (28 from the entrance)


func _settle(frames := 3) -> void:
	for _i in frames:
		await physics_frame
	for _i in 2:
		await process_frame


## Until the far trees stand (FloraField hands over one outline a frame): the draw calls counted before that were a count of frames.
func _grown(vw: ValleyWorld) -> void:
	for _i in 600:
		if vw.overworld == null or vw.overworld.field_nodes == null or vw.overworld.field_nodes.far_settled():
			return
		await _settle(1)
	printerr("  the far trees did not stand after 600 looks")


func _count_tree_metrics(root_node: Node) -> Dictionary:
	var draw_calls := 0
	var mesh_nodes := 0
	var multimesh_nodes := 0
	var omni_total := 0
	var omni_unculled := 0
	var omni_shadowed := 0
	var confetti_cubes := 0
	var unranged_multimeshes := 0
	var shadow_sets := 0
	var hidden: Array[StringName] = []
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var cur := stack.pop_back() as Node
		if cur is Node3D and not (cur as Node3D).visible:
			hidden.append(cur.name)              # nothing under it is drawn
			continue
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.visible and mi.mesh != null:
				mesh_nodes += 1
				draw_calls += mi.mesh.get_surface_count()
				if mi.mesh is BoxMesh:
					var bsz := (mi.mesh as BoxMesh).size
					if bsz.x <= 0.15 and bsz.y <= 0.15 and bsz.z <= 0.15:
						confetti_cubes += 1
		elif cur is MultiMeshInstance3D:
			var mmi := cur as MultiMeshInstance3D
			if mmi.visible and mmi.multimesh != null and mmi.multimesh.mesh != null and mmi.multimesh.instance_count > 0:
				multimesh_nodes += 1
				draw_calls += mmi.multimesh.mesh.get_surface_count()
				# The tree shadow sets (one per species, shadows only, a few hundred trees near the cameras) have
				# no range by design; everything drawn has one.
				if mmi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
					shadow_sets += 1
				elif mmi.get_parent() is FloraField or mmi.get_parent() is GroundCarpet:
					pass                       # world/nature: every plant has its own range, kept by its shader
				elif mmi.visibility_range_end <= 0.0 and mmi.visibility_range_begin <= 0.0:
					unranged_multimeshes += 1
					print("  unranged: %s (%d)" % [mmi.get_path() if mmi.is_inside_tree() else mmi.name, mmi.multimesh.instance_count])
		elif cur is OmniLight3D:
			var ol := cur as OmniLight3D
			omni_total += 1
			if not ol.distance_fade_enabled:
				omni_unculled += 1
			if ol.shadow_enabled:
				omni_shadowed += 1
		for ch in cur.get_children():
			stack.append(ch)
	return {
		"draw_calls": draw_calls,
		"mesh_nodes": mesh_nodes,
		"multimesh_nodes": multimesh_nodes,
		"omni_total": omni_total,
		"omni_unculled": omni_unculled,
		"omni_shadowed": omni_shadowed,
		"confetti_cubes": confetti_cubes,
		"unranged_multimeshes": unranged_multimeshes,
		"shadow_sets": shadow_sets,
		"hidden": hidden,
	}


## The barrow's drawn pieces as the lens at `from`, looking at `to`, has them: {shown: not hidden, seen: also in its view}.
func _pieces(vw: ValleyWorld, cam: Camera3D, from: Vector3, to: Vector3) -> Dictionary:
	cam.global_position = from
	cam.look_at(to)
	await _settle(2)
	var out := {"shown": 0, "seen": 0, "all": 0}
	for vis: Node in vw.find_children("DungeonVisuals", "Node3D", true, false):
		for mi: Node in vis.find_children("*", "MeshInstance3D", true, false):
			out.all += 1
			if not (mi as MeshInstance3D).is_visible_in_tree():
				continue
			out.shown += 1
			var box := (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			var inside := true
			for pl: Plane in cam.get_frustum():
				var near := box.position + Vector3(0.0 if pl.normal.x > 0.0 else box.size.x, 0.0 if pl.normal.y > 0.0 else box.size.y, 0.0 if pl.normal.z > 0.0 else box.size.z)
				inside = inside and not pl.is_point_over(near)
			out.seen += int(inside)
	return out


func _build_full_valley_world(seed_val: int) -> Dictionary:
	var sess := ValleySession.new()
	sess.boot({preset = "old_empire", seed = seed_val, jump_in_year = 2, player_slots = [0]})
	var vw := ValleyWorld.new()
	vw.name = "Phase4ValleyWorld"
	root.add_child(vw)
	var t0 := Time.get_ticks_msec()
	var build_res := vw.build_valley(sess, 0, {
		build_visuals = true,
		enable_streamer = false,
		build_dungeon = true,
		build_collision = true,
		build_nav = true,
		foliage_density = 0.72,
	})
	var build_ms := Time.get_ticks_msec() - t0
	return {"session": sess, "world": vw, "res": build_res, "build_ms": build_ms}


func _run() -> void:
	print("==========================================================================")
	print("PHASE 4 VERIFICATION -- 512 m SCULPTED LIVING VALLEY & 2 KM HORIZON")
	print("==========================================================================")
	await _settle(2)
	_base_orphans = _orphan_count()

	# ------------------------------------------------------------------
	# Build #1: Full Live Visual + Physics + Foliage + Dungeon World
	# ------------------------------------------------------------------
	var run1 := _build_full_valley_world(42)
	var vw: ValleyWorld = run1["world"] as ValleyWorld
	var res1: Dictionary = run1["res"] as Dictionary
	await _settle(4)
	await _grown(vw)

	# P4-01: 512 m x 512 m Playable Basin & Real Elevation Relief (>= 18 m, NOT a flat slab!)
	var bounds := vw.world_bounds                       # with the country on the basin is its middle
	var basin := ValleyLandscapeBuilder.WORLD_BOUNDS
	var min_h := vw.landscape.min_height
	var max_h := vw.landscape.max_height
	var relief := max_h - min_h
	_gate("P4-01",
		(bounds == basin if vw.region == null else bounds.encloses(basin)) and basin.size == Vector2(512.0, 512.0) and relief >= 18.0 and min_h < vw.water_level and max_h >= 18.0,
		"Playable 512 m x 512 m valley basin has sweeping elevation relief (>= 18.0 m)",
		"bounds=%s min=%.2fm max=%.2fm relief=%.2fm build=%dms" % [str(bounds), min_h, max_h, relief, int(run1["build_ms"])],
		"%.2f|%.2f" % [min_h, max_h])

	# P4-02: All 6 Major Districts Exist, Ground-Snapped, Non-Overlapping & Properly Spaced
	var lm := vw.get_landmarks()
	var p_vil: Vector3 = lm.get("village_center", Vector3.ZERO) as Vector3
	var p_br: Vector3 = lm.get("stone_bridge", Vector3.ZERO) as Vector3
	var p_mill: Vector3 = lm.get("watermill", Vector3.ZERO) as Vector3
	var p_farm: Vector3 = lm.get("farmland_barn", Vector3.ZERO) as Vector3
	var p_stones: Vector3 = lm.get("standing_stones", Vector3.ZERO) as Vector3
	var p_wt: Vector3 = lm.get("watchtower_crag", Vector3.ZERO) as Vector3
	var p_barrow: Vector3 = lm.get("sunken_barrow", Vector3.ZERO) as Vector3
	var p_quarry: Vector3 = lm.get("old_quarry", Vector3.ZERO) as Vector3
	var p_wf: Vector3 = lm.get("waterfall_cascade", Vector3.ZERO) as Vector3

	var d_vil_wt := Vector2(p_vil.x - p_wt.x, p_vil.z - p_wt.z).length()
	var d_vil_br := Vector2(p_vil.x - p_br.x, p_vil.z - p_br.z).length()
	var d_vil_mill := Vector2(p_vil.x - p_mill.x, p_vil.z - p_mill.z).length()
	var d_vil_farm := Vector2(p_vil.x - p_farm.x, p_vil.z - p_farm.z).length()
	var d_vil_stones := Vector2(p_vil.x - p_stones.x, p_vil.z - p_stones.z).length()
	var d_vil_quarry := Vector2(p_vil.x - p_quarry.x, p_vil.z - p_quarry.z).length()
	var dist_names := [
		vw.get_district_at(p_vil),
		vw.get_district_at(p_br),
		vw.get_district_at(p_quarry),
		vw.get_district_at(p_farm),
		vw.get_district_at(p_stones),
		vw.get_district_at(p_wt),
	]
	var unique_districts := {}
	for dn: String in dist_names:
		unique_districts[dn] = true
	var districts_ok := (
		unique_districts.size() == 6
		and d_vil_wt >= 140.0
		and d_vil_br >= 45.0
		and d_vil_mill >= 70.0
		and d_vil_farm >= 90.0
		and d_vil_stones >= 150.0
		and d_vil_quarry >= 120.0
		and p_barrow.is_finite() and p_wf.is_finite()
	)
	_gate("P4-02", districts_ok,
		"All 6 major districts exist with logical spacing (Village->Watchtower >= 140 m, Village->Bridge >= 45 m)",
		"unique=%d vil->wt=%.1fm vil->br=%.1fm vil->mill=%.1fm vil->farm=%.1fm vil->stones=%.1fm vil->quarry=%.1fm" % [
			unique_districts.size(), d_vil_wt, d_vil_br, d_vil_mill, d_vil_farm, d_vil_stones, d_vil_quarry,
		],
		"%d|%.1f|%.1f" % [unique_districts.size(), d_vil_wt, d_vil_br])

	# P4-03: Walkable 3-Arch Stone Bridge Above WATER_LEVEL & Rotating Watermill Wheel
	var bridge_y := vw.ground_y_at(p_br.x, p_br.z)
	var bridge_bed_y := vw.landscape.sample_grid_height(p_br.x, p_br.z)
	var space := vw.get_world_3d().direct_space_state
	var br_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
		# 3 cm off the voxel lattice: a ray run exactly along the faces' shared edges can slip between two triangles.
		Vector3(p_br.x + 0.03, bridge_y + 8.0, p_br.z + 0.03), Vector3(p_br.x + 0.03, vw.water_level - 4.0, p_br.z + 0.03), 1
	))
	var br_ray_y := (br_hit["position"] as Vector3).y if not br_hit.is_empty() else -999.0
	var mill_rot_before := vw.mill_wheel.rotation.x if vw.mill_wheel != null else 0.0
	vw._process(0.5)
	var mill_rot_after := vw.mill_wheel.rotation.x if vw.mill_wheel != null else 0.0
	var bridge_ok := (
		bridge_y > vw.water_level + 2.5
		and bridge_bed_y < vw.water_level - 1.5
		and not br_hit.is_empty()
		and absf(br_ray_y - bridge_y) <= 0.25
		and vw.is_walkable(Vector3(p_br.x, bridge_y, p_br.z))
		and vw.mill_wheel != null and absf(mill_rot_after - mill_rot_before) > 0.2
	)
	_gate("P4-03", bridge_ok,
		"3-Arch Stone Bridge deck walkable above WATER_LEVEL & undershot watermill wheel rotates smoothly",
		"deck=%.2fm ray=%.2fm bed=%.2fm water=%.2fm wheel_drot=%.3frad" % [
			bridge_y, br_ray_y, bridge_bed_y, vw.water_level, absf(mill_rot_after - mill_rot_before),
		],
		"%.2f|%.2f" % [bridge_y, br_ray_y])

	# P4-04: Zero Floating Buildings (All Foundations Extend Below Surrounding Terrain!)
	var floating := 0
	var bldgs := vw.landscape.building_records
	for rec: Dictionary in bldgs:
		var fmin := float(rec.get("footprint_min_y", 999.0))
		var tmin := float(rec.get("terrain_min_y", 0.0))
		if fmin > tmin - 0.5 or not bool(rec.get("grounded", false)):
			floating += 1
	_gate("P4-04", bldgs.size() >= 14 and floating == 0,
		"All handcrafted medieval structures reach below terrain grade (0 floating buildings)",
		"structures=%d floating=%d" % [bldgs.size(), floating],
		"%d|%d" % [bldgs.size(), floating])

	# P4-05: ground_y_at(x, z) Matches Physics Raycast Height Across 64 Sampled Valley Coordinates!
	var ray_samples := 0
	var ray_hits := 0
	var ray_matched := 0
	var max_err := 0.0
	var ray_misses := ""
	for iz in 8:
		for ix in 8:
			var sx := -210.0 + float(ix) * 60.0
			var sz := -210.0 + float(iz) * 60.0
			# Nudge slightly if a sample falls directly inside a tall building roof footprint.
			if not vw.landscape._is_building_clear(sx, sz):
				sx += 11.0
				sz += 11.0
			var expected_y := vw.ground_y_at(sx, sz)
			var q := PhysicsRayQueryParameters3D.create(
				Vector3(sx, expected_y + 45.0, sz),
				Vector3(sx, expected_y - 25.0, sz),
				1
			)
			var hit := space.intersect_ray(q)
			# Trees, rocks, thickets and field walls collide now (camera gate); look through them to the ground.
			var skip: Array[RID] = []
			while not hit.is_empty() and (String((hit["collider"] as Node).name).begins_with("Flora_") or String((hit["collider"] as Node).name).begins_with("BoundaryCollision_")) and skip.size() < 8:
				skip.append(hit["rid"] as RID)
				q.exclude = skip
				hit = space.intersect_ray(q)
			ray_samples += 1
			if not hit.is_empty():
				ray_hits += 1
				var hy := (hit["position"] as Vector3).y
				# Ignore tree trunk hits by probing from 1.2 m above expected ground if hit was a tall tree trunk/canopy.
				if hy > expected_y + 0.6:
					var q2 := PhysicsRayQueryParameters3D.create(
						Vector3(sx, expected_y + 1.2, sz),
						Vector3(sx, expected_y - 4.0, sz),
						1
					)
					var hit2 := space.intersect_ray(q2)
					if not hit2.is_empty():
						hy = (hit2["position"] as Vector3).y
				var err := absf(hy - expected_y)
				if err > max_err:
					max_err = err
				if err <= 0.35:
					ray_matched += 1
				else:
					ray_misses += " (%.0f,%.0f: ray %.2f on %s, ground %.2f)" % [sx, sz, hy, (hit["collider"] as Node).name, expected_y]
	_gate("P4-05", ray_samples == 64 and ray_hits == 64 and ray_matched >= 62,
		"ground_y_at(x, z) matches live physics raycast height across 64 sampled valley coordinates",
		"hits=%d/64 matched=%d/64 max_err=%.3fm%s" % [ray_hits, ray_matched, max_err, ray_misses],
		"%d|%d" % [ray_hits, ray_matched])

	# P4-06: the voxel build's scene budget. What a frame draws is gated in the real game by route_perf.gd (350 draw
	# calls at the worst frame); this gate holds the scene graph that makes that possible: few mesh nodes (terrain
	# in 128 m blocks plus the tiles with real relief, the far ring, the water, one craft chunk per 64 m and one
	# for the whole town, one glow mesh, undergrowth and boundaries merged per 128 m), every drawn MultiMesh
	# behind a visibility range, at most five shadow-only tree sets, every lamp distance-faded and shadowless, no
	# single-voxel cubes, a living amount of flora, and no bare 50 m cell anywhere in the basin.
	var metrics := _count_tree_metrics(vw)
	var dc := int(metrics["draw_calls"])
	var dc_est := vw.get_draw_call_estimate()
	var fs := vw.foliage_stats
	var mesh_surfaces := dc - int(metrics["multimesh_nodes"])
	var bare: Dictionary = vw.overworld.bare_cells() if vw.overworld != null else {"cells": 0, "bare": -1, "least": 0}
	_gate("P4-06",
		mesh_surfaces <= 120 and int(metrics["multimesh_nodes"]) <= 560 and dc == dc_est
		and int(metrics["unranged_multimeshes"]) == 0 and int(metrics["shadow_sets"]) <= 5 and int(metrics["omni_unculled"]) == 0
		and int(metrics["omni_total"]) >= 4 and int(metrics["omni_shadowed"]) == 0
		and int(metrics["confetti_cubes"]) == 0
		and int(fs.get("trees", 0)) >= TREES_MIN and int(fs.get("cover_patches", 0)) >= 6000 and int(fs.get("undergrowth", 0)) >= 300
		and int(bare["cells"]) >= 90 and int(bare["bare"]) == 0,
		"Voxel scene budget: <= 120 mesh surfaces, <= 560 MultiMeshes (all ranged but <= 5 shadow sets), 0 unculled or shadowed lamps, 0 confetti, flora, 0 bare 50 m cells",
		"mesh_surfaces=%d multimeshes=%d (unranged=%d shadow_sets=%d) omnis=%d (unculled=%d shadowed=%d) confetti=%d trees=%d cover=%d undergrowth=%d cells50=%d bare=%d least=%d" % [
			mesh_surfaces, int(metrics["multimesh_nodes"]), int(metrics["unranged_multimeshes"]), int(metrics["shadow_sets"]),
			int(metrics["omni_total"]), int(metrics["omni_unculled"]), int(metrics["omni_shadowed"]),
			int(metrics["confetti_cubes"]), int(fs.get("trees", 0)), int(fs.get("cover_patches", 0)), int(fs.get("undergrowth", 0)),
			int(bare["cells"]), int(bare["bare"]), int(bare["least"]),
		],
		"ms=%d|omni=%d|trees=%d|bare=%d" % [mesh_surfaces, int(metrics["omni_total"]), int(fs.get("trees", 0)), int(bare["bare"])])

	# P4-06c, the planted fault: a wood that lost its commonest kind alone would fall through TREES_MIN.
	var kinds := {}
	var planted := {}
	vw.overworld._scatter_flora(planted, Rect2i(0, 0, int(512.0 / VoxelOverworld.SCATTER_M), int(512.0 / VoxelOverworld.SCATTER_M)), Rect2(-253.0, -253.0, 506.0, 506.0))
	for key: String in planted:
		var kind := key.get_slice("|", 2)
		if vw.overworld.bank.is_tree(kind):
			kinds[kind] = int(kinds.get(kind, 0)) + (planted[key] as Array).size()
	var commonest := 0
	for kind2: String in kinds:
		commonest = maxi(commonest, int(kinds[kind2]))
	_gate("P4-06c", kinds.size() >= 20 and int(fs.get("trees", 0)) - commonest < TREES_MIN,
		"The floor is close enough to notice one lost kind of tree",
		"%d kinds, the commonest %d trees" % [kinds.size(), commonest], "%d|%d" % [kinds.size(), commonest])

	# P4-06b: the barrow is drawn in pieces (one a room's breadth, so that a lens inside draws only what it faces). They
	# count for nothing outside: no piece is shown while nobody is in the level. Inside, what one view holds has a limit.
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.far = 4000.0
	root.add_child(cam)
	cam.make_current()
	var up := Vector3(0.0, 1.7, 0.0)
	var out_of := (p_barrow - p_vil) * Vector3(1, 0, 1)
	var outside := {
		"square": await _pieces(vw, cam, p_vil + up, p_barrow + up),
		"mill": await _pieces(vw, cam, p_mill + up, p_barrow + up),
		"mouth, away": await _pieces(vw, cam, p_barrow + up - out_of.normalized() * 3.0, p_vil + up),
		"mouth, in": await _pieces(vw, cam, p_barrow + up - out_of.normalized() * 3.0, p_barrow + up),
	}
	var in_at: Vector3 = vw.dungeon_entrance_world() + up
	var hero_at: Vector3 = vw.dungeon_hero_world() + up
	var inside := {
		"entrance": await _pieces(vw, cam, in_at, hero_at),
		"reliquary": await _pieces(vw, cam, hero_at, in_at),
		"reliquary, away": await _pieces(vw, cam, hero_at, hero_at * 2.0 - in_at),
	}
	var gone: Dictionary = await _pieces(vw, cam, p_vil + up, p_barrow + up)      # and he is out again
	# Planted: with nothing hiding them they are shown outside (so the gate can fail), and what the far plane alone did.
	for vis: Node in vw.find_children("DungeonVisuals", "Node3D", true, false):
		(vis as Node3D).visible = true
	vw.set_process(false)
	var bare_out: Dictionary = await _pieces(vw, cam, p_barrow + up, p_barrow + up + Vector3(50.0, 0.0, 0.0))
	vw.set_process(true)
	await _settle(2)
	cam.queue_free()
	var shown_out := int(gone.shown)
	for k: String in outside:
		shown_out += int(outside[k].shown)
	var most_in := 0
	var least_in := 1 << 30
	for k2: String in inside:
		most_in = maxi(most_in, int(inside[k2].seen))
		least_in = mini(least_in, int(inside[k2].shown))
	_gate("P4-06b", int(gone.all) > 20 and shown_out == 0 and least_in == int(gone.all) and most_in <= BARROW_VIEW_MAX and int(bare_out.shown) == int(gone.all),
		"The barrow's pieces: none shown from the square, the mill or its mouth; all there inside, at most %d in one view" % BARROW_VIEW_MAX,
		"outside=%s inside=%s after=%s planted=%s" % [outside, inside, gone, bare_out],
		"%d|%d|%d" % [int(gone.all), shown_out, most_in])

	# P4-07: 2 km Ringed Mountain Vista Extends >= 900 m on ALL 4 Cardinal Directions!
	var vista_mi := vw.find_child("MountainHorizonVista2km", true, false) as MeshInstance3D
	var vista_aabb := vista_mi.get_aabb() if vista_mi != null else AABB()
	var vista_ok := (
		vista_mi != null
		and vista_aabb.position.x <= -900.0 and vista_aabb.end.x >= 900.0
		and vista_aabb.position.z <= -900.0 and vista_aabb.end.z >= 900.0
		and vista_aabb.end.y >= 80.0
	)
	_gate("P4-07", vista_ok,
		"2 km ringed mountain horizon vista surrounds all 4 cardinal directions (>= 900 m radius)",
		"aabb_min=%s aabb_max=%s" % [str(vista_aabb.position), str(vista_aabb.end)],
		"%.0f|%.0f" % [vista_aabb.size.x, vista_aabb.end.y])

	# P4-08: Phase 6B Ground-Snapped Combat Anchors & Road/River Splines Exposed
	var anchors_6b := vw.get_combat_anchors()
	var req_6b := ["village_training_yard", "watchtower_bandit_camp", "deepwood_wolf_pack", "woodland_stags"]
	var all_6b_ok := true
	for k: String in req_6b:
		if not anchors_6b.has(k):
			all_6b_ok = false
			continue
		var c: Vector3 = (anchors_6b[k] as Dictionary).get("center", Vector3.INF) as Vector3
		if not c.is_finite() or absf(c.y - vw.ground_y_at(c.x, c.z)) > 0.15:
			all_6b_ok = false
	var roads := vw.get_road_splines()
	var river := vw.get_river_spline()
	_gate("P4-08", all_6b_ok and roads.size() == 6 and river.size() >= 40,
		"Phase 6B combat anchors (4), 6 Catmull-Rom road splines & river spline grounded cleanly",
		"anchors=%d roads=%d river_pts=%d" % [anchors_6b.size(), roads.size(), river.size()],
		"%d|%d|%d" % [anchors_6b.size(), roads.size(), river.size()])

	# Print exact district & Phase 6B anchor telemetry for downstream Phase 6B handoff!
	print("  [INFO] Districts: Village=%s Bridge=%s Mill=%s Barn=%s Stones=%s Watchtower=%s Barrow=%s Quarry=%s" % [
		str(p_vil), str(p_br), str(p_mill), str(p_farm), str(p_stones), str(p_wt), str(p_barrow), str(p_quarry),
	])
	print("  [INFO] Phase 6B Combat Anchors: TrainingYard=%s BanditCamp=%s WolfPack=%s Stags=%s" % [
		str((anchors_6b["village_training_yard"] as Dictionary)["center"]),
		str((anchors_6b["watchtower_bandit_camp"] as Dictionary)["center"]),
		str((anchors_6b["deepwood_wolf_pack"] as Dictionary)["center"]),
		str((anchors_6b["woodland_stags"] as Dictionary)["center"]),
	])

	var digest_1 := vw.get_landscape_digest()
	var flora_digest_1 := String(fs.get("digest_hex", ""))

	# Clean teardown of Build #1
	vw.queue_free()
	await _settle(4)
	var orph_1 := _orphan_count() - _base_orphans

	# ------------------------------------------------------------------
	# Build #2: Determinism Check (Must Produce Bit-Identical SHA-256!)
	# ------------------------------------------------------------------
	var run2 := _build_full_valley_world(42)
	var vw2: ValleyWorld = run2["world"] as ValleyWorld
	await _settle(3)
	await _grown(vw2)
	var digest_2 := vw2.get_landscape_digest()
	var flora_digest_2 := String(vw2.foliage_stats.get("digest_hex", ""))
	var dc2 := vw2.get_draw_call_estimate()
	vw2.queue_free()
	await _settle(4)
	var orph_2 := _orphan_count() - _base_orphans

	_gate("P4-09",
		digest_1.length() == 64 and digest_1 == digest_2 and flora_digest_1 == flora_digest_2 and dc == dc2,
		"Consecutive full ValleyWorld builds produce 100% bit-identical landscape & flora SHA-256 digests",
		"digest=%s dc=%d/%d" % [digest_1.substr(0, 16), dc, dc2],
		digest_1)

	_PropMats.clear_cache()
	await _settle(2)
	var final_orph := _orphan_count() - _base_orphans
	_gate("P4-10", orph_1 == 0 and orph_2 == 0 and final_orph == 0,
		"Full ValleyWorld visual + foliage + physics + dungeon teardowns leave 0 leaked orphan nodes",
		"orph1=%d orph2=%d final=%d" % [orph_1, orph_2, final_orph],
		"orph=%d" % final_orph)

	var suite_digest := "\n".join(_digest_parts).sha256_text()
	print("==========================================================================")
	print("PHASE4_VALLEY_DIGEST=%s" % suite_digest)
	print("PHASE4_VALLEY_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	print("==========================================================================")
	quit(0 if _failed == 0 else 1)
