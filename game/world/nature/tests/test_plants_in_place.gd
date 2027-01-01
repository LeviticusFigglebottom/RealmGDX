extends SceneTree
## Every plant, stone and dead tree of the open country stands where such a thing can stand. The country is opened as the game opens it,
## then the pages with settlements and with water are sown by the pager's own code (scatter, dressings' trees, set pieces' trees) and by
## the carpet's (GroundCarpet.cell_plants), and each foot is asked:
##   PI1  small plants: what stands in water shows over it, stalk and all; only what lies on the bed lies under it, and there no deeper
##        than one sees; whatever lives on dry ground stands on it
##   PI2  small plants: none grows through a house's floor or off the ground
##   PI3  trees, shrubs, stones: none in water, in a house, in the air or buried, no bough through a house's wall
##   PI4  from country number 3 on: no burnt stand, field of the slain or dead tree by a settlement (nature_places.json `far_from_homes`); in
##        the journeys before it they are named, not judged
##   PI6  the heaps of leaves under a tree lie in its lee, and what PI1 and PI2 ask of a plant holds for them; an old journey has none
##   PI7  along the walls of a country's houses weeds come up
##   godot --headless --path game --script res://world/nature/tests/test_plants_in_place.gd [-- seed=2] [rev=2] [pages=4] [small=0] [list=1] [plant=wade|burnt|crown|water|bodies]
## plant=wade: the carpet asks nothing of the water, as before; plant=crown: the houses
## are 5 m wider than they are; plant=water: every water stands 1.5 m higher. plant=bodies: the cells are not gone over.
## plant=burnt (with rev=3): set pieces ask nothing of the houses. Each must be found: the test fails.
## 29 December, seed 1, eight pages, before the cure: 170 012 of 1 336 881 small plants stood in water, 137 508 of them deeper than 0.6 m.

const Lib := preload("res://tests/saves/home_land_lib.gd")
const Plants := preload("res://world/nature/plant_meshes.gd")
const Bank := preload("res://world/foliage/voxel_flora_bank.gd")
const WALL_M := 3.2                   # so high a house's wall is certain
const WALL := ["nettle", "dock", "foxglove", "ivy"]
var n_wall := 0
const BED := ["pebbles", "shells", "flints", "bank_stones", "bank_roots"]      # these lie on the bed (the last two at a stream's waterline, half under)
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
	if top > -999.0:
		top = RegionPager.Water.drawn(f.landscape as RegionDesign, x, z, f.water_at(x, z))      # the sheet as it is drawn there
	if _lift > 0.0:
		top = f.water_at(x, z)             # (dry ground beside the water has a level too)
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
	if args.has("plant=burnt"):
		rg.places.data["far_from_homes"] = {}
		rg.places._known.clear()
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
	if _num("home", 1) == 1:
		n_small += await _home(lv, carpet, bad)
	print("     seed %d, country %d: %d pages, %d trees, shrubs and stones, %d small plants" % [sd, lv.session.country_rev, pages.size(), n_big, n_small])
	for what: String in bad:
		print("     ", what, " ", _said(bad, what))
	_ok(n_big > 2000 and houses.size() > 10, "the country has its plants and its houses")
	if _num("small", 1) == 1:
		_ok(n_small > 50000 and _count(bad, "small drowned") + _count(bad, "small, of dry ground, in water") == 0, "PI1 of the small plants none is drowned, none of dry ground stands in water")
		_ok(_count(bad, "small in a house") + _count(bad, "leaves off the water") + _count(bad, "small on a road") == 0, "PI2 none grows in a house, on a trodden road, and lilies lie on the water")
		_ok(_count(bad, "small off the ground") * 100000 <= n_small, "PI2 not one in a hundred thousand stands off its ground: %d" % _count(bad, "small off the ground"))
		_ok((n_wall > 200) == (d.country_rev >= 3), "PI7 nettles, docks and what else grows at a wall stand along the houses' walls, in an old journey not: %d" % n_wall)
	if _num("home", 1) == 1:
		_ok(_count(bad, "home, inside a body") + _count(bad, "home, in water") == 0, "PI5 in Belorgard none grows inside anything solid or under water")
	_ok(["big in water", "big in a house", "big in the air", "bough in a wall"].all(func(w: String) -> bool: return _count(bad, w) == 0), "PI3 no tree, shrub or stone in water, in a house or in the air, no bough in a wall")
	# (On a step of a metre a bush or two stands with its foot in the bank. It has a body, so the journeys that have it keep it.)
	_ok(_count(bad, "big buried") * 10000 <= n_big, "PI3 not one in ten thousand of them stands in a bank to its knees: %d" % _count(bad, "big buried"))
	if _num("small", 1) == 1:
		_ok((n_heaps > 200) == (d.country_rev >= 3) and (n_heaps == 0) == (d.country_rev < 3) and _count(bad, "leaves out of the lee") == 0, "PI6 fallen leaves lie in heaps in the lee of a tree, in an old journey nowhere: %d" % n_heaps)
	if d.country_rev >= 3:
		_ok(_count(bad, "dead ground by a home") == 0, "PI4 no burnt stand, no field of the slain by a settlement")
	if _num("small", 1) == 1 and args.all(func(a: String) -> bool: return not a.begins_with("plant=")):
		_planted(rg, carpet, pages)
	print("PLANTS IN PLACE done, FAILS %d" % fails)
	carpet.free()
	await Lib.close(self, lv)
	quit(1 if fails > 0 else 0)


