class_name ValleyPassage
extends Node
## Hours that pass while the player lies downed, sleeps or waits (ValleyOrientation.pass_then), a little a frame behind the loading card. ValleyOrientation.pass_minutes
## moves the same hours in one call: at a defeat that was one frame of several seconds.
##
## The world holds while it runs (the tree is paused, as under the pause menu): nothing else sees a half-moved clock,
## no autosave falls in the middle, and the end is the end pass_minutes gives (the same Chronicle hash, sky and carry).
## The steps are LivingClock.step_passage's; the card is the launcher's LoadingVeil, which also swallows the keys.
##
## One at a time a host. A save asked for meanwhile finishes it first (GameSession.before_save), so no file holds half
## a defeat; a save the wake itself asks for (a sleep's) is read a part a frame before the card goes (`hold_save`); a load that succeeds, or the valley going, drops it (`drop`): it belongs to the journey being left.

const NODE_NAME := "ValleyPassage"
const LoadingVeilT := preload("res://ui/loading_veil.gd")
## No new step is begun in a frame that has worked this long: the hours themselves (microseconds each) share a frame,
## and the steps that weigh something (the people brought up to the hour, a midnight's board, the quests) have their own.
const BUDGET_US := 2000

var _host: Node = null
var _done := Callable()
var _move := {}                    # ValleyOrientation.begin_minutes' plan
var _veil: CanvasLayer = null
var _shown := 0                    # frames since the card was raised, and when that was
var _since := 0
var _warmed := false
var _over := false
var _waking := false               # the hours are over and `_done` has run or is running
var _save := Callable()            # the save the wake asked for, still being read
var _paused := false               # this passage paused the tree (and gives it back)
## Tools and tests: frames of work and the longest of them.
var frames := 0
var max_frame_usec := 0


## Passes `minutes` behind the card (`title`, `line`), then calls `done`. Without a living clock or a tree, at once.
static func go(host: Node, minutes: int, title: String, line: String, done: Callable) -> void:
	var zzt := Time.get_ticks_usec()
	finish(host)
	zzt = LoadTrace.zz(zzt, "valley_passage.gd go:38")
	var move := ValleyOrientation.begin_minutes(host, minutes) if host.is_inside_tree() else {}
	zzt = LoadTrace.zz(zzt, "valley_passage.gd go:39")
	if move.is_empty():
		ValleyOrientation.pass_minutes(host, minutes)
		done.call()
		return
	zzt = LoadTrace.zz(zzt, "valley_passage.gd go:43")
	var p := ValleyPassage.new()
	zzt = LoadTrace.zz(zzt, "valley_passage.gd go:44")
	p.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_passage.gd go:45")
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	zzt = LoadTrace.zz(zzt, "valley_passage.gd go:46")
	p._host = host
	zzt = LoadTrace.zz(zzt, "valley_passage.gd go:47")
	p._done = done
	zzt = LoadTrace.zz(zzt, "valley_passage.gd go:48")
	p._move = move
	zzt = LoadTrace.zz(zzt, "valley_passage.gd go:49")
	host.add_child(p)
	zzt = LoadTrace.zz(zzt, "valley_passage.gd go:50")
	p._begin(title, line)


## The passage running on `host`, or null.
static func of(host: Node) -> ValleyPassage:
	var zzt := Time.get_ticks_usec()
	return host.get_node_or_null(NodePath(NODE_NAME)) as ValleyPassage if host != null and is_instance_valid(host) else null


