extends SceneTree
## The beasts' own places (docs/cloud/PLACE_BODIES.md, creatures' seven), pure of any world. Each check is shown a planted fault.
##   BP1  same seed, same body; each plan by two seeds, no two the same; the far level is lighter
##   BP2  no wall of a body stands outside the ground its row in bodies/cr.json holds
##   BP3  a grown man gets from the way in to where he uses it, and on to each of its hooks, on his own feet
##   BP4  what lives there stands on the ground or on what was raised over it, on a slope as well
##   BP5  what has become of it is seen: driven out, nobody is there; robbed, it is not what it was
##   BP10 where the country gives its ground's colours, the rims wear them, each side its own
##   BP9  the rims of bare ground wear the shade the land's ground is drawn in
##   BP8  the body made as the game makes it says by its digest that an act changed it, and is the same when nothing did
##   BP6  through a day and night they come and go: nobody leaps, all but the stay-at-homes are gone at some hour and all are back at
##        another, each clip it asks for is one the beast has; no young where the season has none
##   BP11 a den whose own words name what it lies under lies under that
##   BP12 the hill the bones lie in comes out of the land: its back in the rising ground, earth against it on the flat
##   BP14 who lives there is drawn there, wherever in the world the den stands
##   BP7  whoever goes out of sight does so at the end of a way
## Run: godot --headless --path game --script res://world/wild/beasts/tests/test_beast_places.gd

const KEYS: Array[int] = [3, 7, 8, 21]
const BODY_R := 0.36

var _ok := 0
var _bad := 0


func _initialize() -> void:
	BeastPlaces.groups()
	for id: String in BeastPlaces.IDS:
		_place(id)
	_shades()
	_told()
	_out_of_the_land()
	await _drawn_at_home()
	print("BEAST PLACES: %s (%d passed, %d failed)" % ["PASS" if _bad == 0 else "FAIL", _ok, _bad])
	quit(0 if _bad == 0 else 1)


func _gate(row: String, ok: bool, what: String, more := "") -> void:
	if ok:
		_ok += 1
	else:
		_bad += 1
	print("  [%s] %s %s%s" % ["PASS" if ok else "FAIL", row, what, " -- " + more if more != "" else ""])


static func _hill(x: float, z: float) -> float:
	return -0.10 * z + 0.30 * sin(x * 0.11) + 0.05 * sin(x * 0.9) * cos(z * 0.8) - 0.0


static func _print_of(made: Dictionary) -> int:
	return hash([made["arrays"][Mesh.ARRAY_VERTEX], made["arrays"][Mesh.ARRAY_COLOR], (made["arrays"][Mesh.ARRAY_INDEX] as PackedInt32Array).size()])


