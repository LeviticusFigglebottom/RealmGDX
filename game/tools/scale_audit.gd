extends SceneTree
## Human-scale audit (docs/SCALE.md, docs/WALKABILITY.md): measures built volumes against the player
## capsule (26 voxels tall, radius 4.5, steps <= 4) at 1/16 m. Read-only: builds into scratch volumes.
## Run: godot --headless --path game --script res://tools/scale_audit.gd -- [cottages] [region] [dungeon] [people] [n=200]

const CAP_H := 26
const CAP_R := 4.5
const STEP := 4
const HEAD_2M := 32

var _solid := PackedByteArray()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var all := args.is_empty() or (args.size() == 1 and args[0].begins_with("n="))
	var n := 200
	for a: String in args:
		if a.begins_with("n="):
			n = int(a.substr(2))
	if all or "people" in args:
		_people()
	if all or "cottages" in args:
		_cottages(n)
	if all or "dungeon" in args:
		_dungeon()
	if all or "region" in args:
		_region()
	quit()


func _solid_table(pal: VoxelPalette) -> void:
	_solid.resize(256)
	_solid.fill(0)
	var e: Array = pal.get("_entries")
	for i in range(1, mini(256, e.size())):
		_solid[i] = 1 if float(e[i][1]) <= 0.0 else 0


func _s(vol: VoxelVolume, x: int, y: int, z: int) -> bool:
	return _solid[vol.get_voxel(x, y, z)] == 1


## Clear air above a standing level (stops at any collision-solid voxel), capped.
func _head(vol: VoxelVolume, x: int, y: int, z: int, cap := 80) -> int:
	for k in cap:
		if _s(vol, x, y + k, z):
			return k
	return cap


# ---------------------------------------------------------------- people

func _people() -> void:
	var pal := VoxelPalette.new()
	_solid_table(pal)
	var hs: Array[int] = []
	for s in range(0, 200):
		var look := NpcLook.from_reference_villager() if s == 0 else NpcLook.generate(s, pal)
		var v: VoxelVolume = VillagerBuilder.new(pal, look).build()
		var top := 0
		var sz := v.get_size()
		for y in sz.y:
			for z in sz.z:
				for x in sz.x:
					if v.get_voxel(x, y, z) != 0:
						top = maxi(top, y + 1)
		hs.append(top)
	hs.sort()
	print("PEOPLE villager height: reference %d vox; generated 200: min %d median %d max %d vox" % [hs[0] if false else _ref_h(pal), hs[0], hs[hs.size() / 2], hs[-1]])


func _ref_h(pal: VoxelPalette) -> int:
	var v: VoxelVolume = VillagerBuilder.new(pal, NpcLook.from_reference_villager()).build()
	var sz := v.get_size()
	var top := 0
	for y in sz.y:
		for z in sz.z:
			for x in sz.x:
				if v.get_voxel(x, y, z) != 0:
					top = maxi(top, y + 1)
	return top


# ---------------------------------------------------------------- cottages

