extends SceneTree
## Valley load stress (lane valley-crash): loads and frees the living valley N times in one process and checks the
## world-grammar worker threads never crash it, and that every load builds the same world (landscape digest).
##
## Before the fix the craft workers (VoxelCraftJob._grow) raced on the static caches of M4BiomeData.profile() and
## CottageGrammar (a shared Dictionary written by two worker threads at once), which segfaulted at random during
## valley load. Each load here starts from cold static caches (the state of a fresh game process), so every load
## replays that first-touch race.
##
##   godot --headless --path game --script res://tests/world/test_valley_load_stress.gd [-- --loads=N ...]
##   --race=R    first-touch rounds (default 400): cold caches, then 4 tasks per core call the craft workers' shared
##               loaders at once - the exact M4BiomeData.profile() call of voxel_craft_job.gd _cache_read and
##               CottageGrammar.plan_for() - and every copy handed back must equal the main thread's
##   --hammer=K  adversarial craft rounds (default 5): the real VoxelCraftJob, cold caches, with only the valley's
##               non-M5 buildings, so every worker reaches _cache_read -> M4BiomeData.profile() in the same instant;
##               halfway the finished-prefab cache is written, so the rounds after read through it and must agree
##   --craft=M   whole craft-job cycles (the site plan's full prefab growth, cold caches; default 1), then one job
##               dropped with its tasks in flight
##   --loads=N   full living_valley.tscn instantiate + build + free cycles (default 1)
## REALM_VALLEY_STRESS_RACE / _HAMMER / _CRAFT / _LOADS set the same from the environment. The full profile runs
## test_valley_load_stress_long.gd (the same test with long defaults).

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const LandscapeT := preload("res://scenes/valley/valley_landscape_builder.gd")
const CraftJobT := preload("res://world/grammar/voxel_craft_job.gd")

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(label: String, cond: bool, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" - " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s%s" % [label, (" - " + detail) if detail != "" else ""])


## The core-list (short) version; test_valley_load_stress_long.gd raises these for the full profile.
func _defaults() -> Dictionary:
	return {"loads": 1, "craft": 1, "hammer": 5, "race": 400}


func _arg_int(name: String, env: String, def: int) -> int:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name):
			return int(a.get_slice("=", 1))
	var e := OS.get_environment(env)
	return int(e) if e.is_valid_int() else def


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## What a fresh process starts with: every static cache the craft workers fill on first touch is empty.
static func _cold_caches() -> void:
	M4BiomeData.clear_cache()
	CottageGrammar.reset_cache()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var d := _defaults()
	var loads := _arg_int("loads", "REALM_VALLEY_STRESS_LOADS", int(d["loads"]))
	var crafts := _arg_int("craft", "REALM_VALLEY_STRESS_CRAFT", int(d["craft"]))
	var hammer := _arg_int("hammer", "REALM_VALLEY_STRESS_HAMMER", int(d["hammer"]))
	var race := _arg_int("race", "REALM_VALLEY_STRESS_RACE", int(d["race"]))
	print("=== VALLEY LOAD STRESS loads=%d craft=%d hammer=%d workers=%d ===" % [loads, crafts, hammer,
		OS.get_processor_count()])

	await _race(race)

	# Craft-only cycles: the prefab growth of the valley's site plan on the WorkerThreadPool, from cold caches.
	if crafts > 0 or hammer > 0:
		var land := LandscapeT.new()
		land.prepare(1, &"temperate_meadow", false)
		var sites: Array = land.site_plan.sites
		var ref_sig := ""
		var same := true
		for c in crafts:
			_cold_caches()
			var t0 := Time.get_ticks_msec()
			var job := CraftJobT.new()
			job.start(sites)
			job.wait()
			var sig := _craft_signature(job)
			if c == 0:
				ref_sig = sig
			same = same and sig == ref_sig
			print("  craft %d/%d: %d prefabs (%d cache hits) in %d ms sig=%s" % [c + 1, crafts, job.keys.size(),
				job.cache_hits, Time.get_ticks_msec() - t0, sig.substr(0, 16)])
			await _frames(1)
		if crafts > 0:
			_ok("craft_cycles_survive_and_agree", same, "%d cycles" % crafts)
		await _hammer(sites, hammer)
		# Adversarial: a landscape freed while its craft job's tasks still run (a valley torn down mid-load).
		_cold_caches()
		var land2 := LandscapeT.new()
		land2.prepare(1, &"temperate_meadow", true)
		var pending := land2.craft_job != null
		land2 = null
		_ok("landscape_freed_mid_craft_waits_for_its_tasks", pending, "job was in flight when its landscape went")

	# Full valley loads: instantiate, build, run a few frames, tear down, free.
	var ref_digest := ""
	var digests_same := true
	for i in loads:
		_cold_caches()
		var t0 := Time.get_ticks_msec()
		var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
		var sc: LivingValley = ps.instantiate() as LivingValley
		var tmp := OS.get_user_data_dir().path_join("test_valley_load_stress")
		DirAccess.make_dir_recursive_absolute(tmp)
		sc.autosave_root = tmp
		sc.prefs_dir = tmp
		sc.enable_autosave = false
		root.add_child(sc)
		await _frames(3)
		var dg := ""
		if sc.world != null and sc.world.landscape_digest != "":
			dg = String(sc.world.landscape_digest)
		if i == 0:
			ref_digest = dg
		digests_same = digests_same and dg != "" and dg == ref_digest
		print("  load %d/%d: %d ms digest=%s" % [i + 1, loads, Time.get_ticks_msec() - t0, dg.substr(0, 16)])
		sc.prepare_for_teardown()
		sc.queue_free()
		await _frames(4)
	if loads > 0:
		_ok("valley_loads_survive_and_agree", digests_same, "%d loads digest=%s" % [loads, ref_digest.substr(0, 16)])
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok("zero_orphan_nodes", orphans == 0, "orphans=%d" % orphans)
	print("VALLEY_LOAD_STRESS %s passed=%d failed=%d" % ["ALL_PASS" if _failed == 0 else "FAIL", _passed, _failed])
	quit(0 if _failed == 0 else 1)


