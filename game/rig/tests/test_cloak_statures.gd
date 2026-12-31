extends "res://rig/tests/test_cloak_falls.gd"
## A cloak hangs on everybody as it hangs on a grown man of middle height. The room it makes for gown, thigh and calf was measured on
## him and asked for on a child as well: its cloak stood off from the shoulders by a third of the child's height and hung down
## from there, kinked as if blown and frozen.
##   CS1  standing: how far it is carried out at the hips and at the hem, and the kink between, for each voxel of his height: within
##        FROM_GROWN of the grown man's; walking likewise
##   CS2  ... and it is not short of the legs under it (the heel and calf as drawn)
##   CS3  planted: the grown man's measures for all (VoxelRig.cloak_one_size), and CS1 is red for the children
##   CS4  the three links of its chain never bend sharply: between two neighbours no more than BEND, standing, walking, running, getting
##        off and stopping, sitting, on every stature      (planted: VoxelRig.cloak_shelf, one link out at the hips and the rest plumb)
##   CS5  nothing that is drawn under it, legs, skirts, what hangs there, comes through it, standing or walking (by its corners, half
##        way out to the cloak's sides)                       (planted: VoxelRig.cloak_bare, no room for the legs)
##   CS6  a shield and a bow on his back hold the cloak there; below them it goes out for a boot as anybody's does, standing and walking
##                                                           (planted: VoxelRig.cloak_strapped, held down to its hem)
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_cloak_statures.gd

const FROM_GROWN := 0.035           # of his height
const BEND := 21.0                  # degrees
const FOLK := {
	"grown": {"sex": "m", "person_seed": 77}, "woman": {"sex": "f", "person_seed": 78},
	"boy": {"sex": "m", "person_seed": 41, "age_band": "child"}, "girl": {"sex": "f", "person_seed": 42, "age_band": "child"},
	"girl2": {"sex": "f", "person_seed": 7, "age_band": "child"}, "dress": {"garb": "dress"}, "robe": {"garb": "robe"}, "old": {"sex": "m", "person_seed": 12, "age_band": "elder"},
}


func _run() -> void:
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	var seen := {}
	var planted := {}
	var deep := {}
	var through := {}
	var gowned := {}
	for who: String in FOLK:
		var a := await _one(FOLK[who])
		_ok("CS0", a.rig._full and a.rig._sway.has(VoxelRig.CLOAK_LOW), "%s: a near body, and a cloak on it (%.0f voxels tall)" % [who, _tall(a)])
		if not a.rig._full or not a.rig._sway.has(VoxelRig.CLOAK_LOW):
			continue
		_said.clear()
		_through.clear()
		seen[who] = _hangs(a)
		deep[who] = _said.duplicate()
		through[who] = _through.duplicate()
		gowned[who] = a.rig.long_skirt
		VoxelRig.cloak_bare = true
		_through.clear()
		_hangs(a)
		VoxelRig.cloak_bare = false
		_ok("CS5", _through[1] > 0.0, "%s, walking, planted: %.2f voxels" % [who, _through[1]])
		VoxelRig.cloak_one_size = true
		planted[who] = _hangs(a)
		VoxelRig.cloak_one_size = false
		var bends := _bends(a)
		VoxelRig.cloak_shelf = true
		var shelf := _bends(a)
		VoxelRig.cloak_shelf = false
		for how: String in bends:
			_ok("CS4", bends[how][0] <= BEND, "%s, %s: %.1f degrees between two links at most, hanging at %s; planted %.1f" % [who, how, bends[how][0], bends[how][1], shelf[how][0]])
		_ok("CS4", shelf["walking"][0] > BEND, "%s, walking, planted: %.1f" % [who, shelf["walking"][0]])
		a.queue_free()
	for who: String in seen:
		for i in 2:
			var got: Vector3 = seen[who][i]
			var man: Vector3 = seen["grown"][i]
			_ok("CS1", _same(got, man), "%s, %s: out %.3f at the hips, %.3f at the hem, of his height (the grown man %.3f, %.3f); %s" % [who, ["standing", "walking"][i], got.x, got.y, man.x, man.y, "%s; the grown man: %s" % [deep[who][i], deep["grown"][i]]])
			_ok("CS5", through[who][i] <= 0.0, "%s%s, %s: the drawn legs and clothes come through the cloak by %.2f voxels" % [who, " (long skirt)" if gowned[who] else "", ["standing", "walking"][i], through[who][i]])
			_ok("CS2", got.z <= 0.0, "%s, %s: short of a leg by %.1f mm" % [who, ["standing", "walking"][i], got.z * 1000.0])
	var laden := Sheet.dressed(root, Sheet.PEOPLE["lent"].merged({worn = ["cloak"]}))
	await _near(laden)
	laden.rig.sync_skin(DT)
	for strapped: bool in [false, true]:
		VoxelRig.cloak_strapped = strapped
		_through.clear()
		_hangs(laden)
		var worst := maxf(_through[0], _through[1])
		_ok("CS6", laden.rig._pinned and (worst > 0.0 if strapped else worst <= 0.0), "a shield and a bow on his back%s: legs and clothes come through by %.2f voxels standing, %.2f walking" % [", planted" if strapped else "", _through[0], _through[1]])
	VoxelRig.cloak_strapped = false
	laden.queue_free()
	for who: String in ["boy", "girl", "girl2"]:
		if planted.has(who):
			_ok("CS3", not _same(planted[who][0], seen["grown"][0]) or not _same(planted[who][1], seen["grown"][1]), "%s planted: %s" % [who, planted[who]])
	print("CLOAK STATURES: %d of %d" % [_n - _bad, _n])
	quit(1 if _bad > 0 else 0)


