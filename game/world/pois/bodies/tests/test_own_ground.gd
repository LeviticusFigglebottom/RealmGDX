extends SceneTree
## A place's own ground is the country's surface, only shaped (lead, 25 December): what a body lays of earth in voxels is told here, kind by
## kind, on level land and on land that falls 1 in 8: how much of its ground, how much of it stands two voxels and more over the land,
## how much is water in voxels, and how much is the earth bank PoiBody heaps round a level floor.
##   OG1  no kind lays earth in voxels but those whose row says `built` (a barrow, a cairn, a quay)
##   OG2  no kind draws standing water in voxels
##   OG3  no bank is heaped in voxels
## godot --headless --path game --script res://world/pois/bodies/tests/test_own_ground.gd [-- kinds=windmill,waterhole]

const LANDS := [["temperate_meadow", "hearthfolk"], ["taiga", "fjordfolk"], ["desert_dunes", "wellfolk"]]
const SOME_M2 := 1.0
const Waterhole := preload("res://world/pois/bodies/w/waterhole.gd")


func _initialize() -> void:
	_run.call_deferred()


## [m2 of earth on top, m2 of it two voxels and more over the land, m2 of water]
static func laid(kind: String, sd: int, slope: float) -> Array:
	var spec := PoiBody.spec_of(kind, 501 + sd, LANDS[sd][0], LANDS[sd][1], {"keep_canvas": true})
	if String(PoiBody.row(kind).get("ground", "level")) in ["shallow", "shore", "mire"]:
		spec["water"] = -0.1                    # the country's own water, as worldgen tells it
	var half := PoiBody.half_of(kind)
	spec["relief"] = PoiBody.relief(kind, Vector2.ZERO, 0.0, 0.0, func(x: float, _z: float) -> float: return minf(0.0, (x - half.x) * slope))
	var m := PoiBody.make(spec, false)
	var c: PoiCanvas = m["canvas"]
	var land: PackedInt32Array = m["land"]
	var what := {}
	for role: String in PoiBody.EARTH:
		for id_v: int in c.ids(role):
			what[id_v] = 1
	for id_w: int in c.ids("water"):
		what[id_w] = 2
	var out := [0.0, 0.0, 0.0]
	for k in c.sz:
		for i in c.sx:
			var t := c.vol.get_column_top(i, k)
			var is_ := int(what.get(c.vol.get_voxel(i, t, k), 0)) if t >= 0 else 0
			if is_ == 2:
				out[2] += 1.0 / 64.0
			elif is_ == 1:
				out[0] += 1.0 / 64.0
				if t - land[i + k * c.sx] >= 2:
					out[1] += 1.0 / 64.0
	return out


