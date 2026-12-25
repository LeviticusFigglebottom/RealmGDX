class_name SiteDungeonEntrance
extends RefCounted
## The overworld entrance piece of a site dungeon (docs/slice/site-dungeons/ENTRANCES.md): a barrow mound, a crypt
## house, a cave mouth, a mine adit, a ruined stair, sunken temple steps, a hold gate, a tower base, a sewer culvert,
## a warren hole, a drowned well-head, a smoking vent or a lair maw, grown into its own patch of ground.
##
## `build(plan)` reads only the plan's `entrance_piece`, `family`, `tier`, `seed` and builder culture (era_layers);
## the entrance id maps to a recipe in data/themes/fantasy/dungeons/entrances.json (generator style, sizes, material
## roles), so this code knows only the generator styles. Pure and deterministic (SiteRng and VoxelVolume hashes on
## the plan's own seed), worker-safe (the data loads once under a mutex; the volume and palette are new per call).
##
## Volume-local axes: x across, y up, z toward the approach. The way in comes from the +z edge along x = cx, so the
## piece faces +z (`facing` (0, 0, 1), RegionSites' quarter turn 0: local +Z faces the way in). `ground_y` is the
## first air row of the surrounding ground: the volume's rows 0 .. ground_y - 1 at its rim are ground, so it sits at
## world y = terrain_height - ground_y / 16. `door_pos` stands on the floor in front of the dark way down, and
## `trigger_box` (inclusive voxel box) covers the dark end: stepping into it goes down to level 0.

const DATA_SUB := "dungeons/entrances.json"   # in the active theme (ThemeData; the default theme's when it has none)
const RISE := 4
const GOING := 6
const CLEAR_W := 20
const CLEAR_H := 40
const K_ENTRANCE := 0xE471

static var _data: Dictionary = {}
static var _data_theme := ""
static var _cultures: Dictionary = {}
static var _lock := Mutex.new()


## The entrance recipes (entrances.json), loaded once.
static func data() -> Dictionary:
	_lock.lock()
	if _data.is_empty() or _data_theme != ThemeData.active_id():
		var v: Variant = ThemeData.load_json(DATA_SUB)
		_data = v if v is Dictionary else {}
		_data_theme = ThemeData.active_id()
	var d := _data
	_lock.unlock()
	return d


## A culture's architecture block (data/cultures/<id>.json), {} for "" or unknown.
static func culture_architecture(culture: String) -> Dictionary:
	if culture == "":
		return {}
	_lock.lock()
	if not _cultures.has(culture):
		var v: Variant = DataRoot.load_json("cultures/%s.json" % culture)
		_cultures[culture] = ((v as Dictionary).get("architecture", {}) as Dictionary) if v is Dictionary else {}
	var a: Dictionary = _cultures[culture]
	_lock.unlock()
	return a


## The generator styles this code builds.
static func styles() -> Array:
	return ["mound", "crypt_house", "outcrop", "adit", "ruin_stair", "steps", "rock_gate", "tower_base", "grate",
		"burrow", "well_head", "cone", "maw"] + SiteEntranceKinds.STYLES + SiteEntrancePlaces.STYLES      # cloud DB: the new kinds' pieces, the open country's


## The builder culture of a plan ("" for a natural place).
static func builder_culture(plan: Dictionary) -> String:
	for e: Variant in plan.get("era_layers", []):
		if e is Dictionary and String((e as Dictionary).get("era", "")) == "builder":
			return String((e as Dictionary).get("culture", ""))
	return ""


## A recipe as journeys of a later country have it: what its "later" says laid over it, materials and groups one by one. A mouth
## of a journey begun before keeps the look it had (`look` 1, SiteMouths.piece).
static func _later(rec: Dictionary) -> Dictionary:
	var out := rec.duplicate(true)
	var l: Dictionary = rec["later"]
	for k: String in l:
		if l[k] is Dictionary and out.get(k) is Dictionary:
			(out[k] as Dictionary).merge(l[k], true)
		else:
			out[k] = l[k]
	return out


## Builds the entrance piece of `plan`. Returns {} (and pushes an error) when the entrance id has no recipe.
static func build(plan: Dictionary, p_data: Dictionary = {}) -> Dictionary:
	var D := p_data if not p_data.is_empty() else data()
	var eid := String(plan.get("entrance_piece", ""))
	var rec: Dictionary = (D.get("entrances", {}) as Dictionary).get(eid, {})
	if rec.is_empty() or not String(rec.get("style", "")) in styles():
		push_error("SiteDungeonEntrance: no recipe for entrance '%s'" % eid)
		return {}
	var t0 := Time.get_ticks_usec()
	var look := int(plan.get("look", 1))
	if look >= 2 and rec.has("later"):
		rec = _later(rec)
	var b := _B.new(plan, rec, D, eid)
	b.look = look
	match String(rec.style):
		"mound": b.mound()
		"crypt_house": b.crypt_house()
		"outcrop": b.outcrop()
		"adit": b.adit()
		"ruin_stair": b.ruin_stair()
		"steps": b.wide_steps()
		"rock_gate": b.rock_gate()
		"tower_base": b.tower_base()
		"grate": b.grate()
		"burrow": b.burrow()
		"well_head": b.well_head()
		"cone": b.cone()
		"maw": b.maw()
		_: SiteEntranceKinds.build(b, String(rec.style)) or SiteEntrancePlaces.build(b, String(rec.style))
	SiteEntranceKinds.marks(b, SiteSize.entrance_marks(plan, D))      # cloud DB: the size band read from outside
	var out := b.result()
	out["lost"] = b.lost
	out["leaves"] = Array(b.ids(&"leaf")) + Array(b.ids(&"pine")) if look >= 2 else []
	out["build_ms"] = (Time.get_ticks_usec() - t0) / 1000.0
	return out


