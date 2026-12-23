class_name DoorFit
extends RefCounted
## A front door a person, and a person behind them, can walk through: the builders of the old set (M4 to M12) leave a doorway of
## twelve to fifteen voxels, and their open leaf stands in it. In a region's settlement the doorway is made WIDE voxels clear: the
## cheeks give way evenly, the leaf and whatever leans in the way go back against the wall, and the sill is drawn out under it.
## Belorgard's buildings never come here (VoxelCraft.grow_structure calls it only for a settlement's own).

const WIDE := 16                 # 1 m
const HEAD := 28
const DEEP := 14                 # as far in as an open leaf stands


## Kinds whose room was a metre and a half between the counter and the wall: bays (a metre each) more along the front and in
## depth, for a settlement's own. The furniture keeps to its walls, so the floor in the middle grows.
const ROOMIER := {
	&"smithy": Vector2i(1, 1), &"trading_post": Vector2i(1, 1), &"bakery": Vector2i(1, 1), &"toll_house": Vector2i(1, 1), &"brewery": Vector2i(1, 1), &"armourer": Vector2i(1, 1),
	&"apothecary": Vector2i(1, 1), &"warehouse": Vector2i(1, 1), &"courthouse": Vector2i(1, 1), &"barracks": Vector2i(1, 1), &"manor_house": Vector2i(1, 1), &"fishery": Vector2i(1, 1),
	&"sawmill": Vector2i(1, 1), &"charcoal_camp": Vector2i(1, 1), &"fortified_manor": Vector2i(1, 1), &"granary": Vector2i(1, 1),
}


## A plan (what the builders' plan_for gave) with its room, and the lot for it.
static func roomy(plan: Dictionary, kind: StringName) -> void:
	var more: Vector2i = ROOMIER.get(kind, Vector2i.ZERO)
	if more != Vector2i.ZERO:
		plan["roomier"] = more
		plan["lot_size"] = (plan["lot_size"] as Vector3i) + Vector3i(more.x, 0, more.y) * 16


## A front with that many bays more: plain ones, beside the last on each wall.
static func wider(facade: Dictionary, more: Vector2i) -> Dictionary:
	var out := facade.duplicate(true)
	for wall: String in ["south", "north", "west", "east"]:
		var bays: Array = out.get(wall, [])
		if bays.size() > 1:
			for _i in (more.x if wall in ["south", "north"] else more.y):
				bays.insert(bays.size() - 1, "window" if wall == "south" else "plain")
	return out


## Widens the doorway at meta.door. Returns how many voxels it gave (0: it was wide enough, or there is none).
static func widen(vol: VoxelVolume, meta: Dictionary) -> int:
	if not meta.has("door"):
		return 0
	var at := Vector3i(int(meta["door"][0]), int(meta["door"][1]), int(meta["door"][2]))
	var out_dir := Vector2i(0, 1)
	if meta.has("door_n"):
		out_dir = Vector2i(int(meta["door_n"][0]), int(meta["door_n"][2]))
	if absi(out_dir.x) + absi(out_dir.y) != 1:
		return 0
	var side := Vector2i(absi(out_dir.y), absi(out_dir.x))
	var fy := HouseRoom.floor_at(vol, at, out_dir, int(meta.get("gy", -1)))
	if fy < 0:
		return 0
	# The narrowest of the way in, over the wall's depth and a little beyond.
	var lo := -99
	var hi := 99
	for q in range(-1, 8):
		var p := Vector2i(at.x, at.z) - out_dir * q
		if not _free(vol, p, fy):
			return 0
		var l := 0
		var r := 0
		while l > -WIDE and _free(vol, p + side * (l - 1), fy):
			l -= 1
		while r < WIDE and _free(vol, p + side * (r + 1), fy):
			r += 1
		lo = maxi(lo, l)
		hi = mini(hi, r)
	var need := WIDE - (hi - lo + 1)
	if need <= 0 or need > 8:
		return 0
	var a := lo - need / 2
	var b := a + WIDE - 1
	var was := {}                               # the columns that gave way in the row before: a leaf goes on in the same one
	for q2 in range(-1, DEEP):
		var o := Vector2i(at.x, at.z) - out_dir * q2
		var gave := {}
		for e: Array in [[lo, a, -1], [hi, b, 1]]:
			var u := int(e[0])
			var to := int(e[1])
			var d := int(e[2])
			while u != to:
				var from := o + side * u            # the open column beside it: its height is this one's too
				u += d
				var c := o + side * u
				if _free(vol, c, fy) or (q2 >= 8 and not was.has(u)):
					continue
				var top := fy
				while top < vol.get_size().y and top < fy + 64 and vol.get_voxel(from.x, top, from.y) == 0:
					top += 1
				top = maxi(top, fy + HEAD)
				var back := o + side * (to + d)     # against the wall
				for y in range(fy, top):
					var v := vol.get_voxel(c.x, y, c.y)
					if v != 0 and q2 >= 1 and vol.get_voxel(back.x, y, back.y) == 0:
						vol.set_voxel(back.x, y, back.y, v)
					vol.set_voxel(c.x, y, c.y, 0)
				if vol.get_voxel(c.x, fy - 1, c.y) == 0:
					vol.set_voxel(c.x, fy - 1, c.y, vol.get_voxel(from.x, fy - 1, from.y))
				gave[u] = true
		was = gave
	return need


static func _free(vol: VoxelVolume, p: Vector2i, fy: int) -> bool:
	var sz := vol.get_size()
	if p.x < 0 or p.y < 0 or p.x >= sz.x or p.y >= sz.z:
		return true
	# A step this side of the sill is walked over (HouseRoom.STEP).
	for y in range(fy + HouseRoom.STEP, mini(fy + HEAD, sz.y)):
		if vol.get_voxel(p.x, y, p.y) != 0:
			return false
	return true
