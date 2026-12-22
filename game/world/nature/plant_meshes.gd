extends RefCounted
## The small plants of the ground, each one fine shaped mesh in the game's crisp faceted style: blades that taper to a
## point, folded leaves, petals cut one by one. No texture and no cut-out: an edge is a real edge. The carpet
## (ground_carpet.gd) draws every kind as one MultiMesh with nature_plant.gdshader.
##
## Vertex layout: COLOR.rgb the plant's own linear colour, COLOR.a how far it takes the ground's tint (1: rgb is a
## multiplier on the turf under it, as grass; 0: its own colour, as a petal). UV.x how far the wind and a passing body
## move the vertex (metres, 0 at the root), UV.y the kind: 0 leaf, 1 petal, 2 glows at night, 3 lies on the ground.
## Pure and seeded: the same mesh every run. Any thread builds the arrays.

const LEAF := 0.0
const PETAL := 1.0
const GLOW := 2.0
const FLAT := 3.0
const TINT_PACK := 0.4                # the shader multiplies it back (nature_plant.gdshader TINT_UNPACK)

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var uv := PackedVector2Array()
var ix := PackedInt32Array()
var sd := 1
var _k := 0


static func lin(hex: String, a := 0.0) -> Color:
	var q := Color(hex).srgb_to_linear()
	q.a = a
	return q


## A number 0..1, the next of this mesh's own.
func r() -> float:
	_k += 1
	return VoxelVolume.hash3(sd, _k * 31 + 7, 613)


func rr(lo: float, hi: float) -> float:
	return lerpf(lo, hi, r())


static func _bend(y: float) -> float:
	return pow(maxf(y, 0.0), 1.4)


func _tri(a: Vector3, b: Vector3, d: Vector3, nrm: Vector3, ca: Color, cb: Color, cd: Color, kind: float, stiff := 1.0, bend_y := -1.0) -> void:
	var o := v.size()
	for p: Vector3 in [a, b, d]:
		v.append(p)
		n.append(nrm)
		uv.append(Vector2(_bend(bend_y if bend_y >= 0.0 else p.y) * stiff, kind))
	c.append(ca)
	c.append(cb)
	c.append(cd)
	ix.append_array([o, o + 1, o + 2])


## One grass blade: broad at the foot, bent over its own back, sharp at the tip.
func blade(at: Vector3, yaw: float, h: float, w: float, lean: float, foot: Color, tip: Color, stiff := 1.0) -> void:
	var out := Vector3(cos(yaw), 0.0, sin(yaw))
	var side := Vector3(-out.z, 0.0, out.x) * w * 0.5
	var mid := at + out * lean * 0.32 + Vector3(0.0, h * 0.58, 0.0)
	var top := at + out * lean + Vector3(0.0, h, 0.0)
	var mc := foot.lerp(tip, 0.55)
	var nrm := (out * 0.55 + Vector3(0.0, 0.85, 0.0)).normalized()
	var o := v.size()
	for p: Array in [[at - side, foot], [at + side, foot], [mid - side * 0.82, mc], [mid + side * 0.82, mc], [top, tip]]:
		v.append(p[0])
		n.append(nrm)
		c.append(p[1])
		uv.append(Vector2(_bend((p[0] as Vector3).y) * stiff, LEAF))
	ix.append_array([o, o + 1, o + 2, o + 1, o + 3, o + 2, o + 2, o + 3, o + 4])


## A folded leaf from `at` along `dir`: two planes either side of its midrib.
func leaf(at: Vector3, dir: Vector3, length: float, w: float, fold: float, col: Color, tipc: Color, kind := LEAF, stiff := 1.0, bend_y := -1.0) -> void:
	var d := dir.normalized()
	var side := d.cross(Vector3.UP)
	if side.length() < 0.05:
		side = Vector3.RIGHT
	side = side.normalized()
	var up := side.cross(d).normalized()
	var belly := at + d * length * 0.45
	var tip := at + d * length
	var l := belly - side * w * 0.5 + up * fold * w
	var q := belly + side * w * 0.5 + up * fold * w
	var n1 := (up * 0.9 + side * fold).normalized()
	var n2 := (up * 0.9 - side * fold).normalized()
	_tri(at, tip, l, n1, col, tipc, col.lerp(tipc, 0.5), kind, stiff, bend_y)
	_tri(at, q, tip, n2, col * Color(0.86, 0.86, 0.86, 1.0), col.lerp(tipc, 0.4), tipc, kind, stiff, bend_y)


## A flower head: `count` petals round a small raised eye. `cup` 0 lies open, 1 stands closed like a bell.
func head(at: Vector3, count: int, len_m: float, w: float, cup: float, col: Color, tipc: Color, eye: Color, eye_r := 0.014, tilt := Vector3.ZERO, kind := PETAL) -> void:
	var up := (Vector3.UP + tilt).normalized()
	var a0 := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var b0 := up.cross(a0).normalized()
	var turn := r() * TAU
	for i in count:
		var a := turn + TAU * float(i) / float(count)
		var out := a0 * cos(a) + b0 * sin(a)
		var d := (out * (1.0 - cup * 0.75) + up * (0.12 + cup)).normalized()
		var side := up.cross(out).normalized() * w * 0.5
		var belly := at + d * len_m * 0.58
		var tip := at + d * len_m - up * len_m * 0.08 * (1.0 - cup)
		var nrm := (up * (1.0 - cup * 0.6) - out * 0.25 + out * cup * 0.9).normalized()
		_tri(at, belly + side, belly - side, nrm, col, col, col, kind, 1.0, at.y)
		_tri(belly - side, belly + side, tip, nrm, col, col, tipc, kind, 1.0, at.y)
	if eye_r > 0.0:
		var top := at + up * eye_r * 1.2
		for i in 5:
			var a1 := TAU * float(i) / 5.0
			var a2 := TAU * float(i + 1) / 5.0
			var p1 := at + (a0 * cos(a1) + b0 * sin(a1)) * eye_r + up * 0.004
			var p2 := at + (a0 * cos(a2) + b0 * sin(a2)) * eye_r + up * 0.004
			_tri(p1, p2, top, (up + (p1 - at).normalized() * 0.5).normalized(), eye * Color(0.8, 0.8, 0.8, 1), eye * Color(0.8, 0.8, 0.8, 1), eye, kind, 1.0, at.y)


