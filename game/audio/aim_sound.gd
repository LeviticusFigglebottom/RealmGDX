extends RefCounted
## One soft sound for the goal line on the screen: its aim is done ("aim_done"), or it asks another thing now
## ("aim_changed"). Only where nothing else has told him: the journal's card has sounds of its own, and after one of those
## this one keeps still. Never twice within GAP_S; what falls into that time is left out, not saved up. It waits for the end
## of a fight, a talk or a page (`free`), and so comes after the blow and after the word, not over them.
##
## "Changed" is a change of the matter, or of a step that its owner names (PlayerQuestLog.turn_aim). New words for the same
## matter are none: the hour, the way there, a door that is shut by night reword the line many times a day.
##
##   aim.look(dt, led, step, free)     twice a second: what the goal line speaks of, that matter's step, and whether he is free to hear
##
## Owned by ValleyFirstHour, one per player slot; not saved. No class_name: preload it.

const GAP_S := 10.0
const AFTER_S := 0.9                     # so long after the deed: a card that will tell of it is in the line by then
const STALE_S := 60.0                    # a fight of a minute, and nobody wants to know any more
const SETTLE_S := 4.0                    # after a load the matters come in one by one
const STANDS_S := 1.5                    # a matter that is on the line for a breath only has not changed it
const DONE := &"aim_done"
const CHANGED := &"aim_changed"

static var planted := ""                 # op_lint: static ok, tests only: "often": no gap; "words": it does not wait to be free

var play := Callable()                   # (action: StringName) -> void
var played: Array = []                   # [action, second]: the last few, for the tests and whoever measures
var _clock := 0.0
var _last := -INF                        # when he was last told of an aim, by a card or from here
var _led := ""                           # the matter the line spoke of, "" before the first
var _step := ""
var _next := ""
var _next_since := 0.0
var _due := &""
var _due_at := 0.0
var _began := 0.0


## A card of the journal has just sounded: that was the telling.
func told() -> void:
	_last = _clock
	_due = &""


## May a card that only says "it goes on" be heard? Not in the same breath as the last sound of an aim.
func may_sound() -> bool:
	return planted == "often" or _clock - _last >= GAP_S


## The owner of the matter `qid` says that its step is done, or that it has become another.
func turned(qid: String, done: bool) -> void:
	if qid != "" and qid == _led:
		_want(DONE if done else CHANGED)


## Another journey: nothing of the last one sounds.
func forget() -> void:
	_led = ""
	_step = ""
	_next = ""
	_due = &""
	_last = -INF


func look(dt: float, led: String, step: String, free: bool) -> void:
	_clock += dt
	if led != "" and _led == "":
		_led = led                       # the first aim of a journey, or of a load, is no change
		_step = step
		_began = _clock
	elif led == _led:
		if step != _step and step != "" and _step != "":
			_want(DONE)
		_step = step
		_next = ""
	elif led != "":
		if led != _next:
			_next = led
			_next_since = _clock
		if _clock - _next_since >= STANDS_S:
			_led = led
			_step = step
			_next = ""
			_want(CHANGED)
	if _due != &"" and _clock - _due_at > STALE_S:
		_due = &""
	if _due == &"" or not (free or planted == "words") or _clock - _due_at < AFTER_S:
		return
	var what := _due
	_due = &""
	if not may_sound():
		return
	_last = _clock
	played.append([what, _clock])
	if played.size() > 16:
		played.pop_front()
	if play.is_valid():
		play.call(what)


## What is done goes before what has changed: a step done brings the next one with it.
func _want(what: StringName) -> void:
	if _clock - _began < SETTLE_S or _due == DONE:
		return
	_due = what
	_due_at = _clock
