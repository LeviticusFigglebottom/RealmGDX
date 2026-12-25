extends SceneTree
## Gates for what is worked at in a quarter (QuarterThings, docs/cloud/dg/THINGS.md). Every row has its planted fault.
##   WHOLE   the same twice, nothing afloat, little trimmed, the rules know the ground it covers
##   FALL    on ground that falls 2.5 m from one side to the other nothing of it hangs in the air (ctx.foot)
##   WORK    each place of work: a man fits, he comes to it on foot from the front, and has what he works at within reach
##   LIGHT   it is lit by night: a lantern or a fire that is seen (the midden and the bare stall posts are not)
##   SEED    eight builds are four and more different ones, the other hand not counted
##   KEEP    beasts have their ground free
##   BAR     a loaded cart passes while it is up and does not while it is down; it goes through the stockade's gate and under the string of lamps
##   APART   no two of them alike from the front
## godot --headless --path game --script res://world/structures/tests/test_quarter_things.gd [-- only=saw_pit,midden]

const Y0 := CultureForms.Y0
const TALL := 28                       # a man, voxels
const LADDER: Array[String] = ["saw_above", "watch"]      # come to by a ladder, not on foot
var dark: Array[StringName] = [&"midden", &"stall_posts"]
const FALL := 40

var _good := 0
var _bad := 0
var _group := {}
var ways := {}                         # place of work, by its row in meta.works -> the voxels one walks over to it (test_quarter_things_walk)


func _initialize() -> void:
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


static func things() -> Array:
	var own := QuarterThings.new()
	var halls := CultureHalls.new()
	return CultureForms.THING_SIZES.keys().filter(func(t: StringName) -> bool: return own.has_method("_" + String(t)) and not halls.has_method("_" + String(t)))


## What is judged here (test_common_things judges its own by the same rows).
func _list() -> Array:
	return things()


func _count() -> int:
	return 24


func _run() -> void:
	print("== test_quarter_things ==")
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.trim_prefix("only=")
	var rules: Dictionary = SettlementPlanner.rules()["bodies"]
	var fronts := {}
	for t: StringName in _list():
		if only != "" and String(t) not in only.split(","):
			continue
		_one(t, rules, fronts)
		await process_frame
	if only == "":
		_ok("all of them are there", fronts.size() == _count(), fronts.size() == _count() - 1)
		var most := 0.0
		var pair := ""
		for a: StringName in fronts:
			for b: StringName in fronts:
				if a < b and _alike(fronts[a], fronts[b]) > most:
					most = _alike(fronts[a], fronts[b])
					pair = "%s, %s" % [a, b]
		_ok("no two alike from the front", most < 0.5, _alike(fronts[fronts.keys()[0]], fronts[fronts.keys()[0]]) < 0.5, "%.0f of 100 squares: %s" % [most * 100.0, pair])
	print("QUARTER_THINGS_SUMMARY: passed=%d failed=%d" % [_good, _bad])
	quit(0 if _bad == 0 else 1)