## A three-sided stem from a to b.
func stem(a: Vector3, b: Vector3, w0: float, w1: float, ca: Color, cb: Color, sides := 3, stiff := 1.0) -> void:
	var d := (b - a).normalized()
	var s := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.BACK).normalized()
	var t := d.cross(s).normalized()
	for i in sides:
		var a1 := TAU * float(i) / float(sides)
		var a2 := TAU * float(i + 1) / float(sides)
		var e1 := s * cos(a1) + t * sin(a1)
		var e2 := s * cos(a2) + t * sin(a2)
		var nm := (e1 + e2).normalized()
		_tri(a + e1 * w0, b + e1 * w1, a + e2 * w0, nm, ca, cb, ca, LEAF, stiff)
		_tri(b + e1 * w1, b + e2 * w1, a + e2 * w0, nm, cb, cb, ca, LEAF, stiff)


## A domed cap on a stalk.
func cap(at: Vector3, h: float, rad: float, dome: float, stalk: Color, top: Color, rim: Color, gill: Color, kind := FLAT, sides := 7) -> void:
	stem(at, at + Vector3(0, h, 0), rad * 0.3, rad * 0.22, stalk, stalk, 4, 0.0)
	var c0 := at + Vector3(0, h, 0)
	var turn := r() * TAU
	for i in sides:
		var a1 := turn + TAU * float(i) / float(sides)
		var a2 := turn + TAU * float(i + 1) / float(sides)
		var e1 := Vector3(cos(a1), 0, sin(a1))
		var e2 := Vector3(cos(a2), 0, sin(a2))
		var em := (e1 + e2).normalized()
		var lo1 := c0 + e1 * rad
		var lo2 := c0 + e2 * rad
		var up1 := c0 + e1 * rad * 0.62 + Vector3(0, dome * 0.72, 0)
		var up2 := c0 + e2 * rad * 0.62 + Vector3(0, dome * 0.72, 0)
		var peak := c0 + Vector3(0, dome, 0)
		var ns := (em + Vector3(0, 0.7, 0)).normalized()
		_tri(lo1, up1, lo2, ns, rim, top, rim, kind, 0.0)
		_tri(up1, up2, lo2, ns, top, top, rim, kind, 0.0)
		_tri(up1, peak, up2, (em * 0.3 + Vector3.UP).normalized(), top, top * Color(1.12, 1.12, 1.12, 1), top, kind, 0.0)
		_tri(lo1, lo2, c0 - Vector3(0, 0.004, 0), Vector3.DOWN, gill, gill, gill * Color(0.7, 0.7, 0.7, 1), kind, 0.0)


func arrays() -> Array:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	var cc := c.duplicate()                       # colours are stored in 8 bits, 0..1: a multiplier travels at TINT_PACK
	for i in cc.size():
		if cc[i].a > 0.5:
			cc[i] = Color(cc[i].r * TINT_PACK, cc[i].g * TINT_PACK, cc[i].b * TINT_PACK, 1.0)
	a[Mesh.ARRAY_COLOR] = cc
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = ix
	return a


## Every kind the carpet knows. The number is its seed.
const KINDS := {
	"grass": 11, "grass_far": 12, "tall": 13, "tall_far": 14, "sedge": 15, "clover": 16, "fern": 17, "bracken": 18,
	"heather": 19, "reed": 20, "cattail": 21, "wheat": 22, "crop": 23, "ivy": 24, "litter": 25, "needles": 26, "moss": 27,
	"caps_brown": 28, "caps_red": 29, "caps_glow": 30, "dock": 31, "nettle": 32, "bramble": 33,
	"daisy": 40, "buttercup": 41, "poppy": 42, "cornflower": 43, "bluebell": 44, "foxglove": 45, "cowslip": 46, "violet": 47,
	"anemone": 48, "lupin": 49, "thistle": 50, "yarrow": 51, "marigold": 52, "orchid": 53, "edelweiss": 54, "moonflower": 55,
	"lily": 56, "cotton": 57, "deadstalk": 58, "pebbles": 59, "sprout": 60, "saltwort": 61, "succulent": 62,
}



## The little bodies of nature_flier.gdshader, by its style number: z ahead, x across (UV.x is how far out on a wing).
static func flier(style: int) -> Array:
	var m: RefCounted = (load("res://world/nature/plant_meshes.gd") as GDScript).new()
	m.call(&"_flier", style)
	return m.call(&"arrays")


