class_name Crawlers
extends Node3D
## Beetles and roaches on the floors, walls and ceilings of the damp places. Each bug walks a face of
## the voxel world: where its way runs into a wall it climbs it, where the face ends at an edge it
## goes over onto the next face, so they wander up walls and across ceilings like the real things.
## They stop and start, keep to their haunt, and scatter from a foot that comes near.
## Drawn with MultiMesh, two flipbook frames of legs per kind (CritterModels).

const KINDS := {
	&"beetle": {speed = 0.9, dash = 1.6, pause = 0.5},     # voxels per second; dash = speed when fleeing x
	&"roach": {speed = 4.0, dash = 3.0, pause = 0.35},
}
const SCARE := 14.0                 # voxels
const ACTIVE := 22.0                # metres: beyond this, bugs keep still

## A sound-worthy moment (kind names a sound in audio/sounds.json), at a scene position.
signal noise(kind: StringName, at: Vector3)

var _world: CritterWorld
var _bugs: Array[Dictionary] = []
var _mm: Dictionary = {}            # kind -> [MultiMeshInstance3D frame 0, frame 1]
var _rng := RealmRng.Cursor.new(1, 0, RealmRng.STREAM_MON_BESTIARY, RealmRng.hash_string("crawlers"))


func setup(world: CritterWorld, zones: Array) -> void:
	_world = world
	var models := CritterModels.new()
	var counts := {}
	for z: Dictionary in zones:
		for k: StringName in z.kinds:
			counts[k] = counts.get(k, 0) + int(z.count / float(z.kinds.size()) + 0.5)
	for kind: StringName in counts:
		var frames := models.flipbook(kind, 2)
		var pair: Array = []
		for f in 2:
			var mmi := world.multimesh(frames[f], counts[kind])
			add_child(mmi)
			pair.append(mmi)
		_mm[kind] = pair
	var seed := 0
	for z: Dictionary in zones:
		var n: int = z.count
		for i in n:
			seed += 1
			var kind: StringName = z.kinds[i % z.kinds.size()]
			var b := _spawn(z.centre, z.radius, seed)
			if b.is_empty():
				continue
			b.kind = kind
			b.centre = z.centre
			b.radius = z.radius
			_bugs.append(b)


## A bug on a random face near the centre: dropped onto the floor, or walked to a wall.
func _spawn(centre: Vector3, radius: float, seed: int) -> Dictionary:
	for t in 20:
		var a := VoxelVolume.hash3(seed, t, 1) * TAU
		var d := sqrt(VoxelVolume.hash3(seed, t, 2)) * radius
		var x := centre.x + cos(a) * d
		var z := centre.z + sin(a) * d
		var fy := _world.floor_near(x, z, centre.y + 8, 10, 30, 1)
		if fy < -999:
			continue
		var p := Vector3(x, fy, z)
		var n := Vector3i(0, 1, 0)
		if VoxelVolume.hash3(seed, t, 3) < 0.45:
			# Walk to the nearest wall and start up it a little way.
			var dirs: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
			var dv := dirs[int(VoxelVolume.hash3(seed, t, 4) * 3.99)]
			var q := Vector3i(floori(x), fy + 1 + int(VoxelVolume.hash3(seed, t, 5) * 8.0), floori(z))
			var steps := 0
			while steps < 24 and not _world.solid(q.x + dv.x, q.y, q.z + dv.z):
				q += dv
				steps += 1
			if steps < 24 and not _world.solid(q.x, q.y, q.z):
				n = -dv
				p = Vector3(q) + Vector3(0.5, 0.5, 0.5)
				# Sit on the face: the coordinate along the normal is the face itself.
				if dv.x != 0:
					p.x = q.x + (1.0 if dv.x > 0 else 0.0)
				else:
					p.z = q.z + (1.0 if dv.z > 0 else 0.0)
		var tang := _any_tangent(n, VoxelVolume.hash3(seed, t, 6) * TAU)
		return {p = p, n = n, dir = tang, speed = 0.0, timer = _rng.next_range(0.0, 2.0), moving = false, phase = _rng.next_f01() * 2.0, flee = 0.0}
	return {}


func _any_tangent(n: Vector3i, ang: float) -> Vector3:
	var a := Vector3(1, 0, 0) if n.x == 0 else Vector3(0, 0, 1)
	var b := Vector3(n).cross(a).normalized()
	a = b.cross(Vector3(n)).normalized()
	return (a * cos(ang) + b * sin(ang)).normalized()


