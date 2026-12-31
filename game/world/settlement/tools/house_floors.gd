extends SceneTree
## Cloud CT (the lead, 31 December: "many town buildings and upper floors are empty shells"), a probe, no test: what a player finds
## behind each door, floor by floor, read from the grown voxels alone. For every kind of building a place can raise: how much floor he
## reaches from the front door, how much he sees overhead or by a stair and cannot reach, and how much of it has something on it.
##   godot --headless --path game --script res://world/settlement/tools/house_floors.gd -- [part=0 of=1] [kinds=a,b] [seeds=1] [rooms=4]
## One line a building: FLOORS {kind, people, door, floors: [{y, reach, shut, things}]}; square metres, y in metres over the ground.
## `things`: floor covered by what stands lower than the ceiling (a table, a bed, a chest), so walls are not counted.

const Craft := preload("res://world/grammar/voxel_craft.gd")
const E := 2                     # one column in E by E is asked
const BODY := 27                 # air a body needs over the floor (RoomAudit.BODY)
const STEP := 5                  # a rise this small is walked (HouseRoom.STEP)
const TALL := 34                 # what ends lower than this under open air is a thing, not a wall
const HALF := 4                  # half a body
const STOREY := 30               # floors nearer than this to each other are one storey
const HOMES := ["croft", "cottage", "longhouse", "townhouse", "smithy_house", "shop_house"]

var craft := Craft.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var opt := {"part": "0", "of": "1", "kinds": "", "seeds": "1", "rooms": "4"}
	for a: String in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var kinds: Array = []
	if String(opt["kinds"]) != "":
		kinds = Array(String(opt["kinds"]).split(","))
	else:
		for x: Dictionary in DataRoot.load_json("structures/_index.json")["registry"]:
			kinds.append(String(x["id"]))
		for k: String in (SettlementPlanner.rules()["bodies"] as Dictionary):
			if k not in kinds:
				kinds.append(k)
		for f: StringName in CultureForms.LOT_SIZES:
			if String(f) not in kinds:
				kinds.append(String(f))
		for h: String in HOMES:
			if h not in kinds:
				kinds.append(h)
	for i in kinds.size():
		if i % int(opt["of"]) != int(opt["part"]):
			continue
		for s in int(opt["seeds"]):
			_one(kinds[i], 101 + 13 * s, 1 + s % 3, int(opt["rooms"]))
		await process_frame
	quit(0)


func _one(kind: String, sd: int, wealth: int, rooms: int) -> void:
	var t0 := Time.get_ticks_msec()
	var g := craft.grow_structure(kind, sd, {"culture": "hearthfolk", "biome": "temperate_meadow", "wealth": wealth, "rooms": rooms})
	if g.is_empty() or not g.has("vol"):
		print("FLOORS ", JSON.stringify({"kind": kind, "error": "not raised"}))
		return
	print("FLOORS ", JSON.stringify({"kind": kind, "seed": sd, "wealth": wealth, "ms": Time.get_ticks_msec() - t0, "set": (g["meta"].get("filled", []) as Array).map(func(a: Array) -> String: return a[0])}.merged(floors(g["vol"], g["meta"]))))


