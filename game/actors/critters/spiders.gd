class_name Spiders
extends Node3D
## A spider in most big cobwebs, waiting in the middle of its web. It twitches a leg now and then;
## come close and it scuttles up into the corner, and creeps back out once you have gone.

const SCARE := 1.6                  # metres
const SAFE := 3.0

## A sound-worthy moment (kind names a sound in audio/sounds.json), at a scene position.
signal noise(kind: StringName, at: Vector3)

var _world: CritterWorld
var _spiders: Array[Dictionary] = []
var _mm: Array[MultiMeshInstance3D] = []
var _rng := RealmRng.Cursor.new(1, 0, RealmRng.STREAM_MON_BESTIARY, RealmRng.hash_string("spiders"))


func setup(world: CritterWorld, webs: Array) -> void:
	_world = world
	for i in webs.size():
		if VoxelVolume.hash3(i, 5, 3) > 0.7:
			continue
		var w: Dictionary = webs[i]
		var a: Vector3 = w.a
		var d: Vector3 = w.d
		var size: float = w.size
		var corner: Vector3 = w.corner
		# The web hangs from the corner, sloping down and out; the spider sits a third of the way in,
		# its back to the room, head toward the corner.
		var mid := corner + a * size * 0.3 + d * size * 0.3 - Vector3(0, size * 0.22, 0)
		var u := (a - Vector3(0, 0.5, 0)).normalized()
		var v := (d - Vector3(0, 0.5, 0)).normalized()
		var n := u.cross(v).normalized()
		if n.dot(a + d) > 0.0:
			n = -n
		var home := world.to_scene(mid)
		var hide := world.to_scene(corner + (a + d) * 0.8 - Vector3(0, 0.6, 0))
		_spiders.append({home = home, hide = hide, n = n, pos = home, t = 0.0, scared = false, phase = 0.0, twitch = _rng.next_range(1.0, 6.0)})
	var frames := CritterModels.new().flipbook(&"spider", 2)
	for f in 2:
		var mmi := world.multimesh(frames[f], _spiders.size())
		add_child(mmi)
		_mm.append(mmi)


func _process(delta: float) -> void:
	var eye: Vector3 = _world.player.call()
	var lists: Array = [[], []]
	for s: Dictionary in _spiders:
		var d := eye.distance_to(s.home)
		if d < SCARE:
			if not s.scared:
				noise.emit(&"spider_scuttle", s.pos)
			s.scared = true
		elif d > SAFE:
			s.scared = false
		var goal: Vector3 = s.hide if s.scared else s.home
		var to: Vector3 = goal - s.pos
		var speed := 0.35 if s.scared else 0.05
		var moving := to.length() > 0.003
		if moving:
			s.pos += to.normalized() * minf(to.length(), speed * delta)
			s.phase += delta * (14.0 if s.scared else 5.0)
		else:
			s.twitch -= delta
			if s.twitch < 0.0:
				s.phase += 1.0
				s.twitch = _rng.next_range(1.5, 7.0)
		var fwd: Vector3 = (to if moving else (s.hide - s.home))
		fwd = (fwd - s.n * fwd.dot(s.n)).normalized()
		if not moving and to.length() <= 0.003 and not s.scared:
			fwd = (s.hide - s.home)
			fwd = (fwd - s.n * fwd.dot(s.n)).normalized()
		var x: Vector3 = (s.n as Vector3).cross(fwd).normalized()
		(lists[int(s.phase) % 2] as Array).append(Transform3D(Basis(x, s.n, x.cross(s.n)), s.pos))
	for f in 2:
		var mm := _mm[f].multimesh
		var l: Array = lists[f]
		mm.visible_instance_count = l.size()
		for i in l.size():
			mm.set_instance_transform(i, l[i])
