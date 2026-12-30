extends SceneTree
## The rooms' audit tells each fault it is for (RoomAudit, RoomPieces, tools/rooms/audit_rooms.gd): a good room of 6 x 6 m is
## told nothing against, and the same room with one fault planted is told that fault. Builds voxels only, no scene.

const Tool := preload("res://tools/rooms/audit_rooms.gd")
const FY := 5
var fails := 0
var done := 0


func _ok(c: bool, what: String) -> void:
	done += 1
	fails += 0 if c else 1
	print("  [%s] %s" % ["PASS" if c else "FAIL", what])


func _initialize() -> void:
	var good := audit("")
	_ok(good.is_empty(), "a good room: nothing is told %s" % str(good))
	for f: Array in [["way", "a cupboard across the way to the bed"], ["door", "a table before the door"], ["head", "a low beam across the way"], ["ghost", "a bush one walks through"],
			["clip", "a crate in a barrel"], ["seat", "a stool of a table's height"], ["idle", "a stool before nothing"], ["dense", "crates on half the floor"], ["hangs", "a lantern at 2.06 m where one walks"]]:
		var bad := audit(f[0])
		_ok(bad.has(f[0]), "PLANTED %s: %s is told %s" % [f[0], f[1], str(bad.get(f[0], bad))])
	var wall := audit("wall")
	_ok(wall.has("clip"), "PLANTED clip: a crate in the wall is told")
	var lap := audit("lap")
	_ok(lap.has("seat"), "PLANTED seat: a table over the sitter's lap is told")
	_ok(not audit("hung").has("hangs"), "a lantern at 2.13 m is let be")
	_ok(not audit("lintel").has("head"), "a lintel at 2.0 m, 0.25 m deep, is let be")
	_ok(audit("low").has("head"), "PLANTED head: 2.1 m over a metre of the way is told")
	# RoomFit cures what is loose, the same way each time, and leaves a good room alone
	for f: String in ["way", "door", "clip", "wall"]:
		var was := audit(f)
		var now := audit(f, true)
		_ok(not was.is_empty() and now.is_empty(), "RoomFit cures \"%s\": %s, %s" % [f, str(now), str(_told)])
	var shut := audit("stair")
	_ok(shut.has("way") and audit("stair", true).is_empty() and not (_told["moved"] as Array).is_empty(), "a crate that shuts off a stair is told, and cured: %s, %s" % [str(shut), str(_told)])
	var ware := audit("ware", true)
	_ok(ware.is_empty() and (_told["lost"] as Array).is_empty() and not (_told["moved"] as Array).is_empty(), "a ledger goes with its table: %s, %s" % [str(ware), str(_told)])
	audit("hang", true)
	_ok(not (_told["lost"] as Array).is_empty(), "PLANTED: what nobody noted hangs in the air when its table goes, and is told")
	audit("", true, [["bed", Vector3i(8, FY, 8), Vector3i(-5, 0, 0)]])
	_ok(str(_told["lost"]).contains("set into"), "PLANTED: a mend that sets the bed into the wall is told %s" % str(_told["lost"]))
	audit("", true, [["bed", Vector3i(8, FY, 8), Vector3i(4, 0, 0)]])
	_ok((_told["lost"] as Array).is_empty(), "a mend onto free floor is not")
	var before := grown("", false)
	_ok(before == grown("", true) and (_told["moved"] as Array).is_empty() and (_told["left"] as Array).is_empty(), "a good room is not touched, to the voxel")
	_ok(grown("door", true) == grown("door", true), "the same room twice over")
	var n0 := count(grown("door", false))
	_ok(n0 == count(grown("door", true)) and (_told["left"] as Array).is_empty(), "nothing lost on the way: %d voxels" % n0)
	print("ROOMS_AUDIT_TEST_SUMMARY: passed=%d failed=%d total=%d" % [done - fails, fails, done])
	quit(1 if fails > 0 else 0)


## A room of 96 x 96 columns between walls 4 thick, 44 high, the door in the middle of the front (+z), a bed in the back left
## corner, a table with a stool east of the middle, a barrel in the back right corner; and the fault `f`.
func audit(f: String, fit := false, mends: Array = []) -> Dictionary:
	return _room(f, fit, mends)[0]


func grown(f: String, fit: bool) -> PackedByteArray:
	return _room(f, fit)[1]


static func count(d: PackedByteArray) -> int:
	return d.size() - d.count(0)


var _told := {}