## {door: found, floors: [...]}
static func floors(vol: VoxelVolume, meta: Dictionary) -> Dictionary:
	var at := Vector3i.ZERO
	var out := Vector2i(0, 1)
	if meta.has("front_door"):
		at = Vector3i(int(meta["front_door"][0]), int(meta["front_door"][1]), int(meta["front_door"][2]))
	elif meta.has("door"):
		at = Vector3i(int(meta["door"][0]), int(meta["door"][1]), int(meta["door"][2]))
		if meta.has("door_n"):
			out = Vector2i(int(meta["door_n"][0]), int(meta["door_n"][2]))
	else:
		return {"door": false, "floors": []}
	var sz := vol.get_size()
	var data := vol.get_data()
	var lay := sz.x * sz.z
	var nx := sz.x / E
	var nz := sz.z / E
	# every level a body can stand on, a column at a time, lowest first; and whether a roof is over it
	var stands: Array[PackedInt32Array] = []
	stands.resize(nx * nz)
	var tops := PackedInt32Array()           # the topmost solid voxel of a column
	tops.resize(nx * nz)
	for z in nz:
		for x in nx:
			var c := x * E + sz.x * z * E
			var ends := PackedInt32Array()
			var run := 0
			var top := -1
			for y in sz.y:
				if data[c + lay * y] != 0:
					run = 0
					top = y
				else:
					run += 1
					if run == BODY:
						ends.append(y - BODY + 1)
			stands[x + nx * z] = ends
			tops[x + nx * z] = top
	# the first step inside the door
	var start := Vector3i(-1, 0, 0)
	for k in range(6, 40, 2):
		var p := Vector2i(at.x, at.z) - out * k
		if p.x < 0 or p.y < 0 or p.x / E >= nx or p.y / E >= nz:
			break
		for y2: int in stands[p.x / E + nx * (p.y / E)]:
			if absi(y2 - at.y) <= 14:                  # a yard behind the door is a way in too
				start = Vector3i(p.x / E, y2, p.y / E)
				break
		if start.x >= 0:
			break
	if start.x < 0:
		return {"door": false, "floors": []}
	var sill := (at.x - out.x) * out.x + (at.z - out.y) * out.y      # nobody goes back out by the door
	var seen := {}
	var q: Array[Vector3i] = [start]
	seen[start] = true
	var h := 0
	while h < q.size():
		var c3 := q[h]
		h += 1
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var m := Vector2i(c3.x, c3.z) + d
			if m.x < 0 or m.y < 0 or m.x >= nx or m.y >= nz or m.x * E * out.x + m.y * E * out.y > sill:
				continue
			for y3: int in stands[m.x + nx * m.y]:
				var n3 := Vector3i(m.x, y3, m.y)
				if absi(y3 - c3.y) <= STEP and not seen.has(n3) and _wide(stands, nx, nz, n3):
					seen[n3] = true
					q.append(n3)
	# storeys: levels with much floor under a roof
	var by := {}
	for z2 in nz:
		for x2 in nx:
			for y4: int in stands[x2 + nx * z2]:
				if tops[x2 + nx * z2] > y4 + BODY:
					by[y4] = int(by.get(y4, 0)) + 1
	var levels: Array = []
	var ys: Array = by.keys()
	ys.sort_custom(func(a: int, b: int) -> bool: return int(by[a]) > int(by[b]) or (int(by[a]) == int(by[b]) and a < b))
	for y5: int in ys:
		if float(by[y5]) * E * E / 256.0 >= 3.0 and y5 >= start.y - 60 and levels.all(func(l: int) -> bool: return absi(l - y5) >= STOREY):
			levels.append(y5)
	levels.sort()
	if levels.all(func(l2: int) -> bool: return absi(l2 - start.y) > STEP * 2):
		levels.append(start.y)
		levels.sort()
	var res: Array = []
	for lv: int in levels:
		var reach := 0
		var shut := 0
		var things := 0
		var mine := {}
		for z3 in nz:
			for x3 in nx:
				for y6: int in stands[x3 + nx * z3]:
					if absi(y6 - lv) > STEP or tops[x3 + nx * z3] <= y6 + BODY:
						continue
					if seen.has(Vector3i(x3, y6, z3)):
						reach += 1
						mine[Vector2i(x3, z3)] = true
					else:
						shut += 1
		for z4 in nz:
			for x4 in nx:
				if mine.has(Vector2i(x4, z4)):
					continue
				# lower than TALL, open over it, and beside floor he walks on
				var i4 := x4 * E + sz.x * z4 * E
				var up := lv + TALL
				if up + 2 >= sz.y or data[i4 + lay * up] != 0 or tops[x4 + nx * z4] <= up:
					continue
				var full := false
				for y7 in range(lv + 3, lv + TALL - 4):
					if data[i4 + lay * y7] != 0:
						full = true
						break
				if not full:
					continue
				for d2: Vector2i in [Vector2i(5, 0), Vector2i(-5, 0), Vector2i(0, 5), Vector2i(0, -5), Vector2i(9, 0), Vector2i(-9, 0), Vector2i(0, 9), Vector2i(0, -9)]:
					if mine.has(Vector2i(x4, z4) + d2):
						things += 1
						break
		var m2 := float(E * E) / 256.0
		res.append({"y": snappedf(float(lv - start.y) / 16.0, 0.1), "reach": snappedf(reach * m2, 0.1), "shut": snappedf(shut * m2, 0.1), "things": snappedf(things * m2, 0.1)})
	return {"door": true, "floors": res}


## A body's width of floor: on both sides of one of the two axes nothing stands in the way.
static func _wide(stands: Array[PackedInt32Array], nx: int, nz: int, p: Vector3i) -> bool:
	var r := HALF / E
	for ax: Vector2i in [Vector2i(r, 0), Vector2i(0, r)]:
		var ok := true
		for s: int in [-1, 1]:
			var m := Vector2i(p.x, p.z) + ax * s
			if m.x < 0 or m.y < 0 or m.x >= nx or m.y >= nz:
				ok = false
				break
			var there := false
			for y: int in stands[m.x + nx * m.y]:
				if absi(y - p.y) <= STEP * 2:
					there = true
					break
			if not there:
				ok = false
				break
		if ok:
			return true
	return false
