class_name HouseFill
extends RefCounted
## Furnishes the bare rooms of the peoples' own houses (CultureForms): until now a villa of fifty square metres had a fire, a bed, a chest and
## a stool, as a hut had. First what the house is used as (`use`: a home, an inn, a shop, a hall; its site says it, tell()), then this people's
## form of it: which rooms it has, each for one thing, and which pieces. All of it data, `towns/house_fill.json`.
## Runs on a grown form after RoomFit, on a worker, for journeys whose rooms are RoomsSwitch.LIVED_IN or later. No dice but the house's seed.
##
## What stays free, whatever is set: the floor inside the door, three metres by three somewhere in the room (as far as it had them), a
## way of one metre to all that could be walked to before and to the front of every piece, the ring round the fire, and the windows.

const TABLE := "towns/house_fill.json"
const IRON := &"iron"               # theme-lint: ok, the palette's own material id
const E := 2                     # one cell is E by E voxels
const BODY := 27                 # air a body needs over the floor (RoomAudit.BODY)
const STEP := 5
const WIDE := 8                  # cells: a way of one metre
const OPEN := 26                 # cells: three metres, and a hand over (one cell in two is asked)
const FRONT := 6                 # cells before a piece from which it is used
const DOOR := 12                 # cells inside the door that stay free, each way
const FIRE := 9                  # cells round the fire
const USE := 6                   # cells round where somebody stands to his work
const NARROW := 6                # stairs where a metre has no room: 0.75 m
const FOOT := 5                  # cells of floor before the first tread and after the last
const HEADWAY := 39              # over a tread: his height, the lift of his next step, and two treads more, since his shoulders are still over the last ones
const TREAD := 4                 # up and on: the cottages' stairs (CottageGrammar)
const MOST := 16
const FEW := 3
const SMALL: Array[String] = ["stool", "basket", "lampstand", "jar", "stool"]      # what a room takes that has no place for anything larger
const RING := 26                 # the logs round the fire, and a voxel

const HomeSpots := preload("res://world/grammar/home_spots.gd")
const _Theme := preload("res://themes/theme_data.gd")
## What takes a stuff's place where a builder's palette (fill_built) does not have it.
const LIKE := {&"oak": [&"doak", &"dtimber", &"wood"], &"plank": [&"dplank", &"wood"], &"ochre": [&"straw", &"sand"], &"rpaint": [&"paint", &"brick"], &"straw": [&"hay", &"thatch", &"ochre"],
	&"linen": [&"canvas", &"whitewash"], &"rug": [&"rpaint", &"paint"], &"tunic": [&"bluewash", &"paint"], &"belt": [&"leather", &"wood"], &"bluewash": [&"tunic", &"slate"],
	&"whitewash": [&"plast", &"linen", &"canvas"], &"rope": [&"straw", &"canvas"], &"lamp": [&"glass", &"ember"], &"ember": [&"lamp"], &"ashlar": [&"stone"], &"cobble": [&"stone"], IRON: [&"dstone", &"stone"],
	&"soot": [&"dark", &"dstone"], &"char": [&"dark", &"dstone"]}
## Along the wall, off the wall, up: voxels. `free`: it stands in the room and not against a wall, with room on all sides.
const SIZES := {
	"bed": Vector3i(14, 26, 9), "chest": Vector3i(14, 9, 9), "cupboard": Vector3i(18, 8, 31), "shelf": Vector3i(26, 6, 32), "bench": Vector3i(24, 6, 7),
	"jars": Vector3i(26, 8, 13), "barrels": Vector3i(20, 10, 13), "sacks": Vector3i(24, 9, 10), "loom": Vector3i(24, 12, 30), "crates": Vector3i(20, 11, 18),
	"washstand": Vector3i(12, 8, 18), "cradle": Vector3i(12, 9, 9), "candles": Vector3i(14, 8, 24), "desk": Vector3i(20, 18, 14), "arms": Vector3i(20, 6, 28),
	"cushions": Vector3i(26, 12, 5), "table": Vector3i(28, 30, 13), "low_table": Vector3i(24, 24, 8),
	"couches": Vector3i(48, 38, 9), "accounts": Vector3i(40, 27, 32), "counter": Vector3i(48, 28, 32), "bar": Vector3i(48, 28, 32), "berth": Vector3i(18, 26, 26), "wall_table": Vector3i(28, 18, 16), "casks": Vector3i(30, 9, 23),
	"high_seat": Vector3i(18, 16, 28), "stalls": Vector3i(30, 14, 12), "tally": Vector3i(26, 17, 26),
	"anvil": Vector3i(16, 12, 16), "little_bar": Vector3i(28, 20, 24), "little_counter": Vector3i(26, 18, 26),
	"fireplace": Vector3i(22, 10, 32), "hot_hearth": Vector3i(40, 28, 30), "fish_rack": Vector3i(24, 8, 28),
	"lampstand": Vector3i(8, 8, 24), "basket": Vector3i(10, 8, 9), "stool": Vector3i(8, 8, 7),
	"beast_stalls": Vector3i(40, 30, 20), "hay": Vector3i(24, 12, 12), "tack": Vector3i(18, 10, 14), "weigh_beam": Vector3i(28, 12, 30),
	"towels": Vector3i(12, 8, 28), "jar": Vector3i(9, 8, 13), "tub": Vector3i(24, 18, 12),
}
## Who serves stands behind or at a piece: along it and out from its wall, in voxels (the table's `keeper` names the piece).
const STANDS := {"counter": Vector2i(40, 13), "bar": Vector2i(40, 13), "tally": Vector2i(13, 21), "beast_stalls": Vector2i(20, 34), "towels": Vector2i(6, 13), "weigh_beam": Vector2i(14, 17), "tub": Vector2i(12, 22)}
const UNDER_EAVES: Array[String] = ["beast_stalls"]      # its manger stands where the roof comes down: cut to the roof
const SMALLER := {"bar": "little_bar", "counter": "little_counter", "high_seat": "stool", "table": "wall_table", "berth": "bed", "hot_hearth": "anvil"}      # where the large one finds no place
const MANY: Array[String] = ["jars", "barrels", "sacks", "crates", "bench", "chest", "shelf", "cushions", "lampstand", "basket", "wall_table"]
const LOW_BACKED: Array[String] = ["candles", "lampstand", "wall_table", "towels"]      # what may stand before a window: it takes little of its light
const FREE: Array[String] = ["table", "low_table"]

var f: CultureForms
var nx := 0
var nz := 0
var level := 0                   # the height the most of the floor lies at, in the form's own frame
var stand := PackedByteArray()   # floor one walks from the door, at any height
var roofed := PackedByteArray()  # ... and has a roof over it
var place := PackedByteArray()   # ... at `level`, where a thing may be set
var wall := PackedByteArray()
var kept := PackedByteArray()
var kept_hard := PackedByteArray()
var _walk: PackedInt32Array      # sums of `stand`
var _from := Vector2i(-1, -1)
var _must: Array[Vector2i] = []
var open_at := Vector2i(-1, -1)      # where the open floor of the house lies (cells), when its row says it
var within := Rect2i()               # the room being furnished
var open_rect := Rect2i()            # ... as it was kept, cells
var eaves := false                   # its roof comes down to the floor: low things stand under it, where nobody can
var under := PackedByteArray()       # ... there
var wet := PackedByteArray()         # by voxel id: water is no floor (fill_built)
var ringed := false              # logs lie round its fire and a pot stands on it (_ring)
var told: Array = []             # where each piece stands, for who draws it finer (ROOMS): see _tell
var feet: Array = []             # [the height of a floor, the floor before the stairs that begin there]


static func rows() -> Dictionary:
	return _Theme.table(TABLE).get("kinds", {})


## A people's house that has a row in the table.
static func takes(kind: String) -> bool:
	return rows().has(kind)


## What a building of the civic type `type` and the planner's `role` is used as: a key of the table's `uses`, "home" for all that is none of them.
static func use_of(type: String, role: String) -> String:
	return "home" if role == "home" or role == "ruin" else String((_Theme.table(TABLE).get("use_of", {}) as Dictionary).get(type, "home"))


## Tells the site of a house what it is used as, where that changes its rooms; it goes into the prefab's key (RoomsSwitch.tag).
static func tell(site: Dictionary, type: String, role: String) -> void:
	if int(site.get("rooms", 0)) >= RoomsSwitch.LIVED_IN and takes(String(site["type"])):
		var use := use_of(type, role)
		if use != "home":
			site["use"] = use


## Whether the builder leaves `kind`'s own few pieces out, because its rooms bring theirs (`clear`: true, or the uses for which it does).
static func clears(kind: String, use := "home") -> bool:
	var c: Variant = (rows().get(kind, {}) as Dictionary).get("clear", false)
	return use in (c as Array) if c is Array else bool(c)


## A house whose rooms need no way up of this table's: its people's things (HomeSpots) take their places before the rest.
static func one_floor(kind: String) -> bool:
	return takes(kind) and ((rows()[kind] as Dictionary).get("floors", []) as Array).is_empty()


## The floor the logs round the fire will take (_ring), [] where there are none: [x, z, along x, along z].
static func ring_of(kind: String, form: CultureForms) -> Array:
	var on := bool((rows().get(kind, {}) as Dictionary).get("ring", false)) and form.hearth.x >= 0
	return [form.hearth.x - RING, form.hearth.z - RING, 2 * RING + 1, 2 * RING + 1] if on else []


## Sets the pieces out in the grown form, and the ways up where it has floors nobody came to. Returns what it set: [[piece, x, z, y, room]], voxels.
## `bare`: the ways up alone (a house the player may buy: furnishing it is his, OwnRoom).
static func fill(form: CultureForms, kind: String, use := "home", bare := false, water := PackedByteArray()) -> Array:
	var row: Dictionary = rows().get(kind, {})
	if row.is_empty() or form.door.is_empty():
		return []
	var me := HouseFill.new()
	me.f = form
	me.eaves = bool(row.get("eaves", false))
	me.wet = water
	if not bare:
		me._ring(row, use)
	var out := me._fill(row, use, bare)
	form.set_rows = me.told
	return out


## Writes down where the piece last drawn stands: [piece, x, y, z, ax, az, storey, room, k], voxels of the form's own frame (the meta's `set` has
## them in its own). (x, y, z): its corner (u 0, v 0 of _b), at its back, on the floor; (ax, az): the way it faces, out of its wall. `u` runs along
## it toward +x, or +z where it faces along x. `k`: the number _draw had. "stairs": the first tread's corner, facing the way up, `k` the treads;
## "hearth" and "pot": the middle of the fire; "hanging", "pegs": its lower corner on the wall (pegs: `k` has a digit for each of the three things, or two); "boards": where the way through the wall begins.
func _tell(what: String, x: int, y: int, z: int, face: Vector2i, storey: int, room: String, k: int) -> void:
	told.append([what, x, y, z, face.x, face.y, storey, room, k])


