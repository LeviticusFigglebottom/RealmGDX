extends SceneTree

const BloomMap := preload("res://world/nature/bloom_map.gd")
## Gates for the living country (world/nature):
##   N1 every small plant, set piece and fine tree builds, twice the same, and stands on the ground;
##   N2 a rider's way: the passage of the arches is free of collision, and no leaf of a tree hangs under a rider's hat;
##   N3 the woods' plan: no tree on a deer path or a glade's floor, glades and paths in every page, trees apart;
##   N4 set pieces stand off roads, water, settlements and sites, on even ground, and differ along any kilometre;
##   N5 the ground plants: none on a road, in water, in a keep-out or in the air; the same cell twice is the same; the
##      graphics preset and content.flora_density change how many, never which kinds;
##   N6 the time a cell takes on a worker;
##   N7 a body set down a long way off waits until the plants round it stand;
##   N8 autumn comes by the calendar, to each kind at its own time;
##   N9 every collider of Belorgard's plants belongs to a drawn one, leaves stop nobody, no bole stands in a road.
##   N10 leaves give way on the line from the lens to a player and before the lens, nowhere else; the shader has the same numbers.
##   N12 each land its own: enchanted patches are rare, a land without meadows grows no meadow flowers, glowing caps keep to theirs.
## godot --headless --path game --script res://world/nature/tests/test_nature.gd

const Burial := preload("res://world/nature/burial_ground.gd")
const Plants := preload("res://world/nature/plant_meshes.gd")
const Pieces := preload("res://world/nature/nature_pieces.gd")
const FloraSet := preload("res://world/foliage/biome_flora_set.gd")
const Bank := preload("res://world/foliage/voxel_flora_bank.gd")

## What may stand on a road's verge (never on its bed): GroundCarpet sows the verge as its land has it, and in a land of long grass that is
## the tall tuft and the shaft in it (25 Dec: 182 of them, all on the verge).
const VERGE_KINDS: Array[String] = ["grass", "tall", "shaft"]

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


static func _low(a: Array) -> float:
	var y := INF
	for v: Vector3 in a[Mesh.ARRAY_VERTEX]:
		y = minf(y, v.y)
	return y


## N8: on a place's own smooth ground (OwnGround) the grass stands as thick as beside it and on its height, hardly any where it is trodden,
## none where the body stands; when it is gone all is as before.
func _own_ground(cp: GroundCarpet, f: VoxelTerrainField, c0: Vector2i) -> void:
	var before: Array = []
	var here := PackedInt32Array([0, 0, 0, 0])      # tufts: before, on turf, on soil, where the body stands
	var off := 0
	var g := OwnGround.new()
	g.nx = int(GroundCarpet.CELL * 4.0) * 4
	g.nz = g.nx
	g.x0 = -float(g.nx) * 0.125
	g.z0 = g.x0
	g.mid = (Vector2(c0) + Vector2.ONE * 2.0) * GroundCarpet.CELL
	g.h.resize((g.nx + 1) * (g.nz + 1))
	g.under = g.h.duplicate()
	for j in g.nz + 1:
		for i in g.nx + 1:
			g.h[j * (g.nx + 1) + i] = f.surface_at(g.mid.x + g.x0 + i * 0.25, g.mid.y + g.z0 + j * 0.25) + 0.7
	g.m.resize(g.nx * g.nz)
	g.held.resize(g.nx * g.nz)
	g.land_mat = f.mat_at(g.mid.x, g.mid.y)
	for turn_ in 4:
		if turn_ > 0:
			g.m.fill(254 if turn_ != 2 else VoxelTerrainField.Mat.SOIL)
			g.held.fill(1 if turn_ == 3 else 0)
			OwnGround.lay("test", g)
		for cz in 4:
			for cx in 4:
				var got := cp.cell_plants("near", c0 + Vector2i(cx, cz), f, false, 1.0)
				if turn_ == 0:
					before.append(got)
				for kind: String in got:
					var b: PackedFloat32Array = got[kind]
					here[turn_] += b.size() / GroundCarpet.STRIDE
					for o in range(0, b.size() if turn_ == 1 else 0, GroundCarpet.STRIDE):
						off += int(absf(b[o + 7] + 0.012 - maxf(OwnGround.y_at(b[o + 3], b[o + 11]), f.surface_range(b[o + 3], b[o + 11], 0.14, 0.14).x)) > 0.1)
	OwnGround.lift("test")
	var same := true
	for q in 16:
		same = same and cp.cell_plants("near", c0 + Vector2i(q % 4, q / 4), f, false, 1.0) == before[q]
	_ok(here[0] > 500 and here[1] > here[0] * 0.7 and off == 0 and here[2] < here[1] * 0.3 and here[3] < here[0] * 0.02 + float(here[1]) * 0.02 + 5 and same,
		"N8 on a place's own ground: %d plants before, %d on its turf (%d not on its height), %d on trodden soil, %d where the body stands; gone again, all as before: %s" % [here[0], here[1], off, here[2], here[3], same])
	OwnGround.take_moved()


func _run() -> void:
	_shapes()
	_riders_way()
	_limbs()
	_ice()
	_stalks()
	_clear_view()
	_own_lands()
	_graves()
	_off_stones()
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var rg: RegionPager = vw.region
	_ok(rg != null and rg.places != null, "the country is up with its set pieces")
	if rg != null and rg.places != null:
		_places(rg)
		_country(vw, rg)
		_banks(vw, rg)
		await _arrivals_and_year(vw)
	vw.free()
	_belorgards_trees(true)
	_belorgards_trees(false)
	print("FAILS %d" % fails)
	quit(1 if fails > 0 else 0)


