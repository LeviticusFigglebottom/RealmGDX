extends SceneTree
## Site dungeon entrance pieces (docs/slice/site-dungeons/ENTRANCES.md): every entrance id of the theme's kinds.json
## has a recipe and builds for SEEDS seeds x tiers 1/3/5 x 4 biome families inside the voxel budget; the same plan
## gives the same voxels, a different seed different voxels; a capsule walks from the volume's front edge to door_pos
## (WALK seeds per family and tier), the centreline from the edge to the door stays >= 20 wide x 40 high with steps of
## rise <= 4 and treads >= 6, the door and trigger lie inside the volume; the pieces of the open country's places leave
## nothing in the air and are as big in every family and culture; and real planner plans build.
## godot --headless --path game --script res://world/dungeons/tests/test_site_dungeon_entrance.gd [-- --seeds N --walk N --id x,y]

const CAP_H := 26
const STEP := 4
const FAMILIES := ["temperate", "cold", "arid", "volcanic"]
const TIERS := [1, 3, 5]
const MAX_CELLS := 16000000
const MAX_SOLID := 6000000
const MAX_MS := 4000.0
const LOOSE_MAX := 6              # voxels: a blade of grass whose root a later stroke took

var _pass := 0
var _fail := 0
var SEEDS := 20
var WALK := 2
var ONLY := ""


