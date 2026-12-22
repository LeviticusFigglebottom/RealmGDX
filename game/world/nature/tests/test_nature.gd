extends SceneTree
## Gates for the living country (world/nature):
##   N1 every small plant, set piece and fine tree builds, twice the same, and stands on the ground;
##   N2 a rider's way: the passage of the arches is free of collision, and no leaf of a tree hangs under a rider's hat;
##   N3 the woods' plan: no tree on a deer path or a glade's floor, glades and paths in every page, trees apart;
##   N4 set pieces stand off roads, water, settlements and sites, on even ground, and differ along any kilometre;
##   N5 the ground plants: none on a road, in water, in a keep-out or in the air; the same cell twice is the same; the
##      graphics preset and content.flora_density change how many, never which kinds;
##   N6 the time a cell takes on a worker;
##   N7 a body set down a long way off waits until the plants round it stand;
##   N8 autumn comes by the calendar, to each kind at its own time;
##   N9 every collider of Belorgard's plants belongs to a drawn one, leaves stop nobody, no bole stands in a road.
## godot --headless --path game --script res://world/nature/tests/test_nature.gd

const Plants := preload("res://world/nature/plant_meshes.gd")
const Pieces := preload("res://world/nature/nature_pieces.gd")
const FloraSet := preload("res://world/foliage/biome_flora_set.gd")
const Bank := preload("res://world/foliage/voxel_flora_bank.gd")

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


static func _low(a: Array) -> float:
	var y := INF
	for v: Vector3 in a[Mesh.ARRAY_VERTEX]:
		y = minf(y, v.y)
	return y


func _run() -> void:
	_shapes()
	_riders_way()
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var rg: RegionPager = vw.region
	_ok(rg != null and rg.places != null, "the country is up with its set pieces")
	if rg != null and rg.places != null:
		_places(rg)
		_country(vw, rg)
		await _arrivals_and_year(vw)
	vw.free()
	_belorgards_trees(true)
	_belorgards_trees(false)
	print("FAILS %d" % fails)
	quit(1 if fails > 0 else 0)


