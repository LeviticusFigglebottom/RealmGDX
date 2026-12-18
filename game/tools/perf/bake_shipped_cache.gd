extends SceneTree
## P1 perf: bakes the caches shipped in the package (tools/perf/shipped_bake.gd) into REALM_BAKE_SHIPPED.
## tools/ci/shipped_cache_check.sh runs it.
##   REALM_BAKE_SHIPPED=<dir> Godot --headless --path game --script res://tools/perf/bake_shipped_cache.gd

const Bake := preload("res://tools/perf/shipped_bake.gd")


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var r: Dictionary = await Bake.bake(self)
	if r.has("files"):
		print("BAKE: %d files (%s), %d bytes, %.1f s -> %s" % [(r["files"] as Dictionary).size(), str(r["kinds"]),
			int(r["bytes"]), int(r["ms"]) / 1000.0, Bake._Shipped.bake_dir()])
	if not bool(r.get("ok", false)):
		printerr("BAKE: " + String(r.get("error", "")))
	quit(0 if bool(r.get("ok", false)) else 1)
