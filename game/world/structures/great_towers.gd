extends CultureHalls
## The tower of a great lord's castle, by his people and his town's rank (SeatPlan.TOWERS): what a traveller sees of a town first. A city's
## stands twice as high as a house, a capital's is seen from the next valley. Nobody goes in: its door is shut, its core is solid.
##   round   dry stone, waisted, a cap within its parapet      square  dressed stone, a shingled cap on a corbelled head
##   pale    white courses under a tiled roof, a fire basket   stave   boards in tiers, each under its own skirt of roof
##   slim    a plastered shaft, a gallery, a blue dome
## Same strokes and contract as QuarterThings (CultureForms.THING_SIZES): front to +Z.

const SLIT := 54                       # a window slit to every so many voxels of height


func _great_round() -> void: _round_tower()
func _great_round_high() -> void: _round_tower()
func _great_square() -> void: _square_tower(&"ashlar", &"shingle", false)
func _great_square_high() -> void: _square_tower(&"ashlar", &"shingle", false)
func _great_dark() -> void: _square_tower(&"basalt", &"slate", false)
func _great_dark_high() -> void: _square_tower(&"basalt", &"slate", false)
func _great_pale() -> void: _square_tower(&"whitewash", &"tile", true)
func _great_pale_high() -> void: _square_tower(&"whitewash", &"tile", true)
func _great_stave() -> void: _stave_tower()
func _great_stave_high() -> void: _stave_tower()
func _great_slim() -> void: _slim_tower()
func _great_slim_high() -> void: _slim_tower()


## One course of a round wall: laid stones at its face, the core solid.
func _round_course(y: int, r: float, g: StringName, laid := true, ch := 6, bl := 12) -> void:
	var core := pal.pick(g, 0, 0, 0)
	for iz in range(-int(r), int(r) + 1):
		var e := int(sqrt(maxf(r * r - float(iz * iz), 0.0)))
		if e > 1:
			vol.fill_box(Vector3i(cx - e + 1, y + Y0, cz + iz), Vector3i(cx + e - 1, y + Y0, cz + iz), core)
		for ix in range(-e, e + 1):
			if Vector2(ix, iz).length() <= r - 1.5:
				continue
			if laid:
				stone(cx + ix, y, cz + iz, g, int((atan2(float(iz), float(ix)) + PI) * 40.0), ch, bl)
			else:
				put(cx + ix, y, cz + iz, g)


func _square_course(y: int, half: int, g: StringName, laid := true, ch := 6, bl := 14) -> void:
	vol.fill_box(Vector3i(cx - half, y + Y0, cz - half), Vector3i(cx + half, y + Y0, cz + half), pal.pick(g, 0, 0, 0))
	for k in range(-half, half + 1):
		for q: Array in [[cx + k, cz + half], [cx + k, cz - half], [cx + half, cz + k], [cx - half, cz + k]]:
			if laid:
				stone(int(q[0]), y, int(q[1]), g, k + half, ch, bl)
			else:
				put(int(q[0]), y, int(q[1]), g)


## A slit in each face that has one at this height: dark, or lit near the top.
func _slits(y: int, r: int, turn: int, lit: bool) -> void:
	for s: int in ([-1, 1] if turn % 2 == 0 else [1]):
		for iy in range(y, y + 15):
			for k in range(-1, 2):
				var g: StringName = &"lamp" if lit and k == 0 else &"soot"
				for deep in 3:                              # cut in, so that it throws a shadow
					var p := Vector2i(cx + k, cz + s * (r - deep)) if turn % 2 == 0 else Vector2i(cx + s * (r - deep), cz + k)
					if deep == 2:
						put(p.x, iy, p.y, g)
					else:
						gone(p.x, iy, p.y)


func _shut_door(z: int) -> void:
	for y in range(0, 36):
		for x in range(-10, 11):
			if y > 27 and absi(x) > 10 - (y - 27):
				continue
			var rim := absi(x) > 8 or y > 33 or y > 27 and absi(x) > 8 - (y - 27)
			put(cx + x, y, z + 1, &"ashlar" if rim else (&"soot" if posmod(y, 13) == 5 else &"doak"))
	door = [cx, 1, z + 1, 16, 30]


func _banner(y: int, more: int) -> void:
	rod(Vector3(cx, y, cz), Vector3(cx, y + more, cz), 0.9, &"oak")
	for yb in range(y + more - 20, y + more - 2):
		var out := 26 - absi(yb - (y + more - 11)) / 3
		for x in range(1, out):
			put(cx + x, yb, cz + (1 if posmod(x / 6, 2) == 0 else 0), &"rpaint")


