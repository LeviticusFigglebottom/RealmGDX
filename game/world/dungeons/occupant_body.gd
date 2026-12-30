class_name OccupantBody
extends RefCounted
## P3 combat-feel: how a barrow occupant is drawn. One mesh and one multimesh per species, as before (2 draws at most),
## but each rig part keeps its joint in the mesh and turns about it in the vertex shader (occupant_body.gdshader), so
## the dead swing the sword arm instead of tipping over like a statue, walk instead of sliding, and fall properly: a
## skeleton's bones come apart and drop, flesh goes over backward, a spider rolls and curls.
##
## The strike is timed to the rules, not the other way round: the last STRIKE_S of a wind-up IS the strike, so the
## weapon is on the hero in the frame the blow is decided (hold_t reaches 0: DungeonBestiary), the hit-stop holds that
## pose, and the follow-through and the step back come after.

const STRIKE_S := 0.15            # the strike's length, ending on the blow
const FOLLOW_S := 0.12            # the weapon runs on this long after it
const FALL_S := {"skeleton": 0.85, "giant_spider": 0.7, "goblin_tribe": 0.55}
const PLAN := {"skeleton": 0, "goblin_tribe": 1, "giant_spider": 2}
const PARTS := {"body": 0, "cephalo": 0, "head": 1, "arm_l": 2, "arm_r": 3, "leg_l": 4, "leg_r": 5, "abdomen": 6}
## Weapon-arm angles (rad; negative lifts forward and up), the trunk's coil and the weapon's reach past the body's
## middle at the moment of the blow (m): what the step in has to make up.
const ARM := {
	"skeleton": {"back": -2.0, "hit": 0.25, "end": 1.0, "reach": 0.92, "coil": 0.6, "stride": 0.52},
	"goblin_tribe": {"back": -1.9, "hit": 0.35, "end": 0.9, "reach": 0.72, "coil": 0.5, "stride": 0.36},
	"giant_spider": {"back": -0.85, "hit": 0.30, "end": 0.42, "reach": 1.05, "coil": 0.0, "stride": 0.5},
}
const STEP_MAX_M := 0.75
## Stage four, round five: a blow comes from a side (combat.style = directional reads it; both styles see it). [arm, out, twist]
## at the coil, at the meeting and at the end: `arm` as above, `out` lifts the weapon arm away from the body (below 0 across it),
## `twist` turns the trunk. Their weapon is in the LEFT hand, so &"left" is the plain cut and &"right" the backhand.
const SIDES := {
	&"left": [[-0.55, 1.25, 0.85], [-1.25, 0.30, -0.35], [-1.00, -0.35, -0.95]],
	&"right": [[-1.15, -0.65, -0.90], [-1.30, 0.05, 0.05], [-0.95, 0.95, 0.75]],
}


## Which side its next blow comes from: the plain cut, the backhand or over the head, the same every time a journey is replayed.
static func side_of(rec: Dictionary, blow: int) -> StringName:
	if float((ARM.get(String(rec.species), {}) as Dictionary).get("coil", 0.0)) <= 0.0:   # no weapon arm to coil: it has no sides
		return &""
	var h := hash("%s/%d" % [String(rec.id), blow]) % 10
	return &"left" if h < 4 else (&"right" if h < 7 else &"overhead")


