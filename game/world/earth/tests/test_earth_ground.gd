extends SceneTree
## Lane DG: the ground a hand can change, without a world round it. Strata and veins, the ledger and its save, the
## mesh and the collision of a dug plot against a brute-force reading of the cells. Each check has a planted fault.
##   godot --headless --path game --script res://world/earth/tests/test_earth_ground.gd

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const M := preload("res://world/grammar/voxel_terrain_mesher.gd")
var bad := 0
var n := 0


func ok(c: bool, what: String, got := "") -> void:
	n += 1
	if not c:
		bad += 1
	print("%s %s%s" % ["  ok  " if c else "  FAIL", what, "  [%s]" % got if got != "" else ""])


## A made-up page: rolling turf with a rock bank and steps, Belorgard's frame.
func field() -> VoxelTerrainField:
	var f := F.new()
	f.tiles_h.resize(64)
	f.tiles_m.resize(64)
	f.tiles_r.resize(64)
	for t in 64:
		var h := PackedInt32Array()
		var m := PackedByteArray()
		var r := PackedByteArray()
		h.resize(256 * 256)
		m.resize(256 * 256)
		r.resize(256 * 256)
		if t == 36 or t == 35 or t == 28 or t == 27:
			for j in 256:
				for i in 256:
					var gi := (t % 8) * 256 + i - 1024
					var gj := (t / 8) * 256 + j - 1024
					h[j * 256 + i] = 20 + int(3.0 * sin(float(gi) * 0.05)) + (6 if gj > 40 else 0) + (gi >> 5) % 2
					m[j * 256 + i] = (F.Mat.ROCK if gj > 40 else F.Mat.MEADOW) * 4 + ((gi * 7 + gj * 3) & 3)
		f.tiles_h[t] = h
		f.tiles_m[t] = m
		f.tiles_r[t] = r
	return f


func ledger(f: VoxelTerrainField, s := 7) -> EarthLedger:
	var l := EarthLedger.new()
	l.seed_val = s
	l.field_fn = func(_x: float, _z: float) -> VoxelTerrainField: return f
	return l


func _init() -> void:
	EarthMesher.ensure_tables()
	var f := field()
	_strata(f)
	_lodes(f)
	_save(f)
	_mesh(f)
	_physics(f)


func _strata(f: VoxelTerrainField) -> void:
	print("strata and veins")
	var l := ledger(f)
	var top := l.base_top(10, 10)
	ok(l.natural(Vector3i(10, top, 10)) == EarthStrata.AIR and l.natural(Vector3i(10, top - 1, 10)) == EarthStrata.TURF, "turf under the air")
	ok(l.natural(Vector3i(10, top - 3, 10)) == EarthStrata.EARTH and l.natural(Vector3i(10, top - 14, 10)) >= EarthStrata.STONE, "earth, and stone below it")
	var ore := {}
	var total := 0
	for y in range(-40, 0):
		for z in 48:
			for x in 48:
				var m := EarthStrata.natural(x, y, z, 24, F.Mat.MEADOW, 7)
				if m >= EarthStrata.STONE:
					total += 1
					if EarthStrata.is_ore(m):
						ore[Vector3i(x, y, z)] = m
	var share := float(ore.size()) / float(total)
	ok(share > 0.004 and share < 0.06, "ore is scarce, and there is some", "%.2f %% of the stone" % (share * 100.0))
	# A vein is a line one can follow: from most ore cells one can go on, ore to ore, for metres.
	var seen := {}
	var best := 0
	var in_long := 0
	for c0: Vector3i in ore:
		if seen.has(c0):
			continue
		var q: Array[Vector3i] = [c0]
		seen[c0] = true
		var i := 0
		while i < q.size():
			for d in 27:
				var c := q[i] + Vector3i(d % 3 - 1, (d / 3) % 3 - 1, d / 9 - 1)
				if ore.has(c) and not seen.has(c):
					seen[c] = true
					q.append(c)
			i += 1
		best = maxi(best, q.size())
		if q.size() >= 24:
			in_long += q.size()
	ok(float(in_long) / float(maxi(ore.size(), 1)) > 0.8, "ore lies in seams that can be followed", "%d %% of it in seams of 24 cells or more, longest %d" % [100 * in_long / maxi(ore.size(), 1), best])
	var scattered := 0                          # planted: the same share strewn at random is no seam
	for c: Vector3i in ore:
		var p := Vector3i(EarthStrata.hash3(c.x, c.y, c.z, 1) * 48.0, EarthStrata.hash3(c.x, c.y, c.z, 2) * 40.0, EarthStrata.hash3(c.x, c.y, c.z, 3) * 48.0)
		for d in 6:
			if ore.has(p + EarthMesher.DIRS[d]):
				scattered += 1
	ok(float(scattered) / float(ore.size()) < 1.0, "  planted: strewn ore has no neighbours", "%.2f a cell" % (float(scattered) / float(ore.size())))


