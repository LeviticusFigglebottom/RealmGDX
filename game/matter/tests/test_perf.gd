extends SceneTree
## Perf numbers for the M2 matter layer at 30 Hz (budget 33.3 ms/tick; MAGIC.md §9, M0_PERF (c)).
## Scene: the cottage fixture (128 x 112 x 160 cells at 1/16 m = 2.29 M cells), 20 bodies in the yard
## (MatterActors), MatterWatch + FireResponse, MagicSystem, two player focus points, and the view's work done
## inline through MatterRegion.pump_remesh (time-budgeted: voxel chunks build_mesh + build_collision within
## remesh_ms, fluid chunks build_liquid_mesh + build_gas_mesh within fluid_ms). Scenarios:
##   light  one ember_dart at the door (the M2 gate scene)
##   heavy  plus the roof and the four corners lit at once (a fully involved house, M0_PERF's worst case)
## Run: godot --headless --path game --script res://matter/tests/test_perf.gd [-- light|heavy] ; exit code 0 when
## the light scenario's total p95 is inside 33.3 ms. Writes res://matter/tests/results/perf_<scenario>.json.

const H := preload("res://magic/tests/harness.gd")
const TICKS := 600
const BUDGET_MS := 33.3


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var scen: Array = []
	for a in args:
		if a in ["light", "heavy"]:
			scen.append(a)
	if scen.is_empty():
		scen = ["light", "heavy"]
	var fails := 0
	for s: String in scen:
		var r := _run(s)
		if s == "light" and float(r.total.p95) > BUDGET_MS:
			fails += 1
	quit(fails)


func _stats(a: Array) -> Dictionary:
	var b := a.duplicate()
	b.sort()
	if b.is_empty():
		return {median = 0.0, p95 = 0.0, max = 0.0}
	var sum := 0.0
	for v in b:
		sum += v
	return {median = snappedf(b[b.size() / 2], 0.01), p95 = snappedf(b[mini(b.size() - 1, int(b.size() * 0.95))], 0.01),
		max = snappedf(b[-1], 0.01), mean = snappedf(sum / b.size(), 0.01)}


