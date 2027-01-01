extends SceneTree
## A small house whose rooms are finely worked (HouseLook, HouseSkin), on the prefab itself; today the bakery:
##   godot --headless --path game --script res://tests/world/test_house_look.gd
## HL1. older journeys keep the house, to the voxel; in new ones the walls, the roof and the ground floor's furniture are the same;
## HL2. what it needs is there to be looked at on both floors, and on the ground floor one walks to each from the front door;
## HL3. nothing is drawn outside its walls. PLANTED: a corner in the street is told;
## HL4. nothing is drawn where one walks, on either floor. PLANTED: a bar across the room is told;
## HL5. each floor has its day and its own lamp, and the work is there on both;
## HL6. kept in the cache (JSON) and read again it is the same house.

const Craft := preload("res://world/grammar/voxel_craft.gd")
const CraftJob := preload("res://world/grammar/voxel_craft_job.gd")
const HomeDwellers := preload("res://world/grammar/home_dwellers.gd")
const HouseLook := preload("res://world/interiors/house_look.gd")
const HOUSES := {"cottage_sw": ["cottage", 21, ["counter", "oven", "trough", "flour", "bread", "keeper", "bed", "receipts", "larder", "chest", "cat"]]}  # theme-lint: ok (kinds of look)
const BODY := 4                          # voxels: half of one who walks
var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(yes: bool, what: String) -> void:
	print(("  ok   " if yes else "  FAIL ") + what)
	_bad += 0 if yes else 1


func _run() -> void:
	var homes := HomeDwellers.all()
	for id: String in HOUSES:
		_house(id, HOUSES[id], homes.get(id, {}))
	print("test_house_look: %s" % ("PASS" if _bad == 0 else "FAIL (%d)" % _bad))
	quit(0 if _bad == 0 else 1)


