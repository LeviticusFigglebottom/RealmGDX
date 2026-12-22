class_name ValleySiegeProps
extends RefCounted
## The besiegers' camp in the walked town (ValleySiege): placed by this script, never by the settlement builders.
## Plain primitive meshes (no new art): a ring of tents and a palisade arc on the side the besieging host came from,
## a trebuchet and a ram facing the town, a banner at the siege lines (where the card is offered) and rubble heaps at
## each breach between the lines and the town. Draw-call budget: about 40 small meshes, no lights, no colliders (the
## camp is scenery; the fights use the encounter fighters). Colours are placeholders for the PC's look pass.

const TENTS := 7
const STAKES := 18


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


## Builds the camp under `owner_node` and returns its root (named "SiegeCamp"). `ground` (x, z) -> y.
static func build(owner_node: Node3D, town: Vector3, dir: Vector3, camp: Vector3, lines: Vector3, ground: Callable) -> Node3D:
	var root := Node3D.new()
	root.name = "SiegeCamp"
	owner_node.add_child(root)
	var canvas := _mat(Color(0.78, 0.72, 0.58))
	var wood := _mat(Color(0.42, 0.29, 0.17))
	var cloth := _mat(Color(0.55, 0.12, 0.1))
	var face_town := atan2(-dir.x, -dir.z)
	var side := Vector3(dir.z, 0.0, -dir.x)
	# Tents in an arc behind the engines.
	for i in TENTS:
		var t := (float(i) / float(TENTS - 1) - 0.5) * 1.6
		var p := camp + side * (t * 22.0) + dir * (absf(t) * 4.0 + 6.0)
		p.y = float(ground.call(p.x, p.z))
		var pm := PrismMesh.new()
		pm.size = Vector3(3.2, 2.4, 4.0)
		_mesh(root, pm, p + Vector3(0.0, 1.2, 0.0), face_town, canvas, "Tent%d" % i)
	# The palisade: an arc of stakes between the camp and the town.
	for i in STAKES:
		var t := (float(i) / float(STAKES - 1) - 0.5) * 1.8
		var p := camp - dir * 8.0 + side * (t * 26.0)
		p.y = float(ground.call(p.x, p.z))
		var cm := CylinderMesh.new()
		cm.top_radius = 0.08
		cm.bottom_radius = 0.18
		cm.height = 2.6
		_mesh(root, cm, p + Vector3(0.0, 1.3, 0.0), 0.0, wood, "Stake%d" % i)
	# A trebuchet: a frame, an arm, a counterweight.
	var tp := camp - dir * 2.0 + side * 7.0
	tp.y = float(ground.call(tp.x, tp.z))
	var tre := Node3D.new()
	tre.name = "Trebuchet"
	root.add_child(tre)
	tre.position = tp
	tre.rotation.y = face_town
	var base := BoxMesh.new()
	base.size = Vector3(3.0, 0.4, 5.0)
	_mesh(tre, base, Vector3(0.0, 0.2, 0.0), 0.0, wood, "Base")
	for sx: float in [-1.2, 1.2]:
		var up := BoxMesh.new()
		up.size = Vector3(0.3, 4.2, 0.3)
		_mesh(tre, up, Vector3(sx, 2.3, 0.0), 0.0, wood, "Upright")
	var arm := BoxMesh.new()
	arm.size = Vector3(0.25, 0.25, 8.0)
	var arm_mi := _mesh(tre, arm, Vector3(0.0, 4.3, 0.6), 0.0, wood, "Arm")
	arm_mi.rotation.x = -0.5
	var cw := BoxMesh.new()
	cw.size = Vector3(1.2, 1.2, 1.2)
	_mesh(tre, cw, Vector3(0.0, 2.6, -2.2), 0.0, _mat(Color(0.35, 0.35, 0.33)), "Counterweight")
	# A ram under its roof.
	var rp := camp - dir * 4.0 - side * 8.0
	rp.y = float(ground.call(rp.x, rp.z))
	var ram := Node3D.new()
	ram.name = "Ram"
	root.add_child(ram)
	ram.position = rp
	ram.rotation.y = face_town
	var roof := PrismMesh.new()
	roof.size = Vector3(2.4, 1.4, 5.0)
	_mesh(ram, roof, Vector3(0.0, 1.9, 0.0), 0.0, _mat(Color(0.3, 0.24, 0.16)), "Roof")
	var ram_log := CylinderMesh.new()
	ram_log.top_radius = 0.28
	ram_log.bottom_radius = 0.32
	ram_log.height = 5.6
	var log_mi := _mesh(ram, ram_log, Vector3(0.0, 1.0, 0.4), 0.0, wood, "Log")
	log_mi.rotation.x = PI * 0.5
	# The banner at the siege lines (the card's place).
	var pole := CylinderMesh.new()
	pole.top_radius = 0.05
	pole.bottom_radius = 0.07
	pole.height = 4.0
	_mesh(root, pole, lines + Vector3(0.0, 2.0, 0.0), 0.0, wood, "LinesPole")
	var flag := BoxMesh.new()
	flag.size = Vector3(1.4, 0.9, 0.04)
	_mesh(root, flag, lines + Vector3(0.75, 3.4, 0.0), face_town, cloth, "LinesBanner")
	var breaches := Node3D.new()
	breaches.name = "Breaches"
	root.add_child(breaches)
	root.set_meta(&"breaches", 0)
	return root


