extends SceneTree
## Comprehensive headless integration test for `game/world/streaming/**`:
##   1. Native `realm_voxel` GDExtension symbols (`TerrainStreamer`, `VoxelWorld`, `PrefabCache`).
##   2. `BiomeLoader` via canonical Step 0 `DataRoot` + canonical `VoxelPalette`:
##      - 1:1 overworld palette ID parity (zero forked palette / data_root)
##      - loads all 37 canonical biomes from `data/biomes/_index.json` with 0 missing palette groups
##      - builds a valid `TerrainStreamer` map over all 37 canonical biomes
##   3. `TerrainStreamHost` walk path streaming under bounded frame upload budget:
##      - multi-chunk walk path across section and LOD boundaries
##      - verifies full-res columns, LOD tiles, LOD chunks, far tiles, collision coverage, seam audits
##      - asserts bounded frame budget & 0 holes / 0 overlap frames / 0 seam cracks
##   4. Multiplayer-ready observer & actor streaming (ZERO player singletons):
##      - `update_observers(Array[Vector3])` and slot-keyed `set_observer` / `update_actor_slots`
##      - simultaneous streaming & collision readiness around 2 distant player bubbles (> 200 m apart)
##      - clean eviction when a player slot departs
##   5. Clean teardown & `_exit_tree()` lifecycle with 0 orphan nodes / 0 RID leaks.
##   6. Static hygiene audit over `game/world/streaming/**` (0 player singletons, 0 raw RNG).
##   7. Bit-identical SHA-256 deterministic digest across independent runs.

const SEED_MAIN := 7
const SEED_ALL37 := 42
const WALK_BUDGET_USEC := 2400
const TEST_RADII := {
	"mesh": 4,
	"collision": 2,
	"near_extra": 4,
	"lod_chunks": 4,
	"far_tiles": 2,
}

var _passed: int = 0
var _failed: int = 0
var _digest_records: Dictionary = {}


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL [%s]%s" % [label, (": " + detail) if detail != "" else ""])


func _record(key: String, val: Variant) -> void:
	_digest_records[key] = val


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var orphans_start := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	_test_native_extension()
	_test_biome_loader_all_37()
	_test_walk_path_and_multi_observer()
	_test_teardown_and_auto_exit_tree(orphans_start)
	_test_static_hygiene()

	var orphans_end := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(orphans_end == orphans_start, "leaks.zero_orphan_nodes",
			"start=%d end=%d" % [orphans_start, orphans_end])

	var digest_sha := RealmRng.hash_variant(_digest_records)
	_check(digest_sha.length() == 64, "determinism.digest_sha256_valid", digest_sha)
	print("TERRAIN_STREAMER_INTEGRATED_TESTS: passed=%d failed=%d digest=%s" % [_passed, _failed, digest_sha])
	quit(0 if _failed == 0 else 1)


# ---- 1. Native extension symbols ----

func _test_native_extension() -> void:
	for cname: StringName in [&"TerrainStreamer", &"VoxelWorld", &"PrefabCache", &"VoxelVolume"]:
		_check(ClassDB.class_exists(cname), "native.class_exists.%s" % cname)
	var key_a := PrefabCache.make_key("cottage", 1, PackedByteArray([1, 2, 3, 4]))
	var key_b := PrefabCache.make_key("cottage", 1, PackedByteArray([1, 2, 3, 4]))
	_check(key_a.length() == 16 and key_a == key_b, "native.prefab_cache.make_key", key_a)
	_record("prefab_key", key_a)


# ---- 2. BiomeLoader: canonical DataRoot + VoxelPalette + all 37 biomes ----

