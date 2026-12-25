class_name SiteEntranceKinds
extends RefCounted
## The entrance pieces of the twelve kinds cloud DB added (docs/cloud/db/KINDS.md), and the size marks every entrance
## piece carries for its band. Each style here stands on one of SiteDungeonEntrance's generators (its way, door and
## trigger, so the walk gates hold) and adds what makes it that place and no other: a mausoleum's mourners on their
## plinths, the scorched glass and dropped coin of a dragon's ledge, a hive mound's pocked clay, a gaol's gibbet, a
## cove's mooring posts and casks, a manor's gate piers, ice spikes, roots arching over a fey door, a defaced saint, a
## sap trench's gabions, a library's book-stacked obelisks. Decoration stands only on open ground (column top at most
## a step above the ground row) outside the way's keep-clear band, so it never blocks the way in.
## Called by SiteDungeonEntrance.build with its builder `b` (SiteDungeonEntrance._B); pure, worker-safe, SiteRng only.

const STYLES := ["mausoleum", "roost", "nest_burrow", "root_den", "hive", "gaol", "sea_cave", "gate_piers", "ice_arch", "root_door",
	"shrine", "sap_trench", "library_porch"]


static func build(b: Object, style: String) -> bool:
	if STYLES.has(style) and not ((b.rec as Dictionary).get("groups", {}) as Dictionary).is_empty():
		SiteEntrancePlaces.register(b)                  # the recipe's own colours (an ice cave's ice)
	match style:
		"mausoleum": _mausoleum(b)
		"roost": _roost(b)
		"nest_burrow": _nest_burrow(b)
		"root_den": _root_den(b)
		"hive": _hive(b)
		"gaol": _gaol(b)
		"sea_cave": _sea_cave(b)
		"gate_piers": _gate_piers(b)
		"ice_arch": _ice_arch(b)
		"root_door": _root_door(b)
		"shrine": _shrine(b)
		"sap_trench": _sap_trench(b)
		"library_porch": _library_porch(b)
		_: return false
	return true


# ------------------------------------------------------------------ helpers on the builder

## Open-ground spots beside the way: `n` rows from z0 back by `gap`, both sides at `off` past the way's edge.
## [[x, y (first air), z, side]]; a spot on the structure, in the keep-clear or off the volume is left out.
static func _spots(b: Object, n: int, z0: int, gap: int, off: int) -> Array:
	var out: Array = []
	var G := int(b.G)
	for k in n:
		var z := z0 - k * gap
		for side: int in [-1, 1]:
			var x := int(b.cx) + side * (int(b.hw) + off + (b.R as SiteRng).i(0, 4))
			if x < 6 or x > int(b.W) - 7 or z < 6 or z > int(b.Dz) - 5 or b.in_keep(x, z, 3):
				continue
			var top := (b.vol as VoxelVolume).get_column_top(x, z)
			if top < G - 3 or top > G + 2:
				continue
			out.append([x, top + 1, z, side])
	return out


static func _g(b: Object, role: String, fallback: String) -> StringName:
	var mats: Dictionary = (b.rec as Dictionary).get("materials", {})
	return b.m(role) if mats.has(role) else StringName(fallback)


static func _box(b: Object, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, g: StringName) -> void:
	if y1 >= int(b.H) - 1:
		y1 = int(b.H) - 2
	if y1 < y0:
		return
	b.box(Vector3i(x0, y0, z0), Vector3i(x1, y1, z1), g)


## A figure on a plinth: a mourner, a saint (headless when `defaced`), a warden.
static func _statue(b: Object, x: int, y: int, z: int, g: StringName, defaced := false) -> void:
	_box(b, x - 3, y, z - 3, x + 2, y + 3, z + 2, g)
	_box(b, x - 2, y + 4, z - 1, x + 1, y + 13, z + 1, g)
	_box(b, x - 3, y + 10, z - 1, x + 2, y + 12, z + 1, g)
	if defaced:
		b.vol.set_voxel(x, y + 13, z + 1, (b.pal.groups[&"dark"] as Array)[0])
	elif float(b.h01(x, y, z)) > float(b.wear) * 0.6:
		_box(b, x - 1, y + 14, z - 1, x, y + 16, z, g)


