extends SceneTree
## P1 perf: the caches shipped in the package (core/shipped_cache.gd), checked quickly (no rebake; the rebake that
## catches a stale cache is tools/ci/shipped_cache_check.sh):
##   SC01  game/shipped_cache holds a manifest of this CONTENT_VERSION, and a voxel field, craft prefabs and the
##         inn's volume
##   SC02  every file the manifest lists is there with its recorded SHA-256 and nothing else is
##   SC03  the export preset packs them (include_filter names shipped_cache/*.bin)
##   SC04  lookups: the default inn's identity finds its file; another seed or a dungeon config finds nothing (the
##         cold path), and REALM_NO_SHIPPED_CACHE turns lookups off
##   SC05  a mod: a data folder whose terrain or prefab data differs (one structure and one biome file changed)
##         gets another data key, so no field, craft or dungeon name matches a shipped file (the default inn's
##         lookup misses); with the shipped data the inn finds its file again
##   godot --headless --path game --script res://tests/prod_perf/test_shipped_cache.gd

const ShippedT := preload("res://core/shipped_cache.gd")
const DungeonT := preload("res://scenes/dungeon/dungeon.gd")

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, title: String, detail: String = "") -> void:
	var line := "[%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)]
	if cond:
		_passed += 1
		print("  [PASS] " + line)
	else:
		_failed += 1
		printerr("  [FAIL] " + line)


func _run() -> void:
	var man_path := ShippedT.DIR.path_join(ShippedT.MANIFEST)
	var man: Variant = JSON.parse_string(FileAccess.get_file_as_string(man_path)) if FileAccess.file_exists(man_path) else null
	var files: Dictionary = (man as Dictionary).get("files", {}) if man is Dictionary else {}
	var kinds := {}
	for n: String in files:
		kinds[n.get_slice("_", 0)] = int(kinds.get(n.get_slice("_", 0), 0)) + 1
	_gate("SC01", man is Dictionary and int((man as Dictionary).get("content_version", -1)) == ShippedT.CONTENT_VERSION
		and kinds.has("field") and kinds.has("craft") and kinds.has("dungeon"),
		"the shipped caches are there, of this content version", "kinds %s, %d bytes" % [str(kinds),
			int((man as Dictionary).get("bytes", 0)) if man is Dictionary else 0])

	var have := ShippedT.hashes_in(ShippedT.DIR)
	var bad: Array[String] = []
	for n: String in files:
		if not have.has(n):
			bad.append(n + " missing")
		elif String(have[n]) != String((files[n] as Dictionary).get("sha256", "")):
			bad.append(n + " differs")
	for n: String in have:
		if not files.has(n):
			bad.append(n + " not in the manifest")
	_gate("SC02", not files.is_empty() and bad.is_empty(), "every shipped file is listed with its hash",
		"%d files%s" % [files.size(), "" if bad.is_empty() else ": " + ", ".join(bad.slice(0, 6))])

	var preset := FileAccess.get_file_as_string("res://export_presets.cfg")
	var inc := ""
	for line: String in preset.split("\n"):
		if line.begins_with("include_filter="):
			inc = line
			break
	_gate("SC03", "shipped_cache/*.bin" in inc, "the Windows preset packs them", inc)

	var cfg := DungeonSceneConfig.reference_default()
	var inn_hit := ShippedT.find("dungeon", DungeonT._ship_identity(cfg))
	var other := DungeonSceneConfig.reference_default()
	other.volume_size = cfg.volume_size + Vector3i(16, 0, 0)
	var miss := ShippedT.find("dungeon", DungeonT._ship_identity(other))
	var field_miss := ShippedT.find("field", "987654|temperate_meadow|[]")
	OS.set_environment("REALM_NO_SHIPPED_CACHE", "1")
	var off := ShippedT.find("dungeon", DungeonT._ship_identity(cfg))
	OS.unset_environment("REALM_NO_SHIPPED_CACHE")
	_gate("SC04", inn_hit != "" and miss == "" and field_miss == "" and off == "",
		"the default inn finds its file; anything else takes the cold path; the switch turns it off",
		"inn=%s other=%s field=%s off=%s" % [inn_hit.get_file(), miss, field_miss, off])
	_mod_gate(cfg)
	print("PROD_PERF_SHIPPED_CACHE_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)


## SC05: copies the generators' data folders to user://, changes one structure and one biome file as a mod would,
## points DataRoot there, and looks the default items up again.
func _mod_gate(cfg: DungeonSceneConfig) -> void:
	var src := DataRoot.dir()
	var dst := OS.get_user_data_dir().path_join("shipped_mod_data")
	_rm_tree(dst)
	for sub: String in ShippedT.DATA_DIRS:
		_copy_tree(src.path_join(sub), dst.path_join(sub))
	for sub: String in ["config", "surfacing"]:
		_copy_tree(src.path_join(sub), dst.path_join(sub))
	var before_inn := ShippedT.find("dungeon", DungeonT._ship_identity(cfg))
	var changed := 0
	for rel: String in ["structures/_index.json", "biomes/_index.json"]:
		var p := dst.path_join(rel)
		var txt := FileAccess.get_file_as_string(p)
		if txt == "":
			continue
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_string(txt + "\n")   # a mod's edit: the same rows plus a byte
		f.close()
		changed += 1
	DataRoot.reset(dst)
	ShippedT.reset_data_key()
	var mod_inn := ShippedT.find("dungeon", DungeonT._ship_identity(cfg))
	# Every name (field, craft, dungeon) carries the data key, so a different key misses every shipped file.
	var mod_names_hit := ShippedT.hashes_in(ShippedT.DIR).has(ShippedT.file_name("dungeon", DungeonT._ship_identity(cfg)))
	var mod_key := ShippedT.data_key()
	DataRoot.reset("")
	ShippedT.reset_data_key()
	var back_inn := ShippedT.find("dungeon", DungeonT._ship_identity(cfg))
	_rm_tree(dst)
	_gate("SC05", changed == 2 and before_inn != "" and mod_inn == "" and back_inn == before_inn and not mod_names_hit
		and mod_key != ShippedT.data_key(),
		"a mod that changes terrain or prefab data misses the shipped files; the shipped data finds them again",
		"changed %d files, inn before=%s mod=%s back=%s, data key %s -> %s" % [changed, before_inn.get_file(),
			mod_inn, back_inn.get_file(), ShippedT.data_key().substr(0, 8), mod_key.substr(0, 8)])


func _copy_tree(a: String, b: String) -> void:
	var d := DirAccess.open(a)
	if d == null:
		return
	DirAccess.make_dir_recursive_absolute(b)
	for f: String in d.get_files():
		DirAccess.copy_absolute(a.path_join(f), b.path_join(f))
	for s: String in d.get_directories():
		_copy_tree(a.path_join(s), b.path_join(s))


func _rm_tree(p: String) -> void:
	var d := DirAccess.open(p)
	if d == null:
		return
	for f: String in d.get_files():
		DirAccess.remove_absolute(p.path_join(f))
	for s: String in d.get_directories():
		_rm_tree(p.path_join(s))
	DirAccess.remove_absolute(p)
