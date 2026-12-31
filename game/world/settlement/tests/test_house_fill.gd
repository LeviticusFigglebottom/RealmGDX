extends SceneTree
## Cloud CT (docs/cloud/ct/INSIDES.md): the peoples' own houses are lived in (HouseFill), for journeys whose rooms are RoomsSwitch.LIVED_IN or later.
##   HF1  the table: every row is a form that is raised, every piece one that can be drawn
##   HF2  each kind has what its row says, more on its floor than its builder drew, and no more than the row lets it
##   HF3  nothing got worse for whoever walks: open floor of three metres where it had them, the door as wide, a way as wide to all that is used
##   HF4  no piece in the door's way, in the fire, in a wall or in another piece: what stood there before still stands, voxel for voxel
##   HF5  twice the same; and with an older number not a voxel is another than before
##   HF7  where a floor over the first had no way up there is one now: walked by a body from the door, and things stand up there
##   HF8  a house for sale gets none of it but the stairs: furnishing it is the buyer's (OwnRoom, lane X)
##   HF6  the site carries the number for these kinds alone, and only in a journey that has it
##   planted: a cupboard in the doorway is seen
##   godot --headless --path game --script res://world/settlement/tests/test_house_fill.gd -- [part=0 of=1] [kinds=villa]

const Craft := preload("res://world/grammar/voxel_craft.gd")
const CLEAR := 48                # 3 m
const HAIR := 2                  # HouseFill asks one voxel in two, so a square may come out 12 cm short of what it was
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
	if int(b["clear"]) < mini(int(a["clear"]), CLEAR) - HAIR:
		out.append("open floor %d of %d" % [b["clear"], a["clear"]])
	if int(b["door"]) < mini(int(a["door"]), 19):
		out.append("door %d of %d" % [b["door"], a["door"]])
	for i in (a["ways"] as Array).size():
		if int(b["ways"][i][1]) < mini(int(a["ways"][i][1]), 14):
			out.append("way to the %s %d of %d" % [a["ways"][i][0], b["ways"][i][1], a["ways"][i][1]])
	return out


## Square metres one comes to on the floor at `y`, by a body half a metre wide that starts inside the door and lifts its foot by 4 voxels.
static func climbed(vol: VoxelVolume, meta: Dictionary, y: int) -> float:
	var sz := vol.get_size()
	var data := vol.get_data()
	var lay := sz.x * sz.z
	var fd: Array = meta["front_door"]
	var fits := func(x: int, py: int, z: int) -> bool:
		if x < 4 or z < 4 or x >= sz.x - 4 or z >= sz.z - 4 or py < 1 or py + 27 >= sz.y:
			return false
		for dx: int in [-4, 0, 4]:
			for dz: int in [-4, 0, 4]:
				for h: int in [4, 9, 14, 20, 26]:
					if data[x + dx + sz.x * (z + dz) + lay * (py + h)] != 0:
						return false
		return true
	var start := Vector3i(int(fd[0]), int(fd[1]), int(fd[2]) - 12)
	var q: Array[Vector3i] = [start]
	var seen := {Vector2i(start.x, start.z) * 1000 + Vector2i(0, start.y / 8): true}
	var n := 0
	var h2 := 0
	while h2 < q.size():
		var c := q[h2]
		h2 += 1
		if absi(c.y - y) <= 2:
			n += 1
		for d: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
			var x := c.x + d.x
			var z := c.z + d.y
			if x < 0 or z < 0 or x >= sz.x or z > int(fd[2]) - 6:
				continue
			for py in range(c.y + 4, c.y - 6, -1):
				if py > 0 and data[x + sz.x * z + lay * (py - 1)] != 0 and data[x + sz.x * z + lay * py] == 0:
					var key := Vector2i(x, z) * 1000 + Vector2i(0, py / 8)
					if not seen.has(key) and bool(fits.call(x, py, z)):
						seen[key] = true
						q.append(Vector3i(x, py, z))
					break
	return n * 4.0 / 256.0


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
	RoomsSwitch.play(RoomsSwitch.LIVED_IN - 1)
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
		var most := HouseFill.MOST * (1 + (rows[kind].get("floors", []) as Array).size())
		var old := _grow(kind, sd, wealth, RoomsSwitch.OLD)
		var was_m := HouseRoom.measure(old["vol"], old["meta"], solid)
		for up: int in rows[kind].get("floors", []):
			var gy := int(b["meta"]["y0"])
			var m2 := climbed(b["vol"], b["meta"], up + gy)
			var over := set_out.filter(func(s: Array) -> bool: return String(s[0]) != "stairs" and int(s[3]) == up).size()
			_ok("HF7", m2 > 8.0 and climbed(old["vol"], old["meta"], up + gy) == 0.0 and over >= 3, "%s: the floor at %.1f m is walked to, %.1f square metres of it, with %d things (before: none)" % [kind, up / 16.0, m2, over])
		_ok("HF2", set_out.size() >= (1 if int(was_m.get("room", 0)) < SMALL else LEAST) and set_out.size() <= most, "%s, wealth %d: %d pieces" % [kind, wealth, set_out.size()], set_out.map(func(s: Array) -> String: return s[0]))
		var bad := worse(was_m, HouseRoom.measure(b["vol"], b["meta"], solid))
		_ok("HF3", bad.is_empty(), "%s: as good to walk in as before" % kind, bad)
		var da: PackedByteArray = (a["vol"] as VoxelVolume).get_data()
		var db: PackedByteArray = (b["vol"] as VoxelVolume).get_data()
		var gone := 0
		var through := not (rows[kind].get("floors", []) as Array).is_empty()      # stairs go through the floor above: that much and no more
		for v in da.size():
			if da[v] != 0 and da[v] != db[v]:
				gone += 1
		_ok("HF4", gone <= (6000 * (rows[kind].get("floors", []) as Array).size() if through else 0) and da.size() == db.size(), "%s: all that stood there stands there" % kind, gone)
		if i % 5 == 0:
			var mine := craft.grow_structure(kind, sd, {"culture": "hearthfolk", "biome": "temperate_meadow", "wealth": wealth, "rooms": RoomsSwitch.LIVED_IN, "home": {"own": true, "household": 2}})
			_ok("HF8", ((mine["meta"] as Dictionary).get("filled", []) as Array).all(func(s2: Array) -> bool: return String(s2[0]) == "stairs"), "%s: one for sale is bare" % kind, (mine["meta"] as Dictionary).get("filled", []))
			_ok("HF5", (_grow(kind, sd, wealth, RoomsSwitch.LIVED_IN)["vol"] as VoxelVolume).get_data() == db, "%s: twice the same" % kind)
			_ok("HF5", (_grow(kind, sd, wealth, RoomsSwitch.LIVED_IN - 1)["vol"] as VoxelVolume).get_data() == da, "%s: with the number before it is as it was" % kind)
		if not planted and (rows[kind].get("floors", []) as Array).is_empty() and int(was_m.get("clear", 0)) >= CLEAR:
			planted = true
			var fd: Array = b["meta"]["front_door"]
			var vol: VoxelVolume = b["vol"]
			vol.fill_box(Vector3i(int(fd[0]) - 10, int(fd[1]), int(fd[2]) - 14), Vector3i(int(fd[0]) + 10, int(fd[1]) + 30, int(fd[2]) - 8), 5)
			_ok("HF3", not worse(was_m, HouseRoom.measure(vol, b["meta"], solid)).is_empty(), "PLANTED: a cupboard in the doorway is seen")
		await process_frame
	print("test_house_fill: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(0 if fails == 0 else 1)