## The smooth skin of a kind, on level land, on land that falls 1 in 8 and 1 in 4:
##   OG4  what is seen of it (what lies over the turf) is no steeper than a man walks (45 degrees), and every rim corner lies in the turf.
##        On land that falls 1 in 4 the steepness is only told: worldgen lays no place there (place_ground.json: relief 2.75 m at most)
##   OG5  a ray from above, what goes without physics (OwnGround.y_at) and the drawn triangles meet at one height
##   OG6  the hooks stand on it or on their floor: as high as they stood, but for the thickness of the earth they stood on
##   OG9  a hearth's ash, a burnt spot, a stain, moss on what is built stay where they lie; the same on bare earth are ground
##   OG7  how far the new ground lies over the old heap (told)
func _skin(kind: String) -> int:
	var bad := 0
	for slope: float in [0.0, 0.125, 0.25]:
		var half := PoiBody.half_of(kind)
		var spec := PoiBody.spec_of(kind, 503, LANDS[0][0], LANDS[0][1], {"keep_canvas": true})
		spec["relief"] = PoiBody.relief(kind, Vector2.ZERO, 0.0, 0.0, func(x: float, _z: float) -> float: return minf(0.0, (x - half.x) * slope))
		var m := PoiBody.make(spec)
		OwnGround.off = true
		var was := PoiBody.make(spec, false)
		OwnGround.off = false
		var g: OwnGround = m["own"]
		if g == null:
			bad += int(slope > 0.0)
			print("%s OG4 %s at 1:%.0f has no ground of its own" % ["FAIL" if slope > 0.0 else "PASS", kind, 1.0 / maxf(slope, 0.001)])
			continue
		var w := g.nx + 1
		var steep := 0
		var worst := 0.0
		var rims := 0
		var proud := 0
		for b in g.nz:
			for a in g.nx:
				if g.m[b * g.nx + a] == OwnGround.NONE:
					continue
				var at := b * w + a
				var fall := maxf(absf(_seen(g, at) - _seen(g, at + 1)), absf(_seen(g, at) - _seen(g, at + w))) / OwnGround.CELL
				worst = maxf(worst, fall)
				steep += int(fall > 1.0)
		for j in range(1, g.nz):
			for i in range(1, g.nx):
				var on := 0
				var by_body := false
				for q: int in [(j - 1) * g.nx + i - 1, (j - 1) * g.nx + i, j * g.nx + i - 1, j * g.nx + i]:
					on += int(g.m[q] != OwnGround.NONE)
					by_body = by_body or g.held[q] == 1
				if on > 0 and on < 4 and not by_body:
					rims += 1
					var land := PoiBody.land_at(spec, g.x0 + i * OwnGround.CELL, g.z0 + j * OwnGround.CELL)
					proud += int(g.h[j * w + i] > land + 0.07)
		var ok4 := (steep <= 0.01 * g.area * 16.0 or slope > 0.2) and proud == 0 and rims > 20
		print("%s OG4 %s, land falling %.3f: %.0f m2 of skin, %d cells steeper than 45 degrees (worst %.2f), %d of %d rim corners stand proud of the turf" % ["PASS" if ok4 else "FAIL", kind, slope, g.area, steep, worst, proud, rims])
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = PoiBodyStand.shape_of(m["faces"])
		body.add_child(cs)
		root.add_child(body)
		OwnGround.lay("test", g)
		await physics_frame
		await physics_frame
		var space := root.get_world_3d().direct_space_state
		var asked := 0
		var off := 0
		var most := 0.0
		for b in range(0, g.nz, 3):
			for a in range(0, g.nx, 3):
				if g.m[b * g.nx + a] == OwnGround.NONE or g.held[b * g.nx + a] == 1:
					continue
				var p := Vector2(g.x0 + (a + 0.4) * OwnGround.CELL, g.z0 + (b + 0.4) * OwnGround.CELL)
				var y := OwnGround.y_at(p.x, p.y)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 0.3, p.y), Vector3(p.x, y - 0.5, p.y)))
				if hit.is_empty() or absf((hit["position"] as Vector3).y - y) > 0.03 and (hit["position"] as Vector3).y < y:
					off += 1
				elif (hit["position"] as Vector3).y < y + 0.05:
					most = maxf(most, absf((hit["position"] as Vector3).y - y))
				asked += 1
		OwnGround.lift("test")
		body.free()
		var ok5 := asked > 30 and off == 0 and OwnGround.y_at(0.0, 0.0) <= OwnGround.GONE
		print("%s OG5 %s, land falling %.3f: at %d of %d points a ray finds another ground than who goes without physics (within %.3f m elsewhere)" % ["PASS" if ok5 else "FAIL", kind, slope, off, asked, most])
		var moved := 0.0
		for i in (m["hooks"] as Array).size():
			moved = maxf(moved, absf((m["hooks"][i]["pos"] as Vector3).y - (was["hooks"][i]["pos"] as Vector3).y))
		if slope > 0.2:
			bad += await _lifted(m, g, spec)
		print("%s OG6 %s: of %d hooks none stands more than %.2f m from where it stood" % ["PASS" if moved <= 0.2 else "FAIL", kind, (m["hooks"] as Array).size(), moved])
		var c: PoiCanvas = was["canvas"]
		var deep := 0.0
		for b in g.nz:
			for a in g.nx:
				if g.m[b * g.nx + a] == OwnGround.NONE or g.held[b * g.nx + a] == 1:
					continue
				var x := g.x0 + (a + 0.5) * OwnGround.CELL
				var z := g.z0 + (b + 0.5) * OwnGround.CELL
				var t := c.vol.get_column_top(c.vi(x), c.vk(z))
				if t >= 0:
					deep = maxf(deep, g.local_y(x, z) - float(t + 1 - c.gy) * OwnGround.S)
		# (who stood there is set on it: PoiBodyStand._out_of_the_ground, test_place_bodies_stand; here it is only told)
		print("PASS OG7 %s, land falling %.3f: the new ground lies at most %.2f m over the old heap" % [kind, slope, deep])
		bad += int(not ok4) + int(not ok5) + int(moved > 0.2)
	return bad


