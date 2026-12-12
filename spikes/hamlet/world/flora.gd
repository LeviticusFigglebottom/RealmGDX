class_name Flora
extends RefCounted
## Realm's plant and forest-floor kit. Every piece is grown from VoxelVolume shape fills (native),
## so a dense forest builds in well under a second. Positions are voxel coordinates; y is the ground
## top (the first voxel above is air). `s` seeds the variation of one instance.

var vol: VoxelVolume
var pal: VoxelPalette
## v2 (docs/SCALE.md T2): a person walks under the trees. Limbs, crowns and the lowest pine tiers start at
## least CLEAR voxels over the ground (the capsule is 26 tall; 30 = 1.9 m), so a body or a first-person eye
## is never inside a canopy. Off (the reference region) the trees are exactly as before.
var v2 := false
const CLEAR := 30.0


func _init(volume: VoxelVolume, palette: VoxelPalette) -> void:
	vol = volume
	pal = palette


func ids(group: StringName) -> PackedInt32Array:
	return PackedInt32Array(pal.groups[group])


static func rnd(s: int, k: int) -> float:
	return VoxelVolume.hash3(s, k * 31 + 7, 913)


# ---------- trees ----------

## Broad oak: thick flared trunk, three or four limbs, a crown of overlapping leaf masses.
func oak(x: int, y: int, z: int, s: int) -> void:
	var max_h := maxf(36.0, float(vol.get_size().y - 18 - y))
	var h := minf(46.0 + rnd(s, 1) * 26.0, max_h)
	var lean := Vector3(rnd(s, 2) - 0.5, 0, rnd(s, 3) - 0.5) * 8.0
	var base := Vector3(x + 0.5, y - 2, z + 0.5)
	var top := base + Vector3(0, h * 0.72, 0) + lean
	var bark := ids(&"bark")
	var leaf := ids(&"oakleaf")
	vol.fill_taper(base, top, 5.0 + rnd(s, 4) * 1.5, 3.0, bark, s)
	for r in 4:  # root flare
		var a := r * TAU / 4.0 + rnd(s, 10 + r)
		vol.fill_taper(base + Vector3(0, 5, 0), base + Vector3(cos(a) * 9.0, 0.5, sin(a) * 9.0), 3.0, 1.2, bark, s + r)
	var crowns: Array[Vector3] = [top + Vector3(0, 10, 0)]
	var limbs := 3 + int(rnd(s, 5) * 2.0)
	for i in limbs:
		var a := i * TAU / limbs + rnd(s, 20 + i) * 1.2
		var from := base.lerp(top, 0.62 + rnd(s, 30 + i) * 0.3)
		if v2:
			from = base.lerp(top, maxf((from.y - base.y) / (top.y - base.y), minf(0.95, (CLEAR + 4.0) / (top.y - base.y))))
		var reach := 17.0 + rnd(s, 40 + i) * 10.0
		var to := from + Vector3(cos(a) * reach, 9.0 + rnd(s, 50 + i) * 9.0, sin(a) * reach)
		vol.fill_taper(from, to, 2.6, 1.3, bark, s + i)
		crowns.append(to + Vector3(0, 4, 0))
	for i in crowns.size():
		var c := crowns[i]
		var rr := 15.0 + rnd(s, 60 + i) * 7.0 if i > 0 else 19.0 + rnd(s, 61) * 5.0
		if v2:
			c.y = maxf(c.y, y + CLEAR + rr * 0.66 * 1.15)   # the blob's rough underside clears the head
		vol.fill_blob(c, Vector3(rr, rr * 0.66, rr), leaf, 0.32, s + i, true)


## Silver birch: tall slender pale trunk with dark marks, light airy leaf clusters up high.
func birch(x: int, y: int, z: int, s: int) -> void:
	var max_h := maxf(46.0, float(vol.get_size().y - 16 - y))
	var h := minf(72.0 + rnd(s, 1) * 36.0, max_h)
	var bend := Vector3(rnd(s, 2) - 0.5, 0, rnd(s, 3) - 0.5) * 10.0
	var base := Vector3(x + 0.5, y - 2, z + 0.5)
	var mid := base + Vector3(0, h * 0.5, 0) + bend * 0.4
	var top := base + Vector3(0, h, 0) + bend
	var bark := ids(&"birch")
	var leaf := ids(&"birchleaf")
	vol.fill_taper(base, mid, 2.8, 2.2, bark, s)
	vol.fill_taper(mid, top, 2.2, 1.2, bark, s + 1)
	var n := 5 + int(rnd(s, 4) * 3.0)
	for i in n:
		var t := (0.55 if v2 else 0.45) + (0.45 if v2 else 0.55) * float(i) / n
		var a := i * 2.4 + rnd(s, 10 + i)
		var at := base.lerp(top, t) if t < 0.5 else mid.lerp(top, (t - 0.5) * 2.0)
		var out := Vector3(cos(a), 0.0, sin(a)) * (9.0 * (1.1 - t) + 3.0)
		vol.fill_taper(at, at + out + Vector3(0, 6, 0), 1.4, 1.1, bark, s + i)
		var rr := 9.0 + rnd(s, 20 + i) * 5.0
		var bc := at + out + Vector3(0, 6, 0)
		if v2:
			bc.y = maxf(bc.y, y + CLEAR + rr * 0.8 * 1.15)
		bc.y = minf(bc.y, float(vol.get_size().y - 4) - rr * 0.8)
		vol.fill_blob(bc, Vector3(rr, rr * 0.8, rr), leaf, 0.38, s + i, true)


