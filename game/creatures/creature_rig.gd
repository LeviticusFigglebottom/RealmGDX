class_name CreatureRig
extends Node3D
## One living animal: its skinned mesh (one draw call), its clips played and blended, and the small things that make
## it somebody: it blinks, its ears turn and flick, its head follows what it looks at, its tail and mane lag behind
## it and settle. The species' `life` block says which bones those are.
##
## Whoever owns it calls play() / set_gait() and advance(dt); nothing here ticks on its own.

const S := 1.0 / 16.0

var model: CreatureModel = null
var motion: CreatureMotion = null
var skin: MeshInstance3D = null
var speed := 0.0                       # m/s forward, for the stance sweep and the wind in tail and mane
var stretch := 1.0                     # the stride's length against the clip's (its owner steps it: `own_phase`); 1 for all who do not say
var turn_rate := 0.0                   # rad/s
var look_at_point := Vector3.INF       # world: what it has its eye on (INF: nothing)
var look_weight := 1.0
var ears_back := 0.0                   # 0 pricked .. 1 flat
var droop := 0.0                       # 0 fresh .. 1 spent: the head hangs
var rein := Vector3.ZERO               # extra neck turn asked by the rider (radians: pitch, yaw)

var _cur: CreatureMotion.Clip = null
var _cur_phase := 0.0
var _prev: CreatureMotion.Clip = null
var _prev_phase := 0.0
var _blend := 1.0
var _blend_s := 0.25
# From one gait to the next each leg changes its beat by itself, and only while it is in the air: a hoof that is down stays
# down. Per leg (moment it lands, share of the stride it is down, lift, tuck), now and as the change began, and what is left of it.
var _beat: PackedVector4Array = []
var _beat_was: PackedVector4Array = []
var _beat_left: PackedFloat32Array = []
# Her stride grows and shrinks as she goes: a hoof that is down does not feel it, the difference (m) goes out of the leg in the air.
var _slip: PackedFloat32Array = []
var _was_down: PackedFloat32Array = []
var _was_stride := 0.0
var _skeleton := RID()
var _rest: PackedVector3Array = []      # where each bone is at rest (m), when the skin bends across joints (CreatureModel.skin_arrays); else empty
var _life: Dictionary = {}
var _rng_seed := 1
var _rng_n := 0
var _blink_t := 2.0
var _blink := 0.0
var _ear_t := [1.0, 1.7]
var _ear_to := [Vector2.ZERO, Vector2.ZERO]
var _ear := [Vector2.ZERO, Vector2.ZERO]
var _look := Vector2.ZERO
var _tail := Vector2.ZERO               # pitch, yaw (radians)
var _tail_v := Vector2.ZERO
var long_tail := false                 # a horse's: it hangs and swings to the trot, streams at the gallop, and waves from the dock to the tip
var _tail_t := 0.0
var _mane := Vector2.ZERO
var _mane_v := Vector2.ZERO
var _last_bob := 0.0
var _sag := Vector3.ZERO                # a weight coming on: down, sway, roll (voxels, voxels, degrees)
var _sag_v := Vector3.ZERO
var pulled: Dictionary = {}             # bone -> offset (voxels) set by the owner: stirrups to feet, reins to hands


func setup(species: String, outfits: Array = [], coat := "", p_seed := 1, visuals := true) -> CreatureRig:
	var spec := CreatureLibrary.spec_of(species, outfits)
	motion = CreatureMotion.new(spec)
	_life = spec.get("life", {}) as Dictionary
	_rng_seed = p_seed
	if not motion.clip_list.is_empty():
		_cur = motion.clip_list[0]
	if visuals:
		model = CreatureLibrary.get_model(species, outfits)
		_skeleton = RenderingServer.skeleton_create()
		RenderingServer.skeleton_allocate_data(_skeleton, motion.xf.size())
		skin = MeshInstance3D.new()
		skin.name = "Skin"
		skin.mesh = model.skin_mesh()
		_rest = motion.rest_m() if model.bends() else PackedVector3Array()
		skin.skeleton = NodePath("")
		skin.set_instance_shader_parameter(&"coat_layer", float(model.coat_index(coat)))
		# A MeshInstance3D lets go of any skeleton when it enters the tree, so attach after that, every time.
		skin.tree_entered.connect(_attach)
		add_child(skin, false, Node.INTERNAL_MODE_BACK)
	advance(0.0)
	return self


## Changes what the animal wears (a saddle on, a saddle off). Outfits add no bones, so the pose carries over.
func dress(species: String, outfits: Array) -> void:
	if skin == null:
		return
	model = CreatureLibrary.get_model(species, outfits)
	skin.mesh = model.skin_mesh()
	_rest = motion.rest_m() if model.bends() else PackedVector3Array()
	if skin.is_inside_tree():
		_attach()


