class_name AiProps
extends RefCounted
## Held tools and seat furniture for the valley's people. Every prop is a voxel model from
## data/ai/voxel_props.json (AiVoxelModels): one mesh, the rig material, so twelve tankards are one draw call
## and the lantern's flame is glow voxels in the same surface. Benches, stools and tables for the whole town
## are merged into one mesh.

const S := 1.0 / 16.0
## Schedule prop ids (data/ai/belorgard_schedules.json) -> model names, where they differ.
const ALIAS := {&"lantern_glow": &"lantern"}


static func material() -> Material:
	var _qt := ValleyLife.QB()
	var _qr: Material = material_q5()
	ValleyLife.QE("ai_props.material", _qt)
	return _qr


static func material_q5() -> Material:
	return RigBake.material()


## Drop the shared resources (scene teardown, so nothing outlives the run).
static func clear_cache() -> void:
	var _qt := ValleyLife.QB()
	clear_cache_q5()
	ValleyLife.QE("ai_props.clear_cache", _qt)


static func clear_cache_q5() -> void:
	AiVoxelModels.clear_cache()


static func mesh_for(kind: StringName) -> ArrayMesh:
	var _qt := ValleyLife.QB()
	var _qr: ArrayMesh = mesh_for_q5(kind)
	ValleyLife.QE("ai_props.mesh_for", _qt)
	return _qr


static func mesh_for_q5(kind: StringName) -> ArrayMesh:
	return AiVoxelModels.mesh(String(ALIAS.get(kind, kind)))


## A node to hang on a hand socket (origin = the fist, +z out of the fist). Props cast no shadow: at this size
## the shadow is noise and each would cost up to four more draw calls.
static func make_prop(kind: StringName) -> Node3D:
	var _qt := ValleyLife.QB()
	var _qr: Node3D = make_prop_q5(kind)
	ValleyLife.QE("ai_props.make_prop", _qt)
	return _qr


static func make_prop_q5(kind: StringName) -> Node3D:
	var n := _make(kind)
	if n != null and TAKES_OFF.has(kind):
		n.set_meta(&"takes_off", TAKES_OFF[kind])
	return n


## (people lane) Who has one of these in his hands does not wear another: the worn part it hides (FigureOps.EXTRA).
const TAKES_OFF := {&"hoe": &"worn_tool", &"scythe": &"worn_tool", &"hammer": &"worn_hammer"}


static func _make(kind: StringName) -> Node3D:
	var _qt := ValleyLife.QB()
	var _qr: Node3D = _make_q5(kind)
	ValleyLife.QE("ai_props._make", _qt)
	return _qr


static func _make_q5(kind: StringName) -> Node3D:
	if kind == &"spear":
		return _spear()
	if kind == &"sack":
		return _sack()
	var mi := AiVoxelModels.make(String(ALIAS.get(kind, kind)))
	if mi == null:
		return null
	mi.name = "Prop_" + String(kind)
	if not FIT.has(kind):
		return mi
	# A worked tool: its head out of the little-finger side of the fist (toward the ground before a bent arm), a haft a
	# fist can close on, and a place for the other hand (VoxelRig's "GripL", used when the pose carries gear_ik).
	var fit: Dictionary = FIT[kind]
	if fit.has("size"):
		mi.scale = Vector3.ONE * float(fit["size"])
	if kind == &"ledger":
		# (people lane) An open book lies on the palm and along the forearm, reaching from the thumb side across the body:
		# its covers face the palm (hand -x), its length runs back past the little finger (hand -z), its width along the
		# forearm. The clerk's tally pose (ResidentPoses) holds it so.
		mi.basis = Basis(Vector3(0, -1, 0), Vector3(-1, 0, 0), Vector3(0, 0, -1)) * Basis.from_scale(Vector3.ONE * float(fit.get("size", 1.0)))
	if bool(fit.get("hang", false)):
		var plumb := Node3D.new()
		plumb.name = mi.name
		plumb.set_script(HANGING)
		mi.name = "Mesh"
		plumb.add_child(mi)
		return plumb
	if fit.has("size"):
		return mi
	var holder := Node3D.new()
	holder.name = mi.name
	mi.name = "Mesh"
	var down := bool(fit.get("down", false))
	holder.basis = Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)) if down else Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))
	var thin := float(fit.get("thin", 1.0))
	var in_hand := Basis(Vector3.RIGHT, PI) if down else Basis.IDENTITY
	in_hand = in_hand * Basis(Vector3(0, 0, 1), deg_to_rad(float(fit.get("roll", 0.0))))
	mi.basis = holder.basis.inverse() * in_hand * Basis.from_scale(Vector3(thin, thin, float(fit.get("long", 1.0))))
	mi.position = Vector3(0.0, -float(fit.get("up", 0.0)), 0.0)
	holder.add_child(mi)
	if fit.has("grip_l"):
		var g := Node3D.new()
		g.name = "GripL"
		g.position = Vector3(0.0, float(fit["grip_l"]), 0.0)
		holder.add_child(g)
		holder.set_meta(&"grip_l_y", float(fit["grip_l"]))
	return holder