## A lode in the rock bank and one in the turf beside it.
func _lode(f: VoxelTerrainField, s := 7) -> EarthLode:
	var row := {"half_long": 18, "half_deep": 12, "half_thick": 1.4, "sheets": 2, "gap": 6.0}
	return EarthLode.make("a", EarthStrata.ORE_RED, Vector3(34.0, float(ledger(f).base_top(34, 20)) - 4.0, 20.0), 30.0, 70.0, row, s)


func _lodes(f: VoxelTerrainField) -> void:
	print("ore bodies")
	var a := _lode(f)
	var cells := {}
	for z in range(-10, 52):
		for y in range(-20, 50):
			for x in range(0, 70):
				if a.at(x, y, z) == 2:
					cells[Vector3i(x, y, z)] = true
	ok(absf(float(cells.size()) / a.holds() - 1.0) < 0.35, "a lode holds about what its measures say", "%d cells, %.0f said" % [cells.size(), a.holds()])
	var out_of := 0
	for c: Vector3i in cells:
		out_of += int(not a.plots().has(EarthLedger.plot_of(c.x, c.z)))
	ok(out_of == 0 and cells.size() > 200, "and all of it in the plots it names")
	var same := 0
	var other := 0
	var b := _lode(f)
	var d := _lode(f, 8)
	for c: Vector3i in cells:
		same += int(b.at(c.x, c.y, c.z) == 2)
		other += int(d.at(c.x, c.y, c.z) == 2)
	ok(same == cells.size(), "the same seed lays the same seam", "%d of %d" % [same, cells.size()])
	ok(other < cells.size() * 9 / 10, "  planted: another seed does not", "%d of %d" % [other, cells.size()])
	var l := ledger(f)
	l.set_lodes([a] as Array[EarthLode])
	var bare := 0
	for col: Vector2i in l.outcrop:
		bare += int(l.material(Vector3i(col.x, l.base_top(col.x, col.y) - 1, col.y)) == EarthStrata.ORE_RED)
	ok(bare >= 12 and l.outcrop.size() > bare, "it comes to the day, ore and stained stone", "%d columns, %d of ore" % [l.outcrop.size(), bare])
	# Drawn by its cells, on the floor as nature made it.
	var p := Vector2i(1, 0)
	var c1: Dictionary = EarthMesher.cut(M.build_tile(f, 36), {p: true})["plots"]
	var plain := ledger(f)
	var r0 := EarthMesher.patch(plain.plot_copy(p), c1[p], true)
	var r1 := EarthMesher.patch(l.plot_copy(p), c1[p], true)
	ok(r0["tris"] == r1["tris"], "a bare seam changes no floor", "%d triangles" % ((r1["tris"] as PackedVector3Array).size() / 3))
	var d0 := _drawn(r0["arrays"], p)
	var d1 := _drawn(r1["arrays"], p)
	ok(d0 == d1, "every face is still drawn once", "%d and %d" % [d0.size(), d1.size()])
	var red0 := _reds(r0["arrays"])
	var red1 := _reds(r1["arrays"])
	ok(red1 > red0 + 10, "and the stripe can be seen on the untouched ground", "%d red faces, %d without it" % [red1, red0])
	var blind := l.plot_copy(p)
	blind.o.fill(0)
	ok(_reds(EarthMesher.patch(blind, c1[p], true)["arrays"]) == red0, "  planted: a mesher told of no outcrop draws grass over it")
	# Its floor in parts: nothing lost, and one more cell gone changes few of them.
	var whole: PackedVector3Array = r1["tris"]
	var pa := EarthMesher.parts(whole, p, 4)
	var sum := 0
	for bag: PackedVector3Array in pa:
		sum += bag.size()
	l.set_cell(Vector3i(40, l.base_top(40, 9) - 1, 9), 0)
	var pb := EarthMesher.parts(EarthMesher.patch(l.plot_copy(p), c1[p], true)["tris"], p, 4)
	var changed := 0
	for k in 16:
		changed += int(pa[k] != pb[k])
	ok(sum == whole.size() and changed >= 1 and changed <= 4, "a floor in sixteen parts is the whole floor, and a stroke changes few of them", "%d of 16" % changed)
	var kept := l.plot_copy(p)
	l.live.clear()
	var anew := l.plot_copy(p)
	ok(kept.e == anew.e and kept.t == anew.t, "the copy kept up to date is the copy read anew", "%d cells" % kept.e.size())
	l.live[p].e.clear()
	ok(l.plot_copy(p).e != anew.e, "  planted: one that missed the stroke is told apart")
	l.live.clear()
	l.set_cell(Vector3i(40, l.base_top(40, 9) - 1, 9), l.natural(Vector3i(40, l.base_top(40, 9) - 1, 9)))
	# Dug, saved, read back: the dug ore is gone and the rest is where it was.
	var n0 := 0
	for c: Vector3i in cells:
		n0 += int(l.material(c) == EarthStrata.ORE_RED)
	var took := 0
	for c: Vector3i in cells:
		if took < 40 and l.solid(c):
			took += int(l.set_cell(c, 0))
	var l2 := ledger(f)
	l2.set_lodes([_lode(f)] as Array[EarthLode])
	var err := l2.from_dict(JSON.parse_string(JSON.stringify(l.to_dict())))
	var n2 := 0
	for c: Vector3i in cells:
		n2 += int(l2.material(c) == EarthStrata.ORE_RED)
	ok(err == "" and took == 40 and n2 == n0 - 40, "a seam shrinks by what was dug, and stays so in the save", "%d, then %d" % [n0, n2])
	var l3 := ledger(f)
	l3.set_lodes([_lode(f)] as Array[EarthLode])
	var n3 := 0
	for c: Vector3i in cells:
		n3 += int(l3.material(c) == EarthStrata.ORE_RED)
	ok(n3 != n2, "  planted: a world that forgot the digging has it whole", "%d" % n3)


