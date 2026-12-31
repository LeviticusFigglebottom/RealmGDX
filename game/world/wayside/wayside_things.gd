class_name WaysideThings
extends RefCounted
## The things of a scene by the road: what its words name and its people sit on, work at and stand round (WaysideLife sets them down with the
## people). They are carved as PoiFine carves, in real measures and the land's own shades, one mesh a scene, each thing on the ground
## where it stands, so that none hangs over a slope. A plan is pure numbers (tests and the headless game read it); a body is made on a worker.
##   plan(sc, out, seed)      [{what, at (Vector2, metres from the scene's middle, world axes), yaw, more, r}], the same for one scene each time
##   spots(sc, out, seed)     where its people are: [{off, yaw}], one a head of its cast
##   make(style, plan, seed)  worker: {mesh, far, faces}
## `out`: the way from the road to the scene (unit). What a kind must show is NAMES (test_wayside_things holds the words to it).

const SEAT_M := 0.435                         # the top of what one sits on (NpcAssembler: a bench of 7 voxels)

## What the words of a kind promise -> the things that keep it. A kind at a vignette (its cart, its well, its fold stand there already) has only seats.
const NAMES := {
	"camp": ["ring", "leanto", "pack"], "traveller_rest": ["pack"], "woodcutters": ["trunk", "cordwood", "block"], "charcoal": ["clamp", "cordwood"],
	"field_work": ["ridge"], "washing": ["tub", "line"], "shepherd": ["hurdle"], "children": ["hoop"],
}


const Sod := preload("res://world/pois/bodies/poi_sod.gd")
const Traces := preload("res://world/wayside/wayside_traces.gd")


## The key of NAMES (and Traces.NAMES) a scene goes by.
static func kind_of(sc: Dictionary) -> String:
	return String(sc["kind"]) if String(sc["kind"]) != "trace" else "trace:" + String(sc["trace_kind"])


static func names_of(kind: String) -> Array:
	return NAMES.get(kind, Traces.NAMES.get(kind, []))


# ------------------------------------------------------------------ the plan

## (x along the road, z away from it) -> world axes.
static func _turned(p: Vector2, out: Vector2) -> Vector2:
	return Vector2(out.y, -out.x) * p.x + out * p.y


## The yaw whose +z looks along `d`.
static func _yaw(d: Vector2) -> float:
	return atan2(d.x, d.y)


static func _key(sc: Dictionary, seed_v: int) -> int:
	return hash([String(sc["id"]), seed_v]) & 0xFFFFFF


static func spots(sc: Dictionary, out: Vector2, seed_v: int) -> Array:
	var cast: Array = sc["cast"]
	var got: Array = []
	var kind := String(sc["kind"])
	for i in cast.size():
		var c: Dictionary = cast[i]
		var off: Vector2 = c["off"]
		var yaw := float(c["yaw"])
		if String(sc["vtype"]) == "":
			var at := Vector2.INF
			var look := Vector2.ZERO
			var s := -1.0 if i % 2 == 0 else 1.0
			match kind:
				"camp":                                           # round the fire, its back side left open to the lean-to
					var a := lerpf(-0.25, PI + 0.25, (float(i) + 0.5) / float(cast.size())) + 0.12 * sin(float(_key(sc, seed_v) % 97))
					at = Vector2(cos(a), -sin(a) * 0.9 + 0.1) * 1.55
				"traveller_rest":
					at = Vector2(s * 0.75, 0.3)
					look = at + Vector2(-s * 0.25, -1.0)          # to the road, half to the other
				"woodcutters":
					at = [Vector2(-1.3, 0.95), Vector2(0.9, 0.95), Vector2(2.9, -1.6)][i % 3]
					look = [Vector2(-1.3, 0.0), Vector2(0.9, 0.0), Vector2(3.4, -0.4)][i % 3]
				"charcoal":
					at = [Vector2(-0.5, -2.15), Vector2(2.5, -1.2)][i % 2]
				"field_work":
					at = Vector2(-1.8 + 1.25 * float(i), -1.0 + 0.8 * float(i % 2))
					look = at + Vector2(0.0, 1.0)
				"washing":
					at = [Vector2(-0.95, 0.0), Vector2(0.95, 0.15), Vector2(1.6, 1.2)][i % 3]
					look = [Vector2.ZERO, Vector2.ZERO, Vector2(1.2, 2.4)][i % 3]
				"shepherd":
					at = Vector2(-0.6 + 1.7 * float(i), -0.15)
					look = at + Vector2(0.1, 1.0)
			if not at.is_finite():
				var two: Array = Traces.spot(kind, i)
				if not two.is_empty():
					at = two[0]
					look = two[1]
			if at.is_finite():
				off = _turned(at, out)
				yaw = _yaw(_turned(look - at, out))
		got.append({"off": off, "yaw": yaw})
	return got


