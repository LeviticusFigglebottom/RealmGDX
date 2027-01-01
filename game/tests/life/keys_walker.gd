extends "res://tests/stories/story_play_lib.gd"
## Cloud T: a player's hands that own nothing but keys and a mouse, and eyes that read what stands on the screen. Not a test: preload it
## (test_seven_lives_by_keys.gd). It takes the eyes and the error trap of MQ's story_play_lib.gd; every hand of that one that sets the camera,
## emits a button's signal or presses an action by name is replaced here:
##   key_down / key_up / tap   InputEventKey through Input.parse_input_event (W, S, Shift, Space, E, 1..9, Esc, Enter)
##   click                     the pointer glides to the button, the wheel turned if need be, pressed and let go (MouseReachAudit), in a view of 1600x900:
##                             a headless window is two pixels wide, so the game stands in a SubViewport and the keys are handed on to it (town_drive.gd KeysOn)
##   look_to                   the camera is turned by InputEventMouseMotion alone, twelve degrees in a sixtieth of a second at most; cam_yaw is read, never set
##   walk                      W held, Shift with it out of doors; he sees what is solid within forty metres of him (rays and his own shoulders' width, half a
##                             metre at a time, a quarter in a house or where that finds no way) and picks his way round it, as a person does with his
##                             eyes; where something stops him all the same he jumps, steps back, and goes round that spot. Nothing sets him anywhere.
## The guard over it: `Watch` looks at his place in every physics frame. More than LEAP_M between two of them is no step of a man: it is written down with the
## place, and makes the run red. The game's own doors set him over their sill when he presses E: that one is told apart (E within DOOR_S, DOOR_M at most) and counted.
## Time is the game's own: physics frames by sixty, so a slow machine tells the same seconds.

const TD := preload("res://tests/townlife/town_drive.gd")
const Mouse := preload("res://tests/ui/mouse_reach_audit.gd")
const Goal := preload("res://quests/quest_goal.gd")

const TICKS := 60.0
const TURN_DEG := 12.0
const SIGHT_M := 40.0
const FAR_M := 90.0
const WIDE := 0.34                    # half his shoulders
const STEP_UP := 0.5
const NO_NEARER_S := 30.0
const LOOK_MOST := 11000


## Only what a script did wrong: a headless window of two pixels makes the engine itself complain of a matrix.
class ScriptErrors extends Logger:
	var lines: Array[String] = []
	var others := {}

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		var s := "%s:%d %s %s" % [file.get_file(), line, code.left(160), rationale.left(160)]
		if error_type == ERROR_TYPE_SCRIPT:
			lines.append(s)
		elif error_type != ERROR_TYPE_WARNING:
			others[s] = int(others.get(s, 0)) + 1


class Watch extends RefCounted:
	const LEAP_M := 1.0               # a run is 0.12 m a frame, a gallop 0.3
	const DOOR_S := 1.5
	const DOOR_M := 9.0
	var was := Vector3.INF
	var since_e := 9999
	var leaps: Array = []
	var doors: Array = []
	var walked := 0.0

	## One physics frame: "" a step, "door" the game's own door, "leap" neither.
	func see(now: Vector3, at_s := 0.0) -> String:
		since_e += 1
		var d := 0.0 if not was.is_finite() else now.distance_to(was)
		var from := was
		was = now
		if d <= LEAP_M:
			walked += d
			return ""
		var kind := "door" if float(since_e) / TICKS <= DOOR_S and d <= DOOR_M else "leap"
		(doors if kind == "door" else leaps).append("%.1f m at %.0f s, %s -> %s" % [d, at_s, from.snappedf(0.1), now.snappedf(0.1)])
		return kind


var vp: SubViewport = null
var errors := ScriptErrors.new()
var ticks := 0
var watch := Watch.new()
var watching := false
var presses := 0
var clicks := 0
var bad_clicks: PackedStringArray = []
var stuck: Array = []                 # {s, at, to, left, on}
var words_seen := {}                  # every line that stood on the screen -> the second it was first seen
var goal_was := "~"
var goals: Array = []                 # {s, text}
var pages: Array = []                 # what opened by itself on the way
var plant := ""
var _held := {}
var _look_t := 0
var _snag: Array[Vector3] = []


