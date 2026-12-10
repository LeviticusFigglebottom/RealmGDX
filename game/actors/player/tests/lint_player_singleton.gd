extends SceneTree
## MULTIPLAYER_READY lint: no player-singleton patterns in the M2 folders (player, combat, rig, commands).
## A player is always reached through an actor id / PlayerSlot, never a global, a fixed node path or a
## "the player" group. Run: godot --headless --path game --script res://actors/player/tests/lint_player_singleton.gd
## Exit code = number of offending lines.

const DIRS := ["res://actors/player", "res://combat", "res://rig", "res://core/commands"]
const PATTERNS := [
	[r'static var (the_)?player', "a static player variable"],
	[r'static var (local_)?(player|controller)s?\s*[:=]', "a static player/controller store"],
	[r'/root/(Player|player)', "a fixed /root/Player path"],
	[r'get_node(_or_null)?\("(%|\.\./)*Player"\)', "a node path to Player"],
	[r'get_first_node_in_group\(&?"player"\)', "the player group lookup"],
	[r'add_to_group\(&?"player"\)', "a player group"],
	[r'PlayerController\.(instance|current|singleton)', "a controller singleton"],
	[r'Engine\.(register|get)_singleton\(&?"Player', "an engine singleton for the player"],
	[r'(is_local_player|local_player)', "a local-player flag in sim code"],
]


func _initialize() -> void:
	var bad := 0
	var files := 0
	var regs := []
	for p: Array in PATTERNS:
		var r := RegEx.new()
		r.compile(p[0])
		regs.append([r, p[1]])
	for dir: String in DIRS:
		for f: String in _scripts(dir):
			if f.ends_with("lint_player_singleton.gd"):
				continue
			files += 1
			var lines := FileAccess.get_file_as_string(f).split("\n")
			for i in lines.size():
				var line := lines[i]
				if line.strip_edges().begins_with("#"):
					continue
				for rp: Array in regs:
					if (rp[0] as RegEx).search(line):
						print("LINT %s:%d %s: %s" % [f, i + 1, rp[1], line.strip_edges()])
						bad += 1
	print("PLAYER SINGLETON LINT: %d files, %d hits" % [files, bad])
	quit(bad)


func _scripts(dir: String) -> Array:
	var out := []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		out.append_array(_scripts(dir.path_join(sub)))
	return out
