class_name KeysOwner
extends Node
## Who has the player's keys, and by what name (playtest 3, A9). One per PlayerController, its child; it runs while the tree stands.
##
## The scene tells it in one call everything that may hold them: `hold({&"talk": true, &"pause": false, ...})`. While any name is
## held the controller hears nothing. Then the watch: a holder that no longer stands on the screen (its page was freed, or its flag was
## left up), a controller left deaf with no holder at all, a tree left standing with no menu open: after GONE_S the name goes to the
## log, the holder is told to let go, and the player walks again. He should never need it; the log says when he did.

##
## Who has the keys has the cursor too (MouseCaptureOwner), so a page named here can be used by the mouse and none can be
## forgotten. The few that hold him with nothing to point at are in NOTHING_TO_POINT_AT.

signal given_back(who: StringName)

const LOOK_S := 0.25
const GONE_S := 1.5
const NOTHING_TO_POINT_AT: Array[StringName] = [&"anvil", &"the road", &"rest"]

var stands := Callable()              # (name: StringName) -> bool: that holder is really there. Unset: believed
var let_go := Callable()              # (name: StringName) -> void: takes the holder's flag down
var stands_still := Callable()        # () -> bool: something open has a right to stop the tree. Unset: never looked at
var pc: PlayerController
## Off where a script drives the game (`--script`: film and measuring tools stop the tree and the controller by hand, on purpose).
var watch_nameless := Engine.get_main_loop() == null or Engine.get_main_loop().get_script() == null
var _held: Array[StringName] = []
var _freed: Array[StringName] = []    # the names the cursor is free for
var _gone := {}                       # name -> seconds it has held without standing there
var _look := 0.0


static func of(p: PlayerController) -> KeysOwner:
	if p == null or not is_instance_valid(p):
		return null
	var o := p.get_node_or_null(^"KeysOwner") as KeysOwner
	if o == null:
		o = KeysOwner.new()
		o.name = "KeysOwner"
		o.pc = p
		o.process_mode = Node.PROCESS_MODE_ALWAYS
		p.add_child(o)
	return o


## Everything that may hold the keys, name -> whether it does now. Returns true when somebody has them.
func hold(claims: Dictionary) -> bool:
	_held.clear()
	for n: StringName in claims:
		if claims[n]:
			_held.append(n)
	pc.input_enabled = _held.is_empty()
	_free_cursor()
	return not _held.is_empty()


func _free_cursor() -> void:
	var mo := MouseCaptureOwner.of(self, pc.slot)
	if mo == null:
		_freed.clear()                    # out of the tree the cursor's owner has let go of them already
		return
	for n: StringName in _freed.duplicate():
		if not _held.has(n):
			mo.set_reason(n, self, false)
			_freed.erase(n)
	for n: StringName in _held:
		if not n in NOTHING_TO_POINT_AT:
			mo.set_reason(n, self, true)
			if not _freed.has(n):
				_freed.append(n)


func names() -> Array[StringName]:
	return _held.duplicate()


func _process(dt: float) -> void:
	_look += dt
	if _look < LOOK_S:
		return
	var t := minf(_look, 0.5)             # one long frame is not a long while
	_look = 0.0
	if pc == null:
		return
	for n: StringName in _held.duplicate():
		if stands.is_valid() and _overdue(n, not bool(stands.call(n)), t):
			_held.erase(n)
			if let_go.is_valid():
				let_go.call(n)
			pc.input_enabled = _held.is_empty()
			_free_cursor()
			_say(n, "held the keys, and stands nowhere any more")
	if _overdue(&"nobody", watch_nameless and _held.is_empty() and not pc.input_enabled, t):
		pc.input_enabled = true
		_say(&"nobody", "held the keys: the controller was left deaf")
	if watch_nameless and stands_still.is_valid() and _overdue(&"the pause", get_tree().paused and not bool(stands_still.call()), t):
		get_tree().paused = false
		_say(&"the pause", "held the world, with no menu open")


func _overdue(n: StringName, wrong: bool, t: float) -> bool:
	if not wrong:
		_gone.erase(n)
		return false
	_gone[n] = float(_gone.get(n, 0.0)) + t
	if float(_gone[n]) < GONE_S:
		return false
	_gone.erase(n)
	return true


func _say(n: StringName, what: String) -> void:
	push_warning("KEYS: %s %s. Given back to player %d." % [n, what, pc.slot])
	given_back.emit(n)