func _race(rounds: int) -> void:
	if rounds <= 0:
		return
	_cold_caches()
	var ref := _profile_sig(M4BiomeData.profile(&"temperate_meadow", &"hearthfolk", ""))
	var ref_plan := _plan_sig(CottageGrammar.plan_for({type = "cottage", plan_seed = 7}, {culture = "hearthfolk",
		biome = "temperate_meadow"}))
	var n := OS.get_processor_count() * 4
	var bad := 0
	var t0 := Time.get_ticks_msec()
	for r in rounds:
		_cold_caches()
		var out: Array = []
		out.resize(n)
		var grp := WorkerThreadPool.add_group_task(func(i: int) -> void:
			if i % 4 == 3:
				out[i] = _plan_sig(CottageGrammar.plan_for({type = "cottage", plan_seed = 7}, {culture = "hearthfolk",
					biome = "temperate_meadow"}))
			else:
				out[i] = _profile_sig(M4BiomeData.profile(&"temperate_meadow", &"hearthfolk", "")),
			n, -1, true, "valley stress race")
		WorkerThreadPool.wait_for_group_task_completion(grp)
		for i in n:
			if String(out[i]) != (ref_plan if i % 4 == 3 else ref):
				bad += 1
		if r % 50 == 49 or r == rounds - 1:
			print("  race %d/%d: %d tasks per round, %d bad copies, %d ms" % [r + 1, rounds, n, bad,
				Time.get_ticks_msec() - t0])
	_ok("race_rounds_survive_and_agree", bad == 0, "%d rounds x %d tasks, %d bad" % [rounds, n, bad])


static func _profile_sig(p: Dictionary) -> String:
	var pal: VoxelPalette = p.get("palette")
	return "%d|%d|%s|%s" % [pal._entries.size() if pal != null else -1, p.size(), str(p.get("materials", {})),
		str(pal.groups.size() if pal != null else -1)]


static func _plan_sig(plan: BuildingPlan) -> String:
	if plan == null:
		return "null"
	var parts: PackedStringArray = []
	for pr: Dictionary in plan.get_property_list():
		if int(pr["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			parts.append("%s=%s" % [pr["name"], str(plan.get(pr["name"]))])
	for m: StringName in plan.get_meta_list():
		parts.append("%s:%s" % [m, str(plan.get_meta(m))])
	return "|".join(parts).sha256_text()


func _hammer(sites: Array, rounds: int) -> void:
	if rounds <= 0:
		return
	var built: Array = []
	for st: Dictionary in sites:
		if String(st["kind"]) == "structure" and not (StringName(String(st["type"])) in M5StructureBuilder.ALL_TYPES):
			built.append(st)
	var ref_sig := ""
	var same := true
	var hits := 0
	var pf_hits := 0
	var t0 := Time.get_ticks_msec()
	for r in rounds:
		_cold_caches()
		var job := CraftJobT.new()
		job.start(built)
		job.wait()
		hits += job.cache_hits
		pf_hits += job.pf_hits
		var sig := _craft_signature(job)
		if r == 0:
			ref_sig = sig
		same = same and sig == ref_sig
		if r == rounds / 2 and rounds >= 2:
			# Halfway, write this round's finished prefabs as VoxelOverworld does after reading them back: later
			# rounds read them whole from the prefab cache, and must sign the same as the rounds before.
			var items: Array = []
			for i in job.keys.size():
				if not (job.built[i] as Dictionary).has("surfaces"):
					items.append([i, CraftJobT.prefab_surfaces(job.built[i])])
			job.write_pf_caches(items)
			job.wait_pf_writes()
		if r % 10 == 9 or r == rounds - 1:
			print("  hammer %d/%d: %d buildings per round, %d cache hits (%d prefab-cache hits) so far, %d ms" % [r + 1,
				rounds, built.size(), hits, pf_hits, Time.get_ticks_msec() - t0])
	_ok("hammer_rounds_survive_and_agree", same, "%d rounds x %d buildings, %d cache hits, %d prefab-cache hits" % [
		rounds, built.size(), hits, pf_hits])


## Per key: the prefab's shallow digest (CraftJob.prefab_digest: collision bytes, metadata, each surface's
## vertex and index counts), the same whether the prefab was grown fresh, read from the volume cache or read
## finished from the prefab cache. The old signature counted vertices from pf["mesh"] only, so a prefab-cache hit
## (surfaces, no mesh) counted 0: a full-profile run whose rounds switched cache paths failed although every
## prefab was the same. test_craft_cache_roundtrip.gd compares the cached surfaces' contents with fresh ones.
static func _craft_signature(job: CraftJobT) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for i in job.keys.size():
		ctx.update(("%s|%s\n" % [job.keys[i], CraftJobT.prefab_digest(job.built[i], false)]).to_utf8_buffer())
	return ctx.finish().hex_encode()