func _ok(id: String, ok: bool, what: String, got: String = "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, (" -- " + got) if got != "" else ""])
	if ok:
		_pass += 1
	else:
		_fail += 1


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--seeds" and i + 1 < args.size():
			SEEDS = int(args[i + 1])
		if args[i] == "--walk" and i + 1 < args.size():
			WALK = int(args[i + 1])
		if args[i] == "--id" and i + 1 < args.size():
			ONLY = args[i + 1]
	call_deferred("_run")


static func plan_for(eid: String, seed: int, tier: int, family: String, culture := "") -> Dictionary:
	return {entrance_piece = eid, seed = seed, tier = tier, family = family,
		era_layers = [{era = "builder" if culture != "" else "formed", culture = culture}]}


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== SITE DUNGEON ENTRANCES ===")
	var TH := SiteDungeonPlanner.theme_kinds()
	var ED := SiteDungeonEntrance.data()
	var ents: Dictionary = ED.get("entrances", {})
	var kinds: Dictionary = TH.get("kinds", {})
	var missing: Array = []
	var culture_of := {}
	for k: String in kinds:
		var e := String((kinds[k] as Dictionary).get("entrance", ""))
		if not ents.has(e):
			missing.append(e)
		var bc: Array = ((kinds[k] as Dictionary).get("builder_cultures", {}) as Dictionary).keys()
		bc.sort()
		culture_of[e] = bc
	_ok("E0", missing.is_empty() and ents.size() >= 25 and kinds.size() >= 25, "every kinds.json entrance has a recipe (25 kinds, cloud DB)", str(missing))
	var styles := {}
	for e: String in ents:
		styles[String((ents[e] as Dictionary).style)] = true
	_ok("E1", styles.size() == ents.size(), "one generator style per entrance id", "%d styles / %d ids" % [styles.size(), ents.size()])
	var ids: Array = ents.keys()
	ids.sort()
	for eid: String in ids:
		if ONLY != "" and not eid in ONLY.split(","):
			continue
		var cults: Array = culture_of.get(eid, [""])
		var built := 0
		var bad: Array = []
		var hashes := {}
		var ms_sum := 0.0
		var ms_max := 0.0
		var cells_max := 0
		var solid_max := 0
		var walk_bad: Array = []
		var walks := 0
		var wide_max := 0.0
		for fam: String in FAMILIES:
			for tier: int in TIERS:
				for s in SEEDS:
					var seed := 7001 + s * 104729 + tier * 31
					var cul := String(cults[s % cults.size()])
					var b := SiteDungeonEntrance.build(plan_for(eid, seed, tier, fam, cul))
					if b.is_empty():
						bad.append("%s t%d s%d: empty" % [fam, tier, seed])
						continue
					built += 1
					var vol: VoxelVolume = b.volume
					var sz: Vector3i = b.size
					var cells := sz.x * sz.y * sz.z
					var data := vol.get_data()
					var solid := cells - data.count(0)
					ms_sum += float(b.build_ms)
					ms_max = maxf(ms_max, float(b.build_ms))
					cells_max = maxi(cells_max, cells)
					solid_max = maxi(solid_max, solid)
					wide_max = maxf(wide_max, sz.x / 16.0)
					hashes[String(b.voxel_hash)] = true
					var why := _shape_check(b)
					if why != "":
						bad.append("%s t%d s%d: %s" % [fam, tier, seed, why])
					if s < WALK:
						walks += 1
						var w := _walk(b)
						if w != "":
							walk_bad.append("%s t%d s%d %s: %s" % [fam, tier, seed, cul, w])
		var n := FAMILIES.size() * TIERS.size() * SEEDS
		_ok("B:%s" % eid, built == n and bad.is_empty(), "%d builds (4 families x tiers 1/3/5 x %d seeds), door and trigger inside" % [n, SEEDS],
			str(bad.slice(0, 3)) if not bad.is_empty() else "")
		_ok("U:%s" % eid, cells_max <= MAX_CELLS and solid_max <= MAX_SOLID and ms_max <= MAX_MS,
			"inside budget", "max %d cells, %d solid, %.1f m wide; build mean %.0f ms max %.0f ms" % [cells_max, solid_max, wide_max, ms_sum / maxi(built, 1), ms_max])
		_ok("V:%s" % eid, hashes.size() == built, "every seed/tier/family gives different voxels", "%d distinct / %d" % [hashes.size(), built])
		var a := SiteDungeonEntrance.build(plan_for(eid, 4242, 3, "temperate", String(cults[0])))
		var a2 := SiteDungeonEntrance.build(plan_for(eid, 4242, 3, "temperate", String(cults[0])))
		_ok("D:%s" % eid, String(a.voxel_hash) == String(a2.voxel_hash) and a.door_pos == a2.door_pos, "same plan, same voxels", String(a.voxel_hash))
		_ok("W:%s" % eid, walk_bad.is_empty(), "%d walks: capsule from the front edge to door_pos; centreline >= 20 x 40, rise <= 4, going >= 6" % walks,
			str(walk_bad.slice(0, 3)) if not walk_bad.is_empty() else "")
		if String((ents[eid] as Dictionary).style) in SiteEntrancePlaces.STYLES:
			_places(eid)
	# real plans from the planner
	var knobs := DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]})
	var RU := SiteDungeonPlanner.rules()
	var kk: Array = kinds.keys()
	kk.sort()
	var pbad: Array = []
	for k: String in kk:
		var rec := SiteDungeonRecord.from_dict({site_id = "e", seed = 99173, kind = k, tier = 4, biome = "pine_upland"})
		var p := SiteDungeonPlanner.plan(rec, knobs, RU, TH)
		var b := SiteDungeonEntrance.build(p)
		if b.is_empty() or _walk(b) != "":
			pbad.append(k)
	_ok("P0", pbad.is_empty(), "planner plans of every kind build a walkable entrance", str(pbad))
	# cloud DB: dens stand smaller (entrances.json sizes): every kind with a den share builds a walkable den mouth
	var dbad: Array = []
	var dn := 0
	for k: String in kk:
		if float(((kinds[k] as Dictionary).get("sizes", {}) as Dictionary).get("den", 0.0)) <= 0.0:
			continue
		for fam: String in FAMILIES:
			for s in 2:
				var rec := SiteDungeonRecord.from_dict({site_id = "d", seed = 5501 + s * 7907, kind = k, tier = 1, family = fam})
				rec["size"] = "den"
				var p := SiteDungeonPlanner.plan(rec, knobs, RU, TH)
				var b := SiteDungeonEntrance.build(p)
				dn += 1
				var why := "empty" if b.is_empty() else _shape_check(b)
				if why == "":
					why = _walk(b)
				if why != "":
					dbad.append("%s %s s%d: %s" % [k, fam, s, why])
	_ok("P1", dn > 0 and dbad.is_empty(), "every kind with dens builds a smaller den mouth, walkable, door and trigger inside (%d)" % dn, str(dbad.slice(0, 40)))
	print("SUMMARY: %d passed, %d failed (%d ms)" % [_pass, _fail, Time.get_ticks_msec() - t0])
	quit(0 if _fail == 0 else 1)


