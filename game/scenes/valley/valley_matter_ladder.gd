class_name ValleyMatterLadder
extends RefCounted
## The degrade ladder for the valley's matter sites (ws6b; data/magic/budgets.json `site_ladder`, which carries the
## MAGIC.md §9 / budgets.json `degrade_ladder` rungs over to a site whose MatterSim steps on a worker thread).
##
## Input: the cost of each worker step (MatterSim + the meshes built after it), in ms. Over a window of `window_s`
## the p95 picks the rung: the highest rung whose `when_step_p95_ms` the p95 is above. A rung is left only when the
## p95 has fallen under `calm_factor` x its threshold for a whole window (no flapping at the edge).
## Output (rung fields, read by ValleySpellCaster each step):
##   step_hz            the site's step rate (30 -> 20 -> 15): the fire burns slower, never differently
##   focus_scale        x perf.matter_radius_m for each site's MatterSim focus points
##   cast_radius_scale  MagicSystem.radius_scale: radius of paint / heat ops on new impacts (rung 1: x0.8)
##   mesh_ms            worker budget for chunk meshes after a step (the rest wait for the next step)
##   swaps_per_frame    finished chunk meshes swapped in on the main thread per frame
##   far_every          a site with no player inside its focus radius steps every Nth tick (sim LOD)
##   refuse_ignition    new magic ignitions fizzle with a tell (MagicSystem hard burning cap)
## Every change is logged in `changes` ({t, from, to, p95}) for the perf report.

const DEFAULT_RUNG := {id = "full", when_step_p95_ms = 0.0, step_hz = 30.0, focus_scale = 1.0, cast_radius_scale = 1.0,
	mesh_ms = 6.0, swaps_per_frame = 6, far_every = 2, refuse_ignition = false}

var rungs: Array = [DEFAULT_RUNG]
var window_s := 2.0
var calm_factor := 0.7
var main_ms_target := 4.0
var index := 0
var changes: Array[Dictionary] = []
var _samples: Array = []           # [t, ms]
var _calm_since := -1.0
var _t := 0.0


## Reads budgets.json `site_ladder` (MagicData.budgets); keeps the built-in single rung when it is missing.
func load_from(budgets: Dictionary) -> ValleyMatterLadder:
	var zzt := Time.get_ticks_usec()
	var sl: Dictionary = budgets.get("site_ladder", {})
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd load_from:36")
	if sl.is_empty():
		return self
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd load_from:38")
	window_s = float(sl.get("window_s", window_s))
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd load_from:39")
	calm_factor = float(sl.get("calm_factor", calm_factor))
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd load_from:40")
	main_ms_target = float(sl.get("main_ms_target", main_ms_target))
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd load_from:41")
	var rs: Array = []
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd load_from:42")
	for r: Dictionary in sl.get("rungs", []):
		var full := DEFAULT_RUNG.duplicate()
		full.merge(r, true)
		rs.append(full)
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd load_from:46")
	if not rs.is_empty():
		rungs = rs
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd load_from:48")
	index = 0
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd load_from:49")
	return self


func rung() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return rungs[index]


func id() -> String:
	var zzt := Time.get_ticks_usec()
	return String(rung().id)


## One worker step's cost at time `t` (seconds of play). Returns true when the rung changed.
func record(t: float, step_ms: float) -> bool:
	var zzt := Time.get_ticks_usec()
	_t = t
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd record:63")
	_samples.append([t, step_ms])
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd record:64")
	while not _samples.is_empty() and float(_samples[0][0]) < t - window_s:
		_samples.pop_front()
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd record:66")
	if _samples.is_empty() or float(_samples[-1][0]) - float(_samples[0][0]) < window_s * 0.5:
		return false
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd record:68")
	var p := p95()
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd record:69")
	var up := index
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd record:70")
	for i in range(rungs.size() - 1, index, -1):
		if p > float(rungs[i].when_step_p95_ms):
			up = i
			break
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd record:74")
	if up > index:
		_move(up, p)
		return true
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd record:77")
	if index > 0 and p < float(rungs[index].when_step_p95_ms) * calm_factor:
		if _calm_since < 0.0:
			_calm_since = t
		elif t - _calm_since >= window_s:
			_move(index - 1, p)
			return true
	else:
		_calm_since = -1.0
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd record:85")
	return false


func p95() -> float:
	var zzt := Time.get_ticks_usec()
	var a := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd p95:90")
	for s: Array in _samples:
		a.append(float(s[1]))
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd p95:92")
	if a.is_empty():
		return 0.0
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd p95:94")
	a.sort()
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd p95:95")
	return a[mini(a.size() - 1, int(a.size() * 0.95))]


func _move(to: int, p: float) -> void:
	var zzt := Time.get_ticks_usec()
	changes.append({t = _t, from = id(), to = String(rungs[to].id), p95 = p})
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd _move:100")
	index = to
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd _move:101")
	_calm_since = -1.0
	zzt = LoadTrace.zz(zzt, "valley_matter_ladder.gd _move:102")
	_samples.clear()


## Forces a rung (tests, a host that measured elsewhere).
func force(rung_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	for i in rungs.size():
		if String(rungs[i].id) == rung_id:
			if i != index:
				_move(i, p95())
			return
