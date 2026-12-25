class_name Flyers
extends Node3D
## Things in the air: moths round the lamps and candles, bats in their roosts, flies over the dead.
##  - Moths loop lazily about a flame, now and then darting in to bump it. Three wing frames.
##  - Bats hang head-down under the ceiling, stretching a wing now and then. Come near and the roost
##    bursts: they swoop about the room in looping flight, then one by one go back to hang.
##  - Flies: a small buzzing cloud over bones and meat (particles).
## P1 perf (round six, Pillar P8 NPC-cheap): a moth keeps one slot in each wing frame and is written only when it
## moves; one beyond NEAR metres or out of view moves on every SLOW-th frame with the time it missed. While every
## roost is quiet and far, the bats are posed on every SLOW-th frame too.

const MOTH_ACTIVE := 18.0           # metres
const ROOST_SCARE := 7.0            # metres
const BAT_HANG_M := 0.0825          # from the bat's middle up to its feet (data/creatures/bat.json: foot at 6.6 x size 0.2)
const BAT_FLIGHT := Vector2(7.0, 12.0)   # seconds aloft
const NEAR := 8.0                   # metres: a moth nearer than this and on screen moves every frame
const BATS_NEAR := 30.0             # metres: a roost nearer than this, or bats in the air, pose every frame
const SLOW := 4                     # frames between updates of what is out of view or further off
const HIDDEN := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)

## A sound-worthy moment (kind names a sound in audio/sounds.json), at a scene position.
signal noise(kind: StringName, at: Vector3)

var _world: CritterWorld
var _moths: Array[Dictionary] = []
var _moth_mm: Array[MultiMeshInstance3D] = []
var _roosts: Array[Dictionary] = []
var _bat_crowd: CreatureCrowd
var _bats := 0
var _t := 0.0
var _frame := 0
var _bat_acc := 0.0
var _rng := RealmRng.Cursor.new(1, 0, RealmRng.STREAM_MON_BESTIARY, RealmRng.hash_string("flyers"))


func setup(world: CritterWorld, lights: Array, roosts: Array, flies: Array) -> void:
	_world = world
	var models := CritterModels.new()
	# Moths: one or two at most lights.
	var frames := models.flipbook(&"moth", 3)
	for i in lights.size():
		var c: Vector3 = lights[i]
		var n := 1 + (1 if VoxelVolume.hash3(i, 3, 7) < 0.4 else 0)
		for k in n:
			_moths.append({light = world.to_scene(c), a = _rng.next_f01() * TAU, b = _rng.next_f01() * TAU, r = _rng.next_range(0.1, 0.32),
					w = _rng.next_range(1.2, 2.6) * (1.0 if _rng.next_f01() < 0.5 else -1.0), dart = 0.0, flap = _rng.next_f01() * 10.0, pos = Vector3.ZERO,
					acc = 0.0, shown = -1})
	for f in 3:
		var mmi := world.multimesh(frames[f], _moths.size())
		for i in _moths.size():
			mmi.multimesh.set_instance_transform(i, HIDDEN)
		mmi.multimesh.visible_instance_count = _moths.size()
		add_child(mmi)
		_moth_mm.append(mmi)
	for i in _moths.size():
		var m: Dictionary = _moths[i]
		m.pos = _moth_target(m)
		_place_moth(i)
	# Bats.
	for r: Dictionary in roosts:
		var bats: Array[Dictionary] = []
		for s: Vector3 in r.spots:
			var hang := world.to_scene(s) - Vector3(0, BAT_HANG_M, 0)
			bats.append({hang = hang, pos = hang, vel = Vector3.ZERO, state = 0, timer = 0.0, flap = _rng.next_f01() * 4.0,
					stretch = _rng.next_range(3.0, 12.0), goal = hang, play = CreatureCrowd.Play.new()})
			_bats += 1
		_roosts.append({bats = bats, lo = world.to_scene(r.lo), hi = world.to_scene(r.hi), centre = world.to_scene((r.lo + r.hi) * 0.5)})
	if _bats > 0:
		_bat_crowd = CreatureCrowd.make("BatCrowd", "bat", [], _bats)
		add_child(_bat_crowd)
	for p: Vector3 in flies:
		add_child(_fly_cloud(world.to_scene(p)))


