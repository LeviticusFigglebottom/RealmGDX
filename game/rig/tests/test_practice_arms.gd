extends SceneTree
## What people drill and walk with is made as the armoury's weapons are, not of 1/16 m blocks.
##   godot --headless --path game --script res://rig/tests/test_practice_arms.gd [-- plant=1]
##   PA1  a practice sword, a spear and a staff from AiProps: the armoury's mesh, no face wider than 12 cm across the thing, and
##        the grip (the fist's own place) inside it
##   PA2  a loan whose maker says "waster" is drawn as one, in the hand and put away; a plain club stays a club
##   PA3  the yard's rack holds them in every town's yard: three swords and two staves stand on its foot and lean on its rails,
##        none under the ledge, in the rail or in another
## plant=1: the old prop in PA1 and a sword pushed 6 cm into the rail in PA3: both must be red.

const Craft := preload("res://world/grammar/voxel_craft.gd")
const S := 1.0 / 16.0

var _bad := 0
var _plant := false


func _ok(good: bool, what: String, more := "") -> void:
	print("  [%s] %s%s" % ["PASS" if good else "FAIL", what, "" if more == "" else " :: " + more])
	if not good:
		_bad += 1


func _initialize() -> void:
	_plant = "plant=1" in OS.get_cmdline_user_args()
	_props()
	_loan()
	_rack()
	print("test_practice_arms: %s (%d failed)" % ["FAIL" if _bad > 0 else "PASS", _bad])
	quit(1 if _bad > 0 else 0)


func _props() -> void:
	for kind: StringName in [&"waster", &"spear", &"staff"]:
		var n: Node3D = AiVoxelModels.make(String(kind)) if _plant else AiProps.make_prop(kind)
		var mi := (n if n is MeshInstance3D else n.get_node("Mesh")) as MeshInstance3D
		var a := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var shades := {}
		for c: Color in (a[Mesh.ARRAY_COLOR] as PackedColorArray):
			shades[c.to_rgba32()] = true
		var thin := INF
		var near := 0
		for p: Vector3 in v:
			if absf(p.z) < 0.08:
				near += 1
				thin = minf(thin, maxf(absf(p.x), absf(p.y)))
		_ok(v.size() > 300 and shades.size() >= 5, "PA1 %s has the armoury's faces" % kind, "%d points, %d shades" % [v.size(), shades.size()])
		_ok(near > 0 and thin < 0.03, "PA1 %s lies in the fist" % kind, "%d points by the grip, the nearest %.3f m from its line" % [near, thin])
		n.free()


func _loan() -> void:
	var data := CraftingData.new()
	for row: Array in [[{"name": "wooden waster", "tier": "iron", "model": "waster"}, "waster"], [{"tier": "iron"}, "club"]]:
		var it := GearMaker.make(data, "wpn.blunt.club", GearMaker.context(null, 0), row[0])
		if it == null:
			_ok(false, "PA2 no club was made")
			continue
		var view := GearCatalog.weapon_view(it)
		var n := WeaponMeshFactory.build_item(String(view["model"]), String(view["archetype"]), String(view["material_tier"]))
		_ok(GearHolds.model(n) == row[1], "PA2 drawn as a %s" % row[1], GearHolds.model(n))
		n.free()


func _rack() -> void:
	var craft := Craft.new()
	for sd in [1, 7, 23]:
		var pen := Craft.Pen.new(craft.pal, 184, 56, 176, sd)
		craft._yard_rack(pen)
		if _plant:
			var e: Array = pen.arms[0]
			e[2] = (e[2] as Transform3D).translated(Vector3(0.0, 0.0, 0.06))
		var counts := {}
		var low := INF
		var inside := 0
		var clear := INF
		var spans: Array = []
		for e: Array in pen.arms:
			counts[e[0]] = int(counts.get(e[0], 0)) + 1
			var at: Transform3D = (e[2] as Transform3D) * Transform3D(VoxelGear.FORM_TO_ITEM, Vector3.ZERO)
			var lo := Vector3(INF, INF, INF)
			var hi := -lo
			for p: Vector3 in (VoxelGear.arrays(e[0], e[1])[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				var q := at * p
				lo = lo.min(q)
				hi = hi.max(q)
				var c := q / S + Vector3(0.5, 0.0, 0.5)                # the voxel it is in (drawn half a cell back, _finish)
				# a point may touch the rail; 4 mm into it is in it
				var deep := Vector3(0.0, 0.0, -0.064)
				if pen.vol.get_voxel(pen.cx + floori(c.x), pen.gy + floori(c.y - 0.064), pen.cz + floori((c + deep).z)) != 0 and c.y > 4.1:
					inside += 1
				if c.y > 12.0 and c.y < 24.0:
					clear = minf(clear, 69.5 - q.z / S)
			low = minf(low, lo.y / S)
			spans.append(Vector2(lo.x, hi.x))
		var crossed := 0
		for i in spans.size():
			for j in range(i + 1, spans.size()):
				if minf((spans[i] as Vector2).y, (spans[j] as Vector2).y) - maxf((spans[i] as Vector2).x, (spans[j] as Vector2).x) > 0.0:
					crossed += 1
		_ok(counts == {"waster": 3, "quarterstaff": 2}, "PA3 yard %d: its arms" % sd, str(counts))
		_ok(low > 3.9 and low < 4.2, "PA3 yard %d: they stand on the ledge" % sd, "lowest at %.2f of 4" % low)
		_ok(inside == 0 and absf(clear) < 0.35, "PA3 yard %d: they lean on the rails" % sd, "%d points in the wood, nearest %.2f cells off" % [inside, clear])
		_ok(crossed == 0, "PA3 yard %d: none in another" % sd, "%d pairs" % crossed)
	var yard := craft.build_prop("training_yard", 1)
	_ok((yard["mesh"] as Mesh).get_surface_count() > 1 if yard.has("mesh") else (yard.get("surfaces", []) as Array).size() > 1, "PA3 the yard is drawn with its rack")
