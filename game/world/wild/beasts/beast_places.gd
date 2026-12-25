class_name BeastPlaces
extends "res://world/wild/beasts/beast_kit.gd"
## The places that belong to beasts, living and dead (docs/cloud/PLACE_BODIES.md, creatures' seven), each grown from its seed, its
## land and what has become of it. Pure of nodes: any thread. `grow` answers all a stand needs.

const PALETTE_REL := "lands/beast_places_palette.json"
const IDS := ["dragon_skeleton", "termite_cathedral", "wolf_den", "mammoth_graveyard", "fossil_bed", "monster_lair", "bone_pit"]      # theme-lint: ok (ids of data/surfacing/bodies/cr.json)
## How wide it lies round its spot (metres), how far off it is made out, how tall it stands, how steep the ground may be, and `use`:
## where in the form one stands to use it. What ground it keeps is its row's in data/surfacing/bodies/cr.json.
const ASKS := {
	"dragon_skeleton": {"radius": 15.0, "seen": 220.0, "tall": 6.5, "slope": 0.12},      # theme-lint: ok (an id)
	"termite_cathedral": {"radius": 11.0, "seen": 200.0, "tall": 9.0, "slope": 0.16},      # theme-lint: ok (an id)
	"wolf_den": {"use": [0.0, 2.6], "radius": 9.0, "seen": 90.0, "tall": 3.4, "slope": 0.30},
	"mammoth_graveyard": {"radius": 16.0, "seen": 160.0, "tall": 3.8, "slope": 0.14},
	"fossil_bed": {"radius": 12.0, "seen": 120.0, "tall": 4.4, "slope": 0.24},
	"monster_lair": {"use": [0.0, 2.4], "radius": 11.0, "seen": 130.0, "tall": 5.2, "slope": 0.22},
	"bone_pit": {"use": [0.0, 0.6], "radius": 11.0, "seen": 110.0, "tall": 4.6, "slope": 0.18},
}

static var _groups: Dictionary = {}
static var _lock := Mutex.new()
static var _lamp := Color.WHITE              # a flame's light, from the palette file

var _ribs := {}                        # the dragon's whole ribs on the left hand: pair -> [points, radii]
var rests := PackedVector3Array()       # where more of them lie, when there are more
var land := "temperate"                 # what grows and lies on it: temperate, dry, cold, ash


## Call once on the main thread before a worker asks (it reads files).
static func groups() -> Dictionary:
	var base := ScenicPieces.groups()
	_lock.lock()
	if _groups.is_empty():
		var g2 := base.duplicate()
		var raw: Variant = ThemeData.load_json(PALETTE_REL)
		g2.merge((raw as Dictionary).get("pieces", {}) if raw is Dictionary else {}, true)
		_groups = g2
		_lamp = Color.html(String((raw as Dictionary).get("lamp", "ffffff"))) if raw is Dictionary else Color.WHITE
	_lock.unlock()
	return _groups


static func grow(id: String, key: int, p_ground := Callable(), p_state := {}, p_land := "temperate", level := 0) -> Dictionary:
	if not IDS.has(id):
		return {}
	var m := BeastPlaces.new()
	m.sd = key
	m.lod = level
	m.ground = p_ground
	m.state = p_state
	m.land = p_land
	m.set_groups(groups())
	if p_state.has("land"):
		m.set_groups({"land": p_state["land"]})
	m.stream(500)
	m.call("_" + id)
	m._count(int(p_state.get("n", -1)))
	var out := m.result()
	out.merge({"solids": m.solids, "faces": m.faces, "beasts": m.beasts, "paths": m.paths, "hooks": m.hooks, "lamps": m.lamps, "trees": m.trees, "water": m.still})
	return out


## The den's own count of grown ones (-1: nobody counted): no more bodies than there are beasts, and more than the
## form draws by itself, lying where there is room for them.
func _count(left: int) -> void:
	if left < 0:
		return
	var grown := beasts.filter(func(b: Dictionary) -> bool: return String(b["role"]) in ["old", "watch"] and not BeastHome.CALM.has(String(b["species"])))
	if grown.is_empty():
		return
	for i in range(left, grown.size()):
		beasts.erase(grown[i])
	for i in mini(left - grown.size(), rests.size()):
		var like: Dictionary = grown[0]
		beast(String(like["species"]), rests[i], r() * TAU, "crouch" if String(like["species"]) == "wolf" else "rest", "old", rr(0.88, 1.0))


## What lies on top of raised ground: the land's own.
func _top() -> String:
	return "land" if has("land") else ("turf" if land == "temperate" else _green())


func _green() -> String:
	return {"dry": "drygrass", "cold": "heath", "ash": "ash"}.get(land, "grass")


# ------------------------------------------------------------------ the dragon's bones

## Four and thirty metres from horn to tail: the ribs still stand and make a nave one walks through, the neck has come down to one
## side and the skull lies by the way in, looking at whoever comes. One wing is spread, the other folded under. Whoever
## worships it has cut marks in the backbone and keeps candles; whoever travels has kept a fire.
func _dragon_skeleton() -> void:
	var s := 1.0 if r() < 0.5 else -1.0                 # the side the neck fell to
	var hi := rr(4.6, 5.6)
	var wide := rr(3.0, 3.5)
	var pairs := 10 + int(r() * 3.0)
	var z0 := 6.2
	var step := 1.24
	var z1 := z0 - step * float(pairs - 1)
	var bend := rr(-0.9, 0.9)
	var sunk := rr(-0.08, 0.10)                         # it has settled to one side
	var spine := func(z: float) -> Vector3:
		var t := clampf((z0 - z) / (z0 - z1), -0.4, 1.6)
		return Vector3(bend * sin(t * PI) + sunk * 4.0, gy(0.0, z) + hi - 1.5 * t * t + 0.35 * sin(t * PI), z)
	# the nave
	var gone := [posmod(sd, pairs), posmod(sd / 7 + 3, pairs)]
	for i in pairs:
		var z := z0 - step * float(i)
		var p0: Vector3 = spine.call(z)
		var d: Vector3 = (spine.call(z - 0.4) as Vector3) - (spine.call(z + 0.4) as Vector3)
		joint(p0, d, 0.62, rr(0.75, 1.05) * (1.0 - 0.4 * float(i) / float(pairs)))
		joint(spine.call(z - step * 0.5), d, 0.56, rr(0.55, 0.8))
		var belly := sin(PI * (0.22 + 0.62 * float(i) / float(pairs - 1)))
		for e: float in [-1.0, 1.0]:
			var w := wide * (0.62 + 0.42 * belly) + rr(-0.12, 0.12)
			var top := p0.y - gy(0.0, z)
			var foot := on(p0.x + e * w * 0.66, z + rr(-0.15, 0.25) + 0.25, -0.35)
			var pts := PackedVector3Array([p0 + Vector3(e * 0.25, 0.05, 0), Vector3(p0.x + e * w * 0.62, gy(0, z) + top * 1.0, z + 0.05), Vector3(p0.x + e * w * 0.98, gy(0, z) + top * 0.76, z + 0.14),
				Vector3(p0.x + e * w * 1.08, gy(0, z) + top * 0.48, z + 0.22), Vector3(p0.x + e * w * 0.98, gy(0, z) + top * 0.22, z + 0.26), foot])
			var rs := PackedFloat32Array([0.20, 0.23, 0.21, 0.19, 0.17, 0.13])
			var broken: bool = gone.has(i) and (e > 0.0) == (posmod(i, 2) == 0)
			if broken:                                     # snapped at the shoulder; the rest lies in the grass outside
				limb(pts.slice(0, 3), rs.slice(0, 3), "oldbone", 7, 0.12, 0.5)
				var q := on(p0.x + e * (w + 1.0), z + 0.3, 0.12)
				curve(q, q + Vector3(e * 2.2, 0.0, rr(-1.4, 1.4)), Vector3(0, 0.75, 0), 0.19, 0.10, "oldbone", 6, 6, 0.12)
				continue
			var rib := PackedVector3Array()
			var rib_r := PackedFloat32Array()
			for k in 13:
				rib.append(_round(pts, float(k) / 12.0))
				rib_r.append(lerpf(rs[mini(int(float(k) / 12.0 * 5.0), 5)], rs[mini(int(float(k) / 12.0 * 5.0) + 1, 5)], fposmod(float(k) / 12.0 * 5.0, 1.0)) * rr(0.93, 1.07))
			if e < 0.0:
				_ribs[i] = [rib, rib_r]
			limb(rib.slice(0, 9), rib_r.slice(0, 9), "oldbone", 7, 0.14, 0.5)
			limb(rib.slice(8), rib_r.slice(8), "bonedeep", 7, 0.14, 1.3)
			mass(on(foot.x, foot.z, 0.02), Vector3(rr(0.42, 0.62), rr(0.12, 0.22), rr(0.36, 0.52)), _top(), 0.35, 0.92, 0.0, 0.9, STONE)
			_solid(Vector3(p0.x + e * w * 0.90, gy(0, z) + 1.1, z + 0.24), Vector3(0.62, 2.2, 0.36))
	# haunches and tail
	var hip: Vector3 = spine.call(z1 - 1.1)
	mass(hip + Vector3(0, -0.35, 0), Vector3(1.25, 0.65, 0.95), "oldbone", 0.30, 0.98, 0.0, 0.95, STONE)
	for e: float in [-1.0, 1.0]:
		var knee := on(hip.x + e * 3.3, hip.z + 1.2, 2.3)
		var heel := on(hip.x + e * 3.9, hip.z - 1.3, 0.25)
		bone(hip + Vector3(e * 0.8, -0.4, 0), knee, 0.26, "oldbone", 7)
		bone(knee, heel, 0.21, "oldbone", 7)
		_solid(Vector3(knee.x, gy(knee.x, knee.z) + 1.0, knee.z - 0.3), Vector3(0.9, 2.0, 1.6))
		for k in 4:
			var a := atan2(e * 0.55, 1.0) + (float(k) - 1.5) * 0.36
			var toe := heel + Vector3(sin(a), 0, cos(a)) * 1.15
			curve(heel, on(toe.x, toe.z, 0.08), Vector3(0, 0.28, 0), 0.12, 0.09, "oldbone", 5, 3)
			curve(on(toe.x, toe.z, 0.10), on(toe.x + sin(a) * 0.55, toe.z + cos(a) * 0.55, -0.04), Vector3(0, 0.18, 0), 0.10, 0.02, "horn", 5, 3)
	var tail := hip
	var ta := PI + rr(-0.25, 0.25)
	var turn := rr(0.05, 0.11) * s
	for i in 17:
		var t := float(i) / 16.0
		ta += turn
		var nxt := tail + Vector3(sin(ta), 0, cos(ta)) * lerpf(0.95, 0.52, t)
		nxt.y = gy(nxt.x, nxt.z) + maxf(lerpf(hip.y - gy(0, 0) - 0.5, -2.6, t), lerpf(0.30, 0.02, t))
		joint((tail + nxt) * 0.5, nxt - tail, lerpf(0.55, 0.16, t), lerpf(0.55, 0.06, t))
		if i < 9 and i > 1:
			_solid(Vector3(nxt.x, gy(nxt.x, nxt.z) + 0.6, nxt.z), Vector3(0.7, 1.2, 0.7), ta)
		tail = nxt
	# the neck comes down, the skull lies by the way in
	var from: Vector3 = spine.call(z0 + 0.7)
	var head := on(s * rr(6.0, 6.8), rr(11.2, 12.4), 0.0)
	var neck := PackedVector3Array()
	for i in 13:
		var t := float(i) / 12.0
		var q := from.lerp(head + Vector3(-s * 1.2, 1.25, -1.2), t) + Vector3(-s * 1.6 * sin(t * PI), 0.0, 1.5 * sin(t * PI))
		q.y = gy(q.x, q.z) + maxf(lerpf(from.y - gy(0, 0), 0.55, pow(t, 0.62)), 0.45)
		neck.append(q)
	for i in 12:
		joint((neck[i] + neck[i + 1]) * 0.5, neck[i + 1] - neck[i], lerpf(0.60, 0.46, float(i) / 11.0), lerpf(0.7, 0.35, float(i) / 11.0))
		if neck[i].y - gy(neck[i].x, neck[i].z) < 2.3:
			_solid(Vector3(neck[i].x, gy(neck[i].x, neck[i].z) + 0.7, neck[i].z), Vector3(0.9, 1.4, 0.9))
	_put(head, atan2(-head.x * 0.35, 1.0), _dragon_skull)
	_solid(head + Vector3(0, 1.0, 0.6), Vector3(2.0, 2.0, 4.0), atan2(-head.x * 0.35, 1.0))
	# the wing it fell on, spread: arm, three fingers with nothing between them any more
	var sh: Vector3 = spine.call(z0 - 0.4)
	var elbow := on(-s * 6.4, 3.2, 1.9)
	var wrist := on(-s * 9.4, 7.0, 0.35)
	bone(sh + Vector3(-s * 0.7, -0.4, 0), elbow, 0.24, "oldbone", 7)
	bone(elbow, wrist, 0.20, "oldbone", 7)
	_solid(Vector3(elbow.x, gy(elbow.x, elbow.z) + 1.0, elbow.z), Vector3(0.8, 2.0, 0.8))
	for k in 4:
		var a := atan2(-s * 1.0, -0.55 + 0.18 * float(k)) + float(k) * 0.34 * s
		var l := rr(6.0, 8.0) - float(k) * 0.7
		var m := on(wrist.x + sin(a) * l * 0.55, wrist.z + cos(a) * l * 0.55, 0.16)
		var tip := on(wrist.x + sin(a + 0.10 * s) * l, wrist.z + cos(a + 0.10 * s) * l, -0.10)
		bone(wrist, m, 0.11, "oldbone", 5)
		curve(m, tip, Vector3(0, 0.16, 0), 0.10, 0.03, "oldbone", 5, 4)
	curve(wrist, wrist + Vector3(-s * 0.4, 0.5, 0.8), Vector3(0, 0.3, 0), 0.13, 0.02, "horn", 5, 4)
	# the folded one, a heap at the other side
	for k in 5:
		var o := on(s * rr(4.2, 5.6), rr(-1.0, 3.0), 0.14)
		bone(o, on(o.x + s * rr(0.6, 2.4), o.z + rr(-2.6, 2.6), 0.14), rr(0.08, 0.14), "oldbone", 5)
	# grass has come up through it and moss along the backbone
	patch(0.0, 0.0, 2.5, 6.0, "trodden", 0.03, 3, 26, 0.2)
	tufts(0.0, -1.0, 9.0, 13.0, 190, _green(), 0.42, "", 2.6)
	for i in 26:
		var b: Vector3 = spine.call(rr(z1, z0))
		leaf(b + Vector3(rr(-0.4, 0.4), 0.22, 0), Vector3(rr(-0.8, 0.8), -0.5, rr(-0.4, 0.4)), rr(0.25, 0.6), 0.14, Vector3.UP, col("moss", r(), 0.75), col("moss", r(), 1.1), 0.3)
	_dragon_folk(spine, z0, z1, wide)
	hooks["use"] = Vector3.ZERO
	hooks["dig"] = on(1.6, -2.2)
	hooks["pray"] = on(0.0, z1 + 2.5)
	var by := 1 if _ribs.has(1) else int(_ribs.keys()[0])
	var sheet := _rib_face(by, 1.45)
	var slant := _rib_face(by, 1.85) - _rib_face(by, 1.05)
	hooks["read"] = on(sheet.x + 0.9, sheet.z)
	_done(on(1.6, -2.2), on(0.0, z1 + 1.9), sheet, PI * 0.5, atan2(slant.x, slant.y))


