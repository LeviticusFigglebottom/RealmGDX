class_name CreaturePainter
extends RefCounted
## Paints a CreatureMesh's texels for one coat. Colours and markings are data: the species' `paint` list, then the
## coat's own, each an operation on the texels it selects by where they are on the animal:
##   {"color": name|#hex, "a": 0..1, "parts": [...], "mats": [...], "space": "model"|"part",
##    "x"/"y"/"z": [lo, hi] (voxels; "ax" takes |x|), "n": [x,y,z] + "nmin" (facing), "soft": voxels of dithered edge,
##    "spots": {"scale", "min", "max", "seed", "stretch", "kind": "noise"|"cells"|"weave"}, "ball": {"at", "r"},
##    "chance": 0..1, "mode": "mix"|"mul"|"cut"|"fringe"}   fringe cuts each column of texels off somewhere along z: hair ends
## In "part" space x/y/z are across / up / along the part's own frame (a blaze is drawn along the head whichever
## way she carries it). `finish` sets the hair grain, the light on top and the shade below, per mat.

static func paint(m: CreatureMesh, coat: String) -> Image:
	var spec := m.spec
	var cd: Dictionary = (spec.get("coats", {}) as Dictionary).get(coat, {}) as Dictionary
	var colors: Dictionary = (spec.get("colors", {}) as Dictionary).duplicate()
	colors.merge(cd.get("colors", {}) as Dictionary, true)
	var ops: Array = []
	for o: Dictionary in ((spec.get("paint", []) as Array) + (cd.get("paint", []) as Array)):
		ops.append(_compile(o, colors))
	var mats: Dictionary = spec.get("mats", {}) as Dictionary
	var fin: Dictionary = spec.get("finish", {}) as Dictionary
	var img := Image.create_empty(m.size, m.size, false, Image.FORMAT_RGBA8)
	var seed0 := absi(String(spec.get("id", "")).hash()) % 9973
	for si in m.strips.size():
		var st := m.strips[si]
		var mat := String(st["mat"])
		var base := col(String((mats.get(mat, {}) as Dictionary).get("color", mat)), colors)
		var mf: Dictionary = fin.get(mat, fin.get("all", {})) as Dictionary
		var grain := float(mf.get("grain", 0.05))
		var streak := float(mf.get("streak", 3.0))
		var top := float(mf.get("top", 0.06))
		var under := float(mf.get("under", 0.16))
		var edge := float(mf.get("edge", 0.05))
		var mine: Array = []
		for o: Dictionary in ops:
			var ps: Array = o["parts"]
			var ms: Array = o["mats"]
			if (ps.is_empty() or _part_in(String(st["part"]), ps)) and (ms.is_empty() or ms.has(mat)):
				mine.append(o)
		var a: PackedVector3Array = st["a"]
		var b: PackedVector3Array = st["b"]
		var al: PackedFloat32Array = st["along"]
		var inr: PackedVector3Array = st["inner"]
		var w := int(st["w"])
		var h := int(st["h"])
		var fr: Dictionary = st["frame"]
		var inv := (fr["b"] as Basis).transposed()
		var mir := bool(st["mirror"])
		for y in h:
			var d := (float(y) + 0.5) / float(h) * float(st["total"])
			var seg := 0
			while seg < al.size() - 2 and d > al[seg + 1]:
				seg += 1
			var t := clampf((d - al[seg]) / maxf(1e-4, al[seg + 1] - al[seg]), 0.0, 1.0)
			var pa := a[seg].lerp(a[seg + 1], t)
			var pb := b[seg].lerp(b[seg + 1], t)
			var n := CreatureMesh.quad_normal(a[seg], b[seg], a[seg + 1], b[seg + 1], (inr[seg] + inr[seg + 1]) * 0.5)
			var ln := inv * (Vector3(-n.x, n.y, n.z) if mir else n)
			for x in w:
				var p := pa.lerp(pb, (float(x) + 0.5) / float(w))
				var lp := inv * ((Vector3(-p.x, p.y, p.z) if mir else p) - (fr["o"] as Vector3))
				var c := base
				var alpha := 1.0
				for o: Dictionary in mine:
					var local := bool(o["part_space"])
					if int(o["mode"]) == 3:
						var zs: Vector2 = (o["r"] as Array)[2]
						if lp.z > lerpf(zs.x, zs.y, hash01(x * 7 + si * 131, 4409, seed0)):
							alpha = 0.0
						continue
					var k := _cover(o, lp if local else p, ln if local else n, hash01(x + si * 131, y + 977, seed0), Vector2i(x, y))
					if k <= 0.0:
						continue
					var oc := o["color"] as Color
					match int(o["mode"]):
						0:
							c = c.lerp(oc, k * float(o["a"]))
						1:
							c = c.lerp(Color(c.r * oc.r, c.g * oc.g, c.b * oc.b), k * float(o["a"]))
						2:
							alpha = 0.0
				var r := hash01(si * 7919 + x, y, seed0)
				var r2 := hash01(si * 7919 + x, int(float(y) / streak) + 31, seed0)
				var g := 1.0 + (r - 0.5) * grain + (r2 - 0.5) * grain * 1.6
				g += n.y * (top if n.y > 0.0 else under)
				if (x == 0 or x == w - 1) and w > 3:
					g -= edge
				img.set_pixel(int(st["x"]) + x, int(st["y"]) + y, Color(clampf(c.r * g, 0, 1), clampf(c.g * g, 0, 1), clampf(c.b * g, 0, 1), alpha))
		# The strip's edge texels run on into the gutter, so a far mipmap never mixes in a neighbour's colour.
		var ox := int(st["x"])
		var oy := int(st["y"])
		for y in range(-1, h + 1):
			for x in range(-1, w + 1):
				if x < 0 or y < 0 or x >= w or y >= h:
					img.set_pixel(ox + x, oy + y, img.get_pixel(ox + clampi(x, 0, w - 1), oy + clampi(y, 0, h - 1)))
	return img


