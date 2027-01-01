extends SceneTree
## A player who presses against a wall does not try every step at every height in vain (RigActor._step_up asks _barred first): in a
## dungeon, where a wall is hundreds of small faces, one tried move takes milliseconds and up to sixteen were tried a tick.
##   WS1  whatever he meets (walls, corners, stairs, rubble of three levels; a stair at a slant, a sill under a low lintel, strewn blocks), he ends each tick where he ended when all was tried
##   WS2  straight at a wall the steps are not tried: of the tries of before at most a third are left (aslant they are, as ever: he may slide)
##   WS3  what a tick at a wall costs, before and now (reported)
## Plants: `plant=tries` (all is tried, as it was) must turn WS2 red; `plant=greedy` (bars what is free) must turn WS1 red.
##   godot --headless --fixed-fps 60 --path game --script res://tests/perf/test_wall_step.gd [-- plant=...]

const S := 1.0 / 16.0
const KINDS := ["barrow", "catacomb", "blight"]
const MEN := 24
const LEGS := 8                     # each man walks this many ways,
const LEG_TICKS := 30               # so long each

var _fails := 0
var _host := Node3D.new()
var _mat := StandardMaterial3D.new()


## One who takes each step from the same stand as it was, as it is, and as it was once more: the engine's own memory of the last
## question can move him by some millimetres, so only an end that neither of the two old ones has is another end.
class Twice extends RigActor:
	static var greedy := false
	var tried := [0, 0, 0]             # _step_over's calls: as it was, as it is, as it was
	var straight := [0, 0, 0]          # of those, the ones straight at a wall
	var usec := [0, 0, 0]
	var asked := 0
	var apart := 0
	var unsteady := 0
	var first := ""
	var _now := 0
	var _ahead := false

	func _step_over(from: Transform3D, flat: Vector3, dt: float, slide_ok: bool) -> Vector3:
		tried[_now] += 1
		straight[_now] += 1 if _ahead else 0
		return super(from, flat, dt, slide_ok)

	func _barred(before: Vector3, step: Vector3, reach: int) -> bool:
		return greedy or super(before, step, reach)

	func _step_up(before: Vector3, want: Vector3, dt: float, was_floor: bool) -> void:
		var was := [global_position, velocity, step_smooth, ground_steps, air_steps, wall_steps, vitals.stamina]
		var ends := []
		var asks := RigActor.steps_known
		_ahead = is_on_wall() and get_wall_normal().dot(Vector3(want.x, 0, want.z).normalized()) < -HEAD_ON
		for i in 3:
			_now = i
			global_position = was[0]
			velocity = was[1]
			step_smooth = was[2]
			ground_steps = was[3]
			air_steps = was[4]
			wall_steps = was[5]
			vitals.stamina = was[6]
			RigActor.steps_known = asks and i == 1
			var t := Time.get_ticks_usec()
			super(before, want, dt, was_floor)
			usec[i] += Time.get_ticks_usec() - t
			ends.append([global_position, ground_steps, air_steps])
		RigActor.steps_known = asks
		asked += 1
		unsteady += 1 if ends[0][0].distance_to(ends[2][0]) > 0.0005 else 0
		if [0, 2].all(func(o: int) -> bool: return ends[o][0].distance_to(ends[1][0]) > 0.0005 or ends[o][1] != ends[1][1] or ends[o][2] != ends[1][2]):
			apart += 1
			if first == "":
				first = "at %s toward %s, wall %s, floor %s: %s / %s" % [before.snappedf(0.001), want.normalized().snappedf(0.01), get_wall_normal().snappedf(0.01), was_floor, ends[0], ends[1]]


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	_fails += 0 if c else 1


func _man(at: Vector3) -> PlayerController:
	var a := Twice.new()
	a.position = at
	_host.add_child(a)
	a.setup(RigParts.villager(), RigWorld.style(&"default"), _mat, _mat)
	a.slot = 0
	a.collision_mask = 1                  # they do not stand in each other's way
	var pc := PlayerController.new()
	a.add_child(pc)
	pc.attach(a)
	return pc


func _body() -> StaticBody3D:
	var b := StaticBody3D.new()
	_host.add_child(b)
	return b