func secs() -> float:
	return ticks / TICKS


func _on_tick() -> void:
	ticks += 1
	if v == null or not is_instance_valid(v) or v.player_actor == null:
		return
	if watching:
		var k := watch.see(pos(), secs())
		if k != "":
			print("  %s %s" % [k.to_upper(), (watch.doors if k == "door" else watch.leaps)[-1]])
	_look_t += 1
	if _look_t % 12 == 0:
		_eyes()


## What is new on the screen: every label of the game's view, and the words over people's heads.
func _eyes() -> void:
	for t: String in screen():
		if not words_seen.has(t):
			words_seen[t] = secs()
			if watching:
				print("    %5.0fs SEEN %s" % [secs(), t.left(260)])
	var g := goal()
	if g != goal_was:
		goal_was = g
		goals.append({"s": secs(), "text": g})
		print("    %5.0fs GOAL '%s'  mark %s" % [secs(), g, _mark_line()])


func _mark_line() -> String:
	var m := mark()
	return "none" if not m.is_finite() else "%s, %.0f m" % [m.snappedf(0.1), flat(pos(), m)]


func screen() -> PackedStringArray:
	var out := PackedStringArray()
	if vp != null:
		_read(vp, out)
	return out


func _read(n: Node, out: PackedStringArray) -> void:
	if n is CanvasItem and not (n as CanvasItem).visible or n is Node3D and not (n as Node3D).visible or n is CanvasLayer and not (n as CanvasLayer).visible:
		return
	var t := ""
	if n is Label:
		t = (n as Label).text
	elif n is RichTextLabel:
		t = (n as RichTextLabel).get_parsed_text()
	elif n is Button:
		t = (n as Button).text
	elif n is Label3D and v != null and v.player_actor != null and (n as Label3D).global_position.distance_to(pos()) < 20.0:
		t = (n as Label3D).text
	t = t.strip_edges().replace("\n", " ")
	if t.length() > 3:
		out.append(t)
	for c: Node in n.get_children():
		_read(c, out)


static func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# ------------------------------------------------------------------ keys and mouse

func _send(kc: Key, down: bool, ctrl := false, uni := 0) -> void:
	var ev := InputEventKey.new()
	ev.keycode = kc
	ev.physical_keycode = kc
	ev.pressed = down
	ev.ctrl_pressed = ctrl
	ev.unicode = uni if down else 0
	Input.parse_input_event(ev)


func key_down(kc: Key) -> void:
	if not _held.has(kc):
		_held[kc] = true
		_send(kc, true)


func key_up(kc: Key) -> void:
	if _held.has(kc):
		_held.erase(kc)
		_send(kc, false)


func let_all_go() -> void:
	for kc: Key in _held.keys():
		key_up(kc)


func key(kc: Key) -> void:
	presses += 1
	keys_used[OS.get_keycode_string(kc)] = int(keys_used.get(OS.get_keycode_string(kc), 0)) + 1
	if kc == KEY_E:
		watch.since_e = 0
	_send(kc, true)
	await frames(2)
	_send(kc, false)
	await frames(2)


func idle(sec: float) -> void:
	var end := ticks + int(sec * TICKS)
	while ticks < end:
		await tree.process_frame


func click(b: Control) -> bool:
	var why: String = await Mouse.click(vp, b)
	await frames(3)
	if why != "":
		bad_clicks.append(why)
		print("  CLICK failed: %s" % why)
		return false
	clicks += 1
	return true


# ------------------------------------------------------------------ from the title