func _wing(a: Vector3, b: Vector3, d: Vector3, col: Color, tip: Color, far: float) -> void:
	for s: float in [-1.0, 1.0]:
		var o := v.size()
		for q: Array in [[a, 0.0, col], [b, far, tip], [d, far, tip]]:
			var p: Vector3 = q[0]
			v.append(Vector3(p.x * s, p.y, p.z))
			n.append(Vector3.UP)
			c.append(q[2])
			uv.append(Vector2(float(q[1]) * s, 0.0))
		ix.append_array([o, o + 1, o + 2])


func _flier(style: int) -> void:
	var w := Color(1, 1, 1)
	var dark := Color(0.10, 0.08, 0.07)
	match style:
		0, 3:
			_wing(Vector3(0, 0, 0.012), Vector3(0.058, 0, 0.062), Vector3(0.070, 0, 0.004), w, Color(0.55, 0.5, 0.5), 1.0)
			_wing(Vector3(0, 0, 0.0), Vector3(0.050, 0, -0.004), Vector3(0.036, 0, -0.050), w, Color(0.7, 0.65, 0.65), 1.0)
			_wing(Vector3(0, 0.006, 0.040), Vector3(0.006, 0, 0.0), Vector3(0, 0.0, -0.045), dark, dark, 0.0)
		1:
			_wing(Vector3(0, 0.008, 0.012), Vector3(0.030, 0.006, 0.004), Vector3(0.024, 0.004, -0.016), Color(1.2, 1.6, 2.2) * 0.45, Color(1.2, 1.6, 2.2) * 0.45, 1.0)
			_wing(Vector3(0, 0.010, 0.022), Vector3(0.011, 0, 0.0), Vector3(0, 0.0, -0.026), w, dark, 0.0)
		2:
			_wing(Vector3(0, 0.004, 0.030), Vector3(0.082, 0, 0.044), Vector3(0.080, 0, 0.024), Color(0.8, 0.9, 1.0), Color(0.6, 0.8, 0.9), 0.5)
			_wing(Vector3(0, 0.004, 0.012), Vector3(0.076, 0, 0.010), Vector3(0.070, 0, -0.010), Color(0.8, 0.9, 1.0), Color(0.6, 0.8, 0.9), 0.5)
			_wing(Vector3(0, 0.006, 0.050), Vector3(0.006, 0, 0.02), Vector3(0, 0.0, -0.095), w, w, 0.0)
		5:
			for i in 7:
				var a := TAU * float(i) / 7.0
				var u := Vector3(cos(a), 0, sin(a))
				var s := Vector3(-u.z, 0, u.x) * 0.0022
				_tri(Vector3.ZERO - s, Vector3.ZERO + s, u * 0.030, Vector3.UP, w, w, w, 0.0)
		6, 7:
			var l := 0.036 if style == 6 else 0.058
			_wing(Vector3(0, 0, l), Vector3(l * 0.62, 0.004, 0), Vector3(0, 0, -l), w, w, 0.8)
		_:
			var q := 0.022 if style == 4 else (0.050 if style == 8 else 0.016)
			for i in 6:
				var a1 := TAU * float(i) / 6.0
				var a2 := TAU * float(i + 1) / 6.0
				_tri(Vector3.ZERO, Vector3(cos(a1), 0, sin(a1)) * q, Vector3(cos(a2), 0, sin(a2)) * q, Vector3.UP, w, w, w, 0.0)


const GREEN := "#5f8a3a"
const DEEP := "#3f6a32"


static func build(kind: String) -> Array:
	var m: RefCounted = (load("res://world/nature/plant_meshes.gd") as GDScript).new()
	m.set(&"sd", int(KINDS.get(kind, 1)))
	m.call(&"_make", kind)
	return m.call(&"arrays")


func _spot(rad: float) -> Vector3:
	var a := r() * TAU
	var q := sqrt(r()) * rad
	return Vector3(cos(a) * q, 0.0, sin(a) * q)


func _tuft(count: int, rad: float, h0: float, h1: float, w: float, lean: float, foot: Color, tip: Color) -> void:
	for i in count:
		var p := _spot(rad)
		var out := atan2(p.z, p.x) + rr(-0.9, 0.9)
		var h := rr(h0, h1)
		var k := rr(0.88, 1.12)
		blade(p, out, h, w * rr(0.8, 1.2), lean * h * rr(0.5, 1.3), foot, Color(tip.r * k, tip.g * k, tip.b * k * rr(0.9, 1.05), tip.a))


func _stalks(count: int, rad: float, h0: float, h1: float, fn: Callable, leafy := 2, leaf_len := 0.10, green := GREEN) -> void:
	for i in count:
		var p := _spot(rad)
		var h := rr(h0, h1)
		var a := r() * TAU
		var top := p + Vector3(cos(a) * h * 0.16, h, sin(a) * h * 0.16)
		stem(p, top, 0.007, 0.004, lin(DEEP), lin(green))
		for k in leafy:
			var t := (float(k) + 0.4) / float(leafy + 1)
			var la := a + 2.4 * float(k) + r()
			leaf(p.lerp(top, t * 0.8), Vector3(cos(la), 0.75, sin(la)), leaf_len * rr(0.8, 1.2), leaf_len * 0.34, 0.25, lin(DEEP), lin(green), LEAF, 1.0)
		fn.call(top, a, h)


