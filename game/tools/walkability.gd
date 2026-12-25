extends SceneTree
## WALKABILITY harness (docs/WALKABILITY.md): can the player's capsule actually get around what we build?
##
## Cottages: each house is built alone in a scratch volume, and a 3D flood of capsule-reachable standing
## positions is run from the street in front of the door. A standing position (x, y, z) is a column with a
## floor top at y (voxel y-1 collision-solid, y air) in it or within 2.5 voxels (the capsule's rounded
## foot rests on a step's edge), no collision-solid voxel in [y, y+26) over its own column and none in
## [y+4, y+26) over any column within the capsule radius (4.5); neighbours connect when the rise
## is <= 4 (the rig's step-up) or the drop is <= 26. Leaves and other swaying voxels are not solid (the
## game's collision skips them). Checks per house: door clear opening (>= 32 x 12), interior reachable
## through the door, every storey reachable by its stairs, headroom >= 32 over every reachable stair
## tread, clear standing area per room, every furniture use point reachable (v2 anchors.uses), and
## ground windows' heads above eye height. Region: forest passability (trunk gaps, sampled corridors,
## trails) and canopy over head height. Dungeon: door and stair dimensions from the reference anchors.
##
## Run: godot --headless --path game --script res://tools/walkability.gd -- [cottages] [reference] [region]
##      [dungeon] [n=24] [v1] [v2] [out=<dir>] [routes=60] [oldrule]   (default: everything, v1 and v2, n=24)
## Exit code = number of v2 violations: cottages, plus the v2 region's trunk pairs under the capsule and
## blocked trail points (the reference and v1 are reported, not failed).

const WalkRule := preload("res://tools/walk_rule.gd")
const CAP_H := 26
const CAP_R := 4.5
const STEP := 4
const GOING := 4             # SCALE.md D3/S2: least tread depth a capsule of radius 4.5 steps onto (step-up reach 3)
const HEAD := 32             # SCALE.md H1: 2.0 m over floors, treads and through doors
const EYE := 22              # SCALE.md: first-person eye above the floor (21.5)
const DOOR_W := 12
const DOOR_H := 32
const ROOM_MIN_M2 := 0.75    # SCALE.md R1: capsule-centre standing area per room (free floor ~2 m2)
const ROOM_SHARE := 0.15
const STORE_MIN_M2 := 0.5    # SCALE.md R1: an outshot store needs only to be entered and turned round in
const REACH := 8
const S16 := 256.0           # columns per m2

var _solid := PackedByteArray()
var _out := ""
var _json := {}
var _v2_fail := 0
var _offs: Array[Vector2i] = []
var _seed0 := 2000           # cottages: seeds seed0 .. seed0 + n - 1
var _only: Array = []        # cottages: only these seeds (empty = all); a run with no house is a failure
var _routes := 60            # region: sampled open-forest routes
var _gname := {}             # palette id -> group name (region blame)
var _notes := false          # cottages: print each house's interior log


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var n := 24
	var modes: Array = []
	var gens: Array = []
	for a: String in args:
		if a.begins_with("n="):
			n = int(a.substr(2))
		elif a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("seed="):
			_seed0 = int(a.substr(5))
		elif a.begins_with("only="):
			_only = Array(a.substr(5).split(",")).map(func(x: String) -> int: return int(x))
		elif a.begins_with("routes="):
			_routes = int(a.substr(7))
		elif a == "notes":
			_notes = true
		elif a == "oldrule":
			WalkRule.LEGACY = true          # proto 0.2's region rule (it passed scarps the controller cannot climb)
		elif a in ["v1", "v2"]:
			gens.append(a)
		else:
			modes.append(a)
	if modes.is_empty():
		modes = ["reference", "cottages", "region", "dungeon"]
	if gens.is_empty():
		gens = ["v1", "v2"]
	for dz in range(-5, 6):
		for dx in range(-5, 6):
			if dx * dx + dz * dz <= 20:
				_offs.append(Vector2i(dx, dz))
	if "reference" in modes:
		_cottages("reference", 0)
	if "cottages" in modes:
		for g: String in gens:
			_cottages(g, n)
	if "dungeon" in modes:
		_dungeon()
	if "region" in modes:
		for g: String in gens:
			_region(g == "v2")
	if _out != "":
		DirAccess.make_dir_recursive_absolute(_out)
		var f := FileAccess.open(_out.path_join("walkability.json"), FileAccess.WRITE)
		f.store_string(JSON.stringify(_json, "  "))
		print("WALK wrote %s" % _out.path_join("walkability.json"))
	quit(_v2_fail)


