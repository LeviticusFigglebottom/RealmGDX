class_name FireDamagePass
extends RefCounted
## The fire damage pass of STYLE_RULES §8: a pass over a FINISHED building's VoxelVolume, by material, never
## per-voxel deletion noise. Frame-first means the frame survives.
##   scorched : thatch loses its top courses (from the ridge down), plaster and timber darken toward soot and char,
##              windows go dark.
##   burnt    : infill panels gone (plaster -> air), timber kept as char (posts, plates, rafters), thatch and glass
##              gone, an ash floor where the rooms were.
##   intact   : nothing.
## Deterministic: every choice is a hash of the voxel index and the building's seed (no RNG stream is drawn).
##
##   var res := FireDamagePass.apply(vol, palette, FireDamagePass.groups_for(materials, palette), &"burnt", seed)

const CHAR_HEX := ["#1c1612", "#2a201a", "#120e0b"]
const ASH_HEX := ["#6a6660", "#57534e", "#7c7872"]
const SOOT_HEX := ["#4a443c", "#3a352f", "#5a534a"]
const DARK_HEX := ["#1c140c"]

const C_NONE := 0
const C_TIMBER := 1
const C_PLASTER := 2
const C_THATCH := 3
const C_GLASS := 4

const TIMBER_NAMES := [&"oak", &"wood", &"dtimber", &"timber", &"frame", &"beam", &"logwall"]
const PLASTER_NAMES := [&"plast", &"whitewash", &"daub", &"limewash", &"plaster", &"soot"]
const THATCH_NAMES := [&"straw", &"thatch", &"reedthatch", &"turf", &"shingle", &"ligger"]
const GLASS_NAMES := [&"glass", &"pane", &"lead", &"stained"]


## The damage state a building's condition implies (ValleySession structure state: granary_burned, granary_condition).
static func state_for(burned: bool, condition: int) -> StringName:
	if not burned and condition >= 80:
		return &"intact"
	if condition < 30:
		return &"burnt"
	return &"scorched"


## Palette ids per damage class, from the builder's resolved materials (timber, plaster, thatch, ridge, pane) and the
## usual group names.
static func groups_for(materials: Dictionary, pal: VoxelPalette) -> Dictionary:
	var out := {C_TIMBER: [], C_PLASTER: [], C_THATCH: [], C_GLASS: []}
	var names := {
		C_TIMBER: TIMBER_NAMES + [materials.get(&"timber", &"")],
		C_PLASTER: PLASTER_NAMES + [materials.get(&"plaster", &"")],
		C_THATCH: THATCH_NAMES + [materials.get(&"thatch", &""), materials.get(&"ridge", &"")],
		C_GLASS: GLASS_NAMES + [materials.get(&"pane", &"")],
	}
	var taken := {}
	for cls: int in [C_GLASS, C_THATCH, C_PLASTER, C_TIMBER]:
		for n: Variant in names[cls]:
			var g := StringName(str(n))
			if g == &"" or not pal.groups.has(g):
				continue
			for id_v: Variant in pal.groups[g]:
				var id := int(id_v)
				if not taken.has(id):
					taken[id] = true
					(out[cls] as Array).append(id)
	return out


