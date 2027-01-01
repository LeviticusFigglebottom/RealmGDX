extends SceneTree
## The floor over the Flagon's taproom (FlagonUpper), on the prefab itself:
##   godot --headless --path game --script res://tests/world/test_flagon_upper.gd
## FU1. a body gets from the stair's head to everything one uses up there, by a way of 1.0 m, the rooms' own floor by 0.6 m.
##      PLANTED: a chest in a doorway is told, and so is a door too low;
## FU2. every seat, bed and lid stands where nothing else does: no two of the body's boxes that are not one thing share a voxel;
## FU3. nothing is drawn where one walks and no body is. PLANTED: a bar across the passage is told;
## FU4. closed: from every room no look ends in the open but through glass, and none passes through an inner wall;
## FU5. day comes in at its nine windows and nowhere else, and each room has a light of its own at night;
## FU6. older journeys keep their loft, to the voxel, and from the street the house differs by one window at the back;
## FU7. the walls are covered: through no joint, and beside no board, does one see the bare wall, a pane behind the panels, or the attic.
##      PLANTED: a board taken away is told;
## FU8. on Marta's bed and the great one the blanket lies over the sheet everywhere. PLANTED: at the head, where the sheet is turned back, sheet is told.

const Craft := preload("res://world/grammar/voxel_craft.gd")
const Upper := preload("res://world/grammar/flagon_upper.gd")
const S := 1.0 / 16.0
const C := Vector3i(104, 0, 88)
const FLOOR := 60
const TALL := 32                         # 2.0 m of free height under a lintel; the rooms have more
const IN_ROOM := {"landing": Vector3(-68, 86, -30), "passage": Vector3(20, 86, 4), "drovers": Vector3(0, 86, -34), "marta": Vector3(70, 86, -38),
	"merchant": Vector3(-4, 86, 44), "guest": Vector3(50, 86, 40)}
var _bad := 0
var _gy := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(yes: bool, what: String) -> void:
	print(("  ok   " if yes else "  FAIL ") + what)
	_bad += 0 if yes else 1


func _run() -> void:
	var pf: Dictionary = Craft.new().build_prop("tavern_hall", 11, RoomsSwitch.UPPER_FLOOR)
	var vol: VoxelVolume = pf["vol"]
	_gy = int(pf["gy"])
	_ways(vol)
	var worked := []
	var m: ArrayMesh = pf["mesh"]
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		if not uv.is_empty() and uv[0].x < 0.0:
			worked = a
	var free := _reach(vol, 4)
	var v: PackedVector3Array = worked[Mesh.ARRAY_VERTEX] if not worked.is_empty() else PackedVector3Array()
	var n_up := 0
	for p: Vector3 in v:
		n_up += 1 if p.y > 3.7 else 0
	print("  %d corners of worked things up there" % n_up)
	_ok(n_up > 40000, "FU3 the floor is worked")
	_ok(_in_the_way(v, free) == "", "FU3 nothing drawn stands in a way %s" % _in_the_way(v, free))
	_ok(_in_the_way(PackedVector3Array([Vector3(1.0, 4.9, 0.2)]), free) != "", "FU3 PLANTED: a bar across the passage is told")
	_closed(pf)
	_covered(pf)
	_beds(pf)
	_day(pf)
	_older(vol)
	print("test_flagon_upper: %s" % ("PASS" if _bad == 0 else "FAIL (%d)" % _bad))
	quit(0 if _bad == 0 else 1)


## The places a square body of `half` voxels each way can stand in, reached from the stair's head: {Vector2i: true}.
func _reach(vol: VoxelVolume, half: int, tall := TALL) -> Dictionary:
	var open := {}
	for z in range(-68, 74):
		for x in range(-92, 92):
			var good := vol.get_voxel(x + C.x, _gy + FLOOR - 1, z + C.z) != 0
			var y := FLOOR
			while good and y < FLOOR + tall:
				good = vol.get_voxel(x + C.x, _gy + y, z + C.z) == 0
				y += 1
			if good:
				open[Vector2i(x, z)] = true
	var fits := func(p: Vector2i) -> bool:
		for dz in range(-half, half + 1):
			for dx in range(-half, half + 1):
				if not open.has(p + Vector2i(dx, dz)):
					return false
		return true
	var seen := {}
	var from: Vector2i = Upper.USES["landing_top"]
	if not fits.call(from):
		return seen
	seen[from] = true
	var todo: Array[Vector2i] = [from]
	while not todo.is_empty():
		var p: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not seen.has(p + d) and fits.call(p + d):
				seen[p + d] = true
				todo.append(p + d)
	return seen