## The inner face of the `i`th whole rib on his left hand, `h` over the ground.
func _rib_face(i: int, h: float) -> Vector3:
	var pts: PackedVector3Array = _ribs[i][0]
	var rad: PackedFloat32Array = _ribs[i][1]
	for k in range(4, pts.size() - 1):
		var lo := pts[k + 1].y - gy(pts[k + 1].x, pts[k + 1].z)
		var hi := pts[k].y - gy(pts[k].x, pts[k].z)
		if lo <= h and hi > h:
			var t := (h - lo) / (hi - lo)
			return pts[k + 1].lerp(pts[k], t) + Vector3(lerpf(rad[k + 1], rad[k], t) * 0.96, 0, 0)
	return pts[8]


## What visitors did here in the last days, each at its own thing: `dig` a hole with its heap and the spade left in it, `pray`
## a ring of candles with flowers laid in it, `read` a sheet with the rubbing of the marks and the chalk that made it.
func _done(dig: Vector3, pray: Vector3, sheet: Vector3, face: float, lean := 0.0) -> void:
	if bool(state.get("looted", false)):
		patch(dig.x, dig.z, 0.75, 0.6, "hollow", 0.045, 2, 14, 0.25, 1.0, "soil")
		for i in 9:
			var a := TAU * float(i) / 9.0 + r() * 0.4
			mass(on(dig.x + cos(a) * rr(0.8, 1.0), dig.z + sin(a) * rr(0.65, 0.85), 0.06), Vector3(rr(0.18, 0.34), rr(0.10, 0.20), rr(0.16, 0.30)), "soil", 0.45, 1.0, 0.0, 0.9, STONE)
		var o := on(dig.x + 0.85, dig.z - 0.55, 0.12)
		limb(PackedVector3Array([o, o + Vector3(0.12, 1.15, -0.18)]), PackedFloat32Array([0.022, 0.02]), "wood", 5)
		box(o + Vector3(-0.01, 0.08, 0.01), Vector3(0.17, 0.26, 0.02), "iron", 0.3, 0.0, 0.15, 1.0, STONE)      # theme-lint: ok (a group of the palette file)
	if bool(state.get("tended", false)):
		for i in 6:
			var a := TAU * float(i) / 6.0
			var q := on(pray.x + cos(a) * 0.42, pray.z + sin(a) * 0.34)
			var h := rr(0.10, 0.24)
			limb(PackedVector3Array([q, q + Vector3(0, h, 0)]), PackedFloat32Array([0.035, 0.03]), "candle", 6)
			light(q + Vector3(0, h + 0.05, 0), 0.025)
		for i in 7:
			var a := r() * TAU
			var q := on(pray.x + rr(-0.2, 0.2), pray.z + rr(-0.16, 0.16), 0.05)
			for k in 4:
				leaf(q, Vector3(cos(a + float(k) * 1.57), 0.35, sin(a + float(k) * 1.57)), 0.08, 0.07, Vector3.UP, col("ribbon", r(), 0.9), col("ribbon", r(), 1.2), 0.0)
		lamps.append({"at": pray + Vector3(0, 0.5, 0), "color": _lamp, "range": 5.0, "energy": 1.0})
	if bool(state.get("read", false)):
		var out := Vector3(sin(face), 0.0, cos(face))
		if face == 0.0:                                        # on a table: it lies
			box(sheet, Vector3(0.46, 0.012, 0.34), "linen", 0.25, 0.0, 0.0, 1.15)
			for k in 4:
				box(sheet + Vector3(0.0, 0.012, -0.11 + 0.07 * float(k)), Vector3(0.32 - 0.05 * float(posmod(k, 2)), 0.006, 0.018), "char", 0.25)
		else:                                                  # against the bone: it hangs
			var hang := Basis(Vector3.UP, face) * Basis(Vector3.RIGHT, lean)
			box(sheet + hang.z * 0.02, Vector3(0.66, 0.86, 0.012), "linen", face, 0.0, lean, 1.15)
			for k in 5:
				box(sheet + hang.z * 0.032 + hang.y * (0.28 - 0.14 * float(k)), Vector3(0.30 - 0.07 * float(posmod(k, 2)), 0.07, 0.008), "char", face, 0.0, lean)
		mass(on(sheet.x + out.x * 0.5, sheet.z + 0.35, 0.03 if face != 0.0 else sheet.y - gy(sheet.x, sheet.z)), Vector3(0.05, 0.03, 0.03), "candle", 0.1, 1.2, 0.0, 1.0, STONE)


## A point of the curve that runs through all of `pts`, t 0..1.
func _round(pts: PackedVector3Array, t: float) -> Vector3:
	var u := clampf(t, 0.0, 1.0) * float(pts.size() - 1)
	var i := mini(int(u), pts.size() - 2)
	return pts[i].cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, pts.size() - 1)], u - float(i))


