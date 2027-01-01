extends RefCounted
## The frozen ship: a longship the ice took a hundred years ago and has been lifting ever since. She stands heeled among
## tilted slabs, stem and stern reared higher than a house; snow has drifted up to her rail on the landward side (+Z), and
## that is the way aboard. The crew sit at their oars, every oar still out, and the steersman holds the tiller over the
## master's chest. Before her one slab stands on end with a stair of hacked steps: from its head one sees the ice.
## Length, heel, how many row, which way she looks, what of mast and sail is left: by the seed.
## Searched: the chest open, a hole hacked beside it; read: the runes on the mast cleared of rime; view: a cloth on the
## slab; tended: a light before the mast and their faces covered; burnt by its cause: somebody gave them their pyre. The
## measure of blood: off, cloaks and helms; low, rimed men; full, their faces. A blue light stands in the ice under her
## keel. Hook `dig`: the shaft somebody sank beside her and left.

const D := preload("res://world/pois/bodies/dg/dg_draw_b.gd")
const ICE_OF := "glacier"       # the land whose ice it is: it is as blue wherever she lies
const ICE := 0.95            # the ice inside her stands so high over the keel: what one walks on
const ABOARD := -0.48        # where along her the drift reaches the rail (-1 stern .. 1 bow): it is laid at x = 0
const WAIST := -0.055        # ... of the great ship: before her mast, so that he goes aft between the rowers to the chest
const AFT := 6               # her benches a side, behind the waist and before it: fifteen, thirty in all
const FORE := 9


## The ship of a journey begun before the places had ground of their own is the small one, bolt for bolt.
static func great(spec: Dictionary) -> bool:
	return int(spec.get("rev", RegionSwitch.GROUNDED)) >= RegionSwitch.GROUNDED


static func aboard(spec: Dictionary) -> float:
	return WAIST if great(spec) else ABOARD


## Where her benches stand, metres before her middle (- aft): the same on both sides.
static func benches() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for q in AFT:
		out.append(-2.35 - 0.86 * float(q))
	for q in FORE:
		out.append(1.75 + 0.86 * float(q))
	return out


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	D.stir(c, spec)
	var gone := D.wear(c, spec)
	var e := D.dress(c, spec)
	D.role(c, "ice", ["glacierice"], false, ICE_OF)
	D.role(c, "deep", ["deepice"], false, ICE_OF)
	D.role(c, "shield", ["paint", "madder"])
	D.role(c, "cold", ["bluecrystal", "arcane"], true)
	var way := 1.0 if c.r01() < 0.5 else -1.0
	var l := D.Lines.new()
	l.ln = c.rrange(15.4, 17.2)
	l.beam = c.rrange(4.1, 4.7)
	l.depth = c.rrange(1.65, 1.85)
	l.sheer = c.rrange(1.5, 2.1)
	l.full = 2.6
	l.rake = 1.4
	l.flat = 0.5
	if great(spec):
		l.ln = c.rrange(22.6, 23.4)
		l.beam = c.rrange(5.0, 5.4)
		l.depth += 0.2
		l.full = 3.0
		l.sheer = c.rrange(1.5, 2.9)
	var heel := deg_to_rad(c.rrange(3.0, 7.0)) * (1.0 if c.r01() < 0.5 else -1.0)
	var f := D.Frame.new(c, Vector3(-way * aboard(spec) * l.ln * 0.5 - way * 0.1, -0.25, -1.6), Basis(Vector3.UP, way * PI * 0.5) * Basis(Vector3.BACK, heel))
	if great(spec):                                              # the ice has turned her a little, and lifted her or not
		f = D.Frame.new(c, f.at + Vector3(0.0, c.rrange(-0.35, 0.2), c.rrange(-0.7, 0.5)), Basis(Vector3.UP, c.rrange(-0.13, 0.13)) * f.b)
	var o := D.Frame.new(e, f.at, f.b)
	c.take(0.0, 5.0, 2.4, 6.0)
	_floe(c, e, spec, f.at.x, way, gone)
	if D.used(spec, "mo_up") or D.used(spec, "mo_went"):
		_bed(c, f, l, great(spec))
		D.settle(c, e, gone)
		return
	var salt := c.seed_v
	var holes := func(u: float, h: float, side: float) -> bool:
		return h > 0.45 and VoxelVolume.value_noise(floorf(u * 14.0), float(int(h * 5.0)) * 1.9 + side * 30.0, salt) < (gone - 0.45) * 0.9
	D.skin(f, l, "plank", -0.985, 0.985, holes, 1.6, "", 0.0, 1.0, e)
	# The ice she carries, a floor from stem to stern.
	var none := func(_u: float, _x: float) -> bool: return false
	D.deck(f, l, "ice", ICE, -0.93, 0.93, none)
	for side: float in [-1.0, 1.0]:
		var prev := l.at(-0.97, 1.0, side)
		for q in range(1, 17):
			var u := lerpf(-0.97, 0.97, float(q) / 16.0)
			var p := l.at(u, 1.0, side)
			if not bool(holes.call(u, 0.99, side)):
				o.bar("timber", prev, p, 0.2)
			prev = p
	_ends(o, l, gone)
	_crew(c, e, spec, f, l, gone)
	_mast(c, e, spec, f, l, way, gone)
	_stern(c, e, spec, f, l)
	_boarding(c, e, spec, f, l)
	if D.used(spec, "burnt"):
		D.scorch(c, 0.5)
		D.scorch(e, 0.55)
	D.settle(c, e, gone)