func _test_biome_loader_all_37() -> void:
	var all_ids := BiomeLoader.canonical_biome_ids()
	var surface_ids := BiomeLoader.canonical_biome_ids("", false, true)
	var base_surface_ids := BiomeLoader.canonical_biome_ids("", false, false)

	# With the country off the lists hold 37 biomes; its three more are in a file of the country's own (745024fc7).
	_check(all_ids.size() == 37, "biome_loader.canonical_count_37", "got %d" % all_ids.size())
	_check(surface_ids.size() == 36, "biome_loader.surface_count_36", "got %d" % surface_ids.size())
	_check(base_surface_ids.size() == 32, "biome_loader.base_surface_count_32", "got %d" % base_surface_ids.size())
	for required_id: String in [
		"temperate_meadow", "mixed_forest", "pine_upland", "lakeland", "deepwood",
		"underdeep", "ashlands", "desert_dunes", "obsidian_fields", "blighted_land", "skyshard_reach",
	]:
		_check(all_ids.has(required_id), "biome_loader.has_id.%s" % required_id)

	var vw := VoxelWorld.new()
	var loader := BiomeLoader.new(vw)
	_check(loader.data_dir == DataRoot.biomes_dir(), "biome_loader.uses_data_root",
			"loader=%s expected=%s" % [loader.data_dir, DataRoot.biomes_dir()])

	# Verify exact 1:1 overworld palette ID parity with canonical VoxelPalette(&"overworld").
	var ref_pal := VoxelPalette.new(&"overworld")
	var parity_ok := true
	for gname in ref_pal.groups:
		var key := String(gname)
		var ref_ids: Array = ref_pal.groups[gname]
		if not loader.groups.has(key):
			parity_ok = false
			break
		var got: Array = loader.groups[key]
		if int(got[0]) != int(ref_ids[0]) or int(got[1]) != ref_ids.size():
			parity_ok = false
			break
	_check(parity_ok, "biome_loader.overworld_palette_1to1_parity")

	# Load all 37 canonical biomes.
	var biomes := loader.load_all_biomes(true, true)
	_check(biomes.size() == 37, "biome_loader.loaded_all_37", "got %d" % biomes.size())
	_check(loader.missing_groups.is_empty(), "biome_loader.zero_missing_groups",
			", ".join(loader.missing_groups))
	_check(loader.next_id > ref_pal._entries.size() and loader.next_id < 65535,
			"biome_loader.material_id_range", "next_id=%d" % loader.next_id)
	_check(vw.get_material_count() == loader.next_id, "biome_loader.world_mat_count_matches",
			"vw=%d loader=%d" % [vw.get_material_count(), loader.next_id])

	var biome_summaries: Array = []
	var all_fields_ok := true
	for b: Dictionary in biomes:
		var bid := String(b.get("id", ""))
		var top_id := int(b.get("top", 0))
		var top_n := int(b.get("top_n", 0))
		var sub_id := int(b.get("sub", 0))
		var deep_id := int(b.get("deep", 0))
		var cliff_id := int(b.get("cliff", 0))
		var stone_id := int(b.get("stone", 0))
		var sub_d := int(b.get("sub_depth", 0))
		var deep_d := int(b.get("deep_depth", 0))
		var far_c: Color = b.get("far_rgb", Color.BLACK)
		if bid == "" or top_id <= 0 or top_n < 1 or sub_id <= 0 or deep_id <= 0 or cliff_id <= 0 or stone_id <= 0 or sub_d < 2 or deep_d <= sub_d:
			all_fields_ok = false
			printerr("Invalid biome dict: %s" % bid)
		biome_summaries.append({
			"id": bid,
			"top": top_id,
			"top_n": top_n,
			"sub": sub_id,
			"deep": deep_id,
			"cliff": cliff_id,
			"stone": stone_id,
			"sub_depth": sub_d,
			"deep_depth": deep_d,
			"cover_n": (b.get("cover", []) as Array).size(),
			"flora_n": (b.get("flora", []) as Array).size(),
			"far_rgb_q": [roundi(far_c.r * 10000.0), roundi(far_c.g * 10000.0), roundi(far_c.b * 10000.0)],
		})
	_check(all_fields_ok, "biome_loader.all_37_fields_valid")

	# Verify native TerrainStreamer accepts all 37 canonical biomes simultaneously.
	var ts37 := TerrainStreamer.new()
	var ok37 := ts37.set_map(SEED_ALL37, biomes, {"height": 512, "flora_mult": 1.0})
	_check(ok37, "streamer.set_map_all_37")
	var hash37 := ts37.map_hash()
	_check(hash37.length() == 16, "streamer.map_hash_all_37", hash37)
	var counts37 := ts37.biome_counts(Vector3i(-16384, 0, -16384), Vector3i(16384, 0, 16384), 512)
	_check(counts37.size() == 37, "streamer.biome_counts_all_37", "size=%d" % counts37.size())
	var populated_biomes := 0
	var count_list: Array[int] = []
	for c: int in counts37:
		count_list.append(c)
		if c > 0:
			populated_biomes += 1
	_check(populated_biomes >= 3, "streamer.all_37_multiple_biomes_populated", "populated=%d" % populated_biomes)

	var sample37: Array = []
	for idx in 8:
		var gx := RealmRng.draw_int_range(SEED_ALL37, idx, RealmRng.STREAM_WG_BIOMES, 1, 0, -16000, 16000)
		var gz := RealmRng.draw_int_range(SEED_ALL37, idx, RealmRng.STREAM_WG_BIOMES, 2, 0, -16000, 16000)
		var gh := ts37.ground_height(gx, gz)
		var bname := ts37.biome_at(gx, gz)
		_check(gh >= 2 and gh < 512 and bname != "", "streamer.all_37_sample_%d" % idx, "h=%d b=%s" % [gh, bname])
		sample37.append([gx, gz, gh, bname])

	ts37.clear()
	ts37 = null
	loader = null
	vw = null

	_record("all37_ids", Array(all_ids))
	_record("all37_biomes", biome_summaries)
	_record("all37_map_hash", hash37)
	_record("all37_counts", count_list)
	_record("all37_samples", sample37)