static func plan(sc: Dictionary, out: Vector2, seed_v: int) -> Array:
	var kind := String(sc["kind"])
	var key := _key(sc, seed_v)
	var some := func(n: int, lo: float, hi: float) -> float: return RealmRng.draw_float_range(seed_v, key, RealmRng.STREAM_TRV_ENCOUNTER, 0, n, lo, hi)
	var l: Array = []
	var cast: Array = sc["cast"]
	var at := spots(sc, out, seed_v)
	for i in cast.size():                                         # what they sit on
		if String((cast[i] as Dictionary)["pose"]).begins_with("sit"):
			var yaw := float(at[i]["yaw"])
			l.append({"what": "stone" if (key + i) % 3 == 0 else "log", "at": (at[i]["off"] as Vector2) - Vector2(sin(yaw), cos(yaw)) * 0.15, "yaw": yaw,
				"more": {"l": some.call(20 + i, 0.75, 1.15)}, "r": 0.0, "seat": i})
	if String(sc["vtype"]) != "":
		return l
	var put := func(what: String, p: Vector2, look: Vector2, r: float, more := {}) -> void:
		l.append({"what": what, "at": _turned(p, out), "yaw": _yaw(_turned(look, out)), "more": more, "r": r})
	var s := -1.0 if key % 7 < 4 else 1.0
	var road := Vector2(0, -1)
	match kind:
		"camp":
			put.call("ring", Vector2.ZERO, road, 0.62, {"lit": bool(sc["fire"])})
			if key % 3 != 0:
				put.call("kettle", Vector2.ZERO, Vector2(s, 0.4), 0.0)
			put.call("leanto", Vector2(-s * 0.35, 3.25), road, 1.3, {"w": some.call(2, 2.1, 2.7)})
			put.call("pack", Vector2(s * 1.7, 2.35), Vector2(-s, -1), 0.3)
			put.call("pack", Vector2(s * 2.15, 1.75), Vector2(-s, -0.3), 0.3, {"small": true})
			put.call("sticks", Vector2(-s * 1.95, 1.65), Vector2(s, 0.5), 0.45)
			if key % 2 == 0:
				put.call("staves", Vector2(s * 1.15, 2.9), Vector2(s, -0.2), 0.2)
		"traveller_rest":
			put.call("pack", Vector2(-0.1, 0.75), Vector2(-0.4, -1), 0.3)
			put.call("staves", Vector2(s * 1.7, 0.9), Vector2(-s, -0.4), 0.2)
			if cast.is_empty() or not String((cast[0] as Dictionary)["pose"]).begins_with("sit"):
				put.call("log", Vector2(s * 0.1, 1.55), road, 0.5, {"l": 1.9})
		"woodcutters":
			put.call("trunk", Vector2(-0.2, 0.0), Vector2(0.05, 1.0), 0.0, {"l": some.call(3, 4.2, 5.2)})
			put.call("block", Vector2(3.4, -0.5), road, 0.35)
			put.call("cordwood", Vector2(0.3, 2.9), road, 1.1, {"w": some.call(4, 1.9, 2.5)})
			put.call("stump", Vector2(-3.7, 1.6), road, 0.4)
			put.call("brush", Vector2(-2.6, 3.0), Vector2(1, 0.3), 0.8)
		"charcoal":
			put.call("clamp", Vector2.ZERO, road, 1.45)
			put.call("cordwood", Vector2(-s * 2.9, 1.1), Vector2(s, -0.3), 0.9, {"w": 1.7})
			put.call("basket", Vector2(s * 1.9, 1.25), road, 0.35, {"r": 0.32, "h": 0.42, "full": true})
			put.call("spade", Vector2(s * 1.95, 0.55), Vector2(-s, 0), 0.1)
		"field_work":
			if not bool(sc.get("tilled", false)):                   # the field has furrows of its own
				for q in 5:
					put.call("ridge", Vector2(-2.4 + 1.25 * float(q), 1.6), road, 0.0, {"l": 4.2, "row": q})
			put.call("basket", Vector2(s * 3.5, -0.6), road, 0.3, {"r": 0.27, "h": 0.36, "full": true})
		"washing":
			put.call("tub", Vector2(0, 0.05), road, 0.42)
			put.call("line", Vector2(0.2, 2.45), road, 0.0, {"w": 3.6})
			put.call("basket", Vector2(-1.75, 1.0), road, 0.3, {"r": 0.30, "h": 0.32})
		"shepherd":
			var n := 6
			for q in n:                                              # half a ring of hurdles, open to the wood
				var a := PI * (0.12 + 0.76 * float(q) / float(n - 1)) + PI
				var p := Vector2(cos(a) * 3.0, sin(a) * 1.9 + 2.75)
				put.call("hurdle", p, Vector2(cos(a) * 1.9, sin(a) * 3.0), 0.0, {"w": 1.45, "h": 1.0})
			put.call("trough", Vector2(0.4, 2.5), Vector2(0.2, 1), 0.5)
		"children":
			put.call("hoop", Vector2(s * 0.5, 0.35), Vector2(1, 0.4), 0.1, {"r": 0.36})
			put.call("dam", Vector2(-s * 0.6, 0.1), road, 0.3)
		_:
			Traces.plan(kind_of(sc), put, some, key)
	return l


## Where the flock of a fold stands: [{off, yaw, clip}], most of it between the hurdles, one that found better grass before them.
static func flock(sc: Dictionary, out: Vector2, seed_v: int) -> Array:
	if String(sc["kind"]) != "shepherd" or String(sc["vtype"]) != "":
		return []
	var key := _key(sc, seed_v)
	var got: Array = []
	for q: Vector3 in [Vector3(-1.75, 2.1, 0.4), Vector3(-0.75, 3.1, 2.2), Vector3(1.55, 1.75, -0.7), Vector3(-0.3, 1.55, 1.1), Vector3(3.6, 0.4, 2.7)].slice(0, 4 + key % 2):
		got.append({"off": _turned(Vector2(q.x, q.y), out), "yaw": q.z + float(key % 63) * 0.1, "clip": "stand" if got.size() == key % 4 else "graze"})
	return got


# ------------------------------------------------------------------ the bodies

## What lies along the ground lies along its slope; the rest stands upright, its foot at the lowest of what is under it. Half its length and depth.
const LIES := {"trunk": Vector2(2.2, 0.2), "log": Vector2(0.45, 0.2), "cordwood": Vector2(0.9, 0.4), "ridge": Vector2(0.2, 2.0), "sticks": Vector2(0.4, 0.2),
	"brush": Vector2(0.7, 0.5), "hoop": Vector2(0.3, 0.3), "trough": Vector2(0.6, 0.2), "hurdle": Vector2(0.7, 0.05)}
const STANDS := {"leanto": Vector2(1.1, 0.7), "clamp": Vector2(1.0, 1.0), "ring": Vector2(0.5, 0.5), "kettle": Vector2(0.5, 0.5), "line": Vector2(1.7, 0.05), "tub": Vector2(0.4, 0.4)}
const LEAN_MOST := 0.45                       # radians