static func material(sid: String, glow: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://world/dungeons/occupant_glow.gdshader" if glow else "res://world/dungeons/occupant_body.gdshader")
	m.set_shader_parameter(&"plan", int(PLAN.get(sid, 1)))
	return m


## The rig's parts in one mesh: a body surface and a glow surface, each vertex carrying its part's joint.
static func bake(rig: Dictionary) -> ArrayMesh:
	var tmp := MonsterRigBuilder.spawn_rig(rig, null, null, null, true)
	if not is_instance_valid(tmp):
		return null
	var sid := String(rig.get("species_id", ""))
	var acc := [_empty(), _empty()]
	var stack: Array = [[tmp, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var it: Array = stack.pop_back()
		var n := it[0] as Node3D
		var xf: Transform3D = it[1]
		var part := int(PARTS.get(String(n.name), 0))
		if String(n.name).begins_with("leg_") and String(n.name).trim_prefix("leg_").is_valid_int():
			part = 10 + int(String(n.name).trim_prefix("leg_"))
		for ch: Node in n.get_children():
			if not (ch is Node3D):
				continue
			var cxf: Transform3D = xf * (ch as Node3D).transform
			if ch is MeshInstance3D and is_instance_valid((ch as MeshInstance3D).mesh):
				var m := (ch as MeshInstance3D).mesh
				for si in m.get_surface_count():
					_append(acc[1 if str(m.surface_get_name(si)) == "glow" else 0], m.surface_get_arrays(si), cxf, xf.origin, part)
			else:
				stack.append([ch, cxf])
	tmp.free()
	if (acc[0].v as PackedVector3Array).is_empty():
		return null
	var out := ArrayMesh.new()
	for k in 2:
		var a: Dictionary = acc[k]
		if (a.v as PackedVector3Array).is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = a.v
		arr[Mesh.ARRAY_NORMAL] = a.n
		arr[Mesh.ARRAY_COLOR] = a.c
		arr[Mesh.ARRAY_CUSTOM0] = a.j
		arr[Mesh.ARRAY_INDEX] = a.i
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		out.surface_set_material(out.get_surface_count() - 1, material(sid, k == 1))
	out.custom_aabb = out.get_aabb().grow(0.8)
	return out


static func _empty() -> Dictionary:
	return {v = PackedVector3Array(), n = PackedVector3Array(), c = PackedColorArray(), j = PackedFloat32Array(), i = PackedInt32Array()}


static func _append(a: Dictionary, src: Array, xf: Transform3D, joint: Vector3, part: int) -> void:
	var v: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = src[Mesh.ARRAY_NORMAL] if typeof(src[Mesh.ARRAY_NORMAL]) != TYPE_NIL else PackedVector3Array()
	var c: PackedColorArray = src[Mesh.ARRAY_COLOR] if typeof(src[Mesh.ARRAY_COLOR]) != TYPE_NIL else PackedColorArray()
	var base: int = (a.v as PackedVector3Array).size()
	var vv: PackedVector3Array = a.v
	var nn: PackedVector3Array = a.n
	var cc: PackedColorArray = a.c
	var jj: PackedFloat32Array = a.j
	var ii: PackedInt32Array = a.i
	for k in v.size():
		vv.append(xf * v[k])
		nn.append((xf.basis * n[k]).normalized() if k < n.size() else Vector3.UP)
		cc.append(c[k] if k < c.size() else Color.WHITE)
		jj.append_array([joint.x, joint.y, joint.z, float(part)])
	if typeof(src[Mesh.ARRAY_INDEX]) != TYPE_NIL:
		for k: int in (src[Mesh.ARRAY_INDEX] as PackedInt32Array):
			ii.append(base + k)
	else:
		for k in v.size():
			ii.append(base + k)
	a.v = vv
	a.n = nn
	a.c = cc
	a.j = jj
	a.i = ii


static func fresh(at: Vector3, yaw: float) -> Dictionary:
	return {"pos": at, "yaw": yaw, "arm": 0.0, "twist": 0.0, "lean": 0.0, "step": 0.0, "phase": 0.0, "go": 0.0, "out": 0.0}


## Advances the drawn body of `rec` toward where the rules have it (`at`, the same frame as the multimesh) and returns
## [Transform3D, Color]: the instance transform and its INSTANCE_CUSTOM. dt 0 (a hit-stop) holds the pose.
## `foe_gap`: centre to centre distance to its quarry (m; INF = none), for the step in. `w` is its wind-up's length.
static func pose(rec: Dictionary, at: Vector3, dt: float, now: float, w: float, foe_gap: float, corpse_s: float) -> Array:
	var sid := String(rec.species)
	var k: Dictionary = ARM.get(sid, ARM["goblin_tribe"])
	if not rec.has("body") or (rec.body as Dictionary).is_empty() or (rec.body.pos as Vector3).distance_to(at) > 1.6:
		rec.body = fresh(at, float(rec.yaw))
	var b: Dictionary = rec.body
	if not bool(rec.alive):
		return _dead(rec, b, dt, now, corpse_s)
	if float(rec.rise_anim_t) >= 0.0:
		# The bones lift, find one another and stand.
		b.pos = at
		b.yaw = float(rec.yaw)
		b.arm = 0.0
		var up := clampf(float(rec.rise_anim_t) / 1.2, 0.0, 1.0)
		return [Transform3D(Basis(Vector3.UP, float(b.yaw)), at), Color(0.0, 0.0, 0.0, 1.0 - smoothstep(0.0, 1.0, up))]
	var striking := float(rec.hold_t) > 0.0 and float(rec.hold_t) <= STRIKE_S and w < 100.0
	var before: Vector3 = b.pos
	if dt > 0.0:
		b.pos = before.lerp(at, 1.0 - exp(-dt * (22.0 if striking else 11.0)))
		b.yaw = lerp_angle(float(b.yaw), float(rec.yaw), 1.0 - exp(-dt * 12.0))
	var moved := Vector2(b.pos.x - before.x, b.pos.z - before.z).length()
	if dt > 0.0:
		b.phase = fmod(float(b.phase) + moved / float(k.stride) * PI, TAU)
		b.go = lerpf(float(b.go), clampf(moved / dt / 1.0, 0.0, 1.0), 1.0 - exp(-dt * 10.0))
	var sided: Array = SIDES.get(StringName(String(rec.get("side", ""))), [])
	var need := clampf(foe_gap - 0.28 - float(k.reach), 0.0, STEP_MAX_M) if foe_gap < 3.5 else 0.2
	if dt > 0.0:
		if striking:
			var s := 1.0 - float(rec.hold_t) / STRIKE_S
			if not b.has("from"):
				b["from"] = [float(b.arm), float(b.twist), float(b.lean), float(b.step), float(b.get("out", 0.0))]
			var f: Array = b["from"]
			var e := pow(s, 1.7)
			b.arm = lerpf(float(f[0]), float(k.hit), e)
			b.twist = lerpf(float(f[1]), -0.55 * float(k.coil), e)
			b.lean = lerpf(float(f[2]), 0.26, e)
			b.step = lerpf(float(f[3]), need, smoothstep(0.0, 1.0, s))
			b["out"] = 0.0
			if not sided.is_empty():
				b.arm = lerpf(float(f[0]), float(sided[1][0]), e)
				b["out"] = lerpf(float(f[4]), float(sided[1][1]), e)
				b.twist = lerpf(float(f[1]), float(sided[1][2]), e)
		elif float(rec.attack_t) >= 0.0:
			b.erase("from")
			var s2 := clampf(float(rec.attack_t) / FOLLOW_S, 0.0, 1.0)
			b.arm = lerpf(float(k.hit), float(k.end), 1.0 - (1.0 - s2) * (1.0 - s2))
			b.twist = lerpf(-0.55 * float(k.coil), -0.8 * float(k.coil), s2)
			b.lean = lerpf(0.26, 0.32, s2)
			if not sided.is_empty():
				b.arm = lerpf(float(sided[1][0]), float(sided[2][0]), s2)
				b["out"] = lerpf(float(sided[1][1]), float(sided[2][1]), s2)
				b.twist = lerpf(float(sided[1][2]), float(sided[2][2]), s2)
		else:
			b.erase("from")
			var arm := 0.0
			var twist := 0.0
			var lean := 0.04 * float(b.go)
			var step := 0.0
			var out := 0.0
			var rate := 5.5
			if float(rec.hold_t) > 0.0 and w < 100.0:
				var u := clampf((w - float(rec.hold_t)) / maxf(w - STRIKE_S, 0.05), 0.0, 1.0)
				arm = float(k.back) + sin(now * 34.0) * 0.03 * u      # held back, shaking with it
				twist = float(k.coil)
				if not sided.is_empty():
					arm = float(sided[0][0]) + sin(now * 34.0) * 0.03 * u
					out = float(sided[0][1])
					twist = float(sided[0][2])
				lean = -0.16
				step = -0.10
				rate = 9.0
			elif String(rec.reel_kind) == "staggered" and float(rec.reel_t) > 0.0:
				arm = 0.45
				twist = sin(now * 5.0) * 0.22
				lean = -0.30
				rate = 12.0
			elif String(rec.reel_kind) == "recover" and float(rec.reel_t) > 0.25:
				arm = float(k.end) * 0.8                             # the weapon hangs where the blow left it: the opening
				twist = -0.5 * float(k.coil)
				lean = 0.18
				rate = 6.0
				if FoeTemper.blown_below(rec):                       # out of breath: bent over it, his shoulders going
					lean = 0.34 + 0.07 * sin(now * 7.0)
					arm = float(k.end)
			var q := 1.0 - exp(-dt * rate)
			b.arm = lerpf(float(b.arm), arm, q)
			b.twist = lerpf(float(b.twist), twist, q)
			b.lean = lerpf(float(b.lean), lean, q)
			b.step = lerpf(float(b.step), step, q)
			b["out"] = lerpf(float(b.get("out", 0.0)), out, q)
	var fwd := Vector3(sin(float(b.yaw)), 0.0, cos(float(b.yaw)))
	var pos: Vector3 = b.pos
	var lean_now := float(b.lean)
	if float(rec.hurt_t) >= 0.0:
		var hurt := sin(clampf(float(rec.hurt_t) / 0.25, 0.0, 1.0) * PI)
		lean_now -= 0.20 * hurt
		pos -= fwd * 0.10 * hurt
	var idle := sin(now * 2.2 + float(rec.uid) * 1.7)
	pos += fwd * float(b.step)
	pos.y += absf(sin(float(b.phase))) * 0.035 * float(b.go) + (idle * 0.008 if sid == "giant_spider" else 0.0)
	var swing := sin(float(b.phase)) * 0.55 * float(b.go) + (0.35 * clampf(float(b.step) / 0.4, 0.0, 1.0) if sid != "giant_spider" else 0.0)
	if sid == "giant_spider":
		swing *= 0.6
	var basis := Basis(Vector3.UP, float(b.yaw)) * Basis(Vector3.RIGHT, lean_now)
	return [Transform3D(basis, pos), Color(float(b.arm) + idle * 0.05, float(b.twist) + idle * 0.03, swing, -1.0 - float(b.get("out", 0.0)) if absf(float(b.get("out", 0.0))) > 0.001 else 0.0)]


static func _dead(rec: Dictionary, b: Dictionary, dt: float, now: float, corpse_s: float) -> Array:
	var sid := String(rec.species)
	var t := maxf(float(rec.corpse_t), 0.0)
	var pos: Vector3 = b.pos
	var basis := Basis(Vector3.UP, float(b.yaw))
	if dt > 0.0:
		var ease := 1.0 - exp(-dt * 9.0)
		b.arm = lerpf(float(b.arm), 0.0, ease)
		b.twist = lerpf(float(b.twist), 0.0, ease)
		b.lean = lerpf(float(b.lean), 0.0, ease)
		b.step = lerpf(float(b.step), 0.0, ease)
		b.go = 0.0
	pos += Vector3(sin(float(b.yaw)), 0.0, cos(float(b.yaw))) * float(b.step)
	var waiting := float(rec.rise_at) >= 0.0
	if not waiting and t > corpse_s:
		return [Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), pos), Color(0, 0, 0, 1)]
	if not waiting:
		pos.y -= smoothstep(corpse_s - 2.5, corpse_s, t) * 0.55        # at last the floor takes it
	var u := t / float(FALL_S.get(sid, 0.6))
	if sid == "skeleton":
		if bool(rec.get("dormant", false)):
			# Long-lain bones (the vault): a heap (the shader's fall 2). Woken, the heap shakes for its last second.
			var hp := pos
			if bool(rec.get("waking", false)) and float(rec.rise_at) - now < 1.0:
				var k := 0.035 * (1.0 - clampf(float(rec.rise_at) - now, 0.0, 1.0) * 0.5)
				hp += Vector3(sin(now * 31.0 + float(rec.uid)), absf(sin(now * 23.0)) * 0.6, cos(now * 27.0 + float(rec.uid) * 1.3)) * k
			return [Transform3D(basis, hp), Color(0.0, 0.0, 0.0, 2.0)]
		var f := clampf(u, 0.0, 1.0)
		if waiting and float(rec.rise_at) - now < 2.5 and t > 1.0:
			f -= absf(sin(now * 9.0 + float(rec.uid))) * 0.012          # the bones twitch: they will rise
		if bool(rec.get("waking", false)) and float(rec.rise_at) - now < 1.0:
			# Woken bones (the vault): a second of plain stirring before they stand, the warning the player gets
			f -= absf(sin(now * 13.0 + float(rec.uid) * 2.1)) * 0.09 * (1.0 - clampf(float(rec.rise_at) - now, 0.0, 1.0) * 0.5)
		return [Transform3D(basis * Basis(Vector3.RIGHT, float(b.lean)), pos), Color(float(b.arm), float(b.twist), 0.0, f)]
	var over := minf(u * u, 1.0)
	if u > 1.0:
		var r := (u - 1.0) * float(FALL_S.get(sid, 0.6))
		over -= sin(minf(r, 0.35) / 0.35 * PI) * 0.06 * exp(-r * 4.0)   # it hits the floor and gives once
	if sid == "giant_spider":
		pos.y += sin(minf(u, 1.0) * PI) * 0.25 + 0.75 * over
		return [Transform3D(basis * Basis(Vector3.BACK, over * PI), pos), Color(0.0, 0.0, 0.0, clampf((u - 0.4) / 1.2, 0.0, 1.0))]
	pos.y += 0.20 * over
	return [Transform3D(basis * Basis(Vector3.RIGHT, float(b.lean) - over * PI * 0.5), pos), Color(float(b.arm), 0.0, 0.0, over)]
