extends "res://tests/life/test_defeat_frame.gd"
# Where the frames of a wake go: every frame over 25 ms with the spans that ran in it.
var _n := 0
static var seg := {}
static var at0 := 0

class Mark extends Node:
	var tag := ""
	func _init(t: String, pr: int) -> void:
		tag = t
		process_mode = Node.PROCESS_MODE_ALWAYS
		process_priority = pr
		process_physics_priority = pr
	func _process(_d: float) -> void:
		get_meta(&"m").call("pr." + tag)
	func _physics_process(_d: float) -> void:
		get_meta(&"m").call("ph." + tag)

static func mark(k: String) -> void:
	var now := Time.get_ticks_usec()
	seg[k] = snappedf(float(seg.get(k, 0.0)) + (now - at0) / 1000.0, 0.1)
	at0 = now

func _frame() -> Dictionary:
	LoadTrace.reset()
	seg = {}
	at0 = Time.get_ticks_usec()
	var phys := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	var d: Dictionary = await super()
	mark("end")
	_n += 1
	if float(d["wall"]) > 25.0 or LoadTrace.spans.keys().any(func(k: String) -> bool: return k.begins_with("leave")):
		print("WAKEPART f%d %.0f ms  card %s laid %s jump %s  %s  %s" % [_n, d["wall"], str(ValleyPassage.is_running(v)), str(v._pages_laid), str(v.ai_director.clock.jumped()), str(_most()), _big()])
	return d

func _run() -> void:
	await _frames(2)
	var j: Dictionary = await _begin("wake_probe")
	print("boot ", j.get("ok"), " ", j.get("error", ""))
	for m: Mark in [Mark.new("first", -1000000), Mark.new("last", 1000000)]:
		m.set_meta(&"m", mark)
		root.add_child(m)
	physics_frame.connect(func() -> void: mark("before_physics"))
	for barrow: bool in [true, true, true, false, false]:
		ValleyOrientation.pass_minutes(v, posmod(22 * 60 - ValleyOrientation.visible_minute(v), 1440))
		v.session.flush_p5_day()
		if barrow:
			v.action_toggle_dungeon()
		await _frames(30)
		_n = 0
		print("WAKEPART --- ", "barrow" if barrow else "open")
		_mark_all()
		var d := await _defeat()
		print("WAKEPART longest %.0f at frame %d of %d" % [d["wall"], d["at"], d["frames"]])
	await LJ.finish(self, j)
	quit(0)

func _big() -> Dictionary:
	var out := {}
	for k: String in LoadTrace.spans:
		if float(LoadTrace.spans[k]) >= 4.0:
			out[k] = snappedf(float(LoadTrace.spans[k]), 0.1)
	return out


## A mark as the first child of each node that has a `_process` of its own: what lies between two marks is that node's.
func _mark_all() -> void:
	for n: Node in root.find_children("*", "Node", true, false):
		if n is Mark or not n.is_processing() or n.get_script() == null or n.has_meta(&"marked"):
			continue
		n.set_meta(&"marked", true)
		var m := Mark.new(String((n.get_script() as Script).resource_path.get_file()), n.process_priority)
		m.set_meta(&"m", mark)
		m.set_physics_process(false)
		n.add_child(m, false, Node.INTERNAL_MODE_FRONT)


func _most() -> Dictionary:
	var out := {}
	for k: String in seg:
		if float(seg[k]) >= 3.0:
			out[k] = seg[k]
	return out