## How a worked tool sits in the hands. `down`: the head leaves the fist on the little-finger side. `thin`: the haft's
## thickness against the model's whole voxel (6 cm, more than a fist closes on; hammer, hoe and scythe are cut at
## 1/64 m to their true size and need none). `grip_l`: where the other hand takes
## the haft, metres from the fist toward the head (less than 0: behind the fist, toward the butt). `roll`: turned about the haft (degrees). `up`: the fist takes the haft this much nearer the head than the
## model's origin (metres), so the head is at the ground and not in it. `size`: the whole model against
## its data (a tankard was the size of a head). `hang`: it hangs plumb from the fist (HangingProp).
const HANGING := preload("res://ai/hanging_prop.gd")
const FIT := {
	&"tankard": {size = 0.42},
	&"ledger": {size = 1.0},
	&"lantern": {size = 0.55, hang = true},
	&"pail": {size = 0.45, hang = true},
	&"broom": {down = true, thin = 0.6, grip_l = 0.46, up = 0.5},
	&"hoe": {down = true, grip_l = -ResidentPoses.HOE_HANDS / 16.0, roll = 90.0},
	&"scythe": {down = true, grip_l = 0.44, up = 0.375, roll = 90.0},
	&"hammer": {},
	&"poker": {thin = 0.6},
	&"staff": {thin = 0.6},
}


## The sack goes over the shoulder (back_sack.gd puts it on the back each frame).
static func _sack() -> Node3D:
	var _qt := ValleyLife.QB()
	var _qr: Node3D = _sack_q5()
	ValleyLife.QE("ai_props._sack", _qt)
	return _qr


static func _sack_q5() -> Node3D:
	var mi := AiVoxelModels.make("sack")
	if mi == null:
		return null
	var out := Node3D.new()
	out.name = "Prop_sack"
	out.set_script(preload("res://ai/back_sack.gd"))
	var belly := Node3D.new()
	belly.name = "Belly"
	mi.name = "Mesh"
	var box := mi.mesh.get_aabb() if mi.mesh != null else AABB()
	mi.position = -box.get_center()
	belly.add_child(mi)
	out.add_child(belly)
	var neck := MeshInstance3D.new()
	neck.name = "Neck"
	var bm := BoxMesh.new()
	bm.size = Vector3(1.0, 1.0 / AiVoxelModels.S, 0.9) * AiVoxelModels.S
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#84745a")
	mat.roughness = 1.0
	bm.material = mat
	neck.mesh = bm
	neck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.add_child(neck)
	out.set(&"sack", belly)
	out.set(&"neck", neck)
	var neck2 := neck.duplicate() as MeshInstance3D
	out.add_child(neck2)
	out.set(&"neck2", neck2)
	return out


## The watch carry the armoury's own ash spear: the prop's shaft was a whole voxel thick, more than a fist can close on.
const SPEAR_BUTT_M := 0.92         # the butt hangs this far below the fist, just clear of the ground


static func _spear() -> Node3D:
	var _qt := ValleyLife.QB()
	var _qr: Node3D = _spear_q5()
	ValleyLife.QE("ai_props._spear", _qt)
	return _qr


static func _spear_q5() -> Node3D:
	var sp := VoxelGear.build_weapon("ash_spear", "iron")
	sp.name = "Prop_spear"
	var mi := sp.get_node("Mesh") as MeshInstance3D
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = -SPEAR_BUTT_M - mi.mesh.get_aabb().position.z
	return sp


