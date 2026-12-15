class_name RatPack
extends Node3D
## The dungeon's rats. Each keeps to the foot of the walls around the place it lives, in short
## dashes with pauses between: it stops to sniff the air, sits up to wash its face, or watches you.
## Come close and it bolts the other way, then freezes in cover until you leave.
## Rigged (CritterModels.rat): the legs trot in diagonal pairs, the body bobs, the head sniffs and
## turns, the tail sways and trails behind every turn.

const HOME_RADIUS := 56.0           # voxels it strays from where it lives
const SCARE := 34.0                 # voxels: closer than this and it runs
const RUN := 20.0                   # voxels per second when bolting
const TROT := 7.0
const ACTIVE := 26.0                # metres: beyond this a rat is hidden and does nothing

enum Mode { PAUSE, SNIFF, WASH, TROT, BOLT, FREEZE }

## A sound-worthy moment (kind names a sound in audio/sounds.json), at a scene position.
signal noise(kind: StringName, at: Vector3)

var _world: CritterWorld
var _rats: Array[Dictionary] = []
var _t := 0.0
var _rng := RealmRng.Cursor.new(1, 0, RealmRng.STREAM_MON_BESTIARY, RealmRng.hash_string("rat_pack"))


func setup(world: CritterWorld, spawns: Array) -> void:
	_world = world
	var model := CritterModels.new().rat()
	for i in spawns.size():
		var s: Dictionary = spawns[i]
		var rig := CritterRig.new().setup(model, world.material)
		add_child(rig)
		var f: Vector3 = s.facing
		var pos: Vector3 = s.pos
		var fy := world.floor_near(pos.x, pos.z, pos.y, 4, 6)
		if fy > -1000:
			pos.y = fy
		_rats.append({rig = rig, pos = pos, home = pos, heading = atan2(f.x, f.z), turn = 0.0,
				mode = Mode.PAUSE, timer = _rng.next_range(0.5, 3.0), speed = 0.0, phase = _rng.next_f01() * TAU,
				hand = -1.0 if i % 2 == 0 else 1.0, look = 0.0, seed = float(i) * 7.31})
		_pose(_rats[i], 0.0)


func _process(delta: float) -> void:
	_t += delta
	var eye: Vector3 = _world.player.call()
	var pv := _world.to_voxel(eye)
	for r: Dictionary in _rats:
		var rig: CritterRig = r.rig
		var near := rig.global_position.distance_to(eye) < ACTIVE
		rig.visible = near
		if not near:
			continue
		_think(r, pv, delta)
		_move(r, delta)
		_pose(r, delta)


# ---------- behaviour ----------

func _think(r: Dictionary, pv: Vector3, delta: float) -> void:
	var to_player := Vector2(pv.x - r.pos.x, pv.z - r.pos.z)
	var close := to_player.length() < SCARE and absf(pv.y - r.pos.y) < 40.0
	r.timer -= delta
	if close and r.mode != Mode.BOLT:
		# Bolt away from the player, angled toward the nearer wall side.
		r.mode = Mode.BOLT
		noise.emit(&"rat_skitter", _world.to_scene(r.pos))
		if _rng.next_f01() < 0.6:
			noise.emit(&"rat_squeak", _world.to_scene(r.pos))
		r.heading = atan2(-to_player.x, -to_player.y) + _rng.next_range(-0.5, 0.5)
		r.timer = _rng.next_range(1.2, 2.2)
		return
	if r.timer > 0.0:
		return
	match r.mode:
		Mode.BOLT:
			r.mode = Mode.FREEZE
			r.timer = _rng.next_range(2.0, 4.0)
		Mode.TROT:
			var roll := _rng.next_f01()
			r.mode = Mode.SNIFF if roll < 0.5 else (Mode.WASH if roll < 0.65 else Mode.PAUSE)
			if r.mode == Mode.SNIFF and _rng.next_f01() < 0.4:
				noise.emit(&"rat_sniff", _world.to_scene(r.pos))
			r.timer = _rng.next_range(0.8, 2.6)
		_:
			if close:
				r.timer = 0.5                               # still watched: stay frozen
				return
			r.mode = Mode.TROT
			r.timer = _rng.next_range(0.5, 1.8)
			r.heading += _rng.next_range(-1.2, 1.2)
			var home := Vector2(r.home.x - r.pos.x, r.home.z - r.pos.z)
			if home.length() > HOME_RADIUS * 0.6:
				r.heading = atan2(home.x, home.y) + _rng.next_range(-0.6, 0.6)


