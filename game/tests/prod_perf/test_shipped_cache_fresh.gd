extends SceneTree
## P1 perf: the shipped caches are not stale. Rebakes them in this process (tools/perf/shipped_bake.gd, into a
## scratch folder under user://; the loaders skip their user caches while baking) and compares every file with
## game/shipped_cache/manifest.json. A failure means the generators' output changed: rebake with
## `bash tools/ci/shipped_cache_check.sh --write` and raise CONTENT_VERSION (docs/prod/perf/README.md).
##   SF01  the bake made a field, craft prefabs and the inn's volume
##   SF02  every rebaked file equals the shipped one, by name and SHA-256
##   godot --headless --path game --script res://tests/prod_perf/test_shipped_cache_fresh.gd

const Bake := preload("res://tools/perf/shipped_bake.gd")
const ShippedT := preload("res://core/shipped_cache.gd")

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
	AudioServer.set_bus_mute(0, true)
	var out := OS.get_user_data_dir().path_join("shipped_cache_fresh")
	OS.set_environment("REALM_BAKE_SHIPPED", out)
	var r: Dictionary = await Bake.bake(self)
	OS.unset_environment("REALM_BAKE_SHIPPED")
	_gate("SF01", bool(r.get("ok", false)), "the bake made every kind",
		"%s, %d bytes, %.1f s %s" % [str(r.get("kinds", {})), int(r.get("bytes", 0)), int(r.get("ms", 0)) / 1000.0,
			String(r.get("error", ""))])
	var man_path := ShippedT.DIR.path_join(ShippedT.MANIFEST)
	var want: Variant = JSON.parse_string(FileAccess.get_file_as_string(man_path))
	var got := {"content_version": ShippedT.CONTENT_VERSION, "files": r.get("files", {})}
	var bad: Array[String] = Bake.compare(want if want is Dictionary else {}, got)
	_gate("SF02", want is Dictionary and bad.is_empty(), "the rebaked files equal the shipped ones",
		"%d files%s" % [(got["files"] as Dictionary).size(),
			"" if bad.is_empty() else "; STALE, rebake with tools/ci/shipped_cache_check.sh --write: " + ", ".join(bad.slice(0, 8))])
	for n: String in DirAccess.get_files_at(out):
		DirAccess.remove_absolute(out.path_join(n))
	DirAccess.remove_absolute(out)
	print("PROD_PERF_SHIPPED_CACHE_FRESH_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