func _one(t: StringName, rules: Dictionary, fronts: Dictionary) -> void:
	var g := CultureForms.grow(t, 101, {"wealth": 1})
	var v: VoxelVolume = g["vol"]
	var sz := v.get_size()
	var data := v.get_data()
	fronts[t] = _front(v)
	# WHOLE, on every seed and purse
	var half := Vector2.ZERO
	var faults: Array[String] = []
	var plans := {}
	for sd: int in [101, 202, 303, 404, 505, 606, 707, 808]:
		var q := CultureForms.grow(t, sd, {"wealth": sd % 4})
		var qv: VoxelVolume = q["vol"]
		half = half.max(_half(qv))
		plans[_plan(qv)] = true
		if int(q["meta"]["pruned"]) > 60:
			faults.append("%d: %d trimmed" % [sd, q["meta"]["pruned"]])
		var w := _work(q)
		if w != "":
			faults.append("%d: %s" % [sd, w])
		if t not in dark and _light(qv) < 8:
			faults.append("%d: dark" % sd)
		if not _kept(q):
			faults.append("%d: no room for the beasts" % sd)
	var same: bool = (CultureForms.grow(t, 101, {"wealth": 1})["vol"] as VoxelVolume).get_data() == data
	var hung := VoxelVolume.new()
	hung.create(sz)
	hung.fill_box(Vector3i(4, Y0 + 20, 4), Vector3i(9, Y0 + 21, 9), 5)
	_ok("%s: the same twice, nothing afloat" % t, same and CultureForms.loose_runs(v, Y0).is_empty(), CultureForms.loose_runs(hung, Y0).is_empty())
	var fits := func(b: Variant) -> bool:
		return b is Array and half.x <= float(b[0]) + 0.001 and half.y <= float(b[1]) + 0.001 and half.x > float(b[0]) - 0.11 and half.y > float(b[1]) - 0.11
	_ok("%s: the rules know the ground it covers" % t, fits.call(rules.get(String(t))), fits.call([1.0, 1.0]), str(half))
	_ok("%s: worked at, lit and kept on eight seeds" % t, faults.is_empty(), _faulty(t), ", ".join(faults))
	_ok("%s: eight builds, not one" % t, plans.size() >= 4, {_plan(v): true, _plan(v): true}.size() >= 4, "%d plans" % plans.size())
	var afloat: bool = t == &"ferry_stage"
	if not afloat:
		var deep := CultureForms.grow(t, 101, {"wealth": 1, "foot": FALL})
		_ok("%s: nothing hangs over falling ground" % t, _hangs(deep["vol"], FALL + Y0) == 0, _hangs(v, Y0) == 0)
		_ok("%s: the deeper foot moves nothing" % t, (deep["vol"] as VoxelVolume).get_data().slice(FALL * sz.x * sz.z) == data and int(deep["meta"]["y0"]) == Y0 + FALL, (hung.get_data() == data))
	_ok("%s: it smokes where its fire is, or not at all" % t, _smokes(g), _smokes({"vol": v, "meta": {"y0": Y0, "smoke": [2, sz.y - 2, 2]}}), str(g["meta"].get("smoke")))
	if t in [&"stockade_gate", &"lamp_string", &"toll_court"]:
		var through := true
		for sd2: int in [101, 202, 303, 404, 505, 606, 707, 808]:
			through = through and _cart(CultureForms.grow(t, sd2, {"wealth": sd2 % 4})["vol"])
		_ok("%s: a loaded cart goes through" % t, through, _cart(CultureForms.grow(&"road_bar", 101, {"shut": true})["vol"]))
	if t == &"road_bar":
		_ok("road_bar: a loaded cart passes, and by night it does not", _cart(v), _cart(CultureForms.grow(t, 101, {"shut": true})["vol"]))


## What fails on purpose: every place of work walled up, no light, beasts' ground built over.
func _faulty(t: StringName) -> bool:
	var g := CultureForms.grow(t, 101, {"wealth": 1})
	var v: VoxelVolume = g["vol"]
	for w: Array in g["meta"]["works"]:
		v.fill_box(Vector3i(int(w[1]) - 2, Y0 + int(w[2]), int(w[3]) - 2), Vector3i(int(w[1]) + 2, Y0 + int(w[2]) + 20, int(w[3]) + 2), 5)
	if _work(g) == "":
		return true
	for k: Array in g["meta"].get("keeps", []):
		v.fill_box(Vector3i(int(k[1]) - 6, Y0, int(k[2]) - 6), Vector3i(int(k[1]) + 6, Y0 + 20, int(k[2]) + 6), 5)
	if g["meta"].has("keeps") and _kept(g):
		return true
	var d := v.get_data()
	for id: int in _group:
		var i := d.find(id) if _group[id] in [&"lamp", &"ember"] else -1
		while i >= 0:
			d[i] = 5
			i = d.find(id, i + 1)
	v.set_data(d)
	return t not in dark and _light(v) >= 8


# ------------------------------------------------------------------ what is measured

