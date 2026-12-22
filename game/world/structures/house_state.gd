class_name HouseState
extends RefCounted
## A finished house as TownMarks says it is to be drawn: "scorched", "burnt" or "scaffold", a pass over its volume (any
## grammar's). FireDamagePass (STYLE_RULES 8) decides what each material becomes; here is what makes it a house that
## burned down rather than a clean frame: the walls stand blackened to a ragged height, the roof has fallen in at one end
## and its beams lean where they fell; and, being raised again, new timber behind poles and planks with no roof yet.
## Deterministic by the building's seed; nothing is drawn from a RNG stream. A house without a state is never touched.

const STATES: Array[StringName] = [&"scorched", &"burnt", &"scaffold"]
const WALL_KEEP := Vector2i(7, 26)      # voxels of blackened wall left over the floor, ragged
const DECK_EVERY := 30                  # voxels between the scaffold's planks
const POLE_EVERY := 22


static func apply(vol: VoxelVolume, pal: VoxelPalette, materials: Dictionary, state: StringName, seed: int) -> Dictionary:
	if not STATES.has(state) or vol == null:
		return {}
	if pal == null:
		pal = VoxelPalette.new(&"cottage")     # a cottage's volume is bound to this one and carries none (VoxelCraftJob)
	var groups := FireDamagePass.groups_for(materials, pal)
	match state:
		&"scorched":
			return FireDamagePass.apply(vol, pal, groups, state, seed)
		&"burnt":
			return _burnt(vol, pal, groups, seed)
	return _scaffold(vol, pal, groups, seed)


static func _lut(groups: Dictionary) -> PackedByteArray:
	var lut := PackedByteArray()
	lut.resize(256)
	for cls: int in groups:
		for id: Variant in groups[cls]:
			if int(id) > 0 and int(id) < 256:
				lut[int(id)] = cls
	return lut


## The plaster's span and the box of everything the fire can take: {lo, hi, wall_lo, wall_hi} or {} for a house of stone.
static func _span(data: PackedByteArray, sz: Vector3i, lut: PackedByteArray) -> Dictionary:
	var layer := sz.x * sz.z
	var lo := sz
	var hi := Vector3i(-1, -1, -1)
	var wl := sz.y
	var wh := -1
	var roof := sz.y
	for i in data.size():
		var c := lut[data[i]]
		if c == FireDamagePass.C_NONE:
			continue
		var y := i / layer
		var r := i - y * layer
		var p := Vector3i(r % sz.x, y, r / sz.x)
		lo = Vector3i(mini(lo.x, p.x), mini(lo.y, p.y), mini(lo.z, p.z))
		hi = Vector3i(maxi(hi.x, p.x), maxi(hi.y, p.y), maxi(hi.z, p.z))
		if c == FireDamagePass.C_PLASTER:
			wl = mini(wl, y)
			wh = maxi(wh, y)
		elif c == FireDamagePass.C_THATCH:
			roof = mini(roof, y)
	if hi.x < 0:
		return {}
	if wh < 0:
		wl = lo.y
		wh = lo.y + (hi.y - lo.y) / 2
	# the eave: where the roof begins (a gable's plaster goes on up to the ridge)
	return {lo = lo, hi = hi, wall_lo = wl, wall_hi = maxi(wl + 8, mini(wh, roof + 5))}


static func _burnt(vol: VoxelVolume, pal: VoxelPalette, groups: Dictionary, seed: int) -> Dictionary:
	var sz := vol.get_size()
	var lut := _lut(groups)
	var was := vol.get_data()
	var sp := _span(was, sz, lut)
	var res := FireDamagePass.apply(vol, pal, groups, &"burnt", seed)
	if sp.is_empty():
		return res
	var soot: Array = pal.groups.get(&"soot", [])
	var chr: Array = pal.groups.get(&"char", soot)
	var layer := sz.x * sz.z
	var lo: Vector3i = sp.lo
	var hi: Vector3i = sp.hi
	var wall_lo := int(sp.wall_lo)
	var eave := int(sp.wall_hi)
	var data := vol.get_data()
	# the walls: blackened, to a height that wanders along them
	var kept := 0
	for y in range(wall_lo, mini(eave, wall_lo + WALL_KEEP.y) + 1):
		for z in range(lo.z, hi.z + 1):
			for x in range(lo.x, hi.x + 1):
				var i := x + sz.x * (z + sz.z * y)
				if lut[was[i]] != FireDamagePass.C_PLASTER:
					continue
				var top := WALL_KEEP.x + int(VoxelVolume.value_noise(x / 11.0 + seed % 97, z / 11.0, 61) * (WALL_KEEP.y - WALL_KEEP.x)) - int(FireDamagePass._h(x + z * 512, seed) & 1)
				if y - wall_lo <= top:
					data[i] = int(soot[FireDamagePass._h(i, seed) % soot.size()])
					kept += 1
	# the roof is down at one end: its rafters are gone from there ...
	var along_x := hi.x - lo.x >= hi.z - lo.z
	var len := (hi.x - lo.x) if along_x else (hi.z - lo.z)
	var far_end := (seed & 1) == 1
	var cut := len * (50 + FireDamagePass._h(7, seed) % 20) / 100
	var fell := 0
	for y in range(eave + 1, hi.y + 1):
		for z in range(lo.z, hi.z + 1):
			for x in range(lo.x, hi.x + 1):
				var a := (x - lo.x) if along_x else (z - lo.z)
				if far_end:
					a = len - a
				if a > cut - (y - eave) / 3 + (FireDamagePass._h((x if along_x else z) / 5, seed + 3) % 9):
					continue
				var i := x + sz.x * (z + sz.z * y)
				if lut[was[i]] == FireDamagePass.C_TIMBER and data[i] != 0:
					data[i] = 0
					fell += 1
	# ... and lean in the room, charred, from the wall's head to the floor
	var wide := (hi.z - lo.z) if along_x else (hi.x - lo.x)
	for b in 7:
		var h := FireDamagePass._h(b * 31 + 5, seed)
		var a0 := cut * (10 + h % 80) / 100
		var a1 := clampi(a0 + (h >> 7) % 25 - 12, 4, len - 4)
		if far_end:
			a0 = len - a0
			a1 = len - a1
		var c0 := 8 if (h >> 12) & 1 else wide - 8
		var c1 := wide / 2 + (h >> 14) % maxi(2, wide / 4) * (1 if c0 < wide / 2 else -1)
		var y0 := wall_lo + (eave - wall_lo) * (45 + (h >> 17) % 50) / 100
		var p0 := Vector3(a0, y0, c0)
		var p1 := Vector3(a1, wall_lo, c1)
		var n := int(p0.distance_to(p1)) * 2
		for k in n + 1:
			var p := p0.lerp(p1, float(k) / maxf(1.0, n))
			for q: Vector3i in [Vector3i.ZERO, Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, 0, 1), Vector3i(1, 1, 0), Vector3i(0, 1, 1)]:
				var v := Vector3i(roundi(p.x), roundi(p.y), roundi(p.z)) + q
				var x := lo.x + (v.x if along_x else v.z)
				var z := lo.z + (v.z if along_x else v.x)
				if x < 0 or z < 0 or v.y < 0 or x >= sz.x or z >= sz.z or v.y >= sz.y:
					continue
				var i := x + sz.x * (z + sz.z * v.y)
				if data[i] == 0:
					data[i] = int(chr[FireDamagePass._h(i, seed) % chr.size()])
	vol.set_data(data)
	res["walls"] = kept
	res["fallen"] = fell
	return res


