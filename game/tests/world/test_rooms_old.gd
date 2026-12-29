extends SceneTree
## Journeys begun before the rooms were set out keep every house to the voxel (RoomsSwitch): each kind of building whose rooms
## the number changes is grown as those journeys grow it, and compared with what the builders gave before the first pass.
##   OR1  the same voxels as then
##   OR2  with the number the house is another (so the kind is rightly in RoomsSwitch.KINDS), and twice the same
##   OR3  no kind whose rooms the number changes is missing from RoomsSwitch.KINDS
##   godot --headless --path game --script res://tests/world/test_rooms_old.gd [-- kinds=a,b] [print=1: the table, from old code]
## A sine or a noise in a builder can round otherwise on another system: the table then has a second row, "<kind>|linux".

const Craft := preload("res://world/grammar/voxel_craft.gd")
const TABLE := "res://tests/world/rooms_before.json"

var _n := 0
var _fails := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "print=1" in args:
		var out := {}
		for k: String in _list():
			out[k] = _hash(k, 0)
			print("%s %s" % [k, out[k]])
		var f := FileAccess.open(TABLE, FileAccess.WRITE)
		f.store_string(JSON.stringify(out, "\t", true) + "\n")
		quit(0)
		return
	var was: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
	for k: String in RoomsSwitch.KINDS:
		if k == "tavern_hall":
			continue                         # test_tavern_interior has it
		if not _asked(k):
			continue
		var old := _hash(k, 0)
		_ok("OR1", old == String(was.get(k, "?")) or old == String(was.get(k + "|linux", "?")), "%s as before the first pass (%s)" % [k, old])
		var now := _hash(k, RoomsSwitch.FIRST_PASS)
		_ok("OR2", now != old and now == _hash(k, RoomsSwitch.FIRST_PASS), "%s is set out, and each time alike" % k)
	for k: String in was:
		if k not in RoomsSwitch.KINDS and _asked(k):
			var one := _hash(k, RoomsSwitch.FIRST_PASS)
			_ok("OR3", one == String(was[k]) or one == _hash(k, 0), "%s is the same house with the number" % k)
	print("ROOMS_OLD_SUMMARY: passed=%d failed=%d total=%d" % [_n - _fails, _fails, _n])
	quit(1 if _fails > 0 else 0)


func _ok(id: String, c: bool, what: String) -> void:
	print("  [%s] %s :: %s" % ["PASS" if c else "FAIL", id, what])
	_n += 1
	_fails += 0 if c else 1


func _asked(kind: String) -> bool:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("kinds="):
			return kind in a.trim_prefix("kinds=").split(",")
	return true


func _list() -> Array:
	var out: Array = []
	for l: Array in [M4StructureBuilder.ALL_TYPES, M5StructureBuilder.ALL_TYPES, M7StructureBuilder.ALL_TYPES, M8TownStructureBuilder.ALL_TYPES, M8CityStructureBuilder.ALL_TYPES,
			M9Structures.ALL_TYPES, M12CraftCivicBuilder.ALL_TYPES, M12GrandSacredBuilder.ALL_TYPES, CultureForms.LOT_SIZES.keys()]:
		for t: Variant in l:
			if not out.has(String(t)):
				out.append(String(t))
	return out


func _hash(kind: String, rooms: int) -> String:
	var ctx := {"wealth": 2}
	if rooms > 0:
		ctx["rooms"] = rooms
	var g: Dictionary = Craft.new().call("grow_structure", kind, 1, ctx)
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update((g["vol"] as VoxelVolume).get_data())
	return h.finish().hex_encode().left(16)