func _process(delta: float) -> void:
	_t += delta
	_frame += 1
	var eye: Vector3 = _world.player.call()
	_update_moths(eye, delta)
	_bat_acc += delta
	if _frame % SLOW == 0 or not _bats_quiet(eye):
		_update_bats(eye, minf(_bat_acc, 0.25))
		_bat_acc = 0.0


## Every roost far off and every bat hanging (nothing to see but a slow sway).
func _bats_quiet(eye: Vector3) -> bool:
	for r: Dictionary in _roosts:
		if r.get("alarmed", false) or eye.distance_to(r.centre) < BATS_NEAR:
			return false
		for b: Dictionary in r.bats:
			if b.state != 0:
				return false
	return true


# ---------- moths ----------

func _update_moths(eye: Vector3, dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	for i in _moths.size():
		var m: Dictionary = _moths[i]
		var c: Vector3 = m.light
		var d := c.distance_to(eye)
		if d >= MOTH_ACTIVE:
			continue
		m.acc += dt
		if (d >= NEAR or (cam != null and not cam.is_position_in_frustum(c))) and (i + _frame) % SLOW != 0:
			continue
		var delta: float = minf(m.acc, 0.25)
		m.acc = 0.0
		m.a += m.w * delta
		m.b += delta * 1.7
		m.dart = maxf(0.0, m.dart - delta)
		if m.dart <= 0.0 and _rng.next_f01() < delta * 0.25:
			m.dart = 0.5
			if m.pos.distance_to(eye) < 4.0:
				noise.emit(&"moth_flutter" if _rng.next_f01() < 0.5 else &"moth_tap", m.pos)
		var target := _moth_target(m)
		var prev: Vector3 = m.pos
		m.pos = prev.lerp(target, minf(1.0, delta * (9.0 if m.dart > 0.0 else 5.0)))
		m.flap += delta * 26.0
		var vel: Vector3 = m.pos - prev
		m.vel = vel if vel.length() > 0.0001 else m.get("vel", Vector3(0, 0, 1))
		_place_moth(i)


## Where moth m is flying to now: round its light, or darting in close to bump it.
static func _moth_target(m: Dictionary) -> Vector3:
	var r: float = m.r * (0.25 if m.dart > 0.0 else 1.0)
	return (m.light as Vector3) + Vector3(cos(m.a) * r, 0.06 + sin(m.b) * 0.07 + sin(m.a * 2.3) * 0.03, sin(m.a) * r)


## Writes moth i into its slot of the wing frame it is in, and hides it in the frame it was in before.
func _place_moth(i: int) -> void:
	var m: Dictionary = _moths[i]
	var f: int = [0, 1, 2, 1][int(m.flap) % 4]
	var fwd: Vector3 = m.get("vel", Vector3(0, 0, 1))
	fwd.y *= 0.3
	_moth_mm[f].multimesh.set_instance_transform(i, _face(m.pos, fwd, Vector3.UP))
	if m.shown != f:
		if m.shown >= 0:
			_moth_mm[m.shown].multimesh.set_instance_transform(i, HIDDEN)
		m.shown = f


static func _face(pos: Vector3, fwd: Vector3, up: Vector3) -> Transform3D:
	var z := fwd.normalized() if fwd.length() > 0.0001 else Vector3(0, 0, 1)
	var x := up.cross(z)
	if x.length() < 0.001:
		x = Vector3(1, 0, 0)
	x = x.normalized()
	return Transform3D(Basis(x, z.cross(x), z), pos)


# ---------- bats ----------

func _update_bats(eye: Vector3, delta: float) -> void:
	if _bat_crowd == null:
		return
	_bat_crowd.begin()
	for r: Dictionary in _roosts:
		var near := eye.distance_to(r.centre) < ROOST_SCARE * 2.5 and _any_close(r, eye)
		if near and not r.get("alarmed", false):
			noise.emit(&"bats_takeoff", r.centre)
		r.alarmed = near
		for b: Dictionary in r.bats:
			match b.state:
				0:  # hanging
					b.stretch -= delta
					if near:
						b.state = 1
						b.timer = _rng.next_range(0.0, 0.8)    # they go one after another
					elif b.stretch < -0.8:
						b.stretch = _rng.next_range(4.0, 14.0)
				1:  # about to drop
					b.timer -= delta
					if b.timer <= 0.0:
						b.state = 2
						b.timer = _rng.next_range(BAT_FLIGHT.x, BAT_FLIGHT.y)
						b.vel = Vector3(_rng.next_range(-1.0, 1.0), -1.5, _rng.next_range(-1.0, 1.0))
						b.goal = _wander_goal(r)
				2:  # flying
					b.timer -= delta
					_fly(b, r, delta)
					if b.pos.distance_to(eye) < 2.5 and _rng.next_f01() < delta * 0.6:
						noise.emit(&"bat_flap", b.pos)
					if b.timer <= 0.0 and not near:
						b.state = 3
				3:  # returning to hang
					var to: Vector3 = b.hang - b.pos
					b.vel = b.vel.lerp(to.normalized() * minf(3.0, to.length() * 3.0 + 0.5), minf(1.0, delta * 3.0))
					b.pos += b.vel * delta
					b.flap += delta * 14.0
					if to.length() < 0.05:
						b.state = 0
						b.pos = b.hang
						b.vel = Vector3.ZERO
					elif near:
						b.state = 2
						b.timer = _rng.next_range(BAT_FLIGHT.x, BAT_FLIGHT.y)
			if b.state <= 1:
				# Head down under the ceiling: the model's forward points down, its back to the wall.
				var sway := sin(_t * 0.9 + b.flap) * 0.08
				var stretch: bool = b.stretch < 0.0
				var t := Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5).rotated(Vector3.UP, b.flap + sway), b.hang)
				_bat_crowd.advance(b.play, "stretch" if stretch else "hang", delta, 0.0, 0.25)
				_bat_crowd.add(t, b.play)
			else:
				var v: Vector3 = b.vel
				var bank := clampf(v.cross(Vector3.UP).dot(b.get("acc", Vector3.ZERO)) * 0.2, -0.6, 0.6)
				# Climbing it beats hard; dropping or turning in it spreads its wings a moment longer.
				_bat_crowd.advance(b.play, "fly", delta * clampf(1.0 + v.y * 0.15, 0.7, 1.4), 0.0, 0.15)
				_bat_crowd.add(_face(b.pos, v, Vector3.UP.rotated(v.normalized() if v.length() > 0.01 else Vector3.FORWARD, bank)), b.play)
	_bat_crowd.finish()


