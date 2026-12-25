class_name SiteDescent
extends Node
## P1 perf: the hold at a site dungeon's door or stair. A level is built on a worker and assembled a little a frame while
## the player walks up to it (ValleySiteDungeons.prefetch, advance), so going through is one short step. A player who gets
## there first waits here instead of in a frozen frame: the loading card comes up, the level is finished behind it at a
## larger share of the frame, then `job` (the door itself) runs and the card goes.
##
## One at a time a host; asking again while one waits does nothing. With the level standing by, `job` runs at once.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const NODE_NAME := "SiteDescent"
const LoadingVeilT := preload("res://ui/loading_veil.gd")
## A wait shorter than this shows no card (it would only flash).
const CARD_AFTER_MS := 180
const BUDGET_US := 8000
const LINE := "valley.site_descent.first_step"          # a key of the string table

var _host: Node = null
var _slot := 0
var _level := -1
var _title := ""
var _job := Callable()
var _since := 0
var _veil: CanvasLayer = null


## Runs `job` once slot `slot`'s level `level` (-1: as it stands) can be gone into without a wait.
static func go(host: Node, slot: int, level: int, title: String, job: Callable) -> void:
	var zzt := Time.get_ticks_usec()
	if is_waiting(host):
		return
	zzt = LoadTrace.zz(zzt, "site_descent.gd go:31")
	var w: Variant = host.get(&"world")
	zzt = LoadTrace.zz(zzt, "site_descent.gd go:32")
	var sd: ValleySiteDungeons = null
	zzt = LoadTrace.zz(zzt, "site_descent.gd go:33")
	if w is ValleyWorld and slot > 0 and (w as ValleyWorld).prefetch_site_dungeon(slot):
		sd = (w as ValleyWorld).site_dungeons
	zzt = LoadTrace.zz(zzt, "site_descent.gd go:35")
	if sd == null or not host.is_inside_tree() or not sd.prefetch(slot, level) or sd.is_ready(slot, level):
		job.call()
		return
	zzt = LoadTrace.zz(zzt, "site_descent.gd go:38")
	var d := SiteDescent.new()
	zzt = LoadTrace.zz(zzt, "site_descent.gd go:39")
	d.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "site_descent.gd go:40")
	d._host = host
	zzt = LoadTrace.zz(zzt, "site_descent.gd go:41")
	d._slot = slot
	zzt = LoadTrace.zz(zzt, "site_descent.gd go:42")
	d._level = level
	zzt = LoadTrace.zz(zzt, "site_descent.gd go:43")
	d._title = title
	zzt = LoadTrace.zz(zzt, "site_descent.gd go:44")
	d._job = job
	zzt = LoadTrace.zz(zzt, "site_descent.gd go:45")
	d._since = Time.get_ticks_msec()
	zzt = LoadTrace.zz(zzt, "site_descent.gd go:46")
	host.add_child(d)


static func is_waiting(host: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	return host.has_node(NodePath(NODE_NAME))


func _process(_dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var w: Variant = _host.get(&"world")
	zzt = LoadTrace.zz(zzt, "site_descent.gd _process:55")
	var sd: ValleySiteDungeons = (w as ValleyWorld).site_dungeons if w is ValleyWorld else null
	zzt = LoadTrace.zz(zzt, "site_descent.gd _process:56")
	if sd == null:                                # the world went while they waited
		_finish()
		return
	zzt = LoadTrace.zz(zzt, "site_descent.gd _process:59")
	if _veil == null and Time.get_ticks_msec() - _since >= CARD_AFTER_MS:
		_raise()
	zzt = LoadTrace.zz(zzt, "site_descent.gd _process:61")
	sd.prefetch(_slot, _level)                    # still wanted (a pack that fell since asks for it afresh)
	zzt = LoadTrace.zz(zzt, "site_descent.gd _process:62")
	sd.advance(BUDGET_US)
	zzt = LoadTrace.zz(zzt, "site_descent.gd _process:63")
	if not sd.is_ready(_slot, _level):
		return
	zzt = LoadTrace.zz(zzt, "site_descent.gd _process:65")
	_job.call()
	zzt = LoadTrace.zz(zzt, "site_descent.gd _process:66")
	_finish()


## Keys pressed while the hold waits for its card go nowhere: the player is on the stair already.
func _input(event: InputEvent) -> void:
	var zzt := Time.get_ticks_usec()
	if _veil == null and event is InputEventKey:
		get_viewport().set_input_as_handled()


func _raise() -> void:
	var zzt := Time.get_ticks_usec()
	var l := FlagonDoor.launcher_of(_host)
	zzt = LoadTrace.zz(zzt, "site_descent.gd _raise:77")
	if l != null and l.has_method(&"loading_veil"):
		_veil = l.call(&"loading_veil")
	else:
		_veil = LoadingVeilT.new()
		_host.add_child(_veil)
	zzt = LoadTrace.zz(zzt, "site_descent.gd _raise:82")
	_veil.call(&"raise", _title, ScreenWords.w(LINE))


func _finish() -> void:
	var zzt := Time.get_ticks_usec()
	set_process(false)
	zzt = LoadTrace.zz(zzt, "site_descent.gd _finish:87")
	set_process_input(false)
	zzt = LoadTrace.zz(zzt, "site_descent.gd _finish:88")
	name = NODE_NAME + "Done"                     # the next door may open while this card fades
	zzt = LoadTrace.zz(zzt, "site_descent.gd _finish:89")
	if _veil != null and is_instance_valid(_veil):
		await _veil.call(&"lower", 3)
		if is_instance_valid(_veil) and _veil.get_parent() == _host:
			_veil.queue_free()
	zzt = LoadTrace.zz(zzt, "site_descent.gd _finish:93")
	queue_free()