## Belorgard's own ground: whatever is solid there is a body, so the bodies themselves are asked, a hand over each foot. The ground's own
## body does not count.
func _home(lv: LivingValley, carpet: GroundCarpet, bad: Dictionary) -> int:
	await physics_frame
	await physics_frame
	var ow: VoxelOverworld = lv.world.overworld
	var f := ow.field
	var d: RegionDesign = lv.world.region.design
	var space := root.get_world_3d().direct_space_state
	var q := PhysicsPointQueryParameters3D.new()
	q.collision_mask = 1
	var n := 0
	var wet := 0
	var lies := 0
	var m := int(256.0 / GroundCarpet.CELL)
	var bodies := {}
	for j in range(-m, m):
		for i in range(-m, m):
			for ring: String in (["mid", "near"] if posmod(i + j * 3, 4) == 0 else ["mid"]):
				var got := carpet.cell_plants(ring, Vector2i(i, j), f, true, 1.0)
				if not args.has("plant=bodies"):
					var less := GroundCarpet.out_of_bodies(got, Vector2i(i, j), space)
					got = less if not less.is_empty() else got
				for kind: String in got:
					if kind.begins_with("fly_") or kind == GroundCarpet.SHAFT:
						continue
					var buf: PackedFloat32Array = got[kind]
					for o in range(0, buf.size(), 16):
						var at := Vector3(buf[o + 3], buf[o + 7], buf[o + 11])
						n += 1
						if carpet.afloat.has(kind):
							lies += 1
							continue
						var top := f.water_level
						if not d.bel_reach.is_empty():
							top = maxf(top, RegionPager.Water.reach_top(d, f, floori((at.x - f.x0) * 2.0), floori((at.z - f.z0) * 2.0)))
						if f.land_rev >= VoxelTerrainField.SPRAY_REV and at.z > -184.0 and at.z < -174.0 and absf(at.x + 84.75) < 14.0:
							top = maxf(top, 10.95)                       # the sheet above the falls
						if top - at.y > 0.075:
							wet += 1
							var over := float(_high[kind]) * buf[o + 5] - (top - at.y)
							if not carpet.wade.has(kind) or (not kind in BED and over < 0.25):
								_add(bad, "home, in water", kind, at, top - at.y)
						q.position = at + Vector3(0, 0.12, 0)
						for hit: Dictionary in space.intersect_point(q, 4):
							var body := hit["collider"] as Node
							if is_instance_valid(body) and body.get_parent().name != &"FloraCollision":      # grass at a tree's foot is right
								var who := "%s/%s" % [body.get_parent().name, body.name]
								if not bodies.has(who):
									bodies[who] = [0, kind, at.snappedf(0.1)]
								bodies[who][0] += 1
								if f.surface_at(at.x, at.z) - at.y < 0.1:
									_add(bad, "home, inside a body", kind, at, at.y - f.surface_at(at.x, at.z))
	print("     Belorgard: %d small plants, %d in water, %d on it; bodies met: %s" % [n, wet, lies, bodies])
	_ok(n > 50000, "Belorgard has its small plants")
	return n


