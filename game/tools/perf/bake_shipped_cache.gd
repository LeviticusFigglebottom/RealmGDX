extends SceneTree
## P1 perf: bakes the caches shipped in the package (core/shipped_cache.gd) for the default New Journey: the valley
## of seed 1 (voxel field and every craft prefab) and the inn's dungeon volume. Run from a fresh user folder with
## REALM_BAKE_SHIPPED=<dir>: nothing is read from a cache, every loader builds and copies what it wrote into <dir>,
## and a manifest.json (content version, file sizes, SHA-256) is written last. tools/ci/shipped_cache_check.sh runs it.
##   REALM_BAKE_SHIPPED=<dir> Godot --headless --path game --script res://tools/perf/bake_shipped_cache.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const _Shipped := preload("res://core/shipped_cache.gd")
const DungeonT := preload("res://scenes/dungeon/dungeon.gd")
const DEFAULT_SEED := 1


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	var dir := _Shipped.bake_dir()
	if dir == "":
		printerr("BAKE: set REALM_BAKE_SHIPPED to the output folder")
		quit(2)
		return
	if OS.get_environment("REALM_NO_FIELD_CACHE") != "":
		printerr("BAKE: REALM_NO_FIELD_CACHE is set; the loaders would not write")
		quit(2)
		return
	AudioServer.set_bus_mute(0, true)
	DirAccess.make_dir_recursive_absolute(dir)
	for n: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(n))
	var t0 := Time.get_ticks_msec()
	# The inn first, on a worker, while the valley grows on the others (as New Journey does).
	DungeonT.prefetch_generate(DungeonSceneConfig.reference_default())
	var tmp := OS.get_user_data_dir().path_join("bake_shipped_tmp")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.apply_session_config({"seed": DEFAULT_SEED})
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	for _i in 4:
		await process_frame
	var pre: Dictionary = DungeonT._gen_pre
	if not pre.is_empty():
		WorkerThreadPool.wait_for_task_completion(int(pre["task"]))
		DungeonT._gen_pre = {}
	lv.queue_free()
	await process_frame
	await process_frame
	var hashes := _Shipped.hashes_in(dir)
	var files := {}
	var total := 0
	for n: String in hashes:
		var sz := FileAccess.get_file_as_bytes(dir.path_join(n)).size()
		total += sz
		files[n] = {"sha256": hashes[n], "bytes": sz}
	var kinds := {}
	for n: String in hashes:
		var k := n.get_slice("_", 0)
		kinds[k] = int(kinds.get(k, 0)) + 1
	var man := {"content_version": _Shipped.CONTENT_VERSION, "seed": DEFAULT_SEED, "files": files, "bytes": total}
	var f := FileAccess.open(dir.path_join(_Shipped.MANIFEST), FileAccess.WRITE)
	f.store_string(JSON.stringify(man, "\t", true) + "\n")
	f.close()
	print("BAKE: %d files (%s), %d bytes, %.1f s -> %s" % [hashes.size(), str(kinds), total,
		(Time.get_ticks_msec() - t0) / 1000.0, dir])
	quit(0 if kinds.has("field") and kinds.has("craft") and kinds.has("dungeon") else 1)
