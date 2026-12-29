extends SceneTree
## The walls of rock in the living country bar the way (RockBody, RegionPager.rock_at): seed 1, the cliff by the first cave mouth.
##   RW1 the hero runs at a wall and stays before it; an arrow's and the camera's ray meet it
##   RW2 ... and walks away again: he sticks nowhere at a wall's foot
##   RW3 where rock stands over the ground nobody is set down (is_walkable), and where none stands the way is not barred
##   RW4 a horse will not go into it
##   RW6 no edge of the rock hangs open over the ground: from behind and above too it is whole
##   RW5 a beast that runs at it goes round or stands
##   RW7 the loose stones' places are told (RegionPager.rock_spots)
## Planted in RW6: the rock a metre higher. In RW3 to RW5: the same with the blocks' cover taken away.
## godot --headless --path game --script res://world/region/tests/test_rock_bars.gd      (REALM_REGION=1 is set here)

const Lib := preload("res://tests/saves/home_land_lib.gd")
const AWAY_M := 3.0
var fails := 0
var w: ValleyWorld = null


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += int(not c)


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _ray(a: Vector3, b: Vector3) -> Dictionary:
	return w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))


## How high rock stands over the ground there (0: none).
func _over(x: float, z: float) -> float:
	var g := w.ground_y_at(x, z)
	var hit := _ray(Vector3(x, g + 16.0, z), Vector3(x, g - 0.5, z))
	if hit.is_empty():
		return 0.0
	var b := hit["collider"] as Node
	return (hit["position"] as Vector3).y - g if b.has_meta(&"rock_beds") else 0.0


