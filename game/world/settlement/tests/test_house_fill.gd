extends SceneTree
## Cloud CT (docs/cloud/ct/INSIDES.md): the peoples' own houses are lived in (HouseFill), for journeys whose rooms are RoomsSwitch.LIVED_IN or later.
##   HF1  the table: every row is a form that is raised, every piece one that can be drawn, every use one that is known
##   HF2  each kind has what its row says, more on its floor than its builder drew, and no more than the row lets it
##   HF3  nothing got worse for whoever walks: open floor of three metres where it had them, the door as wide, a way as wide to all that is used
##   HF4  no piece in the door's way, in the fire, in a wall or in another piece: what stood there before still stands, voxel for voxel
##   HF5  twice the same; and with an older number not a voxel is another than before
##   HF7  where a floor over the first had no way up there is one now: walked by a body from the door, and things stand up there
##   HF8  a house for sale gets none of it but the stairs: furnishing it is the buyer's (OwnRoom, lane X)
##   HF9  every room that is laid out for one thing has the piece that tells it, the first of its row; a floor to let has two tenants
##   HF10 a house of the older builders is furnished too, up its own stairs as well; who keeps a house of such a use has his place, and comes to it
##   HF11 a boat lies in the boat shed where a boat shed it is: kept as a stable or as a store it has its stalls or its goods, and no boat
##   HF13 an inn of more floors than one has two rooms for guests under its roof, a door between them
##   HF12 the house tells where each piece stands and the way it faces (meta `set`, for ROOMS' fine pieces): it stands there, its back to a wall,
##        open before it; planted: a piece told a step before itself is found
##   HF6  the site carries the number for these kinds alone, and only in a journey that has it
##   planted: a cupboard in the doorway is seen
##   godot --headless --path game --script res://world/settlement/tests/test_house_fill.gd -- [part=0 of=1] [kinds=villa]

const Craft := preload("res://world/grammar/voxel_craft.gd")
const CLEAR := 48                # 3 m
const HAIR := 2                  # HouseFill asks one voxel in two, so a square may come out 12 cm short of what it was
const LEAST := 2                 # pieces a row must bring, one where the floor is small
const SMALL := 14 * 256          # 14 square metres

var fails := 0
var craft := Craft.new()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, detail])
	fails += 0 if good else 1


func _initialize() -> void:
	_run.call_deferred()


func _grow(kind: String, sd: int, wealth: int, rooms: int, use := "home") -> Dictionary:
	return craft.grow_structure(kind, sd, {"culture": "hearthfolk", "biome": "temperate_meadow", "wealth": wealth, "rooms": rooms, "use": use})


static func _solid() -> PackedByteArray:
	var s := PackedByteArray()
	s.resize(256)
	s.fill(1)
	s[0] = 0
	return s


## The front door as CultureForms tells it; the older builders tell its sill alone.
static func front(meta: Dictionary) -> Array:
	return meta["front_door"] if meta.has("front_door") else (meta["door"] as Array) + [20, 34]


static func ground(meta: Dictionary) -> int:
	return int(meta.get("y0", CultureForms.Y0))      # (`filled` of an older builder's house counts from there as well: HouseFill.fill_built)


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


## Square metres one comes to on the floor at `y`, by a body half a metre wide that starts inside the door and
## lifts itself by 4 voxels to take a step of 4: it needs that much more over its head (without it HF7 passed stairs on which the hero stuck).
static func climbed(vol: VoxelVolume, meta: Dictionary, y: int) -> float:
	var sz := vol.get_size()
	var data := vol.get_data()
	var lay := sz.x * sz.z
	var fd := front(meta)
	var fits := func(x: int, py: int, z: int) -> bool:
		if x < 4 or z < 4 or x >= sz.x - 4 or z >= sz.z - 4 or py < 1 or py + 31 >= sz.y:
			return false
		for dx: int in [-4, 0, 4]:
			for dz: int in [-4, 0, 4]:
				for h: int in [4, 9, 14, 20, 26, 30]:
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


