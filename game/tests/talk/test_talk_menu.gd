extends SceneTree
## Cloud U, 31 December: the everyday talk menu is short, and asks after nobody he has never heard of (TalkMenu). A newcomer's first
## talks in the valley's own store, drawn in the real DialoguePanel and pressed there.
##   TM1  the first page of every resident's talk has at most seven rows with its goodbye; planted, the menu as it was: more
##   TM2  no row is lost: the pages together hold every row the service and the lanes put in, and none has more than its nine numbers
##   TM3  no bare "(Charm)" anywhere; charm, bribe and threaten only behind their door, or in front when they are about his crime
##   TM4  "Tell me about someone": every name offered is one he has heard or met; planted: strangers by name
##   TM5  whom he asks after by trade is told by name and trade, and stands there by name afterwards
##   TM6  a door says nothing and tells nobody: the words stay, the service is not asked, the way back leads to the first page
##   TM7  a press of the mouse on a door turns the page
##   TM8  a purse of nine coppers is not offered to anybody; a child is offered neither coin nor threats
##   TM10 news: never more to an answer than the page holds; planted: everything there is
##   TM9  whom he has heard of is kept by the memory's own save
##   godot --headless --path game --script res://tests/talk/test_talk_menu.gd

const U := preload("res://people/tests/t_util.gd")
const E := preload("res://people/people_enums.gd")
const Mem := preload("res://dialogue/dialogue_memory.gd")
const WHO := ["orin_forge", "wendel_marsh", "odile_vane", "harl_tenpenny", "marta_quillfeather", "torwald_reed", "edyth_barrow"]
const MOST := 7


class FakeValley extends Node:
	var session: ValleySession = null
	var local_slot := 0
	var input_binder: InputBinder = null
	var hud_orchestrator: Node = null
	var hud: Node = null
	var ai_director: Node = null
	var player_actor: Node3D = null

	func sync_modal_input_state(_recapture := true) -> void:
		pass


func _initialize() -> void:
	call_deferred(&"_run")


static func _ids(panel: DialoguePanel) -> Array:
	return panel.choice_buttons().map(func(b: Button) -> String: return String(b.get_meta(&"choice_id")))


static func _words(panel: DialoguePanel) -> Array:
	return panel.choice_buttons().map(func(b: Button) -> String: return b.text)


static func _press(panel: DialoguePanel, id: String) -> bool:
	for b: Button in panel.choice_buttons():
		if String(b.get_meta(&"choice_id")) == id:
			b.pressed.emit()
			return true
	return false


## Every row of every page, the doors left out.
static func _all_pages(panel: DialoguePanel) -> Array:
	var out := _ids(panel)
	var longest := 0
	var ways: Array = [[TalkMenu.MORE], [TalkMenu.MORE, TalkMenu.PRESS]]
	for n in range(1, 6):
		ways.append([TalkMenu.MORE] + range(1, n + 1).map(func(k: int) -> String: return "%s:%d" % [TalkMenu.MORE, k]))
	for way: Array in ways:
		if way.all(func(door: String) -> bool: return _press(panel, door)):
			out.append_array(_ids(panel))
			longest = maxi(longest, _ids(panel).size())
		_press(panel, TalkMenu.BACK)
	if longest > 9:
		out.append("a page of %d rows" % longest)      # every row has its number: more than nine is a row too many (TM2, TL2, TC2)
	var seen := {}
	for id: String in out:
		if not TalkMenu.owns(id):
			seen[id] = true
	var ids := seen.keys()
	ids.sort()
	return ids


