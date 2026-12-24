class_name SiteEntrancePlaces
extends RefCounted
## The entrance pieces of the places in the open country that a region marks on its map (docs/slice/site-dungeons/
## ENTRANCES.md, "The places of the open country"): a sinkhole with a river in it, a street under the dunes, a stepped
## pyramid in the forest, a split geode, a chapel built of bones, a black tower, an altar among leaning stones, the
## crater round a blighted heart and a fallen lava tube.
## Each style is a generator of its own on SiteDungeonEntrance's builder `b` and keeps its axes and its contract: the
## way comes from the +z edge along x = cx, at least CLEAR_W wide and CLEAR_H high, its steps rise RISE at most, the
## door stands on a floor before the dark. Sizes and plan come only from the seed, the tier and the recipe's ranges,
## never from the family or the culture, because a baked table of sizes relies on it; what a family adds of its own
## (scatter, trees) is drawn last. Colours only one piece needs lie in its recipe (`groups`, and `glow` for those that
## shine). Pure, worker-safe, SiteRng and VoxelVolume hashes only.

const STYLES := ["sinkhole", "buried_street", "ziggurat", "geode", "ossuary", "black_tower", "altar_ring", "blight",
	"lava_tube"]
const RISE := SiteDungeonEntrance.RISE


static func build(b: SiteDungeonEntrance._B, style: String) -> bool:
	if not style in STYLES:
		return false
	_register(b)
	match style:
		"sinkhole": _sinkhole(b)
		"buried_street": _street(b)
		"ziggurat": _ziggurat(b)
		"geode": _geode(b)
		"ossuary": _ossuary(b)
		"black_tower": _black_tower(b)
		"altar_ring": _altar_ring(b)
		"blight": _blight(b)
		"lava_tube": _lava_tube(b)
	return true


## The recipe's own colours, in the order of their names. A volume has 255 colours and the overworld kit with the
## entrances' groups fills them, so these take over ids of groups no entrance uses (`spare_groups`), in this piece's own
## palette only. A list may begin with the name of a group whose surface it has; else it is stone, or glass if it shines.
static func _register(b: SiteDungeonEntrance._B) -> void:
	var free: Array[int] = []
	for g: String in b.D.get("spare_groups", []):
		if b.pal.groups.has(StringName(g)):
			for id: int in b.pal.groups[StringName(g)]:
				free.append(id)
			b.pal.groups.erase(StringName(g))
	var at := 0
	for key: String in ["groups", "glow"]:
		var gs: Dictionary = b.rec.get(key, {})
		var ks: Array = gs.keys()
		ks.sort()
		for g: String in ks:
			var like := "glass" if key == "glow" else "stone"
			var ids: Array[int] = []
			for h: String in gs[g]:
				if not h.begins_with("#"):
					like = h
				elif at < free.size():
					b.pal._entries[free[at]] = [Color.html(h).srgb_to_linear(), 0.0, key == "glow",
						int(VoxelPalette.SURFACE.get(StringName(like), VoxelPalette.Surface.STONE))]
					ids.append(free[at])
					at += 1
			b.pal.groups[StringName(g)] = ids


# ------------------------------------------------------------------ helpers

static func _dark(b: SiteDungeonEntrance._B) -> int:
	return int((b.pal.groups[&"dark"] as Array)[0])


## The floor of a stair that starts at z_s, goes down toward -z and has n steps.
static func _fz(z: int, z_s: int, going: int, y0: int, n: int) -> int:
	return y0 if z > z_s else y0 - RISE * mini(n, (z_s - z) / going + 1)


## A lined stair down from z_s and a passage of `run` behind its foot, ending in the dark. Forward of `open_to` it is
## open to the sky, behind it roofed. Returns the first z of the way (the dark wall).
static func _down(b: SiteDungeonEntrance._B, z_s: int, going: int, y0: int, n: int, run: int, floor: StringName, lin: StringName,
		open_to: int) -> int:
	var V := b.vol
	var x0 := b.cx - b.hw
	var x1 := b.cx + b.hw - 1
	var z_back := z_s - going * n - run
	for z in range(maxi(z_back - 3, 0), z_s + 1):
		var y := _fz(z, z_s, going, y0, n)
		var opened := z >= open_to
		var hi := b.G - 1 if opened else mini(y + b.wh + 3, b.G - 1)
		for x: int in [x0 - 4, x0 - 3, x0 - 2, x0 - 1, x1 + 1, x1 + 2, x1 + 3, x1 + 4]:
			for yy in range(maxi(y - 4, 0), hi + 1):
				V.set_voxel(x, yy, z, b.mason(lin, z, yy, x))
		if not opened:
			for yy in range(y + b.wh, hi + 1):
				for x in range(x0, x1 + 1):
					V.set_voxel(x, yy, z, b.mason(lin, z, yy, x))
		b.air(Vector3i(x0, y, z), Vector3i(x1, b.H - 1 if opened else y + b.wh - 1, z))
		var nose := z <= z_s and z > z_s - going * n and (z_s - z) % going == 0
		for x in range(x0, x1 + 1):
			V.fill_column(x, z, maxi(y - 4, 0), y - 2, b.pal.pick(floor, x / 5, y, z / 6))
			V.set_voxel(x, y - 1, z, b.dark_id(floor) if nose and b.h01(x, z) < 0.3 else b.pal.ppick(floor, x, y, z))
	b.way_end(y0 - RISE * n, z_back)
	return z_back


## The last steps before the dark widened into a rough vault, and the dark behind it as wide, so that a natural way does not
## end in a cut doorway.
static func _vault(b: SiteDungeonEntrance._B, fl: int, z_back: int, run: int, half: int, h: int) -> void:
	for z in range(maxi(z_back - 3, 0), z_back + run + 1):
		for x in range(b.cx - half, b.cx + half):
			var u := absf(x + 0.5 - b.cx) / half
			var t := int(h * pow(1.0 - pow(u, 2.4), 0.55) * (0.86 + 0.28 * b.nz(x, z, 5.0, 11)))
			if absf(x + 0.5 - b.cx) < b.hw:
				t = maxi(t, b.wh)
			if t < 3:
				continue
			if z <= z_back:
				b.vol.fill_column(x, z, fl - 1, fl + t - 1, _dark(b))
			else:
				b.vol.fill_column(x, z, fl, fl + t - 1, 0)


## A prism of six sides from `a` along `dir`, ending in a point: a crystal, a shard, a standing splinter of rock.
static func _shard(b: SiteDungeonEntrance._B, a: Vector3, dir: Vector3, ln: float, r: float, g: StringName, tip := 0.35) -> void:
	var gi: Array = b.pal.groups[g]
	var d := dir.normalized()
	var u := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP).normalized()
	var v := d.cross(u)
	var n: Array[Vector3] = [u, u * 0.5 + v * 0.866, u * -0.5 + v * 0.866]
	var e := a + d * ln
	var lo := Vector3i((a.min(e) - Vector3.ONE * (r + 1.0)).floor()).clamp(Vector3i.ZERO, Vector3i(b.W - 1, b.H - 2, b.Dz - 1))
	var hi := Vector3i((a.max(e) + Vector3.ONE * (r + 1.0)).ceil()).clamp(Vector3i.ZERO, Vector3i(b.W - 1, b.H - 2, b.Dz - 1))
	var t0 := ln * (1.0 - tip)
	var shade: Array[int] = []                            # each face one shade, by how it lies to the sky and the left
	for k in 6:
		var f := n[k / 2] * (1.0 if k % 2 == 0 else -1.0)
		shade.append(clampi(int((f.dot(Vector3(-0.5, 0.6, 0.55)) * 0.5 + 0.5) * gi.size()), 0, gi.size() - 1))
	for y in range(lo.y, hi.y + 1):
		for z in range(lo.z, hi.z + 1):
			for x in range(lo.x, hi.x + 1):
				var p := Vector3(x + 0.5, y + 0.5, z + 0.5) - a
				var t := p.dot(d)
				if t < 0.0 or t > ln:
					continue
				var rr2 := r if t < t0 else r * (ln - t) / (ln - t0) + 0.35
				var best := 0
				var bd := 0.0
				var off := false
				for k in 3:
					var q := p.dot(n[k])
					if absf(q) > rr2:
						off = true
						break
					if absf(q) > bd + 0.5:
						bd = absf(q)
						best = k * 2 + (1 if q < 0.0 else 0)
				if not off:
					b.vol.set_voxel(x, y, z, int(gi[mini(shade[best] + (1 if t > t0 else 0), gi.size() - 1)]))


static func _tap(b: SiteDungeonEntrance._B, a: Vector3, e: Vector3, ra: float, rb: float, g: StringName, only_air := false) -> void:
	a.y = minf(a.y, b.H - 4.0)
	e.y = minf(e.y, b.H - 4.0)
	b.vol.fill_taper(a, e, ra, rb, b.ids(g), b.salt % 97, only_air)


## The tops of a line of columns as they are now, so that a root laid along them does not climb on itself.
static func _creep(b: SiteDungeonEntrance._B, x: float, z: float, ang: float, ln: int, r0: float, r1: float, g: StringName, wob := 0.25,
		ymax := 9999) -> void:
	var pts: Array[Vector3] = []
	var px := x
	var pz := z
	var last := -1
	for k in ln / 4 + 1:
		var xi := int(px)
		var zi := int(pz)
		if xi < 4 or zi < 4 or xi >= b.W - 4 or zi >= b.Dz - 4 or b.in_keep(xi, zi, int(r0) + 1):
			break
		var t := b.vol.get_column_top(xi, zi)
		if t < 1 or t > ymax:
			break
		if last >= 0 and absi(t - last) > 3 and not pts.is_empty():
			pts.append(Vector3(px, maxi(last, t) + 0.5, pz))      # over an edge first, then down its face
		pts.append(Vector3(px, t + 0.5, pz))
		last = t
		ang += (b.R.f() - 0.5) * 2.0 * wob
		px += cos(ang) * 4.0
		pz += sin(ang) * 4.0
	for k in range(1, pts.size()):
		var ta := float(k - 1) / pts.size()
		var tb := float(k) / pts.size()
		b.vol.fill_taper(pts[k - 1], pts[k], lerpf(r0, r1, ta), lerpf(r0, r1, tb), b.ids(g), b.salt % 89, false)


## A dead tree whose trunk and boughs all lean toward `away` (radians in the xz plane), as if pushed.
static func _bent_tree(b: SiteDungeonEntrance._B, x: int, z: int, away: float, h: float, g: StringName, bend := 0.8) -> void:
	var y := b.vol.get_column_top(x, z)
	if y < 0 or b.in_keep(x, z, 8):
		return
	var d := Vector3(cos(away), 0, sin(away))
	var p := Vector3(x + 0.5, y - 3.0, z + 0.5)
	var seg := 5
	var pts: Array[Vector3] = [p]
	for k in seg:
		var t := float(k + 1) / seg
		p += (Vector3.UP * (1.0 - bend * t * 0.75) + d * bend * t).normalized() * (h / seg)
		pts.append(p)
	for k in seg:
		_tap(b, pts[k], pts[k + 1], lerpf(4.2, 1.1, float(k) / seg), lerpf(4.2, 1.1, float(k + 1) / seg), g)
	for k in b.R.i(4, 6):
		var i := b.R.i(2, seg)
		var a: Vector3 = pts[i]
		var an := away + (b.R.f() - 0.5) * 2.2
		var ln := h * (0.2 + b.R.f() * 0.2)
		var e := a + Vector3(cos(an) * ln, ln * (0.1 + b.R.f() * 0.5), sin(an) * ln)
		_tap(b, a, e, 1.7, 0.7, g)
		_tap(b, a.lerp(e, 0.6), a.lerp(e, 0.6) + Vector3(cos(an + 0.8) * ln * 0.5, ln * 0.3, sin(an + 0.8) * ln * 0.5), 1.0, 0.6, g)


## Arched fronds round one root.
static func _fern(b: SiteDungeonEntrance._B, x: int, z: int, sz: int) -> void:
	if x < sz + 1 or z < sz + 1 or x >= b.W - sz - 1 or z >= b.Dz - sz - 1 or b.in_keep(x, z, sz):
		return
	var y := b.vol.get_column_top(x, z) + 1
	if y <= 0 or y + sz + 2 >= b.H:
		return
	b.vol.fill_column(x, z, y, y + 1, b.pal.pick(&"fern", x, y, z))
	for k in 7:
		var a := TAU * k / 7.0 + b.h01(x, z, k)
		var py := y + 1
		for t in range(1, sz + 1):
			var ny := y + 1 + int(sz * 0.7 * sin(PI * 0.8 * t / sz))
			var fx := x + roundi(cos(a) * t)
			var fz := z + roundi(sin(a) * t)
			for yy in range(mini(py, ny), maxi(py, ny) + 1):
				if b.vol.get_voxel(fx, yy, fz) == 0:
					b.vol.set_voxel(fx, yy, fz, b.pal.pick(&"fern", fx, yy, fz))
			py = ny


## Takes away what a cut has left hanging: lumps over y0, in the columns x0..x1 and z0..z1, that touch neither row y0 nor
## anything that does. Columns are read as runs, so that it costs little.
static func _sweep(b: SiteDungeonEntrance._B, y0: int, x0: int, z0: int, x1: int, z1: int) -> void:
	var data := b.vol.get_data()
	var plane := b.W * b.Dz
	var w := x1 - x0 + 1
	var lo := PackedInt32Array()
	var hi := PackedInt32Array()
	var col := PackedInt32Array()
	var up := PackedInt32Array()                          # the lump a run belongs to; what stands on y0 is run 0
	lo.append(-1)
	hi.append(-1)
	col.append(-1)
	up.append(0)
	var from := PackedInt32Array()
	for z in range(z0, z1 + 1):
		for x in range(x0, x1 + 1):
			from.append(lo.size())
			var top := b.vol.get_column_top(x, z)
			var c := x + b.W * z
			var y := y0
			while y <= top:
				if data[c + plane * y] == 0:
					y += 1
					continue
				var a := y
				while y <= top and data[c + plane * y] != 0:
					y += 1
				up.append(0 if a == y0 else up.size())
				lo.append(a)
				hi.append(y - 1)
				col.append(c)
	from.append(lo.size())
	for i in from.size() - 1:
		for j: int in [i - 1, i - w - 1, i - w, i - w + 1]:
			if j < 0 or absi(i % w - j % w) > 1:
				continue
			for p in range(from[i], from[i + 1]):
				for q in range(from[j], from[j + 1]):
					if lo[p] <= hi[q] and lo[q] <= hi[p]:
						var ra := p
						while up[ra] != ra:
							ra = up[ra]
						var rb := q
						while up[rb] != rb:
							rb = up[rb]
						up[maxi(ra, rb)] = mini(ra, rb)
						up[p] = mini(ra, rb)
						up[q] = mini(ra, rb)
	for p in range(1, lo.size()):
		var r := p
		while up[r] != r:
			r = up[r]
		if r != 0:
			b.vol.fill_column(col[p] % b.W, col[p] / b.W, lo[p], hi[p], 0)


# ------------------------------------------------------------------ the pieces

