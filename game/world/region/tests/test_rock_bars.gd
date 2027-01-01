extends SceneTree
## The walls of rock in the living country bar the way (RockBody, RegionPager.rock_at): seed 1, the cliff by the first cave mouth.
##   RW1 the hero runs at a wall and stays before it; an arrow's and the camera's ray meet it
##   RW2 ... and walks away again: he sticks nowhere at a wall's foot
##   RW3 where rock stands over the ground nobody is set down (is_walkable), and where none stands the way is not barred
##   RW4 a horse knows of it without running her nose at it (her own rays are switched off here: she is not in the tree)
##   RW6 no edge of the rock hangs open over the ground: from behind and above too it is whole
##   RW5 a beast that runs at it goes round or stands
##   RW8 whoever walks without a body (WalkRound: bands, fighters, folk on their way) goes past it or stands
##   RW9 where a road of the country runs nearest under a steep side: no rock on it as far as a cart is broad, a cart's box meets
##       none, and a man on foot comes past
##   RW10 a beast that grazed where rock comes in stands beside it afterwards
##   RW7 the loose stones' places are told (RegionPager.rock_spots)
## Planted in RW6: the rock a metre higher. In RW3 to RW5: the same with the blocks' cover taken away.
## godot --headless --path game --script res://world/region/tests/test_rock_bars.gd      (REALM_REGION=1 is set here)

const Lib := preload("res://tests/saves/home_land_lib.gd")
const AWAY_M := 3.0
const STRETCHES := 12                  # stretches of road RW9 looks at, at most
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


## The stretch `line` of road, every metre: [places of it in rock, places beside it in rock, a cart's box on it that meets rock, the same beside it].
func _by_road(hero: RigActor, line: PackedVector2Array) -> Array[int]:
	var c := line[30]
	w.teleport_player(hero, Vector3(line[0].x, w.ground_y_at(line[0].x, line[0].y) + 0.3, line[0].y))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000 and not (w.region.collision_live(c.x, c.y) and w.region.collision_live(line[0].x, line[0].y) and w.region.collision_live(line[60].x, line[60].y)):
		await process_frame
	for _i in 30:
		await physics_frame
	var on_road := 0
	var aside := 0
	var met := 0
	var met_aside := 0
	var box := PhysicsShapeQueryParameters3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(2.0, 1.6, 3.6)
	box.shape = bx
	box.collision_mask = 1
	for i in 60:
		var d := (line[i + 1] - line[i]).normalized()
		for e: float in [-1.8, 0.0, 1.8]:
			var q := line[i] + d.orthogonal() * e
			on_road += int(w.rock_at(q.x, q.y))
		for e in range(4, 46):
			for sgn: float in [-1.0, 1.0]:
				var q := line[i] + d.orthogonal() * float(e) * sgn
				aside += int(w.rock_at(q.x, q.y))
		for off: float in [0.0, 10.0, -10.0, 16.0, -16.0, 24.0, -24.0, 32.0, -32.0]:
			var q := line[i] + d.orthogonal() * off
			box.transform = Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), Vector3(q.x, w.ground_y_at(q.x, q.y) + 1.3, q.y))
			for hit: Dictionary in w.get_world_3d().direct_space_state.intersect_shape(box, 16):
				if (hit["collider"] as Node).has_meta(&"rock_beds"):
					met += int(off == 0.0)
					met_aside += int(off != 0.0)
					break
	return [on_road, aside, met, met_aside]


