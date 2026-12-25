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
	var zzt := Time.get_ticks_usec()
	var mi := AiVoxelModels.make(model, true)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd _model:16")
	if mi == null:
		mi = MeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd _model:18")
	mi.name = nm
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd _model:19")
	parent.add_child(mi)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd _model:20")
	mi.position = at
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd _model:21")
	mi.rotation.y = yaw
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd _model:22")
	var foot := Rect2()                    # what the piece covers of the ground, for CampGround
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd _model:23")
	for b: AABB in PropSolids.boxes(model):
		var r := Rect2(b.position.x, b.position.z, b.size.x, b.size.z)
		foot = r if foot.size == Vector2.ZERO else foot.merge(r)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd _model:26")
	mi.set_meta(&"foot", foot)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd _model:27")
	if not model.begins_with("banner"):
		PropSolids.on(mi, model)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd _model:29")
	return mi


## Builds the camp under `owner_node` and returns its root (named "SiegeCamp"). `ground` (x, z) -> y.
static func build(owner_node: Node3D, _town: Vector3, dir: Vector3, camp: Vector3, lines: Vector3, ground: Callable) -> Node3D:
	var zzt := Time.get_ticks_usec()
	var root := Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd build:35")
	root.name = "SiegeCamp"
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd build:36")
	owner_node.add_child(root)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd build:37")
	var face_town := atan2(-dir.x, -dir.z)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd build:38")
	var side := Vector3(dir.z, 0.0, -dir.x)
	# Tents in an arc behind the engines, their mouths to the middle of the camp.
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd build:40")
	for i in TENTS:
		var t := (float(i) / float(TENTS - 1) - 0.5) * 1.6
		var p := camp + side * (t * 22.0) + dir * (absf(t) * 4.0 + 6.0)
		p.y = _low(ground, p, 1.6)
		_model(root, "camp_tent", p, face_town + t * 0.5, "Tent%d" % i)
	# The palisade: runs of stakes between the camp and the town, open where the engines and the men go through.
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd build:46")
	var half := side * PALISADE_M
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd build:47")
	for i in STAKES:
		var p := camp - dir * 9.0 + half * (float(i) - float(STAKES - 1) * 0.5)
		if i == STAKES / 2 or i == STAKES / 2 - 1:
			p = camp - dir * 11.5 + half * (float(i) - float(STAKES - 1) * 0.5) * 3.0      # the gap's own screen, set forward
		p.y = _low(ground, p, 0.9)
		_model(root, "palisade", p, face_town, "Stake%d" % i)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd build:53")
	var tp := camp - dir * 3.0 + side * 7.5
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd build:54")
	tp.y = _low(ground, tp, 2.0)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd build:55")
	_model(root, "trebuchet", tp, face_town, "Trebuchet")
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd build:56")
	var rp := camp - dir * 4.0 - side * 8.0
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd build:57")
	rp.y = _low(ground, rp, 1.5)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd build:58")
	_model(root, "ram_shed", rp, face_town, "Ram")
	# The banner at the siege lines (the card's place).
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd build:60")
	_model(root, "banner_red", lines + side * 0.9, face_town, "LinesBanner")
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd build:61")
	var breaches := Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd build:62")
	breaches.name = "Breaches"
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd build:63")
	root.add_child(breaches)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd build:64")
	root.set_meta(&"breaches", 0)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd build:65")
	return root


static func _low(ground: Callable, p: Vector3, half: float) -> float:
	var zzt := Time.get_ticks_usec()
	var y := float(ground.call(p.x, p.z))
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd _low:70")
	for o: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		y = minf(y, float(ground.call(p.x + o.x * half, p.z + o.y * half)))
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd _low:72")
	return y


## The town's works across the besiegers' way (SiegeCommand's wall): runs of rampart along the line through `wall`, left
## out where a building or water stands. The middle run opens at the first breach, its neighbours at the next two.
const RUN_M := 4.9
const RUNS := 5
## Which run each breach opens, by its place from the middle.
const BREACH_RUN: Array[int] = [0, 1, -1]