func _cottages(n: int) -> void:
	var pal := VoxelPalette.new(&"town")
	_solid_table(pal)
	var agg := {}
	for i in n + 1:
		var plan := BuildingPlan.from_reference_cottage() if i == 0 else BuildingPlan.generate(1000 + i, {}, pal)
		var r := _cottage(plan, pal)
		var tag := "REF" if i == 0 else str(1000 + i)
		if i < 3:
			print("DOORROW %s (wall plane z1 / inner z1-1 at stand+10): %s  open both planes %d" % [tag, r.door_row, r.door_open_w])
		var line := "COTTAGE %s cult %s st %.1f bay %d %dx%d plate %d plinth %d | door %dx%d (plank %s) | GF head min/med %d/%d, area>=26 %.1f m2 >=32 %.1f m2 of %.1f, capsule-centre %.1f m2 | win sill/head +%d/+%d" % [
				tag, plan.culture, plan.storeys, plan.bay, plan.bays_x, plan.bays_z, plan.plate, plan.plinth_top,
				r.door_w, r.door_h, r.door_plank, r.gf_min, r.gf_med, r.gf26, r.gf32, r.gf_all, r.gf_cap, 5, 16]
		if plan.storeys > 1.0:
			line += " | UP h %d: area>=26 %.1f >=32 %.1f of %.1f m2, max head %d, floor holes %d" % [plan.upper.h, r.up26, r.up32, r.up_all, r.up_max, r.up_holes]
		if not plan.lean_to.is_empty():
			line += " | LEAN head min/max %d/%d area>=26 %.1f of %.1f reach %s" % [r.lt_min, r.lt_max, r.lt26, r.lt_all, r.lt_reach]
		if not plan.wing.is_empty():
			line += " | WING head min %d reach %s" % [r.wg_min, r.wg_reach]
		if not plan.porch.is_empty():
			line += " | PORCH %s" % plan.porch.style
		line += " | approach rises %s | outside head min %d" % [str(r.rises), r.out_head]
		print(line)
		for k: String in ["door_w", "door_h", "gf_min", "gf26", "gf_cap", "up26", "up32", "up_all", "lt_min", "lt_max", "out_head"]:
			if r.has(k) and (k.begins_with("up") == false or plan.storeys > 1.0) and (k.begins_with("lt") == false or not plan.lean_to.is_empty()):
				if not agg.has(k):
					agg[k] = []
				agg[k].append(r[k])
		var key := "st%.1f" % plan.storeys
		agg[key] = agg.get(key, 0) + 1
		if plan.storeys > 1.0 and r.up_holes == 0:
			agg["no_stairs"] = agg.get("no_stairs", 0) + 1
		if plan.storeys == 1.5:
			if not agg.has("up26_15"):
				agg["up26_15"] = []
			agg["up26_15"].append(r.up26)
		if r.max_rise > STEP:
			agg["approach_over_step"] = agg.get("approach_over_step", 0) + 1
		if not plan.lean_to.is_empty() and not r.lt_reach:
			agg["lean_sealed"] = agg.get("lean_sealed", 0) + 1
		if not plan.wing.is_empty() and not r.wg_reach:
			agg["wing_sealed"] = agg.get("wing_sealed", 0) + 1
		if not plan.wing.is_empty():
			agg["wings"] = agg.get("wings", 0) + 1
		if not plan.lean_to.is_empty():
			agg["leans"] = agg.get("leans", 0) + 1
		if r.out_head < CAP_H:
			agg["porch_low"] = agg.get("porch_low", 0) + 1
	print("COTTAGE_SUMMARY %s" % _summ(agg))


func _summ(agg: Dictionary) -> String:
	var out := ""
	for k: String in agg:
		var v: Variant = agg[k]
		if v is Array:
			var a: Array = (v as Array).duplicate()
			a.sort()
			out += "%s[min %s med %s max %s n %d] " % [k, str(a[0]), str(a[a.size() / 2]), str(a[-1]), a.size()]
		else:
			out += "%s=%s " % [k, str(v)]
	return out