## OG8: whoever stood on the bare land when the ground came stands on it (his saved place never ends under the ground); who stands on the
## floor or up in the air is left alone.
func _lifted(m: Dictionary, g: OwnGround, spec: Dictionary) -> int:
	var st := PoiBodyStand.new()
	root.add_child(st)
	g.mid = Vector2.ZERO
	g.yaw = 0.0
	g.floor_y = 0.0
	var spot := Vector2.INF
	for b in g.nz:
		for a in g.nx:
			var p := Vector2(g.x0 + (a + 0.5) * OwnGround.CELL, g.z0 + (b + 0.5) * OwnGround.CELL)
			if g.m[b * g.nx + a] != OwnGround.NONE and g.local_y(p.x, p.y) > PoiBody.land_at(spec, p.x, p.y) + 0.6:
				spot = p
	var got: Array[float] = []
	var want: Array[float] = [g.local_y(spot.x, spot.y) + 0.03, g.local_y(spot.x, spot.y) + 1.5]
	var land := PoiBody.land_at(spec, spot.x, spot.y) if spot.is_finite() else 0.0
	for y: float in [land + 0.02, want[1]]:
		var man := CharacterBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = CapsuleShape3D.new()
		man.add_child(cs)
		root.add_child(man)
		man.global_position = Vector3(spot.x, y, spot.y)
		await physics_frame
		await physics_frame
		st._out_of_the_ground(g, func(_x: float, _z: float) -> float: return land)
		got.append(man.global_position.y)
		man.free()
	st.free()
	var ok := spot.is_finite() and absf(got[0] - want[0]) < 0.01 and absf(got[1] - want[1]) < 0.01
	print("%s OG8 %s: he stood %.2f m under the new ground and stands on it (%s, wanted %s)" % ["PASS" if ok else "FAIL", spec["kind"], want[0] - land, got, want])
	return int(not ok)


static func _seen(g: OwnGround, at: int) -> float:
	return maxf(g.h[at], g.under[at])


