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
	var sl: Dictionary = budgets.get("site_ladder", {})
	if sl.is_empty():
		return self
	window_s = float(sl.get("window_s", window_s))
	calm_factor = float(sl.get("calm_factor", calm_factor))
	main_ms_target = float(sl.get("main_ms_target", main_ms_target))
	var rs: Array = []
	for r: Dictionary in sl.get("rungs", []):
		var full := DEFAULT_RUNG.duplicate()
		full.merge(r, true)
		rs.append(full)
	if not rs.is_empty():
		rungs = rs
	index = 0
	return self


func rung() -> Dictionary:
	return rungs[index]


func id() -> String:
	return String(rung().id)


## One worker step's cost at time `t` (seconds of play). Returns true when the rung changed.
func record(t: float, step_ms: float) -> bool:
	_t = t
	_samples.append([t, step_ms])
	while not _samples.is_empty() and float(_samples[0][0]) < t - window_s:
		_samples.pop_front()
	if _samples.is_empty() or float(_samples[-1][0]) - float(_samples[0][0]) < window_s * 0.5:
		return false
	var p := p95()
	var up := index
	for i in range(rungs.size() - 1, index, -1):
		if p > float(rungs[i].when_step_p95_ms):
			up = i
			break
	if up > index:
		_move(up, p)
		return true
	if index > 0 and p < float(rungs[index].when_step_p95_ms) * calm_factor:
		if _calm_since < 0.0:
			_calm_since = t
		elif t - _calm_since >= window_s:
			_move(index - 1, p)
			return true
	else:
		_calm_since = -1.0
	return false


func p95() -> float:
	var a := PackedFloat32Array()
	for s: Array in _samples:
		a.append(float(s[1]))
	if a.is_empty():
		return 0.0
	a.sort()
	return a[mini(a.size() - 1, int(a.size() * 0.95))]


func _move(to: int, p: float) -> void:
	changes.append({t = _t, from = id(), to = String(rungs[to].id), p95 = p})
	index = to
	_calm_since = -1.0
	_samples.clear()


## Forces a rung (tests, a host that measured elsewhere).
func force(rung_id: String) -> void:
	for i in rungs.size():
		if String(rungs[i].id) == rung_id:
			if i != index:
				_move(i, p95())
			return