## Faces plainly redder than turf or stone.
func _reds(a: Array) -> int:
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var out := 0
	for q in c.size() / 4:
		out += int(c[q * 4].r > c[q * 4].g * 2.6)
	return out


func _dig_pit(l: EarthLedger) -> void:
	# A pit with a passage out of it under whole turf, over a plot's border, and a block set on the grass.
	for z in range(6, 13):
		for x in range(20, 28):
			for y in range(l.base_top(x, z) - 6, l.base_top(x, z)):
				l.set_cell(Vector3i(x, y, z), 0)
	var y0 := l.base_top(24, 9) - 6
	for x in range(28, 44):
		for z in range(8, 11):
			for y in range(y0, y0 + 3):
				l.set_cell(Vector3i(x, y, z), 0)
	l.set_cell(Vector3i(10, l.base_top(10, 20), 20), EarthStrata.SET_STONE)
	l.set_cell(Vector3i(31, y0 - 3, 20), 0)      # one hollow against the border: its east wall belongs to the next plot


func _save(f: VoxelTerrainField) -> void:
	print("the save")
	var l := ledger(f)
	_dig_pit(l)
	var d: Dictionary = JSON.parse_string(JSON.stringify(l.to_dict()))
	var l2 := ledger(f)
	ok(l2.from_dict(d) == "" and l2.plots == l.plots and l2.tops == l.tops and l2.count == l.count, "a pit comes back cell for cell", "%d cells" % l.count)
	ok(JSON.stringify(l2.to_dict()) == JSON.stringify(l.to_dict()), "and is written the same again")
	var cut_short: Dictionary = d.duplicate(true)
	cut_short["plots"][0][2] = Marshalls.raw_to_base64(Marshalls.base64_to_raw(cut_short["plots"][0][2]).slice(0, 4))
	var raw := Marshalls.base64_to_raw(d["plots"][0][2])
	raw[raw.size() - 1] = 200
	var torn: Dictionary = d.duplicate(true)
	torn["plots"][0][2] = Marshalls.raw_to_base64(raw)
	ok(l2.from_dict(torn) != "" and l2.plots == l.plots, "  planted: a torn record is refused and changes nothing")
	for p: Vector2i in l.plots.duplicate():
		for k: int in (l.plots[p] as Dictionary).keys():
			var c := EarthLedger.cell_of_key(p, k)
			l.set_cell(c, l.natural(c))
	ok(l.count == 0 and l.plots.is_empty() and l.tops.is_empty(), "a hole filled as it was leaves nothing in the save")
	# Ten thousand cells as a man digs them: a ragged room and long passages.
	var big := ledger(f)
	var x := 0
	var z := 0
	var i := 0
	while big.count < 10000:
		i += 1
		x += int(EarthStrata.hash3(i, 0, 0, 5) * 3.0) - 1 + int(i % 9 == 0)
		z += int(EarthStrata.hash3(i, 0, 0, 6) * 3.0) - 1
		x = clampi(x, -200, 200)
		z = clampi(z, -200, 38)
		var y := big.base_top(x, z) - 8 - int(EarthStrata.hash3(i / 40, 0, 0, 9) * 6.0)
		for c in 8:
			big.set_cell(Vector3i(x + (c & 1), y + ((c >> 1) & 1), z + (c >> 2)), 0)
	var t0 := Time.get_ticks_usec()
	var txt := JSON.stringify(big.to_dict())
	var us := Time.get_ticks_usec() - t0
	ok(txt.length() < 40000, "ten thousand ragged cells are a small save", "%d bytes, written in %.1f ms" % [txt.length(), us / 1000.0])