static func _scaffold(vol: VoxelVolume, pal: VoxelPalette, groups: Dictionary, seed: int) -> Dictionary:
	var sz := vol.get_size()
	var lut := _lut(groups)
	var data := vol.get_data()
	var sp := _span(data, sz, lut)
	var wood: Array = groups[FireDamagePass.C_TIMBER]
	var fresh: Array = pal.groups.get(&"freshoak", wood)      # new timber, pale yet
	if sp.is_empty() or wood.is_empty():
		return {}
	var lo: Vector3i = sp.lo
	var hi: Vector3i = sp.hi
	var wall_lo := int(sp.wall_lo)
	var eave := int(sp.wall_hi)
	var layer := sz.x * sz.z
	var res := {"state": "scaffold", "removed": 0, "poles": 0}
	# no roof and no glass yet; the infill is up to a line that wanders along the walls; every timber is new and in place
	for i in data.size():
		var c := lut[data[i]]
		if c == FireDamagePass.C_TIMBER:
			data[i] = int(fresh[FireDamagePass._h(i, seed) % fresh.size()])
		if c == FireDamagePass.C_NONE or c == FireDamagePass.C_TIMBER:
			continue
		var y := i / layer
		var r := i - y * layer
		var line := wall_lo + (eave - wall_lo) * (35 + int(VoxelVolume.value_noise((r % sz.x) / 26.0, (r / sz.x) / 26.0 + seed % 89, 17) * 50.0)) / 100
		if c != FireDamagePass.C_PLASTER or y > line:
			data[i] = 0
			res.removed += 1
	# poles round the house, planks to stand on
	var x0 := maxi(0, lo.x)
	var x1 := mini(sz.x - 2, hi.x - 1)
	var z0 := maxi(0, lo.z)
	var z1 := mini(sz.z - 2, hi.z - 1)
	var top := mini(sz.y - 2, eave + 14)
	var ground := func(x: int, z: int) -> int:
		for y in range(mini(wall_lo + 4, sz.y - 1), 0, -1):
			if data[x + sz.x * (z + sz.z * y)] != 0:
				return y + 1
		return maxi(0, wall_lo - 8)
	var put := func(x: int, y: int, z: int, id: int) -> void:
		var i := x + sz.x * (z + sz.z * y)
		if x >= 0 and z >= 0 and y >= 0 and x < sz.x and z < sz.z and y < sz.y and data[i] == 0:
			data[i] = id
	var pole := int(wood[0])
	var plank := int(fresh[fresh.size() - 1])
	for side in 4:
		var ax := side < 2
		var a0 := x0 if ax else z0
		var a1 := x1 if ax else z1
		var w: int = [z0, z1, x0, x1][side]
		var n := maxi(2, (a1 - a0) / POLE_EVERY)
		for k in n + 1:
			var a := a0 + (a1 - a0) * k / n
			var px := a if ax else w
			var pz := w if ax else a
			for y in range(ground.call(px, pz), top):
				for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
					put.call(px + d.x, y, pz + d.y, pole)
			res.poles += 1
		for y in range(wall_lo + DECK_EVERY, top - 2, DECK_EVERY):
			for a in range(a0, a1 + 1):
				for d in 5:
					var inw := d if side in [0, 2] else -d
					put.call(a if ax else w + inw, y, w + inw if ax else a, plank)
	vol.set_data(data)
	return res