static func _part_in(name: String, list: Array) -> bool:
	for l: Variant in list:
		var s := String(l)
		if name == s or (s.ends_with("*") and name.begins_with(s.trim_suffix("*"))):
			return true
	return false


static func col(n: String, colors: Dictionary) -> Color:
	for _i in 4:
		if colors.has(n):
			n = String(colors[n])
	return Color.html(n) if Color.html_is_valid(n) else Color(1, 0, 1)


static func _compile(o: Dictionary, colors: Dictionary) -> Dictionary:
	var rng := []
	for k: String in ["x", "y", "z"]:
		var r: Variant = o.get("ax") if (k == "x" and o.has("ax")) else o.get(k)
		rng.append(Vector2(float((r as Array)[0]), float((r as Array)[1])) if r is Array else null)
	var sp: Dictionary = o.get("spots", {}) as Dictionary
	var ball: Dictionary = o.get("ball", {}) as Dictionary
	return {"color": col(String(o.get("color", "#000000")), colors), "a": float(o.get("a", 1.0)), "parts": o.get("parts", []), "mats": o.get("mats", []),
		"part_space": String(o.get("space", "model")) == "part", "r": rng, "ax": o.has("ax"), "soft": float(o.get("soft", 0.0)),
		"has_n": o.has("n"), "n": CreatureSpec.v3(o.get("n")).normalized(), "nmin": float(o.get("nmin", 0.5)),
		"spots": not sp.is_empty(), "sscale": float(sp.get("scale", 3.0)), "smin": float(sp.get("min", 0.5)), "smax": float(sp.get("max", 9.0)),
		"sseed": int(sp.get("seed", 1)), "sstretch": CreatureSpec.v3(sp.get("stretch"), Vector3.ONE), "cells": String(sp.get("kind", "noise")) == "cells", "weave": String(sp.get("kind", "noise")) == "weave",
		"ball": not ball.is_empty(), "bat": CreatureSpec.v3(ball.get("at")), "br": CreatureSpec.v3(ball.get("r"), Vector3.ONE),
		"chance": float(o.get("chance", 1.0)), "mode": int({"mix": 0, "mul": 1, "cut": 2, "fringe": 3}.get(String(o.get("mode", "mix")), 0))}