func _solid_table(pal: VoxelPalette) -> void:
	_solid.resize(256)
	_solid.fill(0)
	var e: Array = pal.get("_entries")
	for i in range(1, mini(256, e.size())):
		_solid[i] = 1 if float(e[i][1]) <= 0.0 else 0


# =================================================================== cottages

func _cottages(gen: String, n: int) -> void:
	var pal := VoxelPalette.new(&"town")
	_solid_table(pal)
	var rows: Array = []
	var agg := {}
	var count := 1 if gen == "reference" else n
	for i in count:
		if gen != "reference" and not _only.is_empty() and not (_seed0 + i) in _only:
			continue
		var plan: BuildingPlan
		var p: VoxelPalette = pal
		if gen == "reference":
			p = VoxelPalette.new()
			_solid_table(p)
			plan = BuildingPlan.from_reference_cottage()
		else:
			plan = BuildingPlan.generate(_seed0 + i, {v2 = gen == "v2"}, pal)
		var t := Time.get_ticks_msec()
		var r := _house(plan, p)
		r.gen = gen
		r.seed = plan.seed
		r.ms = Time.get_ticks_msec() - t
		rows.append(r)
		var v: Array = r.violations
		for k: String in v:
			var key := k.get_slice(":", 0)
			agg[key] = agg.get(key, 0) + 1
		if gen == "v2":
			_v2_fail += v.size()
		print("WALK %-9s %5d %-7s st %.1f %dx%d bay %d | door %dx%d | ground reach %.1f/%.1f m2%s%s | uses %d/%d | %s  [%d ms]" % [
				gen, plan.seed, plan.culture, plan.storeys, plan.bays_x, plan.bays_z, plan.bay, r.door_w, r.door_h,
				r.g_reach, r.g_floor, (" | upper reach %.1f/%.1f m2" % [r.u_reach, r.u_floor]) if plan.storeys > 1.0 else "",
				(" | stair %s" % r.stair) if r.stair != "" else "", r.uses_ok, r.uses_n,
				"OK" if v.is_empty() else ", ".join(v), r.ms])
		if _notes:
			print("   household %d %s %s: %s" % [int(plan.interior.get("household", 0)), plan.interior.get("wealth", ""), plan.interior.get("role", ""), " | ".join(r.get("log", PackedStringArray()))])
	var nv := 0
	var nb := 0
	for r: Dictionary in rows:
		if not (r.violations as Array).is_empty():
			nv += 1
		if r.get("bounded", false):
			nb += 1
	if gen == "v2":
		print("WALK_BOUNDED %s: %d households bounded by what the plan sleeps %s" % [gen, nb, str(rows.filter(func(r: Dictionary) -> bool: return r.get("bounded", false)).map(func(r: Dictionary) -> int: return r.seed))])
	if rows.is_empty():
		print("WALK FAIL %s: no house was run (seed=%d n=%d only=%s)" % [gen, _seed0, n, str(_only)])
		if gen == "v2":
			_v2_fail += 1
	print("WALK_SUMMARY %s: %d houses, %d with violations; by kind %s" % [gen, rows.size(), nv, str(agg)])
	_json[gen] = {houses = rows, summary = {houses = rows.size(), with_violations = nv, by_kind = agg}}


