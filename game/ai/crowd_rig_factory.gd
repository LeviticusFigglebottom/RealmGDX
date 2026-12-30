class_name CrowdRigFactory
extends RefCounted
## Builds the valley's crowd rigs without a frame spike (round three, item 1). A person's look and rig description
## (NpcAssembler.look_for + build_rig_desc: voxel body, dress, gear layer, bone split, about 7 ms of GDScript each)
## are pure data, so one WorkerThreadPool task works through the queue in the background. The main thread then
## turns at most BUILDS_PER_FRAME finished descriptions a frame into a CrowdRig (meshes, skeleton, nodes: the part
## that must stay on the main thread, about 2 ms). Residents and road traffic share one factory, so the budget holds
## for the whole AI director, not per system.
##
## Thread safety: the worker only reads shared state. Everything the description code fills lazily (the culture
## tables, the shared villager palette and its armour ramps) is filled on the main thread in _init (warm-up) before
## the first task starts. One task runs at a time.

const BUILDS_PER_FRAME := 1

var threaded := true
var climate := &""                 # the land and the sky where the player is (LandDress): whoever is asked for without his own is dressed for it
var built := 0                     # rigs made (telemetry)
var worker_us := 0                 # time the worker spent on descriptions (telemetry)

var _mutex := Mutex.new()
var _queue: Array = []             # [[id, person, ctx]] waiting for the worker (guarded by _mutex)
var _ready: Dictionary = {}        # id -> {look, desc} finished, not yet built (guarded by _mutex)
var _asked: Dictionary = {}        # id -> true: requested and not yet taken (main thread only)
var _task := -1
var _budget := BUILDS_PER_FRAME
var _closed := false
static var primed := false          # the tables of people and gear are filled: from now on a worker only reads them


func _init(p_threaded := true, culture: StringName = &"hearthfolk") -> void:
	threaded = p_threaded
	# Warm-up on the main thread: what look_for and build_volume fill lazily (the culture tables, the shared palette
	# and its armour ramps) is filled here, once, so the worker only ever reads them.
	CultureDress.people_cultures()
	NpcAssembler.look_for({person_seed = 1, lineage_seed = 1, culture = culture, role = &"commoner", wealth = &"common",
		sex = &"m", age_band = &"adult"}, {culture = culture, wealth = &"common", variety = 1.0, gore = "off"})
	GearLayers.register_groups(VillagerPalette.shared(), GearLayers.NPC_GROUPS)
	RigBake.material()
	FigureOps.bone_index(&"hips")
	primed = true


## Call once at the top of each AI tick: resets the per-frame build budget and keeps the worker fed.
func begin_frame() -> void:
	_budget = BUILDS_PER_FRAME
	_pump()


## Queue a person's description. `person` and `ctx` are NpcAssembler.look_for's arguments. Asking twice is a no-op.
func request(id: Variant, person: Dictionary, ctx: Dictionary) -> void:
	if _closed or _asked.has(id):
		return
	_asked[id] = true
	if climate != &"" and not person.has(&"climate") and not ctx.has("climate"):
		ctx = ctx.merged({"climate": climate})
	if not threaded:
		var r := _describe(person, ctx)
		_mutex.lock()
		_ready[id] = r
		_mutex.unlock()
		return
	_mutex.lock()
	_queue.append([id, person, ctx])
	_mutex.unlock()
	_pump()


func is_requested(id: Variant) -> bool:
	return _asked.has(id)


## The rig for `id` when its description is ready and this frame's budget allows a build; otherwise null (ask again
## next frame). Returns {rig: CrowdRig, look: NpcLook} or {}.
func take(id: Variant, mat: Material, glow: Material) -> Dictionary:
	if _budget <= 0 or not _asked.has(id):
		return {}
	_mutex.lock()
	var r: Variant = _ready.get(id, null)
	if r != null:
		_ready.erase(id)
	_mutex.unlock()
	if r == null:
		return {}
	_budget -= 1
	_asked.erase(id)
	var d := r as Dictionary
	var rig := CrowdRig.from_desc(d["desc"] as Dictionary, mat, glow)
	built += 1
	return {"rig": rig, "look": d["look"]}


## The finished description alone ({look, desc}, {} while the worker is at it), for a body somebody else builds (TownFighters).
func take_desc(id: Variant) -> Dictionary:
	if not _asked.has(id):
		return {}
	_mutex.lock()
	var r: Variant = _ready.get(id, null)
	if r != null:
		_ready.erase(id)
	_mutex.unlock()
	if r == null:
		_pump()
		return {}
	_asked.erase(id)
	return r as Dictionary


## Drop a request that is no longer wanted (the group left the ring before its rig was built).
func forget(id: Variant) -> void:
	_asked.erase(id)
	_mutex.lock()
	_ready.erase(id)
	for i in range(_queue.size() - 1, -1, -1):
		if (_queue[i] as Array)[0] == id:
			_queue.remove_at(i)
	_mutex.unlock()


## Is what was asked for under `id` described?
func has_desc(id: Variant) -> bool:
	_mutex.lock()
	var there := _ready.has(id)
	_mutex.unlock()
	if not there and _asked.has(id):
		_pump()
	return there


func pending() -> int:
	_mutex.lock()
	var n := _queue.size() + _ready.size()
	_mutex.unlock()
	return n


## Waits for the worker and drops everything (scene teardown).
func close() -> void:
	_closed = true
	_mutex.lock()
	_queue.clear()
	_mutex.unlock()
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	_mutex.lock()
	_ready.clear()
	_mutex.unlock()
	_asked.clear()


func _pump() -> void:
	if not threaded or _closed:
		return
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	_mutex.lock()
	var has_work := not _queue.is_empty()
	_mutex.unlock()
	if has_work:
		_task = WorkerThreadPool.add_task(_work, false, "CrowdRigFactory")


## Worker: describes queued people one by one until the queue is empty.
func _work() -> void:
	while true:
		_mutex.lock()
		if _queue.is_empty() or _closed:
			_mutex.unlock()
			return
		var job: Array = _queue.pop_front()
		_mutex.unlock()
		var t0 := Time.get_ticks_usec()
		var r := _describe(job[1] as Dictionary, job[2] as Dictionary)
		_mutex.lock()
		worker_us += Time.get_ticks_usec() - t0
		if not _closed:
			_ready[job[0]] = r
		_mutex.unlock()


static func _describe(person: Dictionary, ctx: Dictionary) -> Dictionary:
	var look := NpcAssembler.look_for(person, ctx)
	var desc := NpcAssembler.build_rig_desc(look)
	if FigureModel.usable():
		# the sculpted body is made here too, so a person is never seen without it
		var m := FigureModel.make(desc)
		if is_instance_valid(m):
			desc["figure_model"] = m
			desc["coarse"] = CrowdRig.coarse_of(desc)
		else:
			desc["no_figure"] = true
	return {"look": look, "desc": desc}