## Where she lay, when she has gone (world/wild/moments/kinds/frozen_ship.gd): the shape of a hull in the ice, dark, and nothing in it. What was
## done aboard her has its place there, on the ground.
static func _bed(c: PoiCanvas, f: D.Frame, l: D.Lines, big := false) -> void:
	for q in 61:
		var u := lerpf(-0.97, 0.97, float(q) / 60.0)
		var a := f.w(l.at(u, 0.7, 1.0))
		var b := f.w(l.at(u, 0.7, -1.0))
		D.box(c, "dark", a.x - 0.2, 0.0, minf(a.z, b.z) + 0.2, a.x + 0.2, 0.06, maxf(a.z, b.z) - 0.2)
		for p: Vector3 in [a, b]:
			D.box(c, "ice" if q % 3 != 0 else "deep", p.x - 0.2, 0.0, p.z - 0.15, p.x + 0.2, 0.12, p.z + 0.15)
	var aft := ABOARD * l.ln * 0.5
	var told: Array = [["way", aft + 0.1, 0.0], ["inside", -0.6, 0.0], ["act:search", aft - 0.35, 0.0]]
	if big:
		told = [["way", WAIST * l.ln * 0.5 + 0.1, 0.0], ["inside", 5.0, 0.0], ["act:search", l.at(-0.74, 0.9, 1.0).z + 1.25, 0.0], ["stern", -l.ln * 0.5, 0.0], ["bow", l.ln * 0.5, 0.0]]
	for h: Array in told:
		var p2 := f.w(Vector3(0.0, 0.0, float(h[1])))
		c.hook(String(h[0]), Vector3(p2.x, 0.0, p2.z), float(h[2]))
	c.hook("act:read", Vector3(1.7 if f.at.x > 0.0 else -1.7, 0.0, 7.4), PI)