static func _post(b: Object, x: int, y: int, z: int, g: StringName, h: int, w := 2) -> void:
	_box(b, x, y - 2, z, x + w - 1, y + h, z + w - 1, g)


static func _spike(b: Object, x: int, y: int, z: int, g: StringName, h: int, r: float) -> void:
	if y + h >= int(b.H) - 2:
		h = int(b.H) - 3 - y
	if h < 4:
		return
	(b.vol as VoxelVolume).fill_taper(Vector3(x, y - 2, z), Vector3(x + (b.R as SiteRng).i(-2, 2), y + h, z + (b.R as SiteRng).i(-2, 2)),
		r, 0.5, b.ids(g), int(b.salt) % 53)


static func _lamp(b: Object, x: int, y: int, z: int) -> void:
	if y >= int(b.H) - 2:
		return
	b.vol.set_voxel(x, y, z, (b.pal.groups[&"lamp"] as Array)[0])
	(b.anchors.torches as Array).append(Vector3(x, y + 1, z))


# ------------------------------------------------------------------ the styles

## A small temple over the stair; mourners on plinths and urns line the approach.
static func _mausoleum(b: Object) -> void:
	b.crypt_house()
	var st := _g(b, "statue", "stone")
	for sp: Array in _spots(b, 2 + (1 if float(b.s) > 1.08 else 0), int(b.Dz) - 12, 16, 12):
		_statue(b, int(sp[0]), int(sp[1]), int(sp[2]), st)
		_spike(b, int(sp[0]) + int(sp[3]) * 7, int(sp[1]), int(sp[2]), _g(b, "urn", "stone"), 5, 2.0)


## A scorched ledge: the ground glassed black round the maw, and coin dropped from the hoard glittering in it.
static func _roost(b: Object) -> void:
	b.maw()
	var glass := _g(b, "glass", "basalt")
	var gold := _g(b, "scatter", "stone")
	var V: VoxelVolume = b.vol
	var R: SiteRng = b.R
	for i in int(400 * float(b.s)):
		var x := R.i(4, int(b.W) - 5)
		var z := R.i(int(int(b.Dz) * 0.35), int(b.Dz) - 4)
		if b.in_keep(x, z, 0):
			continue
		var y := V.get_column_top(x, z)
		if y <= 0 or y >= int(b.H) - 2:
			continue
		V.set_voxel(x, y, z, b.pal.ppick(glass, x, y, z))
	for i in int(70 * float(b.s)):
		var x := R.i(4, int(b.W) - 5)
		var z := R.i(int(int(b.Dz) * 0.4), int(b.Dz) - 4)
		if b.in_keep(x, z, 1):
			continue
		var y := V.get_column_top(x, z) + 1
		if y > 0 and y < int(b.H) - 2:
			V.set_voxel(x, y, z, b.pal.ppick(gold, x, y, z))


## A pack's hole under a root bank: smaller than a warren, claw-scratched, bones and fur dragged out before it.
static func _nest_burrow(b: Object) -> void:
	b.burrow()
	b.bones(int(18 * float(b.s)), 6, int(int(b.Dz) * 0.5), int(b.W) - 7, int(b.Dz) - 6)
	var fur := _g(b, "fur", "dirt")
	for sp: Array in _spots(b, 2, int(b.Dz) - 10, 12, 8):
		_box(b, int(sp[0]) - 2, int(sp[1]), int(sp[2]) - 1, int(sp[0]) + 2, int(sp[1]), int(sp[2]) + 1, fur)


