class_name MonsterForms
extends RefCounted
## Bodies for the species MonsterRigBuilder has no hand-made rig for, from their row in data/monsters/forms.json: a biped
## (people, the walking dead, trolls, golems, spirits of fire and water), a beast on four legs (hounds, bears, rats,
## crocodiles, drakes), a serpent, a blob, a swarm and a wisp. Each is drawn with the builder's own operations (ell, tube,
## loft) in the species' palette and carries the parts OccupantBody moves: body, head, arm_l, arm_r, leg_l, leg_r. Before
## this a dungeon's bandits, wights and trolls fought unseen: the bestiary skips a species whose rig does not build.
## Deterministic from (species, variant seed); no raw random numbers.

const REL := "monsters/forms.json"
## The keys of a row that name palette groups.
const GROUP_KEYS := ["skin", "cloth", "trim", "eyes", "beard", "hood", "mask", "wraps", "growth", "cracks", "spikes", "staff", "coat", "belly",
	"crest", "thin", "ribs", "crown", "spines", "band", "horns", "torso", "wing"]
const BIPED_VOXEL := 1.0 / 16.0
const BEAST_VOXEL := 1.0 / 32.0

static var _rows: Dictionary = {}
static var _own: Dictionary = {}                 # colours no species palette has (forms.json `palette`)
static var _lock := Mutex.new()


static func rows() -> Dictionary:
	_lock.lock()
	if _rows.is_empty():
		var v: Variant = DataRoot.load_json(REL)
		if v is Dictionary:
			_own = (v as Dictionary).get("palette", {})
			_rows = (v as Dictionary).get("forms", {})
	_lock.unlock()
	return _rows


static func has(species: String) -> bool:
	return rows().has(species)


## The species' radius (m) for standing off and for blows, `fallback` when it has no row or none in it.
static func radius(species: String, fallback: float) -> float:
	return float((rows().get(species, {}) as Dictionary).get("radius", fallback))


## Builds `species` into the builder `b`; returns {plan, voxel, hover} for its rig header.
static func make(b: MonsterRigBuilder, species: String, vseed: int) -> Dictionary:
	var o: Dictionary = rows().get(species, {})
	b.pal.reset_added()
	for k: String in GROUP_KEYS:
		if o.get(k) is String and String(o[k]) != "" and not b.pal.ensure(StringName(String(o[k])), _own.get(String(o[k]), [])):
			push_warning("MonsterForms: %s has no colour '%s'" % [species, o[k]])
	for g: StringName in [&"flame", &"tusk", &"horn"]:
		b.pal.ensure(g)
	match String(o.get("form", "")):
		"biped":
			_biped(b, o, vseed)
			return {plan = "biped_barony", voxel = BIPED_VOXEL, hover = 0.0}
		"beast":
			_beast(b, o, vseed)
			return {plan = "quadruped_canid", voxel = 1.0 / float(o.get("grid", 32)), hover = 0.0}
		"serpent":
			_serpent(b, o, vseed)
			return {plan = "serpentine", voxel = 1.0 / float(o.get("grid", 32)), hover = 0.0}
		"blob":
			_blob(b, o, vseed)
			return {plan = "blob", voxel = BEAST_VOXEL, hover = 0.0}
		"swarm":
			_swarm(b, o, vseed)
			return {plan = "swarm_cloud", voxel = 1.0 / 46.0, hover = 0.6}
		"wisp":
			_wisp(b, o, vseed)
			return {plan = "spirit", voxel = BEAST_VOXEL, hover = 0.7}
	return {}


static func _g(o: Dictionary, k: String, d := "") -> StringName:
	return StringName(String(o.get(k, d)))


## `gname` in form shading, broken here and there by a darker voxel, or by `accent` in thin wandering lines.
static func _paint(b: MonsterRigBuilder, gname: StringName, vseed: int, accent: StringName = &"", much := 0.0) -> Callable:
	return func(x: int, y: int, z: int, n: Vector3) -> Array:
		if accent != &"" and absf(VoxelVolume.value_noise((x + z) / 3.1, y / 3.4, vseed) - 0.5) < much:
			return [accent, 0 if VoxelVolume.hash3(x, y, z) < 0.6 else 1]
		var s := b.pal.shade_index(n, gname)
		if VoxelVolume.hash3(x + vseed * 7, y, z) < 0.13:
			s += 1
		return [gname, s]


## The frontmost voxel of the part in hand at (x, y) painted `gname`.
static func _face(b: MonsterRigBuilder, x: int, y: int, gname: StringName, shade := 0) -> void:
	for z in range(60, -30, -1):
		if b._get_px(x, y, z) != 0:
			b._px(x, y, z, gname, shade)
			return


# ------------------------------------------------------------------ on two legs

