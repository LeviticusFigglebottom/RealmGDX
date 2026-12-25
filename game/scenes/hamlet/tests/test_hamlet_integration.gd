extends SceneTree
## Step 1 Hamlet Integration Gate (`game/scenes/hamlet/tests/test_hamlet_integration.gd`).
## Proves that M3 Hamlet runs cleanly inside canonical `game/` with:
##   1. Live v0.4 Chronicle GDExtension + unified realm_voxel (VoxelWorld + VoxelVolume + VoxelNav)
##   2. Canonical Step 0 DataRoot & RealmRng (zero forked PlanRng / VillagerRng / HamletDataRoot)
##   3. Belorgard Control (seed 1, s4, no fire) vs Year-20 Fire (ignite=20) producing distinct
##      building histories and voxel hashes
##   4. All residents spawning with deterministic NpcAssembler looks (0 detached voxels) and valid
##      scheduled waypoints via HamletNav + HamletSchedule (0 stuck legs)
##   5. HamletWorld + FallNet + HamletNpcActor scene wiring and CottageAdapter fallback
##   6. Bit-identical deterministic digest across repeated runs.

var _passed := 0
var _failed := 0
var _digest_lines: PackedStringArray = PackedStringArray()


func _check(cond: bool, label: String, detail := "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL [%s]%s" % [label, (": " + detail) if detail != "" else ""])


func _record(key: String, val: String) -> void:
	_digest_lines.append("%s=%s" % [key, val])


static func _sha256_bytes(b: PackedByteArray) -> String:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(b)
	return hc.finish().hex_encode()


static func _building_history_sig(hamlet: Dictionary) -> String:
	var parts := PackedStringArray()
	var placed: Array = hamlet.get("placed", [])
	for rec: Dictionary in placed:
		var st: Dictionary = rec.get("state", {})
		var info: Dictionary = rec.get("info", {})
		var kind := String(st.get("kind", "standing"))
		var abn := "1" if bool(st.get("abandoned", false)) else "0"
		var scorch := "1" if bool(st.get("scorched", false)) else "0"
		var era := int(st.get("era", 0))
		var bhash := int(info.get("hash", 0))
		parts.append("%d:%s:%s:a%s:s%s:e%d:%s" % [
			int(rec.get("slot", -1)),
			String(rec.get("type", "")),
			kind, abn, scorch, era,
			RealmRng.to_hex64(bhash),
		])
	return ";".join(parts)


static func _schedule_sig(schedule_info: Dictionary) -> String:
	var parts := PackedStringArray()
	for pl: Dictionary in schedule_info.get("schedules", []):
		var hp: Vector3 = pl.get("home_pos", Vector3.ZERO)
		var legs: Array = pl.get("legs", [])
		var wp_n := 0
		for lg: Dictionary in legs:
			var pts: Variant = lg.get("points", PackedVector3Array())
			if pts is PackedVector3Array:
				wp_n += (pts as PackedVector3Array).size()
		parts.append("%s:(%d,%d,%d):L%d:W%d" % [
			String(pl.get("resident_id", "")),
			roundi(hp.x), roundi(hp.y), roundi(hp.z),
			legs.size(), wp_n,
		])
	return _sha256_bytes(";".join(parts).to_utf8_buffer())