## A round pit fallen in through beds of limestone: jutting and hollow courses all the way down, a spur of broken
## ledges going down it to a gravel shore, a second ledge winding round the wall, and at the foot a river that comes
## out of a dark cave. Slabs tilt round the lip, ferns hang over it and a tree has gone down across it.
static func _sinkhole(b: SiteDungeonEntrance._B) -> void:
	var r := b.rr("w", [140, 164]) / 2
	var n := b.desc / RISE
	var going := 7
	b.begin(2 * r + 60, b.desc + 10 + 80, 2 * r + 90, b.desc + 10)
	b.slab()
	var V := b.vol
	var R := b.R
	var G := b.G
	var cx := b.cx
	var fl := G - b.desc
	var zc := b.Dz - 42 - r
	var rock := b.m("rock")
	var rock2 := b.m("rock2")
	var floor := b.m("floor")
	var water := b.m("water")
	var side := 1 if R.chance(0.5) else -1            # the side the river lies on; the winding ledge takes the other
	var z_s := zc + r - 4
	var z_foot := z_s - going * n
	var z_back := zc - r - 20
	# the beds: [y0, y1, how far the wall stands out, colour]
	var beds: Array = []
	var y := G - 1
	var k := 0
	while y >= fl:
		var th := R.i(5, 9)
		beds.append([maxi(y - th + 1, fl), y, (R.f() * 3.0 + 4.0) if k % 2 == 0 else -R.f() * 2.0, k])
		y -= th
		k += 1
	var rid: Array = b.pal.groups[rock]
	var rid2: Array = b.pal.groups[rock2]
	var wid := b.ids(water)
	for z in range(maxi(zc - r - 16, 0), mini(zc + r + 16, b.Dz)):
		for x in range(maxi(cx - r - 16, 0), mini(cx + r + 16, b.W)):
			var dx := x - cx
			var dz := z - zc
			var d := sqrt(float(dx * dx + dz * dz)) + (b.nz(x, z, 26.0) - 0.5) * 22.0 + (b.nz(x, z, 7.0, 3) - 0.5) * 5.0
			if d > r + 12:
				continue
			for bed: Array in beds:
				var ki := int(bed[3])
				var g: Array = rid if ki % 2 == 0 else rid2
				var top := int(bed[1])
				if top < G - 1 or d < r + 3:
					V.fill_column(x, z, int(bed[0]), top, int(g[int(b.nz(x, z, 10.0, ki) * 6.0) % g.size()]))
					V.set_voxel(x, int(bed[0]), z, b.dark_id(rock2))
			# the spur of ledges, its sides uneven
			var lz := _fz(z, z_s, going, G, n)
			var sway := 10.0 * sin(z * 0.075 + b.salt % 5) * signf(dx)       # it winds a little to either side of the straight way
			var spur := absi(dx) <= b.hw + 1 + int(maxf(sway, 0.0) + b.nz(x * 0.4, z, 9.0, 6) * 6.0) and z > z_foot
			# the winding ledge: an angle from the front, round the far side from the river
			var ang := atan2(float(-side * dx), float(dz))
			var wind := fl
			if ang > 0.35 and d > r - 22:
				wind = maxi(fl, G - int(b.desc * clampf((ang - 0.35) / 2.3, 0.0, 1.0)) / 4 * 4)
			for bed: Array in beds:
				var rad := r - (G - int(bed[1])) * 0.16 - float(bed[2])
				if d >= rad:
					continue
				var lo := maxi(int(bed[0]), wind)
				if spur:
					lo = maxi(lo, lz)
				if lo <= int(bed[1]):
					V.fill_column(x, z, lo, int(bed[1]), 0)
			var t := V.get_column_top(x, z)
			if d < r - 4 and t < G - 1 and t > fl and b.h01(x, z, 8) < 0.75:
				V.set_voxel(x, t, z, b.pal.ppick(floor if spur else &"moss" if b.nz(x, z, 9.0, 9) > 0.5 else rock, x, t, z))
	# the shore, the river and the talus at the wall's foot
	for z in range(4, zc + r):
		for x in range(cx - r, cx + r + 1):
			if V.get_column_top(x, z) >= fl:
				continue
			var bend := int(6.0 * sin(z * 0.045 + b.salt % 7) + 5.0 + maxf(z - zc + 40, 0.0) * 0.16)
			var wx := side * (x - cx) - b.hw - 3
			if wx > bend and wx < bend + 30 + int(b.nz(x, z, 8.0, 5) * 10.0) and z < zc + r * 0.62:
				V.fill_column(x, z, fl - 5, fl - 3, wid[(x + z * 3) % wid.size()])
				V.set_voxel(x, fl - 3, z, b.pal.ppick(water, x, 0, z * 3, 5.0))
				V.fill_column(x, z, fl - 2, fl - 1, 0)
			else:
				V.set_voxel(x, fl - 1, z, b.pal.ppick(floor, x, fl, z))
	# the cave the river comes out of
	var half := b.hw + 22
	for z in range(z_back + 1, zc - r + 34):
		for x in range(cx - half, cx + half + 1):
			var u := absf(x - cx - side * 7.0) / (half - 6.0)
			if u >= 1.0:
				continue
			var h := int((b.wh + 10) * pow(1.0 - pow(u, 2.6), 0.5) + (b.nz(x, z, 7.0, 7) - 0.5) * 8.0)
			if h < 2:
				continue
			var wx := side * (x - cx) - b.hw - 3
			var low := wx > 2 + int(b.nz(x, z, 8.0, 5) * 4.0)
			V.fill_column(x, z, fl - 2 if low else fl, fl + h, 0)
			V.fill_column(x, z, fl - 5, (fl - 3) if low else fl - 1, wid[(x + z) % wid.size()] if low else b.pal.ppick(floor, x, fl, z))
			if z <= z_back + 3:
				V.fill_column(x, z, fl - 2, fl + h, _dark(b))
	for z in range(z_back, zc + r + 4):
		var fy := _fz(z, z_s, going, G, n)
		b.air(Vector3i(cx - b.hw, fy, z), Vector3i(cx + b.hw - 1, fy + b.wh - 1 if z < zc - r + 34 else b.H - 1, z))
		for x in range(cx - b.hw, cx + b.hw):
			V.set_voxel(x, fy - 1, z, b.pal.ppick(floor, x, fy, z) if b.h01(x, z, 4) < 0.7 else b.pal.pick(rock, x, fy, z))
	b.way_end(fl, z_back)
	b.keep_way(z_back)
	# the ground swells over the cave
	for z in range(z_back - 3, zc - r + 2):
		for x in range(cx - half - 4, cx + half + 5):
			if V.get_column_top(x, z) == G - 1:
				var e := minf(minf(half + 5 - absi(x - cx), z - z_back + 4), 12.0) / 12.0
				b.hcol(x, z, 1 + int(5.0 * e * b.nz(x, z, 12.0, 9) * 1.4), StringName(String(b.fam.get("soil", "dirt"))), b.gnd())
	# teeth over the cave
	for i in R.i(7, 11):
		var x := cx + R.i(-half + 8, half - 8)
		var z := zc - r + R.i(4, 18)
		var top := fl + 20
		while top < G - 2 and V.get_voxel(x, top, z) == 0:
			top += 1
		if top < G - 2 and top - fl > b.wh + 2:
			_tap(b, Vector3(x, top + 2, z), Vector3(x, top - R.i(4, 9), z), 2.2, 0.5, rock)
	# broken slabs round the lip, thicker at the back
	for i in int(30 + 10 * b.s):
		var a := TAU * i / int(30 + 10 * b.s) + R.f() * 0.12
		var back := 0.5 - 0.5 * sin(a)
		var rad := r + R.i(1, 7)
		var x := cx + int(cos(a) * rad)
		var z := zc + int(sin(a) * rad)
		if b.in_keep(x, z, 11) or R.chance(0.12):
			continue
		var hh := 3.0 + back * R.i(3, 11) + R.f() * 3.0
		b.blob(Vector3(x, G - 1, z), Vector3(R.i(7, 13), hh, R.i(6, 11)), rock if i % 3 else rock2, 0.4)
		if back > 0.55 and i % 2 == 0:
			b.blob(Vector3(x - cos(a) * 3, G + hh * 0.7, z - sin(a) * 3), Vector3(R.i(8, 13), 3.5, R.i(7, 10)), rock, 0.35)
	# fallen blocks on the shore
	for i in R.i(6, 10):
		var x := cx - side * R.i(b.hw + 12, r - 18)
		var z := zc + R.i(-r / 2, r / 2)
		if V.get_column_top(x, z) == fl - 1:
			b.blob(Vector3(x, fl + 1, z), Vector3(R.i(4, 9), R.i(3, 7), R.i(4, 8)), rock, 0.45)
	b.cover_tops(0, 0, b.W - 1, b.Dz - 1, b.m("cover"), 0.45, G)
	# the fallen tree: its roots torn up on the grass, its crown hanging over the pit
	var tz := zc - int(r * (0.2 + R.f() * 0.25))
	var tx := cx - side * (r + 14)
	var root := Vector3(tx, G + 6, tz)
	var crown := Vector3(cx - side * int(r * 0.12), G + 13, tz - R.i(10, 24))
	crown.x = cx - side * maxf(absf(crown.x - cx), b.hw + 14.0)
	var wood := b.m("wood")
	_tap(b, root, crown, 5.2, 2.6, wood)
	b.blob(root + Vector3(-side * 4, 1, 0), Vector3(4, 12, 12), StringName(String(b.fam.get("soil", "dirt"))), 0.4)
	for i in 9:
		var a := TAU * i / 9.0 + R.f() * 0.4
		_tap(b, root + Vector3(-side * 4, 1, 0), root + Vector3(-side * R.i(7, 11), 1 + sin(a) * 15, cos(a) * 15), 1.8, 0.6, wood)
	for i in 5:
		var at := root.lerp(crown, 0.62 + 0.09 * i)
		var e := at + Vector3(side * R.i(4, 12), R.i(4, 16) * (1 if i % 2 else -1), R.i(-15, 15))
		_tap(b, at, e, 1.7, 0.7, wood)
		if i % 2:
			b.blob(e, Vector3(6, 5, 6), &"leaf", 0.5, true)
	# roots and creepers hanging in from the lip
	for i in 46:
		var a := TAU * R.f()
		var rad := r - 12.0
		while rad < r + 6.0:
			var vx := cx + int(cos(a) * rad)
			var vz := zc + int(sin(a) * rad)
			if V.get_voxel(vx, G - 2, vz) != 0:
				break
			rad += 1.0
		var x2 := cx + int(cos(a) * (rad - 1.0))
		var z2 := zc + int(sin(a) * (rad - 1.0))
		if rad >= r + 6.0 or b.in_keep(x2, z2, 1) or V.get_voxel(x2, G - 2, z2) != 0:
			continue
		var ln := R.i(8, 30)
		for q in ln:
			if V.get_voxel(x2, G - 1 - q, z2) != 0 and q > 0:
				break
			V.set_voxel(x2, G - 1 - q, z2, b.pal.pick(&"leaf" if i % 3 else wood, x2, q, z2))
		V.set_voxel(cx + int(cos(a) * rad), G, zc + int(sin(a) * rad), b.pal.pick(&"moss", x2, 0, z2))
	for i in int(34 * b.s):
		var a := TAU * R.f()
		var rad := r + R.i(2, 14)
		_fern(b, cx + int(cos(a) * rad), zc + int(sin(a) * rad), R.i(4, 7))
	b.anchors.drips.append(Vector3(cx + side * (b.hw + 8), fl + b.wh, zc - r + 8))
	b.path_strip(z_s, floor)
	b.scatter(int(50 * b.s), 4, 4, b.W - 5, b.Dz - 5)


