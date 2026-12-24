extends SceneTree
## Nothing grows through a camp: the plants under the muster field's and the besiegers' tents, stakes and engines make way while the
## camp stands (CampGround), and are there again when it is struck.
##   CG1  planted: a camp put up without it stands in shrubs and trees
##   CG2  with it none is left in the footprint of any piece, for the eye or for a body, and no save's list of felled trees names one
##   CG3  the muster field's camp stands through a save and a load; the load's new plants make way as well
##   CG4  struck, everything is back as it was: each tree and shrub, drawn and solid, not one more nor fewer
##   CG5  a tree felled before the camp, or by a list that comes while it stands, stays felled; what two camps share comes back with the second
## The besiegers' camp is put up in a world that is drawn, the muster field's in the whole valley (headless: its bodies, not its pictures).
##   godot --headless --path game --script res://scenes/valley/tests/test_camp_ground.gd

const Lib := preload("res://tests/saves/home_land_lib.gd")
const Stock := preload("res://world/nature/tree_stock.gd")
const Look := preload("res://world/nature/tests/test_tree_stock.gd")

var fails := 0
var world: ValleyWorld


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _drawn() -> void:
	for _i in 3:
		await process_frame
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 30000 and world.overworld.field_nodes != null and not world.overworld.field_nodes.settled():
		await process_frame


## Every plant of Belorgard that stands: id -> its row.
func _all() -> Dictionary:
	var out := {}
	for t: Dictionary in Stock.near(world, Vector3.ZERO, 250.0) + Stock.near_shrubs(world, Vector3.ZERO, 400.0):
		out[t["id"]] = t
	return out


## The plants that stand in a piece of the camp: {id: row}. Told from the drawn pieces' own boxes, not from what CampGround keeps.
func _in_the_way(camp: Node3D) -> Dictionary:
	var out := {}
	for body: Node in camp.find_children("*", "StaticBody3D", true, false):
		for cs: Node in body.get_children():
			var c := cs as CollisionShape3D
			if c == null or not c.shape is BoxShape3D:
				continue
			var half := (c.shape as BoxShape3D).size * 0.5
			var xf := c.global_transform
			for t: Dictionary in Stock.near(world, xf.origin, 5.0) + Stock.near_shrubs(world, xf.origin, 5.0):
				var p := xf.affine_inverse() * (t["pos"] as Vector3)
				if Vector2(maxf(absf(p.x) - half.x, 0.0), maxf(absf(p.z) - half.z, 0.0)).length() < float(t["radius_m"]):
					out[t["id"]] = t
	return out


func _put_up(at: Vector3) -> Node3D:
	return ValleySiegeProps.build(world, Vector3.ZERO, Vector3(0, 0, 1), at, at - Vector3(0, 0, 26), world.ground_y_at)


## Where the besiegers' camp stands in the most plants, trees among them.
func _thick() -> Vector3:
	var best := Vector3.ZERO
	var most := -1
	for x in range(-180, 181, 30):
		for z in range(-180, 181, 30):
			var trees := Stock.near(world, Vector3(x, 0, z), 14.0).size()
			var shrubs := Stock.near_shrubs(world, Vector3(x, 0, z), 14.0).size()
			if mini(trees, shrubs) * 10 + trees + shrubs > most:
				most = mini(trees, shrubs) * 10 + trees + shrubs
				best = Vector3(x, 0, z)
	return best


func _run() -> void:
	world = ValleyWorld.new()
	root.add_child(world)
	world.build_valley(null, 0, {"region": false, "build_visuals": true, "build_dungeon": false, "build_nav": false})
	await _siege(_all())
	world.free()
	OS.set_environment("REALM_REGION", "1")
	var tmp := OS.get_user_data_dir().path_join("camp_ground")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv := await Lib.open(self, tmp, {"seed": 1, "home_land_seed": 1})
	var o := ValleyOrientation.of(lv)
	if o != null:
		if ValleyOrientation.is_asking(lv):
			o.call("_on_road_choice", "skip")
		o.choose("skip")
	world = lv.world
	await _muster(lv, _all())
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	await Lib.close(self, lv)
	quit(0 if fails == 0 else 1)