## One merged mesh for every seat, table and standing good the AI places. `seats`: [{pos: Vector3, yaw, kind}],
## `tables`: [{pos: Vector3, yaw, size: Vector2}], `goods`: [{model, pos: Vector3, yaw}]. Seat tops are 7 voxels
## high (SCALE.md bench, NpcAssembler.apply_posture). Nothing is stretched: a table longer than the model is two or
## three of them end to end, so the boards keep their width.
static func build_furniture(seats: Array, tables: Array, goods: Array = []) -> ArrayMesh:
	var _qt := ValleyLife.QB()
	var _qr: ArrayMesh = build_furniture_q5(seats, tables, goods)
	ValleyLife.QE("ai_props.build_furniture", _qt)
	return _qr


static func build_furniture_q5(seats: Array, tables: Array, goods: Array = []) -> ArrayMesh:
	return AiVoxelModels.merged(furniture_placements(seats, tables, goods))


## The same seats, tables and goods as [{model, xf: Transform3D}] (one entry per model drawn).
static func furniture_placements(seats: Array, tables: Array, goods: Array = []) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = furniture_placements_q5(seats, tables, goods)
	ValleyLife.QE("ai_props.furniture_placements", _qt)
	return _qr


static func furniture_placements_q5(seats: Array, tables: Array, goods: Array = []) -> Array:
	var placements: Array = []
	for s_v: Variant in seats:
		var s := s_v as Dictionary
		# The sitter's hips rest 3 voxels behind where they stand (the rig's sit pose), so the plank sits there.
		var xf := Transform3D(Basis(Vector3.UP, float(s["yaw"])), s["pos"] as Vector3) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -3.0 * S))
		placements.append({"model": "stool" if String(s.get("kind", "bench")) == "stool" else "bench", "xf": xf})
	var base := AiVoxelModels.size_m("table")
	for t_v: Variant in tables:
		var t := t_v as Dictionary
		var sz := t["size"] as Vector2
		var n := clampi(int(round(sz.x / maxf(base.x, 0.01))), 1, 3)
		var bas := Basis(Vector3.UP, float(t["yaw"]))
		for i in n:
			var along := (float(i) - float(n - 1) * 0.5) * base.x
			placements.append({"model": "table", "xf": Transform3D(bas, (t["pos"] as Vector3) + bas * Vector3(along, 0.0, 0.0))})
	for g_v: Variant in goods:
		var g := g_v as Dictionary
		placements.append({"model": String(g["model"]), "xf": Transform3D(Basis(Vector3.UP, float(g.get("yaw", 0.0))), g["pos"] as Vector3)})
	return placements


## A static body with one box per placement, the model's own bounds, on collision layer 1 (world): the third-person
## camera's probe sees layer 1 only, so the boom shortens in front of a table or a bench instead of putting the lens
## inside it (round three, item 4), and nobody walks through the furniture. Mask 0: it never looks for anything.
static func build_colliders(placements: Array, body_name := "FurnitureColliders") -> StaticBody3D:
	var _qt := ValleyLife.QB()
	var _qr: StaticBody3D = build_colliders_q5(placements, body_name)
	ValleyLife.QE("ai_props.build_colliders", _qt)
	return _qr


static func build_colliders_q5(placements: Array, body_name := "FurnitureColliders") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = 1
	body.collision_mask = 0
	var shapes: Dictionary = {}       # model -> [BoxShape3D, centre]
	var n := 0
	for p_v: Variant in placements:
		var p := p_v as Dictionary
		var model := String(p.get("model", ""))
		if not shapes.has(model):
			var me := AiVoxelModels.mesh(model)
			if me == null:
				continue
			var bb := me.get_aabb()
			var box := BoxShape3D.new()
			box.size = Vector3(maxf(bb.size.x, 0.05), maxf(bb.size.y, 0.05), maxf(bb.size.z, 0.05))
			shapes[model] = [box, bb.get_center()]
		var sh: Array = shapes[model]
		var xf: Transform3D = p["xf"]
		var cs := CollisionShape3D.new()
		cs.name = "Box%d_%s" % [n, model]
		cs.shape = sh[0] as BoxShape3D
		cs.transform = Transform3D(xf.basis, xf * (sh[1] as Vector3))
		body.add_child(cs)
		n += 1
	return body
