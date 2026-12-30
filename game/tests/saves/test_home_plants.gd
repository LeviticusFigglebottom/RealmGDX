extends SceneTree
## An older journey (seed 7 of 22 December, and the published save) opened on today's plants: none stands in or within a metre of a
## house, fence or rail, a path, a field, a thing he laid down, him, his horse or a resident; each stands on that journey's ground;
## what he gathered stays gathered. Where a tree of today would stand in his way it is left out for that journey (KeptPlaces).
##   godot --headless --path game --script res://tests/saves/test_home_plants.gd [-- plant=1] [only=<part of a save's name>|new]
## plant=1: the places are not kept. The tree that stands where he laid a thing must then be found, and the test fails.
## plant=earth: the earth put in place of the ground round a lode lies a foot (0.3 m) too low. It must be found under the plants there.

const Lib := preload("res://tests/saves/home_land_lib.gd")
const DIR := "res://tests/saves/fixtures/released/"
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const Stock := preload("res://world/nature/tree_stock.gd")

var fails := 0
var tmp := ""
var earth_down := 0.0            # plant=earth
var looked := 0                  # plants the last look got through: a look that broke off proves nothing


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print("ok   " if c else "FAIL ", what)
	fails += 0 if c else 1


## [kind, place, half width of its foot, is it a tree] of every plant.
static func plants(lv: LivingValley) -> Array:
	var ow := lv.world.overworld
	var b := {}
	var n := int(512.0 / VoxelOverworld.SCATTER_M)
	ow._scatter_flora(b, Rect2i(0, 0, n, n), Rect2(-253.0, -253.0, 506.0, 506.0))
	var out: Array = []
	for k: String in b:
		var kind := k.get_slice("|", 2)
		var tree: bool = ow.bank.is_tree(kind)
		for xf0: Transform3D in b[k]:
			var xf := FloraField.pose(xf0, tree)
			out.append([kind, xf.origin, float(Stock._row(ow.bank, kind, xf)["radius_m"]) if tree else 0.3, tree])
	return out