func _cottage(plan: BuildingPlan, pal: VoxelPalette) -> Dictionary:
	var lx := plan.length_x()
	var lz := plan.length_z()
	var ox := 50
	var oy := 20
	var oz := 60
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lx + 100, 190, lz + 130))
	pal.apply_to(vol)
	var c := CottageBuilder.new(vol, pal, plan, Vector3i(ox, oy, oz))
	c.build()
	var r := {}
	var stand := oy + 7
	var x0 := c.x0
	var x1 := c.x1
	var z0 := c.z0
	var z1 := c.z1
	# Door: the opening in the wall plane (d = 0, z = z1), measured at the door bay.
	var db := plan.door_bay()
	var a := x0 + db * plan.bay + 2
	var b := a + plan.bay - 3
	var w := 0
	for x in range(a - 4, b + 5):
		if not _s(vol, x, stand + 10, z1):
			w += 1
	var cx := (a + b) / 2
	r.door_w = w
	r.door_h = _head(vol, cx, stand, z1)
	r.door_plank = "solid" if _s(vol, cx, stand + 10, z1 - 1) else "open"
	var row := ""
	for x in range(a - 4, b + 5):
		row += ("#" if _s(vol, x, stand + 10, z1) else ".") + ("#" if _s(vol, x, stand + 10, z1 - 1) else ".") + " "
	r.door_row = row
	r.door_open_w = 0
	for x in range(a - 4, b + 5):
		if not _s(vol, x, stand + 10, z1) and not _s(vol, x, stand + 10, z1 + 1):
			r.door_open_w += 1
	# Ground floor headroom over the main range.
	var heads: Array[int] = []
	var hmap := {}
	for z in range(z0 + 1, z1):
		for x in range(x0 + 1, x1):
			var h := 0 if _s(vol, x, stand, z) else _head(vol, x, stand, z)
			heads.append(h)
			hmap[Vector2i(x, z)] = h
	heads.sort()
	r.gf_min = heads[0]
	r.gf_med = heads[heads.size() / 2]
	r.gf_all = heads.size() / 256.0
	r.gf26 = heads.filter(func(h: int) -> bool: return h >= CAP_H).size() / 256.0
	r.gf32 = heads.filter(func(h: int) -> bool: return h >= HEAD_2M).size() / 256.0
	var capc := 0
	for k: Vector2i in hmap:
		var ok := true
		for dz in range(-5, 6):
			for dx in range(-5, 6):
				# cell box [x, x+1] within CAP_R of the centre (k + 0.5)
				var ddx := maxf(absf(dx) - 0.5, 0.0)
				var ddz := maxf(absf(dz) - 0.5, 0.0)
				if ddx * ddx + ddz * ddz >= CAP_R * CAP_R:
					continue
				var q := k + Vector2i(dx, dz)
				if hmap.get(q, 0) < CAP_H:
					ok = false
					break
			if not ok:
				break
		if ok:
			capc += 1
	r.gf_cap = capc / 256.0
	# Upper floor.
	if plan.storeys > 1.0:
		var su := oy + plan.plate + 3
		var uh: Array[int] = []
		var holes := 0
		for z in range(c.rz0 + 1, c.rz1):
			for x in range(x0 + 1, x1):
				if not _s(vol, x, su - 1, z):
					holes += 1
				uh.append(0 if _s(vol, x, su, z) else _head(vol, x, su, z))
		uh.sort()
		r.up_all = uh.size() / 256.0
		r.up26 = uh.filter(func(h: int) -> bool: return h >= CAP_H).size() / 256.0
		r.up32 = uh.filter(func(h: int) -> bool: return h >= HEAD_2M).size() / 256.0
		r.up_max = uh[-1]
		r.up_holes = holes
	# Reachability: flood the body band from just inside the door (door leaf treated as open).
	var reach := _flood(vol, Vector3i(cx, stand + 2, z1 - 2), stand, x0 - 40, x1 + 40, z0 - 2, z1 + 60, z1, a, b)
	if not plan.lean_to.is_empty():
		var l: Dictionary = plan.lean_to
		var dep: int = l.depth
		var gx := x1 if l.side == &"east" else x0
		var xlo := mini(gx, gx + dep if l.side == &"east" else gx - dep)
		var lz0 := z0 + int(l.z_lo_bays) * plan.bay
		var lh: Array[int] = []
		var hit := false
		for z in range(lz0 + 1, z1):
			for x in range(xlo + 1, xlo + dep):
				lh.append(0 if _s(vol, x, stand, z) else _head(vol, x, stand, z))
				if reach.has(Vector3i(x, stand + 2, z)):
					hit = true
		lh.sort()
		r.lt_min = lh[0]
		r.lt_max = lh[-1]
		r.lt_all = lh.size() / 256.0
		r.lt26 = lh.filter(func(h: int) -> bool: return h >= CAP_H).size() / 256.0
		r.lt_reach = hit
	if not plan.wing.is_empty():
		var wd: Dictionary = plan.wing
		var wl: int = int(wd.bays) * plan.bay
		var wx0 := x0 if wd.side == &"west" else x1 - wl
		var wz1 := z1 + int(wd.depth) * plan.bay
		var wm := 999
		var hit := false
		for z in range(z1 + 2, wz1):
			for x in range(wx0 + 1, wx0 + wl):
				wm = mini(wm, 0 if _s(vol, x, stand, z) else _head(vol, x, stand, z))
				if reach.has(Vector3i(x, stand + 2, z)):
					hit = true
		r.wg_min = wm
		r.wg_reach = hit
	for x in range(a + 1, b):
		for y in range(stand, stand + CAP_H + 2):
			if vol.get_voxel(x, y, z1 - 1) in pal.groups[plan.materials.door] or vol.get_voxel(x, y, z1 - 1) in pal.groups[&"iron"]:
				vol.set_voxel(x, y, z1 - 1, 0)
	# Approach to the door from the street: standing levels along the door's centre line.
	var levels: Array[int] = []
	for z in range(z1 + 14, z1 - 3, -1):
		var top := oy - 1
		for y in range(oy - 8, oy + 14):
			if _s(vol, cx, y, z):
				top = maxi(top, y)
		# only count solids that are reachable from above (not the lintel)
		var lv := oy
		for y in range(oy + 13, oy - 9, -1):
			if _s(vol, cx, y, z) and not _s(vol, cx, y + 1, z) and y + 1 <= oy + 8:
				lv = y + 1
				break
		levels.append(maxi(lv, oy))
	var rises: Array[int] = []
	var mr := 0
	for i in range(1, levels.size()):
		var d := levels[i] - levels[i - 1]
		if d != 0:
			rises.append(d)
		mr = maxi(mr, d)
	r.rises = rises
	r.max_rise = mr
	# Headroom outside the door (porch, hood, lamp): along the approach, over the standing level.
	var oh := 999
	for i in levels.size():
		var z := z1 + 14 - i
		if z <= z1:
			continue
		oh = mini(oh, _head(vol, cx, levels[i], z))
	r.out_head = oh
	return r


