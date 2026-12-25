extends SceneTree
## The named houses of the walked town grown for who lives there (towns/homes.json, HomeDwellers, CottageInterior).
##   H1 homes.json agrees with the residents file: the wealth is one of the dwellers', every trade and nature has
##      somebody behind it.
##   H2 each home shows its trades and natures, and no piece was left unreached or hangs over another's floor.
##   H3 every look is reached from outside the front door by the player's capsule: a walk of this test's own over the
##      grown voxels (26 high, radius 4.5, steps of 4), up the stairs too.
##   H4 the outside is the house grown without dwellers: same size, door, columns' tops, and every voxel that is not
##      within a room.
##   H5 the craft keys tell a home from a plain house of the same seed; a plain house's key is what it was.
##   T1..T6 the same for the houses of the town's trades, and a keeper's place in each, out of the way in from the door.
## Each check has a planted fault it must catch.
## godot --headless --path game --script res://world/grammar/tests/test_homes_inside.gd

const Craft := preload("res://world/grammar/voxel_craft.gd")
const CraftJob := preload("res://world/grammar/voxel_craft_job.gd")
const HomeDwellers := preload("res://world/grammar/home_dwellers.gd")
const SEEDS := {"cottage_n": 22, "cottage_s": 23, "cottage_nw": 21, "cottage_ne": 23}
const SHOWS := {"merchant": "counting_table", "smith": "anvil", "healer": "herbs", "guard": "weapon_rack", "champion": "harness_stand",
	"farmer": "tools", "baker": "flour", "devout": "shrine", "collector": "bones", "bookish": "books", "children": "toys"}
const NO_PIECE: Array[String] = ["orderly", "hoarder"]          # these are the clutter knob
## The trades' houses: type and seed of the site, and what each must show.
const OWN := {"cottage_e": 26, "cottage_back_se": 23, "cottage_back_sw": 22}
const TRADES := {
	"cottage_flagon": ["cottage", 22, ["counter", "goods", "barrel", "keeper"]],
	"cottage_sw": ["cottage", 21, ["counter", "oven", "trough", "flour", "bread", "keeper"]],
	"cottage_back_nw": ["cottage", 24, ["altar", "shrine", "bench", "keeper"]],
	"cottage_back_ne": ["cottage", 25, ["map_table", "weapon_rack", "cell", "bed_bunk", "keeper"]],
	"farmstead_barn": ["farmstead", 26, ["stalls", "hay", "saddle", "tools", "hearth", "keeper"]],
	"smithy": ["smithy", 12, ["anvil", "forge", "quench", "counter", "keeper"]],
}
const KEEPER_OFF := 14.4              # 0.9 m in voxels
const CAP_H := 26
const STEP := 4

var fails := 0


func _ok(good: bool, what: String) -> void:
	print(("ok   " if good else "FAIL ") + what)
	fails += 0 if good else 1


func _initialize() -> void:
	_run.call_deferred()


## What is wrong with a home against the people who live there ("" when nothing).
static func home_fault(id: String, home: Dictionary, residents: Array, doc: Dictionary) -> String:
	var kinds := {}
	var wealth := {}
	var pious := -100
	for r: Dictionary in residents:
		if String(r.get("home", "")) != id:
			continue
		kinds[String(r["role"])] = true
		kinds[String(r.get("variant", ""))] = true
		wealth[String((r.get("look", {}) as Dictionary).get("wealth", ""))] = true
		pious = maxi(pious, int(r.get("pious", -100)))
	if kinds.is_empty():
		return "nobody lives there"
	if not wealth.has(String(home["wealth"])):
		return "wealth %s is nobody's" % home["wealth"]
	for t: Variant in [home["role"]] + (home["also"] as Array):
		var stands: Array = (doc["trades"] as Dictionary).get(String(t), [])
		if not stands.any(func(k: Variant) -> bool: return kinds.has(String(k))):
			return "no %s lives there" % t
	for n: Variant in home["nature"]:
		var rule: Dictionary = (doc["natures"] as Dictionary).get(String(n), {})
		var by_kind: bool = (rule.get("any", []) as Array).any(func(k: Variant) -> bool: return kinds.has(String(k)))
		if not by_kind and not (rule.has("pious") and pious >= int(rule["pious"])):
			return "nobody there is %s" % n
	return ""