## What a plant stands in or within a metre of, by the bodies in the world and by the ground's own marks: {what: [plant, ...]}.
func _in_the_way(lv: LivingValley, all: Array) -> Dictionary:
	var bad := {}
	looked = 0
	var fld: VoxelTerrainField = lv.world.landscape.voxel_field
	var space := lv.world.get_world_3d().direct_space_state
	var skip: Array[RID] = []
	var earth: Array[RID] = []                               # the opened ground round a lode or a hole: ground as well, asked of its height below
	for body: Node in lv.world.find_children("*", "StaticBody3D", true, false):
		if body.get_parent().name == &"FloraCollision" or String(body.name).begins_with("Flora_") or String(body.name).contains("Terrain") or body.name == &"Ground" or body.name == &"FallNet":
			skip.append((body as StaticBody3D).get_rid())
	for body: Node in lv.find_children("*", "StaticBody3D", true, false):      # it hangs beside the world, not in it
		if body.has_meta(&"earth"):
			earth.append((body as StaticBody3D).get_rid())
	skip.append_array(earth)
	var round := CylinderShape3D.new()
	round.height = 0.8
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = round
	q.exclude = skip
	q.collision_mask = 0xFFFFFFFF
	var not_earth: Array[RID] = skip.filter(func(b: RID) -> bool: return not earth.has(b))
	var on_earth := 0
	var things: Array[Vector3] = []
	for h: Dictionary in lv.valley_gear.gear.heaps():
		things.append(ValleyGear._heap_at(h))
	var law: ValleyLawLife = ValleyLawLife.of(lv)
	var cage: Vector3 = law.places(lv)["cell"]               # the lock-up is only built where there is a window
	var say := func(what: String, p: Array) -> void:
		if not bad.has(what):
			bad[what] = []
		(bad[what] as Array).append("%s (%.1f, %.1f)" % [p[0], (p[1] as Vector3).x, (p[1] as Vector3).z])
	for p: Array in all:
		var at: Vector3 = p[1]
		var foot := float(p[2])
		if fld.road_edge_at(at.x, at.z) < 1.0 + foot:
			say.call("a path", p)
		for d: Vector2 in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var c := Vector2(at.x, at.z) + d * (1.0 + foot)
			if fld.mat_at(c.x, c.y) in [F.Mat.SOIL, F.Mat.STUBBLE, F.Mat.YARD]:
				say.call("a field or yard", p)
				break
		for t: Vector3 in things:
			if Vector2(t.x - at.x, t.z - at.z).length() < 1.0 + foot:
				say.call("a thing laid down", p)
		if Vector2(cage.x - at.x, cage.z - at.z).length() < 1.0 + 1.3 + foot:
			say.call("the lock-up's place", p)
		var r := fld.surface_range(at.x, at.z, 0.35, 0.35)
		if at.y < r.x - 0.15 or at.y > r.y + 0.02:
			say.call("the air or the earth (%+.2f)" % snappedf(at.y - r.x, 0.05), p)
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at + Vector3.DOWN * 2.0, 0xFFFFFFFF)
		ray.hit_back_faces = false
		ray.exclude = not_earth
		var floor_hit := space.intersect_ray(ray) if not earth.is_empty() else {}
		if not floor_hit.is_empty() and earth.has(floor_hit["rid"]):
			on_earth += 1
			var sown := float(lv.world.natural_y_at(at.x, at.z))         # a plant on a slope is set as low as its foot's lowest edge: the ground is asked, not the plant
			var off := (floor_hit["position"] as Vector3).y - earth_down - sown
			if at.y - sown < -0.15:
				print("     on opened ground %s (%.1f, %.1f): %.2f m under the ground it was sown on, the opened ground %+.2f from it" % [p[0], at.x, at.z, sown - at.y, off])
			if absf(off) > 0.13:                             # half a cell
				say.call("the opened ground's height (%+.2f)" % snappedf(off, 0.05), p)
		round.radius = 1.0 + foot
		q.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 1.0)
		for hit: Dictionary in space.intersect_shape(q, 4):
			var n := hit["collider"] as Node
			if n != null and String(n.name).begins_with("HitBody"):
				continue                                 # a deer walks where it likes
			var who := String(n.name) if n != null else "?"
			var up := n
			while up != null and up != lv.world and up != lv and up.get_parent() != null and up.get_parent() != lv.world:
				up = up.get_parent()
			var whose := ""
			if who == "Solid":
				whose = " of %s at %s" % [n.get_parent().name, (n as Node3D).global_position]
			elif who.begins_with("CraftCollision"):
				for st: Dictionary in lv.world.landscape.site_plan.sites:
					if (st["pos"] as Vector2).distance_to(Vector2(at.x, at.z)) < 9.0:
						whose += " %s %s" % [st["id"], st["pos"]]
			say.call("%s/%s%s" % [up.name if up != null else &"", who.rstrip("0123456789@"), whose], p)
		looked += 1
	print("     %d pieces of opened ground, %d plants on them" % [earth.size(), on_earth])
	return bad


func _judge(lv: LivingValley, name: String) -> Array:
	for _i in 10:
		await physics_frame
	var all := plants(lv)
	var bad := _in_the_way(lv, all)
	print("     the hero of the save: ", str(lv.session.player_save._slots if lv.session.player_save != null else {}).left(400))
	_ok(all.size() > 3000, "%s: %d plants, ground %d, places kept: %d" % [name, all.size(), lv.session.saved_ground_rev, lv.session.kept_places.size()])
	_ok(bad.is_empty() and looked == all.size() and looked > 3000, "%s: none in the way of anything (%d looked at)" % [name, looked])
	for what: String in bad:
		print("     %s: %d, %s" % [what, (bad[what] as Array).size(), str((bad[what] as Array).slice(0, 4))])
	return all


