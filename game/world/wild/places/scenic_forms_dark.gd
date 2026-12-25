extends "res://world/wild/places/scenic_forms_b.gd"
## The two places near home that this world's own history puts there (docs/cloud/y/PLACES.md, "Two places the past has left"):
## the carved stone, whose picture is cut from the event it tells, and the dark place, which is a field, a gibbet, a lime pit or a
## burnt farm by what happened. Shaped as the scenic forms are, but from a `spec` that says which event and what has been done here.
## Worker-safe: everything typed (tools/op_lint).
##
## spec: {stage: 0 as it was left, 1 put right, 2 robbed; tints: the realms' colours; relief: marks_of()'s; year; clean; struck; posy}

const DARK := {
	"told_stone": {"spot": Vector3(0.0, 0.0, 2.1), "radius": 3.6, "seen": 46.0, "tall": 2.6},
	"war_field": {"spot": Vector3(0.0, 0.0, 5.0), "radius": 7.5, "seen": 60.0, "tall": 3.4},
	"gibbet": {"spot": Vector3(0.0, 0.0, 2.6), "radius": 3.6, "seen": 80.0, "tall": 4.5},
	"lime_pit": {"spot": Vector3(0.0, 0.0, 3.4), "radius": 5.0, "seen": 50.0, "tall": 2.4},
	"burnt_farm": {"spot": Vector3(0.6, 0.0, 4.4), "radius": 6.5, "seen": 70.0, "tall": 4.4},
}

var spec: Dictionary = {}


