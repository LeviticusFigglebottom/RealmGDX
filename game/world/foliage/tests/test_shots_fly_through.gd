extends SceneTree
## What a shot flies through: the shrubs' boxes and the wide ones of fallen trunks and wild apples hang on bodies that bear the mark,
## all else on bodies that do not, in the valley and in the country round it. A shot that meets a fallen trunk or an apple meets wood
## one sees; and for all who ask layer 1 every plant stands as it stood.
## godot --headless --path game --script res://world/foliage/tests/test_shots_fly_through.gd

const Bank := VoxelOverworld.Bank

var _fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	_fails += 0 if good else 1
	print("%s %s" % ["ok  " if good else "FAIL", what])


## The kinds a box can belong to, "kind|which box": its three sides are one of theirs, all grown alike.
static func _kinds(size: Vector3, bank: RefCounted, names: Array) -> Array[String]:
	var out: Array[String] = []
	for v: String in names:
		var bl: Array = bank.call(&"boxes_for", v)
		for i in bl.size():
			var k := size / (bl[i][1] as Vector3)
			if absf(k.x - k.y) < 0.002 * k.x and absf(k.x - k.z) < 0.002 * k.x:
				out.append("%s|%d" % [v, i])
	return out


## Whether a shot should fly through this box: all of a shrub; of a fallen trunk and an apple the boxes a walker meets, not the wood
## after them; of any other tree its crown (`old`: which boxes, first and last).
static func _open(key: String, old: Dictionary) -> bool:
	var v := key.get_slice("|", 0)
	return v in ["hazel", "hawthorn", "holly", "briar", "oak_young", "thicket", "juniper_low", "gorse", "maquis", "bay_shrub", "creosote_bush", "thornbush", "witch_bramble"] or (old.has(v) and int(key.get_slice("|", 1)) >= (old[v] as Vector2i).x and int(key.get_slice("|", 1)) < (old[v] as Vector2i).y)


## Boxes on the wrong sort of body: [open ones that stop a shot, others that let it through, boxes with no kind, all told].
static func _wrong(bodies: Array, kind_of: Callable, marked: Callable, old: Dictionary) -> Array[int]:
	var n: Array[int] = [0, 0, 0, 0]
	for b: StaticBody3D in bodies:
		var passes: bool = marked.call(b)
		for o: int in b.get_shape_owners():
			n[3] += 1
			var ks: Array = kind_of.call(b.shape_owner_get_shape(o, 0))
			if ks.is_empty():
				n[2] += 1
			elif passes and not ks.any(func(v: String) -> bool: return _open(v, old)):
				n[1] += 1
			elif not passes and ks.all(func(v: String) -> bool: return _open(v, old)):
				n[0] += 1
	return n


## Level lines from eight sides against some boxes and the drawn plant: [lines that meet a box, of those the ones that meet nothing drawn].
static func _air(tm: TriangleMesh, bl: Array, heights: Array) -> Array[int]:
	var n: Array[int] = [0, 0]
	for h: float in heights:
		for a8 in 8:
			var way := Vector3(sin(a8 * TAU / 8.0), 0, cos(a8 * TAU / 8.0))
			for k in range(-60, 61):
				var from := way.cross(Vector3.UP) * (k * 0.04) - way * 6.0 + Vector3(0, h, 0)
				if bl.any(func(bx: Array) -> bool: return AABB((bx[0] as Vector3) - (bx[1] as Vector3) * 0.5, bx[1]).intersects_segment(from, from + way * 12.0) != null):
					n[0] += 1
					n[1] += 1 if tm.intersect_segment(from, from + way * 12.0).is_empty() else 0
	return n


## Whether drawn wood stands round `c`, within 1.8 times `half`, on at least three of four sides.
static func _round_wood(tm: TriangleMesh, c: Vector3, lie: Basis, half: float) -> bool:
	var n := 0
	for d: Vector3 in [lie.x, -lie.x, lie.z, -lie.z]:
		var a := tm.intersect_segment(c, c + d * half * 1.8)
		var b := tm.intersect_segment(c + d * half * 1.8, c)
		n += 1 if not (a.is_empty() and b.is_empty()) else 0
	return n >= 3


static func _aabb(bx: Array) -> AABB:
	return AABB((bx[0] as Vector3) - (bx[1] as Vector3) * 0.5, bx[1])


static func _mark(b: StaticBody3D) -> bool:
	return b.has_meta(Bank.SHOTS_PASS) and bool(b.get_meta(Bank.SHOTS_PASS))