## The same for a house of the older builders (M7, M8), which is no CultureForms: `v` as it was built, `res` what its builder told, the front door
## to +z. Returns {filled, uses: [[what, [[x, z]]]] of its ground floor, who keeps it last}, in the volume's voxels but for the height (`filled`).
static func fill_built(v: VoxelVolume, res: Dictionary, led: RoomPieces, kind: String, use: String, sd: int, wealth: int) -> Dictionary:
	var out := {"filled": [], "uses": []}
	if not res.has("door_world_pos"):
		return out
	var form := CultureForms.new()
	var sz := v.get_size()
	var door := Vector3i(res["door_world_pos"])
	form.vol = v
	form.pal = M4BiomeData.aliased_palette(res["palette"])
	for g: StringName in LIKE:                        # a builder's palette may lack one of the cottages' stuffs
		for o: StringName in LIKE[g]:
			if not form.pal.groups.has(g) and form.pal.groups.has(o):
				form.pal.groups[g] = form.pal.groups[o]
	form.w = sz.x
	form.h = sz.y - CultureForms.Y0
	form.d = sz.z
	form.sd = sd
	form.wealth = clampi(wealth, 0, 3)
	form.pieces = led
	form.door = [door.x, door.y - CultureForms.Y0, door.z, 20, 34]
	for u: Dictionary in RoomAudit.uses_of(res.get("room_slots", {})):
		if absi(int(u["y"]) - door.y) <= STEP:
			form.uses.append([String(u["kind"]), (u["at"] as Array).map(func(p: Vector2i) -> Array: return [p.x, p.y])])
	var water := PackedByteArray()
	water.resize(256)
	for g2: StringName in (res["palette"] as VoxelPalette).groups:
		if VoxelPalette.is_water(g2):
			for id: int in (res["palette"] as VoxelPalette).groups[g2]:
				water[id] = 1
	out["filled"] = fill(form, kind, use, false, water)
	out["uses"] = form.uses
	out["set"] = above(form.set_rows, CultureForms.Y0)
	return out


## The same rows, their floor `up` voxels higher.
static func above(rows_of: Array, up: int) -> Array:
	return rows_of.map(func(r: Array) -> Array:
		var o := r.duplicate()
		o[2] = int(o[2]) + up
		return o)


## The rooms of storey `i`: [{name, at: [x0, z0, x1, z1] or none for the whole floor, pieces}].
func _rooms_of(row: Dictionary, use: String, i: int) -> Array:
	var t := _Theme.table(TABLE)
	var own := use == String(row.get("own", "home"))
	var laid: Dictionary = row.get("rooms", {})
	if laid.has(use):
		var here: Array = (laid[use] as Array).filter(func(z: Dictionary) -> bool: return int(z.get("storey", 0)) == i)
		if not here.is_empty():
			return here
	var of_use: Dictionary = (t.get("uses", {}) as Dictionary).get(use, {})
	if own or of_use.is_empty():
		of_use = row
	var pieces_of: Array = of_use.get("pieces", []) if i == 0 else of_use.get("upstairs", row.get("upstairs", []))
	var instead: Dictionary = row.get("instead", {})
	if not own:
		pieces_of = pieces_of.map(func(p: String) -> String: return String(instead.get(p, p)))
	return [{"name": use, "pieces": pieces_of}]


## What a room's list becomes by what its people can pay and by the house's own seed: the table's `means`. The first piece stays: it tells the room.
func _by_means(list: Array, use: String, row: Dictionary, storey: int) -> Array:
	var t := _Theme.table(TABLE)
	var of: Array = t.get("means", [])
	if list.size() < 2 or not use in (t.get("means_for", []) as Array) or f.wealth >= of.size():
		return list
	var m: Dictionary = of[f.wealth]
	var theirs: Dictionary = m.get("instead", {})
	var people: Dictionary = row.get("instead", {})
	var rest: Array = list.slice(1).map(func(p: String) -> String: return String(theirs.get(p, p)))
	var pool: Array = (m.get("also", []) as Array).duplicate()
	var draw := func(n: int, k: int) -> int: return mini(int(VoxelVolume.hash3(f.sd, storey * 17 + k, 907) * n), n - 1)
	for k in mini(int(m.get("n", 0)), pool.size()):
		var extra := String(pool.pop_at(int(draw.call(pool.size(), k))))
		rest.insert(int(draw.call(mini(rest.size(), 3) + 1, k + 7)), String(people.get(extra, extra)))      # early enough to find a place
	var turn: int = draw.call(3, 31)                  # ... and not every house begins with the same
	return [list[0]] + rest.slice(turn) + rest.slice(0, turn)


func _fill(row: Dictionary, use: String, bare: bool) -> Array:
	var out: Array = []
	var d: Array = f.door                             # [x, y, z, w, h], it looks to +z
	var from := Vector3i(int(d[0]), int(d[1]), int(d[2]) - 4)
	var heights: Array = row.get("floors", [])
	var landings: Array[Vector3i] = []
	var middle: Variant = (row["open"] as Dictionary).get(use) if row.get("open") is Dictionary else row.get("open")
	if middle is Array:
		open_at = Vector2i(int(middle[0]), int(middle[1])) / E
	for up: int in heights:                           # the ways up first, one over the other: each begins where the last one ended
		_must.clear()
		if not _read(from, landings.size() > 0):
			break
		var top := _flight(up)
		if top.y < 0:
			break
		out.append(["stairs", top.x, top.z, top.y, ""])
		told[-1][6] = landings.size()
		landings.append(top)
		from = top
	if f.hearth.x >= 0:
		_tell("hearth", f.hearth.x, f.hearth.y, f.hearth.z, Vector2i.ZERO, 0, "", 0)
	if bare:
		return out
	if ringed:
		_tell("pot", f.hearth.x, f.hearth.y, f.hearth.z, Vector2i.ZERO, 0, use, 0)
	for st: Array in row.get("above", []):            # floors its builder gave stairs to: where one steps off them
		landings.append(Vector3i(int(st[0]), int(st[1]), int(st[2])))
	from = Vector3i(int(d[0]), int(d[1]), int(d[2]) - 4)
	for i in landings.size() + 1:
		_must.clear()
		if not _read(from if i == 0 else landings[i - 1], i > 0):
			continue
		var here := _rooms_of(row, use, i)
		if i > 0 and i == landings.size() and use == "home" and bool(row.get("let", false)):
			here = _let(out, _Theme.table(TABLE).get("tenants", []))
		elif i > 0 and i == landings.size() and use == "inn":
			var two := _let(out, _Theme.table(TABLE).get("guest_rooms", []), true)
			if two.size() == 2:
				here = two
			for t: Array in told:
				if String(t[0]) == "boards":
					t[6] = i
		for zone: Dictionary in here:
			if not zone.has("who"):
				zone = zone.merged({"pieces": _by_means(zone["pieces"], use, row, i)}, true)
			_furnish(zone, i, out)
			_hang(String(row.get("hang", "")), int(zone.get("hang", 2)), out, i, String(zone.get("name", "")))
		if use in (_Theme.table(TABLE).get("pegs_for", []) as Array):
			within = Rect2i(0, 0, nx, nz)
			var had := out.size()
			_hang("pegs", 1 + int(f.wealth >= 2), out, i)
			if out.size() == had:                          # no straight wall of three quarters of a metre: two things on a shorter rail
				_hang("pegs2", 1 + int(f.wealth >= 2), out, i)
		if i == 0 and String(row.get("floor", "")) != "":
			_lay_floor(String(row["floor"]))
	_keeper(String(((_Theme.table(TABLE).get("uses", {}) as Dictionary).get(use, {}) as Dictionary).get("keeper", "")))
	return out


## Where who keeps the house stands to his work: a place of use more, by the first piece `what` (none: the house has his place already, or none).
func _keeper(what: String) -> void:
	if what != "" and stood.has(what):
		f.uses.append(["keeper", [stood[what]]])


func _furnish(zone: Dictionary, storey: int, out: Array) -> void:
	var at_r: Array = zone.get("at", [])
	within = Rect2i(0, 0, nx, nz) if at_r.size() < 4 else Rect2i(int(at_r[0]) / E, int(at_r[1]) / E, (int(at_r[2]) - int(at_r[0])) / E + 1, (int(at_r[3]) - int(at_r[1])) / E + 1)
	var shares: Array = _Theme.table(TABLE).get("share_by_wealth", [0.1])
	var cells := 0
	for z in range(maxi(within.position.y, 0), mini(within.end.y, nz)):
		for x in range(maxi(within.position.x, 0), mini(within.end.x, nx)):
			cells += place[x + nx * z]
	var room := float(cells) * float(shares[clampi(f.wealth, 0, shares.size() - 1)]) * float(zone.get("share", 1.0))
	var list: Array = (zone["pieces"] as Array).duplicate()
	list.append_array(list.filter(func(p: String) -> bool: return p in MANY))      # once each as written; of stores a second time
	var few := list.size()
	if not list.is_empty():                           # (a room its row leaves as it is stays so)
		list.append_array(SMALL if f.wealth > 0 else ["stool", "basket", "jar"])
	var k := storey * 40 + within.position.x
	var n := 0
	for what: String in list:
		k += 1
		if k - storey * 40 - within.position.x > few and n >= FEW:
			break
		if n >= MOST or room <= 0.0 and n >= FEW + f.wealth:      # the smallest house has a few things all the same, if they find a place
			break
		var at := _spot(what, k)
		if at.is_empty() and SMALLER.has(what):
			what = SMALLER[what]
			at = _spot(what, k)
		if at.is_empty():
			continue
		_draw(what, at, k)
		if STANDS.has(what) and not stood.has(what) and storey == 0:
			stood[what] = _spot_at(STANDS[what])
		_keep_front(at, what)
		var s: Vector3i = SIZES[what]
		room -= float(s.x * s.y) / float(E * E)
		out.append([what, int(at["x"]), int(at["z"]), level, String(zone.get("name", ""))])
		var corner := _spot_at(Vector2i.ZERO)
		var back: Vector2i = at["back"]
		_tell(what, int(corner[0]), level, int(corner[1]), -back if back != Vector2i.ZERO else Vector2i(0, 1), storey, String(zone.get("name", "")), k)
		n += 1


