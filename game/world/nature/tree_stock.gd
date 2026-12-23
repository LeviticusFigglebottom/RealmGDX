extends RefCounted
## The standing timber of the open world: which tree stands where, and trees that are taken away (felled) and given back.
## `world` is a ValleyWorld. Main thread only; every call works on the trees that are laid now, in Belorgard and on the pages.
##
##   near(world, pos, radius)        [{id, kind, pos, radius_m, height_m, xf}], the nearest first
##   of_hit(world, collider, shape)  the id of the tree a ray or a blade met ("" for none): collider and shape as the physics give them
##   take(world, id)                 the tree is gone: near, middle, far and shade, its body, and whoever looks for a tree
##   give_back(world, id)            it stands again
##   set_taken(world, ids)           the whole list at once, as a save has it; a tree whose page is laid later goes when it comes
##   taken(world)                    that list, sorted, for the save
##   take(world, id, true), give_back(world, id, true)
##                                   lent: a tree or shrub that makes way for a while (a camp's tents) and is in no save's list. One lent
##                                   twice is back when both have given it back; one that was felled meanwhile stays felled
##   near_shrubs(world, pos, radius) Belorgard's shrubs, stones and dead wood, rows as near gives them, for lending
##   near_lent(world, pos, radius)   what is lent there now, trees and shrubs
##   parts(world, id, cut_m)         {stump, trunk, crown}: meshes in the tree's own space (draw them with its `xf`), sawn through
##                                   level `cut_m` over its foot, both cuts closed with the wood inside
##
## An id is the kind and the place on the 1/16 m lattice every plant stands on ("oak_a@-512,1840"), so it is the same in every
## session of a world. A page without visuals lays no trees to look at and gives none here.

const Small := preload("res://world/nature/plant_meshes.gd")
const _META := &"tree_stock"
const FloraField := preload("res://world/nature/flora_field.gd")

var _world: WeakRef = null
var _lent := {}                       # id -> by how many it is lent; each of them is in _gone too
var _gone := {}                       # id -> the tree's Transform3D (null until its page has shown it)


static func of(world: Object) -> RefCounted:
	var ow: Object = world.get(&"overworld")
	if ow == null:
		return null
	if not ow.has_meta(_META):
		var made: RefCounted = (load("res://world/nature/tree_stock.gd") as GDScript).new()
		made.set(&"_world", weakref(world))
		ow.set_meta(_META, made)
	return ow.get_meta(_META)


static func id_of(kind: String, at: Vector3) -> String:
	var k := FloraField.spot(at.x, at.z)
	return "%s@%d,%d" % [kind, k.x, k.y]


static func spot_of(id: String) -> Vector2i:
	var p := id.get_slice("@", 1).split(",")
	return Vector2i(p[0].to_int(), p[1].to_int()) if p.size() == 2 else Vector2i(1 << 30, 0)


static func near(world: Object, pos: Vector3, radius: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ow: Object = world.get(&"overworld")
	if ow == null:
		return out
	var bank: Object = ow.get(&"bank")
	var hash: Dictionary = ow.get(&"_tree_hash")
	var c := VoxelOverworld.SHADOW_CELL_M
	for kind: String in hash:
		for cz in range(int(floor((pos.z - radius) / c)), int(floor((pos.z + radius) / c)) + 1):
			for cx in range(int(floor((pos.x - radius) / c)), int(floor((pos.x + radius) / c)) + 1):
				for xf: Transform3D in (hash[kind] as Dictionary).get(Vector2i(cx, cz), []):
					if Vector2(xf.origin.x - pos.x, xf.origin.z - pos.z).length() <= radius:
						out.append(_row(bank, kind, xf))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a["pos"] as Vector3).distance_squared_to(pos) < (b["pos"] as Vector3).distance_squared_to(pos))
	return out


static func _row(bank: Object, kind: String, xf: Transform3D) -> Dictionary:
	var k := xf.basis.x.length()
	var thick := 0.3
	var low := INF
	for bx: Array in bank.call(&"boxes_for", kind):           # the box that stands on the ground is the bole
		var foot := (bx[0] as Vector3).y - (bx[1] as Vector3).y * 0.5
		if foot < low - 0.01:
			low = foot
			thick = minf((bx[1] as Vector3).x, (bx[1] as Vector3).z) * 0.5
	var m: Mesh = bank.call(&"shadow_mesh_of", kind)
	return {"id": id_of(kind, xf.origin), "kind": kind, "pos": xf.origin, "radius_m": thick * k, "height_m": (m.get_aabb().end.y if m != null else 0.0) * k, "xf": xf}


