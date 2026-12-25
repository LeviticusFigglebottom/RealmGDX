class_name WorksCraft
extends RefCounted
## Lane DG build (docs/cloud/dg/BUILD.md): what a player's pieces look like and where they are solid. The pieces are
## drawn by the towns' own operations at 1/16 m: CottageBuilder's framed walls, gables and roofs, CottageInterior's
## fire, BedroomKit's bed, DoorBuilder's leaf, in the materials the land's culture gives a house (CottageGrammar).
## A frame's pieces go into one volume, so posts, corners and roofs run through as they do in a town house.
##
## `draw` runs on a worker thread: typed throughout, keeps nothing, holds no node, asks the renderer for nothing back.
##
## Voxels: a lattice node lies between the two post voxels 32 i and 32 i + 1 of its line (the cottage's own overlap: a
## 2-bay wall is 34 voxels, its last post the next wall's first). The builder's floor line stands SINK voxels under the
## ground's level, so three voxels of plinth and the door's sill show and a walker steps over it (RigActor.MAX_STEP).

const S := 1.0 / 16.0
const BAYS := 2                      # grammar bays in a module
const SPAN := 32                     # voxels in a module
const QV := 4                        # voxels in a quarter metre
const SINK := 4
const PLATE := 44
const SILL := 3                      # voxels of the sill over the ground's level
const WALL_TOP := PLATE - SINK + 1   # voxels from the ground's level to the top of the wall plate
const MARGIN := 16                   # round a volume: eaves, verges, steps
const BASE := 28                     # voxels under the lowest level: plinth and footing
const DOOR_LO := 3                   # the door's clear width along its wall, voxels from the wall's first post
const DOOR_W := 12
const DOOR_H := 32
const STEP_DEEP := 6
const FENCE_H := 17
const SHORT_MAX := 4                 # modules a roof spans from eave to eave before it takes a second ridge
const CULTURE_SEED := 4177           # one seed: every player's house in a land is of one hand


# ------------------------------------------------------------------ the plan: the land's own materials

## A town cottage's plan of this land, with the pieces' proportions. Runs on a worker.
static func plan_of(culture: String, biome: String) -> BuildingPlan:
	var p := CottageGrammar.plan_for({"type": "cottage", "plan_seed": CULTURE_SEED}, {"culture": culture, "biome": biome})
	for k in range(1, 8):                                # the land's plastered house, where it has one, before its boarded one
		if CottageGrammar.plan_refused(p) != "" or not [&"plank", &"logwall"].has(StringName(str(p.materials.get("plaster", "")))):
			break
		p = CottageGrammar.plan_for({"type": "cottage", "plan_seed": CULTURE_SEED + k}, {"culture": culture, "biome": biome})
	if CottageGrammar.plan_refused(p) != "":
		p = CottageGrammar.plan_for({"type": "cottage", "plan_seed": CULTURE_SEED}, {"culture": "hearthfolk", "biome": "temperate_meadow"})  # theme-lint: ok (the grammar's own fallback culture)  # land: ok, only when the land's own plan is refused: a frame every people can build
	p.bay = 16
	p.plate = PLATE
	p.plinth_top = 6
	p.eave = clampi(p.eave, 5, 8)
	p.verge = clampi(p.verge, 3, 6)
	p.pitch = clampf(p.pitch, 0.8, 1.1)
	p.storeys = 1.0
	p.upper = {}
	p.v2 = true
	p.flower_boxes = false
	return p


# ------------------------------------------------------------------ drawing (worker)