## Spruce/pine: straight trunk under stacked drooping tiers that narrow to a spire.
func pine(x: int, y: int, z: int, s: int) -> void:
	var max_h := maxf(54.0, float(vol.get_size().y - 8 - y))
	var h := minf(92.0 + rnd(s, 1) * 46.0, max_h)
	var base := Vector3(x + 0.5, y - 2, z + 0.5)
	vol.fill_taper(base, base + Vector3(0, h, 0), 3.4, 0.8, ids(&"pinebark"), s)
	var needles := ids(&"pine")
	var tiers := 6 + int(rnd(s, 2) * 3.0)
	var start := h * (0.16 + rnd(s, 3) * 0.1)
	if v2:
		start = maxf(start, CLEAR + 2.0)               # base is 2 under the ground line
	var width := 20.0 + rnd(s, 4) * 8.0
	var step := (h - start) / (tiers + 0.6)
	for i in tiers:
		var t := float(i) / tiers
		var r := width * (1.0 - t * 0.82)
		var by := base.y + start + i * step
		vol.fill_cone(Vector3(base.x, by, base.z), step * 1.75, r, 1.0, needles, 0.28, s + i * 13, true)
	vol.fill_cone(Vector3(base.x, base.y + h - step * 0.6, base.z), step * 1.3, 3.0, 0.5, needles, 0.1, s + 99, true)


## Dead snag: bleached trunk and a few bare, crooked limbs.
func dead(x: int, y: int, z: int, s: int) -> void:
	var max_h := maxf(40.0, float(vol.get_size().y - 12 - y))
	var h := minf(50.0 + rnd(s, 1) * 30.0, max_h)
	var base := Vector3(x + 0.5, y - 2, z + 0.5)
	var top := base + Vector3((rnd(s, 2) - 0.5) * 8.0, h, (rnd(s, 3) - 0.5) * 8.0)
	var wood := ids(&"deadwood")
	vol.fill_taper(base, top, 3.6, 1.2, wood, s)
	for i in 4:
		var a := i * 1.9 + rnd(s, 10 + i) * 2.0
		var from := base.lerp(top, 0.45 + i * 0.13)
		if v2:
			from = base.lerp(top, maxf(0.45 + i * 0.13, minf(0.95, (CLEAR + 4.0) / (top.y - base.y))))
		var to := from + Vector3(cos(a) * 14.0, 8.0 + rnd(s, 20 + i) * 8.0, sin(a) * 14.0)
		vol.fill_taper(from, to, 1.6, 0.6, wood, s + i)
		vol.fill_taper(to, to + Vector3(cos(a + 0.8) * 6.0, 5.0, sin(a + 0.8) * 6.0), 0.9, 0.5, wood, s + i + 9)


# ---------- undergrowth ----------

func bush(x: int, y: int, z: int, s: int, size := 1.0) -> void:
	var leaf := ids(&"bush")
	var r := (6.0 + rnd(s, 1) * 4.0) * size
	vol.fill_blob(Vector3(x, y + r * 0.45, z), Vector3(r, r * 0.7, r), leaf, 0.35, s, true)
	vol.fill_blob(Vector3(x + r * 0.6, y + r * 0.3, z + r * 0.3), Vector3(r * 0.7, r * 0.55, r * 0.7), leaf, 0.35, s + 1, true)
	if rnd(s, 2) > 0.6:  # berries
		# v2: the berries sway with the bush (walk-through). As solid cap voxels they hung single solid
		# voxels at head height over a thicket the body walks through (WALKABILITY.md: forest routes).
		var red: Array = pal.groups[&"capred"] if not v2 else [pal.groups[&"flower"][0], pal.groups[&"flower"][0]]
		for i in 8:
			var bx := x + roundi((rnd(s, 10 + i) - 0.5) * r * 1.6)
			var bz := z + roundi((rnd(s, 20 + i) - 0.5) * r * 1.6)
			var top := vol.get_column_top(bx, bz)
			if top > y and vol.get_voxel(bx, top, bz) in pal.groups[&"bush"]:
				vol.set_voxel(bx, top + 1, bz, red[i % 2])


func fern(x: int, y: int, z: int, s: int) -> void:
	var g: Array = pal.groups[&"fern"]
	var fronds := 5 + int(rnd(s, 1) * 3.0)
	for i in fronds:
		var a := i * TAU / fronds + rnd(s, 2 + i) * 0.6
		var length := 4 + int(rnd(s, 10 + i) * 3.0)
		for k in range(1, length + 1):
			var fy := y + 1 + mini(k, length - k + 1)  # arcs up then droops
			_air(x + roundi(cos(a) * k), fy, z + roundi(sin(a) * k), g[mini(2, k / 2)])
	_air(x, y + 1, z, g[0])


