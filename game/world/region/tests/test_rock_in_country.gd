extends SceneTree
## The rock's body where it stands in the living country (RegionPager._rock): seed 1, the karst hill by the border and the ground round it.
##   RC1 the beds are there, and none of their corners stands further from the ground one walks on than a block can
##   RC2 a ray from above over a bed's tread meets the bed, not the ground beneath it
##   RC3 a journey begun before ground 4 has none
## Planted in RC1: the same corners measured with twice their height, as the rock stood when its heights were read in the wrong unit.
## godot --headless --path game --script res://world/region/tests/test_rock_in_country.gd      (REALM_REGION=1 is set here)

const Lib := preload("res://tests/saves/home_land_lib.gd")
const RockBody := preload("res://world/nature/rock_body.gd")
const HILL := Vector2(199.26, 388.08)
const OVER := 1.7                      # RockBody.OUT_M square to a face of 2 in 1, and the block's worn front beyond it
const UNDER := 3.4                     # two beds not parted, and their back ROOT_M further into such a hill
var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += int(not c)


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _beds(lv: LivingValley) -> Array[PackedVector3Array]:
	var w := lv.world
	var y := w.ground_y_at(HILL.x - 11.0, HILL.y + 10.0)
	w.teleport_player(lv.player_actor, Vector3(HILL.x - 11.0, y + 0.2, HILL.y + 10.0))
	var t0 := Time.get_ticks_msec()
	# Every square within the 60 m that are measured: with one of them only, a fifth of the beds were looked at and the rest passed unseen.
	var live := false
	while Time.get_ticks_msec() - t0 < 90000 and not live:
		await process_frame
		live = true
		for i in 9:
			live = live and w.region.collision_live(HILL.x + float(posmod(i, 3) - 1) * 60.0, HILL.y + float(int(i / 3.0) - 1) * 60.0)
	_ok(live, "RC0 all the ground within 60 m of the hill is in after %.0f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	for _i in 60:
		await physics_frame
	var out: Array[PackedVector3Array] = []
	for b: StaticBody3D in w.region.find_children("*", "StaticBody3D", true, false):
		for o: int in b.get_shape_owners():
			for k in b.shape_owner_get_shape_count(o):
				var sh := b.shape_owner_get_shape(o, k) as ConcavePolygonShape3D
				if sh != null and b.has_meta(&"rock_beds"):
					out.append(sh.get_faces())
	return out


func _run() -> void:
	var dir := OS.get_user_data_dir().path_join("rock_in_country")
	DirAccess.make_dir_recursive_absolute(dir)
	var lv: LivingValley = await Lib.open(self, dir, {"seed": 1})
	var w := lv.world
	var sets := await _beds(lv)
	var n := 0
	var off := 0
	var planted := 0
	var above := 0.0
	var below := 0.0
	var treads: Array[Vector3] = []
	for tris: PackedVector3Array in sets:
		for k in range(0, tris.size(), 3):
			for q in 3:
				var p := tris[k + q]
				if Vector2(p.x, p.z).distance_to(HILL) > 60.0:
					continue
				var g := w.ground_y_at(p.x, p.z)
				n += 1
				above = maxf(above, p.y - g)
				below = maxf(below, g - p.y)
				if p.y - g > OVER or g - p.y > UNDER:
					off += 1
					if off <= 3:
						print("FAIL RC1 out of reach: %s of %s %s %s, ground %.2f" % [p, tris[k], tris[k + 1], tris[k + 2], g])
				planted += int(p.y * 2.0 - g > OVER)
			var nr := (tris[k + 2] - tris[k]).cross(tris[k + 1] - tris[k])
			if nr.length() > 0.25 and nr.normalized().y > 0.98:
				treads.append((tris[k] + tris[k + 1] + tris[k + 2]) / 3.0)
	_ok(n > 300 and off == 0 and planted > n / 2, "RC1 %d corners of beds within 60 m of the hill, %d where no block can reach (%.2f m over the ground at the most, %.2f m under it); planted, twice as high: %d" % [n, off, above, below, planted])
	var met := 0
	var asked := 0
	var space := w.get_world_3d().direct_space_state
	for t in treads.slice(0, 200):
		if w.ground_y_at(t.x, t.z) > t.y - 0.05:
			continue
		asked += 1
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(t + Vector3.UP * 0.3, t + Vector3.DOWN * 3.0))
		met += int(not hit.is_empty() and absf((hit["position"] as Vector3).y - t.y) < 0.03)
	_ok(asked > 10 and met >= asked - asked / 20, "RC2 at %d of %d treads that stand over the ground a foot meets the tread" % [met, asked])
	var land := lv.session.home_land_seed
	await Lib.close(self, lv)
	var old: LivingValley = await Lib.open(self, dir, {"seed": 1, "home_land_seed": land, "home_land_rev": 3})
	var none := await _beds(old)
	_ok(old.session.home_land_rev == 3 and not old.world.region.design.broken_sides and none.is_empty() and old.world.region.collision_live(HILL.x, HILL.y), "RC3 on ground 3 the hill stands and has %d squares of beds" % none.size())
	await Lib.close(self, old)
	print("test_rock_in_country: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)
