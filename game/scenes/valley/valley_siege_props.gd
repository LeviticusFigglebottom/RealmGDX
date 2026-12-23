class_name ValleySiegeProps
extends RefCounted
## The besiegers' camp in the walked town (ValleySiege): placed by this script, never by the settlement builders.
## Voxel models (tools/ai_props/aip_places.py): a ring of tents and a palisade arc on the side the besieging host came
## from, a trebuchet and a ram facing the town, a banner at the siege lines (where the card is offered) and rubble heaps
## at each breach between the lines and the town. About 30 small meshes, no lights. Tents, engines,
## stakes and rubble stand in a walker's way (PropSolids; a tent's mouth is open), a banner's pole does not.

const TENTS := 7
const STAKES := 14
const PALISADE_M := 2.25           # one run of the palisade model


static func _model(parent: Node3D, model: String, at: Vector3, yaw: float, nm: String) -> MeshInstance3D:
	var mi := AiVoxelModels.make(model, true)
	if mi == null:
		mi = MeshInstance3D.new()
	mi.name = nm
	parent.add_child(mi)
	mi.position = at
	mi.rotation.y = yaw
	if not model.begins_with("banner"):
		PropSolids.on(mi, model)
	return mi


## Builds the camp under `owner_node` and returns its root (named "SiegeCamp"). `ground` (x, z) -> y.
static func build(owner_node: Node3D, _town: Vector3, dir: Vector3, camp: Vector3, lines: Vector3, ground: Callable) -> Node3D:
	var root := Node3D.new()
	root.name = "SiegeCamp"
	owner_node.add_child(root)
	var face_town := atan2(-dir.x, -dir.z)
	var side := Vector3(dir.z, 0.0, -dir.x)
	# Tents in an arc behind the engines, their mouths to the middle of the camp.
	for i in TENTS:
		var t := (float(i) / float(TENTS - 1) - 0.5) * 1.6
		var p := camp + side * (t * 22.0) + dir * (absf(t) * 4.0 + 6.0)
		p.y = _low(ground, p, 1.6)
		_model(root, "camp_tent", p, face_town + t * 0.5, "Tent%d" % i)
	# The palisade: runs of stakes between the camp and the town, open where the engines and the men go through.
	var half := side * PALISADE_M
	for i in STAKES:
		var p := camp - dir * 9.0 + half * (float(i) - float(STAKES - 1) * 0.5)
		if i == STAKES / 2 or i == STAKES / 2 - 1:
			p = camp - dir * 11.5 + half * (float(i) - float(STAKES - 1) * 0.5) * 3.0      # the gap's own screen, set forward
		p.y = _low(ground, p, 0.9)
		_model(root, "palisade", p, face_town, "Stake%d" % i)
	var tp := camp - dir * 3.0 + side * 7.5
	tp.y = _low(ground, tp, 2.0)
	_model(root, "trebuchet", tp, face_town, "Trebuchet")
	var rp := camp - dir * 4.0 - side * 8.0
	rp.y = _low(ground, rp, 1.5)
	_model(root, "ram_shed", rp, face_town, "Ram")
	# The banner at the siege lines (the card's place).
	_model(root, "banner_red", lines + side * 0.9, face_town, "LinesBanner")
	var breaches := Node3D.new()
	breaches.name = "Breaches"
	root.add_child(breaches)
	root.set_meta(&"breaches", 0)
	return root


static func _low(ground: Callable, p: Vector3, half: float) -> float:
	var y := float(ground.call(p.x, p.z))
	for o: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		y = minf(y, float(ground.call(p.x + o.x * half, p.z + o.y * half)))
	return y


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
	var side := Vector3(dir.z, 0.0, -dir.x)
	for i in n:
		var p := town + dir * 26.0 + side * (float(i) - float(n - 1) * 0.5) * 9.0
		p.y = _low(ground, p, 0.8)
		_model(holder, "rubble", p, float(i) * 1.7, "Rubble%d" % i)


# ------------------------------------------------------------------ shared camp pieces (sellswords' camp, muster field)

## A banner on a pole at `at` (ground level), the cloth facing `yaw`: the ready cloth nearest `cloth`.
static func camp_banner(parent: Node3D, at: Vector3, yaw: float, cloth: Color, nm: String = "Banner") -> Node3D:
	var model := "banner_grey"
	if cloth.r > cloth.b * 1.5:
		model = "banner_red"
	elif cloth.b > cloth.r * 1.3:
		model = "banner_blue"
	return _model(parent, model, at, yaw, nm)


## A tent at `at` (ground level), its mouth to `yaw`.
static func camp_tent(parent: Node3D, at: Vector3, yaw: float, nm: String = "Tent") -> MeshInstance3D:
	return _model(parent, "camp_tent", at, yaw, nm)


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
