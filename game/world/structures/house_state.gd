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


static func apply(vol: VoxelVolume, pal: VoxelPalette, materials: Dictionary, state: StringName, seed: int, y_ground := -1) -> Dictionary:
	if not STATES.has(state) or not is_instance_valid(vol):
		return {}
	if not is_instance_valid(pal):
		pal = VoxelPalette.new(&"cottage")     # a cottage's volume is bound to this one and carries none (VoxelCraftJob)
	var groups := groups_of(materials, pal)
	if state == &"scorched":
		return _scorched(vol, pal, groups, seed)
	if state == &"burnt":
		return _burnt(vol, pal, groups, seed, y_ground)
	return _scaffold(vol, pal, groups, seed, y_ground)


## FireDamagePass's classes by name, and for everything the names do not know what its surface says: wood of any kind is
## timber (floorboards, stairs, furniture), cloth, leaf, glass and whatever glows (a candle, the hearth) are gone.
static func groups_of(materials: Dictionary, pal: VoxelPalette) -> Dictionary:
	var g := FireDamagePass.groups_for(materials, pal)
	var known: Dictionary[int, bool] = {}
	for cls: int in g:
		for id: Variant in g[cls]:
			known[int(id)] = true
	var gone: Array[int] = [VoxelPalette.Surface.CLOTH, VoxelPalette.Surface.LEAF, VoxelPalette.Surface.GLASS, VoxelPalette.Surface.HANG]
	for id: int in range(1, mini(256, pal._entries.size())):
		if known.has(id) or typeof(pal._entries[id]) != TYPE_ARRAY:
			continue
		var s: int = pal.surface_of(id)
		if bool(pal._entries[id][2]) or gone.has(s):
			(g[FireDamagePass.C_GLASS] as Array).append(id)
		elif s == int(VoxelPalette.Surface.WOOD):
			(g[FireDamagePass.C_TIMBER] as Array).append(id)
	return g


## What nothing holds any more comes down: a table on a floor that is gone, half a dormer. A little of it lies charred
## where it fell. Returns how many voxels fell.
static func _settle(vol: VoxelVolume, y_ground: int, bits: Array, seed: int) -> int:
	var sz := vol.get_size()
	var runs := CultureForms.loose_runs(vol, y_ground)
	var data := vol.get_data()
	var n := 0
	for r: Array in runs:
		for y in range(int(r[1]), int(r[2]) + 1):
			data[int(r[0]) + sz.x * sz.z * y] = 0
			n += 1
	for r: Array in runs:
		if bits.is_empty() or (FireDamagePass._h(int(r[0]), seed + 11) & 0xff) > 110:
			continue
		for y in range(int(r[1]) - 1, 0, -1):
			if data[int(r[0]) + sz.x * sz.z * (y - 1)] != 0:
				data[int(r[0]) + sz.x * sz.z * y] = int(bits[posmod(FireDamagePass._h(int(r[0]), seed), bits.size())])
				break
	vol.set_data(data)
	return n