func _house(id: String, row: Array, home: Dictionary) -> void:
	print(id)
	_ok(not home.is_empty(), "%s has a home" % id)
	var craft := Craft.new()
	var old: Dictionary = craft.grow_structure(String(row[0]), int(row[1]), {"home": home})
	var one: Dictionary = craft.grow_structure(String(row[0]), int(row[1]), {"home": home, "rooms": RoomsSwitch.FIRST_PASS})
	var new: Dictionary = craft.grow_structure(String(row[0]), int(row[1]), {"home": home, "rooms": RoomsSwitch.UPPER_FLOOR})
	var a: VoxelVolume = old["vol"]
	var b: VoxelVolume = new["vol"]
	_ok(a.get_data() == (one["vol"] as VoxelVolume).get_data() and not (old["meta"] as Dictionary).has("fine"), "HL1 the first rooms and the first pass are one house, not worked")
	var meta: Dictionary = new["meta"]
	_ok(meta.has("fine"), "HL1 a new journey's is worked")
	if not meta.has("fine"):
		return
	var fine: Dictionary = meta["fine"]
	for p: Array in fine["pieces"]:
		print("    %s%s" % [p[0], "" if HouseLook.new().has_method(StringName("_draw" + String(p[0]))) else "  (left in voxels)"])
	var up: Array = []
	for r: Array in fine["rooms"]:
		if String(r[6]) == "up":
			up = r
	_ok(not up.is_empty(), "HL1 it has a loft")
	if up.is_empty():
		return
	var sz := b.get_size()
	var da := a.get_data()
	var db := b.get_data()
	var other := 0
	var outside := 0
	for i in db.size():
		if da[i] == db[i]:
			continue
		var x := i % sz.x
		var y := i / (sz.x * sz.z)
		var z := (i % (sz.x * sz.z)) / sz.x
		other += 1
		if not Rect2i(int(up[0]), int(up[1]), int(up[2]), int(up[3])).has_point(Vector2i(x, z)):
			outside += 1
	_ok(a.get_size() == sz and other > 0 and outside == 0, "HL1 only what stands within its walls changed (%d voxels, %d outside)" % [other, outside])
	var kinds := {}
	for l: Array in meta["looks"]:
		kinds[String(l[0])] = true
	for want: String in row[2]:
		_ok(kinds.has(want), "HL2 one gets to: %s" % want)
	var t0 := Time.get_ticks_msec()
	var pf: Dictionary = craft.finish_structure(new)
	var t1 := Time.get_ticks_msec()
	craft.finish_structure(old)
	print("  finished in %d ms, the old house in %d" % [t1 - t0, Time.get_ticks_msec() - t1])
	print("  corners and bytes on the card: %s, before %s" % [_weight(pf), _weight(craft.finish_structure(old))])
	var v := _worked(pf)
	var off := _off(meta)
	var box := AABB(Vector3(float(up[0]) - 0.7, 0.0, float(up[1]) - 0.7), Vector3(float(up[2]) + 1.4, 200.0, float(up[3]) + 1.4))
	for r2: Array in fine["rooms"]:
		box = box.merge(AABB(Vector3(float(r2[0]) - 0.7, 0.0, float(r2[1]) - 0.7), Vector3(float(r2[2]) + 1.4, 200.0, float(r2[3]) + 1.4)))
	# A brace lies within a finger of its wall; the sign hangs over the heads of who goes in, the counter stands clear of the door.
	var hung: Array = pf.get("street", [])
	var street := func(at: Vector3) -> bool:
		return not box.has_point(at * 16.0 - off) and not _by_a_body(new["vol"], at * 16.0 - off) and not hung.any(func(b2: AABB) -> bool: return b2.grow(0.01).has_point(at))
	var sill: Array = fine["door"]
	for b3: AABB in hung:
		_ok(b3.position.y * 16.0 - off.y > float(sill[1]) + 30.0, "HL7 what hangs in the street is over a head (%.1f over the sill)" % (b3.position.y * 16.0 - off.y - float(sill[1])))
	_ok(int(pf.get("braces", 0)) >= 2, "HL7 the braces outside are timbers, not steps (%d)" % int(pf.get("braces", 0)))
	var stops := 0
	for w3: Dictionary in pf.get("wares", []):
		if w3.has("body"):
			stops += 1
			var b4: AABB = w3["body"]
			var from := b4.position.x * 16.0 - off.x
			var gap := maxf(from - (float(sill[0]) + 0.5), float(sill[0]) + 0.5 - from - b4.size.x * 16.0) - float(sill[3]) * 0.5
			_ok(gap > 1.0, "HL7 the counter in the street leaves the door free (%.1f)" % gap)
	if String(fine.get("trade", "")) == "bakery":
		_ok(hung.size() == 1 and stops == 1 and (pf["wares"] as Array).size() == 2, "HL7 a sign, a counter, and a fuller rack in the morning (%d, %d, %d)" % [hung.size(), stops, (pf.get("wares", []) as Array).size()])
	var out_there := Array(v).filter(street)
	_ok(out_there.is_empty(), "HL3 nothing drawn outside (%d%s)" % [out_there.size(), "" if out_there.is_empty() else ", first %s" % (out_there[0] * 16.0 - off)])
	_ok(street.call((Vector3(float(up[0]) - 6.0, 20.0, float(up[1])) + off) / 16.0), "HL3 PLANTED: a corner in the street is told")
	var free := _reach(b, meta["looks"])
	var dr: Array = fine["door"]
	var gy := int((fine["rooms"] as Array)[0][4])
	var from_door := _reach(b, [["door", "", int(dr[0]), gy, int(dr[2]) - 10]])
	var lost: Array[String] = []
	for l3: Array in meta["looks"]:
		if int(l3[3]) == gy and not from_door.has(Vector3i(int(l3[2]), gy, int(l3[4]))):
			lost.append(String(l3[0]))
	_ok(from_door.size() > 200 and lost.is_empty(), "HL2 on the ground floor one walks to each from the front door %s" % str(lost))
	_ok(_in_the_way(v, free, off, new["vol"]) == "", "HL4 nothing drawn stands in a way %s" % _in_the_way(v, free, off, new["vol"]))
	var some: Vector3i = free.keys()[free.size() / 2]
	_ok(_in_the_way(PackedVector3Array([(Vector3(some) + Vector3(0.5, 14.0, 0.5) + off) / 16.0]), free, off, new["vol"]) != "", "HL4 PLANTED: a bar across the room is told")
	var high := 0
	for p2: Vector3 in v:
		high += 1 if p2.y * 16.0 - off.y > float(up[4]) + 0.2 else 0
	print("  %d corners below, %d above; %d and %d windows, %d lamps" % [v.size() - high, high, (pf["panes"] as Array).size(), (pf["panes_up"] as Array).size(), (pf["lights"] as Array).size()])
	_ok(high > 5000 and v.size() - high > 10000, "HL5 both floors are worked")
	_ok(not (pf["panes"] as Array).is_empty() and not (pf["panes_up"] as Array).is_empty(), "HL5 the day comes in on both")
	var lamps := [0, 0]
	for l2: Dictionary in pf["lights"]:
		lamps[1 if (l2["pos"] as Vector3).y * 16.0 - off.y > float(up[4]) else 0] += 1
	_ok(int(lamps[0]) > 0 and int(lamps[1]) > 0, "HL5 each floor has a lamp of its own %s" % str(lamps))
	var again: Dictionary = JSON.parse_string(JSON.stringify(meta))
	var pf2: Dictionary = craft.finish_structure({"vol": b, "meta": again})
	_ok(_worked(pf2) == v, "HL6 out of the cache it is the same")
	var kept := {}
	for key: String in pf:
		if key not in CraftJob.PF_META_SKIP:
			kept[key] = pf[key]
	_ok(CraftJob._pf_supported(kept), "HL6 the finished house is one the prefab cache keeps")
	var back: Variant = CraftJob._pf_decode(JSON.parse_string(JSON.stringify(CraftJob._pf_encode(kept), "", true, true)))
	_ok(back is Dictionary and back["cast"] == kept["cast"] and back["wares"] == kept["wares"], "HL6 and it comes back with its shadows and its wares")
	_ok(not CraftJob._pf_supported({"node": RID()}), "HL6 PLANTED: a thing the cache cannot keep is told")