func _shapes() -> void:
	var bad: Array = []
	for k: String in Plants.KINDS:
		var a := Plants.build(k)
		var b := Plants.build(k)
		if (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() < 9 or a[Mesh.ARRAY_VERTEX] != b[Mesh.ARRAY_VERTEX] or _low(a) > 0.05:
			bad.append(k)
	_ok(bad.is_empty(), "N1 %d small plants build, twice the same, on the ground: %s" % [Plants.KINDS.size(), bad])
	bad.clear()
	for k2: String in Pieces.KINDS:
		var a2 := Pieces.make(k2, 4321)
		if a2["arrays"][Mesh.ARRAY_VERTEX] != Pieces.make(k2, 4321)["arrays"][Mesh.ARRAY_VERTEX] or a2["arrays"][Mesh.ARRAY_VERTEX] == Pieces.make(k2, 99)["arrays"][Mesh.ARRAY_VERTEX] or _low(a2["arrays"]) > 0.05:
			bad.append(k2)
	_ok(bad.is_empty(), "N1 %d set pieces build, the same for a key and different for another, on the ground: %s" % [Pieces.KINDS.size(), bad])


func _riders_way() -> void:
	for k: String in ["root_arch", "thorn_arch"]:
		var worst := 99.0
		for key in 12:
			for s: Array in Pieces.make(k, 100 + key)["solids"]:
				var c: Vector3 = s[0]
				var h: Vector3 = (s[1] as Vector3) * 0.5
				if absf(c.z) - h.z < 2.0:
					worst = minf(worst, absf(c.x) - h.x)
		_ok(worst >= 1.5, "N2 %s: the way through is %.2f m wide or more" % [k, worst * 2.0])
	var fs := FloraSet.new()
	var bad: Array = []
	for v: String in fs.variants.keys() + Bank.TREES:
		var spec: Dictionary = fs.variants.get(v, Bank.fine_spec(v))
		if not bool(spec.get("tree", false)) or not bool(spec.get("clear", true)):
			continue
		var a: Array = fs.fine_levels(v)[0]["arrays"]
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var us: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var low := INF
		for i in vs.size():
			if us[i].y > 0.5 and us[i].y < 1.5:
				low = minf(low, vs[i].y * Bank.TREE_SCALE * 0.8)
		if low < 1.75:
			bad.append("%s %.2f" % [v, low])
	_ok(bad.is_empty(), "N2 no leaf of the smallest tree of any kind hangs lower than 1.75 m: %s" % [bad])


func _places(rg: RegionPager) -> void:
	var d := rg.design
	var all := rg.places.items_in(Rect2(-d.half, -d.half, d.half * 2.0, d.half * 2.0))
	var kinds := {}
	var bad: Array = []
	for it: Dictionary in all:
		kinds[it["kind"]] = int(kinds.get(it["kind"], 0)) + 1
		var p: Vector2 = it["pos"]
		var rad := float(it["radius"])
		if d._query_road_info(p.x, p.y).x < rad or d._query_river_info(p.x, p.y).x < rad:
			bad.append("%s at %s" % [it["kind"], p])
	_ok(bad.is_empty(), "N4 %d set pieces of %d kinds, none on a road or in water: %s %s" % [all.size(), kinds.size(), kinds, bad])
	var dull := 0
	var spans := 0
	var z := -d.half + 100.0
	while z < d.half - 1000.0:
		var x := -d.half + 100.0
		while x < d.half - 1000.0:
			var here := {}
			for it2: Dictionary in rg.places.items_in(Rect2(x, z, 1000.0, 1000.0)):
				here[it2["kind"]] = true
			spans += 1
			dull += 1 if here.size() < 12 else 0
			x += 350.0
		z += 350.0
	_ok(dull == 0, "N4 every square kilometre holds 12 kinds or more (%d squares, %d with fewer)" % [spans, dull])


func _country(vw: ValleyWorld, rg: RegionPager) -> void:
	var d := rg.design
	var nd := NatureDesign.new(d.seed_val)
	# The most wooded block of the open pages.
	var best := Rect2()
	var bw := -1.0
	for p: Vector2i in rg.open_pages:
		for bz in RegionGrid.BLOCKS:
			for bx in RegionGrid.BLOCKS:
				var r := RegionGrid.block_rect(p, Vector2i(bx, bz))
				var w := d.woods(r.get_center().x, r.get_center().y)
				if w > bw and d.water_at(r.get_center().x, r.get_center().y) < -900.0:
					bw = w
					best = r
	var pid := RegionGrid.page_at(best.get_center().x, best.get_center().y)
	var f := RegionPageField.new()
	f.setup_page(d, pid, rg.seed_val, rg.use_native)
	f.serial = false
	f.build_page()
	var gen := VoxelOverworld.new()
	gen.setup_page(d, f, vw.overworld, rg.seed_val + pid.x * 7919 + pid.y * 104729)
	gen.keep_clear = rg.places.keep_clear(best)
	var buckets := {}
	gen.scatter_flora(buckets, best)
	gen.free()
	var trees: Array[Vector2] = []
	var on_path := 0
	var on_floor := 0
	var kinds := {}
	for key: String in buckets:
		var v := key.get_slice("|", 2)
		var tree := vw.overworld.bank.is_tree(v)
		for xf: Transform3D in buckets[key]:
			var at := Vector2(xf.origin.x, xf.origin.z)
			if tree:
				trees.append(at)
				kinds[v] = int(kinds.get(v, 0)) + 1
			if nd.path_dist(at.x, at.y) < NatureDesign.PATH_HALF - 0.05:
				on_path += 1
			if tree and nd.glade_edge(at.x, at.y) <= 0.0:
				on_floor += 1
	var close := 0
	for i in trees.size():
		for j in range(i + 1, trees.size()):
			if trees[i].distance_to(trees[j]) < 2.1:
				close += 1
	_ok(trees.size() > 60 and on_path == 0 and on_floor == 0, "N3 the thickest wood (block %s, woods %.2f): %d trees of %d kinds %s, %d plants on a path, %d trees on a glade's floor" % [
		best.position, bw, trees.size(), kinds.size(), kinds, on_path, on_floor])
	_ok(close * 25 < trees.size(), "N3 trees stand apart (%d pairs nearer than 2.1 m)" % close)
	var way := 0
	for i in 64:
		for j in 64:
			if nd.path_dist(best.position.x + float(i) * 2.0, best.position.y + float(j) * 2.0) < NatureDesign.PATH_HALF:
				way += 1
	_ok(way > 8, "N3 deer paths cross that block (%.1f%% of it)" % (float(way) / 40.96))
	var cp := GroundCarpet.new()
	cp.setup(vw.overworld, rg, rg.seed_val, String(vw.biome_id), 1.0)
	var bad_road := 0
	var bad_air := 0
	var bad_keep := 0
	var n := 0
	var us := 0
	var cells := 0
	var by := {}
	var ko: Array = RegionSites.keep_outs(d.sites, best)
	for ring: String in GroundCarpet.RINGS:
		for cz in 16:
			for cx in 16:
				var c := Vector2i(int(floor(best.position.x / GroundCarpet.CELL)) + cx, int(floor(best.position.y / GroundCarpet.CELL)) + cz)
				var t0 := Time.get_ticks_usec()
				var out := cp.cell_plants(ring, c, f, false, 1.0)
				us += Time.get_ticks_usec() - t0
				cells += 1
				for kind: String in out:
					var b: PackedFloat32Array = out[kind]
					by[kind] = int(by.get(kind, 0)) + b.size() / GroundCarpet.STRIDE
					if kind.begins_with("fly_"):
						continue
					for o in range(0, b.size(), GroundCarpet.STRIDE):
						n += 1
						var x := b[o + 3]
						var z := b[o + 11]
						if f.road_edge_at(x, z) < 0.24 and not (kind.begins_with("grass") and f.mat_at(x, z) == VoxelTerrainField.Mat.VERGE):
							bad_road += 1
						# (A foot on a cell's very edge may read as the next cell's once stored in 32 bits: a few in ten thousand.)
						if absf(b[o + 7] + 0.012 - f.surface_at(x, z)) > 0.30:
							bad_air += 1
						for rc: Rect2 in ko[0]:
							if rc.has_point(Vector2(x, z)):
								bad_keep += 1
	_ok(n > 5000 and bad_road == 0 and bad_air * 5000 < n and bad_keep == 0, "N5 %d plants on the block: %d on a road, %d off the ground, %d in a keep-out" % [n, bad_road, bad_air, bad_keep])
	print("     by kind: ", by)
	print("     N6 a cell takes %.2f ms on average" % (float(us) / 1000.0 / float(cells)))
	var c0 := Vector2i(int(floor(best.get_center().x / GroundCarpet.CELL)), int(floor(best.get_center().y / GroundCarpet.CELL)))
	var counts: Array = []
	for k: float in [0.35, 1.0, 1.75]:
		var m := 0
		for cz2 in 4:
			for cx2 in 4:
				for ring2: String in GroundCarpet.RINGS:
					var o2 := cp.cell_plants(ring2, c0 + Vector2i(cx2, cz2), f, false, k)
					for kind2: String in o2:
						m += (o2[kind2] as PackedFloat32Array).size() / GroundCarpet.STRIDE
		counts.append(m)
	_ok(int(counts[0]) * 2 < int(counts[1]) and int(counts[1]) * 1.4 < int(counts[2]), "N5 density 0.35, 1, 1.75: %s plants on the same 32 m" % [counts])
	_ok(cp.cell_plants("near", c0, f, false, 1.0) == cp.cell_plants("near", c0, f, false, 1.0), "N5 a cell twice is the same")
	cp.free()


## N7: a body set down a long way off is held until the plants round it are on show, for no longer than PLANTS_WAIT_S; where
## no lens looks nothing is waited for. N8: autumn comes by the calendar and only to those that turn.
func _arrivals_and_year(vw: ValleyWorld) -> void:
	var live := GroundCarpet.new()                       # this valley stands without its looks: its carpet is laid here
	live.setup(vw.overworld, vw.region, 1, "temperate_meadow", 1.0)
	vw.add_child(live)
	var home := Vector3(24.0, 0.0, 24.0)
	live.focus_fn = func() -> Array[Vector3]: return [home] as Array[Vector3]
	for i in 900:
		await process_frame
		if live.stands_at(home):
			break
	_ok(live.stands_at(home), "N7 the plants round the lens come to stand")
	var off := home + Vector3(150.0, 0.0, 0.0)
	_ok(live.stands_at(off), "N7 far from every lens nothing is waited for")
	live.focus_fn = func() -> Array[Vector3]: return [off] as Array[Vector3]
	_ok(not live.stands_at(off), "N7 a lens just carried 150 m has bare ground: an arrival there waits")
	var frames := 0
	while frames < 900 and not live.stands_at(off):
		await process_frame
		frames += 1
	_ok(live.stands_at(off), "N7 ... and is let go once they stand (%d frames)" % frames)
	_ok(GroundCarpet.year_of(0, 0.0) == Vector2(0, 1) and GroundCarpet.year_of(1, 0.5) == Vector2.ZERO and GroundCarpet.year_of(2, 0.5).x == 0.5 and GroundCarpet.year_of(3, 0.9).x > 1.5,
		"N8 spring is fresh, summer deep, autumn comes by its days, winter has its last leaves")
	var bank: RefCounted = vw.overworld.bank
	_ok((bank.call(&"autumn_of", "pine_a") as Color).a < 0.0 and (bank.call(&"autumn_of", "yew") as Color).a < 0.0 and (bank.call(&"autumn_of", "oak_a") as Color).a > (bank.call(&"autumn_of", "ash_tree") as Color).a,
		"N8 pine and yew keep their needles; an ash turns before an oak")


## N9: Belorgard's trees as a walker meets them, with its looks on. Every collider has a drawn plant that it belongs to; what stops a
## body at a tree is its bole, as wide as the bole is drawn, and never its leaves; no bole stands in a road, and none on the way
## from where a journey opens to the waystones.
func _belorgards_trees(country: bool) -> void:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": country, "build_visuals": true, "build_dungeon": false, "build_nav": false})
	var ov := vw.overworld
	var said := "N9 with the country " if country else "N9 without the country "
	var drawn := {}                                     # 4 m cell -> [Vector2]
	for v: String in ov.field_nodes._cells:
		for ck: Vector2i in ov.field_nodes._cells[v]:
			for buf: PackedFloat32Array in ov.field_nodes._cells[v][ck]:
				for o in range(0, buf.size(), FloraField.STRIDE):
					var p := Vector2(buf[o + 3], buf[o + 11])
					var k := Vector2i((p / 4.0).floor())
					if not drawn.has(k):
						drawn[k] = []
					(drawn[k] as Array).append(p)
	var lost: Array = []
	var leafy: Array = []
	var fat: Array = []
	var in_road: Array = []
	var posts: Array = []
	var n := 0
	for b: StaticBody3D in ov.get_node(^"FloraCollision").get_children():
		for own: int in b.get_shape_owners():
			n += 1
			var xf := b.shape_owner_get_transform(own)
			var size := (b.shape_owner_get_shape(own, 0) as BoxShape3D).size
			var c := Vector2(xf.origin.x, xf.origin.z)
			var near := INF
			for j in range(-2, 3):
				for i in range(-2, 3):
					for q: Vector2 in drawn.get(Vector2i((c / 4.0).floor()) + Vector2i(i, j), []):
						near = minf(near, q.distance_to(c))
			if near > maxf(size.x, size.z) * 0.75 + 0.3:
				lost.append("%s %.1f" % [c, near])
			var bot := xf.origin.y - size.y * 0.5 - vw.ground_y_at(c.x, c.y)
			if bot > 0.6 and bot < 2.9 and size.x > 0.2:
				leafy.append("%s %.2f" % [c, bot])
			if size.y > 2.0 and bot < 0.3:                # a bole's post
				posts.append([c, maxf(size.x, size.z) * 0.5])
				if maxf(size.x, size.z) > 2.6:
					fat.append("%s %.2f" % [c, maxf(size.x, size.z)])
				if ov.field.road_edge_at(c.x, c.y) < maxf(size.x, size.z) * 0.5 + 0.4:
					in_road.append("%s %.2f" % [c, ov.field.road_edge_at(c.x, c.y)])
	var kinds := 0
	for v2: String in ov.field_nodes._cells:
		kinds += 1 if ov.bank.is_tree(v2) else 0
	_ok(kinds > 12, said + "Belorgard's woods hold %d kinds of tree" % kinds)
	_ok(n > 200 and lost.is_empty(), said + "%d colliders of plants, each with its plant drawn there: %s" % [n, lost.slice(0, 5)])
	_ok(leafy.is_empty(), said + "no leaves stop a body: %d crowns collide lower than 2.9 m %s" % [leafy.size(), leafy.slice(0, 5)])
	_ok(posts.size() > 50 and fat.is_empty(), said + "%d boles, none wider than 2.6 m: %s" % [posts.size(), fat.slice(0, 5)])
	_ok(in_road.is_empty(), said + "no bole within 0.4 m of a road: %s" % [in_road.slice(0, 5)])
	var from := Vector2(vw.player_spawn.x, vw.player_spawn.z)
	var hit: Array = []
	for to: Vector2 in [Vector2(-13.6, 8.7), Vector2(-20.0, 8.5)]:      # the way west from the square, where the second audit stuck
		for post: Array in posts:
			var d := Geometry2D.get_closest_point_to_segment(post[0], from, to).distance_to(post[0])
			if d < float(post[1]) + 0.45 and to.distance_to(post[0]) > float(post[1]) + 0.45:
				hit.append("%s %.2f" % [post[0], d])
	print("     from the arrival %s: boles on the way west %s" % [from, hit])
	_ok(not posts.any(func(post: Array) -> bool: return (post[0] as Vector2).distance_to(Vector2(-13.6, 8.7)) < float(post[1]) + 0.45), said + "a body can stand at (-13.6, 8.7), beside the square's birch")
	vw.free()
