extends SceneTree
## Every plant, stone and dead tree of the open country stands where such a thing can stand. The country is opened as the game opens it,
## then the pages with settlements and with water are sown by the pager's own code (scatter, dressings' trees, set pieces' trees) and by
## the carpet's (GroundCarpet.cell_plants), and each foot is asked:
##   PI1  small plants: what stands in water shows over it, stalk and all; only what lies on the bed lies under it, and there no deeper
##        than one sees; whatever lives on dry ground stands on it
##   PI2  small plants: none grows through a house's floor or off the ground
##   PI3  trees, shrubs, stones: none in water, in a house, in the air or buried, no bough through a house's wall
## Burnt stands and fields of the slain by a settlement are named, not judged.
##   godot --headless --path game --script res://world/nature/tests/test_plants_in_place.gd [-- seed=2] [rev=2] [pages=4] [small=0] [list=1] [plant=wade|crown|water]
## plant=wade: the carpet asks nothing of the water, as before; plant=crown: the houses
## are 5 m wider than they are; plant=water: every water stands 1.5 m higher. Each must be found: the test fails.
## 29 December, seed 1, eight pages, before the cure: 170 012 of 1 336 881 small plants stood in water, 137 508 of them deeper than 0.6 m.

const Lib := preload("res://tests/saves/home_land_lib.gd")
const Plants := preload("res://world/nature/plant_meshes.gd")
const Bank := preload("res://world/foliage/voxel_flora_bank.gd")
const WALL_M := 3.2                   # so high a house's wall is certain
const BED := ["pebbles", "shells", "flints"]      # these lie on the bed
const RINGS := ["near", "mid", "far"]

var fails := 0
var args: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


var _high := {}                       # kind -> how high its mesh stands
var _lift := 0.0                      # planted: so much more water


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _num(key: String, d: int) -> int:
	for a: String in args:
		if a.begins_with(key + "="):
			return a.get_slice("=", 1).to_int()
	return d


static func _add(bad: Dictionary, what: String, kind: String, at: Vector3, much := 0.0) -> void:
	if not bad.has(what):
		bad[what] = {}
	var k: Dictionary = bad[what]
	if not k.has(kind):
		k[kind] = [0, at, much]
	k[kind][0] += 1
	if much > float(k[kind][2]):
		k[kind][1] = at
		k[kind][2] = much


static func _said(bad: Dictionary, what: String) -> String:
	var n := 0
	var out: Array = []
	for k: String in bad.get(what, {}):
		var e: Array = bad[what][k]
		n += int(e[0])
		out.append("%s %d (worst %.2f at %s)" % [k, e[0], e[2], (e[1] as Vector3).snappedf(0.1)])
	out.sort()
	return "%d: %s" % [n, ", ".join(out)]


static func _count(bad: Dictionary, what: String) -> int:
	var n := 0
	for k: String in bad.get(what, {}):
		n += int(bad[what][k][0])
	return n


## Metres of drawn water over the ground at (x, z), 0 where none is drawn.
func _deep(rg: RegionPager, f: RegionPageField, x: float, z: float, y: float) -> float:
	var top: float = RegionPager.Water.top(f, floori((x - f.x0) * 2.0), floori((z - f.z0) * 2.0))
	return maxf(top + _lift - y, 0.0) if top > -999.0 else 0.0


## The houses' own footprints, turned as they stand (no yards, no eaves).
static func _houses(d: RegionDesign, wider := 0.0) -> Array:
	var out: Array = []
	for st: Dictionary in d.sites:
		for r: Rect2 in RegionSites.own_ground(st):
			out.append([r, float(st["y"])])
	if wider > 0.0:
		for h: Array in out:
			h[0] = (h[0] as Rect2).grow(wider)
	return out