func _off(meta: Dictionary) -> Vector3:
	return Vector3(-float(int(meta["lo"][0]) + int(meta["hi"][0]) + 1) * 0.5, -float(meta["y0"]), -float(int(meta["lo"][2]) + int(meta["hi"][2]) + 1) * 0.5)


## [corners, bytes] of a prefab's mesh.
func _weight(pf: Dictionary) -> Array:
	var m: ArrayMesh = pf["mesh"]
	var n := 0
	var bytes := 0
	for i in m.get_surface_count():
		n += m.surface_get_array_len(i)
		var f := m.surface_get_format(i)
		bytes += m.surface_get_array_len(i) * (RenderingServer.mesh_surface_get_format_vertex_stride(f, m.surface_get_array_len(i)) + RenderingServer.mesh_surface_get_format_normal_tangent_stride(f, m.surface_get_array_len(i)) \
			+ RenderingServer.mesh_surface_get_format_attribute_stride(f, m.surface_get_array_len(i))) + m.surface_get_array_index_len(i) * 4
	return [n, bytes]


## The corners of what FineCraft drew (its faces say so in UV.x).
func _worked(pf: Dictionary) -> PackedVector3Array:
	var m: ArrayMesh = pf["mesh"]
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		if not uv.is_empty() and uv[0].x < 0.0:
			return a[Mesh.ARRAY_VERTEX]
	return PackedVector3Array()


## Where one who came to the pieces can stand: {(x, floor, z)}, a body's half width free all round, from each look's own spot.
func _reach(vol: VoxelVolume, looks: Array) -> Dictionary:
	var fits := func(p: Vector3i) -> bool:
		for dz in range(-BODY, BODY + 1, 2):
			for dx in range(-BODY, BODY + 1, 2):
				if dx * dx + dz * dz <= 20:
					for y in range(4, 27, 3):
						if vol.get_voxel(p.x + dx, p.y + y, p.z + dz) != 0:
							return false
		return vol.get_voxel(p.x, p.y, p.z) == 0 and vol.get_voxel(p.x, p.y - 1, p.z) != 0
	var seen := {}
	var todo: Array[Vector3i] = []
	for l: Array in looks:
		var s := Vector3i(int(l[2]), int(l[3]), int(l[4]))
		if fits.call(s) and not seen.has(s):
			seen[s] = true
			todo.append(s)
	var head := 0
	while head < todo.size():
		var c := todo[head]
		head += 1
		for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
			if not seen.has(c + d) and fits.call(c + d):
				seen[c + d] = true
				todo.append(c + d)
	return seen


## The first of `v` that hangs where a body goes, farther than a finger (a voxel) from anything it would stop at.
func _in_the_way(v: PackedVector3Array, free: Dictionary, off: Vector3, vol: VoxelVolume) -> String:
	var levels := {}
	for f: Vector3i in free:
		levels[f.y] = true
	for p: Vector3 in v:
		var q := p * 16.0 - off
		for y: int in levels:
			if q.y > float(y) + 2.0 and q.y < float(y) + 26.0 and free.has(Vector3i(floori(q.x), y, floori(q.z))) and not _by_a_body(vol, q):
				return "at %s" % q
	return ""


func _by_a_body(vol: VoxelVolume, q: Vector3) -> bool:
	for y in range(floori(q.y - 1.0), floori(q.y + 1.0) + 1):
		for z in range(floori(q.z - 1.0), floori(q.z + 1.0) + 1):
			for x in range(floori(q.x - 1.0), floori(q.x + 1.0) + 1):
				if vol.get_voxel(x, y, z) != 0:
					return true
	return false
