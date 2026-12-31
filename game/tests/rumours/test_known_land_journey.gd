extends SceneTree
## Cloud U, the drawn map end to end (docs/cloud/u/MAP.md): New Journey (old_empire, seed 11), then the walk, the E of a
## talk, and real key, mouse and pad events through the viewport, as a player sends them.
##   KJ1  the map key opens the atlas on the valley's sheet: the land walked is drawn, the rest is blank, the player is on it
##   KJ2  closed, it does nothing: no look, no redraw, no frame work; open and nothing new, it looks but does not redraw
##   KJ3  every toggle, button and mark is reached by the pad's d-pad and by the arrow keys; a toggle turns by a click,
##        by Enter and by the pad's A, and takes its marks off the sheet
##   KJ3c View and D-pad up, the pad's own way in
##   KJ4  Marta tells a rumour: the sheet has it in doubt (the asking ring), a hover says her words, a click picks it
##        and the page says who told it
##   KJ5  the player goes there: the same mark is settled, in another shape and other words
##   KJ6  a pin by the pad and a note by typing (an m in it does not shut the map)
##   KJ7  F5, the pin taken off, F9: pin, note and the settled mark are on the sheet again
##   KJ8  the hub's Map page, set to Near, draws the same sheet
##   KF1..KF3 planted faults: a mark that keeps its shape, a sheet with no fog, a mark that never settles fail the checks
## Run: godot --headless --path game --script res://tests/rumours/test_known_land_journey.gd

const LJ := preload("res://tests/life/life_journey.gd")
const Plan := preload("res://world/mapknow/known_land_plan.gd")
const Page := preload("res://world/mapknow/known_land_page.gd")
const Reach := preload("res://polish/pad_reach_audit.gd")