## The kinds a home must show that are not among `kinds`.
static func missing(home: Dictionary, kinds: Array) -> Array[String]:
	var out: Array[String] = []
	for t: Variant in [home["role"]] + (home["also"] as Array) + (home["nature"] as Array):
		if String(t) not in NO_PIECE and not kinds.has(String(SHOWS.get(String(t), "?"))):
			out.append(String(t))
	return out


## Every (x, stand height, z) a capsule reaches from `from`: {Vector2i: {y: true}}.
static func walk(vol: VoxelVolume, solid: PackedByteArray, from: Vector3i) -> Dictionary:
	var sz := vol.get_size()
	var data := vol.get_data()
	var disc: Array[Vector2i] = []
	for dz in range(-4, 5):
		for dx in range(-4, 5):
			if dx * dx + dz * dz <= 20:
				disc.append(Vector2i(dx, dz))
	var layer := sz.x * sz.z
	# Per column, the heights a foot can rest at (solid below, open above).
	var rests: Array[PackedInt32Array] = []
	rests.resize(layer)
	for i in layer:
		var r := PackedInt32Array()
		for y in range(1, sz.y - 1):
			if solid[data[i + y * layer]] == 0 and solid[data[i + (y - 1) * layer]] == 1:
				r.append(y)
		rests[i] = r
	var seen := {}
	var q: Array[Vector3i] = [from]
	seen[Vector2i(from.x, from.z)] = {from.y: true}
	var head := 0
	while head < q.size():
		var c := q[head]
		head += 1
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var at := Vector2i(c.x + d.x, c.z + d.y)
			if at.x < 4 or at.y < 4 or at.x >= sz.x - 4 or at.y >= sz.z - 4:
				continue
			var stand := -1                     # the highest rest under the disc within a step of here
			for o: Vector2i in disc:
				for y: int in rests[at.x + o.x + (at.y + o.y) * sz.x]:
					if y <= c.y + STEP and y >= c.y - 2 * STEP and y > stand:
						stand = y
			if stand < 0 or (seen.has(at) and (seen[at] as Dictionary).has(stand)):
				continue
			var clear := true
			for o: Vector2i in disc:
				var i := at.x + o.x + (at.y + o.y) * sz.x
				for y in range(stand, mini(stand + CAP_H, sz.y)):
					if solid[data[i + y * layer]] == 1:
						clear = false
						break
				if not clear:
					break
			if not clear:
				continue
			if not seen.has(at):
				seen[at] = {}
			(seen[at] as Dictionary)[stand] = true
			q.append(Vector3i(at.x, stand, at.y))
	return seen