static func works(root: Node3D, wall: Vector3, dir: Vector3, ground: Callable, clear: Callable) -> Node3D:
	var zzt := Time.get_ticks_usec()
	var holder := Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd works:85")
	holder.name = "Works"
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd works:86")
	root.add_child(holder)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd works:87")
	var side := Vector3(dir.z, 0.0, -dir.x)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd works:88")
	for i in RUNS:
		var k := i - RUNS / 2
		var p := wall + side * (RUN_M * float(k))
		if not bool(clear.call(p.x, p.z)):
			continue
		p.y = _low(ground, p, 1.2)
		var run := _model(holder, "works_rampart", p, atan2(dir.x, dir.z), "Run%d" % k)
		run.set_meta(&"run", k)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd works:96")
	var ladders := Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd works:97")
	ladders.name = "Ladders"
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd works:98")
	ladders.visible = false
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd works:99")
	root.add_child(ladders)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd works:100")
	for x: float in [-3.2, 0.0, 3.2]:
		var l := wall + side * x + dir * 0.9
		l.y = float(ground.call(l.x, l.z))
		var mi := AiVoxelModels.make("siege_ladder", true)     # no body: the interact key takes a man up it
		mi.name = "Ladder%d" % roundi(x)
		ladders.add_child(mi)
		mi.position = l
		mi.rotation.y = atan2(dir.x, dir.z)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd works:108")
	return holder