static func _served(seen: Dictionary, at: Vector2i, near: int) -> bool:
	for dz in range(-near, near + 1):
		for dx in range(-near, near + 1):
			if seen.has(at + Vector2i(dx, dz)):
				return true
	return false


func _missing(vol: VoxelVolume) -> Array[String]:
	var wide := _reach(vol, 7)                    # 15 voxels: 0.94 m, a doorway of 16 lets it through
	var slim := _reach(vol, 5)                    # 11: 0.69 m
	var out: Array[String] = []
	for u: String in Upper.USES:
		if not _served(slim, Upper.USES[u], 3):
			out.append(u)
	for d: String in Upper.DOORS:                 # a metre into every room
		var q: Array = Upper.DOORS[d]
		if not _served(wide, Vector2i((int(q[0]) + int(q[1])) / 2, int(q[2]) + int(q[3]) * 16), 4):
			out.append("into " + d)
	return out


func _ways(vol: VoxelVolume) -> void:
	var gone := _missing(vol)
	_ok(gone.is_empty(), "FU1 everything is reached %s" % str(gone))
	var worse := VoxelVolume.new()
	worse.create(vol.get_size())
	worse.set_data(vol.get_data())
	worse.fill_box(C + Vector3i(50, _gy + FLOOR, 14), C + Vector3i(60, _gy + FLOOR + 8, 20), 1)
	_ok(_missing(worse).has("into guest"), "FU1 PLANTED: a chest in his doorway is told")
	worse.set_data(vol.get_data())
	worse.fill_box(C + Vector3i(4, _gy + FLOOR + 28, -11), C + Vector3i(19, _gy + FLOOR + 34, -9), 1)
	_ok(_missing(worse).has("into drovers"), "FU1 PLANTED: a lintel at 1.75 m is told")
	var low: Array[String] = []
	for r: String in IN_ROOM:
		var at: Vector3 = IN_ROOM[r]
		var h := 0
		while h < 60 and vol.get_voxel(int(at.x) + C.x, _gy + FLOOR + h, int(at.z) + C.z) == 0:
			h += 1
		if h < 36:
			low.append("%s %d" % [r, h])
	_ok(low.is_empty(), "FU1 2.25 m and more over the middle of each room %s" % str(low))


## Worked places at the height of a body over ground where one can stand with room to spare.
func _in_the_way(v: PackedVector3Array, free: Dictionary) -> String:
	var said := {}
	for p: Vector3 in v:
		if p.y < 3.95 or p.y > 5.5:
			continue
		var q := Vector2i(floori(p.x / S + 0.5), floori(p.z / S + 0.5))
		if free.has(q):
			var spot := Vector2i(floori(float(q.x) / 6.0) * 6, floori(float(q.y) / 6.0) * 6)      # told once a place, all of them
			var h: Vector2 = said.get(spot, Vector2(INF, -INF))
			said[spot] = Vector2(minf(h.x, p.y / S), maxf(h.y, p.y / S))
	var out: PackedStringArray = []
	for at: Vector2i in said:
		out.append("(%d, %d; %d to %d)" % [at.x, at.y, roundi(said[at].x), roundi(said[at].y)])
	return " ".join(out)


func _closed(pf: Dictionary) -> void:
	var drawn := (pf["mesh"] as ArrayMesh).generate_triangle_mesh()
	var out := 0
	var through := 0
	var where := ""
	for r: String in IN_ROOM:
		var eye: Vector3 = (IN_ROOM[r] as Vector3) * S
		var box: Array = Upper.ROOMS[r]
		for i in 1200:
			var y := 1.0 - 2.0 * (float(i) + 0.5) / 1200.0
			var a := float(i) * 2.39996
			var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			var h := drawn.intersect_ray(eye, d)
			if h.is_empty():
				out += 1
				where = "%s %s" % [r, d]
				continue
			var p: Vector3 = (h["position"] as Vector3) / S
			if r in ["landing", "passage", "guest"] or p.y > 98.0 or p.y < 61.0:
				continue
			var beyond := p.x < float(box[0]) - 3.0 or p.x > float(box[1]) + 3.0 or p.z < float(box[2]) - 4.0 or p.z > float(box[3]) + 4.0
			var q: Array = Upper.DOORS[r]
			if beyond and not (_door_line(eye / S, p, q)):
				through += 1
				where = "%s -> %s" % [r, p]
	_ok(out == 0 and through == 0, "FU4 closed rooms (%d looks into nothing, %d through a wall) %s" % [out, through, where])


