extends SceneTree
## Gates for houses that change while their town stands (RegionPager.change_town: a burnt house, a scaffold):
##   R1 a changed house's site is built again and the site beside it is not touched; until the new one is whole the old one stands;
##   R2 afterwards there is one node and one body of it, the town draws the new prefab at every range, the collision is the new one;
##   R3 the change is made only while no worker reads the town's sites, once, also when two come together;
##   R4 a block let go while its site is built again leaves nothing behind, and comes back with the new house;
##   R5 in a town out of sight the change is taken over without a block.
## godot --headless --path game --script res://world/region/tests/test_site_redraw.gd

var fails := 0
var rg: RegionPager
var _at := Vector3.ZERO


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _until(done: Callable, seconds: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not done.call():
		if Time.get_ticks_msec() - t0 > seconds * 1000.0:
			return false
		await process_frame
	return true


func _runs(rec: Dictionary) -> Array:
	return rg.site_runs.filter(func(r: Variant) -> bool: return String(r.st.get("settlement", "")) == String(rec["id"]))


static func _house(run: Variant) -> Dictionary:
	for p: Dictionary in run.st["parts"]:
		if String(p["kind"]) == "structure" and p.has("variant") and not p.has("wall"):
			return p
	return {}


## Another house of the kind, as a mark would make it: its own prefab.
func _change(p: Dictionary, sd: int, calls: Array) -> Callable:
	return func() -> Array:
		calls.append(rg.site_runs.any(func(r: Variant) -> bool: return r.state == RegionPager.WORKING and r.st["settlement"] == _town_of(p)))
		p["seed"] = sd
		return [p["id"]]


func _town_of(p: Dictionary) -> String:
	for r: Variant in rg.site_runs:
		if (r.st["parts"] as Array).has(p):
			return String(r.st.get("settlement", ""))
	return ""


func _keys(rec: Dictionary, run: Variant) -> Array:
	return (((rg.towns[String(rec["id"])] as RegionTown).sites[String(run.st["id"])]["items"]) as Array).map(func(it: Array) -> String: return it[0])


func _run() -> void:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": true, "build_dungeon": false, "build_nav": false, "seed": 1})
	rg = vw.region
	rg.focus_fn = func() -> Array[Vector3]: return [_at] as Array[Vector3]
	var rec: Dictionary = rg.design.settlement_recs[0]
	var tid := String(rec["id"])
	var with_house: Array = _runs(rec).filter(func(r: Variant) -> bool: return not _house(r).is_empty())
	_ok(with_house.size() >= 2, "the town has houses to change (%d sites)" % with_house.size())
	if with_house.size() < 2:
		quit(1)
		return
	var a: Variant = with_house[0]
	var b: Variant = with_house[1]
	var pa := _house(a)
	var q: Vector2 = pa["pos"]
	_at = Vector3(q.x, vw.ground_y_at(q.x, q.y), q.y)
	var up := await _until(func() -> bool: return _runs(rec).all(func(r: Variant) -> bool: return r.state == RegionPager.LIVE), 400.0)
	_ok(up, "the town stands")
	if not up:
		quit(1)
		return
	var tn: RegionTown = rg.towns[tid]
	await _until(func() -> bool: return int(tn.counts.get("whole", 0)) > 0 and tn._load_task < 0, 20.0)

	# R1 to R3
	var node_a: Node = a.node
	var body_a: Node = a.body
	var others := {}
	for r: Variant in _runs(rec):
		if r != a:
			others[r] = [r.node, r.body]
	var old_key := RegionSites.part_key(pa)
	var calls: Array = []
	var calls2: Array = []
	rg.change_town(tid, _change(pa, 77001, calls))
	rg.change_town(tid, _change(pa, 77002, calls2))
	_ok(rg.changing(tid), "R1 a change is under way")
	var gap := 0
	var both := 0
	var t0 := Time.get_ticks_msec()
	while rg.changing(tid) and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
		if a.node == null or a.body == null or not (a.node as Node3D).is_visible_in_tree():
			gap += 1
		if a.node == node_a and not is_instance_valid(body_a):
			both += 1
	var ms := Time.get_ticks_msec() - t0
	var new_key := RegionSites.part_key(pa)
	_ok(not rg.changing(tid) and gap == 0 and both == 0 and a.node != node_a, "R1 the old house stood until the new one did (%d ms, %d frames without)" % [ms, gap])
	_ok(others.keys().all(func(r: Variant) -> bool: return r.node == others[r][0] and r.body == others[r][1]), "R1 the %d other sites were not touched" % others.size())
	_ok(calls == [false] and calls2 == [false] and new_key != old_key, "R3 each change was made once, with no worker at the town's sites")
	for i in 30:
		await process_frame
	_ok(not is_instance_valid(node_a) and not is_instance_valid(body_a) and (a.block.bodies as Array).count(a.body) == 1, "R2 what stood is gone, its body too")
	_ok(_keys(rec, a).has(new_key), "R2 the town draws the new house")
	await _until(func() -> bool: return int(tn.counts.get("whole", 0)) > 0, 20.0)
	_ok(tn._whole.has(new_key), "R2 whole beside the player")
	_ok(rg.collision_live(q.x, q.y), "R2 a traveller may be set down there")

	# R4
	var calls3: Array = []
	rg.change_town(tid, _change(pa, 77003, calls3))
	await _until(func() -> bool: return a.state != RegionPager.LIVE, 60.0)
	var bodies_was := get_nodes_in_group(&"none").size()
	_at = Vector3(q.x + 3000.0, 0.0, q.y + 3000.0)
	var away := await _until(func() -> bool: return a.node == null and a.state == RegionPager.IDLE and a.block.state == RegionPager.IDLE, 60.0)
	_ok(away and bodies_was == 0 and a.body == null and (a.out as Dictionary).is_empty(), "R4 let go in the middle of it: nothing left")
	_at = Vector3(q.x, vw.ground_y_at(q.x, q.y), q.y)
	var back := await _until(func() -> bool: return a.state == RegionPager.LIVE and not rg.changing(tid), 200.0)
	_ok(back and _keys(rec, a).has(RegionSites.part_key(pa)), "R4 it comes back as the new house")

	# R5
	_at = Vector3(q.x + 3000.0, 0.0, q.y + 3000.0)
	await _until(func() -> bool: return _runs(rec).all(func(r: Variant) -> bool: return r.node == null and r.state == RegionPager.IDLE), 90.0)
	var pb := _house(b)
	rg.change_town(tid, _change(pb, 77004, []))
	var far := await _until(func() -> bool: return not rg.changing(tid), 90.0)
	_ok(far and b.node == null and _keys(rec, b).has(RegionSites.part_key(pb)), "R5 a town out of sight takes the change over")
	print("SITE REDRAW: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	vw.queue_free()
	await process_frame
	quit(1 if fails > 0 else 0)
