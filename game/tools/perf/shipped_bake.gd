extends RefCounted
## P1 perf: bakes the caches shipped in the package (core/shipped_cache.gd) for the default New Journey: the valley
## of seed 1 (voxel field, its terrain meshes and every craft prefab) and the inn's dungeon volume, into REALM_BAKE_SHIPPED. While it is
## set the loaders skip their user:// caches, build, and copy what they wrote. Writes manifest.json last.
## Used by tools/perf/bake_shipped_cache.gd (tools/ci/shipped_cache_check.sh) and tests/prod_perf/test_shipped_cache_fresh.gd.

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const _Shipped := preload("res://core/shipped_cache.gd")
const DungeonT := preload("res://scenes/dungeon/dungeon.gd")
const DEFAULT_SEED := 1


## Bakes into _Shipped.bake_dir() (emptied first). {ok, files: {name: {sha256, bytes}}, bytes, kinds, ms, error}.
static func bake(tree: SceneTree) -> Dictionary:
	var dir := _Shipped.bake_dir()
	if dir == "":
		return {"ok": false, "error": "REALM_BAKE_SHIPPED is not set"}
	if OS.get_environment("REALM_NO_FIELD_CACHE") != "":
		return {"ok": false, "error": "REALM_NO_FIELD_CACHE is set; the loaders would not write"}
	DirAccess.make_dir_recursive_absolute(dir)
	for n: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(n))
	var t0 := Time.get_ticks_msec()
	# The inn first, on a worker, while the valley grows on the others (as New Journey does).
	DungeonT._gen_pre = {}
	DungeonT.prefetch_generate(DungeonSceneConfig.reference_default())
	var tmp := OS.get_user_data_dir().path_join("bake_shipped_tmp")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	# The old valley, with nothing round it: a country's rim is each journey's own (VoxelOverworld.rim_tiles) and is not shipped.
	lv.apply_session_config({"seed": DEFAULT_SEED, RegionSwitch.KEY: RegionSwitch.NONE})
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	tree.root.add_child(lv)
	for _i in 4:
		await tree.process_frame
	var pre: Dictionary = DungeonT._gen_pre
	if not pre.is_empty():
		WorkerThreadPool.wait_for_task_completion(int(pre["task"]))
		DungeonT._gen_pre = {}
	lv.queue_free()
	await tree.process_frame
	await tree.process_frame
	var hashes := _Shipped.hashes_in(dir)
	var files := {}
	var total := 0
	var kinds := {}
	for n: String in hashes:
		var sz := FileAccess.get_file_as_bytes(dir.path_join(n)).size()
		total += sz
		files[n] = {"sha256": hashes[n], "bytes": sz}
		if _Shipped.baked.has(n):
			files[n]["of"] = _Shipped.baked[n]
		kinds[n.get_slice("_", 0)] = int(kinds.get(n.get_slice("_", 0), 0)) + 1
	var man := {"content_version": _Shipped.CONTENT_VERSION, "seed": DEFAULT_SEED, "files": files, "bytes": total}
	var f := FileAccess.open(dir.path_join(_Shipped.MANIFEST), FileAccess.WRITE)
	f.store_string(JSON.stringify(man, "\t", true) + "\n")
	f.close()
	var ok := kinds.has("field") and kinds.has("terrain") and kinds.has("craft") and kinds.has("dungeon")
	return {"ok": ok, "files": files, "bytes": total, "kinds": kinds, "ms": Time.get_ticks_msec() - t0,
		"error": "" if ok else "a kind is missing: %s" % str(kinds)}


## Differences between two manifests' file tables (empty = equal).
static func compare(want: Dictionary, got: Dictionary) -> Array[String]:
	var bad: Array[String] = []
	if int(want.get("content_version", -1)) != int(got.get("content_version", -2)):
		bad.append("content_version %s shipped, %s in code" % [want.get("content_version"), got.get("content_version")])
	var wf: Dictionary = want.get("files", {})
	var gf: Dictionary = got.get("files", {})
	var names := wf.keys() + gf.keys()
	names.sort()
	var seen := {}
	for n: String in names:
		if seen.has(n):
			continue
		seen[n] = true
		if not gf.has(n):
			bad.append("%s shipped but no longer made" % n)
		elif not wf.has(n):
			bad.append("%s made but not shipped" % n)
		elif String((wf[n] as Dictionary).get("sha256", "")) != String((gf[n] as Dictionary).get("sha256", "")):
			bad.append("%s differs" % n)
	return bad