## A town the sand has swallowed: a tiled dome, a leaning minaret and the tops of walls stand out of wind-ribbed dunes,
## and one street still goes down between two house fronts to a door under the dome.
static func _street(b: SiteDungeonEntrance._B) -> void:
	var w := b.rr("w", [196, 220])
	var d := b.rr("d", [190, 208])
	var hm := b.rr("h", [112, 132])
	var n := b.desc / RISE
	var going := 7
	b.begin(w, b.desc + 8 + hm + 34, d, b.desc + 8)
	b.slab()
	var V := b.vol
	var R := b.R
	var G := b.G
	var cx := b.cx
	var fl := G - b.desc
	var walls := b.m("walls")
	var trim := b.m("trim")
	var sand := b.m("sand")
	var tile := b.m("tiles")
	var dk := _dark(b)
	var side := 1 if R.chance(0.5) else -1            # the minaret's side
	var sw := b.hw + 7                                # half the street
	var z_s := b.Dz - 44
	var z_foot := z_s - going * n
	var z_d := z_foot - 8                             # the face of the house at the street's end
	var z_back := z_d - 30
	# the dunes, higher at the back, ribbed across the wind
	var sid: Array = b.pal.groups[sand]
	var slant := (R.f() - 0.5) * 0.8
	var hs := PackedInt32Array()
	hs.resize(b.W * b.Dz)
	for z in b.Dz:
		for x in b.W:
			var back := clampf(float(z_s + 14 - z) / 90.0, 0.0, 1.0)
			var h := (b.nz(x, z, 46.0) - 0.22) * 44.0 * (0.35 + 0.65 * back)
			var away := clampf((absf(x - cx) - sw - 2.0) / 26.0, 0.0, 1.0)
			h *= away if z > z_d - 4 else 1.0
			var hh := b.fall(x, z, int(maxf(h, 0.0)), 30.0)
			if z > b.Dz - 34:
				hh = int(hh * clampf((b.Dz - 4 - z) / 30.0, 0.0, 1.0))
			var wave := sin((z + slant * x + b.nz(x, z, 24.0, 2) * 26.0) * 0.72)
			if hh > 0 and wave > 0.35:
				hh += 1
			hs[z * b.W + x] = hh
			var c := int(sid[2 % sid.size()]) if wave > 0.35 else (int(sid[1]) if wave < -0.4 else int(sid[0]))
			if hh > 0:
				V.fill_column(x, z, G, G + hh - 1, int(sid[0]))
			V.set_voxel(x, G + hh - 1, z, c)
	# wall tops of other houses
	var rooms := [[-side * (sw + 44), z_d - 26, 25, 21], [side * (sw + 40), z_s - 26, 21, 17], [-side * (sw + 46), z_s - 16, 18, 14]]
	for q: Array in rooms:
		var rx := cx + int(q[0]) + R.i(-4, 4)
		var rz := int(q[1]) + R.i(-5, 5)
		var ex := int(q[2]) + R.i(-3, 4)
		var ez := int(q[3]) + R.i(-3, 4)
		var hh := R.i(16, 34)
		var tilt := (R.f() - 0.5) * 0.5
		for z in range(maxi(rz - ez, 4), mini(rz + ez, b.Dz - 5) + 1):
			for x in range(maxi(rx - ex, 4), mini(rx + ex, b.W - 5) + 1):
				var on_x := absi(z - rz) > ez - 5
				if not on_x and absi(x - rx) <= ex - 5:
					continue
				if absi(x - cx) < sw + 9 or (on_x and absi(x - rx) < 5 and z > rz):
					continue
				var top := int(hh * clampf(0.2 + 1.2 * b.nz(x, z, 15.0, 7) + tilt * (x - rx) / ex, 0.05, 1.1))
				top = top / 4 * 4 + (2 if b.h01(x / 5, z / 5, 6) < 0.4 else 0)
				if on_x and absi(absi(x - rx) - 11) < 3 and top < 27:
					top = mini(top, 11)
				for y in range(G - 2, G + top):
					if on_x and absi(absi(x - rx) - 11) < 3 and y > G + 10 and y < G + 19:
						continue
					V.set_voxel(x, y, z, b.mason(walls, x if on_x else z, y, z if on_x else x))
		_sweep(b, G + 9, maxi(rx - ex, 4), maxi(rz - ez, 4), mini(rx + ex, b.W - 5), mini(rz + ez, b.Dz - 5))
	# the street: paved steps, drifted at the sides
	for z in range(z_d, z_s + 1):
		var y := _fz(z, z_s, going, G, n)
		b.air(Vector3i(cx - sw, y, z), Vector3i(cx + sw - 1, b.H - 1, z))
		for x in range(cx - sw, cx + sw):
			V.fill_column(x, z, y - 4, y - 1, b.pal.pick(trim, x / 6, y, z / 5))
			if (z_s - z) % going == 0 and z > z_foot:
				V.set_voxel(x, y - 1, z, b.dark_id(trim))
			var over := absi(x * 2 + 1 - cx * 2) / 2 - b.hw
			if over >= 0:
				V.fill_column(x, z, y, y + int((over + 1) * 1.3 * b.nz(x * 0.5, z, 12.0, 8) * 1.6), int(sid[(x + z) % 2]))
			elif b.nz(x, z, 7.0, 4) > 0.56:
				V.set_voxel(x, y - 1, z, b.pal.ppick(sand, x, y, z))
	# the two fronts; the minaret's side stands taller
	for sd: int in [-1, 1]:
		var tall := sd == side
		var f0 := cx - sw - 8 if sd < 0 else cx + sw
		var hh := R.i(38, 50) if tall else R.i(20, 30)
		for z in range(z_d - 6, z_s - 6):
			var t := float(z - z_d) / (z_s - z_d)
			var top := int(hh * clampf(1.15 - t * 0.75 + (b.nz(z, sd * 40, 13.0, 9) - 0.5) * 0.8, 0.06, 1.0)) / 4 * 4
			for x in range(f0, f0 + 8):
				var y0 := _fz(z, z_s, going, G, n) - 4
				var hy := top + (2 if b.h01(x, z / 6, 2) < 0.3 else 0)
				for y in range(y0, G + hy):
					V.set_voxel(x, y, z, b.mason(walls, z, y, x))
		var face := cx - sw - 1 if sd < 0 else cx + sw
		# upper windows in frames, beam ends over them, a blocked door at the street's level
		for i in 3:
			var wz := z_d + 13 + i * 21
			var wy := G + 8 - i * 3
			if V.get_voxel(face, wy + 14, wz) == 0:
				continue
			for z in range(wz - 6, wz + 7):
				for y in range(wy - 2, wy + 17):
					var h := b.arch_top(z + 0.5 - wz, 9, 14, "pointed")
					var in_hole := y >= wy and h > 0 and y - wy < h
					for q in 3:
						var x := face + sd * q
						if in_hole:
							V.set_voxel(x, y, z, 0 if q < 2 else dk)
						elif q == 0:
							V.set_voxel(x, y, z, b.pal.pick(tile if y >= wy + 14 or (y + z) % 5 == 0 else trim, 1, y / 3, z / 3))
			for q in 4:
				var bz := wz - 9 + q * 6
				if V.get_voxel(face, wy + 21, bz) != 0:
					b.box(Vector3i(mini(face, face - sd * 4), wy + 20, bz), Vector3i(maxi(face, face - sd * 4), wy + 21, bz + 1), b.m("timber"))
		var bdz := z_d + 26
		var by := _fz(bdz, z_s, going, G, n)
		for z in range(bdz - 7, bdz + 8):
			for y in range(by, by + 30):
				var h := b.arch_top(z + 0.5 - bdz, 13, 28, "round")
				if y - by < h:
					V.set_voxel(face, y, z, b.pal.ppick(sand, y, z, 0) if y - by < 13 - absi(z - bdz) / 2 else dk)
	# the house at the street's end, its door and the drum and dome over it
	var fw := sw + 16
	var ftop := G + 30
	for x in range(cx - fw, cx + fw):
		var t2 := ftop + (4 if (x - cx + 200) % 10 < 5 else 0)
		if b.h01(x / 7, 4) < b.wear * 0.7:
			t2 -= 6
		for y in range(fl - 3, t2):
			for z in range(z_d - 8, z_d):
				V.set_voxel(x, y, z, b.mason(walls, x, y, z))
	for y: int in [G + 17, G + 18, G + 19, G + 20, G + 21]:
		for x in range(cx - fw, cx + fw):
			if b.h01(x / 4, y / 2, 3) > b.wear * 0.5:
				V.set_voxel(x, y, z_d, int((b.pal.groups[tile] as Array)[(absi(x - cx) + y) / 3 % 2]) if y != G + 17 and y != G + 21 else b.pal.pick(trim, x, y, 0))
	var dc := Vector3(cx - side * R.i(0, 6), G + 26, z_d - 46)
	var dr := 38.0 * minf(b.s, 1.15)
	for y in range(G - 6, int(dc.y)):
		for z in range(int(dc.z - dr) - 2, int(dc.z + dr) + 3):
			for x in range(int(dc.x - dr) - 2, int(dc.x + dr) + 3):
				var ax := absf(x + 0.5 - dc.x)
				var az := absf(z + 0.5 - dc.z)
				var o := maxf(maxf(ax, az), (ax + az) * 0.7071)
				if o < dr + 1.0 and o > dr - 4.0:
					V.set_voxel(x, y, z, b.mason(walls, x if az > ax else z, y, 3) if y < int(dc.y) - 4 else b.pal.pick(trim, x / 5, y, z / 5))
	var tid: Array = b.pal.groups[tile]
	var hole := Vector3(dc.x + side * dr * 0.45, dc.y + dr * 0.72, dc.z + dr * 0.35)
	for y in range(0, int(dr * 1.12)):
		var ry := dr * sqrt(maxf(1.0 - pow(y / (dr * 1.12), 2.0), 0.0))
		for z in range(int(dc.z - ry) - 1, int(dc.z + ry) + 2):
			for x in range(int(dc.x - ry) - 1, int(dc.x + ry) + 2):
				var dx := x + 0.5 - dc.x
				var dz := z + 0.5 - dc.z
				var q := sqrt(dx * dx + dz * dz)
				if q > ry or (q < ry - 7.0 and y < int(dr * 1.12) - 8):
					continue
				if Vector3(x, dc.y + y, z).distance_to(hole) < 9.0 + b.nz(x, z, 4.0, 5) * 6.0:
					continue
				var a := atan2(dz, dx)
				var rib := absf(sin(a * 8.0)) < 0.16
				var bare := b.nz(x + y, z, 11.0, 6) < 0.3 + b.wear * 0.28
				var id := int(tid[int(b.h01(int(a * 14.0), y / 3) * tid.size()) % tid.size()])
				if bare:
					id = b.pal.pick(walls, x / 3, y / 2, z / 3)
				elif rib:
					id = b.pal.pick(trim, x, y, z)
				V.set_voxel(x, int(dc.y) + y, z, id)
	var tip := int(dc.y + dr * 1.12)
	b.box(Vector3i(int(dc.x) - 2, tip - 6, int(dc.z) - 2), Vector3i(int(dc.x) + 1, tip + 3, int(dc.z) + 1), trim)
	b.box(Vector3i(int(dc.x) - 1, tip + 4, int(dc.z) - 1), Vector3i(int(dc.x), tip + 11, int(dc.z)), b.m("metal"))
	# the way through the door
	for z in range(z_back - 3, z_d + 1):
		for x: int in range(cx - b.hw - 5, cx - b.hw) + range(cx + b.hw, cx + b.hw + 5):
			for y in range(fl - 3, fl + b.wh + 4):
				V.set_voxel(x, y, z, b.mason(walls, z, y, x))
	var dw := 2 * b.hw + 6
	var dh := b.arch_h(dw, b.wh + 6, "pointed")
	b.arch_ring(cx, fl, dw, dh, "pointed", z_d, z_d + 1, trim, 5)
	b.arch_ring(cx, fl, dw + 10, dh + 5, "pointed", z_d, z_d, tile, 3)
	b.arch_cut(cx, fl, dw, dh, "pointed", z_d - 9, z_d + 2)
	b.air(Vector3i(cx - b.hw, fl, z_back + 1), Vector3i(cx + b.hw - 1, fl + b.wh - 1, z_d + 1))
	b.box(Vector3i(cx - b.hw, fl - 1, z_back + 1), Vector3i(cx + b.hw - 1, fl - 1, z_d + 2), trim)
	b.way_end(fl, z_back)
	b.keep_way(z_back)
	# the minaret, leaning over the street
	var mr := 10.5
	var mx := float(cx + side * (sw + 40))
	var mz := float(z_d + R.i(-6, 10))
	var lean := Vector2(-side * (0.09 + R.f() * 0.07), (R.f() - 0.5) * 0.08)
	var gal := int(hm * 0.68)
	for y in range(-14, hm):
		var ox := mx + lean.x * y
		var oz := mz + lean.y * y
		var rad := mr - y * 0.018
		if y >= gal - 5 and y < gal + 2:
			rad += minf(y - gal + 6, 5)
		elif y >= gal + 2 and y < gal + 7:
			rad += 4.5
		elif y >= gal + 7:
			rad = 6.2
		var cap := y - (hm - 13)
		if cap >= 0:
			rad = 7.4 * sqrt(maxf(1.0 - pow(cap / 13.0, 2.0), 0.0)) + 0.6
		for z in range(int(oz - rad) - 1, int(oz + rad) + 2):
			for x in range(int(ox - rad) - 1, int(ox + rad) + 2):
				var dx := x + 0.5 - ox
				var dz := z + 0.5 - oz
				var q := dx * dx + dz * dz
				if q > rad * rad or G + y < 0:
					continue
				var a := atan2(dz, dx)
				if y >= gal + 2 and y < gal + 7 and q < pow(rad - 1.6, 2.0) and q > 45.0:
					continue                                            # the gallery behind its parapet
				if y >= gal + 2 and y < gal + 7 and b.h01(int(a * 4.0), 11) < b.wear * 0.6 and q > 45.0:
					continue
				var id := 0
				if cap >= 0:
					id = int(tid[int(b.h01(int(a * 5.0), y / 2) * tid.size()) % tid.size()])
				elif y >= gal + 9 and y < gal + 20 and absf(sin(a * 2.0)) > 0.72 and q > 20.0:
					continue                                            # the lantern's openings
				elif (y % 30 > 23 and y < gal) and q > pow(rad - 2.0, 2.0):
					id = int(tid[(int(a * rad * 0.5 + 60.0) + y) / 2 % 2]) if (int(a * rad + 90.0) + y) % 6 < 4 else b.pal.pick(trim, x, y, z)
				else:
					id = b.mason(walls, int(a * rad + 100.0), y, 2)
				V.set_voxel(x, G + y, z, id)
	for i in 3:
		var y := 14 + i * 26
		var ox := int(mx + lean.x * y)
		b.box(Vector3i(ox - 1, G + y, int(mz + lean.y * y + mr) - 4), Vector3i(ox + 1, G + y + 8, int(mz + lean.y * y + mr) + 1), &"dark")
	# sand lies up against what stands, on the windward side
	var stands := PackedByteArray()
	stands.resize(b.W * b.Dz)
	for z in b.Dz:
		for x in b.W:
			stands[z * b.W + x] = 1 if V.get_voxel(x, G + hs[z * b.W + x] + 5, z) != 0 else 0
	for z in range(3, b.Dz - 3):
		for x in range(3, b.W - 3):
			if absi(x - cx) < sw + 9 and z > z_d - 10:
				continue
			if V.get_voxel(x, G + hs[z * b.W + x], z) != 0 or V.get_voxel(x, G + hs[z * b.W + x] - 1, z) == 0:
				continue
			for q in range(1, 11):
				var xx := x + side * q
				var zz := z - q / 2
				if xx < 0 or xx >= b.W or zz < 0:
					break
				if stands[zz * b.W + xx] != 0:
					var h0 := G + hs[z * b.W + x]
					var lie := b.fall(x, mini(z, b.Dz - 1 - z), int((11 - q) * 0.9) + 1, 26.0)
					V.fill_column(x, z, h0, h0 + lie - 1, int(sid[(x + z + q) % 2]))
					break
	b.path_strip(z_s, sand)
	b.scatter(int(26 * b.s), 4, 4, b.W - 5, b.Dz - 5, G + 20)


