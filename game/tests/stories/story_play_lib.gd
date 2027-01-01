extends RefCounted
## Cloud MQ play: a player's hands and eyes for playing a great story line from New Journey to an ending (after QA's
## qa_play_lib.gd and Z's test_z_first_hour.gd). Not a test: preload it.
##
##   const SP := preload("res://tests/stories/story_play_lib.gd")
##   var p := SP.new(self, "war")
##   await p.boot(11)                      # Title -> New Journey -> Begin Journey, by their buttons; the road's ask by key
##   var t := p.read_target()              # where to go, from what is on screen only: the goal line and the map's pins
##   await p.walk_keys(t.pos)              # W held, the camera turned toward it (the controller walks); no teleport
##   await p.key(KEY_E); p.press_card(id)  # keys through Input.parse_input_event; a card's button pressed as a click
##
## What the player may read (and all this driver reads to choose a target): the HUD's goal line, the HUD prompt, the
## open card (title, body, buttons), the map's pins (LivingValley._map_world_pins: what the M screen draws) and the
## compass ribbon's marks. Every step is printed: "STEP n [day hh:mm] (x,z) action => result | goal | prompt".

const LJ := preload("res://tests/life/life_journey.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")


class ErrorTrap extends Logger:
	var lines: Array[String] = []
	var count := 0

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		count += 1
		if lines.size() < 40:
			lines.append("%s:%d %s %s %s" % [file.get_file(), line, function, code.left(160), rationale.left(160)])

	func _log_message(message: String, error: bool) -> void:
		if error and message.contains("SCRIPT ERROR"):
			count += 1
			if lines.size() < 40:
				lines.append(message.left(300))


var tree: SceneTree
var tag := ""
var launcher: RealmLauncher = null
var v: LivingValley = null
var trap := ErrorTrap.new()
var steps := 0
var t0_tick := 0
var keys_used := {}
var lost: Array = []              # {step, stage, saw, missing}: moments a player would not know where to go
var _tmp := ""


var sit_out := false                # he means to let a clock run out: a night instead of the meeting that is due
var chooser: Callable               # (ids on the card) -> the one to press: a player who has made up his mind where it shall end


func _init(p_tree: SceneTree, p_tag: String) -> void:
	tree = p_tree
	tag = p_tag
	OS.add_logger(trap)


# ------------------------------------------------------------------ boot: New Journey by its buttons

## Settings from the title, by clicks: the Gameplay tab, "Autosave After Resting" switched off, Close. (The war line
## takes dozens of nights; each autosave after a rest holds about a gigabyte more in this build: PLAY.md Open.)
func settings_autosave_after_rest_off(menu: Node) -> bool:
	var sb := menu.find_child("SettingsButton", true, false) as Button
	if sb == null:
		return false
	sb.pressed.emit()
	await frames(10)
	for b: Node in menu.find_children("*", "Button", true, false):
		if (b as Button).text == "Gameplay" and (b as Button).is_visible_in_tree():
			(b as Button).pressed.emit()
			break
	await frames(4)
	var row := menu.find_child("PrefRow_save_autosave_on_sleep", true, false)
	var cb := row.find_child("Toggle", true, false) as CheckButton if row != null else null
	var ok := cb != null
	if cb != null and cb.button_pressed:
		cb.button_pressed = false                      # the switch, clicked to Off
	await frames(4)
	var close := menu.find_child("SettingsCloseButton", true, false) as Button
	if close != null:
		close.pressed.emit()
	await frames(10)
	step("Settings (title): Gameplay, 'Autosave After Resting' clicked Off, Close", "switch found %s, now %s" % [str(ok), "On" if cb != null and cb.button_pressed else "Off"])
	return ok


## Does he go his own way once he stands in the valley? The first evening's own matter (Wilkin) holds every story, errand and notice of a village
## back till it is ended, refused or let go (OrientationLine.holds). A player who came for the open world has none of it; here it is said by code.
## A test that wants the first evening sets this false before `boot`.
var own_way := true


func boot(seed_val := 11, experience := "", road_key: Key = KEY_1, autosave_after_rest := true, preset := "") -> bool:
	_tmp = OS.get_user_data_dir().path_join("story_play_" + tag)
	DirAccess.make_dir_recursive_absolute(_tmp)
	launcher = FD.make_launcher(tree, _tmp, tag)
	await frames(6)
	var menu: Node = launcher.get(&"menu_node")
	if not autosave_after_rest and menu != null:
		await settings_autosave_after_rest_off(menu)
	var nb := menu.find_child("NewGameButton", true, false) as Button if menu != null else null
	if nb == null:
		step("boot", "no New Journey button on the title")
		return false
	nb.pressed.emit()                                  # the title's New Journey plaque, clicked
	await frames(10)
	if preset != "":
		menu.call(&"select_preset", preset)            # the world chosen (its button's own call)
		await frames(4)
	var spin := menu.find_child("SeedSpin", true, false) as SpinBox
	if spin != null:
		spin.value = seed_val                          # the player types a seed (a reproducible run)
	await frames(2)
	if experience != "":
		var eb := menu.find_child("Experience_" + experience, true, false) as Button
		if eb == null:
			step("boot", "no way to begin called %s in the wizard" % experience)
			return false
		eb.pressed.emit()                              # the wizard's way to begin, clicked
		await frames(4)
		if spin != null:
			spin.value = seed_val
	var qb := menu.find_child("WizardQuickBeginButton", true, false) as Button
	if qb == null:
		step("boot", "no Begin Journey button in the wizard")
		return false
	qb.pressed.emit()                                  # Begin Journey, clicked with every other default
	var t0 := Time.get_ticks_msec()
	while not (launcher.get(&"active_world") is LivingValley) and Time.get_ticks_msec() - t0 < 120000:
		await tree.process_frame
	v = launcher.get(&"active_world") as LivingValley
	if v == null or v.session == null:
		step("boot", "Begin Journey did not reach the valley")
		return false
	t0_tick = chron()
	t0 = Time.get_ticks_msec()
	while not ValleyOrientation.is_asking(v) and Time.get_ticks_msec() - t0 < 60000:
		await frames(1)
	var asked := screen_words(ValleyOrientation.of(v)._choice) if ValleyOrientation.is_asking(v) else ""
	t0 = Time.get_ticks_msec()
	while ValleyOrientation.is_asking(v) and Time.get_ticks_msec() - t0 < 15000:
		var t1 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t1 < 800:        # a reader's pause (the panel is deaf for its first moment)
			await frames(1)
		await key(road_key)
	await frames(30)
	if own_way:
		ValleyOrientation.of(v).choose("skip")
		await frames(20)
	step("New Journey (buttons) seed %d, way '%s'" % [seed_val, experience], "the road's ask: %s; answered with key %s" % [asked.left(300), OS.get_keycode_string(road_key)])
	return true


func finish() -> void:
	if launcher != null and is_instance_valid(launcher):
		launcher.queue_free()
	for _i in 3:
		await tree.process_frame


# ------------------------------------------------------------------ eyes

func chron() -> int:
	return int(v.session._current_chronicle_tick()) if v != null and v.session != null else 0


func day() -> int:
	return int(chron() / 1440) - int(t0_tick / 1440) + 1


func clock_str() -> String:
	var t := chron()
	return "d%d %02d:%02d" % [day(), int(posmod(t, 1440) / 60), posmod(t, 60)]


func goal() -> String:
	return v.hud.goal_text() if v.hud != null and v.hud.has_method(&"goal_text") else ""


func prompt() -> String:
	return v.hud.prompt_text() if v.hud != null and v.hud.is_prompt_visible() else ""


func purse() -> int:
	return int(v.session.surfaces.coin_of(v.local_slot))


func card() -> Control:
	return v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null


func card_open() -> bool:
	var c := card()
	return c != null and bool(c.call(&"is_open"))


