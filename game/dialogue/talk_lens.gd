class_name TalkLens
extends Camera3D
## The camera of a conversation, the same in the inn, the valley and the hamlet: the speaker's face and shoulders at
## eye level, three-quarter on, lit, in the part of the screen above the talk panel. `compose()` looks for the place: it
## goes round the speaker from the listener's side outwards and takes the best one with a clear line to the whole face
## and both shoulders, no wall at the lens and nobody between. The speaker may turn a little to meet it (`face_yaw` in
## the answer); someone who sits turns only as far as a neck goes. Presentation only: nothing here reaches the sim.

const NEAR_M := 1.35
const FAR_M := 2.40
const IDEAL_M := 2.05
const DISTANCES := [2.05, 2.25, 1.92, 1.7, 1.5, 1.35]
const RISES := [0.0, 0.14, 0.30, -0.12, 0.48, 0.66]        # lens over the eyes, m
const ANGLES := [34.0, 44.0, 24.0, 56.0, 14.0, 70.0, 90.0, 115.0, 140.0, 165.0]   # from the line to the listener, deg, both sides
const THREE_QUARTER := 20.0                          # the face is turned this far off the lens at most, when the body can follow
const OFF_FACE_MAX := 42.0                           # past this the far eye is gone: not a portrait
const CLEAR_M := 0.18                                # a ball of this radius at the lens touches no wall
const SIGHT_M := 0.36                                # nobody's axis this near the line from the lens to the face
const HEAD_R := 0.36                                 # half a head and its hat
const OTHER_LENS_M := 0.95                           # nobody else this near the lens
const LISTENER_LENS_M := 1.2
const BULK_MAX := 0.2                                # half the angle (rad) a bystander's head and hat may take: 1.8 m off
const BULK_COST := 8.0
const SIDE_OF_PICTURE := 0.75                        # rad from the middle to the picture's side
const TOP_M := 0.50                                  # the picture: from this far over the middle of the face (since faces speak, a third closer)...
const FOOT_M := 0.44                                 # ...to this far under it (the shoulders)
const FOV_MAX := 84.0
const WORLD_MASK := 1
const PALE := 0.72                                   # the palest skin there is (its share of the light given back)...
const PALE_WANTS := 0.37                             # ...and the light it is well seen in: cheeks, nose and freckles, nothing white
const DARKER := 0.6                                  # a darker skin wants more, but is not brought up to a pale one
const LEAST_WANTS := 0.3
const FILL := 0.22                                   # the light from the other side, of the key's: a face has a shape
const NOON := 1.6                                    # a face in the open at noon; nothing the lens adds goes past it
const MOST_LIGHT := 4.0                              # what the small light can give at most
const LOOKS_AGAIN_S := 0.5
const CANDLE := Color(1.0, 0.84, 0.66)

var _key: OmniLight3D = null
var _fill: OmniLight3D = null                        # the same light, softer, from the other side of the lens
var suns: Array = []                                 # the sun, the moon and the sky's fill: DirectionalLight3D
var skin := 0.5                                      # how much light the speaker's skin gives back (skin_of)
var skip: Array[RID] = []                            # bodies no light is stopped by: the speaker's own
var lies := 0.0                                      # the light on the face without the lens's own, and what that one adds (tests)
var adds := 0.0
var _looks_in := 0.0
static var planted_candle := false                   # tests only: as it was, lamps and daylight in a room did not count
var _hidden := {}                                    # the listener's figure while we look past it: geometry -> its layers
var _top := -1.0                                     # the panel's edge as framed: it follows a panel that grows with its words
var _face := Vector3.INF                             # the face as framed: it follows the head slowly, so a nod is a nod


## The middle of a figure's face: a hand's breadth over the neck, whatever hat or hair stands above it.
static func face_of(rig: VoxelRig) -> Vector3:
	var neck := (rig.bones[&"head"] as Node3D).global_transform
	return neck.origin + neck.basis.y.normalized() * 0.25 * rig.height / 1.625


## Which way a figure's face really looks (yaw, rad): its bench, its stance and what its hands do all turn the head.
static func gaze_of(rig: VoxelRig) -> float:
	var z := (rig.bones[&"head"] as Node3D).global_basis.z
	return atan2(z.x, z.z)


## The neck's turn (RigAnimator.look_yaw) for this step so that the face comes to look along `face_yaw`, whatever the
## body's pose adds to it; never past `most`.
static func turn_neck(rig: VoxelRig, look_yaw: float, face_yaw: float, most: float, dt: float) -> float:
	return clampf(look_yaw + angle_difference(gaze_of(rig), face_yaw) * minf(1.0, 5.0 * dt), -most, most)