func _plant(kind: String, solid: PackedByteArray) -> bool:
	var a := _grow(kind, 101, 1, RoomsSwitch.OLD)
	var was_m := HouseRoom.measure(a["vol"], a["meta"], solid)
	if int(was_m.get("clear", 0)) < CLEAR:
		return false
	var fd := front(a["meta"])
	var vol: VoxelVolume = a["vol"]
	vol.fill_box(Vector3i(int(fd[0]) - 10, int(fd[1]), int(fd[2]) - 14), Vector3i(int(fd[0]) + 10, int(fd[1]) + 30, int(fd[2]) - 8), 5)
	if worse(was_m, HouseRoom.measure(vol, a["meta"], solid)).is_empty():
		return false                                  # (a house with another way in: the next one is asked)
	_ok("HF3", true, "PLANTED: a cupboard in the doorway of a %s is seen" % kind)
	return true


func _one(rows: Dictionary, solid: PackedByteArray, job: Array, j: int) -> void:
	var kind := String(job[0])
	var use := String(job[1])
	var row: Dictionary = rows[kind]
	var called := "%s as %s" % [kind, use]
	var wealth := (int(job[2]) + j) % 4
	var sd := 101 + 13 * int(job[2])
	var a := _grow(kind, sd, wealth, RoomsSwitch.FIRST_PASS)
	var b := _grow(kind, sd, wealth, RoomsSwitch.LIVED_IN, use)
	var set_out: Array = b["meta"].get("filled", [])
	var things := set_out.filter(func(s: Array) -> bool: return String(s[0]) not in ["stairs", "boards", "hanging"])
	var floors: Array = row.get("floors", [])
	var old := _grow(kind, sd, wealth, RoomsSwitch.OLD)
	var was_m := HouseRoom.measure(old["vol"], old["meta"], solid)
	var least := 1 if int(was_m.get("room", 0)) < SMALL or wealth == 0 or bool(row.get("only", false)) else LEAST      # (an older builder's room is furnished already, and the poorest have what their builder gave them, and one thing more)
	_ok("HF2", things.size() >= least, "%s, wealth %d: %d things" % [called, wealth, things.size()], things.map(func(s: Array) -> String: return s[0]))
	for zone: Dictionary in (row.get("rooms", {}) as Dictionary).get(use, []):
		var here := things.filter(func(s: Array) -> bool: return String(s[4]) == String(zone["name"])).map(func(s: Array) -> String: return s[0])
		var let_out := (use == "inn" or bool(row.get("let", false)) and use == "home") and floors.size() > 0 and int(zone.get("storey", 0)) == floors.size()
		_ok("HF9", let_out or here.has(String(zone["pieces"][0])), "%s, %s: it has its %s" % [called, zone["name"], zone["pieces"][0]], here)
	if bool(row.get("let", false)) and use == "home":
		var who := {}
		for s3: Array in things:
			if int(s3[3]) == int(floors[-1]):
				who[s3[4]] = true
		_ok("HF9", who.size() == 2 and set_out.any(func(s: Array) -> bool: return String(s[0]) == "boards"), "%s: its top floor is let to two, with a wall between them" % called, who.keys())
	if use == "inn" and not floors.is_empty():
		var rooms_up := {}
		for s4: Array in things:
			if int(s4[3]) == int(floors[-1]):
				rooms_up[s4[4]] = (rooms_up.get(s4[4], []) as Array) + [s4[0]]
		_ok("HF13", rooms_up.size() == 2 and rooms_up.values().all(func(l: Array) -> bool: return l.has("bed")) and set_out.any(func(s: Array) -> bool: return String(s[0]) == "boards"), "%s: its top floor is two rooms for guests, a bed in each, a wall with a door between" % called, rooms_up)
	for st: Array in row.get("above", []):
		var gy2 := ground(b["meta"])
		var over2 := things.filter(func(s: Array) -> bool: return int(s[3]) == int(st[1])).size()
		var m3 := climbed(b["vol"], b["meta"], int(st[1]) + gy2)
		var m0 := climbed(old["vol"], old["meta"], int(st[1]) + gy2)
		_ok("HF10", over2 >= 3 and m3 > 8.0 and m3 > m0 * 0.6, "%s: %d things on its floor at %.1f m, %.1f square metres of it to walk on (bare: %.1f)" % [called, over2, int(st[1]) / 16.0, m3, m0])
	_keeper(b, use, called, solid, set_out)
	_told(b, called, things, set_out)
	for up: int in floors:
		var gy := ground(b["meta"])
		var m2 := climbed(b["vol"], b["meta"], up + gy)
		var over := things.filter(func(s: Array) -> bool: return int(s[3]) == up).size()
		_ok("HF7", m2 > 8.0 and climbed(old["vol"], old["meta"], up + gy) == 0.0 and over >= 3, "%s: the floor at %.1f m is walked to, %.1f square metres of it, with %d things (before: none)" % [called, up / 16.0, m2, over])
	var bad := worse(was_m, HouseRoom.measure(b["vol"], b["meta"], solid))
	_ok("HF3", bad.is_empty(), "%s: as good to walk in as before" % called, bad)
	var da: PackedByteArray = (a["vol"] as VoxelVolume).get_data()
	var db: PackedByteArray = (b["vol"] as VoxelVolume).get_data()
	if not HouseFill.clears(kind, use) and use == "home" and not bool(row.get("turn", false)):      # (a house used as something else has no bed and no chest of its builder's: first the use, then the form)
		var gone := 0
		for v in da.size():
			if da[v] != 0 and db[v] == 0:
				gone += 1
		# stairs go through the floor above: that much and no more
		_ok("HF4", gone <= 6000 * floors.size() and da.size() == db.size(), "%s: all that stood there stands there" % called, gone)
	if j % 9 == 0:
		_ok("HF5", (_grow(kind, sd, wealth, RoomsSwitch.LIVED_IN, use)["vol"] as VoxelVolume).get_data() == db, "%s: twice the same" % called)
		_ok("HF5", (_grow(kind, sd, wealth, RoomsSwitch.LIVED_IN - 1, use)["vol"] as VoxelVolume).get_data() == da, "%s: with the number before it is as it was" % called)
		var mine := craft.grow_structure(kind, sd, {"culture": "hearthfolk", "biome": "temperate_meadow", "wealth": wealth, "rooms": RoomsSwitch.LIVED_IN, "home": {"own": true, "household": 2}})
		_ok("HF8", ((mine["meta"] as Dictionary).get("filled", []) as Array).all(func(s2: Array) -> bool: return String(s2[0]) == "stairs"), "%s: one for sale is bare" % kind, (mine["meta"] as Dictionary).get("filled", []))