func _run() -> void:
	args = Array(OS.get_cmdline_user_args())
	var tmp := OS.get_user_data_dir().path_join("plants_in_place")
	DirAccess.make_dir_recursive_absolute(tmp)
	var sd := _num("seed", 1)
	var lv: LivingValley = await Lib.open(self, tmp, {"seed": sd, "home_land_seed": sd, "country_rev": _num("rev", RegionSwitch.NEW_JOURNEYS)})
	var rg: RegionPager = lv.world.region
	var d := rg.design
	var houses := _houses(d, 5.0 if args.has("plant=crown") else 0.0)
	var carpet := GroundCarpet.new()
	carpet.setup(lv.world.overworld, rg, rg.seed_val, "", 1.0)
	if args.has("plant=wade"):
		carpet.wade = {}
	_lift = 1.5 if args.has("plant=water") else 0.0
	for kind: String in ThemeData.load_json("lands/ground_plants.json")["kinds"]:
		for v: Vector3 in (Plants.build(kind)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			_high[kind] = maxf(float(_high.get(kind, 0.0)), v.y)
	var bad := {}
	var seen := {}
	var n_small := 0
	var n_big := 0
	var pages := _pages(rg, houses)
	for pid: Vector2i in pages:
		var f := RegionPageField.new()
		f.setup_page(d, pid, rg.seed_val, rg.use_native)
		f.build_page()
		var pr := RegionGrid.page_rect(pid)
		var here := houses.filter(func(h: Array) -> bool: return pr.grow(50.0).intersects(h[0]))
		var t0 := Time.get_ticks_msec()
		for q in RegionGrid.BLOCKS * RegionGrid.BLOCKS:
			n_big += _big(rg, f, pid, RegionGrid.block_rect(pid, Vector2i(q % RegionGrid.BLOCKS, floori(float(q) / RegionGrid.BLOCKS))), here, bad, seen)
		var t1 := Time.get_ticks_msec()
		n_small += _small(carpet, rg, f, pr, here, bad, seen) if _num("small", 1) == 1 else 0
		print("     page %s: %d houses, %d big, %d small so far, %d + %d ms" % [pid, here.size(), n_big, n_small, t1 - t0, Time.get_ticks_msec() - t1])
	_dead_ground(rg, houses, bad)
	print("     seed %d, country %d: %d pages, %d trees, shrubs and stones, %d small plants" % [sd, lv.session.country_rev, pages.size(), n_big, n_small])
	for what: String in bad:
		print("     ", what, " ", _said(bad, what))
	_ok(n_big > 2000 and houses.size() > 10, "the country has its plants and its houses")
	if _num("small", 1) == 1:
		_ok(n_small > 50000 and _count(bad, "small drowned") + _count(bad, "small, of dry ground, in water") == 0, "PI1 of the small plants none is drowned, none of dry ground stands in water")
		_ok(_count(bad, "small in a house") + _count(bad, "small off the ground") == 0, "PI2 none grows in a house or off the ground")
	_ok(["big in water", "big in a house", "big in the air", "big buried", "bough in a wall"].all(func(w: String) -> bool: return _count(bad, w) == 0), "PI3 no tree, shrub or stone in water, in a house, in the air or buried, no bough in a wall")
	if args.all(func(a: String) -> bool: return not a.begins_with("plant=")):
		_planted(rg, carpet, pages)
	print("PLANTS IN PLACE done, FAILS %d" % fails)
	carpet.free()
	await Lib.close(self, lv)
	quit(1 if fails > 0 else 0)


## The fault itself, planted: it must be found.
func _planted(rg: RegionPager, carpet: GroundCarpet, pages: Array) -> void:
	var pid: Vector2i = pages[pages.size() - 1]
	var f := RegionPageField.new()
	f.setup_page(rg.design, pid, rg.seed_val, rg.use_native)
	f.build_page()
	var pr := RegionGrid.page_rect(pid)
	var was := carpet.wade
	carpet.wade = {}
	var bad := {}
	_small(carpet, rg, f, Rect2(pr.position + pr.size * 0.25, pr.size * 0.5), [], bad, {})
	carpet.wade = was
	var n := _count(bad, "small drowned") + _count(bad, "small, of dry ground, in water")
	_ok(n > 100, "PI1 planted, a carpet that asks nothing of the water: %d are found" % n)


## The open pages with the most houses, and those with the most water.
func _pages(rg: RegionPager, houses: Array) -> Array:
	var rows: Array = []
	for pid: Vector2i in rg.design.open_pages():
		var r := RegionGrid.page_rect(pid)
		var h := houses.filter(func(a: Array) -> bool: return r.intersects(a[0])).size()
		var w := 0
		for k in 256:
			var p := r.position + Vector2(float(k % 16) + 0.5, floorf(float(k) / 16.0) + 0.5) * r.size / 16.0
			w += 1 if rg.design.water_at(p.x, p.y) > -900.0 else 0
		rows.append([pid, h, w])
	var n := _num("pages", 4)
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1] or (a[1] == b[1] and a[0] < b[0]))
	var out: Array = rows.slice(0, ceili(n * 0.5)).map(func(a: Array) -> Vector2i: return a[0])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2] or (a[2] == b[2] and a[0] < b[0]))
	for a: Array in rows:
		if out.size() < n and not out.has(a[0]):
			out.append(a[0])
	return out


