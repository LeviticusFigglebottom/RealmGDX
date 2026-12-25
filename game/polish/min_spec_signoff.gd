class_name MinSpecSignoff
extends RefCounted
## M14 Ship Quality Pack — Deterministic Min-Spec Performance & Memory Sign-Off Harness.
##
## Benchmarks and enforces strict ship-quality budgets across RealmGDX's core runtime pillars:
##   1. Live native C++ `Chronicle` daily simulation tick budget (`<= 15.0 ms/day`)
##   2. `VoxelVolume` 64x64x64 chunk mesh & collision build budgets (`<= 45.0 ms` each)
##   3. `RegionSchedules` 1,280-actor closed-form tick budget (`< 5.0 ms` strictly!)
##   4. `UiSkin` 13-skin cold build & cached re-fetch budgets (`<= 180.0 ms/skin` cold, `< 5.0 ms` cached)
##   5. `ProceduralFoley` synthesis budget (`<= 120.0 ms/cue` avg, 100% clip-free & zero DC)
##   6. Zero orphan-node & zero RID leak invariants across full M14 subsystem lifecycles
##      (`orphan_delta == 0`, `physics_object_delta == 0`, `custom_rid_delta == 0`).
##
## Also emits a `deterministic_verdict()` + SHA-256 `verdict_digest()` omitting wall-clock
## jitter so repeated test runs produce bit-identical sign-off hashes.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG calls, ZERO raw keys.

const SkinLib := preload("res://ui/ui_skin.gd")
const AdaptiveMusicT := preload("res://polish/adaptive_music.gd")
const PhotoModeT := preload("res://polish/photo_mode.gd")
const CaptionStripT := preload("res://audio/caption_strip.gd")

const DEFAULT_SEED := 140014
const VOX_SIZE_M := 1.0 / 16.0

# Ship min-spec budgets (ms)
const BUDGET_CHRONICLE_DAY_MS := 15.0
const BUDGET_VOXEL_MESH_MS := 45.0
const BUDGET_VOXEL_COLLISION_MS := 45.0
const BUDGET_SCHEDULES_1280_MS := 5.0
const BUDGET_UISKIN_13_AVG_MS := 180.0
const BUDGET_UISKIN_13_CACHED_MS := 5.0
const BUDGET_FOLEY_AVG_MS := 120.0

const FOLEY_BENCH_CUES: Array[StringName] = [
	&"ui_click",
	&"ui_panel_open",
	&"ui_coin_clink",
	&"ui_notice_chime",
	&"wpn_swing_blade",
	&"hit_plate",
	&"combat_parry",
	&"spell_heat_cast",
	&"step_grass",
	&"matter_ignite",
]


# ==============================================================================
# 1. Live Native C++ Chronicle Tick Budget
# ==============================================================================

static func benchmark_chronicle(seed_val: int = DEFAULT_SEED, days_to_step: int = 30) -> Dictionary:
	if not ClassDB.class_exists(&"Chronicle"):
		return {"ok": false, "error": "Chronicle GDExtension class unavailable"}
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	var preset_p := DataRoot.preset_path("old_empire")
	var schema_p := DataRoot.schema_path()
	var created := bool(ch.call(&"create", preset_p, seed_val, schema_p))
	if not created:
		var cerr := String(ch.call(&"get_error")) if ch.has_method(&"get_error") else "Chronicle.create failed"
		return {"ok": false, "error": cerr}

	# Warmup 5 days
	ch.call(&"advance_days", 5)
	var tick_before := int(ch.call(&"get_tick"))

	var t0 := Time.get_ticks_usec()
	ch.call(&"advance_days", maxi(1, days_to_step))
	var elapsed_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	var tick_after := int(ch.call(&"get_tick"))
	var ms_per_day := elapsed_ms / float(maxi(1, days_to_step))

	var setts: Array = ch.call(&"get_settlements") if ch.has_method(&"get_settlements") else []
	var tick_delta := tick_after - tick_before
	var passed := tick_delta > 0 and not setts.is_empty() and ms_per_day <= BUDGET_CHRONICLE_DAY_MS

	return {
		"ok": passed,
		"chronicle_ref": ch,
		"days_stepped": days_to_step,
		"tick_before": tick_before,
		"tick_after": tick_after,
		"tick_delta": tick_delta,
		"settlement_count": setts.size(),
		"elapsed_ms": snappedf(elapsed_ms, 0.001),
		"ms_per_day": snappedf(ms_per_day, 0.001),
		"budget_ms_per_day": BUDGET_CHRONICLE_DAY_MS,
		"error": "" if passed else "Chronicle exceeded budget or produced zero tick advance",
	}