func card_spec() -> Dictionary:
	if LJ.StallHand.is_open(v):
		return LJ.StallHand.spec(v)
	return card().get(&"_spec") as Dictionary if card_open() else {}


func card_ids() -> PackedStringArray:
	return LJ.card_ids(v)


## The enabled buttons on the open card (a disabled one is greyed out on screen).
func card_enabled() -> PackedStringArray:
	var out := PackedStringArray()
	var c := card()
	if not card_open():
		return out
	for i in 12:
		var b: Button = c.call(&"choice_button_at", i) as Button
		if b != null and not b.disabled and b.visible:
			out.append(String(b.get_meta(&"choice_id", "")))
	return out


func card_line() -> String:
	var sp := card_spec()
	return "%s | %s" % [String(sp.get("title", "")), String(sp.get("body", "")).replace("\n", " ").left(260)]


## The map's pins as the M screen draws them, in world metres: [{label, x, z, kind}].
func pins() -> Array:
	var out: Array = []
	for p: Dictionary in v._map_world_pins():
		var c: Vector2 = p.get("pos", Vector2.ZERO)
		out.append({"label": String(p.get("label", "")), "x": c.x * 2000.0 - 1000.0, "z": c.y * 2000.0 - 1000.0, "kind": String(p.get("kind", ""))})
	return out


## The compass ribbon's marks this frame (bearings the HUD draws as gilt diamonds).
func compass_marks() -> Array:
	var rib: Variant = v.hud.get(&"_compass_ribbon") if v.hud != null else null
	return ((rib as Object).get(&"landmarks") as Array).duplicate() if rib is Object else []


func compass_has_goal() -> bool:
	for m: Variant in compass_marks():
		if m is Dictionary and String((m as Dictionary).get("kind", "")) == "goal":
			return true
	return false


func pos() -> Vector3:
	return v.player_actor.global_position


func screen_words(root: Node) -> String:
	var bits: Array = []
	_collect(root, bits)
	return " | ".join(bits)


func _collect(n: Node, out: Array) -> void:
	if n == null or out.size() > 60:
		return
	if n is CanvasItem and not (n as CanvasItem).visible:
		return
	if n is Label and (n as Label).text.strip_edges() != "":
		out.append((n as Label).text.strip_edges().replace("\n", " ").left(90))
	elif n is RichTextLabel and (n as RichTextLabel).get_parsed_text().strip_edges() != "":
		out.append((n as RichTextLabel).get_parsed_text().strip_edges().replace("\n", " ").left(90))
	elif n is Button and (n as Button).text.strip_edges() != "":
		out.append("[" + (n as Button).text.strip_edges().left(50) + "]")
	for ch: Node in n.get_children():
		_collect(ch, out)


## Where to go next, from the screen alone: a map pin whose words name someone the goal line names (the goal line
## says "Title: who, where. why"; a story's pin says "who (Title)"), else a pin of someone who "asks for you" (a
## lead). {} when the screen says nothing a player could walk to.
func read_target(prefer_lead := false) -> Dictionary:
	var g := goal()
	var best := {}
	for p: Dictionary in pins():
		var lbl := String(p["label"])
		var who := lbl.get_slice(" (", 0).get_slice(", ", 0).strip_edges()
		if who.length() >= 3 and g.contains(who) and not prefer_lead:
			return {"pos": Vector3(float(p["x"]), 0.0, float(p["z"])), "label": lbl, "why": "the goal line names %s; the map has a pin '%s'" % [who, lbl]}
		if lbl.contains("asks for you") and best.is_empty():
			best = {"pos": Vector3(float(p["x"]), 0.0, float(p["z"])), "label": lbl, "why": "a pin on the map: '%s'" % lbl}
	return best


# ------------------------------------------------------------------ hands

func frames(n: int) -> void:
	for _i in n:
		await tree.process_frame


func idle(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await tree.process_frame


func key(kc: Key) -> void:
	keys_used[OS.get_keycode_string(kc)] = int(keys_used.get(OS.get_keycode_string(kc), 0)) + 1
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await frames(1 if pressed else 2)


func press_card(id: String) -> bool:
	keys_used["click"] = int(keys_used.get("click", 0)) + 1
	var ok := LJ.press_card(v, id)
	await frames(4)
	return ok


func close_all() -> void:
	var talk := ValleyTalk.of(v) if v != null else null
	if talk != null and talk.is_open() and talk.panel != null:
		for b: Button in talk.panel.choice_buttons():
			if String(b.get_meta(&"choice_id", "")) == "farewell" and not b.disabled:
				b.pressed.emit()                       # "Farewell", clicked
				await frames(6)
				break
	for _i in 6:
		if not v._is_any_modal_open():
			return
		await key(KEY_ESCAPE)
	if v.pause_menu != null and v.pause_menu.visible:
		await key(KEY_ESCAPE)


func look_at(to: Vector3) -> void:
	var p := pos()
	var d := Vector2(to.x - p.x, to.z - p.z)
	if d.length() < 0.01:
		return
	if v.player_ctrl != null:
		v.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
	LJ.face(v, to)


## Holds W (and Shift) with the camera turned toward `to` (the mouse's job); stops when there, at a window, or after
## four seconds without getting closer. Returns the distance still to go.
func walk_keys(to: Vector3, stop := 2.0, max_s := 60.0, run := true) -> float:
	var start := Time.get_ticks_msec()
	Input.action_press(&"move_forward")
	if run:
		Input.action_press(&"sprint")
	var best := INF
	var best_frame := 0
	var nframe := 0
	var left := 999.0
	while true:
		var p := pos()
		left = Vector2(to.x - p.x, to.z - p.z).length()
		if left <= stop or Time.get_ticks_msec() - start > int(max_s * 1000.0) or v._is_any_modal_open():
			break
		look_at(to)
		await tree.physics_frame
		_crumb(pos())
		nframe += 1
		if left < best - 0.5:
			best = left
			best_frame = nframe
		elif nframe - best_frame > 240:
			break
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	await frames(2)
	return left


## Walks round what stands in the way by keys (QA's seek): W toward the goal; when it stops getting closer, try the
## headings off the line for a moment each and go on from the best. No teleport, no stepping. Bounded by `max_s`.
func seek(to: Vector3, stop := 2.0, max_s := 90.0) -> float:
	var start := Time.get_ticks_msec()
	var p := pos()
	var left := Vector2(to.x - p.x, to.z - p.z).length()
	while left > stop and Time.get_ticks_msec() - start < int(max_s * 1000.0) and not v._is_any_modal_open():
		var before := left
		left = await walk_keys(to, stop, 20.0)
		if left <= stop or before - left > 0.5:
			continue
		var base := pos()
		for off_deg: float in [45.0, -45.0, 90.0, -90.0, 135.0, -135.0]:
			var d := Vector2(to.x - base.x, to.z - base.z).normalized().rotated(deg_to_rad(off_deg)) * 5.0
			await walk_keys(base + Vector3(d.x, 0, d.y), 0.5, 1.5)
			if pos().distance_to(base) > 1.0:
				break
		var q := pos()
		left = Vector2(to.x - q.x, to.z - q.z).length()
	return left


## The ways out of town a player learns in the first minutes: the green in the middle, and the four roads' mouths.
const GREEN := Vector3(0, 0, -2.5)
const ROAD_W := Vector3(-46, 0, 5)
const ROAD_E := Vector3(46, 0, -5)
const ROAD_N := Vector3(3, 0, -50)
const ROAD_S := Vector3(5, 0, 45)


## He sees where he goes: the walls, fences, stalls and people that stand between him and the place (what is solid at the
## height of his chest, a metre at a time), and picks a way round them, corner by corner by held W. Every LOOK_M he looks
## again, and at once when something stops him all the same; what did is gone round for the rest of the play. (The
## townsfolk's own routes, TownNav, know no house near (35, 16) in the merged country and lead into it.)
const LOOK_M := 25.0
const LOOKS_MAX := 24
const SIGHT_MARGIN := 34
var _snags := {}                                       # Vector2i -> true: where something he had not seen stopped him


func _by_the_streets(to: Vector3, stop: float) -> float:
	for _look in LOOKS_MAX:
		if _flat(pos(), to) <= stop + 0.1 or v._is_any_modal_open():
			break
		var way := _way_round(to)
		if way.is_empty():
			break
		var from := pos()
		for c: Vector2 in way:
			var at := Vector3(c.x, 0.0, c.y)
			var last := _flat(at, to) < 1.2
			var near := stop if last else (0.25 if _fine else 0.6)
			if await _walk_until_stuck(to if last else at, near) > near + 0.1:
				var q := pos()
				var ahead := Vector2(at.x - q.x, at.z - q.z).normalized()
				_snags[Vector2i(roundi(q.x + ahead.x), roundi(q.z + ahead.y))] = true
				if ahead.length() > 0.5:
					await walk_keys(q - Vector3(ahead.x, 0.0, ahead.y) * 1.2, 0.3, 1.0)      # a step back
				break
			if v._is_any_modal_open() or _flat(pos(), from) > LOOK_M:
				break
	if _flat(pos(), to) > stop + 0.6:
		print("  WALK stuck at (%.1f,%.1f,%.1f) on the way to (%.0f,%.0f); HUD '%s'; %d snags; %s" % [pos().x, pos().y, pos().z, to.x, to.z, prompt(), _snags.size(),
			"held by '%s' %s" % [card_line().left(80), card_ids()] if v._is_any_modal_open() else "nothing open"])
		_snags.clear()                                    # it led nowhere: what he took for walls is forgotten
	return _flat(pos(), to)


## The corners of a way to `to` round everything solid he can see, [] when there is none.
func _way_round(to: Vector3) -> Array[Vector2]:
	var me := pos()
	var lo := Vector2i(floori(minf(me.x, to.x)) - SIGHT_MARGIN, floori(minf(me.z, to.z)) - SIGHT_MARGIN)
	var hi := Vector2i(ceili(maxf(me.x, to.x)) + SIGHT_MARGIN, ceili(maxf(me.z, to.z)) + SIGHT_MARGIN)
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(lo, hi - lo + Vector2i.ONE)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var a := Vector2i(roundi(me.x), roundi(me.z))
	var b := Vector2i(roundi(to.x), roundi(to.z))
	var space := v.get_world_3d().direct_space_state
	var body := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.95, 0.9, 0.95)
	body.shape = box
	body.exclude = [v.player_actor.get_rid()]
	for x in range(lo.x, hi.x + 1):
		for z in range(lo.y, hi.y + 1):
			var c := Vector2i(x, z)
			if c == a or c == b or Vector2(x - me.x, z - me.z).length() > 60.0:
				continue                                  # farther off nothing solid is laid out yet: he looks again on the way
			body.transform = Transform3D(Basis.IDENTITY, Vector3(x, float(v.world.landscape.ground_y_at(x, z)) + 1.25, z))
			if _snags.has(c) or not space.intersect_shape(body, 1).is_empty():
				grid.set_point_solid(c, true)
	var ids := grid.get_id_path(a, b, true)
	_fine = false
	if ids.is_empty() or ids[-1] != b:
		var fine := _way_out(to)
		_fine = not fine.is_empty()
		if _fine:
			return fine
	return _corners(ids, 1.0)