## The ground of a burnt house: ash and charred lumps heaped on the floor of its rooms, a skirt of the same outside the
## walls, and beams that rolled out, as far as the prefab's own box goes. Returns the voxels laid.
static func _litter(vol: VoxelVolume, sp: Dictionary, y0: int, chr: Array, ash: Array, seed: int) -> int:
	var sz := vol.get_size()
	var data := vol.get_data()
	var layer := sz.x * sz.z
	var wall_lo := int(sp.wall_lo)
	var n := 0
	for z in sz.z:
		for x in sz.x:
			var c := x + sz.x * z
			var heap := VoxelVolume.value_noise(x / 9.0 + posmod(seed, 31), z / 9.0, 71)
			var y := -1
			if data[c + layer * wall_lo] == 0 and wall_lo > 0 and data[c + layer * (wall_lo - 1)] != 0:
				y = wall_lo                                       # a room's floor
				heap = heap * 1.35 - 0.35
			else:
				var open := true
				for k in range(y0, mini(wall_lo + 6, sz.y)):
					open = open and data[c + layer * k] == 0
				if open:
					y = y0                                    # the yard under the eaves
					heap = heap * 1.2 - 0.62
			if y < 0 or heap <= 0.0:
				continue
			for k in 1 + int(heap * 9.0 + VoxelVolume.hash3(x, 7, z) * 1.6):
				if y + k >= sz.y or data[c + layer * (y + k)] != 0:
					break
				# (by place, in lumps of two: a hash of the running index striped the heaps like tread plate)
				var h := VoxelVolume.hash3(x >> 1, y + k, (z >> 1) + posmod(seed, 1000))
				var h2 := VoxelVolume.hash3(z, x, y + k + 31)
				data[c + layer * (y + k)] = int(chr[int(h2 * 0.999 * chr.size())]) if h < 0.38 else int(ash[int(h2 * 0.999 * ash.size())])
				n += 1
	var lo: Vector3i = sp.lo
	var hi: Vector3i = sp.hi
	for b in 9:                                                  # beams lying where they rolled
		var h := FireDamagePass._h(b * 17 + 3, seed)
		var a := posmod(h, 628) / 100.0
		var at := Vector2(lerpf(lo.x, hi.x, posmod(h >> 5, 100) / 100.0), lerpf(lo.z, hi.z, posmod(h >> 12, 100) / 100.0))
		if posmod(b, 3) == 0:
			at.y = float(lo.z + 2 if (b & 1) == 0 else hi.z - 2)       # some of them outside, along the wall
			a = 0.15 * (posmod(h >> 3, 5) - 2)
		var dir := Vector2(cos(a), sin(a))
		for k in 18 + posmod(h >> 18, 22):
			for w in 2:
				var p := at + dir * k + Vector2(-dir.y, dir.x) * w
				var x := int(p.x)
				var z := int(p.y)
				if x < 0 or z < 0 or x >= sz.x or z >= sz.z:
					continue
				for y in range(mini(wall_lo + 14, sz.y - 2), 0, -1):     # it lies on whatever is under it
					var i := x + sz.x * z + layer * y
					if data[i] == 0 and (data[i - layer] != 0 or y == y0):
						data[i] = int(chr[posmod(FireDamagePass._h(i, seed), chr.size())])
						n += 1
						break
	vol.set_data(data)
	return n


## The builders' yard: a ladder up to the first planks, and a stack of sawn timber at the foot of the wall. Returns the
## ladder for whoever climbs it: [x, y, z at its foot, x, y, z on the planks], voxels of the volume.
static func _yard(vol: VoxelVolume, sp: Dictionary, y0: int, pole: int, fresh: Array, x0: int, x1: int, _z0: int, z1: int, seed: int) -> Array:
	var sz := vol.get_size()
	var wall_lo := int(sp.wall_lo)
	var put := func(x: int, y: int, z: int, id: int) -> void:
		if x >= 0 and z >= 0 and y >= 0 and x < sz.x and z < sz.z and y < sz.y and vol.get_voxel(x, y, z) == 0:
			vol.set_voxel(x, y, z, id)
	var deck := mini(wall_lo + DECK_EVERY, sz.y - 2)
	var lx := x0 + int(float((x1 - x0) * (30 + posmod(FireDamagePass._h(3, seed), 40))) / 100.0)
	for y in range(y0, deck + 6):
		var lean := 7 - int(float(7 * (y - y0)) / float(maxi(1, deck - y0)))              # its foot stands out from the wall
		var z := clampi(z1 - 1 + lean - 4, 0, sz.z - 1)
		for e: int in [0, 9]:
			put.call(lx + e, y, z, pole)
			put.call(lx + e + 1, y, z, pole)
		if posmod(y - y0, 5) == 3:
			for r in range(2, 9):
				put.call(lx + r, y, z, int(fresh[0]))
	var sx := x0 + 4 if lx > (x0 + x1) >> 1 else x1 - 40      # beside the ladder, not under it
	for row in 4:
		for k in 5 - row:
			for a in 34:
				for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
					put.call(sx + a, y0 + row * 3 + q.y, z1 + 3 - row - k * 3 - q.x, int(fresh[posmod(row + k, fresh.size())]))
	return [lx + 5, y0, mini(z1 + 6, sz.z - 1), lx + 16, deck + 1, z1 - 4]