func _room(f: String, fit: bool, mends: Array = []) -> Array:
	var pal := VoxelPalette.new(&"cottage")
	var vol := VoxelVolume.new()
	vol.create(Vector3i(112, 64, 116))
	pal.apply_to(vol)
	var oak := int((pal.groups[&"oak"] as Array)[0])
	vol.fill_box(Vector3i(4, 0, 4), Vector3i(107, FY - 1, 107), oak)
	vol.fill_box(Vector3i(4, FY, 4), Vector3i(107, FY + 44, 107), oak)
	vol.fill_box(Vector3i(8, FY, 8), Vector3i(103, FY + 40, 103), 0)
	vol.fill_box(Vector3i(46, FY, 104), Vector3i(65, FY + 35, 107), 0)
	var led := RoomPieces.new()
	var host := InteriorHost.new(vol, InteriorHost.aliased(&"cottage"))
	host.pieces = led
	var piece := func(kind: StringName, lo: Vector3i, size: Vector3i) -> void:
		led.open(kind)
		host.box(lo, lo + size, &"dplank")
		led.close()
	piece.call(&"bed", Vector3i(8, FY, 8), Vector3i(16, 9, 32))
	piece.call(&"barrel", Vector3i(94, FY, 8), Vector3i(10, 13, 10))
	led.open(&"table")
	host.box(Vector3i(76, FY + 11, 40), Vector3i(92, FY + 13, 60), &"dplank")
	host.box(Vector3i(82, FY, 48), Vector3i(86, FY + 11, 52), &"dplank")
	led.close()
	if f == "seat":
		piece.call(&"stool", Vector3i(66, FY, 46), Vector3i(7, 13, 7))
	elif f == "lap":
		piece.call(&"stool", Vector3i(72, FY, 40), Vector3i(12, 7, 7))
	else:
		piece.call(&"stool", Vector3i(68, FY, 46), Vector3i(7, 7, 7))
	match f:
		"way": piece.call(&"wardrobe", Vector3i(8, FY, 44), Vector3i(56, 30, 8))
		"door": piece.call(&"table", Vector3i(46, FY, 84), Vector3i(20, 12, 10))
		"hangs": piece.call(&"lantern", Vector3i(56, FY + 33, 60), Vector3i(3, 4, 3))
		"hung": piece.call(&"lantern", Vector3i(56, FY + 34, 60), Vector3i(3, 4, 3))
		"stair":
			host.box(Vector3i(8, FY, 74), Vector3i(40, FY + 30, 76), &"dplank")
			piece.call(&"crate", Vector3i(32, FY, 77), Vector3i(8, 12, 26))
			led.foot(Vector3i(14, FY, 90))
		"ware":
			piece.call(&"table", Vector3i(46, FY, 84), Vector3i(20, 12, 10))
			host.box(Vector3i(50, FY + 12, 86), Vector3i(56, FY + 13, 90), &"dplank")
		"hang":
			host.box(Vector3i(50, FY + 12, 86), Vector3i(56, FY + 13, 90), &"dplank")
			piece.call(&"table", Vector3i(46, FY, 84), Vector3i(20, 12, 10))
		"head": host.box(Vector3i(8, FY + 30, 70), Vector3i(104, FY + 34, 74), &"dplank")
		"lintel": host.box(Vector3i(8, FY + 32, 70), Vector3i(104, FY + 36, 74), &"dplank")
		"low": host.box(Vector3i(8, FY + 33, 60), Vector3i(104, FY + 36, 76), &"dplank")
		"ghost":
			for y in range(FY, FY + 20):
				host.put(50, y, 50, &"leaf")
		"clip": piece.call(&"crate", Vector3i(88, FY, 8), Vector3i(12, 10, 10))
		"wall": piece.call(&"crate", Vector3i(100, FY, 24), Vector3i(8, 8, 8))
		"idle": piece.call(&"stool", Vector3i(30, FY, 90), Vector3i(7, 7, 7))
		"dense":
			for z in [8, 24, 40, 56, 72]:
				piece.call(&"crate", Vector3i(26, FY, z), Vector3i(38, 8, 12))
			piece.call(&"crate", Vector3i(8, FY, 42), Vector3i(18, 8, 60))
			piece.call(&"crate", Vector3i(76, FY, 62), Vector3i(28, 8, 40))
	var uses := [{"kind": "bed", "at": [Vector2i(27, 24)]}, {"kind": "table", "at": [Vector2i(72, 50)]}]
	if fit:
		_told = RoomFit.settle(vol, RoomAudit.solid_of(pal), led, Vector3i(56, FY, 107), Vector2i(0, 1), uses, false, mends)
	var a := RoomAudit.new(vol, RoomAudit.solid_of(pal))
	uses.append_array(led.feet)
	if not a.stand_in(Vector3i(56, FY, 107), Vector2i(0, 1)):
		return [{"none": ["no floor"]}, vol.get_data()]
	var bad := a.report(uses, false)
	for c: Array in led.clips():
		(bad.get_or_add("clip", []) as Array).append("%s in %s" % [c[0], c[1]])
	Tool.seats(led, a, bad)
	Tool.idle(led, a, bad)
	Tool.dense(a, bad)
	Tool.hangs(led, a, bad)
	return [bad, vol.get_data()]
