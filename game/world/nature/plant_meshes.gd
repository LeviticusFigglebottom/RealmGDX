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
var lite := false                     # the plant as it is drawn beyond LITE_FROM: a fraction of the triangles
var _k := 0


static func lin(hex: String, a := 0.0) -> Color:
	var q := Color(hex).srgb_to_linear()
	q.a = a
	return q


## Colours are the theme's (lands/nature_palette.json `plants`): by plant and place in its list, a hex or [r, g, b, a] linear.
static var _pal := {}
static var _pal_lock := Mutex.new()


static func palette() -> Dictionary:
	_pal_lock.lock()
	if _pal.is_empty():
		var raw: Variant = ThemeData.load_json("lands/nature_palette.json")
		_pal = raw if raw is Dictionary else {"plants": {}, "pieces": {}}
	_pal_lock.unlock()
	return _pal


static func pc(plant: String, i: int) -> Color:
	var e: Variant = ((palette()["plants"] as Dictionary)[plant] as Array)[i]
	if e is Array:
		return Color(e[0], e[1], e[2], e[3])
	return lin(String(e))


static func hx(plant: String, i: int) -> String:
	return String(((palette()["plants"] as Dictionary)[plant] as Array)[i])


## The light a plant of the deep gives off, by its name in the palette.
static func light(shade: String) -> Color:
	var e: Array = (palette()["lights"] as Dictionary)[shade]
	return Color(e[0], e[1], e[2], e[3])


static func dim(q: Color, k: float) -> Color:
	return Color(q.r * k, q.g * k, q.b * k, q.a)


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
	_tri(at, q, tip, n2, dim(col, 0.86), col.lerp(tipc, 0.4), tipc, kind, stiff, bend_y)


## A flower head: `count` petals round a small raised eye. `cup` 0 lies open, 1 stands closed like a bell.
func head(at: Vector3, count: int, len_m: float, w: float, cup: float, col: Color, tipc: Color, eye: Color, eye_r := 0.014, tilt := Vector3.ZERO, kind := PETAL) -> void:
	var up := (Vector3.UP + tilt).normalized()
	var a0 := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var b0 := up.cross(a0).normalized()
	var turn := r() * TAU
	if lite:                                              # from afar: fewer, broader petals and no eye
		w *= 1.9 * float(count) / float(mini(count, 5)) * 0.7
		count = mini(count, 5)
		eye_r = 0.0
	for i in count:
		var a := turn + TAU * float(i) / float(count)
		var out := a0 * cos(a) + b0 * sin(a)
		var d := (out * (1.0 - cup * 0.75) + up * (0.12 + cup)).normalized()
		var side := up.cross(out).normalized() * w * 0.5
		var belly := at + d * len_m * 0.58
		var tip := at + d * len_m - up * len_m * 0.08 * (1.0 - cup)
		var nrm := (up * (1.0 - cup * 0.6) - out * 0.25 + out * cup * 0.9).normalized()
		if lite:
			_tri(at, tip + side, tip - side, nrm, col, tipc, tipc, kind, 1.0, at.y)
			continue
		_tri(at, belly + side, belly - side, nrm, col, col, col, kind, 1.0, at.y)
		_tri(belly - side, belly + side, tip, nrm, col, col, tipc, kind, 1.0, at.y)
	if eye_r > 0.0:
		var top := at + up * eye_r * 1.2
		for i in 5:
			var a1 := TAU * float(i) / 5.0
			var a2 := TAU * float(i + 1) / 5.0
			var p1 := at + (a0 * cos(a1) + b0 * sin(a1)) * eye_r + up * 0.004
			var p2 := at + (a0 * cos(a2) + b0 * sin(a2)) * eye_r + up * 0.004
			_tri(p1, p2, top, (up + (p1 - at).normalized() * 0.5).normalized(), dim(eye, 0.8), dim(eye, 0.8), eye, kind, 1.0, at.y)


## A three-sided stem from a to b.
func stem(a: Vector3, b: Vector3, w0: float, w1: float, ca: Color, cb: Color, sides := 3, stiff := 1.0) -> void:
	var d := (b - a).normalized()
	var s := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.BACK).normalized()
	var t := d.cross(s).normalized()
	if sides <= 3:                                        # a stalk is a ribbon: no eye finds its other sides
		var tw := (s * cos(a.x * 91.0 + a.z * 57.0) + t * sin(a.x * 91.0 + a.z * 57.0)).normalized()
		var nr := (d.cross(tw) + Vector3(0, 0.6, 0)).normalized()
		_tri(a - tw * w0, b - tw * w1, a + tw * w0, nr, ca, cb, ca, LEAF, stiff)
		_tri(b - tw * w1, b + tw * w1, a + tw * w0, nr, cb, cb, ca, LEAF, stiff)
		return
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
		_tri(up1, peak, up2, (em * 0.3 + Vector3.UP).normalized(), top, dim(top, 1.12), top, kind, 0.0)
		_tri(lo1, lo2, c0 - Vector3(0, 0.004, 0), Vector3.DOWN, gill, gill, dim(gill, 0.7), kind, 0.0)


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
const KINDS := {"hang": 611, "rim_stones": 612, "hang_wood": 613, "bank_grass": 617, "bank_stones": 619, "bank_roots": 631, "wind_ridge": 641, "ice_crack": 643, "leaf_drift": 647,
	"grass": 11, "grass_far": 12, "tall": 13, "tall_far": 14, "sedge": 15, "clover": 16, "fern": 17, "bracken": 18,
	"heather": 19, "reed": 20, "cattail": 21, "wheat": 22, "crop": 23, "ivy": 24, "litter": 25, "needles": 26, "moss": 27,
	"caps_brown": 28, "caps_red": 29, "caps_glow": 30, "dock": 31, "nettle": 32, "bramble": 33,
	"daisy": 40, "buttercup": 41, "poppy": 42, "cornflower": 43, "bluebell": 44, "foxglove": 45, "cowslip": 46, "violet": 47,
	"anemone": 48, "lupin": 49, "thistle": 50, "yarrow": 51, "marigold": 52, "orchid": 53, "edelweiss": 54, "moonflower": 55,
	"lily": 56, "cotton": 57, "deadstalk": 58, "pebbles": 59, "sprout": 60, "saltwort": 61, "succulent": 62, "papyrus": 63, "sea_lavender": 64,
	"marram": 65, "sage": 66, "prickly_pear": 67, "paintbrush": 68, "fireweed": 69, "gentian": 70, "saxifrage": 71, "creeping_willow": 72, "reindeer_moss": 73, "frost_flower": 74, "feather_grass": 75, "red_grass": 76, "harebell": 77, "bog_asphodel": 78, "bilberry": 79, "flag_iris": 80, "sky_bell": 81, "asphodel": 82, "hartstongue": 83, "fen_lamp": 84, "flints": 85,
	# the plants only one land has
	"stubble": 116, "millet": 117, "cowberry": 86, "goldenrod": 87, "cones": 88, "ramsons": 89, "acorns": 90, "shelf_log": 91, "meadowsweet": 92, "water_mint": 93, "shells": 94, "peony": 95, "grape_bell": 96, "petal_drift": 97, "cloudberry": 98, "horsetail": 99, "labrador_tea": 100, "antler": 101, "glass_grass": 102, "moonwort": 103, "shard_bloom": 104, "ember_moss": 105, "rust_fern": 106, "ash_lily": 107, "rot_bell": 108, "puffsore": 109, "hanged_sun": 110, "heliconia": 111, "pitcher": 112, "taro": 113, "snow_lichen": 114, "frozen_reed": 115,
	"quaking_grass": 118, "knapweed": 119, "molehill": 120, "birch_bolete": 121, "wood_sorrel": 122, "birch_bark": 123, "mandrake": 124, "nightshade": 125, "stick_knot": 126, "herb_paris": 127, "cuckoo_pint": 128, "nurse_log": 129, "peat_stack": 130, "alpenrose": 131, "cairn": 132, "down_vetch": 133, "veil_cap": 134, "coral_fungus": 135, "giant_puffball": 136, "thyme": 137, "spurge": 138, "olive_fall": 139,
	"sundew": 140, "bogbean": 141, "wild_tulip": 142, "tumbleweed": 143, "termite_mound": 144, "spear_aloe": 145, "desert_melon": 146, "dune_bones": 147, "stone_wood": 148, "sulphur_flower": 149, "potsherds": 150, "fire_morel": 151, "char_stump": 152, "canary_bell": 153, "tree_leek": 154, "fog_bowl": 155, "barrel_cactus": 156, "cholla": 157, "cactus_ribs": 158, "oleander": 159, "date_fall": 160, "well_jar": 161, "float_stones": 162, "cloud_plume": 163, "maidenhair": 164, "snail_shells": 165, "arctic_poppy": 166, "black_iris": 167, "clay_lamp": 168, "spent_shafts": 169, "rust_cap": 170, "cyclamen": 171, "field_rose": 172, "water_lily": 173, "crowfoot": 174,
}



## The little bodies of nature_flier.gdshader, by its style number: z ahead, x across (UV.x is how far out on a wing).
static func flier(style: int) -> Array:
	if style == 12:                                    # blown snow: a strip, as the light's is
		return shaft()
	var m: RefCounted = (load("res://world/nature/plant_meshes.gd") as GDScript).new()
	m.call(&"_flier", style)
	return m.call(&"arrays")


## The blade of light of nature_shaft.gdshader: a strip, all of its shape in the shader.
static func shaft() -> Array:
	var m: RefCounted = (load("res://world/nature/plant_meshes.gd") as GDScript).new()
	var vv: PackedVector3Array = m.get(&"v")
	var nn: PackedVector3Array = m.get(&"n")
	var cc: PackedColorArray = m.get(&"c")
	var uu: PackedVector2Array = m.get(&"uv")
	var ii: PackedInt32Array = m.get(&"ix")
	for k in 5:
		for x in 2:
			vv.append(Vector3(float(x) - 0.5, float(k) * 0.25, 0.0))
			nn.append(Vector3.UP)
			cc.append(pc("fly", 0))
			uu.append(Vector2(float(x), float(k) * 0.25))
		if k > 0:
			var o := k * 2
			ii.append_array([o - 2, o - 1, o, o - 1, o + 1, o])
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = vv
	a[Mesh.ARRAY_NORMAL] = nn
	a[Mesh.ARRAY_COLOR] = cc
	a[Mesh.ARRAY_TEX_UV] = uu
	a[Mesh.ARRAY_INDEX] = ii
	return a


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
	var w := pc("fly", 0)
	var dark := pc("fly", 1)
	match style:
		0, 3:
			_wing(Vector3(0, 0, 0.012), Vector3(0.058, 0, 0.062), Vector3(0.070, 0, 0.004), w, pc("fly", 2), 1.0)
			_wing(Vector3(0, 0, 0.0), Vector3(0.050, 0, -0.004), Vector3(0.036, 0, -0.050), w, pc("fly", 3), 1.0)
			_wing(Vector3(0, 0.006, 0.040), Vector3(0.006, 0, 0.0), Vector3(0, 0.0, -0.045), dark, dark, 0.0)
		1:
			_wing(Vector3(0, 0.008, 0.012), Vector3(0.030, 0.006, 0.004), Vector3(0.024, 0.004, -0.016), pc("fly", 4) * 0.45, pc("fly", 4) * 0.45, 1.0)
			_wing(Vector3(0, 0.010, 0.022), Vector3(0.011, 0, 0.0), Vector3(0, 0.0, -0.026), w, dark, 0.0)
		2:
			_wing(Vector3(0, 0.004, 0.030), Vector3(0.082, 0, 0.044), Vector3(0.080, 0, 0.024), pc("fly", 5), pc("fly", 6), 0.5)
			_wing(Vector3(0, 0.004, 0.012), Vector3(0.076, 0, 0.010), Vector3(0.070, 0, -0.010), pc("fly", 5), pc("fly", 6), 0.5)
			_wing(Vector3(0, 0.006, 0.050), Vector3(0.006, 0, 0.02), Vector3(0, 0.0, -0.095), w, w, 0.0)
		5:
			for i in 7:
				var a := TAU * float(i) / 7.0
				var u := Vector3(cos(a), 0, sin(a))
				var s := Vector3(-u.z, 0, u.x) * 0.0022
				_tri(Vector3.ZERO - s, Vector3.ZERO + s, u * 0.030, Vector3.UP, w, w, w, 0.0)
		10:                                                # a frog: a wedge of a body on folded legs
			for sd2: float in [-1.0, 1.0]:
				_tri(Vector3(0, 0.055, 0.02), Vector3(0.038 * sd2, 0.02, -0.02), Vector3(0, 0.030, 0.062), Vector3(sd2, 0.8, 0.2).normalized(), w, w, w, 0.0)
				_tri(Vector3(0, 0.055, 0.02), Vector3(0, 0.022, -0.055), Vector3(0.038 * sd2, 0.02, -0.02), Vector3(sd2, 0.8, -0.3).normalized(), w, w, w, 0.0)
				_tri(Vector3(0.030 * sd2, 0.03, -0.02), Vector3(0.068 * sd2, 0.0, -0.045), Vector3(0.045 * sd2, 0.0, 0.02), Vector3(sd2, 0.5, 0).normalized(), w, w, w, 0.0)
				_tri(Vector3(0.012 * sd2, 0.045, 0.045), Vector3(0.022 * sd2, 0.062, 0.040), Vector3(0.024 * sd2, 0.045, 0.030), Vector3(sd2, 0.5, 0.5).normalized(), w, w, w, 0.0)
		11:                                                # a fish seen from above: a back and a tail
			for sd3: float in [-1.0, 1.0]:
				_tri(Vector3(0, 0, 0.13), Vector3(0.028 * sd3, 0, 0.03), Vector3(0, 0, -0.09), Vector3.UP, w, w, w, 0.0)
				_tri(Vector3(0, 0, -0.08), Vector3(0.035 * sd3, 0, -0.15), Vector3(0, 0, -0.12), Vector3.UP, w, w, w, 0.0)
		6, 7:
			var l := 0.036 if style == 6 else 0.058
			_wing(Vector3(0, 0, l), Vector3(l * 0.62, 0.004, 0), Vector3(0, 0, -l), w, w, 0.8)
		_:
			var q := 0.036 if style == 4 else (0.050 if style == 8 else 0.016)
			for i in 6:
				var a1 := TAU * float(i) / 6.0
				var a2 := TAU * float(i + 1) / 6.0
				_tri(Vector3.ZERO, Vector3(cos(a1), 0, sin(a1)) * q, Vector3(cos(a2), 0, sin(a2)) * q, Vector3.UP, w, w, w, 0.0)


const LITE := "~lite"


static func build(kind: String) -> Array:
	var m: RefCounted = (load("res://world/nature/plant_meshes.gd") as GDScript).new()
	m.set(&"lite", kind.ends_with(LITE))
	kind = kind.trim_suffix(LITE)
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


## A small round thing: a berry, a bud.
func gemlet(at: Vector3, rad: float, tone: Color) -> void:
	for k in 4:
		var a1 := TAU * float(k) / 4.0
		var a2 := TAU * float(k + 1) / 4.0
		var e1 := at + Vector3(cos(a1), 0, sin(a1)) * rad
		var e2 := at + Vector3(cos(a2), 0, sin(a2)) * rad
		var side := Vector3(cos((a1 + a2) * 0.5), 0.6, sin((a1 + a2) * 0.5)).normalized()
		_tri(e1, at + Vector3(0, rad, 0), e2, side, tone, tone, tone, PETAL, 0.5)
		_tri(e2, at - Vector3(0, rad, 0), e1, Vector3(side.x, -0.6, side.z).normalized(), dim(tone, 0.7), dim(tone, 0.7), dim(tone, 0.7), PETAL, 0.5)


func _stalks(count: int, rad: float, h0: float, h1: float, fn: Callable, leafy := 2, leaf_len := 0.10, green := "") -> void:
	for i in count:
		var p := _spot(rad)
		var h := rr(h0, h1)
		var a := r() * TAU
		var top := p + Vector3(cos(a) * h * 0.16, h, sin(a) * h * 0.16)
		stem(p, top, 0.007, 0.004, pc("green", 1), (lin(green) if green != "" else pc("green", 0)))
		for k in leafy:
			var t := (float(k) + 0.4) / float(leafy + 1)
			var la := a + 2.4 * float(k) + r()
			leaf(p.lerp(top, t * 0.8), Vector3(cos(la), 0.75, sin(la)), leaf_len * rr(0.8, 1.2), leaf_len * 0.34, 0.25, pc("green", 1), (lin(green) if green != "" else pc("green", 0)), LEAF, 1.0)
		fn.call(top, a, h)