## The pieces of the open country's places: nothing hangs in the air, and size, way, door and cut are the same in every
## family and culture (dungeons/mouth_pieces.json is baked for one of them).
func _places(eid: String) -> void:
	var loose: Array = []
	var differ: Array = []
	for tier: int in TIERS:
		for s in 2:
			var seed := 9007 + s * 7919 + tier * 101
			var want := {}
			for v: Array in [["temperate", ""], ["volcanic", ""], ["tropical", "imperial"], ["hot", "wellfolk"]]:
				var b := SiteDungeonEntrance.build(plan_for(eid, seed, tier, v[0], v[1]))
				var l := _loose(b) if v[0] in ["temperate", "tropical"] else 0
				if l > LOOSE_MAX:
					loose.append("%s t%d s%d: %d" % [v[0], tier, seed, l])
				var m := SiteMouths.measure(b)
				var got := {size = b.size, ground = b.ground_y, door = b.door_pos, way = [b.way_w, b.way_h], mouth = m.mouth, dug = m.dug}
				if want.is_empty():
					want = got
				elif want != got:
					differ.append("%s/%s t%d s%d: %s, not %s" % [v[0], v[1], tier, seed, got, want])
	var bad: Array = []
	var biggest := Vector3i.ZERO
	for v: Array in [["den", 1], ["hold", 2], ["delve", 4], ["deep_delve", 6]]:
		for s in 3:
			var p := plan_for(eid, 311 + s * 6007, int(v[1]), "temperate")
			p["size"] = v[0]
			var b := SiteDungeonEntrance.build(p)
			biggest = biggest.max(b.size)
			var why := _shape_check(b)
			if why == "":
				why = _walk(b)
			if why == "" and b.size.x * b.size.y * b.size.z > MAX_CELLS:
				why = "too big: %s" % b.size
			if why != "":
				bad.append("%s t%d s%d: %s" % [v[0], v[1], s, why])
	_ok("Z:%s" % eid, bad.is_empty(), "every size band from den to deep delve walks and keeps the budget", str(bad.slice(0, 4)) if not bad.is_empty() else "biggest %s" % biggest)
	_ok("F:%s" % eid, loose.is_empty(), "nothing hangs in the air (2 seeds x 3 tiers x 2 families)", str(loose.slice(0, 4)) if not loose.is_empty() else "")
	_ok("S:%s" % eid, differ.is_empty(), "size, door, mouth and cut do not depend on family or culture", str(differ.slice(0, 2)) if not differ.is_empty() else "")


## The most voxels in one lump that touches nothing which stands on the volume's bottom, not even by a corner.
func _loose(b: Dictionary) -> int:
	var data := (b.volume as VoxelVolume).get_data()
	var sz: Vector3i = b.size
	var plane := sz.x * sz.z
	var lo := PackedInt32Array()                 # the solid runs of every column
	var hi := PackedInt32Array()
	var up := PackedInt32Array()
	var from := PackedInt32Array()
	from.resize(plane + 1)
	for c in plane:
		from[c] = lo.size()
		var top := (b.volume as VoxelVolume).get_column_top(c % sz.x, c / sz.x)
		var y := 0
		while y <= top:
			if data[c + y * plane] == 0:
				y += 1
				continue
			var y0 := y
			while y <= top and data[c + y * plane] != 0:
				y += 1
			lo.append(y0)
			hi.append(y - 1)
			up.append(up.size())
	from[plane] = lo.size()
	var root := func(i: int) -> int:
		while up[i] != i:
			up[i] = up[up[i]]
			i = up[i]
		return i
	for z in sz.z:
		for x in sz.x:
			var c := z * sz.x + x
			for o: Vector2i in [Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]:
				if x + o.x < 0 or x + o.x >= sz.x or z + o.y < 0:
					continue
				var d := c + o.x + o.y * sz.x
				for i in range(from[c], from[c + 1]):
					for j in range(from[d], from[d + 1]):
						if lo[i] <= hi[j] + 1 and lo[j] <= hi[i] + 1:
							var ra: int = root.call(i)
							var rb: int = root.call(j)
							if ra != rb:
								up[maxi(ra, rb)] = mini(ra, rb)
	var stands := {}
	var count := {}
	for i in lo.size():
		var r: int = root.call(i)
		count[r] = int(count.get(r, 0)) + hi[i] - lo[i] + 1
		if lo[i] == 0:
			stands[r] = true
	var most := 0
	for r: int in count:
		if not stands.has(r):
			most = maxi(most, int(count[r]))
	return most