func _big(rg: RegionPager, f: RegionPageField, pid: Vector2i, br: Rect2, houses: Array, bad: Dictionary, seen: Dictionary) -> int:
	var gen := VoxelOverworld.new()
	gen.setup_page(rg.design, f, rg.overworld, rg.seed_val + pid.x * 7919 + pid.y * 104729)
	var ko := RegionSites.keep_outs(rg.design.sites, br)
	gen.keep_rects = ko[0]
	gen.keep_clear = rg._keep_clear(ko[1], br)
	var b := {}
	gen.scatter_flora(b, br)
	SettlementDress.add_trees(rg.design.sites, gen, b, br)
	rg.places.add_trees(b, br, func(x: float, z: float) -> float: return f.surface_at(x, z))
	rg._off_the_way(b, gen, br)
	gen.free()
	var bank := rg.overworld.bank
	var n := 0
	for key: String in b:
		var kind := key.get_slice("|", 2)
		var tree: bool = bank.is_tree(kind)
		var arr: Array = bank.arrays.get(kind + "@near", bank.arrays.get(kind, []))
		if arr.is_empty() and is_instance_valid(bank.region):
			var ra: Dictionary = bank.region.arrays
			arr = ra.get(kind + "@near", ra.get(kind, []))
		for xf0: Transform3D in b[key]:
			var xf := FloraField.pose(xf0, tree)
			var at := xf.origin
			n += 1
			seen[kind] = true
			var deep := _deep(rg, f, at.x, at.z, f.surface_at(at.x, at.z))
			if deep > 0.05:
				_add(bad, "big in water", kind, at, deep)
			var gap := at.y - f.surface_at(at.x, at.z)
			if kind in ["charred_snag", "oak_dead"] and houses.any(func(h: Array) -> bool: return (h[0] as Rect2).grow(45.0).has_point(Vector2(at.x, at.z))):
				_add(bad, "dead tree by a house", kind, at)
			if gap > 0.12:
				_add(bad, "big in the air", kind, at, gap)
			elif gap < -0.6:
				_add(bad, "big buried", kind, at, -gap)
			for h: Array in houses:
				var hr: Rect2 = h[0]
				if hr.grow(9.0).has_point(Vector2(at.x, at.z)):
					if hr.has_point(Vector2(at.x, at.z)):
						_add(bad, "big in a house", kind, at, 1.0)
					elif not arr.is_empty():
						var inn := hr.grow(-0.25)
						var c := 0
						var low := at.y + WALL_M
						for v: Vector3 in (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array):
							var p := xf * v
							if p.y < low and inn.has_point(Vector2(p.x, p.z)):
								c += 1
						if c > 0:
							_add(bad, "bough in a wall", kind, at, float(c))
	return n


func _small(carpet: GroundCarpet, rg: RegionPager, f: RegionPageField, pr: Rect2, houses: Array, bad: Dictionary, seen: Dictionary) -> int:
	var n := 0
	var n_wet := 0
	var c0 := Vector2i((pr.position / GroundCarpet.CELL).round())
	var m := int(round(pr.size.x / GroundCarpet.CELL))
	for j in m:
		for i in m:
			var c := c0 + Vector2i(i, j)
			var r := Rect2(Vector2(c) * GroundCarpet.CELL, Vector2.ONE * GroundCarpet.CELL)
			var mid := r.get_center()
			var by_house := houses.filter(func(h: Array) -> bool: return r.intersects(h[0]))
			var wet: bool = f.river_edge_at(mid.x, mid.y) < 8.0 or f.water_at(mid.x, mid.y) > -900.0
			if not wet and by_house.is_empty() and posmod(c.x * 7 + c.y * 13, 16) != 0:
				continue
			for ring: String in RINGS:
				var got := carpet.cell_plants(ring, c, f, false, 1.0)
				for kind: String in got:
					if kind.begins_with("fly_") or kind == GroundCarpet.SHAFT:
						continue
					seen["~" + kind] = true
					var buf: PackedFloat32Array = got[kind]
					for o in range(0, buf.size(), 16):
						n += 1
						var at := Vector3(buf[o + 3], buf[o + 7], buf[o + 11])
						var sy := buf[o + 5]
						var deep := _deep(rg, f, at.x, at.z, at.y)
						if deep > 0.075:
							n_wet += 1
							var over := float(_high[kind]) * sy - deep
							if (kind in BED and deep > 0.4) or (not kind in BED and over < minf(0.25, 0.6 * float(_high[kind]) * sy)):
								_add(bad, "small drowned", kind, at, deep)
							elif not carpet.wade.has(kind):
								_add(bad, "small, of dry ground, in water", kind, at, deep)
						var gap := at.y - f.surface_at(at.x, at.z)
						if absf(gap) > 0.5:
							_add(bad, "small off the ground", kind, at, absf(gap))
						if f.road_edge_at(at.x, at.z) < -0.35 and not f.mat_at(at.x, at.z) in [RegionPageField.Mat.LUSH, RegionPageField.Mat.MEADOW, RegionPageField.Mat.DRY]:      # turf over a road's bed bears grass
							_add(bad, "small on a road", kind, at, sy)
						for h: Array in by_house:
							if (h[0] as Rect2).has_point(Vector2(at.x, at.z)):
								_add(bad, "small in a house", kind, at, sy)
	print("     %d small plants stand in water" % n_wet)
	return n


## Which ground is dead is said here by itself, not read from the rule's own table.
func _dead_ground(rg: RegionPager, houses: Array, bad: Dictionary) -> void:
	var d := rg.design
	for it: Dictionary in rg.places.items_in(Rect2(-d.half, -d.half, d.half * 2.0, d.half * 2.0)):
		if not String(it["kind"]) in ["burnt", "battle"]:
			continue
		var p: Vector2 = it["pos"]
		var best := INF
		for h: Array in houses:
			var hr: Rect2 = h[0]
			best = minf(best, p.distance_to(Vector2(clampf(p.x, hr.position.x, hr.end.x), clampf(p.y, hr.position.y, hr.end.y))))
		_add(bad, "dead ground by a home" if best < 100.0 else "dead ground further off", it["kind"], Vector3(p.x, best, p.y), 1000.0 - minf(best, 999.0))