func _make(kind: String) -> void:
	var g0 := pc("grass", 0)              # a blade's foot and tip, over the turf's own colour
	var g1 := pc("grass", 1)
	match kind:
		"hang", "hang_wood":
			# What hangs over a step of the ground: its lip is at 0, the drop toward +x goes down to -0.5. Turf that has
			# grown out over the edge, moss under it, roots that show in the bank.
			var wood := kind == "hang_wood"
			for i in 13:
				var z0 := lerpf(-0.24, 0.24, float(i) / 12.0) + rr(-0.02, 0.02)
				var fall := rr(0.12, 0.44) * (0.85 if wood else 1.0)
				var a := Vector3(rr(-0.10, -0.04), 0.012, z0)
				var b := Vector3(rr(0.04, 0.08), rr(-0.01, 0.03), z0 + rr(-0.02, 0.02))
				var e := Vector3(rr(0.05, 0.10), -fall, z0 + rr(-0.05, 0.05))
				var w := rr(0.018, 0.034)
				# The turf's own colour, darker down the drop, so a lip is grown over and never outlined.
				var ca := dim(g1, 0.82)
				var cb := dim(g1, 0.92)
				_tri(a - Vector3(0, 0, w), b, a + Vector3(0, 0, w), Vector3(0.1, 1, 0).normalized(), ca, cb, ca, LEAF, 0.0)
				_tri(b - Vector3(0, 0, w), e, b + Vector3(0, 0, w), Vector3(0.35, 1.0, 0).normalized(), cb, dim(g0, 0.7), cb, LEAF, 0.0)
			for i in (6 if wood else 8):
				var yaw := rr(-0.9, 0.9)
				blade(Vector3(rr(-0.08, 0.05), 0.0, rr(-0.24, 0.24)), yaw, rr(0.10, 0.22), 0.030, rr(0.16, 0.30), g0, g1)
			for i in (4 if wood else 2):
				var z1 := rr(-0.22, 0.22)
				var p0 := Vector3(0.0, -rr(0.02, 0.10), z1)
				var p1 := p0 + Vector3(rr(0.06, 0.12), -rr(0.10, 0.18), rr(-0.08, 0.08))
				var p2 := p1 + Vector3(rr(-0.03, 0.05), -rr(0.10, 0.24), rr(-0.07, 0.07))
				stem(p0, p1, 0.015, 0.010, pc("mould", 0), pc("mould", 0), 3, 0.0)
				stem(p1, p2, 0.010, 0.004, pc("mould", 0), pc("mould", 0), 3, 0.0)
		"bank_grass":
			# Long grass on a steep bank: it leaves the slope upward, leans out and lies down over it. Made for a fall of one in one toward +x;
			# its height is stretched to the bank's own fall where it is put.
			for i in 15:
				var a := Vector3(rr(-0.16, 0.10), 0.0, rr(-0.27, 0.27))
				a.y = -a.x - 0.03
				var far := rr(0.34, 0.68)
				var side := rr(-0.14, 0.14)
				var up := rr(0.13, 0.25)
				var b := a + Vector3(far * 0.30, up, side * 0.3)
				var d := a + Vector3(far * 0.70, up * 0.72 - far * 0.42, side * 0.7)
				var e := a + Vector3(far, 0.035 - far, side)
				var w := Vector3(0, 0, rr(0.013, 0.022))
				var nm := Vector3(0.45, 1.0, 0.0).normalized()
				# (The turf's own colour, a little lighter to the tip: a bank is grown over and never spotted.)
				var c0 := dim(g1, 0.68)
				var c1 := dim(g1, 0.84)
				var c2 := dim(g1, rr(0.92, 1.06))
				_tri(a - w, b - w, a + w, nm, c0, c1, c0, LEAF, 0.2)
				_tri(a + w, b - w, b + w, nm, c0, c1, c1, LEAF, 0.4)
				_tri(b - w, d - w * 0.8, b + w, nm, c1, c2, c1, LEAF, 0.6)
				_tri(b + w, d - w * 0.8, d + w * 0.8, nm, c1, c2, c2, LEAF, 0.6)
				_tri(d - w * 0.8, e, d + w * 0.8, nm, c2, c2, c2, LEAF, 0.6)
		"bank_stones":
			# Stones the stream has rolled and left at its edge, dark as high as it wets them. None higher than a foot steps over.
			for i in 6:
				var p := _spot(0.42)
				var s := rr(0.09, 0.22) * (1.5 if i == 0 else 1.0)
				var tall := s * rr(0.45, 0.62)
				var yaw := r() * TAU
				var tone := pc("bank_stones", 0).lerp(pc("bank_stones", 1), r())
				var wet := tone.lerp(pc("bank_stones", 2), 0.72)
				var rings: Array = []
				for lay: Vector2 in [Vector2(0.86, -0.10), Vector2(1.0, tall * 0.42), Vector2(0.62, tall * 0.88)]:
					var ring: Array[Vector3] = []
					for k in 7:
						var t := TAU * float(k) / 7.0
						var o := Vector3(cos(t) * s * lay.x * (1.0 + 0.10 * sin(t * 3.0 + yaw)), lay.y, sin(t) * s * 0.74 * lay.x * (1.0 + 0.08 * sin(t * 2.0 - yaw)))
						ring.append(p + o.rotated(Vector3.UP, yaw))
					rings.append(ring)
				var top := p + Vector3(0, tall, 0)
				for k in 7:
					var k2 := posmod(k + 1, 7)
					for l in 2:
						var q0: Vector3 = rings[l][k]
						var q1: Vector3 = rings[l][k2]
						var q2: Vector3 = rings[l + 1][k]
						var q3: Vector3 = rings[l + 1][k2]
						var nm := ((q0 + q1) * 0.5 - p) * Vector3(1, 0, 1)
						nm = (nm.normalized() + Vector3(0, 0.25 + 0.7 * float(l), 0)).normalized()
						var ca := wet if l == 0 else wet.lerp(tone, 0.55)
						var cb := wet.lerp(tone, 0.55) if l == 0 else tone
						_tri(q0, q2, q1, nm, ca, cb, ca, FLAT, 0.0)
						_tri(q1, q2, q3, nm, ca, cb, cb, FLAT, 0.0)
					_tri(rings[2][k], top, rings[2][k2], Vector3(0, 1, 0), tone, tone, tone, FLAT, 0.0)
		"bank_roots":
			# Roots of the trees above, washed out of the bank: they come out of the earth, bow and go down to the water (toward +x).
			for i in 5:
				var z0 := lerpf(-0.34, 0.34, float(i) / 4.0) + rr(-0.06, 0.06)
				var thick := rr(0.018, 0.042)
				var at := Vector3(rr(-0.30, -0.16), rr(0.10, 0.26), z0)
				var way := rr(-0.10, 0.10)
				var steps := 5
				for k in steps:
					var t := float(k + 1) / float(steps)
					var to := Vector3(lerpf(-0.22, 0.42, t), 0.26 * (1.0 - t) + 0.13 * sin(t * PI) - 0.16 * t, z0 + way * t + 0.03 * sin(t * 7.0 + float(i)))
					stem(at, to, thick * lerpf(1.0, 0.45, t - 0.2), thick * lerpf(1.0, 0.45, t), pc("bank_roots", 0).lerp(pc("bank_roots", 2), t * 0.7), pc("bank_roots", 1).lerp(pc("bank_roots", 2), t * 0.7), 4, 0.0)
					at = to
		"rim_stones":
			# Two or three stones sunk in the rim of a cut, one of them over its edge; the drop is toward +x. The rock's own colour.
			for i in 3:
				var half := Vector3(rr(0.10, 0.17), rr(0.07, 0.13), rr(0.11, 0.19)) * (1.0 if i == 0 else rr(0.55, 0.85))
				var at := Vector3([0.03, -0.14, -0.05][i] + rr(-0.03, 0.03), half.y * rr(0.1, 0.45), [0.0, 0.30, -0.33][i] + rr(-0.05, 0.05))
				var turn := Basis(Vector3(rr(-0.3, 0.3), 1.0, rr(-0.3, 0.3)).normalized(), rr(-0.5, 0.5))
				var tone := rr(0.85, 1.05)
				for q in 6:
					var nrm := Vector3.ZERO
					nrm[q >> 1] = 1.0 if q % 2 == 0 else -1.0
					var e1 := Vector3.ZERO
					e1[((q >> 1) + 1) % 3] = 1.0
					var e2 := nrm.cross(e1)
					var cor: Array[Vector3] = []
					for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
						var w := nrm + e1 * s.x + e2 * s.y
						var taper := 0.78 if w.y > 0.0 else 1.0          # broken, not sawn: narrower at its top
						cor.append(at + turn * (Vector3(w.x * taper, w.y, w.z * taper) * half))
					var g := tone * (1.0 if nrm.y > 0.5 else 0.8)
					var col := Color(g, g, g, 1.0)
					_tri(cor[0], cor[1], cor[2], turn * nrm, col, col, col, FLAT, 0.0)
					_tri(cor[0], cor[2], cor[3], turn * nrm, col, col, col, FLAT, 0.0)
		"grass":
			_tuft(13, 0.27, 0.13, 0.34, 0.030, 0.55, g0, g1)
		"grass_far":
			_tuft(6, 0.36, 0.17, 0.33, 0.072, 0.55, g0, g1)
		"tall":
			_tuft(9, 0.20, 0.34, 0.66, 0.026, 0.42, g0, pc("tall", 0))
			for i in 4:                                    # a few seed heads above the leaves
				var p := _spot(0.13)
				var a := r() * TAU
				var h := rr(0.62, 0.86)
				var top := p + Vector3(cos(a) * h * 0.24, h, sin(a) * h * 0.24)
				stem(p, top, 0.005, 0.003, g0, pc("tall", 1))
				var d := Vector3(cos(a) * 0.45, 1.0, sin(a) * 0.45)
				leaf(top - d * 0.03, d, 0.15, 0.026, 0.4, pc("tall", 2), pc("tall", 3))
		"tall_far":
			_tuft(6, 0.28, 0.40, 0.74, 0.060, 0.40, g0, pc("tall_far", 0))
		"sedge":
			_tuft(15, 0.10, 0.30, 0.56, 0.022, 0.95, pc("sedge", 0), pc("sedge", 1))
		"clover":
			for i in 11:
				var p := _spot(0.26)
				var h := rr(0.045, 0.10)
				var t := p + Vector3(0, h, 0)
				stem(p, t, 0.003, 0.003, pc("green", 1), pc("green", 1))
				for k in 3:
					var a := TAU * float(k) / 3.0 + float(i)
					leaf(t, Vector3(cos(a), 0.28, sin(a)), 0.048, 0.044, 0.22, pc("clover", 0), pc("clover", 1))
			for i in 3:
				var p := _spot(0.22)
				var t := p + Vector3(0, rr(0.11, 0.15), 0)
				stem(p, t, 0.003, 0.003, pc("green", 1), pc("green", 0))
				head(t, 7, 0.026, 0.017, 0.62, pc("clover", 2), pc("clover", 3), pc("clover", 4), 0.012)
		"fern", "bracken":
			var big := kind == "bracken"
			var fronds := (7 if big else 8) if not lite else 6
			for i in fronds:
				var a := TAU * float(i) / float(fronds) + rr(-0.25, 0.25)
				var length := rr(0.62, 0.86) if big else rr(0.40, 0.60)
				var rise := rr(0.55, 0.8) if big else rr(0.42, 0.62)
				var out := Vector3(cos(a), 0.0, sin(a))
				var side := Vector3(-out.z, 0.0, out.x)
				var c0 := pc("fern", 0) if not big else pc("fern", 1)
				var c1 := pc("fern", 2) if not big else pc("fern", 3)
				var prev := Vector3.ZERO
				var N := (12 if big else 10) if not lite else 3      # a frond is many narrow leaflets, not a few broad ones
				for k in range(1, N + 1):
					var t := float(k) / float(N)
					var q := out * length * t + Vector3(0, rise * length * (1.9 * t - 1.55 * t * t), 0)
					stem(prev, q, 0.006 * (1.2 - t), 0.006 * (1.1 - t), c0, c0)
					var w := length * 0.36 * sin(PI * minf(0.12 + t * 0.86, 1.0))
					if k < N:
						for s: float in [-1.0, 1.0]:
							leaf(q, side * s + out * 0.55 + Vector3(0, 0.10, 0), w, w * ((0.25 if big else 0.30) if not lite else 1.05), 0.12, c0.lerp(c1, t * 0.5), c1)
					else:
						leaf(prev, q - prev, length * 0.18, 0.05, 0.1, c1, c1)
					prev = q
		"heather":
			for i in (15 if not lite else 9):
				var p := _spot(0.20)
				var a := atan2(p.z, p.x) + rr(-0.4, 0.4)
				var h := rr(0.16, 0.33)
				var top := p + Vector3(cos(a) * h * 0.42, h, sin(a) * h * 0.42)
				stem(p, top, 0.007, 0.004, pc("heather", 0), pc("heather", 1), 3, 0.5)
				var hue := pc("heather", 2).lerp(pc("heather", 3), r())
				for k in (5 if not lite else 3):
					var q := p.lerp(top, 0.42 + (0.145 if not lite else 0.27) * float(k))
					var b := a + 2.2 * float(k)
					leaf(q, Vector3(cos(b), 0.9, sin(b)), 0.058 if not lite else 0.095, 0.036 if not lite else 0.06, 0.35, dim(hue, 0.71), hue, PETAL, 0.5)
		"reed":
			for i in 12:
				var p := _spot(0.26)
				blade(p, r() * TAU, rr(0.9, 1.7), 0.040, rr(0.1, 0.42), pc("reed", 0), pc("reed", 1), 0.55)
			for i in 4:
				var p := _spot(0.20)
				var a := r() * TAU
				var h := rr(1.5, 1.95)
				var top := p + Vector3(cos(a) * 0.13, h, sin(a) * 0.13)
				stem(p, top, 0.010, 0.006, pc("reed", 2), pc("reed", 3), 3, 0.5)
				for k in 5:
					var b := a + rr(-0.7, 0.7)
					leaf(top - Vector3(0, 0.03 * float(k), 0), Vector3(cos(b), 0.9 - 0.15 * float(k), sin(b)), 0.19, 0.03, 0.3, pc("reed", 4), pc("reed", 5), LEAF, 0.5)
		"cattail":
			for i in 9:
				blade(_spot(0.16), r() * TAU, rr(0.8, 1.45), 0.036, rr(0.05, 0.25), pc("cattail", 0), pc("cattail", 1), 0.5)
			for i in 4:
				var p := _spot(0.14)
				var h := rr(1.15, 1.6)
				var top := p + Vector3(rr(-0.06, 0.06), h, rr(-0.06, 0.06))
				stem(p, top, 0.012, 0.009, pc("cattail", 2), pc("cattail", 3), 4, 0.45)      # round: a ribbon seen from its edge left the head in the air
				var up := (top - p).normalized()
				stem(top - up * 0.225, top - up * 0.19, 0.012, 0.026, pc("cattail", 4), pc("cattail", 4), 6, 0.45)
				stem(top - up * 0.19, top - up * 0.045, 0.026, 0.025, pc("cattail", 4), pc("cattail", 5), 6, 0.45)
				stem(top - up * 0.045, top - up * 0.01, 0.025, 0.008, pc("cattail", 5), pc("cattail", 5), 6, 0.45)
				stem(top - Vector3(0, 0.02, 0), top + Vector3(0, 0.09, 0), 0.006, 0.002, pc("cattail", 6), pc("cattail", 7), 3, 0.45)
		"wall_moss":                                        # a hanging mat for a wet wall: its back on z = 0, it grows toward +z
			for i in 26:
				var x := rr(-0.55, 0.55)
				var y := rr(-0.42, 0.42) * sqrt(maxf(1.0 - x * x / 0.36, 0.05))
				var rad := rr(0.07, 0.15)
				var tone := pc("moss", 0).lerp(pc("moss", 1), r())
				var high := Vector3(x, y, rad * 0.42)
				for k in 6:
					var a1 := TAU * float(k) / 6.0
					var a2 := TAU * float(k + 1) / 6.0
					_tri(Vector3(x + cos(a1) * rad, y + sin(a1) * rad, 0.004), high, Vector3(x + cos(a2) * rad, y + sin(a2) * rad, 0.004), Vector3(cos((a1 + a2) * 0.5), sin((a1 + a2) * 0.5), 1.1).normalized(), dim(tone, 0.6), tone, dim(tone, 0.6), FLAT, 0.0)
			for i in 34:                                    # and threads that hang from it, longer in the middle
				var x2 := rr(-0.5, 0.5)
				var from := Vector3(x2, rr(-0.35, 0.10), rr(0.02, 0.06))
				leaf(from, Vector3(rr(-0.06, 0.06), -1.0, rr(0.0, 0.10)), rr(0.14, 0.50) * (1.2 - absf(x2)), 0.013, 0.1, dim(pc("moss", 0), 0.8), pc("moss", 1), FLAT, 0.0)
		"papyrus":
			for i in 5:
				var p := _spot(0.20)
				var a := r() * TAU
				var h := rr(1.55, 2.35)
				var top := p + Vector3(cos(a) * h * 0.10, h, sin(a) * h * 0.10)
				stem(p, top, 0.016, 0.010, pc("papyrus", 0), pc("papyrus", 1), 3, 0.5)
				for k in 20:                                # the mop: thin rays that rise, then hang by their tips
					var b := TAU * (float(k) + r() * 0.6) / 20.0
					var out := Vector3(cos(b), 0.0, sin(b))
					var l := rr(0.20, 0.32)
					var mid := top + out * l * 0.55 + Vector3(0, l * rr(0.12, 0.70), 0)
					stem(top, mid, 0.008, 0.007, pc("papyrus", 1), pc("papyrus", 2), 3, 0.6)
					leaf(mid, (out + Vector3(0, rr(-0.55, 0.05), 0)).normalized(), l * 0.62, 0.022, 0.4, pc("papyrus", 2), pc("papyrus", 3))
			_tuft(7, 0.18, 0.35, 0.80, 0.030, 0.45, pc("papyrus", 0), pc("papyrus", 1))
		"sea_lavender":
			for i in 7:
				var a := TAU * float(i) / 7.0 + rr(-0.2, 0.2)
				leaf(Vector3.ZERO, Vector3(cos(a), 0.30, sin(a)), rr(0.10, 0.15), 0.034, 0.3, pc("sea_lavender", 0), pc("sea_lavender", 1))
			for i in 4:                                    # wiry sprays, flat-topped, set with small papery flowers
				var p := _spot(0.06)
				var a := r() * TAU
				var h := rr(0.17, 0.27)
				var fork := p + Vector3(cos(a) * h * 0.25, h * 0.6, sin(a) * h * 0.25)
				stem(p, fork, 0.006, 0.004, pc("sea_lavender", 1), pc("sea_lavender", 1), 3, 0.5)
				for k in 4:
					var b := a + rr(-1.5, 1.5)
					var tip := fork + Vector3(cos(b) * 0.11, h * rr(0.35, 0.55), sin(b) * 0.11)
					stem(fork, tip, 0.004, 0.002, pc("sea_lavender", 1), pc("sea_lavender", 1), 3, 0.5)
					for q in 4:
						var e := r() * TAU
						leaf(tip - Vector3(0, 0.018 * float(q), 0), Vector3(cos(e), 0.7, sin(e)), 0.034, 0.024, 0.4, pc("sea_lavender", 2), pc("sea_lavender", 3), PETAL, 1.0)
		"marram":                                           # stiff sand grass in arching tufts, with a few pale ears
			_tuft(16, 0.10, 0.45, 0.85, 0.020, 0.75, pc("marram", 0), pc("marram", 1))
			for i in 3:
				var p := _spot(0.07)
				var a := r() * TAU
				var top := p + Vector3(cos(a) * 0.15, rr(0.75, 1.0), sin(a) * 0.15)
				stem(p, top, 0.006, 0.004, pc("marram", 0), pc("marram", 1), 3, 0.5)
				leaf(top - Vector3(0, 0.05, 0), Vector3(cos(a) * 0.2, 1.0, sin(a) * 0.2), 0.20, 0.022, 0.4, pc("marram", 1), pc("marram", 2))
		"sage":                                             # a low silver bush, violet spikes over it
			for i in 26:
				var a := r() * TAU
				var at := Vector3(cos(a), 0, sin(a)) * rr(0.02, 0.16) + Vector3(0, rr(0.04, 0.24), 0)
				leaf(at, Vector3(cos(a), rr(0.4, 1.3), sin(a)), rr(0.08, 0.13), 0.034, 0.3, pc("sage", 0), pc("sage", 1), PETAL, 0.6)
			_stalks(5, 0.14, 0.38, 0.55, func(t: Vector3, a: float, _h: float) -> void:
				for k in 6:
					for j in 3:
						var b := a + TAU * float(j) / 3.0 + 0.9 * float(k)
						leaf(t - Vector3(0, 0.032 * float(k), 0), Vector3(cos(b), 0.6, sin(b)), 0.030, 0.020, 0.4, pc("sage", 2), pc("sage", 3), PETAL, 1.0), 0, 0.1, hx("sage", 4))
		"prickly_pear":                                     # flat pads one on the other, spined at the rim by their colour, a flower on the highest
			for i in 3:
				var foot := _spot(0.14)
				var a := r() * TAU
				var flat := Vector3(cos(a), 0, sin(a))
				var face := Vector3(-flat.z, 0, flat.x)
				var c0 := foot + Vector3(0, 0.12, 0)
				for k in 3:
					var ph := rr(0.10, 0.14)
					var pw := ph * 0.68
					var mid := c0 if k == 0 else c0 + flat * (0.11 if k == 1 else -0.10) + Vector3(0, rr(0.17, 0.22), 0)
					for sgn: float in [-1.0, 1.0]:
						for j in 8:
							var a1 := TAU * float(j) / 8.0
							var a2 := TAU * float(j + 1) / 8.0
							var e1 := mid + flat * cos(a1) * pw + Vector3(0, sin(a1) * ph, 0)
							var e2 := mid + flat * cos(a2) * pw + Vector3(0, sin(a2) * ph, 0)
							var hub := mid + face * sgn * 0.026
							_tri(e1, hub, e2, (face * sgn + (e1 + e2 - mid * 2.0).normalized() * 0.4).normalized(), pc("prickly_pear", 0), pc("prickly_pear", 1), pc("prickly_pear", 0), PETAL, 0.05)
					if k > 0:
						var crown_at := mid + Vector3(0, ph, 0)
						if r() < 0.6:
							head(crown_at, 7, 0.045, 0.026, 0.8, pc("prickly_pear", 2), pc("prickly_pear", 3), pc("prickly_pear", 3))
						else:
							leaf(crown_at, Vector3(0, 1, 0), 0.05, 0.034, 0.5, pc("prickly_pear", 4), pc("prickly_pear", 4), PETAL, 0.05)
		"paintbrush":                                       # scarlet brushes on red-brown stalks
			_stalks(5, 0.14, 0.26, 0.42, func(t: Vector3, a: float, _h: float) -> void:
				for k in 5:
					for j in 4:
						var b := a + TAU * float(j) / 4.0 + 0.7 * float(k)
						leaf(t - Vector3(0, 0.024 * float(k), 0), Vector3(cos(b), 1.5, sin(b)), 0.052, 0.018, 0.3, pc("paintbrush", 2), pc("paintbrush", 3), PETAL, 1.0), 3, 0.09, hx("paintbrush", 1))
		"fireweed":                                         # the first to come after a fire: tall spires of rose, open below, in bud above
			_stalks(3, 0.13, 0.85, 1.25, func(t: Vector3, a: float, h: float) -> void:
				for k in 11:
					var low := float(k) / 10.0
					var at := t - Vector3(0, h * 0.036 * float(k), 0)
					for j in (2 if k < 4 else 4):
						var b := a + TAU * float(j) / 4.0 + 1.1 * float(k)
						leaf(at, Vector3(cos(b), 0.35, sin(b)), lerpf(0.022, 0.062, low), lerpf(0.012, 0.040, low), 0.3, pc("fireweed", 2), pc("fireweed", 3), PETAL, 1.0), 7, 0.13, hx("fireweed", 4))
		"gentian":                                          # deep blue trumpets, low over a mat of leaves
			for i in 12:
				var p := _spot(0.13)
				var a := r() * TAU
				leaf(p, Vector3(cos(a), 0.25, sin(a)), 0.055, 0.026, 0.25, pc("gentian", 0), pc("gentian", 1))
			for i in 7:
				var p := _spot(0.12)
				var h := rr(0.05, 0.09)
				stem(p, p + Vector3(0, h, 0), 0.006, 0.012, pc("gentian", 0), pc("gentian", 2), 4, 0.4)
				head(p + Vector3(0, h, 0), 5, 0.034, 0.030, 0.55, pc("gentian", 2), pc("gentian", 3), pc("gentian", 4), 0.007)
		"saxifrage":                                        # a tight green cushion in the stones, sown with small pink stars
			for i in 5:
				var p := _spot(0.12)
				var rad := rr(0.05, 0.09)
				for k in 7:
					var a1 := TAU * float(k) / 7.0
					var a2 := TAU * float(k + 1) / 7.0
					var g := pc("saxifrage", 0).lerp(pc("saxifrage", 1), r())
					_tri(p + Vector3(cos(a1), 0, sin(a1)) * rad, p + Vector3(0, rad * 0.6, 0), p + Vector3(cos(a2), 0, sin(a2)) * rad, Vector3(cos((a1 + a2) * 0.5), 1.1, sin((a1 + a2) * 0.5)).normalized(), dim(g, 0.65), g, dim(g, 0.65), FLAT, 0.0)
				for k in 3:
					var a := r() * TAU
					var q := p + Vector3(cos(a), 0, sin(a)) * rad * rr(0.1, 0.7)
					stem(q + Vector3(0, rad * 0.3, 0), q + Vector3(0, rad * 0.5 + 0.04, 0), 0.003, 0.002, pc("saxifrage", 1), pc("saxifrage", 1), 3, 0.3)
					head(q + Vector3(0, rad * 0.5 + 0.04, 0), 5, 0.017, 0.013, 0.3, pc("saxifrage", 2), pc("saxifrage", 3), pc("saxifrage", 4), 0.004)
		"creeping_willow":                                     # a tree a hand high: wood that creeps, round leaves half turned to rust, upright catkins
			for i in 5:
				var a := TAU * float(i) / 5.0 + rr(-0.4, 0.4)
				var last := Vector3(0, 0.012, 0)
				for k in 3:
					a += rr(-0.5, 0.5)
					var next := last + Vector3(cos(a) * 0.10, rr(-0.004, 0.012), sin(a) * 0.10)
					stem(last, next, 0.010 - 0.002 * float(k), 0.008 - 0.002 * float(k), pc("creeping_willow", 0), pc("creeping_willow", 0), 3, 0.0)
					for j in 4:
						var b := r() * TAU
						leaf(last.lerp(next, r()), Vector3(cos(b), rr(0.3, 0.9), sin(b)), 0.042, 0.032, 0.2, dim(pc("creeping_willow", 1), 0.75), pc("creeping_willow", 1).lerp(pc("creeping_willow", 2), r()), PETAL, 0.2)
					last = next
				stem(last, last + Vector3(0, 0.05, 0), 0.008, 0.005, pc("creeping_willow", 3), pc("creeping_willow", 3), 5, 0.1)
		"reindeer_moss":                                    # lichen like small pale corals, crisp and branching
			for i in 9:
				var p := _spot(0.20)
				var s := rr(0.05, 0.10)
				for k in 9:
					var a := TAU * float(k) / 9.0 + r()
					var way := Vector3(cos(a), rr(0.5, 1.8), sin(a)).normalized()
					stem(p, p + way * s, 0.006, 0.004, pc("reindeer_moss", 0), pc("reindeer_moss", 1), 3, 0.0)
					leaf(p + way * s * 0.8, (way + Vector3(cos(a + 1.3), 0.2, sin(a + 1.3)) * 0.7).normalized(), s * 0.5, 0.010, 0.2, pc("reindeer_moss", 1), pc("reindeer_moss", 1), FLAT, 0.0)
		"wind_ridge":
			# What the wind has cut out of old snow: long low tongues that lie its way (+x), steep to it and running out behind.
			for i in 3:
				var o := Vector3(rr(-0.45, 0.45), -0.03, (float(i) - 1.0) * 0.42 + rr(-0.1, 0.1))
				var long := rr(0.7, 1.35)
				var high := rr(0.07, 0.16)
				var wide := rr(0.10, 0.20)
				var top0 := pc("wind_ridge", 1)
				var low0 := pc("wind_ridge", 0)
				var prev: Array[Vector3] = []
				for k in 7:
					var t := float(k) / 6.0
					var up := high * (smoothstep(0.0, 0.16, t) * (1.0 - t * t))
					var w := wide * (0.35 + 0.65 * sin(PI * minf(t * 1.25 + 0.06, 1.0)))
					var x := o.x + (t - 0.4) * long
					var bow := 0.05 * sin(t * 5.0 + float(i) * 2.0)
					var now: Array[Vector3] = [Vector3(x, o.y, o.z + bow - w), Vector3(x + 0.03, o.y + 0.03 + up, o.z + bow - w * 0.15), Vector3(x, o.y, o.z + bow + w * 0.8)]
					if k > 0:
						for s in 2:
							var nm := (prev[s + 1] - prev[s]).cross(now[s] - prev[s]).normalized()
							nm = nm if nm.y > 0.0 else -nm
							var c0 := top0 if s == 1 else low0
							var c1 := low0 if s == 1 else top0
							_tri(prev[s], now[s], prev[s + 1], nm, c0, c0, c1, FLAT, 0.0)
							_tri(prev[s + 1], now[s], now[s + 1], nm, c1, c0, c1, FLAT, 0.0)
					prev = now
		"ice_crack":
			# A crack in the ice, no broader than a hand: deep blue, a white lip on either side.
			var at := Vector3(-0.95, 0.03, rr(-0.2, 0.2))
			for k in 6:
				var to := at + Vector3(rr(0.24, 0.40), 0.0, rr(-0.16, 0.16))
				var w0 := 0.045 * sin(PI * (float(k) + 0.15) / 6.3)
				var w1 := 0.045 * sin(PI * (float(k) + 1.15) / 6.3)
				var side := Vector3(-(to.z - at.z), 0, to.x - at.x).normalized()
				_tri(at - side * w0, to - side * w1, at + side * w0, Vector3.UP, pc("ice_crack", 0), pc("ice_crack", 0), pc("ice_crack", 0), FLAT, 0.0)
				_tri(at + side * w0, to - side * w1, to + side * w1, Vector3.UP, pc("ice_crack", 0), pc("ice_crack", 0), pc("ice_crack", 0), FLAT, 0.0)
				for e: float in [-1.0, 1.0]:
					var a0 := at + side * w0 * e
					var a1 := to + side * w1 * e
					var out := side * e * 0.05
					_tri(a0, a1, a0 + out + Vector3(0, -0.05, 0), Vector3.UP, pc("ice_crack", 1), pc("ice_crack", 1), pc("ice_crack", 1), FLAT, 0.0)
					_tri(a1, a1 + out + Vector3(0, -0.05, 0), a0 + out + Vector3(0, -0.05, 0), Vector3.UP, pc("ice_crack", 1), pc("ice_crack", 1), pc("ice_crack", 1), FLAT, 0.0)
				at = to
		"frost_flower":                                     # rosettes of thin ice, grown out of the cold in a night
			for i in 4:
				var p := _spot(0.19)
				var s := rr(0.05, 0.10)
				for ring in 3:
					for k in 8:
						var a := TAU * (float(k) + 0.5 * float(ring)) / 8.0
						leaf(p, Vector3(cos(a), 0.25 + 0.7 * float(ring), sin(a)), s * (1.0 - 0.2 * float(ring)), s * 0.24, 0.3, pc("frost_flower", 0), pc("frost_flower", 1), FLAT, 0.0)
		"feather_grass":                                    # long silver plumes that lie over in the wind
			_tuft(12, 0.10, 0.25, 0.50, 0.014, 0.7, pc("feather_grass", 0), pc("feather_grass", 1))
			for i in 9:
				var p := _spot(0.09)
				var a := r() * TAU
				var h := rr(0.50, 0.75)
				var top := p + Vector3(cos(a) * h * 0.18, h, sin(a) * h * 0.18)
				stem(p, top, 0.005, 0.003, pc("feather_grass", 0), pc("feather_grass", 1), 3, 0.8)
				var way := Vector3(cos(a), 0.9, sin(a)).normalized()
				leaf(top, way, 0.20, 0.022, 0.2, pc("feather_grass", 1), pc("feather_grass", 2), PETAL, 1.0)
				leaf(top + way * 0.17, Vector3(cos(a), 0.05, sin(a)), 0.22, 0.018, 0.2, pc("feather_grass", 2), pc("feather_grass", 2), PETAL, 1.0)
		"red_grass":                                        # the savanna's tall grass, its nodding ears rust red
			_tuft(12, 0.14, 0.45, 0.85, 0.022, 0.5, pc("red_grass", 0), pc("red_grass", 1))
			for i in 6:
				var p := _spot(0.11)
				var a := r() * TAU
				var h := rr(0.85, 1.25)
				var top := p + Vector3(cos(a) * h * 0.14, h, sin(a) * h * 0.14)
				stem(p, top, 0.006, 0.004, pc("red_grass", 0), pc("red_grass", 1), 3, 0.7)
				for k in 5:
					var b := a + rr(-1.2, 1.2)
					leaf(top - Vector3(0, 0.05 * float(k), 0), Vector3(cos(b), -0.45, sin(b)), 0.10, 0.022, 0.3, pc("red_grass", 1), pc("red_grass", 2), PETAL, 1.0)
		"harebell":                                         # pale blue bells on threads, nodding over short turf
			for i in 6:
				var p := _spot(0.14)
				var a := r() * TAU
				var h := rr(0.18, 0.32)
				var top := p + Vector3(cos(a) * 0.05, h, sin(a) * 0.05)
				stem(p, top, 0.003, 0.002, pc("harebell", 0), pc("harebell", 1), 3, 0.9)
				var hang := top + Vector3(cos(a) * 0.03, -0.012, sin(a) * 0.03)
				stem(top, hang, 0.002, 0.002, pc("harebell", 1), pc("harebell", 1), 3, 1.0)
				for k in 6:
					var b := TAU * float(k) / 6.0
					leaf(hang, Vector3(cos(b) * 0.55, -1.0, sin(b) * 0.55), 0.040, 0.026, 0.2, pc("harebell", 2), pc("harebell", 3), PETAL, 1.0)
			_tuft(6, 0.12, 0.06, 0.12, 0.007, 0.6, pc("harebell", 0), pc("harebell", 1))
		"bog_asphodel":                                     # stiff yellow spikes out of wet moss
			_tuft(9, 0.10, 0.10, 0.18, 0.012, 0.4, pc("bog_asphodel", 0), pc("bog_asphodel", 1))
			_stalks(5, 0.12, 0.24, 0.38, func(t: Vector3, a: float, _h: float) -> void:
				for k in 6:
					for j in 3:
						var b := a + TAU * float(j) / 3.0 + 1.0 * float(k)
						leaf(t - Vector3(0, 0.022 * float(k), 0), Vector3(cos(b), 0.5, sin(b)), 0.028, 0.012, 0.2, pc("bog_asphodel", 2), pc("bog_asphodel", 3), PETAL, 1.0), 1, 0.07, hx("bog_asphodel", 1))
		"bilberry":                                         # a knee-low bush, small leaves here and there gone red, dark berries under them
			for i in 7:
				var a := TAU * float(i) / 7.0 + rr(-0.3, 0.3)
				var tip := Vector3(cos(a) * rr(0.08, 0.20), rr(0.15, 0.30), sin(a) * rr(0.08, 0.20))
				stem(Vector3.ZERO, tip, 0.006, 0.003, pc("bilberry", 0), pc("bilberry", 0), 3, 0.4)
				for k in 6:
					var b := r() * TAU
					var q := tip * rr(0.45, 1.0)
					leaf(q, Vector3(cos(b), rr(0.2, 1.0), sin(b)), 0.045, 0.026, 0.25, pc("bilberry", 0), pc("bilberry", 1) if r() < 0.72 else pc("bilberry", 2), PETAL, 0.5)
				gemlet(tip * 0.8 - Vector3(0, 0.015, 0), 0.013, pc("bilberry", 3))
		"flag_iris":                                        # sword leaves in a fan, yellow flags above them
			for i in 11:
				blade(_spot(0.12), r() * TAU, rr(0.55, 0.95), 0.042, rr(0.03, 0.16), pc("flag_iris", 0), pc("flag_iris", 1), 0.4)
			for i in 3:
				var p := _spot(0.10)
				var top := p + Vector3(rr(-0.05, 0.05), rr(0.80, 1.05), rr(-0.05, 0.05))
				stem(p, top, 0.010, 0.007, pc("flag_iris", 0), pc("flag_iris", 1), 3, 0.5)
				for k in 3:
					var b := TAU * float(k) / 3.0 + float(i)
					leaf(top, Vector3(cos(b), 0.1, sin(b)), 0.085, 0.060, 0.2, pc("flag_iris", 2), pc("flag_iris", 3), PETAL, 1.0)
					leaf(top, Vector3(cos(b + 1.05), 2.2, sin(b + 1.05)), 0.065, 0.026, 0.3, pc("flag_iris", 3), pc("flag_iris", 3), PETAL, 1.0)
		"sky_bell":                                         # bells that hang upward, as if the air drew them; they hold a light at night
			for i in 5:
				var p := _spot(0.13)
				var a := r() * TAU
				var h := rr(0.28, 0.46)
				var top := p + Vector3(cos(a) * 0.06, h, sin(a) * 0.06)
				stem(p, top, 0.005, 0.003, pc("sky_bell", 0), pc("sky_bell", 1), 3, 0.8)
				for k in 6:
					var b := TAU * float(k) / 6.0
					leaf(top, Vector3(cos(b) * 0.6, 1.0, sin(b) * 0.6), 0.062, 0.036, 0.3, pc("sky_bell", 2), pc("sky_bell", 3), GLOW, 1.0)
				for k in 2:
					var b := a + 2.6 * float(k)
					leaf(p.lerp(top, 0.3), Vector3(cos(b), 0.9, sin(b)), 0.12, 0.018, 0.3, pc("sky_bell", 0), pc("sky_bell", 1), PETAL, 0.8)
		"asphodel":                                         # the flower of the dead: pale spires over grey straps
			_tuft(10, 0.09, 0.25, 0.42, 0.024, 0.6, pc("asphodel", 0), pc("asphodel", 1))
			_stalks(2, 0.09, 0.60, 0.92, func(t: Vector3, a: float, _h: float) -> void:
				for k in 6:
					for j in 2:
						var b := a + PI * float(j) + 1.3 * float(k)
						head(t - Vector3(0, 0.042 * float(k), 0) + Vector3(cos(b), 0, sin(b)) * 0.022, 5, 0.036, 0.015, 0.35, pc("asphodel", 2), pc("asphodel", 3), pc("asphodel", 4), 0.004, Vector3(cos(b), 0.0, sin(b)) * 0.9), 0, 0.1, hx("asphodel", 1))
		"hartstongue":                                      # undivided straps of fern out of the cracks of the stone
			for i in 9:
				var a := TAU * float(i) / 9.0 + rr(-0.2, 0.2)
				var way := Vector3(cos(a), 1.3, sin(a)).normalized()
				var l := rr(0.16, 0.28)
				leaf(Vector3.ZERO, way, l, 0.044, 0.3, pc("hartstongue", 0), pc("hartstongue", 1), LEAF, 0.4)
				leaf(way * l * 0.80, Vector3(cos(a), 0.10, sin(a)), l * 0.6, 0.036, 0.3, pc("hartstongue", 1), pc("hartstongue", 1), LEAF, 0.6)
		"wheat":
			for i in 12:
				var p := _spot(0.27)
				var a := r() * TAU
				var h := rr(0.74, 0.98)
				var top := p + Vector3(cos(a) * 0.10, h, sin(a) * 0.10)
				stem(p, top, 0.007, 0.005, pc("wheat", 0), pc("wheat", 1), 3, 0.7)
				blade(p, a + 1.8, h * 0.6, 0.022, 0.18, pc("wheat", 2), pc("wheat", 3), 0.7)
				var d := Vector3(cos(a) * 0.5, 1.0, sin(a) * 0.5).normalized()
				for k in 3:
					var b := a + TAU * float(k) / 3.0
					leaf(top - d * 0.02, d + Vector3(cos(b), 0, sin(b)) * 0.18, 0.15, 0.028, 0.5, pc("wheat", 4), pc("wheat", 5), LEAF, 0.7)
		"crop":
			for i in 7:
				var a := TAU * float(i) / 7.0 + r()
				leaf(Vector3(cos(a), 0, sin(a)) * 0.02, Vector3(cos(a), rr(0.8, 1.6), sin(a)), rr(0.22, 0.32), 0.12, 0.22, pc("crop", 0), pc("crop", 1), LEAF, 0.6)
		"ivy":
			for s in 5:
				var a := TAU * float(s) / 5.0 + r()
				var p := Vector3.ZERO
				for k in 6:
					a += rr(-0.6, 0.6)
					var q := p + Vector3(cos(a), 0, sin(a)) * 0.095
					for j in 2:
						var b := a + (1.2 if j == 0 else -1.2)
						leaf(q + Vector3(0, 0.012, 0), Vector3(cos(b), 0.35, sin(b)), 0.075, 0.07, 0.16, pc("ivy", 0), pc("ivy", 1), LEAF, 0.2)
					p = q
		"leaf_drift":
			# Leaves the wind has laid in a heap: a low mound of old brown ones, long across the wind (z), steep to the lee (+x), the new on top.
			var rim: Array[Vector3] = []
			var top: Array[Vector3] = []
			var turf := lin(hx("litter", 5))
			for i in 12:
				var a := TAU * float(i) / 12.0
				var e := Vector3(cos(a) * 0.34, 0.0, sin(a) * 0.62) * rr(0.78, 1.15)
				rim.append(e + Vector3(0, -0.02, 0))
				top.append(e * 0.55 + Vector3(0.05, rr(0.07, 0.11), 0))
			for i in 12:
				var j := (i + 1) % 12
				var o := (rim[i] + rim[j]).normalized() + Vector3(0, 1.4, 0)
				var c0 := dim(turf, rr(0.55, 0.8))
				_tri(rim[i], top[i], rim[j], o.normalized(), c0, turf, c0, FLAT, 0.0)
				_tri(top[i], top[j], rim[j], o.normalized(), turf, turf, c0, FLAT, 0.0)
				_tri(top[i], Vector3(0.05, 0.125, 0), top[j], Vector3.UP, turf, dim(turf, 1.1), turf, FLAT, 0.0)
			for i in 46:
				var a := r() * TAU
				var out := sqrt(r()) * 1.25
				var p := Vector3(cos(a) * 0.36 * out, 0.0, sin(a) * 0.64 * out)
				p.y = 0.012 + 0.125 * (1.0 - smoothstep(0.35, 1.05, out)) + rr(0.0, 0.015)
				var b := r() * TAU
				var col := lin(hx("litter", int(r() * 0.999 * 6.0)))
				leaf(p, Vector3(cos(b), rr(-0.12, 0.30), sin(b)), rr(0.07, 0.12), rr(0.05, 0.08), rr(0.05, 0.35), dim(col, 0.8), col, FLAT, 0.0)
		"litter", "needles":
			var hues := [hx("litter", 0), hx("litter", 1), hx("litter", 2), hx("litter", 3), hx("litter", 4), hx("litter", 5)] if kind == "litter" else [hx("litter", 6), hx("litter", 7), hx("litter", 8)]
			for i in (15 if kind == "litter" else 20):
				var p := _spot(0.36) + Vector3(0, rr(0.008, 0.03), 0)
				var a := r() * TAU
				var col := lin(hues[int(r() * 0.999 * float(hues.size()))])
				if kind == "litter":
					leaf(p, Vector3(cos(a), rr(-0.02, 0.28), sin(a)), rr(0.06, 0.10), rr(0.045, 0.07), rr(0.05, 0.35), dim(col, 0.8), col, FLAT, 0.0)
				else:
					leaf(p, Vector3(cos(a), 0.05, sin(a)), rr(0.08, 0.13), 0.009, 0.1, col, col, FLAT, 0.0)
		"moss":
			for i in 7:
				var p := _spot(0.22)
				var rad := rr(0.06, 0.12)
				var col := pc("moss", 0).lerp(pc("moss", 1), r())
				for k in 6:
					var a1 := TAU * float(k) / 6.0
					var a2 := TAU * float(k + 1) / 6.0
					var top := p + Vector3(0, rad * 0.55, 0)
					var em := Vector3(cos((a1 + a2) * 0.5), 1.1, sin((a1 + a2) * 0.5)).normalized()
					_tri(p + Vector3(cos(a1), 0, sin(a1)) * rad, top, p + Vector3(cos(a2), 0, sin(a2)) * rad, em, dim(col, 0.6), col, dim(col, 0.6), FLAT, 0.0)
		"caps_brown", "caps_red", "caps_glow":
			var pal: Array = {"caps_brown": [hx("caps_brown", 0), hx("caps_brown", 1), hx("caps_brown", 2), hx("caps_brown", 3)], "caps_red": [hx("caps_brown", 4), hx("caps_brown", 5), hx("caps_brown", 6), hx("caps_brown", 7)],
				"caps_glow": [hx("caps_brown", 8), hx("caps_brown", 9), hx("caps_brown", 10), hx("caps_brown", 11)]}[kind]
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
						leaf(q, Vector3(cos(a), 0.0, sin(a)), 0.014 * s, 0.014 * s, 0.0, pc("caps_brown", 12), pc("caps_brown", 12), FLAT, 0.0)
		"fen_lamp":                                         # slim caps like lit thimbles, close together at the water's edge
			for i in 7:
				var p := _spot(0.10)
				var s := rr(0.7, 1.35)
				cap(p, 0.150 * s, 0.026 * s, 0.050 * s, lin(hx("fen_lamp", 0)), lin(hx("fen_lamp", 1)), lin(hx("fen_lamp", 2)), lin(hx("fen_lamp", 3)), GLOW)
		"stubble":                                          # cut straw in tufts: what stands out of the snow on a field
			for i in 14:
				var p := _spot(0.25)
				stem(p, p + Vector3(rr(-0.03, 0.03), rr(0.14, 0.24), rr(-0.03, 0.03)), 0.007, 0.006, pc(kind, 0), pc(kind, 1), 3, 0.05)
		"millet":                                           # man-high canes with heavy red heads
			for i in 6:
				var p := _spot(0.24)
				var a := r() * TAU
				var h := rr(1.05, 1.35)
				var top := p + Vector3(cos(a) * 0.10, h, sin(a) * 0.10)
				stem(p, top, 0.010, 0.007, pc(kind, 0), pc(kind, 1), 3, 0.6)
				for k in 3:
					var b := a + 2.4 * float(k)
					blade(p.lerp(top, 0.25 + 0.18 * float(k)), b, 0.22, 0.045, 0.30, pc(kind, 0), pc(kind, 1), 0.6)
				for k in 6:
					var b := 2.4 * float(k)
					leaf(top - Vector3(0, 0.030 * float(k), 0), Vector3(cos(b) * 0.6, 0.7, sin(b) * 0.6), 0.075, 0.034, 0.4, pc(kind, 2), pc(kind, 3), LEAF, 0.7)
		"cowberry":                                         # a low glossy mat, red berries in bunches: what the grouse come for
			for i in 9:
				var p := _spot(0.20)
				var top := p + Vector3(rr(-0.05, 0.05), rr(0.07, 0.14), rr(-0.05, 0.05))
				stem(p, top, 0.005, 0.003, pc(kind, 0), pc(kind, 0), 3, 0.3)
				for k in 5:
					var b := 2.4 * float(k) + float(i)
					leaf(p.lerp(top, 0.3 + 0.17 * float(k)), Vector3(cos(b), 0.5, sin(b)), 0.050, 0.030, 0.3, pc(kind, 0), pc(kind, 1), PETAL, 0.3)
				if posmod(i, 3) != 2:
					for k in 3:
						gemlet(top + Vector3(rr(-0.02, 0.02), rr(-0.02, 0.01), rr(-0.02, 0.02)), 0.013, pc(kind, 2))
		"goldenrod":                                        # arching yellow plumes to the hip
			_stalks(4, 0.13, 0.58, 0.86, func(t: Vector3, a: float, _h: float) -> void:
				for k in 9:
					var b := a + 2.4 * float(k)
					var q := t - Vector3(0, 0.026 * float(k), 0)
					leaf(q, Vector3(cos(b), 0.35, sin(b)), 0.045 + 0.011 * float(k), 0.030, 0.3, pc(kind, 2), pc(kind, 3), PETAL, 1.0), 4, 0.12, hx(kind, 1))
		"cones":                                            # cones a squirrel has gnawed, and their scales about them
			for i in 4:
				var p := _spot(0.26) + Vector3(0, 0.022, 0)
				var a := r() * TAU
				var way := Vector3(cos(a), 0.05, sin(a))
				for k in 8:
					var b := 2.4 * float(k)
					var turned := Vector3(-way.z, 0, way.x) * cos(b) + Vector3.UP * absf(sin(b)) * 0.8
					leaf(p + way * 0.012 * float(k), turned + way * 0.4, 0.034 - 0.002 * float(k), 0.026, 0.2, pc(kind, 0), pc(kind, 1), FLAT, 0.0)
			for i in 9:
				var a := r() * TAU
				leaf(_spot(0.30) + Vector3(0, 0.010, 0), Vector3(cos(a), 0.1, sin(a)), 0.026, 0.020, 0.2, pc(kind, 1), pc(kind, 2), FLAT, 0.0)
		"ramsons":                                          # broad soft leaves and white stars: one smells the wood before one sees it
			for i in 7:
				var a := TAU * float(i) / 7.0 + rr(-0.3, 0.3)
				leaf(Vector3(cos(a), 0, sin(a)) * 0.05, Vector3(cos(a), rr(0.8, 1.5), sin(a)), rr(0.20, 0.29), 0.075, 0.2, pc(kind, 0), pc(kind, 1), LEAF, 0.7)
			_stalks(3, 0.10, 0.26, 0.36, func(t: Vector3, _a: float, _h: float) -> void:
				for k in 6:
					var b := TAU * float(k) / 6.0
					var q := t + Vector3(cos(b) * 0.030, 0.018, sin(b) * 0.030) if k > 0 else t + Vector3(0, 0.034, 0)
					head(q, 5, 0.026, 0.013, 0.1, pc(kind, 2), pc(kind, 3), pc(kind, 1), 0.004, Vector3(cos(b), 0, sin(b)) * 0.7), 0, 0.1, hx(kind, 1))
		"acorns":                                           # mast under the oaks, and the leaves a boar has turned for it
			for i in 7:
				var p := _spot(0.28) + Vector3(0, 0.014, 0)
				gemlet(p, 0.017, pc(kind, 0) if posmod(i, 2) == 0 else pc(kind, 3))
				gemlet(p + Vector3(0.013, 0.007, 0), 0.013, pc(kind, 2))
			for i in 5:
				var a := r() * TAU
				leaf(_spot(0.30) + Vector3(0, 0.012, 0), Vector3(cos(a), 0.15, sin(a)), 0.10, 0.055, 0.25, pc(kind, 2), pc(kind, 1), FLAT, 0.0)
		"shelf_log":                                        # a fallen bough that has begun to feed the wood: shelves of fungus along it
			var way := Vector3(1, 0, 0.35).normalized()
			stem(-way * 0.34 + Vector3(0, 0.045, 0), way * 0.34 + Vector3(0, 0.060, 0), 0.060, 0.042, pc(kind, 0), pc(kind, 1), 6, 0.0)
			stem(way * 0.05 + Vector3(0, 0.07, 0), way * 0.16 + Vector3(-0.06, 0.20, 0.06), 0.020, 0.008, pc(kind, 0), pc(kind, 1), 4, 0.0)
			for i in 6:
				var s := 1.0 if posmod(i, 2) == 0 else -1.0
				var q := way * (-0.27 + 0.10 * float(i)) + Vector3(-way.z, 0, way.x) * 0.046 * s + Vector3(0, rr(0.045, 0.075), 0)
				for k in 3:
					leaf(q, Vector3(-way.z * s, 0.12, way.x * s) + way * (float(k) - 1.0) * 0.8, rr(0.085, 0.115), 0.085, 0.1, pc(kind, 2), pc(kind, 3), FLAT, 0.0)
		"meadowsweet":                                      # cream froth on red stems along the water, to the hip
			_stalks(3, 0.13, 0.66, 0.96, func(t: Vector3, a: float, _h: float) -> void:
				for k in 8:
					var b := a + 2.4 * float(k)
					head(t + Vector3(cos(b), 0, sin(b)) * (0.012 + 0.0085 * float(k)) + Vector3(0, 0.02 - 0.010 * float(k), 0), 4, 0.034, 0.026, 0.35, pc(kind, 2), pc(kind, 3), pc(kind, 2), 0.0), 4, 0.15, hx(kind, 1))
		"water_mint":                                       # square stems, lilac whorls one above the other
			_stalks(5, 0.14, 0.26, 0.44, func(t: Vector3, a: float, _h: float) -> void:
				for k in 3:
					head(t - Vector3(0, 0.060 * float(k), 0), 7, 0.028 + 0.004 * float(k), 0.014, 0.4, pc(kind, 2), pc(kind, 3), pc(kind, 2), 0.0)
					for j in 2:
						var b := a + 1.57 * float(k) + PI * float(j)
						leaf(t - Vector3(0, 0.035 + 0.060 * float(k), 0), Vector3(cos(b), 0.4, sin(b)), 0.065, 0.032, 0.2, pc(kind, 0), pc(kind, 1)), 0, 0.1, hx(kind, 1))
		"shells":                                           # mussel shells an otter has left where it sat
			for i in 9:
				var a := r() * TAU
				var p := _spot(0.17) + Vector3(0, 0.012, 0)
				var open := posmod(i, 2) == 0
				leaf(p, Vector3(cos(a), 0.12, sin(a)), rr(0.055, 0.085), 0.042, 0.35, pc(kind, 2) if open else pc(kind, 0), pc(kind, 2) if open else pc(kind, 1), FLAT, 0.0)
		"peony":                                            # a round bush with blooms as broad as a hand
			for i in 14:
				var a := 2.4 * float(i)
				leaf(Vector3(cos(a), 0, sin(a)) * 0.05 + Vector3(0, 0.10 + 0.012 * float(i), 0), Vector3(cos(a), rr(0.2, 0.9), sin(a)), rr(0.16, 0.23), 0.075, 0.2, pc(kind, 0), pc(kind, 1), LEAF, 0.7)
			for i in 4:
				var a := TAU * float(i) / 4.0 + rr(-0.4, 0.4)
				var top := Vector3(cos(a) * 0.15, rr(0.36, 0.50), sin(a) * 0.15)
				stem(Vector3.ZERO, top, 0.010, 0.006, pc(kind, 0), pc(kind, 1), 3, 0.7)
				var tilt := Vector3(cos(a), 0, sin(a)) * 0.45
				head(top, 7, 0.082, 0.066, 0.15, pc(kind, 2), pc(kind, 3), pc(kind, 4), 0.0, tilt)
				head(top + Vector3(0, 0.010, 0), 6, 0.058, 0.050, 0.55, pc(kind, 2), pc(kind, 3), pc(kind, 4), 0.016, tilt)
		"grape_bell":                                       # tight blue spikes, a hand high, in crowds
			_tuft(8, 0.14, 0.10, 0.20, 0.012, 0.7, pc(kind, 0), pc(kind, 1))
			_stalks(8, 0.17, 0.13, 0.21, func(t: Vector3, a: float, _h: float) -> void:
				for k in 5:
					var b := a + 2.4 * float(k)
					gemlet(t + Vector3(cos(b) * 0.010, -0.015 * float(k), sin(b) * 0.010), 0.010 + 0.0022 * float(k), pc(kind, 3).lerp(pc(kind, 2), float(k) * 0.25)), 0, 0.1, hx(kind, 1))
		"petal_drift":                                      # what the trees have let fall, heaped by the wind
			for i in 34:
				var p := _spot(0.36) + Vector3(0, rr(0.006, 0.022), 0)
				var a := r() * TAU
				leaf(p, Vector3(cos(a), rr(-0.02, 0.25), sin(a)), rr(0.030, 0.048), rr(0.026, 0.038), 0.2, pc(kind, 0 if r() < 0.7 else 2), pc(kind, 1), FLAT, 0.0)
		"cloudberry":                                       # one amber berry over lobed leaves, out of the moss
			for i in 6:
				var p := _spot(0.22)
				var h := rr(0.09, 0.16)
				stem(p, p + Vector3(0, h, 0), 0.005, 0.003, pc(kind, 0), pc(kind, 1), 3, 0.3)
				var a := r() * TAU
				for k in 5:
					var b := a + (float(k) - 2.0) * 0.55
					leaf(p + Vector3(0, h * 0.55, 0), Vector3(cos(b), 0.15, sin(b)), 0.080, 0.046, 0.2, pc(kind, 0), pc(kind, 1), LEAF, 0.3)
				for k in 4:
					var b := TAU * float(k) / 4.0
					gemlet(p + Vector3(cos(b) * 0.011, h + 0.008, sin(b) * 0.011), 0.013, pc(kind, 2) if posmod(k, 2) == 0 else pc(kind, 3))
		"horsetail":                                        # jointed poles with a frill at every joint, older than the trees
			for i in 5:
				var p := _spot(0.17)
				var h := rr(0.34, 0.58)
				var top := p + Vector3(rr(-0.04, 0.04), h, rr(-0.04, 0.04))
				stem(p, top, 0.008, 0.004, pc(kind, 0), pc(kind, 1), 3, 0.7)
				for k in 5:
					var q := p.lerp(top, 0.25 + 0.15 * float(k))
					for j in 6:
						var b := TAU * float(j) / 6.0 + float(k)
						leaf(q, Vector3(cos(b), 0.75, sin(b)), 0.115 - 0.014 * float(k), 0.009, 0.1, pc(kind, 0), pc(kind, 1), LEAF, 0.7)
		"labrador_tea":                                     # a rusty-leaved bush with white tufts, all over the open places
			for i in 6:
				var a := TAU * float(i) / 6.0 + rr(-0.3, 0.3)
				var top := Vector3(cos(a) * rr(0.08, 0.18), rr(0.30, 0.48), sin(a) * rr(0.08, 0.18))
				stem(Vector3.ZERO, top, 0.007, 0.004, pc(kind, 0), pc(kind, 0), 3, 0.5)
				for k in 6:
					var b := 2.4 * float(k)
					leaf(top * (0.5 + 0.09 * float(k)), Vector3(cos(b), 0.5, sin(b)), 0.070, 0.017, 0.4, pc(kind, 0), pc(kind, 1), LEAF, 0.6)
				for k in 5:
					var b := TAU * float(k) / 5.0
					head(top + Vector3(cos(b) * 0.026, 0.012, sin(b) * 0.026), 4, 0.026, 0.017, 0.2, pc(kind, 2), pc(kind, 3), pc(kind, 2), 0.0, Vector3(cos(b), 0, sin(b)) * 0.6)
		"antler":                                           # shed by a reindeer, half sunk in the moss
			var pts: Array[Vector3] = [Vector3(-0.22, 0.012, 0.0), Vector3(-0.06, 0.075, 0.04), Vector3(0.10, 0.11, 0.02), Vector3(0.24, 0.16, -0.07)]
			var ends: Array[Vector3] = [Vector3(-0.16, 0.12, 0.07), Vector3(-0.09, 0.17, 0.12), Vector3(0.08, 0.23, 0.09)]
			for i in 3:
				stem(pts[i], pts[i + 1], 0.017 - 0.003 * float(i), 0.014 - 0.004 * float(i), pc(kind, 0), pc(kind, 1), 5, 0.0)
				stem(pts[i], ends[i], 0.011, 0.003, pc(kind, 0), pc(kind, 1), 4, 0.0)
			stem(pts[2], Vector3(0.19, 0.22, 0.07), 0.010, 0.003, pc(kind, 0), pc(kind, 1), 4, 0.0)
		"glass_grass":                                      # blades of clear blue that ring when one walks through
			_tuft(13, 0.16, 0.26, 0.62, 0.020, 0.22, pc(kind, 0), pc(kind, 1))
		"moonwort":                                         # a small fern whose edges keep the moon's light
			for i in 6:
				var a := TAU * float(i) / 6.0 + rr(-0.2, 0.2)
				var way := Vector3(cos(a), 0.9, sin(a)).normalized()
				var l := rr(0.16, 0.25)
				stem(Vector3.ZERO, way * l, 0.004, 0.002, pc(kind, 0), pc(kind, 1), 3, 0.4)
				for k in 4:
					for s: float in [-1.0, 1.0]:
						leaf(way * l * (0.30 + 0.21 * float(k)), Vector3(-way.z * s, 0.3, way.x * s), 0.052 - 0.007 * float(k), 0.040, 0.15, pc(kind, 0), pc(kind, 2), GLOW, 0.4)
		"shard_bloom":                                      # crystal that has grown like a flower, petal by petal, and shines from within
			for ring in 2:
				for i in 6:
					var a := TAU * (float(i) + 0.5 * float(ring)) / 6.0
					var way := Vector3(cos(a), 0.55 + 1.3 * float(ring), sin(a)).normalized()
					var side := Vector3(-sin(a), 0, cos(a))
					var wide := side * (0.024 - 0.006 * float(ring))
					var l := rr(0.15, 0.22)
					var mid := way * l * 0.55
					var ridge := mid + Vector3(0, 0.022, 0)
					var n1 := (side + Vector3.UP).normalized()
					var n2 := (Vector3.UP - side).normalized()
					_tri(Vector3.ZERO, ridge, mid + wide, n1, pc(kind, 0), pc(kind, 1), pc(kind, 1), GLOW, 0.0)
					_tri(Vector3.ZERO, mid - wide, ridge, n2, pc(kind, 0), pc(kind, 0), pc(kind, 1), GLOW, 0.0)
					_tri(ridge, way * l, mid + wide, n1, pc(kind, 1), pc(kind, 2), pc(kind, 1), GLOW, 0.0)
					_tri(ridge, mid - wide, way * l, n2, pc(kind, 1), pc(kind, 0), pc(kind, 2), GLOW, 0.0)
		"ember_moss":                                       # black cushions over a crack that is still warm
			for i in 6:
				var p := _spot(0.22)
				var rad := rr(0.06, 0.11)
				for k in 6:
					var a1 := TAU * float(k) / 6.0
					var a2 := TAU * float(k + 1) / 6.0
					_tri(p + Vector3(cos(a1), 0, sin(a1)) * rad, p + Vector3(0, rad * 0.5, 0), p + Vector3(cos(a2), 0, sin(a2)) * rad,
						Vector3(cos((a1 + a2) * 0.5), 1.1, sin((a1 + a2) * 0.5)).normalized(), pc(kind, 0), pc(kind, 1), pc(kind, 0), FLAT, 0.0)
				var a := r() * TAU
				for k in 3:
					var b := a + TAU * float(k) / 3.0
					leaf(p + Vector3(cos(b), 0, sin(b)) * rad * 0.30 + Vector3(0, rad * 0.42, 0), Vector3(cos(b), -0.46, sin(b)), rad * 0.60, 0.012, 0.0, pc(kind, 2), pc(kind, 2), GLOW, 0.0)
		"rust_fern":                                        # stiff black fronds, rust along the edge
			for i in 7:
				var a := TAU * float(i) / 7.0 + rr(-0.2, 0.2)
				var way := Vector3(cos(a), 1.1, sin(a)).normalized()
				var l := rr(0.26, 0.42)
				stem(Vector3.ZERO, way * l, 0.006, 0.003, pc(kind, 0), pc(kind, 1), 3, 0.3)
				for k in 6:
					for s: float in [-1.0, 1.0]:
						leaf(way * l * (0.25 + 0.14 * float(k)), Vector3(-way.z * s, 0.25, way.x * s) + way * 0.5, 0.085 - 0.010 * float(k), 0.020, 0.25, pc(kind, 0), pc(kind, 2), LEAF, 0.3)
		"ash_lily":                                         # the first white thing after a fire
			_tuft(5, 0.06, 0.16, 0.28, 0.024, 0.6, pc(kind, 0), pc(kind, 1))
			_stalks(2, 0.07, 0.44, 0.64, func(t: Vector3, a: float, _h: float) -> void:
				head(t, 6, 0.105, 0.040, 0.42, pc(kind, 2), pc(kind, 3), pc(kind, 4), 0.012, Vector3(cos(a), 0, sin(a)) * 0.5), 0, 0.1, hx(kind, 1))
		"rot_bell":                                         # limp purple bells that hang the way a sick thing hangs
			for i in 4:
				var p := _spot(0.12)
				var a := r() * TAU
				var out := Vector3(cos(a), 0, sin(a))
				var top := p + out * 0.05 + Vector3(0, rr(0.36, 0.56), 0)
				var over := top + out * 0.10 - Vector3(0, 0.03, 0)
				stem(p, top, 0.008, 0.006, pc(kind, 0), pc(kind, 1), 3, 0.7)
				stem(top, over, 0.006, 0.004, pc(kind, 1), pc(kind, 2), 3, 0.8)
				for k in 5:
					var b := TAU * float(k) / 5.0
					leaf(over, Vector3(cos(b) * 0.45, -1.0, sin(b) * 0.45), 0.105, 0.050, 0.2, pc(kind, 2), pc(kind, 3), PETAL, 0.9)
				leaf(p.lerp(top, 0.4), -out - Vector3(0, 0.35, 0), 0.13, 0.045, 0.3, pc(kind, 0), pc(kind, 1), LEAF, 0.7)
		"puffsore":                                         # swollen bladders out of soured earth, some burst and dark inside
			for i in 6:
				var p := _spot(0.20)
				var rad := rr(0.035, 0.080)
				if posmod(i, 3) == 1:
					for k in 6:
						var b := TAU * float(k) / 6.0
						leaf(p + Vector3(0, 0.008, 0), Vector3(cos(b), 0.7, sin(b)), rad * 1.3, rad * 0.9, 0.2, pc(kind, 3), pc(kind, 1), FLAT, 0.0)
				else:
					cap(p, rad * 0.35, rad, rad * 1.25, pc(kind, 0), pc(kind, 2), pc(kind, 1), pc(kind, 0), FLAT, 7)
		"hanged_sun":                                       # tall flowers dead on the stalk, their black faces to the ground
			for i in 2:
				var p := _spot(0.14)
				var a := r() * TAU
				var out := Vector3(cos(a), 0, sin(a))
				var top := p + out * 0.06 + Vector3(0, rr(0.86, 1.10), 0)
				var neck := top + out * 0.11 - Vector3(0, 0.05, 0)
				stem(p, top, 0.012, 0.009, pc(kind, 0), pc(kind, 1), 4, 0.6)
				stem(top, neck, 0.009, 0.007, pc(kind, 1), pc(kind, 1), 3, 0.7)
				head(neck, 9, 0.105, 0.030, 0.15, pc(kind, 1), pc(kind, 2), pc(kind, 3), 0.045, out * 1.1 - Vector3(0, 1.8, 0))
				for k in 3:
					var b := a + 2.1 * float(k)
					leaf(p.lerp(top, 0.3 + 0.2 * float(k)), Vector3(cos(b), -0.7, sin(b)), 0.17, 0.060, 0.4, pc(kind, 0), pc(kind, 1), LEAF, 0.8)
		"heliconia":                                        # paddles of leaf, and claws of red and gold among them
			for i in 6:
				var a := TAU * float(i) / 6.0 + rr(-0.2, 0.2)
				leaf(Vector3.ZERO, Vector3(cos(a) * 0.5, 1.2, sin(a) * 0.5), rr(0.62, 0.95), 0.17, 0.2, pc(kind, 0), pc(kind, 1), LEAF, 0.7)
			for i in 2:
				var a := PI * float(i) + rr(0.0, 0.8)
				var top := Vector3(cos(a) * 0.14, rr(0.78, 0.98), sin(a) * 0.14)
				stem(Vector3.ZERO, top, 0.012, 0.009, pc(kind, 0), pc(kind, 2), 3, 0.6)
				for k in 5:
					var s := 1.0 if posmod(k, 2) == 0 else -1.0
					leaf(top - Vector3(0, 0.065 * float(k), 0), Vector3(-sin(a) * s, 0.55, cos(a) * s), 0.13 + 0.010 * float(k), 0.050, 0.45, pc(kind, 2), pc(kind, 3), PETAL, 0.8)
		"pitcher":                                          # jugs that drown flies
			for i in 5:
				var a := TAU * float(i) / 5.0 + rr(-0.3, 0.3)
				var out := Vector3(cos(a), 0, sin(a))
				var foot := out * 0.06
				var lip := out * 0.15 + Vector3(0, rr(0.20, 0.32), 0)
				stem(foot, lip, 0.014, 0.036, pc(kind, 0), pc(kind, 2), 6, 0.3)
				leaf(lip - out * 0.034, out * 0.6 + Vector3.UP, 0.090, 0.070, 0.2, pc(kind, 2), pc(kind, 3), PETAL, 0.4)
				leaf(foot, out + Vector3(0, 0.25, 0), 0.15, 0.045, 0.2, pc(kind, 0), pc(kind, 1), LEAF, 0.4)
		"taro":                                             # leaves a child could shelter under
			for i in 5:
				var a := TAU * float(i) / 5.0 + rr(-0.3, 0.3)
				var out := Vector3(cos(a), 0, sin(a))
				var top := out * rr(0.12, 0.24) + Vector3(0, rr(0.42, 0.78), 0)
				stem(Vector3.ZERO, top, 0.013, 0.008, pc(kind, 0), pc(kind, 1), 3, 0.6)
				for k in 3:
					var b := a + (float(k) - 1.0) * 0.62
					var main := k == 1
					leaf(top - out * 0.07, Vector3(cos(b), -0.22, sin(b)), 0.36 if main else 0.27, 0.21 if main else 0.15, 0.12, pc(kind, 1 if main else 0), pc(kind, 2 if main else 1), LEAF, 0.8)
		"snow_lichen":                                      # orange and grey crusts, all that lives on a stone in the ice
			for i in 9:
				var p := _spot(0.28)
				var rad := rr(0.035, 0.085)
				var tone := pc(kind, 0).lerp(pc(kind, 1), r()) if posmod(i, 3) != 2 else pc(kind, 2)
				var turn := r() * TAU
				for k in 6:
					var a1 := turn + TAU * float(k) / 6.0
					var a2 := turn + TAU * float(k + 1) / 6.0
					_tri(p + Vector3(cos(a1), 0.05, sin(a1)) * rad, p + Vector3(0, 0.016, 0), p + Vector3(cos(a2), 0.05, sin(a2)) * rad, Vector3.UP, tone, dim(tone, 0.7), tone, FLAT, 0.0)
		"frozen_reed":                                      # last summer's reeds, each in its glaze of ice
			for i in 9:
				var p := _spot(0.17)
				var a := r() * TAU
				var top := p + Vector3(cos(a) * 0.07, rr(0.42, 0.92), sin(a) * 0.07)
				stem(p, top, 0.013, 0.006, pc(kind, 2), pc(kind, 1), 4, 0.05)
				leaf(p.lerp(top, 0.6), Vector3(cos(a + 1.0), -0.5, sin(a + 1.0)), 0.14, 0.020, 0.3, pc(kind, 0), pc(kind, 1), PETAL, 0.05)
				if posmod(i, 3) == 0:
					leaf(top, Vector3(cos(a) * 0.3, -1.0, sin(a) * 0.3), 0.09, 0.022, 0.3, pc(kind, 1), pc(kind, 0), PETAL, 0.05)
		"quaking_grass":                                    # hearts of chaff on hair-thin stalks, never still
			_tuft(9, 0.09, 0.14, 0.24, 0.007, 0.06, pc(kind, 0), pc(kind, 1))
			_stalks(8, 0.12, 0.34, 0.54, func(t: Vector3, a: float, _h: float) -> void:
				for k in 6:
					var b := a + 2.4 * float(k)
					var q := t + Vector3(cos(b), 0, sin(b)) * (0.012 + 0.007 * float(k)) - Vector3(0, 0.021 * float(k), 0)
					leaf(q, Vector3(cos(b) * 0.3, -1.0, sin(b) * 0.3), 0.028, 0.019, 0.3, pc(kind, 2), pc(kind, 3), PETAL, 1.3), 0, 0.1, hx(kind, 1))
		"knapweed":                                         # purple brushes on black knobs, at the knee: the hay not yet cut
			_stalks(6, 0.17, 0.42, 0.66, func(t: Vector3, _a: float, _h: float) -> void:
				gemlet(t, 0.016, pc(kind, 4))
				head(t + Vector3(0, 0.012, 0), 11, 0.042, 0.009, 0.35, pc(kind, 2), pc(kind, 3), pc(kind, 2), 0.006), 4, 0.13, hx(kind, 1))
		"molehill":                                         # fresh earth thrown up in the turf, and another a yard on
			for i in 3:
				var p := Vector3(0.17 * float(i) - 0.17, 0, rr(-0.12, 0.12))
				var big := rr(0.07, 0.12)
				stem(p, p + Vector3(0, big * 0.34, 0), big * 1.05, big * 0.72, pc(kind, 0), pc(kind, 0), 8, 0.0)
				stem(p + Vector3(0, big * 0.34, 0), p + Vector3(0, big * 0.62, 0), big * 0.72, big * 0.10, pc(kind, 0), pc(kind, 1), 8, 0.0)
				for k in 22:                                 # clods on the heap, crumbs about it
					var b := 2.4 * float(k)
					var out := sqrt(float(k) / 22.0) * 1.35
					gemlet(p + Vector3(cos(b) * out * big, maxf(big * 0.62 * (1.0 - out * out * 0.8), 0.0) + 0.004, sin(b) * out * big), big * rr(0.10, 0.19), pc(kind, 0) if posmod(k, 3) > 0 else pc(kind, 1))
		"birch_bolete":                                     # orange caps on rough grey stalks: only ever under a birch
			for i in 4:
				var p := _spot(0.17)
				var h := rr(0.09, 0.17)
				cap(p, h, h * 0.44, h * 0.34, pc(kind, 0), pc(kind, 1), pc(kind, 2), pc(kind, 3), FLAT, 9)
				for k in 4:
					var b := 1.57 * float(k)
					leaf(p + Vector3(cos(b), 0, sin(b)) * h * 0.13 + Vector3(0, h * (0.25 + 0.14 * float(k)), 0), Vector3(cos(b), 0.6, sin(b)), 0.012, 0.010, 0.0, pc(kind, 4), pc(kind, 4), FLAT, 0.0)
		"wood_sorrel":                                      # a low quilt of folded hearts, white cups over it
			for i in 17:
				var p := _spot(0.24)
				var top := p + Vector3(rr(-0.02, 0.02), rr(0.035, 0.070), rr(-0.02, 0.02))
				stem(p, top, 0.002, 0.0015, pc(kind, 0), pc(kind, 0), 3, 0.2)
				var a := r() * TAU
				for k in 3:
					var b := a + TAU * float(k) / 3.0
					leaf(top, Vector3(cos(b), 0.05, sin(b)), 0.036, 0.040, 0.25, pc(kind, 0), pc(kind, 1), LEAF, 0.2)
			for i in 6:
				var q := _spot(0.20)
				stem(q, q + Vector3(0, 0.095, 0), 0.002, 0.0015, pc(kind, 0), pc(kind, 1), 3, 0.3)
				head(q + Vector3(0, 0.095, 0), 5, 0.024, 0.017, 0.5, pc(kind, 2), pc(kind, 3), pc(kind, 4), 0.003)
		"birch_bark":                                       # curls of white bark the wind has peeled: the best tinder there is
			for i in 6:
				var p := _spot(0.25) + Vector3(0, 0.004, 0)
				var a := r() * TAU
				var way := Vector3(cos(a), 0, sin(a))
				var side := Vector3(-way.z, 0, way.x)
				var rad := rr(0.020, 0.036)
				var long := rr(0.08, 0.15)
				var mid := p + Vector3(0, rad, 0)
				for k in 8:                                  # three quarters of a tube, white without and tan within
					var b1 := -0.6 + 0.60 * float(k)
					var b2 := b1 + 0.60
					var e1 := side * cos(b1) + Vector3.UP * sin(b1)
					var e2 := side * cos(b2) + Vector3.UP * sin(b2)
					var p1 := mid + e1 * rad
					var p2 := mid + e2 * rad
					var nm := (e1 + e2 + Vector3(0, 0.9, 0)).normalized()
					var white := pc(kind, 0)
					_tri(p1, p2, p1 + way * long, nm, white, white, white, FLAT, 0.0)
					_tri(p2, p2 + way * long, p1 + way * long, nm, white, white, white, FLAT, 0.0)
					var in1 := mid + e1 * rad * 0.90
					var in2 := mid + e2 * rad * 0.90
					var ni := (Vector3.UP - (e1 + e2) * 0.4).normalized()
					_tri(in2, in1, in1 + way * long, ni, pc(kind, 2), pc(kind, 2), pc(kind, 3), FLAT, 0.0)
					_tri(in2, in1 + way * long, in2 + way * long, ni, pc(kind, 2), pc(kind, 3), pc(kind, 3), FLAT, 0.0)
					if posmod(k * 3 + i, 4) == 0:                # the birch's dark dashes
						var at := mid + (e1 + e2) * 0.5 * rad * 1.03 + way * long * rr(0.2, 0.7)
						var along := (e2 - e1) * rad * 0.45
						_tri(at - along, at + along, at + along + way * 0.007, nm, pc(kind, 1), pc(kind, 1), pc(kind, 1), FLAT, 0.0)
						_tri(at - along, at + along + way * 0.007, at - along + way * 0.007, nm, pc(kind, 1), pc(kind, 1), pc(kind, 1), FLAT, 0.0)
		"mandrake":                                         # a crumpled rosette, pale violet cups and yellow apples in its lap
			for i in 13:
				var a := 2.4 * float(i)
				var up := 0.20 + 0.055 * float(i)
				leaf(Vector3(cos(a), 0, sin(a)) * 0.02, Vector3(cos(a), up, sin(a)), rr(0.17, 0.27) - 0.007 * float(i), 0.085, 0.32, pc(kind, 0), pc(kind, 1), LEAF, 0.3)
			for i in 5:
				var a := TAU * float(i) / 5.0 + 0.4
				var q := Vector3(cos(a), 0, sin(a)) * rr(0.035, 0.075)
				head(q + Vector3(0, 0.12, 0), 5, 0.042, 0.026, 0.55, pc(kind, 2), pc(kind, 3), pc(kind, 2), 0.004)
			for i in 4:
				var a := TAU * float(i) / 4.0
				gemlet(Vector3(cos(a) * 0.11, 0.045, sin(a) * 0.11), 0.026, pc(kind, 4))
		"nightshade":                                       # arching boughs to the hip, dull purple bells and berries like wet eyes
			for i in 5:
				var a := TAU * float(i) / 5.0 + rr(-0.3, 0.3)
				var way := Vector3(cos(a), 0, sin(a))
				var knee := way * 0.10 + Vector3(0, rr(0.44, 0.60), 0)
				var end := way * rr(0.34, 0.44) + Vector3(0, knee.y * rr(0.72, 0.90), 0)
				stem(Vector3.ZERO, knee, 0.010, 0.007, pc(kind, 4), pc(kind, 0), 3, 1.0)
				stem(knee, end, 0.007, 0.004, pc(kind, 0), pc(kind, 1), 3, 1.0)
				for k in 6:
					var q := knee.lerp(end, 0.05 + 0.19 * float(k))
					var s := 1.0 if posmod(k, 2) == 0 else -1.0
					leaf(q, way * 0.7 + Vector3(-way.z, 0.15, way.x) * s, 0.15 - 0.010 * float(k), 0.070, 0.2, pc(kind, 0), pc(kind, 1), LEAF, 1.0)
					if posmod(k, 2) == 0:
						head(q - Vector3(0, 0.035, 0), 5, 0.040, 0.020, 0.9, pc(kind, 2), pc(kind, 3), pc(kind, 2), 0.0, Vector3(0, -1.9, 0) + way * 0.3)
					else:
						gemlet(q + Vector3(0, 0.014, 0), 0.015, pc(kind, 5))
		"stick_knot":                                       # three peeled sticks bound with red thread, small bones hung in them. Who?
			var top := Vector3(0, 0.46, 0)
			for i in 3:
				var a := TAU * float(i) / 3.0
				var out := Vector3(cos(a), 0, sin(a))
				stem(out * 0.20, top - out * 0.055 + Vector3(0, 0.12, 0), 0.013, 0.008, pc(kind, 0), pc(kind, 1), 5, 0.0)
			for k in 4:
				for i in 3:
					var a := TAU * float(i) / 3.0 + 0.5
					var b := a + TAU / 3.0
					stem(top + Vector3(cos(a), 0.4 * float(k) - 0.6, sin(a)) * 0.026, top + Vector3(cos(b), 0.4 * float(k) - 0.5, sin(b)) * 0.026, 0.005, 0.005, pc(kind, 2), pc(kind, 2), 4, 0.0)
			for i in 3:
				var a := TAU * float(i) / 3.0 + 1.0
				var hang := Vector3(cos(a), 0, sin(a)) * 0.045 + Vector3(0, 0.40, 0)
				var low := hang - Vector3(0, rr(0.07, 0.15), 0)
				stem(hang, low, 0.002, 0.002, pc(kind, 2), pc(kind, 2), 4, 0.5)
				stem(low, low - Vector3(rr(-0.02, 0.02), 0.075, rr(-0.02, 0.02)), 0.006, 0.005, pc(kind, 3), pc(kind, 4), 5, 0.5)
				gemlet(low, 0.010, pc(kind, 4))
		"herb_paris":                                       # four leaves in a cross and one black berry: true woods, and old
			for i in 5:
				var p := _spot(0.20)
				var h := rr(0.17, 0.26)
				stem(p, p + Vector3(0, h + 0.05, 0), 0.004, 0.003, pc(kind, 0), pc(kind, 1), 3, 0.5)
				var a := r() * TAU
				for k in 4:
					var b := a + TAU * float(k) / 4.0
					leaf(p + Vector3(0, h, 0), Vector3(cos(b), 0.12, sin(b)), 0.105, 0.062, 0.15, pc(kind, 0), pc(kind, 1), LEAF, 0.5)
				head(p + Vector3(0, h + 0.05, 0), 8, 0.034, 0.005, 0.1, pc(kind, 2), pc(kind, 3), pc(kind, 2), 0.0)
				gemlet(p + Vector3(0, h + 0.060, 0), 0.013, pc(kind, 4))
		"cuckoo_pint":                                      # clubs of orange berries on bare stalks, lit in the dark like lamps
			for i in 5:
				var p := _spot(0.19)
				var h := rr(0.15, 0.24)
				stem(p, p + Vector3(0, h, 0), 0.006, 0.005, pc(kind, 0), pc(kind, 1), 3, 0.3)
				for k in 11:
					var b := 2.4 * float(k)
					gemlet(p + Vector3(cos(b) * 0.013, h + 0.0065 * float(k), sin(b) * 0.013), 0.0125, pc(kind, 2) if posmod(k, 4) > 0 else pc(kind, 3))
			for i in 4:
				var a := TAU * float(i) / 4.0 + 0.4
				leaf(Vector3(cos(a), 0, sin(a)) * 0.05, Vector3(cos(a), 1.0, sin(a)), rr(0.14, 0.19), 0.085, 0.2, pc(kind, 0), pc(kind, 1), LEAF, 0.5)
		"nurse_log":                                        # a trunk gone soft and green, and a row of young firs drawing on it
			var way := Vector3(1, 0, -0.25).normalized()
			var side := Vector3(-way.z, 0, way.x)
			var joints: Array[Vector3] = [-way * 0.42 + Vector3(0, 0.030, 0), -way * 0.18 + side * 0.012 + Vector3(0, 0.052, 0), way * 0.10 - side * 0.010 + Vector3(0, 0.044, 0), way * 0.42 + Vector3(0, 0.022, 0)]
			var girth: Array[float] = [0.052, 0.088, 0.080, 0.042]
			for i in 3:
				stem(joints[i], joints[i + 1], girth[i], girth[i + 1], pc(kind, 0), pc(kind, 1), 8, 0.0)
			stem(joints[0], joints[0] - way * 0.035, 0.052, 0.012, pc(kind, 1), pc(kind, 1), 8, 0.0)     # rotted to a point at both ends
			stem(joints[3], joints[3] + way * 0.040, 0.042, 0.008, pc(kind, 1), pc(kind, 1), 8, 0.0)
			for i in 70:                                      # a coat of moss over its back and down its sides
				var t := rr(0.02, 0.98)
				var sector := mini(int(t * 3.0), 2)
				var u := t * 3.0 - float(sector)
				var turn := rr(-1.25, 1.25)
				var out := Vector3.UP * cos(turn) + side * sin(turn)
				var at := joints[sector].lerp(joints[sector + 1], u) + out * lerpf(girth[sector], girth[sector + 1], u) * 0.97
				var b := r() * TAU
				leaf(at, (way * cos(b) + side * sin(b) + out * 0.35), rr(0.035, 0.058), 0.036, 0.10, pc(kind, 2), pc(kind, 3), FLAT, 0.0)
			for i in 5:
				var p := way * (-0.30 + 0.15 * float(i)) + Vector3(0, 0.125, 0)
				var h := rr(0.12, 0.24)
				stem(p, p + Vector3(0, h, 0), 0.004, 0.002, pc(kind, 0), pc(kind, 4), 3, 0.4)
				for ring in 4:                                  # whorls of drooping needles, shorter as they rise
					for k in 6:
						var b := TAU * (float(k) + 0.5 * float(posmod(ring, 2))) / 6.0
						var up := 0.18 + 0.24 * float(ring)
						leaf(p + Vector3(0, h * up, 0), Vector3(cos(b), 0.30, sin(b)), h * 0.42 * (1.15 - up), h * 0.13, 0.15, pc(kind, 4), pc(kind, 5), LEAF, 0.4)
		"peat_stack":                                       # turves cut and set on end to dry: somebody means to be warm
			for i in 5:
				var a := TAU * float(i) / 5.0
				var out := Vector3(cos(a), 0, sin(a))
				var foot := out * 0.115
				stem(foot, Vector3(0, 0.30, 0) + out * 0.022, 0.046, 0.038, pc(kind, 0) if posmod(i, 2) == 0 else pc(kind, 1), pc(kind, 2), 4, 0.0)
			stem(Vector3(-0.12, 0.33, 0.02), Vector3(0.12, 0.345, -0.02), 0.042, 0.042, pc(kind, 1), pc(kind, 2), 4, 0.0)
			for i in 6:
				var a := r() * TAU
				blade(Vector3(cos(a) * 0.05, 0.36, sin(a) * 0.03), a, 0.055, 0.006, 0.03, pc(kind, 3), pc(kind, 4), 0.2)
		"alpenrose":                                        # low bushes, rust under the leaf, rose-red in bunches: the slope blushes
			for i in 15:
				var p := _spot(0.17)
				var low := 1.0 - 2.4 * p.length()
				var top := p * 1.45 + Vector3(0, rr(0.13, 0.17) + 0.10 * low, 0)
				stem(p, top, 0.005, 0.004, pc(kind, 4), pc(kind, 0), 3, 0.4)
				for k in 11:
					var b := 2.4 * float(k) + float(i)
					leaf(p.lerp(top, 0.30 + 0.07 * float(k)), Vector3(cos(b), 0.55, sin(b)), 0.066, 0.029, 0.25, pc(kind, 0), pc(kind, 1), LEAF, 0.4)
				if posmod(i, 5) < 3:
					for k in 6:
						var b := TAU * float(k) / 6.0
						head(top + Vector3(cos(b) * 0.024, 0.018, sin(b) * 0.024), 5, 0.025, 0.016, 0.55, pc(kind, 2), pc(kind, 3), pc(kind, 2), 0.0, Vector3(cos(b), 0, sin(b)) * 0.8)
		"cairn":                                            # flat stones one on the other: this way, says somebody who went
			var y := 0.0
			for i in 5:
				var w := 0.115 - 0.019 * float(i)
				var thick := rr(0.036, 0.052)
				stem(Vector3(rr(-0.012, 0.012), y, rr(-0.012, 0.012)), Vector3(rr(-0.008, 0.008), y + thick, rr(-0.008, 0.008)), w, w * 0.86, pc(kind, 0), pc(kind, 1), 6, 0.0)
				for k in 6:                                  # the stone's face
					var b1 := TAU * float(k) / 6.0
					var b2 := TAU * float(k + 1) / 6.0
					_tri(Vector3(0, y + thick, 0), Vector3(cos(b1), 0, sin(b1)) * w * 0.86 + Vector3(0, y + thick, 0), Vector3(cos(b2), 0, sin(b2)) * w * 0.86 + Vector3(0, y + thick, 0), Vector3.UP, pc(kind, 1), pc(kind, 1), pc(kind, 2), FLAT, 0.0)
				y += thick * 0.94
			for i in 5:
				gemlet(_spot(0.26) + Vector3(0, 0.012, 0), rr(0.018, 0.030), pc(kind, 0))
		"down_vetch":                                  # mats of yellow over the thin turf, blue butterflies' only bread
			for i in 12:
				var p := _spot(0.25)
				var a := r() * TAU
				var top := p + Vector3(cos(a) * 0.05, rr(0.05, 0.10), sin(a) * 0.05)
				stem(p, top, 0.003, 0.002, pc(kind, 0), pc(kind, 1), 3, 0.2)
				for k in 4:
					var b := a + (1.2 if posmod(k, 2) == 0 else -1.2)
					leaf(p.lerp(top, 0.3 + 0.18 * float(k)), Vector3(cos(b), 0.4, sin(b)), 0.028, 0.013, 0.2, pc(kind, 0), pc(kind, 1), LEAF, 0.2)
				if posmod(i, 3) != 2:
					head(top, 6, 0.028, 0.017, 0.3, pc(kind, 2), pc(kind, 3), pc(kind, 2), 0.0)
		"veil_cap":                                         # a pale column under a dark thimble, and a net of lace let down from it
			for i in 2:
				var p := Vector3(-0.08 + 0.17 * float(i), 0, rr(-0.06, 0.06))
				var h := rr(0.26, 0.36)
				stem(p, p + Vector3(0, h, 0), 0.020, 0.015, pc(kind, 0), pc(kind, 1), 6, 0.0)
				cap(p + Vector3(0, h - 0.01, 0), 0.012, 0.036, 0.050, pc(kind, 0), pc(kind, 2), pc(kind, 3), pc(kind, 3), FLAT, 7)
				for ring in 4:
					var y1 := h - 0.02 - 0.040 * float(ring)
					var r1 := 0.028 + 0.024 * float(ring)
					for k in 9:
						var b := TAU * (float(k) + 0.5 * float(posmod(ring, 2))) / 9.0
						for s: float in [-0.5, 0.5]:
							var b2 := b + s * TAU / 9.0
							stem(p + Vector3(cos(b) * r1, y1, sin(b) * r1), p + Vector3(cos(b2) * (r1 + 0.024), y1 - 0.040, sin(b2) * (r1 + 0.024)), 0.0014, 0.0014, pc(kind, 4), pc(kind, 5), 3, 0.15)
		"coral_fungus":                                     # antlers of soft orange coral on the wood's black floor
			for i in 7:
				var p := _spot(0.13)
				var out := (p * 3.0 + Vector3(0, 1.0, 0)).normalized()
				var fork := p + out * rr(0.06, 0.09)
				stem(p, fork, 0.012, 0.009, pc(kind, 0), pc(kind, 1), 5, 0.0)
				for k in 3:
					var b := TAU * float(k) / 3.0 + float(i)
					var arm := fork + (out + Vector3(cos(b), 0, sin(b)) * 0.45).normalized() * rr(0.045, 0.070)
					stem(fork, arm, 0.008, 0.006, pc(kind, 1), pc(kind, 1), 4, 0.0)
					for j in 2:
						var b2 := b + (1.0 if j == 0 else -1.0)
						stem(arm, arm + (out + Vector3(cos(b2), 0, sin(b2)) * 0.6).normalized() * 0.040, 0.005, 0.002, pc(kind, 1), pc(kind, 2), 4, 0.0)
		"giant_puffball":                                   # white as a skull in the dusk; the third has burst and smokes at a touch
			for i in 3:
				var a := TAU * float(i) / 3.0 + 0.5
				var rad: float = [0.105, 0.052, 0.080][i]
				var p := Vector3(cos(a), 0, sin(a)) * 0.15
				var burst := i == 2
				for ring in 3:
					var t1 := -0.3 + 0.62 * float(ring)
					var t2 := t1 + 0.62 if not (burst and ring == 2) else t1 + 0.20
					for k in 8:
						var b1 := TAU * float(k) / 8.0
						var b2 := TAU * float(k + 1) / 8.0
						var c0 := p + Vector3(0, rad * 0.75, 0)
						var q := func(b: float, t: float) -> Vector3: return c0 + Vector3(cos(b) * cos(t), sin(t) * 0.86, sin(b) * cos(t)) * rad
						var lo1: Vector3 = q.call(b1, t1)
						var lo2: Vector3 = q.call(b2, t1)
						var hi1: Vector3 = q.call(b1, t2)
						var hi2: Vector3 = q.call(b2, t2)
						var nm := (lo1 + hi2 - c0 * 2.0).normalized()
						var low := pc(kind, 1) if ring == 0 else pc(kind, 0)
						_tri(lo1, hi1, lo2, nm, low, pc(kind, 0), low, FLAT, 0.0)
						_tri(hi1, hi2, lo2, nm, pc(kind, 0), pc(kind, 0), low, FLAT, 0.0)
						if burst and ring == 2:
							_tri(hi1, c0 - Vector3(0, rad * 0.1, 0), hi2, Vector3.UP, pc(kind, 2), pc(kind, 3), pc(kind, 2), FLAT, 0.0)
						elif ring == 2:
							_tri(hi1, c0 + Vector3(0, rad * 0.87, 0), hi2, Vector3.UP, pc(kind, 0), pc(kind, 0), pc(kind, 0), FLAT, 0.0)
		"thyme":                                            # grey-green cushions gone all to purple: the terrace hums
			for i in 3:
				var mid := Vector3(cos(2.1 * float(i)), 0, sin(2.1 * float(i))) * rr(0.10, 0.16)
				var wide := rr(0.09, 0.13)
				for k in 34:
					var b := 2.4 * float(k)
					var out := sqrt((float(k) + 0.5) / 34.0)
					var foot := mid + Vector3(cos(b), 0, sin(b)) * out * wide
					var top := foot + Vector3(cos(b) * 0.022 * out, wide * 0.62 * (1.0 - out * out * 0.8) + 0.014, sin(b) * 0.022 * out)
					for j in 3:
						var b2 := b + 2.1 * float(j)
						leaf(foot.lerp(top, 0.75), Vector3(cos(b2), 0.7, sin(b2)), 0.030, 0.016, 0.2, pc(kind, 0), pc(kind, 1), LEAF, 0.15)
					if posmod(k, 3) != 0:
						head(top + Vector3(0, 0.006, 0), 5, 0.017, 0.013, 0.5, pc(kind, 2), pc(kind, 3), pc(kind, 2), 0.0)
		"spurge":                                           # sulphur-green domes on blue-grey stems: the first thing up in the dry
			_stalks(7, 0.13, 0.34, 0.50, func(t: Vector3, a: float, h: float) -> void:
				for k in 10:
					var b := a + 2.4 * float(k)
					leaf(Vector3(t.x, h * (0.30 + 0.065 * float(k)), t.z), Vector3(cos(b), 0.35, sin(b)), 0.062, 0.013, 0.1, pc(kind, 0), pc(kind, 1), LEAF, 0.7)
				for k in 7:
					var b := a + 2.4 * float(k)
					head(t + Vector3(cos(b), 0, sin(b)) * 0.012 * float(k) * 0.55 + Vector3(0, 0.012 - 0.003 * float(k), 0), 4, 0.026, 0.022, 0.3, pc(kind, 2), pc(kind, 3), pc(kind, 4), 0.004), 0, 0.1, hx(kind, 0))
		"olive_fall":                                       # black fruit and silver leaves under the trees
			for i in 13:
				gemlet(_spot(0.30) + Vector3(0, 0.011, 0), 0.0125, pc(kind, 0) if posmod(i, 3) > 0 else pc(kind, 1))
			for i in 20:
				var a := r() * TAU
				leaf(_spot(0.32) + Vector3(0, 0.008, 0), Vector3(cos(a), 0.08, sin(a)), 0.058, 0.014, 0.1, pc(kind, 2), pc(kind, 3), FLAT, 0.0)
			var twig := _spot(0.16)
			stem(twig + Vector3(0, 0.010, 0), twig + Vector3(0.13, 0.024, 0.05), 0.004, 0.003, pc(kind, 4), pc(kind, 5), 4, 0.0)
			for k in 7:
				leaf(twig + Vector3(0.13, 0.018, 0.05) * (float(k) / 7.0) + Vector3(0, 0.010, 0), Vector3(0.6, 0.25, 1.0 if posmod(k, 2) == 0 else -1.0), 0.052, 0.013, 0.15, pc(kind, 2), pc(kind, 3), FLAT, 0.0)
		"sundew":                                           # red spoons laid flat on the moss, each hair with its drop: a small hunter
			for i in 6:
				var p := _spot(0.19)
				for k in 8:
					var b := 2.4 * float(k)
					var way := Vector3(cos(b), 0.30, sin(b)).normalized()
					var l := rr(0.034, 0.052)
					stem(p, p + way * l, 0.0022, 0.0022, pc(kind, 0), pc(kind, 1), 3, 0.1)
					leaf(p + way * l * 0.9, way, 0.022, 0.017, 0.1, pc(kind, 1), pc(kind, 2), LEAF, 0.1)
					if not lite:
						for j in 3:
							gemlet(p + way * (l + 0.006 * float(j)) + Vector3(0, 0.007, 0), 0.0026, pc(kind, 3))
				stem(p, p + Vector3(0.01, rr(0.09, 0.14), 0), 0.0016, 0.0012, pc(kind, 1), pc(kind, 0), 3, 0.6)
		"water_lily":                                       # round leaves with a cleft, flat on still water, and a white cup or two among them
			for i in 7:
				var p := _spot(0.55) + Vector3(0, 0.004 + 0.0025 * float(i), 0)
				var turn := r() * TAU
				var rad := rr(0.09, 0.17)
				var shade := pc(kind, 0).lerp(pc(kind, 1), r()) if r() < 0.85 else pc(kind, 2)
				for k in 9:
					var a1 := turn + 0.22 + (TAU - 0.44) * float(k) / 9.0
					var a2 := turn + 0.22 + (TAU - 0.44) * float(k + 1) / 9.0
					var e1 := Vector3(cos(a1), 0.05 if k % 4 == 0 else 0.02, sin(a1)) * rad
					var e2 := Vector3(cos(a2), 0.05 if (k + 1) % 4 == 0 else 0.02, sin(a2)) * rad
					_tri(p, p + e1, p + e2, Vector3.UP, dim(shade, 1.12), shade, dim(shade, 0.90 + 0.05 * float(k % 3)), LEAF, 0.0)
			for i in 2:
				var at := _spot(0.42) + Vector3(0, 0.03, 0)
				var hue := 3 if r() < 0.7 else 5
				for ring in 2:
					for k in 8:
						var b := TAU * (float(k) + 0.5 * float(ring)) / 8.0
						leaf(at, Vector3(cos(b), 0.35 + 0.85 * float(ring), sin(b)), 0.075 - 0.018 * float(ring), 0.030, 0.4, pc(kind, hue), pc(kind, hue + 1), PETAL, 0.0)
				for k in 5:
					var b2 := TAU * float(k) / 5.0
					leaf(at + Vector3(0, 0.012, 0), Vector3(cos(b2) * 0.4, 1.0, sin(b2) * 0.4), 0.026, 0.009, 0.2, pc(kind, 7), pc(kind, 7), PETAL, 0.0)
		"crowfoot":                                         # long green hair drawn out by the current, white stars where it comes up
			for i in 16:
				var p := _spot(0.30) + Vector3(0, 0.002 + 0.002 * float(i % 4), 0)
				var way := Vector3(rr(-0.28, 0.28), 0.0, 1.0).normalized()
				leaf(p, way, rr(0.35, 0.75), rr(0.020, 0.036), 0.05, pc(kind, 0), pc(kind, 1), LEAF, 0.0)
			for i in 9:
				var at := _spot(0.34) + Vector3(0, 0.018, 0.22)
				for k in 5:
					var b := TAU * float(k) / 5.0 + float(i)
					leaf(at, Vector3(cos(b), 0.25, sin(b)), 0.020, 0.013, 0.2, pc(kind, 2), pc(kind, 3), PETAL, 0.0)
		"bogbean":                                          # three leaves to a hand over the wet, and white stars all fringe
			_stalks(6, 0.17, 0.20, 0.32, func(t: Vector3, a: float, h: float) -> void:
				for k in 3:
					var b := a + TAU * float(k) / 3.0
					leaf(Vector3(t.x, h * 0.55, t.z), Vector3(cos(b), 0.55, sin(b)), 0.090, 0.040, 0.15, pc(kind, 0), pc(kind, 1), LEAF, 0.6)
				for k in 6:
					var b := a + 2.4 * float(k)
					head(t + Vector3(cos(b) * 0.018, 0.012 - 0.018 * float(k), sin(b) * 0.018), 5, 0.021, 0.012, 0.35, pc(kind, 2), pc(kind, 3), pc(kind, 4), 0.004, Vector3(cos(b), 0, sin(b)) * 0.8), 0, 0.1, hx(kind, 0))
		"wild_tulip":                                       # small, straight and burning: for ten days the steppe is theirs
			_stalks(6, 0.20, 0.17, 0.27, func(t: Vector3, a: float, _h: float) -> void:
				for k in 2:
					var b := a + PI * float(k)
					leaf(Vector3(t.x, 0, t.z), Vector3(cos(b), 1.0, sin(b)), 0.15, 0.024, 0.35, pc(kind, 0), pc(kind, 1), LEAF, 0.6)
				var hue := 2 if fposmod(a * 3.7, 1.0) < 0.7 else 4
				head(t, 6, 0.060, 0.040, 0.95, pc(kind, hue), pc(kind, hue + 1), pc(kind, 6), 0.006), 0, 0.1, hx(kind, 0))
		"tumbleweed":                                       # a ball of dry wire the wind has let go of here
			var mid := Vector3(0, 0.17, 0)
			var hoops := 16 if lite else 34
			for i in hoops:                                  # each twig bends round the ball and in again
				var y := 1.0 - 2.0 * (float(i) + 0.5) / float(hoops)
				var q := sqrt(1.0 - y * y)
				var way := Vector3(cos(2.4 * float(i)) * q, y, sin(2.4 * float(i)) * q)
				var side := way.cross(Vector3(rr(-1, 1), rr(-1, 1), rr(-1, 1))).normalized()
				var prev := mid + way * 0.05
				for k in 4:
					var turn := 0.42 * float(k + 1)
					var to := mid + (way * cos(turn) + side * sin(turn)) * lerpf(0.13, 0.175, float(k) / 3.0)
					stem(prev, to, 0.0036 - 0.0006 * float(k), 0.0030 - 0.0006 * float(k), pc(kind, mini(k, 2)), pc(kind, mini(k + 1, 2)), 3, 0.3)
					if k > 0 and not lite:
						stem(to, to + (way.cross(side) * rr(-1, 1) + way * 0.6).normalized() * 0.035, 0.0018, 0.0010, pc(kind, 1), pc(kind, 2), 3, 0.3)
					prev = to
		"termite_mound":                                    # red earth built into chimneys, hard as brick and busy inside
			for i in 7:
				var a := 2.4 * float(i)
				var p := Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else rr(0.09, 0.18))
				var h := rr(0.48, 0.64) if i == 0 else rr(0.14, 0.40)
				var w := 0.105 if i == 0 else rr(0.055, 0.080)
				var from := p
				var wide := w
				for k in 5:                                  # each day's work a lump on the last
					var up := float(k + 1) / 5.0
					var to := p * lerpf(1.0, 0.72, up) + Vector3(rr(-0.018, 0.018), h * up, rr(-0.018, 0.018))
					var next := w * (lerpf(1.0, 0.30, up) + rr(-0.10, 0.12))
					stem(from, to, wide, next, pc(kind, posmod(k + i, 2)), pc(kind, 1 + posmod(k, 2)), 7, 0.0)
					from = to
					wide = next
				stem(from, from + Vector3(0, 0.022, 0), wide, wide * 0.35, pc(kind, 2), pc(kind, 2), 7, 0.0)
				for k in 5:
					var b := 2.4 * float(k) + float(i)
					gemlet(p + Vector3(cos(b), 0, sin(b)) * w * 1.05 + Vector3(0, 0.008, 0), rr(0.012, 0.024), pc(kind, 0))
		"spear_aloe":                                       # toothed blades in a rosette and candles of orange over them
			for i in 15:
				var a := 2.4 * float(i)
				var up := lerpf(1.6, 0.35, float(i) / 15.0)
				leaf(Vector3.ZERO, Vector3(cos(a), up, sin(a)), rr(0.22, 0.30), 0.042, 0.45, pc(kind, 0), pc(kind, 1), LEAF, 0.1)
			for i in 2:
				var top := Vector3(-0.05 + 0.11 * float(i), 0.62 - 0.12 * float(i), 0.03)
				stem(Vector3.ZERO, top, 0.010, 0.006, pc(kind, 2), pc(kind, 2), 4, 0.4)
				for k in 22:
					var b := 2.4 * float(k)
					leaf(top - Vector3(0, 0.0085 * float(k), 0), Vector3(cos(b), -0.45, sin(b)), 0.052, 0.018, 0.2, pc(kind, 3), pc(kind, 4), PETAL, 0.4)
		"desert_melon":                                     # a vine across the sand with striped gourds: bitter, and all the water there is
			for i in 5:
				var a := TAU * float(i) / 5.0 + rr(-0.3, 0.3)
				var end := Vector3(cos(a), 0, sin(a)) * rr(0.26, 0.36) + Vector3(0, 0.012, 0)
				stem(Vector3(0, 0.02, 0), end, 0.004, 0.003, pc(kind, 0), pc(kind, 1), 3, 0.0)
				for k in 4:
					var b := a + (1.2 if posmod(k, 2) == 0 else -1.2)
					leaf(end * (0.3 + 0.2 * float(k)), Vector3(cos(b), 0.5, sin(b)), 0.075, 0.050, 0.25, pc(kind, 0), pc(kind, 1), LEAF, 0.1)
				if i < 3:
					var q := end * 0.85
					for k in 8:                                 # a striped ball
						var b1 := TAU * float(k) / 8.0
						var b2 := TAU * float(k + 1) / 8.0
						var hue := pc(kind, 2) if posmod(k, 2) == 0 else pc(kind, 3)
						var e1 := q + Vector3(cos(b1) * 0.048, 0.044, sin(b1) * 0.048)
						var e2 := q + Vector3(cos(b2) * 0.048, 0.044, sin(b2) * 0.048)
						var nm := Vector3(cos((b1 + b2) * 0.5), 0.5, sin((b1 + b2) * 0.5)).normalized()
						var up := Vector3(0, 0.030, 0)
						var h1 := q.lerp(e1, 0.68)
						var h2 := q.lerp(e2, 0.68)
						h1.y = q.y + 0.044
						h2.y = q.y + 0.044
						for s: float in [-1.0, 1.0]:                 # belt to shoulder, shoulder to pole, above and below
							var nu := (nm + Vector3(0, 0.8 * s, 0)).normalized()
							_tri(e1, h1 + up * s, e2, nu, hue, hue, hue, FLAT, 0.0)
							_tri(e2, h1 + up * s, h2 + up * s, nu, hue, hue, hue, FLAT, 0.0)
							_tri(h1 + up * s, q + Vector3(0, 0.044 + 0.041 * s, 0), h2 + up * s, Vector3(nu.x * 0.4, s, nu.z * 0.4).normalized(), hue, hue, hue, FLAT, 0.0)
		"dune_bones":                                       # ribs standing out of the sand: it came this far
			for i in 5:
				for s: float in [-1.0, 1.0]:
					if i == 3 and s > 0.0:
						continue
					var z := -0.22 + 0.11 * float(i)
					var h := 0.20 - 0.022 * absf(float(i) - 1.5)
					var q0 := Vector3(0.115 * s, -0.01, z)
					var q1 := Vector3(0.130 * s, h * 0.62, z + 0.015)
					var q2 := Vector3(0.050 * s, h, z + 0.030)
					stem(q0, q1, 0.010, 0.009, pc(kind, 1), pc(kind, 0), 4, 0.0)
					stem(q1, q2, 0.009, 0.004, pc(kind, 0), pc(kind, 0), 4, 0.0)
			for i in 6:
				gemlet(Vector3(rr(-0.01, 0.01), 0.012, -0.24 + 0.095 * float(i)), 0.020, pc(kind, 1))
		"stone_wood":                                       # a trunk that turned to agate before there were people, broken in drums
			var x := -0.30
			for i in 3:
				var l := rr(0.13, 0.22)
				var turn := rr(-0.12, 0.12)
				var a := Vector3(x, 0.060, turn * 0.2)
				var b := a + Vector3(l, rr(-0.008, 0.008), turn * l)
				stem(a, b, 0.076, 0.072, pc(kind, 0), pc(kind, 1), 8, 0.0)
				for s in 2:                                   # its broken face: rings of red, cream and dusk
					var ce := a if s == 0 else b
					var nm := (a - b).normalized() * (1.0 if s == 0 else -1.0)
					for ring in 3:
						var r1 := 0.074 - 0.025 * float(ring)
						for k in 8:
							var b1 := TAU * float(k) / 8.0
							var b2 := TAU * float(k + 1) / 8.0
							var lift := nm * (0.002 + 0.002 * float(ring))
							_tri(ce + lift, ce + lift + Vector3(0, cos(b1), sin(b1)) * r1, ce + lift + Vector3(0, cos(b2), sin(b2)) * r1, nm, pc(kind, 2 + ring), pc(kind, 2 + ring), pc(kind, 2 + ring), FLAT, 0.0)
				x += l + rr(0.015, 0.035)
			for i in 6:
				gemlet(_spot(0.30) + Vector3(0, 0.008, 0), rr(0.010, 0.020), pc(kind, 2 + posmod(i, 3)))
		"sulphur_flower":                                   # yellow umbels on red wire over a mat of grey: the only cushion out here
			for i in 16:
				var p := _spot(0.17)
				leaf(p, Vector3(p.x * 4.0, 0.9, p.z * 4.0), 0.035, 0.018, 0.3, pc(kind, 0), pc(kind, 1), LEAF, 0.1)
			_stalks(6, 0.14, 0.13, 0.22, func(t: Vector3, a: float, _h: float) -> void:
				for k in 5:
					var b := a + TAU * float(k) / 5.0
					var end := t + Vector3(cos(b) * 0.032, 0.020, sin(b) * 0.032)
					stem(t, end, 0.0018, 0.0014, pc(kind, 2), pc(kind, 2), 3, 0.5)
					head(end, 6, 0.016, 0.012, 0.8, pc(kind, 3), pc(kind, 4), pc(kind, 3), 0.0), 0, 0.1, hx(kind, 2))
		"potsherds":                                        # painted clay in the dust: people lived here, and drew
			for i in 8:
				var p := _spot(0.26)
				var a := r() * TAU
				var w := rr(0.035, 0.070)
				var u := Vector3(cos(a), 0, sin(a))
				var side := Vector3(-u.z, 0, u.x)
				var tip := rr(0.008, 0.030)
				var q0 := p - u * w - side * w * 0.6 + Vector3(0, 0.004, 0)
				var q1 := p + u * w * 0.8 - side * w * 0.7 + Vector3(0, tip, 0)
				var q2 := p + u * w * 0.5 + side * w * 0.9 + Vector3(0, tip + 0.008, 0)
				var nm := (q2 - q0).cross(q1 - q0).normalized()
				if nm.y < 0.0:
					nm = -nm
				_tri(q0, q1, q2, nm, pc(kind, 0), pc(kind, 1), pc(kind, 1), FLAT, 0.0)
				var up := nm * 0.002                            # black lines across it
				for k in 3:
					var t1 := 0.25 + 0.2 * float(k)
					var m0 := q0.lerp(q1, t1).lerp(q0.lerp(q2, t1), 0.15) + up
					var m1 := q0.lerp(q1, t1).lerp(q0.lerp(q2, t1), 0.85) + up
					_tri(m0, m1, m1 + (q1 - q0).normalized() * 0.007, nm, pc(kind, 2), pc(kind, 2), pc(kind, 2), FLAT, 0.0)
			stem(Vector3(0.05, 0.0, 0.02), Vector3(0.05, 0.075, 0.03), 0.045, 0.070, pc(kind, 0), pc(kind, 1), 8, 0.0)
		"fire_morel":                                       # honeycombs on pale stalks: they come up where it burned
			for i in 5:
				var p := _spot(0.16)
				var h := rr(0.05, 0.08)
				stem(p, p + Vector3(0, h, 0), 0.013, 0.012, pc(kind, 0), pc(kind, 0), 6, 0.0)
				var tall := rr(0.06, 0.09)
				for ring in 4:
					var y := h + tall * float(ring) / 4.0
					var q := 0.030 * sin(0.7 + 0.62 * float(ring))
					for k in 6:
						var b := TAU * (float(k) + 0.5 * float(posmod(ring, 2))) / 6.0
						leaf(p + Vector3(cos(b) * q, y, sin(b) * q), Vector3(cos(b) * 0.2, 1.0, sin(b) * 0.2), tall * 0.36, 0.020, 0.6, pc(kind, 1), pc(kind, 2), FLAT, 0.0)
					stem(p + Vector3(0, y, 0), p + Vector3(0, y + tall * 0.25, 0), q * 0.92, q * 0.85, pc(kind, 3), pc(kind, 3), 6, 0.0)
		"char_stump":                                       # black and split, and out of its foot one green shoot
			stem(Vector3.ZERO, Vector3(0.01, 0.15, 0), 0.105, 0.080, pc(kind, 0), pc(kind, 1), 8, 0.0)
			var tall: Array[float] = [0.33, 0.27, 0.19, 0.0, 0.17, 0.0, 0.22]      # one side stood longer than the other
			for i in 7:
				var a := TAU * float(i) / 7.0
				var out := Vector3(cos(a), 0, sin(a)) * 0.052
				if tall[i] > 0.0:
					stem(out + Vector3(0, 0.12, 0), out * 1.15 + Vector3(0, lerpf(0.13, tall[i], 0.7), 0), 0.038, 0.026, pc(kind, 1), pc(kind, 0), 5, 0.0)
					stem(out * 1.15 + Vector3(0, lerpf(0.13, tall[i], 0.7), 0), out * 0.95 + Vector3(0, tall[i], 0), 0.026, 0.006, pc(kind, 0), pc(kind, 1), 5, 0.0)
				if posmod(i, 2) == 0:
					stem(out * 1.5, out * 3.2, 0.030, 0.008, pc(kind, 0), pc(kind, 1), 4, 0.0)
			for i in 3:
				var foot := Vector3(0.13, 0, 0.03 * float(i))
				var top := foot + Vector3(0.05, 0.16 + 0.04 * float(i), 0.02)
				stem(foot, top, 0.004, 0.002, pc(kind, 2), pc(kind, 3), 3, 0.5)
				for k in 5:
					var b := 2.4 * float(k)
					leaf(foot.lerp(top, 0.3 + 0.17 * float(k)), Vector3(cos(b), 0.6, sin(b)), 0.050, 0.026, 0.2, pc(kind, 2), pc(kind, 3), LEAF, 0.5)
		"canary_bell":                                      # orange bells hung on a scrambling stem, veined red: birds drink here
			for i in 5:
				var a := TAU * float(i) / 5.0 + rr(-0.4, 0.4)
				var way := Vector3(cos(a), 0, sin(a))
				var knee := way * 0.10 + Vector3(0, rr(0.34, 0.48), 0)
				var end := way * 0.27 + Vector3(0, knee.y * 0.86, 0)
				stem(way * 0.03, knee, 0.006, 0.004, pc(kind, 0), pc(kind, 1), 3, 0.9)
				stem(knee, end, 0.004, 0.003, pc(kind, 1), pc(kind, 1), 3, 1.0)
				for k in 5:
					var q := (way * 0.03).lerp(knee, 0.35 + 0.16 * float(k))
					var s := 1.0 if posmod(k, 2) == 0 else -1.0
					leaf(q, way * 0.4 + Vector3(-way.z, 0.1, way.x) * s, 0.085, 0.042, 0.2, pc(kind, 0), pc(kind, 1), LEAF, 0.9)
				for k in 2:
					head(knee.lerp(end, 0.5 + 0.5 * float(k)) - Vector3(0, 0.012, 0), 6, 0.050, 0.026, 1.4, pc(kind, 2), pc(kind, 3), pc(kind, 2), 0.0, Vector3(0, -2.0, 0) + way * 0.2)
		"tree_leek":                                        # green roses of leaf on bare stems, one gone up in a cone of yellow
			for i in 5:
				var p := _spot(0.17)
				var h := rr(0.05, 0.17)
				var bigger := rr(0.085, 0.130)
				stem(p, p + Vector3(0, h, 0), 0.011, 0.009, pc(kind, 0), pc(kind, 0), 5, 0.0)
				for k in 17:
					var ring := float(k) / 17.0
					var b := 2.4 * float(k)
					leaf(p + Vector3(0, h, 0), Vector3(cos(b), lerpf(2.2, 0.18, ring), sin(b)), bigger * lerpf(0.35, 1.0, ring), 0.040, 0.15, pc(kind, 1), pc(kind, 2), LEAF, 0.0)
				if i == 0:
					for k in 22:
						var b := 2.4 * float(k)
						var up := float(k) / 22.0
						head(p + Vector3(cos(b) * 0.045 * (1.0 - up), h + 0.05 + 0.15 * up, sin(b) * 0.045 * (1.0 - up)), 5, 0.012, 0.007, 0.3, pc(kind, 3), pc(kind, 4), pc(kind, 3), 0.0)
		"fog_bowl":                                         # a turned bowl set where the boughs drip, full: drink, and leave it standing
			stem(Vector3.ZERO, Vector3(0, 0.030, 0), 0.050, 0.060, pc(kind, 0), pc(kind, 0), 9, 0.0)
			stem(Vector3(0, 0.030, 0), Vector3(0, 0.095, 0), 0.065, 0.120, pc(kind, 0), pc(kind, 1), 9, 0.0)
			for k in 9:
				var b1 := TAU * float(k) / 9.0
				var b2 := TAU * float(k + 1) / 9.0
				_tri(Vector3(0, 0.086, 0), Vector3(cos(b1) * 0.112, 0.086, sin(b1) * 0.112), Vector3(cos(b2) * 0.112, 0.086, sin(b2) * 0.112), Vector3.UP, pc(kind, 2), pc(kind, 3), pc(kind, 3), FLAT, 0.0)
			for i in 9:
				gemlet(Vector3(cos(2.4 * float(i)), 0, sin(2.4 * float(i))) * rr(0.13, 0.17) + Vector3(0, 0.012, 0), rr(0.018, 0.032), pc(kind, 4))
			for i in 5:
				var a := 2.4 * float(i)
				leaf(Vector3(cos(a), 0, sin(a)) * 0.15, Vector3(cos(a), 0.9, sin(a)), 0.09, 0.022, 0.3, pc(kind, 5), pc(kind, 5), LEAF, 0.3)
		"barrel_cactus":                                    # a ribbed keg in red spines, a ring of yellow cups on its head
			for i in 2:
				var p := Vector3(-0.07 + 0.20 * float(i), 0, 0.09 * float(i))
				var q := 0.115 - 0.045 * float(i)
				var ys: Array[float] = [0.0, 0.55, 1.35, 2.05, 2.30]
				var ws: Array[float] = [0.72, 0.98, 1.0, 0.72, 0.30]
				for j in 4:
					for k in 20:
						var b1 := TAU * float(k) / 20.0
						var b2 := TAU * float(k + 1) / 20.0
						var d1 := 1.0 if posmod(k, 2) == 0 else 0.82
						var d2 := 0.82 if posmod(k, 2) == 0 else 1.0
						var lo1 := p + Vector3(cos(b1) * d1 * ws[j], ys[j], sin(b1) * d1 * ws[j]) * q
						var lo2 := p + Vector3(cos(b2) * d2 * ws[j], ys[j], sin(b2) * d2 * ws[j]) * q
						var hi1 := p + Vector3(cos(b1) * d1 * ws[j + 1], ys[j + 1], sin(b1) * d1 * ws[j + 1]) * q
						var hi2 := p + Vector3(cos(b2) * d2 * ws[j + 1], ys[j + 1], sin(b2) * d2 * ws[j + 1]) * q
						var nm := Vector3(cos((b1 + b2) * 0.5), 0.12 + 0.35 * float(j - 1), sin((b1 + b2) * 0.5)).normalized()
						var c1 := pc(kind, 1) if d1 > 0.9 else pc(kind, 0)
						var c2 := pc(kind, 1) if d2 > 0.9 else pc(kind, 0)
						_tri(lo1, hi1, lo2, nm, c1, c1, c2, FLAT, 0.0)
						_tri(lo2, hi1, hi2, nm, c2, c1, c2, FLAT, 0.0)
						if d1 > 0.9 and not lite:
							for u: float in [0.25, 0.75]:
								var at := lo1.lerp(hi1, u)
								var out := Vector3(cos(b1), 0.35, sin(b1))
								var side := Vector3(-sin(b1), 0, cos(b1)) * 0.022
								_tri(at - Vector3(0, 0.002, 0), at + Vector3(0, 0.002, 0), at + out * 0.030 + side, nm, pc(kind, 2), pc(kind, 2), pc(kind, 3), FLAT, 0.0)
								_tri(at - Vector3(0, 0.002, 0), at + Vector3(0, 0.002, 0), at + out * 0.030 - side, nm, pc(kind, 2), pc(kind, 2), pc(kind, 3), FLAT, 0.0)
				for k in 7:
					var b := TAU * float(k) / 7.0
					head(p + Vector3(cos(b) * 0.45, 2.24, sin(b) * 0.45) * q, 6, q * 0.30, q * 0.16, 1.1, pc(kind, 4), pc(kind, 5), pc(kind, 4), 0.0, Vector3(cos(b), 0, sin(b)) * 0.4)
		"cholla":                                           # jointed arms under a haze of straw spines: pretty against the sun, do not touch
			var ends: Array[Vector3] = [Vector3(0, 0.26, 0)]
			stem(Vector3.ZERO, ends[0], 0.026, 0.026, pc(kind, 0), pc(kind, 1), 6, 0.0)
			var froms: Array[Vector3] = []
			for i in 11:
				var from: Vector3 = ends[mini(int(r() * float(ends.size())), ends.size() - 1)]
				var a := 2.4 * float(i) + rr(-0.3, 0.3)
				var to := from + Vector3(cos(a) * 0.8, rr(0.5, 1.2), sin(a) * 0.8).normalized() * rr(0.085, 0.13)
				stem(from, to, 0.021, 0.023, pc(kind, 1), pc(kind, 2), 6, 0.0)
				ends.append(to)
				froms.append(from)
			for i in froms.size():
				for k in (14 if lite else 34):
					var b := 2.4 * float(k)
					var at := froms[i].lerp(ends[i + 1], fposmod(float(k) * 0.618, 1.0))
					var out := Vector3(cos(b), sin(b * 1.7) * 0.8, sin(b)).normalized()
					var w := Vector3(-out.z, 0, out.x) * 0.0046
					_tri(at + out * 0.018 - w, at + out * 0.018 + w, at + out * 0.068, out, pc(kind, 3), pc(kind, 3), pc(kind, 4), FLAT, 0.0)
		"cactus_ribs":                                      # an old giant lies here: grey ribs, and the hole an owl raised its young in
			for i in 7:
				var a := -0.9 + 0.30 * float(i)
				var up := Vector3(0, cos(a) * 0.085 + 0.020, sin(a) * 0.095)
				stem(Vector3(-0.42, 0, 0) + up, Vector3(rr(0.26, 0.44), rr(-0.01, 0.01), rr(-0.03, 0.03)) + up * 0.9, 0.011, 0.007, pc(kind, 0), pc(kind, 1), 4, 0.0)
			for i in 3:
				var x := -0.30 + 0.24 * float(i)
				stem(Vector3(x, 0.02, -0.085), Vector3(x + 0.02, 0.095, 0), 0.007, 0.007, pc(kind, 2), pc(kind, 2), 3, 0.0)
				stem(Vector3(x + 0.02, 0.095, 0), Vector3(x, 0.02, 0.085), 0.007, 0.007, pc(kind, 2), pc(kind, 2), 3, 0.0)
			stem(Vector3(0.10, 0.03, 0.16), Vector3(0.20, 0.05, 0.18), 0.030, 0.042, pc(kind, 2), pc(kind, 0), 7, 0.0)      # the boot of hard scar
		"oleander":                                         # long grey-green leaves in threes and a froth of pink. Not for the horses
			_stalks(8, 0.15, 0.48, 0.74, func(t: Vector3, a: float, h: float) -> void:
				for k in 12:
					var b := a + 2.1 * float(k)
					leaf(Vector3(t.x, h * (0.22 + 0.062 * float(k)), t.z), Vector3(cos(b), 0.9, sin(b)), 0.125, 0.022, 0.2, pc(kind, 0), pc(kind, 1), LEAF, 0.8)
				for k in 6:
					var b := a + 2.4 * float(k)
					head(t + Vector3(cos(b) * 0.030, 0.010 - 0.008 * float(k), sin(b) * 0.030), 5, 0.028, 0.021, 0.45, pc(kind, 2), pc(kind, 3), pc(kind, 4), 0.004, Vector3(cos(b), 0, sin(b)) * 0.6), 0, 0.1, hx(kind, 0))
		"date_fall":                                        # dates dropped in the shade and a dead frond: something sweet for who looks down
			for i in 16:
				var p := _spot(0.27)
				var a := r() * TAU
				stem(p + Vector3(0, 0.010, 0), p + Vector3(cos(a) * 0.026, 0.010, sin(a) * 0.026), 0.009, 0.008, pc(kind, 0) if posmod(i, 3) > 0 else pc(kind, 1), pc(kind, 1), 5, 0.0)
			stem(Vector3(-0.34, 0.012, 0.10), Vector3(0.34, 0.035, -0.06), 0.010, 0.003, pc(kind, 2), pc(kind, 3), 4, 0.0)
			for k in 14:
				var q := Vector3(-0.22, 0.016, 0.07).lerp(Vector3(0.32, 0.034, -0.055), float(k) / 14.0)
				for s: float in [-1.0, 1.0]:
					leaf(q, Vector3(0.7, 0.10, s), 0.13, 0.011, 0.3, pc(kind, 2), pc(kind, 3), FLAT, 0.0)
		"well_jar":                                         # a jar set by the water for whoever comes next
			var ys: Array[float] = [0.0, 0.06, 0.15, 0.22, 0.26, 0.29]
			var ws: Array[float] = [0.045, 0.088, 0.098, 0.062, 0.036, 0.048]
			for j in 5:
				stem(Vector3(0, ys[j], 0), Vector3(0, ys[j + 1], 0), ws[j], ws[j + 1], pc(kind, 0) if j != 2 else pc(kind, 2), pc(kind, 1) if j != 2 else pc(kind, 2), 10, 0.0)
			for s: float in [-1.0, 1.0]:
				stem(Vector3(0.042 * s, 0.265, 0), Vector3(0.092 * s, 0.240, 0), 0.008, 0.008, pc(kind, 0), pc(kind, 0), 4, 0.0)
				stem(Vector3(0.092 * s, 0.240, 0), Vector3(0.080 * s, 0.175, 0), 0.008, 0.008, pc(kind, 0), pc(kind, 0), 4, 0.0)
			for i in 8:
				var a := r() * TAU
				blade(Vector3(cos(a), 0, sin(a)) * rr(0.10, 0.15), a, rr(0.09, 0.17), 0.007, 0.05, pc(kind, 3), pc(kind, 4), 0.6)
		"float_stones":                                     # chips of the broken sky that forgot to fall: they hang a hand over the grass
			for i in 9:
				gemlet(_spot(0.22) + Vector3(0, 0.10 + 0.055 * float(posmod(i * 4, 9)), 0), rr(0.014, 0.038), pc(kind, posmod(i, 3)))
			for i in 7:                                      # and the grass under them stands up
				blade(_spot(0.13), r() * TAU, rr(0.10, 0.18), 0.008, 0.004, pc(kind, 3), pc(kind, 4), 0.3)
		"cloud_plume":                                      # white plumes on blue stalks, always leaning to where the wind will come from
			var barbs := 7 if lite else 18
			for i in 7:
				var p := _spot(0.16)
				var top := p + Vector3(0.09, rr(0.34, 0.52), 0.03)
				stem(p, top, 0.0045, 0.003, pc(kind, 0), pc(kind, 1), 3, 1.0)
				for k in barbs:
					var up := float(k) / float(barbs)
					var b := 2.4 * float(k)
					leaf(top - Vector3(0.03, 0.16, 0.01) * (1.0 - up), Vector3(cos(b) * 0.7 + 0.35, 0.9, sin(b) * 0.7), 0.075 * (1.15 - up * 0.6), 0.013, 0.1, pc(kind, 2), pc(kind, 3), PETAL, 1.1)
				for k in 3:
					var b := 2.4 * float(k) + float(i)
					leaf(p, Vector3(cos(b), 1.6, sin(b)), 0.16, 0.014, 0.3, pc(kind, 0), pc(kind, 1), LEAF, 0.7)
		"maidenhair":                                       # black wire and little green fans, wherever the rock sweats
			var fans := 6 if lite else 13
			for i in 8:
				var a := TAU * float(i) / 8.0 + rr(-0.2, 0.2)
				var way := Vector3(cos(a), 0, sin(a))
				var end := way * rr(0.17, 0.25) + Vector3(0, rr(0.13, 0.22), 0)
				stem(Vector3.ZERO, end, 0.0028, 0.0014, pc(kind, 0), pc(kind, 0), 3, 0.7)
				for k in fans:
					var t := 0.30 + 0.70 * float(k) / float(fans)
					var s := 1.0 if posmod(k, 2) == 0 else -1.0
					var q := end * t + Vector3(-way.z, 0.12, way.x) * s * 0.055 * sin(PI * minf(t * 0.95, 1.0))
					leaf(q, Vector3(-way.z * s, 0.1, way.x * s) + way * 0.5, 0.036, 0.032, 0.12, pc(kind, 1), pc(kind, 2), LEAF, 0.7)
		"snail_shells":                                     # banded shells by a flat stone: a thrush eats here
			stem(Vector3(-0.07, 0, 0), Vector3(-0.07, 0.055, 0.01), 0.095, 0.078, pc(kind, 3), pc(kind, 4), 6, 0.0)
			for k in 6:
				var b1 := TAU * float(k) / 6.0
				var b2 := TAU * float(k + 1) / 6.0
				_tri(Vector3(-0.07, 0.055, 0.01), Vector3(-0.07 + cos(b1) * 0.078, 0.055, 0.01 + sin(b1) * 0.078), Vector3(-0.07 + cos(b2) * 0.078, 0.055, 0.01 + sin(b2) * 0.078), Vector3.UP, pc(kind, 4), pc(kind, 4), pc(kind, 4), FLAT, 0.0)
			for i in 9:
				var p := _spot(0.17) + Vector3(0.10, 0, 0)
				var s := rr(0.017, 0.026)
				for k in 9:                                    # a coil: beads that shrink as they go round and up
					var b := 0.75 * float(k)
					var q := s * (1.0 - 0.085 * float(k))
					gemlet(p + Vector3(cos(b) * q * 0.55, s * 0.55 + s * 0.12 * float(k), sin(b) * q * 0.55), q * 0.62, pc(kind, 0) if posmod(k, 3) > 0 else pc(kind, 1 + posmod(i, 2)))
		"arctic_poppy":                                     # cups of thin yellow that turn all day after the sun
			for i in 8:
				var p := _spot(0.13)
				for k in 4:
					var b := 2.4 * float(k) + float(i)
					leaf(p, Vector3(cos(b), 0.8, sin(b)), 0.050, 0.015, 0.2, pc(kind, 0), pc(kind, 1), LEAF, 0.2)
				if posmod(i, 4) == 3:
					continue
				var top := p + Vector3(0.02, rr(0.13, 0.22), 0.01)
				stem(p, top, 0.0022, 0.0018, pc(kind, 0), pc(kind, 1), 3, 1.0)
				head(top, 4, 0.034, 0.036, 0.75, pc(kind, 2), pc(kind, 3), pc(kind, 4), 0.006, Vector3(0.5, 0, 0.2))
		"black_iris":                                       # a flower the colour of a closed room, long leaves about it
			for i in 11:
				var a := r() * TAU
				blade(_spot(0.10), a, rr(0.24, 0.38), 0.017, 0.07, pc(kind, 0), pc(kind, 1), 0.7)
			for i in 4:
				var p := _spot(0.10)
				var top := p + Vector3(p.x * 0.5, rr(0.32, 0.44), p.z * 0.5)
				stem(p, top, 0.005, 0.004, pc(kind, 0), pc(kind, 1), 3, 0.8)
				head(top, 3, 0.060, 0.042, 1.3, pc(kind, 2), pc(kind, 3), pc(kind, 2), 0.0)
				head(top, 3, 0.062, 0.046, -0.5, pc(kind, 3), pc(kind, 2), pc(kind, 4), 0.007)
		"clay_lamp":                                        # a lamp burnt dry, two green discs, a sprig tied with thread
			stem(Vector3.ZERO, Vector3(0, 0.034, 0), 0.058, 0.070, pc(kind, 0), pc(kind, 1), 9, 0.0)
			for k in 9:
				var b1 := TAU * float(k) / 9.0
				var b2 := TAU * float(k + 1) / 9.0
				_tri(Vector3(0, 0.026, 0), Vector3(cos(b1) * 0.069, 0.034, sin(b1) * 0.069), Vector3(cos(b2) * 0.069, 0.034, sin(b2) * 0.069), Vector3.UP, pc(kind, 2), pc(kind, 1), pc(kind, 1), FLAT, 0.0)
			stem(Vector3(0.050, 0.026, 0), Vector3(0.105, 0.036, 0), 0.022, 0.013, pc(kind, 0), pc(kind, 2), 6, 0.0)
			stem(Vector3(0.10, 0.034, 0), Vector3(0.108, 0.058, 0), 0.004, 0.003, pc(kind, 2), pc(kind, 2), 3, 0.0)
			for i in 2:
				var at := Vector3(0.03 + 0.05 * float(i), 0, 0.12)
				stem(at, at + Vector3(0.004, 0.007, 0), 0.017, 0.016, pc(kind, 3), pc(kind, 3), 8, 0.0)
				var ce := at + Vector3(0.004, 0.0075, 0)
				for k in 8:
					var b1 := TAU * float(k) / 8.0
					var b2 := TAU * float(k + 1) / 8.0
					_tri(ce, ce + Vector3(cos(b1), 0, sin(b1)) * 0.016, ce + Vector3(cos(b2), 0, sin(b2)) * 0.016, Vector3.UP, pc(kind, 3), pc(kind, 3), pc(kind, 3), FLAT, 0.0)
			for i in 6:
				leaf(Vector3(-0.13 + 0.022 * float(i), 0.012, -0.05), Vector3(0.8, 0.15, 1.0 if posmod(i, 2) == 0 else -1.0), 0.045, 0.012, 0.2, pc(kind, 4), pc(kind, 4), FLAT, 0.0)
		"spent_shafts":                                     # a flight that found only earth, grey feathers still on some
			for i in 8:
				var p := _spot(0.26)
				var way := Vector3(0.55 + rr(-0.12, 0.12), 1.0, 0.18 + rr(-0.12, 0.12)).normalized()
				var broken := posmod(i, 3) == 2
				var l := rr(0.14, 0.22) if broken else rr(0.40, 0.50)
				stem(p, p + way * l, 0.0055, 0.0050, pc(kind, 0), pc(kind, 1), 4, 0.05)
				if broken:
					stem(p + way * l, p + way * l + Vector3(0.10, -0.03, 0.05), 0.004, 0.002, pc(kind, 1), pc(kind, 1), 3, 0.05)
					continue
				for k in 3:
					var b := TAU * float(k) / 3.0
					var out := Vector3(cos(b), 0, sin(b))
					out = (out - way * out.dot(way)).normalized()
					var q0 := p + way * (l - 0.105)
					var q1 := p + way * (l - 0.012)
					_tri(q0, q1, q1 + out * 0.024, out.cross(way), pc(kind, 2), pc(kind, 3), pc(kind, 3), LEAF, 0.05)
					_tri(q0, q1 + out * 0.024, q0 + out * 0.012 + way * 0.02, out.cross(way), pc(kind, 2), pc(kind, 3), pc(kind, 2), LEAF, 0.05)
		"rust_cap":                                         # a soldier's cap of plates on its side, a poppy grown up beside it
			var ce := Vector3(0, 0.070, 0)
			var tilt := Vector3(0.80, 0.42, 0.42).normalized()
			var e1 := tilt.cross(Vector3.UP).normalized()
			var e2 := e1.cross(tilt)
			for ring in 3:
				var t1 := 0.48 * float(ring)
				var t2 := t1 + 0.48
				for k in 9:
					var b1 := TAU * float(k) / 9.0
					var b2 := TAU * float(k + 1) / 9.0
					var d1 := e1 * cos(b1) + e2 * sin(b1)
					var d2 := e1 * cos(b2) + e2 * sin(b2)
					var lo1 := ce + (d1 * cos(t1) + tilt * sin(t1) * 1.15) * 0.110
					var lo2 := ce + (d2 * cos(t1) + tilt * sin(t1) * 1.15) * 0.110
					var hi1 := ce + (d1 * cos(t2) + tilt * sin(t2) * 1.15) * 0.110
					var hi2 := ce + (d2 * cos(t2) + tilt * sin(t2) * 1.15) * 0.110
					var nm := ((lo1 + hi2) * 0.5 - ce).normalized()
					var hue := pc(kind, posmod(k * 2 + ring, 3))
					_tri(lo1, hi1, lo2, nm, hue, hue, hue, FLAT, 0.0)
					_tri(lo2, hi1, hi2, nm, hue, hue, hue, FLAT, 0.0)
					var ins := 0.93                               # the hollow of it: a shell inside the shell
					_tri(ce + (lo1 - ce) * ins, ce + (hi1 - ce) * ins, ce + (lo2 - ce) * ins, -nm, pc(kind, 3), pc(kind, 3), pc(kind, 3), FLAT, 0.0)
					_tri(ce + (lo2 - ce) * ins, ce + (hi1 - ce) * ins, ce + (hi2 - ce) * ins, -nm, pc(kind, 3), pc(kind, 3), pc(kind, 3), FLAT, 0.0)
			for i in 3:
				var foot := Vector3(-0.10 + 0.02 * float(i), 0, -0.05 + 0.05 * float(i))
				var top := foot + Vector3(-0.03, rr(0.24, 0.34), 0.02 * float(i))
				stem(foot, top, 0.0028, 0.002, pc(kind, 4), pc(kind, 4), 3, 0.9)
				head(top, 4, 0.036, 0.038, 0.6, pc(kind, 5), pc(kind, 6), pc(kind, 3), 0.007)
		"cyclamen":                                         # petals blown back like ears, on marbled leaves, out of a crack in the stone
			for i in 8:
				var a := 2.4 * float(i)
				var p := Vector3(cos(a), 0, sin(a)) * rr(0.02, 0.13)
				leaf(p, Vector3(cos(a), 0.45, sin(a)), rr(0.060, 0.085), 0.066, 0.1, pc(kind, 0), pc(kind, 1), LEAF, 0.2)
				if posmod(i, 4) == 3:
					continue
				var top := p * 0.7 + Vector3(0, rr(0.11, 0.17), 0)
				stem(p * 0.4, top, 0.0025, 0.002, pc(kind, 2), pc(kind, 2), 3, 0.7)
				head(top, 5, 0.038, 0.018, 1.9, pc(kind, 3), pc(kind, 4), pc(kind, 2), 0.006, Vector3(cos(a), 0, sin(a)) * 0.25)
		"field_rose":                                       # it grew over the ditches first: pale open roses, and no hand has cut it
			for i in 6:
				var a := TAU * float(i) / 6.0 + rr(-0.3, 0.3)
				var way := Vector3(cos(a), 0, sin(a))
				var knee := way * 0.13 + Vector3(0, rr(0.26, 0.40), 0)
				var end := way * rr(0.34, 0.44) + Vector3(0, rr(0.10, 0.22), 0)
				stem(way * 0.02, knee, 0.008, 0.006, pc(kind, 4), pc(kind, 0), 4, 0.5)
				stem(knee, end, 0.006, 0.003, pc(kind, 0), pc(kind, 0), 3, 0.7)
				for k in 9:
					var q := (way * 0.02).lerp(knee, 0.4 + 0.15 * float(k)) if k < 4 else knee.lerp(end, 0.2 * float(k - 4))
					var s := 1.0 if posmod(k, 2) == 0 else -1.0
					leaf(q, way * 0.4 + Vector3(-way.z, 0.3, way.x) * s, 0.055, 0.032, 0.2, pc(kind, 0), pc(kind, 1), LEAF, 0.7)
				for k in 2:
					head(knee.lerp(end, 0.15 + 0.55 * float(k)) + Vector3(0, 0.018, 0), 5, 0.036, 0.034, 0.35, pc(kind, 2), pc(kind, 3), pc(kind, 5), 0.010, way * 0.4)
		"flints":                                           # chips of chalk turned out of the turf, a black flint or two among them
			for i in 9:
				var p := _spot(0.34)
				var dark := posmod(i, 4) == 3
				var s := rr(0.03, 0.075) if dark else rr(0.04, 0.13)
				var tall := rr(0.6, 0.9) if dark else rr(0.22, 0.5)
				var turn := r() * TAU
				var col := pc("flints", 2) if dark else pc("flints", 0)
				var low := pc("flints", 3) if dark else pc("flints", 1)
				for k in 5:
					var a1 := turn + TAU * float(k) / 5.0
					var a2 := turn + TAU * float(k + 1) / 5.0
					_tri(p + Vector3(cos(a1) * 1.25, 0, sin(a1)) * s, p + Vector3(s * 0.15, s * tall, 0), p + Vector3(cos(a2) * 1.25, 0, sin(a2)) * s,
						Vector3(cos((a1 + a2) * 0.5), 0.9, sin((a1 + a2) * 0.5)).normalized(), low, col, low, FLAT, 0.0)
		"dock":
			for i in 8:
				var a := TAU * float(i) / 8.0 + rr(-0.3, 0.3)
				leaf(Vector3.ZERO, Vector3(cos(a), rr(0.45, 1.2), sin(a)), rr(0.20, 0.34), 0.10, 0.2, pc("dock", 0), pc("dock", 1), LEAF, 0.8)
			_stalks(1, 0.02, 0.5, 0.62, func(t: Vector3, _a: float, _h: float) -> void:
				for k in 9:
					var b := 2.4 * float(k)
					leaf(t - Vector3(0, 0.028 * float(k), 0), Vector3(cos(b), 0.8, sin(b)), 0.04, 0.022, 0.4, pc("dock", 2), pc("dock", 3)), 0)
		"nettle":
			_stalks(5, 0.16, 0.42, 0.68, func(t: Vector3, a: float, h: float) -> void:
				for k in 5:
					var y := h * (0.28 + 0.15 * float(k))
					for s in 2:
						var b := a + PI * float(s) + PI * 0.5 * float(posmod(k, 2))
						leaf(Vector3(t.x * y / h, y, t.z * y / h), Vector3(cos(b), 0.25, sin(b)), 0.115 - 0.012 * float(k), 0.055, 0.25, pc("nettle", 0), pc("nettle", 1)), 0)
		"bramble":
			for i in 7:
				var a := TAU * float(i) / 7.0 + r()
				var p := Vector3.ZERO
				var reach := rr(0.5, 0.8)
				var steps := 5 if not lite else 2
				for k in range(1, steps + 1):
					var t := float(k) / float(steps)
					var q := Vector3(cos(a), 0, sin(a)) * reach * t + Vector3(0, 1.7 * t * (1.05 - t) * 0.62, 0)
					stem(p, q, 0.011, 0.009, pc("bramble", 0), pc("bramble", 1), 3, 0.3)
					for s: float in [-1.0, 1.0]:
						leaf(q, Vector3(cos(a + 1.5 * s), 0.35, sin(a + 1.5 * s)), 0.13, 0.085, 0.2, pc("bramble", 2), pc("bramble", 3), LEAF, 0.3)
					if r() > 0.55:
						head(q + Vector3(0, 0.03, 0), 5, 0.03, 0.026, 0.1, pc("bramble", 4), pc("bramble", 5), pc("bramble", 6), 0.009)
					elif r() > 0.4:
						cap(q, 0.012, 0.016, 0.02, pc("bramble", 7), pc("bramble", 8), pc("bramble", 9), pc("bramble", 9), FLAT, 5)
					p = q
		"daisy":
			_stalks(6, 0.22, 0.14, 0.30, func(t: Vector3, a: float, _h: float) -> void:
				head(t, 10, 0.040, 0.016, 0.03, pc("daisy", 0), pc("daisy", 1), pc("daisy", 2), 0.017, Vector3(cos(a), 0, sin(a)) * 0.35), 1, 0.07)
		"buttercup":
			_stalks(7, 0.24, 0.16, 0.36, func(t: Vector3, a: float, _h: float) -> void:
				head(t, 5, 0.032, 0.032, 0.35, pc("buttercup", 0), pc("buttercup", 1), pc("buttercup", 2), 0.010, Vector3(cos(a), 0, sin(a)) * 0.3), 2, 0.08)
		"poppy":
			_stalks(5, 0.24, 0.30, 0.52, func(t: Vector3, a: float, _h: float) -> void:
				head(t, 5, 0.062, 0.070, 0.38, pc("poppy", 0), pc("poppy", 1), pc("poppy", 2), 0.016, Vector3(cos(a), 0, sin(a)) * 0.45), 2, 0.12)
		"cornflower":
			_stalks(6, 0.22, 0.32, 0.54, func(t: Vector3, a: float, _h: float) -> void:
				head(t, 9, 0.042, 0.022, 0.28, pc("cornflower", 0), pc("cornflower", 1), pc("cornflower", 2), 0.012, Vector3(cos(a), 0, sin(a)) * 0.35), 2, 0.12, hx("cornflower", 3))
		"bluebell":
			_stalks(7, 0.24, 0.24, 0.40, func(t: Vector3, a: float, _h: float) -> void:
				var out := Vector3(cos(a), 0, sin(a))
				for k in (5 if not lite else 3):
					var q := t + out * (0.012 + 0.017 * float(k)) + Vector3(0, 0.012 - 0.012 * float(k * k) * 0.4, 0)
					head(q, 5, 0.040, 0.020, 0.78, pc("bluebell", 0), pc("bluebell", 1), pc("bluebell", 2), 0.0, Vector3(out.x * 0.9, -1.4, out.z * 0.9)), 0)
			for i in 6:
				blade(_spot(0.22), r() * TAU, rr(0.14, 0.24), 0.026, 0.14, pc("bluebell", 3), pc("bluebell", 4))
		"foxglove":
			_stalks(3, 0.17, 0.75, 1.10, func(t: Vector3, a: float, h: float) -> void:
				for k in 12:
					var y := 0.045 * float(k)
					var b := a + 0.9 * sin(float(k) * 2.4)
					var out := Vector3(cos(b), 0, sin(b))
					var s := 0.45 + 0.055 * float(k)
					head(t - Vector3(0, y, 0) - Vector3(t.x, 0, t.z) * (y / h) * 0.0, 5, 0.062 * minf(s, 1.0), 0.030 * minf(s, 1.0), 0.80, pc("foxglove", 0), pc("foxglove", 1), pc("foxglove", 2), 0.0, out * 2.2 - Vector3(0, 1.7, 0)), 2, 0.22)
			for i in 7:
				var a := TAU * float(i) / 7.0
				leaf(Vector3(cos(a), 0, sin(a)) * 0.05, Vector3(cos(a), 0.6, sin(a)), 0.24, 0.09, 0.2, pc("foxglove", 3), pc("foxglove", 4))
		"cowslip":
			_stalks(5, 0.18, 0.18, 0.28, func(t: Vector3, _a: float, _h: float) -> void:
				for k in 6:
					var b := TAU * float(k) / 6.0
					head(t + Vector3(cos(b), 0.2, sin(b)) * 0.018, 5, 0.026, 0.016, 0.6, pc("cowslip", 0), pc("cowslip", 1), pc("cowslip", 2), 0.0, Vector3(cos(b), -0.4, sin(b)) * 1.2), 0)
			for i in 6:
				var a := TAU * float(i) / 6.0
				leaf(Vector3.ZERO, Vector3(cos(a), 0.35, sin(a)), 0.13, 0.055, 0.25, pc("cowslip", 3), pc("cowslip", 4))
		"violet":
			for i in 9:
				var a := TAU * float(i) / 9.0 + r()
				leaf(_spot(0.12), Vector3(cos(a), 0.45, sin(a)), 0.075, 0.066, 0.2, pc("violet", 0), pc("violet", 1))
			_stalks(6, 0.17, 0.09, 0.15, func(t: Vector3, a: float, _h: float) -> void:
				head(t, 5, 0.030, 0.022, 0.1, pc("violet", 2), pc("violet", 3), pc("violet", 4), 0.007, Vector3(cos(a), 0, sin(a)) * 1.3), 0)
		"anemone":
			_stalks(8, 0.25, 0.10, 0.19, func(t: Vector3, a: float, _h: float) -> void:
				head(t, 6, 0.036, 0.024, 0.18, pc("anemone", 0), pc("anemone", 1), pc("anemone", 2), 0.010, Vector3(cos(a), 0, sin(a)) * 0.25), 2, 0.07, hx("anemone", 3))
		"lupin":
			var hues := [[hx("lupin", 0), hx("lupin", 1)], [hx("lupin", 2), hx("lupin", 3)], [hx("lupin", 4), hx("lupin", 5)]]
			_stalks(4, 0.20, 0.52, 0.80, func(t: Vector3, a: float, _h: float) -> void:
				var hu: Array = hues[posmod(int(a), 3)]
				for k in 9:
					for j in 4:
						var b := a + TAU * float(j) / 4.0 + 0.8 * float(k)
						var s := 0.5 + 0.06 * float(k)
						leaf(t - Vector3(0, 0.034 * float(k), 0), Vector3(cos(b), 0.5, sin(b)), 0.052 * s, 0.034 * s, 0.4, lin(hu[0]), lin(hu[1]), PETAL, 1.0), 0)
			for i in 4:
				var p := _spot(0.2) + Vector3(0, rr(0.16, 0.3), 0)
				for k in 7:
					var a := TAU * float(k) / 7.0
					leaf(p, Vector3(cos(a), 0.3, sin(a)), 0.10, 0.026, 0.2, pc("lupin", 6), pc("lupin", 7))
		"thistle":
			_stalks(3, 0.15, 0.50, 0.85, func(t: Vector3, a: float, _h: float) -> void:
				head(t, 7, 0.035, 0.03, 0.75, pc("thistle", 0), pc("thistle", 1), pc("thistle", 1), 0.0, Vector3.ZERO, LEAF)
				head(t + Vector3(0, 0.020, 0), 11, 0.062, 0.014, 0.62, pc("thistle", 2), pc("thistle", 3), pc("thistle", 4), 0.016, Vector3(cos(a), 0, sin(a)) * 0.15), 5, 0.17, hx("thistle", 5))
		"yarrow":
			_stalks(4, 0.20, 0.32, 0.55, func(t: Vector3, _a: float, _h: float) -> void:
				for k in (9 if not lite else 4):
					var b := 2.4 * float(k)
					var q := t + Vector3(cos(b), 0, sin(b)) * 0.020 * sqrt(float(k)) + Vector3(0, 0.006 * r(), 0)
					stem(t - Vector3(0, 0.05, 0), q, 0.002, 0.002, pc("green", 1), pc("green", 0))
					head(q, 5, 0.017, 0.015, 0.0, pc("yarrow", 0), pc("yarrow", 1), pc("yarrow", 2), 0.0), 3, 0.10, hx("yarrow", 3))
		"marigold":
			_stalks(5, 0.18, 0.18, 0.34, func(t: Vector3, a: float, _h: float) -> void:
				head(t, 6, 0.044, 0.036, 0.22, pc("marigold", 0), pc("marigold", 1), pc("marigold", 2), 0.016, Vector3(cos(a), 0, sin(a)) * 0.3), 2, 0.11)
		"orchid":
			_stalks(4, 0.15, 0.24, 0.42, func(t: Vector3, a: float, _h: float) -> void:
				for k in 9:
					var b := a + 2.4 * float(k)
					head(t - Vector3(0, 0.017 * float(k), 0) + Vector3(cos(b), 0, sin(b)) * 0.012, 4, 0.028, 0.017, 0.2, pc("orchid", 0), pc("orchid", 1), pc("orchid", 2), 0.0, Vector3(cos(b), -0.2, sin(b)) * 2.5), 2, 0.15)
		"edelweiss":
			_stalks(6, 0.17, 0.08, 0.16, func(t: Vector3, _a: float, _h: float) -> void:
				head(t, 8, 0.038, 0.015, 0.05, pc("edelweiss", 0), pc("edelweiss", 1), pc("edelweiss", 2), 0.014), 1, 0.06, hx("edelweiss", 3))
		"moonflower":
			_stalks(5, 0.20, 0.20, 0.42, func(t: Vector3, a: float, _h: float) -> void:
				head(t, 6, 0.055, 0.032, 0.42, pc("moonflower", 0), pc("moonflower", 1), pc("moonflower", 2), 0.014, Vector3(cos(a), 0, sin(a)) * 0.4, GLOW), 2, 0.12, hx("moonflower", 3))
		"lily":
			for i in 5:
				var a := TAU * float(i) / 5.0 + r()
				leaf(_spot(0.07), Vector3(cos(a), 1.1, sin(a)), 0.20, 0.085, 0.25, pc("lily", 0), pc("lily", 1))
			_stalks(3, 0.10, 0.18, 0.25, func(t: Vector3, a: float, _h: float) -> void:
				for k in 6:
					head(t + Vector3(cos(a), 0, sin(a)) * 0.014 * float(k) - Vector3(0, 0.006 * float(k * k) * 0.6, 0), 5, 0.026, 0.017, 0.7, pc("lily", 2), pc("lily", 3), pc("lily", 3), 0.0, Vector3(cos(a) * 1.2, -1.2, sin(a) * 1.2)), 0)
		"cotton":
			_stalks(6, 0.20, 0.26, 0.42, func(t: Vector3, a: float, _h: float) -> void:
				head(t, 8, 0.042, 0.024, 0.35, pc("cotton", 0), pc("cotton", 1), pc("cotton", 2), 0.018, Vector3(cos(a), 0.3, sin(a)) * 0.6), 0)
			for i in 6:
				blade(_spot(0.16), r() * TAU, rr(0.18, 0.32), 0.014, 0.10, pc("cotton", 3), pc("cotton", 4))
		"deadstalk":
			for i in 8:
				blade(_spot(0.19), r() * TAU, rr(0.22, 0.56), 0.020, rr(0.05, 0.26), pc("deadstalk", 0), pc("deadstalk", 1), 0.7)
			_stalks(2, 0.10, 0.45, 0.70, func(t: Vector3, _a: float, _h: float) -> void:
				head(t, 7, 0.035, 0.012, 0.25, pc("deadstalk", 2), pc("deadstalk", 3), pc("deadstalk", 4), 0.012, Vector3.ZERO, LEAF), 1, 0.09, hx("deadstalk", 5))
		"pebbles":
			for i in 7:
				var p := _spot(0.32)
				var s := rr(0.025, 0.065)
				var col := pc("pebbles", 0) * rr(0.7, 1.25)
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
				stem(p, top, 0.010, 0.005, pc("sprout", 0), pc("sprout", 1), 3, 0.6)
				for k in 9:
					var a := 2.4 * float(k) + float(s)
					leaf(p.lerp(top, 0.35 + 0.072 * float(k)), Vector3(cos(a), 0.45, sin(a)), 0.13 - 0.007 * float(k), 0.065, 0.2, pc("sprout", 2), pc("sprout", 3), LEAF, 0.8)
		"saltwort":
			for i in 12:
				var p := _spot(0.2)
				stem(p, p * 1.25 + Vector3(0, rr(0.08, 0.18), 0), 0.014, 0.009, pc("saltwort", 0), pc("saltwort", 1), 4, 0.3)
		"succulent":
			for ring in 3:
				for i in 7:
					var a := TAU * (float(i) + 0.5 * float(ring)) / 7.0
					leaf(Vector3.ZERO, Vector3(cos(a), 0.35 + 0.6 * float(ring), sin(a)), 0.17 - 0.03 * float(ring), 0.055, 0.35, pc("succulent", 0), pc("succulent", 1), LEAF, 0.05)
