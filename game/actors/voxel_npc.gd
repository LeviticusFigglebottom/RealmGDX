class_name VoxelNpc
extends Node3D
## A voxel character brought to life from a CharacterKit's parts(): it breathes, sways a little, turns
## its head to watch a visitor who is near and in front, and lets its eyes wander otherwise. Optional:
## smoke from a point on the head (a pipe), and a looping hand action (hands polishing a mug).
##
## parts(): body, body_size, neck (body voxels); head, head_size, pivot (head voxels);
## optional smoke (head voxels); optional hands, hands_size, hands_pivot (hands voxels),
## hands_at (body voxels), action: &"wipe" (polish a mug), &"drink" (lift a mug to the mouth now
## and then), &"dice" (shake and throw), &"strum" (play a lute), &"talk" (gesture while speaking),
## &"sleep" (no watching; slow breath, the head where head_rest puts it).
## Optional head_rest (Vector3 rotation: the head's pose at rest, e.g. slumped) and phase (seconds,
## to put two NPCs out of step).

const VOXEL := 1.0 / 16.0

## A sound-worthy moment (a sip, a dice throw, a skull clacking round) at a scene position.
signal noise(kind: StringName, at: Vector3)

var watch_range := 9.0
## The loop this figure gives off (snoring, muttering, a cloth on a mug), or &"" for none.
var voice := &""
var _cues: Array = []   # [[kind, min s, max s, timer]]: one-off sounds now and then (parts.cues)
var _body: MeshInstance3D
var _pivot: Node3D
var _hands: Node3D
var _hands_rest := Vector3.ZERO
var _action := &""
var _neck := Vector3.ZERO
var _smoke: GPUParticles3D
var _t := 0.0
var _yaw := 0.0
var _pitch := 0.0
var _glance := Vector2.ZERO
var _glance_t := 0.0
var _head_rest := Vector3.ZERO
var _sleep := false
var _snap := 0.0        # bones: how far the skull has turned toward the visitor (0..1)
var _twitch := 0.0
var _rng := RealmRng.Cursor.new(1, 0, RealmRng.STREAM_PPL_SCHEDULE, RealmRng.hash_string("voxel_npc"))


func setup(p: Dictionary, mat: Material, glow: Material) -> void:
	var bs: Vector3i = p.body_size
	var neck: Vector3 = p.neck
	var body_off := Vector3(-neck.x, 0.0, -neck.z)            # origin between the feet, under the neck
	_body = _mesh((p.body as VoxelVolume).build_mesh(Vector2i.ZERO, Vector2i(bs.x, bs.z), VOXEL, body_off), mat, glow)
	add_child(_body)
	_neck = (neck + body_off) * VOXEL
	_pivot = Node3D.new()
	_pivot.position = _neck
	add_child(_pivot)
	var hs: Vector3i = p.head_size
	var pivot: Vector3 = p.pivot
	_pivot.add_child(_mesh((p.head as VoxelVolume).build_mesh(Vector2i.ZERO, Vector2i(hs.x, hs.z), VOXEL, -pivot), mat, glow))
	_action = p.get("action", _action)
	var eid := RealmRng.hash_string("%s:%s:%d,%d,%d" % [String(name), String(_action), roundi(position.x * 16.0), roundi(position.y * 16.0), roundi(position.z * 16.0)])
	_rng.reseed(1, eid, RealmRng.STREAM_PPL_SCHEDULE, RealmRng.hash_string("voxel_npc"))
	voice = p.get("voice", {&"sleep": &"snore", &"talk": &"talk_murmur", &"wipe": &"innkeeper_polish"}.get(_action, &""))
	for c: Array in p.get("cues", []):
		_cues.append([c[0], c[1], c[2], _rng.next_range(c[1], c[2])])
	if p.has("smoke"):
		_cues.append([&"pipe_puff", 8.0, 16.0, _rng.next_range(2.0, 10.0)])
		_smoke = _pipe_smoke()
		_smoke.position = ((p.smoke as Vector3) - pivot) * VOXEL
		_pivot.add_child(_smoke)
	if p.has("hands"):
		var ns: Vector3i = p.hands_size
		var hp: Vector3 = p.hands_pivot
		_hands = Node3D.new()
		_hands_rest = ((p.hands_at as Vector3) + body_off) * VOXEL
		_hands.position = _hands_rest
		_hands.add_child(_mesh((p.hands as VoxelVolume).build_mesh(Vector2i.ZERO, Vector2i(ns.x, ns.z), VOXEL, -hp), mat, glow))
		_body.add_child(_hands)
		_action = p.get("action", &"")
	_action = p.get("action", _action)
	_head_rest = p.get("head_rest", Vector3.ZERO)
	_sleep = _action == &"sleep"
	_t = p.get("phase", _rng.next_f01() * 10.0)