func set_coat(coat: String) -> void:
	if skin != null:
		skin.set_instance_shader_parameter(&"coat_layer", float(model.coat_index(coat)))


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _skeleton.is_valid():
		RenderingServer.free_rid(_skeleton)
		_skeleton = RID()


func _attach() -> void:
	if _skeleton.is_valid() and is_instance_valid(skin):
		RenderingServer.instance_attach_skeleton(skin.get_instance(), _skeleton)
		_upload()


var _was_xf: Array[Transform3D] = []
var _posed := -1
var _drawn_whole := true


func clip() -> String:
	return _cur.name if _cur != null else ""


func clip_phase() -> float:
	return _cur_phase


## Crossfades to a clip. A cycle keeps the phase it is given (`phase` >= 0), so a trot picks up where a walk left off.
func play(name: String, blend_s := 0.25, phase := -1.0, restart := false) -> void:
	var c: CreatureMotion.Clip = motion.clips.get(name)
	if c == null:
		return
	if c == _cur and not restart:
		if phase >= 0.0:
			_cur_phase = phase
		return
	_beat_was = _beat.duplicate()
	_beat_left.fill(1.0)
	_prev = _cur
	_prev_phase = _cur_phase
	_cur = c
	_cur_phase = phase if phase >= 0.0 else 0.0
	_blend = 0.0 if blend_s > 0.0 else 1.0
	_blend_s = maxf(blend_s, 0.001)


func set_phase(p: float) -> void:
	if _cur != null:
		if _prev != null and _prev.stride > 0.0:
			_prev_phase += fposmod(p - _cur_phase + 0.5, 1.0) - 0.5
		_cur_phase = p


## A clip that plays once has ended.
func done() -> bool:
	return not is_instance_valid(_cur) or (not _cur.loop and _cur_phase >= 1.0)


func _rnd() -> float:
	_rng_n += 1
	return CreaturePainter.hash01(_rng_seed, _rng_n, 71)


## Poses the animal for this moment. Timed clips advance by `dt`; stepping clips go by the ground covered unless the
## owner sets their phase itself (`own_phase`).
func advance(dt: float, own_phase := false) -> void:
	if motion == null or _cur == null:
		return
	if not own_phase or _cur.stride <= 0.0:
		_cur_phase = _step(_cur, _cur_phase, dt)
	if Engine.is_in_physics_frame() and is_inside_tree() and TickSmooth.smooths(get_parent()):
		if _posed != Engine.get_physics_frames():
			_was_xf.assign(motion.xf)
			_posed = Engine.get_physics_frames()
			_drawn_whole = false
	_blend = minf(1.0, _blend + dt / _blend_s)
	var w := smoothstep(0.0, 1.0, _blend)
	motion.begin()
	var treads := own_phase and _cur.stride > 0.0 and _cur.duty > 0.0
	var both := treads and _prev != null and _prev.stride > 0.0 and _prev.duty > 0.0 and not _beat.is_empty()
	if treads:
		_change_beat(dt, both)
	else:
		_beat.clear()
	if _prev != null and w < 1.0:
		if not own_phase or _prev.stride <= 0.0:
			_prev_phase = _step(_prev, _prev_phase, dt)
		_add(_prev, _prev_phase, 1.0 - w, not both)
	else:
		if not both or _changed():
			_prev = null
		w = 1.0
	_add(_cur, _cur_phase, w, not treads)
	if treads:
		_tread(1.0 if both else w, dt)
	_live(dt)
	motion.step_dt = dt if treads or motion._low > 0.0 else 0.0
	motion.solve()
	_upload()


func _step(c: CreatureMotion.Clip, p: float, dt: float) -> float:
	if c.stride > 0.0:
		return p + (speed + signf(speed if speed != 0.0 else 1.0) * absf(turn_rate) * 0.6) * dt / c.stride
	p += dt / maxf(c.cycle_s, 0.01)
	return p if c.loop else minf(p, 1.0)


