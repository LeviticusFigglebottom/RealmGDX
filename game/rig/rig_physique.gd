class_name RigPhysique
extends RefCounted
## The proportions of a person: the one place that says how long a leg is.
##
## The builders (VillagerBuilder, HeroBuilder, VillagerBodyBuilder, GearLayers) and the sculptor's recipes draw on a
## squat board: 26 rows high, the head seven of them, the legs eight, the arm five and a half from shoulder to fist.
## apply() turns such a description into a body of human proportions: it moves the joints and gives every part the
## scale that fits it between them, the same for left and right. Dims in a look, saved characters and cultures keep
## their meaning (a taller look is a taller person); nobody re-draws anything.
##
##   adult   about 6.2 heads tall; crotch 47 % of the height, knee 27 %; fingertips at mid-thigh; a hand 3/4 of a face
##   child   about 5 heads tall, crotch 44 %, narrow straight trunk
##
## What apply() adds to a description: `joints` (now the true ones), `design` {bone: Vector3} (the board's, relative to
## the root), `physique` (the numbers below), and `scale` on every part. part_mesh() / part_box() are the only right way
## to turn a part into a mesh or a box.

const S := 1.0 / 16.0
const REF_H := 26.0
## The average grown man in voxels, feet at 0 (apply() gives him exactly this); pose authoring measures against it.
const REF := {shoulder = Vector3(3.85, 20.35, 0.3), torso = 15.6, upper = 4.4, lower = 3.9, fist = 1.17, hip = 13.0}
## Wrist joint to the centre of the closed fist, in voxels: the grip. Along the hand bone's -y; the grip runs along z.
const FIST := 1.17
const HAND := 0.78                 # a hand against the one drawn on the board
const HEAD := 0.67
const ARM := 0.86                  # girth of an arm


## Peoples differ: [height, breadth].
const PEOPLES := {"fjordfolk": [1.03, 1.03], "forgefolk": [0.925, 1.10], "hedgefolk": [0.94, 0.97], "canopy_kin": [0.985, 0.98], "steppe_riders": [0.98, 1.03], "wellfolk": [1.01, 0.97], "clanfolk": [1.02, 1.03], "imperial": [0.99, 1.0], "fenfolk": [1.02, 0.99]}


## What is a person's own about the body, from the look's seed, people and calling: {tall, broad (shoulders), limb (girth),
## stout -1 gaunt .. 1.2 fat, stoop degrees}. The look's words (height, width, belly) are the measure it varies.
static func own(look: NpcLook) -> Dictionary:
	var sd := absi(look.seed)
	var age := String(look.recipe.get(&"age_band", "adult"))
	var role := String(look.recipe.get(&"role", ""))
	var r := func(salt: int) -> float: return FigureFaces.roll(sd, salt) + FigureFaces.roll(sd, salt + 50) - 1.0
	var folk: Array = PEOPLES.get(String(look.recipe.get(&"culture", "")), [1.0, 1.0])
	var grown := age != "child"
	var o := {tall = lerpf(1.0, float(folk[0]), 1.0 if grown else 0.4) * (1.0 + float(r.call(700)) * (0.065 if grown else 0.03)), broad = float(folk[1]) * (1.0 + float(r.call(701)) * 0.08), limb = 1.0 + float(r.call(702)) * 0.06, stout = 0.0, stoop = 0.0}
	var tw := int(look.dim(&"tw", 11))
	o.stout = 0.7 if bool(look.dim(&"belly", false)) else (0.25 if tw >= 13 else (-0.4 if tw <= 9 and grown else 0.0))
	o.stout = float(o.stout) + float(r.call(703)) * 0.45
	if grown and float(o.stout) > -0.2 and not role in ["beggar", "guard"] and FigureFaces.roll(sd, 704) < (0.16 if role in ["innkeeper", "baker", "merchant", "noble", "ruler"] else 0.05):
		o.stout = 1.15                       # the fat ones, and there are not many
	if role == "beggar" or (String(look.recipe.get(&"wealth", "")) == "poor" and FigureFaces.roll(sd, 705) < 0.3):
		o.stout = minf(o.stout, -0.55)
	if role in ["smith", "guard", "miner", "woodcutter"]:
		o.broad = float(o.broad) * 1.05
		o.limb = float(o.limb) * 1.02
		o.stout = clampf(o.stout, -0.2, 0.8)
	if age == "elder":
		o.tall = float(o.tall) * 0.975
		o.limb = float(o.limb) * 0.93
		o.stoop = 4.0 + 9.0 * FigureFaces.roll(sd, 706)
	elif grown:
		o.stoop = [0.0, 0.0, -3.0, 5.0, 8.0, -1.0, 2.0][int(FigureFaces.roll(sd, 707) * 7.0) % 7]
		if role == "beggar":
			o.stoop = 11.0
		elif role in ["guard", "noble", "ruler"]:
			o.stoop = -3.0
	o.limb = float(o.limb) * (minf(float(o.tall), 1.0))          # short arms as thick as long ones could not fold
	o.limb = float(o.limb) * (1.0 + maxf(o.stout, -0.6) * 0.06)
	o.stout = clampf(o.stout, -0.9, 1.2)
	return o