func _same(got: Vector3, man: Vector3) -> bool:
	return got.x - man.x < FROM_GROWN and got.y - man.y < FROM_GROWN


func _tall(a: RigActor) -> float:
	return float((a.rig.desc.get("physique", {}) as Dictionary).get("h", 26.0))


func _one(recipe: Dictionary) -> RigActor:
	var desc := NpcAssembler.build_rig_desc(recipe.merged({"role": "commoner", "lineage_seed": 5}))
	if recipe.has("garb"):
		return await _stands(_garbed(recipe.garb))
	var kit := {"pieces": {}}
	WornLook._lay(kit, GearCatalog.doc().get("body", {}))
	WornLook._lay(kit, (GearCatalog.doc().get("gear_look", {}) as Dictionary).get("arm.cloak", {}))
	desc["worn_kit"] = kit
	return await _stands(desc)


## The first of the townspeople who wears a cloak of their own over a dress or a robe.
func _garbed(garb: String) -> Dictionary:
	for seed in 400:
		for role: String in ["priest", "healer", "merchant", "scholar"]:
			var desc := NpcAssembler.build_rig_desc({"role": role, "sex": "mf"[seed % 2], "person_seed": seed, "lineage_seed": seed % 17, "culture": ["hearthfolk", "fjordfolk", "fenfolk", "forgefolk"][seed % 4], "wealth": ["common", "wealthy"][seed / 4 % 2]})
			var spec := FigureSpec.from_desc(desc, FigureOps.new())
			if String(spec.get("garb", "")) == garb and String(spec.get("over", "")) in ["cloak", "fur_cloak"]:
				return desc
	return {}


func _stands(desc: Dictionary) -> RigActor:
	if desc.is_empty():
		_ok("CS0", false, "nobody found with a cloak over that")
		return RigWorld.spawn_actor(root, Vector3.ZERO, 0.0, RigBake.material(), RigBake.material(), NpcAssembler.build_rig_desc({"role": "commoner", "sex": "m", "person_seed": 77}))
	var a: RigActor = RigWorld.spawn_actor(root, Vector3.ZERO, 0.0, RigBake.material(), RigBake.material(), desc)
	a.standalone = false
	a.family = &""
	a.anim.family = &""
	a.rig.hold(&"weapon_r", null)
	a.weapon = null
	a.set_weapon_stance(&"fists")
	await _near(a)
	return a