static func _tris(made: Dictionary) -> int:
	return (made["arrays"][Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3


## The corners of a wall, seen from above, in the place's axes.
static func _corners(s: Array) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p := (s[0] as Vector3) + Vector3(q.x * (s[1] as Vector3).x * 0.5, 0, q.y * (s[1] as Vector3).z * 0.5).rotated(Vector3.UP, float(s[2]))
		out.append(Vector2(p.x, p.z))
	return out


## Corners of its walls outside the ground its row holds (PoiBody.keep_of keeps all of `half` free).
static func _outside(id: String, solids: Array) -> int:
	var half := PoiBody.half_of(id)
	var o := BeastBody.origin(id)
	var n := 0
	for s: Array in solids:
		for c in _corners(s):
			n += 1 if absf(c.x + o.x) > half.x or absf(c.y + o.y) > half.y else 0
	return n


## Does a man get from `a` to within `near` of `b`, walls blown up by his girth? A flood over a grid of a quarter metre.
static func _walks(solids: Array, a: Vector2, b: Vector2, near := 0.8) -> bool:
	const N := 180
	const C := 0.25
	var shut := PackedByteArray()
	shut.resize(N * N)
	var o := Vector2(-22.5, -26.0)
	for s: Array in solids:
		var c: Vector3 = s[0]
		var z: Vector3 = s[1]
		if c.y - z.y * 0.5 > 1.75 or c.y + z.y * 0.5 < 0.45 + _hill(c.x, c.z):
			continue                                         # over his head, or a step
		var hx := z.x * 0.5 + BODY_R
		var hz := z.z * 0.5 + BODY_R
		var reach := Vector2(hx, hz).length()
		for j in range(maxi(0, int((c.z - reach - o.y) / C)), mini(N, int((c.z + reach - o.y) / C) + 2)):
			for i in range(maxi(0, int((c.x - reach - o.x) / C)), mini(N, int((c.x + reach - o.x) / C) + 2)):
				var q := Vector3(o.x + i * C - c.x, 0, o.y + j * C - c.z).rotated(Vector3.UP, -float(s[2]))
				if absf(q.x) < hx and absf(q.z) < hz:
					shut[j * N + i] = 1
	var from := Vector2i(int((a.x - o.x) / C), int((a.y - o.y) / C))
	var todo: Array[Vector2i] = [from]
	shut[from.y * N + from.x] = 1
	while not todo.is_empty():
		var q: Vector2i = todo.pop_back()
		if (o + Vector2(q) * C).distance_to(b) < near:
			return true
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var w := q + d
			if w.x >= 0 and w.y >= 0 and w.x < N and w.y < N and shut[w.y * N + w.x] == 0:
				shut[w.y * N + w.x] = 1
				todo.append(w)
	return false


## How high what was raised lies at (x, z): the highest walked face there, or the ground.
static func _floor_at(faces: PackedVector3Array, x: float, z: float) -> float:
	var y := _hill(x, z)
	for i in range(0, faces.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(x, 60, z), Vector3.DOWN, faces[i], faces[i + 1], faces[i + 2])
		if hit != null:
			y = maxf(y, (hit as Vector3).y)
	return y


## The rim of bare ground wears what the land's ground is drawn in, open or in the wood.
func _shades() -> void:
	var looks: Dictionary = RegionBiomeLook.load_looks()["biomes"]
	var wrong: Array[String] = []
	var planted := 0
	for biome: String in looks:
		for wood: bool in [false, true]:
			var got := BeastBody.land_shades(biome, wood)
			var ground: Dictionary = looks[biome]["ground"]
			var floor_of := "forest" if wood and biome in (BeastLife.data()["forest_floor"] as Array) else "meadow"
			var want := Color.html(String(ground[floor_of][0])).srgb_to_linear() * RegionBiomeLook.M.TONE
			if got.size() != 4 or absf((got[0] as Color).r - want.r) + absf((got[0] as Color).g - want.g) + absf((got[0] as Color).b - want.b) > 0.002:
				wrong.append("%s %s" % [biome, floor_of])
		var bj := PoiStyle.biome_json(biome)                     # planted: the shade of the voxels' palette, heather and leaves
		var top := PoiStyle.group_hexes(String(((bj.get("palette", {}) as Dictionary).get("roles", {}) as Dictionary).get("top", "grass")), bj)
		var c := Color.html(String(top[0])).srgb_to_linear() if not top.is_empty() else Color.BLACK
		var own: Color = BeastBody.land_shades(biome)[0]
		planted += 1 if absf(c.r - own.r) + absf(c.g - own.g) + absf(c.b - own.b) > 0.1 else 0
	# Where the country hands it the ground's own colours, the rims wear just those: here one half green, one half brown.
	var spec := PoiBody.spec_of("wolf_den", 7, "temperate_meadow", "belorgard")
	var bare := BeastBody.grown("wolf_den", spec)
	var two := func(x: float, _z: float) -> Color: return Color(0.0, 0.9, 0.0) if x < 0.0 else Color(0.9, 0.0, 0.9)
	spec["tint"] = PoiBody.tints("wolf_den", Vector2.ZERO, 0.0, two)
	var dyed := BeastBody.grown("wolf_den", spec)
	var o := BeastBody.origin("wolf_den")
	var seen := [0, 0, 0, 0]                                  # green to the left, violet to the right; either on the wrong side
	for i in (dyed["arrays"][Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
		var at := (dyed["arrays"][Mesh.ARRAY_VERTEX][i] as Vector3).x + o.x
		var k: Color = dyed["arrays"][Mesh.ARRAY_COLOR][i]
		if absf(at) > 3.0:
			seen[0 if at < 0.0 else 3] += 1 if k.g > 0.6 and k.r < 0.1 else 0
			seen[1 if at > 0.0 else 2] += 1 if k.r > 0.6 and k.g < 0.1 and k.b > 0.6 else 0
	_gate("BP10", seen[0] > 20 and seen[1] > 20 and seen[2] == 0 and seen[3] == 0 and _print_of(bare) != _print_of(dyed), "the ground's own colour where it is known, each side its own (planted: without it the form is another)", str(seen))
	_gate("BP9", wrong.is_empty() and planted > 5, "the rims wear the land's own ground (planted: the voxels' palette is seen to be another in many lands)", "%s; %d of %d differ" % [str(wrong), planted, looks.size()])


## A den whose own words name what it lies under gets just that, whatever its seed; and the words name plans there are.
func _told() -> void:
	var wrong: Array[String] = []
	var plans: Dictionary = BeastLife.data()["plans"]
	var kinds := {}
	for n: Dictionary in _nests(DataRoot.load_json("surfacing/wild_nests.json")):
		kinds[String(n["id"])] = String(n["poi"])
	var left_alone := 0
	for id: String in plans:
		var kind := String(kinds.get(id, ""))
		var want := (BeastPlaces.PLANS.get(kind, []) as Array).find(String(plans[id]))
		for key: int in [5, 6, 7, 9]:
			var got := int(BeastBody.grown(kind, PoiBody.spec_of(kind, key, "taiga", "belorgard", {"story": "country:%s:1" % id}))["plan"]) if want >= 0 else -2
			if got != want:
				wrong.append("%s %d: %d, not %d" % [id, key, got, want])
			left_alone += 1 if want >= 0 and int(BeastBody.grown(kind, PoiBody.spec_of(kind, key, "taiga", "belorgard"))["plan"]) != want else 0
	_gate("BP11", wrong.is_empty() and left_alone > 0, "a den whose words name what it lies under lies under that (planted: with no word of it the seed decides)", "%s; %d otherwise without" % [str(wrong), left_alone])


## The hill of the fossil bed comes out of the land: laid with its back to the higher ground whichever way that lies; on flat ground earth
## lies against its back.
func _out_of_the_land() -> void:
	var wrong: Array[String] = []
	var other := 0
	for k in 8:
		var a := TAU * k / 8.0 + 0.2
		var t := Slope.new(Vector2(cos(a), sin(a)))
		for kind: String in ["fossil_bed", "termite_cathedral"]:      # theme-lint: ok (ids of data/surfacing/bodies/cr.json)
			var lie := PoiBody.site(t, kind, {"pos": Vector3(0, 0, 0)})
			var back: Vector2 = PoiBody.turn(Vector2(0, -1), float(lie["yaw"]))
			if back.dot(t.up) < 0.7:
				if kind == "fossil_bed":                      # theme-lint: ok (an id)
					wrong.append("%d: %.2f" % [k, back.dot(t.up)])
				else:
					other += 1
	var steps: Array[String] = []
	for p in 4:
		var made := BeastPlaces.grow("fossil_bed", 7 + p * 40, _hill, {"plan": p})      # theme-lint: ok (an id)
		var best := 0.0
		for x: float in [-6.0, -5.0, -4.0, -3.0, 3.0, 4.0, 5.0, 6.0]:
			best = maxf(best, _floor_at(made["faces"], x, -11.6) - _hill(x, -11.6))
		if best < 0.9:
			steps.append("%d: %.1f" % [p, best])
	# No hill is open at the top: over the middle of each rock one stands on its uppermost bed.
	var open: Array[String] = []
	for key in 24:
		var made := BeastPlaces.grow("fossil_bed", key, _hill, {"plan": posmod(key, 4)})      # theme-lint: ok (an id)
		var c: Vector3 = (made["solids"][0] as Array)[0]
		var up := c.y - _hill(c.x, c.z)                    # its wall's middle: 0.45 of its height
		if _floor_at(made["faces"], c.x, c.z) - _hill(c.x, c.z) < up * 1.9:
			open.append("%d: %.1f of %.1f" % [key, _floor_at(made["faces"], c.x, c.z) - _hill(c.x, c.z), up / 0.45])
		var dig: Vector3 = made["hooks"]["dig"]                 # and nothing stands before what lies in the rock
		var to := signf((made["hooks"]["pray"] as Vector3).x - dig.x)
		for i in 7:
			var x := dig.x + to * float(i) * 0.9
			if _floor_at(made["faces"], x, dig.z - 2.1) - _hill(x, dig.z - 2.1) > 0.7:
				open.append("%d: earth before the bones" % key)
				break
	_gate("BP12", wrong.is_empty() and steps.is_empty() and open.is_empty() and other > 0, "the fossil hill has its back in the rising ground, and earth lies against it behind (planted: a place that does not ask lies otherwise)", "%s %s %s; %d of 8" % [str(wrong), str(steps), str(open), other])


## Who lives there is drawn there: the den stands somewhere in the world and is turned, and its beasts are told places in the world.
func _drawn_at_home() -> void:
	var den := Node3D.new()
	root.add_child(den)
	den.global_transform = Transform3D(Basis(Vector3.UP, 1.1), Vector3(640, 12, -410))
	var home := BeastHome.new()
	home.kind = "wolf_den"
	home.made = BeastPlaces.grow("wolf_den", 7, _hill)
	den.add_child(home)
	var moved := StandIns.make(den, "Moved")                   # as the other bodies' and the scenic places' stands hang it
	moved.reparent(home, false)
	var plain := Node3D.new()                                  # planted: as it hung before
	den.add_child(plain)
	await process_frame
	await process_frame
	var at_zero := is_instance_valid(home._si) and home._si.global_transform.is_equal_approx(Transform3D.IDENTITY)
	_gate("BP14", at_zero and moved.global_transform.is_equal_approx(Transform3D.IDENTITY) and not plain.global_transform.is_equal_approx(Transform3D.IDENTITY), "its beasts are drawn where the den stands (planted: hung under the den, they were drawn twice as far out)")
	den.queue_free()


class Slope extends WildPlaces.Terrain:
	var up: Vector2
	func _init(p_up: Vector2) -> void:
		up = p_up
	func height(x: float, z: float) -> float:
		return up.dot(Vector2(x, z)) * 0.08


static func _nests(v: Variant) -> Array:
	var out: Array = []
	if v is Dictionary:
		if (v as Dictionary).has("poi") and (v as Dictionary).has("id"):
			out.append(v)
		for k: Variant in v:
			out.append_array(_nests(v[k]))
	elif v is Array:
		for e: Variant in v:
			out.append_array(_nests(e))
	return out


func _place(id: String) -> void:
	var g := Callable(BeastPlacesHill, &"at")
	var prints := {}
	var tri := []
	var far := []
	var ms := 0
	var out := 0
	var out_moved := 0
	var lost: Array[String] = []
	var blocked_seen := true
	var off: Array[String] = []
	var off_planted := 0
	var cases: Array = []                                   # each of its plans, by two seeds
	for p in (BeastPlaces.PLANS.get(id, [""]) as Array).size():
		for key in KEYS.slice(0, 2) if BeastPlaces.PLANS.has(id) else KEYS:
			cases.append([key + p * 40, {"plan": p}])
	for a_case: Array in cases:
		var key := int(a_case[0])
		var st: Dictionary = a_case[1]
		var t0 := Time.get_ticks_msec()
		var made := BeastPlaces.grow(id, key, g, st)
		ms = maxi(ms, Time.get_ticks_msec() - t0)
		var again := BeastPlaces.grow(id, key, g, st)
		if _print_of(made) != _print_of(again):
			prints["unstable %d" % key] = 1
		prints[_print_of(made)] = key
		tri.append(_tris(made))
		far.append(_tris(BeastPlaces.grow(id, key, g, st, "temperate", 1)))
		out += _outside(id, made["solids"])
		var moved: Array = (made["solids"] as Array).duplicate(true)
		(moved[0] as Array)[0] = Vector3(26.0, 1.0, 3.0)
		out_moved += 1 if _outside(id, moved) > 0 else 0
		var r := float(BeastPlaces.ASKS[id]["radius"]) + 2.0
		if not _walks(made["solids"], Vector2(0, r), Vector2.ZERO):
			lost.append("%d: his spot" % key)
		for h: String in made["hooks"]:
			var q: Vector3 = made["hooks"][h]
			if not _walks(made["solids"], Vector2(0, r), Vector2(q.x, q.z)):
				lost.append("%d: %s" % [key, h])
		var shut: Array = (made["solids"] as Array).duplicate()
		for k in 24:
			var a := TAU * k / 24.0
			shut.append([Vector3(cos(a) * 1.9, 1.0, sin(a) * 1.9), Vector3(0.9, 2.0, 0.9), -a])
		blocked_seen = blocked_seen and not _walks(shut, Vector2(0, r), Vector2.ZERO)
		for b: Dictionary in made["beasts"]:
			var p: Vector3 = b["at"]
			if String(b["species"]) in ["crow", "wild_kite", "wild_lizard"]:
				continue                                       # they sit on a branch, a nest, a rock face
			if absf(p.y - _floor_at(made["faces"], p.x, p.z)) > 0.30:
				off.append("%d %s %.2f" % [key, b["role"], p.y - _floor_at(made["faces"], p.x, p.z)])
			if absf(p.y + 0.6 - _floor_at(made["faces"], p.x, p.z)) > 0.30:
				off_planted += 1
	_gate("BP1 " + id, prints.size() == cases.size() and range(tri.size()).all(func(i: int) -> bool: return int(far[i]) < int(tri[i])), "the seed makes it, no two alike", "%s triangles, %s farther off, %d ms at most" % [str(tri), str(far), ms])
	_gate("BP2 " + id, out == 0 and out_moved == cases.size(), "its walls stand where the site keeps free (planted: one moved out is seen)", "%d corners out" % out)
	_gate("BP3 " + id, lost.is_empty() and blocked_seen, "he gets to it and to all it offers (planted: a ring of walls is seen)", str(lost))
	_gate("BP4 " + id, off.is_empty() and (off_planted > 0 or id == "dragon_skeleton" or id == "fossil_bed"), "its beasts stand on the ground (planted: raised, they are seen)", str(off))
	var gone := BeastPlaces.grow(id, 7, g, {"cleared": true, "looted": true})
	var full := BeastPlaces.grow(id, 7, g)
	var hunters := func(m: Dictionary) -> int: return (m["beasts"] as Array).filter(func(b: Dictionary) -> bool: return not (String(b["species"]) in ["crow", "wild_kite", "wild_lizard"])).size()
	_gate("BP5 " + id, int(hunters.call(gone)) == 0 and (_print_of(gone) != _print_of(full) or int(hunters.call(full)) > 0), "what became of it is seen", "%d there, %d after" % [int(hunters.call(full)), int(hunters.call(gone))])
	# as the game makes it, with no canvas for the tests
	var digest := func(did: Dictionary) -> String: return String(PoiBody.make(PoiBody.spec_of(id, 7, "temperate_meadow", "hearthfolk", {"marks": {"did": did}}))["vdigest"])
	var told: Array[String] = []
	var first: String = digest.call({})
	for h: String in full["hooks"]:
		var act := String(BeastBody.ACTS.get(h, "")).trim_prefix("act:")
		if act != "" and String(digest.call({act: 0})) == first:
			told.append(act)
	_gate("BP8 " + id, told.is_empty() and String(digest.call({})) == first and String(digest.call({"no_such_act": 0})) == first, "the digest of the drawn body tells each act (planted: an act it does not know changes nothing)", "silent: " + str(told))
	for p in (BeastPlaces.PLANS.get(id, [""]) as Array).size():
		_day(id, BeastPlaces.grow(id, 7 + p, g, {"plan": p}))


const HOUR_S := 75.0                    # a day of thirty minutes


## The longest step anyone in sight takes in a second of the player's own time, beside what his pace allows.
static func _leap(id: String, made: Dictionary, skip := 1) -> float:      # as a share of his own pace
	var worst := 0.0
	var was: Array[Dictionary] = []
	for s in range(0, int(24.0 * HOUR_S), skip):
		var here := BeastLife.now(id, made, float(s) / HOUR_S, HOUR_S, "summer", float(s))
		for i in was.size():
			if bool(was[i]["shown"]) and bool(here[i]["shown"]):
				var pace := float((BeastLife.data()["pace"] as Dictionary).get(String(made["beasts"][i]["species"]), 1.0))
				worst = maxf(worst, (was[i]["at"] as Vector3).distance_to(here[i]["at"]) / pace)
		was = here
	return worst


## Who is there one second and not the next must have been at the end of a way (or come out of the door it begins at).
static func _vanished(made: Dictionary, id: String, planted := false) -> int:
	var n := 0
	var was: Array[Dictionary] = []
	for s in int(24.0 * HOUR_S):
		var here := BeastLife.now(id, made, float(s) / HOUR_S, HOUR_S, "summer", float(s))
		if planted and s > 8 * int(HOUR_S):
			for e in here:
				e["shown"] = false
		for i in was.size():
			if bool(was[i]["shown"]) == bool(here[i]["shown"]):
				continue
			var p: Vector3 = was[i]["at"] if bool(was[i]["shown"]) else here[i]["at"]
			var near := INF
			for w: PackedVector3Array in made["paths"]:
				near = minf(near, minf(p.distance_to(w[0]), p.distance_to(w[w.size() - 1])))
			if near > 1.6:
				n += 1
		was = here
	return n


func _day(id: String, made: Dictionary) -> void:
	var life: Dictionary = (BeastLife.data()["places"] as Dictionary).get(id, {})
	if life.is_empty():
		return
	var least := 99
	var most := 0
	var no_clip: Array[String] = []
	var young := 0
	for s in range(0, int(24.0 * HOUR_S), 5):
		for season: String in ["summer", "winter"]:
			var here := BeastLife.now(id, made, float(s) / HOUR_S, HOUR_S, season, float(s))
			var n := 0
			for i in here.size():
				var b: Dictionary = (made["beasts"] as Array)[i]
				if not bool(here[i]["shown"]):
					continue
				n += 1
				if season == "winter" and String(b["role"]) == "young" and not (life.get("young", []) as Array).has("winter"):
					young += 1
				var said := "%s:%s" % [b["species"], here[i]["clip"]]
				if CreatureLibrary.has(String(b["species"])) and not no_clip.has(said) and not (CreatureLibrary.spec_of(String(b["species"]))["clips"] as Dictionary).has(String(here[i]["clip"])):
					no_clip.append(said)
			if season == "summer":
				least = mini(least, n)
				most = maxi(most, n)
	var leap := _leap(id, made)
	var lost := _vanished(made, id)
	_gate("BP7 %s %d" % [id, int(made["plan"])], lost == 0 and _vanished(made, id, true) > 0, "nobody is there and then not, but at the end of a way (planted: one wiped out is seen)", "%d times" % lost)
	_gate("BP6 %s %d" % [id, int(made["plan"])], leap <= 1.05 and _leap(id, made, 6) > 1.05 and most == (made["beasts"] as Array).size() and least < most and young == 0 and no_clip.is_empty(),
		"they come and go by the hour, nobody leaps (planted: one look in six is seen as a leap)", "%d to %d there, longest step %.2f of his pace; clips they have not: %s" % [least, most, leap, str(no_clip)])


class BeastPlacesHill:
	static func at(x: float, z: float) -> float:
		return -0.10 * z + 0.30 * sin(x * 0.11) + 0.05 * sin(x * 0.9) * cos(z * 0.8)