static func is_running(host: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	return of(host) != null


## Runs what is left of the host's passage now, its `done` with it. True when there was one.
static func finish(host: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var p := of(host)
	zzt = LoadTrace.zz(zzt, "valley_passage.gd finish:65")
	if p == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_passage.gd finish:67")
	if not p._waking:
		(p._move["clock"] as LivingClock).finish_passage()
		p._end()
	zzt = LoadTrace.zz(zzt, "valley_passage.gd finish:70")
	p._write_save()
	zzt = LoadTrace.zz(zzt, "valley_passage.gd finish:71")
	p._finish()
	zzt = LoadTrace.zz(zzt, "valley_passage.gd finish:72")
	var s: Object = host.get(&"session") as Object
	zzt = LoadTrace.zz(zzt, "valley_passage.gd finish:73")
	if s != null and s.has_method(&"flush_p5_day"):
		s.call(&"flush_p5_day")            # a midnight crossed just now is finished with it
	zzt = LoadTrace.zz(zzt, "valley_passage.gd finish:75")
	return true


## The wake on `host` asks for a save now: `write` is called when the session has been read, a part a frame, with the tree
## still paused. False when no passage is at its wake (the caller saves as ever).
static func hold_save(host: Node, write: Callable) -> bool:
	var zzt := Time.get_ticks_usec()
	var p := of(host)
	zzt = LoadTrace.zz(zzt, "valley_passage.gd hold_save:82")
	if p == null or not p._waking or p._save.is_valid() or p._game_session() == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_passage.gd hold_save:84")
	p._save = write
	zzt = LoadTrace.zz(zzt, "valley_passage.gd hold_save:85")
	return true


## Lets the host's passage go undone (its journey is being left). True when there was one.
static func drop(host: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var p := of(host)
	zzt = LoadTrace.zz(zzt, "valley_passage.gd drop:91")
	if p == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_passage.gd drop:93")
	p._leave()
	zzt = LoadTrace.zz(zzt, "valley_passage.gd drop:94")
	return true


func _begin(title: String, line: String) -> void:
	var zzt := Time.get_ticks_usec()
	if not get_tree().paused:
		get_tree().paused = true
		_paused = true
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _begin:101")
	var gs := _game_session()
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _begin:102")
	if gs != null:
		gs.before_save = finish.bind(_host)
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _begin:104")
	var l := FlagonDoor.launcher_of(_host)
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _begin:105")
	if l != null and l.has_method(&"loading_veil"):
		_veil = l.call(&"loading_veil")
		l.move_child(_veil, -1)
	else:
		_veil = LoadingVeilT.new()
		_host.add_child(_veil)
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _begin:111")
	_veil.call(&"raise", title, line)
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _begin:112")
	_since = Time.get_ticks_msec()


## The card hides the world: the work may begin. By the clock, not by a drawn frame (LoadingVeil.drawn): none is drawn
## headless or in a minimised window, and the hours would wait for one.
func _covered() -> bool:
	var zzt := Time.get_ticks_usec()
	_shown += 1
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _covered:119")
	if DisplayServer.get_name() == "headless":
		return _shown > 1
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _covered:121")
	return _shown > 3 and Time.get_ticks_msec() - _since > int(LoadingVeilT.FADE_IN_S * 1000.0) + 50


func _process(_dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if _over:                              # a card of its own goes with it; the launcher's looks after itself
		if _veil == null or not is_instance_valid(_veil) or not _veil.visible:
			if is_instance_valid(_veil):
				_veil.queue_free()
			queue_free()
		return
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _process:131")
	if not _covered():
		return
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _process:133")
	var clock: Variant = _move.get("clock")
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _process:134")
	var us0 := Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _process:135")
	if _waking:
		if not _save.is_valid():
			_finish()
		elif _game_session().read_ahead(BUDGET_US):
			_write_save()
	elif not is_instance_valid(clock) or not (clock as LivingClock).passing():
		if not _warmed and _host.has_method(&"warm_interact"):
			_warmed = true                 # behind the card, not in the first frame he sees
			_host.call(&"warm_interact")
		else:
			_end()                         # the wake has a frame of its own
	else:
		while not (clock as LivingClock).step_passage():
			if Time.get_ticks_usec() - us0 > BUDGET_US:
				break
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _process:150")
	frames += 1
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _process:151")
	max_frame_usec = maxi(max_frame_usec, Time.get_ticks_usec() - us0)


## The hours have passed: the sky is set and the host carries on with `_done`. The tree stays paused until `_finish`.
func _end() -> void:
	var zzt := Time.get_ticks_usec()
	if _over or _waking:
		return
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _end:158")
	_waking = true
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _end:159")
	_let_saves_be()
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _end:160")
	ValleyOrientation.end_minutes(_host, _move)
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _end:161")
	_done.call()
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _end:162")
	if not _save.is_valid():
		_finish()


func _write_save() -> void:
	var zzt := Time.get_ticks_usec()
	var write := _save
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _write_save:168")
	_save = Callable()
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _write_save:169")
	if write.is_valid():
		write.call()


## The world goes on and the card goes.
func _finish() -> void:
	var zzt := Time.get_ticks_usec()
	if _over:
		return
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _finish:177")
	_close()
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _finish:178")
	_lower()


func _leave() -> void:
	var zzt := Time.get_ticks_usec()
	if _over:
		return
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _leave:184")
	var clock: Variant = _move.get("clock")
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _leave:185")
	if is_instance_valid(clock) and not _waking:
		(clock as LivingClock).cancel_passage()
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _leave:187")
	if _save.is_valid() and _game_session() != null:
		_game_session().drop_read_ahead()
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _leave:189")
	_save = Callable()
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _leave:190")
	_close()
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _leave:191")
	_lower()


func _close() -> void:
	var zzt := Time.get_ticks_usec()
	_over = true
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _close:196")
	name = NODE_NAME + "Done"              # the next one may begin while this card fades
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _close:197")
	_let_saves_be()
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _close:198")
	if _paused and is_inside_tree():
		get_tree().paused = false
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _close:200")
	_paused = false


func _let_saves_be() -> void:
	var zzt := Time.get_ticks_usec()
	var gs := _game_session()
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _let_saves_be:205")
	if gs != null:
		gs.before_save = Callable()


func _lower() -> void:
	var zzt := Time.get_ticks_usec()
	if _veil == null or not is_instance_valid(_veil):
		return
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _lower:212")
	var l := _veil.get_parent()
	# A world swap that has raised the launcher's card for itself lowers it itself.
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _lower:214")
	if _veil.is_inside_tree() and (l == _host or not bool(l.get(&"_veiled_busy"))):
		_veil.call(&"lower", 3)
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _lower:216")
	if l != _host:
		_veil = null


func _game_session() -> GameSession:
	var zzt := Time.get_ticks_usec()
	var s: Variant = _host.get(&"session") if is_instance_valid(_host) else null
	zzt = LoadTrace.zz(zzt, "valley_passage.gd _game_session:222")
	return (s as Object).get(&"game_session") as GameSession if s is Object and is_instance_valid(s) else null


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	_leave()                               # the valley went under it: no card left up, no paused tree