## Applies `state` to `vol` in place. `pal` is the palette bound to the volume (char, ash and soot are added to it and
## re-applied when missing). Returns counts {state, removed, charred, sooted, ash, thatch_lost, before, after}.
static func apply(vol: VoxelVolume, pal: VoxelPalette, groups: Dictionary, state: StringName, seed: int) -> Dictionary:
	var res := {"state": String(state), "removed": 0, "charred": 0, "sooted": 0, "ash": 0, "thatch_lost": 0}
	if state == &"intact" or not is_instance_valid(vol) or not is_instance_valid(pal):
		return res
	var char_ids := _ensure(pal, &"char", CHAR_HEX, VoxelPalette.Surface.WOOD)
	var ash_ids := _ensure(pal, &"ash", ASH_HEX, VoxelPalette.Surface.SOIL)
	var soot_ids := _ensure(pal, &"soot", SOOT_HEX, VoxelPalette.Surface.STONE)
	var dark_ids := _ensure(pal, &"dark", DARK_HEX, VoxelPalette.Surface.MATTE)
	if char_ids.is_empty():
		char_ids = dark_ids
	if soot_ids.is_empty():
		soot_ids = char_ids
	if ash_ids.is_empty():
		ash_ids = soot_ids
	pal.apply_to(vol)
	var lut := PackedByteArray()
	lut.resize(256)
	for cls: int in groups:
		for id_v: Variant in groups[cls]:
			var id := int(id_v)
			if id > 0 and id < 256:
				lut[id] = cls
	var sz := vol.get_size()
	var layer := sz.x * sz.z
	var data := vol.get_data()
	var n := data.size()
	# The roof's extent: thatch courses are lost from the ridge down.
	var th_lo := sz.y
	var th_hi := -1
	var pl_lo := sz.y
	for i in n:
		var c := lut[data[i]]
		if c == C_THATCH:
			var y := i / layer
			th_lo = mini(th_lo, y)
			th_hi = maxi(th_hi, y)
		elif c == C_PLASTER:
			pl_lo = mini(pl_lo, i / layer)
	var scorch_line := th_hi - maxi(2, (th_hi - th_lo) * 2 / 5)
	var before := 0
	var removed := 0
	var charred := 0
	var sooted := 0
	var ashed := 0
	var thatch_lost := 0
	var after := 0
	for i in n:
		var v := data[i]
		if v != 0:
			before += 1
		var c := lut[v]
		if c == C_NONE:
			if v != 0:
				after += 1
			continue
		var h := _h(i, seed)
		if state == &"burnt":
			if c == C_TIMBER:
				data[i] = char_ids[h % char_ids.size()]
				charred += 1
			elif c == C_THATCH:
				data[i] = 0
				thatch_lost += 1
			else:
				data[i] = 0
				removed += 1
		else:
			if c == C_THATCH:
				if i / layer >= scorch_line:
					data[i] = 0
					thatch_lost += 1
				elif (h & 0xff) < 90:
					data[i] = char_ids[h % char_ids.size()]
					charred += 1
			elif c == C_PLASTER:
				if (h & 0xff) < 128:
					data[i] = soot_ids[h % soot_ids.size()]
					sooted += 1
			elif c == C_TIMBER:
				if (h & 0xff) < 150:
					data[i] = char_ids[h % char_ids.size()]
					charred += 1
			elif c == C_GLASS:
				data[i] = dark_ids[0] if not dark_ids.is_empty() else 0
		if data[i] != 0:
			after += 1
	# Burnt: an ash floor where the rooms were (on the first floor line, wherever the infill stood over solid ground).
	if state == &"burnt" and pl_lo < sz.y and pl_lo > 0:
		var y0 := pl_lo
		for z in sz.z:
			for x in sz.x:
				var i0 := x + sz.x * (z + sz.z * y0)
				if data[i0] == 0 and data[i0 - layer] != 0 and lut[data[i0 - layer]] == C_NONE and (_h(i0, seed + 7) & 0xff) < 150:
					data[i0] = ash_ids[_h(i0, seed) % ash_ids.size()]
					ashed += 1
					after += 1
	vol.set_data(data)
	res.removed = removed
	res.charred = charred
	res.sooted = sooted
	res.ash = ashed
	res.thatch_lost = thatch_lost
	res.before = before
	res.after = after
	return res


## SHA-256 of a volume's voxels (the building condition, as voxels).
static func voxel_hash(vol: VoxelVolume) -> String:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	var sz := vol.get_size()
	hc.update(("%d,%d,%d|" % [sz.x, sz.y, sz.z]).to_utf8_buffer())
	hc.update(vol.get_data())
	return hc.finish().hex_encode()


static func _ensure(pal: VoxelPalette, name: StringName, hexes: Array, surface: int) -> Array:
	if pal.groups.has(name):
		return (pal.groups[name] as Array).duplicate()
	return Array(pal.register_group(name, hexes, 0.0, false, surface))


static func _h(i: int, seed: int) -> int:
	var x := (i * 0x9E3779B1 + seed * 0x85EBCA77) & 0xFFFFFFFF
	x = ((x ^ (x >> 15)) * 0x2C1B3C6D) & 0xFFFFFFFF
	x = ((x ^ (x >> 12)) * 0x297A2D39) & 0xFFFFFFFF
	return (x ^ (x >> 15)) & 0x7FFFFFFF