## Takes the screen from `own` (this slot's camera) with the same reach and exposure; `listener`'s figure, which would
## stand as a blurred shoulder or a blade before the lens, is not drawn until `leave()`.
func enter(own: Camera3D, listener: Node3D) -> void:
	if own != null:
		far = own.far
		attributes = own.attributes
		environment = own.environment
	_hide((listener as RigActor).rig if listener is RigActor else null)
	make_current()


## The one light every speaker has: as much of it as the face lacks.
func _light(energy: float) -> void:
	_key.light_energy = energy
	_fill.light_energy = energy * (FILL if not planted_candle else 0.4)


func leave(own: Camera3D) -> void:
	_hide(null)
	if current and own != null and own.is_inside_tree():
		own.make_current()


## Takes `rig` and what it holds off every lens's layers, and puts back whoever was taken off before.
func _hide(rig: VoxelRig) -> void:
	for g: Variant in _hidden:
		if is_instance_valid(g):
			(g as GeometryInstance3D).layers = int(_hidden[g])
	_hidden.clear()
	if rig == null:
		return
	for g2: Node in rig.find_children("*", "GeometryInstance3D", true, false):
		_hidden[g2] = (g2 as GeometryInstance3D).layers
		(g2 as GeometryInstance3D).layers = 0


## What the sun, the sky and the lamps already lay on the face is measured, and the small light makes up what is wanting. It comes to it
## in a second or so; after a cut at once.
func _meet(face: Vector3, dt: float, at_once: bool) -> void:
	_looks_in -= dt
	var gain := 0.0
	var to := (global_position - face).normalized()
	for l: OmniLight3D in [_key, _fill]:
		gain += light_on(l, face, to, 1.0 if l == _key else FILL if not planted_candle else 0.4)
	if _looks_in <= 0.0 or at_once:
		_looks_in = LOOKS_AGAIN_S
		lies = lies_on(face, to)
	var want := clampf((wants(skin) - lies) / maxf(gain, 0.05), 0.0, MOST_LIGHT) if not planted_candle else _as_it_was(face, to)
	_light(want if at_once else lerpf(_key.light_energy, want, 1.0 - exp(-3.0 * dt)))
	adds = gain * _key.light_energy


## The light a face of this skin is well seen in, whatever gives it: never more than at noon in the open.
static func wants(of_skin: float) -> float:
	return clampf(PALE_WANTS * pow(PALE / maxf(of_skin, 0.02), DARKER), LEAST_WANTS, NOON)


## How much light the skin of this figure's face gives back, 0 to 1.
static func skin_of(rig: VoxelRig) -> float:
	var s: Object = rig.figure.sculpt if rig != null and rig.figure != null else null
	var ramp: Array = (s.get(&"spec") as Dictionary).get("face", {}).get("skin", []) if s != null and s.get(&"spec") is Dictionary else []
	return _lum(ramp[0]) if not ramp.is_empty() and ramp[0] is Color else 0.5


func _as_it_was(face: Vector3, to: Vector3) -> float:
	var sun := suns[0] as DirectionalLight3D if not suns.is_empty() else null
	if sun == null or not sun.is_visible_in_tree():
		return 2.1
	var day := clampf(sun.light_energy, 0.0, 1.0)
	var lit := 0.0 if _blocked(get_world_3d().direct_space_state, face, face + sun.global_basis.z * 60.0, skip) else day * clampf(0.35 + sun.global_basis.z.dot(to), 0.0, 1.0)
	return lerpf(2.1, 0.8, day) * (1.0 - 0.9 * lit)


## The light that falls on a face at `face` which looks along `to`, as the figures' own shader takes it up (rig_voxel): the sky's and every
## lamp's whose way to it is free. Without the lens's own.
func lies_on(face: Vector3, to: Vector3) -> float:
	var w := get_world_3d()
	var env := environment if environment != null else w.environment if w.environment != null else w.fallback_environment
	var out := 0.0
	if env != null and env.ambient_light_source != Environment.AMBIENT_SOURCE_DISABLED:
		out += env.ambient_light_energy * _lum(env.ambient_light_color)
	for l: Light3D in _lamps(face):
		out += _free(l, face, l.global_position, light_on(l, face, to))
	for d: DirectionalLight3D in suns:
		if is_instance_valid(d):
			out += _free(d, face, face + d.global_basis.z * 60.0, light_on(d, face, to))
	return out


