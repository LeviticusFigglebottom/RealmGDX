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


## The town's works across the besiegers' way (SiegeCommand's wall): runs of rampart along the line through `wall`, left
## out where a building or water stands. The middle run opens at the first breach, its neighbours at the next two.
const RUN_M := 4.9
const RUNS := 5
## Which run each breach opens, by its place from the middle.
const BREACH_RUN: Array[int] = [0, 1, -1]


const V := 1.0 / 16.0
const WALK_M := 58.0 * V           # the walk's height (tools/ai_props/aip_places.py, siege_wall)
const FACE_M := 0.75               # the wall's faces are so far from its middle
const LADDERS: Array = [[-3.2, -1], [0.0, 0], [3.2, 1]]      # along the wall, and the run each leans on
const MERLONS: Array = [[-39, -36], [-19, -8], [9, 19], [36, 39]]     # voxels along a run; between them a ladder may lean
const STAIR_STEPS := 14
const STAIR_FROM := -45            # voxels along the run its lowest step begins


static func works(root: Node3D, wall: Vector3, dir: Vector3, ground: Callable, clear: Callable) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Works"
	root.add_child(holder)
	var side := Vector3(dir.z, 0.0, -dir.x)
	var yaw := atan2(dir.x, dir.z)
	var runs := {}
	for i in RUNS:
		var k := i - RUNS / 2
		var p := wall + side * (RUN_M * float(k))
		if not bool(clear.call(p.x, p.z)):
			continue
		p.y = _low(ground, p, 1.2)
		var run := AiVoxelModels.make("siege_wall", true)
		run.name = "Run%d" % k
		holder.add_child(run)
		run.position = p
		run.rotation.y = yaw
		run.set_meta(&"run", k)
		var boxes: Array[AABB] = [AABB(Vector3(-39.0, 0.0, -12.0) * V, Vector3(78.0, 58.0, 24.0) * V)]
		for m: Array in MERLONS:
			boxes.append(AABB(Vector3(float(m[0]), 58.0, 8.0) * V, Vector3(float(m[1]) - float(m[0]), 6.0, 4.0) * V))
		_solid(run, boxes, "Solid")
		runs[k] = run
	# One stair down to the town, behind the first run that has room for it.
	for k: int in [-1, 1, -2, 2, 0]:
		if not runs.has(k):
			continue
		var run: Node3D = runs[k]
		var low := run.position + side * (float(STAIR_FROM) * V) - dir * 1.25
		var mid := run.position - dir * 1.25
		if not bool(clear.call(low.x, low.z)) or not bool(clear.call(mid.x, mid.z)):
			continue
		var st := AiVoxelModels.make("siege_stair", true)
		st.name = "Stair"
		run.add_child(st)
		st.position = Vector3(float(STAIR_FROM) * V, 0.0, -20.0 * V)
		var steps: Array[AABB] = []
		for n in STAIR_STEPS:
			steps.append(AABB(st.position + Vector3(6.0 * float(n), 0.0, -8.0) * V, Vector3(6.0, 4.0 * float(n + 1), 16.0) * V))
		_solid(run, steps, "StairSolid")
		break
	# The ladders lean where a run stands; the drawn rungs are climbed (ClimbLine).
	var ladders := Node3D.new()
	ladders.name = "Ladders"
	ladders.visible = false
	root.add_child(ladders)
	for r: Array in LADDERS:
		if not runs.has(int(r[1])):
			continue
		var l := wall + side * float(r[0]) + dir * (FACE_M + 0.04)
		var toe := l + dir * (14.5 * V)
		l.y = float(ground.call(toe.x, toe.z))
		var mi := AiVoxelModels.make("siege_ladder", true)     # no body: whoever walks at it goes up it
		mi.name = "Ladder%d" % int(r[1])
		ladders.add_child(mi)
		mi.position = l
		mi.rotation.y = yaw
		mi.set_meta(&"run", int(r[1]))
		var up := (runs[int(r[1])] as Node3D).position.y + WALK_M - l.y
		var line := ClimbLine.put(mi, Vector3(0.0, 0.0, 14.5 * V), Vector3(0.0, up, (14.5 - 14.0 * up / (62.0 * V)) * V), Vector3(0.0, 0.0, 1.0), &"ladder", 0.8, 0.31)
		line.name = "Line"
	return holder


## A body of plain boxes under `node`, which whoever walks without physics goes round.
static func _solid(node: Node3D, boxes: Array[AABB], nm: String) -> void:
	var b := StaticBody3D.new()
	b.name = nm
	b.collision_layer = 1
	b.collision_mask = 0
	var foot := Rect2(boxes[0].position.x, boxes[0].position.z, boxes[0].size.x, boxes[0].size.z)
	for a: AABB in boxes:
		var cs := CollisionShape3D.new()
		var x := BoxShape3D.new()
		x.size = a.size
		cs.shape = x
		cs.position = a.get_center()
		b.add_child(cs)
		foot = foot.merge(Rect2(a.position.x, a.position.z, a.size.x, a.size.z))
	b.tree_entered.connect(func() -> void: WalkRound.stand(b, foot))
	b.tree_exiting.connect(WalkRound.gone.bind(b.get_instance_id()))
	node.add_child(b)