## What hangs on, or is painted on, a room's straight walls: a finger deep, over head-height of who sits, never over a window. No floor is lost.
func _hang(sort: String, n: int, out: Array, storey := 0, room := "") -> void:
	if sort == "":
		return
	var pegs := sort.begins_with("pegs")
	var w := 22 if not pegs else (12 if sort == "pegs" else 8)
	var high := 31 if pegs else 37
	var spots: Array = []
	for b: Vector2i in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
		var along := Vector2i(b.y, b.x).abs()
		for z in range(maxi(within.position.y, 0), mini(within.end.y, nz), 2):
			for x in range(maxi(within.position.x, 0), mini(within.end.x, nx), 2):
				if stand[x + nx * z] == 1:
					spots.append([VoxelVolume.hash3(x, z + b.x * 3 + b.y * 5, f.sd + 11), Vector2i(x, z) * E, b, along])
	spots.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	var hung: Array[Vector2i] = []
	for t: Array in spots.slice(0, 160):
		if hung.size() >= n:
			return
		var at: Vector2i = t[1]
		var b2: Vector2i = t[2]
		var al: Vector2i = t[3]
		var deep := 0
		while deep < 8 and _air(at.x + b2.x * deep, level + 24, at.y + b2.y * deep):
			deep += 1
		if deep == 0 or deep >= 8 or hung.any(func(o: Vector2i) -> bool: return Vector2(o).distance_to(Vector2(at)) < 40.0):
			continue
		var flat := true
		for u in range(-1, w + 1):
			var c := at + al * u + b2 * (deep - 1)
			for y in range(level + 15, level + high, 3):
				if not _air(c.x, y, c.y) or _air(c.x + b2.x, y, c.y + b2.y) or not _air(c.x - b2.x * 2, y, c.y - b2.y * 2):
					flat = false
					break
			if not flat:
				break
		if not flat:
			continue
		if pegs:
			var code := _peg_rail(at + b2 * (deep - 1), al, hung.size(), storey, w / 4)
			hung.append(at)
			out.append(["hanging", at.x, at.y, level, ""])
			_tell("pegs", at.x + b2.x * (deep - 1), level + 16, at.y + b2.y * (deep - 1), -b2, storey, room, code)
			continue
		f._piece(&"tapestry")
		var cloth: StringName = _pick([&"tunic", &"rpaint", &"bluewash"], hung.size())
		for u2 in w:
			var c2 := at + al * u2 + b2 * (deep - 1)
			for y2 in range(0, 20):
				var rim := u2 < 2 or u2 >= w - 2 or y2 < 2 or y2 >= 18
				var g: StringName = cloth
				if sort == "fresco":                         # a painted field in a frame: a figure, a wreath or a boat
					var dx := absi(u2 - w / 2)
					var figure := (dx <= 1 and y2 >= 5 and y2 <= 12) or (dx <= 2 and y2 in [13, 14]) or (dx <= 4 and y2 == 10) if hung.size() % 2 == 0 else absf(Vector2(u2 - w / 2 + 0.5, y2 - 9.5).length() - 5.0) < 1.0
					g = &"rpaint" if rim else (&"linen" if figure else (&"ochre" if cloth != &"rpaint" else &"bluewash"))
				else:                                        # woven: bands and a row of diamonds, the pole over it
					var dia := absi(posmod(u2, 7) - 3) + absi(y2 - 9) <= 3
					g = &"oak" if y2 == 19 else (&"ochre" if rim or y2 in [4, 14] else (&"linen" if dia else cloth))
				f.put(c2.x, level + 16 + y2, c2.y, g)
		f._done()
		hung.append(at)
		out.append(["hanging", at.x, at.y, level, ""])
		_tell("hanging", at.x + b2.x * (deep - 1), level + 16, at.y + b2.y * (deep - 1), -b2, storey, room, hung.size() - 1)


## Three things on a rail of pegs, by the house's seed and what it can pay: the tightest house has a wall for it. Returns which, a digit each.
func _peg_rail(at: Vector2i, al: Vector2i, n: int, storey: int, many := 3) -> int:
	# a thing: its columns left to right, each [from, to, stuff] under the rail (0 is the peg)
	var all := [
		[[1, 5, &"rope"], [1, 1, &"rope"], [1, 5, &"rope"]], [[1, 8, &"ochre"], [0, 0, &"ochre"], [0, 0, &"ochre"]], [[1, 2, IRON], [1, 9, &"oak"], [1, 2, IRON]],
		[[1, 7, &"linen"], [1, 8, &"linen"], [1, 7, &"linen"]], [[1, 10, &"tunic"], [0, 11, &"belt"], [1, 10, &"tunic"]], [[0, 0, IRON], [1, 6, IRON], [5, 8, IRON]],
		[[2, 5, &"ochre"], [0, 5, &"lamp"], [2, 5, &"ochre"]], [[1, 9, &"rpaint"], [0, 11, &"ochre"], [1, 9, &"rpaint"]], [[1, 4, &"straw"], [0, 5, &"straw"], [1, 4, &"straw"]]]
	var pool: Array = [[0, 1, 2, 8, 5], [0, 1, 2, 3, 5, 8], [2, 3, 4, 5, 6], [3, 4, 6, 7]][f.wealth]
	f._piece(&"peg_rail")
	for u in many * 4:
		f.put(at.x + al.x * u, level + 29, at.y + al.y * u, &"oak")
	var code := 0
	for k in many:
		var which: int = pool[mini(int(VoxelVolume.hash3(f.sd, n * 5 + k, storey + 313) * pool.size()), pool.size() - 1)]
		code = code * 10 + which
		for c in 3:
			var col: Array = all[which][c]
			for y in range(int(col[0]), int(col[1]) + 1):
				var u2 := k * 4 + c
				f.put(at.x + al.x * u2, level + 28 - y, at.y + al.y * u2, col[2])
	f._done()
	return code


## The open middle of the house has a floor worth looking at: another stone or a woven field in place of the floor's own voxels.
func _lay_floor(sort: String) -> void:
	var r0 := open_rect
	for z in range(r0.position.y * E + 2, r0.end.y * E - 2):
		for x in range(r0.position.x * E + 2, r0.end.x * E - 2):
			if not f.filled(x, level - 1, z) or not _air(x, level, z):
				continue
			var e := mini(mini(x - r0.position.x * E - 2, r0.end.x * E - 3 - x), mini(z - r0.position.y * E - 2, r0.end.y * E - 3 - z))
			var g: StringName = &""
			if sort == "mosaic":
				g = &"rpaint" if e < 2 else (&"linen" if e < 4 else (&"bluewash" if e < 6 and posmod(x + z, 6) < 3 else (&"ochre" if posmod((x / 3) + (z / 3), 4) == 0 else &"linen")))
			else:
				g = &"rpaint" if e < 2 else (&"ochre" if e == 3 or posmod(x + z, 16) < 2 or posmod(x - z, 16) < 2 else &"tunic")
			f.put(x, level - 1, z, g)


## The top floor of a house with rooms to let: a wall of boards across it with a way through, and two who rent, each with what they live by.
func _let(out: Array, who: Array, leaf := false) -> Array:
	if who.size() < 2:
		return []
	var lo := Vector2i(nx, nz)
	var hi := Vector2i(0, 0)
	for i in place.size():
		if place[i] == 1:
			lo = lo.min(Vector2i(i % nx, i / nx))
			hi = hi.max(Vector2i(i % nx, i / nx))
	var mx := (lo.x + hi.x) / 2
	var first := f.sd % who.size()
	var second := (first + 1 + (f.sd / 7) % (who.size() - 1)) % who.size()
	var whole := [{"who": true, "name": who[first]["who"], "pieces": who[first]["pieces"]}]
	for step in range(0, 12):
		for mx2: int in [mx + step, mx - step]:
			var line := true
			for z in range(lo.y, hi.y + 1):
				if place[mx2 + nx * z] == 0 or place[mx2 - 1 + nx * z] == 0:
					line = false                              # through a stair's hole or its rail: no wall there
					break
			if not line:
				continue
			for gap in range(hi.y - WIDE - 1, lo.y, -2):
				var was := stand.duplicate()
				for z2 in range(lo.y - 1, hi.y + 2):
					if z2 < gap or z2 >= gap + WIDE + 1:
						stand[mx2 + nx * z2] = 0
				_walk = _sums(stand)
				var got := _reached()
				if not _must.all(func(m: Vector2i) -> bool: return _comes(got, m, USE + 2)):
					stand = was
					_walk = _sums(stand)
					continue
				_boards(mx2, lo.y - 1, hi.y + 1, gap)
				if leaf:
					_leaf(mx2, gap, hi.y)
				out.append(["boards", mx2 * E, gap * E, level, ""])
				_tell("boards", mx2 * E, level, gap * E, Vector2i(1, 0), 0, "", 0)
				for z3 in range(maxi(gap - 1, 0), mini(gap + WIDE + 2, nz)):      # the way through stays free on both sides
					for x3 in range(mx2 - FRONT, mx2 + FRONT + 1):
						kept[x3 + nx * z3] = 1
				for z4 in range(lo.y - 1, hi.y + 2):
					if z4 < gap or z4 >= gap + WIDE + 1:
						wall[mx2 + nx * z4] = 1
						place[mx2 + nx * z4] = 0
				return [{"who": true, "name": who[first]["who"], "at": [lo.x * E, lo.y * E, (mx2 - 1) * E, hi.y * E], "pieces": who[first]["pieces"]},
					{"who": true, "name": who[second]["who"], "at": [(mx2 + 1) * E, lo.y * E, hi.x * E, hi.y * E], "pieces": who[second]["pieces"]}]
	return whole


## The door in such a wall, folded back against the boards on its right-hand side: ledges, a latch, and a number cut over the way through.
func _leaf(cx: int, gap: int, last: int) -> void:
	var z0 := (gap + WIDE + 1) * E
	var on_far := z0 + 14 > last * E                 # no boards behind it there: it hangs on the near side
	if on_far:
		z0 = gap * E - 15
	f._piece(&"door")
	for z in range(z0, z0 + 15):
		for y in range(level + 1, level + 30):
			if _air(cx * E + 1, y, z):
				f.put(cx * E + 1, y, z, &"oak" if y - level in [6, 22] else &"plank")
	f.put(cx * E + 2, level + 15, z0 + (1 if on_far else 13), IRON)
	f._done()
	for z2 in range(z0 / E, (z0 + 15) / E + 1):
		for x2 in range(cx, cx + 2):
			if z2 >= 0 and z2 < nz:
				place[x2 + nx * z2] = 0


func _boards(cx: int, z0: int, z1: int, gap: int) -> void:
	f._piece(&"panel")
	for z in range(z0 * E, (z1 + 1) * E):
		var open := z >= gap * E and z < (gap + WIDE + 1) * E
		var y := level + (31 if open else 0)
		while y < level + 44 and not f.filled(cx * E, y, z):
			f.put(cx * E, y, z, &"oak" if posmod(z, 12) == 0 or (open and y == level + 31) else &"plank")
			y += 1
	f._done()


## Round one fire in the middle: logs to sit on, low enough to step over, with gaps; a pot over it.
func _ring(row: Dictionary, use: String) -> void:
	if not bool(row.get("ring", false)) or use != String(row.get("own", "home")) or f.hearth.x < 0:
		return
	var h := f.hearth
	ringed = true
	for q in 4:
		f._piece(&"log_seat")
		for step in range(-9, 10):
			var a := PI * 0.25 + float(q) * PI * 0.5 + float(step) * 0.055
			for r2 in range(21, 25):
				var x := h.x + int(round(cos(a) * r2))
				var z := h.z + int(round(sin(a) * r2))
				if f.filled(x, h.y - 1, z) and _air(x, h.y, z):
					for y in range(h.y, h.y + 4):
						f.put(x, y, z, &"oak" if r2 in [21, 24] else &"plank")
		f._done()
	f._piece(&"pot")
	f.drum(h.x + 2, h.z - 1, h.y + 1, h.y + 4, 0.0, 3.4, IRON)      # on the stones of the hearth: what hangs over it would take the middle of the room
	f.drum(h.x + 2, h.z - 1, h.y + 4, h.y + 4, 0.0, 2.2, &"ochre")
	f._done()


# ------------------------------------------------------------------ a way up

