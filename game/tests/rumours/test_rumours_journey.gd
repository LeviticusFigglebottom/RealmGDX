extends SceneTree
## Cloud U parts 4/5 end to end: from New Journey (old_empire, seed 11, Belorgard's valley, region off) by player
## commands only (walk, face, press `interact`, press a dialogue or card button, quick save / quick load).
##   RJ1  the "rumours" provider and the two slot subsystems (rumours, map_knowledge) are live
##   RJ2  walking reveals the fog round the player and puts the road underfoot on the map as walked
##   RJ3  walk up to Marta at the Flagon's serving board and press E: a conversation with her
##   RJ12 what he has been told aloud no notice says again
##   RJ13 back with the one who told him: they hear how it was, once
##   RJ4  "Rumours?": Marta tells of a real place near the town; a rumour, a journal line, a toast and a map mark in
##        her words ("they say ..."), the road it lies along known as told
##   RJ5  per teller per day: Marta tells at most her per_day, then retells what she told
##   RJ6  walk there: within resolve_m the mark resolves (true / exaggerated / false), the journal says so, the
##        map mark is reworded and its state matches the rumour's
##   RJ7  walk to the town's signpost: "[@interact] Read the signpost"; E puts the roads leaving the square on the map
##        (known by sign) and the places along them as marks
##   RJ8  Marta (the teller table's innkeeper `sells`; the market's traders deal through their stall cards while
##        their stalls are open) sells the valley's map for coin: the purse pays, every road and a band along it is
##        revealed; asking again sells nothing
##   RJ9  the map screen's world pins carry the marks (LivingValley._map_world_pins)
##   RJ10 quick save, a new mark, quick load: the map and the rumour book come back as saved
##   RJ11 planted fault: a forged rumour for a place that does not exist resolves false, never true
##
## Run: godot --headless --path game --script res://tests/rumours/test_rumours_journey.gd

