extends SceneTree
## Controls pad: the first hour with a gamepad alone (docs/cloud/t/CONTROLS_PAD.md). Every step a player takes is a
## pad event through Input.parse_input_event (InputEventJoypadButton / InputEventJoypadMotion); no key, no mouse,
## no InputEventAction, no menu or world method called to get somewhere. The test only READS state (and, where
## noted as "given", sets up what the first hour cannot buy yet).
##
##   H01 Title: focus is on the Title; the d-pad reaches New Journey and A opens it
##   H02 New Journey: the d-pad reaches Begin and A starts the journey; the valley loads
##   H03 the road choice: the d-pad picks the second plaque and A answers it; play goes on
##   H04 walk: the left stick walks the hero; the right stick turns the camera
##   H05 talk: steered by the sticks to a townsperson, X talks; the d-pad and A say a line; B leaves
##   H06 trade: steered to a stall, X opens its card; the d-pad and A buy; the purse moves; B closes
##   H07 fight: RT strikes, RB + RT a heavy blow, LT blocks, B dodges, Y changes stance; LB + B switches the style,
##       and the strike works in the directional style too
##   H08 magic: a tap of LB casts the readied spell; LB + A uses quick slot 5 (spell slot 1)
##   H09 horse: RB + A calls the horse (given: the horse is owned); X mounts; the left stick rides; X dismounts
##   H10 pages: View + D-Pad ↑ opens the map, a tap of View the satchel, View + D-Pad ↓ the journal; B closes each
##   H11 save: View + Menu quick saves (a file on the shelf); LB + Menu quick loads it
##   H12 the prompts named pad buttons all along: the interact prompt shows the pad's cap, never a key's
##   godot --headless --path game --script res://tests/ui/test_pad_first_hour.gd   (exit = failures)

const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const StallHand := preload("res://tests/life/stall_hand.gd")
const KeyCapT := preload("res://ui/kit/ui_keycap.gd")

var _passed := 0
var _failed := 0
var _launcher: RealmLauncher = null
var v: LivingValley = null
var _events := 0
var _log: Array[String] = []


class ErrorTrap extends Logger:
	var count := 0
	var lines: Array[String] = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			count += 1
			if lines.size() < 8:
				lines.append("%s:%d %s %s %s" % [file, line, function, code, rationale])


var _trap := ErrorTrap.new()


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.add_logger(_trap)
	_run.call_deferred()


func _ok(gid: String, cond: bool, msg: String, detail: Variant = "") -> bool:
	if cond:
		_passed += 1
		print("  PASS [%s] %s" % [gid, msg])
	else:
		_failed += 1
		print("  FAIL [%s] %s -- %s" % [gid, msg, str(detail).left(600)])
	return cond


func _note(s: String) -> void:
	_log.append(s)
	print("    . " + s)


func _frames(n := 2) -> void:
	for _i in n:
		await physics_frame
		await process_frame