## Stairs along a wall from this floor to the one one stands on at `up`, with the hole over them and a rail round it: treads of a quarter metre
## as the cottages have them, a metre wide. Returns where one steps off (y < 0: there is no room for them).
func _flight(up: int) -> Vector3i:
	var rise := up - level
	var n := (rise - 1) / TREAD                       # treads, the last a step under the floor above
	var run := n * TREAD / E
	var can := PackedByteArray()
	can.resize(nx * nz)
	for i in can.size():
		can[i] = 1 if place[i] == 1 and kept_hard[i] == 0 else 0
	var free := _sums(can)
	var best := INF
	var found: Array = []
	for w: int in [WIDE, NARROW]:                     # a metre wide where it can be
		for dir: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
			var lx := run if dir.x != 0 else w
			var lz := run if dir.y != 0 else w
			for z in range(0, nz - lz + 1):
				for x in range(0, nx - lx + 1):
					if not _all(free, x, z, lx, lz):
						continue
					if not _backed(x, z, lx, lz, Vector2i(-1, 0) if dir.y != 0 else Vector2i(0, -1), false) and not _backed(x, z, lx, lz, Vector2i(1, 0) if dir.y != 0 else Vector2i(0, 1), false):
						continue
					var foot := _end(x, z, lx, lz, -dir)
					var off := _end(x, z, lx, lz, dir)
					if not _all(_walk, foot.position.x, foot.position.y, foot.size.x, foot.size.y) or off.position.x < 0 or off.position.y < 0 or off.end.x > nx or off.end.y > nz:
						continue
					var far := (Vector2(x, z) + Vector2(lx, lz) * 0.5).distance_to(Vector2(nx, nz) * 0.5)      # the farthest from the middle
					if -far >= best or not _free_above(Rect2i(x, z, lx, lz), off, up):
						continue
					var was := stand.duplicate()
					_take([0, x, z, lx, lz])
					var got := _reached()
					var good := _comes(got, foot.get_center(), w / 2 + 2) and _must.all(func(m: Vector2i) -> bool: return _comes(got, m, USE + 2) or _in(m, x, z, lx, lz))
					stand = was
					_walk = _sums(stand)
					if good:
						best = -far
						found = [x, z, lx, lz, dir, foot, off]
		if not found.is_empty():
			break
	if found.is_empty():
		return Vector3i(0, -1, 0)
	_draw_flight(found, n, up)
	feet.append([level, found[5]])
	return Vector3i((found[6] as Rect2i).get_center().x * E, up, (found[6] as Rect2i).get_center().y * E)


## The floor at the end of a flight towards `dir`: as wide as it, and a body and a hand deep.
static func _end(x: int, z: int, lx: int, lz: int, dir: Vector2i) -> Rect2i:
	var deep := FOOT if mini(lx, lz) >= WIDE else FOOT - 1
	if dir.x != 0:
		return Rect2i(x + lx if dir.x > 0 else x - deep, z, deep, lz)
	return Rect2i(x, z + lz if dir.y > 0 else z - deep, lx, deep)


func _in(m: Vector2i, x: int, z: int, lx: int, lz: int) -> bool:
	return m.x >= x - 2 and m.y >= z - 2 and m.x < x + lx + 2 and m.y < z + lz + 2


## The floor above is there, with air for a head over it, where the stairs go through it and where one steps off.
func _free_above(at: Rect2i, off: Rect2i, up: int) -> bool:
	for r: Rect2i in [at, off]:
		for cz in range(r.position.y, r.end.y):
			for cx in range(r.position.x, r.end.x):
				if _air(cx * E, up - 1, cz * E) or not _air(cx * E, up, cz * E) or not _air(cx * E, up + BODY, cz * E):
					return false
				if r == at and not _air(cx * E, level + 20, cz * E):      # (a lamp on its chain)
					return false
	return true


func _draw_flight(at: Array, n: int, up: int) -> void:
	var x0 := int(at[0]) * E
	var z0 := int(at[1]) * E
	var lx := int(at[2]) * E
	var lz := int(at[3]) * E
	var dir: Vector2i = at[4]
	var length := lx if dir.x != 0 else lz
	var wide := lz if dir.x != 0 else lx
	# along: u from the foot, across: v
	var cell := func(u: int, v: int) -> Vector2i:
		return Vector2i(x0 + (u if dir.x > 0 else lx - 1 - u), z0 + v) if dir.x != 0 else Vector2i(x0 + v, z0 + (u if dir.y > 0 else lz - 1 - u))
	var c0: Vector2i = cell.call(0, 0)
	_tell("stairs", c0.x, level, c0.y, dir, 0, "", n)
	f._piece(&"stairs")
	for u in length:
		var tread := mini(u / TREAD, n - 1)
		var y := level + (tread + 1) * TREAD - 1                       # its upper voxel
		var hole := y + HEADWAY > up - 4                    # from here on a head would meet the floor above
		for v in wide:
			var c: Vector2i = cell.call(u, v)
			if hole:
				for yy in range(up - 1, level + 20, -1):      # the floor above, as thick as it is
					if yy < up - 6:
						break
					f.gone(c.x, yy, c.y)
			for yt in range(maxi(y - 5, level), y + 1):
				f.put(c.x, yt, c.y, &"oak" if yt < y or v == 0 or v == wide - 1 else &"plank")
	f._done()
	# the rail round the hole, but where one steps off
	f._piece(&"rail")
	var first := length
	for u2 in length:
		if level + (mini(u2 / TREAD, n - 1) + 1) * TREAD - 1 + HEADWAY > up - 4:
			first = mini(first, u2)
	for u3 in range(first - 1, length):
		for v2: int in ([-1, wide] if u3 >= first else range(-1, wide + 1)):
			var c2: Vector2i = cell.call(u3, v2)
			if f.filled(c2.x, up, c2.y) or not f.filled(c2.x, up - 1, c2.y):
				continue                                    # a wall is there
			f.put(c2.x, up + 14, c2.y, &"oak")
			if posmod(u3 + v2, 5) == 0:
				for yr in range(up, up + 14):
					f.put(c2.x, yr, c2.y, &"oak")
	f._done()


# ------------------------------------------------------------------ the room, read

func _air(x: int, y: int, z: int) -> bool:
	return y >= 0 and y < f.h and not f.filled(x, y, z)


## `from`: where one stands (voxels, the form's frame); `only`: this storey alone, and nothing of the door or of the works below.
func _read(from: Vector3i, only: bool) -> bool:
	level = 0
	stand = PackedByteArray()                         # each storey is read for itself
	roofed = PackedByteArray()
	place = PackedByteArray()
	wall = PackedByteArray()
	kept = PackedByteArray()
	nx = f.w / E
	nz = f.d / E
	var sz := f.vol.get_size()
	var data := f.vol.get_data()
	var lay := sz.x * sz.z
	var y0 := CultureForms.Y0
	var ways: Array[PackedInt32Array] = []            # every height one can stand at, a column at a time
	ways.resize(nx * nz)
	var sky := PackedInt32Array()
	sky.resize(nx * nz)
	sky.fill(-999)
	for z in nz:
		for x in nx:
			var c := x * E + sz.x * z * E
			var list := PackedInt32Array()
			var run := 0
			for y in sz.y:
				if data[c + lay * y] != 0:
					if run >= BODY:
						list.append(y - run - y0)
					run = 0
				else:
					run += 1
			if run >= BODY:                            # a court under the open sky is walked, nothing is set in it
				list.append(sz.y - run - y0)
				sky[x + nx * z] = sz.y - run - y0
			ways[x + nx * z] = list
	var d: Array = f.door                             # [x, y, z, w, h], it looks to +z
	var start := Vector2i(-1, -1)
	var sy := 0
	for k in range(0, 36, 2):
		var p := Vector2i(from.x, from.z - (0 if only else k)) / E
		if p.y < 0:
			break
		for y2: int in ways[p.x + nx * p.y]:
			if start.x < 0 and absi(y2 - from.y) <= STEP * 2:
				start = p
				sy = y2
		if start.x >= 0:
			break
	if start.x < 0:
		return false
	var low := PackedByteArray()                      # a bed one could step over: no way, but open to the eye
	low.resize(nx * nz)
	var at := PackedInt32Array()
	at.resize(nx * nz)
	at.fill(-999)
	at[start.x + nx * start.y] = sy
	var q: Array[Vector2i] = [start]
	var by := {}
	var h := 0
	var sill := nz if only else int(d[2]) / E - 1
	while h < q.size():
		var c2 := q[h]
		h += 1
		var here := at[c2.x + nx * c2.y]
		by[here] = int(by.get(here, 0)) + 1
		for s: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var m := c2 + s
			if m.x < 0 or m.y < 0 or m.x >= nx or m.y >= sill or at[m.x + nx * m.y] > -999:
				continue
			for y3: int in ways[m.x + nx * m.y]:
				if absi(y3 - here) <= STEP and (absi(y3 - sy) <= STEP if only else true):
					low[m.x + nx * m.y] = 1 if _on_a_thing(m, y3) or (not wet.is_empty() and wet[f.vol.get_voxel(m.x * E, y3 - 1 + CultureForms.Y0, m.y * E)] == 1) else 0
					at[m.x + nx * m.y] = y3
					q.append(m)
					break
	for y4: int in by:
		if int(by[y4]) > int(by.get(level, 0)) or not by.has(level):
			level = y4
	stand.resize(nx * nz)
	place.resize(nx * nz)
	roofed.resize(nx * nz)
	wall.resize(nx * nz)
	kept.resize(nx * nz)
	kept_hard.resize(nx * nz)
	for z2 in nz:
		for x2 in nx:
			var i := x2 + nx * z2
			stand[i] = 1 if at[i] > -999 and low[i] == 0 else 0
			roofed[i] = 1 if at[i] > -999 and absi(at[i] - level) <= STEP and at[i] != sky[i] else 0      # (a throne one can climb is no open floor)
			place[i] = 1 if at[i] == level and sky[i] != level and low[i] == 0 else 0
			if stand[i] == 0 and f.filled(x2 * E, level + 6, z2 * E) and f.filled(x2 * E, level + 9, z2 * E):
				wall[i] = 1 if f.filled(x2 * E, level + 22, z2 * E) else 2      # 2: a window in it, or a low one
	if eaves:
		_read_eaves()
	if not only:
		_give_way()
	_walk = _sums(stand)
	# what stays free
	if only:
		_keep(start, WIDE)
	else:
		for dz in range(0, DOOR):                      # the way in from the door, for the stairs too
			for dx in range(-int(d[3]) / 4 - 1, int(d[3]) / 4 + 2):
				var c3 := Vector2i(int(d[0]) / E + dx, int(d[2]) / E - 2 - dz)
				if c3.x >= 0 and c3.x < nx and c3.y >= 0:
					kept[c3.x + nx * c3.y] = 1
		if f.hearth.x >= 0:
			_keep(Vector2i(f.hearth.x, f.hearth.z) / E, FIRE - 2)
		for u: Array in f.uses:
			for t: Array in u[1]:
				_keep(Vector2i(int(t[0]), int(t[1])) / E, USE)
		for w: Array in f.works:
			_keep(Vector2i(int(w[1]), int(w[3])) / E, USE)
	kept_hard = kept.duplicate()                      # stairs may stand where a table may not
	if not only:
		_keep(Vector2i(int(d[0]), int(d[2])) / E, DOOR + 2)
		if f.hearth.x >= 0:
			_keep(Vector2i(f.hearth.x, f.hearth.z) / E, FIRE)
	for ft: Array in feet:
		if absi(int(ft[0]) - level) <= STEP:
			_keep((ft[1] as Rect2i).get_center(), WIDE + FOOT)      # past its corners too: a body comes from the side
	_under_roof(sky, at, start)
	_from = _near_wide(start, 30)
	if _from.x < 0:
		return false
	_keep_open(start if only else open_at, only)
	var got := _reached()
	for u2: Array in (f.uses if not only else []):
		for t2: Array in u2[1]:
			_want(Vector2i(int(t2[0]), int(t2[1])) / E, got)
	for ft2: Array in feet:
		if absi(int(ft2[0]) - level) <= STEP:
			_must.append((ft2[1] as Rect2i).get_center())
	if f.hearth.x >= 0 and not only:
		_want(Vector2i(f.hearth.x, f.hearth.z) / E, got)
	for gz in range(4, nz, 12):                      # every part of the house one could walk to
		for gx in range(4, nx, 12):
			if got[gx + nx * gz] == 1:
				_must.append(Vector2i(gx, gz))
	return true


