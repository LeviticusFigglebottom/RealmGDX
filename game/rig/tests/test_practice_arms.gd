extends SceneTree
## What people drill and walk with is made as the armoury's weapons are, not of 1/16 m blocks.
##   godot --headless --path game --script res://rig/tests/test_practice_arms.gd [-- plant=1]
##   PA1  a practice sword, a spear, a staff, a poker, a broom and a ladle from AiProps: the armoury's mesh, no face wider than 12 cm across the thing, and
##        the grip (the fist's own place) inside it
##   PA2  a loan whose maker says "waster" is drawn as one, in the hand and put away; a plain club stays a club
##   PA3  the yard's rack holds them in every town's yard: three swords and two staves stand on its foot and lean on its rails,
##        none under the ledge, in the rail or in another
##   PA4  so do the racks of watchtower, gaol, barracks, manor, motte, keep, hillfort and of a watchman's house (RackArms): each
##        thing touches what it leans on, none goes into wood, wall or floor, none through another, and the building draws them
##   PA5  a pail, a lantern and a basket hang from the fist by their handles, and a sack is one
## plant=1: the old prop in PA1 and arms pushed 6 cm toward what they lean on in PA3 and PA4: all must be red.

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
	_buildings()
	print("test_practice_arms: %s (%d failed)" % ["FAIL" if _bad > 0 else "PASS", _bad])
	quit(1 if _bad > 0 else 0)


func _props() -> void:
	for kind: StringName in [&"waster", &"spear", &"staff", &"poker", &"broom", &"ladle"]:
		var n: Node3D = AiVoxelModels.make(String(kind)) if _plant else AiProps.make_prop(kind)
		var mi := (n if n is MeshInstance3D else n.get_node("Mesh")) as MeshInstance3D
		var a := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var shades := {}
		for c: Color in (a[Mesh.ARRAY_COLOR] as PackedColorArray):
			shades[c.to_rgba32()] = true
		var thin := INF
		var near := 0
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var lies := mi.transform if mi != n else Transform3D(VoxelGear.FORM_TO_ITEM, Vector3.ZERO)      # the thing runs along the holder's y, the fist at 0
		for i in range(0, ix.size(), 3):
			for k in 3:
				var p0 := lies * v[ix[i + k]]
				var p1 := lies * v[ix[i + (k + 1) % 3]]
				if minf(p0.y, p1.y) < 0.04 and maxf(p0.y, p1.y) > -0.04 and absf(p0.y - p1.y) > 0.001:
					near += 1
					var q := p0.lerp(p1, clampf(-p0.y / (p1.y - p0.y), 0.0, 1.0))
					thin = minf(thin, maxf(absf(q.x), absf(q.z)))
		_ok(v.size() > 300 and shades.size() >= 5, "PA1 %s has the armoury's faces" % kind, "%d points, %d shades" % [v.size(), shades.size()])
		_ok(near > 0 and thin < 0.03, "PA1 %s lies in the fist" % kind, "%d points by the grip, the nearest %.3f m from its line" % [near, thin])
		n.free()
	for kind: StringName in [&"pail", &"lantern", &"basket", &"sack"]:
		var n: Node3D = AiVoxelModels.make(String(kind)) if _plant else AiProps.make_prop(kind)
		var mi := n as MeshInstance3D if n is MeshInstance3D else n.find_child("Mesh", true, false) as MeshInstance3D
		var a := mi.mesh.surface_get_arrays(0)
		var shades := {}
		for c: Color in (a[Mesh.ARRAY_COLOR] as PackedColorArray):
			shades[c.to_rgba32()] = true
		var to := Transform3D.IDENTITY                 # (nothing is in the tree yet: by hand)
		var up: Node3D = mi
		while up != n:
			to = up.transform * to
			up = up.get_parent() as Node3D
		var box := to * mi.mesh.get_aabb()
		var fist := INF
		for p: Vector3 in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			fist = minf(fist, (to * p).length())
		_ok(shades.size() >= 9, "PA5 %s has the armoury's faces" % kind, "%d shades" % shades.size())
		if kind != &"sack":
			_ok(fist < 0.05 and box.end.y < 0.05 and box.position.y < -0.3, "PA5 %s hangs by its handle" % kind, "the nearest %.3f m from the fist, from %.2f to %.2f m" % [fist, box.position.y, box.end.y])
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
		var counts := {}
		for e: Array in pen.arms:
			counts[e[0]] = int(counts.get(e[0], 0)) + 1
		var j := _judge(pen.arms, pen.vol)
		var low := float(j["low"]) - pen.gy
		_ok(counts == {"waster": 3, "quarterstaff": 2}, "PA3 yard %d: its arms" % sd, str(counts))
		_ok(absf(low - 4.0) < 0.2, "PA3 yard %d: they stand on the ledge" % sd, "lowest at %.2f of 4" % low)
		_told("PA3 yard %d" % sd, j)
	var yard := craft.build_prop("training_yard", 1)
	_ok((yard["mesh"] as Mesh).get_surface_count() > 1 if yard.has("mesh") else (yard.get("surfaces", []) as Array).size() > 1, "PA3 the yard is drawn with its rack")