func _test_belorgard_history(tag: String, ignite_year: int) -> Dictionary:
	var cfg := {
		preset = "old_empire",
		seed = 1,
		settlement = 4,
		years = 40,
		ignite_year = ignite_year,
		threads = 4,
	}
	if ignite_year >= 0:
		cfg["intensity"] = 200
		cfg["delay_h"] = 6
	var site := SiteSource.from_chronicle(cfg)
	_check(not site.is_empty(), "%s_site_nonempty" % tag, "Chronicle returned empty site")
	if site.is_empty():
		return {}

	var sname := String(site.get("name", ""))
	var raw_bldgs: Array = site.get("buildings", [])
	_check(sname != "", "%s_settlement_name" % tag, "name=%s" % sname)
	_check(raw_bldgs.size() >= 6, "%s_building_count" % tag, "got %d" % raw_bldgs.size())
	_check(int(site.get("population", 0)) > 0, "%s_population" % tag, "pop=%d" % int(site.get("population", 0)))

	var stamper := HamletStamper.new()
	var hamlet := stamper.stamp(site)
	_check(not hamlet.is_empty() and not bool(hamlet.get("refused", false)), "%s_stamp_ok" % tag,
			String(hamlet.get("error", "")))
	if hamlet.is_empty() or bool(hamlet.get("refused", false)):
		return {}

	var placed: Array = hamlet.get("placed", [])
	var refused_n := 0
	var grammar_n := 0
	for rec: Dictionary in placed:
		var plan: BuildingPlan = rec.get("plan")
		if plan != null and CottageGrammar.plan_refused(plan) != "":
			refused_n += 1
		var info: Dictionary = rec.get("info", {})
		if String(info.get("builder_source", "")) == "CottageGrammar":
			grammar_n += 1
	_check(placed.size() >= 6, "%s_placed_count" % tag, "placed=%d" % placed.size())
	_check(refused_n == 0, "%s_zero_refused" % tag, "refused=%d" % refused_n)
	_check(grammar_n >= 4, "%s_cottage_grammar_used" % tag, "grammar_n=%d" % grammar_n)

	var vol: VoxelVolume = hamlet.volume
	var vol_sha := _sha256_bytes(vol.get_data())
	var hist_sig := _building_history_sig(hamlet)
	var hist_sha := _sha256_bytes(hist_sig.to_utf8_buffer())

	var res := HamletResidents.populate(hamlet)
	var residents: Array = res.get("residents", [])
	var rstats: Dictionary = res.get("stats", {})
	_check(residents.size() >= 8, "%s_residents_spawned" % tag, "residents=%d" % residents.size())
	_check(int(rstats.get("detached_total", 999)) == 0, "%s_residents_zero_detached" % tag,
			"detached=%d" % int(rstats.get("detached_total", -1)))
	_check(int(rstats.get("dup_hashes", 999)) == 0, "%s_residents_unique_hashes" % tag,
			"dup=%d" % int(rstats.get("dup_hashes", -1)))
	_check(float(rstats.get("resemblance_margin", -1.0)) > 0.0, "%s_family_resemblance" % tag,
			"margin=%.4f" % float(rstats.get("resemblance_margin", -1.0)))

	var nav_info := HamletNav.build_for_hamlet(hamlet, 4)
	var nav: VoxelNav = nav_info.get("nav")
	var nav_hash: int = int(nav_info.get("hash", 0))
	var nav_stats: Dictionary = nav_info.get("stats", {})
	_check(nav != null, "%s_nav_built" % tag)
	_check(int(nav_stats.get("stands", nav_stats.get("cells", 0))) > 0 or nav_hash != 0,
			"%s_nav_nonempty" % tag, "stats=%s hash=%d" % [str(nav_stats), nav_hash])

	var sched := HamletSchedule.plan_day(hamlet, res, nav_info, 4)
	var plans: Array = sched.get("schedules", [])
	var legs_total := int(sched.get("legs_total", 0))
	var legs_ok := int(sched.get("legs_ok", 0))
	var legs_valid := int(sched.get("legs_valid", 0))
	var stuck := int(sched.get("stuck", -1))
	_check(plans.size() == residents.size(), "%s_all_residents_scheduled" % tag,
			"schedules=%d residents=%d" % [plans.size(), residents.size()])
	_check(legs_total >= residents.size() * 3, "%s_legs_total" % tag, "legs_total=%d" % legs_total)
	_check(legs_ok == legs_total, "%s_all_legs_ok" % tag, "ok=%d/%d" % [legs_ok, legs_total])
	_check(legs_valid == legs_total, "%s_all_legs_valid" % tag, "valid=%d/%d" % [legs_valid, legs_total])
	_check(stuck == 0, "%s_zero_stuck" % tag, "stuck=%d" % stuck)

	# Verify sample_at produces finite positions across all 4 daily phases for every resident.
	var bad_samples := 0
	for pl: Dictionary in plans:
		for t: float in [0.05, 0.22, 0.45, 0.72]:
			var s := HamletSchedule.sample_at(pl, t)
			var pos: Vector3 = s.get("pos", Vector3.INF)
			if not pos.is_finite():
				bad_samples += 1
	_check(bad_samples == 0, "%s_schedule_samples_finite" % tag, "bad=%d" % bad_samples)

	var sched_sha := _schedule_sig(sched)
	_record("%s_name" % tag, sname)
	_record("%s_placed" % tag, str(placed.size()))
	_record("%s_vol_sha" % tag, vol_sha)
	_record("%s_hist_sha" % tag, hist_sha)
	_record("%s_res_count" % tag, str(residents.size()))
	_record("%s_res_sha" % tag, String(res.get("sha256", "")))
	_record("%s_nav_hash" % tag, RealmRng.to_hex64(nav_hash))
	_record("%s_sched_sha" % tag, sched_sha)
	_record("%s_legs" % tag, "%d/%d/%d" % [legs_valid, legs_ok, legs_total])

	return {
		site = site,
		hamlet = hamlet,
		res = res,
		nav_info = nav_info,
		sched = sched,
		vol_sha = vol_sha,
		hist_sig = hist_sig,
		hist_sha = hist_sha,
	}