## The floor of its people's own things is taken, for whoever walks and for whatever else is set out; before each one stays free.
func _give_way() -> void:
	for s: Array in f.own_things:
		var size: Vector2i = HomeSpots.SLOTS[String(s[0])]
		var way := Vector2i(int(s[4]), int(s[5]))
		var half := (size if way.y != 0 else Vector2i(size.y, size.x)) / 2
		var mid := Vector2i(int(s[1]), int(s[3]))
		for z in range((mid.y - half.y) / E, (mid.y + half.y) / E + 1):
			for x in range((mid.x - half.x) / E, (mid.x + half.x) / E + 1):
				if x >= 0 and z >= 0 and x < nx and z < nz:
					stand[x + nx * z] = 0
					place[x + nx * z] = 0
					roofed[x + nx * z] = 0
					if not under.is_empty():
						under[x + nx * z] = 0
		_keep((mid + way * (size.y / 2 + 10)) / E, USE)


## Under a roof that comes down to the floor: where there is floor and half a metre of air over it, a low thing finds its place; the roof is its wall.
func _read_eaves() -> void:
	under.resize(nx * nz)
	for z in nz:
		for x in nx:
			var i := x + nx * z
			under[i] = 1 if stand[i] == 0 and _air(x * E, level, z * E) and _air(x * E, level + 7, z * E) and not _air(x * E, level - 1, z * E) else 0
			if stand[i] == 0 and under[i] == 0 and wall[i] == 0 and not _air(x * E, level + 7, z * E):
				wall[i] = 2


## Round an open court one walks under the roof, where one can: a thing may not close that way because the court is open too.
func _under_roof(sky: PackedInt32Array, at: PackedInt32Array, start: Vector2i) -> void:
	var with_court := stand
	_from = _near_wide(start, 30)
	if _from.x < 0:
		return
	var all := _reached()
	stand = stand.duplicate()
	for i in stand.size():
		if sky[i] == at[i]:
			stand[i] = 0
	_walk = _sums(stand)
	_from = _near_wide(start, 30)
	var dry := _reached() if _from.x >= 0 else PackedByteArray()
	var both := 0
	var lost := 0
	for i2 in all.size() if not dry.is_empty() else 0:
		if all[i2] == 1 and sky[i2] != at[i2]:
			both += 1
			lost += 1 - dry[i2]
	if dry.is_empty() or lost * 7 > both:             # a wing one comes to by the court alone
		stand = with_court
		_walk = _sums(stand)


## A bed is low enough to be stepped on, and is no way all the same.
func _on_a_thing(c: Vector2i, y: int) -> bool:
	if not is_instance_valid(f.pieces):
		return false
	var i := int(f.pieces.owner.get(Vector3i(c.x * E, y - 1 + CultureForms.Y0, c.y * E), -1))
	if i < 0:
		return false
	var kind := String(f.pieces.list[i]["kind"])
	return kind not in RoomPieces.FLAT and kind not in ["stairs", "log_seat"]


func _keep(c: Vector2i, r: int) -> void:
	for z in range(maxi(c.y - r, 0), mini(c.y + r + 1, nz)):
		for x in range(maxi(c.x - r, 0), mini(c.x + r + 1, nx)):
			kept[x + nx * z] = 1


## The largest open square up to three metres, the nearest to the middle of the room, stays as it is. Upstairs (`by`: where one steps off) it is
## two and a half, by the stairs, so that a bed has a wall of its own.
func _keep_open(by: Vector2i, upstairs: bool) -> void:
	var mid := Vector2.ZERO
	var n := 0
	for i in stand.size():
		if stand[i] == 1:
			mid += Vector2(i % nx, i / nx)
			n += 1
	mid = mid / float(maxi(n, 1)) if by.x < 0 else Vector2(by)
	var under := _sums(roofed)                        # a court is open as it is
	var most := 20 if upstairs else OPEN
	for side in range(most, 9, -1):
		var best := INF
		var at := Vector2i(-1, -1)
		for z in range(0, nz - side):
			for x in range(0, nx - side):
				if _all(under, x, z, side, side):
					var far := (Vector2(x, z) + Vector2.ONE * side * 0.5).distance_squared_to(mid)
					if far < best:
						best = far
						at = Vector2i(x, z)
		if at.x >= 0:
			open_rect = Rect2i(at.x, at.y, side, side)
			var more := 1 if side < most else 0            # a tight room, one cell more all round: only one voxel in two is asked
			for z2 in range(maxi(at.y - more, 0), mini(at.y + side + more, nz)):
				for x2 in range(maxi(at.x - more, 0), mini(at.x + side + more, nx)):
					kept[x2 + nx * z2] = 1
			return


func _sums(g: PackedByteArray) -> PackedInt32Array:
	var pre := PackedInt32Array()
	pre.resize((nx + 1) * (nz + 1))
	for z in nz:
		var row := 0
		for x in nx:
			row += g[x + nx * z]
			pre[(z + 1) * (nx + 1) + x + 1] = pre[z * (nx + 1) + x + 1] + row
	return pre


func _count(pre: PackedInt32Array, x: int, z: int, w: int, d: int) -> int:
	var x0 := clampi(x, 0, nx)
	var z0 := clampi(z, 0, nz)
	var x1 := clampi(x + w, x0, nx)
	var z1 := clampi(z + d, z0, nz)
	var n := nx + 1
	return pre[z1 * n + x1] - pre[z0 * n + x1] - pre[z1 * n + x0] + pre[z0 * n + x0]


func _all(pre: PackedInt32Array, x: int, z: int, w: int, d: int) -> bool:
	return x >= 0 and z >= 0 and x + w <= nx and z + d <= nz and _count(pre, x, z, w, d) == w * d


## The low corner of a metre by metre of floor nearest to `c`.
func _near_wide(c: Vector2i, r: int) -> Vector2i:
	var best := INF
	var out := Vector2i(-1, -1)
	for z in range(c.y - r, c.y + 1):
		for x in range(c.x - r / 2, c.x + r / 2 + 1):
			if _all(_walk, x, z, WIDE, WIDE):
				var far := Vector2(x + WIDE / 2 - c.x, z + WIDE / 2 - c.y).length_squared()
				if far < best:
					best = far
					out = Vector2i(x, z)
	return out


## What a square of a metre comes over, walked from the door.
func _reached() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(nx * nz)
	var seen := PackedByteArray()
	seen.resize(nx * nz)
	if not _all(_walk, _from.x, _from.y, WIDE, WIDE):
		return out
	var q: Array[Vector2i] = [_from]
	seen[_from.x + nx * _from.y] = 1
	var h := 0
	while h < q.size():
		var c := q[h]
		h += 1
		for k in range(0, WIDE):
			out[c.x + k + nx * c.y] = 1
			out[c.x + k + nx * (c.y + WIDE - 1)] = 1
			out[c.x + nx * (c.y + k)] = 1
			out[c.x + WIDE - 1 + nx * (c.y + k)] = 1
		for s: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var m := c + s
			if _all(_walk, m.x, m.y, WIDE, WIDE) and seen[m.x + nx * m.y] == 0:
				seen[m.x + nx * m.y] = 1
				q.append(m)
	return out


func _comes(got: PackedByteArray, c: Vector2i, r: int) -> bool:
	for z in range(maxi(c.y - r, 0), mini(c.y + r + 1, nz)):
		for x in range(maxi(c.x - r, 0), mini(c.x + r + 1, nx)):
			if got[x + nx * z] == 1:
				return true
	return false


func _want(c: Vector2i, got: PackedByteArray) -> void:
	if _comes(got, c, USE):
		_must.append(c)


# ------------------------------------------------------------------ a spot for a piece

## {x, z: its low corner in voxels, w, d: along x and z, back: Vector2i towards its wall (ZERO: free)}; {} where none will do.
func _spot(what: String, k: int) -> Dictionary:
	var s: Vector3i = SIZES[what]
	var can := PackedByteArray()
	can.resize(nx * nz)
	for z0 in range(maxi(within.position.y, 0), mini(within.end.y, nz)):
		for x0 in range(maxi(within.position.x, 0), mini(within.end.x, nx)):
			var i := x0 + nx * z0
			can[i] = 1 if place[i] == 1 and stand[i] == 1 and kept[i] == 0 or eaves and under[i] == 1 and kept_hard[i] == 0 else 0
	var free := _sums(can)
	var along := ceili(float(s.x) / E)
	var deep := ceili(float(s.y) / E)
	var tried: Array = []                             # [order, x, z, w, d, back]
	var backs: Array[Vector2i] = [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]
	if what in FREE:
		backs = [Vector2i.ZERO]
	for bi in backs.size():
		var b := backs[bi]
		var w := along if b.x == 0 else deep
		var d := deep if b.x == 0 else along
		for z in range(0, nz - d + 1):
			for x in range(0, nx - w + 1):
				if not _all(free, x, z, w, d):
					continue
				if b == Vector2i.ZERO:
					if not _all(_walk, x - FRONT, z - FRONT, w + 2 * FRONT, d + 2 * FRONT):
						continue
				else:
					# a wall behind it, near and along most of it (a round one too), no window behind what is tall; the floor before it free
					if not _backed(x, z, w, d, b, s.z > 14 and what not in LOW_BACKED and not (eaves and what in UNDER_EAVES)):
						continue
					var fx := x + w if b.x < 0 else (x - FRONT if b.x > 0 else x)
					var fz := z + d if b.y < 0 else (z - FRONT if b.y > 0 else z)
					if not _all(_walk, fx, fz, FRONT if b.x != 0 else w, FRONT if b.y != 0 else d):
						continue
				tried.append([VoxelVolume.hash3(x + 31 * bi, z, f.sd + k * 7), x, z, w, d, b])
	tried.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	for t: Array in tried.slice(0, 48):
		if not _clear_over(t, s.z, eaves and what in UNDER_EAVES):
			continue
		var was := stand.duplicate()
		_take(t)
		var got := _reached()
		var mid := Vector2i(int(t[1]) + int(t[3]) / 2, int(t[2]) + int(t[4]) / 2) - (t[5] as Vector2i) * (deep / 2 + FRONT / 2)
		var good := _must.all(func(m: Vector2i) -> bool: return _in(m, int(t[1]), int(t[2]), int(t[3]), int(t[4])) or _comes(got, m, USE + 2)) and _comes(got, mid, deep / 2 + FRONT if what in FREE else FRONT)
		if good:
			_must = _must.filter(func(m2: Vector2i) -> bool: return not _in(m2, int(t[1]), int(t[2]), int(t[3]), int(t[4])))
			_must.append(mid)
			return {"x": int(t[1]) * E, "z": int(t[2]) * E, "w": int(t[3]) * E, "d": int(t[4]) * E, "back": t[5]}
		stand = was
		_walk = _sums(stand)
	return {}