## Main thread. `ground(x, z)`: metres over the scene's middle at an offset from it. A place a thing, in the plan's order.
static func set_on(things: Array, ground: Callable) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for th: Dictionary in things:
		var at: Vector2 = th["at"]
		var what := String(th["what"])
		var turn := Basis(Vector3.UP, float(th["yaw"]))
		var h := func(x: float, z: float) -> float:
			var p := turn * Vector3(x, 0, z)
			return float(ground.call(at.x + p.x, at.y + p.z))
		var y := float(h.call(0.0, 0.0))
		var lies := LIES.has(what) or Traces.LIES.has(what)
		var e: Vector2 = LIES.get(what, STANDS.get(what, Traces.LIES.get(what, Traces.STANDS.get(what, Vector2.ZERO))))
		if bool((th["more"] as Dictionary).get("flat", false)):      # a wheel that lies
			turn = turn * Basis(Vector3.RIGHT, PI * 0.5)
		if e != Vector2.ZERO:
			var x0 := float(h.call(-e.x, 0.0))
			var x1 := float(h.call(e.x, 0.0))
			var z0 := float(h.call(0.0, -e.y))
			var z1 := float(h.call(0.0, e.y))
			if lies:
				var roll := clampf(atan2(x1 - x0, 2.0 * e.x), -LEAN_MOST, LEAN_MOST)
				var pitch := clampf(atan2(z1 - z0, 2.0 * e.y), -LEAN_MOST, LEAN_MOST) if what != "hurdle" else 0.0
				turn = turn * Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, -pitch)
				y = minf(y, (x0 + x1) * 0.5)
			else:
				y = minf(y, minf(minf(x0, x1), minf(z0, z1)))
		out.append(Transform3D(turn, Vector3(at.x, y, at.y)))
	return out


## Worker. `places`: set_on's.
static func make(style: Dictionary, things: Array, places: Array[Transform3D], seed_v: int, visuals: bool) -> Dictionary:
	var c := PoiCanvas.new(style, Vector2(0.5, 0.5), 0.5, 0.5, seed_v & 0xFFFF, "intact", "low")
	PoiGem.open(c)
	for i in things.size():
		var th: Dictionary = things[i]
		var what := String(th["what"])
		var more: Dictionary = (th["more"] as Dictionary).duplicate()
		var draw := Callable()
		match what:
			"ring": draw = _ring
			"kettle": draw = _kettle
			"log": draw = _log
			"stone": draw = _stone
			"pack": draw = _pack
			"leanto": draw = _leanto
			"sticks": draw = _sticks
			"staves": draw = _staves
			"trunk": draw = _trunk
			"block": draw = _block
			"cordwood": draw = _cordwood
			"stump": draw = _stump
			"brush": draw = _brush
			"clamp": draw = _clamp
			"ridge": draw = _ridge
			"tub": draw = _tub
			"line": draw = _line
			"trough": draw = _trough
			"hoop": draw = _hoop
			"dam": draw = _dam
			_: draw = Traces.draw_of(what)
		if draw.is_valid():
			more["draw"] = draw
			more["stops"] = stops(what, more)
		PoiFine.put(c, what, places[i].origin, places[i].basis, more)
	var cut := PoiGem.lay(c, c.vol.get_data(), visuals)
	var out := {"mesh": null, "far": null, "faces": cut.get("faces", PackedVector3Array())}
	if visuals and not cut.is_empty():
		out["mesh"] = Sod.onto(null, cut["near"])
		out["far"] = Sod.onto(null, cut["far"])
	return out


## A lump of stone or turf with its foot in the ground.
static func _lump(f: PoiFine, at: Vector3, r: Vector3, role: String, tone := 1.0, sides := 8, rough := 0.16) -> void:
	var k := f.key + int(at.x * 91.0) + int(at.z * 57.0)
	var ring := func(v: float, a: float) -> Vector3:
		var u := lerpf(-0.35, PI * 0.5, v)
		var n := 1.0 + rough * (VoxelVolume.value_noise(cos(a) * 1.7 + 9.0, sin(a) * 1.7 + v * 2.3, k) * 2.0 - 1.0)
		return at + Vector3(cos(a) * cos(u) * r.x * n, sin(u) * r.y * n, sin(a) * cos(u) * r.z * n)
	f.skin(3 if f.coarse else 5, sides, role, ring, func(v: float, _a: float) -> float: return tone * lerpf(0.72, 1.06, v))


static func _ring(f: PoiFine, more: Dictionary) -> void:
	var n := 10
	for q in n:
		var a := TAU * (float(q) + f.rr(-0.15, 0.15)) / float(n)
		var r := f.rr(0.11, 0.17)
		_lump(f, Vector3(cos(a) * 0.55, 0.02, sin(a) * 0.55), Vector3(r, r * f.rr(0.75, 1.1), r * 0.85), "rubble", f.rr(0.75, 1.05), 7)
	f.lathe(PackedVector2Array([Vector2(0.50, 0.0), Vector2(0.36, 0.045), Vector2(0.0, 0.07)]), 12, "ash", 0.85)
	if f.coarse:
		return
	for q in 7:                                                     # what is burnt, and what is burning
		var a := TAU * float(q) / 7.0 + f.rr(-0.2, 0.2)
		var foot := Vector3(cos(a), 0, sin(a)) * f.rr(0.28, 0.42) + Vector3(0, 0.05, 0)
		var tip := Vector3(cos(a + 2.6), 0, sin(a + 2.6)) * f.rr(0.02, 0.12) + Vector3(0, f.rr(0.20, 0.34), 0)
		var mid := foot.lerp(tip, 0.45)
		f.pole(foot, mid, 0.034, 0.030, "bark", 0.9, 6)
		f.pole(mid, tip, 0.031, 0.020, "ember" if bool(more.get("lit", false)) and q % 2 == 0 else "char", 1.0, 6)


static func _kettle(f: PoiFine, _more: Dictionary) -> void:
	var top := Vector3(0, 1.28, 0)
	for q in 3:
		var a := TAU * float(q) / 3.0 + 0.4
		f.pole(Vector3(cos(a) * 0.74, -0.06, sin(a) * 0.74), top + Vector3(cos(a), 0.4, sin(a)) * -0.10 + Vector3(0, 0.14, 0), 0.024, 0.018, "timber", 1.0, 6)
	f.lathe(PackedVector2Array([Vector2(0.045, 1.21), Vector2(0.052, 1.25), Vector2(0.045, 1.29)]), 8, "rope")
	f.pole(top - Vector3(0, 0.02, 0), Vector3(0, 0.83, 0), 0.007, 0.007, PoiCanvas.METAL, 1.1, 4)
	f.lathe(PackedVector2Array([Vector2(0.0, 0.42), Vector2(0.10, 0.43), Vector2(0.165, 0.50), Vector2(0.18, 0.58), Vector2(0.155, 0.66), Vector2(0.17, 0.69), Vector2(0.15, 0.685), Vector2(0.14, 0.64), Vector2(0.0, 0.63)]), 16, PoiCanvas.METAL, 0.8)
	for q in 8:                                                     # its bail
		var a0 := PI * float(q) / 8.0
		var a1 := PI * float(q + 1) / 8.0
		f.pole(Vector3(cos(a0) * 0.16, 0.67 + sin(a0) * 0.165, 0), Vector3(cos(a1) * 0.16, 0.67 + sin(a1) * 0.165, 0), 0.006, 0.006, PoiCanvas.METAL, 1.1, 4)