func _test_world_and_actors(ctl: Dictionary) -> void:
	var hamlet: Dictionary = ctl.get("hamlet", {})
	var res: Dictionary = ctl.get("res", {})
	var sched: Dictionary = ctl.get("sched", {})
	if hamlet.is_empty():
		return

	var world := HamletWorld.new().setup(hamlet, false, false)
	root.add_child(world)
	world.build_environment(0.0018)
	world.build_lighting(12)
	_check(world.volume != null, "world_volume_attached")
	_check(world.net != null, "world_fall_net_present")
	_check(world.light_count > 0 and world.interior_light_count > 0, "world_lighting_built",
			"lights=%d interior=%d" % [world.light_count, world.interior_light_count])

	var mat := StandardMaterial3D.new()
	var glow := StandardMaterial3D.new()
	var style: RigStyle = load("res://rig/styles/default.tres")
	_check(style != null, "rig_style_loaded")

	var npc_root := Node3D.new()
	world.add_child(npc_root)
	var by_id := {}
	for r: Dictionary in res.residents:
		by_id[String(r.resident_id)] = r
	var spawned := 0
	for pl: Dictionary in sched.schedules:
		var r: Dictionary = by_id.get(String(pl.resident_id), {})
		if r.is_empty():
			continue
		var actor := HamletResidents.spawn_physical_resident(world, r, pl, npc_root, style, mat, glow, 0.22, 0.0)
		if actor != null and actor.position.is_finite():
			spawned += 1
	_check(spawned == (res.residents as Array).size(), "world_all_physical_residents_spawned",
			"spawned=%d expected=%d" % [spawned, (res.residents as Array).size()])

	root.remove_child(world)
	world.free()


func _test_cottage_adapter_and_cultures() -> void:
	var cultures := CultureDress.people_cultures()
	_check(cultures.size() >= 10, "cultures_loaded", "count=%d" % cultures.size())
	var roster := VillagerRosters.roster_48()
	_check(roster.size() == 48, "villager_roster_48", "count=%d" % roster.size())

	var pal := HamletPalette.new()
	var ad := CottageAdapter.new(pal)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(192, 160, 192))
	pal.apply_to(vol)
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(191, 15, 191), pal.groups[&"dirt"][0])

	var lot := [16, 16, 176, 176]
	var p_cot := ad.plan_for({type = "cottage", plan_seed = 4242, lot = lot, storeys = 1}, {culture = "hearthfolk", biome = "temperate_meadow", wealth = 1})
	_check(CottageGrammar.plan_refused(p_cot) == "", "cottage_adapter_cottage_plan", CottageGrammar.plan_refused(p_cot))
	var info_cot := ad.build(p_cot, vol, Vector3i(16, 16, 16))
	_check(bool(info_cot.get("has_door", false)), "cottage_adapter_cottage_built")

	var p_barn := ad.plan_for({type = "barn", plan_seed = 4243, lot = lot, storeys = 1}, {culture = "hearthfolk", biome = "temperate_meadow", wealth = 1})
	_check(CottageGrammar.plan_refused(p_barn) == "", "cottage_adapter_barn_plan", CottageGrammar.plan_refused(p_barn))
	var info_barn := ad.build(p_barn, vol, Vector3i(16, 16, 16))
	_check(not info_barn.is_empty(), "cottage_adapter_barn_built")