func _dragon_skull() -> void:
	const L := 1.0
	# jaw below, open; the long upper skull tilted a little back, its brow over two holes a man could put his head in
	for e: float in [-1.0, 1.0]:
		curve(Vector3(0.62 * e, 0.30, -0.9), Vector3(0.22 * e, 0.16, 2.9), Vector3(0.10 * e, -0.05, 0), 0.20, 0.11, "oldbone", 6, 6)
		for k in 7:
			var z := lerpf(0.4, 2.7, float(k) / 6.0)
			var x := lerpf(0.58, 0.24, float(k) / 6.0) * e
			curve(Vector3(x, 0.26, z), Vector3(x * 1.05, 0.26 + (0.34 if posmod(k, 3) != 2 else 0.5), z + 0.06), Vector3.ZERO, 0.065, 0.008, "tooth", 5, 2)
	mass(Vector3(0, 0.22, 2.85), Vector3(0.30, 0.15, 0.24), "oldbone", 0.2, 1.0, 0.0, 1.0, STONE)
	mass(Vector3(0, 1.42, -0.85), Vector3(0.88, 0.66, 0.92), "oldbone", 0.16, 1.0, 0.0, 1.0, STONE)
	limb(PackedVector3Array([Vector3(0, 1.42, -0.6), Vector3(0, 1.42, 0.5), Vector3(0, 1.24, 1.6), Vector3(0, 1.12, 2.6), Vector3(0, 1.02, 3.15)]),
		PackedFloat32Array([0.80, 0.64, 0.46, 0.38, 0.22]), "oldbone", 8, 0.10, 0.4)
	for e: float in [-1.0, 1.0]:
		mass(Vector3(0.60 * e, 1.52, 0.10), Vector3(0.20, 0.26, 0.36), "hollow", 0.10, 0.6, 0.0, 0.12, STONE)      # the eye's hole
		curve(Vector3(0.70 * e, 1.86, -0.40), Vector3(0.46 * e, 1.80, 0.72), Vector3(0.12 * e, 0.16, 0), 0.17, 0.09, "oldbone", 5, 4)        # its brow
		mass(Vector3(0.22 * e, 1.22, 2.92), Vector3(0.09, 0.07, 0.15), "hollow", 0.10, 0.6, 0.0, 0.12, STONE)
		curve(Vector3(0.62 * e, 1.35, -0.7), Vector3(0.62 * e, 0.36, -0.75), Vector3(0.16 * e, 0, 0), 0.16, 0.18, "oldbone", 5, 3)            # what holds the jaw
		curve(Vector3(0.52 * e, 1.86, -1.05), Vector3(1.15 * e, 2.85, -3.0), Vector3(0.25 * e, -0.55, -0.1), 0.25, 0.03, "horn", 7, 8, 0.14)
		curve(Vector3(0.80 * e, 1.50, -1.15), Vector3(1.55 * e, 1.55, -2.15), Vector3(0.12 * e, -0.22, 0), 0.15, 0.02, "horn", 6, 5, 0.12)
		for k in 9:
			var t := float(k) / 8.0
			var x := lerpf(0.56, 0.24, t) * e
			var z := lerpf(0.55, 3.0, t)
			curve(Vector3(x, lerpf(1.04, 0.92, t), z), Vector3(x * 1.06, lerpf(1.04, 0.92, t) - (0.36 if posmod(k, 4) != 3 else 0.62), z + 0.05), Vector3.ZERO, 0.075, 0.008, "tooth", 5, 2)


## What people do at such a thing: the marks and candles of those who kneel to it, the fire of those who only slept there.
func _dragon_folk(spine: Callable, z0: float, z1: float, wide: float) -> void:
	var robbed := bool(state.get("looted", false))
	for i in 3:                                         # marks cut in rows, on the faces of the lowest ribs by the way in
		for k in 5:
			var turn := rr(-0.5, 0.5)
			if _ribs.has(i):
				box(_rib_face(i, 1.1 + 0.16 * float(k)), Vector3(0.03, 0.10, 0.03), "scratch", 0.0, 0.0, turn)
	var al := on(0.0, z1 + 1.0, 0.0)
	_put(al, 0.0, func() -> void:
		_block(Vector3(0, 0.38, 0), Vector3(1.7, 0.76, 0.8), 0.05, "stone", 0.4)
		_block(Vector3(0, 0.84, 0), Vector3(2.0, 0.18, 1.0), 0.02, "stone", 0.3)
		if not robbed:
			skull(Vector3(0, 0.92, 0.05), 0.0, 0.7, "freshbone", 0.5)
		for k in 7:
			var x := lerpf(-0.85, 0.85, float(k) / 6.0)
			var h := rr(0.10, 0.28)
			var zz := rr(-0.3, 0.35)
			limb(PackedVector3Array([Vector3(x, 0.92, zz), Vector3(x, 0.93 + h, zz)]), PackedFloat32Array([0.04, 0.034]), "candle", 6)
			if posmod(k, 2) == 0 and not robbed:
				light(Vector3(x, 0.98 + h, zz), 0.028))
	_solid(al + Vector3(0, 0.47, 0), Vector3(2.0, 0.94, 1.0))
	if not robbed:
		lamps.append({"at": al + Vector3(0, 1.4, 0.2), "color": _lamp, "range": 6.0, "energy": 1.3})
	for i in 5:                                         # strips of red cloth hung from the ribs
		var z := z0 - 1.24 * float(posmod(i * 2 + 1, 9))
		var b: Vector3 = spine.call(z)
		var e := 1.0 if posmod(i, 2) == 0 else -1.0
		var o := Vector3(b.x + e * wide * 0.66, b.y - 0.35, z + 0.1)
		cloth(o, o + Vector3(0, 0.02, 0.26), o + Vector3(e * 0.05, -rr(0.9, 1.5), 0.24), o + Vector3(e * 0.05, -rr(0.9, 1.5), 0.03), "ribbon", 0.05, 3, 0.35)
	_put(on(-1.7, 2.6), 0.0, func() -> void:
		for k in 8:
			var a := TAU * float(k) / 8.0
			mass(Vector3(cos(a) * 0.5, 0.08, sin(a) * 0.5), Vector3(0.16, 0.13, 0.15), "stone", 0.4, 0.9, 0.0, 0.9, STONE)
		patch(0, 0, 0.45, 0.45, "ash", 0.04, 2, 10, 0.16, 1.0, "trodden")
		for k in 3:
			var a := float(k) * 2.1
			bough(Vector3(cos(a), 0.12, sin(a)) * Vector3(0.4, 1, 0.4), Vector3(-cos(a) * 0.35, 0.20, -sin(a) * 0.35), 0.05, 0.04, "char", 5))


# ------------------------------------------------------------------ the termite cathedral

## A town of clay that grew into one: a spire as high as three men with its buttresses, lesser ones round it, a yard worn bare,
## and roads that the workers keep open to the dead wood they are taking home.
func _termite_cathedral() -> void:
	var hi := rr(7.2, 9.4)
	var lean := Vector2(rr(-0.7, 0.7), rr(-0.7, 0.4))
	var back := Vector3(0, 0, -5.2)                     # he stands before it, not in it
	patch(back.x, back.z + 0.6, 8.2, 7.4, "termitedry", 0.03, 5, 34, 0.22, 0.92)
	var rf := rr(1.9, 2.4)
	clay(on(back.x, back.z, -0.15), PackedVector2Array([Vector2(rf * 1.75, 0.0), Vector2(rf * 1.30, 0.55), Vector2(rf * 1.05, 1.25), Vector2(rf * 0.92, 2.2), Vector2(rf * 0.80, 3.3), Vector2(rf * 0.66, 4.5),
		Vector2(rf * 0.52, hi * 0.66), Vector2(rf * 0.38, hi * 0.78), Vector2(rf * 0.24, hi * 0.90), Vector2(rf * 0.10, hi * 0.97), Vector2(0.03, hi)]), 7 + posmod(sd, 3), 0.24, lean, "termite", 34)
	_solid(on(back.x, back.z, 1.6), Vector3(rf * 2.1, 3.4, rf * 2.1), 0.3)
	_solid(on(back.x, back.z, 1.6), Vector3(rf * 2.1, 3.4, rf * 2.1), 0.3 + PI * 0.25)
	# lesser spires: leaning on it, then standing off
	var n_s := 6 + posmod(sd / 3, 4)
	for i in n_s:
		var a := PI * 0.5 + 0.75 + (TAU - 1.5) * (float(i) + rr(0.2, 0.8)) / float(n_s)      # none in the way he comes (+z)
		var near := i < n_s / 2 + 1
		var d := rf * rr(1.15, 1.45) if near else rr(4.6, 6.6)
		var h := hi * rr(0.36, 0.62) if near else rr(1.3, 3.0)
		var r0 := rr(0.75, 1.05) if near else rr(0.55, 0.85)
		var o := on(back.x + cos(a) * d, back.z + sin(a) * d, -0.12)
		clay(o, PackedVector2Array([Vector2(r0 * 1.6, 0.0), Vector2(r0 * 1.12, h * 0.14), Vector2(r0 * 0.92, h * 0.34), Vector2(r0 * 0.74, h * 0.56), Vector2(r0 * 0.52, h * 0.76), Vector2(r0 * 0.26, h * 0.92), Vector2(0.03, h)]),
			5, 0.20, Vector2(cos(a), sin(a)) * (-0.25 if near else 0.12) * h * 0.3, "termite", 18, rr(0.92, 1.06))
		if not near:
			_solid(o + Vector3(0, h * 0.4, 0), Vector3(r0 * 1.7, h * 0.8, r0 * 1.7), a)
	# ways in: three at the foot, and the chimneys it breathes by
	for i in 3:
		var a := PI * 0.5 + (float(i) - 1.0) * 0.85 + rr(-0.1, 0.1)
		var w := 1.25 if i == 1 else rr(0.6, 0.8)
		var o := on(back.x + cos(a) * rf * 1.62, back.z + sin(a) * rf * 1.62, 0.0)
		mouth(o, PI * 0.5 - a, w, w * 0.72, "termite", 0.20 if i == 1 else 0.13, 0.7)
	for i in 9:
		var a := r() * TAU
		var y := rr(2.6, hi * 0.62)
		var k := rf * lerpf(0.92, 0.55, (y - 2.2) / (hi * 0.66 - 2.2)) * 1.06
		var t := y / hi
		mouth(on(back.x, back.z) + Vector3(cos(a) * k + lean.x * t * t, y, sin(a) * k + lean.y * t * t), PI * 0.5 - a, rr(0.18, 0.34), rr(0.2, 0.4), "termitedark", 0.05, 0.15)
	# the pale caps that come up where they garden, and what the wind left of last year's wings
	for i in 15:
		var a := rr(0.1, PI - 0.1)
		var d := rf * 1.7 + rr(0.2, 1.8)
		_mushroom(on(back.x + cos(a) * d, back.z + sin(a) * d), rr(0.12, 0.34), rr(0.08, 0.20), "white")
	# dead wood going home, by roads
	var log_at := Vector3(5.4 if posmod(sd, 2) == 0 else -5.4, 0, 3.4)
	var lz := rr(0.4, 1.1)
	limb(PackedVector3Array([on(log_at.x - 1.9, log_at.z - lz, 0.28), on(log_at.x, log_at.z, 0.34), on(log_at.x + 1.8, log_at.z + lz, 0.22)]), PackedFloat32Array([0.34, 0.31, 0.20]), "dead", 8, 0.25)
	for k in 4:
		curve(on(log_at.x - 1.2 + k * 0.7, log_at.z, 0.45), on(log_at.x - 1.2 + k * 0.7 + rr(-0.3, 0.5), log_at.z + rr(-0.8, 0.8), rr(0.7, 1.4)), Vector3.ZERO, 0.08, 0.02, "dead", 5, 2)
	_solid(on(log_at.x, log_at.z, 0.35), Vector3(3.6, 0.7, 0.6), -atan2(lz, 1.85))
	var door := on(back.x, back.z + rf * 1.7)
	path(door, on(log_at.x * 0.86, log_at.z), 0.55, "termitedark", 0.8)
	path(door, on(-log_at.x * 1.6, 1.8), 0.42, "termitedark", 1.4)
	path(on(back.x - 1.8, back.z + rf * 1.4), on(-log_at.x * 0.7, -11.0), 0.38, "termitedark", 1.6)
	tufts(0.0, -2.0, 11.5, 10.5, 230, "drygrass" if land != "cold" else "heath", 0.7, "", 6.6)
	# who is out: workers on the roads, one at the log, two that watch the door
	var cleared := bool(state.get("cleared", false))
	if cleared:                                         # broken open: a side of the foot dug out and nobody on the roads
		for i in 14:
			var a := rr(0.4, 1.6)
			mass(on(back.x + cos(a) * rf * rr(1.6, 2.6), back.z + sin(a) * rf * rr(1.6, 2.6), 0.1), Vector3(rr(0.15, 0.4), rr(0.12, 0.3), rr(0.15, 0.4)), "termitedark", 0.5, 1.0, 0.0, 0.9, STONE)
	else:
		for i in 6:
			var w: PackedVector3Array = paths[posmod(i, 3)]
			var t := rr(0.15, 0.9)
			var p0 := along(w, t)
			var p1 := along(w, t + 0.05)
			var home := posmod(i, 2) == 0
			var f := (p0 - p1) if home else (p1 - p0)
			beast("giant_termite", Vector3(p0.x, 0.0, p0.z), atan2(f.x, f.z), "walk", "worker", rr(0.62, 0.85))
		beast("giant_termite", Vector3(log_at.x * 0.80, 0, log_at.z - 0.75), 0.3, "feed", "worker", 0.8)
		for e: float in [-1.0, 1.0]:
			beast("giant_termite", door + Vector3(e * 1.15, 0, 0.5), e * 0.35, "stand", "watch", 1.25)
	hooks["use"] = Vector3.ZERO
	hooks["mouth"] = door