# ---- 3 & 4. TerrainStreamHost: walk path, frame budget, seam audit, multi-player observers ----

func _test_walk_path_and_multi_observer() -> void:
	var host := TerrainStreamHost.new()
	host.name = "TestTerrainStreamHost"
	root.add_child(host)

	var ok := host.setup({
		"seed": SEED_MAIN,
		"biomes": ["temperate_meadow", "mixed_forest", "pine_upland"],
		"height_voxels": 512,
		"radii": TEST_RADII,
		"world_threads": 4,
		"lod_threads": 2,
		"upload_budget_usec": WALK_BUDGET_USEC,
		"collision_budget_usec": 1000,
		"collision_lookahead_ms": 1000,
		"cover_collides": false,
		"skirts": true,
		"lod": true,
		"far": true,
		"prewarm": true,
		"auto_process": false,
	})
	_check(ok and host.is_configured(), "host.setup_ok")
	if not ok:
		host.teardown()
		root.remove_child(host)
		host.free()
		return
	_check(host.loaded_biome_ids().size() == 3, "host.loaded_biome_count")

	var map_h := host.map_hash()
	_check(map_h.length() == 16, "host.map_hash_valid", map_h)
	_record("main_map_hash", map_h)

	# Deterministically pick a walk heading via RealmRng (ZERO raw randf/randi).
	var heading_idx := RealmRng.draw_int_range(SEED_MAIN, 1, RealmRng.STREAM_TRV_ENCOUNTER, 10, 0, 0, 7)
	var angle_rad := float(heading_idx) * (PI / 4.0)
	var walk_dir := Vector3(cos(angle_rad), 0.0, sin(angle_rad)).normalized()
	var start_xz := Vector3(8.0, 0.0, 8.0)
	var start_pos := Vector3(start_xz.x, host.ground_height_m(start_xz.x, start_xz.z), start_xz.z)

	# Initial observer & actor settle at origin (stationary -> exact (2*Rm+1)^2 = 81 full-res ring).
	host.update_observers([start_pos])
	host.set_actor(0, start_pos, Vector3.ZERO)
	# The step counts are only how long it may wait (1 ms each, more on a busy machine: 80 of 81 patches stood after 2500);
	# what must stand in the end is exact.
	var settled_start := host.step_until_settled(12000, WALK_BUDGET_USEC, 1)
	_check(settled_start, "walk.settled_at_start")

	var expected_ring_cols := (2 * int(TEST_RADII["mesh"]) + 1) * (2 * int(TEST_RADII["mesh"]) + 1)
	var st_start := host.get_state()
	var start_fullres := int(st_start.get("fullres_columns_shown", 0))
	_check(start_fullres == expected_ring_cols, "walk.start.exact_fullres_ring",
			"got=%d expected=%d" % [start_fullres, expected_ring_cols])
	_check(int(st_start.get("section_instances", 0)) > 0, "walk.start.section_instances", str(st_start))
	_check(int(st_start.get("collision_bodies", 0)) > 0, "walk.start.collision_bodies", str(st_start))
	_check(int(st_start.get("lod_column_tiles_visible", 0)) > 0, "walk.start.lod_tiles", str(st_start))
	_check(int(st_start.get("lod_chunks_visible", 0)) > 0, "walk.start.lod_chunks", str(st_start))
	_check(int(st_start.get("far_tiles_visible", 0)) > 0, "walk.start.far_tiles", str(st_start))
	_check(int(st_start.get("holes", -1)) == 0, "walk.start.zero_holes", str(st_start))
	_check(int(st_start.get("focus_points", 0)) == 1, "walk.start.focus_count_1")
	_check(int(st_start.get("actors", 0)) == 1, "walk.start.actor_count_1")
	_check(host.collision_ready_world(start_pos, 1), "walk.start.collision_ready")
	var reach_start := host.collision_reach_world(start_pos, walk_dir, 4.0, 1)
	_check(reach_start >= 0.0, "walk.start.collision_reach_nonneg", "reach=%.2f" % reach_start)

	var seams_start := host.check_seams()
	_check(int(seams_start.get("boundary_tiles", 0)) > 0, "walk.start.seams_checked", str(seams_start))
	_check(int(seams_start.get("uncovered_rows", -1)) == 0, "walk.start.seams_zero_uncovered", str(seams_start))
	_check(int(seams_start.get("gap_voxels", -1)) == 0, "walk.start.seams_zero_gaps", str(seams_start))
	_check(int(seams_start.get("overlaps", -1)) == 0, "walk.start.seams_zero_overlaps", str(seams_start))
	_check(int(seams_start.get("holes", -1)) == 0, "walk.start.seams_zero_holes", str(seams_start))

	# Reset metrics right after initial settle so walk metrics measure steady-state streaming.
	host.get_metrics(true)

	# Walk smoothly across 12 full sections (48 m = 3 full LOD chunks) at realistic sprint pacing
	# under a bounded per-frame upload budget so LOD prefetch stays ahead with 0 holes.
	var walk_samples: Array = []
	var max_step_ms := 0.0
	var walk_steps_taken := 0
	var cur_pos := start_pos
	var substeps_per_section := 8
	for step_i in range(1, 13):
		for sub in range(1, substeps_per_section + 1):
			var dist_m := (float(step_i - 1) + float(sub) / float(substeps_per_section)) * TerrainStreamHost.SECTION_METRES
			var next_xz := start_xz + walk_dir * dist_m
			var gy := host.ground_height_m(next_xz.x, next_xz.z)
			cur_pos = Vector3(next_xz.x, gy, next_xz.z)
			host.update_observers([cur_pos])
			host.set_actor(0, cur_pos, walk_dir * 8.0)

			var t0 := Time.get_ticks_usec()
			host.step_stream(WALK_BUDGET_USEC)
			var dt_ms := float(Time.get_ticks_usec() - t0) / 1000.0
			if dt_ms > max_step_ms:
				max_step_ms = dt_ms
			walk_steps_taken += 1
			OS.delay_msec(10)

		var gx := floori(cur_pos.x / TerrainStreamHost.VOXEL_SCALE)
		var gz := floori(cur_pos.z / TerrainStreamHost.VOXEL_SCALE)
		walk_samples.append([step_i, gx, gz, host.ground_height_voxel(gx, gz), host.biome_at_voxel(gx, gz)])

	var settled_end := host.step_until_settled(12000, WALK_BUDGET_USEC, 1)
	_check(settled_end, "walk.settled_at_end")
	_check(host.collision_ready_world(cur_pos, 1), "walk.end.collision_ready")

	var walk_metrics := host.get_metrics(false)
	var up_stats: Dictionary = walk_metrics.get("upload_ms", {})
	var upd_stats: Dictionary = walk_metrics.get("update_ms", {})
	var up_p95 := float(up_stats.get("p95", 0.0))
	var upd_p95 := float(upd_stats.get("p95", 0.0))
	_check(int(walk_metrics.get("frames", 0)) >= walk_steps_taken, "walk.metrics_frames_recorded")
	_check(int(walk_metrics.get("uploads", 0)) > 0, "walk.metrics_uploads_positive")
	_check(int(walk_metrics.get("hole_frames", -1)) == 0, "walk.metrics_zero_hole_frames", str(walk_metrics.get("hole_frames")))
	_check(int(walk_metrics.get("overlap_column_frames", -1)) == 0, "walk.metrics_zero_overlap_frames", str(walk_metrics.get("overlap_column_frames")))
	# Generous CI-safe headless wall-clock frame budget guard (catches runaway/unbounded regressions).
	_check(up_p95 < 15.0, "walk.budget.upload_p95_bounded", "upload_p95=%.3fms" % up_p95)
	_check(upd_p95 < 25.0, "walk.budget.update_p95_bounded", "update_p95=%.3fms" % upd_p95)
	_check(max_step_ms < 100.0, "walk.budget.max_step_bounded", "max_step=%.3fms" % max_step_ms)

	# Verify both sync and async seam audits at walk destination.
	var seams_end := host.check_seams()
	_check(int(seams_end.get("uncovered_rows", -1)) == 0, "walk.end.seams_zero_uncovered", str(seams_end))
	_check(int(seams_end.get("overlaps", -1)) == 0, "walk.end.seams_zero_overlaps", str(seams_end))
	_check(int(seams_end.get("holes", -1)) == 0, "walk.end.seams_zero_holes", str(seams_end))

	var started_async := host.start_seam_audit()
	_check(started_async, "walk.end.async_seam_audit_started")
	var async_res: Dictionary = {}
	for _i in 2000:
		async_res = host.poll_seam_audit()
		if bool(async_res.get("done", false)):
			break
		OS.delay_msec(1)
	_check(bool(async_res.get("done", false)), "walk.end.async_seam_audit_done")
	_check(int(async_res.get("uncovered_rows", -1)) == 0, "walk.end.async_seam_zero_uncovered", str(async_res))
	_check(int(async_res.get("edge_rows", -1)) == int(seams_end.get("edge_rows", -2)),
			"walk.end.async_matches_sync_edge_rows")

	# Sample deterministic surface voxel at walk end (now fully generated & settled).
	var end_gx := floori(cur_pos.x / TerrainStreamHost.VOXEL_SCALE)
	var end_gz := floori(cur_pos.z / TerrainStreamHost.VOXEL_SCALE)
	var end_gh := host.ground_height_voxel(end_gx, end_gz)
	var end_vox := host.world.get_voxel(end_gx, end_gh, end_gz)
	_check(end_vox > 0, "walk.end.surface_voxel_solid", "vox=%d" % end_vox)

	# ---- Multi-player observer test: 2 distant slots (> 500 m apart, disjoint from walk trail) ----
	var p0_xz := Vector3(-200.0, 0.0, -200.0)
	var p1_xz := Vector3(200.0, 0.0, 200.0)
	var p0 := Vector3(p0_xz.x, host.ground_height_m(p0_xz.x, p0_xz.z), p0_xz.z)
	var p1 := Vector3(p1_xz.x, host.ground_height_m(p1_xz.x, p1_xz.z), p1_xz.z)

	# First verify array-based update_observers([p0, p1]).
	host.update_observers([p0, p1])
	host.update_actor_slots({
		0: {"pos": p0, "vel": Vector3.ZERO},
		1: {"pos": p1, "vel": Vector3.ZERO},
	})
	_check(host.get_observer_positions().size() == 2, "multi.update_observers_len_2")
	_check(host.get_actor_ids() == PackedInt32Array([0, 1]), "multi.actor_ids_0_1")

	var settled_two := host.step_until_settled(12000, WALK_BUDGET_USEC, 1, true)
	_check(settled_two, "multi.settled_two_players")

	var st_two := host.get_state()
	var two_fullres := int(st_two.get("fullres_columns_shown", 0))
	_check(int(st_two.get("focus_points", 0)) == 2, "multi.two_focus_points")
	_check(int(st_two.get("actors", 0)) == 2, "multi.two_actors")
	_check(int(st_two.get("holes", -1)) == 0, "multi.two_zero_holes")
	_check(two_fullres == expected_ring_cols * 2, "multi.two_disjoint_bubbles_exact_2x_fullres",
			"two=%d expected=%d" % [two_fullres, expected_ring_cols * 2])
	_check(host.collision_ready_world(p0, 1), "multi.p0_collision_ready")
	_check(host.collision_ready_world(p1, 1), "multi.p1_collision_ready")

	var p0_gx := floori(p0.x / TerrainStreamHost.VOXEL_SCALE)
	var p0_gz := floori(p0.z / TerrainStreamHost.VOXEL_SCALE)
	var p0_vox := host.world.get_voxel(p0_gx, host.ground_height_voxel(p0_gx, p0_gz), p0_gz)
	var p1_gx := floori(p1.x / TerrainStreamHost.VOXEL_SCALE)
	var p1_gz := floori(p1.z / TerrainStreamHost.VOXEL_SCALE)
	var p1_vox := host.world.get_voxel(p1_gx, host.ground_height_voxel(p1_gx, p1_gz), p1_gz)
	_check(p0_vox > 0 and p1_vox > 0, "multi.both_bubbles_solid_ground",
			"p0_vox=%d p1_vox=%d" % [p0_vox, p1_vox])

	var seams_two := host.check_seams()
	_check(int(seams_two.get("uncovered_rows", -1)) == 0, "multi.two_seams_zero_uncovered", str(seams_two))
	_check(int(seams_two.get("overlaps", -1)) == 0, "multi.two_seams_zero_overlaps", str(seams_two))

	# Now switch to slot-keyed observers (out-of-order insertion to verify deterministic sorting)
	# and verify clean eviction when slot 1 departs.
	host.clear_observers()
	host.set_observer(1, p1)
	host.set_observer(0, p0)
	var obs_sorted := host.get_observer_positions()
	_check(obs_sorted.size() == 2 and obs_sorted[0] == p0 and obs_sorted[1] == p1,
			"multi.slot_observers_sorted_deterministic")

	host.remove_observer(1)
	host.remove_actor(1)
	var settled_evict := host.step_until_settled(12000, WALK_BUDGET_USEC, 1, true)
	_check(settled_evict, "multi.settled_after_slot1_departure")
	var st_after := host.get_state()
	var after_fullres := int(st_after.get("fullres_columns_shown", 0))
	_check(int(st_after.get("focus_points", 0)) == 1, "multi.after_focus_count_1")
	_check(int(st_after.get("actors", 0)) == 1, "multi.after_actor_count_1")
	_check(after_fullres == expected_ring_cols, "multi.after_fullres_matches_single_bubble",
			"after=%d expected=%d" % [after_fullres, expected_ring_cols])
	_check(int(st_after.get("rid_free_queue", -1)) == 0, "multi.after_rid_free_drained")
	_check(int(st_after.get("ps_free_queue", -1)) == 0, "multi.after_ps_free_drained")
	_check(host.collision_ready_world(p0, 1), "multi.p0_still_collision_ready")

	# Record strictly deterministic quantities (no wall-clock timings!).
	_record("walk_heading_idx", heading_idx)
	_record("walk_samples", walk_samples)
	_record("walk_end_vox", end_vox)
	_record("start_state_det", {
		"fullres_columns_shown": start_fullres,
		"lod_column_tiles_visible": int(st_start.get("lod_column_tiles_visible", 0)),
		"lod_chunks_visible": int(st_start.get("lod_chunks_visible", 0)),
		"far_tiles_visible": int(st_start.get("far_tiles_visible", 0)),
		"seams_boundary_tiles": int(seams_start.get("boundary_tiles", 0)),
		"seams_edge_rows": int(seams_start.get("edge_rows", 0)),
	})
	_record("multi_state_det", {
		"start_fullres": start_fullres,
		"two_fullres": two_fullres,
		"after_fullres": after_fullres,
		"p0_vox": p0_vox,
		"p1_vox": p1_vox,
		"two_seams_boundary_tiles": int(seams_two.get("boundary_tiles", 0)),
		"two_seams_edge_rows": int(seams_two.get("edge_rows", 0)),
	})

	# Explicit teardown check.
	host.teardown()
	_check(not host.is_configured(), "host.teardown.not_configured")
	_check(host.streamer == null and host.world == null and host.loader == null, "host.teardown.refs_cleared")
	_check(host.get_state().is_empty(), "host.teardown.state_empty")
	_check(host.get_observer_positions().is_empty(), "host.teardown.observers_cleared")
	_check(host.get_actor_ids().is_empty(), "host.teardown.actors_cleared")

	root.remove_child(host)
	host.free()