static func set_ladders(root: Node3D, on: bool) -> void:
	var l := root.get_node_or_null(^"Ladders") as Node3D
	if l != null:
		l.visible = on


## The ladders that can be climbed now.
static func ladder_lines(root: Node3D) -> Array[ClimbLine]:
	var out: Array[ClimbLine] = []
	var l := root.get_node_or_null(^"Ladders") if root != null else null
	if l != null:
		for m: Node in l.get_children():
			var c := m.get_node_or_null(^"Line") as ClimbLine
			if c != null and c.is_visible_in_tree():
				out.append(c)
	return out


## The trebuchet and the ram, or the char a sally left of them.
static func set_engines(root: Node3D, whole: bool) -> void:
	if bool(root.get_meta(&"engines", true)) == whole:
		return
	root.set_meta(&"engines", whole)
	for nm: String in ["Trebuchet", "Ram"]:
		var e := root.get_node_or_null(NodePath(nm)) as MeshInstance3D
		if e == null:
			continue
		var over: StandardMaterial3D = null
		if not whole:
			over = StandardMaterial3D.new()
			over.albedo_color = Color(0.09, 0.075, 0.065)
			over.roughness = 1.0
		e.material_override = over
		e.rotation.z = 0.0 if whole else 0.12


## Rubble where the works are breached: the run there is gone, its stones lie in the gap.
static func set_breaches(root: Node3D, n: int, wall: Vector3, dir: Vector3, ground: Callable) -> void:
	if root == null or int(root.get_meta(&"breaches", -1)) == n:
		return
	root.set_meta(&"breaches", n)
	var holder := root.get_node_or_null(^"Breaches") as Node3D
	if holder == null:
		return
	for c: Node in holder.get_children():
		c.queue_free()
	var gone := BREACH_RUN.slice(0, n)
	var works_n := root.get_node_or_null(^"Works")
	if works_n != null:
		for run: Node in works_n.get_children():
			var open := int(run.get_meta(&"run", 99)) in gone
			(run as Node3D).visible = not open
			for b: Node in run.get_children():
				if b is StaticBody3D:
					(b as StaticBody3D).collision_layer = 0 if open else 1
	var ladders := root.get_node_or_null(^"Ladders")
	if ladders != null:                          # nothing leans on a run that is gone
		for l: Node in ladders.get_children():
			(l as Node3D).visible = not int(l.get_meta(&"run", 99)) in gone
	var side := Vector3(dir.z, 0.0, -dir.x)
	for i in mini(n, BREACH_RUN.size()):
		var p := wall + side * (RUN_M * float(BREACH_RUN[i])) + dir * 1.2
		p.y = _low(ground, p, 0.8)
		_model(holder, "rubble", p, float(i) * 1.7, "Rubble%d" % i)


## What a siege leaves (ValleySiege.aftermath): the works with their breaches, stakes and a cold camp's tent; where the
## town was taken, a cart with a broken bed and the besiegers' stores before the gate as well.
static func ruins(owner_node: Node3D, wall: Vector3, dir: Vector3, breaches: int, taken: bool, ground: Callable, clear: Callable) -> Node3D:
	var root := Node3D.new()
	root.name = "SiegeRuins"
	owner_node.add_child(root)
	var holder := Node3D.new()
	holder.name = "Breaches"
	root.add_child(holder)
	works(root, wall, dir, ground, clear)
	set_breaches(root, breaches, wall, dir, ground)
	var side := Vector3(dir.z, 0.0, -dir.x)
	var rows: Array = [["palisade", dir * 37.0 + side * 3.0, 0.4], ["palisade", dir * 38.0 - side * 4.5, -0.5], ["camp_tent", dir * 45.0 + side * 9.0, 2.2]]
	if taken:
		rows.append_array([["cart_body_raided", dir * 6.0 + side * 3.5, 0.9], ["barrel", dir * 5.0 - side * 2.4, 0.0], ["sack", dir * 4.2 - side * 1.5, 1.0]])
	for r: Array in rows:
		var p: Vector3 = wall + (r[1] as Vector3)
		if not bool(clear.call(p.x, p.z)) or not AiVoxelModels.has_model(String(r[0])):
			continue
		p.y = _low(ground, p, 0.8)
		_model(root, String(r[0]), p, atan2(dir.x, dir.z) + float(r[2]), String(r[0]))
	return root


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
	actor.at_peace(true, true)                           # the captain, the serjeant, a levy: they stand, they do not fight
	return actor
