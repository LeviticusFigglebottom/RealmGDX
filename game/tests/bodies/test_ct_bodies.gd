extends SceneTree
## Cloud CT's sixteen bodies, what test_place_bodies.gd (the contract's own test) does not ask: the insides, the gore, the states.
##   CB3  a man can walk (steps he takes without a jump, his own width and height, stairs and doors) from the edge of its foot
##        to every "act", "stand", "person", "enter" and "look" it names, four seeds; planted: a door walled up is caught
##   CB5  content.gore: "off" shows no remains in what hangs or lies in the open, "full" is not "off"
##   CB6  every state and a cold, a dry and a wet land grow
## Run: godot --headless --path game --script res://tests/bodies/test_ct_bodies.gd [-- only=<kind>]

const STEP := 1                        # a riser of one voxel (0.125 m) he climbs; one of two holds him in the living physics (Y)
const HEAD := 14                       # his height in voxels (1.63 m), and a hand's breadth
const R := 2                           # his half width in voxels (0.28 m)
## The kinds whose row in data/biomes/_pois.json names gore_variants.
const GORE: Array[String] = ["witch_hut", "hunting_lodge", "plague_village", "gallows_hill", "gibbet_cage", "hanging_tree", "execution_block", "pirate_gibbets"]

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


static func grow(kind: String, s: int, more := {}) -> Dictionary:
	return PoiBody.make(PoiBody.spec_of(kind, s, String(more.get("biome", "temperate_meadow")), String(more.get("culture", "hearthfolk")), {"state": "occupied", "keep_canvas": true}.merged(more, true)), false)


static func _digest(kind: String, more: Dictionary) -> String:
	var spec := PoiBody.spec_of(kind, 1, "temperate_meadow", "hearthfolk", {"state": "occupied", "keep_canvas": true}.merged(more, true))
	var out := String(PoiBody.make(spec, false)["vdigest"])
	var scr: GDScript = load(String(PoiBody.row(kind)["script"]))
	for p: Dictionary in _parts(scr, spec):
		out += (p["c"] as PoiCanvas).voxel_digest()
	return out


static func _parts(scr: GDScript, spec: Dictionary) -> Array:
	var out: Array = []
	if scr.has_method(&"parts"):
		for p: Dictionary in scr.call(&"parts", spec):
			var h: Vector3 = p["half"]
			var c := PoiCanvas.new(PoiStyle.make(String(spec["culture"]), String(spec["biome"])), Vector2(h.x, h.z), h.y, h.y, 1, "occupied", String(spec["gore"]))
			scr.call(&"draw_part", String(p["id"]), c, spec)
			out.append({"id": p["id"], "c": c})
	return out


