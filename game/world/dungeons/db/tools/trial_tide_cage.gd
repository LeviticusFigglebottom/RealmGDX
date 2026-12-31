extends SceneTree
## Two trials, for the delves of later (not in any place yet):
##   WT  a room whose water rises and falls 2 m in 30 s by the place's own clock, saved halfway
##   CT  a cage two metres square that carries him and a companion, saved halfway
## Headless: rows. In a window with FILM_OUT: a picture every second as well, and what a frame costs with and without the water.
## godot --headless --path game --script res://world/dungeons/db/tools/trial_tide_cage.gd

const Pool := preload("res://world/dungeons/db/tests/test_db_pool_exit.gd")
const S := 0.0625
const DT := 1.0 / 60.0


## The level at `t` seconds of the place's clock: down, up in `half` seconds, a while high, down again. A save needs the clock alone.
class Tide:
	const HIGH := 2.0
	const HALF := 30.0
	const STAND := 8.0
	static func at(t: float) -> float:
		var whole := 2.0 * (HALF + STAND)
		var x := fposmod(t, whole)
		if x < STAND:
			return 0.0
		if x < STAND + HALF:
			return HIGH * smoothstep(0.0, 1.0, (x - STAND) / HALF)
		if x < 2.0 * STAND + HALF:
			return HIGH
		return HIGH * (1.0 - smoothstep(0.0, 1.0, (x - 2.0 * STAND - HALF) / HALF))


class Cage:
	extends StaticBody3D
	## An AnimatableBody3D reaches the physics server a step late: who stands in it sinks 17 mm and shakes by 8. This one is where it is
	## put at once, and lifts those who stand in it by its own step before they take theirs. (Written, not run yet.)
	var riders: Array[RigActor] = []
	const MPS := 1.2
	const EASE_S := 0.5
	var low := 0.0
	var high := 6.0
	var up := true
	var v := 0.0
	var going := false
	var gate: CollisionShape3D          # shut while it goes: one who walks about in it steps out into the shaft without it
	var planted_open := false

	func _init(planted_late := false) -> void:
		process_physics_priority = 100 if planted_late else -20      # it goes before those who ride in it
		for b: Array in [[Vector3(-1, -0.15, -1), Vector3(1, 0, 1)], [Vector3(-1, 0, -1), Vector3(-0.9, 1.1, 1)], [Vector3(0.9, 0, -1), Vector3(1, 1.1, 1)], [Vector3(-1, 0, -1), Vector3(1, 1.1, -0.9)]]:
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = (b[1] as Vector3) - (b[0] as Vector3)
			cs.shape = sh
			cs.position = ((b[0] as Vector3) + (b[1] as Vector3)) * 0.5
			add_child(cs)
		gate = CollisionShape3D.new()
		var gs := BoxShape3D.new()
		gs.size = Vector3(2.0, 1.1, 0.1)
		gate.shape = gs
		gate.position = Vector3(0.0, 0.55, 0.95)
		gate.disabled = true
		add_child(gate)

	func _physics_process(dt: float) -> void:
		gate.disabled = not going or planted_open
		if not going:
			return
		var to := high if up else low
		var left := absf(to - position.y)
		var most := minf(MPS, sqrt(maxf(0.0, 2.0 * MPS / EASE_S * left)))      # it eases out as it eased in
		v = move_toward(v, most, MPS / EASE_S * dt) if v < most else most
		var was := position.y
		position.y = move_toward(position.y, to, maxf(v, 0.02) * dt)
		for a in riders:
			var at := a.global_position - global_position + Vector3(0.0, position.y - was, 0.0)
			if absf(at.x) < 1.0 and absf(at.z) < 1.0 and absf(at.y) < 0.3:
				a.global_position.y += position.y - was
		if is_equal_approx(position.y, to):
			going = false
			v = 0.0

	func save() -> Dictionary:
		return {y = position.y, up = up, v = v, going = going}

	func load_from(d: Dictionary) -> void:
		position.y = float(d.y)
		up = bool(d.up)
		v = float(d.v)
		going = bool(d.going)


var passes := 0
var fails := 0
var shell: Node3D
var film := OS.get_environment("FILM_OUT")
var shots := 0
var cam: Camera3D
var mat: ShaderMaterial
var _id := 7300


func _ok(c: bool, what: String, more := "") -> void:
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, " -- " + more if more != "" else ""])
	passes += int(c)
	fails += int(not c)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(400.0).timeout.connect(func() -> void: quit(2))
	_run.call_deferred()


func _man(at: Vector3, look: int, swim: Callable) -> RigActor:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	_id += 1
	var a := RigWorld.spawn_actor(shell, at, 0.0, m, m, RigParts.villager(RigWorld.look(look)), &"blade", _id)
	a.slot = 0 if look == 0 else -1
	if swim.is_valid():
		a.set_swim_controller(SwimController.new(swim))
	return a