func _roads(hero: RigActor) -> void:
	var ds := w.region.design
	var best := -INF
	var line := PackedVector2Array()
	var steep: Array = []                         # [how far the side beside it rises in eight metres, the stretch]
	for id: String in ds.road_splines:
		var pts: PackedVector2Array = ds.road_splines[id]
		var steps := PackedVector2Array()             # the road by the metre
		for i in range(1, pts.size()):
			for m in int(pts[i].distance_to(pts[i - 1])):
				steps.append(pts[i - 1].move_toward(pts[i], float(m)))
		for i in range(40, steps.size() - 40, 10):
			var at := steps[i]
			if ValleyLandscapeBuilder.WORLD_BOUNDS.grow(40.0).has_point(at) or not w.world_bounds.grow(-60.0).has_point(at):
				continue
			var most := 0.0
			var across := (steps[i + 1] - at).normalized().orthogonal()
			for sgn: float in [-1.0, 1.0]:
				for far: float in [8.0, 16.0, 24.0, 32.0]:
					var a := at + across * sgn * far
					var b := at + across * sgn * (far + 8.0)
					var rise := ds.design_height(b.x, b.y) - ds.design_height(a.x, a.y)
					most = maxf(most, rise)
			if most > 0.0:
				steep.append([most, steps.slice(i - 30, i + 31)])
	steep.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	# From the steepest on, until one has rock beside it: how the country lies, and so where its rock is, changes with its number. On none
	# that is looked at may rock lie in the road.
	var seen := PackedVector2Array()
	var on_road := 0
	var aside := 0
	var met := 0
	var met_aside := 0
	for rec: Array in steep:
		if seen.size() >= STRETCHES or (aside > 0 and met_aside > 0):
			break
		var mid := (rec[1] as PackedVector2Array)[30]
		var new := true
		for q in seen:
			new = new and q.distance_to(mid) > 100.0
		if not new:
			continue
		seen.append(mid)
		line = rec[1]
		best = rec[0]
		var got := await _by_road(hero, line)
		print("the road at %s, the side beside it rises %.1f m in eight: rock on it %d, beside it %d" % [mid, best, got[0], got[1]])
		on_road += got[0]
		aside = got[1]
		met += got[2]
		met_aside = got[3]
	var went := 0.0
	hero.sprint = false
	for _i in 60 * 40:
		var h := Vector2(hero.global_position.x, hero.global_position.z)
		var near := 0
		for i in line.size():
			if line[i].distance_squared_to(h) < line[near].distance_squared_to(h):
				near = i
		went = maxf(went, float(near))
		if near >= 56:
			break
		var d := (line[mini(near + 3, 60)] - h).normalized()
		hero.move_dir = Vector3(d.x, 0.0, d.y)
		await physics_frame
	hero.move_dir = Vector3.ZERO
	_ok(on_road == 0 and met == 0 and aside > 0, "RW9 %d stretches of 60 m of road under the steepest sides: %d places of them in rock, a cart's box meets rock %d times; planted, aside of the last: %d places, %d times" % [seen.size(), on_road, met, aside, met_aside])
	_ok(went >= 56.0, "RW9 a man on foot came %.0f of 56 m along it" % went)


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
	var great := 0                                # the small ones have no body: a foot goes over them
	for s: Vector3 in spots_:
		if s.z < 0.6:
			continue
		great += 1
		for q in 2:
			var x := s.x + 6.0 * float(q)
			var hit := _ray(Vector3(x, w.ground_y_at(x, s.y) + 3.0, s.y), Vector3(x, w.ground_y_at(x, s.y) + 0.02, s.y))
			if not hit.is_empty():
				lies += int(q == 0)
				lies_off += int(q == 1)
	_ok(spots_.size() > 40 and great >= 5 and lies >= great - great / 10 and lies_off < great / 2 and w.region.rock_spots(Rect2(1.0e6, 0, 10, 10)).is_empty(), "RW7 %d loose stones told of, %d a stride broad, at %d of these something stands over the ground; planted, six metres aside: %d" % [spots_.size(), great, lies, lies_off])

	var t := HorseTerrain.new(w)
	var horse := HorseBody.new()
	horse.setup("bramble", t, false)
	var herd := WildlifeHerds.new()
	herd.world = w
	var no := [0, 0]
	var beasts := [0, 0]
	var walk := [0, 0]
	var folk := [0, 0]
	var kept := {}
	for round_ in 2:
		if round_ == 1:                               # planted: nobody is told
			for pg: RegionPager.Page in w.region.pages.values():
				for b: RegionPager.Block in pg.blocks:
					kept[b] = b.rock_cover
					b.rock_cover = PackedByteArray()
		for s: Array in spots:
			var at: Vector2 = s[0]
			var d: Vector2 = s[1]
			var p := at
			for _i in 30:                             # a horse walked on by quarter metres: where, but for the cover, she would go in
				var here := Vector3(p.x, w.ground_y_at(p.x, p.y), p.y)
				if _over(p.x + d.x * 1.6, p.y + d.y * 1.6) > 0.6 and _over(p.x, p.y) == 0.0:
					no[round_] += int(horse._blocked_along(Vector3(d.x, 0.0, d.y), 1.0, here) == &"")
				p += d * 0.25
			var way := WalkRound.new()
			var f := at
			for _i in 160:
				var to := f + d * 0.1
				var q := way.next(Vector3(f.x, 0.0, f.y), Vector3(to.x, 0.0, to.y), 0.05, Vector3(at.x + d.x * 14.0, 0.0, at.y + d.y * 14.0))
				f = Vector2(q.x, q.z)
				if _over(f.x, f.y) > 0.6:
					folk[round_] += 1
					break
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
	_ok(no[0] == 0 and no[1] > 5, "RW4 before %d walls a horse would go on into the rock at %d places; planted, without its cover: %d" % [spots.size(), no[0], no[1]])
	_ok(beasts[0] == 0 and beasts[1] > 5, "RW5 %d of %d beasts ran into the rock; planted, without its cover: %d" % [beasts[0], spots.size(), beasts[1]])
	_ok(folk[0] == 0 and folk[1] > 5, "RW8 %d of %d walkers went into the rock; planted, without its cover: %d" % [folk[0], spots.size(), folk[1]])
	herd.streamed = true
	herd._area = w.world_bounds
	var put := 0
	for s: Vector3 in spots_:
		if put < 20 and w.rock_at(s.x, s.y):
			var a := WildlifeHerds.Animal.new()
			a.species = "deer"
			a.pos = Vector2(s.x, s.y)
			herd.animals.append(a)
			put += 1
	for s: Array in some:
		var a := WildlifeHerds.Animal.new()
		a.species = "deer"
		var t2: Vector3 = s[2]
		a.pos = Vector2(t2.x, t2.z)
		herd.animals.append(a)
	var before := herd.animals.size()
	var inside := herd.animals.filter(func(a: WildlifeHerds.Animal) -> bool: return w.rock_at(a.pos.x, a.pos.y)).size()
	w.region.rock_shown.connect(herd._rock_came)
	for b: RegionPager.Block in kept:
		w.region.rock_shown.emit(b.rect)
	w.region.rock_shown.disconnect(herd._rock_came)
	var still := herd.animals.filter(func(a: WildlifeHerds.Animal) -> bool: return w.rock_at(a.pos.x, a.pos.y)).size()
	_ok(inside > 20 and still == 0 and herd.animals.size() > 0, "RW10 of %d beasts that grazed where rock came in %d are left in it, %d stand beside it; before: %d" % [before, still, herd.animals.size(), inside])
	herd.free()
	horse.free()
	await _roads(hero)
	await Lib.close(self, lv)
	print("test_rock_bars: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)