## "" where every place of work can be used.
func _work(g: Dictionary) -> String:
	var v: VoxelVolume = g["vol"]
	var sz := v.get_size()
	var data := v.get_data()
	var lay := sz.x * sz.z
	var fd: Array = g["meta"]["front_door"]
	var water: bool = v.get_voxel(int(fd[0]), int(fd[1]) - 1, int(fd[2])) != 0 and int(fd[1]) > Y0 + 3      # one stands on boards there, nothing under them
	# A man's room: his feet at y (over Y0's ground), 0.5 m across.
	var fit := func(x: int, y: int, z: int) -> bool:
		for o: Vector2i in [Vector2i(0, 0), Vector2i(4, 0), Vector2i(-4, 0), Vector2i(0, 4), Vector2i(0, -4), Vector2i(3, 3), Vector2i(-3, 3), Vector2i(3, -3), Vector2i(-3, -3)]:
			var px := x + o.x
			var pz := z + o.y
			if px < 0 or pz < 0 or px >= sz.x or pz >= sz.z:
				continue
			for h in range(3, TALL + 1, 2):       # a scale's board is two voxels thick
				if y + h < sz.y and data[(y + h) * lay + pz * sz.x + px] != 0:
					return false
		return true
	var floor_at := func(x: int, y: int, z: int) -> int:       # what he steps on there, from y: two voxels up, four down
		for yy in range(y + 2, y - 5, -1):
			if yy <= Y0:
				return -1 if water else Y0
			if data[(yy - 1) * lay + z * sz.x + x] != 0:
				return yy
		return -1
	var start := Vector2i(int(fd[0]) & ~1, mini(int(fd[2]), sz.z - 1) & ~1)
	var seen := {start: int(fd[1]) if water else Y0}
	var q: Array[Vector2i] = [start]
	var from := {}
	var head := 0
	while head < q.size():
		var c: Vector2i = q[head]
		head += 1
		for n: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
			var k := c + n
			if seen.has(k) or k.x < 0 or k.y < 0 or k.x >= sz.x or k.y >= sz.z:
				continue
			var y: int = floor_at.call(k.x, seen[c], k.y)
			if y < 0 or not fit.call(k.x, y, k.y):
				continue
			seen[k] = y
			from[k] = c
			q.append(k)
	ways.clear()
	for wi in (g["meta"]["works"] as Array).size():
		var w: Array = g["meta"]["works"][wi]
		var y2 := Y0 + int(w[2])
		var p := Vector2i(int(w[1]), int(w[3]))
		if not fit.call(p.x, y2, p.y):
			return "no room at %s" % w[0]
		if y2 > Y0 and data[(y2 - 1) * lay + p.y * sz.x + p.x] == 0:
			return "nothing to stand on at %s" % w[0]
		if String(w[0]) not in LADDER:
			var near := Vector2i(-1, -1)
			for k2: Vector2i in seen:
				if absi(k2.x - p.x) <= 2 and absi(k2.y - p.y) <= 2 and absi(int(seen[k2]) - y2) <= 2:
					near = k2
			if near.x < 0:
				return "no way to %s" % w[0]
			var way: Array[Vector3i] = []
			while near != start:
				way.push_front(Vector3i(near.x, seen[near], near.y))
				near = from[near]
			ways[wi] = way
		var dir := (Vector2(float(w[4]), float(w[5])) - Vector2(p)).normalized()
		var reach := false
		for s in range(4, 21):
			var e := Vector2(p) + dir * float(s)
			for a in range(-3, 4):
				var r := Vector2i((e + dir.orthogonal() * float(a)).round())
				if r.x < 0 or r.y < 0 or r.x >= sz.x or r.y >= sz.z:
					continue
				for h2 in range(1, 32):
					reach = reach or (y2 + h2 < sz.y and data[(y2 + h2) * lay + r.y * sz.x + r.x] != 0)
		if not reach:
			return "nothing in reach at %s" % w[0]
	return ""