func _process(delta: float) -> void:
	var eye: Vector3 = _world.player.call()
	var pv := _world.to_voxel(eye)
	var lists := {}
	for kind: StringName in _mm:
		lists[kind] = [[], []]
	for b: Dictionary in _bugs:
		var wp := _world.to_scene(b.p)
		if wp.distance_to(eye) < ACTIVE:
			_step(b, pv, delta)
			wp = _world.to_scene(b.p)
		var frame := int(b.phase) % 2
		(lists[b.kind][frame] as Array).append(_transform(b, wp))
	for kind: StringName in _mm:
		for f in 2:
			var mm: MultiMesh = (_mm[kind][f] as MultiMeshInstance3D).multimesh
			var l: Array = lists[kind][f]
			mm.visible_instance_count = l.size()
			for i in l.size():
				mm.set_instance_transform(i, l[i])


func _transform(b: Dictionary, wp: Vector3) -> Transform3D:
	var up := Vector3(b.n)
	var fwd: Vector3 = b.dir
	var x := up.cross(fwd).normalized()
	return Transform3D(Basis(x, up, x.cross(up)), wp + up * 0.002)


func _step(b: Dictionary, pv: Vector3, delta: float) -> void:
	var k: Dictionary = KINDS[b.kind]
	var to_bug: Vector3 = b.p - pv
	b.flee = maxf(0.0, b.flee - delta)
	if to_bug.length() < SCARE and b.flee <= 0.0:
		b.flee = _rng.next_range(0.8, 1.6)
		noise.emit(&"bugs_scatter", _world.to_scene(b.p))
		var away := to_bug - Vector3(b.n) * to_bug.dot(Vector3(b.n))
		if away.length() > 0.01:
			b.dir = away.normalized()
		b.moving = true
	b.timer -= delta
	if b.moving and b.flee <= 0.0 and to_bug.length() < SCARE * 2.5 and _rng.next_f01() < delta * 0.15:
		noise.emit(&"bug_crawl", _world.to_scene(b.p))
	if b.timer <= 0.0 and b.flee <= 0.0:
		b.moving = not b.moving or _rng.next_f01() < 0.3
		b.timer = _rng.next_range(0.6, 3.0) if b.moving else _rng.next_range(0.4, 4.0) * k.pause * 2.0
	var want: float = (k.speed * k.dash if b.flee > 0.0 else k.speed) if b.moving else 0.0
	b.speed = move_toward(b.speed, want, delta * k.speed * 8.0)
	if b.speed <= 0.0:
		return
	b.phase += delta * b.speed * (3.0 if b.kind == &"beetle" else 1.6)
	# Meander, and keep to the haunt.
	var n := Vector3(b.n)
	var dir: Vector3 = b.dir.rotated(n, _rng.next_range(-2.5, 2.5) * delta)
	var home: Vector3 = b.centre - b.p
	if home.length() > b.radius:
		var h := (home - n * home.dot(n))
		if h.length() > 0.01:
			dir = dir.slerp(h.normalized(), minf(1.0, delta * 2.0))
	b.dir = (dir - n * dir.dot(n)).normalized()
	_advance(b, b.speed * delta)


## Moves along the face; climbs a wall it walks into, goes over an edge it walks off. The bug's
## position lies on the face (its coordinate along the normal is the face's plane).
func _advance(b: Dictionary, dist: float) -> void:
	var nf := Vector3(b.n)
	var dir: Vector3 = b.dir
	var a := _axis(dir)
	var af := Vector3(a)
	var next: Vector3 = b.p + dir * dist
	if _world.solid_at(next + nf * 0.5):
		# A wall ahead: climb it. Its face becomes the floor; the old up becomes forward.
		var cell: Vector3 = (b.p + nf * 0.5).floor()
		var p: Vector3 = b.p
		p[_index(a)] = cell[_index(a)] + (1.0 if a.x + a.y + a.z > 0 else 0.0)
		b.n = -a
		b.dir = nf
		b.p = p + nf * 0.01
		return
	if not _world.solid_at(next - nf * 0.5):
		# The face ends: go over the edge onto the side of the block it stood on.
		var cell: Vector3 = (b.p - nf * 0.5).floor()
		var p: Vector3 = b.p
		p[_index(a)] = cell[_index(a)] + (1.0 if a.x + a.y + a.z > 0 else 0.0)
		b.n = a
		b.dir = -nf
		b.p = p - nf * 0.01
		return
	b.p = next


static func _index(a: Vector3i) -> int:
	return 0 if a.x != 0 else (1 if a.y != 0 else 2)


static func _axis(v: Vector3) -> Vector3i:
	var a := v.abs()
	if a.x >= a.y and a.x >= a.z:
		return Vector3i(int(signf(v.x)), 0, 0)
	if a.y >= a.z:
		return Vector3i(0, int(signf(v.y)), 0)
	return Vector3i(0, 0, int(signf(v.z)))