## A pack's den: the hole is dug out under an old tree on its bank, whose roots grip down over the brow on both sides of it and run
## out over the scratched earth; bones and tufts of fur lie where they were dropped. No stake and no rag: nobody here has hands.
static func _root_den(b: Object) -> void:
	b.burrow(true)
	var V: VoxelVolume = b.vol
	var R: SiteRng = b.R
	var root := _g(b, "roots", "trunk")
	var ids: PackedInt32Array = b.ids(root)
	var cx := int(b.cx)
	var hw := int(b.hw)
	var G := int(b.G)
	var wh := int(b.wh)
	var W := int(b.W)
	var Dz := int(b.Dz)
	var z_bank := Dz - 60
	var salt := int(b.salt) % 97
	# the brow: a thick back of earth over the hole, its face steep, its shoulders running out into the bank
	for z in range(int((b.way_rows as Array)[0]), z_bank + 18):
		for x in range(4, W - 4):
			var off := absf(x + 0.5 - cx) + (float(b.nz(x, z, 14.0, 3)) - 0.5) * 12.0
			var side := 1.0 - smoothstep(float(hw + 9), float(hw + 36), off)
			var face := 1.0 - smoothstep(0.0, 13.0, z - z_bank - 2.0 + (float(b.nz(x, 7, 11.0, 6)) - 0.5) * 9.0)
			var h := int((wh + 17) * side * face + (float(b.nz(x, z, 7.0, 1)) - 0.5) * 6.0 * side * face)
			if h > 1 and V.get_column_top(x, z) < G + h:
				b.hcol(x, z, h, b.m("bank"), b.gnd())
	b.hill_done()
	# the ground as it lies now: the roots follow it
	var lie := PackedInt32Array()
	lie.resize(W * Dz)
	for z in Dz:
		for x in W:
			lie[z * W + x] = V.get_column_top(x, z)
	# the tree stands on the brow: short, thick and twisted, with a crown as broad as the bank
	var lean := 1 if R.chance(0.5) else -1
	var x_t := cx + lean * 7
	var z_t := z_bank - 12
	var foot := Vector3(x_t, lie[z_t * W + x_t], z_t)
	var knee := foot + Vector3(-lean * 4, 17, -3)
	var fork := knee + Vector3(lean * 6, 15, -3)
	V.fill_taper(foot + Vector3(0, -5, 0), foot + Vector3(-lean, 7, 0), 12.5, 8.5, ids, salt)
	V.fill_taper(foot + Vector3(-lean, 6, 0), knee, 8.5, 7.0, ids, salt)
	V.fill_taper(knee, fork, 7.0, 6.0, ids, salt)
	var leafy := String((b.fam as Dictionary).get("tree", "")) in ["oak", "pine"]
	var room := float(int(b.H) - 5)
	for k in 6:
		var a := TAU * k / 6.0 + R.f() * 0.6
		var e := fork + Vector3(cos(a) * R.i(14, 20), R.i(6, 14), sin(a) * R.i(12, 17))
		V.fill_taper(fork + Vector3(0, -2, 0), e, 4.0, 1.8, ids, salt)
		var tw := e + Vector3(cos(a + 0.6) * 9.0, 7, sin(a + 0.6) * 9.0)
		V.fill_taper(e, tw, 1.8, 0.7, ids, salt)
		if leafy:
			b.blob(e + Vector3(cos(a) * 2.0, 4, sin(a) * 2.0), Vector3(R.i(13, 17), minf(R.i(9, 12), room - e.y - 5.0), R.i(12, 16)), &"leaf", 0.4, true)
	if leafy:
		b.blob(fork + Vector3(0, 17, 0), Vector3(17, minf(12.0, room - fork.y - 18.0), 16), &"leaf", 0.4, true)
	# the roots: from the trunk over the brow, down its face on both sides of the hole and out along the earth
	for side: int in [-1, 1]:
		for t: Array in [[hw + 9, 28, 0.35], [hw + 21, 32, 0.5], [hw + 32, 13, 0.7], [hw + 25, -24, 1.0]]:
			var to := Vector2(clampf(cx + side * (int(t[0]) + R.i(-2, 3)), 5.0, W - 6.0), minf(z_bank + int(t[1]) + R.i(-3, 4), Dz - 6.0))
			var bow := R.f() * TAU
			var last := foot + Vector3(side * 5, 1, 2)
			for k in range(1, 31):
				var u := k / 30.0
				var x := lerpf(last.x if k == 1 else float(x_t), to.x, pow(u, float(t[2]))) + sin(u * 9.0 + bow) * 2.2 * u
				var z := lerpf(float(z_t), to.y, pow(u, 1.25)) + sin(u * 7.0 + bow) * 1.6 * u
				x = clampf(x, 4.0, W - 5.0)
				var r := lerpf(5.2, 1.3, pow(u, 0.8))
				var p := Vector3(x, float(lie[int(z) * W + int(x)]) + r * 0.25, z)
				V.fill_taper(last, p, r + 0.2, r, ids, salt)
				last = p
	b.clear_way()
	# thin roots hang in the mouth
	for k in 16:
		var x := cx + R.i(-hw, hw - 1)
		var z := z_bank + R.i(-6, 10)
		var y := G + int(SiteDungeonEntrance.CLEAR_H) + 3
		while y < G + wh + 8 and V.get_voxel(x, y, z) == 0:
			y += 1
		if y < G + wh + 8:
			V.fill_column(x, z, maxi(y - R.i(3, 10), G + int(SiteDungeonEntrance.CLEAR_H) + 2), y - 1, b.pal.pick(root, x, y, z))
	# what they scratched out: low, uneven, on both sides of the way
	for side: int in [-1, 1]:
		b.blob(Vector3(cx + side * (hw + 22), G - 1, z_bank + 33), Vector3(R.i(12, 16), 5, R.i(8, 11)), StringName(String((b.fam as Dictionary).get("soil", "dirt"))), 0.55, true)
	b.bones(int(8 * float(b.s)), 8, z_bank + 24, W - 9, Dz - 8)
	var fur := _g(b, "fur", "dirt")
	for sp: Array in _spots(b, 3, Dz - 12, 12, 8):
		_box(b, int(sp[0]) - 2, int(sp[1]), int(sp[2]) - 1, int(sp[0]) + 2, int(sp[1]), int(sp[2]) + 1, fur)


