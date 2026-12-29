extends SceneTree
## Gates for the houses a community is known by (CultureHalls, docs/cloud/dg/HOUSES.md): each in the form of its
## people, and in each what it is for.
##   USE     three metres of open floor, a door a man fits, and a way a metre wide to every use it names (HouseRoom)
##   WAY     from the lot's front edge a way two metres wide leads to its door, through whatever yard it has
##   MONEY   a bank: nobody comes to the strongroom but through its iron door; there is iron before every window on the ground floor
##   BOXES   a stable: four boxes or a line for eight, each with a manger or trough
##   SIGN    bank, store and stable say what they are to somebody in the street, without letters
##   FOOT    the rules' own footprint (settlement_rules.json bodies) holds what is grown
##   APART   no two forms of one house look alike from the front
##   GATE    a loaded cart goes through every people's gate, and no two gates look alike
##   THING   jetty, spoil heap, pans and frames: whole, nothing afloat, and a way in to the middle of them
## Every gate has its planted fault.
## godot --headless --path game --script res://world/structures/tests/test_culture_halls.gd

const KINDS := {
	"chief's hall": [&"chief_blackhouse", &"chief_mead_hall", &"water_court"],
	"meeting hall": [&"village_hall", &"polder_hall", &"council_longhouse"],
	"bank": [&"bank_house", &"argentaria", &"money_court"],
	"store": [&"general_store", &"clan_store", &"stilt_store", &"fjord_store", &"taberna", &"spice_store", &"trade_tent", &"canopy_store", &"burrow_store", &"hold_store"],
	"stable": [&"stable_yard", &"clan_stable", &"horse_lines"],
	"farm": [&"manor_farm", &"fjord_farm", &"villa_farm"],
	"seat of a realm": [&"basilica", &"ziggurat_court"],
	"shared thing": [&"common_oven", &"wash_house"],
}
const SHEDS: Array[StringName] = [&"common_oven", &"wash_house"]          # open sheds: no room of three metres
const Y0 := CultureForms.Y0

var _good := 0
var _bad := 0
var _solid := PackedByteArray()
var _group := {}                     # palette id -> group


func _initialize() -> void:
	_solid.resize(256)
	_solid.fill(1)
	_solid[0] = 0
	var pal := VoxelPalette.new(&"cottage")
	for g: StringName in pal.groups:
		for id: int in pal.groups[g]:
			_group[id] = g
	_run.call_deferred()


func _ok(what: String, good: bool, bad: bool, detail := "") -> void:
	if good and not bad:
		_good += 1
		print("  [PASS] %s; fault caught%s" % [what, (" -- " + detail) if detail != "" else ""])
	else:
		_bad += 1
		printerr("  [FAIL] %s (holds %s, with the fault %s) %s" % [what, good, bad, detail])


func _at(v: VoxelVolume, x: int, y: int, z: int) -> StringName:
	return _group.get(v.get_voxel(x, y, z), &"")


## What a house lacks to be used, "" for nothing.
func _unused(g: Dictionary, need := 48) -> String:
	var m := HouseRoom.measure(g["vol"], g["meta"], _solid)
	if m.is_empty():
		return "no way in"
	if int(m["clear"]) < need:
		return "open floor %.1f m" % (float(m["clear"]) / 16.0)
	if int(m["door"]) < 19 or (m["ways"] as Array).size() < 2:
		return "door %d, ways %s" % [m["door"], m["ways"]]
	for w: Array in m["ways"]:
		if int(w[1]) < 16:
			return "way to the %s: %d" % [w[0], w[1]]
	return ""


## Whether somebody two metres broad comes from the lot's front edge to the door.
func _way_in(g: Dictionary) -> bool:
	var v: VoxelVolume = g["vol"]
	var sz := v.get_size()
	var fd: Array = g["meta"]["front_door"]
	var y := Y0 + 1
	for z in range(int(fd[2]) + 1, sz.z):
		var hit := false
		var ground := y - 3                       # steps: what one stands on there
		for yy in range(int(fd[1]) + 2, Y0 - 1, -1):
			if v.get_voxel(int(fd[0]), yy, z) != 0:
				ground = yy
				break
		for x in range(int(fd[0]) - 11, int(fd[0]) + 12):
			for h in range(ground + 6, ground + 30):
				hit = hit or v.get_voxel(x, h, z) != 0
		if hit:
			return false
	return true