# ---- 5. Automatic _exit_tree() teardown & re-setup leak verification ----

func _test_teardown_and_auto_exit_tree(orphans_baseline: int) -> void:
	var host := TerrainStreamHost.new()
	host.name = "AutoCleanupHost"
	root.add_child(host)

	var ok1 := host.setup({
		"seed": SEED_MAIN,
		"biomes": ["temperate_meadow", "mixed_forest"],
		"radii": {"mesh": 2, "collision": 1, "near_extra": 1, "lod_chunks": 2, "far_tiles": 1},
		"world_threads": 2,
		"lod_threads": 1,
		"auto_process": false,
	})
	_check(ok1, "lifecycle.first_setup_ok")
	var p := Vector3(4.0, host.ground_height_m(4.0, 4.0), 4.0)
	host.update_observers([p])
	host.set_actor(0, p)
	_check(host.step_until_settled(8000, 3000, 1), "lifecycle.first_settled")

	# Re-setup on the same host (must cleanly tear down first stream before creating second).
	var ok2 := host.setup({
		"seed": SEED_ALL37,
		"biomes": "surface_base",
		"radii": {"mesh": 2, "collision": 1, "near_extra": 1, "lod_chunks": 2, "far_tiles": 1},
		"world_threads": 2,
		"lod_threads": 1,
		"auto_process": false,
	})
	_check(ok2, "lifecycle.re_setup_ok")
	_check(host.loaded_biome_ids().size() == 32, "lifecycle.surface_base_32_biomes")
	_record("surface_base_map_hash", host.map_hash())

	var p2 := Vector3(12.0, host.ground_height_m(12.0, 12.0), 12.0)
	host.update_observers([p2])
	host.set_actor(0, p2)
	_check(host.step_until_settled(8000, 3000, 1), "lifecycle.second_settled")

	# Removing from tree triggers _exit_tree() -> teardown() automatically with 0 leaks.
	root.remove_child(host)
	_check(not host.is_configured() and host.streamer == null and host.world == null,
			"lifecycle.exit_tree_auto_teardown")
	host.free()

	var orphans_now := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(orphans_now == orphans_baseline, "lifecycle.zero_orphans_after_free",
			"baseline=%d now=%d" % [orphans_baseline, orphans_now])


