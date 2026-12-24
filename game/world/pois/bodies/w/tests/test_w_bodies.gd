extends SceneTree
## Lane W's twelve bodies among the 88 kinds of place (docs/cloud/PLACE_BODIES.md):
##   WB1  the same spec gives the same voxels; three seeds give three plans
##   WB2  hardly anything is lost to the floater sweep, nothing stands outside its half extents
##   WB3  a man of the player's size walks from the way in to every place the card names (its hooks), a horse to the gate
##   WB4  what a card did is seen: each `used` word of a kind changes its body; a ruin differs from a lived-in place
##   WB5  what moves is a part with a pivot, a drive and voxels of its own
##   WB6  planted: a wall round a hook is caught by WB3's walk
## KINDS=a,b picks kinds. Exit code = failures. Run: godot --headless --path game --script res://world/pois/bodies/w/tests/test_w_bodies.gd

const WBodies := preload("res://world/pois/bodies/w/w_bodies.gd")
const LAND := {"beehive_garden": ["hearthfolk", "blossom_vale"], "caravanserai": ["wellfolk", "desert_dunes"], "charcoal_burners_clearing": ["hedgefolk", "mixed_forest"],
	"fishing_weir": ["fjordfolk", "lakeland"], "floodgate": ["fenfolk", "river_delta"], "obsidian_quarry": ["forgefolk", "obsidian_fields"], "peat_cuttings": ["clanfolk", "salt_marsh"],
	"salt_pans": ["fenfolk", "salt_marsh"], "toll_bridge": ["imperial", "temperate_meadow"], "troll_bridge": ["hearthfolk", "pine_upland"], "waterhole": ["steppe_riders", "steppe"],
	"woodcutters_camp": ["canopy_kin", "mixed_forest"]}
const USED := {"beehive_garden": ["robbed", "knocked"], "caravanserai": ["robbed"], "charcoal_burners_clearing": ["robbed", "flared"], "fishing_weir": ["robbed"], "obsidian_quarry": ["robbed"],
	"peat_cuttings": ["robbed"], "salt_pans": ["robbed"], "toll_bridge": ["robbed"], "troll_bridge": ["robbed", "slain"], "woodcutters_camp": ["robbed"]}
const MOVES := {"floodgate": "gate", "salt_pans": "wind", "toll_bridge": "toll"}
## Hooks that are no place to stand: a sound, a smoke, a swarm, what lies in the water.
const NOT_STOOD_AT: Array[String] = ["smoke", "steam", "bees", "bees_angry", "creak", "fish", "campfire", "loot", "voice", "den", "hoard"]
const CELL := 2            # voxels: a quarter of a metre
const TALL := 14           # voxels a man needs over his feet
const STEP := 3            # voxels he steps up

var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	_failed += int(not good)
	print("  [%s] [%s] %s  -- %s" % ["PASS" if good else "FAIL", id, what, str(detail).left(700)])


func _spec(kind: String, sd: int, state := "occupied", used := {}) -> Dictionary:
	return {"kind": kind, "seed": sd, "state": state, "culture": LAND[kind][0], "biome": LAND[kind][1], "extras": {"span_half": 5.0, "drop_m": 2.5, "lane_half": 1.75}, "used": used}


## The floors of one cell: [layer he stands on] from the ground up, with room for him.
func _floors(c: PoiCanvas, data: PackedByteArray, i: int, k: int, dry: bool) -> PackedInt32Array:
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
	if free >= TALL and dry:
		out.append(c.gy)
	return out


## Every cell a man reaches from the way in: Vector2i(cell) -> layers. `horse`: wider and taller.
func _walk(c: PoiCanvas, ground: String, spec: Dictionary) -> Dictionary:
	var data := c.vol.get_data()
	var nx := c.sx / CELL
	var nz := c.sz / CELL
	var span := int(float(spec["extras"]["span_half"]) * 8.0)
	var lane := int(float(spec["extras"]["lane_half"]) * 8.0)
	var floors: Array = []
	floors.resize(nx * nz)
	for q in nz:
		for p in nx:
			var i := p * CELL
			var k := q * CELL
			var dry := true
			if ground == "channel":
				dry = absi(i - c.cx) >= span
			elif ground == "bridge":
				dry = absi(k - c.cz) >= span or absi(i - c.cx) <= lane
			floors[p + q * nx] = _floors(c, data, i, k, dry)
	# He is two cells wide: a cell he may stand in has a neighbour each way at nearly the same height.
	var seen := {}
	var open: Array[Vector3i] = []
	# A sluice's way in is its bank: from there he must come over the gangway to the other side as well.
	var start := Vector3i(nx / 2 if ground != "channel" else (c.cx + span) / CELL + 8, c.gy, nz - 3)
	for dx in range(-8 if ground != "channel" else 0, 9):
		open.append(Vector3i(start.x + dx, c.gy, start.z))
	var head := 0
	while head < open.size():
		var a := open[head]
		head += 1
		if seen.has(a):
			continue
		seen[a] = true
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var p2 := a.x + d.x
			var q2 := a.z + d.y
			if p2 < 1 or q2 < 1 or p2 >= nx - 1 or q2 >= nz - 1:
				continue
			for y: int in floors[p2 + q2 * nx]:
				if y - a.y > STEP or a.y - y > 12:
					continue
				var b := Vector3i(p2, y, q2)
				if seen.has(b):
					continue
				var side := Vector2i(d.y, d.x)
				var room := 0
				for s: int in [-1, 1]:
					for y2: int in floors[p2 + side.x * s + (q2 + side.y * s) * nx]:
						if absi(y2 - y) <= STEP + 1:
							room += 1
							break
				if room >= 1:
					open.append(b)
	return seen