static func _corners(ids: Array[Vector2i], cell: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for k in range(1, ids.size()):
		if k + 1 < ids.size() and ids[k + 1] - ids[k] == ids[k] - ids[k - 1]:
			continue                                      # straight on: only the corners
		out.append(Vector2(ids[k]) * cell)
	return out


## Indoors and in a yard a door is a metre wide and stands between two whole metres: nearer than FINE_M he looks half a metre at a
## time, with his own shoulders for a measure, for the way that brings him nearest to `to`. [] when he is as near as he gets.
const FINE_M := 24.0
var _fine := false                                     # the way he is on was found so: he keeps to its corners


func _way_out(to: Vector3) -> Array[Vector2]:
	var me := pos()
	var a := Vector2i(roundi(me.x * 2.0), roundi(me.z * 2.0))
	var r := int(FINE_M * 2.0)
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(a - Vector2i(r, r), Vector2i(r * 2 + 1, r * 2 + 1))
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var space := v.get_world_3d().direct_space_state
	var body := PhysicsShapeQueryParameters3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.36
	shape.height = 0.9
	body.shape = shape
	body.exclude = [v.player_actor.get_rid()]
	for x in range(a.x - r, a.x + r + 1):
		for z in range(a.y - r, a.y + r + 1):
			if Vector2i(x, z) == a:
				continue
			body.transform = Transform3D(Basis.IDENTITY, Vector3(x * 0.5, float(v.world.landscape.ground_y_at(x * 0.5, z * 0.5)) + 1.25, z * 0.5))
			if not space.intersect_shape(body, 1).is_empty():
				grid.set_point_solid(Vector2i(x, z), true)
	var off := Vector2(to.x - me.x, to.z - me.z)
	var goal := Vector2(me.x, me.z) + off.limit_length(FINE_M - 1.0)
	var ids := grid.get_id_path(a, Vector2i(roundi(goal.x * 2.0), roundi(goal.y * 2.0)), true)
	return _corners(ids, 0.5) if ids.size() > 3 else ([] as Array[Vector2])


## walk_keys, but a wall is noticed after three quarters of a second.
func _walk_until_stuck(to: Vector3, stop: float) -> float:
	var t0 := Time.get_ticks_msec()
	var mark := pos()
	var still := 0
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	while _flat(pos(), to) > stop and still < 45 and Time.get_ticks_msec() - t0 < 60000 and not v._is_any_modal_open():
		look_at(to)
		await tree.physics_frame
		_crumb(pos())
		still += 1
		if _flat(pos(), to) < _flat(mark, to) - 0.25:
			mark = pos()
			still = 0
		if still == 15:                                    # a rail or a low wall: he jumps it, as anybody would
			Input.action_press(&"jump")
		elif still == 20 or still == 0:
			Input.action_release(&"jump")
	Input.action_release(&"jump")
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	await frames(2)
	return _flat(pos(), to)


## The way he came, a step every CRUMB_M: he knows it, and goes back along it when the straight line is a wall.
const CRUMB_M := 3.0
var _trail: Array[Vector3] = []


func _crumb(at: Vector3) -> void:
	if _trail.is_empty() or _trail[-1].distance_to(at) >= CRUMB_M:
		if not _trail.is_empty() and _trail[-1].distance_to(at) > 12.0:
			_trail.clear()                             # carried off (a load, a door): the old way does not lead on from here
		_trail.append(at)
		if _trail.size() > 1200:
			_trail = _trail.slice(200)


## Back along his own steps to where they passed nearest `to`, when that is nearer to it than he is now.
func _retrace(to: Vector3) -> bool:
	var me := pos()
	var i := -1
	var j := -1
	for k in _trail.size():
		if i < 0 or _trail[k].distance_to(me) <= _trail[i].distance_to(me) + 0.01:
			i = k
		if j < 0 or _flat(_trail[k], to) < _flat(_trail[j], to):
			j = k
	if i < 0 or j < 0 or absi(i - j) < 2 or _flat(_trail[j], to) > _flat(me, to) - 4.0:
		return false
	var way: Array[Vector3] = _trail.slice(mini(i, j), maxi(i, j) + 1)
	if j < i:
		way.reverse()
	var c := 0
	while c < way.size():
		var ahead := c                                 # a loop in the old way is cut short
		for n in range(c + 1, way.size()):
			if way[n].distance_to(way[c]) < CRUMB_M * 0.8:
				ahead = n
		c = ahead
		if await walk_keys(way[c], 1.2, 6.0) > 3.0 or v._is_any_modal_open():
			return false
		c += 1
	return true


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Walks to a target by keys, and on again when somebody stopped him on the way with a question.
func go(to: Vector3, stop := 2.2) -> float:
	await down_the_stair()
	var left := INF
	for _i in 4:
		left = await _go(to, stop)
		if left <= stop + 0.6 or not await LJ.answer_official(tree, v):
			break
	return left


## The way from his bed in the Flagon's own hall to its door, in the hall's sixteenths of a metre (test_first_evening_hall UPSTAIRS, which
## walks it up; test_night_in_the_hall NH3 down).
const FROM_HIS_BED := [Vector3(56, 60, 28), Vector3(56, 60, 4), Vector3(-62, 60, 4), Vector3(-66, 60, -46), Vector3(-84, 60, -52), Vector3(-84, 0, 44), Vector3(-80, 0, 60)]


## He woke upstairs: down by the passage and the stair, and out at the door, by W. Nothing to do anywhere else.
func down_the_stair() -> void:
	var fd := FlagonDoor.of(v)
	var fh := FlagonHall.of(v)
	if fd == null or fh == null or not fd.own_hall() or v._is_any_modal_open():
		return
	var e := fd.entry()
	if pos().y < float(e["floor_y"]) + 2.0 or _flat(pos(), fh.bedside()) > 16.0 or (pos() - (e["door"] as Vector3)).dot(e["out_dir"]) > 0.0:
		return
	var at := 0                                       # from the corner nearest to where he stands
	for i in FROM_HIS_BED.size() - 1:
		if _flat(pos(), fh.in_hall(FROM_HIS_BED[i] / 16.0)) < _flat(pos(), fh.in_hall(FROM_HIS_BED[at] / 16.0)):
			at = i
	for i in range(at, FROM_HIS_BED.size()):
		await walk_keys(fh.in_hall(FROM_HIS_BED[i] / 16.0), 0.35, 12.0, false)
	if pos().y > float(e["floor_y"]) + 1.5:
		print("  STILL UPSTAIRS at %s" % pos())
		return
	for off: float in [-1.0, 2.5]:
		await walk_keys((e["door"] as Vector3) + (e["out_dir"] as Vector3) * off, 0.3, 12.0, false)
	if (pos() - (e["door"] as Vector3)).dot(e["out_dir"]) < 0.5:
		print("  STILL IN THE HALL at %s: %s" % [pos(), prompt()])


## Walks to a target by keys and turns to face it: straight on first; where a house or a wall stops him, back to the
## green and out by the road that faces the target, as a player finds his way round town. Bounded.
func _go(to: Vector3, stop := 2.2) -> float:
	var from := pos()
	var left := await _by_the_streets(to, stop)        # round what he sees standing in the way
	if left > stop + 0.6 and not v._is_any_modal_open():
		left = await walk_keys(to, stop, 60.0)         # straight on; at the first wall, his own way back if it leads there
	if left > stop + 0.6 and not v._is_any_modal_open() and await _retrace(to):
		left = _flat(pos(), to)
	if left > stop:
		left = await seek(to, stop, maxf(25.0, from.distance_to(to) * 0.6))
	if left > stop + 0.6:
		# caught on something: back out the way he came, then the road mouth nearest him (a yard or a back lane opens
		# on a road), then the green
		await walk_keys(from, 1.0, 8.0)
		var via: Array = []
		var me := pos()
		if Vector2(me.x - GREEN.x, me.z - GREEN.z).length() > 32.0:
			var best := ROAD_E
			for r: Vector3 in [ROAD_W, ROAD_E, ROAD_N, ROAD_S]:
				if me.distance_to(r) < me.distance_to(best):
					best = r
			via.append(best)
		via.append(GREEN)
		var dir := Vector2(to.x - GREEN.x, to.z - GREEN.z)
		if dir.length() > 40.0:                        # out of town: the one road that faces the target
			var out := ROAD_S
			var best_dot := -2.0
			for r: Vector3 in [ROAD_W, ROAD_E, ROAD_N, ROAD_S]:
				var dd := Vector2(r.x - GREEN.x, r.z - GREEN.z).normalized().dot(dir.normalized())
				if dd > best_dot:
					best_dot = dd
					out = r
			via.append(out)
		for w: Vector3 in via:
			await seek(w, 3.0, 60.0)
		left = await seek(to, stop, 90.0)
	look_at(to)
	await frames(3)
	return left


## "[E] Rest at the Tavern" is offered this far out of the door (test_flagon_door FD11).
const REST_OUT_M := 2.4


## A night at the Sunken Flagon: walk to its forecourt, look away from the door, E (the game's own way to sleep).
## Returns the Chronicle minutes it moved.
var want_span := ""                                    # the hours the goal line names for later today ("" = none)


func sleep_flagon(why := "") -> int:
	if want_span != "":                                # a meeting later today: no room till dawn, the wait key into its hours
		await close_all()
		var t0w := chron()
		var w := await wait_key()
		step("wait for the hours " + why, "wait key: %s; clock +%d min" % [w, chron() - t0w])
		return chron() - t0w
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	await close_all()
	await go(door + od * REST_OUT_M, 0.8)
	look_at(door + od * 8.0)
	await frames(3)
	if FlagonDoor.of(v).own_hall():      # a journey of the town's own hall: the bed is asked for at the bar
		await LJ.stand_for_rest(tree, v)
	# someone standing on the forecourt takes the E ("[E] Talk to ..."): a step aside until the HUD offers the rest
	var side := od.cross(Vector3.UP).normalized()
	for off: Vector3 in [Vector3.ZERO, side * 2.5, -side * 2.5, od * 1.5, side * 2.5 + od * 1.5, -side * 2.5 + od * 1.5]:
		if FlagonDoor.of(v).own_hall():
			break
		if off != Vector3.ZERO:
			await walk_keys(door + od * REST_OUT_M + off, 0.5, 4.0)
			look_at(door + od * 8.0 + off)
			await frames(4)
		if prompt() == "" or prompt().contains("Rest"):
			break
	var t0 := chron()
	var pr := prompt()
	await key(KEY_E)
	await frames(10)
	await _answer_inn()
	var took := chron() - t0
	if took <= 0 and purse() < 24:
		await work_forge()                             # no room without the coin: a shift at the forge, then the night
		await go(door + od * REST_OUT_M, 0.8)
		look_at(door + od * 8.0)
		await frames(3)
		await key(KEY_E)
		await frames(10)
		await _answer_inn()
		took = chron() - t0
	if took <= 0:
		# the forecourt offered no room (a townsman on the spot, or the inn's hours): the wait key passes the time
		await close_all()
		var w := await wait_key()
		took = chron() - t0
		why += " (wait key: %s)" % w
	step("sleep at the Flagon (E on the forecourt) " + why, "HUD said '%s'; clock +%d min; %s" % [pr, took, v.hud.get(&"_status_toast_lbl").text.left(120) if v.hud.get(&"_status_toast_lbl") != null else ""])
	await close_all()
	await idle(2.5)                                    # he wakes and looks about him: the stories look at the clock once a second, the goal line is written twice
	await down_and_out()
	return took


## The way up to the rooms of the town's own hall, in sixteenths of a metre of the hall, from the stair's foot to his own door and room.
const UPSTAIRS: Array[Vector3] = [Vector3(-84, 0, 44), Vector3(-84, 60, -52), Vector3(-66, 60, -46), Vector3(-62, 60, 4),
	Vector3(56, 60, 4), Vector3(56, 60, 28)]


## He woke in his room over the hall: down the stair by W, as a player goes (test_night_in_the_hall NH3), and out at the door. Nothing
## to do where he wakes below. Every walk of the next days ended in that room until 1 January (GT3, test_pleas_left).
func down_and_out() -> void:
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	if not FlagonDoor.of(v).own_hall() or pos().y - float(e["floor_y"]) < 1.5 or (pos() - door).dot(od) > 0.0:
		return
	await LJ.read_first(tree, v)
	for i in range(UPSTAIRS.size() - 1, -1, -1):
		await walk_keys(FlagonHall.of(v).in_hall(UPSTAIRS[i] / 16.0), 0.35, 12.0)
	await walk_keys(door - od * 1.2, 0.5, 15.0)
	await walk_keys(door + od * 2.5, 0.8, 8.0)
	step("down the stair and out", "at %s, the door at %s" % [pos().snappedf(0.1), door.snappedf(0.1)])


## Passes time by the wait key (lane N, `rest_wait`, N by default): opens the wait card anywhere out of a fight and
## clicks the longest wait offered (first light, dusk, midday, an hour). Returns the chosen id ("" if none).
func wait_key() -> String:
	await key(KEY_N)
	await frames(8)
	var order: Array = ["wait_dawn", "wait_dusk", "wait_midday", "wait_hour"]
	if want_span != "":
		# the goal line names hours later today: the wait that lands in them, else an hour at a time
		order = ["wait_hour"]
		var now := chron()
		for o: Dictionary in ValleyRest.wait_options(now):
			if StoryEngine.hour_in(want_span, float(posmod(now + int(o["minutes"]), 1440)) / 60.0 + 0.1):
				order = [String(o["id"]), "wait_hour"]
				break
	order.push_front("wait_meeting")
	var chose := await _press_rest(order)
	await LJ.through_night(tree, v)          # lane N: a night waited out in the open may be broken
	await idle(2.5)                          # as after a night (sleep_flagon)
	return chose


## The inn asks first (lane N, ValleyRest): by night a room until first light, by day a wait in the common room
## until dusk. Clicks the room when it is offered and enabled; by day waits until dusk, then asks again for the room.
func _answer_inn() -> void:
	for _round in 2:
		var chose := await _press_rest(["wait_meeting", "sleep", "wait_dusk"])
		if chose != "wait_dusk":
			return
		await frames(6)
		await key(KEY_E)
		await frames(10)


func _press_rest(ids: Array) -> String:
	var r := ValleyRest.of(v)
	var c: Object = r.get(&"_card") if r != null else null
	if c == null or not bool(c.call(&"is_open")):
		return ""
	for id: String in ids:
		for i in 12:
			var b: Button = c.call(&"choice_button_at", i) as Button
			if b != null and b.visible and not b.disabled and String(b.get_meta(&"choice_id", "")) == id:
				keys_used["click"] = int(keys_used.get("click", 0)) + 1
				b.pressed.emit()
				await frames(10)
				return id
	return ""


func quick_save_load() -> bool:
	await key(KEY_F5)
	await frames(10)
	step("quick save (F5)", v.hud.get(&"_status_toast_lbl").text.left(120) if v.hud.get(&"_status_toast_lbl") != null else "")
	await key(KEY_F9)
	await frames(30)
	v = launcher.get(&"active_world") as LivingValley
	step("quick load (F9)", v.hud.get(&"_status_toast_lbl").text.left(120) if v != null and v.hud.get(&"_status_toast_lbl") != null else "no valley")
	return v != null and v.session != null


# ------------------------------------------------------------------ the log

func step(action: String, result := "") -> void:
	steps += 1
	if v != null and is_instance_valid(v) and v.session != null:
		note_came()
	var p := pos() if v != null and v.player_actor != null else Vector3.ZERO
	print("  STEP %d [%s %d MB] (%d,%d) %s => %s | goal '%s' | prompt '%s'" % [steps, clock_str() if v != null and v.session != null else "-", OS.get_static_memory_usage() / 1048576, roundi(p.x), roundi(p.z),
		action, result, goal() if v != null else "", prompt() if v != null else ""])


## A moment the player would not know where to go: what was on screen and what was missing.
func lost_here(stage: String, missing: String) -> void:
	for r: Dictionary in lost:
		if String(r["missing"]) == missing:
			r["times"] = int(r.get("times", 1)) + 1
			return
	# graded, not chosen by: was there a meeting or a lead the player could have gone to (the engine's view)?
	var due := false
	var e := StoryEngine.of(v.session)
	if e != null:
		for r: Dictionary in e.runs(v.local_slot).values():
			if String(r.get("state", "")) in ["lead", "active"]:
				due = true
	var row := {"due": due, "step": steps, "stage": stage, "goal": goal(), "prompt": prompt(), "pins": pins().map(func(x: Dictionary) -> String: return String(x["label"])),
		"compass_goal": compass_has_goal(), "missing": missing}
	lost.append(row)
	print("  LOST at step %d (%s): %s | on screen: %s" % [steps, stage, missing, str(row).left(400)])
	# why, for whoever reads the log: what the stories offer here now, what the key would take, whether he is free to press it
	var vs: Object = ValleyLife.of(v).provider("stories")
	if vs != null:
		print("    offered %s | the key takes %s | page open %s, held %s, seated '%s', he at %s, hour %.1f" % [str(vs.call(&"interact_candidates", v, pos(), Vector3.FORWARD)).left(300), str(v.interact_target()).left(200),
			v._is_any_modal_open(), v.world.is_held(v.player_actor), v.player_actor.sitting, pos(), e.hour() if e != null else -1.0])


# ------------------------------------------------------------------ playing a line

var alongs := 0                                       # how often he went along with a line's people instead of waiting in town
var came_days := {}                                    # day -> which systems came to him of themselves (noted at every step)


## The open card's subtitle names the line; a lead's card too.
func card_line_title() -> String:
	return String(card_spec().get("subtitle", ""))


## The journal's state of a line as the J screen shows it (Active / Settled / set aside): "active" | "completed" |
## "moot" | "" (not in the journal).
func journal_state(line_id: String) -> String:
	var acc: Dictionary = (v.session.quest_log.ensure_slot(v.local_slot) as Dictionary).get("accepted", {})
	return String((acc.get("story:" + line_id, {}) as Dictionary).get("status", ""))


## Presses buttons on the open card: for our line the first id of `want` that is on the card and enabled (else the
## first enabled that is not in `avoid`); for another line's lead, its refusal. Up to `depth` presses; returns the ids
## pressed.
func answer_card(title: String, want: Array, avoid: Array, depth := 4) -> Array:
	var pressed: Array = []
	for _d in depth:
		if not card_open():
			break
		var ids := card_enabled()
		var sub := card_line_title()
		var ours := sub.begins_with(title) or String(card_spec().get("title", "")) == title
		var pick := ""
		if ids.size() == 1:
			pick = ids[0]                                    # "Go": the card has said its piece
		elif not ours:
			for id: String in ids:
				if id in ["refuse", "no"]:
					pick = id
		elif chooser.is_valid():
			pick = String(chooser.call(ids))
		else:
			for w: String in want:
				if w in ids:
					pick = w
					break
			if pick == "":
				for id: String in ids:
					if not (id in avoid) and id != "close" and id != "story:leave":
						pick = id
						break
		if pick == "":
			pick = "close"
		var before := card_line()
		var ok := await press_card(pick)
		if pick == "story:along":
			alongs += 1
		while ValleyPassage.is_running(v):               # the days pass behind the card
			await frames(1)
		await frames(6)
		step("click '%s' of %s on '%s'" % [pick, str(ids), sub], "ok=%s; the card said: %s; now: %s" % [str(ok), before.left(200), card_line().left(300)])
		pressed.append(pick)
		if not ok:
			break
	await close_all()
	return pressed


## The work he has said he will do with his own hands: he goes to the pin, to each piece he sees lying there, and does it with E.
## False when there is none, or when a piece could not be done (said as lost).
func do_work(line_id: String) -> bool:
	var vs: ValleyStories = ValleyLife.of(v).provider(ValleyStories.NAME)
	var any := false
	for _i in 12:
		var mine: Array = vs.works(v).filter(func(w: Dictionary) -> bool: return String(w["line"]) == line_id)
		if mine.is_empty():
			return any
		var q: Vector3 = mine[0]["pos"][0]
		await close_all()
		var left := await go(q, 1.4)
		var ask := String(StoryEngine.hands_of(StoryEngine.of(v.session).run_of(v.local_slot, line_id)).get("prompt", "")).trim_prefix("[@interact] ")
		var pr := await find_prompt(q, ask)
		step("the work: %s" % ask, "%.1f m short; HUD prompt '%s'; goal '%s'" % [left, pr, goal().left(120)])
		if not pr.contains(ask):
			lost_here("due, the work", "a piece of the work cannot be done at %s" % q)
			return false
		await key(KEY_E)
		await frames(8)
		any = true
	return any


## Plays one line from wherever it stands to an ending, by what is on screen. `line_id` is used only to read the
## journal's Active/Settled state (the J screen); `title` is the words the cards and pins carry. Returns
## {ending, iterations, walks, sleeps, days}.
func play_line(line_id: String, title: String, want: Array, avoid: Array, max_iter := 80, save_after_stage := -1, max_asks := 0) -> Dictionary:
	var asks := 0
	var walks := 0
	var sleeps := 0
	var meetings := 0
	var d0 := day()
	var saved := false
	for it in max_iter:
		if journal_state(line_id) in ["completed", "moot"]:
			break
		if save_after_stage >= 0 and meetings >= save_after_stage and not saved:
			saved = await quick_save_load()
		if sit_out:
			sit_out = false
			sleeps += 1
			await sleep_flagon("(he lets the days run out)")
			continue
		if await do_work(line_id):
			meetings += 1
			await answer_card(title, want, avoid)
			await idle(1.5)
			continue
		var t := read_target_for(title)
		if t.is_empty():
			lost_here("iter %d" % it, "no pin or goal line says where %s goes on" % title)
			# the goal line says "or ask at the Flagon": he asks the innkeeper for work; if she has nothing, a night
			if asks < max_asks:
				asks += 1
				if _named_somebody(await ask_innkeeper(title)):
					continue
			sleeps += 1
			await sleep_flagon("(nothing on screen to follow)")
			continue
		if String(t.get("why", "")).begins_with("another story's lead") and asks < max_asks:
			asks += 1                        # not the matter he is after: he asks Marta who else, instead of walking there to say no
			await ask_innkeeper(title)
			if not lead_named(title).is_empty():
				continue
			t = read_target_for(title)
			if t.is_empty():
				continue
		await close_all()
		var g0 := goal()
		if not g0.begins_with(title) and String(t["label"]).get_slice(" (", 0).contains(", "):
			g0 = title + ": " + String(t["label"])      # the guided road holds the goal line: the pin says when
		var off_hours := false                       # the goal line's hours ("after dark") and the clock on screen disagree
		want_span = ""
		if g0.begins_with(title):
			var keys: Dictionary = StoryEngine.hours_spans()
			for sid: Variant in keys.keys():
				var sp: Variant = keys[sid]
				if sp is Dictionary and String((sp as Dictionary).get("when", "")) != "" and g0.contains(", " + String((sp as Dictionary)["when"])):
					off_hours = not StoryEngine.hour_in(String(sid), float(posmod(chron(), 1440)) / 60.0 + 0.75)
					if off_hours and not g0.contains(", tomorrow") and RegEx.create_from_string(", in \\d+ (days|sleeps)").search(g0) == null:
						want_span = String(sid)      # today, later: wait into those hours, not past them
		if g0.begins_with(title) and (off_hours or g0.contains(", tomorrow") or RegEx.create_from_string(", in \\d+ (days|sleeps)").search(g0) != null):
			var hr := posmod(chron(), 1440) / 60
			if forge_day != day() and hr >= 6 and hr < 17:
				await work_forge()                   # the day's shift: a room's coin, and the hours pass
				continue
			sleeps += 1                              # the goal line says the meeting is days off: a night
			await sleep_flagon("(the goal line says when: '%s')" % g0.left(90))
			continue
		var left := await go(t["pos"], 2.2)
		walks += 1
		var who := String(t["label"]).get_slice(" (", 0).get_slice(", ", 0).replace(" asks for you", "").strip_edges()
		var pr := await find_prompt(t["pos"], who)
		step("walk to %s" % String(t["label"]), "%s; %.1f m short; HUD prompt '%s'" % [String(t["why"]), left, pr])
		# a meeting with no person in it ("the den in the hills, at dusk"): the pin names a place, the HUD what to do there
		var a_place := who.begins_with("the ") and pr.begins_with("[") and not (pr.contains("Speak with") or pr.contains("Talk to"))
		if pr.contains(who) or a_place:
			await key(KEY_E)
			await frames(8)
			if card_open():
				meetings += 1
				step("E on '%s'" % pr, card_line())
				await answer_card(title, want, avoid)
				await idle(1.5)                      # a reader's moment: the journal and the goal line catch up
				continue
		# nobody there: the goal line or the pin should say when; a night at the Flagon passes the time
		var g := goal()
		var said_when := g.contains("tomorrow") or g.contains(" days")
		for sp: Variant in StoryEngine.hours_spans().values():
			if sp is Dictionary and String((sp as Dictionary).get("when", "")) != "" and g.contains(String((sp as Dictionary)["when"])):
				said_when = true                         # "after dark", "by day": the hours, read off the goal line's words
		if not said_when and g.begins_with(title):
			lost_here("iter %d" % it, "at the pin '%s' nobody is there and the goal line does not say when" % String(t["label"]))
		var hr2 := posmod(chron(), 1440) / 60
		if forge_day != day() and hr2 >= 6 and hr2 < 17 and purse() < 60:
			await work_forge()
			continue
		sleeps += 1
		await sleep_flagon("(waiting: '%s')" % g.left(80))
	if save_after_stage >= 0 and meetings >= save_after_stage and not saved:      # ended before there was a middle (Eleven Names, burned): then the ending goes through the save
		saved = await quick_save_load()
	return {"ending": journal_state(line_id), "iterations": steps, "walks": walks, "sleeps": sleeps, "asks": asks, "meetings": meetings, "days": day() - d0, "saved": saved}


# ------------------------------------------------------------------ living on after it

## Lives `days` days on in the same journey after an ending, by keys: greets whoever is about on the green, morning and
## afternoon; the second day goes and looks at what the ending left (nobody sends him: he passes its place); the third
## listens to the singer; goes to the one who "has a word for you" when the map says so; sleeps at the Flagon. Every word he
## is told is printed (LIVED) and returned: {said: [{day, who, kind, text}], mark, morning, after, song}.
func live_on(title: String, mark: Dictionary, days := 8) -> Dictionary:
	want_span = ""
	var out := {"said": [], "mark": "", "morning": "", "after": "", "song": ""}
	var d0 := day()
	while day() - d0 <= days:
		var today := day()
		await _hour_to(9.0)
		if day() - d0 >= 1 and out["mark"] == "" and not mark.is_empty():
			out["mark"] = await _look_at(mark["pos"], String(mark["prompt"]))
			_lived("sees", String(mark["prompt"]), String(out["mark"]))
		if day() - d0 >= 2 and out["song"] == "":
			out["song"] = await _look_at(ValleyStories.anchor_pos("singer"), "singer")
			_lived("the singer", "", String(out["song"]))
		if out["after"] == "":
			var word := await _hear_after_now(title)
			if word != "":
				out["morning" if day() - d0 < StoryEngine.AFTER_DAYS else "after"] = word
		for _k in 2:
			for l: Dictionary in await greet():
				l["day"] = day() - d0
				(out["said"] as Array).append(l)
			await _hour_to(15.0)
		if day() - d0 >= 7 and out["after"] != "":
			break                                      # a week has gone by, and he has heard them all
		if day() == today:
			await sleep_flagon("(lives on, day %d after the ending)" % (day() - d0))
		if day() == today:                             # the wait key landed before midnight
			await close_all()
			await wait_key()
	return out


func _lived(who: String, what: String, text: String) -> void:
	print("  LIVED %s %s %s: %s" % [clock_str(), who, what, text.replace("\n", " ")])


## Which of the three systems that come of themselves (OneVoice) came to him today, for the grading.
func note_came() -> void:
	came_days[day()] = ["stories", "matters", "onward"].filter(func(w: String) -> bool: return OneVoice.came(v, w))


## The wait key until the clock says `to` or later today.
func _hour_to(to: float) -> void:
	for _i in 12:
		var h := float(posmod(chron(), 1440)) / 60.0
		if h >= to - 0.2:
			return
		await close_all()
		await key(KEY_N)
		await frames(8)
		if await _press_rest(["wait_hour"]) == "":
			return


## Walks to a thing, looks for the prompt that names it, E, reads the card, "Go". "" when there was none.
func _look_at(at: Vector3, words: String) -> String:
	await close_all()
	await go(at, 1.6)
	var pr := await find_prompt(at, words)
	step("walk to look: %s" % words, "HUD prompt '%s'" % pr)
	if not pr.contains(words):
		return ""
	await key(KEY_E)
	await frames(8)
	var said := card_line() if card_open() else ""
	await press_card("close")
	await close_all()
	return said


## Greets one of the townspeople he sees out of doors (not the last six again). What was said beyond the greeting:
## [{who, kind, text}] of the lines the three systems added.
var _greeted: Array = []


func greet() -> Array:
	var best := 60.0
	var who := ""
	for a: ValleyResidents.Agent in v.ai_director.residents.agents:
		if not (a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]) or a.age == "child" or a.key in _greeted.slice(-6) \
				or a.pos.distance_to(FlagonDoor.of(v).entry()["door"]) < 9.0:
			continue
		var d := _flat(a.pos, pos())
		if d < best:
			best = d
			who = a.key
	if who == "":
		return []
	_greeted.append(who)
	var out: Array = []
	for _try in 2:                                        # he may have walked on meanwhile
		await go(v.ai_director.residents.agent(who).pos, 1.6)
		look_at(v.ai_director.residents.agent(who).pos)
		await frames(4)
		if prompt().contains("Talk") or prompt().contains("Hear"):
			break
	if prompt().contains("Talk") or prompt().contains("Hear"):
		await key(KEY_E)
		await frames(6)
		var talk := ValleyTalk.of(v)
		for l: Dictionary in talk.last_response.get("lines", []) if talk.is_open() else []:
			if String(l.get("kind", "")) in ["stories", "onward", "matters"]:
				out.append({"who": who, "kind": String(l["kind"]), "text": String(l["text"])})
				_lived(who, "(%s)" % l["kind"], String(l["text"]))
	await close_all()
	return out