## Every leg goes on toward the beat of the gait she is in now, in the air only. `both`: from another gait; else she has it at once.
func _change_beat(dt: float, both: bool) -> void:
	var n := motion.legs.size()
	if _beat.size() != n or _beat_was.size() != n or not both:
		_beat.resize(n)
		_beat_was.resize(n)
		_beat_left.resize(n)
		_beat_left.fill(0.0)
		_slip.resize(n)
		_slip.fill(0.0)
		_was_down.resize(n)
		_was_stride = 0.0
	var duty := _duty(_cur)
	for i in n:
		var to := Vector4(_cur.contact[i], duty, _cur.lift * _cur.leg_lift[i], _cur.tuck)
		if _beat_left[i] <= 0.0:
			_beat[i] = to
			continue
		if stance(i) >= 0.0:
			continue
		var left := maxf(0.0, _beat_left[i] - dt / _blend_s)
		var was := _beat_was[i]
		to.x = was.x + fposmod(to.x - was.x + 0.5, 1.0) - 0.5      # the short way round the stride
		var b := was.lerp(to, smoothstep(0.0, 1.0, 1.0 - left))
		var s := fposmod(_cur_phase - b.x, 1.0)
		if s < b.y and s > b.y * 0.5:
			continue                                              # just off the ground: not back onto it
		_beat[i] = b
		_beat_left[i] = left


func _changed() -> bool:
	for left: float in _beat_left:
		if left > 0.0:
			return false
	return true


## How far leg `i` is through its time on the ground (0 landing .. 1 leaving), -1 in the air. Only while the owner steps the gait.
func stance(i: int) -> float:
	if i >= _beat.size():
		return -1.0
	var s := fposmod(_cur_phase - _beat[i].x, 1.0)
	return s / _beat[i].y if s < _beat[i].y else -1.0


func _tread(w: float, dt: float) -> void:
	var stride := _cur.stride * stretch
	var going := absf(speed) + absf(turn_rate) * 0.6
	var share := speed / going if going > 0.01 else 0.0
	for i in _beat.size():
		var b := _beat[i]
		var s := fposmod(_cur_phase - b.x, 1.0)
		if _was_stride > 0.0:
			var was := _was_down[i]
			_slip[i] += (CreatureMotion.along(s, was) * was * _was_stride - CreatureMotion.along(s, b.y) * b.y * stride) * share
			if s >= b.y:
				_slip[i] *= exp(-14.0 * dt)
		_was_down[i] = b.y
		motion.tread(i, s, b.y, stride / (S * motion.size) * b.y * share, turn_rate * stride * b.y / maxf(going, 0.3), b.z, b.w, w, _slip[i] / (S * motion.size))
	_was_stride = stride


## A longer stride is for the most part a longer flight: a leg only reaches so far, so the hoof is down for less of it.
func _duty(c: CreatureMotion.Clip) -> float:
	return clampf(c.duty * pow(stretch, -0.7), 0.1, 0.7) if c.duty > 0.0 else 0.0


func _add(c: CreatureMotion.Clip, p: float, w: float, legs := true) -> void:
	var sweep := INF
	var turn := 0.0
	var duty := c.duty
	if c.stride > 0.0:
		duty = _duty(c)
		var stride := c.stride * stretch
		var going := absf(speed) + absf(turn_rate) * 0.6
		# Going back, the phase itself runs back (_step): the way under a foot stays as it is, and what it turns is the other way.
		var share := absf(speed) / going if going > 0.01 else 0.0
		sweep = stride / (S * motion.size) * duty * share
		turn = turn_rate * stride * duty / maxf(going, 0.3) * (-1.0 if speed < 0.0 else 1.0)
	motion.add(c, p, w, sweep, turn, duty, legs)


func _bone(n: Variant) -> int:
	return int(motion.index.get(String(n), -1))


