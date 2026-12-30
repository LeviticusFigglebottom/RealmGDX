extends RefCounted
## A player's hands and eyes for the second theme's journeys (test_camp_e2e.gd, test_camp_mod_e2e.gd). Not a test.
## Hands: keyboard events through Input.parse_input_event only (InputEventKey): arrows and Enter on pages, W and the arrow
## keys to walk and turn, E, F5, F9, J, I, Esc. No menu method, no world method, no Button.pressed emit moves the journey;
## state is only read. Waiting is on state (`until`), with a wall-time cap that fails.
## Eyes: `look()` reads every visible Label, Button, RichTextLabel and Label3D as it is DRAWN (its text through the
## translation the control draws with) and keeps each different one with where it stood.

const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")

var tree: SceneTree
var launcher: RealmLauncher = null
var v: LivingValley = null
var page_seen := {}               # New Journey's page under the chosen setting: the same, up to Quick Begin
var seen := {}                    # drawn text -> "where: source"
var log: Array[String] = []
var keys := 0
var saves_tag := ""


func _init(p_tree: SceneTree) -> void:
	tree = p_tree


func note(s: String) -> void:
	log.append(s)
	print("    . " + s)


func frames(n := 2) -> void:
	for _i in n:
		await tree.physics_frame
		await tree.process_frame


## Waits until `cond` holds, looking all the while; false after `cap_s` seconds of wall time.
func until(cond: Callable, cap_s := 60.0) -> bool:
	var end := Time.get_ticks_msec() + int(cap_s * 1000.0)
	while not bool(cond.call()):
		if Time.get_ticks_msec() > end:
			return false
		await tree.process_frame
		if Engine.get_process_frames() % 8 == 0:
			look()
	return true


# ------------------------------------------------------------------ keys