func _run(scen: String) -> Dictionary:
	var h: RefCounted = H.new()
	h.setup()
	var fx = h.fx
	fx.fire.drive_bodies = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	h.body(1, fx.yard(1.5, 4.0), true)
	h.body(2, fx.yard(-2.5, 4.5), true)
	for i in 18:
		var id := 100 + i
		var x := rng.randf_range(-3.5, -0.9) if i % 2 == 0 else rng.randf_range(2.4, 3.6)   # clear of the line of fire
		h.body(id, fx.yard(x, rng.randf_range(1.0, 5.5)))
		fx.fire.add_responder(id, {bold = rng.randi_range(0, 100)})
	fx.region.set_focus_points([fx.actors.position_of(1), fx.actors.position_of(2)], 24.0)
	var vol: VoxelVolume = fx.region.volume
	var reg: MatterRegion = fx.region
	var T := {sim = [], bodies = [], watch = [], magic = [], remesh_voxel = [], remesh_fluid = [], total = []}
	var counts := {dirty = [], backlog = [], fluid = [], fluid_backlog = [], awake = [], energized = []}
	h.cast(1, "ember_dart", {point = fx.door_centre()})
	for k in TICKS:
		if scen == "heavy" and k == 30:
			var roof: Vector3 = reg.cell_to_world(Vector3((fx.cottage.x0 + fx.cottage.x1) / 2.0, fx.cottage.anchors.apex - 6, (fx.cottage.z0 + fx.cottage.z1) / 2.0))
			var s := reg.begin_act(1, &"test.heavy")
			reg.add_heat(s, roof, 30.0, 700.0)
			for o: Vector3 in [Vector3(-1.9, -1.4, -1.4), Vector3(1.9, -1.4, -1.4), Vector3(-1.9, -1.4, 1.4), Vector3(1.9, -1.4, 1.4)]:
				reg.add_heat(s, roof + o, 5.0, 700.0)
		var t0 := Time.get_ticks_usec()
		h.magic.tick(1.0 / 30.0)
		var t1 := Time.get_ticks_usec()
		reg.step_once()
		var t2 := Time.get_ticks_usec()
		fx.actors.step(1.0 / 30.0)
		var t3 := Time.get_ticks_usec()
		fx.watch.step()
		fx.fire.step(1.0 / 30.0)
		fx.deeds.tick = reg.tick
		var t4 := Time.get_ticks_usec()
		var pr: Dictionary = reg.pump_remesh(fx.actors.position_of(1),
			func(_c: int, rc: Rect2i) -> void:
				vol.build_mesh(rc.position, rc.end, reg.voxel_m, Vector3.ZERO)
				vol.build_collision(rc.position, rc.end, reg.voxel_m, Vector3.ZERO),
			func(c: int, _rc: Rect2i) -> void:
				reg.sim.build_liquid_mesh(c, reg.voxel_m, Vector3.ZERO)
				reg.sim.build_gas_mesh(c, reg.voxel_m, Vector3.ZERO))
		var t5 := t4 + int(pr.voxel_ms * 1000.0)
		var t6 := t5 + int(pr.fluid_ms * 1000.0)
		T.magic.append((t1 - t0) / 1000.0)
		T.sim.append((t2 - t1) / 1000.0)
		T.bodies.append((t3 - t2) / 1000.0)
		T.watch.append((t4 - t3) / 1000.0)
		T.remesh_voxel.append((t5 - t4) / 1000.0)
		T.remesh_fluid.append((t6 - t5) / 1000.0)
		T.total.append((t6 - t0) / 1000.0)
		var st: Dictionary = reg.sim.get_stats()
		counts.dirty.append(pr.voxel)
		counts.backlog.append(pr.voxel_backlog)
		counts.fluid.append(pr.fluid)
		counts.fluid_backlog.append(pr.fluid_backlog)
		counts.awake.append(st.awake_bricks)
		counts.energized.append(st.energized)
	var R := {scenario = scen, ticks = TICKS, cells = reg.size.x * reg.size.y * reg.size.z, size = str(reg.size),
		bodies = fx.actors.bodies.size(), remesh_ms = reg.remesh_ms, fluid_ms = reg.fluid_ms, chunk = reg.chunk,
		threads = OS.get_processor_count(), serial = OS.has_environment("REALM_MATTER_SERIAL")}
	for k: String in T:
		R[k] = _stats(T[k])
	for k: String in counts:
		var a: Array = counts[k]
		R["count_" + k] = {max = a.max(), mean = snappedf(float(a.reduce(func(x, y): return x + y, 0)) / a.size(), 0.01)}
	var hs := 0.0
	for s: Dictionary in reg.hot_spots(256):
		hs += float(s.w)
	R.burning_cells_end_est = int(hs / 0.6)
	R.deeds = fx.deeds.log.size()
	R.throws = fx.fire.throws
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://matter/tests/results"))
	var f := FileAccess.open("res://matter/tests/results/perf_%s.json" % scen, FileAccess.WRITE)
	f.store_string(JSON.stringify(R, " "))
	print("PERF %s total median %.2f p95 %.2f max %.2f ms | sim %.2f/%.2f | bodies %.2f/%.2f | watch+fire %.2f/%.2f | remesh voxel %.2f/%.2f | fluid %.2f/%.2f | voxel chunks/tick max %d backlog max %d awake max %d fluid backlog max %d" % [
		scen, R.total.median, R.total.p95, R.total.max, R.sim.median, R.sim.p95, R.bodies.median, R.bodies.p95,
		R.watch.median, R.watch.p95, R.remesh_voxel.median, R.remesh_voxel.p95, R.remesh_fluid.median, R.remesh_fluid.p95,
		R.count_dirty.max, R.count_backlog.max, R.count_awake.max, R.count_fluid_backlog.max])
	print("PERF %s %s (budget %.1f ms)" % [scen, "WITHIN" if float(R.total.p95) <= BUDGET_MS else "OVER", BUDGET_MS])
	return R