## A length of trunk lying along x, its bark on, its ends sawn: sat on, its top flat and worn.
static func _log(f: PoiFine, more: Dictionary) -> void:
	var l := float(more.get("l", 1.0))
	_bole(f, Vector3(-l * 0.5, SEAT_M - 0.225, 0), Vector3(l * 0.5, SEAT_M - 0.225, 0), 0.235, 0.215, true)


## A trunk from p to q with bark in ridges and rings at its ends. `worn`: flat on top.
static func _bole(f: PoiFine, p: Vector3, q: Vector3, r0: float, r1: float, worn := false, sides := 12) -> void:
	var y := (q - p).normalized()
	var up := Vector3.UP if absf(y.y) < 0.8 else Vector3.RIGHT
	var x := y.cross(up).normalized()
	var z := x.cross(y).normalized()                              # up, for a lying one
	var rows := 3 if f.coarse else clampi(int(p.distance_to(q) / 0.35), 3, 12)
	var n := maxi(sides / 2, 5) if f.coarse else sides
	var k := f.key + int(p.x * 31.0) + int(p.y * 77.0)
	var ring := func(v: float, a: float) -> Vector3:
		var r := lerpf(r0, r1, v) * (1.0 + 0.07 * (VoxelVolume.value_noise(cos(a) * 2.4 + 5.0, sin(a) * 2.4 + v * 3.0, k) * 2.0 - 1.0))
		var h := sin(a) * r
		return p.lerp(q, v) + x * cos(a) * r + z * (minf(h, r0 * 0.93) if worn else h)
	f.skin(rows, n, "bark", ring, func(v: float, a: float) -> float:
		return (0.78 + 0.34 * VoxelVolume.value_noise(a * 4.2 + 3.0, v * 7.0, k + 3)) * (1.25 if worn and sin(a) > 0.93 else 1.0))
	for e: Array in [[p, -1.0, r0], [q, 1.0, r1]]:                  # sawn: rings
		var at: Vector3 = e[0]
		var r: float = e[2]
		var side: float = e[1]
		var b := Basis(x, y * side, x.cross(y * side))
		var prof := PackedVector2Array([Vector2(r * 0.99, 0.0), Vector2(r * 0.86, 0.006), Vector2(r * 0.45, 0.009), Vector2(0.0, 0.011)])
		f.lathe(prof, n, "deadwood", 1.15, 1.0, Transform3D(b, at), func(_u: float, v: float) -> float: return [0.62, 1.05, 0.86, 1.05][clampi(int(v * 3.01), 0, 3)])


static func _stone(f: PoiFine, more: Dictionary) -> void:
	var l := float(more.get("l", 1.0)) * 0.42
	var k := f.key
	var ring := func(v: float, a: float) -> Vector3:                # flat on top, where he sits
		var n := 1.0 + 0.14 * (VoxelVolume.value_noise(cos(a) * 1.6 + 7.0, sin(a) * 1.6 + v, k) * 2.0 - 1.0)
		var w: float = [1.06, 1.08, 1.0, 0.86, 0.55, 0.0][clampi(int(roundf(v * 5.0)), 0, 5)]
		var h: float = [-0.15, 0.08, 0.27, 0.40, 0.43, 0.435][clampi(int(roundf(v * 5.0)), 0, 5)]
		return Vector3(cos(a) * l * w * n, h, sin(a) * 0.30 * w * n)
	f.skin(5, 7 if f.coarse else 14, "rubble", ring, func(v: float, a: float) -> float: return lerpf(0.68, 1.08, v) * (0.92 + 0.16 * f.c.h(k, int(a * 2.0), 5)))
	if not f.coarse:
		_lump(f, Vector3(l * 0.7, 0.0, 0.22), Vector3(0.14, 0.09, 0.11), "moss", 0.9, 7)


## A traveller's pack: a sack of canvas bound with cord, a blanket rolled on top, a cup hung at its side.
static func _pack(f: PoiFine, more: Dictionary) -> void:
	var g := 0.74 if bool(more.get("small", false)) else 1.0
	var k := f.key
	var ring := func(v: float, a: float) -> Vector3:
		var w := pow(maxf(sin(PI * lerpf(0.13, 0.97, v)), 0.0), 0.42)
		var fold := 1.0 + 0.05 * sin(a * 5.0 + float(k % 7)) * v
		return Vector3(cos(a) * 0.245 * w * fold, 0.56 * v - 0.02, sin(a) * 0.17 * w * fold + 0.03 * v) * g
	f.skin(4 if f.coarse else 8, 8 if f.coarse else 14, "canvas" if k % 2 == 0 else "hide", ring, func(v: float, a: float) -> float:
		return lerpf(0.72, 1.0, v) * (0.9 + 0.14 * sin(a * 5.0 + float(k % 7))))
	var roll := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.30, 0.60, 0.02) * g)
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.095, 0.0), Vector2(0.10, 0.06), Vector2(0.10, 0.54), Vector2(0.095, 0.60), Vector2(0.0, 0.60)]) , 12, "cloth", 1.0, 1.0, roll.scaled_local(Vector3.ONE * g))
	if f.coarse:
		return
	for x: float in [-0.14, 0.14]:                                   # straps over roll and sack
		var was := Vector3.ZERO
		for q in 9:
			var a := lerpf(-0.55, PI + 0.35, float(q) / 8.0)
			var at := Vector3(x, 0.40 + sin(a) * 0.315, 0.02 + cos(a) * 0.192) * g
			if q > 0:
				f.pole(was, at, 0.011, 0.011, "rope", 0.85, 4)
			was = at
	f.lathe(PackedVector2Array([Vector2(0.035, 0.20), Vector2(0.045, 0.29), Vector2(0.039, 0.285), Vector2(0.0, 0.215)]), 9, "timber", 1.1, 1.0, Transform3D(Basis(Vector3.BACK, 0.2), Vector3(0.24, 0.02, 0.12) * g))