func _gathered(lv: LivingValley) -> String:
	var g: Variant = lv.session._valley_adapter.save_shared_dict().get("gather_state", {})
	return JSON.stringify(g, "", true)


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var spoil := OS.get_cmdline_user_args().has("plant=1")
	earth_down = 0.3 if OS.get_cmdline_user_args().has("plant=earth") else 0.0
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.trim_prefix("only=")
	tmp = OS.get_user_data_dir().path_join("home_plants_test" + only)
	DirAccess.make_dir_recursive_absolute(tmp)
	for old: String in ["home_land_seed7_f3", "playtest-2026-12-21_valley_f3", "playtest-2026-12-23_slopes_f3"]:
		if only != "" and not old.contains(only):
			continue
		var p := tmp.path_join(old + ".rlmsav")
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_buffer(FileAccess.get_file_as_bytes(DIR + old + ".rlmsav.gz").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
		f.close()
		var lv: LivingValley = await Lib.open(self, tmp, {"save_path": p})
		var in_valley := lv.valley_gear.gear.heaps().size() + (0 if lv._in_dungeon or lv.session.player_save._slots.is_empty() else 1)     # a save without the hero's place opens where a new journey does
		_ok(lv.session.plants_rev == KeptPlaces.REV and lv.session.kept_places.size() >= in_valley, "%s: from before these plants, his places are kept: %d for %d (in the barrow: %s, hamlet %d, at %s)" % [old,
			lv.session.kept_places.size(), in_valley, lv._in_dungeon, lv._hamlet_idx, lv.player_actor.global_position])
		var all := await _judge(lv, old)
		var got := _gathered(lv)
		# A tree of today that would stand where he laid a thing down, yesterday.
		var tree: Array = []
		for t: Array in all:
			var at: Vector3 = t[1]
			if bool(t[3]) and Vector2(at.x, at.z).length() > 90.0 and lv.world.is_walkable(at + Vector3(1.5, 0.0, 0.0)):
				tree = t
				break
		var spot: Vector3 = tree[1]
		var gear := lv.valley_gear
		var thing: ItemModel = gear.gear.ledger.list_items(lv.local_slot)[0]
		_ok(bool(gear.gear.drop(thing.item_id, gear._place(spot)).get("ok", false)), "%s: a thing lies where today a %s stands" % [old, tree[0]])
		lv.session.plants_rev = KeptPlaces.REV if spoil else 0
		_ok(bool(lv.action_quick_save(true).get("ok", false)), "%s: saved" % old)
		await Lib.close(self, lv)
		lv = await Lib.open(self, tmp, {"save_path": tmp.path_join("home_land.rlmsav")})
		all = await _judge(lv, old + ", the thing in the tree")
		_ok(not all.any(func(t: Array) -> bool: return (t[1] as Vector3).distance_to(spot) < 0.1), "%s: the tree is left out" % old)
		_ok(_gathered(lv) == got, "%s: what he gathered stays gathered" % old)
		# He takes it up, saves and comes again: no tree has shot up there meanwhile.
		var mine := lv.valley_gear.gear.heaps().filter(func(h: Dictionary) -> bool: return ValleyGear._heap_at(h).distance_to(spot) < 2.0)
		if not mine.is_empty():
			lv.valley_gear.take_heap(String(mine[0]["id"]))
		lv.action_quick_save(true)
		await Lib.close(self, lv)
		lv = await Lib.open(self, tmp, {"save_path": tmp.path_join("home_land.rlmsav")})
		_ok(not plants(lv).any(func(t: Array) -> bool: return (t[1] as Vector3).distance_to(spot) < 0.1), "%s: and stays out when the thing is taken up" % old)
		await Lib.close(self, lv)
	if only != "" and only != "new":
		print("FAILS %d" % fails)
		quit(1 if fails > 0 else 0)
		return
	var young: LivingValley = await Lib.open(self, tmp, {"seed": 7})
	_ok(young.session.kept_places.is_empty() and young.world.overworld.kept.is_empty(), "a new journey keeps nothing free")
	await _judge(young, "a new journey")
	await Lib.close(self, young)
	print("FAILS %d" % fails)
	quit(1 if fails > 0 else 0)