static func _biped(b: MonsterRigBuilder, o: Dictionary, vseed: int) -> void:
	var leg := float(o.get("leg", 11))
	var tor := float(o.get("torso", 9))
	var w := float(o.get("w", 4.2))
	var r := float(o.get("r", 1.35))
	var hr := float(o.get("hr", 3.3))
	var hunch := float(o.get("hunch", 0))
	var skin := _g(o, "skin", "skin")
	var cloth := _g(o, "cloth", "rag")
	var trim := _g(o, "trim", "rope")
	var accent := _g(o, "cracks")
	if accent == &"":
		accent = _g(o, "wraps")
	var much := float(o.get("vein", 0.035)) if o.has("cracks") else 0.0
	var robe := bool(o.get("robe", 0))
	var bare := skin == cloth
	var c := Vector3(8.0, 0.0, 6.0)
	var W := int(ceil(w)) + 5
	var sh := leg + tor                                       # shoulder height
	var body := _paint(b, cloth, vseed, accent, much)

	b._begin(&"body", &"", Vector3(c.x, leg, c.z), Vector3i(int(c.x) - W, 0, int(c.z) - W), Vector3i(W * 2 + 1, int(sh) + 6, W * 2 + 4 + int(hunch)))
	b._ell(Vector3(c.x, leg + tor * 0.30, c.z), Vector3(w * 0.86, tor * 0.42, w * 0.66), cloth, body)
	b._ell(Vector3(c.x, leg + tor * 0.68, c.z + hunch * 0.35), Vector3(w, tor * 0.42, w * 0.72), cloth, body)
	b._tube(Vector3(c.x - w * 0.95, sh - 1.0, c.z + hunch * 0.4), Vector3(c.x + w * 0.95, sh - 1.0, c.z + hunch * 0.4), r * 1.25, r * 1.25, cloth)
	b._tube(Vector3(c.x, sh - 1.0, c.z + hunch * 0.5), Vector3(c.x, sh + 1.6, c.z + hunch * 0.9), r * 1.15, r, skin)
	if robe:
		for y in range(1, int(leg + 2)):
			var t := 1.0 - y / (leg + 2.0)
			var rr := w * (0.72 + 0.42 * t)
			for z in range(-W, W + 1):
				for x in range(-W, W + 1):
					var d := Vector2(x + 0.5, (z + 0.5) * 1.15).length()
					if d <= rr and d > rr - 1.8:
						var hem := y < 3 + int(VoxelVolume.hash3(x, vseed, z) * 3.0)
						if hem and VoxelVolume.hash3(x, y, z) < 0.35:
							continue
						var fold := posmod(int(atan2(float(z), float(x)) * 4.0 + 20.0), 2)
						b._px(int(c.x) + x, y, int(c.z) + z, trim if y == 2 and not hem else cloth, 1 + fold + (1 if z < 0 else 0))
	if not bare:
		for z in range(-W, W + 1):                             # the belt
			for x in range(-W, W + 1):
				for y: int in [int(leg) + 1, int(leg) + 2]:
					if b._get_px(int(c.x) + x, y, int(c.z) + z) != 0:
						b._px(int(c.x) + x, y, int(c.z) + z, trim, 1 if y == int(leg) + 1 else 0)
		for y in range(int(leg) + 3, int(sh) - 1):              # an open collar or a strap across
			_face(b, int(c.x) - 3 + int((y - leg) * 0.6), y, trim, 1)
	var grow := _g(o, "growth")
	if grow != &"":
		for i in 22:
			var gx := int(c.x + (VoxelVolume.hash3(i, 1, vseed) - 0.5) * w * 2.0)
			var gy := int(leg + 2 + VoxelVolume.hash3(i, 2, vseed) * (tor - 1.0))
			for k in 1 + int(VoxelVolume.hash3(i, 3, vseed) * 4.0):
				_face(b, gx, gy - k, grow, k % 3)
	if o.has("spikes"):
		for s: float in [-1.0, 1.0]:
			for k in 3:
				b._tube(Vector3(c.x + s * w * (0.5 + 0.2 * k), sh - 1.0, c.z - 1.0 - k), Vector3(c.x + s * (w * 0.6 + 1.6 * k), sh + 3.5 - k * 0.6, c.z - 2.5 - k), 1.3, 0.92, _g(o, "spikes"))

	_head(b, o, vseed, Vector3(c.x, sh + 1.2 + hr * 0.92, c.z + hunch * 1.1 + 0.4), hr, sh)

	for side: int in [-1, 1]:
		var lx := c.x + side * w * 0.48
		var lr := r * (1.12 if w > 6.0 else 1.0)
		var lw := int(ceil(lr)) + 2
		b._begin(&"leg_l" if side < 0 else &"leg_r", &"body", Vector3(lx, leg, c.z), Vector3i(int(lx) - lw, 0, int(c.z) - lw), Vector3i(lw * 2 + 1, int(leg) + 3, lw * 2 + 5))
		var hose := cloth if not robe else skin
		b._tube(Vector3(lx, leg, c.z), Vector3(lx + side * 0.3, leg * 0.5, c.z + 0.5), lr * 1.15, lr, hose)
		b._tube(Vector3(lx + side * 0.3, leg * 0.5, c.z + 0.5), Vector3(lx + side * 0.4, 1.2, c.z), lr, lr * 0.9, trim if not bare and trim in [&"leather", &"iron"] else skin)
		b._ell(Vector3(lx + side * 0.4, 1.0, c.z + 1.3), Vector3(lr * 1.05, 1.05, lr + 1.3), skin if bare else &"leather")

	var reach := float(o.get("arm", 1.0)) * (tor * 0.55 + 3.4)
	_arm(b, o, -1, Vector3(c.x - w * 1.02 - r * 0.4, sh - 1.2, c.z + hunch * 0.4), reach, r, skin, cloth)
	_arm(b, o, 1, Vector3(c.x + w * 1.02 + r * 0.4, sh - 1.2, c.z + hunch * 0.4), reach, r, skin, cloth)


