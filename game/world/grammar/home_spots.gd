extends "res://world/grammar/own_room.gd"
## Cloud CT (docs/cloud/ct/RECIPE.md): where in a grown home there is room for what its people live by. The houses of a town are a few dozen
## shared prefabs, so what makes one home unlike the next cannot be grown into it: the prefab only says where things may stand, and
## HomeThings (townlife) sets them there, house by house (HouseRecipe).
##   meta["spots"]: [[slot "work" | "odd" | "kin", x, y, z, way x, way z, by x, by z]], the middle of each spot's floor, the way its front
##                  looks, and where one of the house stands beside it, out of the way of who comes to look (-1: there is no such place).
## A spot lies under the roof on level floor, its back to a wall, off the way in, off every place something else is used from; and whoever could
## walk anywhere in the room before still can. Runs on the craft worker on this house's own volume, writes nothing into it. No dice.

## Along the wall, out from it: voxels (1/16 m). The models of a slot are no larger (test_house_recipe HR4).
const SLOTS := {"work": Vector2i(20, 10), "odd": Vector2i(12, 8), "kin": Vector2i(12, 8)}
const ORDER: Array[String] = ["work", "odd", "kin"]
const BODY := 6                    # a body's half width and a hair
const FRONT := 10                  # so far out from a spot somebody can stand
const ASIDE := 13                   # a shoulder and a hand between two who stand
const LOST := 24                   # places a spot may cost beside those it stands on itself: a corner behind it
const CLEAR := 48                  # three metres: the open floor a room keeps, or as much as it had
const TIGHT := 40                  # two and a half
const MOST := 14                   # spots tried for a slot


static func mark(v: VoxelVolume, meta: Dictionary, pal: VoxelPalette) -> void:
	var o: RefCounted = new()
	o.call(&"_mark", v, meta, pal)


func _mark(v: VoxelVolume, meta: Dictionary, pal: VoxelPalette) -> void:
	vol = v
	sz = v.get_size()
	if not _read(meta, RoomAudit.solid_of(pal)):
		return
	stand = _reach()
	if stand.count(1) < SMALL:
		return                                 # a gate with a yard behind it
	if meta.has("spots"):                          # found before the house was furnished: only who stands where is still open
		_who_stands(meta["spots"])
		return
	var open := mini(_clear(), CLEAR)
	var taken: Array[Rect2i] = []
	for u: Array in meta.get("uses", []):       # where somebody stands to the fire, the bed, the stairs
		for t: Array in u[1]:
			taken.append(Rect2i(int(t[0]) - BODY, int(t[1]) - BODY, 2 * BODY + 1, 2 * BODY + 1))
	var off: Array = meta.get("off", [])
	if off.size() == 4:
		taken.append(Rect2i(int(off[0]), int(off[1]), int(off[2]), int(off[3])))
	for l: Array in meta.get("looks", []):
		if String(l[1]) == "g":
			taken.append(Rect2i(int(l[2]) - BODY, int(l[4]) - BODY, 2 * BODY + 1, 2 * BODY + 1))
	var out: Array = []
	for slot: String in ORDER:
		var row := _spot(SLOTS[slot], taken, open)
		if row.is_empty() and slot == "work" and open > TIGHT:      # where somebody works at home the room is smaller for it, as upstairs (HouseFill)
			open = TIGHT
			row = _spot(SLOTS[slot], taken, open)
		if row.is_empty():
			continue
		var r: Rect2i = row[0]
		var way: Vector2i = row[1]
		taken.append(r.grow(2))
		_cover(r)
		var mid := r.get_center()
		taken.append(Rect2i(mid + way * (r.size.x + r.size.y) / 4 - Vector2i(BODY, BODY), Vector2i(2 * BODY + 1, 2 * BODY + 1)))      # and nothing before its front
		out.append([slot, mid.x, level[mid.x + sz.x * mid.y], mid.y, way.x, way.y])
	_who_stands(out)
	if not out.is_empty():
		meta["spots"] = out


func _who_stands(rows: Array) -> void:
	for row0: Array in rows:                       # (nobody stands in a thing of another's)
		row0.resize(6)
		var size: Vector2i = SLOTS[String(row0[0])]
		var half := (size if int(row0[5]) != 0 else Vector2i(size.y, size.x)) / 2 + Vector2i(BODY - 1, BODY - 1)
		for z in range(maxi(int(row0[3]) - half.y, 0), mini(int(row0[3]) + half.y, sz.z)):
			for x in range(maxi(int(row0[1]) - half.x, 0), mini(int(row0[1]) + half.x, sz.x)):
				stand[x + sz.x * z] = 0
	var by: Array[Vector2i] = []
	for row: Array in rows:
		var b := _beside(Vector2i(int(row[1]), int(row[3])), Vector2i(int(row[4]), int(row[5])), SLOTS[String(row[0])], by)
		by.append(b)
		row.append_array([b.x, b.y])