## The lamps whose reach holds `face`. The renderer knows them at once; where it draws nothing (headless) a lamp has no reach, and they
## are looked for in the tree.
func _lamps(face: Vector3) -> Array:
	var all: Array = []
	if DisplayServer.get_name() == "headless":
		all = get_tree().root.find_children("*", "Light3D", true, false)
	else:
		for id: int in RenderingServer.instances_cull_aabb(AABB(face - Vector3.ONE * 0.1, Vector3.ONE * 0.2), get_world_3d().scenario):
			all.append(instance_from_id(id))
	return all.filter(func(l: Object) -> bool: return l is Light3D and not l is DirectionalLight3D and l != _key and l != _fill)


func _free(l: Light3D, face: Vector3, from: Vector3, much: float) -> float:
	if much < 0.002:
		return 0.0
	return much * (1.0 - l.shadow_opacity) if l.shadow_enabled and _blocked(get_world_3d().direct_space_state, face, from, skip) else much


## What one light gives a face that looks along `to`: the mean of its front and its two cheeks.
static func light_on(l: Light3D, face: Vector3, to: Vector3, energy := -1.0) -> float:
	energy = l.light_energy if energy < 0.0 else energy
	if not l.is_visible_in_tree() or energy <= 0.0 or l.light_cull_mask & 1 == 0 or l.light_negative:
		return 0.0
	var at := 1.0
	var from := l.global_basis.z
	if not l is DirectionalLight3D:
		var way := l.global_position - face
		var d := maxf(way.length(), 0.01)
		from = way / d
		var far_m: float = (l as OmniLight3D).omni_range if l is OmniLight3D else (l as SpotLight3D).spot_range
		var falls: float = (l as OmniLight3D).omni_attenuation if l is OmniLight3D else (l as SpotLight3D).spot_attenuation
		at = pow(maxf(1.0 - pow(d / maxf(far_m, 0.01), 4.0), 0.0), 2.0) * pow(d, -falls)
		if l is SpotLight3D:
			var rim := cos(deg_to_rad((l as SpotLight3D).spot_angle))
			var c := (1.0 - maxf(from.dot(l.global_basis.z), rim)) / maxf(1.0 - rim, 0.0001)
			at *= 1.0 - pow(maxf(c, 0.0001), (l as SpotLight3D).spot_angle_attenuation)
	var flat := Vector3(to.x, 0.0, to.z).normalized()
	var sum := 0.0
	for turn: float in [-0.8, 0.0, 0.8]:
		var on := flat.rotated(Vector3.UP, turn).dot(from)
		sum += maxf(on, 0.0) + 0.18 * (on * 0.5 + 0.5 - maxf(on, 0.0))
	return energy * _lum(l.light_color) * at * sum / 3.0


static func _lum(c: Color) -> float:
	return c.srgb_to_linear().get_luminance()


## A cut: the next frame() does not glide from the last speaker's face.
func cut() -> void:
	_face = Vector3.INF
	_top = -1.0


func _init() -> void:
	name = "DialogueCam"
	near = 0.03
	top_level = true
	cull_mask = 0xFFFFF & ~ViewModel.VM_LAYER
	_key = OmniLight3D.new()
	_key.name = "TalkKey"
	_key.light_color = CANDLE
	_key.light_energy = MOST_LIGHT
	_key.light_specular = 0.0
	_key.omni_range = 3.6
	_key.omni_attenuation = 0.8
	_key.shadow_enabled = false
	add_child(_key)
	_fill = _key.duplicate() as OmniLight3D
	_fill.name = "TalkFill"
	_fill.light_energy = MOST_LIGHT * FILL
	add_child(_fill)


## Puts the lens at `at`, the face (`face`, the middle of the head) above the panel whose top edge is `panel_top` of the
## way down the screen. The light stands over the lens, on the side the speaker looks to.
func frame(at: Vector3, face: Vector3, face_yaw: float, panel_top: float, top := TOP_M) -> void:
	var cut_now := _face == Vector3.INF
	_face = face if _face == Vector3.INF else _face.lerp(face, 1.0 - exp(-2.5 * get_process_delta_time()))
	_top = panel_top if _top < 0.0 else lerpf(_top, panel_top, 1.0 - exp(-5.0 * get_process_delta_time()))
	panel_top = _top
	fov = fov_of(at, _face, panel_top, top)
	global_transform = aim(at, _face, panel_top, top)
	var look := Vector3(sin(face_yaw), 0.0, cos(face_yaw))
	var side := signf(global_basis.x.dot(look) + 0.0001)
	_key.position = Vector3(1.05 * side, 0.55, -0.45) if not planted_candle else Vector3(0.7 * side, 0.45, -0.35)
	_fill.position = Vector3(-0.8 * side, 0.05, -0.25)
	_meet(_face, get_process_delta_time(), cut_now)


