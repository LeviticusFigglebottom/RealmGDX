class_name CloakRide
extends RefCounted
## The cloak of somebody on a horse, or on his way up or down: two weights on a string from the neck, one at the cloth's bend and
## one at its hem. They fall, the air holds them back as he rides, and they lie on what is behind him (HorseBody.cloth_bodies): over
## the cantle, on her croup, against her side. They have their own weight, so they come late when he swings and lift at a gallop.
## The cloth is as wide as his shoulders all the way: its lower half turns after him in its own time, and where it lies on her its
## edges hang down on both sides of her. (VoxelRig._cloak_hangs' own rule turned one stiff length out over the saddle: from the side
## it was a tube that stood off his back.)

const FALLS := 9.8
const AIR := 1.0                  # how much the air holds against the flat of the cloth (1/m)
const UNDER := 0.030              # ... and lifts it, by the square of his way (1/m)
const FLUTTER := 1.1              # m/s2 for each m/s: a wave that runs down it
const TAMES := 2.2                # 1/s
const JOLT := 32.0                # m/s2: no stronger than this does the horse jerk at it
const WIND_S := 0.2               # his way counts for the air when he has kept it so long
const OUT_S := 0.35               # back to the rule of a man on foot, in so long
const FAR := 1.2                  # m in a step: he was put elsewhere
const LINING := 0.6 / 16.0        # the cloth's inner face is so much further out than the string
const HIS_BACK := 2.9 / 16.0      # behind the middle of his hips, no nearer
const COMES_ROUND := 5.0          # 1/s: how soon the lower half faces as his shoulders do
const LIES_DEEP := 1.7            # the edges hang so much further down where it lies on her ...
const FLIES_FLAT := 0.65          # ... and it is so much flatter in the wind
const STRAPPED := 0.30            # rad: what is on his back lets it go out so far

static var on_nothing := false    # planted: no horse under it
static var no_air := false        # planted: nothing lifts it

var w := 0.0                      # 0 .. 1: how far it is this, and not the rule on foot
var low := Transform3D()          # the cloak's lower bone and its hem's, in the trunk's space
var hem := Transform3D()
var lies := 0.0                   # 0 .. 1: its lower half lies on her
var q: Array[Vector3] = [Vector3.INF, Vector3.INF]          # the two weights, from the neck (world's axes, m)
var _v: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _neck := Vector3.INF
var _way := Vector3.ZERO
var _wind := Vector3.ZERO
var _side := Vector3.ZERO
var _deep := 1.0
var _t := 0.0
var _touch := 0.0


## `x`: the trunk, `hips`: his hips, as drawn, in the world; `at`, `bend`, `tip`: neck, bend and hem at rest on the trunk; `was_low`,
## `was_hem`: both bones as they are now, on the trunk. `under`: capsules {a, b, r} in the world.
func step(dt: float, x: Transform3D, hips: Transform3D, at: Vector3, bend: Vector3, tip: Vector3, was_low: Transform3D, was_hem: Transform3D, under: Array, strapped: bool) -> void:
	var neck := x * at
	var long := [x.basis.get_scale().y * at.distance_to(bend), x.basis.get_scale().y * bend.distance_to(tip)]
	var flat_back := -(hips.basis.z - Vector3.UP * hips.basis.z.y).normalized()
	var fresh := q[0] == Vector3.INF or neck.distance_to(_neck) > FAR
	if fresh:
		if q[0] == Vector3.INF:
			q = [x * (was_low * bend) - neck, x * (was_hem * tip) - neck]
		_v = [Vector3.ZERO, Vector3.ZERO]
		_neck = neck
		_way = Vector3.ZERO if dt <= 0.0 else _way
		_side = x.basis.x.normalized()
	var acc := Vector3.ZERO
	if dt > 0.0 and not fresh:
		var way := (neck - _neck) / dt
		acc = ((way - _way) / dt).limit_length(JOLT)
		_way = way
		_wind = _wind.lerp(way.limit_length(18.0), 1.0 - exp(-dt / WIND_S))
	_neck = neck
	var settle := dt <= 0.0
	var steps := 90 if settle else clampi(ceili(dt * 120.0), 1, 6)
	var h := 1.0 / 60.0 if settle else minf(dt, 0.1) / float(steps)
	var most := STRAPPED if strapped else 9.0
	for _i in steps:
		_t += h
		var had: Array[Vector3] = [q[0], q[1]]
		for i in 2:
			var along := (q[i] - (Vector3.ZERO if i == 0 else q[0])).normalized()
			var f := Vector3.DOWN * FALLS - acc
			if not no_air:
				var air := _v[i] + _wind
				var on := air - along * along.dot(air)
				var speed := _wind.length()
				var over := along.cross(x.basis.x.normalized()).normalized()
				f -= on * (AIR * on.length() / (1.0 + AIR * on.length() * h))
				f += Vector3.UP * (UNDER * speed * speed) + over * (FLUTTER * speed * sin(_t * (9.0 + speed) - 1.9 * i))
			_v[i] = (_v[i] + f * h) * exp(-TAMES * h)
			q[i] += _v[i] * h
		_touch = 0.0
		for _k in 3:
			_keep(neck, x, flat_back, hips.origin, long, at, bend, most, under)
		for i in 2:
			_v[i] = ((q[i] - had[i]) / h).limit_length(9.0) * (0.3 if settle else 1.0)
	lies = lerpf(lies, _touch, 1.0 if settle else 1.0 - exp(-8.0 * dt))
	_lay(x, at, bend, tip, under, 0.0 if settle else dt)


