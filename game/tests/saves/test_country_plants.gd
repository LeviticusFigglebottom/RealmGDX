extends SceneTree
## In the open country plants stand elsewhere than they did when a journey of 24 December (0e1889845) was saved: clearings, reeds and the
## places' bodies came since. Seeds 1 to 3, the saved journey and a new one: no tree, bush or stone with a body stands in a road, before a
## door, on the ground of a wild place's body, nor where he, his horse or his things are (KeptPlaces, asked by the country's pages too).
##   godot --headless --path game --script res://tests/saves/test_country_plants.gd [-- seed=2] [old=0|new=0] [pages=24] [save=<a save>] [plant=kept|clear]
## plant=kept: his places are not taken up: the tree that stands where he laid a thing is found. plant=clear: the pages ask no keep-outs:
## trees before doors and on places are found. Either way the test fails.

const Lib := preload("res://tests/saves/home_land_lib.gd")
const FIX := "res://tests/saves/fixtures/released/devbuild-2026-12-24_country_seed%d"
const Stock := preload("res://world/nature/tree_stock.gd")
const DOOR_M := 1.6

var fails := 0
var args: Array = []
var fields := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _num(key: String, d: int) -> int:
	for a: String in args:
		if a.begins_with(key + "="):
			return a.get_slice("=", 1).to_int()
	return d


## What the pager's own block task sows: [kind, place, half width of its foot, is it a tree] of every plant with a body on page `pid`.
func _sown(lv: LivingValley, pid: Vector2i, wide: bool) -> Array:
	var rg: RegionPager = lv.world.region
	if not fields.has(pid):
		var nf := RegionPageField.new()
		nf.setup_page(rg.design, pid, rg.seed_val, rg.use_native)
		nf.build_page()
		fields[pid] = nf
	var bank := rg.overworld.bank
	var out: Array = []
	for q in RegionGrid.BLOCKS * RegionGrid.BLOCKS:
		var br := RegionGrid.block_rect(pid, Vector2i(q % RegionGrid.BLOCKS, floori(float(q) / RegionGrid.BLOCKS)))
		var gen := VoxelOverworld.new()
		gen.setup_page(rg.design, fields[pid], rg.overworld, rg.seed_val + pid.x * 7919 + pid.y * 104729)
		if not args.has("plant=clear"):
			var ko := RegionSites.keep_outs(rg.design.grounds(), br)
			gen.keep_rects = ko[0]
			gen.keep_clear = rg._keep_clear(ko[1], br)
		gen.page_flora.set(&"_wide", wide)
		var b := {}
		gen.scatter_flora(b, br)
		gen.page_flora.set(&"_wide", true)
		if not args.has("plant=clear"):
			rg._off_the_way(b, gen, br)
		gen.free()
		for k: String in b:
			var kind := k.get_slice("|", 2)
			var tree: bool = bank.is_tree(kind)
			if not tree and (bank.boxes_for(kind) as Array).is_empty():
				continue
			for xf0: Transform3D in b[k]:
				var xf := FloraField.pose(xf0, tree)
				out.append([kind, xf.origin, float(Stock._row(bank, kind, xf)["radius_m"]) if tree else 0.4, tree])
	return out


## The pages with a town, a hamlet, a place's body or something of his, those first that hold most.
func _pages(lv: LivingValley, marks: Array) -> Array:
	var n := {}
	for m: Vector2 in marks:
		for pid: Vector2i in lv.world.region.design.open_pages():
			if RegionGrid.page_rect(pid).has_point(m):
				n[pid] = int(n.get(pid, 0)) + 1
	var out := n.keys()
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return n[a] > n[b] or (n[a] == n[b] and a < b))
	return out.slice(0, _num("pages", 24))


static func _his(lv: LivingValley) -> Array[Vector2]:
	var out: Array[Vector2] = [Vector2(lv.player_actor.global_position.x, lv.player_actor.global_position.z)]
	var horse := ValleyMounts.of(lv).body(lv.local_slot)
	if horse != null:
		out.append(Vector2(horse.global_position.x, horse.global_position.z))
	for h: Dictionary in lv.valley_gear.gear.heaps():
		var p := ValleyGear._heap_at(h)
		out.append(Vector2(p.x, p.z))
	if lv._in_dungeon and SettlementEntrances.bound_for(lv).has("pos"):      # saved down there: where he comes out
		var m: Vector3 = SettlementEntrances.bound_for(lv)["pos"]
		out[0] = Vector2(m.x, m.z)
	return out


