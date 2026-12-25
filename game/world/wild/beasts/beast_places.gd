class_name BeastPlaces
extends "res://world/wild/beasts/beast_fossils.gd"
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

var _ribs := {}                        # the dragon's whole ribs on the left hand: pair -> [points, radii]


## Call once on the main thread before a worker asks (it reads files).
static func groups() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var base := ScenicPieces.groups()
	zzt = LoadTrace.zz(zzt, "beast_places.gd groups:29")
	_lock.lock()
	zzt = LoadTrace.zz(zzt, "beast_places.gd groups:30")
	if _groups.is_empty():
		var g2 := base.duplicate()
		var raw: Variant = ThemeData.load_json(PALETTE_REL)
		g2.merge((raw as Dictionary).get("pieces", {}) if raw is Dictionary else {}, true)
		_groups = g2
		_lamp = Color.html(String((raw as Dictionary).get("lamp", "ffffff"))) if raw is Dictionary else Color.WHITE
	zzt = LoadTrace.zz(zzt, "beast_places.gd groups:36")
	_lock.unlock()
	zzt = LoadTrace.zz(zzt, "beast_places.gd groups:37")
	return _groups


static func grow(id: String, key: int, p_ground := Callable(), p_state := {}, p_land := "temperate", level := 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not IDS.has(id):
		return {}
	zzt = LoadTrace.zz(zzt, "beast_places.gd grow:43")
	var m := BeastPlaces.new()
	zzt = LoadTrace.zz(zzt, "beast_places.gd grow:44")
	m.sd = key
	zzt = LoadTrace.zz(zzt, "beast_places.gd grow:45")
	m.lod = level
	zzt = LoadTrace.zz(zzt, "beast_places.gd grow:46")
	m.ground = p_ground
	zzt = LoadTrace.zz(zzt, "beast_places.gd grow:47")
	m.state = p_state
	zzt = LoadTrace.zz(zzt, "beast_places.gd grow:48")
	m.land = p_land
	zzt = LoadTrace.zz(zzt, "beast_places.gd grow:49")
	m.set_groups(groups())
	zzt = LoadTrace.zz(zzt, "beast_places.gd grow:50")
	if p_state.has("land"):
		m.set_groups({"land": p_state["land"]})
	zzt = LoadTrace.zz(zzt, "beast_places.gd grow:52")
	m.stream(500)
	zzt = LoadTrace.zz(zzt, "beast_places.gd grow:53")
	m.call("_" + id)
	zzt = LoadTrace.zz(zzt, "beast_places.gd grow:54")
	m._count(int(p_state.get("n", -1)))
	zzt = LoadTrace.zz(zzt, "beast_places.gd grow:55")
	var out := m.result()
	zzt = LoadTrace.zz(zzt, "beast_places.gd grow:56")
	out.merge({"solids": m.solids, "faces": m.faces, "beasts": m.beasts, "paths": m.paths, "hooks": m.hooks, "lamps": m.lamps, "trees": m.trees, "water": m.still, "plan": m.plan})
	zzt = LoadTrace.zz(zzt, "beast_places.gd grow:57")
	return out


## The den's own count of grown ones (-1: nobody counted): no more bodies than there are beasts, and more than the
## form draws by itself, lying where there is room for them.
func _count(left: int) -> void:
	var zzt := Time.get_ticks_usec()
	if left < 0:
		return
	zzt = LoadTrace.zz(zzt, "beast_places.gd _count:65")
	var grown := beasts.filter(func(b: Dictionary) -> bool: return String(b["role"]) in ["old", "watch"] and not BeastHome.CALM.has(String(b["species"])))
	zzt = LoadTrace.zz(zzt, "beast_places.gd _count:66")
	if grown.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "beast_places.gd _count:68")
	for i in range(left, grown.size()):
		beasts.erase(grown[i])
	zzt = LoadTrace.zz(zzt, "beast_places.gd _count:70")
	for i in mini(left - grown.size(), rests.size()):
		var like: Dictionary = grown[0]
		beast(String(like["species"]), rests[i], r() * TAU, "crouch" if String(like["species"]) == "wolf" else "rest", "old", rr(0.88, 1.0))


# ------------------------------------------------------------------ the dragon's bones