## The title, New Journey, the seed typed, the way and the person chosen, Begin: by the pointer and the keyboard. `say` gets each page's words.
func begin_as(words: Array, folk: String, seed_val: int, way := "") -> Dictionary:
	_tmp = OS.get_user_data_dir().path_join("keys_walker_" + tag)
	DirAccess.make_dir_recursive_absolute(_tmp)
	OS.add_logger(errors)
	vp = SubViewport.new()
	vp.size = Vector2i(1600, 900)
	vp.gui_embed_subwindows = true
	vp.handle_input_locally = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	tree.root.add_child(vp)
	var on := TD.KeysOn.new()
	on.to = vp
	tree.root.add_child(on)
	tree.physics_frame.connect(_on_tick)
	launcher = FD.make_launcher(tree, _tmp, tag, vp)
	await frames(10)
	var menu: Node = launcher.menu_node
	var info := {"ok": false}
	if not await click(menu.find_child("NewGameButton", true, false) as Control):
		return info
	await frames(8)
	if way != "":
		if not await click(menu.find_child("Experience_" + way, true, false) as Control):
			return info
		await frames(6)
	var spin := menu.find_child("SeedSpin", true, false) as SpinBox
	if spin == null or not await click(spin.get_line_edit()):
		return info
	_send(KEY_A, true, true)
	_send(KEY_A, false, true)
	await frames(2)
	for ch: String in str(seed_val):
		_send(KEY_0 + int(ch) as Key, true, false, ch.unicode_at(0))
		_send(KEY_0 + int(ch) as Key, false)
		await frames(1)
	await key(KEY_ENTER)
	await frames(10)
	spin = menu.find_child("SeedSpin", true, false) as SpinBox
	info["seed"] = int(spin.value) if spin != null else -1
	if way != "":                                                  # the crowns are counted in the world's own time
		for _i in 3600:
			if menu.find_child("CrownRow", true, false) != null:
				break
			await tree.process_frame
		await frames(6)
		info["crown"] = screen_words(menu.find_child("CrownRow", true, false)).left(300)
	if folk != "":
		if not await click(menu.find_child("WizardNextButton", true, false) as Control):
			return info
		await frames(10)
		if not await click(menu.find_child("Folk_" + folk, true, false) as Control):
			info["folk"] = "no folk %s on the page" % folk
			return info
		await frames(8)
		var card: Node = null
		for _page in 30:
			for c: Node in menu.find_child("TakeoverList", true, false).get_children():
				var says := screen_words(c)
				if card == null and words.any(func(w: String) -> bool: return says.to_lower().contains(w)):
					card = c
					info["who"] = says
			var next := menu.find_child("TakeoverPager", true, false)
			if card != null or next == null:
				break
			if not await click(next.find_child("Next", true, false) as Control):
				return info
			await frames(6)
		if card == null or not await click(card.find_child("Choose", true, false) as Control):
			return info
		await frames(8)
		var chosen := menu.find_child("ChosenLife", true, false)
		info["page"] = screen_words(chosen) if chosen != null else ""
	var begin := menu.find_child("WizardNextButton" if folk != "" else "WizardQuickBeginButton", true, false) as Button
	info["begin"] = begin.text if begin != null else ""
	var t0 := Time.get_ticks_msec()
	if not await click(begin):
		return info
	while not (launcher.get(&"active_world") is LivingValley) and Time.get_ticks_msec() - t0 < 240000:
		await tree.process_frame
	v = launcher.get(&"active_world") as LivingValley
	info["ok"] = v != null and v.session != null
	info["loaded_ms"] = Time.get_ticks_msec() - t0
	if bool(info["ok"]):
		t0_tick = chron()
	return info


# ------------------------------------------------------------------ eyes

func goal() -> String:
	return v.hud.goal_text() if v != null and v.hud != null and v.hud.is_goal_visible() else ""


## Where the banner in the world, the compass and the map's mark all stand (ValleyHUD.goal), INF for none.
func mark() -> Vector3:
	var g: Dictionary = v.hud.goal if v != null and v.hud != null else {}
	return g["pos"] if g.get("pos") is Vector3 else Vector3.INF


func open() -> bool:
	return v._is_any_modal_open()


func talk() -> ValleyTalk:
	return ValleyTalk.of(v)


## The words of whatever page is open.
func page_words() -> String:
	var t := talk()
	if t.is_open():
		var ls: Array = (t.last_response as Dictionary).get("lines", [])
		return " ".join(PackedStringArray(ls.map(func(l: Variant) -> String: return String((l as Dictionary).get("text", "")) if l is Dictionary else str(l))))
	if card_open():
		var sp := card_spec()
		var nt: Dictionary = sp.get("notice", {}) if sp.get("notice") is Dictionary else {}
		return ("%s. %s %s" % [sp.get("title", ""), sp.get("body", ""), nt.get("text", "")]).replace("\n", " ")
	if ValleyOrientation.is_asking(v):
		return screen_words(ValleyOrientation.of(v)._choice)
	return ""


