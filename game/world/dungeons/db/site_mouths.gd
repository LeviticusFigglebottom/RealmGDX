class_name SiteMouths
extends RefCounted
## The mouths of the site dungeons as they stand in the open country (docs/cloud/db/MOUTHS.md): which entrance piece
## (SiteDungeonEntrance, entrances.json) a dungeon site of the region plan has, how much ground it takes, where its way in
## begins, and its prefab for RegionSites. Until 24 December 2026 every mouth of the country was Belorgard's barrow arch.
##
##   heads(region_plan, roster)  what lies behind each site before anything is laid out: kind, band, tier, people, piece
##   piece(spec, head)           the row RegionSites.plan_mouths lays its pads by, and the part it builds
##   prefab(part)                the grown piece: {mesh, col, lights, flames, size}
##
## A piece brings a patch of ground of its own as deep as its stair. In the country only what is built of it stands: open
## ground is taken off it, so that the land's own grass and stones lie round it, and under a stair the land is cut away
## (`dug`: a pad sunk in the piece's pad) and the piece's own earth stands in the cut.
## Sizes are not worked out while a region is planned (a piece takes a fifth of a second to grow): they lie in the theme's
## dungeons/mouth_pieces.json, written by tools/bake_mouths.gd and checked against the pieces by test_db_mouths.
## Pure and worker-safe.

const TABLE := "dungeons/mouth_pieces.json"
const LATER := "|2"                   # a piece of look 2 (a recipe's "later"): in its key, and in the table where its measures differ
const VERSION := 6                     # part of the prefab's key: raise it when a piece's look changes
const VERSION_LATER := 7               # ... of look 2
const S := 1.0 / 16.0
const KS := 3                          # so many of a kind, band and tier, in size, plan and wear
const BANDS := {"den": [1, 1], "hold": [1, 2], "delve": [3, 4], "deep_delve": [5, 6]}
const HIDE := 18                       # the piece's own ground kept whole round a cut, in voxels: it hides the land's cut edge
const COVER := 34                      # and so far it frays out
const FOOT := 8                        # how deep what stands on open ground is let into it
const LIFT := 1                        # the piece stands a voxel proud, so that its ground and the land's never share a plane
const CLIMB := 4                       # what a hero walks up by himself (LocomotionTuning's quarter of a metre), in voxels
const STEP_IN := 14                    # the mouth lies so far before the way's first step
const CUT_OUT := 20                    # and so far outside a cut
const CUT_CELL := 8                    # pads are measured on a lattice of half a metre

static var _table: Dictionary = {}
static var _table_theme := ""
static var _lock := Mutex.new()


static func table() -> Dictionary:
	_lock.lock()
	if _table.is_empty() or _table_theme != ThemeData.active_id():
		var v: Variant = ThemeData.load_json(TABLE)
		_table = (v as Dictionary).get("pieces", {}) if v is Dictionary else {}
		_table_theme = ThemeData.active_id()
	var t := _table
	_lock.unlock()
	return t


# ------------------------------------------------------------------ what lies behind a mouth

## {site id: {kind, size, tier, family, culture, entrance}} of every spec of `roster` (DungeonRoster.plan), by the same draws the
## dungeon itself is planned by (SiteDungeonPlanner.head), so that what stands outside is what lies below.
static func heads(region_plan: Dictionary, roster: Dictionary) -> Dictionary:
	var rows: Array = SiteDungeonRoster.rows_of(region_plan, roster)
	var laid := SitePreset.choose(rows.map(func(r: Array) -> Dictionary: return r[0]), int(region_plan.get("seed", 0)))
	var out := {}
	for r: Array in rows:
		var rec: Dictionary = r[0]
		if laid.has(String(rec.site_id)):
			rec["preset"] = String(laid[String(rec.site_id)])
		out[String(rec.site_id)] = SiteDungeonPlanner.head(rec)
	return out


# ------------------------------------------------------------------ the piece and its ground

static func seed_of(eid: String, band: String, tier: int, k: int) -> int:
	return (RealmRng.hash_string("%s|%s|%d|%d" % [eid, band, tier, k]) & 0x3fffffff) + 1


static func row_key(eid: String, band: String, tier: int, k: int) -> String:
	return "%s|%s|%d|%d" % [eid, band, tier, k]