func _live(dt: float) -> void:
	if _life.is_empty():
		return
	# Blinking: a quick shut and open every few seconds, sometimes twice.
	_blink_t -= dt
	if _blink_t <= 0.0:
		_blink = 1.0
		_blink_t = 0.25 if _rnd() < 0.2 else 1.8 + _rnd() * 4.5
	_blink = maxf(0.0, _blink - dt / 0.16)
	var lid := maxf(1.0 - absf(_blink * 2.0 - 1.0), 0.45 * droop)
	for b: Variant in (_life.get("lids", []) as Array):
		var i := _bone(b)
		if i >= 0:
			motion.off[i] += CreatureSpec.v3(_life.get("lid_drop", [0, -1, 0])) * lid
	# The head follows what it looks at, as far as the neck allows.
	var want := Vector2.ZERO
	if look_at_point != Vector3.INF and is_inside_tree():
		var hd := _bone(_life.get("head", "head"))
		var to := global_transform.affine_inverse() * look_at_point - motion.xf[maxi(hd, 0)].origin
		var yaw := atan2(to.x, to.z)
		if absf(yaw) < 2.2:
			want = Vector2(clampf(-atan2(to.y, Vector2(to.x, to.z).length()), -0.35, 0.7), clampf(yaw, -1.15, 1.15)) * look_weight
	want += Vector2(rein.x, rein.y)
	_look = _look.lerp(want, 1.0 - exp(-4.5 * dt))
	for e: Array in (_life.get("look", []) as Array):      # [bone, share of the turn, share of the nod]
		var i := _bone(e[0])
		if i >= 0:
			motion.rot[i] += Vector3(_look.x * float(e[2]), _look.y * float(e[1]), 0.0)
			motion.rot[i].x += droop * float(e[3] if (e as Array).size() > 3 else 0.0) * CreatureMotion.D2R
	# A weight on her back: she gives under it and steadies.
	var h0 := minf(dt, 0.03)
	_sag_v += (-_sag * 60.0 - _sag_v * 8.0) * h0
	_sag += _sag_v * h0
	var bi := _bone(_life.get("body", "body"))
	if bi >= 0:
		motion.off[bi] += Vector3(_sag.y, _sag.x, 0.0)
		motion.rot[bi].z += _sag.z * CreatureMotion.D2R
	for b: Variant in pulled:
		var i := _bone(b)
		if i >= 0:
			motion.off[i] += pulled[b] as Vector3
	# Ears: each turns by itself to this and that, and lies back when asked.
	var ears: Array = _life.get("ears", []) as Array
	var flat := CreatureSpec.v3(_life.get("ears_flat", [60, 0, 0])) * CreatureMotion.D2R
	for k in mini(ears.size(), 2):
		_ear_t[k] -= dt
		if _ear_t[k] <= 0.0:
			_ear_t[k] = 0.12 if _rnd() < 0.3 else 0.8 + _rnd() * 3.2
			_ear_to[k] = Vector2(_rnd() * 1.0 - 0.25, _rnd() * 0.5 - 0.25) if _rnd() < 0.6 else Vector2.ZERO
		_ear[k] = (_ear[k] as Vector2).lerp(_ear_to[k], 1.0 - exp(-14.0 * dt))
		var i := _bone(ears[k])
		if i >= 0:
			var side := 1.0 if k == 0 else -1.0
			var free := 1.0 - ears_back
			motion.rot[i] += Vector3((_ear[k] as Vector2).y * 0.5 * free + flat.x * ears_back, side * (_ear[k] as Vector2).x * free + side * flat.y * ears_back, side * flat.z * ears_back)
	# Tail and mane: springs pulled by the wind of her own speed, by her turns and by the beat of the gait.
	var bob := motion.off[_bone(_life.get("body", "body"))].y if _bone(_life.get("body", "body")) >= 0 else 0.0
	var lift := clampf(speed / 9.0, -0.2, 1.1)
	var kick := clampf((bob - _last_bob) / maxf(dt, 0.008), -40.0, 40.0)
	_last_bob = bob
	var tail_w: float = _life.get("tail_stream", 0.9)
	var streams := smoothstep(6.0, 11.0, absf(speed))
	var goes := clampf(absf(speed) / 6.0, 0.0, 1.0)
	var tail_lift := lift
	if long_tail:
		tail_lift = 0.16 * goes + 0.62 * streams
		_tail_t = fposmod(_tail_t + dt * lerpf(4.5, 12.0, streams) * maxf(goes, 0.2), TAU * 2.0)
	_spring_tail(dt, Vector2(tail_lift * tail_w - kick * 0.004, -turn_rate * 0.45))
	var tb: Array = _life.get("tail", []) as Array
	for k in tb.size():
		var i := _bone(tb[k])
		if i >= 0:
			var f := 1.0 if k == 0 else 0.55 / float(k)
			motion.rot[i] += Vector3(_tail.x * f, _tail.y * (0.5 + 0.3 * k), 0.0)
			if long_tail:                                      # the wave runs down it, wider toward the tip
				var wide := 0.35 + 0.35 * float(k)
				motion.rot[i] += Vector3(0.24 * streams * wide * sin(_tail_t - 1.2 * float(k)),
					(0.20 * goes * (1.0 - streams) + 0.12 * streams + 0.03) * wide * sin(_tail_t * 0.5 - 0.8 * float(k)), 0.0)
	_mane_v += ((Vector2(lift * 0.5 - kick * 0.012, -turn_rate * 0.35) - _mane) * 90.0 - _mane_v * 9.0) * minf(dt, 0.03)
	_mane += _mane_v * minf(dt, 0.03)
	var mb: Array = _life.get("mane", []) as Array
	for k in mb.size():
		var i := _bone(mb[k])
		if i >= 0:
			var ph := 0.75 + 0.25 * sin(float(k >> 1) * 1.9)
			var side := -1.0 if String(mb[k]).ends_with("_r") else 1.0      # the mane falls to both sides, never into the neck
			motion.rot[i] += Vector3(_mane.x * ph, 0.0, side * maxf(0.0, clampf(_mane.x, 0.0, 0.8) * 0.35 * ph + side * _mane.y * ph))