## Rubble heaps for `n` breaches between the lines and the town.
static func set_breaches(root: Node3D, n: int, town: Vector3, dir: Vector3, ground: Callable) -> void:
	if root == null or int(root.get_meta(&"breaches", -1)) == n:
		return
	root.set_meta(&"breaches", n)
	var holder := root.get_node_or_null(^"Breaches") as Node3D
	if holder == null:
		return
	for c: Node in holder.get_children():
		c.queue_free()
	var stone := _mat(Color(0.5, 0.48, 0.44))
	var side := Vector3(dir.z, 0.0, -dir.x)
	for i in n:
		var p := town + dir * 26.0 + side * (float(i) - float(n - 1) * 0.5) * 9.0
		p.y = float(ground.call(p.x, p.z))
		for k in 4:
			var bm := BoxMesh.new()
			bm.size = Vector3(1.1 - k * 0.15, 0.6, 0.9)
			_mesh(holder, bm, p + Vector3(float(k % 2) * 0.7 - 0.35, 0.3 + float(k >> 1) * 0.5, float(k) * 0.3 - 0.45), float(k) * 0.6, stone, "Rubble%d_%d" % [i, k])


# ------------------------------------------------------------------ shared camp pieces (sellswords' camp, muster field)

## A banner on a pole at `at` (ground level), the cloth facing `yaw`. Returns the pole's holder.
static func banner(parent: Node3D, at: Vector3, yaw: float, cloth: Color, nm: String = "Banner") -> Node3D:
	var root := Node3D.new()
	root.name = nm
	parent.add_child(root)
	root.position = at
	root.rotation.y = yaw
	var pole := CylinderMesh.new()
	pole.top_radius = 0.05
	pole.bottom_radius = 0.07
	pole.height = 4.2
	_mesh(root, pole, Vector3(0.0, 2.1, 0.0), 0.0, _mat(Color(0.42, 0.29, 0.17)), "Pole")
	var flag := BoxMesh.new()
	flag.size = Vector3(1.3, 1.0, 0.04)
	_mesh(root, flag, Vector3(0.7, 3.5, 0.0), 0.0, _mat(cloth), "Cloth")
	return root


## A tent (canvas prism) at `at` (ground level) facing `yaw`.
static func tent(parent: Node3D, at: Vector3, yaw: float, nm: String = "Tent") -> MeshInstance3D:
	var pm := PrismMesh.new()
	pm.size = Vector3(3.0, 2.3, 3.8)
	return _mesh(parent, pm, at + Vector3(0.0, 1.15, 0.0), yaw, _mat(Color(0.78, 0.72, 0.58)), nm)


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
