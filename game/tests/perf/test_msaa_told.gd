extends SceneTree
## The renderer foresees the pipelines of what enters the world for the samples of the project setting, not of the view
## (GraphicsQuality.set_msaa). When the two part, every new kind of thing is built in the frame that first draws it, and the picture stands.
##   MS1  at every preset the setting says what the view has.  MS1p PLANTED: the view alone, as it was, and they part
##   MS2  no script of the game sets the samples of the view itself, but for the views that are their own (OWN)
##   godot --headless --path game --script res://tests/perf/test_msaa_told.gd

## The one place, and views that are not the player's: the figure in the creator, a thing looked at close by,
## and the small picture beside a save, which takes the samples the player's view has (never others).
const OWN := ["res://core/save_picture.gd", "res://polish/graphics_quality.gd", "res://scenes/menu/creator/hero_preview.gd", "res://ui/items/thing_stage.gd"]

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String) -> void:
	fails += int(not cond)
	print("%s %s %s" % ["PASS" if cond else "FAIL", id, what])


## The presets at which the renderer is told other samples than the view has.
func _apart() -> Array[int]:
	var out: Array[int] = []
	for p in GraphicsQuality.preset_count():
		GraphicsQuality.apply_to_scene(null, p, root)
		if int(ProjectSettings.get_setting(GraphicsQuality.MSAA_SETTING)) != root.msaa_3d:
			out.append(p)
	return out


func _setters(dir: String, out: PackedStringArray) -> int:
	var n := 0
	for d: String in DirAccess.get_directories_at(dir):
		if not d in ["tools", "tests", "addons"] and not d.begins_with("."):
			n += _setters(dir.path_join(d), out)
	for f: String in DirAccess.get_files_at(dir):
		if f.get_extension() == "gd":
			n += 1
			var p := dir.path_join(f)
			if FileAccess.get_file_as_string(p).contains(".msaa_3d ="):
				out.append(p)
	return n


func _run() -> void:
	var bad := _apart()
	_ok("MS1", bad.is_empty() and GraphicsQuality.preset_count() == 4, "every preset tells the renderer the view's samples; apart at %s" % [bad])
	GraphicsQuality.planted_msaa_untold = true
	bad = _apart()
	GraphicsQuality.planted_msaa_untold = false
	_ok("MS1p", not bad.is_empty(), "PLANTED FAULT: set in the view alone they part, at %s" % [bad])
	var by := PackedStringArray()
	var n := _setters("res://", by)
	by.sort()
	_ok("MS2", n > 1000 and Array(by) == OWN, "of %d scripts these set a view's samples, and no other: %s" % [n, by])
	GraphicsQuality.apply_to_scene(null, GraphicsQuality.HIGH, root)
	print("MSAA TOLD: %d failed" % fails)
	quit(mini(fails, 1))