## The rows of the open page as they stand: [{id, text, button, n}], `n` the number key that takes it (0: none).
func rows() -> Array:
	var out: Array = []
	var bs: Array = []
	if talk().is_open():
		bs = talk().panel.choice_buttons()
	elif card_open():
		for i in 12:
			var b: Button = card().call(&"choice_button_at", i) as Button
			if b != null:
				bs.append(b)
	for i in bs.size():
		var b: Button = bs[i]
		if b.is_visible_in_tree() and not b.disabled:
			out.append({"id": String(b.get_meta(&"choice_id", b.name)), "text": b.text.replace("\n", " "), "button": b, "n": i + 1 if i < 9 else 0})
	return out


## Every button of a page that is neither a talk nor a card (the notice board, a counter), as it stands: for the pointer.
func buttons() -> Array:
	return vp.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.disabled and (b.text.strip_edges().length() > 1 or screen_words(b) != ""))


## At a stall's counter: the line of `good` pressed, then the button that closes the deal, `n` times. "" when it was bought, else what stood in the way.
func buy(good: String, n: int) -> String:
	for _k in n:
		var w := LJ.StallHand.window(v)
		if w == null:
			return "no counter is open"
		var line: Control = null
		for r: Dictionary in w.get(&"_their_rows"):
			if String((r["row"] as Object).get(&"words")).to_lower().contains(good):
				line = r["row"]
		if line == null:
			return "no %s on this counter: %s" % [good, str((w.get(&"_their_rows") as Array).map(func(r: Dictionary) -> String: return String((r["row"] as Object).get(&"words"))))]
		if not await click(line):
			return "the line of %s cannot be pressed: %s" % [good, bad_clicks[-1]]
		await idle(0.5)
		var act := w.find_child("ActButton", true, false) as Button
		if act == null or act.disabled:
			return "the deal's button is shut: %s" % (screen_words(w).left(400))
		print("  he presses '%s'" % act.text)
		if not await click(act):
			return "the deal's button cannot be pressed"
		await idle(0.8)
	return ""


## Takes a row by its number, or by the pointer where it has none.
func take(r: Dictionary) -> void:
	if int(r["n"]) > 0:
		await key(KEY_0 + int(r["n"]) as Key)
	else:
		await click(r["button"])
	await idle(0.8)


func close_all() -> void:
	for _i in 7:
		if not open():
			return
		await key(KEY_ENTER if ValleyOrientation.is_asking(v) else KEY_ESCAPE)
		await idle(0.5)


# ------------------------------------------------------------------ the camera and the feet

func _yaw_to(to: Vector3) -> float:
	var p := pos()
	return atan2(-(to.x - p.x), -(to.z - p.z))


## One physics frame of the hand on the mouse: what is left to turn, in radians.
func _turn(to: Vector3) -> float:
	if flat(to, pos()) < 0.05:
		return 0.0
	var d := angle_difference(v.player_ctrl.cam_yaw, _yaw_to(to))
	var by := clampf(d, -deg_to_rad(TURN_DEG), deg_to_rad(TURN_DEG))
	if absf(by) > 0.002:
		var ev := InputEventMouseMotion.new()
		ev.relative = Vector2(-by / (PlayerController.SENS * clampf(v.player_ctrl.mouse_sensitivity, 0.2, 4.0)), 0.0)
		ev.position = Vector2(800, 450)
		ev.global_position = ev.position
		vp.push_input(ev, true)
	return absf(d)


func look_at(to: Vector3) -> void:
	_turn(to)


func look_to(to: Vector3) -> void:
	for _i in 90:
		if _turn(to) < 0.03:
			break
		await tree.physics_frame
	await frames(3)



