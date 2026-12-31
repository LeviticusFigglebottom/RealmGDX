class_name RegionBridge
extends RefCounted
## A country bridge as a joiner and a mason would make it, as boxes for RegionPager.bridge_mesh: [centre, size, colour] or
## [centre, size, colour, basis]. Local frame: x along the deck, z across it, y 0 the deck's top (the road's bed meets it there).
##   stone piers in courses, a cutwater upstream and down; oak stringers on them; planks laid across, each its own width, height
##   and weathering; posts with braces, two rails and a cap; a stone post at each corner, where the road comes on.
## Pure: the same bridge id gives the same bridge. The deck's top stays within a centimetre or two of 0, as its body is a box.

const LOOK_REL := "structures/country_bridge.json"
const _ThemeData := preload("res://themes/theme_data.gd")


static func parts(id: String, half_len: float, half_width: float, drop: float) -> Array:
	var look: Dictionary = _ThemeData.table(LOOK_REL)
	var oak: Array = look.get("planks", ["#777777"])
	var rail: Array = look.get("rails", oak)
	var stone: Array = look.get("stones", oak)
	var out: Array = []
	var sd := absi(RealmRng.hash_string(id))
	var draw := func(k: int) -> float: return RealmRng.draw_f01(sd % 1000003, 7, RealmRng.STREAM_GEN_LOOK, k)
	var pick := func(a: Array, k: int) -> Color:
		var at: float = draw.call(k)
		var up2: float = draw.call(k + 90000)
		var c := Color(String(a[mini(int(at * float(a.size())), a.size() - 1)]))
		return c.lightened(0.05 * float(draw.call(k + 50000))) if up2 < 0.5 else c.darkened(0.08 * float(draw.call(k + 50000)))
	# ---- the planks
	var x := -half_len
	var n := 0
	while x < half_len - 0.02:
		var w := minf(0.21 + 0.11 * float(draw.call(n)), half_len - x)
		var up := -0.012 * float(draw.call(1000 + n))
		var over := 0.03 + 0.07 * float(draw.call(2000 + n))          # each sawn to its own length
		out.append([Vector3(x + w * 0.5, up - 0.04, 0.0), Vector3(maxf(w - 0.018, 0.05), 0.08, (half_width + over) * 2.0), pick.call(oak, 3000 + n)])
		x += w
		n += 1
	# ---- stringers under them
	for z: float in [-half_width + 0.35, -half_width * 0.34, half_width * 0.34, half_width - 0.35]:
		out.append([Vector3(0.0, -0.21, z), Vector3(half_len * 2.0, 0.26, 0.22), pick.call(rail, 4000 + int(z * 10.0))])
	# ---- piers: courses of stone, a little less each course up, pointed at the stream
	var piers := maxi(int(round(half_len * 2.0 / 7.0)), 2)
	var deep := maxf(drop, 1.0)
	for k in range(1, piers):
		var px := -half_len + float(k) * half_len * 2.0 / float(piers)
		out.append([Vector3(px, -0.42, 0.0), Vector3(0.62, 0.2, half_width * 2.0 + 0.1), pick.call(rail, 4100 + k)])      # the bolster
		var y := -0.52
		var course := 0
		while y > -0.375 - deep:
			var ch := 0.3 + 0.08 * float(draw.call(5000 + k * 97 + course))
			var grow := 0.018 * float(course)
			var len_z := half_width * 2.0 - 0.3 + grow * 2.0
			var z0 := -len_z * 0.5
			var s := 0
			while z0 < len_z * 0.5 - 0.02:                     # stones along the course, joints broken from the one above
				var sl := minf((0.55 if (s > 0 or course % 2 == 0) else 0.3) + 0.3 * float(draw.call(6000 + k * 811 + course * 31 + s)), len_z * 0.5 - z0)
				out.append([Vector3(px, y - ch * 0.5, z0 + sl * 0.5), Vector3(0.78 + grow + 0.05 * float(draw.call(7000 + course * 13 + s)), ch - 0.025, sl - 0.025), pick.call(stone, 8000 + k * 977 + course * 41 + s)])
				z0 += sl
				s += 1
			for e: float in [-1.0, 1.0]:                        # the cutwater
				var rot := Basis(Vector3.UP, PI * 0.25)
				out.append([Vector3(px, y - ch * 0.5, e * len_z * 0.5), Vector3(0.56 + grow, ch - 0.025, 0.56 + grow), pick.call(stone, 9000 + k * 31 + course), rot])
			y -= ch
			course += 1
	# ---- posts, braces, rails
	var bays := maxi(int(round(half_len * 2.0 / 2.1)), 2)
	var step := half_len * 2.0 / float(bays)
	for side: float in [-1.0, 1.0]:
		var z1 := side * (half_width - 0.06)
		for i in range(1, bays):
			var qx := -half_len + step * float(i)
			var lean := 0.02 * (float(draw.call(10000 + i * 2 + int(side))) - 0.5)
			out.append([Vector3(qx, 0.38, z1 + lean), Vector3(0.14, 1.36, 0.14), pick.call(rail, 11000 + i)])
			out.append([Vector3(qx, 0.18, z1 + side * 0.17), Vector3(0.09, 0.72, 0.09), pick.call(rail, 12000 + i), Basis(Vector3(1, 0, 0), side * 0.5)])
		for i2 in bays:
			var ax := -half_len + step * (float(i2) + 0.5)
			for h: float in [0.42, 0.78]:
				var sag := 0.02 * float(draw.call(13000 + i2 + int(h * 100.0)))
				out.append([Vector3(ax, h - sag, z1), Vector3(step, 0.09, 0.06), pick.call(rail, 14000 + i2 + int(h * 10.0))])
			out.append([Vector3(ax, 1.08, z1), Vector3(step + 0.02, 0.07, 0.17), pick.call(oak, 15000 + i2)])       # the cap a hand runs along
		# ---- the corner stones
		for e2: float in [-1.0, 1.0]:
			for c in 5:
				var cw := 0.52 - 0.02 * float(c)
				out.append([Vector3(e2 * half_len, -0.18 + 0.32 * float(c), side * (half_width + 0.06)), Vector3(cw, 0.3, cw), pick.call(stone, 16000 + c + int(e2 * 7.0 + side * 3.0) + 20)])
			out.append([Vector3(e2 * half_len, 1.32, side * (half_width + 0.06)), Vector3(0.6, 0.1, 0.6), Color(String(look.get("cap", stone[0])))])
	return out