# ------------------------------------------------------------------ the wolf den

## An old oak the wind threw: its root plate stands on edge like a wall, and under it, where the roots tore the bank open, the wolves
## have dug. The yard before it is trodden to dust by young ones, with what they gnaw; three trails go out from it.
func _wolf_den() -> void:
	var s := 1.0 if posmod(sd, 2) == 0 else -1.0
	var hw := rr(4.2, 5.0)
	var high := rr(1.75, 2.15)
	var cz := -4.6
	var gap := 0.62                                     # half the width of the way in
	var end_z := cz + 1.1
	var h := func(x: float, z: float) -> float:
		var q := Vector2(x / hw, (z - cz) / (3.3 if z < cz else 2.9))
		var d := q.length()
		if d >= 1.0:
			return 0.0
		var y := high * pow(1.0 - d * d, 0.75) * (1.0 + 0.16 * sin(x * 1.7 + float(posmod(sd, 7))) * cos(z * 1.3))
		if z > end_z:                                      # the trench the way in runs through
			var k := smoothstep(gap, gap + 0.55, absf(x))
			y *= k
		return y
	bank(-hw - 0.4, cz - 3.7, hw + 0.4, cz + 3.4, 0.42 if lod == NEAR else 0.9, h, _top(), "soil", 0.80)
	# before the hill's own front, which would hide it; earth and turf lie over it
	var front := end_z + 0.90
	mouth(on(0, front, 0.0), 0.0, 1.40, 1.02, "soil", 0.16, 0.34)
	mass(on(0, front - 0.42, 1.22), Vector3(1.15, 0.34, 0.52), "soil", 0.30, 0.95, 0.0, 0.85, STONE, -0.8, _top(), 0.70)
	_solid(on(0, front - 0.50, 0.55), Vector3(1.5, 1.1, 0.5))
	# the root plate, over and behind the mouth, and the trunk going away from it
	var pc := on(0.0, end_z - 0.75, 1.75)
	mass(pc + Vector3(0, 0.15, -0.1), Vector3(2.05, 1.75, 0.42), "soil", 0.42, 0.92, 0.0, 0.75, STONE)
	_solid(pc + Vector3(0, 0.2, -0.1), Vector3(3.6, 2.6, 0.7))
	for i in 21:
		var a := TAU * float(i) / 21.0 + rr(-0.12, 0.12)
		var l := rr(1.6, 2.5)
		var down := sin(a) < -0.25
		var e := pc + Vector3(cos(a) * l, sin(a) * l * 0.95, rr(0.15, 0.75))
		if down:                                           # the lower ones come down round the mouth like a grate
			e = on(cos(a) * (1.0 + r() * 1.3), end_z + rr(0.05, 0.75), rr(-0.1, 0.05))
			if absf(e.x) < 0.75:
				e.x = 0.85 * (1.0 if e.x >= 0.0 else -1.0)
		var o := pc + Vector3(cos(a) * 0.45, sin(a) * 0.4, 0.15)
		limb(PackedVector3Array([o, o.lerp(e, 0.4) + Vector3(0, rr(-0.1, 0.2), 0.32), o.lerp(e, 0.78) + Vector3(rr(-0.2, 0.2), rr(-0.15, 0.15), rr(0.05, 0.3)), e]),
			PackedFloat32Array([rr(0.17, 0.26), 0.13, 0.075, 0.02]), "bark", 6, 0.25, 0.4)
		if not down and posmod(i, 2) == 0:                    # rootlets hang from it
			for k in 2:
				var q := o.lerp(e, rr(0.5, 0.95))
				curve(q, q + Vector3(rr(-0.15, 0.15), -rr(0.3, 0.8), rr(0.0, 0.2)), Vector3.ZERO, 0.02, 0.006, "bark", 3, 2)
	var dir := Vector3(s * rr(0.45, 0.85), 0, -1.0).normalized()
	var trunk_pts := PackedVector3Array()
	var trunk_r := PackedFloat32Array()
	var length := rr(8.5, 10.5)
	for i in 8:
		var t := float(i) / 7.0
		var q := pc + dir * length * t
		q.y = gy(q.x, q.z) + lerpf(1.95, 0.55, minf(t * 1.25, 1.0)) + 0.12 * sin(t * 5.0)
		trunk_pts.append(q)
		trunk_r.append(lerpf(0.72, 0.30, t))
	limb(trunk_pts, trunk_r, "bark", 10, 0.14, 1.5)
	for i in range(1, 7):
		var q := trunk_pts[i]
		_solid(Vector3(q.x, gy(q.x, q.z) + (q.y - gy(q.x, q.z) + trunk_r[i]) * 0.5, q.z), Vector3(1.2, q.y - gy(q.x, q.z) + trunk_r[i], 1.6), atan2(dir.x, dir.z))
	for i in 7:                                         # its boughs, bare and broken
		var q := along(trunk_pts, 0.5 + 0.075 * float(i))
		var a := r() * TAU
		var out := (dir.cross(Vector3.UP) * cos(a) + Vector3.UP * absf(sin(a)) * 0.9 + dir * 0.5).normalized()
		var tip := q + out * rr(1.4, 2.8)
		tip.y = maxf(tip.y, gy(tip.x, tip.z) + 0.1)
		var pts := curve(q, tip, Vector3(0, 0.2, 0), 0.17, 0.05, "dead", 6, 4, 0.2)
		for k in 2:
			var w := along(pts, rr(0.4, 0.9))
			curve(w, w + (out + Vector3(rr(-0.8, 0.8), rr(0.0, 0.7), rr(-0.8, 0.8))) * rr(0.4, 0.9), Vector3.ZERO, 0.05, 0.012, "dead", 4, 2)
	for i in 9:
		_fern(trunk_pts[1 + posmod(i, 5)] + Vector3(rr(-0.3, 0.3), 0.45, rr(-0.3, 0.3)) if i < 4 else on(rr(-4.6, 4.6), cz + rr(-3.4, 1.0), 0.0) + Vector3(0, maxf(float(h.call(0.0, 0.0)), 0.0), 0), rr(0.6, 1.0))
	# the yard
	patch(0.0, -0.3, 3.3, 2.7, "trodden", 0.03, 4, 28, 0.25)
	path(on(0.4 * s, 1.4), on(5.5 * s, 9.5), 0.5, "trodden", 1.0, 0.11)
	path(on(-1.8, 0.0), on(-9.5, 3.5), 0.42, "trodden", 1.2, 0.10)
	path(on(1.8, -0.4), on(9.0, -3.5), 0.38, "trodden", 0.8, 0.10)
	litter(0.2, -0.2, 2.8, 2.1, 17, 0.42, "freshbone")
	litter(1.6 * s, -1.3, 0.7, 0.5, 6, 0.5, "oldbone")
	skull(on(-1.35 * s, -1.55), 0.5 * s, 0.75, "freshbone", 0.55)
	# last night's deer, what is left of it: ribs with something still on them
	_put(on(2.1 * s, 0.7), 0.6 * s, func() -> void:
		var sp := curve(Vector3(-0.55, 0.16, 0), Vector3(0.55, 0.13, 0), Vector3(0, 0.06, 0), 0.045, 0.035, "freshbone", 5, 5)
		for i in 6:
			var o := along(sp, 0.12 + 0.14 * float(i))
			curve(o, o + Vector3(0.05, rr(0.28, 0.36), 0.20), Vector3(0, 0.02, 0.14), 0.020, 0.012, "freshbone", 4, 4)
			curve(o, o + Vector3(0.03, -0.10, 0.36), Vector3(0, 0.05, 0.05), 0.020, 0.012, "gnawed", 4, 3)
		mass(Vector3(-0.1, 0.10, 0.10), Vector3(0.42, 0.10, 0.20), "gnawed", 0.5, 0.9, 0.0, 0.8, STONE)
		patch(0, 0.1, 0.8, 0.5, "gnawed", 0.035, 2, 12, 0.25, 0.8, "trodden"))
	if land == "cold":
		tufts(0, -2, 9, 8, 60, "heath", 0.3, "", 3.4)
	else:
		tufts(0, -1.5, 9.0, 8.5, 170, _green(), 0.38, "", 3.5)
	# the family: the old she-wolf lies by the way in, one keeps watch on the bank, the young play at killing
	if not bool(state.get("cleared", false)):
		beast("wolf", Vector3(-1.9 * s, 0, -1.3), 0.7 * s, "crouch", "old", 1.0)
		var wx := 2.4 * s
		beast("wolf", Vector3(wx, float(h.call(wx, cz + 0.4)), cz + 0.4), 0.2 * s, "alert", "watch", 1.05)
		if bool(state.get("young", true)):
			beast("wolf", Vector3(0.7 * s, 0, 0.5), 2.3 * s, "crouch", "young", 0.42)
			beast("wolf", Vector3(1.25 * s, 0, 0.05), -0.9 * s, "lunge", "young", 0.45)
			beast("wolf", Vector3(-0.5 * s, 0, -2.3), 0.1, "stand", "young", 0.40)
	rests = PackedVector3Array([Vector3(-3.1 * s, 0, 0.6), Vector3(3.0 * s, 0, -0.9), Vector3(-2.6 * s, 0, 2.0), Vector3(2.7 * s, 0, 1.7)])
	hooks["use"] = Vector3(0, 0, 2.6)
	hooks["mouth"] = on(0, front + 0.35)