## Each piece as `set` tells it, against the voxels.
func _told(b: Dictionary, called: String, things: Array, set_out: Array) -> void:
	var vol: VoxelVolume = b["vol"]
	var rows: Array = b["meta"].get("set", [])
	var pieces := rows.filter(func(r: Array) -> bool: return HouseFill.SIZES.has(String(r[0])))
	var wrong: Array = []
	for r: Array in pieces:
		var why := misplaced(vol, r)
		if why != "":
			wrong.append([r, why])
	var ways := rows.filter(func(r: Array) -> bool: return String(r[0]) in ["stairs", "hanging", "pegs", "boards"]).size()
	_ok("HF12", wrong.is_empty() and pieces.size() == things.size() and ways == set_out.size() - things.size() and rows.size() > 0, "%s: %d pieces and %d other things are where the house tells them" % [called, pieces.size(), ways], wrong)
	if not _turned and pieces.size() >= 4:
		var found := 0
		for r1: Array in pieces:
			var r2: Array = r1.duplicate()
			var deep: int = (HouseFill.SIZES[String(r2[0])] as Vector3i).y
			r2[1] = int(r2[1]) + int(r2[4]) * deep
			r2[3] = int(r2[3]) + int(r2[5]) * deep
			found += int(misplaced(vol, r2) != "")
		_turned = found * 3 >= pieces.size() * 2         # (one that comes to stand in its neighbour is taken for it)
		if _turned:
			_ok("HF12", true, "PLANTED: of %d pieces told their own depth before themselves %d are found" % [pieces.size(), found])


var _turned := false


