extends RefCounted
## The lord's hunting lodge in the deep wood: a long log hall with antlers on its gables and over its door, a fire one can
## roast a stag at, trophies and boards inside; a kennel of three stalls with a run, a game rack, and by the gate the
## poacher's cage on its chain (it swings; what is in it follows content.gore). Differs by side, length, porch, trophies.

const B := preload("res://world/pois/bodies/ct/ct_bodies.gd")
const Y := preload("res://world/pois/bodies/ct/ct_yard.gd")
const Out := preload("res://world/pois/bodies/ct/ct_outbuildings.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var s := -1 if c.r01() < 0.5 else 1
	var w := c.rint(56, 82)
	var x0 := clampi(-s * c.rint(2, 26) - w / 2, -86, 86 - w)
	var z1 := c.rint(-30, -14)
	var z0 := z1 - c.rint(38, 52)
	var hv := c.rint(23, 30)
	var porch := c.r01() < 0.6
	var h := B.house(c, x0, z0, x0 + w, z1, hv, {"walls": "log", "roof": "gable", "gable": "logwall", "leaf": "open" if B.lived_in(c) else "shut",
		"windows": [["s", x0 + 14, 3], ["s", x0 + w - 14, 3], ["n", x0 + 12, 2], ["n", x0 + w - 12, 2], ["w", (z0 + z1) / 2, 3], ["e", (z0 + z1) / 2, 3]]})
	var mx := x0 + w / 2
	# a porch on four trunks
	for px: int in ([-16, -8, 8, 16] if porch else []):
		B.box(c, "bark", mx + px, 0, z1 + 14, mx + px + 1, 20, z1 + 15)
	for t in (15 if porch else 0):
		B.box(c, "roof", mx - 20, 24 - t / 4, z1 + 1 + t, mx + 21, 25 - t / 4, z1 + 1 + t)
	B.bands(c, "plank", mx - 18, 0, z1 + 1, mx + 18, 0, z1 + 16, 1)
	antlers(c, Vector3(mx, 21, z1 + 2), Vector3(1, 0, 0), 7)
	for gx: Array in [[x0 - 1, -1], [x0 + w + 1, 1]]:
		antlers(c, Vector3(gx[0], hv + 8, (z0 + z1) / 2), Vector3(0, 0, 1), 11)
	# inside
	B.hearth(c, mx, z0 + 3, int(h["top"]))
	B.table(c, mx - 24, z0 + 18, 14, 7)
	B.table(c, mx + 11, z0 + 18, 14, 7)
	for q in 3:
		B.stool(c, mx - 23 + q * 5, z0 + 27)
		B.stool(c, mx + 12 + q * 5, z0 + 27)
	B.bed(c, x0 + 4, z0 + 4, "hide")
	B.bed(c, x0 + w - 11, z0 + 4, "hide")
	B.shelf(c, mx - 24, mx - 12, 14, z0 + 2, [PoiCanvas.METAL, "bone", "hide", "feather"])
	for q2 in c.rint(2, 3):
		antlers(c, Vector3(mx - 20 + q2 * 20, 18, z0 + 3 if q2 != 1 else z0 + 6), Vector3(1, 0, 0), 5)
	B.box(c, "hide", mx - 9, 1, z0 + 17, mx + 8, 1, z0 + 28)      # a bearskin
	B.box(c, "hide", mx - 2, 1, z0 + 29, mx + 1, 1, z0 + 31)
	if PoiBody.did(spec, "gift"):
		B.box(c, "straw", mx + 7, 1, z1 + 2, mx + 10, 3, z1 + 4)
	B.at(c, "act:gift", c.cx + mx + 3, c.gy, c.cz + z1 + 21)
	B.way_in(c, [Vector3i(mx, 0, z1 + 24), Vector3i(mx, 1, z1 + 8), Vector3i(mx, 1, z1 - 1), Vector3i(mx, 1, z0 + 30)])
	B.at(c, "enter", c.cx + mx, c.gy + 1, c.cz + z1)
	B.at(c, "stand:talk", c.cx + mx, c.gy + 1, c.cz + z1 + 8)
	B.at(c, "person:night", c.cx + mx, c.gy + 1, c.cz + z0 + 14)
	c.add_struct(c.cx + x0 - 3, c.cz + z0 - 3, c.cx + x0 + w + 3, c.cz + z1 + 16, c.gy, c.gy + int(h["top"]))
	match c.rint(0, 3):                    # what the lords before added: a watch tower, a wing for guests, a store
		0: _watch(c, x0 - 9 if x0 > -64 else x0 + w + 9, z0 + 10, c.rint(44, 60))
		1:
			if x0 + w < 58:
				B.house(c, x0 + w + 1, z0 + 6, x0 + w + 27, mini(z1 + 22, 6), 20, {"walls": "log", "gable": "logwall", "shut_up": true, "leaf": "shut"})
			else:
				B.house(c, x0 - 27, z0 + 6, x0 - 1, mini(z1 + 22, 6), 20, {"walls": "log", "gable": "logwall", "shut_up": true, "leaf": "shut"})
		2: Out.annex(c, x0 - 15 if x0 > -70 else x0 + w + 1, z0 + 6, x0 - 1 if x0 > -70 else x0 + w + 15, z1 - 8, 14, -1 if x0 > -70 else 1, "logwall")
	var ks := s if c.r01() < 0.6 else -s
	var k := Y.spot_for(c, spec, 20, 28)
	if k.x > 900 or absi(k.x) < 24:
		k = Vector2i(ks * 60, c.rint(10, 34))
	ks = 1 if k.x > 0 else -1
	_kennel(c, k.x + ks * 7, k.y, ks, B.done(spec, "hounds"))
	var rk := Y.spot_for(c, spec, 17, 8, -10)
	if rk.x < 900:
		_rack(c, rk.x, rk.y)
	var po := Y.spot_for(c, spec, 16, 6, 20)
	if po.x > 900:
		po = Vector2i(s * 22, 68)
	_poacher(c, po.x, po.y, spec)
	# the gate: two posts and a lintel of antler
	if c.r01() < 0.55:
		_gate(c)
	var pd := Y.spot_for(c, spec, 4, 4, 0)
	B.at(c, "person:day", c.cx + (pd.x if pd.x < 900 else -s * 24), c.gy, c.cz + (pd.y if pd.x < 900 else 36))
	Y.about(c, spec, c.rint(2, 5), ["woodpile", "well", "boulder", "stump", "thorn", "wreck", "hayrick", "trough", "bench", "grindstone", "stones", "fence"])


static func _gate(c: PoiCanvas) -> void:
	for gp: int in [-14, 14]:
		B.box(c, "timber", gp, 0, 76, gp + 1, 26, 77)
	B.box(c, "timber", -16, 24, 76, 17, 26, 77)
	antlers(c, Vector3(0, 27, 77), Vector3(1, 0, 0), 9)


## A tower of trunks to see the drive from: closed below, open under its roof.
static func _watch(c: PoiCanvas, x: int, z: int, hv: int) -> void:
	for q: Array in [[-7, -7], [6, -7], [-7, 6], [6, 6]]:
		B.box(c, "bark", x + q[0], 0, z + q[1], x + q[0] + 1, hv, z + q[1] + 1)
	B.bands(c, "logwall", x - 6, 0, z - 6, x + 6, 16, z + 6, 2)
	for y: int in [hv - 18, hv - 10]:
		B.box(c, "timber", x - 8, y, z - 8, x + 8, y, z + 8)
	B.cut(c, x - 6, hv - 10, z - 6, x + 6, hv - 10, z + 6)
	for t in 10:
		B.box(c, "roof", x - 10 + t, hv + t, z - 10 + t, x + 10 - t, hv + t, z + 10 - t)
	for r2 in range(2, hv - 18, 3):
		B.box(c, "timber", x - 2, r2, z + 8, x + 2, r2, z + 8)
	for e: int in [-3, 3]:
		B.box(c, "timber", x + e, 0, z + 8, x + e, hv - 17, z + 8)


## Antlers spread along `dir` from a skull at `p`.
static func antlers(c: PoiCanvas, p: Vector3, dir: Vector3, n: int) -> void:
	B.box(c, "bone", int(p.x) - 1, int(p.y) - 2, int(p.z) - 1, int(p.x) + 1, int(p.y), int(p.z) + 1)
	for s: float in [-1.0, 1.0]:
		var tip := p + dir * s * float(n) + Vector3(0, n * 0.7, 0)
		B.rod(c, "bone", p, p + dir * s * n * 0.6 + Vector3(0, n * 0.25, 0), 1)
		B.rod(c, "bone", p + dir * s * n * 0.6 + Vector3(0, n * 0.25, 0), tip, 1)
		for q: float in [0.4, 0.7]:
			var b := p + dir * s * n * q + Vector3(0, n * 0.2 * q, 0)
			B.rod(c, "bone", b, b + Vector3(0, n * 0.55, 0), 1)


static func _kennel(c: PoiCanvas, x: int, z: int, s: int, fed: bool) -> void:
	B.at(c, "act:hounds", c.cx + x - s * 32, c.gy, c.cz + z)
	if fed:
		for q4 in 3:
			c.disc("timber", c.cx + x - s * 21, c.cz + z - 16 + q4 * 11, 2.4, c.gy, c.gy + 1, 1)
			B.box(c, "bone", x - s * 21 - 1, 2, z - 16 + q4 * 11, x - s * 21 + 1, 2, z - 15 + q4 * 11)
	for q in 3:
		var z0 := z - 24 + q * 13
		B.bands(c, "plank", x - 8, 0, z0, x + 8, 8, z0 + 12, 2)
		B.cut(c, x - 6, 1, z0 + 2, x + 6, 7, z0 + 10)
		B.cut(c, x - 8 if s > 0 else x + 7, 1, z0 + 3, x - 7 if s > 0 else x + 8, 7, z0 + 9)
		B.box(c, "straw", x - 6, 0, z0 + 2, x + 6, 0, z0 + 10)
		B.at(c, ["beast:hound", "beast:hound2", "beast:hound3"][q], c.cx + x - s * 16, c.gy, c.cz + z0 + 6)
	for t in 20:
		B.box(c, "roof", x - s * 10 + s * t, 9 + (19 - absi(t - 0)) / 5, z - 26, x - s * 10 + s * t, 10 + (19 - t) / 5, z + 17)
	for y: int in [2, 5, 8]:             # the run
		B.box(c, "timber", x - s * 26, y, z - 24, x - s * 26, y, z + 4)
		B.box(c, "timber", mini(x - s * 26, x - s * 9), y, z - 24, maxi(x - s * 26, x - s * 9), y, z - 24)
		B.box(c, "timber", mini(x - s * 26, x - s * 9), y, z + 15, maxi(x - s * 26, x - s * 9), y, z + 15)
	for pz: int in [-24, -10, 4, 15]:
		B.box(c, "timber", x - s * 26, 0, z + pz, x - s * 26, 10, z + pz)
	for q2 in 3:
		B.box(c, "bone", x - s * 19 + c.rint(-3, 3), 0, z - 12 + q2 * 8, x - s * 17 + c.rint(-2, 3), 0, z - 12 + q2 * 8)


## The rack: a stag by the heels ("off": hides and birds only).
static func _rack(c: PoiCanvas, x: int, z: int) -> void:
	for px: int in [-14, 14]:
		B.rod(c, "timber", Vector3(x + px, 0, z - 6), Vector3(x + px, 20, z), 2)
		B.rod(c, "timber", Vector3(x + px, 0, z + 6), Vector3(x + px, 20, z), 2)
	B.box(c, "timber", x - 16, 20, z, x + 16, 21, z + 1)
	B.box(c, "hide", x + 5, 8, z, x + 12, 19, z)
	for q in 3:
		B.box(c, "rope", x + 1 - q * 3, 17, z, x + 1 - q * 3, 19, z)
		B.box(c, "feather", x + 1 - q * 3, 13, z, x + 1 - q * 3 + 1, 16, z + 1)
	if c.gore != "off":
		B.box(c, "rope", x - 10, 17, z, x - 10, 19, z)
		B.limb(c, "hide", Vector3(x - 10, 17, z), Vector3(x - 10, 7, z), 1.5, 2.8)
		B.limb(c, "hide", Vector3(x - 10, 7, z), Vector3(x - 8, 3, z + 1), 1.6, 1.2)
		B.box(c, "bone", x - 13, 1, z + 1, x - 7, 2, z + 1)
	if c.gore == "full":
		B.box(c, "stain", x - 13, 0, z - 2, x - 6, 0, z + 3)


static func _poacher(c: PoiCanvas, x: int, z: int, spec: Dictionary) -> void:
	B.stones(c, "stone", x - 3, 0, z - 3, x + 4, 2, z + 4)
	B.box(c, "timber", x, 0, z, x + 1, 38, z + 1)
	B.box(c, "timber", x, 37, z, x + 14, 38, z + 1)
	B.rod(c, "timber", Vector3(x + 1, 28, z), Vector3(x + 9, 37, z), 2)
	var m := B.mover(c, "cage", c.at_m(c.cx + x + 13, c.gy + 37, c.cz + z), Vector2(0.7, 0.7), 4.0, B.swing(c, 4.0))
	B.cage(m, B.hang_top(m) - 5, B.done(spec, "laid") or PoiBody.did(spec, "mo_cut"))      # (cut down: its moment)
	# the snare that hanged him, nailed to the post
	B.box(c, "rope", x - 1, 14, z, x - 1, 17, z)
	B.at(c, "look:law", c.cx + x + 4, c.gy, c.cz + z + 8)


static func parts(spec: Dictionary) -> Array:
	return B.parts_of(draw, spec)


static func draw_part(id: String, c: PoiCanvas, spec: Dictionary) -> void:
	B.part_of(draw, id, c, spec)
