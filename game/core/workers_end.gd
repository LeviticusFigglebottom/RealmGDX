class_name WorkersEnd
extends RefCounted
## The program ends: whatever still runs or waits on the engine's worker threads is let out first, whoever began it (inn, houses, sounds,
## fields). With work still in the pool's queue the engine's own way out may hang for ever.
## This is the last net, and it cannot do what each host must do for himself: a lambda that uses its object, given to the pool and never
## waited for (wait_for_task_completion) though long done, is let go of after the scripts are gone, and the program falls (0xC0000005:
## the window closed while the inn was being built behind the card). test_leaving_early names every host that does not wait.
## Nobody has to tell of his work here. Every thread is asked to come and stand still at the same moment: when all stand, nothing else
## runs, and what was begun before has been through the queue. Twice, since a task that waits for another lends its thread meanwhile.

## A worker that waits for the main thread never comes: the main thread is here. What waits for the renderer is served meanwhile; for the
## rest the wait has this end, and the program is then ended where it stands, since its own way out would fall. The saves are on the disk by
## then (RealmLauncher._exit_tree), and the settings are written as they are changed.
const LONGEST_MS := 3000
static var off := false                   # (a test plants true: nobody is waited for)
static var last_ms := -1                  # how long the last wait was
static var last_all := false              # and whether all came
static var may_end := true                # the program may be ended where it stands (not in a test or a check: its exit code is its answer)


## Once the whole tree has left (every world has had its own _exit_tree), before its nodes are freed.
static func watch(tree: SceneTree) -> void:
	if tree != null and not tree.root.tree_exiting.is_connected(wait_for_all):
		tree.root.tree_exiting.connect(wait_for_all)
		may_end = tree.get_script() == null
		for a: String in OS.get_cmdline_user_args():
			if a in ["--check-boot", "check-boot", "--nodata", "nodata", "--leave-after", "--flow-probe"]:
				may_end = false


static func wait_for_all() -> void:
	if off:
		return
	var t0 := Time.get_ticks_msec()
	var threads := int(ProjectSettings.get_setting("threading/worker_pool/max_threads", -1))
	if threads < 1:
		threads = OS.get_processor_count()
	var low := clampi(int(threads * float(ProjectSettings.get_setting("threading/worker_pool/low_priority_thread_ratio", 0.3))), 1, maxi(1, threads - 1))
	last_all = true
	for _round in 2:
		last_all = _all_stand(low, false, t0 + LONGEST_MS) and last_all      # the long queue: the low tasks have only some of the threads
		last_all = _all_stand(threads, true, t0 + LONGEST_MS) and last_all
	last_ms = Time.get_ticks_msec() - t0
	if last_ms > 1000 or not last_all:
		print("WORKERS_END waited %d ms, %s" % [last_ms, "all came" if last_all else "not all came"])
	if not last_all and may_end:
		OS.kill(OS.get_process_id())


static func _all_stand(n: int, high: bool, until: int) -> bool:
	var m := Mutex.new()
	var here: Array[int] = [0]
	var g := WorkerThreadPool.add_group_task(func(_i: int) -> void:
		m.lock()
		here[0] += 1
		m.unlock()
		while int(here[0]) < n and Time.get_ticks_msec() < until:
			OS.delay_msec(1), n, n, high, "the program ends")      # l10n: ok (a worker task's name in the debugger)
	while not WorkerThreadPool.is_group_task_completed(g):
		if Time.get_ticks_msec() > until + 200:
			return false                                          # some of its threads are held
		RenderingServer.force_sync()                              # a mesh in hand may wait for the renderer, which is this thread's
		OS.delay_msec(1)
	WorkerThreadPool.wait_for_group_task_completion(g)
	return Time.get_ticks_msec() < until