static func _head(b: MonsterRigBuilder, o: Dictionary, vseed: int, at: Vector3, hr: float, sh: float) -> void:
	var skin := _g(o, "skin", "skin")
	var eyes := _g(o, "eyes", "black")
	var style := String(o.get("head", "bare"))
	var hood := _g(o, "hood", String(o.get("cloth", "rag")))
	var trim := _g(o, "trim", "iron")
	var m := int(ceil(hr)) + 5
	b._begin(&"head", &"body", Vector3(at.x, sh + 0.5, at.z - 0.4), Vector3i(int(at.x) - m, int(sh) - 3, int(at.z) - m), Vector3i(m * 2 + 1, int(hr * 2.0) + 15, m * 2 + 4))
	b._ell(at, Vector3(hr * 0.94, hr, hr), skin, _paint(b, skin, vseed, _g(o, "cracks"), 0.03 if o.has("cracks") else 0.0))
	b._ell(at + Vector3(0.0, -hr * 0.62, hr * 0.30), Vector3(hr * 0.70, hr * 0.50, hr * 0.68), skin)      # the jaw
	var ex := maxi(1, int(round(hr * 0.42)))
	var ey := int(at.y + 0.2)
	var cx := int(at.x)
	for side: int in [-1, 1]:
		var x := cx + side * ex - (1 if side < 0 else 0)
		_face(b, x, ey + 1, skin, 3)                                    # a brow over each eye
		_face(b, x, ey, eyes, 0)
		if hr > 3.7:
			_face(b, x + side, ey, eyes, 0)
	if skin == &"bone" or style == "skullmask":
		for y in range(ey - 1, ey + 2):
			for side: int in [-1, 1]:
				_face(b, cx + side * ex - (1 if side < 0 else 0), y, eyes if y == ey else &"black", 0)
	if bool(o.get("nose", 0)):
		b._tube(at + Vector3(0.0, -0.2, hr * 0.8), at + Vector3(0.0, -1.6, hr + 1.8), 1.1, 0.95, skin)
	else:
		_face(b, cx, ey - 1, skin, 0)
	for x in range(cx - ex, cx + ex):
		_face(b, x, ey - 3, &"dark", 0)
	if bool(o.get("tusks", 0)):
		for side: int in [-1, 1]:
			b._tube(at + Vector3(side * hr * 0.42, -hr * 0.75, hr * 0.85), at + Vector3(side * hr * 0.55, -hr * 0.1, hr * 1.2), 0.92, 0.92, &"tusk")
	if bool(o.get("mandibles", 0)):
		for side: int in [-1, 1]:
			b._tube(at + Vector3(side * 1.6, -hr * 0.6, hr * 0.8), at + Vector3(side * 0.8, -hr * 0.95, hr * 1.5), 0.95, 0.92, &"black")
			_face(b, cx + side * 3 - (1 if side < 0 else 0), ey + 2, eyes, 0)
	if bool(o.get("ears", 0)):
		for side: int in [-1, 1]:
			b._tube(at + Vector3(side * hr * 0.8, 0.2, -0.3), at + Vector3(side * (hr + 3.4), 1.8, -1.2), 1.2, 0.92, skin)
	if o.has("mask"):
		for x in range(cx - 3, cx + 3):
			for y in range(ey - 4, ey - 1):
				_face(b, x, y, _g(o, "mask"), 1 if y == ey - 2 else 2)
	if o.has("beard"):
		var bg := _g(o, "beard")
		for k in int(hr * 1.6):
			var half := int(hr * 0.62 - k * 0.42)
			for x in range(-half, half + 1):
				for d in 2:
					b._px(cx + x, int(at.y - hr * 0.55) - k, int(at.z + hr * 0.92) - d, bg, (absi(x) + k) % 3)
	match style:
		"hood", "skullmask", "scarf", "hair":
			var low := {"hood": -0.95, "skullmask": -0.95, "scarf": 0.25, "hair": -0.9}[style] as float
			b._ell(at + Vector3(0.0, 0.35, -0.5), Vector3(hr + 0.9, hr + 0.7, hr + 0.8), hood, func(_x: int, _y: int, _z: int, n: Vector3) -> Array:
				if n.y < low or (n.z > 0.42 and n.y < 0.62):
					return [skin, 3] if n.length() < 0.8 else [&"", -1]
				return [hood, b.pal.shade_index(n, hood)])
			if style == "skullmask":
				for y in range(ey - 3, ey + 4):
					for x in range(cx - 3, cx + 3):
						if not (y in [ey, ey - 1] and absi(x - cx + (1 if x < cx else 0)) in [1, 2]):
							_face(b, x, y, &"bone", 0 if y > ey else 1)
			if style in ["hood", "hair"]:
				b._tube(at + Vector3(0.0, -hr * 0.4, -hr * 0.8), Vector3(at.x, sh - 1.0, at.z - hr * 0.9), hr * 0.6, hr * 0.75, hood)
		"helm", "horned":
			var metal := trim if trim != &"rope" else &"iron"
			b._ell(at + Vector3(0.0, 0.7, -0.1), Vector3(hr + 0.7, hr + 0.4, hr + 0.6), metal, func(_x: int, _y: int, _z: int, n: Vector3) -> Array:
				return [metal, b.pal.shade_index(n, metal)] if n.y > 0.12 or (n.z < -0.2 and n.y > -0.5) else [&"", -1])
			for y in range(ey - 2, ey + 3):
				_face(b, cx, y, metal, 0)
			if style == "horned":
				for side: int in [-1, 1]:
					var root := at + Vector3(side * (hr + 0.2), hr * 0.5, 0.0)
					b._tube(root, root + Vector3(side * 2.6, 1.4, 0.4), 1.2, 1.0, &"horn")
					b._tube(root + Vector3(side * 2.6, 1.4, 0.4), root + Vector3(side * 3.0, 4.2, 1.0), 1.0, 0.92, &"horn")
		"crown":
			for k in 28:
				var a := TAU * k / 28.0
				var px := int(round(at.x - 0.5 + cos(a) * (hr * 0.96)))
				var pz := int(round(at.z - 0.5 + sin(a) * (hr * 0.98)))
				for y in 2 + (2 if k % 4 == 0 else 0):
					b._px(px, int(at.y + hr * 0.5) + y, pz, trim, y % 2)
		"hat":
			var top := int(at.y + hr * 0.45)
			for z in range(-m, m + 1):
				for x in range(-m, m + 1):
					var d := Vector2(x, z).length()
					if d <= hr + 2.6:
						b._px(cx + x, top, int(at.z) + z, hood, 1 if d > hr + 1.0 else 2)
					for y in range(1, 7):
						if d <= hr * (1.0 - y * 0.13):
							b._px(cx + x + y / 4, top + y, int(at.z) + z - y / 3, hood, 2 if x < 0 else 1)
		"flames":
			for k in 7:
				var a := TAU * k / 7.0
				var h := hr * (0.9 + 0.9 * VoxelVolume.hash3(k, 4, vseed))
				b._tube(at + Vector3(cos(a) * hr * 0.5, hr * 0.5, sin(a) * hr * 0.5), at + Vector3(cos(a) * hr * 0.6, hr * 0.6 + h, sin(a) * hr * 0.4 - 0.8), 1.3, 0.92, _g(o, "crest", String(skin)), k % 3)