## Somebody's weight lands on her or leaves her (down and sideways, voxels per second; roll, degrees per second).
func jolt(v: Vector3) -> void:
	_sag_v += v


func _spring_tail(dt: float, to: Vector2) -> void:
	var h := minf(dt, 0.03)
	_tail_v += ((to - _tail) * 46.0 - _tail_v * 6.5) * h
	_tail += _tail_v * h


## Posed on the physics tick and drawn between ticks (TickSmooth): the last two poses blended, every frame.
func _process(_dt: float) -> void:
	if _was_xf.size() != motion.xf.size() or not _skeleton.is_valid():
		return
	var f := TickSmooth.fraction(self, _posed)
	if f >= 1.0 and _drawn_whole:
		return
	_drawn_whole = f >= 1.0
	for i in motion.xf.size():
		RenderingServer.skeleton_bone_set_transform(_skeleton, i, _for_skin(i, _was_xf[i].interpolate_with(motion.xf[i], f) if f < 1.0 else motion.xf[i]))


func _upload() -> void:
	if not _skeleton.is_valid():
		return
	for i in motion.xf.size():
		RenderingServer.skeleton_bone_set_transform(_skeleton, i, _for_skin(i, motion.xf[i]))


## A bone as the skin wants it: a skin that bends is drawn where it is at rest, any other in its bones' own spaces.
func _for_skin(i: int, x: Transform3D) -> Transform3D:
	return x if _rest.is_empty() else x.translated_local(-_rest[i])


## A bone's transform in the world.
func bone_world(n: String) -> Transform3D:
	var i := _bone(n)
	return global_transform * motion.xf[i] if i >= 0 else global_transform


## A named point of the species (`points`: {name: {bone, at}}), carried by its bone, in the animal's own frame (m).
func point(n: String) -> Vector3:
	var pd: Dictionary = (_points().get(n, {})) as Dictionary
	if pd.is_empty():
		return Vector3.ZERO
	var i := _bone(pd["bone"])
	var rest := _rest_origin(i)
	return motion.xf[i] * ((CreatureSpec.v3(pd["at"]) - rest) * S)


## A place on the species' body (voxels, as its parts are drawn), carried by bone `n`, in the world.
func on_bone(n: String, at: Vector3) -> Vector3:
	var i := _bone(n)
	return global_transform * (motion.xf[i] * ((at - _rest_origin(i)) * S)) if i >= 0 else global_position


## A voxel of hers, in metres.
func voxel_m() -> float:
	return S * motion.xf[0].basis.x.length() * global_transform.basis.x.length() if motion != null and not motion.xf.is_empty() else S


## Draws a point's bone to `p` (the animal's own frame, m), at most `reach` voxels from its place: the irons to the
## rider's feet, the reins to his hands. `w` 0 to 1: how far of the way it has come.
func pull(n: String, p: Vector3, reach := 14.0, w := 1.0) -> void:
	var pd: Dictionary = (_points().get(n, {})) as Dictionary
	if pd.is_empty():
		return
	var b := String(pd["bone"])
	var i := _bone(b)
	var par := motion.parent[i]
	var to := motion.xf[par].affine_inverse() * p / S      # (the inverse also undoes the species' size)
	var rest := CreatureSpec.v3(pd["at"]) - _rest_origin(par)
	pulled[b] = (to - rest).limit_length(reach) * w


## Puts the pulled bones where this frame's `pull`s want them, after the body has been posed: no frame behind.
## `w` 0 to 1: how far of the way they have come.
func meet(w := 1.0) -> void:
	for b: Variant in pulled:
		pulled[b] = (pulled[b] as Vector3) * w
		var i := _bone(b)
		if i < 0 or motion.parent[i] < 0:
			continue
		motion.xf[i].origin = motion.xf[motion.parent[i]] * ((motion.local[i] + (pulled[b] as Vector3)) * S)
		if _skeleton.is_valid():
			RenderingServer.skeleton_bone_set_transform(_skeleton, i, _for_skin(i, motion.xf[i]))


func let_go() -> void:
	pulled.clear()


func _points() -> Dictionary:
	return _life.get("points", {}) as Dictionary


func _rest_origin(i: int) -> Vector3:
	var p := Vector3.ZERO
	while i >= 0:
		p += motion.local[i]
		i = motion.parent[i]
	return p