func _test_static_hygiene() -> void:
	var dirs := [
		"res://world/grammar",
		"res://people/villagers",
		"res://world/hamlet",
		"res://nav",
		"res://scenes/hamlet",
	]
	var forbidden := [
		"PlanRng",
		"VillagerRng",
		"HamletDataRoot",
		"spikes/hamlet",
		"RandomNumberGenerator",
		".randf(",
		".randi(",
		".randi_range(",
	]
	var files_checked := 0
	var bad_hits: Array[String] = []
	for d: String in dirs:
		var da := DirAccess.open(d)
		if da == null:
			continue
		da.list_dir_begin()
		var fn := da.get_next()
		while fn != "":
			if not da.current_is_dir() and fn.ends_with(".gd"):
				var full := d.path_join(fn)
				var txt := FileAccess.get_file_as_string(full)
				files_checked += 1
				for tok: String in forbidden:
					if txt.find(tok) >= 0:
						bad_hits.append("%s contains %s" % [full, tok])
			fn = da.get_next()
		da.list_dir_end()
	_check(files_checked >= 23, "ported_gd_script_count", "checked=%d" % files_checked)
	_check(bad_hits.is_empty(), "zero_forbidden_core_or_rng_tokens", ", ".join(bad_hits))


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# 1. Native extensions & Step 0 canonical core.
	_check(ClassDB.class_exists("Chronicle"), "ext_chronicle_registered")
	_check(ClassDB.class_exists("VoxelWorld"), "ext_voxel_world_registered")
	_check(ClassDB.class_exists("VoxelVolume"), "ext_voxel_volume_registered")
	_check(ClassDB.class_exists("VoxelNav"), "ext_voxel_nav_registered")
	var data_err := DataRoot.missing_error(HamletDemo.HAMLET_REQUIRED_DATA)
	_check(data_err == "", "data_root_complete", data_err)
	var r1 := RealmRng.draw_u64(0, 1001, RealmRng.STREAM_CNT_BUILDING_PLAN, RealmRng.hash_string("probe"), 0)
	var r2 := RealmRng.draw_u64(0, 1001, RealmRng.STREAM_CNT_BUILDING_PLAN, RealmRng.hash_string("probe"), 0)
	_check(r1 == r2 and r1 != 0, "realm_rng_deterministic")

	# 2. Belorgard Control vs Year-20 Fire on live v0.4 Chronicle + unified realm_voxel.
	var ctl := _test_belorgard_history("ctl", -1)
	var ign := _test_belorgard_history("ign", 20)
	if not ctl.is_empty() and not ign.is_empty():
		_check(String(ctl.hist_sha) != String(ign.hist_sha), "ctl_vs_ign_distinct_building_histories",
				"ctl=%s ign=%s" % [String(ctl.hist_sha), String(ign.hist_sha)])
		_check(String(ctl.vol_sha) != String(ign.vol_sha), "ctl_vs_ign_distinct_voxel_hashes",
				"ctl=%s ign=%s" % [String(ctl.vol_sha), String(ign.vol_sha)])

	# 3. HamletWorld + physical HamletNpcActor wiring.
	_test_world_and_actors(ctl)

	# 4. CottageAdapter & culture/roster integration.
	_test_cottage_adapter_and_cultures()

	# 5. Static hygiene gate (0 forks, 0 raw RNG, 0 spikes/hamlet refs).
	_test_static_hygiene()

	var digest_text := "\n".join(_digest_lines)
	var master_digest := _sha256_bytes(digest_text.to_utf8_buffer())
	print("HAMLET_INTEGRATION_SUMMARY passed=%d failed=%d" % [_passed, _failed])
	for line: String in _digest_lines:
		print("  " + line)
	print("HAMLET_INTEGRATION_DIGEST=%s" % master_digest)
	quit(0 if _failed == 0 else 1)