func _room(size: Vector3i, solids: Array) -> void:
	var b := DbBarrowRefuge._new_builder(size)
	for q: Array in solids:
		b.box(q[0], q[1], q[2])
		Pool._box(shell, Vector3(q[0] as Vector3i) * S, Vector3(q[1] as Vector3i) * S)
	if film == "":
		return
	var mi := MeshInstance3D.new()
	mi.mesh = b.volume.build_mesh_merged(Vector2i.ZERO, Vector2i(size.x, size.z), S, Vector3.ZERO)
	for i in mi.mesh.get_surface_count():
		mi.set_surface_override_material(i, mat)
	shell.add_child(mi)


func _lamp(at: Vector3, energy := 2.0) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color("ffb361")   # theme-lint: ok (torch light)
	l.light_energy = energy
	l.omni_range = 11.0
	l.shadow_enabled = true
	l.position = at
	shell.add_child(l)


func _see(from: Vector3, to: Vector3) -> void:
	cam.position = from
	cam.look_at(to)


func _shot(nm: String) -> void:
	if film == "":
		return
	await process_frame
	root.get_texture().get_image().save_jpg(film.path_join("%s_%02d.jpg" % [nm, shots]), 0.85)
	shots += 1


func _fresh() -> void:
	if shell != null:
		root.remove_child(shell)
		shell.free()
	shell = Node3D.new()
	root.add_child(shell)
	shots = 0
	cam = Camera3D.new()
	cam.fov = 60.0
	shell.add_child(cam)
	cam.make_current()


func _run() -> void:
	mat = InteriorView.new().material()
	if film != "":
		root.size = Vector2i(1280, 720)
		var we := WorldEnvironment.new()
		we.environment = Environment.new()
		we.environment.background_mode = Environment.BG_COLOR
		we.environment.background_color = Color.BLACK   # theme-lint: ok (outside a trial's room is nothing)
		we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		we.environment.ambient_light_color = Color("56617a")   # theme-lint: ok (a trial's room)
		we.environment.ambient_light_energy = 0.35
		root.add_child(we)
	await _water()
	await _cage()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)


# ------------------------------------------------------------------ WT

const HALL := Vector3i(192, 112, 128)      # 12 x 7 x 8 m
var tide: LordTide

func _hall() -> void:
	_fresh()
	var solids: Array = [[Vector3i(0, 0, 0), Vector3i(192, 8, 128), &"cstone"], [Vector3i(0, 8, 0), Vector3i(192, 104, 8), &"dcobble"],
		[Vector3i(0, 8, 8), Vector3i(8, 104, 128), &"dcobble"], [Vector3i(184, 8, 8), Vector3i(192, 104, 128), &"dcobble"],
		[Vector3i(136, 8, 8), Vector3i(184, 50, 128), &"cstone"]]                          # the landing, 2.6 m over the floor
	for n in 14:                                                                             # steps of three voxels
		solids.append([Vector3i(136 - 5 * (14 - n), 8, 8), Vector3i(136 - 5 * (13 - n), 11 + 3 * n, 48), &"cstone"])
	_room(HALL, solids)
	_lamp(Vector3(3.0, 5.0, 3.0))
	_lamp(Vector3(10.0, 5.6, 4.0))
	tide = LordTide.make(null, Vector3(6, 8, 6), Vector3(186, 104, 126), Vector3.ZERO)
	if film != "":
		var wm := WaterStyle.material(&"cave")
		wm.set_shader_parameter(&"foam_width", 0.18)
		wm.set_shader_parameter(&"shore_foam", 0.0)
		tide.draw(shell, wm)


func _step(clock: float) -> void:
	tide.to = Tide.at(clock)
	tide.y = tide.to
	tide.tick(0.0)
	if tide.sheet != null:
		tide.sheet.visible = tide.y > 0.01
		tide.sheet.position.y = tide.lo.y + tide.y