var checks := 0
var fails := 0
var v: LivingValley = null
var view: Control = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _go() -> void:
	await _run()
	print("KNOWN LAND JOURNEY: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## The first event the InputMap holds for `action` of the device's kind, pressed and released through the viewport.
func _send(action: StringName, kind: String = "InputEventKey", at := Vector2.ZERO) -> void:
	for e: InputEvent in InputMap.action_get_events(action):
		if not e.is_class(kind):
			continue
		for down: bool in [true, false]:
			var ev := e.duplicate() as InputEvent
			if e is InputEventMouseButton:      # a new one, with the mouse's own device: the map's says "any device"
				ev = InputEventMouseButton.new()
				(ev as InputEventMouseButton).button_index = (e as InputEventMouseButton).button_index
			ev.set(&"pressed", down)
			if ev is InputEventMouseButton:
				(ev as InputEventMouseButton).position = at
				(ev as InputEventMouseButton).global_position = at
				(ev as InputEventMouseButton).button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
			root.push_input(ev, true)
			await _frames(1)
		await _frames(2)
		return
	_gate("KJ0", false, "%s has a %s" % [action, kind])


func _click(at: Vector2) -> void:
	# Headless the valley's HUD turns the stretch off, which leaves a page of 2 x 2: no pointer is on it, and a button takes
	# a press only with the pointer on it. For the click the page has the size the player sees.
	var was := root.content_scale_mode
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	var over := InputEventMouseMotion.new()
	over.position = at
	over.global_position = at
	root.push_input(over, true)
	await _frames(1)
	await _send(&"map_select_site", "InputEventMouseButton", at)
	root.content_scale_mode = was


func _type(text: String) -> void:
	for ch: String in text:
		for down: bool in [true, false]:
			var ev := InputEventKey.new()
			ev.unicode = ch.unicode_at(0)
			ev.keycode = OS.find_keycode_from_string(ch.to_upper())
			ev.physical_keycode = ev.keycode
			ev.pressed = down
			root.push_input(ev, true)
	await _frames(2)


func _open_map() -> bool:
	await _send(&"open_map")
	await _frames(4)
	view = Page.of(v).atlas_view
	return v.hud_orchestrator.is_atlas_open() and view != null and view.is_visible_in_tree()


func _close_map() -> bool:
	await _send(&"open_map")
	return not v.hud_orchestrator.is_atlas_open()


func _orders() -> Array[Dictionary]:
	return view.chart.orders


func _order(key: String) -> Dictionary:
	for o: Dictionary in _orders():
		if String(o.get("key", "")) == key:
			return o
	return {}


func _btn(node_name: String) -> Button:
	return view.find_child(node_name, true, false) as Button


func _said(node_name: String) -> String:
	return (view.find_child(node_name, true, false) as Label).text


## What stands drawn in full stands on land the slot has seen.
static func blank_ok(mk: MapKnowledge, slot: int, ops: Array[Dictionary], view_m: Rect2, size: Vector2) -> bool:
	var full := 0
	for o: Dictionary in ops:
		if o["op"] == "house" or (o["op"] == "road" and String(o["style"]) in ["walked", "mapped"]):
			var pts: Array = [(o["rect"] as Rect2).get_center()] if o["op"] == "house" else []
			for i in range(1, (o.get("pts", PackedVector2Array()) as PackedVector2Array).size()):
				pts.append((o["pts"][i] + o["pts"][i - 1]) * 0.5)
			for p: Vector2 in pts:
				var m := Plan.to_metres(view_m, size, p)
				full += 1
				if not mk.is_revealed(slot, m.x, m.y):
					return false
	return full > 0


## The rumour's mark before and after the walk: in doubt first, then settled, told apart by shape and by words.
static func settled_ok(before: Dictionary, after: Dictionary) -> bool:
	return String(before.get("state", "")) == "rumoured" and String(before.get("shape", "")) == "asking_ring" \
		and String(after.get("state", "")) in ["true", "exaggerated", "false"] and after["shape"] != before["shape"] and after["words"] != before["words"]


func _choice(talk: ValleyTalk, id: String) -> bool:
	if talk.panel != null:
		talk.panel.reach(id)
	for b: Button in (talk.panel.choice_buttons() if talk.panel != null else [] as Array[Button]):
		if String(b.get_meta(&"choice_id", "")) == id and not b.disabled:
			b.pressed.emit()
			await _frames(3)
			return true
	return false


func _run() -> void:
	root.size = Vector2i(1600, 900)
	var j := await LJ.begin(self, "known_land")
	v = j.get("v")
	if not bool(j.ok):
		_gate("KJ1", false, "New Journey", String(j.get("error", "")))
		return
	await _frames(20)
	var slot := v.local_slot
	var mk := MapKnowledge.of(v)
	await LJ.walk_to(self, v, Vector3(-30.0, 0.0, 1.0), 0.0)
	await create_timer(0.8).timeout

	# KJ1
	var opened := await _open_map()
	_gate("KJ1a", opened, "the map key opens the atlas on the valley's sheet")
	if not opened:
		await LJ.finish(self, j)
		return
	var page: RefCounted = Page.of(v)
	var t0 := Time.get_ticks_msec()
	var frames := 0
	while page.sheet.pending() > 0 and frames < 900:
		await process_frame
		frames += 1
	var chart: Control = view.chart
	var kinds := {}
	for o: Dictionary in _orders():
		kinds[o["op"]] = int(kinds.get(o["op"], 0)) + 1
	var img: Image = page.sheet.image
	var here := MapKnowledge.cell_of(-30.0, 1.0)
	var far := MapKnowledge.cell_of(200.0, 200.0)
	var lit_a := img.get_pixel(here.x * 4 + 1, here.y * 4 + 1).a
	var far_a := img.get_pixel(far.x * 4 + 1, far.y * 4 + 1).a
	_gate("KJ1b", kinds.has("me") and kinds.has("road") and kinds.has("town") and blank_ok(mk, slot, _orders(), chart.view, chart.size) and lit_a > 0.9
		and not mk.is_revealed(slot, 200.0, 200.0) and far_a == 0.0, "land walked is drawn, land unseen is blank, the player stands on it",
		"%s, %d cells painted over %d frames (%d ms), page %s at %s" % [str(kinds), page.sheet.painted, frames, Time.get_ticks_msec() - t0, str(chart.size), str(chart.get_global_rect().position)])

	# KJ2
	await create_timer(0.7).timeout
	var looks: int = view.looks
	var draws: int = chart.draws
	await create_timer(1.6).timeout
	var idle_looks: int = view.looks - looks
	var idle_draws: int = chart.draws - draws
	var s0 := Time.get_ticks_usec()
	view.refresh(true)
	var cost := (Time.get_ticks_usec() - s0) / 1000.0
	await _close_map()
	looks = view.looks
	draws = chart.draws
	await LJ.walk_to(self, v, Vector3(-36.0, 0.0, 1.0), 0.0)
	await create_timer(1.2).timeout
	_gate("KJ2", idle_looks >= 2 and idle_draws == 0 and view.looks == looks and chart.draws == draws and not view.is_processing() and (view.get_node("Look") as Timer).is_stopped(),
		"closed it does nothing; open with nothing new it redraws nothing", "open: %d looks %d redraws; one full redraw's orders %.1f ms" % [idle_looks, idle_draws, cost])

	# KJ4 (the talk first, so the sheet has marks for KJ3)
	var talk := ValleyTalk.of(v)
	var residents: ValleyResidents = v.ai_director.residents
	for _t in 6:
		await LJ.walk_to(self, v, residents.agent("marta_quillfeather").pos, 1.1)
		var ap: Vector3 = residents.agent("marta_quillfeather").pos
		if Vector2(ap.x - v.player_actor.global_position.x, ap.z - v.player_actor.global_position.z).length() < 1.8:
			break
	LJ.face(v, residents.agent("marta_quillfeather").pos)
	await physics_frame
	await LJ.press(self, v, &"interact")
	await _frames(3)
	var asked := await _choice(talk, "topic:rumours")
	await _choice(talk, "farewell")
	await _frames(6)
	if talk.is_open():
		talk.close()
	var open := RumourBook.of(v.session).open_rumours(slot)
	var r: Dictionary = open[0] if not open.is_empty() else {}
	var key := "m:" + String(r.get("rid", ""))
	await _open_map()
	var before := _order(key).duplicate(true)
	var hover := ""
	var click_ok := false
	if not before.is_empty():
		hover = chart.get_tooltip(before["at"])
		await _click(chart.get_global_rect().position + (before["at"] as Vector2))
		click_ok = view.selected == key
	_gate("KJ4", asked and not r.is_empty() and String(before.get("state", "")) == "rumoured" and String(before.get("shape", "")) == "asking_ring" and hover.contains(String(r.get("mark", "-")))
		and click_ok and _said("PickedWords") == String(r["mark"]) and _said("PickedWhence").contains(String(r["teller_name"])), "the rumour stands on the sheet in doubt, in the teller's words",
		"%s | %s | %s | clicked %s" % [_said("PickedWhat"), _said("PickedWords"), _said("PickedWhence"), str(click_ok)])

	# KJ3
	v.hud_orchestrator.atlas_overlay.find_child("KnownLandNear", true, false).grab_focus()
	await _frames(2)
	var rep: Dictionary = await Reach.reach(view, root, {}, v.hud_orchestrator.atlas_overlay)
	_gate("KJ3a", (rep["interactive"] as Array).size() >= Plan.TOGGLES.size() + 4 and (rep["unreachable"] as Array).is_empty(), "the pad's d-pad reaches every toggle, button and mark",
		"%d of %d, not: %s" % [(rep["reached"] as Array).size(), (rep["interactive"] as Array).size(), Reach.names(rep["unreachable"], view)])
	var tog := _btn("Toggle_rumoured")
	var seen: Array = [not _order(key).is_empty()]
	await _click(tog.get_global_rect().get_center())
	seen.append(not _order(key).is_empty())
	tog.grab_focus()
	await _send(&"ui_accept")
	seen.append(not _order(key).is_empty())
	await _send(&"ui_accept", "InputEventJoypadButton")
	seen.append(not _order(key).is_empty())
	await _send(&"ui_accept", "InputEventJoypadButton")
	seen.append(not _order(key).is_empty())
	var from := _btn("Toggle_arterial")
	from.grab_focus()
	await _send(&"ui_right")
	var by_key := root.gui_get_focus_owner()
	_gate("KJ3b", seen == [true, false, true, false, true] and by_key == _btn("Toggle_lane"), "a toggle turns by mouse, Enter and the pad's A, and the arrows go from one to the next", "%s, arrow to %s" % [str(seen), str(by_key)])

	# KF1, KF2: the planted faults on the open sheet
	view.plan.fault = "no_fog"
	view.refresh(true)
	var fog_ok := blank_ok(mk, slot, _orders(), chart.view, chart.size)
	view.plan.fault = "one_shape"
	view.refresh(true)
	var one := _order(key).duplicate(true)
	view.plan.fault = ""
	view.refresh(true)
	_gate("KF2", not fog_ok and blank_ok(mk, slot, _orders(), chart.view, chart.size), "planted fault: a sheet with no fog fails KJ1's check")

	# KJ5
	await _close_map()
	var spot := Vector3(float(r["pos"][0]), 0.0, float(r["pos"][1]))
	await LJ.walk_to(self, v, spot, 6.0)
	await create_timer(0.8).timeout
	await _open_map()
	var after := _order(key).duplicate(true)
	view.pick(key)
	_gate("KJ5", settled_ok(before, after), "gone there, the mark is settled: another shape, other words", "%s '%s' -> %s '%s' (%s)" % [before.get("shape", ""), before.get("words", ""), after.get("shape", ""), after.get("words", ""), _said("PickedWhat")])
	var one_after := after.duplicate(true)
	one_after["shape"] = "square"
	_gate("KF1", not settled_ok(one, one_after), "planted fault: one shape for every mark fails KJ5's check")
	_gate("KF3", not settled_ok(before, before), "planted fault: a mark that never settles fails KJ5's check")

	# KJ6
	var pins0 := (mk.snapshot(slot)["pins"] as Array).size()
	_btn("OwnPin").grab_focus()
	await _send(&"ui_accept", "InputEventJoypadButton")
	var pins: Array = mk.snapshot(slot)["pins"]
	var words := view.find_child("OwnWords", true, false) as LineEdit
	await _click(words.get_global_rect().get_center())
	var typing := words.has_focus()
	await _type("my mill")
	var still := v.hud_orchestrator.is_atlas_open()
	_btn("OwnNote").grab_focus()
	await _send(&"ui_accept")
	var notes: Array = mk.snapshot(slot)["notes"]
	var me := v.player_actor.global_position
	var note_ok: bool = notes.size() == 1 and String(notes[0]["text"]) == "my mill"
	_gate("KJ6", typing and still and note_ok and pins.size() == pins0 + 1 and Vector2(float(pins[-1]["pos"][0]) - me.x, float(pins[-1]["pos"][1]) - me.z).length() < 1.5
		and not _order("o:%d" % int(notes[0]["id"])).is_empty() and String(_order("o:%d" % int(pins[-1]["id"])).get("shape", "")) == "flag", "a pin by the pad, a note by typing, both on the sheet",
		"notes %s pins %s, open after typing %s" % [str(notes), str(pins), str(still)])
	var pin_key := "o:%d" % int(pins[-1]["id"])
	await _close_map()

	# KJ7
	var saved := mk.state_hash(slot)
	await _send(&"quick_save")
	await _frames(10)
	await _open_map()
	view.pick(pin_key)
	await _frames(2)
	_btn("OwnOff").grab_focus()
	await _send(&"ui_accept")
	var off := _order(pin_key).is_empty() and mk.state_hash(slot) != saved
	await _close_map()
	await _send(&"quick_load")
	await _frames(40)
	mk = MapKnowledge.of(v)
	await _open_map()
	_gate("KJ7", off and mk.state_hash(slot) == saved and not _order(pin_key).is_empty() and settled_ok(before, _order(key)), "F5 keeps the sheet and F9 brings it back", "off %s, same %s" % [str(off), str(mk.state_hash(slot) == saved)])
	await _close_map()

	# KJ3c: the pad's own way in: View held, D-pad up.
	for step: Array in [[JOY_BUTTON_BACK, true], [JOY_BUTTON_DPAD_UP, true], [JOY_BUTTON_DPAD_UP, false], [JOY_BUTTON_BACK, false]]:
		var pe := InputEventJoypadButton.new()
		pe.button_index = step[0]
		pe.pressed = step[1]
		Input.parse_input_event(pe)
		await _frames(3)
	_gate("KJ3c", v.hud_orchestrator.is_atlas_open() and view.is_visible_in_tree(), "View and D-pad up open the sheet on a pad")
	if v.hud_orchestrator.is_atlas_open():
		await _close_map()

	# KJ8
	await _send(&"open_inventory")
	await _frames(4)
	var host := v.hud_orchestrator.screens_host
	for _i in host.get_tab_order().size():
		if host.active_screen_id() == &"map":
			break
		await _send(&"menu_tab_next", "InputEventJoypadButton")
		await _frames(3)
	var hub: Control = page.hub_view
	var near := host.active_screen().find_child("LocalZoomButton", true, false) as Button if host.active_screen_id() == &"map" else null
	if near != null:
		await _click(near.get_global_rect().get_center())
		await _frames(4)
	var same := false
	if hub != null and is_instance_valid(hub):
		for o: Dictionary in hub.chart.orders:
			same = same or (String(o.get("key", "")) == key and settled_ok(before, o))
	_gate("KJ8", near != null and hub != null and hub.is_visible_in_tree() and same, "the hub's Map page, set to Near, draws the same sheet", "page %s" % str(host.active_screen_id()))
	await LJ.finish(self, j)