func _make(kind: String) -> void:
	var g0 := Color(0.62, 0.66, 0.52, 1.0)              # a blade's foot and tip, over the turf's own colour
	var g1 := Color(1.42, 1.46, 1.12, 1.0)
	match kind:
		"grass":
			_tuft(13, 0.27, 0.13, 0.34, 0.030, 0.55, g0, g1)
		"grass_far":
			_tuft(6, 0.36, 0.17, 0.33, 0.072, 0.55, g0, g1)
		"tall":
			_tuft(9, 0.20, 0.34, 0.66, 0.026, 0.42, g0, Color(1.5, 1.45, 1.05, 1.0))
			for i in 4:                                    # a few seed heads above the leaves
				var p := _spot(0.13)
				var a := r() * TAU
				var h := rr(0.62, 0.86)
				var top := p + Vector3(cos(a) * h * 0.24, h, sin(a) * h * 0.24)
				stem(p, top, 0.005, 0.003, g0, Color(1.7, 1.5, 0.95, 1.0))
				var d := Vector3(cos(a) * 0.45, 1.0, sin(a) * 0.45)
				leaf(top - d * 0.03, d, 0.15, 0.026, 0.4, Color(1.9, 1.6, 1.0, 1.0), Color(2.2, 1.85, 1.2, 1.0))
		"tall_far":
			_tuft(6, 0.28, 0.40, 0.74, 0.060, 0.40, g0, Color(1.55, 1.45, 1.02, 1.0))
		"sedge":
			_tuft(15, 0.10, 0.30, 0.56, 0.022, 0.95, Color(0.5, 0.6, 0.5, 1), Color(1.15, 1.35, 1.0, 1))
		"clover":
			for i in 11:
				var p := _spot(0.26)
				var h := rr(0.045, 0.10)
				var t := p + Vector3(0, h, 0)
				stem(p, t, 0.003, 0.003, lin(DEEP), lin(DEEP))
				for k in 3:
					var a := TAU * float(k) / 3.0 + float(i)
					leaf(t, Vector3(cos(a), 0.28, sin(a)), 0.048, 0.044, 0.22, lin("#4c8238"), lin("#86ad58"))
			for i in 3:
				var p := _spot(0.22)
				var t := p + Vector3(0, rr(0.11, 0.15), 0)
				stem(p, t, 0.003, 0.003, lin(DEEP), lin(GREEN))
				head(t, 7, 0.026, 0.017, 0.62, lin("#d98fa9"), lin("#f7e6ea"), lin("#efd8de"), 0.012)
		"fern", "bracken":
			var big := kind == "bracken"
			var fronds := 7 if big else 8
			for i in fronds:
				var a := TAU * float(i) / float(fronds) + rr(-0.25, 0.25)
				var length := rr(0.62, 0.86) if big else rr(0.40, 0.60)
				var rise := rr(0.55, 0.8) if big else rr(0.42, 0.62)
				var out := Vector3(cos(a), 0.0, sin(a))
				var side := Vector3(-out.z, 0.0, out.x)
				var c0 := lin("#35592a") if not big else lin("#5c6f2c")
				var c1 := lin("#7fa64a") if not big else lin("#b98a3c")
				var prev := Vector3.ZERO
				const N := 7
				for k in range(1, N + 1):
					var t := float(k) / float(N)
					var q := out * length * t + Vector3(0, rise * length * (1.9 * t - 1.55 * t * t), 0)
					stem(prev, q, 0.006 * (1.2 - t), 0.006 * (1.1 - t), c0, c0)
					var w := length * 0.36 * sin(PI * minf(0.12 + t * 0.86, 1.0))
					if k < N:
						for s: float in [-1.0, 1.0]:
							leaf(q, side * s + out * 0.55 + Vector3(0, 0.10, 0), w, w * 0.42, 0.12, c0.lerp(c1, t * 0.5), c1)
					else:
						leaf(prev, q - prev, length * 0.18, 0.05, 0.1, c1, c1)
					prev = q
		"heather":
			for i in 15:
				var p := _spot(0.20)
				var a := atan2(p.z, p.x) + rr(-0.4, 0.4)
				var h := rr(0.16, 0.33)
				var top := p + Vector3(cos(a) * h * 0.42, h, sin(a) * h * 0.42)
				stem(p, top, 0.007, 0.004, lin("#4a3a2a"), lin("#5d6a3a"), 3, 0.5)
				var hue := lin("#9a4f8c").lerp(lin("#c98ac2"), r())
				for k in 5:
					var q := p.lerp(top, 0.42 + 0.145 * float(k))
					var b := a + 2.2 * float(k)
					leaf(q, Vector3(cos(b), 0.9, sin(b)), 0.058, 0.036, 0.35, hue * Color(0.7, 0.7, 0.75, 1), hue, PETAL, 0.5)
		"reed":
			for i in 12:
				var p := _spot(0.26)
				blade(p, r() * TAU, rr(0.9, 1.7), 0.040, rr(0.1, 0.42), lin("#4c5a2c"), lin("#a7ab5e"), 0.55)
			for i in 4:
				var p := _spot(0.20)
				var a := r() * TAU
				var h := rr(1.5, 1.95)
				var top := p + Vector3(cos(a) * 0.13, h, sin(a) * 0.13)
				stem(p, top, 0.010, 0.006, lin("#6a6a38"), lin("#a59a5a"), 3, 0.5)
				for k in 5:
					var b := a + rr(-0.7, 0.7)
					leaf(top - Vector3(0, 0.03 * float(k), 0), Vector3(cos(b), 0.9 - 0.15 * float(k), sin(b)), 0.19, 0.03, 0.3, lin("#7d6048"), lin("#c9b08a"), LEAF, 0.5)
		"cattail":
			for i in 9:
				blade(_spot(0.16), r() * TAU, rr(0.8, 1.45), 0.036, rr(0.05, 0.25), lin("#3f5a2e"), lin("#8aa14e"), 0.5)
			for i in 4:
				var p := _spot(0.14)
				var h := rr(1.15, 1.6)
				var top := p + Vector3(rr(-0.06, 0.06), h, rr(-0.06, 0.06))
				stem(p, top, 0.009, 0.007, lin("#5a6a36"), lin("#7f8a4a"), 3, 0.45)
				stem(top - Vector3(0, 0.20, 0), top - Vector3(0, 0.02, 0), 0.026, 0.024, lin("#4e3020"), lin("#6e4630"), 6, 0.45)
				stem(top - Vector3(0, 0.02, 0), top + Vector3(0, 0.09, 0), 0.006, 0.002, lin("#c8b080"), lin("#d8c898"), 3, 0.45)
		"wheat":
			for i in 12:
				var p := _spot(0.27)
				var a := r() * TAU
				var h := rr(0.74, 0.98)
				var top := p + Vector3(cos(a) * 0.10, h, sin(a) * 0.10)
				stem(p, top, 0.007, 0.005, lin("#9a7c36"), lin("#d2ab52"), 3, 0.7)
				blade(p, a + 1.8, h * 0.6, 0.022, 0.18, lin("#8a7434"), lin("#c9a850"), 0.7)
				var d := Vector3(cos(a) * 0.5, 1.0, sin(a) * 0.5).normalized()
				for k in 3:
					var b := a + TAU * float(k) / 3.0
					leaf(top - d * 0.02, d + Vector3(cos(b), 0, sin(b)) * 0.18, 0.15, 0.028, 0.5, lin("#c4933c"), lin("#f0cf78"), LEAF, 0.7)
		"crop":
			for i in 7:
				var a := TAU * float(i) / 7.0 + r()
				leaf(Vector3(cos(a), 0, sin(a)) * 0.02, Vector3(cos(a), rr(0.8, 1.6), sin(a)), rr(0.22, 0.32), 0.12, 0.22, lin("#3a6230"), lin("#8db45a"), LEAF, 0.6)
		"ivy":
			for s in 5:
				var a := TAU * float(s) / 5.0 + r()
				var p := Vector3.ZERO
				for k in 6:
					a += rr(-0.6, 0.6)
					var q := p + Vector3(cos(a), 0, sin(a)) * 0.095
					for j in 2:
						var b := a + (1.2 if j == 0 else -1.2)
						leaf(q + Vector3(0, 0.012, 0), Vector3(cos(b), 0.35, sin(b)), 0.075, 0.07, 0.16, lin("#28482a"), lin("#5e8a48"), LEAF, 0.2)
					p = q
		"litter", "needles":
			var hues := ["#a8562a", "#c98a34", "#8a5a30", "#b8472c", "#d0a84a", "#7a4a2a"] if kind == "litter" else ["#8a5a34", "#9c6a3c", "#6e4a2c"]
			for i in (15 if kind == "litter" else 20):
				var p := _spot(0.36) + Vector3(0, rr(0.008, 0.03), 0)
				var a := r() * TAU
				var col := lin(hues[int(r() * 0.999 * float(hues.size()))])
				if kind == "litter":
					leaf(p, Vector3(cos(a), rr(-0.02, 0.28), sin(a)), rr(0.06, 0.10), rr(0.045, 0.07), rr(0.05, 0.35), col * Color(0.8, 0.8, 0.8, 1), col, FLAT, 0.0)
				else:
					leaf(p, Vector3(cos(a), 0.05, sin(a)), rr(0.08, 0.13), 0.009, 0.1, col, col, FLAT, 0.0)
		"moss":
			for i in 7:
				var p := _spot(0.22)
				var rad := rr(0.06, 0.12)
				var col := lin("#4e7430").lerp(lin("#84a044"), r())
				for k in 6:
					var a1 := TAU * float(k) / 6.0
					var a2 := TAU * float(k + 1) / 6.0
					var top := p + Vector3(0, rad * 0.55, 0)
					var em := Vector3(cos((a1 + a2) * 0.5), 1.1, sin((a1 + a2) * 0.5)).normalized()
					_tri(p + Vector3(cos(a1), 0, sin(a1)) * rad, top, p + Vector3(cos(a2), 0, sin(a2)) * rad, em, col * Color(0.6, 0.6, 0.6, 1), col, col * Color(0.6, 0.6, 0.6, 1), FLAT, 0.0)
		"caps_brown", "caps_red", "caps_glow":
			var pal: Array = {"caps_brown": ["#e6d8c0", "#a9764a", "#7a4e30", "#d8c4a0"], "caps_red": ["#f0e8da", "#c23a26", "#9a2a1e", "#efe2c8"],
				"caps_glow": ["#9ad8d0", "#4ab8c8", "#2a7a9a", "#a8f0e8"]}[kind]
			for i in 5:
				var p := _spot(0.17)
				var s := rr(0.55, 1.25)
				var kd := GLOW if kind == "caps_glow" else FLAT
				var dome := 0.048 * s * rr(0.7, 1.4)
				cap(p, 0.085 * s, 0.060 * s, dome, lin(pal[0]), lin(pal[1]), lin(pal[2]), lin(pal[3]), kd)
				if kind == "caps_red":
					for k in 4:
						var a := TAU * float(k) / 4.0 + r()
						var q := p + Vector3(cos(a) * 0.022 * s, 0.085 * s + dome * 0.90, sin(a) * 0.022 * s)
						leaf(q, Vector3(cos(a), 0.0, sin(a)), 0.014 * s, 0.014 * s, 0.0, lin("#fbf4e4"), lin("#fbf4e4"), FLAT, 0.0)
		"dock":
			for i in 8:
				var a := TAU * float(i) / 8.0 + rr(-0.3, 0.3)
				leaf(Vector3.ZERO, Vector3(cos(a), rr(0.45, 1.2), sin(a)), rr(0.20, 0.34), 0.10, 0.2, lin("#3a5a2a"), lin("#7a9c48"), LEAF, 0.8)
			_stalks(1, 0.02, 0.5, 0.62, func(t: Vector3, _a: float, _h: float) -> void:
				for k in 9:
					var b := 2.4 * float(k)
					leaf(t - Vector3(0, 0.028 * float(k), 0), Vector3(cos(b), 0.8, sin(b)), 0.04, 0.022, 0.4, lin("#7a3f26"), lin("#b06a40")), 0)
		"nettle":
			_stalks(5, 0.16, 0.42, 0.68, func(t: Vector3, a: float, h: float) -> void:
				for k in 5:
					var y := h * (0.28 + 0.15 * float(k))
					for s in 2:
						var b := a + PI * float(s) + PI * 0.5 * float(k % 2)
						leaf(Vector3(t.x * y / h, y, t.z * y / h), Vector3(cos(b), 0.25, sin(b)), 0.115 - 0.012 * float(k), 0.055, 0.25, lin("#2e5230"), lin("#5f8a44")), 0)
		"bramble":
			for i in 7:
				var a := TAU * float(i) / 7.0 + r()
				var p := Vector3.ZERO
				var reach := rr(0.5, 0.8)
				for k in range(1, 6):
					var t := float(k) / 5.0
					var q := Vector3(cos(a), 0, sin(a)) * reach * t + Vector3(0, 1.7 * t * (1.05 - t) * 0.62, 0)
					stem(p, q, 0.011, 0.009, lin("#5a2e2e"), lin("#6e3a34"), 3, 0.3)
					for s: float in [-1.0, 1.0]:
						leaf(q, Vector3(cos(a + 1.5 * s), 0.35, sin(a + 1.5 * s)), 0.13, 0.085, 0.2, lin("#2c4a28"), lin("#6a8440"), LEAF, 0.3)
					if r() > 0.55:
						head(q + Vector3(0, 0.03, 0), 5, 0.03, 0.026, 0.1, lin("#f3dbe2"), lin("#fbf2f2"), lin("#c9b45a"), 0.009)
					elif r() > 0.4:
						cap(q, 0.012, 0.016, 0.02, lin("#3a1626"), lin("#4a1a30"), lin("#2a0e1c"), lin("#2a0e1c"), FLAT, 5)
					p = q
		"daisy":
			_stalks(6, 0.22, 0.14, 0.30, func(t: Vector3, a: float, _h: float) -> void:
				head(t, 10, 0.040, 0.016, 0.03, lin("#fbf8ee"), lin("#ffffff"), lin("#eebc2a"), 0.017, Vector3(cos(a), 0, sin(a)) * 0.35), 1, 0.07)
		"buttercup":
			_stalks(7, 0.24, 0.16, 0.36, func(t: Vector3, a: float, _h: float) -> void:
				head(t, 5, 0.032, 0.032, 0.35, lin("#f0b818"), lin("#ffe04a"), lin("#c8a020"), 0.010, Vector3(cos(a), 0, sin(a)) * 0.3), 2, 0.08)
		"poppy":
			_stalks(5, 0.24, 0.30, 0.52, func(t: Vector3, a: float, _h: float) -> void:
				head(t, 5, 0.062, 0.070, 0.38, lin("#b3140f"), lin("#ee4028"), lin("#241a24"), 0.016, Vector3(cos(a), 0, sin(a)) * 0.45), 2, 0.12)
		"cornflower":
			_stalks(6, 0.22, 0.32, 0.54, func(t: Vector3, a: float, _h: float) -> void:
				head(t, 9, 0.042, 0.022, 0.28, lin("#3a56c8"), lin("#7a9cf2"), lin("#5a3a9a"), 0.012, Vector3(cos(a), 0, sin(a)) * 0.35), 2, 0.12, "#7a9468")
		"bluebell":
			_stalks(7, 0.24, 0.24, 0.40, func(t: Vector3, a: float, _h: float) -> void:
				var out := Vector3(cos(a), 0, sin(a))
				for k in 5:
					var q := t + out * (0.012 + 0.017 * float(k)) + Vector3(0, 0.012 - 0.012 * float(k * k) * 0.4, 0)
					head(q, 5, 0.040, 0.020, 0.78, lin("#6670e0"), lin("#b0b4fa"), lin("#4350c0"), 0.0, Vector3(out.x * 0.9, -1.4, out.z * 0.9)), 0)
			for i in 6:
				blade(_spot(0.22), r() * TAU, rr(0.14, 0.24), 0.026, 0.14, lin("#2f5a30"), lin("#6a9a4c"))
		"foxglove":
			_stalks(3, 0.17, 0.75, 1.10, func(t: Vector3, a: float, h: float) -> void:
				for k in 12:
					var y := 0.045 * float(k)
					var b := a + 0.9 * sin(float(k) * 2.4)
					var out := Vector3(cos(b), 0, sin(b))
					var s := 0.45 + 0.055 * float(k)
					head(t - Vector3(0, y, 0) - Vector3(t.x, 0, t.z) * (y / h) * 0.0, 5, 0.062 * minf(s, 1.0), 0.030 * minf(s, 1.0), 0.80, lin("#8a3a86"), lin("#dc94cc"), lin("#f0d8e8"), 0.0, out * 2.2 - Vector3(0, 1.7, 0)), 2, 0.22)
			for i in 7:
				var a := TAU * float(i) / 7.0
				leaf(Vector3(cos(a), 0, sin(a)) * 0.05, Vector3(cos(a), 0.6, sin(a)), 0.24, 0.09, 0.2, lin("#3e6234"), lin("#7c9c5a"))
		"cowslip":
			_stalks(5, 0.18, 0.18, 0.28, func(t: Vector3, _a: float, _h: float) -> void:
				for k in 6:
					var b := TAU * float(k) / 6.0
					head(t + Vector3(cos(b), 0.2, sin(b)) * 0.018, 5, 0.026, 0.016, 0.6, lin("#e8b830"), lin("#f8e27a"), lin("#e08a20"), 0.0, Vector3(cos(b), -0.4, sin(b)) * 1.2), 0)
			for i in 6:
				var a := TAU * float(i) / 6.0
				leaf(Vector3.ZERO, Vector3(cos(a), 0.35, sin(a)), 0.13, 0.055, 0.25, lin("#4a7038"), lin("#86a456"))
		"violet":
			for i in 9:
				var a := TAU * float(i) / 9.0 + r()
				leaf(_spot(0.12), Vector3(cos(a), 0.45, sin(a)), 0.075, 0.066, 0.2, lin("#2e5230"), lin("#608a48"))
			_stalks(6, 0.17, 0.09, 0.15, func(t: Vector3, a: float, _h: float) -> void:
				head(t, 5, 0.030, 0.022, 0.1, lin("#5a2e9a"), lin("#9a6ad8"), lin("#f0c040"), 0.007, Vector3(cos(a), 0, sin(a)) * 1.3), 0)
		"anemone":
			_stalks(8, 0.25, 0.10, 0.19, func(t: Vector3, a: float, _h: float) -> void:
				head(t, 6, 0.036, 0.024, 0.18, lin("#f3eef2"), lin("#ffffff"), lin("#d8c850"), 0.010, Vector3(cos(a), 0, sin(a)) * 0.25), 2, 0.07, "#6a9450")
		"lupin":
			var hues := [["#5a3aa8", "#a48ae8"], ["#b03a78", "#ee9ac0"], ["#3a5ac0", "#94b4f4"]]
			_stalks(4, 0.20, 0.52, 0.80, func(t: Vector3, a: float, _h: float) -> void:
				var hu: Array = hues[int(a) % 3]
				for k in 9:
					for j in 4:
						var b := a + TAU * float(j) / 4.0 + 0.8 * float(k)
						var s := 0.5 + 0.06 * float(k)
						leaf(t - Vector3(0, 0.034 * float(k), 0), Vector3(cos(b), 0.5, sin(b)), 0.052 * s, 0.034 * s, 0.4, lin(hu[0]), lin(hu[1]), PETAL, 1.0), 0)
			for i in 4:
				var p := _spot(0.2) + Vector3(0, rr(0.16, 0.3), 0)
				for k in 7:
					var a := TAU * float(k) / 7.0
					leaf(p, Vector3(cos(a), 0.3, sin(a)), 0.10, 0.026, 0.2, lin("#3e6a3a"), lin("#7aa25a"))
		"thistle":
			_stalks(3, 0.15, 0.50, 0.85, func(t: Vector3, a: float, _h: float) -> void:
				head(t, 7, 0.035, 0.03, 0.75, lin("#54743e"), lin("#7a9458"), lin("#7a9458"), 0.0, Vector3.ZERO, LEAF)
				head(t + Vector3(0, 0.020, 0), 11, 0.062, 0.014, 0.62, lin("#8a3a9a"), lin("#d48ae0"), lin("#a24ab0"), 0.016, Vector3(cos(a), 0, sin(a)) * 0.15), 5, 0.17, "#7a9068")
		"yarrow":
			_stalks(4, 0.20, 0.32, 0.55, func(t: Vector3, _a: float, _h: float) -> void:
				for k in 9:
					var b := 2.4 * float(k)
					var q := t + Vector3(cos(b), 0, sin(b)) * 0.020 * sqrt(float(k)) + Vector3(0, 0.006 * r(), 0)
					stem(t - Vector3(0, 0.05, 0), q, 0.002, 0.002, lin(DEEP), lin(GREEN))
					head(q, 5, 0.017, 0.015, 0.0, lin("#efe6d8"), lin("#ffffff"), lin("#e8d890"), 0.0), 3, 0.10, "#6f8a58")
		"marigold":
			_stalks(5, 0.18, 0.18, 0.34, func(t: Vector3, a: float, _h: float) -> void:
				head(t, 6, 0.044, 0.036, 0.22, lin("#e88a10"), lin("#ffc832"), lin("#b86a10"), 0.016, Vector3(cos(a), 0, sin(a)) * 0.3), 2, 0.11)
		"orchid":
			_stalks(4, 0.15, 0.24, 0.42, func(t: Vector3, a: float, _h: float) -> void:
				for k in 9:
					var b := a + 2.4 * float(k)
					head(t - Vector3(0, 0.017 * float(k), 0) + Vector3(cos(b), 0, sin(b)) * 0.012, 4, 0.028, 0.017, 0.2, lin("#b0408a"), lin("#f0a0d0"), lin("#f8e8f4"), 0.0, Vector3(cos(b), -0.2, sin(b)) * 2.5), 2, 0.15)
		"edelweiss":
			_stalks(6, 0.17, 0.08, 0.16, func(t: Vector3, _a: float, _h: float) -> void:
				head(t, 8, 0.038, 0.015, 0.05, lin("#dcdcc8"), lin("#fbfbf2"), lin("#d8c878"), 0.014), 1, 0.06, "#8a9a7a")
		"moonflower":
			_stalks(5, 0.20, 0.20, 0.42, func(t: Vector3, a: float, _h: float) -> void:
				head(t, 6, 0.055, 0.032, 0.42, lin("#7ac8e8"), lin("#e4fbff"), lin("#f8ffe0"), 0.014, Vector3(cos(a), 0, sin(a)) * 0.4, GLOW), 2, 0.12, "#5a8a7a")
		"lily":
			for i in 5:
				var a := TAU * float(i) / 5.0 + r()
				leaf(_spot(0.07), Vector3(cos(a), 1.1, sin(a)), 0.20, 0.085, 0.25, lin("#2f5c30"), lin("#6e9c4c"))
			_stalks(3, 0.10, 0.18, 0.25, func(t: Vector3, a: float, _h: float) -> void:
				for k in 6:
					head(t + Vector3(cos(a), 0, sin(a)) * 0.014 * float(k) - Vector3(0, 0.006 * float(k * k) * 0.6, 0), 5, 0.026, 0.017, 0.7, lin("#f8f8f2"), lin("#ffffff"), lin("#ffffff"), 0.0, Vector3(cos(a) * 1.2, -1.2, sin(a) * 1.2)), 0)
		"cotton":
			_stalks(6, 0.20, 0.26, 0.42, func(t: Vector3, a: float, _h: float) -> void:
				head(t, 8, 0.042, 0.024, 0.35, lin("#e8e4d8"), lin("#ffffff"), lin("#f4f0e6"), 0.018, Vector3(cos(a), 0.3, sin(a)) * 0.6), 0)
			for i in 6:
				blade(_spot(0.16), r() * TAU, rr(0.18, 0.32), 0.014, 0.10, lin("#5a5a30"), lin("#a0904e"))
		"deadstalk":
			for i in 8:
				blade(_spot(0.19), r() * TAU, rr(0.22, 0.56), 0.020, rr(0.05, 0.26), lin("#4e4232"), lin("#9a8664"), 0.7)
			_stalks(2, 0.10, 0.45, 0.70, func(t: Vector3, _a: float, _h: float) -> void:
				head(t, 7, 0.035, 0.012, 0.25, lin("#5a4632"), lin("#7e6648"), lin("#4a3626"), 0.012, Vector3.ZERO, LEAF), 1, 0.09, "#8a7452")
		"pebbles":
			for i in 7:
				var p := _spot(0.32)
				var s := rr(0.025, 0.065)
				var col := Color(1, 1, 1, 1) * rr(0.7, 1.25)
				col.a = 1.0
				for k in 5:
					var a1 := TAU * float(k) / 5.0
					var a2 := TAU * float(k + 1) / 5.0
					_tri(p + Vector3(cos(a1), 0, sin(a1)) * s, p + Vector3(s * 0.15, s * 0.8, 0), p + Vector3(cos(a2), 0, sin(a2)) * s,
						Vector3(cos((a1 + a2) * 0.5), 0.9, sin((a1 + a2) * 0.5)).normalized(), col, col, col, FLAT, 0.0)
		"sprout":                                          # seedling trees and saplings to the knee
			for s in 2:
				var p := _spot(0.15)
				var h := rr(0.32, 0.58)
				var top := p + Vector3(rr(-0.05, 0.05), h, rr(-0.05, 0.05))
				stem(p, top, 0.010, 0.005, lin("#5a4632"), lin("#6a6a3a"), 3, 0.6)
				for k in 9:
					var a := 2.4 * float(k) + float(s)
					leaf(p.lerp(top, 0.35 + 0.072 * float(k)), Vector3(cos(a), 0.45, sin(a)), 0.13 - 0.007 * float(k), 0.065, 0.2, lin("#467038"), lin("#92b452"), LEAF, 0.8)
		"saltwort":
			for i in 12:
				var p := _spot(0.2)
				stem(p, p * 1.25 + Vector3(0, rr(0.08, 0.18), 0), 0.014, 0.009, lin("#7a8a4a"), lin("#c0605a"), 4, 0.3)
		"succulent":
			for ring in 3:
				for i in 7:
					var a := TAU * (float(i) + 0.5 * float(ring)) / 7.0
					leaf(Vector3.ZERO, Vector3(cos(a), 0.35 + 0.6 * float(ring), sin(a)), 0.17 - 0.03 * float(ring), 0.055, 0.35, lin("#5a7a5e"), lin("#a8c094"), LEAF, 0.05)