## A stepped pyramid the forest has taken back: terraces with cornices and painted panels, a great stair between
## balustrades, a shrine under a roof comb, a strangler fig with its roots down one flank, and on the first terrace,
## where the stair parts, a door under a carved mask.
static func _ziggurat(b: SiteDungeonEntrance._B) -> void:
	var ax := b.rr("w", [186, 206]) / 2
	var th := b.rr("h", [80, 92]) / 4                  # the four upper terraces
	var y1 := 24                                       # the first terrace: six steps
	b.begin(2 * ax + 28, 10 + y1 + th * 4 + 60, 2 * ax + 74, 10)
	b.slab()
	var V := b.vol
	var R := b.R
	var G := b.G
	var cx := b.cx
	var walls := b.m("walls")
	var trim := b.m("trim")
	var paint := b.m("paint")
	var zf := b.Dz - 66
	var zc := zf - ax
	var side := 1 if R.chance(0.5) else -1             # the overgrown side
	var rec1 := 25
	var rec2 := (ax - rec1 - 32) / 3
	var core: Array = b.pal.groups[walls]
	var halves: Array[int] = [ax, ax - rec1, ax - rec1 - rec2, ax - rec1 - 2 * rec2, ax - rec1 - 3 * rec2]
	var ys: Array[int] = [G]
	for k in 5:
		ys.append(G + y1 + th * k)
	# the terraces
	for k in 5:
		var h: int = halves[k]
		var lo := Vector3i(cx - h, ys[k], zc - h)
		var hi := Vector3i(cx + h - 1, ys[k + 1] - 1, zc + h - 1)
		if k == 0:
			lo.y = G - 2
		for y in range(lo.y, hi.y + 1):
			V.fill_box(Vector3i(lo.x, y, lo.z), Vector3i(hi.x, y, hi.z), int(core[(y / 4 + k) % core.size()]))
		for y in range(lo.y, hi.y + 1):
			var up := hi.y - y
			var foot := y - lo.y
			var out := 2 if up < 5 else (1 if foot < 4 else 0)
			for t in range(-out, 2 * h + out):
				for f in 4:
					var g := trim if up < 5 or foot < 4 else walls
					var panel := up >= 7 and foot >= 6 and posmod(t - h, 26) in range(5, 21) and absi(t - h) > b.hw + 44
					var id := b.mason(g, t, y, f)
					if panel and b.nz(t, y + k * 40, 8.0, 6) > 0.42 + b.wear * 0.2:
						id = b.pal.ppick(paint, t, y, f)
					var chip := up < 3 and b.nz(t, k * 30 + f * 90, 9.0, 8) < 0.2 + b.wear * 0.25
					for o in range(-3 if panel else 0, out + 1):
						if o >= out + 1 - (1 if chip else 0) and out > 0:
							continue
						var x := 0
						var z := 0
						match f:
							0: x = cx - h + t; z = zc + h - 1 + o
							1: x = cx - h + t; z = zc - h - o
							2: x = cx - h - o; z = zc - h + t
							3: x = cx + h - 1 + o; z = zc - h + t
						V.set_voxel(x, y, z, 0 if panel and o > -2 else id)
	for k in 5:                                         # the terraces' floors
		var h: int = halves[k]
		var y := ys[k + 1] - 1
		for z in range(zc - h, zc + h):
			for x in range(cx - h, cx + h):
				if k < 4 and absi(x - cx) < halves[k + 1] - 1 and absi(z - zc) < halves[k + 1] - 1:
					continue
				if posmod(x + (z / 9) * 5, 11) == 0 or posmod(z, 9) == 0:
					V.set_voxel(x, y, z, b.dark_id(walls))
				else:
					V.set_voxel(x, y, z, int(core[int(b.h01((x + (z / 9) * 5) / 11, z / 9, k) * core.size()) % core.size()]))
	# the great stair: six broad steps to the first terrace, then steep to the top between balustrades
	var sw := b.hw + 34
	var z_s := zf + 27
	var tid: Array = b.pal.groups[trim]
	for z in range(zf - 10, z_s + 1):
		var i := mini((z_s - z) / 6 + 1, 6)
		for x in range(cx - sw, cx + sw):
			var rail := absi(x * 2 + 1 - cx * 2) / 2 > sw - 8
			var y := G + 4 * i + (6 if rail else 0)
			if rail and z > z_s - 5:
				y = G + 14
			if z > zf - 4 and z <= zf + 2:
				V.fill_column(x, z, y, ys[1] + 2, 0)      # the terrace's cornice stops at the stair
			V.fill_column(x, z, G - 2, y - 1, int(tid[int(b.h01(x / 9, i, z / 6) * tid.size()) % tid.size()]))
			if (z_s - z) % 6 == 0 and not rail:
				V.set_voxel(x, y - 1, z, b.dark_id(trim) if b.h01(x, z) < 0.35 else int(tid[0]))
	var top_y := ys[5]
	var z_a := zf - 12                                  # the steep flight's foot on the first terrace
	var z_b := zc + halves[4] - 2
	var ns := (top_y - ys[1]) / 4
	for z in range(z_b, z_a + 1):
		var i := mini(int(float(z_a - z) * ns / (z_a - z_b)) + 1, ns)
		for x in range(cx - sw, cx + sw):
			var rail := absi(x * 2 + 1 - cx * 2) / 2 > sw - 8
			var y := ys[1] + 4 * i + (6 if rail else 0)
			if y - 1 > V.get_column_top(x, z):
				V.fill_column(x, z, ys[1], y - 1, int(tid[int(b.h01(x / 9, i, 5) * tid.size()) % tid.size()]))
				if not rail and b.h01(x, i, z) < 0.12 + b.wear * 0.3:
					V.set_voxel(x, y - 1, z, b.dark_id(trim))
	# stone heads at the balustrades' feet
	for sd: int in [-1, 1]:
		var hx := cx + sd * (sw - 4) - (1 if sd < 0 else 0)
		_beast_head(b, hx, G, z_s + 2, trim)
	# the portal: a block set into the stair, a mask over the door
	var z_p := zf - 20
	var py := ys[1]
	var pw := b.hw + 13
	var ph := b.wh + 24
	for z in range(z_p - 44, z_p + 1):
		for x in range(cx - pw, cx + pw):
			for y in range(py, py + ph):
				if z == z_p or x == cx - pw or x == cx + pw - 1 or y == py + ph - 1 or absi(x - cx) <= b.hw + 3:
					V.set_voxel(x, y, z, b.mason(walls, x if z == z_p else z, y, z))
	b.box(Vector3i(cx - pw - 2, py + ph - 4, z_p - 20), Vector3i(cx + pw + 1, py + ph, z_p + 2), trim)
	b.box(Vector3i(cx - pw + 2, py, z_p + 1), Vector3i(cx - b.hw - 3, py + b.wh, z_p + 2), trim)
	b.box(Vector3i(cx + b.hw + 2, py, z_p + 1), Vector3i(cx + pw - 3, py + b.wh, z_p + 2), trim)
	b.box(Vector3i(cx - pw, py + b.wh, z_p + 1), Vector3i(cx + pw - 1, py + b.wh + 5, z_p + 4), trim)
	_mask(b, cx, py + b.wh + 6, z_p + 1, pw - 2, 14, trim, paint)
	var z_back := z_p - 40
	b.air(Vector3i(cx - b.hw, py, z_back + 1), Vector3i(cx + b.hw - 1, py + b.wh - 1, zf + 2))
	b.air(Vector3i(cx - b.hw, py + b.wh, z_p + 5), Vector3i(cx + b.hw - 1, py + ph + 8, zf + 2))
	b.box(Vector3i(cx - b.hw, py - 1, z_back + 1), Vector3i(cx + b.hw - 1, py - 1, z_p), b.m("floor"))
	b.way_end(py, z_back)
	b.keep_way(z_back)
	# the shrine on the top
	var sh := halves[4] - 9
	var sy := top_y
	b.wall(Vector3i(cx - sh, sy, zc - sh), Vector3i(cx + sh - 1, sy + 25, zc + sh - 1), walls, true)
	b.box(Vector3i(cx - sh - 2, sy + 20, zc - sh - 2), Vector3i(cx + sh + 1, sy + 23, zc + sh + 1), trim)
	b.box(Vector3i(cx - 8, sy, zc + sh - 6), Vector3i(cx + 7, sy + 16, zc + sh + 2), &"dark")
	b.air(Vector3i(cx - 8, sy, zc + sh - 4), Vector3i(cx + 7, sy + 16, zc + sh + 3))
	for x in range(cx - sh + 3, cx + sh - 3):
		var ht := 26 + int(14.0 * (1.0 - absf(x + 0.5 - cx) / sh)) / 4 * 4 - (6 if b.h01(x / 6, 9) < b.wear * 0.6 else 0)
		for y in range(sy + 26, sy + ht):
			for z in range(zc - 4, zc + 3):
				if (x - cx + 100) % 8 < 3 and (y - sy) % 8 > 4 and y < sy + ht - 3:
					continue
				V.set_voxel(x, y, z, b.mason(trim, x, y, z))
	_sweep(b, sy + 6, cx - sh - 3, zc - sh - 3, cx + sh + 3, zc + sh + 3)
	# a corner that has slid: a bite out of two terraces and its stones below
	var kc := R.i(1, 2)
	var bx := cx - side * halves[kc]
	var bz := zc + halves[kc]
	b.blob_air(Vector3(bx, ys[kc + 1] + 2, bz), Vector3(24, th * 0.9, 24), 0.5)
	for i in 16:
		var rx := bx - side * R.i(-10, 12)
		var rz := bz + R.i(-10, 12)
		var ry := V.get_column_top(rx, rz)
		if ry > 0 and not b.in_keep(rx, rz, 8):
			b.blob(Vector3(rx, ry + 1, rz), Vector3(R.i(3, 7), R.i(2, 5), R.i(3, 6)), walls, 0.4)
	b.cover_tops(0, 0, b.W - 1, b.Dz - 1, b.m("cover"), 0.55, G)
	# the fig: a trunk on the second terrace, roots over every edge below it, a crown over the corner
	var fx := cx + side * (halves[2] - 5)
	var fz := zc + int(halves[2] * 0.45)
	var fy := V.get_column_top(fx, fz)
	var roots := b.m("roots")
	for i in 10:
		var a := (0.0 if side > 0 else PI) + (i - 4.5) * 0.42 + (R.f() - 0.5) * 0.2
		_creep(b, fx, fz, a, R.i(90, 170), 3.8, 1.2, roots, 0.2)
	var tk := Vector3(fx, fy - 2, fz)
	var bough := tk + Vector3(side * 5, 46, 4)
	_tap(b, tk, bough, 9.0, 5.0, roots)
	for i in 6:
		var a := TAU * i / 6.0 + R.f()
		var e := bough + Vector3(cos(a) * 24, 12 + R.i(0, 10), sin(a) * 24)
		e.x = clampf(e.x, 16, b.W - 17)
		_tap(b, bough, e, 3.6, 2.0, roots)
		b.blob(e, Vector3(R.i(13, 17), R.i(8, 11), R.i(13, 17)), &"leaf", 0.5, true)
	b.blob(bough + Vector3(0, 22, 0), Vector3(18, 11, 18), &"leaf", 0.5, true)
	# creepers down the faces, thick on the overgrown side
	for i in 150:
		var k := R.i(0, 4)
		var h: int = halves[k]
		var on_side := R.chance(0.6)
		var t := R.i(-h, h - 1)
		if not on_side and side * t < 0 and R.chance(0.75):
			continue
		var x := cx + t if not on_side else (cx + h + 2 if side > 0 else cx - h - 3)
		var z := zc + h + 2 if not on_side else zc + t
		if absi(x - cx) < sw + 2 and z > zc:
			continue
		var top := ys[k + 1] - 1
		var ln := R.i(6, ys[k + 1] - ys[k])
		for w in R.i(1, 3):
			var xx := x + (0 if on_side else w)
			var zz := z + (w if on_side else 0)
			if xx < 0 or xx >= b.W or zz >= b.Dz or V.get_voxel(xx - (side if on_side else 0), top, zz - (0 if on_side else 1)) == 0:
				continue
			for y in range(top - ln + w * 2, top + 1):
				if V.get_voxel(xx, y, zz) == 0:
					V.set_voxel(xx, y, zz, b.pal.pick(&"leaf", xx, y / 2, zz))
	for i in int(20 * b.s):
		var x := R.i(cx - ax + 6, cx + ax - 6)
		var z := R.i(zc - ax + 6, zf - 4)
		if side * (x - cx) > -20 or i % 3 == 0:
			_fern(b, x, z, R.i(4, 7))
	b.path_strip(z_s + 1)
	b.scatter(int(70 * b.s), 4, zf - 20, b.W - 5, b.Dz - 5)


## A beast's head of cut stone looking down the way, its foot at y.
static func _beast_head(b: SiteDungeonEntrance._B, x: int, y: int, z: int, g: StringName) -> void:
	b.box(Vector3i(x - 5, y - 1, z - 6), Vector3i(x + 5, y + 12, z + 2), g)
	b.box(Vector3i(x - 4, y, z + 3), Vector3i(x + 4, y + 5, z + 7), g)
	b.box(Vector3i(x - 3, y + 3, z + 7), Vector3i(x + 3, y + 3, z + 7), &"dark")
	for sd: int in [-1, 1]:
		b.box(Vector3i(x + sd * 3 - 1, y + 7, z + 2), Vector3i(x + sd * 3 + 1, y + 9, z + 2), &"dark")
		b.box(Vector3i(x + sd * 4 - 1, y + 13, z - 2), Vector3i(x + sd * 4 + 1, y + 15, z + 1), g)


## A carved mask in relief: two ringed eyes, a nose and a row of teeth, scrolls to either side.
static func _mask(b: SiteDungeonEntrance._B, cx: int, y: int, z: int, half: int, h: int, g: StringName, paint: StringName) -> void:
	for yy in h:
		for x in range(-half, half):
			var a := absi(x * 2 + 1) / 2
			var d := 0
			if a < 3:
				d = 3 if yy < 9 else 1                                 # the nose
			elif a < 12 and yy >= 5 and yy < 13:
				var e := maxi(absi(a - 7), absi(yy - 9))
				d = 2 if e >= 3 else (0 if e >= 1 else 2)
				if e in [1, 2]:
					b.vol.set_voxel(cx + x, y + yy, z - 1, b.pal.pick(paint, x, yy, 0))
			elif yy < 4 and a < 13:
				d = 2 if a % 4 < 2 else 0                              # the teeth
			elif a >= 13:
				var e2 := maxi(absi(a - 18), absi(yy - 7))
				d = 2 if e2 in [2, 5] or (e2 < 5 and a > 18 and yy == 7) else 0
			for q in d:
				b.vol.set_voxel(cx + x, y + yy, z + q, b.pal.pick(g, x / 3, yy / 3, q))


## A boulder as big as a house, split down the middle: dull rock outside, then the shell's bands, then crystals, tall
## ones standing in the crack and thrown out on the ground before it. One walks into the crack.
static func _geode(b: SiteDungeonEntrance._B) -> void:
	var a := b.rr("w", [132, 150]) / 2.0
	var bz := b.rr("d", [120, 134]) / 2.0
	var hh := float(b.rr("h", [84, 98]))
	var n := b.desc / RISE
	b.begin(int(2 * a) + 56, b.desc + 10 + int(hh) + 34, int(2 * bz) + 66, b.desc + 10)
	b.slab()
	var V := b.vol
	var R := b.R
	var G := b.G
	var cx := b.cx
	var fl := G - b.desc
	var zc := b.Dz - 50 - int(bz)
	var rock := b.m("rock")
	var crystal := b.m("crystal")
	var shine := b.m("shine")
	var c := Vector3(cx + R.i(-4, 4), G + hh * 0.26, zc)
	var rad := Vector3(a, hh * 0.76, bz)
	b.blob(c, rad, rock, 0.22)
	# lumps on the outside before the shell is laid, so that the bands stay whole
	for i in R.i(9, 13):
		var t := TAU * R.f()
		var up := R.f() * 0.8
		var p := c + Vector3(cos(t) * rad.x * sqrt(1.0 - up * up), up * rad.y, sin(t) * rad.z * sqrt(1.0 - up * up)) * 0.9
		b.blob(p, Vector3(R.i(12, 22), R.i(9, 15), R.i(12, 22)), rock, 0.5)
	for q: Array in [["band1", 11.0], ["band2", 15.0], ["band3", 18.0], ["band1", 20.0], ["crystal", 23.0]]:
		b.blob(c, rad - Vector3.ONE * float(q[1]), b.m(String(q[0])), 0.16)
	V.fill_blob(c, rad - Vector3.ONE * 31.0, PackedInt32Array([0]), 0.3, b.salt % 991)
	# the crack: open to the front and above, closing toward the back, its sides jagged
	var z_front := zc + int(bz) + 14
	var z_shut := zc - int(bz * 0.42)
	var lean := (R.f() - 0.5) * 0.16
	for z in range(z_shut - 24, z_front + 1):
		var k := clampf(float(z - z_shut + 24) / (z_front - z_shut), 0.0, 1.0)
		for y in range(G, b.H):
			var yy := y - G
			if z < z_shut and yy > b.wh - (z_shut - z):
				break
			var half := b.hw + 3 + int(yy * (0.12 + 0.2 * k) + k * 5.0 + (b.nz(y * 0.7, z, 9.0, 3) - 0.5) * 9.0)
			if yy > hh * 0.62 and k < 0.6:
				half = int(half * k / 0.6)
			var mid := cx + int(lean * maxf(yy - b.wh, 0.0))
			if half > 0:
				V.fill_box(Vector3i(mid - half, y, z), Vector3i(mid + half - 1, y, z), 0)
	# the way in: natural ledges down to the back of the hollow
	var going := 9
	var z_s := zc + int(bz * 0.42)
	var z_back := mini(z_s - going * n - 12, zc - int(bz) + 6)
	var floor := b.m("floor")
	for z in range(z_back, z_front + 8):
		var y := _fz(z, z_s, going, G, n)
		for x in range(cx - b.hw - 8, cx + b.hw + 8):
			var paved := (y < G or b.h01(x, z, 5) < 0.5) and x >= cx - b.hw - 3 and x < cx + b.hw + 3
			for yy in range(y - 5, y):
				if paved or V.get_voxel(x, yy, z) == 0:
					V.set_voxel(x, yy, z, b.pal.ppick(floor, x, yy, z))
		b.air(Vector3i(cx - b.hw, y, z), Vector3i(cx + b.hw - 1, y + b.wh - 1, z))
		if y < G:
			for x: int in range(cx - b.hw - 4, cx - b.hw) + range(cx + b.hw, cx + b.hw + 4):
				V.fill_column(x, z, y - 3, G - 1, b.pal.ppick(b.m("band2"), x, z / 3, z))
	b.way_end(fl, z_back)
	_vault(b, fl, z_back, 14, b.hw + 9, b.wh + 12)
	b.keep_way(z_back)
	# crystals: out of the hollow's walls toward the crack, tall ones by the way, some thrown out in front
	for i in 44:
		var t := PI * R.f() - PI * 0.5
		var sd := 1 if i % 2 == 0 else -1
		var dir := Vector3(sd * cos(t), sin(t) * 0.8 + 0.1, (R.f() - 0.5) * 1.5).normalized()
		var p := c + Vector3(dir.x * (rad.x - 27.0), dir.y * (rad.y - 27.0), dir.z * (rad.z - 27.0))
		if p.y < G - 2:
			p.y = G - 2
		var ln := R.i(12, 26) * 1.0
		var to := (Vector3(cx + sd * (b.hw + 4), p.y + R.i(-4, 12), p.z + R.i(-8, 8)) - p).normalized()
		var room := absf(p.x - cx) - b.hw - 3.0
		var at := Vector3i(p - to * 3.0)
		if room < 8.0 or V.get_voxel(at.x, at.y, at.z) == 0:
			continue
		_shard(b, p - to * 3.0, to, minf(ln, room), R.f() * 2.2 + 2.0, shine if i % 5 == 0 else crystal)
	for sd: int in [-1, 1]:
		for i in 7:
			var z := z_front - 16 - i * 11 + R.i(-3, 3)
			var x := cx + sd * (b.hw + 8 + R.i(0, 5))
			var ln := R.i(22, 46) * b.s
			var g := shine if (i + (1 if sd > 0 else 0)) % 4 == 1 else crystal
			_shard(b, Vector3(x, G - 4, z), Vector3(sd * (0.1 + R.f() * 0.4), 1.0, (R.f() - 0.4) * 0.6), ln, R.f() * 2.0 + 3.2, g)
			_shard(b, Vector3(x + sd * 4, G - 4, z + 4), Vector3(sd * (0.5 + R.f() * 0.5), 1.0, R.f() - 0.5), ln * 0.5, 2.6, crystal)
	# two or three giants through the split at the top
	for i in R.i(3, 4):
		var sd := 1 if i % 2 == 0 else -1
		var p := Vector3(cx + sd * (18 + i * 3), G + hh * 0.52, zc - 8 + i * 9)
		while absf(p.x - cx) < a and V.get_voxel(int(p.x), int(p.y), int(p.z)) == 0:      # rooted in the shell
			p.x += sd
		p.x += sd * 2.0
		_shard(b, p, Vector3(-sd * (0.3 + R.f() * 0.25), 1.0, 0.2 + R.f() * 0.25), hh * (0.4 + R.f() * 0.16), 5.0 + R.f() * 1.6, crystal if i else shine)
	for i in R.i(5, 7):
		var sd := 1 if i % 2 == 0 else -1
		var x := cx + sd * (b.hw + R.i(16, 40))
		var z := z_front + R.i(-8, 16)
		_shard(b, Vector3(x, G - 3, z), Vector3(sd * R.f() * 0.6, 1.0, (R.f() - 0.3) * 0.8), R.i(10, 24), 2.4 + R.f() * 1.6, crystal)
		_shard(b, Vector3(x + 3, G - 2, z + 2), Vector3(R.f() - 0.5, 0.8, R.f() - 0.5), R.i(6, 12), 1.8, shine if i % 3 == 0 else crystal)
	# shell broken off the edge lies before the crack
	for i in R.i(6, 9):
		var sd := 1 if i % 2 == 0 else -1
		var x := cx + sd * (b.hw + R.i(12, 46))
		var z := z_front + R.i(-4, 22)
		if not b.in_keep(x, z, 9) and z < b.Dz - 8:
			b.blob(Vector3(x, G + 1, z), Vector3(R.i(5, 10), R.i(4, 7), R.i(5, 9)), rock, 0.4)
	_sweep(b, G + 12, 0, 0, b.W - 1, b.Dz - 1)
	b.anchors["cold"] = [Vector3(cx, G + b.wh * 0.6, zc), Vector3(cx, G + 14, zc + bz * 0.6)]
	b.cover_tops(0, 0, b.W - 1, b.Dz - 1, b.m("cover"), 0.3, G + int(hh * 0.45), (b.pal.groups[crystal] as Array) + (b.pal.groups[shine] as Array) + (b.pal.groups[b.m("band1")] as Array) + (b.pal.groups[b.m("band2")] as Array) + (b.pal.groups[b.m("band3")] as Array))
	b.path_strip(z_front - 4, floor)
	b.scatter(int(50 * b.s), 4, 4, b.W - 5, b.Dz - 5, G + 6)