func _run() -> void:
	var dir := OS.get_user_data_dir().path_join("rock_bars")
	DirAccess.make_dir_recursive_absolute(dir)
	var lv: LivingValley = await Lib.open(self, dir, {"seed": 1})
	w = lv.world
	var hero := lv.player_actor as RigActor
	lv.player_ctrl.set("input_enabled", false)
	var mouth: Dictionary = w.region.design.cave_mouths()[0]
	var c: Vector2 = mouth["pos"]
	w.teleport_player(hero, Vector3(c.x, w.ground_y_at(c.x, c.y) + 0.3, c.y))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000:
		await process_frame
		var all := true
		for q in 9:
			all = all and w.region.collision_live(c.x + float(posmod(q, 3) - 1) * 60.0, c.y + float(int(q / 3.0) - 1) * 60.0)
		if all:
			break
	for _i in 30:
		await physics_frame

	# Places before a wall: free ground, rock over a man's chest within two strides, and a run-up.
	var spots: Array = []
	var barred := 0
	var told := 0
	var free := 0
	var wrong := 0
	for j in range(-60, 60, 2):
		for i in range(-60, 60, 2):
			var x := floorf(c.x) + float(i) + 0.5
			var z := floorf(c.y) + float(j) + 0.5
			var up := _over(x, z)
			if up > 1.0:
				barred += 1
				told += int(not w.is_walkable(Vector3(x, 0.0, z)))
			elif up == 0.0:
				free += 1
				var by := false                       # a cell is a metre: rock may stand in its other half
				for q in 8:
					var o := Vector2.RIGHT.rotated(TAU * float(q) / 8.0) * 1.1
					by = by or _over(x + o.x, z + o.y) > 0.0 or not _ray(Vector3(x + o.x, w.ground_y_at(x, z) + 16.0, z + o.y), Vector3(x + o.x, w.ground_y_at(x + o.x, z + o.y) + 0.3, z + o.y)).is_empty()
				wrong += int(w.rock_at(x, z) and not by)
			if up < 1.6:
				continue
			for q in 8:
				var out := Vector2.RIGHT.rotated(TAU * float(q) / 8.0)
				var at := Vector2(x, z) + out * AWAY_M
				var clear := true
				for s in 3:
					var p := Vector2(x, z) + out * (AWAY_M - 0.6 * float(s))
					clear = clear and _over(p.x, p.y) == 0.0 and not w.rock_at(p.x, p.y)
				if clear and absf(w.ground_y_at(at.x, at.y) - w.ground_y_at(x, z)) < 5.0:
					spots.append([at, -out, Vector3(x, w.ground_y_at(x, z) + up * 0.5, z)])
					break
	print("spots %d" % spots.size())
	var some: Array = []
	for k in 24:
		if spots.size() >= 24:
			some.append(spots[int(float(k) * float(spots.size()) / 24.0)])
	var through := 0
	var rays := 0
	var stuck := 0
	var reached := 0
	for s: Array in some:
		var at: Vector2 = s[0]
		var d: Vector2 = s[1]
		var a := Vector3(at.x, w.ground_y_at(at.x, at.y) + 0.2, at.y)
		hero.global_position = a
		hero.velocity = Vector3.ZERO
		var d3 := Vector3(d.x, 0.0, d.y)
		# ... and a stride beyond it: under an overhang the middle is air, with the wall behind.
		var shot := _ray(a + Vector3.UP * 1.2, s[2])
		if shot.is_empty():
			shot = _ray(s[2], (s[2] as Vector3) + d3 * 2.5)
		rays += int(not shot.is_empty())
		if shot.is_empty():
			print("  no rock met from %s to %s, over it %.2f" % [a, s[2], _over(s[2].x, s[2].z)])
		hero.sprint = true
		hero.move_dir = d3
		for _i in 120:
			await physics_frame
		var end := hero.global_position
		reached += int(not _ray(end + Vector3.UP * 0.9, end + Vector3.UP * 0.9 + d3 * 2.0).is_empty())
		# In the rock: rock stands higher over the ground there than his feet are.
		var up := _over(end.x, end.z)
		if up > 0.4 and w.ground_y_at(end.x, end.z) + up > end.y + 0.4:
			through += 1
			print("  in the rock at %s, %.2f m of it over the ground" % [end.snappedf(0.01), up])
		var got := 0.0
		for q in 4:                                   # back the way he came, else to a side
			hero.move_dir = (-d3).rotated(Vector3.UP, [0.0, 0.8, -0.8, 1.5][q])
			for _i in 45:
				await physics_frame
			got = maxf(got, Vector2(hero.global_position.x - end.x, hero.global_position.z - end.z).length())
			if got > 1.5:
				break
		if got <= 1.5:
			stuck += 1
			print("  stuck at %s, came %.2f m" % [end.snappedf(0.01), got])
	hero.move_dir = Vector3.ZERO
	hero.sprint = false
	_ok(some.size() == 24 and through == 0 and rays == some.size() and reached >= 12, "RW1 of %d runs at a wall %d ended in the rock, %d right before it; %d rays from the chest to the rock met something" % [some.size(), through, reached, rays])
	_ok(stuck == 0, "RW2 %d of them could not leave its foot again" % stuck)

	var edges := {}
	for b: StaticBody3D in w.region.find_children("*", "StaticBody3D", true, false):
		if not b.has_meta(&"rock_beds"):
			continue
		for o: int in b.get_shape_owners():
			for k in b.shape_owner_get_shape_count(o):
				var sh := b.shape_owner_get_shape(o, k) as ConcavePolygonShape3D
				if sh == null:
					continue
				var tris := sh.get_faces()
				for i in range(0, tris.size(), 3):
					if Vector2(tris[i].x, tris[i].z).distance_to(c) > 70.0:
						continue
					for e in 3:
						var p := tris[i + e]
						var q := tris[i + posmod(e + 1, 3)]
						var mid := ((p + q) * 0.5).snappedf(0.004)
						edges[mid] = int(edges.get(mid, 0)) + 1
	var open_ := 0
	var open_up := 0
	var worst := 0.0
	var single := {}                              # where two squares of the country meet the same edge comes out a hair apart
	for mid: Vector3 in edges:
		if edges[mid] == 1:
			var near := mid.snappedf(0.05)
			single[near] = int(single.get(near, 0)) + 1
	for mid: Vector3 in edges:
		if edges[mid] == 1 and Vector2(mid.x, mid.z).distance_to(c) < 66.0:
			var pair := 0
			for q in 27:
				pair += int(single.get(mid.snappedf(0.05) + Vector3(float(posmod(q, 3) - 1), float(posmod(q >> 0, 9) / 3 - 1), float(q / 9 - 1)) * 0.05, 0))
			if pair > 1:
				continue
			var over := mid.y - w.ground_y_at(mid.x, mid.z)
			open_up += int(over + 1.0 > 0.2)
			if over > 0.2:
				open_ += 1
				worst = maxf(worst, over)
				if open_ < 12:
					print("  open at %s, %.2f m over the ground" % [mid, over])
	_ok(edges.size() > 1000 and open_ == 0 and open_up > 50, "RW6 %d edges, %d open over the ground (%.2f m at the most); planted, a metre higher: %d" % [edges.size(), open_, worst, open_up])

	# RW7 the loose stones are told of, each once and each where a stone lies.
	var area := Rect2(c - Vector2(50, 50), Vector2(100, 100))
	var spots_ := w.region.rock_spots(area)
	var lies := 0
	var lies_off := 0
	for s: Vector3 in spots_:
		for q in 2:
			var x := s.x + 6.0 * float(q)
			var hit := _ray(Vector3(x, w.ground_y_at(x, s.y) + 3.0, s.y), Vector3(x, w.ground_y_at(x, s.y) + 0.02, s.y))
			if not hit.is_empty():
				lies += int(q == 0)
				lies_off += int(q == 1)
	_ok(spots_.size() > 40 and lies >= spots_.size() * 4 / 5 and lies_off < spots_.size() / 2 and w.region.rock_spots(Rect2(1.0e6, 0, 10, 10)).is_empty(), "RW7 %d loose stones told of, at %d of them something stands over the ground; planted, six metres aside: %d" % [spots_.size(), lies, lies_off])

	var t := HorseTerrain.new(w)
	var horse := HorseBody.new()
	horse.setup("bramble", t, false)
	w.add_child(horse)
	var herd := WildlifeHerds.new()
	herd.world = w
	var no := [0, 0]
	var beasts := [0, 0]
	var walk := [0, 0]
	var kept := {}
	for round_ in 2:
		if round_ == 1:                               # planted: nobody is told
			for pg: RegionPager.Page in w.region.pages.values():
				for b: RegionPager.Block in pg.blocks:
					kept[b] = b.rock_cover
					b.rock_cover = PackedByteArray()
		for s: Array in some:
			var at: Vector2 = s[0]
			var d: Vector2 = s[1]
			var p := at
			for _i in 40:                             # a horse walked on by quarter metres for as long as she will go
				var here := Vector3(p.x, w.ground_y_at(p.x, p.y), p.y)
				horse.global_position = here
				if horse._blocked_along(Vector3(d.x, 0.0, d.y), 1.0) != &"":
					break
				p += d * 0.25
			no[round_] += int(_over(p.x, p.y) > 0.5)
			var a := WildlifeHerds.Animal.new()
			a.species = "deer"
			a.pos = at
			for _i in 160:
				if not herd._go(a, a.pos + d * 0.1, at + d * 14.0, 0.02):
					break
				if _over(a.pos.x, a.pos.y) > 0.6:
					beasts[round_] += 1
					if round_ == 0:
						print("  beast in the rock at %s, told %s, from %s" % [a.pos.snappedf(0.01), w.rock_at(a.pos.x, a.pos.y), at])
					break
		if round_ == 1:
			for j in range(-60, 60, 4):
				for i in range(-60, 60, 4):
					var x := floorf(c.x) + float(i) + 0.5
					var z := floorf(c.y) + float(j) + 0.5
					if _over(x, z) > 1.0:
						walk[0] += 1
						walk[1] += int(w.is_walkable(Vector3(x, 0.0, z)))
	for b: RegionPager.Block in kept:
		b.rock_cover = kept[b]
	_ok(barred > 100 and told >= barred - barred / 50 and wrong <= free / 100 and walk[1] > 0, "RW3 rock over a metre high at %d places, %d refused; %d free places, %d refused for rock far off; planted, no cover: %d of %d taken for ground" % [barred, told, free, wrong, walk[1], walk[0]])
	_ok(no[0] == 0, "RW4 %d of %d horses stood in the rock; without its cover (her own rays only): %d" % [no[0], some.size(), no[1]])
	_ok(beasts[0] == 0 and beasts[1] > 5, "RW5 %d of %d beasts ran into the rock; planted, without its cover: %d" % [beasts[0], some.size(), beasts[1]])
	herd.free()
	horse.queue_free()
	await Lib.close(self, lv)
	print("test_rock_bars: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)