## Whether the strongroom is reached from the counter without passing the iron door's place: walls broken open show here.
func _leaks(g: Dictionary) -> bool:
	var v: VoxelVolume = g["vol"]
	var sz := v.get_size()
	var strong := Vector2i.ZERO
	var out := Vector2i.ZERO
	for u: Array in g["meta"]["uses"]:
		var p := Vector2i(int(u[1][0][0]), int(u[1][0][1]))
		if u[0] == "strongroom":
			strong = p
		elif u[0] == "counter":
			out = p
	var y := int(g["meta"]["front_door"][1]) + 8
	var seen := {strong: true}
	var q: Array[Vector2i] = [strong]
	while not q.is_empty():
		var c: Vector2i = q.pop_back()
		for n: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var k := c + n
			if seen.has(k) or k.x < 0 or k.y < 0 or k.x >= sz.x or k.y >= sz.z or v.get_voxel(k.x, y, k.y) != 0:
				continue
			if absi(k.x - strong.x) <= 9 and k.y > strong.y + 8 and k.y < strong.y + 40:
				continue                          # the door's own place
			seen[k] = true
			q.append(k)
	return seen.has(out) or seen.size() > 6000


## Windows on the ground floor that have no iron before them.
func _bare_panes(g: Dictionary) -> int:
	var v: VoxelVolume = g["vol"]
	var sz := v.get_size()
	var n := 0
	for z in sz.z:
		for x in sz.x:
			for y in range(Y0 + 8, Y0 + 40, 2):
				if _at(v, x, y, z) != &"pane":
					continue
				var iron := false
				for a in range(-3, 4):
					for b: Vector3i in [Vector3i(a, 0, 1), Vector3i(1, 0, a), Vector3i(-1, 0, a)]:
						var p := Vector3i(x, y, z) + b
						if p.x >= 0 and p.z >= 0 and p.x < sz.x and p.z < sz.z:
							iron = iron or _at(v, p.x, p.y, p.z) == &"iron"
				n += 0 if iron else 1
	return n


## Places to feed a beast: runs of hay in a manger, or water in a trough, at a beast's height.
func _mangers(g: Dictionary) -> int:
	var v: VoxelVolume = g["vol"]
	var sz := v.get_size()
	var seen := {}
	var n := 0
	for z in sz.z:
		for x in sz.x:
			var k := Vector2i(x, z)
			var y := Y0 + 9
			if seen.has(k) or not (_at(v, x, y, z) in [&"hay", &"tunic"]):
				continue
			var q: Array[Vector2i] = [k]
			seen[k] = true
			var size := 0
			while not q.is_empty():
				var c: Vector2i = q.pop_back()
				size += 1
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var p := c + d
					if not seen.has(p) and p.x >= 0 and p.y >= 0 and p.x < sz.x and p.y < sz.z and _at(v, p.x, y, p.y) in [&"hay", &"tunic"]:
						seen[p] = true
						q.append(p)
			n += 1 if size >= 12 else 0
	return n


## Cubes of the sign's figure (gilt or iron) that lie open to the air over a man's head, about the place the house gives for it.
func _sign_seen(g: Dictionary) -> int:
	var at: Array = g["meta"].get("sign", [])
	if at.is_empty():
		return 0
	var v: VoxelVolume = g["vol"]
	var n := 0
	for x in range(int(at[0]) - 15, int(at[0]) + 16):
		for z in range(int(at[2]) - 2, int(at[2]) + 12):
			for y in range(maxi(int(at[1]) - 9, int(g["meta"]["front_door"][1]) + 28), int(at[1]) + 2):
				if x > 0 and z > 0 and x < v.get_size().x - 1 and z < v.get_size().z - 1 and _at(v, x, y, z) in [&"ochre", &"iron"]:
					n += 1 if v.get_voxel(x + 1, y, z) == 0 or v.get_voxel(x - 1, y, z) == 0 or v.get_voxel(x, y, z + 1) == 0 else 0
	return n


## Iron before the front: what bars keyholes that have no glass.
func _front_iron(g: Dictionary) -> int:
	var v: VoxelVolume = g["vol"]
	var fd: Array = g["meta"]["front_door"]
	var n := 0
	for x in v.get_size().x:
		for y in range(int(fd[1]) + 14, int(fd[1]) + 38):
			n += 1 if _at(v, x, y, int(fd[2]) + 1) == &"iron" and absi(x - int(fd[0])) > 24 else 0
	return n


## A house from the front, a coarse drawing of it: its outline and what it is made of, 8 voxels a square.
func _front(g: Dictionary) -> Dictionary:
	var v: VoxelVolume = g["vol"]
	var sz := v.get_size()
	var out := {}
	for y in range(Y0 + 2, sz.y, 8):
		for x in range(0, sz.x, 8):
			for z in range(sz.z - 1, -1, -1):
				var c := v.get_voxel(x, y, z)
				if c != 0:
					out[Vector2i(x / 8 - sz.x / 16, y / 8)] = _group[c]
					break
	return out