## Two forked posts, a ridge, rafters to the ground behind, canvas over them pegged down, a bed of bracken and a blanket under it. Open to +z.
static func _leanto(f: PoiFine, more: Dictionary) -> void:
	var w := float(more.get("w", 2.4))
	var hi := 1.62
	var front := 0.62
	var back := -0.78
	for s: float in [-1.0, 1.0]:
		var foot := Vector3(s * w * 0.5, -0.35, front + 0.05)
		var fork := Vector3(s * (w * 0.5 - 0.04), hi - 0.05, front)
		f.pole(foot, fork, 0.045, 0.036, "timber", 1.0, 7)
		f.pole(fork - Vector3(0, 0.06, 0), fork + Vector3(s * 0.07, 0.17, 0.05), 0.026, 0.016, "timber", 0.95, 5)
		f.pole(fork - Vector3(0, 0.06, 0), fork + Vector3(-s * 0.03, 0.17, -0.07), 0.026, 0.016, "timber", 0.95, 5)
	f.pole(Vector3(-w * 0.5 - 0.22, hi, front), Vector3(w * 0.5 + 0.2, hi + 0.02, front), 0.034, 0.028, "timber", 1.05, 7)
	for q in 4:
		var x := lerpf(-w * 0.46, w * 0.46, float(q) / 3.0)
		f.pole(Vector3(x, hi + 0.05, front + 0.06), Vector3(x + f.rr(-0.06, 0.06), -0.25, back - 0.13), 0.026, 0.020, "timber", 0.9, 5)
	var sheet := func(u: float, v: float) -> Vector3:                # it hangs a little between the rafters, and past the ridge
		var x := lerpf(-w * 0.52, w * 0.52, u)
		var t := v * 1.12 - 0.12
		var sag := -0.045 * absf(sin(u * PI * 3.0)) * sin(clampf(v, 0.0, 1.0) * PI) + 0.012 * sin(u * 23.0 + v * 9.0)
		if t < 0.0:
			return Vector3(x, hi + 0.06 + t * 1.5 + 0.02 * sin(u * 17.0), front + 0.075 - t * 0.2)
		return Vector3(x, lerpf(hi + 0.075, 0.03, t) + sag, lerpf(front, back - 0.04, t) + sag * 0.4)
	f.cloth(14, 9, sheet, func(u: float, v: float) -> String: return "canvas" if absf(u - 0.7) > 0.11 or absf(v - 0.55) > 0.16 else "hide")
	if f.coarse:
		return
	f.cloth(10, 7, func(u: float, v: float) -> Vector3:              # bracken
		var e := minf(minf(u, 1.0 - u), minf(v, 1.0 - v))
		return Vector3(lerpf(-w * 0.40, w * 0.36, u), minf(e * 0.9, 0.10) + 0.035 * f.c.h(int(u * 10.0), int(v * 7.0), 77) - 0.02, lerpf(-0.42, 0.42, v)), func(_u: float, _v: float) -> String: return "straw")
	f.cloth(12, 6, func(u: float, v: float) -> Vector3:              # a blanket thrown on it
		return Vector3(lerpf(-w * 0.27, w * 0.24, u), 0.125 + 0.035 * sin(u * 9.0 + v * 4.0) * sin(v * PI) - 0.07 * absf(v - 0.5), lerpf(-0.30, 0.34, v) + 0.03 * sin(u * 6.0)), func(_u: float, v: float) -> String: return "cloth" if absf(v - 0.85) > 0.08 else "canvas")
	for s: float in [-1.0, 0.0, 1.0]:
		f.pole(Vector3(s * w * 0.5, 0.10, back - 0.11), Vector3(s * w * 0.5, -0.15, back - 0.02), 0.014, 0.008, "timber", 1.1, 4)


static func _sticks(f: PoiFine, _more: Dictionary) -> void:
	for q in (6 if f.coarse else 15):
		var row := 0 if q < 7 else (1 if q < 12 else 2)
		var z := (float(q) if row == 0 else (float(q) - 6.5 if row == 1 else float(q) - 11.0)) * 0.075 - 0.24
		var l := f.rr(0.36, 0.5)
		var y := 0.02 + float(row) * 0.06
		f.pole(Vector3(-l, y, z + f.rr(-0.05, 0.05)), Vector3(l, y + f.rr(-0.02, 0.05), z + f.rr(-0.05, 0.05)), f.rr(0.022, 0.036), f.rr(0.014, 0.024), "bark", f.rr(0.8, 1.15), 5)


## Two walking staves set in the ground against each other, a hood hung on them.
static func _staves(f: PoiFine, _more: Dictionary) -> void:
	f.pole(Vector3(-0.22, -0.12, 0), Vector3(0.05, 1.46, 0.02), 0.017, 0.021, "timber", 1.1, 6)
	f.pole(Vector3(0.24, -0.12, 0.05), Vector3(-0.05, 1.40, 0.0), 0.016, 0.020, "timber", 0.92, 6)
	f.cloth(8, 6, func(u: float, v: float) -> Vector3:
		var a := lerpf(-0.4, PI + 0.4, u)
		var r := lerpf(0.035, 0.15, pow(v, 0.7)) * (1.0 + 0.12 * sin(u * 19.0))
		return Vector3(cos(a) * r, 1.36 - v * 0.42, sin(a) * r * 0.7 + 0.02), func(_u: float, _v: float) -> String: return "cloth")


## A felled tree along x, limbed for half its length, a notch where the axes are at it, chips round.
static func _trunk(f: PoiFine, more: Dictionary) -> void:
	var l := float(more.get("l", 4.6))
	_bole(f, Vector3(-l * 0.5, 0.22, 0), Vector3(l * 0.5, 0.17, 0), 0.27, 0.19, false, 14)
	for q in 5:                                                     # what is left of its limbs
		var x := lerpf(-0.1, l * 0.46, float(q) / 4.0)
		var a := f.rr(0.3, PI - 0.3)
		var d := Vector3(0.35, sin(a), cos(a)).normalized()
		f.pole(Vector3(x, 0.20, 0) + d * 0.12, Vector3(x, 0.20, 0) + d * (0.32 if q < 3 else 0.62), 0.045, 0.030, "bark", 0.95, 6)
	if f.coarse:
		return
	for x: float in [-1.1, 1.1]:                                     # two notches, cut white
		for s: float in [-1.0, 1.0]:
			f.box(Vector3(x + s * 0.055, 0.40, 0.0), Vector3(0.14, 0.018, 0.30), "deadwood", 1.3, Basis(Vector3.BACK, s * 0.85))
	for q in 22:
		var at := Vector3([-1.1, 1.1][q % 2] + f.rr(-0.55, 0.55), 0.012, f.rr(0.22, 0.75) * (1.0 if q % 3 else -1.0))
		f.box(at, Vector3(f.rr(0.04, 0.10), 0.014, f.rr(0.03, 0.055)), "deadwood", f.rr(1.0, 1.35), Basis(Vector3.UP, f.rr(0, TAU)) * Basis(Vector3.RIGHT, f.rr(-0.3, 0.3)))