## 0..1: how much of this operation the texel takes. A soft edge is dithered in three steps, never blurred.
static func _cover(o: Dictionary, p: Vector3, n: Vector3, dith: float, t := Vector2i.ZERO) -> float:
	if bool(o["has_n"]) and n.dot(o["n"] as Vector3) < float(o["nmin"]):
		return 0.0
	var soft: float = o["soft"]
	var k := 1.0
	var r: Array = o["r"]
	for i in 3:
		if typeof(r[i]) == TYPE_NIL:
			continue
		var span: Vector2 = r[i]
		var v := absf(p.x) if (i == 0 and bool(o["ax"])) else p[i]
		var e := minf(v - span.x, span.y - v)
		if soft <= 0.0:
			if e < 0.0:
				return 0.0
		else:
			k = minf(k, clampf(0.5 + e / soft, 0.0, 1.0))
	if bool(o["ball"]):
		var br: Vector3 = o["br"]
		var e2 := (1.0 - ((p - (o["bat"] as Vector3)) / br).length()) * minf(br.x, minf(br.y, br.z))
		if soft <= 0.0:
			if e2 < 0.0:
				return 0.0
		else:
			k = minf(k, clampf(0.5 + e2 / soft, 0.0, 1.0))
	if k <= 0.0 or (float(o["chance"]) < 1.0 and dith > float(o["chance"])):
		return 0.0
	if bool(o["spots"]):
		var q := p * (o["sstretch"] as Vector3) / float(o["sscale"])
		var v := 0.0
		if bool(o["weave"]):
			v = weave(t, int(o["sscale"]))
		elif bool(o["cells"]):
			v = cells(q, int(o["sseed"]))
		else:
			v = noise(q, int(o["sseed"]))
		if v < float(o["smin"]) or v > float(o["smax"]):
			return 0.0
	if k >= 1.0:
		return 1.0
	var q3 := k * 3.0
	return (floorf(q3) + (1.0 if fposmod(dith * 7.13, 1.0) < fposmod(q3, 1.0) else 0.0)) / 3.0


static func hash01(x: int, y: int, z: int) -> float:
	var h := (x * 374761393 + y * 668265263 + z * 2147483647) & 0x7FFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF
	return float((h ^ (h >> 16)) & 0xFFFF) / 65535.0


static func noise(p: Vector3, s: int) -> float:
	var i := Vector3i(floori(p.x), floori(p.y), floori(p.z))
	var f := p - Vector3(i)
	f = f * f * (Vector3(3, 3, 3) - 2.0 * f)
	var out := 0.0
	for dz in 2:
		for dy in 2:
			for dx in 2:
				var w := (f.x if dx == 1 else 1.0 - f.x) * (f.y if dy == 1 else 1.0 - f.y) * (f.z if dz == 1 else 1.0 - f.z)
				out += w * hash01((i.x + dx) * 73 + s, (i.y + dy) * 179 + s, (i.z + dz) * 283 + s)
	return out


## Mail: rows of rings `s` texels across, every other row set over by half a ring. 1 on the glint at a ring's top,
## 0 in the gap below it, 0.5 on the rest of the ring. Counted in the strip's own texels, so it never swims.
static func weave(t: Vector2i, s: int) -> float:
	s = maxi(2, s)
	var row := floori(float(t.y) / float(s))
	var u := posmod(t.x + (row % 2) * (s >> 1), s)
	var w := posmod(t.y, s)
	if u == 0 and w == 0:
		return 1.0
	if u == s - 1 and w == s - 1:
		return 0.0
	return 0.5


## 1 at a cell's middle, 0 at its edge (dapples, rosettes, scales).
static func cells(p: Vector3, s: int) -> float:
	var i := Vector3i(floori(p.x), floori(p.y), floori(p.z))
	var d1 := 9.0
	for dz in range(-1, 2):
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var c := i + Vector3i(dx, dy, dz)
				var j := Vector3(hash01(c.x * 73 + s, c.y * 179, c.z * 283), hash01(c.x * 31 + s, c.y * 57, c.z * 91), hash01(c.x * 17 + s, c.y * 23, c.z * 41))
				d1 = minf(d1, (Vector3(c) + j - p).length())
	return clampf(1.0 - d1, 0.0, 1.0)
