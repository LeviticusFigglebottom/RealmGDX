class_name MouseCaptureOwner
extends Node
## The only writer of the OS cursor mode in live play (docs/COMBAT_CONTROLS_AUDIT_SPEC.md section 3).
##
## One owner per player slot per SceneTree, found with `of(node, slot)`; it lives under the tree root so the
## launcher, a pause menu and a PlayerController all reach the same one. It is not an autoload and holds no
## player state: only "who wants the cursor free, and why". Only the slot bound to keyboard and mouse
## (`writes_os_cursor`) touches `Input.mouse_mode`; other slots keep a stack for their own input gating.
##
## The cursor is captured when gameplay wants it (`gameplay_wants_capture`), the window has focus, the
## player has not freed it (Esc in a scene with no pause menu), and no release reason is held. A modal
## holds a reason while it is open:
##
##     MouseCaptureOwner.hold(self, &"pause", true)     # open
##     MouseCaptureOwner.hold(self, &"pause", false)    # close
##
## Whether a page wants the cursor is asked in one place, here (`page_up`), and no scene keeps a list of its pages for it.
## Two things answer, and a new page is always one of them: every window of the kit and every page a pad can walk is in
## PAGES by itself (UiWindow, PadNav), looked at each frame while it shows; and whatever takes the player's keys frees his
## cursor with them (KeysOwner), under the same name.
##
## A reason whose holder leaves the tree is dropped by itself, so a freed modal cannot leak a free cursor.
## After the window regains focus (or after Esc), the first mouse press recaptures and is consumed, and
## `swallowing_buttons()` stays true until every mouse button is up, so that click never swings a weapon.
## Headless and automated runs never write the OS cursor; `desired_mode()` still answers for tests.

signal mode_changed(slot: int, mode: int)

const GROUP := &"mouse_capture_owner"
const PAGES := &"pages_with_a_cursor"   # Controls that want the cursor free for as long as they show
const A_PAGE := &"page"

## Tests only: nothing frees the pointer, as on every shared card until 31 December.
static var planted_deaf := false

var slot := 0
var writes_os_cursor := true          # false for gamepad-only slots
var gameplay_wants_capture := false   # true while a live 3D scene with a player is running
var os_writes_enabled := true         # a host sets false for automated sweeps in a window
var _reasons: Array[Dictionary] = []  # {token: int, reason: StringName, holder_id: int}
var _next_token := 1
var _window_focused := true
var _needs_click := false             # focus came back or the player freed the cursor: wait for a click
var _swallow_buttons := false
var _last_mode := -1


## The owner for `slot` in `ctx`'s tree (created on first use). Null when `ctx` is not in a tree.
static func of(ctx: Node, p_slot := 0) -> MouseCaptureOwner:
	if ctx == null or not is_instance_valid(ctx) or not ctx.is_inside_tree():
		return null
	return of_tree(ctx.get_tree(), p_slot)


## Owners created this frame whose add_child was deferred, keyed "<tree id>:<slot>".
static var _pending := {}


## The owner joins the root at the end of the frame: a caller may run inside a subtree the root is still
## setting up (a scene's _ready during the launcher's), where root.add_child() fails. It keeps its state
## meanwhile, and lookups this frame return the same pending owner.
static func of_tree(tree: SceneTree, p_slot := 0) -> MouseCaptureOwner:
	if tree == null or tree.root == null:
		return null
	var node_name := "MouseCaptureOwner%d" % p_slot
	var found := tree.root.get_node_or_null(NodePath(node_name)) as MouseCaptureOwner
	if found != null:
		return found
	var key := "%d:%d" % [tree.get_instance_id(), p_slot]
	var waiting: Variant = _pending.get(key, null)
	if waiting != null and is_instance_valid(waiting):
		return waiting as MouseCaptureOwner
	var made := MouseCaptureOwner.new()
	made.name = node_name
	made.slot = p_slot
	made.writes_os_cursor = p_slot == 0
	made.process_mode = Node.PROCESS_MODE_ALWAYS
	made.add_to_group(GROUP)
	_pending[key] = made
	tree.root.add_child.call_deferred(made)
	return made


## One-line call for a modal: hold (`on` true) or drop (`on` false) `reason` on behalf of `holder`.
static func hold(holder: Node, reason: StringName, on: bool, p_slot := 0) -> void:
	var o := of(holder, p_slot)
	if o != null:
		o.set_reason(reason, holder, on)


## One-line call for a scene: live play wants the cursor captured (true) or this is a menu (false).
static func gameplay(ctx: Node, wants_capture: bool, p_slot := 0) -> void:
	var o := of(ctx, p_slot)
	if o != null:
		o.set_gameplay_capture(wants_capture)


func set_gameplay_capture(wants_capture: bool) -> void:
	gameplay_wants_capture = wants_capture
	if wants_capture:
		_needs_click = false
	_apply()