func _house(plan: BuildingPlan, pal: VoxelPalette) -> Dictionary:
	var lx := plan.length_x()
	var lz := plan.length_z()
	var ox := 40
	var oy := 12
	var oz := 30
	var vol := VoxelVolume.new()
	var top := oy + plan.plate + (int(plan.upper.get("h", 0)) + 8 if plan.storeys > 1.0 else 0) + CAP_H + 10
	var size := Vector3i(lx + 80, top + 2, lz + 3 * plan.bay + 80)
	vol.create(size)
	pal.apply_to(vol)
	# Ground: a flat pad (the street) the house stands on.
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(size.x - 1, oy - 1, size.z - 1), pal.groups[&"dirt"][0])
	var c := CottageBuilder.new(vol, pal, plan, Vector3i(ox, oy, oz))
	c.build()
	var G := oy + 7
	var U := c._y_up if c._up_h > 0 else -1
	var W := _Walk.new(vol, _solid, Vector3i(0, oy - 2, 0), Vector3i(size.x, (U if U > 0 else G) + 6, size.z), _offs)
	# Seed: the street in front of the door.
	var r := {violations = [], stair = "", uses_ok = 0, uses_n = 0, u_reach = 0.0, u_floor = 0.0, unreached = []}
	var db := plan.door_bay()
	var a := c.x0 + db * plan.bay + 2
	var b := a + plan.bay - 3
	var cx := (a + b) / 2
	var reach := W.flood(Vector3i(cx, oy, c.z1 + 24))
	# Door opening, measured in the wall plane at the door bay.
	var w := 0
	for x in range(a - 2, b + 3):
		if not W.s(x, G + 10, c.z1):
			w += 1
	var h := 0
	while h < 60 and not W.s(cx, G + h, c.z1):
		h += 1
	r.door_w = w
	r.door_h = h
	if h < DOOR_H:
		r.violations.append("V1 door height:%d<%d" % [h, DOOR_H])
	if w < DOOR_W:
		r.violations.append("V2 door width:%d<%d" % [w, DOOR_W])
	# D3: the front steps, street to threshold along the door's centre column: every rise <= STEP and every
	# intermediate tread >= GOING deep. (The flood links any rise <= 4; a capsule of radius 4.5 needs the
	# tread too, or its step-up runs straight into the next riser: proto v2 steps were 2 deep.)
	var runs: Array = []                     # [stand height, run length], street first
	for z in range(c.z1 + 30, c.z1 - 1, -1):
		var y := G + 2
		while y > oy - 3 and not W.s(cx, y - 1, z):
			y -= 1
		if runs.is_empty() or int(runs[-1][0]) != y:
			runs.append([y, 1])
		else:
			runs[-1][1] = int(runs[-1][1]) + 1
	var d3 := []
	for i in range(1, runs.size()):
		var rise := int(runs[i][0]) - int(runs[i - 1][0])
		if rise > STEP:
			d3.append("rise %d" % rise)
		if i < runs.size() - 1 and int(runs[i][1]) < GOING:
			d3.append("going %d" % int(runs[i][1]))
	r.front_steps = runs.map(func(q: Array) -> String: return "%d+%d" % [int(q[0]) - oy, int(q[1])])
	if not d3.is_empty():
		r.violations.append("D3 front steps:%s" % ", ".join(d3))
	# Rooms.
	var rooms := {main = Rect2i(c.x0 + 1, c.z0 + 1, c.x1 - c.x0 - 1, c.z1 - c.z0 - 1)}
	if not plan.wing.is_empty():
		var wl: int = int(plan.wing.bays) * plan.bay
		var wx0 := c.x0 if plan.wing.side == &"west" else c.x1 - wl
		rooms.wing = Rect2i(wx0 + 1, c.z1 + 2, wl - 1, int(plan.wing.depth) * plan.bay - 2)
	if not plan.lean_to.is_empty():
		var l: Dictionary = plan.lean_to
		var dep: int = l.depth
		var xlo := c.x1 if l.side == &"east" else c.x0 - dep
		var lz0 := c.z0 + int(l.z_lo_bays) * plan.bay
		rooms.lean = Rect2i(xlo + 1, lz0 + 1, dep - 1, c.z1 - lz0 - 1)
	var per := {}
	for k: String in rooms:
		var rr: Rect2i = rooms[k]
		var fa := W.floor_area(rr, G)
		var ra := W.reach_area(reach, rr, G)
		per[k] = [ra / S16, fa / S16]
		if ra == 0:
			r.violations.append("V3 %s unreachable:%s" % [k, "door closed" if k == "main" else "no doorway"])
		elif k == "lean" and ra / S16 < STORE_MIN_M2:
			r.violations.append("V6 %s standing area:%.1f of %.1f m2" % [k, ra / S16, fa / S16])
		elif k != "lean" and ra / S16 < maxf(ROOM_MIN_M2, ROOM_SHARE * fa / S16):
			r.violations.append("V6 %s standing area:%.1f of %.1f m2" % [k, ra / S16, fa / S16])
	r.rooms = per
	# H1 at a stair's foot: every reached ground stand within 12 of a foot keeps the capsule plus a step
	# (26 + 4) clear over its whole disc, so the controller's step-up can lift it onto the first tread
	# (a wall shelf at +27 over 2010's stair foot stopped the release controller there: test_houses).
	var feet: Array[Vector2i] = []
	for st: Dictionary in c.anchors.get(&"stairs", []):
		for q: Vector2i in st.get("foot", []):
			feet.append(q)
	var low := 0
	var low_at := Vector3i(-1, -1, -1)
	var ceil := {}
	for p: Vector3i in reach:
		if p.y != G:
			continue
		var near_foot := false
		for q: Vector2i in feet:
			if Vector2(p.x - q.x, p.z - q.y).length() <= 12.0:
				near_foot = true
		if not near_foot:
			continue
		var mh := 999
		for o: Vector2i in _offs:
			var col := Vector2i(p.x + o.x, p.z + o.y)
			if not ceil.has(col):
				var k := 0
				while k < 80 and not W.s(col.x, G + k, col.y):
					k += 1
				ceil[col] = k
			if int(ceil[col]) >= STEP:          # a tread or riser of the flight itself is not a ceiling
				mh = mini(mh, int(ceil[col]))
		if mh < CAP_H + STEP:
			low += 1
			low_at = Vector3i(p.x, mh, p.z)
	if low > 0:
		r.violations.append("H1 headroom at a stair foot:%d stands with less than %d over the disc (at %s: x, clear, z)" % [low, CAP_H + STEP, low_at])
	r.g_reach = per.main[0]
	r.g_floor = per.main[1]
	if U > 0:
		var up := Rect2i(c.x0 + 1, c.rz0 + 1, c.x1 - c.x0 - 1, c.rz1 - c.rz0 - 1)
		var fa := W.floor_area(up, U)
		var ra := W.reach_area(reach, up, U)
		r.u_reach = ra / S16
		r.u_floor = fa / S16
		if ra == 0:
			r.violations.append("V4 upper storey unreachable:no stair")
		elif ra / S16 < maxf(ROOM_MIN_M2, ROOM_SHARE * fa / S16):
			r.violations.append("V6 upper standing area:%.1f of %.1f m2" % [ra / S16, fa / S16])
		# Stairs: every reachable standing position strictly between the floors inside the house is a tread.
		var min_head := 999
		var treads := 0
		var max_rise := 0
		for p: Vector3i in reach:
			if p.y > G + 1 and p.y < U and rooms.main.has_point(Vector2i(p.x, p.z)) and W.s(p.x, p.y - 1, p.z):
				treads += 1
				min_head = mini(min_head, W.head(p.x, p.y, p.z))
		var st: Array = c.anchors.get(&"stairs", [])
		if not st.is_empty():
			var sd: Dictionary = st[0]
			r.stair = "%s %d risers of %.2f, run %d, width %d" % [sd.kind, sd.risers, sd.rise, sd.run, sd.width]
		if treads > 0 and min_head < HEAD:
			r.violations.append("V7 stair headroom:%d<%d" % [min_head, HEAD])
		r.stair_min_head = min_head if treads > 0 else -1
	# Use points (v2 furniture).
	var uses: Array = c.anchors.get(&"uses", [])
	for u: Dictionary in uses:
		r.uses_n += 1
		var ok := false
		for p: Vector2i in u.at:
			if W.near(reach, p, int(u.y), REACH) or W.near(reach, p, int(u.y) + 1, REACH):
				ok = true
				break
		if ok:
			r.uses_ok += 1
		else:
			r.unreached.append(String(u.get("kind", "?")))
	if r.uses_n > r.uses_ok:
		r.violations.append("V8 use points unreachable:%d %s" % [r.uses_n - r.uses_ok, str(r.unreached)])
	# Windows: ground-floor glass head above the floor vs the eye.
	var head_above := c._win_hi - 6
	if (plan.facade.south as Array).has("window") and head_above < EYE:
		r.violations.append("V10 window head below eye:%d<%d" % [head_above, EYE])
	# Furnishing.
	var notes: PackedStringArray = c.anchors.get(&"interior_log", PackedStringArray())
	var pieces := 0
	var missing := 0
	for s: String in notes:
		if s.contains(" at "):
			pieces += 1
		elif s.contains("no place") or s.contains("no room") or s.contains("no layout"):
			missing += 1
	r.pieces = pieces
	r.log = notes
	# V13: a piece drawn wider than the floor it reserved (an overhang the planner never saw).
	var over := Array(notes).filter(func(s: String) -> bool: return s.begins_with("overhang "))
	if not over.is_empty():
		r.violations.append("V13 overhang:%s" % ", ".join(over.map(func(s: String) -> String: return s.get_slice(" ", 1))))
	r.missing = Array(notes).filter(func(s: String) -> bool: return s.contains("no "))
	if not plan.v2:
		r.violations.append("V11 unfurnished:hollow shell")
	elif pieces < 6:
		r.violations.append("V11 sparsely furnished:%d pieces" % pieces)
	if plan.v2:
		# V12: every member of the household has a bed (a double sleeps two).
		var sleeps := 0
		for s: String in notes:
			if (s.begins_with("bed_double ") or s.begins_with("bed_bunk ") or s.begins_with("bed_box ")) and s.contains(" at "):
				sleeps += 2
			elif (s.begins_with("bed ") or s.begins_with("bed_pallet ")) and s.contains(" at "):
				sleeps += 1
		var hh := int(plan.interior.get("household", 2))
		# The interior bounds a household by what the plan sleeps (SCALE.md R6) and says so, and lowers
		# plan.interior.household to match. 0.2 compared the beds with that lowered number, so a bounded
		# house passed V12 by construction (verifier F6: 2024 slept 1 of 3, 2055 1 of 2). The household is
		# the one generated (the note's "of m"), and a bounded house fails.
		var bn: Array = Array(notes).filter(func(s: String) -> bool: return s.begins_with("household bounded"))
		r.bounded = bn.size() > 0
		if r.bounded:
			hh = maxi(hh, int((bn[0] as String).get_slice(" of ", 1).get_slice(" ", 0)))
			r.violations.append("V12 household bounded:%s" % (bn[0] as String).get_slice(": ", 1).get_slice(" (", 0))
		if sleeps < hh:
			r.violations.append("V12 beds short:%d of %d" % [sleeps, hh])
		if not notes.is_empty() and not Array(notes).any(func(s: String) -> bool: return s.begins_with("table ") and s.contains(" at ")):
			r.violations.append("V12 no table")
	return r