## What a list of pieces of one lattice looks like: {mesh: ArrayMesh, at: Vector3 (where the mesh node stands),
## solid: int (voxels), vol: VoxelVolume when `keep_volume`}. `recs`: WorksRules records.
static func draw(recs: Array[Dictionary], culture: String, biome: String, keep_volume := false) -> Dictionary:
	var out: Dictionary = {}
	if recs.is_empty():
		return out
	var lone: Dictionary = recs[0]
	if recs.size() == 1 and String(lone["kind"]) == "fence":
		return _draw_fence(lone, culture, biome, keep_volume)
	var ph := WorksRules.phase_of(recs[0])
	var i0 := 1 << 20
	var j0 := 1 << 20
	var i1 := -(1 << 20)
	var j1 := -(1 << 20)
	var q0 := 1 << 20
	var q1 := -(1 << 20)
	for r: Dictionary in recs:
		var box := WorksRules.rect_of_rec(r)
		var y := int(r["y"])
		i0 = mini(i0, floori((box.position.x + 1.0 - float(ph.x)) / 8.0))
		j0 = mini(j0, floori((box.position.y + 1.0 - float(ph.y)) / 8.0))
		i1 = maxi(i1, ceili((box.end.x - 1.0 - float(ph.x)) / 8.0))
		j1 = maxi(j1, ceili((box.end.y - 1.0 - float(ph.y)) / 8.0))
		q0 = mini(q0, y)
		q1 = maxi(q1, y)
	i0 = floori(float(i0) / 4.0) * 4         # in whole steps, so the grain of the wood stays when a wall is added
	j0 = floori(float(j0) / 4.0) * 4
	var size := Vector3i((i1 - i0) * SPAN + 2 * MARGIN + 2, BASE + (q1 - q0) * QV + PLATE + mini(maxi(i1 - i0, j1 - j0), SHORT_MAX) * SPAN / 2 + 44,
		(j1 - j0) * SPAN + 2 * MARGIN + 2)
	var plan := plan_of(culture, biome)
	var pal := VoxelPalette.new(&"cottage")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)
	var org := Vector3i(i0, q0, j0)
	var hearths: Array[Dictionary] = []
	for r2: Dictionary in recs:
		var kind := String(r2["kind"])
		if kind == "wall" or kind == "door":
			_wall(vol, pal, plan, r2, org)
		elif kind == "hearth":
			hearths.append(r2)
		elif kind == "bed":
			_bed(vol, pal, plan, r2, org)
	for fr: Dictionary in WorksRules.frames(recs):
		_corners(vol, pal, plan, fr, org)
		_roofs(vol, pal, plan, fr, org)
	for h: Dictionary in hearths:
		_hearth(vol, pal, plan, h, org)
	var at := Vector3(float(ph.x + i0 * 8) * 0.25, float(q0) * 0.25, float(ph.y + j0 * 8) * 0.25)
	return _finish(vol, size, at, Vector3(-float(MARGIN + 1), -float(BASE), -float(MARGIN + 1)) * S, keep_volume)


static func _finish(vol: VoxelVolume, size: Vector3i, at: Vector3, off: Vector3, keep_volume: bool) -> Dictionary:
	var out: Dictionary = {"at": at, "off": off}
	if vol.has_method(&"mark_cover"):
		vol.call(&"mark_cover")                           # no snow under its roof
	out["mesh"] = vol.build_mesh_merged(Vector2i.ZERO, Vector2i(size.x, size.z), S, off)
	if keep_volume:
		out["vol"] = vol
	return out


## The voxel of a lattice line, and the bottom voxel of what stands on a level.
static func _vx(node: int, first: int) -> int:
	return MARGIN + (node - first) * SPAN


static func _vy(q: int, first: int) -> int:
	return BASE + (q - first) * QV


static func _builder(vol: VoxelVolume, pal: VoxelPalette, plan: BuildingPlan, mat: String, at: Vector3i) -> CottageBuilder:
	var b := CottageBuilder.new(vol, pal, plan, at)
	if mat == "stone":
		b._m["plaster"] = &"drystone"
	return b


static func tokens_of(kind: String, form: String) -> Array[String]:
	if kind == "door":
		return ["door", "brace_r"] as Array[String]
	if form == "window":
		return ["window", "window"] as Array[String]
	return ["brace_l", "brace_r"] as Array[String]