## A hive mound: the cone of chewed clay, pocked with holes, and smaller chimneys of it round about.
static func _hive(b: Object) -> void:
	b.cone()
	var V: VoxelVolume = b.vol
	var R: SiteRng = b.R
	var dk: int = (b.pal.groups[&"dark"] as Array)[0]
	var G := int(b.G)
	for i in int(260 * float(b.s)):
		var x := R.i(4, int(b.W) - 5)
		var z := R.i(4, int(b.Dz) - 5)
		if b.in_keep(x, z, 2):
			continue
		var y := V.get_column_top(x, z)
		if y > G + 8 and y < int(b.H) - 2:
			V.set_voxel(x, y, z, dk)
			V.set_voxel(x, y - 1, z, dk)
	var clay := _g(b, "rock", "stone")
	for sp: Array in _spots(b, 3, int(b.Dz) - 10, 14, 14):
		_spike(b, int(sp[0]), int(sp[1]), int(sp[2]), clay, R.i(10, 22), 4.5)
		V.set_voxel(int(sp[0]), int(sp[1]) + 6, int(sp[2]) + 3, dk)


## A gaol hatch: the well-head shaft, a gibbet with its cage beside the way, and a stump of the fallen gatehouse.
static func _gaol(b: Object) -> void:
	b.well_head()
	var wood := _g(b, "timber", "wood")
	var iron := _g(b, "metal", "stone")
	var walls := _g(b, "walls", "stone")
	var sp: Array = _spots(b, 2, int(b.Dz) - 12, 18, 14)
	if not sp.is_empty():
		var g: Array = sp[0]
		var x := int(g[0])
		var y := int(g[1])
		var z := int(g[2])
		var sd := -int(g[3])
		_post(b, x, y, z, wood, 34)
		_box(b, x + mini(sd, 0) * 12, y + 33, z, x + maxi(sd, 0) * 12 + 1, y + 34, z + 1, wood)
		var cx2 := x + sd * 10
		_box(b, cx2 - 2, y + 20, z - 2, cx2 + 2, y + 31, z + 2, iron)
		b.air(Vector3i(cx2 - 1, y + 21, z - 1), Vector3i(cx2 + 1, y + 30, z + 1))
	for s2: Array in sp.slice(1):
		_box(b, int(s2[0]) - 4, int(s2[1]) - 1, int(s2[2]) - 3, int(s2[0]) + 4, int(s2[1]) + (b.R as SiteRng).i(8, 18), int(s2[2]) + 3, walls)