func _move(r: Dictionary, delta: float) -> void:
	var want := RUN if r.mode == Mode.BOLT else (TROT if r.mode == Mode.TROT else 0.0)
	r.speed = move_toward(r.speed, want, delta * (60.0 if want > r.speed else 40.0))
	if r.speed < 0.01:
		r.turn = 0.0
		return
	var turned := 0.0
	# Keep a wall at its side: feel for one beside it and lean toward it.
	var side_dir: Vector2 = Vector2(cos(r.heading), -sin(r.heading)) * r.hand
	var wall_near := _world.solid(floori(r.pos.x + side_dir.x * 3.0), floori(r.pos.y), floori(r.pos.z + side_dir.y * 3.0))
	if not wall_near and r.mode == Mode.TROT:
		r.heading += r.hand * 0.6 * delta
		turned += r.hand * 0.6 * delta
	for attempt in 6:
		var dir := Vector2(sin(r.heading), cos(r.heading))
		var step: Vector2 = dir * r.speed * delta
		var ahead := Vector2(r.pos.x, r.pos.z) + dir * 3.0
		var fy := _world.floor_near(ahead.x, ahead.y, r.pos.y, 2, 2)
		if fy > -1000 and absf(fy - r.pos.y) <= 2.0:
			var nfy := _world.floor_near(r.pos.x + step.x, r.pos.z + step.y, r.pos.y, 2, 2)
			if nfy > -1000:
				r.pos.x += step.x
				r.pos.z += step.y
				r.pos.y = move_toward(r.pos.y, nfy, delta * 30.0)
				break
		# Blocked: turn away from the wall (the way it keeps its wall).
		var t: float = -r.hand * _rng.next_range(0.6, 1.4)
		r.heading += t
		turned += t
	var home := Vector2(r.home.x - r.pos.x, r.home.z - r.pos.z)
	if home.length() > HOME_RADIUS and r.mode == Mode.TROT:
		var want_h := atan2(home.x, home.y)
		var d := wrapf(want_h - r.heading, -PI, PI)
		r.heading += clampf(d, -2.0 * delta, 2.0 * delta)
		turned += clampf(d, -2.0 * delta, 2.0 * delta)
	r.turn = lerpf(r.turn, clampf(turned / maxf(delta, 0.001), -4.0, 4.0), minf(1.0, delta * 6.0))


# ---------- the body ----------

func _pose(r: Dictionary, delta: float) -> void:
	var rig: CritterRig = r.rig
	var moving := clampf(r.speed / RUN, 0.0, 1.0)
	r.phase += delta * (6.0 + r.speed * 1.4)
	var p: float = r.phase
	var trot := clampf(r.speed / TROT, 0.0, 1.0)
	var swing := 0.55 * trot + 0.25 * moving
	rig.position = _world.to_scene(r.pos)
	rig.rotation = Vector3(0.0, r.heading, 0.0)
	var body := rig.part(&"body")
	var head := rig.part(&"head")
	var wash: bool = r.mode == Mode.WASH
	var sniff: bool = r.mode == Mode.SNIFF or r.mode == Mode.FREEZE
	# Sitting up to wash: the body tips back onto the haunches, the hands go to the face.
	var sit := 0.0
	if wash:
		sit = 1.0
	r.look = lerpf(r.look, sit, minf(1.0, delta * 5.0))
	var up: float = r.look
	body.position = rig.rest(&"body") + Vector3(0.0, absf(sin(p)) * 0.006 * trot + up * 0.035, -up * 0.02)
	body.rotation = Vector3(-up * 0.95 + sin(p * 2.0) * 0.03 * trot, 0.0, 0.0)
	var sn := sin(_t * 19.0 + r.seed) * 0.06 if sniff else 0.0
	var watch := 0.0
	if r.mode == Mode.FREEZE:
		var pv := _world.player_voxel()
		watch = clampf(wrapf(atan2(pv.x - r.pos.x, pv.z - r.pos.z) - r.heading, -PI, PI), -0.9, 0.9)
	head.rotation = Vector3(-0.25 * (1.0 if sniff else 0.0) + sn + up * 0.7 + sin(p) * 0.04 * trot,
			watch + sin(_t * 1.3 + r.seed) * 0.15 * (1.0 - trot), 0.0)
	var wash_hands := sin(_t * 9.0) * 0.25 if wash else 0.0
	rig.part(&"leg_fl").rotation.x = sin(p) * swing - up * 1.6 + wash_hands
	rig.part(&"leg_fr").rotation.x = sin(p + PI) * swing - up * 1.6 - wash_hands
	rig.part(&"leg_hl").rotation.x = sin(p + PI) * swing + up * 0.9
	rig.part(&"leg_hr").rotation.x = sin(p) * swing + up * 0.9
	# The tail sways and trails the turn; it lifts a little off the floor at its root.
	for i in 8:
		var seg := rig.part(StringName("tail%d" % i))
		var wave := sin(_t * (2.2 + moving * 6.0) - i * 0.7 + r.seed) * (0.08 + 0.1 * (1.0 - trot))
		seg.rotation = Vector3(0.12 if i == 0 else (-0.03 if i < 3 else 0.0), wave - r.turn * 0.05, 0.0)