func _backed(x: int, z: int, w: int, d: int, b: Vector2i, tall: bool) -> bool:
	var n := d if b.x != 0 else w
	var held := 0
	for i in n:
		for k in range(1, 5):
			var cx := x + i if b.x == 0 else (x - k if b.x < 0 else x + w - 1 + k)
			var cz := z + i if b.y == 0 else (z - k if b.y < 0 else z + d - 1 + k)
			if cx < 0 or cz < 0 or cx >= nx or cz >= nz:
				break
			var is_wall := wall[cx + nx * cz]
			if is_wall == 0:
				continue
			if tall and is_wall == 2:
				return false
			held += 1
			break
	return held * 10 >= n * 7


func _clear_over(t: Array, high: int, cut := false) -> bool:
	for z in range(int(t[2]) * E, (int(t[2]) + int(t[4])) * E):
		for x in range(int(t[1]) * E, (int(t[1]) + int(t[3])) * E):
			if _air(x, level - 1, z):
				return false
			for y in range(level, level + (7 if cut and under[x / E + nx * (z / E)] == 1 else high) + 1):
				if not _air(x, y, z):
					return false
	return true


## Nothing is set within half a metre before a piece: one opens it, and whoever looks at it sees it.
func _keep_front(at: Dictionary, what: String) -> void:
	var back: Vector2i = at["back"]
	if what in FREE or back == Vector2i.ZERO:
		return
	var r := Rect2i(int(at["x"]) / E, int(at["z"]) / E, int(at["w"]) / E, int(at["d"]) / E)
	r.position += -back * (r.size if back != Vector2i.ZERO else Vector2i.ZERO)
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var deep := (x - r.position.x if back.x < 0 else r.end.x - 1 - x) if back.x != 0 else (z - r.position.y if back.y < 0 else r.end.y - 1 - z)
			if deep < 4 and x >= 0 and z >= 0 and x < nx and z < nz:
				kept[x + nx * z] = 1


func _take(t: Array) -> void:
	for z in range(int(t[2]), int(t[2]) + int(t[4])):
		for x in range(int(t[1]), int(t[1]) + int(t[3])):
			stand[x + nx * z] = 0
	_walk = _sums(stand)


# ------------------------------------------------------------------ the pieces

var _at := {}
var stood := {}                      # piece -> [x, z]: who serves at it stands there (STANDS)


## Where (u, v) of the piece last drawn lies on the floor, as _b has it.
func _spot_at(p: Vector2i) -> Array:
	var x := int(_at["x"])
	var z := int(_at["z"])
	var back: Vector2i = _at["back"]
	if back.y > 0:
		return [x + p.x, z + int(_at["d"]) - 1 - p.y]
	if back.x < 0:
		return [x + p.y, z + p.x]
	if back.x > 0:
		return [x + int(_at["w"]) - 1 - p.y, z + p.x]
	return [x + p.x, z + p.y]


## A box of a piece in its own measure: `u` along its wall, `v` out from the wall, `y` over the floor.
func _b(u0: int, y0: int, v0: int, u1: int, y1: int, v1: int, g: StringName) -> void:
	var x := int(_at["x"])
	var z := int(_at["z"])
	var w := int(_at["w"])
	var d := int(_at["d"])
	var a := level + y0
	var b := level + y1
	var back: Vector2i = _at["back"]
	var r := Rect2i(x + u0, z + v0, u1 - u0, v1 - v0)
	if back.y > 0:
		r.position.y = z + d - 1 - v1
	elif back.x != 0:
		r = Rect2i(x + v0 if back.x < 0 else x + w - 1 - v1, z + u0, v1 - v0, u1 - u0)
	if not eaves:
		f.box(r.position.x, a, r.position.y, r.end.x, b, r.end.y, g)
		return
	for yy in range(a, b + 1):                        # cut to the roof
		for zz in range(r.position.y, r.end.y + 1):
			for xx in range(r.position.x, r.end.x + 1):
				if _air(xx, yy, zz) or is_instance_valid(f.pieces) and f.pieces.owner.has(Vector3i(xx, yy + CultureForms.Y0, zz)):
					f.put(xx, yy, zz, g)


func _scales(u: int, y: int, v: int) -> void:
	_b(u, y, v, u, y + 7, v, IRON)
	_b(u - 3, y + 7, v, u + 3, y + 7, v, IRON)
	for s: int in [-3, 3]:
		_b(u + s, y + 3, v, u + s, y + 6, v, &"rope")
		_b(u + s - 1, y + 2, v - 1, u + s + 1, y + 2, v + 1, &"ochre")


func _pick(of: Array, k: int) -> StringName:
	return of[posmod(k + f.sd, of.size())]