class _B:
	var plan: Dictionary
	var rec: Dictionary
	var D: Dictionary
	var eid := ""
	var look := 1                   # 2: as journeys from the country's number 3 on have it (_later)
	var R: SiteRng
	var seed := 0
	var salt := 0
	var tier := 1
	var s := 1.0
	var wear := 0.2
	var fam: Dictionary
	var family := ""
	var culture := ""
	var arch: Dictionary
	var mstyle := ""
	var course := 4
	var block := 8
	var bond := 4
	var arch_kind := "round"
	var gable := "plain"
	var vol := VoxelVolume.new()
	var pal := VoxelPalette.new(&"overworld")
	var W := 0
	var H := 0
	var Dz := 0
	var G := 0
	var cx := 0
	var hw := 12
	var wh := 44
	var desc := 0
	var door_pos := Vector3i.ZERO
	var trig_lo := Vector3i.ZERO
	var trig_hi := Vector3i.ZERO
	var keep: Array[Rect2i] = []
	var anchors := {torches = [], braziers = [], lamps = [], smoke = [], glow = [], drips = []}
	var _dark_of := {}
	var band_scale := 1.0
	var lost: Array[String] = []    # materials the recipe names and no palette has: they came out as plain stone
	var mark_count := 0             # cloud DB: waymark cairns set for the size band (SiteEntranceKinds.marks)

	func _init(p: Dictionary, r: Dictionary, d: Dictionary, id: String) -> void:
		plan = p
		rec = r
		D = d
		eid = id
		seed = int(p.get("seed", 0))
		R = SiteRng.new(seed, K_ENTRANCE + absi(eid.hash()) % 100000)
		salt = absi(seed * 7919 + eid.hash()) % 100003
		tier = clampi(int(p.get("tier", 1)), 1, 6)
		band_scale = SiteSize.entrance_scale(p, d)       # cloud DB: a den stands smaller, a deep delve bigger
		s = (1.0 + float(r.get("grow", 0.06)) * (tier - 1)) * band_scale
		var wl: Array = (D.get("tier", {}) as Dictionary).get("wear", [0.1, 0.2, 0.32, 0.45, 0.58, 0.7])
		wear = clampf(float(wl[tier - 1]) + R.f() * 0.12 - 0.06, 0.0, 0.95)
		family = String(p.get("family", ""))
		var fams: Dictionary = D.get("families", {})
		if not fams.has(family):
			family = String(D.get("family_default", "temperate"))
		fam = fams.get(family, {})
		culture = SiteDungeonEntrance.builder_culture(p)
		arch = SiteDungeonEntrance.culture_architecture(culture)
		var M: Dictionary = D.get("masonry", {})
		var mas: Dictionary = arch.get("masonry", M.get("natural", {}))
		mstyle = String(mas.get("style", ""))
		course = clampi(int(mas.get("course", 4)), 3, 8)
		block = clampi(int(mas.get("block", 8)), 5, 14)
		bond = clampi(int(mas.get("bond", 4)), 1, block - 1)
		var motifs: Dictionary = arch.get("motifs", {})
		arch_kind = R.pick_w(motifs.get("arch", M.get("arch_default", {"round": 1})))
		if arch_kind == "" or arch_kind == "none":
			arch_kind = "lintel"
		gable = R.pick_w(motifs.get("gable", {"plain": 1}))
		hw = int(r.get("way_w", 24)) / 2
		wh = int(r.get("way_h", 44))
		desc = int(r.get("descend", 0))
		var glow: Array = ["ember"]
		var groups: Dictionary = D.get("groups", {})
		var gk: Array = groups.keys()
		gk.sort()
		for g: String in gk:
			if not pal.groups.has(StringName(g)):
				pal.register_group(StringName(g), groups[g], 0.0, g in glow)

	# ---------------------------------------------------------------- sizes, materials, basic operations

	func rr(key: String, dflt: Array) -> int:
		var a: Array = rec.get(key, dflt)
		var k := s if key == "w" else s / band_scale      # the band scales the width only: depth and height keep the way
		return int(round(R.i(int(a[0]), int(a[1])) * k))

	func m(role: String) -> StringName:
		var v := String((rec.get("materials", {}) as Dictionary).get(role, role))
		var M: Dictionary = D.get("masonry", {})
		match v:
			"@masonry": v = String((M.get("groups", {}) as Dictionary).get(mstyle, "ashlar"))
			"@accent": v = String((M.get("accents", {}) as Dictionary).get(mstyle, "found"))
			"@rock", "@ground", "@soil", "@cover": v = String(fam.get(v.substr(1), "stone"))
		if not pal.groups.has(StringName(v)):
			if not v in lost:
				lost.append(v)
			v = "stone"
		return StringName(v)

	func gnd() -> StringName:
		var mats: Dictionary = rec.get("materials", {})
		return m("ground") if mats.has("ground") else StringName(String(fam.get("ground", "grass")))

	func ids(g: StringName) -> PackedInt32Array:
		return PackedInt32Array(pal.groups[g])

	func dark_id(g: StringName) -> int:
		if not _dark_of.has(g):
			var best := 0
			var bl := 9.0
			for i: int in pal.groups[g]:
				var c := pal.color_of(i)
				var l := c.r + c.g + c.b
				if l < bl:
					bl = l
					best = i
			_dark_of[g] = best
		return int(_dark_of[g])

	func begin(w: int, h: int, d: int, g: int) -> void:
		W = w
		H = h
		Dz = d
		G = g
		cx = W / 2
		vol.create(Vector3i(W, H, Dz))
		pal.apply_to(vol)

	func put(x: int, y: int, z: int, g: StringName) -> void:
		vol.set_voxel(x, y, z, pal.ppick(g, x, y, z))

	func box(lo: Vector3i, hi: Vector3i, g: StringName) -> void:
		for y in range(maxi(lo.y, 0), mini(hi.y, H - 1) + 1):
			for z in range(maxi(lo.z, 0), mini(hi.z, Dz - 1) + 1):
				for x in range(maxi(lo.x, 0), mini(hi.x, W - 1) + 1):
					vol.set_voxel(x, y, z, pal.ppick(g, x, y, z))

	func air(lo: Vector3i, hi: Vector3i) -> void:
		vol.fill_box(lo, hi, 0)

	func blob(c: Vector3, r: Vector3, g: StringName, rough := 0.3, only_air := false) -> void:
		vol.fill_blob(c, r, ids(g), rough, salt % 997, only_air)

	func blob_air(c: Vector3, r: Vector3, rough := 0.3) -> void:
		vol.fill_blob(c, r, PackedInt32Array([0]), rough, salt % 991)

	func h01(a: int, b: int, c := 0) -> float:
		return VoxelVolume.hash3(a + salt, b, c - salt)

	func nz(x: float, z: float, sc: float, k := 0) -> float:
		return VoxelVolume.fbm(x / sc, z / sc, (salt + k * 131) % 9973, 3)

	func in_keep(x: int, z: int, pad := 0) -> bool:
		for r: Rect2i in keep:
			if x >= r.position.x - pad and x < r.end.x + pad and z >= r.position.y - pad and z < r.end.y + pad:
				return true
		return false

	## Keeps the way clear of scatter: the band |x - cx| <= hw + 6 from z0 to the front edge.
	func keep_way(z0: int) -> void:
		keep.append(Rect2i(cx - hw - 6, z0, 2 * hw + 12, Dz - z0))

	## Ground: banded soil under a top row of the ground group.
	func slab() -> void:
		var soil := StringName(String(fam.get("soil", "dirt")))
		if not pal.groups.has(soil):
			soil = &"dirt"
		var sid: Array = pal.groups[soil]
		var rid: Array = pal.groups[StringName(String(fam.get("rock", "stone")))]
		var top := gnd()
		for z in Dz:
			for x in W:
				var n := VoxelVolume.value_noise(x / 9.0, z / 9.0, salt % 977)
				var b1 := mini(int(G * 0.45 + n * 6.0), G - 4)
				vol.fill_column(x, z, 0, b1, int(rid[int(n * 3.7) % rid.size()]))
				vol.fill_column(x, z, b1 + 1, G - 3, int(sid[int(n * 5.3) % sid.size()]))
				vol.set_voxel(x, G - 2, z, int(sid[(int(n * 5.3) + 1) % sid.size()]))
				vol.set_voxel(x, G - 1, z, pal.ppick(top, x, G - 1, z))

	## A height eased down to the ground within `margin` of the volume's sides and back, so hills never end in a cut.
	func fall(x: int, z: int, h: int, margin: float) -> int:
		var k := clampf(minf(minf(x, W - 1 - x), z) / margin, 0.0, 1.0)
		return int(h * k * k * (3.0 - 2.0 * k))

	## A heightfield column above the ground: body then the top two rows of `top`.
	func hcol(x: int, z: int, h: int, body: StringName, top: StringName) -> void:
		if h <= 0:
			return
		if look >= 2:
			if earth.is_empty():
				earth.resize(W * Dz)
			earth[z * W + x] = h
		var bid: Array = pal.groups[body]
		var n := VoxelVolume.value_noise(x / 7.0, z / 7.0, (salt + 5) % 977)
		vol.fill_column(x, z, G, G + h - 1, int(bid[int(n * 7.1) % bid.size()]))
		vol.set_voxel(x, G + h - 1, z, pal.ppick(top, x, G + h - 1, z))
		if h > 2:
			vol.set_voxel(x, G + h - 2, z, pal.ppick(top, x, G + h - 2, z) if h01(x, z, 3) < 0.6 else int(bid[0]))

	## A masonry voxel: courses of `course`, blocks of `block`, rows offset by `bond`, by the culture's style.
	func mason(g: StringName, a: int, y: int, b := 0) -> int:
		var gi: Array = pal.groups[g]
		var c := course
		var bl := block
		var rough := mstyle in ["drystone_rubble", "rubble_mismatch", ""]
		var row := floori(float(y) / c)
		if rough:
			bl = block + int(VoxelVolume.hash3(row, salt, 7) * 6.0) - 2
		var aa := a + posmod(row * bond, bl)
		var col := floori(float(aa) / bl)
		if mstyle == "plastered_block" and VoxelVolume.value_noise(a / 11.0, y / 9.0, salt % 911) > 0.28 + wear * 0.5:
			return int(gi[int(VoxelVolume.hash3(a, y, b) * 2.0) % gi.size()])
		if posmod(y, c) == 0 or posmod(aa, bl) == 0:
			if rough:
				return dark_id(g) if VoxelVolume.hash3(a, y, b + 1) < 0.7 else int(gi[0])
			return int(pal.groups[&"mortar"][0]) if mstyle != "basalt_ashlar" else dark_id(g)
		return int(gi[int(VoxelVolume.hash3(col, row, salt + b / 6) * gi.size()) % gi.size()])

	## A masonry box; `along_x` says which axis the courses run along. `ragged` breaks the top rows by wear.
	func wall(lo: Vector3i, hi: Vector3i, g: StringName, along_x: bool, ragged := true) -> void:
		for y in range(maxi(lo.y, 0), mini(hi.y, H - 1) + 1):
			var top := y > hi.y - course
			for z in range(maxi(lo.z, 0), mini(hi.z, Dz - 1) + 1):
				for x in range(maxi(lo.x, 0), mini(hi.x, W - 1) + 1):
					if ragged and top and h01(x, y, z) < wear * 0.6:
						continue
					vol.set_voxel(x, y, z, mason(g, x if along_x else z, y, z if along_x else x))

	## The opening's height above its floor at offset dx from its centre (-1 outside the width).
	func arch_top(dx: float, w: int, h: int, kind: String) -> float:
		var r := w * 0.5
		var ax := absf(dx)
		if ax > r:
			return -1.0
		match kind:
			"round", "horseshoe":
				return h - r + sqrt(maxf(r * r - ax * ax, 0.0))
			"pointed":
				var R2 := w * 0.85
				var rise := sqrt(R2 * R2 - (R2 - r) * (R2 - r))
				return h - rise + sqrt(maxf(R2 * R2 - (ax + R2 - r) * (ax + R2 - r), 0.0))
			"corbelled":
				return h - r * 0.8 + floorf((r - ax) * 0.8 / 4.0) * 4.0
		return float(h)

	## An opening h high (crown) and w wide; raised until the central 20 stand 40 clear.
	func arch_h(w: int, h: int, kind: String) -> int:
		var hh := h
		while arch_top(CLEAR_W * 0.5 + 0.5, w, hh, kind) < CLEAR_H + 1:
			hh += 1
		return hh

	func arch_cut(c: int, y0: int, w: int, h: int, kind: String, z0: int, z1: int) -> void:
		for x in range(c - w / 2, c - w / 2 + w):
			var t := arch_top(x + 0.5 - c, w, h, kind)
			if t > 0:
				air(Vector3i(x, y0, z0), Vector3i(x, y0 + int(t) - 1, z1))

	## The ring of dressed stones round an opening, on its face z0..z1: voussoirs over it and jambs beside it.
	func arch_ring(c: int, y0: int, w: int, h: int, kind: String, z0: int, z1: int, g: StringName, th := 4) -> void:
		var gi: Array = pal.groups[g]
		var flat := kind in ["lintel", "rune_lintel"]
		for x in range(c - w / 2 - th, c - w / 2 + w + th):
			var dx := x + 0.5 - c
			var t := arch_top(dx, w, h, kind)
			var outer := float(h + th) if flat else arch_top(dx, w + 2 * th, h + th, kind)
			if outer < 0:
				continue
			var lo := int(t) if t > 0 else 0
			for y in range(lo, int(outer)):
				var vb := int((atan2(y - (h - w * 0.5), dx) + PI) * 6.0) if (t > 0 and not flat) else (x - c + 200) / 6 + (y / course) * 31
				var id := int(gi[int(VoxelVolume.hash3(vb, salt, 3) * gi.size()) % gi.size()])
				if t <= 0 and posmod(y, course * 2) == 0:
					id = dark_id(g)
				for z in range(z0, z1 + 1):
					vol.set_voxel(x, y0 + y, z, id)

	## Steps down toward -z: step i (1..n) stands at y0 - 4 i on z in [z_s - going i + 1, z_s - going (i - 1)];
	## treads of `g`, air above each tread to `clear_to` (or the way height). Returns the foot's first z.
	func flight_down(x0: int, x1: int, z_s: int, y0: int, n: int, g: StringName, clear_to := -1, going := GOING) -> int:
		for i in range(1, n + 1):
			var za := z_s - going * i + 1
			var zb := z_s - going * (i - 1)
			var fy := y0 - RISE * i
			var top := clear_to if clear_to >= 0 else fy + wh - 1
			air(Vector3i(x0, fy, za), Vector3i(x1, maxi(top, fy + CLEAR_H), zb))
			box(Vector3i(x0, fy - 4, za), Vector3i(x1, fy - 1, zb), g)
			for x in range(x0, x1 + 1):
				vol.set_voxel(x, fy - 1, zb, pal.pick(g, x, 0, zb) if h01(x, zb) > wear * 0.3 else dark_id(g))
		return z_s - going * n

	## Steps up toward -z from the ground: step i stands at y0 + 4 i. Returns the first z past the top step.
	func flight_up(x0: int, x1: int, z_s: int, y0: int, n: int, g: StringName, going := GOING) -> int:
		for i in range(1, n + 1):
			var za := z_s - going * i + 1
			var zb := z_s - going * (i - 1)
			box(Vector3i(x0, y0, za), Vector3i(x1, y0 + RISE * i - 1, zb), g)
		return z_s - going * n

	## The dark end of the way (the dungeon beyond) and the trigger in front of it; the door stands 16 before it.
	func way_end(fy: int, z_back: int, top := -1) -> void:
		var dk: int = pal.groups[&"dark"][0]
		var t := top if top >= 0 else fy + wh - 1
		vol.fill_box(Vector3i(cx - hw - 2, fy - 1, z_back - 3), Vector3i(cx + hw + 1, t + 1, z_back), dk)
		vol.fill_box(Vector3i(cx - hw, fy - 1, z_back + 1), Vector3i(cx + hw - 1, fy - 1, z_back + 8), dk)
		door_pos = Vector3i(cx, fy, z_back + 16)
		trig_lo = Vector3i(cx - hw + 2, fy, z_back + 1)
		trig_hi = Vector3i(cx + hw - 3, fy + CLEAR_H, z_back + 16)

	## A worn path on the ground row from z0 to the front edge.
	func path_strip(z0: int, g: StringName = &"path", wid := -1) -> void:
		var w := wid if wid > 0 else hw - 2
		for z in range(maxi(z0, 0), Dz):
			for x in range(cx - w - 3, cx + w + 3):
				var edge := absi(x - cx) - w + int(nz(x, z, 6.0, 2) * 6.0) - 2
				if look >= 2 and h01(x, 7, z) < maxf(float(edge + 5) / 6.0, float(z - Dz + 20) / 20.0):
					continue                   # (the later look: it thins out to its sides and before the edge, and is no rug)
				if edge <= 0 and vol.get_column_top(x, z) == G - 1:
					vol.set_voxel(x, G - 1, z, pal.ppick(g, x, G - 1, z))

	## A heap tipped out stone by stone, `r` wide and `h` high (voxels): it slides flat to its foot, lies higher on one side than on
	## the other, the great stones have rolled down and strays lie about. No cone, whose skin is a stair.
	func heap(c: Vector3, r: float, h: float, g: StringName, g2: StringName) -> void:
		var tip := Vector2(R.f() - 0.5, R.f() - 0.5) * r * 0.5           # where the carts were tipped
		var at := func(x: float, z: float) -> float:
			var d := Vector2(x, z)
			var t := clampf(1.0 - (d - tip * (1.0 - d.length() / r)).length() / (r * (0.8 + 0.4 * nz(c.x + x, c.z + z, 19.0, 8))), 0.0, 1.0)
			return h * t * (0.45 + 0.55 * t) * (0.8 + 0.4 * nz(c.x + x, c.z + z, 9.0, 9))
		var gid := ids(g)
		for z in range(-int(r), int(r) + 1):
			for x in range(-int(r), int(r) + 1):
				var core := int(float(at.call(x, z))) - 3
				if core > 0 and not in_keep(int(c.x) + x, int(c.z) + z):
					vol.fill_column(int(c.x) + x, int(c.z) + z, G - 1, G + core - 1, gid[absi(x * 7 + z * 13) % gid.size()])
		for k in int(r * r * 0.42):
			var a := R.f() * TAU
			var d := sqrt(R.f()) * r * 1.05
			var x := cos(a) * d
			var z := sin(a) * d
			var y := float(at.call(x, z))
			var big := 1.0 + 0.9 * d / r                                    # (the great ones roll farthest)
			var q := Vector3((1.3 + R.f() * 1.9) * big, (0.9 + R.f() * 1.2) * big, (1.3 + R.f() * 1.9) * big)
			if y < 0.5 and R.f() < 0.55:
				continue
			if not in_keep(int(c.x + x), int(c.z + z), int(q.x) + 1):
				blob(Vector3(c.x + x, G + y - q.y * 0.35, c.z + z), q, g if R.f() < 0.72 else g2, 0.3)

	## Moss, snow, sand or ash on upward faces of stone in the box (keeps geometry: replaces the top voxel).
	func cover_tops(x0: int, z0: int, x1: int, z1: int, g: StringName, frac: float, ymin: int, skip: Array = []) -> void:
		var gr: Array = (pal.groups[gnd()] as Array) + (pal.groups[&"water"] as Array) + (pal.groups[&"ember"] as Array) + (pal.groups[&"dark"] as Array) + (pal.groups[&"lamp"] as Array)
		for z in range(maxi(z0, 0), mini(z1, Dz - 1) + 1):
			for x in range(maxi(x0, 0), mini(x1, W - 1) + 1):
				var y := vol.get_column_top(x, z)
				if y < ymin or in_keep(x, z) or on_hill(x, y, z):
					continue
				var id := vol.get_voxel(x, y, z)
				if id in gr or id in skip:
					continue
				var p := frac * (0.6 + 0.8 * nz(x, z, 9.0, 4))
				if h01(x, y, z) < p:
					vol.set_voxel(x, y, z, pal.ppick(g, x, y, z))
					if g == &"snow" and y + 1 < H and h01(z, x, y) < 0.5 and y > G + 2:
						vol.set_voxel(x, y + 1, z, pal.ppick(g, x, y + 1, z))

	## Small life and stones on the ground (and on mounds) outside the keep-clear rects.
	func scatter(n: int, x0: int, z0: int, x1: int, z1: int, ymax := 9999) -> void:
		var fl: Dictionary = fam.get("flora", {"tuft": 1})
		for i in n:
			var x := R.i(x0, x1)
			var z := R.i(z0, z1)
			if x < 2 or z < 2 or x >= W - 2 or z >= Dz - 2 or in_keep(x, z, 12):
				continue
			var y := vol.get_column_top(x, z) + 1
			if y <= 0 or y > ymax or y + 12 >= H:
				continue
			if on_hill(x, y - 1, z):
				continue
			match R.pick_w(fl):
				"tuft":
					for k in R.i(3, 8):
						var tx := x + R.i(-3, 3)
						var tz := z + R.i(-3, 3)
						var ty := vol.get_column_top(tx, tz) + 1
						if absi(ty - y) <= 2:
							vol.fill_column(tx, tz, ty, ty + R.i(0, 2), pal.pick(&"tuft", tx, ty, tz))
				"fern":
					for k in 6:
						var dx: int = [-2, 2, 0, 0, -1, 1][k]
						var dz: int = [0, 0, -2, 2, 1, -1][k]
						vol.set_voxel(x + dx, y + (1 if k < 4 else 2), z + dz, pal.pick(&"fern", x + dx, y, z + dz))
					vol.fill_column(x, z, y, y + 1, pal.pick(&"fern", x, y, z))
				"flower":
					vol.fill_column(x, z, y, y + 1, pal.pick(&"tuft", x, y, z))
					vol.set_voxel(x, y + 2, z, pal.pick(&"flower", x, y, z))
				"bush":
					blob(Vector3(x, y + 3, z), Vector3(R.i(5, 8), R.i(4, 6), R.i(5, 8)), &"bush", 0.4, true)
				"reed":
					for k in R.i(4, 9):
						var tx := x + R.i(-3, 3)
						var tz := z + R.i(-3, 3)
						var ty := vol.get_column_top(tx, tz) + 1
						vol.fill_column(tx, tz, ty, ty + R.i(4, 9), pal.pick(&"reed", tx, ty, tz))
				"rock":
					blob(Vector3(x, y - 1, z), Vector3(R.i(3, 7), R.i(2, 4), R.i(3, 6)), StringName(String(fam.get("rock", "stone"))), 0.35)

	## A tree of the family's kind ("oak", "pine", "dead", "char"; "" none) standing on the column top.
	func tree(x: int, z: int, kind: String, h := 0) -> void:
		if kind == "" or in_keep(x, z, 10):
			return
		if look >= 2:
			var in_box := _whole_tree(x, z, kind)
			if in_box.x < 0:
				return                                   # no room for a whole tree here
			x = in_box.x
			z = in_box.y
		var y := vol.get_column_top(x, z) + 1
		var th := h if h > 0 else R.i(56, 90)
		if y + th + 20 >= H:
			th = H - y - 22
		if th < 24:
			return
		match kind:
			"oak":
				vol.fill_taper(Vector3(x, y - 2, z), Vector3(x + R.i(-3, 3), y + th * 0.7, z + R.i(-3, 3)), 4.5, 2.5, ids(&"trunk"), salt % 97)
				for k in R.i(4, 6):
					var c := Vector3(x + R.i(-14, 14), y + th * 0.75 + R.i(-6, 10), z + R.i(-14, 14))
					blob(c, Vector3(R.i(10, 15), R.i(8, 11), R.i(10, 15)), &"leaf", 0.4, true)
			"pine":
				vol.fill_taper(Vector3(x, y - 2, z), Vector3(x, y + th, z), 3.5, 1.5, ids(&"pinebark"), salt % 97)
				var lv := 4
				for k in lv:
					var by := y + th * 0.3 + k * th * 0.17
					vol.fill_cone(Vector3(x, by, z), th * 0.3, 16.0 - k * 3.0, 1.0, ids(&"pine"), 0.3, salt % 89, true)
			"dead", "char":
				var g := &"deadwood" if kind == "dead" else &"char"
				var lean := Vector3(R.i(-6, 6), 0, R.i(-6, 6))
				var top := Vector3(x, y + th * 0.75, z) + lean
				vol.fill_taper(Vector3(x, y - 2, z), top, 4.0, 1.4, ids(g), salt % 97)
				for k in R.i(3, 5):
					var t := 0.35 + 0.15 * k
					var a := Vector3(x, y - 2, z).lerp(top, t)
					var ang := R.f() * TAU
					var ln := th * (0.35 - 0.05 * k)
					var e := a + Vector3(cos(ang) * ln, ln * (0.4 + R.f() * 0.5), sin(ang) * ln)
					vol.fill_taper(a, e, 1.8 - 0.2 * k, 0.6, ids(g), salt % 97)
					var e2 := e + Vector3(cos(ang + 0.9) * ln * 0.4, ln * 0.35, sin(ang + 0.9) * ln * 0.4)
					vol.fill_taper(e.lerp(a, 0.3), e2, 0.9, 0.5, ids(g), salt % 97)

	## Where a tree meant for (x, z) stands so that its crown stays within the piece (cut off flat at the edge it was no tree);
	## (-1, 0) where the ground there is not the same.
	func _whole_tree(x: int, z: int, kind: String) -> Vector2i:
		var wide := 30 if kind == "oak" else 17
		var ix := clampi(x, mini(wide, W / 2), maxi(W - 1 - wide, W / 2))
		var iz := clampi(z, mini(wide, Dz / 2), maxi(Dz - 1 - wide, Dz / 2))
		if (ix != x or iz != z) and (in_keep(ix, iz, 10) or vol.get_column_top(ix, iz) > maxi(vol.get_column_top(x, z), G - 1) + 6):
			return Vector2i(-1, 0)
		return Vector2i(ix, iz)

	func trees(x0: int, z0: int, x1: int, z1: int) -> void:
		var tr: Array = fam.get("trees", [0, 1])
		for i in R.i(int(tr[0]), int(tr[1])):
			tree(R.i(x0, x1), R.i(z0, z1), String(fam.get("tree", "")))

	## A skull on the ground (or on a stake top): bone with dark sockets, facing +z.
	func skull(x: int, y: int, z: int, sz := 3) -> void:
		box(Vector3i(x - sz / 2, y, z - sz / 2), Vector3i(x + sz / 2 - 1, y + sz - 1, z + sz / 2 - 1), &"bone")
		var dk: int = pal.groups[&"dark"][0]
		vol.set_voxel(x - 1, y + sz / 2, z + sz / 2 - 1, dk)
		vol.set_voxel(x + maxi(sz / 2 - 2, 0), y + sz / 2, z + sz / 2 - 1, dk)

	## A scatter of bones: long bones, ribs and the odd skull.
	func bones(n: int, x0: int, z0: int, x1: int, z1: int) -> void:
		for i in n:
			var x := R.i(x0, x1)
			var z := R.i(z0, z1)
			if in_keep(x, z, 3):
				continue
			var y := vol.get_column_top(x, z) + 1
			if y <= 0 or y >= H - 6:
				continue
			match R.i(0, 3):
				0:
					skull(x, y, z, 3)
				1, 2:
					var len := R.i(5, 10)
					var along := R.chance(0.5)
					for k in len:
						vol.set_voxel(x + (k if along else 0), y, z + (0 if along else k), pal.pick(&"bone", x + k, y, z))
					vol.set_voxel(x, y + 1, z, pal.pick(&"bone", x, y, z))
				_:
					for k in 5:
						var a := PI * k / 4.0
						vol.set_voxel(x + int(cos(a) * 4), y + int(sin(a) * 3), z, pal.pick(&"bone", x, y, z))

	## An iron brazier with an ember bowl.
	func brazier(x: int, y: int, z: int) -> void:
		for d: Vector2i in [Vector2i(-2, -2), Vector2i(2, -2), Vector2i(0, 2)]:
			vol.fill_column(x + d.x, z + d.y, y, y + 8, pal.pick(&"iron", x, y, z))
		box(Vector3i(x - 4, y + 9, z - 4), Vector3i(x + 3, y + 11, z + 3), &"iron")
		box(Vector3i(x - 3, y + 12, z - 3), Vector3i(x + 2, y + 12, z + 2), &"ember")
		anchors.braziers.append(Vector3(x, y + 14, z))

	## A wall torch: an iron bracket and a lamp, on the face at z (looking +z).
	func torch(x: int, y: int, z: int) -> void:
		vol.set_voxel(x, y, z, pal.pick(&"iron", x, y, z))
		vol.set_voxel(x, y + 1, z + 1, pal.pick(&"iron", x, y, z))
		vol.set_voxel(x, y + 2, z + 1, pal.pick(&"wood", x, y, z))
		vol.set_voxel(x, y + 3, z + 1, pal.groups[&"lamp"][0])
		anchors.torches.append(Vector3(x, y + 4, z + 1))

	func result() -> Dictionary:
		var hill := take_hill()
		var hc := HashingContext.new()
		hc.start(HashingContext.HASH_SHA256)
		hc.update(vol.get_data())
		return {
			volume = vol, pal = pal, size = Vector3i(W, H, Dz), ground_y = G, door_pos = door_pos,
			facing = Vector3i(0, 0, 1), rot = 0, trigger_box = {lo = trig_lo, hi = trig_hi}, anchors = anchors,
			voxel_hash = hc.finish().hex_encode().substr(0, 16), entrance_id = eid, style = String(rec.style),
			mood = String(rec.get("mood", "plain")), tier = tier, wear = wear, family = family, culture = culture,
			look = look, hill = hill, arch = arch_kind, way_w = 2 * hw, way_h = wh, size_band = String(plan.get("size", "")), marks = mark_count, scale = s,
		}

	# ---------------------------------------------------------------- the hill, as the land's own ground (look 2)

	const CELL := 4                              # OwnGround.CELL in voxels
	const SHELL := 6                             # so much earth stays round what is cut into it: the walls one sees from within
	var earth := PackedInt32Array()              # by column: how high the hill (hcol) stands over the ground
	var bare_hill := PackedByteArray()           # the voxels as they were before anything was built into it

	## The hill is heaped up; what follows is cut into it or stands on it.
	func hill_done() -> void:
		if not earth.is_empty():
			bare_hill = vol.get_data()

	## Is it the bare turf of the hill? (No moss or tufts of the piece's own there: the land's grass comes up on it.)
	func on_hill(x: int, y: int, z: int) -> bool:
		return not earth.is_empty() and earth[z * W + x] > 0 and y == G + earth[z * W + x] - 1

	## Takes the hill out of the voxels and hands it on as heights, a cell each: {nx, nz, x0, z0 (columns from the piece's middle), level,
	## hollow (voxels over the ground, NAN where there is none), open (1: cut from above)}. What is built into it stays, and round what is
	## cut a shell of its earth. What stood on it goes a little into the ground.
	func take_hill() -> Dictionary:
		if bare_hill.is_empty():
			return {}
		var data := vol.get_data()
		var lay := W * Dz
		var ox := cx % CELL
		var nx := (W - ox) / CELL
		var nzc := Dz / CELL
		var kind := PackedByteArray()            # by column: 1 a passage under the hill, 2 open to the sky
		kind.resize(lay)
		var deep := PackedInt32Array()           # the passage's floor and roof
		deep.resize(lay)
		var roof := PackedInt32Array()
		roof.resize(lay)
		for at in lay:
			var h := earth[at]
			if h <= 0:
				continue
			var top := G + h - 1
			var y := top
			while y >= G and data[y * lay + at] == 0:
				y -= 1
			if top - y >= mini(5, h):
				kind[at] = 2
				continue
			var above := y
			while y > 2:                         # the lowest air under it
				while y > 2 and data[y * lay + at] != 0:
					y -= 1
				if y <= 2:
					break
				above = y
				while y > 2 and data[y * lay + at] == 0:
					y -= 1
				if above - y > 12 and above >= G:
					kind[at] = 1
					deep[at] = y + 1
					roof[at] = above
					break
		var level := PackedFloat32Array()
		var hollow := PackedFloat32Array()
		var open := PackedByteArray()
		level.resize(nx * nzc)
		hollow.resize(nx * nzc)
		open.resize(nx * nzc)
		var high := PackedInt32Array()           # by cell: the highest roof of a passage in it, over the ground
		high.resize(nx * nzc)
		for b in nzc:
			for a in nx:
				var sum := 0
				var n := 0
				var cut := 0
				var low := 9999
				for dz in CELL:
					for dx in CELL:
						var at := (b * CELL + dz) * W + ox + a * CELL + dx
						if earth[at] > 0:
							sum += earth[at]
							n += 1
							cut += int(kind[at] == 2)
							if kind[at] == 1:
								low = mini(low, deep[at] - G)
								high[b * nx + a] = maxi(high[b * nx + a], roof[at] - G)
						elif vol.get_column_top(at % W, at / W) < G - 3:      # the open stair before it
							cut += 1
				var k := b * nx + a
				open[k] = 1 if cut * 2 >= CELL * CELL else 0
				level[k] = float(sum) / n if n * 2 >= CELL * CELL else NAN
				hollow[k] = float(low) if low < 9999 and open[k] == 0 else NAN
		_free_way(nx, nzc, ox, level, hollow, open, high)
		var near := PackedInt32Array()           # by column: up to where the shell of a cut beside it goes
		near.resize(lay)
		for z in Dz:
			for x in W:
				var at := z * W + x
				if kind[at] == 0:
					continue
				var up := roof[at] + SHELL if kind[at] == 1 else H
				for zz in range(maxi(z - SHELL, 0), mini(z + SHELL, Dz - 1) + 1):
					for xx in range(maxi(x - SHELL, 0), mini(x + SHELL, W - 1) + 1):
						near[zz * W + xx] = maxi(near[zz * W + xx], up)
		for z in Dz:
			for x in W:
				var at := z * W + x
				if earth[at] <= 0:
					continue
				var cell := (z / CELL) * nx + (x - ox) / CELL
				if x >= ox and (x - ox) / CELL < nx and z / CELL < nzc and open[cell] == 1:
					continue                      # no skin lies there: its lip over the way in, and what is before it, stay as they are
				var top := G + earth[at] - 1
				var stands := 0                   # what stands on it
				if top + 1 < H and data[top * lay + at] == bare_hill[top * lay + at]:
					stands = data[(top + 1) * lay + at]
				# under the skin, which is a little rounder than these steps
				var keep_to := 0
				if near[at] > 0:
					var lowest := earth[at]
					for q: Vector2i in [Vector2i(-CELL, 0), Vector2i(CELL, 0), Vector2i(0, -CELL), Vector2i(0, CELL)]:
						var to := clampi(z + q.y, 0, Dz - 1) * W + clampi(x + q.x, 0, W - 1)
						lowest = mini(lowest, earth[to] if earth[to] > 0 else lowest)
					keep_to = mini(near[at], G + (earth[at] + lowest) / 2 - 2)
				for y in range(maxi(G, keep_to), top + 1):
					if data[y * lay + at] == bare_hill[y * lay + at]:
						data[y * lay + at] = 0
				if stands != 0:
					for y in range(maxi(top - 4, G), top + 1):
						data[y * lay + at] = stands
		vol.set_data(data)
		return {nx = nx, nz = nzc, x0 = ox - cx, z0 = -(Dz / 2), level = level, hollow = hollow, open = open}

	## The skin lies over a passage only where the hill covers its roof; from the first row where it does not, the whole width of the
	## way lies open to the front, else the hill's bank would run down over the doorway.
	func _free_way(nx: int, nzc: int, ox: int, level: PackedFloat32Array, hollow: PackedFloat32Array, open: PackedByteArray, high: PackedInt32Array) -> void:
		var out := false
		for b in nzc:
			for a in nx:
				var k := b * nx + a
				var way := absi(ox + a * CELL + CELL / 2 - cx) <= hw + 4
				if not is_nan(hollow[k]):
					var over := INF
					for q: Vector2i in [Vector2i.ZERO, Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
						var i := clampi(a + q.x, 0, nx - 1)
						var j := clampi(b + q.y, 0, nzc - 1)
						over = minf(over, level[j * nx + i] if not is_nan(level[j * nx + i]) else 0.0)
					if over < high[k] + 3.0:
						open[k] = 1
				if open[k] == 1 and way:
					out = true
			if not out:
				continue
			for a in nx:
				if absi(ox + a * CELL + CELL / 2 - cx) <= hw + 4:
					open[b * nx + a] = 1
		for k in open.size():
			if open[k] == 1:
				hollow[k] = NAN

	# ---------------------------------------------------------------- the styles

	## A turf long mound, a stone-lined passage down under it, a trilithon portal, a forecourt and kerb stones.
	func mound() -> void:
		var a := rr("w", [96, 116]) / 2
		var b := rr("d", [150, 180]) / 2
		var hm := rr("h", [34, 44])
		var front := 56
		begin(2 * a + 44, desc + 12 + hm + 44, 2 * b + front + 18, desc + 12)
		slab()
		var zc := Dz - front - b
		var zf := Dz - front
		var soil := m("soil")
		var top := m("shell") if String(fam.get("ground", "grass")) in ["grass", "dgrass"] else gnd()
		var skew := R.f() * 0.3 - 0.15
		for z in range(zc - b, zf + 1):
			var t := clampf(float(z - (zc - b)) / (2.0 * b), 0.0, 1.0)
			var ae := a * (0.78 + 0.22 * t)
			var he := hm * (0.72 + 0.28 * t)
			for x in range(cx - a - 2, cx + a + 3):
				var nx := (x - cx - skew * (z - zc) * 0.2) / ae
				var nzz := float(z - zc) / b
				var r2 := pow(absf(nx), 2.4) + nzz * nzz
				if r2 < 1.0:
					var h := int(he * pow(1.0 - r2, 0.5) + (nz(x, z, 14.0) - 0.45) * 6.0)
					hcol(x, z, h, soil, top)
		hill_done()
		# the way: an open stair trench in the forecourt, a portal, a roofed passage under the mound
		var n := desc / RISE
		var z_s := zf + 14
		var z_foot := z_s - GOING * n
		var fl := G - desc
		var z_back := zc - int(b * 0.1)
		var lin := m("lining")
		for z in range(z_back - 3, z_s + 1):
			var fz := G if z > z_s else (fl if z <= z_foot else G - RISE * ((z_s - z) / GOING + 1))
			for x: int in range(cx - hw - 6, cx - hw) + range(cx + hw, cx + hw + 6):
				var yt := fz + wh - 1 if z <= z_foot else maxi(vol.get_column_top(x, z), G - 1)
				for y in range(fz - 4, yt + 1):
					vol.set_voxel(x, y, z, mason(lin, z, y, x))
		flight_down(cx - hw, cx + hw - 1, z_s, G, n, m("floor"), H - 1)
		air(Vector3i(cx - hw, fl, z_back + 1), Vector3i(cx + hw - 1, fl + wh - 1, z_foot))
		box(Vector3i(cx - hw, fl - 1, z_back + 1), Vector3i(cx + hw - 1, fl - 1, z_foot), m("floor"))
		var cap := m("cap")
		var cz := z_back - 3
		while cz <= z_foot + 2:
			var ln := R.i(8, 12)
			var id := pal.pick(cap, cz, 1, 2)
			vol.fill_box(Vector3i(cx - hw - 6, fl + wh, cz), Vector3i(cx + hw + 5, fl + wh + 5, mini(cz + ln - 1, z_foot + 2)), id)
			vol.set_voxel(cx - hw - 6, fl + wh + 5, cz, 0)
			cz += ln
		# trilithon portal at the stair foot
		var kerb := m("kerb")
		blob(Vector3(cx - hw - 5, fl + wh * 0.55, z_foot + 3), Vector3(4.5, wh * 0.6, 4), kerb, 0.15)
		blob(Vector3(cx + hw + 5, fl + wh * 0.55, z_foot + 3), Vector3(4.5, wh * 0.6, 4), kerb, 0.15)
		air(Vector3i(cx - hw, fl, z_foot - 2), Vector3i(cx + hw - 1, fl + wh - 1, z_foot + 6))
		box(Vector3i(cx - hw - 9, fl + wh, z_foot - 1), Vector3i(cx + hw + 8, fl + wh + 6, z_foot + 6), cap)
		way_end(fl, z_back)
		keep_way(z_back)
		# low drystone kerbs along the open trench
		for z in range(z_foot + 7, z_s + 1):
			for x: int in [cx - hw - 6, cx - hw - 5, cx + hw + 4, cx + hw + 5]:
				var y := vol.get_column_top(x, z) + 1
				if y <= G + 2:
					vol.fill_column(x, z, y, y + 1, mason(lin, z, y, x))
		# forecourt horns of standing stones: a crescent whose ends swing forward
		for side: int in [-1, 1]:
			for k in R.i(3, 5):
				var x := cx + side * (hw + 12 + k * 10 + R.i(-2, 2))
				var z := zf - 10 + int(k * k * 2.6) + R.i(-2, 2)
				if absi(x - cx) < hw + 10 or z >= Dz - 6 or x < 6 or x >= W - 6:
					continue
				var sh := (R.i(18, 30) - k * 3) * s
				if h01(x, z) < wear * 0.4:
					blob(Vector3(x, G, z), Vector3(sh * 0.5, 3.5, 4), kerb, 0.2)
				else:
					blob(Vector3(x, G - 4 + sh * 0.5, z), Vector3(3.5 + R.f() * 2, sh * 0.5, 3), kerb, 0.2)
		# kerb ring
		var per := int(PI * (a + b) * 2.0 / (12.0 + 6.0 * wear))
		for k in per:
			var t := TAU * k / per
			var z := zc + int(b * sin(t) * 1.03)
			var tt := clampf(float(z - (zc - b)) / (2.0 * b), 0.0, 1.0)
			var x := cx + int(a * (0.78 + 0.22 * tt) * cos(t) * 1.04)
			if (absi(x - cx) < hw + 12 and z > zc) or h01(k, 5) < wear * 0.35 or in_keep(x, z, 4):
				continue
			blob(Vector3(x, G + 1, z), Vector3(4 + R.f() * 2, 4 + R.f() * 3, 4 + R.f() * 2), kerb, 0.25)
		if tier >= 3:
			var x := cx + (hw + 30) * (1 if R.chance(0.5) else -1)
			blob(Vector3(x, G + 14 * s, Dz - 24), Vector3(5, 20 * s, 4), kerb, 0.15)
		cover_tops(0, 0, W - 1, Dz - 1, StringName(String(fam.get("cover", "moss"))), 0.35, G)
		path_strip(z_s)
		scatter(int(80 * s), 4, 4, W - 5, Dz - 5)
		if String(fam.get("tree", "")) in ["oak", "dead"]:
			blob(Vector3(cx + R.i(-a / 2, a / 2), G + hm * 0.8, zc - R.i(0, b / 2)), Vector3(8, 6, 8), &"bush", 0.45, true)
		trees(4, 4, W - 5, zc)

	## A small mausoleum (culture masonry, arch and roof) over a stair down; the way runs on under the yard.
	func crypt_house() -> void:
		var bw := rr("w", [64, 74])
		var bd := maxi(rr("d", [100, 112]), 112)
		var hwall := rr("h", [50, 58])
		var wt := 6
		var n := desc / RISE
		var roof_h := int(bw * 0.4) + 12
		begin(bw + 64, desc + 8 + hwall + roof_h + 16, bd + 76, desc + 8)
		slab()
		var walls := m("walls")
		var trim := m("trim")
		var bz1 := Dz - 44
		var bz0 := bz1 - bd + 1
		var bx0 := cx - bw / 2
		var bx1 := bx0 + bw - 1
		var wtop := G + hwall - 1
		# plinth and walls
		box(Vector3i(bx0 - 3, G - 1, bz0 - 3), Vector3i(bx1 + 3, G + 2, bz1 + 3), trim)
		wall(Vector3i(bx0, G, bz0), Vector3i(bx1, wtop, bz0 + wt - 1), walls, true, false)
		wall(Vector3i(bx0, G, bz1 - wt + 1), Vector3i(bx1, wtop, bz1), walls, true, false)
		wall(Vector3i(bx0, G, bz0), Vector3i(bx0 + wt - 1, wtop, bz1), walls, false, false)
		wall(Vector3i(bx1 - wt + 1, G, bz0), Vector3i(bx1, wtop, bz1), walls, false, false)
		for c: Vector2i in [Vector2i(bx0, bz0), Vector2i(bx1, bz0), Vector2i(bx0, bz1), Vector2i(bx1, bz1)]:
			box(Vector3i(c.x - 3, G, c.y - 3), Vector3i(c.x + 3, wtop + 3, c.y + 3), trim)
		box(Vector3i(bx0 - 2, wtop - 3, bz0 - 2), Vector3i(bx1 + 2, wtop, bz1 + 2), trim)
		air(Vector3i(bx0 + wt, G, bz0 + wt), Vector3i(bx1 - wt, wtop - 4, bz1 - wt))
		box(Vector3i(bx0 + wt, G - 1, bz0 + wt), Vector3i(bx1 - wt, G - 1, bz1 - wt), m("floor"))
		# roof: a dome, a flat parapet or a slab gable along z
		var roofg := m("roof")
		if gable == "dome_end":
			var r := bw * 0.5
			for z in range(bz0, bz1 + 1):
				for x in range(bx0, bx1 + 1):
					var dx := (x - cx) / r
					var dz := (z - (bz0 + bz1) * 0.5) / (bd * 0.5)
					var q := 1.0 - dx * dx - dz * dz * 0.6
					if q > 0:
						var hy := int(sqrt(q) * r * 0.6)
						vol.fill_column(x, z, wtop + 1, wtop + hy, pal.ppick(walls, x, wtop, z))
						vol.set_voxel(x, wtop + hy, z, pal.ppick(trim, x, wtop + hy, z))
		else:
			var pitch := 0.35 if culture == "imperial" else 0.62
			var over := 4
			for x in range(bx0 - over, bx1 + over + 1):
				var ry := wtop + 1 + int((bw * 0.5 + over - absf(x + 0.5 - cx)) * pitch)
				for z in range(bz0 - over, bz1 + over + 1):
					var seg := (z + int(VoxelVolume.hash3(x / 7, 0, salt) * 8.0)) / 8
					var id := pal.pick(roofg, seg, x / 7, 1)
					if wear > 0.4 and h01(x, z, 7) < (wear - 0.4) * 0.12:
						continue
					vol.fill_column(x, z, ry, ry + 3, id)
				# pediments
				for z: int in [bz0, bz1]:
					var lo := wtop + 1
					for y in range(lo, ry):
						for k in 3:
							var zz := z + (k if z == bz0 else -k)
							vol.set_voxel(x, y, zz, mason(walls, x, y, zz))
		# door through the front wall, the arch ring and a broken iron gate
		var dw := 2 * hw + 4
		var dh := arch_h(dw, wh + 4, arch_kind)
		arch_cut(cx, G, dw, dh, arch_kind, bz1 - wt - 2, bz1 + 4)
		arch_ring(cx, G, dw, dh, arch_kind, bz1 + 1, bz1 + 2, trim, 4)
		arch_cut(cx, G, dw, dh, arch_kind, bz1 - wt - 2, bz1 + 4)
		air(Vector3i(cx - hw, G, bz1 - wt), Vector3i(cx + hw - 1, G + 2, bz1 + 4))
		box(Vector3i(cx - hw - 2, G - 1, bz1 - wt), Vector3i(cx + hw + 1, G - 1, bz1 + 6), trim)
		for k in 5:
			var x := cx + hw + 6 + k * 3
			vol.fill_column(x, bz1 + 6 + k, G, G + dh - 10 - k * 2, pal.pick(&"iron", x, 0, 0))
		# the stair down inside, a passage under the yard to the dark
		var z_s := bz1 - wt - 8
		for z in range(z_s - GOING * n - 30, z_s + 1):
			for x: int in range(cx - hw - 4, cx - hw) + range(cx + hw, cx + hw + 4):
				for y in range(G - desc - 4, G):
					vol.set_voxel(x, y, z, mason(walls, z, y, x))
		var z_foot := flight_down(cx - hw, cx + hw - 1, z_s, G, n, m("floor"), G - 1)
		var fl := G - desc
		var z_back := z_foot - 22
		air(Vector3i(cx - hw, fl, z_back + 1), Vector3i(cx + hw - 1, fl + wh - 1, z_foot))
		box(Vector3i(cx - hw, fl - 1, z_back + 1), Vector3i(cx + hw - 1, fl - 1, z_foot), m("floor"))
		for z in range(z_foot - 3, z_s + 1):
			for x: int in [cx - hw - 3, cx + hw + 2]:
				if (z / 9) % 2 == 0 or h01(x, z) < wear * 0.5:
					continue
				vol.fill_column(x, z, G, G + 5, mason(trim, z, G, x))
		way_end(fl, z_back)
		keep_way(bz1)
		if tier >= 3:
			brazier(cx - hw - 14, G, bz1 + 10)
			brazier(cx + hw + 14, G, bz1 + 10)
		else:
			torch(cx - dw / 2 - 6, G + 30, bz1 + 1)
		# headstones in the yard
		for k in R.i(4, 9):
			var x := R.i(6, W - 7)
			var z := R.i(bz1 + 8, Dz - 6)
			if in_keep(x, z, 6) or (x > bx0 - 8 and x < bx1 + 8 and z < bz1 + 10):
				continue
			var hh := R.i(8, 14)
			box(Vector3i(x - 3, G - 2, z), Vector3i(x + 3, G + hh, z + 1), trim if h01(x, z) < 0.5 else walls)
			if h01(z, x) < wear:
				air(Vector3i(x, G + hh - 3, z), Vector3i(x + 3, G + hh, z + 1))
		cover_tops(0, 0, W - 1, Dz - 1, StringName(String(fam.get("cover", "moss"))), 0.25, G)
		path_strip(bz1 + 3)
		scatter(int(50 * s), 4, 4, W - 5, Dz - 5)
		trees(4, 4, W - 5, bz0 - 4)

	## A rock outcrop of piled blobs with a ragged dark mouth; the floor steps down in natural ledges.
	## `heart`: another stuff round the way's depth (an ice cave's blue behind its white lip).
	func outcrop(heart: StringName = &"") -> void:
		var a := rr("w", [96, 120]) / 2
		var b := rr("d", [90, 110]) / 2
		var hm := rr("h", [56, 72])
		begin(2 * a + 44, desc + 10 + hm + 70, 2 * b + 70, desc + 10)
		slab()
		var rock := m("rock")
		var rock2 := m("rock2")
		var zc := Dz - 56 - b
		if rec.has("bank"):
			_bank_behind(zc + b / 4, hm * float(rec["bank"]))
		blob(Vector3(cx + R.i(-6, 6), G + hm * 0.3, zc), Vector3(a, hm * 0.8, b), rock, 0.35)
		for k in R.i(4, 6):
			var c := Vector3(cx + R.i(-a * 7 / 10, a * 7 / 10), G + R.i(0, hm * 6 / 10), zc + R.i(-b * 6 / 10, b / 2))
			blob(c, Vector3(a * (0.35 + R.f() * 0.25), hm * (0.3 + R.f() * 0.3), b * (0.3 + R.f() * 0.3)), rock if k % 2 == 0 else rock2, 0.4)
		for side: int in [-1, 1]:
			blob(Vector3(cx + side * (hw + 16 + R.i(0, 8)), G + 12, zc + b * 0.85), Vector3(16, 24 * s, 14), rock, 0.4)
		blob(Vector3(cx, G + wh + 12, zc + b * 0.8), Vector3(hw + 20, 16, 14), rock, 0.45)
		for k in R.i(6, 10):
			var bx := cx + R.i(-a * 3 / 4, a * 3 / 4)
			var bz := zc + R.i(-b / 2, b / 2)
			var by := vol.get_column_top(bx, bz)
			if by > G + 10:
				blob(Vector3(bx, by - 2, bz), Vector3(R.i(7, 14), R.i(6, 12), R.i(7, 14)), rock, 0.5)
		# the mouth
		var n := desc / RISE
		var going := 10
		var z_m := zc + b + 14
		var z_s := zc + int(b * 0.5)
		var z_back := zc - int(b * 0.35)
		var z_foot := z_s - going * n
		if heart != &"":
			for hz in range(z_back, z_s + int(b * 0.2), 6):
				var hy := G if hz > z_s else (G - desc if hz <= z_foot else G - RISE * ((z_s - hz) / going + 1))
				blob(Vector3(cx, hy + wh * 0.5, hz), Vector3(hw + 15, wh * 0.62 + 9, 9), heart, 0.55)
		var z := z_back
		while z <= z_m:
			var fz := G if z > z_s else (G - desc if z <= z_foot else G - RISE * ((z_s - z) / going + 1))
			blob_air(Vector3(cx + R.i(-3, 3), fz + wh * 0.5, z), Vector3(hw + 6 + R.f() * 5, wh * 0.62, 8), 0.35)
			z += 4
		var floor := m("floor")
		for zz in range(z_back, z_m + 8):
			var fz := G if zz > z_s else (G - desc if zz <= z_foot else G - RISE * ((z_s - zz) / going + 1))
			for x in range(cx - hw - 14, cx + hw + 14):
				for y in range(fz - 6, fz):
					if vol.get_voxel(x, y, zz) == 0:
						vol.set_voxel(x, y, zz, pal.ppick(floor if absi(x - cx) < hw + 4 else rock, x, y, zz))
			air(Vector3i(cx - hw, fz, zz), Vector3i(cx + hw - 1, fz + wh - 1, zz))
		way_end(G - desc, z_back)
		keep_way(z_back)
		for k in R.i(5, 9):
			var x := R.i(6, W - 7)
			var zz := R.i(zc + b - 10, Dz - 8)
			if not in_keep(x, zz, 8):
				blob(Vector3(x, G, zz), Vector3(R.i(4, 9), R.i(3, 7), R.i(4, 8)), rock, 0.4)
		cover_tops(0, 0, W - 1, Dz - 1, m("cover"), 0.55, G + 4)
		for k in 14:
			var x := cx + (hw + R.i(1, 6)) * (1 if k % 2 == 0 else -1)
			var y := G + wh + R.i(-4, 6)
			var zz := zc + b + R.i(-4, 8)
			if vol.get_voxel(x, y, zz) != 0 and vol.get_voxel(x, y - 1, zz) == 0:
				vol.fill_column(x, zz, y - R.i(3, 8), y - 1, pal.pick(&"fern" if m("cover") == &"moss" else rock2, x, y, zz))
		path_strip(z_m - 6, floor)
		scatter(int(70 * s), 4, 4, W - 5, Dz - 5)
		var tk := String(fam.get("tree", ""))
		if tk != "":
			tree(cx + R.i(-a / 2, a / 2), zc - R.i(0, b / 2), tk, R.i(50, 70))

	## The slope a rock looks out of: earth and turf rising from the piece's edges to `high` round (cx, behind `front`), so that the
	## rock belongs to a hill and is no boulder on a lawn.
	func _bank_behind(front: int, high: float) -> void:
		var soil := StringName(String(fam.get("soil", "dirt")))
		var top := gnd()
		var mid := front * 0.42
		for z in front + 26:
			for x in W:
				var u := (x - cx) / (W * 0.5)
				var v := (z - mid) / (mid if z < mid else front + 26 - mid)
				var t := clampf((1.0 - pow(absf(u), 3.0) - pow(absf(v), 3.0)) * 1.7, 0.0, 1.0)      # broad above, so that the rock's back is in it
				if t <= 0.0:
					continue
				var h := int(high * t * (0.86 + 0.28 * nz(x, z, 22.0, 6)))
				hcol(x, z, fall(x, z, h, 34.0), soil, top)
		hill_done()

	## A timbered adit cut into a hillside, an open cutting, a spoil heap, a rail and a tipped cart.
	func adit() -> void:
		var hm := rr("h", [56, 72])
		var back := 72 if look >= 2 else 0               # its hill runs out into the ground behind, and is no oven in a meadow
		begin(rr("w", [130, 150]) + back, 10 + hm + 70, rr("d", [172, 190]) + back, 10)
		slab()
		var hill := m("hill")
		var rock := m("rock")
		var top := gnd()
		var z_face := Dz - 74
		var slope := 1.2 + R.f() * 0.4 - (0.35 if look >= 2 else 0.0)
		for z in range(0, Dz):
			for x in W:
				var zf := z_face + int(16.0 * (1.0 - pow((x - cx) / (W * 0.5), 2.0))) + int((nz(x, 0, 22.0, 3) - 0.5) * 18.0)
				if z >= zf:
					continue
				var t := clampf((zf - z) * slope / hm, 0.0, 1.0)
				var sx := 1.0 - 0.75 * pow(absf(x - cx) / (W * 0.5), 2.2)
				var hh := hm * sx * (0.8 + 0.4 * nz(x, z, 26.0)) * (t * t * (3.0 - 2.0 * t) * 0.6 + t * 0.4)
				var h := int(hh + (nz(x, z, 9.0, 1) - 0.5) * 8.0 * t)
				hcol(x, z, fall(x, z, h, 34.0 + back), hill, top)
		hill_done()
		for k in R.i(5, 8):
			var x := R.i(8, W - 8)
			if absi(x - cx) < hw + 14:
				continue
			var zf := z_face + int(16.0 * (1.0 - pow((x - cx) / (W * 0.5), 2.0)))
			var high := G + R.i(10, hm / 2)
			var bz := zf - R.i(8, 20)
			var br := Vector3(R.i(8, 14), R.i(7, 12), R.i(7, 12))
			var under := vol.get_column_top(x, bz)           # bedded in the hill as it lies there, down to its lowest side: none hangs in the air
			for q: Vector2i in [Vector2i(int(br.x * 0.7), 0), Vector2i(-int(br.x * 0.7), 0), Vector2i(0, int(br.z * 0.7))]:
				under = mini(under, vol.get_column_top(clampi(x + q.x, 0, W - 1), clampi(bz + q.y, 0, Dz - 1)))
			blob(Vector3(x, mini(high, maxi(under, G - 1) + 2), bz), br, rock, 0.4)
		var timber := m("timber")
		var plank := m("plank")
		var zfc := z_face + 16
		var z_p := zfc - int((wh + 16) / slope) - 4
		var z_back := maxi(z_p - 50, 8)
		# cutting sides: boarded, posts every 12
		for z in range(z_p, zfc + 4):
			for x: int in range(cx - hw - 4, cx - hw) + range(cx + hw, cx + hw + 4):
				var yt := maxi(vol.get_column_top(x, z), G - 1)
				var post := posmod(z - z_p, 12) < 4
				for y in range(G - 1, yt + 1):
					vol.set_voxel(x, y, z, pal.pick(timber if post else plank, x / 4, y if post else y / 3, z))
		air(Vector3i(cx - hw, G, z_p + 1), Vector3i(cx + hw - 1, H - 1, zfc + 6))
		air(Vector3i(cx - hw, G, z_back + 1), Vector3i(cx + hw - 1, G + wh - 1, z_p))
		box(Vector3i(cx - hw, G - 1, z_back + 1), Vector3i(cx + hw - 1, G - 1, zfc + 6), m("floor"))
		# timber sets in the tunnel and the heavy portal set
		var z := z_p - 16
		while z > z_back + 6:
			for x0: int in [cx - hw - 4, cx + hw]:
				box(Vector3i(x0, G, z - 3), Vector3i(x0 + 3, G + wh + 3, z), timber)
			box(Vector3i(cx - hw - 4, G + wh, z - 3), Vector3i(cx + hw + 3, G + wh + 4, z), timber)
			box(Vector3i(cx - hw - 4, G + wh + 5, z - 15), Vector3i(cx + hw + 3, G + wh + 5, z), plank)
			z -= 16
		for x0: int in [cx - hw - 6, cx + hw]:
			box(Vector3i(x0, G - 1, z_p - 5), Vector3i(x0 + 5, G + wh + 5, z_p), timber)
		box(Vector3i(cx - hw - 10, G + wh, z_p - 5), Vector3i(cx + hw + 9, G + wh + 6, z_p), timber)
		box(Vector3i(cx - hw - 12, G + wh + 7, z_p - 2), Vector3i(cx + hw + 11, G + wh + 20, z_p - 1), plank)
		box(Vector3i(cx - 8, G + wh + 9, z_p), Vector3i(cx + 7, G + wh + 15, z_p), &"plank")
		for k in 5:
			vol.set_voxel(cx - 6 + k * 3, G + wh + 12, z_p + 1, pal.groups[&"dark"][0])
		vol.set_voxel(cx + hw - 3, G + wh - 1, z_p + 1, pal.pick(&"rope", 0, 0, 0))
		vol.set_voxel(cx + hw - 3, G + wh - 2, z_p + 1, pal.groups[&"lamp"][0])
		anchors.lamps.append(Vector3(cx + hw - 3, G + wh - 3, z_p + 1))
		way_end(G, z_back)
		keep_way(z_back)
		# the rail out onto the yard and a spoil heap to one side
		var side := 1 if R.chance(0.5) else -1
		var metal := m("metal")
		for zz in range(z_back + 4, Dz - 4):
			var off := 0
			if zz > zfc + 16:
				off = side * int(pow(zz - (zfc + 16), 2.0) / 70.0)
			if absi(off) > hw + 30:
				break
			if posmod(zz, 8) < 3:
				for x in range(cx + off - 9, cx + off + 9):
					vol.set_voxel(x, G - 1, zz, pal.pick(timber, x / 4, 0, zz / 8))
			vol.set_voxel(cx + off - 6, G - 1, zz, pal.pick(metal, 0, 0, zz))
			vol.set_voxel(cx + off + 5, G - 1, zz, pal.pick(metal, 0, 0, zz))
		var sx := cx + side * (hw + 48)
		if look >= 2:
			# (whole on the piece's own ground: what runs over its edge is cut off straight)
			var wide := minf(24.0 * s, (W * 0.5 - hw - 14.0) * 0.46)
			var out := W * 0.5 - wide * 1.25 - 5.0
			heap(Vector3(cx + side * out, G, Dz - wide * 1.25 - 14.0), wide, wide * 0.95, m("spoil"), rock)
			heap(Vector3(cx + side * (out + wide * 0.35), G, Dz - wide * 2.5 - 18.0), wide * 0.7, wide * 0.5, rock, m("spoil"))
		else:
			vol.fill_cone(Vector3(sx, G - 2, zfc + 34), 26.0 * s, 34.0 * s, 4.0, ids(m("spoil")), 0.3, salt % 83)
			vol.fill_cone(Vector3(sx + side * 10, G - 2, zfc + 20), 18.0 * s, 24.0, 3.0, ids(rock), 0.3, salt % 79)
		# a tipped cart by the heap
		var kx := cx + side * (hw + 16)
		var kz := Dz - 30
		box(Vector3i(kx - 6, G, kz - 9), Vector3i(kx + 6, G + 9, kz + 9), plank)
		air(Vector3i(kx - 4, G + 2, kz - 7), Vector3i(kx + 4, G + 9, kz + 7))
		box(Vector3i(kx - 6, G + 9, kz - 9), Vector3i(kx + 6, G + 9, kz + 9), metal)
		if look >= 2:                                    # (an open tub with its last load, no crate under a lid)
			air(Vector3i(kx - 4, G + 9, kz - 7), Vector3i(kx + 4, G + 9, kz + 7))
			for k in 7:
				blob(Vector3(kx + (R.f() - 0.5) * 4.0, G + 5, kz + (k - 3) * 1.6), Vector3(2.4, 2.0 + R.f() * 2.0, 2.0), m("spoil"), 0.3)
		blob(Vector3(kx + side * 10, G, kz), Vector3(7, 3, 8), m("spoil"), 0.4)
		# a lantern post on the other side
		var lx := cx - side * (hw + 10)
		var lz := zfc + 10
		box(Vector3i(lx - 1, G, lz - 1), Vector3i(lx + 1, G + 40, lz + 1), timber)
		box(Vector3i(lx, G + 38, lz - 1), Vector3i(lx + side * 8, G + 39, lz), timber)
		vol.set_voxel(lx + side * 7, G + 35, lz, pal.groups[&"lamp"][0])
		vol.fill_column(lx + side * 7, lz, G + 36, G + 37, pal.pick(&"rope", 0, 0, 0))
		anchors.lamps.append(Vector3(lx + side * 7, G + 35, lz))
		cover_tops(0, 0, W - 1, z_face, StringName(String(fam.get("cover", "moss"))), 0.15, G + 8)
		path_strip(z_p, m("floor"))
		scatter(int(90 * s), 4, 4, W - 5, Dz - 5)
		trees(4, 4, W - 5, z_face - 30)

	## Broken walls of a small keep round an open stairwell going down.
	func ruin_stair() -> void:
		var rw := rr("w", [96, 112])
		var rd := maxi(rr("d", [104, 118]), 104)
		var hmax := rr("h", [40, 64])
		var wt := 8
		var n := desc / RISE
		begin(rw + 56, desc + 8 + hmax + 70, rd + 64, desc + 8)
		slab()
		var walls := m("walls")
		var trim := m("trim")
		var bz1 := Dz - 42
		var bz0 := bz1 - rd + 1
		var bx0 := cx - rw / 2
		var bx1 := bx0 + rw - 1
		# floor
		var fl := m("floor")
		for z in range(bz0, bz1 + 1):
			for x in range(bx0, bx1 + 1):
				vol.set_voxel(x, G - 1, z, pal.ppick(fl, x, 0, z) if h01(x, z, 2) > 0.1 + wear * 0.2 else pal.pick(gnd(), x, 0, z))
		var tower_c := Vector2i(bx0 if R.chance(0.5) else bx1, bz0)
		# walls with ragged tops; a gap in the front for the way
		var segs := [[Vector2i(bx0, bz0), Vector2i(bx1, bz0 + wt - 1), true], [Vector2i(bx0, bz1 - wt + 1), Vector2i(bx1, bz1), true],
			[Vector2i(bx0, bz0), Vector2i(bx0 + wt - 1, bz1), false], [Vector2i(bx1 - wt + 1, bz0), Vector2i(bx1, bz1), false]]
		for si in segs.size():
			var sg: Array = segs[si]
			var lo: Vector2i = sg[0]
			var hi: Vector2i = sg[1]
			var ax: bool = sg[2]
			for z in range(lo.y, hi.y + 1):
				for x in range(lo.x, hi.x + 1):
					var a := x if ax else z
					var f := nz(a, si * 50, 14.0, si)
					var th := int(hmax * clampf(0.15 + 1.1 * (f - 0.3) * (1.2 - wear * 0.6), 0.05, 1.0))
					th = (th / course) * course + (course if h01(a, si) < 0.3 else 0)
					if si == 1:
						th = mini(th, int(hmax * 0.45))
						if absi(x - cx) < hw + 8:
							continue
					if Vector2i(x, z).distance_to(tower_c) < 22:
						th = hmax + 18
					for y in range(G - 2, G + th):
						vol.set_voxel(x, y, z, mason(walls, a, y, z if ax else x))
		# windows in the tall parts
		for k in 4:
			var x := bx0 + 14 + k * (rw - 28) / 3
			arch_cut(x, G + 22, 8, 16, arch_kind if arch_kind != "lintel" else "round", bz0 - 1, bz0 + wt)
		arch_cut(tower_c.x + (8 if tower_c.x == bx0 else -8), G + hmax - 6, 6, 14, "lintel", bz0 - 1, bz0 + wt)
		# the stairwell
		var z_s := bz1 - wt - 14
		for z in range(z_s - GOING * n - 24, z_s + 1):
			for x: int in range(cx - hw - 4, cx - hw) + range(cx + hw, cx + hw + 4):
				for y in range(G - desc - 4, G):
					vol.set_voxel(x, y, z, mason(walls, z, y, x))
		var z_foot := flight_down(cx - hw, cx + hw - 1, z_s, G, n, trim, G - 1)
		var flo := G - desc
		var z_back := z_foot - 20
		air(Vector3i(cx - hw, flo, z_back + 1), Vector3i(cx + hw - 1, flo + wh - 1, z_foot))
		box(Vector3i(cx - hw, flo - 1, z_back + 1), Vector3i(cx + hw - 1, flo - 1, z_foot), fl)
		box(Vector3i(cx - hw - 4, flo + wh, z_foot - 3), Vector3i(cx + hw + 3, flo + wh + 2, z_foot), trim)
		for z in range(z_foot - 2, z_s + 1):
			for x: int in range(cx - hw - 4, cx - hw - 1) + range(cx + hw + 1, cx + hw + 4):
				if h01(x, z, 9) < 0.25 + wear * 0.4:
					continue
				vol.fill_column(x, z, G, G + 5 - int(h01(z, x) * 4.0 * wear), mason(walls, z, G, x))
		way_end(flo, z_back)
		keep_way(bz0)
		# rubble, fallen blocks, ivy
		var deb := m("debris")
		for k in R.i(6, 11):
			var x := R.i(bx0 - 14, bx1 + 14)
			var z := R.i(bz0 - 6, Dz - 8)
			if not in_keep(x, z, 6):
				blob(Vector3(x, G - 1, z), Vector3(R.i(6, 13), R.i(3, 7), R.i(6, 12)), deb, 0.45)
		for k in R.i(3, 6):
			var x := R.i(4, W - 14)
			var z := R.i(bz1 + 6, Dz - 8)
			if not in_keep(x, z, 10):
				wall(Vector3i(x, G - 1, z), Vector3i(x + R.i(6, 12), G + R.i(3, 6), z + R.i(4, 8)), walls, true)
		var ivy := m("ivy")
		for k in R.i(3, 6) + int(wear * 6):
			var x := R.i(bx0 + 4, bx1 - 4)
			if absi(x - cx) < hw + 10:
				continue
			var hh := R.i(14, 40)
			for xx in range(x - R.i(4, 9), x + R.i(4, 9)):
				for y in range(G, G + hh):
					if vol.get_voxel(xx, y, bz1) != 0 and h01(xx, y, 5) < 0.55 * (1.0 - float(y - G) / hh):
						vol.set_voxel(xx, y, bz1 + 1, pal.ppick(ivy, xx, y, bz1))
		cover_tops(0, 0, W - 1, Dz - 1, StringName(String(fam.get("cover", "moss"))), 0.3, G)
		path_strip(bz1 - 2)
		scatter(int(70 * s), 4, 4, W - 5, Dz - 5)
		if tier >= 3:
			tree(bx0 + 16 if tower_c.x == bx1 else bx1 - 16, bz0 + 18, String(fam.get("tree", "")), R.i(50, 70))
		trees(4, 4, W - 5, bz0 - 6)

	## A temple front half sunk in a court: broad steps down, colonnades, a portico, a great door, the body buried.
	func wide_steps() -> void:
		var cw := rr("w", [176, 200])
		var cd := rr("d", [190, 210])
		var hc := rr("h", [70, 86])
		var n := desc / RISE
		begin(cw + 24, desc + 10 + hc + 40, cd + 20, desc + 10)
		slab()
		var walls := m("walls")
		var trim := m("trim")
		var colg := m("columns")
		var fl := m("floor")
		var flo := G - desc
		var x0 := cx - cw / 2 + 8
		var x1 := cx + cw / 2 - 8
		var zr := Dz - 22
		var z_cf := zr - GOING * n
		var court := int(cd * 0.26)
		var z_t := z_cf - court
		var z_back := z_t - 44
		# body: a masonry block, mostly buried under a soil hump
		vol.fill_box(Vector3i(x0, flo - 2, 8), Vector3i(x1, G + 26, z_t), pal.pick(walls, 1, 2, 3))
		for z in range(8, z_t - 8):
			for x in range(x0 - 10, x1 + 11):
				var h := int(30.0 * clampf((z_t - 8 - z) / 30.0, 0.0, 1.0) * clampf(1.0 - pow((x - cx) / (cw * 0.55), 4.0), 0.0, 1.0) + nz(x, z, 12.0) * 8.0)
				hcol(x, z, fall(x, z, h, 20.0), StringName(String(fam.get("soil", "dirt"))), gnd())
		hill_done()
		# the court and the broad steps
		air(Vector3i(x0, flo, z_t + 1), Vector3i(x1, H - 1, zr))
		box(Vector3i(x0, flo - 1, z_t + 1), Vector3i(x1, flo - 1, z_cf), fl)
		for z in range(z_t + 1, z_cf + 1):
			for x in range(x0, x1 + 1):
				if h01(x, z, 4) < 0.08 + wear * 0.15:
					vol.set_voxel(x, flo - 1, z, pal.pick(gnd(), x, 0, z))
		flight_down(x0, x1, zr, G, n, trim, H - 1)
		for side: int in [-1, 1]:
			var xa := x0 - 8 if side < 0 else x1 + 1
			wall(Vector3i(xa, flo - 2, z_t - 2), Vector3i(xa + 7, G + 2, zr + 2), walls, false)
			box(Vector3i(xa - 1, G + 3, z_t - 2), Vector3i(xa + 8, G + 5, zr + 2), trim)
		# the façade with its great door, a portico and its pediment
		var fz0 := z_t - 9
		var cwid := hw + 44
		wall(Vector3i(maxi(x0, cx - cwid), flo - 2, fz0), Vector3i(mini(x1, cx + cwid), flo + hc + 10, z_t), walls, true, false)
		var wing := flo + int(hc * 0.55)
		wall(Vector3i(x0, flo - 2, fz0), Vector3i(x1, wing, z_t), walls, true, false)
		box(Vector3i(x0, wing + 1, fz0 - 1), Vector3i(x1, wing + 3, z_t + 2), trim)
		box(Vector3i(maxi(x0, cx - cwid) - 2, flo + hc + 11, fz0 - 1), Vector3i(mini(x1, cx + cwid) + 2, flo + hc + 14, z_t + 3), trim)
		for x in range(maxi(x0, cx - cwid), mini(x1, cx + cwid) + 1, 8):
			box(Vector3i(x, wing + 4, z_t + 1), Vector3i(x + 3, flo + hc + 10, z_t + 2), trim)
		var dw := int(2 * hw + 8)
		var dh := arch_h(dw, wh + 10, arch_kind)
		arch_cut(cx, flo, dw, dh, arch_kind, fz0 - 2, z_t)
		arch_ring(cx, flo, dw, dh, arch_kind, z_t, z_t + 1, trim, 6)
		arch_cut(cx, flo, dw, dh, arch_kind, fz0 - 2, z_t + 2)
		air(Vector3i(cx - hw, flo, z_back + 1), Vector3i(cx + hw - 1, flo + wh - 1, fz0))
		box(Vector3i(cx - hw, flo - 1, z_back + 1), Vector3i(cx + hw - 1, flo - 1, z_t), fl)
		var cr := int(5 * s) + 1
		var zp := z_t + 16
		var ncol := 3
		var spacing := (cw / 2 - hw - 30) / ncol
		var ctop := flo + hc
		for side: int in [-1, 1]:
			for k in ncol:
				var x := cx + side * (hw + 12 + k * spacing)
				var broken := h01(x, k) < wear * 0.5 and k > 0
				column(x, flo, zp, cr, int(hc * (0.35 + 0.4 * h01(k, x))) if broken else hc, colg)
		box(Vector3i(cx - hw - 20, ctop, zp - cr - 3), Vector3i(cx + hw + 19, ctop + 8, z_t), trim)
		for side: int in [-1, 1]:
			var xs := cx + side * (hw + 12 + (ncol - 1) * spacing)
			if h01(side + 3, 9) < 0.4 + wear * 0.5:
				box(Vector3i(mini(xs, cx + side * (hw + 12)) - cr - 2, ctop, zp - cr - 3), Vector3i(maxi(xs, cx + side * (hw + 12)) + cr + 2, ctop + 8, z_t), trim)
		var ph := int(cw * 0.18)
		for x in range(cx - hw - 22, cx + hw + 22):
			var t := int(ph * (1.0 - absf(x + 0.5 - cx) / (hw + 22)))
			if h01(x / 6, 3) < wear * 0.5 and absi(x - cx) > 10:
				t = int(t * 0.4)
			for y in range(ctop + 9, ctop + 9 + t):
				for z in range(zp - 2, zp + 2):
					vol.set_voxel(x, y, z, mason(walls, x, y, z) if y < ctop + 8 + t - 2 else pal.pick(trim, x, y, z))
		# colonnades down the court sides
		var nside := maxi(2, court / 26)
		for side: int in [-1, 1]:
			for k in nside:
				var z := z_cf - 14 - k * 26
				if z < z_t + 30:
					break
				var x := cx + side * (cw / 2 - 26)
				var broken := h01(k + 7, side) < 0.3 + wear * 0.4
				column(x, flo, z, cr, int(hc * (0.2 + 0.5 * h01(z, k))) if broken else hc, colg)
				if broken and h01(z, 5) < 0.7:
					var lx := x - side * 18
					vol.fill_taper(Vector3(lx, flo + cr, z - 12), Vector3(lx, flo + cr, z + 6), cr, cr, ids(colg), salt % 71)
		way_end(flo, z_back)
		keep_way(z_back)
		if tier >= 3:
			brazier(cx - hw - 6, flo, z_t + 6)
			brazier(cx + hw + 5, flo, z_t + 6)
		# roots over the court rim, moss, growth
		for k in R.i(3, 7):
			var x := R.i(x0, x1)
			if absi(x - cx) < hw + 10:
				continue
			vol.fill_taper(Vector3(x, G + 4, zr + 3), Vector3(x + R.i(-6, 6), G - R.i(8, 24), zr - 1), 1.5, 0.6, ids(m("roots")), salt % 67)
		cover_tops(0, 0, W - 1, Dz - 1, StringName(String(fam.get("cover", "moss"))), 0.35, flo)
		scatter(int(40 * s), 4, zr + 2, W - 5, Dz - 3)
		scatter(int(50 * s), 4, 4, W - 5, z_t - 10)
		trees(4, 4, W - 5, z_t - 30)

	## A column: base, banded shaft (drums) and capital.
	func column(x: int, y0: int, z: int, r: int, h: int, g: StringName) -> void:
		box(Vector3i(x - r - 2, y0 - 1, z - r - 2), Vector3i(x + r + 2, y0 + 3, z + r + 2), g)
		vol.fill_taper(Vector3(x + 0.5, y0 + 3, z + 0.5), Vector3(x + 0.5, y0 + h - 5, z + 0.5), r + 0.5, r - 0.2, ids(g), salt % 61)
		if h > 50:
			box(Vector3i(x - r - 2, y0 + h - 5, z - r - 2), Vector3i(x + r + 2, y0 + h - 1, z + r + 2), g)
		else:
			for k in 10:
				vol.set_voxel(x + R.i(-r, r), y0 + h - 5 + R.i(0, 2), z + R.i(-r, r), 0)

	## A carved façade in a cliff: dressed panel, great door ajar, guardian statues, a stepped platform, braziers.
	func rock_gate() -> void:
		var hcl := rr("h", [130, 150])
		begin(rr("w", [200, 230]), 10 + 12 + hcl + 30, rr("d", [150, 170]), 10)
		slab()
		var rock := m("rock")
		var face := m("face")
		var trim := m("trim")
		var z_face := Dz - 74
		var rid: Array = pal.groups[rock]
		for z in range(0, Dz):
			for x in W:
				var zf := z_face + int(36.0 * pow((x - cx) / (W * 0.5), 2.0)) + int((nz(x, 0, 16.0) - 0.5) * 12.0)
				var h := fall(x, z, int(minf((zf - z) * 4.0, hcl * (0.8 + 0.25 * nz(x, z, 24.0, 2)))), W * 0.2)
				if h <= 0:
					continue
				var y := G
				var band := 0
				while y < G + h:
					var bh := 8 + int(VoxelVolume.hash3(band, x / 24, salt) * 10.0)
					vol.fill_column(x, z, y, mini(y + bh, G + h) - 1, int(rid[int(VoxelVolume.hash3(band, x / 11 + z / 13, salt + 1) * rid.size()) % rid.size()]))
					y += bh
					band += 1
				vol.set_voxel(x, G + h - 1, z, pal.ppick(rock, x, G + h, z))
		for k in R.i(6, 10):
			var x := R.i(10, W - 10)
			if absi(x - cx) < 70:
				continue
			var zf := z_face + int(36.0 * pow((x - cx) / (W * 0.5), 2.0))
			var bz := zf - R.i(4, 14)
			var cap := vol.get_column_top(x, bz - 12)
			if cap > G + 24:
				blob(Vector3(x, G + R.i(10, cap - G - 8), bz), Vector3(R.i(10, 18), R.i(10, 20), R.i(8, 14)), rock, 0.45)
		# the dressed panel
		var pw := mini(int(W * 0.62), 176)
		var ph := mini(hcl - 18, int(118 * s))
		var zp := z_face - 8
		var plat := 12
		air(Vector3i(cx - pw / 2, G, zp + 1), Vector3i(cx + pw / 2, G + ph + 12, Dz - 1))
		wall(Vector3i(cx - pw / 2, G, zp - 3), Vector3i(cx + pw / 2, G + ph, zp), face, true, false)
		box(Vector3i(cx - pw / 2 - 6, G, zp - 3), Vector3i(cx - pw / 2 - 1, G + ph + 6, zp + 2), trim)
		box(Vector3i(cx + pw / 2 + 1, G, zp - 3), Vector3i(cx + pw / 2 + 6, G + ph + 6, zp + 2), trim)
		box(Vector3i(cx - pw / 2 - 6, G + ph + 1, zp - 3), Vector3i(cx + pw / 2 + 6, G + ph + 7, zp + 2), trim)
		for x in range(cx - pw / 2, cx + pw / 2 + 1, 2):
			for y in range(G + ph - 12, G + ph - 2):
				if h01(x / 2, y / 3, 11) < 0.35 and posmod(y, 4) != 0:
					vol.set_voxel(x, y, zp, pal.groups[&"drock"][0])
		# platform and steps up
		var flo := G + plat
		box(Vector3i(cx - pw / 2 + 2, G, zp + 1), Vector3i(cx + pw / 2 - 2, flo - 1, zp + 36), m("floor"))
		var zs := zp + 36 + GOING * (plat / RISE)
		flight_up(cx - pw / 2 + 2, cx + pw / 2 - 2, zs, G, plat / RISE, trim)
		for x in range(cx - pw / 2 + 2, cx + pw / 2 - 1):
			for z in range(zp + 1, zs + 1):
				var y := vol.get_column_top(x, z)
				if h01(x, z, 6) < wear * 0.08:
					vol.set_voxel(x, y, z, pal.pick(rock, x, y, z))
		# the great door and the hall behind
		var dw := 2 * hw + 12
		var dh := arch_h(dw, mini(ph - 20, int(wh + 22)), arch_kind if arch_kind != "lintel" else "corbelled")
		var ak := arch_kind if arch_kind != "lintel" else "corbelled"
		arch_ring(cx, flo, dw, dh, ak, zp - 3, zp + 2, trim, 7)
		arch_cut(cx, flo, dw, dh, ak, zp - 24, zp + 3)
		var z_back := zp - 24 - 30
		air(Vector3i(cx - hw, flo, z_back + 1), Vector3i(cx + hw - 1, flo + wh - 1, zp))
		box(Vector3i(cx - hw - 6, flo - 1, z_back + 1), Vector3i(cx + hw + 5, flo - 1, zp), m("floor"))
		var door := m("door")
		var metal := m("metal")
		for side: int in [-1, 1]:
			var lx := cx + side * (hw + 1) if side > 0 else cx - hw - 4
			var ln := dw / 2 - 2
			for z in range(zp - 4 - ln, zp - 4):
				for y in range(flo, flo + dh - 14):
					vol.set_voxel(lx + (0 if side < 0 else 0), y, z, pal.pick(metal, 0, y, z) if posmod(y - flo, 18) < 2 else pal.pick(door, z / 4, 0, y))
					vol.set_voxel(lx + 1, y, z, pal.pick(door, z / 4, 1, y))
		# guardians either side of the door
		for side: int in [-1, 1]:
			var gx := cx + side * (dw / 2 + 22)
			statue(gx, flo, zp + 10, int(ph * 0.62), trim, side)
		way_end(flo, z_back)
		keep_way(z_back)
		brazier(cx - dw / 2 - 6, flo, zp + 24)
		brazier(cx + dw / 2 + 5, flo, zp + 24)
		cover_tops(0, 0, W - 1, z_face + 40, StringName(String(fam.get("cover", "moss"))), 0.4, G + 30)
		path_strip(zs)
		scatter(int(70 * s), 4, zs, W - 5, Dz - 5)
		scatter(int(40 * s), 4, 4, W - 5, z_face - 40)
		trees(4, 4, W - 5, z_face - 50)

	## A carved guardian: plinth, robed body, arms on a haft, a helmed and bearded head (one may have lost it).
	func statue(x: int, y0: int, z: int, h: int, g: StringName, side: int) -> void:
		box(Vector3i(x - 11, y0, z - 9), Vector3i(x + 10, y0 + 9, z + 8), g)
		var b0 := y0 + 10
		var hb := int(h * 0.62)
		vol.fill_taper(Vector3(x, b0, z), Vector3(x, b0 + hb, z), 10.0, 7.5, ids(g), salt % 59)
		box(Vector3i(x - 12, b0 + hb - 6, z - 6), Vector3i(x + 11, b0 + hb + 1, z + 5), g)
		box(Vector3i(x - 2, b0, z + 8), Vector3i(x + 1, b0 + hb + 8, z + 9), &"iron")
		box(Vector3i(x - 6, b0 + int(hb * 0.55), z + 6), Vector3i(x + 5, b0 + int(hb * 0.55) + 4, z + 10), g)
		if h01(x, z) < wear * 0.4:
			return
		var hy := b0 + hb + 2
		box(Vector3i(x - 5, hy, z - 5), Vector3i(x + 4, hy + 10, z + 4), g)
		box(Vector3i(x - 6, hy + 8, z - 6), Vector3i(x + 5, hy + 12, z + 5), g)
		vol.fill_cone(Vector3(x, hy + 13, z), 6.0, 5.0, 1.0, ids(g), 0.0, 1)
		var dk: int = pal.groups[&"drock"][0]
		vol.set_voxel(x - 2, hy + 6, z + 5, dk)
		vol.set_voxel(x + 1, hy + 6, z + 5, dk)
		box(Vector3i(x - 4, hy - 8, z + 5), Vector3i(x + 3, hy + 3, z + 6), g)

	## The base of a round tower: storeys, string courses, windows, a broken top; a stair down inside.
	func tower_base() -> void:
		var rt := rr("w", [92, 104]) / 2
		var ht := rr("h", [120, 150])
		var wt := 8
		var ri := rt - wt
		var n := 8
		var sill := 8
		begin(2 * rt + 56, 34 + ht + 20, 2 * rt + 84, 34)
		slab()
		var walls := m("walls")
		var trim := m("trim")
		var tc := Dz - 62 - rt
		var brk_a := R.f() * TAU
		var dk: int = pal.groups[&"dark"][0]
		var windows: Array = []
		for st in range(0, ht / 48 + 1):
			for k in 4:
				var ang := (k + 0.5 + R.f() * 0.3) * TAU / 4.0 + st * 0.6
				if st == 0 and absf(wrapf(ang - PI * 0.5, -PI, PI)) < 0.9:
					continue
				var big := st >= 2
				windows.append([ang, G + sill + st * 48 + (16 if st > 0 else 20), 14 if big else 18, (6.0 if big else 2.5) / rt])
		for z in range(tc - rt - 3, tc + rt + 4):
			for x in range(cx - rt - 3, cx + rt + 4):
				var d := Vector2(x + 0.5 - cx, z + 0.5 - tc).length()
				if d > rt + 3 or d < ri:
					continue
				var ang := atan2(z + 0.5 - tc, x + 0.5 - cx)
				var arc := int(ang * rt)
				if d > rt:
					var bt := G + 10 - int((d - rt) * 3.0)
					for y in range(G - 6, bt):
						vol.set_voxel(x, y, z, mason(trim, arc, y, int(d)))
					continue
				var brk := (0.5 + 0.5 * cos(ang - brk_a)) * ht * (0.25 + wear * 0.4) + h01(x, z, 1) * 8.0
				var top := G + ht - int(brk)
				for y in range(G - 6, top):
					var cut := false
					for w: Array in windows:
						if y >= int(w[1]) and y < int(w[1]) + int(w[2]) and absf(wrapf(ang - float(w[0]), -PI, PI)) < float(w[3]):
							cut = true
							break
					if cut:
						continue
					var sc := posmod(y - G - sill, 48) < 3 and y > G + 20 and d > rt - 1.5
					vol.set_voxel(x, y, z, pal.pick(trim, arc, y, 0) if sc else mason(walls, arc, y, int(d)))
				if top > G + ht - 6 and posmod(arc, 10) < 5:
					vol.fill_column(x, z, top, top + 5, mason(walls, arc, top, int(d)))
		# string courses proud of the face
		for st in range(1, ht / 48 + 1):
			var y := G + sill + st * 48
			for k in int(TAU * rt):
				var ang := k / float(rt)
				var x := cx + int(round(cos(ang) * (rt + 1)))
				var z := tc + int(round(sin(ang) * (rt + 1)))
				if vol.get_voxel(x - int(sign(cos(ang))), y, z - int(sign(sin(ang)))) != 0:
					vol.fill_column(x, z, y, y + 1, pal.pick(trim, k, y, 0))
		# interior floor, door, steps up
		for z in range(tc - ri, tc + ri + 1):
			for x in range(cx - ri, cx + ri + 1):
				if Vector2(x + 0.5 - cx, z + 0.5 - tc).length() < ri + 0.5:
					vol.fill_column(x, z, G, G + sill - 2, pal.pick(walls, 0, 0, 0))
					vol.set_voxel(x, G + sill - 1, z, pal.ppick(m("floor"), x, 0, z))
		var dw := 2 * hw + 4
		var dh := arch_h(dw, wh + 4, arch_kind)
		arch_cut(cx, G + sill, dw, dh, arch_kind, tc + ri - 2, tc + rt + 2)
		arch_ring(cx, G + sill, dw, dh, arch_kind, tc + rt - 1, tc + rt + 1, trim, 4)
		arch_cut(cx, G + sill, dw, dh, arch_kind, tc + ri - 2, tc + rt + 2)
		box(Vector3i(cx - hw - 2, G, tc + ri - 2), Vector3i(cx + hw + 1, G + sill - 1, tc + rt + 2), trim)
		flight_up(cx - hw - 4, cx + hw + 3, tc + rt + 2 + GOING * (sill / RISE), G, sill / RISE, trim)
		# the stair down inside, under a deck at its foot
		var z_s := tc + ri - 8
		var y0 := G + sill
		for z in range(tc - ri, z_s + 1):
			for x: int in range(cx - hw - 4, cx - hw) + range(cx + hw, cx + hw + 4):
				for y in range(y0 - n * RISE - 4, y0):
					vol.set_voxel(x, y, z, mason(walls, z, y, x))
		var z_foot := flight_down(cx - hw, cx + hw - 1, z_s, y0, n, trim, y0 - 1)
		var flo := y0 - n * RISE
		var z_back := maxi(z_foot - 18, tc - ri + 2)
		air(Vector3i(cx - hw, flo, z_back + 1), Vector3i(cx + hw - 1, flo + wh - 1, z_foot))
		box(Vector3i(cx - hw, flo - 1, z_back + 1), Vector3i(cx + hw - 1, flo - 1, z_foot), m("floor"))
		box(Vector3i(cx - hw - 4, flo + wh, tc - ri), Vector3i(cx + hw + 3, flo + wh + 3, z_foot + 6), m("timber"))
		for k in 3:
			var bz := tc - ri / 2 + k * ri / 2
			if h01(k, 4) < 0.5:
				box(Vector3i(cx - ri, G + sill + 56, bz), Vector3i(cx - ri + R.i(10, ri), G + sill + 59, bz + 3), m("timber"))
		way_end(flo, z_back)
		keep_way(tc)
		torch(cx - dw / 2 - 5, G + sill + 30, tc + rt + 1)
		# rubble from the fallen top, a fallen chunk, ivy
		var deb := m("debris")
		for k in R.i(6, 10):
			var ang := brk_a + R.f() * 2.4 - 1.2
			var x := cx + int(cos(ang) * (rt + R.i(6, 24)))
			var z := tc + int(sin(ang) * (rt + R.i(6, 24)))
			if not in_keep(x, z, 6):
				blob(Vector3(x, G - 1, z), Vector3(R.i(6, 12), R.i(3, 7), R.i(6, 12)), deb, 0.45)
		var fx := cx + int(cos(brk_a) * (rt + 30))
		var fz := tc + int(sin(brk_a) * (rt + 30))
		if not in_keep(fx, fz, 14) and fx > 14 and fx < W - 14 and fz > 10 and fz < Dz - 10:
			wall(Vector3i(fx - 12, G - 1, fz - 4), Vector3i(fx + 12, G + 7, fz + 4), walls, true)
		var ivy := m("ivy")
		for k in R.i(2, 5) + int(wear * 5):
			var ang := R.f() * TAU
			if absf(wrapf(ang - PI * 0.5, -PI, PI)) < 0.45:
				continue
			var hh := R.i(20, 70)
			for y in range(G, G + hh):
				for t in range(-6, 7):
					var a2 := ang + t / float(rt)
					var x := cx + int(round(cos(a2) * (rt + 1)))
					var z := tc + int(round(sin(a2) * (rt + 1)))
					if h01(x, y, z) < 0.5 * (1.0 - float(y - G) / hh) and vol.get_voxel(x, y, z) == 0:
						vol.set_voxel(x, y, z, pal.ppick(ivy, x, y, z))
		cover_tops(0, 0, W - 1, Dz - 1, StringName(String(fam.get("cover", "moss"))), 0.3, G)
		path_strip(tc + rt + 2)
		scatter(int(60 * s), 4, 4, W - 5, Dz - 5)
		trees(4, 4, W - 5, tc - rt)

	## A cobbled patch with a sunken channel stepping down to a culvert arch with a broken grille; a drain grate.
	func grate() -> void:
		var sw := rr("w", [110, 124])
		var sd := rr("d", [140, 150])
		var n := desc / RISE
		begin(sw + 34, desc + 8 + 72, sd + 24, desc + 8)
		slab()
		var street := m("street")
		var walls := m("walls")
		var trim := m("trim")
		var metal := m("metal")
		for z in range(4, Dz - 4):
			for x in range(4, W - 4):
				var e := maxf(absf(x - cx) / (sw * 0.5), absf(z - Dz * 0.5) / (sd * 0.5))
				if e < 0.92 + 0.12 * nz(x, z, 8.0):
					var sid := pal.pick(street, x / 3 + (z / 3) % 2, 0, z / 3)
					if h01(x, z, 3) < 0.05 + wear * 0.12:
						sid = pal.pick(gnd(), x, 0, z)
					vol.set_voxel(x, G - 1, z, sid if posmod(x + (z / 4) * 2, 4) != 0 and posmod(z, 4) != 0 else pal.pick(&"mortar", 0, 0, 0))
		# the channel
		var cw := hw + 3
		var z_s := Dz - 30
		var z_foot := z_s - GOING * n
		var z_back := z_foot - 26
		for z in range(z_foot - 6, z_s + 1):
			for x: int in range(cx - cw - 6, cx - cw) + range(cx + cw, cx + cw + 6):
				for y in range(G - desc - 4, G):
					vol.set_voxel(x, y, z, mason(walls, z, y, x))
				vol.set_voxel(x, G - 1, z, pal.pick(trim, z / 6, 0, x))
		flight_down(cx - cw, cx + cw - 1, z_s, G, n, trim, G - 1)
		var flo := G - desc
		for z in range(z_foot - 5, z_foot + 1):
			for x in range(cx - cw - 6, cx + cw + 6):
				for y in range(flo - 2, G + 8):
					vol.set_voxel(x, y, z, mason(walls, x, y, z))
		box(Vector3i(cx - cw - 7, G + 8, z_foot - 6), Vector3i(cx + cw + 6, G + 10, z_foot + 1), trim)
		var dw := 2 * cw + 2
		var dh := arch_h(dw, wh, "round")
		arch_ring(cx, flo, dw, dh, "round", z_foot, z_foot + 1, trim, 4)
		arch_cut(cx, flo, dw, dh, "round", z_back + 1, z_foot + 1)
		air(Vector3i(cx - hw, flo, z_back + 1), Vector3i(cx + hw - 1, flo + CLEAR_H + 2, z_foot))
		box(Vector3i(cx - cw, flo - 1, z_back + 1), Vector3i(cx + cw - 1, flo - 1, z_foot), trim)
		var water := m("water")
		for z in range(z_back + 1, z_foot + 8):
			for x in range(cx + hw, cx + cw):
				vol.set_voxel(x, flo - 1, z, pal.pick(water, x, 0, z))
		# the grille: side bars whole, the middle bent away; stubs hang from the crown
		var gz := z_foot - 3
		for x in range(cx - dw / 2 + 1, cx + dw / 2, 3):
			var t := arch_top(x + 0.5 - cx, dw, dh, "round")
			if t <= 0:
				continue
			var lo := flo
			if absi(x - cx) <= hw:
				lo = flo + CLEAR_H + 2 + int(h01(x, 7) * 4.0)
			for y in range(lo, flo + int(t)):
				vol.set_voxel(x, y, gz, pal.pick(&"rust" if h01(x, y) < 0.4 else metal, x, y, gz))
		for y in range(flo + CLEAR_H + 1, flo + int(arch_top(0.0, dw, dh, "round")), 7):
			for x in range(cx - dw / 2 + 1, cx + dw / 2):
				if arch_top(x + 0.5 - cx, dw, dh, "round") > y - flo:
					vol.set_voxel(x, y, gz, pal.pick(metal, x, y, gz))
		box(Vector3i(cx - hw - 4, flo, gz + 6), Vector3i(cx - hw + 2, flo + 1, gz + 16), &"rust")
		way_end(flo, z_back, flo + CLEAR_H + 2)
		keep_way(z_back)
		# railings along the channel
		for z in range(z_foot, z_s + 1):
			for side: int in [-1, 1]:
				var x := cx + side * (cw + 2) - (1 if side > 0 else 0)
				if posmod(z, 8) == 0:
					vol.fill_column(x, z, G, G + 14, pal.pick(metal, x, 0, z))
				if h01(z / 8, side) > wear * 0.5:
					vol.set_voxel(x, G + 14, z, pal.pick(metal, 0, 0, z))
					vol.set_voxel(x, G + 7, z, pal.pick(metal, 0, 1, z))
		# a drain grate in the cobbles to one side, a lamp post on the other
		var side := 1 if R.chance(0.5) else -1
		var gx := cx + side * (cw + 24)
		var gzz := Dz / 2 + R.i(-10, 20)
		air(Vector3i(gx - 7, G - 10, gzz - 7), Vector3i(gx + 7, G - 1, gzz + 7))
		vol.fill_box(Vector3i(gx - 7, G - 12, gzz - 7), Vector3i(gx + 7, G - 11, gzz + 7), pal.groups[&"dark"][0])
		for x in range(gx - 8, gx + 9):
			for z in range(gzz - 8, gzz + 9):
				if posmod(x - gx, 3) == 0 or posmod(z - gzz, 4) == 0 or absi(x - gx) == 8 or absi(z - gzz) == 8:
					vol.set_voxel(x, G - 1, z, pal.pick(metal if h01(x, z) > wear * 0.5 else &"rust", x, 0, z))
		var lx := cx - side * (cw + 12)
		var lz := z_s - 4
		box(Vector3i(lx - 2, G, lz - 2), Vector3i(lx + 2, G + 2, lz + 2), trim)
		vol.fill_column(lx, lz, G + 3, G + 50, pal.pick(metal, 0, 0, 0))
		box(Vector3i(lx - 2, G + 50, lz - 2), Vector3i(lx + 2, G + 50, lz + 2), metal)
		box(Vector3i(lx - 1, G + 51, lz - 1), Vector3i(lx + 1, G + 54, lz + 1), &"lamp")
		for d: Vector2i in [Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2), Vector2i(2, 2)]:
			vol.fill_column(lx + d.x, lz + d.y, G + 51, G + 54, pal.pick(metal, 0, 0, 0))
		vol.fill_cone(Vector3(lx, G + 55, lz), 4.0, 4.0, 0.5, ids(metal), 0.0, 1)
		anchors.lamps.append(Vector3(lx, G + 53, lz))
		for k in R.i(3, 7):
			var x := R.i(8, W - 9)
			var z := R.i(8, Dz - 9)
			if not in_keep(x, z, 4):
				for d in range(R.i(6, 14)):
					vol.set_voxel(x + d % 5, G - 1, z + d / 5, pal.pick(water, x, d, z))
		cover_tops(0, 0, W - 1, Dz - 1, StringName(String(fam.get("cover", "moss"))), 0.08, G)
		scatter(int(40 * s), 4, 4, W - 5, Dz - 5)

	## A ragged hole in a bank, spill heaps, a crooked stake fence with skulls, bones and junk, roots over the lip.
	## `bare`: only the hole itself, for a style that says otherwise who lives there.
	func burrow(bare := false) -> void:
		var hb := rr("h", [40, 52])
		begin(rr("w", [110, 130]), desc + 10 + hb + (110 if bare else 70), rr("d", [120, 140]), desc + 10)
		slab()
		var bank := m("bank")
		var top := gnd()
		var z_bank := Dz - 60
		for z in range(0, z_bank + 30):
			for x in W:
				var zb := z_bank + int((nz(x, 0, 18.0) - 0.5) * 20.0) + int(8.0 * (1.0 - pow((x - cx) / (W * 0.5), 2.0)))
				var t := clampf((zb - z) / 44.0, 0.0, 1.0)
				if t <= 0.0:
					continue
				var sx := 1.0 - 0.7 * pow(absf(x - cx) / (W * 0.5), 2.0)
				var h := int(hb * sx * (0.8 + 0.4 * nz(x, z, 24.0, 5)) * t * t * (3.0 - 2.0 * t) + (nz(x, z, 8.0, 1) - 0.5) * 10.0 * clampf(t * 4.0, 0.0, 1.0))
				hcol(x, z, fall(x, z, h, 30.0), bank, top)
		hill_done()
		var n := desc / RISE
		var going := 8
		var z_m := z_bank + 18
		var z_s := z_bank + 4
		var z_foot := z_s - going * n
		var z_back := z_foot - 30
		var z := z_back
		while z <= z_m:
			var fz := G if z > z_s else (G - desc if z <= z_foot else G - RISE * ((z_s - z) / going + 1))
			blob_air(Vector3(cx + R.i(-3, 3), fz + wh * 0.5, z), Vector3(hw + 5 + R.f() * 4, wh * 0.6, 8), 0.45)
			z += 4
		var floor := m("floor")
		for zz in range(z_back, z_m + 10):
			var fz := G if zz > z_s else (G - desc if zz <= z_foot else G - RISE * ((z_s - zz) / going + 1))
			for x in range(cx - hw - 12, cx + hw + 12):
				for y in range(fz - 6, fz):
					if vol.get_voxel(x, y, zz) == 0:
						vol.set_voxel(x, y, zz, pal.ppick(floor, x, y, zz))
			air(Vector3i(cx - hw, fz, zz), Vector3i(cx + hw - 1, fz + wh - 1, zz))
		way_end(G - desc, z_back)
		keep_way(z_back)
		way_rows = [z_back + 17, z_m + 10, z_s, z_foot, going]
		# roots over the lip
		var roots := m("roots")
		for k in 18:
			var x := cx + R.i(-hw - 6, hw + 6)
			var zz := z_bank + R.i(-2, 10)
			var y := G + wh + 12
			while y > G + 4 and vol.get_voxel(x, y, zz) != 0:
				y -= 1
			if vol.get_voxel(x, y + 1, zz) != 0 and y > G + CLEAR_H + 2:
				vol.fill_column(x, zz, maxi(y - R.i(3, 9), G + CLEAR_H + 2), y, pal.pick(roots, x, y, zz))
		# spill heaps
		for side: int in ([] if bare else [-1, 1]):
			vol.fill_cone(Vector3(cx + side * (hw + 28), G - 2, z_m + 10), 9.0 * s, 20.0, 3.0, ids(StringName(String(fam.get("soil", "dirt")))), 0.35, salt % 53)
		if not bare:
			_camp_before(z_m)
		bones(int(20 * s), 6, z_m - 4, W - 7, Dz - 6)
		cover_tops(0, 0, W - 1, Dz - 1, StringName(String(fam.get("cover", "moss"))), 0.1, G + 6)
		path_strip(z_m - 2, floor)
		scatter(int(60 * s), 4, 4, W - 5, Dz - 5)
		if not bare:
			trees(4, 4, W - 5, z_bank - 30)

	var way_rows: Array[int] = []              # burrow: first and last row of the way in, the stair's head and foot, a step's tread

	## The way in cut free again of what was built over it (an old tree's foot, its roots): a vault, a little ragged overhead.
	func clear_way() -> void:
		for zz in range(way_rows[0], mini(way_rows[1], Dz)):
			var fz := G if zz > way_rows[2] else (G - desc if zz <= way_rows[3] else G - RISE * ((way_rows[2] - zz) / way_rows[4] + 1))
			for x in range(cx - hw - 3, cx + hw + 3):
				var off := absf(x + 0.5 - cx) / float(hw + 3)
				var up := int(float(wh) * sqrt(maxf(1.0 - off * off, 0.0)) + h01(x / 2, 11, zz / 2) * 4.0) + 2
				if absi(x - cx) < 10:                  # where he walks he need not stoop
					up = maxi(up, CLEAR_H + 2)
				air(Vector3i(x, fz, zz), Vector3i(x, fz + up - 1, zz))

	## What goblins set up before their hole (z_m: the row of its mouth): stakes with skulls, junk, a rag on a pole.
	func _camp_before(z_m: int) -> void:
		# the stake fence with skulls
		var stake := m("stake")
		for k in 16:
			var ang := deg_to_rad(15.0 + k * 150.0 / 15.0)
			var x := cx + int(cos(ang) * 54.0 * s)
			var zz := z_m + 6 + int(sin(ang) * 30.0)
			if absi(x - cx) < hw + 8 or zz >= Dz - 3 or x < 3 or x >= W - 3:
				continue
			if h01(k, 3) < wear * 0.3:
				continue
			var y := vol.get_column_top(x, zz) + 1
			var sh := R.i(14, 26)
			var lean := R.i(-2, 2)
			for yy in range(y - 2, y + sh):
				var lx := x + lean * (yy - y) / sh
				box(Vector3i(lx, yy, zz), Vector3i(lx + 1, yy, zz + 1), stake)
			if h01(k, 9) < 0.45:
				skull(x + lean, y + sh, zz, 3)
		# junk and bones
		var junk := m("junk")
		for k in R.i(3, 6):
			var x := R.i(8, W - 9)
			var zz := R.i(z_m - 4, Dz - 8)
			if in_keep(x, zz, 6):
				continue
			var y := vol.get_column_top(x, zz) + 1
			match k % 3:
				0:
					box(Vector3i(x, y, zz), Vector3i(x + 14, y, zz + 1), junk)
					box(Vector3i(x + 5, y + 1, zz - 5), Vector3i(x + 6, y + 1, zz + 7), junk)
				1:
					for a in 24:
						var t := TAU * a / 24.0
						vol.set_voxel(x + int(cos(t) * 7.0), y + 7 + int(sin(t) * 7.0), zz, pal.pick(junk, a, 0, 0))
					vol.fill_column(x, zz, y + 6, y + 8, pal.pick(&"iron", 0, 0, 0))
				_:
					for a in 14:
						var t := TAU * a / 14.0
						if h01(a, x) < 0.3:
							continue
						vol.fill_column(x + int(cos(t) * 5.0), zz + int(sin(t) * 5.0), y, y + R.i(4, 10), pal.pick(junk, a, 1, 0))
		var pole_x := cx + (hw + 12) * (1 if R.chance(0.5) else -1)
		var pole_z := z_m + 2
		var py := vol.get_column_top(pole_x, pole_z) + 1
		box(Vector3i(pole_x, py, pole_z), Vector3i(pole_x + 1, py + 40, pole_z + 1), stake)
		for y in range(py + 22, py + 38):
			var ln := 9 - int(h01(y, 3) * 4.0 * float(py + 38 - y) / 16.0)
			for x in range(pole_x + 2, pole_x + 2 + ln):
				vol.set_voxel(x, y, pole_z, pal.pick(&"rag" if pal.groups.has(&"rag") else &"trous", x, y, 0))
		for y in range(py + 27, py + 33):
			vol.set_voxel(pole_x + 5 + (y - py - 27) / 2, y, pole_z, pal.groups[&"paint"][0])

	## A wide well-head: broken parapet, a winch, a stone causeway stepping down the flooded shaft to a dark door.
	func well_head() -> void:
		var ri := maxi(rr("w", [84, 92]) / 2, 44)
		var ph := rr("h", [14, 20])
		var wt := 7
		var ro := ri + wt
		var n := desc / RISE
		var wd := 30
		begin(2 * ro + 60, desc + wd + 76, 2 * ro + 74, desc + wd)
		slab()
		var walls := m("walls")
		var trim := m("trim")
		var wc := Dz - 50 - ro
		var bot := G - desc - 24
		var wl := G - desc - 6
		var water := m("water")
		var wid: Array = pal.groups[water]
		# ground round the well goes to mud
		for z in range(wc - ro - 14, wc + ro + 15):
			for x in range(cx - ro - 14, cx + ro + 15):
				var d := Vector2(x + 0.5 - cx, z + 0.5 - wc).length()
				if d < ro + 8 + nz(x, z, 6.0) * 10.0:
					vol.set_voxel(x, G - 1, z, pal.ppick(&"mud", x, 0, z))
		for z in range(wc - ro, wc + ro + 1):
			for x in range(cx - ro, cx + ro + 1):
				var d := Vector2(x + 0.5 - cx, z + 0.5 - wc).length()
				if d < ri:
					vol.fill_column(x, z, bot, H - 1, 0)
					vol.fill_column(x, z, bot, wl, int(wid[int(h01(x, z) * 2.5) % wid.size()]))
				elif d <= ro:
					var ang := atan2(z + 0.5 - wc, x + 0.5 - cx)
					var top := G + ph - int(h01(int(ang * 9.0), 3) * 6.0 * wear * 2.0)
					if z > wc and absi(x - cx) < hw + 3:
						top = G
					for y in range(bot, top):
						vol.set_voxel(x, y, z, mason(walls, int(ang * ro), y, int(d)))
					if top > G and top < G + ph + 1:
						vol.set_voxel(x, top - 1, z, pal.pick(trim, int(ang * ro), 0, 0))
		# the causeway
		var z_s := wc + ri
		air(Vector3i(cx - hw - 1, G - RISE * 3, wc + ri - GOING * 3), Vector3i(cx + hw, G + CLEAR_H + 8, wc + ri))
		for i in range(1, n + 1):
			var za := z_s - GOING * i + 1
			var zb := z_s - GOING * (i - 1)
			var fy := G - RISE * i
			wall(Vector3i(cx - hw - 1, bot, za), Vector3i(cx + hw, fy - 1, zb), walls, false, false)
			box(Vector3i(cx - hw - 1, fy - 1, za), Vector3i(cx + hw, fy - 1, zb), trim)
		air(Vector3i(cx - hw, G, wc + ri), Vector3i(cx + hw - 1, G + CLEAR_H + 8, wc + ro + 2))
		var z_foot := z_s - GOING * n
		var flo := G - desc
		wall(Vector3i(cx - hw - 1, bot, wc - ri), Vector3i(cx + hw, flo - 1, z_foot), walls, false, false)
		box(Vector3i(cx - hw - 1, flo - 1, wc - ri), Vector3i(cx + hw, flo - 1, z_foot), trim)
		var z_back := wc - ri - 3
		box(Vector3i(cx - hw - 10, G + ph, wc - ro - 10), Vector3i(cx + hw + 9, G + ph + 4, wc - ri - 1), trim)
		wall(Vector3i(cx - hw - 10, G - 1, wc - ro - 10), Vector3i(cx + hw + 9, G + ph - 1, wc - ro), walls, true, false)
		air(Vector3i(cx - hw, flo, z_back + 1), Vector3i(cx + hw - 1, flo + wh - 1, wc - ri + 2))
		box(Vector3i(cx - hw - 3, flo + wh, z_back - 1), Vector3i(cx + hw + 2, flo + wh + 3, wc - ri + 1), trim)
		way_end(flo, z_back)
		keep_way(z_back)
		# the winch
		var timber := m("timber")
		var px := int(ri * 0.72)
		for side: int in [-1, 1]:
			box(Vector3i(cx + side * px - 2, G + ph - 4, wc - 2), Vector3i(cx + side * px + 1, G + ph + 44, wc + 1), timber)
		if h01(1, 2) > wear * 0.6:
			box(Vector3i(cx - px - 2, G + ph + 42, wc - 2), Vector3i(cx + px + 1, G + ph + 45, wc + 1), timber)
			vol.fill_taper(Vector3(cx + hw + 4, G + ph + 38, wc), Vector3(cx + hw + 14, G + ph + 38, wc), 4.0, 4.0, ids(m("rope")), 3)
			var rx := cx + hw + 9
			vol.fill_column(rx, wc, wl + 10, G + ph + 37, pal.pick(m("rope"), 0, 0, 0))
			box(Vector3i(rx - 3, wl + 4, wc - 3), Vector3i(rx + 3, wl + 10, wc + 3), &"plank")
			air(Vector3i(rx - 2, wl + 6, wc - 2), Vector3i(rx + 2, wl + 10, wc + 2))
		else:
			box(Vector3i(cx + px + 6, G, wc + ro + 4), Vector3i(cx + px + 9, G + 3, wc + ro + 40), timber)
		anchors.drips.append(Vector3(cx, wl + 1, wc))
		var cov := StringName(String(fam.get("cover", "moss")))
		cover_tops(0, 0, W - 1, Dz - 1, cov, 0.4, G)
		for z in range(wc - ri, wc + ri):
			for x in range(cx - ri - 1, cx + ri + 2):
				var y := wl + 1 + int(h01(x, z) * 10.0)
				if vol.get_voxel(x, y, z) != 0 and h01(x, y, z) < 0.5:
					vol.set_voxel(x, y, z, pal.ppick(&"moss" if cov == &"moss" else walls, x, y, z))
		path_strip(wc + ro, &"mud")
		scatter(int(80 * s), 4, 4, W - 5, Dz - 5)
		trees(4, 4, W - 5, wc - ro)

	## A cracked basalt cone with a glowing crater and a fissure going in; ash ground, burnt trees.
	func cone() -> void:
		var rb := rr("w", [120, 140]) / 2
		var hc := rr("h", [56, 72])
		begin(2 * rb + 34, desc + 10 + hc + 40, 2 * rb + 64, desc + 10)
		slab()
		var rock := m("rock")
		var rock2 := m("rock2")
		var glow := m("glow")
		var zc := Dz - 52 - rb
		var rt := rb * 0.3
		vol.fill_cone(Vector3(cx, G - 4, zc), hc + 4.0, rb, rt, ids(rock), 0.35, salt % 47)
		for k in R.i(4, 6):
			var ang := R.f() * TAU
			var d := rb * (0.55 + R.f() * 0.3)
			blob(Vector3(cx + cos(ang) * d, G + R.i(2, 10), zc + sin(ang) * d), Vector3(R.i(9, 15), R.i(6, 11), R.i(9, 15)), rock2 if k % 2 else rock, 0.5)
		vol.fill_cone(Vector3(cx, G + hc - 20, zc), 40.0, rt * 0.4, rt * 1.4, PackedInt32Array([0]), 0.25, salt % 43)
		for z in range(zc - int(rt), zc + int(rt) + 1):
			for x in range(cx - int(rt), cx + int(rt) + 1):
				var y := vol.get_column_top(x, z)
				if y > G + hc - 30 and Vector2(x - cx, z - zc).length() < rt * 0.55:
					vol.set_voxel(x, y, z, pal.pick(glow, x, y, z))
		anchors.smoke.append(Vector3(cx, G + hc + 6, zc))
		anchors.glow.append(Vector3(cx, G + hc - 16, zc))
		# glowing cracks down the flanks
		for k in R.i(5, 8):
			var ang := R.f() * TAU
			if absf(wrapf(ang - PI * 0.5, -PI, PI)) < 0.35:
				ang += 0.8
			for st in 60:
				var t := st / 60.0
				ang += (R.f() - 0.5) * 0.05
				var y := int(G + (hc - 14) * (1.0 - t))
				var r := rb + 4.0
				while r > 2.0:
					var x := cx + int(cos(ang) * r)
					var z := zc + int(sin(ang) * r)
					if vol.get_voxel(x, y, z) != 0:
						vol.set_voxel(x, y, z, pal.pick(glow, x, y, z) if h01(st, k) < 0.7 else pal.pick(&"char", x, y, z))
						break
					r -= 1.0
		# the fissure
		var n := desc / RISE
		var going := 8
		var z_s := zc + int(rb * 0.45)
		var z_foot := z_s - going * n
		var z_back := z_foot - 26
		for z in range(z_back, zc + rb + 6):
			var fz := G if z > z_s else (G - desc if z <= z_foot else G - RISE * ((z_s - z) / going + 1))
			var j := R.i(-2, 2)
			var hwz := hw + 2 + R.i(0, 3)
			var crack_top := fz + wh + 26 + R.i(-4, 6)
			for y in range(fz, crack_top):
				var w := hwz
				if y > fz + wh:
					w = maxi(1, int(hwz * (1.0 - float(y - fz - wh) / (crack_top - fz - wh))))
				air(Vector3i(cx + j - w, y, z), Vector3i(cx + j + w - 1, y, z))
			box(Vector3i(cx - hw - 4, fz - 2, z), Vector3i(cx + hw + 3, fz - 1, z), m("floor"))
			air(Vector3i(cx - hw, fz, z), Vector3i(cx + hw - 1, fz + wh - 1, z))
		for k in 8:
			var z := z_back + 2 + k * 2
			vol.set_voxel(cx - hw + (k % 3), G - desc - 1, z, pal.pick(glow, k, 0, z))
		anchors.glow.append(Vector3(cx, G - desc + 4, z_back + 6))
		way_end(G - desc, z_back)
		keep_way(z_back)
		for k in R.i(5, 9):
			var x := R.i(6, W - 7)
			var z := R.i(6, Dz - 7)
			if not in_keep(x, z, 6):
				blob(Vector3(x, G, z), Vector3(R.i(4, 8), R.i(3, 6), R.i(4, 8)), rock, 0.45)
		path_strip(zc + rb - 10, m("floor"))
		scatter(int(30 * s), 4, 4, W - 5, Dz - 5)
		for k in R.i(1, 3):
			tree(R.i(8, W - 9), R.i(Dz - 40, Dz - 8), "char", R.i(40, 60))

	## A huge trampled hollow running down in terraces to a maw under a rock brow; fangs, bones, snapped trees.
	func maw() -> void:
		var bw := rr("w", [140, 156])
		var hr := rr("h", [66, 80])
		begin(bw + 30, desc + 12 + hr + 40, rr("d", [150, 166]) + 20, desc + 12)
		slab()
		var rock := m("rock")
		var rock2 := m("rock2")
		var floor := m("floor")
		var z_rf := int(Dz * 0.42)
		var rz := (Dz - z_rf) * 0.75
		var rx := bw * 0.42
		var zb := z_rf + rz * 0.5
		var n := desc / RISE
		var tl := maxi(10, int(rz * 1.1) / n)
		# the rock mass behind
		blob(Vector3(cx, G + hr * 0.3, z_rf - 34), Vector3(bw * 0.55, hr * 0.75, 46), rock, 0.45)
		for k in R.i(10, 15):
			var lx := cx + R.i(-bw / 2, bw / 2)
			var lz := z_rf - R.i(4, 60)
			var ly := vol.get_column_top(lx, lz)
			if ly > G:
				blob(Vector3(lx, ly - 4, lz), Vector3(R.i(12, 22), R.i(5, 9), R.i(10, 18)), rock2 if k % 3 == 0 else rock, 0.55)
		for side: int in [-1, 1]:
			blob(Vector3(cx + side * (hw + 22), G + 10, z_rf + 2), Vector3(16, 34, 14), rock, 0.5)
		blob(Vector3(cx, G + wh - desc + 18, z_rf + 6), Vector3(hw + 26, 16, 18), rock, 0.35)
		# the hollow, terraced on the way
		for z in range(z_rf - 2, Dz):
			for x in W:
				var e := pow((x - cx) / rx, 2.0) + pow((z - zb) / rz, 2.0)
				var ee := e + (nz(x, z, 10.0) - 0.5) * 0.25
				if ee >= 1.0:
					continue
				if look >= 2 and absi(x - cx) >= hw + 6 and z > Dz - 5 - int(nz(x, 7, 13.0) * 22.0):
					continue                           # its rim wanders: cut off at the piece's edge it was ruler straight
				var k := clampi((z - z_rf) / tl, 0, n)
				var dq := desc - RISE * k
				var d := dq if absi(x - cx) < hw + 6 else int(dq * clampf((1.0 - ee) * 2.2, 0.0, 1.0))
				if d <= 0:
					continue
				var ty := G - 1 - d
				vol.fill_column(x, z, ty + 1, G - 1, 0)
				vol.set_voxel(x, ty, z, pal.ppick(floor if h01(x, z) < 0.7 else StringName(String(fam.get("soil", "dirt"))), x, ty, z))
		# the maw
		var flo := G - desc
		var z_back := z_rf - 50
		var z := z_back
		while z <= z_rf + 6:
			blob_air(Vector3(cx + R.i(-4, 4), flo + wh * 0.5, z), Vector3(hw + 10 + R.f() * 6, wh * 0.66, 10), 0.4)
			z += 5
		for zz in range(z_back, z_rf + 40):
			var fz := flo if zz < z_rf else G - (desc - RISE * clampi((zz - z_rf) / tl, 0, n))
			for x in range(cx - hw - 18, cx + hw + 18):
				for y in range(fz - 8, fz):
					if vol.get_voxel(x, y, zz) == 0:
						vol.set_voxel(x, y, zz, pal.ppick(floor, x, y, zz))
			air(Vector3i(cx - hw, fz, zz), Vector3i(cx + hw - 1, fz + wh - 1, zz))
		way_end(flo, z_back)
		keep_way(z_back)
		# a great rib cage and a skull to one side, scattered bones, claw gouges
		var side := 1 if R.chance(0.5) else -1
		var bx := cx + side * (hw + 30)
		var bz := z_rf + int(rz * 0.6)
		var by := vol.get_column_top(bx, bz) + 1
		for k in 6:
			var zz := bz - 15 + k * 6
			var rr2 := 16.0 - absf(k - 2.5) * 2.0
			for a in 24:
				var t := PI * a / 23.0
				if h01(k, a) < wear * 0.25:
					continue
				vol.set_voxel(bx + int(cos(t) * rr2), by + int(sin(t) * rr2 * 0.9), zz, pal.pick(&"bone", a, k, 0))
				vol.set_voxel(bx + int(cos(t) * rr2), by + int(sin(t) * rr2 * 0.9), zz + 1, pal.pick(&"bone", a, k, 1))
		box(Vector3i(bx - 1, by, bz - 20), Vector3i(bx + 1, by + 2, bz + 18), &"bone")
		var sx := bx - side * 6
		var sz := bz + 28
		var sy := vol.get_column_top(sx, sz) + 1
		blob(Vector3(sx, sy + 5, sz - 2), Vector3(8, 6, 8), &"bone", 0.2)
		vol.fill_taper(Vector3(sx, sy + 4, sz + 2), Vector3(sx, sy + 3, sz + 14), 5.0, 3.0, ids(&"bone"), 3)
		var dk: int = pal.groups[&"dark"][0]
		for dx: int in [-4, 3]:
			box(Vector3i(sx + dx, sy + 7, sz + 2), Vector3i(sx + dx + 1, sy + 8, sz + 5), &"dark")
		for dx: int in [-3, 3]:
			vol.fill_taper(Vector3(sx + dx, sy + 3, sz + 12), Vector3(sx + dx * 2, sy - 1, sz + 18), 1.5, 0.5, ids(&"bone"), 5)
		for dx: int in [-6, 6]:
			vol.fill_taper(Vector3(sx + dx, sy + 9, sz - 4), Vector3(sx + dx * 2, sy + 16, sz - 10), 2.0, 0.6, ids(&"bone"), 7)
		bones(int(55 * s), 6, z_rf, W - 7, Dz - 6)
		for k in 3:
			var gx := cx + side * -1 * (hw + 14) + k * 4
			for t in 30:
				var gz := z_rf + 30 + t
				var gy := vol.get_column_top(gx + t / 6, gz)
				if gy > 0:
					vol.set_voxel(gx + t / 6, gy, gz, dk)
		# snapped trees and a fallen log at the rim
		var wood := m("wood")
		for k in R.i(2, 4):
			var ang := R.f() * PI
			var x := cx + int(cos(ang) * (rx + 6))
			var zz := int(zb + sin(ang) * (rz + 4))
			if x < 8 or x > W - 8 or zz > Dz - 8 or in_keep(x, zz, 8):
				continue
			var y := vol.get_column_top(x, zz) + 1
			var sh := R.i(10, 24)
			vol.fill_taper(Vector3(x, y - 2, zz), Vector3(x, y + sh, zz), 4.5, 3.5, ids(wood), salt % 37)
			for j in 8:
				vol.set_voxel(x + R.i(-3, 3), y + sh + R.i(0, 5), zz + R.i(-3, 3), pal.pick(wood, j, 0, 0))
			if k == 0:
				vol.fill_taper(Vector3(x + 6, y + 3, zz), Vector3(x + 6 + R.i(-30, 30), y + 3, zz + R.i(10, 30)), 4.0, 3.0, ids(wood), salt % 31)
		cover_tops(0, 0, W - 1, z_rf + 10, StringName(String(fam.get("cover", "moss"))), 0.35, G + 10)
		scatter(int(50 * s), 4, 4, W - 5, Dz - 5)
		trees(4, 4, W - 5, z_rf - 60)