## Saved in time: smoke has licked up the walls in broad tongues, a hole is burnt in the thatch, its rim charred. It is
## lived in, so the windows are as they were.
static func _scorched(vol: VoxelVolume, pal: VoxelPalette, groups: Dictionary, seed: int) -> Dictionary:
	var sz := vol.get_size()
	var lut := _lut(groups)
	var data := vol.get_data()
	var sp := _span(data, sz, lut)
	if sp.is_empty():
		return {}
	var soot: Array = FireDamagePass._ensure(pal, &"soot", FireDamagePass.SOOT_HEX, VoxelPalette.Surface.STONE)
	var chr: Array = FireDamagePass._ensure(pal, &"char", FireDamagePass.CHAR_HEX, VoxelPalette.Surface.WOOD)
	pal.apply_to(vol)
	var lo: Vector3i = sp.lo
	var hi: Vector3i = sp.hi
	var eave := int(sp.wall_hi)
	var layer := sz.x * sz.z
	var res := {"state": "scorched", "sooted": 0, "charred": 0, "thatch_lost": 0}
	var hole := Vector2(lerpf(lo.x, hi.x, 0.3 + 0.4 * posmod(seed, 7) / 6.0), lerpf(lo.z, hi.z, 0.3 + 0.4 * posmod(seed, 5) / 4.0))
	var lost := 0
	var charred := 0
	var sooted := 0
	var wide := minf(hi.x - lo.x, hi.z - lo.z) * 0.32
	for i in data.size():
		var c := lut[data[i]]
		if c == FireDamagePass.C_NONE or c == FireDamagePass.C_GLASS:
			continue
		var y := int(float(i) / float(layer))
		var r := i - y * layer
		var z := int(float(r) / float(sz.x))
		var x := r - z * sz.x
		if c == FireDamagePass.C_THATCH:
			var d := Vector2(x, z).distance_to(hole) + (VoxelVolume.value_noise(x / 5.0, z / 5.0, 23) - 0.5) * 14.0
			if d < wide:
				data[i] = 0
				lost += 1
			elif d < wide + 7.0:
				data[i] = int(chr[posmod(FireDamagePass._h(i, seed), chr.size())])
				charred += 1
			continue
		var up := clampf(float(y - int(sp.wall_lo)) / maxf(1.0, eave - int(sp.wall_lo)), 0.0, 1.3)
		var lick := VoxelVolume.value_noise((x + z) / 9.0 + posmod(seed, 53), y / 34.0, 41)          # tall and narrow: smoke goes up
		if lick < 0.86 - 0.34 * up:
			continue
		var by: Array = soot if c == FireDamagePass.C_PLASTER else chr
		data[i] = int(by[posmod(FireDamagePass._h(i, seed), by.size())])
		if c == FireDamagePass.C_PLASTER:
			sooted += 1
		else:
			charred += 1
	res["thatch_lost"] = lost
	res["charred"] = charred
	res["sooted"] = sooted
	vol.set_data(data)
	res["loose"] = _settle(vol, int(sp.wall_lo), [], seed)      # no flake of the roof hangs in the air over the hole
	return res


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
		var y := int(float(i) / float(layer))
		var r := i - y * layer
		var pz := int(float(r) / float(sz.x))
		var p := Vector3i(r - pz * sz.x, y, pz)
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
		wh = lo.y + ((hi.y - lo.y) >> 1)
	# the eave: where the roof begins (a gable's plaster goes on up to the ridge)
	return {lo = lo, hi = hi, wall_lo = wl, wall_hi = maxi(wl + 8, mini(wh, roof + 5))}