## What is wrong with a row of `set`: "" nothing.
static func misplaced(vol: VoxelVolume, r: Array) -> String:
	var s: Vector3i = HouseFill.SIZES[String(r[0])]
	var out := Vector3i(int(r[4]), 0, int(r[5]))
	var along := Vector3i(1, 0, 0) if out.x == 0 else Vector3i(0, 0, 1)
	var at := Vector3i(int(r[1]), int(r[2]), int(r[3]))
	var full := 0
	for u in s.x:
		for v in s.y:
			for y in s.z:
				var q0 := at + along * u + out * v
				full += int(vol.get_voxel(q0.x, at.y + y, q0.z) != 0)
	if full < 20:
		return "nothing stands there (%d)" % full
	var mid := at + along * (s.x / 2)
	if vol.get_voxel(mid.x, at.y - 1, mid.z) == 0:
		return "no floor under it"
	var over := mid + out * (s.y / 2)
	if String(r[0]) not in HouseFill.UNDER_EAVES and vol.get_voxel(over.x, at.y + s.z, over.z) != 0:
		return "it stands in something"
	var open := 0
	for u3 in range(0, s.x, 2):
		var o := at + along * u3 + out * (s.y + 3)
		open += int(vol.get_voxel(o.x, at.y + 20, o.z) == 0)
	if open * 2 * 2 < s.x:
		return "it looks into something"
	if String(r[0]) in HouseFill.FREE:
		return ""
	var held := 0
	for u2 in range(0, s.x, 2):
		for v2 in range(1, 11):
			var q := at + along * u2 - out * v2
			if vol.get_voxel(q.x, at.y + 6, q.z) != 0:
				held += 1
				break
	return "" if held * 2 * 10 >= s.x * 6 else "no wall at its back (%d)" % held


## Who keeps the house stands at the piece the table names, and a body half a metre wide comes to him from the door.
func _keeper(b: Dictionary, use: String, called: String, solid: PackedByteArray, set_out: Array) -> void:
	var at := String((((preload("res://themes/theme_data.gd").table(HouseFill.TABLE)["uses"] as Dictionary).get(use, {})) as Dictionary).get("keeper", ""))
	if at == "" or not set_out.any(func(s: Array) -> bool: return String(s[0]) == at):
		return
	var his: Array = (b["meta"].get("uses", []) as Array).filter(func(u: Array) -> bool: return String(u[0]) == "keeper")
	if his.is_empty():
		_ok("HF10", false, "%s: its keeper has a place at the %s" % [called, at])
		return
	var spot := Vector2i(int(his[0][1][0][0]), int(his[0][1][0][1]))
	var vol: VoxelVolume = b["vol"]
	_ok("HF10", comes(vol, b["meta"], solid, spot), "%s: its keeper has a place at the %s, and comes to it" % [called, at], spot)
	if not _walled:
		_walled = true
		var shut := VoxelVolume.new()
		shut.create(vol.get_size())
		shut.set_data(vol.get_data())
		var y := int(front(b["meta"])[1])
		for d: Array in [[-7, -7, -6, 7], [6, -7, 7, 7], [-7, -7, 7, -6], [-7, 6, 7, 7]]:
			shut.fill_box(Vector3i(spot.x + int(d[0]), y, spot.y + int(d[1])), Vector3i(spot.x + int(d[2]), y + 30, spot.y + int(d[3])), 5)
		_ok("HF10", not comes(shut, b["meta"], solid, spot), "PLANTED: a keeper boarded up at his %s is found" % at)


var _walled := false


static func comes(vol: VoxelVolume, meta: Dictionary, solid: PackedByteArray, spot: Vector2i) -> bool:
	var body: PackedByteArray = HouseRoom.measure(vol, meta, solid).get("body", PackedByteArray())
	return not body.is_empty() and body[spot.x + vol.get_size().x * spot.y] == 1