## The reached place nearest to the thing at `mid` that leaves the floor before it free, and the places of the others.
func _beside(mid: Vector2i, way: Vector2i, size: Vector2i, others: Array[Vector2i]) -> Vector2i:
	var before := mid + way * (size.y / 2 + 12)
	var best := Vector2i(-1, -1)
	var least := INF
	for z in range(maxi(mid.y - 30, 0), mini(mid.y + 31, sz.z)):
		for x in range(maxi(mid.x - 30, 0), mini(mid.x + 31, sz.x)):
			var p := Vector2i(x, z)
			if stand[x + sz.x * z] == 0 or level[x + sz.x * z] != fy or roofed[x + sz.x * z] == 0 or Vector2(p - before).length() < ASIDE:
				continue
			if others.any(func(o: Vector2i) -> bool: return Vector2(p - o).length() < ASIDE) or _deep(p).y < 20 and _deep(p).x < 20:
				continue
			var far := Vector2(p - mid).length()
			if far < least:
				least = far
				best = p
	return best


## [its floor, the way it looks], [] where the house has no room for it. What is left of the reached floor is in `stand` afterwards.
func _spot(size: Vector2i, taken: Array[Rect2i], open: int) -> Array:
	var no_floor := _sums(roofed, sz.x, sz.z, 0)
	var no_air := _sums(air, sz.x, sz.z, 0)
	var used := _sums(stand, sz.x, sz.z, 1)
	var found: Array = []
	for back: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		var w := size.x if back.x == 0 else size.y
		var d := size.y if back.x == 0 else size.x
		for z in range(2, sz.z - d - 2, 2):
			for x in range(2, sz.x - w - 2, 2):
				var r := Rect2i(x, z, w, d)
				if _count(no_floor, r) > 0:
					continue
				var behind := Rect2i(r.position + (Vector2i(back.x * 2 if back.x < 0 else w, 0) if back.x != 0 else Vector2i(0, back.y * 2 if back.y < 0 else d)), Vector2i(2, d) if back.x != 0 else Vector2i(w, 2))
				if _count(no_air, behind) * 2 < behind.get_area():      # (the grid is two voxels wide: the wall may begin one further on)
					continue
				var before := Rect2i(r.position + (Vector2i(w if back.x < 0 else -FRONT, 0) if back.x != 0 else Vector2i(0, d if back.y < 0 else -FRONT)), Vector2i(FRONT, d) if back.x != 0 else Vector2i(w, FRONT))
				if _count(used, before) < 12 or taken.any(func(t: Rect2i) -> bool: return t.intersects(r)):
					continue
				var way_in := false
				for c: Vector2i in [r.position, Vector2i(r.end.x - 1, z), Vector2i(x, r.end.y - 1), r.end - Vector2i.ONE, r.get_center()]:
					var dp := _deep(c)
					way_in = way_in or dp.x < WAY_IN.x and dp.y < WAY_IN.y or dp.y < 6
				if way_in:
					continue
				found.append([_count(used, r.grow(BODY - 1)), x + z * sz.x, r, -back])
	found.sort()
	for k in mini(found.size(), MOST):
		var at := k if k < MOST / 2 else maxi(k, k * found.size() / MOST)
		var r2: Rect2i = found[at][2]
		if _level_at(r2) != fy:                # (not on a bed either, which one can step up on)
			continue
		var left := _without(r2.grow(BODY - 1))
		if left.is_empty():
			continue
		var was := roofed.duplicate()
		_cover(r2)
		var still := _clear() >= open
		roofed = was
		if not still:
			continue
		stand = left
		return [r2, found[at][3]]
	return []


func _cover(r: Rect2i) -> void:
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			roofed[x + sz.x * z] = 0


## The side of the largest square of open floor under the roof, as HouseRoom measures it; no more than CLEAR is asked.
func _clear() -> int:
	var row := PackedInt32Array()
	row.resize(sz.x + 1)
	var best := 0
	for z in sz.z:
		var corner := 0                        # the square that ends up and left of here
		for x in sz.x:
			var above := row[x + 1]
			row[x + 1] = 1 + mini(corner, mini(above, row[x])) if roofed[x + sz.x * z] == 1 else 0
			corner = above
			best = maxi(best, row[x + 1])
		if best >= CLEAR:
			return CLEAR
	return best


## The height its whole floor lies at, -1 where it does not lie level.
func _level_at(r: Rect2i) -> int:
	var y := level[r.position.x + sz.x * r.position.y]
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if level[x + sz.x * z] != y:
				return -1
	return y


## What of `stand` is still walked to when nobody can stand on `r`; empty when more is lost than that and a corner.
func _without(r: Rect2i) -> PackedByteArray:
	var can := stand.duplicate()
	var gone := 0
	for z in range(maxi(r.position.y, 0), mini(r.end.y, sz.z)):
		for x in range(maxi(r.position.x, 0), mini(r.end.x, sz.x)):
			gone += can[x + sz.x * z]
			can[x + sz.x * z] = 0
	var start := -1
	for k in range(4, 30):
		var p := door - out_d * k
		if _in(p) and can[p.x + sz.x * p.y] == 1:
			start = p.x + sz.x * p.y
			break
	if start < 0:
		return PackedByteArray()
	var left := PackedByteArray()
	left.resize(can.size())
	left[start] = 1
	var q := PackedInt32Array([start])
	var h := 0
	while h < q.size():
		var i := q[h]
		h += 1
		for n: int in [i + 1, i - 1, i + sz.x, i - sz.x]:      # (no reached place lies on the volume's rim: a body is wider)
			if n >= 0 and n < can.size() and can[n] == 1 and left[n] == 0 and absi(level[n] - level[i]) <= STEP:
				left[n] = 1
				q.append(n)
	return left if stand.count(1) - gone - q.size() <= LOST else PackedByteArray()
