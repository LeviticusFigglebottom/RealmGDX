extends "res://world/nature/nature_pieces.gd"
## The forms of the scenic places (docs/cloud/y/SCENIC.md), one a place, each shaped by hand from its own seed: the nature lane's
## chisel (fine_mesh.gd, nature_pieces.gd) with cloth, glass, metal and lamps added. Real metres, y 0 on the ground at the form's
## middle; `gy` follows the ground round it. Worker-safe: everything typed (tools/op_lint).
##
## make(id, seed, ground) -> {arrays, glow?, solids: [centre, size, yaw], water: PackedVector3Array, lights: [{at, color, energy, range, beat}],
##   beasts: [{species, at, yaw, clip}], swing: Vector4, ride: Vector4, lamp: Vector4, spot: Vector3 (where one stands to use it), radius}

const CLOTH := 4.0
const GLASS := 5.0
const METAL := 6.0
const LAMP := 7.0
const HANGS := 0.5             # added to a material: swings from UV2 as one piece
const RIDES := 0.75            # ... rides up and down
const GRID := 33               # the ground's samples each way
const GRID_M := 20.0           # ... out to so many metres from the middle; a form with a `reach` in its row has that instead, as one more number at the end

static var _forms: Dictionary = {}
static var _forms_lock := Mutex.new()        # the planner's worker and the main thread may both be the first to ask


## A place's form: which way in, how wide, how high, how far off it is made out (metres), where no blade grows: scenic_palette.json `forms`.
## Its method is `_f_<id>`.
static func forms() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_forms_lock.lock()
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd forms:26")
	var have := _forms
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd forms:27")
	_forms_lock.unlock()
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd forms:28")
	if not have.is_empty():
		return have
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd forms:30")
	var made := _read_forms()                    # read without the lock: the loader may wait for the main thread
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd forms:31")
	_forms_lock.lock()
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd forms:32")
	if _forms.is_empty():
		_forms = made
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd forms:34")
	have = _forms
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd forms:35")
	_forms_lock.unlock()
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd forms:36")
	return have


static func _read_forms() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var own: Variant = ThemeData.load_json("lands/scenic_palette.json")
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _read_forms:41")
	var all: Dictionary = (own as Dictionary).get("forms", {}) if own is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _read_forms:42")
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _read_forms:43")
	for id: String in all:
		var d: Dictionary = all[id]
		var sp: Array = d.get("spot", [0.0, 0.0, 0.0])
		var f: Dictionary = {"spot": Vector3(float(sp[0]), float(sp[1]), float(sp[2])), "radius": float(d["radius"]), "seen": float(d["seen"]), "tall": float(d["tall"]), "kit": bool(d.get("kit", false)),
			"reach": float(d.get("reach", GRID_M))}
		if d.has("bare"):
			var q: Array = d["bare"]
			f["bare"] = Rect2(float(q[0]), float(q[1]), float(q[2]), float(q[3]))
		out[id] = f
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _read_forms:52")
	return out


static var _roles: Dictionary = {}

var grid := PackedFloat32Array()
var lights: Array[Dictionary] = []
var beasts: Array[Dictionary] = []
var swing := Vector4(0.0, 1.0, 0.12, 3.0)
var ride := Vector4(0.03, 2.6, 0.0, 0.0)
var lamp := Vector4(0.0, 1.0, 0.0, 0.0)
var stuff := -1.0              # when set, what the next faces are made of, whatever the chisel says
var pin := Vector2.INF         # when set, what the next faces hang from (x, z in the form)
var spin := Vector2.INF        # when set, the next faces turn about an axle along x at this height and z (scenic_form.gdshader)
var pin_y := 0.0               # ... and how high: a corner moves by how far it is under that


