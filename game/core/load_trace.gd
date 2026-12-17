class_name LoadTrace
extends RefCounted
## Fine load-phase timings (b-load): code under a scene load calls `LoadTrace.add(tag, t0_usec)` at the end of a
## step and tools/visual_audit/load_phases.gd prints the totals. Main thread only (a static dictionary, no lock);
## a step that runs on workers is timed around its wait on the main thread. Costs one dictionary write per step.

static var spans := {}   # tag -> total ms (float) since the last reset()
## P1 perf: the loading card's heartbeat. A load blocks the main thread for seconds; each step end (`add`, `tick`)
## and each worker wait (`wait_group`, `wait_task`) calls `pump`, which the launcher sets while its card is up so the
## card can draw a frame (LoadingVeil.pump_frame throttles itself). Unset (headless, tests), it costs one check.
static var pump := Callable()


static func add(tag: String, t0_usec: int) -> void:
	if OS.get_thread_caller_id() != OS.get_main_thread_id():
		return   # worker threads neither time spans nor draw the card
	spans[tag] = float(spans.get(tag, 0.0)) + float(Time.get_ticks_usec() - t0_usec) / 1000.0
	if pump.is_valid():
		pump.call()


## A point inside a long load where the card may draw (no timing).
static func tick() -> void:
	if pump.is_valid() and OS.get_thread_caller_id() == OS.get_main_thread_id():
		pump.call()


## WorkerThreadPool.wait_for_group_task_completion, letting the card draw while the workers run.
static func wait_group(grp: int) -> void:
	if pump.is_valid() and OS.get_thread_caller_id() == OS.get_main_thread_id():
		while not WorkerThreadPool.is_group_task_completed(grp):
			pump.call()
			OS.delay_usec(1000)
	WorkerThreadPool.wait_for_group_task_completion(grp)


## WorkerThreadPool.wait_for_task_completion, letting the card draw while the worker runs.
static func wait_task(task: int) -> void:
	if pump.is_valid() and OS.get_thread_caller_id() == OS.get_main_thread_id():
		while not WorkerThreadPool.is_task_completed(task):
			pump.call()
			OS.delay_usec(1000)
	WorkerThreadPool.wait_for_task_completion(task)


static func reset() -> void:
	spans.clear()


## Rounded copy for printing.
static func snapshot() -> Dictionary:
	var out := {}
	for k: String in spans:
		out[k] = snappedf(float(spans[k]), 0.1)
	return out