# ------------------------------------------------------------------ the mammoth graveyard

## Where the old ones went, one after another, for longer than there have been people: the ground thaws, and gives them back a
## little each summer. Rib cages up to a man's chest in the peat, tusks like gates, one leg still standing. At the edge the ivory
## hunters have left a sledge and a sawn stump.
func _mammoth_graveyard() -> void:
	patch(0.0, -3.0, 13.0, 10.5, "peat", 0.03, 6, 40, 0.22)
	for i in 5:                                         # thaw water standing in the low places
		var a := TAU * float(i) / 5.0 + rr(-0.3, 0.3)
		var d := rr(4.6, 9.5)
		pool(on(cos(a) * d, -3.0 + sin(a) * d * 0.8, 0.045), rr(0.7, 1.7), rr(0.5, 1.1), 0.22, 16)
	# the old bull faces him: a gate of two tusks he can walk under
	_put(on(0.0, -6.2), rr(-0.15, 0.15), _mammoth.bind(1.25, 0.10, true, true))
	var spots := [Vector3(8.2, 0, -7.0), Vector3(-8.4, 0, -4.8), Vector3(-6.6, 0, -12.4), Vector3(6.4, 0, 2.6)]
	for i in 3 + posmod(sd, 2):
		var q: Vector3 = spots[i]
		_put(on(q.x + rr(-0.8, 0.8), q.z + rr(-0.8, 0.8)), atan2(-q.x, -q.z) + rr(-1.1, 1.1), _mammoth.bind(rr(0.72, 1.0) if i != 3 else 0.45, rr(0.25, 0.75), i != 1, false))
	# one leg stood while the rest of him went down
	var leg := on(-4.2, 1.6, -0.3)
	bone(leg, leg + Vector3(0.16, 1.55, 0.05), 0.15, "peatbone", 7)
	bone(leg + Vector3(0.16, 1.55, 0.05), leg + Vector3(-0.25, 2.75, 0.25), 0.17, "peatbone", 7)
	_solid(leg + Vector3(0, 1.4, 0), Vector3(0.5, 2.8, 0.5))
	litter(0.0, -3.0, 11.5, 9.0, 34, 0.9, "peatbone")
	# frost has pushed the peat up in ridges round it
	for i in 9:
		var a := TAU * (float(i) + rr(-0.2, 0.2)) / 9.0
		if absf(cos(a)) < 0.42 and sin(a) > 0.0:
			continue
		var q := Vector3(cos(a) * 12.2, 0, -3.0 + sin(a) * 10.2)
		var along_a := a + PI * 0.5
		var h := func(x: float, z: float) -> float:
			var u := (x - q.x) * cos(along_a) + (z - q.z) * sin(along_a)
			var w := -(x - q.x) * sin(along_a) + (z - q.z) * cos(along_a)
			return maxf(0.0, 0.85 * (1.0 - pow(u / 3.0, 2.0) - pow(w / 1.05, 2.0)))
		bank(q.x - 3.2, q.z - 3.2, q.x + 3.2, q.z + 3.2, 0.5, h, _top(), "peat", 0.86)
	_ivory_camp(on(9.2 * (1.0 if posmod(sd, 2) == 0 else -1.0), 7.0))
	tufts(0.0, -3.0, 14.5, 12.5, 170, "drygrass", 0.45, "white", 4.0)
	# they still come: a cow, her daughter and the calf, who touch the bones and go on; the way they take is as old as the place
	path(on(-2.0, -3.4), on(-15.0, 9.0), 1.5, "trodden", 1.6, 0.42)
	path(on(3.0, -5.0), on(15.0, -14.0), 1.3, "trodden", 1.6, 0.42)
	if not bool(state.get("cleared", false)) and bool(state.get("herd", true)):
		beast("mammoth", Vector3(-4.6, 0, -6.6), 1.35, "stand", "old", 1.0)
		beast("mammoth", Vector3(-8.2, 0, 1.4), 2.1, "graze", "old", 0.9)
		beast("mammoth", Vector3(-6.2, 0, -1.2), 1.7, "stand", "young", 0.42)
	hooks["use"] = Vector3.ZERO
	hooks["dig"] = on(2.0, -2.6)
	hooks["pray"] = on(0.0, -2.2)
	hooks["read"] = on(-3.2, 1.9)
	_done(on(2.0, -3.6), on(0.0, -3.4), on(-3.98, 1.72, 1.0), PI * 0.5)


## One of them, `s` its size, `deep` how far the peat still has it (of its height). Its head at +z.
func _mammoth(s: float, deep: float, tusks: bool, gate: bool) -> void:
	var dy := -deep * 1.9 * s
	var back := PackedVector3Array()
	var rs := PackedFloat32Array()
	for i in 11:
		var t := float(i) / 10.0
		back.append(Vector3(0.12 * sin(t * 4.0) * s, (1.55 + 0.75 * sin(PI * lerpf(0.10, 0.72, t))) * s + dy, lerpf(-2.7, 1.1, t) * s))
		rs.append((0.13 + 0.05 * sin(PI * t)) * s)
	limb(back, rs, "peatbone", 7, 0.30, 0.3)
	for i in 10:
		var q := (back[i] + back[i + 1]) * 0.5
		curve(q, q + Vector3(0, (0.20 + 0.34 * sin(PI * float(i) / 9.0)) * s, -0.16 * s), Vector3.ZERO, 0.085 * s, 0.03 * s, "peatbone", 5, 2)
	for i in 8:
		var o := along(back, 0.30 + 0.088 * float(i))
		var w := (0.92 + 0.30 * sin(PI * float(i) / 7.0)) * s
		for e: float in [-1.0, 1.0]:
			if posmod(i * 3 + int(e) + sd + int(s * 40.0), 11) == 4:
				continue
			var foot := Vector3(o.x + e * w * 0.62, -0.18, o.z + 0.34 * s)
			var top := maxf(o.y, 0.1)
			limb(PackedVector3Array([o + Vector3(e * 0.08 * s, 0, 0), Vector3(o.x + e * w * 0.70, top * 0.96, o.z + 0.08 * s), Vector3(o.x + e * w * 1.02, top * 0.62, o.z + 0.20 * s), Vector3(o.x + e * w * 0.96, top * 0.28, o.z + 0.30 * s), foot]),
				PackedFloat32Array([0.075, 0.085, 0.078, 0.065, 0.045]), "peatbone", 6, 0.14, 0.25)
	mass(Vector3(0, 1.62 * s + dy, -2.9 * s), Vector3(0.78, 0.46, 0.42) * s, "peatbone", 0.34, 0.96, 0.0, 0.95, STONE)
	_solid(Vector3(0, 0.8 * s, -0.6 * s), Vector3(1.7 * s, 1.6 * s, 3.4 * s))
	# the skull: a high dome with the hole in its brow that made men speak of one-eyed giants
	var hd := Vector3(0, maxf(1.45 * s + dy, 0.62 * s), 2.05 * s)
	mass(hd + Vector3(0, 0.34, -0.05) * s, Vector3(0.56, 0.72, 0.50) * s, "peatbone", 0.16, 1.02, 0.0, 1.0, STONE)
	mass(hd + Vector3(0, -0.10, 0.34) * s, Vector3(0.44, 0.40, 0.34) * s, "peatbone", 0.18, 1.0, 0.0, 1.0, STONE)
	mass(hd + Vector3(0, 0.26, 0.46) * s, Vector3(0.16, 0.13, 0.06) * s, "hollow", 0.1, 0.7, 0.0, 0.15, STONE)
	for e: float in [-1.0, 1.0]:
		mass(hd + Vector3(0.44 * e, 0.10, 0.20) * s, Vector3(0.09, 0.12, 0.13) * s, "hollow", 0.1, 0.7, 0.0, 0.15, STONE)
	_solid(hd + Vector3(0, 0.1 * s, 0.1 * s), Vector3(1.1, 1.6, 1.2) * s)
	if not tusks:
		return
	for e: float in [-1.0, 1.0]:                          # out, down, and round again to meet: not a straight tooth
		var o := hd + Vector3(0.26 * e, -0.34, 0.52) * s
		var pts := PackedVector3Array()
		var tr := PackedFloat32Array()
		var spread := 1.45 if gate else 0.95
		var sawn := not gate and e > 0.0 and bool(state.get("looted", false))
		for i in 13:
			var t := float(i) / 12.0
			if sawn and t > 0.35:
				break
			pts.append(o + Vector3(e * spread * sin(PI * minf(t * 0.86, 0.80)) * 1.05, -0.42 * sin(PI * minf(t * 1.55, 1.0)) + (2.25 if gate else 1.45) * pow(maxf(t - 0.32, 0.0) / 0.68, 1.35), 2.7 * sin(PI * 0.60 * t)) * s)
			pts[i].y = maxf(pts[i].y, 0.10)
			tr.append(lerpf(0.155, 0.03, pow(t, 1.5)) * s)
		limb(pts, tr, "ivory", 8, 0.05, 0.15)
		if gate:
			_solid(Vector3(pts[5].x, 0.7, pts[5].z), Vector3(0.5, 1.4, 0.9))