## Push a reason the cursor must be free. Returns a token; pop with that token.
func push_release(reason: StringName, holder: Object) -> int:
	var token := _next_token
	_next_token += 1
	_reasons.append({"token": token, "reason": reason, "holder_id": holder.get_instance_id() if holder != null else 0})
	if holder is Node and not (holder as Node).tree_exiting.is_connected(_on_holder_exiting.bind(holder.get_instance_id())):
		(holder as Node).tree_exiting.connect(_on_holder_exiting.bind(holder.get_instance_id()), CONNECT_ONE_SHOT)
	_needs_click = false
	_apply()
	return token


func pop_release(token: int) -> void:
	for i in _reasons.size():
		if int(_reasons[i]["token"]) == token:
			_reasons.remove_at(i)
			break
	_apply()


func pop_all_for(holder: Object) -> void:
	if holder == null:
		return
	_drop_holder(holder.get_instance_id())


## Idempotent hold: at most one entry per (holder, reason).
func set_reason(reason: StringName, holder: Object, on: bool) -> void:
	on = on and not planted_deaf
	var hid := holder.get_instance_id() if holder != null else 0
	var at := -1
	for i in _reasons.size():
		if _reasons[i]["reason"] == reason and int(_reasons[i]["holder_id"]) == hid:
			at = i
			break
	if on and at < 0:
		push_release(reason, holder)
	elif not on and at >= 0:
		_reasons.remove_at(at)
		_apply()


func has_reason(reason: StringName) -> bool:
	for r: Dictionary in _reasons:
		if r["reason"] == reason:
			return true
	return false


func reasons() -> Array[StringName]:
	var out: Array[StringName] = []
	for r: Dictionary in _reasons:
		if not out.has(r["reason"]):
			out.append(r["reason"])
	return out


## Esc in a scene with no pause menu: the player frees the cursor; the next click takes it back.
func user_release() -> void:
	if not _reasons.is_empty() or not gameplay_wants_capture:
		return
	_needs_click = true
	_apply()


func desired_mode() -> int:
	if not _window_focused or _needs_click or not _reasons.is_empty() or not gameplay_wants_capture:
		return Input.MOUSE_MODE_VISIBLE
	return Input.MOUSE_MODE_CAPTURED


func is_capture_wanted() -> bool:
	return desired_mode() == Input.MOUSE_MODE_CAPTURED


## True from the click that recaptured the cursor until every mouse button is released.
func swallowing_buttons() -> bool:
	return _swallow_buttons


func is_waiting_for_click() -> bool:
	return _needs_click and _reasons.is_empty() and gameplay_wants_capture


func _can_write_os() -> bool:
	return writes_os_cursor and os_writes_enabled and DisplayServer.get_name() != "headless"


func _apply() -> void:
	var mode := desired_mode()
	# The ONLY write to the OS cursor mode in live play.
	if _can_write_os() and Input.mouse_mode != mode:
		Input.mouse_mode = mode as Input.MouseMode
	if mode != _last_mode:
		_last_mode = mode
		mode_changed.emit(slot, mode)


func _process(_dt: float) -> void:
	set_reason(A_PAGE, self, page_up() != null)


## The page of this slot that stands on the screen, or null.
func page_up() -> Control:
	if not is_inside_tree():
		return null
	for n: Node in get_tree().get_nodes_in_group(PAGES):
		if n is Control and (n as Control).is_visible_in_tree() and not n.is_queued_for_deletion() and _slot_of(n) == slot:
			return n as Control
	return null


## Whose page it is: the nearest above it that says whose HUD it is on. Nobody says so: the first player's.
static func _slot_of(n: Node) -> int:
	while n != null:
		for k: StringName in [&"player_slot", &"local_slot"]:
			var s: Variant = n.get(k)
			if s is int:
				return s
		n = n.get_parent()
	return 0


func _on_holder_exiting(holder_id: int) -> void:
	_drop_holder(holder_id)


func _drop_holder(holder_id: int) -> void:
	var kept: Array[Dictionary] = []
	for r: Dictionary in _reasons:
		if int(r["holder_id"]) != holder_id:
			kept.append(r)
	if kept.size() != _reasons.size():
		_reasons = kept
		_apply()


func _ready() -> void:
	_pending.erase("%d:%d" % [get_tree().get_instance_id(), slot])
	_apply()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_window_focused = false
		_apply()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_window_focused = true
		# Do not grab the cursor the moment focus returns: wait for a click inside the window (3.3).
		if _reasons.is_empty() and gameplay_wants_capture and _last_mode != Input.MOUSE_MODE_CAPTURED:
			_needs_click = true
		_apply()


## Test hook: the same path as a real focus change.
func simulate_focus(focused: bool) -> void:
	_notification(NOTIFICATION_APPLICATION_FOCUS_IN if focused else NOTIFICATION_APPLICATION_FOCUS_OUT)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and is_waiting_for_click() and _window_focused:
			_needs_click = false
			_swallow_buttons = true
			_apply()
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()
		elif not mb.pressed and _swallow_buttons and mb.button_mask == 0:
			_swallow_buttons = false