static func _wall(vol: VoxelVolume, pal: VoxelPalette, plan: BuildingPlan, r: Dictionary, org: Vector3i) -> void:
	var e := WorksRules.edge_key(r)
	var rot := int(r["rot"])
	var o2 := WorksRules.out_of(rot)
	var out := Vector3i(o2.x, 0, o2.y)
	var along := Vector3i(1, 0, 0) if WorksRules.along_x(rot) else Vector3i(0, 0, 1)
	var v := _vy(int(r["y"]), org.y)
	# the line's second post voxel carries a wall that looks to +x / +z, the first one that looks the other way
	var side := 1 if o2.x + o2.y > 0 else 0
	var origin := Vector3i(_vx(e.x, org.x), v - SINK, _vx(e.y, org.z))
	origin += (Vector3i(0, 0, side) if WorksRules.along_x(rot) else Vector3i(side, 0, 0))
	var b := _builder(vol, pal, plan, String(r["mat"]), origin)
	var kind := String(r["kind"])
	b._wall(origin, along, out, SPAN + 1, tokens_of(kind, String(r["form"])))
	# the footing, down to the lowest ground under the wall
	var low := v - int(r["foot"]) * QV - 2
	for u in SPAN + 2:
		for y in range(low, v - SINK - 6):
			for d in 2:
				var p := origin + along * u + out * d
				vol.set_voxel(p.x, y, p.z, b._ashlar(p.x, y, p.z))
	if kind != "door":
		return
	var step := int(r["step"])
	for s in 2:
		if (step >> s) & 1 == 0:
			continue
		var from := 2 if s == 0 else -STEP_DEEP
		for d2 in STEP_DEEP:
			for u2 in range(DOOR_LO - 1, DOOR_LO + DOOR_W + 1):
				var q := origin + along * u2 + out * (from + d2)
				for y2 in range(v - 2 * QV, v - 1):
					vol.set_voxel(q.x, y2, q.z, b._ashlar(q.x, y2, q.z))


## Where two walls of a frame meet at an outer corner: the proud corner post (CottageBuilder.build's own).
static func _corners(vol: VoxelVolume, pal: VoxelPalette, plan: BuildingPlan, fr: Dictionary, org: Vector3i) -> void:
	var edges: Dictionary = fr["edges"]
	var v := _vy(int(fr["y"]), org.y)
	for e_v: Variant in edges.keys():
		var e: Vector3i = e_v
		if e.z != 0:
			continue
		var r: Dictionary = edges[e]
		var oz := WorksRules.out_of(int(r["rot"])).y
		for end in 2:
			var node := Vector2i(e.x + end, e.y)
			for dz: int in [-1, 0]:
				var k := Vector3i(node.x, node.y + dz, 1)
				if not edges.has(k):
					continue
				var r2: Dictionary = edges[k]
				var ox := WorksRules.out_of(int(r2["rot"])).x
				# an outer corner: each wall runs away from the other's outside
				if (ox > 0) != (end == 1) or (oz > 0) != (dz == -1):
					continue
				var b := _builder(vol, pal, plan, String(r["mat"]), Vector3i(0, v - SINK, 0))
				var x := _vx(node.x, org.x) + (2 if ox > 0 else -1)
				var z := _vx(node.y, org.z) + (2 if oz > 0 else -1)
				var low := maxi(int(r["foot"]), int(r2["foot"])) * QV + 2
				for y in range(v - maxi(low, SINK + 6), v - SINK + PLATE + 1):
					var h := y - (v - SINK)
					vol.set_voxel(x, y, z, b._ashlar(x, y, z) if h <= 6 else b._timber(x, y, z, true))


## The roof over a set of squares as town roofs: the largest rectangles first (no side of both longer than SHORT_MAX),
## each with its ridge along its longer side.
static func roof_rects(cells: Array[Vector2i]) -> Array[Rect2i]:
	var left: Dictionary[Vector2i, bool] = {}
	for c in cells:
		left[c] = true
	var order := cells.duplicate()
	order.sort()
	var out: Array[Rect2i] = []
	while not left.is_empty():
		var best := Rect2i()
		for c2: Vector2i in order:
			if not left.has(c2):
				continue
			var wide := 1 << 10
			var deep := 0
			while deep < 16 and left.has(c2 + Vector2i(0, deep)):
				var w := 0
				while w < wide and left.has(c2 + Vector2i(w, deep)):
					w += 1
				wide = w
				deep += 1
				var ww := wide if mini(wide, deep) <= SHORT_MAX else SHORT_MAX
				if ww * deep > best.size.x * best.size.y:
					best = Rect2i(c2, Vector2i(ww, deep))
		for x in best.size.x:
			for z in best.size.y:
				left.erase(best.position + Vector2i(x, z))
		out.append(best)
	return out


static func _roof_cells(fr: Dictionary) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var roofs: Dictionary = fr["roofs"]
	for c_v: Variant in roofs.keys():
		var c: Vector2i = c_v
		cells.append(c)
	return cells