## 6-connected air flood within the body band [stand, stand + CAP_H); the door leaf (z1 - 1, a..b) counts
## as open, the wall plane z1 at the door is closed so the flood stays inside.
func _flood(vol: VoxelVolume, seed: Vector3i, stand: int, xa: int, xb: int, za: int, zb: int, z1: int, a: int, b: int) -> Dictionary:
	var seen := {seed: true}
	var q: Array[Vector3i] = [seed]
	var i := 0
	var dirs := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]
	while i < q.size():
		var p := q[i]
		i += 1
		for d: Vector3i in dirs:
			var n := p + d
			if seen.has(n) or n.y < stand or n.y >= stand + CAP_H or n.x < xa or n.x > xb or n.z < za or n.z > zb:
				continue
			if n.z == z1 and n.x >= a and n.x <= b:
				continue
			var door_leaf := n.z == z1 - 1 and n.x > a and n.x < b
			if _s(vol, n.x, n.y, n.z) and not door_leaf:
				continue
			seen[n] = true
			q.append(n)
		if q.size() > 400000:
			break
	return seen


# ---------------------------------------------------------------- dungeon

func _dungeon() -> void:
	var d := DungeonBuilder.new(DungeonPlan.from_reference())
	d.build()
	for e: Dictionary in d.anchors.doors:
		print("DUNGEON door w %d h %d style %s locked %s at %s" % [e.w, e.h, e.style, e.get("locked", false), str(e.hinge)])


# ---------------------------------------------------------------- region