## A small chapel that a settlement keeps for its dead: lime-washed walls with courses of skulls in niches, bands of
## stacked long bones, a door arched in bones, a lantern of ribs on a post, a clipped hedge and a swept path.
static func _ossuary(b: SiteDungeonEntrance._B) -> void:
	var bw := b.rr("w", [82, 92]) / 2 * 2
	var bd := maxi(b.rr("d", [104, 116]), 104)
	var hw2 := b.rr("h", [62, 68])
	var n := b.desc / RISE
	var steep := 0.86 + b.R.f() * 0.34
	var ridge := int((bw * 0.5 + 5) * steep) + 1
	var bells := b.R.chance(0.6)                          # a bell cote, or a spire of bone on the ridge
	var roof_h := ridge
	b.begin(bw + 84, b.desc + 8 + hw2 + roof_h + 40, bd + 78, b.desc + 8)
	b.slab()
	var V := b.vol
	var R := b.R
	var G := b.G
	var cx := b.cx
	var walls := b.m("walls")
	var trim := b.m("trim")
	var roof := b.m("roof")
	var bone := b.m("bone")
	var dk := _dark(b)
	var z1 := b.Dz - 46
	var z0 := z1 - bd + 1
	var x0 := cx - bw / 2
	var x1 := x0 + bw - 1
	var wt := G + hw2 - 1
	b.box(Vector3i(x0 - 3, G - 2, z0 - 3), Vector3i(x1 + 3, G + 3, z1 + 3), trim)
	V.fill_box(Vector3i(x0, G, z0), Vector3i(x1, wt, z1), b.pal.pick(walls, 1, 1, 1))
	for y in range(G + 4, wt + 1):
		for x in range(x0, x1 + 1):
			V.set_voxel(x, y, z1, _lime(b, walls, x, y))
			V.set_voxel(x, y, z0, _lime(b, walls, x, y + 50))
		for z in range(z0, z1 + 1):
			V.set_voxel(x0, y, z, _lime(b, walls, z + 90, y))
			V.set_voxel(x1, y, z, _lime(b, walls, z + 190, y))
	# the roof and its gables
	for x in range(x0 - 5, x1 + 6):
		var ry := wt + 1 + int((bw * 0.5 + 5 - absf(x + 0.5 - cx)) * steep)
		if x >= x0 and x <= x1:
			for z in range(z0, z1 + 1):
				V.fill_column(x, z, wt + 1, ry - 1, b.pal.pick(walls, x, 2, z))
			for y in range(wt + 1, ry):
				V.set_voxel(x, y, z1, _lime(b, walls, x, y))
		for z in range(z0 - 4, z1 + 5):
			var row := (absi(x - cx)) / 5
			V.fill_column(x, z, ry - 1, ry + 2, b.pal.pick(roof, (z + row % 2 * 3) / 6, row, 1))
			if absi(x - cx) % 5 == 0:
				V.set_voxel(x, ry + 2, z, b.dark_id(roof))
	b.box(Vector3i(cx - 2, wt + ridge, z0 - 4), Vector3i(cx + 1, wt + ridge + 3, z1 + 4), trim)
	# corner piers of trim, a bone cornice under the eaves
	for x: int in [x0 - 1, x1 - 5]:
		b.box(Vector3i(x, G, z1 - 5), Vector3i(x + 6, wt, z1 + 2), trim)
		b.box(Vector3i(x, G, z0 - 1), Vector3i(x + 6, wt, z0 + 5), trim)
	# the front: courses of niches with bands of bone ends between them
	var pitch := 11
	var row_h := 14
	var rows := (hw2 - 8) / row_h
	var ring := b.hw + 14
	for i in rows:
		var y := G + 7 + i * row_h
		for x in range(x0 + 7, x1 - 6):
			for q in 3:
				if absi(x * 2 + 1 - cx * 2) / 2 >= ring - 4 or y > G + b.wh + 12:
					var knob := (x - cx + 300 + (q % 2) * 2) % 4 < 2
					V.set_voxel(x, y - 4 + q, z1 + 1, b.pal.pick(bone, x / 2, q, i) if knob else dk)
		for sd: int in [-1, 1]:
			var nx := pitch / 2 + 1
			while nx + 4 < bw / 2 - 6:
				var x := cx + sd * nx - (0 if sd > 0 else 1)
				if nx - 4 >= ring - 3 or y > G + b.wh + 12:
					_niche(b, Vector3i(x, y, z1), 0, bone)
				nx += pitch
	# the sides: two courses all along, buttresses between
	for sd: int in [-1, 1]:
		var fx := x0 if sd < 0 else x1
		for i in [1, 2]:
			var y := G + 7 + int(i) * row_h
			for z in range(z0 + 8, z1 - 7):
				for q in 3:
					V.set_voxel(fx + sd, y - 4 + q, z, b.pal.pick(bone, z / 2, q, i) if (z + (q % 2) * 2) % 4 < 2 else dk)
			var z := z1 - 14
			while z > z0 + 10:
				_niche(b, Vector3i(fx, y, z), sd, bone)
				z -= pitch
		for k in 4:
			var z := z1 - 28 - k * 27
			if z > z0 + 4:
				b.box(Vector3i(mini(fx, fx + sd * 6), G, z), Vector3i(maxi(fx, fx + sd * 6), G + 38, z + 5), trim)
				b.box(Vector3i(mini(fx, fx + sd * 4), G + 39, z), Vector3i(maxi(fx, fx + sd * 4), G + 46, z + 5), trim)
	# the gable: a rose of long bones round one great skull
	var gy := wt + int(bw * 0.2)
	for k in 16:
		var t := TAU * k / 16.0
		_bone(b, Vector3(cx, gy, z1 + 1) + Vector3(cos(t) * 7.5, sin(t) * 7.5, 0), Vector3(cx, gy, z1 + 1) + Vector3(cos(t) * 14.0, sin(t) * 14.0, 0), bone)
	b.box(Vector3i(cx - 5, gy - 6, z1 + 1), Vector3i(cx + 4, gy + 5, z1 + 1), &"dark")
	b.box(Vector3i(cx - 4, gy - 1, z1 + 1), Vector3i(cx + 3, gy + 4, z1 + 3), bone)
	b.box(Vector3i(cx - 3, gy - 5, z1 + 1), Vector3i(cx + 2, gy - 2, z1 + 2), bone)
	for x: int in [cx - 3, cx + 1]:
		b.box(Vector3i(x, gy, z1 + 3), Vector3i(x + 1, gy + 2, z1 + 3), &"dark")
	for x: int in [cx - 2, cx, cx + 2]:
		V.set_voxel(x, gy - 4, z1 + 2, dk)
	# the door, its arch of long bones set like the rays of a fan, stacked bones for jambs
	var dw := 2 * b.hw + 4
	var dh := b.arch_h(dw, b.wh + 6, "round")
	b.arch_ring(cx, G, dw, dh, "round", z1 + 1, z1 + 2, trim, 11)
	b.arch_cut(cx, G, dw, dh, "round", z1 - 8, z1 + 4)
	for k in 17:
		var t := PI * k / 16.0
		var o := Vector3(cx, G + dh - dw * 0.5, z1 + 3)
		_bone(b, o + Vector3(cos(t), sin(t), 0) * (dw * 0.5 + 1.5), o + Vector3(cos(t), sin(t), 0) * (dw * 0.5 + 9.5), bone)
	for sd: int in [-1, 1]:
		var jx := cx + sd * (dw / 2 + 1) - (1 if sd < 0 else 0)
		var y := G + 5
		while y < G + dh - dw / 2 - 2:
			_bone(b, Vector3(jx, y, z1 + 3), Vector3(jx + sd * 8, y, z1 + 3), bone)
			y += 4
	var ky := G + dh + 6
	b.box(Vector3i(cx - 4, ky - 3, z1 + 2), Vector3i(cx + 3, ky + 5, z1 + 5), bone)      # the keystone skull
	for x: int in [cx - 3, cx + 1]:
		b.box(Vector3i(x, ky, z1 + 5), Vector3i(x + 1, ky + 2, z1 + 5), &"dark")
	V.set_voxel(cx - 1, ky - 1, z1 + 5, dk)
	V.set_voxel(cx, ky - 1, z1 + 5, dk)
	b.air(Vector3i(cx - b.hw, G, z1 - 8), Vector3i(cx + b.hw - 1, G + b.wh - 1, z1 + 5))
	b.box(Vector3i(cx - b.hw - 2, G - 1, z1 - 8), Vector3i(cx + b.hw + 1, G - 1, z1 + 4), trim)
	# the stair within
	var z_s := z1 - 10
	for z in range(z_s - 6 * n, z_s + 1):
		for x: int in range(cx - b.hw - 1, cx - b.hw) + range(cx + b.hw, cx + b.hw + 1):
			for y in range(G, G + b.wh + 1):
				V.set_voxel(x, y, z, _lime(b, walls, z, y))
	var z_back := _down(b, z_s, 6, G, n, 22, trim, trim, b.Dz)
	b.air(Vector3i(cx - b.hw, G, z_s - 12), Vector3i(cx + b.hw - 1, G + b.wh - 1, z1))
	b.keep_way(z_back)
	# on the front of the ridge a bell cote, or a spire of bone
	var ty := wt + ridge
	if bells:
		b.box(Vector3i(cx - 9, ty - 4, z1 - 8), Vector3i(cx + 8, ty + 22, z1 - 2), walls)
		b.air(Vector3i(cx - 5, ty + 4, z1 - 8), Vector3i(cx + 4, ty + 16, z1 - 2))
		b.box(Vector3i(cx - 3, ty + 7, z1 - 6), Vector3i(cx + 2, ty + 13, z1 - 4), b.m("metal"))
		b.box(Vector3i(cx - 1, ty + 14, z1 - 5), Vector3i(cx, ty + 17, z1 - 5), b.m("metal"))
		for k in 11:
			b.box(Vector3i(cx - 11 + k, ty + 23 + k, z1 - 10), Vector3i(cx + 10 - k, ty + 23 + k, z1), roof)
	else:
		for k in 3:                                      # one at each end of the ridge and one between
			var z := int(lerpf(z1 - 2, z0 + 2, k / 2.0))
			b.box(Vector3i(cx - 3, ty, z - 3), Vector3i(cx + 2, ty + 5, z + 2), trim)
			var up := 26 - k * 4
			_bone(b, Vector3(cx, ty + 5, z), Vector3(cx, ty + up, z), bone)
			_bone(b, Vector3(cx - 6, ty + up - 8, z), Vector3(cx + 6, ty + up - 8, z), bone)
			_bone(b, Vector3(cx - 4, ty + up - 14, z), Vector3(cx + 4, ty + up - 14, z), bone)
	# the lantern of ribs on its post, a second lamp by the door
	var sd2 := 1 if R.chance(0.5) else -1
	var lx := cx + sd2 * (b.hw + 15)
	var lz := z1 + 24
	b.box(Vector3i(lx - 3, G - 1, lz - 3), Vector3i(lx + 2, G + 2, lz + 2), trim)
	b.box(Vector3i(lx - 1, G + 2, lz - 1), Vector3i(lx, G + 40, lz), b.m("timber"))
	var ax := lx - sd2 * 9
	b.box(Vector3i(mini(lx, ax), G + 39, lz - 1), Vector3i(maxi(lx, ax), G + 40, lz), b.m("timber"))
	_rib_lamp(b, ax, G + 24, lz, bone)
	for t in [-1, 1]:
		var bx := cx + int(t) * (b.hw + 12)
		V.fill_column(bx, z1 + 4, G + 28, G + 30, b.pal.pick(bone, bx, 1, 1))
		V.set_voxel(bx, G + 28, z1 + 3, b.pal.pick(bone, bx, 1, 1))
		V.set_voxel(bx, G + 31, z1 + 4, int((b.pal.groups[&"lamp"] as Array)[0]))
		b.anchors.torches.append(Vector3(bx, G + 32, z1 + 4))
	# the yard: a kerbed path, clipped hedges, a few small stones in rows
	for z in range(z1 + 5, b.Dz - 3):
		for sd: int in [-1, 1]:
			var kx := cx + sd * (b.hw + 1) - (1 if sd < 0 else 0)
			V.set_voxel(kx, G - 1, z, b.pal.pick(trim, 1, 1, z / 4))
	for sd: int in [-1, 1]:
		var hx := cx + sd * (bw / 2 + 12)
		for z in range(z0 + 10, z1 + 34):
			for x in range(hx - 3, hx + 4):
				if x > 2 and x < b.W - 3:
					V.fill_column(x, z, G, G + 9 + (1 if b.h01(x, z) < 0.3 else 0), b.pal.pick(&"bush", x, z / 2, z))
		var xx := cx + sd * (b.hw + 26)
		while absi(xx - cx) < bw / 2 + 12:
			for z in range(z1 + 30, z1 + 35):
				V.fill_column(xx, z, G, G + 9 + (1 if b.h01(xx, z) < 0.3 else 0), b.pal.pick(&"bush", xx, z / 2, z))
			xx += sd
		for k in 3:
			var gx := cx + sd * (b.hw + 20 + k * 9)
			if absi(gx - cx) < bw / 2 + 6 and (sd != sd2 or k > 0):
				b.box(Vector3i(gx - 2, G - 1, z1 + 14), Vector3i(gx + 2, G + 8, z1 + 15), trim)
				b.box(Vector3i(gx - 1, G + 9, z1 + 14), Vector3i(gx + 1, G + 9, z1 + 15), trim)
				for q in 3:
					V.fill_column(gx - 2 + q * 2, z1 + 18, G, G + 1, b.pal.pick(&"tuft", gx, q, 0))
					V.set_voxel(gx - 2 + q * 2, G + 2, z1 + 18, b.pal.pick(&"flower", gx, q, k))
	b.path_strip(z1 + 4, b.m("floor"))
	b.scatter(int(24 * b.s), 4, 4, b.W - 5, b.Dz - 5, G)


## Lime wash: nearly one colour, with a breath of stone under it.
static func _lime(b: SiteDungeonEntrance._B, g: StringName, a: int, y: int) -> int:
	var gi: Array = b.pal.groups[g]
	return int(gi[int((b.nz(a, y, 12.0, 5) * 0.8 + b.h01(a, y, 6) * 0.25) * gi.size()) % gi.size()])