static func _roofs(vol: VoxelVolume, pal: VoxelPalette, plan: BuildingPlan, fr: Dictionary, org: Vector3i) -> void:
	var cells := _roof_cells(fr)
	if cells.is_empty():
		return
	var covered: Dictionary[Vector2i, bool] = {}
	for c in cells:
		covered[c] = true
	var v := _vy(int(fr["y"]), org.y)
	for rc: Rect2i in roof_rects(cells):
		var turned := rc.size.y > rc.size.x          # the ridge along z: drawn along x and turned
		var ln := maxi(rc.size.x, rc.size.y)
		var sh := mini(rc.size.x, rc.size.y)
		var tsz := Vector3i(ln * SPAN + 2 + 2 * MARGIN, PLATE + 6 + sh * SPAN / 2 + 30, sh * SPAN + 2 + 2 * MARGIN)
		var tv := VoxelVolume.new()
		tv.create(tsz)
		pal.apply_to(tv)
		plan.bays_x = ln * BAYS
		plan.bays_z = sh * BAYS
		plan.gable_window = {"west": sh >= 2, "east": sh >= 2, "lo": sh * SPAN / 2 - 4, "width": 10}
		var b := CottageBuilder.new(tv, pal, plan, Vector3i(MARGIN, 0, MARGIN))
		b._gable(b.x0, -1, sh >= 2)
		b._gable(b.x1, 1, sh >= 2)
		if b._tiled:
			b._roof_tiled()
		else:
			b._roof()
		var bx := _vx(rc.position.x, org.x)
		var bz := _vx(rc.position.y, org.z)
		var ex := bx + rc.size.x * SPAN + 1
		var ez := bz + rc.size.y * SPAN + 1
		for tz in tsz.z:
			for tx in tsz.x:
				var top := tv.get_column_top(tx, tz)
				if top < 0:
					continue
				var x := bx - MARGIN + (tz if turned else tx)
				var z := bz - MARGIN + (tx if turned else tz)
				if not (x >= bx and x <= ex and z >= bz and z <= ez):
					# over a neighbour's square its own roof covers: this one's eave stops at the line
					if covered.has(Vector2i(floori(float(x - MARGIN) / float(SPAN)) + org.x, floori(float(z - MARGIN) / float(SPAN)) + org.z)):
						continue
				for ty in range(top, 0, -1):
					var id := tv.get_voxel(tx, ty, tz)
					if id != 0:
						vol.set_voxel(x, v - SINK + ty, z, id)
					elif top - ty > 8:
						break


## A cell piece's own frame: o its front left corner on the ground (voxels), a along its front, d away from the front.
static func _cell_frame(r: Dictionary, org: Vector3i) -> Array[Vector3i]:
	var c := WorksRules.cell_key(r)
	var x := _vx(c.x, org.x)
	var z := _vx(c.y, org.z)
	var y := _vy(int(r["y"]), org.y)
	var rot := int(r["rot"]) & 3
	if rot == 0:
		return [Vector3i(x + 2, y, z + 31), Vector3i(1, 0, 0), Vector3i(0, 0, -1)] as Array[Vector3i]
	if rot == 1:
		return [Vector3i(x + 31, y, z + 2), Vector3i(0, 0, 1), Vector3i(-1, 0, 0)] as Array[Vector3i]
	if rot == 2:
		return [Vector3i(x + 2, y, z + 2), Vector3i(1, 0, 0), Vector3i(0, 0, 1)] as Array[Vector3i]
	return [Vector3i(x + 2, y, z + 2), Vector3i(0, 0, 1), Vector3i(1, 0, 0)] as Array[Vector3i]


## A bed along the left of its square, its head at the back (BedroomKit.bed).
static func _bed(vol: VoxelVolume, pal: VoxelPalette, plan: BuildingPlan, r: Dictionary, org: Vector3i) -> void:
	var f := _cell_frame(r, org)
	var b := _builder(vol, pal, plan, "timber", Vector3i(0, f[0].y, 0))
	var kit := CottageInterior.new(b).kit
	var o := f[0] + f[1] + f[2] * 2
	kit.bed(o, f[1], f[2], 16, 28, &"plain", int(r["id"]))
	for i: int in [0, 1, 14, 15]:                    # the posts, down to lower ground
		for j: int in [0, 1, 26, 27]:
			for y in range(-int(r["foot"]) * QV, 0):
				var p := o + f[1] * i + f[2] * j
				vol.set_voxel(p.x, p.y + y, p.z, b._timber(p.x, p.y + y, p.z, true))