## Which pieces stand in the boat shed kept as `use`: a boat is one the builder's ledger tells.
func _shed(use: String, rooms := RoomsSwitch.LIVED_IN) -> Dictionary:
	var led := RoomPieces.new()
	craft.grow_structure("naust", 101, {"culture": "fjordfolk", "biome": "temperate_meadow", "wealth": 1, "rooms": rooms, "use": use, "pieces": led})
	var out := {}
	for p: Dictionary in led.list:
		if int(p["n"]) > 0:
			out[String(p["kind"])] = true
	return out


func _boats() -> void:
	var wrong: Array = []
	for use: String in ["home", "fishing"]:
		if not _shed(use).has("boat"):
			wrong.append(use + ": no boat")
	var stable := _shed("stable")
	var store := _shed("store")
	if stable.has("boat") or not stable.has("stall") or not stable.has("hay_pile"):
		wrong.append(["stable", stable.keys()])
	if store.has("boat") or not store.has("desk") or not store.has("chest"):
		wrong.append(["store", store.keys()])
	_ok("HF11", wrong.is_empty(), "the boat shed: a boat where a fisher keeps it, stalls with their hay in the stable, tally, chest and goods in the store", wrong if not wrong.is_empty() else [stable.keys(), store.keys()])
	_ok("HF11", HouseFill.use_of("posting_house", "work") == "stable" and HouseFill.use_of("warehouse", "work") == "store" and HouseFill.use_of("fishery", "work") == "fishing" and HouseFill.use_of("naust", "home") == "home",
		"and the site is told which of them it is")
	_ok("HF11", _shed("stable", RoomsSwitch.LIVED_IN - 1).has("boat"), "PLANTED: in a journey begun before, the stable has its boat yet")