## Four and thirty metres from horn to tail: the ribs still stand and make a nave one walks through, the neck has come down to one
## side and the skull lies by the way in, looking at whoever comes. One wing is spread, the other folded under. Whoever
## worships it has cut marks in the backbone and keeps candles; whoever travels has kept a fire.
func _dragon_skeleton() -> void:
	var zzt := Time.get_ticks_usec()
	var s := 1.0 if r() < 0.5 else -1.0                 # the side the neck fell to
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:82")
	var hi := rr(4.6, 5.6)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:83")
	var wide := rr(3.0, 3.5)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:84")
	var pairs := 10 + int(r() * 3.0)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:85")
	var z0 := 6.2
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:86")
	var step := 1.24
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:87")
	var z1 := z0 - step * float(pairs - 1)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:88")
	var bend := rr(-0.9, 0.9)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:89")
	var sunk := rr(-0.08, 0.10)                         # it has settled to one side
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:90")
	var spine := func(z: float) -> Vector3:
		var t := clampf((z0 - z) / (z0 - z1), -0.4, 1.6)
		return Vector3(bend * sin(t * PI) + sunk * 4.0, gy(0.0, z) + hi - 1.5 * t * t + 0.35 * sin(t * PI), z)
	# the nave
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:94")
	var gone := [posmod(sd, pairs), posmod(sd / 7 + 3, pairs)]
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:95")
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
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:127")
	var hip: Vector3 = spine.call(z1 - 1.1)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:128")
	mass(hip + Vector3(0, -0.35, 0), Vector3(1.25, 0.65, 0.95), "oldbone", 0.30, 0.98, 0.0, 0.95, STONE)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:129")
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
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:140")
	var tail := hip
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:141")
	var ta := PI + rr(-0.25, 0.25)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:142")
	var turn := rr(0.05, 0.11) * s
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:143")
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
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:153")
	var from: Vector3 = spine.call(z0 + 0.7)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:154")
	var head := on(s * rr(6.0, 6.8), rr(11.2, 12.4), 0.0)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:155")
	var neck := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:156")
	for i in 13:
		var t := float(i) / 12.0
		var q := from.lerp(head + Vector3(-s * 1.2, 1.25, -1.2), t) + Vector3(-s * 1.6 * sin(t * PI), 0.0, 1.5 * sin(t * PI))
		q.y = gy(q.x, q.z) + maxf(lerpf(from.y - gy(0, 0), 0.55, pow(t, 0.62)), 0.45)
		neck.append(q)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:161")
	for i in 12:
		joint((neck[i] + neck[i + 1]) * 0.5, neck[i + 1] - neck[i], lerpf(0.60, 0.46, float(i) / 11.0), lerpf(0.7, 0.35, float(i) / 11.0))
		if neck[i].y - gy(neck[i].x, neck[i].z) < 2.3:
			_solid(Vector3(neck[i].x, gy(neck[i].x, neck[i].z) + 0.7, neck[i].z), Vector3(0.9, 1.4, 0.9))
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:165")
	_put(head, atan2(-head.x * 0.35, 1.0), _dragon_skull)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:166")
	_solid(head + Vector3(0, 1.0, 0.6), Vector3(2.0, 2.0, 4.0), atan2(-head.x * 0.35, 1.0))
	# the wing it fell on, spread: arm, three fingers with nothing between them any more
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:168")
	var sh: Vector3 = spine.call(z0 - 0.4)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:169")
	var elbow := on(-s * 6.4, 3.2, 1.9)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:170")
	var wrist := on(-s * 9.4, 7.0, 0.35)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:171")
	bone(sh + Vector3(-s * 0.7, -0.4, 0), elbow, 0.24, "oldbone", 7)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:172")
	bone(elbow, wrist, 0.20, "oldbone", 7)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:173")
	_solid(Vector3(elbow.x, gy(elbow.x, elbow.z) + 1.0, elbow.z), Vector3(0.8, 2.0, 0.8))
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:174")
	for k in 4:
		var a := atan2(-s * 1.0, -0.55 + 0.18 * float(k)) + float(k) * 0.34 * s
		var l := rr(6.0, 8.0) - float(k) * 0.7
		var m := on(wrist.x + sin(a) * l * 0.55, wrist.z + cos(a) * l * 0.55, 0.16)
		var tip := on(wrist.x + sin(a + 0.10 * s) * l, wrist.z + cos(a + 0.10 * s) * l, -0.10)
		bone(wrist, m, 0.11, "oldbone", 5)
		curve(m, tip, Vector3(0, 0.16, 0), 0.10, 0.03, "oldbone", 5, 4)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:181")
	curve(wrist, wrist + Vector3(-s * 0.4, 0.5, 0.8), Vector3(0, 0.3, 0), 0.13, 0.02, "horn", 5, 4)
	# the folded one, a heap at the other side
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:183")
	for k in 5:
		var o := on(s * rr(4.2, 5.6), rr(-1.0, 3.0), 0.14)
		bone(o, on(o.x + s * rr(0.6, 2.4), o.z + rr(-2.6, 2.6), 0.14), rr(0.08, 0.14), "oldbone", 5)
	# grass has come up through it and moss along the backbone
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:187")
	patch(0.0, 0.0, 2.5, 6.0, "trodden", 0.03, 3, 26, 0.2)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:188")
	tufts(0.0, -1.0, 9.0, 13.0, 190, _green(), 0.42, "", 2.6)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:189")
	for i in 26:
		var b: Vector3 = spine.call(rr(z1, z0))
		leaf(b + Vector3(rr(-0.4, 0.4), 0.22, 0), Vector3(rr(-0.8, 0.8), -0.5, rr(-0.4, 0.4)), rr(0.25, 0.6), 0.14, Vector3.UP, col("moss", r(), 0.75), col("moss", r(), 1.1), 0.3)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:192")
	_dragon_folk(spine, z0, z1, wide)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:193")
	hooks["use"] = Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:194")
	hooks["dig"] = on(1.6, -2.2)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:195")
	hooks["pray"] = on(0.0, z1 + 2.5)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:196")
	var by := 1 if _ribs.has(1) else int(_ribs.keys()[0])
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:197")
	var sheet := _rib_face(by, 1.45)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:198")
	var slant := _rib_face(by, 1.85) - _rib_face(by, 1.05)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:199")
	hooks["read"] = on(sheet.x + 0.9, sheet.z)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skeleton:200")
	_done(on(1.6, -2.2), on(0.0, z1 + 1.9), sheet, PI * 0.5, atan2(slant.x, slant.y))