func _beds(pf: Dictionary) -> void:
	var m: ArrayMesh = pf["mesh"]
	var at := PackedVector3Array()
	var of := PackedColorArray()                                 # one colour for each face
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for j in range(0, ix.size(), 3):
			if v[ix[j]].y > 3.8:
				at.append_array([v[ix[j]], v[ix[j + 1]], v[ix[j + 2]]])
				of.append(c[ix[j]])
	var mesh := TriangleMesh.new()
	mesh.create_from_faces(at)
	for bed: Array in [["Marta's", Vector3(44.8, 60.0, -68.0), Vector3.BACK, Vector3.RIGHT, 31.0, 14.6], ["the great bed", Vector3(-48.2, 60.0, 33.8), Vector3.RIGHT, Vector3.BACK, 32.0, 24.4]]:
		var under := _pale(mesh, of, bed, 14.0, float(bed[4]) - 2.0)
		_ok(under[0] == 0 and under[1] > 300, "FU8 %s: the blanket lies over the sheet (%d of %d looks from above find sheet)" % [bed[0], under[0], under[1]])
		var head := _pale(mesh, of, bed, 3.0, 11.0)
		_ok(head[0] > head[1] / 2, "FU8 PLANTED: at its head sheet is told (%d of %d)" % head)


## [looks from above that end on something pale, looks] over a bed from `u0` to `u1` of its length.
func _pale(mesh: TriangleMesh, of: PackedColorArray, bed: Array, u0: float, u1: float) -> Array:
	var pale := 0
	var all := 0
	var u := u0
	while u < u1:
		var w := 3.2
		while w < float(bed[5]) - 3.2:
			var p := (bed[1] as Vector3) + (bed[2] as Vector3) * u + (bed[3] as Vector3) * w + Vector3.UP * 20.0
			var h := mesh.intersect_ray(p * S, Vector3.DOWN)
			if not h.is_empty():
				var c := of[int(h["face_index"])]
				all += 1
				pale += 1 if c.r > c.b and c.b / c.r > 0.42 else 0          # linen and ticking; the dyed cloths are blue or have hardly any blue
			w += 0.4
		u += 0.4
	return [pale, all]


func _covered(pf: Dictionary) -> void:
	var faces := (pf["mesh"] as ArrayMesh).get_faces()
	var said := _bare(faces)
	_ok(said.is_empty(), "FU7 walls and ceilings are covered (%d) %s" % [said.size(), str(said.slice(0, 6))])
	var less := PackedVector3Array()                             # the drovers' back wall without a hand's breadth of its boards
	for i in range(0, faces.size(), 3):
		var c := (faces[i] + faces[i + 1] + faces[i + 2]) / (3.0 * S)
		if not (c.x > -30.0 and c.x < -20.0 and c.y > 70.0 and c.y < 99.0 and c.z > -68.47 and c.z < -67.0):
			less.append_array([faces[i], faces[i + 1], faces[i + 2]])
	_ok(_bare(less).size() > _bare(faces).size() + 10, "FU7 PLANTED: a board taken away is told")


## Where a look from the middle of the three square rooms ends on or behind a wall's own plane, but for windows and the door.
func _bare(faces: PackedVector3Array) -> Array[String]:
	var mesh := TriangleMesh.new()
	mesh.create_from_faces(faces)
	var out: Array[String] = []
	for r: String in ["drovers", "marta", "merchant"]:
		var eye: Vector3 = IN_ROOM[r]
		var b: Array = Upper.ROOMS[r]
		var door: Array = Upper.DOORS[r]
		for i in 9000:
			var y := 0.9 - 1.8 * (float(i) + 0.5) / 9000.0
			var a := float(i) * 2.39996
			var h := mesh.intersect_ray(eye * S, Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y)))
			if h.is_empty():
				continue                                          # FU4 tells it
			var p: Vector3 = (h["position"] as Vector3) / S
			if _door_line(eye, p, door) and (p.z > -14.0 if int(door[3]) < 0 else p.z < 21.0):
				continue
			if p.y > Upper.TOP + 0.85:
				out.append("%s %s over the ceiling" % [r, p])
			if p.y < 61.0 or p.y > 99.5 or minf(minf(p.x - float(b[0]), float(b[1]) - p.x), minf(p.z - float(b[2]), float(b[3]) - p.z)) > 0.04:
				continue
			var lit := false
			for w: Array in Upper.PANES:
				var d := (p - (w[1] as Vector3)).abs()
				lit = lit or (w[0] == r and d.y < 12.6 and (d.x if absf((w[2] as Vector3).z) > 0.5 else d.z) < 9.0)
			if not lit:
				out.append("%s %s" % [r, p])
	return out