# =================================================================== dungeon (reference anchors)

func _dungeon() -> void:
	var d := DungeonBuilder.new(DungeonPlan.from_reference())
	d.build()
	var rows: Array = []
	var low := 0
	for e: Dictionary in d.anchors.doors:
		var bad: Array = []
		if int(e.h) < DOOR_H:
			bad.append("V1 height %d" % e.h)
		if int(e.w) < DOOR_W:
			bad.append("V2 width %d" % e.w)
		if not bad.is_empty():
			low += 1
		rows.append({style = e.style, w = e.w, h = e.h, violations = bad})
		print("WALK dungeon door %-10s %2d x %2d  %s" % [e.style, e.w, e.h, "OK" if bad.is_empty() else ", ".join(bad)])
	print("WALK dungeon stairs: inn and gallery risers 6 voxels (> STEP 4): reference, recorded (SCALE.md R-ref)")
	print("WALK_SUMMARY dungeon: %d doors, %d under the standard" % [rows.size(), low])
	_json["dungeon"] = {doors = rows, stairs = "inn/gallery rise 6 run 7 width 20 (reference; > 4-voxel step)"}


# =================================================================== region (forest)

func _region(v2: bool) -> void:
	var t := Time.get_ticks_msec()
	var r := RegionBuilder.new()
	r.v2 = v2
	r.build()
	_solid_table(r.pal)
	var nx := r.nx
	var nz := r.nz
	var N := nx * nz
	var tag := "v2" if v2 else "v1"
	# Blocked columns: a collision-solid voxel in the body band over the ground, or deep water.
	var ball := PackedByteArray()
	ball.resize(N)
	var tball := PackedByteArray()        # the same, counting terrain and buildings only (no tree voxels)
	tball.resize(N)
	var tree_ids := {}
	_gname.clear()
	for g: StringName in r.pal.groups:
		for id: int in r.pal.groups[g]:
			_gname[id] = String(g)
	for g: StringName in [&"bark", &"birch", &"pinebark", &"deadwood", &"oakleaf", &"birchleaf", &"pine", &"bush", &"fern", &"moss", &"capred", &"capbrown", &"stem"]:
		if r.pal.groups.has(g):
			for id: int in r.pal.groups[g]:
				tree_ids[id] = true
	var gh := PackedInt32Array()
	gh.resize(N)
	var inforest := PackedByteArray()
	inforest.resize(N)
	var lowleaf := 0
	var forest_open := 0
	var leaf_ids := {}
	for g: StringName in [&"oakleaf", &"birchleaf", &"pine"]:
		for id: int in r.pal.groups[g]:
			leaf_ids[id] = true
	for z in nz:
		for x in nx:
			var i := z * nx + x
			var g := r.gh(x, z)
			gh[i] = g
			var w := r.water[i] if i < r.water.size() else -1.0
			if w >= 0.0 and w - (g + 1) > 20.0:
				ball[i] = 1
				tball[i] = 1
				continue
			for y in range(g + 1 + STEP, g + 1 + CAP_H):
				var v := r.volume.get_voxel(x, y, z)
				if _solid[v] == 1:
					ball[i] = 1
					if not tree_ids.has(v):
						tball[i] = 1
						break
			if r.mat[i] == 5:
				inforest[i] = 1
				if ball[i] == 0:
					forest_open += 1
					for k in range(1, CAP_H):
						if leaf_ids.has(r.volume.get_voxel(x, g + 1 + k, z)):
							lowleaf += 1
							break
	# Capsule-centre feasibility and steps: tools/walk_rule.gd (the capsule's rest height on its rounded
	# bottom, a step-up then going; calibrated and checked against the release controller by spikes/rig
	# tests/test_slopes.gd and tests/test_routes.gd). `oldrule` = proto 0.2's looser rule, for comparison.
	var rest := WalkRule.rest_heights(gh, nx, nz)
	var feas := WalkRule.feasible(ball, gh, rest, nx, nz)
	var tfeas := WalkRule.feasible(tball, gh, rest, nx, nz)
	# Trunk gaps at 0.6 m (10 voxels up), trees as connected trunk components.
	var trunk_ids := {}
	for g: StringName in [&"bark", &"birch", &"pinebark", &"deadwood"]:
		for id: int in r.pal.groups[g]:
			trunk_ids[id] = true
	var lab := PackedInt32Array()
	lab.resize(N)
	lab.fill(-1)
	var comps: Array = []
	for i in N:
		if inforest[i] == 0 or lab[i] >= 0 or not trunk_ids.has(r.volume.get_voxel(i % nx, gh[i] + 11, i / nx)):
			continue
		var st: Array[int] = [i]
		lab[i] = comps.size()
		var area := 0
		var sx := 0.0
		var sz := 0.0
		while not st.is_empty():
			var c: int = st.pop_back()
			area += 1
			sx += c % nx
			sz += c / nx
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var xx: int = c % nx + d.x
				var zz: int = c / nx + d.y
				if xx < 0 or zz < 0 or xx >= nx or zz >= nz:
					continue
				var j := zz * nx + xx
				if lab[j] < 0 and inforest[j] == 1 and trunk_ids.has(r.volume.get_voxel(xx, gh[j] + 11, zz)):
					lab[j] = lab[i]
					st.append(j)
		comps.append({area = area, c = Vector2(sx / area, sz / area)})
	var tr: Array = comps.filter(func(c: Dictionary) -> bool: return c.area >= 9)
	var gaps: Array = []
	var tight := 0
	var tight_at: Array = []
	for i in tr.size():
		var ri := sqrt(tr[i].area / PI)
		for j in range(i + 1, tr.size()):
			var dd: float = (tr[i].c as Vector2).distance_to(tr[j].c)
			if dd > 60.0:
				continue
			var g := dd - ri - sqrt(tr[j].area / PI)
			gaps.append(g)
			if g < 2.0 * CAP_R:
				tight += 1
				tight_at.append("%s/%s" % [(tr[i].c as Vector2).round(), (tr[j].c as Vector2).round()])
	gaps.sort()
	# Sampled corridors: random pairs of open forest points 60-160 voxels apart; passable if the capsule
	# can get from one to the other inside the forest within 1.6x the straight distance.
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var pts: Array[int] = []
	for i in N:
		if inforest[i] == 1 and feas[i] == 1:
			pts.append(i)
	var samples := 0
	var passed := 0
	var tries := 0
	var by_terrain := 0               # failed routes that fail with every tree removed too (cliffs, lakes, walls)
	var fail_at: Array = []
	var blame: Array = []             # tree-blocked routes: the trunks standing on the tree-free route
	var passed60 := 0
	while samples < _routes and tries < 40000 and pts.size() > 0:
		tries += 1
		var a: int = pts[rng.randi() % pts.size()]
		var b: int = pts[rng.randi() % pts.size()]
		var pa := Vector2i(a % nx, a / nx)
		var pb := Vector2i(b % nx, b / nx)
		var dist := Vector2(pa).distance_to(Vector2(pb))
		if dist < 60.0 or dist > 160.0:
			continue
		samples += 1
		if WalkRule.corridor(feas, rest, nx, nz, pa, pb, dist * 1.6):
			passed += 1
			if samples <= 60:
				passed60 += 1
		else:
			fail_at.append("%s-%s" % [pa, pb])
			var path: Array = []
			if not WalkRule.corridor(tfeas, rest, nx, nz, pa, pb, dist * 1.6, path):
				by_terrain += 1
			else:
				# Which trunks stand on the tree-free route: the blocked points' nearest trunk components.
				var who := {}
				var what := {}
				for p: Vector2i in path:
					if feas[p.y * nx + p.x] == 1:
						continue
					# what blocks: the solid voxels in the body band within the capsule's radius
					for o: Vector2i in _offs:
						var q := p + o
						var qi := q.y * nx + q.x
						if ball[qi] == 1 and tball[qi] == 0:
							for y in range(gh[qi] + 1 + STEP, gh[qi] + 1 + CAP_H):
								var v := r.volume.get_voxel(q.x, y, q.y)
								if _solid[v] == 1:
									var key: String = _gname.get(v, str(v))
									if not what.has(key):
										what[key] = "%s+%d" % [q, y - gh[qi]]
									break
					var bd := 1e9
					var bc := Vector2.ZERO
					for c: Dictionary in tr:
						var dd: float = (c.c as Vector2).distance_to(Vector2(p))
						if dd < bd:
							bd = dd
							bc = c.c
					if bd < 16.0:
						who[Vector2i(bc.round())] = true
				blame.append("%s-%s: trunks %s %s" % [pa, pb, str(who.keys()), str(what)])
				print("WALK region %s route %s-%s blocked by trunks %s, voxels %s (terrain-only route ok)" % [tag, pa, pb, str(who.keys()), str(what)])
	# Trails (v2): every trail point's capsule centre feasible.
	var trail_pts := 0
	var trail_ok := 0
	var bad_trail: Array = []
	for tl: Array in r.trails:
		for p: Vector2i in tl:
			trail_pts += 1
			if feas[p.y * nx + p.x] == 1:
				trail_ok += 1
			elif bad_trail.size() < 40:
				bad_trail.append(p)
	var res := {forest_open_columns = forest_open, head_in_leaves = lowleaf, head_in_leaves_share = float(lowleaf) / maxf(1, forest_open),
			trunks = tr.size(), pairs = gaps.size(), gap_min = gaps[0] if gaps.size() > 0 else -1.0,
			gap_p5 = gaps[gaps.size() / 20] if gaps.size() > 0 else -1.0, pairs_under_capsule = tight, pairs_under_capsule_at = tight_at,
			corridors = samples, corridors_passable = passed, corridors_first60_passable = passed60, corridors_failed_by_terrain = by_terrain, corridors_failed_at = fail_at, corridors_tree_blame = blame, trail_points = trail_pts, trail_points_ok = trail_ok, trail_blocked_at = str(bad_trail),
			build_ms = Time.get_ticks_msec() - t}
	print("WALK region %s: trunks %d, pairs <= 60 vox %d, clear gap min %.1f p5 %.1f, pairs under the capsule (< 9) %d; sampled forest corridors passable %d / %d (first 60: %d / %d; of the failures, %d fail with every tree removed: terrain); trail points ok %d / %d; head height (< 26) inside leaves in %d of %d open forest columns (%.0f %%)" % [
			tag, tr.size(), gaps.size(), res.gap_min, res.gap_p5, tight, passed, samples, passed60, mini(60, samples), by_terrain, trail_ok, trail_pts, lowleaf, forest_open, 100.0 * res.head_in_leaves_share])
	_json["region_" + tag] = res
	# v2 gates (fail the run): no two trunk masses (trees, or a tree and a structure's bark) closer than the
	# capsule (0.2 left an oak 1.6 and a birch 7.0 from the lumber camp's log pile: SCALE.md T1), and every
	# trail point a capsule centre. Sampled routes are reported, not failed (the ones left fail on terrain).
	if v2:
		if tight > 0:
			_v2_fail += tight
			print("WALK FAIL region v2: %d trunk pairs under the capsule: %s" % [tight, str(tight_at)])
		if trail_ok < trail_pts:
			_v2_fail += trail_pts - trail_ok
			print("WALK FAIL region v2: %d trail points are not capsule centres: %s" % [trail_pts - trail_ok, str(bad_trail)])