func _any_close(r: Dictionary, eye: Vector3) -> bool:
	for b: Dictionary in r.bats:
		if (b.hang as Vector3).distance_to(eye) < ROOST_SCARE:
			return true
	return false


func _wander_goal(r: Dictionary) -> Vector3:
	var lo: Vector3 = r.lo
	var hi: Vector3 = r.hi
	return Vector3(_rng.next_range(lo.x, hi.x), _rng.next_range(lerpf(lo.y, hi.y, 0.35), hi.y), _rng.next_range(lo.z, hi.z))


## Looping flight: steer toward a goal at speed, pick a new goal on arrival; banks into its turns.
func _fly(b: Dictionary, r: Dictionary, delta: float) -> void:
	var to: Vector3 = b.goal - b.pos
	if to.length() < 0.6:
		b.goal = _wander_goal(r)
	var want := to.normalized() * 4.2
	var acc: Vector3 = (want - b.vel) * 2.2
	b.acc = acc
	b.vel += acc * delta
	b.vel = (b.vel as Vector3).limit_length(5.0)
	b.pos += b.vel * delta
	b.flap += delta * 11.0
	var lo: Vector3 = r.lo
	var hi: Vector3 = r.hi
	b.pos = (b.pos as Vector3).clamp(lo, hi)


# ---------- flies ----------

func _fly_cloud(at: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 12
	p.lifetime = 3.0
	p.preprocess = 3.0
	p.position = at
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.18
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = 0.2
	pm.initial_velocity_max = 0.5
	pm.gravity = Vector3.ZERO
	pm.damping_min = 0.5
	pm.damping_max = 1.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 6.0
	pm.turbulence_noise_scale = 0.6
	pm.turbulence_noise_speed = Vector3(0.6, 0.6, 0.6)
	pm.radial_accel_min = -1.2                         # pulled back in toward the middle
	pm.radial_accel_max = -0.6
	p.process_material = pm
	var body := BoxMesh.new()
	body.size = Vector3(0.006, 0.005, 0.009)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#141210")
	m.roughness = 0.6
	body.material = m
	p.draw_pass_1 = body
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
	return p
