class_name PoiSymbols
extends RefCounted
## The vocabulary of the set-piece grammar (docs/cloud/l/POIS.md): each symbol draws one piece of a place onto a
## PoiCanvas from resolved numbers, in roles (stone, timber, roof, cloth...) the place's culture and biome filled.
## A symbol is `sym_<name>(c, x, z, rot, p)`: centre (m, local), facing (quarter turns; 0 faces +Z, the way in) and
## its parameters. Symbols speak shapes and roles only; which place uses which, and how, is data
## (data/themes/fantasy/lands/pois/<kind>.json layouts).

const Canvas := preload("res://world/pois/setpieces/poi_canvas.gd")


func draw(sym: String, c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> bool:
	var fn := "sym_" + sym
	if not has_method(fn):
		push_warning("PoiSymbols: no symbol %s" % sym)
		return false
	call(fn, c, x, z, rot & 3, p)
	c.count(sym)
	return true


static func _f(p: Dictionary, k: String, d: float) -> float:
	return float(p.get(k, d))


static func _lit(c: PoiCanvas) -> bool:
	return c.state == "occupied"


## The front (the side a door faces) of a footprint turned `rot` quarter turns: unit Vector2i.
static func _front(rot: int) -> Vector2i:
	match rot & 3:
		0: return Vector2i(0, 1)
		1: return Vector2i(1, 0)
		2: return Vector2i(0, -1)
	return Vector2i(-1, 0)


# ------------------------------------------------------------------ roofs

## A solid roof over the voxel rect at layer y. style: gable | hip | lean | cone | flat | dome | none. The ridge runs
## along the longer side; `lean` falls toward `low_side` (a front vector).
func roof(c: PoiCanvas, i0: int, k0: int, i1: int, k1: int, y: int, style: String, role := "roof", low_side := Vector2i(0, 1)) -> int:
	var pitch := clampf(float(c.style.get("pitch", 1.0)), 0.5, 1.6)
	var eave := 2
	var a0 := i0 - eave
	var a1 := i1 + eave
	var b0 := k0 - eave
	var b1 := k1 + eave
	var top := y
	match style:
		"none":
			return y
		"flat":
			c.bands(role, a0, y, b0, a1, y + 1, b1, 1)
			return y + 2
		"gable", "hip":
			var along_x := (a1 - a0) >= (b1 - b0)
			var span := (b1 - b0) if along_x else (a1 - a0)
			var rise := int(ceil(float(span) * 0.5 * pitch))
			for t in rise + 1:
				var inset := int(floor(float(t) / pitch))
				var hip_in := inset if style == "hip" else 0
				if along_x:
					if b0 + inset > b1 - inset:
						break
					c.fill(role, a0 + hip_in, y + t, b0 + inset, a1 - hip_in, y + t, b1 - inset)
				else:
					if a0 + inset > a1 - inset:
						break
					c.fill(role, a0 + inset, y + t, b0 + hip_in, a1 - inset, y + t, b1 - hip_in)
				top = y + t
			if style == "gable":
				# The gable ends in the wall's stuff under the thatch's edge.
				pass
			_finial(c, (a0 + a1) / 2, (b0 + b1) / 2, a0, a1, b0, b1, top + 1, along_x)
			return top + 1
		"lean":
			var lx := low_side.x != 0
			var n := (a1 - a0) if lx else (b1 - b0)
			var rise2 := int(ceil(float(n) * 0.35))
			for s in n + 1:
				var t2 := float(s) / float(maxi(n, 1))
				var hy := y + int(roundf(float(rise2) * (1.0 - t2)))
				if lx:
					var col := a0 + s if low_side.x > 0 else a1 - s
					c.fill(role, col, y, b0, col, hy, b1)
				else:
					var row := b0 + s if low_side.y > 0 else b1 - s
					c.fill(role, a0, y, row, a1, hy, row)
			return y + rise2 + 1
		"cone":
			var r := float(maxi(a1 - a0, b1 - b0)) * 0.5
			var hv := int(ceil(r * pitch)) + 2
			c.cone(role, (a0 + a1) / 2, (b0 + b1) / 2, y, hv, r, 0.6)
			return y + hv
		"dome":
			var r2 := float(maxi(i1 - i0, k1 - k0)) * 0.5 + 1.0
			var hv2 := int(ceil(r2))
			for t3 in hv2:
				var rr := sqrt(maxf(r2 * r2 - float(t3 * t3), 0.25))
				c.disc(role, (i0 + i1) / 2, (k0 + k1) / 2, rr, y + t3, y + t3, 1)
			return y + hv2
	return top


## The culture's ridge ends: carved beast heads, spikes, orbs or a crossed ridge.
func _finial(c: PoiCanvas, mi: int, mk: int, a0: int, a1: int, b0: int, b1: int, y: int, along_x: bool) -> void:
	var f := String((c.style.get("motif", {}) as Dictionary).get("finial", "none"))
	if f == "none":
		return
	var ends: Array = [Vector2i(a0 + 1, mk), Vector2i(a1 - 1, mk)] if along_x else [Vector2i(mi, b0 + 1), Vector2i(mi, b1 - 1)]
	for e: Vector2i in ends:
		match f:
			"beast_head", "horns":
				c.fill("timber", e.x, y - 1, e.y, e.x, y + 2, e.y)
				var o := (1 if e.x > mi else -1) if along_x else 0
				var o2 := 0 if along_x else (1 if e.y > mk else -1)
				c.fill("timber", e.x + o, y + 2, e.y + o2, e.x + o, y + 3, e.y + o2)
			"spike":
				c.fill("iron", e.x, y - 1, e.y, e.x, y + 3, e.y)
			"orb":
				c.fill("gold", e.x, y - 1, e.y, e.x, y, e.y)
				c.fill("gold", e.x, y + 1, e.y, e.x, y + 1, e.y)
			_:
				c.fill("timber", e.x, y - 1, e.y, e.x, y + 2, e.y)
				c.fill("timber", e.x - 1, y + 1, e.y, e.x + 1, y + 1, e.y)


# ------------------------------------------------------------------ buildings

## A small building: walls of the culture's stuff (or stone, timber, logs), a door on its front, windows, a roof of
## the culture's style; round when asked (a cone over a drum). Broken: already a shell (no roof, jagged walls).
func sym_hut(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var w := _f(p, "w", 4.0)
	var d := _f(p, "d", 3.0)
	if (rot & 1) == 1:
		var t := w
		w = d
		d = t
	var hv := c.vn(_f(p, "h", 2.2))
	var y0 := c.ground_m(x, z)
	var i0 := c.vi(x - w * 0.5)
	var i1 := c.vi(x + w * 0.5) - 1
	var k0 := c.vk(z - d * 0.5)
	var k1 := c.vk(z + d * 0.5) - 1
	var walls := String(p.get("walls", "culture"))
	var fr := _front(rot)
	var broken := bool(p.get("broken", false))
	var roof_style := String(p.get("roof", "gable"))
	if broken:
		roof_style = "none"
	if bool(p.get("round", false)):
		var ci := (i0 + i1) / 2
		var ck := (k0 + k1) / 2
		var r := float(mini(i1 - i0, k1 - k0)) * 0.5
		var role0 := "stone" if walls == "stone" else ("logwall" if walls == "log" else "wall")
		c.ring(role0, ci, ck, r, r - 2.5, y0, y0 + hv - 1)
		c.disc("plank", ci, ck, r - 2.5, y0, y0, 1)
		var dd := fr * int(r)
		c.clear(ci + dd.x - 3 * absi(fr.y), y0 + 1, ck + dd.y - 3 * absi(fr.x), ci + dd.x + 3 * absi(fr.y), y0 + mini(hv - 2, 14), ck + dd.y + 3 * absi(fr.x))
		var top := y0 + hv
		if roof_style != "none":
			top = roof(c, ci - int(r), ck - int(r), ci + int(r), ck + int(r), y0 + hv, "cone")
		c.add_struct(ci - int(r) - 2, ck - int(r) - 2, ci + int(r) + 2, ck + int(r) + 2, y0, top)
		c.take(x, z, w * 0.5 + 0.6, d * 0.5 + 0.6)
		_door_life(c, ci + dd.x, ck + dd.y, y0, fr)
		return
	var th := 3 if walls == "stone" else 2
	match walls:
		"stone":
			c.courses("stone", i0, y0, k0, i1, y0 + hv - 1, k0 + th - 1)
			c.courses("stone", i0, y0, k1 - th + 1, i1, y0 + hv - 1, k1)
			c.courses("stone", i0, y0, k0, i0 + th - 1, y0 + hv - 1, k1)
			c.courses("stone", i1 - th + 1, y0, k0, i1, y0 + hv - 1, k1)
		"log":
			c.bands("logwall", i0, y0, k0, i1, y0 + hv - 1, k1, 2)
			# Log ends past the corners.
			for cc: Vector2i in [Vector2i(i0 - 1, k0 - 1), Vector2i(i1 + 1, k0 - 1), Vector2i(i0 - 1, k1 + 1), Vector2i(i1 + 1, k1 + 1)]:
				var y := y0
				while y < y0 + hv:
					c.fill("logwall", cc.x, y, cc.y, cc.x, y, cc.y)
					y += 2
		"timber":
			c.bands("plank", i0, y0, k0, i1, y0 + hv - 1, k1, 2)
		_:
			c.fill("wall", i0, y0, k0, i1, y0 + hv - 1, k1)
			c.fill("stone", i0, y0, k0, i1, y0 + 1, k1)
			if String(c.g("wall")) in ["plast", "whitewash", "daub", "limewash_ochre", "limewash_pink"]:
				# A timber frame over the infill: studs every bay, a rail at sill height, braces at the corners.
				var bay := 9
				for i in range(i0, i1 + 1, bay):
					c.fill("timber", i, y0 + 2, k0, i, y0 + hv - 1, k0)
					c.fill("timber", i, y0 + 2, k1, i, y0 + hv - 1, k1)
				for k in range(k0, k1 + 1, bay):
					c.fill("timber", i0, y0 + 2, k, i0, y0 + hv - 1, k)
					c.fill("timber", i1, y0 + 2, k, i1, y0 + hv - 1, k)
				c.fill("timber", i0, y0 + 7, k0, i1, y0 + 7, k0)
				c.fill("timber", i0, y0 + 7, k1, i1, y0 + 7, k1)
				c.beam("timber", Vector3(i0, y0 + 8, k1), Vector3(i0 + bay, y0 + hv - 1, k1))
				c.beam("timber", Vector3(i1, y0 + 8, k1), Vector3(i1 - bay, y0 + hv - 1, k1))
	c.clear(i0 + th, y0, k0 + th, i1 - th, y0 + hv - 1, k1 - th)
	if walls in ["timber", "culture"]:
		for cc2: Vector2i in [Vector2i(i0, k0), Vector2i(i1 - 1, k0), Vector2i(i0, k1 - 1), Vector2i(i1 - 1, k1 - 1)]:
			c.fill("timber", cc2.x, y0, cc2.y, cc2.x + 1, y0 + hv - 1, cc2.y + 1)
		c.fill("timber", i0, y0 + hv - 2, k0, i1, y0 + hv - 1, k0 + 1)
		c.fill("timber", i0, y0 + hv - 2, k1 - 1, i1, y0 + hv - 1, k1)
	c.fill("plank", i0 + th, y0, k0 + th, i1 - th, y0, k1 - th)
	# The door, mid front; windows in the long walls.
	var mi := (i0 + i1) / 2
	var mk := (k0 + k1) / 2
	var di := mi if fr.x == 0 else (i1 if fr.x > 0 else i0)
	var dk := mk if fr.y == 0 else (k1 if fr.y > 0 else k0)
	var dh := mini(15, hv - 2)
	c.clear(di - 3 * absi(fr.y) - (th - 1) * absi(fr.x), y0 + 1, dk - 3 * absi(fr.x) - (th - 1) * absi(fr.y), di + 3 * absi(fr.y), y0 + dh, dk + 3 * absi(fr.x))
	_door_life(c, di, dk, y0, fr)
	var wy := y0 + mini(8, hv - 6)
	if wy > y0 + 3:
		var n_win := int(p.get("windows", 2))
		for q in n_win:
			var t2 := float(q + 1) / float(n_win + 1)
			if (rot & 1) == 0:
				var wi := int(lerpf(float(i0), float(i1), t2))
				if absi(wi - mi) > 5:
					c.clear(wi - 1, wy, k1 - th + 1 if q % 2 == 0 else k0, wi + 1, wy + 3, k1 if q % 2 == 0 else k0 + th - 1)
					c.pane(wi - 1, wy, k1 - th + 1 if q % 2 == 0 else k0 + th - 1, wi + 1, wy + 3, k1 - th + 1 if q % 2 == 0 else k0 + th - 1)
			else:
				var wk := int(lerpf(float(k0), float(k1), t2))
				if absi(wk - mk) > 5:
					c.clear(i1 - th + 1 if q % 2 == 0 else i0, wy, wk - 1, i1 if q % 2 == 0 else i0 + th - 1, wy + 3, wk + 1)
					c.pane(i1 - th + 1 if q % 2 == 0 else i0 + th - 1, wy, wk - 1, i1 - th + 1 if q % 2 == 0 else i0 + th - 1, wy + 3, wk + 1)
	var top2 := roof(c, i0, k0, i1, k1, y0 + hv, roof_style, "roof", fr)
	if bool(p.get("chimney", false)) and roof_style != "none":
		var ch_i := i0 + 2 if (rot & 2) == 0 else i1 - 4
		c.courses("stone", ch_i, y0, mk - 1, ch_i + 2, top2 + 3, mk + 1)
		if _lit(c) or c.state == "intact":
			c.light(c.at_m(mi, y0 + 6, mk), Color(1.0, 0.7, 0.4), 0.9, 6.0)
	if bool(p.get("antlers", false)):
		var ay := y0 + hv - 3
		c.fill("bone", di - 3 * absi(fr.y) + fr.x, ay, dk - 3 * absi(fr.x) + fr.y, di + 3 * absi(fr.y) + fr.x, ay, dk + 3 * absi(fr.x) + fr.y)
		c.fill("bone", di - 3 * absi(fr.y) + fr.x, ay + 1, dk - 3 * absi(fr.x) + fr.y, di - 3 * absi(fr.y) + fr.x, ay + 2, dk - 3 * absi(fr.x) + fr.y)
		c.fill("bone", di + 3 * absi(fr.y) + fr.x, ay + 1, dk + 3 * absi(fr.x) + fr.y, di + 3 * absi(fr.y) + fr.x, ay + 2, dk + 3 * absi(fr.x) + fr.y)
	if broken:
		# Already a shell: jagged tops along every wall.
		var k := k0
		while k <= k1:
			var i := i0
			while i <= i1:
				var cut := y0 + int(float(hv) * (0.35 + 0.6 * c.h(i, k, 3)))
				c.clear(i, cut, k, i + 2, y0 + hv + 1, k + 2)
				i += 3
			k += 3
		c.blob("rubble", Vector3(float(i0) + c.rrange(0.0, float(i1 - i0)), float(y0), float(k1 + 3)), Vector3(5, 3, 4), 0.4, true)
	c.add_struct(i0 - 2, k0 - 2, i1 + 2, k1 + 2, y0, top2)
	c.take(x, z, w * 0.5 + 0.6, d * 0.5 + 0.6)


## What a doorway says of the state: a shut door (intact, occupied), one ajar (abandoned), nothing (ruined).
func _door_life(c: PoiCanvas, di: int, dk: int, y0: int, fr: Vector2i) -> void:
	match c.state:
		"intact", "occupied":
			c.fill("door", di - 3 * absi(fr.y), y0 + 1, dk - 3 * absi(fr.x), di + 3 * absi(fr.y), y0 + 14, dk + 3 * absi(fr.x))
			if c.state == "occupied":
				c.hook("door", c.at_m(di + fr.x * 2, y0, dk + fr.y * 2))
		"abandoned":
			c.fill("door", di + fr.x - 3 * absi(fr.y), y0 + 1, dk + fr.y - 3 * absi(fr.x), di + fr.x - 3 * absi(fr.y), y0 + 13, dk + fr.y - 3 * absi(fr.x))


func sym_stilt_hut(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var w := _f(p, "w", 3.2)
	var d := _f(p, "d", 3.0)
	var hv := c.vn(_f(p, "h", 1.6))
	var y0 := c.ground_m(x, z)
	var i0 := c.vi(x - w * 0.5)
	var i1 := c.vi(x + w * 0.5) - 1
	var k0 := c.vk(z - d * 0.5)
	var k1 := c.vk(z + d * 0.5) - 1
	for cc: Vector2i in [Vector2i(i0, k0), Vector2i(i1 - 1, k0), Vector2i(i0, k1 - 1), Vector2i(i1 - 1, k1 - 1)]:
		c.fill("timber", cc.x, y0, cc.y, cc.x + 1, y0 + hv, cc.y + 1)
	var fy := y0 + hv + 1
	c.bands("plank", i0 - 1, fy - 1, k0 - 1, i1 + 1, fy - 1, k1 + 3, 1)
	c.bands("plank", i0, fy, k0, i1, fy + 14, k1, 2)
	c.clear(i0 + 2, fy, k0 + 2, i1 - 2, fy + 14, k1 - 2)
	c.clear((i0 + i1) / 2 - 3, fy + 1, k1 - 1, (i0 + i1) / 2 + 3, fy + 12, k1)
	_door_life(c, (i0 + i1) / 2, k1, fy, Vector2i(0, 1))
	var top := roof(c, i0, k0, i1, k1, fy + 15, "gable")
	# A ladder down from the porch.
	var li := (i0 + i1) / 2
	c.fill("timber", li - 3, y0, k1 + 4, li - 3, fy - 1, k1 + 4)
	c.fill("timber", li + 3, y0, k1 + 4, li + 3, fy - 1, k1 + 4)
	var y := y0 + 2
	while y < fy:
		c.fill("timber", li - 2, y, k1 + 4, li + 2, y, k1 + 4)
		y += 3
	c.add_struct(i0 - 2, k0 - 2, i1 + 2, k1 + 4, y0, top)
	c.take(x, z, w * 0.5 + 0.8, d * 0.5 + 1.2)


## A tower: round, square or octagonal, of coursed stone, its door on the front, slit windows up its storeys, and a
## crown (crenels, a cone roof, a timber platform, a beacon brazier, a dome, or a hipped roof).
func sym_tower(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var plan := String(p.get("plan", "round"))
	var sides := 0 if plan == "round" else (4 if plan == "square" else 8)
	var r := _f(p, "r", 2.6) * Canvas.INV
	var storeys := int(p.get("storeys", 3))
	var sh := c.vn(_f(p, "storey_h", 2.6))
	var hv := storeys * sh
	var ci := c.vi(x)
	var ck := c.vk(z)
	var y0 := c.ground_at(ci, ck)
	var th := 3.5 if r > 18.0 else 3.0
	# A battered plinth, then the shaft.
	c.ring("stone", ci, ck, r + 1.0, r - th, y0, y0 + 5, sides)
	c.ring("stone", ci, ck, r, r - th, y0 + 6, y0 + hv - 1, sides)
	c.disc("stone2", ci, ck, r - th + 0.5, y0, y0, 1)
	var fr := _front(rot)
	var dr := int(r)
	var di := ci + fr.x * dr
	var dk := ck + fr.y * dr
	c.clear(di - 4 * absi(fr.y) - 2 * absi(fr.x), y0 + 1, dk - 4 * absi(fr.x) - 2 * absi(fr.y), di + 4 * absi(fr.y) + 2 * absi(fr.x), y0 + 16, dk + 4 * absi(fr.x) + 2 * absi(fr.y))
	_door_life(c, di, dk, y0, fr)
	# Slits round the storeys (turned a little each storey).
	for s in range(1, storeys):
		var sy := y0 + s * sh + 6
		for a in 4:
			var ang := float(a) * PI * 0.5 + float(s) * 0.7 + 0.4
			var wi := ci + int(roundf(cos(ang) * (r - 1.0)))
			var wk := ck + int(roundf(sin(ang) * (r - 1.0)))
			c.clear(wi - 1, sy, wk - 1, wi + 1, sy + 4, wk + 1)
	if bool(p.get("arcane", false)):
		for s2 in storeys:
			var gy2 := y0 + s2 * sh + 2
			for a2 in 6:
				var ang2 := float(a2) * TAU / 6.0 + float(s2)
				c.fill("glow", ci + int(roundf(cos(ang2) * r)), gy2, ck + int(roundf(sin(ang2) * r)), ci + int(roundf(cos(ang2) * r)), gy2 + 1, ck + int(roundf(sin(ang2) * r)))
	var top := y0 + hv
	var crown := String(p.get("crown", "crenel"))
	c.disc("stone2", ci, ck, r - th + 0.5, top - 1, top - 1, 1)
	match crown:
		"crenel", "brazier":
			c.ring("stone", ci, ck, r + 1.0, r - th, top, top + 1, sides)
			c.disc("stone2", ci, ck, r - th + 0.5, top, top, 1)
			var n := maxi(int(TAU * r / 10.0), 6)
			for m in n:
				var ang3 := float(m) * TAU / float(n)
				var mi := ci + int(roundf(cos(ang3) * (r - 1.0)))
				var mk := ck + int(roundf(sin(ang3) * (r - 1.0)))
				c.courses("stone", mi - 2, top + 2, mk - 2, mi + 1, top + 5, mk + 1)
			top += 6
			if crown == "brazier":
				c.fill("iron", ci, top - 4, ck, ci + 1, top + 1, ck + 1)
				c.disc("iron", ci, ck, 3.0, top + 2, top + 2, 1)
				if c.state in ["occupied", "intact"]:
					c.disc("ember", ci, ck, 2.0, top + 3, top + 3, 1)
					c.flame(c.at_m(ci, top + 3, ck), 1.4)
					c.light(c.at_m(ci, top + 5, ck), Color(1.0, 0.62, 0.3), 2.0, 14.0)
				top += 4
		"cone":
			top = roof(c, ci - int(r), ck - int(r), ci + int(r), ck + int(r), top, "cone")
		"platform":
			c.bands("plank", ci - int(r) - 4, top, ck - int(r) - 4, ci + int(r) + 4, top, ck + int(r) + 4, 1)
			for q in 4:
				var e := _front(q)
				c.fill("timber", ci + e.x * (int(r) + 4) - absi(e.y) * (int(r) + 4), top + 1, ck + e.y * (int(r) + 4) - absi(e.x) * (int(r) + 4), ci + e.x * (int(r) + 4) + absi(e.y) * (int(r) + 4), top + 7, ck + e.y * (int(r) + 4) + absi(e.x) * (int(r) + 4))
				c.clear(ci + e.x * (int(r) + 4) - absi(e.y) * (int(r) + 2), top + 2, ck + e.y * (int(r) + 4) - absi(e.x) * (int(r) + 2), ci + e.x * (int(r) + 4) + absi(e.y) * (int(r) + 2), top + 6, ck + e.y * (int(r) + 4) + absi(e.x) * (int(r) + 2))
			top += 8
		"dome":
			c.ring("stone", ci, ck, r, r - th, top, top + 2, sides)
			top = roof(c, ci - int(r) + 1, ck - int(r) + 1, ci + int(r) - 1, ck + int(r) - 1, top + 3, "dome", "stone2")
			if bool(p.get("arcane", false)):
				c.cone("crystal", ci, ck, top, 8, 1.5, 0.5)
				c.light(c.at_m(ci, top + 6, ck), Color(0.55, 0.8, 1.0), 1.6, 12.0)
				top += 8
		_:
			top = roof(c, ci - int(r), ck - int(r), ci + int(r), ck + int(r), top, "hip" if crown == "hip" else "gable")
	c.add_struct(ci - int(r) - 2, ck - int(r) - 2, ci + int(r) + 2, ck + int(r) + 2, y0, top)
	c.take(x, z, r / Canvas.INV + 1.0, r / Canvas.INV + 1.0)


## A timber tower on four legs (a motte's watch, a hunter's high seat, a lookout): braced legs, a floor, a rail, a
## roof or none, a ladder on its front.
func sym_stilt_tower(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var w := c.vn(_f(p, "w", 2.6))
	var hv := c.vn(_f(p, "h", 6.0))
	var ci := c.vi(x)
	var ck := c.vk(z)
	var y0 := c.ground_at(ci, ck)
	var half := w / 2
	var legs: Array = [Vector2i(-half, -half), Vector2i(half - 1, -half), Vector2i(-half, half - 1), Vector2i(half - 1, half - 1)]
	for l: Vector2i in legs:
		c.post("timber", ci + l.x, ck + l.y, y0 + hv, 2)
	# Cross braces on two faces.
	c.beam("timber", Vector3(ci - half, y0 + 2, ck - half), Vector3(ci + half - 1, y0 + hv - 2, ck - half))
	c.beam("timber", Vector3(ci - half, y0 + 2, ck + half - 1), Vector3(ci + half - 1, y0 + hv - 2, ck + half - 1))
	c.bands("plank", ci - half - 2, y0 + hv, ck - half - 2, ci + half + 1, y0 + hv, ck + half + 1, 1)
	c.fill("timber", ci - half - 2, y0 + hv + 1, ck - half - 2, ci + half + 1, y0 + hv + 7, ck + half + 1)
	c.clear(ci - half - 1, y0 + hv + 1, ck - half - 1, ci + half, y0 + hv + 7, ck + half)
	c.clear(ci - half - 2, y0 + hv + 2, ck - half + 1, ci + half + 1, y0 + hv + 6, ck + half - 2)
	c.clear(ci - half + 1, y0 + hv + 2, ck - half - 2, ci + half - 2, y0 + hv + 6, ck + half + 1)
	var top := y0 + hv + 8
	var rs := String(p.get("roof", "gable"))
	if rs != "none":
		for l2: Vector2i in legs:
			c.fill("timber", ci + l2.x, y0 + hv + 1, ck + l2.y, ci + l2.x + 1, y0 + hv + 14, ck + l2.y + 1)
		top = roof(c, ci - half, ck - half, ci + half - 1, ck + half - 1, y0 + hv + 15, rs, "roof", _front(rot))
	var fr := _front(rot)
	var li := ci + fr.x * (half + 2)
	var lk := ck + fr.y * (half + 2)
	var ox := absi(fr.y) * 2
	var oz := absi(fr.x) * 2
	c.post("timber", li - ox, lk - oz, y0 + hv, 1)
	c.post("timber", li + ox, lk + oz, y0 + hv, 1)
	var y := c.ground_at(li, lk) + 2
	while y < y0 + hv:
		c.fill("timber", li - ox, y, lk - oz, li + ox, y, lk + oz)
		y += 3
	if _lit(c):
		c.light(c.at_m(ci, y0 + hv + 4, ck), Color(1.0, 0.75, 0.45), 1.0, 8.0)
	c.add_struct(ci - half - 3, ck - half - 3, ci + half + 3, ck + half + 3, y0, top, 0.8)
	c.take(x, z, float(w) / Canvas.INV * 0.5 + 0.8, float(w) / Canvas.INV * 0.5 + 0.8)


func sym_blockhouse(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var w := c.vn(_f(p, "w", 4.0))
	var hv := c.vn(_f(p, "h", 5.0))
	var ci := c.vi(x)
	var ck := c.vk(z)
	var y0 := c.ground_at(ci, ck)
	var hw := w / 2
	c.bands("logwall", ci - hw, y0, ck - hw, ci + hw - 1, y0 + hv / 2, ck + hw - 1, 2)
	# The upper storey overhangs the lower (a blockhouse's jetty), with loopholes.
	c.bands("logwall", ci - hw - 3, y0 + hv / 2 + 1, ck - hw - 3, ci + hw + 2, y0 + hv, ck + hw + 2, 2)
	c.clear(ci - hw + 2, y0 + 1, ck - hw + 2, ci + hw - 3, y0 + hv - 1, ck + hw - 3)
	for q in 4:
		var e := _front(q)
		for s: int in [-hw / 2, hw / 2]:
			var li := ci + e.x * (hw + 2) + absi(e.y) * int(s)
			var lk := ck + e.y * (hw + 2) + absi(e.x) * int(s)
			c.clear(li, y0 + hv / 2 + 6, lk, li + absi(e.y), y0 + hv / 2 + 8, lk + absi(e.x))
	var fr := _front(rot)
	var di := ci + fr.x * (hw - 1)
	var dk := ck + fr.y * (hw - 1)
	c.clear(di - 3 * absi(fr.y), y0 + 1, dk - 3 * absi(fr.x), di + 3 * absi(fr.y), y0 + 15, dk + 3 * absi(fr.x))
	_door_life(c, di, dk, y0, fr)
	var top := roof(c, ci - hw - 3, ck - hw - 3, ci + hw + 2, ck + hw + 2, y0 + hv + 1, "hip")
	c.add_struct(ci - hw - 5, ck - hw - 5, ci + hw + 5, ck + hw + 5, y0, top)
	c.take(x, z, float(w) / Canvas.INV * 0.5 + 1.0, float(w) / Canvas.INV * 0.5 + 1.0)


func sym_lean_to(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var w := _f(p, "w", 3.4)
	var d := _f(p, "d", 2.4)
	if (rot & 1) == 1:
		var t := w
		w = d
		d = t
	var hv := c.vn(_f(p, "h", 2.0))
	var i0 := c.vi(x - w * 0.5)
	var i1 := c.vi(x + w * 0.5) - 1
	var k0 := c.vk(z - d * 0.5)
	var k1 := c.vk(z + d * 0.5) - 1
	var y0 := c.ground_m(x, z)
	var fr := _front(rot)
	# Back wall of stacked logs, posts at the front, the roof falling to the front.
	var bi0 := i0 if fr.x >= 0 else i1 - 1
	var bk0 := k0 if fr.y >= 0 else k1 - 1
	if fr.x == 0:
		c.bands("logwall", i0, y0, bk0, i1, y0 + hv - 2, bk0 + 1, 2)
	else:
		c.bands("logwall", bi0, y0, k0, bi0 + 1, y0 + hv - 2, k1, 2)
	var front_h := hv * 2 / 3
	for s: float in [0.0, 1.0]:
		var pi := int(lerpf(float(i0), float(i1 - 1), s)) if fr.x == 0 else (i1 - 1 if fr.x > 0 else i0)
		var pk := int(lerpf(float(k0), float(k1 - 1), s)) if fr.x != 0 else (k1 - 1 if fr.y > 0 else k0)
		c.fill("timber", pi, y0, pk, pi + 1, y0 + front_h, pk + 1)
	var n := (k1 - k0) if fr.x == 0 else (i1 - i0)
	for s2 in n + 1:
		var t2 := float(s2) / float(maxi(n, 1))
		var hy := y0 + int(lerpf(float(hv), float(front_h) + 1.0, t2))
		if fr.x == 0:
			var row := k0 + s2 if fr.y > 0 else k1 - s2
			c.fill("roof", i0 - 1, hy, row, i1 + 1, hy + 1, row)
		else:
			var col := i0 + s2 if fr.x > 0 else i1 - s2
			c.fill("roof", col, hy, k0 - 1, col, hy + 1, k1 + 1)
	if c.state in ["occupied", "intact"]:
		c.fill("hide", i0 + 2, y0, k0 + 2, i1 - 2, y0, k1 - 2)
	c.add_struct(i0 - 1, k0 - 1, i1 + 1, k1 + 1, y0, y0 + hv + 2, 0.7)
	c.take(x, z, w * 0.5 + 0.4, d * 0.5 + 0.4)


func sym_tent(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	if c.state == "ruined" and c.r01() < 0.5:
		# A fallen tent: the cloth flat over its poles.
		var i := c.vi(x)
		var k := c.vk(z)
		var y := c.ground_at(i, k)
		c.fill("canvas", i - 8, y, k - 10, i + 8, y, k + 10)
		c.beam("timber", Vector3(i - 9, y + 1, k), Vector3(i + 9, y + 1, k + 3))
		c.take(x, z, 1.3, 1.5)
		return
	var w := c.vn(_f(p, "w", 2.0))
	var d := c.vn(_f(p, "d", 2.6))
	var hv := c.vn(_f(p, "h", 1.6))
	var ci := c.vi(x)
	var ck := c.vk(z)
	var y0 := c.ground_at(ci, ck)
	var cloth := "cloth" if c.r01() < 0.35 else "canvas"
	if String(p.get("kind", "a_frame")) == "round":
		var r := float(w) * 0.5
		c.ring(cloth, ci, ck, r, r - 1.5, y0, y0 + hv / 2)
		c.cone(cloth, ci, ck, y0 + hv / 2 + 1, hv / 2 + 2, r + 1.0, 1.0)
		c.fill("timber", ci, y0 + hv, ck, ci, y0 + hv + 3, ck)
		var fr0 := _front(rot)
		c.clear(ci + fr0.x * int(r) - 2 * absi(fr0.y), y0, ck + fr0.y * int(r) - 2 * absi(fr0.x), ci + fr0.x * int(r) + 2 * absi(fr0.y), y0 + hv / 2 - 1, ck + fr0.y * int(r) + 2 * absi(fr0.x))
	else:
		var along_z := (rot & 1) == 0
		var hw := w / 2
		var hd := d / 2
		for t in hv:
			var inset := int(float(t) * float(hw) / float(hv))
			if along_z:
				c.fill(cloth, ci - hw + inset, y0 + t, ck - hd, ci + hw - inset, y0 + t, ck + hd)
			else:
				c.fill(cloth, ci - hd, y0 + t, ck - hw + inset, ci + hd, y0 + t, ck + hw - inset)
		# Hollow, its front open.
		for t2 in hv - 2:
			var inset2 := int(float(t2) * float(hw) / float(hv)) + 1
			if along_z:
				c.clear(ci - hw + inset2, y0 + t2, ck - hd + 1, ci + hw - inset2, y0 + t2, ck + hd + (1 if true else 0))
			else:
				c.clear(ci - hd + 1, y0 + t2, ck - hw + inset2, ci + hd + 1, y0 + t2, ck + hw - inset2)
		if along_z:
			c.fill("timber", ci, y0, ck - hd - 1, ci, y0 + hv, ck - hd - 1)
			c.fill("timber", ci, y0, ck + hd + 1, ci, y0 + hv, ck + hd + 1)
		else:
			c.fill("timber", ci - hd - 1, y0, ck, ci - hd - 1, y0 + hv, ck)
			c.fill("timber", ci + hd + 1, y0, ck, ci + hd + 1, y0 + hv, ck)
	c.take(x, z, float(maxi(w, d)) / Canvas.INV * 0.5 + 0.4, float(maxi(w, d)) / Canvas.INV * 0.5 + 0.4)


# ------------------------------------------------------------------ enclosures

## A curtain wall round the yard: round or square, of coursed stone, a gateway on the front.
func sym_wall_ring(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var hv := c.vn(_f(p, "h", 1.6))
	var th := float(c.vn(_f(p, "thick", 0.6)))
	var ci := c.vi(x)
	var ck := c.vk(z)
	var y0 := c.gy
	var fr := _front(rot)
	var gate := c.vn(1.4)
	if String(p.get("shape", "round")) == "round":
		var r := _f(p, "r", 6.8) * Canvas.INV
		c.ring("stone", ci, ck, r, r - th, y0, y0 + hv - 1)
		c.clear(ci + fr.x * int(r) - gate * absi(fr.y) - int(th) * absi(fr.x), y0, ck + fr.y * int(r) - gate * absi(fr.x) - int(th) * absi(fr.y), ci + fr.x * int(r) + gate * absi(fr.y) + int(th) * absi(fr.x), y0 + hv + 2, ck + fr.y * int(r) + gate * absi(fr.x) + int(th) * absi(fr.y))
		var segs := 8
		for s in segs:
			var a := float(s) * TAU / float(segs)
			var si := ci + int(roundf(cos(a) * (r - th * 0.5)))
			var sk := ck + int(roundf(sin(a) * (r - th * 0.5)))
			c.add_struct(si - 6, sk - 6, si + 6, sk + 6, y0, y0 + hv, 1.0)
	else:
		var hx := c.vn(_f(p, "hx", 7.0))
		var hz := c.vn(_f(p, "hz", 7.0))
		var t := int(th)
		c.courses("stone", ci - hx, y0, ck - hz, ci + hx, y0 + hv - 1, ck - hz + t - 1)
		c.courses("stone", ci - hx, y0, ck + hz - t + 1, ci + hx, y0 + hv - 1, ck + hz)
		c.courses("stone", ci - hx, y0, ck - hz, ci - hx + t - 1, y0 + hv - 1, ck + hz)
		c.courses("stone", ci + hx - t + 1, y0, ck - hz, ci + hx, y0 + hv - 1, ck + hz)
		var gi := ci + fr.x * hx
		var gk := ck + fr.y * hz
		c.clear(gi - gate * absi(fr.y) - t * absi(fr.x), y0, gk - gate * absi(fr.x) - t * absi(fr.y), gi + gate * absi(fr.y) + t * absi(fr.x), y0 + hv + 2, gk + gate * absi(fr.x) + t * absi(fr.y))
		# Gate piers.
		for s2: int in [-1, 1]:
			var pi := gi + s2 * (gate + 2) * absi(fr.y)
			var pk := gk + s2 * (gate + 2) * absi(fr.x)
			c.courses("stone", pi - 2, y0, pk - 2, pi + 2, y0 + hv + 3, pk + 2)
		for e in 4:
			var ef := _front(e)
			c.add_struct(ci + ef.x * hx - (hx if ef.x == 0 else 2), ck + ef.y * hz - (hz if ef.y == 0 else 2), ci + ef.x * hx + (hx if ef.x == 0 else 2), ck + ef.y * hz + (hz if ef.y == 0 else 2), y0, y0 + hv + 3, 1.0)


## A palisade of sharpened stakes (round or square), a gateway on the front.
func sym_palisade(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var hv := c.vn(_f(p, "h", 2.2))
	var ci := c.vi(x)
	var ck := c.vk(z)
	var fr := _front(rot)
	var pts: Array = []
	if String(p.get("shape", "round")) == "round":
		var r := _f(p, "r", 7.5) * Canvas.INV
		var n := int(TAU * r / 2.5)
		for s in n:
			var a := float(s) * TAU / float(n)
			pts.append(Vector2(cos(a), sin(a)))
		for q: Vector2 in pts:
			if q.dot(Vector2(fr)) > 0.96:
				continue
			_stake(c, ci + int(roundf(q.x * r)), ck + int(roundf(q.y * r)), hv)
	else:
		var hx := c.vn(_f(p, "hx", 7.0))
		var hz := c.vn(_f(p, "hz", 7.0))
		var i := -hx
		while i <= hx:
			if not (fr.y > 0 and absi(i) < 10):
				_stake(c, ci + i, ck + hz, hv)
			if not (fr.y < 0 and absi(i) < 10):
				_stake(c, ci + i, ck - hz, hv)
			i += 2
		var k := -hz
		while k <= hz:
			_stake(c, ci - hx, ck + k, hv)
			_stake(c, ci + hx, ck + k, hv)
			k += 2
	c.add_struct(ci - 64, ck - 64, ci + 64, ck + 64, c.gy, c.gy + hv + 2, 0.6)


func _stake(c: PoiCanvas, i: int, k: int, hv: int) -> void:
	var y0 := c.ground_at(i, k)
	var hh := hv + int(c.h(i, k, 5) * 4.0) - 2
	c.fill("timber", i, y0, k, i + 1, y0 + hh, k + 1)
	c.fill("timber", i, y0 + hh + 1, k, i, y0 + hh + 2, k)


func sym_fence(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var hx := c.vn(_f(p, "hx", 10.0))
	var hz := c.vn(_f(p, "hz", 8.0))
	var ci := c.vi(x)
	var ck := c.vk(z)
	var y0 := c.gy
	var fr := _front(rot)
	var gap := c.vn(1.6)
	var broken := c.state in ["ruined", "abandoned"]
	for e in 4:
		var ef := _front(e)
		var along_x := ef.x == 0
		var n := hx if along_x else hz
		var s := -n
		while s <= n:
			var i := ci + (s if along_x else ef.x * hx)
			var k := ck + (ef.y * hz if along_x else s)
			var gate := ef == fr and absi(s) < gap
			if not gate and not (broken and c.h(i, k, 61) < (0.5 if c.state == "ruined" else 0.25)):
				c.fill("timber", i, y0, k, i, y0 + 7, k)
				var nx := 1 if along_x else 0
				var nz := 0 if along_x else 1
				c.fill("timber", i, y0 + 3, k, i + nx * 7, y0 + 3, k + nz * 7)
				c.fill("timber", i, y0 + 6, k, i + nx * 7, y0 + 6, k + nz * 7)
			s += 8


## Wings beside a road gate: rail fence, stone wall or stakes running out from the road's edges.
func sym_fence_wing(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	_wing(c, x, z, p, "fence")


func sym_wall_wing(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	_wing(c, x, z, p, "wall")


func sym_palisade_wing(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	_wing(c, x, z, p, "palisade")


func _wing(c: PoiCanvas, x: float, z: float, p: Dictionary, kind: String) -> void:
	var lane := float(c.style.get("road_lane_m", 3.2))
	var k := c.vk(z)
	var hv := c.vn(_f(p, "h", 1.1 if kind == "fence" else 2.6))
	for s: int in [-1, 1]:
		var a := c.vi(float(s) * (lane + 0.3))
		var b := c.vi(float(s) * (c.half.x - 0.4))
		var i0 := mini(a, b)
		var i1 := maxi(a, b)
		match kind:
			"fence":
				var i := i0
				while i <= i1:
					c.fill("timber", i, c.gy, k, i, c.gy + hv, k)
					i += 8
				c.fill("timber", i0, c.gy + hv / 2, k, i1, c.gy + hv / 2, k)
				c.fill("timber", i0, c.gy + hv, k, i1, c.gy + hv, k)
			"wall":
				var i2 := i0
				while i2 <= i1:
					var e := mini(i2 + 5, i1)
					var cap := c.gy + hv + (2 if (i2 / 6) % 2 == 0 else 0)
					c.courses("stone", i2, c.gy, k - 2, e, cap, k + 2)
					i2 = e + 1
				c.add_struct(i0, k - 3, i1, k + 3, c.gy, c.gy + hv + 2, 0.8)
			_:
				var i3 := i0
				while i3 <= i1:
					_stake(c, i3, k, hv)
					i3 += 2
				c.add_struct(i0, k - 2, i1, k + 2, c.gy, c.gy + hv + 2, 0.6)


# ------------------------------------------------------------------ earth and stone

func sym_mound(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var r := _f(p, "r", 5.0) * Canvas.INV
	var hv := _f(p, "h", 2.0) * Canvas.INV
	var ci := c.vi(x)
	var ck := c.vk(z)
	var mat := String(p.get("mat", "earth"))
	var body := "soil" if mat != "spoil" else "rubble"
	c.blob(body, Vector3(ci, c.gy, ck), Vector3(r, hv, r), 0.12)
	# Hollow inside (nothing sees it; the sweep walks less).
	if r > 12.0 and hv > 8.0:
		c.vol.fill_blob(Vector3(ci, c.gy, ck), Vector3(r - 6.0, hv - 6.0, r - 6.0), PackedInt32Array([0]), 0.0, 1, false)
		c.fill("soil", ci - int(r) + 6, c.gy, ck - int(r) + 6, ci + int(r) - 6, c.gy + 1, ck + int(r) - 6)
	var top_role := "ground" if mat in ["earth", "turf"] else ("rubble" if mat == "spoil" else "sand")
	_skin(c, ci - int(r) - 1, ck - int(r) - 1, ci + int(r) + 1, ck + int(r) + 1, top_role)
	c.restand(ci - int(r) - 1, ck - int(r) - 1, ci + int(r) + 1, ck + int(r) + 1)
	c.take(x, z, r / Canvas.INV * 0.8, r / Canvas.INV * 0.8)


## Repaints the top voxel of every raised column in a rect in a role (turf on a mound).
func _skin(c: PoiCanvas, i0: int, k0: int, i1: int, k1: int, role: String) -> void:
	var gid := c.ids(role)
	var a0 := maxi(i0, 1)
	var b0 := maxi(k0, 1)
	var a1 := mini(i1, c.sx - 2)
	var b1 := mini(k1, c.sz - 2)
	var w := a1 - a0 + 1
	var tops := PackedInt32Array()
	tops.resize(w * (b1 - b0 + 1))
	for k in range(b0, b1 + 1):
		for i in range(a0, a1 + 1):
			tops[(i - a0) + (k - b0) * w] = c.vol.get_column_top(i, k)
	# Turf only where the top is near flat (a steep face stays rock).
	for k2 in range(b0 + 1, b1):
		for i2 in range(a0 + 1, a1):
			var at := (i2 - a0) + (k2 - b0) * w
			var t := tops[at]
			if t < c.gy:
				continue
			var steep := absi(tops[at - 1] - t) + absi(tops[at + 1] - t) + absi(tops[at - w] - t) + absi(tops[at + w] - t) > 1
			if not steep:
				c.vol.set_voxel(i2, t, k2, gid[int(c.h(i2, k2, 33) * gid.size()) % gid.size()])


func sym_rock(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var r := _f(p, "r", 0.8) * Canvas.INV
	var hv := _f(p, "h", 0.7) * Canvas.INV
	var ci := c.vi(x)
	var ck := c.vk(z)
	c.blob("rubble", Vector3(ci, c.gy + hv * 0.35, ck), Vector3(r, hv, r * c.rrange(0.7, 1.0)), 0.35)
	c.take(x, z, r / Canvas.INV, r / Canvas.INV)


## A rock mass (a hillside the place is cut into): several blobs along its length, a crest of ground; terraced
## when worked (a quarry or cut face).
func sym_outcrop(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var w := _f(p, "w", 12.0) * Canvas.INV
	var d := _f(p, "d", 5.0) * Canvas.INV
	var hv := _f(p, "h", 4.0) * Canvas.INV
	var ci := c.vi(x)
	var ck := c.vk(z)
	var n := maxi(int(w / 20.0), 3)
	for s in n:
		var t := (float(s) + 0.5) / float(n) - 0.5
		var hh := hv * c.rrange(0.75, 1.1)
		var bi := ci + int(t * w)
		var bk := ck + int(c.rrange(-0.15, 0.15) * d)
		c.blob("rubble", Vector3(bi, c.gy - hh * 0.15, bk), Vector3(w / float(n) * 0.85, hh, d * 0.6), 0.35)
		if c.vol.get_voxel(bi, c.gy, bk) != 0 and hh > 16.0:
			c.vol.fill_blob(Vector3(bi, c.gy - hh * 0.15, bk - 4), Vector3(w / float(n) * 0.85 - 6.0, hh - 7.0, d * 0.6 - 6.0), PackedInt32Array([0]), 0.0, 1, false)
	if bool(p.get("terraced", false)):
		var steps := 3
		for s2 in steps:
			var ty := c.gy + int(hv * float(s2 + 1) / float(steps + 1))
			var front_k := ck + int(d * 0.6) - s2 * int(d * 0.3)
			c.clear(ci - int(w * 0.35), ty, front_k - int(d * 0.25), ci + int(w * 0.35), ty + int(hv), front_k + int(d))
	_skin(c, ci - int(w), ck - int(d), ci + int(w), ck + int(d), "ground")
	c.restand(ci - int(w), ck - int(d), ci + int(w), ck + int(d))
	c.take(x, z, w / Canvas.INV * 0.5, d / Canvas.INV * 0.6)


func sym_spoil(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var r := _f(p, "r", 1.5) * Canvas.INV
	var ci := c.vi(x)
	var ck := c.vk(z)
	c.blob("rubble", Vector3(ci, c.gy - 1, ck), Vector3(r, r * 0.55, r * 0.85), 0.45)
	c.blob("soil", Vector3(ci + 2, c.gy - 1, ck - 1), Vector3(r * 0.7, r * 0.45, r * 0.6), 0.4, true)
	c.take(x, z, r / Canvas.INV, r / Canvas.INV)


func sym_menhir(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var hv := c.vn(_f(p, "h", 2.2))
	var w := c.vn(_f(p, "w", 0.9))
	_standing(c, c.vi(x), c.vk(z), hv, w, c.state == "ruined" and c.r01() < 0.4)
	c.take(x, z, _f(p, "w", 0.9) * 0.6, _f(p, "w", 0.9) * 0.6)


## One standing stone, tapering and leaning a little; fallen: lying on its side.
func _standing(c: PoiCanvas, i: int, k: int, hv: int, w: int, fallen: bool) -> void:
	var y0 := c.ground_at(i, k)
	var dpt := maxi(w * 2 / 3, 2)
	if fallen:
		var dir := 1 if c.h(i, k, 7) < 0.5 else -1
		c.fill("stone", i - hv / 2, y0, k - w / 2, i + hv / 2, y0 + dpt - 1, k + w / 2)
		c.blob("moss", Vector3(i + dir * 2, y0 + dpt, k), Vector3(3, 1, 2), 0.5, true)
		return
	var lean := c.h(i, k, 11) - 0.5
	var y := y0
	var s := 0
	while y < y0 + hv:
		var t := float(y - y0) / float(hv)
		var ww := maxi(int(float(w) * (1.0 - 0.35 * t)), 2)
		var off := int(lean * t * 3.0)
		var ye := mini(y + 2, y0 + hv - 1)
		c.fill("stone", i - ww / 2 + off, y, k - dpt / 2, i + ww / 2 + off, ye, k + dpt / 2)
		y = ye + 1
		s += 1
	c.fill("moss", i - w / 2, y0, k - dpt / 2, i + w / 2, y0, k + dpt / 2)


func sym_ring_stones(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var r := _f(p, "r", 6.0) * Canvas.INV
	var n := int(p.get("n", 9))
	var hv := c.vn(_f(p, "h", 2.2))
	var w := c.vn(_f(p, "w", 0.9))
	var ci := c.vi(x)
	var ck := c.vk(z)
	var lintels := bool(p.get("lintels", false))
	var phase := c.r01() * TAU
	var prev := Vector2i(-1, -1)
	for s in n:
		var a := phase + float(s) * TAU / float(n)
		var si := ci + int(roundf(cos(a) * r))
		var sk := ck + int(roundf(sin(a) * r))
		var hh := hv if lintels else hv + int(c.rrange(-4.0, 4.0))
		var missing := c.state == "ruined" and c.r01() < 0.25
		if missing:
			c.blob("rubble", Vector3(si, c.gy, sk), Vector3(3, 2, 3), 0.4)
			prev = Vector2i(-1, -1)
			continue
		var fallen := c.state == "ruined" and c.r01() < 0.3
		_standing(c, si, sk, hh, w, fallen)
		if lintels and not fallen and s % 2 == 1 and prev.x >= 0:
			c.beam("stone", Vector3(prev.x, c.gy + hv, prev.y), Vector3(si, c.gy + hv, sk), 3)
		prev = Vector2i(si, sk) if not fallen else Vector2i(-1, -1)
	c.add_struct(ci - int(r) - 3, ck - int(r) - 3, ci + int(r) + 3, ck + int(r) + 3, c.gy, c.gy + hv + 3, 0.0)


func sym_stone_row(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var pairs := int(p.get("pairs", 4))
	var gap := _f(p, "gap", 2.8) * 0.5
	var sp := _f(p, "spacing", 3.0)
	var hv := c.vn(_f(p, "h", 2.0))
	for s in pairs:
		var zz := z + (float(s) - float(pairs - 1) * 0.5) * sp
		for side: float in [-1.0, 1.0]:
			var hh := maxi(hv - s * 2 + int(c.rrange(-3.0, 3.0)), 8)
			_standing(c, c.vi(x + side * gap), c.vk(zz), hh, c.vn(0.8), c.state == "ruined" and c.r01() < 0.3)
	c.take(x, z, gap + 0.6, sp * float(pairs) * 0.5)


func sym_dolmen(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var w := c.vn(_f(p, "w", 2.6))
	var hv := c.vn(_f(p, "h", 1.8))
	var ci := c.vi(x)
	var ck := c.vk(z)
	var y0 := c.ground_at(ci, ck)
	for s: int in [-1, 1]:
		c.courses("stone", ci + s * w / 2 - 2, y0, ck - 4, ci + s * w / 2 + 1, y0 + hv - 1, ck + 4)
	c.courses("stone", ci - 2, y0, ck - 6, ci + 2, y0 + hv - 1, ck - 4)
	if c.state != "ruined":
		c.fill("stone", ci - w / 2 - 3, y0 + hv, ck - 7, ci + w / 2 + 3, y0 + hv + 3, ck + 6)
		c.fill("stone", ci - w / 2 - 1, y0 + hv + 4, ck - 5, ci + w / 2, y0 + hv + 4, ck + 4)
	else:
		c.beam("stone", Vector3(ci - w / 2 - 3, y0 + hv, ck - 4), Vector3(ci + w / 2 + 4, y0, ck + 2), 4)
	c.fill("dark", ci - w / 2 + 2, y0, ck - 3, ci + w / 2 - 2, y0 + hv - 2, ck - 3)
	c.add_struct(ci - w / 2 - 4, ck - 8, ci + w / 2 + 4, ck + 8, y0, y0 + hv + 5, 0.0)
	c.take(x, z, float(w) / Canvas.INV * 0.5 + 0.6, 1.2)


func sym_altar(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var w := c.vn(_f(p, "w", 1.6))
	var ci := c.vi(x)
	var ck := c.vk(z)
	var y0 := c.ground_at(ci, ck)
	c.courses("stone", ci - w / 2, y0, ck - 3, ci - w / 2 + 2, y0 + 5, ck + 3)
	c.courses("stone", ci + w / 2 - 2, y0, ck - 3, ci + w / 2, y0 + 5, ck + 3)
	c.fill("stone", ci - w / 2 - 1, y0 + 6, ck - 4, ci + w / 2 + 1, y0 + 7, ck + 4)
	if c.state in ["occupied", "intact"]:
		c.fill("lamp", ci - 2, y0 + 8, ck, ci - 2, y0 + 9, ck)
		c.fill("lamp", ci + 2, y0 + 8, ck, ci + 2, y0 + 9, ck)
		c.light(c.at_m(ci, y0 + 10, ck), Color(1.0, 0.8, 0.5), 0.7, 5.0)
	if c.state in ["ruined", "occupied"] and c.gore != "off":
		c.fill("stain" if c.gore == "low" else "blood", ci - 2, y0 + 8, ck - 1, ci + 1, y0 + 8, ck + 2)
	c.take(x, z, float(w) / Canvas.INV * 0.5 + 0.3, 0.7)


# ------------------------------------------------------------------ shrines and graves

## A wayside shrine: a canopy over a figure, a niche in a wall, a cairn crowned with a carved post, or a stele.
func sym_shrine(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var style := String(p.get("style", "canopy"))
	var hv := c.vn(_f(p, "h", 2.6))
	var w := c.vn(_f(p, "w", 1.8))
	var ci := c.vi(x)
	var ck := c.vk(z)
	var y0 := c.ground_at(ci, ck)
	var top := y0 + hv
	match style:
		"canopy":
			c.courses("stone", ci - w / 2, y0, ck - w / 2, ci + w / 2, y0 + 2, ck + w / 2)
			for q: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
				c.fill("timber", ci + q.x * (w / 2) - (1 if q.x > 0 else 0), y0 + 3, ck + q.y * (w / 2) - (1 if q.y > 0 else 0), ci + q.x * (w / 2) + (0 if q.x > 0 else 1), y0 + hv, ck + q.y * (w / 2) + (0 if q.y > 0 else 1))
			_figure(c, ci, ck, y0 + 3, hv - 6)
			top = roof(c, ci - w / 2, ck - w / 2, ci + w / 2, ck + w / 2, y0 + hv + 1, "gable")
		"niche":
			c.courses("stone", ci - w / 2, y0, ck - 2, ci + w / 2, y0 + hv, ck + 2)
			c.clear(ci - 3, y0 + 6, ck + 0, ci + 3, y0 + hv - 5, ck + 2)
			_figure(c, ci, ck + 1, y0 + 6, hv - 13)
			c.fill("stone", ci - w / 2 - 1, y0 + hv + 1, ck - 3, ci + w / 2 + 1, y0 + hv + 2, ck + 3)
			for s: int in [-1, 1]:
				c.courses("stone", ci + s * (w / 2 + 2) - 3, y0, ck - 1, ci + s * (w / 2 + 2) + 3, y0 + hv / 2, ck + 1)
		"cairn":
			c.blob("rubble", Vector3(ci, y0, ck), Vector3(w * 0.5, hv * 0.45, w * 0.5), 0.35)
			c.fill("timber", ci - 1, y0, ck - 1, ci, y0 + hv + 6, ck)
			c.fill("timber", ci - 3, y0 + hv + 2, ck - 1, ci + 2, y0 + hv + 2, ck)
			if c.state != "ruined":
				c.fill("cloth", ci + 1, y0 + hv - 2, ck - 1, ci + 1, y0 + hv + 1, ck - 1)
				c.fill("cloth", ci - 2, y0 + hv - 3, ck, ci - 2, y0 + hv + 1, ck)
			top = y0 + hv + 7
		_:
			c.courses("stone", ci - w / 2 - 2, y0, ck - 3, ci + w / 2 + 2, y0 + 1, ck + 3)
			c.courses("stone", ci - w / 2, y0 + 2, ck - 1, ci + w / 2, y0 + hv, ck + 1)
			c.fill("stone", ci - w / 2 + 1, y0 + hv + 1, ck - 1, ci + w / 2 - 1, y0 + hv + 2, ck + 1)
			c.fill("gold" if c.state == "intact" else "dark", ci - 1, y0 + hv - 6, ck + 2, ci + 1, y0 + hv - 3, ck + 2)
	if c.state in ["intact", "occupied"]:
		c.fill("lamp", ci - 2, y0 + 3, ck + w / 2 + 1, ci - 2, y0 + 4, ck + w / 2 + 1)
		c.fill("lamp", ci + 2, y0 + 3, ck + w / 2 + 1, ci + 2, y0 + 4, ck + w / 2 + 1)
		c.fill("stone", ci - 3, y0, ck + w / 2 + 1, ci + 3, y0 + 2, ck + w / 2 + 2)
		c.light(c.at_m(ci, y0 + 6, ck + w / 2 + 2), Color(1.0, 0.82, 0.55), 0.8, 5.0)
	c.add_struct(ci - w / 2 - 3, ck - w / 2 - 3, ci + w / 2 + 3, ck + w / 2 + 3, y0, top, 0.9)
	c.hook("offering", c.at_m(ci, y0, ck + w / 2 + 3))
	c.take(x, z, float(w) / Canvas.INV * 0.5 + 0.6, float(w) / Canvas.INV * 0.5 + 0.6)


## A small carved figure (a saint, a god, an ancestor: the data's word, not this code's).
func _figure(c: PoiCanvas, i: int, k: int, y: int, hv: int) -> void:
	hv = maxi(hv, 6)
	var role := "stone2" if c.state != "intact" else "stone"
	c.fill(role, i - 1, y, k - 1, i + 1, y + hv - 4, k + 1)
	c.fill(role, i - 2, y + hv - 7, k - 1, i + 2, y + hv - 6, k)
	c.fill(role, i - 1, y + hv - 3, k - 1, i, y + hv - 1, k)


func sym_basin(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var r := _f(p, "r", 0.9) * Canvas.INV
	var ci := c.vi(x)
	var ck := c.vk(z)
	var y0 := c.ground_at(ci, ck)
	c.ring("stone", ci, ck, r, r - 2.0, y0, y0 + 3)
	c.disc("stone", ci, ck, r - 1.5, y0, y0, 1)
	if c.state != "ruined":
		c.disc("water", ci, ck, r - 2.0, y0 + 1, y0 + 2, 1)
	else:
		c.disc("moss", ci, ck, r - 2.0, y0 + 1, y0 + 1, 1)
	c.take(x, z, r / Canvas.INV + 0.2, r / Canvas.INV + 0.2)


func sym_well(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var ci := c.vi(x)
	var ck := c.vk(z)
	var y0 := c.ground_at(ci, ck)
	c.ring("stone", ci, ck, 6.5, 4.0, y0, y0 + 6)
	c.disc("dark", ci, ck, 4.0, y0, y0, 1)
	if c.state != "ruined":
		c.fill("timber", ci - 7, y0, ck - 1, ci - 6, y0 + 16, ck)
		c.fill("timber", ci + 6, y0, ck - 1, ci + 7, y0 + 16, ck)
		c.fill("timber", ci - 7, y0 + 15, ck - 1, ci + 7, y0 + 15, ck)
		roof(c, ci - 6, ck - 3, ci + 6, ck + 3, y0 + 17, "gable")
		c.fill("rope", ci, y0 + 9, ck, ci, y0 + 14, ck)
		c.fill("plank", ci - 1, y0 + 7, ck - 1, ci + 1, y0 + 8, ck + 1)
	c.add_struct(ci - 8, ck - 8, ci + 8, ck + 8, y0, y0 + 24, 0.8)
	c.take(x, z, 1.1, 1.1)


## One grave: a mound, a slab, a post or a cairn (the culture's: data picks the style); shrouded when gore is off.
func sym_grave(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	_grave(c, c.vi(x), c.vk(z), String(p.get("style", "mound")))
	c.take(x, z, 0.7, 1.1)


func _grave(c: PoiCanvas, i: int, k: int, style: String) -> void:
	var y0 := c.ground_at(i, k)
	var sunk := c.state in ["ruined", "abandoned"]
	if style != "cairn":
		var mh := 2 if not sunk else 1
		c.blob("soil" if c.state == "occupied" else "ground", Vector3(i, y0 - 1, k), Vector3(4, mh + 1, 7), 0.2)
	match style:
		"slab":
			var tilt := 2 if sunk and c.h(i, k, 3) < 0.6 else 0
			c.fill("stone", i - 3, y0, k - 9, i + 3, y0 + 8 - tilt, k - 8)
			if tilt > 0:
				c.fill("stone", i - 3, y0, k - 7, i + 3, y0 + 1, k - 4)
		"post":
			if sunk and c.h(i, k, 5) < 0.4:
				c.fill("timber", i - 1, y0, k - 9, i, y0 + 1, k - 3)
			else:
				c.fill("timber", i - 1, y0, k - 9, i, y0 + 9, k - 8)
				c.fill("timber", i - 3, y0 + 6, k - 9, i + 2, y0 + 6, k - 8)
		"cairn":
			c.blob("rubble", Vector3(i, y0 - 1, k), Vector3(4, 4 if not sunk else 2, 6), 0.4)
		_:
			c.fill("stone", i - 1, y0, k - 8, i, y0 + 4, k - 8)
	if c.state == "intact":
		c.fill("accent", i - 1, y0 + 2, k - 2, i, y0 + 2, k - 1)


func sym_grave_rows(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var rows := int(p.get("rows", 3))
	var cols := int(p.get("cols", 5))
	var dx := _f(p, "dx", 1.8)
	var dz := _f(p, "dz", 2.5)
	var style := String(p.get("style", "post"))
	for r in rows:
		for q in cols:
			var gx := x + (float(q) - float(cols - 1) * 0.5) * dx + c.rrange(-0.12, 0.12)
			var gz := z + (float(r) - float(rows - 1) * 0.5) * dz + c.rrange(-0.12, 0.12)
			if absf(gx) > c.half.x - 1.0 or absf(gz) > c.half.y - 1.2:
				continue
			_grave(c, c.vi(gx), c.vk(gz), style)
	c.take(x, z, float(cols) * dx * 0.5 + 0.4, float(rows) * dz * 0.5 + 0.4)
	c.hook("graves", Vector3(x, 0.0, z))


func sym_ring_markers(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var r := _f(p, "r", 7.0)
	var n := int(p.get("n", 10))
	for s in n:
		var a := float(s) * TAU / float(n)
		var gx := x + cos(a) * r
		var gz := z + sin(a) * r
		if absf(gx) > c.half.x - 0.8 or absf(gz) > c.half.y - 0.8:
			continue
		var i := c.vi(gx)
		var k := c.vk(gz)
		var y0 := c.ground_at(i, k)
		if String(p.get("style", "post")) == "slab":
			c.fill("stone", i - 2, y0, k - 1, i + 2, y0 + 7, k)
		elif not (c.state == "ruined" and c.r01() < 0.4):
			c.fill("timber", i - 1, y0, k - 1, i, y0 + 10, k)


# ------------------------------------------------------------------ war and death (content.gore)

## Weapons left where they fell: a blade upright in the turf, a spear aslant, a shield on its rim.
func sym_weapons(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	var role := "rust" if c.state in ["ruined", "abandoned"] else "iron"
	if PoiFine.on(c):                                            # a place of the country: carved, not laid in voxels
		var at := c.at_m(i, y0, k)
		var yaw := c.h(i, k, 51) * TAU
		match int(c.r01() * 3.0):
			0: PoiFine.put(c, "sword", at, PoiFine.stood(yaw, 0.2), {"metal": role})      # theme-lint: ok (a form of PoiFine)
			1: PoiFine.put(c, "spear", at, PoiFine.stood(yaw, 0.5), {"metal": role, "wood": "timber"})      # theme-lint: ok (a form of PoiFine)
			_: PoiFine.put(c, "round_shield", at + Vector3(0, 0.04, 0), PoiFine.stood(yaw, 0.1), {"metal": role, "solid": false})      # theme-lint: ok (a form of PoiFine)
		c.take(x, z, 0.5, 0.5)
		return
	match int(c.r01() * 3.0):
		0:
			c.fill(role, i, y0, k, i, y0 + 7, k)
			c.fill(role, i - 2, y0 + 7, k, i + 2, y0 + 7, k)
			c.fill("timber", i, y0 + 8, k, i, y0 + 9, k)
		1:
			c.beam("timber", Vector3(i, y0, k), Vector3(i + 7, y0 + 9, k + 3))
			c.fill(role, i + 7, y0 + 9, k + 3, i + 8, y0 + 11, k + 3)
		_:
			c.disc("cloth" if c.r01() < 0.5 else "plank", i, k, 3.2, y0, y0, 1)
			c.fill(role, i, y0 + 1, k, i, y0 + 1, k)
	c.take(x, z, 0.5, 0.5)


func sym_stakes(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var n := c.vn(_f(p, "len", 4.0)) / 6
	for s in n:
		var i := c.vi(x) + (s - n / 2) * 6
		var k := c.vk(z)
		if absi(i - c.cx) * 1.0 > (c.half.x - 0.5) * Canvas.INV:
			continue
		var y0 := c.ground_at(i, k)
		c.beam("timber", Vector3(i, y0, k - 4), Vector3(i, y0 + 9, k + 3))
		c.beam("timber", Vector3(i, y0, k + 4), Vector3(i, y0 + 9, k - 3))
	c.take(x, z, _f(p, "len", 4.0) * 0.5, 0.6)


func sym_banner(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var hv := c.vn(_f(p, "h", 3.0))
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	var fallen := c.state == "ruined" and c.r01() < 0.5
	if fallen:
		c.fill("timber", i - hv / 2, y0, k, i + hv / 2, y0, k)
		c.fill("cloth", i + hv / 2 - 6, y0, k + 1, i + hv / 2, y0, k + 4)
		return
	var torn := bool(p.get("torn", false)) or c.state in ["abandoned", "ruined"]
	if PoiFine.on(c):
		var h := float(hv) * PoiCanvas.S
		PoiFine.put(c, "banner", c.at_m(i, y0, k), Basis(Vector3.UP, (c.h(i, k, 52) - 0.5) * 0.7), {"h": h + 0.4, "w": 0.55 + h * 0.13, "drop": minf(h * 0.42, 2.0), "torn": 0.75 if torn else 0.12})
		c.take(x, z, 0.5, 0.5)
		return
	c.fill("timber", i, y0, k, i, y0 + hv, k)
	c.fill("timber", i, y0 + hv - 1, k, i + 6, y0 + hv - 1, k)
	for s in range(1, 7):
		var drop := 9 - (int(c.h(i + s, k, 9) * 5.0) if torn else 0)
		c.fill("cloth", i + s, y0 + hv - 1 - drop, k, i + s, y0 + hv - 2, k)
	c.take(x, z, 0.5, 0.5)


## Remains, as content.gore allows: off - a shroud-covered mound; low - dry bones and a skull; full - the same,
## blood dried dark round them.
func sym_bones(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	if c.gore == "off":
		c.blob("canvas", Vector3(i, y0 - 1, k), Vector3(3, 2, 5), 0.2)
		c.take(x, z, 0.4, 0.6)
		return
	if PoiFine.on(c):
		PoiFine.put(c, "bones", c.at_m(i, y0, k), Basis(Vector3.UP, c.h(i, k, 53) * TAU), {"solid": false})
		if c.gore == "full":
			c.fill("stain", i + 2, y0, k + 1, i + 5, y0, k + 4)
		c.take(x, z, 0.5, 0.8)
		return
	c.fill("bone", i - 1, y0, k - 4, i, y0, k + 3)
	for s: int in [-3, -1, 1]:
		c.fill("bone", i - 3, y0, k + s, i + 2, y0, k + s)
	c.fill("bone", i - 1, y0, k + 5, i + 1, y0 + 2, k + 7)
	c.fill("dark", i - 1, y0 + 1, k + 7, i - 1, y0 + 1, k + 7)
	if c.gore == "full":
		c.fill("blood", i - 4, y0, k - 5, i + 3, y0, k - 2)
		c.fill("stain", i + 2, y0, k + 1, i + 5, y0, k + 4)
	c.take(x, z, 0.5, 0.8)


## A kill: off - a folded pelt; low - a picked carcass (bones and hide); full - a fresh one, red.
func sym_carcass(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	if c.gore == "off":
		c.fill("hide", i - 4, y0, k - 3, i + 4, y0 + 1, k + 3)
		c.take(x, z, 0.6, 0.5)
		return
	if c.gore == "low":
		c.fill("hide", i - 6, y0, k - 3, i + 2, y0, k + 3)
		for s in range(-4, 3, 2):
			c.fill("bone", i + s, y0 + 1, k - 2, i + s, y0 + 3, k + 2)
		c.fill("bone", i + 3, y0, k - 1, i + 6, y0 + 2, k + 1)
	else:
		c.blob("flesh", Vector3(i, y0, k), Vector3(6, 3, 3.5), 0.25)
		c.fill("hide", i - 6, y0 + 2, k - 2, i + 2, y0 + 3, k + 2)
		c.fill("blood", i - 7, y0, k - 5, i + 6, y0, k + 5)
		c.fill("bone", i + 6, y0 + 1, k - 1, i + 8, y0 + 3, k + 1)
	c.take(x, z, 0.9, 0.6)


## A gibbet by the way: a post, an arm, an iron cage; what hangs in it follows content.gore (empty when off).
func sym_gibbet(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	c.fill("timber", i, y0, k, i + 1, y0 + 26, k + 1)
	c.fill("timber", i, y0 + 24, k, i + 10, y0 + 25, k + 1)
	c.beam("timber", Vector3(i + 1, y0 + 18, k), Vector3(i + 6, y0 + 24, k))
	c.fill("rope", i + 9, y0 + 19, k, i + 9, y0 + 23, k)
	var cy := y0 + 9
	for q: Vector2i in [Vector2i(6, -2), Vector2i(12, -2), Vector2i(6, 3), Vector2i(12, 3)]:
		c.fill("iron", i + q.x, cy, k + q.y, i + q.x, cy + 9, k + q.y)
	c.fill("iron", i + 6, cy + 10, k - 2, i + 12, cy + 10, k + 3)
	c.fill("iron", i + 6, cy, k - 2, i + 12, cy, k + 3)
	c.fill("iron", i + 9, cy + 11, k, i + 9, cy + 18, k)
	if c.gore != "off" and c.state != "intact":
		c.fill("bone", i + 8, cy + 1, k, i + 10, cy + 6, k + 1)
		c.fill("bone", i + 8, cy + 7, k, i + 10, cy + 8, k + 1)
		if c.gore == "full":
			c.fill("cloth", i + 8, cy + 3, k, i + 10, cy + 6, k + 1)
	c.take(x, z, 1.0, 0.6)


func sym_deadtree(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var hv := _f(p, "h", 4.0) * Canvas.INV
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := float(c.ground_at(i, k))
	var top := Vector3(i + c.rrange(-4.0, 4.0), y0 + hv, k + c.rrange(-4.0, 4.0))
	c.taper("deadwood", Vector3(i, y0 - 2, k), top, 3.0, 1.0)
	for b in c.rint(2, 4):
		var t := c.rrange(0.45, 0.85)
		var from := Vector3(i, y0, k).lerp(top, t)
		var a := c.rrange(0.0, TAU)
		var ln := hv * c.rrange(0.2, 0.4)
		c.taper("deadwood", from, from + Vector3(cos(a) * ln, ln * 0.6, sin(a) * ln), 1.4, 0.6)
	c.take(x, z, 0.8, 0.8)


# ------------------------------------------------------------------ camp and work

## A fire ring: stones round, logs; burning (embers, a flame, a light) when the place is lived in, ash when not.
func sym_fire(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var r := _f(p, "r", 0.55) * Canvas.INV
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	var n := 8
	for s in n:
		var a := float(s) * TAU / float(n)
		var si := i + int(roundf(cos(a) * r))
		var sk := k + int(roundf(sin(a) * r))
		c.fill("stone", si - 1, y0, sk - 1, si + 1, y0 + 1, sk + 1)
	c.disc("ash", i, k, r - 1.5, y0, y0, 1)
	if _lit(c):
		c.beam("timber", Vector3(i - 3, y0 + 1, k - 1), Vector3(i + 3, y0 + 1, k + 1))
		c.beam("timber", Vector3(i - 1, y0 + 1, k + 3), Vector3(i + 1, y0 + 1, k - 3))
		c.fill("ember", i - 1, y0 + 1, k - 1, i + 1, y0 + 1, k + 1)
		c.flame(c.at_m(i, y0 + 2, k), 1.0)
		c.light(c.at_m(i, y0 + 6, k), Color(1.0, 0.6, 0.28), 1.8, 9.0)
		c.hook("campfire", c.at_m(i, y0, k))
	else:
		c.fill("char", i - 2, y0 + 1, k, i + 2, y0 + 1, k)
	c.take(x, z, r / Canvas.INV + 0.5, r / Canvas.INV + 0.5)


func sym_bedroll(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	var along_x := (rot & 1) == 1
	var a := 3 if along_x else 6
	var b := 6 if along_x else 3
	c.fill("cloth", i - a, y0, k - b, i + a, y0, k + b)
	c.fill("hide", i - (a if not along_x else 2), y0 + 1, k - (2 if not along_x else b), i + (a if not along_x else 2), y0 + 1, k + (2 if not along_x else b))
	c.take(x, z, 0.5, 0.8)


func sym_bench(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	c.fill("timber", i - 7, y0, k - 1, i - 6, y0 + 3, k + 1)
	c.fill("timber", i + 6, y0, k - 1, i + 7, y0 + 3, k + 1)
	c.fill("plank", i - 8, y0 + 4, k - 2, i + 8, y0 + 4, k + 2)
	c.take(x, z, 1.1, 0.4)


func sym_flowers(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	if c.state == "ruined":
		return
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	for s in 5:
		var fi := i + c.rint(-3, 3)
		var fk := k + c.rint(-3, 3)
		c.fill("leaf", fi, y0, fk, fi, y0 + 1, fk)
		c.fill("accent", fi, y0 + 2, fk, fi, y0 + 2, fk)
	c.take(x, z, 0.5, 0.5)


func sym_logpile(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var ln := _f(p, "len", 2.5) * Canvas.INV
	var rows := int(p.get("rows", 3))
	var along_x := (rot & 1) == 0
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := float(c.ground_at(i, k))
	var lr := 1.6
	for r in rows:
		var n := rows - r + 1
		for s in n:
			var off := (float(s) - float(n - 1) * 0.5) * lr * 2.0
			var yy := y0 + lr + float(r) * lr * 1.75
			var a := Vector3(i - ln * 0.5, yy, k + off) if along_x else Vector3(i + off, yy, k - ln * 0.5)
			var b := Vector3(i + ln * 0.5, yy, k + off) if along_x else Vector3(i + off, yy, k + ln * 0.5)
			var role := "bark" if c.state != "ruined" else "deadwood"
			c.taper(role, a, b, lr, lr)
	var hw := ln / Canvas.INV * 0.5 + 0.3
	var hd := float(rows + 1) * lr / Canvas.INV + 0.3
	c.take(x, z, hw if along_x else hd, hd if along_x else hw)


func sym_stumps(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	var r := c.rrange(1.8, 3.2)
	c.disc("bark", i, k, r, y0, y0 + c.rint(2, 5), 1)
	var t := c.vol.get_column_top(i, k)
	c.disc("plank", i, k, r - 1.0, t, t, 1)
	if c.r01() < 0.4:
		c.fill("iron", i, t + 1, k, i, t + 3, k)
		c.fill("timber", i, t + 4, k, i + 4, t + 4, k)
	c.take(x, z, 0.4, 0.4)


func sym_sawhorse(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	for s: int in [-5, 5]:
		c.beam("timber", Vector3(i + s, y0, k - 3), Vector3(i + s, y0 + 6, k + 2))
		c.beam("timber", Vector3(i + s, y0, k + 3), Vector3(i + s, y0 + 6, k - 2))
	c.taper("bark", Vector3(i - 9, y0 + 7, k), Vector3(i + 9, y0 + 7, k), 1.5, 1.4)
	c.take(x, z, 1.2, 0.6)


func sym_plankstack(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	c.fill("timber", i - 10, y0, k - 4, i - 9, y0, k + 4)
	c.fill("timber", i + 9, y0, k - 4, i + 10, y0, k + 4)
	c.bands("plank", i - 12, y0 + 1, k - 4, i + 12, y0 + c.rint(3, 6), k + 4, 1)
	c.take(x, z, 1.6, 0.6)


func sym_sawpit(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var ln := c.vn(_f(p, "len", 4.0))
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	# The trestle over the pit, a log on it, a frame saw standing in it.
	for s: int in [-ln / 2, ln / 2]:
		c.fill("timber", i + s - 1, y0, k - 6, i + s, y0 + 10, k - 5)
		c.fill("timber", i + s - 1, y0, k + 5, i + s, y0 + 10, k + 6)
		c.fill("timber", i + s - 1, y0 + 10, k - 6, i + s, y0 + 11, k + 6)
	c.fill("timber", i - ln / 2, y0 + 11, k - 6, i + ln / 2, y0 + 11, k - 5)
	c.fill("timber", i - ln / 2, y0 + 11, k + 5, i + ln / 2, y0 + 11, k + 6)
	c.taper("bark", Vector3(i - ln / 2 - 4, y0 + 14, k), Vector3(i + ln / 2 + 4, y0 + 14, k), 2.4, 2.2)
	c.fill("dark", i - ln / 2 + 2, y0, k - 4, i + ln / 2 - 2, y0, k + 4)
	if c.state != "ruined":
		c.fill("iron", i + 2, y0 + 1, k, i + 2, y0 + 20, k)
		c.fill("timber", i + 1, y0 + 20, k - 2, i + 3, y0 + 20, k + 2)
	c.add_struct(i - ln / 2 - 2, k - 7, i + ln / 2 + 2, k + 7, y0, y0 + 20, 0.5)
	c.take(x, z, float(ln) / Canvas.INV * 0.5 + 0.8, 1.0)


## A charcoal clamp: a dome of turf over stacked wood; smoking with ember vents while it burns (occupied).
func sym_clamp(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var r := _f(p, "r", 2.4) * Canvas.INV
	var hv := _f(p, "h", 1.6) * Canvas.INV
	var i := c.vi(x)
	var k := c.vk(z)
	if c.state in ["ruined", "abandoned"] and c.r01() < 0.6:
		c.blob("char", Vector3(i, c.gy - 1, k), Vector3(r, hv * 0.35, r), 0.3)
		c.blob("ash", Vector3(i + 3, c.gy - 1, k - 2), Vector3(r * 0.6, hv * 0.25, r * 0.6), 0.3, true)
		c.take(x, z, r / Canvas.INV, r / Canvas.INV)
		return
	c.blob("soil", Vector3(i, c.gy - 1, k), Vector3(r, hv, r), 0.12)
	_skin(c, i - int(r) - 1, k - int(r) - 1, i + int(r) + 1, k + int(r) + 1, "ground")
	c.fill("char", i - 1, c.gy + int(hv) - 2, k - 1, i + 1, c.gy + int(hv), k + 1)
	if _lit(c):
		for s in 3:
			var a := float(s) * 2.1
			var vi2 := i + int(cos(a) * r * 0.6)
			var vk2 := k + int(sin(a) * r * 0.6)
			var t := c.vol.get_column_top(vi2, vk2)
			c.fill("ember", vi2, t, vk2, vi2, t, vk2)
		c.light(c.at_m(i, c.gy + int(hv) + 2, k), Color(1.0, 0.45, 0.2), 1.0, 6.0)
	c.restand(i - int(r) - 1, k - int(r) - 1, i + int(r) + 1, k + int(r) + 1)
	c.take(x, z, r / Canvas.INV + 0.3, r / Canvas.INV + 0.3)


func sym_crates(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var n := int(p.get("n", 2))
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	for s in n:
		var ci := i + (s % 2) * 5 - 2
		var ck := k + (s / 2 % 2) * 5 - 2
		var y := y0 + (4 if s >= 4 else 0)
		if c.state == "ruined" and c.r01() < 0.5:
			c.fill("plank", ci - 2, y, ck - 2, ci + 2, y, ck + 2)
			continue
		c.fill("plank", ci - 2, y, ck - 2, ci + 2, y + 3, ck + 2)
		c.fill("timber", ci - 2, y + 1, ck - 2, ci + 2, y + 1, ck - 2)
	if c.state in ["occupied", "intact"]:
		c.hook("loot", c.at_m(i, y0, k))
	c.take(x, z, 0.8, 0.8)


func sym_barrels(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var n := int(p.get("n", 2))
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	for s in n:
		var bi := i + s * 5 - n * 2
		if PoiFine.on(c):
			var down := c.r01() < 0.3
			var at := c.at_m(bi, y0, k) + Vector3((c.h(bi, 1, 54) - 0.5) * 0.08, 0.0, (c.h(bi, 2, 54) - 0.5) * 0.3)
			PoiFine.put(c, "barrel", at + (Vector3(0, 0.29, -0.43) if down else Vector3.ZERO), Basis(Vector3.RIGHT, PI * 0.5) if down else Basis(Vector3.UP, c.h(bi, 3, 54) * TAU), {"h": 0.78 + 0.14 * c.h(bi, 4, 54)})
			continue
		if c.r01() < 0.4:
			c.taper("plank", Vector3(bi, y0 + 2, k - 3), Vector3(bi, y0 + 2, k + 3), 2.3, 2.3)
			c.fill("iron", bi - 2, y0, k - 2, bi + 2, y0 + 4, k - 2)
		else:
			c.disc("plank", bi, k, 2.3, y0, y0 + 6, 2)
			c.ring("iron", bi, k, 2.5, 1.8, y0 + 1, y0 + 1)
			c.ring("iron", bi, k, 2.5, 1.8, y0 + 5, y0 + 5)
	c.take(x, z, 0.8, 0.6)


func sym_cart(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	var broken := bool(p.get("broken", false)) or c.state == "ruined"
	var tilt := 3 if broken else 0
	c.bands("plank", i - 10, y0 + 5 - tilt, k - 5, i + 10, y0 + 6, k + 5, 1)
	c.fill("plank", i - 10, y0 + 7, k - 5, i + 10, y0 + 9, k - 5)
	c.fill("plank", i - 10, y0 + 7, k + 5, i + 10, y0 + 9, k + 5)
	c.fill("plank", i + 10, y0 + 7, k - 5, i + 10, y0 + 9, k + 5)
	for s: int in [-1, 1]:
		if PoiFine.on(c):
			if broken and s == 1:
				PoiFine.put(c, "wheel", c.at_m(i - 3, y0, k + 9) + Vector3(0, 0.08, 0), PoiFine.stood(1.0, PI * 0.5 - 0.05), {"r": 0.55, "gone": 3, "solid": false})
			else:
				PoiFine.put(c, "wheel", c.at_m(i - 3, y0, k + s * 6) + Vector3(0, 0.55, 0), Basis(Vector3.BACK, c.h(i, s + 3, 55)), {"r": 0.55})
			continue
		if broken and s == 1:
			c.disc("plank", i - 3, k + 8, 3.0, y0, y0, 1)
			continue
		for t in 7:
			var a := float(t) * TAU / 7.0
			c.fill("timber", i - 3 + int(cos(a) * 4.0), y0 + 4 + int(sin(a) * 4.0), k + s * 6, i - 3 + int(cos(a) * 4.0), y0 + 4 + int(sin(a) * 4.0), k + s * 6)
		c.fill("timber", i - 3, y0, k + s * 6, i - 3, y0 + 8, k + s * 6)
	if broken:
		c.fill("timber", i - 10, y0, k - 5, i - 9, y0 + 5, k + 5)
	c.beam("timber", Vector3(i + 10, y0 + 5, k - 2), Vector3(i + 20, y0 + (0 if broken else 4), k - 2))
	c.beam("timber", Vector3(i + 10, y0 + 5, k + 2), Vector3(i + 20, y0 + (0 if broken else 4), k + 2))
	if bool(p.get("ore", false)):
		c.blob("rubble", Vector3(i, y0 + 9, k), Vector3(8, 3, 4), 0.4, true)
	else:
		c.fill("canvas", i - 8, y0 + 7, k - 4, i + 2, y0 + 8, k + 4)
	c.take(x, z, 2.8, 1.1)


func sym_barricade(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var ln := _f(p, "len", 5.0)
	var n := int(ln / 1.2)
	for s in n:
		var bx := x + (float(s) - float(n - 1) * 0.5) * 1.2
		if absf(bx) > c.half.x - 0.8:
			continue
		var i := c.vi(bx)
		var k := c.vk(z)
		var y0 := c.ground_at(i, k)
		if s % 3 == 1:
			c.fill("plank", i - 4, y0, k - 3, i + 4, y0 + 6, k + 3)
		else:
			c.beam("timber", Vector3(i - 3, y0, k - 3), Vector3(i + 3, y0 + 10, k + 4), 2)
			c.beam("timber", Vector3(i + 3, y0, k - 3), Vector3(i - 3, y0 + 10, k + 4), 2)
	c.take(x, z, ln * 0.5, 0.7)


func sym_drying_rack(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	c.fill("timber", i - 8, y0, k, i - 7, y0 + 13, k)
	c.fill("timber", i + 7, y0, k, i + 8, y0 + 13, k)
	c.fill("timber", i - 8, y0 + 13, k, i + 8, y0 + 13, k)
	if c.state != "ruined":
		for s: int in [-5, 0, 5]:
			if c.r01() < 0.75:
				c.fill("hide", i + s - 2, y0 + 5 + c.rint(0, 2), k, i + s + 2, y0 + 12, k)
	c.take(x, z, 1.2, 0.5)


func sym_kennel(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	c.bands("plank", i - 8, y0, k - 6, i + 8, y0 + 7, k + 6, 2)
	c.clear(i - 7, y0, k - 5, i + 7, y0 + 7, k + 5)
	c.clear(i - 2, y0 + 1, k + 6, i + 2, y0 + 5, k + 6)
	roof(c, i - 8, k - 6, i + 8, k + 6, y0 + 8, "gable")
	var y := y0
	for s in range(-12, 13, 4):
		c.fill("timber", i + s, y, k + 10, i + s, y + 6, k + 10)
	c.fill("timber", i - 12, y + 5, k + 10, i + 12, y + 5, k + 10)
	c.add_struct(i - 9, k - 7, i + 9, k + 7, y0, y0 + 16, 0.6)
	c.take(x, z, 1.6, 1.5)


func sym_haystack(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var r := _f(p, "r", 1.3) * Canvas.INV
	var hv := _f(p, "h", 1.8) * Canvas.INV
	var i := c.vi(x)
	var k := c.vk(z)
	if c.state == "ruined":
		c.blob("char", Vector3(i, c.gy - 1, k), Vector3(r, 3, r), 0.4)
	else:
		c.cone("straw" if c.state != "abandoned" else "deadwood", i, k, c.gy, int(hv), r, 1.5)
		c.fill("timber", i, c.gy + int(hv) - 1, k, i, c.gy + int(hv) + 3, k)
	c.take(x, z, r / Canvas.INV + 0.3, r / Canvas.INV + 0.3)


## A field in rows: furrows and the crop in them; weeds when abandoned, bare and black when ruined.
func sym_field(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var w := c.vn(_f(p, "w", 6.0))
	var d := c.vn(_f(p, "d", 5.0))
	var i0 := c.vi(x) - w / 2
	var k0 := c.vk(z) - d / 2
	var row := 0
	var k := k0
	while k < k0 + d:
		c.fill("soil", i0, c.gy, k, i0 + w - 1, c.gy, k + 1)
		var crop := "crop"
		if c.state == "abandoned":
			crop = "moss" if row % 2 == 0 else "crop"
		elif c.state == "ruined":
			crop = "char"
		var i := i0 + 1
		while i < i0 + w - 1:
			if c.state == "ruined":
				if c.h(i, k, 5) < 0.2:
					c.fill("char", i, c.gy + 1, k, i, c.gy + 1, k)
			elif c.h(i, k, 7) < (0.85 if c.state != "abandoned" else 0.5):
				var hh := 2 + int(c.h(i, k, 8) * 3.0)
				c.fill(crop, i, c.gy + 1, k, i, c.gy + hh, k)
			i += 2
		k += 4
		row += 1
	c.take(x, z, float(w) / Canvas.INV * 0.5, float(d) / Canvas.INV * 0.5)


func sym_scarecrow(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	c.fill("timber", i, y0, k, i, y0 + 16, k)
	c.fill("timber", i - 6, y0 + 12, k, i + 6, y0 + 12, k)
	c.fill("cloth", i - 2, y0 + 8, k - 1, i + 2, y0 + 13, k + 1)
	c.fill("straw", i - 1, y0 + 14, k - 1, i + 1, y0 + 16, k + 1)
	if c.state != "ruined":
		c.fill("canvas", i - 2, y0 + 17, k - 2, i + 2, y0 + 17, k + 2)


func sym_garden(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var w := c.vn(_f(p, "w", 2.8))
	var d := c.vn(_f(p, "d", 2.2))
	var i0 := c.vi(x) - w / 2
	var k0 := c.vk(z) - d / 2
	c.fill("timber", i0, c.gy, k0, i0 + w, c.gy + 2, k0 + d)
	c.fill("soil", i0 + 1, c.gy, k0 + 1, i0 + w - 1, c.gy + 2, k0 + d - 1)
	var k := k0 + 2
	while k < k0 + d - 1:
		var i := i0 + 2
		while i < i0 + w - 1:
			if c.state == "ruined":
				if c.h(i, k, 4) < 0.3:
					c.fill("moss", i, c.gy + 3, k, i, c.gy + 3, k)
			else:
				var role := "leaf" if c.h(i, k, 2) < 0.7 else "accent"
				c.fill(role, i, c.gy + 3, k, i, c.gy + 3 + c.rint(1, 3), k)
			i += 3
		k += 3
	c.take(x, z, float(w) / Canvas.INV * 0.5 + 0.2, float(d) / Canvas.INV * 0.5 + 0.2)


# ------------------------------------------------------------------ mines

## A mine's mouth: a tunnel cut into the rock in front of it, framed by timber sets; boarded when abandoned,
## half choked with fallen rock when ruined.
func sym_adit(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var w := c.vn(_f(p, "w", 2.0))
	var hv := c.vn(_f(p, "h", 2.4))
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.gy
	# Cut the tunnel back into whatever rock stands behind.
	c.clear(i - w / 2, y0, k - 40, i + w / 2, y0 + hv, k + 2)
	c.fill("dark", i - w / 2, y0, k - 41, i + w / 2, y0 + hv, k - 41)
	for s: int in [0, -8, -16]:
		c.fill("timber", i - w / 2 - 2, y0, k + s, i - w / 2 - 1, y0 + hv, k + s + 1)
		c.fill("timber", i + w / 2 + 1, y0, k + s, i + w / 2 + 2, y0 + hv, k + s + 1)
		c.fill("timber", i - w / 2 - 2, y0 + hv + 1, k + s, i + w / 2 + 2, y0 + hv + 2, k + s + 1)
	c.fill("timber", i - w / 2 - 3, y0 + hv + 3, k + 1, i + w / 2 + 3, y0 + hv + 4, k + 2)
	match c.state:
		"abandoned":
			for b in 3:
				var by := y0 + 3 + b * 5
				c.beam("plank", Vector3(i - w / 2, by, k + 2), Vector3(i + w / 2, by + 2, k + 2), 1)
		"ruined":
			c.blob("rubble", Vector3(i, y0, k - 2), Vector3(w * 0.7, hv * 0.6, 8), 0.4)
		"occupied":
			c.fill("lamp", i + w / 2 + 3, y0 + hv - 3, k + 2, i + w / 2 + 3, y0 + hv - 2, k + 2)
			c.light(c.at_m(i + w / 2 + 3, y0 + hv - 2, k + 3), Color(1.0, 0.75, 0.45), 1.0, 6.0)
	c.hook("entrance", c.at_m(i, y0, k + 3))
	c.add_struct(i - w / 2 - 3, k - 2, i + w / 2 + 3, k + 3, y0, y0 + hv + 4, 0.4)
	c.take(x, z, float(w) / Canvas.INV * 0.5 + 0.6, 0.6)


func sym_rails(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var ln := c.vn(_f(p, "len", 6.0))
	var i := c.vi(x)
	var k := c.vk(z)
	var s := -ln / 2
	while s <= ln / 2:
		var kk := k + s
		if c.state != "ruined" or c.h(i, kk, 3) < 0.6:
			c.fill("timber", i - 5, c.gy, kk, i + 5, c.gy, kk + 1)
		s += 4
	if c.state != "ruined":
		c.fill("iron", i - 3, c.gy + 1, k - ln / 2, i - 3, c.gy + 1, k + ln / 2)
		c.fill("iron", i + 3, c.gy + 1, k - ln / 2, i + 3, c.gy + 1, k + ln / 2)


func sym_headframe(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var hv := c.vn(_f(p, "h", 5.0))
	var w := c.vn(_f(p, "w", 2.8))
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.gy
	c.ring("stone", i, k, float(w) * 0.5 + 2.0, float(w) * 0.5 - 1.0, y0, y0 + 4, 4)
	c.fill("dark", i - w / 2 + 1, y0, k - w / 2 + 1, i + w / 2 - 1, y0, k + w / 2 - 1)
	for s: int in [-1, 1]:
		c.beam("timber", Vector3(i + s * (w / 2 + 4), y0, k - w / 2), Vector3(i + s * 2, y0 + hv, k), 2)
		c.beam("timber", Vector3(i + s * (w / 2 + 4), y0, k + w / 2), Vector3(i + s * 2, y0 + hv, k), 2)
	c.fill("timber", i - 3, y0 + hv, k - 1, i + 3, y0 + hv + 1, k + 1)
	if c.state != "ruined":
		for t in 10:
			var a := float(t) * TAU / 10.0
			c.fill("iron", i, y0 + hv + 6 + int(sin(a) * 5.0), k + int(cos(a) * 5.0), i, y0 + hv + 6 + int(sin(a) * 5.0), k + int(cos(a) * 5.0))
		c.fill("timber", i, y0 + hv + 2, k, i, y0 + hv + 6, k)
		c.fill("rope", i, y0 + 5, k + 4, i, y0 + hv + 6, k + 4)
	c.hook("entrance", c.at_m(i, y0, k))
	c.add_struct(i - w / 2 - 5, k - w / 2 - 1, i + w / 2 + 5, k + w / 2 + 1, y0, y0 + hv + 12, 0.6)
	c.take(x, z, float(w) / Canvas.INV * 0.5 + 0.8, float(w) / Canvas.INV * 0.5 + 0.4)


func sym_ladder_up(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var hv := c.vn(_f(p, "h", 3.5))
	# Lean it on the rock face behind: walk back to it.
	var kk := k
	while kk > k - 30 and c.vol.get_voxel(i, c.gy + 4, kk - 1) == 0:
		kk -= 1
	for s: int in [-2, 2]:
		c.beam("timber", Vector3(i + s, c.gy, kk + 5), Vector3(i + s, c.gy + hv, kk), 1)
	var y := c.gy + 2
	while y < c.gy + hv - 1:
		var t := float(y - c.gy) / float(hv)
		var rk := kk + int(5.0 * (1.0 - t))
		c.fill("timber", i - 2, y, rk, i + 2, y, rk)
		y += 3


# ------------------------------------------------------------------ ships

## A ship's hull on the shore: keel along the place's length, ribs and strakes, a deck, a broken mast; heeled over
## (`heel` degrees), split amidships, staved in when ruined.
func sym_hull(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var ln := _f(p, "len", 15.0) * Canvas.INV
	var beam_w := _f(p, "beam", 4.0) * Canvas.INV
	var depth := _f(p, "depth", 2.2) * Canvas.INV
	var heel := deg_to_rad(_f(p, "heel", 20.0))
	var split := bool(p.get("split", false))
	var ci := c.vi(x)
	var ck := c.vk(z)
	var y0 := float(c.gy) - 2.0
	var cs := cos(heel)
	var sn := sin(heel)
	var side := 1.0 if c.r01() < 0.5 else -1.0
	var n := int(ln)
	var gap0 := int(ln * c.rrange(0.38, 0.5))
	var gap1 := gap0 + int(ln * 0.08)
	var staved := c.state == "ruined"
	for t in n:
		if split and t >= gap0 and t <= gap1:
			continue
		var u := (float(t) / ln) * 2.0 - 1.0       # -1 stern .. 1 bow
		var bow := clampf(1.0 - pow(absf(u), 2.4), 0.05, 1.0)
		var hw := beam_w * 0.5 * sqrt(bow)
		var hd := depth * (0.75 + 0.25 * bow) + (absf(u) * 4.0 if u > 0.6 else 0.0)
		var kk := ck + int(roundf(u * ln * 0.5))
		var rib := (t % 6) == 0
		var steps := int(hw) + 1
		# The shell: a section curve from gunwale to gunwale, joined point to point (no gaps however it heels); two
		# voxels thick at the ribs; staved planks gone in patches.
		var prev := Vector3.INF
		for s in range(-steps, steps + 1):
			var fx := float(s) / float(maxi(steps, 1))
			var hull_y := hd * (1.0 - sqrt(maxf(1.0 - fx * fx, 0.0)))
			var lx := float(s)
			var ly := hull_y + 1.0
			var pt := Vector3(ci + lx * cs - ly * sn * side, y0 + lx * sn * side + ly * cs, kk)
			if prev != Vector3.INF:
				var gone := staved and not rib and c.h(int(pt.x) / 3, kk / 3, 17) < 0.3
				if not gone:
					c.beam("timber" if rib else "plank", prev, pt, 2 if rib else 1)
			prev = pt
		# The gunwale and, every other frame, the deck.
		if not staved or rib:
			for s2 in range(-steps, steps + 1):
				var ly2 := hd
				var rx2 := float(s2) * cs - ly2 * sn * side
				var ry2 := float(s2) * sn * side + ly2 * cs
				if absi(s2) == steps or (t % 2 == 0 and not staved):
					c.fill("plank", ci + int(roundf(rx2)), int(roundf(y0 + ry2)), kk, ci + int(roundf(rx2)), int(roundf(y0 + ry2)), kk)
	# Keel along the bottom; the mast, broken, lying or leaning.
	c.fill("timber", ci, int(y0), ck - int(ln * 0.5), ci + 1, int(y0) + 1, ck + int(ln * 0.5))
	if bool(p.get("mast", true)):
		var mk := ck + int(ln * 0.05)
		var mlen := depth * (2.2 if c.state == "intact" else 1.4)
		var base := Vector3(ci, y0 + depth * cs, mk)
		var tip := base + Vector3(-sn * side * mlen, cs * mlen, 0.0)
		c.taper("timber", base - Vector3(0, depth * 0.8, 0), tip, 1.6, 1.2)
		if c.state != "intact":
			var fall := Vector3(ci + side * c.rrange(10.0, 18.0), c.gy, mk + c.rrange(-20.0, 20.0))
			c.taper("timber", Vector3(ci + side * 4.0, c.gy, mk), fall, 1.4, 1.0)
		else:
			c.fill("canvas", int(tip.x) - 1, int(tip.y) - 12, mk - 8, int(tip.x), int(tip.y) - 2, mk - 1)
	# Stem and stern posts rising past the gunwale.
	for e: float in [-1.0, 1.0]:
		var ek := float(ck) + e * ln * 0.5
		var top := Vector3(ci - sn * side * depth * 1.4, y0 + cs * depth * 1.4, ek + e * 4.0)
		c.taper("timber", Vector3(ci, y0, ek), top, 1.4, 1.0)
	# Sand banked against the low side, outside the hull.
	c.blob("sand", Vector3(ci + side * beam_w * 0.75, c.gy - 1, ck), Vector3(beam_w * 0.45, 4, ln * 0.4), 0.3, true)
	c.hook("hold", c.at_m(ci, c.gy, ck))
	c.add_struct(ci - int(beam_w), ck - int(ln * 0.5), ci + int(beam_w), ck + int(ln * 0.5), c.gy - 2, c.gy + int(depth) + 4, 0.0)
	c.take(x, z, beam_w / Canvas.INV * 0.8, ln / Canvas.INV * 0.5)


## A shelter made of an upturned boat's half on two posts (a beachcomber's, a survivor's).
func sym_hull_shelter(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var ln := c.vn(_f(p, "len", 4.5))
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.gy
	for t in range(-ln / 2, ln / 2 + 1):
		var u := float(t) / float(ln / 2)
		var hw := int(12.0 * sqrt(clampf(1.0 - u * u * 0.6, 0.1, 1.0)))
		for s in range(-hw, hw + 1):
			var fx := float(s) / float(maxi(hw, 1))
			var yy := y0 + 14 - int(6.0 * fx * fx)
			c.fill("plank", i + s, yy, k + t, i + s, yy, k + t)
		if t == -ln / 2 or t == ln / 2:
			c.fill("timber", i - hw, y0, k + t, i - hw, y0 + 8, k + t)
			c.fill("timber", i + hw, y0, k + t, i + hw, y0 + 8, k + t)
	c.add_struct(i - 13, k - ln / 2, i + 13, k + ln / 2, y0, y0 + 15, 0.6)
	c.take(x, z, 1.7, float(ln) / Canvas.INV * 0.5 + 0.2)


func sym_net_rack(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	c.fill("timber", i - 10, y0, k, i - 10, y0 + 12, k)
	c.fill("timber", i + 10, y0, k, i + 10, y0 + 12, k)
	c.fill("timber", i - 10, y0 + 12, k, i + 10, y0 + 12, k)
	if c.state != "ruined":
		var s := -9
		while s <= 9:
			c.fill("rope", i + s, y0 + 4 + absi(s) / 3, k, i + s, y0 + 11, k)
			s += 2
	c.take(x, z, 1.4, 0.4)


# ------------------------------------------------------------------ beasts

## A nest: a ring of woven branches (or bones, in the dark lands), lined and hollow.
func sym_nest(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var r := _f(p, "r", 3.6) * Canvas.INV
	var hv := _f(p, "h", 1.1) * Canvas.INV
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := float(c.gy)
	var n := int(r * 2.2)
	var dark := String(c.traits.get("family", "")) == "dark"
	for s in n:
		var a := float(s) * TAU / float(n) + c.rrange(-0.2, 0.2)
		var a2 := a + c.rrange(0.6, 1.3)
		var rr := r * c.rrange(0.8, 1.05)
		var yy := y0 + c.rrange(0.0, hv)
		var role := "bone" if dark and s % 3 == 0 else ("deadwood" if s % 2 == 0 else "bark")
		c.taper(role, Vector3(i + cos(a) * rr, yy, k + sin(a) * rr), Vector3(i + cos(a2) * rr, yy + c.rrange(-2.0, 2.0), k + sin(a2) * rr), 1.3, 1.0)
	c.ring("deadwood", i, k, r * 0.95, r * 0.6, c.gy, c.gy + int(hv * 0.5))
	c.disc("feather" if c.state != "ruined" else "char", i, k, r * 0.62, c.gy, c.gy, 1)
	c.hook("nest", c.at_m(i, c.gy, k))
	c.add_struct(i - int(r) - 2, k - int(r) - 2, i + int(r) + 2, k + int(r) + 2, c.gy, c.gy + int(hv) + 4, 0.0)
	c.take(x, z, r / Canvas.INV + 0.4, r / Canvas.INV + 0.4)


func sym_eggs(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var n := int(p.get("n", 3))
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	for s in n:
		var a := float(s) * TAU / float(maxi(n, 1)) + c.r01()
		var ei := i + int(cos(a) * 4.0)
		var ek := k + int(sin(a) * 4.0)
		if c.state in ["ruined", "abandoned"]:
			c.fill("egg", ei - 1, y0 + 1, ek - 1, ei + 1, y0 + 1, ek + 1)
		else:
			c.blob("egg", Vector3(ei, y0 + 2.5, ek), Vector3(2.2, 3.2, 2.2), 0.0)
	c.take(x, z, 0.6, 0.6)


func sym_burrow(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var r := _f(p, "r", 1.1) * Canvas.INV
	var i := c.vi(x)
	var k := c.vk(z)
	# Into the mound behind: a dark throat with a lip of spoil.
	c.vol.fill_blob(Vector3(i, c.gy + r * 0.8, k - 6), Vector3(r, r, 14), PackedInt32Array([0]), 0.2, 3, false)
	c.fill("dark", i - int(r) + 2, c.gy, k - 16, i + int(r) - 2, c.gy + int(r), k - 16)
	c.blob("soil", Vector3(i, c.gy - 1, k + int(r) + 2), Vector3(r * 1.4, 3, 4), 0.4, true)
	c.hook("entrance", c.at_m(i, c.gy, k + int(r)))


func sym_spires(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var n := int(p.get("n", 5))
	var i := c.vi(x)
	var k := c.vk(z)
	for s in n:
		var a := float(s) * TAU / float(n) + c.r01() * 0.6
		var d := 0.0 if s == 0 else c.rrange(14.0, 34.0)
		var si := i + int(cos(a) * d)
		var sk := k + int(sin(a) * d)
		var hv := int(_f(p, "h", 3.5) * Canvas.INV * (1.0 if s == 0 else c.rrange(0.5, 0.85)))
		var r := _f(p, "r", 0.9) * Canvas.INV * (1.4 if s == 0 else 1.0)
		if c.state == "ruined" and s > 0 and c.r01() < 0.5:
			hv = hv / 3
		c.cone("soil", si, sk, c.gy, hv, r, 1.0)
		var holes := maxi(hv / 10, 1)
		for q in holes:
			var hy := c.gy + 4 + q * 9
			c.fill("dark", si - 1, hy, sk + int(r * (1.0 - float(hy - c.gy) / float(maxi(hv, 1)))), si + 1, hy + 2, sk + int(r * (1.0 - float(hy - c.gy) / float(maxi(hv, 1)))))
	c.add_struct(i - 40, k - 40, i + 40, k + 40, c.gy, c.gy + int(_f(p, "h", 3.5) * Canvas.INV), 0.0)
	c.hook("nest", c.at_m(i, c.gy, k))
	c.take(x, z, 4.0, 4.0)


func sym_web(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	c.taper("deadwood", Vector3(i - 6, y0, k), Vector3(i - 7, y0 + 18, k + 1), 1.0, 0.7)
	c.taper("deadwood", Vector3(i + 6, y0, k), Vector3(i + 7, y0 + 16, k - 1), 1.0, 0.7)
	if c.state != "ruined":
		for s in 5:
			c.beam("web", Vector3(i - 6, y0 + 4 + s * 3, k), Vector3(i + 6, y0 + 2 + s * 3, k), 1)
		c.beam("web", Vector3(i - 6, y0 + 16, k), Vector3(i + 6, y0 + 3, k), 1)
		c.beam("web", Vector3(i + 6, y0 + 15, k), Vector3(i - 6, y0 + 4, k), 1)
	c.take(x, z, 1.0, 0.4)


# ------------------------------------------------------------------ the arcane

func sym_obelisk(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var hv := c.vn(_f(p, "h", 2.8))
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	if c.state == "ruined" and c.r01() < 0.4:
		c.fill("stone2", i - hv / 2, y0, k - 2, i + hv / 2, y0 + 3, k + 2)
		c.take(x, z, 0.4 + float(hv) / Canvas.INV * 0.5, 0.4)
		return
	c.courses("stone", i - 4, y0, k - 4, i + 4, y0 + 2, k + 4)
	var y := y0 + 3
	while y < y0 + hv:
		var t := float(y - y0) / float(hv)
		var w := maxi(int(3.0 * (1.0 - t * 0.6)), 1)
		c.fill("stone2", i - w, y, k - w, i + w, mini(y + 1, y0 + hv), k + w)
		y += 2
	c.fill("crystal" if c.state != "ruined" else "stone2", i, y0 + hv + 1, k, i, y0 + hv + 2, k)
	if c.state in ["intact", "occupied"]:
		c.fill("glow", i - 1, y0 + hv / 2, k + 3, i + 1, y0 + hv / 2 + 4, k + 3)
		c.light(c.at_m(i, y0 + hv + 2, k), Color(0.55, 0.75, 1.0), 0.9, 6.0)
	c.take(x, z, 0.6, 0.6)


func sym_ritual_circle(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var r := _f(p, "r", 2.2) * Canvas.INV
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.gy
	var role := "glow" if c.state in ["intact", "occupied"] else "stone2"
	c.ring("stone", i, k, r + 1.0, r - 1.0, y0, y0)
	c.ring(role, i, k, r - 2.0, r - 3.0, y0, y0)
	for s in 5:
		var a := float(s) * TAU / 5.0
		var b := float(s + 2) * TAU / 5.0
		c.beam(role, Vector3(i + cos(a) * (r - 2.0), y0, k + sin(a) * (r - 2.0)), Vector3(i + cos(b) * (r - 2.0), y0, k + sin(b) * (r - 2.0)), 1)
	if role == "glow":
		c.light(c.at_m(i, y0 + 4, k), Color(0.6, 0.7, 1.0), 0.8, 7.0)
	c.hook("circle", c.at_m(i, y0, k))
	c.take(x, z, r / Canvas.INV + 0.2, r / Canvas.INV + 0.2)


func sym_crystals(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	for s in c.rint(2, 4):
		var a := c.rrange(0.0, TAU)
		var base := Vector3(i + cos(a) * 2.0, y0, k + sin(a) * 2.0)
		var hh := c.rrange(5.0, 11.0)
		c.taper("crystal", base, base + Vector3(cos(a) * hh * 0.35, hh, sin(a) * hh * 0.35), 1.6, 0.6)
	c.take(x, z, 0.6, 0.6)


func sym_rotunda(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var r := _f(p, "r", 4.4) * Canvas.INV
	var hv := c.vn(_f(p, "h", 3.6))
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.gy
	c.disc("stone", i, k, r + 2.0, y0, y0 + 2, 1)
	var n := maxi(int(TAU * r / 14.0), 8)
	for s in n:
		var a := float(s) * TAU / float(n)
		var ci := i + int(roundf(cos(a) * r))
		var ck := k + int(roundf(sin(a) * r))
		c.disc("stone2", ci, ck, 1.8, y0 + 3, y0 + hv, 2)
	c.ring("stone", i, k, r + 2.0, r - 2.0, y0 + hv + 1, y0 + hv + 3)
	var top := roof(c, i - int(r) + 1, k - int(r) + 1, i + int(r) - 1, k + int(r) - 1, y0 + hv + 4, "dome", "stone2")
	c.fill("crystal", i - 1, top, k - 1, i + 1, top + 2, k + 1)
	c.disc("dark", i, k, 3.0, y0 + 3, y0 + 3, 1)
	c.add_struct(i - int(r) - 3, k - int(r) - 3, i + int(r) + 3, k + int(r) + 3, y0, top + 3)
	c.hook("study", c.at_m(i, y0 + 3, k))
	c.take(x, z, r / Canvas.INV + 0.4, r / Canvas.INV + 0.4)


## Steps going down into the dark under a stone hood (where a dungeon begins).
func sym_stair_down(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.gy
	c.courses("stone", i - 7, y0, k - 9, i + 7, y0 + 3, k + 9)
	c.fill("dark", i - 4, y0 + 3, k - 7, i + 4, y0 + 3, k + 7)
	for s in 4:
		c.fill("stone2", i - 4, y0 + 3, k + 7 - s * 3, i + 4, y0 + 3, k + 7 - s * 3)
	c.courses("stone", i - 7, y0 + 4, k - 9, i + 7, y0 + 12, k - 7)
	c.courses("stone", i - 7, y0 + 4, k - 9, i - 5, y0 + 10, k + 2)
	c.courses("stone", i + 5, y0 + 4, k - 9, i + 7, y0 + 10, k + 2)
	c.hook("entrance", c.at_m(i, y0 + 3, k + 9))
	c.add_struct(i - 8, k - 10, i + 8, k + 10, y0, y0 + 13, 0.5)
	c.take(x, z, 1.1, 1.3)


# ------------------------------------------------------------------ road works

## The old bridge: piers in the river, arches, a parapet; a trestle of timber; or a clapper of slabs. Spans the
## canvas's width (local X across the water). Ruined: a span gone; abandoned: weed and missing parapet stones.
func sym_bridge(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var style := String(p.get("style", "arch"))
	var w := c.vn(_f(p, "w", 3.0))
	var span_m := c.half.x * 2.0 - 1.0
	var i0 := c.vi(-span_m * 0.5)
	var i1 := c.vi(span_m * 0.5)
	var k := c.vk(z)
	var deck := c.gy + c.vn(float(c.style.get("deck_m", 0.4)))
	var bed := maxi(c.gy - c.vn(float(c.style.get("drop_m", 3.0))), 2)
	var n_sp := maxi(int(roundf(span_m / (7.0 if style == "arch" else (4.5 if style == "trestle" else 2.6)))), 2)
	var sp := float(i1 - i0) / float(n_sp)
	var gone := -1
	if c.state == "ruined":
		gone = clampi(int(float(n_sp) * c.rrange(0.3, 0.7)), 1, n_sp - 2) if n_sp >= 3 else 1
	# Abutments on each bank.
	for e: int in [i0, i1]:
		var a := mini(e, e + (8 if e == i0 else -8))
		c.courses("stone", a, bed, k - w / 2 - 2, a + 8, deck, k + w / 2 + 2)
	for s in n_sp + 1:
		var pi := int(float(i0) + sp * float(s))
		if s > 0 and s < n_sp:
			match style:
				"trestle":
					for q: int in [-w / 2, w / 2]:
						c.fill("timber", pi - 1, bed, k + q - 1, pi + 1, deck - 1, k + q + 1)
					c.beam("timber", Vector3(pi, bed + 2, k - w / 2), Vector3(pi, deck - 2, k + w / 2))
				_:
					c.courses("stone", pi - 4, bed, k - w / 2 - 2, pi + 4, deck - 1, k + w / 2 + 2)
					# Cutwater upstream.
					c.courses("stone", pi - 2, bed, k - w / 2 - 5, pi + 2, deck - 5, k - w / 2 - 3)
		if s == n_sp:
			break
		if s == gone:
			continue
		var a0 := int(float(i0) + sp * float(s))
		var a1 := int(float(i0) + sp * float(s + 1))
		match style:
			"arch":
				var half_s := float(a1 - a0) * 0.5
				var mid := (a0 + a1) / 2
				for ii in range(a0, a1 + 1):
					var dx := (float(ii) - float(mid)) / maxf(half_s, 1.0)
					var arch_y := deck - 3 - int(float(deck - bed) * 0.55 * (1.0 - sqrt(clampf(1.0 - dx * dx, 0.0, 1.0))) * -1.0)
					arch_y = deck - 2 - int(4.0 * sqrt(clampf(1.0 - dx * dx, 0.0, 1.0)))
					c.fill("stone", ii, arch_y, k - w / 2 - 2, ii, deck, k + w / 2 + 2)
				c.fill("stone", a0, deck + 1, k - w / 2 - 2, a1, deck + 4, k - w / 2 - 1)
				c.fill("stone", a0, deck + 1, k + w / 2 + 1, a1, deck + 4, k + w / 2 + 2)
				if c.state == "abandoned":
					c.clear(a0 + (a1 - a0) / 3, deck + 3, k + w / 2 + 1, a0 + (a1 - a0) / 2, deck + 4, k + w / 2 + 2)
			"trestle":
				c.bands("plank", a0, deck - 1, k - w / 2 - 1, a1, deck, k + w / 2 + 1, 1)
				if c.state == "abandoned":
					c.clear(a0 + 3, deck - 1, k - 2, a0 + 5, deck, k + 1)
				c.fill("timber", a0, deck + 6, k - w / 2 - 1, a1, deck + 6, k - w / 2 - 1)
				c.fill("timber", a0, deck + 6, k + w / 2 + 1, a1, deck + 6, k + w / 2 + 1)
				for q2: int in [-w / 2 - 1, w / 2 + 1]:
					var ii2 := a0
					while ii2 <= a1:
						c.fill("timber", ii2, deck + 1, k + q2, ii2, deck + 5, k + q2)
						ii2 += 8
			_:
				c.fill("stone", a0, deck - 2, k - w / 2, a1, deck, k + w / 2)
	if gone >= 0:
		var g0 := int(float(i0) + sp * float(gone))
		c.blob("rubble", Vector3(g0 + sp * 0.5, bed + 2, k), Vector3(sp * 0.45, 4, w * 0.6), 0.4)
	c.hook("crossing", c.at_m(i0 + 4, deck, k))
	for s2 in n_sp:
		var b0 := int(float(i0) + sp * float(s2))
		c.add_struct(b0, k - w / 2 - 3, int(float(b0) + sp), k + w / 2 + 3, deck - 4, deck + 6, 0.0)
	c.take(0.0, z, c.half.x, float(w) / Canvas.INV * 0.5 + 0.6)


## A road barrier: two posts, a counterweighted pole (raised: it never shuts the road), a toll box.
func sym_barrier(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var lane := float(c.style.get("road_lane_m", 3.2))
	var k := c.vk(z)
	var i0 := c.vi(-lane - 0.4)
	var i1 := c.vi(lane + 0.4)
	c.fill("timber", i0 - 1, c.gy, k - 1, i0 + 1, c.gy + 10, k + 1)
	c.fill("timber", i1 - 1, c.gy, k - 1, i1 + 1, c.gy + 8, k + 1)
	if c.state == "ruined":
		c.beam("timber", Vector3(i0 + 2, c.gy, k + 3), Vector3(i0 + 20, c.gy, k + 7), 1)
	else:
		# Raised along the post: the way stays open.
		c.fill("cloth" if c.state != "abandoned" else "timber", i0 - 1, c.gy + 11, k - 1, i0 + 1, c.gy + 30, k)
		c.fill("stone", i0 - 2, c.gy + 9, k + 1, i0 + 2, c.gy + 12, k + 3)
	c.fill("plank", i1 + 3, c.gy, k - 2, i1 + 6, c.gy + 6, k + 2)
	c.fill("iron", i1 + 3, c.gy + 6, k - 2, i1 + 6, c.gy + 6, k + 2)
	if c.state in ["occupied", "intact"]:
		c.hook("toll", c.at_m(i1 + 4, c.gy, k))


func sym_signboard(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	c.fill("timber", i, y0, k, i, y0 + 14, k)
	if c.state == "ruined":
		c.fill("plank", i - 5, y0, k + 1, i + 3, y0, k + 3)
		return
	c.fill("plank", i - 5, y0 + 9, k - 1, i + 5, y0 + 13, k - 1)
	c.fill("cloth", i - 3, y0 + 10, k - 2, i + 3, y0 + 12, k - 2)
	c.hook("notice", c.at_m(i, y0, k + 2))
	c.take(x, z, 0.8, 0.3)


# ------------------------------------------------------------------ the dead and the remembered (round two)

## Scorched ground: overlapping blots of char and ash one voxel deep, where a fire or a fight burned (no take: things
## may lie on it).
func sym_scorch(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var r := _f(p, "r", 2.0) * Canvas.INV
	var ci := c.vi(x)
	var ck := c.vk(z)
	for b in c.rint(2, 4):
		var a := c.rrange(0.0, TAU)
		var off := c.rrange(0.0, r * 0.45)
		var bi := ci + int(cos(a) * off)
		var bk := ck + int(sin(a) * off)
		var br := r * c.rrange(0.45, 0.8)
		c.disc("char" if b % 2 == 0 else "ash", bi, bk, br, c.ground_at(bi, bk), c.ground_at(bi, bk), 1)
	# A few charred stubs (stakes, a cart's bones) standing out of it.
	for s2 in c.rint(0, 2):
		var a2 := c.rrange(0.0, TAU)
		var si := ci + int(cos(a2) * r * 0.5)
		var sk := ck + int(sin(a2) * r * 0.5)
		c.fill("char", si, c.ground_at(si, sk), sk, si, c.ground_at(si, sk) + c.rint(2, 5), sk)


## A field of broken arms over radius r: swords standing in the ground, spears leaning or snapped, shields flat or
## propped, a helm; rusted when the battle is old.
func sym_weapon_field(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var r := _f(p, "r", 3.0)
	var n := int(_f(p, "n", 8.0))
	var role := "rust" if c.state in ["ruined", "abandoned"] else "iron"
	for q in n:
		var a := c.rrange(0.0, TAU)
		var d := r * sqrt(c.r01())
		var px := x + cos(a) * d
		var pz := z + sin(a) * d
		if absf(px) > c.half.x - 0.6 or absf(pz) > c.half.y - 0.6:
			continue
		var i := c.vi(px)
		var k := c.vk(pz)
		var y0 := c.ground_at(i, k)
		if PoiFine.on(c):
			var at := c.at_m(i, y0, k)
			var yaw := c.r01() * TAU
			match int(c.r01() * 6.0):
				0: PoiFine.put(c, "sword", at, PoiFine.stood(yaw, c.rrange(0.0, 0.4)), {"metal": role})      # theme-lint: ok (a form of PoiFine)
				1: PoiFine.put(c, "spear", at, PoiFine.stood(yaw, c.rrange(0.1, 0.7)), {"metal": role})      # theme-lint: ok (a form of PoiFine)
				2: PoiFine.put(c, "spear", at, PoiFine.stood(yaw, c.rrange(0.2, 0.6)), {"metal": role, "snapped": true})      # theme-lint: ok (a form of PoiFine)
				3: PoiFine.put(c, "round_shield", at + Vector3(0, 0.04, 0), PoiFine.stood(yaw, 0.12), {"metal": role, "solid": false})      # theme-lint: ok (a form of PoiFine)
				4: PoiFine.put(c, "kite_shield", at + Vector3(0, 0.06, 0), PoiFine.stood(yaw, -1.45), {"metal": role, "solid": false})      # theme-lint: ok (a form of PoiFine)
				_: PoiFine.put(c, "helm", at + Vector3(0, 0.03, 0), PoiFine.stood(yaw, -0.5), {"metal": role, "solid": false})      # theme-lint: ok (a form of PoiFine)
			continue
		match int(c.r01() * 6.0):
			0:      # a sword standing where it fell, cross-guard and grip
				var lean := 1 if c.r01() < 0.5 else 0
				c.beam(role, Vector3(i, y0, k), Vector3(i + lean, y0 + 6, k))
				c.fill(role, i + lean - 2, y0 + 6, k, i + lean + 2, y0 + 6, k)
				c.fill("timber", i + lean, y0 + 7, k, i + lean, y0 + 8, k)
			1:      # a spear leaning, its head up
				var dir := Vector2.from_angle(c.rrange(0.0, TAU))
				var ln := c.rrange(10.0, 15.0)
				var top := Vector3(i + dir.x * ln * 0.6, y0 + ln * 0.75, k + dir.y * ln * 0.6)
				c.beam("timber", Vector3(i, y0, k), top)
				c.fill(role, int(top.x), int(top.y) + 1, int(top.z), int(top.x), int(top.y) + 2, int(top.z))
			2:      # a snapped shaft on the ground
				var dir2 := Vector2.from_angle(c.rrange(0.0, TAU))
				var ln2 := c.rrange(5.0, 9.0)
				c.beam("timber", Vector3(i, y0, k), Vector3(i + dir2.x * ln2, y0, k + dir2.y * ln2))
			3:      # a shield, flat on its face
				c.disc("plank" if c.r01() < 0.6 else "cloth", i, k, 2.6, y0, y0, 1)
				c.fill(role, i, y0 + 1, k, i, y0 + 1, k)
			4:      # a shield propped on its rim
				c.fill("plank", i - 2, y0, k, i + 2, y0 + 4, k)
				c.fill(role, i, y0 + 2, k - 1, i, y0 + 2, k - 1)
			_:      # a helm
				c.fill(role, i - 1, y0, k - 1, i + 1, y0 + 2, k + 1)
				c.fill("dark", i - 1, y0 + 1, k + 1, i + 1, y0 + 1, k + 1)


## Carrion birds: dark birds on the highest things near (x, z) (a dead tree's crown, a stake, a banner pole) and on the
## ground by the dead; each a hook point "carrion" for the creatures lane. Not gore: the same at every content.gore.
func sym_carrion(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var n := int(_f(p, "n", 4.0))
	var r := _f(p, "r", 4.0) * Canvas.INV
	var ci := c.vi(x)
	var ck := c.vk(z)
	for b in n:
		# The tallest column of a few looked at round the spot.
		var bi := ci
		var bk := ck
		var by := -1
		for t in 10:
			var a := c.rrange(0.0, TAU)
			var d := c.rrange(0.0, r)
			var ti := clampi(ci + int(cos(a) * d), PoiCanvas.BORDER + 2, c.sx - PoiCanvas.BORDER - 3)
			var tk := clampi(ck + int(sin(a) * d), PoiCanvas.BORDER + 2, c.sz - PoiCanvas.BORDER - 3)
			var top := c.vol.get_column_top(ti, tk)
			if top > by:
				by = top
				bi = ti
				bk = tk
		var y := maxi(by + 1, c.ground_at(bi, bk))
		if y + 3 >= c.sy - 1:
			continue
		var fx := 1 if c.r01() < 0.5 else -1
		c.fill("dark", bi, y, bk, bi + fx, y + 1, bk)       # body
		c.fill("dark", bi + fx * 2, y + 2, bk, bi + fx * 2, y + 2, bk)   # head
		c.fill("bone", bi + fx * 3, y + 2, bk, bi + fx * 3, y + 2, bk)   # beak
		c.fill("dark", bi - fx, y + 1, bk, bi - fx, y + 1, bk)           # tail
		c.hook("carrion", c.at_m(bi, y, bk))


## A plague pit or lime pit: a low rim of spoil round a filled hollow, lime white over it, bones showing through
## (content.gore off: the lime alone), a stain where it seeps.
func sym_pit(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var r := _f(p, "r", 3.0) * Canvas.INV
	var ci := c.vi(x)
	var ck := c.vk(z)
	var y0 := c.ground_at(ci, ck)
	var n := 14
	for s2 in n:
		var a := float(s2) * TAU / float(n) + c.rrange(-0.1, 0.1)
		c.blob("soil" if s2 % 3 != 0 else "rubble", Vector3(ci + cos(a) * r, y0 - 1, ck + sin(a) * r), Vector3(r * 0.32, c.rrange(2.5, 4.5), r * 0.32), 0.35)
	c.disc("ash", ci, ck, r * 0.82, y0, y0, 1)
	if c.state in ["intact", "occupied"]:
		c.disc("snow", ci, ck, r * 0.55, y0, y0, 1)       # fresh lime
	if c.gore != "off":
		for b in c.rint(3, 6):
			var a2 := c.rrange(0.0, TAU)
			var d2 := c.rrange(0.0, r * 0.6)
			var bi := ci + int(cos(a2) * d2)
			var bk := ck + int(sin(a2) * d2)
			c.fill("bone", bi - 2, y0 + 1, bk, bi + 2, y0 + 1, bk)
			if c.r01() < 0.4:
				c.fill("bone", bi + 2, y0 + 1, bk - 1, bi + 3, y0 + 2, bk + 1)
		if c.gore == "full":
			c.disc("stain", ci + int(r * 0.3), ck - int(r * 0.2), r * 0.3, y0 + 1, y0 + 1, 1)
	c.restand(ci - int(r) - 4, ck - int(r) - 4, ci + int(r) + 4, ck + int(r) + 4)
	c.take(x, z, r / Canvas.INV + 0.6, r / Canvas.INV + 0.6)


## A burial trench: a long low mound of turned earth (fresh soil when the place is kept, grassed over when not),
## a marker post or stone at each end.
func sym_trench(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var ln := _f(p, "len", 8.0) * Canvas.INV
	var w := _f(p, "w", 1.6) * Canvas.INV
	var ci := c.vi(x)
	var ck := c.vk(z)
	var along_x := (rot & 1) == 1
	var y0 := c.ground_at(ci, ck)
	var fresh := c.state in ["occupied", "intact"]
	var steps := maxi(int(ln / maxf(w, 1.0)), 2)
	for t in steps + 1:
		var o := -ln * 0.5 + ln * float(t) / float(steps)
		var bc := Vector3(ci + (o if along_x else 0.0), y0 - 1, ck + (0.0 if along_x else o))
		c.blob("soil" if fresh else "ground", bc, Vector3(w * 0.8 if not along_x else w * 1.1, c.rrange(2.0, 3.5), w * 1.1 if not along_x else w * 0.8), 0.2)
	for e: float in [-1.0, 1.0]:
		var mi := ci + int(e * ln * 0.5 + e * 3.0) if along_x else ci
		var mk := ck if along_x else ck + int(e * ln * 0.5 + e * 3.0)
		if c.r01() < 0.5:
			c.fill("timber", mi, c.ground_at(mi, mk), mk, mi, c.ground_at(mi, mk) + 9, mk)
		else:
			c.fill("stone", mi - 1, c.ground_at(mi, mk), mk - 1, mi + 1, c.ground_at(mi, mk) + 5, mk + 1)
	var hx := (ln / Canvas.INV * 0.5 + 0.6) if along_x else w / Canvas.INV
	var hz := w / Canvas.INV if along_x else (ln / Canvas.INV * 0.5 + 0.6)
	c.restand(ci - int(hx * Canvas.INV) - 2, ck - int(hz * Canvas.INV) - 2, ci + int(hx * Canvas.INV) + 2, ck + int(hz * Canvas.INV) + 2)
	c.take(x, z, hx, hz)


## A great cairn: a cone of piled stones, rough at its skirt, a standing stone or a post on top; pilgrims' small
## stones round its foot. Ruined: slumped to one side and lower.
func sym_great_cairn(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var r := _f(p, "r", 2.4) * Canvas.INV
	var hv := c.vn(_f(p, "h", 3.0))
	var ci := c.vi(x)
	var ck := c.vk(z)
	var y0 := c.ground_at(ci, ck)
	if c.state == "ruined":
		hv = int(float(hv) * 0.6)
	c.cone("rubble", ci, ck, y0, hv, r, r * 0.22)
	for b in 9:
		var a := float(b) * TAU / 9.0 + c.rrange(-0.2, 0.2)
		c.blob("rubble", Vector3(ci + cos(a) * r * 0.85, y0, ck + sin(a) * r * 0.85), Vector3(3.0, 3.0, 3.0), 0.5)
	if c.state == "ruined":
		var a3 := c.rrange(0.0, TAU)
		c.blob("rubble", Vector3(ci + cos(a3) * r * 1.2, y0, ck + sin(a3) * r * 1.2), Vector3(r * 0.5, 4.0, r * 0.5), 0.5)
	else:
		var top := y0 + hv
		if c.r01() < 0.5:
			c.fill("stone", ci - 1, top - 1, ck - 1, ci + 1, top + 8, ck + 1)
		else:
			c.fill("timber", ci, top - 1, ck, ci, top + 12, ck)
			c.fill("timber", ci - 3, top + 9, ck, ci + 3, top + 9, ck)
			if c.state != "abandoned":
				c.fill("cloth", ci + 1, top + 5, ck, ci + 1, top + 8, ck)
	# Votive stones round the foot.
	for v in c.rint(5, 10):
		var a4 := c.rrange(0.0, TAU)
		var d4 := r + c.rrange(4.0, 12.0)
		var vi := ci + int(cos(a4) * d4)
		var vk := ck + int(sin(a4) * d4)
		var vy := c.ground_at(vi, vk)
		c.fill("stone", vi, vy, vk, vi + 1, vy + c.rint(1, 3), vk)
	c.restand(ci - int(r) - 2, ck - int(r) - 2, ci + int(r) + 2, ck + int(r) + 2)
	c.take(x, z, r / Canvas.INV + 0.4, r / Canvas.INV + 0.4)
	c.hook("offering", c.at_m(ci, y0, ck + int(r) + 4))


## Prayer flags: two poles and a sagging line of small cloths between them (tattered or gone when abandoned).
func sym_prayer_flags(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var ln := _f(p, "len", 5.0) * Canvas.INV
	var hv := c.vn(_f(p, "h", 2.6))
	var ci := c.vi(x)
	var ck := c.vk(z)
	var along_x := (rot & 1) == 0
	var a := Vector2i(ci - int(ln * 0.5), ck) if along_x else Vector2i(ci, ck - int(ln * 0.5))
	var b := Vector2i(ci + int(ln * 0.5), ck) if along_x else Vector2i(ci, ck + int(ln * 0.5))
	var ya := c.ground_at(a.x, a.y)
	var yb := c.ground_at(b.x, b.y)
	c.fill("timber", a.x, ya, a.y, a.x, ya + hv, a.y)
	if c.state == "ruined":
		c.fill("timber", b.x, yb, b.y, b.x, yb + 2, b.y)
		return
	c.fill("timber", b.x, yb, b.y, b.x, yb + hv, b.y)
	var n := int(ln)
	var cols := ["cloth", "accent", "canvas"]
	for t in n + 1:
		var f := float(t) / float(maxi(n, 1))
		var sag := int(4.0 * f * (1.0 - f) * 3.0)
		var li := int(lerpf(a.x, b.x, f))
		var lk := int(lerpf(a.y, b.y, f))
		var ly := int(lerpf(ya + hv, yb + hv, f)) - sag
		c.fill("rope", li, ly, lk, li, ly, lk)
		if t % 3 == 1 and not (c.state == "abandoned" and c.r01() < 0.6):
			c.fill(cols[(t / 3) % cols.size()], li, ly - 2, lk, li + (1 if along_x else 0), ly - 1, lk + (0 if along_x else 1))
	c.take(x, z, (ln / Canvas.INV * 0.5) if along_x else 0.3, 0.3 if along_x else (ln / Canvas.INV * 0.5))


# ------------------------------------------------------------------ hooks (PoiHooks uses them where they stand)

## A chest: a plank box with iron bands and a lid, shut while someone keeps the place, its lid up when abandoned.
func sym_chest(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	c.bands("plank", i - 4, y0, k - 3, i + 4, y0 + 4, k + 3, 1)
	c.fill("iron", i - 4, y0 + 1, k - 3, i - 4, y0 + 4, k + 3)
	c.fill("iron", i + 4, y0 + 1, k - 3, i + 4, y0 + 4, k + 3)
	if c.state in ["abandoned", "ruined"]:
		c.fill("dark", i - 3, y0 + 4, k - 2, i + 3, y0 + 4, k + 2)
		c.fill("plank", i - 4, y0 + 5, k - 4, i + 4, y0 + 9, k - 4)
	else:
		c.fill("plank", i - 4, y0 + 5, k - 3, i + 4, y0 + 5, k + 3)
		c.fill("iron", i - 1, y0 + 3, k + 4, i + 1, y0 + 4, k + 4)
	c.hook("loot", c.at_m(i, y0, k))


## A note pinned to a post.
func sym_clue_note(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	c.fill("timber", i, y0, k, i, y0 + 11, k)
	c.fill("canvas", i - 2, y0 + 7, k + 1, i + 2, y0 + 10, k + 1)
	c.fill("dark", i - 1, y0 + 9, k + 1, i + 1, y0 + 9, k + 1)
	c.fill("iron", i, y0 + 10, k + 1, i, y0 + 10, k + 1)
	c.hook("clue", c.at_m(i, y0, k))


## A small carved stone (a name, a seal), its cuts dark.
func sym_clue_stele(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	c.courses("stone", i - 3, y0, k - 1, i + 3, y0 + 8, k + 1)
	c.fill("stone", i - 2, y0 + 9, k - 1, i + 2, y0 + 9, k + 1)
	for r: int in [3, 5, 7]:
		c.fill("dark", i - 2, y0 + r, k + 2, i + 1 + (r % 2), y0 + r, k + 2)
	c.hook("clue", c.at_m(i, y0, k))


## A crate with a page left on its lid.
func sym_clue_crate_note(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	c.bands("plank", i - 3, y0, k - 3, i + 3, y0 + 5, k + 3, 2)
	c.fill("canvas", i - 1, y0 + 6, k - 1, i + 2, y0 + 6, k + 1)
	c.fill("stone", i - 2, y0 + 6, k - 2, i - 2, y0 + 6, k - 2)
	c.hook("clue", c.at_m(i, y0, k))


## Tracks pressed into the ground, a trail of dark prints toward the way in.
func sym_clue_tracks(c: PoiCanvas, x: float, z: float, rot: int, p: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y0 := c.ground_at(i, k)
	for s in 6:
		var si := i + (2 if s % 2 == 0 else -2)
		var sk := k + s * 5 - 12
		c.fill("stain", si - 1, y0, sk - 1, si + 1, y0, sk + 1)
	c.fill("bone" if c.gore != "off" else "cloth", i - 1, y0, k - 15, i + 1, y0, k - 14)
	c.hook("clue", c.at_m(i, y0, k))