func mushrooms(x: int, y: int, z: int, s: int) -> void:
	var cap: Array = pal.groups[&"capred" if rnd(s, 1) > 0.5 else &"capbrown"]
	var stem: Array = pal.groups[&"stem"]
	for i in 2 + int(rnd(s, 2) * 3.0):
		var mx := x + roundi((rnd(s, 10 + i) - 0.5) * 8.0)
		var mz := z + roundi((rnd(s, 20 + i) - 0.5) * 8.0)
		var my := _ground_near(mx, y, mz)
		if v2 and my > y + 1:
			continue          # v2: not perched on a root, a rock or a bank: a cap stays under the step (4)
		var tall := 1 + int(rnd(s, 30 + i) * 2.0)
		for k in tall:
			_air(mx, my + 1 + k, mz, stem[k % 2])
		var ct := my + 1 + tall
		_air(mx, ct, mz, cap[1])
		if rnd(s, 40 + i) > 0.4:
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				_air(mx + o.x, ct, mz + o.y, cap[0])
		if cap == pal.groups[&"capred"]:
			_air(mx, ct + 1, mz, stem[0])  # white spot on top


func stump(x: int, y: int, z: int, s: int) -> void:
	var r := 4.0 + rnd(s, 1) * 2.0
	var hgt := 4.0 + rnd(s, 2) * 4.0
	vol.fill_taper(Vector3(x + 0.5, y - 2, z + 0.5), Vector3(x + 0.5, y + hgt, z + 0.5), r + 1.0, r, ids(&"bark"), s)
	var top := y + int(hgt)
	var rings: Array = pal.groups[&"plank"]
	for oz in range(-6, 7):
		for ox in range(-6, 7):
			var d := sqrt(ox * ox + oz * oz)
			if d < r - 0.8 and vol.get_voxel(x + ox, top, z + oz) != 0:
				vol.set_voxel(x + ox, top, z + oz, rings[2] if int(d) % 2 == 0 else rings[0])
	if rnd(s, 3) > 0.5:
		mushrooms(x + int(r) + 1, y, z, s + 5)


## Fallen trunk lying along the ground, mossy along its top.
func fallen_log(x: int, y: int, z: int, s: int, length := 0.0) -> void:
	var a := rnd(s, 1) * TAU
	var l := length if length > 0.0 else 34.0 + rnd(s, 2) * 22.0
	var r := 3.5 + rnd(s, 3) * 1.5
	var dir := Vector3(cos(a), 0, sin(a))
	var p0 := Vector3(x, y + r - 1.0, z) - dir * l * 0.5
	var p1 := p0 + dir * l
	vol.fill_taper(p0, p1, r, r * 0.8, ids(&"bark" if rnd(s, 4) > 0.3 else &"deadwood"), s)
	vol.fill_taper(p0 + Vector3(0, r * 0.75, 0), p1 + Vector3(0, r * 0.6, 0), r * 0.55, r * 0.4, ids(&"moss"), s + 1, true)
	if rnd(s, 5) > 0.4:
		var m := p0.lerp(p1, 0.3 + rnd(s, 6) * 0.4)
		mushrooms(int(m.x), int(m.y + r), int(m.z), s + 7)


func boulder(x: int, y: int, z: int, s: int, size := 1.0, mossy := true) -> void:
	var r := (5.0 + rnd(s, 1) * 6.0) * size
	vol.fill_blob(Vector3(x, y + r * 0.3, z), Vector3(r * 1.2, r * 0.8, r), ids(&"stone"), 0.4, s)
	if mossy:
		vol.fill_blob(Vector3(x, y + r * 0.75, z), Vector3(r * 0.9, r * 0.4, r * 0.75), ids(&"moss"), 0.5, s + 1, true)


## Highest solid voxel within a few voxels of y (ignores canopies far overhead). v2: swaying voxels (fern
## fronds, grass, leaves) are not ground: a toadstool perched on a frond floated 5-11 voxels up, in the
## body's way (WALKABILITY.md: it closed sampled forest routes).
func _ground_near(x: int, y: int, z: int) -> int:
	for yy in range(y + 6, y - 8, -1):
		var v := vol.get_voxel(x, yy, z)
		if v != 0 and not (v2 and _sways(v)):
			return yy
	return y


var _sway := PackedByteArray()


func _sways(v: int) -> bool:
	if _sway.is_empty():
		var e: Array = pal.get("_entries")
		_sway.resize(256)
		for i in range(1, mini(256, e.size())):
			_sway[i] = 1 if float(e[i][1]) > 0.0 else 0
	return _sway[v] == 1


func _air(x: int, y: int, z: int, id: int) -> void:
	if vol.get_voxel(x, y, z) == 0:
		vol.set_voxel(x, y, z, id)