func _water() -> void:
	_hall()
	var clock := 6.0
	_step(clock)
	var him := _man(Vector3(2.5, 0.52, 5.0), 0, tide.query_world_y)
	var her := _man(Vector3(3.8, 0.52, 5.6), 3, tide.query_world_y)
	_see(Vector3(9.6, 4.3, 7.4), Vector3(3.6, 1.2, 3.4))
	for _i in 20:
		await physics_frame
	var floor_y := him.global_position.y
	var waded := false
	var swam := [false, false]
	var saved := {}
	var under := 0.0
	var worst := 0.0
	var last := {him: him.global_position.y, her: her.global_position.y}
	for i in int(34.0 / DT):
		await physics_frame
		clock += DT
		_step(clock)
		for k in 2:
			var a: RigActor = [him, her][k]
			swam[k] = swam[k] or a.is_swimming
			worst = maxf(worst, absf(a.global_position.y - float(last[a])))
			last[a] = a.global_position.y
			if tide.y - (a.global_position.y - tide.lo.y) > SwimController.EYE_HEIGHT:
				under += DT
		waded = waded or him.in_water and not him.is_swimming
		if saved.is_empty() and clock >= Tide.STAND + Tide.HALF * 0.5:
			saved = {clock = clock, him = him.global_position, her = her.global_position}
		if i % 120 == 0:
			await _shot("tide_up")
	_ok(absf(floor_y - 0.5) < 0.1 and waded and swam[0] and swam[1] and tide.y > 1.95, "WT1 it comes up 2 m in 30 s: he wades, and then he and his companion are lifted", "floor %.2f, water %.2f, he %.2f, she %.2f" % [floor_y, tide.y, him.global_position.y, her.global_position.y])
	_ok(under < 2.0, "WT2 it comes slowly enough that nobody is held under", "%.1f s with the eyes below it, both together" % under)
	_ok(worst < 0.08, "WT3 it lifts them without a jerk", "at most %.3f m in a tick" % worst)
	him.command(&"move", {"dir": Vector3(1, 0, -0.35).normalized()})
	var dry_at := -1.0
	for i in int(14.0 / DT):
		await physics_frame
		clock += DT
		_step(clock)
		if him.global_position.x > 5.6:
			him.command(&"move", {"dir": Vector3(1, 0, 0)})
		if dry_at < 0.0 and him.global_position.y > 2.9 and him.is_on_floor():
			dry_at = i * DT
			him.command(&"move", {"dir": Vector3.ZERO})
			break
	await _shot("tide_out")
	_ok(dry_at > 0.0, "WT4 at its highest he gets out by the stair", "after %.1f s, at %s" % [dry_at, him.global_position])

	_hall()                                                       # saved halfway, everything built anew
	_step(float(saved.clock))
	him = _man(saved.him, 0, tide.query_world_y)
	her = _man(saved.her, 3, tide.query_world_y)
	_see(Vector3(9.6, 4.3, 7.4), Vector3(3.6, 1.2, 3.4))
	var first := 0.0
	var y0 := him.global_position.y
	for i in 60:
		await physics_frame
		first = maxf(first, absf(him.global_position.y - y0))
	await _shot("tide_loaded")
	var half := Tide.at(float(saved.clock))
	_ok(absf(half - 1.0) < 0.05 and absf(tide.query_world_y(him.global_position) - tide.lo.y - half) < 0.001 and first < 0.35, "WT5 saved halfway: the water stands where it stood, and he with it", "%.2f m, he moved %.2f m in a second" % [half, first])
	_ok(absf(Tide.at(float(saved.clock) + 2.0 * (Tide.HALF + Tide.STAND)) - half) < 0.001 and Tide.at(float(saved.clock) + 5.0) > half, "WT5 and it goes on rising")
	_ok(tide.query_world_y(Vector3(3, 0.2, 4)) == -INF or tide.lo.y - 1.0 < 0.2, "WT6 below the room's floor nobody is wet", "%s" % tide.query_world_y(Vector3(3, -1.5, 4)))
	him.set_swim_controller(SwimController.new(func(_p: Vector3) -> float: return -INF))
	for i in 90:
		await physics_frame
	_ok(not him.is_swimming, "WF planted: when what is drawn is not what is asked he stands on the floor, and WT1 would fail")
	if film != "":
		_step(Tide.STAND + Tide.HALF + 1.0)
		var with := await _cost()
		tide.sheet.visible = false
		var without := await _cost()
		print("COST the water over 11 x 7 m at 1280x720: %.2f ms drawn with it, %.2f without" % [with, without])


## Mean ms the GPU takes for a frame, over two seconds.
func _cost() -> float:
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var sum := 0.0
	for i in 150:
		await process_frame
		if i >= 30:
			sum += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	return sum / 120.0


# ------------------------------------------------------------------ CT

