extends RefCounted
## What a people sets down beside a place of its land, so that one sees from the way whose land it is, and afterwards what came of it
## (docs/cloud/y/TWICE.md): the Fjordfolk a rune stone, the Clans a thorn with rags, the Fenfolk a lantern on a pole, the Imperials a mile
## stone, the Wellfolk a jar for whoever is thirsty, the Forgefolk an anvil stone, the Horse Clans a cairn with a blue cloth, the Hedgefolk a
## hoop with a pumpkin, the Canopy Kin a carved post. `how`: 0 as he finds it, 1 after the file's first end, 2 after another.
## Nobody has to touch it; it is no wall, and it keeps off whatever the key does something at.

const PEOPLES: Array[String] = ["fjordfolk", "clanfolk", "fenfolk", "imperial", "wellfolk", "forgefolk", "steppe_riders", "hedgefolk", "canopy_kin"]
const HALF := Vector2(0.9, 0.9)
const HIGH := 2.6
const CLEAR_M := 2.6


static func lay(m: PlaceMoment) -> void:
	var who := PlaceMoments.people_of(m.told)
	if not who in PEOPLES:
		return
	var how := mini(m.ended(), 2)
	var p := place(m)
	m.carved("mark_of_the_land", p, m.yaw, HALF, HIGH, func(c: PoiCanvas) -> void:
		PoiFine.put(c, "mark", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": func(f: PoiFine, _more: Dictionary) -> void:
			draw(f, who, how)}), false, hash([who, how]))      # theme-lint: ok (a form of PoiFine)
	if who == "fenfolk" and how == 1:
		m.lamp("mark_light", p + Vector3(0.3, 1.55, 0.0), "lamp", 1.1, 5.0)
	elif who == "hedgefolk" and how == 1:
		m.lamp("mark_light", p + Vector3(0.0, 0.35, 0.3), "ember", 0.9, 3.5)
	elif who == "forgefolk" and how == 1:
		m.lamp("mark_light", p + Vector3(0.0, 0.8, 0.2), "ember", 0.7, 3.0)


## Beside the front of the place, the first corner that is off its own spot, off the key's and off the way in.
static func place(m: PlaceMoment) -> Vector3:
	var keep: Array[Vector3] = [m.spot()]
	for s: Dictionary in m.spots():
		keep.append(s["at"])
	var best := m.at(m.half.x + 1.4, m.half.y + 0.8)
	var far := -1.0
	for q: Vector2 in [Vector2(m.half.x + 1.4, m.half.y + 0.8), Vector2(-m.half.x - 1.4, m.half.y + 0.8), Vector2(m.half.x + 2.6, m.half.y + 3.2), Vector2(-m.half.x - 2.6, m.half.y + 3.2)]:
		var p := m.at(q.x, q.y)
		var near := INF
		for k in keep:
			near = minf(near, PlaceMoment.flat(k, p))
		if near >= CLEAR_M and absf(p.y - m.floor_y) < 2.0:
			return p
		if near > far:
			far = near
			best = p
	return best


static func draw(f: PoiFine, who: String, how: int) -> void:
	match who:
		"fjordfolk":
			_rune_stone(f, how)
		"clanfolk":
			_rag_thorn(f, how)
		"fenfolk":
			_fen_lantern(f, how)
		"imperial":
			_mile_stone(f, how)
		"wellfolk":
			_guest_jar(f, how)
		"forgefolk":
			_anvil_stone(f, how)
		"steppe_riders":
			_cairn(f, how)
		"hedgefolk":
			_hoop(f, how)
		"canopy_kin":
			_post(f, how)


