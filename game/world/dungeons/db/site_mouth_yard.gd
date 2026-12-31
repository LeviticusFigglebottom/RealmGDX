class_name SiteMouthYard
extends RefCounted
## What somebody has left standing before one mouth (docs/cloud/db/MOUTHS.md): laid into the grown piece, inside the ground its row in the
## table already takes, so that neither the piece nor any other mouth moves for it. The place says which (`yard` of an idea, composer.json).
##   oil_cart   a handcart set down on its shafts with one cask on it, and the empty casks that came up on it before
## Pure and worker-safe.

const HOOP := &"iron"                   # theme-lint: ok (a voxel group of the palette)
const WAY := 9                         # voxels kept clear on either side of the way in


## The yard of a place SiteComposer laid out ("made_<idea>_<seed>"), "" for one that has none.
static func of(made: String) -> String:
	var w := SiteComposer.parts(made)
	return String(((SiteComposer.data().get("ideas", {}) as Dictionary).get(String(w.get("idea", "")), {}) as Dictionary).get("yard", "")) if not w.is_empty() else ""


## `b`: a grown piece; `half`: its row's half extents in voxels. Returns what found a place: [{what, at}].
static func lay(b: Dictionary, yard: String, half: Vector2i) -> Array:
	var out: Array = []
	if yard != "oil_cart":   # theme-lint: ok (the id of what lies there)
		return out
	var P := _Yard.new(b, half)
	var cart := P.find(Vector2i(10, 18), Vector2i(int(b.size.x) / 2 + int(b.way_w) / 2 + 26, int(b.size.z) - 30))
	if cart.x < 0:
		return out
	P.cart(cart)
	out.append({what = "cart", at = cart})   # theme-lint: ok (the id of what lies there)
	for i in 5:
		var lying := i % 2 == 1
		var at := P.find(Vector2i(8, 6) if lying else Vector2i(6, 6), cart + Vector2i(0, -22 if i < 3 else 24))
		if at.x < 0:
			continue
		P.cask(at, lying)
		out.append({what = "cask", at = at})
	return out


class _Yard:
	var vol: VoxelVolume
	var pal: VoxelPalette
	var G := 0
	var cx := 0
	var way := 0
	var lo := Vector2i.ZERO
	var hi := Vector2i.ZERO
	var taken: Array[Rect2i] = []

	func _init(b: Dictionary, half: Vector2i) -> void:
		vol = b.volume
		pal = b.pal
		G = int(b.ground_y)
		cx = int(b.size.x) / 2
		way = int(b.way_w) / 2 + WAY
		var c := Vector2i(cx, int(b.size.z) / 2)
		lo = (c - half + Vector2i(2, 2)).max(Vector2i(3, 3))
		hi = (c + half - Vector2i(2, 2)).min(Vector2i(int(b.size.x) - 3, int(b.size.z) - 3))

	## The free ground nearest `near` for a thing of these half extents; (-1, -1) for none.
	func find(e: Vector2i, near: Vector2i) -> Vector2i:
		var best := Vector2i(-1, -1)
		var bd := INF
		for z in range(lo.y + e.y, hi.y - e.y, 3):
			for x in range(lo.x + e.x, hi.x - e.x, 3):
				var d := Vector2(x - near.x, z - near.y).length()
				if d < bd and absi(x - cx) > way + e.x and _free(Rect2i(Vector2i(x, z) - e, e * 2)):
					bd = d
					best = Vector2i(x, z)
		if best.x >= 0:
			var r := Rect2i(best - e, e * 2)
			taken.append(r.grow(2))
			vol.fill_box(Vector3i(r.position.x, G, r.position.y), Vector3i(r.end.x, G + 7, r.end.y), 0)      # the grass he stands it on
		return best

	func _free(r: Rect2i) -> bool:
		if taken.any(func(t: Rect2i) -> bool: return t.intersects(r)):
			return false
		for z in range(r.position.y, r.end.y + 1, 2):
			for x in range(r.position.x, r.end.x + 1, 2):
				var t := vol.get_column_top(x, z)
				if t < G - 2 or t > G + 5 or vol.get_voxel(x, G - 3, z) == 0:
					return false
		return true

	func put(x: int, y: int, z: int, g: StringName) -> void:
		vol.set_voxel(x, G + y, z, pal.ppick(g, x, y, z))

	func box(a: Vector3i, e: Vector3i, g: StringName) -> void:
		for y in range(a.y, e.y):
			for z in range(a.z, e.z):
				for x in range(a.x, e.x):
					put(x, y, z, g)

	## Two wheels, a bed of planks with low sides, and its two shafts down in the grass toward the way out.
	func cart(c: Vector2i) -> void:
		for z in range(-9, 8):
			var y := 7 + (1 if z < -4 else 0) - (1 if z > 3 else 0)       # it leans on its shafts
			box(Vector3i(c.x - 6, y, c.y + z), Vector3i(c.x + 7, y + 1, c.y + z + 1), &"plank")
			for x: int in [-6, 6]:
				box(Vector3i(c.x + x, y + 1, c.y + z), Vector3i(c.x + x + 1, y + 4, c.y + z + 1), &"wood")
			if z == -9:
				box(Vector3i(c.x - 6, y, c.y + z), Vector3i(c.x + 7, y + 4, c.y + z + 1), &"wood")
		for s: int in [-8, 8]:
			for dy in range(-6, 7):
				for dz in range(-6, 7):
					var r := Vector2(dy, dz).length()
					if r <= 6.3 and (r > 4.7 or r < 1.3 or absi(dy) == absi(dz) or dy == 0 or dz == 0):
						put(c.x + s, 6 + dy, c.y - 2 + dz, HOOP if r > 5.5 else &"wood")
		box(Vector3i(c.x - 8, 6, c.y - 2), Vector3i(c.x + 9, 7, c.y - 1), &"wood")
		for x2: int in [-5, 5]:
			for k in 12:
				var y2 := maxi(0, 6 - k * 6 / 10)
				box(Vector3i(c.x + x2, y2, c.y + 7 + k), Vector3i(c.x + x2 + 1, y2 + 1, c.y + 8 + k), &"wood")
		box(Vector3i(c.x - 5, 0, c.y + 17), Vector3i(c.x + 6, 1, c.y + 18), &"wood")
		_round(Vector3i(c.x, 13, c.y - 3), 0, true)

	func cask(c: Vector2i, lying: bool) -> void:
		_round(Vector3i(c.x, 5 if lying else 0, c.y), 0 if lying else 1, lying)

	## A cask with two hoops; its head is out and it is black inside. axis 0: along x, 1: upright.
	func _round(c: Vector3i, axis: int, lying: bool) -> void:
		for t in 12:
			var bulge := 4.6 if t < 2 or t > 9 else 5.2
			for u in range(-5, 6):
				for v in range(-5, 6):
					var r := Vector2(u, v).length()
					if r > bulge:
						continue
					var hoop := t == 2 or t == 9
					var g: StringName = &"dark" if r < bulge - 1.5 and t > 1 else (HOOP if hoop and r > bulge - 1.1 else &"wood")
					if t > 8 and r < bulge - 1.5:                     # the open end
						continue
					if lying:
						put(c.x - 6 + t, c.y + u, c.z + v, g)
					else:
						put(c.x + u, c.y + t, c.z + v, g)