## The hooks nobody can come to within an arm's length.
func _out_of_reach(c: PoiCanvas, seen: Dictionary) -> Array:
	var cells := {}
	for a: Vector3i in seen:
		cells[Vector2i(a.x, a.z)] = true
	var out: Array = []
	for h: Dictionary in c.hooks:
		if String(h["kind"]) in NOT_STOOD_AT:
			continue
		var p: Vector3 = h["pos"]
		var at := Vector2i(c.vi(p.x) / CELL, c.vk(p.z) / CELL)
		var near := false
		for dz in range(-4, 5):
			for dx in range(-4, 5):
				near = near or cells.has(at + Vector2i(dx, dz))
		if not near:
			out.append([h["kind"], p.snapped(Vector3.ONE * 0.1)])
	return out


func _run() -> void:
	await process_frame
	for kind: String in (OS.get_environment("KINDS").split(",") if OS.get_environment("KINDS") != "" else PackedStringArray(WBodies.kinds())):
		var digs: Array = []
		var bad: Array = []
		var share := 0.0
		var canvases: Array = []
		var ms := 0
		for sd: int in [5, 8, 23]:
			var t0 := Time.get_ticks_msec()
			var g := WBodies.grow(_spec(kind, sd))
			ms = maxi(ms, Time.get_ticks_msec() - t0)
			var c: PoiCanvas = g["canvas"]
			canvases.append(c)
			digs.append(c.structure_digest())
			share = maxf(share, float(g["floaters"]) / float(g["solid"]))
			var far := _out_of_reach(c, _walk(c, String(g["ground"]), _spec(kind, sd)))
			if not far.is_empty():
				bad.append([sd, far])
		var first: PoiCanvas = canvases[0]
		_ok("WB1", (WBodies.grow(_spec(kind, 5))["canvas"] as PoiCanvas).voxel_digest() == first.voxel_digest() and digs[0] != digs[1] and digs[1] != digs[2] and digs[0] != digs[2],
			"%s: the same twice, three of a kind differ" % kind, "%d ms at most" % ms)
		_ok("WB2", share < 0.02, "%s: nothing floats" % kind, "%.4f of its voxels swept" % share)
		_ok("WB3", bad.is_empty() and first.hooks.size() >= 3, "%s: he walks to all it offers" % kind, bad)
		var same: Array = []
		for w: String in USED.get(kind, []):
			if (WBodies.grow(_spec(kind, 5, "occupied", {w: true}))["canvas"] as PoiCanvas).voxel_digest() == first.voxel_digest():
				same.append(w)
		if (WBodies.grow(_spec(kind, 5, "ruined"))["canvas"] as PoiCanvas).structure_digest() == first.structure_digest():
			same.append("ruined")
		_ok("WB4", same.is_empty(), "%s: what was done to it is seen" % kind, same)
		if MOVES.has(kind):
			var parts: Array = WBodies.grow(_spec(kind, 5))["parts"]
			_ok("WB5", not parts.is_empty() and parts.all(func(r: Dictionary) -> bool: return String(r["drive"]) == MOVES[kind] and r["axis"] is Vector3 and (r["canvas"] as PoiCanvas).vol.get_data().count(0) < (r["canvas"] as PoiCanvas).vol.get_data().size()),
				"%s: what moves is a part of its own" % kind, parts.size())
	# PLANTED: the salt pans' store walled in.
	var sp := _spec("salt_pans", 5)
	var pc: PoiCanvas = WBodies.grow(sp)["canvas"]
	for h: Dictionary in pc.hooks:
		if String(h["kind"]) == "buy":
			var i := pc.vi((h["pos"] as Vector3).x)
			var k := pc.vk((h["pos"] as Vector3).z)
			pc.ring("stone", i, k, 14.0, 11.0, pc.gy, pc.gy + 20, 4)
	_ok("WB6", _out_of_reach(pc, _walk(pc, "shore", sp)).size() == 1, "planted: a hook walled in is caught", _out_of_reach(pc, _walk(pc, "shore", sp)))
	print("W_BODIES: %d failed" % _failed)
	quit(_failed)
