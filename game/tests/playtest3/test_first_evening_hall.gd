extends SceneTree
## 29 December: the first evening in the town's own Flagon, by keys, from New Journey to the first morning.
##   EH1  New Journey by the title's own buttons: the goal names the Flagon; W takes him through the open door into the hall,
##        the arrival is counted, and it is the same valley: no card, no second scene
##   EH2  Marta calls to him by herself, her talk opens on her own scene and holds its rows only (six at most); by the number keys he
##        hears of Wilkin, says that he will go, and the pop-up, the journal and the aim follow
##   EH3  E at the dice and at the singer's barrel opens their cards, in the hall
##   EH4  F5 and F9 in the hall after each step: he stands in the hall, the step is the one he had, the hall is his still
##   EH5  the bed is asked for at the bar; the night passes, and in the morning the aim is Ser Aldric in his yard
## With a window it keeps a picture of each moment: -- shots=<folder>
##   godot --headless --path game --script res://tests/playtest3/test_first_evening_hall.gd

const QP := preload("res://tests/gauges/fun_qa_lib.gd")

var _fails := 0
var _n := 0
var p: Object
var shots := ""


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_n += 1
	_fails += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(900)])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _process(dt: float) -> bool:
	if p != null:
		p.sim_s += dt
	return false


## A picture of this moment, when there is a window to take it from.
func _shot(name: String) -> void:
	if shots == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(shots.path_join(name + ".jpg"), 0.9)


## The driver waits for a state, never for a time: up to `most_s` of play for `is_so`; when it does not come the run ends here, with
## the word for what was missing and a picture, for everything after it would film something else.
func _until(what: String, is_so: Callable, most_s := 30.0) -> bool:
	var t0: float = p.sim_s
	while not bool(is_so.call()):
		if p.sim_s - t0 > most_s:
			await _shot("stuck")
			_ok("STOP", false, "the driver waits for: " + what, [p.goal(), p.panel(), p.hud_prompt(), p.v.player_actor.global_position, _line().current_step_id(0)])
			print("EVENING IN THE HALL: stopped, %d/%d passed" % [_n - _fails, _n])
			OS.remove_logger(p.trap)
			quit(1)
			await create_timer(60.0).timeout
			return false
		await process_frame
	return true