static func _block(f: PoiFine, _more: Dictionary) -> void:
	_bole(f, Vector3(0, -0.06, 0), Vector3(0.01, 0.52, 0), 0.31, 0.28)
	f.pole(Vector3(0.05, 0.56, 0.02), Vector3(-0.42, 0.98, 0.20), 0.017, 0.015, "timber", 1.15, 6)      # an axe left in it
	f.box(Vector3(0.07, 0.565, 0.01), Vector3(0.05, 0.16, 0.03), PoiCanvas.METAL, 1.0, Basis(Vector3.UP, -0.4) * Basis(Vector3.BACK, 0.5), 0.8)
	if f.coarse:
		return
	for q in 6:                                                     # split billets round it
		var a := f.rr(0.4, TAU - 0.8)
		var at := Vector3(cos(a) * 0.55, 0.055, sin(a) * 0.55)
		var d := Vector3(cos(a * 3.0), 0, sin(a * 3.0)) * 0.2
		f.pole(at - d, at + d + Vector3(0, 0.03, 0), 0.062, 0.055, "deadwood", f.rr(0.95, 1.2), 5)


## Billets stacked between stakes, their cut ends to +z.
static func _cordwood(f: PoiFine, more: Dictionary) -> void:
	var w := float(more.get("w", 2.0))
	var rows := 3 if f.coarse else 5
	var r := 0.17 if f.coarse else 0.098
	for v in rows:
		var n := int(w / (r * 2.04)) - (v % 2)
		for q in n:
			var x := (float(q) - float(n - 1) * 0.5) * r * 2.04
			var y := r * 0.8 + float(v) * r * 1.75
			var z := f.rr(-0.03, 0.05)
			var rr := r * f.rr(0.84, 1.0)
			var back := Vector3(x, y, z - 0.42)
			var front := Vector3(x, y, z + 0.42)
			f.pole(back, front, rr, rr * 0.96, "bark", f.rr(0.75, 1.1), 6 if not f.coarse else 4)
			if not f.coarse:
				var end := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), front + Vector3(0, 0, 0.002))
				f.lathe(PackedVector2Array([Vector2(rr * 0.88, 0.0), Vector2(0.0, 0.008)]), 6, "deadwood", f.rr(0.95, 1.3), 1.0, end)
	for s: float in [-1.0, 1.0]:
		f.pole(Vector3(s * (w * 0.5 + 0.03), -0.25, 0.1), Vector3(s * (w * 0.5 + 0.07), 1.05, 0.1), 0.032, 0.026, "timber", 1.0, 6)


static func _stump(f: PoiFine, _more: Dictionary) -> void:
	_bole(f, Vector3(0, -0.1, 0), Vector3(0.02, 0.34, 0), 0.40, 0.27)
	for q in 5:
		var a := TAU * float(q) / 5.0 + f.rr(-0.3, 0.3)
		f.pole(Vector3(cos(a) * 0.24, 0.10, sin(a) * 0.24), Vector3(cos(a) * 0.62, -0.06, sin(a) * 0.62), 0.085, 0.03, "bark", 0.85, 6)


## Lopped branches thrown together.
static func _brush(f: PoiFine, _more: Dictionary) -> void:
	for q in (8 if f.coarse else 22):
		var a := f.rr(-0.5, 0.5) + (PI if q % 2 == 0 else 0.0)
		var y := f.rr(0.03, 0.42) * (1.0 - 0.5 * absf(sin(a)))
		var d := Vector3(cos(a), f.rr(-0.05, 0.22), sin(a)).normalized()
		var p := Vector3(f.rr(-0.4, 0.4), y, f.rr(-0.35, 0.35)) - d * 0.6
		var l := f.rr(0.9, 1.5)
		f.pole(p, p + d * l, 0.024, 0.008, "bark", f.rr(0.75, 1.1), 5)
		if not f.coarse:
			for s: float in [-1.0, 1.0]:
				var b := p + d * l * 0.55
				var e := b + (d * 0.7 + Vector3(-d.z, 0.35, d.x) * s * 0.6) * 0.42
				f.pole(b, e, 0.011, 0.005, "bark", 0.95, 4)


## A charcoal clamp: billets stood on end under turf and earth, breathing by holes round its foot and its top.
static func _clamp(f: PoiFine, _more: Dictionary) -> void:
	var k := f.key
	var ring := func(v: float, a: float) -> Vector3:
		var r := 1.42 * cos(v * PI * 0.5 * 0.93) + 0.0
		var y := 1.42 * sin(v * PI * 0.5 * 0.93)
		var n := 1.0 + 0.055 * (VoxelVolume.value_noise(cos(a) * 3.1 + 9.0, sin(a) * 3.1 + v * 4.0, k) * 2.0 - 1.0)
		return Vector3(cos(a) * r * n, y * n - 0.05, sin(a) * r * n)
	var sod := func(v: float, a: float) -> float:                    # laid in courses of turf, each a shade of its own
		var course := int(v * 7.0)
		var one := int(a / TAU * (17.0 - float(course) * 1.5) + 0.5 * float(course % 2))
		var seam := 0.62 if fposmod(v * 7.0, 1.0) < 0.16 else 1.0
		return seam * (0.72 + 0.42 * f.c.h(course, one, 31))
	f.skin(6 if f.coarse else 21, 12 if f.coarse else 34, "soil", ring, sod)
	if f.coarse:
		return
	for q in 9:                                                     # its foot: turf with the grass on, and the breathing holes
		var a := TAU * (float(q) + 0.5) / 9.0
		_lump(f, Vector3(cos(a) * 1.36, 0.0, sin(a) * 1.36), Vector3(0.24, 0.16, 0.16), "moss", f.rr(0.8, 1.05), 8)
		var b := TAU * float(q) / 9.0
		var d := Vector3(cos(b), 0.28, sin(b)).normalized()
		f.lathe(PackedVector2Array([Vector2(0.075, 0.0), Vector2(0.055, 0.03), Vector2(0.0, 0.012)]), 8, "char", 0.8, 1.0, Transform3D(Basis(d.cross(Vector3.UP).normalized(), d, d.cross(Vector3.UP).normalized().cross(d)), Vector3(cos(b) * 1.36, 0.30, sin(b) * 1.36)))
	f.lathe(PackedVector2Array([Vector2(0.20, 1.31), Vector2(0.17, 1.41), Vector2(0.11, 1.40), Vector2(0.0, 1.30)]), 12, "char", 0.9)