## Grey and leaning, a band of runes up one edge and over the head; red is rubbed into them afterwards, or a second, small stone stands by.
static func _rune_stone(f: PoiFine, how: int) -> void:
	var lean := Basis(Vector3.BACK, 0.07) * Basis(Vector3.RIGHT, -0.04)
	f.box(lean * Vector3(0.0, 0.62, 0.0), Vector3(0.72, 1.4, 0.24), "stone", 1.7, lean, 0.82)
	f.box(lean * Vector3(0.0, 1.42, 0.0), Vector3(0.52, 0.3, 0.22), "stone", 1.75, lean, 0.55)
	var ink := "rust" if how == 1 else "dark"
	for i in 11:
		var at := Vector3(-0.24 + 0.02 * float(i % 2), 0.2 + 0.1 * float(i), 0.125)
		if i > 8:
			at = Vector3(-0.14 + 0.13 * float(i - 9), 1.14, 0.115)
		f.box(lean * at, Vector3(0.024, 0.085, 0.02), ink, 1.8, lean)
		f.box(lean * (at + Vector3(0.03, 0.02 - 0.03 * float(i % 3), 0.0)), Vector3(0.055, 0.02, 0.02), ink, 1.8, lean * Basis(Vector3.BACK, 0.7 - 0.5 * float(i % 3)))
	if how == 2:
		f.box(Vector3(0.6, 0.24, 0.1), Vector3(0.3, 0.56, 0.16), "stone", 1.9, Basis(Vector3.BACK, -0.1), 0.7)


## A crooked thorn hung with rags; afterwards one of them is new and bright, or they lie untied at its foot.
static func _rag_thorn(f: PoiFine, how: int) -> void:
	var trunk: Array[Vector3] = [Vector3(0.0, -0.1, 0.0), Vector3(0.1, 0.5, 0.02), Vector3(0.02, 0.95, 0.06), Vector3(0.22, 1.4, 0.0)]
	for i in trunk.size() - 1:
		f.pole(trunk[i], trunk[i + 1], 0.07 - 0.018 * float(i), 0.055 - 0.018 * float(i), "bark", 0.95, 7)
	var tips: Array[Vector3] = [Vector3(0.75, 1.55, 0.1), Vector3(-0.5, 1.5, 0.25), Vector3(0.45, 2.0, -0.3), Vector3(-0.25, 1.95, -0.25), Vector3(0.7, 1.15, 0.45)]
	for i in tips.size():
		var from := trunk[2 if i % 2 == 1 else 3]
		f.pole(from, tips[i], 0.028, 0.01, "bark", 1.0, 5)
		for q in 2:
			var along := from.lerp(tips[i], 0.45 + 0.4 * float(q))
			f.pole(along, along + Vector3(0.1 - 0.2 * float(q), 0.18, 0.08 * float(i % 3) - 0.08), 0.01, 0.004, "bark", 1.05, 4)
			if how != 2:
				_rag(f, along, 0.3 + 0.05 * float((i + q) % 3), "canvas" if (i + q) % 3 != 0 else "hide", 0.9 + 0.05 * float(i % 3))
	if how == 1:
		_rag(f, trunk[2].lerp(tips[1], 0.6) + Vector3(0.0, 0.02, 0.05), 0.55, "accent", 1.15)
	elif how == 2:
		for i in 5:
			f.box(Vector3(0.25 * cos(float(i) * 1.3), 0.03, 0.25 * sin(float(i) * 1.3)), Vector3(0.22, 0.025, 0.07), "canvas", 0.9, Basis(Vector3.UP, float(i) * 1.1))


static func _rag(f: PoiFine, at: Vector3, long: float, role: String, _tone: float) -> void:
	f.cloth(3, 6, func(u: float, v: float) -> Vector3: return at + Vector3((u - 0.5) * 0.07 + sin(v * 4.0) * 0.02, -v * long, cos(v * 5.0) * 0.025),
		func(_u: float, _v: float) -> String: return role)