## The ice about her: slabs thrown up on edge along both sides, plates lying flat, the look-out slab, a cold light.
static func _floe(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, mid: float, way: float, gone: float) -> void:
	var high := 1.0 + gone * 0.5
	c.take(way * 5.0, 5.9, 1.6, 2.3)
	var big := great(spec)
	for q in 18 if big else 13:
		var s := -1.0 if q % 3 != 0 else 1.0
		var x := clampf(mid + c.rrange(-9.6, 9.6) * (1.25 if big else 1.0), -c.half.x + 2.2, c.half.x - 2.2)
		var z := -1.6 + s * (c.rrange(3.0, 4.6) - absf(x - mid) * 0.07)
		if big:                                                    # beside her, never before her bow: that way she would go
			z = -1.6 + s * c.rrange(3.7, 5.0)
		var w := c.rrange(0.9, 1.9)
		var hv := c.rrange(0.9, 2.3) * high
		if not c.is_free(x, z, w, 0.4):
			continue
		c.take(x, z, w * 0.7, 0.3)
		var t := c.rrange(0.16, 0.28)
		var lean := c.rrange(0.25, 0.7) * s
		var f := D.Frame.new(c, Vector3(x, -0.4, z), Basis(Vector3.RIGHT, lean) if q % 4 != 1 else Basis(Vector3.BACK, c.rrange(-0.6, 0.6)))
		f.box("ice" if q % 2 == 0 else "deep", Vector3(-w, 0.0, -t), Vector3(w, hv, t))
		if q % 2 == 0:
			f.box("deep", Vector3(-w * 0.7, 0.0, t), Vector3(w * 0.2, hv * 0.55, t + 0.35))
	for _q2 in 8:
		var px := c.rrange(-c.half.x + 2.2, c.half.x - 2.2)
		var pz := c.rrange(-c.half.y + 1.8, 8.6)
		var r := Vector2(c.rrange(0.8, 2.0), c.rrange(0.6, 1.4))
		if c.is_free(px, pz, r.x, r.y):
			D.box(e, "ice", px - r.x, 0.0, pz - r.y, px + r.x, 0.125, pz + r.y)
	# It has a light of its own, and nobody has said what it is.
	for q3 in 5:
		var gx := mid + c.rrange(-5.0, 5.0)
		D.box(e, "cold", gx - 0.3, 0.0, 0.95, gx + 0.35, 0.3, 1.3)
	D.glow(c, "cold", Vector3(mid, 0.5, 1.7), 0.9, 7.0)
	# The slab on end, and the steps in its back.
	var sx := -way * c.rrange(4.2, 6.6)
	var sz := 3.4
	var up := 1.5 + 0.25 * float(c.rint(0, 6))
	var sl := D.Frame.new(c, Vector3(sx, 0.0, sz - 0.6), Basis(Vector3.RIGHT, -0.16))
	sl.box("deep", Vector3(-1.5, -0.4, -0.5), Vector3(1.5, up + 0.9, -0.15))
	D.box(c, "ice", sx - 0.75, 0.0, sz - 0.8, sx + 0.75, up, sz + 0.5)
	for q4 in 4:
		# Shards about it, so that it is a thing the ice did.
		var hs := 1.0 if q4 % 2 == 0 else -1.0
		var sh := D.Frame.new(c, Vector3(sx + hs * (1.1 + 0.35 * float(q4 / 2)), -0.3, sz + 0.2 + 0.9 * float(q4 / 2)), Basis(Vector3.BACK, -hs * (0.22 + 0.12 * float(q4 / 2))))
		sh.box("deep" if q4 % 3 == 0 else "ice", Vector3(-0.22, 0.0, -0.7), Vector3(0.22, up * (1.15 - 0.4 * float(q4 / 2)) + 0.3 * c.r01(), 0.5))
	D.ramp(c, "ice", Vector3(sx, 0.0, sz + 0.5 + up * 1.6), Vector3(sx, up, sz + 0.4), 1.25, 2, true)
	c.hook("act:view", Vector3(sx, 0.0, sz + 0.9 + up * 1.6), PI)
	c.take(sx, sz + 1.6, 1.8, 3.4)
	if D.used(spec, "view"):
		D.pennant(e, sl.w(Vector3(-0.6, up + 1.3, -0.3)))
		sl.bar("timber", Vector3(-0.6, up + 0.8, -0.3), Vector3(-0.6, up + 1.5, -0.3), 0.12)
	# The shaft beside her: somebody dug, and gave up.
	var dx := way * 5.0
	D.box(c, "deep", dx - 0.9, 0.0, 4.0, dx + 0.9, 0.375, 5.8)
	D.cut(c, dx - 0.5, 0.0, 4.4, dx + 0.5, 0.6, 5.4)
	D.box(c, "dark", dx - 0.5, 0.0, 4.4, dx + 0.5, 0.125, 5.4)
	var t2 := D.Frame.new(e, Vector3(dx + way * 1.2, 0.0, 4.8))
	t2.bar("timber", Vector3.ZERO, Vector3(0.35, 1.3, 0.0), 0.12)
	t2.bar(D.METAL, Vector3(0.05, 1.3, 0.0), Vector3(0.65, 1.15, 0.0), 0.13)
	c.hook("dig", Vector3(dx, 0.0, 7.0), PI)


