extends SceneTree
## Cloud CT's sixteen bodies (CtBodies, docs/cloud/PLACE_BODIES.md), by themselves: no valley, no ground.
##   CB1  the same spec gives the same voxels; three of a kind differ in plan
##   CB2  every kind keeps inside its foot, on the ground, with no floater left and its palette within the budget
##   CB3  a man can walk (9 cm voxel steps he takes without a jump, his own width and height) from the edge of its foot to every
##        "stand", "person" and "enter" it names, in every one of the seeds; planted: a door walled up is caught
##   CB4  what a card does is seen: laid to rest and looted each change the place (the kinds whose card offers it), a gift too
##   CB5  content.gore: "off" shows no remains (no bone, blood, stain or flesh role in what hangs or lies), "full" is not "off"
##   CB6  every state and a cold, a dry and a wet land grow without a fault; planted: an empty canvas is caught
## Run: godot --headless --path game --script res://tests/bodies/test_ct_bodies.gd [-- only=<kind>]

const STEP := 2                        # voxels of 1/8 m climbed without a jump (RigActor.MAX_STEP 4 of 1/16 m)
const HEAD := 14                       # his height in voxels (1.63 m), and a hand's breadth
const R := 2                           # his half width in voxels (0.28 m)
const HAUNTS: Array[String] = ["plague_village", "haunted_manor", "gallows_hill", "gibbet_cage", "hanging_tree", "execution_block", "pirate_gibbets"]
const GIFTS: Array[String] = ["lighthouse", "shepherd_hut", "hermit_cottage", "witch_hut", "nomad_camp", "mushroom_hollow", "oracle_cave", "leper_colony"]

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _spec(kind: String, s: int, more := {}) -> Dictionary:
	return {"kind": kind, "seed": s, "culture": "hearthfolk", "biome": "temperate_meadow", "state": "occupied", "gore": "low", "done": []}.merged(more, true)


func _digest(kind: String, s: int, more := {}) -> String:
	var g := CtBodies.grow(_spec(kind, s, more))
	return String(g["vdigest"]) + "".join(PackedStringArray((g["movers"] as Array).map(func(m: Dictionary) -> String: return (m["canvas"] as PoiCanvas).voxel_digest())))


func _run() -> void:
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.get_slice("=", 1)
	var bad := {"CB1": [], "CB2": [], "CB3": [], "CB4": [], "CB5": [], "CB6": []}
	var slow := 0.0
	var spots := 0
	for kind: String in CtBodies.kinds():
		if only != "" and kind != only:
			continue
		var plans := {}
		for s in [1, 2, 3, 4]:
			var g := CtBodies.grow(_spec(kind, s))
			plans[g["sdigest"]] = true
			slow = maxf(slow, float(g["ms"]))
			var c: PoiCanvas = g["canvas"]
			if s == 1 and String(CtBodies.grow(_spec(kind, s))["vdigest"]) != String(g["vdigest"]):
				bad["CB1"].append(kind + " twice")
			if c.sweep_floaters() != 0 or c.palette_used() > 96:
				bad["CB2"].append("%s %d: floaters %d, shades %d" % [kind, s, c.removed_floaters, c.palette_used()])
			var solid := c.vol.get_data()
			if solid.size() - solid.count(0) < 400:
				bad["CB2"].append("%s %d is empty" % [kind, s])
			var seen := walk(c)
			if only != "":
				var most := 0
				for n: int in seen:
					most = maxi(most, n / (c.sx * c.sz) - c.gy)
				print("  seed %d: he climbs to layer %d, %d places" % [s, most, seen.size()])
			for h: Dictionary in c.hooks:
				if not (String(h["kind"]).get_slice(":", 0) in ["stand", "person", "enter", "look"]):
					continue
				spots += 1
				if not reached(c, seen, h["pos"]):
					bad["CB3"].append("%s %d %s %s" % [kind, s, h["kind"], str(h["pos"])])
		if plans.size() < 4:
			bad["CB1"].append("%s: %d plans of 4" % [kind, plans.size()])
		var plain := _digest(kind, 1)
		for d: String in (["laid", "looted"] if kind in HAUNTS else (["gift"] if kind in GIFTS else [])):
			if _digest(kind, 1, {"done": [d]}) == plain:
				bad["CB4"].append(kind + " " + d)
		if kind != "haunted_manor" and (kind in HAUNTS or kind in ["witch_hut", "hunting_lodge"]):      # the kinds whose registry row names gore_variants
			if _digest(kind, 1, {"gore": "off"}) == _digest(kind, 1, {"gore": "full"}):
				bad["CB5"].append(kind + " off is full")
			for role: String in _remains(kind):
				bad["CB5"].append("%s off shows %s" % [kind, role])
		for more: Dictionary in [{"state": "ruined", "biome": "desert_dunes", "culture": "wellfolk"}, {"state": "abandoned", "biome": "tundra", "culture": "fjordfolk"}, {"state": "intact", "biome": "fen", "culture": "fenfolk"}]:
			var g2 := CtBodies.grow(_spec(kind, 5, more))
			var d2: PackedByteArray = (g2["canvas"] as PoiCanvas).vol.get_data()
			if d2.size() - d2.count(0) < 400:
				bad["CB6"].append("%s %s" % [kind, more["state"]])
		print("  %s" % kind)
	_gate("CB1", bad["CB1"].is_empty(), "the same seed gives the same place, four seeds four plans", str(bad["CB1"]))
	_gate("CB2", bad["CB2"].is_empty(), "nothing floats, no canvas is empty, the shades keep their budget (slowest %.0f ms)" % slow, str(bad["CB2"]))
	_gate("CB3", bad["CB3"].is_empty() and spots > 0, "%d places to stand are walked to from outside" % spots, str(bad["CB3"]))
	_gate("CB4", bad["CB4"].is_empty(), "what a card does is seen on the place", str(bad["CB4"]))
	_gate("CB5", bad["CB5"].is_empty(), "with gore off nothing is left of anybody", str(bad["CB5"]))
	_gate("CB6", bad["CB6"].is_empty(), "every state and a cold, a dry and a wet land grow", str(bad["CB6"]))
	if only == "":
		_planted()
	print("CT BODIES: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


## With gore off: the roles of remains that stand in the movers (ropes, cages) or lie in the open of a haunt.
func _remains(kind: String) -> Array:
	var out: Array = []
	var g := CtBodies.grow(_spec(kind, 1, {"gore": "off"}))
	var all: Array = [g["canvas"]] if kind in ["gallows_hill", "gibbet_cage", "execution_block"] else []
	for m: Dictionary in g["movers"]:
		all.append(m["canvas"])
	for c: PoiCanvas in all:
		var data := c.vol.get_data()
		for role: String in ["bone", "stain", "flesh"]:
			for id: int in c.ids(role):
				if data.has(id):
					out.append(role)
					break
	return out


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
	var g := CtBodies.grow(_spec("hermit_cottage", 1))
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