## OG10: a hill given as heights (OwnGround.shaped), 3 m high, on land that falls 1 in 8, a building let into its side and a hole
## before it: its rim lies in the turf, no steeper than a man walks, nothing in the building or the hole, nothing beyond them that came
## through, and at the wall it stands as high as it was given. Planted: the same without the building told.
static func _hill() -> int:
	var n := 72                                # 18 m, the hill's flat top 3 m by 3 m in the middle
	var land := func(x: float, _z: float) -> float: return -x * 0.125
	var o := {"nx": n, "nz": n, "x0": -9.0, "z0": -9.0, "land": land, "seed": 7}
	var level := PackedFloat32Array()
	var mt := PackedByteArray()
	var shut := PackedByteArray()
	level.resize(n * n)
	mt.resize(n * n)
	mt.fill(OwnGround.NONE)
	shut.resize(n * n)
	for b in n:
		for a in n:
			var x := -9.0 + (a + 0.5) * 0.25
			var z := -9.0 + (b + 0.5) * 0.25
			if absf(x) < 1.5 and absf(z) < 1.5:
				level[b * n + a] = 3.0
				mt[b * n + a] = 254
			if absf(x) < 4.0 and z > 1.5 and z < 6.0:       # the building against its south side, and the stair's hole
				shut[b * n + a] = 1
	var hollow := PackedFloat32Array()          # a passage two metres high under the top, from the building in
	hollow.resize(n * n)
	hollow.fill(OwnGround.GONE)
	for b in range(30, 42):
		for a in range(33, 39):
			hollow[b * n + a] = 0.0
	o.merge({"level": level, "m": mt, "shut": shut, "hollow": hollow})
	var bad: Array[String] = []
	var g := OwnGround.shaped(o)
	var said := _hill_faults(g, shut)
	bad.append_array(said)
	var wall := g.local_y(0.0, 1.45)
	if absf(wall - 3.0) > 0.1:
		bad.append("%.2f m high at the wall, not 3" % wall)
	if g.local_y(0.0, 6.6) > OwnGround.GONE:
		bad.append("earth beyond the building")
	g.mid = Vector2(100.0, 40.0)
	g.yaw = PI * 0.5
	g.floor_y = 12.0
	var in_it := g.mid + PoiBody.turn(Vector2(0.0, 0.5), g.yaw)
	OwnGround.lay("hill", g)
	if not OwnGround.under_at(Vector3(in_it.x, 12.05, in_it.y)):
		bad.append("who walks in the passage counts as buried")
	if OwnGround.under_at(Vector3(in_it.x, 15.0, in_it.y)) or OwnGround.under_at(Vector3(in_it.x + 4.0, 12.5, in_it.y)):
		bad.append("who stands on the hill, or in its earth, counts as in the passage")
	OwnGround.lift("hill")
	OwnGround.take_moved()
	var f := g.faces()
	for q in range(0, f.size(), 3):
		var c := (f[q] + f[q + 1] + f[q + 2]) / 3.0
		if absf(c.x) < 0.75 and c.z > -1.4 and c.z < 1.5 and c.y < 2.5:
			bad.append("a face %.2f m up in the passage" % c.y)
			break
	var none := shut.duplicate()
	none.fill(0)
	o["shut"] = none
	var seen := _hill_faults(OwnGround.shaped(o), shut).size()
	var ok := bad.is_empty() and seen > 0
	print("%s OG10 a hill of 3 m with a building and a hole in it, %.0f m2: %s; planted, the building not told: %d faults" % ["PASS" if ok else "FAIL", g.area, bad, seen])
	return int(not ok)


static func _hill_faults(g: OwnGround, shut: PackedByteArray) -> Array[String]:
	var out: Array[String] = []
	var w := g.nx + 1
	var steep := 0.0
	var inside := 0
	var air := 0
	for b in g.nz:
		for a in g.nx:
			if g.m[b * g.nx + a] == OwnGround.NONE:
				continue
			inside += shut[b * g.nx + a]
			var at := b * w + a
			for e: Array in [[at, at + 1], [at, at + w], [at + 1, at + w + 1], [at + w, at + w + 1]]:
				if g.h[e[0]] > g.under[e[0]] and g.h[e[1]] > g.under[e[1]]:
					steep = maxf(steep, absf(g.h[e[0]] - g.h[e[1]]) / OwnGround.CELL)
			for d: Array in [[-1, 0, at, at + w], [1, 0, at + 1, at + w + 1], [0, -1, at, at + 1], [0, 1, at + w, at + w + 1]]:
				var a2: int = a + int(d[0])
				var b2: int = b + int(d[1])
				var off := a2 < 0 or b2 < 0 or a2 >= g.nx or b2 >= g.nz
				if off or (g.m[b2 * g.nx + a2] == OwnGround.NONE and shut[b2 * g.nx + a2] == 0):
					air += int(g.h[d[2]] > g.under[d[2]] or g.h[d[3]] > g.under[d[3]])
	if inside > 0:
		out.append("%d cells of it in the building or the hole" % inside)
	if steep > 1.0:
		out.append("%.2f steep" % steep)
	if air > 0:
		out.append("%d edges over the turf" % air)
	return out