## What stands in his way, for whoever reads the log: colliders at knee and chest, and what he stands on.
func _what_blocks(from: Vector3, to: Vector3) -> String:
	var space := v.get_world_3d().direct_space_state
	var out: PackedStringArray = []
	var dir := Vector3(to.x - from.x, 0.0, to.z - from.z).normalized()
	for h: float in [0.3, 1.1]:
		for turn: float in [0.0, 0.6, -0.6]:
			var a := from + Vector3.UP * h
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + dir.rotated(Vector3.UP, turn) * 1.5, 0xFFFFFFFF, [v.player_actor.get_rid()]))
			if not hit.is_empty() and hit["collider"] is Node:
				var n := hit["collider"] as Node
				var s := "%s/%s %.1f m" % [n.get_parent().name if n.get_parent() != null else &"", n.name, (hit["position"] as Vector3).distance_to(a)]
				if not out.has(s):
					out.append(s)
	for a: ValleyResidents.Agent in v.ai_director.residents.agents:
		if a.pos.distance_to(from) < 1.3:
			out.append("%s stands there" % a.speaker)
	return "nothing solid within 1.5 m ahead" if out.is_empty() else "; ".join(out)


var till_goal_moves := false          # he follows a goal line: when it says something else he is there, or called elsewhere


## Walks to `where` (a Vector3, or a Callable that tells it anew: a mark moves with a person) until `stop` metres from it.
## {left, s, m, why: "" there | "page" something opened | "stuck" | "time" | "goal"}
func walk(where: Variant, stop := 2.0, max_s := 120.0, run := true) -> Dictionary:
	var t0 := ticks
	var m0 := watch.walked
	var g0 := goal()
	var at := func() -> Vector3: return (where as Callable).call() if where is Callable else where
	var to: Vector3 = at.call()
	var stalls := 0
	var best := INF
	var best_t := ticks
	var why := ""
	while true:
		if (at.call() as Vector3).is_finite():
			to = at.call()
		var left := flat(pos(), to)
		if left <= stop:
			break
		if till_goal_moves and goal() != "" and goal() != g0:
			why = "goal"
			break
		if open():
			why = "page"
			break
		if v.player_actor.is_down():
			why = "down"
			break
		if (ticks - t0) / TICKS > max_s:
			why = "time"
			break
		var way := way_to(to, stop)
		if not way.is_empty():
			await _follow(way, to, stop, run, max_s - (ticks - t0) / TICKS, at)
		if flat(pos(), to) < best - 1.0:
			best = flat(pos(), to)
			best_t = ticks
			stalls = 0
		elif not open():
			stalls += 1
		if way.is_empty() and stalls > 0:
			var a := stalls * 1.9                                # no way to be seen from here: a few steps aside, and he looks again
			await _hold(KEY_W, pos() + Vector3(cos(a), 0, sin(a)) * 3.0, 0.8)
		await tree.physics_frame
		if (ticks - best_t) / TICKS > NO_NEARER_S or stalls > 40:
			why = "stuck"                                        # a way round takes him farther off first: so long he is given for it
			break
	_hands_off()
	var left := flat(pos(), to)
	if why == "stuck" or why == "time" and left > 4.0:
		stuck.append({"s": snappedf(secs(), 0.1), "at": pos().snappedf(0.01), "to": to.snappedf(0.1), "left": snappedf(left, 0.1), "on": _what_blocks(pos(), to), "goal": goal()})
		print("  STUCK %s" % str(stuck[-1]))
	await frames(2)
	return {"left": left, "s": (ticks - t0) / TICKS, "m": watch.walked - m0, "why": why}


func _hands_off() -> void:
	for kc: Key in [KEY_W, KEY_SHIFT, KEY_SPACE, KEY_S]:
		key_up(kc)


func _hold(kc: Key, toward: Vector3, s: float) -> void:
	var end := ticks + int(s * TICKS)
	key_down(kc)
	while ticks < end and not open():
		_turn(toward)
		await tree.physics_frame
	key_up(kc)