func _box(b: StaticBody3D, at: Vector3, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = at
	b.add_child(cs)


## Men set down at `from` walk: each his `yaw`, or many ways one after another. `climbs`: some of them must go up steps there.
func _walk(what: String, from: PackedVector3Array, yaw: PackedFloat32Array, climbs: bool) -> void:
	var men: Array[PlayerController] = []
	for at: Vector3 in from:
		men.append(_man(at))
	Input.action_press(&"move_forward")
	for leg in LEGS:
		for i in men.size():
			men[i].cam_yaw = yaw[i] if yaw.size() == men.size() else fposmod(float(leg) * 2.4 + float(i) * 0.7, TAU)
		for t in LEG_TICKS:
			await physics_frame
	Input.action_release(&"move_forward")
	var asked := 0
	var apart := 0
	var tried := [0, 0]
	var straight := [0, 0]
	var usec := [0, 0]
	var first := ""
	var steps := 0
	var unsteady := 0
	for m: PlayerController in men:
		var a := m.actor as Twice
		asked += a.asked
		apart += a.apart
		steps += a.ground_steps
		unsteady += a.unsteady
		first = a.first if first == "" else first
		for i in 2:
			tried[i] += a.tried[i]
			straight[i] += a.straight[i]
			usec[i] += a.usec[i]
		a.free()
	_ok("WS1", asked > 1000 and (steps > 5 or not climbs) and apart == 0, "%s: %d ticks of %d men, %d steps climbed; %d ended elsewhere (%d where the old way itself did, asked again) %s" % [what, asked, from.size(), steps, apart, unsteady, first])
	if what in KINDS:
		_ok("WS2", straight[0] > 100 and straight[1] * 3 <= straight[0], "%s: straight at a wall heights tried %d, now %d" % [what, straight[0], straight[1]])
	print("     WS3 %s: heights tried %d, now %d; the step's own work %.1f ms, now %.1f ms in all" % [what, tried[0], tried[1], usec[0] / 1000.0, usec[1] / 1000.0])


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	root.add_child(_host)
	var args := OS.get_cmdline_user_args()
	RigActor.steps_known = not "plant=tries" in args
	Twice.greedy = "plant=greedy" in args
	for kind: String in KINDS:
		var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "w8919", seed = 8919, kind = kind, tier = 2, biome = "mixed_forest"}), DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]}), SiteDungeonPlanner.rules(), SiteDungeonPlanner.theme_kinds())
		var built := SiteDungeonBuilder.build_level(p, 0)
		var vol := built.volume as VoxelVolume
		var reach: Dictionary = SiteDungeonWalk.lint(built, p, 0, {keep_reach = true}).get("reach", {})
		var shell := {}
		var none: Array[PackedVector4Array] = []
		ValleySiteDungeons._shell_of(vol, false, shell, none)
		var body := _body()
		for i in (shell.faces as Array).size():
			if not (shell.faces[i] as PackedVector3Array).is_empty():
				ValleySiteDungeons._as_shape(body, i, shell.faces[i])
		var off := ValleySiteDungeons.local_off_of(vol.get_size())
		var cells: Array = reach.keys()
		cells.sort()
		# half of them start where the floor is broken: rubble, sills, the foot of a stair
		var broken: Array = cells.filter(func(c: Vector3i) -> bool:
			return [Vector3i(3, 0, 0), Vector3i(-3, 0, 0), Vector3i(0, 0, 3), Vector3i(0, 0, -3)].any(func(d: Vector3i) -> bool:
				return not reach.has(c + d) and [1, 2, 3, 4].any(func(up: int) -> bool: return reach.has(c + d + Vector3i(0, up, 0)))))
		var from := PackedVector3Array()
		for i in MEN:
			var all := broken if i % 2 == 1 and not broken.is_empty() else cells
			from.append((Vector3(all[i * all.size() / MEN]) + off) * S + Vector3(0.03, 0.05, 0.03))
		print("     %s: %d places where the floor is broken" % [kind, broken.size()])
		await _walk(kind, from, PackedFloat32Array(), true)
		body.free()
		await physics_frame
	# A stair of low steps between two walls, taken at every slant.
	var body := _body()
	for k in 24:
		_box(body, Vector3(0, k * 0.125, -k * 0.25), Vector3(3, 0.25, 0.25))
	_box(body, Vector3(0, -0.5, 6), Vector3(3, 1.0, 11.75))
	for side: float in [-1.6, 1.6]:
		_box(body, Vector3(side, 2, 0), Vector3(0.2, 6, 24))
	var at := PackedVector3Array()
	var yaw := PackedFloat32Array()
	for i in MEN:
		at.append(Vector3(-1.1 + 2.2 * float(i % 6) / 5.0, 0.1, 0.8))
		yaw.append(-1.3 + 2.6 * float(i) / float(MEN - 1))
	await _walk("a stair at a slant", at, yaw, true)
	body.free()
	# A threshold of one to four voxels in a doorway whose lintel leaves him from nothing to four voxels over his head as he stands on it.
	for sill: int in [1, 2, 3, 4]:
		body = _body()
		_box(body, Vector3(0, -0.5, 0), Vector3(40, 1, 12))
		at.clear()
		yaw.clear()
		for room in 6:
			var x := -12.5 + 5.0 * room
			var top: float = sill * S + RigActor.HEIGHT + (room - 1) * S
			_box(body, Vector3(x, sill * S * 0.5, 0), Vector3(1.0, sill * S, 0.3))
			_box(body, Vector3(x, top + 0.5, 0), Vector3(1.0, 1.0, 0.3))
			for side: float in [-1.5, 1.5]:
				_box(body, Vector3(x + side, 1.5, 0), Vector3(2.0, 3, 0.3))
			for q in 4:
				at.append(Vector3(x + [-0.1, 0.0, 0.1, 0.0][q], 0.05, 1.2))
				yaw.append([0.0, 0.0, 0.15, -0.6][q])
		await _walk("a sill of %d under a low lintel" % sill, at, yaw, false)
		body.free()
	# Rubble: blocks of one to nine voxels strewn before a wall.
	body = _body()
	_box(body, Vector3(0, -0.5, 0), Vector3(14, 1, 14))
	for w: Array in [[Vector3(0, 1.5, -6), Vector3(12, 3, 0.3)], [Vector3(0, 1.5, 6), Vector3(12, 3, 0.3)], [Vector3(-6, 1.5, 0), Vector3(0.3, 3, 12)], [Vector3(6, 1.5, 0), Vector3(0.3, 3, 12)]]:
		_box(body, w[0], w[1])
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 220:
		var sz := Vector3(rng.randi_range(2, 9), rng.randi_range(1, 9), rng.randi_range(2, 9)) * S
		_box(body, Vector3(rng.randi_range(-88, 88) * S, sz.y * 0.5, rng.randi_range(-88, 88) * S), sz)
	at.clear()
	for i in MEN:
		at.append(Vector3(-5.0 + 2.0 * (i % 6), 0.8, -4.5 + 3.0 * (i / 6)))
	await _walk("rubble", at, PackedFloat32Array(), true)
	body.free()
	print("WALL STEP %s" % ("PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(_fails)