## The tilt and the lens angle (rad) that put `top` over the face (a tall hat or hair needs more than TOP_M) at the top
## edge and FOOT_M under it at the panel's. Solved, not approximated: near a face a hat stands much higher in the picture
## than its height over the distance says.
static func _solve(at: Vector3, face: Vector3, panel_top: float, top: float) -> Vector2:
	var flat := maxf(Vector2(face.x - at.x, face.z - at.z).length(), 0.3)
	var up := atan2(face.y + top - at.y, maxf(flat - 0.15, 0.2))             # the hat's near edge
	var down := atan2(face.y - FOOT_M - at.y, flat)
	var floor_y := 1.0 - 2.0 * clampf(panel_top, 0.35, 1.0)
	var lo := deg_to_rad(11.0)
	var hi := deg_to_rad(FOV_MAX * 0.5)
	for i in 18:
		var h := (lo + hi) * 0.5
		if tan(clampf(down - up + h, -1.5, 1.5)) / tan(h) < floor_y:
			lo = h
		else:
			hi = h
	return Vector2(up - hi, hi * 2.0)


static func fov_of(at: Vector3, face: Vector3, panel_top: float, top := TOP_M) -> float:
	return rad_to_deg(_solve(at, face, panel_top, top).y)


static func aim(at: Vector3, face: Vector3, panel_top: float, top := TOP_M) -> Transform3D:
	var yaw := atan2(-(face.x - at.x), -(face.z - at.z))
	return Transform3D(Basis.from_euler(Vector3(_solve(at, face, panel_top, top).x, yaw, 0.0)), at)


## The place for the lens. `face`: the middle of the speaker's head. `listener`: the listener's head. `body_yaw`: how the
## speaker's body stands (+z rotated by yaw), `turn`: how far from it the face can go (PI: they stand, and turn round).
## `others`: the heads of everyone else about. `skip`: the speaker's and listener's own bodies.
## {at, face_yaw, ok, why}; ok false: the best there was.
static func compose(space: PhysicsDirectSpaceState3D, face: Vector3, listener: Vector3, body_yaw: float, turn: float,
		others: Array, skip: Array[RID]) -> Dictionary:
	var to_l := atan2(listener.x - face.x, listener.z - face.z)
	var best := {}
	for deg: float in ANGLES:
		for side: float in [1.0, -1.0]:
			var yaw := to_l + deg_to_rad(deg) * side
			for dist: float in DISTANCES:
				for rise: float in RISES:
					var at := face + Vector3(sin(yaw), 0.0, cos(yaw)) * dist + Vector3(0.0, rise, 0.0)
					var r := judge(space, at, face, listener, body_yaw, turn, others, skip)
					var cost := float(r.cost) + absf(deg - 34.0) * 0.012 + absf(dist - IDEAL_M) * 0.8 + maxf(0.0, 1.65 - dist) * 6.0 + absf(rise - 0.05) * 1.4
					if best.is_empty() or cost < float(best.cost):
						best = r
						best.cost = cost
				if bool(best.ok) and float(best.cost) < 0.35:
					return best
		if bool(best.ok) and float(best.cost) < 1.0:
			return best
	return best


## The face's yaw when the lens is at `at`: toward the listener, but never more than THREE_QUARTER off the lens, and
## never farther than the neck (or the feet) allow.
static func face_yaw_for(at: Vector3, face: Vector3, listener: Vector3, body_yaw: float, turn: float) -> float:
	var to_l := atan2(listener.x - face.x, listener.z - face.z)
	var to_c := atan2(at.x - face.x, at.z - face.z)
	var q := deg_to_rad(THREE_QUARTER)
	var want := to_c + clampf(angle_difference(to_c, to_l), -q, q)
	if turn >= PI:
		return wrapf(want, -PI, PI)
	return wrapf(body_yaw + clampf(angle_difference(body_yaw, want), -turn, turn), -PI, PI)