func _round_tower() -> void:
	var body := h - 78
	var r0 := float(w) * 0.5 - 7.0
	var r1 := r0 * 0.72
	for y in range(-Y0, body):
		var t := float(maxi(y, 0)) / float(body)
		_round_course(y, lerpf(r0, r1, pow(t, 0.6)) + (1.5 if posmod(y, 96) > 92 and y > 40 else 0.0), &"drystone")
	for y2 in range(body, body + 24):                                    # the head, corbelled out
		_round_course(y2, r1 + minf(float(y2 - body) * 0.7, 5.0), &"drystone")
	for a in range(0, 360, 2):                                           # its parapet
		var v := Vector2.from_angle(deg_to_rad(float(a))) * (r1 + 4.0)
		for y3 in range(body + 24, body + (36 if posmod(a, 40) < 22 else 29)):
			for more: int in [0, 1, 2]:
				var u := v * (1.0 - float(more) / r1)
				put(cx + roundi(u.x), y3, cz + roundi(u.y), &"drystone")
	var rr := r1 - 3.0
	for y4 in range(body + 24, body + 30):
		_round_course(y4, rr, &"drystone")
	for y5 in range(body + 30, body + 30 + int(rr * 1.1)):               # the cap within it
		_round_course(y5, rr + 1.5 - float(y5 - body - 30) * 0.92, &"slate", false)
	_banner(body + 28 + int(rr), 36)
	var n := 0
	for y6 in range(50, body - 20, SLIT):
		var rs := lerpf(r0, r1, pow(float(y6 + 7) / float(body), 0.6))
		_slits(y6, int(rs), n, y6 > body - 20 - SLIT)
		n += 1
	_shut_door(cz + int(r0) - 1)