## Passes the nights until the map says so, and hears it. "" when nobody came in sixteen nights.
func hear_after(title: String) -> String:
	want_span = ""
	for _n in 16:
		var said := await _hear_after_now(title)
		if said != "":
			return said
		await sleep_flagon("(a week after the ending)")
	lost_here("after", "nobody had a word about it")
	return ""


## If the map says "X has a word for you (title)": goes there, hears it. The words on the card, or "".
## The morning after a world's own story: slept through, told, found by its pin, heard on a card, and then nobody asks again.
func morning_after(line: String, title: String) -> Dictionary:
	await close_all()
	for _n in 2:
		if StoryEngine.of(v.session).day <= int(StoryEngine.of(v.session).run_of(v.local_slot, line)["ended"]):   # the Chronicle's days, both
			await sleep_flagon("(to the morning after)")
			await close_all()
	var e := StoryEngine.of(v.session)
	var run := e.run_of(v.local_slot, line)
	await _hour_to(9.0)
	await idle(3.0)
	var waits := String(run.get("morning", ""))
	var want := e.fmt(v.local_slot, run, String(StoryEngine.after_of(run, "morning").get("body", "?")))
	var said := await _hear_after_now(title)
	await close_all()
	await idle(2.0)
	var again := await _hear_after_now(title)
	return {"ok": waits == "waiting" and e.day == int(run["ended"]) + 1 and said.replace("\n", " ").contains(want.left(60)) and String(run.get("morning", "")) == "met" and again == "",
		"ending": run["ending"], "waits": waits, "day": e.day, "ended": run["ended"], "want": want.left(120), "said": said.left(300), "again": again.left(80)}