# =================================================================== 3D walk grid

class _Walk:
	var vol: VoxelVolume
	var data: PackedByteArray
	var solid: PackedByteArray
	var sx := 0
	var sz := 0
	var lo: Vector3i
	var hi: Vector3i
	var ny := 0
	var pre := PackedInt32Array()     # per column prefix sums of solid over y in [lo.y, hi.y + CAP_H)
	var stands := {}                  # Vector2i column -> PackedInt32Array of valid capsule stand levels
	var offs: Array[Vector2i]

	func _init(v: VoxelVolume, sol: PackedByteArray, a: Vector3i, b: Vector3i, o: Array[Vector2i]) -> void:
		vol = v
		data = v.get_data()
		solid = sol
		var size := v.get_size()
		sx = size.x
		sz = size.z
		lo = a
		hi = Vector3i(b.x, mini(b.y, size.y - CAP_H - 1), b.z)
		offs = o
		ny = (hi.y + CAP_H) - lo.y
		pre.resize(sx * sz * (ny + 1))
		for z in sz:
			for x in sx:
				var base := (z * sx + x) * (ny + 1)
				var acc := 0
				pre[base] = 0
				for k in ny:
					var y := lo.y + k
					acc += solid[data[x + sx * (z + sz * y)]]
					pre[base + k + 1] = acc
		# Floor tops per column (solid below, air at y), then capsule stands: a level y is a stand for a
		# column if some column within 2.5 voxels has a floor top there (the capsule's rounded bottom
		# rests on a step's edge), its own column is clear for the full height, and no column within the
		# radius has anything in [y + STEP, y + CAP_H) (lower things are stepped onto).
		var tops := {}
		for z in sz:
			for x in sx:
				var base := (z * sx + x) * (ny + 1)
				var ys := PackedInt32Array()
				for k in range(1, hi.y - lo.y):
					if pre[base + k] - pre[base + k - 1] == 1 and pre[base + k + 1] - pre[base + k] == 0:
						ys.append(k)
				if not ys.is_empty():
					tops[Vector2i(x, z)] = ys
		var sup: Array[Vector2i] = []
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				if dx * dx + dz * dz <= 6:
					sup.append(Vector2i(dx, dz))
		for z in range(5, sz - 5):
			for x in range(5, sx - 5):
				var cand := {}
				for so: Vector2i in sup:
					var t: Variant = tops.get(Vector2i(x + so.x, z + so.y))
					if t != null:
						for k: int in t:
							cand[k] = true
				if cand.is_empty():
					continue
				var base := (z * sx + x) * (ny + 1)
				var ys := PackedInt32Array()
				for k: int in cand:
					if pre[base + k + CAP_H] - pre[base + k] != 0:
						continue
					var ok := true
					for of: Vector2i in offs:
						var b2 := ((z + of.y) * sx + x + of.x) * (ny + 1)
						if pre[b2 + k + CAP_H] - pre[b2 + k + STEP] != 0:
							ok = false
							break
					if ok:
						ys.append(lo.y + k)
				if not ys.is_empty():
					ys.sort()
					stands[Vector2i(x, z)] = ys

	func s(x: int, y: int, z: int) -> bool:
		if x < 0 or z < 0 or x >= sx or z >= sz or y < 0:
			return false
		return solid[vol.get_voxel(x, y, z)] == 1

	func head(x: int, y: int, z: int) -> int:
		var k := 0
		while k < 80 and not s(x, y + k, z):
			k += 1
		return k

	func flood(seed: Vector3i) -> Dictionary:
		var best := Vector3i(-1, -1, -1)
		var bd := 1 << 30
		for dz in range(-12, 13):
			for dx in range(-12, 13):
				var col := Vector2i(seed.x + dx, seed.z + dz)
				if stands.has(col):
					for y: int in stands[col]:
						var d := dx * dx + dz * dz + (y - seed.y) * (y - seed.y)
						if d < bd:
							bd = d
							best = Vector3i(col.x, y, col.y)
		var seen := {}
		if best.x < 0:
			return seen
		seen[best] = true
		var q: Array[Vector3i] = [best]
		var h := 0
		while h < q.size():
			var p := q[h]
			h += 1
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var col := Vector2i(p.x + d.x, p.z + d.y)
				if not stands.has(col):
					continue
				for y: int in stands[col]:
					if y - p.y > STEP or p.y - y > CAP_H:
						continue
					var n := Vector3i(col.x, y, col.y)
					if not seen.has(n):
						seen[n] = true
						q.append(n)
		return seen

	func floor_area(r: Rect2i, y: int) -> int:
		var n := 0
		for z in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if s(x, y - 1, z):
					n += 1
		return n

	func reach_area(seen: Dictionary, r: Rect2i, y: int) -> int:
		var n := 0
		for z in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if seen.has(Vector3i(x, y, z)) or seen.has(Vector3i(x, y + 1, z)):
					n += 1
		return n

	func near(seen: Dictionary, p: Vector2i, y: int, rad: int) -> bool:
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if dx * dx + dz * dz <= rad * rad and seen.has(Vector3i(p.x + dx, y, p.y + dz)):
					return true
		return false