## A niche seven wide and nine high with a skull in it, at p (the skull's middle, its foot, the wall's face): sd 0 looks to
## +z, -1 and 1 to the sides.
static func _niche(b: SiteDungeonEntrance._B, p: Vector3i, sd: int, bone: StringName) -> void:
	const FACE := [".BBB.", "BBBBB", "BBBBB", "B.B.B", "B.B.B", "BB.BB", ".BBB.", ".B.B."]
	var dk := _dark(b)
	for u in range(-4, 5):
		for v in range(-1, 10):
			var rim := absi(u) == 4 or v == -1 or v == 9 or (v == 8 and absi(u) == 3)
			var f := "."
			if v >= 0 and v < 8 and absi(u) <= 2:
				f = String(FACE[7 - v])[u + 2]
			for q in 3:                                     # q 0 at the face, inward
				var at := p + (Vector3i(u, v, -q) if sd == 0 else Vector3i(-sd * q, v, u))
				if rim:
					if q == 0:
						b.vol.set_voxel(at.x, at.y, at.z, b.pal.pick(b.m("trim"), u / 3, v / 3, 0))
				elif f == "B" and q < 2:
					b.vol.set_voxel(at.x, at.y, at.z, b.pal.pick(bone, u, v / 3, p.x + p.z))
				else:
					b.vol.set_voxel(at.x, at.y, at.z, 0 if q == 0 else dk)


## A long bone with knobs at both ends.
static func _bone(b: SiteDungeonEntrance._B, a: Vector3, e: Vector3, g: StringName) -> void:
	_tap(b, a, e, 0.75, 0.75, g)
	for p: Vector3 in [a, e]:
		b.vol.fill_blob(p, Vector3(1.7, 1.7, 1.3), b.ids(g), 0.0, 3)


## A lantern caged in ribs, hanging from y + 15.
static func _rib_lamp(b: SiteDungeonEntrance._B, x: int, y: int, z: int, bone: StringName) -> void:
	var lamp := int((b.pal.groups[&"lamp"] as Array)[0])
	b.vol.fill_column(x, z, y + 12, y + 15, b.pal.pick(b.m("metal"), x, y, z))
	b.vol.fill_box(Vector3i(x - 1, y + 3, z - 1), Vector3i(x + 1, y + 7, z + 1), lamp)
	b.box(Vector3i(x - 1, y + 1, z - 1), Vector3i(x + 1, y + 2, z + 1), bone)
	for k in 6:
		var a := TAU * k / 6.0
		var last := Vector3(x + 0.5, y + 1.5, z + 0.5)
		for t in range(1, 6):
			var h := t / 5.0
			var rad := 4.6 * sin(PI * clampf(h * 0.92 + 0.04, 0.0, 1.0))
			var p := Vector3(x + 0.5 + cos(a) * rad, y + 1.5 + h * 11.0, z + 0.5 + sin(a) * rad)
			_tap(b, last, p, 0.7, 0.7, bone)
			last = p
	b.box(Vector3i(x - 1, y + 11, z - 1), Vector3i(x + 1, y + 13, z + 1), bone)
	b.anchors.lamps.append(Vector3(x, y + 5, z))


## A narrow black tower: eight ribs run from splayed feet to a crown of claws, tainted stone creeps up from the ground,
## and one window high up burns cold. The door goes in between two ribs and down.
static func _black_tower(b: SiteDungeonEntrance._B) -> void:
	var rf := b.rr("w", [76, 86]) / 2.0                 # the foot
	var h := b.rr("h", [200, 220])
	var n := b.desc / RISE
	var crown := 46
	b.begin(int(rf * 2) + 78, b.desc + 10 + h + crown + 6, int(rf * 2) + 92, b.desc + 10)
	b.slab()
	var V := b.vol
	var R := b.R
	var G := b.G
	var cx := b.cx
	var zc := b.Dz - 48 - int(rf)
	var walls := b.m("walls")
	var trim := b.m("trim")
	var taint := b.m("taint")
	var cold := b.m("cold")
	var gi: Array = b.pal.groups[taint]
	var rm := rf * 0.54                                 # the shaft
	var y_c := h - 44                                   # where the crown's chamber begins
	var radius := func(y: int) -> float:
		if y < 34:
			return lerpf(rf * 0.94, rm, sqrt(clampf(y / 34.0, 0.0, 1.0)))
		if y < y_c:
			return lerpf(rm, rm * 0.86, float(y - 34) / (y_c - 34))
		if y < y_c + 12:
			return lerpf(rm * 0.86, rm * 1.16, float(y - y_c) / 12.0)
		return rm * 1.16
	# the shaft, eight-sided, its skin of black courses
	var core := int((b.pal.groups[walls] as Array)[0])
	var reach := PackedFloat32Array()                    # how high the taint has climbed, by angle
	for k in 64:
		reach.append(30.0 + pow(VoxelVolume.fbm(k * 0.3, 3.0, b.salt % 971, 3), 1.5) * h * (1.1 + b.wear * 0.4))
	reach[63] = lerpf(reach[62], reach[0], 0.5)
	for y in range(-4, h):
		var ra: float = radius.call(maxi(y, 0))
		var ri := int(ra * 1.09) + 1
		var string_row := y > 34 and (y - 34) % 34 < 3
		for z in range(-ri, ri + 1):
			for x in range(-ri, ri + 1):
				var px := absf(x + 0.5)
				var pz := absf(z + 0.5)
				var o := maxf(maxf(px, pz), (px + pz) * 0.7071)
				var lim := ra + (1.0 if string_row or y == y_c + 12 else 0.0)
				if o > lim:
					continue
				if o < lim - 2.4:
					V.set_voxel(cx + x, G + y, zc + z, core)
					continue
				var along := z if px > pz * 2.414 else (x if pz > px * 2.414 else (x - z) * 7 / 10)
				var a := atan2(float(z), float(x))
				var kk := (a + PI) / TAU * 63.0
				var top: float = lerpf(reach[int(kk)], reach[mini(int(kk) + 1, 63)], kk - int(kk))
				var id := 0
				if y < top and b.nz(x + z * 0.6, y, 8.0, 7) > 0.14 + 0.4 * y / top:
					id = int(gi[int(b.nz(x - z, y, 5.0, 8) * 5.0) % gi.size()])
				elif string_row:
					id = b.pal.pick(trim, along / 6, y, 0)
				else:
					id = b.mason(walls, along + 60, y, 1)
				V.set_voxel(cx + x, G + y, zc + z, id)
	# the ribs, and the claws they end in: how far these spread and curl is each tower's own
	var spread := 5.0 + R.f() * 9.0
	var curl := R.f() * 12.0 - 4.0
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		var d := Vector3(cos(a), 0, sin(a))
		var last := Vector3.ZERO
		for y in range(-3, h, 3):
			var ra: float = float(radius.call(maxi(y, 0))) * 1.075
			var p := Vector3(cx + 0.5, G + y, zc + 0.5) + d * (ra + 1.5 + maxf(0.0, 20.0 - y) * 0.45)
			if y > -3:
				_tap(b, last, p, 3.0 if y < 40 else 2.5, 3.0 if y < 40 else 2.5, trim)
			last = p
		var broken := b.h01(k, 77) < b.wear * 0.3
		var up := Vector3.UP
		var p1 := last + d * spread + up * 12.0
		var p2 := last + d * (spread + 2.0) + up * 26.0
		var p3 := last + d * curl + up * float(crown - 3)
		_tap(b, last, p1, 3.4, 3.2, trim)
		_tap(b, p1, p2, 3.2, 2.3, trim)
		if not broken:
			_tap(b, p2, p3, 2.3, 0.6, trim)
		_tap(b, p1, p1 + d * 9.0 + up * 5.0, 1.8, 0.5, trim)                 # a spur
		if k % 2 == 0:
			var ym := int(h * 0.5)
			var rr2: float = radius.call(ym)
			var q := Vector3(cx + 0.5, G + ym, zc + 0.5) + d * (rr2 * 1.075)
			_tap(b, q, q + d * 13.0 + up * 11.0, 2.6, 0.5, trim)
	# a small turret hung on one flank, not on every tower
	if R.chance(0.65):
		var ty := G + int(h * (0.42 + R.f() * 0.18))
		var a := (0.0 if R.chance(0.5) else PI) + PI / 4.0 * R.i(0, 1)
		var rr3: float = radius.call(ty - G)
		var tc := Vector3(cx + 0.5 + cos(a) * (rr3 + 5.0), ty, zc + 0.5 - absf(sin(a)) * (rr3 + 5.0))
		V.fill_cone(tc - Vector3(0, 22, 0), 22.0, 1.0, 9.0, b.ids(trim), 0.0, 3)
		V.fill_cone(tc, 30.0, 9.0, 8.4, b.ids(walls), 0.0, 3)
		V.fill_cone(tc + Vector3(0, 30, 0), 3.0, 10.5, 10.5, b.ids(trim), 0.0, 3)
		V.fill_cone(tc + Vector3(0, 33, 0), 27.0, 9.0, 0.6, b.ids(trim), 0.0, 3)
		b.box(Vector3i(int(tc.x) - 1, ty + 9, int(tc.z) + 5), Vector3i(int(tc.x), ty + 20, int(tc.z) + 9), &"dark")
	# the roof between the claws
	V.fill_cone(Vector3(cx + 0.5, G + h - 1, zc + 0.5), 22.0, rm * 1.05, 1.0, b.ids(walls), 0.0, 3)
	# slits up the shaft, and the one lit window
	for i in R.i(2, 4):
		var y := G + 74 + i * 30
		if y < G + y_c - 16:
			var zf := zc + int(float(radius.call(y - G)))
			b.box(Vector3i(cx - 1, y, zf - 3), Vector3i(cx, y + 11, zf + 1), &"dark")
	var wy := G + y_c + 15
	var zw := zc + int(float(radius.call(y_c + 14)))
	for y in 25:
		for x in range(-9, 9):
			var o := b.arch_top(x + 0.5, 12, 22, "pointed")
			if o > 0 and y < o:
				b.air(Vector3i(cx + x, wy + y, zw - 2), Vector3i(cx + x, wy + y, zw + 1))
				V.fill_box(Vector3i(cx + x, wy + y, zw - 4), Vector3i(cx + x, wy + y, zw - 3), int((b.pal.groups[cold] as Array)[0 if y > 5 and y < 16 and absi(x) < 4 else 1]))
			elif y < b.arch_top(x + 0.5, 18, 26, "pointed"):
				b.box(Vector3i(cx + x, wy + y, zw - 1), Vector3i(cx + x, wy + y, zw + 1), trim)
	b.box(Vector3i(cx, wy, zw - 1), Vector3i(cx, wy + 20, zw - 1), trim)
	b.box(Vector3i(cx - 9, wy - 4, zw - 2), Vector3i(cx + 8, wy - 1, zw + 4), trim)
	b.anchors["cold"] = [Vector3(cx, wy + 10, zw + 2)]
	# the door: a pointed porch between two ribs
	var zd := zc + int(rf * 0.94)
	var dw := 2 * b.hw + 6
	var dh := b.arch_h(dw, b.wh + 10, "pointed")
	var out := dw / 2 + 7
	for x in range(cx - out, cx + out):
		var t := b.arch_top(x + 0.5 - cx, out * 2, dh + 16, "pointed")
		if t < 0:
			t = 0.0
		for y in range(-3, int(t)):
			for z in range(zd - 26, zd + 7):
				V.set_voxel(x, G + y, z, b.mason(walls, x if z > zd + 4 else z, y, z))
	b.arch_ring(cx, G, dw, dh, "pointed", zd + 6, zd + 9, trim, 5)
	for sd: int in [-1, 1]:
		var px := cx + sd * (out + 1)
		_tap(b, Vector3(px, G - 3, zd + 7), Vector3(px, G + dh - 8, zd + 5), 3.6, 2.8, trim)
		_tap(b, Vector3(px, G + dh - 8, zd + 5), Vector3(px + sd * 3, G + dh + 20, zd + 8), 2.8, 0.5, trim)
	_tap(b, Vector3(cx, G + dh + 4, zd + 6), Vector3(cx, G + dh + 32, zd + 9), 3.0, 0.5, trim)
	b.arch_cut(cx, G, dw, dh, "pointed", zd - 2, zd + 10)
	b.box(Vector3i(cx - out - 3, G - 1, zd - 4), Vector3i(cx + out + 2, G - 1, zd + 16), trim)
	var z_s := zd - 8
	b.air(Vector3i(cx - b.hw, G, z_s - 2), Vector3i(cx + b.hw - 1, G + b.wh - 1, zd + 10))
	var z_back := _down(b, z_s, 6, G, n, 20, trim, walls, b.Dz)
	b.keep_way(z_back)
	# tainted ground: shards round the foot, roots of the same stuff reaching out
	for i in 9:
		var a := TAU * i / 9.0 + R.f() * 0.5
		_creep(b, cx + cos(a) * (rf + 6.0), zc + sin(a) * (rf + 6.0), a, R.i(18, 36), 4.0, 1.0, taint, 0.3, G + 24)
	for i in R.i(12, 17):
		var a := TAU * R.f()
		var d := rf + R.i(6, 24)
		var x := cx + int(cos(a) * d)
		var z := zc + int(sin(a) * d)
		if x < 10 or z < 10 or x > b.W - 11 or z > b.Dz - 8 or b.in_keep(x, z, 6):
			continue
		_shard(b, Vector3(x, G - 3, z), Vector3(cos(a) * 0.35, 1.0, sin(a) * 0.35), R.i(9, 30), 2.0 + R.f() * 2.2, taint if i % 3 else trim, 0.6)
	for sd: int in [-1, 1]:
		_bent_tree(b, cx + sd * int(rf + 24), b.Dz - R.i(18, 34), 0.0 if sd > 0 else PI, R.i(38, 52), b.m("wood"), 0.35)
	b.path_strip(zd + 16)
	b.scatter(int(40 * b.s), 4, 4, b.W - 5, b.Dz - 5, G + 2)