func _run() -> void:
	var opt := {"part": "0", "of": "1", "kinds": ""}
	for arg: String in OS.get_cmdline_user_args():
		opt[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var rows := HouseFill.rows()
	var table: Dictionary = preload("res://themes/theme_data.gd").table(HouseFill.TABLE)
	var odd: Array = []
	for k: String in rows:
		if not CultureForms.LOT_SIZES.has(StringName(k)) and Craft.civic_builder(StringName(k)) == 0 and not StringName(k) in M4StructureBuilder.ALL_TYPES and not StringName(k) in M5StructureBuilder.ALL_TYPES:
			odd.append(k)
		var named: Array = (rows[k]["pieces"] as Array) + (rows[k].get("upstairs", []) as Array) + ((rows[k].get("instead", {}) as Dictionary).values())
		for use: String in (rows[k].get("rooms", {}) as Dictionary):
			if use != "home" and not (table["uses"] as Dictionary).has(use):
				odd.append(k + " is used as " + use)
			for zone: Dictionary in rows[k]["rooms"][use]:
				named.append_array(zone["pieces"])
		for p: String in named:
			if not HouseFill.SIZES.has(p):
				odd.append(k + ": " + p)
	for u: String in (table["use_of"] as Dictionary).values():
		if not (table["uses"] as Dictionary).has(u):
			odd.append("use " + u)
	for u2: Dictionary in (table["uses"] as Dictionary).values():
		if u2.has("keeper") and not HouseFill.STANDS.has(String(u2["keeper"])):
			odd.append("nobody can stand at the " + String(u2["keeper"]))
	for of: Dictionary in ((table["uses"] as Dictionary).values() as Array) + (table["tenants"] as Array):
		for p2: String in (of["pieces"] as Array) + (of.get("upstairs", []) as Array):
			if not HouseFill.SIZES.has(p2):
				odd.append("piece " + p2)
	_ok("HF1", odd.is_empty() and rows.size() > 20, "%d kinds in the table, all of them forms, all pieces known" % rows.size(), odd)
	var was := RoomsSwitch.now()
	RoomsSwitch.play(RoomsSwitch.LIVED_IN - 1)
	var before := RoomsSwitch.for_site("villa")
	RoomsSwitch.play(RoomsSwitch.LIVED_IN)
	_ok("HF6", before == 0 and RoomsSwitch.for_site("villa") == RoomsSwitch.LIVED_IN and RoomsSwitch.for_site("cottage") == 0, "the number is on these kinds' sites, in a journey that has it")
	var old_ones: Array = ["market_hall", "bathhouse", "naust"]
	var now_on := old_ones.map(func(k3: String) -> int: return RoomsSwitch.for_site(k3))
	RoomsSwitch.play(RoomsSwitch.LIVED_IN - 1)
	_ok("HF6", now_on == [4, 4, 4] and old_ones.all(func(k4: String) -> bool: return RoomsSwitch.for_site(k4) == 0), "market hall, bathhouse and boat shed too: no number on them in a journey begun before")
	RoomsSwitch.play(was)
	var site := {"kind": "structure", "type": "villa", "seed": 1, "rooms": RoomsSwitch.LIVED_IN}
	var plain := RoomsSwitch.tag(site)
	HouseFill.tell(site, "inn", "inn")
	var home := {"kind": "structure", "type": "villa", "seed": 1, "rooms": RoomsSwitch.LIVED_IN}
	HouseFill.tell(home, "villa", "home")
	var older := {"kind": "structure", "type": "villa", "seed": 1}
	HouseFill.tell(older, "inn", "inn")
	_ok("HF6", site.get("use", "") == "inn" and RoomsSwitch.tag(site) != plain and RoomsSwitch.tag(home) == plain and not older.has("use"), "an inn in a villa is another house than a home in one, and only in a journey that has the rooms", RoomsSwitch.tag(site))
	# The lead, 31 December: the lift on load stays 1 to 2, never to 4: no begun journey's houses change under it.
	_ok("HF6", RoomsSwitch.of_save(0) == 0 and RoomsSwitch.of_save(1) == RoomsSwitch.UPPER_FLOOR and RoomsSwitch.of_save(2) == 2 and RoomsSwitch.of_save(3) == 3 and RoomsSwitch.of_save(4) == 4 and RoomsSwitch.NEW_JOURNEYS == 4,
		"an old save with the first pass comes out with the upper floor, every other with the rooms it had; a new journey gets the highest")
	var kinds: Array = String(opt["kinds"]).split(",") if String(opt["kinds"]) != "" else rows.keys()
	var others: Array = (table["uses"] as Dictionary).keys()
	var jobs: Array = []                                  # [kind, use, its place in the table]: each as what it mostly is and as one thing else, and all that has rooms laid out
	for i in kinds.size():
		var own := String(rows[kinds[i]].get("own", "home"))
		jobs.append([kinds[i], own, i])
		var laid: Dictionary = rows[kinds[i]].get("rooms", {})
		for use2: String in laid:
			if use2 != own:
				jobs.append([kinds[i], use2, i])
		var more := String(others[i % others.size()])
		if more != own and not laid.has(more) and not bool(rows[kinds[i]].get("only", false)):
			jobs.append([kinds[i], more, i])
	if int(opt["part"]) == 0:
		_boats()
		for form: String in ["boat_longhouse", "blackhouse", "yurt_great"]:      # these are a town's inn, tavern, guildhall and court at once
			var first := {}
			var same: Array = []
			for use3: String in ["home", "inn", "tavern", "guild", "court"]:
				var told := (_grow(form, 101, 2, RoomsSwitch.LIVED_IN, use3)["meta"].get("filled", []) as Array).filter(func(q: Array) -> bool: return String(q[0]) != "hanging").map(func(q: Array) -> String: return q[0])
				told.sort()
				if first.has(str(told)):
					same.append([first[str(told)], use3, told])
				first[str(told)] = use3
			_ok("HF9", same.is_empty(), "%s: as home, inn, tavern, guildhall and court five different rooms" % form, same if not same.is_empty() else first.keys())
	var solid := _solid()
	var planted := false
	for j in jobs.size():
		if j % int(opt["of"]) != int(opt["part"]):
			continue
		_one(rows, solid, jobs[j], j)
		if not planted and (rows[jobs[j][0]].get("floors", []) as Array).is_empty():
			planted = _plant(String(jobs[j][0]), solid)
		await process_frame
	_ok("HF3", planted or kinds.size() < 8, "PLANTED: a cupboard in a doorway was seen")
	_ok("HF12", _turned or kinds.size() < 4, "PLANTED: pieces told a step before themselves were seen")
	print("test_house_fill: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(0 if fails == 0 else 1)