static func _arm(b: MonsterRigBuilder, o: Dictionary, side: int, sh: Vector3, reach: float, r: float, skin: StringName, cloth: StringName) -> void:
	var elbow := sh + Vector3(side * 0.9, -reach * 0.52, 0.6)
	var hand := elbow + Vector3(side * -0.1, -reach * 0.30, reach * 0.36)
	var lo := Vector3i(int(minf(sh.x, hand.x) - 7), int(hand.y) - 9, int(sh.z) - 6)
	b._begin(&"arm_l" if side < 0 else &"arm_r", &"body", sh, lo, Vector3i(15 + int(absf(sh.x - hand.x)), int(sh.y - hand.y) + 34, 30 + int(reach * 0.4)))
	b._tube(sh, elbow, r * 1.08, r * 0.95, cloth)
	b._tube(elbow, hand, r * 0.95, r * 0.88, skin)
	b._ell(hand + Vector3(0, -0.2, 0.4), Vector3(r * 0.98, r * 1.05, r * 1.1), skin)
	var trim := _g(o, "trim", "iron")
	var big := 1.55 if r > 2.2 else 1.0
	if side < 0:
		match String(o.get("off", "")):
			"shield":
				var c := hand + Vector3(-1.4, 1.4, 1.4)
				for y in range(-6, 7):
					for z in range(-6, 7):
						var d := Vector2(y, z).length()
						if d <= 6.2:
							b._px(int(c.x), int(c.y) + y, int(c.z) + z, trim if d > 5.2 or d < 1.5 else &"plank", 1 if (z + 8) % 3 else 2)
							b._px(int(c.x) + 1, int(c.y) + y, int(c.z) + z, &"plank", 2)
			"lantern":
				b._tube(hand, hand + Vector3(0.0, -2.0, 1.0), 0.92, 0.92, &"iron")
				b._ell(hand + Vector3(0.0, -4.0, 1.0), Vector3(1.6, 2.0, 1.6), &"flame")
				for dx: int in [-2, 1]:
					b._tube(hand + Vector3(dx + 0.5, -6.0, 1.0), hand + Vector3(dx + 0.5, -2.0, 1.0), 0.92, 0.92, &"iron")
	var wpn := String(o.get("weapon", ""))
	if wpn in ["claws", "fists"] or (side < 0 and wpn == ""):
		if wpn == "claws":
			for k in 3:
				b._tube(hand + Vector3((k - 1) * r * 0.8, -0.4, r), hand + Vector3((k - 1) * r * 0.9, -1.4, r + 2.4 * big), 0.92, 0.92, &"horn")
		elif wpn == "fists":
			b._ell(hand + Vector3(0, -0.6, 0.5), Vector3(r * 1.35, r * 1.3, r * 1.35), skin)
		return
	if side < 0:
		return
	var grip := hand + Vector3(0.0, 0.0, r)
	var up := Vector3(0.0, 0.82, 0.57)
	match wpn:
		"sword", "cutlass":
			b._tube(grip - up * 1.5, grip + up * 1.5, 0.95, 0.95, &"leather")
			b._tube(grip + up * 1.8 + Vector3(-1.8, 0, 0), grip + up * 1.8 + Vector3(1.8, 0, 0), 0.92, 0.92, trim)
			if wpn == "sword":
				b._tube(grip + up * 2.0, grip + up * 12.0, 1.05, 0.92, &"iron", 0)
			else:
				b._tube(grip + up * 2.0, grip + up * 6.5 + Vector3(0, 0, 0.8), 1.15, 1.25, &"iron", 0)
				b._tube(grip + up * 6.5 + Vector3(0, 0, 0.8), grip + up * 10.0 + Vector3(0, 0, -0.6), 1.2, 0.92, &"iron", 0)
		"axe":
			b._tube(grip - up * 3.0, grip + up * 9.5, 0.95, 0.95, &"plank")
			var h := grip + up * 8.4
			for k in range(-3, 4):
				b._tube(h, h + Vector3(0.0, k * 0.9, 3.4 - absi(k) * 0.35), 0.92, 0.92, &"iron", 0 if absi(k) > 1 else 1)
		"spear":
			b._tube(grip - up * 8.0, grip + up * 13.0, 0.95, 0.95, &"plank")
			b._tube(grip + up * 13.0, grip + up * 17.5, 1.5, 0.92, &"iron", 0)
		"spade":
			b._tube(grip - up * 4.0, grip + up * 9.0, 0.95, 0.95, &"plank")
			for x in range(-2, 3):
				b._tube(grip + up * 9.0 + Vector3(x, 0, 0), grip + up * (13.5 - absi(x) * 0.6) + Vector3(x, 0, 0), 0.92, 0.92, &"iron", 1)
		"sickle":
			b._tube(grip - up * 2.0, grip + up * 4.0, 0.95, 0.95, &"plank")
			var prev := grip + up * 4.0
			for k in 7:
				var a := k * 0.42
				var p := grip + up * 4.0 + Vector3(0.0, sin(a) * 4.0, (1.0 - cos(a)) * 3.4)
				b._tube(prev, p, 0.95, 0.92, &"iron", 0)
				prev = p
		"staff":
			b._tube(grip - up * 8.0, grip + up * 11.0, 0.98, 0.98, &"plank")
			b._ell(grip + up * 12.4, Vector3(1.8, 1.8, 1.8), _g(o, "staff", "ghostlight"))
			for k in 4:
				var a := TAU * k / 4.0
				b._tube(grip + up * 10.6, grip + up * 13.6 + Vector3(cos(a) * 2.3, 0.0, sin(a) * 2.3), 0.92, 0.92, &"plank")
		"club":
			b._tube(grip - up * 2.0, grip + up * 4.0 * big, 1.05 * big, 1.2 * big, &"plank")
			b._tube(grip + up * 4.0 * big, grip + up * 10.0 * big, 1.3 * big, 2.0 * big, &"plank")
			for k in 5:
				var a := TAU * k / 5.0
				b._tube(grip + up * 8.6 * big, grip + up * 8.8 * big + Vector3(cos(a), 0.0, sin(a)) * 2.9 * big, 0.92, 0.92, &"iron")