func _run() -> void:
	var u = U.new("talk_menu")
	var s := ValleySession.new()
	var boot := s.boot({"seed": 1, "player_slots": [0], "jump_in_year": 8, "background": {"id": "sellsword", "character_name": "Aaron Wayfarer"}})
	u.check(bool(boot.get("ok", false)), "the valley session boots", boot.get("error", ""))
	var host := FakeValley.new()
	host.session = s
	root.add_child(host)
	await process_frame
	var talk := ValleyTalk.of(host)
	var dl: ValleyDeeds = s.deeds
	var st: Object = dl.ensure()
	var svc: Object = dl.dialogue
	var pid := talk._player_person()
	var mem: Object = svc.call(&"memory", pid)

	var most := 0
	var before := 0
	var lost: Array = []
	var bare: Array = []
	var early: Array = []
	var talked := 0
	for key: String in WHO:
		var id := dl.person_by_key(key)
		if id == 0:
			continue
		talked += 1
		var r := talk.talk_to(id)
		var full: Array = (r.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m["id"]))
		var front := _ids(talk.panel)
		most = maxi(most, front.size())
		TalkMenu.planted_off = true
		talk.panel.show_response(r)
		before = maxi(before, _ids(talk.panel).size())
		TalkMenu.planted_off = false
		talk.panel.show_response(r)
		print("  %-20s %d rows, on the first page %d: %s" % [key, full.size(), front.size(), _words(talk.panel)])
		for id2: String in front:
			if id2.begins_with("attitude:") and not (r["menu"] as Array).any(func(m: Dictionary) -> bool: return String(m["id"]) == id2 and bool(m.get("stake", false))):
				early.append([key, id2])
		var pages := _all_pages(talk.panel)
		full.sort()
		if pages != full:
			lost.append([key, full, pages])
		for m: Dictionary in r["menu"]:
			if String(m["label"]).begins_with("("):
				bare.append(m["label"])
		talk.choose("farewell")
		talk.close()
	u.check(talked >= 5 and most <= MOST, "TM1 at most %d rows on a first page" % MOST, [talked, most])
	u.check(before > MOST, "TM1 planted: the menu as it was is caught", before)
	u.check(lost.is_empty(), "TM2 the pages hold every row", lost.slice(0, 2))
	u.check(bare.is_empty() and early.is_empty(), "TM3 no bare verb, and none on a first page without a cause", [bare, early])

	# Whom he can ask about. A store of his own: nobody met, nobody heard of.
	var bad: Array = []
	var planted_bad := 0
	var by_trade := {}
	for key: String in WHO:
		var id := dl.person_by_key(key)
		if id == 0:
			continue
		var fresh: Object = Mem.new(pid)
		(svc.get(&"memories") as Dictionary)[pid] = fresh
		svc.call(&"choose", pid, id, "open")
		var heard: Array = (fresh.get(&"heard_of") as Dictionary).keys()
		var r: Dictionary = svc.call(&"choose", pid, id, "topic:people")
		var told := " ".join((r["lines"] as Array).map(func(l: Dictionary) -> String: return String(l["text"])))
		for m: Dictionary in r["menu"]:
			if not String(m["id"]).begins_with("people:"):
				continue
			var subj := int(String(m["id"]).get_slice(":", 1))
			var nm: String = st.call(&"first_name", subj)
			if String(m["label"]).contains(nm) and not heard.has(subj) and not told.contains(nm) and subj != id:
				bad.append([key, m["label"]])
			elif not String(m["label"]).contains(nm):
				by_trade[subj] = [id, m["label"]]
		TalkMenu.planted_off = true
		for m: Dictionary in TalkMenu.people_rows(st, svc.get(&"grammar"), Mem.new(pid), pid, svc.call(&"_people_known", id, {})):
			planted_bad += 1 if String(m["label"]).contains(String(st.call(&"first_name", int(String(m["id"]).get_slice(":", 1))))) else 0
		TalkMenu.planted_off = false
		print("  %-20s asked of people: %s" % [key, (r["menu"] as Array).map(func(m: Dictionary) -> String: return String(m["label"]))])
	u.check(bad.is_empty(), "TM4 no name he has never heard", bad)
	u.check(planted_bad > 0, "TM4 planted: strangers by name are caught", planted_bad)
	u.check(not by_trade.is_empty(), "TM5 somebody is asked after by trade", by_trade)
	if not by_trade.is_empty():
		var subj: int = by_trade.keys()[0]
		var teller: int = by_trade[subj][0]
		var fresh: Object = Mem.new(pid)
		(svc.get(&"memories") as Dictionary)[pid] = fresh
		svc.call(&"choose", pid, teller, "open")
		var r: Dictionary = svc.call(&"choose", pid, teller, "people:%d" % subj)
		var told := " ".join((r["lines"] as Array).map(func(l: Dictionary) -> String: return String(l["text"])))
		print("  \"%s\"  ->  \"%s\"" % [by_trade[subj][1], told])
		u.check(told.contains(String(st.call(&"display_name", subj))), "TM5 the answer names them", told)
		var row: Array = TalkMenu.people_rows(st, svc.get(&"grammar"), fresh, pid, [subj])
		u.check(row.size() == 1 and String(row[0]["label"]).contains(String(st.call(&"first_name", subj))), "TM5 afterwards by name", row)
		var kept: Object = Mem.from_dict(JSON.parse_string(JSON.stringify(fresh.call(&"to_dict"))))
		u.check((kept.get(&"heard_of") as Dictionary).has(subj), "TM9 kept by the save", kept.get(&"heard_of"))
	(svc.get(&"memories") as Dictionary)[pid] = mem

	# The doors, by the mouse.
	var id := dl.person_by_key("orin_forge")
	talk.talk_to(id)
	for i in 4:
		await process_frame
	var words := talk.panel.speech_text()
	var said := talk.history.size()
	var first := _ids(talk.panel)
	var door: Button = null
	for b: Button in talk.panel.choice_buttons():
		if String(b.get_meta(&"choice_id")) == TalkMenu.MORE:
			door = b
	u.check(door != null, "TM7 there is a door to the rest", first)
	if door != null:
		var at := door.get_global_transform_with_canvas() * (door.size * 0.5)
		for down: bool in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = down
			ev.position = at
			ev.global_position = at
			root.push_input(ev, true)
			await process_frame
		var second := _ids(talk.panel)
		u.check(second != first and second.has(TalkMenu.BACK), "TM7 a press of the mouse turns the page", second)
		u.check(talk.panel.speech_text() == words and talk.history.size() == said, "TM6 a door says nothing and asks nobody", [talk.panel.speech_text(), talk.history.size() - said])
		_press(talk.panel, TalkMenu.BACK)
		u.check(_ids(talk.panel) == first, "TM6 the way back leads to the first page", _ids(talk.panel))
	talk.close()

	# News: an opening word and as much as the page holds, however much there is to tell.
	var over := func() -> int:
		var worst := 0
		for told: int in 4:
			var lines: Array = [{"kind": "topic"}]
			for _i in told:
				lines.append({"kind": "rumour"})
			worst = maxi(worst, lines.size() + ValleyRumours.news_room(lines))
		return worst
	var fits: int = over.call()
	ValleyRumours.planted_all_at_once = true
	var flood: int = over.call()
	ValleyRumours.planted_all_at_once = false
	u.check(fits == DialoguePanel.MAX_LINES and flood > DialoguePanel.MAX_LINES, "TM10 an answer to any rumours fits the page; planted, all at once, it runs off", [fits, flood])

	# Coin and children.
	var p: Dictionary = (st.get(&"persons") as Dictionary)[pid]
	var purse: int = p["wealth"]
	p["wealth"] = 9 * E.FX_ONE
	var poor: Array = (svc.call(&"choose", pid, id, "open")["menu"] as Array).map(func(m: Dictionary) -> String: return String(m["id"]))
	p["wealth"] = 50 * E.FX_ONE
	var rich: Array = (svc.call(&"choose", pid, id, "open")["menu"] as Array).map(func(m: Dictionary) -> String: return String(m["id"]))
	u.check(not poor.has("attitude:bribe") and rich.has("attitude:bribe"), "TM8 nine coppers buy nobody", [poor, rich])
	var ex: Dictionary = (st.get(&"extra") as Dictionary)[id]
	var age: Variant = ex.get("age_band", "adult")
	ex["age_band"] = "child"
	var young: Array = (svc.call(&"choose", pid, id, "open")["menu"] as Array).map(func(m: Dictionary) -> String: return String(m["id"]))
	ex["age_band"] = age
	p["wealth"] = purse
	u.check(not young.has("attitude:bribe") and not young.has("attitude:threaten") and young.has("attitude:charm"), "TM8 a child is offered neither coin nor threats", young)
	host.queue_free()
	await process_frame
	quit(u.finish())