func _keep(neck: Vector3, x: Transform3D, back: Vector3, hips: Vector3, long: Array, at: Vector3, bend: Vector3, most: float, under: Array) -> void:
	if not on_nothing:
		for k in under.size():
			var c: Dictionary = under[k]
			var a: Vector3 = (c.a as Vector3) - neck
			var b: Vector3 = (c.b as Vector3) - neck
			var r := float(c.r) - LINING
			for i in 2:
				var from := Vector3.ZERO if i == 0 else q[0]
				var near := Geometry3D.get_closest_points_between_segments(from, q[i], a, b)
				var d := near[0] - near[1]
				if d.y < 0.0:                      # her sides fall straight from there
					d.y = 0.0
				var far := d.length()
				if far >= r:
					continue
				if far < 0.02:
					d = Vector3.UP
				var push := d.normalized() * (r - far)
				var u := clampf(near[0].distance_to(from) / maxf(from.distance_to(q[i]), 0.001), 0.0, 1.0)
				if i == 0:
					q[0] += push * minf(1.0 / maxf(u, 0.25), 2.0)
				else:
					q[0] += push * (1.0 - u)
					q[1] += push * maxf(u, 0.35)
					if k < 2:                       # (the cantle alone is not her back)
						_touch = 1.0
	# his own back is there: the trunk above, his hips and what he wears round them below
	var local := x.affine_inverse() * (neck + q[0])
	var rest_z := lerpf(at.z, bend.z, clampf((at.y - local.y) / maxf(at.y - bend.y, 0.01), 0.0, 1.0))
	if local.z > rest_z:
		local.z = rest_z
		q[0] = x * local - neck
	var off := (neck + q[1] - hips).dot(back) - HIS_BACK
	if off < 0.0:
		q[1] -= back * off
	var rest := x.basis * (bend - at)
	var turn := rest.angle_to(q[0])
	if turn > most:
		q[0] = q[0].rotated(q[0].cross(rest).normalized(), turn - most)
	q[0] = q[0].normalized() * float(long[0])
	q[1] = q[0] + (q[1] - q[0]).normalized() * float(long[1])


func _lay(x: Transform3D, at: Vector3, bend: Vector3, tip: Vector3, under: Array, dt: float) -> void:
	var inv := x.basis.inverse()
	var p0 := at + inv * q[0]
	var turn := Basis(Quaternion((bend - at).normalized(), (p0 - at).normalized()))
	low = Transform3D(turn, at - turn * at)
	# the lower half: as his shoulders face, late; along her back where it lies there
	var to := x.basis.x.normalized()
	if not under.is_empty() and lies > 0.0:
		var c: Dictionary = under[0]
		var hers := Vector3.UP.cross((c.b as Vector3) - (c.a as Vector3)).normalized()
		to = to.lerp(hers * (1.0 if hers.dot(to) >= 0.0 else -1.0), 0.8 * lies).normalized()
	_side = to if dt <= 0.0 else _side.slerp(to, 1.0 - exp(-COMES_ROUND * dt)).normalized() if _side.dot(to) > -0.98 else to
	var down := (inv * (q[1] - q[0])).normalized()
	var across := inv * _side
	across = (across - down * across.dot(down)).normalized()
	var rest_down := (tip - bend).normalized()
	var rest_in := Vector3.RIGHT.cross(rest_down)
	var goal := lerpf(lerpf(1.0, FLIES_FLAT, smoothstep(5.0, 10.0, _wind.length())), LIES_DEEP, lies)
	_deep = goal if dt <= 0.0 else lerpf(_deep, goal, 1.0 - exp(-6.0 * dt))
	var now := Basis(across, down, across.cross(down) * _deep) * Basis(Vector3.RIGHT, rest_down, rest_in).inverse()
	hem = Transform3D(now, p0 - now * bend)


func reset() -> void:
	q = [Vector3.INF, Vector3.INF]
	w = 0.0
	lies = 0.0