## The looks not reached: a look is reached when the walk stands on it, within a step of its floor.
static func unreached(looks: Array, seen: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for l: Array in looks:
		var ys: Dictionary = seen.get(Vector2i(int(l[2]), int(l[4])), {})
		if not ys.keys().any(func(y: Variant) -> bool: return absi(int(y) - int(l[3])) <= STEP):
			out.append(String(l[0]))
	return out


## Where two growings of one house differ outside its rooms ("" when nowhere).
static func outside_fault(a: VoxelVolume, b: VoxelVolume, rooms: Array) -> String:
	var sz := a.get_size()
	if sz != b.get_size():
		return "size"
	var da := a.get_data()
	var db := b.get_data()
	for z in sz.z:
		for x in sz.x:
			if a.get_column_top(x, z) != b.get_column_top(x, z):
				return "top at %d,%d" % [x, z]
			var inside := rooms.any(func(r: Rect2i) -> bool: return r.has_point(Vector2i(x, z)))
			if inside:
				continue
			for y in sz.y:
				var i := x + sz.x * (z + sz.z * y)
				if da[i] != db[i]:
					return "voxel %d,%d,%d" % [x, y, z]
	return ""


## What is wrong with the keeper's place among `looks` ("" when nothing): one of them, on the ground floor, facing along
## an axis, out of the way in from the door.
static func keeper_fault(looks: Array, door: Array, n: Vector2i) -> String:
	var ks: Array = looks.filter(func(l: Array) -> bool: return String(l[0]) == "keeper")
	if ks.size() != 1:
		return "%d keepers" % ks.size()
	var k: Array = ks[0]
	if String(k[1]) != "g" or k.size() != 7 or absi(int(k[5])) + absi(int(k[6])) != 1:
		return "no floor or no way to face"
	var r := Vector2i(int(k[2]) - int(door[0]), int(k[4]) - int(door[2]))
	var deep := -(r.x * n.x + r.y * n.y)
	var side := absi(r.x * n.y - r.y * n.x)
	var gap := Vector2(maxf(side - (int(door[3]) / 2 + 2), 0.0), maxf(deep - 32, 0.0)).length()
	return "" if gap >= KEEPER_OFF else "%.1f voxels from the way in" % gap


## The houses the player may own: bare but for the bed, the chest, the hearth and the pegs, all walked to, and with floor
## enough to furnish (the free capsule centres of the ground floor against the same house furnished by its seed).
func _own(homes: Dictionary) -> void:
	for id: String in OWN:
		var home: Dictionary = homes.get(id, {})
		_ok(bool(home.get("own", false)), "O1 %s is for the player to own" % id)
		var g := Craft.new().grow_structure("cottage", int(OWN[id]), {"home": home})
		var vol: VoxelVolume = g["vol"]
		var looks: Array = g["meta"]["looks"]
		var kinds: Array = looks.map(func(l: Array) -> String: return String(l[0]))
		_ok(["hearth", "chest", "pegs"].all(func(k: String) -> bool: return kinds.has(k)) and kinds.any(func(k: String) -> bool: return k.begins_with("bed"))
			and kinds.size() == 4, "O2 %s: only the bed, the chest, the hearth and the pegs: %s" % [id, str(looks)])
		var solid := PackedByteArray()
		solid.resize(256)
		var ents: Array = VoxelPalette.new(&"cottage").get("_entries")
		for i in range(1, mini(256, ents.size())):
			solid[i] = 1 if float(ents[i][1]) <= 0.0 else 0
		var fd: Array = g["meta"]["front_door"]
		var from := Vector3i(int(fd[0]), int(fd[1]), int(fd[2]) + 3)
		var seen := walk(vol, solid, from)
		_ok(unreached(looks, seen).is_empty(), "O3 %s: all walked to from the front door %s" % [id, unreached(looks, seen)])
		var plain := walk(Craft.new().grow_structure("cottage", int(OWN[id]))["vol"], solid, from)
		_ok(seen.size() > plain.size(), "O4 %s: more floor free than in the furnished house (%d, %d)" % [id, seen.size(), plain.size()])


## The trades' houses, each grown as the valley grows it.
func _trades(homes: Dictionary) -> void:
	for id: String in TRADES:
		var home: Dictionary = homes.get(id, {})
		_ok(home.has("trade"), "T1 %s has a row with its trade" % id)
		var type: String = TRADES[id][0]
		var sd: int = TRADES[id][1]
		var g0 := Craft.new().grow_structure(type, sd)
		var g := Craft.new().grow_structure(type, sd, {"home": home})
		var vol: VoxelVolume = g["vol"]
		var meta: Dictionary = g["meta"]
		var looks: Array = meta["looks"]
		var kinds: Array = looks.map(func(l: Array) -> String: return String(l[0]))
		var want: Array = TRADES[id][2]
		_ok(want.all(func(k: String) -> bool: return kinds.has(k)), "T2 %s, %s: %s" % [id, home.get("trade"), ", ".join(PackedStringArray(kinds))])
		var fd: Array = meta["front_door"]
		var kf := keeper_fault(looks, fd, Vector2i(0, 1))
		_ok(kf == "", "T3 %s: its keeper stands at work, out of the way in %s" % [id, kf])
		var solid := PackedByteArray()
		solid.resize(256)
		var pal: VoxelPalette = vol.get_meta(&"m4_palette") if vol.has_meta(&"m4_palette") else VoxelPalette.new(&"cottage")
		var ents: Array = pal.get("_entries")
		for i in range(1, mini(256, ents.size())):
			solid[i] = 1 if float(ents[i][1]) <= 0.0 else 0
		var from := Vector3i(int(fd[0]), int(fd[1]), int(fd[2]) + 3)
		var seen := walk(vol, solid, from)
		_ok(unreached(looks, seen).is_empty(), "T4 %s: all %d looks walked to from the front door %s" % [id, looks.size(), unreached(looks, seen)])
		var rooms: Array = []
		if type != "smithy":
			var plan := CottageGrammar.plan_for({"type": type, "plan_seed": sd}, {"culture": "hearthfolk", "biome": "temperate_meadow"})
			HomeDwellers.settle(plan, home)
			var pf := CottageGrammar.prefab(plan)
			rooms = CottageGrammar.room_rects(plan, pf.c).values()
			var notes: Array = Array(pf.c.anchors[&"interior_log"]).filter(func(n: String) -> bool: return n.begins_with("unreached") or n.begins_with("overhang"))
			_ok(notes.is_empty(), "T2 %s: nothing unreached, nothing over another's floor %s" % [id, notes])
		var of := outside_fault(g0["vol"], vol, rooms)
		var same := true
		for k: String in g0["meta"]:
			same = same and str(g0["meta"][k]) == str(meta[k])
		_ok(of == "" and same, "T5 %s: outside, door and footprint as without its trade %s" % [id, of])
		# As the cache does it (VoxelCraftJob): written down as grown, before the finishing takes the window boxes' flowers out.
		var copy := VoxelVolume.new()
		copy.create(vol.get_size())
		CraftJob._bind_palette(copy, meta, {})
		copy.set_data(vol.get_data())
		var words := JSON.stringify(meta, "", true, true)
		var a := Craft.new().finish_structure(g)
		var b := Craft.new().finish_structure({"vol": copy, "meta": JSON.parse_string(words)})
		_ok(CraftJob.prefab_digest(a) == CraftJob.prefab_digest(b), "T6 %s: the same house read back from the cache's words" % id)
		if id == "cottage_flagon":
			var at_door: Array = looks.duplicate(true)
			for l: Array in at_door:
				if String(l[0]) == "keeper":
					l[2] = fd[0]
					l[4] = int(fd[2]) - 20
			_ok(keeper_fault(at_door, fd, Vector2i(0, 1)) != "", "T3 planted: a keeper in the doorway is caught")
			_ok(keeper_fault([], fd, Vector2i(0, 1)) != "", "T3 planted: a shop without a keeper is caught")
		elif id == "smithy":
			var shut := VoxelVolume.new()
			shut.create(vol.get_size())
			shut.set_data(vol.get_data())
			shut.fill_box(Vector3i(int(fd[0]) - 30, int(fd[1]), int(fd[2]) - 1), Vector3i(int(fd[0]) + 60, int(fd[1]) + 30, int(fd[2])), solid.find(1))
			_ok(unreached(looks, walk(shut, solid, from)).size() == looks.size(), "T4 planted: a walled-up front leaves nothing reached")


func _plan(seed_v: int, home: Dictionary) -> BuildingPlan:
	var p := CottageGrammar.plan_for({"type": "cottage", "plan_seed": seed_v}, {"culture": "hearthfolk", "biome": "temperate_meadow"})
	HomeDwellers.settle(p, home)
	return p


func _run() -> void:
	var doc := HomeDwellers.doc()
	var homes := HomeDwellers.all()
	var res: Array = (DataRoot.load_json("ai/belorgard_residents.json") as Dictionary)["residents"]
	_ok(homes.size() >= 4 and SEEDS.keys().all(func(k: String) -> bool: return homes.has(k)), "H1 the four homes are in the data")
	for id: String in homes:
		if (homes[id] as Dictionary).has("trade") or (homes[id] as Dictionary).has("own"):
			continue                             # a trade's house: its people are the town life's; the player's own: nobody's yet
		var f := home_fault(id, homes[id], res, doc)
		_ok(f == "", "H1 %s agrees with who lives there %s" % [id, f])
	for plant: Array in [["wealth", "poor"], ["role", "smith"], ["nature", ["children"]]]:
		var bad: Dictionary = (homes["cottage_ne"] as Dictionary).duplicate(true)
		bad[plant[0]] = plant[1]
		_ok(home_fault("cottage_ne", bad, res, doc) != "", "H1 planted: a watch house with %s %s is caught" % plant)

	var plain := {}                             # seed -> prefab without dwellers
	for id: String in SEEDS:
		var home: Dictionary = homes[id]
		var sd: int = SEEDS[id]
		if not plain.has(sd):
			plain[sd] = CottageGrammar.prefab(_plan(sd, {}))
		var pf0: Dictionary = plain[sd]
		var plan := _plan(sd, home)
		var pf := CottageGrammar.prefab(plan)
		var c: CottageBuilder = pf.c
		var looks: Array = c.anchors[&"looks"]
		var kinds: Array = looks.map(func(l: Array) -> String: return String(l[0]))
		_ok(missing(home, kinds).is_empty(), "H2 %s shows its dwellers: %s (missing %s)" % [id, ", ".join(PackedStringArray(kinds)), missing(home, kinds)])
		_ok(kinds.has("table") and kinds.any(func(k: String) -> bool: return k.begins_with("bed")), "H2 %s: a table and a bed as before" % id)
		var notes: Array = Array(c.anchors[&"interior_log"]).filter(func(n: String) -> bool: return n.begins_with("unreached") or n.begins_with("overhang"))
		_ok(notes.is_empty(), "H2 %s: nothing unreached, nothing over another's floor %s" % [id, notes])
		var solid := PackedByteArray()
		solid.resize(256)
		var ents: Array = (pf.pal as VoxelPalette).get("_entries")
		for i in range(1, mini(256, ents.size())):
			solid[i] = 1 if float(ents[i][1]) <= 0.0 else 0
		var fd: Vector3i = c.anchors[&"doors"][0]["at"]
		var from := Vector3i(fd.x, int(pf.y0), fd.z + 14)
		var seen := walk(pf.vol, solid, from)
		_ok(unreached(looks, seen).is_empty(), "H3 %s: all %d looks walked to from the front door %s" % [id, looks.size(), unreached(looks, seen)])
		var rooms: Array = CottageGrammar.room_rects(plan, c).values()
		var of := outside_fault(pf0.vol, pf.vol, rooms)
		_ok(of == "" and pf0.lo == pf.lo and pf0.hi == pf.hi and pf0.c.anchors[&"doors"][0]["at"] == fd, "H4 %s: outside as without dwellers %s" % [id, of])
		_ok((pf0.vol as VoxelVolume).get_data() != (pf.vol as VoxelVolume).get_data(), "H4 %s: inside not" % id)
		if id == "cottage_nw":
			_ok(CottageGrammar.prefab(_plan(sd, home)).hash == pf.hash, "H2 the same home grows the same twice")
			_ok(looks.any(func(l: Array) -> bool: return String(l[1]) == "u"), "H3 the walk went up the stairs too")
			var shut := VoxelVolume.new()
			shut.create((pf.vol as VoxelVolume).get_size())
			shut.set_data((pf.vol as VoxelVolume).get_data())
			var brick: int = (pf.pal as VoxelPalette).groups[&"brick"][0]
			shut.fill_box(Vector3i(fd.x - 10, fd.y, fd.z), Vector3i(fd.x + 10, fd.y + 30, fd.z), brick)
			_ok(unreached(looks, walk(shut, solid, from)).size() == looks.size(), "H3 planted: a bricked-up door leaves nothing reached")
			_ok(outside_fault(pf.vol, shut, rooms) != "", "H4 planted: a bricked-up door is a changed outside")
			_ok(not missing(homes["cottage_ne"], kinds).is_empty(), "H2 planted: the healer's house does not pass for the watch's")
			var g := Craft.new().grow_structure("cottage", sd, {"home": home})
			var done := Craft.new().finish_structure(g)
			_ok((g["vol"] as VoxelVolume).get_data() == (pf.vol as VoxelVolume).get_data() and (done["looks"] as Array).size() == looks.size() and done.has("front_door"),
				"H5 the craft grows the same house, its looks and door with it")
			_ok(not Craft.new().grow_structure("cottage", sd)["meta"].has("looks"), "H5 a plain house carries none")
	_trades(homes)
	_own(homes)
	var st := {"kind": "structure", "type": "cottage", "seed": 23}
	var key0 := CraftJob.key_of(st)
	st["home"] = homes["cottage_ne"]
	var key1 := CraftJob.key_of(st)
	st["home"] = homes["cottage_s"]
	_ok(key0 == "structure|cottage|23" and key1 != key0 and CraftJob.key_of(st) != key1, "H5 keys: plain as ever, two homes of one seed apart")
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
