class_name ValleySiegeProps
extends RefCounted
## The besiegers' camp in the walked town (ValleySiege): placed by this script, never by the settlement builders.
## Cloud W looks (INBOX_W 2026-12-21, docs/cloud/w/LOOKS.md): the camp is the rig's voxel family (data/ai/voxel_props.json,
## tools/ai_props/aip_siege.py): ridge tents whose canvas sags between the poles and is held by guy lines, bell tents
## and the commander's striped tent with its pennant, the common soldiers' lean-tos, runs of the palisade cut to
## points on a thrown-up bank, a trebuchet on its wheels (A-frames, windlass, sling trough, a pile of shot) whose arm
## throws now and then and is winched back, a ram under its roof of wet hides whose log sways on its chains, the
## camp's cook-fire with its light (dim by day, full at night, flickering) and smoke, banners that stream downwind,
## and at each breach the wall's fallen masonry (blocks, a bonded fragment, a scorched beam).
## Cost: every still piece of the camp is ONE merged mesh (one draw call), the arm, its counterweight and the log one
## each, the banners one (shared cloth mesh and material, drawn instanced) plus their poles one, the smoke one, the
## rubble one, the canvas (tents, lean-tos, the ram's hides, the palisade's stakes: ValleyCanvas, shaped) one; one omni
## light (no shadows). About 9 draws for the whole camp (the placeholder camp was some 40).
## Headless (no display) the holders and the pieces' table are built, not the meshes (`meshes` forces them).

const TENTS := 7
const STAKES := 18                   # kept for callers; the palisade is in runs now (RUNS)
const RUNS := 9
const ARM_COCKED := deg_to_rad(150.0)    # arm angle about x: the long end down behind the frame
const ARM_THROWN := deg_to_rad(298.0)    # ... over the top toward the town after the throw
const THROW_PERIOD := 48.0               # seconds: a throw, the arm settling, the winch hauling it down again

static var meshes := DisplayServer.get_name() != "headless"
static var _canvas_cache: Dictionary = {}     # tent model -> its canvas mesh (shared by the camps' tents)


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m