## Stem and stern posts sweeping up; a beast's head where their people carve them, a curl where they do not.
static func _ends(o: D.Frame, l: D.Lines, gone: float) -> void:
	var beast := String((o.c.style.get("motif", {}) as Dictionary).get("finial", "")) in ["beast_head", "horns"] or o.c.h(3, 8) < 0.6
	for e: float in [1.0, -1.0]:
		var prev := l.at(e * 0.97, 0.2, 1.0)
		prev.x = 0.0
		var foot := l.at(e, 1.0, 1.0)
		foot.x = 0.0
		var tall := 2.7 if e > 0.0 else 2.1
		if gone > 0.75 and e < 0.0:
			tall = 0.7
		o.bar("timber", prev, foot, 0.34)
		prev = foot
		for q in range(1, 6):
			var t := float(q) / 5.0
			var p := foot + Vector3(0.0, tall * t, e * (0.95 * sin(t * 2.2)))
			o.bar("timber", prev, p, 0.36 - 0.08 * t)
			prev = p
		if e > 0.0 and beast:
			var h := o.sub(prev, Basis(Vector3.RIGHT, 0.25))
			h.box("timber", Vector3(-0.2, -0.15, -0.25), Vector3(0.2, 0.35, 0.45))
			h.box("timber", Vector3(-0.14, 0.12, 0.4), Vector3(0.14, 0.32, 1.0))
			h.box("timber", Vector3(-0.12, -0.18, 0.35), Vector3(0.12, -0.04, 0.85))
			h.box("bone", Vector3(-0.12, 0.0, 0.8), Vector3(0.12, 0.12, 0.92))
			for s: float in [-1.0, 1.0]:
				h.bar("timber", Vector3(s * 0.15, 0.3, -0.1), Vector3(s * 0.28, 0.75, -0.55), 0.12)
				h.box("cold", Vector3(s * 0.2 - 0.05, 0.15, 0.2), Vector3(s * 0.2 + 0.05, 0.27, 0.34))
		else:
			o.bar("timber", prev, prev + Vector3(0.0, -0.05, -e * 0.55), 0.24)
			o.bar("timber", prev + Vector3(0.0, -0.05, -e * 0.55), prev + Vector3(0.0, -0.45, -e * 0.45), 0.2)
		for q2 in 4:
			var at := foot + Vector3(0.0, tall * (0.35 + 0.17 * float(q2)), e * 0.7)
			o.bar("ice", at, at - Vector3(0.0, 0.35 + 0.12 * float(q2 % 2), 0.0), 0.1)