## Along the corners by W. False when something he had not seen stopped him (he jumped, stepped back and keeps that spot in mind).
func _follow(way: PackedVector3Array, to: Vector3, stop: float, run: bool, max_s: float, at: Callable) -> bool:
	var i := 0
	var t0 := ticks
	var mark_at := pos()
	var still := 0
	var goal_to := to
	while i < way.size() and not open() and (ticks - t0) / TICKS < max_s:
		var me := pos()
		if flat(me, goal_to) <= stop:
			break
		if (ticks - t0) % 30 == 29:
			var now: Vector3 = at.call()
			if now.is_finite() and flat(now, goal_to) > 2.0:
				break                                            # whom he goes to has gone on: he looks again
		for k in range(mini(i + 5, way.size() - 1), i - 1, -1):
			if flat(me, way[k]) < 0.45 and absf(me.y - way[k].y) < 1.2:
				i = k + 1
				break
		if i >= way.size():
			break
		if (ticks - t0) / TICKS > 6.0 and flat(me, goal_to) > SIGHT_M * 0.5 and i > way.size() * 2 / 3:
			break                                                # the end of what he had seen: he looks ahead again
		var off := _turn(way[mini(i + 1, way.size() - 1)] if flat(me, way[i]) < 0.3 else way[i])
		if off < 0.7:
			key_down(KEY_W)
			if run and way.size() - i > 3:
				key_down(KEY_SHIFT)
			else:
				key_up(KEY_SHIFT)
		else:
			key_up(KEY_W)
		await tree.physics_frame
		still += 1
		if flat(pos(), mark_at) > 0.35:
			mark_at = pos()
			still = 0
			key_up(KEY_SPACE)
		if still == 35:
			key_down(KEY_SPACE)                                    # a rail or a low wall: he jumps it, as anybody would
		elif still == 45:
			key_up(KEY_SPACE)
		elif still > 75:
			var ahead := (way[i] - pos()).normalized()
			_snag.append(pos() + Vector3(ahead.x, 0, ahead.z) * 0.6)
			if _snag.size() > 12:
				_snag = _snag.slice(4)
			key_up(KEY_W)
			key_up(KEY_SHIFT)
			key_down(KEY_S)
			for _k in 25:
				await tree.physics_frame
			key_up(KEY_S)
			return false
	key_up(KEY_SPACE)
	return true


# ------------------------------------------------------------------ what he sees of the ground before him

## A way round what is solid to `to`, or as near to it as he can see one; [] when there is none that brings him nearer.
func way_to(to: Vector3, stop := 1.0) -> PackedVector3Array:
	var me := pos()
	var far := flat(to, me)
	var roof := not v.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(me + Vector3.UP * 1.9, me + Vector3.UP * 7.0, 1)).is_empty()
	for wet: bool in [false, true]:                          # dry-shod as long as there is a way; else he wades or swims
		if far > 14.0 and not roof:
			var w := _seek_way(me, me + (to - me).limit_length(FAR_M) * Vector3(1, 0, 1), 1.0, 1.5, wet)
			if not w.is_empty() and _comes_there:
				return w                                        # the whole way round: he keeps to it
		for cell: float in ([0.25, 0.5] if roof else [0.5, 0.25]):
			var aim := to if far <= SIGHT_M else me + (to - me).limit_length(SIGHT_M) * Vector3(1, 0, 1)
			var w := _seek_way(me, aim, cell, maxf(0.3, stop * 0.7) if aim == to else 3.0, wet)
			if not w.is_empty() and (_comes_there or wet or roof):
				return w
	return PackedVector3Array()


var _comes_there := false                # the last look found a way the whole distance, not merely nearer