## The ivory hunters' leavings: a sledge with two tusks roped to it, a saw across a third, the ash of their fire.
func _ivory_camp(at_p: Vector3) -> void:
	_put(at_p, atan2(-at_p.x, -at_p.z) + 0.5, func() -> void:
		for e: float in [-1.0, 1.0]:
			curve(Vector3(0.42 * e, 0.10, -1.1), Vector3(0.42 * e, 0.42, 1.35), Vector3(0, -0.16, 0), 0.055, 0.04, "wood", 5, 5)
		for k in 6:
			box(Vector3(0, 0.27, -0.9 + 0.36 * float(k)), Vector3(1.05, 0.05, 0.16), "plank", rr(-0.05, 0.05))
		if not bool(state.get("looted", false)):
			for e: float in [-1.0, 1.0]:
				curve(Vector3(0.22 * e, 0.40, -1.2), Vector3(0.30 * e, 0.62, 1.3), Vector3(0.24 * e, 0.12, 0), 0.10, 0.03, "ivory", 7, 7)
			for k in 3:
				rope(Vector3(-0.52, 0.30, -0.7 + 0.7 * float(k)), Vector3(0.52, 0.30, -0.7 + 0.7 * float(k)), -0.30, 0.02)
		_solid(Vector3(0, 0.35, 0), Vector3(1.2, 0.7, 2.6))
		for q: Vector3 in [Vector3(1.7, 0, 0.2), Vector3(2.7, 0, 0.6)]:                    # the horse a tusk lies on to be cut
			for e: float in [-1.0, 1.0]:
				bough(q + Vector3(0.0, 0, 0.35 * e), q + Vector3(0.0, 0.8, -0.18 * e), 0.05, 0.045, "wood", 5)
		curve(Vector3(1.35, 0.62, 0.05), Vector3(3.2, 0.72, 0.8), Vector3(0.0, 0.16, 0.1), 0.12, 0.05, "ivory", 7, 7)
		box(Vector3(2.2, 0.86, 0.38), Vector3(0.02, 0.16, 0.9), "iron", 0.35, 0.0, 0.10, 1.0, STONE)      # theme-lint: ok (a group of the palette file)
		box(Vector3(2.35, 0.95, 0.82), Vector3(0.05, 0.10, 0.18), "wood", 0.35)
		_solid(Vector3(2.2, 0.45, 0.4), Vector3(1.6, 0.9, 1.0), -0.4)
		patch(0.4, 2.6, 0.55, 0.5, "ash", 0.04, 2, 12)
		for k in 7:
			var a := TAU * float(k) / 7.0
			mass(Vector3(0.4 + cos(a) * 0.55, 0.07, 2.6 + sin(a) * 0.5), Vector3(0.15, 0.12, 0.14), "stone", 0.4, 0.9, 0.0, 0.9, STONE))


# ------------------------------------------------------------------ the fossil bed

## A hill cut open by the rain: clay in stripes of rose, cream and green, and in its face, pressed flat, something with a neck as
## long as a house that nobody has seen alive. A scholar has pegged it out in squares with string.
func _fossil_bed() -> void:
	var high := rr(3.5, 4.3)
	var s := 1.0 if posmod(sd, 2) == 0 else -1.0
	var face := -3.4
	var h := func(x: float, z: float) -> float:
		var ends := 1.0 - pow(absf(x) / 9.4, 3.2)
		if ends <= 0.0:
			return 0.0
		var gully := 0.55 * pow(absf(sin(x * 0.62 + float(posmod(sd, 11)))), 5.0)
		var front := (face - gully - z) / 2.7                   # 0 at its foot, 1 at its brow
		var up := smoothstep(-0.02, 1.0, front)
		var down := smoothstep(-10.6, -6.6, z)
		var y := high * up * down * ends * (0.90 + 0.14 * sin(x * 0.5 + 1.0))
		return y if y > 0.05 else 0.0
	var beds := func(x: float, y: float, z: float) -> String:
		var yy := y + 0.10 * x * 0.35 + 0.08 * sin(x * 0.7)       # the stripes dip, as all of them do
		return ["bedrose", "beddust", "bedgreen", "beddust", "bedbrown", "beddust", "bedrose"][posmod(int(floorf(yy / 0.56)), 7)]
	bank(-9.6, -10.8, 9.6, face + 0.6, 0.55 if lod == NEAR else 1.0, h, _top(), "bedrose", 0.93, true, beds, 0.19 if lod == NEAR else 0.45)
	# the beast, lying in the slope: each piece set on the face where it is
	var on_face := func(x: float, up: float) -> Vector3:
		var z := face - 0.15
		var want := up
		for k in 24:
			if float(h.call(x, z)) >= want:
				break
			z -= 0.12
		return Vector3(x, gy(x, z) + float(h.call(x, z)) + 0.05, z + 0.03)
	var sp := PackedVector3Array()
	var sr := PackedFloat32Array()
	for i in 25:
		var t := float(i) / 24.0
		var up := 1.0 + 0.55 * sin(t * PI * 1.15 + 0.2) + (1.35 * pow(maxf(t - 0.62, 0.0) / 0.38, 1.6))
		sp.append(on_face.call(s * lerpf(-6.6, 5.4, t), minf(up, high * 0.86)))
		sr.append(lerpf(0.05, 0.17, sin(PI * clampf(t * 1.25, 0.0, 1.0))) + 0.03)
	for i in 24:
		var q := (sp[i] + sp[i + 1]) * 0.5
		mass(q, Vector3(0.21, sr[i] * 1.25, 0.12), "fossil", 0.25, 1.0, 0.0, 1.0, STONE)
		curve(q, (on_face.call(q.x - s * 0.08, float(h.call(q.x, q.z)) + sr[i] + 0.26) as Vector3), Vector3.ZERO, 0.05, 0.03, "fossil", 4, 2)
	for i in 9:
		var q := along(sp, 0.30 + 0.036 * float(i))
		var l := 1.05 * sin(PI * lerpf(0.25, 0.85, float(i) / 8.0))
		var e: Vector3 = on_face.call(q.x - s * 0.35, maxf(float(h.call(q.x, q.z)) - l, 0.12))
		curve(q, e, Vector3(s * 0.16, 0.0, 0.10), 0.065, 0.04, "fossil", 5, 4)
	for k: float in [0.30, 0.58]:                         # its paddles
		var q := along(sp, k)
		for j in 5:
			var e: Vector3 = on_face.call(q.x - s * (0.9 + 0.26 * float(j)) + s * 0.3, maxf(float(h.call(q.x, q.z)) - 0.95 + 0.12 * float(j), 0.10))
			curve(q + Vector3(0, -0.15, 0.03), e, Vector3(0, -0.1, 0.12), 0.07, 0.025, "fossil", 5, 4)
	var hd: Vector3 = on_face.call(s * 5.95, float(h.call(sp[24].x, sp[24].z)) + 0.05)
	mass(hd, Vector3(0.52, 0.26, 0.17), "fossil", 0.18, 1.02, 0.0, 1.0, STONE)
	mass(hd + Vector3(s * 0.45, -0.06, 0.02), Vector3(0.34, 0.13, 0.12), "fossil", 0.18, 1.0, 0.0, 1.0, STONE)
	mass(hd + Vector3(s * 0.04, 0.07, 0.15), Vector3(0.09, 0.09, 0.05), "hollow", 0.1, 0.8, 0.0, 0.2, STONE)
	# snail stones as big as wheels, washed out and rolled to the foot
	for i in 5:
		var x := rr(-7.5, 7.5)
		if absf(x) < 1.6:
			x += 2.6 * signf(x + 0.01)
		if absf(x - s * 3.3) < 1.5:                         # where visitors dig
			x = -x
		_put(on(x, face + rr(0.4, 1.6), 0.18), r() * TAU, _snail_stone.bind(rr(0.26, 0.55), rr(0.5, 1.2)))
	for i in 26:
		mass(on(rr(-8.5, 8.5), face + rr(-0.1, 1.5), 0.05), Vector3(rr(0.08, 0.3), rr(0.06, 0.2), rr(0.08, 0.26)), ["clayrose", "cream", "claygreen"][posmod(i, 3)], 0.5, 1.0, 0.0, 0.9, STONE)
	# the dig: pegs and string over the ribs' foot, a cloth on poles, crates in straw, a table with drawings
	var dug := bool(state.get("looted", false))
	for i in 6:
		for j in 3:
			var q := on(-s * 3.4 + 1.1 * float(i) * s, face + 0.45 + 0.9 * float(j))
			limb(PackedVector3Array([q - Vector3(0, 0.1, 0), q + Vector3(0, 0.42, 0)]), PackedFloat32Array([0.025, 0.02]), "wood", 4)
			if i > 0:
				rope(q + Vector3(-1.1 * s, 0.36, 0), q + Vector3(0, 0.36, 0), 0.03, 0.007, "linen", 3)
			if j > 0:
				rope(q + Vector3(0, 0.36, -0.9), q + Vector3(0, 0.36, 0), 0.02, 0.007, "linen", 3)
	_put(on(-s * 6.2, 0.6), 0.25 * s, func() -> void:
		for q: Vector3 in [Vector3(-1.2, 0, -0.9), Vector3(1.2, 0, -0.9), Vector3(-1.2, 0, 0.9), Vector3(1.2, 0, 0.9)]:
			limb(PackedVector3Array([q - Vector3(0, 0.2, 0), q + Vector3(0, 2.05 if q.z > 0 else 2.35, 0)]), PackedFloat32Array([0.045, 0.04]), "wood", 5)
			_solid(q + Vector3(0, 1.0, 0), Vector3(0.16, 2.0, 0.16))
		cloth(Vector3(1.45, 2.38, -1.1), Vector3(-1.45, 2.38, -1.1), Vector3(-1.5, 2.02, 1.2), Vector3(1.5, 2.02, 1.2), "linen", -0.12, 8, 0.12)
		box(Vector3(0, 0.76, 0.1), Vector3(1.7, 0.06, 0.8), "plank")
		for e: float in [-0.75, 0.75]:
			box(Vector3(e, 0.37, 0.1), Vector3(0.08, 0.74, 0.6), "wood")
		_solid(Vector3(0, 0.4, 0.1), Vector3(1.7, 0.8, 0.8))
		box(Vector3(-0.35, 0.80, 0.1), Vector3(0.6, 0.012, 0.42), "linen", 0.1)
		if not dug:
			skull(Vector3(0.45, 0.80, 0.1), 0.6, 0.55, "fossil", 0.0)
		for k in 3:
			box(Vector3(-s * (1.25 + 0.1 * float(k)), 0.25 + (0.5 if k == 2 else 0.0), -0.4 + 0.75 * float(posmod(k, 2))), Vector3(0.62, 0.48, 0.62), "plank", rr(-0.2, 0.2))
		_solid(Vector3(-s * 1.25, 0.4, 0.0), Vector3(1.0, 0.9, 1.4))      # hard by the table, away from the dig: no gap to be caught in
		bough(Vector3(s * 1.5, 0.0, 0.7), Vector3(s * 1.25, 1.1, 0.75), 0.03, 0.03, "wood", 5))
	tufts(0.0, -1.0, 12.5, 9.5, 120, "drygrass", 0.4, "", 5.6)
	# lizards sun themselves on it; a kite has its nest at the brow
	for i in 3:
		var x := rr(-7.0, 7.0)
		var q: Vector3 = on_face.call(x, rr(0.6, 1.8))
		beast("wild_lizard", Vector3(q.x, q.y - gy(q.x, q.z), q.z), r() * TAU, "stand", "old", rr(0.8, 1.1))
	var brow := Vector3(-s * 4.4, 0, -7.4)
	brow.y = float(h.call(brow.x, brow.z))
	for i in 16:
		var a := TAU * float(i) / 16.0 + r()
		curve(on(brow.x + cos(a) * 0.45, brow.z + sin(a) * 0.45, brow.y + 0.08 + 0.1 * r()), on(brow.x + cos(a + 1.5) * 0.5, brow.z + sin(a + 1.5) * 0.5, brow.y + 0.14 + 0.1 * r()), Vector3.ZERO, 0.022, 0.012, "dead", 3, 2)
	beast("wild_kite", brow + Vector3(0, 0.2, 0), 0.4, "stand", "old", 1.0)
	hooks["use"] = Vector3.ZERO
	hooks["dig"] = on(s * 3.3, face + 2.0)
	hooks["pray"] = on(s * 5.4, face + 2.3)
	hooks["read"] = on(-s * 6.2, 1.9)
	_done(on(s * 3.3, face + 1.0), on(s * 5.4, face + 1.5), on(-s * 5.75, 0.9, 0.82), 0.0)