static func make_dark(id: String, key: int, ground: PackedFloat32Array, p_spec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var m: RefCounted = (load("res://world/wild/places/scenic_forms_dark.gd") as GDScript).new()
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd make_dark:22")
	m.set(&"sd", key)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd make_dark:23")
	m.set(&"grid", ground)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd make_dark:24")
	m.set(&"spec", p_spec)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd make_dark:25")
	m.call(&"set_groups", _roles)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd make_dark:26")
	m.call(&"_tint", p_spec.get("tints", []))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd make_dark:27")
	(m.get(&"g") as Dictionary)["moss"] = _roles.get("told_moss", []).map(func(hx: String) -> Color: return Color(hx).srgb_to_linear())      # a drier moss, in the open
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd make_dark:28")
	m.call(&"_shape_told", id)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd make_dark:29")
	var out: Dictionary = m.call(&"result")
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd make_dark:30")
	for k: String in ["solids", "water", "lights", "beasts", "swing", "ride", "lamp"]:
		out[k] = m.get(StringName(k))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd make_dark:32")
	var f: Dictionary = DARK[id]
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd make_dark:33")
	out["spot"] = f["spot"]
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd make_dark:34")
	out["radius"] = f["radius"]
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd make_dark:35")
	return out


func _shape_told(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	stream(1000)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _shape_told:40")
	call(StringName("_f_" + id))


## A spec from plain words, for the studio and the tests: {scene, arms, season, many, year, stage, clean, struck, posy, tints}.
static func sample(q: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := q.duplicate()
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd sample:46")
	out["relief"] = marks_of(WildPlaces.load_json("surfacing/dark_places.json").get("relief", {}), q)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd sample:47")
	return out


## The realms' own colours, dulled by weather: roles tint_0, tint_1 ...
func _tint(list: Array) -> void:
	var zzt := Time.get_ticks_usec()
	for i in list.size():
		var q := Color(String(list[i])).srgb_to_linear()
		var grey := q.get_luminance()
		g["tint_%d" % i] = [q.lerp(Color(grey, grey, grey), 0.30), q.lerp(Color(grey, grey, grey), 0.45) * 0.86]


func _has_tint(i: int) -> String:
	var zzt := Time.get_ticks_usec()
	var role := "tint_%d" % i
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _has_tint:60")
	return role if g.has(role) else ("cloth" if i == 0 else "blue")


func _stage() -> int:
	var zzt := Time.get_ticks_usec()
	return int(spec.get("stage", 0))


# ------------------------------------------------------------------ the picture

## One mark of a picture, ready to cut: [shape, hollow (1 cuts in), deep, named (1: what a chisel would strike out), numbers ...].
## Shapes: 0 a line from thick to thin, 1 an oval, 2 a box, 3 a triangle, 4 a piece of a ring. Lengths are the picture's: x -1 to 1, y 0 to 1.5.
const SHAPES := {"l": 0, "e": 1, "b": 2, "t": 3, "a": 4}


## The marks of an event's picture. `doc`: data/surfacing/dark_places.json relief (motifs, arms, scenes, sky). `ev`: {scene, arms: [a realm's
## charge ...], season, many: how much of what comes in numbers}. Main thread.
static func marks_of(doc: Dictionary, ev: Dictionary) -> Array[PackedFloat32Array]:
	var zzt := Time.get_ticks_usec()
	var out: Array[PackedFloat32Array] = [PackedFloat32Array([2, 0, 0.45, 0, 0.0, 0.035, 0.98, 0.035, 0.0])]
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd marks_of:78")
	var motifs: Dictionary = doc.get("motifs", {})
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd marks_of:79")
	var arms: Dictionary = doc.get("arms", {})
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd marks_of:80")
	var borne: Array = ev.get("arms", [])
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd marks_of:81")
	for q: Dictionary in (doc.get("scenes", {}) as Dictionary).get(String(ev.get("scene", "")), []):
		if int(q.get("many", 0)) > int(ev.get("many", 0)):
			continue
		var m := String(q["m"])
		if m == "@sky":
			m = String((doc.get("sky", {}) as Dictionary).get(String(ev.get("season", "summer")), "sun"))
		var at := Vector2(float(q["x"]), float(q["y"]))
		var s := float(q["s"])
		var f := -1.0 if bool(q.get("f", false)) else 1.0
		var deep := float(q.get("d", 1.0))
		var named := float(q.get("name", 0))
		for pr: Array in motifs.get(m, []):
			out.append(_set_mark(pr, at, s, f, deep, named))
		if q.has("arms") and not borne.is_empty():
			var ch := String(borne[mini(int(q["arms"]), borne.size() - 1)])
			var off := Vector2(0.255 * f, 1.27) if m == "banner" else Vector2(0.0, 0.02)
			for pr: Array in arms.get(ch, []):
				out.append(_set_mark(pr, at + off * s, s * 1.12, 1.0, deep + 0.3, named))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd marks_of:99")
	return out


static func _set_mark(pr: Array, at: Vector2, s: float, f: float, deep: float, named: float) -> PackedFloat32Array:
	var zzt := Time.get_ticks_usec()
	var t := String(pr[0])
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _set_mark:104")
	var hollow := 1.0 if t.length() > 1 else 0.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _set_mark:105")
	t = t.right(1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _set_mark:106")
	var a := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _set_mark:107")
	for k in range(1, pr.size()):
		a.append(float(pr[k]))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _set_mark:109")
	var out := PackedFloat32Array([float(SHAPES[t]), hollow, deep, named])
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _set_mark:110")
	match t:
		"l":
			out.append_array([at.x + f * a[0] * s, at.y + a[1] * s, at.x + f * a[2] * s, at.y + a[3] * s, a[4] * s, a[5] * s])
		"e":
			out.append_array([at.x + f * a[0] * s, at.y + a[1] * s, a[2] * s, a[3] * s, f * deg_to_rad(a[4] if a.size() > 4 else 0.0)])
		"b":
			out.append_array([at.x + f * a[0] * s, at.y + a[1] * s, a[2] * s * 0.5, a[3] * s * 0.5, f * deg_to_rad(a[4] if a.size() > 4 else 0.0)])
		"t":
			out.append_array([at.x + f * a[0] * s, at.y + a[1] * s, at.x + f * a[2] * s, at.y + a[3] * s, at.x + f * a[4] * s, at.y + a[5] * s])
		"a":
			out.append_array([at.x + f * a[0] * s, at.y + a[1] * s, a[2] * s, a[3] * s, deg_to_rad(a[4] if f > 0.0 else 180.0 - a[5]), deg_to_rad(a[5] if f > 0.0 else 180.0 - a[4])])
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _set_mark:121")
	return out


## How far (x, y) lies outside a mark (under nought: inside it).
static func _off(m: PackedFloat32Array, x: float, y: float) -> float:
	var zzt := Time.get_ticks_usec()
	match int(m[0]):
		0:
			var d := Vector2(m[6] - m[4], m[7] - m[5])
			var l := maxf(d.length_squared(), 1e-9)
			var k := clampf(((x - m[4]) * d.x + (y - m[5]) * d.y) / l, 0.0, 1.0)
			return Vector2(x - m[4] - d.x * k, y - m[5] - d.y * k).length() - lerpf(m[8], m[9], k)
		1:
			var q := Vector2(x - m[4], y - m[5]).rotated(-m[8])
			return (Vector2(q.x / m[6], q.y / m[7]).length() - 1.0) * minf(m[6], m[7])
		2:
			var q := Vector2(x - m[4], y - m[5]).rotated(-m[8])
			return maxf(absf(q.x) - m[6], absf(q.y) - m[7])
		3:
			var a := Vector2(m[4], m[5])
			var b := Vector2(m[6], m[7])
			var c3 := Vector2(m[8], m[9])
			var way := 1.0 if (b - a).cross(c3 - a) > 0.0 else -1.0
			var q := Vector2(x, y)
			var e0 := (b - a).normalized()
			var e1 := (c3 - b).normalized()
			var e2 := (a - c3).normalized()
			return maxf(maxf(-way * e0.cross(q - a), -way * e1.cross(q - b)), -way * e2.cross(q - c3))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _off:148")
	var o := Vector2(x - m[4], y - m[5])
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _off:149")
	var half := (m[9] - m[8]) * 0.5
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _off:150")
	if absf(wrapf(o.angle() - m[8] - half, -PI, PI)) <= half:
		return absf(o.length() - m[6]) - m[7]
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _off:152")
	return minf(o.distance_to(Vector2.from_angle(m[8]) * m[6]), o.distance_to(Vector2.from_angle(m[9]) * m[6])) - m[7]


## The least box round a mark, (x0, y0, x1, y1).
static func _bounds(m: PackedFloat32Array) -> Vector4:
	var zzt := Time.get_ticks_usec()
	match int(m[0]):
		0:
			var r0 := maxf(m[8], m[9])
			return Vector4(minf(m[4], m[6]) - r0, minf(m[5], m[7]) - r0, maxf(m[4], m[6]) + r0, maxf(m[5], m[7]) + r0)
		3:
			return Vector4(minf(m[4], minf(m[6], m[8])), minf(m[5], minf(m[7], m[9])), maxf(m[4], maxf(m[6], m[8])), maxf(m[5], maxf(m[7], m[9])))
		4:
			return Vector4(m[4] - m[6] - m[7], m[5] - m[6] - m[7], m[4] + m[6] + m[7], m[5] + m[6] + m[7])
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _bounds:165")
	var w := Vector2(m[6], m[7]).length()
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _bounds:166")
	return Vector4(m[4] - w, m[5] - w, m[4] + w, m[5] + w)


## A height field of a picture: the marks one over another as a mason lays them, each with its edge cut round it. `nx` by `ny` points over
## x0..x1, y0..y1. Returns the heights, 0 the ground, 1 a full figure. Also used by the test (two events, two pictures).
static func carve(marks: Array[PackedFloat32Array], nx: int, ny: int, box4: Vector4) -> PackedFloat32Array:
	var zzt := Time.get_ticks_usec()
	const SOFT := 0.045
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd carve:173")
	const GAP := 0.022
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd carve:174")
	var h := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd carve:175")
	h.resize(nx * ny)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd carve:176")
	var ux := (box4.z - box4.x) / float(nx - 1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd carve:177")
	var uy := (box4.w - box4.y) / float(ny - 1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd carve:178")
	for m in marks:
		var b := _bounds(m)
		var i0 := clampi(floori((b.x - GAP - box4.x) / ux), 0, nx - 1)
		var i1 := clampi(ceili((b.z + GAP - box4.x) / ux), 0, nx - 1)
		var j0 := clampi(floori((b.y - GAP - box4.y) / uy), 0, ny - 1)
		var j1 := clampi(ceili((b.w + GAP - box4.y) / uy), 0, ny - 1)
		for j in range(j0, j1 + 1):
			var y := box4.y + float(j) * uy
			for i in range(i0, i1 + 1):
				var s := _off(m, box4.x + float(i) * ux, y)
				if s > GAP:
					continue
				var o := j * nx + i
				if m[1] > 0.5:
					h[o] = h[o] * (1.0 - 0.72 * clampf(0.5 - s / 0.02, 0.0, 1.0))
				elif s < 0.0:
					var q := 1.0 - clampf(-s / SOFT, 0.0, 1.0)
					h[o] = m[2] * (0.45 + 0.55 * sqrt(1.0 - q * q))
				else:
					h[o] = minf(h[o], h[o] * s / GAP * 0.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd carve:198")
	return h


## The year as a mason cuts it, in strokes: [from, to] pairs about x 0, a unit high.
static func year_strokes(year: int) -> Array[PackedVector2Array]:
	var zzt := Time.get_ticks_usec()
	var out: Array[PackedVector2Array] = []
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd year_strokes:204")
	var words := ""
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd year_strokes:205")
	var left := year
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd year_strokes:206")
	for row: Array in [[1000, "M"], [900, "CM"], [500, "D"], [400, "CD"], [100, "C"], [90, "XC"], [50, "L"], [40, "XL"], [10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]:
		while left >= int(row[0]):
			words += String(row[1])
			left -= int(row[0])
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd year_strokes:210")
	if words == "":
		words = "O"
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd year_strokes:212")
	var glyph := {"I": [[0.0, 0.0, 0.0, 1.0]], "V": [[-0.32, 1.0, 0.0, 0.0], [0.0, 0.0, 0.32, 1.0]], "X": [[-0.30, 1.0, 0.30, 0.0], [-0.30, 0.0, 0.30, 1.0]],
		"L": [[-0.2, 1.0, -0.2, 0.0], [-0.2, 0.0, 0.28, 0.0]], "C": [[0.26, 0.92, -0.10, 1.0], [-0.10, 1.0, -0.30, 0.5], [-0.30, 0.5, -0.10, 0.0], [-0.10, 0.0, 0.26, 0.08]],
		"D": [[-0.26, 0.0, -0.26, 1.0], [-0.26, 1.0, 0.24, 0.7], [0.24, 0.7, 0.24, 0.3], [0.24, 0.3, -0.26, 0.0]], "M": [[-0.4, 0.0, -0.3, 1.0], [-0.3, 1.0, 0.0, 0.3], [0.0, 0.3, 0.3, 1.0], [0.3, 1.0, 0.4, 0.0]],
		"O": [[-0.28, 0.5, 0.0, 1.0], [0.0, 1.0, 0.28, 0.5], [0.28, 0.5, 0.0, 0.0], [0.0, 0.0, -0.28, 0.5]]}
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd year_strokes:216")
	var wide := {"I": 0.34, "V": 0.86, "X": 0.86, "L": 0.72, "C": 0.76, "D": 0.76, "M": 1.02, "O": 0.8}
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd year_strokes:217")
	var all := 0.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd year_strokes:218")
	for k in words.length():
		all += float(wide[words[k]])
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd year_strokes:220")
	var x := -all * 0.5
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd year_strokes:221")
	for k in words.length():
		var w := float(wide[words[k]])
		for st: Array in glyph[words[k]]:
			out.append(PackedVector2Array([Vector2(x + w * 0.5 + float(st[0]), float(st[1])), Vector2(x + w * 0.5 + float(st[2]), float(st[3]))]))
		x += w
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd year_strokes:226")
	return out


# ------------------------------------------------------------------ the carved stone

const ST_W := 0.98                     # half its width at the shoulder
const ST_H := 2.62
const PIC_Y := 1.02                    # the picture's foot, metres up the stone
const PIC_K := 0.80                    # metres to one of the picture's units


## The stone's edge at an angle round its middle: a rough slab, wider at the shoulder, broken at one corner of its head.
func _st_edge(a: float) -> Vector2:
	var zzt := Time.get_ticks_usec()
	var u := Vector2(cos(a), sin(a))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _st_edge:240")
	var hx := ST_W + 0.05 * sin(a * 3.0 + float(posmod(sd, 7)))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _st_edge:241")
	var hy := ST_H * 0.5 + 0.08 * u.x * (1.0 if posmod(sd, 2) == 0 else -1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _st_edge:242")
	var k := pow(pow(absf(u.x) / hx, 5.0) + pow(absf(u.y) / hy, 5.0), -0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _st_edge:243")
	var q := u * k * (1.0 + 0.022 * (VoxelVolume.hash3(int(a * 40.0), sd, 77) - 0.5))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _st_edge:244")
	return Vector2(q.x * (1.0 - 0.07 * smoothstep(0.2, 1.0, q.y)), q.y + ST_H * 0.5 - 0.12)


func _lit_tone(p0: Vector3, clean: bool, low: float, struck: float) -> Color:
	var zzt := Time.get_ticks_usec()
	var a := VoxelVolume.hash3(int(p0.x * 23.0) + 900, int(p0.y * 23.0) + 900, sd)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _lit_tone:249")
	var broad := 0.5 + 0.25 * sin(p0.x * 5.1 + float(posmod(sd, 11))) + 0.25 * sin(p0.y * 3.7 + p0.x * 2.3 + float(posmod(sd, 5)))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _lit_tone:250")
	var cc := col("told", 0.4 + 0.2 * a, lerpf(0.90, 1.08, broad))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _lit_tone:251")
	if clean:
		if low > 0.0:                                 # what is left of the old red in the ground of the picture
			cc = cc.lerp(col("told_red", a, 0.95), 0.62 * low)
	else:
		var grown := smoothstep(0.50, 0.80, 0.55 * broad + 0.45 * a + 0.26 * low + 0.20 * smoothstep(0.9, 0.2, p0.y) + 0.22 * smoothstep(2.1, 2.5, p0.y))
		cc = cc.lerp(col("moss" if broad > 0.42 else "lichen", a, 0.52 if broad > 0.42 else 0.92), 0.74 * grown)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _lit_tone:257")
	return cc.lerp(col("told_cut", a, 1.1), struck)


## The picture and the year under it, one sheet of `nx` by `ny` points let into the stone's face.
func _picture(front: float) -> void:
	var zzt := Time.get_ticks_usec()
	const NX := 128
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _picture:263")
	const NY := 118
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _picture:264")
	var clean := bool(spec.get("clean", false))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _picture:265")
	var struck := bool(spec.get("struck", false))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _picture:266")
	var marks: Array[PackedFloat32Array] = []
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _picture:267")
	marks.assign(spec.get("relief", []))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _picture:268")
	var span := Vector4(-1.04, -0.42, 1.04, 1.56)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _picture:269")
	var h := carve(marks, NX, NY, span)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _picture:270")
	var gouge := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _picture:271")
	gouge.resize(NX * NY)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _picture:272")
	if struck:                                       # the chisel went over what bears a name, stroke by stroke
		for m in marks:
			if m[3] < 0.5:
				continue
			var b := _bounds(m)
			for k in 1 if (b.z - b.x) * (b.w - b.y) < 0.02 else 2:
				var at := Vector2(rr(b.x, b.z), rr(b.y, b.w))
				var way := Vector2.from_angle(-0.9 + rr(-0.35, 0.35)) * rr(0.03, 0.08)
				var cut := PackedFloat32Array([0.0, 0.0, 1.0, 0.0, at.x - way.x, at.y - way.y, at.x + way.x, at.y + way.y, 0.021, 0.012])
				var cb := _bounds(cut)
				for j in range(clampi(int((cb.y - span.y) / (span.w - span.y) * float(NY - 1)), 0, NY - 1), clampi(int((cb.w - span.y) / (span.w - span.y) * float(NY - 1)) + 2, 0, NY)):
					for i in range(clampi(int((cb.x - span.x) / (span.z - span.x) * float(NX - 1)), 0, NX - 1), clampi(int((cb.z - span.x) / (span.z - span.x) * float(NX - 1)) + 2, 0, NX)):
						if _off(cut, lerpf(span.x, span.z, float(i) / float(NX - 1)), lerpf(span.y, span.w, float(j) / float(NY - 1))) < 0.008:
							gouge[j * NX + i] = 1.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _picture:286")
	var strokes := year_strokes(int(spec.get("year", 0)))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _picture:287")
	var pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _picture:288")
	var low := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _picture:289")
	pts.resize(NX * NY)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _picture:290")
	low.resize(NX * NY)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _picture:291")
	for j in NY:
		var y := lerpf(span.y, span.w, float(j) / float(NY - 1))
		for i in NX:
			var x := lerpf(span.x, span.z, float(i) / float(NX - 1))
			var o := j * NX + i
			var within := minf(minf(x + 0.99, 0.99 - x), minf(y, 1.51 - y))
			var into := smoothstep(0.0, 0.022, within)
			var up := h[o] * into
			if gouge[o] > 0.5:
				up *= 0.30
			var z := -0.036 * into + 0.046 * up
			var hollow := into * (1.0 - clampf(up * 3.0, 0.0, 1.0))
			if y < -0.06 and y > -0.40:                 # the year
				for st in strokes:
					var a := Vector2(st[0].x * 0.20, -0.33 + st[0].y * 0.20)
					var b := Vector2(st[1].x * 0.20, -0.33 + st[1].y * 0.20)
					var near := Geometry2D.get_closest_point_to_segment(Vector2(x, y), a, b).distance_to(Vector2(x, y))
					var inn := 1.0 - smoothstep(0.006, 0.020, near)
					z = minf(z, -0.020 * inn)
					hollow = maxf(hollow, inn)
			var grain := (VoxelVolume.hash3(i * 3 + 11, j * 5 + 7, sd) - 0.5) * (0.0022 if clean else 0.0045)
			pts[o] = Vector3(x * PIC_K, PIC_Y + y * PIC_K, front + z + grain)
			low[o] = hollow
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _picture:314")
	var first := v.size()
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _picture:315")
	for j in NY:
		for i in NX:
			var o := j * NX + i
			var dx := pts[j * NX + mini(i + 1, NX - 1)] - pts[j * NX + maxi(i - 1, 0)]
			var dy := pts[mini(j + 1, NY - 1) * NX + i] - pts[maxi(j - 1, 0) * NX + i]
			var shut := 0.0                                 # how far it lies under what stands round it
			for q: Vector2i in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3)]:
				shut += maxf(pts[clampi(j + q.y, 0, NY - 1) * NX + clampi(i + q.x, 0, NX - 1)].z - pts[o].z, 0.0)
			var cc := _lit_tone(pts[o], clean, low[o], gouge[o] * 0.85)
			cc.a = clampf(1.0 - shut * 11.0, 0.25, 1.0)
			var dark := clampf(1.0 - shut * 5.0, 0.55, 1.0)
			cc.r *= dark
			cc.g *= dark
			cc.b *= dark
			_corner(pts[o], dx.cross(dy).normalized(), cc)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _picture:330")
	for j in NY - 1:
		for i in NX - 1:
			var o := first + j * NX + i
			ix.append_array([o, o + NX, o + 1, o + 1, o + NX, o + NX + 1])


func _corner(at_p: Vector3, nm: Vector3, cc: Color) -> void:
	var zzt := Time.get_ticks_usec()
	v.append(org + at_p.rotated(Vector3.UP, turn_y))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _corner:338")
	n.append(nm.rotated(Vector3.UP, turn_y))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _corner:339")
	c.append(cc)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _corner:340")
	uv.append(Vector2(0.0, STONE))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _corner:341")
	uv2.append(Vector2(org.x, org.z))


## The slab round the picture: rings from the picture's frame out to the edge, round it, and over the back.
func _slab(front: float, thick: float) -> void:
	var zzt := Time.get_ticks_usec()
	const N := 72
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _slab:347")
	var clean := bool(spec.get("clean", false))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _slab:348")
	var mid := Vector2(0.0, PIC_Y + 0.57 * PIC_K)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _slab:349")
	var hw := 1.04 * PIC_K
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _slab:350")
	var y0 := PIC_Y - 0.42 * PIC_K
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _slab:351")
	var y1 := PIC_Y + 1.56 * PIC_K
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _slab:352")
	var rings: Array[PackedVector3Array] = []
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _slab:353")
	for ring in 8:
		var pts := PackedVector3Array()
		for k in N:
			var a := TAU * float(k) / float(N)
			var u := Vector2(cos(a), sin(a))
			var lim := minf(hw / maxf(absf(u.x), 0.0001), ((y1 - mid.y) if u.y > 0.0 else (mid.y - y0)) / maxf(absf(u.y), 0.0001))
			var inner := mid + u * lim
			var outer := _st_edge(atan2((inner.y - ST_H * 0.5 + 0.12) / (ST_H * 0.5), inner.x / ST_W))
			var wob := (VoxelVolume.hash3(k * 7 + ring * 31, sd, 41) - 0.5)
			var p2 := Vector3.ZERO
			match ring:
				0: p2 = Vector3(inner.x, inner.y, front)
				1: p2 = Vector3(lerpf(inner.x, outer.x, 0.45), lerpf(inner.y, outer.y, 0.45), front + 0.012 + wob * 0.022)
				2: p2 = Vector3(lerpf(inner.x, outer.x, 0.86), lerpf(inner.y, outer.y, 0.86), front - 0.006 + wob * 0.03)
				3: p2 = Vector3(outer.x, outer.y, front - 0.07 + wob * 0.04)
				4: p2 = Vector3(outer.x * (1.015 + wob * 0.03), outer.y + wob * 0.03, front - thick * 0.5)
				5: p2 = Vector3(outer.x * 0.985, outer.y - 0.01, front - thick + 0.05 + wob * 0.05)
				6: p2 = Vector3(outer.x * 0.72, lerpf(mid.y, outer.y, 0.74), front - thick - 0.03 + wob * 0.07)
				7: p2 = Vector3(0.0, mid.y, front - thick - 0.05)
			pts.append(p2)
		rings.append(pts)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _slab:374")
	for ring in 7:
		for k in N:
			var k2 := posmod(k + 1, N)
			var a := rings[ring][k]
			var b := rings[ring][k2]
			var d := rings[ring + 1][k]
			var e := rings[ring + 1][k2]
			for t: Array in [[a, b, e], [a, e, d]]:
				var p0: Vector3 = t[0]
				var p1: Vector3 = t[1]
				var p3: Vector3 = t[2]
				var nm := (p1 - p0).cross(p3 - p0)
				if nm.length() < 1e-9:
					continue
				nm = nm.normalized()
				var ce := (p0 + p1 + p3) / 3.0
				if nm.dot(ce - Vector3(0.0, mid.y, front - thick * 0.5)) < 0.0:
					nm = -nm
				var cc := _lit_tone(ce, clean and ring < 3, 0.0, 0.0)
				var k3 := 0.94 if ring < 2 else 0.86
				cc = Color(cc.r * k3, cc.g * k3, cc.b * k3, 0.95)
				tri(p0, p1, p3, nm, cc, cc, cc, Vector3.ZERO, STONE, Vector2(p0.x, p0.z))


func _f_told_stone() -> void:
	var zzt := Time.get_ticks_usec()
	const FRONT := 0.17
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_told_stone:400")
	var clean := bool(spec.get("clean", false))
	# What is left of the wall it was set in: two stumps either side, a few flags to stand on.
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_told_stone:402")
	stream(1100)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_told_stone:403")
	for s: float in [-1.0, 1.0]:
		var rows := 3 if s < 0.0 else 5
		for row in rows:
			var len_n := 4 - (row if s < 0.0 else int(float(row) * 0.6))
			for k in maxi(len_n, 1):
				var x := s * (1.22 + 0.46 * float(k) + 0.22 * float(posmod(row, 2)))
				_block(on(x, -0.05 + 0.03 * s * float(k), 0.13 + 0.25 * float(row)), Vector3(rr(0.42, 0.48), 0.26, 0.46), rr(-0.07, 0.07), "told_wall", 0.10 if clean else 0.45)
		_solid(Vector3(s * 1.95, gy(s * 1.95, 0.0) + 0.5, -0.05), Vector3(1.6, 1.0, 0.5))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_told_stone:411")
	_block(on(2.3, 1.0, 0.10), Vector3(0.46, 0.27, 0.40), 0.7, "told_wall", 0.5, 0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_told_stone:412")
	_block(on(-2.5, 0.75, 0.08), Vector3(0.40, 0.25, 0.42), -0.4, "told_wall", 0.5, -0.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_told_stone:413")
	for k in 7:
		var x := (float(posmod(k, 3)) - 1.0) * 0.74 + rr(-0.05, 0.05) + (0.35 if k > 5 else 0.0)
		var z := 0.72 + 0.56 * float(int(float(k) / 3.0)) + rr(-0.04, 0.04)
		_block(on(x, z, 0.015), Vector3(0.70, 0.07, 0.52), rr(-0.08, 0.08), "told_wall", 0.08 if clean else 0.35)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_told_stone:417")
	stream(1200)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_told_stone:418")
	_slab(FRONT, 0.36)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_told_stone:419")
	_picture(FRONT)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_told_stone:420")
	_solid(Vector3(0.0, 1.25, 0.0), Vector3(1.95, 2.5, 0.42))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_told_stone:421")
	stream(1300)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_told_stone:422")
	for s: float in [-1.0, 1.0]:                       # grass at its foot, thick until somebody clears it
		for k in 7 if clean else 26:
			leaf(on(s * rr(0.25, 1.15), rr(0.24, 0.42), -0.02), Vector3(rr(-0.3, 0.3), 1.0, rr(0.0, 0.4)), rr(0.16, 0.30) if clean else rr(0.24, 0.46), 0.035, Vector3(0.0, 0.8, 0.5), col("turf", r(), 0.7), col("turf", r(), 1.15), 0.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_told_stone:425")
	if bool(spec.get("posy", false)):                  # somebody keeps it now
		_posy(on(0.30, 0.52), 9)
		_candle(on(-0.34, 0.50))
		_candle(on(-0.18, 0.58))


func _posy(o: Vector3, count: int) -> void:
	var zzt := Time.get_ticks_usec()
	for q in count:
		var a := float(q) * 2.4
		var tip := o + Vector3(cos(a) * 0.13, 0.13 + 0.05 * float(posmod(q, 3)), sin(a) * 0.10)
		leaf(o, tip - o, 0.17, 0.04, Vector3.UP, col("bean", r(), 0.8), col("bean", r()), 0.3)
		gem(tip, 0.034, 0.024, ["yolk", "white", "coat_a"][posmod(q, 3)], false)


func _candle(o: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	turned(o, PackedVector2Array([Vector2(0.0, 0.036), Vector2(0.11, 0.032)]), 7, "white", STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _candle:441")
	_of(LAMP, func() -> void: gem(o + Vector3(0.0, 0.15, 0.0), 0.014, 0.04, "gourdlit", false, LAMP))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _candle:442")
	lights.append({"at": org + (o + Vector3(0.0, 0.25, 0.10)).rotated(Vector3.UP, turn_y), "color": lamp_shade("lamp_window"), "energy": 0.8, "range": 3.5, "beat": false})


# ------------------------------------------------------------------ what the dark places share

## One of the dead under a cloak, laid straight, head to -z. Nothing shows but the shape of him.
func _covered(role: String, tone := 1.0) -> void:
	var zzt := Time.get_ticks_usec()
	var l := rr(0.92, 1.04)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _covered:450")
	var pts := PackedVector3Array([Vector3(0, 0.05, 0.98 * l), Vector3(0.01, 0.15, 0.86 * l), Vector3(0, 0.12, 0.45 * l), Vector3(-0.01, 0.17, 0.0), Vector3(0, 0.19, -0.38 * l), Vector3(0, 0.13, -0.60 * l), Vector3(0, 0.16, -0.78 * l), Vector3(0, 0.05, -0.94 * l)])
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _covered:451")
	var ws: Array[float] = [0.10, 0.16, 0.19, 0.25, 0.28, 0.22, 0.17, 0.07]
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _covered:452")
	for i in pts.size() - 1:                           # a cloth laid over: flat sides out to the ground, a ridge along the middle
		for s: float in [-1.0, 1.0]:
			var a := pts[i]
			var b := pts[i + 1]
			var a1 := Vector3(s * ws[i] * 0.72, a.y * 0.72, a.z)
			var b1 := Vector3(s * ws[i + 1] * 0.72, b.y * 0.72, b.z)
			var a2 := Vector3(s * (ws[i] * 1.12 + 0.03 * sin(float(i) * 2.1)), 0.012, a.z)
			var b2 := Vector3(s * (ws[i + 1] * 1.12 + 0.03 * sin(float(i + 1) * 2.1)), 0.012, b.z)
			var cc := col(role, 0.3, tone * rr(0.95, 1.05))
			quad(a, b, b1, a1, Vector3(s * 0.35, 1.0, 0).normalized(), cc, cc, CLOTH)
			var cd := Color(cc.r * 0.80, cc.g * 0.80, cc.b * 0.80, 0.8)
			quad(a1, b1, b2, a2, Vector3(s, 0.45, 0).normalized(), cc, cd, CLOTH)


## A round shield: boards, an iron rim and boss, painted in two halves of a realm's colours. Lies in the plane across `b`'s y.
func _round_shield(ce: Vector3, b: Basis, rad: float, role: String, role2: String) -> void:
	var zzt := Time.get_ticks_usec()
	const N := 14
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _round_shield:469")
	for s in N:
		var a0 := TAU * float(s) / float(N)
		var a1 := TAU * float(s + 1) / float(N)
		var u0 := Vector3(cos(a0), 0.0, sin(a0))
		var u1 := Vector3(cos(a1), 0.0, sin(a1))
		var cc := col(role if posmod(int(float(s) * 4.0 / float(N)), 2) == 0 else role2, r(), 1.0)
		var up := (b * Vector3.UP).normalized()
		tri(ce + b * Vector3(0, 0.05, 0), ce + b * (u0 * rad * 0.9), ce + b * (u1 * rad * 0.9), up, cc, cc, cc, Vector3.ZERO, WOOD, Vector2(ce.x, ce.z))
		var ci := col("metal_dark", r(), 0.9)
		quad(ce + b * (u0 * rad * 0.9), ce + b * (u1 * rad * 0.9), ce + b * (u1 * rad), ce + b * (u0 * rad), up, ci, ci, METAL)
		var cw := col("plank", r(), 0.8)
		tri(ce + b * Vector3(0, -0.02, 0), ce + b * (u0 * rad), ce + b * (u1 * rad), -up, cw, cw, cw, Vector3.ZERO, WOOD, Vector2(ce.x, ce.z))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _round_shield:481")
	mass(ce + b * Vector3(0, 0.05, 0), Vector3(0.085, 0.06, 0.085), "metal_dark", 0.05, 1.1, 0.0, 0.95, METAL)


func _spear(foot: Vector3, tip: Vector3, whole := true) -> void:
	var zzt := Time.get_ticks_usec()
	bough(foot, tip, 0.021, 0.016, "wood", 5, 0.0, 2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _spear:486")
	if whole:
		var d := (tip - foot).normalized()
		leaf(tip - d * 0.03, d, 0.26, 0.065, Vector3(0.3, 0.3, 0.9).normalized(), col("metal_dark", r(), 1.1), col("metal_dark", r(), 1.6), 0.0, 1.0, false, 0.4)


## A standard on its pole, the cloth torn along its foot: the realm's field, its band across.
func _standard(o: Vector3, h: float, lean: Vector3, role: String, role2: String, torn: float) -> void:
	var zzt := Time.get_ticks_usec()
	var tip := o + lean + Vector3(0, h, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _standard:494")
	bough(o - Vector3(0, 0.2, 0), tip, 0.036, 0.026, "wood", 6, 0.0, 3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _standard:495")
	gem(tip + Vector3(0, 0.07, 0), 0.045, 0.11, "finial", false, METAL)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _standard:496")
	var d := (tip - o).normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _standard:497")
	var a := tip - d * 0.10
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _standard:498")
	var arm := Vector3(0.0, 0.0, 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _standard:499")
	arm.x = 0.92
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _standard:500")
	plank(a, a + arm, 0.035, 0.035, "wood")
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _standard:501")
	for k in 7:
		var x0 := 0.03 + 0.125 * float(k)
		var l := 1.35 - torn * (0.55 * absf(sin(float(k) * 2.3 + float(posmod(sd, 5)))) + 0.10 * float(k))
		var bar := role2 if k == 3 or (posmod(sd, 2) == 0 and k == 2) else role
		sheet(a + Vector3(x0, 0.0, 0.0), a + Vector3(x0 + 0.128, 0.0, 0.0), a + Vector3(x0 + 0.128, -l, 0.02), a + Vector3(x0, -l + 0.05 * sin(float(k) * 1.7), 0.02), 1, 6, bar, 1.0, 0.55)


func _trodden(rad: float, count: int, role := "trodden") -> void:
	var zzt := Time.get_ticks_usec()
	for k in count:
		var a := r() * TAU
		var d := sqrt(r()) * rad
		patch(cos(a) * d, sin(a) * d, rr(0.5, 1.5), rr(0.4, 1.1), role, 0.018 + 0.002 * float(posmod(k, 4)), rr(0.80, 1.08), 11)


## A mound of turned earth, long along x.
func _mound(x: float, z: float, half: float, wide: float, high: float, role := "told_earth", cap := "") -> void:
	var zzt := Time.get_ticks_usec()
	var n2 := maxi(3, int(half * 3.4))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _mound:518")
	for k in n2:
		var t := (float(k) + 0.5) / float(n2) * 2.0 - 1.0
		mass(on(x + t * half, z + rr(-0.06, 0.06), 0.0), Vector3(half / float(n2) * 2.5, high * rr(0.86, 1.1) * (1.0 - 0.25 * t * t), wide), role, 0.13, rr(0.94, 1.06), 0.0, 0.95, STONE, -0.2, cap, 0.55)


# ------------------------------------------------------------------ the field

func _f_war_field() -> void:
	var zzt := Time.get_ticks_usec()
	var st := _stage()
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_war_field:527")
	var a := _has_tint(0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_war_field:528")
	var a2 := _has_tint(1) if g.has("tint_1") else "sack"
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_war_field:529")
	var b := _has_tint(2) if g.has("tint_2") else "blue"
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_war_field:530")
	var b2 := _has_tint(3) if g.has("tint_3") else "sack"
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_war_field:531")
	stream(2000)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_war_field:532")
	_trodden(6.4, 26)
	# Two standards: whoever won left his standing, the other's leans.
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_war_field:534")
	_standard(on(-3.4, -2.6), 3.2, Vector3(0.10, 0.0, 0.05), a, a2, 0.35)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_war_field:535")
	_solid(on(-3.4, -2.6, 1.0), Vector3(0.2, 2.0, 0.2))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_war_field:536")
	if st == 0:
		_standard(on(2.9, -3.0), 2.7, Vector3(0.95, -0.35, 0.25), b, b2, 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_war_field:538")
	stream(2100)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_war_field:539")
	var cloaks: Array[String] = [a, "coat_f", b, "sack", a, "coat_e", "coat_b", b]
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_war_field:540")
	if st == 1:
		# In the ground: one long mound, their spears along it, a shield for each side at its head.
		_mound(0.0, -1.1, 3.3, 0.95, 0.62)
		for k in 9:
			var x := -3.1 + 0.78 * float(k)
			_spear(on(x, -1.15, 0.2), on(x + rr(-0.06, 0.06), -1.2, 1.9 + rr(-0.12, 0.12)))
		for s: float in [-1.0, 1.0]:
			_round_shield(on(s * 0.46, -0.20, 0.46), Basis(Vector3.RIGHT, 1.15) * Basis(Vector3.UP, s * 0.4), 0.42, a if s < 0.0 else b, a2 if s < 0.0 else b2)
		_posy(on(0.0, 0.35), 9)
		_solid(on(0.0, -1.1, 0.3), Vector3(6.4, 0.7, 1.5))
	else:
		for k in 8:                                     # those already brought in, side by side
			_put(on(-2.8 + 0.74 * float(k), -1.5 + rr(-0.05, 0.05), 0.02), rr(-0.05, 0.05), _covered.bind(cloaks[k], 0.92))
		for q: Array in [[3.5, 1.1, 1.1], [-3.7, 1.7, 2.3], [2.0, 2.4, 0.4]]:      # and those who lie where they fell
			_put(on(float(q[0]), float(q[1]), 0.02), float(q[2]), _covered.bind(cloaks[int(float(q[2]) * 2.0)], 0.86))
		# The grave somebody has begun, and what he digs with.
		mass(on(-0.2, -4.3, 0.0), Vector3(1.5, 0.42, 0.6), "told_earth", 0.12, 1.0, 0.0, 0.95, STONE, -0.2)
		patch(-0.2, -3.45, 1.4, 0.46, "told_earth", 0.03, 0.55, 16)
		plank(on(1.3, -3.6, 0.0), on(1.42, -3.75, 1.25), 0.04, 0.035, "wood")
		plank(on(1.29, -3.59, -0.05), on(1.30, -3.60, 0.22), 0.17, 0.02, "metal_dark", Vector3.BACK, METAL)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_war_field:560")
	stream(2200)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_war_field:561")
	if st == 0:                                        # what they carried
		for k in 15:
			var an := r() * TAU
			var d := rr(2.2, 6.3)
			var o := on(cos(an) * d, sin(an) * d, 0.0)
			if absf(o.x) < 1.2 and o.z > 1.5:
				continue
			if posmod(k, 3) == 0:
				var way := Vector3(rr(-1, 1), 0.0, rr(-1, 1)).normalized() * 0.95
				_spear(o + Vector3(0, 0.04, 0) - way, o + Vector3(0, 0.07, 0) + way, k != 6)
			else:
				_spear(o - Vector3(0, 0.12, 0), o + Vector3(rr(-0.7, 0.7), rr(1.2, 1.8), rr(-0.7, 0.7)), posmod(k, 4) != 1)
		for q: Array in [[-1.5, 1.5, 0.12, 0.2], [3.9, -0.8, 0.10, -0.2], [-4.6, -0.6, 0.12, 0.1], [1.2, 3.6, 0.10, 0.25], [4.5, 2.5, 0.12, -0.1]]:
			var side := r() < 0.5
			_round_shield(on(float(q[0]), float(q[1]), float(q[2])), Basis(Vector3.UP, r() * TAU) * Basis(Vector3.RIGHT, float(q[3])), 0.42, a if side else b, a2 if side else b2)
		for q: Array in [[-2.4, 2.3], [2.9, 0.2], [0.9, 1.9]]:   # helms
			turned(on(float(q[0]), float(q[1]), 0.0), PackedVector2Array([Vector2(0.0, 0.125), Vector2(0.10, 0.128), Vector2(0.18, 0.095), Vector2(0.235, 0.035), Vector2(0.25, 0.008)]), 10, "metal_dark", METAL, 1.1)
	elif st == 2:                                      # stripped: a few broken shafts and boards
		for k in 6:
			var o := on(rr(-4.5, 4.5), rr(-3.0, 4.0), 0.03)
			_spear(o, o + Vector3(rr(-0.8, 0.8), 0.05, rr(-0.8, 0.8)), false)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_war_field:582")
	if st != 1:
		_wheel(on(4.6, -2.2, 0.10), 0.60)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_war_field:584")
	var birds: Array = [[-4.5, 2.6], [3.2, 3.4], [1.0, -2.6], [4.4, 1.0]] if st != 1 else [[-3.9, 2.8]]
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_war_field:585")
	for q: Array in birds:
		beast("crow", on(float(q[0]), float(q[1])), r() * TAU, "stand")


func _wheel(o: Vector3, rad: float) -> void:
	var zzt := Time.get_ticks_usec()
	for s in 12:
		var a0 := TAU * float(s) / 12.0
		var a1 := TAU * float(s + 1) / 12.0
		if s == 7:
			continue
		var p0 := o + Vector3(cos(a0) * rad, 0.06 + 0.16 * sin(a0), sin(a0) * rad)
		var p1 := o + Vector3(cos(a1) * rad, 0.06 + 0.16 * sin(a1), sin(a1) * rad)
		bough(p0, p1, 0.045, 0.045, "plank", 5, 0.0, 1)
		if posmod(s, 2) == 0:
			bough(o + Vector3(0, 0.08, 0), p0, 0.028, 0.028, "wood", 4, 0.0, 1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _wheel:600")
	mass(o + Vector3(0, 0.08, 0), Vector3(0.11, 0.09, 0.11), "plank", 0.1, 0.9, 0.0, 0.95, WOOD)


# ------------------------------------------------------------------ the gibbet

func _f_gibbet() -> void:
	var zzt := Time.get_ticks_usec()
	const H := 4.15
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_gibbet:607")
	const REACH := 1.25
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_gibbet:608")
	var st := _stage()
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_gibbet:609")
	stream(3000)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_gibbet:610")
	_trodden(1.9, 7)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_gibbet:611")
	for k in 9:                                       # stones wedged round the foot
		var a := TAU * float(k) / 9.0
		_stone(on(cos(a) * rr(0.26, 0.40), sin(a) * rr(0.26, 0.40), 0.03), Vector3(rr(0.14, 0.24), rr(0.10, 0.18), rr(0.12, 0.2)), 0.3, false)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_gibbet:614")
	var foot := on(0, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_gibbet:615")
	box(foot + Vector3(0.0, H * 0.5, 0.0), Vector3(0.24, H + 0.2, 0.24), Basis(Vector3.UP, 0.04), "gibbet_wood", WOOD, 0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_gibbet:616")
	box(foot + Vector3(REACH * 0.5 - 0.10, H - 0.10, 0.0), Vector3(REACH + 0.45, 0.19, 0.19), Basis(Vector3.BACK, 0.025), "gibbet_wood", WOOD, 0.95)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_gibbet:617")
	plank(foot + Vector3(0.05, H - 1.05, 0.0), foot + Vector3(0.90, H - 0.17, 0.0), 0.12, 0.12, "gibbet_wood", Vector3.BACK, WOOD, 0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_gibbet:618")
	box(foot + Vector3(0.0, H + 0.12, 0.0), Vector3(0.34, 0.07, 0.34), Basis.IDENTITY, "gibbet_wood", WOOD, 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_gibbet:619")
	for k in 5:                                       # spikes, so that nobody climbs it by night
		plank(foot + Vector3(-0.13, 2.0 + 0.09 * float(k), 0.08 - 0.04 * float(k)), foot + Vector3(-0.30, 2.05 + 0.09 * float(k), 0.12 - 0.06 * float(k)), 0.025, 0.02, "metal_dark", Vector3.UP, METAL)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_gibbet:621")
	_solid(foot + Vector3(0, 1.5, 0), Vector3(0.34, 3.0, 0.34))
	# The board: what he did, for those who can read, and a rope cut beside it for those who cannot.
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_gibbet:623")
	_put(foot + Vector3(0.0, 1.52, 0.15), 0.0, func() -> void:
		for k in 2:
			box(Vector3(0.0, -0.11 + 0.22 * float(k), 0.0), Vector3(0.98, 0.205, 0.035), Basis(Vector3.BACK, 0.03), "driftwood", WOOD, 1.1)
		for ln in 3:
			var x := -0.40
			while x < 0.20:
				var l := rr(0.06, 0.16)
				plank(Vector3(x, 0.10 - 0.105 * float(ln), 0.024), Vector3(minf(x + l, 0.24), 0.10 - 0.105 * float(ln), 0.024), 0.032, 0.008, "ink", Vector3.BACK)
				x += l + 0.04
		var knot := PackedVector3Array()
		var kr := PackedFloat32Array()
		for k in 11:
			var a := -PI * 0.5 + TAU * float(k) / 10.0
			knot.append(Vector3(0.36 + cos(a) * 0.055, -0.05 + sin(a) * 0.075, 0.03))
			kr.append(0.009)
		limb(knot, kr, "ink", 4)
		plank(Vector3(0.36, 0.02, 0.026), Vector3(0.36, 0.16, 0.026), 0.018, 0.008, "ink", Vector3.BACK))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_gibbet:640")
	var eye := foot + Vector3(REACH - 0.05, H - 0.20, 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_gibbet:641")
	swing = Vector4(0.25, 1.0, 0.045, 4.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_gibbet:642")
	stream(3100)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_gibbet:643")
	if st == 1:
		# Down: the cage stands open on the grass, the chain hangs to nothing, and there is a grave.
		_hung(eye, func() -> void: _of(METAL + HANGS, func() -> void: _chain(eye, 0.75)))
		_put(on(1.9, 0.75), 0.6, func() -> void: _cage(Vector3(0.0, 1.62, 0.0), true, METAL))
		_solid(on(1.9, 0.75, 0.8), Vector3(0.8, 1.6, 0.8))
		_mound(-1.45, 0.95, 0.85, 0.42, 0.34)
		_stone(on(-2.42, 0.95, 0.16), Vector3(0.14, 0.30, 0.22), 0.2, false)
		_posy(on(-1.35, 1.45), 9)
	else:
		_hung(eye, func() -> void:
			_of(METAL + HANGS, func() -> void: _chain(eye, 0.55))
			_cage(eye - Vector3(0, 0.55, 0), false, METAL + HANGS)
			_of(CLOTH + HANGS, func() -> void: _hooded(eye - Vector3(0, 0.55, 0), st == 2)))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_gibbet:656")
	if st != 1:
		beast("crow", foot + Vector3(-0.02, H + 0.16, 0.0), 0.9, "stand")
		beast("crow", foot + Vector3(1.40, H + 0.02, 0.0), -0.6, "stand")
		_posy(on(0.62, 0.55), 5)                         # somebody comes


func _chain(eye: Vector3, l: float) -> void:
	var zzt := Time.get_ticks_usec()
	var links := int(l / 0.085)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _chain:664")
	for k in links:
		var o := eye - Vector3(0, 0.0425 + 0.085 * float(k), 0)
		var side := Vector3(0.022, 0, 0) if posmod(k, 2) == 0 else Vector3(0, 0, 0.022)
		for s: float in [-1.0, 1.0]:
			plank(o + side * s + Vector3(0, 0.05, 0), o + side * s - Vector3(0, 0.05, 0), 0.013, 0.013, "metal_dark", Vector3.BACK if posmod(k, 2) == 0 else Vector3.RIGHT, METAL)
		plank(o - side + Vector3(0, 0.05, 0), o + side + Vector3(0, 0.05, 0), 0.013, 0.013, "metal_dark", Vector3.UP, METAL)


## The cage, hanging from `top`: six ribs and four hoops, 1.75 m. `open`: its front swung out.
func _cage(top: Vector3, open: bool, kind: float) -> void:
	var zzt := Time.get_ticks_usec()
	var prof: Array[Vector2] = [Vector2(0.0, 0.03), Vector2(-0.14, 0.17), Vector2(-0.38, 0.27), Vector2(-0.85, 0.29), Vector2(-1.30, 0.24), Vector2(-1.62, 0.16)]
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _cage:675")
	_of(kind, func() -> void:
		for k in 6:
			var a := TAU * (float(k) + 0.5) / 6.0
			if open and (k == 1):
				continue
			var pts := PackedVector3Array()
			var rad := PackedFloat32Array()
			for q in prof:
				pts.append(top + Vector3(cos(a) * q.y, q.x, sin(a) * q.y))
				rad.append(0.016)
			limb(pts, rad, "metal_dark", 4)
		for q: Vector2 in [prof[1], prof[2], prof[3], prof[4], prof[5]]:
			var ring := PackedVector3Array()
			var rr2 := PackedFloat32Array()
			for k in 15:
				var a := TAU * float(k) / 14.0
				ring.append(top + Vector3(cos(a) * q.y, q.x, sin(a) * q.y))
				rr2.append(0.018)
			limb(ring, rr2, "metal_dark", 4)
		for k in 3:                                     # its floor
			plank(top + Vector3(-0.15, -1.62, -0.09 + 0.09 * float(k)), top + Vector3(0.15, -1.62, -0.09 + 0.09 * float(k)), 0.03, 0.012, "metal_dark", Vector3.UP, METAL))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _cage:696")
	if open:
		_of(METAL, func() -> void: limb(PackedVector3Array([top + Vector3(0.0, -0.38, 0.27), top + Vector3(0.30, -0.80, 0.60), top + Vector3(0.12, -1.35, 0.40)]), PackedFloat32Array([0.016, 0.016, 0.016]), "metal_dark", 4))


## Whoever is in it: a hood and a long coat gone grey, bowed. No face. `bare`: the coat and boots taken, a shirt left.
func _hooded(top: Vector3, bare: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var role := "gown" if bare else "coat_f"
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _hooded:703")
	var tone := 0.72 if bare else 0.80
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _hooded:704")
	var b := top + Vector3(0, -1.60, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _hooded:705")
	turned(b, PackedVector2Array([Vector2(0.10, 0.15), Vector2(0.34, 0.165), Vector2(0.66, 0.15), Vector2(0.92, 0.175), Vector2(1.10, 0.185), Vector2(1.18, 0.10)]), 9, role, CLOTH, tone, 0.72, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _hooded:706")
	for s: float in [-1.0, 1.0]:
		limb(PackedVector3Array([b + Vector3(s * 0.165, 1.08, 0.0), b + Vector3(s * 0.20, 0.80, 0.04), b + Vector3(s * 0.14, 0.58, 0.10)]), PackedFloat32Array([0.062, 0.055, 0.045]), role, 6, 0.08)
		limb(PackedVector3Array([b + Vector3(s * 0.07, 0.16, 0.0), b + Vector3(s * 0.075, 0.03, 0.03)]), PackedFloat32Array([0.052, 0.045]), "sack" if bare else "boot", 6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _hooded:709")
	mass(b + Vector3(0.02, 1.27, 0.055), Vector3(0.115, 0.135, 0.125), "coat_f" if not bare else "sack", 0.12, tone, 0.0, 0.95, CLOTH)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _hooded:710")
	mass(b + Vector3(0.02, 1.235, 0.15), Vector3(0.066, 0.075, 0.035), "ink", 0.05, 0.8, 0.0, 0.5, CLOTH)      # the dark under the hood


# ------------------------------------------------------------------ the lime pit

func _f_lime_pit() -> void:
	var zzt := Time.get_ticks_usec()
	var st := _stage()
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_lime_pit:717")
	stream(4000)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_lime_pit:718")
	_trodden(4.4, 12)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_lime_pit:719")
	_mound(-0.2, -1.6, 2.7, 1.25, 0.60)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_lime_pit:720")
	for k in 13 if st != 1 else 7:                     # lime, thrown by the shovel
		patch(rr(-2.8, 2.4), rr(-2.8, 0.1), rr(0.35, 0.85), rr(0.25, 0.6), "lime", 0.05, rr(0.80, 0.92), 10)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_lime_pit:722")
	for k in 7:
		var x := -2.3 + 0.72 * float(k)
		mass(on(x, -1.55 + rr(-0.2, 0.2), 0.46), Vector3(rr(0.35, 0.6), 0.14, rr(0.4, 0.7)), "lime", 0.3, 0.86, 0.0, 0.95, STONE, -0.4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_lime_pit:725")
	_solid(on(-0.2, -1.6, 0.25), Vector3(5.2, 0.6, 2.0))
	# The post, its rag and its bell: whoever hears it goes round.
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_lime_pit:727")
	var foot := on(1.75, 0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_lime_pit:728")
	limb(PackedVector3Array([foot - Vector3(0, 0.2, 0), foot + Vector3(0.02, 1.2, 0), foot + Vector3(-0.02, 2.25, 0.02)]), PackedFloat32Array([0.075, 0.066, 0.055]), "driftwood", 7, 0.25)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_lime_pit:729")
	plank(foot + Vector3(-0.05, 2.12, 0.02), foot + Vector3(-0.62, 2.16, 0.02), 0.06, 0.055, "driftwood")
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_lime_pit:730")
	var bell := foot + Vector3(-0.50, 2.10, 0.02)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_lime_pit:731")
	if st != 2:                                        # robbed: the bell is gone from its arm
		plank(bell + Vector3(0, 0.05, 0), bell - Vector3(0, 0.05, 0), 0.022, 0.018, "metal_dark", Vector3.BACK, METAL)      # the loop it hangs by
		_hung(bell, func() -> void: _of(METAL + HANGS, func() -> void: turned(bell - Vector3(0, 0.34, 0), PackedVector2Array([Vector2(0.0, 0.135), Vector2(0.03, 0.115), Vector2(0.16, 0.085), Vector2(0.26, 0.06), Vector2(0.30, 0.01)]), 11, "bellmetal", METAL)))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_lime_pit:734")
	sheet(foot + Vector3(0.06, 1.95, 0.0), foot + Vector3(0.09, 1.60, 0.0), foot + Vector3(0.62, 1.55, 0.02), foot + Vector3(0.58, 1.92, 0.02), 4, 3, "yolk", 0.72, 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_lime_pit:735")
	_solid(foot + Vector3(0, 1.0, 0), Vector3(0.2, 2.0, 0.2))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_lime_pit:736")
	if st == 1:                                        # a stake for each house, a ribbon on each
		stream(4100)
		for k in 9:
			var x := -2.7 + 0.62 * float(k) if k < 9 else 0.0
			var o := on(x, -0.22 + 0.10 * sin(float(k) * 1.9))
			plank(o - Vector3(0, 0.1, 0), o + Vector3(rr(-0.03, 0.03), rr(0.62, 0.80), 0.0), 0.075, 0.035, "driftwood", Vector3.BACK, WOOD, 1.1)
			for ln in 2:
				plank(o + Vector3(-0.022, 0.50 - 0.09 * float(ln), 0.022), o + Vector3(0.022, 0.50 - 0.09 * float(ln), 0.022), 0.022, 0.006, "ink", Vector3.BACK)
			sheet(o + Vector3(-0.045, 0.60, 0.02), o + Vector3(0.045, 0.60, 0.02), o + Vector3(0.06, 0.36, 0.05), o + Vector3(-0.02, 0.38, 0.05), 1, 2, ["ropered", "ropeblue", "yolk"][posmod(k, 3)], 1.0, 0.6)
		_posy(on(-0.2, 0.35), 9)
		_candle(on(0.15, 0.32))
	else:
		_barrow(on(-2.9, 1.5), -0.5, st == 2)
		if st == 2:                                       # what was in it lies about
			for q: Array in [[-2.1, 0.75, 0.24], [-1.65, 1.75, 0.20], [-3.2, 0.35, 0.18]]:
				mass(on(float(q[0]), float(q[1]), 0.09), Vector3(float(q[2]), 0.13, float(q[2]) * 0.85), "sack", 0.25, 0.95, 0.0, 0.95, CLOTH, -0.5)
			for k in 3:                                      # a sheet, a stool, a stocking turned out
				plank(on(-2.45 + 0.13 * float(k), 1.95 + 0.05 * float(k), 0.02), on(-2.30 + 0.13 * float(k), 2.35, 0.05), 0.11, 0.03, "plank")
			sheet(on(-2.0, 1.15, 0.05), on(-1.25, 1.05, 0.04), on(-1.10, 1.55, 0.05), on(-1.85, 1.70, 0.04), 5, 4, "white", 0.7, 0.35)
		plank(on(0.55, -0.15, 0.0), on(0.68, -0.32, 1.25), 0.04, 0.035, "wood")
		plank(on(0.54, -0.14, -0.05), on(0.55, -0.15, 0.22), 0.18, 0.02, "metal_dark", Vector3.BACK, METAL)
		mass(on(-1.2, 1.0, 0.10), Vector3(0.24, 0.22, 0.20), "sack", 0.2, 1.0, 0.0, 0.95, CLOTH, -0.5)
		mass(on(-0.8, 1.15, 0.06), Vector3(0.22, 0.12, 0.20), "lime", 0.25, 0.9, 0.0, 0.95, STONE, -0.4)
		for q: Array in [[-1.9, 0.4], [0.9, -3.3]]:
			beast("crow", on(float(q[0]), float(q[1])), r() * TAU, "stand")


## The hand-cart that came by night, its shafts down. `over`: thrown on its side.
func _barrow(o: Vector3, yaw: float, over := false) -> void:
	var zzt := Time.get_ticks_usec()
	var lie := Transform3D(Basis(Vector3.BACK, 1.32), Vector3(0.36, 0.66, 0.0)) if over else Transform3D.IDENTITY      # a turn about its own length
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _barrow:766")
	var up := lie.basis * Vector3.UP
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _barrow:767")
	_put(o, yaw, func() -> void:
		for k in 5:
			plank(lie * Vector3(-0.44 + 0.22 * float(k), 0.58, -0.75), lie * Vector3(-0.44 + 0.22 * float(k), 0.50, 0.75), 0.205, 0.04, "plank", up)
		for s: float in [-1.0, 1.0]:
			plank(lie * Vector3(s * 0.56, 0.70, -0.78), lie * Vector3(s * 0.56, 0.62, 0.78), 0.20, 0.035, "plank", lie.basis * Vector3(s, 0, 0))
			plank(lie * Vector3(s * 0.45, 0.50, 0.70), lie * Vector3(s * 0.36, 0.05, 1.75), 0.065, 0.055, "wood", up)
			var ring := PackedVector3Array()
			var rad := PackedFloat32Array()
			for k in 15:
				var a := TAU * float(k) / 14.0
				ring.append(lie * Vector3(s * 0.70, 0.42 + sin(a) * 0.40, -0.10 + cos(a) * 0.40))
				rad.append(0.04)
			limb(ring, rad, "plank", 5)
			for k in 4:
				var a := PI * float(k) / 4.0
				bough(lie * Vector3(s * 0.70, 0.42 + sin(a) * 0.38, -0.10 + cos(a) * 0.38), lie * Vector3(s * 0.70, 0.42 - sin(a) * 0.38, -0.10 - cos(a) * 0.38), 0.022, 0.022, "wood", 4, 0.0, 1)
		bough(lie * Vector3(-0.78, 0.42, -0.10), lie * Vector3(0.78, 0.42, -0.10), 0.04, 0.04, "wood", 5, 0.0, 1)
		if not over:
			sheet(Vector3(-0.50, 0.76, -0.55), Vector3(0.50, 0.72, -0.55), Vector3(0.54, 0.64, 0.50), Vector3(-0.54, 0.70, 0.50), 5, 5, "sack", 0.8, 0.15)
		_solid(Vector3(0, 0.45, 0) if not over else Vector3(-0.1, 0.7, 0), Vector3(1.4, 0.9, 1.6) if not over else Vector3(1.0, 1.4, 1.6)))


# ------------------------------------------------------------------ the burnt farm

func _f_burnt_farm() -> void:
	var zzt := Time.get_ticks_usec()
	var st := _stage()
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_burnt_farm:793")
	stream(5000)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_burnt_farm:794")
	const HX := 3.1
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_burnt_farm:795")
	const HZ := 2.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_burnt_farm:796")
	for k in 16:
		patch(rr(-HX, HX) * 0.95, rr(-HZ - 0.5, HZ + 0.6), rr(0.6, 1.5), rr(0.5, 1.0), "told_ash", 0.018 + 0.002 * float(posmod(k, 4)), rr(0.52, 1.0) if st != 1 else rr(0.95, 1.1), 12)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_burnt_farm:798")
	for side: float in [-1.0, 1.0]:                     # footings
		for k in 13:
			var x := -HX + 0.50 * float(k)
			if side > 0.0 and x > 0.0 and x < 1.3:
				continue
			_block(on(x, side * HZ, 0.12), Vector3(0.50, 0.28, 0.42), rr(-0.06, 0.06), "sooty", 0.1)
			if r() < 0.35 and side < 0.0:
				_block(on(x, side * HZ, 0.36), Vector3(0.46, 0.24, 0.38), rr(-0.08, 0.08), "sooty", 0.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_burnt_farm:806")
	for k in 7:
		_block(on(HX, -HZ + 0.52 * float(k + 1) - 0.25, 0.12), Vector3(0.42, 0.28, 0.50), rr(-0.06, 0.06), "sooty", 0.1)
	# The chimney is what a fire leaves.
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_burnt_farm:809")
	for row in 16:
		var y := 0.13 + 0.25 * float(row)
		var w := 1.35 if row < 6 else lerpf(1.0, 0.62, clampf(float(row - 6) / 4.0, 0.0, 1.0))
		var d := 0.80 if row < 6 else 0.56
		for q: Array in [[-0.25, 0.25], [0.25, 0.25], [-0.25, -0.25], [0.25, -0.25]]:
			if row < 4 and float(q[0]) > 0.0 and absf(float(q[1])) < 0.5 and row > 0:
				if row < 3:
					continue                                 # the hearth's mouth
			_block(on(-HX + 0.05 + float(q[0]) * d, float(q[1]) * 2.0 * w * 0.5, y), Vector3(d * 0.52, 0.26, w * 0.52), rr(-0.03, 0.03), "sooty" if posmod(row + int(float(q[0]) * 4.0), 3) != 0 else "told_wall", 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_burnt_farm:818")
	_solid(on(-HX, 0.0, 1.4), Vector3(1.0, 2.8, 1.5))
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_burnt_farm:819")
	stream(5100)
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_burnt_farm:820")
	if st == 1:
		# New posts on the old footings, a ridge, half the rafters: somebody means to stay.
		for x: float in [-1.6, 0.6, 2.8]:
			for s: float in [-1.0, 1.0]:
				box(on(x, s * HZ, 1.15), Vector3(0.18, 2.1, 0.18), Basis.IDENTITY, "newwood", WOOD, 1.0)
				_solid(on(x, s * HZ, 1.0), Vector3(0.24, 2.0, 0.24))
			plank(on(x, -HZ, 2.22), on(x, HZ, 2.22), 0.16, 0.15, "newwood")
			plank(on(x, -HZ - 0.3, 2.10), on(x, 0.0, 3.55), 0.13, 0.12, "newwood", Vector3.RIGHT)
			plank(on(x, HZ + 0.3, 2.10), on(x, 0.0, 3.55), 0.13, 0.12, "newwood", Vector3.RIGHT)
		for s: float in [-1.0, 1.0]:
			plank(on(-1.8, s * HZ, 2.22), on(3.0, s * HZ, 2.22), 0.16, 0.15, "newwood")
		plank(on(-1.8, 0.0, 3.55), on(3.0, 0.0, 3.55), 0.15, 0.14, "newwood")
		for k in 5:
			plank(on(3.9, 0.4 + 0.24 * float(k), 0.07 + 0.09 * float(posmod(k, 2))), on(6.1, 0.5 + 0.24 * float(k), 0.07 + 0.09 * float(posmod(k, 2))), 0.20, 0.08, "newwood")
		_posy(on(0.2, HZ + 0.6), 5)
	else:
		for q: Array in [[-1.5, -HZ, 2.3], [0.4, -HZ, 1.5], [2.9, -HZ, 2.7], [2.95, HZ, 1.9], [-1.4, HZ, 1.1], [1.45, HZ, 2.2]]:
			var o := on(float(q[0]), float(q[1]))
			limb(PackedVector3Array([o - Vector3(0, 0.1, 0), o + Vector3(rr(-0.05, 0.05), float(q[2]) * 0.6, 0.0), o + Vector3(rr(-0.12, 0.12), float(q[2]), rr(-0.08, 0.08))]), PackedFloat32Array([0.13, 0.115, 0.045]), "charred", 7, 0.35)
			_solid(o + Vector3(0, float(q[2]) * 0.45, 0), Vector3(0.26, float(q[2]) * 0.9, 0.26))
		for q: Array in [[-1.0, -0.6, 2.1, 0.9, 1.9], [0.3, 1.0, 2.7, -1.5, 1.2], [-1.9, 1.2, 1.2, 1.6, 0.35]]:     # rafters where they fell
			limb(PackedVector3Array([on(float(q[0]), float(q[1]), 0.12), on((float(q[0]) + float(q[2])) * 0.5, (float(q[1]) + float(q[3])) * 0.5, 0.12 + float(q[4]) * 0.45), on(float(q[2]), float(q[3]), float(q[4]))]), PackedFloat32Array([0.11, 0.115, 0.06]), "charred", 6, 0.3)
		_put(on(-0.6, 0.4), 0.3, func() -> void:         # the bed
			for s: float in [-1.0, 1.0]:
				plank(Vector3(s * 0.55, 0.34, -0.95), Vector3(s * 0.55, 0.32, 0.95), 0.12, 0.05, "charred", Vector3(s, 0, 0), WOOD, 1.0)
				for e: float in [-1.0, 1.0]:
					plank(Vector3(s * 0.55, 0.0, e * 0.95), Vector3(s * 0.55, 0.62 if e < 0.0 else 0.42, e * 0.95), 0.08, 0.08, "charred", Vector3.BACK, WOOD, 1.0)
			for k in 4:
				plank(Vector3(-0.55, 0.30, -0.7 + 0.42 * float(k)), Vector3(0.55, 0.28, -0.66 + 0.42 * float(k)), 0.10, 0.03, "charred", Vector3.UP, WOOD, 1.0))
		if st == 0:                                       # one thing carried out in time
			box(on(1.6, HZ + 1.0, 0.24), Vector3(0.80, 0.42, 0.46), Basis(Vector3.UP, 0.3), "wood", WOOD, 0.95)
			box(on(1.6, HZ + 1.0, 0.49), Vector3(0.84, 0.08, 0.50), Basis(Vector3.UP, 0.3), "wood", WOOD, 1.1)
			box(on(1.6, HZ + 1.0, 0.30), Vector3(0.10, 0.50, 0.52), Basis(Vector3.UP, 0.3), "metal_dark", METAL)
		beast("crow", on(-HX + 0.05, 0.0, 4.10), 0.4, "stand")
	zzt = LoadTrace.zz(zzt, "scenic_forms_dark.gd _f_burnt_farm:854")
	turned(on(-1.95, 0.0, 0.04), PackedVector2Array([Vector2(0.0, 0.12), Vector2(0.10, 0.20), Vector2(0.26, 0.21), Vector2(0.32, 0.17)]), 10, "kettle", METAL)