## A row of a field: earth thrown up, green in it. Along z.
static func _ridge(f: PoiFine, more: Dictionary) -> void:
	var l := float(more.get("l", 4.0))
	var half := int(more.get("row", 0)) == 0 or int(more.get("row", 0)) == 4
	var a := Vector3(0, -0.05, -l * 0.5)
	var k := f.key
	var ring := func(v: float, w: float) -> Vector3:
		var e := pow(maxf(sin(PI * clampf(v, 0.0, 1.0)), 0.0), 0.25)
		var n := 0.86 + 0.3 * VoxelVolume.value_noise(v * l * 3.0 + 2.0, cos(w) * 2.0 + 4.0, k)
		return a + Vector3(cos(w) * 0.27 * e * n, maxf(sin(w), -0.2) * 0.17 * e * n, v * l)
	f.skin(5 if f.coarse else 20, 6 if f.coarse else 8, "soil", ring, func(v: float, w: float) -> float: return 0.75 + 0.35 * maxf(sin(w), 0.0) + 0.1 * sin(v * 60.0))
	var n := int(l / (0.5 if f.coarse else 0.27))
	for q in n:                                                     # half the strip is up already
		if half and q % 3 == 0:
			continue
		var at := Vector3(f.rr(-0.04, 0.04), 0.09, lerpf(-l * 0.46, l * 0.46, float(q) / float(n - 1)))
		var h := f.rr(0.10, 0.19)
		for s in 4:
			var b := TAU * float(s) / 4.0 + f.rr(-0.4, 0.4)
			var tip := at + Vector3(cos(b) * h * 0.75, h, sin(b) * h * 0.75)
			var side := Vector3(-sin(b), 0, cos(b)) * 0.028
			var mid := at.lerp(tip, 0.55) + Vector3(0, 0.03, 0)
			var uv := f._uv("crop")
			for face: float in [-1.0, 1.0]:
				var core := mid + Vector3(cos(b), -0.8, sin(b)) * -0.05 * face
				f.tri(at, mid - side, mid + side, core, f.shade("crop", at, 0.7), f.shade("crop", mid, 1.0), f.shade("crop", mid, 1.0), uv)
				f.tri(mid - side, tip, mid + side, core, f.shade("crop", mid, 1.0), f.shade("crop", tip, 1.25), f.shade("crop", mid, 1.0), uv)


## A washing tub of staves on a flat stone, a board in it, suds and linen.
static func _tub(f: PoiFine, _more: Dictionary) -> void:
	f.lathe(PackedVector2Array([Vector2(0.60, -0.10), Vector2(0.62, 0.05), Vector2(0.55, 0.09), Vector2(0.0, 0.09)]), 11, "stone", 0.95)
	var staves := func(u: float, _v: float) -> float: return 0.84 + 0.26 * f.c.h(f.key, int(u * 16.0), 9)
	f.lathe(PackedVector2Array([Vector2(0.33, 0.09), Vector2(0.40, 0.48), Vector2(0.365, 0.48), Vector2(0.35, 0.40), Vector2(0.0, 0.40)]), 16, "plank", 1.0, 1.0, Transform3D.IDENTITY, staves)
	for y: float in [0.17, 0.41]:
		var r := lerpf(0.33, 0.40, (y - 0.09) / 0.39)
		f.lathe(PackedVector2Array([Vector2(r, y - 0.016), Vector2(r + 0.011, y - 0.014), Vector2(r + 0.011, y + 0.014), Vector2(r, y + 0.016)]), 16, PoiCanvas.METAL, 0.95)
	f.lathe(PackedVector2Array([Vector2(0.355, 0.415), Vector2(0.2, 0.428), Vector2(0.0, 0.42)]), 14, "canvas", 1.15, 1.0, Transform3D.IDENTITY, func(u: float, v: float) -> float: return 0.86 + 0.2 * f.c.h(int(u * 14.0), int(v * 3.0), 3))
	if f.coarse:
		return
	f.box(Vector3(0.02, 0.48, 0.10), Vector3(0.26, 0.50, 0.03), "plank", 1.1, Basis(Vector3.RIGHT, -0.45))
	for q in 6:
		f.box(Vector3(0.02, 0.34 + 0.065 * float(q), 0.045 + 0.03 * float(q)), Vector3(0.21, 0.018, 0.024), "plank", 0.9, Basis(Vector3.RIGHT, -0.45))
	f.cloth(7, 5, func(u: float, v: float) -> Vector3:               # one hangs over the rim
		return Vector3(-0.30 - 0.14 * v, 0.50 - 0.34 * v * v, lerpf(-0.17, 0.15, u) + 0.02 * sin(v * 7.0)) + Vector3(0.012 * sin(u * 14.0), 0, 0), func(_u: float, _v: float) -> String: return "canvas")