static func _mesh(parent: Node3D, mesh: Mesh, at: Vector3, yaw: float, mat: Material, nm: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	mi.position = at
	mi.rotation.y = yaw
	return mi


static func _model_mi(parent: Node3D, model: String, nm: String, shadows := false) -> MeshInstance3D:
	var me := AiVoxelModels.mesh(model)
	if me == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = me
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## A small deterministic hash in [0, 1) for placement variety (scenery only; no game state reads it).
static func _h(a: int, b: int) -> float:
	return fposmod(sin(float(a) * 12.9898 + float(b) * 78.233) * 43758.5453, 1.0)


## Builds the camp under `owner_node` and returns its root (named "SiegeCamp"). `ground` (x, z) -> y.
## root meta "pieces": {tent, palisade, engine, fire, banner: counts}; "placements": the merged mesh's table.
static func build(owner_node: Node3D, town: Vector3, dir: Vector3, camp: Vector3, lines: Vector3, ground: Callable) -> Node3D:
	var root := Node3D.new()
	root.name = "SiegeCamp"
	owner_node.add_child(root)
	var face_town := atan2(-dir.x, -dir.z)
	var side := Vector3(dir.z, 0.0, -dir.x)
	var salt := int(absf(camp.x) * 3.0 + absf(camp.z) * 7.0)
	var place: Array = []            # [{model, xf}] in the root's frame (the root sits at the origin)
	var put := func(model: String, at: Vector3, yaw: float) -> void:
		var p := at
		p.y = float(ground.call(at.x, at.z)) - 0.04
		place.append({"model": model, "xf": Transform3D(Basis(Vector3.UP, yaw), p)})
	var counts := {"tent": 0, "palisade": 0, "engine": 0, "fire": 0, "banner": 0}
	# Tents in an arc behind the engines: the commander's in the middle, the others each a different cut, their
	# doors turned a little toward the fire, a few lean-tos between.
	var tent_models := ["siege_tent_ridge_a", "siege_tent_bell", "siege_tent_ridge_b", "siege_tent_lord", "siege_tent_ridge_c", "siege_tent_ridge_d", "siege_tent_bell"]
	var fire_at := camp + dir * 3.0
	for i in TENTS:
		var t := (float(i) / float(TENTS - 1) - 0.5) * 1.6
		var p := camp + side * (t * 22.0) + dir * (absf(t) * 4.0 + 9.0 + (2.5 if i == 3 else 0.0))
		var yaw := atan2(fire_at.x - p.x, fire_at.z - p.z) + (_h(salt, i) - 0.5) * 0.5
		put.call(tent_models[i], p, yaw)
		counts["tent"] += 1
	for k in 3:
		var p := camp + side * ((float(k) - 1.0) * 7.5 + 3.5) + dir * (15.5 + _h(salt, k + 20) * 2.0)
		put.call("siege_lean_to_a" if k % 2 == 0 else "siege_lean_to_b", p, face_town + PI + (_h(salt, k + 30) - 0.5) * 0.8)
	# The palisade: runs along an arc between the camp and the town, a gap left for the engines and a sally.
	var runs := ["siege_palisade_a", "siege_palisade_b", "siege_palisade_c"]
	for i in RUNS:
		if i == RUNS / 2:
			continue                                     # the gap the ram goes out by
		var t := (float(i) / float(RUNS - 1) - 0.5) * 1.8
		var p := camp - dir * 8.0 + side * (t * 26.0) + dir * (t * t * 3.0)
		var tangent := side + dir * (t * 6.0 / 26.0)
		var yaw := atan2(tangent.x, tangent.z) - PI * 0.5      # the run lies along its local x; points toward the town
		put.call(runs[(i + salt) % runs.size()], p, yaw + PI)
		counts["palisade"] += 1
	# The cook-fire, a lean-to's stores by it.
	put.call("camp_fire", fire_at, face_town + 0.4)
	counts["fire"] += 1
	# The trebuchet: the frame still, the arm and its counterweight moving.
	var tp := camp - dir * 2.0 + side * 8.0
	tp.y = float(ground.call(tp.x, tp.z))
	var tre := Node3D.new()
	tre.name = "Trebuchet"
	root.add_child(tre)
	tre.position = tp
	tre.rotation.y = face_town
	place.append({"model": "trebuchet_frame", "xf": tre.transform})
	counts["engine"] += 1
	# The ram under its roof, its log on chains.
	var rp := camp - dir * 4.5 - side * 8.0
	rp.y = float(ground.call(rp.x, rp.z))
	var ram := Node3D.new()
	ram.name = "Ram"
	root.add_child(ram)
	ram.position = rp
	ram.rotation.y = face_town
	place.append({"model": "ram_shed", "xf": ram.transform})
	counts["engine"] += 1
	root.set_meta(&"placements", place)
	# The banners: the host's at the siege lines (the card's place), two over the camp.
	var host_red := Color(0.5, 0.12, 0.1)
	ValleyCampLife.banner(root, lines, face_town, host_red, "LinesBanner", Color(0.75, 0.62, 0.32), 1, salt)
	ValleyCampLife.banner(root, camp + dir * 12.5 + side * 2.0, face_town, host_red, "CampBanner", Color(0.75, 0.62, 0.32), 1, salt + 1)
	ValleyCampLife.banner(root, tp - side * 2.0 + dir * 2.0, face_town, Color(0.24, 0.22, 0.2), "EngineBanner", host_red, 2, salt + 2)
	for b: String in ["LinesBanner", "CampBanner", "EngineBanner"]:
		var bn := root.get_node(NodePath(b)) as Node3D
		bn.position.y = float(ground.call(bn.position.x, bn.position.z))
		counts["banner"] += 1
	root.set_meta(&"pieces", counts)
	var breaches := Node3D.new()
	breaches.name = "Breaches"
	root.add_child(breaches)
	root.set_meta(&"breaches", 0)
	if not meshes:
		return root
	var cm := AiVoxelModels.merged(place)
	if cm != null:
		var mi := MeshInstance3D.new()
		mi.name = "CampMesh"
		mi.mesh = cm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(mi)
	# The canvas, the hides and the stakes: shaped (ValleyCanvas), all of it one mesh.
	var cv := ValleyCanvas.new()
	for p: Dictionary in place:
		cv.add_model(String(p["model"]), p["xf"])
	var cvm := cv.mesh()
	if cvm != null:
		var ci := MeshInstance3D.new()
		ci.name = "CampCanvas"
		ci.mesh = cvm
		ci.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(ci)
	# The arm about its axle, the counterweight hung from the short end (kept hanging plumb as the arm turns).
	var S := AiVoxelModels.S
	var axle := Node3D.new()
	axle.name = "Axle"
	tre.add_child(axle)
	axle.position = Vector3(0.0, 54.0 * S, 0.0)
	_model_mi(axle, "trebuchet_arm", "Arm")
	var hinge := Node3D.new()
	hinge.name = "Hinge"
	axle.add_child(hinge)
	hinge.position = Vector3(0.0, 0.0, -20.0 * S)
	_model_mi(hinge, "trebuchet_cw", "Counterweight")
	var life := ValleyCampLife.under(root)
	life.add_swinger(axle, func(n: Node3D, t: float) -> void:
		var a := arm_angle(fposmod(t + float(salt % 17), THROW_PERIOD))
		n.rotation.x = a
		(n.get_node(^"Hinge") as Node3D).rotation.x = -a)
	var log_pivot := Node3D.new()
	log_pivot.name = "LogPivot"
	ram.add_child(log_pivot)
	log_pivot.position = Vector3(0.0, 20.0 * S, 0.0)
	_model_mi(log_pivot, "ram_log", "Log")
	life.add_swinger(log_pivot, func(n: Node3D, t: float) -> void:
		n.rotation.x = 0.07 * sin(t * 1.1) + 0.025 * sin(t * 2.9 + 1.0))
	# The cook-fire's light and smoke (the camp_fire model's `fire` marker is 4 voxels over its origin).
	var fy := float(ground.call(fire_at.x, fire_at.z))
	life.fire(Vector3(fire_at.x, fy + 0.55, fire_at.z), 2.8, 10.0, "CampFireLight")
	ValleyCampLife.smoke(root, PackedVector3Array([Vector3(fire_at.x, fy + 0.4, fire_at.z)]), false, "CampSmoke")
	return root


## The arm's angle `t` seconds into its throw cycle: the throw (the counterweight falls, the long end whips over in
## about a second), the arm rocking to rest, then the windlass hauling it down again, slow and steady.
static func arm_angle(t: float) -> float:
	if t < 1.1:
		var k := t / 1.1
		return lerpf(ARM_COCKED, ARM_THROWN + deg_to_rad(14.0), k * k)
	if t < 5.0:
		var k2 := (t - 1.1) / 3.9
		return ARM_THROWN + deg_to_rad(14.0) * cos(k2 * PI * 2.5) * (1.0 - k2)
	if t < 9.0:
		return ARM_THROWN
	var k3 := clampf((t - 9.0) / (THROW_PERIOD - 12.0), 0.0, 1.0)
	return lerpf(ARM_THROWN, ARM_COCKED, k3 * k3 * (3.0 - 2.0 * k3))   # back the way it came: the long end hauled down


## The fallen masonry for `n` breaches between the lines and the town: one heap each (a different fall each), all in
## one merged mesh.
static func set_breaches(root: Node3D, n: int, town: Vector3, dir: Vector3, ground: Callable) -> void:
	if root == null or int(root.get_meta(&"breaches", -1)) == n:
		return
	root.set_meta(&"breaches", n)
	var holder := root.get_node_or_null(^"Breaches") as Node3D
	if holder == null:
		return
	for c: Node in holder.get_children():
		c.queue_free()
	var side := Vector3(dir.z, 0.0, -dir.x)
	var place: Array = []
	var heaps := ["breach_rubble_a", "breach_rubble_b", "breach_rubble_c"]
	for i in n:
		var p := town + dir * 26.0 + side * (float(i) - float(n - 1) * 0.5) * 9.0
		p.y = float(ground.call(p.x, p.z)) - 0.05
		place.append({"model": heaps[i % heaps.size()], "xf": Transform3D(Basis(Vector3.UP, float(i) * 1.9 + 0.4), p)})
	holder.set_meta(&"placements", place)
	if not meshes or place.is_empty():
		return
	var me := AiVoxelModels.merged(place)
	if me != null:
		var mi := MeshInstance3D.new()
		mi.name = "Rubble"
		mi.mesh = me
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		holder.add_child(mi)


# ------------------------------------------------------------------ shared camp pieces (sellswords' camp, muster field)

## A banner on a pole at `at` (ground level), the cloth streaming downwind (ValleyCampLife.banner). Returns the holder.
static func banner(parent: Node3D, at: Vector3, yaw: float, cloth: Color, nm: String = "Banner") -> Node3D:
	var seed := absi(hash(nm)) + int(absf(at.x) * 10.0)
	var charge := Color(0.78, 0.72, 0.58) if cloth.get_luminance() < 0.4 else Color(0.2, 0.18, 0.16)
	return ValleyCampLife.banner(parent, at, yaw, cloth, nm, charge, seed % 5, seed)


## A tent at `at` (ground level) facing `yaw`: one of the camp's tents (aip_siege.py), the cut chosen by its name so
## neighbours differ. Headless: an empty holder of the same name.
static func tent(parent: Node3D, at: Vector3, yaw: float, nm: String = "Tent") -> Node3D:
	var cuts := ["siege_tent_ridge_a", "siege_tent_bell", "siege_tent_ridge_c", "siege_lean_to_a", "siege_tent_ridge_b"]
	var model: String = cuts[absi(hash(nm) + int(absf(at.x))) % cuts.size()]
	var mi: Node3D = _model_mi(parent, model, nm) if meshes else null
	if mi == null:
		mi = Node3D.new()
		mi.name = nm
		parent.add_child(mi)
	mi.position = at - Vector3(0.0, 0.04, 0.0)
	mi.rotation.y = yaw
	mi.set_meta(&"model", model)
	if meshes:
		if not _canvas_cache.has(model):
			var cv := ValleyCanvas.new()
			cv.add_model(model, Transform3D.IDENTITY)
			_canvas_cache[model] = cv.mesh()
		if _canvas_cache[model] != null:
			var ci := MeshInstance3D.new()
			ci.name = "Canvas"
			ci.mesh = _canvas_cache[model]       # shared: every tent of a cut draws instanced
			mi.add_child(ci)
	return mi


## A standing figure in kit (the same body the war band and the battle use: NpcAssembler look on an EncounterActor),
## placed at `at` facing `yaw`; no collider, no brain. Tick it with `encounter_tick` to keep its idle pose.
static func figure(parent: Node3D, nm: String, look_seed: int, gear_kit: String, archetype: String, tier: String, shield: String,
		at: Vector3, yaw: float) -> EncounterActor:
	var style := ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	var look: NpcLook = NpcAssembler.look_for({
		person_seed = look_seed, lineage_seed = look_seed / 3, culture = &"hearthfolk", role = &"guard",
		gear_kit = StringName(gear_kit), wealth = &"common", sex = &"f" if (look_seed & 3) == 1 else &"m", age_band = &"adult",
	}, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "low"})
	var actor := EncounterActor.new()
	actor.name = nm
	actor.encounter_id = nm
	parent.add_child(actor)
	actor.setup_fighter(NpcAssembler.build_rig_desc(look), style, archetype, tier, shield, AiData.key_id("figure:" + nm))
	actor.collision_layer = 0
	actor.place(at, yaw)
	return actor
