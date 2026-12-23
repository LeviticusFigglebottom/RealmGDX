extends SceneTree
## Do level shots die on something a player sees? For every plant and rock with boxes that stop a shot (a crown and a shrub
## let it through, their wood does not): parallel level rays at
## 0.9 to 1.5 m and, for trees, up in the crown, from eight sides, 5 cm apart, through its boxes and through its drawn triangles.
##   nothing   of the rays its boxes stop, the share that meets no drawn triangle at all (a shot dies in thin air)
##   early     how far before the first drawn triangle the box stops the rest: middle and worst tenth, m
## and how many of each stand within 60 m of the yard, the crag and the wolves. A measurement, not a check.
## Run: godot --headless --path game --script res://combat/tests/measure_flora_shots.gd

const Bank := preload("res://world/foliage/voxel_flora_bank.gd")
const HEIGHTS: Array[float] = [0.9, 1.1, 1.3, 1.5]
const CROWN: Array[float] = [3.0, 4.0, 5.0, 6.0]


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var lv := (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.enable_autosave = false
	root.add_child(lv)
	for _i in 30:
		await process_frame
	var bank: Bank = lv.world.overworld.bank
	var names := bank.boxes.keys()
	if is_instance_valid(bank.region):
		for v: String in (bank.region.get(&"boxes") as Dictionary):
			if not names.has(v):
				names.append(v)
	var by_size := {}                    # box size (cm) -> plant: which plant a shape in the world belongs to
	for v: String in names:
		for bx: Array in bank.boxes_for(v):
			var z: Vector3 = bx[1]
			by_size["%d|%d" % [roundi(z.x / z.y * 2000.0), roundi(z.z / z.y * 2000.0)]] = v
	var ce := lv.combat_encounters
	var spots := {"yard": ce.get_target_status("dummy_timber")["pos"], "crag": ce.get_target_status("bandit_skirmisher")["pos"], "wolves": ce.get_target_status("wolf_stalker")["pos"]}
	var near := {}
	for body: Node in lv.world.find_children("Flora_*", "StaticBody3D", true, false):
		var b := body as StaticBody3D
		var seen := {}
		for o: int in b.get_shape_owners():
			var sh := b.shape_owner_get_shape(o, 0) as BoxShape3D
			var at: Vector3 = b.global_transform * b.shape_owner_get_transform(o).origin
			var v := String(by_size.get("%d|%d" % [roundi(sh.size.x / sh.size.y * 2000.0), roundi(sh.size.z / sh.size.y * 2000.0)], "?"))
			var spot_id := "%s|%d|%d" % [v, roundi(at.x * 2.0), roundi(at.z * 2.0)]
			if seen.has(spot_id):
				continue
			seen[spot_id] = true
			for s: String in spots:
				if Vector2(at.x - (spots[s] as Vector3).x, at.z - (spots[s] as Vector3).z).length() < 60.0:
					var k := "%s|%s" % [v, s]
					near[k] = int(near.get(k, 0)) + 1
	var rows: Array = []
	for v: String in names:
		var arr := bank.arrays_of(v + "@near")
		if arr.is_empty():
			arr = bank.arrays_of(v)
		var bl := bank.boxes_for(v).filter(func(bx: Array) -> bool: return not Bank.lets_through(bx))
		if arr.is_empty() or bl.is_empty():
			continue
		var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ii: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var faces := PackedVector3Array()
		faces.resize(ii.size())
		for i in ii.size():
			faces[i] = vv[ii[i]]
		var tm := TriangleMesh.new()
		if not tm.create_from_faces(faces):
			continue
		var sc := Bank.TREE_SCALE if bank.is_tree(v) else 1.0
		var stopped := 0
		var air := 0
		var early: Array[float] = []
		for h: float in HEIGHTS + (CROWN if bank.is_tree(v) else ([] as Array[float])):
			for a8 in 8:
				var way := Vector3(sin(a8 * TAU / 8.0), 0, cos(a8 * TAU / 8.0))
				var side := way.cross(Vector3.UP)
				for k in range(-60, 61):
					var from := side * (k * 0.05 / sc) - way * 6.0 + Vector3(0, h / sc, 0)
					var first := INF
					for bx: Array in bl:
						var lie := Transform3D(Bank.lie_of(bx), bx[0]).affine_inverse()
						var a := lie * from
						var hit: Variant = AABB((bx[1] as Vector3) * -0.5, bx[1]).intersects_segment(a, lie * (from + way * 12.0))
						if hit != null:
							first = minf(first, (hit as Vector3).distance_to(a))
					if first == INF:
						continue
					stopped += 1
					var t := tm.intersect_segment(from, from + way * 12.0)
					if t.is_empty():
						air += 1
					else:
						early.append(((t["position"] as Vector3).distance_to(from) - first) * sc)
		if stopped == 0:
			continue
		early.sort()
		var n := [0, 0, 0]
		for q in 3:
			n[q] = int(near.get("%s|%s" % [v, ["yard", "crag", "wolves"][q]], 0))
		rows.append([float(air) / stopped, v, bank.is_tree(v), stopped, early[early.size() / 2] if not early.is_empty() else INF,
			early[int(early.size() * 0.9)] if not early.is_empty() else INF, n])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("plant | tree | nothing | early middle | early worst tenth | rays | near yard crag wolves")
	for r: Array in rows:
		print("%-22s %-5s %3d %%  %.2f m  %.2f m  %5d  %s" % [r[1], r[2], roundi(float(r[0]) * 100.0), r[4], r[5], r[3], r[6]])
	print("unnamed shapes near: ", near.keys().filter(func(k: String) -> bool: return k.begins_with("?")).map(func(k: String) -> String: return "%s %d" % [k, near[k]]))
	root.remove_child(lv)
	lv.free()
	quit(0)