## A hearth against the back of its square: CottageInterior's inglenook (stone cheeks, a timber mantel, a hood, the
## fire, a pot on its crane) and a stack that rises through the roof when there is one.
static func _hearth(vol: VoxelVolume, pal: VoxelPalette, plan: BuildingPlan, r: Dictionary, org: Vector3i) -> void:
	var f := _cell_frame(r, org)
	var a := f[1]
	var d := f[2]
	var back := f[0] + a * 7 + d * 29                # the hearth's back left corner
	var g := f[0].y
	var b := _builder(vol, pal, plan, "timber", Vector3i(0, g, 0))
	var ci := CottageInterior.new(b)
	for i in 16:
		for j in 9:                                  # the hearth stone runs two voxels before the cheeks
			var p := back + a * i - d * j
			for y in range(g - 1 - int(r["foot"]) * QV, g + (1 if j < 7 else 0)):
				vol.set_voxel(p.x, y, p.z, b._ashlar(p.x, y, p.z))
			if j >= 7:
				vol.set_voxel(p.x, g, p.z, b._ashlar(p.x, g, p.z))
				continue
			var cheek := i <= 1 or i >= 14
			for k in range(1, 31):
				var hood := k >= 20 and j <= 6 - (k - 20) / 2
				if cheek and k < 20 or j == 0 and k < 20 or hood or k == 19:
					var mantel := k >= 18 and k <= 19 and j >= 5
					vol.set_voxel(p.x, g + k, p.z, b._timber(p.x, g + k, p.z, false) if mantel else b._ashlar(p.x, g + k, p.z))
	ci._fire(Vector3i(back.x, g + 1, back.z) + a * 2 - d, a, -d, 12, 4)
	var hook := back + a * 8 - d * 3
	var iron: Array = pal.groups[b._m.iron]
	var iron0: int = iron[0]
	for y2 in range(g + 8, g + 19):
		vol.set_voxel(hook.x, y2, hook.z, iron0)
	for y3 in range(g + 5, g + 9):
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				if absi(dx) + absi(dz) < 4:
					vol.set_voxel(hook.x + dx, y3, hook.z + dz, iron0)
	# the stack: past the highest roof over it, or a man and a half high under the open sky
	var top := g + 30
	for i2 in 8:
		for j2 in 5:
			var c := back + a * (4 + i2) - d * j2
			top = maxi(top, vol.get_column_top(c.x, c.z) + 11)
	for i3 in range(-1, 9):
		for j3 in range(0, 6):
			var s := back + a * (4 + i3) - d * j3
			var rim := i3 < 0 or i3 > 7 or j3 > 4
			for y4 in range(g + 27, top + 1):
				if rim and y4 < top - 2:
					continue
				var flue := y4 >= top - 3 and i3 >= 3 and i3 <= 4 and j3 >= 1 and j3 <= 3
				vol.set_voxel(s.x, y4, s.z, 0 if flue else b._ashlar(s.x, y4, s.z))


## A run of fence: two posts and two rails, or for stone a low dry wall (RegionStructures' field fence, VoxelCraft's
## boundary wall). Drawn alone, exactly 2 m long, so runs meet without laying two faces in one plane.
static func _draw_fence(r: Dictionary, culture: String, biome: String, keep_volume: bool) -> Dictionary:
	var ax := WorksRules.along_x(int(r["rot"]))
	var low := int(r["foot"]) * QV + 4
	var stone := String(r["mat"]) == "stone"
	var size := Vector3i(SPAN if ax else 8, low + 24, 8 if ax else SPAN)
	var plan := plan_of(culture, biome)
	var pal := VoxelPalette.new(&"cottage")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)
	var b := _builder(vol, pal, plan, "timber", Vector3i.ZERO)
	for u in SPAN:
		if stone:
			for w in range(1, 7):
				var worn := 14 + (1 if VoxelVolume.hash3(u / 4, 7, w / 3) > 0.6 else 0)
				for y in range(0, low + worn):
					var inset := (w == 1 or w == 6) and (y - low > 10)
					if not inset:
						vol.set_voxel(u if ax else w, y, w if ax else u, b._stone(u, y, w, &"drystone", &"ashlar"))
			continue
		var post := posmod(u, 16) >= 7 and posmod(u, 16) <= 8
		if post:
			for y2 in range(0, low + FENCE_H):
				for w2: int in [3, 4]:
					vol.set_voxel(u if ax else w2, y2, w2 if ax else u, b._timber(u, y2, w2, true))
		for h: int in [6, 7, 12, 13]:
			vol.set_voxel(u if ax else 5, low + h, 5 if ax else u, pal.pick(&"plank", u / 6, h / 2, 0))
	var mid := Vector3(float(int(r["x"])) * 0.25, float(int(r["y"])) * 0.25, float(int(r["z"])) * 0.25)
	return _finish(vol, size, mid, Vector3(-float(size.x) * 0.5, -float(low), -float(size.z) * 0.5) * S, keep_volume)