func _shapes() -> void:
	var bad: Array = []
	for k: String in Plants.KINDS:
		var a := Plants.build(k)
		var b := Plants.build(k)
		if (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() < 9 or a[Mesh.ARRAY_VERTEX] != b[Mesh.ARRAY_VERTEX] or _low(a) > 0.05:
			bad.append(k)
	_ok(bad.is_empty(), "N1 %d small plants build, twice the same, on the ground: %s" % [Plants.KINDS.size(), bad])
	bad.clear()
	for k2: String in Pieces.KINDS:
		var a2 := Pieces.make(k2, 4321)
		if a2["arrays"][Mesh.ARRAY_VERTEX] != Pieces.make(k2, 4321)["arrays"][Mesh.ARRAY_VERTEX] or a2["arrays"][Mesh.ARRAY_VERTEX] == Pieces.make(k2, 99)["arrays"][Mesh.ARRAY_VERTEX] or _low(a2["arrays"]) > 0.05:
			bad.append(k2)
	_ok(bad.is_empty(), "N1 %d set pieces build, the same for a key and different for another, on the ground: %s" % [Pieces.KINDS.size(), bad])


## A cattail's head stays on its stalk however hard it blows: every vertex of a head that touches its stalk at rest touches it at three
## strengths of wind. Reckoned with the sway of nature_tree.gdshader, whose lines are looked for. Planted: heads that do not bend.
func _stalks() -> void:
	var code := FileAccess.get_file_as_string("res://shaders/nature_tree.gdshader")
	_ok(code.contains("float k = UV.x * local * 0.050;") and code.contains("float swing = up * up * 0.0012 * local"), "N10 the shader bends a plant as this row reckons")
	var fs := FloraSet.new()
	for kind: String in ["reeds", "reed_clump"]:
		var a: Array = (fs.fine_levels(kind)[0] as Dictionary)["arrays"]
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var root_at: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var heads := PackedInt32Array()
		var green := PackedInt32Array()
		for i in v.size():
			if c[i].r > c[i].g:
				heads.append(i)
			elif v[i].y > 0.5:
				green.append(i)
		var pairs: Array[Vector2i] = []                  # a head's vertex and the nearest of its own stalk, where they touch
		for h in heads:
			var best := -1
			var near := 0.016
			for g in green:
				if root_at[g] == root_at[h] and v[g].distance_to(v[h]) < near:
					near = v[g].distance_to(v[h])
					best = g
			if best >= 0:
				pairs.append(Vector2i(h, best))
		for planted: bool in [false, true]:
			var worst := 0.0
			for wind: float in [0.8, 1.6, 2.8]:
				for t in 12:
					for pr: Vector2i in pairs:
						var gap := (_blown(v[pr.x], 0.0 if planted else uv[pr.x].x, root_at[pr.x], wind, float(t) * 0.37) - _blown(v[pr.y], uv[pr.y].x, root_at[pr.y], wind, float(t) * 0.37)).length()
						worst = maxf(worst, gap)
			var what := "%s: %d places where a head sits on its stalk, at most %.1f cm apart at three strengths of wind" % [kind, pairs.size(), worst * 100.0]
			_ok(pairs.size() >= 12 and (worst > 0.04 if planted else worst < 0.02), ("N10 planted, heads that do not bend, " if planted else "N10 ") + what)


## Where the wind (along x) puts a vertex of a plant that stands at the origin: nature_tree.gdshader's vertex(), at its fullest gust.
static func _blown(p: Vector3, amount: float, foot: Vector2, wind: float, t: float) -> Vector3:
	var local := wind * 1.4
	p.x += p.y * p.y * 0.0012 * local * (0.55 + 0.45 * sin(t * 0.9))
	if amount > 0.001:
		var lp := foot.x * 2.3 + foot.y * 1.9
		var flut := sin(t * 2.4 + lp) * 0.6 + sin(t * 5.3 + lp * 2.1) * 0.4
		var k := amount * local * 0.050
		p += Vector3((0.35 + 0.65 * flut) * k, k * 0.55 * sin(t * 3.1 + lp), 0.6 * sin(t * 1.9 + lp * 1.3) * k)
	return p


## Every side of a limb is there and faces out from its middle, however little it tapers.
func _limbs() -> void:
	var worst := 1.0
	var least := 99
	for r1: float in [0.10, 0.099, 0.06]:
		var m := preload("res://world/nature/fine_mesh.gd").new()
		m.set_groups({"bark": ["#806040"]})
		m.limb(PackedVector3Array([Vector3.ZERO, Vector3(0.0, 0.0, 1.0)]), PackedFloat32Array([0.10, r1]), "bark", 6)
		least = mini(least, int(float(m.v.size()) / 6.0))
		for i in m.v.size():
			var out := Vector3(m.v[i].x, m.v[i].y, 0.0).normalized()
			worst = minf(worst, m.n[i].normalized().dot(out))
	_ok(least == 6 and worst > 0.7, "N11 a limb has all its sides (%d of 6) and each faces outward (worst %.2f), tapered or not" % [least, worst])


## N15: a block of ice is closed: its skin's outward normals, each by its area, sum to nothing sideways.
## `turn` some of them round and it is red. A pressure ridge goes deep enough to stand on a hillside.
func _ice() -> void:
	var fs := FloraSet.new()
	for v: String in ["serac", "serac_low", "serac_tall", "ice_ridge"]:
		var arr: Array = (fs.fine_levels(v)[0] as Dictionary)["arrays"]
		var off := _open_by(arr, 0)
		_ok(off < 0.005, "N15 %s: its normals all look out (%.4f of its skin left over)" % [v, off])
		_ok(_open_by(arr, 9) > 0.04, "N15 ... one in nine turned round, the check is red (%.4f)" % _open_by(arr, 9))
		if v == "ice_ridge":
			var low := 0.0
			for p: Vector3 in arr[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				low = minf(low, p.y)
			_ok(low < -0.75, "N15 the ridge's slabs go %.2f m into the ground" % -low)


func _open_by(arr: Array, turn: int) -> float:
	var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var kinds: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var ii: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var left := Vector3.ZERO
	var skin := 0.0
	for t in range(0, ii.size(), 3):
		if kinds[ii[t]].y < 1.5:
			continue                                          # the drift, an open sheet
		var area := (vv[ii[t + 1]] - vv[ii[t]]).cross(vv[ii[t + 2]] - vv[ii[t]]).length() * 0.5
		var n := nn[ii[t]]
		var k := t / 3
		left += n * area * (-1.0 if turn > 0 and k % turn == 0 and n.x > 0.0 else 1.0)
		skin += area
	return Vector2(left.x, left.z).length() / maxf(skin, 0.001)


func _clear_view() -> void:
	var Fine := Bank.Fine
	var lens := Vector3(0.0, 3.4, 4.0)
	var feet: Array[Vector3] = [Vector3(0.0, 1.5, 0.0)]          # his head
	var chest := Vector3(0.0, 1.1, 0.0)
	var side := Vector3(1.5, 0.0, 0.0)
	_ok(Fine.cleared(lens.lerp(chest, 0.5), lens, feet) == 1.0 and Fine.cleared(lens.lerp(chest, 0.5) + side, lens, feet) == 0.0, "N10 a leaf between the lens and his chest is gone, one 1.5 m beside the line is whole")
	_ok(Fine.cleared(chest + Vector3(0.0, 0.2, -1.0), lens, feet) == 0.0, "N10 a leaf behind him is whole")
	_ok(Fine.cleared(Vector3(0.3, 0.5, 0.35), lens, feet) == 1.0 and Fine.cleared(Vector3(-0.3, 1.6, 0.35), lens, feet) == 1.0, "N10 none hangs before his knees or his face")
	_ok(Fine.cleared(lens + Vector3(0.5, 0.0, 0.3), lens, feet) == 1.0 and Fine.cleared(lens + Vector3(0.0, 0.0, 1.8), lens, feet) == 0.0, "N10 no leaf within 0.9 m of the lens, all beyond 1.7 m")
	_ok(Fine.cleared(chest + Vector3(0.0, 0.6, -1.7), chest + Vector3(0.0, 0.6, 0.0), feet) == 0.0, "N10 through his own eyes only the leaves before the lens give way")
	var code := (load("res://shaders/nature_tree.gdshader") as Shader).code
	_ok(code.contains("clear_line = vec2(%s, %s)" % [snappedf(Fine.CLEAR_LINE.x, 0.01), snappedf(Fine.CLEAR_LINE.y, 0.01)]) and code.contains("clear_lens = vec2(%s, %s)" % [snappedf(Fine.CLEAR_LENS.x, 0.01), snappedf(Fine.CLEAR_LENS.y, 0.01)])
		and code.contains("if (!IN_SHADOW_PASS && leafy > 0.5)") and not code.contains("discard;"), "N10 the shader has the same numbers and leaves the shade whole")


## Enchanted ground a square kilometre, over ten worlds, by `mood`; and what the lists let grow where.
func _own_lands() -> void:
	var share := func(mood: Callable) -> float:
		var n := 0
		for w in 10:
			var nd := NatureDesign.new(w + 1)
			for j in 100:
				for i in 100:
					n += 1 if float(mood.call(nd, -1000.0 + i * 20.0, -1000.0 + j * 20.0)) > 0.5 else 0
		return float(n) / 100000.0
	var now: float = share.call(func(nd: NatureDesign, x: float, z: float) -> float: return nd.mood(x, z).x)
	var before: float = share.call(func(nd: NatureDesign, x: float, z: float) -> float:
		return smoothstep(0.735, 0.80, nd._vn(x * 0.0082 + 71.0, z * 0.0082 - 27.0, 8901) * 0.86 + nd._vn(x * 0.05, z * 0.05, 8903) * 0.14))
	_ok(now > 0.001 and now < 0.02, "N12 enchanted patches lie on %.2f %% of a country (one in a great while, and there are some)" % (now * 100.0))
	_ok(before > 0.03, "N12 ... as they lay before, on %.2f %%, the check is red" % (before * 100.0))
	var data: Dictionary = ThemeData.load_json(GroundCarpet.REL)
	var def: Dictionary = data["default"]
	var meadow := ["poppy", "cornflower", "buttercup", "cowslip", "foxglove"]
	var strangers := func(with_else: bool) -> Array:
		var out: Array = []
		for id: String in data["biomes"]:
			var own: Dictionary = (data["biomes"][id] as Dictionary).duplicate()
			if not own.has("else"):
				continue
			if not with_else:
				own.erase("else")
			var hb := GroundCarpet._prepare(def, own)
			for hab: String in ["lush", "dry", "verge"]:
				if own.has(hab):
					continue
				for e: Array in hb[hab]:
					if meadow.has(e[0]) and not (own.get("open", {}) as Dictionary).has(e[0]):
						out.append("%s %s %s" % [id, hab, e[0]])
		return out
	_ok((strangers.call(true) as Array).is_empty(), "N12 no meadow flower in the wet, dry and trodden ground of a land that has no meadow: %s" % [strangers.call(true)])
	_ok((strangers.call(false) as Array).size() > 10, "N12 ... without `else` the check finds %d" % (strangers.call(false) as Array).size())
	var glows: Array = []
	for id2: String in data["biomes"]:
		for hab2: String in data["biomes"][id2]:
			var row: Variant = data["biomes"][id2][hab2]
			if row is Dictionary and (row as Dictionary).has("caps_glow") and not glows.has(id2):
				glows.append(id2)
	glows.sort()
	_ok(glows == ["deepwood", "fungal_forest", "witchwood"], "N12 glowing caps grow in %s only" % [glows])
	# What only one land has: at least three small plants, one of them in the far ground's tint.
	var homes := {}
	for id3: String in data["biomes"]:
		for hab3: String in data["biomes"][id3]:
			if hab3 == "grass" or hab3 == "air" or not (data["biomes"][id3][hab3] is Dictionary):
				continue
			for k3: String in data["biomes"][id3][hab3]:
				if not homes.has(k3):
					homes[k3] = {}
				homes[k3][id3] = true
	var poor := func(lands: Array) -> Array:
		var out2: Array = []
		for id4: String in lands:
			var own4 := homes.keys().filter(func(k: String) -> bool: return (homes[k] as Dictionary).size() == 1 and (homes[k] as Dictionary).has(id4))
			if own4.size() < 3 or not own4.any(func(k: String) -> bool: return (data["far"] as Dictionary).has(k)):
				out2.append("%s %s" % [id4, own4])
		return out2
	var asked := ["temperate_meadow", "mixed_forest", "deepwood", "lakeland", "birch_hills", "taiga", "pine_upland", "highland_moor", "chalk_downs", "alpine", "jungle", "olive_terraces", "blighted_land", "blossom_vale", "glacier", "crystal_barrens", "obsidian_fields", "fungal_forest", "witchwood",
		"fen", "steppe", "savanna", "desert_dunes", "badlands", "redrock_canyon", "ashlands", "laurel_forest", "cactus_scrub", "oasis", "skyshard_reach", "karst", "tundra", "necropolis_plain", "warscar"]
	_ok((poor.call(asked) as Array).is_empty(), "N13 %d lands have three small plants of their own each, one seen from afar: %s" % [asked.size(), poor.call(asked)])
	for id5: String in ["mangrove", "archipelago"]:
		(homes.get("cowberry", {}) as Dictionary)[id5] = true
	_ok((poor.call(asked) as Array).size() == 1, "N13 ... with the cowberry in other lands too the check names %s" % [poor.call(asked)])


## A burial plain's plants follow its graves (burial_ground.gd).
func _graves() -> void:
	var f := {"way": {"pts": PackedVector2Array([Vector2(0, 0), Vector2(0, 50)]), "width": 4.0}, "rows": [{"pos": Vector2(12, 25), "dir": Vector2(0, 1), "length": 20.0}],
		"barrows": [{"pos": Vector2(-20, 25), "r": 5.0, "h": 2.0}]}
	_ok(Burial.at([f], Vector2(1.0, 20.0)).x < 0.0 and is_equal_approx(Burial.at([f], Vector2(5.0, 20.0)).x, 3.0), "N14 metres from the way's edge, negative on it")
	_ok(Burial.at([f], Vector2(12.0, 30.0)).y > 0.99 and Burial.at([f], Vector2(12.0, 40.0)).y == 0.0, "N14 the row is where its graves are and ends where they end")
	_ok(Burial.at([f], Vector2(-14.0, 25.0)).y > 0.3 and Burial.at([f], Vector2(-20.0, 25.0)).y == 0.0, "N14 flowers at a barrow's foot, none on its top")
	_ok(Burial.bars_tree([f], Vector2(5.0, 20.0)) and Burial.bars_tree([f], Vector2(12.0, 25.0)) and not Burial.bars_tree([f], Vector2(8.0, 25.0)) and not Burial.bars_tree([], Vector2(0.0, 20.0)),
		"N14 no tree within a rider's reach of the way or on a grave, and room for one between")


func _riders_way() -> void:
	for k: String in ["root_arch", "thorn_arch", "rock_arch"]:
		var worst := 99.0
		for key in 12:
			for s: Array in Pieces.make(k, 100 + key)["solids"]:
				var c: Vector3 = s[0]
				var h: Vector3 = (s[1] as Vector3) * 0.5
				if absf(c.z) - h.z < 2.0 and c.y - h.y < 3.0:         # what spans the way higher than a rider is a roof
					worst = minf(worst, absf(c.x) - h.x)
		_ok(worst >= 1.5, "N2 %s: the way through is %.2f m wide or more" % [k, worst * 2.0])
	var fs := FloraSet.new()
	var bad: Array = []
	for v: String in fs.variants.keys() + Bank.TREES:
		var spec: Dictionary = fs.variants.get(v, Bank.fine_spec(v))
		if not bool(spec.get("tree", false)) or not bool(spec.get("clear", true)):
			continue
		var a: Array = fs.fine_levels(v)[0]["arrays"]
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var us: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var low := INF
		for i in vs.size():
			if us[i].y > 0.5 and us[i].y < 1.5:
				low = minf(low, vs[i].y * Bank.TREE_SCALE * 0.8)
		if low < 1.75:
			bad.append("%s %.2f" % [v, low])
	_ok(bad.is_empty(), "N2 no leaf of the smallest tree of any kind hangs lower than 1.75 m: %s" % [bad])


func _places(rg: RegionPager) -> void:
	var d := rg.design
	var all := rg.places.items_in(Rect2(-d.half, -d.half, d.half * 2.0, d.half * 2.0))
	var kinds := {}
	var bad: Array = []
	for it: Dictionary in all:
		kinds[it["kind"]] = int(kinds.get(it["kind"], 0)) + 1
		var p: Vector2 = it["pos"]
		var rad := float(it["radius"])
		if d._query_road_info(p.x, p.y).x < rad or d._query_river_info(p.x, p.y).x < rad:
			bad.append("%s at %s" % [it["kind"], p])
	_ok(bad.is_empty(), "N4 %d set pieces of %d kinds, none on a road or in water: %s %s" % [all.size(), kinds.size(), kinds, bad])
	var dull := 0
	var spans := 0
	var z := -d.half + 100.0
	while z < d.half - 1000.0:
		var x := -d.half + 100.0
		while x < d.half - 1000.0:
			var here := {}
			for it2: Dictionary in rg.places.items_in(Rect2(x, z, 1000.0, 1000.0)):
				here[it2["kind"]] = true
			spans += 1
			dull += 1 if here.size() < 12 else 0
			x += 350.0
		z += 350.0
	_ok(dull == 0, "N4 every square kilometre holds 12 kinds or more (%d squares, %d with fewer)" % [spans, dull])


## N16: a stream's bank in a wood is a green bank: at least three times the tufts it had as shut forest floor, long grass where it is steep,
## stones at the waterline, and none of its own plants under deep water. Planted: with the rule off (GroundCarpet.by_banks) none of it.
func _banks(vw: ValleyWorld, rg: RegionPager) -> void:
	var cp := GroundCarpet.new()
	cp.setup(vw.overworld, rg, rg.seed_val, "", 1.0)
	var f: VoxelTerrainField = vw.landscape.voxel_field
	var cells: Array[Vector2i] = []
	for cj in range(-120, 120):
		for ci in range(-120, 120):
			var x := float(ci) * 2.0 + 1.0
			var z := float(cj) * 2.0 + 1.0
			var river := f.river_edge_at(x, z)
			if river > 1.0 and river < 4.0 and f.cell_m(int(floor((x - f.x0) * 4.0)), int(floor((z - f.z0) * 4.0))) >> 2 == VoxelTerrainField.Mat.FOREST and not cells.has(Vector2i(floori(ci / 4.0), floori(cj / 4.0))):
				cells.append(Vector2i(floori(ci / 4.0), floori(cj / 4.0)))
	var tufts := [0, 0]
	var own := [{}, {}]
	var drowned := 0
	for by: int in 2:
		GroundCarpet.by_banks = by == 1
		for c: Vector2i in cells.slice(0, 40):
			for ring: String in ["near", "mid"]:
				var got := cp.cell_plants(ring, c, f, true, 1.0)
				for k: String in got:
					var buf: PackedFloat32Array = got[k]
					for q in range(0, buf.size(), 16):
						if f.river_edge_at(buf[q + 3], buf[q + 11]) > 4.0:
							continue
						if k == "grass" or k == "tall":
							tufts[by] += 1
						elif k.begins_with("bank_"):
							(own[by] as Dictionary)[k] = int((own[by] as Dictionary).get(k, 0)) + 1
							drowned += 1 if cp._water_over(f, true, buf[q + 3], buf[q + 11], buf[q + 7]) > 0.35 else 0
	GroundCarpet.by_banks = true
	cp.free()
	_ok(cells.size() >= 8 and tufts[1] > tufts[0] * 3, "N16 a stream's bank in the wood is green: %d tufts on %d cells, %d as shut forest floor" % [tufts[1], mini(cells.size(), 40), tufts[0]])
	_ok(int((own[1] as Dictionary).get("bank_grass", 0)) > 20 and int((own[1] as Dictionary).get("bank_stones", 0)) > 3 and drowned == 0, "N16 what a bank bears of its own: %s, %d under deep water" % [own[1], drowned])
	_ok((own[0] as Dictionary).is_empty(), "N16 ... and with the rule off nothing of it: %s" % [own[0]])


func _country(vw: ValleyWorld, rg: RegionPager) -> void:
	var d := rg.design
	var nd := NatureDesign.new(d.seed_val)
	# The most wooded block of the open pages.
	var best := Rect2()
	var bw := -1.0
	for p: Vector2i in rg.open_pages:
		for bz in RegionGrid.BLOCKS:
			for bx in RegionGrid.BLOCKS:
				var r := RegionGrid.block_rect(p, Vector2i(bx, bz))
				var w := d.woods(r.get_center().x, r.get_center().y)
				if w > bw and d.water_at(r.get_center().x, r.get_center().y) < -900.0:
					bw = w
					best = r
	var pid := RegionGrid.page_at(best.get_center().x, best.get_center().y)
	var f := RegionPageField.new()
	f.setup_page(d, pid, rg.seed_val, rg.use_native)
	f.serial = false
	f.build_page()
	var gen := VoxelOverworld.new()
	gen.setup_page(d, f, vw.overworld, rg.seed_val + pid.x * 7919 + pid.y * 104729)
	gen.keep_clear = rg.places.keep_clear(best)
	var buckets := {}
	gen.scatter_flora(buckets, best)
	gen.free()
	var trees: Array[Vector2] = []
	var on_path := 0
	var on_floor := 0
	var kinds := {}
	for key: String in buckets:
		var v := key.get_slice("|", 2)
		var tree := vw.overworld.bank.is_tree(v)
		for xf: Transform3D in buckets[key]:
			var at := Vector2(xf.origin.x, xf.origin.z)
			if tree:
				trees.append(at)
				kinds[v] = int(kinds.get(v, 0)) + 1
			if nd.path_dist(at.x, at.y) < NatureDesign.PATH_HALF - 0.05:
				on_path += 1
			if tree and nd.glade_edge(at.x, at.y) <= 0.0:
				on_floor += 1
	var close := 0
	for i in trees.size():
		for j in range(i + 1, trees.size()):
			if trees[i].distance_to(trees[j]) < 2.1:
				close += 1
	_ok(trees.size() > 60 and on_path == 0 and on_floor == 0, "N3 the thickest wood (block %s, woods %.2f): %d trees of %d kinds %s, %d plants on a path, %d trees on a glade's floor" % [
		best.position, bw, trees.size(), kinds.size(), kinds, on_path, on_floor])
	_ok(close * 25 < trees.size(), "N3 trees stand apart (%d pairs nearer than 2.1 m)" % close)
	var way := 0
	for i in 64:
		for j in 64:
			if nd.path_dist(best.position.x + float(i) * 2.0, best.position.y + float(j) * 2.0) < NatureDesign.PATH_HALF:
				way += 1
	_ok(way > 8, "N3 deer paths cross that block (%.1f%% of it)" % (float(way) / 40.96))
	var cp := GroundCarpet.new()
	cp.setup(vw.overworld, rg, rg.seed_val, String(vw.biome_id), 1.0)
	var bad_road := 0
	var on_road := {}
	var bad_air := 0
	var bad_keep := 0
	var n := 0
	var us := 0
	var cells := 0
	var by := {}
	var ko: Array = RegionSites.keep_outs(d.sites, best)
	for ring: String in GroundCarpet.RINGS:
		for cz in 16:
			for cx in 16:
				var c := Vector2i(int(floor(best.position.x / GroundCarpet.CELL)) + cx, int(floor(best.position.y / GroundCarpet.CELL)) + cz)
				var t0 := Time.get_ticks_usec()
				var out := cp.cell_plants(ring, c, f, false, 1.0)
				us += Time.get_ticks_usec() - t0
				cells += 1
				for kind: String in out:
					var b: PackedFloat32Array = out[kind]
					by[kind] = int(by.get(kind, 0)) + b.size() / GroundCarpet.STRIDE
					if kind.begins_with("fly_"):
						continue
					for o in range(0, b.size(), GroundCarpet.STRIDE):
						n += 1
						var x := b[o + 3]
						var z := b[o + 11]
						if f.road_edge_at(x, z) < 0.24 and not (VERGE_KINDS.any(func(vk: String) -> bool: return kind.begins_with(vk)) and f.mat_at(x, z) == VoxelTerrainField.Mat.VERGE):
							bad_road += 1
							var bk := "%s on mat %d" % [kind, f.mat_at(x, z)]
							on_road[bk] = int(on_road.get(bk, 0)) + 1
						# (A foot on a cell's very edge may read as the next cell's once stored in 32 bits: a few in ten thousand.)
						if absf(b[o + 7] + 0.012 - f.surface_at(x, z)) > 0.30:
							bad_air += 1
						for rc: Rect2 in ko[0]:
							if rc.has_point(Vector2(x, z)):
								bad_keep += 1
	_ok(n > 5000 and bad_road == 0 and bad_air * 5000 < n and bad_keep == 0, "N5 %d plants on the block: %d on a road %s, %d off the ground, %d in a keep-out" % [n, bad_road, on_road, bad_air, bad_keep])
	print("     by kind: ", by)
	print("     N6 a cell takes %.2f ms on average" % (float(us) / 1000.0 / float(cells)))
	var c0 := Vector2i(int(floor(best.get_center().x / GroundCarpet.CELL)), int(floor(best.get_center().y / GroundCarpet.CELL)))
	var counts: Array = []
	for k: float in [0.35, 1.0, 1.75]:
		var m := 0
		for cz2 in 4:
			for cx2 in 4:
				for ring2: String in GroundCarpet.RINGS:
					var o2 := cp.cell_plants(ring2, c0 + Vector2i(cx2, cz2), f, false, k)
					for kind2: String in o2:
						m += (o2[kind2] as PackedFloat32Array).size() / GroundCarpet.STRIDE
		counts.append(m)
	_ok(int(counts[0]) * 2 < int(counts[1]) and int(counts[1]) * 1.4 < int(counts[2]), "N5 density 0.35, 1, 1.75: %s plants on the same 32 m" % [counts])
	_ok(cp.cell_plants("near", c0, f, false, 1.0) == cp.cell_plants("near", c0, f, false, 1.0), "N5 a cell twice is the same")
	_own_ground(cp, f, c0)
	# N5b: home's own cells grow on a worker, as the game grows them: a node may not be asked there (24 Dec: a meta read on the worker
	# failed for every cell and no grass came up at home; nothing without a display ever grows them).
	var home_list: Array = []
	for hx in 6:
		for hz in 6:
			home_list.append(["near", Vector2i(int(130.0 / GroundCarpet.CELL) + hx * 3, int(-150.0 / GroundCarpet.CELL) + hz * 3), vw.overworld.field, true, []])
	vw.overworld.set_meta(&"grass_to", {Vector3(130.0, -150.0, 12.0): 2.2})
	cp._grass_to = vw.overworld.get_meta(&"grass_to")
	var by_worker: Array = []
	WorkerThreadPool.wait_for_task_completion(WorkerThreadPool.add_task(cp._cells_job.bind(home_list, by_worker, 1.0)))
	var by_main: Array = []
	cp._cells_job(home_list, by_main, 1.0)
	var grown := by_worker.filter(func(o: Variant) -> bool: return o is Dictionary and not (o as Dictionary).is_empty()).size()
	_ok(grown > 4 and by_worker == by_main, "N5b home's grass comes up on a worker as on the main thread (%d of %d cells grown)" % [grown, home_list.size()])
	_far_flowers(cp, f)
	cp.free()


## N17: nothing grows through the mountain's loose stones, and close about them it does.
func _off_stones() -> void:
	var cell := {}
	for q in 400:
		GroundCarpet._put(cell, "grass", float(q % 20) * 0.4, 1.0, float(q / 20) * 0.4, 0.0, 1.0, 1.0, Color.WHITE, 0.5)
	var stones := [Vector3(3.0, 4.0, 1.2), Vector3(6.5, 1.0, 0.5)]
	var inside := func(plants: Dictionary, k: float) -> int:
		var n := 0
		var buf: PackedFloat32Array = plants["grass"]
		for o in range(0, buf.size(), GroundCarpet.STRIDE):
			for s: Vector3 in stones:
				n += int(Vector2(buf[o + 3] - s.x, buf[o + 11] - s.y).length() < s.z * k)
		return n
	var got := GroundCarpet.off_stones(cell, stones)
	_ok(inside.call(got, 0.84) == 0 and inside.call(got, 1.35) > 5, "N17 no blade in a loose stone, %d close about its foot" % inside.call(got, 1.35))
	_ok(inside.call(GroundCarpet.off_stones(cell, []), 0.84) > 20, "N17 ... and where the stones are not told of the check is red (%d in them)" % inside.call(cell, 0.84))
	_ok(GroundCarpet.off_stones(cell, []) == cell, "N17 a cell without stones is as it was")


## N11: the flowers in the far ground's tint (BloomMap) lie where the plants themselves would stand: over the open cells of the page the
## picture's thickness goes with the count of flowers. Read some 40 m beside its place, it does not.
func _far_flowers(cp: GroundCarpet, f: VoxelTerrainField) -> void:
	for i in 6000:
		if cp.bloom.ready():
			break
		OS.delay_msec(20)
	_ok(cp.bloom.ready(), "N11 the picture of the far flowers stands (%d x %d, %.0f ms on its worker)" % [cp.bloom.size, cp.bloom.size, cp.bloom.ms])
	var far: Dictionary = cp._data["far"]
	var grown: PackedFloat32Array = []
	var here: PackedFloat32Array = []
	var beside: PackedFloat32Array = []
	for j in range(1, 60, 2):
		for i in range(1, 60, 2):
			var o := Vector2(f.x0, f.z0) + Vector2(i, j) * GroundCarpet.CELL
			var mat := f.mat_at(o.x + 4.0, o.y + 4.0)
			var open := mat <= VoxelTerrainField.Mat.DRY
			for q in 9:
				open = open and f.mat_at(o.x + 1.0 + float(q % 3) * 3.0, o.y + 1.0 + float(q / 3) * 3.0) == mat
			if not open or f.road_edge_at(o.x + 4.0, o.y + 4.0) < 8.0:
				continue
			var out := cp.cell_plants("mid", Vector2i((o / GroundCarpet.CELL).floor()), f, false, 1.0)
			var n := 0.0
			for kind: String in out:
				if far.has(kind):
					n += float((out[kind] as PackedFloat32Array).size() / GroundCarpet.STRIDE) * float(far[kind][1])
			grown.append(n)
			here.append(_thick(cp.bloom, o, mat))
			beside.append(_thick(cp.bloom, o + Vector2(40.0, 24.0), mat))
	var k := _goes_with(grown, here)
	var k2 := _goes_with(grown, beside)
	_ok(grown.size() > 40 and k > 0.6, "N11 it is thick where the flowers grow (%.2f over %d open cells)" % [k, grown.size()])
	_ok(k2 < k * 0.6, "N11 ... and read beside its place it is not (%.2f)" % k2)


func _thick(b: BloomMap, o: Vector2, mat: int) -> float:
	return b.at(o.x + 2.0, o.y + 2.0, mat).a + b.at(o.x + 6.0, o.y + 2.0, mat).a + b.at(o.x + 2.0, o.y + 6.0, mat).a + b.at(o.x + 6.0, o.y + 6.0, mat).a


## Pearson's r.
func _goes_with(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var ma := 0.0
	var mb := 0.0
	for i in a.size():
		ma += a[i] / float(a.size())
		mb += b[i] / float(a.size())
	var ab := 0.0
	var aa := 0.0
	var bb := 0.0
	for i in a.size():
		ab += (a[i] - ma) * (b[i] - mb)
		aa += (a[i] - ma) * (a[i] - ma)
		bb += (b[i] - mb) * (b[i] - mb)
	return ab / maxf(sqrt(aa * bb), 0.000001)


## N7: a body set down a long way off is held until the plants round it are on show, for no longer than PLANTS_WAIT_S; where
## no lens looks nothing is waited for. N8: autumn comes by the calendar and only to those that turn.
func _arrivals_and_year(vw: ValleyWorld) -> void:
	var live := GroundCarpet.new()                       # this valley stands without its looks: its carpet is laid here
	live.setup(vw.overworld, vw.region, 1, "temperate_meadow", 1.0)
	vw.add_child(live)
	var home := Vector3(24.0, 0.0, 24.0)
	live.focus_fn = func() -> Array[Vector3]: return [home] as Array[Vector3]
	live.heads_fn = func() -> Array[Vector3]: return [home + Vector3(3, 1, 0)] as Array[Vector3]
	for i in 900:
		await process_frame
		if live.stands_at(home):
			break
	_ok(live.stands_at(home), "N7 the plants round the lens come to stand")
	_ok((vw.overworld.tree_material().get_shader_parameter(&"players") as Array)[0] == Vector4(27.0, 1.0, 24.0, 1.0), "N10 the trees know where his head is, not only where the lens is")
	var off := home + Vector3(150.0, 0.0, 0.0)
	_ok(live.stands_at(off), "N7 far from every lens nothing is waited for")
	live.focus_fn = func() -> Array[Vector3]: return [off] as Array[Vector3]
	_ok(not live.stands_at(off), "N7 a lens just carried 150 m has bare ground: an arrival there waits")
	var frames := 0
	while frames < 900 and not live.stands_at(off):
		await process_frame
		frames += 1
	_ok(live.stands_at(off), "N7 ... and is let go once they stand (%d frames)" % frames)
	_ok(GroundCarpet.year_of(0, 0.0) == Vector2(0, 1) and GroundCarpet.year_of(1, 0.5) == Vector2.ZERO and GroundCarpet.year_of(2, 0.5).x == 0.5 and GroundCarpet.year_of(3, 0.9).x > 1.5,
		"N8 spring is fresh, summer deep, autumn comes by its days, winter has its last leaves")
	var bank: RefCounted = vw.overworld.bank
	_ok((bank.call(&"autumn_of", "pine_a") as Color).a < 0.0 and (bank.call(&"autumn_of", "yew") as Color).a < 0.0 and (bank.call(&"autumn_of", "oak_a") as Color).a > (bank.call(&"autumn_of", "ash_tree") as Color).a,
		"N8 pine and yew keep their needles; an ash turns before an oak")


## Whether a collider hangs in the air: no lower one reaches up to it under at least half of it (a bole does not, a bush's body does).
static func _hangs(at: Vector3, size: Vector3, others: Array) -> bool:
	var bot := at.y - size.y * 0.5
	for o: Array in others:
		var p: Vector3 = o[0]
		var s: Vector3 = o[1]
		if p.y - s.y * 0.5 > bot - 0.05 or p.y + s.y * 0.5 < bot - 0.1:
			continue
		var w := minf(at.x + size.x * 0.5, p.x + s.x * 0.5) - maxf(at.x - size.x * 0.5, p.x - s.x * 0.5)
		var d := minf(at.z + size.z * 0.5, p.z + s.z * 0.5) - maxf(at.z - size.z * 0.5, p.z - s.z * 0.5)
		if w > 0.0 and d > 0.0 and w * d >= size.x * size.z * 0.5:
			return false
	return true


## N9: Belorgard's trees as a walker meets them, with its looks on. Every collider has a drawn plant that it belongs to; what stops a
## body at a tree is its bole, as wide as the bole is drawn, and never its leaves; no bole stands in a road, and none on the way
## from where a journey opens to the waystones.
func _belorgards_trees(country: bool) -> void:
	if country:
		var post := [Vector3(0, 1.3, 0), Vector3(0.6, 2.6, 0.6)]
		var bush := [Vector3(0.1, 0.4, 0), Vector3(2.2, 1.25, 2.3)]
		_ok(_hangs(Vector3(0, 3.0, 0), Vector3(3, 0.9, 3), [post]) and not _hangs(Vector3(0, 1.25, 0), Vector3(1.8, 0.5, 1.7), [bush]),
			"N9 the check knows a crown over its bole (hangs) from the top of a bush (stands on it)")
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": country, "build_visuals": true, "build_dungeon": false, "build_nav": false})
	var ov := vw.overworld
	var said := "N9 with the country " if country else "N9 without the country "
	_ok(vw.ground_carpet != null and vw.ground_carpet.heads_fn == vw.player_heads, said + "the carpet is told where the players' heads are, not only their lenses")
	var drawn := {}                                     # 4 m cell -> [[middle of a solid box of a drawn plant, as the plant stands; its kind]]
	for v: String in ov.field_nodes._cells:
		var own_boxes: Array = ov.bank.boxes_for(v)
		for ck: Vector2i in ov.field_nodes._cells[v]:
			for buf: PackedFloat32Array in ov.field_nodes._cells[v][ck]:
				for o in range(0, buf.size(), FloraField.STRIDE):
					for bx: Array in own_boxes:
						var m: Vector3 = bx[0]
						var p := Vector2(buf[o] * m.x + buf[o + 1] * m.y + buf[o + 2] * m.z + buf[o + 3], buf[o + 8] * m.x + buf[o + 9] * m.y + buf[o + 10] * m.z + buf[o + 11])
						var k := Vector2i((p / 4.0).floor())
						if not drawn.has(k):
							drawn[k] = []
						(drawn[k] as Array).append([p, v])
	var lost: Array = []
	var leafy: Array = []
	var solid := {}                                     # 4 m cell -> [[centre, size]] of every collider
	var fat: Array = []
	var in_road: Array = []
	var posts: Array = []
	var n := 0
	for b: StaticBody3D in ov.get_node(^"FloraCollision").get_children():
		for own: int in b.get_shape_owners():
			n += 1
			var xf := b.shape_owner_get_transform(own)
			var size := Bank.size_of(b.shape_owner_get_shape(own, 0))
			var c := Vector2(xf.origin.x, xf.origin.z)
			var near := INF
			var whose := ""
			for j in range(-1, 2):
				for i in range(-1, 2):
					for q: Array in drawn.get(Vector2i((c / 4.0).floor()) + Vector2i(i, j), []):
						var far_off := (q[0] as Vector2).distance_to(c)
						if far_off < near:
							near = far_off
							whose = q[1]
			if near > 0.1:
				lost.append("%s %.2f (%s)" % [c, near, whose])
			var bot := xf.origin.y - size.y * 0.5 - vw.ground_y_at(c.x, c.y)
			var sk := Vector2i((c / 4.0).floor())
			if not solid.has(sk):
				solid[sk] = []
			(solid[sk] as Array).append([xf.origin, size])
			if bot > 0.6 and bot < 2.9 and size.x > 0.2 and b.shape_owner_get_shape(own, 0) is BoxShape3D:      # (a prism is wood)
				leafy.append([xf.origin, size, bot, whose])
			if size.y > 2.0 and bot < 0.3:                # a bole's post
				posts.append([c, maxf(size.x, size.z) * 0.5])
				if maxf(size.x, size.z) > 2.6:
					fat.append("%s %.2f" % [c, maxf(size.x, size.z)])
				if ov.field.road_edge_at(c.x, c.y) < maxf(size.x, size.z) * 0.5 + 0.4:
					in_road.append("%s %.2f" % [c, ov.field.road_edge_at(c.x, c.y)])
	var kinds := 0
	for v2: String in ov.field_nodes._cells:
		kinds += 1 if ov.bank.is_tree(v2) else 0
	_ok(kinds > 12, said + "Belorgard's woods hold %d kinds of tree" % kinds)
	_ok(n > 200 and lost.is_empty(), said + "%d colliders of plants, each with its plant drawn there: %s" % [n, lost.slice(0, 5)])
	var hang: Array = []
	for l: Array in leafy:
		var by: Array = []
		for j in range(-1, 2):
			for i in range(-1, 2):
				by.append_array(solid.get(Vector2i((Vector2(l[0].x, l[0].z) / 4.0).floor()) + Vector2i(i, j), []))
		if _hangs(l[0], l[1], by):
			hang.append("%s (%.1f, %.1f) %.2f" % [l[3], l[0].x, l[0].z, l[2]])
	_ok(hang.is_empty(), said + "no leaves stop a body: %d crowns collide lower than 2.9 m with nothing solid under them, %d upper parts of bushes stand on their own lower ones %s" % [hang.size(), leafy.size() - hang.size(), hang.slice(0, 5)])
	_ok(posts.size() > 50 and fat.is_empty(), said + "%d boles, none wider than 2.6 m: %s" % [posts.size(), fat.slice(0, 5)])
	_ok(in_road.is_empty(), said + "no bole within 0.4 m of a road: %s" % [in_road.slice(0, 5)])
	var from := Vector2(vw.player_spawn.x, vw.player_spawn.z)
	var hit: Array = []
	for to: Vector2 in [Vector2(-13.6, 8.7), Vector2(-20.0, 8.5)]:      # the way west from the square, where the second audit stuck
		for post: Array in posts:
			var d := Geometry2D.get_closest_point_to_segment(post[0], from, to).distance_to(post[0])
			if d < float(post[1]) + 0.45 and to.distance_to(post[0]) > float(post[1]) + 0.45:
				hit.append("%s %.2f" % [post[0], d])
	print("     from the arrival %s: boles on the way west %s" % [from, hit])
	_ok(not posts.any(func(post: Array) -> bool: return (post[0] as Vector2).distance_to(Vector2(-13.6, 8.7)) < float(post[1]) + 0.45), said + "a body can stand at (-13.6, 8.7), beside the square's birch")
	vw.free()