## rd: a RigParts.describe() of a standing villager or hero. Returns it. `own`: what is this person's own (own()).
static func apply(rd: Dictionary, sex := "m", age := "adult", mine := {}) -> Dictionary:
	if not mine.is_empty():
		rd.height = float(rd.height) * float(mine.tall)
	var root: Vector3 = rd.root
	var d := {}
	for b: StringName in rd.joints:
		d[b] = (rd.joints[b] as Vector3) - root
	var child := age == "child"
	var fem := sex == "f"
	var h := float(rd.height) / S
	var ty := (d[&"hips"] as Vector3).y - 1.0
	var tt := (d[&"head"] as Vector3).y
	var k := h / REF_H
	var wide := lerpf(1.0, k, 0.5)
	# longer or shorter legs than usual in the look stay so, gently
	var lk := _long(ty, tt)
	# a tall person's head is larger, but not by as much as the person
	var big := lerpf(1.0, k, 0.5 if mine.is_empty() else 0.72) if not child else float(mine.get("tall", 1.0))
	var neck := h - (4.6 if child else 4.7 * big)
	var hip := h * _hip(age) * lk * (1.012 if age == "elder" and not mine.is_empty() else 1.0)
	var knee := h * (0.265 if child else 0.27) * lk
	var ankle := h * _ankle(age)
	var hips := hip + 0.9 * k
	var torso := hips + 1.7 * k
	var sh := neck - 0.95 * k
	var el := sh - h * 4.4 / REF_H
	var wr := el - h * 3.9 / REF_H
	var gx := (0.78 if child else (0.72 if fem else 0.74)) * wide
	var gz := (0.85 if child else 0.8) * wide
	var half := ((d[&"upper_arm_l"] as Vector3).x - (d[&"upper_arm_r"] as Vector3).x) * 0.5
	var half_n := half * (0.68 if child else (0.65 if fem else 0.70)) * wide * float(mine.get("broad", 1.0))
	var lx := ((d[&"upper_leg_l"] as Vector3).x - (d[&"upper_leg_r"] as Vector3).x) * 0.5
	var hand := HAND * (0.92 if fem or child else 1.0)
	var j := {&"hips": Vector3(0, hips, 0), &"torso": Vector3(0, torso, 0), &"head": Vector3(0, neck, 0)}
	for side: float in [-1.0, 1.0]:
		var s := "_r" if side < 0.0 else "_l"
		j[StringName("upper_arm" + s)] = Vector3(side * half_n, sh, 0.3)
		j[StringName("lower_arm" + s)] = Vector3(side * half_n, el, 0.3)
		j[StringName("hand" + s)] = Vector3(side * half_n, wr, 0.3)
		j[StringName("upper_leg" + s)] = Vector3(side * lx * gx, hip, 0)
		j[StringName("lower_leg" + s)] = Vector3(side * lx * gx, knee, 0)
		j[StringName("foot" + s)] = Vector3(side * lx * gx, ankle, 0)
	# the parts between them
	var arm := ARM * wide * float(mine.get("limb", 1.0))
	var seg := func(a: StringName, b: StringName) -> float:
		return ((j[a] as Vector3).y - (j[b] as Vector3).y) / maxf((d[a] as Vector3).y - (d[b] as Vector3).y, 0.5)
	var sc := {&"head": Vector3.ONE * HEAD * big,
		&"torso": Vector3(gx, seg.call(&"head", &"torso"), gz), &"hips": Vector3(gx, seg.call(&"torso", &"hips"), gz)}
	for s: String in ["_r", "_l"]:
		var ua := StringName("upper_arm" + s)
		var la := StringName("lower_arm" + s)
		var ha := StringName("hand" + s)
		var ul := StringName("upper_leg" + s)
		var ll := StringName("lower_leg" + s)
		var ft := StringName("foot" + s)
		sc[ua] = Vector3(arm, seg.call(ua, la), arm)
		sc[la] = Vector3(arm, seg.call(la, ha), arm)
		sc[ha] = Vector3.ONE * hand
		sc[ul] = Vector3(gx, seg.call(ul, ll), gz)
		sc[ll] = Vector3(gx, seg.call(ll, ft), gz)
		sc[ft] = Vector3(gx * 1.05, ankle / maxf((d[ft] as Vector3).y, 0.5), 1.08 * wide)
	for b: StringName in rd.parts:
		rd.parts[b]["scale"] = sc.get(b, Vector3.ONE)
	for n: StringName in rd.sockets:
		var sd: Array = rd.sockets[n]
		var b: StringName = sd[0]
		rd.sockets[n] = [b, root + (j[b] as Vector3) + ((sd[1] as Vector3) - root - (d[b] as Vector3)) * (sc[b] as Vector3)]
	rd.eye = root + (j[&"head"] as Vector3) + ((rd.eye as Vector3) - root - (d[&"head"] as Vector3)) * (sc[&"head"] as Vector3)
	var world := {}
	for b: StringName in j:
		world[b] = root + (j[b] as Vector3)
	rd.joints = world
	rd.design = d
	# how far the hips drop for a bend authored on the board's legs
	rd.leg_k = legs(ty, tt, h, age, (d[&"upper_leg_l"] as Vector3).y - (d[&"foot_l"] as Vector3).y).y
	rd.physique = {
		broad = float(mine.get("broad", 1.0)),
		neck_k = wide / big,          # the neck is the head's but its collar the trunk's, and a tall man's head has not grown with him
		h = h, gx = gx, gz = gz, arm = arm, hand = hand, head = (sc[&"head"] as Vector3).x, foot = sc[&"foot_l"],
		half = half, half_n = half_n, arm_z = [(d[&"hand_l"] as Vector3).z, 0.3], neck = [tt, neck], wrist = [(d[&"hand_l"] as Vector3).y, wr],
		# heights on the board -> heights on the body: along the trunk and legs, and along the arms
		ys = [[0.0, 0.0], [(d[&"foot_l"] as Vector3).y, ankle], [(d[&"lower_leg_l"] as Vector3).y, knee], [(d[&"upper_leg_l"] as Vector3).y, hip],
			[ty + 1.0, hips], [ty + 3.0, torso], [tt - 1.6, neck - 1.35 * k], [tt, neck], [tt + 8.0, neck + 8.0 * HEAD * big]],
		arms = [[(d[&"hand_l"] as Vector3).y - 2.0, wr - 2.0], [(d[&"hand_l"] as Vector3).y, wr], [(d[&"lower_arm_l"] as Vector3).y, el], [tt - 1.65, sh - 0.95 * k], [tt + 1.0, sh + 1.2 * k]],
	}
	return rd