func _light(v: VoxelVolume) -> int:
	var d := v.get_data()
	var sz := v.get_size()
	var lay := sz.x * sz.z
	var n := 0
	for id: int in _group:
		if _group[id] not in [&"lamp", &"ember"]:
			continue
		var i := d.find(id)
		while i >= 0:
			n += 1 if (i % sz.x < sz.x - 1 and d[i + 1] == 0) or (i % sz.x > 0 and d[i - 1] == 0) or (i + lay < d.size() and d[i + lay] == 0) or (i % lay + sz.x < lay and d[i + sz.x] == 0) else 0
			i = d.find(id, i + 1)
	return n


func _kept(g: Dictionary) -> bool:
	var v: VoxelVolume = g["vol"]
	for k: Array in g["meta"].get("keeps", []):
		var r := int(k[3])
		for z in range(-r, r + 1, 2):
			for x in range(-r, r + 1, 2):
				if x * x + z * z > r * r:
					continue
				for h in range(6, 24, 4):
					if v.get_voxel(int(k[1]) + x, int(g["meta"]["y0"]) + h, int(k[2]) + z) != 0:
						return false
	return true


## Columns that stand near the ground line and end in the air where the ground falls evenly along x, `fall` voxels in all below the line.
func _hangs(v: VoxelVolume, y0: int) -> int:
	var sz := v.get_size()
	var d := v.get_data()
	var lay := sz.x * sz.z
	var n := 0
	for z in sz.z:
		for x in sz.x:
			var c := z * sz.x + x
			var y := 0
			while y <= y0 and d[y * lay + c] == 0:
				y += 1
			if y <= y0 and y > y0 - x * FALL / sz.x:
				n += 1
	return n


## Where it says its smoke rises there is fire within 5 m below and 1.2 m aside, and the air over it is free.
func _smokes(g: Dictionary) -> bool:
	var at: Array = g["meta"].get("smoke", [-1])
	if at.is_empty():
		return true
	if at.size() != 3:
		return false
	var v: VoxelVolume = g["vol"]
	for y in range(int(at[1]) + 1, v.get_size().y):
		if v.get_voxel(int(at[0]), y, int(at[2])) != 0:
			return false
	for y2 in range(maxi(int(at[1]) - 80, 0), int(at[1]) + 1):
		for a in range(-20, 21):
			for b in range(-20, 21):
				if _group.get(v.get_voxel(int(at[0]) + a, y2, int(at[2]) + b), &"") == &"ember":
					return true
	return false


func _cart(v: VoxelVolume) -> bool:
	var sz := v.get_size()
	for z in sz.z:
		for x in range(sz.x / 2 - CultureHalls.GATE_HALF, sz.x / 2 + CultureHalls.GATE_HALF + 1):
			for y in range(Y0, Y0 + CultureHalls.GATE_HIGH + 1):
				if v.get_voxel(x, y, z) != 0:
					return false
	return true


## Which columns are built on, the same for either hand.
func _plan(v: VoxelVolume) -> String:
	var sz := v.get_size()
	var a := PackedByteArray()
	var b := PackedByteArray()
	for y: int in [Y0 + 3, Y0 + 9, Y0 + 18, Y0 + 30, Y0 + 52, Y0 + 66]:
		for z in range(0, sz.z, 3):
			for x in range(0, sz.x / 2, 3):
				a.append(1 if v.get_voxel(x, y, z) != 0 else 0)
				a.append(1 if v.get_voxel(sz.x - x, y, z) != 0 else 0)
				b.append(1 if v.get_voxel(sz.x - x, y, z) != 0 else 0)
				b.append(1 if v.get_voxel(x, y, z) != 0 else 0)
	var ha := str(hash(a))
	var hb := str(hash(b))
	return ha + hb if ha < hb else hb + ha


func _half(v: VoxelVolume) -> Vector2:            # from the middle, which is where it is set down
	var sz := v.get_size()
	var out := Vector2.ZERO
	for z in sz.z:
		for x in sz.x:
			if v.get_column_top(x, z) >= Y0:
				out = out.max(Vector2(absf(float(x) + 0.5 - float(sz.x) * 0.5) + 0.5, absf(float(z) + 0.5 - float(sz.z) * 0.5) + 0.5))
	return out / 16.0


func _front(v: VoxelVolume) -> Dictionary:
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