## Whether the look from `a` to `b` goes out by the doorway `q`.
static func _door_line(a: Vector3, b: Vector3, q: Array) -> bool:
	var z := float(int(q[2]) + int(q[3]))
	if absf(b.z - a.z) < 0.01:
		return false
	var at := a.lerp(b, (z - a.z) / (b.z - a.z))
	return at.x > float(q[0]) - 3.0 and at.x < float(q[1]) + 3.0 and at.y < 60.0 + Upper.DOOR_H + 1.0


func _day(pf: Dictionary) -> void:
	var drawn := (pf["mesh"] as ArrayMesh).generate_triangle_mesh()
	var panes: Array = pf.get("panes_up", [])
	var vol: VoxelVolume = pf["vol"]
	var glass := {}
	for g: int in Craft.new().pal.groups[&"pane"]:
		glass[g] = true
	var blind: Array[String] = []
	for p: Array in panes + [[Vector3(-40, 81.5, -68.5), Vector3.BACK, 7.5, 11.5]]:
		var at: Vector3 = p[0]
		var out := at - (p[1] as Vector3) * 2.5 + Vector3(2.0, 1.0, 2.0) * (Vector3.ONE - (p[1] as Vector3).abs())
		var seen := false
		for k in 4:
			var c := Vector3i((out + Vector3(0.5, 0, 0.5) - (p[1] as Vector3) * (float(k) - 1.0)).floor())
			seen = seen or glass.has(vol.get_voxel(c.x + C.x, c.y + _gy, c.z + C.z))
		if not seen:
			blind.append(str(at))
	_ok(panes.size() == 9 and blind.size() == 1, "FU5 each opening is glass (PLANTED: one in the bare wall is told) %s" % str(blind))
	var dark: Array[String] = []
	for r: String in Upper.ROOMS:
		if r == "alcove":
			continue
		var b: Array = Upper.ROOMS[r]
		var has := false
		for l: Dictionary in pf["lights"]:
			var q: Vector3 = (l["pos"] as Vector3) / S
			has = has or (q.y > 62.0 and q.x > float(b[0]) and q.x < float(b[1]) and q.z > float(b[2]) and q.z < float(b[3]) and bool(l.get("casts", false)))
		if not has:
			dark.append(r)
	_ok(dark.is_empty() and drawn != null, "FU5 no room without a lamp %s" % str(dark))


func _older(now: VoxelVolume) -> void:
	var old: VoxelVolume = Craft.new().build_prop("tavern_hall", 11, RoomsSwitch.OLD)["vol"]
	_ok(preload("res://tests/world/test_tavern_interior.gd").hash_of(old) == preload("res://tests/world/test_tavern_interior.gd").OLD_HALL, "FU6 an older journey's hall is what it was")
	var sz := now.get_size()
	var other: Array[String] = []
	for y in range(_gy + 56, sz.y):
		for z in sz.z:
			for x in sz.x:
				var lx := x - C.x
				var lz := z - C.z
				if lx >= -93 and lx <= 92 and lz >= -69 and lz <= 74 and y < _gy + 175:
					continue                          # within
				if (lx in range(24, 43)) and lz < -68 and y - _gy > 66 and y - _gy < 96:
					continue                          # the drovers' window
				if now.get_voxel(x, y, z) != old.get_voxel(x, y, z):
					other.append("(%d, %d, %d)" % [lx, y - _gy, lz])
	_ok(other.is_empty(), "FU6 from the street it is the same house (%d) %s" % [other.size(), str(other.slice(0, 8))])
