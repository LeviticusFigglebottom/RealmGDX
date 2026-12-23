extends SceneTree
## Writes the marks of the room's generator and of the houses' (MARK, HOUSES), as their scripts lie here, into world/room_mark.gd (see there).
## Run by tools/ci/shipped_cache_check.sh --write before it bakes.
##   godot --headless --path game --script res://tools/perf/mark_room.gd [-- check]    (check: only says whether it holds)

const RoomMark := preload("res://world/room_mark.gd")
const PATH := "res://world/room_mark.gd"


func _initialize() -> void:
	var now: String = RoomMark.of_sources()
	var homes: String = RoomMark.of_sources(true)
	var same := now == RoomMark.MARK and homes == RoomMark.HOUSES
	print("ROOM MARK: written %s, sources %s; houses: written %s, sources %s" % [RoomMark.MARK, now, RoomMark.HOUSES, homes])
	if now == "" or homes == "" or OS.get_cmdline_user_args().has("check"):
		quit(0 if same else 1)
		return
	if not same:
		var text := FileAccess.get_file_as_string(PATH)
		var f := FileAccess.open(PATH, FileAccess.WRITE)
		f.store_string(text.replace("const MARK := \"%s\"" % RoomMark.MARK, "const MARK := \"%s\"" % now).replace("const HOUSES := \"%s\"" % RoomMark.HOUSES, "const HOUSES := \"%s\"" % homes))
		f.close()
	quit(0)
