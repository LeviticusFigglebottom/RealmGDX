extends SceneTree
## Writes the mark of the room's generator, as its scripts lie here, into world/room_mark.gd (see there).
## Run by tools/ci/shipped_cache_check.sh --write before it bakes.
##   godot --headless --path game --script res://tools/perf/mark_room.gd [-- check]    (check: only says whether it holds)

const RoomMark := preload("res://world/room_mark.gd")
const PATH := "res://world/room_mark.gd"


func _initialize() -> void:
	var now: String = RoomMark.of_sources()
	print("ROOM MARK: written %s, sources %s" % [RoomMark.MARK, now])
	if now == "" or OS.get_cmdline_user_args().has("check"):
		quit(0 if now == RoomMark.MARK else 1)
		return
	if now != RoomMark.MARK:
		var text := FileAccess.get_file_as_string(PATH)
		var f := FileAccess.open(PATH, FileAccess.WRITE)
		f.store_string(text.replace("const MARK := \"%s\"" % RoomMark.MARK, "const MARK := \"%s\"" % now))
		f.close()
	quit(0)
