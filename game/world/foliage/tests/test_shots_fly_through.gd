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


## Whether a shot should fly through this box: all of a shrub; of a fallen trunk and an apple the boxes a walker meets (`old`: how
## many), not the wood after them.
static func _open(key: String, old: Dictionary) -> bool:
	var v := key.get_slice("|", 0)
	return v in ["hazel", "hawthorn", "holly", "briar", "oak_young", "thicket"] or (old.has(v) and int(key.get_slice("|", 1)) < int(old[v]))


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
		old[v] = wide.size()
		print("     %s %s" % [v, bl])
		var hs := [0.1, 0.25, 0.4, 0.55, 0.7, 0.9] if v == "deadfall" else [0.55, 0.8, 1.05, 1.3, 1.55, 1.8]
		var was := _air(tm, wide, hs)
		var now := _air(tm, wood, hs)
		var inside := wood.all(func(a: Array) -> bool: return wide.any(func(b: Array) -> bool: return _aabb(b).grow(0.001).encloses(_aabb(a))))
		_ok(now[0] > 0 and now[1] * 4 < now[0] and was[1] * 4 > was[0] and inside,
			"%s: %d of %d lines its wood stops meet nothing drawn (%d of %d with the box a walker meets); its %d boxes of wood lie inside that one: %s" % [v, now[1], now[0], was[1], was[0], wood.size(), inside])
	var valley: Array = vw.overworld.get_node(^"FloraCollision").get_children()
	var plants := 0
	for b: StaticBody3D in valley:
		plants += b.get_shape_owners().size()
	valley += vw.overworld.get_node(^"FloraWood").get_children()
	var by_size := func(s: BoxShape3D) -> Array: return _kinds(s.size, bank, names)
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
	var by_name := func(s: BoxShape3D) -> Array: return [name_of[s]] if name_of.has(s) else []
	var bushes := country.filter(_mark)
	w = _wrong(country, by_name, _mark, old)
	_ok(bushes.size() >= 20 and w[0] == 0 and w[1] == 0 and w[2] == 0,
		"the country: %d bodies, %d of shrubs, %d boxes, %d shrubs that stop a shot, %d others that let it through, %d of no kind" % [country.size(), bushes.size(), w[3], w[0], w[1], w[2]])
	# The planted faults: no body marked, and every body marked.
	var none := _wrong(country, by_name, func(_b: StaticBody3D) -> bool: return false, old)
	var all := _wrong(country, by_name, func(_b: StaticBody3D) -> bool: return true, old)
	_ok(none[0] > 0 and all[1] > 0, "the check sees shrubs without the mark (%d) and trunks with it (%d)" % [none[0], all[1]])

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