## A sea cave with the free-traders' work in front of it: mooring posts, casks and a coil of rope.
static func _sea_cave(b: Object) -> void:
	b.outcrop()
	var wood := _g(b, "timber", "wood")
	var rope := _g(b, "rope", "rope")
	for sp: Array in _spots(b, 3, int(b.Dz) - 8, 14, 9):
		_post(b, int(sp[0]), int(sp[1]), int(sp[2]), wood, 10)
		_box(b, int(sp[0]) - 1, int(sp[1]) + 6, int(sp[2]) - 1, int(sp[0]) + 2, int(sp[1]) + 7, int(sp[2]) + 2, rope)
		var bx := int(sp[0]) + int(sp[3]) * 6
		_spike(b, bx, int(sp[1]), int(sp[2]) - 4, wood, 6, 3.0)


## A manor's cellar steps between gate piers capped with stone balls, a garden wall running off to either side.
static func _gate_piers(b: Object) -> void:
	b.ruin_stair()
	var walls := _g(b, "walls", "stone")
	var trim := _g(b, "trim", "stone")
	var sp: Array = _spots(b, 1, int(b.Dz) - 8, 1, 8)
	for g: Array in sp:
		var x := int(g[0])
		var y := int(g[1])
		var z := int(g[2])
		_box(b, x - 3, y - 1, z - 3, x + 3, y + 22, z + 3, walls)
		_box(b, x - 4, y + 23, z - 4, x + 4, y + 24, z + 4, trim)
		if float(b.h01(x, z, 9)) > float(b.wear) * 0.5:
			_box(b, x - 2, y + 25, z - 2, x + 2, y + 29, z + 2, trim)
		var side := int(g[3])
		var xe := x + side * 4
		while xe > 4 and xe < int(b.W) - 5:
			var top := (b.vol as VoxelVolume).get_column_top(xe, z)
			if top > int(b.G) + 2 or b.in_keep(xe, z, 1):
				break
			if float(b.h01(xe, z, 3)) > float(b.wear) * 0.7:
				_box(b, xe, top + 1, z - 1, xe, top + 9, z + 1, walls)
			xe += side
		_lamp(b, x, y + 31, z)


## An ice mouth: the outcrop in white ice under snow, blue in its depth, spikes of the blue standing up round the approach.
static func _ice_arch(b: Object) -> void:
	var ice := _g(b, "ice", "stone")
	b.outcrop(ice)
	var R: SiteRng = b.R
	for sp: Array in _spots(b, 4, int(b.Dz) - 6, 11, 9):
		_spike(b, int(sp[0]), int(sp[1]), int(sp[2]), ice, R.i(8, 26), R.f() * 2.0 + 2.0)


## A round door under roots: the burrow, with roots as thick as a man arching over the way and pale caps at their feet.
static func _root_door(b: Object) -> void:
	b.burrow()
	var V: VoxelVolume = b.vol
	var trunk := _g(b, "roots", "trunk")
	var caps := _g(b, "caps", "capred")
	var z := int(b.Dz) - 14
	var floor_y := V.get_column_top(int(b.cx), z) + 1
	var top := floor_y + int(b.wh) + 10
	if top < int(b.H) - 4:
		for side: int in [-1, 1]:
			var x0 := int(b.cx) + side * (int(b.hw) + 14)
			if x0 > 4 and x0 < int(b.W) - 5:
				V.fill_taper(Vector3(x0, V.get_column_top(x0, z) - 1, z), Vector3(x0 - side * 2, top, z), 4.5, 3.5, b.ids(trunk), int(b.salt) % 41)
				V.fill_taper(Vector3(x0 - side * 2, top, z), Vector3(int(b.cx) + side * 2, top + 4, z), 3.5, 2.5, b.ids(trunk), int(b.salt) % 43)
	for sp: Array in _spots(b, 3, int(b.Dz) - 6, 10, 10):
		_box(b, int(sp[0]), int(sp[1]), int(sp[2]), int(sp[0]) + 1, int(sp[1]) + 2, int(sp[2]) + 1, &"stem")
		_box(b, int(sp[0]) - 1, int(sp[1]) + 3, int(sp[2]) - 1, int(sp[0]) + 2, int(sp[1]) + 3, int(sp[2]) + 2, caps)