const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	await _run()
	print("RUMOURS JOURNEY: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## The provider looks round every half second of frame time.
func _settle() -> void:
	await create_timer(0.7).timeout
	await _frames(2)


func _on_page(talk: ValleyTalk, id: String) -> Button:
	for b: Button in (talk.panel.choice_buttons() if talk.panel != null else [] as Array[Button]):
		if String(b.get_meta(&"choice_id", "")) == id and not b.disabled:
			return b
	return null


## The row `id`, by its button. What is only asked or sold beside a talk stands on the menu's later pages (31 December): he turns to them.
func _talk_button(talk: ValleyTalk, id: String) -> bool:
	for _i in 8:
		var b := _on_page(talk, id)
		if b != null:
			b.pressed.emit()
			return true
		if not (id.begins_with("topic:") or id.begins_with("rumours:") or id == "errand:ask"):
			return false
		for turn: String in [TalkMenu.QUESTIONS, "menu:group:goods" if id.begins_with("rumours:") else "", TalkMenu.MORE]:
			b = _on_page(talk, turn) if turn != "" else null
			if b != null:
				break
		if id == "topic:rumours":              # "What's the news?" is one row: what troubles the town is its first answer, the tale its next
			for row: Dictionary in talk.last_response.get("page", []):
				if bool(TalkMenu.rule(String(row["id"])).get("news", false)) and _on_page(talk, String(row["id"])) != null:
					b = _on_page(talk, String(row["id"]))
		print("    the page: %s; he turns to %s" % [(talk.last_response.get("page", []) as Array).map(func(m: Dictionary) -> String: return String(m["id"])), b.get_meta(&"choice_id") if b != null else "nothing"])
		if b == null:
			return false
		b.pressed.emit()
		await _frames(3)
	return false


## Marta may have a matter of her own first (his slate from last winter, data/quests/talks/past_slate.json): he puts her off by its button and
## speaks to her again. A scene owns the whole page while it runs.
func _past_her_slate(v: LivingValley) -> void:
	var talk := ValleyTalk.of(v)
	for _i in 3:
		if not (await _talk_button(talk, "scene:row:later") or await _talk_button(talk, "scene:row:later_then")):
			return
		await _frames(3)
		if talk.is_open():
			await _talk_button(talk, "farewell")
			await _frames(3)
		if talk.is_open():
			talk.close()
		await LJ.press(self, v, &"interact")
		await _frames(3)


func _agent(v: LivingValley, key: String) -> ValleyResidents.Agent:
	return v.ai_director.residents.agent(key) if v.ai_director != null and v.ai_director.residents != null else null


func _walk_to_person(v: LivingValley, key: String) -> Vector3:
	var a := _agent(v, key)
	if a == null:
		return Vector3.INF
	for _try in 6:
		await LJ.walk_to(self, v, a.pos, 1.1)
		a = _agent(v, key)
		var me := v.player_actor.global_position
		if Vector2(a.pos.x - me.x, a.pos.z - me.z).length() < 1.8:
			break
	LJ.face(v, a.pos)
	await physics_frame
	return a.pos


func _run() -> void:
	var j := await LJ.begin(self, "rumours")
	if not bool(j.ok):
		_gate("RJ1", false, "New Journey", String(j.error))
		return
	var v: LivingValley = j.v
	var orient := ValleyOrientation.of(v)
	if orient != null:
		orient.choose("skip")                 # the guided road set aside by its own button: on it Marta's first words are the evening's scene
	await _frames(10)
	var slot := v.local_slot
	var vr: ValleyRumours = ValleyLife.of(v).provider("rumours") as ValleyRumours
	var gs: GameSession = v.session.game_session
	_gate("RJ1", vr != null and gs.get_subsystem("rumours") is RumourBook and gs.get_subsystem("map_knowledge") is MapKnowledge,
		"the rumours provider and the slot subsystems are live")
	var mk := MapKnowledge.of(v.session)
	var book := RumourBook.of(v.session)

	# RJ2: walking reveals.
	var c0 := mk.revealed_cells(slot)
	await LJ.walk_to(self, v, Vector3(-30.0, 0.0, 1.0), 0.0)     # out along the mill road
	await _settle()
	_gate("RJ2", mk.revealed_cells(slot) > c0 and mk.is_revealed(slot, -30.0, 1.0) and String((mk.slot(slot)["roads"] as Dictionary).get("west_bridge_mill", {}).get("how", "")) == "walked",
		"walking reveals the fog and the road underfoot", "cells %d -> %d roads %s" % [c0, mk.revealed_cells(slot), str((mk.slot(slot)["roads"] as Dictionary).keys())])

	# RJ3: Marta.
	var talk := ValleyTalk.of(v)
	await _walk_to_person(v, "marta_quillfeather")
	await LJ.press(self, v, &"interact")
	await _frames(3)
	await _past_her_slate(v)
	_gate("RJ3", talk.is_open() and talk.talking_key == "marta_quillfeather", "E in front of Marta opens a talk with her", "key %s" % talk.talking_key)

	# RJ4: "Rumours?"
	var titles0 := vr.journal_log.size()
	ValleyRumours.planted_untold = true
	var ctx: Dictionary = talk.menu_ctx()
	var hid := bool(ctx["more_news"])
	ValleyRumours.planted_untold = false
	ctx = talk.menu_ctx()
	_gate("RJ4m", bool(ctx["more_news"]) and not hid, "the menu knows that she has a tale to tell (planted: it does not)", "%s, %s" % [ctx["more_news"], hid])
	var pressed := await _talk_button(talk, "topic:rumours")
	await _frames(3)
	var open := book.open_rumours(slot)
	var r: Dictionary = open[0] if not open.is_empty() else {}
	var rid := String(r.get("rid", ""))
	var said := false
	for l: Dictionary in talk.last_response.get("lines", []):
		said = said or String(l.get("text", "")) == String(vr.last_told.get("line", "-"))
	var m := mk.mark_of(slot, rid).duplicate()
	_gate("RJ4", pressed and open.size() == 1 and String(r.get("teller_kind", "")) == "innkeeper" and said and String(m.get("words", "")).begins_with("they say")
		and String(m.get("state", "")) == "rumoured" and vr.journal_log.size() > titles0 and String(vr.journal_log[-1]["answer"]) == "" and vr.toast_log.size() > 0,
		"Marta tells a rumour: her line, a journal line, a toast, a mark in her words", "%s | mark: %s | subject %s | %s" % [String(vr.last_told.get("line", "")), String(m.get("words", "")), String(r.get("subject", "")),
		str([pressed, open.size(), said, vr.journal_log.size(), titles0, vr.toast_log.size(), String(m.get("state", ""))])])
	var road := String(r.get("road", ""))
	_gate("RJ4b", road == "" or mk.knows_road(slot, road), "the road it lies along is on the map", road)

	# RJ5: per day.
	var per := vr.mill.per_day("innkeeper")
	var asked_again := await _talk_button(talk, "topic:rumours")       # one answer a day (the talk's menu), but where the town has more
	print("  asked again the same day: %s" % asked_again)
	await _frames(3)
	for _i in per + 1:                    # the bound of the day is the book's: whoever else has her tell (the inn's table) meets it too
		vr.tell(v, vr.teller_of_talk(talk))
	var marta_today := book.told_today(slot, "resident:marta_quillfeather", ValleyRumours.today(v))
	_gate("RJ5", marta_today <= per and bool(vr.last_told.get("retold", false)), "Marta tells at most %d a day, then retells" % per, "told %d last %s" % [marta_today, String(vr.last_told.get("line", ""))])
	var notices := vr.toast_log.size()
	ValleyRumours.planted_twice = true
	vr.mill.data["tellers"]["innkeeper"]["per_day"] = per + 1        # HARNESS: one more today
	vr.tell(v, vr.teller_of_talk(talk))
	ValleyRumours.planted_twice = false
	vr.mill.data["tellers"]["innkeeper"]["per_day"] = per
	_gate("RJ12", notices == 1 and vr.toast_log.size() == 2, "told aloud, no notice says it again: one word, the first time, that the map has it; planted, it does", "%d notices for %d rumours, then %d" % [notices, per, vr.toast_log.size()])
	await _talk_button(talk, "farewell")
	await _frames(6)
	if talk.is_open():
		talk.close()

	# RJ6: walk there.
	var target := Vector3(float(r["pos"][0]), 0.0, float(r["pos"][1])) if not r.is_empty() else Vector3.ZERO
	await LJ.walk_to(self, v, target, 6.0)
	await _settle()
	var after := book.rumour(slot, rid)
	var m2 := mk.mark_of(slot, rid)
	var jt: Array[String] = []
	for e: Dictionary in vr.journal_log:
		jt.append(String(e["title"]))
	_gate("RJ6", String(after.get("state", "")) in ["true", "exaggerated", "false"] and String(m2.get("state", "")) == String(after.get("state", "-"))
		and String(m2.get("words", "")) != String(m.get("words", "")) and jt.size() > 0 and jt[jt.size() - 1].begins_with("A rumour"),
		"walking there resolves the rumour and rewords its mark", "%s -> %s: %s" % [String(r.get("claim_topic", "")), String(after.get("state", "")), String(m2.get("words", ""))])

	# RJ7: the town's signpost.
	var posts := ValleyRumours.signposts(v)
	# The town's own post on the square, where all the roads begin. It was "the first post of the list", which has been the watchtower
	# road's junction (two roads meet there) since the plan has junction posts: red on every line since, with nothing wrong in the game.
	var town: Array = posts.filter(func(q: Dictionary) -> bool: return String(q.get("anchor", "")) == "town_waypost")
	var post: Vector3 = (town[0] as Dictionary)["pos"] if not town.is_empty() else Vector3.INF
	var prompt := ""
	if post.is_finite():
		await LJ.walk_to(self, v, post, 1.6)
		await _frames(2)
		prompt = LJ.prompt(v)
		await LJ.press(self, v, &"interact")
		await _frames(3)
	var by_sign: Array = vr.last_sign.get("roads", [])
	var all_known := true
	for id: String in by_sign:
		all_known = all_known and mk.knows_road(slot, id)
	var sign_marks := mk.snapshot(slot, {"kinds": ["sign"], "fog": false})["marks"] as Array
	_gate("RJ7", prompt == "[@interact] Read the signpost" and by_sign.size() >= 3 and all_known and sign_marks.size() >= 1,
		"reading the signpost puts its roads and their places on the map", "%s | posts %d | roads %s | marks %d" % [prompt, posts.size(), str(by_sign), sign_marks.size()])

	# RJ8: buy the valley's map from a trader.
	var coin0 := int(v.session.surfaces.coin_of(slot))  # theme-lint: ok (ValleySurfaces API name)
	var cells0 := mk.revealed_cells(slot)
	var dark0 := _dark_road(v, mk, slot)          # before he buys some road lies dark on his map: the same count is the planted fault
	var trader := "marta_quillfeather"
	for _i in 8:                             # by now it is later in the day, and somebody else may stand nearer: then he takes leave and turns to her again
		await _walk_to_person(v, trader)
		await LJ.press(self, v, &"interact")
		await _frames(3)
		if talk.is_open() and talk.talking_key == trader:
			break
		print("    E met %s" % (talk.talking_key if talk.is_open() else "nobody"))
		if talk.is_open():
			await _talk_button(talk, "farewell")
			await _frames(6)
			if talk.is_open():
				talk.close()
		await _frames(90)
	await _past_her_slate(v)
	var ends: Array = []
	for k in 3:                              # (a graver word of the day's may stand before it)
		ends = (talk.last_response.get("lines", []) as Array).filter(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "rumour_end")
		if not ends.is_empty():
			break
		var own: bool = (talk.last_response.get("lines", []) as Array).any(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "errand")
		if own and await _talk_button(talk, "errand:ask"):          # she has a favour to ask, and that stands first till he has answered it
			await _frames(3)
			print("    her favour, turned down: %s" % await _talk_button(talk, "errand:no"))
			await _frames(3)
		talk.talk_to(talk.talking)
		await _frames(2)
	var once := book.to_answer(slot, "resident:" + trader, ValleyRumours.today(v), ValleyRumours.ANSWER_DAYS)
	_gate("RJ13", ends.size() == 1 and once.get("rid", "") != rid and int(book.rumour(slot, rid).get("answered", 0)) == 1, "whoever told him hears how it was, and says so once",
		String((ends[0] as Dictionary)["text"]) if not ends.is_empty() else str(talk.last_response.get("lines", [])))
	var menu_ids: Array = []
	for b: Button in (talk.panel.choice_buttons() if talk.panel != null else [] as Array[Button]):
		menu_ids.append(String(b.get_meta(&"choice_id", "")))
	var offered := await _talk_button(talk, "rumours:map")
	await _frames(3)
	var coin1 := int(v.session.surfaces.coin_of(slot))  # theme-lint: ok (ValleySurfaces API name)
	var again := await _talk_button(talk, "rumours:map")
	await _frames(3)
	var coin2 := int(v.session.surfaces.coin_of(slot))  # theme-lint: ok (ValleySurfaces API name)
	var price := int(vr.mill.data["talk"]["map_price"])
	var all_roads := ValleyRumours.roads(v).keys()
	var known_all := true
	for id: String in all_roads:
		known_all = known_all and mk.knows_road(slot, id)
	_gate("RJ8", talk.is_open() and trader != "" and talk.talking_key == trader and offered and coin1 == coin0 - price and known_all and dark0 > 0 and _dark_road(v, mk, slot) == 0 and mk.revealed_cells(slot) > cells0
		and again and coin2 == coin1, "a trader sells the valley's map: paid once, every road and its band revealed",
		"%s %s coin %d -> %d -> %d cells %d -> %d" % [talk.talking_key, str(menu_ids), coin0, coin1, coin2, cells0, mk.revealed_cells(slot)])
	await _talk_button(talk, "farewell")
	await _frames(6)
	if talk.is_open():
		talk.close()

	# RJ9: the map screen's pins.
	var pins := v._map_world_pins()
	var rumour_pins := 0
	for p: Dictionary in pins:
		if String(p.get("kind", "")).begins_with("rumour_"):
			rumour_pins += 1
	_gate("RJ9", rumour_pins >= 2, "the map screen's world pins carry the marks", "pins %d rumour pins %d" % [pins.size(), rumour_pins])

	# RJ10: quick save, change, quick load.
	var h_map := mk.state_hash(slot)
	var h_book := book.state_hash(slot)
	await LJ.press(self, v, &"quick_save")
	await _frames(3)
	mk.pin(slot, Vector3(1, 0, 1), "after the save")
	mk.reveal(slot, Vector3(-200, 0, -200), 60.0)
	var h_mid := mk.state_hash(slot)
	await LJ.press(self, v, &"quick_load")
	await _frames(30)
	var mk2 := MapKnowledge.of(v.session)
	var book2 := RumourBook.of(v.session)
	_gate("RJ10", h_mid != h_map and mk2.state_hash(slot) == h_map and book2.state_hash(slot) == h_book and not mk2.mark_of(slot, rid).is_empty(),
		"quick load brings back the map and the rumour book as saved", "map %s/%s book %s/%s" % [mk2.state_hash(slot).left(8), h_map.left(8), book2.state_hash(slot).left(8), h_book.left(8)])

	# RJ11: planted fault, a forged rumour about nothing.
	var vr2: ValleyRumours = ValleyLife.of(v).provider("rumours") as ValleyRumours
	var forged := book2.add(slot, {"subject": "place:nowhere", "topic": "bandits", "name": "nowhere", "pos": [0, 0], "claim_topic": "bandits", "claim_level": 2,
		"teller_id": "forger", "day": ValleyRumours.today(v)}, ValleyRumours.today(v), 64)
	var out := vr2.resolve(v, forged, vr2.subject_by_id(v, "place:nowhere"))
	_gate("RJ11", out == "false", "planted fault: a rumour about a place that does not exist resolves false", out)
	await LJ.finish(self, j)


## Points of the valley's drawn roads, ten metres apart, that lie dark on his map. (Counting the cells a map opens says as much of where he
## has walked before as of the map: it was red once the first rumour led him along one of these roads.)
func _dark_road(v: LivingValley, mk: MapKnowledge, slot: int) -> int:
	var n := 0
	var rds := ValleyRumours.roads(v)
	for id: String in rds:
		var pts: PackedVector2Array = rds[id]["pts"]
		for i in range(1, pts.size()):
			var steps := maxi(1, ceili(pts[i - 1].distance_to(pts[i]) / 10.0))
			for k in steps:
				var q := pts[i - 1].lerp(pts[i], float(k) / float(steps))
				n += int(not mk.is_revealed(slot, q.x, q.y))
	return n