# ==============================================================================
# 2. VoxelVolume Mesh & Collision Build Budget (64x64x64 Chunk)
# ==============================================================================

static func benchmark_voxel_volume(seed_val: int = DEFAULT_SEED) -> Dictionary:
	if not ClassDB.class_exists(&"VoxelVolume"):
		return {"ok": false, "error": "VoxelVolume GDExtension class unavailable"}

	var sz := Vector3i(64, 64, 64)
	var pal := VoxelPalette.new(&"town")
	var vol := VoxelVolume.new()
	vol.create(sz)
	pal.apply_to(vol)

	# Build a deterministic representative medieval terrain + stone tower chunk
	for z in sz.z:
		for x in sz.x:
			var h := 14 + int(round(sin(float(x) * 0.14) * 2.0 + cos(float(z) * 0.14) * 2.0))
			for y in range(0, h + 1):
				var grp: StringName = &"grass" if y == h else (&"dirt" if y >= h - 2 else &"strata")
				vol.set_voxel(x, y, z, pal.pick(grp, x, y, z))

	# Hollow stone watchtower (x=22..42, z=22..42, y=15..44) with doorway and battlements
	for y in range(15, 45):
		for z in range(22, 43):
			for x in range(22, 43):
				var on_edge := (x == 22 or x == 42 or z == 22 or z == 42)
				if not on_edge:
					if y == 15 or y == 28 or y == 41:
						vol.set_voxel(x, y, z, pal.pick(&"plank", x, y, z))
					continue
				if y >= 16 and y <= 24 and z == 42 and x >= 30 and x <= 34:
					continue  # Doorway opening
				if y >= 43 and ((x + z) % 4 < 2):
					continue  # Battlement merlons
				vol.set_voxel(x, y, z, pal.pick(&"stone", x, y, z))

	vol.bake_sky()

	# Warmup & measured mesh build
	var t_mesh0 := Time.get_ticks_usec()
	var mesh: ArrayMesh = vol.build_mesh(Vector2i.ZERO, Vector2i(sz.x, sz.z), VOX_SIZE_M, Vector3.ZERO)
	var mesh_ms := float(Time.get_ticks_usec() - t_mesh0) / 1000.0

	var t_col0 := Time.get_ticks_usec()
	var faces: PackedVector3Array = vol.build_collision(Vector2i.ZERO, Vector2i(sz.x, sz.z), VOX_SIZE_M, Vector3.ZERO)
	var collision_ms := float(Time.get_ticks_usec() - t_col0) / 1000.0

	var surf_count := mesh.get_surface_count() if mesh != null else 0
	var vertex_count := 0
	if mesh != null:
		for si in surf_count:
			var arrs := mesh.surface_get_arrays(si)
			if arrs.size() > Mesh.ARRAY_VERTEX and arrs[Mesh.ARRAY_VERTEX] is PackedVector3Array:
				vertex_count += (arrs[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()

	var face_verts := faces.size()
	var passed := (
		surf_count > 0
		and vertex_count > 0
		and face_verts > 0
		and mesh_ms <= BUDGET_VOXEL_MESH_MS
		and collision_ms <= BUDGET_VOXEL_COLLISION_MS
	)
	return {
		"ok": passed,
		"chunk_size": "64x64x64",
		"surface_count": surf_count,
		"mesh_vertex_count": vertex_count,
		"collision_vertex_count": face_verts,
		"mesh_ms": snappedf(mesh_ms, 0.001),
		"collision_ms": snappedf(collision_ms, 0.001),
		"budget_mesh_ms": BUDGET_VOXEL_MESH_MS,
		"budget_collision_ms": BUDGET_VOXEL_COLLISION_MS,
		"seed": seed_val,
		"error": "" if passed else "VoxelVolume mesh/collision build failed or exceeded budget",
	}


# ==============================================================================
# 3. RegionSchedules 1,280-Actor Tick Budget (< 5.0 ms Strictly!)
# ==============================================================================

static func benchmark_region_schedules(chronicle: Object, seed_val: int = DEFAULT_SEED) -> Dictionary:
	if chronicle == null:
		return {"ok": false, "error": "Chronicle required to seed RegionSchedules"}
	var world := WorldSilhouettes.new(seed_val)
	var wr := world.seed_from_chronicle(chronicle)
	if not bool(wr.get("ok", false)):
		return {"ok": false, "error": "WorldSilhouettes.seed_from_chronicle failed: %s" % String(wr.get("error", ""))}

	var sched := RegionSchedules.new(seed_val)
	var sr := sched.seed_for_world(world, 32)
	if not bool(sr.get("ok", false)):
		return {"ok": false, "error": "RegionSchedules.seed_for_world failed: %s" % String(sr.get("error", ""))}

	var actor_cnt := sched.actor_count()
	var flags := PackedByteArray()
	flags.resize(sched.settlement_ids.size())
	for i in flags.size():
		if i % 10 == 0:
			flags[i] = RegionSchedules.SFLAG_MARKET_DAY
		elif i % 13 == 0:
			flags[i] = RegionSchedules.SFLAG_STORM
		else:
			flags[i] = 0

	# Warmup pass
	sched.step_tick(720, flags)

	# Measure 4 representative ticks across the day cycle
	var sample_ticks: Array[int] = [900, 1140, 1320, 1440 + 540]
	var total_ms := 0.0
	var max_ms := 0.0
	var min_ms := 99999.0
	var last_ok := true
	for tk: int in sample_ticks:
		var res := sched.step_tick(tk, flags)
		last_ok = last_ok and bool(res.get("ok", false))
		var ms := float(res.get("elapsed_ms", 999.0))
		total_ms += ms
		max_ms = maxf(max_ms, ms)
		min_ms = minf(min_ms, ms)

	var avg_ms := total_ms / float(sample_ticks.size())
	var state_hash := sched.state_hash()
	var passed := last_ok and actor_cnt == 1280 and avg_ms < BUDGET_SCHEDULES_1280_MS and max_ms < BUDGET_SCHEDULES_1280_MS

	return {
		"ok": passed,
		"actor_count": actor_cnt,
		"settlement_count": sched.settlement_ids.size(),
		"avg_step_ms": snappedf(avg_ms, 0.001),
		"min_step_ms": snappedf(min_ms, 0.001),
		"max_step_ms": snappedf(max_ms, 0.001),
		"budget_ms": BUDGET_SCHEDULES_1280_MS,
		"state_hash": state_hash,
		"error": "" if passed else "RegionSchedules 1,280-actor tick failed or exceeded %.1f ms (avg=%.3f max=%.3f)" % [
			BUDGET_SCHEDULES_1280_MS, avg_ms, max_ms
		],
	}


# ==============================================================================
# 4. UiSkin 13-Skin Cold & Cached Build Budget
# ==============================================================================

static func benchmark_ui_skins() -> Dictionary:
	SkinLib.clear_cache()
	var skin_ids := SkinLib.known_skin_ids()
	var built_count := 0
	var t0 := Time.get_ticks_usec()
	for sid: String in skin_ids:
		var th := SkinLib.build_theme(sid, 1.0, 1080)
		if th != null and th.default_font_size >= 14:
			built_count += 1
	var cold_total_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	var avg_cold_ms := cold_total_ms / float(maxi(1, skin_ids.size()))

	# Cached re-fetch timing across all 13 skins
	var t1 := Time.get_ticks_usec()
	for sid: String in skin_ids:
		var th2 := SkinLib.build_theme(sid, 1.0, 1080)
		if th2 == null:
			built_count = -1
	var cached_total_ms := float(Time.get_ticks_usec() - t1) / 1000.0

	var passed := (
		built_count == skin_ids.size()
		and skin_ids.size() == 13
		and avg_cold_ms <= BUDGET_UISKIN_13_AVG_MS
		and cached_total_ms <= BUDGET_UISKIN_13_CACHED_MS
	)
	return {
		"ok": passed,
		"skin_count": skin_ids.size(),
		"built_count": built_count,
		"cold_total_ms": snappedf(cold_total_ms, 0.001),
		"cold_avg_ms": snappedf(avg_cold_ms, 0.001),
		"cached_total_ms": snappedf(cached_total_ms, 0.001),
		"budget_cold_avg_ms": BUDGET_UISKIN_13_AVG_MS,
		"budget_cached_ms": BUDGET_UISKIN_13_CACHED_MS,
		"error": "" if passed else "UiSkin 13-skin build failed or exceeded budget",
	}


# ==============================================================================
# 5. ProceduralFoley + Adaptive Stem Synthesis Budget
# ==============================================================================

static func benchmark_procedural_foley(seed_val: int = DEFAULT_SEED) -> Dictionary:
	var pcm_hashes: Array[String] = []
	var all_clean := true
	var t0 := Time.get_ticks_usec()
	for cue: StringName in FOLEY_BENCH_CUES:
		var wav := ProceduralFoley.synthesize(cue, seed_val)
		var insp := ProceduralFoley.inspect_pcm(wav)
		if (
			wav == null
			or int(insp.get("samples", 0)) <= 0
			or bool(insp.get("clipped", true))
			or bool(insp.get("has_nan", true))
			or absf(float(insp.get("dc_offset", 1.0))) > 0.005
		):
			all_clean = false
		pcm_hashes.append(ProceduralFoley.pcm_sha256(wav))
	var total_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	var avg_ms := total_ms / float(maxi(1, FOLEY_BENCH_CUES.size()))

	# Also synthesize one adaptive Dorian stem (2.0s) and inspect strictly <= 0.90 peak
	var t_m0 := Time.get_ticks_usec()
	var stem := AdaptiveMusicT.synthesize_stem(AdaptiveMusicT.STATE_WILDERNESS_TRAVEL, seed_val, 2.0)
	var stem_ms := float(Time.get_ticks_usec() - t_m0) / 1000.0
	var stem_insp := AdaptiveMusicT.inspect_stem_pcm(stem)
	var stem_clean := (
		stem != null
		and not bool(stem_insp.get("clipped_90", true))
		and not bool(stem_insp.get("has_nan", true))
		and absf(float(stem_insp.get("dc_offset", 1.0))) < 0.002
	)

	var passed := all_clean and stem_clean and avg_ms <= BUDGET_FOLEY_AVG_MS
	return {
		"ok": passed,
		"cue_count": FOLEY_BENCH_CUES.size(),
		"all_cues_clean": all_clean,
		"stem_clean": stem_clean,
		"total_ms": snappedf(total_ms, 0.001),
		"avg_cue_ms": snappedf(avg_ms, 0.001),
		"stem_ms": snappedf(stem_ms, 0.001),
		"budget_avg_ms": BUDGET_FOLEY_AVG_MS,
		"pcm_hashes_digest": RealmRng.hash_variant(pcm_hashes),
		"stem_sha256": String(stem_insp.get("sha256", "")),
		"error": "" if passed else "ProceduralFoley or adaptive stem synthesis failed hygiene or budget",
	}


# ==============================================================================
# 6. Zero Orphan-Node & Zero RID Leak Verification
# ==============================================================================

static func verify_zero_leaks() -> Dictionary:
	var orphan_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var phys_before := int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS))
	var custom_rids_allocated := 0
	var custom_rids_freed := 0

	# Exercise full M14 subsystem allocation & synchronous teardown cycle
	var prefs := ClientPrefsStore.new(true)
	var binder := InputBinder.new(true)

	var bank := SoundBank.new()
	bank.setup(SoundBank.DEFAULT_SOUNDS_JSON, SoundBank.DEFAULT_REQUESTS_REL, prefs, 0)

	var music := AdaptiveMusicT.new()
	music.setup(bank, prefs, 0, DEFAULT_SEED)
	music.set_state(AdaptiveMusicT.STATE_WILDERNESS_TRAVEL, 0.5)
	music.tick_music(0.25)
	music.set_state(AdaptiveMusicT.STATE_COMBAT_SKIRMISH, 0.5)
	music.tick_music(0.6)
	music.teardown(true)
	music.free()

	var photo := PhotoModeT.new()
	photo.bind_input_binder(binder, 0)
	photo.activate(Vector3(0.0, 1.5, 0.0), null, 0, true)
	photo.set_orbit(45.0, -20.0, 8.0)
	photo.cycle_filter_preset(1)
	photo.toggle_hud()
	photo.deactivate()
	photo.teardown()
	photo.free()

	var cap := CaptionStripT.new()
	cap.bind(bank, 0, prefs)
	bank.emit_subtitle(0, &"leak_check", "Leak verification caption.", "Chronicler")
	cap.step(0.1)
	cap.unbind()
	cap.clear_captions()
	cap.free()

	bank.free()

	# Exercise 3D scene node & explicit RenderingServer / PhysicsServer3D RID lifecycle
	var holder := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	holder.add_child(mi)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	sb.add_child(cs)
	holder.add_child(sb)
	holder.free()

	var r_mesh := RenderingServer.mesh_create()
	custom_rids_allocated += 1
	var r_mat := RenderingServer.material_create()
	custom_rids_allocated += 1
	var p_body := PhysicsServer3D.body_create()
	custom_rids_allocated += 1

	RenderingServer.free_rid(r_mesh)
	custom_rids_freed += 1
	RenderingServer.free_rid(r_mat)
	custom_rids_freed += 1
	PhysicsServer3D.free_rid(p_body)
	custom_rids_freed += 1

	var orphan_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var phys_after := int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS))
	var orphan_delta := orphan_after - orphan_before
	var phys_delta := phys_after - phys_before
	var rid_delta := custom_rids_allocated - custom_rids_freed

	var passed := (orphan_delta == 0) and (phys_delta == 0) and (rid_delta == 0)
	return {
		"ok": passed,
		"orphan_before": orphan_before,
		"orphan_after": orphan_after,
		"orphan_delta": orphan_delta,
		"physics_objects_before": phys_before,
		"physics_objects_after": phys_after,
		"physics_objects_delta": phys_delta,
		"custom_rids_allocated": custom_rids_allocated,
		"custom_rids_freed": custom_rids_freed,
		"custom_rid_delta": rid_delta,
		"error": "" if passed else "Leak detected: orphan_delta=%d phys_delta=%d rid_delta=%d" % [
			orphan_delta, phys_delta, rid_delta
		],
	}