func _judge(lv: LivingValley, name: String) -> Dictionary:
	fields.clear()
	var d: RegionDesign = lv.world.region.design
	var vp := ValleyLife.of(lv).provider("places") as ValleyPlaces
	vp.ensure_plan(lv)
	var doors: Array[Vector2] = []
	for rec: Dictionary in d.settlement_recs:
		for b: Dictionary in rec["buildings"]:
			if b.get("door") is Vector2:
				doors.append(b["door"])
	var mouths: Array = d.entrances.map(func(e: Dictionary) -> Vector2: return Vector2(SettlementEntrances.exit_point(e).x, SettlementEntrances.exit_point(e).z))
	var boxes: Array = []
	for r: Dictionary in vp.country_list + ValleyPlaces.nest_bodies(vp.wn, vp.country_nests):
		if vp.bodies.rows.has(String(r["id"])):
			var lie: Dictionary = vp.bodies.rows[String(r["id"])]["lie"]
			boxes.append([String(r["id"]), PoiBody.corners(lie["mid"], PoiBody.half_of(String(r["poi"])), float(lie["yaw"])), lie["mid"]])
	var his := _his(lv).filter(func(p: Vector2) -> bool: return maxf(absf(p.x), absf(p.y)) > 256.0)
	var pages := _pages(lv, doors + mouths + boxes.map(func(b: Array) -> Vector2: return b[2]) + his)
	var last := {}
	var ways: Array = [false, true] if "_wide" in lv.world.overworld.bank.home_flora(d) else [true]      # groves by the page and by the world, where the flora knows both
	for wide: bool in ways:
		var bad := {}
		var n := 0
		var trees := 0
		for pid: Vector2i in pages:
			var pr := RegionGrid.page_rect(pid).grow(40.0)
			var here_d := doors.filter(func(p: Vector2) -> bool: return pr.has_point(p))
			var here_b := boxes.filter(func(b: Array) -> bool: return pr.has_point(b[2]))
			for p: Array in _sown(lv, pid, wide):
				var at := Vector2((p[1] as Vector3).x, (p[1] as Vector3).z)
				var foot := float(p[2])
				n += 1
				trees += int(p[3])
				var where := "%s (%.1f, %.1f)" % [p[0], at.x, at.y]
				if (fields[pid] as RegionPageField).road_edge_at(at.x, at.y) < foot + 0.3:
					bad["in a road"] = (bad.get("in a road", []) as Array) + [where]
				if here_d.any(func(q: Vector2) -> bool: return q.distance_to(at) < foot + DOOR_M):
					bad["before a door"] = (bad.get("before a door", []) as Array) + [where]
				if mouths.any(func(q: Vector2) -> bool: return q.distance_to(at) < foot + 1.0):
					bad["before a mouth"] = (bad.get("before a mouth", []) as Array) + [where]
				for hb: Array in here_b:
					if Geometry2D.is_point_in_polygon(at, hb[1]):
						bad["on a place"] = (bad.get("on a place", []) as Array) + ["%s on %s, middle %s" % [where, hb[0], hb[2]]]
				if his.any(func(q: Vector2) -> bool: return q.distance_to(at) < foot + 1.0):
					bad["on what is his"] = (bad.get("on what is his", []) as Array) + [where]
		last = bad
		print("     %s, %s: %d plants with a body, %d of them trees, on %d pages; %d doors, %d mouths, %d places, %d of his; %s" % [name, "as they grow now" if wide else "as they grew before",
			n, trees, pages.size(), doors.size(), mouths.size(), boxes.size(), his.size(), bad.keys().map(func(k: String) -> String: return "%d %s %s" % [(bad[k] as Array).size(), k, (bad[k] as Array).slice(0, 4)])])
		if wide:
			_ok(n > 2000 and trees > 500 and doors.size() > 5 and boxes.size() > 3 and bad.is_empty(), "%s: no plant stands in a road, before a door or a mouth, on a place or on what is his" % name)
	return last