## A lantern on a leaning pole, as they stand along the dikes: dark; then it burns; or it is taken down and stands at the foot.
static func _fen_lantern(f: PoiFine, how: int) -> void:
	f.pole(Vector3(0.0, -0.3, 0.0), Vector3(0.12, 2.1, 0.0), 0.045, 0.035, "timber", 0.8, 7)
	f.pole(Vector3(0.1, 1.95, 0.0), Vector3(0.42, 2.0, 0.0), 0.02, 0.016, "timber", 0.8, 5)
	f.box(Vector3(0.0, 0.04, 0.0), Vector3(0.34, 0.16, 0.34), "stone", 0.8, Basis(Vector3.UP, 0.4))
	var at := Vector3(0.36, 1.55, 0.0) if how != 2 else Vector3(0.3, 0.0, 0.34)
	if how != 2:
		f.pole(at + Vector3(0.0, 0.32, 0.0), at + Vector3(0.0, 0.43, 0.0), 0.006, 0.006, "rope", 1.0, 4)
	f.box(at + Vector3(0.0, 0.02, 0.0), Vector3(0.2, 0.03, 0.2), "iron", 1.0)      # theme-lint: ok (a palette role, or the name of a form)
	f.box(at + Vector3(0.0, 0.15, 0.0), Vector3(0.13, 0.22, 0.13), "lamp" if how == 1 else "dark", 1.3 if how == 1 else 1.0)
	for q in 4:
		f.box(at + Vector3(0.085 if q & 1 else -0.085, 0.15, 0.085 if q & 2 else -0.085), Vector3(0.018, 0.24, 0.018), "iron")      # theme-lint: ok (a palette role, or the name of a form)
	f.box(at + Vector3(0.0, 0.3, 0.0), Vector3(0.22, 0.08, 0.22), "iron", 1.0, Basis.IDENTITY, 0.3)      # theme-lint: ok (a palette role, or the name of a form)


## A round mile stone on its foot, with lines cut in a field; afterwards a wreath hangs on it, or one line is hewn away.
static func _mile_stone(f: PoiFine, how: int) -> void:
	f.box(Vector3(0.0, 0.08, 0.0), Vector3(0.62, 0.3, 0.62), "stone", 0.94)
	f.lathe(PackedVector2Array([Vector2(0.0, 0.2), Vector2(0.23, 0.2), Vector2(0.235, 0.8), Vector2(0.21, 1.5), Vector2(0.24, 1.56), Vector2(0.24, 1.64), Vector2(0.0, 1.68)]), 16, "stone", 1.08)
	f.box(Vector3(0.0, 1.05, 0.2), Vector3(0.28, 0.6, 0.06), "stone", 1.15)
	for i in 4:
		if how == 2 and i == 1:
			f.box(Vector3(0.0, 1.13, 0.226), Vector3(0.24, 0.1, 0.02), "stone", 0.75)
			continue
		f.box(Vector3(0.0 if i % 2 == 0 else -0.02, 1.27 - 0.14 * float(i), 0.232), Vector3(0.2 - 0.05 * float(i % 2), 0.045, 0.012), "dark")
	if how == 1:
		for q in 14:
			var a := TAU * float(q) / 14.0
			f.box(Vector3(cos(a) * 0.23, 1.5 + sin(a) * 0.1, sin(a) * 0.05 + 0.22), Vector3(0.1, 0.045, 0.03), "leaf", 1.0 + 0.1 * float(q % 3), Basis(Vector3.BACK, a + 0.8))


## A jar under a scrap of shade with a cup on a cord, for whoever comes: dry; then brimming and the cloth new; or the cup stands upside down.
static func _guest_jar(f: PoiFine, how: int) -> void:
	for q in 3:
		var a := TAU * float(q) / 3.0 + 0.5
		f.pole(Vector3(cos(a) * 0.34, -0.1, sin(a) * 0.34), Vector3(cos(a) * 0.14, 0.42, sin(a) * 0.14), 0.022, 0.02, "timber", 0.95, 5)
	f.lathe(PackedVector2Array([Vector2(0.0, 0.24), Vector2(0.1, 0.26), Vector2(0.25, 0.55), Vector2(0.24, 0.76), Vector2(0.12, 0.92), Vector2(0.15, 1.0), Vector2(0.12, 1.0), Vector2(0.1, 0.92), Vector2(0.0, 0.9)]), 14, "roof", 1.05)
	if how == 1:
		f.box(Vector3(0.0, 0.965, 0.0), Vector3(0.16, 0.02, 0.16), "water", 1.3)
	for x: float in [-0.5, 0.5]:
		f.pole(Vector3(x, -0.2, -0.3), Vector3(x, 1.85, -0.22), 0.025, 0.02, "timber", 1.0, 5)
	f.cloth(8, 5, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 1.1, 1.82 - 0.32 * v - 0.08 * sin(u * PI), -0.24 + v * 0.7),
		func(u: float, _v: float) -> String: return "accent" if how == 1 and int(u * 8.0) % 2 == 0 else "canvas")
	var cup := Vector3(0.34, 0.02, 0.3)
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.065, 0.1), Vector2(0.05, 0.1), Vector2(0.0, 0.03)]), 10, "iron", 1.2, 1.0,      # theme-lint: ok (a palette role, or the name of a form)
		Transform3D(Basis(Vector3.RIGHT, PI), cup + Vector3(0.0, 0.11, 0.0)) if how == 2 else Transform3D(Basis.IDENTITY, cup))