## A snail of the old sea: a coil of ribs, lying or half on its edge.
func _snail_stone(rad: float, tip: float) -> void:
	var pts := PackedVector3Array()
	var rs := PackedFloat32Array()
	for i in 26:
		var t := float(i) / 25.0
		var a := t * TAU * 2.6
		var d := rad * lerpf(0.10, 1.0, pow(t, 1.1))
		pts.append(Vector3(cos(a) * d, sin(a) * d * sin(tip) + rad * 0.55 * sin(tip), sin(a) * d * cos(tip)))
		rs.append(rad * lerpf(0.05, 0.24, t) * (1.12 if posmod(i, 2) == 0 else 0.90))
	limb(pts, rs, "fossil", 6, 0.05)


# ------------------------------------------------------------------ the monster lair

## A leaning slab over a hole, and the ground before it that nothing grows on any more: a wallow, trees rubbed to the wood as high as
## a man can reach, a cart that did not get past. Whose it is, is told by who stands there (`state.species`).
func _monster_lair() -> void:
	var s := 1.0 if posmod(sd, 2) == 0 else -1.0
	var hw := rr(5.0, 5.8)
	var high := rr(2.6, 3.3)
	var cz := -6.4
	var end_z := -4.6
	var h := func(x: float, z: float) -> float:
		var d := Vector2(x / hw, (z - cz) / (3.3 if z < cz else 3.5)).length()
		if d >= 1.0:
			return 0.0
		var y := high * pow(1.0 - d * d, 0.7) * (1.0 + 0.12 * sin(x * 1.3 + float(posmod(sd, 7))) * cos(z * 1.1))
		if z > end_z:
			y *= smoothstep(1.35, 2.15, absf(x))
		return y
	bank(-hw - 0.4, cz - 3.7, hw + 0.4, cz + 4.0, 0.5 if lod == NEAR else 1.0, h, _top(), "soil", 0.80)
	var front := end_z + 1.05
	mouth(on(0, front), 0.0, 2.9, 2.05, "stone", 0.22, 0.40)
	mass(on(0, front - 0.75, 2.30), Vector3(2.3, 0.62, 0.95), "soil", 0.25, 0.95, 0.0, 0.85, STONE, -0.8, _top(), 0.70)
	_solid(on(0, front - 0.65, 1.1), Vector3(3.0, 2.2, 0.6))
	# the slab that makes the roof, on two that hold it
	for e: float in [-1.0, 1.0]:
		mass(on(e * rr(1.95, 2.2), end_z + 0.55, 1.15), Vector3(0.66, 1.75, 0.95), "stone", 0.34, 0.95, 0.0, 0.9, STONE, -0.9, "moss", 0.62)
		_solid(on(e * 2.05, end_z + 0.35, 1.0), Vector3(1.0, 2.2, 1.4))
	_put(on(0.1 * s, end_z + 0.35, 2.62), 0.06 * s, func() -> void:
		mass(Vector3(0, 0.05, 0), Vector3(3.0, 0.66, 1.75), "stone", 0.30, 0.95, 0.0, 0.95, STONE, -0.5, "moss", 0.80)
		mass(Vector3(-1.5 * s, -0.12, 0.5), Vector3(1.3, 0.46, 1.1), "stone", 0.34, 0.88, 0.0, 0.9, STONE, -0.6, "moss", 0.85))
	for i in 9:
		var a := rr(0.0, TAU)
		var q := Vector3(cos(a) * rr(3.6, 5.6), 0, cz + 1.0 + sin(a) * 3.4)
		mass(on(q.x, q.z, float(h.call(q.x, q.z)) + 0.15), Vector3(rr(0.35, 0.8), rr(0.3, 0.65), rr(0.35, 0.7)), "stone", 0.4, 0.95, 0.0, 0.9, STONE, -0.6, "moss", 0.6)
	# the yard, the wallow
	patch(0.0, 0.2, 5.6, 4.6, "trodden", 0.03, 5, 34, 0.25)
	patch(-3.6 * s, 1.3, 1.9, 1.4, "mud", 0.045, 4, 24, 0.2, 1.0, "trodden")
	pool(on(-3.6 * s, 1.35, 0.062), 1.05, 0.70, 0.2, 18)
	for i in 10:
		var a := TAU * float(i) / 10.0
		mass(on(-3.6 * s + cos(a) * 1.85, 1.3 + sin(a) * 1.35, 0.03), Vector3(rr(0.25, 0.5), rr(0.08, 0.17), rr(0.2, 0.4)), "mud", 0.5, 1.0, 0.0, 0.85, STONE)
	# rubbed trees: bark below and above, bare bright wood between, with the marks of tusks in it
	for i in 3:
		var a: float = [0.35, 2.55, -0.25][i]
		var o := on(cos(a) * 5.7 * s, 0.4 + sin(a) * 3.8, -0.15)
		var snapped := i == 1
		var top := rr(3.0, 3.8) if snapped else rr(6.2, 7.8)
		var lean := Vector3(rr(-0.4, 0.4), 0, rr(-0.4, 0.4))
		var up := func(y: float) -> Vector3: return o + Vector3(0, y, 0) + lean * pow(y / top, 1.4) + Vector3(0.07 * sin(y * 2.1 + float(i)), 0, 0.07 * cos(y * 1.7))
		limb(PackedVector3Array([o, up.call(0.25), up.call(0.6)]), PackedFloat32Array([0.44, 0.30, 0.26]), "bark", 9, 0.22, 0.8)
		limb(PackedVector3Array([up.call(0.55), up.call(0.95), up.call(1.4), up.call(1.8), up.call(2.05)]), PackedFloat32Array([0.225, 0.19, 0.175, 0.195, 0.215]), "wood", 9, 0.10)
		if snapped:                                            # leaned on once too often
			limb(PackedVector3Array([up.call(2.0), up.call(2.6), up.call(top)]), PackedFloat32Array([0.25, 0.23, 0.19]), "bark", 9, 0.2, 0.4)
			for k in 7:
				var b := TAU * float(k) / 7.0
				var q: Vector3 = up.call(top) + Vector3(cos(b), 0, sin(b)) * 0.12
				curve(q - Vector3(0, 0.1, 0), q + Vector3(cos(b) * 0.05, rr(0.2, 0.6), sin(b) * 0.05), Vector3.ZERO, 0.06, 0.008, "wood", 4, 2)
			var fell: Vector3 = up.call(top - 0.1)
			var tip := on(o.x + 1.6 * signf(o.x), o.z - 2.4, 0.22)
			limb(PackedVector3Array([fell, fell.lerp(tip, 0.5) + Vector3(0, 0.1, 0), tip]), PackedFloat32Array([0.18, 0.13, 0.05]), "bark", 7, 0.2)
			for k in 5:
				var q := fell.lerp(tip, 0.45 + 0.11 * float(k))
				curve(q, q + Vector3(rr(-0.8, 0.8), rr(0.1, 0.8), rr(-0.6, 0.3)), Vector3.ZERO, 0.05, 0.01, "dead", 4, 2)
		else:
			limb(PackedVector3Array([up.call(2.0), up.call(3.2), up.call(4.6), up.call(top)]), PackedFloat32Array([0.25, 0.20, 0.13, 0.05]), "bark", 9, 0.16, 0.4)
			for k in 5:
				var y := lerpf(0.52, 0.86, float(k) / 4.0) * top
				var b := TAU * float(k) * 0.38 + r()
				var e: Vector3 = up.call(y) + Vector3(cos(b), 0.55, sin(b)) * rr(0.9, 1.5)
				bough(up.call(y), e, 0.08, 0.025, "bark", 5, -0.1, 3)
				crown(e, Vector3(1.0, 0.72, 1.0) * rr(0.9, 1.2), "leaf" if land != "cold" else "needlegreen" if has("needlegreen") else "leaf", 5.0, 0.30)
			crown(up.call(top - 0.3), Vector3(1.35, 1.0, 1.35), "leaf", 5.0, 0.30)
		for k in 9:                                            # what their tusks did to it
			var b := r() * TAU
			var y := rr(0.75, 1.85)
			box((up.call(y) as Vector3) + Vector3(cos(b), 0, sin(b)) * 0.185, Vector3(0.03, rr(0.2, 0.45), 0.03), "gnawed", -b, rr(-0.3, 0.3))
		_solid(o + Vector3(0, 1.4, 0), Vector3(0.5, 2.8, 0.5))
	# the cart that did not get past
	_put(on(4.3 * s, 2.6), 0.9 * s, func() -> void:
		for k in 4:
			box(Vector3(-0.42 + 0.28 * float(k), 0.42 + 0.05 * float(k), 0), Vector3(0.24, 0.05, 1.9 - 0.3 * float(posmod(k, 2))), "plank", rr(-0.06, 0.06), 0.30)
		for q: Vector3 in [Vector3(0.62, 0.52, 0.5), Vector3(-0.75, 0.10, -0.7)]:
			var flat := q.y < 0.3
			for j in 12:
				var a := TAU * float(j) / 12.0
				var b := TAU * float(j + 1) / 12.0
				if j == 4 and flat:
					continue
				var u0 := Vector3(0.0, sin(a), cos(a)) if not flat else Vector3(cos(a), 0.05, sin(a))
				var u1 := Vector3(0.0, sin(b), cos(b)) if not flat else Vector3(cos(b), 0.05, sin(b))
				bough(q + u0 * 0.5, q + u1 * 0.5, 0.045, 0.045, "wood", 4)
				if posmod(j, 2) == 0:
					bough(q, q + u0 * 0.5, 0.026, 0.024, "wood", 4)
		cloth(Vector3(-0.3, 0.75, -0.8), Vector3(0.5, 0.85, -0.7), Vector3(0.9, 0.06, -1.3), Vector3(-0.3, 0.05, -1.5), "linen", 0.08, 5, 0.06)
		_solid(Vector3(0, 0.4, 0), Vector3(1.3, 0.8, 1.9)))
	litter(0.0, -0.6, 4.4, 3.2, 20, 0.55, "oldbone")
	skull(on(1.5 * s, -2.5), -0.4 * s, 0.9, "oldbone", 0.0)
	path(on(0.6, 2.8), on(4.0 * s, 12.0), 0.95, "trodden", 1.2, 0.20)
	path(on(-3.0 * s, 2.6), on(-12.0 * s, 6.5), 0.7, "trodden", 1.2, 0.18)
	tufts(0.0, -2.0, 11.0, 10.0, 170, _green(), 0.40, "", 5.6)
	if not bool(state.get("cleared", false)):
		var sp := String(state.get("species", "dire_boar"))
		beast(sp, Vector3(0.5 * s, 0, -2.0), 0.25 * s, "notice", "old", 1.0)
		if bool(state.get("young", true)):
			for i in 4:
				beast(sp, Vector3((1.6 + 0.55 * float(i)) * s, 0, -0.5 + 0.35 * float(posmod(i, 3))), 0.6 * s + 0.4 * float(i), ["feed", "walk", "stand", "feed"][i], "young", rr(0.26, 0.32))
	rests = PackedVector3Array([Vector3(-1.9 * s, 0, -1.4), Vector3(3.4 * s, 0, -1.8), Vector3(-1.2 * s, 0, 2.2), Vector3(3.0 * s, 0, 0.6), Vector3(0.9 * s, 0, 3.4)])
	hooks["use"] = Vector3(0, 0, 2.4)
	hooks["mouth"] = on(0, front + 0.35)