## A landing's jetty: the same boards on two rows of piles, no rail, its x running out over the water. Every other pile stands up to be tied to, the two
## at the head higher; a ladder down to the boats, ropes in turns on the mooring piles.
static func jetty(id: String, half_len: float, half_width: float, above: float, deep: float) -> Array:
	var look: Dictionary = _ThemeData.table(LOOK_REL)
	var oak: Array = look.get("planks", ["#777777"])
	var rail: Array = look.get("rails", oak)
	var out: Array = []
	var sd := absi(RealmRng.hash_string(id))
	var draw := func(k: int) -> float: return RealmRng.draw_f01(sd % 1000003, 7, RealmRng.STREAM_GEN_LOOK, k)
	var pick := func(a: Array, k: int) -> Color:
		var c := Color(String(a[mini(int(float(draw.call(k)) * float(a.size())), a.size() - 1)]))
		return c.lightened(0.05 * float(draw.call(k + 50000))) if float(draw.call(k + 90000)) < 0.5 else c.darkened(0.08 * float(draw.call(k + 50000)))
	# ---- the planks
	var x := -half_len
	var n := 0
	while x < half_len - 0.02:
		var w := minf(0.21 + 0.11 * float(draw.call(n)), half_len - x)
		var up := -0.012 * float(draw.call(1000 + n))
		var over := 0.03 + 0.07 * float(draw.call(2000 + n))          # each sawn to its own length
		out.append([Vector3(x + w * 0.5, up - 0.04, 0.0), Vector3(maxf(w - 0.018, 0.05), 0.08, (half_width + over) * 2.0), pick.call(oak, 3000 + n)])
		x += w
		n += 1
	# ---- stringers under them
	for z: float in [-half_width + 0.3, half_width - 0.3]:
		out.append([Vector3(0.0, -0.21, z), Vector3(half_len * 2.0, 0.26, 0.22), pick.call(rail, 4000 + int(z * 10.0))])
	var bays := maxi(int(round(half_len * 2.0 / 2.2)), 2)
	for i in range(0, bays + 1):
		var px := -half_len + 0.14 + (half_len * 2.0 - 0.28) * float(i) / float(bays)
		out.append([Vector3(px, -0.4, 0.0), Vector3(0.18, 0.16, half_width * 2.0 + 0.3), pick.call(rail, 4100 + i)])
		for side: float in [-1.0, 1.0]:
			var tall := 0.95 if i == bays else (0.62 if (i + int(side > 0.0)) % 2 == 0 and i > 0 else -0.1)
			var lean := Basis(Vector3(1, 0, 0), side * (0.02 + 0.03 * float(draw.call(4200 + i * 2 + int(side)))))
			var z := side * (half_width + 0.1)
			var long := tall + above + maxf(deep, 1.5) + 0.8      # a good half metre into the bed
			out.append([Vector3(px, tall - long * 0.5, z), Vector3(0.22, long, 0.22), pick.call(rail, 4300 + i * 2 + int(side)), lean])
			if tall > 0.0:
				for turn in 3:
					out.append([Vector3(px, tall - 0.2 - 0.055 * float(turn), z), Vector3(0.27, 0.045, 0.27), Color(String(look["rope"])).darkened(0.06 * float(turn)), lean * Basis(Vector3.UP, 0.26 * float(turn))])
	for rung in 5:                                       # the ladder at the head
		out.append([Vector3(half_len + 0.09, -0.2 - 0.28 * float(rung), 0.35), Vector3(0.06, 0.06, 0.46), pick.call(rail, 4500 + rung)])
	for side2: float in [0.1, 0.6]:
		out.append([Vector3(half_len + 0.09, -0.7, side2), Vector3(0.08, 1.5, 0.07), pick.call(rail, 4600)])
	var lies := boat_at(half_len, half_width, above)      # her painter, slack, from the pile at the head to her bow
	var from := Vector3(half_len - 0.14, 0.72, half_width + 0.12)
	var to := lies + Vector3(1.0, 0.42, 0.0)
	var last := from
	for k in range(1, 9):
		var t := float(k) / 8.0
		var here := from.lerp(to, t) - Vector3(0.0, 0.22 * sin(t * PI), 0.0)
		var way := here - last
		out.append([(last + here) * 0.5, Vector3(0.028, 0.028, way.length() + 0.02), Color(String(look["painter"])), Basis.looking_at(way.normalized(), Vector3.UP if absf(way.normalized().y) < 0.95 else Vector3.RIGHT)])
		last = here
	return out


## Where a landing's own boat lies, in the jetty's frame: beside its head, `over` metres under the boards the water.
static func boat_at(half_len: float, half_width: float, over: float) -> Vector3:
	return Vector3(half_len - 1.75, -over - 0.14 - 0.03, half_width + 1.0)