static func _marks() -> int:
	var spec := PoiBody.spec_of("shepherd_hut", 501, LANDS[0][0], LANDS[0][1], {"only_canvas": true})
	var bad: Array[String] = []
	for role: String in OwnGround.MARKS:
		var c: PoiCanvas = PoiBody.make(spec, false)["canvas"]
		c.vol.fill_box(Vector3i.ZERO, Vector3i(c.sx - 1, c.sy - 1, c.sz - 1), 0)
		var i := c.cx
		var k := c.cz
		c.fill("stone", i - 12, c.gy - 2, k - 6, i - 1, c.gy - 1, k + 5)      # a floor, and beside it earth
		c.fill("soil", i, c.gy - 2, k - 6, i + 11, c.gy - 1, k + 5)
		c.fill(role, i - 8, c.gy, k - 3, i - 5, c.gy, k + 2)
		c.fill(role, i + 4, c.gy, k - 3, i + 7, c.gy, k + 2)
		if c.vol.get_voxel(i - 7, c.gy, k) == 0 or c.vol.get_voxel(i + 5, c.gy, k) == 0:
			bad.append("%s was not laid" % role)
			continue
		var g := OwnGround.take(c, PackedInt32Array(), spec, false)
		if c.vol.get_voxel(i - 7, c.gy, k) == 0:
			bad.append("%s on a floor became ground" % role)
		if g == null or c.vol.get_voxel(i + 5, c.gy, k) != 0:
			bad.append("%s on earth stayed a block" % role)
	var unknown := OwnGround.STEPS.filter(func(s: String) -> bool: return PoiBody.row(s).is_empty())
	print("%s OG9 %d roles laid on a floor and on earth: %s" % ["FAIL" if not bad.is_empty() else "PASS", OwnGround.MARKS.size(), bad])
	print("     kinds that keep their steps and have no body yet: ", unknown)
	return int(not bad.is_empty())


## OG11: land with waves of its own between the points its relief is read at (17 a side, some 2.7 m apart on a windmill): nowhere does the skin
## end over the true land. Such a place was a dark pit in the rim of the windmill and the waterhole. Planted: ended where the relief says land.
func _waves(kind: String) -> int:
	var half := PoiBody.half_of(kind)
	var land := func(x: float, z: float) -> float: return minf(0.0, (x - half.x) * 0.125) + 0.16 * sin(x * 1.7) * cos(z * 1.45)
	var got: Array[int] = []
	var rims := 0
	for unsure: float in [OwnGround.unsure_m, 0.0]:
		var was := OwnGround.unsure_m
		OwnGround.unsure_m = unsure
		var spec := PoiBody.spec_of(kind, 503, LANDS[0][0], LANDS[0][1], {})
		spec["relief"] = PoiBody.relief(kind, Vector2.ZERO, 0.0, 0.0, land)
		var g: OwnGround = PoiBody.make(spec)["own"]
		OwnGround.unsure_m = was
		var w := g.nx + 1
		var over := 0
		rims = 0
		for j in range(1, g.nz):
			for i in range(1, g.nx):
				var on := 0
				var by_body := false
				for q: int in [(j - 1) * g.nx + i - 1, (j - 1) * g.nx + i, j * g.nx + i - 1, j * g.nx + i]:
					on += int(g.m[q] != OwnGround.NONE)
					by_body = by_body or g.held[q] == 1
				if on > 0 and on < 4 and not by_body:
					rims += 1
					over += int(g.h[j * w + i] > float(land.call(g.x0 + i * OwnGround.CELL, g.z0 + j * OwnGround.CELL)) + 0.02)
		got.append(over)
	var ok := got[0] == 0 and got[1] > 0 and rims > 20
	print("%s OG11 %s, land in waves: %d of %d rim corners end over the true land; planted, ended where the relief says land: %d" % ["PASS" if ok else "FAIL", kind, got[0], rims, got[1]])
	return int(not ok)