## A block of black stone hewn like an anvil, names cut round it: cold; then embers lie in its dish; or a hammer lies across it, head down.
static func _anvil_stone(f: PoiFine, how: int) -> void:
	f.box(Vector3(0.0, 0.16, 0.0), Vector3(0.7, 0.42, 0.56), "stone", 0.62, Basis.IDENTITY, 0.75)
	f.box(Vector3(0.0, 0.48, 0.0), Vector3(0.36, 0.28, 0.32), "stone", 0.6)
	f.box(Vector3(0.0, 0.74, 0.0), Vector3(0.84, 0.24, 0.44), "stone", 0.66)
	f.box(Vector3(0.54, 0.77, 0.0), Vector3(0.34, 0.14, 0.24), "stone", 0.64, Basis(Vector3.BACK, 0.05), 0.7)
	for i in 6:
		f.box(Vector3(-0.32 + 0.12 * float(i), 0.74, 0.222), Vector3(0.02, 0.12 - 0.03 * float(i % 2), 0.014), "gold", 1.0, Basis(Vector3.BACK, 0.25 * float(i % 3 - 1)))      # theme-lint: ok (a palette role, or the name of a form)
	if how == 1:
		for i in 7:
			f.box(Vector3(0.11 * cos(float(i) * 2.1), 0.885, 0.1 * sin(float(i) * 2.1)), Vector3(0.09, 0.07, 0.08), "ember" if i % 3 != 0 else "char", 1.3, Basis(Vector3.UP, float(i)))
	elif how == 2:
		f.pole(Vector3(-0.38, 0.9, 0.12), Vector3(0.24, 0.9, -0.1), 0.02, 0.018, "timber", 1.1, 6)
		f.box(Vector3(0.26, 0.93, -0.1), Vector3(0.12, 0.14, 0.24), "iron", 1.0, Basis(Vector3.UP, 0.34))      # theme-lint: ok (a palette role, or the name of a form)


## Stones laid up by everybody who passes, a pole in them, a blue cloth; afterwards it is higher and has a second cloth, or the cloth is gone.
static func _cairn(f: PoiFine, how: int) -> void:
	var rows := 5 if how == 1 else 4
	for y in rows:
		var n := 9 - y * 2 + (1 if how == 1 else 0)
		for i in maxi(n, 1):
			var a := TAU * (float(i) + 0.4 * float(y % 2)) / float(maxi(n, 1))
			var r := 0.5 - 0.115 * float(y)
			f.box(Vector3(cos(a) * r, 0.07 + 0.15 * float(y), sin(a) * r), Vector3(0.27 + 0.05 * float((i * 3 + y) % 3), 0.18, 0.23), "rubble", 1.25 + 0.12 * float((i * 5 + y) % 4), Basis(Vector3.UP, a * 1.7) * Basis(Vector3.BACK, 0.12 * float(i % 3 - 1)), 0.8)
	f.pole(Vector3(0.0, 0.2, 0.0), Vector3(0.06, 2.2, 0.0), 0.03, 0.02, "timber", 1.0, 6)
	if how == 2:
		f.box(Vector3(0.058, 2.0, 0.0), Vector3(0.06, 0.05, 0.06), "rope")
		return
	for i in (2 if how == 1 else 1):
		var top := Vector3(0.06, 2.12 - 0.3 * float(i), 0.0)
		f.cloth(9, 3, func(u: float, v: float) -> Vector3: return top + Vector3(u * 0.62, -0.2 * v - 0.16 * u * u, sin(u * 7.0 + float(i)) * 0.06),
			func(_u: float, _v: float) -> String: return "water")


