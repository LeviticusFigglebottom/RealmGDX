extends SceneTree
## Cloud CT (the lead, 1 January: a smooth brown box before the shepherd's hut): the small buildings of the open country.
##   OB1  no side of one, and no roof, shows a smooth patch in one shade larger than a door (LARGEST_M2), from the front, behind, the
##        sides and above, four seeds, three peoples; planted: the old lean-to, whose back was one board, is caught
##   OB2  each holds or wears something that tells whose work is done there (a thing carved by hand), and says it by the kind of place
##   OB3  no two of a kind are the same, and a lean-to of another trade holds other things; planted: one seed twice
##   OB4  none spends a draw of the canvas' own chance, so what stands round it stays where it stood
##   OB5  in the real places the open side of a lean-to, a privy, a hen house looks to where he comes from
##   OB6  a post and a board on end are told as one piece from foot to head (PoiWorked); planted: without the voxels none is
##   OB7  at the farms: a hen house is one piece from its legs to its ridge (until today its roof hung in the air), a winter's wood shows its
##        billets' ends; no two of two yards are the same; planted: the roof lifted off again, and the trunks it was before
##   OB8  the miller's and the woodcutters' lean-to, log heap and haystack are these too, on the same ground
##   OB9  the shepherd's place on land that falls two metres: turf hides a good part of the footings, and he still walks to all it offers (a floor
##        under everything hid them all, and its edge was a ledge across his way in: test_place_bodies_stand BS2, BS6); on flat land not a
##        voxel is another; planted: without the turf there are far more
## Run: godot --headless --path game --script res://tests/bodies/test_outbuildings.gd