## OG12: nothing of the waterhole shows its footing: no voxel under its floor looks out of the ground beside it. Planted: without its level
## floor its bones and stones stand on blocks of themselves that hang out of the bank. Of other kinds it is only told: a post that goes down
## to falling land is right, a heap of logs that does is not, and this does not tell them apart.
static func _hanging(kind: String, sd: int) -> Dictionary:
	var spec := PoiBody.spec_of(kind, 501 + sd, LANDS[0][0], LANDS[0][1], {"keep_canvas": true})
	spec["relief"] = PoiBody.relief(kind, Vector2.ZERO, 0.0, 0.0, func(x: float, z: float) -> float: return 0.9 * sin(x * 0.21 + 1.0) * cos(z * 0.17) - 0.9)
	var m := PoiBody.make(spec, false)
	var c: PoiCanvas = m["canvas"]
	var g: OwnGround = m["own"]
	var role_of := {}
	for role: String in c.roles:
		for id_v: int in c.ids(role):
			if not role_of.has(id_v):
				role_of[id_v] = role
	var out := {}
	for k in range(1, c.sz - 1):
		for i in range(1, c.sx - 1):
			for y in range(0, c.gy):
				var v := c.vol.get_voxel(i, y, k)
				if v == 0:
					continue
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if c.vol.get_voxel(i + d.x, y, k + d.y) != 0:
						continue
					var p := c.at_m(i + d.x, 0, k + d.y)
					if float(y + 1 - c.gy) * PoiCanvas.S > maxf(PoiBody.land_at(spec, p.x, p.z), g.local_y(p.x, p.z) if g != null else -99.0) + 0.06:
						var r := String(role_of.get(v, v))
						if not out.has(r):
							out[r] = [0, p.snappedf(0.1)]
						out[r][0] += 1
	return out


func _footings(kind: String) -> int:
	var seen: Array = []
	for sd in 3:
		seen.append(_hanging(kind, sd))
	var ok := kind != "waterhole" or seen.all(func(d: Dictionary) -> bool: return d.is_empty())
	var told := ""
	if kind == "waterhole":
		Waterhole.floored = false
		var was := _hanging(kind, 0)
		Waterhole.floored = true
		ok = ok and not was.is_empty()
		told = "; planted, without its floor: %s" % was
	print("%s OG12 %s: faces of footings that look out of the ground, by role: %s%s" % ["PASS" if ok else "FAIL", kind, seen, told])
	return int(not ok)


