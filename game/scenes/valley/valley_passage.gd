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
## Who wakes far from where he fell stands on ground that is still being read (ValleyWorld.is_held): he could not move, and
## did not know why. The card stays until he can, this long at the most.
const GROUND_MS := 15000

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
var _ground_till := 0              # the hours are over, and the card stays while the ground where he woke comes in (GROUND_MS at the most)
var _paused := false               # this passage paused the tree (and gives it back)
## Tests only: the card goes with the wake itself, as before, and what the hour asks for falls in the first frames he sees.
static var planted_no_settling := false
## Tools and tests: frames of work and the longest of them.
var frames := 0
var max_frame_usec := 0


## Passes `minutes` behind the card (`title`, `line`), then calls `done`. Without a living clock or a tree, at once.
static func go(host: Node, minutes: int, title: String, line: String, done: Callable) -> void:
	finish(host)
	var move := ValleyOrientation.begin_minutes(host, minutes) if host.is_inside_tree() else {}
	if move.is_empty():
		ValleyOrientation.pass_minutes(host, minutes)
		done.call()
		return
	var p := ValleyPassage.new()
	p.name = NODE_NAME
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p._host = host
	p._done = done
	p._move = move
	host.add_child(p)
	p._begin(title, line)


## The passage running on `host`, or null.
static func of(host: Node) -> ValleyPassage:
	return host.get_node_or_null(NodePath(NODE_NAME)) as ValleyPassage if host != null and is_instance_valid(host) else null


static func is_running(host: Node) -> bool:
	return of(host) != null


## Runs what is left of the host's passage now, its `done` with it. True when there was one.
static func finish(host: Node) -> bool:
	var p := of(host)
	if p == null:
		return false
	if not p._waking:
		(p._move["clock"] as LivingClock).finish_passage()
		p._end()
	p._write_save()
	p._finish()
	var s: Object = host.get(&"session") as Object
	if s != null and s.has_method(&"flush_p5_day"):
		s.call(&"flush_p5_day")            # a midnight crossed just now is finished with it
	return true


## The wake on `host` asks for a save now: `write` is called when the session has been read, a part a frame, with the tree
## still paused. False when no passage is at its wake (the caller saves as ever).
static func hold_save(host: Node, write: Callable) -> bool:
	var p := of(host)
	if p == null or not p._waking or p._save.is_valid() or p._game_session() == null:
		return false
	p._save = write
	return true


## Lets the host's passage go undone (its journey is being left). True when there was one.
static func drop(host: Node) -> bool:
	var p := of(host)
	if p == null:
		return false
	p._leave()
	return true


func _begin(title: String, line: String) -> void:
	if not get_tree().paused:
		get_tree().paused = true
		_paused = true
	var gs := _game_session()
	if gs != null:
		gs.before_save = finish.bind(_host)
	var l := FlagonDoor.launcher_of(_host)
	if l != null and l.has_method(&"loading_veil"):
		_veil = l.call(&"loading_veil")
		l.move_child(_veil, -1)
	else:
		_veil = LoadingVeilT.new()
		_host.add_child(_veil)
	_veil.call(&"raise", title, line)
	_since = Time.get_ticks_msec()


## The card hides the world: the work may begin. By the clock, not by a drawn frame (LoadingVeil.drawn): none is drawn
## headless or in a minimised window, and the hours would wait for one.
func _covered() -> bool:
	_shown += 1
	if DisplayServer.get_name() == "headless":
		return _shown > 1
	return _shown > 3 and Time.get_ticks_msec() - _since > int(LoadingVeilT.FADE_IN_S * 1000.0) + 50


func _process(_dt: float) -> void:
	if _ground_till > 0:
		if of(_host) != null:                  # another passage has begun, and the card is that one's now
			_ground_till = 0
			_veil = null if _veil == null or not is_instance_valid(_veil) or _veil.get_parent() != _host else _veil
		elif not _host_held() or Time.get_ticks_msec() > _ground_till:
			_ground_till = 0
			_lower()
		return
	if _over:                              # a card of its own goes with it; the launcher's looks after itself
		if _veil == null or not is_instance_valid(_veil) or not _veil.visible:
			if is_instance_valid(_veil):
				_veil.queue_free()
			queue_free()
		return
	if not _covered():
		return
	var clock: Variant = _move.get("clock")
	var us0 := Time.get_ticks_usec()
	if _waking:
		if not planted_no_settling and _host.has_method(&"wake_settles") and bool(_host.call(&"wake_settles")):
			pass                           # a piece a frame of what the new hour and place ask for, while nobody sees it
		elif not _save.is_valid():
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
	frames += 1
	max_frame_usec = maxi(max_frame_usec, Time.get_ticks_usec() - us0)


## The hours have passed: the sky is set and the host carries on with `_done`. The tree stays paused until `_finish`, which
## comes when the host has settled (`wake_settles`) and a save the wake asked for has been read.
func _end() -> void:
	if _over or _waking:
		return
	_waking = true
	_let_saves_be()
	ValleyOrientation.end_minutes(_host, _move)
	_done.call()
	if planted_no_settling and not _save.is_valid():
		_finish()


func _write_save() -> void:
	var write := _save
	_save = Callable()
	if write.is_valid():
		write.call()


## The world goes on and the card goes.
func _finish() -> void:
	if _over:
		return
	_close()
	if _host_held():
		_ground_till = Time.get_ticks_msec() + GROUND_MS
	else:
		_lower()


func _host_held() -> bool:
	if not is_instance_valid(_host):
		return false
	var w: Variant = _host.get(&"world")
	var a: Variant = _host.get(&"player_actor")
	return is_instance_valid(w) and w is ValleyWorld and is_instance_valid(a) and a is Node3D and (w as ValleyWorld).is_held(a as Node3D)


func _leave() -> void:
	if _over:
		return
	var clock: Variant = _move.get("clock")
	if is_instance_valid(clock) and not _waking:
		(clock as LivingClock).cancel_passage()
	if _save.is_valid() and _game_session() != null:
		_game_session().drop_read_ahead()
	_save = Callable()
	_close()
	_lower()


func _close() -> void:
	_over = true
	name = NODE_NAME + "Done"              # the next one may begin while this card fades
	_let_saves_be()
	if _paused and is_inside_tree():
		get_tree().paused = false
	_paused = false


func _let_saves_be() -> void:
	var gs := _game_session()
	if gs != null:
		gs.before_save = Callable()


func _lower() -> void:
	if _veil == null or not is_instance_valid(_veil):
		return
	var l := _veil.get_parent()
	# A world swap that has raised the launcher's card for itself lowers it itself.
	if _veil.is_inside_tree() and (l == _host or not bool(l.get(&"_veiled_busy"))):
		_veil.call(&"lower", 3)
	if l != _host:
		_veil = null


func _game_session() -> GameSession:
	var s: Variant = _host.get(&"session") if is_instance_valid(_host) else null
	return (s as Object).get(&"game_session") as GameSession if s is Object and is_instance_valid(s) else null


func _exit_tree() -> void:
	if _ground_till > 0:
		_ground_till = 0
		_lower()
	_leave()                               # the valley went under it: no card left up, no paused tree