func _ev(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	if k >= KEY_0 and k <= KEY_9:
		e.unicode = int(k)
	e.pressed = down
	Input.parse_input_event(e)


func tap(k: Key, hold := 2) -> void:
	keys += 1
	_ev(k, true)
	await frames(hold)
	_ev(k, false)
	await frames(2)
	look()


func focus() -> Control:
	return tree.root.gui_get_focus_owner()


const _DIRS := {KEY_UP: SIDE_TOP, KEY_DOWN: SIDE_BOTTOM, KEY_LEFT: SIDE_LEFT, KEY_RIGHT: SIDE_RIGHT}


static func _plan(from: Control, target: Control) -> Array:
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
		for k: Key in _DIRS.keys():
			var nb := c.find_valid_focus_neighbor(_DIRS[k])
			if nb != null and not prev.has(nb):
				prev[nb] = c
				how[nb] = k
				q.append(nb)
	return []


## Moves the focus to `target` with the arrow keys along the way Godot's focus search gives.
func arrow_to(target: Control, max_moves := 80) -> bool:
	if target == null:
		return false
	for _i in max_moves:
		var f := focus()
		if f == target:
			return true
		if f == null:
			await tap(KEY_DOWN)
			continue
		var path := _plan(f, target)
		if path.is_empty():
			note("no arrow path from %s to %s" % [f.name, target.name])
			return false
		await tap(path[0])
		if focus() == f and f is LineEdit:
			await tap(KEY_TAB)              # a number field keeps the arrows for itself: Tab leaves it, as it does for a player
		if focus() == f:
			note("the arrow key did not move the focus from %s" % f.name)
			return false
	return focus() == target


## Arrows to the control named `name` under `owner`, then Enter.
func press_named(owner: Node, name: String) -> bool:
	var b := owner.find_child(name, true, false) as Control
	if not await arrow_to(b):
		return false
	await tap(KEY_ENTER)
	return true


# ------------------------------------------------------------------ the title and the wizard

## Title -> New Journey -> the Setting row's button for `theme_id` -> Quick Begin, by arrows and Enter.
func new_journey(theme_id: String, tag: String, seed_text := "") -> Dictionary:
	saves_tag = tag
	var tmp := OS.get_user_data_dir().path_join("camp_drive")
	launcher = FD.make_launcher(tree, tmp, tag)
	return await begin_from_title(theme_id, seed_text)


func begin_from_title(theme_id: String, seed_text := "") -> Dictionary:
	await frames(6)
	var menu := launcher.menu_node
	var out := {"ok": false, "step": "title"}
	if not await press_named(menu, "NewGameButton"):
		return out
	await frames(4)
	out.step = "setting"
	if not await press_named(menu, "ThemeSelectButton_%s" % theme_id):
		return out
	var had := seen.duplicate()
	seen.clear()
	await frames(6)
	look()
	if seed_text != "":
		out.step = "seed"
		var spin := menu.find_child("SeedSpin", true, false) as SpinBox
		if spin != null and await arrow_to(spin.get_line_edit()):
			for _i in 12:
				await tap(KEY_BACKSPACE, 1)
			for ch: String in seed_text:
				await tap((KEY_0 + ch.to_int()) as Key, 1)
			await tap(KEY_ENTER)
	out.step = "begin"
	page_seen = seen.duplicate()
	seen.merge(had)
	if not await press_named(menu, "WizardQuickBeginButton"):
		return out
	out.step = "valley"
	if not await until(func() -> bool: return launcher.active_world is LivingValley and bool((launcher.active_world as LivingValley).get(&"_ready_done")), 300.0):
		return out
	v = launcher.active_world as LivingValley
	await frames(10)
	out.ok = true
	return out


## Out to the title and in again by Continue.
func continue_journey() -> bool:
	await frames(4)
	if not await press_named(launcher.menu_node, "ContinueButton"):
		return false
	if not await until(func() -> bool: return launcher.active_world is LivingValley and bool((launcher.active_world as LivingValley).get(&"_ready_done")), 300.0):
		return false
	v = launcher.active_world as LivingValley
	read_card()
	await frames(10)
	return true


## The loading card's words, which no headless run raises: its title and place as a control would draw them, its line,
## or every tip it may show.
func read_card() -> void:
	for t: String in launcher.last_card + (Array(LoadingVeil.tips()) if String(launcher.last_card[1]) == "" else []):
		if t != "":
			seen[launcher.atr(InputPrompt.fill(t))] = "LoadingCard: " + t


# ------------------------------------------------------------------ walking

func at() -> Vector3:
	return v.player_actor.global_position


func dist(to: Vector3) -> float:
	return Vector2(to.x - at().x, to.z - at().z).length()


func _hold(k: Key, on: bool, held: Dictionary) -> void:
	if bool(held.get(k, false)) != on:
		held[k] = on
		_ev(k, on)
		if on:
			keys += 1


## Turns the camera with the arrow keys until it looks at `to`.
func turn_to(to: Vector3, tol := 0.07) -> void:
	var held := {}
	for _i in 400:
		var err := _err(to)
		if absf(err) <= tol:
			break
		_hold(KEY_LEFT, err > 0.0, held)
		_hold(KEY_RIGHT, err < 0.0, held)
		await tree.physics_frame
	_hold(KEY_LEFT, false, held)
	_hold(KEY_RIGHT, false, held)
	await frames(1)


func _err(to: Vector3) -> float:
	var d := Vector2(to.x - at().x, to.z - at().z)
	return wrapf(atan2(-d.x, -d.y) - v.player_ctrl.cam_yaw, -PI, PI)


## W (and Shift) held, the arrow keys steering; a step back and aside when something is in the way. Returns the metres
## still to go.
func walk(to: Vector3, stop := 1.2, cap_s := 90.0) -> float:
	var end := Time.get_ticks_msec() + int(cap_s * 1000.0)
	var held := {}
	var best := INF
	var since := 0
	var side := 0
	await turn_to(to, 0.25)
	while dist(to) > stop and Time.get_ticks_msec() < end and not v._is_any_modal_open():
		var err := _err(to)
		_hold(KEY_LEFT, err > 0.05, held)
		_hold(KEY_RIGHT, err < -0.05, held)
		_hold(KEY_W, absf(err) < 1.0, held)
		_hold(KEY_SHIFT, dist(to) > 5.0 and absf(err) < 0.5, held)
		await tree.physics_frame
		if Engine.get_physics_frames() % 15 == 0:
			look()
		if dist(to) < best - 0.05:
			best = dist(to)
			since = 0
		else:
			since += 1
			if since > 90:
				side += 1
				var k: Key = KEY_A if (side % 4) < 2 else KEY_D
				_hold(KEY_W, false, held)
				_hold(KEY_SHIFT, false, held)
				_hold(KEY_S, true, held)
				for _k in 20:
					await tree.physics_frame
				_hold(KEY_S, false, held)
				_hold(k, true, held)
				for _k in 30 + 20 * side:
					await tree.physics_frame
				_hold(k, false, held)
				since = 0
				best = INF
	for k: Key in held.keys():
		_hold(k, false, held)
	await frames(3)
	look()
	return dist(to)


func prompt() -> String:
	return v.hud.prompt_text() if v.hud != null and v.hud.is_prompt_visible() else ""


func site(id: String) -> Dictionary:
	var ts := v.get_node_or_null(ThemeSites.NODE_NAME) as ThemeSites
	return ts.site(id) if ts != null else {}


func spot(id: String) -> Vector3:
	var ts := v.get_node_or_null(ThemeSites.NODE_NAME) as ThemeSites
	return ts.spot_of(ts.site(id))


## Walks to the site and faces it until the HUD offers it. True when its words are up.
func go_to(id: String) -> bool:
	var sp := spot(id)
	var left := await walk(sp, 1.6)
	for t in 6:
		await turn_to(sp)
		await tap(KEY_W, 3)
		if String(v.interact_target().get("ref", "")) == id:
			return true
		var a := TAU * float(t) / 6.0
		await walk(sp + Vector3(cos(a), 0.0, sin(a)) * 1.5, 0.5, 8.0)
	note("at %s: %.1f m short, from %s, the key offers '%s' (%s)%s" % [id, left, at(), prompt(), str(v.interact_target().get("id", "")), ", a page is open" if v._is_any_modal_open() else ""])
	return false


# ------------------------------------------------------------------ cards and talk

func card() -> Control:
	var c: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	return c if c != null and bool(c.call(&"is_open")) else null


func choice_ids() -> Array:
	var out: Array = []
	if card() != null:
		for i in 14:
			var b: Button = card().call(&"choice_button_at", i) as Button
			if b != null:
				out.append(String(b.get_meta(&"choice_id", "")) + ("" if not b.disabled else " (shut)"))
	return out


func choice_text(id: String) -> String:
	for i in 14:
		var b: Button = card().call(&"choice_button_at", i) as Button if card() != null else null
		if b != null and String(b.get_meta(&"choice_id", "")) == id:
			return b.tr(b.text)
	return ""


## E, then waits for the card.
func open_here() -> bool:
	await tap(KEY_E)
	return await until(func() -> bool: return card() != null, 10.0)


## Arrows to the open card's choice `id`, then Enter.
func pick(id: String) -> bool:
	for i in 14:
		var b: Button = card().call(&"choice_button_at", i) as Button if card() != null else null
		if b != null and String(b.get_meta(&"choice_id", "")) == id:
			if b.disabled or not await arrow_to(b):
				return false
			await tap(KEY_ENTER)
			await frames(4)
			return true
	return false


func shut() -> void:
	for _i in 4:
		if not v._is_any_modal_open():
			return
		await tap(KEY_ESCAPE)


## Goes to the site, opens its card and picks each of `ids` in turn; closes it. {ok, at, ids}
func at_site(id: String, ids: Array) -> Dictionary:
	var r := await _at_site(id, ids)
	await shut()
	return r


func _at_site(id: String, ids: Array) -> Dictionary:
	var out := {"ok": false, "at": "walk", "ids": []}
	if not await go_to(id):
		return out
	out.at = "card"
	if not await open_here():
		return out
	out.ids = choice_ids()
	for c: String in ids:
		out.at = "choice " + c
		if card() == null and not await open_here():
			return out
		if not await pick(c):
			out.ids = choice_ids()
			return out
	out.ok = true
	return out


# ------------------------------------------------------------------ the eyes

func look() -> void:
	_look(tree.root, "")


func _look(n: Node, where: String) -> void:
	if n is CanvasItem and not (n as CanvasItem).visible:
		return
	if n is Node3D and not (n as Node3D).visible:
		return
	if n is CanvasLayer and not (n as CanvasLayer).visible:
		return
	var t := ""
	if n is Label:
		t = (n as Label).text
	elif n is RichTextLabel:
		t = (n as RichTextLabel).get_parsed_text()
	elif n is Button:
		t = (n as Button).text
	elif n is Label3D:
		t = (n as Label3D).text
	if t.strip_edges() != "":
		# What is on the screen: the text as the translation server gives it to the control that draws it.
		var drawn := n.atr(t) if n.can_auto_translate() else t
		if not seen.has(drawn):
			seen[drawn] = "%s/%s: %s" % [where.get_file(), n.name, t if t != drawn else "="]
	for c: Node in n.get_children():
		_look(c, String(n.name) if n is Control or n is CanvasLayer else where)