func _real(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(s * 1000.0):
		await process_frame


## `mouse`: he walks and says E by keys, and does everything on a page with the pointer (test_evening_by_mouse).
var mouse := false
var clicked: Array[String] = []

## The pointer moves onto `b`, presses, lets go. What lies under it must be `b` itself, and the pointer free.
func _click(b: Control) -> void:
	var vp := b.get_viewport()
	var w := get_root()
	var was := w.content_scale_mode              # (without a screen the window is two by two, and every click falls beside it)
	if DisplayServer.get_name() == "headless":
		w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	await p.frames(2)
	await _wheel_to(vp, b)
	var at := b.get_global_transform_with_canvas() * (b.size * 0.5)
	await _pointer(vp, at)
	var h := vp.gui_get_hovered_control()
	if h != b or Input.mouse_mode != Input.MOUSE_MODE_VISIBLE and DisplayServer.get_name() != "headless":
		_ok("MOUSE", false, "the pointer is free and on %s" % b.name, [h.get_path() if h != null else "nothing", Input.mouse_mode, at])
	clicked.append(String(b.name))
	await _press(vp, at)
	w.content_scale_mode = was


## A row below the edge of its list is brought into sight as a player does it: the pointer over the list, and the wheel.
func _wheel_to(vp: Viewport, b: Control) -> void:
	var list: Node = b.get_parent()
	while list != null and not list is ScrollContainer:
		list = list.get_parent()
	if list == null:
		return
	var box := (list as Control).get_global_rect()
	for i in 41:
		var mid := b.get_global_rect().get_center().y
		var seen := mid > box.position.y + 4.0 and mid < box.end.y - 4.0
		if seen and i == 0:
			return
		if seen or i == 40:
			_ok("MOUSE", seen, "STOPGAP until PEOPLE's menu of six rows (then this helper goes): %s lay below the edge and the wheel brings it up" % b.name, mid)
			return
		var at := (list as Control).get_global_transform_with_canvas() * (box.size * 0.5)
		await _pointer(vp, at)
		for down: bool in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_WHEEL_DOWN if mid >= box.end.y - 4.0 else MOUSE_BUTTON_WHEEL_UP
			e.pressed = down
			e.factor = 1.0
			e.position = at
			e.global_position = at
			vp.push_input(e, true)
		await p.frames(3)


func _pointer(vp: Viewport, at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	vp.push_input(m, true)
	await p.frames(2)


func _press(vp: Viewport, at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		vp.push_input(e, true)
		await p.frames(2)


## Read and sent away: the road's card by its plaque, the journal's by a click anywhere, or Enter and Esc.
func _put_away() -> void:
	await _real(0.6)
	if not mouse:
		await p.key("ENTER" if _asking() else "ESC")
	elif _asking():
		await _click((ValleyOrientation.of(p.v).get(&"_choice") as RoadChoicePanel).buttons[0])
	else:
		clicked.append("the journal's card")
		await _press(p.v.get_viewport(), Vector2(200, 200))


func _leave_talk(t: ValleyTalk) -> void:
	if not mouse:
		await p.key("ESC")
		return
	var rows: Array = t.panel.call(&"choice_buttons")
	var bye := rows.filter(func(b: Button) -> bool: return String(b.get_meta(&"choice_id", "")) == "farewell")
	await _click(bye[0] if not bye.is_empty() else t.panel._leave)


func _asking() -> bool:
	return ValleyOrientation.is_asking(p.v)


func _in_hall() -> bool:
	return bool(p.v.world.landscape.call(&"in_tavern", p.v.player_actor.global_position))


func _line() -> OrientationLine:
	return ValleyOrientation.of(p.v).line()


## F5, a few steps, F9: the same step, in the same hall.
func _saved_and_back(after: String) -> void:
	var step := _line().current_step_id(0)
	var was: Vector3 = p.v.player_actor.global_position
	await p.key("F5")
	await p.frames(40)
	var before: int = p.v.get_instance_id()
	await p.key("F9")
	await p.frames(30)
	await _until("the valley after the load", func() -> bool:
		var w: Variant = (p.j["launcher"] as RealmLauncher).active_world
		return w is LivingValley and bool((w as LivingValley).get(&"_ready_done")) and FlagonHall.of(w as LivingValley) != null and (before != 0), 60.0)
	await p.frames(120)
	p.v = (p.j["launcher"] as RealmLauncher).active_world as LivingValley
	var now: Vector3 = p.v.player_actor.global_position
	_ok("EH4", FlagonDoor.of(p.v).own_hall() and _in_hall() and _line().current_step_id(0) == step and now.distance_to(was) < 1.5,
		"saved and loaded after %s: the same step, in the hall" % after, [step, _line().current_step_id(0), snappedf(now.distance_to(was), 0.01), str(p.v.get(&"last_quickload_result")).left(160)])


## E at `at`, and which panel opens; closed again.
func _use(at: Vector3, stop: float) -> String:
	var how: String = await p.go(at, stop, false)
	p.look_at(at)
	await p.frames(45)                  # (he stops before it: first_hour.json stands_s)
	var said: String = p.hud_prompt()
	await p.key("E")
	await p.frames(20)
	var got: String = p.panel()
	print("INFO %s | prompt '%s' | opens '%s' %s" % [how, said, got, p.card_ids()])
	await p.close_all()
	return got


## Where `key` is now.
func _where(key: String) -> Vector3:
	if key == ValleyMounts.MASTER_KEY:
		return ValleyMounts.of(p.v).stablemaster_pos()
	var a: ValleyResidents.Agent = p.v.ai_director.residents.agent(key)
	return a.pos if a != null else Vector3.INF


## Up to `key`, and their own scene through by the number keys: `want` in this order, as each is on the page. Pictures are named by `tag`. {how, called, by_itself, pages, said}
func _talk_with(key: String, want: Array, tag: String) -> Dictionary:
	var out := {"open": false, "pages": [], "most": 0, "scene": "", "took": []}
	if _where(key) == Vector3.INF:
		out["why"] = "nobody"
		return out
	var t := ValleyTalk.of(p.v)
	if await p.walk_keys(_where(key), 4.2, 90.0, false) > 5.0 and p.stuck_spots is Array:
		var me: Vector3 = p.v.player_actor.global_position
		var by: Array = p.v.player_actor.get_parent().find_children("*", "RigActor", true, false).filter(func(r: Node3D) -> bool: return r != p.v.player_actor and r.global_position.distance_to(me) < 2.5)
		print("INFO held up on the way to %s at %s by %s" % [tag, me, by.map(func(r: Node3D) -> String: return "%s %s" % [r.name, r.global_position])])
		await _shot(tag + "_held_up")
	out["how"] = await p.go(_where(key), 4.2, false)      # near enough to be called to, too far for the talk to open
	p.look_at(_where(key))
	var called := ""
	for i in 600:
		if i == 150 or i == 300:
			await p.go(_where(key), 2.4, false)
			p.look_at(_where(key))
		if t.is_open():
			break
		if called == "" and t.first.calling(key) != "":
			called = t.first.calling(key)
			await p.frames(20)
			await _shot(tag + "_call")
		await process_frame
	print("INFO %s called: '%s'" % [tag, called])
	if t.is_open() and t.talking_key != key:
		await _leave_talk(t)                             # somebody else had something to say first
	out["prompt"] = p.hud_prompt()
	await _shot(tag + "_first")
	out["called"] = called
	out["words"] = str(t.panel.get(&"_text").text)
	out["by_itself"] = t.is_open()
	if not t.is_open():
		out["how"] = await p.go(_where(key), 1.5, false)
		p.look_at(_where(key))
		await p.frames(20)
		await p.key("E")
		await p.frames(40)
	out.open = t.is_open() and t.talking_key == key
	if not out.open:
		out["why"] = [t.talking_key, p.panel(), _where(key)]
		await p.close_all()
		return out
	var over: Variant = BarkLabel._by_speaker.get(key.hash())
	_ok("CALL", not is_instance_valid(over) or (over as Node).is_queued_for_deletion(), "what %s called out is gone from the air while the talk is open" % tag, called)
	for id: String in want:
		await p.frames(30)
		var menu: Array = t.panel.get(&"_menu")
		var ids := menu.map(func(m: Dictionary) -> String: return String(m.get("id", "")))
		out.pages.append(ids)
		out.most = maxi(int(out.most), ids.size())
		out.scene = String(out.scene) + ("S" if ids.any(func(x: String) -> bool: return x.begins_with(TalkScenes.ROW)) else "-")
		print("INFO she says '%s' | %s" % [str(t.panel.get(&"_text").text).left(400), menu.map(func(m: Dictionary) -> String: return String(m.get("label", "")))])
		await _shot(tag + "_" + id)
		var was: int = str(t.panel.get(&"_text").text).hash()
		var k := ids.find(TalkScenes.ROW + id)
		if k < 0:
			out["missing"] = id
			break
		await _take_row(t, TalkScenes.ROW + id)
		out.took.append(id)
		await _until("her answer to '%s'" % id, func() -> bool: return not t.is_open() or str(t.panel.get(&"_text").text).hash() != was, 5.0)
	await p.frames(30)
	print("INFO last '%s'" % str(t.panel.get(&"_text").text).left(400))
	await _shot(tag + "_last")
	var after := _rows(t)
	for _i in 3:
		if t.is_open():
			await _leave_talk(t)
			await p.frames(20)
	out["after"] = after
	out["closed"] = not t.is_open()
	return out


func _rows(t: ValleyTalk) -> Array:
	return (t.panel.call(&"choice_buttons") as Array).map(func(b: Button) -> String: return String(b.get_meta(&"choice_id", "")))


## A row of a talk as a player takes it: its number, or down to it by the arrow key and Enter where it has none.
func _take_row(t: ValleyTalk, id: String) -> void:
	if not _rows(t).has(id) and t.panel.has_method(&"reach"):
		t.panel.call(&"reach", id)                    # an everyday menu of pages: through its doors
		await p.frames(10)
	await _until("the row " + id, func() -> bool: return _rows(t).has(id), 2.0)
	var k := _rows(t).find(id)
	if mouse:
		await _click((t.panel.call(&"choice_buttons") as Array)[k])
		return
	if k < 9:
		await p.key(str(k + 1))
		return
	for _i in _rows(t).size():
		if int(t.panel.get(&"selected")) == k:
			break
		await p.key("DOWN")
		await p.frames(3)
	await p.key("ENTER")


## A choice on the bar's card, by its own signal (the number keys are the card's own test's).
func _pick_card(id: String) -> void:
	await _until("the card's row " + id, func() -> bool: return (ValleyRest.of(p.v).choice_ids() as PackedStringArray).has(id), 2.0)
	if mouse:
		await _click(ValleyRest.of(p.v)._card.choice_button_at((ValleyRest.of(p.v).choice_ids() as PackedStringArray).find(id)))
	else:
		ValleyRest.of(p.v)._card.choice_selected.emit(id)
	await p.frames(30)


## Up the stair, along the passage and in at the last door, by W: the hall's own metres (FlagonUpper's voxels, sixteen to the metre).
const UPSTAIRS := [["the stair's foot", Vector3(-84, 0, 44)], ["the stair's head", Vector3(-84, 60, -52)], ["the landing", Vector3(-66, 60, -46)], ["the passage", Vector3(-62, 60, 4)],
	["his door", Vector3(56, 60, 4)], ["his room", Vector3(56, 60, 28)], ["his bed", Vector3(72, 60, 26)]]

func _up_to_his_room(fh: FlagonHall) -> void:
	for w: Array in UPSTAIRS:
		var at := fh.in_hall((w[1] as Vector3) / 16.0)
		if (w[1] as Vector3).y == 0.0:
			await p.go(at, 0.5, false)
		else:
			await p.walk_keys(at, 0.35, 12.0, false)
		await _until(String(w[0]), func() -> bool:
			var me: Vector3 = p.v.player_actor.global_position
			return Vector2(me.x - at.x, me.z - at.z).length() < 0.9 and absf(me.y - at.y) < 0.7, 1.0)
		if String(w[0]) in ["the stair's foot", "the stair's head", "the passage"]:
			await _shot(String(w[0]).replace("the ", "").replace("'", "").replace(" ", "_"))
	p.look_at(fh.in_hall(FlagonHall.BED_AT))
	await p.frames(45)


## W held, and turned at the corners the town's own people turn at (a straight line leads into a house).
func _along_the_street(to: Vector3) -> String:
	var at: Vector3 = p.v.player_actor.global_position
	var path: PackedVector2Array = p.v.ai_director.nav.find_path(Vector2(at.x, at.z), Vector2(to.x, to.z))
	print("INFO the street: from %s by %s" % [at, path])
	for i in maxi(0, path.size() - 1):
		await p.walk_keys(Vector3(path[i].x, 0.0, path[i].y), 0.8, 30.0, false)
	return await p.go(to, 0.6, false)


## New Journey by its buttons, the arrival's card read and closed.
func _begin() -> bool:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("shots="):
			shots = a.trim_prefix("shots=")
	QP.FD.rooms = RoomsSwitch.NEW_JOURNEYS
	p = QP.new(self, "evening_hall")
	ValleyArrival.ask_without_window = true          # the same evening with a window and without
	var booted: bool = await p.boot_clicks("guided", 1)
	if not booted:
		_ok("EH1", false, "New Journey by its buttons", p.boot_info)
		quit(1)
		return false
	FlagonDoor.one_verb = true
	p.stop_on_prompt = false
	await _until("the arrival's card", _asking, 60.0)
	await p.frames(30)
	await _shot("arrival_card")
	await _put_away()                                # (the card takes no key in its first third of a second, by the clock on the wall)
	await _until("the arrival's card to close", func() -> bool: return not _asking())
	await p.frames(90)
	print("INFO the goal outside: %s | cards %s | prompt %s | step %s" % [p.goal(), p.card_ids(), p.hud_prompt(), _line().current_step_id(0)])
	p.close_all()
	await _shot("outside")
	return true


func _go() -> void:
	if not await _begin():
		return
	var goal := String(p.v.hud.goal_text())      # (the line may be folded away while the evening's card says the same)
	var valley_id: int = p.v.get_instance_id()
	var e := FlagonDoor.of(p.v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	var way := await _along_the_street(door + od * 2.0)
	await _until("he stands before the Flagon's door", func() -> bool: return p.v.player_actor.global_position.distance_to(door + od * 2.0) < 2.5, 1.0)
	p.look_at(door)
	await p.frames(20)
	await _shot("door")
	var way_in: String = await p.go(door - od * 1.6, 0.5, false)
	await _until("he is in the hall", _in_hall, 1.0)
	await _until("the arrival is counted", func() -> bool: return _line().fact(0, "at_flagon") == 1, 5.0)
	_ok("EH1", goal.contains("Flagon") and way == "keys" and way_in == "keys" and _in_hall() and ((p.j["launcher"] as RealmLauncher).active_world as Node).get_instance_id() == valley_id,
		"by W through the open door into the hall, in the same valley", [goal, way, way_in, p.hud_prompt()])
	_ok("EH1", _line().current_step_id(0) == "flagon" and _line().fact(0, "at_flagon") == 1, "the arrival is counted", [_line().current_step_id(0), p.goal()])
	await _shot("hall")
	await _saved_and_back("coming in")

	var late := WilkinLine.is_late(posmod(p.tick(), 1440))
	var m := await _talk_with("marta_quillfeather", ["who", "look", "go_late" if late else "go"], "marta")
	print("INFO marta: ", m)
	_ok("EH2", bool(m.open) and bool(m.get("by_itself", false)) and not m.has("missing") and String(m.scene) == "SSS" and int(m.most) <= 7,
		"she calls and her talk opens by itself, on her scene's rows alone; the number keys take him through it", m)
	_ok("EH2", String(m.words).begins_with("Wilkin?") and m.get("after", []) == [FlagonRoom.ASK, "farewell"], "her call stands on the page too, and after his promise there is a bed and a goodbye", [m.get("called", ""), m.get("words", ""), m.get("after", [])])
	_ok("EH2", _line().fact(0, "yes") == 1 and _line().current_step_id(0) == "aldric" and bool(m.get("closed", false)), "he has said that he will go", _line().facts(0))
	var pop := ""                                    # she has just said it: no card says it a second time
	for _i in 180:
		await process_frame
		pop += String(ValleyOrientation.of(p.v).told_text())
	await _until("the aim on the screen", func() -> bool: return p.goal() != "", 10.0)
	await _shot("aim")
	var ent := (p.v.session as ValleySession).quest_log.get_entry(0, "orient_wilkin")
	_ok("EH2", pop == "" and String(ent.get("status", "")) == "active" and p.goal() == WilkinLine.words("aim.aldric_night" if late else "aim.aldric"),
		"no card tells it a second time, the journal has it, and the aim says what is next", [pop, ent.get("status", ""), p.goal()])
	await p.close_all()
	await _saved_and_back("Marta's talk")

	var fam := ValleyFamily.of(p.v)
	for g: Array in [["dice", fam.table_pos], ["songs", fam.stage_pos]]:
		var got := await _use(g[1], 1.1)
		_ok("EH3", got.begins_with("card:") and _in_hall(), "E opens it in the hall: " + String(g[0]), got)

	var fh := FlagonHall.of(p.v)
	var bar := FlagonDoor.of(p.v).rest_point(Vector3.ZERO)
	var t0: int = p.tick()
	print("INFO to the bar: %s | '%s'" % [await p.go(bar, 0.5, false), p.hud_prompt()])
	p.look_at(fh.at("bed"))
	await p.frames(6)
	if posmod(p.tick(), 1440) < 18 * 60:             # beds are let from six: he waits there for the evening
		await p.key("E")
		await _until("the bar's card", func() -> bool: return ValleyRest.of(p.v).card_open(), 5.0)
		await _shot("bar_card")
		await _pick_card("wait_dusk")
		await _until("the evening", func() -> bool: return posmod(p.tick(), 1440) >= 18 * 60, 30.0)
		await p.close_all()
		await p.frames(60)
	await _until("Marta near the bar", func() -> bool: return p.hud_prompt().contains("Marta") or p.v.ai_director.residents.agent("marta_quillfeather").pos.distance_to(p.v.player_actor.global_position) < 6.0, 60.0)
	var t := ValleyTalk.of(p.v)
	for _k in 6:
		if t.is_open():
			break
		await p.go(p.v.ai_director.residents.agent("marta_quillfeather").pos, 1.6, false)
		p.look_at(p.v.ai_director.residents.agent("marta_quillfeather").pos)
		await p.frames(20)
		await p.key("E")
		await p.frames(40)
		if not t.is_open():
			await p.close_all()
	await _until("Marta's talk", func() -> bool: return t.is_open() and t.talking_key == "marta_quillfeather", 1.0)
	await _shot("room_asked")
	for id: String in [FlagonRoom.ASK, FlagonRoom.TAKE]:
		print("INFO the room: '%s' | %s" % [str(t.panel.get(&"_text").text).left(300), _rows(t)])
		await _take_row(t, id)
		await p.frames(40)
	await _shot("key")
	var aldric_here: bool = ValleyOrientation.of(p.v).aldric_in()
	print("INFO the key: '%s'" % str(t.panel.get(&"_text").text).left(300))
	_ok("EH5", fh.has_key(), "Marta has given him the key", p.goal())
	await _leave_talk(t)
	await _until("the talk to close", func() -> bool: return not t.is_open(), 5.0)
	await p.frames(90)
	await _shot("evening_aim")
	print("INFO the evening's aim, Ser Aldric in the hall %s: '%s'" % [aldric_here, p.goal()])
	_ok("EH5", not aldric_here or p.goal().contains("Ask him about the crag"), "with Ser Aldric at a table the aim does not send him to bed first", p.goal())
	await _up_to_his_room(fh)
	await _shot("room")
	print("INFO by the bed: '%s'" % p.hud_prompt())
	await p.key("E")
	await _until("the morning", func() -> bool: return posmod(p.tick(), 1440) >= 6 * 60 and posmod(p.tick(), 1440) < 9 * 60 and p.tick() - t0 >= 300, 30.0)
	await p.close_all()
	await p.frames(120)
	await _shot("morning")
	_ok("EH5", p.v.player_actor.global_position.distance_to(fh.bedside()) < 1.0 and not fh.has_key(), "he wakes in his room, beside the bed, and the key is given back: another night can be asked for", [p.v.player_actor.global_position, fh.bedside()])
	var asked := "the key and the bed upstairs"
	_ok("EH5", p.tick() - t0 >= 300 and _line().current_step_id(0) == "aldric" and p.goal() == WilkinLine.words("aim.aldric"), "the bed at the bar, a night, and Ser Aldric in the morning", [asked, p.tick() - t0, p.clock_str(), _line().current_step_id(0), p.goal()])
	await _saved_and_back("the first night")
	print("INFO engine errors: %d %s" % [p.trap.count, p.trap.lines.slice(0, 12)])
	if mouse:
		_ok("MOUSE", clicked.size() >= 8, "every page of the evening by the pointer", clicked)
	print("EVENING IN THE HALL: %d/%d passed" % [_n - _fails, _n])
	OS.remove_logger(p.trap)
	quit(1 if _fails > 0 else 0)