const One := preload("res://world/pois/bodies/ct/tools/one_outbuilding.gd")
const Out := preload("res://world/pois/bodies/ct/ct_outbuildings.gd")
const Yard := preload("res://world/pois/bodies/ct/ct_yard.gd")
const LARGEST_M2 := 0.95
const WOOD_M2 := 0.2                     # the edge of its roof's first board is 0.18
const LANDS := [["temperate_meadow", "hearthfolk"], ["highland_moor", "clanfolk"], ["taiga", "fjordfolk"]]

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _run() -> void:
	One.enlist()
	var smooth: Array = []
	var bare: Array = []
	var same: Array = []
	for out: String in One.ALL:
		var seen := {}
		for s in [1, 2, 3, 4]:
			var land: Array = LANDS[s % LANDS.size()]
			var c: PoiCanvas = One.make(out, s, {"biome": land[0], "culture": land[1], "only_canvas": true})["canvas"]
			var far := patch(c, "left" if out == "annex" else "")       # a store leans on the house with that side
			if float(far[0]) > LARGEST_M2:
				smooth.append("%s %d %s %.2f m2" % [out, s, far[1], far[0]])
			if s == 1:
				print("  %s: largest smooth patch %.2f m2, %s" % [out, far[0], far[1]])
			if things(c).is_empty():
				bare.append("%s %d" % [out, s])
			var dig := One.make(out, s, {"only_canvas": true})["canvas"] as PoiCanvas
			var said := dig.voxel_digest() + str(_keys(dig))
			if seen.has(said):
				same.append("%s %d and %d" % [out, seen[said], s])
			seen[said] = s
	_gate("OB1", smooth.is_empty(), "no side and no roof has a smooth patch larger than %.2f m2" % LARGEST_M2, str(smooth))
	var was: Array = patch(One.make("planted", 1, {"by": _old_shed, "only_canvas": true})["canvas"])
	_gate("OB1", float(was[0]) > LARGEST_M2 * 2.0, "... and the old lean-to is caught", "%.2f m2 %s" % was)
	_gate("OB2", bare.is_empty(), "each wears or holds what tells whose work is done there", str(bare))
	_gate("OB3", same.is_empty(), "no two of a kind are the same", str(same))
	var trades := {}
	for w: String in ["lambing", "herbs", "oil", "tack", "spades", "apples", "sacks", "saws"]:
		var c2: PoiCanvas = One.make("shed", 2, {"work": w, "only_canvas": true})["canvas"]
		trades[str(things(c2)) + c2.voxel_digest()] = w
	_gate("OB3", trades.size() == 8, "a lean-to of another trade holds other things", str(trades.values()))
	var twice: Array = [1, 1].map(func(s: int) -> String: return (One.make("coop", s, {"only_canvas": true})["canvas"] as PoiCanvas).voxel_digest())
	_gate("OB3", twice[0] == twice[1], "... and one seed twice is the same one")
	_gate("OB4", _spends(), "none spends a draw of the canvas' own chance")
	_faces()
	_uprights()
	_farms()
	_others()
	_slope()
	print("OUTBUILDINGS: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


static func things(c: PoiCanvas) -> Array:
	var out := {}
	for gem: Dictionary in c.get_meta(PoiGem.META, []):
		if String(gem["form"]) == "fine":
			out[String(gem["what"])] = true
	return out.keys()


static func _keys(c: PoiCanvas) -> Array:
	return (c.get_meta(PoiGem.META, []) as Array).filter(func(g: Dictionary) -> bool: return String(g["form"]) == "fine").map(func(g: Dictionary) -> int: return int(g["key"]))


static func _old_shed(c: PoiCanvas) -> void:
	c.fill("plank", c.cx - 11, c.gy, c.cz - 8, c.cx + 11, c.gy + 15, c.cz - 8)
	for b in range(-10, 11):
		c.fill("roof", c.cx - 13, c.gy + 16 - (b + 10) / 5, c.cz + b, c.cx + 13, c.gy + 17 - (b + 10) / 5, c.cz + b)


## The largest rectangle of one shade in one plane, as one sees the thing from each side and from above: [m2, side]. What is round is left
## out (PoiRound and the chisel give it its own skin), and the ground.
static func patch(c: PoiCanvas, unseen := "") -> Array:
	var d := c.vol.get_data()
	for gem: Dictionary in c.get_meta(PoiGem.META, []):              # what is carved only stands in for itself in voxels
		if String(gem["form"]) == "fine":
			for q: int in gem["cells"]:
				d[q] = 0
	var skip := {}
	for role: String in ["ground", "soil", "straw"] if c.g("roof") != &"straw" else ["ground", "soil"]:
		for id: int in c.ids(role):
			skip[id] = true
	if c.has_meta(PoiRound.META):
		for id2: int in c.ids("wall"):
			skip[id2] = true
	return patch_of(d, Vector3i(c.sx, c.sy, c.sz), c.gy, PoiCanvas.S, skip, unseen)


static func patch_of(d: PackedByteArray, size: Vector3i, gy: int, cell_m: float, skip := {}, unseen := "") -> Array:
	var best := 0
	var at := ""
	var up := size.x * size.z
	for side: Array in [["front", 0, 1], ["back", 0, -1], ["right", 1, 1], ["left", 1, -1], ["above", 2, 1]]:
		if String(side[0]) in unseen.split(","):
			continue
		var w := size.x if int(side[1]) != 1 else size.z
		var h := size.y if int(side[1]) != 2 else size.z
		var deep: int = [size.z, size.x, size.y][side[1]]
		var cell := PackedInt32Array()
		cell.resize(w * h)
		for v in h:
			for u in w:
				if int(side[1]) != 2 and v < gy:
					continue
				for q in deep:
					var p := deep - 1 - q if int(side[2]) > 0 else q
					var i := 0
					match int(side[1]):
						0: i = u + p * size.x + v * up
						1: i = p + u * size.x + v * up
						2: i = u + v * size.x + p * up
					if d[i] != 0:
						if not (int(side[1]) == 2 and p < gy or skip.has(d[i])):
							cell[u + v * w] = 1 + d[i] + 256 * p
						break
		var high := PackedInt32Array()
		high.resize(w)
		for v in h:
			for u in w:
				var me := cell[u + v * w]
				high[u] = 0 if me == 0 else (high[u] + 1 if v > 0 and cell[u + (v - 1) * w] == me else 1)
			for u in w:
				var low := high[u]
				var e := u
				while e >= 0 and low > 0 and cell[e + v * w] == cell[u + v * w]:
					low = mini(low, high[e])
					if low * (u - e + 1) > best:
						best = low * (u - e + 1)
						at = String(side[0])
					e -= 1
	return [float(best) * cell_m * cell_m, at]


func _spends() -> bool:
	for out: String in ["shed", "privy", "coop", "oven", "rick", "woodpile", "dog_box", "annex"]:
		var c := PoiCanvas.new(PoiStyle.make("hearthfolk", "temperate_meadow"), Vector2(3, 3), 4.0, 1.0, 9, "occupied", "low")
		var fresh := PoiCanvas.new(PoiStyle.make("hearthfolk", "temperate_meadow"), Vector2(3, 3), 4.0, 1.0, 9, "occupied", "low")
		PoiGem.open(c)
		One.draw(c, {"out": out})
		if c.r01() != fresh.r01():
			return false
	return true


## Draws every small building of the yards at its real place and reads which way it was turned.
func _faces() -> void:
	var wrong: Array = []
	var n := 0
	for kind: String in ["shepherd_hut", "witch_hut", "leper_colony", "hermit_cottage", "lighthouse", "nomad_camp"]:
		for s in range(1, 9):
			var c: PoiCanvas = PoiBody.make(PoiBody.spec_of(kind, s, "temperate_meadow", "hearthfolk", {"state": "occupied", "only_canvas": true}), false)["canvas"]
			var spot := PoiBody.spot_of(kind) * 8.0
			for t: Dictionary in c.get_meta(Out.SEEN, []):
				n += 1
				var at := Vector2(float(t["x"]), float(t["z"]))
				var looks: Vector2 = t["looks"]
				# to the front, whence the way comes in, or toward the spot
				if looks.y < 0.5 and looks.dot(spot - at) < 0.0:
					wrong.append("%s %d %s at %s looks %s" % [kind, s, t["what"], at, looks])
	_gate("OB5", n >= 20 and wrong.is_empty(), "%d small buildings turn their open side to him who comes" % n, str(wrong))


func _uprights() -> void:
	var c: PoiCanvas = One.make("privy", 1, {"only_canvas": true})["canvas"]
	var tall := [0, 0]
	for told in 2:
		for rec: Array in c.vol.mesh_surfaces(Vector2i.ZERO, Vector2i(c.sx, c.sz), PoiCanvas.S, Vector3(-c.cx, -c.gy, -c.cz), true):
			var arr: Array = rec[0]
			if told == 0:
				PoiWorked.surface(arr, c.vol, Vector3(-c.cx, -c.gy, -c.cz))
			else:
				PoiWorked.surface(arr)
			var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
			for e in uv.size():
				var p := uv[e]
				if p.x < 0.0 and absf((arr[Mesh.ARRAY_NORMAL] as PackedVector3Array)[e].y) < 0.5 and floorf((-p.x - 1.0) / PoiWorked.TALL) >= 8.0:
					tall[told] += 1
	_gate("OB6", tall[0] > 200, "boards and posts on end are one piece from foot to head", str(tall[0]))
	_gate("OB6", tall[1] == 0, "... and without the voxels none is", str(tall[1]))


## How many voxels of a prop hang in the air: reached from none that stands on the ground.
static func hanging(vol: VoxelVolume, gy: int) -> int:
	var d := vol.get_data()
	var size := vol.get_size()
	var up := size.x * size.z
	var left := d.size() - d.count(0)
	var todo := PackedInt32Array()
	for i in up * (gy + 1):
		if d[i] != 0:
			d[i] = 0
			todo.append(i)
	while not todo.is_empty():
		var i2 := todo[todo.size() - 1]
		todo.resize(todo.size() - 1)
		left -= 1
		var x := i2 % size.x
		@warning_ignore("integer_division")
		var z := i2 % up / size.x
		for dy in [-up, 0, up]:
			for dz in range(-1 if z > 0 else 0, 2 if z < size.z - 1 else 1):
				for dx in range(-1 if x > 0 else 0, 2 if x < size.x - 1 else 1):
					var n: int = i2 + dx + dz * size.x + dy
					if n >= 0 and n < d.size() and d[n] != 0:
						d[n] = 0
						todo.append(n)
	return left


func _farms() -> void:
	var craft: RefCounted = load("res://world/grammar/voxel_craft.gd").new()
	var hang: Array = []
	var digs := {}
	for sd: int in [129, 140, 167]:
		var made: Dictionary = craft.call(&"build_prop", "chicken_coop", sd)
		var vol: VoxelVolume = made["vol"]
		digs[hash(vol.get_data())] = sd
		var n := hanging(vol, int(made["gy"]))
		if n > 0:
			hang.append("hen house %d: %d" % [sd, n])
		if sd == 129:                                      # planted: a hand of air under the roof, as it was
			var size := vol.get_size()
			vol.fill_box(Vector3i(0, int(made["gy"]) + 23, 0), Vector3i(size.x - 1, int(made["gy"]) + 25, size.z - 1), 0)
			_gate("OB7", hanging(vol, int(made["gy"])) > 200, "... and a roof lifted off is caught", str(hanging(vol, int(made["gy"]))))
	_gate("OB7", hang.is_empty(), "the hen house at the farm is one piece from its legs to its ridge", str(hang))
	var worst := 0.0
	for sd2: int in [81, 82, 83]:
		var wood: Dictionary = craft.call(&"build_prop", "woodpile", sd2)
		var wv: VoxelVolume = wood["vol"]
		digs[hash(wv.get_data())] = sd2
		worst = maxf(worst, float(patch_of(wv.get_data(), wv.get_size(), int(wood["gy"]), 0.0625, {}, "above,left,right")[0]))
	_gate("OB7", worst < WOOD_M2, "a winter's wood shows its billets' ends, not boards", "largest smooth patch %.2f m2" % worst)
	_gate("OB7", digs.size() == 6, "no two yards have the same", str(digs.values()))
	var pen: RefCounted = (load("res://world/grammar/voxel_craft.gd") as GDScript).get_script_constant_map()["Pen"].new(craft.get(&"pal"), 80, 48, 48, 81)
	craft.call(&"_log_stack", pen, -30, -10, 36, 4)
	var old: VoxelVolume = pen.get(&"vol")
	_gate("OB7", float(patch_of(old.get_data(), old.get_size(), 8, 0.0625, {}, "above,left,right")[0]) > WOOD_M2 * 2.0, "... and the trunks it was before are caught")


func _others() -> void:
	var seen := {}
	for kind: String in ["windmill", "woodcutters_camp"]:
		for s in range(1, 13):
			var c: PoiCanvas = PoiBody.make(PoiBody.spec_of(kind, s, "temperate_meadow", "hearthfolk", {"state": "occupied", "only_canvas": true}), false)["canvas"]
			for t: String in things(c):
				if t.begins_with("ct_"):
					seen[t] = int(seen.get(t, 0)) + 1
	_gate("OB8", seen.has("ct_rick") and seen.has("ct_logs") and seen.has("ct_litter"), "the mill's and the woodcutters' are built so too", str(seen))


func _slope() -> void:
	var fall := PoiBody.relief("shepherd_hut", Vector2.ZERO, 0.0, 0.0, func(x: float, z: float) -> float: return 0.9 * sin(x * 0.21 + 1.0) * cos(z * 0.17) - 0.9)
	var with := 0
	var bare := 0
	var far: Array = []
	var walk: GDScript = load("res://tests/bodies/test_ct_bodies.gd")
	for s in [1, 2, 3]:
		for off: bool in [false, true]:
			var spec := PoiBody.spec_of("shepherd_hut", s, "temperate_meadow", "hearthfolk", {"state": "occupied", "only_canvas": true, "relief": fall, "no_terrace": off})
			var c: PoiCanvas = PoiBody.make(spec, false)["canvas"]
			if off:
				bare += footings(c, spec)
				continue
			with += footings(c, spec)
			var seen: Variant = walk.call(&"walk", c)
			for h: Dictionary in c.hooks:
				if String(h["kind"]).get_slice(":", 0) in ["act", "stand", "person", "enter"] and not bool(walk.call(&"reached", c, seen, h["pos"])):
					far.append("%d %s" % [s, h["kind"]])
	_gate("OB9", with * 10 < bare * 7, "turf lies round what stands at the shepherd's place where the land falls", "%d faces of footings look out, without it %d" % [with, bare])
	_gate("OB9", far.is_empty(), "... and he walks to all it offers", str(far))
	var flat: Array = [false, true].map(func(off: bool) -> String: return (PoiBody.make(PoiBody.spec_of("shepherd_hut", 1, "temperate_meadow", "hearthfolk", {"only_canvas": true, "no_terrace": off}), false)["canvas"] as PoiCanvas).voxel_digest())
	_gate("OB9", flat[0] == flat[1], "... and on flat land not a voxel is another")


## Faces of what stands there that look out of the ground under its floor; its turf and earth are no footing.
static func footings(c: PoiCanvas, spec: Dictionary) -> int:
	var d := c.vol.get_data()
	var up := c.sx * c.sz
	var earth := {}
	for role: String in PoiBody.EARTH:
		for id: int in c.ids(role):
			earth[id] = true
	var n := 0
	for k in range(1, c.sz - 1):
		for i in range(1, c.sx - 1):
			for y in c.gy:
				var at := i + k * c.sx + y * up
				if d[at] == 0 or earth.has(d[at]):
					continue
				for s: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if d[at + s.x + s.y * c.sx] == 0:
						var p := c.at_m(i + s.x, 0, k + s.y)
						n += int(float(y + 1 - c.gy) * PoiCanvas.S > PoiBody.land_at(spec, p.x, p.z) + 0.06)
	return n
