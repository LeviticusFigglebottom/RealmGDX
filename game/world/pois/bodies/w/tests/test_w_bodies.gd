extends SceneTree
## Lane W's bodies, beside what test_place_bodies holds every body to: a man of the player's size walks from the way in to
## every place an act is done and to every person (not only room to stand there), three seeds a kind.
##   WB3  he walks to all it offers     WB4  looted and ruined are seen     WB6  planted: a wall round an act is caught
## KINDS=a,b picks kinds. Run: godot --headless --path game --script res://world/pois/bodies/w/tests/test_w_bodies.gd

const LAND := {"caravanserai": ["desert_dunes", "wellfolk"], "obsidian_quarry": ["obsidian_fields", "forgefolk"], "salt_pans": ["salt_marsh", "fenfolk"],
	"peat_cuttings": ["salt_marsh", "clanfolk"], "fishing_weir": ["lakeland", "fjordfolk"], "waterhole": ["steppe", "steppe_riders"]}
const CELL := 2            # voxels: a quarter of a metre
const TALL := 14           # voxels a man needs over his feet
const STEP := 1            # voxels he steps up (0.25 m holds the hero in the living physics, Y)

var _failed := 0


func _initialize() -> void:
	_run()
	print("W_BODIES: %d failed" % _failed)
	quit(_failed)


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	_failed += int(not good)
	print("  [%s] [%s] %s  -- %s" % ["PASS" if good else "FAIL", id, what, str(detail).left(700)])


func _made(kind: String, sd: int, more := {}) -> Dictionary:
	var l: Array = LAND.get(kind, ["mixed_forest", "hearthfolk"])
	var spec := PoiBody.spec_of(kind, sd, l[0], l[1], more)
	spec["keep_canvas"] = true
	return PoiBody.make(spec, false)


## The floors of one column: the layers he can stand on, with room for him.
func _floors(c: PoiCanvas, data: PackedByteArray, i: int, k: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var lay := c.sx * c.sz
	var at := i + k * c.sx
	var free := 0
	for y in range(c.sy - 1, c.gy - 1, -1):
		if data[at + y * lay] == 0:
			free += 1
			continue
		if free >= TALL:
			out.append(y + 1)
		free = 0
	if free >= TALL:
		out.append(c.gy)
	return out


## Every cell a man reaches from the way in (Vector2i -> true).
func _walk(c: PoiCanvas, spot: Vector2) -> Dictionary:
	var data := c.vol.get_data()
	var nx := c.sx / CELL
	var nz := c.sz / CELL
	var floors: Array = []
	floors.resize(nx * nz)
	for q in nz:
		for p in nx:
			floors[p + q * nx] = _floors(c, data, p * CELL, q * CELL)
	var cells := {}
	var seen := {}
	var open: Array[Vector3i] = [Vector3i(c.vi(spot.x) / CELL, c.gy, nz - 4)]
	var head := 0
	while head < open.size():
		var a := open[head]
		head += 1
		if seen.has(a):
			continue
		seen[a] = true
		cells[Vector2i(a.x, a.z)] = true
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var p2 := a.x + d.x
			var q2 := a.z + d.y
			if p2 < 1 or q2 < 1 or p2 >= nx - 1 or q2 >= nz - 1:
				continue
			for y: int in floors[p2 + q2 * nx]:
				if y - a.y > STEP or a.y - y > 12 or seen.has(Vector3i(p2, y, q2)):
					continue
				# He is two cells wide: the cell beside this one holds him as well.
				var room := false
				for s: int in [-1, 1]:
					for y2: int in floors[p2 + d.y * s + (q2 + d.x * s) * nx]:
						room = room or absi(y2 - y) <= STEP + 2
				if room:
					open.append(Vector3i(p2, y, q2))
	return cells


func _far(kind: String, made: Dictionary) -> Array:
	var c: PoiCanvas = made["canvas"]
	var cells := _walk(c, PoiBody.spot_of(kind))
	var out: Array = []
	for h: Dictionary in c.hooks:
		var hk := String(h["kind"])
		if not (hk.begins_with("act:") or hk.begins_with("person:")):
			continue
		var p: Vector3 = h["pos"]
		var at := Vector2i(c.vi(p.x) / CELL, c.vk(p.z) / CELL)
		var near := false
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				near = near or cells.has(at + Vector2i(dx, dz))
		if not near:
			out.append([hk, p.snapped(Vector3.ONE * 0.1)])
	return out


func _run() -> void:
	PoiBody.warm()
	var only := OS.get_environment("KINDS").split(",", false)
	for kind: String in PoiBody.rows():
		if String(PoiBody.row(kind)["lane"]) != "w" or kind == "windmill" or (not only.is_empty() and kind not in only):
			continue
		var bad: Array = []
		for sd: int in [5, 8, 23]:
			var f := _far(kind, _made(kind, sd))
			if not f.is_empty():
				bad.append([sd, f])
		_ok("WB3", bad.is_empty(), "%s: he walks to all it offers" % kind, bad)
		var first: String = _made(kind, 5)["vdigest"]
		var ruin: String = _made(kind, 5, {"state": "ruined"})["vdigest"]
		var bare: String = _made(kind, 5, {"marks": {"looted": true, "did": {}}})["vdigest"]
		var may_be_looted := kind not in ["waterhole", "floodgate"]
		_ok("WB4", ruin != first and (bare != first or not may_be_looted), "%s: robbed and ruined are seen" % kind)
	var m := _made("salt_pans", 5)
	var c: PoiCanvas = m["canvas"]
	for h: Dictionary in c.hooks:
		if String(h["kind"]) == "act:buy":
			c.ring("stone", c.vi((h["pos"] as Vector3).x), c.vk((h["pos"] as Vector3).z), 14.0, 11.0, c.gy, c.gy + 20, 4)
	_ok("WB6", _far("salt_pans", m).size() == 1, "planted: an act walled in is caught", _far("salt_pans", m))