func _run() -> void:
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.get_slice("=", 1)
	PoiBody.warm()
	var shut: Array = []
	var gore: Array = []
	var bare: Array = []
	var spots := 0
	for kind: String in PoiBody.rows():
		if String(PoiBody.row(kind)["lane"]) != "ct" or (only != "" and kind != only):
			continue
		for s in [1, 2, 3, 4]:
			var g := grow(kind, s)
			var c: PoiCanvas = g["canvas"]
			var seen := walk(c)
			for h: Dictionary in g["hooks"]:
				if String(h["kind"]).get_slice(":", 0) in ["act", "stand", "person", "enter", "look"]:
					spots += 1
					if not reached(c, seen, h["pos"]):
						shut.append("%s %d %s %s" % [kind, s, h["kind"], str(h["pos"])])
			if only != "":
				var most := 0
				for n: int in seen:
					most = maxi(most, n / (c.sx * c.sz) - c.gy)
				print("  seed %d: he climbs to layer %d, %d places, %.0f ms" % [s, most, seen.size(), g["ms"]])
		if kind in GORE:
			if _digest(kind, {"gore": "off"}) == _digest(kind, {"gore": "full"}):
				gore.append(kind + " off is full")
			for role: String in _remains(kind):
				gore.append("%s off shows %s" % [kind, role])
		for more: Dictionary in [{"state": "ruined", "biome": "desert_dunes", "culture": "wellfolk"}, {"state": "abandoned", "biome": "tundra", "culture": "fjordfolk"}, {"state": "intact", "biome": "fen", "culture": "fenfolk"}]:
			var d2: PackedByteArray = (grow(kind, 5, more)["canvas"] as PoiCanvas).vol.get_data()
			if d2.size() - d2.count(0) < 400:
				bare.append("%s %s" % [kind, more["state"]])
		print("  %s" % kind)
	_gate("CB3", shut.is_empty() and spots > 0, "%d places to stand are walked to from outside" % spots, str(shut))
	_gate("CB5", gore.is_empty(), "with gore off nothing is left of anybody", str(gore))
	_gate("CB6", bare.is_empty(), "every state and a cold, a dry and a wet land grow", str(bare))
	if only == "" or only == "execution_block":
		_square()
	if only == "" or only == "hermit_cottage":
		_planted()
	print("CT BODIES: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


## With gore off: the roles of remains that stand in the movers (ropes, cages) or lie in the open of a haunt.
func _remains(kind: String) -> Array:
	var out: Array = []
	var spec := PoiBody.spec_of(kind, 1, "temperate_meadow", "hearthfolk", {"state": "occupied", "gore": "off", "keep_canvas": true})
	var all: Array = [PoiBody.make(spec, false)["canvas"]] if kind in ["gallows_hill", "gibbet_cage", "execution_block"] else []
	for m: Dictionary in _parts(load(String(PoiBody.row(kind)["script"])), spec):
		all.append(m["c"])
	for c: PoiCanvas in all:
		var data := c.vol.get_data()
		for role: String in ["bone", "stain", "flesh"]:
			for id: int in c.ids(role):
				if data.has(id):
					out.append(role)
					break
	return out


## The square on land that falls 1.4 m to the front or to a side: from the foot of the steps to where he stands and listens there is
## ground under every column (before: a hollow of 0.85 to 1.2 m that he could not climb out of).
func _square() -> void:
	var holes: Array = []
	var most_bare := 0
	for s in range(1, 13):
		for way: Vector2 in [Vector2(0.0, 0.1), Vector2(0.1, 0.0), Vector2(-0.07, 0.07)]:
			var c: PoiCanvas = grow("execution_block", s, {"relief": PoiBody.relief("execution_block", Vector2.ZERO, 0.0, 0.0,
				func(x: float, z: float) -> float: return -0.7 - way.x * x - way.y * z)})["canvas"]
			var ox := 0
			var oz := 0
			for h: Dictionary in c.hooks:
				if String(h["kind"]) == "ghost:night":
					ox = roundi((h["pos"] as Vector3).x * PoiCanvas.INV) - 12
					oz = roundi((h["pos"] as Vector3).z * PoiCanvas.INV) + 22
			var n := bare_columns(c, c.cx + ox, c.cz + oz + 7)
			if n > 0:
				holes.append("seed %d fall %s: %d" % [s, way, n])
			if s == 1 and way.x == 0.0:                       # planted: the floor taken away again
				for k in range(c.cz + oz + 7, c.cz + 48):
					for i in range(c.cx + ox - 11, c.cx + ox + 12):
						if c.vol.get_voxel(i, c.gy + 1, k) == 0:
							for y in range(0, c.gy + 1):
								c.vol.set_voxel(i, y, k, 0)
				most_bare = bare_columns(c, c.cx + ox, c.cz + oz + 7)
	_gate("CB8", holes.is_empty(), "the execution square is one floor from its steps to where they listen, on falling land too", str(holes))
	_gate("CB8", most_bare > 100, "... and with the floor taken out the check is red", str(most_bare))


static func bare_columns(c: PoiCanvas, x: int, z: int) -> int:
	var n := 0
	for k in range(z, c.cz + 44):
		for i in range(x - 8, x + 9):
			n += int(c.vol.get_column_top(i, k) < c.gy)
	return n


# ------------------------------------------------------------------ a man's way through the voxels

## Every place he can stand, from the canvas' front edge: {column index -> [layers]}, by steps of one voxel.
static func walk(c: PoiCanvas) -> Dictionary:
	var data := c.vol.get_data()
	var lay := c.sx * c.sz
	var seen := {}
	var q := PackedInt32Array()
	var start := c.cx + (c.sz - 4) * c.sx + c.gy * lay
	q.append(start)
	seen[start] = true
	var head := 0
	while head < q.size():
		var at := q[head]
		head += 1
		var y := at / lay
		var k := (at % lay) / c.sx
		var i := at % c.sx
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var ni := i + d.x
			var nk := k + d.y
			if ni < 3 or nk < 3 or ni >= c.sx - 3 or nk >= c.sz - 3:
				continue
			var ny := _stand(data, c, lay, ni, nk, y)
			if ny < 0:
				continue
			var n := ni + nk * c.sx + ny * lay
			if not seen.has(n):
				seen[n] = true
				q.append(n)
	return seen


## The layer he stands on in column (i, k) coming from layer `y`, -1 where his body does not pass.
static func _stand(data: PackedByteArray, c: PoiCanvas, lay: int, i: int, k: int, y: int) -> int:
	var top := -1
	for dk: int in [-R, 0, R]:           # the highest thing under his feet he can still step on
		for di: int in [-R, 0, R]:
			var col := (i + di) + (k + dk) * c.sx
			var h := y + STEP
			while h >= c.gy and data[col + h * lay] == 0:
				h -= 1
				if h < y - 5:
					break
			if h == y + STEP:
				return -1
			top = maxi(top, h + 1)
	if top < y - 5:
		return -1
	top = maxi(top, c.gy)
	for dk2: int in [-R, 0, R]:
		for di2: int in [-R, 0, R]:
			var col2 := (i + di2) + (k + dk2) * c.sx
			for h2 in range(top, mini(top + HEAD, c.sy - 1)):
				if data[col2 + h2 * lay] != 0:
					return -1
	return top


static func reached(c: PoiCanvas, seen: Dictionary, p: Vector3) -> bool:
	var i := c.cx + int(floor(p.x * 8.0))
	var k := c.cz + int(floor(p.z * 8.0))
	var y := c.gy + int(roundf(p.y * 8.0))
	for dy in range(-4, 4):
		for dk in range(-3, 4):
			for di in range(-3, 4):
				if seen.has((i + di) + (k + dk) * c.sx + (y + dy) * c.sx * c.sz):
					return true
	return false


func _planted() -> void:
	var g := grow("hermit_cottage", 1)
	var c: PoiCanvas = g["canvas"]
	var inside: Vector3 = Vector3.ZERO
	var door := Vector3.ZERO
	for h: Dictionary in c.hooks:
		if h["kind"] == "person:night":
			inside = h["pos"]
		if h["kind"] == "enter":
			door = h["pos"]
	var before := reached(c, walk(c), inside)
	c.fill("stone", c.vi(door.x) - 8, c.gy, c.vk(door.z) - 2, c.vi(door.x) + 8, c.gy + 18, c.vk(door.z) + 2)
	_gate("CB3p", before and not reached(c, walk(c), inside), "planted: a door walled up is caught")