func _mesh(m: ArrayMesh, mat: Material, glow: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	for i in m.get_surface_count():
		mi.set_surface_override_material(i, glow if m.surface_get_name(i) == "glow" else mat)
	return mi


func _pipe_smoke() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 16
	p.lifetime = 4.0
	p.preprocess = 3.0
	p.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 30.0
	pm.initial_velocity_min = 0.06
	pm.initial_velocity_max = 0.12
	pm.gravity = Vector3(0.0, 0.05, 0.0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.3
	pm.turbulence_noise_scale = 2.0
	var grow := Curve.new()
	grow.max_value = 4.0
	grow.add_point(Vector2(0, 0.8))
	grow.add_point(Vector2(1, 4.0))
	var gt := CurveTexture.new()
	gt.curve = grow
	pm.scale_curve = gt
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.85, 0.82, 0.78, 0.0))
	ramp.add_point(0.15, Color(0.85, 0.82, 0.78, 0.28))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.8, 0.78, 0.76, 0.0))
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	pm.color_ramp = rt
	p.process_material = pm
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * VOXEL * 0.8
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	cube.material = m
	p.draw_pass_1 = cube
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


func _process(delta: float) -> void:
	_t += delta
	for c: Array in _cues:
		c[3] -= delta
		if c[3] <= 0.0:
			c[3] = _rng.next_range(c[1], c[2])
			_say(c[0])
	# Breathing: the chest swells, the head rides on it.
	var breath := sin(_t * (0.9 if _sleep else 1.6))
	if _action == &"bones":
		breath = 0.0                                      # the dead do not breathe
	_body.scale = Vector3(1.0 + breath * 0.012, 1.0 + breath * 0.018, 1.0 + breath * 0.012)
	_pivot.position = _neck * Vector3(1.0, _body.scale.y, 1.0)
	if _smoke:
		_smoke.amount_ratio = 0.25 + 0.75 * maxf(0.0, sin(_t * 0.7))
	if _hands and _action == &"wipe":
		# Polishing a mug: small circles, a pause now and then to hold it up to the light.
		var w := _t * 3.2
		var hold := smoothstep(0.85, 1.0, sin(_t * 0.35))
		_hands.position = _hands_rest + Vector3(cos(w) * 0.012, sin(w) * 0.01 + hold * 0.06, 0.0) * (1.0 - hold * 0.7)
		_hands.rotation = Vector3(-hold * 0.5, sin(w) * 0.12 * (1.0 - hold), cos(w) * 0.06)
	if _hands:
		_act(delta)
	if _sleep:
		_pivot.rotation = _head_rest + Vector3(breath * 0.03, 0.0, 0.0)
		return
	if _action == &"bones":
		_bones(delta)
		return
	# Watch the visitor when close and in front; otherwise look over the room now and then.
	var want := _glance
	var cam := get_viewport().get_camera_3d()
	if cam:
		var local := to_local(cam.global_position) - _pivot.position
		var yaw := atan2(local.x, local.z)
		if local.length() < watch_range and absf(yaw) < 1.7:
			want = Vector2(clampf(yaw, -0.95, 0.95), clampf(atan2(local.y, Vector2(local.x, local.z).length()), -0.35, 0.45))
	_glance_t -= delta
	if _glance_t <= 0.0:
		_glance_t = _rng.next_range(2.5, 6.0)
		_glance = Vector2(_rng.next_range(-1.1, 1.1), _rng.next_range(-0.25, 0.3))
	var k := 1.0 - exp(-4.0 * delta)
	_yaw = lerp_angle(_yaw, want.x, k)
	_pitch = lerpf(_pitch, want.y, k)
	_pivot.rotation = _head_rest + Vector3(-_pitch, _yaw, sin(_t * 0.9) * 0.04)
	if _action == &"talk":
		_pivot.rotation.x += maxf(0.0, sin(_t * 5.0)) * 0.06 * maxf(0.0, sin(_t * 0.7))   # nods along as he talks
	rotation.z = sin(_t * 0.55) * 0.01