func _run() -> void:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false, "seed": 1})
	var bank: RefCounted = vw.overworld.bank
	var names: Array = Bank.SOLID.duplicate()
	for v: Variant in (bank.get(&"region") as Object).get(&"boxes") if is_instance_valid(bank.get(&"region")) else {}:
		if not names.has(v):
			names.append(v)
	var old := {}
	for v: String in ["deadfall", "apple_wild"]:
		var bl: Array = bank.call(&"boxes_for", v)
		var arr: Array = bank.call(&"arrays_of", v + "@near")
		arr = arr if not arr.is_empty() else bank.call(&"arrays_of", v)
		var faces := PackedVector3Array()
		var at_v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i: int in arr[Mesh.ARRAY_INDEX]:
			faces.append(at_v[i])
		var tm := TriangleMesh.new()
		tm.create_from_faces(faces)
		var wide := bl.filter(func(bx: Array) -> bool: return Bank.lets_through(bx))
		var wood := bl.filter(func(bx: Array) -> bool: return not Bank.lets_through(bx))
		old[v] = Vector2i(0, wide.size())
		print("     %s %s" % [v, bl])
		var hs := [0.1, 0.25, 0.4, 0.55, 0.7, 0.9] if v == "deadfall" else [0.55, 0.8, 1.05, 1.3, 1.55, 1.8]
		var was := _air(tm, wide, hs)
		var now := _air(tm, wood, hs)
		wood = wood.filter(func(bx: Array) -> bool: return bx.size() < 4)       # the boughs' own boxes are judged below
		var inside := wood.all(func(a: Array) -> bool: return wide.any(func(b: Array) -> bool: return _aabb(b).grow(0.001).encloses(_aabb(a))))
		_ok(now[0] > 0 and now[1] * 4 < now[0] and was[1] * 4 > was[0] and inside,
			"%s: %d of %d lines its wood stops meet nothing drawn (%d of %d with the box a walker meets); its %d boxes of wood lie inside that one: %s" % [v, now[1], now[0], was[1], was[0], wood.size(), inside])
	# Every other tree: the post and the wood over it stop a shot, the crown does not.
	var crowns := 0
	var bare: Array[String] = []
	var slack: Array[String] = []
	var most := 0
	var beside := 0
	var shifted := 0                       # the planted fault: every box half a metre to one side
	for v: String in names:
		if not bank.call(&"is_tree", v) or old.has(v) or v in Bank.SHOTS_FLY_THROUGH:
			continue
		var bl: Array = bank.call(&"boxes_for", v)
		var plain := bl.filter(func(bx: Array) -> bool: return not Bank.only_shots(bx)).size()
		var posts := bl.filter(func(bx: Array) -> bool: return not Bank.only_shots(bx) and not Bank.lets_through(bx)).size()
		old[v] = Vector2i(posts, plain)
		most = maxi(most, bl.size() - plain)
		for i in range(posts, plain):
			crowns += 1
		for i in posts:
			if (bl[i][0] as Vector3).y - (bl[i][1] as Vector3).y * 0.5 > 0.1:
				bare.append("%s stops a shot at a box of its crown" % v)
		if plain > posts and bl.size() == plain:
			bare.append("%s has no wood over its post" % v)
		# Its wood is where wood is drawn: from the middle of each box a line across meets the plant within the box.
		var arr: Array = bank.call(&"arrays_of", v)
		var faces := PackedVector3Array()
		var at_v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var kinds: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var ii: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for t in range(0, ii.size(), 3):
			if kinds[ii[t]].y > 1.5:
				faces.append_array([at_v[ii[t]], at_v[ii[t + 1]], at_v[ii[t + 2]]])
		var tm := TriangleMesh.new()
		if faces.is_empty() or not tm.create_from_faces(faces):
			continue
		for i in range(plain, bl.size()):
			var c: Vector3 = bl[i][0]
			var lie := Bank.lie_of(bl[i])
			var half := (bl[i][1] as Vector3).x * 0.5
			if not _round_wood(tm, c, lie, half):
				slack.append("%s box %d" % [v, i])
			beside += 1
			shifted += 0 if _round_wood(tm, c + lie.x * maxf(half * 4.0, 0.5), lie, half) else 1
		if v in ["oak_a", "beech", "pine_a", "birch_a", "willow"]:
			print("     %s: %d posts, %d crown boxes, %d of wood" % [v, posts, plain - posts, bl.size() - plain])
	_ok(crowns > 20 and bare.is_empty(), "a shot flies through every tree's crown (%d boxes) and meets the wood in it; %s" % [crowns, bare])
	_ok(slack.is_empty() and shifted * 10 > beside * 7, "each of %d boxes of that wood lies round drawn wood (at most %d a tree; moved aside %d do not); off: %s" % [beside, most, shifted, slack.slice(0, 12)])
	var valley: Array = vw.overworld.get_node(^"FloraCollision").get_children()
	print("     boxes for shots alone in the valley: %d" % vw.overworld.get_node(^"FloraWood").get_children().reduce(func(n: int, b: StaticBody3D) -> int: return n + b.get_shape_owners().size(), 0))
	print("     what they cost while the valley loads: %.0f ms of the %.0f ms all plants' boxes take" % [_again(vw.overworld, ^"FloraWood"), float(LoadTrace.spans.get("flora.collision", 0.0))])
	var plants := 0
	for b: StaticBody3D in valley:
		plants += b.get_shape_owners().size()
	valley += vw.overworld.get_node(^"FloraWood").get_children()
	var by_size := func(s: Shape3D) -> Array: return _kinds(Bank.size_of(s), bank, names)
	var w := _wrong(valley, by_size, _mark, old)
	_ok(w[0] == 0 and w[1] == 0 and w[2] == 0 and plants > 100 and plants == int(vw.overworld.stats["flora_col_boxes"]),
		"the valley: %d boxes, %d shrubs that stop a shot, %d others that let it through, %d of no kind" % [w[3], w[0], w[1], w[2]])

	# The country: its pager names every shape by its kind.
	var rg := vw.region
	var at := Vector3(200.0, 10.0, 200.0)
	rg.focus_fn = func() -> Array[Vector3]: return [at] as Array[Vector3]
	var country: Array = []
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 240000:
		await process_frame
		country = []
		for b: Node in rg.get_children():
			if b is StaticBody3D and String(b.name).contains("Flora_") and (b as StaticBody3D).get_shape_owners().size() > 0:
				country.append(b)
		if country.filter(_mark).size() >= 20 and country.size() >= 200:
			break
	var name_of := {}
	for key: String in rg._shapes:
		name_of[rg._shapes[key]] = key
	var by_name := func(s: Shape3D) -> Array: return [name_of[s]] if name_of.has(s) else []
	var bushes := country.filter(_mark)
	w = _wrong(country, by_name, _mark, old)
	_ok(bushes.size() >= 20 and w[0] == 0 and w[1] == 0 and w[2] == 0,
		"the country: %d bodies, %d of shrubs, %d boxes, %d shrubs that stop a shot, %d others that let it through, %d of no kind" % [country.size(), bushes.size(), w[3], w[0], w[1], w[2]])
	# The planted faults: no body marked, and every body marked.
	var none := _wrong(country, by_name, func(_b: StaticBody3D) -> bool: return false, old)
	var all := _wrong(country, by_name, func(_b: StaticBody3D) -> bool: return true, old)
	_ok(none[0] > 0 and all[1] > 0, "the check sees shrubs without the mark (%d) and trunks with it (%d)" % [none[0], all[1]])

	# Every bush of the lands is on the list: low juniper was not, and stopped arrows across the slopes when it came to grow there.
	var lands: Dictionary = ThemeData.load_json("lands/biome_flora.json")
	var missed: Array[String] = []
	var bushes_n := 0
	for kind: String in (lands["variants"] as Dictionary):
		var spec: Dictionary = lands["variants"][kind]
		if bool(spec.get("solid", false)) and not bool(spec.get("tree", false)) and String(spec["form"]) in ["mound", "tangle", "thicket"]:
			bushes_n += 1
			if not kind in Bank.SHOTS_FLY_THROUGH:
				missed.append(kind)
	_ok(bushes_n >= 10 and missed.is_empty(), "each of the lands' %d bushes lets a shot through: %s" % [bushes_n, missed])

	# For walkers, riders and the lens a shrub is as solid as it was.
	await physics_frame
	await physics_frame
	var space := vw.get_world_3d().direct_space_state
	var met := 0
	var asked := 0
	for b: StaticBody3D in bushes.slice(0, 40):
		var o: int = b.get_shape_owners()[0]
		var q := PhysicsPointQueryParameters3D.new()
		q.position = b.global_transform * b.shape_owner_get_transform(o).origin
		q.collision_mask = 1
		asked += 1
		if space.intersect_point(q, 8).any(func(h: Dictionary) -> bool: return h["collider"] == b):
			met += 1
	_ok(asked > 0 and met == asked, "layer 1 still meets the shrubs: %d of %d" % [met, asked])
	vw.free()
	print("SHOTS FLY THROUGH %s, %d fails" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)


## Lays every box under `at` a second time, as loading does, and takes the copies away again. In milliseconds.
func _again(world: Node3D, at: NodePath) -> float:
	var t := Time.get_ticks_usec()
	var root := Node3D.new()
	world.add_child(root)
	for b: StaticBody3D in world.get_node(at).get_children():
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		root.add_child(body)
		for o in b.get_shape_owners():
			var n := body.create_shape_owner(body)
			body.shape_owner_add_shape(n, b.shape_owner_get_shape(o, 0))
			body.shape_owner_set_transform(n, b.shape_owner_get_transform(o))
	var ms := float(Time.get_ticks_usec() - t) / 1000.0
	root.free()
	return ms