# ------------------------------------------------------------------ the bone pit

## A gully with one way in, where whatever hunts here brings what it has killed and eats it out of the wind. The bottom of the heap
## is brown and sunk, the middle grey, the top white, and the newest is not bare yet. A dead tree over it is never without birds.
func _bone_pit() -> void:
	var s := 1.0 if posmod(sd, 2) == 0 else -1.0
	var high := rr(2.2, 2.8)
	var h := func(x: float, z: float) -> float:            # a horseshoe of banks open to +z
		var q := Vector2(x / 1.16, z + 4.6)
		var a := atan2(q.x, q.y)
		var d := q.length()
		var open := smoothstep(0.42, 0.95, absf(a) + 0.10 * sin(x * 2.0))
		var y := high * open * pow(maxf(0.0, 1.0 - pow((d - 5.0) / 2.15, 2.0)), 0.75) * (0.86 + 0.18 * sin(a * 3.0 + float(posmod(sd, 7))))
		return y if y > 0.04 else 0.0
	bank(-9.0, -12.4, 9.0, 3.4, 0.5 if lod == NEAR else 1.0, h, _top(), "soil", 0.84)
	patch(0.0, -3.6, 3.7, 3.9, "trodden", 0.03, 5, 30, 0.2)
	patch(0.0, -5.2, 2.5, 2.0, "soil", 0.045, 4, 24, 0.25, 0.7, "trodden")
	# the heap: three ages of it
	for ring: Array in [["bonedeep", 34, 2.7, 0.05, 0.9], ["oldbone", 40, 2.0, 0.30, 0.8], ["freshbone", 26, 1.2, 0.58, 0.7]]:
		for i in int(ring[1]):
			var a := r() * TAU
			var d := sqrt(r()) * float(ring[2])
			var y := float(ring[3]) + 0.42 * maxf(0.0, 1.0 - d / 2.4) * (0.4 + r())
			var o := on(cos(a) * d * 1.15, -5.6 + sin(a) * d * 0.85, y)
			var yaw := r() * TAU
			var l := float(ring[4]) * rr(0.5, 1.15)
			var e := o + Vector3(cos(yaw), rr(-0.35, 0.35), sin(yaw)) * l
			e.y = maxf(e.y, gy(e.x, e.z) + 0.04)
			if posmod(i, 3) == 0:
				curve(o, e, Vector3(0, l * 0.28, 0), 0.036, 0.018, String(ring[0]), 4, 4)
			else:
				bone(o, e, rr(0.030, 0.052), String(ring[0]), 5)
	mass(on(0, -5.6, 0.05), Vector3(2.5, 0.52, 1.9), "bonedeep", 0.4, 0.8, 0.0, 0.7, STONE, -0.2)
	_solid(on(0, -5.6, 0.4), Vector3(3.2, 0.8, 2.4))
	for i in 6:
		var a := r() * TAU
		skull(on(cos(a) * rr(0.6, 2.4), -5.6 + sin(a) * 1.7, rr(0.35, 0.6)), r() * TAU, rr(0.55, 1.0), "freshbone" if posmod(i, 2) == 0 else "oldbone", 0.45 if posmod(i, 3) != 1 else 0.0)
	# the dead tree that hangs over, and who sits in it
	var tx := -5.2 * s
	var tz := -6.0
	var ty := float(h.call(tx, tz))
	var foot := on(tx, tz, ty - 0.3)
	var tr := curve(foot, foot + Vector3(1.9 * s, 4.3, 0.9), Vector3(-0.5 * s, 0.2, 0), 0.34, 0.09, "dead", 8, 7, 0.2)
	_solid(foot + Vector3(0.1 * s, 1.0, 0.1), Vector3(0.6, 2.0, 0.6))
	for i in 6:
		var q := along(tr, 0.42 + 0.10 * float(i))
		var a := r() * TAU
		var e := q + Vector3(cos(a) * 1.0 + 0.7 * s, rr(0.2, 1.0), sin(a)) * rr(0.8, 1.5)
		var b := curve(q, e, Vector3(0, -0.1, 0), 0.11, 0.025, "dead", 5, 4, 0.2)
		for k in 2:
			var w := along(b, rr(0.4, 0.85))
			curve(w, w + Vector3(rr(-0.6, 0.6), rr(0.1, 0.6), rr(-0.6, 0.6)), Vector3.ZERO, 0.035, 0.010, "dead", 4, 2)
		if i < 4:
			beast("crow", Vector3(e.x, e.y - gy(e.x, e.z), e.z), r() * TAU, "perch", "bird", rr(0.95, 1.15))
	path(on(0.0, -1.0), on(2.5 * s, 10.5), 0.75, "trodden", 1.0, 0.13)
	path(on(2.0, 1.0), on(-9.0 * s, 8.5), 0.5, "trodden", 1.4, 0.12)
	litter(0.0, -0.8, 2.4, 2.6, 16, 0.5, "freshbone")
	tufts(0.0, -4.0, 11.0, 10.0, 150, _green(), 0.36, "", 6.2)
	if not bool(state.get("cleared", false)):
		var sp := String(state.get("species", "carrion_hound"))
		beast(sp, Vector3(1.9 * s, 0, -3.5), PI - 0.5 * s, "feed", "old", 1.0)
		beast(sp, Vector3(-2.3 * s, 0, -2.9), 0.5 * s, "notice", "watch", 1.0)
		beast(sp, Vector3(-0.8 * s, 0, -3.2), 2.8, "feed", "old", 0.9)
	rests = PackedVector3Array([Vector3(-2.6 * s, 0, -0.9), Vector3(2.7 * s, 0, -1.2), Vector3(-1.5 * s, 0, 1.6), Vector3(3.0 * s, 0, 1.5)])
	hooks["use"] = Vector3(0, 0, 0.6)
	hooks["mouth"] = on(0, -2.6)