func _hear_after_now(title: String) -> String:
	for p: Dictionary in pins():
		var lbl := String(p["label"])
		if not lbl.ends_with("has a word for you (" + title + ")"):
			continue
		var said := await _look_at(Vector3(float(p["x"]), 0.0, float(p["z"])), lbl.get_slice(" has a word", 0))
		_lived(lbl.get_slice(" has a word", 0), "(after it)", said)
		return said
	return ""


## At a pin, the HUD prompt that names `who`: as found, else after a step round the spot (four sides, 1.6 m out), as a
## player turns about looking for the one he came for. Returns the prompt last seen.
func find_prompt(at: Vector3, who: String) -> String:
	var pr := prompt()
	if pr.contains(who):
		return pr
	for ang: float in [0.0, PI * 0.5, PI, PI * 1.5]:
		var spot := at + Vector3(cos(ang), 0.0, sin(ang)) * 1.6
		await walk_keys(spot, 0.6, 4.0)
		look_at(at)
		await frames(4)
		pr = prompt()
		if pr.contains(who):
			return pr
	return pr


## The target for our line: a pin that carries its title and whose person the goal line names; else a pin that
## carries its title (the goal line was about something else: noted as a gap); else a lead's pin.
func read_target_for(title: String) -> Dictionary:
	var g := goal()
	var mine: Array = []
	var leads: Array = []
	for p: Dictionary in pins():
		var lbl := String(p["label"])
		var row := {"pos": Vector3(float(p["x"]), 0.0, float(p["z"])), "label": lbl}
		if lbl.ends_with("(" + title + ")"):
			if lbl.contains("asks for you"):
				leads.append(row)
				continue
			var who := lbl.get_slice(" (", 0).get_slice(", ", 0).strip_edges()
			if g.contains(who):
				row["why"] = "the goal line names %s; the map pin '%s'" % [who, lbl]
				return row
			mine.append(row)
		elif lbl.contains("asks for you"):
			leads.append(row)
	if not mine.is_empty():
		var row: Dictionary = mine[0]
		row["why"] = "only the map pin '%s' (the goal line says '%s')" % [String(row["label"]), g.left(80)]
		var who_when := String(row["label"]).trim_suffix("(" + title + ")")
		if who_when.contains(", "):                       # not yet: the pin says when, and the road may keep the goal line
			lost_here("pin only", "the goal line does not name the next meeting of %s; only the map pin does" % title)
		else:
			lost_here("due, pin only", "%s is due and the goal line says something else" % title)
		return row
	# a lead of our line first, else any lead (its card will be turned down)
	for r: Dictionary in leads:
		if String(r["label"]).ends_with("(" + title + ")"):
			r["why"] = "the lead's map pin '%s'" % String(r["label"])
			return r
	if not leads.is_empty():
		var r: Dictionary = leads[0]
		r["why"] = "another story's lead on the map '%s' (to say no to it)" % String(r["label"])
		return r
	return {}