static func _hip(age: String) -> float:
	return 0.475 if age == "child" else 0.5


static func _ankle(age: String) -> float:
	return 0.055 if age == "child" else 0.05


static func _long(ty: float, tt: float) -> float:
	return clampf(lerpf(1.0, (ty / tt) / (8.0 / 18.0), 0.4), 0.95, 1.05)


## (height of the hip joint in voxels, leg_k) for the board's hem row ty, neck row tt and hip-to-ankle length `board`.
static func legs(ty: float, tt: float, h: float, age: String, board: float) -> Vector2:
	var hip := h * _hip(age) * _long(ty, tt)
	return Vector2(hip, (hip - h * _ankle(age)) / maxf(board, 1.0))


## A height on the board turned into one on the body, by knots [[board, body], ...].
static func along(knots: Array, y: float) -> float:
	var n := knots.size()
	var i := 0
	while i + 2 < n and y > float(knots[i + 1][0]):
		i += 1
	var a: Array = knots[i]
	var b: Array = knots[i + 1]
	return lerpf(a[1], b[1], (y - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001))


## The mesh of one part in its bone's space, metres. Main thread only: a scaled part is read back from the renderer.
static func part_mesh(part: Dictionary, cell := S) -> ArrayMesh:
	var v: VoxelVolume = part.volume
	var sz := v.get_size()
	var m: ArrayMesh = v.build_mesh(Vector2i.ZERO, Vector2i(sz.x, sz.z), cell, part.offset)
	var sc: Vector3 = part.get("scale", Vector3.ONE)
	if sc == Vector3.ONE or not is_instance_valid(m):
		return m
	var out := ArrayMesh.new()
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for k in vs.size():
			vs[k] = _scaled(vs[k], sc)
		a[Mesh.ARRAY_VERTEX] = vs
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_name(i, m.surface_get_name(i))
		out.surface_set_material(i, m.surface_get_material(i))
	return out