func _region() -> void:
	var t := Time.get_ticks_msec()
	var r := RegionBuilder.new()
	r.v2 = OS.get_cmdline_user_args().has("v2")      # the release forest (trunk spacing, trails, raised crowns)
	r.build()
	_solid_table(r.pal)
	var nx := r.nx
	var nz := r.nz
	print("REGION built %dx%d in %d ms" % [nx, nz, Time.get_ticks_msec() - t])
	var col := Rect2i(32, 64, 320, 256)   # rig_village.gd COLLIDE, as the 64-chunk loop actually covers it
	var trunk_groups := {&"bark": "oak/stump", &"birch": "birch", &"pinebark": "pine", &"deadwood": "dead"}
	var gid := {}
	for g: StringName in trunk_groups:
		for id: int in r.pal.groups[g]:
			gid[id] = g
	var leaf_ids := {}
	for g: StringName in [&"oakleaf", &"birchleaf", &"pine"]:
		if r.pal.groups.has(g):
			for id: int in r.pal.groups[g]:
				leaf_ids[id] = true
	# Per column: blocked (a collision-solid voxel the capsule cannot step over or duck under) in forest.
	var N := nx * nz
	var blocked := PackedByteArray()
	blocked.resize(N)
	var inforest := PackedByteArray()
	inforest.resize(N)
	var trunk := PackedInt32Array()
	trunk.resize(N)
	trunk.fill(-1)
	var head_any := PackedInt32Array()     # first non-air above the stand (leaves included)
	head_any.resize(N)
	var head_solid := PackedInt32Array()
	head_solid.resize(N)
	var forest_n := 0
	var outside_col_forest := 0
	for z in nz:
		for x in nx:
			var i := z * nx + x
			if r.mat[i] != 5:
				continue
			inforest[i] = 1
			forest_n += 1
			if not col.has_point(Vector2i(x, z)):
				outside_col_forest += 1
			var s := r.gh(x, z) + 1
			var b := 0
			for y in range(s + STEP + 1, s + CAP_H):
				if _s(r.volume, x, y, z):
					b = 1
					break
			# a solid step 1..4 high with no room above it is also caught by the band; lone low stuff is steppable
			blocked[i] = b
			var v := r.volume.get_voxel(x, s + 10, z)
			if gid.has(v):
				trunk[i] = 1
			var ha := 80
			var hs := 80
			for k in range(0, 80):
				var id := r.volume.get_voxel(x, s + k, z)
				if leaf_ids.has(id) and ha == 80 and k > 0:
					ha = k
				if _solid[id] == 1 and hs == 80 and k > STEP:
					hs = k
				if ha < 80 and hs < 80:
					break
			head_any[i] = ha
			head_solid[i] = hs
	print("REGION forest columns %d (%.0f m2); outside rig_village collision %d (%.0f %%)" % [forest_n, forest_n / 256.0, outside_col_forest, 100.0 * outside_col_forest / maxf(1, forest_n)])
	print("REGION columns total %d, with collision in rig_village %d (%.1f %%)" % [N, col.get_area(), 100.0 * col.get_area() / N])
	# Trunk components at s+10 -> diameters by species.
	var lab := PackedInt32Array()
	lab.resize(N)
	lab.fill(-1)
	var comps: Array = []
	for i in N:
		if trunk[i] != 1 or lab[i] >= 0:
			continue
		var stack: Array[int] = [i]
		lab[i] = comps.size()
		var area := 0
		var sx := 0.0
		var sz := 0.0
		var grp: StringName = gid[r.volume.get_voxel(i % nx, r.gh(i % nx, i / nx) + 11, i / nx)]
		while not stack.is_empty():
			var c: int = stack.pop_back()
			area += 1
			sx += c % nx
			sz += c / nx
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var xx: int = c % nx + d.x
				var zz: int = c / nx + d.y
				if xx < 0 or zz < 0 or xx >= nx or zz >= nz:
					continue
				var j := zz * nx + xx
				if trunk[j] == 1 and lab[j] < 0:
					lab[j] = lab[i]
					stack.append(j)
		comps.append({area = area, g = grp, c = Vector2(sx / area, sz / area)})
	var by := {}
	for c: Dictionary in comps:
		var dia := 2.0 * sqrt(c.area / PI)
		if not by.has(c.g):
			by[c.g] = []
		by[c.g].append(dia)
	for g: StringName in by:
		var a: Array = by[g]
		a.sort()
		print("REGION trunk %s n %d diameter@0.6m vox min %.1f med %.1f max %.1f" % [trunk_groups[g], a.size(), a[0], a[a.size() / 2], a[-1]])
	# Nearest-neighbour trunk centre spacing.
	var nn: Array[float] = []
	for i in comps.size():
		var best := 1e9
		var ci: Vector2 = comps[i].c
		for j in comps.size():
			if j != i:
				best = minf(best, ci.distance_to(comps[j].c))
		nn.append(best)
	nn.sort()
	print("REGION trunk centre nearest-neighbour vox: min %.1f p10 %.1f med %.1f" % [nn[0], nn[nn.size() / 10], nn[nn.size() / 2]])
	# Overhead in the forest.
	var lowleaf := 0
	var lowsolid := 0
	var lowleaf2 := 0
	for i in N:
		if inforest[i] == 1 and blocked[i] == 0:
			if head_any[i] < CAP_H:
				lowleaf += 1
			if head_any[i] < HEAD_2M:
				lowleaf2 += 1
			if head_solid[i] < CAP_H:
				lowsolid += 1
	print("REGION forest open columns: tree canopy leaves below 26 vox (head inside leaves): %d; < 32: %d; solid overhead < 26: %d" % [lowleaf, lowleaf2, lowsolid])
	# Trunk-to-trunk clear gaps (trunks sampled 10 voxels up; area >= 9 to drop fragments).
	var tr: Array = comps.filter(func(c: Dictionary) -> bool: return c.area >= 9)
	var tg: Array = []
	var worst := []
	for i in tr.size():
		var ri := sqrt(tr[i].area / PI)
		for j in range(i + 1, tr.size()):
			var dd: float = (tr[i].c as Vector2).distance_to(tr[j].c)
			if dd > 60.0:
				continue
			var g := dd - ri - sqrt(tr[j].area / PI)
			tg.append(g)
			if g < CAP_R * 2.0:
				worst.append([g, tr[i].c, tr[j].c])
	tg.sort()
	print("REGION trunk pairs within 60 vox: %d; clear gap min %.1f p5 %.1f p10 %.1f med %.1f; < 9 vox (capsule cannot pass) %d; < 12.8 vox (< 0.8 m) %d" % [tg.size(), tg[0], tg[tg.size() / 20], tg[tg.size() / 10], tg[tg.size() / 2], tg.filter(func(g: float) -> bool: return g < 9.0).size(), tg.filter(func(g: float) -> bool: return g < 12.8).size()])
	worst.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	for k in mini(12, worst.size()):
		print("REGION tight trunk pair gap %.1f vox at %s - %s" % [worst[k][0], str(worst[k][1].round()), str(worst[k][2].round())])
	# Whole-map capsule reachability: a column is blocked if a collision-solid voxel sits in its body band
	# (above a 4-voxel step, below head height) or deep water covers it; a capsule centre needs 4.5 voxels of
	# clearance to every blocked column, and may climb at most STEP between neighbours.
	var gh := PackedInt32Array()
	gh.resize(N)
	var ball := PackedByteArray()
	ball.resize(N)
	for z in nz:
		for x in nx:
			var i := z * nx + x
			var g := r.gh(x, z)
			gh[i] = g
			var w := r.water[i] if i < r.water.size() else -1.0
			if w >= 0.0 and w - (g + 1) > 20.0:
				ball[i] = 1
				continue
			for y in range(g + 1 + STEP + 1, g + 1 + CAP_H):
				if _s(r.volume, x, y, z):
					ball[i] = 1
					break
	# Clearance by a brute disc test against blocked columns (radius 5).
	var offs: Array[Vector2i] = []
	for dz in range(-5, 6):
		for dx in range(-5, 6):
			var ddx := maxf(absf(dx) - 0.5, 0.0)
			var ddz := maxf(absf(dz) - 0.5, 0.0)
			if ddx * ddx + ddz * ddz < CAP_R * CAP_R:
				offs.append(Vector2i(dx, dz))
	var feas := PackedByteArray()
	feas.resize(N)
	for z in range(5, nz - 5):
		for x in range(5, nx - 5):
			var i := z * nx + x
			if ball[i] == 1:
				continue
			var ok := true
			var g0 := gh[i]
			for o: Vector2i in offs:
				var j := (z + o.y) * nx + x + o.x
				# also a body-band wall from neighbouring terrain more than a step higher
				if ball[j] == 1 or gh[j] - g0 > STEP + 21:
					ok = false
					break
			if ok:
				feas[i] = 1
	var seed := Vector2i(118, 214)
	var reach := PackedByteArray()
	reach.resize(N)
	var q: Array[int] = [seed.y * nx + seed.x]
	reach[q[0]] = 1
	var hd := 0
	while hd < q.size():
		var c := q[hd]
		hd += 1
		var cxx := c % nx
		var czz := c / nx
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var xx := cxx + d.x
			var zz := czz + d.y
			if xx < 0 or zz < 0 or xx >= nx or zz >= nz:
				continue
			var j := zz * nx + xx
			if reach[j] == 1 or feas[j] != 1 or gh[j] - gh[c] > STEP:
				continue
			reach[j] = 1
			q.append(j)
	var f_free := 0
	var f_feas := 0
	var f_reach := 0
	var f_near := 0
	for i in N:
		if inforest[i] != 1 or ball[i] == 1:
			continue
		f_free += 1
		if feas[i] == 1:
			f_feas += 1
		if reach[i] == 1:
			f_reach += 1
	# Trees whose trunk can be walked up to (a reachable centre within 10 voxels of the trunk edge).
	var trees_ok := 0
	for c: Dictionary in tr:
		var cc: Vector2 = c.c
		var rr := sqrt(c.area / PI) + 10.0
		var hit := false
		for dz in range(-int(rr), int(rr) + 1):
			for dx in range(-int(rr), int(rr) + 1):
				var xx := int(cc.x) + dx
				var zz := int(cc.y) + dz
				if xx >= 0 and zz >= 0 and xx < nx and zz < nz and reach[zz * nx + xx] == 1:
					hit = true
					break
			if hit:
				break
		if hit:
			trees_ok += 1
	print("REGION capsule reachability from spawn %s: reachable columns %d (%.0f %% of map); forest free cols %d, feasible centres %d (%.0f %%), reachable %d (%.0f %%); trees walk-up-able %d / %d" % [str(seed), q.size(), 100.0 * q.size() / N, f_free, f_feas, 100.0 * f_feas / maxf(1, f_free), f_reach, 100.0 * f_reach / maxf(1, f_free), trees_ok, tr.size()])
	var img := Image.create(nx, nz, false, Image.FORMAT_RGB8)
	for z in nz:
		for x in nx:
			var i := z * nx + x
			var c := Color(0.25, 0.25, 0.25)
			if ball[i] == 1:
				c = Color(0.8, 0.1, 0.1)
			elif reach[i] == 1:
				c = Color(0.3, 0.75, 0.3) if inforest[i] == 0 else Color(0.1, 0.5, 0.15)
			elif feas[i] == 1:
				c = Color(0.9, 0.75, 0.2)
			elif inforest[i] == 1:
				c = Color(0.45, 0.35, 0.2)
			if not r.v2 and x >= col.position.x and x < col.end.x and z >= col.position.y and z < col.end.y and (x == col.position.x or x == col.end.x - 1 or z == col.position.y or z == col.end.y - 1):
				c = Color(0.2, 0.5, 1.0)
			img.set_pixel(x, z, c)
	var outp := OS.get_environment("SCALE_OUT")
	if outp != "":
		var nm := "walk_map_v2_raw.png" if r.v2 else "walk_map_v1_raw.png"     # tools/scale_legend.py adds the key
		img.save_png(outp.path_join(nm))
		print("REGION wrote %s" % outp.path_join(nm))
	# Paths: width of the path material across the slice path near the cottage.
	var pw: Array[int] = []
	for x in range(150, 320, 10):
		var run := 0
		var best := 0
		for z in range(150, 260):
			if r.mat[z * nx + x] == 1:
				run += 1
				best = maxi(best, run)
			else:
				run = 0
		if best > 0:
			pw.append(best)
	print("REGION path material run across z at x 150..310: %s vox" % str(pw))