## A hoop of hazel on a stick with a sign woven in it, and a carved pumpkin at its foot: unlit; lit; or turned with its face away.
static func _hoop(f: PoiFine, how: int) -> void:
	f.pole(Vector3(0.0, -0.2, 0.0), Vector3(-0.05, 1.25, 0.0), 0.022, 0.018, "timber", 0.9, 6)
	var mid := Vector3(-0.05, 1.6, 0.0)
	for q in 16:
		var a0 := TAU * float(q) / 16.0
		var a1 := TAU * float(q + 1) / 16.0
		f.pole(mid + Vector3(cos(a0), sin(a0), 0.0) * 0.36, mid + Vector3(cos(a1), sin(a1), 0.0) * 0.36, 0.016, 0.016, "bark", 1.0, 5)
	for q in 5:                                              # a star of five, in one thread
		var b0 := TAU * float(q) / 5.0 + PI * 0.5
		var b1 := TAU * float(q + 2) / 5.0 + PI * 0.5
		f.pole(mid + Vector3(cos(b0), sin(b0), 0.0) * 0.35, mid + Vector3(cos(b1), sin(b1), 0.0) * 0.35, 0.007, 0.007, "cloth", 1.0, 4)
	var at := Vector3(0.12, 0.0, 0.3)
	f.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.14, 0.02), Vector2(0.23, 0.14), Vector2(0.21, 0.27), Vector2(0.06, 0.33), Vector2(0.0, 0.3)]), 14, "lamp", 0.8, 0.95, Transform3D(Basis.IDENTITY, at))
	f.pole(at + Vector3(0.0, 0.3, 0.0), at + Vector3(0.05, 0.42, 0.0), 0.02, 0.014, "leaf", 0.7, 5)
	var face := -1.0 if how == 2 else 1.0
	var role := "ember" if how == 1 else "dark"
	for x: float in [-0.085, 0.085]:
		f.box(at + Vector3(x, 0.2, 0.19 * face), Vector3(0.055, 0.05, 0.05), role, 1.3)
	for i in 4:
		f.box(at + Vector3(-0.09 + 0.06 * float(i), 0.1 + 0.012 * float(i % 2), 0.205 * face), Vector3(0.045, 0.035, 0.05), role, 1.3)


## Three faces one over another, the topmost with a bird's beak; afterwards flowers hang round its neck, or a cloth is bound over the eyes.
static func _post(f: PoiFine, how: int) -> void:
	f.lathe(PackedVector2Array([Vector2(0.0, -0.1), Vector2(0.17, -0.1), Vector2(0.15, 2.0), Vector2(0.0, 2.05)]), 10, "timber", 0.9)
	for i in 3:
		var y := 0.42 + 0.6 * float(i)
		f.box(Vector3(0.0, y, 0.05), Vector3(0.36, 0.44, 0.3), "timber", 1.02 + 0.06 * float(i), Basis.IDENTITY, 0.86)
		f.box(Vector3(0.0, y + 0.15, 0.19), Vector3(0.34, 0.06, 0.08), "timber", 0.8)
		if not (how == 2 and i == 2):
			for x: float in [-0.085, 0.085]:
				f.box(Vector3(x, y + 0.07, 0.2), Vector3(0.075, 0.06, 0.03), "bone", 1.1)
				f.box(Vector3(x, y + 0.07, 0.219), Vector3(0.03, 0.035, 0.012), "dark")
		if i == 2:
			f.pole(Vector3(0.0, y + 0.0, 0.18), Vector3(0.0, y - 0.1, 0.5), 0.06, 0.015, "accent", 1.0, 6)
		else:
			f.box(Vector3(0.0, y - 0.02, 0.215), Vector3(0.06, 0.1, 0.06), "timber", 1.1)
			f.box(Vector3(0.0, y - 0.13, 0.2), Vector3(0.18, 0.05, 0.03), "cloth")
	if how == 1:
		for q in 16:
			var a := TAU * float(q) / 16.0
			f.box(Vector3(cos(a) * 0.25, 1.28 - 0.1 * sin(a), 0.04 + sin(a) * 0.24), Vector3(0.075, 0.06, 0.075), "accent" if q % 2 == 0 else "leaf", 1.2, Basis(Vector3.UP, a))
	elif how == 2:
		f.box(Vector3(0.0, 1.69, 0.06), Vector3(0.38, 0.11, 0.34), "canvas", 1.1)