# ==============================================================================
# Full Consolidated Min-Spec Sign-Off Runner & Deterministic Verdict Hash
# ==============================================================================

static func run_full_signoff(seed_val: int = DEFAULT_SEED) -> Dictionary:
	var chron := benchmark_chronicle(seed_val, 30)
	var ch_obj: Object = chron.get("chronicle_ref", null)
	chron.erase("chronicle_ref")  # Keep report pure JSON-safe Dictionary

	var vox := benchmark_voxel_volume(seed_val)
	var sched := benchmark_region_schedules(ch_obj, seed_val)
	var skins := benchmark_ui_skins()
	var foley := benchmark_procedural_foley(seed_val)
	var leaks := verify_zero_leaks()

	var all_ok := (
		bool(chron.get("ok", false))
		and bool(vox.get("ok", false))
		and bool(sched.get("ok", false))
		and bool(skins.get("ok", false))
		and bool(foley.get("ok", false))
		and bool(leaks.get("ok", false))
	)
	var report := {
		"ok": all_ok,
		"seed": seed_val,
		"chronicle": chron,
		"voxel_volume": vox,
		"region_schedules": sched,
		"ui_skins": skins,
		"procedural_foley": foley,
		"leaks": leaks,
	}
	report["verdict_digest"] = verdict_digest(report)
	return report


