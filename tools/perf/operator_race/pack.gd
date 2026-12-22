extends SceneTree
## The project as one file, for an export template (a release build takes no --path): put the template beside it under the
## same name. <godot> --headless --path tools/perf/operator_race --script res://pack.gd -- out=<dir>/race.pck
func _initialize() -> void:
	var out := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	var p := PCKPacker.new()
	p.pck_start(out)
	for f: String in ["project.godot", "race.gd", "race.tscn"]:
		p.add_file("res://" + f, ProjectSettings.globalize_path("res://" + f))
	print("PACK %d" % p.flush())
	quit()
