class_name TaskBook
extends RefCounted
## Tool only: who still has a worker running when the game closes.
static var mx := Mutex.new()
static var open := {}
static var last: Node = null


## The first child of the root goes last: what is open then, nobody waits for any more.
class Last extends Node:
	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			TaskBook.tell("last")


static func _watch() -> void:
	if last != null or OS.get_thread_caller_id() != OS.get_main_thread_id():
		return
	last = Last.new()
	var root := (Engine.get_main_loop() as SceneTree).root
	root.add_child.call_deferred(last)
	root.move_child.call_deferred(last, 0)


static func add_task(c: Callable, hp: bool = false, d: String = "") -> int:
	var id := WorkerThreadPool.add_task(c, hp, d)
	_note("t%d" % id, d, c)
	return id


static func add_group_task(c: Callable, n: int, k: int = -1, hp: bool = false, d: String = "") -> int:
	var id := WorkerThreadPool.add_group_task(c, n, k, hp, d)
	_note("g%d" % id, d, c)
	return id


static func _note(k: String, d: String, c: Callable) -> void:
	_watch()
	mx.lock()
	open[k] = "%s | %s | begun %d ms" % [d, str(c.get_method()), Time.get_ticks_msec()]
	mx.unlock()


static func wait_for_task_completion(id: int) -> int:
	var e := WorkerThreadPool.wait_for_task_completion(id)
	mx.lock()
	open.erase("t%d" % id)
	mx.unlock()
	return e


static func wait_for_group_task_completion(id: int) -> void:
	WorkerThreadPool.wait_for_group_task_completion(id)
	mx.lock()
	open.erase("g%d" % id)
	mx.unlock()


static func tell(when: String) -> void:
	mx.lock()
	print("TASKS %s at %d ms: %d nobody waited for" % [when, Time.get_ticks_msec(), open.size()])
	for k: String in open:
		var id := int(k.substr(1))
		var done := WorkerThreadPool.is_task_completed(id) if k[0] == "t" else WorkerThreadPool.is_group_task_completed(id)
		print("TASK %s %s done=%s | %s" % [when, k, done, open[k]])
	mx.unlock()


## Every node without a parent, its 3D instances counted: at the close nobody will free them.
static func orphans(when: String) -> void:
	var ids := Node.get_orphan_node_ids()
	var by := {}
	var all := 0
	for id: int in ids:
		var n := instance_from_id(id) as Node
		if n == null or n == (Engine.get_main_loop() as SceneTree).root:
			continue
		var vis := 1 if n is VisualInstance3D else 0
		var names := PackedStringArray()
		for c: Node in n.find_children("*", "VisualInstance3D", true, false):
			vis += 1
			if names.size() < 4:
				names.append(String(c.name))
		if n.get_parent() != null:
			continue
		all += vis
		var scr := n.get_script() as Script
		var k := "%s | %s | %s | inside: %s" % [n.get_class(), String(n.name).rstrip("0123456789"), scr.resource_path if scr != null else "-", ", ".join(names)]
		var row: Array = by.get(k, [0, 0, 0])
		row[0] += 1
		row[1] += vis
		row[2] += int(n.is_queued_for_deletion())
		by[k] = row
	print("ORPHANS %s: %d nodes in %d kinds, %d of them 3D instances" % [when, ids.size(), by.size(), all])
	for k: String in by:
		print("ORPHAN %s x%d, instances %d, to be freed %d: %s" % [when, by[k][0], by[k][1], by[k][2], k])