static func set_ladders(root: Node3D, on: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var l := root.get_node_or_null(^"Ladders") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd set_ladders:113")
	if l != null:
		l.visible = on


## The trebuchet and the ram, or the char a sally left of them.
static func set_engines(root: Node3D, whole: bool) -> void:
	var zzt := Time.get_ticks_usec()
	if bool(root.get_meta(&"engines", true)) == whole:
		return
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd set_engines:121")
	root.set_meta(&"engines", whole)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd set_engines:122")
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
	var zzt := Time.get_ticks_usec()
	if root == null or int(root.get_meta(&"breaches", -1)) == n:
		return
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd set_breaches:139")
	root.set_meta(&"breaches", n)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd set_breaches:140")
	var holder := root.get_node_or_null(^"Breaches") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd set_breaches:141")
	if holder == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd set_breaches:143")
	for c: Node in holder.get_children():
		c.queue_free()
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd set_breaches:145")
	var gone := BREACH_RUN.slice(0, n)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd set_breaches:146")
	var works_n := root.get_node_or_null(^"Works")
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd set_breaches:147")
	if works_n != null:
		for run: Node in works_n.get_children():
			var open := int(run.get_meta(&"run", 99)) in gone
			(run as Node3D).visible = not open
			for b: Node in run.get_children():
				if b is StaticBody3D:
					(b as StaticBody3D).collision_layer = 0 if open else 1        # PropSolids' own layer
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd set_breaches:154")
	var side := Vector3(dir.z, 0.0, -dir.x)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd set_breaches:155")
	for i in mini(n, BREACH_RUN.size()):
		var p := wall + side * (RUN_M * float(BREACH_RUN[i])) + dir * 1.2
		p.y = _low(ground, p, 0.8)
		_model(holder, "rubble", p, float(i) * 1.7, "Rubble%d" % i)


## What a siege leaves (ValleySiege.aftermath): the works with their breaches, stakes and a cold camp's tent; where the
## town was taken, a cart with a broken bed and the besiegers' stores before the gate as well.
static func ruins(owner_node: Node3D, wall: Vector3, dir: Vector3, breaches: int, taken: bool, ground: Callable, clear: Callable) -> Node3D:
	var zzt := Time.get_ticks_usec()
	var root := Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd ruins:165")
	root.name = "SiegeRuins"
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd ruins:166")
	owner_node.add_child(root)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd ruins:167")
	var holder := Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd ruins:168")
	holder.name = "Breaches"
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd ruins:169")
	root.add_child(holder)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd ruins:170")
	works(root, wall, dir, ground, clear)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd ruins:171")
	set_breaches(root, breaches, wall, dir, ground)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd ruins:172")
	var side := Vector3(dir.z, 0.0, -dir.x)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd ruins:173")
	var rows: Array = [["palisade", dir * 37.0 + side * 3.0, 0.4], ["palisade", dir * 38.0 - side * 4.5, -0.5], ["camp_tent", dir * 45.0 + side * 9.0, 2.2]]
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd ruins:174")
	if taken:
		rows.append_array([["cart_body_raided", dir * 6.0 + side * 3.5, 0.9], ["barrel", dir * 5.0 - side * 2.4, 0.0], ["sack", dir * 4.2 - side * 1.5, 1.0]])
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd ruins:176")
	for r: Array in rows:
		var p: Vector3 = wall + (r[1] as Vector3)
		if not bool(clear.call(p.x, p.z)) or not AiVoxelModels.has_model(String(r[0])):
			continue
		p.y = _low(ground, p, 0.8)
		_model(root, String(r[0]), p, atan2(dir.x, dir.z) + float(r[2]), String(r[0]))
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd ruins:182")
	return root


# ------------------------------------------------------------------ shared camp pieces (sellswords' camp, muster field)

## A banner on a pole at `at` (ground level), the cloth facing `yaw`: the ready cloth nearest `cloth`.
static func camp_banner(parent: Node3D, at: Vector3, yaw: float, cloth: Color, nm: String = "Banner") -> Node3D:
	var zzt := Time.get_ticks_usec()
	var model := "banner_grey"
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd camp_banner:190")
	if cloth.r > cloth.b * 1.5:
		model = "banner_red"
	elif cloth.b > cloth.r * 1.3:
		model = "banner_blue"
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd camp_banner:194")
	return _model(parent, model, at, yaw, nm)


## A tent at `at` (ground level), its mouth to `yaw`.
static func camp_tent(parent: Node3D, at: Vector3, yaw: float, nm: String = "Tent") -> MeshInstance3D:
	var zzt := Time.get_ticks_usec()
	return _model(parent, "camp_tent", at, yaw, nm)


## A standing figure in kit (the same body the war band and the battle use: NpcAssembler look on an EncounterActor),
## placed at `at` facing `yaw`; no collider, no brain. Tick it with `encounter_tick` to keep its idle pose.
static func figure(parent: Node3D, nm: String, look_seed: int, gear_kit: String, archetype: String, tier: String, shield: String,
		at: Vector3, yaw: float) -> EncounterActor:
	var zzt := Time.get_ticks_usec()
	var style := ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd figure:207")
	var look: NpcLook = NpcAssembler.look_for({
		person_seed = look_seed, lineage_seed = look_seed / 3, culture = &"hearthfolk", role = &"guard",
		gear_kit = StringName(gear_kit), wealth = &"common", sex = &"f" if (look_seed & 3) == 1 else &"m", age_band = &"adult",
	}, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "low"})
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd figure:211")
	var actor := EncounterActor.new()
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd figure:212")
	actor.name = nm
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd figure:213")
	actor.encounter_id = nm
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd figure:214")
	parent.add_child(actor)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd figure:215")
	actor.setup_fighter(NpcAssembler.build_rig_desc(look), style, archetype, tier, shield, AiData.key_id("figure:" + nm))
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd figure:216")
	actor.collision_layer = 0
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd figure:217")
	actor.place(at, yaw)
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd figure:218")
	actor.at_peace(true, true)                           # the captain, the serjeant, a levy: they stand, they do not fight
	zzt = LoadTrace.zz(zzt, "valley_siege_props.gd figure:219")
	return actor