static func near_shrubs(world: Object, pos: Vector3, radius: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ow: Object = world.get(&"overworld")
	if ow == null:
		return out
	for row: Array in (ow.get(&"home_shrubs") as Dictionary).values():
		var at := (row[1] as Transform3D).origin
		if Vector2(at.x - pos.x, at.z - pos.z).length() <= radius:
			out.append(_shrub_row(ow.get(&"bank"), String(row[0]), row[1]))
	return out


## What is lent there now, trees and shrubs: a second camp on the same ground borrows it as well.
static func near_lent(world: Object, pos: Vector3, radius: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ow: Object = world.get(&"overworld")
	if ow == null:
		return out
	var bank: Object = ow.get(&"bank")
	var stock := of(world)
	for id: String in stock.get(&"_lent"):
		var xf: Variant = (stock.get(&"_gone") as Dictionary).get(id)
		if xf is Transform3D and Vector2((xf as Transform3D).origin.x - pos.x, (xf as Transform3D).origin.z - pos.z).length() <= radius:
			var kind := id.get_slice("@", 0)
			out.append(_row(bank, kind, xf) if bool(bank.call(&"is_tree", kind)) else _shrub_row(bank, kind, xf))
	return out


static func _shrub_row(bank: Object, kind: String, xf: Transform3D) -> Dictionary:
	var k := xf.basis.x.length()
	var wide := 0.3
	var high := 0.0
	# What is drawn of it, not its body: a bush has none, and no tent is pitched in its leaves.
	for bx: Array in bank.call(&"spans_for", kind):
		var c := bx[0] as Vector3
		var h := (bx[1] as Vector3) * 0.5
		wide = maxf(wide, maxf(absf(c.x) + h.x, absf(c.z) + h.z))
		high = maxf(high, c.y + h.y)
	return {"id": id_of(kind, xf.origin), "kind": kind, "pos": xf.origin, "radius_m": wide * k, "height_m": high * k, "xf": xf}


static func of_hit(world: Object, collider: Object, shape: int) -> String:
	var body := collider as StaticBody3D
	if body == null or not String(body.name).begins_with("Flora_") or shape < 0:
		return ""
	var at := body.shape_owner_get_transform(body.shape_find_owner(shape)).origin
	var bank: Object = (world.get(&"overworld") as Object).get(&"bank")
	# A crown's box hangs over the foot, a limb's beside it: the tree is the one that has a box just there.
	for t in near(world, at, 7.0):
		for want: Vector3 in _middles(bank, String(t["kind"]), t["xf"]):
			if want.distance_squared_to(at) < 0.0004:
				return String(t["id"])
	return ""


static func _middles(bank: Object, kind: String, xf: Transform3D) -> PackedVector3Array:
	var out: PackedVector3Array = []
	for bx: Array in bank.call(&"boxes_for", kind):
		out.append(xf * (bx[0] as Vector3))
	return out


static func taken(world: Object) -> PackedStringArray:
	var lent: Dictionary = of(world).get(&"_lent")
	var out := PackedStringArray((of(world).get(&"_gone") as Dictionary).keys().filter(func(id: String) -> bool: return not lent.has(id)))
	out.sort()
	return out


static func set_taken(world: Object, ids: PackedStringArray) -> void:
	for had in taken(world):
		if not ids.has(had):
			give_back(world, had)
	for id in ids:
		take(world, id)


## True if the tree stood and is gone now. One that is not laid yet goes when its page comes (false).
## `lent`: true too if another has it lent already; false for a felled one, which is not to be given back.
static func take(world: Object, id: String, lent := false) -> bool:
	return bool(of(world).call(&"_lend" if lent else &"_take", id))


static func give_back(world: Object, id: String, lent := false) -> bool:
	return bool(of(world).call(&"_back_from" if lent else &"_give_back", id))


func _lend(id: String) -> bool:
	if _lent.has(id):
		_lent[id] = int(_lent[id]) + 1
		return true
	if _gone.has(id) or not id.contains("@"):
		return false
	_take(id)
	_lent[id] = 1
	return true


func _back_from(id: String) -> bool:
	if not _lent.has(id):                    # felled while it was lent
		return false
	_lent[id] = int(_lent[id]) - 1
	if int(_lent[id]) > 0:
		return false
	_lent.erase(id)
	return _give_back(id)


func _take(id: String) -> bool:
	if _lent.erase(id):                      # a save's list names it: felled from now on
		return false
	if _gone.get(id) != null or not id.contains("@"):
		return false
	_gone[id] = null
	_draw_without(id, true)
	return _lift(id)


## Out of the hash and out of the way: false while its page is not laid.
func _lift(id: String) -> bool:
	var ow: Object = (_world.get_ref() as Object).get(&"overworld")
	var kind := id.get_slice("@", 0)
	var spot := spot_of(id)
	var row: Array = _cell(ow, kind, spot)
	for i in row.size():
		var xf: Transform3D = row[i]
		if FloraField.spot(xf.origin.x, xf.origin.z) == spot:
			row.remove_at(i)
			_gone[id] = xf
			_solid(id, xf, false)
			return true
	var shrubs: Dictionary = ow.get(&"home_shrubs")
	if shrubs.has(spot) and String(shrubs[spot][0]) == kind:
		_gone[id] = shrubs[spot][1]
		shrubs.erase(spot)
		_solid(id, _gone[id], false)
		return true
	return false


func _give_back(id: String) -> bool:
	if not _gone.has(id) or _lent.has(id):
		return false
	var xf: Variant = _gone[id]
	_gone.erase(id)
	_draw_without(id, false)
	if not xf is Transform3D:
		return false
	var ow: Object = (_world.get_ref() as Object).get(&"overworld")
	var kind := id.get_slice("@", 0)
	if not bool((ow.get(&"bank") as Object).call(&"is_tree", kind)):
		(ow.get(&"home_shrubs") as Dictionary)[spot_of(id)] = [kind, xf]
		_solid(id, xf, true)
		return true
	var cells: Dictionary = (ow.get(&"_tree_hash") as Dictionary).get(kind, {})
	var at := (xf as Transform3D).origin
	var c := VoxelOverworld.SHADOW_CELL_M
	var key := Vector2i(int(floor(at.x / c)), int(floor(at.z / c)))
	if cells.has(key) and not (cells[key] as Array).has(xf):             # else its page is away and brings it itself
		(cells[key] as Array).append(xf)
		_solid(id, xf, true)
	return true


## A page has laid trees of `kind`: the taken ones among them go. (VoxelOverworld.add_shadow_trees, after their bodies.)
func laid(kind: String, cells: Dictionary) -> void:
	for id: String in _gone:
		if id.get_slice("@", 0) == kind:
			var s := spot_of(id)
			var c := VoxelOverworld.SHADOW_CELL_M * 16.0
			if cells.has(Vector2i(int(floor(float(s.x) / c)), int(floor(float(s.y) / c)))):
				_lift(id)


func _cell(ow: Object, kind: String, s: Vector2i) -> Array:
	var c := VoxelOverworld.SHADOW_CELL_M * 16.0
	return ((ow.get(&"_tree_hash") as Dictionary).get(kind, {}) as Dictionary).get(Vector2i(int(floor(float(s.x) / c)), int(floor(float(s.y) / c))), [])


func _draw_without(id: String, on: bool) -> void:
	var ff: FloraField = (_world.get_ref() as Object).get(&"overworld").get(&"field_nodes")
	if ff != null:
		ff.leave_out(spot_of(id), on)


func _solid(id: String, xf: Transform3D, on: bool) -> void:
	var world: Object = _world.get_ref()
	var ow: Node = world.get(&"overworld")
	var want := _middles(ow.get(&"bank"), id.get_slice("@", 0), xf)
	for b in _bodies(world, ow, xf.origin):
		for o in b.get_shape_owners():
			var at := b.shape_owner_get_transform(o).origin
			for w in want:
				if w.distance_squared_to(at) < 0.0004:
					b.shape_owner_set_disabled(o, not on)
					break


static func _bodies(world: Object, ow: Node, at: Vector3) -> Array[StaticBody3D]:
	var out: Array[StaticBody3D] = []
	var pager: Object = world.get(&"region")
	var b: Object = pager.call(&"block_at", at.x, at.z) if is_instance_valid(pager) else null
	if b != null:
		var o: Vector2 = (b.get(&"rect") as Rect2).position
		var tk := int((at.z - o.y) / RegionPager.FLORA_BODY_M) * 4 + int((at.x - o.x) / RegionPager.FLORA_BODY_M)
		for body: StaticBody3D in b.get(&"bodies"):
			if is_instance_valid(body) and String(body.name).begins_with("Flora_%d_" % tk):
				out.append(body)
		return out
	for path: NodePath in [^"FloraCollision", ^"FloraWood"]:
		var root := ow.get_node_or_null(path)
		if root != null:
			for body2: StaticBody3D in root.get_children():
				if String(body2.name).begins_with("Flora_%d_%d" % [int((at.x + 256.0) / VoxelOverworld.REGION_M), int((at.z + 256.0) / VoxelOverworld.REGION_M)]):
					out.append(body2)
	return out


# ---- the felled tree

static func parts(world: Object, id: String, cut_m: float) -> Dictionary:
	var bank: Object = (world.get(&"overworld") as Object).get(&"bank")
	var m: Mesh = bank.call(&"shadow_mesh_of", id.get_slice("@", 0))
	if m == null or m.get_surface_count() == 0:
		return {}
	var k := 1.0
	var gone: Variant = (of(world).get(&"_gone") as Dictionary).get(id)
	if gone is Transform3D:
		k = (gone as Transform3D).basis.x.length()
	else:
		for xf: Transform3D in (of(world) as Object).call(&"_cell", world.get(&"overworld"), id.get_slice("@", 0), spot_of(id)):
			if FloraField.spot(xf.origin.x, xf.origin.z) == spot_of(id):
				k = xf.basis.x.length()
	return sawn(m, cut_m / maxf(k, 0.01))


## A tree's mesh as three: the wood under y, the wood over it, and the leaves. The two cuts are closed.
static func sawn(m: Mesh, y: float) -> Dictionary:
	return as_meshes(sawn_arrays(m.surface_get_arrays(0), y), m.surface_get_material(0))


## The pieces as meshes. On the main thread: a mesh is made and read there only, or the two threads wait for each other.
static func as_meshes(parts: Dictionary, mat: Material) -> Dictionary:
	var out := {}
	for part: String in parts:
		if parts[part] == null:
			out[part] = null
			continue
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts[part])
		am.surface_set_material(0, mat)
		out[part] = am
	return out


## The work of it, on numbers alone: this may be done on a worker.
static func sawn_arrays(arr: Array, y: float) -> Dictionary:
	var out := {}
	var tools := {}
	for part: String in ["stump", "trunk", "crown"]:  # theme-lint: ok (a tree's crown)
		tools[part] = Soup.new()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var u: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var w: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2] if arr[Mesh.ARRAY_TEX_UV2] is PackedVector2Array else PackedVector2Array()
	if w.is_empty():
		w.resize(v.size())
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
	if ix.is_empty():                    # a piece sawn before has no list of corners
		ix.resize(v.size())
		for i0 in v.size():
			ix[i0] = i0
	var rim: PackedVector3Array = []
	for t in range(0, ix.size(), 3):
		var tri: Array = []
		for j in 3:
			var i := ix[t + j]
			tri.append([v[i], n[i], c[i], u[i], w[i]])
		if (tri[0][3] as Vector2).y < 1.5 and (tri[0][3] as Vector2).y > 0.5:
			_put(tools["crown"], tri)  # theme-lint: ok (a tree's crown)
			continue
		var low: Array = []
		var high: Array = []
		for j in 3:
			var a: Array = tri[j]
			var b: Array = tri[(j + 1) % 3]
			var da := (a[0] as Vector3).y - y
			var db := (b[0] as Vector3).y - y
			(low if da <= 0.0 else high).append(a)
			if (da <= 0.0) != (db <= 0.0):
				var s := da / (da - db)
				var mid: Array = [(a[0] as Vector3).lerp(b[0], s), (a[1] as Vector3).lerp(b[1], s), (a[2] as Color).lerp(b[2], s), (a[3] as Vector2).lerp(b[3], s), (a[4] as Vector2).lerp(b[4], s)]
				low.append(mid)
				high.append(mid)
				rim.append(mid[0])
		for side: Array in [[low, "stump"], [high, "trunk"]]:
			var poly: Array = side[0]
			for j2 in range(1, poly.size() - 1):
				_put(tools[side[1]], [poly[0], poly[j2], poly[j2 + 1]])
	if rim.size() >= 6:
		var mid2 := Vector3.ZERO
		for p in rim:
			mid2 += p
		mid2 /= float(rim.size())
		for i in range(0, rim.size() - 1, 2):
			for up: float in [1.0, -1.0]:
				var a2 := rim[i]
				var b2 := rim[i + 1]
				if ((b2 - a2).cross(mid2 - a2).y > 0.0) == (up > 0.0):       # clockwise from the side one looks at it
					var keep := a2
					a2 = b2
					b2 = keep
				var tri2: Array = []
				for q: Vector3 in [a2, b2, mid2]:
					tri2.append([q, Vector3(0.0, up, 0.0), Small.pc("heartwood", 0) if q != mid2 else Small.pc("heartwood", 0).darkened(0.25), Vector2(0.0, 0.0), Vector2.ZERO])
				_put(tools["stump" if up > 0.0 else "trunk"], tri2)
	for part2: String in tools:
		var d: Soup = tools[part2]
		if d.v.is_empty():
			out[part2] = null
			continue
		var a3: Array = []
		a3.resize(Mesh.ARRAY_MAX)
		a3[Mesh.ARRAY_VERTEX] = d.v
		a3[Mesh.ARRAY_NORMAL] = d.n
		a3[Mesh.ARRAY_COLOR] = d.c
		a3[Mesh.ARRAY_TEX_UV] = d.u
		a3[Mesh.ARRAY_TEX_UV2] = d.w
		out[part2] = a3
	return out


class Soup:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var w := PackedVector2Array()


static func _put(d: Soup, tri: Array) -> void:
	for p: Array in tri:
		d.v.append(p[0])
		d.n.append(p[1])
		d.c.append(p[2])
		d.u.append(p[3])
		d.w.append(p[4])