## A door's leaf (DoorBuilder: boards, ledges and brace, strap hinges, a ring), its corner on the hinge. Worker.
static func leaf_mesh(flip: bool) -> ArrayMesh:
	var pal := InteriorHost.aliased(&"cottage")
	if not pal.groups.has(&"rust"):              # the ring's old colour, which the houses' palette has not
		pal.groups[&"rust"] = pal.groups.iron
	var v := DoorBuilder.new(pal).build(DOOR_W, DOOR_H - 1, 0, &"plain", flip)
	var off := Vector3(0.0, 0.0, -DoorBuilder.THICK * 0.5 - (1.0 if flip else 0.0))
	return v.build_mesh_merged(Vector2i.ZERO, Vector2i(DOOR_W, DoorBuilder.THICK + 1), S, off) as ArrayMesh


# ------------------------------------------------------------------ where it is solid (main thread; no voxels needed)

static func _along(ax: bool, u0: float, u1: float, y0: float, y1: float, w0: float, w1: float) -> AABB:
	if ax:
		return AABB(Vector3(u0, y0, w0), Vector3(u1 - u0, y1 - y0, w1 - w0))
	return AABB(Vector3(w0, y0, u0), Vector3(w1 - w0, y1 - y0, u1 - u0))


## The solid boxes of a piece that is not a roof, in the world (metres).
static func boxes_of(r: Dictionary) -> Array[AABB]:
	var out: Array[AABB] = []
	var x := float(int(r["x"])) * 0.25
	var y := float(int(r["y"])) * 0.25
	var z := float(int(r["z"])) * 0.25
	var rot := int(r["rot"])
	var low := y - float(int(r["foot"])) * 0.25 - 0.2
	var kind := String(r["kind"])
	if WorksRules.is_edge(kind):
		var ax := WorksRules.along_x(rot)
		var u := (x if ax else z) - 1.0               # the run's first node
		var w := z if ax else x
		if kind == "fence":
			var hw := 0.1875 if String(r["mat"]) == "stone" else 0.125
			out.append(_along(ax, u, u + 2.0, low, y + (0.94 if String(r["mat"]) == "stone" else 1.06), w - hw, w + hw))
			return out
		var o := WorksRules.out_of(rot)
		var sg := float(o.x + o.y)
		var w0 := minf(w - sg * S, w + sg * 2.0 * S)
		var w1 := maxf(w - sg * S, w + sg * 2.0 * S)
		var top := y + float(WALL_TOP) * S
		if kind == "wall":
			out.append(_along(ax, u - S, u + 2.0 + S, low, top, w0, w1))
			return out
		var c0 := u + float(DOOR_LO - 1) * S
		var c1 := c0 + float(DOOR_W) * S
		out.append(_along(ax, u - S, c0, low, top, w0, w1))
		out.append(_along(ax, c1, u + 2.0 + S, low, top, w0, w1))
		out.append(_along(ax, c0, c1, y + float(SILL + DOOR_H) * S, top, w0, w1))
		out.append(_along(ax, c0, c1, low, y + float(SILL) * S, w0, w1))
		for s in 2:
			if (int(r["step"]) >> s) & 1:
				var f0 := (w + sg * 2.0 * S) if s == 0 else (w - sg * float(STEP_DEEP) * S)
				var f1 := f0 + sg * float(STEP_DEEP) * S
				out.append(_along(ax, c0 - S, c1 + S, y - 0.5, y - S, minf(f0, f1), maxf(f0, f1)))
		return out
	# cell pieces, in the piece's own frame: i along the front, j from the front to the back (voxels)
	if kind == "hearth":
		out.append(_cell_box(r, 7, 23, 21, 30, low, y + 0.0625))
		out.append(_cell_box(r, 7, 23, 23, 30, y, y + 1.9))
		out.append(_cell_box(r, 11, 19, 25, 30, y + 1.7, y + 3.0))
	elif kind == "bed":
		out.append(_cell_box(r, 0, 18, 2, 30, low, y + 0.55))
	return out