func _siege(before: Dictionary) -> void:
	var at := _thick()
	at.y = world.ground_y_at(at.x, at.z)
	var fn := func() -> Array[Vector3]: return [at] as Array[Vector3]
	world.overworld.field_nodes.focus_fn = fn
	await _drawn()
	var camp := _put_up(at)
	var stood := _in_the_way(camp)
	var trees := stood.keys().filter(func(id: String) -> bool: return world.overworld.bank.is_tree(id.get_slice("@", 0)))
	_ok(stood.size() - trees.size() >= 1 and trees.size() >= 1, "CG1 planted: at (%.0f, %.0f) the camp alone stands in %d shrubs and %d trees" % [at.x, at.z, stood.size() - trees.size(), trees.size()])
	var seen := {}
	var solid := {}
	for id: String in stood:
		seen[id] = Look._seen(world, stood[id])
		solid[id] = Look._solid(world, stood[id])
	var g := CampGround.under(camp, world)
	await _drawn()
	var left := stood.values().filter(func(t: Dictionary) -> bool: return Look._seen(world, t) > 0 or Look._solid(world, t) > 0)
	_ok(seen.values().all(func(n: int) -> bool: return n > 0) and _in_the_way(camp).is_empty() and left.is_empty(), "CG2 %d make way, none is drawn or solid in it any more (%d)" % [g.lent.size(), left.size()])
	_ok(Stock.taken(world).is_empty(), "CG2 the felled trees' list names none of them")
	# A second camp on the same ground, then a list from a save that names one of the lent trees.
	var twin := _put_up(at)
	CampGround.under(twin, world)
	camp.free()
	await _drawn()
	_ok(_in_the_way(twin).is_empty(), "CG5 one of two camps is struck: what they share stays away")
	var felled := String(trees[0])
	Stock.set_taken(world, PackedStringArray([felled]))
	twin.free()
	await _drawn()
	var now := _all()
	_ok(now.size() == before.size() - 1 and not now.has(felled) and Stock.taken(world) == PackedStringArray([felled]), "CG5 both struck: all but the felled one are back (%d of %d)" % [now.size(), before.size()])
	var third := _put_up(at)
	CampGround.under(third, world)
	third.free()
	_ok(not _all().has(felled), "CG5 felled before a camp came: it does not grow again when that is struck")
	Stock.set_taken(world, PackedStringArray())
	await _drawn()
	var same := stood.keys().all(func(id: String) -> bool: return Look._seen(world, stood[id]) == int(seen[id]) and Look._solid(world, stood[id]) == int(solid[id]))
	_ok(same and _all().size() == before.size() and _all().has_all(before.keys()), "CG4 the besiegers gone: each is drawn and solid as it was")


func _muster(lv: LivingValley, before: Dictionary) -> void:
	var mf := ValleyMusterField.of(lv)
	mf.auto_tick = false
	var shrub: Dictionary = Stock.near_shrubs(world, Vector3(ValleyMusterField.TOWN_ANCHOR), 120.0).filter(func(t: Dictionary) -> bool: return Look._solid(world, t) > 0)[0]
	mf._field_pos = (shrub["pos"] as Vector3) + Vector3(5.0, 0.0, 12.0)      # its first tent a metre beside the shrub
	mf._field_yaw = 0.0
	mf._host_row = {"id": 1, "troops": 400, "realm_name": "", "leader": ""}
	mf._sync_props()
	await _drawn()
	var id := String(shrub["id"])
	_ok(mf.field != null and not _all().has(id) and Look._solid(world, shrub) == 0 and _in_the_way(mf.field).is_empty(), "CG2 the muster field's tents: %s made way" % id)
	var was := world.overworld
	var saved: Dictionary = lv.action_quick_save(true)
	_ok(bool(saved.get("ok", false)) and Stock.taken(world).is_empty(), "CG3 saved while the camp stands %s" % str(saved.get("error", "")))
	var read: Dictionary = lv.action_quick_load(true)
	for _i in 30:
		await physics_frame
	await _drawn()
	_ok(bool(read.get("ok", false)) and mf.field != null and world.overworld != was and not _all().has(id) and _in_the_way(mf.field).is_empty(), "CG3 loaded: the ground is laid anew, the camp stands and nothing grows in it")
	mf._host_row = {}
	mf._sync_props()
	await _drawn()
	var now := _all()
	_ok(mf.field == null and now.size() == before.size() and now.has_all(before.keys()) and Look._solid(world, now[id]) > 0, "CG4 the host marches off: %d plants, as before the camp (%d)" % [now.size(), before.size()])
	mf._field_pos = Vector3.INF
	mf.auto_tick = true
