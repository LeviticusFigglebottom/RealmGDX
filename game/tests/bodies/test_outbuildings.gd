extends SceneTree
## Cloud CT (the lead, 1 January: a smooth brown box before the shepherd's hut): the small buildings of the open country.
##   OB1  no side of one, and no roof, shows a smooth patch in one shade larger than a door (LARGEST_M2), from the front, behind, the
##        sides and above, four seeds, three peoples; planted: the old lean-to, whose back was one board, is caught
##   OB2  each holds or wears something that tells whose work is done there (a thing carved by hand), and says it by the kind of place
##   OB3  no two of a kind are the same, and a lean-to of another trade holds other things; planted: one seed twice
##   OB4  none spends a draw of the canvas' own chance, so what stands round it stays where it stood
##   OB5  in the real places the open side of a lean-to, a privy, a hen house looks to where he comes from
##   OB6  a post and a board on end are told as one piece from foot to head (PoiWorked); planted: without the voxels none is
## Run: godot --headless --path game --script res://tests/bodies/test_outbuildings.gd

const One := preload("res://world/pois/bodies/ct/tools/one_outbuilding.gd")
const Out := preload("res://world/pois/bodies/ct/ct_outbuildings.gd")
const Yard := preload("res://world/pois/bodies/ct/ct_yard.gd")
const LARGEST_M2 := 0.95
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
	for w: String in ["lambing", "herbs", "oil", "saddles", "spades", "apples", "sacks", "saws"]:
		var c2: PoiCanvas = One.make("shed", 2, {"work": w, "only_canvas": true})["canvas"]
		trades[str(things(c2)) + c2.voxel_digest()] = w
	_gate("OB3", trades.size() == 8, "a lean-to of another trade holds other things", str(trades.values()))
	var twice: Array = [1, 1].map(func(s: int) -> String: return (One.make("coop", s, {"only_canvas": true})["canvas"] as PoiCanvas).voxel_digest())
	_gate("OB3", twice[0] == twice[1], "... and one seed twice is the same one")
	_gate("OB4", _spends(), "none spends a draw of the canvas' own chance")
	_faces()
	_uprights()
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
	var best := 0
	var at := ""
	var d := c.vol.get_data()
	for gem: Dictionary in c.get_meta(PoiGem.META, []):              # what is carved only stands in for itself in voxels
		if String(gem["form"]) == "fine":
			for q: int in gem["cells"]:
				d[q] = 0
	var up := c.sx * c.sz
	var round_ids := {}
	for role: String in ["ground", "soil", "straw"] if c.g("roof") != &"straw" else ["ground", "soil"]:
		for id: int in c.ids(role):
			round_ids[id] = true
	var rings: bool = c.has_meta(PoiRound.META)
	for side: Array in [["front", 0, 1], ["back", 0, -1], ["right", 1, 1], ["left", 1, -1], ["above", 2, 1]]:
		if String(side[0]) == unseen:
			continue
		var w := c.sx if int(side[1]) != 1 else c.sz
		var h := c.sy if int(side[1]) != 2 else c.sz
		var deep: int = [c.sz, c.sx, c.sy][side[1]]
		var cell := PackedInt32Array()
		cell.resize(w * h)
		for v in h:
			for u in w:
				if int(side[1]) != 2 and v < c.gy:
					continue
				for q in deep:
					var p := deep - 1 - q if int(side[2]) > 0 else q
					var i := 0
					match int(side[1]):
						0: i = u + p * c.sx + v * up
						1: i = p + u * c.sx + v * up
						2: i = u + v * c.sx + p * up
					if d[i] != 0:
						if int(side[1]) == 2 and p < c.gy or round_ids.has(d[i]) or rings and int(side[1]) != 2 and d[i] in c.ids("wall"):
							break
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
	return [float(best) * PoiCanvas.S * PoiCanvas.S, at]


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