## Benches, the men on them, their oars out over the ice, their shields along the rail.
static func _crew(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, f: D.Frame, l: D.Lines, gone: float) -> void:
	var o := D.Frame.new(e, f.at, f.b)
	var n := c.rint(5, 6)
	var at := benches() if great(spec) else PackedFloat32Array()
	for q in n if at.is_empty() else at.size():
		var u := lerpf(-0.18, 0.66, float(q) / float(n - 1))
		var z := u * l.ln * 0.5
		if absf(z - 1.0) < 0.6:
			z += 0.9
		if not at.is_empty():
			z = at[q]
			u = z / (l.ln * 0.5)
		var hw := l.half_at(u, ICE + 0.35) - 0.1
		for side: float in [-1.0, 1.0]:
			# A bench from each side; the way down the middle stays open.
			o.box("timber", Vector3(minf(side * hw, side * 0.6), ICE + 0.28, z - 0.16), Vector3(maxf(side * hw, side * 0.6), ICE + 0.42, z + 0.16))
			var x := side * (hw - 0.42)
			if D.used(spec, "tended"):
				# A light for each of them.
				o.box("lamp", Vector3(side * 0.7 - 0.07, ICE + 0.42, z - 0.07), Vector3(side * 0.7 + 0.07, ICE + 0.7, z + 0.07))
			if c.r01() > 0.12 + gone * 0.2:
				if D.used(spec, "mo_home"):                       # they were brought to land, each has his cairn
					o.c.r01()                                    # (as many draws as for a man, from the same canvas: the rest of her stays as it was)
				else:
					_rower(o, spec, Vector3(x, ICE + 0.42, z), side, q)
			if c.r01() > 0.1 + gone * 0.35:
				var hand := Vector3(x, ICE + 1.02, z - 0.5)
				var out := Vector3(side * (l.half(u, 1.0) + 2.6), l.rail(u) - 1.15, z - 1.2)
				if absf(f.w(out).x) < 2.4 and f.w(out).z > 0.0:
					out = out.lerp(hand, 0.5)                    # by the drift they stand short in the snow
				if D.used(spec, "mo_sit"):                       # shipped: they lie inboard, along her side
					hand = Vector3(side * (hw - 0.05), ICE + 1.0, z + 0.9)
					out = Vector3(side * (hw - 0.1), ICE + 0.95, z - 1.0)
				o.bar("timber", hand, out, 0.11)
				o.box("plank", out - Vector3(0.12, 0.16, 0.2), out + Vector3(0.12, 0.16, 0.2))
			var sh := l.at(u, 1.0, side) + Vector3(side * 0.12, -0.02, 0.45)
			if c.r01() > 0.15 + gone * 0.3 and not D.used(spec, "robbed"):
				if great(spec) and PoiFine.on(c):
					PoiFine.put(c, "round_shield", f.w(sh + Vector3(side * 0.02, 0.0, 0.0)), f.b * Basis(Vector3.BACK, -side * PI * 0.5), {"metal": D.METAL, "solid": false})
					continue
				var r := "shield" if q % 2 == 0 else "cloth"
				o.box(r, sh + Vector3(-0.06, -0.36, -0.2), sh + Vector3(0.06, 0.36, 0.2))
				o.box(r, sh + Vector3(-0.06, -0.22, -0.36), sh + Vector3(0.06, 0.22, 0.36))
				o.box(D.METAL, sh + Vector3(-0.1, -0.08, -0.08), sh + Vector3(0.1, 0.08, 0.08))


## One man as the cold left him, bent over his oar; `p` the bench under him.
static func _rower(o: D.Frame, spec: Dictionary, p: Vector3, side: float, q: int) -> void:
	var c := o.c
	var cloak := "hide" if q % 2 == 0 else "cloth"
	if PoiFine.on(c):
		PoiFine.put(c, "rower", o.w(p), o.b * Basis(Vector3.UP, PI), {"cloak": cloak, "bent": 0.22 + 0.3 * c.r01(), "face": 0 if c.gore == "off" else (2 if c.gore == "full" else 1),
			"covered": D.used(spec, "tended") and c.gore != "off", "metal": D.METAL})
		return
	var b := o.sub(p, Basis(Vector3.RIGHT, -0.18 - 0.3 * c.r01()))
	b.box(cloak, Vector3(-0.24, 0.0, -0.16), Vector3(0.24, 0.62, 0.18))
	b.box("ice", Vector3(-0.27, 0.56, -0.2), Vector3(0.27, 0.68, 0.2))
	b.box(D.METAL, Vector3(-0.15, 0.92, -0.17), Vector3(0.15, 1.05, 0.15))
	if c.gore == "off":
		b.box(cloak, Vector3(-0.15, 0.66, -0.15), Vector3(0.15, 0.92, 0.13))
		return
	b.box("flesh" if c.gore == "full" else "ice", Vector3(-0.12, 0.68, -0.14), Vector3(0.12, 0.93, 0.12))
	b.box("ice", Vector3(-0.12, 0.62, -0.2), Vector3(0.12, 0.76, -0.1))
	if D.used(spec, "tended") or D.used(spec, "mo_sit"):
		b.box("canvas", Vector3(-0.17, 0.62, -0.22), Vector3(0.17, 1.1, -0.1))
	for s: float in [-1.0, 1.0]:
		o.bar(cloak, p + Vector3(s * 0.22, 0.5, -0.1), p + Vector3(s * 0.1 + side * 0.05, 0.6, -0.52), 0.14)