func _shaft(late := false) -> Cage:
	_fresh()
	_room(Vector3i(96, 160, 96), [[Vector3i(0, 0, 0), Vector3i(96, 8, 96), &"cstone"], [Vector3i(0, 8, 0), Vector3i(96, 160, 8), &"dcobble"], [Vector3i(0, 8, 8), Vector3i(8, 160, 96), &"dcobble"],
		[Vector3i(66, 8, 8), Vector3i(96, 104, 96), &"dcobble"]])      # above it the landing, 6 m up
	_lamp(Vector3(1.6, 3.0, 4.6))
	_lamp(Vector3(4.8, 8.6, 3.0))
	var c := Cage.new(late)
	c.low = 0.66
	c.high = 6.5
	c.position = Vector3(3.05, c.low, 3.0)
	shell.add_child(c)
	if film != "":
		var b := DbBarrowRefuge._new_builder(Vector3i(34, 46, 34))
		b.box(Vector3i(1, 0, 1), Vector3i(33, 3, 33), &"dplank")
		for x: int in [1, 31]:
			for z: int in [1, 31]:
				b.box(Vector3i(x, 3, z), Vector3i(x + 2, 42, z + 2), &"dtimber")
		for y: int in [18, 40]:
			b.box(Vector3i(1, y, 1), Vector3i(33, y + 2, 3), &"dtimber")
			b.box(Vector3i(1, y, 1), Vector3i(3, y + 2, 33), &"dtimber")
			b.box(Vector3i(31, y, 1), Vector3i(33, y + 2, 33), &"dtimber")
		var mi := MeshInstance3D.new()
		mi.mesh = b.volume.build_mesh_merged(Vector2i.ZERO, Vector2i(34, 34), S, Vector3(-17, -3, -17))
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, mat)
		c.add_child(mi)
		TickSmooth.ask(c)
	return c


func _ride(c: Cage, him: RigActor, her: RigActor, stop_y := INF) -> Dictionary:
	var gap := [INF, -INF]
	var off := 0
	var smooth := 0.0
	var ticks := 0
	var shake := 0.0
	var was := {}
	c.riders = [him, her]
	c.going = true
	while c.going and ticks < 1200:
		await physics_frame
		ticks += 1
		var walk := Vector3(sin(ticks * 0.05), 0, cos(ticks * 0.05)) if ticks % 240 > 120 else Vector3.ZERO
		him.command(&"move", {"dir": walk})
		for a: RigActor in [him, her]:
			var g := a.global_position.y - c.global_position.y
			gap = [minf(gap[0], g), maxf(gap[1], g)]
			shake = maxf(shake, absf(g - float(was.get(a, g))))
			was[a] = g
			off += int(not a.is_on_floor() or a.aloft)
			smooth = maxf(smooth, absf(a.step_smooth))
		if ticks % 45 == 0:
			_see(Vector3(5.2, c.position.y + 2.2, 7.6), c.position + Vector3(0, 0.9, 0))
			await _shot("cage")
		if c.position.y >= stop_y:
			break
	him.command(&"move", {"dir": Vector3.ZERO})
	return {gap = gap, off = off, shake = shake, smooth = smooth, ticks = ticks}


static func _held(r: Dictionary) -> bool:
	return int(r.off) == 0 and float(r.smooth) < 0.005 and float(r.gap[1]) - float(r.gap[0]) < 0.006 and float(r.shake) < 0.002


func _cage() -> void:
	var c := _shaft()
	var him := _man(c.position + Vector3(-0.35, 0.03, 0.1), 0, Callable())
	var her := _man(c.position + Vector3(0.4, 0.03, -0.3), 3, Callable())
	for _i in 30:
		await physics_frame
	var r := await _ride(c, him, her, 3.4)
	_ok(_held(r), "CT1 going up both stand on it in every tick, and he walks about in it", str(r))
	var saved := {cage = c.save(), him = him.global_position, her = her.global_position}
	c = _shaft()
	c.load_from(saved.cage)
	him = _man(saved.him, 0, Callable())
	her = _man(saved.her, 3, Callable())
	c.going = false
	for _i in 2:
		await physics_frame
	c.going = true
	r = await _ride(c, him, her)
	_ok(_held(r) and is_equal_approx(c.position.y, c.high), "CT2 saved halfway: it stands where it stood with both in it, and goes on to the top", "from %.2f, %s" % [float(saved.cage.y), r])
	c.up = false
	r = await _ride(c, him, her)
	_ok(_held(r) and is_equal_approx(c.position.y, c.low), "CT3 and down again", str(r))
	var inside := func(a: RigActor) -> bool: return absf(a.global_position.x - c.position.x) < 1.0 and absf(a.global_position.z - c.position.z) < 1.0
	_ok(bool(inside.call(him)) and bool(inside.call(her)), "CT4 neither was put through its rails")
	c = _shaft()
	c.planted_open = true
	him = _man(c.position + Vector3(-0.35, 0.03, 0.1), 0, Callable())
	her = _man(c.position + Vector3(0.4, 0.03, -0.3), 3, Callable())
	for _i in 30:
		await physics_frame
	film = ""
	r = await _ride(c, him, her)
	_ok(minf(him.global_position.y, her.global_position.y) < c.position.y - 2.0, "CF planted: without its gate one who walks about steps out into the shaft, and CT1 would fail", str(r))
