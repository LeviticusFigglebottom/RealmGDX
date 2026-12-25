extends SceneTree
## Loads every script under the given folders so parse errors show without running a scene.
## Run: godot --headless --path game --script res://tools/parse_check.gd -- res://actors/ res://rendering/

func _initialize() -> void:
	for dir: String in OS.get_cmdline_user_args():
		_check(dir)
	quit()


func _check(dir: String) -> void:
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			var s: Script = load(dir + f)
			if s == null or not s.can_instantiate():
				print("PARSE FAIL ", dir + f)
	for d: String in DirAccess.get_directories_at(dir):
		_check(dir + d + "/")