## A wayside shrine over a stair that was never in the plan: its saint chiselled faceless, candles at its feet.
static func _shrine(b: Object) -> void:
	b.crypt_house()
	var st := _g(b, "statue", "stone")
	var sp: Array = _spots(b, 1, int(b.Dz) - 16, 1, 12)
	for g: Array in sp:
		_statue(b, int(g[0]), int(g[1]), int(g[2]), st, true)
		_lamp(b, int(g[0]) - 3, int(g[1]), int(g[2]) + 4)
		_lamp(b, int(g[0]) + 2, int(g[1]), int(g[2]) + 4)


## A sap head: the adit with gabions of wicker and spoil along its trench, sharpened stakes facing the old wall.
static func _sap_trench(b: Object) -> void:
	b.adit()
	var wood := _g(b, "timber", "wood")
	var spoil := _g(b, "spoil", "rubble")
	var R: SiteRng = b.R
	for sp: Array in _spots(b, 4, int(b.Dz) - 6, 10, 8):
		(b.vol as VoxelVolume).fill_taper(Vector3(int(sp[0]), int(sp[1]) - 1, int(sp[2])), Vector3(int(sp[0]), int(sp[1]) + 7, int(sp[2])), 3.5, 3.5, b.ids(wood), int(b.salt) % 29)
		_box(b, int(sp[0]) - 2, int(sp[1]) + 7, int(sp[2]) - 2, int(sp[0]) + 2, int(sp[1]) + 8, int(sp[2]) + 2, spoil)
		if R.chance(0.5):
			(b.vol as VoxelVolume).fill_taper(Vector3(int(sp[0]) + int(sp[3]) * 6, int(sp[1]), int(sp[2])), Vector3(int(sp[0]) + int(sp[3]) * 3, int(sp[1]) + 10, int(sp[2]) - 6), 1.2, 0.4, b.ids(wood), 7)


## A library's porch: the steps down into a sunken court between obelisks banded with carved book-spines, and the
## reader's bell on its post.
static func _library_porch(b: Object) -> void:
	b.wide_steps()
	var st := _g(b, "statue", "stone")
	var band := _g(b, "bands", "stone")
	var iron := _g(b, "metal", "stone")
	var sp: Array = _spots(b, 1, int(b.Dz) - 10, 1, 10)
	for g: Array in sp:
		var x := int(g[0])
		var y := int(g[1])
		var z := int(g[2])
		_box(b, x - 3, y - 1, z - 3, x + 3, y + 2, z + 3, st)
		for k in 5:
			_box(b, x - 2, y + 3 + k * 5, z - 2, x + 2, y + 5 + k * 5, z + 2, band if k % 2 == 0 else st)
		_box(b, x - 1, y + 28, z - 1, x + 1, y + 31, z + 1, st)
		if int(g[3]) > 0:
			_post(b, x + 8, y, z, _g(b, "timber", "wood"), 16, 1)
			_box(b, x + 6, y + 13, z - 1, x + 10, y + 14, z + 1, iron)
			_box(b, x + 7, y + 10, z - 1, x + 9, y + 12, z + 1, iron)


# ------------------------------------------------------------------ the size marks

## Waymark cairns beside the way's front, one more for each band from a den up; the deepest carry a lamp.
static func marks(b: Object, n: int) -> void:
	if n <= 0:
		return
	var g := _g(b, "mark", "drystone")
	var sp: Array = _spots(b, (n + 1) / 2, int(b.Dz) - 5, 12, 5)
	var put := 0
	for s2: Array in sp:
		if put >= n:
			break
		var x := int(s2[0])
		var y := int(s2[1])
		var z := int(s2[2])
		var h := 6 + put * 2
		for k in 3:
			_box(b, x - 2 + k / 2, y + k * h / 3, z - 2 + k / 2, x + 2 - k / 2, y + (k + 1) * h / 3, z + 2 - k / 2, g)
		if n >= 4:
			_lamp(b, x, y + h + 1, z)
		put += 1
	b.mark_count = put