static func _burnt(vol: VoxelVolume, pal: VoxelPalette, groups: Dictionary, seed: int, y_ground: int) -> Dictionary:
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
				var top := WALL_KEEP.x + int(VoxelVolume.value_noise(x / 11.0 + posmod(seed, 97), z / 11.0, 61) * (WALL_KEEP.y - WALL_KEEP.x)) - int(FireDamagePass._h(x + z * 512, seed) & 1)
				if y - wall_lo <= top:
					data[i] = int(soot[posmod(FireDamagePass._h(i, seed), soot.size())])
					kept += 1
	# the roof is down at one end: its rafters are gone from there ...
	var along_x := hi.x - lo.x >= hi.z - lo.z
	var len := (hi.x - lo.x) if along_x else (hi.z - lo.z)
	var far_end := (seed & 1) == 1
	var cut := int(float(len * (50 + posmod(FireDamagePass._h(7, seed), 20))) / 100.0)
	var fell := 0
	for y in range(eave + 1, hi.y + 1):
		for z in range(lo.z, hi.z + 1):
			for x in range(lo.x, hi.x + 1):
				var a := (x - lo.x) if along_x else (z - lo.z)
				if far_end:
					a = len - a
				if a > cut - int(float(y - eave) / 3.0) + posmod(FireDamagePass._h(int(float(x if along_x else z) / 5.0), seed + 3), 9):
					continue
				var i := x + sz.x * (z + sz.z * y)
				if lut[was[i]] == FireDamagePass.C_TIMBER and data[i] != 0:
					data[i] = 0
					fell += 1
	# ... and lean in the room, charred, from the wall's head to the floor
	var wide := (hi.z - lo.z) if along_x else (hi.x - lo.x)
	for b in 7:
		var h := FireDamagePass._h(b * 31 + 5, seed)
		var a0 := int(float(cut * (10 + posmod(h, 80))) / 100.0)
		var a1 := clampi(a0 + posmod(h >> 7, 25) - 12, 4, len - 4)
		if far_end:
			a0 = len - a0
			a1 = len - a1
		var c0 := 8 if (h >> 12) & 1 else wide - 8
		var c1 := (wide >> 1) + posmod(h >> 14, maxi(2, wide >> 2)) * (1 if c0 < (wide >> 1) else -1)
		var y0 := wall_lo + int(float((eave - wall_lo) * (45 + posmod(h >> 17, 50))) / 100.0)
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
					data[i] = int(chr[posmod(FireDamagePass._h(i, seed), chr.size())])
	vol.set_data(data)
	res["loose"] = _settle(vol, wall_lo, chr, seed)
	res["rubble"] = _litter(vol, sp, y_ground if y_ground >= 0 else maxi(0, wall_lo - 8), chr, pal.groups.get(&"ash", soot), seed)
	res["walls"] = kept
	res["fallen"] = fell
	return res


static func _scaffold(vol: VoxelVolume, pal: VoxelPalette, groups: Dictionary, seed: int, y_ground: int) -> Dictionary:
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
	var removed := 0
	var poles := 0
	# no roof and no glass yet; the infill is up to a line that wanders along the walls; every timber is new and in place
	for i in data.size():
		var c := lut[data[i]]
		if c == FireDamagePass.C_TIMBER:
			data[i] = int(fresh[posmod(FireDamagePass._h(i, seed), fresh.size())])
		if c == FireDamagePass.C_NONE or c == FireDamagePass.C_TIMBER:
			continue
		var y := int(float(i) / float(layer))
		var r := i - y * layer
		var rz := int(float(r) / float(sz.x))
		var line := wall_lo + int(float((eave - wall_lo) * (35 + int(VoxelVolume.value_noise((r - rz * sz.x) / 26.0, rz / 26.0 + posmod(seed, 89), 17) * 50.0))) / 100.0)
		if c != FireDamagePass.C_PLASTER or y > line:
			data[i] = 0
			removed += 1
	res["removed"] = removed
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
		var n := maxi(2, int(float(a1 - a0) / float(POLE_EVERY)))
		for k in n + 1:
			var a := a0 + int(float((a1 - a0) * k) / float(n))
			var px := a if ax else w
			var pz := w if ax else a
			for y in range(int(ground.call(px, pz)), top):
				for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
					put.call(px + d.x, y, pz + d.y, pole)
			poles += 1
		for y in range(wall_lo + DECK_EVERY, top - 2, DECK_EVERY):
			for a in range(a0, a1 + 1):
				for d in 8:
					var inw := d if (side & 1) == 0 else -d
					put.call(a if ax else w + inw, y, w + inw if ax else a, plank)
	vol.set_data(data)
	res["loose"] = _settle(vol, wall_lo, [], seed)
	res["poles"] = poles
	res["ladder"] = _yard(vol, sp, y_ground if y_ground >= 0 else maxi(0, wall_lo - 8), pole, fresh, x0, x1, z0, z1, seed)
	return res