# ------------------------------------------------------------------ on four

static func _beast(b: MonsterRigBuilder, o: Dictionary, vseed: int) -> void:
	var n := float(o.len)
	var rad := float(o.rad)
	var leg := float(o.leg)
	var hr := float(o.head)
	var coat := _g(o, "coat")
	var belly := _g(o, "belly", String(coat))
	var splay := bool(o.get("splay", 0))
	var lr := float(o.get("legr", 1.5))
	var cx := 16.0
	var cy := leg + rad * 0.72
	var z0 := 30.0
	var fur := func(x: int, y: int, z: int, nn: Vector3) -> Array:
		if nn.y < -0.42:
			return [belly, 0 if nn.y > -0.7 else 1]
		if o.has("ribs") and absf(nn.x) > 0.5 and posmod(z, 3) == 0 and nn.y < 0.4 and nn.y > -0.3 and z > z0 + n * 0.4:
			return [_g(o, "ribs"), 1]
		var s := b.pal.shade_index(nn, coat)
		if VoxelVolume.hash3(x + vseed * 7, y * 3, z * 5) < 0.17:
			s += 1
		return [coat, s]
	var pad := int(ceil(rad)) + 6
	b._begin(&"body", &"", Vector3(cx, cy, z0 + n * 0.5), Vector3i(int(cx) - pad, 0, int(z0) - 3), Vector3i(pad * 2 + 1, int(cy + rad) + 9, int(n) + 10))
	b._loft([[z0, cy - rad * 0.05, rad * 0.55, rad * 0.55], [z0 + n * 0.14, cy, rad * 0.92, rad * 0.92], [z0 + n * 0.45, cy - rad * 0.06, rad * 0.86, rad * 0.84],
		[z0 + n * 0.78, cy + rad * 0.06, rad, rad], [z0 + n, cy + rad * 0.24, rad * 0.62, rad * 0.66]], cx, coat, fur)
	if o.has("spines"):
		var sg := _g(o, "spines")
		for z in range(int(z0) + 2, int(z0 + n), 3):
			var y := int(cy + rad) + 6
			while y > 0 and b._get_px(int(cx), y, z) == 0:
				y -= 1
			for k in 2 + (z / 3) % 2:
				b._px(int(cx), y + 1 + k, z, sg, k % 2)
				b._px(int(cx) - 1, y + 1, z, sg, 1)
	# the head, its muzzle and its mouth
	var hc := Vector3(cx, cy + rad * (0.62 if not splay else 0.35), z0 + n + hr * 0.75)
	var snout := float(o.snout)
	var hp := int(ceil(hr)) + 6
	b._begin(&"head", &"body", Vector3(cx, hc.y - hr * 0.3, z0 + n - 1.0), Vector3i(int(cx) - hp, int(hc.y - hr) - 5, int(z0 + n) - 5), Vector3i(hp * 2 + 1, int(hr * 2.0) + 18, int(hr * 2.0 + snout) + 12))
	b._ell(hc, Vector3(hr, hr * 0.92, hr), coat, fur)
	b._loft([[hc.z + hr * 0.3, hc.y - hr * 0.22, hr * 0.74, hr * 0.62], [hc.z + hr + snout * 0.5, hc.y - hr * 0.36, hr * 0.5, hr * 0.42], [hc.z + hr * 0.5 + snout, hc.y - hr * 0.42, hr * 0.34, hr * 0.32]], cx, coat, fur)
	b._loft([[hc.z + hr * 0.3, hc.y - hr * 0.86, hr * 0.56, hr * 0.26], [hc.z + hr * 0.4 + snout, hc.y - hr * 0.92, hr * 0.30, hr * 0.22]], cx, belly)
	for z in range(int(hc.z + hr * 0.7), int(hc.z + hr * 0.4 + snout), 2):
		for side: int in [-1, 1]:
			b._px(int(cx + side * hr * 0.34 - (0.5 if side < 0 else 0.0)), int(hc.y - hr * 0.72), z, &"tusk", 0)
	_face(b, int(cx), int(hc.y - hr * 0.3), &"dark", 0)
	_face(b, int(cx) - 1, int(hc.y - hr * 0.3), &"dark", 0)
	for side: int in [-1, 1]:
		var e := hc + Vector3(side * hr * 0.62, hr * 0.34, hr * 0.72)
		b._ell(e, Vector3(1.15, 1.15, 1.15), _g(o, "eyes", "black"))
		var er := float(o.get("ears", 3))
		if er > 0.0:
			b._tube(hc + Vector3(side * hr * 0.6, hr * 0.6, -hr * 0.2), hc + Vector3(side * hr * 0.85, hr * 0.7 + er, -hr * 0.4), 1.5 if hr < 6.0 else 2.2, 0.95, coat)
	if o.has("crown"):
		for k in 20:
			var a := TAU * k / 20.0
			for y in 2 + (2 if k % 4 == 0 else 0):
				b._px(int(round(hc.x - 0.5 + cos(a) * hr * 0.62)), int(hc.y + hr * 0.78) + y, int(round(hc.z - 0.5 + sin(a) * hr * 0.62)), _g(o, "crown"), y % 2)
	# legs: the pair that swing together share a sign (OccupantBody.PARTS)
	for i in 4:
		var side := -1.0 if i % 2 == 0 else 1.0
		var front := i < 2
		var hx := cx + side * rad * (0.62 if not splay else 0.8)
		var hz := z0 + n * (0.80 if front else 0.13)
		var out := side * (rad * 0.75 if splay else 0.3)
		var knee := Vector3(hx + out, leg * (0.55 if not splay else 0.8), hz + (0.8 if front else -1.8))
		var foot := Vector3(hx + out * 1.15, 1.2, hz + 0.6)
		var lo := Vector3i(int(minf(hx, foot.x) - lr) - 3, 0, int(hz) - 7)
		b._begin([&"leg_fl", &"leg_fr", &"leg_bl", &"leg_br"][i], &"body", Vector3(hx, leg + 1.0, hz), lo, Vector3i(int(absf(out) * 1.2 + lr * 2.0) + 8, int(leg + rad) + 2, 18))
		b._tube(Vector3(hx, leg + 1.0, hz), knee, lr * 1.35, lr, coat)
		b._tube(knee, foot, lr, lr * 0.8, coat)
		b._ell(foot + Vector3(0, -0.2, 1.0), Vector3(lr * 1.1, 1.1, lr + 1.2), belly)
		for k in 3:
			b._px(int(foot.x) - 1 + k, 0, int(foot.z + lr + 2.0), &"horn", 1)
	var tl := float(o.tail)
	var tr := 0.95 if o.has("thin") else (rad * 0.42 if splay else 1.9)
	var tg := _g(o, "thin", String(coat))
	b._begin(&"tail", &"body", Vector3(cx, cy + rad * 0.2, z0 + 1.0), Vector3i(int(cx) - 7, 0, int(z0 - tl) - 3), Vector3i(15, int(cy + rad) + 4, int(tl) + 8))
	var a0 := Vector3(cx, cy + rad * 0.15, z0 + 1.5)
	var a1 := Vector3(cx + 1.0, cy * 0.72, z0 - tl * 0.45)
	b._tube(a0, a1, tr * 1.1, tr, tg)
	b._tube(a1, Vector3(cx - 1.5, maxf(1.4, cy * 0.45), z0 - tl), tr, 0.92, tg)