## The box of part_mesh(), without reading anything back from the renderer: workers may ask.
static func mesh_box(part: Dictionary) -> AABB:
	var v: VoxelVolume = part.volume
	var sz: Vector3i = v.get_size()
	var m: ArrayMesh = v.build_mesh(Vector2i.ZERO, Vector2i(sz.x, sz.z), S, part.offset)
	if not is_instance_valid(m):
		return AABB()
	var box: AABB = m.get_aabb()
	var sc: Vector3 = part.get("scale", Vector3.ONE)
	var a: Vector3 = _scaled(box.position, sc)
	return AABB(a, _scaled(box.end, sc) - a)


## A box given in a part's own voxels (the whole part by default, without its empty bottom layer), in metres in bone space.
static func part_box(part: Dictionary, lo := Vector3(0, 1, 0), hi := Vector3.INF) -> AABB:
	var sc: Vector3 = part.get("scale", Vector3.ONE)
	if hi == Vector3.INF:
		hi = Vector3((part.volume as VoxelVolume).get_size())
	var a := _scaled((part.offset as Vector3) + lo, sc)
	return AABB(a * S, (_scaled((part.offset as Vector3) + hi, sc) - a) * S)


## A limb is stretched from its joint down; what sits above the joint (a shoulder plate, the top of a thigh) is not.
static func _scaled(p: Vector3, sc: Vector3) -> Vector3:
	return Vector3(p.x * sc.x, p.y * (sc.y if p.y < 0.0 else minf(sc.y, 1.0)), p.z * sc.z)


## Where a blow lands on this bone: the body a player sees, not the board's block with its skirts and belt.
static func hurt_box(bone: StringName, part: Dictionary) -> AABB:
	var b := part_box(part)
	if bone in [&"torso", &"hips"]:
		var body := AABB(Vector3(-3.7, -2.0, -2.1) * S, Vector3(7.4, 12.0, 4.6) * S)
		return b.intersection(body).grow(0.005)
	if String(bone).begins_with("upper_arm"):
		b = b.merge(AABB(Vector3(b.position.x, 0.0, b.position.z), Vector3(b.size.x, 0.8 * S, b.size.z)))     # the round of the shoulder
	return b.grow(0.01)
