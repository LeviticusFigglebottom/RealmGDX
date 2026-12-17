extends SceneTree
## P1 perf: the caches shipped in the package (core/shipped_cache.gd), checked quickly (no rebake; the rebake that
## catches a stale cache is tools/ci/shipped_cache_check.sh):
##   SC01  game/shipped_cache holds a manifest of this CONTENT_VERSION, and a voxel field, craft prefabs and the
##         inn's volume
##   SC02  every file the manifest lists is there with its recorded SHA-256 and nothing else is
##   SC03  the export preset packs them (include_filter names shipped_cache/*.bin)
##   SC04  lookups: the default inn's identity finds its file; another seed or a dungeon config finds nothing (the
##         cold path), and REALM_NO_SHIPPED_CACHE turns lookups off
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
	print("PROD_PERF_SHIPPED_CACHE_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