# ------------------------------------------------------------------ without legs

static func _serpent(b: MonsterRigBuilder, o: Dictionary, vseed: int) -> void:
	var rad := float(o.rad)
	var rise := float(o.rise)
	var coat := _g(o, "coat")
	var band := _g(o, "band")
	var R := rad * 3.0
	var c := Vector3(24.0, 0.0, 24.0)
	var m := int(R + rad) + 4
	b._begin(&"body", &"", Vector3(c.x, rad, c.z), Vector3i(int(c.x) - m, 0, int(c.z) - m), Vector3i(m * 2 + 1, int(rise + rad) + 6, m * 2 + 1))
	var turns := float(o.get("coils", 2.0))
	var steps := int(turns * 22.0)
	var prev := Vector3.INF
	for k in steps + 1:                                      # the coils, thin tail outside, thick toward the neck
		var t := float(k) / steps
		var a := t * turns * TAU + PI
		var rr := R * (1.0 - 0.45 * t)
		var p := c + Vector3(sin(a) * rr, rad * (0.55 + 0.45 * t) + t * rad * 1.3, cos(a) * rr)
		var th := rad * lerpf(0.35, 1.0, minf(t * 1.6, 1.0))
		if prev != Vector3.INF:
			b._tube(prev, p, th, th, band if posmod(k, 7) == 0 else coat)
		prev = p
	var top := c + Vector3(0.0, rise, rad * 0.8)
	var mid := c + Vector3(0.0, rise * 0.55, -rad * 0.9)
	b._tube(prev, mid, rad, rad * 1.05, coat)
	b._tube(mid, top, rad * 1.05, rad * 0.86, coat)
	for y in range(int(rad * 2.0), int(rise)):               # belly plates
		for x in range(-2, 2):
			if y % 3 != 0:
				_face(b, int(c.x) + x, y, band, 1 if y % 3 == 1 else 0)
	if o.has("torso"):
		_naga_head(b, o, vseed, top)
		return
	var hr := rad * 1.25
	var hc := top + Vector3(0.0, hr * 0.5, hr * 0.7)
	var hp := int(hr) + 7
	b._begin(&"head", &"body", top, Vector3i(int(c.x) - hp, int(top.y - hr) - 3, int(top.z) - hp), Vector3i(hp * 2 + 1, int(hr * 3.0) + 12, int(hr * 4.0) + 14))
	b._ell(hc, Vector3(hr * 1.15, hr * 0.68, hr * 1.05), coat, _paint(b, coat, vseed, band, 0.02))
	b._loft([[hc.z, hc.y + hr * 0.02, hr * 0.98, hr * 0.5], [hc.z + hr * 1.5, hc.y + hr * 0.08, hr * 0.62, hr * 0.32], [hc.z + hr * 2.3, hc.y + hr * 0.1, hr * 0.5, hr * 0.26]], c.x, coat)
	b._loft([[hc.z, hc.y - hr * 0.52, hr * 0.8, hr * 0.24], [hc.z + hr * 2.0, hc.y - hr * 0.72, hr * 0.46, hr * 0.18]], c.x, band)
	for side: int in [-1, 1]:
		b._ell(hc + Vector3(side * hr * 0.72, hr * 0.42, hr * 0.62), Vector3(1.3, 1.3, 1.3), _g(o, "eyes", "gobeye"))
		b._tube(hc + Vector3(side * hr * 0.3, -hr * 0.25, hr * 1.6), hc + Vector3(side * hr * 0.3, -hr * 0.75, hr * 1.7), 0.95, 0.92, &"tusk")
		if o.has("horns"):
			b._tube(hc + Vector3(side * hr * 0.5, hr * 0.5, -hr * 0.3), hc + Vector3(side * hr * 1.0, hr * 1.4, -hr * 1.1), 1.7, 0.95, _g(o, "horns"))