## A shift at the forge (the HUD's "[E] Work at the Smithy" along the smithy's front): the game's own way to earn a
## room, and six hours of the day gone. Returns the coin earned.
var forge_day := -1


func work_forge() -> int:
	var sm: Vector3 = v.world.world_pos(Vector3(v.world.anchors.smithy_yard))
	await go(sm, 1.4)
	var pr := prompt()
	if not pr.contains("Smithy"):
		for k in 8:
			var ang := TAU * float(k) / 8.0
			await walk_keys(sm + Vector3(cos(ang), 0.0, sin(ang)) * 2.5, 0.6, 4.0)
			await frames(4)
			pr = prompt()
			if pr.contains("Smithy"):
				break
	var p0 := purse()
	var t0 := chron()
	if pr.contains("Smithy"):
		await key(KEY_E)
		await frames(8)
	step("a shift at the forge", "HUD said '%s'; purse %d -> %d; clock +%d min; %s" % [pr, p0, purse(), chron() - t0,
		v.hud.get(&"_status_toast_lbl").text.left(100) if v.hud.get(&"_status_toast_lbl") != null else ""])
	forge_day = day()                                  # tried today (the smith takes one shift a day)
	await close_all()
	return purse() - p0


## "Anyone need a hand?" at the innkeeper (the first hour's way in, MQ night), as the goal line has it ("or ask at the
## Flagon"): in through the Flagon's open door by W, over to Marta at her bar, E when the HUD names her, the row clicked,
## her answer read, "Farewell" clicked, and back out by the door. Returns what she said ("" when the talk did not open).
func ask_innkeeper(title := "") -> String:
	var said := ""
	await close_all()
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	await go(door + od * 3.0, 0.8)
	await _hold_w(func() -> bool: return String(launcher.get(&"active_scene_id")) == "inn", func() -> void: look_at(door - od * 3.0), 12.0)
	var t0 := Time.get_ticks_msec()
	while String(launcher.get(&"active_scene_id")) != "inn" and Time.get_ticks_msec() - t0 < 60000:
		await frames(1)
	var inn: Node = launcher.get(&"active_world") as Node
	if String(launcher.get(&"active_scene_id")) != "inn" or inn == null:
		step("walk in at the Flagon's door", "still outside (HUD '%s')" % prompt())
		return ""
	t0 = Time.get_ticks_msec()
	while bool(inn.get(&"bubble").get(&"people_hold")) and Time.get_ticks_msec() - t0 < 60000:
		await tree.physics_frame
	await frames(20)
	var pc: PlayerController = inn.get(&"pc")
	var store: Object = inn.get(&"bubble").get(&"store")
	var marta := int(store.call(&"person_by_key", &"marta"))
	var her: Node3D = (inn.get(&"bubble").get(&"npcs") as Dictionary).get(marta) as Node3D
	var seen := func() -> bool:
		var it: Dictionary = inn.call(&"interaction")
		return String(it.get("kind", "")) == "npc" and int(it.get("id", 0)) == marta
	await _hold_w(seen, func() -> void: _face_in(pc, her.global_position), 25.0)
	if bool(seen.call()):
		await key(KEY_E)
		await frames(20)
	var panel: Node = inn.get(&"panel") as Node
	var clicked := false
	if panel != null and bool(panel.get(&"visible")):
		var before := screen_words(panel)
		for again in 8:                                # asked again she names somebody else, until it is the matter he came for
			for b: Button in panel.call(&"choice_buttons"):
				if String(b.get_meta(&"choice_id", "")) == ValleyStories.ASK_ID and not b.disabled:
					keys_used["click"] = int(keys_used.get("click", 0)) + 1
					b.pressed.emit()                   # "Anyone need a hand?", clicked
					clicked = true
					break
			await frames(20)
			if title == "" or not clicked or not lead_named(title).is_empty():
				break
		var after := screen_words(panel)
		for w: String in after.split(" | "):
			if not before.contains(w) and not w.begins_with("["):
				said += w + " "
		for b2: Button in panel.call(&"choice_buttons"):
			if String(b2.get_meta(&"choice_id", "")) == "farewell" and not b2.disabled:
				b2.pressed.emit()
				break
		await frames(20)
	step("in at the Flagon's door; E on Marta; click 'Anyone need a hand?'", "talk open %s, row %s; she says: %s" % [str(panel != null), str(clicked), said])
	var out_at: Vector3 = inn.call(&"vpos", preload("res://scenes/inn/inn_evening.gd").SPAWN_V)
	var at_door := func() -> bool: return String((inn.call(&"interaction") as Dictionary).get("kind", "")) == "flagon_exit"
	for attempt in 8:                                  # somebody in the way, or at his elbow: he tries again, as anyone would
		await _hold_w(func() -> bool: return Vector2(pc.actor.global_position.x - out_at.x, pc.actor.global_position.z - out_at.z).length() < 0.8, func() -> void: _face_in(pc, out_at), 25.0)
		for turn in 8:
			if bool(at_door.call()):
				break
			pc.cam_yaw = TAU * float(turn) / 8.0           # turns about at the threshold
			await frames(6)
		if bool(at_door.call()):
			await key(KEY_E)
			break
		print("  INN no way out yet (try %d): %.1f m from the door at %s, HUD kind '%s', panel open %s, seated %s, physics %s" % [attempt + 1, _flat(pc.actor.global_position, out_at), pc.actor.global_position, String((inn.call(&"interaction") as Dictionary).get("kind", "")),
			panel != null and bool(panel.get(&"visible")), str(inn.get(&"seated")), pc.is_physics_processing()])
		await idle(1.0)
		var me: Vector3 = pc.actor.global_position         # a guest or a bench in the straight line: round it, one side and then the other
		var ahead := Vector3(out_at.x - me.x, 0.0, out_at.z - me.z).normalized()
		var by := me + ahead.rotated(Vector3.UP, (1.0 if attempt % 2 == 0 else -1.0) * 1.2) * (1.2 + 0.6 * attempt)
		await _hold_w(func() -> bool: return Vector2(pc.actor.global_position.x - by.x, pc.actor.global_position.z - by.z).length() < 0.3, func() -> void: _face_in(pc, by), 2.5)
	t0 = Time.get_ticks_msec()
	while String(launcher.get(&"active_scene_id")) != "valley" and Time.get_ticks_msec() - t0 < 60000:
		await frames(1)
	await frames(30)
	var back := launcher.get(&"active_world") as LivingValley
	if back != null:
		v = back
	step("out by the Flagon's door", "in the valley %s" % str(back != null))
	await idle(1.5)
	return said