## Every face a plot shows, as (cell, direction) -> how often it is drawn, from its mesh arrays.
func _drawn(a: Array, p: Vector2i) -> Dictionary:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var out := {}
	for q in v.size() / 4:
		var lo := v[q * 4]
		var hi := lo
		for e in 4:
			lo = lo.min(v[q * 4 + e])
			hi = hi.max(v[q * 4 + e])
		var d := EarthMesher.DIRS.find(Vector3i(nr[q * 4].round()))
		var back := nr[q * 4] * -0.1
		var c0 := EarthLedger.cell_of(lo + back + Vector3(0.01, 0.01, 0.01))
		var c1 := EarthLedger.cell_of(hi + back - Vector3(0.01, 0.01, 0.01))
		for cy in range(mini(c0.y, c1.y), maxi(c0.y, c1.y) + 1):
			for cz in range(mini(c0.z, c1.z), maxi(c0.z, c1.z) + 1):
				for cx in range(mini(c0.x, c1.x), maxi(c0.x, c1.x) + 1):
					if EarthLedger.plot_of(cx, cz) == p:
						var key := Vector4i(cx, cy, cz, d)
						out[key] = int(out.get(key, 0)) + 1
	return out


func _expected(l: EarthLedger, p: Vector2i) -> Dictionary:
	var out := {}
	for z in range(p.y * 32, p.y * 32 + 32):
		for x in range(p.x * 32, p.x * 32 + 32):
			for y in range(8, 34):
				if not l.solid(Vector3i(x, y, z)):
					continue
				for d in 6:
					if not l.solid(Vector3i(x, y, z) + EarthMesher.DIRS[d]):
						out[Vector4i(x, y, z, d)] = 1
	return out


func _mesh(f: VoxelTerrainField) -> void:
	print("the mesh")
	var l := ledger(f)
	_dig_pit(l)
	var holes := {Vector2i(0, 0): true, Vector2i(1, 0): true}
	var t0 := Time.get_ticks_usec()
	var tile := M.build_tile(f, 36)
	var t1 := Time.get_ticks_usec()
	var c := EarthMesher.cut(tile, holes)
	var t2 := Time.get_ticks_usec()
	print("  tile %d quads: built in %.0f ms, cut in %.0f ms" % [(tile[0] as PackedVector3Array).size() / 4, (t1 - t0) / 1000.0, (t2 - t1) / 1000.0])
	var rest: Array = (c["rest"] as EarthMesher.Quads).arrays()
	ok(_drawn(rest, Vector2i(0, 0)).is_empty() and _drawn(rest, Vector2i(1, 0)).is_empty(), "the terrain leaves an open plot alone")
	var whole := _drawn(tile, Vector2i(2, 1))
	ok(_drawn(rest, Vector2i(2, 1)) == whole and whole.size() >= 1024, "and keeps its neighbour as it was", "%d faces" % whole.size())
	for p: Vector2i in holes:
		var s := l.plot_copy(p)
		t0 = Time.get_ticks_usec()
		var r := EarthMesher.patch(s, c["plots"][p], true)
		t1 = Time.get_ticks_usec()
		var got := _drawn(r["arrays"], p)
		var want := _expected(l, p)
		var miss := 0
		var extra := 0
		for k: Vector4i in want:
			miss += int(not got.has(k))
		for k: Vector4i in got:
			extra += int(not want.has(k) or int(got[k]) != 1)
		ok(miss == 0 and extra == 0, "plot %s: every face between ground and air is drawn once" % p, "%d faces, %d missing, %d too many, %.1f ms" % [want.size(), miss, extra, (t1 - t0) / 1000.0])
	var blind := l.plot_copy(Vector2i(1, 0))      # planted: a plot that does not hear of its neighbour's digging
	var cut_e: Dictionary[int, int] = {}
	for k: int in blind.e:
		if (k & 63) >= 1:
			cut_e[k] = blind.e[k]
	blind.e = cut_e
	var rb := _drawn(EarthMesher.patch(blind, c["plots"][Vector2i(1, 0)], true)["arrays"], Vector2i(1, 0))
	ok(rb != _drawn(EarthMesher.patch(l.plot_copy(Vector2i(1, 0)), c["plots"][Vector2i(1, 0)], true)["arrays"], Vector2i(1, 0)), "  planted: blind to the next plot, it differs")