## The upper body of a serpent that has one: a trunk with two arms and a spear, a crowned head.
static func _naga_head(b: MonsterRigBuilder, o: Dictionary, vseed: int, top: Vector3) -> void:
	var skin := _g(o, "torso")
	var trim := _g(o, "trim", "gold")
	b._begin(&"head", &"body", top, Vector3i(int(top.x) - 14, int(top.y) - 4, int(top.z) - 10), Vector3i(29, 40, 26))
	b._ell(top + Vector3(0, 7.0, 0), Vector3(6.2, 8.0, 4.4), skin, _paint(b, skin, vseed))
	b._tube(top + Vector3(0, 13.0, 0), top + Vector3(0, 17.0, 0.5), 2.2, 1.9, skin)
	b._ell(top + Vector3(0, 21.0, 1.0), Vector3(4.0, 4.6, 4.2), skin)
	for side: int in [-1, 1]:
		var x := int(top.x) + side * 2 - (1 if side < 0 else 0)
		_face(b, x, int(top.y) + 21, _g(o, "eyes"), 0)
		b._tube(top + Vector3(side * 3.6, 21.0, -1.0), top + Vector3(side * 6.5, 15.0, -1.5), 1.8, 1.2, _g(o, "band"))
	for k in 24:
		var a := TAU * k / 24.0
		for y in 2 + (2 if k % 4 == 0 else 0):
			b._px(int(round(top.x - 0.5 + cos(a) * 3.8)), int(top.y) + 24 + y, int(round(top.z + 0.5 + sin(a) * 4.0)), trim, y % 2)
	for side: int in [-1, 1]:
		var sh := top + Vector3(side * 7.0, 12.0, 0.0)
		var hand := sh + Vector3(side * 2.0, -8.0, 7.0)
		b._begin(&"arm_l" if side < 0 else &"arm_r", &"body", sh, Vector3i(int(sh.x) - 8, int(hand.y) - 22, int(sh.z) - 6), Vector3i(18, 58, 40))
		b._tube(sh, sh + Vector3(side * 2.4, -5.5, 1.0), 2.2, 1.9, skin)
		b._tube(sh + Vector3(side * 2.4, -5.5, 1.0), hand, 1.9, 1.6, skin)
		b._ell(hand, Vector3(2.0, 2.0, 2.0), skin)
		if side > 0:
			b._tube(hand + Vector3(0, -14, -5), hand + Vector3(0, 20, 9), 1.1, 1.1, &"plank")
			b._tube(hand + Vector3(0, 20, 9), hand + Vector3(0, 28, 12.4), 2.2, 0.95, trim)