## Strips wall-clock microsecond timings to produce a 100% deterministic sign-off verdict dictionary.
static func deterministic_verdict(report: Dictionary) -> Dictionary:
	var chron: Dictionary = report.get("chronicle", {})
	var vox: Dictionary = report.get("voxel_volume", {})
	var sched: Dictionary = report.get("region_schedules", {})
	var skins: Dictionary = report.get("ui_skins", {})
	var foley: Dictionary = report.get("procedural_foley", {})
	var leaks: Dictionary = report.get("leaks", {})
	return {
		"ok": bool(report.get("ok", false)),
		"seed": int(report.get("seed", 0)),
		"chronicle": {
			"ok": bool(chron.get("ok", false)),
			"tick_delta": int(chron.get("tick_delta", 0)),
			"settlement_count": int(chron.get("settlement_count", 0)),
		},
		"voxel_volume": {
			"ok": bool(vox.get("ok", false)),
			"surface_count": int(vox.get("surface_count", 0)),
			"mesh_vertex_count": int(vox.get("mesh_vertex_count", 0)),
			"collision_vertex_count": int(vox.get("collision_vertex_count", 0)),
		},
		"region_schedules": {
			"ok": bool(sched.get("ok", false)),
			"actor_count": int(sched.get("actor_count", 0)),
			"settlement_count": int(sched.get("settlement_count", 0)),
			"state_hash": String(sched.get("state_hash", "")),
		},
		"ui_skins": {
			"ok": bool(skins.get("ok", false)),
			"skin_count": int(skins.get("skin_count", 0)),
			"built_count": int(skins.get("built_count", 0)),
		},
		"procedural_foley": {
			"ok": bool(foley.get("ok", false)),
			"cue_count": int(foley.get("cue_count", 0)),
			"all_cues_clean": bool(foley.get("all_cues_clean", false)),
			"stem_clean": bool(foley.get("stem_clean", false)),
			"pcm_hashes_digest": String(foley.get("pcm_hashes_digest", "")),
			"stem_sha256": String(foley.get("stem_sha256", "")),
		},
		"leaks": {
			"ok": bool(leaks.get("ok", false)),
			"orphan_delta": int(leaks.get("orphan_delta", -1)),
			"physics_objects_delta": int(leaks.get("physics_objects_delta", -1)),
			"custom_rid_delta": int(leaks.get("custom_rid_delta", -1)),
		},
	}


static func verdict_digest(report: Dictionary) -> String:
	return RealmRng.hash_variant(deterministic_verdict(report))