## The piece of a site: {type, seed, half: Vector2 (m, its axes), forecourt_m, mouth_m (from its middle to the mouth, along the
## way out), door: Vector3 (the foot of the way in, piece space), dug: Rect2 (the cut, piece space), depth_m, spec}; {} when
## the table has none (another theme's): the caller stands the arch there.
static func piece(spec: Dictionary, head: Dictionary, look := 1) -> Dictionary:
	var eid := String(head.get("entrance", ""))
	var tier := clampi(int(head.get("tier", 1)), 1, 6)
	var band := String(head.get("size", ""))
	var span: Array = BANDS.get(band, [1, 2])
	if not BANDS.has(band):
		band = "hold"
	tier = clampi(tier, int(span[0]), int(span[1]))
	var k := int((RealmRng.splitmix64(int(spec.get("seed", 0)) ^ 0x6D07) & 0x7fffffff) % KS)
	var row: Dictionary = table().get(row_key(eid, band, tier, k) + (LATER if look >= 2 else ""), table().get(row_key(eid, band, tier, k), {}))
	if row.is_empty():
		return {}
	var fam := String(head.get("family", ""))
	var cul := String(head.get("culture", ""))
	var h: Array = row.half
	var d: Array = row.door
	var g: Array = row.dug
	return {"kind": "mouth", "type": "%s/%s/%d/%s/%s/v%d%s" % [eid, band, tier, fam, cul, VERSION_LATER if look >= 2 else VERSION, LATER if look >= 2 else ""], "seed": seed_of(eid, band, tier, k),
		"half": Vector2(float(h[0]), float(h[1])) * S, "forecourt_m": 3.0, "mouth_m": float(row.mouth) * S,
		"door": Vector3(float(d[0]), float(d[1]), float(d[2])) * S,
		"dug": Rect2(float(g[0]) * S, float(g[1]) * S, float(int(g[2]) - int(g[0])) * S, float(int(g[3]) - int(g[1])) * S) if not g.is_empty() else Rect2(),
		"depth_m": float(row.depth) * S,
		"slope": look >= 2 and (((SiteDungeonEntrance.data().entrances as Dictionary)[eid] as Dictionary).get("later", {}) as Dictionary).has("bank"),
		"spec": {"entrance_piece": eid, "seed": seed_of(eid, band, tier, k), "tier": tier, "family": fam, "size": band, "culture": cul}.merged({"look": look} if look >= 2 else {})}


## SiteDungeonEntrance.build of a part's `spec`.
static func grow(spec: Dictionary) -> Dictionary:
	var p := {entrance_piece = String(spec.entrance_piece), seed = int(spec.seed), tier = int(spec.tier), family = String(spec.family),
		size = String(spec.size), era_layers = [], look = int(spec.get("look", 1))}
	if String(spec.culture) != "":
		p.era_layers = [{era = "builder", culture = String(spec.culture)}]
	return SiteDungeonEntrance.build(p)


## What a grown piece takes of the land, in voxels from its middle: {half [x, z], mouth, door [x, y, z], dug [x0, z0, x1, z1] or
## [], depth}. y is over the land. (The half may be half a metre more or less by the trees of a land; the rest is the same in all.)
static func measure(b: Dictionary) -> Dictionary:
	var m := _columns(b)
	var W := int(b.size.x)
	var Dz := int(b.size.z)
	var G := int(b.ground_y)
	var cx := W / 2
	var cz := Dz / 2
	var hill: Dictionary = b.get("hill", {})
	if not hill.is_empty():                  # it is out of the voxels, but it takes its ground like all the rest
		var lv: PackedFloat32Array = hill.level
		for k in lv.size():
			if not is_nan(lv[k]) and lv[k] >= 1.0:
				var x := cx + int(hill.x0) + (k % int(hill.nx)) * 4 + 2
				var z := cz + int(hill.z0) + (k / int(hill.nx)) * 4 + 2
				m.kind[z * W + x] = maxi(int(m.kind[z * W + x]), 1)
	var hx := 0
	var hz := 0
	for z in Dz:
		for x in W:
			var c := int(m.kind[z * W + x])
			if c == 0:
				continue
			hx = maxi(hx, absi(x - cx))
			hz = maxi(hz, absi(z - cz))
	var hw := int(b.way_w) / 2
	var way := cz
	for z in range(Dz - 1, -1, -1):          # the first row from the front, in the way's width, that is built on or cut
		var hit := false
		for x in range(cx - hw + 2, cx + hw - 1):
			hit = hit or int(m.kind[z * W + x]) != 0
		if hit:
			way = z
			break
	var r: Rect2i = m.dug
	var dug: Array = []
	if r.size.x > 0:
		dug = [_down(r.position.x - cx - 2), _down(r.position.y - cz - 2), _up(r.end.x - cx + 2), _up(r.end.y - cz + 2)]
	var dp: Vector3i = b.door_pos
	var mouth := way - cz + STEP_IN
	if not dug.is_empty():                   # clear of the cut's edge, so that the land under who comes out is the land
		mouth = maxi(mouth, int(dug[3]) + CUT_OUT)
	return {half = [_up(hx + 1), _up(hz + 1)], mouth = mouth, door = [dp.x - cx, dp.y - G, dp.z - cz], dug = dug,
		depth = G if not dug.is_empty() else 0}