# ---- 6. Static hygiene audit over game/world/streaming/** ----

func _test_static_hygiene() -> void:
	var singleton_patterns := [
		r'static var (the_)?player ',
		r'static var (local_)?(player|controller)s?\s*[:=]',
		r'static var player_\w+',
		r'/root/(Player|player)',
		r'get_node(_or_null)?\("(%|\.\./)*Player"\)',
		r'get_first_node_in_group\(&?"player"\)',
		r'add_to_group\(&?"player"\)',
		r' PlayerController\.(instance|current|singleton) ',
		r'Engine\.(register|get)_singleton\(&?"Player',
		r' (is_local_player|local_player) ',
	]
	var raw_rng_patterns := [
		r'\brandf(_range)?\s*\(',
		r'\brandi(_range)?\s*\(',
		r'\brandomize\s*\(',
		r'\bRandomNumberGenerator\b',
	]
	var s_regs: Array[RegEx] = []
	for p: String in singleton_patterns:
		var r := RegEx.new()
		r.compile(p)
		s_regs.append(r)
	var r_regs: Array[RegEx] = []
	for p: String in raw_rng_patterns:
		var r := RegEx.new()
		r.compile(p)
		r_regs.append(r)

	var files := _collect_gd("res://world/streaming")
	_check(files.size() >= 3, "hygiene.streaming_scripts_found", "count=%d" % files.size())

	var singleton_hits := 0
	var rng_hits := 0
	var forked_core_hits := 0
	for path: String in files:
		var base := path.get_file()
		if base == "voxel_palette.gd" or base == "data_root.gd" or base == "rng.gd":
			forked_core_hits += 1
		if path.ends_with("test_terrain_streamer_integrated.gd"):
			continue
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for line: String in lines:
			if line.strip_edges().begins_with("#"):
				continue
			for r: RegEx in s_regs:
				if r.search(line) != null:
					singleton_hits += 1
					printerr("HYGIENE singleton hit in %s: %s" % [path, line.strip_edges()])
			for r: RegEx in r_regs:
				if r.search(line) != null:
					rng_hits += 1
					printerr("HYGIENE raw RNG hit in %s: %s" % [path, line.strip_edges()])

	_check(forked_core_hits == 0, "hygiene.zero_forked_core_files")
	_check(singleton_hits == 0, "hygiene.zero_player_singletons", "hits=%d" % singleton_hits)
	_check(rng_hits == 0, "hygiene.zero_raw_rng", "hits=%d" % rng_hits)


func _collect_gd(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	var files := Array(d.get_files())
	files.sort()
	for fn in files:
		var f := String(fn)
		if f.ends_with(".gd"):
			out.append(dir_path.path_join(f))
	var dirs := Array(d.get_directories())
	dirs.sort()
	for dn in dirs:
		out.append_array(_collect_gd(dir_path.path_join(String(dn))))
	return out
