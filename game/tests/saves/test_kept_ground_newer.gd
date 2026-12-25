extends SceneTree
## A journey begun on ground number 3 and opened by the build of ground 4 (VoxelTerrainField.SPRAY_REV: the wet rock and the stony bank by the
## falls): its cells are number 3's to the last one, and the hero, his horse, his camp and what he laid down are on firm ground where he left them.
## Opened before it: a new journey, and a real save of the released build (stepped ground); after it another new one. All of one seed, in one
## user folder, so that no cache hands one the other's ground.
##   godot --headless --path game --script res://tests/saves/test_kept_ground_newer.gd [-- plant=key|today]
## Plants: key = the two grounds share their cache files; today = the old journey is given the ground of today.

const Lib := preload("res://tests/saves/home_land_lib.gd")
const Kept := preload("res://tests/saves/kept_ground_lib.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const SEED := 20261223          # the released journey's, so that all three grounds are the same valley
const FIX := "res://tests/saves/fixtures/released/playtest-2026-12-23_slopes"
const OLD := 3
const OLD_CELLS := "48e13032a6f957a1"      # this seed as the build before SPRAY_REV made it
const NEAR_M := 0.05

var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


## Dry level places by the falls whose ground reads otherwise under the new number: there the hero and his things are put.
func _spots(now: F, was: F, lv: LivingValley) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for j in range(0, 80):
		for i in range(0, 200):
			var p := Vector2(-130.0 + 0.5 * i, -186.0 + 0.5 * j)
			if now.mat_at(p.x, p.y) == was.mat_at(p.x, p.y) or was.height_at(p.x, p.y) < was.water_level + 0.3:
				continue
			var flat := true
			for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				flat = flat and absf(was.height_at(p.x + d.x, p.y + d.y) - was.height_at(p.x, p.y)) < 0.3
			if flat and out.all(func(o: Vector2) -> bool: return o.distance_to(p) > 3.0) and lv.world.out_of_world(Vector3(p.x, was.height_at(p.x, p.y), p.y)) == "":
				out.append(p)
	return out


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	OS.set_environment("REALM_NO_SHIPPED_CACHE", "1")
	var tmp := OS.get_user_data_dir().path_join("kept_ground_newer")
	DirAccess.make_dir_recursive_absolute(tmp)
	var fresh: LivingValley = await Lib.open(self, tmp, {"seed": SEED})
	var today := Kept.ground(fresh)
	var now: F = fresh.world.landscape.voxel_field
	_ok(fresh.session.home_land_rev == ValleySession.GROUND_REV and ValleySession.GROUND_REV > OLD, "a new journey stands on the ground of today, number %d" % fresh.session.home_land_rev)
	await Lib.close(self, fresh)

	# The released build's own save, on the stepped ground, to the last cell.
	var want: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIX + "_expect.json"))
	var released := tmp.path_join("released.rlmsav")
	var f := FileAccess.open(released, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(FIX + "_f3.rlmsav.gz").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
	f.close()
	var stepped: LivingValley = await Lib.open(self, tmp, {"seed": SEED, "save_path": released})
	var stepped_ground := Kept.ground(stepped)
	var stepped_key: String = stepped.world.landscape.voxel_field.source_key
	_ok(stepped.session.home_land_rev == int(want["ground_rev"]) and stepped_ground == want["ground"], "a released journey stands on its stepped ground, number %d" % stepped.session.home_land_rev)
	await Lib.close(self, stepped)

	# Begun on number 3: the cells the old build made, in the folder where the new ground's files lie already.
	var old: LivingValley = await Lib.open(self, tmp, {"seed": SEED, "home_land_seed": int(want["home_land_seed"]), "home_land_rev": OLD})
	var was: F = old.world.landscape.voxel_field
	if OS.get_cmdline_user_args().has("plant=key"):
		was._cache_read("%s/%s" % [F.CACHE_DIR, now.source_key.trim_prefix("user:")])
	var ground := Kept.ground(old)
	_ok(old.session.home_land_rev == OLD and ground["cells"] == OLD_CELLS, "a journey on number 3 stands on that build's cells (%s)" % ground["cells"])
	_ok(ground["cells"] != today["cells"], "which are not today's (%s), so this can fail" % today["cells"])
	_ok(was.source_key != now.source_key and was.source_key != stepped_key and now.source_key != stepped_key and was.source_key != "" and was.ship_identity != now.ship_identity, "each number has files of its own (%s, %s)" % [was.source_key, now.source_key])

	var spots := _spots(now, was, old)
	_ok(spots.size() >= 4, "%d level dry places by the falls read otherwise today" % spots.size())
	for k in range(1, mini(4, spots.size())):
		var it: ItemModel = old.valley_gear.gear.ledger.list_items(old.local_slot)[0]
		old.valley_gear.gear.drop(it.item_id, old.valley_gear._place(Vector3(spots[k].x, old.world.terrain_y_at(spots[k].x, spots[k].y), spots[k].y)))
	var hero := old.player_actor
	hero.global_position = Vector3(spots[0].x, old.world.terrain_y_at(spots[0].x, spots[0].y) + 0.3, spots[0].y)
	hero.velocity = Vector3.ZERO
	var m := ValleyMounts.of(old)
	m.grant_horse(old.local_slot)
	m.saddle_horse(old.local_slot)
	var hp := spots[0] + Vector2(0.9, 0.4)
	m.body(old.local_slot).place(Vector3(hp.x, old.world.terrain_y_at(hp.x, hp.y), hp.y), 0.0)
	for _i in 90:
		await physics_frame
	var things := Kept.movables(old)
	var places := Kept.places(old)
	var camp := ValleySellswords.of(old).camp_pos()
	_ok(bool(things["on_floor"]) and (things["things"] as Dictionary).size() == 3, "he stands there, his horse by him, three things laid down (%s)" % str(things))
	_ok(bool(old.action_quick_save().get("ok", false)), "it saves")
	var kept := tmp.path_join("kept3.rlmsav")
	DirAccess.copy_absolute(old.quick_save_path(), kept)
	await Lib.close(self, old)

	# Another new journey, so that number 4's files are the last ones written and read.
	var between: LivingValley = await Lib.open(self, tmp, {"seed": SEED})
	_ok(Kept.ground(between) == today, "a new journey after it: the ground of today, not the old one's file")
	await Lib.close(self, between)

	var back: LivingValley = await Lib.open(self, tmp, {"seed": SEED, "save_path": kept})
	if OS.get_cmdline_user_args().has("plant=today"):
		back.world.landscape.prepare(back.session.home_land_seed, &"temperate_meadow", false, ValleySession.GROUND_REV)
	_ok(back.session.home_land_rev == OLD and Kept.ground(back) == ground, "opened again: number 3, its own cells and floor (%s)" % Kept.ground(back)["cells"])
	var then := Kept.movables(back)
	_ok(_at(then["hero"]).distance_to(_at(things["hero"])) < NEAR_M and bool(then["on_floor"]) and _firm(back, _at(then["hero"])), "the hero on firm ground where he stood (%s, was %s)" % [then["hero"], things["hero"]])
	_ok(_at(then["horse"]).distance_to(_at(things["horse"])) < NEAR_M and _firm(back, _at(then["horse"])), "his horse as well (%s, was %s)" % [then["horse"], things["horse"]])
	var lost: Array[String] = []
	for k: String in things["things"]:
		var at := _at((then["things"] as Dictionary).get(k, [0, -999, 0]))
		if at.distance_to(_at(things["things"][k])) > NEAR_M or not _firm(back, at):
			lost.append("%s %s" % [k, at])
	_ok(lost.is_empty(), "the three things on the ground where they lay %s" % str(lost))
	var camp_now := ValleySellswords.of(back).camp_pos()
	_ok(camp_now.distance_to(camp) < NEAR_M and _firm(back, camp_now), "the sellswords' camp where it was (%s, was %s)" % [camp_now, camp])
	for _i in 90:      # the lord's bench, his stocks, the tax notice and the rampart are stood a few ticks after the valley opens
		await physics_frame
	var places_now := Kept.places(back)
	var moved: Array[String] = []
	for k: Variant in places:
		if places_now.get(k) != places[k]:
			moved.append("%s: %s, was %s" % [k, places_now.get(k), places[k]])
	for k: Variant in places_now:
		if not places.has(k):
			moved.append("%s: new" % k)
	_ok(moved.is_empty(), "%d houses, landmarks and things of the valley where they were %s" % [places.size(), str(moved.slice(0, 6))])
	await Lib.close(self, back)
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


static func _at(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func _firm(lv: LivingValley, at: Vector3) -> bool:
	return absf(at.y - lv.world.ground_y_at(at.x, at.z)) < NEAR_M