## His near body, made in the background.
func _near(a: RigActor) -> void:
	a.anim.ready = false
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and not a.rig._full:
		await process_frame
		if a.rig.figure != null:
			a.rig._use_full(true)
	a.rig.set_process(false)
	if not a.rig._skeleton.is_valid():
		a.rig._skeleton = root.get_world_3d().space


var _through := PackedFloat32Array()
var _said := PackedStringArray()      # what is under the cloak, a line for each _hangs()


## [standing, walking]: (furthest out at the hips, at the hem, both of his height; how far short of a leg, m)
func _hangs(a: RigActor) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var tall := _tall(a) * VoxelRig.S
	for pace: float in [0.0, 1.2 * _tall(a) / 26.0]:          # (the same step for his legs: a child at a man's pace strides)
		var r := Vector3(0.0, 0.0, -INF)
		a.rig._cloak_off.x = -1.0
		var by := {}
		_worst = -INF
		for f in 240:
			a.anim.speed = pace
			a.anim.local_vel = Vector3(0.0, 0.0, pace)
			a.position.z += pace * DT
			a.fsm.tick(DT)
			a._pose(a.anim.evaluate(DT))
			a.rig._eye_m = 0.0
			a.rig.sync_skin(DT)
			if f > 90:
				r.x = maxf(r.x, a.rig._cloak_off.y / tall)
				r.y = maxf(r.y, a.rig._cloak_off.x / tall)
				r.z = maxf(r.z, _short(a))
			if f > 180 and f % 6 == 0 and not VoxelRig.cloak_one_size:
				_deep(a, by)
		out.append(r)
		var said := PackedStringArray()
		for k: int in range(3, 15):
			if by.has(k):
				said.append("%.1f: %.1f/%.1f" % [k * 0.1, by[k].x / VoxelRig.S, by[k].y / VoxelRig.S])
		if not said.is_empty():
			_through.append(_worst)
			_said.append("m below the hinge: voxels behind it as drawn/as reckoned  %s" % ", ".join(said))
	return out


var _worst := -INF
var _where := ""


## How deep what is under the cloak is, for each tenth of a metre below its hinge: as it is drawn, and as VoxelRig reckons it.
func _deep(a: RigActor, by: Dictionary) -> void:
	var bones := {}
	var side := 4.0 * VoxelRig.S * a.rig._cloak_size().x
	var line: Array[Vector3] = []
	for i in 4:
		var s: Dictionary = a.rig._sway[VoxelRig.CLOAK_LOW]
		line.append(a.rig._cloak_links[mini(i, 2)] * (s.at as Vector3).lerp(s.tip, FigureBody.CLOAK_JOINTS[i] if i < 3 else 1.0))
	var trunk := a.rig.drawn_bone(1)
	var hinge := trunk * ((a.rig._sway[VoxelRig.CLOAK_LOW] as Dictionary).at as Vector3)
	var not_his := {1: true, 2: true, FigureOps.bone_index(&"cloak_low"): true, FigureOps.bone_index(&"cloak_mid"): true, FigureOps.bone_index(&"cloak_hem"): true}
	for i in range(3, 9):
		not_his[i] = true                                     # trunk, head and arms
	for sk in a.rig.skins:
		var arr := sk.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var on: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var wt: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		for i in v.size():
			var b := on[i * 4]
			if not_his.has(b):
				continue
			var p := Vector3.ZERO
			for q in 4:
				if wt[i * 4 + q] > 0.0:
					var c := on[i * 4 + q]
					if not bones.has(c):
						bones[c] = a.rig._put.get(c, a.rig.drawn_bone(c))
					p += (bones[c] as Transform3D) * v[i] * wt[i * 4 + q]
			var k := int((hinge.y - p.y) * 10.0)
			var was: Vector2 = by.get(k, Vector2(-9.0, -9.0))
			by[k] = Vector2(maxf(was.x, hinge.z - p.z), was.y)
			if absf(p.x - hinge.x) < side:
				for j in 3:
					if p.y <= line[j].y and p.y >= line[j + 1].y:
						var cloth := lerpf(line[j].z, line[j + 1].z, (line[j].y - p.y) / maxf(line[j].y - line[j + 1].y, 0.001))
						var past := (cloth - p.z) / VoxelRig.S - VoxelRig.CLOAK_LINED * a.rig._cloak_size().z
						if past > _worst:
							_worst = past
							_where = "%.2f m below the hinge, %.2f aside, bone %d" % [hinge.y - p.y, p.x - hinge.x, b]
	for t in a.rig._cloak_touch:
		var k := int(t.x * 10.0)
		var was: Vector2 = by.get(k, Vector2(-9.0, -9.0))
		by[k] = Vector2(was.x, maxf(was.y, t.y))