## The inner face of the `i`th whole rib on his left hand, `h` over the ground.
func _rib_face(i: int, h: float) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var pts: PackedVector3Array = _ribs[i][0]
	zzt = LoadTrace.zz(zzt, "beast_places.gd _rib_face:206")
	var rad: PackedFloat32Array = _ribs[i][1]
	zzt = LoadTrace.zz(zzt, "beast_places.gd _rib_face:207")
	for k in range(4, pts.size() - 1):
		var lo := pts[k + 1].y - gy(pts[k + 1].x, pts[k + 1].z)
		var hi := pts[k].y - gy(pts[k].x, pts[k].z)
		if lo <= h and hi > h:
			var t := (h - lo) / (hi - lo)
			return pts[k + 1].lerp(pts[k], t) + Vector3(lerpf(rad[k + 1], rad[k], t) * 0.96, 0, 0)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _rib_face:213")
	return pts[8]


## A point of the curve that runs through all of `pts`, t 0..1.
func _round(pts: PackedVector3Array, t: float) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var u := clampf(t, 0.0, 1.0) * float(pts.size() - 1)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _round:219")
	var i := mini(int(u), pts.size() - 2)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _round:220")
	return pts[i].cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, pts.size() - 1)], u - float(i))


func _dragon_skull() -> void:
	var zzt := Time.get_ticks_usec()
	const L := 1.0
	# jaw below, open; the long upper skull tilted a little back, its brow over two holes a man could put his head in
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skull:226")
	for e: float in [-1.0, 1.0]:
		curve(Vector3(0.62 * e, 0.30, -0.9), Vector3(0.22 * e, 0.16, 2.9), Vector3(0.10 * e, -0.05, 0), 0.20, 0.11, "oldbone", 6, 6)
		for k in 7:
			var z := lerpf(0.4, 2.7, float(k) / 6.0)
			var x := lerpf(0.58, 0.24, float(k) / 6.0) * e
			curve(Vector3(x, 0.26, z), Vector3(x * 1.05, 0.26 + (0.34 if posmod(k, 3) != 2 else 0.5), z + 0.06), Vector3.ZERO, 0.065, 0.008, "tooth", 5, 2)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skull:232")
	mass(Vector3(0, 0.22, 2.85), Vector3(0.30, 0.15, 0.24), "oldbone", 0.2, 1.0, 0.0, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skull:233")
	mass(Vector3(0, 1.42, -0.85), Vector3(0.88, 0.66, 0.92), "oldbone", 0.16, 1.0, 0.0, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skull:234")
	limb(PackedVector3Array([Vector3(0, 1.42, -0.6), Vector3(0, 1.42, 0.5), Vector3(0, 1.24, 1.6), Vector3(0, 1.12, 2.6), Vector3(0, 1.02, 3.15)]),
		PackedFloat32Array([0.80, 0.64, 0.46, 0.38, 0.22]), "oldbone", 8, 0.10, 0.4)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_skull:236")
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
	var zzt := Time.get_ticks_usec()
	var robbed := bool(state.get("looted", false))
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_folk:253")
	for i in 3:                                         # marks cut in rows, on the faces of the lowest ribs by the way in
		for k in 5:
			var turn := rr(-0.5, 0.5)
			if _ribs.has(i):
				box(_rib_face(i, 1.1 + 0.16 * float(k)), Vector3(0.03, 0.10, 0.03), "scratch", 0.0, 0.0, turn)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_folk:258")
	var al := on(0.0, z1 + 1.0, 0.0)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_folk:259")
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
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_folk:271")
	_solid(al + Vector3(0, 0.47, 0), Vector3(2.0, 0.94, 1.0))
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_folk:272")
	if not robbed:
		lamps.append({"at": al + Vector3(0, 1.4, 0.2), "color": _lamp, "range": 6.0, "energy": 1.3})
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_folk:274")
	for i in 5:                                         # strips of red cloth hung from the ribs
		var z := z0 - 1.24 * float(posmod(i * 2 + 1, 9))
		var b: Vector3 = spine.call(z)
		var e := 1.0 if posmod(i, 2) == 0 else -1.0
		var o := Vector3(b.x + e * wide * 0.66, b.y - 0.35, z + 0.1)
		cloth(o, o + Vector3(0, 0.02, 0.26), o + Vector3(e * 0.05, -rr(0.9, 1.5), 0.24), o + Vector3(e * 0.05, -rr(0.9, 1.5), 0.03), "ribbon", 0.05, 3, 0.35)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _dragon_folk:280")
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
	var zzt := Time.get_ticks_usec()
	var back := Vector3(0, 0, -5.2)                     # he stands before it, not in it
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:296")
	var rf := rr(1.9, 2.4)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:297")
	var towers: Array = []                              # [x, z, high, foot, flat]
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:298")
	match _plan(3):
		0:                                              # one spire, the others lean on it
			towers = [[0.0, back.z, rr(6.6, 11.0), rf, 1.0]]
		1:                                              # it swarmed once: two towns, back to back, and a saddle of clay between
			var e := 1.0 if posmod(sd, 2) == 0 else -1.0
			rf = rr(1.45, 1.75)
			back.x = -e * rr(1.7, 2.1)
			towers = [[back.x, back.z, rr(6.0, 9.4), rf, 1.0], [back.x + e * rr(4.0, 4.7), back.z - rr(0.4, 1.8), rr(4.2, 7.4), rr(1.2, 1.5), 1.0]]
		_:                                              # blades: thin walls set north and south, so that the noon sun meets an edge
			rf = rr(1.7, 2.1)
			towers = [[0.0, back.z, rr(5.4, 8.4), rf, 0.42]]
			for i in 4 + posmod(sd / 3, 3):
				var x := (2.7 + 1.9 * float(i / 2) + rr(-0.3, 0.3)) * (1.0 if posmod(i, 2) == 0 else -1.0)
				towers.append([x, back.z + rr(-2.6, 0.9), rr(2.6, 6.2), rr(0.9, 1.35), 0.40])
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:312")
	var hi := float(towers[0][2])
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:313")
	var lean := Vector2(rr(-0.7, 0.7), rr(-0.7, 0.4)) * (0.4 if plan == 2 else 1.0)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:314")
	patch(back.x * 0.4, back.z + 0.6, 8.2, 7.4, "termitedry", 0.03, 5, 34, 0.22, 0.92)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:315")
	for n_t in towers.size():
		var tw: Array = towers[n_t]
		var f := float(tw[3])
		var top := float(tw[2])
		var thin := float(tw[4])
		clay(on(float(tw[0]), float(tw[1]), -0.15), PackedVector2Array([Vector2(f * (1.75 if thin == 1.0 else 1.25), 0.0), Vector2(f * 1.30, top * 0.06), Vector2(f * 1.05, top * 0.15), Vector2(f * 0.92, top * 0.27), Vector2(f * 0.80, top * 0.40), Vector2(f * 0.66, top * 0.54),
			Vector2(f * 0.52, top * 0.66), Vector2(f * 0.38, top * 0.78), Vector2(f * 0.24, top * 0.90), Vector2(f * 0.10, top * 0.97), Vector2(0.03, top)]), 7 + posmod(sd + n_t, 3), 0.24 if thin == 1.0 else 0.13, lean if n_t == 0 else lean * -0.6, "termite", 34 if n_t == 0 else 22, 1.0 - 0.03 * float(n_t), thin)
		for turn: float in [0.3, 0.3 + PI * 0.25] if thin == 1.0 else [0.0]:
			_solid(on(float(tw[0]), float(tw[1]), top * 0.20), Vector3(f * 2.1, top * 0.40, f * 2.1 * thin), turn)
		_solid(on(float(tw[0]) + lean.x * 0.2, float(tw[1]), top * 0.60), Vector3(f * 1.1, top * 0.44, f * 1.1 * thin), 0.3 if thin == 1.0 else 0.0)
	# lesser spires: leaning on it, then standing off
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:326")
	var n_s := 6 + posmod(sd / 3, 4) if plan == 0 else 3 + posmod(sd / 3, 4)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:327")
	for i in n_s:
		var a := PI * 0.5 + 0.75 + (TAU - 1.5) * (float(i) + rr(0.2, 0.8)) / float(n_s)      # none in the way he comes (+z)
		var near := i < n_s / 2 + 1 and plan != 2
		var d := rf * rr(1.15, 1.45) if near else rr(4.6, 6.6)
		var h := hi * rr(0.36, 0.62) if near else rr(1.0, 3.0)
		var r0 := rr(0.75, 1.05) if near else rr(0.55, 0.85)
		var o := on((back.x if near else 0.0) + cos(a) * d, back.z + sin(a) * d, -0.12)
		clay(o, PackedVector2Array([Vector2(r0 * 1.6, 0.0), Vector2(r0 * 1.12, h * 0.14), Vector2(r0 * 0.92, h * 0.34), Vector2(r0 * 0.74, h * 0.56), Vector2(r0 * 0.52, h * 0.76), Vector2(r0 * 0.26, h * 0.92), Vector2(0.03, h)]),
			5, 0.20, Vector2(cos(a), sin(a)) * (-0.25 if near else 0.12) * h * 0.3, "termite", 18, rr(0.92, 1.06), 1.0 if plan != 2 else 0.45)
		if not near:
			_solid(o + Vector3(0, h * 0.4, 0), Vector3(r0 * 1.7, h * 0.8, r0 * 1.7 * (1.0 if plan != 2 else 0.45)), a if plan != 2 else 0.0)
	# ways in: three at the foot, and the chimneys it breathes by
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:339")
	var thick := float(towers[0][4])
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:340")
	for i in 3:
		var a := PI * 0.5 + (float(i) - 1.0) * 0.85 + rr(-0.1, 0.1)
		var w := 1.25 if i == 1 else rr(0.6, 0.8)
		var o := on(back.x + cos(a) * rf * 1.62 * (1.0 if thick == 1.0 else 0.8), back.z + sin(a) * rf * 1.62 * thick, 0.0)
		mouth(o, PI * 0.5 - a if thick == 1.0 else 0.0, w, w * 0.72, "termite", 0.20 if i == 1 else 0.13, 0.7 * thick)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:345")
	for i in 9 if thick == 1.0 else 0:
		var a := r() * TAU
		var y := rr(2.6, hi * 0.62)
		var k := rf * lerpf(0.92, 0.55, clampf((y / hi - 0.27) / 0.39, 0.0, 1.0)) * 1.06
		var t := y / hi
		mouth(on(back.x, back.z) + Vector3(cos(a) * k + lean.x * t * t, y, sin(a) * k + lean.y * t * t), PI * 0.5 - a, rr(0.18, 0.34), rr(0.2, 0.4), "termitedark", 0.05, 0.15)
	# the pale caps that come up where they garden, and what the wind left of last year's wings
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:352")
	for i in 15:
		var a := rr(0.1, PI - 0.1)
		var d := rf * 1.7 + rr(0.2, 1.8)
		_mushroom(on(back.x + cos(a) * d, back.z + sin(a) * d), rr(0.12, 0.34), rr(0.08, 0.20), "white")
	# dead wood going home, by roads
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:357")
	var log_at := Vector3(5.4 if posmod(sd, 2) == 0 else -5.4, 0, 3.4)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:358")
	var lz := rr(0.4, 1.1)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:359")
	limb(PackedVector3Array([on(log_at.x - 1.9, log_at.z - lz, 0.28), on(log_at.x, log_at.z, 0.34), on(log_at.x + 1.8, log_at.z + lz, 0.22)]), PackedFloat32Array([0.34, 0.31, 0.20]), "dead", 8, 0.25)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:360")
	for k in 4:
		curve(on(log_at.x - 1.2 + k * 0.7, log_at.z, 0.45), on(log_at.x - 1.2 + k * 0.7 + rr(-0.3, 0.5), log_at.z + rr(-0.8, 0.8), rr(0.7, 1.4)), Vector3.ZERO, 0.08, 0.02, "dead", 5, 2)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:362")
	_solid(on(log_at.x, log_at.z, 0.35), Vector3(3.6, 0.7, 0.6), -atan2(lz, 1.85))
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:363")
	var door := on(back.x, back.z + rf * 1.7 * lerpf(0.75, 1.0, float(thick == 1.0)))
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:364")
	path(door, on(log_at.x * 0.86, log_at.z), 0.55, "termitedark", 0.8)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:365")
	path(door, on(-log_at.x * 1.6, 1.8), 0.42, "termitedark", 1.4)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:366")
	path(on(back.x - 1.8, back.z + rf * 1.4), on(-log_at.x * 0.7, -11.0), 0.38, "termitedark", 1.6)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:367")
	tufts(0.0, -2.0, 11.5, 10.5, 230, "drygrass" if land != "cold" else "heath", 0.7, "", 6.6)
	# who is out: workers on the roads, one at the log, two that watch the door
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:369")
	var cleared := bool(state.get("cleared", false))
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:370")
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
			beast("giant_termite", Vector3(door.x + e * 1.15, 0, door.z + 0.5), e * 0.35, "stand", "watch", 1.25)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:386")
	hooks["use"] = Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "beast_places.gd _termite_cathedral:387")
	hooks["mouth"] = door


# ------------------------------------------------------------------ the mammoth graveyard

## Where the old ones went, one after another, for longer than there have been people: the ground thaws, and gives them back a
## little each summer. Rib cages up to a man's chest in the peat, tusks like gates, one leg still standing. At the edge the ivory
## hunters have left a sledge and a sawn stump.
func _mammoth_graveyard() -> void:
	var zzt := Time.get_ticks_usec()
	var e := 1.0 if posmod(sd / 2, 2) == 0 else -1.0
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:397")
	var gate := Vector3(0.0, 0, -6.2)                   # the old bull faces him: a gate of two tusks he can walk under
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:398")
	var spots: Array = []                               # [x, z, which way it lies, how big, how deep in the peat]
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:399")
	var leg := Vector2(-4.2, 1.6)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:400")
	match _plan(4):
		0:                                              # they lay down about him in a ring
			spots = [[8.2, -7.0, 0.0, 0.95, 0.35], [-8.4, -4.8, 0.0, 0.85, 0.5], [-6.6, -12.4, 0.0, 0.9, 0.4], [6.4, 2.6, 0.4, 0.45, 0.3], [4.8, -13.0, 0.0, 0.75, 0.6]]
		1:                                              # in file: one behind the other, as they walked, and the calf last
			gate = Vector3(e * 3.2, 0, -5.4)
			spots = [[e * 1.6, -11.6, 9.0, 1.05, 0.3], [-e * 4.6, -9.4, 9.0, 0.9, 0.45], [-e * 9.6, -7.0, 9.0, 0.8, 0.55], [-e * 10.6, -1.2, 9.0, 0.45, 0.3]]
			leg = Vector2(e * 8.4, -8.8)
		2:                                              # a bank of old peat the thaw is eating back: he comes out of it head first, with tusks and ribs of others
			gate = Vector3(e * rr(1.5, 3.0), 0, -7.6)
			spots = [[e * 8.6, -3.0, 0.3, 0.8, 0.5], [-e * 9.0, -5.6, 0.0, 0.95, 0.35]]
			leg = Vector2(-e * 5.0, 2.6)
		_:                                              # a mere, and all of them turned to the water
			gate = Vector3(-e * 3.6, 0, -7.4)
			spots = [[e * 10.2, -9.0, 0.0, 1.0, 0.45], [e * 2.4, -13.4, 0.0, 0.8, 0.3], [e * 10.4, 1.6, 0.3, 0.45, 0.25], [-e * 9.0, -13.4, 0.0, 0.75, 0.6]]
			leg = Vector2(-e * 10.4, 2.6)
			_bone_hut(on(-e * 9.0, -6.0), e * 0.5)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:416")
	patch(0.0, -3.0, 13.0, 10.5, "peat", 0.03, 6, 40, 0.22)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:417")
	if plan == 3:
		patch(e * 4.0, -6.4, 4.7, 3.9, "peat", 0.05, 4, 30, 0.15, 0.7, "peat")
		pool(on(e * 4.0, -6.4, 0.07), 4.1, 3.3, 0.14, 34)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:420")
	for i in 5 if plan != 3 else 3:                     # thaw water standing in the low places
		var a := TAU * float(i) / 5.0 + rr(-0.3, 0.3)
		var d := rr(4.6, 9.5)
		pool(on(cos(a) * d, -3.0 + sin(a) * d * 0.8, 0.045), rr(0.7, 1.7), rr(0.5, 1.1), 0.22, 16)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:424")
	_put(on(gate.x, gate.z), rr(-0.15, 0.15) + gate.x * -0.05, _mammoth.bind(rr(1.12, 1.35), 0.10, true, true))
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:425")
	for i in mini(3 + posmod(sd, 3), spots.size()):
		var q: Array = spots[i]
		var x := float(q[0]) + rr(-0.8, 0.8)
		var z := float(q[1]) + rr(-0.8, 0.8)
		var turn := atan2(-x, -z) + rr(-1.1, 1.1) if float(q[2]) < 5.0 else -e * 1.75 + rr(-0.25, 0.25)
		if plan == 3:
			turn = atan2(e * 4.0 - x, -6.4 - z) + rr(-0.2, 0.2)
		_put(on(x, z), turn, _mammoth.bind(float(q[3]) * rr(0.9, 1.1), float(q[4]) * rr(0.7, 1.3), i != 1 and plan != 1, false))
		if plan == 1:                                   # someone drew their tusks and stood them over each: a row of gates
			_put(on(x, z), turn, _tusk_gate.bind(float(q[3]) * rr(4.0, 4.9), 2.6 * float(q[3])))
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:435")
	if plan == 2:
		var high := rr(2.7, 3.8)
		var ph := float(posmod(sd, 9))
		var h := func(x: float, z: float) -> float:
			var front := -9.4 + 1.3 * sin(x * 0.45 + ph) + 0.5 * sin(x * 1.3 + ph)
			var y := high * smoothstep(0.0, 0.7, front - z) * (1.0 - smoothstep(-13.0, -15.6, z)) * (1.0 - smoothstep(8.5, 12.5, absf(x)))
			return y if y > 0.06 else 0.0
		bank(-13.0, -15.8, 13.0, -7.0, 0.7 if lod == NEAR else 1.4, h, _top(), "peat", 0.86)
		for i in 5:                                     # what stands out of it: tusks, a leg, the ribs of one still inside
			var x := -8.0 + 4.0 * float(i) + rr(-0.9, 0.9)
			if absf(x - gate.x) < 2.9:
				continue
			var z := -9.2 + 1.3 * sin(x * 0.45 + ph) + 0.5 * sin(x * 1.3 + ph)
			var o := on(x, z - 0.9, high * rr(0.45, 0.8))
			if posmod(i, 2) == 0:
				curve(o, o + Vector3(rr(-1.0, 1.0), rr(0.5, 1.4), rr(2.2, 3.0)), Vector3(0, -0.55, 0.2), 0.15, 0.03, "ivory", 8, 10)
			else:
				for k in 5:
					curve(o + Vector3(0.34 * float(k), 0, 0), o + Vector3(0.34 * float(k) + 0.1, -rr(0.7, 1.1), 1.0), Vector3(0, 0.35, 0.3), 0.065, 0.035, "peatbone", 5, 5)
		for i in 7:                                     # it comes down in sods
			var x := rr(-9.5, 9.5)
			if absf(x) > 3.6:
				mass(on(x, -7.6 + rr(-0.5, 0.9), 0.1), Vector3(rr(0.4, 0.9), rr(0.25, 0.5), rr(0.35, 0.7)), "peat", 0.45, 0.95, 0.0, 0.85, STONE, -0.6, _top(), 0.7)
	# one leg stood while the rest of him went down
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:459")
	var at_leg := on(leg.x, leg.y, -0.3)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:460")
	var tall := rr(0.85, 1.25)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:461")
	bone(at_leg, at_leg + Vector3(0.16, 1.55 * tall, 0.05), 0.15, "peatbone", 7)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:462")
	bone(at_leg + Vector3(0.16, 1.55 * tall, 0.05), at_leg + Vector3(-0.25, 2.75 * tall, 0.25), 0.17, "peatbone", 7)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:463")
	_solid(at_leg + Vector3(0, 1.4, 0), Vector3(0.5, 2.8, 0.5))
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:464")
	litter(0.0, -3.0, 11.5, 9.0, 34, 0.9, "peatbone")
	# frost has pushed the peat up in ridges round it
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:466")
	for i in 9:
		var a := TAU * (float(i) + rr(-0.2, 0.2)) / 9.0
		if (absf(cos(a)) < 0.42 and sin(a) > 0.0) or posmod(i * 5 + sd, 3) == 0 or (plan == 2 and sin(a) < 0.0):
			continue
		var q := Vector3(cos(a) * 12.2, 0, -3.0 + sin(a) * 10.2)
		var along_a := a + PI * 0.5
		var h := func(x: float, z: float) -> float:
			var u := (x - q.x) * cos(along_a) + (z - q.z) * sin(along_a)
			var w := -(x - q.x) * sin(along_a) + (z - q.z) * cos(along_a)
			return maxf(0.0, 0.85 * (1.0 - pow(u / 3.0, 2.0) - pow(w / 1.05, 2.0)))
		bank(q.x - 3.2, q.z - 3.2, q.x + 3.2, q.z + 3.2, 0.5, h, _top(), "peat", 0.86)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:477")
	_ivory_camp(on(9.2 * (1.0 if posmod(sd, 2) == 0 else -1.0), 7.0))
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:478")
	tufts(0.0, -3.0, 14.5, 12.5, 170, "drygrass", 0.45, "white", 4.0)
	# they still come: a cow, her daughter and the calf, who touch the bones and go on; the way they take is as old as the place
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:480")
	var side: float = [-1.0, -e, -e, e][plan]             # which hand they come from
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:481")
	var other: Array = [[3.0, -5.0, 15.0, -14.0], [0.0, -2.0, e * 15.0, 3.0], [0.0, -2.0, e * 15.0, 2.0], [-e * 0.5, -2.0, -e * 15.0, 1.0]][plan]
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:482")
	path(on(side * 2.0, -3.4), on(side * 15.0, 9.0), 1.5, "trodden", 1.6, 0.42)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:483")
	path(on(float(other[0]), float(other[1])), on(float(other[2]), float(other[3])), 1.3, "trodden", 1.6, 0.42)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:484")
	if not bool(state.get("cleared", false)) and bool(state.get("herd", true)):
		var by: Array = [[side * 4.6, -6.6 if plan != 1 else -5.0], [side * 8.2, 1.4], [side * 6.2, -1.2]] if plan != 3 else [[e * 0.4, -3.4], [e * 7.2, -2.4], [e * 4.6, -2.2]]
		beast("mammoth", Vector3(float(by[0][0]), 0, float(by[0][1])), -side * 1.35, "stand", "old", 1.0)
		beast("mammoth", Vector3(float(by[1][0]), 0, float(by[1][1])), -side * 2.1, "graze", "old", 0.9)
		beast("mammoth", Vector3(float(by[2][0]), 0, float(by[2][1])), -side * 1.7, "stand", "young", 0.42)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:489")
	hooks["use"] = Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:490")
	hooks["dig"] = on(gate.x + 2.0, gate.z + 3.6)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:491")
	hooks["pray"] = on(gate.x, gate.z + 4.0)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:492")
	hooks["read"] = on(leg.x + 1.0, leg.y + 0.3)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth_graveyard:493")
	_done(on(gate.x + 2.0, gate.z + 2.6), on(gate.x, gate.z + 2.8), on(leg.x + 0.22, leg.y + 0.12, 1.0), PI * 0.5)


## One of them, `s` its size, `deep` how far the peat still has it (of its height). Its head at +z.
func _mammoth(s: float, deep: float, tusks: bool, gate: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var dy := -deep * 1.9 * s
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth:499")
	var back := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth:500")
	var rs := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth:501")
	for i in 11:
		var t := float(i) / 10.0
		back.append(Vector3(0.12 * sin(t * 4.0) * s, (1.55 + 0.75 * sin(PI * lerpf(0.10, 0.72, t))) * s + dy, lerpf(-2.7, 1.1, t) * s))
		rs.append((0.13 + 0.05 * sin(PI * t)) * s)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth:505")
	limb(back, rs, "peatbone", 7, 0.30, 0.3)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth:506")
	for i in 10:
		var q := (back[i] + back[i + 1]) * 0.5
		curve(q, q + Vector3(0, (0.20 + 0.34 * sin(PI * float(i) / 9.0)) * s, -0.16 * s), Vector3.ZERO, 0.085 * s, 0.03 * s, "peatbone", 5, 2)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth:509")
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
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth:519")
	mass(Vector3(0, 1.62 * s + dy, -2.9 * s), Vector3(0.78, 0.46, 0.42) * s, "peatbone", 0.34, 0.96, 0.0, 0.95, STONE)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth:520")
	_solid(Vector3(0, 0.8 * s, -0.6 * s), Vector3(1.7 * s, 1.6 * s, 3.4 * s))
	# the skull: a high dome with the hole in its brow that made men speak of one-eyed giants
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth:522")
	var hd := Vector3(0, maxf(1.45 * s + dy, 0.62 * s), 2.05 * s)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth:523")
	mass(hd + Vector3(0, 0.34, -0.05) * s, Vector3(0.56, 0.72, 0.50) * s, "peatbone", 0.16, 1.02, 0.0, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth:524")
	mass(hd + Vector3(0, -0.10, 0.34) * s, Vector3(0.44, 0.40, 0.34) * s, "peatbone", 0.18, 1.0, 0.0, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth:525")
	mass(hd + Vector3(0, 0.26, 0.46) * s, Vector3(0.16, 0.13, 0.06) * s, "hollow", 0.1, 0.7, 0.0, 0.15, STONE)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth:526")
	for e: float in [-1.0, 1.0]:
		mass(hd + Vector3(0.44 * e, 0.10, 0.20) * s, Vector3(0.09, 0.12, 0.13) * s, "hollow", 0.1, 0.7, 0.0, 0.15, STONE)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth:528")
	_solid(hd + Vector3(0, 0.1 * s, 0.1 * s), Vector3(1.1, 1.6, 1.2) * s)
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth:529")
	if not tusks:
		return
	zzt = LoadTrace.zz(zzt, "beast_places.gd _mammoth:531")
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


## Two tusks set in the ground to lean together over him, strips of hide where they cross.
func _tusk_gate(high: float, wide: float) -> void:
	var zzt := Time.get_ticks_usec()
	for e: float in [-1.0, 1.0]:
		var foot := Vector3(e * wide, -0.3, 0.6)
		var pts := PackedVector3Array()
		var tr := PackedFloat32Array()
		for i in 10:
			var t := float(i) / 9.0
			pts.append(foot + Vector3(e * 0.42 * sin(PI * t) - e * (wide - 0.06) * t * t, high * t + 0.3 * t, 0.5 * sin(PI * t) * e))
			tr.append(lerpf(0.17, 0.05, t))
		limb(pts, tr, "ivory", 7, 0.05, 0.15)
		for k in 4:                                     # stones wedge it
			var a := TAU * float(k) / 4.0 + 0.5
			mass(foot + Vector3(cos(a) * 0.34, 0.36, sin(a) * 0.34), Vector3(0.22, 0.17, 0.2), "stone", 0.4, 0.95, 0.0, 0.9, STONE)
		_solid(foot + Vector3(0, 1.0, 0), Vector3(0.5, 1.8, 0.5))
	zzt = LoadTrace.zz(zzt, "beast_places.gd _tusk_gate:564")
	for k in 3:
		var a := Vector3(0.05 * float(k), high - 0.02 - 0.05 * float(k), 0.02 * float(k))
		curve(a, a + Vector3(rr(-0.25, 0.25), -rr(0.5, 0.95), rr(-0.1, 0.3)), Vector3.ZERO, 0.035, 0.012, "claybrown", 4, 4)


## A house someone built of them: jaws and long bones for a wall, tusks for rafters, hides over all; the hides hang in tatters now.
func _bone_hut(o: Vector3, yaw: float) -> void:
	var zzt := Time.get_ticks_usec()
	_put(o, yaw, func() -> void:
		clay(Vector3.ZERO, PackedVector2Array([Vector2(2.15, -0.2), Vector2(2.1, 0.7), Vector2(1.75, 1.6), Vector2(1.05, 2.35), Vector2(0.28, 2.62), Vector2(0.05, 2.5)]), 7, 0.05, Vector2(0.1, 0.05), "claybrown", 20, 0.92)
		for i in 11:                                   # rafters, tied where they meet; two reach past the rest
			var a := PI * 0.5 + 0.42 + (TAU - 0.84) * float(i) / 10.0
			var u := Vector3(cos(a), 0, sin(a))
			var up := 2.75 + (0.55 if posmod(i, 5) == 1 else 0.0) + rr(-0.05, 0.1)
			var pts := PackedVector3Array()
			var tr := PackedFloat32Array()
			for k in 8:
				var t := float(k) / 7.0
				pts.append(Vector3(u.x * 2.32 * cos(t * PI * 0.5) - u.x * 0.22 * t, up * sin(t * PI * 0.5) - 0.1, u.z * 2.32 * cos(t * PI * 0.5) - u.z * 0.22 * t))
				tr.append(lerpf(0.12, 0.045, t))
			limb(pts, tr, "ivory" if posmod(i, 3) == 0 else "peatbone", 6, 0.06, 0.15)
		for i in 15:                                   # the wall about its foot
			var a := PI * 0.5 + 0.40 + (TAU - 0.80) * float(i) / 14.0
			var q := Vector3(cos(a) * 2.38, 0.2, sin(a) * 2.38)
			mass(q, Vector3(rr(0.32, 0.44), rr(0.28, 0.42), rr(0.30, 0.40)), "peatbone", 0.28, rr(0.88, 1.05), 0.0, 0.9, STONE)
			if posmod(i, 2) == 0:
				bone(q + Vector3(0, 0.3, 0), q + Vector3(-sin(a) * 0.8, 0.52, cos(a) * 0.8), 0.09, "peatbone", 6)
		mouth(Vector3(0, 0, 2.22), 0.0, 1.35, 1.5, "ivory", 0.10, 0.5)
		for e: float in [-1.0, 1.0]:                   # a skull on each hand of the door
			mass(Vector3(e * 1.15, 0.42, 2.35), Vector3(0.40, 0.50, 0.38), "peatbone", 0.16, 1.02, 0.0, 1.0, STONE)
			mass(Vector3(e * 1.15, 0.40, 2.70), Vector3(0.11, 0.09, 0.05), "hollow", 0.1, 0.7, 0.0, 0.15, STONE)
		_solid(Vector3(0, 1.2, 0), Vector3(3.6, 2.4, 3.6)))


## The ivory hunters' leavings: a sledge with two tusks roped to it, a saw across a third, the ash of their fire.
func _ivory_camp(at_p: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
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