func _seek_way(me: Vector3, aim: Vector3, cell: float, near: float, wade := false) -> PackedVector3Array:
	var space := v.get_world_3d().direct_space_state
	var not_me: Array[RID] = [v.player_actor.get_rid()]
	var cap := CapsuleShape3D.new()
	cap.radius = WIDE if cell < 0.9 else 0.56            # a metre at a time he must not see through a thin wall
	cap.height = 1.1 if cell < 0.9 else 1.2
	var body := PhysicsShapeQueryParameters3D.new()
	body.shape = cap
	body.collision_mask = 1
	body.exclude = not_me
	var folk: PackedVector3Array = []
	for a: ValleyResidents.Agent in v.ai_director.residents.agents:
		if a.pos.distance_to(me) < SIGHT_M and a.pos.distance_to(aim) > 0.8 and a.phase != ValleyResidents.PH_AWAY and a.phase != ValleyResidents.PH_INDOORS:
			folk.append(a.pos)
	var seen := {Vector2i.ZERO: [me, Vector2i.ZERO, 0.0]}         # cell -> [place, from, cost]
	var shut := {}
	var heap: Array = [[flat(me, aim), Vector2i.ZERO]]
	var best := Vector2i.ZERO
	var best_h := flat(me, aim)
	var n := 0
	while not heap.is_empty() and n < LOOK_MOST * (2 if cell > 0.9 else 1):
		var c: Vector2i = _pop(heap)
		if shut.has(c):
			continue
		shut[c] = true
		n += 1
		var here: Vector3 = seen[c][0]
		var h := flat(here, aim) + (absf(here.y - aim.y) if near < 1.5 and absf(here.y - aim.y) > 1.5 else 0.0)
		if h < best_h:
			best_h = h
			best = c
		if h <= near:
			break
		for k: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var q := c + k
			if shut.has(q):
				continue
			var p: Vector3
			var new_cell := not seen.has(q)
			if new_cell:
				p = Vector3(me.x + q.x * cell, here.y, me.z + q.y * cell)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.9, p + Vector3.DOWN * 1.4, 1, not_me))
				if hit.is_empty():
					if flat(p, me) < 30.0:
						shut[q] = true
						continue
					p.y = float(v.world.ground_y_at(p.x, p.z))      # farther off the ground is not laid out yet: he sees it all the same
				else:
					p.y = (hit["position"] as Vector3).y
				if p.y - here.y > STEP_UP * maxf(1.0, cell * 1.6):
					continue
				body.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * (0.45 + 0.55))
				if not space.intersect_shape(body, 1).is_empty():
					shut[q] = true
					continue
				var bad := false
				for f: Vector3 in folk:
					bad = bad or absf(f.y - p.y) < 1.2 and flat(f, p) < 0.55
				for f: Vector3 in _snag:
					bad = bad or absf(f.y - p.y) < 1.2 and flat(f, p) < 0.5
				if bad:
					shut[q] = true
					continue
			else:
				p = seen[q][0]
				if p.y - here.y > STEP_UP * maxf(1.0, cell * 1.6):
					continue
			var g: float = float(seen[c][2]) + cell * (1.414 if k.x != 0 and k.y != 0 else 1.0) + maxf(0.0, here.y - p.y - 0.5) * 3.0
			var wet := float(v.world.water_level_at(p.x, p.z)) - p.y
			if wet > 0.55 and wet < 60.0:
				if not wade:
					shut[q] = true
					continue
				g += cell * 6.0
			if new_cell or g < float(seen[q][2]):
				seen[q] = [p, c, g]
				_push(heap, [g + 1.3 * flat(p, aim), q])
	_comes_there = best_h <= near
	if best == Vector2i.ZERO or best_h > flat(me, aim) - 0.4 and best_h > near:
		return PackedVector3Array()
	var out := PackedVector3Array()
	while best != Vector2i.ZERO:
		out.append(seen[best][0])
		best = seen[best][1]
	out.reverse()
	return out


static func _push(h: Array, e: Array) -> void:
	h.append(e)
	var i := h.size() - 1
	while i > 0 and float(h[(i - 1) / 2][0]) > float(h[i][0]):
		var t: Array = h[i]
		h[i] = h[(i - 1) / 2]
		h[(i - 1) / 2] = t
		i = (i - 1) / 2


static func _pop(h: Array) -> Vector2i:
	var out: Vector2i = h[0][1]
	var last: Array = h.pop_back()
	if h.is_empty():
		return out
	h[0] = last
	var i := 0
	while true:
		var a := i * 2 + 1
		if a >= h.size():
			break
		if a + 1 < h.size() and float(h[a + 1][0]) < float(h[a][0]):
			a += 1
		if float(h[a][0]) >= float(h[i][0]):
			break
		var t: Array = h[i]
		h[i] = h[a]
		h[a] = t
		i = a
	return out