## The sharpest bend between two links as they are drawn (degrees), and the links' angles from the plumb line then.
func _bends(a: RigActor) -> Dictionary:
	var out := {}
	var k := _tall(a) / 26.0
	for how: Array in [["standing", 0.0, &""], ["walking", 1.3 * k, &""], ["running", 4.5 * k, &""], ["sitting", 0.0, &"sit"]]:
		var most := 0.0
		var at := ""
		a.anim.sit = how[2]
		var speed := 0.0
		for f in 300:
			speed = move_toward(speed, how[1] if f < 220 else 0.0, 12.0 * DT)
			a.anim.speed = speed
			a.anim.local_vel = Vector3(0.0, 0.0, speed)
			a.position.z += speed * DT
			a.fsm.tick(DT)
			a._pose(a.anim.evaluate(DT))
			a.rig._eye_m = 0.0
			a.rig.sync_skin(DT)
			if f < 20:
				continue
			var s: Dictionary = a.rig._sway[VoxelRig.CLOAK_LOW]
			var cut := ((s.tip as Vector3) - (s.at as Vector3)).normalized()
			var dirs: Array[Vector3] = []
			for l: Transform3D in a.rig._cloak_links:
				dirs.append((l.basis * cut).normalized())
			for i in 2:
				var by := rad_to_deg(dirs[i].angle_to(dirs[i + 1]))
				if by > most:
					most = by
					at = "%.0f %.0f %.0f" % [rad_to_deg(dirs[0].angle_to(Vector3.DOWN)), rad_to_deg(dirs[1].angle_to(Vector3.DOWN)), rad_to_deg(dirs[2].angle_to(Vector3.DOWN))]
		out[how[0]] = [most, at]
		a.anim.sit = &""
		for f in 60:
			a._pose(a.anim.evaluate(DT))
			a.rig.sync_skin(DT)
	return out


## How far a calf or heel is behind the cloth, where the cloth is as low as that (m; below 0: it is before it).
func _short(a: RigActor) -> float:
	var s: Dictionary = a.rig._sway[VoxelRig.CLOAK_LOW]
	var trunk := a.rig.drawn_bone(int(s.on))
	var knots: Array[Vector3] = []                    # the chain's joints and its end
	for i in 4:
		var l: Transform3D = trunk.affine_inverse() * a.rig._cloak_links[mini(i, 2)]
		knots.append(l * (s.at as Vector3).lerp(s.tip, FigureBody.CLOAK_JOINTS[i] if i < 3 else 1.0))
	var worst := -INF
	for leg: Array in VoxelRig.CLOAK_LEGS:
		for i: int in [1, 2]:
			var p := trunk.affine_inverse() * a.rig.drawn_bone(leg[i]).origin
			for k in 3:
				if p.y <= knots[k].y and p.y >= knots[k + 1].y:
					worst = maxf(worst, lerpf(knots[k].z, knots[k + 1].z, (p.y - knots[k].y) / minf(knots[k + 1].y - knots[k].y, -0.001)) - p.z)
	return worst
