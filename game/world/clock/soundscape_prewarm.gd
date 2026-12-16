extends RefCounted
## WS4: synthesizes the weather soundscape overlays on worker threads after the valley loads.
##
## Why: SpatialAcousticsDirector builds a weather overlay's procedural loop (BiomeSoundscapeSynth.synthesize_layer,
## pure GDScript PCM) the first time that weather is heard: ~200-370 ms on the main thread, measured headless when the
## living clock's day rollover brought the first rain. With the clock the weather now changes during play, so that
## first-rain frame would land mid-walk. This builds the same streams off the main thread and puts them in the
## synth's cache under the director's own key ("proc:<layer>:<seed>"), so the director finds them ready.
##
## `synthesize_layer` is static and pure (RealmRng hashes, local buffers): safe on a worker. Results are written to
## per-task slots and only the main thread (`poll`) touches the synth's cache. Same seed, same samples: determinism
## is unchanged (the director would have built the identical stream itself).

var _director: Object = null
var _synth: Object = null
var _seed: int = 0
var _layers: Array[StringName] = []
var _tasks: Array[int] = []
var _results: Array = []
var _done := false
var installed := 0
var started_usec := 0
var finished_usec := 0


## Starts the worker tasks for every weather overlay not already cached. Returns the number of tasks started.
func start(director: Object) -> int:
	_director = director
	if director == null or not director.has_method(&"get_synth"):
		_done = true
		return 0
	if not bool(director.get("prefer_procedural")):
		_done = true  # the director loads disk assets first; nothing to synthesize
		return 0
	_synth = director.call(&"get_synth")
	_seed = int(director.get("soundscape_seed"))
	var cache: Dictionary = _synth.get("_stream_cache")
	for l: StringName in BiomeSoundscapeSynth.weather_overlays():
		var norm := StringName(String(l).strip_edges().to_lower())
		if not cache.has("proc:%s:%d" % [String(norm), _seed]):
			_layers.append(norm)
	for _i in _layers.size():
		_results.append([null])  # one holder per task: a worker only ever writes its own holder
	started_usec = Time.get_ticks_usec()
	for i in _layers.size():
		_tasks.append(WorkerThreadPool.add_task(_build.bind(i), false, "ws4_soundscape_prewarm"))
	if _tasks.is_empty():
		_done = true
	return _tasks.size()


func _build(i: int) -> void:
	(_results[i] as Array)[0] = BiomeSoundscapeSynth.synthesize_layer(_layers[i], _seed, BiomeSoundscapeSynth.DEFAULT_LOOP_SEC)


## Main thread, cheap: collects finished tasks and installs their streams. True once everything is in.
func poll() -> bool:
	if _done:
		return true
	var all_done := true
	for i in _tasks.size():
		if _tasks[i] < 0:
			continue
		if not WorkerThreadPool.is_task_completed(_tasks[i]):
			all_done = false
			continue
		WorkerThreadPool.wait_for_task_completion(_tasks[i])
		_tasks[i] = -1
		var wav: AudioStreamWAV = (_results[i] as Array)[0] as AudioStreamWAV
		(_results[i] as Array)[0] = null
		if wav == null or _synth == null or not is_instance_valid(_synth):
			continue
		var cache: Dictionary = _synth.get("_stream_cache")
		var key := "proc:%s:%d" % [String(_layers[i]), _seed]
		if not cache.has(key):
			cache[key] = {"stream": wav, "source": "procedural", "path": "", "layer": _layers[i]}
			installed += 1
	if all_done:
		_done = true
		finished_usec = Time.get_ticks_usec()
	return _done


## Blocks until every task is finished (teardown: a task must never outlive the scene).
func finish() -> void:
	for i in _tasks.size():
		if _tasks[i] >= 0:
			WorkerThreadPool.wait_for_task_completion(_tasks[i])
			_tasks[i] = -1
	_results.clear()
	_done = true


func is_done() -> bool:
	return _done


func layer_count() -> int:
	return _layers.size()