## One place, measured: {at, face_yaw, off_face (deg), hidden (points of the face behind something, 0..7), shoulders (0..2
## seen), wall_clear, other_near, crossed (someone stands in the line), ok, cost}.
static func judge(space: PhysicsDirectSpaceState3D, at: Vector3, face: Vector3, listener: Vector3, body_yaw: float,
		turn: float, others: Array, skip: Array[RID]) -> Dictionary:
	var fy := face_yaw_for(at, face, listener, body_yaw, turn)
	var to_c := atan2(at.x - face.x, at.z - face.z)
	var off := absf(rad_to_deg(angle_difference(to_c, fy)))
	var d := at.distance_to(face)
	var near := INF
	var crossed := false
	var bulk := 0.0                                   # ...or so near that it fills a side of it
	var crowd := 0.0                                  # a head or hat leaning into the picture beside the face
	for h_v: Variant in others:
		var h: Vector3 = h_v
		if h.distance_to(face) < 0.3:
			continue                                  # the speaker, met again in the crowd
		near = minf(near, at.distance_to(h))
		crossed = crossed or _in_line(at, face, h)
		var dh := at.distance_to(h)
		if dh < d and dh > 0.1:
			bulk = maxf(bulk, _bulk(at, face, h))
			crowd = maxf(crowd, HEAD_R * 1.5 * (1.0 / dh + 1.0 / d) - (h - at).angle_to(face - at))
	var dl := at.distance_to(listener)
	crossed = crossed or _in_line(at, face, listener)
	var cost := maxf(0.0, off - 26.0) * 0.12 + maxf(0.0, LISTENER_LENS_M - dl) * 1.5 + crowd * 4.0 + bulk * BULK_COST
	var out := {"at": at, "face_yaw": fy, "off_face": off, "hidden": 0, "shoulders": 2, "wall_clear": true,
		"other_near": near, "crossed": crossed, "d": d, "ok": false, "cost": cost}
	if crossed or near < OTHER_LENS_M or dl < 0.7 or off > OFF_FACE_MAX:
		out.cost = cost + 8.0 + (4.0 if crossed else 0.0)       # no need to ask the world about it
	if cost > 6.0 and float(out.cost) > 14.0:
		return out
	var side := (face - at).cross(Vector3.UP).normalized()
	for p: Vector3 in [face, face + side * 0.17, face - side * 0.17, face + Vector3(0.0, 0.16, 0.0), face - Vector3(0.0, 0.2, 0.0),
			face + side * 0.22 - Vector3(0.0, 0.22, 0.0), face - side * 0.22 - Vector3(0.0, 0.22, 0.0)]:
		out.hidden += 1 if _blocked(space, at, p, skip) else 0
	if int(out.hidden) < 7:
		for s: float in [1.0, -1.0]:
			out.shoulders -= 1 if _blocked(space, at, face + side * 0.2 * s - Vector3(0.0, 0.4, 0.0), skip) else 0
	else:
		out.shoulders = 0
	var sq := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = CLEAR_M
	sq.shape = ball
	sq.collision_mask = WORLD_MASK
	sq.transform = Transform3D(Basis(), at)
	out.wall_clear = space.intersect_shape(sq, 1).is_empty()
	out.cost += float(out.hidden) * 3.0 + float(2 - int(out.shoulders)) * 1.5 + (0.0 if out.wall_clear else 9.0)
	out.ok = int(out.hidden) == 0 and int(out.shoulders) == 2 and bool(out.wall_clear) and not crossed and near >= OTHER_LENS_M \
		and dl >= 0.7 and off <= OFF_FACE_MAX
	return out


## How much of the picture a head nearer than the face takes, over what is let pass (rad): nothing when it is out of the picture.
static func _bulk(at: Vector3, face: Vector3, head: Vector3) -> float:
	var r := HEAD_R / maxf(at.distance_to(head), 0.1)
	return maxf(0.0, r - BULK_MAX) if (head - at).angle_to(face - at) < SIDE_OF_PICTURE + r else 0.0


## Somebody who was not there when the place was chosen stands in the picture now: before the face, or filling a side of it.
static func in_the_way(at: Vector3, face: Vector3, heads: Array) -> bool:
	return heads.any(func(h: Vector3) -> bool: return h.distance_to(face) >= 0.3 and at.distance_to(h) < at.distance_to(face) and (_in_line(at, face, h) or _bulk(at, face, h) > 0.06))


## Someone whose head is at `head` stands between the lens and the face, or their head covers part of it.
static func _in_line(at: Vector3, face: Vector3, head: Vector3) -> bool:
	var dh := at.distance_to(head)
	var df := at.distance_to(face)
	if dh < df and dh > 0.1 and (head - at).angle_to(face - at) < HEAD_R * (1.0 / dh + 1.0 / df):
		return true
	var pts := Geometry3D.get_closest_points_between_segments(at, at.lerp(face, 0.86), head + Vector3(0.0, 0.2, 0.0), head - Vector3(0.0, 1.3, 0.0))
	return pts[0].distance_to(pts[1]) < SIGHT_M


static func _blocked(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, skip: Array[RID]) -> bool:
	return not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK, skip)).is_empty()