static func _cell_box(r: Dictionary, i0: int, i1: int, j0: int, j1: int, y0: float, y1: float) -> AABB:
	var x := float(int(r["x"])) * 0.25 - 1.0 + S      # the square's first inner voxel
	var z := float(int(r["z"])) * 0.25 - 1.0 + S
	var rot := int(r["rot"]) & 3
	var a0 := float(i0) * S
	var a1 := float(i1) * S
	var d0 := float(j0) * S
	var d1 := float(j1) * S
	if rot == 0:
		return AABB(Vector3(x + a0, y0, z + 1.875 - d1), Vector3(a1 - a0, y1 - y0, d1 - d0))
	if rot == 1:
		return AABB(Vector3(x + 1.875 - d1, y0, z + a0), Vector3(d1 - d0, y1 - y0, a1 - a0))
	if rot == 2:
		return AABB(Vector3(x + a0, y0, z + d0), Vector3(a1 - a0, y1 - y0, d1 - d0))
	return AABB(Vector3(x + d0, y0, z + a0), Vector3(d1 - d0, y1 - y0, a1 - a0))


## A roof's solid parts for a frame's roof squares: [[points of a convex solid (world)], ...], two leaning slabs and
## two gables a rectangle. `pitch` as the plan's.
static func roof_solids(cells: Array[Vector2i], ph: Vector2i, y_q: int) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	var y := float(y_q) * 0.25 + float(WALL_TOP) * S
	for rc: Rect2i in roof_rects(cells):
		var turned := rc.size.y > rc.size.x
		var x0 := float(ph.x + rc.position.x * 8) * 0.25
		var z0 := float(ph.y + rc.position.y * 8) * 0.25
		var ln := float(maxi(rc.size.x, rc.size.y)) * 2.0
		var sh := float(mini(rc.size.x, rc.size.y)) * 2.0
		var h := sh * 0.5
		for side in 2:
			var pts := PackedVector3Array()
			for u: float in [0.0, ln]:
				for t: float in [0.0, 0.3]:
					pts.append(_roof_pt(turned, x0, z0, u, 0.0 if side == 0 else sh, y + t))
					pts.append(_roof_pt(turned, x0, z0, u, h, y + h + t))
			out.append(pts)
		for u2: float in [0.0, ln]:
			var tri := PackedVector3Array()
			for t2: float in [-0.08, 0.08]:
				tri.append(_roof_pt(turned, x0, z0, u2 + t2, 0.0, y))
				tri.append(_roof_pt(turned, x0, z0, u2 + t2, sh, y))
				tri.append(_roof_pt(turned, x0, z0, u2 + t2, h, y + h))
			out.append(tri)
	return out


static func _roof_pt(turned: bool, x0: float, z0: float, u: float, w: float, y: float) -> Vector3:
	return Vector3(x0 + w, y, z0 + u) if turned else Vector3(x0 + u, y, z0 + w)


## Where a door hangs: {hinge: Vector3, along: Vector3i, out: Vector3i}.
static func hinge_of(r: Dictionary) -> Dictionary:
	var rot := int(r["rot"])
	var ax := WorksRules.along_x(rot)
	var o := WorksRules.out_of(rot)
	var sg := float(o.x + o.y)
	var u := float(int(r["x"] if ax else r["z"])) * 0.25 - 1.0 + float(DOOR_LO - 1) * S
	var w := float(int(r["z"] if ax else r["x"])) * 0.25 + sg * 0.5 * S
	var y := float(int(r["y"])) * 0.25 + float(SILL) * S
	return {"hinge": Vector3(u, y, w) if ax else Vector3(w, y, u), "along": Vector3i(1, 0, 0) if ax else Vector3i(0, 0, 1), "out": Vector3i(o.x, 0, o.y)}


## The middle of a hearth's fire, and where one stands before it.
static func fire_of(r: Dictionary) -> Vector3:
	return _cell_box(r, 9, 21, 25, 29, float(int(r["y"])) * 0.25 + 0.1, float(int(r["y"])) * 0.25 + 0.5).get_center()