func _alike(a: Dictionary, b: Dictionary) -> float:
	var same := 0
	for k: Vector2i in a:
		same += 1 if b.get(k, &"") == a[k] else 0
	return float(same) / float(maxi(a.size(), b.size()))


## Half the ground a house covers, metres.
func _half(g: Dictionary) -> Vector2:
	var v: VoxelVolume = g["vol"]
	var sz := v.get_size()
	var lo := Vector2i(sz.x, sz.z)
	var hi := Vector2i(-1, -1)
	for z in sz.z:
		for x in sz.x:
			for y in range(Y0, sz.y, 1):
				if v.get_voxel(x, y, z) != 0:
					lo = Vector2i(mini(lo.x, x), mini(lo.y, z))
					hi = Vector2i(maxi(hi.x, x), maxi(hi.y, z))
					break
	return Vector2(hi - lo + Vector2i.ONE) / 32.0


func _run() -> void:
	print("== test_culture_halls ==")
	var rules: Dictionary = SettlementPlanner.rules()["bodies"]
	for kind: String in KINDS:
		var fronts: Array[Dictionary] = []
		for t: StringName in KINDS[kind]:
			var faults: Array[String] = []
			var g := {}
			for sd: int in [101, 202, 303]:
				g = CultureForms.grow(t, sd, {"wealth": sd / 101})
				var u := _unused(g, 14 if t in SHEDS else 48)
				if u != "":
					faults.append("%d: %s" % [sd, u])
				if not _way_in(g):
					faults.append("%d: no way from the street" % sd)
			var v: VoxelVolume = g["vol"]
			fronts.append(_front(g))
			var fits := func(b: Variant) -> bool:
				var hf := _half(g)
				return b is Array and hf.x <= float(b[0]) + 0.001 and hf.y <= float(b[1]) + 0.001 and hf.x > float(b[0]) - 0.11 and hf.y > float(b[1]) - 0.11
			_ok("%s, %s: the rules know the ground it covers" % [kind, t], fits.call(rules.get(String(t))), fits.call([1.0, 1.0]), str(_half(g)))
			match kind:
				"bank":
					var leak := _leaks(g)
					var glass := t != &"money_court"             # there, keyholes without glass
					var bare := _bare_panes(g) if glass else (0 if _front_iron(g) > 100 else 1)
					var strong: Array = (g["meta"]["uses"] as Array).filter(func(u2: Array) -> bool: return u2[0] == "strongroom")[0][1][0]
					var keep := v.get_data()
					var fdy := int(g["meta"]["front_door"][1])
					v.fill_box(Vector3i(int(strong[0]) + 40, fdy, int(strong[1]) + 2), Vector3i(int(strong[0]) + 52, fdy + 20, int(strong[1]) + 34), 0)
					var leak_f := _leaks(g)
					v.set_data(keep)
					_ok("bank, %s: the strongroom has one way in, an iron door" % t, not leak, not leak_f)
					var sz := v.get_size()
					for z in sz.z:
						for x in sz.x:
							for y in range(Y0 + 8, Y0 + 40):
								if _at(v, x, y, z) == &"iron":
									v.set_voxel(x, y, z, 0)
					_ok("bank, %s: iron before every window below" % t, bare == 0, (_bare_panes(g) == 0) if glass else (_front_iron(g) > 100), "bare %d" % bare)
					v.set_data(keep)
				"stable":
					var n := _mangers(g)
					_ok("stable, %s: a place to feed for four and more" % t, n >= 4, _mangers(CultureForms.grow(&"general_store", 101, {})) >= 4, "%d" % n)
			if kind in ["bank", "store", "stable"]:
				_ok("%s, %s: a sign over a man's head, seen from the street" % [kind, t], _sign_seen(g) >= 8, _sign_seen(CultureForms.grow(&"blackhouse", 101, {})) >= 8, "%d cubes of its figure" % _sign_seen(g))
			# the fault for the ways: a bench right across the room, and the yard's gate walled up
			var fd: Array = g["meta"]["front_door"]
			var z1 := int(fd[2])
			v.fill_box(Vector3i(0, int(fd[1]), z1 - 34), Vector3i(v.get_size().x - 1, int(fd[1]) + 12, z1 - 30), 5)
			var u_f := _unused(g)
			v.fill_box(Vector3i(0, Y0, v.get_size().z - 3), Vector3i(v.get_size().x - 1, int(fd[1]) + 34, v.get_size().z - 2), 5)
			_ok("%s, %s: one comes in from the street, and to all that it is for" % [kind, t], faults.is_empty(), u_f == "" or _way_in(g), ", ".join(faults))
			await process_frame
		var most := 0.0
		for a in fronts.size():
			for b in a:
				most = maxf(most, _alike(fronts[a], fronts[b]))
		_ok("%s: no two alike from the street" % kind, most < 0.5, _alike(fronts[0], fronts[0]) < 0.5, "the two most alike share %.0f of 100 squares" % (most * 100.0))
	await _things(rules)
	print("CULTURE_HALLS_SUMMARY: passed=%d failed=%d" % [_good, _bad])
	quit(0 if _bad == 0 else 1)