## OG13 the waterhole's mud is a skin and no voxels: where beasts come to drink the ground is mud, wet, and nothing grows there; it ends before
##      the body's ground does. OG14 its reeds are the rivers': of many heights, leaning, in clumps, none where beasts drink, none deep in water.
static func _shore() -> int:
	var bad := 0
	for native: bool in [false, true]:
		var spec := PoiBody.spec_of("waterhole", 502, LANDS[0][0], LANDS[0][1], {"keep_canvas": true})
		var bed := func(_x: float, z: float) -> float: return 0.0 if z > 0.0 else maxf(z * 0.16, -1.2)
		if native:
			spec["water"] = -0.1
			spec["relief"] = PoiBody.relief("waterhole", Vector2.ZERO, 0.0, 0.0, bed)
		var m := PoiBody.make(spec)
		var g: OwnGround = m["own"]
		var w: Dictionary = m["worn"]
		var f: RefCounted = w["field"]
		var dry := 0
		var drinks: Array[float] = []
		for h: Dictionary in m["hooks"]:
			if String(h["kind"]).begins_with("beast:drink"):
				var p: Vector3 = h["pos"]
				drinks.append(p.x)
				var a := int(floor((p.x - g.x0) / OwnGround.CELL))
				var b := int(floor((p.z - g.z0) / OwnGround.CELL))
				dry += int(g.m[b * g.nx + a] not in [OwnGround.F.Mat.WET, OwnGround.F.Mat.DIRT] or float(f.call(&"at_node", f.get(&"rim"), p.x, p.z)) < 0.3)
		var off: PackedFloat32Array = f.get(&"off")
		var rim: PackedFloat32Array = f.get(&"rim")
		var nx := int(f.get(&"nx"))
		var nz := int(f.get(&"nz"))
		var cut := 0
		for i in nx + 1:
			cut += int(rim[nz * (nx + 1) + i] > 0.0 and absf(float(i - nx / 2)) * 0.25 > 1.6)          # (his way in goes on to the front)
		for j in nz + 1:
			cut += int(rim[j * (nx + 1)] > 0.0) + int(rim[j * (nx + 1) + nx] > 0.0)
		var mesh: ArrayMesh = w["mesh"]
		var tris := (mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if mesh != null else 0
		var ok := drinks.size() == 5 and dry == 0 and cut == 0 and tris > 400
		print("%s OG13 waterhole, %s: %d of %d drink off the mud, %d nodes of it at the ground's end, %d triangles, %.1f ms" % ["PASS" if ok else "FAIL", "the country's water" if native else "its own pool", dry, drinks.size(), cut, tris, w["ms"]])
		bad += int(not ok)
		var n := 0
		var lo := 9.0
		var hi := 0.0
		var straight := 0
		var by_drink := 0
		var drowned := 0
		for e: Dictionary in w["reeds"]:
			var t: Transform3D = e["at"]
			n += 1
			lo = minf(lo, t.basis.y.length())
			hi = maxf(hi, t.basis.y.length())
			straight += int(t.basis.y.normalized().angle_to(Vector3.UP) < 0.02)
			by_drink += int(drinks.any(func(x: float) -> bool: return absf(x - t.origin.x) < 0.35))
			if native:
				drowned += int(-0.1 - t.origin.y > 0.62)
			bad += int(not preload("res://world/nature/plant_meshes.gd").KINDS.has(String(e["kind"]).trim_prefix("g:")))
		var posts := 0
		var c: PoiCanvas = m["canvas"]
		for id_l: int in c.ids("leaf"):
			for k in range(c.vk(-3.0), c.vk(0.5)):
				for i in range(c.vi(-12.0), c.vi(12.0)):
					posts += int(c.vol.get_voxel(i, c.gy + 3, k) == id_l)
		var ok2 := n >= 20 and hi / maxf(lo, 0.01) > 1.6 and straight < n / 5 and by_drink <= n / 20 and drowned == 0 and posts == 0
		print("%s OG14 waterhole, %s: %d reeds %.2f to %.2f high, %d bolt upright, %d where they drink, %d drowned, %d voxels of square posts" % ["PASS" if ok2 else "FAIL", "the country's water" if native else "its own pool", n, lo, hi, straight, by_drink, drowned, posts])
		bad += int(not ok2)
	return bad


func _run() -> void:
	var only: PackedStringArray = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("kinds="):
			only = a.substr(6).split(",", false)
	PoiBody.warm()
	var fails := 0
	var n := [0, 0, 0, 0]
	for kind: String in PoiBody.rows():
		if not only.is_empty() and kind not in only:
			continue
		var r := PoiBody.row(kind)
		var flat := [0.0, 0.0, 0.0]
		var fall := [0.0, 0.0, 0.0]
		for sd in 3:
			var a := laid(kind, sd, 0.0)
			var b := laid(kind, sd, 0.125)
			for q in 3:
				flat[q] += a[q] / 3.0
				fall[q] += b[q] / 3.0
		var bank: float = maxf(fall[0] - flat[0], 0.0) if String(r.get("lay", "level")) == "level" else 0.0
		var bad: bool = (flat[0] > SOME_M2 and not bool(r.get("built", false))) or flat[2] > SOME_M2 or bank > SOME_M2
		n[0] += 1
		n[1] += int(flat[0] > SOME_M2)
		n[2] += int(flat[2] > SOME_M2)
		n[3] += int(bank > SOME_M2)
		fails += int(bad)
		var h := PoiBody.half_of(kind)
		print("%s OG %s %s, %s on %s, %.0f m2: earth %.0f, of it heaped %.0f; water %.0f; bank on falling land %.0f" % ["FAIL" if bad else "PASS", r["lane"], kind, r.get("lay", "level"), r.get("ground", "level"), h.x * h.y * 4.0, flat[0], flat[1], flat[2], bank])
	var skins: Array[String] = []
	for kind: String in OwnGround.KINDS:
		if only.is_empty() or kind in only:
			skins.append(kind)
	fails += _marks()
	fails += _hill()
	for kind: String in skins:
		fails += await _skin(kind)
		fails += _waves(kind)
		fails += _footings(kind)
	if "waterhole" in skins:
		fails += _shore()
	print("%s OG in all %d kinds: %d lay earth in voxels, %d water, %d a bank" % ["FAIL" if fails > 0 else "PASS", n[0], n[1], n[2], n[3]])
	print("SUMMARY test_own_ground: %d failed" % fails)
	quit(0 if fails == 0 else 1)