static func _named_somebody(said: String) -> bool:
	return said.contains("asking after") or said.contains("was asking too")


## The map's pin for a lead of `title`, {} when nobody has one for him: read off the parked valley's map while he is inside.
func lead_named(title: String) -> Dictionary:
	for p: Dictionary in pins():
		if String(p["label"]).contains("asks for you") and String(p["label"]).ends_with("(%s)" % title):
			return p
	return {}


func _face_in(pc: PlayerController, to: Vector3) -> void:
	var d := to - pc.actor.global_position
	pc.cam_yaw = atan2(-d.x, -d.z)


## Holds W until `done` or `max_s`, turning by `aim` each frame; stuck for a second, steps off to one side and the other.
func _hold_w(done: Callable, aim: Callable, max_s: float) -> void:
	var t0 := Time.get_ticks_msec()
	var side := 0
	var mark := Vector3.INF
	var mark_t := t0
	Input.action_press(&"move_forward")
	while not bool(done.call()) and Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		if String(launcher.get(&"active_scene_id")) == "":
			break
		aim.call()
		await tree.physics_frame
		var w: Node = launcher.get(&"active_world") as Node
		if w == null or not is_instance_valid(w):
			continue
		var a: Node3D = (w.get(&"pc") as PlayerController).actor if w.get(&"pc") is PlayerController else w.get(&"player_actor") as Node3D
		if a == null:
			continue
		if mark == Vector3.INF or a.global_position.distance_to(mark) > 0.4:
			mark = a.global_position
			mark_t = Time.get_ticks_msec()
		elif Time.get_ticks_msec() - mark_t > 1000:
			side += 1
			var act: StringName = &"move_left" if side % 2 == 0 else &"move_right"
			Input.action_press(act)
			var t1 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t1 < 700 + 300 * (side / 2):
				aim.call()
				await tree.physics_frame
			Input.action_release(act)
			mark = Vector3.INF
	Input.action_release(&"move_forward")
	await frames(2)