## The hands' loops for the other actions (wipe is above).
func _act(_delta: float) -> void:
	match _action:
		&"drink":
			# Most of the time the mug rests; every so often it comes up to the mouth and tips back.
			var c := fmod(_t, 9.0)
			_cue(c, _delta, 0.9, &"sip")
			_cue(c, _delta, 3.4, &"mug_set")
			var lift := smoothstep(0.0, 0.9, c) * (1.0 - smoothstep(2.6, 3.4, c))
			_hands.position = _hands_rest + Vector3(0.0, lift * 0.24, -lift * 0.2)
			_hands.rotation = Vector3(-lift * 0.9, 0.0, 0.0)
		&"dice":
			# Shake, shake, throw: then wait for the other man's go.
			var c := fmod(_t, 6.0)
			_cue(c, _delta, 0.05, &"dice_rattle")
			_cue(c, _delta, 1.6, &"dice_throw")
			if _crossed(c, _delta, 2.5) and _rng.next_f01() < 0.5:
				_say(&"cheer" if _rng.next_f01() < 0.5 else &"groan")
			var shake := 1.0 if c < 1.4 else 0.0
			var throw := smoothstep(1.4, 1.6, c) * (1.0 - smoothstep(1.9, 2.6, c))
			_hands.position = _hands_rest + Vector3(sin(_t * 30.0) * 0.012 * shake, 0.05 * shake + throw * 0.02, throw * 0.08)
			_hands.rotation = Vector3(throw * 0.6, 0.0, sin(_t * 30.0) * 0.2 * shake)
		&"strum":
			_hands.rotation = Vector3(0.0, 0.0, sin(_t * 7.0) * 0.07 + sin(_t * 1.1) * 0.03)
			_hands.position = _hands_rest + Vector3(0.0, sin(_t * 7.0) * 0.006, 0.0)
		&"talk":
			if _rng.next_f01() < _delta * 0.03:
				_say(&"laugh")
			var g := maxf(0.0, sin(_t * 0.7))
			_hands.position = _hands_rest + Vector3(sin(_t * 2.3) * 0.03 * g, sin(_t * 3.1) * 0.02 * g + g * 0.04, 0.0)
			_hands.rotation = Vector3(0.0, sin(_t * 2.3) * 0.25 * g, 0.0)
		&"sleep":
			_hands.position = _hands_rest


## The dead: the skull lies lolled where it fell; get near and it jerks round to face you in two
## sharp moves, gives a rattle of a twitch now and then while you stay, and sinks back when you go.
func _bones(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var face := Vector2.ZERO
	var near := false
	if cam:
		var local := to_local(cam.global_position) - _pivot.position
		near = local.length() < 3.2
		face = Vector2(clampf(atan2(local.x, local.z), -1.2, 1.2), clampf(atan2(local.y, Vector2(local.x, local.z).length()), -0.4, 0.5))
	var target := 1.0 if near else 0.0
	# Snaps in steps, not a smooth turn: hold, jerk, hold.
	if absf(_snap - target) > 0.01:
		var step := 0.5 if fmod(_t, 0.35) < delta else 0.0
		_snap = move_toward(_snap, target, step)
		if step > 0.0:
			_say(&"bone_snap")
	_twitch -= delta
	var shake := 0.0
	if near and _twitch < 0.0:
		_twitch = _rng.next_range(1.5, 4.0)
	if near and _twitch < 0.18 and _twitch + delta >= 0.18:
		_say(&"bone_rattle")
	if near and _twitch > 0.0 and _twitch < 0.18:
		shake = sin(_t * 90.0) * 0.06
	var look := Vector3(-face.y, face.x, 0.0)
	_pivot.rotation = _head_rest.lerp(look, _snap) + Vector3(shake, shake * 0.5, 0.0)


# ---------- sound cues ----------

## True on the frame a cycle clock c (advancing by dt) passes the moment at.
func _crossed(c: float, dt: float, at: float) -> bool:
	return c >= at and c - dt < at


func _cue(c: float, dt: float, at: float, kind: StringName) -> void:
	if _crossed(c, dt, at):
		_say(kind)


func _say(kind: StringName) -> void:
	noise.emit(kind, _pivot.global_position)
