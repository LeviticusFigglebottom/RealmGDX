extends "res://actors/player/tests/test_room_lens_places.gd"
## The rooms of test_room_lens_places with a part of the lens as it was (RoomLens.before, the number in the script's name): one line a place.
## Run: godot --headless --path game --fixed-fps 60 --script res://actors/player/tests/probe_lens_way0.gd

const RoomLens := preload("res://actors/player/room_lens.gd")

func _run() -> void:
	RoomLens.before = int((get_script() as Script).resource_path.get_file().trim_prefix("probe_lens_way").trim_suffix(".gd"))
	super()


func _tell() -> void:
	super()
	for name: String in _sum:
		var s: Dictionary = _sum[name]
		print("  [FAIL] WAY %d %s :: of %d ticks: own eyes %d, blind %d, bare %d, wall %d, cut %d, changes %d, forward %.1f off" % [RoomLens.before, name, s.n, s.out, s.blind, s.bare, s.wall, s.cut, s.changes, rad_to_deg(s.askew)])