func _physics(f: VoxelTerrainField) -> void:
	print("the floor")
	var l := ledger(f)
	_dig_pit(l)
	# Beside a plot's border nothing may be dug unless the next plot is open too: (0, 0) and (1, 0) are.
	var holes := {Vector2i(0, 0): true, Vector2i(1, 0): true}
	var root := Node3D.new()
	get_root().add_child(root)
	var body := StaticBody3D.new()
	root.add_child(body)
	var c := EarthMesher.cut(M.build_tile(f, 36), holes)
	for p: Vector2i in holes:
		var sh := ConcavePolygonShape3D.new()
		sh.set_faces(EarthMesher.patch(l.plot_copy(p), c["plots"][p], true)["tris"])
		var cs := CollisionShape3D.new()
		cs.shape = sh
		body.add_child(cs)
	var w := 65
	var data := PackedFloat32Array()
	data.resize(w * w)
	for j in w:
		for i in w:
			data[j * w + i] = f.node_height(512 - 16 + i, 512 - 16 + j) * 2.0
	var hm := HeightMapShape3D.new()
	hm.map_width = w
	hm.map_depth = w
	hm.map_data = EarthMesher.sink(data.duplicate(), Vector2i(-16, -16), w, w, holes, 2.0)
	var hcs := CollisionShape3D.new()
	hcs.shape = hm
	hcs.scale = Vector3(0.5, 0.5, 0.5)
	hcs.position = Vector3(8.0, 0.0, 8.0)
	body.add_child(hcs)
	await physics_frame
	await physics_frame
	var space := root.get_world_3d().direct_space_state
	var probe := func() -> Array:
		var worst := 0.0
		var none := 0
		var rays := 0
		for z in range(-8, 32):
			for x in range(-8, 64):
				var at := Vector3((float(x) + 0.5) * 0.25, 20.0, (float(z) + 0.5) * 0.25)
				var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 40.0))
				rays += 1
				if r.is_empty():
					none += 1
				else:
					worst = maxf(worst, absf((r["position"] as Vector3).y - float(l.top(x, z)) * 0.25))
		return [rays, none, worst]
	var r1: Array = probe.call()
	# A ramp of the height map lies up to a step off its cell's top (0.25 m, 1.5 m at the rock bank's foot): the made-up field steps by 7.
	ok(int(r1[1]) == 0 and float(r1[2]) <= 1.76, "a ray finds the floor under every column", "%d rays, %d through, worst %.2f m off" % r1)
	var inside := 0.0
	for z in range(7, 12):
		for x in range(21, 27):
			var at2 := Vector3((float(x) + 0.5) * 0.25, 20.0, (float(z) + 0.5) * 0.25)
			var r2 := space.intersect_ray(PhysicsRayQueryParameters3D.create(at2, at2 + Vector3.DOWN * 40.0))
			inside = maxf(inside, absf((r2["position"] as Vector3).y - float(l.top(x, z)) * 0.25))
	ok(inside < 0.001, "the pit's floor is where it was dug to", "%.3f m off" % inside)
	var y := (float(l.base_top(24, 9) - 6) + 1.5) * 0.25
	var through := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(6.0, y, 2.375), Vector3(12.0, y, 2.375)))
	ok(not through.is_empty() and absf((through["position"] as Vector3).x - 11.0) < 0.01, "a ray goes down the passage to its end, over the plots' border", str(through.get("position", "nothing")))
	hm.map_data = data
	await physics_frame
	await physics_frame
	var blocked := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(6.0, 20.0, 2.375), Vector3(6.0, -20.0, 2.375)))
	ok(absf((blocked["position"] as Vector3).y - float(l.top(24, 9)) * 0.25) > 1.0, "  planted: with the height map whole, the old ground is still there")
	root.queue_free()
	await process_frame
	print("EARTH GROUND: %d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)