## The fault itself, planted: it must be found.
func _planted(rg: RegionPager, carpet: GroundCarpet, pages: Array) -> void:
	# The page with the most ground truly under water, by its own field (dry ground beside a river has a level too). Until 29 December only
	# the middle half of the last page was asked, and on seed 1 that is dry: the planted fault was not found, and the row proved nothing.
	var f: RegionPageField = null
	var pr := Rect2()
	var deep := 0
	var asked := 0
	for pid: Vector2i in pages:
		var f2 := RegionPageField.new()
		f2.setup_page(rg.design, pid, rg.seed_val, rg.use_native)
		f2.build_page()
		var r2 := RegionGrid.page_rect(pid)
		var n2 := 0
		asked = 0
		for z in range(int(r2.position.y) + 2, int(r2.end.y), 4):
			for x in range(int(r2.position.x) + 2, int(r2.end.x), 4):
				asked += 1
				n2 += 1 if _deep(rg, f2, x, z, f2.surface_at(x, z)) > 0.3 else 0
		if f == null or n2 > deep:
			f = f2
			pr = r2
			deep = n2
	print("     planted on the page at %s: %d places asked, %d of them deeper than 0.3 m" % [pr.position, asked, deep])
	_ok(deep > 100, "PI1 planted, its page has water: %d of %d places" % [deep, asked])
	var was := carpet.wade
	carpet.wade = {}
	var bad := {}
	_small(carpet, rg, f, pr, [], bad, {})
	carpet.wade = was
	var n := _count(bad, "small drowned") + _count(bad, "small, of dry ground, in water")
	_ok(n > 100, "PI1 planted, a carpet that asks nothing of the water: %d are found" % n)
	_painted(carpet)


## The black pools of a fen are painted by the ground's shader, on the graphics card, and no page knows of them. So that no daisy stands in
## one, the plants' shader must ask the very same function, and the carpet must tell it who has wet feet. (How it looks: only a window shows.)
func _painted(carpet: GroundCarpet) -> void:
	var ground := (load("res://world/grammar/voxel_terrain.gdshader") as Shader).code
	var plant := (load("res://shaders/nature_plant.gdshader") as Shader).code
	_ok(ground.contains("float low = pool_low(") and plant.contains("pool_low(org.xz") and plant.contains("wades < 0.5"), "PI6 ground and plants ask one function where a painted pool lies")
	_ok(carpet.wet_feet("reed") and carpet.wet_feet("cattail") and not carpet.wet_feet("daisy") and not carpet.wet_feet("grass"), "PI6 a reed has wet feet, a daisy has not")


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


var n_heaps := 0                      # drifts of leaves


## The heaps of fallen leaves of one cell, of a tree at `at`: each near it, and none upwind.
func _heaps(buf: PackedFloat32Array, at: Vector2, bad: Dictionary) -> int:
	for o in range(0, buf.size(), 16):
		var off := Vector2(buf[o + 3], buf[o + 11]) - at
		if off.length() > GroundCarpet.LEAF_M or cos(off.angle() - 0.6) < cos(1.3 + 0.46):
			_add(bad, "leaves out of the lee", "leaf_drift", Vector3(buf[o + 3], buf[o + 7], buf[o + 11]), off.length())
	return floori(buf.size() / 16.0)


func _small(carpet: GroundCarpet, rg: RegionPager, f: RegionPageField, pr: Rect2, houses: Array, bad: Dictionary, seen: Dictionary) -> int:
	var n := 0
	var n_wet := 0
	var lies := 0
	for h0: Dictionary in carpet._habitats.values():          # as if a tree that sheds stood in each cell, in every land
		h0["leaves"] = 1.0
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
				var got := carpet.cell_plants(ring, c, f, false, 1.0, PackedVector3Array([Vector3(mid.x, mid.y, 1.0)]) if ring == "near" else PackedVector3Array())
				n_heaps += _heaps(got.get("leaf_drift", PackedFloat32Array()), mid, bad)
				for kind: String in got:
					if kind.begins_with("fly_") or kind == GroundCarpet.SHAFT:
						continue
					seen["~" + kind] = true
					var buf: PackedFloat32Array = got[kind]
					for o in range(0, buf.size(), 16):
						n += 1
						var at := Vector3(buf[o + 3], buf[o + 7], buf[o + 11])
						var sy := buf[o + 5]
						if carpet.afloat.has(kind):          # it lies on the water, a hand under it at the least
							var top: float = RegionPager.Water.top(f, floori((at.x - f.x0) * 2.0), floori((at.z - f.z0) * 2.0))
							lies += 1
							if absf(at.y - top) > 0.06 or top - f.surface_at(at.x, at.z) < 0.1:
								_add(bad, "leaves off the water", kind, at, at.y - top)
							continue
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
						if f.road_edge_at(at.x, at.z) < -0.35 and not f.mat_at(at.x, at.z) in [RegionPageField.Mat.LUSH, RegionPageField.Mat.MEADOW, RegionPageField.Mat.DRY, RegionPageField.Mat.VERGE]:      # turf over a road's bed bears grass
							_add(bad, "small on a road", kind, at, sy)
						for h: Array in by_house:
							if (h[0] as Rect2).has_point(Vector2(at.x, at.z)):
								_add(bad, "small in a house", kind, at, sy)
							elif kind in WALL and (h[0] as Rect2).grow(1.2).has_point(Vector2(at.x, at.z)):
								n_wall += 1
	print("     %d small plants stand in water, %d lie on it" % [n_wet, lies])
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