## A line between two props, the wash on it.
static func _line(f: PoiFine, more: Dictionary) -> void:
	var w := float(more.get("w", 3.4))
	var hi := 1.78
	var sag := func(x: float) -> float: return hi - 0.17 * (1.0 - pow(x / (w * 0.5), 2.0))
	for s: float in [-1.0, 1.0]:
		f.pole(Vector3(s * w * 0.5 + s * 0.10, -0.35, 0), Vector3(s * w * 0.5, hi + 0.12, 0), 0.036, 0.026, "timber", 1.0, 6)
		f.pole(Vector3(s * w * 0.5 + s * 0.75, -0.05, 0.1), Vector3(s * w * 0.5, hi, 0), 0.008, 0.008, "rope", 1.0, 4)
	var n := 5 if f.coarse else 10
	for q in n:
		var x0 := lerpf(-w * 0.5, w * 0.5, float(q) / float(n))
		var x1 := lerpf(-w * 0.5, w * 0.5, float(q + 1) / float(n))
		f.pole(Vector3(x0, sag.call(x0), 0), Vector3(x1, sag.call(x1), 0), 0.008, 0.008, "rope", 1.0, 4)
	var x := -w * 0.43
	var i := 0
	while x < w * 0.36:
		var wide := f.rr(0.42, 0.74)
		var long_m := f.rr(0.62, 1.12)
		var from := x
		var ph := f.rr(0, 6.0)
		var role := "cloth" if i % 3 == 1 else "canvas"
		f.cloth(8, 7, func(u: float, v: float) -> Vector3:
			var px := from + wide * u
			var blow := 0.13 * v * v + 0.045 * v * sin(u * 9.0 + ph)
			return Vector3(px, float(sag.call(px)) + 0.012 - long_m * v + 0.03 * v * sin(u * 5.0 + ph), blow), func(_u: float, _v: float) -> String: return role)
		x += wide + f.rr(0.08, 0.2)
		i += 1


## A hollowed log on two stones, water in it.
static func _trough(f: PoiFine, _more: Dictionary) -> void:
	for s: float in [-1.0, 1.0]:
		_lump(f, Vector3(s * 0.5, 0.0, 0), Vector3(0.18, 0.13, 0.2), "rubble", 0.9, 8)
	var half := func(r: float, lift: float) -> Callable:
		return func(u: float, v: float) -> Vector3:
			var a := PI + PI * v
			return Vector3(lerpf(-0.75, 0.75, u), 0.40 + lift + sin(a) * r, cos(a) * r)
	f.cloth(8, 9, half.call(0.25, 0.0), func(_u: float, _v: float) -> String: return "bark")
	f.cloth(6, 7, half.call(0.205, 0.0), func(_u: float, _v: float) -> String: return "deadwood")
	for s: float in [-1.0, 1.0]:
		f.box(Vector3(s * 0.74, 0.30, 0), Vector3(0.05, 0.20, 0.38), "deadwood", 0.9)
	f.box(Vector3(0, 0.335, 0), Vector3(1.42, 0.012, 0.37), "dark", 1.6)


## A child's hoop, fallen on its side with its stick.
static func _hoop(f: PoiFine, more: Dictionary) -> void:
	var r := float(more.get("r", 0.36))
	f.lathe(PackedVector2Array([Vector2(r - 0.013, 0.0), Vector2(r + 0.013, 0.0), Vector2(r + 0.013, 0.022), Vector2(r - 0.013, 0.022), Vector2(r - 0.013, 0.0)]), 24, "timber", 1.15, 1.0, Transform3D(Basis(Vector3.BACK, 0.05), Vector3(0, 0.02, 0)))
	f.pole(Vector3(-0.32, 0.03, 0.34), Vector3(0.28, 0.035, 0.45), 0.011, 0.009, "timber", 1.0, 5)


## What children build: a ring of pebbles, a stick house, a feather for its flag.
static func _dam(f: PoiFine, _more: Dictionary) -> void:
	for q in 11:
		var a := TAU * float(q) / 11.0
		var r := f.rr(0.025, 0.045)
		_lump(f, Vector3(cos(a) * 0.30, 0.0, sin(a) * 0.26), Vector3(r, r, r), "rubble", f.rr(0.8, 1.15), 6)
	for q in 9:
		var a := TAU * float(q) / 9.0
		f.pole(Vector3(cos(a) * 0.12, -0.01, sin(a) * 0.12), Vector3(cos(a) * 0.012, 0.24, sin(a) * 0.012), 0.008, 0.005, "bark", f.rr(0.85, 1.2), 4)
	f.pole(Vector3(0, 0.2, 0), Vector3(0.01, 0.36, 0), 0.004, 0.003, "bark", 1.1, 4)
	f.blade(PackedVector2Array([Vector2(0.004, 0.0), Vector2(0.018, 0.05), Vector2(0.012, 0.11), Vector2(0.0, 0.14)]), 0.003, "feather", Transform3D(Basis(Vector3.BACK, -1.0), Vector3(0.01, 0.35, 0)))


## What a man stops at: [middle, size] boxes of a thing; none where he steps over it.
static func stops(what: String, more: Dictionary) -> Array:
	match what:
		"leanto":
			var w := float(more.get("w", 2.4))
			return [[Vector3(-w * 0.5, 0.8, 0.62), Vector3(0.12, 1.7, 0.12)], [Vector3(w * 0.5, 0.8, 0.62), Vector3(0.12, 1.7, 0.12)],
				[Vector3(0, 0.45, -0.45), Vector3(w, 0.9, 0.3)], [Vector3(0, 1.05, 0.05), Vector3(w, 0.35, 0.4)]]
		"trunk":
			return [[Vector3(0, 0.2, 0), Vector3(float(more.get("l", 4.6)), 0.46, 0.42)]]
		"cordwood":
			return [[Vector3(0, 0.45, 0), Vector3(float(more.get("w", 2.0)), 0.9, 0.86)]]
		"block":
			return [[Vector3(0, 0.26, 0), Vector3(0.5, 0.54, 0.5)]]
		"stump":
			return [[Vector3(0, 0.17, 0), Vector3(0.54, 0.36, 0.54)]]
		"clamp":
			return [[Vector3(0, 0.45, 0), Vector3(2.3, 1.0, 2.3)], [Vector3(0, 1.1, 0), Vector3(1.2, 0.6, 1.2)]]
		"tub":
			return [[Vector3(0, 0.25, 0), Vector3(0.72, 0.5, 0.72)]]
		"trough":
			return [[Vector3(0, 0.22, 0), Vector3(1.5, 0.44, 0.5)]]
		"log":
			return [[Vector3(0, 0.21, 0), Vector3(float(more.get("l", 1.0)), 0.42, 0.42)]]
		"stone":
			return [[Vector3(0, 0.21, 0), Vector3(0.75, 0.42, 0.5)]]
		"line":
			var l := float(more.get("w", 3.4))
			return [[Vector3(-l * 0.5, 0.9, 0), Vector3(0.1, 1.9, 0.1)], [Vector3(l * 0.5, 0.9, 0), Vector3(0.1, 1.9, 0.1)]]
	return Traces.stops(what, more)
