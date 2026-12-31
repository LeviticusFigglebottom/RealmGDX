extends SceneTree
## Cloud CT (docs/cloud/ct/INSIDES.md): the peoples' own houses are lived in (HouseFill), for journeys whose rooms are RoomsSwitch.LIVED_IN or later.
##   HF1  the table: every row is a form that is raised, every piece one that can be drawn
##   HF2  each kind has what its row says, more on its floor than its builder drew, and no more than the row lets it
##   HF3  nothing got worse for whoever walks: open floor of three metres where it had them, the door as wide, a way as wide to all that is used
##   HF4  no piece in the door's way, in the fire, in a wall or in another piece: what stood there before still stands, voxel for voxel
##   HF5  twice the same; and with an older number not a voxel is another than before
##   HF6  the site carries the number for these kinds alone, and only in a journey that has it
##   planted: a cupboard in the doorway is seen
##   godot --headless --path game --script res://world/settlement/tests/test_house_fill.gd -- [part=0 of=1] [kinds=villa]

const Craft := preload("res://world/grammar/voxel_craft.gd")
const CLEAR := 48                # 3 m
const LEAST := 2                 # pieces a row must bring, one where the floor is small
const SMALL := 13 * 256          # 13 square metres

var fails := 0
var craft := Craft.new()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, detail])
	fails += 0 if good else 1


func _initialize() -> void:
	_run.call_deferred()


func _grow(kind: String, sd: int, wealth: int, rooms: int) -> Dictionary:
	return craft.grow_structure(kind, sd, {"culture": "hearthfolk", "biome": "temperate_meadow", "wealth": wealth, "rooms": rooms})


static func _solid() -> PackedByteArray:
	var s := PackedByteArray()
	s.resize(256)
	s.fill(1)
	s[0] = 0
	return s


## What is worse in `b` than in `a`, both HouseRoom.measure's.
static func worse(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = []
	if a.is_empty():
		return out
	if b.is_empty():
		return ["no way in"]
	if int(b["clear"]) < mini(int(a["clear"]), CLEAR):
		out.append("open floor %d of %d" % [b["clear"], a["clear"]])
	if int(b["door"]) < mini(int(a["door"]), 19):
		out.append("door %d of %d" % [b["door"], a["door"]])
	for i in (a["ways"] as Array).size():
		if int(b["ways"][i][1]) < mini(int(a["ways"][i][1]), 14):
			out.append("way to the %s %d of %d" % [a["ways"][i][0], b["ways"][i][1], a["ways"][i][1]])
	return out


func _run() -> void:
	var opt := {"part": "0", "of": "1", "kinds": ""}
	for arg: String in OS.get_cmdline_user_args():
		opt[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var rows := HouseFill.rows()
	var odd: Array = []
	for k: String in rows:
		if not CultureForms.LOT_SIZES.has(StringName(k)):
			odd.append(k)
		for p: String in rows[k]["pieces"]:
			if not HouseFill.SIZES.has(p):
				odd.append(k + ": " + p)
	_ok("HF1", odd.is_empty() and rows.size() > 20, "%d kinds in the table, all of them forms, all pieces known" % rows.size(), odd)
	var was := RoomsSwitch.now()
	RoomsSwitch.play(RoomsSwitch.UPPER_FLOOR)
	var before := RoomsSwitch.for_site("villa")
	RoomsSwitch.play(RoomsSwitch.LIVED_IN)
	_ok("HF6", before == 0 and RoomsSwitch.for_site("villa") == RoomsSwitch.LIVED_IN and RoomsSwitch.for_site("general_store") == 0, "the number is on these kinds' sites, in a journey that has it")
	RoomsSwitch.play(was)
	var kinds: Array = String(opt["kinds"]).split(",") if String(opt["kinds"]) != "" else rows.keys()
	var solid := _solid()
	var planted := false
	for i in kinds.size():
		if i % int(opt["of"]) != int(opt["part"]):
			continue
		var kind := String(kinds[i])
		var wealth := i % 4
		var sd := 101 + 13 * i
		var a := _grow(kind, sd, wealth, RoomsSwitch.FIRST_PASS)
		var b := _grow(kind, sd, wealth, RoomsSwitch.LIVED_IN)
		var set_out: Array = b["meta"].get("filled", [])
		var most := HouseFill.MOST
		var was_m := HouseRoom.measure(a["vol"], a["meta"], solid)
		_ok("HF2", set_out.size() >= (1 if int(was_m.get("room", 0)) < SMALL else LEAST) and set_out.size() <= most, "%s, wealth %d: %d pieces" % [kind, wealth, set_out.size()], set_out.map(func(s: Array) -> String: return s[0]))
		var bad := worse(was_m, HouseRoom.measure(b["vol"], b["meta"], solid))
		_ok("HF3", bad.is_empty(), "%s: as good to walk in as before" % kind, bad)
		var da: PackedByteArray = (a["vol"] as VoxelVolume).get_data()
		var db: PackedByteArray = (b["vol"] as VoxelVolume).get_data()
		var gone := 0
		for v in da.size():
			if da[v] != 0 and da[v] != db[v]:
				gone += 1
		_ok("HF4", gone == 0 and da.size() == db.size(), "%s: all that stood there stands there" % kind, gone)
		if i % 5 == 0:
			_ok("HF5", (_grow(kind, sd, wealth, RoomsSwitch.LIVED_IN)["vol"] as VoxelVolume).get_data() == db, "%s: twice the same" % kind)
			_ok("HF5", (_grow(kind, sd, wealth, RoomsSwitch.UPPER_FLOOR)["vol"] as VoxelVolume).get_data() == da, "%s: with the number before it is as it was" % kind)
		if not planted and int(was_m.get("clear", 0)) >= CLEAR:
			planted = true
			var fd: Array = b["meta"]["front_door"]
			var vol: VoxelVolume = b["vol"]
			vol.fill_box(Vector3i(int(fd[0]) - 10, int(fd[1]), int(fd[2]) - 14), Vector3i(int(fd[0]) + 10, int(fd[1]) + 30, int(fd[2]) - 8), 5)
			_ok("HF3", not worse(was_m, HouseRoom.measure(vol, b["meta"], solid)).is_empty(), "PLANTED: a cupboard in the doorway is seen")
		await process_frame
	print("test_house_fill: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(0 if fails == 0 else 1)