## The mast with its yard and what hangs of the sail, stiff as a board; the runes are cut in its foot.
static func _mast(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, f: D.Frame, l: D.Lines, _way: float, gone: float) -> void:
	var o := D.Frame.new(e, f.at, f.b)
	var foot := Vector3(0.0, 0.2, 1.0)
	var stands := c.r01() < (0.72 if gone < 0.7 else 0.3)
	var hv := c.rrange(6.4, 7.8) if stands else c.rrange(2.6, 3.4)
	var yard := 2.8
	if great(spec):
		hv = c.rrange(6.2, 9.7) if stands else hv
		yard = 3.5
	f.bar("timber", foot, foot + Vector3(0.0, hv if great(spec) else 2.8, 0.0), 0.34)      # the great ship's mast is one tree, solid to its top
	o.bar("timber", foot, foot + Vector3(0.0, hv, 0.0), 0.3)
	var y := foot.y + hv * 0.86
	if stands:
		var tilt := c.rrange(-0.35, 0.35)
		var a := Vector3(-yard, y - tilt, 1.22)
		var b := Vector3(yard, y + tilt, 1.22)
		o.bar("timber", a, b, 0.2)
		D.rag(e, "canvas", o.w(a + Vector3(0.15, 0.0, 0.0)), o.w(b - Vector3(0.15, 0.0, 0.0)), 2.6, 0.45 + gone * 0.35, o.b * Vector3(0.0, 0.0, 0.22))
		for q in 9:
			var p := a.lerp(b, (float(q) + 0.5) / 9.0)
			o.bar("ice", p, p - Vector3(0.0, 0.3 + 0.4 * c.r01(), 0.0), 0.1)
		for s: float in [-0.93, 0.93]:
			D.rope(e, o.w(foot + Vector3(0.0, hv - 0.2, 0.0)), o.w(Vector3(0.0, l.rail(s), l.at(s, 1.0, 1.0).z)), 0.25)
	else:
		# It went over the side in some storm no one saw.
		var br := f.w(foot + Vector3(0.0, hv, 0.0))
		D.Frame.new(e, Vector3.ZERO).bar("timber", br, Vector3(br.x + 2.0, 0.2, br.z - 4.6), 0.28)
	if D.used(spec, "tended"):
		o.box("lamp", Vector3(0.24, ICE, 0.7), Vector3(0.4, ICE + 0.3, 0.86))
		D.glow(c, "lamp", f.w(Vector3(0.32, ICE + 0.7, 0.6)), 1.0, 6.0)
		o.box("accent", Vector3(-0.35, ICE, 0.6), Vector3(-0.1, ICE + 0.3, 0.8))


## The steersman at his oar, the master's chest under it.
static func _stern(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, f: D.Frame, l: D.Lines) -> void:
	var o := D.Frame.new(e, f.at, f.b)
	var z := l.at(-0.74, 0.9, 1.0).z
	# He never sat down.
	var s := Vector3(0.62, ICE, z)
	if D.used(spec, "mo_home"):
		pass                                                        # (he has gone home with them)
	elif great(spec) and PoiFine.on(c):
		PoiFine.put(c, "rower", o.w(s + Vector3(0.0, 0.86, 0.0)), o.b, {"cloak": "hide", "bent": 0.12, "stands": true, "face": 0 if c.gore == "off" else (2 if c.gore == "full" else 1),
			"covered": D.used(spec, "tended") and c.gore != "off", "metal": D.METAL})
	else:
		o.box("hide", s + Vector3(-0.24, 0.0, -0.18), s + Vector3(0.24, 1.35, 0.18))
		o.box("ice", s + Vector3(-0.28, 1.28, -0.22), s + Vector3(0.28, 1.4, 0.22))
		if c.gore != "off":
			o.box("flesh" if c.gore == "full" else "ice", s + Vector3(-0.12, 1.4, -0.12), s + Vector3(0.12, 1.66, 0.12))
		o.box(D.METAL, s + Vector3(-0.15, 1.64, -0.16), s + Vector3(0.15, 1.8, 0.16))
	var hw := l.half(-0.74, 1.0)
	var top := l.rail(-0.74)
	o.bar("timber", s + Vector3(0.1, 1.05, 0.2 if not great(spec) else 0.36), Vector3(hw + 0.3, top + 0.2, z - 0.1), 0.12)
	o.bar("timber", Vector3(hw + 0.3, top + 0.4, z), Vector3(hw + 0.45, 0.0, z - 0.7), 0.2)
	var robbed := D.used(spec, "robbed")
	D.chest(f, Vector3(-0.35, ICE, z + 0.35), robbed)
	c.hook("way", f.w(Vector3(0.0, ICE + 0.06, aboard(spec) * l.ln * 0.5 + 0.1)))
	c.hook("inside", f.w(Vector3(0.0, ICE + 0.06, -0.6 if not great(spec) else 5.0)))
	c.hook("act:search", f.w(Vector3(0.0, ICE + 0.06, ABOARD * l.ln * 0.5 - 0.35 if not great(spec) else z + 1.25)), 0.0)
	if great(spec):                                              # her two ends, for whoever has to know how she lies and how long she is
		c.hook("stern", f.w(Vector3(0.0, ICE, -l.ln * 0.5)))
		c.hook("bow", f.w(Vector3(0.0, ICE, l.ln * 0.5)))
	if robbed:
		o.box("dark", Vector3(-1.3, ICE, z + 0.9), Vector3(-0.8, ICE + 0.08, z + 1.4))
		for q in 5:
			o.box("ice", Vector3(-1.5 + 0.22 * float(q), ICE, z + 1.5 + 0.2 * float(q % 2)), Vector3(-1.3 + 0.22 * float(q), ICE + 0.2, z + 1.65 + 0.2 * float(q % 2)))