## Whether a loaded cart goes through a gate from end to end.
func _cart_through(v: VoxelVolume) -> bool:
	var sz := v.get_size()
	for z in sz.z:
		for x in range(sz.x / 2 - CultureHalls.GATE_HALF, sz.x / 2 + CultureHalls.GATE_HALF + 1):
			for y in range(Y0, Y0 + CultureHalls.GATE_HIGH + 1):
				if v.get_voxel(x, y, z) != 0:
					return false
	return true


## How far in from the front one walks on a floor, a metre wide with room over his head, before something stops him (voxels).
func _walk_in(g: Dictionary) -> int:
	var v: VoxelVolume = g["vol"]
	var fd: Array = g["meta"]["front_door"]
	var y := int(fd[1])
	var z := int(fd[2])
	while z >= 0:
		for x in range(int(fd[0]) - 8, int(fd[0]) + 9):
			if v.get_voxel(x, y - 1, z) == 0 and v.get_voxel(x, y - 2, z) == 0:
				return int(fd[2]) - z
			for h in range(y + 1, y + 30):
				if v.get_voxel(x, h, z) != 0:
					return int(fd[2]) - z
		z -= 1
	return int(fd[2])


func _things(rules: Dictionary) -> void:
	var need := {&"jetty": 150, &"spoil_heap": 16, &"salt_pans": 100, &"hide_frames": 100}      # the heap: to the foot of its planks
	var fronts: Array[Dictionary] = []
	for t: StringName in CultureForms.THING_SIZES:
		if not need.has(t) and not String(t).begins_with("gate_"):
			continue                                      # QuarterThings: test_quarter_things
		var g := CultureForms.grow(t, 101, {"wealth": 2})
		var v: VoxelVolume = g["vol"]
		var same: bool = CultureForms.grow(t, 101, {"wealth": 2})["vol"].get_data() == v.get_data()
		var loose := CultureForms.loose_runs(v, Y0).size()
		var hf := _half(g)
		var b: Variant = rules.get(String(t))
		var fits: bool = b is Array and hf.x <= float(b[0]) + 0.001 and hf.y <= float(b[1]) + 0.001 and hf.x > float(b[0]) - 0.11 and hf.y > float(b[1]) - 0.11
		var whole: bool = same and loose == 0 and int(g["meta"]["pruned"]) < 260 and fits
		var way := _cart_through(v) if String(t).begins_with("gate_") else _walk_in(g) >= int(need[t])
		var walked := _walk_in(g)
		if String(t).begins_with("gate_"):
			fronts.append(_front(g))
		# the faults: a bar hung in the air, across the way
		var sz := v.get_size()
		v.fill_box(Vector3i(2, Y0 + 24, sz.z - 9), Vector3i(sz.x - 3, Y0 + 25, sz.z - 8), 5)
		var way_f := _cart_through(v) if String(t).begins_with("gate_") else _walk_in(g) >= int(need[t])
		var up := VoxelVolume.new()
		up.create(sz)
		up.fill_box(Vector3i(4, Y0 + 20, 4), Vector3i(9, Y0 + 21, 9), 5)
		_ok("%s: whole, the same twice, the rules know its ground" % t, whole, CultureForms.loose_runs(up, Y0).is_empty(), "%d loose, %d trimmed, %s" % [loose, g["meta"]["pruned"], hf])
		_ok("%s: %s" % [t, "a loaded cart goes through" if String(t).begins_with("gate_") else "one walks in to the middle of it"], way, way_f, "" if String(t).begins_with("gate_") else "%.1f m" % (float(walked) / 16.0))
		await process_frame
	var most := 0.0
	for a in fronts.size():
		for c in a:
			most = maxf(most, _alike(fronts[a], fronts[c]))
	_ok("ten gates, no two alike", fronts.size() == 10 and most < 0.5, _alike(fronts[0], fronts[0]) < 0.5, "the two most alike share %.0f of 100 squares" % (most * 100.0))