static func has_form(id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return forms().has(id)


## The shades, read once on the main thread before any worker asks (warm()).
static func warm() -> void:
	var zzt := Time.get_ticks_usec()
	forms()
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd warm:76")
	ScenicPieces.groups()
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd warm:77")
	if _roles.is_empty():
		var own: Variant = ThemeData.load_json("lands/scenic_palette.json")
		var all: Dictionary = (Plants.palette()["pieces"] as Dictionary).duplicate()
		if own is Dictionary:
			all.merge((own as Dictionary).get("roles", {}) as Dictionary, true)
		_roles = all


static func make_form(id: String, key: int, ground := PackedFloat32Array(), level := NEAR) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var f: Dictionary = forms()[id]
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd make_form:87")
	if bool(f["kit"]):                                    # one of the second kit's (world/wild/scenic): the place's own spot is its origin
		var made := ScenicPieces.make(id, key, func(x: float, z: float) -> float: return height_in(ground, x, z), level)
		made.merge({"kit": true, "lights": [] as Array[Dictionary], "beasts": [] as Array[Dictionary], "spot": f["spot"], "radius": f["radius"]})
		return made
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd make_form:91")
	var m: RefCounted = (load("res://world/wild/places/scenic_forms_c.gd") as GDScript).new()
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd make_form:92")
	m.set(&"sd", key)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd make_form:93")
	m.set(&"lod", level)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd make_form:94")
	m.set(&"grid", ground)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd make_form:95")
	m.call(&"set_groups", _roles)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd make_form:96")
	m.call(&"_shape_it", id)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd make_form:97")
	var out: Dictionary = m.call(&"result")
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd make_form:98")
	for k: String in ["solids", "water", "lights", "beasts", "swing", "ride", "lamp", "lost"]:
		out[k] = m.get(StringName(k))
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd make_form:100")
	out["spot"] = f["spot"]
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd make_form:101")
	out["radius"] = f["radius"]
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd make_form:102")
	return out


func _shape_it(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	stream(1000)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _shape_it:107")
	call(StringName("_f_" + id))


## The light of a lamp, by its shade's name.
static func lamp_shade(role: String) -> Color:
	var zzt := Time.get_ticks_usec()
	return Color(String((_roles[role] as Array)[0]))


## The ground's height at (x, z) of the form, against its middle.
func gy(x: float, z: float) -> float:
	var zzt := Time.get_ticks_usec()
	return height_in(grid, x, z)


static func height_in(hs: PackedFloat32Array, x: float, z: float) -> float:
	var zzt := Time.get_ticks_usec()
	if hs.size() < GRID * GRID:
		return 0.0
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd height_in:123")
	var m: float = hs[GRID * GRID] if hs.size() > GRID * GRID else GRID_M
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd height_in:124")
	var fx := clampf((x / m + 1.0) * 0.5 * float(GRID - 1), 0.0, float(GRID - 1) - 0.001)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd height_in:125")
	var fz := clampf((z / m + 1.0) * 0.5 * float(GRID - 1), 0.0, float(GRID - 1) - 0.001)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd height_in:126")
	var i := int(fx)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd height_in:127")
	var j := int(fz)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd height_in:128")
	var a := lerpf(hs[j * GRID + i], hs[j * GRID + i + 1], fx - float(i))
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd height_in:129")
	var b := lerpf(hs[(j + 1) * GRID + i], hs[(j + 1) * GRID + i + 1], fx - float(i))
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd height_in:130")
	return lerpf(a, b, fz - float(j))


func on(x: float, z: float, up := 0.0) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return Vector3(x, gy(x, z) + up, z)


func _solid(ce: Vector3, size: Vector3, yaw := 0.0) -> void:
	var zzt := Time.get_ticks_usec()
	solids.append([org + ce.rotated(Vector3.UP, turn_y), size, yaw + turn_y])


func tri(a: Vector3, b: Vector3, d: Vector3, na: Vector3, ca: Color, cb: Color, cd: Color, sw: Vector3, kind: float, mid: Vector2, both := false, lit := false) -> void:
	var zzt := Time.get_ticks_usec()
	if stuff >= 0.0:
		kind = stuff
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd tri:144")
	if pin.is_finite():
		sw = Vector3(maxf(pin_y - a.y, 0.0), maxf(pin_y - b.y, 0.0), maxf(pin_y - d.y, 0.0))
		mid = pin
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd tri:147")
	if spin.is_finite():
		kind = floorf(kind) + 0.9
		sw = Vector3.ONE
		mid = spin
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd tri:151")
	super.tri(a, b, d, na, ca, cb, cd, sw, kind, mid, false, lit)      # the shader draws both sides


## Runs `fn` with its faces made of `what`.
func _of(what: float, fn: Callable) -> void:
	var zzt := Time.get_ticks_usec()
	var was := stuff
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _of:157")
	stuff = what
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _of:158")
	fn.call()
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _of:159")
	stuff = was


## Runs `fn` with its faces hanging from `at_p` (in the current piece's own metres).
func _hung(at_p: Vector3, fn: Callable) -> void:
	var zzt := Time.get_ticks_usec()
	var p0 := pin
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _hung:165")
	var y0 := pin_y
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _hung:166")
	pin = Vector2(at_p.x, at_p.z)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _hung:167")
	pin_y = at_p.y
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _hung:168")
	fn.call()
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _hung:169")
	pin = p0
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _hung:170")
	pin_y = y0


# ------------------------------------------------------------------ more chisels

func quad(a: Vector3, b: Vector3, e: Vector3, f: Vector3, nm: Vector3, c0: Color, c1: Color, kind: float, both := false) -> void:
	var zzt := Time.get_ticks_usec()
	var m2 := Vector2((a.x + e.x) * 0.5, (a.z + e.z) * 0.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd quad:177")
	tri(a, b, e, nm, c0, c0, c1, Vector3.ZERO, kind, m2, both)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd quad:178")
	tri(a, e, f, nm, c0, c1, c1, Vector3.ZERO, kind, m2, both)


## A true box (planks, boards, frames): `b` its axes.
func box(ce: Vector3, size: Vector3, b: Basis, role: String, kind := WOOD, tone := 1.0) -> void:
	var zzt := Time.get_ticks_usec()
	var h := size * 0.5
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd box:184")
	var t := tone * rr(0.90, 1.08) * (1.35 if kind == WOOD else 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd box:185")
	for ax in 3:
		for s: float in [-1.0, 1.0]:
			var nm := Vector3.ZERO
			nm[ax] = s
			var u := Vector3.ZERO
			var w := Vector3.ZERO
			u[posmod(ax + 1, 3)] = h[posmod(ax + 1, 3)]
			w[posmod(ax + 2, 3)] = h[posmod(ax + 2, 3)]
			var o := nm * h[ax]
			var nn := (b * nm).normalized()
			var cc := col(role, r(), t * (1.06 if nn.y > 0.5 else (0.70 if nn.y < -0.5 else 0.92)))
			cc.a = 0.95
			quad(ce + b * (o - u - w), ce + b * (o + u - w), ce + b * (o + u + w), ce + b * (o - u + w), nn, cc, cc, kind)


func plank(a: Vector3, b: Vector3, w: float, thick: float, role: String, face := Vector3.UP, kind := WOOD, tone := 1.0) -> void:
	var zzt := Time.get_ticks_usec()
	var d := (b - a)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd plank:202")
	var l := d.length()
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd plank:203")
	if l < 0.001:
		return
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd plank:205")
	d /= l
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd plank:206")
	var side := d.cross(face)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd plank:207")
	if side.length() < 0.01:
		side = d.cross(Vector3.RIGHT)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd plank:209")
	side = side.normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd plank:210")
	box((a + b) * 0.5, Vector3(w, thick, l), Basis(side, d.cross(side).normalized() * -1.0, d), role, kind, tone)


## A round body of rings along y: `prof` [height, radius] pairs from the foot up. Smooth when `sides` is many.
func turned(at_p: Vector3, prof: PackedVector2Array, sides: int, role: String, kind := STONE, tone := 1.0, squash := 1.0, cap := true) -> void:
	var zzt := Time.get_ticks_usec()
	for i in prof.size() - 1:
		var p0 := prof[i]
		var p1 := prof[i + 1]
		var slope := Vector2(p1.x - p0.x, p0.y - p1.y).normalized()
		for s in sides:
			var a0 := TAU * float(s) / float(sides)
			var a1 := TAU * float(s + 1) / float(sides)
			var d0 := Vector3(cos(a0), 0.0, sin(a0) * squash)
			var d1 := Vector3(cos(a1), 0.0, sin(a1) * squash)
			var nm := ((d0 + d1).normalized() * slope.x + Vector3(0.0, slope.y, 0.0)).normalized()
			var cc := col(role, VoxelVolume.hash3(s + 3, i + 5, sd + _stream), tone * (0.92 + 0.12 * nm.y))
			cc.a = clampf(0.7 + 0.3 * nm.y, 0.4, 1.0)
			quad(at_p + d0 * p0.y + Vector3(0.0, p0.x, 0.0), at_p + d1 * p0.y + Vector3(0.0, p0.x, 0.0), at_p + d1 * p1.y + Vector3(0.0, p1.x, 0.0), at_p + d0 * p1.y + Vector3(0.0, p1.x, 0.0), nm, cc, cc, kind)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd turned:228")
	if cap:
		var last := prof[prof.size() - 1]
		var ct := col(role, 0.3, tone * 1.08)
		for s in sides:
			var a0 := TAU * float(s) / float(sides)
			var a1 := TAU * float(s + 1) / float(sides)
			tri(at_p + Vector3(cos(a0) * last.y, last.x, sin(a0) * last.y * squash), at_p + Vector3(cos(a1) * last.y, last.x, sin(a1) * last.y * squash), at_p + Vector3(0.0, last.x, 0.0), Vector3.UP, ct, ct, ct, Vector3.ZERO, kind, Vector2(at_p.x, at_p.z))


## A ball with smooth shading; `mark` (unit direction -> brightness) paints it.
func ball(ce: Vector3, rad: float, rings: int, role: String, kind: float, mark := Callable()) -> void:
	var zzt := Time.get_ticks_usec()
	var o0 := org
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd ball:240")
	var cols := rings * 2
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd ball:241")
	var t0 := r()
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd ball:242")
	for j in rings:
		for i in cols:
			var ds: Array[Vector3] = []
			for q: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var th := PI * float(q.y) / float(rings)
				var ph := TAU * float(q.x) / float(cols)
				ds.append(Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph)))
			var mid := (ds[0] + ds[1] + ds[2] + ds[3]).normalized()
			var k := float(mark.call(mid)) if mark.is_valid() else 1.0
			var cc := col(role, t0, k)
			cc.a = clampf(0.72 + 0.35 * mid.y, 0.35, 1.0)
			if j > 0:
				_smooth(ce, rad, ds[0], ds[1], ds[2], cc, kind)
			if j < rings - 1:
				_smooth(ce, rad, ds[0], ds[2], ds[3], cc, kind)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd ball:257")
	org = o0


func _smooth(ce: Vector3, rad: float, a: Vector3, b: Vector3, d: Vector3, cc: Color, kind: float) -> void:
	var zzt := Time.get_ticks_usec()
	tri(ce + a * rad, ce + b * rad, ce + d * rad, (a + b + d).normalized(), cc, cc, cc, Vector3.ZERO, kind, Vector2(ce.x, ce.z))
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _smooth:262")
	var o := v.size() - 3
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _smooth:263")
	n[o] = a.rotated(Vector3.UP, turn_y)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _smooth:264")
	n[o + 1] = b.rotated(Vector3.UP, turn_y)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _smooth:265")
	n[o + 2] = d.rotated(Vector3.UP, turn_y)


## A sheet between four corners, cut `nu` by `nv` so that it can move; hangs from its first edge (a-b).
func sheet(a: Vector3, b: Vector3, e: Vector3, f: Vector3, nu: int, nv: int, role: String, tone := 1.0, loose := 1.0) -> void:
	var zzt := Time.get_ticks_usec()
	var nm := (b - a).cross(f - a).normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd sheet:271")
	var tn := r()
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd sheet:272")
	for j in nv:
		var t0 := float(j) / float(nv)
		var t1 := float(j + 1) / float(nv)
		for i in nu:
			var s0 := float(i) / float(nu)
			var s1 := float(i + 1) / float(nu)
			var q0 := a.lerp(b, s0).lerp(f.lerp(e, s0), t0)
			var q1 := a.lerp(b, s1).lerp(f.lerp(e, s1), t0)
			var q2 := a.lerp(b, s1).lerp(f.lerp(e, s1), t1)
			var q3 := a.lerp(b, s0).lerp(f.lerp(e, s0), t1)
			var l := (f - a).length() * loose
			var cc := col(role, tn, tone * (0.97 + 0.05 * float(posmod(i, 2))))
			var m2 := Vector2((a.x + b.x) * 0.5, (a.z + b.z) * 0.5)
			var k0 := stuff if stuff >= 0.0 else CLOTH
			tri(q0, q1, q2, nm, cc, cc, cc, Vector3(t0 * l, t0 * l, t1 * l), k0, m2)
			tri(q0, q2, q3, nm, cc, cc, cc, Vector3(t0 * l, t1 * l, t1 * l), k0, m2)


## A rope between two points with a belly.
func rope(a: Vector3, b: Vector3, rad: float, sag: float, role := "rope", steps := 6) -> void:
	var zzt := Time.get_ticks_usec()
	var pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd rope:293")
	var rs := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd rope:294")
	for i in steps + 1:
		var t := float(i) / float(steps)
		pts.append(a.lerp(b, t) - Vector3(0.0, sin(PI * t) * sag, 0.0))
		rs.append(rad)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd rope:298")
	limb(pts, rs, role, 4)


## Flat ground-hugging patch: a ragged disc of `role`, following the ground.
func patch(x: float, z: float, rx: float, rz: float, role: String, up := 0.02, tone := 1.0, sides := 14) -> void:
	var zzt := Time.get_ticks_usec()
	var ce := on(x, z, up)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd patch:304")
	var ring := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd patch:305")
	var p1a := r() * TAU
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd patch:306")
	var p2a := r() * TAU
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd patch:307")
	for s in sides:
		var a := TAU * float(s) / float(sides)
		var q := 0.96 + 0.07 * sin(a * 3.0 + p1a) + 0.05 * sin(a * 5.0 + p2a) + rr(-0.02, 0.02)
		ring.append(on(x + cos(a) * rx * q, z + sin(a) * rz * q, up * 0.5))
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd patch:311")
	var t0 := r()
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd patch:312")
	for s in sides:
		var p1 := ring[s]
		var p2 := ring[posmod(s + 1, sides)]
		var cc := col(role, t0, tone * rr(0.985, 1.015))
		var ce2 := Color(cc.r * 0.95, cc.g * 0.95, cc.b * 0.95, 1.0)
		tri(ce, p1, p2, Vector3.UP, cc, ce2, ce2, Vector3.ZERO, STONE, Vector2(x, z))


## Tufts of narrow leaves standing in a patch.
func tufts(x: float, z: float, rad: float, count: int, h: float, w: float, role: String, foot: String, spread := 0.25) -> void:
	var zzt := Time.get_ticks_usec()
	for i in count:
		var a := r() * TAU
		var d := sqrt(r()) * rad
		var p0 := on(x + cos(a) * d, z + sin(a) * d, -0.02)
		var lean := Vector3(rr(-spread, spread), 1.0, rr(-spread, spread))
		leaf(p0, lean, h * rr(0.7, 1.2), w, Vector3(rr(-0.4, 0.4), 0.8, rr(-0.4, 0.4)).normalized(), col(foot, r(), 0.8), col(role, r()), 0.7)


func still_water(x: float, z: float, rx: float, rz: float, up := 0.04, sides := 28) -> void:
	var zzt := Time.get_ticks_usec()
	var ce := on(x, z, up)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd still_water:332")
	for s in sides:
		var a0 := TAU * float(s) / float(sides)
		var a1 := TAU * float(s + 1) / float(sides)
		water.append(ce)
		water.append(Vector3(x + cos(a0) * rx, ce.y, z + sin(a0) * rz))
		water.append(Vector3(x + cos(a1) * rx, ce.y, z + sin(a1) * rz))


func beast(species: String, at_p: Vector3, yaw: float, clip := "stand") -> void:
	var zzt := Time.get_ticks_usec()
	beasts.append({"species": species, "at": org + at_p.rotated(Vector3.UP, turn_y), "yaw": yaw + turn_y, "clip": clip})


# ------------------------------------------------------------------ the door in the sand

func _f_door_in_sand() -> void:
	var zzt := Time.get_ticks_usec()
	const W := 1.06
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:348")
	const H := 2.16
	# Drifts against both jambs and across the sill: it has stood here for some time.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:350")
	mass(on(-1.15, -0.25, -0.04), Vector3(1.35, 0.24, 1.0), "sand", 0.05, 1.0, 0.0, 0.95, STONE, -0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:351")
	mass(on(1.05, 0.10, -0.06), Vector3(1.05, 0.17, 0.85), "sand", 0.05, 1.0, 0.0, 0.95, STONE, -0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:352")
	mass(on(0.1, -0.95, -0.10), Vector3(1.8, 0.18, 0.95), "sand", 0.05, 1.02, 0.0, 0.95, STONE, -0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:353")
	var b := Basis(Vector3.BACK, 0.022)
	# The sill, hollowed by feet.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:355")
	box(Vector3(-0.42, 0.07, 0.02), Vector3(0.62, 0.15, 0.46), Basis.IDENTITY, "red_c", STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:356")
	box(Vector3(0.42, 0.07, 0.02), Vector3(0.62, 0.15, 0.46), Basis.IDENTITY, "red_c", STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:357")
	box(Vector3(0.0, 0.05, 0.02), Vector3(0.34, 0.13, 0.44), Basis.IDENTITY, "red_c", STONE, 0.9)
	# Jambs in three shafts with collars, a lintel with a carved band, a small stepped gable.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:359")
	for s: float in [-1.0, 1.0]:
		box(b * Vector3(s * (W * 0.5 + 0.10), H * 0.5 + 0.08, 0.0), Vector3(0.20, H + 0.16, 0.24), b, "plank", WOOD, 1.15)
		box(b * Vector3(s * (W * 0.5 + 0.13), 0.24, 0.0), Vector3(0.30, 0.26, 0.32), b, "plank", WOOD, 0.95)
		box(b * Vector3(s * (W * 0.5 + 0.12), H * 0.52, 0.0), Vector3(0.26, 0.10, 0.29), b, "plank", WOOD, 1.0)
		for k in 7:
			gem(b * Vector3(s * (W * 0.5 + 0.10), 0.55 + 0.24 * float(k), 0.125), 0.035, 0.07, "door_blue", false, WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:365")
	box(b * Vector3(0.0, H + 0.20, 0.0), Vector3(W + 0.62, 0.20, 0.30), b, "plank", WOOD, 1.12)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:366")
	box(b * Vector3(0.0, H + 0.35, 0.0), Vector3(W + 0.74, 0.07, 0.36), b, "plank", WOOD, 0.95)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:367")
	for k in 9:
		box(b * Vector3((float(k) - 4.0) * 0.165, H + 0.20, 0.155), Vector3(0.085, 0.085, 0.03), b * Basis(Vector3.BACK, PI * 0.25), "door_blue", WOOD, 1.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:369")
	box(b * Vector3(0.0, H + 0.46, 0.0), Vector3(W * 0.80, 0.15, 0.24), b, "plank", WOOD, 1.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:370")
	box(b * Vector3(0.0, H + 0.60, 0.0), Vector3(W * 0.42, 0.13, 0.22), b, "plank", WOOD, 1.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:371")
	gem(b * Vector3(0.0, H + 0.74, 0.0), 0.07, 0.12, "metal_yellow", false, METAL)
	# The leaf: five boards, two rows of raised panels, every edge catching light.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:373")
	for k in 5:
		box(b * Vector3((float(k) - 2.0) * W / 5.0, H * 0.5 + 0.13, -0.02), Vector3(W / 5.0 - 0.008, H - 0.03, 0.055), b, "door_blue")
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:375")
	for y: float in [0.62, 1.62]:
		for s: float in [-1.0, 1.0]:
			box(b * Vector3(s * W * 0.235, y, 0.022), Vector3(W * 0.37, 0.72, 0.03), b, "door_dark")
			box(b * Vector3(s * W * 0.235, y, 0.040), Vector3(W * 0.27, 0.58, 0.03), b, "door_blue", WOOD, 1.12)
	# Hinges, a ring to knock with, the plate that it has struck bright.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:380")
	for y: float in [0.38, 1.98]:
		box(b * Vector3(-W * 0.32, y, 0.034), Vector3(0.34, 0.05, 0.025), b, "metal_dark", METAL)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:382")
	turned(b * Vector3(0.0, 1.12, 0.05), PackedVector2Array([Vector2(-0.07, 0.05), Vector2(0.0, 0.075), Vector2(0.07, 0.05)]), 8, "metal_yellow", METAL, 1.0, 0.4)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:383")
	var ring := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:384")
	var rad := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:385")
	for k in 11:
		var a := TAU * float(k) / 10.0
		ring.append(b * Vector3(sin(a) * 0.085, 1.02 + cos(a) * 0.085, 0.092))
		rad.append(0.013)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:389")
	_of(METAL, func() -> void: limb(ring, rad, "metal_yellow", 5))
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:390")
	_solid(Vector3(0.0, 1.25, 0.0), Vector3(W + 0.5, 2.5, 0.30))
	# In its shade: the pot, dry, with a brush across it, and drops of other years' blue on the sand.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:392")
	turned(on(0.95, -0.42), PackedVector2Array([Vector2(0.0, 0.085), Vector2(0.10, 0.115), Vector2(0.19, 0.10), Vector2(0.21, 0.115)]), 9, "rust", METAL)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:393")
	patch(0.95, -0.42, 0.095, 0.095, "door_blue", 0.215, 1.0, 9)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:394")
	plank(on(0.78, -0.40, 0.235), on(1.08, -0.46, 0.225), 0.028, 0.02, "wood")
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:395")
	plank(on(1.08, -0.46, 0.225), on(1.18, -0.48, 0.215), 0.05, 0.03, "door_blue")
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:396")
	for k in 9:
		patch(rr(-0.5, 0.9), rr(0.24, 0.6), 0.025, 0.02, "door_blue", 0.012, rr(0.7, 1.1), 6)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_door_in_sand:398")
	beast("cat", on(-0.85, 0.75), 2.6, "sit")


# ------------------------------------------------------------------ the forest (one tree)

func _f_one_tree() -> void:
	var zzt := Time.get_ticks_usec()
	for k in 7:
		patch(rr(-2.6, 2.6), rr(-2.4, 2.2), rr(0.3, 0.8), rr(0.25, 0.6), "lichen", 0.015, rr(0.85, 1.05), 10)
	# The fence: ten driftwood posts and two ropes, open to the south.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_one_tree:407")
	var posts: Array[Vector3] = []
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_one_tree:408")
	for k in 10:
		var a := PI * 0.5 + deg_to_rad(22.0) + (TAU - deg_to_rad(44.0)) * float(k) / 9.0
		var p0 := on(cos(a) * 2.35, sin(a) * 2.35)
		posts.append(p0)
		limb(PackedVector3Array([p0 - Vector3(0, 0.1, 0), p0 + Vector3(rr(-0.03, 0.03), 0.42, rr(-0.03, 0.03)), p0 + Vector3(rr(-0.06, 0.06), rr(0.80, 0.92), rr(-0.06, 0.06))]), PackedFloat32Array([0.062, 0.055, 0.042]), "driftwood", 6, 0.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_one_tree:413")
	for k in 9:
		rope(posts[k] + Vector3(0, 0.74, 0), posts[k + 1] + Vector3(0, 0.74, 0), 0.016, 0.10)
		rope(posts[k] + Vector3(0, 0.40, 0), posts[k + 1] + Vector3(0, 0.40, 0), 0.014, 0.07)
		_solid((posts[k] + posts[k + 1]) * 0.5 + Vector3(0, 0.45, 0), Vector3(posts[k].distance_to(posts[k + 1]), 0.9, 0.12), -atan2(posts[k + 1].z - posts[k].z, posts[k + 1].x - posts[k].x))
	# The board that says so, at the gap; lines of writing cut and inked, a small roof against the snow.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_one_tree:418")
	_put(on(-1.75, 2.75), 0.22, func() -> void:
		for s: float in [-1.0, 1.0]:
			limb(PackedVector3Array([Vector3(s * 0.52, -0.1, 0), Vector3(s * 0.52, 0.8, 0), Vector3(s * 0.51, 1.62, 0)]), PackedFloat32Array([0.07, 0.06, 0.052]), "driftwood", 6, 0.25)
		for k in 3:
			plank(Vector3(-0.66, 0.92 + 0.215 * float(k), 0.055), Vector3(0.66, 0.925 + 0.215 * float(k), 0.055), 0.205, 0.035, "driftwood", Vector3.BACK, WOOD, 1.12)
		for ln in 3:
			var x := -0.52
			while x < 0.46:
				var l := rr(0.05, 0.17)
				plank(Vector3(x, 0.94 + 0.215 * float(ln), 0.078), Vector3(minf(x + l, 0.54), 0.94 + 0.215 * float(ln), 0.078), 0.075 if ln == 2 else 0.045, 0.012, "ink", Vector3.BACK)
				x += l + 0.05
		for s: float in [-1.0, 1.0]:
			box(Vector3(0.0, 1.66, s * 0.10), Vector3(1.56, 0.03, 0.26), Basis(Vector3.RIGHT, s * 0.55), "driftwood", WOOD, 0.9)
		_solid(Vector3(0.0, 0.8, 0.0), Vector3(1.3, 1.6, 0.2)))
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_one_tree:432")
	beast("wild_owl", on(-1.75, 2.75, 1.74), 0.5, "stand")
	# The forest: a hand of old wood no higher than a knee, in a ring of white pebbles, every branch swept one way.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_one_tree:434")
	for k in 22:
		var a := TAU * float(k) / 22.0
		mass(on(cos(a) * rr(0.62, 0.70), sin(a) * rr(0.62, 0.70), 0.02), Vector3(0.055, 0.04, 0.05) * rr(0.8, 1.3), "white", 0.3, 0.9, 0.0, 0.95, STONE, -0.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_one_tree:437")
	patch(0.0, 0.0, 0.56, 0.52, "moss", 0.02, 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_one_tree:438")
	limb(PackedVector3Array([Vector3(0, -0.03, 0), Vector3(0.05, 0.09, 0.02), Vector3(0.01, 0.19, 0.0), Vector3(0.10, 0.27, -0.03)]), PackedFloat32Array([0.075, 0.052, 0.046, 0.034]), "bark", 8, 0.5, 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_one_tree:439")
	for k in 6:
		var a := TAU * float(k) / 6.0 + 0.4
		limb(PackedVector3Array([Vector3(cos(a) * 0.03, 0.03, sin(a) * 0.03), Vector3(cos(a) * 0.13, -0.01, sin(a) * 0.13)]), PackedFloat32Array([0.03, 0.01]), "bark", 4, 0.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_one_tree:442")
	for k in 7:
		var a := TAU * float(k) / 7.0
		var o := Vector3(0.06 + 0.02 * cos(a), rr(0.18, 0.28), 0.02 * sin(a))
		var e := Vector3(0.16 + cos(a) * rr(0.13, 0.24), rr(0.33, 0.46), sin(a) * rr(0.13, 0.24))
		limb(PackedVector3Array([o, o.lerp(e, 0.5) + Vector3(0, -0.03, 0), e]), PackedFloat32Array([0.022, 0.014, 0.006]), "bark", 5, 0.4)
		for q in 26:
			var u := Vector3(rr(-1, 1), rr(-0.5, 1), rr(-1, 1)).normalized()
			leaf(e + u * rr(0.01, 0.075), (u + Vector3(0.7, 0.2, 0.0)).normalized(), rr(0.045, 0.075), 0.026, u, col("willow", r(), 0.8), col("willow", r(), 1.15), 0.12)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_one_tree:450")
	_solid(Vector3(0.05, 0.25, 0.0), Vector3(0.3, 0.5, 0.3))
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_one_tree:451")
	mass(on(0.95, 0.75, 0.02), Vector3(0.16, 0.09, 0.13), "stone", 0.3, 1.0, 0.0, 0.95, STONE, -0.4, "lichen", 0.3)


# ------------------------------------------------------------------ the scarecrows' wedding

func _straw_tuft(o: Vector3, dir: Vector3, count := 7, l := 0.16) -> void:
	var zzt := Time.get_ticks_usec()
	for k in count:
		leaf(o, dir + Vector3(rr(-0.6, 0.6), rr(-0.5, 0.5), rr(-0.6, 0.6)), l * rr(0.7, 1.2), 0.022, (dir + Vector3.UP).normalized(), col("straw", r(), 0.8), col("straw", r(), 1.15), 0.10)


## One guest, facing +z. what: 0 coat and hat, 1 skirt and bonnet, 2 the bride, 3 the groom.
func _straw_person(what: int, role: String) -> void:
	var zzt := Time.get_ticks_usec()
	var h := rr(0.94, 1.08)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _straw_person:464")
	limb(PackedVector3Array([Vector3(0, -0.15, 0), Vector3(0, 1.45 * h, 0)]), PackedFloat32Array([0.035, 0.03]), "wood", 5)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _straw_person:465")
	var sh := 1.30 * h
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _straw_person:466")
	var arm := rr(0.50, 0.62)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _straw_person:467")
	var droop := rr(-0.10, 0.10)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _straw_person:468")
	plank(Vector3(-arm, sh + droop, 0), Vector3(arm, sh - droop, 0), 0.04, 0.035, "wood")
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _straw_person:469")
	var skirt := what == 1 or what == 2
	# The body: shoulders, waist, hem, with the hem loose in the wind.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _straw_person:471")
	var prof := PackedVector2Array([Vector2(0.28 if skirt else 0.55, 0.40 if skirt else 0.27), Vector2(0.62, 0.29 if skirt else 0.24), Vector2(0.92, 0.165), Vector2(1.14, 0.20), Vector2(sh, 0.21), Vector2(sh + 0.07, 0.08)])
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _straw_person:472")
	_hung(Vector3(0, 0.80, 0), func() -> void: _of(CLOTH, func() -> void: turned(Vector3.ZERO, prof, 9, role, CLOTH, 1.0, 0.62, true)))
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _straw_person:473")
	if not skirt:
		for s: float in [-1.0, 1.0]:
			limb(PackedVector3Array([Vector3(s * 0.10, 0.62, 0), Vector3(s * 0.12, 0.30, 0.01)]), PackedFloat32Array([0.085, 0.075]), "coat_f", 6)
			_straw_tuft(Vector3(s * 0.12, 0.30, 0.01), Vector3.DOWN, 5, 0.12)
		plank(Vector3(0, 0.62, 0.155), Vector3(0, sh, 0.125), 0.035, 0.02, "ink", Vector3.BACK)
	else:
		box(Vector3(0, 0.93, 0), Vector3(0.36, 0.07, 0.24), Basis.IDENTITY, "coat_c" if what == 1 else "gown", CLOTH, 0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _straw_person:480")
	for s: float in [-1.0, 1.0]:
		var hand := Vector3(s * arm, sh - s * droop, 0.0)
		limb(PackedVector3Array([Vector3(s * 0.15, sh - 0.02, 0), Vector3(s * arm * 0.65, sh - s * droop * 0.6 - 0.03, 0), hand]), PackedFloat32Array([0.085, 0.080, 0.070]), role, 6, 0.1)
		_straw_tuft(hand, Vector3(s, -0.1, 0), 6)
	# A head of sacking, tied at the neck, with a stitched mouth.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _straw_person:485")
	var hd := Vector3(0, sh + 0.22, 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _straw_person:486")
	mass(hd, Vector3(0.125, 0.155, 0.13), "sack", 0.14, 1.0, 0.0, 0.95, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _straw_person:487")
	for s: float in [-1.0, 1.0]:
		gem(hd + Vector3(s * 0.045, 0.03, 0.118), 0.018, 0.018, "ink", false)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _straw_person:489")
	plank(hd + Vector3(-0.05, -0.055, 0.112), hd + Vector3(0.05, -0.045, 0.112), 0.014, 0.01, "ink", Vector3.BACK)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _straw_person:490")
	_straw_tuft(hd - Vector3(0, 0.15, 0), Vector3.DOWN, 6, 0.10)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _straw_person:491")
	var tilt := Basis(Vector3.BACK, rr(-0.16, 0.16))
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _straw_person:492")
	if what == 3 or (what == 0 and r() < 0.3):
		turned(hd + Vector3(0, 0.10, 0), PackedVector2Array([Vector2(0.0, 0.20), Vector2(0.02, 0.20), Vector2(0.025, 0.115), Vector2(0.24, 0.125)]), 10, "black", CLOTH)
	elif what == 0:
		turned(hd + Vector3(0, 0.07, 0), PackedVector2Array([Vector2(-0.02, 0.30), Vector2(0.03, 0.15), Vector2(0.13, 0.11), Vector2(0.16, 0.05)]), 10, "hatstraw", WOOD)
	elif what == 1:
		mass(hd + Vector3(0, 0.05, -0.02), Vector3(0.15, 0.135, 0.14), "coat_c" if role != "coat_c" else "coat_d", 0.08, 1.0, 0.0, 0.9, STONE)
	else:
		# The bride: a crown of daisies and a veil that lifts.
		for k in 9:
			var a := TAU * float(k) / 9.0
			gem(hd + tilt * Vector3(cos(a) * 0.12, 0.12, sin(a) * 0.12), 0.032, 0.022, "white" if posmod(k, 3) != 0 else "yolk", false)
		sheet(hd + Vector3(-0.15, 0.13, -0.10), hd + Vector3(0.15, 0.13, -0.10), Vector3(0.52, 0.25, -0.55), Vector3(-0.52, 0.25, -0.55), 5, 7, "gown", 1.05, 0.8)


func _f_scarecrow_wedding() -> void:
	# Ripe barley, trodden flat along the aisle and where the couple stand.
	var zzt := Time.get_ticks_usec()
	for iz in 34:
		for ix in 29:
			var x := (float(ix) - 14.0) * 0.41 + rr(-0.18, 0.18)
			var z := 4.6 - float(iz) * 0.335 + rr(-0.15, 0.15)
			if absf(x) < 0.95 + 0.12 * sin(z * 2.0) or (z < -3.6 and absf(x) < 1.7 and z > -5.6) or (x * x) / 36.0 + (z + 0.8) * (z + 0.8) / 33.0 > 1.0 + rr(-0.10, 0.05):
				continue
			var p0 := on(x, z, -0.03)
			for k in 2:
				var lean := Vector3(rr(-0.18, 0.18), 1.0, rr(-0.18, 0.18))
				var h := rr(0.58, 0.82)
				leaf(p0, lean, h, 0.035, Vector3(rr(-0.5, 0.5), 0.8, rr(-0.5, 0.5)).normalized(), col("barleyfoot", r(), 0.75), col("barley", r()), 0.8)
				leaf(p0 + lean.normalized() * h * 0.90, (lean + Vector3(0.45, 0.1, 0.2)).normalized(), 0.20, 0.055, Vector3(0.3, 0.9, 0.1).normalized(), col("barley", r(), 1.05), col("barley", r(), 1.3), 1.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_scarecrow_wedding:520")
	for k in 20:
		var z0 := 4.7 - 0.5 * float(k)
		var w0 := 0.80 + 0.10 * sin(z0 * 1.7) + 0.8 * smoothstep(-3.0, -3.8, z0) * smoothstep(-5.4, -4.8, z0)
		var w1 := 0.80 + 0.10 * sin((z0 - 0.5) * 1.7) + 0.8 * smoothstep(-3.0, -3.8, z0 - 0.5) * smoothstep(-5.4, -4.8, z0 - 0.5)
		var c0 := col("barleyfoot", 0.2, rr(1.40, 1.50))
		quad(on(-w0, z0, 0.02), on(w0, z0, 0.02), on(w1, z0 - 0.5, 0.02), on(-w1, z0 - 0.5, 0.02), Vector3.UP, c0, c0, STONE)
	# The guests: ten a side in two rows, a little out of line, all looking one way.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_scarecrow_wedding:527")
	var coats: Array[String] = ["coat_a", "coat_b", "coat_c", "coat_d", "coat_e", "coat_f"]
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_scarecrow_wedding:528")
	for s: float in [-1.0, 1.0]:
		for k in 10:
			var row := int(float(k) * 0.2 + 0.001)
			var x := s * (1.55 + 1.15 * float(row) + rr(-0.12, 0.12))
			var z := 3.0 - 1.35 * float(posmod(k, 5)) - 0.55 * float(row) + rr(-0.15, 0.15)
			var o := on(x, z)
			var what := 1 if r() < 0.45 else 0
			var role := coats[int(r() * 5.99)]
			_put(o, PI + s * 0.18 + rr(-0.14, 0.14), _straw_person.bind(what, role))
			_solid(o + Vector3(0, 0.8, 0), Vector3(0.35, 1.6, 0.35))
			if r() < 0.42:
				beast("crow", o + Vector3(rr(0.20, 0.34) * (1.0 if r() < 0.5 else -1.0), 1.36, 0.0), r() * TAU, "stand")
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_scarecrow_wedding:540")
	_put(on(-0.42, -4.3), 0.16, _straw_person.bind(2, "gown"))
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_scarecrow_wedding:541")
	_put(on(0.55, -4.3), -0.16, _straw_person.bind(3, "black"))
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_scarecrow_wedding:542")
	_solid(on(0.05, -4.3, 0.8), Vector3(1.6, 1.6, 0.35))
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_scarecrow_wedding:543")
	gem(on(0.06, -4.24, 1.32), 0.05, 0.05, "ropered", false)            # what their gloves are pinned with
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_scarecrow_wedding:544")
	beast("crow", on(0.06, -5.15), PI * 0.0, "stand")                   # the one who reads the words


# ------------------------------------------------------------------ the long swing

## Walls of rock from rings of corners, foot to top, banded like the canyon's.
func _strata(rings: Array[PackedVector3Array], bands: Array[String], streak := "") -> void:
	var zzt := Time.get_ticks_usec()
	for i in rings.size() - 1:
		var lo := rings[i]
		var hi := rings[i + 1]
		var ce := Vector3.ZERO
		for q in lo:
			ce += q
		ce /= float(lo.size())
		var role := bands[posmod(i, bands.size())]
		for s in lo.size():
			var s2 := posmod(s + 1, lo.size())
			var nm := (lo[s2] - lo[s]).cross(hi[s] - lo[s])
			if nm.length() < 1.0e-6:
				continue
			nm = nm.normalized()
			if nm.dot((lo[s] + lo[s2]) * 0.5 - ce) < 0.0:
				nm = -nm
			var run := streak != "" and VoxelVolume.hash3(s, int(float(i) * 0.16), sd + 77) > 0.80      # water has run down here
			var cc := col(streak if run else role, VoxelVolume.hash3(i, 5, sd + 3), rr(1.25, 1.38) * (0.88 + 0.12 * nm.y))
			cc.a = clampf(0.75 + 0.35 * nm.y, 0.3, 1.0)
			var foot := Color(cc.r * 0.8, cc.g * 0.8, cc.b * 0.8, cc.a * 0.8)
			var m2 := Vector2(ce.x, ce.z)
			tri(lo[s], lo[s2], hi[s2], nm, foot, foot, cc, Vector3.ZERO, STONE, m2)
			tri(lo[s], hi[s2], hi[s], nm, foot, cc, cc, Vector3.ZERO, STONE, m2)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _strata:574")
	var top := rings[rings.size() - 1]
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _strata:575")
	var mid := Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _strata:576")
	for q in top:
		mid += q
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _strata:578")
	mid /= float(top.size())
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _strata:579")
	for s in top.size():
		var ct := col(bands[0], r(), 1.12)
		tri(top[s], top[posmod(s + 1, top.size())], mid, Vector3.UP, ct, ct, ct, Vector3.ZERO, STONE, Vector2(mid.x, mid.z))


func _f_long_swing() -> void:
	var zzt := Time.get_ticks_usec()
	const HANG := 10.1
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_long_swing:586")
	var rings: Array[PackedVector3Array] = []
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_long_swing:587")
	var steps := 21
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_long_swing:588")
	for i in steps + 1:
		var y := 11.4 * (float(i) + (0.0 if i == 0 or i == steps else 0.55 * (VoxelVolume.hash3(i, sd, 41) - 0.5))) / float(steps)
		var t := y / 11.4
		var fwd := -3.6 + 2.0 * t * t + 2.7 * smoothstep(0.80, 0.90, t)      # it leans, and juts out at the lip
		var rx := lerpf(3.4, 2.2, pow(t, 0.7)) * (0.94 + 0.13 * VoxelVolume.hash3(posmod(i, 2) * 50 + i, sd, 43))
		var rz := lerpf(1.5, 1.05, t) * (0.95 + 0.11 * VoxelVolume.hash3(posmod(i, 2) * 50 + i, sd, 47)) + 1.1 * smoothstep(0.80, 0.90, t)
		var ring := PackedVector3Array()
		for s in 17:
			var a := TAU * float(s) / 17.0
			var q := 0.84 + 0.34 * VoxelVolume.hash3(s, sd, 7) + 0.05 * VoxelVolume.hash3(s, i, sd)
			ring.append(Vector3(cos(a) * rx * q, y - (0.5 if i == 0 else 0.0), fwd + sin(a) * rz * q))
		rings.append(ring)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_long_swing:600")
	var bands: Array[String] = ["red_a", "red_a", "red_b", "red_a", "red_c", "red_b", "red_d", "red_a", "red_b"]
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_long_swing:601")
	_strata(rings, bands)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_long_swing:602")
	for k in 5:
		_solid(Vector3(0.0, 1.1 + 2.2 * float(k), -3.5 + 0.42 * float(k)), Vector3(5.6 - 0.55 * float(k), 2.3, 2.5))
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_long_swing:604")
	for k in 9:                                       # what has come down from it
		var a := rr(-0.4, PI + 0.4)
		var o := on(cos(a) * rr(2.6, 4.6), -3.4 - sin(a) * 1.6 + rr(0.0, 1.4), 0.1)
		if o.z < -0.8:
			_stone(o, Vector3(rr(0.25, 0.7), rr(0.2, 0.45), rr(0.25, 0.6)), 0.0, true, "red_a" if posmod(k, 2) == 0 else "red_b")
	# The hollow that heels have worn.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_long_swing:610")
	patch(0.0, 0.9, 1.1, 2.0, "red_c", 0.03, 0.80)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_long_swing:611")
	patch(0.0, 0.9, 0.55, 1.3, "red_b", 0.04, 0.85)
	# Ropes and seat: they hang from one line, and swing as one.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_long_swing:613")
	var at_z := 0.9
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_long_swing:614")
	_hung(Vector3(0.0, HANG, at_z), func() -> void: _of(WOOD + HANGS, func() -> void:
		for s: float in [-1.0, 1.0]:
			var y0 := HANG
			var k := 0
			while y0 > 0.62:                             # spliced and spliced again, in what hemp there was
				var y1 := maxf(y0 - rr(0.9, 2.0), 0.60)
				var role: String = ["rope", "rope", "ropered", "rope", "ropeblue", "rope"][posmod(k + (2 if s > 0.0 else 0), 6)]
				limb(PackedVector3Array([Vector3(s * 0.27, y0, at_z), Vector3(s * 0.27, y1, at_z)]), PackedFloat32Array([0.024, 0.024]), role, 5)
				turned(Vector3(s * 0.27, y1, at_z), PackedVector2Array([Vector2(-0.06, 0.028), Vector2(0.0, 0.042), Vector2(0.06, 0.028)]), 6, "rope", WOOD, 0.85)
				y0 = y1
				k += 1
		box(Vector3(0.0, 0.575, at_z), Vector3(0.72, 0.045, 0.25), Basis.IDENTITY, "driftwood", WOOD, 1.1)))
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_long_swing:626")
	for s: float in [-1.0, 1.0]:                      # the iron staples he drove, nobody knows how
		turned(Vector3(s * 0.27, HANG - 0.02, at_z), PackedVector2Array([Vector2(0.0, 0.06), Vector2(0.20, 0.05)]), 6, "metal_dark", METAL)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_long_swing:628")
	swing = Vector4(0.0, 1.0, 0.115, 6.3)


# ------------------------------------------------------------------ the moon on the down

func _f_down_moon() -> void:
	var zzt := Time.get_ticks_usec()
	const R := 1.72
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_down_moon:635")
	for s: float in [-1.0, 1.0]:                      # the groove it has rolled, away on both sides
		for k in 9:
			patch(s * (0.6 + 0.92 * float(k)), rr(-0.08, 0.08), 0.75, lerpf(0.72, 0.34, float(k) / 8.0), "wornturf", 0.022, rr(0.86, 1.04), 10)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_down_moon:638")
	var key := sd
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_down_moon:639")
	ball(Vector3(0.0, R - 0.06, 0.0), R, 30, "chalk", STONE, func(d: Vector3) -> float:
		# Old coats: wide faint seas where one has flaked, thin rings where the brush went round.
		var sea := sin(d.x * 3.1 + float(posmod(key, 7))) * cos(d.y * 2.7 + 1.0) + 0.6 * sin(d.z * 4.3 + d.x * 2.0)
		var q := 0.97 + 0.03 * clampf(d.dot(Vector3(0.5, 0.6, 0.6)), -1.0, 1.0)
		return q - 0.10 * smoothstep(0.35, 0.75, sea) - 0.05 * smoothstep(0.86, 1.0, sin(d.y * 21.0 + d.x * 3.0)))
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_down_moon:644")
	_solid(Vector3(0.0, R, 0.0), Vector3(2.5, 3.4, 2.5))
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_down_moon:645")
	_solid(Vector3(0.0, R, 0.0), Vector3(2.5, 3.4, 2.5), PI * 0.25)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_down_moon:646")
	for s: float in [-1.0, 1.0]:                      # wedges
		for z: float in [-0.55, 0.55]:
			var o := on(s * 0.98, z)
			quad(o + Vector3(0, 0.0, -0.12), o + Vector3(0, 0.0, 0.12), o + Vector3(s * 0.42, 0.0, 0.12), o + Vector3(s * 0.42, 0.0, -0.12), Vector3.DOWN, col("log", 0.1), col("log", 0.5), WOOD)
			quad(o + Vector3(0, 0.02, -0.12), o + Vector3(0, 0.02, 0.12), o + Vector3(s * 0.42, 0.28, 0.12), o + Vector3(s * 0.42, 0.28, -0.12), Vector3(-s, 1.4, 0).normalized(), col("log", 0.2, 1.2), col("log", 0.8, 1.2), WOOD)
			quad(o + Vector3(s * 0.42, 0.0, -0.12), o + Vector3(s * 0.42, 0.0, 0.12), o + Vector3(s * 0.42, 0.28, 0.12), o + Vector3(s * 0.42, 0.28, -0.12), Vector3(s, 0, 0), col("log", 0.2), col("log", 0.6), WOOD)
	# The bucket of lime with its white lip, the long brush against the ball.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_down_moon:653")
	turned(on(1.35, 1.55), PackedVector2Array([Vector2(0.0, 0.14), Vector2(0.30, 0.18)]), 10, "plank", WOOD, 1.1, 1.0, false)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_down_moon:654")
	turned(on(1.35, 1.55), PackedVector2Array([Vector2(0.25, 0.165), Vector2(0.26, 0.165)]), 10, "lime")
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_down_moon:655")
	for y: float in [0.07, 0.24]:
		turned(on(1.35, 1.55, y), PackedVector2Array([Vector2(0.0, 0.165 + y * 0.09), Vector2(0.025, 0.168 + y * 0.09)]), 10, "metal_dark", METAL, 1.0, 1.0, false)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_down_moon:657")
	patch(1.42, 1.72, 0.30, 0.22, "lime", 0.015)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_down_moon:658")
	limb(PackedVector3Array([on(0.95, 1.95, 0.02), Vector3(0.64, 1.2, 1.80), Vector3(0.35, 2.38, 1.68)]), PackedFloat32Array([0.022, 0.020, 0.018]), "wood", 5)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_down_moon:659")
	box(Vector3(0.33, 2.45, 1.70), Vector3(0.30, 0.16, 0.10), Basis(Vector3.RIGHT, -0.3), "lime", CLOTH)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_down_moon:660")
	beast("sheep", on(-3.6, 0.9), PI * 0.5 + 0.3, "stand")
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_down_moon:661")
	beast("sheep", on(3.9, -0.8), -PI * 0.5 + 0.2, "graze")


# ------------------------------------------------------------------ the field that came with the flood

func _sunflower(o: Vector3, h: float, yaw: float) -> void:
	var zzt := Time.get_ticks_usec()
	var top := o + Vector3(sin(yaw) * 0.10, h, cos(yaw) * 0.10)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _sunflower:668")
	limb(PackedVector3Array([o - Vector3(0, 0.05, 0), o + Vector3(rr(-0.04, 0.04), h * 0.55, rr(-0.04, 0.04)), top]), PackedFloat32Array([0.030, 0.026, 0.018]), "sunleaf", 5)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _sunflower:669")
	for k in 6:
		var a := float(k) * 2.4 + yaw
		leaf(o + Vector3(0, h * (0.18 + 0.12 * float(k)), 0), Vector3(cos(a), 0.25, sin(a)), rr(0.24, 0.36), 0.22, Vector3.UP, col("sunleaf", r(), 0.75), col("sunleaf", r(), 1.15), 0.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _sunflower:672")
	var face := Vector3(sin(yaw), 0.10, cos(yaw)).normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _sunflower:673")
	var u := face.cross(Vector3.UP).normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _sunflower:674")
	var w := u.cross(face).normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _sunflower:675")
	for k in 18:
		var a := TAU * float(k) / 18.0
		var d := u * cos(a) + w * sin(a)
		leaf(top + d * 0.085 + face * 0.02, d + face * 0.22, 0.155, 0.065, face, col("sunpetal", r(), 0.9), col("sunpetal", r(), 1.2), 0.25)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _sunflower:679")
	for k in 10:
		var a0 := TAU * float(k) / 10.0
		var a1 := TAU * float(k + 1) / 10.0
		var c0 := col("sunheart", r())
		tri(top + (u * cos(a0) + w * sin(a0)) * 0.105 + face * 0.02, top + (u * cos(a1) + w * sin(a1)) * 0.105 + face * 0.02, top + face * 0.055, face, c0, c0, col("sunheart", 0.9, 1.4), Vector3.ZERO, LEAF + 0.25, Vector2(top.x, top.z), true)


func _f_stray_field() -> void:
	var zzt := Time.get_ticks_usec()
	const LX := 4.4
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_stray_field:688")
	const LZ := 2.9
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_stray_field:689")
	patch(0.0, 0.0, 6.4, 4.9, "mud", 0.02, 1.25, 30)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_stray_field:690")
	var tilt := 0.045
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_stray_field:691")
	var up := func(x: float, z: float, y: float) -> Vector3: return Vector3(x, y + x * tilt + z * 0.02, z)
	# Logs round the edge, packed reed under them, the black soil on top.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_stray_field:693")
	for side: float in [-1.0, 1.0]:
		for lay in 2:
			var y := 0.14 + 0.24 * float(lay)
			limb(PackedVector3Array([up.call(-LX - 0.3, side * (LZ + 0.04 * float(lay)), y), up.call(0.0, side * LZ, y + 0.02), up.call(LX + rr(0.1, 0.5), side * (LZ - 0.03), y)]), PackedFloat32Array([0.15, 0.145, 0.12]), "log", 7, 0.25, 0.3)
			limb(PackedVector3Array([up.call(side * LX, -LZ - rr(0.1, 0.4), y + 0.11), up.call(side * LX, LZ + rr(0.1, 0.4), y + 0.11)]), PackedFloat32Array([0.14, 0.12]), "log", 7, 0.25, 0.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_stray_field:698")
	for k in 150:                                       # reed ends and roots over the rim, down into the mud
		var t := float(k) / 150.0 * 4.0
		var q := t - floorf(t)
		var o := Vector3.ZERO
		var out := Vector3.ZERO
		match int(t):
			0: o = up.call(lerpf(-LX, LX, q), LZ + 0.10, 0.44); out = Vector3(0, 0, 1)
			1: o = up.call(lerpf(-LX, LX, q), -LZ - 0.10, 0.44); out = Vector3(0, 0, -1)
			2: o = up.call(LX + 0.10, lerpf(-LZ, LZ, q), 0.52); out = Vector3(1, 0, 0)
			_: o = up.call(-LX - 0.10, lerpf(-LZ, LZ, q), 0.52); out = Vector3(-1, 0, 0)
		if posmod(k, 5) == 0:
			limb(PackedVector3Array([o, o + out * 0.16 - Vector3(0, 0.22, 0), o + out * rr(0.2, 0.5) - Vector3(0, 0.62, 0)]), PackedFloat32Array([0.028, 0.02, 0.008]), "root", 4, 0.3)
		else:
			leaf(o, out + Vector3(rr(-0.4, 0.4), rr(-1.2, -0.2), rr(-0.4, 0.4)), rr(0.25, 0.45), 0.05, out, col("reed", r(), 0.7), col("reed", r()), 0.15)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_stray_field:712")
	for iz in 10:                                       # the soil in ridges
		var z0 := -LZ + 0.58 * float(iz)
		for ix in 8:
			var x0 := -LX + LX * 0.25 * float(ix)
			var x1 := x0 + LX * 0.25
			var a: Vector3 = up.call(x0, z0, 0.54)
			var b: Vector3 = up.call(x1, z0, 0.54)
			var m0: Vector3 = up.call(x0, z0 + 0.29, 0.66)
			var m1: Vector3 = up.call(x1, z0 + 0.29, 0.66)
			var e0: Vector3 = up.call(x0, z0 + 0.58, 0.54)
			var e1: Vector3 = up.call(x1, z0 + 0.58, 0.54)
			quad(a, b, m1, m0, Vector3(0, 1, -0.45).normalized(), col("soil", r(), 0.8), col("soil", r(), 1.2), STONE)
			quad(m0, m1, e1, e0, Vector3(0, 1, 0.45).normalized(), col("soil", r(), 1.2), col("soil", r(), 0.8), STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_stray_field:725")
	_solid(Vector3(0, 0.30, 0), Vector3(LX * 2.0 + 0.3, 0.62, LZ * 2.0 + 0.3))
	# Beans on their poles, with red flowers; cabbages; the sunflowers along the back.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_stray_field:727")
	for k in 6:
		var ce: Vector3 = up.call(-3.5 + 0.98 * float(k), -0.55, 0.62)
		for q in 4:
			var a := TAU * (float(q) + 0.5) / 4.0
			var foot := ce + Vector3(cos(a) * 0.34, 0, sin(a) * 0.34)
			var top := ce + Vector3(-cos(a) * 0.05, 1.75, -sin(a) * 0.05)
			limb(PackedVector3Array([foot, top]), PackedFloat32Array([0.016, 0.012]), "wood", 4)
			for l in 15:
				var o := foot.lerp(top, 0.06 + 0.88 * float(l) / 15.0) + Vector3(rr(-0.06, 0.06), 0, rr(-0.06, 0.06))
				leaf(o, Vector3(rr(-1, 1), rr(-0.3, 0.4), rr(-1, 1)), rr(0.12, 0.19), 0.13, Vector3(cos(a), 0.6, sin(a)).normalized(), col("bean", r(), 0.75), col("bean", r(), 1.15), 0.5)
				if posmod(l, 4) == 1:
					gem(o + Vector3(cos(a), 0, sin(a)) * 0.09, 0.025, 0.035, "beanflower", false, LEAF + 0.25)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_stray_field:739")
	for k in 14:
		var o: Vector3 = up.call(-3.6 + 1.0 * float(posmod(k, 7)) + rr(-0.06, 0.06), 0.75 + 1.05 * floorf(float(k) / 7.0 + 0.001), 0.64)
		for q in 10:
			var a := float(q) * 2.4
			var in_k := float(q) / 10.0
			leaf(o + Vector3(0, 0.02 + 0.08 * in_k, 0), Vector3(cos(a), 0.35 + 1.1 * in_k, sin(a)), lerpf(0.26, 0.15, in_k), 0.20, (Vector3(cos(a), 0, sin(a)) * -0.4 + Vector3.UP).normalized(), col("cabbage", r(), 0.75), col("cabbage" if in_k < 0.7 else "cabbageheart", r(), 1.1), 0.12)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_stray_field:745")
	for k in 9:
		_sunflower(up.call(-3.95 + 0.98 * float(k), -2.35 + rr(-0.12, 0.12), 0.60), rr(1.75, 2.25), 0.15 + rr(-0.25, 0.25))
	# Wattle round it, a painted gate in front with a plank up to it.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_stray_field:748")
	var runs: Array[PackedVector3Array] = [
		PackedVector3Array([up.call(-0.55, LZ - 0.12, 0.58), up.call(-LX + 0.12, LZ - 0.12, 0.58)]), PackedVector3Array([up.call(0.55, LZ - 0.12, 0.58), up.call(LX - 0.12, LZ - 0.12, 0.58)]),
		PackedVector3Array([up.call(-LX + 0.12, LZ - 0.12, 0.58), up.call(-LX + 0.12, -LZ + 0.12, 0.58)]), PackedVector3Array([up.call(LX - 0.12, LZ - 0.12, 0.58), up.call(LX - 0.12, -LZ + 0.12, 0.58)]),
		PackedVector3Array([up.call(-LX + 0.12, -LZ + 0.12, 0.58), up.call(LX - 0.12, -LZ + 0.12, 0.58)])]
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_stray_field:752")
	for run in runs:
		var l := run[0].distance_to(run[1])
		var cnt := maxi(3, int(l / 0.62))
		for k in cnt + 1:
			var p0 := run[0].lerp(run[1], float(k) / float(cnt))
			limb(PackedVector3Array([p0 - Vector3(0, 0.1, 0), p0 + Vector3(rr(-0.02, 0.02), rr(0.62, 0.74), rr(-0.02, 0.02))]), PackedFloat32Array([0.026, 0.020]), "wood", 5)
		var across := (run[1] - run[0]).cross(Vector3.UP).normalized()
		for y in 5:
			var pts := PackedVector3Array()
			var rs := PackedFloat32Array()
			for k in cnt * 2 + 1:
				pts.append(run[0].lerp(run[1], float(k) / float(cnt * 2)) + Vector3(0, 0.10 + 0.11 * float(y), 0) + across * (0.035 * (1.0 if posmod(int(float(k) * 0.5) + y, 2) == 0 else -1.0) if posmod(k, 2) == 0 else 0.0))
				rs.append(0.019)
			limb(pts, rs, "wicker" if posmod(y, 2) == 0 else "wood", 4)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_stray_field:766")
	_put(up.call(-0.5, LZ - 0.10, 0.58), -0.38, func() -> void:      # it stands ajar
		for y: float in [0.14, 0.38, 0.62]:
			plank(Vector3(0.0, y, 0), Vector3(0.98, y, 0), 0.085, 0.03, "gatepaint", Vector3.BACK)
		for x: float in [0.03, 0.50, 0.95]:
			plank(Vector3(x, 0.06, 0.02), Vector3(x, 0.74, 0.02), 0.07, 0.03, "gatepaint", Vector3.BACK)
		plank(Vector3(0.06, 0.16, 0.035), Vector3(0.92, 0.60, 0.035), 0.06, 0.02, "gatepaint", Vector3.BACK))
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_stray_field:772")
	plank(on(0.0, LZ + 1.45, 0.04), up.call(0.0, LZ + 0.05, 0.62), 0.46, 0.05, "plank", Vector3.UP, WOOD, 1.2)
	# The hut he was asleep in, no bigger than the bed.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_stray_field:774")
	_put(up.call(3.0, 1.35, 0.58), -PI * 0.5, func() -> void:
		box(Vector3(0, 0.55, 0), Vector3(1.5, 1.1, 1.7), Basis.IDENTITY, "plank", WOOD, 1.1)
		box(Vector3(0, 0.50, 0.86), Vector3(0.58, 0.98, 0.03), Basis.IDENTITY, "gatepaint")
		for s: float in [-1.0, 1.0]:
			for q in 30:
				var t := float(posmod(q, 10)) / 9.0
				var row := floorf(float(q) / 10.0 + 0.001)
				leaf(Vector3(s * (0.05 + 0.30 * row), 1.68 - 0.24 * row, -1.0 + 2.0 * t), Vector3(s * 0.9, -0.72, rr(-0.1, 0.1)), 0.46, 0.28, Vector3(s * 0.6, 0.8, 0).normalized(), col("reed", r(), 0.85), col("reed", r(), 1.05), 0.05)
			quad(Vector3(0, 1.66, -0.95), Vector3(0, 1.66, 0.95), Vector3(s * 0.92, 0.98, 0.95), Vector3(s * 0.92, 0.98, -0.95), Vector3(s * 0.6, 0.8, 0).normalized(), col("reed", 0.2, 0.7), col("reed", 0.6, 0.7), WOOD, true)
		for z: float in [-0.85, 0.85]:
			tri(Vector3(-0.75, 1.1, z), Vector3(0.75, 1.1, z), Vector3(0, 1.62, z), Vector3(0, 0, signf(z)), col("plank", 0.2), col("plank", 0.5), col("plank", 0.8), Vector3.ZERO, WOOD, Vector2.ZERO, true)
		_solid(Vector3(0, 0.8, 0), Vector3(1.5, 1.6, 1.7)))
	# Two turns round a stake: he would like to stay.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_stray_field:787")
	var stake := on(-5.6, 3.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_stray_field:788")
	limb(PackedVector3Array([stake - Vector3(0, 0.2, 0), stake + Vector3(-0.10, 0.85, 0.05)]), PackedFloat32Array([0.09, 0.075]), "log", 7, 0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_stray_field:789")
	rope(up.call(-LX, LZ, 0.55), stake + Vector3(-0.06, 0.45, 0.03), 0.026, 0.28)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_stray_field:790")
	turned(stake + Vector3(-0.05, 0.40, 0.03), PackedVector2Array([Vector2(0.0, 0.10), Vector2(0.05, 0.115), Vector2(0.10, 0.10)]), 8, "rope", WOOD)


# ------------------------------------------------------------------ the eleven shirts

## A shirt on the line, its shoulders at y 0, hanging. It streams with the wind (scenic_form.gdshader, cloth).
func _shirt(w: float) -> void:
	var zzt := Time.get_ticks_usec()
	var d := 0.035
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _shirt:798")
	for z: float in [-d, d]:
		sheet(Vector3(-w * 0.5, 0, z), Vector3(w * 0.5, 0, z), Vector3(w * 0.56, -0.86, z * 1.8), Vector3(-w * 0.56, -0.86, z * 1.8), 4, 7, "shirt", 1.0 if z > 0.0 else 0.94)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _shirt:800")
	for s: float in [-1.0, 1.0]:
		sheet(Vector3(s * w * 0.48, 0.0, 0), Vector3(s * w * 0.48, -0.20, 0), Vector3(s * (w * 0.5 + 0.30), -0.62, 0.0), Vector3(s * (w * 0.5 + 0.42), -0.50, 0.0), 2, 5, "shirt", 0.97)
		gem(Vector3(s * w * 0.36, 0.03, 0), 0.016, 0.05, "wood", false, WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _shirt:803")
	sheet(Vector3(-0.09, 0.05, 0.04), Vector3(0.09, 0.05, 0.04), Vector3(0.06, -0.05, 0.05), Vector3(-0.06, -0.05, 0.05), 2, 1, "shirt", 0.9, 0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _shirt:804")
	for k in 4:
		gem(Vector3(0.0, -0.14 - 0.15 * float(k), 0.052 + 0.006 * float(k)), 0.012, 0.012, "bone", false, CLOTH)


func _f_eleven_shirts() -> void:
	var zzt := Time.get_ticks_usec()
	limb(PackedVector3Array([Vector3(0, -0.4, 0), Vector3(0.02, 1.8, 0), Vector3(-0.02, 3.6, 0.01), Vector3(0.03, 5.35, 0)]), PackedFloat32Array([0.135, 0.115, 0.095, 0.070]), "mast", 8, 0.16)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_eleven_shirts:810")
	for k in 7:                                       # wedged with stones, as on any moor
		var a := TAU * float(k) / 7.0 + 0.3
		_stone(on(cos(a) * 0.34, sin(a) * 0.34, 0.08), Vector3(0.20, 0.17, 0.17), 0.4, false)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_eleven_shirts:813")
	_solid(Vector3(0, 1.2, 0), Vector3(0.6, 2.4, 0.6))
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_eleven_shirts:814")
	var ys: Array[float] = [2.15, 3.15, 4.10, 4.95]
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_eleven_shirts:815")
	var ls: Array[float] = [4.3, 4.0, 3.6, 2.5]
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_eleven_shirts:816")
	var cnt: Array[int] = [3, 3, 3, 2]
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_eleven_shirts:817")
	for i in 4:
		var y := ys[i]
		var half := ls[i] * 0.5
		var yaw := 0.10 * (1.0 if posmod(i, 2) == 0 else -1.0) + 0.04 * float(i)
		_put(Vector3(0, y, 0), yaw, func() -> void:
			limb(PackedVector3Array([Vector3(-half, 0.02, 0.11), Vector3(0, -0.02, 0.11), Vector3(half, 0.03, 0.11)]), PackedFloat32Array([0.036, 0.055, 0.034]), "mast", 6, 0.15)
			turned(Vector3(0, -0.07, 0.03), PackedVector2Array([Vector2(0.0, 0.13), Vector2(0.14, 0.13)]), 8, "rope", WOOD, 0.9)
			for s in cnt[i]:
				var x := (float(s) - float(cnt[i] - 1) * 0.5) * (ls[i] - 0.55) / maxf(float(cnt[i]) - 0.6, 1.0)
				if absf(x) < 0.05:
					x = 0.0
				_put(Vector3(x, -0.03, 0.17), rr(-0.08, 0.08), _shirt.bind(rr(0.54, 0.66))))
	# A stone to stand on, worn; a basket of pegs; a needle and thread in the post.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_eleven_shirts:830")
	_stone(on(0.75, 0.35, 0.10), Vector3(0.42, 0.24, 0.34), 0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_eleven_shirts:831")
	turned(on(-0.62, 0.55), PackedVector2Array([Vector2(0.0, 0.13), Vector2(0.10, 0.18), Vector2(0.20, 0.20)]), 10, "wicker", WOOD, 1.0, 1.0, false)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_eleven_shirts:832")
	for k in 14:
		plank(on(-0.62 + rr(-0.10, 0.10), 0.55 + rr(-0.10, 0.10), 0.12), on(-0.62 + rr(-0.13, 0.13), 0.55 + rr(-0.13, 0.13), rr(0.19, 0.25)), 0.02, 0.015, "wood")
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_eleven_shirts:834")
	plank(Vector3(0.10, 1.35, 0.05), Vector3(0.17, 1.35, 0.09), 0.006, 0.006, "ice", Vector3.UP, METAL)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_eleven_shirts:835")
	rope(Vector3(0.17, 1.35, 0.09), Vector3(0.14, 1.12, 0.09), 0.004, 0.02, "ropered", 3)


# ------------------------------------------------------------------ the counter of lost things

func _f_returned_things() -> void:
	var zzt := Time.get_ticks_usec()
	for k in 9:
		patch(rr(-4.2, 4.2), rr(-4.0, 2.6), rr(1.0, 2.2), rr(0.8, 1.7), "dirtysnow", 0.03, rr(0.9, 1.05), 13)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_returned_things:843")
	var at: Array[Vector2] = [Vector2(-1.35, -0.75), Vector2(1.30, -0.95), Vector2(-3.2, -1.9), Vector2(0.05, -2.75), Vector2(3.35, -2.2), Vector2(-1.7, -4.0), Vector2(2.1, -4.3)]
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_returned_things:844")
	for k in at.size():
		var h := rr(0.78, 1.25) if k < 2 else rr(0.9, 1.6)
		var o := on(at[k].x, at[k].y)
		var w := rr(0.62, 0.86)
		_of(GLASS, func() -> void:
			turned(o - Vector3(0, 0.1, 0), PackedVector2Array([Vector2(0.0, 0.62), Vector2(0.16, 0.40), Vector2(h * 0.5 + 0.1, rr(0.20, 0.27)), Vector2(h * 0.85 + 0.1, 0.34), Vector2(h + 0.12, 0.48)]), 9, "ice", GLASS, rr(0.9, 1.05)))
		var top := o + Vector3(0, h + 0.10, 0)
		_put(top, r() * TAU, func() -> void:
			mass(Vector3.ZERO, Vector3(w * 1.25, 0.20, w * 0.95), "stone", 0.10, 1.3, 0.0, 0.95, STONE)
			box(Vector3(0, 0.12, 0), Vector3(w * 1.55, 0.10, w * 1.05), Basis(Vector3.BACK, rr(-0.03, 0.03)), "stone", STONE, 1.4))
		_solid(o + Vector3(0, h * 0.5, 0), Vector3(w * 1.6, h + 0.4, w * 1.3))
		_put(top + Vector3(0, 0.175, 0), rr(-0.3, 0.3), _lost.bind(k, w))
	# Meltwater finding its way between them.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_returned_things:857")
	var run := PackedVector2Array([Vector2(-0.4, -4.6), Vector2(-0.9, -3.4), Vector2(-0.2, -1.9), Vector2(0.15, -0.8), Vector2(-0.35, 0.3), Vector2(-1.4, 1.5), Vector2(-1.7, 3.0)])
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_returned_things:858")
	for i in run.size() - 1:
		var a := run[i]
		var b := run[i + 1]
		var side := (b - a).orthogonal().normalized() * 0.13
		for t: Array in [[a - side, a + side, b + side], [a - side, b + side, b - side]]:
			for q: Vector2 in t:
				water.append(on(q.x, q.y, 0.055))


func _lost(k: int, w: float) -> void:
	var zzt := Time.get_ticks_usec()
	match k:
		0:                                            # a hat, red, and a kettle
			turned(Vector3(-0.28, 0, 0.12), PackedVector2Array([Vector2(0.0, 0.21), Vector2(0.02, 0.205), Vector2(0.03, 0.115), Vector2(0.15, 0.10), Vector2(0.17, 0.05)]), 12, "hatred", CLOTH)
			leaf(Vector3(-0.17, 0.05, 0.14), Vector3(0.4, 1.0, -0.3), 0.24, 0.05, Vector3.BACK, col("white", 0.1), col("white", 0.9), 0.3)
			turned(Vector3(0.32, 0, 0.0), PackedVector2Array([Vector2(0.0, 0.12), Vector2(0.07, 0.15), Vector2(0.15, 0.12), Vector2(0.18, 0.05), Vector2(0.21, 0.02)]), 10, "kettle", METAL)
			_of(METAL, func() -> void:
				limb(PackedVector3Array([Vector3(0.44, 0.07, 0), Vector3(0.52, 0.13, 0), Vector3(0.55, 0.19, 0)]), PackedFloat32Array([0.03, 0.02, 0.014]), "kettle", 5)
				limb(PackedVector3Array([Vector3(0.22, 0.15, 0), Vector3(0.24, 0.29, 0), Vector3(0.40, 0.29, 0), Vector3(0.42, 0.15, 0)]), PackedFloat32Array([0.01, 0.01, 0.01, 0.01]), "kettle", 4))
		1:                                            # a row of buttons, a spoon, a tin soldier, a horseshoe
			for q in 9:
				turned(Vector3(-0.42 + 0.085 * float(q), 0, 0.22), PackedVector2Array([Vector2(0.0, 0.026), Vector2(0.010, 0.024)]), 7, ["metal_yellow", "bone", "kettle", "hatred"][posmod(q * 3, 4)], METAL)
			plank(Vector3(-0.30, 0.012, 0.0), Vector3(-0.08, 0.012, 0.03), 0.016, 0.008, "ice", Vector3.UP, METAL)
			limb(PackedVector3Array([Vector3(0.10, 0.0, -0.08), Vector3(0.10, 0.09, -0.08), Vector3(0.10, 0.15, -0.08)]), PackedFloat32Array([0.018, 0.026, 0.014]), "hatred", 5)
			gem(Vector3(0.10, 0.175, -0.08), 0.02, 0.03, "ink", false)
			var hs := PackedVector3Array()
			var rs := PackedFloat32Array()
			for q in 8:
				var a := PI * 0.15 + PI * 1.7 * float(q) / 7.0
				hs.append(Vector3(0.36 + cos(a) * 0.075, 0.012, -0.05 + sin(a) * 0.085))
				rs.append(0.013)
			_of(METAL, func() -> void: limb(hs, rs, "metal_dark", 4))
		2:                                            # a ladder, the lower half of it
			for s: float in [-1.0, 1.0]:
				plank(Vector3(s * 0.19, 0.02, 0.45), Vector3(s * 0.17, 1.55 + 0.2 * s, -0.55), 0.06, 0.04, "driftwood")
			for q in 5:
				var t := 0.10 + 0.19 * float(q)
				plank(Vector3(-0.19, 0.02 + 1.5 * t, 0.45 - 1.0 * t), Vector3(0.19, 0.02 + 1.5 * t, 0.45 - 1.0 * t), 0.035, 0.03, "driftwood")
		3:                                            # a fiddle without strings, its bow beside it
			for z: float in [-0.10, 0.10]:
				turned(Vector3(-0.05 + z * 1.3, 0.0, 0.05), PackedVector2Array([Vector2(0.0, 0.115 - z * 0.12), Vector2(0.055, 0.115 - z * 0.12)]), 11, "fiddle", WOOD, 1.1, 0.85)
			box(Vector3(-0.05, 0.028, 0.05), Vector3(0.20, 0.05, 0.12), Basis.IDENTITY, "fiddle")
			plank(Vector3(0.08, 0.05, 0.05), Vector3(0.40, 0.07, 0.05), 0.032, 0.025, "ink")
			gem(Vector3(0.43, 0.075, 0.05), 0.03, 0.04, "fiddle", false, WOOD)
			plank(Vector3(-0.32, 0.01, -0.20), Vector3(0.38, 0.015, -0.14), 0.012, 0.012, "wood")
		4:                                            # one snowshoe
			var pts := PackedVector3Array()
			var rs := PackedFloat32Array()
			for q in 15:
				var a := TAU * float(q) / 14.0
				pts.append(Vector3(cos(a) * 0.42 - 0.05 * cos(a * 2.0), 0.03, sin(a) * 0.17))
				rs.append(0.016)
			limb(pts, rs, "wood", 5)
			for q in 9:
				var x := -0.32 + 0.08 * float(q)
				rope(Vector3(x, 0.03, -0.14), Vector3(x + 0.07, 0.03, 0.14), 0.005, 0.0, "leather", 1)
				rope(Vector3(x + 0.07, 0.03, -0.14), Vector3(x, 0.03, 0.14), 0.005, 0.0, "leather", 1)
		5:                                            # a boot, and a cart's wheel leaning
			_boot(Vector3(-0.30, 0, 0.1), 0.4, "leather", 1.0)
			var rim := PackedVector3Array()
			var rr2 := PackedFloat32Array()
			for q in 17:
				var a := TAU * float(q) / 16.0
				rim.append(Vector3(0.25 + sin(a) * 0.09, 0.42 + cos(a) * 0.40, -0.05 + sin(a) * 0.40))
				rr2.append(0.032)
			limb(rim, rr2, "driftwood", 5)
			for q in 7:
				var a := TAU * float(q) / 7.0
				plank(Vector3(0.25, 0.42, -0.05), Vector3(0.25 + sin(a) * 0.09, 0.42 + cos(a) * 0.40, -0.05 + sin(a) * 0.40), 0.04, 0.03, "driftwood")
		_:                                            # an ice axe, a mug, a book frozen open
			plank(Vector3(-0.45, 0.02, 0.15), Vector3(0.30, 0.02, 0.02), 0.035, 0.03, "wood")
			plank(Vector3(0.24, 0.03, -0.14), Vector3(0.33, 0.03, 0.20), 0.03, 0.02, "metal_dark", Vector3.UP, METAL)
			for s: float in [-1.0, 1.0]:
				box(Vector3(s * 0.085, 0.03, -0.22), Vector3(0.17, 0.035, 0.23), Basis(Vector3.BACK, s * 0.16), "bone", CLOTH)
			turned(Vector3(0.42, 0, 0.24), PackedVector2Array([Vector2(0.0, 0.05), Vector2(0.11, 0.055)]), 9, "kettle", METAL)


func _boot(o: Vector3, yaw: float, role: String, k: float) -> void:
	var zzt := Time.get_ticks_usec()
	_put(o, yaw, func() -> void:
		limb(PackedVector3Array([Vector3(0, 0.05 * k, 0.17 * k), Vector3(0, 0.07 * k, 0.05 * k), Vector3(0, 0.10 * k, -0.03 * k)]), PackedFloat32Array([0.040 * k, 0.055 * k, 0.062 * k]), role, 7)
		turned(Vector3(0, 0.06 * k, -0.03 * k), PackedVector2Array([Vector2(0.0, 0.058 * k), Vector2(0.14 * k, 0.062 * k), Vector2(0.27 * k, 0.078 * k), Vector2(0.275 * k, 0.060 * k)]), 8, role, CLOTH, 1.0, 1.0)
		box(Vector3(0, 0.015 * k, 0.06 * k), Vector3(0.095 * k, 0.03 * k, 0.29 * k), Basis.IDENTITY, "ink", WOOD))


# ------------------------------------------------------------------ the bay of glass balls

func _f_glass_shore() -> void:
	var zzt := Time.get_ticks_usec()
	still_water(0.0, -4.3, 5.6, 3.9, 0.05)
	# A crescent of shingle, high at the back.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_glass_shore:946")
	for k in 150:
		var a := PI * (0.04 + 0.92 * r())
		var d := rr(0.80, 1.30)
		var o := on(cos(a) * 5.4 * d, -4.3 + sin(a) * 3.9 * d, 0.02)
		mass(o, Vector3(rr(0.10, 0.26), rr(0.05, 0.12), rr(0.09, 0.22)), "pebble", 0.2, rr(0.85, 1.1), 0.0, 0.95, STONE, -0.35)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_glass_shore:951")
	patch(0.0, -0.6, 5.8, 1.9, "pebble", 0.02, 0.8, 20)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_glass_shore:952")
	for k in 6:
		var a := PI * (1.02 + 0.96 * float(k) / 5.0)
		tufts(cos(a) * 5.9, -4.3 + sin(a) * 4.1, 0.55, 12, 1.0, 0.05, "reed", "bean", 0.2)
	# The drift: thick at the top of the beach, thinning into the water, where they knock together.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_glass_shore:956")
	var hues: Array[String] = ["glass_green", "glass_green", "glass_blue", "glass_amber", "glass_clear", "glass_blue", "glass_green"]
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_glass_shore:957")
	for k in 330:
		var u := r()
		var a := PI * (0.06 + 0.88 * r())
		var d := 1.02 + 0.30 * u * u - 0.62 * pow(r(), 2.2)
		var x := cos(a) * 5.4 * d
		var z := -4.3 + sin(a) * 3.9 * d
		if absf(x) < 0.75 and z > -1.9:                  # the way down to the water
			continue
		var rad := lerpf(0.055, 0.165, pow(r(), 2.0))
		var afloat := d < 0.97
		var o := Vector3(x, gy(0.0, -4.3) + 0.05 + rad * 0.35, z) if afloat else on(x, z, rad * 0.85 + (0.16 * r() if d > 1.08 else 0.0))
		_bubble(o, rad, hues[int(r() * 6.99)], afloat)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_glass_shore:969")
	_bubble(on(-1.15, -0.55, 0.20), 0.24, "glass_blue", false)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_glass_shore:970")
	for k in 7:                                       # one that still has its net
		var a := TAU * float(k) / 7.0
		var pts := PackedVector3Array()
		var rs := PackedFloat32Array()
		for q in 7:
			var th := PI * float(q) / 6.0
			pts.append(on(-1.15, -0.55, 0.20) + Vector3(sin(th) * cos(a + th * 0.5), cos(th), sin(th) * sin(a + th * 0.5)) * 0.25)
			rs.append(0.007)
		limb(pts, rs, "net", 3)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_glass_shore:979")
	ride = Vector4(0.035, 2.9, 0.0, 0.0)


func _bubble(o: Vector3, rad: float, role: String, afloat: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var kind := GLASS + (RIDES if afloat else 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _bubble:984")
	if afloat:
		var y0 := pin_y
		pin = Vector2(o.x, o.z)
		pin_y = o.y + rad + 1.0
		_of(kind, func() -> void: ball(o, rad, 4, role, kind))
		pin = Vector2.INF
		pin_y = y0
	else:
		_of(kind, func() -> void: ball(o, rad, 4 if rad < 0.12 else 6, role, kind))


# ------------------------------------------------------------------ the trees that beat like a heart

func _f_lamp_trees() -> void:
	var zzt := Time.get_ticks_usec()
	patch(0.0, -2.4, 8.3, 6.2, "mud", 0.02, 1.25, 34)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_lamp_trees:999")
	still_water(0.0, -2.6, 7.4, 5.2, 0.07, 34)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_lamp_trees:1000")
	var at: Array[Vector3] = [Vector3(-3.3, 0, -2.4), Vector3(3.1, 0, -3.1), Vector3(-0.2, 0, -6.0)]
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_lamp_trees:1001")
	for k in 3:
		var o := on(at[k].x, at[k].z)
		var h := rr(2.0, 2.5)
		var kk := rr(0.92, 1.12)
		_put(o, r() * TAU, func() -> void:
			# It stands on its roots, arched like fingers, clear of the water.
			for q in 11:
				var a := TAU * (float(q) + rr(-0.3, 0.3)) / 11.0
				var u := Vector3(cos(a), 0, sin(a))
				var reach := rr(1.1, 2.3) * kk
				var y0 := h * rr(0.55, 1.0)
				limb(PackedVector3Array([Vector3(u.x * 0.10, y0, u.z * 0.10), u * reach * 0.45 + Vector3(0, y0 * 0.88, 0), u * reach * 0.82 + Vector3(0, y0 * 0.48, 0), u * reach - Vector3(0, 0.12, 0)]), PackedFloat32Array([0.10, 0.075, 0.060, 0.050]), "mangrove", 5, 0.3, 0.25)
				if posmod(q, 3) == 0:
					_solid(u * reach * 0.75 + Vector3(0, 0.6, 0), Vector3(0.18, 1.2, 0.18))
			_solid(Vector3(0, h * 0.7, 0), Vector3(0.7, h * 1.4, 0.7))
			limb(PackedVector3Array([Vector3(0, h * 0.72, 0), Vector3(0.12, h + 0.9, 0.05), Vector3(-0.08, h + 1.9, -0.06), Vector3(0.10, h + 2.9, 0.0)]), PackedFloat32Array([0.23, 0.20, 0.15, 0.09]), "mangrove", 8, 0.25, 0.3)
			for q in 7:
				var a := TAU * float(q) / 7.0 + 0.4
				var u := Vector3(cos(a), 0, sin(a))
				var y1 := h + rr(0.8, 1.6)
				var e := u * rr(1.4, 2.1) * kk + Vector3(0, y1 + rr(0.7, 1.3), 0)
				bough(Vector3(0.05, y1, 0), e, 0.085, 0.03, "mangrove", 5, 0.08)
				crown(e, Vector3(rr(0.85, 1.15), rr(0.50, 0.68), rr(0.85, 1.15)) * kk, "mangroveleaf", 15.0, 0.20, 0.1, 0.42, 0.4)
				_flies(e, Vector3(1.05, 0.62, 1.05) * kk, 15)
			crown(Vector3(0.05, h + 3.1, 0), Vector3(1.25, 0.72, 1.25) * kk, "mangroveleaf", 15.0, 0.20, 0.1, 0.42, 0.4)
			_flies(Vector3(0.05, h + 3.1, 0), Vector3(1.3, 0.76, 1.3) * kk, 24))
		lights.append({"at": o + Vector3(0, h + 1.5, 0), "color": lamp_shade("lamp_green"), "energy": 1.5, "range": 7.5, "beat": true})
	# Shoots of the next hundred years, coming up through the water; the boatmen's pole, worn where hands go.
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_lamp_trees:1029")
	for k in 26:
		var a := r() * TAU
		var d := rr(2.0, 6.4)
		var o := on(cos(a) * d, -2.6 + sin(a) * d * 0.7, 0.0)
		limb(PackedVector3Array([o, o + Vector3(rr(-0.04, 0.04), rr(0.25, 0.55), rr(-0.04, 0.04))]), PackedFloat32Array([0.018, 0.010]), "mangrove", 4)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_lamp_trees:1034")
	limb(PackedVector3Array([on(1.25, 2.6, -0.3), on(1.30, 2.6, 1.3), on(1.40, 2.55, 2.75)]), PackedFloat32Array([0.045, 0.036, 0.040]), "driftwood", 6)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_lamp_trees:1035")
	rope(on(1.31, 2.6, 0.95), on(1.33, 2.6, 1.10), 0.055, 0.0, "rope", 1)
	zzt = LoadTrace.zz(zzt, "scenic_forms.gd _f_lamp_trees:1036")
	lamp = Vector4(1.0, 1.0, 0.0, 0.0)


func _flies(ce: Vector3, rad: Vector3, count: int) -> void:
	var zzt := Time.get_ticks_usec()
	for k in count:
		var u := Vector3(rr(-1, 1), rr(-0.9, 1), rr(-1, 1)).normalized()
		_of(LAMP, func() -> void: gem(ce + Vector3(u.x * rad.x, u.y * rad.y, u.z * rad.z) * rr(0.92, 1.10), 0.026, 0.026, "firefly", false, LAMP))
