extends SceneTree
## Writes the rig styles as data: res://rig/styles/default.tres and brute.tres (from RigStyleDefaults, with
## attack timings from data/combat/movesets.json).
## Run: godot --headless --path game --script res://rig/tools/make_styles.gd

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(RigWorld.STYLE_DIR))
	for n: StringName in [&"default", &"brute"]:
		var s := RigStyleDefaults.make(n)
		var path := RigWorld.STYLE_DIR + String(n) + ".tres"
		var err := ResourceSaver.save(s, path)
		print("STYLE ", path, " err=", err, " poses=", s.poses.size(), " clips=", s.clips.size())
	quit()