## The drift that reaches her rail, trodden to a stair, and a gap in the rail over it; an oar stands in the snow with
## their names in runes, under rime until somebody clears them.
static func _boarding(c: PoiCanvas, e: PoiCanvas, spec: Dictionary, f: D.Frame, l: D.Lines) -> void:
	var z := aboard(spec) * l.ln * 0.5 + 0.1
	var land := 1.0 if f.w(Vector3(1.0, 0.0, 0.0)).z > f.at.z else -1.0
	var hw := l.half_at(aboard(spec), ICE)
	for g: D.Frame in [f, D.Frame.new(e, f.at, f.b)]:
		g.box("", Vector3(minf(land * (hw - 0.3), land * 3.4), ICE + 0.05, z - 1.05), Vector3(maxf(land * (hw - 0.3), land * 3.4), 4.0, z + 1.05))
	var sill := f.w(Vector3(land * (hw - 0.35), ICE + 0.06, z))
	var foot := Vector3(sill.x, 0.0, sill.z + maxf(sill.y, 0.2) * 1.7 + 0.2)
	D.swell(c, "ice", "ice", sill.x - 3.6, sill.z - 0.3, sill.x + 3.6, foot.z + 1.0, func(x: float, zz: float) -> float:
		var t := clampf((zz - sill.z) / (foot.z - sill.z), 0.0, 1.0)
		var off := maxf(absf(x - sill.x) - 1.05, 0.0)
		return sill.y * (1.0 - t) + minf(off, 0.6) * 0.5 * (1.0 - t) - maxf(off - 0.6, 0.0) * 0.55)
	D.ramp(c, "ice", foot, sill, 2.1, 2, true)
	# The oar, on the ice before the drift.
	var ox := sill.x + (1.7 if f.at.x > 0.0 else -1.7)
	var p := D.Frame.new(c, Vector3(ox, 0.0, 6.6))
	p.bar("timber", Vector3(0.0, -0.5, 0.0), Vector3(0.0, 2.2, 0.0), 0.16)
	p.box("plank", Vector3(-0.2, 1.3, -0.07), Vector3(0.2, 2.6, 0.07))
	for q in 4:
		p.box("cold" if D.used(spec, "read") else "ice", Vector3(-0.1, 1.45 + 0.28 * float(q), 0.06), Vector3(0.1 if q % 2 == 0 else 0.02, 1.58 + 0.28 * float(q), 0.18))
	c.hook("act:read", Vector3(ox, 0.0, 7.4), PI)


static func parts(spec: Dictionary) -> Array:
	return D.parts_of(spec)


static func draw_part(id: String, c: PoiCanvas, spec: Dictionary) -> void:
	D.part_draw(id, c, spec)