func _told(who: String, j: Dictionary) -> void:
	_ok((j["inside"] as Array).is_empty(), who + ": nothing in the wood", str(j["inside"]))
	_ok((j["loose"] as Array).is_empty(), who + ": each touches what it leans on", str(j["loose"]))
	_ok((j["crossed"] as Array).is_empty(), who + ": none through another", str(j["crossed"]))


## Every point along the edges of each thing, in voxels of the volume it stands in. In the wood is deeper than a tenth of a voxel.
func _judge(rows: Array, vol: VoxelVolume) -> Dictionary:
	var out := {"low": INF, "inside": [], "loose": [], "crossed": []}
	var boxes: Array = []
	for row0: Array in rows:
		var row := row0.duplicate()
		var face := Vector3(row[8], row[9], row[10]).normalized()
		var foot := Vector3(row[2], row[3], row[4])
		var rest := Vector3(float(row[12]) + 0.5, 0.0, float(row[14]) + 0.5)
		var way := face if face.dot(rest - foot) > 0.0 and int(row[11]) != 2 else -face          # toward what it leans on (a shield's back)
		if _plant:
			for k in 3:
				row[2 + k] = float(row[2 + k]) + way[k]
				row[5 + k] = float(row[5 + k]) + way[k]
		var at := RackArms.place(row)
		var arr := VoxelGear.arrays(String(row[0]), String(row[1]))
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var inside := 0
		var where := Vector3.ZERO
		var touches := false
		var box := AABB(at * v[0] / S, Vector3.ZERO)
		for i in range(0, ix.size(), 3):                     # along every edge: a long blade has no corner where the rail is
			for k in 3:
				var a0 := at * v[ix[i + k]] / S
				var a1 := at * v[ix[i + (k + 1) % 3]] / S
				var n := maxi(1, ceili(a0.distance_to(a1) / 0.25))
				for s in n:
					var q := a0.lerp(a1, float(s) / n)
					box = box.expand(q)
					if _deep(vol, q):
						inside += 1
						where = q
					if floori(q.y) == int(row[13]) and _solid(vol, q + way * 0.4):
						touches = true
		out["low"] = minf(out["low"], box.position.y)
		if inside > 0:
			(out["inside"] as Array).append("%s %d at %s" % [row[0], inside, where.snappedf(0.1)])
		if not touches:
			(out["loose"] as Array).append(row[0])
		for b: Array in boxes:
			var both := (b[1] as AABB).intersection(box)
			if both.size.x > 0.1 and both.size.y > 0.1 and both.size.z > 0.1:
				(out["crossed"] as Array).append("%s and %s by %s" % [b[0], row[0], both.size.snappedf(0.1)])
		boxes.append([row[0], box])
	return out


func _solid(vol: VoxelVolume, q: Vector3) -> bool:
	return vol.get_voxel(floori(q.x), floori(q.y), floori(q.z)) != 0


func _deep(vol: VoxelVolume, q: Vector3) -> bool:
	if not _solid(vol, q):
		return false
	for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		if not _solid(vol, q + d * 0.1):
			return false
	return true


func _buildings() -> void:
	var craft := Craft.new()
	var guard := {"wealth": "common", "home": {"also": ["guard"], "household": 2}}
	for job: Array in [["watchtower", {}], ["gaol", {}], ["barracks", {}], ["fortified_manor", {}], ["motte_and_bailey", {}], ["stone_keep", {}],
			["hillfort", {}], ["cottage", guard]]:
		for sd: int in ([1, 2, 3] if job[0] in ["barracks", "cottage"] else [1]):
			var g := craft.grow_structure(job[0], sd, (job[1] as Dictionary).duplicate(true))
			var vol: VoxelVolume = g["vol"]
			var rows: Array = (g["meta"] as Dictionary).get("arms", [])
			var up: Array = rows.filter(func(r: Array) -> bool: return RackArms.stands(r, vol))
			var who := "PA4 %s %d" % [job[0], sd]
			_ok(up.size() >= 2, who + ": arms in its racks", "%d of %d" % [up.size(), rows.size()])
			_told(who, _judge(up, vol))
			var bare := {"vol": vol, "meta": (g["meta"] as Dictionary).duplicate()}
			(bare["meta"] as Dictionary).erase("arms")
			var with := _faces(craft.finish_structure(g))
			var without := _faces(craft.finish_structure(bare))
			_ok(with > without + 300 * up.size(), who + ": drawn with them", "%d more points" % (with - without))


func _faces(pf: Dictionary) -> int:
	var n := 0
	var m := pf.get("mesh") as ArrayMesh
	if m != null:
		for i in m.get_surface_count():
			n += m.surface_get_array_len(i)
	for s: Array in pf.get("surfaces", []):
		n += (s[0][Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	return n