static func _down(v: int) -> int:
	return floori(float(v) / CUT_CELL) * CUT_CELL


static func _up(v: int) -> int:
	return ceili(float(v) / CUT_CELL) * CUT_CELL


## Every column of the piece: kind 0 open ground, 1 built on, 2 cut into; its top; and the rectangle of the cut.
static func _columns(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b.volume
	var W := int(b.size.x)
	var Dz := int(b.size.z)
	var G := int(b.ground_y)
	var kind := PackedByteArray()
	var top := PackedInt32Array()
	kind.resize(W * Dz)
	top.resize(W * Dz)
	var lo := Vector2i(W, Dz)
	var hi := Vector2i(-1, -1)
	var probe := PackedInt32Array()
	for y in range(G - 3, 3, -5):
		probe.append(y)
	for z in Dz:
		for x in W:
			var t := vol.get_column_top(x, z)
			top[z * W + x] = t
			var cut := t < G - 3
			if not cut and t >= G:
				for y: int in probe:
					if vol.get_voxel(x, y, z) == 0:
						cut = true
						break
			if cut:
				lo = Vector2i(mini(lo.x, x), mini(lo.y, z))
				hi = Vector2i(maxi(hi.x, x), maxi(hi.y, z))
			kind[z * W + x] = 2 if cut else (1 if t >= G else 0)
	if hi.x >= 0:                            # the foot of the way in lies in the cut too, though the dark begins right behind it
		var dp: Vector3i = b.door_pos
		lo.y = mini(lo.y, dp.z - 6)
	return {kind = kind, top = top, dug = Rect2i(lo, hi - lo + Vector2i.ONE) if hi.x >= 0 else Rect2i()}


## Takes the open ground off a grown piece. What is left: all that is built, let FOOT voxels into the land, and round a cut the
## piece's own earth to its full depth. Its first steps get their sills (`lay_sills`) unless `sills` is false. Returns the cut.
static func strip(b: Dictionary, sills := true) -> Rect2i:
	var m := _columns(b)
	var vol: VoxelVolume = b.volume
	var W := int(b.size.x)
	var Dz := int(b.size.z)
	var G := int(b.ground_y)
	var dug: Rect2i = m.dug
	var round_cut := dug.grow(COVER) if dug.size.x > 0 else Rect2i()
	var hides := dug.grow(HIDE)
	var leaves: Array = b.get("leaves", [])
	var later := int(b.get("look", 1)) >= 2
	for z in Dz:
		for x in W:
			if int(m.kind[z * W + x]) == 1 and not leaves.is_empty() and _under_leaves(vol, x, z, G, int(m.top[z * W + x]), leaves):
				m.kind[z * W + x] = 0               # only a tree's crown is over it: the land's own grass lies there, not a patch of the piece's
			if later and int(m.kind[z * W + x]) == 0:
				# the land's own ground comes up to the way in (_apron); under it stand only the walls of the cut
				if hides.has_point(Vector2i(x, z)) and dug.size.x > 0:
					vol.set_voxel(x, G - 1, z, 0)
				else:
					vol.fill_column(x, z, 0, G - 1, 0)
				continue
			if round_cut.has_point(Vector2i(x, z)):
				# no rug with a cut edge: past what hides the land's cut the piece's own ground frays out into the land's
				if int(m.kind[z * W + x]) != 0:
					continue
				# trodden to the soil about the way in: a mat of its own grass would lie on the land's like a rug
				vol.set_voxel(x, G - 1, z, vol.get_voxel(x, G - 2 - int(VoxelVolume.hash3(x, z, 5) * 1.99), z))
				if hides.has_point(Vector2i(x, z)):
					continue
				var out := maxf(maxf(hides.position.x - x, x - hides.end.x + 1), maxf(hides.position.y - z, z - hides.end.y + 1)) / float(COVER - HIDE)
				out = maxf(out, 1.0 - float(mini(mini(x, W - 1 - x), mini(z, Dz - 1 - z))) / 14.0)      # nor may it end at the piece's own bounds
				if VoxelVolume.fbm(x / 5.0, z / 5.0, int(b.size.x) % 97, 2) > out:
					continue
			if int(m.kind[z * W + x]) == 0:
				vol.fill_column(x, z, 0, G - 1, 0)
			else:
				vol.fill_column(x, z, 0, G - 1 - FOOT, 0)
	if later and dug.size.x > 0:
		_apron(b, m.kind, dug, hides)
	if sills:
		lay_sills(b, dug)
	return dug


## The trodden ground round a cut (look 2), as cells of the hill's own lattice (MouthGround): over the land's cut edge, level with
## the way, frayed out into the turf. The piece's own earth lay there as a board with a straight edge. `open` 1 cut, 2 trodden, 3 turf.
static func _apron(b: Dictionary, kind: PackedByteArray, dug: Rect2i, hides: Rect2i) -> void:
	var W := int(b.size.x)
	var Dz := int(b.size.z)
	var ox := (W / 2) % 4
	var nx := (W - ox) / 4
	var nz := Dz / 4
	var hill: Dictionary = b.get("hill", {})
	if hill.is_empty():
		var none := PackedFloat32Array()
		none.resize(nx * nz)
		none.fill(NAN)
		var open_n := PackedByteArray()
		open_n.resize(nx * nz)
		hill = {nx = nx, nz = nz, x0 = ox - W / 2, z0 = -(Dz / 2), level = none, hollow = none.duplicate(), open = open_n}
		b["hill"] = hill
	var level: PackedFloat32Array = hill.level
	var open: PackedByteArray = hill.open
	for c in nz:
		for a in nx:
			var k := c * nx + a
			if not is_nan(level[k]) or open[k] == 1:
				continue
			var at := Vector2i(ox + a * 4 + 2, c * 4 + 2)
			var cut := 0
			for dz in 4:
				for dx in 4:
					cut += int(kind[(c * 4 + dz) * W + ox + a * 4 + dx] == 2)
			if cut > 0:
				open[k] = 1
			elif hides.has_point(at):
				var edge := mini(mini(at.x - hides.position.x, hides.end.x - at.x), mini(at.y - hides.position.y, hides.end.y - at.y))
				open[k] = 2 if VoxelVolume.fbm(at.x / 7.0, at.y / 7.0, W % 97, 2) * 14.0 < edge + 2 else 3
				level[k] = 0.0
	hill.level = level
	hill.open = open


## The floor of the way at (x, z), for one who stands at `from`: the land's where nothing of the piece is; -1 where nothing carries him.
static func floor_at(b: Dictionary, dug: Rect2i, x: int, z: int, from: int) -> int:
	var land := int(b.ground_y) - LIFT
	if x < 0 or z < 0 or x >= int(b.size.x) or z >= int(b.size.z):
		return land
	var vol: VoxelVolume = b.volume
	var y := mini(from + 12, int(b.size.y) - 1)
	while y > 0 and vol.get_voxel(x, y - 1, z) == 0:
		y -= 1
	return y if y >= land or (y > 0 and dug.has_point(Vector2i(x, z))) else land


## Every rise and drop of the way in that he cannot walk up by himself, from the land before the mouth to the door:
## [[z, floor before, floor behind]].
static func steps(b: Dictionary, dug: Rect2i) -> Array:
	var cx := int(b.size.x) / 2
	var h := int(b.ground_y) - LIFT
	var out: Array = []
	for z in range(int(b.size.z) + 2, (b.door_pos as Vector3i).z - 1, -1):
		var f := -1
		for x in range(cx - 4, cx + 5):
			f = maxi(f, floor_at(b, dug, x, z, h))
		if f < 0:
			continue
		if absi(f - h) > CLIMB:
			out.append([z, h, f])
		h = f
	return out


## Such a step gets a sill before it, half as high, as broad as the step itself and worn at its edge: the piece stands a voxel
## proud of the land, so a first tread of four voxels is five to him who comes from the road.
static func lay_sills(b: Dictionary, dug: Rect2i) -> void:
	var vol: VoxelVolume = b.volume
	var W := int(b.size.x)
	var Dz := int(b.size.z)
	var cx := W / 2
	for st: Array in steps(b, dug):
		var z0 := int(st[0])
		var lo := mini(int(st[1]), int(st[2]))
		var hi := maxi(int(st[1]), int(st[2]))
		var out := 1 if int(st[2]) > int(st[1]) else -1          # the low side: before the step, or behind it
		var z_hi := z0 if out == 1 else z0 + 1
		for sd: int in [-1, 1]:
			for i in W:
				var x := cx + sd * i - (1 if sd < 0 else 0)
				if absi(floor_at(b, dug, x, z_hi, lo) - hi) > 1 or absi(floor_at(b, dug, x, z_hi + out, lo) - lo) > 1:
					if i > 4:
						break
					continue
				var g := vol.get_voxel(x, hi - 1, z_hi)
				if g == 0:
					continue
				for d in range(1, 7 if VoxelVolume.hash3(x / 3, z0, 11) < 0.6 else 6):
					var z := z_hi + out * d
					if z >= 0 and z < Dz and floor_at(b, dug, x, z, lo) <= lo + 1:
						vol.fill_column(x, z, maxi(lo - FOOT, 0), lo + (hi - lo) / 2 - 1, g)


## Whether what is over the ground at (x, z) begins with a tree's leaves, a man's height up or more.
static func _under_leaves(vol: VoxelVolume, x: int, z: int, G: int, top: int, leaves: Array) -> bool:
	for y in range(G, top + 1):
		var id := vol.get_voxel(x, y, z)
		if id != 0:
			return y > G + 16 and leaves.has(id)
	return false


# ------------------------------------------------------------------ the prefab (RegionSites.prefab)

const FLAMES := {"torches": 0.5, "braziers": 0.9, "lamps": 0.35}
const LIGHTS := {
	"torches": ["ffb066", 1.5, 7.0], "braziers": ["ff9a4a", 1.9, 9.0], "lamps": ["ffc27a", 1.3, 7.0], "glow": ["ff7a3a", 1.1, 5.0],
}

static func prefab(part: Dictionary, surfaces_only := false) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var b := grow(part["spec"])
	if b.is_empty():
		return {}
	strip(b)
	var vol: VoxelVolume = b.volume
	var W := int(b.size.x)
	var Dz := int(b.size.z)
	var off := Vector3(-float(W / 2), -float(int(b.ground_y) - LIFT), -float(Dz / 2))
	var out := {}
	if surfaces_only and vol.has_method(&"mesh_surfaces"):       # merged into its site, never drawn by itself (VoxelCraft.surfaces_only)
		out["surfaces"] = vol.call(&"mesh_surfaces", Vector2i.ZERO, Vector2i(W, Dz), S, off, true)
	else:
		out["mesh"] = vol.build_mesh_merged(Vector2i(0, 0), Vector2i(W, Dz), S, off)
	var col := PackedVector3Array()
	var faces: Variant = vol.build_collision(Vector2i(0, 0), Vector2i(W, Dz), S, off)
	if faces is PackedVector3Array:
		col = faces
	var lights: Array = []
	var flames: Array = []
	var A: Dictionary = b.anchors
	for what: String in ["torches", "braziers", "lamps", "glow"]:
		var n := 0
		for at: Variant in A.get(what, []):
			var p := (Vector3(at as Vector3i) if at is Vector3i else at as Vector3) + off
			if FLAMES.has(what):
				flames.append({"pos": p * S, "size": float(FLAMES[what])})
			if n < 2:                              # a handful of lights a piece: the rest burn without one
				var l: Array = LIGHTS[what]
				lights.append({"pos": p * S + Vector3(0, 0.15, 0), "color": Color.html(l[0]), "energy": float(l[1]), "range": float(l[2])})
				n += 1
	# what shines without fire (a tower's window, crystals, a blight's cleft): in the colour its recipe gives
	var cl: Array = ((SiteDungeonEntrance.data().entrances as Dictionary).get(String(part["spec"].entrance_piece), {}) as Dictionary).get("cold_light", ["9fc4ff", 1.3, 9.0])
	for at2: Variant in A.get("cold", []):
		lights.append({"pos": ((at2 as Vector3) + off) * S, "color": Color.html(String(cl[0])), "energy": float(cl[1]), "range": float(cl[2])})
	out.merge({"col": col, "size": Vector3(b.size) * S, "lights": lights, "flames": flames,
		"grow_ms": (Time.get_ticks_usec() - t0) / 1000.0})
	if not (b.get("hill", {}) as Dictionary).is_empty():
		out["hill"] = MouthGround.pack(b.hill)                  # MouthGround lays it on the land where the piece stands
	return out