func _square_tower(g: StringName, roof: StringName, open_top: bool) -> void:
	var half := w / 2 - 9
	var body := h - (62 + half / 2 if open_top else 92)
	for y in range(-Y0, body):
		var foot := maxi(0, 5 - y / 8) if y >= 0 else 5                   # its foot is splayed
		_square_course(y, half + foot + (1 if posmod(y, 84) > 79 and y > 40 else 0), g)
	for s: Vector2i in [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:      # clasping buttresses
		for y1 in range(-Y0, body - 30):
			var e := 3 - int(3.0 * float(maxi(y1, 0)) / float(body))
			if e < 1:
				continue
			for a in range(half - 11, half + e + 1):
				for b in range(half + 1, half + e + 1):
					stone(cx + s.x * a, y1, cz + s.y * b, g, a, 6, 14)
					stone(cx + s.x * b, y1, cz + s.y * a, g, a, 6, 14)
	for y2 in range(body, body + 26):                                    # the head on its corbels
		var out := mini((y2 - body) / 2, 5)
		_square_course(y2, half + out, g)
		if y2 < body + 8:
			for k in range(-half, half + 1):
				if posmod(k + half, 10) > 4:
					for q: Array in [[cx + k, cz + half + 5], [cx + k, cz - half - 5], [cx + half + 5, cz + k], [cx - half - 5, cz + k]]:
						if y2 > body + 3:
							put(int(q[0]), y2, int(q[1]), g)
	var rim := half + 5
	for y3 in range(body + 26, body + 40):                               # battlements
		for k2 in range(-rim, rim + 1):
			if y3 >= body + 32 and posmod(k2 + rim, 16) > 9:
				continue
			for in_by in 3:
				for q2: Array in [[cx + k2, cz + rim - in_by], [cx + k2, cz - rim + in_by], [cx + rim - in_by, cz + k2], [cx - rim + in_by, cz + k2]]:
					put(int(q2[0]), y3, int(q2[1]), g)
	var cap := half - 2
	if open_top:                                                         # four piers and a low roof over the fire
		for s2: Vector2i in [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			box(cx + s2.x * (cap - 6) - 3, body + 26, cz + s2.y * (cap - 6) - 3, cx + s2.x * (cap - 6) + 3, body + 50, cz + s2.y * (cap - 6) + 3, g)
		for y4 in range(body + 50, body + 54):
			_square_course(y4, cap, g, false)
		for y5 in range(body + 54, h - 2):
			var e2 := cap + 3 - (y5 - body - 54) * 2
			if e2 > 0:
				_square_course(y5, e2, roof, false)
		box(cx - 7, body + 26, cz - 7, cx + 7, body + 34, cz + 7, IRON)
		box(cx - 5, body + 35, cz - 5, cx + 5, body + 40, cz + 5, &"ember")
	else:
		for y6 in range(body + 26, body + 34):
			_square_course(y6, cap, g)
		for y7 in range(body + 34, body + 34 + cap + 2):
			_square_course(y7, cap + 2 - (y7 - body - 34), roof, false)
		_banner(body + 32 + cap, 90 - 32 - cap if cap < 30 else 26)
	var n := 0
	for y8 in range(52, body - 20, SLIT):
		_slits(y8, half, n, y8 > body - 20 - SLIT)
		n += 1
	_shut_door(cz + half + 3)


func _stave_tower() -> void:
	var tiers := 3 if h < 400 else 5
	var top := h - 84
	var half := w / 2 - 12
	for t in tiers:
		var y0 := top * t / tiers
		var y1 := top * (t + 1) / tiers
		var e := half - t * (4 if tiers > 3 else 5)
		for y in range(-Y0 if t == 0 else y0, y1):
			vol.fill_box(Vector3i(cx - e + 1, y + Y0, cz - e + 1), Vector3i(cx + e - 1, y + Y0, cz + e - 1), pal.pick(&"doak", 0, 0, 0))
			for k in range(-e, e + 1):
				var sill := y < 8 or posmod(y - y0, 58) < 4
				for q: Array in [[cx + k, cz + e], [cx + k, cz - e], [cx + e, cz + k], [cx - e, cz + k]]:
					if y < 6:
						stone(int(q[0]), y, int(q[1]), &"drystone", k, 6, 10)
					elif sill or absi(k) > e - 4:
						put(int(q[0]), y, int(q[1]), &"goak")
					else:
						shade(int(q[0]), y, int(q[1]), &"plank", posmod((k + e) / 6, 3))
		var skirt := 12 if t < tiers - 1 else 9                          # each tier under its own roof
		for s in skirt:
			for lay in 2:
				_square_course(y1 - skirt + s + lay, e + 9 - s, &"shingle", false)
		for y8 in range(y0 + 26, y1 - 26, SLIT):
			_slits(y8, e, t, t == tiers - 1)
	var e2 := half - (tiers - 1) * (4 if tiers > 3 else 5)
	for y2 in range(top, h - 16):                                         # the spire
		var r := float(e2 + 4) * pow(1.0 - float(y2 - top) / float(h - 16 - top), 1.15)
		_square_course(y2, int(r), &"shingle", false)
	rod(Vector3(cx, h - 20, cz), Vector3(cx, h - 2, cz), 0.9, IRON)
	_shut_door(cz + half)


func _slim_tower() -> void:
	var body := h - 96
	var r0 := float(w) * 0.5 - 12.0
	var r1 := r0 * 0.68
	for y in range(-Y0, body):
		var t := float(maxi(y, 0)) / float(body)
		var band := posmod(y, 90) > 78 and y > 60
		_round_course(y, lerpf(r0, r1, t) + (1.5 if band else 0.0), &"bluewash" if band and posmod(y, 90) in [82, 83, 84, 85] else &"whitewash", false)
	for y2 in range(body, body + 14):                                    # the gallery
		_round_course(y2, r1 + minf(float(y2 - body), 9.0), &"whitewash", false)
	for a in range(0, 360, 2):
		var v := Vector2.from_angle(deg_to_rad(float(a))) * (r1 + 8.0)
		for y3 in range(body + 14, body + 22):
			if y3 > body + 19 or posmod(a, 12) < 4:
				put(cx + roundi(v.x), y3, cz + roundi(v.y), &"whitewash")
	var rl := r1 - 5.0
	for y4 in range(body + 14, body + 48):                               # the lantern
		_round_course(y4, rl, &"whitewash", false)
	for k in 4:
		_slits(body + 22, int(rl), k, true)
	for y5 in range(body + 48, h - 14):                                  # its dome
		var q := float(y5 - body - 48) / float(h - 62 - body)
		_round_course(y5, (rl + 3.0) * (sqrt(maxf(1.0 - q * q, 0.0)) * 0.75 + (1.0 - q) * 0.25), &"bluewash", false)
	rod(Vector3(cx, h - 18, cz), Vector3(cx, h - 2, cz), 0.9, &"ochre")
	var n := 0
	for y6 in range(64, body - 20, SLIT):
		_slits(y6, int(lerpf(r0, r1, float(y6 + 7) / float(body))), n, false)
		n += 1
	_shut_door(cz + int(r0) - 1)