func _draw(what: String, at: Dictionary, k: int) -> void:
	_at = at
	var s: Vector3i = SIZES[what]
	var u := s.x - 1
	var v := s.y - 1
	var cloth: StringName = _pick([&"rug", &"tunic", &"rpaint", &"ochre"], k)
	f._piece(StringName({"cupboard": "wardrobe", "shelf": "stocked_shelf", "jars": "jar", "barrels": "barrel", "sacks": "sack", "crates": "crate", "low_table": "table", "arms": "weapon_rack", "couches": "bench", "accounts": "desk", "anvil": "anvil", "bar": "counter", "little_bar": "counter", "little_counter": "counter", "berth": "bed", "wall_table": "table", "casks": "barrel", "high_seat": "chair", "stalls": "bench", "tally": "desk", "fireplace": "interior_hearth", "hot_hearth": "interior_hearth", "fish_rack": "rack", "beast_stalls": "stall", "hay": "hay_pile", "tack": "rack", "weigh_beam": "rack", "towels": "rack", "tub": "bathtub"}.get(what, what)))
	match what:
		"bed":
			_b(0, 1, 0, u, 4, v, &"plank")
			for c: Vector2i in [Vector2i(0, 0), Vector2i(u - 1, 0), Vector2i(0, v - 1), Vector2i(u - 1, v - 1)]:
				_b(c.x, 0, c.y, c.x + 1, 0, c.y + 1, &"oak")
			_b(0, 5, 0, u, 8, 0, &"oak")
			_b(1, 5, 1, u - 1, 6, v - 1, cloth)
			_b(1, 7, 1, u - 1, 8, 5, &"linen")
		"chest":
			_b(0, 0, 0, u, 6, v, &"oak")
			_b(0, 7, 1, u, 7, v - 1, &"plank")
			for x: int in [2, u - 2]:
				_b(x, 0, v, x, 6, v, IRON)
		"cupboard":
			_b(0, 0, 0, u, 29, v - 1, &"plank")
			_b(0, 30, 0, u, 30, v, &"oak")
			_b(0, 0, v, 0, 29, v, &"oak")
			_b(u, 0, v, u, 29, v, &"oak")
			_b(u / 2, 1, v, u / 2 + 1, 29, v, &"oak")
			_b(u / 2 - 2, 14, v, u / 2 - 2, 16, v, IRON)
			_b(u / 2 + 3, 14, v, u / 2 + 3, 16, v, IRON)
		"shelf":
			for x2: int in [0, u]:
				_b(x2, 0, 0, x2, 31, v, &"oak")
			var goods: Array[StringName] = [&"straw", &"rpaint", &"linen", &"ochre", &"tunic", &"belt"]
			for r in 4:
				_b(0, r * 10 + 1, 0, u, r * 10 + 1, v, &"plank")
				var g := 2
				while r < 3 and g < u - 4:
					var ww := 3 + int(VoxelVolume.hash3(g, r, f.sd % 97 + k) * 3.0)
					_b(g, r * 10 + 2, 1, g + ww - 1, r * 10 + 4 + int(VoxelVolume.hash3(g, r, 5 + k) * 4.0), v - 1, goods[posmod(g + r + k, goods.size())])
					g += ww + 1
		"bench":
			_b(0, 5, 0, u, 6, v, &"plank")
			for x3: int in [1, u - 2]:
				_b(x3, 0, 0, x3 + 1, 4, v, &"oak")
		"jars":
			for j in 3:
				var c2 := 4 + j * 9
				var hh := 9 + posmod(j * 2 + f.sd + k, 4)
				var clay: StringName = &"rpaint" if j % 2 == 0 else &"ochre"
				_b(c2 - 2, 0, 2, c2 + 2, 0, v - 1, clay)
				_b(c2 - 3, 1, 1, c2 + 3, hh - 4, v, clay)
				_b(c2 - 2, hh - 3, 2, c2 + 2, hh - 2, v - 1, clay)
				_b(c2 - 1, hh - 1, 3, c2 + 1, hh, v - 2, &"linen")
		"barrels":
			for j2 in 2:
				var c3 := 4 + j2 * 11
				_b(c3 - 4, 0, 1, c3 + 4, 11, v - 1, &"plank")
				_b(c3 - 3, 0, 0, c3 + 3, 11, v, &"plank")
				for y: int in [2, 9]:
					_b(c3 - 4, y, 1, c3 + 4, y, v - 1, IRON)
					_b(c3 - 3, y, 0, c3 + 3, y, v, IRON)
		"sacks":
			for j3 in 3:
				var c4 := 4 + j3 * 8
				_b(c4 - 3, 0, 1, c4 + 3, 5 + j3 % 2, v - 1, &"linen")
				_b(c4 - 2, 6 + j3 % 2, 2, c4 + 2, 7 + j3 % 2, v - 2, &"linen")
				_b(c4, 8 + j3 % 2, 4, c4, 8 + j3 % 2, 4, &"rope")
		"loom":
			for x4: int in [0, u - 1]:
				_b(x4, 0, 1, x4 + 1, 28, 2, &"oak")
				_b(x4, 0, 1, x4 + 1, 1, v, &"oak")
			_b(0, 27, 1, u, 29, 3, &"oak")
			_b(3, 6, 2, u - 3, 26, 2, &"linen")
			_b(3, 6, 2, u - 3, 15, 2, cloth)
			_b(3, 3, 2, u - 3, 4, 3, &"plank")
		"crates":
			_b(0, 0, 0, 10, 9, v, &"plank")
			_b(12, 0, 1, u, 7, v - 1, &"plank")
			_b(2, 10, 1, 9, 16, v - 2, &"plank")
			for y2: int in [0, 9]:
				_b(0, y2, v, 10, y2, v, &"oak")
		"washstand":
			for x5: int in [0, u]:
				_b(x5, 0, 0, x5, 10, 0, &"oak")
				_b(x5, 0, v, x5, 10, v, &"oak")
			_b(0, 11, 0, u, 12, v, &"plank")
			_b(2, 13, 1, 7, 15, v - 1, &"whitewash")
			_b(9, 13, 2, 10, 17, 4, &"ochre")
		"cradle":
			_b(1, 0, 0, 2, 1, v, &"oak")
			_b(u - 2, 0, 0, u - 1, 1, v, &"oak")
			_b(0, 2, 0, u, 6, v, &"plank")
			_b(1, 6, 1, u - 1, 7, v - 1, &"linen")
			_b(4, 7, 1, u - 1, 8, v - 1, cloth)
		"candles":
			_b(0, 0, 0, u, 11, v, &"ashlar")
			_b(0, 12, 0, u, 12, v, cloth)
			for j4 in 3:
				_b(2 + j4 * 4, 13, 3, 3 + j4 * 4, 15 + j4 % 2 * 3, 4, &"linen")
				_b(2 + j4 * 4, 16 + j4 % 2 * 3, 3, 2 + j4 * 4, 16 + j4 % 2 * 3, 3, &"lamp")
		"desk":
			_b(0, 11, 0, u, 12, 9, &"plank")
			_b(0, 0, 0, 1, 10, 9, &"oak")
			_b(u - 1, 0, 0, u, 10, 9, &"oak")
			_b(3, 13, 2, 9, 13, 7, &"linen")
			_b(12, 13, 2, 16, 14, 5, cloth)
			_b(6, 6, 12, 13, 7, v, &"plank")                 # its stool
			for c5: Vector2i in [Vector2i(6, 12), Vector2i(13, 12), Vector2i(6, v), Vector2i(13, v)]:
				_b(c5.x, 0, c5.y, c5.x, 5, c5.y, &"oak")
		"arms":
			_b(0, 0, 0, u, 2, v, &"oak")
			_b(0, 18, 0, u, 19, 1, &"oak")
			for x6: int in [0, u]:
				_b(x6, 3, 0, x6, 19, 0, &"oak")
			for j5 in 4:
				_b(3 + j5 * 4, 3, 2, 3 + j5 * 4, 24, 2, &"plank")
				_b(3 + j5 * 4, 25, 2, 3 + j5 * 4, 27, 2, IRON)
		"cushions":
			_b(0, 0, 0, u, 1, v, &"rug")
			for j6 in 3:
				_b(1 + j6 * 8, 2, 1, 7 + j6 * 8, 4, 6, [cloth, &"ochre", &"tunic"][j6])
		"table":
			_b(0, 10, 9, u, 11, v - 9, &"plank")
			for c6: Vector2i in [Vector2i(1, 10), Vector2i(u - 2, 10), Vector2i(1, v - 11), Vector2i(u - 2, v - 11)]:
				_b(c6.x, 0, c6.y, c6.x + 1, 9, c6.y + 1, &"oak")
			for v0: int in [1, v - 4]:
				_b(1, 5, v0, u - 1, 6, v0 + 3, &"plank")
				for x7: int in [2, u - 3]:
					_b(x7, 0, v0, x7 + 1, 4, v0 + 3, &"oak")
			_b(6, 12, 13, 10, 12, 16, &"ochre")
			_b(15, 12, 13, 17, 15, 15, &"rpaint")
		"couches":                                      # three round a low table, open to the room: they eat lying down
			_b(9, 0, 0, u - 9, 5, 11, &"plank")
			_b(10, 6, 1, u - 10, 7, 10, cloth)
			for side: int in [0, u - 11]:
				_b(side, 0, 13, side + 11, 5, v, &"plank")
				_b(side + 1, 6, 14, side + 10, 7, v - 1, cloth)
				_b(side + 1, 8, 14, side + 10, 8, 17, &"linen")
			for x8: int in [11, 21, 31]:
				_b(x8, 8, 1, x8 + 6, 8, 4, &"linen")
			_b(17, 6, 17, u - 17, 7, 30, &"plank")
			for c10: Vector2i in [Vector2i(18, 18), Vector2i(u - 18, 18), Vector2i(18, 29), Vector2i(u - 18, 29)]:
				_b(c10.x, 0, c10.y, c10.x, 5, c10.y, &"oak")
			_b(19, 8, 20, 22, 8, 23, &"ochre")
			_b(25, 8, 24, 27, 9, 26, &"rpaint")
		"accounts":                                     # scrolls on the wall, a chair, the table with book, coin and scales before it
			for x9: int in [0, 13, 26, u]:
				_b(x9, 0, 0, x9, 31, 5, &"oak")
			for r4 in 4:
				_b(0, r4 * 10 + 1, 0, u, r4 * 10 + 1, 5, &"plank")
				if r4 < 3:
					for g4 in range(2, u - 3, 5):
						if g4 % 13 > 1 and VoxelVolume.hash3(g4, r4, f.sd % 97 + k) < 0.8:
							_b(g4, r4 * 10 + 2, 1, g4 + 2, r4 * 10 + 4, 4, &"linen" if (g4 + r4) % 3 != 0 else &"rpaint")
			_b(16, 0, 9, 23, 6, 13, &"oak")
			_b(16, 7, 8, 23, 17, 8, &"oak")
			_b(6, 0, 18, 7, 11, v, &"oak")
			_b(u - 7, 0, 18, u - 6, 11, v, &"oak")
			_b(5, 12, 17, u - 5, 13, v, &"plank")
			_b(16, 14, 19, 23, 14, 24, &"linen")
			_b(8, 14, 20, 10, 15, 22, &"ochre")
			_scales(u - 12, 14, 21)
		"counter", "bar":                               # goods on the wall, room for who serves, the board before it
			for x10: int in [0, u]:
				_b(x10, 0, 0, x10, 31, 5, &"oak")
			for r5 in 4:
				_b(0, r5 * 10 + 1, 0, u, r5 * 10 + 1, 5, &"plank")
			if what == "bar":
				for g5 in 4:
					_b(3 + g5 * 11, 2, 0, 11 + g5 * 11, 9, 5, &"plank")
					_b(3 + g5 * 11, 5, 6, 11 + g5 * 11, 5, 6, IRON)
					_b(7 + g5 * 11, 3, 6, 7 + g5 * 11, 3, 7, &"oak")
			var wares: Array[StringName] = [&"straw", &"rpaint", &"linen", &"ochre", &"tunic", &"belt"]
			for r6 in range(1 if what == "bar" else 0, 3):
				var g6 := 2
				while g6 < u - 5:
					var w6 := 3 + int(VoxelVolume.hash3(g6, r6, f.sd % 97 + k) * 3.0)
					_b(g6, r6 * 10 + 2, 1, g6 + w6 - 1, r6 * 10 + 4 + int(VoxelVolume.hash3(g6, r6, 5 + k) * 4.0), 4, wares[posmod(g6 + r6 + k, wares.size())])
					g6 += w6 + 1
			_b(0, 0, 21, u - 12, 13, v - 1, &"plank")
			_b(0, 14, 20, u - 12, 15, v, &"oak")
			if what == "bar":
				for m6 in 3:
					_b(5 + m6 * 9, 16, 23, 7 + m6 * 9, 19, 25, &"ochre")
			else:
				_scales(8, 16, 24)
				_b(20, 16, 22, 26, 18, 25, cloth)
		"casks":                                        # three on their rack, tapped, the mugs over them: where a bar has no room
			for g8 in 3:
				var c12 := g8 * 10
				_b(c12, 3, 0, c12 + 8, 11, v - 1, &"plank")
				_b(c12 + 1, 2, 0, c12 + 7, 12, v - 1, &"plank")
				_b(c12, 5, v - 1, c12 + 8, 5, v - 1, IRON)
				_b(c12 + 4, 4, v, c12 + 4, 4, v, &"oak")
			_b(0, 0, 1, u, 1, v - 1, &"oak")
			_b(0, 17, 0, u, 18, 4, &"plank")
			for g9 in 4:
				_b(3 + g9 * 7, 19, 1, 5 + g9 * 7, 22, 3, &"ochre")
		"high_seat":                                    # who judges sits a step over the others
			_b(0, 0, 0, u, 3, v, &"oak")
			_b(4, 4, 1, u - 4, 10, 9, &"plank")
			_b(4, 11, 1, u - 4, 26, 2, &"oak")
			_b(6, 13, 3, u - 6, 23, 3, cloth)
			_b(5, 27, 1, 6, 27, 2, &"ochre")
			_b(u - 6, 27, 1, u - 5, 27, 2, &"ochre")
			_b(4, 11, 3, 5, 14, 9, &"oak")
			_b(u - 5, 11, 3, u - 4, 14, 9, &"oak")
		"stalls":                                       # two rows one behind the other: who has come to hear
			for v9: int in [0, 9]:
				_b(0, 5 + (3 if v9 == 0 else 0), v9, u, 6 + (3 if v9 == 0 else 0), v9 + 4, &"plank")
				for x13: int in [1, u - 2]:
					_b(x13, 0, v9 + 1, x13 + 1, 4 + (3 if v9 == 0 else 0), v9 + 3, &"oak")
		"tally":                                        # a standing desk with the book, a board of notches on the wall
			_b(0, 12, 0, u, 25, 0, &"plank")
			for g10 in range(2, u - 1, 3):
				_b(g10, 14 + g10 % 4, 1, g10, 22, 1, &"linen")
			_b(2, 0, 10, 3, 12, v, &"oak")
			_b(u - 3, 0, 10, u - 2, 12, v, &"oak")
			_b(1, 13, 9, u - 1, 14, v, &"plank")
			_b(5, 15, 10, 12, 15, 15, &"linen")
			_scales(19, 15, 12)
		"wall_table":                                   # a board along the wall, a bench before it
			_b(0, 10, 0, u, 11, 9, &"plank")
			for x12: int in [1, u - 2]:
				_b(x12, 0, 1, x12 + 1, 9, 8, &"oak")
				_b(x12, 0, 13, x12 + 1, 4, 16, &"oak")
			_b(0, 5, 12, u, 6, v, &"plank")
			for m7 in 2:
				_b(6 + m7 * 13, 12, 5, 7 + m7 * 13, 15, 6, &"ochre")
			_b(12, 12, 3, 16, 12, 7, &"straw")
		"berth":
			_b(4, 1, 0, u, 4, v, &"plank")
			_b(4, 5, 0, u, 8, 0, &"oak")
			_b(5, 5, 1, u - 1, 6, v - 1, cloth)
			_b(5, 7, 1, u - 1, 8, 5, &"linen")
			_b(0, 0, 0, 0, 24, v, &"linen")
			for z8: int in [0, v]:
				_b(0, 0, z8, 0, 25, z8, &"oak")
			_b(0, 25, 0, 0, 25, v, &"oak")
		"fireplace":
			_b(0, 0, 0, u, 1, v, &"cobble")
			_b(0, 2, 0, 3, 20, v - 2, &"cobble")
			_b(u - 3, 2, 0, u, 20, v - 2, &"cobble")
			_b(0, 21, 0, u, 24, v - 1, &"cobble")
			_b(4, 2, 0, u - 4, 20, 0, &"soot")
			_b(3, 25, 0, u - 3, 31, v - 4, &"cobble")
			_b(6, 2, 2, u - 6, 3, 5, &"ember")
			_b(8, 4, 3, u - 8, 4, 4, &"char")
			f.hearth = Vector3i(int(at["x"]) + int(at["w"]) / 2, level, int(at["z"]) + int(at["d"]) / 2)
		"hot_hearth":                                   # a smith's: the bed of coals, a tub, the anvil on its block
			_b(0, 0, 0, 21, 11, 13, &"cobble")
			_b(3, 12, 3, 18, 12, 10, &"ember")
			_b(0, 12, 0, 21, 29, 1, &"cobble")
			_b(27, 0, 0, u, 8, 9, &"plank")
			_b(28, 8, 1, u - 1, 8, 8, &"bluewash")
			_b(9, 0, 20, 14, 7, 25, &"oak")
			_b(7, 8, 21, 17, 11, 24, IRON)
		"fish_rack":
			for x11: int in [0, u]:
				_b(x11, 0, 3, x11, 27, 4, &"oak")
			_b(0, 26, 3, u, 27, 4, &"oak")
			for g7 in 5:
				_b(3 + g7 * 4, 16, 3, 4 + g7 * 4, 25, 3, &"linen" if g7 % 2 == 0 else &"ochre")
		"beast_stalls":                                 # two bays with their manger, hay in it, straw underfoot; open to the room
			for x14: int in [0, 19, 38]:
				_b(x14, 0, 0, x14 + 1, 12, v, &"plank")
				_b(x14, 13, 0, x14 + 1, 13, v, &"oak")
				_b(x14, 0, v - 1, x14 + 1, 19, v, &"oak")
			for x15: int in [2, 21]:
				_b(x15, 0, 1, x15 + 16, 1, v - 4, &"straw")
				_b(x15, 2, 0, x15 + 16, 6, 7, &"oak")
				_b(x15, 7, 7, x15 + 16, 8, 7, &"oak")
				_b(x15, 7, 1, x15 + 16, 8, 6, &"straw")
				_b(x15 + 3, 9, 1, x15 + 12, 10, 5, &"straw")
				_b(x15 + 14, 5, 8, x15 + 14, 7, 8, IRON)            # the ring he is tied to
		"hay":                                          # a heap and the fork lying on it
			_b(0, 0, 0, u, 3, v, &"straw")
			_b(2, 4, 0, u - 3, 7, v - 2, &"straw")
			_b(5, 8, 1, u - 8, 10, v - 5, &"straw")
			_b(4, 8, v - 3, u - 3, 8, v - 3, &"oak")
			_b(2, 8, v - 5, 3, 8, v - 1, IRON)
		"tack":                                       # on its trestle, a bridle over the end
			for x16: int in [2, u - 3]:
				_b(x16, 0, 1, x16 + 1, 7, 2, &"oak")
				_b(x16, 0, v - 2, x16 + 1, 7, v - 1, &"oak")
			_b(0, 7, 4, u, 8, 5, &"oak")
			_b(4, 9, 2, u - 5, 10, v - 2, &"belt")
			_b(5, 5, 1, u - 6, 8, 1, &"belt")
			_b(5, 5, v - 1, u - 6, 8, v - 1, &"belt")
			_b(4, 11, 3, 5, 12, v - 3, &"belt")
			_b(u - 6, 11, 3, u - 5, 13, v - 3, &"belt")
			_b(0, 3, v - 3, 0, 9, v - 3, &"rope")
		"weigh_beam":                                   # the public scales: a beam on its post, a laden board at one end, the weights at the other
			_b(u / 2, 0, 5, u / 2 + 1, 28, 6, &"oak")
			_b(u / 2 - 5, 0, 4, u / 2 + 6, 1, 7, &"oak")
			_b(2, 26, 5, u - 2, 27, 6, IRON)
			for x17: int in [5, u - 5]:
				_b(x17, 7, 5, x17, 25, 5, &"rope")
				_b(x17 - 4, 5, 1, x17 + 4, 6, v - 1, &"plank")
			_b(2, 7, 2, 8, 12, v - 2, &"linen")
			for w17 in 3:
				_b(u - 8 + w17 * 3, 7, 3, u - 7 + w17 * 3, 8 + w17 * 2, 5, IRON)
			_b(0, 0, 0, 7, 2, 3, IRON)
		"towels":                                       # clean linen over two rails, oil and soap on the board over them
			for x18: int in [0, u]:
				_b(x18, 0, 1, x18, 24, 2, &"oak")
				_b(x18, 0, 0, x18, 1, v, &"oak")
			for y18: int in [11, 21]:
				_b(0, y18, 2, u, y18, 2, &"oak")
				for g18 in 2:
					_b(1 + g18 * 5, y18 - 8 + posmod(g18 + k, 3), 3, 4 + g18 * 5, y18 + 1, 3, &"linen" if (g18 + y18) % 2 == 0 else &"whitewash")
					_b(1 + g18 * 5, y18 + 1, 1, 4 + g18 * 5, y18 + 1, 3, &"linen")
			_b(0, 24, 0, u, 24, 5, &"plank")
			for j18 in 2:
				_b(2 + j18 * 5, 25, 1, 4 + j18 * 5, 27, 3, &"ochre" if j18 != 1 else &"rpaint")
		"jar":
			_b(2, 0, 2, 6, 0, v - 1, &"ochre")
			_b(1, 1, 1, 7, 8, v, &"ochre")
			_b(1, 5, 1, 7, 5, v, &"rpaint")
			_b(2, 9, 2, 6, 10, v - 1, &"ochre")
			_b(3, 11, 3, 5, 12, v - 2, &"linen")
		"tub":                                          # staves and hoops, the water warm
			_b(2, 0, 2, u - 2, 1, v - 2, &"plank")
			for y19 in range(0, 11):
				var hoop: StringName = IRON if y19 in [2, 8] else &"plank"
				_b(3, y19, 0, u - 3, y19, 1, hoop)
				_b(3, y19, v - 1, u - 3, y19, v, hoop)
				_b(0, y19, 3, 1, y19, v - 3, hoop)
				_b(u - 1, y19, 3, u, y19, v - 3, hoop)
				for c19: Vector2i in [Vector2i(1, 1), Vector2i(u - 2, 1), Vector2i(1, v - 2), Vector2i(u - 2, v - 2)]:
					_b(c19.x, y19, c19.y, c19.x + 1, y19, c19.y + 1, hoop)
			_b(3, 7, 2, u - 3, 8, v - 2, &"bluewash")
			_b(2, 7, 3, 2, 8, v - 3, &"bluewash")
			_b(u - 2, 7, 3, u - 2, 8, v - 3, &"bluewash")
		"anvil":                                         # on its block, a waist's height; hammer and tongs on a strap round it, a slack tub beside
			_b(4, 0, 3, 11, 7, 10, &"oak")
			_b(4, 5, 3, 11, 5, 10, IRON)
			_b(6, 8, 4, 9, 9, 9, IRON)
			_b(5, 10, 4, 11, 12, 9, IRON)
			_b(2, 11, 5, 4, 12, 8, IRON)
			_b(0, 12, 6, 1, 12, 7, IRON)
			_b(12, 11, 5, 13, 12, 8, IRON)
			_b(7, 13, 6, 9, 14, 8, IRON)
			_b(10, 13, 7, 14, 13, 7, &"plank")
			_b(5, 1, 11, 5, 7, 11, IRON)
			_b(8, 2, 11, 8, 7, 11, IRON)
			_b(13, 0, 0, u, 6, 3, &"plank")
			_b(14, 6, 1, u - 1, 6, 2, &"bluewash")
		"little_bar":                                    # two casks on a cradle and a board before them: a house that sells its own ale
			for c20 in 2:
				var c21 := 2 + c20 * 13
				_b(c21, 1, 0, c21 + 10, 1, 7, &"oak")
				_b(c21 + 1, 2, 0, c21 + 9, 10, 7, &"plank")
				for y21: int in [3, 9]:
					_b(c21 + 1, y21, 8, c21 + 9, y21, 8, IRON)
				_b(c21 + 5, 4, 8, c21 + 5, 5, 9, IRON)
			_b(0, 15, v - 5, u, 16, v, &"plank")
			for x22: int in [0, u - 1]:
				_b(x22, 0, v - 4, x22 + 1, 14, v - 1, &"oak")
			_b(2, 4, v - 2, u - 2, 5, v - 2, &"oak")
			for m22 in 3:
				_b(4 + m22 * 7 + k % 3, 17, v - 3, 5 + m22 * 7 + k % 3, 19, v - 2, [&"ochre", IRON, &"oak"][(m22 + k) % 3])
			_b(u - 1, 17, 0, u, 23, 0, &"oak")
		"little_counter":                                # a chest-high board on trestles, a balance, goods in a tray, a shelf of them behind
			_b(0, 20, 0, u, 20, 4, &"plank")
			for g23 in 5:
				_b(1 + g23 * 5, 21, 1, 3 + g23 * 5, 22 + (g23 + k) % 4, 3, [&"straw", &"linen", &"rpaint", &"ochre", &"tunic"][(g23 + k) % 5])
			for x23: int in [0, u]:
				_b(x23, 0, 0, x23, 19, 0, &"oak")
			_b(0, 14, v - 6, u, 15, v, &"plank")
			for x24: int in [1, u - 2]:
				_b(x24, 0, v - 5, x24 + 1, 13, v - 1, &"oak")
			_b(2, 16, v - 4, 10, 16, v - 1, &"oak")
			_b(3, 17, v - 3, 9, 17, v - 2, cloth)
			_scales(u - 7, 16, v - 3)
		"lampstand":
			_b(1, 0, 1, u - 1, 1, v - 1, IRON)
			_b(3, 2, 3, 4, 16, 4, IRON)
			_b(1, 17, 1, u - 1, 18, v - 1, IRON)
			_b(2, 19, 2, 5, 20, 5, &"ember")
			_b(3, 21, 3, 4, 22, 4, &"lamp")
		"basket":
			_b(1, 0, 1, u - 1, 0, v - 1, &"straw")
			_b(0, 1, 0, u, 5, v, &"straw")
			_b(1, 5, 1, u - 1, 6, v - 1, cloth)
			_b(3, 7, 2, u - 3, 7, v - 2, &"linen")
		"stool":
			_b(0, 5, 0, u, 6, v, &"plank")
			for c9: Vector2i in [Vector2i(1, 1), Vector2i(u - 1, 1), Vector2i(1, v - 1), Vector2i(u - 1, v - 1)]:
				_b(c9.x, 0, c9.y, c9.x, 4, c9.y, &"oak")
		"low_table":
			_b(0, 0, 0, u, 0, v, &"rug")
			_b(6, 5, 6, u - 6, 6, v - 6, &"plank")
			for c7: Vector2i in [Vector2i(7, 7), Vector2i(u - 8, 7), Vector2i(7, v - 8), Vector2i(u - 8, v - 8)]:
				_b(c7.x, 1, c7.y, c7.x + 1, 4, c7.y + 1, &"oak")
			_b(10, 7, 10, 13, 7, 13, &"ochre")
			for c8: Vector2i in [Vector2i(9, 0), Vector2i(9, v - 4)]:
				_b(c8.x, 1, c8.y, c8.x + 6, 2, c8.y + 4, cloth)
	f._done()