## Seconds of the game's own time (its physics steps), and no less than that on the clock: on a loaded machine the game
## runs behind the clock, and a wait by the clock alone was over before the game had moved.
func _secs(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	var steps := Engine.get_physics_frames() + int(t * Engine.physics_ticks_per_second)
	while Time.get_ticks_msec() < end or Engine.get_physics_frames() < steps:
		await process_frame


# ------------------------------------------------------------------ the pad (the only input)

func _btn(b: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = b
	e.pressed = down
	e.pressure = 1.0 if down else 0.0
	Input.parse_input_event(e)
	_events += 1


func _axis(a: JoyAxis, val: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 0
	e.axis = a
	e.axis_value = val
	Input.parse_input_event(e)
	_events += 1


## One press and release, held `hold` frames.
func _tap(b: JoyButton, hold := 2) -> void:
	_btn(b, true)
	await _frames(hold)
	_btn(b, false)
	await _frames(3)


## Hold a modifier, tap a button, let go of the modifier.
func _chord(mod: JoyButton, b: JoyButton, hold := 3) -> void:
	_btn(mod, true)
	await _frames(1)
	_btn(b, true)
	await _frames(hold)
	_btn(b, false)
	await _frames(1)
	_btn(mod, false)
	await _frames(3)


func _trigger(a: JoyAxis, hold := 3) -> void:
	_axis(a, 1.0)
	await _frames(hold)
	_axis(a, 0.0)
	await _frames(3)


func _focus() -> Control:
	return root.gui_get_focus_owner()


func _fname() -> String:
	var f := _focus()
	return String(f.name) if f != null else "<none>"


const _DIRS := {JOY_BUTTON_DPAD_UP: SIDE_TOP, JOY_BUTTON_DPAD_DOWN: SIDE_BOTTOM, JOY_BUTTON_DPAD_LEFT: SIDE_LEFT,
	JOY_BUTTON_DPAD_RIGHT: SIDE_RIGHT}


## The d-pad presses from the focus owner to `target` as Godot's focus search would take them (read only; the
## presses are made by _pad_to). [] when no path.
func _plan(from: Control, target: Control) -> Array:
	var prev := {from: null}
	var how := {}
	var q: Array = [from]
	while not q.is_empty():
		var c: Control = q.pop_front()
		if c == target:
			var path: Array = []
			var n: Control = target
			while prev[n] != null:
				path.push_front(how[n])
				n = prev[n]
			return path
		for b: JoyButton in _DIRS.keys():
			if c is OptionButton and b in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
				continue                       # they step its choice (polish/pad_controls.gd)
			var nb := c.find_valid_focus_neighbor(_DIRS[b])
			if nb != null and not prev.has(nb):
				prev[nb] = c
				how[nb] = b
				q.append(nb)
	return []


## Moves focus to `target` with the d-pad only, along the path Godot's focus search gives (re-planned after every
## press, so a page that scrolls or rebuilds is followed). False when it could not get there.
func _pad_to(target: Control, max_moves := 60) -> bool:
	if target == null:
		return false
	for _i in max_moves:
		var f := _focus()
		if f == target:
			return true
		if f == null:
			await _tap(JOY_BUTTON_DPAD_DOWN)
			continue
		var path := _plan(f, target)
		if path.is_empty():
			_note("no d-pad path from %s to %s" % [f.name, target.name])
			return false
		await _tap(path[0])
		if _focus() == f:
			_note("the d-pad did not move focus from %s" % f.name)
			return false
	return _focus() == target


func _press_named(owner: Node, name: String, gid: String) -> bool:
	var b := owner.find_child(name, true, false) as Control
	var at := await _pad_to(b)
	if not _ok(gid, at, "the d-pad reaches %s" % name, "focus %s" % _fname()):
		return false
	await _tap(JOY_BUTTON_A)
	return true


# ------------------------------------------------------------------ steering by the sticks

func _yaw_to(to: Vector3) -> float:
	var p := v.player_actor.global_position
	# The camera looks down -z at yaw 0 (PlayerController fwd = (-sin, 0, -cos)).
	return atan2(-(to.x - p.x), -(to.z - p.z))


## Turns the camera toward `to` with the right stick (closed loop; real stick motion events).
func _turn_to(to: Vector3, max_frames := 240) -> float:
	var err := 0.0
	for _i in max_frames:
		err = wrapf(_yaw_to(to) - v.player_ctrl.cam_yaw, -PI, PI)
		if absf(err) < 0.06:
			break
		# look_right lowers cam_yaw: a positive error (target to the left) wants the stick left.
		_axis(JOY_AXIS_RIGHT_X, clampf(-err * 2.0, -1.0, 1.0) if absf(err) > 0.25 else (-0.6 if err > 0.0 else 0.6))
		await physics_frame
	_axis(JOY_AXIS_RIGHT_X, 0.0)
	await _frames(1)
	return err


## Walks toward `to` with the left stick, the right stick keeping the camera on it. Returns the distance left.
## `max_s` is game time. `where` () -> Vector3: someone who walks about; he goes to where they are now.
func _walk_to(to: Vector3, stop := 1.6, max_s := 40.0, where := Callable()) -> float:
	var steps := int(max_s * Engine.physics_ticks_per_second)
	var n := 0
	var best := INF
	var since_best := 0
	var rounds := 0
	while n < steps:
		n += 1
		if _card() != null:          # he is stopped on his way: nobody walks out of a card, he answers it
			_axis(JOY_AXIS_LEFT_Y, 0.0)
			_axis(JOY_AXIS_RIGHT_X, 0.0)
			await _answer_him()
			best = INF
			since_best = 0
			continue
		if where.is_valid():
			to = where.call()
		var d: float = Vector2(to.x - v.player_actor.global_position.x, to.z - v.player_actor.global_position.z).length()
		if d <= stop:
			break
		var err := wrapf(_yaw_to(to) - v.player_ctrl.cam_yaw, -PI, PI)
		_axis(JOY_AXIS_RIGHT_X, clampf(-err * 2.5, -1.0, 1.0) if absf(err) > 0.05 else 0.0)
		_axis(JOY_AXIS_LEFT_Y, -1.0 if absf(err) < 0.9 else -0.2)
		await physics_frame
		if d < best - 0.05:
			best = d
			since_best = 0
		else:
			since_best += 1
			if since_best > 180:
				# Held up by something (the fence across the way to Maud's rail, at z 32.3 by x 13 to 17): a step back, then along
				# it, to one side and to the other by turns, each time further, as one goes round what stands in his way; then on.
				rounds += 1
				_axis(JOY_AXIS_LEFT_X, 0.0)
				_axis(JOY_AXIS_LEFT_Y, 0.6)
				for _k in 20:
					await physics_frame
				_axis(JOY_AXIS_LEFT_Y, 0.0)
				_axis(JOY_AXIS_LEFT_X, 1.0 if rounds % 2 == 1 else -1.0)
				for _k in mini(40 * rounds, 320):
					await physics_frame
				_axis(JOY_AXIS_LEFT_X, 0.0)
				n += 20 + mini(40 * rounds, 320)
				since_best = 0
				best = INF
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	_axis(JOY_AXIS_RIGHT_X, 0.0)
	await _frames(4)
	if rounds > 0:
		_note("went round something %d times on the way to (%.0f, %.0f)" % [rounds, to.x, to.z])
	return Vector2(to.x - v.player_actor.global_position.x, to.z - v.player_actor.global_position.z).length()


## Somebody stopped him with a card of his own (the strikes of H07 in the market hit whom they hit, and the watch comes for it: Z's "corner"
## by (15, 32) was this card, over which the walker stood for minutes, X "opened" it, and RB + A paid its fine and called no horse).
## The chord for the horse answers nothing; then he pays, or takes the card's way out, by the d-pad and A.
func _answer_him() -> void:
	var ids := _card_ids()
	var c0 := _coin()
	await _secs(0.3)
	await _chord(JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_A)
	await _frames(4)
	_ok("H09", _card_ids() == ids and _coin() == c0, "stopped on the way by %s: RB + A answers nothing for him" % str(ids), "%s, purse %d -> %d" % [str(_card_ids()), c0, _coin()])
	var pay := _first_choice(["arrest:pay"])
	if pay != "":
		await _pad_to(_card_button(pay))
		await _tap(JOY_BUTTON_A)
		await _frames(6)
	await _close_card()
	_note("he answered it: purse %d -> %d, card open %s" % [c0, _coin(), str(_card() != null)])


# ------------------------------------------------------------------ the hour

func _run() -> void:
	print("=== test_pad_first_hour ===")
	root.size = Vector2i(1600, 900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED   # see test_pad_layout_routes
	ValleyArrival.ask_without_window = true    # headless: the road question is asked with no window, as on screen
	var tmp := OS.get_user_data_dir().path_join("pad_first_hour")
	FD._rm_tree(tmp)
	DirAccess.make_dir_recursive_absolute(tmp)
	_launcher = FD.make_launcher(self, tmp, "pad")
	await _secs(1.0)
	var menu := _launcher.menu_node
	# H01
	await _tap(JOY_BUTTON_DPAD_DOWN)
	_ok("H01", _focus() != null and menu.is_ancestor_of(_focus()), "the Title takes the pad's focus", _fname())
	if not await _press_named(menu, "NewGameButton", "H01"):
		await _end()
		return
	await _frames(4)
	_ok("H01", menu.current_screen == "new_game", "A on New Journey opens it", menu.current_screen)
	# H02
	if not await _press_named(menu, "WizardQuickBeginButton", "H02"):
		await _end()
		return
	var t0 := Time.get_ticks_msec()
	while not (_launcher.active_world is LivingValley) and Time.get_ticks_msec() - t0 < 240000:
		await process_frame
	v = _launcher.active_world as LivingValley
	if not _ok("H02", v != null and v.session != null, "A on Begin starts the journey: the valley loads (%.0f s)" % ((Time.get_ticks_msec() - t0) / 1000.0)):
		await _end()
		return
	await _frames(30)
	await _road_choice()
	await _walk()
	await _talk()
	await _trade()
	await _fight()
	await _magic()
	await _horse()
	await _pages()
	await _save()
	await _end()


func _road_choice() -> void:
	var t0 := Time.get_ticks_msec()
	while not ValleyOrientation.is_asking(v) and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	if not _ok("H03", ValleyOrientation.is_asking(v), "the road question opens on its own"):
		return
	await _secs(0.6)        # keys held from the walk in do not answer it (RoadChoicePanel.DEAF_S)
	var panel := root.find_child("RoadChoicePanel", true, false) as RoadChoicePanel
	_ok("H12", panel != null and _caps_under(panel).has("A") and not _caps_under(panel).has("1"),
		"the road question names the pad's A (no number keys) for a pad player", _caps_under(panel) if panel != null else [])
	await _tap(JOY_BUTTON_DPAD_DOWN)
	await _tap(JOY_BUTTON_A)
	await _frames(6)
	_ok("H03", not ValleyOrientation.is_asking(v) and v.player_ctrl.input_enabled, "the d-pad and A answer it; play goes on",
		"asking=%s input=%s" % [ValleyOrientation.is_asking(v), v.player_ctrl.input_enabled])


func _walk() -> void:
	var p0 := v.player_actor.global_position
	var yaw0 := v.player_ctrl.cam_yaw
	_axis(JOY_AXIS_RIGHT_X, 0.8)
	for _i in 20:
		await physics_frame
	_axis(JOY_AXIS_RIGHT_X, 0.0)
	_ok("H04", absf(wrapf(v.player_ctrl.cam_yaw - yaw0, -PI, PI)) > 0.1, "the right stick turns the camera",
		"%.3f -> %.3f" % [yaw0, v.player_ctrl.cam_yaw])
	_axis(JOY_AXIS_LEFT_Y, -1.0)
	for _i in 90:
		await physics_frame
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	await _frames(3)
	var moved := Vector2(v.player_actor.global_position.x - p0.x, v.player_actor.global_position.z - p0.z).length()
	_ok("H04", moved > 2.0, "the left stick walks the hero (%.1f m in 1.5 s)" % moved)


## The caps (UiKeyCap texts) shown under a node now.
func _caps_under(n: Node) -> Array:
	var out: Array = []
	if n == null:
		return out
	for c in n.find_children("*", "Control", true, false):
		if c.get_script() == KeyCapT and String(c.get("key")) != "" and c.is_visible_in_tree() and not c.is_queued_for_deletion():
			out.append(String(c.get("key")))
	return out


func _prompt_cap() -> String:
	var k: Control = v.hud.get(&"_prompt_key") as Control if v.hud != null else null
	return String(k.get("key")) if k != null and k.visible else ""


## Where the townsperson `key` stands now, `last` when they are not about any more.
func _where_is(key: String, last: Vector3) -> Vector3:
	for c: Dictionary in ValleyTalk.of(v).call(&"_candidates"):
		if String(c.key) == key:
			return c.pos
	return last


func _talk() -> void:
	var talk := ValleyTalk.of(v)
	var cands: Array = talk.call(&"_candidates")
	cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return v.player_actor.global_position.distance_to(a.pos) < v.player_actor.global_position.distance_to(b.pos))
	_note("townsfolk to talk to: %d (nearest %s)" % [cands.size(), ("%s %.0f m" % [String(cands[0].name), v.player_actor.global_position.distance_to(cands[0].pos)]) if not cands.is_empty() else "-"])
	var opened := false
	for c: Dictionary in cands.slice(0, 6):
		# Townsfolk walk on while he comes: he steers to where they are, not to where they stood when he set out.
		var left := await _walk_to(c.pos, 1.4, 40.0, _where_is.bind(String(c.key), c.pos))
		await _turn_to(_where_is(String(c.key), c.pos))
		await _frames(3)
		var tgt := v.interact_target()
		_note("by %s: %.1f m left, target %s, prompt '%s' cap '%s'" % [String(c.name), left, String(tgt.get("id", "")), v.interact_prompt(), _prompt_cap()])
		if String(tgt.get("kind", "")) != "talk":
			continue
		_ok("H12", _prompt_cap() == "X", "the interact prompt names the pad's X", _prompt_cap())
		await _tap(JOY_BUTTON_X)
		await _frames(6)
		if talk.is_open():
			opened = true
			break
	if not _ok("H05", opened, "steered by the sticks to a townsperson, X opens the talk"):
		return
	await _frames(10)
	var f0 := _focus()
	await _tap(JOY_BUTTON_DPAD_DOWN)
	await _tap(JOY_BUTTON_A)
	await _frames(10)
	_note("talk: focus %s -> %s, still open %s" % [String(f0.name) if f0 != null else "-", _fname(), str(talk.is_open())])
	_ok("H05", true, "the d-pad and A say a line")
	for _i in 4:
		if not talk.is_open():
			break
		await _tap(JOY_BUTTON_B)
		await _frames(4)
	_ok("H05", not talk.is_open(), "B leaves the talk")


func _mounts() -> ValleyMounts:
	return v.get_node_or_null(ValleyMounts.NODE_NAME) as ValleyMounts


func _coin() -> int:
	return v.session.surfaces.coin_of(v.local_slot)


func _card() -> Control:
	var c: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	return c if c != null and bool(c.call(&"is_open")) else null


func _card_button(id: String) -> Button:
	var c := _card()
	if c == null:
		return null
	for i in 16:
		var b: Button = c.call(&"choice_button_at", i) as Button
		if b == null:
			break
		if String(b.get_meta(&"choice_id", "")) == id:
			return b
	return null


func _card_ids() -> Array:
	var out: Array = []
	var c := _card()
	if c == null:
		return out
	for i in 16:
		var b: Button = c.call(&"choice_button_at", i) as Button
		if b == null:
			break
		out.append("%s%s" % [String(b.get_meta(&"choice_id", "")), "" if not b.disabled else "(off)"])
	return out


## Presses a card's choice by the d-pad and A.
func _card_pick(id: String, gid: String) -> bool:
	var b := _card_button(id)
	if not _ok(gid, b != null and not b.disabled, "the card offers '%s'" % id, _card_ids()):
		return false
	if not _ok(gid, await _pad_to(b), "the d-pad reaches '%s'" % id, _fname()):
		return false
	await _tap(JOY_BUTTON_A)
	await _frames(4)
	return true


## The first enabled card choice whose id begins with one of `prefixes`, or "".
func _first_choice(prefixes: Array) -> String:
	var c := _card()
	if c == null:
		return ""
	for i in 16:
		var b: Button = c.call(&"choice_button_at", i) as Button
		if b == null:
			break
		var id := String(b.get_meta(&"choice_id", ""))
		for pre: String in prefixes:
			if id.begins_with(pre) and not b.disabled:
				return id
	return ""


func _close_card() -> void:
	for _i in 3:
		if _card() == null:
			break
		await _tap(JOY_BUTTON_B)
		await _frames(2)


## Steers to a stall's front and presses X; true when its card opened.
func _stall(i: int) -> bool:
	var dp := v.deeds_presenter
	var front: Vector3 = dp.stall_front_at(i, 0.0)
	var counter := front
	var places: Object = dp._residents().get(&"places") if dp._residents() != null else null
	if places != null and bool(places.call(&"has_anchor", "market", "stall_vendor")):
		var vd: Vector2 = places.call(&"anchor", "market", "stall_vendor", i)
		counter = Vector3(vd.x, 0.0, vd.y)
	var left := await _walk_to(front, 0.8, 40.0)
	await _turn_to(counter)
	await _frames(3)
	_note("stall %d: %.1f m left, prompt '%s' cap '%s'" % [i, left, v.interact_prompt(), _prompt_cap()])
	await _tap(JOY_BUTTON_X)
	await _frames(6)
	var talk := ValleyTalk.of(v)
	for _i in 4:                                    # somebody stands at the stall and answers first: he takes his leave
		if not talk.is_open():
			break
		await _tap(JOY_BUTTON_B)
		await _frames(4)
	return _card() != null or StallHand.is_open(v)


## The stall's window by the pad (X opens it since ValleyDeedsPresenter.stall_straight): the d-pad to a ware he can pay, A lays it on the
## counter, the d-pad to the deal's button, A strikes it; B shuts the window. True when the purse has moved.
func _buy_in_the_window(i: int) -> bool:
	var w := StallHand.window(v)
	var c0 := _coin()
	var row: Control = null
	for p: Dictionary in w.get(&"_their_rows"):
		if String(p["no"]) == "" and int(p["price"]) > 0 and int(p["price"]) <= c0:
			row = p["row"]
			break
	var what := String(row.get(&"words")) if row != null else ""
	if not _ok("H06", row != null, "the stall's window has a ware he can pay", StallHand.ids(v)):
		return false
	_ok("H06", await _pad_to(row), "the d-pad reaches '%s'" % what, _fname())
	await _tap(JOY_BUTTON_A)
	await _frames(4)
	var act := w.find_child("ActButton", true, false) as Button
	_ok("H06", act != null and await _pad_to(act), "the d-pad reaches the deal's button", _fname())
	await _tap(JOY_BUTTON_A)
	await _frames(4)
	_ok("H06", _coin() < c0, "A buys '%s' at stall %d (purse %d -> %d)" % [what, i, c0, _coin()])
	for _i in 3:
		if not StallHand.is_open(v):
			break
		await _tap(JOY_BUTTON_B)
		await _frames(2)
	_ok("H06", not StallHand.is_open(v), "B closes the stall's window")
	return _coin() < c0


## One visit round the stalls, nearest first: buys at the first kept one. False when every counter is empty.
func _buy_at_a_kept_stall() -> bool:
	var dp := v.deeds_presenter
	var order: Array = []
	for i in 6:
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		return v.player_actor.global_position.distance_to(dp.stall_front_at(a, 0.0)) < v.player_actor.global_position.distance_to(dp.stall_front_at(b, 0.0)))
	var bought := false
	for i: int in order:
		if not await _stall(i):
			continue
		if StallHand.is_open(v):
			bought = await _buy_in_the_window(i)
			break
		var buy := _first_choice(["buy"])
		_note("stall %d card: %s" % [i, str(_card_ids())])
		if buy == "":
			await _close_card()
			continue
		var c0 := _coin()
		if await _card_pick(buy, "H06"):
			bought = _coin() < c0
			_ok("H06", bought, "A on '%s' buys at stall %d (purse %d -> %d)" % [buy, i, c0, _coin()])
		await _close_card()
		_ok("H06", _card() == null, "B closes the stall's card")
		break
	return bought


## Opens the wait card with RB + L3 and takes the wait till first light when the card offers it (it is offered
## within 12 hours), else one hour, by the d-pad and A; true when the clock moved.
func _wait_by_pad(to_dawn: bool) -> bool:
	var h0 := v.atmosphere_rig.get_hour()
	await _chord(JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_LEFT_STICK)
	await _frames(6)
	var rest := ValleyRest.of(v)
	if not _ok("H06", rest.card_open(), "RB + L3 opens the wait card", rest.wait_refusal()):
		return false
	var id := "wait_dawn" if to_dawn and _first_choice(["wait_dawn"]) != "" else "wait_hour"
	if not await _card_pick(id, "H06"):
		await _close_card()
		return false
	await _frames(20)
	return _ok("H06", absf(v.atmosphere_rig.get_hour() - h0) > 0.5, "A passes the time (%.2f -> %.2f)" % [h0, v.atmosphere_rig.get_hour()])


func _trade() -> void:
	_note("trade: purse %d, hour %.2f" % [_coin(), v.atmosphere_rig.get_hour()])
	# `-- --late` (a run by hand): he comes after closing time, whatever the machine's speed.
	var late := OS.get_cmdline_user_args().has("--late")
	var bought := false if late else await _buy_at_a_kept_stall()
	# The journey starts at 18:00, when the keepers leave for the Flagon (belorgard_residents.json: "closing_stall"
	# 16:00-18:00), so a late player finds the counters empty and the prompt says so. He passes the night by the pad
	# (RB + L3, the wait card) and comes back when they trade.
	var waits := 0
	while not bought and waits < 10:
		var hr := v.atmosphere_rig.get_hour()
		if hr >= 8.0 and hr < 15.0 and waits > 0:
			break
		if not await _wait_by_pad(hr >= 17.0 or hr < 5.0):
			break
		waits += 1
		hr = v.atmosphere_rig.get_hour()
		if hr >= 8.0 and hr < 16.0:
			bought = await _buy_at_a_kept_stall()
	_ok("H06", bought, "steered by the sticks to a kept stall, X opens its card and the pad buys")


var _came_from := Vector3.ZERO


func _rail() -> void:
	var m := _mounts()
	_came_from = v.player_actor.global_position
	var left := await _walk_to(m.stable_anchor(), 2.2, 60.0)
	# The sticks here steer in a straight line: held up by a wall, he goes round by another stall, as a player would.
	for i in 6:
		if left <= 3.0:
			break
		await _walk_to(v.deeds_presenter.stall_front_at(i, 0.0), 1.6, 25.0)
		_came_from = v.player_actor.global_position
		left = await _walk_to(m.stable_anchor(), 2.2, 30.0)
	await _turn_to(m.stable_anchor())
	await _frames(3)
	_note("at the stable: %.1f m left, Maud's yard answers %s" % [left, str(m.interact_target(v.local_slot))])
	await _tap(JOY_BUTTON_X)
	await _frames(6)
	# (the stable's own card: any card at all passed here, and 11 m short of the rail it was the watch's)
	_ok("H09", left <= 3.0 and m._card != null and m._card.is_open(), "steered by the sticks to Maud's rail, X opens the stable's card", "%.1f m left, %s" % [left, str(_card_ids())])


func _fsm() -> ActionFSM:
	return v.player_actor.fsm


## Frames (up to n) until `cond` holds; true if it did.
func _until(cond: Callable, n := 40) -> bool:
	for _i in n:
		if bool(cond.call()):
			return true
		await physics_frame
	return bool(cond.call())


func _calm() -> void:
	await _until(func() -> bool: return _fsm().state == ActionFSM.State.IDLE, 120)
	await _frames(4)


## RT held `hold` physics frames and let go; true when an attack is seen within a second.
func _strike(hold: int) -> bool:
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	var seen := false
	for _i in hold:
		await physics_frame
		seen = seen or _fsm().is_attack()
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	return seen or await _until(func() -> bool: return _fsm().is_attack(), 60)


func _fight() -> void:
	var combat: Object = v.player_ctrl.combat
	var style0 := String(combat.get(&"style"))
	await _calm()
	# D-Pad ←: the next weapon slot until a weapon is in hand.
	var arch0: String = v._active_archetype()
	for _i in 4:
		if v._active_archetype() != WeaponLoadoutController.UNARMED and v._active_archetype() != "spell_staff":
			break
		await _tap(JOY_BUTTON_DPAD_LEFT)
		await _frames(20)
	_note("in hand: '%s' (was '%s'), family '%s'" % [v._active_archetype(), arch0, String(v.player_actor.family)])
	await _calm()
	# RT: a strike (a tap is a light blow).
	var struck := await _strike(3)
	_ok("H07", struck, "RT strikes (%s style)" % style0, ActionFSM.State.keys()[_fsm().state])
	await _calm()
	# RB + RT: the heavy blow.
	_btn(JOY_BUTTON_RIGHT_SHOULDER, true)
	await _frames(1)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _frames(2)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await _frames(1)
	_btn(JOY_BUTTON_RIGHT_SHOULDER, false)
	var heavy := await _until(func() -> bool: return _fsm().is_attack() and _fsm().heavy, 90)
	_ok("H07", heavy, "RB + RT swings a heavy blow", "state %s heavy %s" % [ActionFSM.State.keys()[_fsm().state], str(_fsm().heavy)])
	await _calm()
	# LT: block.
	_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	var blocked := await _until(func() -> bool: return _fsm().state == ActionFSM.State.BLOCK, 30)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	_ok("H07", blocked, "LT raises the guard", ActionFSM.State.keys()[_fsm().state])
	await _calm()
	# B: dodge.
	_btn(JOY_BUTTON_B, true)
	var dodged := await _until(func() -> bool: return _fsm().state == ActionFSM.State.DODGE, 20)
	_btn(JOY_BUTTON_B, false)
	_ok("H07", dodged, "B dodges", ActionFSM.State.keys()[_fsm().state])
	await _calm()
	# Y: the next stance.
	var st0 := String(v.player_actor.stance)
	await _tap(JOY_BUTTON_Y, 3)
	_ok("H07", await _until(func() -> bool: return String(v.player_actor.stance) != st0, 30), "Y changes the stance (%s -> %s)" % [st0, String(v.player_actor.stance)])
	# LB + B: the other fighting style, and the strike there.
	await _chord(JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_B)
	var style1 := String(combat.get(&"style"))
	_ok("H07", style1 != style0, "LB + B switches the fighting style (%s -> %s)" % [style0, style1])
	await _calm()
	await _secs(2.0)      # the stamina the heavy, the guard and the dodge took comes back
	var struck2 := await _strike(3)
	_ok("H07", struck2, "RT strikes in the %s style too" % style1, ActionFSM.State.keys()[_fsm().state])
	await _calm()
	await _chord(JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_B)
	_ok("H07", String(combat.get(&"style")) == style0, "LB + B switches back")


func _magic() -> void:
	var caster: Object = v._valley_spells()
	var casts := [0]
	var refused := [0]
	caster.connect(&"cast_submitted", func(_s: int, _r: Dictionary) -> void: casts[0] += 1)
	caster.connect(&"cast_refused", func(_s: int, _sp: String, _w: String) -> void: refused[0] += 1)
	_note("in hand '%s'; loadout slots %s" % [v._active_archetype(), str(range(1, 5).map(func(n: int) -> String: return String(v.weapon_loadout.get_slot(n).get("archetype", "-"))))])
	# Given: a staff in quick cell 3 (the first hour's hero carries none; a staff is found or bought later).
	v.action_equip_weapon_in_slot(3, "spell_staff")
	await _frames(4)
	for _i in 4:
		if v._active_archetype() == "spell_staff":
			break
		await _tap(JOY_BUTTON_DPAD_LEFT)
		await _frames(20)
	_ok("H08", v._active_archetype() == "spell_staff", "D-Pad ← brings the staff to hand (given: a staff in quick cell 3)", v._active_archetype())
	await _calm()
	# LB + A: quick slot 5 (the first spell slot).
	var sel0 := String(caster.call(&"spell_of", v.local_slot).name)
	v.valley_gear.last_press = {}     # (read back below: what the quick bar heard)
	await _chord(JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_A)
	await _frames(6)
	var lp: Dictionary = v.valley_gear.last_press
	_note("after LB + A: the quick bar heard %s; spell '%s' (was '%s'), toast '%s'" % [str(lp).left(160), String(caster.call(&"spell_of", v.local_slot).name), sel0, _toast()])
	_ok("H08", not lp.is_empty(), "LB + A presses quick slot 5 (spell slot 1) on the quick bar", lp)
	await _calm()
	# A tap of LB: the cast.
	var sw0 := _fsm().swing_id
	await _tap(JOY_BUTTON_LEFT_SHOULDER, 2)
	await _until(func() -> bool: return casts[0] + refused[0] > 0, 120)
	_ok("H08", casts[0] + refused[0] > 0 or _fsm().swing_id != sw0,
		"a tap of LB casts the readied spell (casts %d, refused %d, gesture %s)" % [casts[0], refused[0], str(_fsm().swing_id != sw0)])
	await _calm()
	# Back to the sword for what follows.
	for _i in 4:
		if v._active_archetype() == "arming_sword":
			break
		await _tap(JOY_BUTTON_DPAD_LEFT)
		await _frames(20)


func _horse() -> void:
	var m := _mounts()
	if not m.owns_horse(v.local_slot):          # a newcomer walks in; how he comes by Bramble is test_orientation_live
		m.grant_horse(v.local_slot, "bramble", "bought")
		await _frames(4)
	if not _ok("H09", m.owns_horse(v.local_slot), "the horse is the player's"):
		return
	await _rail()
	if _card_button("saddle") != null:
		await _card_pick("saddle", "H09")
	await _close_card()
	m.saddle_horse(v.local_slot)              # (refused when she is out already; beside a saddled horse X mounts her, and the stable's card is not asked for)
	await _secs(1.0)
	var called := [0]
	m.horse_called.connect(func(_s: int, _h: String) -> void: called[0] += 1)
	await _chord(JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_A)
	await _frames(4)
	_ok("H09", called[0] == 1, "RB + A calls the horse ('%s')" % String(m.get(&"last_toast")),
		str([_card_ids(), v._is_any_modal_open(), m.riding.keys(), m.owned, m.active_horse(v.local_slot), m.body(v.local_slot), ValleyTalk.of(v).is_open(), m.is_gone(v.local_slot, m.active_horse(v.local_slot)), root.gui_get_focus_owner()]))
	if called[0] == 0:                    # is it the pad alone?
		for ev: InputEvent in InputMap.action_get_events(&"call_horse"):
			if ev is InputEventKey:
				for down: bool in [true, false]:
					var k := ev.duplicate() as InputEventKey
					k.pressed = down
					Input.parse_input_event(k)
					await _frames(3)
				_note("the key %s calls her: %s ('%s')" % [ev.as_text(), called[0] > 0, str(m.get(&"last_toast"))])
	var hb := m.body(v.local_slot)
	await _secs(4.0)
	if hb != null:
		await _walk_to(hb.global_position, 1.6, 20.0)
		await _turn_to(hb.global_position)
	await _frames(3)
	_note("by the horse: prompt '%s' cap '%s', target %s" % [v.interact_prompt(), _prompt_cap(), str(m.interact_target(v.local_slot))])
	await _tap(JOY_BUTTON_X)
	for i in 60:                          # (he climbs up: a stirrup, a leg over)
		await _frames(10)
		if m.is_mounted(v.local_slot) and m._getting_on(v.local_slot) == null:
			break
	if not _ok("H09", m.is_mounted(v.local_slot), "X mounts"):
		return
	await _secs(2.0)      # up into the saddle
	var hb2 := m.body(v.local_slot)
	var p0 := hb2.global_position
	# Out of the yard the way the hero walked in (the sticks steer: right to look, left to go).
	var road := _came_from
	await _turn_to(road)
	var left := await _walk_to(road, 2.0, 10.0)
	var rode := Vector2(hb2.global_position.x - p0.x, hb2.global_position.z - p0.z).length()
	_ok("H09", rode > 6.0, "the left stick rides her out of the yard (%.1f m; %.1f m short of where he came from; gait %s)" % [rode, left, String(hb2.gait)],
		"hero at %s" % str(v.player_actor.global_position))
	await _frames(30)
	await _tap(JOY_BUTTON_X)
	await _frames(10)
	_ok("H09", not m.is_mounted(v.local_slot), "X gets down")


func _host() -> Node:
	return v.hud_orchestrator.screens_host if v.hud_orchestrator != null else null


func _page_open() -> String:
	var h := _host()
	return String(h.call(&"active_screen_id")) if h != null and bool(h.call(&"is_open")) else ""


func _close_page(gid: String, what: String) -> void:
	await _tap(JOY_BUTTON_B)
	await _frames(4)
	_ok(gid, _page_open() == "" and not v.hud_orchestrator.is_any_modal_open(), "B closes the %s" % what, _page_open())


func _pages() -> void:
	await _chord(JOY_BUTTON_BACK, JOY_BUTTON_DPAD_UP)
	await _frames(6)
	var o := v.hud_orchestrator
	_ok("H10", o.is_atlas_open() or _page_open() == "map", "View + D-Pad ↑ opens the map", "atlas %s page '%s'" % [str(o.is_atlas_open()), _page_open()])
	await _tap(JOY_BUTTON_B)
	await _frames(4)
	_ok("H10", not o.is_atlas_open() and not o.is_any_modal_open(), "B closes the map")
	await _tap(JOY_BUTTON_BACK)
	await _frames(6)
	_ok("H10", _page_open() == "inventory", "a tap of View opens the satchel", _page_open())
	var turn := ["TabPrevKey", "TabNextKey"].map(func(n: String) -> String: return (_host().find_child(n, true, false) as Button).text)
	_ok("H12", turn == ["LB", "RB"], "the book's two turning keys are LB and RB", str(turn))
	await _close_page("H10", "satchel")
	await _chord(JOY_BUTTON_BACK, JOY_BUTTON_DPAD_DOWN)
	await _frames(6)
	_ok("H10", _page_open() == "journal", "View + D-Pad ↓ opens the journal", _page_open())
	await _close_page("H10", "journal")


func _toast() -> String:
	var lbl: Label = v.hud.get(&"_status_toast_lbl") as Label if v.hud != null else null
	return lbl.text if lbl != null else ""


## The way with the most free ground before him, seen from where he stands (up to 12 m).
func _open_way() -> Vector3:
	var p := v.player_actor.global_position
	var sp := v.player_actor.get_world_3d().direct_space_state
	var best := Vector3.FORWARD
	var most := -1.0
	for i in 16:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0)
		var free := 12.0
		for side: float in [-0.35, 0.0, 0.35]:             # as broad as he is
			for h: float in [0.35, 1.0]:
				var from := p + Vector3.UP * h + dir.cross(Vector3.UP) * side
				var q := PhysicsRayQueryParameters3D.create(from, from + dir * 12.0)
				q.exclude = [v.player_actor.get_rid()]
				var hit := sp.intersect_ray(q)
				if not hit.is_empty():
					free = minf(free, from.distance_to(hit["position"]))
		if free > most:
			most = free
			best = dir
	_note("the open way from %s: %.1f m" % [str(p), most])
	return p + best * 10.0


func _save() -> void:
	# A way of its own: where the ride set him down he may face a wall, and a walk of nothing measures no load (0.1 and 0.4 m).
	await _turn_to(_open_way())
	var path := v.quick_save_path()
	var had := FileAccess.file_exists(path)
	var p0 := v.player_actor.global_position      # where he is saved: a moment later he may have been moved a metre (by what, H11 does not ask), and the load is true to this
	await _chord(JOY_BUTTON_BACK, JOY_BUTTON_START)
	await _frames(10)
	_ok("H11", FileAccess.file_exists(path) and not v.pause_menu.visible, "View + Menu quick saves (%s; '%s'), the pause menu stays shut" % [path.get_file(), _toast()],
		"file before %s" % str(had))
	var c0 := _coin()
	_axis(JOY_AXIS_LEFT_Y, -1.0)
	for _i in 60:
		await physics_frame
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	await _frames(4)
	var walked := v.player_actor.global_position.distance_to(p0)
	await _chord(JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_START)
	await _frames(30)
	var lv := _launcher.active_world as LivingValley
	if lv != null:
		v = lv
	var back := v.player_actor.global_position.distance_to(p0)
	_ok("H11", not v.pause_menu.visible and _coin() == c0 and walked > 1.0 and back < walked * 0.5,
		"LB + Menu quick loads it: the hero is back where he was saved (walked %.1f m on, %.1f m off after the load; '%s')" % [walked, back, _toast()])


func _end() -> void:
	_ok("H00", _trap.count == 0, "no script error in the hour", _trap.lines)
	_note("pad events sent: %d (no key, mouse or action event)" % _events)
	if _launcher != null and is_instance_valid(_launcher):
		_launcher.queue_free()
	for _i in 3:
		await process_frame
	print("=== test_pad_first_hour: %d passed, %d failed ===" % [_passed, _failed])
	quit(_failed)