func _shape_check(b: Dictionary) -> String:
	var sz: Vector3i = b.size
	var dp: Vector3i = b.door_pos
	var tb: Dictionary = b.trigger_box
	var inside := func(p: Vector3i) -> bool: return p.x >= 0 and p.y >= 0 and p.z >= 0 and p.x < sz.x and p.y < sz.y and p.z < sz.z
	if not inside.call(dp) or not inside.call(tb.lo) or not inside.call(tb.hi):
		return "door or trigger outside the volume"
	var lo: Vector3i = tb.lo
	var hi: Vector3i = tb.hi
	if hi.x - lo.x + 1 < 16 or hi.z - lo.z < 8 or dp.z < lo.z or dp.z > hi.z:
		return "trigger too small or not at the door"
	if int(b.ground_y) < 1 or int(b.ground_y) >= sz.y:
		return "ground_y out of range"
	var vol: VoxelVolume = b.volume
	if vol.get_voxel(dp.x, dp.y - 1, dp.z) == 0:
		return "door_pos does not stand on a floor"
	return ""


## A capsule flood from the front edge (+z) to door_pos, and the centreline gates. "" when it walks.
func _walk(b: Dictionary) -> String:
	var vol: VoxelVolume = b.volume
	var sz: Vector3i = b.size
	var data := vol.get_data()
	var G := int(b.ground_y)
	var dp: Vector3i = b.door_pos
	var sx := sz.x
	var szz := sz.z
	var solid := func(x: int, y: int, z: int) -> bool:
		if y < 0:
			return true
		if y >= sz.y:
			return false
		if x < 0 or z < 0 or x >= sx or z >= szz:
			return y < G
		return data[x + sx * (z + szz * y)] != 0
	var stand := func(x: int, y: int, z: int) -> bool:
		if not solid.call(x, y - 1, z):
			return false
		for k in range(0, CAP_H):
			if solid.call(x, y + k, z):
				return false
		return true
	var body := func(x: int, y: int, z: int) -> bool:
		for o: Vector2i in [Vector2i(4, 0), Vector2i(-4, 0), Vector2i(0, 4), Vector2i(0, -4), Vector2i(3, 3), Vector2i(-3, 3), Vector2i(3, -3), Vector2i(-3, -3)]:
			for k in range(STEP + 1, CAP_H, 2):
				if solid.call(x + o.x, y + k, z + o.y):
					return false
		return true
	# centreline: edge to the door at x = door.x
	var cx := dp.x
	var ys: Array = []
	var y := G
	for z in range(szz - 3, dp.z - 1, -1):
		var found := -1
		for d: int in [0, 1, -1, 2, -2, 3, -3, 4, -4]:
			if stand.call(cx, y + d, z):
				found = y + d
				break
		if found < 0:
			return "centreline blocked at z %d (y %d)" % [z, y]
		y = found
		ys.append(y)
		var l := 0
		while l < 30 and _clear_col(solid, cx - l - 1, y, z):
			l += 1
		var r := 0
		while r < 30 and _clear_col(solid, cx + r + 1, y, z):
			r += 1
		if not _clear_col(solid, cx, y, z) or l + r + 1 < 20:
			return "centreline clear %d wide x 40 at z %d" % [l + r + 1, z]
	var run := 0
	var first := true
	for i in range(1, ys.size()):
		if ys[i] != ys[i - 1]:
			if not first and run < 6:
				return "tread of %d at z %d" % [run, szz - 3 - i]
			first = false
			run = 1
		else:
			run += 1
	if absi(int(ys.back()) - dp.y) > 0:
		return "centreline ends at y %d, door at %d" % [ys.back(), dp.y]
	# capsule flood
	var start := Vector3i(cx, G, szz - 4)
	if not stand.call(start.x, start.y, start.z):
		return "no stand at the front edge"
	var seen := {}
	var q: Array[Vector3i] = [start]
	seen[start.x + sx * start.z] = true
	var qi := 0
	while qi < q.size():
		var p: Vector3i = q[qi]
		qi += 1
		if absi(p.x - dp.x) <= 2 and absi(p.z - dp.z) <= 2 and absi(p.y - dp.y) <= 1:
			return ""
		for d: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
			var nx := p.x + d.x
			var nzz := p.z + d.y
			if nx < 5 or nzz < 5 or nx >= sx - 5 or nzz >= szz - 2 or seen.has(nx + sx * nzz):
				continue
			for dy in range(STEP, -STEP - 1, -1):
				var ny := p.y + dy
				if stand.call(nx, ny, nzz) and body.call(nx, ny, nzz):
					seen[nx + sx * nzz] = true
					q.append(Vector3i(nx, ny, nzz))
					break
	return "capsule flood did not reach the door (%d cells)" % seen.size()


func _clear_col(solid: Callable, x: int, y: int, z: int) -> bool:
	for k in range(0, 40):
		if solid.call(x, y + k, z):
			return false
	return true