static func _blob(b: MonsterRigBuilder, o: Dictionary, vseed: int) -> void:
	var rad := float(o.rad)
	var coat := _g(o, "coat")
	var band := _g(o, "band")
	var c := Vector3(24.0, 0.0, 24.0)
	if String(o.get("shape", "")) == "slug":
		b._begin(&"body", &"", Vector3(c.x, rad, c.z), Vector3i(int(c.x) - 9, 0, 2), Vector3i(19, 16, 46))
		b._loft([[4.0, 2.4, 1.6, 1.8], [14.0, 4.2, rad * 0.9, rad * 0.75], [28.0, 5.0, rad, rad * 0.9], [40.0, 6.2, rad * 0.6, rad * 0.6], [44.0, 6.8, rad * 0.75, rad * 0.75]], c.x, coat,
			func(x: int, y: int, z: int, n: Vector3) -> Array:
				return [band, 1] if posmod(z, 5) == 0 and n.y > 0.2 else [coat, b.pal.shade_index(n, coat) + (1 if VoxelVolume.hash3(x, y, z) < 0.12 else 0)])
		for k in 12:
			var a := TAU * k / 12.0
			b._px(int(c.x - 0.5 + cos(a) * rad * 0.5), int(6.8 + sin(a) * rad * 0.5), 43, &"tusk" if k % 2 else band, 0)
		return
	b._begin(&"body", &"", Vector3(c.x, 2.0, c.z), Vector3i(int(c.x - rad) - 5, 0, int(c.z - rad) - 5), Vector3i(int(rad) * 2 + 11, int(rad) + 14, int(rad) * 2 + 11))
	var skin := func(x: int, y: int, z: int, n: Vector3) -> Array:
		var v := VoxelVolume.value_noise(x / 3.5, (y + z) / 3.5, vseed)
		return [coat, clampi(b.pal.shade_index(n, coat) + (1 if v > 0.62 else 0), 0, 2)]
	b._ell(c + Vector3(0, 1.0, 0), Vector3(rad, rad * 0.55, rad * 0.95), coat, skin)
	for k in 6:
		var a := TAU * k / 6.0 + vseed
		b._ell(c + Vector3(cos(a) * rad * 0.62, 1.0, sin(a) * rad * 0.6), Vector3(rad * 0.45, rad * (0.25 + 0.4 * VoxelVolume.hash3(k, 1, vseed)), rad * 0.42), coat, skin)
	b._ell(c + Vector3(1.0, rad * 0.55, 1.0), Vector3(rad * 0.5, rad * 0.42, rad * 0.5), coat, skin)
	for k in 5:                                              # what it has not finished with
		var a := TAU * k / 5.0 + 0.6
		var p := c + Vector3(cos(a) * rad * 0.66, rad * 0.32, sin(a) * rad * 0.62)
		b._tube(p, p + Vector3(cos(a + 1.2) * 3.0, 2.4, sin(a + 1.2) * 3.0), 1.1, 0.95, band)
	b._ell(c + Vector3(rad * 0.3, rad * 0.42, rad * 0.62), Vector3(2.3, 2.5, 2.2), band)
	_face(b, int(c.x + rad * 0.3) - 1, int(rad * 0.42), &"black", 0)
	_face(b, int(c.x + rad * 0.3) + 1, int(rad * 0.42), &"black", 0)


static func _swarm(b: MonsterRigBuilder, o: Dictionary, vseed: int) -> void:
	var coat := _g(o, "coat")
	var wing := _g(o, "wing", String(coat))
	b._begin(&"body", &"", Vector3(24, 10, 24), Vector3i(0, 0, 0), Vector3i(49, 46, 49))
	for i in int(o.get("count", 12)):
		var p := Vector3(8 + VoxelVolume.hash3(i, 1, vseed) * 32.0, 5 + VoxelVolume.hash3(i, 2, vseed) * 34.0, 8 + VoxelVolume.hash3(i, 3, vseed) * 32.0)
		var a := VoxelVolume.hash3(i, 4, vseed) * TAU
		var f := Vector3(sin(a), 0, cos(a))
		var s := Vector3(f.z, 0, -f.x)
		var lift := lerpf(-1.8, 3.2, VoxelVolume.hash3(i, 5, vseed))
		b._ell(p, Vector3(1.6, 1.5, 1.6), coat)
		b._ell(p + f * 1.8 + Vector3(0, 0.6, 0), Vector3(1.2, 1.2, 1.2), coat)
		for side: float in [-1.0, 1.0]:
			var tip := p + s * side * 5.5 + Vector3(0, lift, 0)
			b._tube(p, tip, 1.0, 0.92, wing)
			b._tube(p - f * 1.4, tip - f * 1.6 - Vector3(0, 0.6, 0), 0.95, 0.92, wing)
			b._px(int(p.x + f.x * 2.6 + s.x * side * 0.6), int(p.y + 1), int(p.z + f.z * 2.6 + s.z * side * 0.6), &"gobeye", 0)


static func _wisp(b: MonsterRigBuilder, o: Dictionary, vseed: int) -> void:
	var coat := _g(o, "coat")
	var c := Vector3(16, 12, 16)
	b._begin(&"body", &"", c, Vector3i(2, 0, 2), Vector3i(29, 30, 29))
	b._ell(c, Vector3(4.2, 4.6, 4.2), coat)
	b._tube(c, c + Vector3(1.0, -10.0, -2.0), 3.0, 0.92, coat, 1)
	b._tube(c, c + Vector3(-1.5, 9.0, 0.5), 2.6, 0.92, coat, 0)
	for k in 6:
		var a := TAU * k / 6.0 + vseed
		var p := c + Vector3(cos(a) * 9.0, 3.0 * sin(a * 2.0), sin(a) * 9.0)
		b._tube(p - Vector3(0, 2.0, 0), p + Vector3(0, 2.4, 0), 1.4, 0.92, _g(o, "band", String(coat)))