## A ring of leaning dark stones on open ground, a low dais within it and a stained slab on that. The way runs past the
## slab and goes down behind it, between two uprights and under a lintel.
static func _altar_ring(b: SiteDungeonEntrance._B) -> void:
	var r := b.rr("w", [132, 150]) / 2
	var hs := b.rr("h", [54, 66])
	var n := b.desc / RISE
	var off := 28
	b.begin(2 * (r + off) + 34, b.desc + 8 + hs + 46, 2 * r + 104, b.desc + 8)
	b.slab()
	var V := b.vol
	var R := b.R
	var G := b.G
	var cx := b.cx
	var zc := b.Dz - 38 - r
	var side := 1 if R.chance(0.5) else -1              # the slab lies on this side of the way, the ring round the slab
	var ox := cx + side * off
	var stone := b.m("stone")
	var trim := b.m("trim")
	var stain := b.m("stain")
	# trodden, burnt ground within the ring and the dais of two steps
	var dr := r * 0.5
	var pid: Array = b.pal.groups[trim]
	for z in range(zc - r - 8, zc + r + 9):
		for x in range(ox - r - 8, ox + r + 9):
			if x < 0 or x >= b.W or z < 0 or z >= b.Dz:
				continue
			var d := Vector2(x + 0.5 - ox, z + 0.5 - zc).length()
			if d < dr + 7.0:
				var a := atan2(float(z - zc), float(x - ox))
				var hh := 8 if d < dr else 4
				var ring := int(d / 9.0)
				var seg := int((a + PI) * (ring * 2 + 2))
				var id := int(pid[int(b.h01(ring, seg, 3) * pid.size()) % pid.size()])
				if fmod(d, 9.0) < 1.0 or absf(fmod((a + PI) * (ring * 2 + 2), 1.0)) * d / (ring * 2 + 2) < 0.8:
					id = b.dark_id(trim)
				V.fill_column(x, z, G - 1, G + hh - 1, id)
				if d > dr + 5.0 - b.nz(x, z, 5.0, 3) * 5.0 * b.wear and d >= dr and b.h01(x / 5, z / 5, 2) < b.wear * 0.5:
					V.fill_column(x, z, G, G + hh - 1, 0)
			elif d < r + 6.0 * b.nz(x, z, 8.0, 2) - 3.0 and b.nz(x, z, 9.0, 5) > 0.36:
				V.set_voxel(x, G - 1, z, b.pal.ppick(b.m("ground2"), x, 0, z))
	# the way over the dais: up two steps, level, and down behind
	var z_f := zc + int(sqrt(maxf((dr + 7.0) * (dr + 7.0) - pow(off - b.hw, 2.0), 100.0)))
	for z in range(zc - int(dr) - 12, z_f + 14):
		var yy := 0
		if z <= z_f + 6 and z >= zc - int(dr * 0.4):
			yy = 4 if z > z_f - 2 else 8
		for x in range(cx - b.hw - 1, cx + b.hw + 1):
			b.air(Vector3i(x, G + yy, z), Vector3i(x, b.H - 1, z))
			if yy > 0:
				V.fill_column(x, z, G - 1, G + yy - 1, int(pid[int(b.h01(x / 8, z / 7, yy) * pid.size()) % pid.size()]))
				if z == z_f + 6 or z == z_f - 2:
					V.set_voxel(x, G + yy - 1, z, b.dark_id(trim))
	# the stair down, from the dais
	var z_s := zc - int(dr * 0.4)
	var z_m := z_s - 10                                 # the lintel's line
	var z_back := _down(b, z_s, 6, G + 8, n + 2, 20, trim, trim, z_s - 6 * (n + 2) + 7)
	b.keep_way(z_back)
	var roof_z := z_s - 6 * (n + 2) + 7
	# a kerb along the cut and a cover of slabs where it goes under
	for z in range(roof_z, z_s - 6):
		for x: int in range(cx - b.hw - 5, cx - b.hw) + range(cx + b.hw, cx + b.hw + 5):
			if V.get_column_top(x, z) < G + 4:
				V.fill_column(x, z, G - 1, G + 4 - int(b.h01(x / 6, z / 7) * 3.0), int(pid[int(b.h01(z / 7, x / 6) * pid.size()) % pid.size()]))
	for k in 3:
		var z := roof_z - 1 - k * 11
		b.box(Vector3i(cx - b.hw - 9 + k, G - 1, z - 9), Vector3i(cx + b.hw + 8 - k, G + 5 - k, z), stone)
	# the uprights and the lintel, one end of it slipped a little
	var up_y := G + b.wh + 10
	for sd: int in [-1, 1]:
		var x := cx + sd * (b.hw + 6)
		_monolith(b, Vector3(x, G - 6, z_m), Vector3(x + sd * 1.0, up_y + 1, z_m), 6.0, 5.0, stone)
	_monolith(b, Vector3(cx - b.hw - 15, up_y + 3, z_m), Vector3(cx + b.hw + 15, up_y + 5, z_m + 1), 6.5, 6.0, stone)
	for z in range(z_m - 9, z_m + 10):
		b.air(Vector3i(cx - b.hw, _fz(z, z_s, 6, G + 8, n + 2), z), Vector3i(cx + b.hw - 1, G + b.wh + 3, z))
	# the slab: a block on two stones, a groove round it, old stain run down its front
	var ax0 := ox - 7
	var ax1 := ox + 6
	var az0 := zc - 15
	var az1 := zc + 14
	var ay := G + 8
	for z: int in [az0 + 4, az1 - 8]:
		b.box(Vector3i(ax0 + 1, ay, z), Vector3i(ax1 - 1, ay + 10, z + 5), stone)
	b.box(Vector3i(ax0 + 3, ay, az0 + 6), Vector3i(ax1 - 3, ay + 10, az1 - 6), stone)
	b.box(Vector3i(ax0 - 1, ay + 11, az0 - 1), Vector3i(ax1 + 1, ay + 16, az1 + 1), b.m("slab"))
	for z in range(az0 + 1, az1):
		for x in range(ax0 + 1, ax1):
			var edge := mini(mini(x - ax0, ax1 - x), mini(z - az0, az1 - z))
			if edge == 1:
				V.set_voxel(x, ay + 16, z, 0)
				V.set_voxel(x, ay + 15, z, b.pal.pick(stain, x, 0, z))
			elif b.nz(x, z, 5.0, 6) > 0.4:
				V.set_voxel(x, ay + 16, z, b.pal.pick(stain, x, 1, z))
	for i in 5:                                          # runs down the slab and over the dais
		var x := ax0 + R.i(0, ax1 - ax0)
		for y in range(ay + 16 - R.i(3, 6), ay + 17):
			V.set_voxel(x, y, az1 + 1, b.pal.pick(stain, x, y, 0))
	for z in range(az1 + 2, zc + int(dr) + 7):
		for x in range(ox - 6, ox + 6):
			var t := V.get_column_top(x, z)
			if absi(x - ox + int(sin(z * 0.3) * 2.0)) < 3 - (z - az1) / 10 and t >= G:
				V.set_voxel(x, t, z, b.pal.pick(stain, x, 2, z))
	# tallow lights and small bones at its foot
	for i in 7:
		var x := ax0 - 1 + (i * 5) % 15
		var z := az1 + 2 + (i * 3) % 6
		if b.in_keep(x, z, 1):
			continue
		var y := V.get_column_top(x, z) + 1
		V.fill_column(x, z, y, y + 1 + i % 3, b.pal.pick(b.m("wax"), x, 0, z))
		V.set_voxel(x, y + 2 + i % 3, z, int((b.pal.groups[&"lamp"] as Array)[0]))
		if i < 3:
			b.anchors.torches.append(Vector3(x, y + 4, z))
	for sd: int in [-1, 1]:
		var x := ox + side * 14
		b.skull(x, V.get_column_top(x, zc + sd * 9) + 1, zc + sd * 9, 5)
	# the ring: every stone leans its own way, mostly inward; one has fallen
	var m := 10 + (1 if b.tier >= 4 else 0)
	var fallen := R.i(0, m - 1)
	var gap := 0.46 + R.f() * 0.12                       # the ring is open where one comes up, so that the slab shows
	for k in m:
		var a := PI * 0.5 + gap + (TAU - 2.0 * gap) * k / (m - 1.0) + (R.f() - 0.5) * 0.12
		var x := ox + cos(a) * r
		var z := zc + sin(a) * r
		if absf(x - cx) < b.hw + 15:
			x = cx + (b.hw + 15) * (1.0 if x >= cx else -1.0)         # they stand aside for the way
		if x < 10 or x > b.W - 10 or z < 9 or z > b.Dz - 9:
			continue
		var hh := hs * (0.72 + R.f() * 0.36) * (1.12 if sin(a) < -0.3 else (0.8 if sin(a) > 0.5 else 1.0))
		var inward := Vector3(ox - x, 0, zc - z).normalized()
		var tl := 0.14 + R.f() * 0.3
		var wide := 6.0 + R.f() * 2.6
		if k == fallen and not b.in_keep(int(x), int(z), 20):
			var side_v := Vector3(-inward.z, 0, inward.x)
			_monolith(b, Vector3(x, G + 2, z), Vector3(x, G + 5, z) + side_v * hh * 0.5, wide * 0.9, wide * 0.7, stone)
			continue
		var top := Vector3(x, G + hh, z) + inward * hh * tl + Vector3(R.i(-9, 9), 0, R.i(-5, 5))
		if absf(top.x - cx) < b.hw + 9:
			top.x = cx + (b.hw + 9) * (1.0 if x >= cx else -1.0)
		_monolith(b, Vector3(x, G - 7, z), top, wide, wide * 0.62, stone)
	b.air(Vector3i(cx - b.hw, G, zc + r - 20), Vector3i(cx + b.hw - 1, G + b.wh, b.Dz - 1))
	b.cover_tops(0, 0, b.W - 1, b.Dz - 1, b.m("cover"), 0.3, G + 20, (b.pal.groups[stain] as Array) + (b.pal.groups[b.m("wax")] as Array) + (b.pal.groups[&"bone"] as Array))
	b.path_strip(z_f + 7, b.m("ground2"))
	b.scatter(int(46 * b.s), 4, 4, b.W - 5, b.Dz - 5, G + 1)


## A standing stone: a slab with flat faces, broader than thick, its edges worn.
static func _monolith(b: SiteDungeonEntrance._B, a: Vector3, e: Vector3, ra: float, rb: float, g: StringName) -> void:
	var gi: Array = b.pal.groups[g]
	var d := (e - a)
	var ln := d.length()
	d /= ln
	var u := Vector3.UP.cross(d) if absf(d.y) < 0.8 else Vector3(1, 0, 0)
	u = (u - d * u.dot(d)).normalized()
	var v := d.cross(u)
	var turn := b.h01(int(a.x), int(a.z), 5) * 1.0 - 0.5 if absf(d.y) > 0.8 else 0.0
	var u2 := u * cos(turn) + v * sin(turn)
	v = d.cross(u2)
	u = u2
	var m := maxf(ra, rb) * 1.5 + 2.0
	var lo := Vector3i((a.min(e) - Vector3.ONE * m).floor()).clamp(Vector3i.ZERO, Vector3i(b.W - 1, b.H - 2, b.Dz - 1))
	var hi := Vector3i((a.max(e) + Vector3.ONE * m).ceil()).clamp(Vector3i.ZERO, Vector3i(b.W - 1, b.H - 2, b.Dz - 1))
	var slope := (b.h01(int(a.z), int(a.x), 6) - 0.5) * 0.9
	for y in range(lo.y, hi.y + 1):
		for z in range(lo.z, hi.z + 1):
			for x in range(lo.x, hi.x + 1):
				var p := Vector3(x + 0.5, y + 0.5, z + 0.5) - a
				var pu := p.dot(u)
				var t := (p.dot(d) + pu * slope) / ln
				if t < 0.0 or t > 1.0:
					continue
				var rad := lerpf(ra, rb, t * t) + (VoxelVolume.value_noise((x + z) / 6.0, y / 7.0, b.salt % 953) - 0.5) * 2.4
				var q := absf(pu)
				var w := absf(p.dot(v)) * 1.6
				if q > rad or w > rad or q + w > rad * 1.62:
					continue
				var s2 := VoxelVolume.value_noise((x - z) / 5.0 + y * 0.05, y / 9.0, b.salt % 947) * 0.8 + VoxelVolume.hash3(x, y, z) * 0.3
				b.vol.set_voxel(x, y, z, int(gi[mini(int(s2 * gi.size()), gi.size() - 1)]))


## Dead ground: a shallow bowl of cracked earth, trees bent away from it all round, and in the middle a heart of fused
## root and black stone standing on its own roots, a dim light in its cleft. The way goes down beneath it.
static func _blight(b: SiteDungeonEntrance._B) -> void:
	var r := b.rr("w", [184, 204]) / 2
	var hh := b.rr("h", [84, 100])
	var bowl := 12
	var n := (b.desc - bowl) / RISE
	b.begin(2 * r + 28, b.desc + 10 + hh + 24, 2 * r + 34, b.desc + 10)
	b.slab()
	var V := b.vol
	var R := b.R
	var G := b.G
	var cx := b.cx
	var zc := b.Dz / 2 - 6
	var earth := b.m("earth")
	var heart := b.m("heart")
	var glow := b.m("sick")
	var wood := b.m("wood")
	var eid: Array = b.pal.groups[earth]
	var gl: Array = b.pal.groups[glow]
	var dk := _dark(b)
	# the bowl: a cast-up rim, a floor of cracked plates that grow small toward the heart
	var z_lip := zc + int(r * 0.74)
	for z in b.Dz:
		for x in b.W:
			var d := Vector2(x + 0.5 - cx, z + 0.5 - zc).length() / r
			var dd := d + (b.nz(x, z, 18.0) - 0.5) * 0.16
			if dd > 1.0:
				continue
			var depth := bowl * clampf((0.82 - dd) * 3.2, 0.0, 1.0)
			var lift := 4.5 * maxf(0.0, 1.0 - absf(dd - 0.88) / 0.12) * (0.6 + 0.8 * b.nz(x, z, 10.0, 2))
			var top := G - int(depth) + int(lift)
			var near := absf(x + 0.5 - cx) - b.hw - 2.0 - 5.0 * b.nz(x, z, 7.0, 6)
			if near < 18.0 and z > zc:                   # eased to the way's own ledges, not cut
				top = roundi(lerpf(_fz(z, z_lip, 8, G, bowl / RISE), top, smoothstep(0.0, 18.0, near)))
			# plates
			var cs := 13.0 if dd > 0.55 else 9.0
			var qx := x / cs
			var qz := z / cs
			var d1 := 9.0
			var d2 := 9.0
			var own := 0.0
			for iz in range(-1, 2):
				for ix in range(-1, 2):
					var gx := floorf(qx) + ix
					var gz := floorf(qz) + iz
					var hx := VoxelVolume.hash3(int(gx), int(gz), b.salt)
					var px := gx + 0.15 + 0.7 * hx
					var pz := gz + 0.15 + 0.7 * VoxelVolume.hash3(int(gz), int(gx), b.salt + 9)
					var q := (px - qx) * (px - qx) + (pz - qz) * (pz - qz)
					if q < d1:
						d2 = d1
						d1 = q
						own = hx
					elif q < d2:
						d2 = q
			var crack := sqrt(d2) - sqrt(d1) < (0.13 if dd > 0.55 else 0.2) and dd < 0.93
			var id := int(eid[mini(int((own * 0.7 + b.h01(x, z) * 0.3) * eid.size()), eid.size() - 1)])
			V.fill_column(x, z, mini(top, G) - 4, G + 8, 0)
			V.fill_column(x, z, mini(top, G) - 4, top - 1, int(eid[1]))
			V.set_voxel(x, top - 1, z, id)
			if crack:
				var lit := dd < 0.46 and b.nz(x, z, 9.0, 4) > 0.42
				V.set_voxel(x, top - 1, z, int(gl[1 % gl.size()]) if lit and b.h01(x, z, 7) < 0.6 else dk)
				if absi(x - cx) > b.hw + 2 or z < zc:
					V.set_voxel(x, top - 1, z, 0)
					V.set_voxel(x, top - 2, z, int(gl[1 % gl.size()]) if lit else dk)
	# the stair under the heart
	var y0 := G - bowl
	var z_s := zc + 22
	var z_back := _down(b, z_s, 6, y0, n, 20, b.m("floor"), heart, z_s - 14)
	b.keep_way(z_back)
	# the heart: a swollen stump on roots that arch out all round it, and over it a crown of fused, twisted stems
	var span := b.hw + 13.0
	var top_y := y0 + b.wh
	var lean := (R.f() - 0.5) * 0.3
	var mc := Vector3(cx, top_y + 14, zc - 8)
	for sd: int in [-1, 1]:                              # what it stands on, close by the way
		b.blob(Vector3(cx + sd * (span + 11), y0 + b.wh * 0.36, zc - 12), Vector3(17, b.wh * 0.85, 31), heart, 0.35)
	b.blob(mc, Vector3(35, 21, 30), heart, 0.3)
	b.blob(Vector3(cx, y0 + 16, zc - 44), Vector3(42, 58, 24), heart, 0.3)       # its back, into which the stair goes
	for i in 19:
		var a := TAU * i / 19.0 + (R.f() - 0.5) * 0.2
		var d := Vector3(cos(a), 0, sin(a))
		var foot := Vector3(cx, y0 - 5, zc - 8) + d * R.i(58, 76)
		var knee := Vector3(cx, y0 + b.wh * (0.45 + R.f() * 0.35), zc - 8) + d * R.i(38, 48)
		if absf(knee.x - cx) < b.hw + 8 or absf(foot.x - cx) < b.hw + 8:
			continue
		var head := mc + d * 24 + Vector3.UP * 4
		var fat := 5.5 + R.f() * 3.0
		_tap(b, head, knee, fat + 2.5, fat, heart)
		_tap(b, knee, foot, fat, fat * 0.55, heart)
	var stems := 7
	for i in stems:                                      # the crown, tallest at the back, open to the front
		var a := PI * (-0.12 + 1.24 * i / (stems - 1.0)) + PI
		var d := Vector3(cos(a), 0, sin(a))
		var tall := (hh - b.wh + bowl) * (0.62 + 0.38 * sin(PI * i / (stems - 1.0)) - R.f() * 0.12)
		var last := mc + d * 17 + Vector3.UP * 4
		for q in 6:
			var t := (q + 1) / 6.0
			var tw := a + t * 1.1
			var p := mc + Vector3(cos(tw), 0, sin(tw)) * (17.0 + 7.0 * sin(PI * t) - 9.0 * t) + Vector3(lean * tall * t, 4 + tall * t, 0)
			_tap(b, last, p, lerpf(10.5, 1.5, t - 1.0 / 6.0), lerpf(10.5, 1.5, t), heart)
			last = p
	for sd: int in [-1, 1]:                              # lips round the cleft
		var last := mc + Vector3(sd * 6, -4, 27)
		for q in 5:
			var t := (q + 1) / 5.0
			var p := mc + Vector3(sd * (5.0 + 10.0 * sin(PI * t)) + lean * 40.0 * t, -4 + 46.0 * t, 27.0 - 18.0 * t)
			_tap(b, last, p, 5.5, 5.0, heart)
			last = p
	# the cleft, lit from within
	for y in range(top_y + 6, top_y + 52):
		var t := float(y - top_y - 6) / 46.0
		var wd := int(1.0 + 7.0 * sin(PI * clampf(t, 0.0, 1.0)) + b.nz(y, 3, 5.0, 3) * 2.0)
		var mx := cx + int(lean * 40.0 * t + 2.0 * sin(y * 0.19))
		for x in range(mx - wd, mx + wd + 1):
			var z := zc + 40
			while z > zc - 26 and V.get_voxel(x, y, z) == 0:
				z -= 1
			if z <= zc - 24:
				continue
			var deep := maxi(2, wd - absi(x - mx) + 2)
			for q in deep:
				if V.get_voxel(x, y, z - q - 1) != 0 and V.get_voxel(x, y, z - q - 2) != 0:
					V.fill_box(Vector3i(x, y, z - q), Vector3i(x, y, zc + 46), 0)
					V.set_voxel(x, y, z - q - 1, int(gl[0 if absi(x - mx) < wd - 2 and b.nz(x, y, 4.0, 4) > 0.42 else 1 % gl.size()]) if absi(x - mx) < wd else dk)
	_sweep(b, top_y, cx - 60, maxi(zc - 70, 0), cx + 60, zc + 50)
	b.anchors["cold"] = [Vector3(cx, top_y + 24, zc + 14)]
	# thick fused roots spilling out over the bowl
	for i in 16:
		var a := TAU * i / 16.0 + (R.f() - 0.5) * 0.25
		var st := Vector2(cx + cos(a) * (span + 10), zc - 8 + sin(a) * 34)
		if absf(st.x - cx) < b.hw + 11:
			continue
		_creep(b, st.x, st.y, a, R.i(34, 62), 5.4, 1.4, heart, 0.24)
	for z in range(z_back + 1, b.Dz):
		var y := _fz(z, z_s, 6, y0, n) if z <= z_s else _fz(z, z_lip, 8, G, bowl / RISE)
		b.air(Vector3i(cx - b.hw, y, z), Vector3i(cx + b.hw - 1, y + b.wh - 1, z))
	_vault(b, y0 - RISE * n, z_back, 16, b.hw + 4, b.wh + 3)
	# trees, all bent away
	for i in 11:
		var a := TAU * (i + 0.5) / 11.0 + (R.f() - 0.5) * 0.3
		var d := r * (0.78 + R.f() * 0.1)
		_bent_tree(b, cx + int(cos(a) * d), zc + int(sin(a) * d), a, R.i(36, 58) * (0.7 if sin(a) > 0.6 else 1.0), wood, 0.9)
	for i in 14:
		var a := TAU * R.f()
		var d := r * (0.45 + R.f() * 0.5)
		var x := cx + int(cos(a) * d)
		var z := zc + int(sin(a) * d)
		if not b.in_keep(x, z, 6):
			_shard(b, Vector3(x, V.get_column_top(x, z) - 2, z), Vector3(cos(a) * 0.5, 1.0, sin(a) * 0.5), R.i(6, 15), 1.6 + R.f() * 1.8, heart, 0.7)