## He lays a thing down where today a tree stands, in the country; saved as 0e1889845 saves; opened again the tree is left out.
func _laid(lv: LivingValley, tmp: String, name: String) -> void:
	var pid := Vector2i.ZERO
	var me: Vector2 = _his(lv)[0]
	if lv._in_dungeon:
		_ok(KeptPlaces.bars(lv.session.kept_places, me.x, me.y, true), "%s: he was saved down in a dungeon: the ground before its mouth %s is kept" % [name, me])
		await Lib.close(self, lv)
		return
	for q: Vector2i in lv.world.region.design.open_pages():
		if RegionGrid.page_rect(q).has_point(me):
			pid = q
	if pid == Vector2i.ZERO:                            # he is at home: he rode out, laid it down and came back
		pid = _pages(lv, lv.world.region.design.settlement_recs.map(func(rec: Dictionary) -> Vector2: return (rec["buildings"] as Array)[0]["pos"]))[0]
		me = RegionGrid.page_rect(pid).get_center()
	var best: Array = []
	for p: Array in _sown(lv, pid, true):
		var at := p[1] as Vector3
		if bool(p[3]) and (best.is_empty() or Vector2(at.x, at.z).distance_to(me) < Vector2((best[1] as Vector3).x, (best[1] as Vector3).z).distance_to(me)):
			best = p
	var spot: Vector3 = best[1]
	var gear := lv.valley_gear
	var thing: ItemModel = gear.gear.ledger.list_items(lv.local_slot)[0]
	_ok(bool(gear.gear.drop(thing.item_id, gear._place(spot)).get("ok", false)), "%s: a thing lies where today a %s stands, %.0f m from him" % [name, best[0], Vector2(spot.x, spot.z).distance_to(me)])
	lv.session.plants_rev = KeptPlaces.REV if args.has("plant=kept") else 1
	_ok(bool(lv.action_quick_save(true).get("ok", false)), "%s: saved" % name)
	await Lib.close(self, lv)
	lv = await Lib.open(self, tmp, {"save_path": tmp.path_join("home_land.rlmsav")})
	fields.clear()
	var again := _sown(lv, pid, true)
	_ok(again.size() > 50 and not again.any(func(p: Array) -> bool: return (p[1] as Vector3).distance_to(spot) < 0.6), "%s: the tree is left out for this journey (%d plants on the page, %d places kept)" % [name, again.size(), lv.session.kept_places.size()])
	await Lib.close(self, lv)


func _old(lv: LivingValley, tmp: String, name: String) -> void:
	_ok(lv.session.plants_rev == KeptPlaces.REV and not lv.session.kept_places.is_empty(), "%s: its places are taken up, %d of them" % [name, lv.session.kept_places.size()])
	_judge(lv, name)
	await _laid(lv, tmp, name)


func _run() -> void:
	OS.set_environment("REALM_REGION", "")
	args = Array(OS.get_cmdline_user_args())
	var tmp := OS.get_user_data_dir().path_join("country_plants")
	DirAccess.make_dir_recursive_absolute(tmp)
	for a: String in args:
		if a.begins_with("save="):               # any other journey: a copy of it is opened
			var q := tmp.path_join("other.rlmsav")
			DirAccess.copy_absolute(a.trim_prefix("save="), q)
			var lv3: LivingValley = await Lib.open(self, tmp, {"save_path": q})
			await _old(lv3, tmp, a.get_file())
			print("COUNTRY PLANTS done, FAILS %d" % fails)
			quit(1 if fails > 0 else 0)
			return
	for sd: int in [1, 2, 3]:
		if _num("seed", sd) != sd:
			continue
		if _num("old", 1) == 1:
			var p := tmp.path_join("old%d.rlmsav" % sd)
			var f := FileAccess.open(p, FileAccess.WRITE)
			f.store_buffer(FileAccess.get_file_as_bytes(FIX % sd + "_f3.rlmsav.gz").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
			f.close()
			var lv: LivingValley = await Lib.open(self, tmp, {"seed": sd, "save_path": p})
			await _old(lv, tmp, "seed %d, the journey of 24 December" % sd)
		if _num("new", 1) == 1:
			var lv2: LivingValley = await Lib.open(self, tmp, {"seed": sd})
			_judge(lv2, "seed %d, a new journey" % sd)
			await Lib.close(self, lv2)
	print("COUNTRY PLANTS done, FAILS %d" % fails)
	quit(1 if fails > 0 else 0)