## A basalt tube lying down a slope: a long low back of old lava, its roof fallen in at the near end, so that one looks
## from the rubble between its broken walls into a round black throat with fire in the cracks further in.
static func _lava_tube(b: SiteDungeonEntrance._B) -> void:
	var ri := b.rr("w", [66, 70]) / 2.0                 # the bore
	var ln := b.rr("d", [196, 220])
	var shell := float(b.rr("h", [13, 17]))
	var n := b.desc / RISE
	var ro := ri + shell
	b.begin(int(ro * 2) + 92, b.desc + 14 + int(ri * 1.8 + shell) + 40, ln + 46, b.desc + 14)
	b.slab()
	var V := b.vol
	var R := b.R
	var G := b.G
	var cx := b.cx
	var fl := G - b.desc
	var rock := b.m("rock")
	var rock2 := b.m("rock2")
	var glaze := b.m("glaze")
	var rope: Array = b.pal.groups[b.m("ropes")]
	var ember := b.m("glow")
	var em: Array = b.pal.groups[ember]
	var dk := _dark(b)
	var cy := float(fl) + sqrt(ri * ri - pow(b.hw + 0.5, 2.0)) * -1.0 + b.wh + 1.0
	cy = maxf(cy, fl + ri * 0.55)                       # so high that the clear way fits under the round
	var z_m := b.Dz - 30                                # the walls' broken ends
	var z_r := z_m - int(ln * 0.34)                     # where the roof still stands
	var z_back := z_r - 62
	var amp := R.i(9, 20) * (1.0 if R.chance(0.5) else -1.0)
	var mid := func(z: int) -> float:                   # straight along the way, winding behind it
		var t := maxf(float(z_back - 4 - z), 0.0)
		return cx + amp * sin(t * 0.032)
	# the tube's back: solid lava, rounded, spreading into skirts, lower toward the far end
	var bid: Array = b.pal.groups[rock]
	var bid2: Array = b.pal.groups[rock2]
	for z in range(4, z_m + 1):
		var c: float = mid.call(z)
		var end := clampf(z / 46.0, 0.0, 1.0)
		var far := sqrt(clampf(z / 34.0, 0.0, 1.0)) * (0.8 + 0.2 * end)
		var skirt := ro + 24.0
		for x in range(maxi(int(c - skirt) - 2, 0), mini(int(c + skirt) + 2, b.W - 1) + 1):
			var u := absf(x + 0.5 - c)
			var top := 0.0
			if u < ro:
				top = (cy + sqrt(ro * ro - u * u) - G) * far
			top = maxf(top, 13.0 * far * (1.0 - smoothstep(ro - 10.0, skirt, u)))
			top += (b.nz(x, z, 11.0) - 0.5) * 7.0 * minf(top / 8.0, 1.0)
			if z > z_m - 16:
				top *= clampf((z_m + 2 - z + b.nz(x, 0, 6.0, 3) * 14.0) / 16.0, 0.0, 1.0)
			if top < 1.0:
				continue
			var ht := int(top)
			# ropes of cooled lava hang over the back in festoons
			var fest := sin((z + u * u * 0.012 + b.nz(x, z, 16.0, 4) * 14.0) * 0.8)
			if fest > 0.5 and ht > 2:
				ht += 1
			V.fill_column(x, z, G - 2, G + ht - 1, int(bid[int(b.nz(x, z, 9.0, 1) * 6.0) % bid.size()]))
			V.set_voxel(x, G + ht - 1, z, int(rope[(x + z) % rope.size()]) if fest > 0.5 else b.pal.ppick(rock, x, ht, z))
	# the bore, glazed in rings; forward of z_r the roof is gone and the walls are broken
	for z in range(z_back + 1, z_m + 1):
		var open := z > z_r
		var fy := _fz(z, z_m - 6, 14, G, n)
		for x in range(int(cx - ri) - 3, int(cx + ri) + 4):
			var u := absf(x + 0.5 - cx)
			if u < ri:
				var arc := sqrt(ri * ri - u * u)
				var lo := maxi(int(cy - arc), fl if z < z_m - 40 else fy)
				var hi := int(cy + arc)
				# the skin of the bore
				var ringy := int(b.pal.groups[glaze][(z / 5 + int(b.h01(z / 5, 3) * 2.0)) % (b.pal.groups[glaze] as Array).size()])
				if not open:
					V.fill_column(x, z, lo - 2, hi + 2, ringy)
				V.fill_column(x, z, lo - 3, lo - 1, ringy)
				V.fill_column(x, z, lo, b.H - 1 if open else hi, 0)
	# the broken walls: curved in at the top, ragged, thinner toward the way's mouth
	for z in range(z_r + 1, z_m + 2):
		var t := float(z - z_r) / (z_m - z_r)
		for sd: int in [-1, 1]:
			var rise := (cy + ri * (0.88 - t * 1.5) - G + (b.nz(z, sd * 30, 17.0, 6) - 0.5) * 30.0 * (1.0 - 0.6 * t))
			for y in range(fl - 2, int(cy + ri)):
				var dy := y + 0.5 - cy
				if absf(dy) >= ri:
					continue
				var x_in := sqrt(ri * ri - dy * dy)
				var above := y - G > rise
				for q in range(0, int(shell) + 6):
					var x := int(floor(cx + sd * (x_in + q)))
					if x < 0 or x >= b.W:
						continue
					if above:
						V.set_voxel(x, y, z, 0)
					elif q < 2:
						V.set_voxel(x, y, z, int(b.pal.groups[glaze][(z / 5) % (b.pal.groups[glaze] as Array).size()]))
			for y in range(int(G + rise) + 1, b.H):
				if y < G:
					continue
				for q in range(int(ri) - 26, int(ro) + 4):
					var x := cx + sd * q
					if x >= 0 and x < b.W and y - G > rise + maxf(q - ri, 0.0) * 0.3:
						V.set_voxel(x, y, z, 0)
	# the broken edge of the standing roof: a lip of blocks, cooled drips under it
	for k in 26:
		var a := PI * (0.02 + 0.96 * k / 25.0)
		var p := Vector3(cx + cos(a) * (ri + shell * 0.5), cy + sin(a) * (ri + shell * 0.5), z_r + 1 + R.i(-2, 4))
		b.blob(p, Vector3(R.i(5, 8), R.i(4, 7), R.i(4, 7)), rock if k % 3 else rock2, 0.4)
	for z in range(z_r - 8, z_r + 9):                    # keep it round after the blocks
		for x in range(int(cx - ri), int(cx + ri) + 1):
			var u := absf(x + 0.5 - cx)
			if u < ri:
				var arc := sqrt(ri * ri - u * u)
				V.fill_column(x, z, maxi(int(cy - arc), fl), int(cy + arc), 0)
	for k in R.i(7, 11):
		var a := PI * (0.14 + 0.72 * R.f())
		var x := cx + cos(a) * ri
		var top := cy + sin(a) * ri
		if absf(x - cx) > b.hw + 2 or top - fl > b.wh + 5:
			var dl := minf(R.i(3, 9), top - fl - b.wh - 1.0) if absf(x - cx) <= b.hw + 2 else float(R.i(4, 10))
			_tap(b, Vector3(x, top + 2, z_r - R.i(0, 16)), Vector3(x, top - dl, z_r - R.i(0, 1) - 8), 1.8, 0.5, glaze)
	# the floor: ropy lava, arcs bowed the way it ran; cracks alight deeper in
	for z in range(z_back + 1, b.Dz - 6):
		var fy := _fz(z, z_m - 6, 14, G, n)
		var wide := int(ri) if z <= z_m else int(ri + 6 - (z - z_m))
		for x in range(cx - wide, cx + wide + 1):
			var t := V.get_column_top(x, z) if z > z_r else -1
			var u := absf(x + 0.5 - cx)
			if z <= z_r:
				t = fy - 1
				if V.get_voxel(x, fy, z) != 0 or u >= ri:
					continue
				V.fill_column(x, z, maxi(int(cy - sqrt(ri * ri - u * u)), 0), t, int(bid[0]))
			elif t > G + 3 or t < 0:
				continue
			var bow := sin((z - u * u * 0.035 + b.nz(x, z, 13.0, 5) * 9.0) * 0.95)
			var id := int(rope[0]) if bow > 0.35 else (dk if bow < -0.8 else int(bid[(x / 3 + z / 4) % bid.size()]))
			if z > z_m and b.nz(x, z, 7.0, 8) < 0.35 + (z - z_m) * 0.02:
				continue
			V.set_voxel(x, t, z, id)
			if bow > 0.35 and u > b.hw + 2 and z > z_back + 4:
				V.set_voxel(x, t + 1, z, int(rope[1 % rope.size()]))
	for k in 7:                                          # fissures: along the floor's edge and up the walls
		var sd := 1 if k % 2 == 0 else -1
		var x := float(cx + sd * (R.i(2, int(ri) - 6)))
		var z := z_back + 5
		var to := z_back + 5 + R.i(26, 60)
		while z < to:
			x += (R.f() - 0.5) * 2.4
			var xi := int(x)
			var y := fl - 1
			if absf(x - cx) < ri - 3 and V.get_voxel(xi, y, z) != 0:
				V.set_voxel(xi, y, z, int(em[0 if b.h01(z, k) < 0.4 else 1 % em.size()]))
				if z < z_back + 24:
					V.set_voxel(xi + 1, y, z, int(em[mini(2, em.size() - 1)]))
			z += 1
	for k in 6:
		var z := z_back + 5 + k * 6 + R.i(0, 3)
		var a := (0.1 + 0.8 * R.f()) * PI
		for q in R.i(12, 26):
			a += 0.035
			z += 1 if R.chance(0.3) else 0
			var p := Vector3i(int(cx + cos(a) * (ri + 0.8)), int(cy + sin(a) * (ri + 0.8)), z)
			if V.get_voxel(p.x, p.y, p.z) != 0:
				V.set_voxel(p.x, p.y, p.z, int(em[0 if q % 3 else 1 % em.size()]))
	b.anchors.glow.append(Vector3(cx, fl + 6, z_back + 20))
	b.anchors.smoke.append(Vector3(cx, cy + ri, z_r + 4))
	# the dark, as round as the bore
	for z in range(z_back - 3, z_back + 1):
		V.fill_box(Vector3i(int(cx - ri) - 1, maxi(int(cy - ri), 0), z), Vector3i(int(cx + ri) + 1, int(cy + ri) + 1, z), dk)
	b.way_end(fl, z_back)
	for z in range(z_back + 1, b.Dz):
		var fy := _fz(z, z_m - 6, 14, G, n)
		b.air(Vector3i(cx - b.hw, fy, z), Vector3i(cx + b.hw - 1, fy + b.wh - 1, z))
		for x in range(cx - b.hw, cx + b.hw):
			if V.get_voxel(x, fy - 1, z) == 0:
				V.set_voxel(x, fy - 1, z, b.pal.ppick(rock, x, fy, z))
	b.keep_way(z_back)
	# the fallen roof: curved blocks along the walls and out on the slope
	for k in R.i(15, 21):
		var sd := 1 if k % 2 == 0 else -1
		var x := cx + sd * R.i(b.hw + 6, int(ri) + (2 if k % 3 else 26))
		var z := R.i(z_r + 6, b.Dz - 14)
		if b.in_keep(x, z, 3):
			continue
		var y := V.get_column_top(x, z)
		if y < 0 or y > G + 14:
			continue
		var sz := Vector3(R.i(5, 11), R.i(3, 7), R.i(5, 10))
		sz.x = minf(sz.x, absf(x - cx) - b.hw - 1.0)
		if sz.x > 2.0:
			b.blob(Vector3(x, y + 1, z), sz, rock if k % 4 else rock2, 0.4)
	# a window in the roof further up, and hairline fires on the back
	var wz := z_back - R.i(14, 24)
	if wz > 24:
		b.blob_air(Vector3(mid.call(wz), cy + ro, wz), Vector3(11, 13, 13), 0.4)
		V.fill_blob(Vector3(mid.call(wz), cy + ro - 13, wz), Vector3(9, 3, 10), b.ids(ember), 0.3, 7)
	for k in R.i(4, 6):
		var x := float(cx + R.i(-int(ro) + 6, int(ro) - 6))
		var z := R.i(24, z_r - 10)
		for q in R.i(14, 34):
			var y := V.get_column_top(int(x), z)
			if y > G + 2 and z < z_r - 2:
				V.set_voxel(int(x), y, z, int(em[0 if q % 4 else 1 % em.size()]))
			x += (R.f() - 0.5) * 2.6
			z += 1
	for k in R.i(8, 12):
		var x := R.i(8, b.W - 9)
		var z := R.i(8, b.Dz - 9)
		if absi(x - cx) > ro + 18 and not b.in_keep(x, z, 8):
			b.blob(Vector3(x, G, z), Vector3(R.i(4, 8), R.i(3, 6), R.i(4, 8)), rock, 0.45)
	b.scatter(int(26 * b.s), 4, 4, b.W - 5, b.Dz - 5, G + 3)
	b.trees(8, b.Dz - 40, 24, b.Dz - 10)
